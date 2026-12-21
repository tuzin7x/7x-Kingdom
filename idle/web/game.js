// 7x Kingdom: Linha de Frente — versão web. A lógica é o Luau do jogo (src/shared) rodando em WebAssembly;
// aqui só desenhamos a batalha (arte 3D do 7x Kingdom) e a interface.
const $ = (id) => document.getElementById(id);
const now = () => Date.now() / 1000;
const SAVE_KEY = 'hamster_heroi_v1';

// ---------------------------------------------------------------- motor Luau
async function startLuau() {
  const { default: LuauModule } = await import('./luau.js');
  const M = await LuauModule({ print: (t) => console.log(t), printErr: (t) => console.warn(t) });
  const cstr = (x) => { const n = M.lengthBytesUTF8(x) + 1; const p = M._malloc(n); M.stringToUTF8(x, p, n); return p; };
  const names = {};
  const src = await (await fetch('./jogo.txt')).text();
  const p = cstr(src);
  const r = M.UTF8ToString(M._lw_init(p));
  M._free(p);
  if (r !== 'ok') throw new Error(r);
  return (fn, arg) => {
    const pf = names[fn] || (names[fn] = cstr(fn));
    const pa = cstr(arg);
    const out = M.UTF8ToString(M._lw_call(pf, pa));
    M._free(pa);
    if (out.startsWith('!erro')) throw new Error(out);
    return out;
  };
}

// ---------------------------------------------------------------- arte
const ART = {};
async function loadArt() {
  const names = await (await fetch('./art.json')).json();
  await Promise.all(names.map((n) => new Promise((res) => {
    const im = new Image();
    im.onload = () => { ART[n] = im; res(); };
    im.onerror = () => res();
    im.src = 'art/' + n + '.png';
  })));
}
const flashCache = new Map();
function whiteOf(im) {
  let c = flashCache.get(im);
  if (!c) {
    c = document.createElement('canvas');
    c.width = im.width; c.height = im.height;
    const g = c.getContext('2d');
    g.drawImage(im, 0, 0);
    g.globalCompositeOperation = 'source-in';
    g.fillStyle = '#fff';
    g.fillRect(0, 0, c.width, c.height);
    flashCache.set(im, c);
  }
  return c;
}

// ---------------------------------------------------------------- textos
const fmt = (n) => {
  n = Math.floor(n || 0);
  const u = [[1e12, 'T'], [1e9, 'B'], [1e6, 'M'], [1e3, 'K']];
  for (const [v, s] of u) if (n >= v * 10 || (v >= 1e6 && n >= v)) return (n / v).toFixed(n >= v * 100 ? 0 : 1).replace('.', ',') + s;
  return n.toLocaleString('pt-BR');
};
const pct = (x) => (Math.round(x * 1000) / 10).toString().replace('.', ',') + '%';
const SLOT_NOUN = { weapon: ['Fuzil', 'm'], helm: ['Capacete', 'm'], armor: ['Farda', 'f'], gloves: ['Binóculo', 'm'], boots: ['Coturnos', 'mp'], neck: ['Medalha', 'f'], ring: ['Bússola', 'f'], belt: ['Relógio', 'm'] };
const ADJ = [
  { m: 'Comum', f: 'Comum', mp: 'Comuns', fp: 'Comuns' },
  { m: 'Incomum', f: 'Incomum', mp: 'Incomuns', fp: 'Incomuns' },
  { m: 'Raro', f: 'Rara', mp: 'Raros', fp: 'Raras' },
  { m: 'Épico', f: 'Épica', mp: 'Épicos', fp: 'Épicas' },
  { m: 'Lendário', f: 'Lendária', mp: 'Lendários', fp: 'Lendárias' },
  { m: 'Mítico', f: 'Mítica', mp: 'Míticos', fp: 'Míticas' },
];
const itemName = (it) => { const [n, g] = SLOT_NOUN[it.slot]; return n + ' ' + ADJ[it.r - 1][g]; };
const PCT_STATS = new Set(['crit', 'critDmg', 'aspd', 'steal', 'dodge', 'block']);
const statVal = (k, v) => (PCT_STATS.has(k) ? '+' + pct(v) : '+' + fmt(v));
const timeTxt = (s) => {
  s = Math.max(0, Math.ceil(s));
  if (s < 60) return s + 's';
  const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), r = s % 60;
  return h ? h + 'h ' + (m ? m + 'min' : '') : m + 'min' + (r ? ' ' + r + 's' : '');
};

// ---------------------------------------------------------------- som (sintetizado, sem arquivos)
let AC = null, muted = false;
try { muted = localStorage.getItem(SAVE_KEY + '_mute') === '1'; } catch (e) {}
let gesture = false;
addEventListener('pointerdown', () => { gesture = true; if (AC && AC.state === 'suspended') AC.resume(); }, { capture: true });
function tone(f, d, type = 'square', vol = 0.05, slide = 0) {
  if (muted || !gesture) return;
  try {
    AC = AC || new (window.AudioContext || window.webkitAudioContext)();
    const o = AC.createOscillator(), g = AC.createGain(), t = AC.currentTime;
    o.type = type; o.frequency.setValueAtTime(f, t);
    if (slide) o.frequency.exponentialRampToValueAtTime(Math.max(30, f + slide), t + d);
    g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.0001, t + d);
    o.connect(g); g.connect(AC.destination); o.start(t); o.stop(t + d);
  } catch (e) {}
}
const SFX = {
  hit: () => tone(180, 0.08, 'square', 0.035, -90),
  hurt: () => tone(120, 0.12, 'sawtooth', 0.03, -50),
  coin: () => { tone(988, 0.07, 'square', 0.03); setTimeout(() => tone(1319, 0.1, 'square', 0.03), 60); },
  chest: () => [523, 659, 784, 1047].forEach((f, i) => setTimeout(() => tone(f, 0.12, 'triangle', 0.06), i * 70)),
  up: () => [392, 523, 659, 784, 1047].forEach((f, i) => setTimeout(() => tone(f, 0.14, 'triangle', 0.06), i * 80)),
  boss: () => tone(90, 0.5, 'sawtooth', 0.05, 60),
  click: () => tone(660, 0.04, 'triangle', 0.04),
};

// ---------------------------------------------------------------- estado
let call, ST, V, prev;
const save = () => { try { localStorage.setItem(SAVE_KEY, call('save', '')); } catch (e) {} };
function apply(v) {
  prev = V; V = v;
  for (const e of v.ev || []) toast(e.text, e.kind);
  onView();
}
function act(name, args = {}) {
  const r = JSON.parse(call('act', JSON.stringify({ now: now(), name, args })));
  apply(r.v);
  if (r.err) toast(r.err, 'bad');
  return r.err;
}

// ---------------------------------------------------------------- interface
function toast(text, kind = 'info') {
  const d = document.createElement('div');
  d.className = kind;
  d.textContent = text;
  $('toasts').appendChild(d);
  while ($('toasts').children.length > 4) $('toasts').firstChild.remove();
  setTimeout(() => d.remove(), 3200);
  if (/^Nível \d+!$/.test(text)) { banner(text, 'Seu comandante ficou mais forte'); SFX.up(); }
}
let bannerT = 0;
function banner(t, sub = '', color = '#ffe08a') {
  const b = $('banner');
  b.innerHTML = '';
  const s = document.createElement('span'); s.textContent = t; s.style.color = color; b.appendChild(s);
  if (sub) { const sm = document.createElement('small'); sm.textContent = sub; b.appendChild(sm); }
  b.style.opacity = 1;
  clearTimeout(bannerT);
  bannerT = setTimeout(() => (b.style.opacity = 0), 1600);
}
function el(tag, cls, text) { const e = document.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e; }
function img(name, cls = '') { const i = el('img', cls); i.src = 'art/' + name + '.png'; i.alt = ''; return i; }

function openModal(build) {
  const card = $('card');
  card.innerHTML = '';
  const x = el('button', 'x', '✕');
  x.onclick = closeModal;
  card.appendChild(x);
  build(card);
  $('modal').classList.add('on');
}
function closeModal() { $('modal').classList.remove('on'); modalKind = ''; }
let modalKind = '';
$('modal').addEventListener('click', (e) => { if (e.target === $('modal')) closeModal(); });

function itemCard(it, label) {
  const c = el('div', 'item');
  if (!it) {
    c.appendChild(el('div', 'tag', label));
    c.appendChild(el('div', 'nm', 'Espaço vazio'));
    return c;
  }
  const rar = ST.rarity[it.r - 1];
  c.style.borderColor = rar.color;
  const hd = el('div', 'hd');
  const ic = img('icon_' + it.slot + '_' + it.r);
  ic.style.border = '2px solid ' + rar.color;
  hd.appendChild(ic);
  const t = el('div');
  t.appendChild(el('div', 'tag', label));
  const nm = el('div', 'nm ol', itemName(it));
  nm.style.color = rar.color;
  t.appendChild(nm);
  t.appendChild(el('div', 'tag', 'Nível ' + it.ilvl + ' · ' + rar.name));
  hd.appendChild(t);
  c.appendChild(hd);
  const ul = el('ul');
  ul.appendChild(el('li', 'm', statVal(it.main.k, it.main.v) + ' ' + ST.statName[it.main.k]));
  for (const sb of it.subs || []) ul.appendChild(el('li', '', statVal(sb.k, sb.v) + ' ' + ST.statName[sb.k]));
  c.appendChild(ul);
  return c;
}

function showPending() {
  const it = V.pending;
  if (!it) return;
  modalKind = 'item';
  openModal((card) => {
    card.appendChild(el('h2', 'ol', 'Nova peça!'));
    const row = el('div', 'row');
    row.appendChild(itemCard(V.eq[it.slot], 'Equipado'));
    row.appendChild(itemCard(it, 'Nova'));
    card.appendChild(row);
    const d = V.compare;
    const cmp = el('div', 'cmp ol');
    cmp.textContent = d === 0 ? 'Poder: sem mudança' : 'Poder ' + (d > 0 ? '▲ +' : '▼ −') + fmt(Math.abs(d));
    cmp.className = 'cmp ol ' + (d > 0 ? 'up' : d < 0 ? 'down' : '');
    card.appendChild(cmp);
    const acts = el('div', 'acts');
    const eq = el('button', 'btn ' + (d >= 0 ? 'green' : 'gray'), 'Equipar');
    eq.onclick = () => { SFX.click(); act('equip'); closeModal(); fx.sparkle = 0.6; };
    const sell = el('button', 'btn ' + (d < 0 ? 'green' : 'gray'), 'Vender (+' + fmt(V.pendingSell) + ' Ouro)');
    sell.onclick = () => { SFX.coin(); act('sell'); closeModal(); };
    acts.appendChild(eq); acts.appendChild(sell);
    card.appendChild(acts);
    if (V.eq[it.slot]) card.appendChild(el('div', 'note', 'A peça que você tirar é vendida automaticamente.'));
  });
}

function openChest() {
  if (V.pending) { showPending(); return; }
  if (V.seeds < 1) { toast('Sem Requisições: derrote tropas rivais para ganhar mais', 'bad'); return; }
  const err = act('open');
  if (err) return;
  SFX.chest();
  chestOpenT = 0.5;
  showPending();
}

// ---------- painel lateral
let tab = '', paneKey = '';
const TAB_NAME = { hero: 'Comandante', train: 'Treino', powers: 'Convocação', chest: 'Caixa de Suprimentos', info: 'Operações', missions: 'Missões e conquistas' };
function openTab(t) {
  tab = t;
  document.querySelectorAll('#dock button').forEach((x) => x.classList.toggle('on', x.dataset.t === t));
  $('side').classList.toggle('on', !!t);
  $('winT').textContent = TAB_NAME[t] || '';
  paneKey = '';
  if (t) renderPane();
}
document.querySelectorAll('#dock button').forEach((b) => (b.onclick = () => { SFX.click(); openTab(tab === b.dataset.t ? '' : b.dataset.t); }));
$('winX').onclick = () => { SFX.click(); openTab(''); };

function renderPane() {
  if (!tab) return;
  let key = tab;
  if (tab === 'hero') key += JSON.stringify(V.eq) + V.lvl + V.class + V.power + V.cmdrEq;
  if (tab === 'chest') key += V.chest.lvl + ':' + V.chest.upEnd + ':' + (V.gold >= V.chest.cost) + ':' + (V.chest.upEnd ? Math.ceil(V.chest.upEnd - V.now) : 0);
  if (tab === 'train') key += JSON.stringify(V.train) + ':' + V.train.map((x) => V.gold >= x.cost).join();
  if (tab === 'info') key += V.best + ':' + V.kills + ':' + V.opened + JSON.stringify(V.dungeons);
  if (tab === 'powers') key += powKind + V.gems + JSON.stringify(V.skills) + JSON.stringify(V.pets) + JSON.stringify(V.cmdrs);
  if (tab === 'missions') key += msKind + JSON.stringify(V.missions.daily) + JSON.stringify(V.missions.ach) + V.missions.bonusGot + Math.floor(V.missions.reset / 60);
  if (key === paneKey) return;
  paneKey = key;
  const p = $('pane');
  p.innerHTML = '';
  if (tab === 'hero') heroPane(p);
  else if (tab === 'chest') chestPane(p);
  else if (tab === 'train') trainPane(p);
  else if (tab === 'powers') powersPane(p);
  else if (tab === 'missions') missionsPane(p);
  else infoPane(p);
}

function cmdrPic(id, cls = 'pic') { const d = el('div', cls); d.appendChild(img('cmdr_' + id)); return d; }
function heroPane(p) {
  const cm = V.cmdrs.find((x) => x.id === V.cmdrEq);
  const top = el('div', 'cmdr');
  if (cm) {
    top.appendChild(cmdrPic(cm.id));
    const tx = el('div', 'tx');
    const nm = el('div', 'ol', cm.name); nm.style.color = ST.rarity[cm.r - 1].color; tx.appendChild(nm);
    tx.appendChild(el('small', '', cm.era + ' · ' + cm.spec + ' · Nível ' + cm.lvl));
    tx.appendChild(el('small', '', '+' + pct(V.cmdrBonus.atk) + ' de ataque e vida' + (V.cmdrBonus.spec > 1 ? ' (especialidade ×' + String(V.cmdrBonus.spec).replace('.', ',') + ')' : '') + ' · coleção +' + pct(V.cmdrBonus.coll) + ' de ataque'));
    top.appendChild(tx);
    const b = el('button', 'btn blue', 'Trocar');
    b.onclick = () => { SFX.click(); powKind = 'cmdr'; openTab('powers'); };
    top.appendChild(b);
  } else {
    const b = el('button', 'btn', 'Escolher comandante');
    b.onclick = showStarter;
    top.appendChild(b);
  }
  p.appendChild(top);
  const g = el('div', 'slots');
  for (const s of ST.slots) {
    const it = V.eq[s.id];
    const d = el('button', 'slot' + (it ? ' full' : ''));
    if (it) {
      d.appendChild(img('icon_' + s.id + '_' + it.r));
      d.appendChild(el('span', 'il ol', 'Nv' + it.ilvl));
      d.onclick = () => openModal((c) => { c.appendChild(el('h2', 'ol', s.name)); c.appendChild(itemCard(it, 'Equipado')); });
    } else {
      d.appendChild(img('icon_' + s.id + '_1', 'ph'));
      d.onclick = () => toast(s.name + ': abra a Caixa de Suprimentos para conseguir um');
    }
    g.appendChild(d);
  }
  p.appendChild(g);
  const st = V.st;
  const rows = [
    ['Poder', fmt(V.power)], ['Ataque', fmt(st.atk)], ['Vida', fmt(st.hp)], ['Defesa', fmt(st.def)],
    ['Crítico', pct(st.crit)], ['Dano crítico', '+' + pct(st.critDmg)], ['Vel. de ataque', '+' + pct(st.aspd)],
    ['Roubo de vida', pct(st.steal)], ['Esquiva', pct(st.dodge)], ['Bloqueio', pct(st.block)],
  ];
  const t = el('div', 'stats');
  for (const [a, b] of rows) { t.appendChild(el('span', '', a)); t.appendChild(el('span', '', b)); }
  p.appendChild(t);
  const c = ST.classes.find((x) => x.id === V.class);
  const cl = el('div', 'cls', c ? 'Tropa: ' + c.icon + ' ' + c.name + ' (' + c.text + ')' : (V.lvl >= V.classLvl ? '' : 'Especialidade da tropa: libera no nível ' + V.classLvl));
  p.appendChild(cl);
  if (!c && V.lvl >= V.classLvl) {
    const b = el('button', 'btn', 'Escolher tropa');
    b.onclick = showClasses;
    p.appendChild(b);
  }
}

// Treino: segure o botão para comprar vários níveis seguidos
let holdT = 0;
const stopHold = () => { clearInterval(holdT); holdT = 0; };
// o painel é redesenhado a cada compra: soltar o dedo em qualquer lugar para a compra contínua
addEventListener('pointerup', stopHold);
addEventListener('pointercancel', stopHold);
function trainPane(p) {
  for (const t of V.train) {
    const r = el('div', 'tr');
    r.appendChild(el('div', 'ic', t.icon));
    const tx = el('div', 'tx', t.name + ' · Nv ' + t.lvl);
    tx.appendChild(el('small', '', '+' + pct(t.pct) + ' por nível · total ×' + t.mult.toFixed(2).replace('.', ',')));
    r.appendChild(tx);
    const b = el('button', 'btn' + (V.gold >= t.cost ? ' green' : ''));
    b.appendChild(img('icon_gold'));
    b.appendChild(el('span', '', fmt(t.cost)));
    if (V.gold < t.cost) b.disabled = true;
    const buy = () => { const cur = V.train.find((x) => x.id === t.id); if (V.gold < cur.cost) return stop(); if (!act('train', { id: t.id })) { SFX.click(); fx.sparkle = Math.max(fx.sparkle, 0.15); } };
    const stop = stopHold;
    b.onpointerdown = (e) => { e.preventDefault(); buy(); stop(); holdT = setInterval(buy, 140); };
    r.appendChild(b);
    p.appendChild(r);
  }
  p.appendChild(el('div', 'note', 'Segure o botão para treinar vários níveis. O Treino vale para sempre.'));
}

function oddsTable(cur, next) {
  const t = el('table', 'odds');
  const h = el('tr');
  ['Raridade', 'Agora', next ? 'Próximo nível' : ''].forEach((x) => h.appendChild(el('th', '', x)));
  t.appendChild(h);
  ST.rarity.forEach((r, i) => {
    const tr = el('tr');
    const n = el('td', 'ol', r.name); n.style.color = r.color; tr.appendChild(n);
    tr.appendChild(el('td', '', String(cur[i]).replace('.', ',') + '%'));
    const nx = el('td', '', next ? String(next[i]).replace('.', ',') + '%' : '');
    if (next && next[i] > cur[i]) nx.className = 'up';
    tr.appendChild(nx);
    t.appendChild(tr);
  });
  return t;
}

function chestPane(p) {
  const c = V.chest;
  const hd = el('div', 'row');
  hd.style.alignItems = 'center';
  hd.appendChild(img(chestArt(c.lvl)));
  hd.lastChild.style.width = '72px';
  hd.appendChild(el('div', 'ol', 'Caixa nível ' + c.lvl + (c.lvl >= c.max ? ' (máximo)' : '')));
  p.appendChild(hd);
  p.appendChild(el('div', 'note', 'Chances de cada raridade ao abrir a Caixa:'));
  p.appendChild(oddsTable(c.odds, c.lvl < c.max ? c.next : null));
  if (c.lvl >= c.max) return;
  if (c.upEnd) {
    const left = c.upEnd - V.now;
    p.appendChild(el('div', 'note', 'Melhorando… falta ' + timeTxt(left)));
    const b = el('div', 'bar'); const i = el('i'); i.style.width = Math.max(0, Math.min(100, 100 - (left / c.time) * 100)) + '%'; b.appendChild(i); p.appendChild(b);
  } else {
    const b = el('button', 'btn', 'Melhorar: ' + fmt(c.cost) + ' Ouro · ' + timeTxt(c.time));
    b.style.width = '100%';
    if (V.gold < c.cost) b.disabled = true;
    b.onclick = () => { if (!act('chestUp')) { SFX.coin(); toast('Caixa melhorando!', 'good'); } };
    p.appendChild(b);
  }
}

// ---------- Masmorras diárias
function rewardTxt(r) {
  const out = [];
  if (r.gold) out.push(['icon_gold', fmt(r.gold)]);
  if (r.seeds) out.push(['icon_seed', fmt(r.seeds)]);
  if (r.gems) out.push(['icon_gem', fmt(r.gems)]);
  return out;
}
function rewardRow(r, cls = 'acts') {
  const row = el('div', cls);
  for (const [ic, n] of rewardTxt(r)) { const d = el('div', 'pill ol'); d.appendChild(img(ic)); d.appendChild(el('span', '', '+' + n)); row.appendChild(d); }
  return row;
}
function dungeonCards(p) {
  p.appendChild(el('div', 'cls', 'Operações diárias (chaves renovam todo dia):'));
  for (const d of V.dungeons) {
    const r = el('div', 'tr dg');
    const ic = img(d.mob); if (!d.open) ic.style.filter = 'grayscale(1) brightness(.5)';
    r.appendChild(ic);
    const tx = el('div', 'tx', d.name + (d.open ? ' · Nv ' + (d.best + 1) : ''));
    tx.appendChild(el('small', '', d.open ? d.text + ' · 🔑 ' + d.keys + '/' + d.maxKeys : '🔒 Libera na fase ' + d.unlock));
    r.appendChild(tx);
    if (d.open) {
      const col = el('div', 'dgb');
      const b = el('button', 'btn' + (d.keys > 0 ? ' red' : ''), '⚔ Lutar');
      if (d.keys < 1) b.disabled = true;
      b.onclick = () => runDungeon(d.id, false);
      col.appendChild(b);
      if (d.best > 0) {
        const sw = el('button', 'btn' + (d.keys > 0 ? ' blue' : ''), '⚡ Varrer');
        if (d.keys < 1) sw.disabled = true;
        sw.onclick = () => runDungeon(d.id, true);
        col.appendChild(sw);
      }
      r.appendChild(col);
    }
    p.appendChild(r);
  }
}
let dgAnim = 0;
function runDungeon(id, sweep) {
  const err = act(sweep ? 'sweep' : 'dungeon', { id });
  if (err) return;
  const res = V.lastDungeon;
  if (!res) return;
  const d = V.dungeons.find((x) => x.id === id);
  SFX.click();
  if (res.sweep) {
    SFX.coin();
    openModal((card) => {
      card.appendChild(el('h2', 'ol', d.name + ' · Nv ' + res.lvl));
      card.appendChild(el('div', 'note', 'Varredura feita: prêmio garantido do seu melhor nível.'));
      card.appendChild(rewardRow(res.reward));
      const a = el('div', 'acts'); const ok = el('button', 'btn green', 'OK'); ok.onclick = closeModal; a.appendChild(ok); card.appendChild(a);
    });
    return;
  }
  modalKind = 'dungeon';
  openModal((card) => {
    card.appendChild(el('h2', 'ol', d.name + ' · Nível ' + res.lvl));
    const arena = el('div', 'arena');
    const h = el('div', 'fighter'); const hi = img(V.cmdrEq ? 'cmdr_' + V.cmdrEq : 'unit_' + (V.class || 'novice')); h.appendChild(hi);
    const hb = el('div', 'bar'); const hf = el('i'); hb.appendChild(hf); h.appendChild(hb);
    if (V.petEq) { const pi = img('pet_' + V.petEq, 'pet'); h.appendChild(pi); }
    const m = el('div', 'fighter'); const mi = img(d.mob); m.appendChild(mi);
    const mb = el('div', 'bar'); const mf = el('i'); mf.style.background = 'linear-gradient(#ff8a7a, #c0303a)'; mb.appendChild(mf); m.appendChild(mb);
    const clock = el('div', 'clock ol', '30s');
    arena.appendChild(h); arena.appendChild(clock); arena.appendChild(m);
    card.appendChild(arena);
    const cast = el('div', 'cmp ol', ' ');
    card.appendChild(cast);
    const end = el('div');
    card.appendChild(end);
    const skip = el('button', 'btn gray', 'Pular');
    const a = el('div', 'acts'); a.appendChild(skip); card.appendChild(a);
    // a luta já foi decidida pelo jogo; aqui ela é mostrada acelerada (no máximo ~5 s)
    const total = res.t, speed = Math.max(1, total / 5);
    let t = 0, ci = 0, last = performance.now(), done = false;
    const finish = () => {
      if (done) return;
      done = true;
      cancelAnimationFrame(dgAnim);
      hf.style.width = res.hero[res.hero.length - 1] * 100 + '%';
      mf.style.width = res.mob[res.mob.length - 1] * 100 + '%';
      end.innerHTML = '';
      const msg = el('div', 'cmp ol ' + (res.win ? 'up' : 'down'), res.win ? 'Vitória em ' + Math.ceil(res.t) + 's!' : (res.hero[res.hero.length - 1] <= 0 ? 'Seu comandante recuou.' : 'O tempo acabou.'));
      end.appendChild(msg);
      if (res.win) { end.appendChild(rewardRow(res.reward)); SFX.up(); fx.sparkle = 0.8; mi.style.opacity = 0.25; }
      else { end.appendChild(el('div', 'note', 'Nenhuma chave foi gasta. Fique mais forte (Treino, Caixa, Convocar) e tente de novo.')); SFX.hurt(); }
      a.innerHTML = '';
      const ok = el('button', 'btn green', 'OK'); ok.onclick = closeModal; a.appendChild(ok);
    };
    skip.onclick = finish;
    const tickA = (now2) => {
      if (done || !$('modal').classList.contains('on')) return;
      const dt = Math.min(0.1, (now2 - last) / 1000); last = now2;
      t += dt * speed;
      const k = Math.min(res.mob.length - 1, t / 0.5);
      const i0 = Math.floor(k), fr = k - i0;
      const lerp = (arr) => arr[i0] + ((arr[Math.min(arr.length - 1, i0 + 1)] ?? arr[i0]) - arr[i0]) * fr;
      hf.style.width = lerp(res.hero) * 100 + '%';
      mf.style.width = lerp(res.mob) * 100 + '%';
      clock.textContent = Math.max(0, Math.ceil(30 - t)) + 's';
      const ph = Math.floor(t * 3) % 2;
      hi.style.transform = ph ? 'translateX(6px)' : '';
      mi.style.transform = ph ? '' : 'translateX(-6px)';
      while (ci < res.casts.length && res.casts[ci].t <= t) {
        const c = res.casts[ci++];
        const sk = V.skills.find((x) => x.id === c.id);
        cast.textContent = (sk ? sk.name : '') + (c.v ? ' · ' + fmt(c.v) : '');
        cast.style.color = '#9ad0ff';
        tone(659, 0.06, 'triangle', 0.04);
      }
      if (Math.random() < dt * 4 * speed / 4) SFX.hit();
      if (t >= total) return finish();
      dgAnim = requestAnimationFrame(tickA);
    };
    dgAnim = requestAnimationFrame(tickA);
  });
}

function infoPane(p) {
  dungeonCards(p);
  const rows = [
    ['Região', V.regionName], ['Fase atual', V.zone], ['Melhor fase', String(V.best)], ['Rivais derrotados', fmt(V.kills)],
    ['Chefes derrotados', fmt(V.bosses)], ['Caixas abertas', fmt(V.opened)],
    ['Dano por segundo', fmt(V.heroDps)], ['Dano recebido/s', fmt(V.enemyDps)],
  ];
  const t = el('div', 'stats');
  for (const [a, b] of rows) { t.appendChild(el('span', '', a)); t.appendChild(el('span', '', b)); }
  p.appendChild(t);
  p.appendChild(el('div', 'cls', 'Regiões:'));
  ST.regions.forEach((r, i) => {
    const open = V.best >= i * 10;
    p.appendChild(el('div', 'cls', (open ? '✅ ' : '🔒 ') + r.name + (open ? ' — Chefe: ' + r.boss : '')));
  });
  p.appendChild(el('div', 'note', 'Fechou o jogo? Suas tropas continuam lutando por até 8 horas.'));
}

// ---------- Missões diárias e conquistas (prêmios em Diamantes, conferidos no servidor)
let msKind = 'daily';
function gemTag(n) { const d = el('div', 'gem'); d.appendChild(img('icon_gem')); d.appendChild(el('span', 'ol', '+' + n)); return d; }
function missionsPane(p) {
  const M = V.missions;
  const seg = el('div', 'seg');
  for (const [k, n] of [['daily', 'Diárias'], ['ach', 'Conquistas']]) {
    const b = el('button', msKind === k ? 'on' : '', n);
    b.onclick = () => { SFX.click(); msKind = k; paneKey = ''; renderPane(); };
    seg.appendChild(b);
  }
  p.appendChild(seg);
  const claim = (name, args) => { if (!act(name, args)) { SFX.coin(); fx.sparkle = Math.max(fx.sparkle, 0.5); } };
  if (msKind === 'daily') {
    const done = M.daily.filter((m) => m.got).length;
    const top = el('div', 'msb');
    const tx = el('div', 'ol', 'Todas as missões: ' + done + '/' + M.daily.length);
    tx.appendChild(el('small', '', ' · renovam em ' + timeTxt(M.reset)));
    top.appendChild(tx);
    top.appendChild(gemTag(M.bonus));
    const bb = el('button', 'btn' + (M.bonusReady ? ' green' : ''), M.bonusGot ? 'Coletado' : 'Coletar');
    if (!M.bonusReady) bb.disabled = true;
    bb.onclick = () => claim('claimDailyBonus');
    top.appendChild(bb);
    p.appendChild(top);
    for (const m of M.daily) {
      const r = el('div', 'tr ms' + (m.got ? ' got' : ''));
      const tx2 = el('div', 'tx', m.name);
      tx2.appendChild(el('small', '', fmt(m.prog) + '/' + fmt(m.goal)));
      const b = el('div', 'bar'); const i = el('i'); i.style.width = Math.min(100, (m.prog / m.goal) * 100) + '%'; b.appendChild(i); tx2.appendChild(b);
      r.appendChild(tx2);
      r.appendChild(gemTag(m.gems));
      const ready = m.prog >= m.goal && !m.got;
      const btn = el('button', 'btn' + (ready ? ' green' : ''), m.got ? '✔' : 'Coletar');
      if (!ready) btn.disabled = true;
      btn.onclick = () => claim('claimDaily', { id: m.id });
      r.appendChild(btn);
      p.appendChild(r);
    }
  } else {
    for (const c of M.ach) {
      const r = el('div', 'tr ms' + (c.done ? ' got' : ''));
      const tx2 = el('div', 'tx', c.name + ' ' + fmt(c.goal) + ' ' + '★'.repeat(c.tier) + '☆'.repeat(c.tiers - c.tier));
      tx2.appendChild(el('small', '', c.done ? 'Completa!' : fmt(c.prog) + '/' + fmt(c.goal)));
      const b = el('div', 'bar'); const i = el('i'); i.style.width = Math.min(100, (c.prog / c.goal) * 100) + '%'; b.appendChild(i); tx2.appendChild(b);
      r.appendChild(tx2);
      if (!c.done) r.appendChild(gemTag(c.gems));
      const ready = !c.done && c.prog >= c.goal;
      const btn = el('button', 'btn' + (ready ? ' green' : ''), c.done ? '✔' : 'Coletar');
      if (!ready) btn.disabled = true;
      btn.onclick = () => claim('claimAch', { id: c.id });
      r.appendChild(btn);
      p.appendChild(r);
    }
  }
  p.appendChild(el('div', 'note', 'Diamantes servem para convocar Comandantes, Ordens e Veículos.'));
}

// ---------- Convocação: comandantes, Ordens e veículos (com Diamantes)
let powKind = 'cmdr';
const KIND_NAME = { cmdr: ['Comandante', 'Comandantes'], skill: ['Ordem', 'Ordens'], pet: ['Veículo', 'Veículos'] };
const powArt = (kind, id) => (kind === 'skill' ? 'skill_' : kind === 'cmdr' ? 'cmdr_' : 'pet_') + id;
const listOf = (kind) => (kind === 'skill' ? V.skills : kind === 'cmdr' ? V.cmdrs : V.pets);
const lvlTxt = (kind, e) => {
  const per = kind === 'skill' ? ST.skillLvl : kind === 'cmdr' ? ST.cmdrLvl : ST.petLvl;
  return 'Nível ' + e.lvl + (e.lvl > 1 ? ' · efeito +' + pct(per * (e.lvl - 1)) : '');
};
function powTile(kind, e, onclick) {
  const b = el('button', 'pt' + (e.owned ? '' : ' no') + (kind === 'cmdr' ? ' cm' : ''));
  b.style.borderColor = e.owned ? ST.rarity[e.r - 1].color : '#3a2e4c';
  b.appendChild(img(powArt(kind, e.id)));
  if (e.owned) {
    b.appendChild(el('span', 'lv ol', 'Nv' + e.lvl));
    if (e.eq) b.appendChild(el('span', 'eqm ol', kind === 'skill' ? '✔' + e.eq : '★'));
    const cp = el('div', 'cp' + (e.copies >= e.need ? ' full' : ''));
    const i = el('i'); i.style.width = Math.min(100, (e.copies / e.need) * 100) + '%'; cp.appendChild(i); b.appendChild(cp);
    if (e.copies >= e.need) b.appendChild(el('span', 'bang ol', '▲'));
  }
  if (onclick) b.onclick = onclick;
  return b;
}
function powersPane(p) {
  const seg = el('div', 'seg');
  for (const k of ['cmdr', 'skill', 'pet']) {
    const n = KIND_NAME[k][1];
    const b = el('button', powKind === k ? 'on' : '', n);
    b.onclick = () => { SFX.click(); powKind = k; paneKey = ''; renderPane(); };
    seg.appendChild(b);
  }
  p.appendChild(seg);
  const kind = powKind;
  if (kind === 'cmdr' && V.needStarter) {
    const b = el('button', 'btn green', 'Escolher meu primeiro comandante (grátis)');
    b.style.width = '100%';
    b.onclick = showStarter;
    p.appendChild(b);
  }
  const sum = el('div', 'sum');
  for (const n of [1, 10]) {
    const cost = V.summonCost[kind] * n;
    const b = el('button', 'btn' + (V.gems >= cost ? ' blue' : ''));
    b.appendChild(el('span', '', 'Convocar ×' + n + ' '));
    b.appendChild(img('icon_gem'));
    b.appendChild(el('span', '', fmt(cost)));
    if (V.gems < cost || (kind === 'cmdr' && V.needStarter)) b.disabled = true;
    b.onclick = () => summon(kind, n);
    sum.appendChild(b);
  }
  p.appendChild(sum);
  const l = el('button', 'link', 'Ver as chances da convocação');
  l.onclick = () => showSummonOdds(kind);
  p.appendChild(l);
  const grid = el('div', 'grid');
  for (const e of listOf(kind)) grid.appendChild(powTile(kind, e, () => { SFX.click(); showPower(kind, e.id); }));
  p.appendChild(grid);
  p.appendChild(el('div', 'note', kind === 'skill'
    ? 'Equipe até ' + ST.skillSlots + ' Ordens: suas tropas usam sozinhas quando a recarga termina. Cópias repetidas sobem o nível.'
    : kind === 'cmdr'
      ? 'O comandante que lidera dá bônus de ataque e vida (maior se a especialidade for a da sua tropa). Cada comandante da coleção soma +' + pct(ST.cmdrColl) + ' de ataque.'
      : 'O veículo dá um bônus e atira junto com suas tropas. Cópias repetidas sobem o nível.'));
  p.appendChild(el('div', 'note', 'Ganhe Diamantes vencendo Chefes (+' + ST.gemsBoss + '), batendo seu recorde de fase (+' + ST.gemsRecord + ') e no Cofre de Diamantes (Operações).'));
}
function summon(kind, n) {
  const err = act('summon', { kind, n });
  if (err) return;
  SFX.chest();
  const ls = V.lastSummon;
  if (!ls) return;
  modalKind = 'summon';
  openModal((card) => {
    card.appendChild(el('h2', 'ol', n > 1 ? 'Convocação ×' + n : 'Convocação'));
    const g = el('div', 'got');
    ls.got.forEach((x, i) => {
      const e = listOf(kind).find((y) => y.id === x.id);
      const t = powTile(kind, e);
      t.style.animationDelay = i * 0.07 + 's';
      t.title = e.name;
      if (x.new) t.appendChild(el('span', 'new ol', 'NOVO!'));
      g.appendChild(t);
    });
    card.appendChild(g);
    const best = ls.got.map((x) => listOf(kind).find((y) => y.id === x.id)).sort((a, b) => b.r - a.r)[0];
    const nm = el('div', 'cmp ol', 'Melhor: ' + best.name + ' (' + ST.rarity[best.r - 1].name + ')');
    nm.style.color = ST.rarity[best.r - 1].color;
    card.appendChild(nm);
    const a = el('div', 'acts');
    const again = el('button', 'btn blue', 'De novo ×' + n);
    if (V.gems < V.summonCost[kind] * n) again.disabled = true;
    again.onclick = () => { closeModal(); summon(kind, n); };
    const ok = el('button', 'btn green', 'OK');
    ok.onclick = closeModal;
    a.appendChild(again); a.appendChild(ok);
    card.appendChild(a);
  });
  if (ls.got.some((x) => listOf(kind).find((y) => y.id === x.id).r >= 5)) { SFX.up(); fx.sparkle = 1; }
}
function showSummonOdds(kind) {
  openModal((card) => {
    card.appendChild(el('h2', 'ol', 'Chances da convocação: ' + KIND_NAME[kind][1]));
    const t = el('table', 'odds');
    const h = el('tr');
    ['Raridade', 'Chance', KIND_NAME[kind][1]].forEach((x) => h.appendChild(el('th', '', x)));
    t.appendChild(h);
    ST.rarity.forEach((r, i) => {
      const tr = el('tr');
      const n = el('td', 'ol', r.name); n.style.color = r.color; tr.appendChild(n);
      tr.appendChild(el('td', '', String((kind === 'cmdr' ? V.cmdrOdds : V.summonOdds)[i]).replace('.', ',') + '%'));
      tr.appendChild(el('td', 'l', listOf(kind).filter((e) => e.r === i + 1).map((e) => e.name).join(', ') || '—'));
      t.appendChild(tr);
    });
    card.appendChild(t);
    card.appendChild(el('div', 'note', 'Cada convocação sorteia a raridade com essas chances e depois um da lista com chance igual. Repetidos viram cópias para subir o nível.'));
  });
}
function showPower(kind, id) {
  modalKind = 'power';
  openModal((card) => {
    const e = listOf(kind).find((x) => x.id === id);
    const rar = ST.rarity[e.r - 1];
    const c = el('div', 'item');
    c.style.borderColor = rar.color;
    c.style.minWidth = '260px';
    const hd = el('div', 'hd');
    const ic = img(powArt(kind, e.id)); ic.style.border = '2px solid ' + rar.color; if (!e.owned) ic.style.filter = 'grayscale(1) brightness(.5)';
    hd.appendChild(ic);
    const t = el('div');
    const nm = el('div', 'nm ol', e.name); nm.style.color = rar.color; t.appendChild(nm);
    t.appendChild(el('div', 'tag', rar.name + (e.owned ? ' · ' + lvlTxt(kind, e) : ' · ainda não tem')));
    hd.appendChild(t);
    c.appendChild(hd);
    const ul = el('ul');
    if (kind === 'cmdr') {
      ul.appendChild(el('li', 'm', e.era + ' · ' + e.spec));
      ul.appendChild(el('li', '', 'Liderando: +' + pct(e.bonus) + ' de ataque e de vida'));
      ul.appendChild(el('li', '', 'Especialidade igual à sua tropa: bônus ×' + String(ST.specMatch).replace('.', ',') + ' · "Todas as tropas"/"Logística": ×' + String(ST.specAny).replace('.', ',')));
      ul.appendChild(el('li', '', '+' + pct(ST.cmdrLvl) + ' de bônus por nível'));
    } else {
      ul.appendChild(el('li', 'm', e.text));
      if (kind === 'skill') ul.appendChild(el('li', '', 'Recarga: ' + e.cd + ' s'));
      else ul.appendChild(el('li', '', 'Atira junto com suas tropas (' + pct(e.dps || 0) + ' do ataque por segundo)'));
      ul.appendChild(el('li', '', '+' + pct(kind === 'skill' ? ST.skillLvl : ST.petLvl) + ' de efeito por nível'));
    }
    c.appendChild(ul);
    if (e.owned) {
      c.appendChild(el('div', 'tag', 'Cópias para o próximo nível: ' + e.copies + '/' + e.need));
      const b = el('div', 'bar'); const i = el('i'); i.style.width = Math.min(100, (e.copies / e.need) * 100) + '%'; b.appendChild(i); c.appendChild(b);
    }
    card.appendChild(c);
    const a = el('div', 'acts');
    if (e.owned) {
      const up = el('button', 'btn green', 'Subir nível');
      if (e.copies < e.need) up.disabled = true;
      up.onclick = () => { if (!act(kind === 'skill' ? 'upSkill' : kind === 'cmdr' ? 'upCmdr' : 'upPet', { id })) { SFX.up(); fx.sparkle = 0.6; showPower(kind, id); } };
      a.appendChild(up);
      if (kind === 'skill') {
        if (e.eq) {
          const rm = el('button', 'btn gray', 'Tirar');
          rm.onclick = () => { if (!act('unequipSkill', { id })) { SFX.click(); showPower(kind, id); } };
          a.appendChild(rm);
        }
        const n = V.skillEq.length;
        for (let s = 1; s <= Math.min(ST.skillSlots, n + (e.eq ? 0 : 1)); s++) {
          if (e.eq === s) continue;
          const other = V.skillEq[s - 1];
          const lab = other ? 'Trocar com ' + V.skills.find((x) => x.id === other).name : 'Equipar no espaço ' + s;
          const b = el('button', 'btn', lab);
          b.onclick = () => { if (!act('equipSkill', { id, slot: s })) { SFX.click(); showPower(kind, id); } };
          a.appendChild(b);
        }
      } else if (kind === 'cmdr') {
        if (!e.eq) {
          const b = el('button', 'btn', 'Liderar a batalha');
          b.onclick = () => { if (!act('equipCmdr', { id })) { SFX.up(); fx.sparkle = 0.8; closeModal(); banner(e.name, 'agora lidera suas tropas'); } };
          a.appendChild(b);
        } else a.appendChild(el('div', 'note', 'Este comandante lidera suas tropas.'));
      } else if (!e.eq) {
        const b = el('button', 'btn', 'Levar para a batalha');
        b.onclick = () => { if (!act('equipPet', { id })) { SFX.click(); fx.sparkle = 0.4; closeModal(); } };
        a.appendChild(b);
      } else a.appendChild(el('div', 'note', 'Este veículo está com suas tropas.'));
    }
    card.appendChild(a);
  });
}
function renderSkillBar() {
  const bar = $('skillBar');
  const key = JSON.stringify(V.skillEq);
  if (bar.dataset.k !== key) {
    bar.dataset.k = key;
    bar.innerHTML = '';
    for (let s = 0; s < ST.skillSlots; s++) {
      const id = V.skillEq[s];
      const b = el('button', id ? '' : 'empty');
      if (id) { b.appendChild(img('skill_' + id)); b.appendChild(el('i')); b.appendChild(el('span', 'ol', '')); b.title = V.skills.find((x) => x.id === id).name; }
      else b.textContent = '+';
      b.onclick = () => { SFX.click(); if (id) showPower('skill', id); else { powKind = 'skill'; openTab('powers'); } };
      bar.appendChild(b);
    }
  }
  V.skillCd.forEach((c, i) => {
    const b = bar.children[i];
    if (!b || !b.querySelector('i')) return;
    b.querySelector('i').style.height = Math.min(100, (c.left / c.max) * 100) + '%';
    b.querySelector('span').textContent = c.left > 0.5 ? Math.ceil(c.left) : '';
    b.classList.toggle('ready', c.left <= 0.5);
  });
}

function showClasses() {
  modalKind = 'class';
  openModal((card) => {
    card.appendChild(el('h2', 'ol', 'Escolha a especialidade da sua tropa'));
    const row = el('div', 'classes');
    for (const c of ST.classes) {
      const d = el('div', 'item');
      d.appendChild(img('unit_' + c.id));
      d.appendChild(el('div', 'nm ol', c.icon + ' ' + c.name));
      d.appendChild(el('div', 'tag', c.text));
      const b = el('button', 'btn', 'Escolher');
      b.style.marginTop = '6px';
      b.onclick = () => { if (!act('class', { id: c.id })) { closeModal(); SFX.up(); banner('Tropa: ' + c.name + '!'); fx.sparkle = 1; } };
      d.appendChild(b);
      row.appendChild(d);
    }
    card.appendChild(row);
    card.appendChild(el('div', 'note', 'A escolha é definitiva.'));
  });
}

function showStarter() {
  modalKind = 'starter';
  openModal((card) => {
    card.appendChild(el('h2', 'ol', 'Escolha seu primeiro comandante'));
    const row = el('div', 'classes');
    for (const id of V.starters) {
      const e = V.cmdrs.find((x) => x.id === id);
      const d = el('div', 'item');
      d.appendChild(cmdrPic(id));
      const nm = el('div', 'nm ol', e.name); nm.style.color = ST.rarity[e.r - 1].color; d.appendChild(nm);
      d.appendChild(el('div', 'tag', e.era + ' · ' + e.spec));
      d.appendChild(el('div', 'tag', '+' + pct(e.bonus) + ' de ataque e vida'));
      const b = el('button', 'btn green', 'Escolher');
      b.style.marginTop = '6px';
      b.onclick = () => { if (!act('starter', { id })) { closeModal(); SFX.up(); fx.sparkle = 1; banner(e.name, 'lidera suas tropas na linha de frente'); } };
      d.appendChild(b);
      row.appendChild(d);
    }
    card.appendChild(row);
    card.appendChild(el('div', 'note', 'Grátis. Depois você convoca outros comandantes com Diamantes (aba Convocar).'));
  });
}

function showOffline() {
  const o = V.offline;
  if (!o) return;
  modalKind = 'offline';
  openModal((card) => {
    card.appendChild(el('h2', 'ol', 'Bem-vindo de volta!'));
    card.appendChild(el('div', 'note', 'Enquanto você esteve fora (' + timeTxt(o.secs) + '), suas tropas derrotaram ' + fmt(o.kills) + ' rivais.'));
    const row = el('div', 'acts');
    for (const [k, n] of [['gold', o.gold], ['xp', o.xp], ['seed', o.seeds]]) {
      const d = el('div', 'pill ol'); d.appendChild(img('icon_' + k)); d.appendChild(el('span', '', '+' + fmt(n))); row.appendChild(d);
    }
    card.appendChild(row);
    const b = el('button', 'btn green', 'Coletar');
    b.onclick = () => { act('claimOffline'); SFX.coin(); closeModal(); };
    const a = el('div', 'acts'); a.appendChild(b); card.appendChild(a);
  });
}

function showGear() {
  openModal((card) => {
    card.appendChild(el('h2', 'ol', 'Opções'));
    const a = el('div', 'acts');
    const s = el('button', 'btn blue', muted ? '🔇 Som desligado' : '🔊 Som ligado');
    s.onclick = () => { muted = !muted; try { localStorage.setItem(SAVE_KEY + '_mute', muted ? '1' : '0'); } catch (e) {} s.textContent = muted ? '🔇 Som desligado' : '🔊 Som ligado'; };
    const r = el('button', 'btn red', 'Recomeçar do zero');
    r.onclick = () => {
      if (r.dataset.ok) { try { localStorage.removeItem(SAVE_KEY); } catch (e) {} location.reload(); }
      r.dataset.ok = '1'; r.textContent = 'Toque de novo para confirmar';
    };
    a.appendChild(s); a.appendChild(r);
    card.appendChild(a);
    card.appendChild(el('div', 'note', '7x Kingdom: Linha de Frente — demonstração. O progresso fica salvo neste aparelho.'));
  });
}
$('gear').onclick = showGear;
$('chestBtn').onclick = () => { SFX.click(); openChest(); };
$('bossBtn').onclick = () => { if (!act('challenge')) { SFX.boss(); } };
let auto = false, autoT = 0;
$('autoBtn').onclick = () => {
  auto = !auto;
  $('autoBtn').textContent = auto ? 'Auto: sim' : 'Auto: não';
  $('autoBtn').className = 'btn ' + (auto ? 'green' : 'gray');
  toast(auto ? 'Auto: abre a Caixa, equipa o que for melhor e vende o resto' : 'Auto desligado');
};
function autoStep() {
  if (!auto || $('modal').classList.contains('on')) return;
  if (V.pending) {
    const it = V.pending, d = V.compare;
    if (d > 0) { act('equip'); toast('Equipou ' + itemName(it) + ' (+' + fmt(d) + ' Poder)', 'good'); fx.sparkle = 0.4; }
    else { act('sell'); }
    return;
  }
  if (V.seeds > 0) { if (!act('open')) chestOpenT = 0.4; }
}

const chestArt = (l) => 'chest_' + (l >= 8 ? 8 : l >= 4 ? 4 : 1);
let offShown = false, classAsked = false, starterAsked = false;
function onView() {
  if (!prev || prev.gold !== V.gold) $('gold').textContent = fmt(V.gold);
  $('seeds').textContent = fmt(V.seeds);
  $('seeds2').textContent = fmt(V.seeds);
  $('gems').textContent = fmt(V.gems);
  renderSkillBar();
  const keys = V.dungeons.some((d) => d.open && d.keys > 0);
  document.querySelector('#dock [data-t=info]').classList.toggle('dot', keys);
  document.querySelector('#dock [data-t=missions]').classList.toggle('dot', V.missions.ready);
  document.querySelector('#dock [data-t=powers]').classList.toggle('dot', V.needStarter || [...V.cmdrs, ...V.skills, ...V.pets].some((e) => e.owned && e.copies >= e.need));
  $('pw').textContent = fmt(V.power);
  $('lvl').textContent = V.lvl;
  $('xp').style.width = Math.min(100, (V.xp / V.xpNeed) * 100) + '%';
  const fsrc = 'art/' + (V.cmdrEq ? 'cmdr_' + V.cmdrEq : 'unit_' + (V.class || 'novice')) + '.png';
  if (!$('face').src.endsWith(fsrc.slice(4))) $('face').src = fsrc;
  const cm = V.cmdrs.find((x) => x.id === V.cmdrEq);
  $('cmdrN').textContent = cm ? cm.name : 'Sem comandante';
  $('zoneN').textContent = V.regionName + ' · ' + V.zone;
  const pips = $('pips');
  if (pips.children.length !== V.waves || V.boss) {
    pips.innerHTML = '';
    if (!V.boss) for (let i = 0; i < V.waves; i++) pips.appendChild(el('i'));
  }
  [...pips.children].forEach((p, i) => p.classList.toggle('on', i < V.wave));
  $('bossT').style.display = V.boss ? 'block' : 'none';
  if (V.boss) $('bossT').firstChild.style.width = Math.max(0, 100 - (V.fight.t / V.fight.bossTime) * 100) + '%';
  $('chestI').src = 'art/' + chestArt(V.chest.lvl) + (chestOpenT > 0 ? '_open' : '') + '.png';
  $('chestBtn').classList.toggle('pulse', V.seeds > 0 && !V.pending && !auto);
  $('bossBtn').style.display = V.blocked ? 'block' : 'none';
  renderPane();
  if (!prev) return;
  if (V.stage !== prev.stage) {
    if (V.boss) { banner('CHEFE: ' + V.mobName, 'Derrote antes do tempo acabar!', '#ff8a7a'); SFX.boss(); }
    else if (V.stage > prev.stage) banner('Fase ' + V.zone, V.regionName);
  }
  if (V.needStarter && !starterAsked && !$('modal').classList.contains('on')) { starterAsked = true; showStarter(); }
  if (V.lvl >= V.classLvl && !V.class && !classAsked && !$('modal').classList.contains('on')) { classAsked = true; showClasses(); }
}

// ---------------------------------------------------------------- batalha (arte 3D do 7x Kingdom)
const cv = $('c'), g = cv.getContext('2d');
const fxc = $('fx'), fg = fxc.getContext('2d');
let W = 0, H = 0, DPR = 1, U = 1;
function resize() {
  W = innerWidth; H = innerHeight;
  DPR = Math.min(2, devicePixelRatio || 1);
  cv.width = Math.round(W * DPR); cv.height = Math.round(H * DPR);
  fxc.width = cv.width; fxc.height = cv.height;
  U = Math.min(H / 390, W / 720);
}
addEventListener('resize', resize);
const SKY = [['#4f9fe0', '#d2ecf8'], ['#7f9cbc', '#eef2f6'], ['#e09a52', '#fae4b4'], ['#5f6f80', '#d4d6d0'], ['#3a2030', '#e08a52']];
const CLOUD = ['rgba(255,255,255,.88)', 'rgba(248,250,252,.92)', 'rgba(255,246,226,.7)', 'rgba(210,212,214,.8)', 'rgba(110,70,72,.6)'];
const fx = { parts: [], smoke: [], booms: [], tracers: [], shells: [], flashes: [], nums: [], coins: [], pops: [], planes: [], sparkle: 0 };
let cam = 0, clock = 0, atkT = -1, nextAtk = 0.6, mobAtkT = -1, nextMobAtk = 1.0, petT = 0;
let mobFlash = 0, heroFlash = 0, enterT = 1, dying = null, dmgAcc = 0, heroDmgAcc = 0, chestOpenT = 0;
let showHp = 1, showHeroHp = 1, lastRegion = 0, regionFade = 0, oldRegion = 0, shakeT = 0, shakeA = 0, recoil = 0, petRecoil = 0;
let castSum = 0, lastCast = -1;
// posições do quadro atual (o resto do código mira nelas)
const POS = { hx: 0, hy: 0, mx: 0, my: 0, gy: 0, cmx: 0, cmy: 0, muzzle: [0, 0], emuzzle: [0, 0], pmuzzle: [0, 0], mobTop: 0 };
const CLOUDS = Array.from({ length: 8 }, () => ({ x: Math.random() * 1.4, y: 0.04 + Math.random() * 0.24, s: 0.6 + Math.random() * 0.9, v: 0.003 + Math.random() * 0.005 }));
const mod = (a, b) => ((a % b) + b) % b;
const UNIT_KIND = { novice: 'inf', warrior: 'inf', archer: 'art', mage: 'tnk' };
const MOB_KIND = ['inf', 'art', 'tnk', 'boss'];

function sideW() { return $('side').classList.contains('on') ? $('side').offsetWidth + 12 : 0; }
function battleW() { return W - sideW(); }
function bgScale() { return H / 500; }
function nearH() { const im = ART.bg_1_near; return (im ? im.height : 320) * bgScale(); }
function groundY() { return H - nearH() * 0.47; }

function cloud(x, y, s) {
  g.beginPath();
  g.ellipse(x, y, 46 * s, 16 * s, 0, 0, 7);
  g.ellipse(x - 26 * s, y + 4 * s, 26 * s, 12 * s, 0, 0, 7);
  g.ellipse(x + 22 * s, y - 6 * s, 28 * s, 16 * s, 0, 0, 7);
  g.ellipse(x + 46 * s, y + 4 * s, 22 * s, 10 * s, 0, 0, 7);
  g.fill();
}
function drawBg(r, a) {
  g.globalAlpha = a;
  const [t, b] = SKY[r - 1];
  const gr = g.createLinearGradient(0, 0, 0, H * 0.62);
  gr.addColorStop(0, t); gr.addColorStop(1, b);
  g.fillStyle = gr; g.fillRect(-20, -20, W + 40, H + 40);
  g.fillStyle = CLOUD[r - 1];
  for (const c of CLOUDS) cloud(mod(c.x - clock * c.v - cam * 0.00012, 1.5) * W - 0.2 * W, c.y * H, c.s * U);
  const s = bgScale();
  const far = ART['bg_' + r + '_far'], near = ART['bg_' + r + '_near'];
  const nh = near ? near.height * s : 250, nearTop = H - nh;
  for (const [im, par, top] of [[far, 0.3, far ? nearTop - far.height * s * 0.487 : 0], [near, 1, nearTop]]) {
    if (!im) continue;
    const w = im.width * s, h = im.height * s;
    const off = mod(cam * par, w);
    for (let x = -off; x < W + 20; x += w - 1) g.drawImage(im, x, top, w, h);
  }
  g.globalAlpha = 1;
}
function fit(im, maxW, maxH) { const k = Math.min(maxW / im.width, maxH / im.height); return [im.width * k, im.height * k]; }
function sprite(im, cx, foot, maxW, maxH, o = {}) {
  if (!im) return null;
  const [w, h] = fit(im, maxW, maxH);
  const x = cx - w / 2, y = foot - h;
  const a = o.alpha ?? 1;
  if (o.shadow !== false) { g.globalAlpha = a; g.fillStyle = 'rgba(20,16,10,.28)'; g.beginPath(); g.ellipse(cx, foot - 3 * U, w * 0.44, Math.max(4, h * 0.07), 0, 0, 7); g.fill(); }
  g.globalAlpha = a;
  g.drawImage(im, x, y, w, h);
  if (o.flash) { g.globalAlpha = a * 0.55; g.drawImage(whiteOf(im), x, y, w, h); }
  g.globalAlpha = 1;
  return { x, y, w, h };
}
function bar(x, y, w, f, col, h = 6) {
  g.fillStyle = 'rgba(8,10,14,.75)'; g.fillRect(x - 2, y - 2, w + 4, h + 4);
  g.fillStyle = '#2a2e36'; g.fillRect(x, y, w, h);
  const k = Math.max(0, Math.min(1, f));
  g.fillStyle = col; g.fillRect(x, y, w * k, h);
  g.fillStyle = 'rgba(255,255,255,.35)'; g.fillRect(x, y, w * k, h * 0.4);
}
function num(text, x, y, color, big) { fx.nums.push({ text, x, y, vy: -70, t: 0, color, big }); }
function burst(x, y, colors, n = 14, sp = 1) {
  for (let i = 0; i < n; i++) {
    const a = Math.random() * 6.28, s = (40 + Math.random() * 110) * U * sp;
    fx.parts.push({ x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s - 60 * U, t: 0, life: 0.45 + Math.random() * 0.4, c: colors[i % colors.length], r: (1.5 + Math.random() * 2) * U });
  }
}
function puff(x, y, n = 3, dark = 0.35, size = 1) {
  for (let i = 0; i < n; i++) fx.smoke.push({ x: x + (Math.random() - 0.5) * 20 * U, y: y + (Math.random() - 0.5) * 10 * U, r: (8 + Math.random() * 8) * U * size, vr: (18 + Math.random() * 14) * U * size, vy: -(14 + Math.random() * 16) * U, vx: (Math.random() - 0.3) * 14 * U, t: 0, life: 0.9 + Math.random() * 0.6, d: dark });
}
function boom(x, y, r, shake = 0) {
  fx.booms.push({ x, y, r: r * U, t: 0, life: 0.38 });
  puff(x, y, Math.round(r / 10) + 2, 0.4, r / 30);
  burst(x, y, ['#fff2a0', '#ffb040', '#ff6a20', '#5a4a3a'], Math.round(r / 2), r / 30);
  if (shake) { shakeT = 0.3; shakeA = Math.max(shakeA, shake); }
}
function muzzle(x, y, s = 1, dir = 1) { fx.flashes.push({ x, y, s: s * U, t: 0, life: 0.07, dir }); }
function tracer(x1, y1, x2, y2, w = 2, c = '#ffe68a', delay = 0) { fx.tracers.push({ x1, y1, x2, y2, w: w * U, c, t: -delay, life: 0.1 }); }
function shell(x0, y0, x1, y1, o = {}) { fx.shells.push({ x0, y0, x1, y1, t: -(o.delay || 0), dur: o.dur || 0.5, h: (o.h ?? 80) * U, im: o.im, size: o.size || 1, hit: o.hit }); }
function coinsTo(x, y, n) {
  const r = $('goldI').getBoundingClientRect();
  for (let i = 0; i < n; i++) fx.coins.push({ x, y, tx: r.left + r.width / 2, ty: r.top + r.height / 2, t: -i * 0.06, vx: (Math.random() - 0.5) * 180, vy: -140 - Math.random() * 90 });
}

function heroFire() {
  const kind = UNIT_KIND[V.class || 'novice'];
  const [mx, my] = POS.muzzle;
  recoil = 1;
  if (kind === 'art') {
    muzzle(mx, my, 1.4); puff(mx, my, 2, 0.15, 0.6); tone(110, 0.16, 'sawtooth', 0.03, -50);
    shell(mx, my, POS.mx, POS.my + 10 * U, { dur: 0.55, h: 90, hit: () => { boom(POS.mx, POS.my + 10 * U, 26, 3); hitMob(); } });
  } else if (kind === 'tnk') {
    muzzle(mx, my, 1.8); puff(mx, my, 3, 0.2, 0.8); tone(80, 0.2, 'sawtooth', 0.04, -40);
    tracer(mx, my, POS.mx, POS.my, 4, '#ffd060');
    boom(POS.mx, POS.my, 22, 2); hitMob();
  } else {
    for (let i = 0; i < 3; i++) {
      const dy = (Math.random() - 0.5) * 14 * U;
      tracer(mx, my, POS.mx - 10 * U, POS.my + dy, 1.6, '#fff0a0', i * 0.07);
    }
    muzzle(mx, my, 1);
    hitMob();
  }
}
function hitMob() {
  mobFlash = 0.12;
  SFX.hit();
  burst(POS.mx - 6 * U, POS.my, ['#ffffff', '#ffe08a', '#ffb040'], 5, 0.6);
  if (dmgAcc >= 1) num(fmt(dmgAcc), POS.mx + (Math.random() * 30 - 15) * U, POS.mobTop - 4 * U, '#ffffff');
  dmgAcc = 0;
}

function step(dt) {
  if (!V) return;
  clock += dt;
  const f = V.fight;
  const BW = battleW();
  const gy = groundY();
  POS.gy = gy;
  const cls = V.class || 'novice';
  const ukind = UNIT_KIND[cls];
  const boss = V.boss;
  const mkind = MOB_KIND[V.mob - 1] || 'inf';
  const mobIm = ART['mob_' + V.region + '_' + V.mob];
  if (V.region !== lastRegion) { oldRegion = lastRegion; lastRegion = V.region; regionFade = oldRegion ? 1 : 0; }
  regionFade = Math.max(0, regionFade - dt * 1.2);
  enterT += dt;
  const enter = Math.min(1, enterT / 0.7);
  const walking = enter < 1;
  if (walking) cam += dt * 160 * U;
  const fighting = !walking && f.walk <= 0 && f.hp > 0;
  if (fighting) {
    nextAtk -= dt;
    if (nextAtk <= 0) { nextAtk = 1 / Math.max(0.2, V.aspd); heroFire(); }
    nextMobAtk -= dt;
    if (nextMobAtk <= 0 && mobAtkT < 0) { mobAtkT = 0; nextMobAtk = boss ? 0.9 : 1.3; }
  }
  recoil = Math.max(0, recoil - dt * 8);
  petRecoil = Math.max(0, petRecoil - dt * 6);
  let lunge = 0;
  if (mobAtkT >= 0) {
    const b = mobAtkT;
    mobAtkT += dt;
    lunge = Math.sin(Math.min(1, mobAtkT / 0.3) * Math.PI) * 6 * U;
    if (b < 0.15 && mobAtkT >= 0.15) {
      const [ex, ey] = POS.emuzzle;
      muzzle(ex, ey, mkind === 'inf' ? 1 : 1.6, -1);
      if (mkind === 'art' || mkind === 'boss') shell(ex, ey, POS.hx, POS.hy, { dur: 0.45, h: 70, hit: () => { boom(POS.hx, POS.hy + 8 * U, 18, 1.5); } });
      else tracer(ex, ey, POS.hx + 10 * U, POS.hy, mkind === 'tnk' ? 3.5 : 1.6, '#ffb0a0');
      if (heroDmgAcc >= 1) { num('-' + fmt(heroDmgAcc), POS.hx, POS.hy - 50 * U, '#ff7a6a'); heroFlash = 0.14; SFX.hurt(); }
      heroDmgAcc = 0;
    }
    if (mobAtkT > 0.3) mobAtkT = -1;
  }
  mobFlash = Math.max(0, mobFlash - dt);
  heroFlash = Math.max(0, heroFlash - dt);
  showHp += ((f.max ? f.hp / f.max : 0) - showHp) * Math.min(1, dt * 10);
  showHeroHp += ((f.heroMax ? f.heroHp / f.heroMax : 0) - showHeroHp) * Math.min(1, dt * 10);
  shakeT = Math.max(0, shakeT - dt);
  if (shakeT <= 0) shakeA = 0;

  // ---------- desenho
  const sx = shakeT > 0 ? (Math.random() - 0.5) * shakeA * 2 * U : 0, sy = shakeT > 0 ? (Math.random() - 0.5) * shakeA * 2 * U : 0;
  g.setTransform(DPR, 0, 0, DPR, sx * DPR, sy * DPR);
  if (regionFade > 0 && oldRegion) { drawBg(oldRegion, 1); drawBg(V.region, 1 - regionFade); } else drawBg(V.region, 1);
  const bob = (k, a = 1.5) => Math.sin(clock * k) * a * U;
  const march = walking ? Math.abs(Math.sin(clock * 11)) * 3 * U : 0;
  // veículo (fica atrás) e atira de vez em quando
  const petIm = V.petEq ? ART['pet_' + V.petEq] : null;
  if (petIm) {
    petT += dt;
    const r = sprite(petIm, BW * 0.07 + 10 * U - petRecoil * 5 * U, gy - 22 * U - march * 0.5 + bob(9, 0.4), 150 * U, 104 * U);
    POS.pmuzzle = [r.x + r.w * 0.96, r.y + r.h * 0.34];
    if (fighting && petT > 1.1) {
      petT = 0; petRecoil = 1;
      muzzle(POS.pmuzzle[0], POS.pmuzzle[1], 1.2);
      tracer(POS.pmuzzle[0], POS.pmuzzle[1], POS.mx, POS.my - 6 * U, 2.5, '#ffd27a');
      burst(POS.mx, POS.my, ['#ffe08a', '#ffffff'], 4, 0.5);
    }
  }
  // comandante
  const cmIm = ART['cmdr_' + (V.cmdrEq || 'pershing')];
  const cr = sprite(cmIm, BW * 0.19, gy - 6 * U - march, 112 * U, 158 * U, { flash: heroFlash > 0.06 });
  if (cr) { POS.cmx = cr.x + cr.w / 2; POS.cmy = cr.y + cr.h * 0.4; }
  // tropa da sua especialidade
  const uIm = ART['unit_' + cls];
  const uw = ukind === 'inf' ? 120 : 180, uh = ukind === 'inf' ? 130 : 112;
  const ur = sprite(uIm, BW * 0.335 - recoil * 6 * U, gy + 2 * U - march + (ukind === 'tnk' ? bob(30, 0.4) : bob(2.2, 0.8)), uw * U, uh * U, { flash: heroFlash > 0.06 });
  if (ur) {
    POS.hx = ur.x + ur.w / 2; POS.hy = ur.y + ur.h * 0.5;
    POS.muzzle = ukind === 'inf' ? [ur.x + ur.w * 0.86, ur.y + ur.h * 0.4] : ukind === 'art' ? [ur.x + ur.w * 0.98, ur.y + ur.h * 0.36] : [ur.x + ur.w * 0.98, ur.y + ur.h * 0.37];
  }
  if (V.haste && Math.random() < dt * 26) fx.parts.push({ x: POS.hx + (Math.random() - 0.5) * 60 * U, y: gy, vx: -60 * U, vy: -40 * U - Math.random() * 30 * U, t: 0, life: 0.4, c: Math.random() < 0.5 ? '#ff8a3a' : '#ffd45a', r: 2 * U });
  if (fx.sparkle > 0) {
    fx.sparkle -= dt;
    for (let i = 0; i < 2; i++) fx.parts.push({ x: POS.cmx + (Math.random() - 0.5) * 60 * U, y: POS.cmy + (Math.random() - 0.3) * 70 * U, vx: 0, vy: -50 * U, t: 0, life: 0.6, c: i % 2 ? '#fff08a' : '#ffffff', r: 2.2 * U, star: true });
  }
  // inimigos: esquadrão rival (o da frente leva os tiros) ou o Chefe
  const enterX = (1 - enter) * (1 - enter) * 260 * U;
  const ecx = BW * (boss ? 0.74 : 0.7) + enterX - lunge;
  if (mobIm && f.hp > 0) {
    const mw = boss ? 320 : mkind === 'inf' ? 120 : 180, mh = boss ? 200 : mkind === 'inf' ? 130 : 116;
    if (!boss) {
      const back = mkind === 'inf' ? [[72, -22, 0.8], [130, -8, 0.74]] : [[100, -24, 0.78]];
      for (const [dx, dy, k] of back) sprite(mobIm, ecx + dx * U, gy + dy * U + bob(2.4 + k, 0.8), mw * U * k, mh * U * k, { alpha: 0.96 });
    }
    const er = sprite(mobIm, ecx + (mobFlash > 0 ? 3 * U : 0), gy + (boss ? 6 : 2) * U + (mkind === 'tnk' || boss ? bob(28, 0.4) : bob(2.6, 0.8)), mw * U, mh * U, { flash: mobFlash > 0.06 });
    POS.mx = er.x + er.w * (boss ? 0.42 : 0.4); POS.my = er.y + er.h * 0.52; POS.mobTop = er.y; POS.ecx = ecx;
    POS.emuzzle = [er.x + er.w * 0.06, er.y + er.h * (mkind === 'inf' ? 0.42 : 0.36)];
    if (!walking) {
      const bw = (boss ? 170 : 86) * U;
      bar(er.x + er.w / 2 - bw / 2, er.y - 10 * U, bw, showHp, boss ? '#ff4a3a' : '#f0b030', boss ? 8 * U : 5 * U);
    }
  }
  if (dying) {
    dying.t += dt;
    const k = dying.t / 0.6;
    if (k < 1 && dying.im) {
      sprite(dying.im, dying.x, gy + k * 18 * U, dying.w, dying.h, { alpha: (1 - k) * 0.9, shadow: false });
    } else dying = null;
  }
  // projéteis de artilharia e granadas
  for (const s of fx.shells) {
    s.t += dt;
    if (s.t < 0) continue;
    const k = Math.min(1, s.t / s.dur);
    const x = s.x0 + (s.x1 - s.x0) * k, y = s.y0 + (s.y1 - s.y0) * k - Math.sin(k * Math.PI) * s.h;
    if (s.im && ART[s.im]) {
      g.save(); g.translate(x, y); g.rotate(s.t * 9); const z = 34 * U * s.size; g.drawImage(ART[s.im], -z / 2, -z / 2, z, z); g.restore();
    } else {
      g.fillStyle = '#2a241c'; g.beginPath(); g.ellipse(x, y, 5 * U * s.size, 3.5 * U * s.size, k * 2 - 1, 0, 7); g.fill();
      if (Math.random() < 0.5) fx.smoke.push({ x, y, r: 3 * U, vr: 10 * U, vy: -4 * U, vx: 0, t: 0, life: 0.45, d: 0.12 });
    }
    if (k >= 1 && !s.done) { s.done = true; if (s.hit) s.hit(); }
  }
  fx.shells = fx.shells.filter((s) => !s.done);
  // aviões do Apoio Aéreo
  for (const p of fx.planes) {
    p.t += dt;
    const k = p.t / 1.6;
    const x = -120 * U + (BW + 240 * U) * k, y = H * 0.18 + Math.sin(k * 6) * 4 * U;
    if (ART.skill_stars) g.drawImage(ART.skill_stars, x - 50 * U, y - 34 * U, 100 * U, 68 * U);
    for (const b of p.bombs) if (!b.done && x >= b.at) { b.done = true; shell(x, y + 10 * U, b.at + 30 * U, POS.my + 14 * U, { dur: 0.42, h: -10, size: 1.2, hit: b.hit }); }
  }
  fx.planes = fx.planes.filter((p) => p.t < 1.6);
  // rastros de bala
  g.lineCap = 'round';
  for (const t of fx.tracers) {
    t.t += dt;
    if (t.t < 0) continue;
    const k = t.t / t.life;
    const hx = t.x1 + (t.x2 - t.x1) * Math.min(1, k * 1.6), hy = t.y1 + (t.y2 - t.y1) * Math.min(1, k * 1.6);
    const tx = t.x1 + (t.x2 - t.x1) * Math.max(0, k * 1.6 - 0.5), ty = t.y1 + (t.y2 - t.y1) * Math.max(0, k * 1.6 - 0.5);
    g.strokeStyle = t.c; g.globalAlpha = Math.max(0, 1 - k * 0.6); g.lineWidth = t.w;
    g.beginPath(); g.moveTo(tx, ty); g.lineTo(hx, hy); g.stroke();
  }
  g.globalAlpha = 1;
  fx.tracers = fx.tracers.filter((t) => t.t < t.life);
  // fumaça, explosões, faíscas e clarões
  for (const s of fx.smoke) {
    s.t += dt; s.r += s.vr * dt; s.y += s.vy * dt; s.x += s.vx * dt;
    const a = Math.max(0, 1 - s.t / s.life) * 0.55;
    const c = Math.round(80 + (1 - s.d) * 120);
    g.fillStyle = `rgba(${c},${c - 4},${c - 10},${a})`;
    g.beginPath(); g.arc(s.x, s.y, s.r, 0, 7); g.fill();
  }
  fx.smoke = fx.smoke.filter((s) => s.t < s.life);
  if (fx.smoke.length > 90) fx.smoke.splice(0, fx.smoke.length - 90);
  for (const b of fx.booms) {
    b.t += dt;
    const k = b.t / b.life;
    const r = b.r * (0.4 + k * 0.8);
    const gr = g.createRadialGradient(b.x, b.y, 0, b.x, b.y, r);
    gr.addColorStop(0, `rgba(255,255,230,${1 - k})`);
    gr.addColorStop(0.35, `rgba(255,200,80,${(1 - k) * 0.95})`);
    gr.addColorStop(0.7, `rgba(255,90,30,${(1 - k) * 0.7})`);
    gr.addColorStop(1, 'rgba(120,40,10,0)');
    g.fillStyle = gr; g.beginPath(); g.arc(b.x, b.y, r, 0, 7); g.fill();
  }
  fx.booms = fx.booms.filter((b) => b.t < b.life);
  for (const p of fx.parts) {
    p.t += dt; p.x += p.vx * dt; p.y += p.vy * dt; p.vy += 260 * U * dt;
    g.globalAlpha = Math.max(0, 1 - p.t / p.life);
    g.fillStyle = p.c;
    if (p.star) { g.fillRect(p.x - p.r, p.y - p.r * 0.3, p.r * 2, p.r * 0.6); g.fillRect(p.x - p.r * 0.3, p.y - p.r, p.r * 0.6, p.r * 2); }
    else { g.beginPath(); g.arc(p.x, p.y, p.r, 0, 7); g.fill(); }
  }
  g.globalAlpha = 1;
  fx.parts = fx.parts.filter((p) => p.t < p.life);
  if (fx.parts.length > 260) fx.parts.splice(0, fx.parts.length - 260);
  for (const m of fx.flashes) {
    m.t += dt;
    const k = m.t / m.life, r = 16 * m.s * (0.6 + k);
    const gr = g.createRadialGradient(m.x, m.y, 0, m.x, m.y, r);
    gr.addColorStop(0, 'rgba(255,255,220,1)'); gr.addColorStop(0.4, 'rgba(255,210,90,.9)'); gr.addColorStop(1, 'rgba(255,120,30,0)');
    g.fillStyle = gr; g.beginPath(); g.ellipse(m.x + m.dir * r * 0.4, m.y, r * 1.3, r * 0.7, 0, 0, 7); g.fill();
  }
  fx.flashes = fx.flashes.filter((m) => m.t < m.life);
  if (V.shield) {
    const a = 0.3 + Math.sin(clock * 6) * 0.08;
    const cx = (POS.cmx + POS.hx) / 2, rx = (POS.hx - POS.cmx) / 2 + 70 * U;
    const gr = g.createRadialGradient(cx, gy - 40 * U, 10, cx, gy - 40 * U, rx);
    gr.addColorStop(0, 'rgba(140,220,255,0)'); gr.addColorStop(0.8, `rgba(140,220,255,${a * 0.5})`); gr.addColorStop(1, `rgba(200,240,255,${a + 0.2})`);
    g.fillStyle = gr; g.beginPath(); g.ellipse(cx, gy - 40 * U, rx, 90 * U, 0, Math.PI, 0); g.lineTo(cx + rx, gy); g.lineTo(cx - rx, gy); g.fill();
  }
  for (const p of fx.pops) {
    p.t += dt;
    const k = p.t / 1.1, z = 64 * U * Math.min(1, p.t / 0.15) * (1 + 0.1 * Math.sin(p.t * 12));
    if (ART[p.im]) { g.globalAlpha = Math.max(0, 1 - Math.max(0, k - 0.6) / 0.4); g.drawImage(ART[p.im], p.x - z / 2, p.y - z / 2 - k * 30 * U, z, z); g.globalAlpha = 1; }
  }
  fx.pops = fx.pops.filter((p) => p.t < 1.1);
  if (ur) bar(ur.x + ur.w / 2 - 36 * U, Math.min(ur.y, cr ? cr.y + 10 * U : ur.y) - 12 * U, 72 * U, showHeroHp, '#6ad04a', 5 * U);
  chestOpenT = Math.max(0, chestOpenT - dt);

  // ---------- textos e moedas (tela cheia, sem tremor)
  fg.setTransform(DPR, 0, 0, DPR, 0, 0);
  fg.clearRect(0, 0, W, H);
  fg.textAlign = 'center';
  fg.lineJoin = 'round';
  if (boss && f.hp > 0 && !walking && V.mobName) {
    fg.font = `900 ${Math.round(13 * U + 2)}px "Trebuchet MS", system-ui, sans-serif`;
    fg.lineWidth = 4; fg.strokeStyle = '#1a120a'; fg.strokeText(V.mobName, POS.mx + 20 * U, POS.mobTop - 18 * U);
    fg.fillStyle = '#ffb0a0'; fg.fillText(V.mobName, POS.mx + 20 * U, POS.mobTop - 18 * U);
  }
  for (const n of fx.nums) {
    n.t += dt; n.y += n.vy * dt; n.vy += 100 * dt;
    const s = (n.big ? 28 : 20) * Math.max(0.85, U);
    fg.font = `900 ${Math.round(s * (n.t < 0.1 ? 1.3 : 1))}px "Trebuchet MS", system-ui, sans-serif`;
    fg.globalAlpha = Math.max(0, 1 - Math.max(0, n.t - 0.55) / 0.4);
    fg.lineWidth = 5; fg.strokeStyle = '#1a120a'; fg.strokeText(n.text, n.x, n.y);
    fg.fillStyle = n.color; fg.fillText(n.text, n.x, n.y);
  }
  fg.globalAlpha = 1;
  fx.nums = fx.nums.filter((n) => n.t < 0.95);
  const coin = ART.icon_gold;
  for (const c of fx.coins) {
    c.t += dt;
    if (c.t < 0) continue;
    if (c.t < 0.35) { c.x += c.vx * dt; c.y += c.vy * dt; c.vy += 640 * dt; }
    else { const k = Math.min(1, dt * 9); c.x += (c.tx - c.x) * k; c.y += (c.ty - c.y) * k; }
    if (coin) fg.drawImage(coin, c.x - 13, c.y - 13, 26, 26);
    if (Math.abs(c.x - c.tx) < 10 && Math.abs(c.y - c.ty) < 10 && c.t > 0.35) c.done = true;
  }
  if (fx.coins.some((c) => c.done)) { SFX.coin(); const p = $('goldI').parentElement; p.style.transform = 'scale(1.15)'; setTimeout(() => (p.style.transform = ''), 120); }
  fx.coins = fx.coins.filter((c) => !c.done && c.t < 2);
}

// Ordens usadas na batalha
function castFx(c) {
  const sk = V.skills.find((x) => x.id === c.id);
  if (!sk) return;
  num(sk.name + '!', POS.hx, POS.hy - 80 * U, '#9ad8ff');
  tone(523, 0.08, 'triangle', 0.05); setTimeout(() => tone(784, 0.12, 'triangle', 0.05), 70);
  const big = () => { if (c.v) num(fmt(c.v), POS.mx, POS.mobTop - 10 * U, '#ffa040', true); mobFlash = 0.15; };
  if (c.id === 'spin') {
    const [mx, my] = POS.muzzle;
    for (let i = 0; i < 9; i++) {
      const dy = (Math.random() - 0.5) * 30 * U;
      tracer(mx, my, POS.mx, POS.my + dy, 2, '#fff2a0', i * 0.06);
      setTimeout(() => { muzzle(POS.muzzle[0], POS.muzzle[1], 1.1); burst(POS.mx, POS.my + dy, ['#ffffff', '#ffd27a'], 3, 0.5); SFX.hit(); }, i * 60);
    }
    setTimeout(big, 520);
  } else if (c.id === 'acorn') {
    shell(POS.hx, POS.hy - 20 * U, POS.mx, POS.my + 10 * U, { dur: 0.6, h: 120, im: 'skill_acorn', size: 1, hit: () => { boom(POS.mx, POS.my + 6 * U, 60, 6); tone(70, 0.35, 'sawtooth', 0.05, -30); big(); } });
  } else if (c.id === 'stars') {
    const at = [POS.mx - 60 * U, POS.mx - 10 * U, POS.mx + 40 * U];
    fx.planes.push({ t: 0, bombs: at.map((x, i) => ({ at: x - 120 * U, hit: () => { boom(x, POS.my + 14 * U, 46, 5); tone(70, 0.3, 'sawtooth', 0.05, -30); if (i === 2) big(); } })) });
    tone(220, 0.9, 'sawtooth', 0.02, 120);
  } else if (sk.kind === 'dmg') {
    shell(POS.hx, POS.hy, POS.mx, POS.my, { dur: 0.5, h: 100, im: 'skill_' + c.id, hit: () => { boom(POS.mx, POS.my, 40, 3); big(); } });
  } else if (sk.kind === 'heal') {
    fx.pops.push({ im: 'skill_heal', x: POS.cmx, y: POS.cmy - 40 * U, t: 0 });
    burst(POS.hx, POS.hy, ['#8af06a', '#ffffff', '#c8f88a'], 22);
    num('Cura!', POS.hx, POS.hy - 60 * U, '#8af06a', true);
  } else if (sk.kind === 'haste') {
    fx.pops.push({ im: 'skill_fury', x: POS.cmx, y: POS.cmy - 40 * U, t: 0 });
    burst(POS.hx, POS.hy, ['#ff8a3a', '#ffd45a'], 18);
  } else {
    fx.pops.push({ im: 'skill_shell', x: POS.hx, y: POS.hy - 60 * U, t: 0 });
    burst(POS.hx, POS.hy, ['#9af0ff', '#ffffff'], 18);
  }
}

// diferença entre dois estados → efeitos (dano, derrota do rival, moedas)
function diffFx() {
  if (V && V.casts) {
    const top = V.casts.reduce((m, c) => Math.max(m, c.n), 0);
    if (lastCast < 0 || top < lastCast) lastCast = top;
    castSum = 0;
    for (const c of V.casts) if (c.n > lastCast) { castFx(c); castSum += c.v || 0; }
    lastCast = top;
  }
  if (!prev || !V) return;
  if (V.kills > prev.kills) {
    dmgAcc += Math.max(0, prev.fight.hp - castSum);
    if (dmgAcc >= 1) num(fmt(dmgAcc), POS.mx, POS.mobTop - 4 * U, '#ffffff');
    dmgAcc = 0;
    const im = ART['mob_' + prev.region + '_' + prev.mob];
    const bossK = prev.boss;
    const mk = MOB_KIND[prev.mob - 1] || 'inf';
    dying = { im, x: POS.ecx || POS.mx, t: 0, w: (bossK ? 320 : mk === 'inf' ? 120 : 180) * U, h: (bossK ? 200 : mk === 'inf' ? 130 : 116) * U };
    boom(POS.mx, POS.my, bossK ? 90 : mk === 'inf' ? 30 : 46, bossK ? 9 : 2);
    if (bossK) { setTimeout(() => boom(POS.mx - 50 * U, POS.my + 10 * U, 60, 6), 150); setTimeout(() => boom(POS.mx + 50 * U, POS.my - 10 * U, 60, 6), 300); }
    const gain = V.gold - prev.gold;
    if (gain > 0) { coinsTo(POS.mx, POS.my, bossK ? 10 : 3); num('+' + fmt(gain), POS.mx, POS.mobTop - 30 * U, '#ffe060', true); }
    if (V.seeds > prev.seeds) num('+' + (V.seeds - prev.seeds) + ' Requisiç' + (V.seeds - prev.seeds > 1 ? 'ões' : 'ão'), POS.mx, POS.mobTop - 56 * U, '#c8f88a');
    enterT = 0; nextAtk = 0.3; nextMobAtk = 0.9; mobAtkT = -1; heroDmgAcc = 0; showHp = 1;
  } else if (V.stage !== prev.stage) {
    enterT = 0; dmgAcc = 0; heroDmgAcc = 0; showHp = 1;
    if (V.blocked && !prev.blocked) heroFlash = 0.5;
  } else {
    dmgAcc += Math.max(0, prev.fight.hp - V.fight.hp - castSum);
    heroDmgAcc += Math.max(0, prev.fight.heroHp - V.fight.heroHp);
  }
}

// ---------------------------------------------------------------- partida
let last = performance.now();
function frame(t) {
  const dt = Math.min(0.1, (t - last) / 1000);
  last = t;
  try { step(dt); } catch (e) { console.error(e); }
  requestAnimationFrame(frame);
}

(async () => {
  try {
    resize();
    $('loadT').textContent = 'Carregando a arte…';
    await loadArt();
    $('loadT').textContent = 'Preparando o motor…';
    call = await startLuau();
    ST = JSON.parse(call('static', ''));
    let saved = '';
    try { saved = localStorage.getItem(SAVE_KEY) || ''; } catch (e) {}
    apply(JSON.parse(call('start', JSON.stringify({ now: now(), save: saved }))));
    $('goldI').src = 'art/icon_gold.png'; $('seedI').src = 'art/icon_seed.png'; $('seedI2').src = 'art/icon_seed.png'; $('pwI').src = 'art/icon_power.png'; $('gemI').src = 'art/icon_gem.png';
    $('load').remove();
    if (V.offline) showOffline();
    else if (!V.needStarter) banner('7x Kingdom', 'Toque na Caixa de Suprimentos para ganhar equipamentos');
    setInterval(() => {
      if (document.hidden) return;
      apply(JSON.parse(call('tick', String(now()))));
      diffFx();
      autoT += 0.25;
      if (autoT >= 1) { autoT = 0; autoStep(); }
    }, 250);
    setInterval(save, 5000);
    addEventListener('pagehide', save);
    let hiddenAt = 0;
    document.addEventListener('visibilitychange', () => {
      if (document.hidden) { save(); hiddenAt = now(); return; }
      // voltou depois de um tempo: conta como ganho offline (o relógio da batalha só simula 5 s por vez)
      if (hiddenAt && now() - hiddenAt > 60) { save(); prev = null; apply(JSON.parse(call('start', JSON.stringify({ now: now(), save: call('save', '') })))); if (V.offline) showOffline(); }
    });
    requestAnimationFrame(frame);
  } catch (e) {
    $('loadT').textContent = 'Erro: ' + (e.message || e);
    console.error(e);
  }
})();
