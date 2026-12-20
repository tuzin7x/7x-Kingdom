// Motor do jogo numa linha de execução separada (Web Worker): o Luau roda aqui e a tela
// continua lisa enquanto ele calcula. Recebe pedidos { id, fn, arg } e devolve { id, r, buf }.
import LuauModule from './luau.js';

let M = null;
const names = {};
const cstr = (s) => { const n = M.lengthBytesUTF8(s) + 1; const p = M._malloc(n); M.stringToUTF8(s, p, n); return p; };
function lw(fn, arg) {
  const pf = names[fn] || (names[fn] = cstr(fn));
  const pa = cstr(arg);
  const r = M.UTF8ToString(M._lw_call(pf, pa));
  M._free(pa);
  return r;
}
// CFrames das animações (13 floats por peça), copiados para mandar junto
function takeBuf(r) {
  if (!r.startsWith('{"cn":')) return null;
  const n = parseInt(r.slice(6, 16), 10);
  if (!n) return null;
  return new Float32Array(M.HEAPF32.buffer, M._lw_buf(), n * 13).slice();
}
self.onmessage = async (e) => {
  const m = e.data;
  if (m.t === 'ping') { postMessage({ t: 'pong' }); return; }
  if (m.t === 'init') {
    try {
      M = await LuauModule({ print: (t) => console.log(t), printErr: (t) => console.warn(t) });
      const p = cstr(m.src);
      const r = M.UTF8ToString(M._lw_init(p));
      M._free(p);
      postMessage({ t: 'init', r });
    } catch (err) { postMessage({ t: 'init', r: '!erro: ' + (err && err.message || err) }); }
    return;
  }
  // chamada ao jogo
  let r;
  try { r = lw(m.fn, m.arg); } catch (err) { r = '!erro: ' + (err && err.message || err); }
  const buf = m.fn === 'frame' ? takeBuf(r) : null;
  postMessage({ t: 'r', id: m.id, r, buf }, buf ? [buf.buffer] : []);
};
