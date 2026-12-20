// 7x Kingdom na web: roda o código Luau de verdade do jogo (compilado com o Luau em WebAssembly)
// e desenha o que ele monta: peças 3D com three.js e a interface (ScreenGui) em HTML.
import * as THREE from 'https://cdn.jsdelivr.net/npm/three@0.160.0/build/three.module.js';

const $ = (id) => document.getElementById(id);
const lbar = $('lbar'), lmsg = $('lmsg'), lerr = $('lerr');
const say = (t, p) => { lmsg.textContent = t; if (p !== undefined) lbar.style.width = Math.round(p * 100) + '%'; };
const toast = (t, ms = 2500) => { const e = $('toast'); e.textContent = t; e.style.display = 'block'; clearTimeout(toast.h); toast.h = setTimeout(() => (e.style.display = 'none'), ms); };
const store = {
  get(k) { try { return localStorage.getItem(k); } catch (e) { return null; } },
  set(k, v) { try { localStorage.setItem(k, v); return true; } catch (e) { return false; } },
  del(k) { try { localStorage.removeItem(k); } catch (e) {} },
};
const SAVE_KEY = '7xk-save-v1';
window.addEventListener('error', (e) => { lerr.textContent += (e.message || e) + '\n'; });
window.addEventListener('unhandledrejection', (e) => { lerr.textContent += String(e.reason && e.reason.stack || e.reason) + '\n'; });

// ---------------------------------------------------------------- carga
async function fetchBytes(url, onp) {
  const r = await fetch(url);
  if (!r.ok) throw new Error('não achei ' + url);
  const total = +r.headers.get('content-length') || 0;
  if (!r.body || !total) return new Uint8Array(await r.arrayBuffer());
  const rd = r.body.getReader(); const parts = []; let got = 0;
  for (;;) { const { done, value } = await rd.read(); if (done) break; parts.push(value); got += value.length; onp(Math.min(1, got / total)); }
  const all = new Uint8Array(got); let o = 0; for (const p of parts) { all.set(p, o); o += p.length; }
  return all;
}
// o jogo vem como fonte Luau (jogo.txt) e é compilado aqui
async function fetchGame(onp) {
  return { src: new TextDecoder().decode(await fetchBytes('jogo.txt', onp)) };
}
say('Baixando o jogo…', 0.05);
const [src, arteList] = await Promise.all([
  fetchGame((p) => say('Baixando o jogo… ' + Math.round(p * 100) + '%', 0.05 + p * 0.45)),
  fetch('arte.json').then((r) => r.json()).catch(() => []),
]);
// O motor (Luau) roda numa linha de execução separada quando o navegador deixa: a tela não trava
// enquanto o jogo calcula. Se não der, roda aqui mesmo.
async function startWorker(text) {
  let w;
  try { w = new Worker(new URL('./motor.js', import.meta.url), { type: 'module' }); } catch (e) { return null; }
  const alive = await new Promise((res) => {
    const to = setTimeout(() => res(false), 6000);
    w.onerror = (e) => { clearTimeout(to); console.warn('motor separado indisponível', e.message || e); res(false); };
    w.onmessage = (e) => { if (e.data.t === 'pong') { clearTimeout(to); res(true); } };
    w.postMessage({ t: 'ping' });
  });
  if (!alive) { try { w.terminate(); } catch (e) {} return null; }
  const r = await new Promise((res) => {
    w.onmessage = (e) => { if (e.data.t === 'init') res(e.data.r); };
    w.onerror = (e) => res('!erro: ' + (e.message || 'motor'));
    w.postMessage({ t: 'init', src: text });
  });
  if (r !== 'ok') throw new Error(r);
  const pend = new Map(); let seq = 0;
  w.onmessage = (e) => { const m = e.data; const f = pend.get(m.id); if (f) { pend.delete(m.id); f(m); } };
  w.onerror = (e) => { console.error('motor', e.message || e); };
  return {
    worker: true,
    call(fn, arg) {
      return new Promise((res, rej) => {
        const id = ++seq;
        pend.set(id, (m) => (m.r.startsWith('!erro:') ? rej(new Error(m.r)) : res({ r: m.r, buf: m.buf })));
        w.postMessage({ id, fn, arg });
      });
    },
  };
}
async function startLocal(text) {
  const { default: LuauModule } = await import('./luau.js');
  const M = await LuauModule({ print: (t) => console.log(t), printErr: (t) => console.warn(t) });
  const cstr = (x) => { const n = M.lengthBytesUTF8(x) + 1; const p = M._malloc(n); M.stringToUTF8(x, p, n); return p; };
  const names = {};
  const lw = (fn, arg) => { const pf = names[fn] || (names[fn] = cstr(fn)); const pa = cstr(arg); const r = M.UTF8ToString(M._lw_call(pf, pa)); M._free(pa); return r; };
  const p = cstr(text);
  const r = M.UTF8ToString(M._lw_init(p));
  M._free(p);
  if (r !== 'ok') throw new Error(r);
  return {
    worker: false,
    call(fn, arg) {
      let out;
      try { out = lw(fn, arg); } catch (e) { return Promise.reject(e); }
      if (out.startsWith('!erro:')) return Promise.reject(new Error(out));
      let buf = null;
      if (fn === 'frame' && out.startsWith('{"cn":')) { const n = parseInt(out.slice(6, 16), 10); if (n) buf = new Float32Array(M.HEAPF32.buffer, M._lw_buf(), n * 13); }
      return Promise.resolve({ r: out, buf });
    },
  };
}
say('Preparando o motor…', 0.55);
await new Promise((r) => setTimeout(r, 30));
let engine;
try { engine = (await startWorker(src.src)) || (await startLocal(src.src)); }
catch (e) { lerr.textContent = String(e.message || e); throw e; }
console.log('motor:', engine.worker ? 'separado' : 'na página');
const ARTE = {};
for (const n of arteList) ARTE[n] = 'arte/' + n + '.png';

// ---------------------------------------------------------------- 3D
const canvas = $('c');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
// celular: menos pixels, materiais mais simples, sombra mais leve e sem luzes pontuais
const MOBILE = (window.matchMedia && matchMedia('(pointer: coarse)').matches) || /Android|iPhone|iPad|Mobile/i.test(navigator.userAgent);
let DPR = Math.min(window.devicePixelRatio || 1, MOBILE ? 1.5 : 2);
renderer.setPixelRatio(DPR);
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = MOBILE ? THREE.PCFShadowMap : THREE.PCFSoftShadowMap;
renderer.shadowMap.autoUpdate = false; // a sombra é refeita só quando precisa (ver updateSun)
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.05;
renderer.outputColorSpace = THREE.SRGBColorSpace;
const scene = new THREE.Scene();
scene.background = new THREE.Color('#9cc3e6');
scene.fog = new THREE.Fog(scene.background, 900, 2600);
const camera = new THREE.PerspectiveCamera(70, 16 / 9, 0.5, 9000);
camera.matrixAutoUpdate = false;
const hemi = new THREE.HemisphereLight(0xdfefff, 0x5a5a40, 1.1);
const sun = new THREE.DirectionalLight(0xfff1d6, 2.4);
sun.castShadow = true;
sun.shadow.mapSize.set(MOBILE ? 1024 : 2048, MOBILE ? 1024 : 2048);
Object.assign(sun.shadow.camera, { left: -260, right: 260, top: 260, bottom: -260, near: 1, far: 1600 });
sun.shadow.bias = -0.0006;
sun.shadow.normalBias = 0.4;
scene.add(hemi, sun, sun.target);

const MAT = {
  Grass: 0.95, LeafyGrass: 0.95, Ground: 1, Sand: 1, Rock: 0.9, Slate: 0.85, Snow: 0.8, Concrete: 0.95, Brick: 0.9, Wood: 0.85, WoodPlanks: 0.85,
  Fabric: 1, Asphalt: 0.95, Cobblestone: 0.95, Marble: 0.4, Granite: 0.8, Pebble: 0.95, Mud: 1, Basalt: 0.9, Limestone: 0.9, Pavement: 0.95,
  Salt: 0.9, Sandstone: 0.9, CrackedLava: 0.9, SmoothPlastic: 0.55, Plastic: 0.65, Ice: 0.2, Foil: 0.3,
};
const METAL = { Metal: 1, DiamondPlate: 1, CorrodedMetal: 1, Foil: 1 };
function matGroup(m) {
  if (m === 'Neon') return 'neon';
  if (m === 'Glass' || m === 'ForceField') return 'glass';
  if (METAL[m]) return 'metal';
  const r = MAT[m] ?? 0.75;
  return r < 0.6 ? 'smooth' : 'rough';
}
const GROUPMAT = {
  rough: () => (MOBILE ? new THREE.MeshLambertMaterial({ color: 0xffffff }) : new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.92 })),
  smooth: () => (MOBILE ? new THREE.MeshLambertMaterial({ color: 0xffffff }) : new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.5 })),
  metal: () => new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.42, metalness: 0.5 }),
  neon: () => new THREE.MeshBasicMaterial({ color: 0xffffff, toneMapped: false }),
};
function wedgeGeo() {
  const g = new THREE.BufferGeometry();
  const v = [[-0.5, -0.5, -0.5], [0.5, -0.5, -0.5], [0.5, -0.5, 0.5], [-0.5, -0.5, 0.5], [-0.5, 0.5, 0.5], [0.5, 0.5, 0.5]];
  const f = [[0, 1, 2], [0, 2, 3], [3, 5, 4], [3, 2, 5], [0, 5, 1], [0, 4, 5], [0, 3, 4], [1, 5, 2]];
  const pos = []; for (const t of f) for (const i of t) pos.push(...v[i]);
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  return g.toNonIndexed ? (g.computeVertexNormals(), g) : g;
}
function cornerWedgeGeo() {
  // base quadrada e o canto alto em (+X, topo, -Z), como a CornerWedgePart do Roblox
  const g = new THREE.BufferGeometry();
  const v = [[-0.5, -0.5, -0.5], [0.5, -0.5, -0.5], [0.5, -0.5, 0.5], [-0.5, -0.5, 0.5], [0.5, 0.5, -0.5]];
  const f = [[0, 2, 1], [0, 3, 2], [1, 2, 4], [0, 1, 4], [3, 4, 2], [0, 4, 3]];
  const pos = []; for (const t of f) for (const i of t) pos.push(...v[i]);
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.computeVertexNormals();
  return g;
}
// cilindros no eixo X, como no Roblox. Peças pequenas usam versões com menos triângulos (o celular agradece)
const cylOf = (seg) => { const g = new THREE.CylinderGeometry(0.5, 0.5, 1, seg); g.rotateZ(Math.PI / 2); return g; };
const GEO = {
  Block: new THREE.BoxGeometry(1, 1, 1), Wedge: wedgeGeo(), CornerWedge: cornerWedgeGeo(),
  BallH: new THREE.SphereGeometry(0.5, 18, 12), Ball: MOBILE ? new THREE.SphereGeometry(0.5, 9, 6) : new THREE.SphereGeometry(0.5, 12, 8),
  CylinderH: cylOf(20), Cylinder: cylOf(MOBILE ? 8 : 12),
};
function lodOf(n) {
  if (n._shape !== 'Ball' && n._shape !== 'Cylinder') return '';
  const s = n.p.Size; if (!s) return '';
  return Math.max(s[0], s[1], s[2]) > 7 ? 'H' : '';
}
const PART = new Set(['Part', 'WedgePart', 'CornerWedgePart', 'MeshPart', 'TrussPart', 'Seat', 'SpawnLocation', 'UnionOperation', 'VehicleSeat']);
const GUI = new Set(['Frame', 'TextLabel', 'TextButton', 'TextBox', 'ImageLabel', 'ImageButton', 'ScrollingFrame', 'CanvasGroup', 'ViewportFrame', 'VideoFrame']);
const LAYERS = new Set(['ScreenGui', 'BillboardGui', 'SurfaceGui']);
const MODS = new Set(['UIListLayout', 'UIGridLayout', 'UIPadding', 'UICorner', 'UIStroke', 'UIGradient', 'UIScale', 'UISizeConstraint', 'UIAspectRatioConstraint', 'UITextSizeConstraint', 'UIPageLayout', 'UIFlexItem', 'UITableLayout']);
const LIGHTS = new Set(['PointLight', 'SpotLight', 'SurfaceLight']);

// baldes de instâncias: uma malha (InstancedMesh) por forma + material + pedaço do mapa
const buckets = new Map();
const CHUNK = 320;
function shapeOf(n) {
  if (n.c === 'WedgePart') return 'Wedge';
  if (n.c === 'CornerWedgePart') return 'CornerWedge';
  const s = n.p.Shape;
  return s === 'Ball' || s === 'Cylinder' ? s : 'Block';
}
function getBucket(key, shape, group, noShadow) {
  let b = buckets.get(key);
  if (!b) {
    const mat = (b = null, GROUPMAT[group]());
    const mesh = new THREE.InstancedMesh(GEO[shape], mat, 64);
    mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
    mesh.count = 0; mesh.castShadow = group !== 'neon' && !noShadow; mesh.receiveShadow = group !== 'neon';
    mesh.setColorAt(0, new THREE.Color(1, 1, 1));
    b = { key, mesh, list: [], cap: 64, dirty: true, bounds: true };
    scene.add(mesh);
    buckets.set(key, b);
  }
  return b;
}
function growBucket(b) {
  const cap = b.cap * 2;
  const old = b.mesh;
  const mesh = new THREE.InstancedMesh(old.geometry, old.material, cap);
  mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
  mesh.instanceMatrix.array.set(old.instanceMatrix.array);
  mesh.setColorAt(0, new THREE.Color(1, 1, 1));
  mesh.instanceColor.array.set(old.instanceColor.array);
  mesh.count = old.count; mesh.castShadow = old.castShadow; mesh.receiveShadow = old.receiveShadow;
  scene.remove(old); old.dispose();
  scene.add(mesh);
  b.mesh = mesh; b.cap = cap;
}
const tmpC = new THREE.Color();
function writeMatrix(arr, o, n) { return writeMatrixCF(arr, o, n, n.p.CFrame); }
function writeMatrixCF(arr, o, n, c) {
  const s = n.p.Size;
  if (!c || !s) return false;
  let sx = s[0], sy = s[1], sz = s[2];
  const sh = n._shape;
  if (sh === 'Ball') { const d = Math.min(sx, sy, sz); sx = sy = sz = d; }
  else if (sh === 'Cylinder') { const d = Math.min(sy, sz); sy = sz = d; }
  arr[o] = c[3] * sx; arr[o + 1] = c[6] * sx; arr[o + 2] = c[9] * sx; arr[o + 3] = 0;
  arr[o + 4] = c[4] * sy; arr[o + 5] = c[7] * sy; arr[o + 6] = c[10] * sy; arr[o + 7] = 0;
  arr[o + 8] = c[5] * sz; arr[o + 9] = c[8] * sz; arr[o + 10] = c[11] * sz; arr[o + 11] = 0;
  arr[o + 12] = c[0]; arr[o + 13] = c[1]; arr[o + 14] = c[2]; arr[o + 15] = 1;
  return true;
}
const matCache = {};
function soloMaterial(col, m, t) {
  const k = col + m + Math.round(t * 20);
  if (matCache[k]) return matCache[k];
  const g = matGroup(m);
  const mat = g === 'neon' ? new THREE.MeshBasicMaterial({ color: col, toneMapped: false }) : MOBILE && g !== 'glass' && g !== 'metal' ? new THREE.MeshLambertMaterial({ color: col }) : new THREE.MeshStandardMaterial({ color: col, roughness: g === 'metal' ? 0.42 : g === 'glass' ? 0.1 : 0.8, metalness: g === 'metal' ? 0.5 : 0 });
  const tt = m === 'Glass' ? Math.max(t, 0.35) : t;
  if (tt > 0) { mat.transparent = true; mat.opacity = Math.max(0.04, 1 - tt); mat.depthWrite = tt < 0.5; }
  return (matCache[k] = mat);
}
const flagTex = {};
function flagMaterials(n, base) {
  const [nm, a, b, flip] = String(n.p._fl).split(':');
  const x0 = +a || 0, x1 = +b || 1;
  if (!flagTex[nm]) {
    const ft = (flagTex[nm] = { tex: null, clones: [] });
    ft.tex = new THREE.TextureLoader().load('bandeiras/' + nm + '.png', () => { ft.ok = true; for (const c of ft.clones) c.needsUpdate = true; });
    ft.tex.colorSpace = THREE.SRGBColorSpace; ft.tex.wrapS = THREE.RepeatWrapping;
  }
  const face = (mirror) => {
    const ft = flagTex[nm];
    const tx = ft.tex.clone();
    if (ft.ok) tx.needsUpdate = true; else ft.clones.push(tx);
    if (mirror) { tx.repeat.set(-(x1 - x0), 1); tx.offset.set(x1, 0); } else { tx.repeat.set(x1 - x0, 1); tx.offset.set(x0, 0); }
    return new THREE.MeshStandardMaterial({ map: tx, roughness: 1, side: THREE.DoubleSide });
  };
  const m = [base, base, base, base, base, base];
  const s = n.p.Size || [1, 1, 1];
  const f = flip === '1';
  if (s[0] <= s[1] && s[0] <= s[2]) { m[1] = face(f); m[0] = face(!f); } else { m[5] = face(f); m[4] = face(!f); }
  return m;
}
// em que "mundo" a peça está: o workspace ou uma janela 3D (ViewportFrame)
function worldOf(n) {
  for (let a = n.parent; a; a = a.parent) {
    if (a.id === ROOT.ws) return 'ws';
    if (a.c === 'ViewportFrame') return a;
    if (a.id === ROOT.gui || a.id === ROOT.light) return null;
  }
  return null;
}
function partRemove(n) {
  const v = n._v;
  if (!v) return;
  if (v.b) {
    const b = v.b, i = v.i, last = b.list.length - 1;
    if (i !== last) {
      const m = b.list[last];
      b.list[i] = m; m._v.i = i;
      b.mesh.instanceMatrix.array.copyWithin(i * 16, last * 16, last * 16 + 16);
      b.mesh.instanceColor.array.copyWithin(i * 3, last * 3, last * 3 + 3);
    }
    b.list.pop();
    b.mesh.count = b.list.length;
    b.dirty = b.bounds = true;
  } else if (v.mesh) {
    v.mesh.parent && v.mesh.parent.remove(v.mesh);
  }
  n._v = null;
}
const solo = new Set();
function partAdd(n, world) {
  partRemove(n);
  if (world !== 'ws' && !world._vf) return; // a janela 3D ainda não foi montada: ela mesma adiciona as peças depois
  const p = n.p;
  n._shape = shapeOf(n);
  n._lod = lodOf(n);
  const t = p.Transparency || 0;
  if (t >= 0.98 || !p.Size) { n._v = { none: true }; return; }
  const col = p.Color || '#a3a2a5';
  const m = p.Material || 'Plastic';
  const g = matGroup(m);
  if (world === 'ws' && t < 0.02 && g !== 'glass' && !p._fl) {
    const c = p.CFrame || [0, 0, 0];
    const ns = p.CastShadow === false;
    const key = n._shape + n._lod + '|' + g + '|' + Math.floor(c[0] / CHUNK) + ',' + Math.floor(c[2] / CHUNK) + (ns ? '|ns' : '');
    const b = getBucket(key, n._shape + n._lod, g, ns);
    if (b.list.length >= b.cap) growBucket(b);
    const i = b.list.length;
    b.list.push(n);
    n._v = { b, i };
    b.mesh.count = b.list.length;
    writeMatrix(b.mesh.instanceMatrix.array, i * 16, n);
    tmpC.set(col); tmpC.toArray(b.mesh.instanceColor.array, i * 3);
    b.dirty = b.bounds = true;
    return;
  }
  const mat = soloMaterial(col, m, t);
  const mesh = new THREE.Mesh(GEO[n._shape + n._lod], p._fl && n._shape === 'Block' ? flagMaterials(n, mat) : mat);
  mesh.matrixAutoUpdate = false;
  writeMatrix(mesh.matrix.elements, 0, n);
  mesh.castShadow = t < 0.5 && g !== 'neon' && p.CastShadow !== false;
  mesh.receiveShadow = true;
  (world === 'ws' ? scene : world._vf.scene).add(mesh);
  if (world !== 'ws') world._vf.dirty = true;
  n._v = { mesh, world };
}
function partMove(n) {
  const v = n._v;
  if (!v) return;
  if (v.b) { writeMatrix(v.b.mesh.instanceMatrix.array, v.i * 16, n); v.b.dirty = v.b.bounds = true; }
  else if (v.mesh) { writeMatrix(v.mesh.matrix.elements, 0, n); if (v.world && v.world !== 'ws') v.world._vf.dirty = true; }
}
function partColor(n) {
  const v = n._v;
  if (v && v.b) { tmpC.set(n.p.Color || '#a3a2a5'); tmpC.toArray(v.b.mesh.instanceColor.array, v.i * 3); v.b.dirty = true; return true; }
  return false;
}
function flushBuckets() {
  for (const b of buckets.values()) {
    if (b.dirty) {
      b.mesh.instanceMatrix.needsUpdate = true;
      if (b.mesh.instanceColor) b.mesh.instanceColor.needsUpdate = true;
      b.dirty = false;
    }
    if (b.bounds) { b.mesh.computeBoundingSphere(); b.bounds = false; }
  }
}

// ---------------------------------------------------------------- terreno (mapa de alturas em ladrilhos)
const TDEF = { Water: '2f6f9a', Grass: '6f8f45', LeafyGrass: '55803a', Ground: '8f7f55', Rock: '86847a', Snow: 'f0f4f6', Sand: 'c9b17d', Mud: '6a5a3a', Asphalt: '505050', Slate: '3f4f55', Sandstone: 'b78e5a', Concrete: '8b8b8b', Cobblestone: '7a7a6e', Basalt: '3a3a3a', Glacier: 'b8d8e8', Ice: 'c8e0ee', Salt: 'e8e2d4', Limestone: 'cfc7a8', Pavement: '8a8a85', CrackedLava: '8a4a2a', Brick: '8a4a3a', WoodPlanks: '8a6a3a', Granite: '8a8580', Pebble: '8a8a80', Marble: 'e0dcd0' };
const tcolor = Object.assign({}, TDEF);
const TS = 64, CS = 4; // 64 células de 4 studs por ladrilho
const tiles = new Map();
const matIds = ['Air'], matIdx = { Air: 0 };
function tileOf(tx, tz) {
  const k = tx + ',' + tz;
  let t = tiles.get(k);
  if (!t) {
    t = { tx, tz, h: new Float32Array((TS + 1) * (TS + 1)).fill(NaN), m: new Uint8Array((TS + 1) * (TS + 1)), w: new Float32Array((TS + 1) * (TS + 1)).fill(NaN), dirty: true, mesh: null, water: null };
    tiles.set(k, t);
  }
  return t;
}
function opBounds(o) {
  if (o.k === 'ball') return [o.p[0] - o.r, o.p[1] - o.r, o.p[2] - o.r, o.p[0] + o.r, o.p[1] + o.r, o.p[2] + o.r];
  const c = o.c, s = o.s, r = [Infinity, Infinity, Infinity, -Infinity, -Infinity, -Infinity];
  for (const a of [-0.5, 0.5]) for (const b of [-0.5, 0.5]) for (const d of [-0.5, 0.5]) {
    const lx = a * s[0], ly = b * s[1], lz = d * s[2];
    const x = c[0] + c[3] * lx + c[4] * ly + c[5] * lz, y = c[1] + c[6] * lx + c[7] * ly + c[8] * lz, z = c[2] + c[9] * lx + c[10] * ly + c[11] * lz;
    if (x < r[0]) r[0] = x; if (y < r[1]) r[1] = y; if (z < r[2]) r[2] = z; if (x > r[3]) r[3] = x; if (y > r[4]) r[4] = y; if (z > r[5]) r[5] = z;
  }
  return r;
}
// intervalo [baixo, alto] da forma na vertical que passa por (x, z), ou null
function spanAt(o, x, z) {
  if (o.k === 'ball') {
    const dx = x - o.p[0], dz = z - o.p[2], q = o.r * o.r - dx * dx - dz * dz;
    if (q < 0) return null; const h = Math.sqrt(q); return [o.p[1] - h, o.p[1] + h];
  }
  const c = o.c, s = o.s;
  // reta vertical no espaço local da forma: origem (x, 0, z), direção (0, 1, 0)
  const vx = x - c[0], vy = -c[1], vz = z - c[2];
  const ox = c[3] * vx + c[6] * vy + c[9] * vz, oy = c[4] * vx + c[7] * vy + c[10] * vz, oz = c[5] * vx + c[8] * vy + c[11] * vz;
  const dx = c[6], dy = c[7], dz = c[8];
  let t0 = -Infinity, t1 = Infinity;
  const slab = (o1, d1, h) => {
    if (Math.abs(d1) < 1e-9) return o1 >= -h && o1 <= h;
    let a = (-h - o1) / d1, b = (h - o1) / d1; if (a > b) { const tt = a; a = b; b = tt; }
    if (a > t0) t0 = a; if (b < t1) t1 = b; return t0 <= t1;
  };
  if (!slab(ox, dx, s[0] / 2) || !slab(oy, dy, s[1] / 2) || !slab(oz, dz, s[2] / 2)) return null;
  if (o.k === 'cyl') {
    // cilindro em pé (eixo Y local): o raio confere no meio do trecho
    const tm = (t0 + t1) / 2, lx = ox + dx * tm, lz = oz + dz * tm;
    if (lx * lx + lz * lz > (s[0] / 2) ** 2) return null;
  } else if (o.k === 'wedge') {
    // rampa: y_local <= -sy/2 + sy*(z_local/sz + 0.5)  →  plano  y - (sy/sz) z <= 0
    const k = s[1] / s[2];
    const f0 = oy - k * oz, fd = dy - k * dz;
    if (Math.abs(fd) < 1e-9) { if (f0 > 0) return null; }
    else {
      const tp = -f0 / fd;
      if (fd > 0) { if (tp < t1) t1 = tp; } else if (tp > t0) t0 = tp;
      if (t0 > t1) return null;
    }
  }
  return [t0, t1];
}
function terrainAdd(ops) {
  for (const o of ops) {
    if (o.k === 'cyl') { /* FillCylinder chega como cyl com size (2r, h, 2r) */ }
    const bb = opBounds(o);
    const id = matIdx[o.m] ?? (matIds.push(o.m), (matIdx[o.m] = matIds.length - 1));
    const air = o.m === 'Air', water = o.m === 'Water';
    const tx0 = Math.floor(bb[0] / (TS * CS)), tx1 = Math.floor(bb[3] / (TS * CS));
    const tz0 = Math.floor(bb[2] / (TS * CS)), tz1 = Math.floor(bb[5] / (TS * CS));
    for (let tx = tx0; tx <= tx1; tx++) for (let tz = tz0; tz <= tz1; tz++) {
      const t = tileOf(tx, tz);
      const bx = tx * TS * CS, bz = tz * TS * CS;
      const i0 = Math.max(0, Math.ceil((bb[0] - bx) / CS)), i1 = Math.min(TS, Math.floor((bb[3] - bx) / CS));
      const k0 = Math.max(0, Math.ceil((bb[2] - bz) / CS)), k1 = Math.min(TS, Math.floor((bb[5] - bz) / CS));
      let touched = false;
      for (let i = i0; i <= i1; i++) for (let k = k0; k <= k1; k++) {
        const sp = spanAt(o, bx + i * CS, bz + k * CS);
        if (!sp) continue;
        const n = i * (TS + 1) + k;
        touched = true;
        if (air) {
          if (!isNaN(t.h[n]) && t.h[n] > sp[0]) { t.h[n] = sp[0] < -30 ? NaN : sp[0]; }
          if (!isNaN(t.w[n]) && t.w[n] > sp[0]) t.w[n] = sp[0] < -30 ? NaN : sp[0];
        } else if (water) {
          if (isNaN(t.w[n]) || sp[1] > t.w[n]) t.w[n] = sp[1];
        } else {
          if (isNaN(t.h[n]) || sp[1] >= t.h[n] - 0.01) { t.h[n] = sp[1]; t.m[n] = id; }
          if (!isNaN(t.w[n]) && t.w[n] <= sp[1]) t.w[n] = NaN;
        }
      }
      if (touched) t.dirty = true;
    }
  }
}
const terrMat = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.95 });
const waterMat = new THREE.MeshStandardMaterial({ color: 0x3f7fa8, roughness: 0.15, metalness: 0.1, transparent: true, opacity: 0.82 });
function buildTile(t) {
  t.dirty = false;
  const N = TS + 1, bx = t.tx * TS * CS, bz = t.tz * TS * CS;
  const pos = new Float32Array(N * N * 3), col = new Float32Array(N * N * 3);
  const cols = matIds.map((nm) => new THREE.Color('#' + (tcolor[nm] || '888888')));
  const h = t.h;
  for (let i = 0; i < N; i++) for (let k = 0; k < N; k++) {
    const n = i * N + k;
    let y = h[n];
    if (isNaN(y)) y = -14;
    pos[n * 3] = bx + i * CS; pos[n * 3 + 1] = y; pos[n * 3 + 2] = bz + k * CS;
    const cc = cols[t.m[n]] || cols[0];
    const j = 1 + ((Math.sin((bx + i * CS) * 12.9898 + (bz + k * CS) * 78.233) * 43758.5453) % 1) * 0.06;
    col[n * 3] = cc.r * j; col[n * 3 + 1] = cc.g * j; col[n * 3 + 2] = cc.b * j;
  }
  const idx = [];
  for (let i = 0; i < N - 1; i++) for (let k = 0; k < N - 1; k++) {
    const a = i * N + k, b = (i + 1) * N + k;
    if (isNaN(h[a]) && isNaN(h[b]) && isNaN(h[a + 1]) && isNaN(h[b + 1])) continue;
    idx.push(a, a + 1, b, b, a + 1, b + 1);
  }
  if (t.mesh) { scene.remove(t.mesh); t.mesh.geometry.dispose(); t.mesh = null; }
  if (idx.length) {
    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    geo.setAttribute('color', new THREE.BufferAttribute(col, 3));
    geo.setIndex(idx);
    geo.computeVertexNormals();
    t.mesh = new THREE.Mesh(geo, terrMat);
    t.mesh.receiveShadow = true; t.mesh.castShadow = false;
    scene.add(t.mesh);
  }
  // água: um plano no nível mais alto de água do ladrilho
  let wl = -Infinity;
  for (let n = 0; n < N * N; n++) if (!isNaN(t.w[n]) && t.w[n] > wl) wl = t.w[n];
  if (t.water) { scene.remove(t.water); t.water.geometry.dispose(); t.water = null; }
  if (wl > -Infinity) {
    const g = new THREE.PlaneGeometry(TS * CS, TS * CS); g.rotateX(-Math.PI / 2);
    t.water = new THREE.Mesh(g, waterMat);
    t.water.position.set(bx + TS * CS / 2, wl - 0.6, bz + TS * CS / 2);
    t.water.receiveShadow = true;
    scene.add(t.water);
  }
}
let terrPending = 0;
function flushTerrain(budget) {
  const t0 = performance.now();
  for (const t of tiles.values()) {
    if (t.dirty) { buildTile(t); if (performance.now() - t0 > budget) return; }
  }
}
function terrainReset() {
  for (const t of tiles.values()) { if (t.mesh) scene.remove(t.mesh); if (t.water) scene.remove(t.water); }
  tiles.clear();
}

// ---------------------------------------------------------------- árvore de instâncias espelhada
const nodes = new Map();
const ROOT = {};
function mkNode(id, c, p) { return { id, c, p: p || {}, parent: null, kids: [] }; }
function attach(n, par) {
  if (n.parent) { const k = n.parent.kids; const i = k.indexOf(n); if (i >= 0) k.splice(i, 1); }
  n.parent = par || null;
  if (par) par.kids.push(n);
}
function removeTree(n) {
  if (n.id === ROOT.ws || n.id === ROOT.gui || n.id === ROOT.light) { console.warn('raiz removida?', n.c); return; }
  for (const k of n.kids.slice()) removeTree(k);
  nodes.delete(n.id);
  if (n._v) partRemove(n);
  if (n._el) { n._el.remove(); n._el = null; }
  if (n._bb) { bbs.delete(n); }
  if (n._vf) { vfs.delete(n); }
  if (n._light) { lightNodes.delete(n); }
  if (n.parent) { const k = n.parent.kids; const i = k.indexOf(n); if (i >= 0) k.splice(i, 1); markGui(n.parent, MODS.has(n.c)); }
  n.parent = null;
}
const guiDirty = new Set();
function markGui(n, layout) {
  if (!n) return;
  if (GUI.has(n.c) || LAYERS.has(n.c)) guiDirty.add(n);
  if (layout) for (const k of n.kids) if (GUI.has(k.c)) guiDirty.add(k);
}
// coloca o nó no seu lugar de desenho (peça 3D, elemento de interface, luz)
function place(n) {
  if (PART.has(n.c)) { const w = worldOf(n); if (w) partAdd(n, w); else partRemove(n); }
  else if (GUI.has(n.c) || LAYERS.has(n.c)) guiDirty.add(n);
  else if (MODS.has(n.c)) markGui(n.parent, n.c === 'UIListLayout' || n.c === 'UIGridLayout' || n.c === 'UIPageLayout');
  else if (LIGHTS.has(n.c)) lightNodes.add(n);
  if (n.c === 'ViewportFrame' || n.c === 'WorldModel' || n.c === 'Model' || n.c === 'Folder') for (const k of n.kids) placeTree(k);
}
function placeTree(n) { place(n); for (const k of n.kids) if (!(n.c === 'ViewportFrame' || n.c === 'WorldModel' || n.c === 'Model' || n.c === 'Folder')) placeTree(k); }
function applyDiff(d) {
  for (const id of d.d) { const n = nodes.get(id); if (n) removeTree(n); }
  const fresh = [];
  for (const [id, c, pid, props] of d.n) {
    const old = nodes.get(id); if (old) removeTree(old);
    const n = mkNode(id, c, props);
    nodes.set(id, n);
    attach(n, nodes.get(pid));
    fresh.push(n);
  }
  for (const n of fresh) place(n);
  for (const [id, pid, props] of d.u) {
    const n = nodes.get(id);
    if (!n) continue;
    let geom = false, col = false, other = false;
    for (const k in props) {
      const v = props[k];
      if (v === null) delete n.p[k]; else n.p[k] = v;
      if (k === 'CFrame' || k === 'Size') geom = true;
      else if (k === 'Color') col = true;
      else other = true;
    }
    if (pid >= 0) {
      const par = nodes.get(pid);
      const oldPar = n.parent;
      attach(n, par);
      if (oldPar) markGui(oldPar, true);
      placeTree(n);
      continue;
    }
    if (PART.has(n.c)) {
      if (other || (props.Size && n._shape !== 'Block')) { const w = worldOf(n); if (w) partAdd(n, w); }
      else { if (geom) partMove(n); if (col && !partColor(n)) { const w = worldOf(n); if (w) partAdd(n, w); } }
    } else place(n);
    if (n.c === 'Lighting') lightingDirty = true;
  }
  // CFrames das animações: em binário, direto da memória do Luau (13 floats por peça)
  if (d.cn && d._buf) {
    const f = d._buf;
    for (let i = 0; i < f.length; i += 13) {
      const n = nodes.get(f[i]);
      if (!n) continue;
      const cf = n.p.CFrame || (n.p.CFrame = new Array(12));
      if (n._v && n._v.b) {
        // guarda de onde a peça sai, para o desenho deslizar até o novo lugar entre os passos do jogo
        if (!n._from) n._from = new Float32Array(12);
        for (let j = 0; j < 12; j++) n._from[j] = cf[j] === undefined ? f[i + 1 + j] : cf[j];
        moving.add(n);
      }
      for (let j = 0; j < 12; j++) cf[j] = f[i + 1 + j];
      if (n._v && !n._v.b) partMove(n);
    }
  }
}
// interpolação: entre dois passos do jogo, as peças em movimento deslizam (a tela anda a 60 quadros)
const moving = new Set();
const lerpCF = new Array(12);
function interpolate(k) {
  if (!moving.size) return;
  for (const n of moving) {
    const v = n._v;
    if (!v || !v.b || !n._from) { moving.delete(n); continue; }
    const a = n._from, b = n.p.CFrame;
    // saltos grandes (teletransporte) não deslizam
    const jump = Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2]) > 40;
    const kk = jump ? 1 : k;
    for (let j = 0; j < 12; j++) lerpCF[j] = a[j] + (b[j] - a[j]) * kk;
    writeMatrixCF(v.b.mesh.instanceMatrix.array, v.i * 16, n, lerpCF);
    v.b.dirty = true;
    if (k >= 1) moving.delete(n);
  }
}

// ---------------------------------------------------------------- interface (ScreenGui → HTML)
const guiRoot = $('gui'), bbRoot = $('bb');
const FONT = {
  Oswald: '"Oswald", "Arial Narrow", "Roboto Condensed", system-ui, sans-serif',
  GothamBold: 'system-ui, -apple-system, "Segoe UI", Roboto, sans-serif',
  Merriweather: 'Georgia, "Times New Roman", serif',
  GrenzeGotisch: 'Georgia, serif',
  SpecialElite: '"Courier New", monospace',
  Code: 'ui-monospace, monospace', RobotoMono: 'ui-monospace, monospace',
};
const defFont = 'system-ui, -apple-system, "Segoe UI", Roboto, "Noto Color Emoji", sans-serif';
function rgba(hex, tr) {
  if (!hex) return null;
  const h = hex.replace('#', '');
  return `rgba(${parseInt(h.slice(0, 2), 16)},${parseInt(h.slice(2, 4), 16)},${parseInt(h.slice(4, 6), 16)},${1 - (tr || 0)})`;
}
const calc = (s, o) => (s ? `calc(${s * 100}% + ${o}px)` : `${o}px`);
const kid = (n, c) => { for (const k of n.kids) if (k.c === c) return k; return null; };
function richHtml(str) {
  let out = '';
  const re = /<[^<>]*>/g; let last = 0, m;
  const esc = (s) => s.replace(/</g, '&lt;').replace(/>/g, '&gt;');
  while ((m = re.exec(str))) {
    out += esc(str.slice(last, m.index)); last = re.lastIndex;
    const tag = m[0].slice(1, -1).trim(); const low = tag.toLowerCase();
    if (/^\/?(b|i|u|s|sub|sup)$/.test(low)) out += '<' + low + '>';
    else if (/^br\s*\/?$/.test(low)) out += '<br>';
    else if (low.startsWith('font') || low.startsWith('stroke') || low.startsWith('mark') || low === 'uc' || low === 'uppercase' || low === 'sc' || low === 'smallcaps') {
      let st = '';
      const col = /color\s*=\s*["']([^"']+)["']/i.exec(tag); if (col && low.startsWith('font')) st += `color:${col[1].startsWith('rgb') ? col[1] : col[1]};`;
      const sz = /size\s*=\s*["'](\d+)["']/i.exec(tag); if (sz) st += `font-size:${sz[1]}px;`;
      const wt = /weight\s*=\s*["'](\w+)["']/i.exec(tag); if (wt) st += `font-weight:${/bold|heavy|semi/i.test(wt[1]) ? 700 : /^\d+$/.test(wt[1]) ? wt[1] : 400};`;
      const tr = /transparency\s*=\s*["']([\d.]+)["']/i.exec(tag); if (tr && low.startsWith('font')) st += `opacity:${1 - +tr[1]};`;
      if (low === 'uc' || low === 'uppercase') st += 'text-transform:uppercase;';
      if (low === 'sc' || low === 'smallcaps') st += 'font-variant:small-caps;';
      if (low.startsWith('mark') && col) st += `background:${col[1]};`;
      out += `<span style="${st}">`;
    } else if (/^\/(font|stroke|mark|uc|uppercase|sc|smallcaps)$/.test(low)) out += '</span>';
  }
  return out + esc(str.slice(last));
}
const inputQ = [];
const fitNodes = new Set(), sizeNodes = new Set();
function isHit(n) {
  const c = n.c;
  // só botões e caixas de texto recebem o toque; o resto deixa passar (como Frame com Active desligado)
  return c === 'TextButton' || c === 'ImageButton' || c === 'TextBox';
}
function layerOf(n) {
  for (let a = n; a; a = a.parent) if (LAYERS.has(a.c)) return a;
  return null;
}
function styleLayer(n) {
  let el = n._el;
  const p = n.p;
  if (!el) {
    el = n._el = document.createElement('div');
    el.className = 'g';
    el._inner = el;
    if (n.c === 'BillboardGui') { bbs.add(n); n._bb = true; bbRoot.appendChild(el); }
    else if (n.c === 'SurfaceGui') { el.style.display = 'none'; bbRoot.appendChild(el); }
  }
  if (n.c === 'ScreenGui') {
    const par = n.parent && n.parent._el ? n.parent._el._inner : guiRoot;
    if (n.parent && n.parent.id !== ROOT.gui && !n.parent._el) { el.style.display = 'none'; return; }
    if (el.parentNode !== par) par.appendChild(el);
    el.style.cssText = `left:0;top:0;width:100%;height:100%;z-index:${(p.DisplayOrder || 0) + 1};display:${p.Enabled === false ? 'none' : 'block'};`;
  } else if (n.c === 'BillboardGui') {
    el.style.display = p.Enabled === false ? 'none' : '';
    el.style.pointerEvents = 'none';
  }
}
function styleGui(n) {
  if (LAYERS.has(n.c)) return styleLayer(n);
  const par = n.parent;
  if (!par || !par._el) { if (n._el) n._el.remove(); return; }
  const p = n.p;
  let el = n._el;
  if (!el) {
    el = n._el = document.createElement('div');
    el.className = 'g';
    el._node = n;
    const inner = document.createElement('div');
    inner.className = 'in';
    el.appendChild(inner);
    el._inner = inner;
    if (n.c === 'ScrollingFrame') {
      el.classList.add('sc');
      scrollers.add(n);
      el.addEventListener('scroll', () => {
        // só conta como rolagem do jogador se ele estiver mexendo na interface agora (senão é o navegador ajustando)
        if (!guiActive()) return;
        el._userScroll = true;
        el._want = [el.scrollLeft, el.scrollTop];
        n.p.CanvasPosition = el._want;
        inputQ.push(`s ${n.id} ${Math.round(el.scrollLeft)} ${Math.round(el.scrollTop)}`);
      }, { passive: true });
    }
  }
  const pinner = par._el._inner;
  if (el.parentNode !== pinner) pinner.appendChild(el);
  const layoutNode = kid(par, 'UIListLayout') || kid(par, 'UIGridLayout');
  const playout = layoutNode ? layoutNode.c : null;
  const st = el.style;
  st.cssText = '';
  if (p.Visible === false) { st.display = 'none'; return; }
  const size = p.Size || [0, 0, 0, 0], pos = p.Position || [0, 0, 0, 0], ap = p.AnchorPoint || [0, 0];
  const auto = p.AutomaticSize || 'None';
  const pad = kid(n, 'UIPadding'), list = kid(n, 'UIListLayout'), grid = kid(n, 'UIGridLayout'), sc = kid(n, 'UIScale');
  const corner = kid(n, 'UICorner'), stroke = kid(n, 'UIStroke'), grad = kid(n, 'UIGradient'), szc = kid(n, 'UISizeConstraint'), ar = kid(n, 'UIAspectRatioConstraint');
  const inFlow = !!playout;
  // no Roblox o UIPadding do pai recua também os filhos soltos (posição e tamanho medidos na área de dentro);
  // no CSS um filho absoluto ignora o padding do pai, então a conta é feita aqui
  const ppad = inFlow ? null : kid(par, 'UIPadding');
  let cx = calc, cy = calc, sx = calc, sy = calc;
  if (ppad) {
    const pv = (k) => { const v = ppad.p[k]; return v ? (v[0] ? `${v[0] * 100}%` : `${v[1]}px`) : '0px'; };
    const pl = pv('PaddingLeft'), pr = pv('PaddingRight'), pt = pv('PaddingTop'), pb = pv('PaddingBottom');
    if (pl !== '0px' || pr !== '0px') {
      sx = (s, o) => (s ? `calc(${s} * (100% - ${pl} - ${pr}) + ${o}px)` : `${o}px`);
      cx = (s, o) => `calc(${pl} + ${s ? `${s} * (100% - ${pl} - ${pr}) + ` : ''}${o}px)`;
    }
    if (pt !== '0px' || pb !== '0px') {
      sy = (s, o) => (s ? `calc(${s} * (100% - ${pt} - ${pb}) + ${o}px)` : `${o}px`);
      cy = (s, o) => `calc(${pt} + ${s ? `${s} * (100% - ${pt} - ${pb}) + ` : ''}${o}px)`;
    }
  }
  if (inFlow) { st.position = 'relative'; st.flexShrink = '0'; st.order = p.LayoutOrder || 0; }
  else { st.left = cx(pos[0], pos[1]); st.top = cy(pos[2], pos[3]); }
  if (playout === 'UIGridLayout') { st.width = '100%'; st.height = '100%'; }
  else {
    if (auto === 'X' || auto === 'XY') { st.width = 'max-content'; st.minWidth = sx(size[0], size[1]); } else st.width = sx(size[0], size[1]);
    if (auto === 'Y' || auto === 'XY') { st.height = 'auto'; st.minHeight = sy(size[2], size[3]); } else st.height = sy(size[2], size[3]);
  }
  if (szc) {
    const mx = szc.p.MaxSize, mn = szc.p.MinSize;
    if (mx) { if (mx[0] < 1e6) st.maxWidth = mx[0] + 'px'; if (mx[1] < 1e6) st.maxHeight = mx[1] + 'px'; }
    if (mn) { st.minWidth = mn[0] + 'px'; st.minHeight = mn[1] + 'px'; }
  }
  if (ar || p.SizeConstraint === 'RelativeXX' || p.SizeConstraint === 'RelativeYY') sizeNodes.add(n); else sizeNodes.delete(n);
  const tf = [];
  if (!inFlow && (ap[0] || ap[1])) tf.push(`translate(${-ap[0] * 100}%, ${-ap[1] * 100}%)`);
  if (sc && sc.p.Scale !== undefined && sc.p.Scale !== 1) { tf.push(`scale(${sc.p.Scale})`); st.transformOrigin = `${ap[0] * 100}% ${ap[1] * 100}%`; }
  if (p.Rotation) tf.push(`rotate(${p.Rotation}deg)`);
  if (tf.length) st.transform = tf.join(' ');
  st.zIndex = p.ZIndex === undefined ? 1 : p.ZIndex;
  const bgT = p.BackgroundTransparency === undefined ? 0 : p.BackgroundTransparency;
  if (bgT < 1) st.background = rgba(p.BackgroundColor3 || '#a3a2a5', bgT);
  if (grad && grad.p.Enabled !== false && (bgT < 1 || n.c === 'ImageLabel' || n.c === 'ImageButton' || n.c === 'TextLabel' || n.c === 'TextButton')) {
    const C = grad.p.Color, T = grad.p.Transparency, rot = (grad.p.Rotation || 0) + 90;
    if (C && C.a && bgT < 1) {
      const kp = C.a.length >= 2 && typeof C.a[0] === 'string' ? [[0, C.a[0]], [1, C.a[1]]] : (C.a[0] || []).map((k) => [k.a[0], k.a[1]]);
      const base = (p.BackgroundColor3 || '#ffffff').replace('#', '');
      const mul = (c) => { const h = c.replace('#', ''); const ch = (i) => Math.round(parseInt(h.slice(i, i + 2), 16) * parseInt(base.slice(i, i + 2), 16) / 255); return `rgba(${ch(0)},${ch(2)},${ch(4)},${1 - bgT})`; };
      if (kp.length) st.background = `linear-gradient(${rot}deg, ${kp.map(([t, c]) => `${mul(c)} ${t * 100}%`).join(',')})`;
    }
    const off = grad.p.Offset;
    if (T && T.a && off && Math.abs(off[0]) >= 1) st.opacity = '0';
    if (T && T.a) {
      const kp = typeof T.a[0] === 'number' ? [[0, T.a[0]], [1, T.a.length > 1 ? T.a[1] : T.a[0]]] : (T.a[0] || []).map((k) => (k && k.a ? [k.a[0], k.a[1]] : null)).filter(Boolean);
      if (kp.length && kp.some(([, v]) => v > 0)) st.webkitMaskImage = st.maskImage = `linear-gradient(${rot}deg, ${kp.map(([t, v]) => `rgba(0,0,0,${1 - v}) ${t * 100}%`).join(',')})`;
    }
  }
  if (corner) { const r = corner.p.CornerRadius || [0, 8]; st.borderRadius = r[0] ? `${r[0] * 100}%` : `${r[1]}px`; }
  const isText = n.c === 'TextLabel' || n.c === 'TextButton' || n.c === 'TextBox';
  if (stroke && stroke.p.Enabled !== false) {
    const col = rgba(stroke.p.Color || '#000000', stroke.p.Transparency || 0);
    const th = stroke.p.Thickness === undefined ? 1 : stroke.p.Thickness;
    if (stroke.p.ApplyStrokeMode === 'Border' || !isText) st.boxShadow = `0 0 0 ${th}px ${col}`;
    else el._tstroke = [th, col];
  } else el._tstroke = null;
  if (p.ClipsDescendants || n.c === 'ScrollingFrame') st.overflow = n.c === 'ScrollingFrame' ? '' : 'hidden';
  if (n.c === 'CanvasGroup' && p.GroupTransparency) st.opacity = String(1 - p.GroupTransparency);
  if (isHit(n)) el.classList.add('hit'); else el.classList.remove('hit');
  const inner = el._inner, ist = inner.style;
  ist.cssText = '';
  if (pad) {
    const g = (k) => (pad.p[k] ? (pad.p[k][0] ? `${pad.p[k][0] * 100}%` : pad.p[k][1] + 'px') : '0px');
    ist.padding = `${g('PaddingTop')} ${g('PaddingRight')} ${g('PaddingBottom')} ${g('PaddingLeft')}`;
  }
  if (auto !== 'None') { if (auto !== 'X') ist.height = 'auto'; if (auto !== 'Y') ist.width = 'max-content'; }
  if (n.c === 'ScrollingFrame') {
    const dir = p.ScrollingDirection || 'XY';
    st.overflowX = dir === 'Y' ? 'hidden' : 'auto';
    st.overflowY = dir === 'X' ? 'hidden' : 'auto';
    if (p.ScrollingEnabled === false) { st.overflowX = st.overflowY = 'hidden'; }
    const cs = p.CanvasSize || [0, 0, 2, 0];
    const acs = p.AutomaticCanvasSize || 'None';
    ist.width = acs === 'X' || acs === 'XY' ? 'max-content' : calc(cs[0], cs[1]);
    ist.minWidth = '100%';
    ist.height = acs === 'Y' || acs === 'XY' ? 'auto' : calc(cs[2], cs[3]);
    // no Roblox a tela de rolagem nunca é menor que a janela (CanvasSize 0 = altura da janela)
    ist.minHeight = '100%';
    if (cs[0] === 0 && cs[1] === 0 && acs === 'None') ist.width = '100%';
    const cp = p.CanvasPosition || [0, 0];
    if (!el._userScroll && (!el._want || Math.abs(el._want[1] - cp[1]) > 1 || Math.abs(el._want[0] - cp[0]) > 1)) { el._want = [cp[0], cp[1]]; } // aplicada depois, com o conteúdo já montado
    el._userScroll = false;
  }
  if (list) {
    const lp = list.p;
    ist.display = 'flex';
    const horiz = lp.FillDirection === 'Horizontal';
    ist.flexDirection = horiz ? 'row' : 'column';
    ist.gap = (lp.Padding ? (lp.Padding[0] ? `${lp.Padding[0] * 100}%` : lp.Padding[1] + 'px') : '0px');
    if (lp.Wraps) ist.flexWrap = 'wrap';
    const ha = { Left: 'flex-start', Center: 'center', Right: 'flex-end' }[lp.HorizontalAlignment || 'Left'];
    const va = { Top: 'flex-start', Center: 'center', Bottom: 'flex-end' }[lp.VerticalAlignment || 'Top'];
    if (horiz) { ist.justifyContent = ha; ist.alignItems = va; } else { ist.alignItems = ha; ist.justifyContent = va; }
  } else if (grid) {
    const gp = grid.p;
    const cs = gp.CellSize || [0, 100, 0, 100], cp = gp.CellPadding || [0, 5, 0, 5];
    ist.display = 'grid';
    ist.gridTemplateColumns = `repeat(auto-fill, ${cs[0] ? `calc(${cs[0] * 100}% + ${cs[1]}px)` : cs[1] + 'px'})`;
    ist.gridAutoRows = cs[2] ? `${cs[2] * 100}%` : `${cs[3]}px`;
    ist.columnGap = (cp[0] ? `${cp[0] * 100}%` : cp[1] + 'px');
    ist.rowGap = (cp[2] ? `${cp[2] * 100}%` : cp[3] + 'px');
    if (gp.HorizontalAlignment === 'Right') ist.justifyContent = 'end';
    if (gp.HorizontalAlignment === 'Center') ist.justifyContent = 'center';
  }
  if (isText) styleText(n, el, size, auto);
  else if (el._t) { el._t.remove(); el._t = null; }
  if (n.c === 'ImageLabel' || n.c === 'ImageButton') styleImage(n, el);
  else if (el._im) { el._im.remove(); el._im = null; }
  if (n.c === 'ViewportFrame') { if (!n._vf) setupVF(n); n._vf.dirty = true; }
}
function styleText(n, el, size, auto) {
  const p = n.p;
  let t = el._t;
  if (!t) {
    t = el._t = document.createElement('div');
    t._span = document.createElement('span');
    t.appendChild(t._span);
    el._inner.insertBefore(t, el._inner.firstChild);
  }
  t.className = 't ' + (p.TextWrapped ? 'wr' : 'nw') + (p.TextTruncate === 'AtEnd' ? ' el' : '');
  const ts = t.style;
  ts.cssText = '';
  if (auto !== 'None') { ts.position = 'relative'; ts.inset = 'auto'; ts.width = '100%'; if (auto === 'Y' || auto === 'XY') ts.height = 'auto'; }
  ts.justifyContent = { Left: 'flex-start', Center: 'center', Right: 'flex-end' }[p.TextXAlignment || 'Center'];
  ts.alignItems = { Top: 'flex-start', Center: 'center', Bottom: 'flex-end' }[p.TextYAlignment || 'Center'];
  ts.textAlign = (p.TextXAlignment || 'Center').toLowerCase();
  const font = p.Font || 'BuilderSans';
  ts.fontFamily = FONT[font] || defFont;
  ts.fontWeight = /Bold|Heavy|Black|Oswald|Grenze|Fredoka|Luckiest|Bangers/.test(font) ? '700' : (font === 'BuilderSansMedium' || font === 'SourceSansSemibold' ? '600' : '500');
  ts.color = rgba(p.TextColor3 || '#1b2a35', p.TextTransparency || 0);
  ts.lineHeight = p.LineHeight ? String(1.15 * p.LineHeight) : '';
  const shadows = [];
  if (p.TextStrokeTransparency !== undefined && p.TextStrokeTransparency < 1) {
    const sc = rgba(p.TextStrokeColor3 || '#000000', p.TextStrokeTransparency);
    for (const [x, y] of [[-1, -1], [1, -1], [-1, 1], [1, 1], [0, -1], [0, 1], [-1, 0], [1, 0]]) shadows.push(`${x}px ${y}px 0 ${sc}`);
  }
  if (el._tstroke) {
    const [th, col] = el._tstroke; const d = Math.max(1, th);
    for (const [x, y] of [[-d, -d], [d, -d], [-d, d], [d, d], [0, -d], [0, d], [-d, 0], [d, 0]]) shadows.push(`${x}px ${y}px 0 ${col}`);
  }
  if (shadows.length) ts.textShadow = shadows.join(',');
  let fs = p.TextSize || 14;
  const tsc = kid(n, 'UITextSizeConstraint');
  if (p.TextScaled) { fitNodes.add(n); fs = Math.max(8, Math.min(tsc ? tsc.p.MaxTextSize || 100 : 100, (size[3] || 20) * 0.8)); } else fitNodes.delete(n);
  ts.fontSize = fs + 'px';
  const str = (n.c === 'TextBox' && !p.Text) ? (p.PlaceholderText || '') : (p.Text !== undefined ? String(p.Text) : '');
  if (n.c === 'TextBox') {
    let inp = t._inp;
    if (!inp) {
      inp = t._inp = document.createElement(p.MultiLine ? 'textarea' : 'input');
      inp.className = 'tb';
      t._span.replaceWith(inp);
      inp.addEventListener('input', () => inputQ.push(`t ${n.id} ${inp.value.replace(/\n/g, '\\n')}`));
      inp.addEventListener('focus', () => inputQ.push(`fo ${n.id}`));
      inp.addEventListener('blur', () => inputQ.push(`f ${n.id} ${inp._enter ? 1 : 0}`));
      inp.addEventListener('keydown', (e) => { if (e.key === 'Enter' && !p.MultiLine) { inp._enter = true; inp.blur(); inp._enter = false; } });
    }
    inp.placeholder = p.PlaceholderText || '';
    if (document.activeElement !== inp && inp.value !== (p.Text || '')) inp.value = p.Text || '';
    inp.style.textAlign = ts.textAlign;
    inp.readOnly = p.TextEditable === false;
    return;
  }
  const sp = t._span;
  if (p.RichText) { const h = richHtml(str); if (sp._h !== h) { sp.innerHTML = h; sp._h = h; sp._s = null; } }
  else if (sp._s !== str) { sp.textContent = str; sp._s = str; sp._h = null; }
}
const imgCache = {};
function styleImage(n, el) {
  const p = n.p;
  const img = p.Image || '';
  const url = img.startsWith('arte:') ? ARTE[img.slice(5)] : null;
  let im = el._im;
  if (!url) { if (im) { im.remove(); el._im = null; } return; }
  if (!im) {
    im = el._im = document.createElement('div');
    im.style.cssText = 'position:absolute;inset:0;box-sizing:border-box;pointer-events:none';
    el._inner.insertBefore(im, el._inner.firstChild);
  }
  const s = im.style;
  s.opacity = String(1 - (p.ImageTransparency || 0));
  const info = imgCache[url] || (imgCache[url] = loadImgInfo(url));
  if (p.ScaleType === 'Slice' && p.SliceCenter && p.SliceCenter.a) {
    const apply = () => {
      const [l, tt, R, B] = p.SliceCenter.a;
      const r = Math.max(0, info.w - R), b = Math.max(0, info.h - B), k = p.SliceScale || 1;
      s.background = '';
      s.borderStyle = 'solid';
      s.borderWidth = `${tt * k}px ${r * k}px ${b * k}px ${l * k}px`;
      s.borderImage = `url(${url}) ${tt} ${r} ${b} ${l} fill stretch`;
    };
    if (info.w) apply(); else info.wait.push(() => { if (el._im === im) apply(); });
  } else {
    s.border = ''; s.borderImage = '';
    const fit = p.ScaleType === 'Stretch' || !p.ScaleType ? '100% 100%' : p.ScaleType === 'Crop' ? 'cover' : 'contain';
    s.background = `url(${url}) center/${fit} no-repeat`;
  }
  const ic = p.ImageColor3;
  if (ic && ic !== '#ffffff') {
    // tingido (o Roblox multiplica a imagem pela cor): escurece/acinzenta como aproximação
    const h = ic.replace('#', ''); const r = parseInt(h.slice(0, 2), 16), g = parseInt(h.slice(2, 4), 16), b = parseInt(h.slice(4, 6), 16);
    const lum = (0.3 * r + 0.59 * g + 0.11 * b) / 255;
    s.filter = `brightness(${(0.35 + lum * 0.65).toFixed(2)})` + (Math.max(r, g, b) - Math.min(r, g, b) < 20 ? ' grayscale(0.7)' : '');
  } else s.filter = '';
}
function loadImgInfo(url) {
  const info = { w: 0, h: 0, wait: [] };
  const im = new Image();
  im.onload = () => { info.w = im.naturalWidth; info.h = im.naturalHeight; for (const f of info.wait) f(); info.wait = []; };
  im.src = url;
  return info;
}
// passe de medidas: TextScaled, SizeConstraint/AspectRatio e as medidas que o jogo pediu
function measurePass() {
  // 1) leituras
  const fits = [];
  for (const n of fitNodes) {
    const el = n._el; if (!el || !el.isConnected || !el._t) continue;
    fits.push([n, el._inner.clientWidth, el._inner.clientHeight]);
  }
  const sizes = [];
  for (const n of sizeNodes) {
    const el = n._el; if (!el || !el.isConnected || !n.parent || !n.parent._el) continue;
    const pi = n.parent._el._inner;
    sizes.push([n, pi.clientWidth, pi.clientHeight]);
  }
  // 2) escritas
  for (const [n, w, h] of fits) {
    const t = n._el._t, p = n.p;
    const str = String(p.Text || '').replace(/<[^>]+>/g, '');
    const lines = p.TextWrapped ? 1 : Math.max(1, str.split('\n').length);
    const longest = p.TextWrapped ? str.length : Math.max(1, ...str.split('\n').map((l) => [...l].length));
    let fs = Math.min(h / lines / 1.2, (w / Math.max(1, longest)) / 0.56);
    if (p.TextWrapped && str.length) {
      // como no Roblox: a palavra mais longa também tem que caber inteira numa linha
      const word = Math.max(1, ...str.split(/\s+/).map((x) => [...x].length));
      fs = Math.min(h / 1.2, Math.sqrt((w * h) / (str.length * 0.62 * 1.2)), w / word / 0.6);
    }
    const tsc = kid(n, 'UITextSizeConstraint');
    fs = Math.min(fs, tsc ? tsc.p.MaxTextSize || 100 : 100);
    fs = Math.max(fs, tsc ? tsc.p.MinTextSize || 1 : 1);
    if (fs > 0 && isFinite(fs)) t.style.fontSize = fs.toFixed(1) + 'px';
  }
  for (const [n, pw, ph] of sizes) {
    const p = n.p, st = n._el.style, size = p.Size || [0, 0, 0, 0];
    let w, h;
    if (p.SizeConstraint === 'RelativeXX') { w = size[0] * pw + size[1]; h = size[2] * pw + size[3]; }
    else if (p.SizeConstraint === 'RelativeYY') { w = size[0] * ph + size[1]; h = size[2] * ph + size[3]; }
    else { w = size[0] * pw + size[1]; h = size[2] * ph + size[3]; }
    const ar = kid(n, 'UIAspectRatioConstraint');
    if (ar) {
      const r = ar.p.AspectRatio || 1;
      const dom = ar.p.DominantAxis || 'Width', type = ar.p.AspectType || 'FitWithinMaxSize';
      if (type === 'ScaleWithParentSize') { if (dom === 'Width') h = w / r; else w = h * r; }
      else if (w / h > r) w = h * r; else h = w / r;
    }
    st.width = Math.max(0, w) + 'px'; st.height = Math.max(0, h) + 'px';
  }
}
const lastAbs = new Map();
function absReport(ids) {
  const rr = guiRoot.getBoundingClientRect();
  for (const id of ids) {
    const n = nodes.get(id);
    const el = n && n._el;
    if (!el || !el.isConnected) continue;
    const r = el.getBoundingClientRect();
    let line = `${Math.round(r.left - rr.left)} ${Math.round(r.top - rr.top)} ${Math.round(r.width)} ${Math.round(r.height)}`;
    if (el._t && el._t._span) { const s = el._t._span.getBoundingClientRect(); line += ` ${Math.round(s.width)} ${Math.round(s.height)}`; }
    if (lastAbs.get(id) !== line) { lastAbs.set(id, line); inputQ.push(`a ${id} ${line}`); }
  }
}
// listas roláveis: quando o conteúdo é remontado, o navegador pode voltar a rolagem para o topo; aqui ela é mantida
const scrollers = new Set();
let guiTouchAt = 0;
// o toque continua valendo durante a rolagem (o navegador cancela o ponteiro quando a lista começa a rolar)
for (const ev of ['touchstart', 'touchmove', 'touchend']) document.addEventListener(ev, () => { guiTouchAt = performance.now(); }, { passive: true, capture: true });
function guiActive() {
  if (performance.now() - guiTouchAt < 1200) return true;
  for (const p of ptrs.values()) if (p.gp) return true;
  return false;
}
// mantém cada lista na rolagem que o jogador (ou o jogo) escolheu, mesmo quando o conteúdo é remontado
function scrollKeep() {
  if (guiActive()) return;
  for (const n of scrollers) {
    const el = n._el;
    if (!nodes.has(n.id)) { scrollers.delete(n); continue; }
    const w = el && el._want;
    if (!w || !el.isConnected) continue;
    if (Math.abs(el.scrollTop - w[1]) > 1 || Math.abs(el.scrollLeft - w[0]) > 1) {
      const maxT = el.scrollHeight - el.clientHeight, maxL = el.scrollWidth - el.clientWidth;
      if (w[1] <= maxT + 1 || el.scrollTop < maxT - 1) el.scrollTop = Math.min(w[1], maxT);
      if (w[0] <= maxL + 1 || el.scrollLeft < maxL - 1) el.scrollLeft = Math.min(w[0], maxL);
    }
  }
}
function flushGui() {
  if (!guiDirty.size) return false;
  // pais antes dos filhos (o elemento do pai precisa existir)
  const list = [...guiDirty];
  guiDirty.clear();
  const depth = (n) => { let d = 0; for (let a = n.parent; a; a = a.parent) d++; return d; };
  list.sort((a, b) => depth(a) - depth(b));
  for (const n of list) {
    if (!nodes.has(n.id)) continue;
    const had = !!n._el;
    styleGui(n);
    // elemento novo: os filhos de interface entram também
    if (!had && n._el) for (const k of n.kids) { if (GUI.has(k.c) || LAYERS.has(k.c)) styleGuiTree(k); }
  }
  return true;
}
function styleGuiTree(n) { styleGui(n); if (n._el) for (const k of n.kids) if (GUI.has(k.c) || LAYERS.has(k.c)) styleGuiTree(k); }

// ---------------------------------------------------------------- BillboardGui (etiquetas sobre o mapa)
const bbs = new Set();
const v3 = new THREE.Vector3(), camRight = new THREE.Vector3(), camUp = new THREE.Vector3(), camBack = new THREE.Vector3();
function adorneePos(n) {
  let a = n.p.Adornee && n.p.Adornee.r ? nodes.get(n.p.Adornee.r) : n.parent;
  for (let i = 0; a && i < 6; i++) {
    if (a.p.CFrame && (PART.has(a.c) || a.c === 'Attachment')) {
      const c = a.p.CFrame;
      if (a.c === 'Attachment' && a.parent && a.parent.p.CFrame) {
        const pc = a.parent.p.CFrame;
        return [pc[0] + pc[3] * c[0] + pc[4] * c[1] + pc[5] * c[2], pc[1] + pc[6] * c[0] + pc[7] * c[1] + pc[8] * c[2], pc[2] + pc[9] * c[0] + pc[10] * c[1] + pc[11] * c[2]];
      }
      return c;
    }
    if (a.c === 'Model') {
      const pp = a.p.PrimaryPart && a.p.PrimaryPart.r ? nodes.get(a.p.PrimaryPart.r) : null;
      if (pp && pp.p.CFrame) return pp.p.CFrame;
      for (const k of a.kids) if (PART.has(k.c) && k.p.CFrame) return k.p.CFrame;
      return null;
    }
    a = a.parent;
  }
  return null;
}
function updateBillboards(W, H) {
  camRight.setFromMatrixColumn(camera.matrixWorld, 0);
  camUp.setFromMatrixColumn(camera.matrixWorld, 1);
  camBack.setFromMatrixColumn(camera.matrixWorld, 2);
  const tanH = Math.tan(THREE.MathUtils.degToRad(camera.fov) / 2);
  const cp = camera.position;
  for (const n of bbs) {
    const el = n._el; if (!el) continue;
    const p = n.p;
    const pos = p.Enabled === false ? null : adorneePos(n);
    if (!pos) { el.style.display = 'none'; continue; }
    const so = p.StudsOffset || [0, 0, 0], sw = p.StudsOffsetWorldSpace || [0, 0, 0];
    v3.set(pos[0] + sw[0], pos[1] + sw[1], pos[2] + sw[2]);
    v3.addScaledVector(camRight, so[0]).addScaledVector(camUp, so[1]).addScaledVector(camBack, so[2]);
    const dist = v3.distanceTo(cp);
    if (p.MaxDistance && dist > p.MaxDistance) { el.style.display = 'none'; continue; }
    v3.project(camera);
    if (v3.z > 1 || v3.z < -1 || Math.abs(v3.x) > 1.4 || Math.abs(v3.y) > 1.4) { el.style.display = 'none'; continue; }
    const pxStud = (H / 2) / (dist * tanH);
    const sz = p.Size || [0, 100, 0, 50];
    const w = sz[1] + sz[0] * pxStud, h = sz[3] + sz[2] * pxStud;
    const x = (v3.x + 1) / 2 * W, y = (1 - v3.y) / 2 * H;
    const st = el.style;
    st.display = '';
    st.width = w + 'px'; st.height = h + 'px';
    st.transform = `translate(${(x - w / 2).toFixed(1)}px, ${(y - h / 2).toFixed(1)}px)`;
    st.left = '0'; st.top = '0';
    // como no Roblox: etiquetas AlwaysOnTop (bolhas de coleta, botões "+") ficam acima das outras; empate = a mais perto
    st.zIndex = String((p.AlwaysOnTop ? 20000 : 10000) - Math.round(dist));
  }
}

// ---------------------------------------------------------------- ViewportFrame (janelas 3D na interface)
const vfs = new Set();
let vfRenderer = null;
function setupVF(n) {
  const sceneV = new THREE.Scene();
  sceneV.add(new THREE.HemisphereLight(0xffffff, 0x666655, 1.3));
  const dl = new THREE.DirectionalLight(0xffffff, 1.6); dl.position.set(-2, 4, 3); sceneV.add(dl);
  const cvs = document.createElement('canvas');
  cvs.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;pointer-events:none';
  n._el._inner.appendChild(cvs);
  n._vf = { scene: sceneV, cvs, dirty: true, cam: new THREE.PerspectiveCamera(70, 1, 0.1, 2000) };
  vfs.add(n);
  const walk = (x) => { for (const k of x.kids) { if (PART.has(k.c)) partAdd(k, n); walk(k); } };
  walk(n);
}
function renderVFs() {
  for (const n of vfs) {
    const vf = n._vf;
    if (!vf.dirty || !n._el || !n._el.isConnected) continue;
    const w = n._el.clientWidth, h = n._el.clientHeight;
    if (!w || !h) continue;
    vf.dirty = false;
    if (!vfRenderer) { vfRenderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true }); vfRenderer.outputColorSpace = THREE.SRGBColorSpace; }
    const camNode = n.p.CurrentCamera && n.p.CurrentCamera.r ? nodes.get(n.p.CurrentCamera.r) : null;
    const c = camNode && camNode.p.CFrame;
    if (!c) continue;
    vf.cam.fov = camNode.p.FieldOfView || 70; vf.cam.aspect = w / h; vf.cam.updateProjectionMatrix();
    vf.cam.matrixAutoUpdate = false;
    vf.cam.matrix.set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);
    vf.cam.matrixWorld.copy(vf.cam.matrix); vf.cam.matrixWorldInverse.copy(vf.cam.matrix).invert();
    const pr = Math.min(2, DPR);
    vfRenderer.setPixelRatio(pr); vfRenderer.setSize(w, h, false);
    vfRenderer.render(vf.scene, vf.cam);
    vf.cvs.width = w * pr; vf.cvs.height = h * pr;
    vf.cvs.getContext('2d').drawImage(vfRenderer.domElement, 0, 0);
  }
}

// ---------------------------------------------------------------- luz e céu
let lightingDirty = true, L = { clock: 14, bright: 2.6 };
const lightNodes = new Set();
const pointLights = [];
// luzes de poste à noite: sempre o mesmo número (trocar a quantidade recompila todos os materiais)
for (let i = 0; i < (MOBILE ? 0 : 6); i++) { const pl = new THREE.PointLight(0xffd9a0, 0, 20, 1.6); scene.add(pl); pointLights.push(pl); }
let dayK = 1;
function applyLighting() {
  const clock = L.clock ?? 14;
  const elev = Math.sin((clock - 6) / 12 * Math.PI);
  const day = Math.max(0, Math.min(1, elev * 3 + 0.25));
  dayK = day;
  const dusk = Math.max(0, 1 - Math.abs(elev - 0.12) * 5) * (elev > -0.1 ? 1 : 0);
  const bright = (L.bright ?? 2.6) / 2.6;
  const oamb = L.oamb ? new THREE.Color(L.oamb) : new THREE.Color(0.52, 0.52, 0.5);
  const sky = new THREE.Color('#9cc3e6').lerp(new THREE.Color('#e8a35e'), dusk * 0.6).lerp(new THREE.Color('#25345a'), 1 - day);
  scene.background = sky; scene.fog.color = sky;
  // noite de luar: azulada, mas sem apagar a cidade (no celular a tela escura some)
  hemi.color.set(0xdfefff).lerp(oamb.clone().multiplyScalar(1.6).lerp(new THREE.Color(0x9fb3e6), 0.5), 1 - day * 0.85);
  hemi.intensity = 1.1 * (0.78 + 0.22 * day);
  sun.color.set(0xfff1d6).lerp(new THREE.Color(0xffa95a), dusk).lerp(new THREE.Color(0x9fb4e0), 1 - day);
  sun.intensity = 2.4 * Math.min(1.4, bright) * (0.35 + 0.65 * day);
  L._az = (clock - 6) / 12 * Math.PI; L._up = Math.max(0.25, Math.abs(elev));
}
const focus = new THREE.Vector3();
const shadowAt = new THREE.Vector3(1e9, 0, 0);
let shadowTick = 0;
function updateSun() {
  // ponto do chão para onde a câmera olha
  const fw = new THREE.Vector3(); camera.getWorldDirection(fw);
  const cp = camera.position;
  const t = fw.y < -0.05 ? -cp.y / fw.y : 300;
  focus.copy(cp).addScaledVector(fw, Math.min(t, 1500));
  const high = cp.y > 420;
  const span = high ? 900 : 260;
  const sc = sun.shadow.camera;
  if (sc.right !== span) { sc.left = sc.bottom = -span; sc.right = sc.top = span; sc.updateProjectionMatrix(); renderer.shadowMap.needsUpdate = true; }
  // a área da sombra anda em degraus (menos tremido) e o mapa de sombra só é refeito quando ela anda
  // ou de tempos em tempos (para quem está se mexendo): bem mais leve que refazer todo quadro
  const g = span / 12;
  const fx = Math.round(focus.x / g) * g, fz = Math.round(focus.z / g) * g;
  if (fx !== shadowAt.x || fz !== shadowAt.z) { shadowAt.set(fx, 0, fz); renderer.shadowMap.needsUpdate = true; }
  if (++shadowTick >= (MOBILE ? 6 : 2)) { shadowTick = 0; renderer.shadowMap.needsUpdate = true; }
  sun.position.set(fx, focus.y, fz).add(new THREE.Vector3(-Math.cos(L._az || 1) * 500, (L._up || 0.8) * 500, 200));
  sun.target.position.set(fx, focus.y, fz);
  scene.fog.near = high ? 2400 : 700; scene.fog.far = high ? 7000 : 2400;
}
let lightT = 0;
function updatePointLights(now) {
  if (now - lightT < 400) return;
  lightT = now;
  if (!pointLights.length) return;
  if (dayK > 0.9) { for (const pl of pointLights) pl.intensity = 0; return; }
  const cp = camera.position;
  const list = [];
  for (const n of lightNodes) {
    if (n.p.Enabled === false || !n.parent || !n.parent.p.CFrame || !n.parent._v) continue;
    const c = n.parent.p.CFrame;
    const d = (c[0] - cp.x) ** 2 + (c[1] - cp.y) ** 2 + (c[2] - cp.z) ** 2;
    list.push([d, n, c]);
  }
  list.sort((a, b) => a[0] - b[0]);
  for (let i = 0; i < pointLights.length; i++) {
    const pl = pointLights[i], e = list[i];
    if (!e) { pl.intensity = 0; continue; }
    const n = e[1], c = e[2];
    pl.color.set(n.p.Color || '#ffd9a0');
    pl.intensity = (n.p.Brightness || 1) * 30 * (1 - dayK);
    pl.distance = (n.p.Range || 8) * 1.6;
    pl.position.set(c[0], c[1] - 0.5, c[2]);
  }
}

// ---------------------------------------------------------------- toques e cliques
const app = $('app');
let W = 0, H = 0;
const ptrs = new Map();
let pinch = null;
function guiTarget(el) {
  for (let e = el; e && e !== guiRoot && e !== app; e = e.parentElement) {
    if (e._node && (e.classList.contains('hit'))) return e._node;
  }
  return null;
}
function inGui(el) { return !!(el && el.closest && el.closest('#gui') && el.closest('.hit, .sc')); }
app.addEventListener('pointerdown', (e) => {
  if (e.target.closest && e.target.closest('#menu')) return;
  const gp = inGui(e.target);
  const btn = guiTarget(e.target);
  const x = e.clientX, y = e.clientY;
  ptrs.set(e.pointerId, { x, y, x0: x, y0: y, btn, gp, moved: 0 });
  if (gp) guiTouchAt = performance.now();
  inputQ.push(`b ${e.pointerId} ${x} ${y} ${gp ? 1 : 0}`);
  if (btn) inputQ.push(`gd ${btn.id} ${x} ${y}`);
  if (!gp) { try { app.setPointerCapture(e.pointerId); } catch (er) {} }
  const ground = [...ptrs.values()].filter((p) => !p.gp);
  if (ground.length === 2) {
    const [a, b] = ground;
    pinch = { d0: Math.hypot(a.x - b.x, a.y - b.y) || 1 };
    inputQ.push(`p Begin 1 ${(a.x + b.x) / 2} ${(a.y + b.y) / 2}`);
  }
  audio.unlock();
});
app.addEventListener('pointermove', (e) => {
  const p = ptrs.get(e.pointerId);
  if (!p) return;
  p.x = e.clientX; p.y = e.clientY;
  p.moved = Math.max(p.moved, Math.hypot(p.x - p.x0, p.y - p.y0));
  inputQ.push(`m ${e.pointerId} ${p.x} ${p.y} ${p.gp ? 1 : 0}`);
  if (pinch) {
    const ground = [...ptrs.values()].filter((q) => !q.gp);
    if (ground.length >= 2) {
      const [a, b] = ground;
      inputQ.push(`p Change ${(Math.hypot(a.x - b.x, a.y - b.y) / pinch.d0).toFixed(3)} ${(a.x + b.x) / 2} ${(a.y + b.y) / 2}`);
    }
  }
});
function endPtr(e, cancel) {
  const p = ptrs.get(e.pointerId);
  if (!p) return;
  ptrs.delete(e.pointerId);
  if (p.gp) guiTouchAt = performance.now(); // a rolagem continua deslizando um pouco depois de soltar
  inputQ.push(`e ${e.pointerId} ${e.clientX} ${e.clientY} ${p.gp ? 1 : 0}`);
  if (p.btn) {
    inputQ.push(`gu ${p.btn.id} ${e.clientX} ${e.clientY}`);
    const over = guiTarget(document.elementFromPoint(e.clientX, e.clientY));
    if (!cancel && p.moved < 14 && over === p.btn) { inputQ.push(`c ${p.btn.id}`); audio.click(); }
  }
  if (pinch && [...ptrs.values()].filter((q) => !q.gp).length < 2) { pinch = null; inputQ.push('p End 1'); }
}
app.addEventListener('pointerup', (e) => endPtr(e, false));
app.addEventListener('pointercancel', (e) => endPtr(e, true));
app.addEventListener('wheel', (e) => {
  if (inGui(e.target)) { guiTouchAt = performance.now(); return; }
  e.preventDefault();
  inputQ.push(`w ${e.deltaY < 0 ? 1 : -1} ${e.clientX} ${e.clientY}`);
}, { passive: false });
app.addEventListener('contextmenu', (e) => e.preventDefault());

// sons simples (cliques), liberados no primeiro toque
const audio = {
  ctx: null,
  unlock() { if (!this.ctx) { try { this.ctx = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) {} } },
  click() {
    const c = this.ctx; if (!c) return;
    const o = c.createOscillator(), g = c.createGain();
    o.type = 'triangle'; o.frequency.setValueAtTime(660, c.currentTime); o.frequency.exponentialRampToValueAtTime(420, c.currentTime + 0.06);
    g.gain.setValueAtTime(0.06, c.currentTime); g.gain.exponentialRampToValueAtTime(0.0001, c.currentTime + 0.08);
    o.connect(g); g.connect(c.destination); o.start(); o.stop(c.currentTime + 0.09);
  },
};

// ---------------------------------------------------------------- tamanho da tela
function resize() {
  W = window.innerWidth; H = window.innerHeight;
  renderer.setSize(W, H, false);
  camera.aspect = W / Math.max(1, H);
  camera.updateProjectionMatrix();
  inputQ.push(`v ${W} ${H}`);
  for (const n of nodes.values()) if (GUI.has(n.c)) guiDirty.add(n);
}
window.addEventListener('resize', () => { clearTimeout(resize.h); resize.h = setTimeout(resize, 120); });

// ---------------------------------------------------------------- liga o jogo
say('Montando a sua base…', 0.62);
await new Promise((r) => setTimeout(r, 30));
W = window.innerWidth; H = window.innerHeight;
const saved = store.get(SAVE_KEY) || '';
let bootInfo;
try {
  bootInfo = JSON.parse((await engine.call('boot', `${W} ${H}\n${arteList.join(',')}\n${saved}`)).r);
} catch (e) {
  lerr.textContent = String(e.message || e);
  if (saved) { store.del(SAVE_KEY); lerr.textContent += '\nO progresso salvo estava com problema e foi apagado. Recarregue a página.'; }
  throw e;
}
ROOT.ws = bootInfo.ws; ROOT.gui = bootInfo.gui; ROOT.light = bootInfo.light;
nodes.set(ROOT.ws, mkNode(ROOT.ws, 'Workspace'));
const guiNode = mkNode(ROOT.gui, 'PlayerGui'); guiNode._el = { _inner: guiRoot, remove() {}, isConnected: true }; nodes.set(ROOT.gui, guiNode);
nodes.set(ROOT.light, mkNode(ROOT.light, 'Lighting'));
resize();

let lastSave = performance.now();
function doSave() {
  if (resetting) return;
  lastSave = performance.now();
  engine.call('save', '').then(({ r }) => { if (!resetting && r && r.length > 10) store.set(SAVE_KEY, r); }).catch((e) => console.warn(e));
}
document.addEventListener('visibilitychange', () => { if (document.hidden) doSave(); });
window.addEventListener('pagehide', doSave);
$('mreset').addEventListener('click', () => { $('dlg').style.display = 'flex'; });
$('dno').addEventListener('click', () => { $('dlg').style.display = 'none'; });
$('dok').addEventListener('click', () => { resetting = true; store.del(SAVE_KEY); location.reload(); });
let resetting = false;

let errShown = 0;
function handleResult(res) {
  const d = JSON.parse(res.r);
  d._buf = res.buf;
  applyDiff(d);
  if (d.cam) {
    const c = d.cam.c;
    camera.matrix.set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);
    camera.matrixWorld.copy(camera.matrix);
    camera.matrixWorldInverse.copy(camera.matrix).invert();
    camera.position.set(c[0], c[1], c[2]);
    if (Math.abs(camera.fov - d.cam.fov) > 0.01) { camera.fov = d.cam.fov; camera.updateProjectionMatrix(); }
  }
  if (d.light) { L = d.light; applyLighting(); }
  if (d.terr) {
    if (d.terr.reset) terrainReset();
    for (const k in d.terr.col) tcolor[k] = d.terr.col[k];
    terrainAdd(d.terr.add);
  }
  if (d.err && errShown < 6) { for (const e of d.err) { console.warn('[jogo]', e); } errShown++; }
  return d;
}
say('Quase lá…', 0.8);
// primeiro quadro: monta tudo
const tf0 = performance.now();
const firstRes = await engine.call('frame', '0.016');
const firstRaw = firstRes.r;
const tf1 = performance.now();
let first = handleResult(firstRes);
const tf2 = performance.now();
flushGui(); measurePass();
const tf3 = performance.now();
flushBuckets(); flushTerrain(1e9);
console.log(`primeiro quadro: luau ${Math.round(tf1 - tf0)}ms (${(firstRaw.length / 1e6).toFixed(1)}MB), diff ${Math.round(tf2 - tf1)}ms, gui ${Math.round(tf3 - tf2)}ms, 3d ${Math.round(performance.now() - tf3)}ms`);
$('load').style.display = 'none';

// ---------------------------------------------------------------- laço principal
let last = performance.now(), acc = 0, slow = 0, fpsT = last, frames = 0, gameMs = 0;
let STEP = 1 / 30, stepAt = last, stepLen = 33, busy = false;
const prof = { luau: 0, diff: 0, gui: 0, render: 0, steps: 0 };
function loop(now) {
  requestAnimationFrame(loop);
  scrollKeep();
  let dt = (now - last) / 1000; last = now;
  if (dt > 0.25) dt = 0.25;
  acc += dt;
  // o jogo roda a 30 passos por segundo; a tela, no ritmo do aparelho
  if (!busy && (acc >= STEP || inputQ.length)) {
    const step = Math.min(acc, 0.1);
    acc = 0;
    const t0 = performance.now();
    if (inputQ.length) { (window.__inlog ||= []).push(...inputQ.filter((l) => l[0] !== 'a' && l[0] !== 'm')); if (window.__inlog.length > 60) window.__inlog.splice(0, window.__inlog.length - 60); }
    const arg = step.toFixed(4) + (inputQ.length ? '\n' + inputQ.join('\n') : '');
    inputQ.length = 0;
    busy = true;
    engine.call('frame', arg).then((res) => {
      const t1 = performance.now(); prof.luau += t1 - t0; prof.steps++;
      const d = handleResult(res);
      const t2 = performance.now(); prof.diff += t2 - t1;
      if (flushGui()) measurePass();
      scrollKeep();
      if (d.abs && d.abs.length) absReport(d.abs);
      const t3 = performance.now(); prof.gui += t3 - t2;
      gameMs = gameMs * 0.9 + (t3 - t0) * 0.1;
      // aparelho lento: menos passos por segundo (as peças continuam deslizando a 60 quadros)
      STEP = gameMs > 28 ? 1 / 15 : gameMs > 18 ? 1 / 20 : 1 / 30;
      stepLen = Math.max(16, t3 - stepAt); stepAt = t3;
    }).catch((e) => console.error(e)).finally(() => { busy = false; });
  }
  const tr0 = performance.now();
  interpolate(Math.min(1, (now - stepAt) / stepLen));
  flushBuckets();
  flushTerrain(4);
  updateSun();
  updatePointLights(now);
  renderer.render(scene, camera);
  updateBillboards(W, H);
  renderVFs();
  prof.render += performance.now() - tr0;
  if (now - lastSave > 15000) doSave();
  frames++;
  if (now - fpsT > 3000) {
    const fps = frames * 1000 / (now - fpsT);
    // aparelho lento: desliga sombras
    if (fps < 24 && renderer.shadowMap.enabled && ++slow >= 2) { renderer.shadowMap.enabled = false; sun.castShadow = false; for (const b of buckets.values()) b.mesh.material.needsUpdate = true; terrMat.needsUpdate = true; slow = 0; }
    else if (fps < 22 && !renderer.shadowMap.enabled && DPR > 1 && ++slow >= 2) { DPR = 1; renderer.setPixelRatio(1); renderer.setSize(W, H, false); slow = 0; }
    const st = Math.max(1, prof.steps), fr = Math.max(1, frames);
    window.__perf = { fps: Math.round(fps), gameMs: Math.round(gameMs), luau: +(prof.luau / st).toFixed(1), diff: +(prof.diff / st).toFixed(1), gui: +(prof.gui / st).toFixed(1), render: +(prof.render / fr).toFixed(1), steps: prof.steps, calls: renderer.info.render.calls, tris: renderer.info.render.triangles, solo: solo.size, motor: engine.worker ? 'w' : 'p', parts: [...buckets.values()].reduce((s, b) => s + b.list.length, 0), buckets: buckets.size, nodes: nodes.size };
    fpsT = now; frames = 0; prof.luau = prof.diff = prof.gui = prof.render = prof.steps = 0;
  }
}
requestAnimationFrame(loop);
window.__nodes = nodes;
window.__who = (id) => { const out = []; for (let n = nodes.get(id); n; n = n.parent) out.push(`${n.c}:${n.p.Name}[z${n.p.ZIndex ?? ''}]`); return out.join(' < '); };
