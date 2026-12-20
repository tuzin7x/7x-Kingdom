// Tira prints da cena exportada por scene.luau: node render.mjs scene.json pasta_saida [caminho/do/three]
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const [scenePath, outDir, threeDir] = process.argv.slice(2);
const here = path.dirname(new URL(import.meta.url).pathname);
const threeFile = path.join(threeDir || path.join(here, 'node_modules/three'), 'build/three.module.js');
const files = { '/render.html': path.join(here, 'render.html'), '/scene.json': scenePath, '/three.module.js': threeFile };
for (const n of ['br', 'us', 'su', 'uk', 'fr', 'ru', 'tr', 'vn']) files[`/bandeiras/${n}.png`] = path.join(here, '../../assets/bandeiras', `${n}.png`);
const M3D = process.env.MODELOS3D;
const server = http.createServer((req, res) => {
  const u = decodeURIComponent(req.url.split('?')[0]);
  let f = files[u];
  // modelos do Blender (MODELOS3D) e os carregadores do three (GLTFLoader)
  if (!f && M3D && u.startsWith('/modelos/') && !u.includes('..')) f = path.join(M3D, u.slice(9));
  if (!f && u.startsWith('/addons/') && !u.includes('..')) f = path.join(path.dirname(path.dirname(threeFile)), 'examples/jsm', u.slice(8));
  if (f && !fs.existsSync(f)) f = null;
  if (!f) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : f.endsWith('.js') ? 'text/javascript' : f.endsWith('.png') ? 'image/png' : f.endsWith('.glb') ? 'model/gltf-binary' : 'application/json' });
  fs.createReadStream(f).pipe(res);
}).listen(0);
const port = server.address().port;
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const views = (process.env.VIEWS || 'city,world').split(',');
for (const v of views) {
  const page = await browser.newPage({ viewport: { width: Number(process.env.VIEW_W || 1280), height: Number(process.env.VIEW_H || 600) }, deviceScaleFactor: Number(process.env.VIEW_SCALE || 1) });
  page.on('pageerror', (e) => console.log('erro na página:', e.message));
  page.on('console', (m) => m.type() === 'error' && console.log('console:', m.text()));
  await page.goto(`http://localhost:${port}/render.html?view=${v}&w=${process.env.VIEW_W || 1280}&h=${process.env.VIEW_H || 600}`);
  await page.waitForFunction(() => window.__done === true, null, { timeout: 120000 });
  await page.screenshot({ path: path.join(outDir, `${v}.png`) });
  console.log('ok', v);
}
await browser.close();
server.close();
