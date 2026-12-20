-- 7x Kingdom — dados do jogo (compartilhado entre servidor e cliente)
-- Ambientação: 1ª Guerra Mundial, 2ª Guerra Mundial e Guerra Fria (1914–1991).
local D = {}

D.ERAS = { ww1 = "1ª Guerra Mundial", ww2 = "2ª Guerra Mundial", cold = "Guerra Fria" }
D.ERA_SHORT = { ww1 = "1ª Guerra", ww2 = "2ª Guerra", cold = "Guerra Fria" }
D.ERA_COLOR = { ww1 = "#8a6d3b", ww2 = "#56603e", cold = "#3d5a80" }

-- ---------- Recursos ----------
D.RES = { "food", "steel", "oil", "gold" }
D.RES_NAME = { food = "Comida", steel = "Aço", oil = "Petróleo", gold = "Ouro", gems = "Diamantes" }
D.RES_ICON = { food = "🌾", steel = "🔩", oil = "🛢️", gold = "🪙", gems = "💎" }
D.RES_COLOR = { food = "#e9b949", steel = "#a9b4bf", oil = "#3b3f46", gold = "#ffd84a", gems = "#7fd6ff" }

-- ---------- Edifícios da base ----------
-- cost/time = valores do nível 1 (time em segundos); crescem por nível
D.BUILDINGS = {
	hq = { name = "Quartel-General", desc = "O centro de comando. Define o nível máximo dos outros edifícios e libera novos terrenos.", cost = { food = 300, steel = 300, oil = 150 }, time = 15, power = 250, max = 25 },
	defense = { name = "Fortificações", desc = "Trincheiras, bunkers e arame farpado. Cada nível dá +3% de defesa à guarnição.", cost = { steel = 200, oil = 250 }, time = 12, power = 120, max = 25 },
	farm = { name = "Fazenda", desc = "Produz comida para as tropas. Toque na bolha para coletar.", cost = { steel = 80, oil = 20 }, time = 6, power = 40, max = 25, prod = "food" },
	steelmill = { name = "Siderúrgica", desc = "Produz aço. Toque na bolha para coletar.", cost = { food = 80, oil = 20 }, time = 6, power = 40, max = 25, prod = "steel" },
	oilwell = { name = "Poço de Petróleo", desc = "Produz petróleo, essencial para blindados.", cost = { food = 100, steel = 100 }, time = 8, power = 45, max = 25, prod = "oil" },
	mint = { name = "Banco Nacional", desc = "Produz ouro, usado em tropas de elite e pesquisas avançadas.", cost = { food = 150, steel = 150, oil = 80 }, time = 10, power = 55, max = 25, prod = "gold" },
	barracks = { name = "Quartel", desc = "Treina infantaria. Nível 5 libera T2 (2ª Guerra), nível 10 libera T3 (Guerra Fria).", cost = { food = 120, steel = 120 }, time = 8, power = 60, max = 25, trains = "inf" },
	artillery = { name = "Base de Artilharia", desc = "Treina artilharia. Nível 5 libera T2, nível 10 libera T3.", cost = { food = 120, steel = 150 }, time = 8, power = 60, max = 25, trains = "art" },
	tankfactory = { name = "Fábrica de Blindados", desc = "Produz blindados. Nível 5 libera T2, nível 10 libera T3.", cost = { food = 150, steel = 120, oil = 40 }, time = 9, power = 60, max = 25, trains = "tnk" },
	hospital = { name = "Hospital de Campanha", desc = "Guarda e cura tropas feridas. Cada nível aumenta a capacidade.", cost = { food = 100, steel = 150 }, time = 7, power = 50, max = 25 },
	lab = { name = "Centro de Pesquisa", desc = "Desenvolve tecnologias. O nível limita o nível das pesquisas.", cost = { food = 200, steel = 200, oil = 100 }, time = 12, power = 80, max = 25 },
	command = { name = "Gabinete de Guerra", desc = "Recruta comandantes. O nível define o nível máximo dos comandantes.", cost = { food = 150, steel = 100 }, time = 8, power = 50, max = 25 },
	depot = { name = "Depósito Blindado", desc = "Protege recursos contra saques de nações inimigas.", cost = { steel = 150, oil = 100 }, time = 8, power = 40, max = 25 },
	arsenal = { name = "Arsenal", desc = "Forja equipamentos para todo o exército: armas, capacetes, uniformes, botas e acessórios. Cada nível deixa a forja 3% mais rápida.", cost = { food = 180, steel = 220, oil = 120 }, time = 11, power = 70, max = 25 },
	embassy = { name = "Embaixada", desc = "Liga você à aliança. Cada nível aumenta as ajudas recebidas por tarefa.", cost = { food = 200, steel = 200, oil = 100 }, time = 10, power = 60, max = 25 },
} :: { [string]: any } -- anotado: a tabela inteira pesava no verificador de tipos do Game.luau

-- Terrenos da base (grade; 1 unidade = 1 célula). unlock = nível do QG necessário.
D.SLOTS = {
	{ id = "hq", type = "hq", gx = 9, gy = 9, w = 3, d = 3, unlock = 0, start = 1 },
	{ id = "defense", type = "defense", gx = 18.9, gy = 9, w = 1.2, d = 2.4, unlock = 0, start = 1 },
	{ id = "farm1", type = "farm", gx = 4.5, gy = 13, w = 2, d = 2, unlock = 0, start = 1 },
	{ id = "steel1", type = "steelmill", gx = 13, gy = 4.5, w = 2, d = 2, unlock = 0, start = 1 },
	{ id = "barracks", type = "barracks", gx = 12.8, gy = 12.8, w = 2, d = 2, unlock = 0, start = 1 },
	{ id = "command", type = "command", gx = 5.2, gy = 9.2, w = 2, d = 2, unlock = 1, start = 0 },
	{ id = "oil1", type = "oilwell", gx = 9.5, gy = 4.2, w = 2, d = 2, unlock = 2, start = 0 },
	{ id = "hospital", type = "hospital", gx = 9.3, gy = 13.6, w = 2, d = 2, unlock = 2, start = 0 },
	{ id = "artillery", type = "artillery", gx = 5, gy = 5, w = 2, d = 2, unlock = 2, start = 0 },
	{ id = "lab", type = "lab", gx = 13.2, gy = 8.6, w = 1.8, d = 2, unlock = 3, start = 0 },
	{ id = "depot", type = "depot", gx = 2.2, gy = 10.6, w = 2, d = 2, unlock = 3, start = 0 },
	{ id = "tankfactory", type = "tankfactory", gx = 16, gy = 13.2, w = 2, d = 2, unlock = 4, start = 0 },
	{ id = "farm2", type = "farm", gx = 4.5, gy = 16, w = 2, d = 2, unlock = 4, start = 0 },
	{ id = "steel2", type = "steelmill", gx = 16, gy = 4.6, w = 2, d = 2, unlock = 5, start = 0 },
	{ id = "mint", type = "mint", gx = 9.3, gy = 1.4, w = 2, d = 2, unlock = 5, start = 0 },
	{ id = "arsenal", type = "arsenal", gx = 18.6, gy = 12.2, w = 2, d = 2, unlock = 5, start = 0 },
	{ id = "embassy", type = "embassy", gx = 13, gy = 16.2, w = 2, d = 2, unlock = 6, start = 0 },
	{ id = "farm3", type = "farm", gx = 1.6, gy = 14, w = 2, d = 2, unlock = 8, start = 0 },
	{ id = "oil2", type = "oilwell", gx = 6.6, gy = 1.6, w = 2, d = 2, unlock = 9, start = 0 },
}
D.SLOT_BY_ID = {}
for _, sl in D.SLOTS do
	D.SLOT_BY_ID[sl.id] = sl
end
D.TRAIN_BUILDING = { inf = "barracks", art = "artillery", tnk = "tankfactory" }

local function round10(x)
	return math.floor(x / 10 + 0.5) * 10
end
D.round10 = round10

function D.buildCost(btype: string, lvl: number)
	local b = D.BUILDINGS[btype]
	local out = {}
	local k = 1.62 ^ (lvl - 1)
	for r, v in b.cost do
		out[r] = round10(v * k)
	end
	if lvl >= 4 then
		out.gold = round10((b.cost.food or b.cost.steel or 100) * 0.25 * 1.6 ^ (lvl - 4))
	end
	return out
end
function D.buildTime(btype: string, lvl: number)
	return math.floor(D.BUILDINGS[btype].time * 1.5 ^ (lvl - 1) + 0.5)
end
-- produção por minuto
function D.prodRate(lvl: number)
	if lvl <= 0 then
		return 0
	end
	return math.floor(45 * lvl * 1.14 ^ (lvl - 1) + 0.5)
end
D.PROD_MUL = { food = 1, steel = 1, oil = 0.6, gold = 0.3 }
function D.trainCap(lvl: number)
	return 20 + 15 * (lvl - 1) + math.floor(lvl * lvl * 1.5)
end
function D.hospitalCap(lvl: number)
	if lvl <= 0 then
		return 150
	end
	return 150 + 300 * lvl + 40 * lvl * lvl
end
function D.protectCap(lvl: number)
	return 2000 + lvl * 3000
end

-- ---------- Tropas ----------
-- Blindados vencem Infantaria, Infantaria vence Artilharia, Artilharia vence Blindados
-- T1 = 1ª Guerra, T2 = 2ª Guerra, T3 = Guerra Fria
D.TROOP_TYPES = { "inf", "art", "tnk" }
D.TROOP_NAME = { inf = "Infantaria", art = "Artilharia", tnk = "Blindados" }
D.COUNTER = { tnk = "inf", inf = "art", art = "tnk" }
D.TIER_ERA = { "ww1", "ww2", "cold" }
D.TROOPS = {
	inf = {
		{ name = "Soldado de Trincheira", atk = 10, def = 13, hp = 15, load = 12, speed = 0.55, cost = { food = 40, steel = 30 }, time = 0.6, power = 1 },
		{ name = "Fuzileiro", atk = 20, def = 26, hp = 28, load = 16, speed = 0.55, cost = { food = 90, steel = 70, oil = 20 }, time = 1.2, power = 3 },
		{ name = "Forças Especiais", atk = 38, def = 46, hp = 48, load = 20, speed = 0.6, cost = { food = 170, steel = 130, oil = 50, gold = 25 }, time = 2.4, power = 7 },
	},
	art = {
		{ name = "Canhão de Campanha", atk = 13, def = 9, hp = 12, load = 10, speed = 0.45, cost = { steel = 50, oil = 20 }, time = 0.6, power = 1 },
		{ name = "Obuseiro", atk = 26, def = 18, hp = 22, load = 13, speed = 0.5, cost = { steel = 110, oil = 50, food = 20 }, time = 1.2, power = 3 },
		{ name = "Lança-Foguetes", atk = 50, def = 32, hp = 38, load = 16, speed = 0.6, cost = { steel = 200, oil = 90, food = 40, gold = 25 }, time = 2.4, power = 7 },
	},
	tnk = {
		{ name = "Tanque Pioneiro", atk = 12, def = 10, hp = 14, load = 8, speed = 0.7, cost = { food = 30, steel = 30, oil = 25 }, time = 0.7, power = 1 },
		{ name = "Tanque Médio", atk = 24, def = 21, hp = 26, load = 10, speed = 0.85, cost = { food = 60, steel = 70, oil = 60 }, time = 1.4, power = 3 },
		{ name = "Carro de Combate", atk = 46, def = 38, hp = 46, load = 12, speed = 1.0, cost = { food = 100, steel = 140, oil = 110, gold = 30 }, time = 2.8, power = 7 },
	},
}
D.TROOP_KEYS = {}
for _, t in D.TROOP_TYPES do
	for i = 1, 3 do
		table.insert(D.TROOP_KEYS, t .. i)
	end
end
D.TROOP_BY_KEY = {}
for _, k in D.TROOP_KEYS do
	D.TROOP_BY_KEY[k] = true
end
function D.troopType(key: string): string
	return string.sub(key, 1, 3)
end
function D.troopTier(key: string): number
	return tonumber(string.sub(key, 4, 4)) or 1
end
function D.troopDef(key: string)
	return D.TROOPS[D.troopType(key)][D.troopTier(key)]
end
function D.troopName(key: string)
	return D.troopDef(key).name .. " T" .. D.troopTier(key)
end

-- ---------- Comandantes (líderes de guerra históricos) ----------
D.RARITY = {
	[0] = { name = "Comum", color = "#9aa7b0" },
	[1] = { name = "Raro", color = "#3f8fd8" },
	[2] = { name = "Épico", color = "#a35bd6" },
	[3] = { name = "Lendário", color = "#f0a92e" },
}
-- bonus: atk/def/hp por tipo ("all" = todas), gather = coleta, march = velocidade de marcha
-- look: aparência do retrato (chapéu, bigode, charuto, óculos...)
D.HEROES = {
	-- Comuns
	{ id = "pershing", name = "John J. Pershing", rarity = 0, era = "ww1", spec = "inf", role = "Infantaria · Ataque", from = "Estados Unidos · 1860–1948",
		bio = "Comandou a Força Expedicionária Americana na França em 1917–1918.",
		bonus = { atk_inf = 0.1, hp_inf = 0.05 }, skill = { name = "Força Expedicionária", mult = 1.5 },
		look = { skin = "#f0c9a8", hair = "#bdbdbd", hat = "peaked", hatColor = "#6b6a4a", band = "#4a4a35", uniform = "#6b6a4a", must = "small" } },
	{ id = "haig", name = "Douglas Haig", rarity = 0, era = "ww1", spec = "art", role = "Artilharia · Ataque", from = "Reino Unido · 1861–1928",
		bio = "Comandante da Força Expedicionária Britânica na Frente Ocidental.",
		bonus = { atk_art = 0.1, def_art = 0.05 }, skill = { name = "Barragem Rolante", mult = 1.5 },
		look = { skin = "#f2cdb0", hair = "#c9c2b5", hat = "peaked", hatColor = "#8a7d5a", band = "#b3122e", uniform = "#8a7d5a", must = "full" } },
	{ id = "montgomery", name = "Bernard Montgomery", rarity = 0, era = "ww2", spec = "inf", role = "Infantaria · Defesa", from = "Reino Unido · 1887–1976",
		bio = "Marechal de campo britânico; comandou o 8º Exército em El Alamein (1942).",
		bonus = { def_inf = 0.12, hp_inf = 0.08 }, skill = { name = "Linha de El Alamein", mult = 1.5 },
		look = { skin = "#efc6a4", hair = "#8a7a6a", hat = "beret", hatColor = "#2b2b2b", uniform = "#8a7d5a" } },
	{ id = "konev", name = "Ivan Konev", rarity = 0, era = "ww2", spec = "tnk", role = "Blindados · Ataque", from = "União Soviética · 1897–1973",
		bio = "Marechal soviético; comandou frentes na Ucrânia e na ofensiva final de 1945.",
		bonus = { atk_tnk = 0.1, hp_tnk = 0.06 }, skill = { name = "Avanço Blindado", mult = 1.5 },
		look = { skin = "#eec09c", hair = "#d9c8b0", hat = "none", bald = true, uniform = "#56603e", medals = true } },
	{ id = "joffre", name = "Joseph Joffre", rarity = 0, era = "ww1", spec = "inf", role = "Infantaria · Defesa", from = "França · 1852–1931",
		bio = "Comandante-chefe do exército francês no início da Primeira Guerra; dirigiu a Primeira Batalha do Marne (1914).",
		bonus = { def_inf = 0.1, hp_inf = 0.06 }, skill = { name = "Táxis do Marne", mult = 1.5 },
		look = { skin = "#f0c9a8", hair = "#e8e8e8", hat = "kepi", hatColor = "#b3122e", uniform = "#3a4a6a", must = "big", volume = true } },
	{ id = "brusilov", name = "Aleksei Brusilov", rarity = 0, era = "ww1", spec = "art", role = "Artilharia · Ataque", from = "Rússia · 1853–1926",
		bio = "General russo; em 1916 liderou a Ofensiva Brusilov, com bombardeios curtos e ataques numa frente larga.",
		bonus = { atk_art = 0.1, hp_art = 0.05 }, skill = { name = "Ofensiva Brusilov", mult = 1.5 },
		look = { skin = "#f0c9a8", hair = "#d9d9d9", hat = "peaked", hatColor = "#7a7a52", band = "#b3122e", uniform = "#7a7a52", must = "full" } },
	{ id = "bradley", name = "Omar Bradley", rarity = 0, era = "ww2", spec = "tnk", role = "Blindados · Defesa", from = "Estados Unidos · 1893–1981",
		bio = "General americano; comandou o 12º Grupo de Exércitos, o maior já comandado por um oficial dos EUA, na Europa em 1944–1945.",
		bonus = { def_tnk = 0.1, hp_tnk = 0.06 }, skill = { name = "Grupo de Exércitos", mult = 1.5 },
		look = { skin = "#f2cdb0", hair = "#9a9a9a", hat = "helmet", hatColor = "#4f5a3a", uniform = "#6b6a4a" } },
	-- Raros
	{ id = "mascarenhas", name = "Mascarenhas de Moraes", rarity = 1, era = "ww2", spec = "inf", role = "Infantaria · Equilíbrio", from = "Brasil · 1883–1968",
		bio = "Marechal que comandou a Força Expedicionária Brasileira (FEB) na Itália, incluindo Monte Castello (1945).",
		bonus = { atk_inf = 0.12, def_inf = 0.1, hp_inf = 0.05 }, skill = { name = "A Cobra Vai Fumar", mult = 1.8 },
		look = { skin = "#e3b58e", hair = "#9a9a9a", hat = "peaked", hatColor = "#5e6b45", band = "#2b5f2b", uniform = "#5e6b45", glasses = true } },
	{ id = "patton", name = "George S. Patton", rarity = 1, era = "ww2", spec = "tnk", role = "Blindados · Ataque", from = "Estados Unidos · 1885–1945",
		bio = "General americano conhecido pelas ofensivas blindadas rápidas na Europa.",
		bonus = { atk_tnk = 0.16, def_tnk = 0.05 }, skill = { name = "Terceiro Exército", mult = 1.8 },
		look = { skin = "#f2cdb0", hair = "#cfcfcf", hat = "helmet", hatColor = "#4f5a3a", uniform = "#6b6a4a" } },
	{ id = "degaulle", name = "Charles de Gaulle", rarity = 1, era = "ww2", spec = "all", role = "Suporte · Vida", from = "França · 1890–1970",
		bio = "General que liderou a França Livre durante a 2ª Guerra Mundial.",
		bonus = { hp_all = 0.12, def_all = 0.04 }, skill = { name = "Apelo de 18 de Junho", mult = 1.5 },
		look = { skin = "#f0c9a8", hair = "#3a3a3a", hat = "kepi", hatColor = "#c8a04a", uniform = "#5a5f4a", must = "small" } },
	{ id = "foch", name = "Ferdinand Foch", rarity = 1, era = "ww1", spec = "all", role = "Defesa · Tudo", from = "França · 1851–1929",
		bio = "Marechal francês, comandante supremo aliado em 1918.",
		bonus = { def_all = 0.1, atk_all = 0.04 }, skill = { name = "Ofensiva dos Cem Dias", mult = 1.8 },
		look = { skin = "#f0c9a8", hair = "#e8e8e8", hat = "kepi", hatColor = "#b3122e", uniform = "#4a5a7a", must = "full" } },
	{ id = "rokossovsky", name = "Konstantin Rokossovsky", rarity = 1, era = "ww2", spec = "tnk", role = "Blindados · Equilíbrio", from = "União Soviética · 1896–1968",
		bio = "Marechal soviético; comandou frentes em Stalingrado e Kursk e comandou a Parada da Vitória em Moscou, em 1945.",
		bonus = { atk_tnk = 0.12, def_tnk = 0.08, hp_tnk = 0.05 }, skill = { name = "Operação Bagration", mult = 1.8 },
		look = { skin = "#efc6a4", hair = "#6a5a4a", hat = "peaked", hatColor = "#56603e", band = "#b3122e", uniform = "#56603e", medals = true } },
	{ id = "slim", name = "William Slim", rarity = 1, era = "ww2", spec = "inf", role = "Infantaria · Resistência", from = "Reino Unido · 1891–1970",
		bio = "Comandou o 14º Exército britânico na campanha da Birmânia (1944–1945), lutando na selva com tropas de muitos países.",
		bonus = { hp_inf = 0.14, def_inf = 0.06 }, skill = { name = "Da Derrota à Vitória", mult = 1.8 },
		look = { skin = "#efc6a4", hair = "#7a6a5a", hat = "beret", hatColor = "#5a4a2a", uniform = "#7a6a3a" } },
	-- Épicos
	{ id = "zhukov", name = "Georgy Zhukov", rarity = 2, era = "ww2", spec = "all", role = "Ataque · Tudo", from = "União Soviética · 1896–1974",
		bio = "Marechal soviético; atuou em Moscou, Stalingrado e Berlim.",
		bonus = { atk_all = 0.14, hp_all = 0.05 }, skill = { name = "Operação Urano", mult = 2.4 },
		look = { skin = "#ebbd98", hair = "#4a3a2a", hat = "peaked", hatColor = "#56603e", band = "#b3122e", uniform = "#56603e", medals = true } },
	{ id = "eisenhower", name = "Dwight D. Eisenhower", rarity = 2, era = "ww2", spec = "all", role = "Liderança · Defesa", from = "Estados Unidos · 1890–1969",
		bio = "Comandante supremo aliado na Europa; coordenou o Dia D (1944). Depois, presidente dos EUA na Guerra Fria.",
		bonus = { def_all = 0.12, hp_all = 0.08 }, skill = { name = "Dia D", mult = 2.2 },
		look = { skin = "#f3d0b2", hair = "#e0cfb5", hat = "garrison", hatColor = "#6b6a4a", uniform = "#6b6a4a", bald = true } },
	{ id = "roosevelt", name = "Franklin D. Roosevelt", rarity = 2, era = "ww2", spec = "gather", role = "Economia · Coleta", from = "Estados Unidos · 1882–1945",
		bio = "Presidente dos EUA durante a maior parte da guerra; chamou o país de \"Arsenal da Democracia\".",
		bonus = { gather = 0.5, def_all = 0.05 }, skill = { name = "Arsenal da Democracia", mult = 1.6 },
		look = { skin = "#f2cdb0", hair = "#9a9a9a", hat = "none", uniform = "#2b3448", suit = true, glasses = true, holder = true } },
	{ id = "ataturk", name = "Mustafa Kemal Atatürk", rarity = 2, era = "ww1", spec = "inf", role = "Infantaria · Defesa", from = "Turquia · 1881–1938",
		bio = "Comandante otomano em Galípoli (1915) e fundador da Turquia moderna.",
		bonus = { def_inf = 0.18, atk_inf = 0.08 }, skill = { name = "Defesa de Galípoli", mult = 2.3 },
		look = { skin = "#f0c9a8", hair = "#c9a96a", hat = "kalpak", hatColor = "#3a2e26", uniform = "#6b6a4a" } },
	{ id = "macarthur", name = "Douglas MacArthur", rarity = 2, era = "cold", spec = "art", role = "Artilharia · Ataque", from = "Estados Unidos · 1880–1964",
		bio = "General no Pacífico na 2ª Guerra e comandante da ONU na Guerra da Coreia (Inchon, 1950).",
		bonus = { atk_art = 0.2, hp_art = 0.06 }, skill = { name = "Desembarque em Inchon", mult = 2.4 },
		look = { skin = "#f0c9a8", hair = "#3a3a3a", hat = "peaked", hatColor = "#6b6a4a", band = "#c8a04a", uniform = "#c9b98a", shades = true, pipe = true } },
	{ id = "giap", name = "Võ Nguyên Giáp", rarity = 2, era = "cold", spec = "art", role = "Artilharia · Emboscada", from = "Vietnã · 1911–2013",
		bio = "General vietnamita; comandou em Dien Bien Phu (1954) e na Guerra do Vietnã.",
		bonus = { atk_art = 0.16, def_all = 0.06, hp_art = 0.06 }, skill = { name = "Dien Bien Phu", mult = 2.3 },
		look = { skin = "#e6c08f", hair = "#1e1e1e", hat = "pith", hatColor = "#5e6b45", uniform = "#5e6b45" } },
	{ id = "ridgway", name = "Matthew Ridgway", rarity = 2, era = "cold", spec = "inf", role = "Infantaria · Ataque", from = "Estados Unidos · 1895–1993",
		bio = "Comandou a 82ª Divisão Aerotransportada na Segunda Guerra; em 1951 assumiu o 8º Exército na Coreia e deteve a ofensiva chinesa.",
		bonus = { atk_inf = 0.18, hp_inf = 0.06 }, skill = { name = "Contraofensiva de 1951", mult = 2.3 },
		look = { skin = "#f2cdb0", hair = "#3a3a3a", hat = "helmet", hatColor = "#4f5a3a", uniform = "#5f5a3c" } },
	{ id = "marshall", name = "George C. Marshall", rarity = 2, era = "ww2", spec = "gather", role = "Economia · Logística", from = "Estados Unidos · 1880–1959",
		bio = "Chefe do Estado-Maior do Exército dos EUA na Segunda Guerra; depois criou o Plano Marshall para reconstruir a Europa e ganhou o Nobel da Paz em 1953.",
		bonus = { gather = 0.45, hp_all = 0.05 }, skill = { name = "Plano Marshall", mult = 1.6 },
		look = { skin = "#f2cdb0", hair = "#d9c8a0", hat = "peaked", hatColor = "#6b6a4a", band = "#4a4a35", uniform = "#6b6a4a" } },
	-- Lendários
	{ id = "stalin", name = "Joseph Stalin", rarity = 3, era = "ww2", spec = "inf", role = "Infantaria · Ataque", from = "União Soviética · 1878–1953",
		bio = "Líder da União Soviética de 1924 a 1953, incluindo a 2ª Guerra e o início da Guerra Fria. Seu regime foi marcado por repressão em massa.",
		bonus = { atk_inf = 0.25, hp_inf = 0.15, def_all = 0.06 }, skill = { name = "Inverno Implacável", mult = 3.2 },
		look = { skin = "#e8b994", hair = "#3a2a1e", hat = "peaked", hatColor = "#8a8160", band = "#8a8160", uniform = "#8a8160", must = "big" } },
	{ id = "churchill", name = "Winston Churchill", rarity = 3, era = "ww2", spec = "all", role = "Defesa · Tudo", from = "Reino Unido · 1874–1965",
		bio = "Primeiro-ministro britânico durante a 2ª Guerra Mundial; cunhou a expressão \"Cortina de Ferro\".",
		bonus = { def_all = 0.2, hp_all = 0.14 }, skill = { name = "Jamais nos Renderemos", mult = 3.0 },
		look = { skin = "#f4cfb6", hair = "#d9b48a", hat = "bowler", hatColor = "#1e1e1e", uniform = "#22252e", suit = true, cigar = true, round = true } },
	{ id = "kennedy", name = "John F. Kennedy", rarity = 3, era = "cold", spec = "art", role = "Artilharia · Ataque", from = "Estados Unidos · 1917–1963",
		bio = "Presidente dos EUA durante a Crise dos Mísseis de Cuba (1962).",
		bonus = { atk_art = 0.28, def_all = 0.08, hp_art = 0.08 }, skill = { name = "Treze Dias", mult = 3.3 },
		look = { skin = "#f2cdb0", hair = "#7a4a24", hat = "none", uniform = "#1f2433", suit = true, tie = "#2d3f7a", volume = true } },
	{ id = "khrushchev", name = "Nikita Khrushchev", rarity = 3, era = "cold", spec = "tnk", role = "Blindados · Ataque", from = "União Soviética · 1894–1971",
		bio = "Líder soviético entre 1953 e 1964, durante a Crise dos Mísseis de Cuba.",
		bonus = { atk_tnk = 0.28, hp_tnk = 0.12, atk_all = 0.04 }, skill = { name = "Corrida Espacial", mult = 3.3 },
		look = { skin = "#f0c4a4", hair = "#cfcfcf", hat = "none", bald = true, round = true, uniform = "#2a2c33", suit = true, tie = "#7a1f1f", medals = true } },
	-- Exclusivo VIP (só pelas ofertas da Campanha do Deserto)
	{ id = "lawrence", name = "T. E. Lawrence", rarity = 3, era = "ww1", spec = "all", role = "Exclusivo VIP · Ataque", from = "Reino Unido · 1888–1935",
		bio = "Oficial britânico que atuou na Revolta Árabe (1916–1918), com ataques rápidos à Ferrovia de Hejaz. Ficou conhecido como Lawrence da Arábia.",
		bonus = { atk_all = 0.2, hp_all = 0.1, march = 0.15 }, skill = { name = "Revolta no Deserto", mult = 3.6 },
		vipOnly = true,
		look = { skin = "#f0c9a8", hair = "#c9a96a", hat = "keffiyeh", hatColor = "#f1ead6", band = "#2a2a2a", uniform = "#e8dcc0" } },
	-- Exclusivos (fora do recrutamento: pacotes com Robux, marcos VIP e trilha premium do Passe — Premium.luau)
	{ id = "chuikov", name = "Vasily Chuikov", rarity = 3, era = "ww2", spec = "inf", role = "Exclusivo · Infantaria", from = "União Soviética · 1900–1982",
		bio = "Comandou o 62º Exército na defesa de Stalingrado (1942–1943) e depois o 8º Exército de Guardas até Berlim.",
		bonus = { atk_inf = 0.26, def_inf = 0.12, hp_inf = 0.1 }, skill = { name = "Abraçar o Inimigo", mult = 3.4 },
		vipOnly = true, exclusive = true,
		look = { skin = "#e2ae86", hair = "#1c1814", hat = "peaked", hatColor = "#8f8a68", band = "#b3122e", uniform = "#8f8a68", medals = true } },
	{ id = "nimitz", name = "Chester W. Nimitz", rarity = 3, era = "ww2", spec = "art", role = "Exclusivo · Artilharia", from = "Estados Unidos · 1885–1966",
		bio = "Almirante que comandou a Frota do Pacífico dos EUA de 1941 a 1945, incluindo a Batalha de Midway (1942).",
		bonus = { atk_art = 0.28, hp_art = 0.1, def_all = 0.06 }, skill = { name = "Batalha de Midway", mult = 3.4 },
		vipOnly = true, exclusive = true,
		look = { skin = "#f2cdb0", hair = "#e8e8e8", hat = "peaked", hatColor = "#f1f1f1", band = "#1f2a44", uniform = "#1f2a44" } },
	{ id = "leclerc", name = "Philippe Leclerc", rarity = 3, era = "ww2", spec = "tnk", role = "Exclusivo · Blindados", from = "França · 1902–1947",
		bio = "General da França Livre; comandou a 2ª Divisão Blindada na libertação de Paris e de Estrasburgo (1944).",
		bonus = { atk_tnk = 0.26, hp_tnk = 0.12, march = 0.1 }, skill = { name = "Juramento de Kufra", mult = 3.4 },
		vipOnly = true, exclusive = true,
		look = { skin = "#f0c9a8", hair = "#5a4a3a", hat = "kepi", hatColor = "#33302a", band = "#c8a04a", uniform = "#8a7d58", must = "small" } },
	{ id = "mannerheim", name = "Carl Gustaf Mannerheim", rarity = 3, era = "ww2", spec = "all", role = "Exclusivo · Defesa", from = "Finlândia · 1867–1951",
		bio = "Marechal que comandou as forças finlandesas na Guerra de Inverno (1939–1940) e na Guerra de Continuação (1941–1944); depois foi presidente da Finlândia.",
		bonus = { def_all = 0.18, hp_all = 0.12, atk_all = 0.05 }, skill = { name = "Linha Mannerheim", mult = 3.2 },
		vipOnly = true, exclusive = true,
		look = { skin = "#f2cdb0", hair = "#d9d9d9", hat = "kalpak", hatColor = "#e8e2d0", uniform = "#4a5a4a", must = "small", medals = true } },
}
D.HERO_BY_ID = {}
for _, h in D.HEROES do
	D.HERO_BY_ID[h.id] = h
end
-- três fatos de cada comandante (mostrados na ficha; neutros e com data)
D.HERO_FACTS = {
	pershing = { "Comandou a Força Expedicionária Americana na França em 1917 e 1918.", "Insistiu em manter o exército americano como força independente, sem dividi-lo entre britânicos e franceses.", "Recebeu em 1919 o posto de General dos Exércitos, criado especialmente para ele." },
	haig = { "Comandou a Força Expedicionária Britânica na França de dezembro de 1915 até o fim da guerra.", "Liderou as ofensivas do Somme (1916) e de Passchendaele (1917), de perdas enormes.", "Em 1918 comandou os britânicos na Ofensiva dos Cem Dias, que levou ao armistício." },
	montgomery = { "Venceu a Segunda Batalha de El Alamein, no Egito, entre outubro e novembro de 1942.", "Comandou as forças terrestres aliadas no desembarque da Normandia, em 1944.", "Recebeu a rendição das forças alemãs do noroeste da Europa em Lüneburg, em 4 de maio de 1945." },
	konev = { "Comandou a 1ª Frente Ucraniana, cujas tropas libertaram Auschwitz em janeiro de 1945.", "Suas tropas participaram da tomada de Berlim e chegaram a Praga em maio de 1945.", "Foi o primeiro comandante das forças do Pacto de Varsóvia, de 1955 a 1960." },
	joffre = { "Era o comandante-chefe do exército francês no início da Primeira Guerra.", "Organizou o contra-ataque na Primeira Batalha do Marne, em setembro de 1914, que deteve o avanço alemão sobre Paris.", "Foi promovido a marechal da França em dezembro de 1916." },
	brusilov = { "Foi general do Exército Imperial Russo.", "A Ofensiva Brusilov, de junho de 1916, rompeu as linhas austro-húngaras numa frente muito larga.", "Depois da revolução, passou a servir ao Exército Vermelho como conselheiro." },
	bradley = { "Comandou o 12º Grupo de Exércitos na Europa, a maior força americana já reunida sob um só comandante de campo.", "Foi o primeiro presidente do Estado-Maior Conjunto dos Estados Unidos, em 1949.", "Ficou conhecido como o 'general dos soldados' pelo jeito simples." },
	mascarenhas = { "Comandou a Força Expedicionária Brasileira na Itália em 1944 e 1945.", "Sob seu comando a FEB tomou Monte Castelo, Castelnuovo e Montese.", "Em abril de 1945 a FEB recebeu em Fornovo a rendição da 148ª Divisão de Infantaria alemã." },
	patton = { "Comandou o Sétimo Exército na Sicília e o Terceiro Exército na França em 1944 e 1945.", "Em dezembro de 1944 virou seu exército para o norte e ajudou a romper o cerco de Bastogne.", "Morreu em dezembro de 1945, depois de um acidente de carro na Alemanha." },
	degaulle = { "Em 18 de junho de 1940, pela rádio BBC em Londres, chamou os franceses a continuar lutando.", "Liderou a França Livre e entrou em Paris libertada em agosto de 1944.", "Fundou a Quinta República e foi presidente da França de 1959 a 1969." },
	foch = { "Em 1918 foi nomeado comandante supremo das forças aliadas na Frente Ocidental.", "Coordenou as ofensivas que levaram à vitória aliada no fim da Primeira Guerra.", "O armistício de 11 de novembro de 1918 foi assinado no seu vagão de trem, em Compiègne." },
	rokossovsky = { "Foi preso nos expurgos de 1937 e solto em 1940.", "Comandou a Frente do Don, que recebeu a rendição do marechal Paulus em Stalingrado, em 1943.", "Comandou a Parada da Vitória em Moscou, em 24 de junho de 1945, passada em revista por Zhukov." },
	slim = { "Comandou o 14º Exército britânico na Birmânia, apelidado de 'Exército Esquecido'.", "Venceu as batalhas de Imphal e Kohima, em 1944.", "Foi governador-geral da Austrália de 1953 a 1960." },
	zhukov = { "Venceu os japoneses em Khalkhin Gol, na Mongólia, em 1939.", "Coordenou a defesa de Moscou e as operações em Stalingrado.", "Recebeu a rendição alemã em Berlim, em maio de 1945." },
	eisenhower = { "Foi o comandante supremo aliado no Dia D, em 6 de junho de 1944.", "Antes, dirigiu os desembarques no Norte da África (1942) e na Itália (1943).", "Foi presidente dos Estados Unidos de 1953 a 1961." },
	roosevelt = { "É o único presidente americano eleito quatro vezes.", "Criou em 1941 o programa Lend-Lease, que mandou armas e suprimentos aos Aliados.", "Morreu em 12 de abril de 1945, semanas antes do fim da guerra na Europa." },
	ataturk = { "Defendeu a península de Galípoli contra o desembarque aliado em 1915.", "Liderou a Guerra de Independência Turca, de 1919 a 1923.", "Fundou a República da Turquia e foi seu primeiro presidente, a partir de 1923." },
	macarthur = { "Deixou as Filipinas em 1942 prometendo 'Eu voltarei' e voltou em outubro de 1944.", "Recebeu a rendição do Japão a bordo do USS Missouri, em 2 de setembro de 1945.", "Comandou as forças da ONU na Coreia e fez o desembarque de Incheon, em 1950." },
	giap = { "Era professor de história antes de se tornar comandante militar.", "Venceu os franceses na Batalha de Dien Bien Phu, em 1954.", "Comandou o exército do Vietnã do Norte na guerra contra os Estados Unidos." },
	ridgway = { "Comandou a 82ª Divisão Aerotransportada, que saltou na Sicília e na Normandia.", "No fim de 1950 assumiu o 8º Exército na Coreia e deteve a ofensiva chinesa.", "Sucedeu MacArthur no comando das forças da ONU na Coreia, em 1951." },
	marshall = { "Foi chefe do Estado-Maior do Exército dos Estados Unidos durante toda a Segunda Guerra.", "Como secretário de Estado, criou o Plano Marshall para reconstruir a Europa.", "Recebeu o Prêmio Nobel da Paz em 1953." },
	stalin = { "Governou a União Soviética do fim dos anos 1920 até morrer, em 1953.", "A industrialização forçada, a coletivização e os expurgos do seu governo custaram milhões de vidas.", "Participou das conferências de Teerã, Ialta e Potsdam com os líderes aliados." },
	churchill = { "Foi primeiro-ministro britânico de 1940 a 1945 e de 1951 a 1955.", "Seus discursos no rádio sustentaram o moral britânico durante a Blitz.", "Recebeu o Prêmio Nobel de Literatura em 1953." },
	kennedy = { "Na Segunda Guerra, comandou a lancha torpedeira PT-109 no Pacífico.", "Enfrentou a Crise dos Mísseis de Cuba, em outubro de 1962.", "Foi assassinado em Dallas, em 22 de novembro de 1963." },
	khrushchev = { "Sucedeu Stalin e, em 1956, denunciou os crimes dele num discurso secreto.", "Era o líder soviético durante a Crise dos Mísseis de Cuba, em 1962.", "Foi afastado do poder em 1964." },
	lawrence = { "Oficial britânico que lutou ao lado da Revolta Árabe contra o Império Otomano, de 1916 a 1918.", "Participou da tomada de Aqaba, em 1917.", "Contou essa campanha no livro 'Os Sete Pilares da Sabedoria'." },
	chuikov = { "Comandou o 62º Exército na defesa de Stalingrado, de setembro de 1942 a fevereiro de 1943.", "Mantinha as linhas bem perto das alemãs, tática que chamava de 'abraçar o inimigo', para dificultar os bombardeios aéreos.", "Em 2 de maio de 1945, a rendição da guarnição de Berlim foi assinada no posto de comando dele." },
	nimitz = { "Assumiu a Frota do Pacífico dos EUA poucos dias depois do ataque a Pearl Harbor, em dezembro de 1941.", "Comandou as forças americanas na Batalha de Midway, em junho de 1942.", "Assinou pelos Estados Unidos a rendição do Japão a bordo do USS Missouri, em 2 de setembro de 1945." },
	leclerc = { "Em março de 1941, depois de tomar o oásis de Kufra, na Líbia, jurou só largar as armas quando a bandeira francesa voltasse a Estrasburgo.", "Sua 2ª Divisão Blindada entrou em Paris em agosto de 1944 e em Estrasburgo em novembro de 1944.", "Assinou pela França a rendição do Japão a bordo do USS Missouri, em 2 de setembro de 1945." },
	mannerheim = { "Comandou o exército finlandês na Guerra de Inverno contra a União Soviética, de 1939 a 1940.", "A principal linha de defesa finlandesa no istmo da Carélia ficou conhecida como Linha Mannerheim.", "Foi presidente da Finlândia de 1944 a 1946." },
}
function D.heroById(id: string)
	return D.HERO_BY_ID[id]
end
function D.heroXpNeed(lvl: number)
	return math.floor(80 * lvl ^ 1.6 + 0.5)
end
D.STAR_COST = { 10, 20, 40, 80, 160 } -- insígnias para ★1..★5
-- chances do recrutamento (mostradas ao jogador antes de gastar)
D.RECRUIT_ODDS = { { rarity = 3, p = 0.02 }, { rarity = 2, p = 0.10 }, { rarity = 1, p = 0.28 }, { rarity = 0, p = 0.60 } }
D.RECRUIT_GEMS = 120

-- Talentos: pontos = (nível - 1) + estrelas × 2. Máximo 20 por ramo.
D.TALENTS = {
	{ id = "atk", name = "Ofensiva", desc = "+1% ataque de todas as tropas por ponto" },
	{ id = "def", name = "Resistência", desc = "+1% defesa e +0,5% vida por ponto" },
	{ id = "log", name = "Logística", desc = "+1,5% liderança, +1% marcha e +1,5% coleta por ponto" },
}
D.TALENT_MAX = 20

-- ---------- Pesquisa ----------
D.RESEARCH = {
	{ id = "agri", name = "Mecanização Agrícola", desc = "+10% produção de comida", per = 0.1, cost = { food = 300, steel = 200 }, time = 15 },
	{ id = "metal", name = "Metalurgia", desc = "+10% produção de aço", per = 0.1, cost = { food = 200, steel = 300 }, time = 15 },
	{ id = "refine", name = "Refino", desc = "+10% produção de petróleo", per = 0.1, cost = { food = 250, steel = 250, oil = 100 }, time = 18 },
	{ id = "economy", name = "Economia de Guerra", desc = "+10% produção de ouro", per = 0.1, cost = { food = 300, steel = 300, oil = 200 }, time = 22 },
	{ id = "build", name = "Engenharia Militar", desc = "+8% velocidade de construção", per = 0.08, cost = { steel = 400, oil = 200 }, time = 25 },
	{ id = "drill", name = "Doutrina de Treino", desc = "+8% velocidade de treino", per = 0.08, cost = { food = 400, steel = 200 }, time = 25 },
	{ id = "ballistics", name = "Balística", desc = "+5% ataque das tropas", per = 0.05, cost = { food = 300, steel = 300, oil = 150 }, time = 30 },
	{ id = "armor", name = "Blindagem Composta", desc = "+5% defesa das tropas", per = 0.05, cost = { food = 300, steel = 300, oil = 150 }, time = 30 },
	{ id = "logistics", name = "Ferrovias e Logística", desc = "+10% velocidade de marcha", per = 0.1, cost = { food = 400, steel = 400 }, time = 28 },
	{ id = "gathering", name = "Prospecção", desc = "+10% velocidade de coleta", per = 0.1, cost = { food = 300, steel = 300 }, time = 24 },
	{ id = "medicine", name = "Penicilina", desc = "+15% velocidade de cura", per = 0.15, cost = { food = 400, oil = 200 }, time = 24 },
	{ id = "radio", name = "Rádio e Radar", desc = "+10% tropas por marcha", per = 0.1, cost = { food = 500, steel = 500, oil = 250 }, time = 35 },
}
D.RESEARCH_BY_ID = {}
for _, r in D.RESEARCH do
	D.RESEARCH_BY_ID[r.id] = r
end
D.RESEARCH_MAX = 10
function D.researchCost(r, lvl: number)
	local out = {}
	local k = 1.75 ^ (lvl - 1)
	for x, v in r.cost do
		out[x] = round10(v * k)
	end
	if lvl >= 3 then
		out.gold = round10(100 * 1.8 ^ (lvl - 3))
	end
	return out
end
function D.researchTime(r, lvl: number)
	return math.floor(r.time * 1.55 ^ (lvl - 1) + 0.5)
end

-- ---------- Itens (price = Diamantes na loja do jogo) ----------
D.ITEMS = {
	sp1 = { name = "Aceleração 1 min", kind = "speed", sec = 60, price = 5, order = 1 },
	sp5 = { name = "Aceleração 5 min", kind = "speed", sec = 300, price = 20, order = 2 },
	sp15 = { name = "Aceleração 15 min", kind = "speed", sec = 900, price = 50, order = 3 },
	sp60 = { name = "Aceleração 1 h", kind = "speed", sec = 3600, price = 150, order = 4 },
	sp480 = { name = "Aceleração 8 h", kind = "speed", sec = 28800, price = 1000, order = 5 },
	food1 = { name = "Ração de Campanha (2.000 comida)", kind = "res", res = "food", amt = 2000, price = 20, order = 6 },
	steel1 = { name = "Lote de Aço (2.000)", kind = "res", res = "steel", amt = 2000, price = 20, order = 7 },
	oil1 = { name = "Barris de Petróleo (1.000)", kind = "res", res = "oil", amt = 1000, price = 25, order = 8 },
	gold1 = { name = "Barra de Ouro (500)", kind = "res", res = "gold", amt = 500, price = 40, order = 9 },
	xp1 = { name = "Manual de Tática (+600 XP)", kind = "xp", amt = 600, price = 30, order = 10 },
	xp5 = { name = "Diário de Campanha (+5.000 XP)", kind = "xp", amt = 5000, price = 220, order = 11 },
	token = { name = "Ordem de Convocação", kind = "token", price = 100, order = 12 },
	shield = { name = "Cessar-Fogo (30 min)", kind = "shield", sec = 1800, price = 120, order = 13 },
	shield8 = { name = "Cessar-Fogo (8 h)", kind = "shield", sec = 28800, price = 600, order = 14 },
	tp = { name = "Transferência de Base", kind = "tp", price = 500, order = 15 },
	tpr = { name = "Transferência Aleatória", kind = "tpr", price = 250, order = 16 },
	-- Premium.luau: despertar de comandantes e ordens temporárias de batalha
	merit = { name = "Medalha de Mérito", kind = "merit", price = 300, order = 17 },
	boostA = { name = "Ordem de Ataque (+20% ataque, 4 h)", kind = "boost", stat = "atk", pct = 0.2, sec = 14400, price = 400, order = 18 },
	boostD = { name = "Ordem de Defesa (+20% defesa, 4 h)", kind = "boost", stat = "def", pct = 0.2, sec = 14400, price = 400, order = 19 },
}
-- mudar a base de lugar no mapa-múndi: grátis uma vez enquanto o QG é baixo, depois item ou diamantes
D.TP_FREE_HQ = 6 -- QG abaixo disto: primeira transferência grátis
D.TP_GEMS = 500 -- sem o item, paga o mesmo que ele custa na loja

-- ---------- VIP (0 a 15) ----------
-- Pontos VIP vêm do login diário (sobe com a sequência de dias) e das compras.
D.VIP_PTS = { 0, 200, 600, 1500, 3000, 6000, 10000, 15000, 25000, 40000, 60000, 90000, 130000, 180000, 250000, 350000 }
D.VIP_MAX = 15
-- bônus por nível VIP (índice = nível VIP)
function D.vipPerks(v: number)
	return {
		build = 0.025 * v, -- velocidade de construção
		research = 0.025 * v, -- velocidade de pesquisa
		train = 0.02 * v, -- velocidade de treino
		prod = 0.02 * v, -- produção dos edifícios
		gather = 0.02 * v, -- velocidade de coleta
		leader = 0.01 * v, -- liderança dos comandantes
		marches = (v >= 12 and 2) or (v >= 6 and 1) or 0, -- marchas extras
		freeSec = 180 + 30 * v, -- término grátis de construção (segundos)
		helps = math.floor(v / 3), -- ajudas extras da aliança
	}
end
function D.vipDailyPts(streak: number)
	-- 1º dia: 200 (já dá VIP 1). Cada dia seguido soma +50, até 800 por dia.
	return math.min(800, 200 + 50 * math.max(0, streak - 1))
end
function D.vipChest(v: number)
	local k = v + 1
	local items = { sp5 = 1 + math.floor(v / 2) }
	if v >= 3 then
		items.sp15 = math.floor(v / 3)
	end
	if v >= 6 then
		items.sp60 = math.floor(v / 6)
	end
	if v >= 9 then
		items.token = 1
	end
	return { food = 1500 * k, steel = 1500 * k, oil = 600 * k, gold = 150 * k, gems = 10 * v, items = items }
end

-- ---------- Mapa-múndi ----------
D.MAP = 216 -- 3x o mapa antigo de 72 casas
D.MAP_K = D.MAP / 72 -- escala das distâncias do mapa antigo (anéis de spawn, Fortes, bases)
D.NODE = {
	food = { name = "Fazenda Abandonada", rate = 25 },
	steel = { name = "Ferro-Velho", rate = 22 },
	oil = { name = "Campo de Petróleo", rate = 14 },
	gold = { name = "Mina de Ouro", rate = 6 },
	gems = { name = "Jazida de Diamantes", rate = 0.03 },
}
-- jazidas de Diamantes (raras): aparecem a partir do QG 4, no máximo 3 no mapa, uma a cada 10 min
D.GEM_NODE_HQ = 4
D.GEM_NODES = 3
D.GEM_NODE_EVERY = 600
function D.gemNodeAmt(lvl: number): number
	return 60 + 30 * lvl
end
D.MONSTERS = {
	{ min = 1, max = 3, name = "Milícia Rebelde", kind = "militia" },
	{ min = 4, max = 6, name = "Comboio de Saqueadores", kind = "convoy" },
	{ min = 7, max = 9, name = "Bunker Fortificado", kind = "bunker" },
	{ min = 10, max = 12, name = "Colosso Blindado", kind = "colossus" },
}
function D.monsterKind(lvl: number)
	for _, m in D.MONSTERS do
		if lvl >= m.min and lvl <= m.max then
			return m
		end
	end
	return D.MONSTERS[4]
end
D.AI_NAMES = { "República de Valmor", "Federação de Dunhaven", "Império de Corvália", "Liga de Ostremar", "União de Brumafria", "Pacto de Pedralta", "Coroa de Solenne", "Junta de Karnhold" }
D.AI_COLORS = { "#c0392b", "#8e44ad", "#d35400", "#16a085", "#34495e", "#b03a6b", "#7f8c3a", "#6d4c41" }
-- Alianças controladas pelo computador (NPCs): ajudam nas filas e mandam suprimentos.
D.ALLIANCES = {
	{ tag = "7XK", name = "Pacto dos Sete", desc = "Aliança de oficiais NPC focada em construção: ajuda rápida nas filas." },
	{ tag = "FRN", name = "Frente do Norte", desc = "Aliança de oficiais NPC focada em combate e caça a Colossos." },
	{ tag = "CDF", name = "Cortina de Ferro", desc = "Aliança de oficiais NPC focada em economia, pesquisa e defesa." },
}

-- ---------- Território: Capital Central e 4 Fortes ----------
-- Capturar dá bônus por TERRITORY_HOURS; depois a posição volta a ficar em disputa.
D.TERRITORY_HOURS = 2
D.FORTS = {
	{ id = "fortN", name = "Forte Norte", dx = 0, dy = -45, lvl = 5, buff = { atk = 0.05 }, buffText = "+5% ataque" },
	{ id = "fortL", name = "Forte Leste", dx = 45, dy = 0, lvl = 6, buff = { def = 0.05 }, buffText = "+5% defesa" },
	{ id = "fortS", name = "Forte Sul", dx = 0, dy = 45, lvl = 7, buff = { prod = 0.08 }, buffText = "+8% produção" },
	{ id = "fortO", name = "Forte Oeste", dx = -45, dy = 0, lvl = 8, buff = { gather = 0.1, march = 0.05 }, buffText = "+10% coleta e +5% marcha" },
	{ id = "capital", name = "Capital Central", dx = 0, dy = 0, lvl = 12, capital = true,
		buff = { atk = 0.05, def = 0.05, prod = 0.1, build = 0.1, train = 0.1 }, buffText = "+5% ataque e defesa, +10% produção, construção e treino" },
}

-- ---------- Conjuntos de equipamento dos comandantes ----------
D.GEAR_SLOTS = {
	{ id = "head", name = "Capacete" },
	{ id = "body", name = "Uniforme" },
	{ id = "feet", name = "Botas" },
	{ id = "badge", name = "Insígnia" },
}
D.SETS = {
	trench = { name = "Trincheiras", color = "#8a6d3b", piece = { atk_inf = 0.03, def_inf = 0.03 }, set2 = { def_inf = 0.06 }, set4 = { hp_inf = 0.1, atk_inf = 0.05 },
		text2 = "+6% defesa da infantaria", text4 = "+10% vida e +5% ataque da infantaria" },
	armor = { name = "Blindado", color = "#56603e", piece = { atk_tnk = 0.03, def_tnk = 0.03 }, set2 = { hp_tnk = 0.06 }, set4 = { atk_tnk = 0.1, def_tnk = 0.05 },
		text2 = "+6% vida dos blindados", text4 = "+10% ataque e +5% defesa dos blindados" },
	artillery = { name = "Artilharia", color = "#7a3b2e", piece = { atk_art = 0.03, hp_art = 0.03 }, set2 = { atk_art = 0.06 }, set4 = { atk_art = 0.08, def_all = 0.05 },
		text2 = "+6% ataque da artilharia", text4 = "+8% ataque da artilharia e +5% defesa geral" },
	logistics = { name = "Logística", color = "#3d5a80", piece = { march = 0.03, gather = 0.05 }, set2 = { march = 0.06 }, set4 = { gather = 0.2, leader = 0.1 },
		text2 = "+6% velocidade de marcha", text4 = "+20% coleta e +10% liderança" },
}
D.SET_ORDER = { "trench", "armor", "artillery", "logistics" }
-- aprimoramento dos encaixes do comandante (+1 a +5): cada nível aumenta em 20% o bônus da peça que estiver no encaixe
D.GEAR_UP_MAX = 5
D.GEAR_UP_BONUS = 0.2
function D.gearUpCost(lv: number) -- custo para ir de lv para lv+1
	return { steel = 2500 * 2 ^ lv, gold = 300 * 2 ^ lv }
end
function D.gearName(setId: string, slotId: string)
	for _, sl in D.GEAR_SLOTS do
		if sl.id == slotId then
			return sl.name .. " · " .. D.SETS[setId].name
		end
	end
	return setId
end

-- ---------- Uniformes dos comandantes (visual + bônus pequeno quando o comandante lidera) ----------
D.SKINS = {
	{ id = "selva", name = "Camuflado de Selva", look = { uniform = "#3f5a2a", hatColor = "#34491f", band = "#2a3a1a" }, bonus = 0.015, gems = 500, bg = "#2e4a22" },
	{ id = "deserto", name = "Uniforme do Deserto", look = { uniform = "#c9a86a", hatColor = "#b89656", band = "#7a5a2a" }, bonus = 0.015, gems = 500, bg = "#8a6a3a" },
	{ id = "inverno", name = "Uniforme de Inverno", look = { uniform = "#dfe3e6", hatColor = "#dfe3e6", band = "#8a9aa8" }, bonus = 0.015, gems = 500, bg = "#5a7a9a" },
	{ id = "gala", name = "Uniforme de Gala", look = { uniform = "#1f2a4a", hatColor = "#1f2a4a", band = "#e9b949", medals = true }, bonus = 0.02, gems = 800, bg = "#26305a" },
	{ id = "desfile", name = "Desfile Dourado", look = { uniform = "#7a1f1f", hatColor = "#7a1f1f", band = "#e9b949", medals = true }, bonus = 0.03, gems = 1500, bg = "#7a5a14" },
}
D.SKIN_BY_ID = {}
for _, k in D.SKINS do
	D.SKIN_BY_ID[k.id] = k
end
-- uniforme vestido por comandante (só no cliente: preenchido pelo Main a cada estado)
D.equippedSkins = {} :: { [string]: string }
-- aparência do comandante com o uniforme (skinId nil = o que estiver vestido)
function D.lookFor(heroId: string, skinId: string?)
	local h = D.HERO_BY_ID[heroId]
	local base = h and h.look or {}
	local sk = D.SKIN_BY_ID[skinId or D.equippedSkins[heroId] or ""]
	if not sk or base.suit then
		return base
	end
	local out = {}
	for k, v in base do
		out[k] = v
	end
	for k, v in sk.look do
		out[k] = v
	end
	return out
end

-- ---------- Nações (escolha do jogador, como as civilizações do gênero) ----------
-- c1/c2: cores das bandeiras da base; hero: comandante de presente (ou insígnias, se já tiver)
-- bonus: vantagem permanente; malus: desvantagem permanente (subtrai do mesmo atributo); why: motivo histórico da desvantagem
D.NATIONS = ({
	{ id = "br", name = "Brasil", c1 = "#009b3a", c2 = "#fedf00", hero = "mascarenhas", bonus = { gather = 0.10, prod = 0.03 }, text = "+10% coleta e +3% produção", malus = { atk = 0.03 }, bad = "−3% ataque",
		lore = "A Força Expedicionária Brasileira lutou na Itália em 1944–45, com destaque em Monte Castello.", why = "Por ser um exército pequeno e recém-mobilizado em 1944." },
	{ id = "us", name = "Estados Unidos", c1 = "#3c3b6e", c2 = "#b22234", hero = "patton", bonus = { prod = 0.05, build = 0.05 }, text = "+5% produção e +5% construção", malus = { march = 0.05 }, bad = "−5% marcha",
		lore = "A indústria americana virou o \"arsenal da democracia\" na Segunda Guerra.", why = "Por lutar do outro lado do oceano, longe das próprias fábricas." },
	{ id = "su", name = "União Soviética", c1 = "#cc0000", c2 = "#ffd700", hero = "konev", bonus = { train = 0.10, def = 0.02 }, text = "+10% treino e +2% defesa", malus = { hp = 0.03 }, bad = "−3% vida",
		lore = "O Exército Vermelho mobilizou milhões de soldados na frente oriental.", why = "Pelas perdas enormes das primeiras batalhas de 1941." },
	{ id = "uk", name = "Reino Unido", c1 = "#012169", c2 = "#c8102e", hero = "montgomery", bonus = { def = 0.04, march = 0.05 }, text = "+4% defesa e +5% marcha", malus = { gather = 0.05 }, bad = "−5% coleta",
		lore = "A Marinha Real e a RAF defenderam as ilhas britânicas em 1940.", why = "Por ser uma ilha que dependia de comboios." },
	{ id = "fr", name = "França", c1 = "#002395", c2 = "#ed2939", hero = "foch", bonus = { atk = 0.03, build = 0.05 }, text = "+3% ataque e +5% construção", malus = { def = 0.02 }, bad = "−2% defesa",
		lore = "A França resistiu em Verdun (1916) e teve a Resistência na Segunda Guerra.", why = "Pela queda rápida da Linha Maginot em 1940." },
} :: any)
D.NATION_BY_ID = {}
for _, n in D.NATIONS do
	D.NATION_BY_ID[n.id] = n
end
D.NATION_CHANGE_GEMS = 1000
D.NATION_GIFT_MEDALS = 10

-- ---------- Tecnologia da Aliança (membros doam recursos; os níveis valem para todos) ----------
D.ALLY_TECH = {
	{ id = "prod", name = "Esforço Conjunto", icon = "🏭", key = "prod", per = 0.02, max = 10, desc = "produção dos edifícios" },
	{ id = "build", name = "Engenharia Aliada", icon = "🏗️", key = "build", per = 0.02, max = 10, desc = "velocidade de construção" },
	{ id = "train", name = "Treino Conjunto", icon = "🎖️", key = "train", per = 0.02, max = 10, desc = "velocidade de treino" },
	{ id = "atk", name = "Doutrina Comum", icon = "⚔️", key = "atk", per = 0.01, max = 10, desc = "ataque das tropas" },
	{ id = "def", name = "Defesa Coletiva", icon = "🛡️", key = "def", per = 0.01, max = 10, desc = "defesa das tropas" },
	{ id = "gather", name = "Logística Compartilhada", icon = "🚚", key = "gather", per = 0.03, max = 10, desc = "velocidade de coleta" },
	{ id = "march", name = "Rede Ferroviária", icon = "🚂", key = "march", per = 0.02, max = 10, desc = "velocidade de marcha" },
}
D.ALLY_TECH_BY_ID = {}
for _, t in D.ALLY_TECH do
	D.ALLY_TECH_BY_ID[t.id] = t
end
function D.allyTechNeed(lvl: number): number -- pontos para ir do nível lvl ao lvl+1
	return math.floor(600 * 1.55 ^ lvl / 10 + 0.5) * 10
end
D.ALLY_DON_MAX = 20 -- doações por dia
D.ALLY_DON_PTS = 100
D.ALLY_DON_CRIT = { { mult = 5, chance = 0.02 }, { mult = 2, chance = 0.10 } } -- chances mostradas no painel
function D.allyDonateCost(hq: number)
	return { food = 300 + 150 * hq, steel = 300 + 150 * hq }
end
-- Loja de Honra (Honra vem das doações)
D.HONOR_SHOP = {
	{ k = "sp60", n = 1, cost = 60 },
	{ k = "xp1", n = 2, cost = 45 },
	{ k = "gold1", n = 1, cost = 30 },
	{ k = "shield", n = 1, cost = 110 },
	{ k = "token", n = 1, cost = 150 },
	{ k = "xp5", n = 1, cost = 200 },
	{ k = "sp480", n = 1, cost = 480 },
}

-- ---------- Arena de Guerra (PvP assíncrono por ligas, temporada semanal) ----------
D.ARENA_START = 1000
D.ARENA_TICKETS = 5 -- lutas grátis por dia
D.ARENA_BUY_GEMS = 50 -- lutas extras (até ARENA_BUY_MAX por dia)
D.ARENA_BUY_MAX = 5
D.ARENA_REFRESH_GEMS = 20 -- trocar adversários (grátis depois de cada luta)
D.ARENA_DIFF = {
	{ name = "Fácil", mult = 0.82, win = 20, lose = 12, color = "#4f8a3a" },
	{ name = "Médio", mult = 1.0, win = 30, lose = 9, color = "#c79a2a" },
	{ name = "Difícil", mult = 1.18, win = 40, lose = 6, color = "#c8322b" },
}
D.LEAGUES = {
	{ name = "Bronze", min = 0, color = "#a0673a", icon = "🥉", season = { gems = 100, items = { sp60 = 2 } } },
	{ name = "Prata", min = 1100, color = "#b9c2c9", icon = "🥈", season = { gems = 200, items = { sp60 = 4, xp5 = 1 } } },
	{ name = "Ouro", min = 1250, color = "#e9b949", icon = "🥇", season = { gems = 350, items = { sp480 = 1, xp5 = 2 } } },
	{ name = "Platina", min = 1450, color = "#7fd6ff", icon = "💠", season = { gems = 500, items = { sp480 = 1, xp5 = 3, token = 1 } } },
	{ name = "Diamante", min = 1700, color = "#9a7bff", icon = "💎", season = { gems = 800, items = { sp480 = 2, xp5 = 4, token = 2 } } },
	{ name = "Lendária", min = 2000, color = "#ff7a3d", icon = "🏆", season = { gems = 1200, items = { sp480 = 3, xp5 = 6, token = 3 } } },
}
function D.league(pts: number): number
	local li = 1
	for i, l in D.LEAGUES do
		if pts >= l.min then
			li = i
		end
	end
	return li
end
-- codinomes dos adversários gerados (combinados com uma patente)
D.ARENA_RANKS = { "Cabo", "Sargento", "Tenente", "Capitão", "Major", "Coronel", "General" }
D.ARENA_NAMES = { "Lobo Cinzento", "Falcão de Aço", "Tormenta", "Raposa do Deserto", "Urso Vermelho", "Águia Negra", "Trovão", "Martelo", "Corvo", "Escorpião",
	"Cobra Fumante", "Pantera", "Tufão", "Granito", "Relâmpago", "Lince", "Fortaleza", "Ciclone", "Bisão", "Vulcão", "Sentinela", "Ferrolho", "Avalanche", "Baioneta" }
D.ARENA_TAGS = { "ACO", "FER", "TRV", "LBO", "VRM", "NRT", "SUL", "EXP", "BLD", "ART", "GRD", "CAV" }

-- ---------- Campanha por caminhos (fases PvE que dropam peças de conjunto) ----------
-- As tropas da campanha são simuladas: você não perde soldados da base.
D.CAMP_ENERGY_MAX = 60
D.CAMP_ENERGY_SEC = 60 -- 1 de energia por minuto
D.CAMP_COST = 6
D.CAMPAIGN = {
	{ id = "p1", name = "Caminho das Trincheiras", era = "ww1", set = "trench", hq = 1,
		stages = { "Somme", "Verdun", "Ypres", "Galípoli", "Marne", "Caporetto", "Cambrai", "Armistício" } },
	{ id = "p2", name = "Caminho da Guerra Relâmpago", era = "ww2", set = "armor", hq = 3,
		stages = { "Ardenas", "Tobruk", "El Alamein", "Kursk", "Normandia", "Monte Castello", "Bastogne", "Berlim" } },
	{ id = "p3", name = "Caminho dos Canhões", era = "ww2", set = "artillery", hq = 5,
		stages = { "Leningrado", "Stalingrado", "Monte Cassino", "Okinawa", "Inchon", "Chosin", "Dien Bien Phu", "Khe Sanh" } },
	{ id = "p4", name = "Caminho da Cortina de Ferro", era = "cold", set = "logistics", hq = 7,
		stages = { "Ponte Aérea de Berlim", "Canal de Suez", "Baía dos Porcos", "Crise dos Mísseis", "Muro de Berlim", "Ofensiva do Tet", "Praga", "Queda do Muro" } },
}
-- relatório histórico de cada fase (mostrado antes da batalha)
D.CAMP_INFO = {
	p1 = {
		{ y = "1916", x = "De 1º de julho a 18 de novembro de 1916, britânicos e franceses atacaram as linhas alemãs junto ao rio Somme, na França. Foi uma das batalhas mais sangrentas da guerra, e ali os tanques entraram em combate pela primeira vez, em setembro." },
		{ y = "1916", x = "De fevereiro a dezembro de 1916, franceses e alemães lutaram em volta da cidade fortificada de Verdun. Foi a batalha mais longa da Primeira Guerra Mundial." },
		{ y = "1915", x = "A cidade belga de Ypres foi palco de cinco batalhas. Na segunda, em abril de 1915, o exército alemão usou gás cloro em grande escala pela primeira vez na frente ocidental." },
		{ y = "1915", x = "De abril de 1915 a janeiro de 1916, tropas aliadas, com muitos australianos e neozelandeses, desembarcaram na península de Galípoli, no Império Otomano. A campanha terminou com a retirada aliada." },
		{ y = "1914", x = "Em setembro de 1914, franceses e britânicos pararam o avanço alemão perto de Paris, no rio Marne. Parte dos reforços franceses chegou à frente em táxis de Paris." },
		{ y = "1917", x = "Em outubro de 1917, forças austro-húngaras e alemãs romperam a frente italiana em Caporetto, hoje Kobarid, na Eslovênia, e o exército italiano recuou até o rio Piave." },
		{ y = "1917", x = "Em novembro de 1917, os britânicos atacaram em Cambrai, na França, com mais de 400 tanques reunidos, um dos primeiros usos de tanques em massa." },
		{ y = "1918", x = "Em 11 de novembro de 1918, às 11 horas, entrou em vigor o armistício assinado num vagão de trem na floresta de Compiègne, e os combates da Primeira Guerra terminaram." },
	},
	p2 = {
		{ y = "1940", x = "Em maio de 1940, colunas blindadas alemãs atravessaram a floresta das Ardenas, considerada difícil para tanques, e chegaram ao Canal da Mancha em poucos dias." },
		{ y = "1941", x = "Em 1941, o porto líbio de Tobruk resistiu por cerca de oito meses ao cerco das forças do Eixo, defendido principalmente por tropas australianas." },
		{ y = "1942", x = "Entre outubro e novembro de 1942, o 8º Exército britânico, comandado por Montgomery, venceu as forças de Rommel em El Alamein, no Egito." },
		{ y = "1943", x = "Em julho de 1943, perto de Kursk, na União Soviética, aconteceu uma das maiores batalhas de tanques da história. A ofensiva alemã foi detida." },
		{ y = "1944", x = "Em 6 de junho de 1944, o Dia D, tropas aliadas desembarcaram em cinco praias da Normandia, na França, na maior operação anfíbia da história." },
		{ y = "1945", x = "Em 21 de fevereiro de 1945, depois de várias tentativas, a Força Expedicionária Brasileira conquistou Monte Castello, nos Apeninos, na Itália." },
		{ y = "1944", x = "Em dezembro de 1944, durante a Batalha das Ardenas, a 101ª Divisão Aerotransportada americana resistiu cercada na cidade belga de Bastogne até ser socorrida." },
		{ y = "1945", x = "Entre abril e maio de 1945, o Exército Vermelho cercou e tomou Berlim. A guerra na Europa terminou com a rendição alemã, em 8 de maio." },
	},
	p3 = {
		{ y = "1941–1944", x = "Leningrado, hoje São Petersburgo, ficou cercada por quase 900 dias, de setembro de 1941 a janeiro de 1944. No inverno, suprimentos chegavam pelo lago Ladoga congelado, a \"Estrada da Vida\"." },
		{ y = "1942–1943", x = "De agosto de 1942 a fevereiro de 1943, soviéticos e alemães lutaram rua por rua em Stalingrado. Cercado, o 6º Exército alemão se rendeu." },
		{ y = "1944", x = "De janeiro a maio de 1944, os aliados lutaram para romper a Linha Gustav em Monte Cassino, na Itália. O mosteiro no alto do monte foi destruído por bombardeios." },
		{ y = "1945", x = "De abril a junho de 1945, forças americanas lutaram pela ilha de Okinawa, no Japão, numa das batalhas mais longas da guerra no Pacífico." },
		{ y = "1950", x = "Em setembro de 1950, na Guerra da Coreia, tropas da ONU comandadas por MacArthur desembarcaram em Inchon, atrás das linhas norte-coreanas, e logo retomaram Seul." },
		{ y = "1950", x = "Entre novembro e dezembro de 1950, tropas da ONU cercadas perto do reservatório de Chosin, na Coreia do Norte, lutaram sob frio intenso até chegar ao litoral." },
		{ y = "1954", x = "De março a maio de 1954, forças do Viet Minh cercaram a base francesa de Dien Bien Phu, no Vietnã. A derrota levou ao fim da presença francesa na Indochina." },
		{ y = "1968", x = "Em 1968, a base dos fuzileiros navais americanos em Khe Sanh, no Vietnã, ficou cercada por cerca de 77 dias e foi abastecida por avião." },
	},
	p4 = {
		{ y = "1948–1949", x = "De junho de 1948 a maio de 1949, com as estradas para Berlim Ocidental bloqueadas pela União Soviética, aviões americanos e britânicos levaram comida e carvão para a cidade." },
		{ y = "1956", x = "Em 1956, depois que o Egito nacionalizou o Canal de Suez, Israel, Reino Unido e França atacaram. A pressão dos Estados Unidos e da União Soviética levou à retirada." },
		{ y = "1961", x = "Em abril de 1961, exilados cubanos treinados pela CIA desembarcaram na Baía dos Porcos, em Cuba. A invasão fracassou em três dias." },
		{ y = "1962", x = "Em outubro de 1962, os Estados Unidos descobriram mísseis nucleares soviéticos em Cuba. Durante 13 dias o mundo temeu uma guerra nuclear, até um acordo para retirar os mísseis." },
		{ y = "1961", x = "Na madrugada de 13 de agosto de 1961, a Alemanha Oriental começou a fechar a fronteira em Berlim com arame farpado; logo depois veio o muro de concreto." },
		{ y = "1968", x = "Em janeiro de 1968, durante o ano-novo lunar, forças norte-vietnamitas e vietcongues atacaram dezenas de cidades do Vietnã do Sul ao mesmo tempo." },
		{ y = "1968", x = "Em agosto de 1968, tropas do Pacto de Varsóvia entraram na Tchecoslováquia e puseram fim às reformas da Primavera de Praga." },
		{ y = "1989", x = "Em 9 de novembro de 1989, a Alemanha Oriental abriu as passagens do Muro de Berlim. Multidões atravessaram e começaram a derrubá-lo." },
	},
}
function D.campEnemy(pathIdx: number, stage: number)
	local g = (pathIdx - 1) * 8 + stage -- dificuldade global 1..32
	local n = math.floor(70 * 1.17 ^ (g - 1) + 0.5)
	local tier = g <= 8 and 1 or (g <= 20 and 2 or 3)
	local mixes = { { 0.6, 0.2, 0.2 }, { 0.25, 0.2, 0.55 }, { 0.3, 0.5, 0.2 }, { 0.35, 0.35, 0.3 } }
	local mix = mixes[pathIdx]
	return { ["inf" .. tier] = math.max(1, math.floor(n * mix[1])), ["art" .. tier] = math.max(1, math.floor(n * mix[2])), ["tnk" .. tier] = math.max(1, math.floor(n * mix[3])) }, g
end

-- ---------- Missões ----------
local function lv(s, id)
	local b = s.b[id]
	return (b and b.lvl) or 0
end
local function troopsTotal(s)
	local n = 0
	for _, k in D.TROOP_KEYS do
		n += s.troops[k] or 0
	end
	return n
end
local function anyResearch(s)
	for _, v in s.research do
		if v > 0 then
			return true
		end
	end
	return false
end
-- Ordem pensada para o onboarding por QG: Centro de Pesquisa e Aliança só abrem no QG 5 (Gates.luau),
-- por isso vêm logo depois da missão do QG 5; Fortes abrem no QG 9 (última missão).
D.QUESTS = {
	{ text = "Colete recursos da Fazenda", check = function(s) return s.stats.collected > 0 end, reward = { food = 500, steel = 500 } },
	{ text = "Construa o Gabinete de Guerra", check = function(s) return lv(s, "command") >= 1 end, reward = { food = 600, steel = 600 } },
	{ text = "Recrute um comandante no Gabinete de Guerra", check = function(s) return #s.heroes >= 2 end, reward = { gems = 50 } },
	{ text = "Treine 30 tropas", check = function(s) return s.stats.trained >= 30 end, reward = { food = 1000, steel = 800 } },
	{ text = "Melhore o Quartel-General para o nível 2", check = function(s) return lv(s, "hq") >= 2 end, reward = { food = 1200, steel = 1200, oil = 300, items = { sp5 = 2 } } },
	{ text = "Derrote uma Milícia Rebelde no mapa", check = function(s) return s.stats.kills >= 1 end, reward = { gems = 80, items = { xp1 = 1 } } },
	{ text = "Envie uma marcha de coleta", check = function(s) return s.stats.gathers >= 1 end, reward = { food = 1500, oil = 500 } },
	{ text = "Vença a fase Somme da Campanha", check = function(s) return (s.camp.prog.p1 or 0) >= 1 end, reward = { gems = 60, items = { sp15 = 1 } } },
	{ text = "Construa o Poço de Petróleo", check = function(s) return lv(s, "oil1") >= 1 end, reward = { steel = 1500, oil = 800 } },
	{ text = "Melhore as Fortificações para o nível 2", check = function(s) return lv(s, "defense") >= 2 end, reward = { oil = 1200, items = { sp5 = 2 } } },
	{ text = "Melhore o Quartel-General para o nível 3", check = function(s) return lv(s, "hq") >= 3 end, reward = { food = 3000, steel = 3000, oil = 1000, gems = 100 } },
	{ text = "Tenha 300 tropas", check = function(s) return troopsTotal(s) >= 300 end, reward = { food = 5000, steel = 4000, oil = 2000 } },
	{ text = "Vença 5 batalhas no mapa", check = function(s) return s.stats.kills >= 5 end, reward = { gems = 150, items = { token = 1 } } },
	{ text = "Melhore o Quartel-General para o nível 5", check = function(s) return lv(s, "hq") >= 5 end, reward = { food = 10000, steel = 10000, oil = 5000, gold = 1500, gems = 200 } },
	{ text = "Construa o Centro de Pesquisa", check = function(s) return lv(s, "lab") >= 1 end, reward = { food = 2000, steel = 2000 } },
	{ text = "Conclua uma pesquisa", check = anyResearch, reward = { items = { sp15 = 1 }, gems = 60 } },
	{ text = "Entre em uma aliança", check = function(s) return s.alliance ~= nil and s.alliance ~= false end, reward = { gems = 150 } },
	{ text = "Ataque uma nação rival e vença", check = function(s) return s.stats.pvpWins >= 1 end, reward = { gems = 200, items = { sp60 = 1 } } },
	{ text = "Vença 10 batalhas no mapa", check = function(s) return s.stats.kills >= 10 end, reward = { gems = 300, items = { sp60 = 2 } } },
	{ text = "Melhore o Quartel-General para o nível 8", check = function(s) return lv(s, "hq") >= 8 end, reward = { gems = 400, gold = 5000, items = { sp60 = 2 } } },
	{ text = "Destrua um Colosso Blindado", check = function(s) return s.stats.bossKills >= 1 end, reward = { gems = 600, items = { token = 3 } } },
	{ text = "Melhore o Quartel-General para o nível 12", check = function(s) return lv(s, "hq") >= 12 end, reward = { gems = 1000, items = { sp60 = 3 } } },
	{ text = "Capture um Forte no mapa (libera no QG 9)", check = function(s) return s.stats.forts >= 1 end, reward = { gems = 300, items = { sp60 = 2 } } },
}

-- ---------- História ----------
D.STORY = {
	{ title = "Capítulo 1 · A Fenda do Tempo", era = "ww1", hq = 0,
		text = { "Novembro de 1918. No último dia de combate da Grande Guerra, um clarão branco atravessa as trincheiras da Frente Ocidental. Quando a fumaça baixa, o mundo não é mais o mesmo.",
			"A Fenda do Tempo misturou três épocas em uma só: a 1ª Guerra Mundial, a 2ª Guerra e a Guerra Fria. Marechais, generais e chefes de Estado de 1914 a 1991 acordaram no mesmo continente, dividido entre sete potências: o 7x Kingdom.",
			"Você comanda uma base em ruínas. O Marechal Mascarenhas de Moraes, da FEB, se apresenta para o serviço. Reconstrua o Quartel-General, colete recursos e treine seus primeiros soldados." } },
	{ title = "Capítulo 2 · Ecos das Trincheiras", era = "ww1", hq = 3,
		text = { "Os veteranos da 1ª Guerra trazem lições aprendidas a muito custo: metralhadoras, arame farpado e artilharia mudaram a guerra para sempre.",
			"Foch, Pershing, Haig e Atatürk foram vistos nas linhas de frente. Recrute-os no Gabinete de Guerra e lembre-se do triângulo: blindados vencem infantaria, infantaria vence artilharia e artilharia vence blindados." } },
	{ title = "Capítulo 3 · Guerra Relâmpago", era = "ww2", hq = 5,
		text = { "Os comandantes da 2ª Guerra mudam o ritmo do conflito: tanques, rádio e aviação. As nações rivais perceberam o seu crescimento e as primeiras ofensivas já estão a caminho.",
			"Reforce as Fortificações, mantenha tropas na base e guarde recursos no Depósito Blindado. Quando estiver pronto, leve a guerra até eles." } },
	{ title = "Capítulo 4 · A Cortina de Ferro", era = "cold", hq = 8,
		text = { "O continente se divide em blocos. Espiões, corrida armamentista e alianças decidem quem sobrevive. Kennedy e Khrushchev, frente a frente outra vez, sabem que um erro pode custar tudo.",
			"Nenhuma potência vence sozinha: fortaleça sua aliança, peça ajuda nas construções e enfrente os Colossos Blindados que saem da Fenda." } },
	{ title = "Capítulo 5 · O Colosso", era = "cold", boss = true,
		text = { "O Colosso Blindado caiu. Entre os destroços, seus engenheiros encontram um fragmento da própria Fenda do Tempo, ainda pulsando.",
			"Pode ser o caminho de volta para casa dos comandantes ou a chave para unir as sete potências. A história continua…" } },
}

-- ======================================================================
-- Missões diárias (renovam à meia-noite UTC) e baús de atividade
-- ======================================================================
D.DAILY = {
	{ id = "collect", text = "Colete recursos nos edifícios", n = 5, pts = 10 },
	{ id = "build", text = "Comece 2 construções ou melhorias", n = 2, pts = 15 },
	{ id = "train", text = "Treine tropas 2 vezes", n = 2, pts = 15 },
	{ id = "research", text = "Comece 1 pesquisa", n = 1, pts = 10 },
	{ id = "recruit", text = "Recrute 1 comandante", n = 1, pts = 10 },
	{ id = "kill", text = "Derrote 3 inimigos no mapa", n = 3, pts = 20 },
	{ id = "gather", text = "Envie 2 marchas de coleta", n = 2, pts = 15 },
	{ id = "camp", text = "Lute 3 vezes na Campanha, Arena ou Muralha", n = 3, pts = 15 },
	{ id = "speed", text = "Use 3 acelerações", n = 3, pts = 10 },
	{ id = "help", text = "Peça ou dê ajuda na aliança", n = 1, pts = 5 },
	{ id = "scout", text = "Espione 1 alvo no mapa", n = 1, pts = 5 },
	{ id = "quiz", text = "Responda o quiz da Academia Militar", n = 1, pts = 5 },
	{ id = "mini", text = "Jogue 1 minijogo (Tiro, Morse, Código ou Sapadores)", n = 1, pts = 10 },
}
-- ---------- Mercador Itinerante (6 ofertas por dia, com desconto, em Ouro ou Diamantes) ----------
-- n = {mín, máx}; w = peso no sorteio; gems = só em Diamantes
D.MERCHANT_SLOTS = 6
D.MERCHANT_REFRESH_GEMS = 50
D.MERCHANT_REFRESH_MAX = 3
D.MERCHANT_GOLD_PER_GEM = 12.5
D.MERCHANT_OFF = { 10, 20, 30, 40, 50 }
D.MERCHANT_POOL = {
	{ k = "sp15", n = { 2, 5 }, w = 14 },
	{ k = "sp60", n = { 1, 3 }, w = 12 },
	{ k = "sp480", n = { 1, 1 }, w = 3, gems = true },
	{ k = "xp1", n = { 3, 8 }, w = 12 },
	{ k = "xp5", n = { 1, 2 }, w = 6 },
	{ k = "token", n = { 1, 2 }, w = 3, gems = true },
	{ k = "shield", n = { 1, 2 }, w = 5 },
	{ k = "food1", n = { 3, 10 }, w = 12 },
	{ k = "steel1", n = { 3, 10 }, w = 12 },
	{ k = "oil1", n = { 2, 6 }, w = 10 },
	{ k = "gold1", n = { 2, 5 }, w = 6, gems = true },
}

-- ---------- Decorações da base (cosméticas: dão um pouco de poder enquanto estão no lugar) ----------
-- 8 espaços fixos na base (x, z em studs) e um catálogo comprado com Ouro ou Diamantes
D.DECOR_SPOTS = { { 88, 55 }, { 68, 100 }, { 62, 122 }, { 138, 74 }, { 26, 76 }, { 112, 57 }, { 132, 134 }, { 82, 136 } }
D.DECOR = {
	{ id = "flags", name = "Fileira de Bandeiras", icon = "🚩", desc = "Mastros com as cores do seu exército", cost = { gold = 3000 }, power = 200 },
	{ id = "garden", name = "Jardim de Rosas", icon = "🌹", desc = "Canteiros floridos com banco de praça", cost = { gold = 5000 }, power = 300 },
	{ id = "fountain", name = "Chafariz da Vitória", icon = "⛲", desc = "Chafariz de pedra com água correndo", cost = { gold = 8000 }, power = 500 },
	{ id = "obelisk", name = "Obelisco ao Soldado Desconhecido", icon = "🗿", desc = "Memorial com chama eterna", cost = { gold = 15000 }, power = 800 },
	{ id = "search", name = "Holofotes Antiaéreos", icon = "🔦", desc = "Fachos de luz varrendo o céu à noite", gems = 300, power = 600 },
	{ id = "tankmon", name = "Monumento do Tanque", icon = "🛡️", desc = "Tanque histórico sobre pedestal", gems = 500, power = 1000 },
	{ id = "planemon", name = "Caça em Pedestal", icon = "✈️", desc = "Avião de caça erguido em homenagem aos pilotos", gems = 800, power = 1500 },
	{ id = "arch", name = "Arco da Vitória", icon = "🏛️", desc = "Arco monumental de pedra com estandartes", gems = 1200, power = 2500 },
	{ id = "landmark", name = "Marco da Nação", icon = "🗼", desc = "O monumento mais famoso da sua nação, aceso à noite", cost = { gold = 20000 }, power = 1800 },
}
D.DECOR_BY_ID = {}
for _, d in D.DECOR do
	D.DECOR_BY_ID[d.id] = d
end

-- ---------- Passe de Guerra (temporada de 28 dias, 30 níveis) ----------
-- XP do passe vem dos pontos das missões diárias. A trilha grátis é de todos;
-- a premium é liberada com uma compra por temporada. Recompensas não resgatadas
-- somem quando a temporada vira.
D.PASS_DAYS = 28
D.PASS_LEVELS = 30
D.PASS_XP = 90 -- XP por nível (o máximo diário das missões é 135)
D.PASS_LEVEL_GEMS = 100 -- comprar 1 nível com Diamantes
D.PASS_NAMES = { "Trincheiras", "Blitzkrieg", "Ponte Aérea", "Cortina de Ferro", "Corrida Espacial", "Détente" }
function D.passReward(lv: number, paid: boolean)
	if not paid then
		if lv % 10 == 0 then
			return { food = 10000 * (lv / 10), steel = 10000 * (lv / 10), items = { token = 1, sp60 = 1 } }
		elseif lv % 5 == 0 then
			return { gold = 600 * math.ceil(lv / 10), items = { sp60 = 1 } }
		elseif lv % 3 == 0 then
			return { oil = 1500 + 150 * lv, items = { sp15 = 1 } }
		elseif lv % 2 == 0 then
			return { steel = 3000 + 300 * lv, items = { sp5 = 2 } }
		end
		return { food = 3000 + 300 * lv, items = { sp5 = 1 } }
	end
	if lv == D.PASS_LEVELS then
		return { gems = 500, items = { token = 5, xp5 = 5, sp480 = 2 } }
	elseif lv % 10 == 0 then
		return { gems = 300, items = { token = 2, sp480 = 1 } }
	elseif lv % 5 == 0 then
		return { gems = 100, items = { xp5 = 2, sp60 = 2 } }
	elseif lv % 2 == 0 then
		return { gems = 50, items = { sp15 = 2 } }
	end
	return { gems = 50, items = { xp1 = 2 } }
end

-- ---------- Cartão Mensal de Suprimentos ----------
-- Compra: Diamantes na hora e, por 30 dias, um resgate diário.
D.CARD_DAYS = 30
D.CARD_RENEW_DAYS = 3 -- pode renovar quando faltam 3 dias ou menos (os dias se somam)
D.CARD_NOW = { gems = 300 }
D.CARD_DAILY = { gems = 100, items = { sp15 = 1 } }

-- ---------- Roleta de Suprimentos (1 giro grátis por dia; giros extras custam Diamantes) ----------
-- pesos somam 100: o peso é a chance em %, mostrada na tela
D.WHEEL = {
	{ label = "Ouro", rew = { gold = 1500 }, w = 22 },
	{ label = "Comida", rew = { food = 8000 }, w = 18 },
	{ label = "Aceleração", rew = { items = { sp15 = 2 } }, w = 16 },
	{ label = "Aço", rew = { steel = 8000 }, w = 18 },
	{ label = "Diamantes", rew = { gems = 60 }, w = 5 },
	{ label = "Petróleo", rew = { oil = 4000 }, w = 12 },
	{ label = "Manual", rew = { items = { xp5 = 1 } }, w = 8 },
	{ label = "Convocação", rew = { items = { token = 1 } }, w = 1 },
}
D.WHEEL_COST = 40 -- Diamantes por giro extra
D.WHEEL_PAID_MAX = 10 -- giros extras por dia

-- ---------- Eventos semanais (um por semana, em rodízio; a semana vira na segunda 00:00 UTC) ----------
-- pts: quanto vale cada ação. power = poder ganho; trainPow = tropas × nível; killLvl = nível do inimigo;
-- gatherAmt = recursos trazidos do mapa; speedMin = minutos acelerados; o resto conta por vez.
D.EVENTS = {
	{ id = "power", name = "Esforço de Guerra", icon = "📈", desc = "Aumente o poder da sua nação. Construções, pesquisas, tropas e comandantes contam.",
		pts = { power = 1 }, how = { "1 ponto por ponto de poder ganho" } },
	{ id = "mobil", name = "Mobilização Geral", icon = "🎖️", desc = "Treine tropas. Tropas de nível mais alto valem mais pontos.",
		pts = { trainPow = 3, heal = 40 }, how = { "3 pontos por soldado × nível da tropa", "40 pontos por tratamento no hospital" } },
	{ id = "hunt", name = "Caçada no Front", icon = "🎯", desc = "Derrote unidades inimigas no mapa, vença batalhas da Campanha e ataques em grupo.",
		pts = { killLvl = 120, camp = 250, rally = 800, pvp = 600 }, how = { "120 pontos × nível de cada inimigo derrotado", "250 por batalha da Campanha", "800 por ataque em grupo", "600 por ataque a outro jogador" } },
	{ id = "logi", name = "Corrida Logística", icon = "🚚", desc = "Abasteça a nação: colete nos edifícios e traga recursos do mapa.",
		pts = { gatherAmt = 0.1, collect = 40 }, how = { "1 ponto a cada 10 recursos trazidos do mapa", "40 pontos por coleta nos edifícios" } },
	{ id = "cmd", name = "Semana dos Comandantes", icon = "⭐", desc = "Recrute e prepare seus comandantes: recrutamento, acelerações e Campanha.",
		pts = { recruit = 500, speedMin = 5, camp = 300, help = 30 }, how = { "500 por recrutamento", "5 por minuto acelerado", "300 por batalha da Campanha", "30 por ajuda na aliança" } },
}
D.EVENT_BY_ID = {}
for _, e in D.EVENTS do
	D.EVENT_BY_ID[e.id] = e
end
D.EVENT_TIERS = {
	{ pts = 2000, rew = { food = 20000, steel = 20000, items = { sp15 = 3 } } },
	{ pts = 6000, rew = { oil = 10000, gold = 5000, items = { sp60 = 1, xp1 = 5 } } },
	{ pts = 15000, rew = { gems = 150, items = { sp60 = 2, token = 1 } } },
	{ pts = 35000, rew = { gems = 300, items = { sp480 = 1, xp5 = 2, token = 1 } } },
	{ pts = 80000, rew = { gems = 600, items = { sp480 = 2, token = 3, shield8 = 1 } } },
}
-- prêmio do ranking semanal (enviado pelo correio na virada da semana)
D.EVENT_RANK_REW = {
	{ upTo = 1, rew = { gems = 2000, items = { token = 10, sp480 = 5 } } },
	{ upTo = 3, rew = { gems = 1200, items = { token = 6, sp480 = 3 } } },
	{ upTo = 10, rew = { gems = 700, items = { token = 4, sp480 = 2 } } },
	{ upTo = 50, rew = { gems = 300, items = { token = 2, sp60 = 3 } } },
	{ upTo = 100, rew = { gems = 150, items = { token = 1, sp60 = 2 } } },
}

D.DAILY_BY_ID = {}
for _, d in D.DAILY do
	D.DAILY_BY_ID[d.id] = d
end
D.DAILY_CHESTS = {
	{ pts = 20, rew = { food = 3000, steel = 3000, items = { sp5 = 2 } } },
	{ pts = 40, rew = { oil = 1500, gold = 800, items = { sp15 = 2 } } },
	{ pts = 60, rew = { gems = 30, items = { xp1 = 3, sp15 = 1 } } },
	{ pts = 80, rew = { gems = 50, items = { sp60 = 1, xp5 = 1 } } },
	{ pts = 100, rew = { gems = 100, items = { token = 1, sp60 = 1 } } },
}

-- ======================================================================
-- Conquistas (para sempre): cada degrau dá Diamantes
-- ======================================================================
D.ACHIEVEMENTS = {
	{ id = "hq", name = "Quartel-General", text = "Leve o QG ao nível %d", stat = "hq", tiers = { 5, 10, 15, 20, 25 }, gems = { 30, 60, 120, 200, 400 } },
	{ id = "power", name = "Potência Militar", text = "Alcance %s de poder", stat = "power", tiers = { 10000, 50000, 200000, 1000000, 5000000 }, gems = { 30, 60, 120, 250, 500 } },
	{ id = "built", name = "Engenheiro", text = "Termine %d construções", stat = "built", tiers = { 10, 50, 150, 400 }, gems = { 20, 50, 100, 200 } },
	{ id = "trained", name = "Instrutor", text = "Treine %s soldados", stat = "trained", tiers = { 500, 5000, 50000, 250000 }, gems = { 20, 50, 100, 200 } },
	{ id = "kills", name = "Caçador", text = "Derrote %d inimigos no mapa", stat = "kills", tiers = { 10, 50, 200, 1000 }, gems = { 20, 50, 100, 250 } },
	{ id = "bossKills", name = "Quebra-Colossos", text = "Destrua %d Colossos Blindados", one = "Destrua 1 Colosso Blindado", stat = "bossKills", tiers = { 1, 5, 20, 100 }, gems = { 50, 100, 200, 400 } },
	{ id = "gathers", name = "Logística", text = "Envie %d marchas de coleta", stat = "gathers", tiers = { 10, 50, 200, 1000 }, gems = { 20, 50, 100, 200 } },
	{ id = "camp", name = "Veterano", text = "Lute %d vezes na Campanha", stat = "camp", tiers = { 10, 50, 200, 1000 }, gems = { 20, 50, 100, 200 } },
	{ id = "forts", name = "Conquistador", text = "Capture %d Fortes ou a Capital", one = "Capture 1 Forte ou a Capital", stat = "forts", tiers = { 1, 5, 20, 100 }, gems = { 50, 100, 200, 400 } },
	{ id = "pvpWins", name = "Invasor", text = "Vença %d ataques contra bases", one = "Vença 1 ataque contra uma base", stat = "pvpWins", tiers = { 1, 10, 50, 200 }, gems = { 30, 60, 120, 250 } },
	{ id = "heroes", name = "Estado-Maior", text = "Tenha %d comandantes", stat = "heroes", tiers = { 3, 6, 10, 15, 19 }, gems = { 20, 50, 100, 200, 400 } },
	{ id = "arenaWins", name = "Gladiador", text = "Vença %d lutas na Arena", one = "Vença 1 luta na Arena", stat = "arenaWins", tiers = { 1, 10, 50, 200, 500 }, gems = { 20, 50, 100, 200, 400 } },
	{ id = "league", name = "Elite da Arena", text = "Chegue à liga %s", stat = "league", tiers = { 2, 3, 4, 5, 6 }, gems = { 30, 60, 120, 250, 500 } },
	{ id = "bossDmg", name = "Descarrilador", text = "Cause %s de dano no Trem Blindado", stat = "bossDmg", tiers = { 10000, 100000, 1000000, 10000000 }, gems = { 30, 80, 200, 500 } },
	{ id = "parades", name = "Mestre de Cerimônias", text = "Desfiles militares feitos: %s", stat = "parades", tiers = { 1, 7, 30, 100 }, gems = { 20, 60, 150, 400 } },
	{ id = "convoys", name = "Senhor dos Mares", text = "Comboios que voltaram ao porto: %s", stat = "convoys", tiers = { 3, 20, 80, 300 }, gems = { 20, 60, 150, 400 } },
	{ id = "villages", name = "Libertador", text = "Vilarejos libertados: %s", stat = "villages", tiers = { 1, 4, 8, 12 }, gems = { 20, 60, 150, 400 } },
	{ id = "bullseyes", name = "Olho de Artilheiro", text = "Tiros na mosca no Campo de Tiro: %s", stat = "bullseyes", tiers = { 1, 10, 40, 150 }, gems = { 20, 60, 150, 400 } },
	{ id = "mascots", name = "Amigo dos Bichos", text = "Níveis de mascote conquistados: %s", stat = "mascotLv", tiers = { 5, 15, 30, 60 }, gems = { 20, 60, 150, 400 } },
	{ id = "salutes", name = "Respeitado", text = "Continências recebidas na sua base: %s", stat = "salutes", tiers = { 1, 10, 50, 200 }, gems = { 20, 60, 150, 400 } },
	{ id = "ops", name = "Comando Especial", text = "Operações Especiais cumpridas: %s", stat = "ops", tiers = { 1, 10, 50, 150 }, gems = { 20, 60, 150, 400 } },
	{ id = "atw", name = "Dia D", text = "Casamatas da Muralha do Atlântico tomadas: %s", stat = "atwTop", tiers = { 5, 15, 30, 40 }, gems = { 30, 80, 200, 500 } },
	{ id = "mines", name = "Sapador", text = "Campos minados limpos por completo: %s", stat = "minesWon", tiers = { 1, 7, 30, 100 }, gems = { 20, 60, 150, 400 } },
	{ id = "bonds", name = "Poupança de Guerra", text = "Títulos de Guerra resgatados: %s", stat = "bondsCashed", tiers = { 1, 10, 40, 120 }, gems = { 20, 60, 150, 400 } },
	{ id = "chron", name = "Cronista", text = "Prêmios da Crônica da Guerra resgatados: %s", stat = "chronClaims", tiers = { 1, 4, 8, 16 }, gems = { 30, 80, 200, 500 } },
	{ id = "guard", name = "Muralha Viva", text = "Ataques repelidos na defesa da base: %s", stat = "defWins", tiers = { 1, 10, 30, 100 }, gems = { 20, 60, 150, 400 } },
	{ id = "air", name = "Ás da Aviação", text = "Bombardeios do Apoio Aéreo: %s", stat = "airStrikes", tiers = { 1, 15, 60, 200 }, gems = { 20, 60, 150, 400 } },
	{ id = "assist", name = "Intendente", text = "Remessas enviadas a membros da aliança: %s", stat = "assistSent", tiers = { 1, 10, 50, 150 }, gems = { 20, 60, 150, 400 } },
	{ id = "reinf", name = "Escudo Aliado", text = "Soldados enviados de reforço a aliados: %s", stat = "reinfSent", tiers = { 500, 5000, 30000, 150000 }, gems = { 20, 60, 150, 400 } },
	{ id = "flags", name = "Desbravador", text = "Bandeiras de território fincadas: %s", stat = "flags", tiers = { 1, 5, 20, 60 }, gems = { 20, 60, 150, 400 } },
	{ id = "digs", name = "Caçador de Tesouros", text = "Esconderijos abertos pelos sapadores: %s", stat = "digs", tiers = { 1, 10, 40, 150 }, gems = { 20, 60, 150, 400 } },
	{ id = "nwar", name = "Patriota", text = "Pontos de guerra somados para a sua nação: %s", stat = "nwPts", tiers = { 1000, 10000, 50000, 200000 }, gems = { 20, 60, 150, 400 } },
	{ id = "forged", name = "Mestre Ferreiro", text = "Peças forjadas na Forja de Campanha: %s", stat = "forged", tiers = { 1, 5, 20, 60 }, gems = { 20, 60, 150, 400 } },
	{ id = "monu", name = "Pedra Fundamental", text = "Blocos doados ao Monumento da Vitória: %s", stat = "monu", tiers = { 1, 10, 50, 150 }, gems = { 20, 60, 150, 400 } },
	{ id = "ws", name = "Mestre Mecânico", text = "Níveis de blindados melhorados na Oficina: %s", stat = "ws", tiers = { 1, 5, 15, 40 }, gems = { 20, 60, 150, 400 } },
	{ id = "seaSunk", name = "Caçador de Submarinos", text = "Navios inimigos afundados na Caça aos Submarinos: %s", stat = "seaSunk", tiers = { 5, 30, 120, 400 }, gems = { 20, 60, 150, 400 } },
	{ id = "flak", name = "Ás da Antiaérea", text = "Bombardeiros derrubados na Defesa Antiaérea: %s", stat = "flak", tiers = { 10, 50, 200, 600 }, gems = { 20, 60, 150, 400 } },
	{ id = "radar", name = "Sentinela", text = "Ataques de outros comandantes vistos pelo radar: %s", stat = "radar", tiers = { 1, 10, 40, 120 }, gems = { 20, 50, 120, 300 } },
	{ id = "codes", name = "Mensageiro", text = "Códigos de Resgate usados: %s", stat = "codes", tiers = { 1, 3, 6, 10 }, gems = { 10, 30, 60, 120 } },
	{ id = "morse", name = "Telegrafista", text = "Mensagens transmitidas em Morse: %s", stat = "morse", tiers = { 1, 7, 30, 100 }, gems = { 20, 60, 150, 400 } },
	{ id = "ciphers", name = "Criptoanalista", text = "Mensagens decifradas: %s", stat = "ciphers", tiers = { 1, 7, 30, 100 }, gems = { 20, 60, 150, 400 } },
	{ id = "pigeons", name = "Pombal Real", text = "Cartas do Pombo-Correio pegas: %s", stat = "pigeons", tiers = { 1, 20, 100, 400 }, gems = { 10, 40, 120, 300 } },
	{ id = "maze", name = "Rato de Trincheira", text = "Andar mais alto no Labirinto das Trincheiras: %s", stat = "mazeTop", tiers = { 5, 15, 25, 30 }, gems = { 30, 80, 200, 500 } },
	{ id = "album", name = "Colecionador", text = "Figurinhas diferentes no álbum: %s", stat = "albumCards", tiers = { 8, 16, 24, 32 }, gems = { 30, 80, 200, 500 } },
	{ id = "rockets", name = "Pirotécnico", text = "Foguetes soltos no Réveillon: %s", stat = "rockets", tiers = { 1, 8, 20, 35 }, gems = { 10, 40, 100, 250 } },
	{ id = "airdrops", name = "Ponte Aérea", text = "Caixas de suprimentos abertas: %s", stat = "airdrops", tiers = { 5, 30, 100, 500 }, gems = { 20, 50, 120, 300 } },
	{ id = "space", name = "Rumo às Estrelas", text = "Lançamentos espaciais feitos: %s", stat = "space", tiers = { 1, 3, 5, 7 }, gems = { 30, 80, 150, 300 } },
	{ id = "research", name = "Ciência de Guerra", text = "Some %d níveis de pesquisa", stat = "research", tiers = { 5, 20, 50, 100 }, gems = { 20, 50, 100, 200 } },
}
D.ACH_BY_ID = {}
for _, a in D.ACHIEVEMENTS do
	D.ACH_BY_ID[a.id] = a
end
D.MAIL_MAX = 60

-- ======================================================================
-- Reino compartilhado (multiplayer)
-- ======================================================================
D.KINGDOM_SEED = 19141991 -- todos os jogadores no mesmo continente
D.PVP_MIN_HQ = 6
-- Trem Blindado: chefão diário do reino (todos atacam o mesmo; o dano de todos soma)
D.BOSS_NAME = "Trem Blindado"
D.BOSS_HQ = 3 -- libera no QG 3
D.BOSS_HITS = 8 -- ataques por dia
D.BOSS_ROUNDS = 6 -- cada assalto dura no máximo 6 rodadas
D.BOSS_DEAD = 0.1 -- 10% das baixas morrem; o resto vai para o hospital
D.BOSS_TROOPS = { inf1 = 60000, art1 = 40000, tnk1 = 40000 } -- muitas tropas que batem fraco: todo nível consegue causar dano
D.BOSS_MODS = { atk = -0.95, hp = 2 }
D.BOSS_PTS = 10 -- pontos de dano por soldado do trem abatido
D.BOSS_GLOBAL_HP = 1500000 -- dano somado do reino para derrubar o trem do dia
D.BOSS_TIERS = { -- metas de dano pessoal do dia
	{ pts = 3000, rew = { gold = 3000, items = { sp15 = 1 } } },
	{ pts = 10000, rew = { gems = 20, items = { xp1 = 2 } } },
	{ pts = 30000, rew = { gems = 40, items = { sp60 = 1 } } },
	{ pts = 80000, rew = { gems = 80, items = { xp5 = 1, sp60 = 1 } } },
	{ pts = 200000, rew = { gems = 150, items = { sp60 = 3 } } },
}
D.BOSS_GLOBAL_REW = { gems = 100, items = { sp60 = 2 } } -- quem atacou quando o reino derruba o trem
-- vice-comandante nas marchas: metade dos bônus de combate e de coleta, habilidade própria e metade do XP
D.VICE_HQ = 5
D.VICE_SHARE = 0.5
D.VICE_SKILL_EVERY = 4 -- a habilidade do vice dispara a cada 4 rodadas (a do principal, a cada 3) -- abaixo disso: proteção de iniciante (não ataca nem é atacado)
-- espionagem: batedores mostram tropas e recursos de bases, nações rivais e Fortes
D.SCOUT_GOLD = 40 -- ouro por nível do QG
D.SCOUT_MAX = 2 -- batedores ao mesmo tempo
D.INTEL_TTL = 15 * 60 -- relatório vale por 15 min
D.PVP_LOOT_SHARE = 0.25 -- parte dos recursos desprotegidos que pode ser saqueada
D.RIVAL_DAYS = 7 -- bases de quem não entra há mais tempo somem do mapa
D.MAX_RIVALS = 30
-- Alianças reais (de jogadores)
-- ---------- Museu de Guerra: relíquias históricas que dão bônus permanentes ----------
-- rar: 1 comum, 2 rara, 3 épica · key: bônus (atk, def, hp, march, gather, train, build, prod) · per: bônus por nível
D.RELIC_RARITY = {
	{ name = "Comum", color = "#9aa58a", per = 0.004, dup = 5, w = 60 },
	{ name = "Rara", color = "#4f9ad6", per = 0.006, dup = 10, w = 30 },
	{ name = "Épica", color = "#b06ad6", per = 0.01, dup = 25, w = 10 },
}
D.RELIC_MAX = 5
D.relicUpCost = function(lvl: number): number
	return 20 * lvl -- fragmentos para ir do nível lvl ao lvl+1
end
D.RELICS = {
	{ id = "adrian", era = 1, rar = 1, ic = "🪖", key = "def", y = "1915", name = "Capacete Adrian", text = "Capacete de aço adotado pelo exército francês em 1915 para proteger os soldados dos estilhaços nas trincheiras." },
	{ id = "mascara", era = 1, rar = 1, ic = "😷", key = "hp", y = "1915", name = "Máscara de gás", text = "Depois dos primeiros ataques com gás, em 1915, os exércitos passaram a dar máscaras de proteção a todos os soldados." },
	{ id = "telegrafo", era = 1, rar = 2, ic = "📟", key = "march", y = "1914", name = "Telégrafo de campanha", text = "Fios estendidos até a linha de frente levavam ordens em código Morse entre os quartéis e as trincheiras." },
	{ id = "cherami", era = 1, rar = 2, ic = "🕊️", key = "hp", y = "1918", name = "Cher Ami, o pombo-correio", text = "Em outubro de 1918, na França, este pombo levou a mensagem de um batalhão americano cercado e ajudou a salvar quase 200 soldados." },
	{ id = "marki", era = 1, rar = 3, ic = "🛡️", key = "atk", y = "1916", name = "Maquete do tanque Mark I", text = "O britânico Mark I foi o primeiro tanque usado em combate, na Batalha do Somme, em setembro de 1916." },
	{ id = "m1", era = 2, rar = 1, ic = "⛑️", key = "def", y = "1941", name = "Capacete M1", text = "Capacete dos soldados americanos a partir de 1941, usado ainda por décadas depois da guerra." },
	{ id = "willys", era = 2, rar = 1, ic = "🚙", key = "march", y = "1941", name = "Jipe Willys MB", text = "Leve e resistente, foi fabricado aos milhares para os aliados e levava tropas, feridos e suprimentos em qualquer terreno." },
	{ id = "scr300", era = 2, rar = 2, ic = "📻", key = "gather", y = "1943", name = "Rádio SCR-300", text = "Rádio de mochila americano, um dos primeiros chamados de \"walkie-talkie\". Deixava os pelotões falarem com o comando." },
	{ id = "cobra", era = 2, rar = 2, ic = "🐍", key = "atk", y = "1944", name = "Distintivo \"A Cobra Vai Fumar\"", text = "Símbolo da Força Expedicionária Brasileira, que lutou na Itália em 1944 e 1945. Respondia a quem dizia que era mais fácil uma cobra fumar do que o Brasil ir à guerra." },
	{ id = "enigma", era = 2, rar = 3, ic = "🔐", key = "train", y = "1939–1945", name = "Máquina Enigma", text = "Máquina de cifrar das forças alemãs. Os decifradores aliados de Bletchley Park, na Inglaterra, conseguiram ler muitas das mensagens." },
	{ id = "muro", era = 3, rar = 1, ic = "🧱", key = "def", y = "1989", name = "Pedaço do Muro de Berlim", text = "Fragmento do muro que dividiu Berlim de 1961 até ser aberto em 9 de novembro de 1989." },
	{ id = "boinaonu", era = 3, rar = 1, ic = "🔵", key = "hp", y = "1957", name = "Capacete azul da ONU", text = "Usado pelas forças de paz das Nações Unidas. O Brasil enviou o Batalhão Suez à missão da ONU no Egito de 1957 a 1967." },
	{ id = "sputnik", era = 3, rar = 2, ic = "🛰️", key = "build", y = "1957", name = "Réplica do Sputnik 1", text = "Esfera de metal com quatro antenas: o primeiro satélite artificial, lançado pela União Soviética em 4 de outubro de 1957." },
	{ id = "u2", era = 3, rar = 2, ic = "📷", key = "march", y = "1960", name = "Câmera do avião U-2", text = "O avião espião americano U-2 fotografava de muito alto. Em 1960, um deles foi abatido sobre a União Soviética e o piloto Francis Gary Powers foi capturado." },
	{ id = "linha", era = 3, rar = 3, ic = "☎️", key = "prod", y = "1963", name = "Linha Direta Washington–Moscou", text = "Criada em 1963, depois da Crise dos Mísseis, para os líderes se falarem rápido numa emergência. No começo era um teletipo, não um telefone." },
}
D.RELIC_BY_ID = {}
for _, r in D.RELICS do
	D.RELIC_BY_ID[r.id] = r
end
-- coleção completa de uma era (as 5 peças, em qualquer nível)
D.RELIC_SETS = {
	{ era = 1, name = "Coleção da Grande Guerra", bonus = { def = 0.02 }, text = "+2% defesa" },
	{ era = 2, name = "Coleção da 2ª Guerra", bonus = { atk = 0.02 }, text = "+2% ataque" },
	{ era = 3, name = "Coleção da Guerra Fria", bonus = { prod = 0.05 }, text = "+5% produção" },
}
D.RELIC_KEY_NAME = { atk = "ataque", def = "defesa", hp = "vida das tropas", march = "velocidade de marcha", gather = "coleta", train = "velocidade de treino", build = "velocidade de construção", prod = "produção" }
-- chance de encontrar uma relíquia em cada fonte
D.RELIC_SOURCES = {
	{ id = "boss", name = "Ataque ao Trem Blindado", chance = 0.3 },
	{ id = "fort", name = "Captura de Forte ou da Capital", chance = 1 },
	{ id = "camp", name = "Vitória na Campanha", chance = 0.12 },
	{ id = "arena", name = "Vitória na Arena", chance = 0.08 },
	{ id = "mon", name = "Vitória contra inimigos no mapa", chance = 0.06 },
	{ id = "ops", name = "Operação Especial difícil cumprida", chance = 0.25 },
}
D.RELIC_SOURCE_BY_ID = {}
for _, r in D.RELIC_SOURCES do
	D.RELIC_SOURCE_BY_ID[r.id] = r
end

-- ---------- Jornal do Front: "neste dia na história" (1914–1991) ----------
-- m/d/y = data do fato; ic = ilustração; era = 1 (1ª Guerra), 2 (2ª Guerra), 3 (Guerra Fria)
D.NEWS_GOLD = 60 -- ouro por nível do QG ao ler a edição do dia
D.NEWS_BONUS = { gems = 5 }
D.NEWS_STREAK = 7 -- 7 dias seguidos lendo: baú de bônus
D.NEWS_STREAK_REW = { gems = 50, items = { sp60 = 2 } }

-- ---------- Corrida Espacial (projeto de longo prazo na base, a partir do QG 8) ----------
-- cada marco real é um lançamento: custa recursos, pede um QG mínimo e dá bônus permanente
D.SPACE = {
	{ id = "sputnik", name = "Sputnik 1", y = "1957", side = "su", hq = 8, cost = { steel = 12000, oil = 6000, gold = 700 }, gems = 100, bonus = { prod = 0.02 },
		x = "Em 4 de outubro de 1957, a União Soviética pôs em órbita o Sputnik 1, o primeiro satélite artificial. A esfera de metal de 58 cm transmitia um bipe que radioamadores do mundo todo podiam ouvir." },
	{ id = "explorer", name = "Explorer 1", y = "1958", side = "us", hq = 10, cost = { steel = 30000, oil = 15000, gold = 1800 }, gems = 150, bonus = { gather = 0.03 },
		x = "Em 31 de janeiro de 1958, os Estados Unidos lançaram o Explorer 1, seu primeiro satélite. Os instrumentos dele ajudaram a descobrir os cinturões de radiação de Van Allen, em volta da Terra." },
	{ id = "vostok", name = "Vostok 1", y = "1961", side = "su", hq = 12, cost = { steel = 80000, oil = 40000, gold = 4500 }, gems = 200, bonus = { march = 0.03 },
		x = "Em 12 de abril de 1961, o soviético Yuri Gagarin se tornou o primeiro ser humano no espaço, dando uma volta completa na Terra em 108 minutos." },
	{ id = "glenn", name = "Friendship 7", y = "1962", side = "us", hq = 14, cost = { steel = 200000, oil = 100000, gold = 11000 }, gems = 300, bonus = { train = 0.03 },
		x = "Em 20 de fevereiro de 1962, John Glenn se tornou o primeiro americano a orbitar a Terra, com três voltas a bordo da cápsula Friendship 7." },
	{ id = "voskhod", name = "Voskhod 2", y = "1965", side = "su", hq = 16, cost = { steel = 550000, oil = 270000, gold = 28000 }, gems = 400, bonus = { build = 0.03 },
		x = "Em 18 de março de 1965, o soviético Alexei Leonov saiu da nave Voskhod 2 e fez a primeira caminhada espacial, com cerca de 12 minutos fora da cápsula." },
	{ id = "apollo11", name = "Apollo 11", y = "1969", side = "us", hq = 18, cost = { steel = 1400000, oil = 700000, gold = 70000 }, gems = 600, bonus = { atk = 0.02, def = 0.02 },
		x = "Em 20 de julho de 1969, Neil Armstrong e Buzz Aldrin pousaram na Lua com o módulo Eagle, enquanto Michael Collins ficava em órbita. Armstrong foi o primeiro a pisar no solo lunar." },
	{ id = "soyuz", name = "Apollo–Soyuz", y = "1975", side = "both", hq = 20, cost = { steel = 3600000, oil = 1800000, gold = 180000 }, gems = 1000, bonus = { hp = 0.03, prod = 0.03 },
		x = "Em 17 de julho de 1975, uma nave americana Apollo e uma soviética Soyuz se acoplaram em órbita. Os tripulantes trocaram apertos de mão e presentes: foi a primeira missão conjunta das duas potências." },
}
D.SPACE_KEY_NAME = { atk = "ataque", def = "defesa", hp = "vida das tropas", march = "velocidade de marcha", gather = "coleta", train = "velocidade de treino", build = "velocidade de construção", prod = "produção" }

-- ---------- Datas Históricas (um dia de bônus e presente em datas marcantes, horário UTC) ----------
D.HIST_DAYS = {
	{ m = 2, d = 21, ic = "🇧🇷", name = "Monte Castelo", y = "1945", bonus = { atk = 0.1 }, rew = { gems = 50, items = { sp60 = 1 } },
		x = "Em 21 de fevereiro de 1945, depois de várias tentativas, a Força Expedicionária Brasileira conquistou o Monte Castelo, no norte da Itália, sob neve e fogo inimigo." },
	{ m = 4, d = 12, ic = "🚀", name = "Dia de Gagarin", y = "1961", bonus = { build = 0.1 }, rew = { gems = 50, items = { sp60 = 1 } },
		x = "Em 12 de abril de 1961, Yuri Gagarin foi o primeiro ser humano a ir ao espaço, a bordo da Vostok 1." },
	{ m = 5, d = 8, ic = "🕊️", name = "Dia da Vitória na Europa", y = "1945", bonus = { train = 0.1 }, rew = { gems = 50, items = { token = 1 } },
		x = "Em 8 de maio de 1945 entrou em vigor a rendição incondicional da Alemanha. Multidões comemoraram nas ruas de Londres, Paris, Nova York e Rio de Janeiro." },
	{ m = 6, d = 6, ic = "🪖", name = "Dia D", y = "1944", bonus = { march = 0.15 }, rew = { gems = 50, items = { sp60 = 1 } },
		x = "Em 6 de junho de 1944, mais de 150 mil soldados aliados desembarcaram nas praias da Normandia, na maior operação anfíbia da história." },
	{ m = 7, d = 20, ic = "🌕", name = "Pouso na Lua", y = "1969", bonus = { gather = 0.1 }, rew = { gems = 50, items = { sp60 = 1 } },
		x = "Em 20 de julho de 1969, o módulo Eagle da Apollo 11 pousou na Lua. Horas depois, Neil Armstrong deu o primeiro passo no solo lunar." },
	{ m = 8, d = 15, ic = "🎌", name = "Fim da Guerra no Pacífico", y = "1945", bonus = { def = 0.1 }, rew = { gems = 50, items = { token = 1 } },
		x = "Em 15 de agosto de 1945, o imperador Hirohito anunciou pelo rádio a rendição do Japão. A assinatura formal foi em 2 de setembro, no encouraçado USS Missouri." },
	{ m = 11, d = 9, ic = "🧱", name = "Queda do Muro de Berlim", y = "1989", bonus = { prod = 0.1 }, rew = { gems = 50, items = { sp60 = 1 } },
		x = "Na noite de 9 de novembro de 1989, os portões do Muro de Berlim foram abertos. Berlinenses dos dois lados subiram no muro e começaram a derrubá-lo com martelos." },
	{ m = 11, d = 11, ic = "🌺", name = "Armistício", y = "1918", bonus = { hp = 0.1 }, rew = { gems = 50, items = { token = 1 } },
		x = "Às 11 horas de 11 de novembro de 1918, entrou em vigor o armistício assinado num vagão de trem em Compiègne. Os canhões da Primeira Guerra Mundial silenciaram." },
}

-- ---------- Comboios do Atlântico (porto no lago da base) ----------
D.CONVOY_HQ = 5
D.CONVOY_SHIPS = 3
D.CONVOY_LOSS = 0.5 -- carga perdida se um U-boat atacar
D.CONVOY_ESCORT_OIL = 200 -- × nível do QG; a escolta corta o risco pela metade
D.CONVOY_CARGO = { food = 400, steel = 300, oil = 150, gold = 20 } -- × nível do QG × peso da rota
D.CONVOY_ROUTES = {
	{ id = "halifax", name = "Atlântico Norte", path = "Halifax → Liverpool", min = 60, mul = 1, risk = 0.2 },
	{ id = "murmansk", name = "Comboio do Ártico", path = "Islândia → Murmansk", min = 240, mul = 4.5, risk = 0.35 },
	{ id = "recife", name = "Atlântico Sul", path = "Recife → Gibraltar", min = 480, mul = 9, risk = 0.15 },
}
D.CONVOY_TEXT = "Na Batalha do Atlântico (1939–1945), submarinos alemães, os U-boats, caçavam os navios mercantes que levavam comida, combustível e armas para a Grã-Bretanha e a União Soviética. Os Aliados passaram a navegar em comboios protegidos por navios de escolta. Em agosto de 1942, depois que U-boats afundaram vários navios mercantes na costa brasileira, o Brasil declarou guerra ao Eixo, e a Marinha do Brasil passou a escoltar comboios no Atlântico Sul."
D.CONVOY_SHIP_NAMES = { "Liberty Esperança", "Liberty Santos", "Liberty Aurora" }

-- ---------- Sala de Criptografia (mensagem cifrada do dia) ----------
D.CIPHER_GEMS = 25
D.CIPHER_GOLD = 150 -- × nível do QG
D.CIPHER_TEXT = "Na Segunda Guerra, os alemães cifravam suas ordens com a máquina Enigma, que trocava cada letra por outra usando rotores que giravam a cada tecla. Em Bletchley Park, na Inglaterra, matemáticos como Alan Turing construíram máquinas, as Bombes, para descobrir a posição dos rotores a cada dia. A cifra daqui é mais simples, de um rotor só: gire até a mensagem fazer sentido."
-- mensagens reais da época (sem acentos, como num telegrama)
D.CIPHERS = {
	{ msg = "TORA TORA TORA", y = "1941", src = "Sinal japonês de que o ataque a Pearl Harbor pegou os americanos de surpresa" },
	{ msg = "OS LONGOS SOLUCOS DOS VIOLINOS DO OUTONO", y = "1944", src = "Verso de Verlaine lido pela rádio BBC para avisar a Resistência Francesa que a invasão estava perto" },
	{ msg = "A COBRA VAI FUMAR", y = "1944", src = "Lema da Força Expedicionária Brasileira, que foi lutar na Itália" },
	{ msg = "NUNCA TANTOS DEVERAM TANTO A TAO POUCOS", y = "1940", src = "Churchill sobre os pilotos da Batalha da Inglaterra" },
	{ msg = "EU VOLTAREI", y = "1942", src = "MacArthur ao deixar as Filipinas; ele voltou em outubro de 1944" },
	{ msg = "A AGUIA POUSOU", y = "1969", src = "Armstrong avisa que o módulo Eagle, da Apollo 11, desceu na Lua" },
	{ msg = "EU SOU UM BERLINENSE", y = "1963", src = "Kennedy em Berlim Ocidental, dois anos depois de erguido o Muro" },
	{ msg = "DERRUBE ESTE MURO", y = "1987", src = "Reagan, diante do Portão de Brandemburgo, pedindo a Gorbachev o fim do Muro de Berlim" },
	{ msg = "AVANTE SEMPRE", y = "1918", src = "Ordem do dia nos últimos meses da Primeira Guerra, durante a Ofensiva dos Cem Dias" },
	{ msg = "SANGUE SUOR E LAGRIMAS", y = "1940", src = "Churchill no primeiro discurso como primeiro-ministro: só podia oferecer sangue, trabalho, lágrimas e suor" },
}

-- ---------- Incêndio na base (depois de perder uma defesa) ----------
D.FIRE_MIN = 20 -- minutos queimando se ninguém apagar
D.FIRE_PROD = 0.2 -- produção perdida enquanto queima

-- ---------- Ponte Aérea (caixas de suprimentos caem de paraquedas na base) ----------
D.AIRDROP_HQ = 3
D.AIRDROP_EVERY = 2 * 3600 -- uma caixa nova a cada 2 h
D.AIRDROP_MAX = 3 -- caixas esperando no chão, no máximo
D.AIRDROP_SPOTS = 10 -- lugares de pouso na base (o cliente sabe onde ficam)
D.AIRDROP_TEXT = "De junho de 1948 a maio de 1949, a União Soviética bloqueou as estradas, os trilhos e os canais que levavam a Berlim Ocidental. Estados Unidos, Reino Unido e aliados responderam com a Ponte Aérea de Berlim: em cerca de 278 mil voos, aviões de carga levaram mais de 2,3 milhões de toneladas de comida, carvão e remédios à cidade. O piloto americano Gail Halvorsen ficou famoso por soltar chocolates presos a paraquedas de lenço para as crianças."
-- conteúdo da caixa (chances mostradas no painel). perHq: quantidade × nível do QG
D.AIRDROP_LOOT = {
	{ w = 30, label = "Comida", ic = "🌾", res = "food", perHq = 800 },
	{ w = 25, label = "Aço", ic = "🔩", res = "steel", perHq = 500 },
	{ w = 18, label = "Petróleo", ic = "🛢️", res = "oil", perHq = 300 },
	{ w = 15, label = "Aceleração 15 min", ic = "⏩", item = "sp15" },
	{ w = 10, label = "10 Diamantes", ic = "💎", gems = 10 },
	{ w = 2, label = "Chocolate do Halvorsen: 60 Diamantes", ic = "🍫", gems = 60 },
}

-- ---------- Vilarejos do mapa-múndi (reconhecimento aéreo e tributo diário) ----------
D.VIL_HQ = 4
D.VIL_MIN_DC = 66 -- distância mínima (em casas) do centro do mapa
D.VIL_SEC_PER_TILE = 3 -- voo de reconhecimento: segundos por casa (ida)
D.VIL_TRAVEL_MIN = 30
D.VIL_TRAVEL_MAX = 300
D.VIL_OIL = 60 -- petróleo por nível do QG para cada voo
D.VIL_TRIBUTE = { gold = 300, food = 300 } -- por vilarejo libertado, por nível do QG, uma vez por dia
D.VILLAGES = {
	{ name = "Sainte-Mère-Église", country = "França", text = "Um dos primeiros vilarejos libertados na Normandia, na madrugada de 6 de junho de 1944, por paraquedistas americanos. Um deles, John Steele, ficou pendurado pelo paraquedas na torre da igreja." },
	{ name = "Carentan", country = "França", text = "Ficava entre as praias de Utah e Omaha. Paraquedistas americanos tomaram a cidade em 12 de junho de 1944, ligando as duas cabeças de praia." },
	{ name = "Arromanches", country = "França", text = "Ali os Aliados montaram o porto artificial Mulberry B em junho de 1944. Restos dos blocos de concreto ainda aparecem no mar." },
	{ name = "Oosterbeek", country = "Holanda", text = "Na Operação Market Garden, em setembro de 1944, paraquedistas britânicos ficaram cercados ali por nove dias antes de recuar pelo rio Reno." },
	{ name = "Foy", country = "Bélgica", text = "Vilarejo perto de Bastogne, disputado durante a Batalha das Ardenas, no inverno de 1944 para 1945." },
	{ name = "Bastogne", country = "Bélgica", text = "Cercada em dezembro de 1944. Quando os alemães pediram a rendição, o general americano Anthony McAuliffe respondeu só \"Nuts!\" (\"Bobagem!\"). O cerco terminou em 26 de dezembro." },
	{ name = "Passchendaele", country = "Bélgica", text = "Deu nome à Terceira Batalha de Ypres, em 1917, lutada em lama profunda. Tropas canadenses tomaram o vilarejo em novembro daquele ano." },
	{ name = "Vimy", country = "França", text = "Em abril de 1917, as quatro divisões canadenses lutaram juntas pela primeira vez e tomaram a crista de Vimy." },
	{ name = "Beaumont-Hamel", country = "França", text = "No primeiro dia da Batalha do Somme, 1º de julho de 1916, o Regimento da Terra Nova sofreu perdas enormes ali. Hoje o lugar é um parque memorial." },
	{ name = "Fromelles", country = "França", text = "Primeira grande batalha de tropas australianas na frente ocidental, em julho de 1916." },
	{ name = "Prokhorovka", country = "União Soviética", text = "Perto deste vilarejo, em 12 de julho de 1943, aconteceu um dos maiores combates de tanques da história, parte da Batalha de Kursk." },
	{ name = "Montese", country = "Itália", text = "Em 14 de abril de 1945, a Força Expedicionária Brasileira tomou Montese, uma das batalhas mais duras da FEB na Itália." },
}
-- o que a patrulha encontra ao libertar um vilarejo (chances mostradas no painel)
D.VIL_LOOT = {
	{ w = 30, label = "Ouro", ic = "🪙", res = "gold", perHq = 1500 },
	{ w = 25, label = "Comida", ic = "🌾", res = "food", perHq = 1500 },
	{ w = 20, label = "Aço", ic = "🔩", res = "steel", perHq = 800 },
	{ w = 15, label = "Aceleração 1 h", ic = "⏩", item = "sp60" },
	{ w = 8, label = "30 Diamantes", ic = "💎", gems = 30 },
	{ w = 2, label = "Tesouro escondido: 150 Diamantes", ic = "🏺", gems = 150 },
}

-- ---------- Campo de Tiro de Artilharia (minijogo diário: ângulo + carga contra vento) ----------
D.RANGE_HQ = 2
D.RANGE_SHOTS = 3 -- tiros por dia
D.RANGE_G = 9.8
D.RANGE_ANGLE = { 15, 75 } -- graus
D.RANGE_POWER = { 20, 50 } -- velocidade de saída (m/s)
D.RANGE_DIST = { 60, 200 } -- distância do alvo (m)
D.RANGE_WIND = 1.2 -- vento: aceleração lateral máxima no sentido do tiro (m/s²), + a favor, - contra
D.RANGE_SCORE = { { m = 3, pts = 3, label = "Na mosca!" }, { m = 8, pts = 2, label = "Muito perto" }, { m = 16, pts = 1, label = "Perto" } }
D.RANGE_GOLD = 150 -- ouro por ponto, por nível do QG
D.RANGE_PERFECT_GEMS = 30 -- três tiros na mosca no mesmo dia
D.RANGE_TEXT = "Na Primeira Guerra Mundial, a artilharia causou a maior parte das baixas. Os artilheiros quase nunca viam o alvo: observadores em trincheiras, balões e aviões avisavam por telefone ou rádio se o tiro caiu \"curto\" ou \"longo\", e a bateria corrigia o ângulo e a carga. O vento, a temperatura e até o desgaste do cano mudavam o ponto de queda."

-- painel "Bem-vindo de volta": aparece se o jogador ficou fora pelo menos isso
D.AWAY_MIN = 20 * 60

-- ---------- Telégrafo Morse (minijogo diário: transmitir uma palavra em pontos e traços) ----------
D.MORSE = {
	A = ".-", B = "-...", C = "-.-.", D = "-..", E = ".", F = "..-.", G = "--.", H = "....", I = "..", J = ".---", K = "-.-", L = ".-..", M = "--",
	N = "-.", O = "---", P = ".--.", Q = "--.-", R = ".-.", S = "...", T = "-", U = "..-", V = "...-", W = ".--", X = "-..-", Y = "-.--", Z = "--..",
}
-- palavras do dia (só A-Z) e de onde vêm
D.MORSE_WORDS = {
	{ w = "SOS", why = "pedido de socorro internacional, adotado em 1906 por ser fácil de transmitir: três pontos, três traços, três pontos" },
	{ w = "RADAR", why = "o radar britânico avisava da chegada dos bombardeiros na Batalha da Inglaterra, em 1940" },
	{ w = "ENIGMA", why = "a máquina de cifra alemã da Segunda Guerra" },
	{ w = "FEB", why = "a Força Expedicionária Brasileira, que lutou na Itália em 1944 e 1945" },
	{ w = "OVERLORD", why = "o nome da operação do Dia D, em 6 de junho de 1944" },
	{ w = "PAZ", why = "o fim da guerra na Europa, em 8 de maio de 1945" },
	{ w = "TITANIC", why = "o navio pediu socorro pelo telégrafo sem fio em abril de 1912" },
	{ w = "SPUTNIK", why = "o primeiro satélite artificial, lançado pela União Soviética em 1957, transmitia bipes de rádio" },
	{ w = "BERLIM", why = "a cidade dividida da Guerra Fria" },
	{ w = "TANQUE", why = "os primeiros tanques entraram em combate no Somme, em 1916" },
	{ w = "ALIADOS", why = "os países que lutaram juntos contra o Eixo na Segunda Guerra" },
	{ w = "NAVAJO", why = "soldados navajos dos Estados Unidos criaram um código falado que nunca foi quebrado" },
}
D.MORSE_GEMS = 15
D.MORSE_GOLD = 120 -- × nível do QG
D.MORSE_HQ = 2
D.MORSE_TEXT = "O código Morse, criado por Samuel Morse e Alfred Vail na década de 1830, troca cada letra por sinais curtos (pontos) e longos (traços). Nas duas guerras mundiais, telegrafistas transmitiam ordens e notícias por fio e por rádio; um bom operador mandava mais de 20 palavras por minuto. Navios usaram Morse até 1999."

-- recursos que abrem em cada nível do QG (aviso ao subir de nível, com atalho)
D.UNLOCKS = {
	{ hq = 2, ic = "🎯", name = "Campo de Tiro de Artilharia", text = "3 tiros por dia: acerte ângulo e carga contra o vento.", go = "quests", tab = "range" },
	{ hq = 2, ic = "📡", name = "Telégrafo Morse", text = "Transmita a palavra do dia em pontos e traços.", go = "quests", tab = "morse" },
	{ hq = 2, ic = "🔐", name = "Sala de Criptografia", text = "Gire o rotor e decifre a mensagem do dia.", go = "quests", tab = "cipher" },
	{ hq = 2, ic = "📰", name = "Crônica da Guerra", text = "Metas que todo o reino cumpre junto, com prêmio para quem ajudou.", go = "chron" },
	{ hq = 3, ic = "💣", name = "Sapadores", text = "Limpe o campo minado do dia: cada casa vale ouro.", go = "quests", tab = "mines" },
	{ hq = 3, ic = "📦", name = "Ponte Aérea", text = "Um avião solta uma caixa de suprimentos na base a cada 2 horas.", go = "airdrop" },
	{ hq = 3, ic = "🏟️", name = "Arena de Guerra", text = "Duelos contra outros comandantes, com ranking semanal.", go = "arena" },
	{ hq = 3, ic = "🚂", name = "Trem Blindado", text = "O chefão do dia: todo o reino ataca o mesmo trem.", go = "boss" },
	{ hq = 3, ic = "🐕", name = "Mascotes de Guerra", text = "O Sargento Stubby se alista: um cão de verdade da 1ª Guerra que dá bônus.", go = "mascots" },
	{ hq = 4, ic = "🏘️", name = "Vilarejos", text = "Mande o avião de reconhecimento libertar vilarejos do mapa.", go = "villages" },
	{ hq = 4, ic = "🚁", name = "Operações Especiais", text = "Mande comandantes parados em missões históricas de 1 a 8 horas.", go = "ops" },
	{ hq = 4, ic = "🎖️", name = "Desfile Militar", text = "Uma vez por dia, suas melhores tropas desfilam na avenida.", go = "parade" },
	{ hq = 4, ic = "💎", name = "Jazidas de Diamantes", text = "Até 3 jazidas surgem no mapa-múndi: colete e traga Diamantes.", go = "none" },
	{ hq = 5, ic = "⚓", name = "Comboios do Atlântico", text = "Três navios levam carga por rotas com risco de U-boat.", go = "convoy" },
	{ hq = 5, ic = "🏰", name = "Muralha do Atlântico", text = "40 casamatas da Normandia, cada uma mais forte. Prêmio maior a cada 5.", go = "atw" },
	{ hq = 5, ic = "📜", name = "Títulos de Guerra", text = "Aplique Ouro por 1, 3 ou 7 dias e resgate com juros.", go = "bonds" },
	{ hq = 5, ic = "📦", name = "Posto de Intendência", text = "Mande recursos a membros da sua aliança (aba Membros).", go = "alliance" },
	{ hq = 6, ic = "⚔️", name = "PvP", text = "Ataque bases de jogadores reais no mapa-múndi.", go = "none" },
	{ hq = 6, ic = "✈️", name = "Apoio Aéreo", text = "Bombardeie um acampamento inimigo antes do ataque e abata parte das tropas.", go = "air" },
	{ hq = 6, ic = "📡", name = "Radar de Alerta", text = "Veja ataques de outros comandantes a caminho e ative o Cessar-Fogo a tempo.", go = "none" },
	{ hq = 5, ic = "⚒️", name = "Forja de Campanha", text = "Desmonte peças de equipamento repetidas em Sucata e forje a peça que falta no conjunto.", go = "forge" },
	{ hq = 6, ic = "🪖", name = "Reforços da Aliança", text = "Com a Embaixada, aliados mandam tropas para defender sua base (e você a deles).", go = "reinf" },
	{ hq = 3, ic = "🌍", name = "Guerra das Nações", text = "Toda semana as nações disputam pontos de guerra somados em todos os servidores: baús e prêmio pela colocação.", go = "nwar" },
	{ hq = 4, ic = "🗺️", name = "Caça ao Tesouro", text = "Mapas do Esconderijo marcam um X no mapa-múndi: mande os sapadores cavar e abra o baú.", go = "treasure" },
	{ hq = 6, ic = "🚩", name = "Território da Aliança", text = "Oficiais fincam bandeiras no mapa-múndi: bases dentro do território coletam e defendem melhor.", go = "flags" },
	{ hq = 6, ic = "🗽", name = "Monumento da Vitória", text = "Doe recursos para o monumento da Capital: a meta da semana de todos os servidores, com baús a cada etapa.", go = "monu" },
	{ hq = 7, ic = "🛠️", name = "Oficina de Blindados", text = "Monte e melhore blindados históricos com Peças da linha de montagem: cada nível dá bônus a todo o exército.", go = "ws" },
	{ hq = 6, ic = "🌊", name = "Caça aos Submarinos", text = "Duas caçadas por dia: a frota inimiga está escondida no quadriculado do mar. Toque nas casas para atirar com o destróier e afunde todos os navios.", go = "sea" },
	{ hq = 4, ic = "✈️", name = "Defesa Antiaérea", text = "Três ondas de bombardeiros por dia: toque no céu à frente dos aviões para derrubá-los com o canhão antiaéreo.", go = "flak" },
	{ hq = 8, ic = "🚀", name = "Corrida Espacial", text = "Lance o Sputnik e siga até a Apollo–Soyuz.", go = "space" },
}

-- ---------- Mascotes de Guerra: animais reais das guerras (como os mascotes do gênero) ----------
-- um mascote em campanha dá o bônus dele; os outros ficam no canil. Sobe de nível com ração (comida).
-- unlock: hq = libera no nível do QG · gems = compra com Diamantes · space = depois de um lançamento da Corrida Espacial (0 = não pede)
D.MASCOT_HQ = 3
D.MASCOT_MAX = 10
D.MASCOT_PER = 0.005 -- bônus por nível (5% no nível 10)
D.mascotFeedCost = function(lvl: number): number
	return math.floor(1500 * 1.6 ^ (lvl - 1) / 50 + 0.5) * 50 -- comida para ir do nível lvl ao lvl+1
end
D.MASCOT_PLAY_GOLD = 100 -- × nível do QG, uma brincadeira por dia
D.MASCOT_PLAY_GEMS = 5
D.MASCOTS = {
	{ id = "stubby", ic = "🐕", kind = "dog", fur = "#8a6a48", fur2 = "#e8dcc4", name = "Sargento Stubby", y = "1917–1918", key = "hp", unlock = { hq = 3, gems = 0, space = 0 },
		text = "Cão vira-lata que acompanhou a 102ª Infantaria americana nas trincheiras da França. Avisava sobre ataques de gás, achava feridos e ganhou o título honorário de sargento." },
	{ id = "chips", ic = "🐕‍🦺", kind = "dog", fur = "#b08a58", fur2 = "#3a2e22", name = "Chips", y = "1943", key = "def", unlock = { hq = 5, gems = 0, space = 0 },
		text = "Cão do exército americano, mistura de pastor-alemão. Na Sicília, em julho de 1943, avançou contra um ninho de metralhadora e ajudou a capturar os soldados que estavam lá." },
	{ id = "smoky", ic = "🐶", kind = "pup", fur = "#c8a46a", fur2 = "#5a5a62", name = "Smoky", y = "1944", key = "build", unlock = { hq = 0, gems = 500, space = 0 },
		text = "Cadelinha yorkshire de menos de 2 kg achada na Nova Guiné. Puxou um fio de telégrafo por dentro de um cano de 20 metros sob uma pista de pouso e poupou dias de escavação." },
	{ id = "simon", ic = "🐈", kind = "cat", fur = "#2a2a2a", fur2 = "#f2f2f2", name = "Simon", y = "1949", key = "prod", unlock = { hq = 0, gems = 800, space = 0 },
		text = "Gato do navio britânico HMS Amethyst. Ferido por estilhaços no Incidente do Rio Yangtzé, em 1949, continuou caçando os ratos que atacavam a comida da tripulação." },
	{ id = "reckless", ic = "🐴", kind = "horse", fur = "#8a4a2a", fur2 = "#f2ece0", name = "Sargento Reckless", y = "1953", key = "gather", unlock = { hq = 7, gems = 0, space = 0 },
		text = "Égua dos fuzileiros navais americanos na Guerra da Coreia. Na batalha pelos postos Vegas, em março de 1953, fez dezenas de viagens sozinha levando munição até a linha de frente." },
	{ id = "wojtek", ic = "🐻", kind = "bear", fur = "#5a3a22", fur2 = "#3a2616", name = "Wojtek", y = "1942–1945", key = "atk", unlock = { hq = 0, gems = 1500, space = 0 },
		text = "Urso-pardo adotado por soldados poloneses no Irã e alistado como soldado. Na Batalha de Monte Cassino, na Itália, em 1944, ajudou a carregar caixas de munição." },
	{ id = "laika", ic = "🐾", kind = "dog", fur = "#e8e0d0", fur2 = "#7a5a3a", name = "Laika", y = "1957", key = "train", unlock = { hq = 0, gems = 0, space = 1 },
		text = "Cadela soviética levada ao espaço na Sputnik 2, em novembro de 1957: o primeiro animal a dar a volta na Terra em órbita. A nave não tinha como voltar." },
}
D.MASCOT_BY_ID = {}
for _, m in D.MASCOTS do
	D.MASCOT_BY_ID[m.id] = m
end

-- continência na base visitada: até 5 jogadores diferentes por dia; quem visita ganha ouro, o dono recebe o aviso
D.SALUTE_DAY = 5
D.SALUTE_GOLD = 100 -- × nível do QG

-- ---------- Operações Especiais: missões históricas com tempo (como as expedições do gênero) ----------
-- 3 por dia (iguais para o jogador o dia todo). Um comandante parado vai; volta depois do tempo.
-- A chance de sucesso aparece antes de enviar. d = dificuldade (1 a 3)
D.OPS_HQ = 4
D.OPS_PER_DAY = 3
D.OPS_HOURS = { 1, 3, 8 }
D.OPS_BASE = { 0.7, 0.5, 0.3 } -- chance base por dificuldade
D.OPS_RAR = 0.08 -- + por raridade do comandante (0 a 3)
D.OPS_STAR = 0.02 -- + por estrela
D.OPS_LVL = 0.004 -- + por nível
D.OPS_MIN, D.OPS_MAX = 0.3, 0.95
D.OPS_GOLD = 300 -- × d² × nível do QG no sucesso (um quarto se falhar)
D.OPS_GEMS = { 5, 20, 50 }
D.OPS_TEXT = "Grupos pequenos e bem treinados fizeram algumas das ações mais ousadas do século 20: pontes tomadas de surpresa, fábricas sabotadas, portos atacados de caiaque e redes espionadas por túneis e submarinos."
D.OPS = {
	{ id = "dinamo", d = 1, y = "1940", place = "Dunquerque, França", name = "Operação Dínamo", text = "Destróieres, barcos de pesca e iates civis tiraram mais de 330 mil soldados aliados das praias cercadas de Dunquerque em nove dias." },
	{ id = "mincemeat", d = 1, y = "1943", place = "Huelva, Espanha", name = "Operação Mincemeat", text = "Os britânicos deixaram no mar o corpo de um falso oficial com cartas forjadas, para fazer os alemães acreditarem que a invasão seria na Grécia, e não na Sicília." },
	{ id = "patrulha", d = 1, y = "1944–1945", place = "Apeninos, Itália", name = "Patrulhas da FEB", text = "No inverno italiano, soldados da Força Expedicionária Brasileira faziam patrulhas noturnas na neve para descobrir as posições inimigas antes dos ataques." },
	{ id = "suez", d = 1, y = "1957", place = "Faixa de Gaza", name = "Batalhão Suez", text = "Soldados brasileiros das forças de paz da ONU patrulhavam a fronteira entre Egito e Israel para manter o cessar-fogo." },
	{ id = "pegasus", d = 2, y = "1944", place = "Normandia, França", name = "Ponte Pegasus", text = "Na madrugada do Dia D, planadores britânicos pousaram a poucos metros de uma ponte sobre o canal de Caen e a tomaram em cerca de dez minutos." },
	{ id = "jaywick", d = 2, y = "1943", place = "Singapura", name = "Operação Jaywick", text = "Comandos australianos e britânicos atravessaram o porto em canoas, à noite, e colocaram minas magnéticas nos cascos dos navios." },
	{ id = "cabanatuan", d = 2, y = "1945", place = "Luzon, Filipinas", name = "Resgate de Cabanatuan", text = "Rangers americanos e guerrilheiros filipinos atravessaram linhas inimigas e libertaram mais de 500 prisioneiros de guerra de um campo." },
	{ id = "tunel", d = 2, y = "1955", place = "Berlim, Alemanha", name = "Túnel de Berlim", text = "Serviços secretos americanos e britânicos cavaram um túnel de quase 450 metros até as linhas telefônicas do lado soviético para ouvir as conversas." },
	{ id = "ivybells", d = 2, y = "1971", place = "Mar de Okhotsk", name = "Operação Ivy Bells", text = "Um submarino americano instalou um aparelho de escuta num cabo de comunicação soviético no fundo do mar." },
	{ id = "gunnerside", d = 3, y = "1943", place = "Telemark, Noruega", name = "Operação Gunnerside", text = "Comandos noruegueses desceram de esqui pelas montanhas no inverno e sabotaram a fábrica de água pesada de Vemork sem disparar um tiro." },
	{ id = "frankton", d = 3, y = "1942", place = "Bordeaux, França", name = "Operação Frankton", text = "Comandos britânicos subiram mais de 100 km do estuário do Gironda em caiaques, de noite, e colocaram minas em navios ancorados no porto." },
	{ id = "pointe", d = 3, y = "1944", place = "Normandia, França", name = "Pointe du Hoc", text = "No Dia D, Rangers americanos escalaram com cordas e escadas uma falésia de 30 metros sob fogo para chegar às posições de artilharia." },
	{ id = "chariot", d = 3, y = "1942", place = "Saint-Nazaire, França", name = "Operação Chariot", text = "O velho destróier HMS Campbeltown, cheio de explosivos, foi lançado contra a maior doca seca da costa atlântica, que ficou fora de uso até o fim da guerra." },
}
D.OP_BY_ID = {}
for _, o in D.OPS do
	D.OP_BY_ID[o.id] = o
end

-- ---------- Sapadores: campo minado diário (como os minijogos diários do gênero) ----------
-- O campo é sorteado no servidor no primeiro passo (que nunca cai numa mina) e fica escondido.
-- Cada casa limpa vale ouro; limpar o campo todo dá diamantes. Pisou numa mina: leva metade do ouro.
D.MINES_HQ = 3
D.MINES_W, D.MINES_H = 9, 6
D.MINES_N = 9 -- minas por campo
D.MINES_DAY = 2 -- campos por dia
D.MINES_GOLD = 25 -- por casa limpa × nível do QG
D.MINES_WIN_GEMS = 25
D.MINES_TEXT = "Os sapadores (engenheiros de combate) abriam caminho para os tanques e a infantaria. Em El Alamein, em 1942, os campos minados do Eixo tinham centenas de milhares de minas e eram chamados de \"jardins do diabo\". Os detectores de minas portáteis, como o polonês criado por Józef Kosacki em 1941, ajudaram a limpar os corredores à noite, palmo a palmo."

-- ---------- Presentes da Aliança (como os presentes de compra do gênero) ----------
-- Quando alguém da aliança compra qualquer pacote, todos os membros (inclusive quem comprou)
-- ganham uma caixa. Quem comprou não aparece: a caixa diz só "um membro da aliança".
-- O tamanho depende do preço do pacote. A caixa some depois de 24 h se não for aberta.
D.AGIFT_HOURS = 24
D.AGIFT_MAX = 30 -- caixas guardadas
D.AGIFT_TIERS = {
	{ robux = 0, ic = "📦", name = "Caixa de Suprimentos", rew = { gold = 800, items = { sp5 = 1 } } },
	{ robux = 400, ic = "🎁", name = "Caixa de Munição", rew = { gold = 2000, gems = 10, items = { sp15 = 1 } } },
	{ robux = 1500, ic = "🧰", name = "Baú do Estado-Maior", rew = { gold = 5000, gems = 30, items = { sp60 = 1, xp1 = 2 } } },
}

-- ---------- Muralha do Atlântico: torre de desafio (como as torres de provas do gênero) ----------
-- 40 casamatas da costa da Normandia, uma depois da outra, cada uma mais forte. Seu comandante luta
-- com o exército da liderança dele (simulado: ninguém morre). Vitória não gasta tentativa;
-- derrota gasta 1 das 5 do dia. A cada 5 casamatas, um prêmio maior.
D.ATW_HQ = 5
D.ATW_FLOORS = 40
D.ATW_TRIES = 5
D.ATW_TEXT = "A Muralha do Atlântico era uma linha de bunkers, casamatas, canhões e obstáculos que a Alemanha construiu de 1942 a 1944 ao longo de milhares de quilômetros de costa, da Noruega à fronteira com a Espanha. No Dia D, 6 de junho de 1944, os Aliados desembarcaram na Normandia e romperam a muralha em poucas horas em várias praias, mas em Omaha o custo foi alto."
D.ATW_SECTORS = { "Utah", "Omaha", "Gold", "Juno", "Sword", "Pointe du Hoc", "Merville", "Longues-sur-Mer" }
function D.atwEnemy(f: number)
	local n = math.floor(90 * 1.15 ^ (f - 1) + 0.5)
	local tier = f <= 10 and 1 or (f <= 25 and 2 or 3)
	local mixes = { { 0.5, 0.3, 0.2 }, { 0.2, 0.5, 0.3 }, { 0.3, 0.2, 0.5 }, { 0.34, 0.33, 0.33 } }
	local mix = mixes[(f - 1) % 4 + 1]
	return { ["inf" .. tier] = math.max(1, math.floor(n * mix[1])), ["art" .. tier] = math.max(1, math.floor(n * mix[2])), ["tnk" .. tier] = math.max(1, math.floor(n * mix[3])) }
end
function D.atwRew(f: number)
	local rew = { gems = 10 + 2 * f, gold = 300 * f }
	if f % 5 == 0 then
		rew.gems += 15 * f
		rew.items = { sp60 = math.max(1, f // 10), token = f % 10 == 0 and 1 or nil }
	end
	return rew
end

-- ---------- Trégua de Natal (evento de fim de ano: 15/12 a 6/1, horário UTC) ----------
D.XMAS_TEXT = "Na noite de 24 de dezembro de 1914, em vários trechos da frente ocidental, soldados britânicos e alemães pararam de atirar e cantaram canções de Natal. No dia seguinte, muitos saíram das trincheiras, trocaram presentes na terra de ninguém e enterraram seus mortos. Em alguns lugares houve até partidas de futebol. Os comandos dos dois lados proibiram novas tréguas nos anos seguintes."
-- caixa de Natal diária (chances mostradas no painel)
D.XMAS_GIFTS = {
	{ w = 30, label = "20 💎 Diamantes", rew = { gems = 20 } },
	{ w = 25, label = "Aceleração 1 h", rew = { items = { sp60 = 1 } } },
	{ w = 22, label = "2.000 🪙 Ouro", rew = { gold = 2000 } },
	{ w = 15, label = "Ordem de Convocação", rew = { items = { token = 1 } } },
	{ w = 6, label = "150 💎 Diamantes", rew = { gems = 150 } },
	{ w = 2, label = "Transferência de Base", rew = { items = { tp = 1 } } },
}

-- ---------- Desfile Militar (uma vez por dia, na avenida da base) ----------
D.PARADE_HQ = 4
D.PARADE_MIN = 100 -- tropas em casa para desfilar
D.PARADE_HOURS = 2 -- duração do moral alto
D.PARADE_BONUS = { atk = 0.05, train = 0.1 }
D.PARADE_TEXT = "+5% ataque e +10% velocidade de treino"
D.PARADE_GOLD = 120 -- × nível do QG
-- desfiles reais que inspiram o do dia (fatos com data)
D.PARADES = {
	{ y = "1919", place = "Paris", name = "Desfile da Vitória", x = "Em 14 de julho de 1919, tropas dos países aliados marcharam sob o Arco do Triunfo e pela Champs-Élysées para celebrar o fim da Primeira Guerra Mundial." },
	{ y = "1919", place = "Londres", name = "Dia da Paz", x = "Em 19 de julho de 1919, soldados aliados desfilaram por Londres. Para a ocasião foi erguido o Cenotáfio em Whitehall, primeiro de madeira e depois refeito em pedra." },
	{ y = "1944", place = "Paris", name = "Libertação de Paris", x = "Em 26 de agosto de 1944, um dia depois da rendição da guarnição alemã, Charles de Gaulle desceu a pé a Champs-Élysées no meio de uma multidão." },
	{ y = "1945", place = "Rio de Janeiro", name = "Volta da FEB", x = "Em 18 de julho de 1945, o primeiro escalão da Força Expedicionária Brasileira voltou da Itália e desfilou pelo centro do Rio de Janeiro." },
	{ y = "1945", place = "Moscou", name = "Parada da Vitória", x = "Em 24 de junho de 1945, regimentos de todas as frentes soviéticas desfilaram na Praça Vermelha, debaixo de chuva, para marcar a vitória na Europa." },
	{ y = "1945", place = "Berlim", name = "Desfile Aliado", x = "Em 7 de setembro de 1945, tropas da União Soviética, dos Estados Unidos, do Reino Unido e da França desfilaram juntas em Berlim, perto do Portão de Brandemburgo." },
	{ y = "1946", place = "Nova York", name = "Desfile da 82ª Aerotransportada", x = "Em 12 de janeiro de 1946, a 82ª Divisão Aerotransportada marchou pela Quinta Avenida, em Nova York, no grande desfile de volta da guerra." },
	{ y = "1946", place = "Londres", name = "Desfile da Vitória", x = "Em 8 de junho de 1946, tropas da Commonwealth e dos aliados desfilaram por Londres, com aviões passando em formação sobre a cidade." },
	{ y = "1969", place = "Nova York", name = "Chuva de papel para a Apollo 11", x = "Em 13 de agosto de 1969, os astronautas da Apollo 11 foram recebidos com uma chuva de papel picado na Broadway, depois da primeira ida à Lua." },
}
D.HISTORY = {
	{ m = 1, d = 27, y = 1945, era = 2, ic = "🕯️", t = "Libertado o campo de Auschwitz", x = "Tropas soviéticas chegam ao maior campo de concentração e extermínio nazista, na Polônia ocupada. Hoje a data é o Dia Internacional em Memória das Vítimas do Holocausto." },
	{ m = 2, d = 2, y = 1943, era = 2, ic = "❄️", t = "Fim da Batalha de Stalingrado", x = "Os últimos soldados alemães cercados na cidade se rendem ao Exército Vermelho. A derrota marca a virada da guerra na Frente Oriental." },
	{ m = 2, d = 4, y = 1945, era = 2, ic = "🤝", t = "Começa a Conferência de Ialta", x = "Roosevelt, Churchill e Stalin se reúnem na Crimeia para decidir o futuro da Europa e a criação das Nações Unidas." },
	{ m = 2, d = 21, y = 1916, era = 1, ic = "💥", t = "Começa a Batalha de Verdun", x = "A Alemanha ataca a fortaleza francesa de Verdun. A batalha dura cerca de dez meses e se torna símbolo da resistência da França." },
	{ m = 2, d = 21, y = 1945, era = 2, ic = "🇧🇷", t = "A FEB conquista Monte Castelo", x = "Depois de várias tentativas, a Força Expedicionária Brasileira toma o morro de Monte Castelo, no norte da Itália." },
	{ m = 3, d = 3, y = 1918, era = 1, ic = "📜", t = "Assinado o Tratado de Brest-Litovsk", x = "A Rússia revolucionária sai da Primeira Guerra Mundial e cede grandes territórios às Potências Centrais." },
	{ m = 3, d = 5, y = 1946, era = 3, ic = "🎙️", t = "O discurso da \"Cortina de Ferro\"", x = "Em Fulton, nos Estados Unidos, Churchill diz que uma \"cortina de ferro\" desceu sobre a Europa. A frase vira símbolo da divisão entre Leste e Oeste." },
	{ m = 3, d = 12, y = 1947, era = 3, ic = "🏛️", t = "Anunciada a Doutrina Truman", x = "O presidente Truman promete apoio a países ameaçados pelo comunismo, começando pela Grécia e pela Turquia." },
	{ m = 3, d = 15, y = 1917, era = 1, ic = "👑", t = "O czar Nicolau II abdica", x = "Depois de protestos e motins em Petrogrado, o último czar da Rússia deixa o trono. Termina a dinastia Romanov." },
	{ m = 4, d = 4, y = 1949, era = 3, ic = "🛡️", t = "Fundada a OTAN", x = "Doze países da América do Norte e da Europa assinam em Washington o tratado de defesa mútua que cria a Organização do Tratado do Atlântico Norte." },
	{ m = 4, d = 6, y = 1917, era = 1, ic = "🦅", t = "Os Estados Unidos entram na guerra", x = "O Congresso americano declara guerra à Alemanha, depois da campanha alemã de submarinos e do telegrama Zimmermann." },
	{ m = 4, d = 12, y = 1961, era = 3, ic = "🚀", t = "Gagarin, o primeiro homem no espaço", x = "O soviético Iuri Gagarin dá uma volta completa ao redor da Terra a bordo da Vostok 1, em 108 minutos." },
	{ m = 4, d = 17, y = 1961, era = 3, ic = "🌴", t = "Invasão da Baía dos Porcos", x = "Exilados cubanos treinados pela CIA desembarcam em Cuba para derrubar Fidel Castro. A operação fracassa em três dias." },
	{ m = 4, d = 22, y = 1915, era = 1, ic = "☁️", t = "Gás cloro em Ypres", x = "Na Segunda Batalha de Ypres, na Bélgica, o exército alemão usa gás cloro em grande escala pela primeira vez na guerra." },
	{ m = 4, d = 25, y = 1915, era = 1, ic = "⚓", t = "Desembarque em Galípoli", x = "Tropas britânicas, francesas, australianas e neozelandesas desembarcam na península de Galípoli, na Turquia. A campanha termina em retirada." },
	{ m = 4, d = 30, y = 1975, era = 3, ic = "🚁", t = "Queda de Saigon", x = "Tropas do Vietnã do Norte entram em Saigon. O Vietnã do Sul se rende e a Guerra do Vietnã chega ao fim." },
	{ m = 5, d = 7, y = 1915, era = 1, ic = "🚢", t = "Afundado o Lusitânia", x = "Um submarino alemão torpedeia o transatlântico britânico Lusitânia perto da Irlanda. Morrem quase 1.200 pessoas, entre elas 128 americanos." },
	{ m = 5, d = 8, y = 1945, era = 2, ic = "🎉", t = "Dia da Vitória na Europa", x = "A rendição incondicional da Alemanha entra em vigor. Multidões comemoram nas ruas de Londres, Paris, Nova York e Rio de Janeiro." },
	{ m = 5, d = 10, y = 1940, era = 2, ic = "⚡", t = "A Alemanha ataca o Ocidente", x = "Começa a ofensiva alemã contra Holanda, Bélgica, Luxemburgo e França. No mesmo dia, Churchill se torna primeiro-ministro britânico." },
	{ m = 5, d = 14, y = 1955, era = 3, ic = "⭐", t = "Criado o Pacto de Varsóvia", x = "A União Soviética e sete países do Leste Europeu assinam uma aliança militar em resposta à entrada da Alemanha Ocidental na OTAN." },
	{ m = 5, d = 26, y = 1940, era = 2, ic = "⛵", t = "Começa a retirada de Dunquerque", x = "Na Operação Dínamo, navios de guerra e centenas de barcos civis resgatam mais de 330 mil soldados aliados cercados na praia francesa." },
	{ m = 5, d = 26, y = 1972, era = 3, ic = "✍️", t = "Assinado o acordo SALT I", x = "Nixon e Brejnev assinam em Moscou o primeiro acordo para limitar os arsenais de mísseis nucleares das duas superpotências." },
	{ m = 5, d = 31, y = 1916, era = 1, ic = "⚓", t = "Batalha da Jutlândia", x = "As frotas britânica e alemã se enfrentam no Mar do Norte, na maior batalha naval da Primeira Guerra." },
	{ m = 6, d = 4, y = 1942, era = 2, ic = "✈️", t = "Começa a Batalha de Midway", x = "Aviões americanos afundam quatro porta-aviões japoneses no Pacífico. A batalha muda o rumo da guerra contra o Japão." },
	{ m = 6, d = 5, y = 1947, era = 3, ic = "🏗️", t = "Anunciado o Plano Marshall", x = "Em discurso em Harvard, o secretário de Estado George Marshall propõe um grande programa de ajuda para reconstruir a Europa." },
	{ m = 6, d = 6, y = 1944, era = 2, ic = "🏖️", t = "Dia D na Normandia", x = "Mais de 150 mil soldados aliados desembarcam em cinco praias do norte da França, na maior operação anfíbia da história." },
	{ m = 6, d = 22, y = 1941, era = 2, ic = "🪖", t = "Começa a Operação Barbarossa", x = "A Alemanha invade a União Soviética com cerca de 3 milhões de soldados, numa frente que vai do Báltico ao Mar Negro." },
	{ m = 6, d = 24, y = 1948, era = 3, ic = "✈️", t = "Começa o Bloqueio de Berlim", x = "A União Soviética fecha os acessos por terra a Berlim Ocidental. Os aliados respondem com uma ponte aérea que dura quase um ano." },
	{ m = 6, d = 25, y = 1950, era = 3, ic = "⛰️", t = "Começa a Guerra da Coreia", x = "Tropas da Coreia do Norte cruzam o paralelo 38 e invadem a Coreia do Sul." },
	{ m = 6, d = 26, y = 1963, era = 3, ic = "🎙️", t = "\"Ich bin ein Berliner\"", x = "Em visita a Berlim Ocidental, o presidente Kennedy faz um discurso de apoio à cidade dividida pelo Muro." },
	{ m = 6, d = 28, y = 1914, era = 1, ic = "🔫", t = "Atentado em Sarajevo", x = "O arquiduque Francisco Ferdinando, herdeiro do Império Austro-Húngaro, é morto em Sarajevo. A crise leva à Primeira Guerra Mundial." },
	{ m = 6, d = 28, y = 1919, era = 1, ic = "📜", t = "Assinado o Tratado de Versalhes", x = "Cinco anos depois do atentado de Sarajevo, a Alemanha assina o tratado de paz no Palácio de Versalhes, na França." },
	{ m = 7, d = 1, y = 1916, era = 1, ic = "💥", t = "Começa a Batalha do Somme", x = "Tropas britânicas e francesas atacam as linhas alemãs no norte da França. O primeiro dia é o mais sangrento da história do exército britânico." },
	{ m = 7, d = 5, y = 1943, era = 2, ic = "🛡️", t = "Começa a Batalha de Kursk", x = "Alemães e soviéticos se enfrentam no maior combate de tanques da história, na Rússia." },
	{ m = 7, d = 10, y = 1940, era = 2, ic = "✈️", t = "Começa a Batalha da Grã-Bretanha", x = "A força aérea alemã ataca o Reino Unido. Os pilotos da RAF resistem, e a invasão planejada por Hitler é adiada." },
	{ m = 7, d = 17, y = 1945, era = 2, ic = "🤝", t = "Começa a Conferência de Potsdam", x = "Truman, Stalin e Churchill (depois substituído por Attlee) se reúnem perto de Berlim para decidir o destino da Alemanha derrotada." },
	{ m = 7, d = 20, y = 1969, era = 3, ic = "🌕", t = "O homem pisa na Lua", x = "Neil Armstrong e Buzz Aldrin, da missão americana Apollo 11, pousam na Lua. Bilhões de pessoas acompanham pela TV." },
	{ m = 7, d = 27, y = 1953, era = 3, ic = "🕊️", t = "Armistício na Coreia", x = "É assinado o cessar-fogo que encerra os combates na Coreia. A península continua dividida perto do paralelo 38." },
	{ m = 7, d = 28, y = 1914, era = 1, ic = "⚔️", t = "Áustria-Hungria declara guerra à Sérvia", x = "Um mês depois do atentado de Sarajevo, começa a Primeira Guerra Mundial. Em poucos dias, as alianças arrastam a Europa ao conflito." },
	{ m = 8, d = 3, y = 1914, era = 1, ic = "⚔️", t = "Alemanha declara guerra à França", x = "No dia seguinte, tropas alemãs entram na Bélgica neutra, e o Reino Unido entra na guerra." },
	{ m = 8, d = 5, y = 1963, era = 3, ic = "☢️", t = "Tratado contra testes nucleares", x = "EUA, URSS e Reino Unido proíbem testes de bombas atômicas na atmosfera, no espaço e debaixo d'água." },
	{ m = 8, d = 6, y = 1945, era = 2, ic = "☢️", t = "Bomba atômica sobre Hiroshima", x = "Os Estados Unidos lançam a primeira bomba atômica usada numa guerra, sobre a cidade japonesa de Hiroshima. Três dias depois, Nagasaki é atingida." },
	{ m = 8, d = 8, y = 1918, era = 1, ic = "🛡️", t = "Começa a Batalha de Amiens", x = "Os aliados lançam uma ofensiva com centenas de tanques. O general alemão Ludendorff chama a data de \"dia negro do exército alemão\"." },
	{ m = 8, d = 13, y = 1961, era = 3, ic = "🧱", t = "Começa o Muro de Berlim", x = "Durante a madrugada, a Alemanha Oriental fecha a fronteira com Berlim Ocidental com arame farpado. Logo o arame vira um muro de concreto." },
	{ m = 8, d = 15, y = 1945, era = 2, ic = "📻", t = "O Japão anuncia a rendição", x = "Pelo rádio, o imperador Hirohito anuncia ao povo japonês que o país aceita os termos de rendição dos aliados." },
	{ m = 8, d = 22, y = 1942, era = 2, ic = "🇧🇷", t = "O Brasil declara guerra ao Eixo", x = "Depois do afundamento de navios brasileiros por submarinos, o governo Vargas declara guerra à Alemanha e à Itália." },
	{ m = 9, d = 1, y = 1939, era = 2, ic = "⚡", t = "A Alemanha invade a Polônia", x = "Tropas alemãs cruzam a fronteira polonesa. Dois dias depois, Reino Unido e França declaram guerra: começa a Segunda Guerra Mundial." },
	{ m = 9, d = 2, y = 1945, era = 2, ic = "⚓", t = "Fim da Segunda Guerra Mundial", x = "O Japão assina a rendição a bordo do encouraçado USS Missouri, na baía de Tóquio." },
	{ m = 10, d = 1, y = 1949, era = 3, ic = "🏮", t = "Proclamada a República Popular da China", x = "Em Pequim, Mao Tsé-tung anuncia a vitória comunista na guerra civil chinesa." },
	{ m = 10, d = 3, y = 1990, era = 3, ic = "🇩🇪", t = "A Alemanha se reunifica", x = "Menos de um ano depois da queda do Muro, Alemanha Oriental e Ocidental voltam a ser um só país." },
	{ m = 10, d = 4, y = 1957, era = 3, ic = "🛰️", t = "Lançado o Sputnik 1", x = "A União Soviética coloca em órbita o primeiro satélite artificial. Começa a corrida espacial." },
	{ m = 10, d = 16, y = 1962, era = 3, ic = "🚀", t = "Começa a Crise dos Mísseis", x = "Kennedy vê fotos de mísseis soviéticos em Cuba. Por 13 dias o mundo fica à beira de uma guerra nuclear, até um acordo em 28 de outubro." },
	{ m = 10, d = 23, y = 1942, era = 2, ic = "🏜️", t = "Segunda Batalha de El Alamein", x = "O Oitavo Exército britânico de Montgomery ataca as forças de Rommel no Egito. A vitória aliada afasta o Eixo do Canal de Suez." },
	{ m = 10, d = 24, y = 1945, era = 2, ic = "🌐", t = "Nascem as Nações Unidas", x = "Entra em vigor a Carta da ONU, assinada por 51 países, entre eles o Brasil, para manter a paz depois da guerra." },
	{ m = 10, d = 26, y = 1917, era = 1, ic = "🇧🇷", t = "O Brasil entra na Primeira Guerra", x = "Depois de navios brasileiros serem afundados por submarinos alemães, o Brasil declara guerra à Alemanha." },
	{ m = 11, d = 7, y = 1917, era = 1, ic = "🚩", t = "Revolução de Outubro na Rússia", x = "Os bolcheviques de Lênin tomam o poder em Petrogrado. Pelo calendário russo da época, a data era 25 de outubro." },
	{ m = 11, d = 9, y = 1989, era = 3, ic = "🔨", t = "Cai o Muro de Berlim", x = "A Alemanha Oriental abre as passagens da fronteira. Multidões atravessam e começam a derrubar o Muro a marteladas." },
	{ m = 11, d = 11, y = 1918, era = 1, ic = "🕊️", t = "O Armistício encerra a Grande Guerra", x = "Às 11 horas do dia 11 do mês 11, param os combates da Primeira Guerra Mundial, depois do acordo assinado num vagão de trem em Compiègne." },
	{ m = 12, d = 7, y = 1941, era = 2, ic = "🔥", t = "Ataque a Pearl Harbor", x = "Aviões japoneses atacam a base naval americana no Havaí. No dia seguinte, os Estados Unidos entram na Segunda Guerra Mundial." },
	{ m = 12, d = 8, y = 1987, era = 3, ic = "✍️", t = "Assinado o Tratado INF", x = "Reagan e Gorbachev concordam em eliminar todos os mísseis nucleares de alcance intermediário dos dois países." },
	{ m = 12, d = 16, y = 1944, era = 2, ic = "🌲", t = "Começa a Batalha das Ardenas", x = "A Alemanha lança sua última grande ofensiva no Ocidente, nas florestas geladas da Bélgica." },
	{ m = 12, d = 25, y = 1991, era = 3, ic = "🏁", t = "Gorbachev renuncia", x = "O último líder soviético deixa o cargo. No dia seguinte, a União Soviética deixa de existir oficialmente, e a Guerra Fria chega ao fim." },
}
D.NEWS_ERA = { "1ª Guerra Mundial", "2ª Guerra Mundial", "Guerra Fria" }

-- ---------- Academia Militar: quiz histórico diário (5 perguntas por dia, as mesmas para todos) ----------
-- ok = índice da resposta certa; note = explicação curta mostrada depois
D.QUIZ_PER_DAY = 5
D.QUIZ_GOLD = 40 -- ouro por acerto, vezes o nível do QG
D.QUIZ_BONUS = { gems = 20, items = { xp1 = 1 } } -- acertar todas
D.QUIZ = {
	{ q = "Em que ano começou a Primeira Guerra Mundial?", a = { "1912", "1914", "1917", "1918" }, ok = 2, note = "A guerra começou em julho de 1914, um mês depois do atentado de Sarajevo." },
	{ q = "O assassinato de quem desencadeou a Primeira Guerra Mundial?", a = { "Czar Nicolau II", "Kaiser Guilherme II", "Arquiduque Francisco Ferdinando", "Rei Jorge V" }, ok = 3, note = "O herdeiro do trono austro-húngaro foi morto em Sarajevo em 28 de junho de 1914." },
	{ q = "Em que cidade o arquiduque Francisco Ferdinando foi assassinado?", a = { "Viena", "Belgrado", "Budapeste", "Sarajevo" }, ok = 4, note = "Sarajevo, na Bósnia, então parte do Império Austro-Húngaro." },
	{ q = "Qual tratado de 1919 encerrou formalmente a guerra entre os Aliados e a Alemanha?", a = { "Tratado de Versalhes", "Tratado de Tordesilhas", "Tratado de Paris de 1856", "Tratado de Utrecht" }, ok = 1, note = "Assinado em 28 de junho de 1919, no Palácio de Versalhes." },
	{ q = "A Batalha de Verdun (1916) foi travada principalmente entre quais países?", a = { "Rússia e Áustria-Hungria", "França e Alemanha", "Reino Unido e Império Otomano", "Itália e Áustria-Hungria" }, ok = 2, note = "Durou cerca de dez meses e se tornou símbolo da resistência francesa." },
	{ q = "Que arma estreou em combate durante a Batalha do Somme, em 1916?", a = { "O submarino", "A metralhadora", "O tanque", "O paraquedas" }, ok = 3, note = "Os tanques britânicos Mark I entraram em ação em setembro de 1916." },
	{ q = "Em que ano os Estados Unidos entraram na Primeira Guerra Mundial?", a = { "1914", "1915", "1917", "1918" }, ok = 3, note = "Os EUA declararam guerra à Alemanha em abril de 1917." },
	{ q = "O armistício que parou os combates da Primeira Guerra foi assinado em:", a = { "11 de novembro de 1918", "1º de janeiro de 1919", "8 de maio de 1918", "28 de junho de 1919" }, ok = 1, note = "Assinado num vagão de trem em Compiègne, na França." },
	{ q = "Em que ano o Brasil declarou guerra à Alemanha na Primeira Guerra?", a = { "1914", "1916", "1917", "1919" }, ok = 3, note = "Em outubro de 1917, depois de ataques a navios brasileiros." },
	{ q = "O Telegrama Zimmermann (1917) propunha uma aliança entre a Alemanha e qual país?", a = { "México", "Japão", "Argentina", "Espanha" }, ok = 1, note = "Interceptado pelos britânicos, ajudou a levar os EUA à guerra." },
	{ q = "Pelo Tratado de Brest-Litovsk (1918), qual país saiu da Primeira Guerra?", a = { "Itália", "Romênia", "Rússia", "Bulgária" }, ok = 3, note = "O novo governo bolchevique assinou a paz com as Potências Centrais em março de 1918." },
	{ q = "A Batalha da Jutlândia (1916), a maior batalha naval da guerra, foi entre:", a = { "França e Itália", "Reino Unido e Alemanha", "EUA e Japão", "Rússia e Império Otomano" }, ok = 2, note = "As frotas britânica e alemã se enfrentaram no Mar do Norte." },
	{ q = "A Campanha de Galípoli (1915–1916) foi uma tentativa aliada de atacar qual império?", a = { "Império Austro-Húngaro", "Império Alemão", "Império Russo", "Império Otomano" }, ok = 4, note = "Tropas britânicas, francesas, australianas e neozelandesas desembarcaram na península." },
	{ q = "T. E. Lawrence, o \"Lawrence da Arábia\", apoiou a revolta árabe contra:", a = { "O Império Otomano", "O Império Britânico", "A França", "A Pérsia" }, ok = 1, note = "A revolta árabe começou em 1916." },
	{ q = "A Segunda Guerra Mundial começou com a invasão alemã de qual país, em 1939?", a = { "França", "Polônia", "Bélgica", "Tchecoslováquia" }, ok = 2, note = "Em 1º de setembro de 1939; Reino Unido e França declararam guerra dois dias depois." },
	{ q = "Em que ano terminou a Segunda Guerra Mundial?", a = { "1943", "1944", "1945", "1946" }, ok = 3, note = "A Alemanha se rendeu em maio e o Japão em setembro de 1945." },
	{ q = "Como se chamou o desembarque aliado na Normandia, em 6 de junho de 1944?", a = { "Operação Barbarossa", "Operação Overlord", "Operação Market Garden", "Operação Tocha" }, ok = 2, note = "O \"Dia D\" abriu uma nova frente na Europa Ocidental." },
	{ q = "A Operação Barbarossa, em 1941, foi a invasão alemã de:", a = { "Reino Unido", "Grécia", "União Soviética", "Noruega" }, ok = 3, note = "Começou em 22 de junho de 1941." },
	{ q = "Em que data o Japão atacou a base de Pearl Harbor?", a = { "7 de dezembro de 1941", "1º de setembro de 1939", "6 de junho de 1944", "8 de maio de 1945" }, ok = 1, note = "No dia seguinte, os EUA declararam guerra ao Japão." },
	{ q = "Qual batalha (1942–1943) marcou a virada da guerra no front oriental?", a = { "Batalha de Kursk", "Batalha de Stalingrado", "Batalha de Moscou", "Cerco de Leningrado" }, ok = 2, note = "O 6º Exército alemão se rendeu em fevereiro de 1943." },
	{ q = "A Força Expedicionária Brasileira (FEB) lutou na Segunda Guerra em qual país?", a = { "França", "Alemanha", "Itália", "Norte da África" }, ok = 3, note = "Cerca de 25 mil brasileiros lutaram na Itália em 1944 e 1945." },
	{ q = "Qual era o lema e símbolo da Força Expedicionária Brasileira?", a = { "\"Ordem e Progresso\"", "\"A Cobra Vai Fumar\"", "\"Brasil Acima de Tudo\"", "\"Avante, Brasil\"" }, ok = 2, note = "Diziam que era mais fácil uma cobra fumar do que o Brasil ir à guerra." },
	{ q = "Em que ano a FEB conquistou Monte Castello, na Itália?", a = { "1943", "1944", "1945", "1946" }, ok = 3, note = "Em 21 de fevereiro de 1945, depois de várias tentativas." },
	{ q = "A Batalha de Midway (1942) foi travada principalmente entre:", a = { "EUA e Japão", "Reino Unido e Alemanha", "URSS e Japão", "Austrália e Japão" }, ok = 1, note = "Quatro porta-aviões japoneses foram afundados." },
	{ q = "Quem foi o primeiro-ministro britânico durante a maior parte da Segunda Guerra?", a = { "Neville Chamberlain", "Clement Attlee", "Winston Churchill", "David Lloyd George" }, ok = 3, note = "Churchill assumiu em maio de 1940." },
	{ q = "Que máquina de códigos alemã teve as mensagens decifradas em Bletchley Park?", a = { "Enigma", "Colossus", "Purple", "Lorenz Alfa" }, ok = 1, note = "O trabalho de Alan Turing e equipe foi decisivo para decifrar a Enigma." },
	{ q = "Em que cidade foi lançada a primeira bomba atômica usada em guerra?", a = { "Nagasaki", "Tóquio", "Hiroshima", "Osaka" }, ok = 3, note = "Em 6 de agosto de 1945; Nagasaki foi atingida em 9 de agosto." },
	{ q = "A Segunda Batalha de El Alamein (1942) aconteceu em qual país?", a = { "Líbia", "Egito", "Tunísia", "Argélia" }, ok = 2, note = "Vitória britânica sobre as forças de Rommel no Norte da África." },
	{ q = "Onde Churchill, Roosevelt e Stalin se reuniram em fevereiro de 1945?", a = { "Potsdam", "Teerã", "Yalta", "Casablanca" }, ok = 3, note = "Na Crimeia, para discutir a Europa do pós-guerra." },
	{ q = "Qual foi a última grande ofensiva alemã no front ocidental, em dezembro de 1944?", a = { "Ofensiva das Ardenas", "Batalha de Kursk", "Operação Leão-Marinho", "Batalha da Grã-Bretanha" }, ok = 1, note = "Também chamada de Batalha do Bulge." },
	{ q = "Em que data a Alemanha se rendeu na Europa (Dia da Vitória)?", a = { "8 de maio de 1945", "6 de junho de 1944", "2 de setembro de 1945", "11 de novembro de 1945" }, ok = 1, note = "A rendição incondicional entrou em vigor em 8 de maio de 1945." },
	{ q = "Em que ano foi construído o Muro de Berlim?", a = { "1949", "1953", "1961", "1968" }, ok = 3, note = "Erguido pela Alemanha Oriental em agosto de 1961." },
	{ q = "Em que ano caiu o Muro de Berlim?", a = { "1985", "1989", "1991", "1993" }, ok = 2, note = "Em 9 de novembro de 1989; a Alemanha se reunificou em 1990." },
	{ q = "Em que ano aconteceu a Crise dos Mísseis de Cuba?", a = { "1959", "1962", "1968", "1973" }, ok = 2, note = "Em outubro de 1962, EUA e URSS chegaram perto de uma guerra nuclear." },
	{ q = "Quem era o líder soviético durante a Crise dos Mísseis de Cuba?", a = { "Joseph Stalin", "Leonid Brejnev", "Nikita Khrushchev", "Mikhail Gorbachev" }, ok = 3, note = "Khrushchev aceitou retirar os mísseis em troca de garantias dos EUA." },
	{ q = "Quem era o presidente dos EUA durante a Crise dos Mísseis de Cuba?", a = { "Dwight Eisenhower", "John F. Kennedy", "Lyndon Johnson", "Richard Nixon" }, ok = 2, note = "Kennedy ordenou um bloqueio naval a Cuba." },
	{ q = "Qual foi o primeiro satélite artificial, lançado pela URSS em 1957?", a = { "Vostok 1", "Explorer 1", "Sputnik 1", "Luna 2" }, ok = 3, note = "O lançamento deu início à corrida espacial." },
	{ q = "Quem foi o primeiro ser humano a ir ao espaço, em 1961?", a = { "Neil Armstrong", "Yuri Gagarin", "Alan Shepard", "Valentina Tereshkova" }, ok = 2, note = "Gagarin deu uma volta na Terra a bordo da Vostok 1." },
	{ q = "Em que ano a missão Apollo 11 pousou na Lua?", a = { "1965", "1967", "1969", "1972" }, ok = 3, note = "Em 20 de julho de 1969." },
	{ q = "Em que ano a União Soviética foi dissolvida?", a = { "1985", "1989", "1991", "1995" }, ok = 3, note = "Em dezembro de 1991, encerrando a Guerra Fria." },
	{ q = "Em que ano foi fundada a OTAN?", a = { "1945", "1949", "1955", "1961" }, ok = 2, note = "Aliança militar criada em abril de 1949." },
	{ q = "Em que ano foi criado o Pacto de Varsóvia?", a = { "1947", "1949", "1955", "1968" }, ok = 3, note = "A aliança militar do bloco soviético foi criada em 1955." },
	{ q = "Em que ano começou a Guerra da Coreia?", a = { "1945", "1950", "1953", "1956" }, ok = 2, note = "Durou de 1950 a 1953 e terminou com um armistício." },
	{ q = "O que foi o Plano Marshall?", a = { "Um tratado de desarmamento nuclear", "Ajuda dos EUA para reconstruir a Europa Ocidental", "A divisão da Alemanha em zonas", "Um plano de invasão da Normandia" }, ok = 2, note = "Lançado em 1948, enviou bilhões de dólares em ajuda econômica." },
	{ q = "A Ponte Aérea de Berlim (1948–1949) foi a resposta dos Aliados a quê?", a = { "À construção do Muro", "Ao bloqueio soviético de Berlim Ocidental", "À Revolução Húngara", "À Crise de Suez" }, ok = 2, note = "Aviões levaram alimentos e carvão à cidade por quase um ano." },
	{ q = "Quem popularizou a expressão \"Cortina de Ferro\" num discurso de 1946?", a = { "Harry Truman", "Charles de Gaulle", "Winston Churchill", "Joseph Stalin" }, ok = 3, note = "No discurso de Fulton, nos Estados Unidos." },
	{ q = "Em que ano a queda de Saigon marcou o fim da Guerra do Vietnã?", a = { "1968", "1973", "1975", "1979" }, ok = 3, note = "Em 30 de abril de 1975." },
	{ q = "Em que ano a União Soviética testou sua primeira bomba atômica?", a = { "1945", "1949", "1953", "1957" }, ok = 2, note = "O teste, em agosto de 1949, acabou com o monopólio nuclear dos EUA." },
}
D.ALLY_CREATE_GEMS = 300
D.ALLY_MAX = 50
D.RALLY_WAIT = 60 -- segundos para os membros entrarem antes da partida
D.RALLY_GARRISON = 1.35 -- Forte tomado por uma aliança fica mais forte
-- ---------- Comandante da Guarnição: quem defende a base (escolhido pelo jogador) ----------
D.GUARD_XP = 60 -- XP por nível do QG a cada ataque repelido

-- ---------- Títulos de Guerra (no Banco Nacional): aplica Ouro e resgata com juros ----------
D.BOND_HQ = 5
D.BOND_MIN = 500
D.BOND_SLOTS = 3
D.BOND_VIP = 0.03 -- +3% nos juros por nível VIP
D.BONDS = {
	{ id = "b1", name = "Título de 1 dia", days = 1, rate = 0.05, color = "#5a7a4a" },
	{ id = "b3", name = "Título de 3 dias", days = 3, rate = 0.18, color = "#3d5a80" },
	{ id = "b7", name = "Título da Vitória (7 dias)", days = 7, rate = 0.5, color = "#8a6d1b" },
}
D.BOND_BY_ID = {}
for _, b in D.BONDS do
	D.BOND_BY_ID[b.id] = b
end
function D.bondCap(hq: number): number -- total aplicado de uma vez
	return 2000 * hq
end
D.BOND_FACTS = {
	"Nos Estados Unidos, cerca de 85 milhões de pessoas compraram Bônus de Guerra (War Bonds) entre 1941 e 1946.",
	"No Brasil, as Obrigações de Guerra foram criadas em 1942 para ajudar a pagar o esforço de guerra.",
	"No Reino Unido, cidades inteiras juntavam poupança nas \"Semanas do Navio de Guerra\" (1941–1942) para \"adotar\" um navio da Marinha.",
	"No Canadá, os Empréstimos da Vitória (Victory Loans) de 1941 a 1945 reuniram bilhões de dólares em títulos.",
	"Cartazes, artistas de cinema e turnês pelo país eram usados para convencer as pessoas a comprar títulos.",
}

-- ---------- Crônica da Guerra: metas de todos os servidores juntos, em etapas de 3 dias ----------
-- metric = contador de s.stats somado de todos os jogadores durante a etapa
D.CHRON_HQ = 2
D.CHRON_DAYS = 3
D.CHRON = {
	{ id = "mob", name = "Mobilização Geral", icon = "🪖", metric = "trained", target = 100000, verb = "tropas treinadas",
		text = "Todos os exércitos chamam reservistas: treinem tropas!", rew = { gems = 100, food = 20000, steel = 20000, items = { sp60 = 2 } } },
	{ id = "fab", name = "Esforço de Guerra", icon = "🏭", metric = "built", target = 300, verb = "melhorias de edifícios",
		text = "Fábricas trabalham dia e noite: melhorem os edifícios das bases.", rew = { gems = 120, oil = 15000, items = { sp60 = 3 } } },
	{ id = "front", name = "Limpeza do Front", icon = "🎯", metric = "kills", target = 500, verb = "inimigos derrotados no mapa",
		text = "Bandos armados ameaçam as estradas: derrotem inimigos no mapa-múndi.", rew = { gems = 150, gold = 3000, items = { xp5 = 2 } } },
	{ id = "camp", name = "Ofensiva de Verão", icon = "🗺️", metric = "camp", target = 250, verb = "fases da Campanha vencidas",
		text = "O Estado-Maior lança a ofensiva: vençam fases da Campanha.", rew = { gems = 150, items = { sp60 = 3, xp5 = 2 } } },
	{ id = "arena", name = "Torneio das Nações", icon = "🏟️", metric = "arenaWins", target = 300, verb = "vitórias na Arena",
		text = "Os melhores comandantes se enfrentam: vençam lutas na Arena.", rew = { gems = 200, gold = 5000 } },
	{ id = "forts", name = "Assalto aos Fortes", icon = "🏰", metric = "forts", target = 15, verb = "Fortes capturados",
		text = "As alianças avançam sobre as fortificações: capturem Fortes.", rew = { gems = 250, items = { sp60 = 5 } } },
	{ id = "prod", name = "Produção Total", icon = "⚙️", metric = "trained", target = 250000, verb = "tropas treinadas",
		text = "A economia inteira vira economia de guerra: treinem ainda mais tropas.", rew = { gems = 250, food = 50000, steel = 50000, oil = 20000 } },
	{ id = "vit", name = "Rumo à Vitória", icon = "🎖️", metric = "kills", target = 1000, verb = "inimigos derrotados no mapa",
		text = "A última grande ofensiva da temporada: limpem o mapa!", rew = { gems = 400, gold = 8000, items = { sp60 = 5, xp5 = 3 } } },
}
D.CHRON_METRICS = { "trained", "built", "kills", "camp", "arenaWins", "forts" }
D.CHRON_BY_ID = {}
for i, c in D.CHRON do
	c.n = i
	D.CHRON_BY_ID[c.id] = c
end
function D.chronTarget(i: number, season: number): number
	return math.floor(D.CHRON[i].target * (1 + 0.5 * (season - 1)))
end

-- ---------- Convocação Especial: um lendário em destaque por semana, com chance maior e garantia ----------
D.FEAT_GEMS = 150 -- 1 recrutamento
D.FEAT_GEMS10 = 1350 -- 10 recrutamentos (1 grátis)
D.FEAT_ODDS = { { rarity = 3, p = 0.03 }, { rarity = 2, p = 0.12 }, { rarity = 1, p = 0.30 }, { rarity = 0, p = 0.55 } }
D.FEAT_SHARE = 0.5 -- quando sai um lendário, metade das vezes é o comandante em destaque
D.FEAT_PITY = 30 -- o destaque sai garantido no 30º recrutamento sem ele

-- ---------- Códigos de Resgate ----------
-- Digitados no Perfil. Cada código vale uma vez por conta. Os com "md" só valem entre
-- {mês, dia} e {mês, dia} (UTC) de cada ano, perto da data histórica que lembram.
D.CODES = {
	{ code = "BEMVINDO7X", note = "Boas-vindas ao 7x Kingdom", rew = { gems = 200, items = { sp15 = 2, token = 1 } } },
	{ code = "TRINCHEIRA", note = "As trincheiras da Primeira Guerra Mundial (1914–1918)", rew = { food = 20000, steel = 20000, items = { sp5 = 3 } } },
	{ code = "ENIGMA", note = "Em Bletchley Park, a equipe de Alan Turing decifrou a máquina Enigma", hq = 3, rew = { gems = 100, items = { xp1 = 3 } } },
	{ code = "SPUTNIK", note = "O Sputnik 1 entrou em órbita em 4 de outubro de 1957", hq = 5, rew = { gems = 150, oil = 10000 } },
	{ code = "PONTEAEREA", note = "A Ponte Aérea de Berlim levou suprimentos à cidade em 1948 e 1949", hq = 4, rew = { food = 40000, items = { sp15 = 2 } } },
	{ code = "VITORIA1945", note = "Fim da guerra na Europa, 8 de maio de 1945", md = { 5, 1, 5, 31 }, rew = { gems = 300, items = { sp60 = 2 } } },
	{ code = "DIAD1944", note = "Desembarque na Normandia, 6 de junho de 1944", md = { 6, 1, 6, 30 }, rew = { gems = 300, steel = 30000, items = { token = 1 } } },
	{ code = "LUA1969", note = "A Apollo 11 pousou na Lua em 20 de julho de 1969", md = { 7, 1, 7, 31 }, rew = { gems = 300, oil = 20000 } },
	{ code = "ARMISTICIO", note = "O Armistício de 11 de novembro de 1918 encerrou os combates da Primeira Guerra", md = { 11, 1, 11, 30 }, rew = { gems = 300, items = { shield = 1, sp60 = 1 } } },
	{ code = "MURO1989", note = "Queda do Muro de Berlim, 9 de novembro de 1989", md = { 11, 1, 11, 30 }, rew = { gems = 300, gold = 3000 } },
	{ code = "TREGUA1914", note = "A Trégua de Natal de 1914 nas trincheiras", md = { 12, 15, 12, 31 }, rew = { gems = 250, food = 30000, items = { sp15 = 3 } } },
}
D.CODE_BY = {}
for _, c in D.CODES do
	D.CODE_BY[c.code] = c
end
D.CODE_TRIES = 5 -- erros seguidos antes de esperar
D.CODE_WAIT = 60 -- segundos de espera depois de errar demais

-- ---------- Posto de Intendência (recursos para membros da aliança) ----------
D.ASSIST_HQ = 5 -- QG mínimo de quem envia
D.ASSIST_TAX = 0.15 -- parte que fica no caminho (transporte)
D.ASSIST_MIN = 1000 -- menor remessa
D.ASSIST_RES = { "food", "steel", "oil", "gold" }
D.ASSIST_W = { food = 1, steel = 1, oil = 2.5, gold = 8 } -- quanto cada unidade pesa no limite diário
D.ASSIST_LOG = 12 -- remessas guardadas no histórico
function D.assistCap(hq: number): number
	return 40000 * hq -- limite diário (em peso) do que se pode enviar
end

-- ---------- Emblemas do Roblox (Badges) ----------
D.BADGES = {
	{ key = "start", ic = "🎖️", name = "Primeiro Comando", desc = "Suba o QG ao nível 2" },
	{ key = "hq5", ic = "🏛️", name = "Base Fortificada", desc = "QG nível 5" },
	{ key = "hq10", ic = "🏰", name = "Quartel-General", desc = "QG nível 10" },
	{ key = "hq15", ic = "⭐", name = "Estado-Maior", desc = "QG nível 15" },
	{ key = "hq20", ic = "🌟", name = "Alto Comando", desc = "QG nível 20" },
	{ key = "hq25", ic = "👑", name = "Marechal", desc = "QG nível 25" },
	{ key = "legend", ic = "🃏", name = "Lenda da Guerra", desc = "Tenha um lendário" },
	{ key = "ally", ic = "🤝", name = "Irmãos de Armas", desc = "Entre numa aliança" },
	{ key = "fort", ic = "🚩", name = "Conquistador", desc = "Tome um Forte" },
	{ key = "boss", ic = "🦾", name = "Caça-Colossos", desc = "Derrote um chefão" },
	{ key = "arena", ic = "🏟️", name = "Gladiador", desc = "10 vitórias na Arena" },
	{ key = "camp", ic = "🗺️", name = "Veterano", desc = "16 fases da Campanha" },
}

-- ---------- Apoio Aéreo (bombardeio antes do ataque) ----------
D.AIR_HQ = 6 -- QG mínimo
D.AIR_CD = 1800 -- 30 min entre bombardeios
D.AIR_LAST = 900 -- o efeito dura 15 min (ou até a próxima batalha no alvo)
function D.airPct(hq: number): number
	return math.min(0.25, 0.10 + 0.006 * hq) -- parte das tropas inimigas abatidas
end
D.AIR_PLANES = { "Hawker Hurricane", "Il-2 Sturmovik", "P-47 Thunderbolt", "Junkers Ju 87", "B-25 Mitchell" }

-- ---------- Formações de combate (escolhidas na marcha de ataque) ----------
D.FORMS = {
	{ id = "linha", ic = "➖", name = "Linha", hq = 1, atk = 0, def = 0, hp = 0, text = "Equilibrada: sem bônus nem penalidade",
		fact = "Tropas lado a lado numa frente larga, como nas ofensivas de infantaria da Primeira Guerra." },
	{ id = "cunha", ic = "🔺", name = "Cunha", hq = 4, atk = 0.08, def = -0.05, hp = 0, text = "+8% ataque · −5% defesa",
		fact = "Blindados em ponta de lança para romper a linha inimiga, tática usada pelos alemães em 1940." },
	{ id = "ourico", ic = "🦔", name = "Ouriço", hq = 4, atk = -0.05, def = 0.08, hp = 0, text = "+8% defesa · −5% ataque",
		fact = "Pontos fortes fechados que resistem mesmo cercados, defesa usada no inverno de 1941–1942 na frente oriental." },
	{ id = "pinca", ic = "🦀", name = "Pinça", hq = 8, atk = 0.05, def = 0, hp = 0.05, need = 0.15, text = "+5% ataque e +5% vida com os 3 tipos de tropa (15% de cada)",
		fact = "Ataque pelos dois lados para cercar o inimigo, como na Operação Urano, que cercou Stalingrado em novembro de 1942." },
}
D.FORM_BY_ID = {}
for _, f in D.FORMS do
	D.FORM_BY_ID[f.id] = f
end

-- ---------- Títulos do Reino: o líder da aliança que domina a Capital nomeia ministros ----------
D.TITLES = {
	{ id = "guerra", ic = "⚔️", name = "Ministério da Guerra", buff = { atk = 0.05 }, text = "+5% ataque" },
	{ id = "defesa", ic = "🛡️", name = "Ministério da Defesa", buff = { def = 0.05 }, text = "+5% defesa" },
	{ id = "industria", ic = "🏭", name = "Ministério da Indústria", buff = { prod = 0.10 }, text = "+10% produção" },
	{ id = "transportes", ic = "🚚", name = "Ministério dos Transportes", buff = { gather = 0.10, march = 0.05 }, text = "+10% coleta · +5% marcha" },
}
D.TITLE_BY_ID = {}
for _, t in D.TITLES do
	D.TITLE_BY_ID[t.id] = t
end
-- Território da Aliança: bandeiras no mapa-múndi
D.FLAG_HQ = 6 -- QG de quem finca (oficial da aliança)
D.FLAG_R = 6 -- raio do território de cada bandeira (quadrados)
D.FLAG_DAYS = 7 -- quanto dura uma bandeira (fincar de novo renova)
D.FLAG_COST = { steel = 30000, oil = 15000 }
D.FLAG_BUFF = { gather = 0.10, def = 0.03 } -- para quem tem a base dentro do território da própria aliança
function D.flagMax(members: number): number
	return math.clamp(1 + math.floor(members / 5), 1, 6)
end
-- Reforços da Aliança: vagas na sua base pela Embaixada e quantas bases você reforça ao mesmo tempo
D.REINF_HQ = 6
D.REINF_MAX_OUT = 3
function D.reinfCap(embassyLvl: number): number
	return embassyLvl > 0 and (3000 + 1500 * embassyLvl) or 0
end
D.RADAR_MAX = 8 -- alertas de ataques de jogadores ao mesmo tempo
D.RADAR_GRACE = 20 -- segundos que o alerta fica depois da chegada (até o relatório chegar)
D.TITLE_HOURS = 24 -- quanto dura uma nomeação
D.TITLE_CD = 3600 -- espera para trocar o mesmo cargo

-- Caça ao Tesouro: mapas de esconderijo mostram um ponto de escavação no mapa-múndi
D.DIG_HQ = 4
D.DIG_FREE_DAY = 1 -- mapa grátis por dia (Central de Atividades)
D.DIG_GATHER_CHANCE = 0.2 -- chance de achar um mapa ao mandar uma marcha de coleta
D.DIG_GATHER_DAY = 3 -- no máximo por dia vindos das coletas
D.DIG_MAX_MAPS = 10 -- mapas guardados
D.DIG_SECS = 40 -- tempo cavando no lugar
D.DIG_RUSH_GEMS = 20 -- terminar a expedição na hora
D.DIG_DIST = { 6, 16 } -- distância do esconderijo até a base (quadrados)
-- qualidade do esconderijo revelado (chances mostradas no painel)
D.DIG_TIERS = {
	{ id = 1, name = "Caixote do Exército", ic = "📦", col = "#b9a77a", w = 70 },
	{ id = 2, name = "Cofre de Campanha", ic = "🧰", col = "#5fa8e0", w = 25 },
	{ id = 3, name = "Baú do Estado-Maior", ic = "👑", col = "#e9b949", w = 5 },
}
-- o que sai de cada esconderijo (chances dentro de cada qualidade)
D.DIG_LOOT = {
	{
		{ w = 30, label = "Ouro", ic = "🪙", res = "gold", perHq = 1200 },
		{ w = 25, label = "Comida", ic = "🌾", res = "food", perHq = 2000 },
		{ w = 20, label = "Aço", ic = "🔩", res = "steel", perHq = 1200 },
		{ w = 15, label = "Aceleração 15 min", ic = "⏩", item = "sp15", n = 2 },
		{ w = 10, label = "40 Diamantes", ic = "💎", gems = 40 },
	},
	{
		{ w = 25, label = "Ouro", ic = "🪙", res = "gold", perHq = 3500 },
		{ w = 20, label = "Petróleo", ic = "🛢️", res = "oil", perHq = 1800 },
		{ w = 20, label = "Aceleração 1 h", ic = "⏩", item = "sp60", n = 2 },
		{ w = 15, label = "Ordem de Convocação", ic = "📜", item = "token", n = 1 },
		{ w = 20, label = "120 Diamantes", ic = "💎", gems = 120 },
	},
	{
		{ w = 30, label = "400 Diamantes", ic = "💎", gems = 400 },
		{ w = 25, label = "Ordens de Convocação", ic = "📜", item = "token", n = 3 },
		{ w = 25, label = "Aceleração 8 h", ic = "⏩", item = "sp480", n = 1 },
		{ w = 20, label = "Ouro", ic = "🪙", res = "gold", perHq = 12000 },
	},
}

-- Guerra das Nações: disputa semanal entre as nações, somando os pontos de todos os servidores
D.NW_HQ = 3
D.NW_MIN = 300 -- pontos na semana para receber o prêmio da colocação da nação
-- pontos por atividade (uma ação = uma vez o valor)
D.NW_PTS = { kill = 30, pvp = 60, rally = 80, camp = 20, gather = 10, build = 15, train = 10, research = 15, recruit = 10, mini = 5, quiz = 5, scout = 5, heal = 3, help = 2, collect = 1 }
D.NW_PTS_NAME = { kill = "Inimigo derrotado", pvp = "Vitória contra comandante", rally = "Ataque em grupo", camp = "Fase da Campanha / Arena", gather = "Marcha de coleta", build = "Obra iniciada", train = "Treino de tropas", research = "Pesquisa", recruit = "Convocação", mini = "Minijogo do dia", quiz = "Quiz da Academia", scout = "Reconhecimento", heal = "Hospital", help = "Ajuda na aliança", collect = "Coleta na base" }
-- baús pessoais da semana
D.NW_CHESTS = {
	{ pts = 300, rew = { food = 20000, steel = 10000 } },
	{ pts = 1200, rew = { gold = 15000, items = { sp60 = 2 } } },
	{ pts = 3000, rew = { gems = 150, items = { token = 1 } } },
	{ pts = 7000, rew = { gems = 300, items = { sp480 = 1 } } },
}
-- prêmio pela colocação da sua nação na semana que passou
D.NW_RANK_REW = {
	{ gems = 500, items = { token = 3 } },
	{ gems = 350, items = { token = 2 } },
	{ gems = 250, items = { token = 1 } },
	{ gems = 150, items = { sp60 = 3 } },
	{ gems = 100, items = { sp60 = 2 } },
}

-- Forja de Campanha: peças repetidas viram Sucata, e Sucata forja a peça que faltar no conjunto
D.FORGE_HQ = 5
D.FORGE_SALVAGE = 10 -- Sucata por peça desmontada
D.FORGE_COST = { scrap = 40, steel = 15000, gold = 2500 } -- forjar uma peça escolhida
D.FORGE_KILL_CHANCE = 0.3 -- chance de Sucata ao derrotar um inimigo no mapa
D.FORGE_KILL = { 1, 3 } -- quanto cai quando cai

-- Monumento da Vitória: meta da semana somada por todos os jogadores de todos os servidores. Cada
-- doação de recursos assenta um bloco; a cada etapa o monumento cresce na Capital e quem ajudou
-- (o mínimo de doações na semana) recebe o baú da etapa
D.MONU_HQ = 6
D.MONU_DAY = 5 -- doações por dia
D.MONU_MIN = 3 -- doações na semana para receber os baús das etapas
D.MONU_GIFT = { { id = "food", perHq = 4000 }, { id = "steel", perHq = 4000 }, { id = "oil", perHq = 800 }, { id = "gold", perHq = 500 } }
D.MONU_GIFT_REW = { gems = 10 } -- agradecimento por doação
D.MONU_STAGES = {
	{ n = 300, name = "Alicerce", ic = "🧱", rew = { food = 30000, steel = 20000 } },
	{ n = 1200, name = "Pedestal", ic = "🏛️", rew = { gold = 20000, items = { sp60 = 2 } } },
	{ n = 3000, name = "Estátua de Bronze", ic = "🪖", rew = { gems = 200, items = { token = 1 } } },
	{ n = 6000, name = "Chama Eterna", ic = "🔥", rew = { gems = 400, items = { sp480 = 1, token = 2 } } },
}

-- Bônus de Guerra (fundo de crescimento): compra única; cada marco do QG libera Diamantes para resgatar.
-- O nome vem dos títulos que os governos venderam à população para pagar a guerra
D.FUND_KEY = "fund_war"
D.FUND_STEPS = {
	{ hq = 5, gems = 600 },
	{ hq = 7, gems = 700 },
	{ hq = 9, gems = 800 },
	{ hq = 11, gems = 1000 },
	{ hq = 13, gems = 1000 },
	{ hq = 15, gems = 1200 },
	{ hq = 17, gems = 1300 },
	{ hq = 19, gems = 1500 },
	{ hq = 21, gems = 1800 },
	{ hq = 23, gems = 2100 },
	{ hq = 25, gems = 3000 },
}

-- Defesa Antiaérea: bombardeiros cruzam o céu e você atira com o canhão antiaéreo. O servidor sorteia
-- os aviões (tempo, altura, velocidade) e confere cada tiro: a granada leva FLAK_FLIGHT segundos
-- para chegar e explode num raio de FLAK_R; é preciso mirar à frente do avião
D.FLAK_HQ = 4
D.FLAK_WAVES = 3 -- ondas por dia
D.FLAK_PLANES = 10 -- aviões por onda
D.FLAK_DUR = 45 -- segundos de cada onda
D.FLAK_AMMO = 30 -- tiros por onda
D.FLAK_GAP = 0.35 -- intervalo mínimo entre tiros (recarga)
D.FLAK_FLIGHT = 0.4 -- tempo de voo da granada
D.FLAK_R = 6 -- raio da explosão
D.FLAK_SPAN = 240 -- largura do céu (de -120 a +120)
D.FLAK_Y = { 40, 92 } -- altura dos aviões
D.FLAK_V = { 15, 27 } -- velocidade dos aviões
D.FLAK_GOLD = 60 -- ouro por avião derrubado (× nível do QG)
D.FLAK_ALL_GEMS = 30 -- derrubar todos os aviões da onda

return D
