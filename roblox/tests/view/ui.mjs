// Prints das telas da interface exportadas por ui.luau: node ui.mjs saida.txt pasta_saida
// Com THREE_DIR (pasta do pacote three), as janelas 3D (ViewportFrame) também são desenhadas.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const [dumpPath, outDir] = process.argv.slice(2);
const here = path.dirname(new URL(import.meta.url).pathname);
const lines = fs.readFileSync(dumpPath, 'utf8').split('\n').filter(l => l.startsWith('@@UI@@'));
const scale = Number(process.env.UI_SCALE || 2);
const threeFile = process.env.THREE_DIR ? path.join(process.env.THREE_DIR, 'build/three.module.js') : null;
const has3D = threeFile && fs.existsSync(threeFile);
const browser = await chromium.launch(has3D ? { args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] } : {});

// servidor do render.html para as janelas 3D (a cena atual muda a cada janela)
let current = '{}';
let server = null, port = 0;
if (has3D) {
  server = http.createServer((req, res) => {
    const u = req.url.split('?')[0];
    if (u === '/scene.json') { res.writeHead(200, { 'content-type': 'application/json' }); return res.end(current); }
    const f = { '/render.html': path.join(here, 'render.html'), '/three.module.js': threeFile }[u];
    if (!f) { res.writeHead(404); return res.end(); }
    res.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' });
    fs.createReadStream(f).pipe(res);
  }).listen(0);
  port = server.address().port;
}
async function viewport(vp, w, h) {
  current = JSON.stringify({ vp: vp });
  const page = await browser.newPage({ viewport: { width: Math.ceil(w), height: Math.ceil(h) }, deviceScaleFactor: scale });
  page.on('pageerror', (e) => console.log('erro no 3D:', e.message));
  await page.goto(`http://localhost:${port}/render.html?view=vp&bg=none&w=${Math.ceil(w)}&h=${Math.ceil(h)}`);
  await page.waitForFunction(() => window.__done === true, null, { timeout: 120000 });
  const png = await page.screenshot({ omitBackground: true });
  await page.close();
  return 'data:image/png;base64,' + png.toString('base64');
}

// arte pintada (ARTE=pasta de PNG): nome → data URL + tamanho, para as imagens "arte:<nome>"
const arte = {};
if (process.env.ARTE && fs.existsSync(process.env.ARTE)) {
  for (const f of fs.readdirSync(process.env.ARTE)) {
    if (!f.endsWith('.png')) continue;
    const buf = fs.readFileSync(path.join(process.env.ARTE, f));
    arte[f.slice(0, -4)] = { url: 'data:image/png;base64,' + buf.toString('base64'), w: buf.readUInt32BE(16), h: buf.readUInt32BE(20) };
  }
  const rd = process.env.ARTE_RETRATOS;
  if (rd && fs.existsSync(rd)) {
    for (const f of fs.readdirSync(rd)) {
      if (!f.endsWith('.png') || f.startsWith('estatua_')) continue;
      const buf = fs.readFileSync(path.join(rd, f));
      arte['retrato_' + f.slice(0, -4)] = { url: 'data:image/png;base64,' + buf.toString('base64'), w: buf.readUInt32BE(16), h: buf.readUInt32BE(20) };
    }
  }
}

for (const l of lines) {
  const m = l.match(/^@@UI@@([^@]+)@@(.*)$/);
  const name = m[1];
  const data = JSON.parse(m[2]);
  const page = await browser.newPage({ viewport: { width: data.w, height: data.h }, deviceScaleFactor: scale });
  page.on('pageerror', (e) => console.log('erro na página:', e.message));
  await page.goto('file://' + path.join(here, 'ui.html'));
  await page.evaluate((a) => { window.__arte = a; }, arte);
  await page.evaluate((d) => window.render(d), data);
  // fundo: print 3D da base/mapa (BG_CITY / BG_WORLD), se houver
  const bg = name === 'hud_mapa' ? process.env.BG_WORLD : process.env.BG_CITY;
  if (bg && fs.existsSync(bg)) {
    const b64 = fs.readFileSync(bg).toString('base64');
    await page.evaluate((u) => { const st = document.getElementById('stage'); st.style.background = `url(${u}) center/cover`; }, 'data:image/png;base64,' + b64);
  }
  if (has3D) {
    const boxes = await page.evaluate(() => (window.__vps || []).map((vp, i) => {
      const el = document.querySelector(`[data-vp="${i}"]`);
      const r = el ? el.getBoundingClientRect() : { width: 0, height: 0 };
      // tamanho sem a escala de animação (UIScale): o desenho acompanha o elemento
      return { i, w: el ? el.offsetWidth || r.width : 0, h: el ? el.offsetHeight || r.height : 0, vp };
    }));
    for (const b of boxes) {
      if (b.w < 4 || b.h < 4) continue;
      const url = await viewport(b.vp, b.w, b.h);
      await page.evaluate(({ i, url }) => {
        const el = document.querySelector(`[data-vp="${i}"]`);
        el.style.backgroundImage = `url(${url})` + (el.style.backgroundImage ? ', ' + el.style.backgroundImage : '');
        el.style.backgroundSize = '100% 100%';
      }, { i: b.i, url });
    }
  }
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(150);
  await page.screenshot({ path: path.join(outDir, `ui_${name}.png`) });
  await page.close();
  console.log('ok', name);
}
await browser.close();
if (server) server.close();
