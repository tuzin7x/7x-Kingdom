// Hamster Herói — versão web. A lógica é o Luau do jogo (src/shared) rodando em WebAssembly;
// aqui só desenhamos a batalha em pixel art e a interface.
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
const SLOT_NOUN = { weapon: ['Espada', 'f'], helm: ['Elmo', 'm'], armor: ['Armadura', 'f'], gloves: ['Luvas', 'fp'], boots: ['Botas', 'fp'], neck: ['Colar', 'm'], ring: ['Anel', 'm'], belt: ['Cinto', 'm'] };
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
  if (/^Nível \d+!$/.test(text)) { banner(text, 'Seu herói ficou mais forte'); SFX.up(); }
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
function img(name, cls = 'px') { const i = el('img', cls); i.src = 'art/' + name + '.png'; i.alt = ''; return i; }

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
  if (V.seeds < 1) { toast('Sem Sementes: derrote monstros para ganhar mais', 'bad'); return; }
  const err = act('open');
  if (err) return;
  SFX.chest();
  chestOpenT = 0.5;
  showPending();
}

// ---------- painel lateral
let tab = 'hero', paneKey = '';
document.querySelectorAll('#tabs button').forEach((b) => (b.onclick = () => {
  SFX.click();
  tab = b.dataset.t;
  document.querySelectorAll('#tabs button').forEach((x) => x.classList.toggle('on', x === b));
  paneKey = '';
  renderPane();
}));

function renderPane() {
  let key = tab;
  if (tab === 'hero') key += JSON.stringify(V.eq) + V.lvl + V.class + V.power;
  if (tab === 'chest') key += V.chest.lvl + ':' + V.chest.upEnd + ':' + (V.gold >= V.chest.cost) + ':' + (V.chest.upEnd ? Math.ceil(V.chest.upEnd - V.now) : 0);
  if (tab === 'train') key += JSON.stringify(V.train) + ':' + V.train.map((x) => V.gold >= x.cost).join();
  if (tab === 'info') key += V.best + ':' + V.kills + ':' + V.opened + JSON.stringify(V.dungeons);
  if (tab === 'powers') key += powKind + V.gems + JSON.stringify(V.skills) + JSON.stringify(V.pets);
  if (key === paneKey) return;
  paneKey = key;
  const p = $('pane');
  p.innerHTML = '';
  if (tab === 'hero') heroPane(p);
  else if (tab === 'chest') chestPane(p);
  else if (tab === 'train') trainPane(p);
  else if (tab === 'powers') powersPane(p);
  else infoPane(p);
}

function heroPane(p) {
  const g = el('div', 'slots');
  for (const s of ST.slots) {
    const it = V.eq[s.id];
    const d = el('button', 'slot');
    if (it) {
      d.style.borderColor = ST.rarity[it.r - 1].color;
      d.appendChild(img('icon_' + s.id + '_' + it.r));
      d.appendChild(el('span', 'il ol', 'Nv' + it.ilvl));
      d.onclick = () => openModal((c) => { c.appendChild(el('h2', 'ol', s.name)); c.appendChild(itemCard(it, 'Equipado')); });
    } else {
      d.appendChild(img('icon_' + s.id + '_1', 'px ph'));
      d.onclick = () => toast(s.name + ': abra o Baú para conseguir uma peça');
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
  const cl = el('div', 'cls', c ? 'Classe: ' + c.icon + ' ' + c.name + ' (' + c.text + ')' : (V.lvl >= V.classLvl ? '' : 'Classe: libera no nível ' + V.classLvl));
  p.appendChild(cl);
  if (!c && V.lvl >= V.classLvl) {
    const b = el('button', 'btn', 'Escolher classe');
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
  hd.appendChild(el('div', 'ol', 'Baú nível ' + c.lvl + (c.lvl >= c.max ? ' (máximo)' : '')));
  p.appendChild(hd);
  p.appendChild(el('div', 'note', 'Chances de cada raridade ao abrir o Baú:'));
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
    b.onclick = () => { if (!act('chestUp')) { SFX.coin(); toast('Baú melhorando!', 'good'); } };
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
  p.appendChild(el('div', 'cls', 'Masmorras (chaves renovam todo dia):'));
  for (const d of V.dungeons) {
    const r = el('div', 'tr dg');
    const ic = img(d.mob); ic.style.width = '40px'; ic.style.height = '40px'; if (!d.open) ic.style.filter = 'grayscale(1) brightness(.5)';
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
    const h = el('div', 'fighter'); const hi = img('hero_' + (V.class || 'novice') + '_idle0'); h.appendChild(hi);
    const hb = el('div', 'bar'); const hf = el('i'); hb.appendChild(hf); h.appendChild(hb);
    if (V.petEq) { const pi = img('pet_' + V.petEq, 'px pet'); h.appendChild(pi); }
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
      const msg = el('div', 'cmp ol ' + (res.win ? 'up' : 'down'), res.win ? 'Vitória em ' + Math.ceil(res.t) + 's!' : (res.hero[res.hero.length - 1] <= 0 ? 'Seu herói caiu.' : 'O tempo acabou.'));
      end.appendChild(msg);
      if (res.win) { end.appendChild(rewardRow(res.reward)); SFX.up(); fx.sparkle = 0.8; mi.style.opacity = 0.25; }
      else { end.appendChild(el('div', 'note', 'Nenhuma chave foi gasta. Fique mais forte (Treino, Baú, Poderes) e tente de novo.')); SFX.hurt(); }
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
    ['Região', V.regionName], ['Fase atual', V.zone], ['Melhor fase', String(V.best)], ['Monstros derrotados', fmt(V.kills)],
    ['Chefes derrotados', fmt(V.bosses)], ['Baús abertos', fmt(V.opened)],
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
  p.appendChild(el('div', 'note', 'Fechou o jogo? Seu herói continua lutando por até 8 horas.'));
}

// ---------- Poderes: habilidades e mascotes (invocação com gemas)
let powKind = 'skill';
const powArt = (kind, id) => (kind === 'skill' ? 'skill_' : 'pet_') + id;
const listOf = (kind) => (kind === 'skill' ? V.skills : V.pets);
const lvlTxt = (kind, e) => {
  const per = kind === 'skill' ? ST.skillLvl : ST.petLvl;
  return 'Nível ' + e.lvl + (e.lvl > 1 ? ' · efeito +' + pct(per * (e.lvl - 1)) : '');
};
function powTile(kind, e, onclick) {
  const b = el('button', 'pt' + (e.owned ? '' : ' no'));
  b.style.borderColor = e.owned ? ST.rarity[e.r - 1].color : '#3a2e4c';
  b.appendChild(img(powArt(kind, e.id)));
  if (e.owned) {
    b.appendChild(el('span', 'lv ol', 'Nv' + e.lvl));
    if (e.eq) b.appendChild(el('span', 'eqm ol', kind === 'skill' ? '✔' + e.eq : '✔'));
    const cp = el('div', 'cp' + (e.copies >= e.need ? ' full' : ''));
    const i = el('i'); i.style.width = Math.min(100, (e.copies / e.need) * 100) + '%'; cp.appendChild(i); b.appendChild(cp);
    if (e.copies >= e.need) b.appendChild(el('span', 'bang ol', '▲'));
  }
  if (onclick) b.onclick = onclick;
  return b;
}
function powersPane(p) {
  const seg = el('div', 'seg');
  for (const [k, n] of [['skill', 'Habilidades'], ['pet', 'Mascotes']]) {
    const b = el('button', powKind === k ? 'on' : '', n);
    b.onclick = () => { SFX.click(); powKind = k; paneKey = ''; renderPane(); };
    seg.appendChild(b);
  }
  p.appendChild(seg);
  const kind = powKind;
  const sum = el('div', 'sum');
  for (const n of [1, 10]) {
    const cost = V.summonCost[kind] * n;
    const b = el('button', 'btn' + (V.gems >= cost ? ' blue' : ''));
    b.appendChild(el('span', '', 'Invocar ×' + n + ' '));
    b.appendChild(img('icon_gem'));
    b.appendChild(el('span', '', fmt(cost)));
    if (V.gems < cost) b.disabled = true;
    b.onclick = () => summon(kind, n);
    sum.appendChild(b);
  }
  p.appendChild(sum);
  const l = el('button', 'link', 'Ver as chances da invocação');
  l.onclick = () => showSummonOdds(kind);
  p.appendChild(l);
  const grid = el('div', 'grid');
  for (const e of listOf(kind)) grid.appendChild(powTile(kind, e, () => { SFX.click(); showPower(kind, e.id); }));
  p.appendChild(grid);
  p.appendChild(el('div', 'note', kind === 'skill'
    ? 'Equipe até ' + ST.skillSlots + ' habilidades: o herói usa sozinho quando a recarga termina. Cópias repetidas sobem o nível.'
    : 'O mascote dá um bônus e ataca junto com o herói. Cópias repetidas sobem o nível.'));
  p.appendChild(el('div', 'note', 'Ganhe Gemas vencendo Chefes (+' + ST.gemsBoss + '), batendo seu recorde de fase (+' + ST.gemsRecord + ') e no Cofre de Cristal (aba Jornada).'));
}
function summon(kind, n) {
  const err = act('summon', { kind, n });
  if (err) return;
  SFX.chest();
  const ls = V.lastSummon;
  if (!ls) return;
  modalKind = 'summon';
  openModal((card) => {
    card.appendChild(el('h2', 'ol', n > 1 ? 'Invocação ×' + n : 'Invocação'));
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
    card.appendChild(el('h2', 'ol', 'Chances da invocação'));
    const t = el('table', 'odds');
    const h = el('tr');
    ['Raridade', 'Chance', kind === 'skill' ? 'Habilidade' : 'Mascote'].forEach((x) => h.appendChild(el('th', '', x)));
    t.appendChild(h);
    ST.rarity.forEach((r, i) => {
      const tr = el('tr');
      const n = el('td', 'ol', r.name); n.style.color = r.color; tr.appendChild(n);
      tr.appendChild(el('td', '', String(V.summonOdds[i]).replace('.', ',') + '%'));
      tr.appendChild(el('td', '', listOf(kind).filter((e) => e.r === i + 1).map((e) => e.name).join(', ')));
      t.appendChild(tr);
    });
    card.appendChild(t);
    card.appendChild(el('div', 'note', 'Cada invocação sorteia a raridade com essas chances. Repetidos viram cópias para subir o nível.'));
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
    ul.appendChild(el('li', 'm', e.text));
    if (kind === 'skill') ul.appendChild(el('li', '', 'Recarga: ' + e.cd + ' s'));
    else ul.appendChild(el('li', '', 'Ataca junto com o herói (' + pct(e.dps || 0) + ' do ataque por segundo)'));
    ul.appendChild(el('li', '', '+' + pct(kind === 'skill' ? ST.skillLvl : ST.petLvl) + ' de efeito por nível'));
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
      up.onclick = () => { if (!act(kind === 'skill' ? 'upSkill' : 'upPet', { id })) { SFX.up(); fx.sparkle = 0.6; showPower(kind, id); } };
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
      } else if (!e.eq) {
        const b = el('button', 'btn', 'Levar para a batalha');
        b.onclick = () => { if (!act('equipPet', { id })) { SFX.click(); fx.sparkle = 0.4; closeModal(); } };
        a.appendChild(b);
      } else a.appendChild(el('div', 'note', 'Este mascote está com o herói.'));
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
      b.onclick = () => { SFX.click(); if (id) showPower('skill', id); else { tab = 'powers'; powKind = 'skill'; document.querySelectorAll('#tabs button').forEach((x) => x.classList.toggle('on', x.dataset.t === 'powers')); paneKey = ''; renderPane(); } };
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
    card.appendChild(el('h2', 'ol', 'Escolha a classe do seu herói'));
    const row = el('div', 'classes');
    for (const c of ST.classes) {
      const d = el('div', 'item');
      d.appendChild(img('hero_' + c.id + '_idle0'));
      d.appendChild(el('div', 'nm ol', c.icon + ' ' + c.name));
      d.appendChild(el('div', 'tag', c.text));
      const b = el('button', 'btn', 'Escolher');
      b.style.marginTop = '6px';
      b.onclick = () => { if (!act('class', { id: c.id })) { closeModal(); SFX.up(); banner('Agora você é ' + c.name + '!'); fx.sparkle = 1; } };
      d.appendChild(b);
      row.appendChild(d);
    }
    card.appendChild(row);
    card.appendChild(el('div', 'note', 'A escolha é definitiva.'));
  });
}

function showOffline() {
  const o = V.offline;
  if (!o) return;
  modalKind = 'offline';
  openModal((card) => {
    card.appendChild(el('h2', 'ol', 'Bem-vindo de volta!'));
    card.appendChild(el('div', 'note', 'Enquanto você esteve fora (' + timeTxt(o.secs) + '), seu herói derrotou ' + fmt(o.kills) + ' monstros.'));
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
    card.appendChild(el('div', 'note', 'Hamster Herói — demonstração. O progresso fica salvo neste aparelho.'));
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
  toast(auto ? 'Auto: abre o Baú, equipa o que for melhor e vende o resto' : 'Auto desligado');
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
let offShown = false, classAsked = false;
function onView() {
  if (!prev || prev.gold !== V.gold) $('gold').textContent = fmt(V.gold);
  $('seeds').textContent = fmt(V.seeds);
  $('seeds2').textContent = fmt(V.seeds);
  $('gems').textContent = fmt(V.gems);
  renderSkillBar();
  const keys = V.dungeons.some((d) => d.open && d.keys > 0);
  const jt = document.querySelector('#tabs [data-t=info]');
  jt.classList.toggle('dot', keys);
  $('pw').textContent = fmt(V.power);
  $('lvl').textContent = V.lvl;
  $('xp').style.width = Math.min(100, (V.xp / V.xpNeed) * 100) + '%';
  $('face').src = 'art/hero_' + (V.class || 'novice') + '_idle0.png';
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
  if (V.lvl >= V.classLvl && !V.class && !classAsked && !$('modal').classList.contains('on')) { classAsked = true; showClasses(); }
}

// ---------------------------------------------------------------- batalha (pixel art)
const cv = $('c'), g = cv.getContext('2d');
const fxc = $('fx'), fg = fxc.getContext('2d');
let W = 0, H = 0, SC = 3, IW = 0, IH = 0, DPR = 1;
function resize() {
  W = innerWidth; H = innerHeight;
  SC = Math.max(1, Math.round(H / 150));
  IW = Math.ceil(W / SC); IH = Math.ceil(H / SC);
  cv.width = IW; cv.height = IH;
  DPR = Math.min(2, devicePixelRatio || 1);
  fxc.width = W * DPR; fxc.height = H * DPR;
  g.imageSmoothingEnabled = false;
}
addEventListener('resize', resize);
const SKY_TOP = ['#7ec8f0', '#5a9ad0', '#5a7a8a', '#1a1430', '#3a1418'];
const fx = { parts: [], nums: [], coins: [], proj: [], fall: [], sparkle: 0 };
let cam = 0, heroFrameT = 0, atkT = -1, nextAtk = 0.6, mobAtkT = -1, nextMobAtk = 1.0;
let mobFlash = 0, heroFlash = 0, enterT = 1, dying = null, dmgAcc = 0, heroDmgAcc = 0, chestOpenT = 0;
let showHp = 1, showHeroHp = 1, lastRegion = 0, regionFade = 0, oldRegion = 0;
let castSum = 0, lastCast = -1, petT = 0, petHop = 0, posHeroX = 0, posMobX = 0;
const FLYING = new Set(['bee', 'dragon', 'ladybug']);

function battleW() { return IW - ($('side').offsetWidth + 10) / SC; }
function groundY() { return IH - 32; }

function drawBg(region, alpha) {
  g.globalAlpha = alpha;
  g.fillStyle = SKY_TOP[region - 1];
  g.fillRect(0, 0, IW, IH);
  const y0 = IH - 144;
  for (const [k, par] of [['sky', 0.02], ['far', 0.12], ['mid', 0.3], ['deco', 0.65], ['ground', 1]]) {
    const im = ART['bg_' + region + '_' + k];
    if (!im) continue;
    const off = Math.floor(cam * par) % 256;
    for (let x = -off; x < IW; x += 256) g.drawImage(im, x, y0);
  }
  g.globalAlpha = 1;
}
function shadow(x, y, w) {
  g.fillStyle = 'rgba(20,10,30,.28)';
  g.beginPath(); g.ellipse(Math.round(x), Math.round(y), w, 3, 0, 0, 7); g.fill();
}
function bar(x, y, w, f, col) {
  x = Math.round(x); y = Math.round(y);
  g.fillStyle = '#1c1426'; g.fillRect(x - 1, y - 1, w + 2, 5);
  g.fillStyle = '#3a2e4c'; g.fillRect(x, y, w, 3);
  g.fillStyle = col; g.fillRect(x, y, Math.round(w * Math.max(0, Math.min(1, f))), 3);
  g.fillStyle = 'rgba(255,255,255,.35)'; g.fillRect(x, y, Math.round(w * Math.max(0, Math.min(1, f))), 1);
}
function num(text, ix, iy, color, big) {
  fx.nums.push({ text, x: ix * SC, y: iy * SC, vy: -60, t: 0, color, big });
}
function burst(ix, iy, colors, n = 14) {
  for (let i = 0; i < n; i++) {
    const a = Math.random() * 6.28, s = 30 + Math.random() * 60;
    fx.parts.push({ x: ix, y: iy, vx: Math.cos(a) * s, vy: Math.sin(a) * s - 40, t: 0, life: 0.5 + Math.random() * 0.4, c: colors[i % colors.length] });
  }
}
function coinsTo(ix, iy, n) {
  const r = $('goldI').getBoundingClientRect();
  for (let i = 0; i < n; i++) fx.coins.push({ x: ix * SC, y: iy * SC, tx: r.left + r.width / 2, ty: r.top + r.height / 2, t: -i * 0.06, vx: (Math.random() - 0.5) * 160, vy: -120 - Math.random() * 80 });
}

function step(dt) {
  if (!V) return;
  const f = V.fight;
  const BW = battleW();
  const gy = groundY();
  const heroX = Math.round(BW * 0.34) - 24;
  const mobBaseX = Math.round(BW * 0.6);
  const cls = V.class || 'novice';
  const boss = V.boss;
  const mobIm = ART['mob_' + V.region + '_' + V.mob];
  // troca de região: o cenário novo aparece aos poucos
  if (V.region !== lastRegion) { oldRegion = lastRegion; lastRegion = V.region; regionFade = oldRegion ? 1 : 0; }
  regionFade = Math.max(0, regionFade - dt * 1.2);
  // monstro chegando
  enterT += dt;
  const enter = Math.min(1, enterT / 0.6);
  const walking = enter < 1;
  if (walking) cam += dt * 70;
  const mobX = mobBaseX + Math.round((1 - enter) * (1 - enter) * 90);
  const fighting = !walking && f.walk <= 0 && f.hp > 0;
  // ataques do herói (no ritmo da velocidade de ataque)
  heroFrameT += dt;
  if (fighting) {
    nextAtk -= dt;
    if (nextAtk <= 0 && atkT < 0) { atkT = 0; nextAtk = 1 / Math.max(0.2, V.aspd); }
  }
  let frame = walking ? (Math.floor(heroFrameT * 8) % 2 ? 'walk1' : 'walk0') : (Math.floor(heroFrameT * 2.5) % 2 ? 'idle1' : 'idle0');
  if (atkT >= 0) {
    const before = atkT;
    atkT += dt;
    frame = atkT < 0.12 ? 'atk0' : 'atk1';
    if (before < 0.12 && atkT >= 0.12) {
      if (cls === 'archer' || cls === 'mage') fx.proj.push({ x: heroX + 40, y: gy - 22, tx: mobX + 14, t: 0, kind: cls === 'archer' ? 'icon_arrow' : 'icon_orb' });
      else hitMob(mobX, gy);
    }
    if (atkT > 0.3) atkT = -1;
  }
  if (heroFlash > 0) { heroFlash -= dt; if (heroFlash > 0.08) frame = 'hurt'; }
  // projéteis
  for (const p of fx.proj) {
    p.t += dt;
    p.x += (p.tx - p.x) * Math.min(1, dt * 14) + dt * 40;
    if (p.x >= p.tx - 2 && !p.done) { p.done = true; hitMob(mobX, gy); }
  }
  fx.proj = fx.proj.filter((p) => !p.done && p.t < 1);
  // ataque do monstro
  if (fighting) {
    nextMobAtk -= dt;
    if (nextMobAtk <= 0 && mobAtkT < 0) { mobAtkT = 0; nextMobAtk = boss ? 0.9 : 1.3; }
  }
  let lunge = 0;
  if (mobAtkT >= 0) {
    const b = mobAtkT;
    mobAtkT += dt;
    lunge = Math.sin(Math.min(1, mobAtkT / 0.3) * Math.PI) * 10;
    if (b < 0.15 && mobAtkT >= 0.15) {
      if (heroDmgAcc >= 1) { num('-' + fmt(heroDmgAcc), heroX + 24, gy - 46, '#ff6a6a'); heroFlash = 0.18; SFX.hurt(); }
      heroDmgAcc = 0;
    }
    if (mobAtkT > 0.3) mobAtkT = -1;
  }
  mobFlash = Math.max(0, mobFlash - dt);
  // barras de vida suaves
  showHp += ((f.max ? f.hp / f.max : 0) - showHp) * Math.min(1, dt * 10);
  showHeroHp += ((f.heroMax ? f.heroHp / f.heroMax : 0) - showHeroHp) * Math.min(1, dt * 10);

  // ---------- desenho
  g.clearRect(0, 0, IW, IH);
  if (regionFade > 0 && oldRegion) { drawBg(oldRegion, 1); drawBg(V.region, 1 - regionFade); } else drawBg(V.region, 1);
  posHeroX = heroX; posMobX = mobX;
  // mascote: anda atrás do herói e dá pulinhos de ataque
  const petIm = V.petEq ? ART['pet_' + V.petEq] : null;
  if (petIm) {
    petT += dt;
    if (fighting && petT > 1.1) { petT = 0; petHop = 0.3; fx.parts.push({ x: mobX + 4, y: gy - 14, vx: 20, vy: -30, t: 0, life: 0.3, c: '#ffe08a' }); }
    petHop = Math.max(0, petHop - dt);
    const fly = FLYING.has(V.petEq);
    const px = heroX - 18 + (petHop > 0 ? Math.sin((petHop / 0.3) * Math.PI) * 8 : 0);
    const py = gy - 26 - (fly ? 14 + Math.round(Math.sin(heroFrameT * 5) * 2) : (walking ? Math.abs(Math.round(Math.sin(heroFrameT * 12) * 2)) : 0)) - (petHop > 0 ? Math.round(Math.sin((petHop / 0.3) * Math.PI) * 6) : 0);
    shadow(px + 16, gy + 6, 7);
    g.drawImage(petIm, Math.round(px), py);
  }
  if (V.haste) {
    if (Math.random() < dt * 30) fx.parts.push({ x: heroX + 12 + Math.random() * 24, y: gy - 4, vx: 0, vy: -50 - Math.random() * 30, t: 0, life: 0.45, c: Math.random() < 0.5 ? '#ff7a3a' : '#ffd45a' });
  }
  const hIm = ART['hero_' + cls + '_' + frame];
  shadow(heroX + 24, gy + 7, 11);
  if (hIm) g.drawImage(heroFlash > 0.08 ? whiteOf(hIm) : hIm, heroX, gy - 41);
  if (fx.sparkle > 0) {
    fx.sparkle -= dt;
    for (let i = 0; i < 3; i++) fx.parts.push({ x: heroX + 8 + Math.random() * 32, y: gy - 10 - Math.random() * 34, vx: 0, vy: -30, t: 0, life: 0.5, c: i % 2 ? '#fff08a' : '#ffffff' });
  }
  if (dying) {
    dying.t += dt;
    const a = 1 - dying.t / 0.35;
    if (a > 0 && dying.im) {
      g.globalAlpha = a;
      g.drawImage(whiteOf(dying.im), dying.x, gy - dying.im.height + 6 - dying.t * 20);
      g.globalAlpha = 1;
    } else dying = null;
  }
  if (mobIm && f.hp > 0) {
    const mx = mobX - lunge + (mobFlash > 0 ? 2 : 0);
    const bob = Math.round(Math.sin(heroFrameT * 4) * 1);
    shadow(mx + mobIm.width / 2, gy + 7, boss ? 18 : 12);
    g.drawImage(mobFlash > 0.05 ? whiteOf(mobIm) : mobIm, Math.round(mx), gy - mobIm.height + 6 + bob);
    if (!walking) bar(mx + mobIm.width / 2 - 16, gy - mobIm.height + 2, 32, showHp, boss ? '#ff5a5a' : '#f0bf3a');
  }
  for (const p of fx.proj) { const im = ART[p.kind]; if (im) g.drawImage(im, Math.round(p.x), Math.round(gy - 34 - Math.sin(p.t * 9) * 3)); }
  if (V.shield) {
    g.globalAlpha = 0.35 + Math.sin(heroFrameT * 10) * 0.1;
    g.strokeStyle = '#9af0ff'; g.fillStyle = 'rgba(120,220,255,.18)'; g.lineWidth = 1;
    g.beginPath(); g.ellipse(heroX + 24, gy - 16, 22, 26, 0, 0, 7); g.fill(); g.stroke();
    g.globalAlpha = 1;
  }
  for (const s of fx.fall) {
    s.t += dt;
    const k = Math.min(1, s.t / 0.35);
    const im = ART[s.im];
    if (im) g.drawImage(im, Math.round(s.x - 12 + (1 - k) * s.dx), Math.round(s.y0 + (gy - 30 - s.y0) * k * k));
    if (k >= 1 && !s.done) {
      s.done = true;
      mobFlash = 0.15;
      burst(s.x, gy - 16, s.colors, 18);
      if (s.v) { num(fmt(s.v), s.x, gy - 50, '#ff9a3a', true); s.v = 0; }
      SFX.hit(); tone(90, 0.2, 'sawtooth', 0.04, -40);
    }
  }
  fx.fall = fx.fall.filter((s) => !s.done);
  bar(heroX + 10, gy - 46, 28, showHeroHp, '#6ad04a');
  for (const p of fx.parts) {
    p.t += dt; p.x += p.vx * dt; p.y += p.vy * dt; p.vy += 160 * dt;
    g.fillStyle = p.c; g.fillRect(Math.round(p.x), Math.round(p.y), 1 + (p.t < 0.2 ? 1 : 0), 1 + (p.t < 0.2 ? 1 : 0));
  }
  fx.parts = fx.parts.filter((p) => p.t < p.life);
  chestOpenT = Math.max(0, chestOpenT - dt);

  // ---------- camada de textos (resolução cheia)
  fg.setTransform(DPR, 0, 0, DPR, 0, 0);
  fg.clearRect(0, 0, W, H);
  fg.textAlign = 'center';
  fg.lineJoin = 'round';
  for (const n of fx.nums) {
    n.t += dt; n.y += n.vy * dt; n.vy += 90 * dt;
    const s = n.big ? 26 : 19;
    fg.font = `900 ${Math.round(s * (n.t < 0.1 ? 1.3 : 1))}px "Trebuchet MS", system-ui, sans-serif`;
    fg.globalAlpha = Math.max(0, 1 - Math.max(0, n.t - 0.5) / 0.4);
    fg.lineWidth = 4; fg.strokeStyle = '#1c1426'; fg.strokeText(n.text, n.x, n.y);
    fg.fillStyle = n.color; fg.fillText(n.text, n.x, n.y);
  }
  fg.globalAlpha = 1;
  fx.nums = fx.nums.filter((n) => n.t < 0.9);
  const coin = ART.icon_gold;
  for (const c of fx.coins) {
    c.t += dt;
    if (c.t < 0) continue;
    if (c.t < 0.35) { c.x += c.vx * dt; c.y += c.vy * dt; c.vy += 600 * dt; }
    else { const k = Math.min(1, dt * 9); c.x += (c.tx - c.x) * k; c.y += (c.ty - c.y) * k; }
    if (coin) fg.drawImage(coin, c.x - 12, c.y - 12, 24, 24);
    if (Math.abs(c.x - c.tx) < 10 && Math.abs(c.y - c.ty) < 10 && c.t > 0.35) c.done = true;
  }
  if (fx.coins.some((c) => c.done)) { SFX.coin(); const p = $('goldI').parentElement; p.style.transform = 'scale(1.15)'; setTimeout(() => (p.style.transform = ''), 120); }
  fx.coins = fx.coins.filter((c) => !c.done && c.t < 2);
}

const CAST_COLORS = { spin: ['#ffffff', '#c8d0e0'], acorn: ['#ff9a3a', '#ffd45a', '#8a5a3a'], stars: ['#ffe08a', '#ffffff', '#ffd45a'] };
function castFx(c) {
  const sk = V.skills.find((x) => x.id === c.id);
  if (!sk) return;
  const gy = groundY();
  num(sk.name + '!', posHeroX + 24, gy - 60, '#9ad0ff');
  tone(523, 0.08, 'triangle', 0.05); setTimeout(() => tone(784, 0.12, 'triangle', 0.05), 70);
  if (sk.kind === 'dmg') {
    const n = c.id === 'stars' ? 3 : 1;
    for (let i = 0; i < n; i++) {
      const last = i === n - 1;
      fx.fall.push({ im: 'skill_' + c.id, x: posMobX + 14 + (i - (n - 1) / 2) * 10, y0: c.id === 'spin' ? gy - 30 : -30 - i * 20, dx: c.id === 'spin' ? -(posMobX - posHeroX) : 0, t: -i * 0.12, v: last ? c.v : 0, colors: CAST_COLORS[c.id] || ['#ffffff'] });
    }
  } else if (sk.kind === 'heal') {
    burst(posHeroX + 24, gy - 20, ['#8af06a', '#ffffff', '#c8f88a'], 20);
    num('Cura!', posHeroX + 24, gy - 48, '#8af06a', true);
  } else if (sk.kind === 'haste') {
    burst(posHeroX + 24, gy - 20, ['#ff7a3a', '#ffd45a'], 16);
  } else {
    burst(posHeroX + 24, gy - 20, ['#9af0ff', '#ffffff'], 16);
  }
}
function hitMob(mobX, gy) {
  mobFlash = 0.12;
  SFX.hit();
  if (dmgAcc >= 1) num(fmt(dmgAcc), mobX + 22 + (Math.random() * 10 - 5), groundY() - 40, '#ffffff');
  dmgAcc = 0;
  for (let i = 0; i < 4; i++) fx.parts.push({ x: mobX + 6, y: gy - 18, vx: -20 + Math.random() * 60, vy: -40 - Math.random() * 40, t: 0, life: 0.3, c: '#ffffff' });
}

// diferença entre dois estados → efeitos (dano, morte, moedas)
function diffFx() {
  if (V && V.casts) {
    const top = V.casts.reduce((m, c) => Math.max(m, c.n), 0);
    if (lastCast < 0 || top < lastCast) lastCast = top;
    castSum = 0;
    for (const c of V.casts) if (c.n > lastCast) { castFx(c); castSum += c.v || 0; }
    lastCast = top;
  }
  if (!prev || !V) return;
  const BW = battleW(), gy = groundY();
  const mobX = Math.round(BW * 0.6);
  if (V.kills > prev.kills) {
    dmgAcc += Math.max(0, prev.fight.hp - castSum);
    if (dmgAcc >= 1) num(fmt(dmgAcc), mobX + 22, gy - 40, '#ffffff');
    dmgAcc = 0;
    const im = ART['mob_' + prev.region + '_' + prev.mob];
    dying = { im, x: mobX, t: 0 };
    burst(mobX + (im ? im.width / 2 : 20), gy - 16, ['#ffffff', '#fff08a', '#f0bf3a', '#ff9a5a'], prev.boss ? 40 : 16);
    const gain = V.gold - prev.gold;
    if (gain > 0) { coinsTo(mobX + 20, gy - 20, prev.boss ? 10 : 3); num('+' + fmt(gain), mobX + 20, gy - 56, '#ffe060', true); }
    if (V.seeds > prev.seeds) num('+' + (V.seeds - prev.seeds) + ' Semente' + (V.seeds - prev.seeds > 1 ? 's' : ''), mobX + 20, gy - 70, '#c8f88a');
    enterT = 0; atkT = -1; nextAtk = 0.25; nextMobAtk = 0.8; heroDmgAcc = 0; showHp = 1;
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
    else banner('Hamster Herói', 'Toque no Baú para ganhar equipamentos');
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
