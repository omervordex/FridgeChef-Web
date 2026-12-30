import * as THREE from 'three';
import { OrbitControls } from './vendor/controls/OrbitControls.js';
import { GLTFLoader } from './vendor/loaders/GLTFLoader.js';

const TARGET_FPS = 30;
const FRAME_INTERVAL = 1000 / TARGET_FPS;
const MAX_PIXEL_RATIO = 1.5;

const state = {
  renderer: null,
  scene: null,
  camera: null,
  controls: null,
  loader: null,
  model: null,
  ground: null,
  raf: 0,
  paused: false,
  disposed: false,
  lastFrame: 0,
  currentUrl: '',
  resizeObserver: null,
  assetBase: '',
};

function stageEl() {
  return document.getElementById('stage');
}

function loadingEl() {
  return document.getElementById('loading');
}

function errorEl() {
  return document.getElementById('error');
}

function errorDetailEl() {
  return document.getElementById('error-detail');
}

function post(type, extra = {}) {
  const payload = { type, ...extra };
  const encoded = JSON.stringify(payload);
  try {
    if (window.FlutterChannel && window.FlutterChannel.postMessage) {
      window.FlutterChannel.postMessage(encoded);
    }
  } catch (_) {
    // The Flutter WebView bridge is optional.
  }
  try {
    if (typeof window.FridgeChefViewerOnEvent === 'function') {
      window.FridgeChefViewerOnEvent(payload);
    }
  } catch (_) {
    // The Flutter Web callback is optional.
  }
  try {
    window.dispatchEvent(new CustomEvent('fridgechef-viewer', { detail: payload }));
  } catch (_) {}
  try {
    if (window.parent && window.parent !== window) {
      window.parent.postMessage({ source: 'fridgechef-viewer', ...payload }, '*');
    }
  } catch (_) {}
}

function setOverlayVisible(el, visible) {
  if (!el) return;
  el.classList.toggle('hidden', !visible);
  el.style.display = visible ? 'flex' : 'none';
}

function setLoading(visible) {
  setOverlayVisible(loadingEl(), visible);
}

function showError(message) {
  setLoading(false);
  const detail = errorDetailEl();
  const el = errorEl();
  if (detail) detail.textContent = message;
  setOverlayVisible(el, true);
  post('error', { message });
}

function hideError() {
  setOverlayVisible(errorEl(), false);
}

function disposeMaterial(material) {
  if (!material) return;
  const materials = Array.isArray(material) ? material : [material];
  for (const item of materials) {
    for (const value of Object.values(item)) {
      if (value && value.isTexture) value.dispose();
    }
    item.dispose();
  }
}

function disposeObject(root) {
  if (!root) return;
  root.traverse((child) => {
    if (child.geometry) child.geometry.dispose();
    if (child.material) disposeMaterial(child.material);
  });
  if (root.parent) root.parent.remove(root);
}

function resolveModelUrl(url) {
  const nextUrl = url || state.currentUrl || 'models/plated_dish.glb';
  if (/^https?:\/\//i.test(nextUrl) || nextUrl.startsWith('/')) {
    return nextUrl;
  }
  const base = state.assetBase || window.FRIDGECHEF_ASSET_BASE || '';
  return `${base}${nextUrl}`;
}

function fitCameraToModel(object) {
  const box = new THREE.Box3().setFromObject(object);
  const size = box.getSize(new THREE.Vector3());
  const center = box.getCenter(new THREE.Vector3());
  const maxDim = Math.max(size.x, size.y, size.z, 0.8);
  const distance = maxDim * 2.15;

  object.position.sub(center);
  object.position.y += size.y * 0.02;

  state.camera.near = Math.max(0.05, distance / 80);
  state.camera.far = distance * 20;
  state.camera.position.set(distance * 0.72, distance * 0.48, distance * 0.92);
  state.camera.lookAt(0, size.y * 0.08, 0);
  state.camera.updateProjectionMatrix();

  state.controls.target.set(0, size.y * 0.08, 0);
  state.controls.minDistance = distance * 0.55;
  state.controls.maxDistance = distance * 2.1;
  state.controls.update();

  if (state.ground) {
    state.ground.position.y = -size.y * 0.5 - 0.01;
  }
}

function resize() {
  if (!state.renderer || !state.camera) return;
  const stage = stageEl();
  const width = Math.max(stage ? stage.clientWidth : 0, 1);
  const height = Math.max(stage ? stage.clientHeight : 0, 1);
  state.camera.aspect = width / height;
  state.camera.updateProjectionMatrix();
  state.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, MAX_PIXEL_RATIO));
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

function createScene() {
  const stage = stageEl();
  if (!stage) {
    throw new Error('The 3D viewer stage is missing.');
  }

  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0xefe8dc);

  const camera = new THREE.PerspectiveCamera(38, 1, 0.1, 40);
  camera.position.set(1.8, 1.2, 2.3);

  const renderer = new THREE.WebGLRenderer({
    antialias: true,
    alpha: false,
    powerPreference: 'low-power',
  });
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.04;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.setClearColor(0xefe8dc, 1);
  renderer.domElement.style.display = 'block';
  renderer.domElement.style.width = '100%';
  renderer.domElement.style.height = '100%';
  renderer.domElement.style.touchAction = 'none';
  stage.appendChild(renderer.domElement);

  const hemi = new THREE.HemisphereLight(0xfff6ea, 0x8d8376, 0.92);
  scene.add(hemi);

  const key = new THREE.DirectionalLight(0xfff1dc, 1.28);
  key.position.set(2.4, 4.2, 2.1);
  key.castShadow = true;
  key.shadow.mapSize.set(1024, 1024);
  key.shadow.camera.near = 0.5;
  key.shadow.camera.far = 16;
  key.shadow.camera.left = -3;
  key.shadow.camera.right = 3;
  key.shadow.camera.top = 3;
  key.shadow.camera.bottom = -3;
  key.shadow.bias = -0.0008;
  scene.add(key);

  const fill = new THREE.DirectionalLight(0xdde4d8, 0.38);
  fill.position.set(-2.6, 1.8, -1.4);
  scene.add(fill);

  const ground = new THREE.Mesh(
    new THREE.CircleGeometry(3.4, 48),
    new THREE.ShadowMaterial({ opacity: 0.18 }),
  );
  ground.rotation.x = -Math.PI / 2;
  ground.position.y = -0.55;
  ground.receiveShadow = true;
  scene.add(ground);

  const controls = new OrbitControls(camera, renderer.domElement);
  controls.enableDamping = true;
  controls.dampingFactor = 0.08;
  controls.enablePan = false;
  controls.rotateSpeed = 0.72;
  controls.zoomSpeed = 0.85;
  controls.minPolarAngle = Math.PI * 0.18;
  controls.maxPolarAngle = Math.PI * 0.49;
  controls.touches = {
    ONE: THREE.TOUCH.ROTATE,
    TWO: THREE.TOUCH.DOLLY,
  };

  state.scene = scene;
  state.camera = camera;
  state.renderer = renderer;
  state.controls = controls;
  state.ground = ground;
  state.loader = new GLTFLoader();
}

async function loadModel(url) {
  if (state.disposed) return;
  const nextUrl = resolveModelUrl(url);
  state.currentUrl = nextUrl;
  hideError();
  setLoading(true);
  post('loading', { url: nextUrl });

  try {
    const gltf = await state.loader.loadAsync(nextUrl);
    if (state.disposed) {
      disposeObject(gltf.scene);
      return;
    }
    if (state.model) {
      disposeObject(state.model);
      state.model = null;
    }
    const model = gltf.scene;
    model.traverse((child) => {
      if (!child.isMesh) return;
      child.castShadow = true;
      child.receiveShadow = true;
      if (child.material) {
        const materials = Array.isArray(child.material)
          ? child.material
          : [child.material];
        for (const material of materials) {
          material.side = THREE.FrontSide;
          material.needsUpdate = true;
        }
      }
    });
    state.scene.add(model);
    state.model = model;
    fitCameraToModel(model);
    resize();
    setLoading(false);
    startLoop();
    post('loaded', { url: nextUrl });
  } catch (error) {
    const message =
      error && error.message
        ? error.message
        : 'The local 3D model could not be loaded.';
    showError(message);
  }
}

function setPaused(paused) {
  state.paused = Boolean(paused);
  if (state.paused) {
    stopLoop();
    post('paused');
  } else {
    startLoop();
    post('resumed');
  }
}

function disposeViewer() {
  if (state.disposed) return;
  state.disposed = true;
  stopLoop();
  if (state.resizeObserver) {
    state.resizeObserver.disconnect();
    state.resizeObserver = null;
  }
  if (state.model) disposeObject(state.model);
  if (state.ground) disposeObject(state.ground);
  if (state.controls) state.controls.dispose();
  if (state.renderer) {
    state.renderer.dispose();
    state.renderer.forceContextLoss();
    if (state.renderer.domElement.parentNode) {
      state.renderer.domElement.parentNode.removeChild(state.renderer.domElement);
    }
  }
  state.model = null;
  state.renderer = null;
  state.scene = null;
  state.camera = null;
  state.controls = null;
  state.loader = null;
  state.ground = null;
  post('disposed');
}

function boot(options = {}) {
  try {
    if (state.renderer && !state.disposed) {
      disposeViewer();
    }
    state.disposed = false;
    state.paused = false;
    state.currentUrl = '';
    state.assetBase = options.assetBase || window.FRIDGECHEF_ASSET_BASE || '';

    const canvas = document.createElement('canvas');
    const gl =
      canvas.getContext('webgl2') ||
      canvas.getContext('webgl') ||
      canvas.getContext('experimental-webgl');
    if (!gl) {
      showError('WebGL is not available on this device.');
      return;
    }

    createScene();
    resize();
    bindResizeObserver();
    window.addEventListener('resize', resize);
    document.addEventListener('visibilitychange', onVisibilityChange);

    const params = new URLSearchParams(window.location.search);
    const model =
      options.model || params.get('model') || 'models/plated_dish.glb';
    window.FridgeChefViewer = {
      loadModel,
      setPaused,
      dispose: disposeViewer,
      resize,
      boot,
    };
    post('ready');
    loadModel(model);
  } catch (error) {
    showError(error && error.message ? error.message : 'The 3D viewer failed to start.');
  }
}

function onVisibilityChange() {
  setPaused(document.hidden);
}

window.FridgeChefViewerBoot = boot;

if (document.getElementById('stage') && !window.FRIDGECHEF_VIEWER_MANUAL) {
  boot();
}
