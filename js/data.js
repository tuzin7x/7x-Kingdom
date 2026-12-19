// 7x Kingdom — dados do jogo
// Ambientação: 1ª Guerra Mundial, 2ª Guerra Mundial e Guerra Fria (1914–1991).
window.G = window.G || {};

G.ERAS = { ww1: '1ª Guerra Mundial', ww2: '2ª Guerra Mundial', cold: 'Guerra Fria' };
G.ERA_SHORT = { ww1: '1ª Guerra', ww2: '2ª Guerra', cold: 'Guerra Fria' };
G.ERA_COLOR = { ww1: '#8a6d3b', ww2: '#56603e', cold: '#3d5a80' };

// ---------- Recursos ----------
G.RES = ['food', 'steel', 'oil', 'gold'];
G.RES_NAME = { food: 'Comida', steel: 'Aço', oil: 'Petróleo', gold: 'Ouro', gems: 'Medalhas de Honra' };
G.RES_COLOR = { food: '#e9b949', steel: '#a9b4bf', oil: '#3b3f46', gold: '#ffd84a', gems: '#d94b3d' };

// ---------- Edifícios da base ----------
// cost/time = valores do nível 1; crescem por nível (ver G.buildCost / G.buildTime)
G.BUILDINGS = {
  hq:          { name: 'Quartel-General', desc: 'O centro de comando. Define o nível máximo dos outros edifícios e libera novos terrenos.', cost: { food: 300, steel: 300, oil: 150 }, time: 15, power: 250, max: 25 },
  defense:     { name: 'Fortificações', desc: 'Trincheiras, bunkers e arame farpado. Cada nível dá +3% de defesa à guarnição.', cost: { steel: 200, oil: 250 }, time: 12, power: 120, max: 25 },
  farm:        { name: 'Fazenda', desc: 'Produz comida para as tropas. Toque na bolha para coletar.', cost: { steel: 80, oil: 20 }, time: 6, power: 40, max: 25, prod: 'food' },
  steelmill:   { name: 'Siderúrgica', desc: 'Produz aço. Toque na bolha para coletar.', cost: { food: 80, oil: 20 }, time: 6, power: 40, max: 25, prod: 'steel' },
  oilwell:     { name: 'Poço de Petróleo', desc: 'Produz petróleo, essencial para blindados. Toque na bolha para coletar.', cost: { food: 100, steel: 100 }, time: 8, power: 45, max: 25, prod: 'oil' },
  mint:        { name: 'Banco Nacional', desc: 'Produz ouro, usado em tropas de elite e pesquisas avançadas.', cost: { food: 150, steel: 150, oil: 80 }, time: 10, power: 55, max: 25, prod: 'gold' },
  barracks:    { name: 'Quartel', desc: 'Treina infantaria. Nível 5 libera T2 (2ª Guerra), nível 10 libera T3 (Guerra Fria).', cost: { food: 120, steel: 120 }, time: 8, power: 60, max: 25, trains: 'inf' },
  artillery:   { name: 'Base de Artilharia', desc: 'Treina artilharia. Nível 5 libera T2, nível 10 libera T3.', cost: { food: 120, steel: 150 }, time: 8, power: 60, max: 25, trains: 'art' },
  tankfactory: { name: 'Fábrica de Blindados', desc: 'Produz blindados. Nível 5 libera T2, nível 10 libera T3.', cost: { food: 150, steel: 120, oil: 40 }, time: 9, power: 60, max: 25, trains: 'tnk' },
  hospital:    { name: 'Hospital de Campanha', desc: 'Guarda e cura tropas feridas. Cada nível aumenta a capacidade.', cost: { food: 100, steel: 150 }, time: 7, power: 50, max: 25 },
  lab:         { name: 'Centro de Pesquisa', desc: 'Desenvolve tecnologias. O nível limita o nível das pesquisas.', cost: { food: 200, steel: 200, oil: 100 }, time: 12, power: 80, max: 25 },
  command:     { name: 'Gabinete de Guerra', desc: 'Recruta comandantes. O nível define o nível máximo dos comandantes.', cost: { food: 150, steel: 100 }, time: 8, power: 50, max: 25 },
  depot:       { name: 'Depósito Blindado', desc: 'Protege recursos contra saques de nações inimigas.', cost: { steel: 150, oil: 100 }, time: 8, power: 40, max: 25 },
  embassy:     { name: 'Embaixada', desc: 'Liga você à aliança. Cada nível aumenta as ajudas recebidas por tarefa.', cost: { food: 200, steel: 200, oil: 100 }, time: 10, power: 60, max: 25 },
};

// Terrenos da base (coordenadas da grade isométrica). unlock = nível do QG necessário.
G.SLOTS = [
  { id: 'hq', type: 'hq', gx: 9, gy: 9, w: 3, d: 3, unlock: 0, start: 1 },
  { id: 'defense', type: 'defense', gx: 18.9, gy: 9, w: 1.2, d: 2.4, unlock: 0, start: 1 },
  { id: 'farm1', type: 'farm', gx: 4.5, gy: 13, w: 2, d: 2, unlock: 0, start: 1 },
  { id: 'steel1', type: 'steelmill', gx: 13, gy: 4.5, w: 2, d: 2, unlock: 0, start: 1 },
  { id: 'barracks', type: 'barracks', gx: 12.8, gy: 12.8, w: 2, d: 2, unlock: 0, start: 1 },
  { id: 'command', type: 'command', gx: 5.2, gy: 9.2, w: 2, d: 2, unlock: 1, start: 0 },
  { id: 'oil1', type: 'oilwell', gx: 9.5, gy: 4.2, w: 2, d: 2, unlock: 2, start: 0 },
  { id: 'hospital', type: 'hospital', gx: 9.3, gy: 13.6, w: 2, d: 2, unlock: 2, start: 0 },
  { id: 'artillery', type: 'artillery', gx: 5, gy: 5, w: 2, d: 2, unlock: 2, start: 0 },
  { id: 'lab', type: 'lab', gx: 13.2, gy: 8.6, w: 1.8, d: 2, unlock: 3, start: 0 },
  { id: 'depot', type: 'depot', gx: 2.2, gy: 10.6, w: 2, d: 2, unlock: 3, start: 0 },
  { id: 'tankfactory', type: 'tankfactory', gx: 16, gy: 13.2, w: 2, d: 2, unlock: 4, start: 0 },
  { id: 'farm2', type: 'farm', gx: 4.5, gy: 16, w: 2, d: 2, unlock: 4, start: 0 },
  { id: 'steel2', type: 'steelmill', gx: 16, gy: 4.6, w: 2, d: 2, unlock: 5, start: 0 },
  { id: 'mint', type: 'mint', gx: 9.3, gy: 1.4, w: 2, d: 2, unlock: 5, start: 0 },
  { id: 'embassy', type: 'embassy', gx: 13, gy: 16.2, w: 2, d: 2, unlock: 6, start: 0 },
  { id: 'farm3', type: 'farm', gx: 1.6, gy: 14, w: 2, d: 2, unlock: 8, start: 0 },
  { id: 'oil2', type: 'oilwell', gx: 6.6, gy: 1.6, w: 2, d: 2, unlock: 9, start: 0 },
];
G.TRAIN_BUILDING = { inf: 'barracks', art: 'artillery', tnk: 'tankfactory' };

G.buildCost = (type, lvl) => {
  const b = G.BUILDINGS[type], out = {}, k = Math.pow(1.62, lvl - 1);
  for (const r in b.cost) out[r] = Math.round(b.cost[r] * k / 10) * 10;
  if (lvl >= 4) out.gold = Math.round((b.cost.food || b.cost.steel || 100) * 0.25 * Math.pow(1.6, lvl - 4) / 10) * 10;
  return out;
};
G.buildTime = (type, lvl) => Math.round(G.BUILDINGS[type].time * Math.pow(1.5, lvl - 1));
// produção por minuto
G.prodRate = lvl => lvl <= 0 ? 0 : Math.round(45 * lvl * Math.pow(1.14, lvl - 1));
G.prodMul = { food: 1, steel: 1, oil: 0.6, gold: 0.3 };
G.trainCap = lvl => 20 + 15 * (lvl - 1) + Math.floor(lvl * lvl * 1.5);
G.hospitalCap = lvl => 150 + (lvl <= 0 ? 0 : 300 * lvl + 40 * lvl * lvl); // 150 = posto de primeiros socorros
G.protectCap = lvl => 2000 + lvl * 3000;

// ---------- Tropas ----------
// Blindados vencem Infantaria, Infantaria vence Artilharia, Artilharia vence Blindados (+30% de dano)
// T1 = 1ª Guerra, T2 = 2ª Guerra, T3 = Guerra Fria
G.TROOP_TYPES = ['inf', 'art', 'tnk'];
G.TROOP_NAME = { inf: 'Infantaria', art: 'Artilharia', tnk: 'Blindados' };
G.COUNTER = { tnk: 'inf', inf: 'art', art: 'tnk' };
G.TIER_ERA = ['ww1', 'ww2', 'cold'];
G.TROOPS = {
  inf: [
    { name: 'Soldado de Trincheira', atk: 10, def: 13, hp: 15, load: 12, speed: 0.55, cost: { food: 40, steel: 30 }, time: 0.6, power: 1 },
    { name: 'Fuzileiro', atk: 20, def: 26, hp: 28, load: 16, speed: 0.55, cost: { food: 90, steel: 70, oil: 20 }, time: 1.2, power: 3 },
    { name: 'Forças Especiais', atk: 38, def: 46, hp: 48, load: 20, speed: 0.6, cost: { food: 170, steel: 130, oil: 50, gold: 25 }, time: 2.4, power: 7 },
  ],
  art: [
    { name: 'Canhão de Campanha', atk: 13, def: 9, hp: 12, load: 10, speed: 0.45, cost: { steel: 50, oil: 20 }, time: 0.6, power: 1 },
    { name: 'Obuseiro', atk: 26, def: 18, hp: 22, load: 13, speed: 0.5, cost: { steel: 110, oil: 50, food: 20 }, time: 1.2, power: 3 },
    { name: 'Lança-Foguetes', atk: 50, def: 32, hp: 38, load: 16, speed: 0.6, cost: { steel: 200, oil: 90, food: 40, gold: 25 }, time: 2.4, power: 7 },
  ],
  tnk: [
    { name: 'Tanque Pioneiro', atk: 12, def: 10, hp: 14, load: 8, speed: 0.7, cost: { food: 30, steel: 30, oil: 25 }, time: 0.7, power: 1 },
    { name: 'Tanque Médio', atk: 24, def: 21, hp: 26, load: 10, speed: 0.85, cost: { food: 60, steel: 70, oil: 60 }, time: 1.4, power: 3 },
    { name: 'Carro de Combate', atk: 46, def: 38, hp: 46, load: 12, speed: 1.0, cost: { food: 100, steel: 140, oil: 110, gold: 30 }, time: 2.8, power: 7 },
  ],
};
G.TROOP_KEYS = [];
for (const t of G.TROOP_TYPES) for (let i = 0; i < 3; i++) G.TROOP_KEYS.push(t + (i + 1));
G.troopDef = key => G.TROOPS[key.slice(0, 3)][+key[3] - 1];
G.troopName = key => G.troopDef(key).name + ' T' + key[3];

// ---------- Comandantes (líderes de guerra históricos) ----------
G.RARITY = [
  { name: 'Comum', color: '#9aa7b0' },
  { name: 'Raro', color: '#3f8fd8' },
  { name: 'Épico', color: '#a35bd6' },
  { name: 'Lendário', color: '#f0a92e' },
];
// bonus: atk/def/hp por tipo ('all' = todas), gather = velocidade de coleta
// look: aparência do retrato desenhado (chapéu, bigode, charuto, óculos...)
G.HEROES = [
  // --- Comuns ---
  { id: 'pershing', name: 'John J. Pershing', rarity: 0, era: 'ww1', spec: 'inf', role: 'Infantaria · Ataque', from: 'Estados Unidos · 1860–1948',
    bio: 'Comandou a Força Expedicionária Americana na França em 1917–1918.',
    bonus: { atk_inf: 0.1, hp_inf: 0.05 }, skill: { name: 'Força Expedicionária', mult: 1.5 },
    look: { skin: '#f0c9a8', hair: '#bdbdbd', hat: 'peaked', hatColor: '#6b6a4a', band: '#4a4a35', uniform: '#6b6a4a', must: 'small' } },
  { id: 'haig', name: 'Douglas Haig', rarity: 0, era: 'ww1', spec: 'art', role: 'Artilharia · Ataque', from: 'Reino Unido · 1861–1928',
    bio: 'Comandante da Força Expedicionária Britânica na Frente Ocidental.',
    bonus: { atk_art: 0.1, def_art: 0.05 }, skill: { name: 'Barragem Rolante', mult: 1.5 },
    look: { skin: '#f2cdb0', hair: '#c9c2b5', hat: 'peaked', hatColor: '#8a7d5a', band: '#b3122e', uniform: '#8a7d5a', must: 'full' } },
  { id: 'montgomery', name: 'Bernard Montgomery', rarity: 0, era: 'ww2', spec: 'inf', role: 'Infantaria · Defesa', from: 'Reino Unido · 1887–1976',
    bio: 'Marechal de campo britânico; comandou o 8º Exército em El Alamein (1942).',
    bonus: { def_inf: 0.12, hp_inf: 0.08 }, skill: { name: 'Linha de El Alamein', mult: 1.5 },
    look: { skin: '#efc6a4', hair: '#8a7a6a', hat: 'beret', hatColor: '#2b2b2b', uniform: '#8a7d5a' } },
  { id: 'konev', name: 'Ivan Konev', rarity: 0, era: 'ww2', spec: 'tnk', role: 'Blindados · Ataque', from: 'União Soviética · 1897–1973',
    bio: 'Marechal soviético; comandou frentes na Ucrânia e na ofensiva final de 1945.',
    bonus: { atk_tnk: 0.1, hp_tnk: 0.06 }, skill: { name: 'Avanço Blindado', mult: 1.5 },
    look: { skin: '#eec09c', hair: '#d9c8b0', hat: 'none', bald: true, uniform: '#56603e', medals: true } },
  // --- Raros ---
  { id: 'mascarenhas', name: 'Mascarenhas de Moraes', rarity: 1, era: 'ww2', spec: 'inf', role: 'Infantaria · Equilíbrio', from: 'Brasil · 1883–1968',
    bio: 'Marechal que comandou a Força Expedicionária Brasileira (FEB) na Itália, incluindo Monte Castello (1945).',
    bonus: { atk_inf: 0.12, def_inf: 0.1, hp_inf: 0.05 }, skill: { name: 'A Cobra Vai Fumar', mult: 1.8 },
    look: { skin: '#e3b58e', hair: '#9a9a9a', hat: 'peaked', hatColor: '#5e6b45', band: '#2b5f2b', uniform: '#5e6b45', glasses: true } },
  { id: 'patton', name: 'George S. Patton', rarity: 1, era: 'ww2', spec: 'tnk', role: 'Blindados · Ataque', from: 'Estados Unidos · 1885–1945',
    bio: 'General americano conhecido pelas ofensivas blindadas rápidas na Europa.',
    bonus: { atk_tnk: 0.16, def_tnk: 0.05 }, skill: { name: 'Terceiro Exército', mult: 1.8 },
    look: { skin: '#f2cdb0', hair: '#cfcfcf', hat: 'helmet', hatColor: '#4f5a3a', uniform: '#6b6a4a' } },
  { id: 'degaulle', name: 'Charles de Gaulle', rarity: 1, era: 'ww2', spec: 'all', role: 'Suporte · Vida', from: 'França · 1890–1970',
    bio: 'General que liderou a França Livre durante a 2ª Guerra Mundial.',
    bonus: { hp_all: 0.12, def_all: 0.04 }, skill: { name: 'Apelo de 18 de Junho', mult: 1.5 },
    look: { skin: '#f0c9a8', hair: '#3a3a3a', hat: 'kepi', hatColor: '#c8a04a', uniform: '#5a5f4a', must: 'small' } },
  { id: 'foch', name: 'Ferdinand Foch', rarity: 1, era: 'ww1', spec: 'all', role: 'Defesa · Tudo', from: 'França · 1851–1929',
    bio: 'Marechal francês, comandante supremo aliado em 1918.',
    bonus: { def_all: 0.1, atk_all: 0.04 }, skill: { name: 'Ofensiva dos Cem Dias', mult: 1.8 },
    look: { skin: '#f0c9a8', hair: '#e8e8e8', hat: 'kepi', hatColor: '#b3122e', uniform: '#4a5a7a', must: 'full' } },
  // --- Épicos ---
  { id: 'zhukov', name: 'Georgy Zhukov', rarity: 2, era: 'ww2', spec: 'all', role: 'Ataque · Tudo', from: 'União Soviética · 1896–1974',
    bio: 'Marechal soviético; atuou em Moscou, Stalingrado e Berlim.',
    bonus: { atk_all: 0.14, hp_all: 0.05 }, skill: { name: 'Operação Urano', mult: 2.4 },
    look: { skin: '#ebbd98', hair: '#4a3a2a', hat: 'peaked', hatColor: '#56603e', band: '#b3122e', uniform: '#56603e', medals: true } },
  { id: 'eisenhower', name: 'Dwight D. Eisenhower', rarity: 2, era: 'ww2', spec: 'all', role: 'Liderança · Defesa', from: 'Estados Unidos · 1890–1969',
    bio: 'Comandante supremo aliado na Europa; coordenou o Dia D (1944). Depois, presidente dos EUA na Guerra Fria.',
    bonus: { def_all: 0.12, hp_all: 0.08 }, skill: { name: 'Dia D', mult: 2.2 },
    look: { skin: '#f3d0b2', hair: '#e0cfb5', hat: 'garrison', hatColor: '#6b6a4a', uniform: '#6b6a4a', bald: true } },
  { id: 'roosevelt', name: 'Franklin D. Roosevelt', rarity: 2, era: 'ww2', spec: 'gather', role: 'Economia · Coleta', from: 'Estados Unidos · 1882–1945',
    bio: 'Presidente dos EUA durante a maior parte da guerra; chamou o país de "Arsenal da Democracia".',
    bonus: { gather: 0.5, def_all: 0.05 }, skill: { name: 'Arsenal da Democracia', mult: 1.6 },
    look: { skin: '#f2cdb0', hair: '#9a9a9a', hat: 'none', uniform: '#2b3448', suit: true, glasses: true, holder: true } },
  { id: 'ataturk', name: 'Mustafa Kemal Atatürk', rarity: 2, era: 'ww1', spec: 'inf', role: 'Infantaria · Defesa', from: 'Turquia · 1881–1938',
    bio: 'Comandante otomano em Galípoli (1915) e fundador da Turquia moderna.',
    bonus: { def_inf: 0.18, atk_inf: 0.08 }, skill: { name: 'Defesa de Galípoli', mult: 2.3 },
    look: { skin: '#f0c9a8', hair: '#c9a96a', hat: 'kalpak', hatColor: '#3a2e26', uniform: '#6b6a4a' } },
  { id: 'macarthur', name: 'Douglas MacArthur', rarity: 2, era: 'cold', spec: 'art', role: 'Artilharia · Ataque', from: 'Estados Unidos · 1880–1964',
    bio: 'General no Pacífico na 2ª Guerra e comandante da ONU na Guerra da Coreia (Inchon, 1950).',
    bonus: { atk_art: 0.2, hp_art: 0.06 }, skill: { name: 'Desembarque em Inchon', mult: 2.4 },
    look: { skin: '#f0c9a8', hair: '#3a3a3a', hat: 'peaked', hatColor: '#6b6a4a', band: '#c8a04a', uniform: '#c9b98a', shades: true, pipe: true } },
  { id: 'giap', name: 'Võ Nguyên Giáp', rarity: 2, era: 'cold', spec: 'art', role: 'Artilharia · Emboscada', from: 'Vietnã · 1911–2013',
    bio: 'General vietnamita; comandou em Dien Bien Phu (1954) e na Guerra do Vietnã.',
    bonus: { atk_art: 0.16, def_all: 0.06, hp_art: 0.06 }, skill: { name: 'Dien Bien Phu', mult: 2.3 },
    look: { skin: '#e6c08f', hair: '#1e1e1e', hat: 'pith', hatColor: '#5e6b45', uniform: '#5e6b45' } },
  // --- Lendários ---
  { id: 'stalin', name: 'Joseph Stalin', rarity: 3, era: 'ww2', spec: 'inf', role: 'Infantaria · Ataque', from: 'União Soviética · 1878–1953',
    bio: 'Líder da União Soviética de 1924 a 1953, incluindo a 2ª Guerra e o início da Guerra Fria. Seu regime foi marcado por repressão em massa.',
    bonus: { atk_inf: 0.25, hp_inf: 0.15, def_all: 0.06 }, skill: { name: 'Inverno Implacável', mult: 3.2 },
    look: { skin: '#e8b994', hair: '#3a2a1e', hat: 'peaked', hatColor: '#8a8160', band: '#8a8160', uniform: '#8a8160', must: 'big' } },
  { id: 'churchill', name: 'Winston Churchill', rarity: 3, era: 'ww2', spec: 'all', role: 'Defesa · Tudo', from: 'Reino Unido · 1874–1965',
    bio: 'Primeiro-ministro britânico durante a 2ª Guerra Mundial; cunhou a expressão "Cortina de Ferro".',
    bonus: { def_all: 0.2, hp_all: 0.14 }, skill: { name: 'Jamais nos Renderemos', mult: 3.0 },
    look: { skin: '#f4cfb6', hair: '#d9b48a', hat: 'bowler', hatColor: '#1e1e1e', uniform: '#22252e', suit: true, cigar: true, round: true } },
  { id: 'kennedy', name: 'John F. Kennedy', rarity: 3, era: 'cold', spec: 'art', role: 'Artilharia · Ataque', from: 'Estados Unidos · 1917–1963',
    bio: 'Presidente dos EUA durante a Crise dos Mísseis de Cuba (1962).',
    bonus: { atk_art: 0.28, def_all: 0.08, hp_art: 0.08 }, skill: { name: 'Treze Dias', mult: 3.3 },
    look: { skin: '#f2cdb0', hair: '#7a4a24', hat: 'none', uniform: '#1f2433', suit: true, tie: '#2d3f7a', volume: true } },
  { id: 'khrushchev', name: 'Nikita Khrushchev', rarity: 3, era: 'cold', spec: 'tnk', role: 'Blindados · Ataque', from: 'União Soviética · 1894–1971',
    bio: 'Líder soviético entre 1953 e 1964, durante a Crise dos Mísseis de Cuba.',
    bonus: { atk_tnk: 0.28, hp_tnk: 0.12, atk_all: 0.04 }, skill: { name: 'Corrida Espacial', mult: 3.3 },
    look: { skin: '#f0c4a4', hair: '#cfcfcf', hat: 'none', bald: true, round: true, uniform: '#2a2c33', suit: true, tie: '#7a1f1f', medals: true } },
];
G.heroById = id => G.HEROES.find(h => h.id === id);
G.heroXpNeed = lvl => Math.round(80 * Math.pow(lvl, 1.6));
G.STAR_COST = [10, 20, 40, 80, 160];

// ---------- Pesquisa ----------
G.RESEARCH = [
  { id: 'agri', name: 'Mecanização Agrícola', desc: '+10% produção de comida', per: 0.1, cost: { food: 300, steel: 200 }, time: 15 },
  { id: 'metal', name: 'Metalurgia', desc: '+10% produção de aço', per: 0.1, cost: { food: 200, steel: 300 }, time: 15 },
  { id: 'refine', name: 'Refino', desc: '+10% produção de petróleo', per: 0.1, cost: { food: 250, steel: 250, oil: 100 }, time: 18 },
  { id: 'economy', name: 'Economia de Guerra', desc: '+10% produção de ouro', per: 0.1, cost: { food: 300, steel: 300, oil: 200 }, time: 22 },
  { id: 'build', name: 'Engenharia Militar', desc: '+8% velocidade de construção', per: 0.08, cost: { steel: 400, oil: 200 }, time: 25 },
  { id: 'drill', name: 'Doutrina de Treino', desc: '+8% velocidade de treino', per: 0.08, cost: { food: 400, steel: 200 }, time: 25 },
  { id: 'ballistics', name: 'Balística', desc: '+5% ataque das tropas', per: 0.05, cost: { food: 300, steel: 300, oil: 150 }, time: 30 },
  { id: 'armor', name: 'Blindagem Composta', desc: '+5% defesa das tropas', per: 0.05, cost: { food: 300, steel: 300, oil: 150 }, time: 30 },
  { id: 'logistics', name: 'Ferrovias e Logística', desc: '+10% velocidade de marcha', per: 0.1, cost: { food: 400, steel: 400 }, time: 28 },
  { id: 'gathering', name: 'Prospecção', desc: '+10% velocidade de coleta', per: 0.1, cost: { food: 300, steel: 300 }, time: 24 },
  { id: 'medicine', name: 'Penicilina', desc: '+15% velocidade de cura', per: 0.15, cost: { food: 400, oil: 200 }, time: 24 },
  { id: 'radio', name: 'Rádio e Radar', desc: '+10% tropas por marcha', per: 0.1, cost: { food: 500, steel: 500, oil: 250 }, time: 35 },
];
G.RESEARCH_MAX = 10;
G.researchCost = (r, lvl) => {
  const out = {}, k = Math.pow(1.75, lvl - 1);
  for (const x in r.cost) out[x] = Math.round(r.cost[x] * k / 10) * 10;
  if (lvl >= 3) out.gold = Math.round(100 * Math.pow(1.8, lvl - 3) / 10) * 10;
  return out;
};
G.researchTime = (r, lvl) => Math.round(r.time * Math.pow(1.55, lvl - 1));

// ---------- Itens ----------
G.ITEMS = {
  sp1: { name: 'Aceleração 1 min', kind: 'speed', sec: 60, price: 5 },
  sp5: { name: 'Aceleração 5 min', kind: 'speed', sec: 300, price: 20 },
  sp15: { name: 'Aceleração 15 min', kind: 'speed', sec: 900, price: 50 },
  sp60: { name: 'Aceleração 1 h', kind: 'speed', sec: 3600, price: 150 },
  food1: { name: 'Ração de Campanha (2.000 comida)', kind: 'res', res: 'food', amt: 2000, price: 20 },
  steel1: { name: 'Lote de Aço (2.000)', kind: 'res', res: 'steel', amt: 2000, price: 20 },
  oil1: { name: 'Barris de Petróleo (1.000)', kind: 'res', res: 'oil', amt: 1000, price: 25 },
  gold1: { name: 'Barra de Ouro (500)', kind: 'res', res: 'gold', amt: 500, price: 40 },
  xp1: { name: 'Manual de Tática (+600 XP)', kind: 'xp', amt: 600, price: 30 },
  token: { name: 'Ordem de Convocação', kind: 'token', price: 100 },
  shield: { name: 'Cessar-Fogo (30 min)', kind: 'shield', sec: 1800, price: 120 },
};

// ---------- Mapa-múndi ----------
G.MAP = 72;
G.NODE = {
  food: { name: 'Fazenda Abandonada', rate: 25 },
  steel: { name: 'Ferro-Velho', rate: 22 },
  oil: { name: 'Campo de Petróleo', rate: 14 },
  gold: { name: 'Mina de Ouro', rate: 6 },
};
// "Monstros" do gênero viram alvos PvE da época
G.MONSTERS = [
  { min: 1, max: 3, name: 'Milícia Rebelde', kind: 'militia' },
  { min: 4, max: 6, name: 'Comboio de Saqueadores', kind: 'convoy' },
  { min: 7, max: 9, name: 'Bunker Fortificado', kind: 'bunker' },
  { min: 10, max: 12, name: 'Colosso Blindado', kind: 'colossus' },
];
G.monsterKind = lvl => G.MONSTERS.find(m => lvl >= m.min && lvl <= m.max) || G.MONSTERS[3];
G.AI_NAMES = ['República de Valmor', 'Federação de Dunhaven', 'Império de Corvália', 'Liga de Ostremar', 'União de Brumafria', 'Pacto de Pedralta', 'Coroa de Solenne', 'Junta de Karnhold'];
G.AI_COLORS = ['#c0392b', '#8e44ad', '#d35400', '#16a085', '#34495e', '#b03a6b', '#7f8c3a', '#6d4c41'];
G.ALLIANCES = [
  { tag: '7XK', name: 'Pacto dos Sete', desc: 'Aliança ativa e amigável. Ajuda rápida em construções.', members: 38 },
  { tag: 'FRN', name: 'Frente do Norte', desc: 'Focada em combate e caça a Colossos.', members: 44 },
  { tag: 'CDF', name: 'Cortina de Ferro', desc: 'Focada em economia, pesquisa e defesa.', members: 29 },
];
G.CHAT_LINES = [
  'Alguém ajuda nas minhas construções?', 'Colosso nível 11 perto de 40,22!', 'Bom dia, comandantes!', 'Coletem petróleo nos campos perto do centro.',
  'Valmor atacou de novo, usem Cessar-Fogo!', 'Acabei de tirar o Churchill!!', 'Quem quer atacar bunkers comigo?', 'Lembrem: blindados vencem infantaria.',
  'GG na defesa ontem', 'Subindo o QG pro 10 finalmente', 'Qual a melhor formação contra blindados?', 'Artilharia acaba com tanque, infantaria acaba com artilharia!',
  'Stalin com infantaria T2 está muito forte', 'Kennedy + artilharia é uma combinação ótima', 'Alguém tem Ordem de Convocação sobrando?',
];

// ---------- Missões ----------
const lv = (s, id) => (s.b[id] && s.b[id].lvl) || 0;
const troopsTotal = s => G.TROOP_KEYS.reduce((a, k) => a + (s.troops[k] || 0), 0);
G.QUESTS = [
  { text: 'Colete recursos da Fazenda', check: s => s.stats.collected > 0, reward: { food: 500, steel: 500 } },
  { text: 'Construa o Gabinete de Guerra', check: s => lv(s, 'command') >= 1, reward: { food: 600, steel: 600 } },
  { text: 'Recrute um comandante no Gabinete de Guerra', check: s => s.heroes.length >= 2, reward: { gems: 50 } },
  { text: 'Treine 30 tropas', check: s => s.stats.trained >= 30, reward: { food: 1000, steel: 800 } },
  { text: 'Melhore o Quartel-General para o nível 2', check: s => lv(s, 'hq') >= 2, reward: { food: 1200, steel: 1200, oil: 300, items: { sp5: 2 } } },
  { text: 'Derrote uma Milícia Rebelde no mapa', check: s => s.stats.kills >= 1, reward: { gems: 80, items: { xp1: 1 } } },
  { text: 'Envie uma marcha de coleta', check: s => s.stats.gathers >= 1, reward: { food: 1500, oil: 500 } },
  { text: 'Construa o Poço de Petróleo', check: s => lv(s, 'oil1') >= 1, reward: { steel: 1500, oil: 800 } },
  { text: 'Melhore as Fortificações para o nível 2', check: s => lv(s, 'defense') >= 2, reward: { oil: 1200, items: { sp5: 2 } } },
  { text: 'Melhore o Quartel-General para o nível 3', check: s => lv(s, 'hq') >= 3, reward: { food: 3000, steel: 3000, oil: 1000, gems: 100 } },
  { text: 'Construa o Centro de Pesquisa', check: s => lv(s, 'lab') >= 1, reward: { food: 2000, steel: 2000 } },
  { text: 'Conclua uma pesquisa', check: s => Object.values(s.research).some(v => v > 0), reward: { items: { sp15: 1 }, gems: 60 } },
  { text: 'Entre em uma aliança', check: s => !!s.alliance, reward: { gems: 150 } },
  { text: 'Tenha 300 tropas', check: s => troopsTotal(s) >= 300, reward: { food: 5000, steel: 4000, oil: 2000 } },
  { text: 'Vença 5 batalhas no mapa', check: s => s.stats.kills >= 5, reward: { gems: 150, items: { token: 1 } } },
  { text: 'Melhore o Quartel-General para o nível 5', check: s => lv(s, 'hq') >= 5, reward: { food: 10000, steel: 10000, oil: 5000, gold: 1500, gems: 200 } },
  { text: 'Ataque uma nação rival e vença', check: s => s.stats.pvpWins >= 1, reward: { gems: 200, items: { sp60: 1 } } },
  { text: 'Alcance 20.000 de poder', check: s => G.power(s) >= 20000, reward: { gems: 300, items: { token: 2 } } },
  { text: 'Melhore o Quartel-General para o nível 8', check: s => lv(s, 'hq') >= 8, reward: { gems: 400, gold: 5000, items: { sp60: 2 } } },
  { text: 'Destrua um Colosso Blindado', check: s => s.stats.bossKills >= 1, reward: { gems: 600, items: { token: 3 } } },
  { text: 'Melhore o Quartel-General para o nível 12', check: s => lv(s, 'hq') >= 12, reward: { gems: 1000, items: { sp60: 3 } } },
];

// ---------- História ----------
// Capítulos liberados pelo progresso (cond). O primeiro aparece ao começar.
G.STORY = [
  { title: 'Capítulo 1 · A Fenda do Tempo', era: 'ww1', cond: () => true,
    text: ['Novembro de 1918. No último dia de combate da Grande Guerra, um clarão branco atravessa as trincheiras da Frente Ocidental. Quando a fumaça baixa, o mundo não é mais o mesmo.',
      'A Fenda do Tempo misturou três épocas em uma só: a 1ª Guerra Mundial, a 2ª Guerra e a Guerra Fria. Marechais, generais e chefes de Estado de 1914 a 1991 acordaram no mesmo continente, dividido entre sete potências: o 7x Kingdom.',
      'Você comanda uma base em ruínas. O Marechal Mascarenhas de Moraes, da FEB, se apresenta para o serviço. Reconstrua o Quartel-General, colete recursos e treine seus primeiros soldados.'] },
  { title: 'Capítulo 2 · Ecos das Trincheiras', era: 'ww1', cond: s => G.castle(s) >= 3,
    text: ['Os veteranos da 1ª Guerra trazem lições aprendidas a muito custo: metralhadoras, arame farpado e artilharia mudaram a guerra para sempre.',
      'Foch, Pershing, Haig e Atatürk foram vistos nas linhas de frente. Recrute-os no Gabinete de Guerra e lembre-se do triângulo: blindados vencem infantaria, infantaria vence artilharia e artilharia vence blindados.'] },
  { title: 'Capítulo 3 · Guerra Relâmpago', era: 'ww2', cond: s => G.castle(s) >= 5,
    text: ['Os comandantes da 2ª Guerra mudam o ritmo do conflito: tanques, rádio e aviação. As nações rivais perceberam o seu crescimento e as primeiras ofensivas já estão a caminho.',
      'Reforce as Fortificações, mantenha tropas na base e guarde recursos no Depósito Blindado. Quando estiver pronto, leve a guerra até eles.'] },
  { title: 'Capítulo 4 · A Cortina de Ferro', era: 'cold', cond: s => G.castle(s) >= 8,
    text: ['O continente se divide em blocos. Espiões, corrida armamentista e alianças decidem quem sobrevive. Kennedy e Khrushchev, frente a frente outra vez, sabem que um erro pode custar tudo.',
      'Nenhuma potência vence sozinha: fortaleça sua aliança, peça ajuda nas construções e enfrente os Colossos Blindados que saem da Fenda.'] },
  { title: 'Capítulo 5 · O Colosso', era: 'cold', cond: s => s.stats.bossKills >= 1,
    text: ['O Colosso Blindado caiu. Entre os destroços, seus engenheiros encontram um fragmento da própria Fenda do Tempo, ainda pulsando.',
      'Pode ser o caminho de volta para casa dos comandantes ou a chave para unir as sete potências. A história continua…'] },
];
