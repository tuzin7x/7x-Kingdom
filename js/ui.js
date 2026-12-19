// 7x Kingdom — interface: barra de recursos, filas, painéis e ações
(function () {
  const $ = id => document.getElementById(id);
  const esc = v => String(v).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const S = () => G.S;
  const now = () => Date.now();
  const ui = G.ui = { cur: null };

  const ICONS = {
    map: '<path d="M3 6l6-3 6 3 6-3v15l-6 3-6-3-6 3z"/><path d="M9 3v15M15 6v15"/>',
    base: '<path d="M3 21V9l9-6 9 6v12"/><path d="M9 21v-6h6v6"/>',
    star: '<path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9z"/>',
    army: '<path d="M4 20l9-9M13 11l3-3 4 0 0 4-3 3M4 4l7 7M20 20l-5-5M7 17l-2 2"/>',
    gear: '<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M4.9 19.1L7 17M17 7l2.1-2.1"/>',
    flag: '<path d="M5 21V4M5 4h12l-3 4 3 4H5"/>',
    box: '<path d="M3 7l9-4 9 4v10l-9 4-9-4z"/><path d="M3 7l9 4 9-4M12 11v10"/>',
    mail: '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 7l9 6 9-6"/>',
  };
  const svg = k => '<svg class="svgi" viewBox="0 0 24 24">' + ICONS[k] + '</svg>';
  document.querySelectorAll('.ic[data-i]').forEach(e => e.innerHTML = svg(e.dataset.i));

  const ico = r => '<img src="' + G.resIconURL(r) + '" alt="' + G.RES_NAME[r] + '">';
  function costHTML(cost) {
    const s = S();
    return '<div class="costs">' + Object.entries(cost).filter(([, v]) => v > 0).map(([r, v]) => {
      const have = r === 'gems' ? s.gems : s.res[r];
      return '<span class="' + (have >= v ? '' : 'no') + '">' + ico(r) + G.fmt(v) + '</span>';
    }).join('') + '</div>';
  }
  const rewardHTML = rew => {
    const parts = [];
    for (const r in rew) {
      if (r === 'items') for (const it in rew.items) parts.push('<span>' + rew.items[it] + '× ' + G.ITEMS[it].name + '</span>');
      else parts.push('<span>' + ico(r) + G.fmt(rew[r]) + '</span>');
    }
    return '<div class="costs">' + parts.join('') + '</div>';
  };
  const eraTag = e => '<span class="story era-tag" style="background:' + G.ERA_COLOR[e] + '">' + G.ERAS[e] + '</span>';

  // ---------- modal ----------
  function open(title, html, fn, arg) {
    $('mtitle').textContent = title; $('mbody').innerHTML = html; $('modal').hidden = false;
    ui.cur = fn ? { fn, arg } : null;
    ui.curName = fn ? fn.name : 'static';
    ui.openedAt = Date.now();
  }
  function close() { $('modal').hidden = true; ui.cur = null; ui.curName = null; }
  ui.refresh = () => { if (ui.cur) { const sc = $('mbody').scrollTop; ui.cur.fn(ui.cur.arg); $('mbody').scrollTop = sc; } };
  ui.close = close;
  ui.toast = function (msg, kind) {
    const d = document.createElement('div'); d.className = 'toast ' + (kind || ''); d.textContent = msg;
    $('toasts').appendChild(d);
    while ($('toasts').children.length > 4) $('toasts').firstChild.remove();
    setTimeout(() => d.remove(), 3800);
  };
  const err = e => { if (e) ui.toast(e, 'bad'); return !e; };

  // ---------- filas ----------
  function qget(kind, i) {
    const s = S();
    if (kind === 'build') return s.builders[i];
    if (kind === 'train') return s.training[i];
    if (kind === 'research') return s.researchQ;
    if (kind === 'heal') return s.healQ;
  }
  function marchSpan(m) {
    if (m.phase === 'out') return [m.start, m.arrive, m.type === 'gather' ? 'Indo coletar' : 'Indo atacar'];
    if (m.phase === 'gather') return [m.arrive, m.gatherEnd, 'Coletando'];
    return [m.backStart, m.backEnd, 'Retornando'];
  }
  let lastKey = '';
  ui.hud = function () {
    const s = S(), t = now();
    // recursos
    $('res').innerHTML = G.RES.map(r => '<span class="chip" title="' + G.RES_NAME[r] + '">' + ico(r) + G.fmt(s.res[r]) + '</span>').join('') +
      '<span class="chip gem" title="Medalhas de Honra">' + ico('gems') + G.fmt(s.gems) + '</span>';
    $('power').textContent = G.fmt(G.power(s));
    $('pname').textContent = s.name;
    // filas: reconstrói só quando a estrutura muda
    const parts = [];
    const qrow = (kind, i, q, title) => {
      if (!q) return '<div class="q idle"><div class="row"><span class="t">' + title + ' livre</span></div></div>';
      const help = s.alliance && !q.ask && q.helps < G.maxHelps(s) && kind !== 'heal' ? '<button class="mini alt" data-act="help" data-a="' + kind + '" data-b="' + i + '">Ajuda</button>' : '';
      return '<div class="q"><div class="row"><span class="t">' + esc(q.label) + '<small data-end="' + q.end + '"></small></span>' + help +
        '<button class="mini" data-act="speed" data-a="' + kind + '" data-b="' + i + '">Acelerar</button></div><div class="bar"><i data-s="' + q.start + '" data-e="' + q.end + '"></i></div></div>';
    };
    s.builders.forEach((q, i) => parts.push(qrow('build', i, q, 'Construtor ' + (i + 1))));
    for (const ty of G.TROOP_TYPES) if (s.training[ty]) parts.push(qrow('train', ty, s.training[ty]));
    if (s.researchQ) parts.push(qrow('research', 0, s.researchQ));
    if (s.healQ) parts.push(qrow('heal', 0, s.healQ));
    for (const m of s.marches) {
      const [a, b, txt] = marchSpan(m);
      parts.push('<div class="q march"><div class="row"><span class="t">' + esc(G.heroById(m.hero).name) + '<small>' + txt + ' · <span data-end="' + b + '"></span></small></span>' +
        (m.phase !== 'back' ? '<button class="mini ghost" data-act="recall" data-a="' + m.id + '">Recuar</button>' : '') +
        '<button class="mini ghost" data-act="center" data-a="' + m.id + '">Ver</button></div><div class="bar"><i data-s="' + a + '" data-e="' + b + '"></i></div></div>');
    }
    for (const inc of s.incoming) parts.push('<div class="q danger"><div class="row"><span class="t">Ataque de ' + esc(inc.name) + '<small data-end="' + inc.arrive + '"></small></span></div><div class="bar"><i data-s="' + inc.start + '" data-e="' + inc.arrive + '"></i></div></div>');
    const key = parts.join('');
    if (key !== lastKey) { $('queues').innerHTML = key; lastKey = key; }
    document.querySelectorAll('[data-end]').forEach(e => e.textContent = G.fmtTime(+e.dataset.end - t));
    document.querySelectorAll('[data-e]').forEach(e => { const a = +e.dataset.s, b = +e.dataset.e; e.style.width = Math.max(0, Math.min(100, (t - a) / Math.max(1, b - a) * 100)) + '%'; });
    // missão
    const q = G.QUESTS[s.quest], qb = $('quest');
    if (q) {
      const done = q.check(s);
      const html = '<b>' + (done ? 'Recompensa pronta!' : 'Missão ' + (s.quest + 1)) + '</b>' + esc(q.text);
      if (qb.innerHTML !== html) qb.innerHTML = html;
      qb.classList.toggle('done', done);
    } else qb.innerHTML = '<b>Campanha concluída</b>Novas missões em breve';
    // alertas
    const al = s.incoming.map(i => '<div class="alert">Ataque inimigo chegando em ' + G.fmtTime(i.arrive - t) + '</div>').join('') + (G.shielded(s) ? '<div class="alert" style="background:#2d6a8a;animation:none">Cessar-Fogo ativo · ' + G.fmtTime(s.shieldUntil - t) + '</div>' : '');
    if ($('alerts').innerHTML !== al) $('alerts').innerHTML = al;
    $('dot-rep').hidden = !s.unread;
    $('dot-ally').hidden = !(s.alliance && s.giftReady);
  };

  // ---------- edifícios ----------
  function slotPanel(id) {
    const s = S(), sl = G.SLOTS.find(x => x.id === id), bd = G.BUILDINGS[sl.type], L = G.lvl(s, id), bq = s.builders.find(q => q && q.slot === id);
    let h = '<p class="muted">' + bd.desc + '</p>';
    if (L) {
      h += '<div class="stats"><div class="stat"><small>Nível</small><b>' + L + '</b></div>';
      if (bd.prod) {
        const rate = G.slotRate(s, id), b = s.b[id];
        h += '<div class="stat"><small>Produção</small><b>' + G.fmt(rate) + '/min</b></div><div class="stat"><small>Armazenado</small><b>' + G.fmt(b.acc) + ' / ' + G.fmt(rate * 30) + '</b></div>';
      }
      if (sl.type === 'hq') h += '<div class="stat"><small>Marchas</small><b>' + G.maxMarches(s) + '</b></div><div class="stat"><small>Poder total</small><b>' + G.fmt(G.power(s)) + '</b></div>';
      if (sl.type === 'defense') h += '<div class="stat"><small>Defesa da guarnição</small><b>+' + L * 3 + '%</b></div>';
      if (bd.trains) h += '<div class="stat"><small>Por lote</small><b>' + G.trainCap(L) + '</b></div><div class="stat"><small>Níveis liberados</small><b>T' + (L >= 10 ? 3 : L >= 5 ? 2 : 1) + '</b></div>';
      if (sl.type === 'hospital') h += '<div class="stat"><small>Capacidade</small><b>' + G.fmt(G.hospitalCapS(s)) + '</b></div><div class="stat"><small>Feridos</small><b>' + G.fmt(G.sumTroops(s.wounded)) + '</b></div>';
      if (sl.type === 'depot') h += '<div class="stat"><small>Protegido por recurso</small><b>' + G.fmt(G.protectCap(L)) + '</b></div>';
      if (sl.type === 'command') h += '<div class="stat"><small>Nível máx. dos comandantes</small><b>' + G.heroMaxLvl(s) + '</b></div>';
      if (sl.type === 'embassy') h += '<div class="stat"><small>Ajudas por tarefa</small><b>' + G.maxHelps(s) + '</b></div>';
      if (sl.type === 'lab') h += '<div class="stat"><small>Nível máx. de pesquisa</small><b>' + Math.min(L, G.RESEARCH_MAX) + '</b></div>';
      h += '</div><div class="btns">';
      if (bd.prod) h += '<button class="btn" data-act="collect" data-a="' + id + '">Coletar</button>';
      if (bd.trains) h += '<button class="btn" data-act="train" data-a="' + bd.trains + '">Treinar ' + G.TROOP_NAME[bd.trains] + '</button>';
      if (sl.type === 'hospital') h += '<button class="btn" data-act="healp">Curar tropas</button>';
      if (sl.type === 'lab') h += '<button class="btn" data-act="research">Pesquisas</button>';
      if (sl.type === 'command') h += '<button class="btn" data-act="recruitp">Recrutar comandantes</button>';
      if (sl.type === 'embassy') h += '<button class="btn" data-act="alliance">Aliança</button>';
      if (sl.type === 'hq') h += '<button class="btn" data-act="story">História</button>';
      h += '</div>';
    }
    if (bq) {
      h += '<h3>Em obras · nível ' + bq.to + '</h3><div class="bar"><i data-s="' + bq.start + '" data-e="' + bq.end + '"></i></div><p class="muted">Faltam <span data-end="' + bq.end + '"></span></p>' +
        '<div class="btns"><button class="btn" data-act="speed" data-a="build" data-b="' + s.builders.indexOf(bq) + '">Acelerar</button></div>';
    } else if (L < bd.max) {
      const next = L + 1, cost = G.buildCost(sl.type, next), req = G.buildReq(s, id), time = G.buildTime(sl.type, next) / (1 + G.rbonus(s, 'build'));
      h += '<h3>' + (L ? 'Melhorar para o nível ' + next : 'Construir') + '</h3>' + costHTML(cost) +
        '<ul class="req">' + req.map(r => '<li class="' + (r.ok ? '' : 'no') + '">' + r.text + '</li>').join('') + '</ul>' +
        '<p class="muted">Tempo: ' + G.fmtTime(time * 1000) + ' · Construtores livres: ' + s.builders.filter(q => !q).length + '</p>' +
        '<div class="btns"><button class="btn" data-act="build" data-a="' + id + '"' + (req.every(r => r.ok) && G.canAfford(s, cost) && s.builders.some(q => !q) ? '' : ' disabled') + '>' + (L ? 'Melhorar' : 'Construir') + '</button></div>';
    }
    open(bd.name + (L ? ' · Nv ' + L : ''), h, slotPanel, id);
  }
  ui.slotPanel = slotPanel;

  // ---------- treino ----------
  let trainTier = {};
  function trainPanel(type) {
    const s = S(), bid = G.TRAIN_BUILDING[type], L = G.lvl(s, bid), q = s.training[type];
    if (!L) return open(G.TROOP_NAME[type], '<p>Construa ' + G.BUILDINGS[bid].name + ' para treinar ' + G.TROOP_NAME[type].toLowerCase() + '.</p>', trainPanel, type);
    let tier = trainTier[type] || 1; if (!G.tierUnlocked(s, type, tier)) tier = 1;
    const key = type + tier, d = G.troopDef(key), cap = G.trainCap(L);
    let maxAff = cap; for (const r in d.cost) maxAff = Math.min(maxAff, Math.floor(s.res[r] / d.cost[r]));
    let h = '<div class="tabs">' + [1, 2, 3].map(t => '<button class="' + (t === tier ? 'on' : '') + '" data-act="tier" data-a="' + type + '" data-b="' + t + '"' + (G.tierUnlocked(s, type, t) ? '' : ' disabled') + '>T' + t + ' · ' + G.ERAS[G.TIER_ERA[t - 1]] + '</button>').join('') + '</div>';
    h += '<h3>' + d.name + ' <span class="lvl">T' + tier + '</span></h3><p class="muted">Vantagem contra ' + G.TROOP_NAME[G.COUNTER[type]].toLowerCase() + ' · Em casa: ' + G.fmt(s.troops[key] || 0) + '</p>';
    h += '<div class="stats"><div class="stat"><small>Ataque</small><b>' + d.atk + '</b></div><div class="stat"><small>Defesa</small><b>' + d.def + '</b></div><div class="stat"><small>Vida</small><b>' + d.hp + '</b></div><div class="stat"><small>Carga</small><b>' + d.load + '</b></div><div class="stat"><small>Velocidade</small><b>' + d.speed + '</b></div></div>';
    if (q) {
      h += '<h3>Treinando: ' + esc(q.label) + '</h3><div class="bar"><i data-s="' + q.start + '" data-e="' + q.end + '"></i></div><p class="muted">Faltam <span data-end="' + q.end + '"></span></p><div class="btns"><button class="btn" data-act="speed" data-a="train" data-b="' + type + '">Acelerar</button></div>';
    } else {
      const n0 = Math.max(1, Math.min(maxAff, cap));
      h += '<div class="rng"><input type="range" id="tn" min="1" max="' + cap + '" value="' + n0 + '" aria-label="Quantidade"><span class="v" id="tnv">' + n0 + '</span></div>' +
        '<div id="tcost">' + costHTML(G.trainCost(key, n0)) + '<p class="muted">Tempo: ' + G.fmtTime(G.trainTime(s, key, n0) * 1000) + '</p></div>' +
        '<div class="btns"><button class="btn" data-act="dotrain" data-a="' + key + '">Treinar</button><button class="btn ghost" data-act="tmax" data-a="' + maxAff + '">Máximo que posso pagar (' + maxAff + ')</button></div>';
    }
    open(G.BUILDINGS[bid].name + ' · Nv ' + L, h, trainPanel, type);
    const tn = $('tn');
    if (tn) tn.oninput = () => { const n = +tn.value; $('tnv').textContent = n; $('tcost').innerHTML = costHTML(G.trainCost(key, n)) + '<p class="muted">Tempo: ' + G.fmtTime(G.trainTime(s, key, n) * 1000) + '</p>'; };
  }

  function armyPanel() {
    const s = S();
    const row = (k, n) => '<div class="card"><div class="grow"><b>' + G.troopName(k) + '</b><small>' + G.TROOP_NAME[k.slice(0, 3)] + ' · ' + G.ERAS[G.TIER_ERA[+k[3] - 1]] + '</small></div><b>' + G.fmt(n) + '</b></div>';
    let h = '<p class="muted">Blindados vencem infantaria · Infantaria vence artilharia · Artilharia vence blindados (+30% de dano).</p><h3>Na base</h3><div class="list">';
    const home = G.TROOP_KEYS.filter(k => s.troops[k] > 0);
    h += home.length ? home.map(k => row(k, s.troops[k])).join('') : '<p class="muted">Nenhuma tropa na base.</p>';
    h += '</div>';
    const away = {}; for (const m of s.marches) for (const k in m.troops) away[k] = (away[k] || 0) + m.troops[k];
    if (Object.keys(away).length) h += '<h3>Em marcha</h3><div class="list">' + Object.entries(away).filter(([, n]) => n > 0).map(([k, n]) => row(k, n)).join('') + '</div>';
    if (G.sumTroops(s.wounded)) h += '<h3>Feridos no hospital</h3><div class="list">' + Object.entries(s.wounded).filter(([, n]) => n > 0).map(([k, n]) => row(k, n)).join('') + '</div><div class="btns"><button class="btn" data-act="healp">Curar</button></div>';
    h += '<h3>Treinar</h3><div class="btns">' + G.TROOP_TYPES.map(t => '<button class="btn ghost" data-act="train" data-a="' + t + '">' + G.TROOP_NAME[t] + '</button>').join('') + '</div>';
    open('Exército', h, armyPanel);
  }

  function healPanel() {
    const s = S(), n = G.sumTroops(s.wounded);
    let h = '<div class="stats"><div class="stat"><small>Capacidade</small><b>' + G.fmt(G.hospitalCapS(s)) + '</b></div><div class="stat"><small>Feridos</small><b>' + G.fmt(n) + '</b></div></div>';
    if (s.healQ) h += '<h3>' + esc(s.healQ.label) + '</h3><div class="bar"><i data-s="' + s.healQ.start + '" data-e="' + s.healQ.end + '"></i></div><div class="btns"><button class="btn" data-act="speed" data-a="heal" data-b="0">Acelerar</button></div>';
    else if (n) h += '<h3>Curar todos</h3>' + costHTML(G.healCost(s.wounded)) + '<div class="btns"><button class="btn" data-act="heal">Curar</button></div>';
    else h += '<p class="muted">Nenhuma tropa ferida. Feridos em batalha vêm para cá; se o hospital lotar, o excedente morre.</p>';
    open('Hospital de Campanha', h, healPanel);
  }

  // ---------- pesquisa ----------
  function researchPanel() {
    const s = S(), lab = G.lvl(s, 'lab');
    let h = lab ? '' : '<p>Construa o Centro de Pesquisa (QG nível 3) para pesquisar.</p>';
    if (s.researchQ) h += '<h3>Pesquisando: ' + esc(s.researchQ.label) + '</h3><div class="bar"><i data-s="' + s.researchQ.start + '" data-e="' + s.researchQ.end + '"></i></div><div class="btns"><button class="btn" data-act="speed" data-a="research" data-b="0">Acelerar</button></div>';
    h += '<div class="list" style="margin-top:12px">' + G.RESEARCH.map(r => {
      const lv = G.rlv(s, r.id), next = lv + 1, max = lv >= G.RESEARCH_MAX;
      const cost = G.researchCost(r, next), ok = !max && lab >= next && !s.researchQ && G.canAfford(s, cost);
      return '<div class="card"><div class="grow"><b>' + r.name + ' <span class="lvl">' + lv + '/' + G.RESEARCH_MAX + '</span></b><small>' + r.desc + ' por nível' + (max ? '' : ' · ' + G.fmtTime(G.researchTime(r, next) * 1000) + (lab < next ? ' · requer Centro Nv ' + next : '')) + '</small>' + (max ? '' : costHTML(cost)) + '</div>' +
        (max ? '<b>Máx.</b>' : '<button class="btn" data-act="doresearch" data-a="' + r.id + '"' + (ok ? '' : ' disabled') + '>Pesquisar</button>') + '</div>';
    }).join('') + '</div>';
    open('Centro de Pesquisa', h, researchPanel);
  }

  // ---------- comandantes ----------
  const rcol = h => G.RARITY[h.rarity].color;
  function heroesPanel() {
    const s = S();
    const list = G.HEROES.slice().sort((a, b) => (!!G.heroData(s, b.id) - !!G.heroData(s, a.id)) || b.rarity - a.rarity);
    let h = '<div class="btns" style="margin:0 0 12px"><button class="btn" data-act="recruitp">Recrutar comandantes</button></div><div class="heroes">' + list.map(hr => {
      const hd = G.heroData(s, hr.id);
      return '<button class="hero ' + (hd ? '' : 'locked') + (hd && G.heroBusy(s, hr.id) ? ' busy' : '') + '" style="--rc:' + rcol(hr) + '" data-act="hero" data-a="' + hr.id + '"><img src="' + G.portrait(hr) + '" alt="">' + (hd ? '<span class="badge">Nv ' + hd.lvl + '</span>' : '') + '<span class="era" style="background:' + G.ERA_COLOR[hr.era] + '">' + G.ERA_SHORT[hr.era] + '</span><span class="hn"><b>' + hr.name + '</b>' + G.RARITY[hr.rarity].name + ' · ' + hr.role + (hd ? '' : '<br><i>Não recrutado</i>') + '</span></button>';
    }).join('') + '</div>';
    open('Comandantes (' + s.heroes.length + '/' + G.HEROES.length + ')', h, heroesPanel);
  }
  const BON = { atk: 'Ataque', def: 'Defesa', hp: 'Vida' }, TY = { inf: 'infantaria', art: 'artilharia', tnk: 'blindados', all: 'todas as tropas' };
  function bonusText(b) { return Object.entries(b).map(([k, v]) => k === 'gather' ? '+' + Math.round(v * 100) + '% velocidade de coleta' : '+' + Math.round(v * 100) + '% ' + BON[k.split('_')[0]] + ' de ' + TY[k.split('_')[1]]).join(' · '); }
  function heroPanel(id) {
    const s = S(), hr = G.heroById(id), hd = G.heroData(s, id);
    let h = '<div class="herotop" style="--rc:' + rcol(hr) + '"><img src="' + G.portrait(hr) + '" alt="Retrato de ' + hr.name + '"><div>' + eraTag(hr.era) +
      '<p class="muted" style="margin:0">' + G.RARITY[hr.rarity].name + ' · ' + hr.role + '<br>' + hr.from + '</p><p style="margin-top:8px">' + hr.bio + '</p></div></div>';
    h += '<h3>Habilidades</h3><div class="card"><div class="grow"><b>' + hr.skill.name + '</b><small>A cada 3 rodadas de combate causa ' + Math.round(hr.skill.mult * 100) + '% de dano.</small></div></div>' +
      '<div class="card" style="margin-top:8px"><div class="grow"><b>Talento</b><small>' + bonusText(hr.bonus) + ' (aumenta com nível e estrelas)</small></div></div>';
    if (hd) {
      const need = G.heroXpNeed(hd.lvl), maxed = hd.lvl >= G.heroMaxLvl(s);
      h += '<div class="stats"><div class="stat"><small>Nível</small><b>' + hd.lvl + ' / ' + G.heroMaxLvl(s) + '</b></div><div class="stat"><small>Estrelas</small><b class="stars">' + '★'.repeat(hd.stars) + '☆'.repeat(5 - hd.stars) + '</b></div><div class="stat"><small>Liderança</small><b>' + G.fmt(G.leadership(s, hd)) + ' tropas</b></div><div class="stat"><small>Insígnias</small><b>' + hd.medals + (hd.stars < 5 ? ' / ' + G.STAR_COST[hd.stars] : '') + '</b></div></div>' +
        '<p class="muted">XP ' + G.fmt(hd.xp) + ' / ' + G.fmt(need) + (maxed ? ' · Melhore o Gabinete de Guerra para subir mais' : '') + '</p><div class="bar"><i style="width:' + Math.min(100, hd.xp / need * 100) + '%"></i></div>' +
        '<div class="btns"><button class="btn" data-act="usexp" data-a="' + id + '"' + (s.items.xp1 && !maxed ? '' : ' disabled') + '>Usar Manual de Tática (' + (s.items.xp1 || 0) + ')</button>' +
        '<button class="btn blue" data-act="starup" data-a="' + id + '"' + (hd.stars < 5 && hd.medals >= G.STAR_COST[hd.stars] ? '' : ' disabled') + '>Subir estrela</button></div>' +
        '<p class="muted">Insígnias vêm de recrutamentos repetidos deste comandante.</p>';
    } else h += '<p class="muted" style="margin-top:12px">Ainda não recrutado. Recrute no Gabinete de Guerra.</p><div class="btns"><button class="btn" data-act="recruitp">Recrutar</button></div>';
    open(hr.name, h, heroPanel, id);
  }
  function recruitPanel(result) {
    const s = S(), cmd = G.lvl(s, 'command');
    let h = '';
    if (result && result.hero) {
      const hr = result.hero;
      h += '<div class="reveal" style="--rc:' + rcol(hr) + '"><img src="' + G.portrait(hr) + '" alt=""><h3 style="color:' + rcol(hr) + '">' + hr.name + '</h3><p>' + G.RARITY[hr.rarity].name + ' · ' + G.ERAS[hr.era] + '</p>' +
        (result.dup ? '<p class="muted">Já recrutado: +' + result.medals + ' insígnias para estrelas.</p>' : '<p class="muted">Novo comandante para o seu exército!</p>') + '</div>';
    }
    if (!cmd) h += '<p>Construa o Gabinete de Guerra para recrutar comandantes.</p>';
    else {
      const free = s.recruitFree <= now();
      h += '<p class="muted">Chances: Lendário 2% · Épico 10% · Raro 28% · Comum 60%.</p><div class="btns">' +
        '<button class="btn" data-act="recruit" data-a="free"' + (free ? '' : ' disabled') + '>' + (free ? 'Convocação grátis' : 'Grátis em <span data-end="' + s.recruitFree + '"></span>') + '</button>' +
        '<button class="btn blue" data-act="recruit" data-a="token"' + (s.items.token ? '' : ' disabled') + '>Usar Ordem (' + (s.items.token || 0) + ')</button>' +
        '<button class="btn red" data-act="recruit" data-a="gems"' + (s.gems >= 120 ? '' : ' disabled') + '>120 Medalhas</button></div>';
    }
    open('Gabinete de Guerra', h, recruitPanel, null);
  }

  // ---------- aceleração ----------
  function speedPanel(arg) {
    const s = S(), q = qget(arg.kind, arg.i);
    if (!q) return close();
    const left = q.end - now(), gc = G.gemCost(left);
    let h = '<p><b>' + esc(q.label) + '</b></p><div class="bar"><i data-s="' + q.start + '" data-e="' + q.end + '"></i></div><p class="muted">Faltam <span data-end="' + q.end + '"></span></p><div class="list">';
    if (left < 180000 && arg.kind === 'build') h += '<div class="card"><div class="grow"><b>Conclusão grátis</b><small>Construções com menos de 3 min terminam na hora.</small></div><button class="btn" data-act="freefin" data-a="' + arg.kind + '" data-b="' + arg.i + '">Grátis</button></div>';
    for (const id of ['sp1', 'sp5', 'sp15', 'sp60']) if (s.items[id]) h += '<div class="card"><div class="grow"><b>' + G.ITEMS[id].name + '</b><small>Você tem ' + s.items[id] + '</small></div><button class="btn" data-act="usesp" data-a="' + arg.kind + '|' + arg.i + '" data-b="' + id + '">Usar</button></div>';
    h += '<div class="card"><div class="grow"><b>Concluir agora</b><small>Custa ' + gc + ' Medalhas de Honra</small></div><button class="btn red" data-act="gemfin" data-a="' + arg.kind + '" data-b="' + arg.i + '"' + (s.gems >= gc ? '' : ' disabled') + '>Concluir</button></div></div>';
    open('Acelerar', h, speedPanel, arg);
  }

  // ---------- aliança ----------
  function alliancePanel() {
    const s = S();
    let h = '';
    if (!s.alliance) {
      h += '<p>Entre em uma aliança para receber ajuda nas construções, pesquisas e treinos, ganhar pacotes de suprimentos e conversar com outros comandantes.</p><div class="list">' +
        G.ALLIANCES.map(a => '<div class="card"><div class="grow"><b>[' + a.tag + '] ' + a.name + '</b><small>' + a.desc + ' · ' + a.members + '/50 membros</small></div><button class="btn" data-act="joinally" data-a="' + a.tag + '">Entrar</button></div>').join('') + '</div>';
    } else {
      const a = G.ALLIANCES.find(x => x.tag === s.alliance);
      h += '<div class="stats"><div class="stat"><small>Aliança</small><b>[' + a.tag + '] ' + a.name + '</b></div><div class="stat"><small>Membros</small><b>' + a.members + '/50</b></div><div class="stat"><small>Ajudas por tarefa</small><b>' + G.maxHelps(s) + '</b></div></div>' +
        '<p class="muted">Toque em "Ajuda" em uma fila: os membros reduzem o tempo automaticamente. Construa e melhore a Embaixada para receber mais ajudas.</p>';
      h += '<h3>Pacote de suprimentos</h3>' + (s.giftReady ? '<div class="btns"><button class="btn" data-act="gift">Abrir pacote</button></div>' : '<p class="muted">Próximo pacote em <span data-end="' + s.nextGift + '"></span></p>');
      h += '<h3>Rádio da aliança</h3><div class="chat" id="chat">' + (s.chat.length ? s.chat.map(m => '<div><b>' + esc(m.who) + ':</b> ' + esc(m.text) + '</div>').join('') : '<div class="muted">Silêncio no rádio…</div>') + '</div>' +
        '<form id="chatf" class="btns"><input type="text" id="chatin" maxlength="120" placeholder="Mensagem para a aliança" style="flex:1"><button class="btn">Enviar</button></form>' +
        '<div class="btns"><button class="btn ghost" data-act="leaveally">Sair da aliança</button></div>';
    }
    open('Aliança', h, alliancePanel);
    const ch = $('chat'); if (ch) ch.scrollTop = ch.scrollHeight;
    const f = $('chatf'); if (f) f.onsubmit = e => { e.preventDefault(); const v = $('chatin').value.trim(); if (!v) return; s.chat.push({ who: s.name, text: v, t: now() }); s.chat = s.chat.slice(-30); alliancePanel(); };
  }

  // ---------- itens ----------
  let itemTab = 'inv';
  function itemsPanel() {
    const s = S();
    let h = '<div class="tabs"><button class="' + (itemTab === 'inv' ? 'on' : '') + '" data-act="itab" data-a="inv">Inventário</button><button class="' + (itemTab === 'shop' ? 'on' : '') + '" data-act="itab" data-a="shop">Loja</button></div><div class="list">';
    if (itemTab === 'inv') {
      const own = Object.entries(s.items).filter(([, n]) => n > 0);
      h += own.length ? own.map(([id, n]) => {
        const it = G.ITEMS[id], usable = it.kind !== 'speed';
        return '<div class="card"><div class="grow"><b>' + it.name + '</b><small>Quantidade: ' + n + (it.kind === 'speed' ? ' · use pelo botão Acelerar das filas' : '') + '</small></div>' + (usable ? '<button class="btn" data-act="useitem" data-a="' + id + '">Usar</button>' : '') + '</div>';
      }).join('') : '<p class="muted">Inventário vazio.</p>';
    } else {
      h += Object.entries(G.ITEMS).map(([id, it]) => '<div class="card"><div class="grow"><b>' + it.name + '</b><small>Você tem ' + (s.items[id] || 0) + '</small></div><button class="btn red" data-act="buy" data-a="' + id + '"' + (s.gems >= it.price ? '' : ' disabled') + '>' + it.price + ' Medalhas</button></div>').join('');
      h += '<p class="muted">Medalhas de Honra são ganhas em missões, batalhas e pacotes da aliança.</p>';
    }
    open('Itens', h + '</div>', itemsPanel);
  }

  // ---------- relatórios ----------
  const ago = t => { const m = Math.floor((now() - t) / 60000); return m < 1 ? 'agora' : m < 60 ? 'há ' + m + ' min' : 'há ' + Math.floor(m / 60) + ' h'; };
  function reportsPanel() {
    const s = S(); s.unread = 0;
    const h = s.reports.length ? '<div class="list">' + s.reports.map(r => '<div class="card rep ' + (r.win ? '' : 'lose') + '"><div class="grow"><b>' + esc(r.title) + '</b><small>' + ago(r.t) + '</small><ul>' + r.lines.map(l => '<li>' + esc(l) + '</li>').join('') + '</ul>' +
      (r.loot && Object.values(r.loot).some(v => v > 0) ? rewardHTML(Object.fromEntries(Object.entries(r.loot).filter(([, v]) => v > 0))) : '') + '</div></div>').join('') + '</div>' : '<p class="muted">Nenhum relatório ainda. Ataque alvos no mapa para gerar relatórios de batalha.</p>';
    open('Relatórios', h, reportsPanel);
  }

  // ---------- missões e história ----------
  function questsPanel() {
    const s = S(), q = G.QUESTS[s.quest];
    let h = '';
    if (q) {
      const done = q.check(s);
      h += '<h3>Missão ' + (s.quest + 1) + ' de ' + G.QUESTS.length + '</h3><div class="card"><div class="grow"><b>' + esc(q.text) + '</b><small>Recompensa:</small>' + rewardHTML(q.reward) + '</div>' +
        '<button class="btn" data-act="claim"' + (done ? '' : ' disabled') + '>' + (done ? 'Receber' : 'Em andamento') + '</button></div>';
      const nextQ = G.QUESTS.slice(s.quest + 1, s.quest + 4);
      if (nextQ.length) h += '<h3>Próximas</h3><div class="list">' + nextQ.map(x => '<div class="card"><div class="grow muted">' + esc(x.text) + '</div></div>').join('') + '</div>';
    } else h += '<p>Você concluiu todas as missões da campanha.</p>';
    h += '<h3>História</h3><div class="list">' + G.STORY.map((c, i) => {
      const ok = c.cond(s);
      return '<div class="card"><div class="grow"><b>' + c.title + '</b><small>' + (ok ? G.ERAS[c.era] : 'Bloqueado') + '</small></div>' + (ok ? '<button class="btn ghost" data-act="chapter" data-a="' + i + '">Ler</button>' : '') + '</div>';
    }).join('') + '</div>';
    open('Missões', h, questsPanel);
  }
  function chapterPanel(i) {
    const c = G.STORY[i];
    open(c.title, '<div class="story">' + eraTag(c.era) + c.text.map(p => '<p>' + p + '</p>').join('') + '</div><div class="btns"><button class="btn" data-act="close">Continuar</button></div>', null);
  }
  ui.chapter = chapterPanel;

  // ---------- perfil ----------
  G.aiPower = o => Math.round(G.troopPower(o.troops) * 4 + o.lvl * 2500);
  function profilePanel(confirmReset) {
    const s = S();
    const rank = s.world.objs.filter(o => o.k === 'ai').map(o => ({ n: o.name, p: G.aiPower(o), me: false })).concat([{ n: s.name, p: G.power(s), me: true }]).sort((a, b) => b.p - a.p);
    let h = '<h3>Nome do comandante</h3><form id="namef" class="btns" style="margin-top:0"><input type="text" id="namein" maxlength="20" value="' + esc(s.name) + '" style="flex:1" aria-label="Nome"><button class="btn">Salvar</button></form>' +
      '<div class="stats"><div class="stat"><small>Poder</small><b>' + G.fmt(G.power(s)) + '</b></div><div class="stat"><small>Batalhas vencidas</small><b>' + s.stats.kills + '</b></div><div class="stat"><small>Saques</small><b>' + s.stats.pvpWins + '</b></div><div class="stat"><small>Tropas treinadas</small><b>' + G.fmt(s.stats.trained) + '</b></div></div>' +
      '<h3>Ranking de poder</h3><div class="list">' + rank.map((r, i) => '<div class="card"' + (r.me ? ' style="border-color:var(--gold)"' : '') + '><b style="width:28px">' + (i + 1) + '</b><div class="grow">' + esc(r.n) + '</div><b>' + G.fmt(r.p) + '</b></div>').join('') + '</div>' +
      '<h3>Configurações</h3><div class="list">' + [['sound', 'Efeitos sonoros'], ['music', 'Música'], ['tutorial', 'Setas do tutorial']].map(([k, n]) =>
        '<label class="card toggle"><span class="grow"><b>' + n + '</b></span><input type="checkbox" data-set="' + k + '"' + (s.settings[k] ? ' checked' : '') + '></label>').join('') +
      '</div><div class="btns"><button class="btn ghost" data-act="fullscreen">Tela cheia na horizontal</button></div>' +
      '<h3>Jogo</h3><p class="muted">O progresso é salvo automaticamente neste navegador.</p><div class="btns">' +
      (confirmReset ? '<button class="btn red" data-act="reset2">Sim, apagar tudo</button><button class="btn ghost" data-act="profile">Cancelar</button>' : '<button class="btn ghost" data-act="reset1">Recomeçar do zero</button>') + '</div>';
    open('Perfil', h, profilePanel, confirmReset);
    document.querySelectorAll('#mbody [data-set]').forEach(e => e.onchange = () => { s.settings[e.dataset.set] = e.checked; G.music(); G.sfx('click'); });
    $('namef').onsubmit = e => { e.preventDefault(); const v = $('namein').value.trim().slice(0, 20); if (v) { s.name = v; ui.toast('Nome atualizado', 'good'); ui.hud(); } };
  }

  // ---------- mapa: alvos e marchas ----------
  function objPanel(o) {
    const s = S();
    if (o.k === 'home') return open(s.name, '<p>Sua base de operações.</p><div class="btns"><button class="btn" data-act="toggleview">Entrar na base</button></div>', null);
    o = G.objAt(s, o.id); if (!o) return close();
    const dist = Math.hypot(o.x - s.world.home.x, o.y - s.world.home.y).toFixed(1);
    let h = '<p class="muted">Coordenadas X ' + o.x + ' · Y ' + o.y + ' · Distância ' + dist + '</p>', title;
    if (o.k === 'node') {
      title = G.NODE[o.res].name + ' · Nv ' + o.lvl;
      h += '<div class="stats"><div class="stat"><small>Restante</small><b>' + ico(o.res) + ' ' + G.fmt(o.amt) + '</b></div><div class="stat"><small>Velocidade base</small><b>' + Math.round(G.NODE[o.res].rate * (1 + o.lvl * 0.2)) + '/s</b></div></div>' +
        (o.busy ? '<p>Suas tropas já estão coletando aqui.</p>' : '<p>Envie tropas para coletar. A quantidade depende da carga das tropas.</p><div class="btns"><button class="btn" data-act="marchp" data-a="' + o.id + '" data-b="gather">Coletar</button></div>');
    } else if (o.k === 'mon') {
      const m = G.monsterKind(o.lvl), tr = G.monsterTroops(o.lvl);
      title = m.name + ' · Nv ' + o.lvl;
      h += '<p>' + ({ militia: 'Grupo armado sem bandeira que ataca comboios de suprimento.', convoy: 'Caminhões blindados de saqueadores, rápidos e cheios de carga.', bunker: 'Casamata de concreto armada até os dentes.', colossus: 'Um tanque experimental gigante que saiu da Fenda do Tempo. Chefe perigoso.' }[m.kind]) + '</p>' +
        '<div class="stats"><div class="stat"><small>Tropas estimadas</small><b>' + G.fmt(G.sumTroops(tr)) + '</b></div><div class="stat"><small>Poder estimado</small><b>' + G.fmt(G.troopPower(tr) * 4) + '</b></div></div>' +
        '<p class="muted">Composição: ' + Object.entries(tr).map(([k, n]) => n + ' ' + G.troopName(k)).join(', ') + '</p>' +
        '<p class="muted">Recompensas: recursos, XP de comandante, chance de itens e Medalhas de Honra.</p><div class="btns"><button class="btn red" data-act="marchp" data-a="' + o.id + '" data-b="attack">Atacar</button></div>';
    } else if (o.k === 'ai') {
      title = o.name;
      h += '<p>Nação rival controlada por outro comandante da Fenda. Vença para saquear recursos acima da proteção dela.</p><div class="stats"><div class="stat"><small>Nível do QG</small><b>' + o.lvl + '</b></div><div class="stat"><small>Poder estimado</small><b>' + G.fmt(G.aiPower(o)) + '</b></div><div class="stat"><small>Guarnição</small><b>' + G.fmt(G.sumTroops(o.troops)) + '</b></div></div>' +
        '<p class="muted">Recursos à vista:</p>' + rewardHTML(Object.fromEntries(G.RES.map(r => [r, Math.floor(o.stash[r])]))) +
        '<div class="btns"><button class="btn red" data-act="marchp" data-a="' + o.id + '" data-b="attack">Atacar</button></div>';
    }
    open(title, h, objPanel, o);
  }
  ui.objPanel = objPanel;

  let mSel = null;
  function marchPanel(arg) {
    const s = S(), o = G.objAt(s, arg.id); if (!o) return close();
    const freeHeroes = s.heroes.filter(h => !G.heroBusy(s, h.id));
    if (!mSel || !freeHeroes.find(h => h.id === mSel)) {
      const best = freeHeroes.slice().sort((a, b) => (arg.type === 'gather' ? (G.heroById(b.id).bonus.gather || 0) - (G.heroById(a.id).bonus.gather || 0) : 0) || b.lvl - a.lvl)[0];
      mSel = best ? best.id : null;
    }
    let h = '';
    if (s.marches.length >= G.maxMarches(s)) h += '<p class="muted">Todas as ' + G.maxMarches(s) + ' marchas estão em uso. Melhore o QG para ter mais.</p>';
    if (!mSel) return open('Nova marcha', h + '<p>Todos os comandantes estão em marcha.</p>', marchPanel, arg);
    const hd = G.heroData(s, mSel), lead = G.leadership(s, hd);
    h += '<h3>Comandante</h3><div class="pick">' + s.heroes.map(x => { const hr = G.heroById(x.id); return '<button class="' + (x.id === mSel ? 'on' : '') + '" data-act="msel" data-a="' + x.id + '"' + (G.heroBusy(s, x.id) ? ' disabled' : '') + '><img src="' + G.portrait(hr) + '" alt="">' + hr.name.split(' ').pop() + ' · ' + x.lvl + '</button>'; }).join('') + '</div>';
    h += '<p class="muted">' + G.heroById(mSel).role + ' · Liderança: ' + G.fmt(lead) + ' tropas</p><h3>Tropas</h3>';
    const avail = G.TROOP_KEYS.filter(k => s.troops[k] > 0);
    if (!avail.length) h += '<p>Nenhuma tropa disponível na base. Treine tropas primeiro.</p>';
    h += avail.map(k => '<div class="rng"><label for="m_' + k + '">' + G.troopName(k) + ' <span class="muted">(' + G.fmt(s.troops[k]) + ')</span></label><span class="v" id="v_' + k + '">0</span><input type="range" id="m_' + k + '" data-k="' + k + '" min="0" max="' + s.troops[k] + '" value="0"></div>').join('');
    h += '<div id="msum" class="stats"></div><div class="btns"><button class="btn ghost" data-act="mauto">Preencher automaticamente</button><button class="btn ' + (arg.type === 'attack' ? 'red' : '') + '" data-act="msend">' + (arg.type === 'attack' ? 'Atacar' : 'Coletar') + '</button></div>';
    open(arg.type === 'attack' ? 'Ataque' : 'Coleta', h, marchPanel, arg);
    const upd = () => {
      const tr = ui.marchTroops(), n = G.sumTroops(tr), dist = Math.hypot(o.x - s.world.home.x, o.y - s.world.home.y);
      avail.forEach(k => $('v_' + k).textContent = G.fmt(tr[k] || 0));
      const sp = n ? G.marchSpeed(s, tr) : 0, load = Object.entries(tr).reduce((a, [k, v]) => a + v * G.troopDef(k).load, 0);
      $('msum').innerHTML = '<div class="stat"><small>Tropas</small><b style="color:' + (n > lead ? '#ff8a7a' : 'inherit') + '">' + G.fmt(n) + ' / ' + G.fmt(lead) + '</b></div><div class="stat"><small>Poder</small><b>' + G.fmt(G.troopPower(tr) * 4) + '</b></div><div class="stat"><small>Viagem</small><b>' + (n ? G.fmtTime(dist / sp * 1000) : '—') + '</b></div><div class="stat"><small>Carga</small><b>' + G.fmt(load) + '</b></div>';
    };
    document.querySelectorAll('#mbody input[data-k]').forEach(e => e.oninput = upd);
    if (!ui.marchFilled) autoFill(); else upd();
    ui.marchFilled = false;
    ui.marchUpd = upd;
    function autoFill() {
      let left = lead;
      const order = avail.slice().sort((a, b) => +b[3] - +a[3]);
      const tot = order.reduce((a, k) => a + s.troops[k], 0);
      order.forEach(k => { const want = Math.min(s.troops[k], Math.floor(lead * s.troops[k] / Math.max(tot, lead)), left); $('m_' + k).value = want; left -= want; });
      order.forEach(k => { if (left > 0) { const cur = +$('m_' + k).value, add = Math.min(left, s.troops[k] - cur); $('m_' + k).value = cur + add; left -= add; } });
      upd();
    }
    ui.marchAuto = autoFill;
  }
  ui.marchTroops = () => { const tr = {}; document.querySelectorAll('#mbody input[data-k]').forEach(e => { if (+e.value > 0) tr[e.dataset.k] = +e.value; }); return tr; };

  // ---------- ações ----------
  const A = {
    close, profile: () => profilePanel(false), fullscreen: () => G.fullscreen(), reset1: () => profilePanel(true),
    reset2: () => { G.S = G.reset(); G.onReset && G.onReset(); close(); ui.toast('Novo jogo iniciado', 'good'); },
    heroes: heroesPanel, hero: heroPanel, army: armyPanel, research: researchPanel, alliance: alliancePanel, items: itemsPanel, reports: reportsPanel, quests: questsPanel,
    story: () => chapterPanel(G.STORY.reduce((a, c, i) => c.cond(S()) ? i : a, 0)), chapter: a => chapterPanel(+a),
    recruitp: () => recruitPanel(null), healp: healPanel, train: trainPanel,
    slot: slotPanel,
    toggleview: () => { close(); G.setView(G.view === 'city' ? 'world' : 'city'); },
    gohome: () => G.centerWorld(S().world.home.x, S().world.home.y),
    center: id => { const m = S().marches.find(x => x.id === +id); if (!m) return; G.setView('world'); const p = G.marchPos(S(), m, now()); G.centerWorld(p.x, p.y); },
    build: id => { if (err(G.startBuild(S(), id))) { ui.toast('Obra iniciada', 'good'); G.sfx('build'); close(); } },
    collect: id => { const v = G.collect(S(), id); if (v) { ui.toast('+' + G.fmt(v) + ' coletado', 'good'); G.sfx('coin'); } ui.refresh(); },
    tier: (type, t) => { trainTier[type] = +t; trainPanel(type); },
    tmax: n => { const tn = $('tn'); if (tn) { tn.value = Math.max(1, +n); tn.oninput(); } },
    dotrain: key => { const n = +$('tn').value; if (err(G.startTrain(S(), key, n))) { ui.toast('Treinamento iniciado', 'good'); G.sfx('train'); trainPanel(key.slice(0, 3)); } },
    heal: () => { if (err(G.startHeal(S()))) { ui.toast('Cura iniciada', 'good'); healPanel(); } },
    doresearch: id => { if (err(G.startResearch(S(), id))) { ui.toast('Pesquisa iniciada', 'good'); researchPanel(); } },
    recruit: how => { const r = G.recruit(S(), how); if (r.err) return ui.toast(r.err, 'bad'); G.sfx(r.hero.rarity >= 2 ? 'legend' : 'recruit'); recruitPanel(r); },
    usexp: id => { const s = S(); if (!s.items.xp1) return; s.items.xp1--; const up = G.addXp(s, G.heroData(s, id), G.ITEMS.xp1.amt); ui.toast(up ? 'Subiu ' + up + ' nível!' : '+600 XP', 'good'); heroPanel(id); },
    starup: id => { if (err(G.starUp(S(), G.heroData(S(), id)))) { ui.toast('Nova estrela!', 'good'); heroPanel(id); } },
    speed: (kind, i) => speedPanel({ kind, i }),
    usesp: (ki, id) => { const s = S(), [kind, i] = ki.split('|'), q = qget(kind, i); if (!q || !s.items[id]) return; s.items[id]--; G.speedup(s, q, G.ITEMS[id].sec); G.tick(s); speedPanel({ kind, i }); },
    gemfin: (kind, i) => { const s = S(), q = qget(kind, i); if (!q) return; const c = G.gemCost(q.end - now()); if (s.gems < c) return; s.gems -= c; q.end = now(); G.tick(s); close(); },
    freefin: (kind, i) => { const q = qget(kind, i); if (q) { q.end = now(); G.tick(S()); close(); } },
    help: (kind, i) => { const q = qget(kind, i); if (q) { q.ask = true; ui.toast('Pedido de ajuda enviado à aliança', 'good'); } },
    joinally: tag => { const s = S(); s.alliance = tag; s.nextGift = now() + 60000; s.nextChat = now() + 3000; s.chat.push({ who: 'Sistema', text: 'Bem-vindo à aliança, ' + s.name + '!', t: now() }); ui.toast('Você entrou na aliança!', 'good'); alliancePanel(); },
    leaveally: () => { const s = S(); s.alliance = null; s.giftReady = false; alliancePanel(); },
    gift: () => {
      const s = S(); if (!s.giftReady) return; s.giftReady = false; s.nextGift = now() + 8 * 60000;
      const it = ['sp5', 'sp15', 'food1', 'steel1', 'oil1', 'xp1'][Math.floor(Math.random() * 6)], gems = 10 + Math.floor(Math.random() * 30);
      G.give(s, { gems, items: { [it]: 1 } }); ui.toast('Pacote: ' + G.ITEMS[it].name + ' e ' + gems + ' Medalhas', 'good'); alliancePanel();
    },
    itab: t => { itemTab = t; itemsPanel(); },
    buy: id => { const s = S(), it = G.ITEMS[id]; if (s.gems < it.price) return; s.gems -= it.price; s.items[id] = (s.items[id] || 0) + 1; ui.toast('Comprado: ' + it.name, 'good'); itemsPanel(); },
    useitem: id => {
      const s = S(), it = G.ITEMS[id]; if (!s.items[id]) return;
      if (it.kind === 'res') { s.items[id]--; s.res[it.res] += it.amt; ui.toast('+' + G.fmt(it.amt) + ' ' + G.RES_NAME[it.res], 'good'); }
      else if (it.kind === 'shield') { s.items[id]--; s.shieldUntil = Math.max(now(), s.shieldUntil) + it.sec * 1000; ui.toast('Cessar-Fogo ativado', 'good'); }
      else if (it.kind === 'xp') return heroesPanel();
      else if (it.kind === 'token') return recruitPanel(null);
      itemsPanel();
    },
    claim: () => { const s = S(), q = G.QUESTS[s.quest]; if (!q || !q.check(s)) return; G.give(s, q.reward); s.quest++; ui.toast('Recompensa recebida!', 'good'); G.sfx && G.sfx('reward'); if (s.settings.tutorial && s.quest < 13) close(); else questsPanel(); },
    marchp: (id, type) => marchPanel({ id: +id, type }),
    msel: id => { mSel = id; ui.marchFilled = false; ui.refresh(); },
    mauto: () => ui.marchAuto && ui.marchAuto(),
    msend: () => {
      const arg = ui.cur && ui.cur.arg, s = S(), o = G.objAt(s, arg.id);
      if (!o) return close();
      if (err(G.sendMarch(s, o, mSel, ui.marchTroops(), arg.type))) { ui.toast('Marcha enviada!', 'good'); G.sfx('march'); close(); }
    },
    recall: id => { const m = S().marches.find(x => x.id === +id); if (m) { G.recall(S(), m); ui.toast('Tropas recuando'); } },
  };
  document.addEventListener('click', e => {
    const b = e.target.closest('[data-act]'); if (!b || b.disabled) return;
    const f = A[b.dataset.act]; if (f) { e.preventDefault(); G.sfx('click'); f(b.dataset.a, b.dataset.b); ui.hud(); }
  });
  $('modal').addEventListener('click', e => { if (e.target.id === 'modal') close(); });
  document.addEventListener('keydown', e => { if (e.key === 'Escape') close(); });
})();
