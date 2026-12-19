// Prints das telas da interface exportadas por ui.luau: node ui.mjs saida.txt pasta_saida
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const [dumpPath, outDir] = process.argv.slice(2);
const here = path.dirname(new URL(import.meta.url).pathname);
const lines = fs.readFileSync(dumpPath, 'utf8').split('\n').filter(l => l.startsWith('@@UI@@'));
const browser = await chromium.launch();
const scale = Number(process.env.UI_SCALE || 2);
for (const l of lines) {
  const m = l.match(/^@@UI@@([^@]+)@@(.*)$/);
  const name = m[1];
  const data = JSON.parse(m[2]);
  const page = await browser.newPage({ viewport: { width: data.w, height: data.h }, deviceScaleFactor: scale });
  page.on('pageerror', (e) => console.log('erro na página:', e.message));
  await page.goto('file://' + path.join(here, 'ui.html'));
  await page.evaluate((d) => window.render(d), data);
  // fundo: print 3D da base/mapa (BG_CITY / BG_WORLD), se houver
  const bg = name === 'hud_mapa' ? process.env.BG_WORLD : process.env.BG_CITY;
  if (bg && fs.existsSync(bg)) {
    const b64 = fs.readFileSync(bg).toString('base64');
    await page.evaluate((u) => { const st = document.getElementById('stage'); st.style.background = `url(${u}) center/cover`; }, 'data:image/png;base64,' + b64);
  }
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(150);
  await page.screenshot({ path: path.join(outDir, `ui_${name}.png`) });
  await page.close();
  console.log('ok', name);
}
await browser.close();
