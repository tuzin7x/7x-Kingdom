// 7x Kingdom — lógica do jogo (estado, tempo real, economia, combate, marchas, IA)
(function () {
  const SAVE_KEY = '7xk-save-v2';
  const now = () => Date.now();
  const rnd = (a, b) => a + Math.random() * (b - a);
  const rint = (a, b) => Math.floor(rnd(a, b + 1));
  const pick = arr => arr[Math.floor(Math.random() * arr.length)];
  G.events = [];
  G.emit = (msg, kind) => G.events.push({ msg, kind: kind || 'info' });

  // RNG com semente (para o terreno do mundo ser sempre igual)
  G.rng = function (seed) {
    return function () {
      seed |= 0; seed = seed + 0x6D2B79F5 | 0;
      let t = Math.imul(seed ^ seed >>> 15, 1 | seed);
      t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
      return ((t ^ t >>> 14) >>> 0) / 4294967296;
    };
  };

  // ---------- Estado inicial ----------
  function newState() {
    const s = {
      v: 1, name: 'Senhor do 7x', created: now(), last: now(),
      res: { food: 3000, steel: 3000, oil: 800, gold: 300 }, gems: 300,
      b: {}, builders: [null, null], training: { inf: null, art: null, tnk: null },
      researchQ: null, healQ: null, research: {},
      troops: { inf1: 60, art1: 30, tnk1: 20 }, wounded: {},
      heroes: [{ id: 'mascarenhas', lvl: 1, xp: 0, stars: 0, medals: 0 }],
      marches: [], incoming: [], items: { sp1: 5, sp5: 2, food1: 1, steel1: 1 },
      quest: 0, alliance: null, reports: [], chat: [],
      stats: { collected: 0, trained: 0, kills: 0, gathers: 0, pvpWins: 0, bossKills: 0 },
      recruitFree: now(), shieldUntil: 0, nextRaid: 0, nextGift: 0, giftReady: false, nextChat: 0, helpTick: 0, seq: 1,
      world: null,
    };
    for (const sl of G.SLOTS) if (sl.start) s.b[sl.id] = { lvl: sl.start, acc: 0 };
    s.b.farm1.acc = 400; s.b.steel1.acc = 400;
    s.world = genWorld(s, Math.floor(Math.random() * 1e9));
    return G.migrate(s);
  }

  // Preenche campos novos em saves antigos (nunca apaga progresso)
  G.migrate = function (s) {
    s.settings = Object.assign({ sound: true, music: true, tutorial: true }, s.settings || {});
    s.storySeen = s.storySeen || 0;
    s.daily = s.daily || { day: '', streak: 0, loginClaimed: false, prog: {}, done: [] };
    s.daily.prog = s.daily.prog || {}; s.daily.done = s.daily.done || [];
    s.event = s.event || null;
    s.scouted = s.scouted || {};
    for (const h of s.heroes) h.talents = h.talents || { atk: 0, def: 0, log: 0 };
    s.stats = Object.assign({ collected: 0, trained: 0, kills: 0, gathers: 0, pvpWins: 0, bossKills: 0, built: 0, gathered: 0 }, s.stats);
    return s;
  };

  // ---------- Mundo ----------
  G.terrain = null;
  G.buildTerrain = function (seed) {
    const N = G.MAP, r = G.rng(seed), grid = [];
    const g = 9, pts = [];
    for (let i = 0; i <= g; i++) { pts[i] = []; for (let j = 0; j <= g; j++) pts[i][j] = [r(), r()]; }
    const sm = t => t * t * (3 - 2 * t);
    const noise = (x, y, k) => {
      const fx = x / N * g, fy = y / N * g, ix = Math.floor(fx), iy = Math.floor(fy), tx = sm(fx - ix), ty = sm(fy - iy);
      const v = (a, b) => pts[Math.min(a, g)][Math.min(b, g)][k];
      return (v(ix, iy) * (1 - tx) + v(ix + 1, iy) * tx) * (1 - ty) + (v(ix, iy + 1) * (1 - tx) + v(ix + 1, iy + 1) * tx) * ty;
    };
    for (let y = 0; y < N; y++) {
      grid[y] = [];
      for (let x = 0; x < N; x++) {
        const h = noise(x, y, 0) * 0.8 + r() * 0.2, f = noise(x, y, 1);
        const dc = Math.hypot(x - N / 2, y - N / 2);
        let t = 0; // 0 planície, 1 floresta, 2 colina, 3 lago, 4 montanha
        if (h < 0.2 && dc > 5) t = 3;
        else if (h > 0.82 && dc > 5) t = 4;
        else if (h > 0.68) t = 2;
        else if (f > 0.58) t = 1;
        grid[y][x] = { t, v: r() };
      }
    }
    G.terrain = grid;
  };
  G.walkable = (x, y) => x >= 1 && y >= 1 && x < G.MAP - 1 && y < G.MAP - 1 && G.terrain[y][x].t !== 3 && G.terrain[y][x].t !== 4;

  function genWorld(s, seed) {
    G.buildTerrain(seed);
    const w = { seed, objs: [], home: { x: G.MAP / 2, y: G.MAP / 2 } };
    s.world = w;
    // reinos rivais
    const names = G.AI_NAMES.slice().sort(() => Math.random() - 0.5);
    for (let i = 0; i < 6; i++) {
      const ang = i / 6 * Math.PI * 2 + rnd(-0.3, 0.3), dist = rnd(11, 27);
      const p = freeSpot(s, Math.round(G.MAP / 2 + Math.cos(ang) * dist), Math.round(G.MAP / 2 + Math.sin(ang) * dist));
      if (!p) continue;
      const lvl = rint(3, 8);
      w.objs.push({ id: s.seq++, k: 'ai', x: p.x, y: p.y, name: names[i], color: G.AI_COLORS[i], lvl, troops: aiTroops(lvl, 1), stash: aiStash(lvl), grow: rnd(0.8, 1.3) });
    }
    for (let i = 0; i < 105; i++) spawnNode(s);
    for (let i = 0; i < 48; i++) spawnMonster(s);
    return w;
  }
  function occupied(s, x, y) {
    const h = s.world.home;
    if (Math.abs(x - h.x) < 3 && Math.abs(y - h.y) < 3) return true;
    return s.world.objs.some(o => Math.abs(o.x - x) < (o.k === 'ai' ? 2 : 1) && Math.abs(o.y - y) < (o.k === 'ai' ? 2 : 1));
  }
  function freeSpot(s, x, y) {
    for (let r = 0; r < 8; r++) for (let i = 0; i < 12; i++) {
      const px = x + rint(-r, r), py = y + rint(-r, r);
      if (G.walkable(px, py) && !occupied(s, px, py)) return { x: px, y: py };
    }
    return null;
  }
  function randSpot(s, minD, maxD) {
    for (let i = 0; i < 60; i++) {
      const a = rnd(0, Math.PI * 2), d = rnd(minD, maxD);
      const x = Math.round(G.MAP / 2 + Math.cos(a) * d), y = Math.round(G.MAP / 2 + Math.sin(a) * d);
      if (G.walkable(x, y) && !occupied(s, x, y)) return { x, y };
    }
    return null;
  }
  function spawnNode(s) {
    const p = randSpot(s, 4, 34); if (!p) return;
    const d = Math.hypot(p.x - G.MAP / 2, p.y - G.MAP / 2);
    const res = pick(['food', 'food', 'steel', 'steel', 'oil', 'gold']);
    const lvl = Math.max(1, Math.min(6, Math.round(d / 6 + rnd(-1, 1))));
    s.world.objs.push({ id: s.seq++, k: 'node', res, lvl, x: p.x, y: p.y, amt: 3000 * lvl + rint(0, 1000) });
  }
  function spawnMonster(s) {
    const p = randSpot(s, 4, 34); if (!p) return;
    const d = Math.hypot(p.x - G.MAP / 2, p.y - G.MAP / 2);
    const lvl = Math.max(1, Math.min(12, Math.round(d / 3 + rnd(-1.5, 1.5))));
    s.world.objs.push({ id: s.seq++, k: 'mon', lvl, x: p.x, y: p.y });
  }
  function aiTroops(lvl, mult) {
    const n = Math.round(80 * Math.pow(1.45, lvl) * mult), tier = lvl < 5 ? 1 : lvl < 9 ? 2 : 3, t = {};
    t['inf' + tier] = Math.round(n * 0.45); t['art' + tier] = Math.round(n * 0.3); t['tnk' + tier] = Math.round(n * 0.25);
    return t;
  }
  function aiStash(lvl) { const o = {}; for (const r of G.RES) o[r] = Math.round(1500 * lvl * G.prodMul[r] * rnd(0.8, 1.4)); return o; }
  G.monsterTroops = function (lvl) {
    const n = Math.round(28 * Math.pow(1.45, lvl - 1)), tier = lvl <= 3 ? 1 : lvl <= 8 ? 2 : 3, kind = G.monsterKind(lvl).kind, t = {};
    const mix = { militia: [0.6, 0.25, 0.15], convoy: [0.3, 0.2, 0.5], bunker: [0.4, 0.5, 0.1], colossus: [0.2, 0.3, 0.5] }[kind];
    G.TROOP_TYPES.forEach((ty, i) => t[ty + tier] = Math.max(1, Math.round(n * mix[i])));
    return t;
  };

  // ---------- Consultas ----------
  G.lvl = (s, id) => (s.b[id] && s.b[id].lvl) || 0;
  G.rlv = (s, id) => s.research[id] || 0;
  G.rbonus = (s, id) => G.rlv(s, id) * G.RESEARCH.find(r => r.id === id).per;
  G.castle = s => G.lvl(s, 'hq');
  G.maxMarches = s => Math.min(5, 1 + Math.floor(G.castle(s) / 4));
  G.heroMaxLvl = s => Math.min(60, 5 + G.lvl(s, 'command') * 3);
  G.hospitalCapS = s => G.hospitalCap(G.lvl(s, 'hospital'));
  G.sumTroops = t => Object.values(t || {}).reduce((a, b) => a + b, 0);
  G.troopPower = t => Object.entries(t || {}).reduce((a, [k, n]) => a + n * G.troopDef(k).power, 0);
  G.homeTroops = s => s.troops;
  G.slotRate = (s, slotId) => {
    const sl = G.SLOTS.find(x => x.id === slotId), b = G.BUILDINGS[sl.type];
    if (!b.prod) return 0;
    const bonus = { food: 'agri', steel: 'metal', oil: 'refine', gold: 'economy' }[b.prod];
    return G.prodRate(G.lvl(s, slotId)) * G.prodMul[b.prod] * (1 + G.rbonus(s, bonus));
  };
  G.totalRate = (s, res) => G.SLOTS.filter(sl => G.BUILDINGS[sl.type].prod === res).reduce((a, sl) => a + G.slotRate(s, sl.id), 0);
  G.power = s => {
    let p = 0;
    for (const id in s.b) { const sl = G.SLOTS.find(x => x.id === id); p += G.BUILDINGS[sl.type].power * s.b[id].lvl * (1 + s.b[id].lvl * 0.15); }
    p += G.troopPower(s.troops) * 4;
    for (const m of s.marches) p += G.troopPower(m.troops) * 4;
    for (const k in s.research) p += s.research[k] * 120;
    for (const h of s.heroes) p += h.lvl * 40 + h.stars * 300;
    return Math.round(p);
  };
  G.heroData = (s, id) => s.heroes.find(h => h.id === id);
  G.heroBusy = (s, id) => s.marches.some(m => m.hero === id);
  G.leadership = (s, h) => Math.round((500 + h.lvl * 120 + h.stars * 400) * (1 + G.rbonus(s, 'radio')));
  G.canAfford = (s, cost) => Object.entries(cost).every(([r, v]) => (r === 'gems' ? s.gems : s.res[r]) >= v);
  G.pay = (s, cost) => { for (const r in cost) { if (r === 'gems') s.gems -= cost[r]; else s.res[r] -= cost[r]; } };
  G.give = (s, rew) => {
    for (const r in rew) {
      if (r === 'gems') s.gems += rew[r];
      else if (r === 'items') for (const it in rew.items) s.items[it] = (s.items[it] || 0) + rew.items[it];
      else if (G.RES.includes(r)) s.res[r] += rew[r];
    }
  };
  G.shielded = s => s.shieldUntil > now();

  // ---------- Construção ----------
  G.buildReq = (s, slotId) => {
    const sl = G.SLOTS.find(x => x.id === slotId), cur = G.lvl(s, slotId), next = cur + 1, c = G.castle(s), out = [];
    if (G.castle(s) < sl.unlock) out.push({ ok: false, text: 'Quartel-General nível ' + sl.unlock });
    if (sl.type === 'hq') { if (next >= 3) out.push({ ok: G.lvl(s, 'defense') >= next - 1, text: 'Fortificações nível ' + (next - 1) }); }
    else out.push({ ok: c >= next, text: 'Quartel-General nível ' + next });
    if (next > G.BUILDINGS[sl.type].max) out.push({ ok: false, text: 'Nível máximo' });
    return out;
  };
  G.startBuild = (s, slotId) => {
    const sl = G.SLOTS.find(x => x.id === slotId), next = G.lvl(s, slotId) + 1;
    if (s.builders.some(q => q && q.slot === slotId)) return 'Já em construção';
    const free = s.builders.findIndex(q => !q);
    if (free < 0) return 'Todos os construtores estão ocupados';
    if (!G.buildReq(s, slotId).every(r => r.ok)) return 'Requisitos não atendidos';
    const cost = G.buildCost(sl.type, next);
    if (!G.canAfford(s, cost)) return 'Recursos insuficientes';
    G.pay(s, cost);
    const t = G.buildTime(sl.type, next) / (1 + G.rbonus(s, 'build'));
    s.builders[free] = { slot: slotId, to: next, start: now(), end: now() + t * 1000, helps: 0, ask: false, label: G.BUILDINGS[sl.type].name + ' Nv ' + next };
    return null;
  };
  G.collect = (s, slotId) => {
    const sl = G.SLOTS.find(x => x.id === slotId), b = s.b[slotId], res = G.BUILDINGS[sl.type].prod;
    if (!b || !res || b.acc < 1) return 0;
    const v = Math.floor(b.acc); s.res[res] += v; b.acc -= v; s.stats.collected += v;
    return v;
  };
  G.collectAll = s => {
    const out = {};
    for (const sl of G.SLOTS) { const res = G.BUILDINGS[sl.type].prod; if (res) { const v = G.collect(s, sl.id); if (v) out[res] = (out[res] || 0) + v; } }
    return out;
  };

  // ---------- Treino / cura / pesquisa ----------
  G.trainCost = (key, n) => { const d = G.troopDef(key), o = {}; for (const r in d.cost) o[r] = d.cost[r] * n; return o; };
  G.trainTime = (s, key, n) => G.troopDef(key).time * n / (1 + G.rbonus(s, 'drill'));
  G.tierUnlocked = (s, type, tier) => {
    const bid = G.TRAIN_BUILDING[type], l = G.lvl(s, bid);
    return l >= [1, 5, 10][tier - 1];
  };
  G.startTrain = (s, key, n) => {
    const type = key.slice(0, 3), bid = G.TRAIN_BUILDING[type];
    if (s.training[type]) return 'Já há tropas em treinamento aqui';
    if (!G.tierUnlocked(s, type, +key[3])) return 'Nível bloqueado';
    n = Math.max(1, Math.min(n, G.trainCap(G.lvl(s, bid))));
    const cost = G.trainCost(key, n);
    if (!G.canAfford(s, cost)) return 'Recursos insuficientes';
    G.pay(s, cost);
    s.training[type] = { key, n, start: now(), end: now() + G.trainTime(s, key, n) * 1000, helps: 0, ask: false, label: n + ' ' + G.troopName(key) };
    return null;
  };
  G.healCost = w => { const o = {}; for (const k in w) { const c = G.troopDef(k).cost; for (const r in c) o[r] = (o[r] || 0) + Math.ceil(c[r] * w[k] * 0.3); } return o; };
  G.startHeal = s => {
    if (s.healQ) return 'Já há tropas sendo curadas';
    const n = G.sumTroops(s.wounded); if (!n) return 'Nenhuma tropa ferida';
    const cost = G.healCost(s.wounded);
    if (!G.canAfford(s, cost)) return 'Recursos insuficientes';
    G.pay(s, cost);
    const t = Object.entries(s.wounded).reduce((a, [k, v]) => a + v * G.troopDef(k).time * 0.4, 0) / (1 + G.rbonus(s, 'medicine'));
    s.healQ = { troops: s.wounded, start: now(), end: now() + t * 1000, helps: 0, ask: false, label: 'Curando ' + n + ' tropas' };
    s.wounded = {};
    return null;
  };
  G.startResearch = (s, id) => {
    if (s.researchQ) return 'Já há uma pesquisa em andamento';
    const r = G.RESEARCH.find(x => x.id === id), next = G.rlv(s, id) + 1;
    if (next > G.RESEARCH_MAX) return 'Nível máximo';
    if (G.lvl(s, 'lab') < next) return 'Centro de Pesquisa nível ' + next + ' necessário';
    const cost = G.researchCost(r, next);
    if (!G.canAfford(s, cost)) return 'Recursos insuficientes';
    G.pay(s, cost);
    s.researchQ = { id, to: next, start: now(), end: now() + G.researchTime(r, next) * 1000, helps: 0, ask: false, label: r.name + ' Nv ' + next };
    return null;
  };

  // ---------- Filas: acelerar e ajuda ----------
  G.queues = s => {
    const out = [];
    s.builders.forEach((q, i) => out.push({ kind: 'build', i, q, title: 'Construtor ' + (i + 1) }));
    for (const t of G.TROOP_TYPES) if (s.training[t]) out.push({ kind: 'train', i: t, q: s.training[t], title: G.TROOP_NAME[t] });
    if (s.researchQ) out.push({ kind: 'research', q: s.researchQ, title: 'Pesquisa' });
    if (s.healQ) out.push({ kind: 'heal', q: s.healQ, title: 'Hospital' });
    return out;
  };
  G.maxHelps = s => s.alliance ? 3 + G.lvl(s, 'embassy') * 2 : 0;
  G.speedup = (s, q, sec) => { q.end -= sec * 1000; };
  G.gemCost = msLeft => Math.max(1, Math.ceil(msLeft / 1000 / 20));

  // ---------- Comandantes ----------
  G.recruit = (s, how) => {
    if (how === 'free') { if (s.recruitFree > now()) return { err: 'Recrutamento grátis ainda não disponível' }; s.recruitFree = now() + 10 * 60 * 1000; }
    else if (how === 'token') { if (!s.items.token) return { err: 'Sem Ordens de Convocação' }; s.items.token--; }
    else { if (s.gems < 120) return { err: 'Medalhas de Honra insuficientes' }; s.gems -= 120; }
    // sorteio por faixa: 2% lendário, 10% épico, 28% raro, 60% comum
    const x = Math.random(), rar = x < 0.02 ? 3 : x < 0.12 ? 2 : x < 0.4 ? 1 : 0;
    const hero = pick(G.HEROES.filter(h => h.rarity === rar));
    const have = G.heroData(s, hero.id);
    if (have) { const m = 10 * (rar + 1); have.medals += m; return { hero, dup: true, medals: m }; }
    s.heroes.push({ id: hero.id, lvl: 1, xp: 0, stars: 0, medals: 0 });
    return { hero, dup: false };
  };
  G.addXp = (s, hd, xp) => {
    hd.xp += xp; let up = 0;
    while (hd.lvl < G.heroMaxLvl(s) && hd.xp >= G.heroXpNeed(hd.lvl)) { hd.xp -= G.heroXpNeed(hd.lvl); hd.lvl++; up++; }
    if (hd.lvl >= G.heroMaxLvl(s)) hd.xp = Math.min(hd.xp, G.heroXpNeed(hd.lvl));
    return up;
  };
  G.starUp = (s, hd) => {
    if (hd.stars >= 5) return 'Estrelas no máximo';
    const c = G.STAR_COST[hd.stars];
    if (hd.medals < c) return 'Medalhas insuficientes';
    hd.medals -= c; hd.stars++; return null;
  };

  // ---------- Combate ----------
  function heroB(hero, stat, type) {
    if (!hero) return 0;
    const h = G.heroById(hero.id), k = (1 + 0.03 * (hero.lvl - 1)) * (1 + 0.1 * hero.stars);
    return ((h.bonus[stat + '_' + type] || 0) + (h.bonus[stat + '_all'] || 0)) * k;
  }
  G.battle = function (A, D) {
    // A/D: { troops, hero, mods:{atk,def,hp} }
    const sides = [A, D].map(sd => {
      const stacks = Object.entries(sd.troops).filter(([, n]) => n > 0).map(([k, n]) => {
        const d = G.troopDef(k), ty = k.slice(0, 3), m = sd.mods || {};
        return { k, ty, n, n0: n, atk: d.atk * (1 + (m.atk || 0) + heroB(sd.hero, 'atk', ty)), def: d.def * (1 + (m.def || 0) + heroB(sd.hero, 'def', ty)), hp: d.hp * (1 + (m.hp || 0) + heroB(sd.hero, 'hp', ty)) };
      });
      return { sd, stacks, total0: stacks.reduce((a, x) => a + x.n, 0) };
    });
    const alive = s => s.stacks.reduce((a, x) => a + x.n, 0);
    let round = 0, log = [];
    const K = 0.11;
    while (round < 40) {
      round++;
      const kills = [new Map(), new Map()];
      for (let si = 0; si < 2; si++) {
        const me = sides[si], foe = sides[1 - si], foeN = alive(foe);
        if (!foeN) continue;
        const heroDef = me.sd.hero ? G.heroById(me.sd.hero.id) : null;
        const skill = heroDef && round % 3 === 0 ? heroDef.skill.mult : 1;
        if (skill > 1 && round <= 9) log.push((si === 0 ? 'Você' : 'Inimigo') + ': ' + heroDef.skill.name + ' (rodada ' + round + ')');
        for (const a of me.stacks) {
          if (a.n <= 0) continue;
          for (const b of foe.stacks) {
            if (b.n <= 0) continue;
            const share = b.n / foeN, ctr = G.COUNTER[a.ty] === b.ty ? 1.3 : G.COUNTER[b.ty] === a.ty ? 0.8 : 1;
            const dmg = a.n * a.atk * share * ctr * skill * (a.atk / (a.atk + b.def)) * K;
            kills[1 - si].set(b, (kills[1 - si].get(b) || 0) + dmg / b.hp);
          }
        }
      }
      for (let si = 0; si < 2; si++) for (const [b, k] of kills[si]) b.n = Math.max(0, b.n - k);
      const fa = alive(sides[0]) / Math.max(1, sides[0].total0), fd = alive(sides[1]) / Math.max(1, sides[1].total0);
      if (fa < 0.3 || fd < 0.3) break;
    }
    const fa = alive(sides[0]) / Math.max(1, sides[0].total0), fd = alive(sides[1]) / Math.max(1, sides[1].total0);
    const win = sides[1].total0 === 0 ? true : sides[0].total0 === 0 ? false : fa >= fd;
    const res = sides.map(sd => {
      const left = {}, lost = {};
      for (const x of sd.stacks) { const l = Math.round(x.n); left[x.k] = l; lost[x.k] = x.n0 - l; }
      return { left, lost };
    });
    return { win, rounds: round, att: res[0], def: res[1], log };
  };

  // ---------- Marchas ----------
  G.marchSpeed = (s, troops) => {
    let sp = 9;
    for (const k in troops) if (troops[k] > 0) sp = Math.min(sp, G.troopDef(k).speed);
    return sp * (1 + G.rbonus(s, 'logistics'));
  };
  G.objAt = (s, id) => s.world.objs.find(o => o.id === id);
  G.sendMarch = (s, target, heroId, troops, type) => {
    if (s.marches.length >= G.maxMarches(s)) return 'Limite de marchas atingido (' + G.maxMarches(s) + ')';
    const hd = G.heroData(s, heroId); if (!hd) return 'Escolha um comandante';
    if (G.heroBusy(s, heroId)) return 'Comandante já está em marcha';
    const n = G.sumTroops(troops); if (n <= 0) return 'Escolha tropas';
    if (n > G.leadership(s, hd)) return 'Acima da liderança do comandante';
    for (const k in troops) if ((s.troops[k] || 0) < troops[k]) return 'Tropas insuficientes';
    for (const k in troops) s.troops[k] -= troops[k];
    const h = s.world.home, dist = Math.hypot(target.x - h.x, target.y - h.y);
    const travel = dist / G.marchSpeed(s, troops) * 1000;
    const m = { id: s.seq++, hero: heroId, troops: Object.assign({}, troops), type, target: target.id, tx: target.x, ty: target.y, phase: 'out', start: now(), arrive: now() + travel, travel, load: {}, wounded: {} };
    s.marches.push(m);
    if (type === 'gather') s.stats.gathers++;
    return null;
  };
  G.recall = (s, m) => {
    if (m.phase === 'back') return;
    const t = now();
    if (m.phase === 'out') {
      const done = (t - m.start) / (m.arrive - m.start);
      m.phase = 'back'; m.backStart = t; m.backEnd = t + m.travel * done; m.retFrom = done;
    } else if (m.phase === 'gather') {
      const o = G.objAt(s, m.target), got = Math.floor((t - m.arrive) / 1000 * m.rate);
      if (o) { const g = Math.min(got, o.amt); m.load[o.res] = g; o.amt -= g; o.busy = 0; if (o.amt <= 0) removeObj(s, o, true); }
      m.phase = 'back'; m.backStart = t; m.backEnd = t + m.travel; m.retFrom = 1;
    }
  };
  G.marchPos = (s, m, t) => {
    const h = s.world.home;
    let f = 0;
    if (m.phase === 'out') f = Math.min(1, (t - m.start) / (m.arrive - m.start));
    else if (m.phase === 'gather' || m.phase === 'fight') f = 1;
    else f = (m.retFrom || 1) * Math.max(0, 1 - (t - m.backStart) / (m.backEnd - m.backStart));
    return { x: h.x + (m.tx - h.x) * f, y: h.y + (m.ty - h.y) * f };
  };
  function removeObj(s, o, respawn) {
    s.world.objs = s.world.objs.filter(x => x !== o);
    if (respawn) { if (o.k === 'node') spawnNode(s); if (o.k === 'mon') spawnMonster(s); }
  }
  function splitCasualties(s, lost, deadShare) {
    const dead = {}, wounded = {};
    for (const k in lost) { const w = Math.floor(lost[k] * (1 - deadShare)); wounded[k] = w; dead[k] = lost[k] - w; }
    return { dead, wounded };
  }
  function toHospital(s, wounded) {
    let room = G.hospitalCapS(s) - G.sumTroops(s.wounded) - (s.healQ ? G.sumTroops(s.healQ.troops) : 0), lostExtra = 0;
    for (const k in wounded) { const put = Math.max(0, Math.min(room, wounded[k])); s.wounded[k] = (s.wounded[k] || 0) + put; room -= put; lostExtra += wounded[k] - put; }
    return lostExtra;
  }
  function report(s, r) { r.t = now(); r.id = s.seq++; s.reports.unshift(r); s.reports = s.reports.slice(0, 40); s.unread = (s.unread || 0) + 1; }
  const fmtT = t => Object.entries(t).filter(([, n]) => n > 0).map(([k, n]) => n + ' ' + G.troopName(k)).join(', ') || 'nenhuma';

  function arrive(s, m) {
    const o = G.objAt(s, m.target), hd = G.heroData(s, m.hero), heroName = G.heroById(m.hero).name;
    const goBack = () => { m.phase = 'back'; m.backStart = m.arrive; m.backEnd = m.arrive + m.travel; m.retFrom = 1; };
    if (!o) { G.emit('O alvo desapareceu. Marcha retornando.'); goBack(); return; }
    if (m.type === 'gather') {
      if (o.busy && o.busy !== m.id) { G.emit('O recurso já está sendo coletado. Marcha retornando.'); goBack(); return; }
      const cap = Object.entries(m.troops).reduce((a, [k, n]) => a + n * G.troopDef(k).load, 0) / G.prodMul[o.res];
      const hb = G.heroById(m.hero).bonus.gather || 0;
      m.rate = G.NODE[o.res].rate * (1 + o.lvl * 0.2) * (1 + G.rbonus(s, 'gathering') + hb * (1 + 0.03 * (hd.lvl - 1)));
      m.amt = Math.floor(Math.min(o.amt, cap * G.prodMul[o.res]));
      m.phase = 'gather'; m.gatherEnd = m.arrive + m.amt / m.rate * 1000; o.busy = m.id;
      return;
    }
    // ataque
    const mods = { atk: G.rbonus(s, 'ballistics'), def: G.rbonus(s, 'armor') };
    if (o.k === 'mon') {
      const lvl = o.lvl, kind = G.monsterKind(lvl);
      const r = G.battle({ troops: m.troops, hero: hd, mods }, { troops: G.monsterTroops(lvl), hero: null, mods: { atk: lvl * 0.03, def: lvl * 0.03, hp: kind.kind === 'colossus' ? 0.5 : 0 } });
      const cas = splitCasualties(s, r.att.lost, 0.3);
      m.troops = r.att.left; m.wounded = cas.wounded;
      const lines = ['Comandante: ' + heroName, 'Suas perdas: ' + fmtT(cas.dead) + ' mortos, ' + fmtT(cas.wounded) + ' feridos', 'Rodadas: ' + r.rounds].concat(r.log);
      let rew = {};
      if (r.win) {
        const amt = Math.round(700 * Math.pow(lvl, 1.6));
        rew = { food: amt, steel: amt, oil: Math.round(amt * 0.5), gold: Math.round(amt * 0.2) };
        if (Math.random() < 0.5) rew.gems = 5 * lvl;
        const drop = Math.random() < 0.35 ? pick(['sp5', 'sp15', 'xp1', 'food1', 'steel1', 'oil1']) : null;
        if (drop) rew.items = { [drop]: 1 };
        m.load = { food: rew.food, steel: rew.steel, oil: rew.oil, gold: rew.gold };
        if (rew.gems) s.gems += rew.gems;
        if (rew.items) G.give(s, { items: rew.items });
        const xp = Math.round(120 * Math.pow(lvl, 1.4)), up = G.addXp(s, hd, xp);
        lines.push('XP do comandante: +' + xp + (up ? ' (subiu ' + up + ' nível!)' : ''));
        if (drop) lines.push('Item: ' + G.ITEMS[drop].name);
        if (rew.gems) lines.push('Medalhas de Honra: +' + rew.gems);
        s.stats.kills++; if (kind.kind === 'colossus') s.stats.bossKills++;
        removeObj(s, o, true);
        G.emit('Vitória contra ' + kind.name + ' Nv ' + lvl + '!', 'good');
      } else {
        G.addXp(s, hd, Math.round(30 * lvl));
        G.emit('Derrota contra ' + kind.name + ' Nv ' + lvl + '.', 'bad');
      }
      report(s, { title: (r.win ? 'Vitória' : 'Derrota') + ' · ' + kind.name + ' Nv ' + lvl, win: r.win, lines, loot: m.load });
    } else if (o.k === 'ai') {
      const r = G.battle({ troops: m.troops, hero: hd, mods }, { troops: o.troops, hero: { id: pick(G.HEROES).id, lvl: o.lvl * 3, stars: 0 }, mods: { def: o.lvl * 0.03 } });
      const cas = splitCasualties(s, r.att.lost, 0.4);
      m.troops = r.att.left; m.wounded = cas.wounded; o.troops = r.def.left;
      const lines = ['Comandante: ' + heroName, 'Suas perdas: ' + fmtT(cas.dead) + ' mortos, ' + fmtT(cas.wounded) + ' feridos', 'Perdas inimigas: ' + fmtT(r.def.lost), 'Rodadas: ' + r.rounds].concat(r.log);
      if (r.win) {
        const cap = Object.entries(m.troops).reduce((a, [k, n]) => a + n * G.troopDef(k).load, 0);
        const tot = G.RES.reduce((a, x) => a + o.stash[x], 0) || 1;
        for (const x of G.RES) { const g = Math.floor(Math.min(o.stash[x], cap * o.stash[x] / tot)); m.load[x] = g; o.stash[x] -= g; }
        s.stats.pvpWins++;
        G.addXp(s, hd, 400 * o.lvl);
        G.emit('Você saqueou ' + o.name + '!', 'good');
      } else G.emit('Seu ataque contra ' + o.name + ' falhou.', 'bad');
      report(s, { title: (r.win ? 'Vitória' : 'Derrota') + ' · ' + o.name, win: r.win, lines, loot: m.load });
    }
    goBack();
  }
  function home(s, m) {
    for (const k in m.troops) s.troops[k] = (s.troops[k] || 0) + m.troops[k];
    const over = toHospital(s, m.wounded || {});
    for (const r in m.load) s.res[r] += m.load[r] || 0;
    const got = Object.entries(m.load).filter(([, v]) => v > 0).map(([r, v]) => G.fmt(v) + ' ' + G.RES_NAME[r]).join(', ');
    G.emit('Marcha de ' + G.heroById(m.hero).name.split(',')[0] + ' voltou' + (got ? ': ' + got : '') + (over ? ' · hospital cheio, ' + over + ' tropas morreram' : ''), 'good');
    s.marches = s.marches.filter(x => x !== m);
  }

  // ---------- Ataques de reinos rivais ----------
  function scheduleRaid(s, t) { s.nextRaid = t + rnd(7, 13) * 60 * 1000; }
  function launchRaid(s, t) {
    const ais = s.world.objs.filter(o => o.k === 'ai'); if (!ais.length) return;
    const ai = pick(ais), myPow = G.troopPower(s.troops) + 200;
    const n = Math.round(myPow * rnd(0.5, 1.0) / Math.max(1, [1, 3, 7][Math.min(2, Math.floor(ai.lvl / 4))]));
    const tier = Math.min(3, 1 + Math.floor(ai.lvl / 4));
    const troops = { ['inf' + tier]: Math.round(n * 0.4), ['art' + tier]: Math.round(n * 0.3), ['tnk' + tier]: Math.round(n * 0.3) };
    s.incoming.push({ id: s.seq++, ai: ai.id, name: ai.name, troops, start: t, arrive: t + 75 * 1000, x: ai.x, y: ai.y });
    G.emit(ai.name + ' lançou uma ofensiva contra sua base!', 'bad');
  }
  function resolveRaid(s, inc) {
    s.incoming = s.incoming.filter(x => x !== inc);
    if (G.shielded(s)) { G.emit('Seu Cessar-Fogo bloqueou o ataque de ' + inc.name + '.', 'good'); return; }
    const idle = s.heroes.filter(h => !G.heroBusy(s, h.id)).sort((a, b) => b.lvl - a.lvl)[0] || null;
    const mods = { atk: G.rbonus(s, 'ballistics'), def: G.rbonus(s, 'armor') + G.lvl(s, 'defense') * 0.03 };
    const r = G.battle({ troops: inc.troops, hero: { id: pick(G.HEROES).id, lvl: 10, stars: 0 }, mods: {} }, { troops: Object.assign({}, s.troops), hero: idle, mods });
    // r.win = atacante venceu
    for (const k in r.def.lost) s.troops[k] -= r.def.lost[k];
    const over = toHospital(s, r.def.lost);
    const lines = ['Defensor: ' + (idle ? G.heroById(idle.id).name : 'sem comandante'), 'Feridos enviados ao hospital: ' + fmtT(r.def.lost) + (over ? ' (' + over + ' morreram, hospital cheio)' : ''), 'Perdas inimigas: ' + fmtT(r.att.lost)];
    let loot = {};
    if (r.win) {
      const prot = G.protectCap(G.lvl(s, 'depot'));
      for (const x of G.RES) { const g = Math.floor(Math.max(0, s.res[x] - prot) * 0.3); s.res[x] -= g; loot[x] = g; }
      lines.push('Recursos saqueados: ' + G.RES.map(x => G.fmt(loot[x]) + ' ' + G.RES_NAME[x]).join(', '));
      G.emit(inc.name + ' venceu e saqueou sua base!', 'bad');
    } else G.emit('Sua base repeliu o ataque de ' + inc.name + '!', 'good');
    report(s, { title: (r.win ? 'Defesa falhou' : 'Defesa vitoriosa') + ' · ' + inc.name, win: !r.win, lines, loot: {} });
  }

  // ---------- Loop de tempo ----------
  G.tick = function (s) {
    const t = now(), dt = Math.max(0, Math.min((t - s.last) / 1000, 8 * 3600));
    s.last = t;
    // produção (armazena até 30 min no edifício)
    for (const sl of G.SLOTS) {
      const b = s.b[sl.id]; if (!b || !G.BUILDINGS[sl.type].prod) continue;
      const rate = G.slotRate(s, sl.id), up = s.builders.some(q => q && q.slot === sl.id);
      if (!up) b.acc = Math.min(rate * 30, (b.acc || 0) + rate / 60 * dt);
    }
    // ajuda da aliança
    if (s.alliance && t - s.helpTick > 2500) {
      s.helpTick = t;
      for (const q of G.queues(s)) if (q.q && q.q.ask && q.q.helps < G.maxHelps(s)) { q.q.helps++; q.q.end -= Math.max(20000, (q.q.end - t) * 0.03); }
    }
    s.builders.forEach((q, i) => {
      if (q && q.end <= t) {
        const sl = G.SLOTS.find(x => x.id === q.slot);
        s.b[q.slot] = s.b[q.slot] || { lvl: 0, acc: 0 }; s.b[q.slot].lvl = q.to; s.builders[i] = null;
        G.emit(G.BUILDINGS[sl.type].name + ' alcançou o nível ' + q.to + '!', 'good');
        if (sl.type === 'hq') G.emit('QG Nv ' + q.to + ': novos terrenos podem ter sido liberados.', 'good');
      }
    });
    for (const ty of G.TROOP_TYPES) {
      const q = s.training[ty];
      if (q && q.end <= t) { s.troops[q.key] = (s.troops[q.key] || 0) + q.n; s.stats.trained += q.n; s.training[ty] = null; G.emit(q.n + ' ' + G.troopName(q.key) + ' prontos!', 'good'); }
    }
    if (s.researchQ && s.researchQ.end <= t) { s.research[s.researchQ.id] = s.researchQ.to; G.emit('Pesquisa concluída: ' + s.researchQ.label, 'good'); s.researchQ = null; }
    if (s.healQ && s.healQ.end <= t) { for (const k in s.healQ.troops) s.troops[k] = (s.troops[k] || 0) + s.healQ.troops[k]; G.emit('Tropas curadas voltaram ao serviço.', 'good'); s.healQ = null; }
    // marchas
    for (const m of s.marches.slice()) {
      if (m.phase === 'out' && m.arrive <= t) arrive(s, m);
      if (m.phase === 'gather' && m.gatherEnd <= t) {
        const o = G.objAt(s, m.target);
        if (o) { const g = Math.min(m.amt, o.amt); m.load[o.res] = g; o.amt -= g; o.busy = 0; if (o.amt <= 50) removeObj(s, o, true); }
        m.phase = 'back'; m.backStart = m.gatherEnd; m.backEnd = m.gatherEnd + m.travel; m.retFrom = 1;
      }
      if (m.phase === 'back' && m.backEnd <= t) home(s, m);
    }
    // reinos rivais
    if (G.castle(s) >= 4) {
      if (!s.nextRaid) scheduleRaid(s, t);
      else if (t >= s.nextRaid) { if (!G.shielded(s)) launchRaid(s, t); scheduleRaid(s, t); }
    }
    for (const inc of s.incoming.slice()) if (inc.arrive <= t) resolveRaid(s, inc);
    for (const o of s.world.objs) if (o.k === 'ai') {
      const target = aiTroops(o.lvl, 1);
      for (const k in target) o.troops[k] = Math.min(target[k], (o.troops[k] || 0) + target[k] * 0.004 * dt);
      for (const r of G.RES) o.stash[r] = Math.min(4000 * o.lvl * G.prodMul[r], o.stash[r] + o.lvl * 2 * G.prodMul[r] * dt);
      if (Math.random() < dt * 0.0004 * o.grow && o.lvl < 20) o.lvl++;
    }
    // aliança: presente e chat
    if (s.alliance) {
      if (!s.giftReady && t >= s.nextGift) { s.giftReady = true; G.emit('Um pacote de suprimentos da aliança chegou!', 'good'); }
      if (t >= s.nextChat) {
        s.nextChat = t + rnd(15, 40) * 1000;
        s.chat.push({ who: pick(['Ravena', 'Duque_Bento', 'LoboCinza', 'Mara7x', 'Sir_Tomás', 'Iriel', 'Kovak', 'Lia_Arqueira']), text: pick(G.CHAT_LINES), t });
        s.chat = s.chat.slice(-30);
      }
    }
  };

  // ---------- Salvar / carregar ----------
  G.save = function (s) { try { localStorage.setItem(SAVE_KEY, JSON.stringify(s)); } catch (e) { /* sem armazenamento */ } };
  G.load = function (data) {
    let s = data && data.v ? data : null;
    if (!s) { try { const raw = localStorage.getItem(SAVE_KEY); if (raw) s = JSON.parse(raw); } catch (e) { s = null; } }
    if (s && s.world) { G.buildTerrain(s.world.seed); return G.migrate(s); }
    return newState();
  };
  G.reset = function () { try { localStorage.removeItem(SAVE_KEY); } catch (e) { } return newState(); };

  G.fmt = n => {
    n = Math.floor(n);
    if (n >= 1e6) return (n / 1e6).toFixed(n >= 1e7 ? 0 : 1).replace('.', ',') + 'M';
    if (n >= 1e4) return (n / 1e3).toFixed(n >= 1e5 ? 0 : 1).replace('.', ',') + 'K';
    return n.toLocaleString('pt-BR');
  };
  G.fmtTime = ms => {
    let sec = Math.max(0, Math.ceil(ms / 1000));
    const h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), x = sec % 60;
    return h ? h + 'h ' + String(m).padStart(2, '0') + 'm' : m ? m + 'm ' + String(x).padStart(2, '0') + 's' : x + 's';
  };
  G.now = now;
})();
