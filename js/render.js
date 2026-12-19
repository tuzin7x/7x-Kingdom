// 7x Kingdom — desenho: base isométrica, mapa-múndi e retratos dos comandantes
(function () {
  const TW = 72, TH = 36; // tamanho do losango isométrico
  G.TW = TW; G.TH = TH;
  const P = (gx, gy, h) => [(gx - gy) * TW / 2, (gx + gy) * TH / 2 - (h || 0)];
  G.isoP = P;

  // ---------- utilidades de cor e forma ----------
  function shade(hex, f) {
    let c = hex.replace('#', ''); if (c.length === 3) c = c.split('').map(x => x + x).join('');
    const n = parseInt(c, 16); let r = n >> 16, g = n >> 8 & 255, b = n & 255;
    if (f < 0) { r *= 1 + f; g *= 1 + f; b *= 1 + f; } else { r += (255 - r) * f; g += (255 - g) * f; b += (255 - b) * f; }
    return 'rgb(' + (r | 0) + ',' + (g | 0) + ',' + (b | 0) + ')';
  }
  G.shade = shade;
  function poly(c, pts, fill, stroke) {
    c.beginPath(); c.moveTo(pts[0][0], pts[0][1]);
    for (let i = 1; i < pts.length; i++) c.lineTo(pts[i][0], pts[i][1]);
    c.closePath();
    if (fill) { c.fillStyle = fill; c.fill(); }
    if (stroke) { c.strokeStyle = stroke; c.lineWidth = 1; c.stroke(); }
  }
  // caixa isométrica: centro (cx,cy) na grade, largura w (eixo x), profundidade d (eixo y), altura h px, base z px
  function box(c, cx, cy, w, d, h, col, z) {
    z = z || 0;
    const x0 = cx - w / 2, x1 = cx + w / 2, y0 = cy - d / 2, y1 = cy + d / 2, e = 'rgba(0,0,0,.18)';
    poly(c, [P(x0, y1, z), P(x1, y1, z), P(x1, y1, z + h), P(x0, y1, z + h)], shade(col, -0.18), e);
    poly(c, [P(x1, y1, z), P(x1, y0, z), P(x1, y0, z + h), P(x1, y1, z + h)], shade(col, -0.36), e);
    poly(c, [P(x0, y0, z + h), P(x1, y0, z + h), P(x1, y1, z + h), P(x0, y1, z + h)], shade(col, 0.08), e);
  }
  function gable(c, cx, cy, w, d, z, rh, col) {
    const x0 = cx - w / 2, x1 = cx + w / 2, y0 = cy - d / 2, y1 = cy + d / 2, e = 'rgba(0,0,0,.2)';
    poly(c, [P(x0, y0, z), P(x1, y0, z), P(x1, cy, z + rh), P(x0, cy, z + rh)], shade(col, 0.12), e);
    poly(c, [P(x1, y1, z), P(x1, y0, z), P(x1, cy, z + rh)], shade(col, -0.3), e);
    poly(c, [P(x0, y1, z), P(x1, y1, z), P(x1, cy, z + rh), P(x0, cy, z + rh)], shade(col, -0.05), e);
  }
  function cyl(c, cx, cy, r, h, col, z) {
    z = z || 0;
    const [x, y] = P(cx, cy, z), rx = r * TW * 0.7, ry = rx / 2;
    c.fillStyle = shade(col, -0.25);
    c.beginPath(); c.ellipse(x, y, rx, ry, 0, 0, Math.PI); c.lineTo(x - rx, y - h); c.ellipse(x, y - h, rx, ry, 0, Math.PI, 0, true); c.closePath(); c.fill();
    const g = c.createLinearGradient(x - rx, 0, x + rx, 0); g.addColorStop(0, shade(col, -0.05)); g.addColorStop(0.5, shade(col, -0.2)); g.addColorStop(1, shade(col, -0.45));
    c.fillStyle = g; c.fillRect(x - rx, y - h, rx * 2, h);
    c.fillStyle = shade(col, -0.3); c.beginPath(); c.ellipse(x, y, rx, ry, 0, 0, Math.PI); c.fill();
    c.fillStyle = g; c.beginPath(); c.ellipse(x, y, rx, ry, 0, 0, Math.PI); c.fill();
    c.fillStyle = shade(col, 0.12); c.beginPath(); c.ellipse(x, y - h, rx, ry, 0, 0, Math.PI * 2); c.fill();
  }
  // janela/porta numa face frontal-esquerda (eixo x) ou frontal-direita (eixo y)
  function winL(c, cx, cy, w, d, u, z, ww, wh, col) {
    const y1 = cy + d / 2, xa = cx - w / 2 + u * w - ww / 2, xb = xa + ww;
    poly(c, [P(xa, y1, z), P(xb, y1, z), P(xb, y1, z + wh), P(xa, y1, z + wh)], col);
  }
  function winR(c, cx, cy, w, d, u, z, ww, wh, col) {
    const x1 = cx + w / 2, ya = cy + d / 2 - u * d - ww / 2, yb = ya + ww;
    poly(c, [P(x1, yb, z), P(x1, ya, z), P(x1, ya, z + wh), P(x1, yb, z + wh)], col);
  }
  function flag(c, x, y, h, col, t, ph) {
    c.strokeStyle = '#3a3a3a'; c.lineWidth = 2; c.beginPath(); c.moveTo(x, y); c.lineTo(x, y - h); c.stroke();
    const wv = Math.sin(t / 300 + (ph || 0)) * 3;
    c.fillStyle = col; c.beginPath(); c.moveTo(x, y - h); c.quadraticCurveTo(x + 10, y - h - 3 + wv, x + 20, y - h + wv);
    c.lineTo(x + 20, y - h + 12 + wv); c.quadraticCurveTo(x + 10, y - h + 9 + wv, x, y - h + 12); c.closePath(); c.fill();
  }
  function sandbags(c, x0, y0, x1, y1, z) {
    const n = Math.max(2, Math.round(Math.hypot(x1 - x0, y1 - y0) * 3));
    for (let row = 0; row < 2; row++) for (let i = 0; i <= n; i++) {
      const gx = x0 + (x1 - x0) * i / n, gy = y0 + (y1 - y0) * i / n, [x, y] = P(gx, gy, (z || 0) + row * 5);
      c.fillStyle = row ? '#c9b47d' : '#a8945f'; c.beginPath(); c.ellipse(x, y, 7, 4, 0, 0, Math.PI * 2); c.fill();
    }
  }
  function smoke(c, x, y, t, k) {
    for (let i = 0; i < 4; i++) {
      const p = ((t / 2200 + i / 4 + (k || 0)) % 1), r = 4 + p * 12;
      c.fillStyle = 'rgba(70,70,75,' + (0.42 * (1 - p)).toFixed(3) + ')';
      c.beginPath(); c.arc(x + p * 16 + Math.sin(p * 6) * 3, y - p * 55, r, 0, Math.PI * 2); c.fill();
    }
  }
  function tankSprite(c, x, y, s, col, dir) {
    c.save(); c.translate(x, y); c.scale(s * (dir || 1), s);
    c.fillStyle = '#2b2b2b'; c.beginPath(); c.roundRect(-16, -4, 32, 9, 4); c.fill();
    c.fillStyle = col; c.beginPath(); c.roundRect(-14, -11, 28, 9, 3); c.fill();
    c.fillStyle = shade(col, -0.15); c.beginPath(); c.roundRect(-7, -18, 14, 8, 3); c.fill();
    c.strokeStyle = shade(col, -0.3); c.lineWidth = 3; c.beginPath(); c.moveTo(6, -14); c.lineTo(22, -15); c.stroke();
    c.restore();
  }

  // ---------- edifícios ----------
  const B = {};
  B.hq = (c, sl, L, t) => {
    const { gx, gy } = sl, k = 1 + Math.min(L, 25) * 0.025;
    box(c, gx, gy, 3, 3, 8, '#8d8a7e');
    sandbags(c, gx - 1.45, gy + 1.45, gx + 1.45, gy + 1.45, 8);
    box(c, gx - 0.2, gy - 0.1, 2.3, 1.9, 34 * k, '#9b4a3a', 8);
    for (let i = 0; i < 4; i++) { winL(c, gx - 0.2, gy - 0.1, 2.3, 1.9, 0.15 + i * 0.23, 16, 0.22, 10, '#2f3b46'); winR(c, gx - 0.2, gy - 0.1, 2.3, 1.9, 0.2 + i * 0.3, 16, 0.2, 10, i < 3 ? '#2f3b46' : 'rgba(0,0,0,0)'); }
    winL(c, gx - 0.2, gy - 0.1, 2.3, 1.9, 0.5, 8, 0.4, 14, '#3a2a22');
    box(c, gx - 0.2, gy - 0.1, 2.4, 2.0, 4, '#6f6a5e', 8 + 34 * k);
    box(c, gx + 0.1, gy - 0.4, 0.8, 0.8, 26 * k, '#a85544', 12 + 34 * k);
    box(c, gx + 0.1, gy - 0.4, 0.9, 0.9, 3, '#6f6a5e', 12 + 60 * k);
    const [ax, ay] = P(gx + 0.1, gy - 0.4, 15 + 60 * k);
    c.strokeStyle = '#444'; c.lineWidth = 2; c.beginPath(); c.moveTo(ax - 6, ay); c.lineTo(ax - 6, ay - 30); c.stroke();
    c.fillStyle = Math.sin(t / 400) > 0 ? '#ff4136' : '#7a1f1f'; c.beginPath(); c.arc(ax - 6, ay - 31, 2.5, 0, 7); c.fill();
    flag(c, ax + 6, ay, 34, '#2e5e3a', t);
    c.fillStyle = '#fff'; c.font = 'bold 8px sans-serif'; c.fillText('7x', ax + 10, ay - 25 + Math.sin(t / 300) * 1.5);
    if (L >= 5) { box(c, gx + 1.05, gy + 1.05, 0.6, 0.6, 30, '#7f7a6e', 8); flag(c, ...P(gx + 1.05, gy + 1.05, 38), 18, '#2e5e3a', t, 1); }
  };
  B.defense = (c, sl, L, t) => {
    const { gx, gy } = sl;
    box(c, gx, gy - 1.3, 0.9, 0.9, 30 + L, '#8c8b82'); winR(c, gx, gy - 1.3, 0.9, 0.9, 0.5, 20 + L, 0.5, 5, '#222');
    box(c, gx, gy + 1.3, 0.9, 0.9, 30 + L, '#8c8b82'); winR(c, gx, gy + 1.3, 0.9, 0.9, 0.5, 20 + L, 0.5, 5, '#222');
    box(c, gx, gy - 1.3, 1.1, 1.1, 4, '#6d6c64', 30 + L); box(c, gx, gy + 1.3, 1.1, 1.1, 4, '#6d6c64', 30 + L);
    const [x0, y0] = P(gx + 0.2, gy - 0.8, 10), [x1, y1] = P(gx + 0.2, gy + 0.8, 10);
    c.strokeStyle = '#d33'; c.lineWidth = 4; c.beginPath(); c.moveTo(x0, y0); c.lineTo(x1, y1); c.stroke();
    c.strokeStyle = '#fff'; c.setLineDash([5, 5]); c.beginPath(); c.moveTo(x0, y0); c.lineTo(x1, y1); c.stroke(); c.setLineDash([]);
  };
  B.farm = (c, sl, L, t) => {
    const { gx, gy } = sl;
    poly(c, [P(gx - 1, gy - 1), P(gx + 1, gy - 1), P(gx + 1, gy + 1), P(gx - 1, gy + 1)], '#7a5a32');
    for (let i = 0; i < 7; i++) { const yy = gy - 0.9 + i * 0.3; c.strokeStyle = i % 2 ? '#d9b84a' : '#a9c25a'; c.lineWidth = 5; c.beginPath(); c.moveTo(...P(gx - 0.95, yy)); c.lineTo(...P(gx + 0.2, yy)); c.stroke(); }
    box(c, gx + 0.55, gy - 0.35, 0.8, 1.0, 16, '#a63a2a'); gable(c, gx + 0.55, gy - 0.35, 0.8, 1.0, 16, 12, '#5a2a22');
    winR(c, gx + 0.55, gy - 0.35, 0.8, 1.0, 0.5, 0, 0.4, 11, '#f3e3c3');
    cyl(c, gx + 0.6, gy + 0.6, 0.22, 30, '#c9c3b5'); c.fillStyle = '#9a948a'; const [sx, sy] = P(gx + 0.6, gy + 0.6, 30); c.beginPath(); c.ellipse(sx, sy, 11, 6, 0, Math.PI, 0); c.fill();
  };
  B.steelmill = (c, sl, L, t) => {
    const { gx, gy } = sl;
    box(c, gx, gy + 0.1, 1.8, 1.4, 22, '#6e7178');
    for (let i = 0; i < 3; i++) gable(c, gx - 0.6 + i * 0.6, gy + 0.1, 0.6, 1.4, 22, 8, '#4f525a');
    winL(c, gx, gy + 0.1, 1.8, 1.4, 0.5, 0, 0.5, 14, '#ff8c2a');
    cyl(c, gx - 0.55, gy - 0.75, 0.13, 50 + L, '#8a5a44'); cyl(c, gx + 0.1, gy - 0.75, 0.13, 42 + L, '#8a5a44');
    smoke(c, ...P(gx - 0.55, gy - 0.75, 52 + L), t, 0); smoke(c, ...P(gx + 0.1, gy - 0.75, 44 + L), t, 0.5);
  };
  B.oilwell = (c, sl, L, t) => {
    const { gx, gy } = sl;
    poly(c, [P(gx - 1, gy - 1), P(gx + 1, gy - 1), P(gx + 1, gy + 1), P(gx - 1, gy + 1)], '#6b6350');
    const [bx, by] = P(gx - 0.3, gy - 0.2);
    c.strokeStyle = '#3a3a3a'; c.lineWidth = 2;
    c.beginPath(); c.moveTo(bx - 14, by); c.lineTo(bx, by - 62); c.lineTo(bx + 14, by); c.moveTo(bx - 9, by - 20); c.lineTo(bx + 9, by - 20); c.moveTo(bx - 5, by - 40); c.lineTo(bx + 5, by - 40); c.moveTo(bx - 14, by); c.lineTo(bx + 9, by - 20); c.moveTo(bx + 14, by); c.lineTo(bx - 9, by - 20); c.stroke();
    const [px, py] = P(gx + 0.45, gy + 0.3), a = Math.sin(t / 500) * 0.35;
    c.fillStyle = '#3a3a3a'; c.fillRect(px - 2, py - 22, 4, 22);
    c.save(); c.translate(px, py - 22); c.rotate(a); c.fillStyle = '#c0392b'; c.fillRect(-20, -3, 36, 6); c.fillStyle = '#222'; c.fillRect(-24, -5, 7, 14); c.restore();
    cyl(c, gx + 0.6, gy - 0.6, 0.25, 18, '#d8d3c4'); cyl(c, gx - 0.6, gy + 0.6, 0.2, 14, '#d8d3c4');
  };
  B.mint = (c, sl, L, t) => {
    const { gx, gy } = sl;
    box(c, gx, gy, 1.9, 1.6, 6, '#cfc9b8');
    box(c, gx, gy, 1.6, 1.3, 24, '#e8e2d0', 6);
    for (let i = 0; i < 5; i++) winL(c, gx, gy, 1.6, 1.3, 0.1 + i * 0.2, 6, 0.08, 22, '#b8b2a0');
    gable(c, gx, gy, 1.7, 1.4, 30, 10, '#a9a28e');
    c.fillStyle = '#d8a400'; const [x, y] = P(gx + 0.8, gy, 36); c.beginPath(); c.arc(x, y, 4, 0, 7); c.fill();
  };
  B.barracks = (c, sl, L, t) => {
    const { gx, gy } = sl;
    box(c, gx - 0.2, gy - 0.3, 1.6, 1.0, 18, '#7b7a52');
    gable(c, gx - 0.2, gy - 0.3, 1.7, 1.1, 18, 12, '#3f4a2c');
    for (let i = 0; i < 4; i++) winL(c, gx - 0.2, gy - 0.3, 1.6, 1.0, 0.15 + i * 0.23, 7, 0.16, 7, '#2a2a22');
    for (let i = 0; i < 2; i++) { const tx = gx - 0.6 + i * 0.8, ty = gy + 0.65; poly(c, [P(tx - 0.3, ty + 0.25), P(tx + 0.3, ty + 0.25), P(tx, ty, 14)], '#6b7a3f'); poly(c, [P(tx + 0.3, ty + 0.25), P(tx + 0.3, ty - 0.25), P(tx, ty, 14)], '#55632f'); }
    flag(c, ...P(gx + 0.8, gy + 0.6), 30, '#2e5e3a', t, 2);
  };
  B.artillery = (c, sl, L, t) => {
    const { gx, gy } = sl;
    poly(c, [P(gx - 1, gy - 1), P(gx + 1, gy - 1), P(gx + 1, gy + 1), P(gx - 1, gy + 1)], '#857653');
    sandbags(c, gx - 0.8, gy + 0.8, gx + 0.8, gy + 0.8); sandbags(c, gx + 0.8, gy + 0.8, gx + 0.8, gy - 0.8);
    const [x, y] = P(gx, gy, 6);
    c.fillStyle = '#3b4430'; c.beginPath(); c.arc(x - 8, y + 4, 7, 0, 7); c.arc(x + 8, y + 4, 7, 0, 7); c.fill();
    c.fillStyle = '#56603e'; c.fillRect(x - 12, y - 6, 24, 9);
    const a = -0.5 + Math.sin(t / 1500) * 0.08;
    c.save(); c.translate(x, y - 3); c.rotate(a); c.fillStyle = '#4a5238'; c.fillRect(0, -3, 40, 6); c.restore();
    box(c, gx - 0.6, gy - 0.6, 0.4, 0.3, 7, '#6b5a3a'); box(c, gx - 0.2, gy - 0.65, 0.4, 0.3, 7, '#6b5a3a');
  };
  B.tankfactory = (c, sl, L, t) => {
    const { gx, gy } = sl;
    box(c, gx, gy - 0.25, 1.9, 1.4, 20, '#7d8087');
    gable(c, gx, gy - 0.25, 2.0, 1.5, 20, 14, '#5b6068');
    winL(c, gx, gy - 0.25, 1.9, 1.4, 0.5, 0, 0.9, 16, '#2a2d33');
    for (let i = 0; i < 5; i++) winL(c, gx, gy - 0.25, 1.9, 1.4, 0.5, 2 + i * 3, 0.88, 0.6, '#444851');
    const mv = (t / 40) % 60;
    tankSprite(c, ...P(gx - 0.2 + mv / 120, gy + 0.85), 0.9, '#56603e');
  };
  B.hospital = (c, sl, L, t) => {
    const { gx, gy } = sl;
    box(c, gx, gy - 0.2, 1.7, 1.2, 20, '#ecebe4');
    box(c, gx, gy - 0.2, 1.8, 1.3, 3, '#c9c7bd', 20);
    for (let i = 0; i < 4; i++) winL(c, gx, gy - 0.2, 1.7, 1.2, 0.15 + i * 0.23, 9, 0.15, 6, '#8fb3c9');
    const cr = [[-0.12, -0.4], [0.12, -0.4], [0.12, -0.12], [0.4, -0.12], [0.4, 0.12], [0.12, 0.12], [0.12, 0.4], [-0.12, 0.4], [-0.12, 0.12], [-0.4, 0.12], [-0.4, -0.12], [-0.12, -0.12]];
    poly(c, cr.map(([a, b]) => P(gx + a, gy - 0.2 + b, 23)), '#d22b2b');
    const tx = gx - 0.4, ty = gy + 0.75; poly(c, [P(tx - 0.35, ty + 0.25), P(tx + 0.35, ty + 0.25), P(tx, ty, 13)], '#e4e2d6'); poly(c, [P(tx + 0.35, ty + 0.25), P(tx + 0.35, ty - 0.25), P(tx, ty, 13)], '#c8c6ba');
  };
  B.lab = (c, sl, L, t) => {
    const { gx, gy } = sl;
    box(c, gx, gy, 1.5, 1.6, 22, '#b9bec4');
    for (let i = 0; i < 3; i++) winL(c, gx, gy, 1.5, 1.6, 0.2 + i * 0.3, 10, 0.2, 7, '#4fa3d1');
    box(c, gx - 0.2, gy - 0.3, 0.6, 0.6, 16, '#9aa0a7', 22);
    const [x, y] = P(gx - 0.2, gy - 0.3, 40), a = t / 1200;
    c.strokeStyle = '#555'; c.lineWidth = 2; c.beginPath(); c.moveTo(x, y); c.lineTo(x, y - 8); c.stroke();
    c.save(); c.translate(x, y - 10); c.scale(Math.cos(a), 1); c.fillStyle = '#e8eef2'; c.beginPath(); c.ellipse(0, 0, 13, 9, 0, 0, Math.PI * 2); c.fill(); c.strokeStyle = '#7a8a96'; c.stroke(); c.restore();
  };
  B.command = (c, sl, L, t) => {
    const { gx, gy } = sl;
    box(c, gx, gy, 1.7, 1.5, 22, '#8a7a5e');
    gable(c, gx, gy, 1.8, 1.6, 22, 11, '#4a3c2c');
    for (let i = 0; i < 3; i++) winL(c, gx, gy, 1.7, 1.5, 0.2 + i * 0.3, 9, 0.2, 8, '#f6d27a');
    winR(c, gx, gy, 1.7, 1.5, 0.5, 0, 0.35, 13, '#3a2a1e');
    const [x, y] = P(gx - 0.5, gy - 0.4, 33);
    c.strokeStyle = '#333'; c.lineWidth = 1.5; c.beginPath(); c.moveTo(x, y); c.lineTo(x, y - 34); c.moveTo(x - 6, y - 24); c.lineTo(x + 6, y - 24); c.moveTo(x - 4, y - 30); c.lineTo(x + 4, y - 30); c.stroke();
    flag(c, ...P(gx + 0.7, gy + 0.6, 0), 40, '#b3122e', t, 3);
  };
  B.depot = (c, sl, L, t) => {
    const { gx, gy } = sl;
    box(c, gx, gy - 0.2, 1.8, 1.3, 12, '#7c7b73');
    poly(c, [P(gx - 0.9, gy + 0.45, 12), P(gx + 0.9, gy + 0.45, 12), P(gx + 0.9, gy - 0.85, 12), P(gx - 0.9, gy - 0.85, 12)], '#5f7a45');
    winL(c, gx, gy - 0.2, 1.8, 1.3, 0.5, 0, 0.6, 9, '#3a3a36');
    box(c, gx - 0.6, gy + 0.75, 0.35, 0.35, 8, '#8a6a3a'); box(c, gx - 0.2, gy + 0.75, 0.35, 0.35, 8, '#8a6a3a'); box(c, gx - 0.4, gy + 0.75, 0.35, 0.35, 8, '#9a7a4a', 8);
    cyl(c, gx + 0.55, gy + 0.75, 0.1, 10, '#2f4f6f'); cyl(c, gx + 0.8, gy + 0.65, 0.1, 10, '#2f4f6f');
  };
  B.embassy = (c, sl, L, t) => {
    const { gx, gy } = sl;
    box(c, gx, gy, 1.7, 1.4, 22, '#d9d2bf');
    for (let i = 0; i < 4; i++) winL(c, gx, gy, 1.7, 1.4, 0.15 + i * 0.23, 9, 0.12, 9, '#7a8b9a');
    box(c, gx, gy, 0.8, 0.8, 6, '#c2b9a2', 22);
    const [x, y] = P(gx, gy, 28); c.fillStyle = '#5e8a74'; c.beginPath(); c.ellipse(x, y, 18, 14, 0, Math.PI, 0); c.fill();
    const cols = ['#2e5e3a', '#c0392b', '#2d3f7a'];
    cols.forEach((col, i) => flag(c, ...P(gx - 0.6 + i * 0.6, gy + 0.95), 30, col, t, i));
  };

  // ---------- cena da base ----------
  const CITY = { trees: [], soldiers: [], ring: 18.6, min: -0.6 };
  (function initCity() {
    const r = G.rng(77);
    for (let i = 0; i < 140; i++) {
      const gx = -7 + r() * 33, gy = -7 + r() * 33;
      if (gx > -1.6 && gx < 19.6 && gy > -1.6 && gy < 19.6) continue;
      CITY.trees.push({ gx, gy, s: 0.7 + r() * 0.6, k: r() < 0.3 ? 1 : 0 });
    }
    for (let i = 0; i < 9; i++) CITY.soldiers.push({ a: r() * 10, sp: 0.04 + r() * 0.04, route: i % 4 });
  })();
  function ground(c) {
    // grama
    poly(c, [P(-8, -8), P(27, -8), P(27, 27), P(-8, 27)], '#6f8f45');
    const r = G.rng(5);
    for (let gx = -8; gx < 27; gx += 1) for (let gy = -8; gy < 27; gy += 1) {
      const v = r();
      if (v < 0.35) poly(c, [P(gx, gy), P(gx + 1, gy), P(gx + 1, gy + 1), P(gx, gy + 1)], v < 0.12 ? '#68873f' : '#76964b');
    }
    // terreno batido da base
    const a = CITY.min, b = CITY.ring;
    poly(c, [P(a, a), P(b, a), P(b, b), P(a, b)], '#a39466');
    for (let i = 0; i < 60; i++) { const gx = a + r() * (b - a), gy = a + r() * (b - a); c.fillStyle = 'rgba(90,75,45,.18)'; const [x, y] = P(gx, gy); c.beginPath(); c.ellipse(x, y, 10 + r() * 20, 5 + r() * 9, 0, 0, 7); c.fill(); }
    // estradas
    c.strokeStyle = '#6e6a5e'; c.lineWidth = 16; c.lineCap = 'round';
    const road = pts => { c.beginPath(); c.moveTo(...P(pts[0][0], pts[0][1])); for (const p of pts.slice(1)) c.lineTo(...P(p[0], p[1])); c.stroke(); };
    road([[9, 9], [9, 25]]); road([[9, 9], [25, 9]]); road([[2, 7.2], [17.5, 7.2]]); road([[7.2, 2], [7.2, 17.5]]); road([[11, 2], [11, 17.5]]); road([[2, 11], [17.5, 11]]);
    c.strokeStyle = '#d8d0b0'; c.lineWidth = 1.5; c.setLineDash([8, 10]); road([[9, 12], [9, 25]]); road([[12, 9], [25, 9]]); c.setLineDash([]);
    c.lineCap = 'butt';
  }
  function perimeter(c, front) {
    // arame + sacos de areia ao redor da base; front=true desenha lados da frente
    const a = CITY.min, b = CITY.ring;
    if (!front) { sandbags(c, a, a, b, a); sandbags(c, a, a, a, b); }
    else { sandbags(c, a, b, b, b); sandbags(c, b, a, b, 7.6); sandbags(c, b, 10.4, b, b); }
    const towers = front ? [[b, b], [a, b], [b, a]] : [[a, a]];
    for (const [gx, gy] of towers) {
      const [x, y] = P(gx, gy);
      c.strokeStyle = '#5a4a32'; c.lineWidth = 2; c.beginPath(); c.moveTo(x - 8, y); c.lineTo(x - 5, y - 34); c.moveTo(x + 8, y); c.lineTo(x + 5, y - 34); c.moveTo(x - 7, y - 10); c.lineTo(x + 7, y - 22); c.stroke();
      c.fillStyle = '#7a6a4a'; c.fillRect(x - 9, y - 42, 18, 9); c.fillStyle = '#4a3c2c'; c.beginPath(); c.moveTo(x - 11, y - 42); c.lineTo(x, y - 50); c.lineTo(x + 11, y - 42); c.fill();
    }
  }
  function tree(c, tr) {
    const [x, y] = P(tr.gx, tr.gy);
    c.fillStyle = 'rgba(0,0,0,.18)'; c.beginPath(); c.ellipse(x, y, 13 * tr.s, 6 * tr.s, 0, 0, 7); c.fill();
    c.fillStyle = '#5a3c22'; c.fillRect(x - 2, y - 12 * tr.s, 4, 12 * tr.s);
    if (tr.k) { c.fillStyle = '#2f5a2e'; for (let i = 0; i < 3; i++) { c.beginPath(); c.moveTo(x - (14 - i * 3) * tr.s, y - (8 + i * 10) * tr.s); c.lineTo(x, y - (30 + i * 10) * tr.s); c.lineTo(x + (14 - i * 3) * tr.s, y - (8 + i * 10) * tr.s); c.fill(); } }
    else { c.fillStyle = '#3f6e2f'; c.beginPath(); c.arc(x, y - 20 * tr.s, 12 * tr.s, 0, 7); c.fill(); c.fillStyle = '#4f823a'; c.beginPath(); c.arc(x - 4 * tr.s, y - 24 * tr.s, 7 * tr.s, 0, 7); c.fill(); }
  }
  const ROUTES = [[[9, 12], [9, 17.5]], [[12, 9], [17.5, 9]], [[2, 7.2], [17.5, 7.2]], [[7.2, 2], [7.2, 17.5]]];
  function soldier(c, x, y, t, ph) {
    const step = Math.sin(t / 120 + ph) * 2;
    c.fillStyle = 'rgba(0,0,0,.2)'; c.beginPath(); c.ellipse(x, y, 4, 2, 0, 0, 7); c.fill();
    c.strokeStyle = '#3d4630'; c.lineWidth = 2; c.beginPath(); c.moveTo(x - 1, y - 6); c.lineTo(x - 1 + step, y); c.moveTo(x + 1, y - 6); c.lineTo(x + 1 - step, y); c.stroke();
    c.fillStyle = '#56603e'; c.fillRect(x - 3, y - 13, 6, 8);
    c.fillStyle = '#e0b48a'; c.beginPath(); c.arc(x, y - 15, 2.5, 0, 7); c.fill();
    c.fillStyle = '#4a5238'; c.beginPath(); c.arc(x, y - 16, 3, Math.PI, 0); c.fill();
    c.strokeStyle = '#2a2a2a'; c.lineWidth = 1; c.beginPath(); c.moveTo(x + 3, y - 12); c.lineTo(x + 5, y - 20); c.stroke();
  }

  G.cityHits = [];
  G.drawCity = function (c, s, t) {
    G.cityHits = [];
    ground(c);
    perimeter(c, false);
    // itens com profundidade
    const items = [];
    for (const tr of CITY.trees) items.push({ d: tr.gx + tr.gy, f: () => tree(c, tr) });
    for (const sl of G.SLOTS) items.push({ d: sl.gx + sl.gy + (sl.type === 'defense' ? 2 : 0), f: () => drawSlot(c, s, sl, t) });
    CITY.soldiers.forEach((so, i) => {
      const r = ROUTES[so.route], p = (so.a + t / 1000 * so.sp) % 2, f = p < 1 ? p : 2 - p;
      const gx = r[0][0] + (r[1][0] - r[0][0]) * f + (i % 2) * 0.25, gy = r[0][1] + (r[1][1] - r[0][1]) * f;
      items.push({ d: gx + gy + 0.5, f: () => soldier(c, ...P(gx, gy), t, i) });
    });
    // jipe na estrada principal
    const jp = (t / 9000) % 1, jx = 9 + 0.15, jy = 25 - jp * 16;
    items.push({ d: jx + jy, f: () => jeep(c, ...P(jx, jy), '#56603e') });
    items.sort((a, b) => a.d - b.d).forEach(i => i.f());
    perimeter(c, true);
  };
  function jeep(c, x, y, col) {
    c.fillStyle = 'rgba(0,0,0,.25)'; c.beginPath(); c.ellipse(x, y + 2, 14, 6, 0, 0, 7); c.fill();
    c.fillStyle = col; c.beginPath(); c.moveTo(x - 12, y - 2); c.lineTo(x + 4, y - 10); c.lineTo(x + 13, y - 6); c.lineTo(x - 3, y + 2); c.closePath(); c.fill();
    c.fillStyle = shade(col, -0.3); c.beginPath(); c.moveTo(x - 3, y + 2); c.lineTo(x + 13, y - 6); c.lineTo(x + 13, y - 2); c.lineTo(x - 3, y + 6); c.closePath(); c.fill();
    c.fillStyle = '#222'; c.beginPath(); c.arc(x - 8, y + 1, 2.5, 0, 7); c.arc(x + 8, y - 6, 2.5, 0, 7); c.fill();
  }
  function drawSlot(c, s, sl, t) {
    const b = s.b[sl.id], L = b ? b.lvl : 0, building = s.builders.find(q => q && q.slot === sl.id);
    const x0 = sl.gx - sl.w / 2, x1 = sl.gx + sl.w / 2, y0 = sl.gy - sl.d / 2, y1 = sl.gy + sl.d / 2;
    const top = P(sl.gx, sl.gy, sl.type === 'hq' ? 110 : 60);
    const bx = P(x0, y1)[0], bx2 = P(x1, y0)[0], by2 = P(x1, y1)[1];
    G.cityHits.push({ slot: sl.id, x: bx, y: top[1], w: bx2 - bx, h: by2 - top[1], d: sl.gx + sl.gy });
    if (!L) {
      const open = G.castle(s) >= sl.unlock;
      poly(c, [P(x0, y0), P(x1, y0), P(x1, y1), P(x0, y1)], open ? 'rgba(120,95,55,.55)' : 'rgba(60,60,50,.18)', open ? '#e9d9a6' : 'rgba(0,0,0,.15)');
      const [x, y] = P(sl.gx, sl.gy);
      if (building) { scaffold(c, sl, t); }
      else if (open) {
        c.fillStyle = '#5a4a32'; c.fillRect(x - 1.5, y - 26, 3, 26);
        c.fillStyle = '#e9b949'; c.beginPath(); c.roundRect(x - 13, y - 38, 26, 16, 3); c.fill();
        c.fillStyle = '#2a2a22'; c.font = 'bold 14px sans-serif'; c.textAlign = 'center'; c.fillText('+', x, y - 25); c.textAlign = 'left';
      } else {
        c.fillStyle = 'rgba(30,30,25,.55)'; c.beginPath(); c.roundRect(x - 26, y - 9, 52, 17, 8); c.fill();
        c.fillStyle = '#eee'; c.font = '600 10px sans-serif'; c.textAlign = 'center'; c.fillText('QG ' + sl.unlock, x, y + 3); c.textAlign = 'left';
      }
      return;
    }
    B[sl.type](c, sl, L, t);
    if (building) scaffold(c, sl, t);
    // selo de nível
    const [lx, ly] = P(x0, y1, 6);
    c.fillStyle = '#20251a'; c.beginPath(); c.arc(lx + 8, ly - 4, 10, 0, 7); c.fill();
    c.strokeStyle = '#e9b949'; c.lineWidth = 1.5; c.stroke();
    c.fillStyle = '#f3ecd6'; c.font = 'bold 11px sans-serif'; c.textAlign = 'center'; c.fillText(L, lx + 8, ly); c.textAlign = 'left';
    // bolha de coleta
    const prod = G.BUILDINGS[sl.type].prod;
    if (prod && b.acc >= Math.max(10, G.slotRate(s, sl.id) * 1.5) && !building) {
      const [bx0, by0] = P(sl.gx, sl.gy, 70), bob = Math.sin(t / 300 + sl.gx) * 4;
      c.fillStyle = 'rgba(255,255,255,.95)'; c.beginPath(); c.arc(bx0, by0 + bob, 15, 0, 7); c.fill();
      c.strokeStyle = '#2e5e3a'; c.lineWidth = 2; c.stroke();
      G.resIcon(c, prod, bx0, by0 + bob, 18);
      G.cityHits.push({ slot: sl.id, bubble: true, x: bx0 - 18, y: by0 - 18 + bob, w: 36, h: 36, d: 999 });
    }
  }
  function scaffold(c, sl, t) {
    const x0 = sl.gx - sl.w / 2 + 0.15, x1 = sl.gx + sl.w / 2 - 0.15, y0 = sl.gy - sl.d / 2 + 0.15, y1 = sl.gy + sl.d / 2 - 0.15, h = 40;
    c.strokeStyle = '#c8a24a'; c.lineWidth = 2;
    for (const [gx, gy] of [[x0, y1], [x1, y1], [x1, y0]]) { c.beginPath(); c.moveTo(...P(gx, gy)); c.lineTo(...P(gx, gy, h)); c.stroke(); }
    for (const z of [12, 26, 40]) { c.beginPath(); c.moveTo(...P(x0, y1, z)); c.lineTo(...P(x1, y1, z)); c.lineTo(...P(x1, y0, z)); c.stroke(); }
    const [x, y] = P(sl.gx, sl.gy, h + 14), a = Math.sin(t / 150) * 0.6;
    c.save(); c.translate(x, y); c.rotate(a); c.fillStyle = '#6b4a2a'; c.fillRect(-1.5, -2, 3, 16); c.fillStyle = '#9aa3ad'; c.fillRect(-7, -5, 14, 6); c.restore();
  }

  // ---------- ícones de recursos ----------
  G.resIcon = function (c, r, x, y, s) {
    const k = s / 20; c.save(); c.translate(x, y); c.scale(k, k);
    if (r === 'food') { c.fillStyle = '#d9a43a'; for (let i = -1; i <= 1; i++) { c.save(); c.rotate(i * 0.35); c.beginPath(); c.ellipse(0, -4, 3, 7, 0, 0, 7); c.fill(); c.restore(); } c.strokeStyle = '#8a6a2a'; c.lineWidth = 1.5; c.beginPath(); c.moveTo(0, 2); c.lineTo(0, 9); c.stroke(); }
    else if (r === 'steel') { c.fillStyle = '#8f9aa5'; c.beginPath(); c.moveTo(-9, 3); c.lineTo(-4, -4); c.lineTo(9, -4); c.lineTo(4, 3); c.closePath(); c.fill(); c.fillStyle = '#6b7580'; c.beginPath(); c.moveTo(-9, 3); c.lineTo(4, 3); c.lineTo(4, 7); c.lineTo(-9, 7); c.fill(); c.fillStyle = '#5a636c'; c.beginPath(); c.moveTo(4, 3); c.lineTo(9, -4); c.lineTo(9, 0); c.lineTo(4, 7); c.fill(); }
    else if (r === 'oil') { c.fillStyle = '#2b2f36'; c.beginPath(); c.moveTo(0, -9); c.bezierCurveTo(6, -2, 8, 2, 8, 4); c.arc(0, 4, 8, 0, Math.PI); c.bezierCurveTo(-8, 2, -6, -2, 0, -9); c.fill(); c.fillStyle = 'rgba(255,255,255,.4)'; c.beginPath(); c.ellipse(-3, 3, 2, 3, 0.4, 0, 7); c.fill(); }
    else if (r === 'gold') { c.fillStyle = '#e8b923'; c.beginPath(); c.moveTo(-9, 5); c.lineTo(-5, -3); c.lineTo(5, -3); c.lineTo(9, 5); c.closePath(); c.fill(); c.fillStyle = '#ffe37a'; c.fillRect(-4, -2, 8, 3); }
    else if (r === 'gems') { c.fillStyle = '#d94b3d'; c.beginPath(); for (let i = 0; i < 10; i++) { const a = i / 10 * Math.PI * 2 - Math.PI / 2, rr = i % 2 ? 4 : 9; c.lineTo(Math.cos(a) * rr, Math.sin(a) * rr); } c.closePath(); c.fill(); c.fillStyle = '#ffd84a'; c.beginPath(); c.arc(0, 0, 2.5, 0, 7); c.fill(); }
    c.restore();
  };
  G.resIconURL = (function () {
    const cache = {};
    return r => {
      if (cache[r]) return cache[r];
      const cv = document.createElement('canvas'); cv.width = cv.height = 48;
      const c = cv.getContext('2d'); G.resIcon(c, r, 24, 25, 40);
      return (cache[r] = cv.toDataURL());
    };
  })();

  // ---------- mapa-múndi (vista de cima) ----------
  const T = 40; G.WT = T;
  const chunks = {};
  const TER = ['#7d9a4e', '#4e7a3a', '#9a9a62', '#4a86a8', '#8a8478'];
  function chunk(cx, cy) {
    const key = cx + ',' + cy; if (chunks[key]) return chunks[key];
    const N = 8, cv = document.createElement('canvas'); cv.width = cv.height = N * T;
    const c = cv.getContext('2d');
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
      const wx = cx * N + x, wy = cy * N + y;
      if (wx >= G.MAP || wy >= G.MAP) { c.fillStyle = '#2c3a4a'; c.fillRect(x * T, y * T, T, T); continue; }
      const tile = G.terrain[wy][wx], px = x * T, py = y * T;
      c.fillStyle = tile.t === 0 ? shade(TER[0], (tile.v - 0.5) * 0.08) : TER[tile.t];
      c.fillRect(px, py, T, T);
      if (tile.t === 1) { for (let i = 0; i < 4; i++) { const tx = px + 8 + (i % 2) * 18 + tile.v * 6, ty = py + 10 + Math.floor(i / 2) * 18; c.fillStyle = '#2f5a2e'; c.beginPath(); c.arc(tx, ty, 8, 0, 7); c.fill(); c.fillStyle = '#3f6e35'; c.beginPath(); c.arc(tx - 2, ty - 2, 5, 0, 7); c.fill(); } }
      else if (tile.t === 2) { c.strokeStyle = 'rgba(80,70,40,.35)'; c.lineWidth = 2; c.beginPath(); c.arc(px + 20, py + 28, 14, Math.PI * 1.1, Math.PI * 1.9); c.stroke(); }
      else if (tile.t === 3) { c.strokeStyle = 'rgba(255,255,255,.25)'; c.lineWidth = 1.5; c.beginPath(); c.moveTo(px + 8, py + 15 + tile.v * 10); c.quadraticCurveTo(px + 14, py + 11 + tile.v * 10, px + 20, py + 15 + tile.v * 10); c.stroke(); }
      else if (tile.t === 4) { c.fillStyle = '#6e6a62'; c.beginPath(); c.moveTo(px + 2, py + 36); c.lineTo(px + 20, py + 4); c.lineTo(px + 38, py + 36); c.fill(); c.fillStyle = '#eeeeea'; c.beginPath(); c.moveTo(px + 14, py + 15); c.lineTo(px + 20, py + 4); c.lineTo(px + 26, py + 15); c.fill(); }
      else if (tile.v < 0.06) { c.fillStyle = 'rgba(60,50,30,.35)'; c.beginPath(); c.ellipse(px + 20, py + 20, 7, 5, 0, 0, 7); c.fill(); }
    }
    return (chunks[key] = cv);
  }
  G.resetChunks = () => { for (const k in chunks) delete chunks[k]; };

  function label(c, x, y, txt, bg) {
    c.font = '600 11px sans-serif'; const w = c.measureText(txt).width + 10;
    c.fillStyle = bg || 'rgba(20,24,16,.78)'; c.beginPath(); c.roundRect(x - w / 2, y - 8, w, 16, 8); c.fill();
    c.fillStyle = '#f3ecd6'; c.textAlign = 'center'; c.fillText(txt, x, y + 4); c.textAlign = 'left';
  }
  function baseIcon(c, x, y, col, big) {
    const r = big ? 30 : 24;
    c.fillStyle = 'rgba(0,0,0,.25)'; c.beginPath(); c.ellipse(x, y + r * 0.6, r * 1.1, r * 0.45, 0, 0, 7); c.fill();
    c.fillStyle = '#a39466'; c.beginPath(); c.roundRect(x - r, y - r * 0.6, r * 2, r * 1.3, 6); c.fill();
    c.strokeStyle = '#c9b47d'; c.lineWidth = 4; c.stroke();
    c.fillStyle = '#9b4a3a'; c.fillRect(x - r * 0.5, y - r * 0.9, r, r * 0.9);
    c.fillStyle = '#6f6a5e'; c.fillRect(x - r * 0.55, y - r * 1.0, r * 1.1, 4);
    c.fillStyle = '#7d8087'; c.fillRect(x + r * 0.25, y - r * 0.1, r * 0.6, r * 0.5); c.fillRect(x - r * 0.85, y - r * 0.1, r * 0.6, r * 0.5);
    c.strokeStyle = '#333'; c.lineWidth = 2; c.beginPath(); c.moveTo(x, y - r * 0.9); c.lineTo(x, y - r * 1.8); c.stroke();
    c.fillStyle = col; c.fillRect(x, y - r * 1.8, r * 0.7, r * 0.45);
  }
  function nodeIcon(c, o, x, y) {
    c.fillStyle = 'rgba(0,0,0,.2)'; c.beginPath(); c.ellipse(x, y + 12, 16, 6, 0, 0, 7); c.fill();
    if (o.res === 'food') { c.fillStyle = '#c9a43a'; c.fillRect(x - 16, y - 8, 32, 20); c.strokeStyle = '#a07c2a'; c.lineWidth = 2; for (let i = 0; i < 4; i++) { c.beginPath(); c.moveTo(x - 14, y - 4 + i * 5); c.lineTo(x + 14, y - 4 + i * 5); c.stroke(); } c.fillStyle = '#8a3a2a'; c.fillRect(x + 4, y - 18, 12, 11); c.fillStyle = '#5a2a22'; c.beginPath(); c.moveTo(x + 2, y - 18); c.lineTo(x + 10, y - 25); c.lineTo(x + 18, y - 18); c.fill(); }
    else if (o.res === 'steel') { const cols = ['#7d858d', '#9aa3ad', '#5f676f', '#8a5a44']; for (let i = 0; i < 6; i++) { c.fillStyle = cols[i % 4]; c.save(); c.translate(x - 10 + (i % 3) * 10, y - 2 - Math.floor(i / 3) * 8); c.rotate(i * 0.7); c.fillRect(-7, -3, 14, 6); c.restore(); } }
    else if (o.res === 'oil') { c.strokeStyle = '#2b2b2b'; c.lineWidth = 2; c.beginPath(); c.moveTo(x - 10, y + 10); c.lineTo(x, y - 22); c.lineTo(x + 10, y + 10); c.moveTo(x - 6, y - 2); c.lineTo(x + 6, y - 2); c.stroke(); c.fillStyle = '#1e1e22'; c.beginPath(); c.ellipse(x + 12, y + 9, 9, 4, 0, 0, 7); c.fill(); }
    else { c.fillStyle = '#6e6a62'; c.beginPath(); c.moveTo(x - 18, y + 10); c.lineTo(x - 4, y - 14); c.lineTo(x + 18, y + 10); c.fill(); c.fillStyle = '#2a2622'; c.beginPath(); c.arc(x, y + 6, 6, Math.PI, 0); c.fill(); c.fillStyle = '#ffd84a'; c.beginPath(); c.arc(x - 8, y + 2, 2.5, 0, 7); c.arc(x + 8, y - 1, 2, 0, 7); c.arc(x + 3, y - 6, 2, 0, 7); c.fill(); }
  }
  function monIcon(c, o, x, y, t) {
    const kind = G.monsterKind(o.lvl).kind, bob = Math.sin(t / 400 + o.id) * 1.5;
    c.fillStyle = 'rgba(0,0,0,.25)'; c.beginPath(); c.ellipse(x, y + 12, 18, 6, 0, 0, 7); c.fill();
    if (kind === 'militia') {
      for (const dx of [-10, 9]) { c.fillStyle = '#7a6a4a'; c.beginPath(); c.moveTo(x + dx - 10, y + 10); c.lineTo(x + dx, y - 8); c.lineTo(x + dx + 10, y + 10); c.fill(); c.fillStyle = '#4a3c2c'; c.beginPath(); c.moveTo(x + dx - 2, y + 10); c.lineTo(x + dx, y + 2); c.lineTo(x + dx + 2, y + 10); c.fill(); }
      c.strokeStyle = '#333'; c.lineWidth = 2; c.beginPath(); c.moveTo(x, y + 8); c.lineTo(x, y - 22); c.stroke(); c.fillStyle = '#1e1e1e'; c.fillRect(x, y - 22 + bob, 12, 8);
      c.fillStyle = '#ff9a3a'; c.beginPath(); c.arc(x + 2, y + 12, 3 + Math.sin(t / 90) * 1, 0, 7); c.fill();
    } else if (kind === 'convoy') {
      for (let i = 0; i < 2; i++) { const tx = x - 12 + i * 16, ty = y + i * 4 + bob; c.fillStyle = '#5a5a4a'; c.fillRect(tx - 9, ty - 9, 18, 11); c.fillStyle = '#3a3a30'; c.fillRect(tx + 5, ty - 6, 6, 8); c.fillStyle = '#1e1e1e'; c.beginPath(); c.arc(tx - 5, ty + 3, 3, 0, 7); c.arc(tx + 6, ty + 3, 3, 0, 7); c.fill(); }
    } else if (kind === 'bunker') {
      c.fillStyle = '#8c8b82'; c.beginPath(); c.ellipse(x, y + 2, 20, 12, 0, Math.PI, 0); c.lineTo(x + 20, y + 8); c.lineTo(x - 20, y + 8); c.fill();
      c.fillStyle = '#2a2a26'; c.fillRect(x - 10, y - 3, 20, 4);
      c.strokeStyle = '#555'; c.lineWidth = 1; for (let i = -18; i < 18; i += 6) { c.beginPath(); c.moveTo(x + i, y + 13); c.lineTo(x + i + 4, y + 10); c.stroke(); }
    } else {
      tankSprite(c, x, y + 6 + bob, 1.6, '#5a2a2a');
      c.fillStyle = 'rgba(255,60,40,' + (0.4 + Math.sin(t / 200) * 0.3).toFixed(2) + ')'; c.beginPath(); c.arc(x - 2, y - 20 + bob, 3, 0, 7); c.fill();
    }
  }
  G.worldHit = function (s, wx, wy) {
    const tx = wx / T, ty = wy / T;
    let best = null, bd = 1.2;
    for (const o of s.world.objs) { const d = Math.hypot(o.x + 0.5 - tx, o.y + 0.5 - ty), lim = o.k === 'ai' ? 1.6 : 1; if (d < lim && d < bd) { bd = d; best = o; } }
    const h = s.world.home; if (Math.hypot(h.x + 0.5 - tx, h.y + 0.5 - ty) < 1.6) return { k: 'home', x: h.x, y: h.y };
    return best;
  };
  G.drawWorld = function (c, s, t, view) {
    // view: {x0,y0,x1,y1} em px do mundo
    const N = 8;
    const c0 = Math.max(0, Math.floor(view.x0 / (N * T))), c1 = Math.min(Math.ceil(G.MAP / N) - 1, Math.floor(view.x1 / (N * T)));
    const r0 = Math.max(0, Math.floor(view.y0 / (N * T))), r1 = Math.min(Math.ceil(G.MAP / N) - 1, Math.floor(view.y1 / (N * T)));
    c.fillStyle = '#2c3a4a'; c.fillRect(view.x0, view.y0, view.x1 - view.x0, view.y1 - view.y0);
    for (let cy = r0; cy <= r1; cy++) for (let cx = c0; cx <= c1; cx++) c.drawImage(chunk(cx, cy), cx * N * T, cy * N * T);
    const h = s.world.home;
    // território
    c.fillStyle = 'rgba(46,94,58,.13)'; c.strokeStyle = 'rgba(46,94,58,.7)'; c.lineWidth = 3; c.setLineDash([10, 8]);
    c.beginPath(); c.arc((h.x + 0.5) * T, (h.y + 0.5) * T, T * 5, 0, 7); c.fill(); c.stroke(); c.setLineDash([]);
    const vis = o => (o.x + 2) * T > view.x0 && (o.x - 2) * T < view.x1 && (o.y + 2) * T > view.y0 && (o.y - 2) * T < view.y1;
    for (const o of s.world.objs) if (o.k === 'ai' && vis(o)) { c.fillStyle = o.color + '22'; c.strokeStyle = o.color + 'aa'; c.lineWidth = 2; c.beginPath(); c.arc((o.x + 0.5) * T, (o.y + 0.5) * T, T * 3.5, 0, 7); c.fill(); c.stroke(); }
    // marchas (linhas)
    for (const m of s.marches) {
      const p = G.marchPos(s, m, t);
      c.strokeStyle = m.phase === 'back' ? 'rgba(255,255,255,.75)' : m.type === 'gather' ? 'rgba(233,185,73,.95)' : 'rgba(217,75,61,.95)';
      c.lineWidth = 3; c.setLineDash([8, 6]); c.lineDashOffset = -t / 40;
      c.beginPath(); c.moveTo((h.x + 0.5) * T, (h.y + 0.5) * T); c.lineTo((m.tx + 0.5) * T, (m.ty + 0.5) * T); c.stroke(); c.setLineDash([]);
    }
    for (const inc of s.incoming) {
      const f = Math.min(1, (t - inc.start) / (inc.arrive - inc.start)), x = inc.x + (h.x - inc.x) * f, y = inc.y + (h.y - inc.y) * f;
      c.strokeStyle = 'rgba(255,40,40,.9)'; c.lineWidth = 3; c.setLineDash([4, 6]); c.beginPath(); c.moveTo((inc.x + 0.5) * T, (inc.y + 0.5) * T); c.lineTo((h.x + 0.5) * T, (h.y + 0.5) * T); c.stroke(); c.setLineDash([]);
      tankSprite(c, (x + 0.5) * T, (y + 0.5) * T, 1, '#8a2a2a', inc.x > h.x ? -1 : 1);
    }
    // objetos
    const objs = s.world.objs.filter(vis).sort((a, b) => a.y - b.y);
    for (const o of objs) {
      const x = (o.x + 0.5) * T, y = (o.y + 0.5) * T;
      if (o.k === 'node') { nodeIcon(c, o, x, y); if (o.busy) { c.strokeStyle = '#e9b949'; c.lineWidth = 2; c.beginPath(); c.arc(x, y, 22, 0, 7); c.stroke(); } label(c, x, y + 24, 'Nv ' + o.lvl); }
      else if (o.k === 'mon') { monIcon(c, o, x, y, t); label(c, x, y + 26, 'Nv ' + o.lvl, o.lvl >= 10 ? 'rgba(140,30,30,.9)' : null); }
      else if (o.k === 'ai') { baseIcon(c, x, y, o.color); label(c, x, y + 32, o.name.split(' ').pop() + ' · ' + o.lvl, o.color); }
    }
    baseIcon(c, (h.x + 0.5) * T, (h.y + 0.5) * T, '#2e5e3a', true);
    label(c, (h.x + 0.5) * T, (h.y + 0.5) * T + 38, s.name, 'rgba(46,94,58,.95)');
    // marchas (tropas)
    for (const m of s.marches) {
      const p = G.marchPos(s, m, t), x = (p.x + 0.5) * T, y = (p.y + 0.5) * T;
      if (m.phase === 'gather') { c.strokeStyle = '#e9b949'; c.lineWidth = 3; const f = Math.min(1, (t - m.arrive) / (m.gatherEnd - m.arrive)); c.beginPath(); c.arc(x, y - 30, 9, -Math.PI / 2, -Math.PI / 2 + f * Math.PI * 2); c.stroke(); continue; }
      tankSprite(c, x, y, 0.9, '#2e5e3a', m.tx < h.x === (m.phase === 'out') ? -1 : 1);
      c.fillStyle = '#e9b949'; c.beginPath(); c.arc(x, y - 22, 9, 0, 7); c.fill();
      c.fillStyle = '#20251a'; c.font = 'bold 9px sans-serif'; c.textAlign = 'center'; c.fillText(G.heroById(m.hero).name[0], x, y - 19); c.textAlign = 'left';
    }
  };

  // ---------- retratos dos comandantes ----------
  const portraits = {};
  G.portrait = function (hero) {
    if (portraits[hero.id]) return portraits[hero.id];
    const S = 160, cv = document.createElement('canvas'); cv.width = cv.height = S;
    const c = cv.getContext('2d'), L = hero.look, rc = G.RARITY[hero.rarity].color;
    const g = c.createRadialGradient(S / 2, S * 0.4, 10, S / 2, S / 2, S * 0.75); g.addColorStop(0, shade(rc, 0.35)); g.addColorStop(1, shade(rc, -0.55));
    c.fillStyle = g; c.fillRect(0, 0, S, S);
    // faixas de era
    c.fillStyle = 'rgba(255,255,255,.07)'; for (let i = -S; i < S; i += 22) { c.beginPath(); c.moveTo(i, S); c.lineTo(i + 10, S); c.lineTo(i + S + 10, 0); c.lineTo(i + S, 0); c.fill(); }
    const cx = S / 2, hy = 70, hw = L.round ? 33 : 29, hh = 36;
    // ombros / uniforme
    c.fillStyle = L.uniform; c.beginPath(); c.moveTo(12, S); c.quadraticCurveTo(18, 112, cx, 108); c.quadraticCurveTo(S - 18, 112, S - 12, S); c.fill();
    if (L.suit) {
      c.fillStyle = '#f2f2f0'; c.beginPath(); c.moveTo(cx - 16, 108); c.lineTo(cx, 140); c.lineTo(cx + 16, 108); c.fill();
      c.fillStyle = L.tie || '#7a1f1f'; c.beginPath(); c.moveTo(cx - 4, 114); c.lineTo(cx + 4, 114); c.lineTo(cx + 6, 148); c.lineTo(cx, 156); c.lineTo(cx - 6, 148); c.fill();
      c.fillStyle = shade(L.uniform, -0.3); c.beginPath(); c.moveTo(cx - 16, 108); c.lineTo(cx - 4, 140); c.lineTo(cx - 24, 120); c.fill(); c.beginPath(); c.moveTo(cx + 16, 108); c.lineTo(cx + 4, 140); c.lineTo(cx + 24, 120); c.fill();
    } else {
      c.fillStyle = shade(L.uniform, -0.25); c.beginPath(); c.moveTo(cx - 18, 106); c.lineTo(cx, 124); c.lineTo(cx + 18, 106); c.lineTo(cx + 12, 104); c.lineTo(cx, 116); c.lineTo(cx - 12, 104); c.fill();
      c.fillStyle = '#d8b04a'; c.fillRect(22, 118, 26, 6); c.fillRect(S - 48, 118, 26, 6);
      c.fillStyle = '#d8b04a'; for (let i = 0; i < 4; i++) { c.beginPath(); c.arc(cx, 128 + i * 9, 2, 0, 7); c.fill(); }
    }
    if (L.medals) { const mc = ['#c0392b', '#d8b04a', '#2d3f7a', '#e8e8e8']; for (let r = 0; r < 2; r++) for (let i = 0; i < 4; i++) { c.fillStyle = mc[(i + r) % 4]; c.fillRect(cx + 16 + i * 7, 124 + r * 6, 6, 4); } c.fillStyle = '#d8b04a'; c.beginPath(); c.arc(cx - 26, 130, 4, 0, 7); c.fill(); }
    // pescoço e cabeça
    c.fillStyle = shade(L.skin, -0.12); c.fillRect(cx - 11, hy + 26, 22, 18);
    c.fillStyle = L.skin; c.beginPath(); c.ellipse(cx - hw, hy + 4, 6, 9, 0, 0, 7); c.ellipse(cx + hw, hy + 4, 6, 9, 0, 0, 7); c.fill();
    c.beginPath(); c.ellipse(cx, hy, hw, hh, 0, 0, 7); c.fill();
    c.fillStyle = 'rgba(0,0,0,.08)'; c.beginPath(); c.ellipse(cx + hw * 0.45, hy + 6, hw * 0.5, hh * 0.85, 0, -Math.PI / 2, Math.PI / 2); c.fill();
    // cabelo
    c.fillStyle = L.hair;
    if (L.bald) { c.beginPath(); c.ellipse(cx - hw + 3, hy - 4, 6, 12, 0.2, 0, 7); c.ellipse(cx + hw - 3, hy - 4, 6, 12, -0.2, 0, 7); c.fill(); }
    else if (L.volume) { c.beginPath(); c.ellipse(cx, hy - hh + 10, hw + 4, 18, 0, Math.PI, 0); c.fill(); c.beginPath(); c.ellipse(cx - 8, hy - hh + 8, 20, 12, -0.3, 0, 7); c.fill(); c.beginPath(); c.ellipse(cx - hw + 2, hy - 6, 6, 12, 0, 0, 7); c.ellipse(cx + hw - 2, hy - 6, 6, 12, 0, 0, 7); c.fill(); }
    else { c.beginPath(); c.ellipse(cx, hy - hh + 14, hw + 2, 16, 0, Math.PI, 0); c.fill(); c.beginPath(); c.ellipse(cx - hw + 2, hy - 6, 6, 11, 0, 0, 7); c.ellipse(cx + hw - 2, hy - 6, 6, 11, 0, 0, 7); c.fill(); }
    // olhos e sobrancelhas
    const ey = hy - 2;
    if (L.shades) { c.fillStyle = '#111'; c.beginPath(); c.roundRect(cx - 22, ey - 6, 18, 11, 4); c.roundRect(cx + 4, ey - 6, 18, 11, 4); c.fill(); c.fillRect(cx - 4, ey - 3, 8, 2); }
    else {
      c.fillStyle = '#fff'; c.beginPath(); c.ellipse(cx - 12, ey, 5, 3.2, 0, 0, 7); c.ellipse(cx + 12, ey, 5, 3.2, 0, 0, 7); c.fill();
      c.fillStyle = '#2a2a2a'; c.beginPath(); c.arc(cx - 11, ey, 2.2, 0, 7); c.arc(cx + 13, ey, 2.2, 0, 7); c.fill();
      if (L.glasses) { c.strokeStyle = '#2a2a2a'; c.lineWidth = 1.8; c.beginPath(); c.arc(cx - 12, ey, 8, 0, 7); c.moveTo(cx + 20, ey); c.arc(cx + 12, ey, 8, 0, 7); c.moveTo(cx - 4, ey); c.lineTo(cx + 4, ey); c.stroke(); }
    }
    c.strokeStyle = shade(L.hair, -0.25); c.lineWidth = 3; c.lineCap = 'round';
    c.beginPath(); c.moveTo(cx - 19, ey - 9); c.lineTo(cx - 6, ey - 10); c.moveTo(cx + 6, ey - 10); c.lineTo(cx + 19, ey - 9); c.stroke();
    // nariz e boca
    c.strokeStyle = shade(L.skin, -0.3); c.lineWidth = 2; c.beginPath(); c.moveTo(cx + 1, ey + 2); c.lineTo(cx + 4, ey + 13); c.lineTo(cx - 1, ey + 14); c.stroke();
    c.strokeStyle = shade(L.skin, -0.45); c.beginPath(); c.moveTo(cx - 8, ey + 23); c.quadraticCurveTo(cx, ey + 25, cx + 8, ey + 23); c.stroke();
    // bigode
    c.fillStyle = shade(L.hair, -0.1);
    if (L.must === 'small') { c.fillRect(cx - 6, ey + 16, 12, 4); }
    else if (L.must === 'full') { c.beginPath(); c.moveTo(cx, ey + 15); c.quadraticCurveTo(cx - 14, ey + 14, cx - 18, ey + 22); c.quadraticCurveTo(cx - 8, ey + 20, cx, ey + 20); c.quadraticCurveTo(cx + 8, ey + 20, cx + 18, ey + 22); c.quadraticCurveTo(cx + 14, ey + 14, cx, ey + 15); c.fill(); }
    else if (L.must === 'big') { c.beginPath(); c.moveTo(cx, ey + 13); c.quadraticCurveTo(cx - 18, ey + 11, cx - 20, ey + 24); c.quadraticCurveTo(cx - 8, ey + 22, cx, ey + 21); c.quadraticCurveTo(cx + 8, ey + 22, cx + 20, ey + 24); c.quadraticCurveTo(cx + 18, ey + 11, cx, ey + 13); c.fill(); }
    // charuto / cachimbo / piteira
    if (L.cigar) { c.save(); c.translate(cx + 6, ey + 23); c.rotate(0.15); c.fillStyle = '#6b3e1f'; c.fillRect(0, -3, 26, 6); c.fillStyle = '#ff7a2a'; c.fillRect(24, -3, 3, 6); c.restore(); c.fillStyle = 'rgba(200,200,200,.5)'; c.beginPath(); c.arc(cx + 36, ey + 18, 5, 0, 7); c.arc(cx + 40, ey + 10, 4, 0, 7); c.fill(); }
    if (L.pipe) { c.strokeStyle = '#7a5a2a'; c.lineWidth = 3; c.beginPath(); c.moveTo(cx + 4, ey + 23); c.lineTo(cx + 22, ey + 28); c.stroke(); c.fillStyle = '#e8c86a'; c.fillRect(cx + 20, ey + 16, 10, 16); }
    if (L.holder) { c.strokeStyle = '#1e1e1e'; c.lineWidth = 2; c.beginPath(); c.moveTo(cx + 6, ey + 23); c.lineTo(cx + 32, ey + 6); c.stroke(); c.strokeStyle = '#f2f2f2'; c.lineWidth = 3; c.beginPath(); c.moveTo(cx + 32, ey + 6); c.lineTo(cx + 40, ey + 1); c.stroke(); }
    // chapéus
    const hc = L.hatColor, top = hy - hh;
    if (L.hat === 'peaked') {
      c.fillStyle = hc; c.beginPath(); c.moveTo(cx - hw - 4, top + 18); c.quadraticCurveTo(cx - hw - 12, top - 4, cx, top - 8); c.quadraticCurveTo(cx + hw + 12, top - 4, cx + hw + 4, top + 18); c.closePath(); c.fill();
      c.fillStyle = L.band || shade(hc, -0.3); c.fillRect(cx - hw - 3, top + 10, (hw + 3) * 2, 9);
      c.fillStyle = '#1a1a1a'; c.beginPath(); c.ellipse(cx, top + 20, hw + 2, 6, 0, 0, Math.PI); c.fill();
      c.fillStyle = '#d8b04a'; c.beginPath(); c.arc(cx, top + 8, 5, 0, 7); c.fill(); c.fillStyle = '#c0392b'; c.beginPath(); c.arc(cx, top + 8, 2.5, 0, 7); c.fill();
    } else if (L.hat === 'beret') {
      c.fillStyle = hc; c.beginPath(); c.ellipse(cx - 6, top + 6, hw + 10, 13, -0.15, 0, 7); c.fill();
      c.fillStyle = '#d8b04a'; c.beginPath(); c.arc(cx - 16, top + 8, 4, 0, 7); c.fill(); c.fillStyle = '#c0392b'; c.fillRect(cx - 20, top + 12, 8, 3);
    } else if (L.hat === 'helmet' || L.hat === 'pith') {
      const wide = L.hat === 'pith' ? 10 : 4;
      c.fillStyle = hc; c.beginPath(); c.ellipse(cx, top + 16, hw + 6, 26, 0, Math.PI, 0); c.fill();
      c.fillStyle = shade(hc, -0.2); c.beginPath(); c.ellipse(cx, top + 16, hw + wide + 6, 6, 0, 0, 7); c.fill();
      if (L.hat === 'helmet') { c.fillStyle = '#f2f2f2'; for (let i = 0; i < 3; i++) star(c, cx - 12 + i * 12, top + 2, 4); }
      else { c.fillStyle = '#d8b04a'; c.beginPath(); c.arc(cx, top + 2, 5, 0, 7); c.fill(); c.fillStyle = '#c0392b'; star(c, cx, top + 2, 3); }
    } else if (L.hat === 'kepi') {
      c.fillStyle = hc; c.beginPath(); c.moveTo(cx - hw + 2, top + 18); c.lineTo(cx - hw + 6, top - 10); c.lineTo(cx + hw - 6, top - 10); c.lineTo(cx + hw - 2, top + 18); c.fill();
      c.fillStyle = shade(hc, 0.25); c.fillRect(cx - hw + 5, top - 10, (hw - 5) * 2, 3); c.fillStyle = '#1a1a1a'; c.fillRect(cx - hw + 2, top + 12, (hw - 2) * 2, 6);
      c.beginPath(); c.ellipse(cx, top + 18, hw, 5, 0, 0, Math.PI); c.fill();
    } else if (L.hat === 'garrison') {
      c.fillStyle = hc; c.beginPath(); c.moveTo(cx - hw - 2, top + 16); c.lineTo(cx - hw + 6, top + 2); c.lineTo(cx + hw - 4, top + 4); c.lineTo(cx + hw + 2, top + 16); c.fill();
      c.fillStyle = '#f2f2f2'; for (let i = 0; i < 5; i++) star(c, cx - hw + 10 + i * 5, top + 10, 2);
    } else if (L.hat === 'bowler') {
      c.fillStyle = hc; c.beginPath(); c.ellipse(cx, top + 8, hw - 2, 20, 0, Math.PI, 0); c.fill();
      c.beginPath(); c.ellipse(cx, top + 10, hw + 10, 6, 0, 0, 7); c.fill(); c.fillStyle = '#3a3a3a'; c.fillRect(cx - hw + 2, top + 2, (hw - 2) * 2, 4);
    } else if (L.hat === 'kalpak') {
      c.fillStyle = hc; c.beginPath(); c.roundRect(cx - hw + 2, top - 18, (hw - 2) * 2, 36, 8); c.fill();
      c.fillStyle = shade(hc, 0.2); for (let i = 0; i < 26; i++) { c.beginPath(); c.arc(cx - hw + 6 + (i * 7) % ((hw - 4) * 2), top - 14 + Math.floor(i * 7 / ((hw - 4) * 2)) * 8, 2, 0, 7); c.fill(); }
    }
    G.portraitCache = portraits;
    return (portraits[hero.id] = cv.toDataURL());
  };
  function star(c, x, y, r) { c.beginPath(); for (let i = 0; i < 10; i++) { const a = i / 10 * Math.PI * 2 - Math.PI / 2, rr = i % 2 ? r * 0.45 : r; c.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr); } c.closePath(); c.fill(); }
})();
