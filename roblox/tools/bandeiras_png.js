// 7x Kingdom — transforma as bandeiras oficiais (SVG, domínio público, em assets/bandeiras/svg) em PNG
// nas proporções oficiais, para o Blender e para enviar ao Roblox como imagem.
// Uso: node tools/bandeiras_png.js [largura]   (precisa do Playwright com Chromium)
const fs = require("fs");
const path = require("path");
const { chromium } = require("playwright");
const raiz = path.join(__dirname, "..", "assets", "bandeiras");
const largura = parseInt(process.argv[2] || "1024", 10);
(async () => {
  const nav = await chromium.launch();
  const pag = await nav.newPage();
  for (const arq of fs.readdirSync(path.join(raiz, "svg")).filter((f) => f.endsWith(".svg"))) {
    const svg = fs.readFileSync(path.join(raiz, "svg", arq), "utf8");
    const url = "data:image/svg+xml;base64," + Buffer.from(svg).toString("base64");
    await pag.setContent(`<html><body style="margin:0;background:transparent"><img id="b" src="${url}"></body></html>`);
    const dim = await pag.evaluate(async () => {
      const im = document.getElementById("b");
      await im.decode();
      return [im.naturalWidth, im.naturalHeight];
    });
    const altura = Math.round((largura * dim[1]) / dim[0]);
    await pag.setViewportSize({ width: largura, height: altura });
    await pag.evaluate(([w, h]) => {
      const im = document.getElementById("b");
      im.style.width = w + "px";
      im.style.height = h + "px";
      im.style.display = "block";
    }, [largura, altura]);
    const saida = path.join(raiz, arq.replace(".svg", ".png"));
    await pag.screenshot({ path: saida, clip: { x: 0, y: 0, width: largura, height: altura } });
    console.log("ok", arq, largura + "x" + altura);
  }
  await nav.close();
})();
