// 7x Kingdom — inicialização, câmera, entrada (mouse/toque) e laço principal
(function () {
  const cv = document.getElementById('view'), ctx = cv.getContext('2d');
  let W = 0, H = 0, DPR = 1;
  const cams = { city: { x: 0, y: 330, z: 1 }, world: { x: 0, y: 0, z: 0.9 } };
  G.view = 'city';

  // Jogo só na horizontal: com o celular em pé, o #app inteiro gira 90°
  // e as coordenadas de toque são convertidas para o sistema do jogo.
  G.rot = false; G.appW = innerWidth; G.appH = innerHeight;
  const app = document.getElementById('app');
  function applyRot() {
    const coarse = matchMedia('(pointer: coarse)').matches;
    G.rot = innerHeight > innerWidth && (coarse || innerWidth <= 640);
    document.body.classList.toggle('rot', G.rot);
    app.style.width = G.rot ? innerHeight + 'px' : '';
    app.style.height = G.rot ? innerWidth + 'px' : '';
    G.appW = G.rot ? innerHeight : innerWidth; G.appH = G.rot ? innerWidth : innerHeight;
  }
  G.local = (x, y) => G.rot ? { x: y, y: innerWidth - x } : { x, y };
  G.localRect = r => {
    if (!G.rot) return r;
    const top = innerWidth - r.right, bottom = innerWidth - r.left;
    return { left: r.top, right: r.bottom, top, bottom, width: r.height, height: r.width };
  };
  applyRot();
  function resize() {
    DPR = Math.min(window.devicePixelRatio || 1, 2);
    W = cv.clientWidth; H = cv.clientHeight;
    cv.width = Math.round(W * DPR); cv.height = Math.round(H * DPR);
  }

  G.setView = v => {
    G.view = v;
    document.getElementById('worldhud').hidden = v !== 'world';
    document.getElementById('nav-view-t').textContent = v === 'world' ? 'Base' : 'Mapa';
    document.querySelector('#nav-view .ic').innerHTML = '<svg class="svgi" viewBox="0 0 24 24">' + (v === 'world' ? '<path d="M3 21V9l9-6 9 6v12"/><path d="M9 21v-6h6v6"/>' : '<path d="M3 6l6-3 6 3 6-3v15l-6 3-6-3-6 3z"/><path d="M9 3v15M15 6v15"/>') + '</svg>';
  };
  G.centerWorld = (x, y) => { cams.world.x = (x + 0.5) * G.WT; cams.world.y = (y + 0.5) * G.WT; };
  // mundo → tela (px CSS) e foco suave da câmera
  G.toScreen = (wx, wy) => { const c = cams[G.view]; return { x: (wx - c.x) * c.z + W / 2, y: (wy - c.y) * c.z + H / 2 }; };
  let goal = null;
  G.focus = (wx, wy) => { goal = { x: wx, y: wy, v: G.view }; };

  // ---------- entrada ----------
  const ptrs = new Map();
  let drag = null, pinch = null, moved = 0;
  const cam = () => cams[G.view];
  const clampZ = z => G.view === 'city' ? Math.max(0.45, Math.min(2.2, z)) : Math.max(0.35, Math.min(2, z));
  const toWorld = (sx, sy) => { const c = cam(); return { x: (sx - W / 2) / c.z + c.x, y: (sy - H / 2) / c.z + c.y }; };
  function clampCam() {
    const c = cam();
    if (G.view === 'city') { c.x = Math.max(-900, Math.min(900, c.x)); c.y = Math.max(-100, Math.min(900, c.y)); }
    else { const M = G.MAP * G.WT; c.x = Math.max(0, Math.min(M, c.x)); c.y = Math.max(0, Math.min(M, c.y)); }
  }
  const pt = e => G.local(e.clientX, e.clientY);
  cv.addEventListener('pointerdown', ev => {
    const e = pt(ev); e.pointerId = ev.pointerId;
    cv.setPointerCapture(ev.pointerId);
    goal = null;
    ptrs.set(e.pointerId, { x: e.x, y: e.y });
    if (ptrs.size === 1) { drag = { x: e.x, y: e.y, cx: cam().x, cy: cam().y }; moved = 0; }
    if (ptrs.size === 2) { const [a, b] = [...ptrs.values()]; pinch = { d: Math.hypot(a.x - b.x, a.y - b.y), z: cam().z }; drag = null; moved = 99; }
  });
  cv.addEventListener('pointermove', ev => {
    if (!ptrs.has(ev.pointerId)) return;
    const e = pt(ev); e.pointerId = ev.pointerId;
    ptrs.set(e.pointerId, { x: e.x, y: e.y });
    if (pinch && ptrs.size === 2) { const [a, b] = [...ptrs.values()]; cam().z = clampZ(pinch.z * Math.hypot(a.x - b.x, a.y - b.y) / pinch.d); return; }
    if (drag) {
      const dx = e.x - drag.x, dy = e.y - drag.y; moved = Math.max(moved, Math.hypot(dx, dy));
      cam().x = drag.cx - dx / cam().z; cam().y = drag.cy - dy / cam().z; clampCam();
    }
  });
  const up = ev => {
    if (!ptrs.has(ev.pointerId)) return;
    const e = pt(ev); e.pointerId = ev.pointerId; e.type = ev.type;
    ptrs.delete(e.pointerId);
    if (ptrs.size < 2) pinch = null;
    if (drag && moved < 8 && e.type === 'pointerup') tap(e.x, e.y);
    if (!ptrs.size) drag = null;
  };
  cv.addEventListener('pointerup', up); cv.addEventListener('pointercancel', up);
  cv.addEventListener('wheel', ev => {
    ev.preventDefault();
    const e = pt(ev); e.deltaY = ev.deltaY;
    const before = toWorld(e.x, e.y);
    cam().z = clampZ(cam().z * (e.deltaY < 0 ? 1.12 : 0.89));
    const after = toWorld(e.x, e.y);
    cam().x += before.x - after.x; cam().y += before.y - after.y; clampCam();
  }, { passive: false });

  function tap(sx, sy) {
    const p = toWorld(sx, sy), s = G.S;
    if (G.view === 'city') {
      const hits = G.cityHits.filter(h => p.x >= h.x && p.x <= h.x + h.w && p.y >= h.y && p.y <= h.y + h.h).sort((a, b) => b.d - a.d);
      if (!hits.length) return;
      const h = hits[0];
      if (h.bubble) { const v = G.collect(s, h.slot); if (v) { G.ui.toast('+' + G.fmt(v) + ' ' + G.RES_NAME[G.BUILDINGS[G.SLOTS.find(x => x.id === h.slot).type].prod], 'good'); G.sfx('coin'); } G.ui.hud(); return; }
      const sl = G.SLOTS.find(x => x.id === h.slot);
      if (!G.lvl(s, h.slot) && G.castle(s) < sl.unlock) { G.ui.toast('Libera com Quartel-General nível ' + sl.unlock); return; }
      G.sfx('open'); G.ui.slotPanel(h.slot);
    } else {
      const o = G.worldHit(s, p.x, p.y);
      if (o) { G.sfx('open'); G.ui.objPanel(o); }
      else { const tx = Math.floor(p.x / G.WT), ty = Math.floor(p.y / G.WT); if (tx >= 0 && ty >= 0 && tx < G.MAP && ty < G.MAP) G.ui.toast('X ' + tx + ' · Y ' + ty + ' · terreno vazio'); }
    }
  }
  window.addEventListener('keydown', e => {
    if (e.target.tagName === 'INPUT') return;
    const c = cam(), st = 60 / c.z;
    if (e.key === 'ArrowLeft') c.x -= st; else if (e.key === 'ArrowRight') c.x += st;
    else if (e.key === 'ArrowUp') c.y -= st; else if (e.key === 'ArrowDown') c.y += st;
    else if (e.key === '+' || e.key === '=') c.z = clampZ(c.z * 1.15); else if (e.key === '-') c.z = clampZ(c.z / 1.15);
    else if (e.key.toLowerCase() === 'm') G.setView(G.view === 'city' ? 'world' : 'city');
    else return;
    clampCam();
  });

  // ---------- laço ----------
  let lastHud = 0, lastSave = 0;
  function frame() {
    const t = Date.now(), s = G.S;
    if (t - (frame.lt || 0) > 200) { G.tick(s); frame.lt = t; }
    // desenho
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.fillStyle = G.view === 'city' ? '#5d7a3a' : '#2c3a4a'; ctx.fillRect(0, 0, cv.width, cv.height);
    const c = cam();
    ctx.setTransform(DPR * c.z, 0, 0, DPR * c.z, DPR * (W / 2 - c.x * c.z), DPR * (H / 2 - c.y * c.z));
    if (G.view === 'city') G.drawCity(ctx, s, t);
    else {
      const v = { x0: c.x - W / 2 / c.z, y0: c.y - H / 2 / c.z, x1: c.x + W / 2 / c.z, y1: c.y + H / 2 / c.z };
      G.drawWorld(ctx, s, t, v);
      document.getElementById('coords').textContent = 'X ' + Math.floor(c.x / G.WT) + ' · Y ' + Math.floor(c.y / G.WT);
    }
    if (goal && goal.v === G.view) {
      c.x += (goal.x - c.x) * 0.12; c.y += (goal.y - c.y) * 0.12;
      if (Math.hypot(goal.x - c.x, goal.y - c.y) < 2) goal = null;
    }
    G.guideFrame && G.guideFrame();
    // eventos → avisos
    if (G.events.length) {
      const evs = G.events.splice(0);
      evs.slice(-3).forEach(e => G.ui.toast(e.msg, e.kind));
      const last = evs[evs.length - 1];
      G.sfx(/^Vitória|saqueou|repeliu/.test(last.msg) ? 'win' : /^Derrota|falhou|venceu e saqueou/.test(last.msg) ? 'lose' : last.kind === 'bad' ? 'alarm' : 'done');
      if (G.ui.cur && !document.querySelector('#mbody input')) G.ui.refresh();
    }
    if (t - lastHud > 250) { G.ui.hud(); lastHud = t; checkStory(s); }
    if (t - lastSave > 5000) { G.save(s); lastSave = t; }
    requestAnimationFrame(frame);
  }
  function checkStory(s) {
    s.storySeen = s.storySeen || 0;
    if (!document.getElementById('modal').hidden) return;
    for (let i = s.storySeen; i < G.STORY.length; i++) {
      if (G.STORY[i].cond(s)) { s.storySeen = i + 1; G.ui.chapter(i); return; }
      break;
    }
  }
  function setAvatar() { const s = G.S; document.getElementById('avatar').src = G.portrait(G.heroById(s.heroes[0].id)); }
  // zoom inicial que mostra a base inteira em qualquer tela (em pé ou deitada)
  G.fitCity = () => { cams.city.z = Math.max(0.45, Math.min(1, W / 1300, H / 700)); cams.city.x = 0; cams.city.y = 330; };
  // tela cheia + travar na horizontal (funciona no Android e no app instalado)
  G.fullscreen = async () => {
    try {
      if (!document.fullscreenElement) await document.documentElement.requestFullscreen();
      if (screen.orientation && screen.orientation.lock) await screen.orientation.lock('landscape');
    } catch (e) { G.ui.toast('Seu navegador não permitiu tela cheia. Gire o celular manualmente.'); }
  };
  let lastOri = G.appW > G.appH, lastRot = G.rot;
  addEventListener('resize', () => {
    applyRot(); resize();
    const o = G.appW > G.appH;
    if (o !== lastOri || G.rot !== lastRot) { lastOri = o; lastRot = G.rot; G.fitCity(); }
  });
  G.onReset = () => { G.resetChunks(); G.centerWorld(G.S.world.home.x, G.S.world.home.y); G.fitCity(); G.setView('city'); setAvatar(); };

  function start(data) {
    G.S = G.load(data);
    G.tick(G.S);
    G.events.length = 0;
    resize();
    G.fitCity();
    G.centerWorld(G.S.world.home.x, G.S.world.home.y);
    G.setView('city');
    setAvatar();
    document.getElementById('loading').remove();
    window.claude?.hot?.snapshot?.(() => G.S);
    addEventListener('visibilitychange', () => G.save(G.S));
    addEventListener('pagehide', () => G.save(G.S));
    requestAnimationFrame(frame);
  }
  window.claude?.hot?.ready ? window.claude.hot.ready(start) : start(window.claude?.hot?.data ?? null);
})();
