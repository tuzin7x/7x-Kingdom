// 7x Kingdom — tutorial guiado: uma seta mostra onde tocar nas primeiras missões
(function () {
  // índice da missão → o que apontar
  const GUIDES = {
    0: { slot: 'farm1', btn: 'collect' },
    1: { slot: 'command', btn: 'build' },
    2: { slot: 'command', btn: 'recruitp' },
    3: { slot: 'barracks', btn: 'train' },
    4: { slot: 'hq', btn: 'build' },
    5: { world: 'mon' },
    6: { world: 'node' },
    7: { slot: 'oil1', btn: 'build' },
    8: { slot: 'defense', btn: 'build' },
    9: { slot: 'hq', btn: 'build' },
    10: { slot: 'lab', btn: 'build' },
    11: { slot: 'lab', btn: 'research' },
    12: { nav: 'alliance' },
  };
  const TEXT = { collect: 'Colete aqui', build: 'Construa / melhore', recruitp: 'Recrute', train: 'Treine tropas', research: 'Pesquisas' };

  function nearest(s, kind) {
    const h = s.world.home;
    const list = s.world.objs.filter(o => kind === 'mon' ? o.k === 'mon' && o.lvl <= 2 : o.k === 'node' && !o.busy && (o.res === 'food' || o.res === 'steel'));
    return list.sort((a, b) => Math.hypot(a.x - h.x, a.y - h.y) - Math.hypot(b.x - h.x, b.y - h.y))[0];
  }

  G.guideTarget = function () {
    const s = G.S, ui = G.ui, name = ui.curName;
    if (!s.settings.tutorial) return null;
    const q = G.QUESTS[s.quest], g = GUIDES[s.quest];
    if (!q) return null;
    if (q.check(s)) {
      if (name === 'questsPanel') return { dom: '#mbody [data-act=claim]', text: 'Receba a recompensa' };
      return name ? { dom: '.sheet .x', text: 'Missão cumprida! Feche' } : { dom: '#quest', text: 'Missão cumprida! Toque aqui' };
    }
    if (!g) return null;
    // painel sem relação com o passo: só sugere fechar depois de alguns segundos
    const shut = Date.now() - (ui.openedAt || 0) > 6000 ? { dom: '.sheet .x', text: 'Feche para continuar' } : null;
    if (g.nav) {
      if (name === 'alliancePanel') return { dom: '#mbody [data-act=joinally]', text: 'Entre em uma aliança' };
      return name ? shut : { dom: '#nav [data-act=' + g.nav + ']', text: 'Abra a aliança' };
    }
    if (g.slot) {
      const busy = s.builders.some(b => b && b.slot === g.slot);
      if (name === 'slotPanel' && ui.cur.arg === g.slot) return busy ? { dom: '#mbody [data-act=speed]', text: 'Acelere a obra' } : { dom: '#mbody [data-act=' + g.btn + ']', text: TEXT[g.btn] };
      if (name === 'trainPanel') return { dom: '#mbody [data-act=dotrain]', text: 'Treinar' };
      if (name === 'recruitPanel') return { dom: '#mbody [data-act=recruit]:not([disabled])', text: 'Recrutar' };
      if (name === 'researchPanel') return { dom: '#mbody [data-act=doresearch]:not([disabled])', text: 'Pesquisar' };
      if (name === 'speedPanel') return { dom: '#mbody [data-act=freefin], #mbody [data-act=usesp]', text: 'Use uma aceleração' };
      if (name) return shut;
      if (busy) return { dom: '#queues [data-act=speed]', text: 'Acelere a obra' };
      if (g.btn === 'train' && s.training.inf) return { dom: '#queues [data-act=speed]', text: 'Acelere o treino' };
      if (G.view !== 'city') return { dom: '#nav-view', text: 'Volte para a base' };
      const sl = G.SLOTS.find(x => x.id === g.slot), [x, y] = G.isoP(sl.gx, sl.gy, sl.type === 'hq' ? 100 : 60);
      return { wx: x, wy: y, view: 'city', key: 'slot' + g.slot, text: TEXT[g.btn] };
    }
    if (g.world) {
      if (s.marches.some(m => m.type === (g.world === 'mon' ? 'attack' : 'gather'))) return null;
      if (name === 'objPanel') return { dom: '#mbody [data-act=marchp]', text: g.world === 'mon' ? 'Atacar' : 'Coletar' };
      if (name === 'marchPanel') return { dom: '#mbody [data-act=msend]', text: 'Enviar marcha' };
      if (name) return shut;
      if (G.view !== 'world') return { dom: '#nav-view', text: 'Abra o mapa' };
      const o = nearest(s, g.world); if (!o) return null;
      return { wx: (o.x + 0.5) * G.WT, wy: (o.y + 0.5) * G.WT - 24, view: 'world', key: 'obj' + o.id, text: g.world === 'mon' ? 'Ataque a milícia' : 'Colete aqui' };
    }
    return null;
  };

  const el = document.createElement('div');
  el.id = 'guide'; el.hidden = true;
  el.innerHTML = '<span class="gl"></span><span class="ga"></span>';
  document.getElementById('app').appendChild(el);
  let lastKey = '';
  G.guideFrame = function () {
    let t = null;
    try { t = G.guideTarget(); } catch (e) { t = null; }
    let x, y, ok = false;
    if (t && t.dom) {
      const e = [...document.querySelectorAll(t.dom)].find(n => n.offsetParent);
      if (e) { const r = G.localRect(e.getBoundingClientRect()); x = r.left + r.width / 2; y = r.top; ok = r.width > 0; el.classList.toggle('up', r.top < 90); if (r.top < 90) y = r.bottom; }
    } else if (t && t.view === G.view) {
      const p = G.toScreen(t.wx, t.wy); x = p.x; y = p.y; ok = true; el.classList.remove('up');
      if (t.key !== lastKey) { lastKey = t.key; G.focus(t.wx, t.wy + 60); }
    }
    if (!ok) { el.hidden = true; return; }
    el.hidden = false;
    el.style.left = Math.max(70, Math.min(G.appW - 70, x)) + 'px';
    el.style.top = Math.max(40, Math.min(G.appH - 20, y)) + 'px';
    const lbl = el.firstChild; if (lbl.textContent !== t.text) lbl.textContent = t.text || 'Toque aqui';
  };
})();
