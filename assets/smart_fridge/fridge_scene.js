import * as THREE from 'three';
import { OrbitControls } from '../recipe_3d/vendor/controls/OrbitControls.js';
import { GLTFLoader } from '../recipe_3d/vendor/loaders/GLTFLoader.js';

const TARGET_FPS = 30;
const FRAME_INTERVAL = 1000 / TARGET_FPS;
const MAX_PIXEL_RATIO = 1.5;
const OPEN_ANGLE = Math.PI * 0.58;
const DOOR_DAMPING = 7.2;

const PALETTE = {
  ivory: 0xf8f5ef,
  cream: 0xefe8dc,
  champagne: 0xc5a77b,
  sage: 0x82917a,
  espresso: 0x302820,
};

const SHELVES = [
  { id: 'main-low', compartment: 'main', y: 0.145, z: -0.02, cols: 4 },
  { id: 'main-mid', compartment: 'main', y: 0.435, z: -0.02, cols: 4 },
  { id: 'main-high', compartment: 'main', y: 0.735, z: -0.02, cols: 4 },
  { id: 'freezer-low', compartment: 'freezer', y: 1.135, z: -0.03, cols: 3 },
  { id: 'freezer-high', compartment: 'freezer', y: 1.275, z: -0.03, cols: 3 },
];

const state = {
  renderer: null,
  scene: null,
  camera: null,
  controls: null,
  loader: null,
  root: null,
  body: null,
  doorMain: null,
  doorFreezer: null,
  itemGroup: null,
  interiorLight: null,
  raf: 0,
  paused: false,
  disposed: false,
  lastFrame: 0,
  frames: 0,
  fpsStamp: 0,
  fps: 0,
  resizeObserver: null,
  pointer: new THREE.Vector2(),
  raycaster: new THREE.Raycaster(),
  doors: {
    main: { open: false, angle: 0, target: 0 },
    freezer: { open: false, angle: 0, target: 0 },
  },
  items: [],
  sprites: new Map(),
  textureCache: new Map(),
  pendingAddIds: new Set(),
  autoClose: null,
  userMovedCamera: false,
  assetBase: '',
  modelUrl: '',
  onEvent: null,
  clock: new THREE.Clock(),
  generation: 0,
};

function emit(type, extra = {}) {
  const payload = { type, ...extra };
  try {
    window.__lastFridgeEvent = payload;
    window.__fridgeEvents = window.__fridgeEvents || [];
    window.__fridgeEvents.push(payload);
  } catch (_) {}
  try {
    if (typeof state.onEvent === 'function') state.onEvent(payload);
  } catch (_) {}
  try {
    if (typeof window.FridgeChefSmartFridgeOnEvent === 'function') {
      window.FridgeChefSmartFridgeOnEvent(payload);
    }
  } catch (_) {}
  try {
    window.dispatchEvent(new CustomEvent('fridgechef-smart-fridge', { detail: payload }));
  } catch (_) {}
}

function stageEl() {
  const host = window.FridgeChefSmartFridgeHost;
  if (host && typeof host.querySelector === 'function') {
    const nested = host.querySelector('#fridge-stage');
    if (nested) return nested;
  }
  return document.getElementById('fridge-stage') || document.getElementById('stage');
}

function setStatus(text) {
  const el = document.getElementById('fridge-status');
  if (el) el.textContent = text;
}

function webglAvailable() {
  try {
    const canvas = document.createElement('canvas');
    return !!(
      window.WebGLRenderingContext &&
      (canvas.getContext('webgl2') || canvas.getContext('webgl'))
    );
  } catch (_) {
    return false;
  }
}

function resolveUrl(path) {
  if (!path) return path;
  if (/^https?:\/\//i.test(path) || path.startsWith('/') || path.startsWith('data:')) {
    return path;
  }
  const base = state.assetBase || window.FRIDGECHEF_FRIDGE_ASSET_BASE || '';
  return `${base}${path}`;
}

function applyPremiumLook(material, role) {
  if (!material) return;
  const materials = Array.isArray(material) ? material : [material];
  for (const item of materials) {
    // Keep baked normal/roughness/metal detail, replace butter-yellow albedo
    // with the FridgeChef ivory / cream / champagne / sage finish.
    if (item.map) item.map = null;
    if (item.color) {
      if (role === 'body') item.color.set(0xf4eee3);
      else if (role === 'freezer') item.color.set(0xe7efe3);
      else item.color.set(0xf7f1e6);
      item.color.lerp(new THREE.Color(PALETTE.champagne), role === 'body' ? 0.12 : 0.2);
    }
    if ('roughness' in item) item.roughness = Math.min(1, (item.roughness ?? 0.48) + 0.06);
    if ('metalness' in item) item.metalness = Math.min(0.18, item.metalness ?? 0.05);
    item.envMapIntensity = 0.42;
    item.needsUpdate = true;
  }
}

function makeGround() {
  const mesh = new THREE.Mesh(
    new THREE.CircleGeometry(1.35, 48),
    new THREE.MeshStandardMaterial({
      color: PALETTE.cream,
      roughness: 0.92,
      metalness: 0.02,
    }),
  );
  mesh.rotation.x = -Math.PI / 2;
  mesh.position.y = -0.002;
  mesh.receiveShadow = true;
  mesh.material.color.set(0xe7efe3);
  return mesh;
}

function makeBackdrop() {
  const geo = new THREE.SphereGeometry(8, 24, 16);
  const mat = new THREE.MeshBasicMaterial({
    color: PALETTE.ivory,
    side: THREE.BackSide,
  });
  return new THREE.Mesh(geo, mat);
}

function expiryTone(item) {
  if (item.expired) return '#B3261E';
  if (item.expiringSoon) return '#C5A77B';
  return '#82917A';
}

function drawRoundedRect(ctx, x, y, w, h, r) {
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.arcTo(x + w, y, x + w, y + h, r);
  ctx.arcTo(x + w, y + h, x, y + h, r);
  ctx.arcTo(x, y + h, x, y, r);
  ctx.arcTo(x, y, x + w, y, r);
  ctx.closePath();
}

function makeLabelTexture(item, image) {
  const canvas = document.createElement('canvas');
  canvas.width = 256;
  canvas.height = 320;
  const ctx = canvas.getContext('2d');
  ctx.clearRect(0, 0, 256, 320);

  drawRoundedRect(ctx, 10, 10, 236, 300, 28);
  ctx.fillStyle = 'rgba(248,245,239,0.94)';
  ctx.fill();
  ctx.lineWidth = 8;
  ctx.strokeStyle = expiryTone(item);
  ctx.stroke();

  if (image) {
    ctx.save();
    drawRoundedRect(ctx, 38, 28, 180, 180, 22);
    ctx.clip();
    ctx.drawImage(image, 38, 28, 180, 180);
    ctx.restore();
  } else {
    ctx.fillStyle = '#EFE8DC';
    drawRoundedRect(ctx, 38, 28, 180, 180, 22);
    ctx.fill();
    ctx.fillStyle = '#302820';
    ctx.font = '700 72px Georgia, serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText((item.name || '?').slice(0, 1).toUpperCase(), 128, 118);
  }

  ctx.fillStyle = '#302820';
  ctx.font = '700 26px sans-serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  const name = (item.name || '').slice(0, 14);
  ctx.fillText(name, 128, 232);

  ctx.fillStyle = '#5F6E58';
  ctx.font = '600 22px sans-serif';
  ctx.fillText(`× ${item.quantity || '1'}`, 128, 266);

  ctx.fillStyle = expiryTone(item);
  ctx.beginPath();
  ctx.arc(214, 42, 14, 0, Math.PI * 2);
  ctx.fill();

  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.needsUpdate = true;
  return texture;
}

function loadImage(url) {
  if (!url) return Promise.resolve(null);
  if (state.textureCache.has(url)) return state.textureCache.get(url);
  const pending = new Promise((resolve) => {
    const image = new Image();
    image.crossOrigin = 'anonymous';
    image.onload = () => resolve(image);
    image.onerror = () => resolve(null);
    image.src = url;
  });
  state.textureCache.set(url, pending);
  return pending;
}

function freezerPreferred(item) {
  const hay = `${item.name || ''} ${item.category || ''}`.toLowerCase();
  return (
    item.category === 'Meat' ||
    hay.includes('frozen') ||
    hay.includes('ice') ||
    hay.includes('dondurma')
  );
}

function preferredShelfId(item) {
  const category = String(item.category || 'Other');
  if (freezerPreferred(item)) {
    return category === 'Meat' ? 'freezer-low' : 'freezer-high';
  }
  if (category === 'Dairy') return 'main-high';
  if (category === 'Vegetable' || category === 'Fruit') return 'main-mid';
  return 'main-low';
}

function compartmentFor(item) {
  return preferredShelfId(item).startsWith('freezer') ? 'freezer' : 'main';
}

function slotsForShelf(shelf) {
  const width = shelf.compartment === 'freezer' ? 0.36 : 0.42;
  const positions = [];
  for (let i = 0; i < shelf.cols; i += 1) {
    const t = shelf.cols === 1 ? 0.5 : i / (shelf.cols - 1);
    positions.push({
      shelfId: shelf.id,
      compartment: shelf.compartment,
      position: new THREE.Vector3(-width / 2 + t * width, shelf.y, shelf.z),
    });
  }
  return positions;
}

function assignSlots(items) {
  const occupancy = {};
  const shelfMap = {};
  for (const shelf of SHELVES) {
    occupancy[shelf.id] = 0;
    shelfMap[shelf.id] = slotsForShelf(shelf);
  }

  const takeFrom = (shelfId) => {
    const slots = shelfMap[shelfId];
    if (!slots || occupancy[shelfId] >= slots.length) return null;
    const slot = slots[occupancy[shelfId]];
    occupancy[shelfId] += 1;
    return slot;
  };

  const takeOverflow = (compartment, preferredId) => {
    const order = SHELVES.filter((shelf) => shelf.compartment === compartment).map(
      (shelf) => shelf.id,
    );
    const start = Math.max(0, order.indexOf(preferredId));
    for (let n = 0; n < order.length; n += 1) {
      const slot = takeFrom(order[(start + n) % order.length]);
      if (slot) return slot;
    }
    return null;
  };

  return items.map((item) => {
    const preferred = preferredShelfId(item);
    const compartment = preferred.startsWith('freezer') ? 'freezer' : 'main';
    const other = compartment === 'main' ? 'freezer' : 'main';
    const slot =
      takeFrom(preferred) ||
      takeOverflow(compartment, preferred) ||
      takeOverflow(other, other === 'freezer' ? 'freezer-low' : 'main-low') ||
      shelfMap[preferred][0];
    return { item, slot };
  });
}

function idList(value) {
  if (!value) return [];
  if (Array.isArray(value)) return value.filter(Boolean);
  if (typeof value.length === 'number' && typeof value !== 'string') {
    return Array.from(value).filter(Boolean);
  }
  if (typeof value === 'string') return [value];
  return [];
}

function disposeSprite(id, sprite) {
  if (!sprite) return;
  if (state.itemGroup) state.itemGroup.remove(sprite);
  if (sprite.material.map) sprite.material.map.dispose();
  sprite.material.dispose();
  state.sprites.delete(id);
}

function beginRemove(id, sprite) {
  if (!sprite || sprite.userData.remove) return;
  sprite.userData.anim = null;
  sprite.userData.remove = {
    t: 0,
    fromScale: sprite.scale.x || 0.16,
  };
  sprite.material.transparent = true;
}

function scheduleDoorSequence(compartments) {
  const doors = [...new Set(compartments.filter(Boolean))];
  if (!doors.length) return;
  for (const which of doors) setDoorTarget(which, true);
  state.autoClose = {
    at: performance.now() + 1900,
    doors,
  };
}

async function rebuildItems() {
  if (!state.itemGroup) return;
  const keep = new Set(state.items.map((item) => item.id));
  for (const [id, sprite] of [...state.sprites.entries()]) {
    if (!keep.has(id)) beginRemove(id, sprite);
  }

  const placed = assignSlots(state.items);
  for (const { item, slot } of placed) {
    const image = await loadImage(item.imageUrl);
    if (state.disposed) return;
    let sprite = state.sprites.get(item.id);
    const texture = makeLabelTexture(item, image);
    if (!sprite) {
      const material = new THREE.SpriteMaterial({
        map: texture,
        transparent: true,
        depthWrite: false,
      });
      sprite = new THREE.Sprite(material);
      sprite.scale.set(0.16, 0.20, 1);
      sprite.userData.itemId = item.id;
      state.itemGroup.add(sprite);
      state.sprites.set(item.id, sprite);
    } else {
      sprite.userData.remove = null;
      sprite.material.opacity = 1;
      if (sprite.material.map) sprite.material.map.dispose();
      sprite.material.map = texture;
      sprite.material.needsUpdate = true;
    }

    sprite.userData.slot = slot;
    sprite.userData.compartment = slot.compartment;
    const dest = slot.position.clone();
    dest.y += 0.09;
    const animateAdd = state.pendingAddIds.has(item.id);
    if (animateAdd) {
      state.pendingAddIds.delete(item.id);
      sprite.position.set(0, dest.y + 0.18, 0.42);
      sprite.scale.set(0.04, 0.05, 1);
      sprite.userData.anim = {
        t: 0,
        from: sprite.position.clone(),
        to: dest,
        fromScale: 0.05,
        toScale: 0.16,
      };
    } else if (!sprite.userData.anim) {
      sprite.position.copy(dest);
      sprite.scale.set(0.16, 0.20, 1);
    } else {
      sprite.userData.anim.to = dest;
    }
  }
}

function setDoorTarget(which, open) {
  const door = state.doors[which];
  if (!door) return;
  door.open = open;
  door.target = open ? OPEN_ANGLE : 0;
}

function toggleDoor(which) {
  const door = state.doors[which];
  if (!door) return;
  state.autoClose = null;
  setDoorTarget(which, !door.open);
  emit('door', { door: which, open: door.open });
}

function updateInteriorLight() {
  if (!state.interiorLight) return;
  const open = state.doors.main.angle > 0.12 || state.doors.freezer.angle > 0.12;
  state.interiorLight.intensity = open ? 1.35 : 0.08;
}

function fitCamera() {
  if (!state.camera || !state.controls) return;
  const aspect = state.camera.aspect || 1;
  const distance = aspect < 0.9 ? 4.15 : 3.65;
  state.camera.position.set(distance * 0.38, 1.18, distance * 0.9);
  state.controls.target.set(0.0, 0.74, 0);
  state.controls.minDistance = distance * 0.62;
  state.controls.maxDistance = distance * 1.45;
  state.controls.update();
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
  if (!state.userMovedCamera) fitCamera();
}

function updateDoors(dt) {
  const apply = (which, node) => {
    if (!node) return;
    const door = state.doors[which];
    door.angle += (door.target - door.angle) * Math.min(1, dt * DOOR_DAMPING);
    node.rotation.y = door.angle;
  };
  apply('main', state.doorMain);
  apply('freezer', state.doorFreezer);
  updateInteriorLight();
}

function updateSprites(dt) {
  for (const [id, sprite] of [...state.sprites.entries()]) {
    const removing = sprite.userData.remove;
    if (removing) {
      removing.t = Math.min(1, removing.t + dt * 2.1);
      const k = 1 - Math.pow(1 - removing.t, 3);
      sprite.material.opacity = 1 - k;
      const s = removing.fromScale * (1 - k * 0.42);
      sprite.scale.set(s, s * 1.25, 1);
      sprite.position.y += dt * 0.07;
      if (removing.t >= 1) disposeSprite(id, sprite);
      continue;
    }
    const anim = sprite.userData.anim;
    if (!anim) continue;
    anim.t = Math.min(1, anim.t + dt * 1.6);
    const k = 1 - Math.pow(1 - anim.t, 3);
    sprite.position.lerpVectors(anim.from, anim.to, k);
    const s = anim.fromScale + (anim.toScale - anim.fromScale) * k;
    sprite.scale.set(s, s * 1.25, 1);
    if (anim.t >= 1) sprite.userData.anim = null;
  }
}

function tick(now) {
  if (state.disposed) return;
  state.raf = requestAnimationFrame(tick);
  if (state.paused) return;
  if (now - state.lastFrame < FRAME_INTERVAL) return;
  const dt = Math.min(0.05, (now - state.lastFrame) / 1000 || 0.016);
  state.lastFrame = now;
  state.frames += 1;
  if (now - state.fpsStamp >= 1000) {
    state.fps = state.frames;
    state.frames = 0;
    state.fpsStamp = now;
    const fpsEl = document.getElementById('fridge-fps');
    if (fpsEl) fpsEl.textContent = `${state.fps} fps`;
    emit('perf', { fps: state.fps });
  }
  if (state.autoClose && now >= state.autoClose.at) {
    for (const which of state.autoClose.doors) setDoorTarget(which, false);
    state.autoClose = null;
  }
  updateDoors(dt);
  updateSprites(dt);
  if (state.controls) state.controls.update();
  if (state.renderer && state.scene && state.camera) {
    state.renderer.render(state.scene, state.camera);
  }
}

function onPointerDown(event) {
  if (!state.renderer || !state.camera || !state.root) return;
  const rect = state.renderer.domElement.getBoundingClientRect();
  const x = ((event.clientX - rect.left) / rect.width) * 2 - 1;
  const y = -((event.clientY - rect.top) / rect.height) * 2 + 1;
  state.pointer.set(x, y);
  state.raycaster.setFromCamera(state.pointer, state.camera);
  const hits = state.raycaster.intersectObjects(
    [state.doorMain, state.doorFreezer].filter(Boolean),
    true,
  );
  if (!hits.length) return;
  let node = hits[0].object;
  while (node) {
    if (node === state.doorMain) {
      toggleDoor('main');
      return;
    }
    if (node === state.doorFreezer) {
      toggleDoor('freezer');
      return;
    }
    node = node.parent;
  }
}

function findNamed(root, name) {
  let found = null;
  root.traverse((child) => {
    if (!found && child.name === name) found = child;
  });
  return found;
}

async function loadModel() {
  const url = resolveUrl(state.modelUrl || 'models/refrigerator.glb');
  const gltf = await state.loader.loadAsync(url);
  if (state.disposed) return;
  if (state.root) {
    state.scene.remove(state.root);
  }
  state.root = gltf.scene;
  state.root.traverse((child) => {
    if (child.isMesh) {
      child.castShadow = true;
      child.receiveShadow = true;
      const role = child.name.includes('freezer')
        ? 'freezer'
        : child.name.includes('door')
          ? 'door'
          : 'body';
      applyPremiumLook(child.material, role);
    }
  });
  state.body = findNamed(state.root, 'refrigerator_body');
  state.doorMain = findNamed(state.root, 'refrigerator_door_main');
  state.doorFreezer = findNamed(state.root, 'refrigerator_door_freezer');
  if (!state.doorMain || !state.doorFreezer) {
    throw new Error('Door pivots were not found in the refrigerator GLB.');
  }
  state.scene.add(state.root);
  emit('hierarchy', {
    body: !!state.body,
    doorMain: state.doorMain.name,
    doorFreezer: state.doorFreezer.name,
    mainPivot: state.doorMain.position.toArray(),
    freezerPivot: state.doorFreezer.position.toArray(),
  });
}

function setupLights() {
  const hemi = new THREE.HemisphereLight(0xfff6ea, 0xd9cbb8, 0.92);
  state.scene.add(hemi);
  const key = new THREE.DirectionalLight(0xfff1dc, 1.15);
  key.position.set(1.4, 2.4, 1.8);
  key.castShadow = true;
  key.shadow.mapSize.set(1024, 1024);
  state.scene.add(key);
  const fill = new THREE.DirectionalLight(0xe4e8df, 0.45);
  fill.position.set(-1.6, 1.2, 0.8);
  state.scene.add(fill);
  state.interiorLight = new THREE.PointLight(0xfff4de, 0.08, 1.6, 1.6);
  state.interiorLight.position.set(0, 0.85, 0.02);
  state.scene.add(state.interiorLight);
}

async function bootAsync(options, generation) {
  cleanup();
  if (generation !== state.generation) return false;
  state.disposed = false;
  state.paused = false;
  state.assetBase = options.assetBase || '';
  state.modelUrl = options.modelUrl || 'models/refrigerator.glb';
  state.onEvent = options.onEvent || null;
  state.items = Array.isArray(options.items) ? options.items : [];

  if (!webglAvailable()) {
    emit('error', { message: 'WebGL is unavailable.', fallback: true });
    setStatus('WebGL unavailable');
    return false;
  }

  const stage = stageEl();
  if (!stage) {
    emit('error', { message: 'Fridge stage element is missing.' });
    return false;
  }
  if (generation !== state.generation) return false;

  setStatus('Loading refrigerator…');
  emit('loading');

  state.scene = new THREE.Scene();
  state.scene.background = new THREE.Color(PALETTE.ivory);
  state.camera = new THREE.PerspectiveCamera(30, 1, 0.05, 40);
  state.camera.position.set(1.25, 1.12, 2.55);

  state.renderer = new THREE.WebGLRenderer({ antialias: true, alpha: false });
  state.renderer.outputColorSpace = THREE.SRGBColorSpace;
  state.renderer.toneMapping = THREE.ACESFilmicToneMapping;
  state.renderer.toneMappingExposure = 1.04;
  state.renderer.shadowMap.enabled = true;
  state.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  stage.innerHTML = '';
  stage.appendChild(state.renderer.domElement);
  state.renderer.domElement.style.width = '100%';
  state.renderer.domElement.style.height = '100%';
  state.renderer.domElement.style.display = 'block';
  state.renderer.domElement.style.touchAction = 'none';

  state.controls = new OrbitControls(state.camera, state.renderer.domElement);
  state.controls.enableDamping = true;
  state.controls.target.set(0, 0.76, 0);
  state.controls.minDistance = 1.55;
  state.controls.maxDistance = 3.8;
  state.controls.maxPolarAngle = Math.PI * 0.49;
  state.controls.addEventListener('start', () => {
    state.userMovedCamera = true;
  });
  state.controls.update();

  setupLights();
  state.scene.add(makeBackdrop());
  state.scene.add(makeGround());
  state.itemGroup = new THREE.Group();
  state.scene.add(state.itemGroup);
  state.loader = new GLTFLoader();

  resize();
  if (typeof ResizeObserver !== 'undefined') {
    state.resizeObserver = new ResizeObserver(resize);
    state.resizeObserver.observe(stage);
  } else {
    window.addEventListener('resize', resize);
  }
  state.renderer.domElement.addEventListener('pointerdown', onPointerDown);

  try {
    await loadModel();
    if (generation !== state.generation) return false;
    await rebuildItems();
    if (generation !== state.generation) return false;
    setStatus('Ready');
    emit('ready', {
      triangles: 10952,
      doors: ['refrigerator_door_main', 'refrigerator_door_freezer'],
    });
  } catch (error) {
    if (generation !== state.generation) return false;
    const message = error && error.message ? error.message : String(error);
    setStatus(message);
    emit('error', { message });
    return false;
  }

  state.fpsStamp = performance.now();
  state.raf = requestAnimationFrame(tick);
  return true;
}

function boot(options = {}) {
  const generation = ++state.generation;
  bootAsync(options || {}, generation);
  return generation;
}

function setItems(items, options = {}) {
  const previous = state.items;
  state.items = Array.isArray(items) ? items : Array.from(items || []);
  const addedIds = idList(options.addedIds);
  if (options.addedId) addedIds.push(options.addedId);
  const removedIds = idList(options.removedIds);
  const compartments = [];

  for (const id of addedIds) {
    state.pendingAddIds.add(id);
    const added = state.items.find((item) => item.id === id);
    if (added) compartments.push(compartmentFor(added));
  }

  if (removedIds.length) {
    for (const id of removedIds) {
      const gone = previous.find((item) => item.id === id);
      const sprite = state.sprites.get(id);
      if (gone) compartments.push(compartmentFor(gone));
      else if (sprite && sprite.userData.compartment) {
        compartments.push(sprite.userData.compartment);
      }
    }
  }

  if (compartments.length) scheduleDoorSequence(compartments);
  rebuildItems();
  emit('items', {
    count: state.items.length,
    addedIds,
    removedIds,
  });
}

function playAddAnimation(item) {
  if (!item) return;
  const next = state.items.filter((entry) => entry.id !== item.id);
  next.push(item);
  setItems(next, { addedIds: [item.id] });
}

function setPaused(paused) {
  state.paused = !!paused;
  if (!state.paused && !state.raf && !state.disposed) {
    state.lastFrame = 0;
    state.raf = requestAnimationFrame(tick);
  }
}

function cleanup() {
  state.disposed = true;
  if (state.raf) cancelAnimationFrame(state.raf);
  state.raf = 0;
  if (state.resizeObserver) {
    state.resizeObserver.disconnect();
    state.resizeObserver = null;
  }
  if (state.renderer) {
    state.renderer.domElement.removeEventListener('pointerdown', onPointerDown);
  }
  for (const sprite of state.sprites.values()) {
    if (sprite.material.map) sprite.material.map.dispose();
    sprite.material.dispose();
  }
  state.sprites.clear();
  state.pendingAddIds.clear();
  state.autoClose = null;
  if (state.root) {
    state.root.traverse((child) => {
      if (child.geometry) child.geometry.dispose();
      if (child.material) {
        const materials = Array.isArray(child.material) ? child.material : [child.material];
        for (const material of materials) material.dispose();
      }
    });
  }
  if (state.controls) state.controls.dispose();
  if (state.renderer) {
    state.renderer.dispose();
    if (state.renderer.domElement && state.renderer.domElement.parentNode) {
      state.renderer.domElement.parentNode.removeChild(state.renderer.domElement);
    }
  }
  state.renderer = null;
  state.scene = null;
  state.camera = null;
  state.controls = null;
  state.root = null;
}

function dispose(generation) {
  if (typeof generation !== 'number' || generation !== state.generation) {
    return;
  }
  state.generation += 1;
  cleanup();
  emit('disposed');
}

const api = {
  boot,
  dispose,
  setItems,
  playAddAnimation,
  setPaused,
  toggleDoor,
  openDoor: (which) => {
    state.autoClose = null;
    setDoorTarget(which, true);
  },
  closeDoor: (which) => {
    state.autoClose = null;
    setDoorTarget(which, false);
  },
  openAll: () => {
    state.autoClose = null;
    setDoorTarget('main', true);
    setDoorTarget('freezer', true);
  },
  closeAll: () => {
    state.autoClose = null;
    setDoorTarget('main', false);
    setDoorTarget('freezer', false);
  },
  getState: () => ({
    fps: state.fps,
    camera: state.camera
      ? { position: state.camera.position.toArray(), aspect: state.camera.aspect }
      : null,
    doors: {
      main: { ...state.doors.main },
      freezer: { ...state.doors.freezer },
    },
    itemCount: state.items.length,
    items: state.items.map((item) => ({
      id: item.id,
      name: item.name,
      quantity: item.quantity,
      category: item.category,
      expired: !!item.expired,
      expiringSoon: !!item.expiringSoon,
      daysUntilExpiry: item.daysUntilExpiry ?? null,
    })),
    shelves: [...state.sprites.entries()].map(([id, sprite]) => ({
      id,
      shelfId: sprite.userData.slot ? sprite.userData.slot.shelfId : null,
      compartment: sprite.userData.compartment || null,
      removing: !!sprite.userData.remove,
    })),
    hierarchy: {
      body: state.body ? state.body.name : null,
      doorMain: state.doorMain ? state.doorMain.name : null,
      doorFreezer: state.doorFreezer ? state.doorFreezer.name : null,
    },
  }),
};

window.FridgeChefSmartFridge = api;
window.FridgeChefSmartFridgeBoot = (options) => api.boot(options || {});

export default api;
