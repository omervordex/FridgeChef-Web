import * as THREE from 'three';
import { OrbitControls } from './vendor/controls/OrbitControls.js';
import {
  createPantry,
  buildFood,
  planFood,
  describeFood,
} from './src/webgl.js';

const TARGET_FPS = 30;
const FRAME_INTERVAL = 1000 / TARGET_FPS;
const MAX_PIXEL_RATIO = 1.5;
const DEFAULT_DISH = 'lambmint';

const state = {
  renderer: null,
  scene: null,
  camera: null,
  controls: null,
  pantry: null,
  dish: null,
  ground: null,
  sun: null,
  raf: 0,
  paused: false,
  disposed: false,
  lastFrame: 0,
  currentKind: '',
  resizeObserver: null,
};

function stageEl() {
  const host = window.FridgeChefFoodsHost;
  if (host && typeof host.querySelector === 'function') {
    const nested = host.querySelector('#foods-stage');
    if (nested) return nested;
    if (host.id === 'foods-stage') return host;
  }
  const byId = document.getElementById('foods-stage');
  if (byId) return byId;
  const hosts = document.querySelectorAll('[id^="fridgechef-foodsjs-host-"]');
  for (const candidate of hosts) {
    const nested = candidate.querySelector('#foods-stage');
    if (nested) return nested;
  }
  return null;
}

function post(type, extra = {}) {
  const payload = { type, ...extra };
  try {
    if (typeof window.FridgeChefFoodsViewerOnEvent === 'function') {
      window.FridgeChefFoodsViewerOnEvent(payload);
    }
  } catch (_) {}
  try {
    window.dispatchEvent(
      new CustomEvent('fridgechef-foodsjs', { detail: payload }),
    );
  } catch (_) {}
}

function showError(message) {
  post('error', { message });
}

function resize() {
  if (!state.renderer || !state.camera) return;
  const stage = stageEl();
  const width = Math.max(stage ? stage.clientWidth : 0, 1);
  const height = Math.max(stage ? stage.clientHeight : 0, 1);
  state.camera.aspect = width / height;
  state.camera.updateProjectionMatrix();
  state.renderer.setPixelRatio(
    Math.min(window.devicePixelRatio || 1, MAX_PIXEL_RATIO),
  );
  state.renderer.setSize(width, height, false);
}

function tick(now) {
  if (state.disposed || state.paused) {
    state.raf = 0;
    return;
  }
  state.raf = requestAnimationFrame(tick);
  if (now - state.lastFrame < FRAME_INTERVAL) return;
  state.lastFrame = now;
  state.controls.update();
  state.renderer.render(state.scene, state.camera);
}

function startLoop() {
  if (state.disposed || state.paused || state.raf) return;
  state.lastFrame = 0;
  state.raf = requestAnimationFrame(tick);
}

function stopLoop() {
  if (state.raf) cancelAnimationFrame(state.raf);
  state.raf = 0;
}

function bindResizeObserver() {
  const stage = stageEl();
  if (!stage || typeof ResizeObserver === 'undefined') return;
  if (state.resizeObserver) state.resizeObserver.disconnect();
  state.resizeObserver = new ResizeObserver(() => resize());
  state.resizeObserver.observe(stage);
}

function fitCameraToDish(dish) {
  const footprint = dish.footprint || {};
  const width = Math.max(
    (footprint.maxX ?? 0.12) - (footprint.minX ?? -0.12),
    0.12,
  );
  const depth = Math.max(
    (footprint.maxZ ?? 0.12) - (footprint.minZ ?? -0.12),
    0.12,
  );
  const height = Math.max(footprint.height ?? 0.08, 0.05);
  const span = Math.max(width, depth, height, 0.18);
  const distance = span * 1.78;

  state.camera.near = Math.max(0.01, distance / 80);
  state.camera.far = Math.max(8, distance * 16);
  state.camera.position.set(distance * 0.58, distance * 0.52, distance * 0.86);
  state.camera.lookAt(0, height * 0.28, 0);
  state.camera.updateProjectionMatrix();

  state.controls.target.set(0, height * 0.28, 0);
  state.controls.minDistance = distance * 0.38;
  state.controls.maxDistance = distance * 2.6;
  state.controls.update();
}

function ensureStage() {
  let stage = stageEl();
  if (stage) return stage;
  const host = window.FridgeChefFoodsHost;
  if (!host) return null;
  stage = document.createElement('div');
  stage.id = 'foods-stage';
  stage.style.position = 'relative';
  stage.style.width = '100%';
  stage.style.height = '100%';
  host.appendChild(stage);
  return stage;
}

function createScene() {
  const stage = ensureStage();
  if (!stage) {
    throw new Error('The FoodsJS viewer stage is missing.');
  }

  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0xefe8dc);

  const camera = new THREE.PerspectiveCamera(32, 1, 0.01, 12);
  camera.position.set(0.35, 0.4, 0.65);

  const renderer = new THREE.WebGLRenderer({
    antialias: true,
    alpha: false,
    powerPreference: 'high-performance',
    outputBufferType: THREE.HalfFloatType,
  });
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.06;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.setClearColor(0xefe8dc, 1);
  renderer.domElement.style.display = 'block';
  renderer.domElement.style.width = '100%';
  renderer.domElement.style.height = '100%';
  renderer.domElement.style.touchAction = 'none';
  stage.appendChild(renderer.domElement);

  const hemi = new THREE.HemisphereLight(0xfff6ea, 0x8d8376, 1.15);
  scene.add(hemi);

  const sun = new THREE.DirectionalLight(0xffecd0, 2.35);
  sun.position.set(-0.85, 1.35, 0.55);
  sun.castShadow = true;
  sun.shadow.mapSize.set(1024, 1024);
  sun.shadow.camera.near = 0.1;
  sun.shadow.camera.far = 6;
  sun.shadow.camera.left = -0.8;
  sun.shadow.camera.right = 0.8;
  sun.shadow.camera.top = 0.8;
  sun.shadow.camera.bottom = -0.8;
  sun.shadow.bias = -0.0006;
  scene.add(sun);

  const fill = new THREE.DirectionalLight(0xdde4d8, 0.42);
  fill.position.set(0.9, 0.7, -0.6);
  scene.add(fill);

  const ground = new THREE.Mesh(
    new THREE.CircleGeometry(0.72, 48),
    new THREE.ShadowMaterial({ opacity: 0.2 }),
  );
  ground.rotation.x = -Math.PI / 2;
  ground.receiveShadow = true;
  scene.add(ground);

  const controls = new OrbitControls(camera, renderer.domElement);
  controls.enableDamping = true;
  controls.dampingFactor = 0.08;
  controls.enablePan = false;
  controls.rotateSpeed = 0.78;
  controls.zoomSpeed = 0.9;
  controls.minPolarAngle = Math.PI * 0.16;
  controls.maxPolarAngle = Math.PI * 0.49;
  controls.touches = {
    ONE: THREE.TOUCH.ROTATE,
    TWO: THREE.TOUCH.DOLLY,
  };

  const pantry = createPantry({ renderer, capacity: 256 });
  pantry.setSun(sun.position, sun.color, 1);

  state.scene = scene;
  state.camera = camera;
  state.renderer = renderer;
  state.controls = controls;
  state.ground = ground;
  state.sun = sun;
  state.pantry = pantry;
}

function clearDish() {
  if (!state.dish) return;
  try {
    state.dish.dispose();
  } catch (_) {}
  if (state.dish.group && state.dish.group.parent) {
    state.dish.group.parent.remove(state.dish.group);
  }
  state.dish = null;
}

function loadDish(kind) {
  if (state.disposed) return;
  const nextKind = kind || state.currentKind || DEFAULT_DISH;
  post('loading', { kind: nextKind });

  try {
    if (THREE.REVISION !== '185') {
      throw new Error(
        `FoodsJS needs Three.js r185, but this viewer loaded r${THREE.REVISION}.`,
      );
    }

    const info = describeFood(nextKind);
    clearDish();
    const dish = buildFood(planFood(nextKind, { seed: 7, left: 1 }), {
      pantry: state.pantry,
      lod: 'near',
    });
    state.scene.add(dish.group);
    state.dish = dish;
    state.currentKind = nextKind;
    fitCameraToDish(dish);
    resize();
    if (state.renderer.shadowMap) {
      state.renderer.shadowMap.needsUpdate = true;
    }
    startLoop();
    post('loaded', {
      kind: nextKind,
      title: info.en,
      course: info.course,
      triangles: dish.triangles,
    });
  } catch (error) {
    const message =
      error && error.message
        ? error.message
        : 'The FoodsJS dish could not be generated.';
    showError(message);
  }
}

function setPaused(paused) {
  const next = Boolean(paused);
  if (state.paused === next) return;
  state.paused = next;
  if (state.paused) {
    stopLoop();
    post('paused');
  } else {
    startLoop();
    post('resumed');
  }
}

function unbindWindowListeners() {
  window.removeEventListener('resize', resize);
  document.removeEventListener('visibilitychange', onVisibilityChange);
}

function disposeViewer() {
  if (state.disposed) return;
  state.disposed = true;
  stopLoop();
  unbindWindowListeners();
  if (state.resizeObserver) {
    state.resizeObserver.disconnect();
    state.resizeObserver = null;
  }
  clearDish();
  if (state.pantry) {
    try {
      state.pantry.dispose();
    } catch (_) {}
  }
  if (state.ground) {
    if (state.ground.geometry) state.ground.geometry.dispose();
    if (state.ground.material) state.ground.material.dispose();
    if (state.ground.parent) state.ground.parent.remove(state.ground);
  }
  if (state.controls) state.controls.dispose();
  if (state.renderer) {
    state.renderer.dispose();
    state.renderer.forceContextLoss();
    if (state.renderer.domElement.parentNode) {
      state.renderer.domElement.parentNode.removeChild(state.renderer.domElement);
    }
  }
  state.dish = null;
  state.pantry = null;
  state.renderer = null;
  state.scene = null;
  state.camera = null;
  state.controls = null;
  state.ground = null;
  state.sun = null;
  if (window.FridgeChefFoodsViewer) {
    window.FridgeChefFoodsViewer = null;
  }
  post('disposed');
}

function boot(options = {}) {
  try {
    if (state.renderer && !state.disposed) {
      disposeViewer();
    }
    unbindWindowListeners();
    state.disposed = false;
    state.paused = false;
    state.currentKind = '';

    const canvas = document.createElement('canvas');
    const gl =
      canvas.getContext('webgl2') ||
      canvas.getContext('webgl') ||
      canvas.getContext('experimental-webgl');
    if (!gl) {
      showError('WebGL is not available in this browser.');
      return;
    }
    if (!canvas.getContext('webgl2')) {
      showError('FoodsJS needs WebGL 2, which is not available here.');
      return;
    }

    createScene();
    resize();
    bindResizeObserver();
    window.addEventListener('resize', resize);
    document.addEventListener('visibilitychange', onVisibilityChange);

    window.FridgeChefFoodsViewer = {
      loadDish,
      setPaused,
      dispose: disposeViewer,
      resize,
      boot,
    };
    post('ready');
    loadDish(options.kind || DEFAULT_DISH);
  } catch (error) {
    showError(
      error && error.message
        ? error.message
        : 'The FoodsJS viewer failed to start.',
    );
  }
}

function onVisibilityChange() {
  setPaused(document.hidden);
}

window.FridgeChefFoodsViewerBoot = boot;

if (document.getElementById('foods-stage') && !window.FRIDGECHEF_FOODS_MANUAL) {
  boot();
}
