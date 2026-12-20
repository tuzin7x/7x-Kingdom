-- 7x Kingdom — dados do Arsenal (equipamento do jogador, estilo Lords Mobile). Fica fora do Data.luau
-- para não pesar no verificador de tipos. É equipamento do PERFIL: os bônus valem para todo o exército
-- (não confundir com as peças de conjunto de cada comandante, em Data.GEAR_SLOTS / Forge.luau).
local E = {}

E.HQ = 5 -- o Arsenal libera no QG 5 (Gates.luau: recurso "arsenal")
E.BUILDING = "arsenal" -- prédio da base (Data.BUILDINGS.arsenal): precisa do Nv 1 para forjar
E.LEVEL_SPEED = 0.03 -- cada nível do prédio deixa a forja 3% mais rápida
E.ICON = "arsenal_forja" -- ícone 2D da forja (tools/arte/png)
E.BAG_MAX = 60 -- peças guardadas no Arsenal (equipadas contam)
E.PRESETS = 4
E.PRESET_NAMES = { "Guerra", "Coleta", "Caça", "Construção" }
E.SOCKETS = 3 -- espaços de insígnia por peça
E.REFINE_MAX = 5 -- refino +0 … +5
E.REFINE_PER = 0.12 -- cada +1 soma 12% dos atributos de base da peça
E.BASE = 0.006 -- valor de 1 ponto de atributo numa peça Comum (0,6%)

-- 8 espaços: arma, capacete, colete/uniforme, bota, mão secundária e 3 acessórios
E.SLOTS = {
	{ id = "weapon", kind = "weapon", name = "Arma", ic = "🔫", icon = "arsenal_slot_weapon", hint = "Fuzil, Pistola ou Sabre" },
	{ id = "head", kind = "head", name = "Capacete", ic = "🪖", icon = "arsenal_slot_head", hint = "Capacetes e quepes" },
	{ id = "body", kind = "body", name = "Colete/Uniforme", ic = "🦺", icon = "arsenal_slot_body", hint = "Coletes e uniformes" },
	{ id = "feet", kind = "feet", name = "Bota", ic = "🥾", icon = "arsenal_slot_feet", hint = "Botas e perneiras" },
	{ id = "offhand", kind = "offhand", name = "Mão Secundária", ic = "📻", icon = "arsenal_slot_offhand", hint = "Rádio, Binóculo ou Escudo" },
	{ id = "acc1", kind = "acc", name = "Acessório 1", ic = "🎖️", icon = "arsenal_slot_accessory", hint = "Medalhas, Bússolas e Cronômetros" },
	{ id = "acc2", kind = "acc", name = "Acessório 2", ic = "🧭", icon = "arsenal_slot_accessory2", hint = "Medalhas, Bússolas e Cronômetros" },
	{ id = "acc3", kind = "acc", name = "Acessório 3", ic = "⏱️", icon = "arsenal_slot_accessory3", hint = "Medalhas, Bússolas e Cronômetros" },
}
E.SLOT_BY_ID = {}
for _, sl in E.SLOTS do
	E.SLOT_BY_ID[sl.id] = sl
end

-- 5 raridades (cor para a interface; mul = multiplicador dos atributos; hq = QG para forjar)
E.RARITY = {
	{ id = 1, name = "Comum", icon = "arsenal_raridade_comum", color = "#9e9e9e", mul = 1.0, hq = 5 },
	{ id = 2, name = "Incomum", icon = "arsenal_raridade_incomum", color = "#4caf50", mul = 1.6, hq = 6 },
	{ id = 3, name = "Raro", icon = "arsenal_raridade_raro", color = "#2196f3", mul = 2.4, hq = 8 },
	{ id = 4, name = "Épico", icon = "arsenal_raridade_epico", color = "#9c27b0", mul = 3.4, hq = 10 },
	{ id = 5, name = "Lendário", icon = "arsenal_raridade_lendario", color = "#f5b700", mul = 4.6, hq = 12 },
}

-- atributos (todos em fração: 0,01 = 1%)
E.STATS = {
	{ id = "atk", name = "Ataque", ic = "⚔️" },
	{ id = "def", name = "Defesa", ic = "🛡️" },
	{ id = "hp", name = "Vida", ic = "❤️" },
	{ id = "march", name = "Velocidade de marcha", ic = "🏃" },
	{ id = "gather", name = "Velocidade de coleta", ic = "⛏️" },
	{ id = "hunt", name = "Dano contra inimigos do mapa", ic = "🎯" },
}
E.STAT_BY_ID = {}
for _, st in E.STATS do
	E.STAT_BY_ID[st.id] = st
end

-- materiais do século XX: 4 graus (1 Comum … 4 Épico); caem de inimigos do mapa, do Trem e de eventos
E.MATS = {
	{ id = "aco", name = "Aço Temperado", ic = "🔩", icon = "arsenal_mat_aco" },
	{ id = "couro", name = "Couro Curtido", ic = "🟫", icon = "arsenal_mat_couro" },
	{ id = "lona", name = "Lona Encerada", ic = "🧵", icon = "arsenal_mat_lona" },
	{ id = "latao", name = "Latão", ic = "🥉", icon = "arsenal_mat_latao" },
	{ id = "circ", name = "Circuitos", ic = "📟", icon = "arsenal_mat_circuito" },
	{ id = "polvora", name = "Pólvora", ic = "🧨", icon = "arsenal_mat_polvora" },
}
E.MAT_BY_ID = {}
for _, m in E.MATS do
	E.MAT_BY_ID[m.id] = m
end
E.GRADES = 4
E.FUSE_N = 4 -- 4 materiais viram 1 do grau seguinte
E.FUSE_GOLD = { 200, 800, 2500 } -- Ouro por fusão (do grau 1→2, 2→3, 3→4)

-- receitas: materiais por raridade (cada um dos 2 materiais da peça), grau e Ouro/tempo
E.RECIPE_N = { 4, 5, 6, 8, 10 }
E.RECIPE_GRADE = { 1, 2, 3, 4, 4 }
E.RECIPE_GOLD = { 2000, 8000, 25000, 60000, 150000 }
E.RECIPE_SEC = { 300, 900, 2700, 7200, 14400 }
E.DISMANTLE_SHARE = 0.5 -- desmontar devolve metade dos materiais da receita
E.REFINE_N = { 2, 3, 4, 6, 8 } -- material principal por +1 (multiplicado pelo nível alvo ÷ 2, arredondado)
E.REFINE_GOLD = 0.25 -- Ouro do refino = 25% do Ouro da receita × nível alvo

-- catálogo de peças: st = pesos de atributo (1 ponto = E.BASE × raridade × refino)
E.ITEMS = {
	-- armas
	{ id = "w1", kind = "weapon", rar = 1, name = "Fuzil de Ferrolho", ic = "🔫", mats = { "aco", "polvora" }, st = { atk = 1, hunt = 0.5 } },
	{ id = "w2", kind = "weapon", rar = 2, name = "Pistola de Oficial", ic = "🔫", mats = { "aco", "polvora" }, st = { atk = 1, march = 0.4 } },
	{ id = "w3", kind = "weapon", rar = 3, name = "Sabre de Cavalaria", ic = "🗡️", mats = { "aco", "couro" }, st = { atk = 1, hp = 0.5 } },
	{ id = "w4", kind = "weapon", rar = 4, name = "Fuzil Semiautomático", ic = "🔫", mats = { "aco", "polvora" }, st = { atk = 1, hunt = 0.6 } },
	{ id = "w5", kind = "weapon", rar = 5, name = "Fuzil de Precisão", ic = "🎯", mats = { "aco", "circ" }, st = { atk = 1.1, hunt = 0.7 } },
	-- capacetes
	{ id = "h1", kind = "head", rar = 1, name = "Quepe de Campanha", ic = "🧢", mats = { "lona", "couro" }, st = { hp = 1, def = 0.4 } },
	{ id = "h2", kind = "head", rar = 2, name = "Capacete de Aço", ic = "🪖", mats = { "aco", "couro" }, st = { hp = 1, def = 0.5 } },
	{ id = "h3", kind = "head", rar = 3, name = "Capacete de Tanquista", ic = "🪖", mats = { "couro", "circ" }, st = { hp = 1, atk = 0.4 } },
	{ id = "h4", kind = "head", rar = 4, name = "Capacete de Paraquedista", ic = "🪖", mats = { "aco", "lona" }, st = { hp = 1, march = 0.5 } },
	{ id = "h5", kind = "head", rar = 5, name = "Capacete de Comandante", ic = "⛑️", mats = { "aco", "latao" }, st = { hp = 1.1, def = 0.6 } },
	-- coletes e uniformes
	{ id = "b1", kind = "body", rar = 1, name = "Uniforme de Lona", ic = "🧥", mats = { "lona", "couro" }, st = { def = 1, gather = 0.4 } },
	{ id = "b2", kind = "body", rar = 2, name = "Túnica de Campanha", ic = "🧥", mats = { "lona", "latao" }, st = { def = 1, hp = 0.4 } },
	{ id = "b3", kind = "body", rar = 3, name = "Colete de Couro", ic = "🦺", mats = { "couro", "lona" }, st = { def = 1, hp = 0.5 } },
	{ id = "b4", kind = "body", rar = 4, name = "Colete Blindado", ic = "🦺", mats = { "aco", "lona" }, st = { def = 1.1, hp = 0.5 } },
	{ id = "b5", kind = "body", rar = 5, name = "Uniforme de Gala do Estado-Maior", ic = "🎽", mats = { "lona", "latao" }, st = { def = 1.1, atk = 0.6 } },
	-- botas
	{ id = "f1", kind = "feet", rar = 1, name = "Botina de Couro", ic = "🥾", mats = { "couro", "lona" }, st = { march = 1, def = 0.3 } },
	{ id = "f2", kind = "feet", rar = 2, name = "Perneiras de Infantaria", ic = "🥾", mats = { "couro", "lona" }, st = { march = 1, gather = 0.4 } },
	{ id = "f3", kind = "feet", rar = 3, name = "Bota de Montanha", ic = "🥾", mats = { "couro", "aco" }, st = { march = 1, hp = 0.4 } },
	{ id = "f4", kind = "feet", rar = 4, name = "Bota de Paraquedista", ic = "🥾", mats = { "couro", "lona" }, st = { march = 1.1, atk = 0.4 } },
	{ id = "f5", kind = "feet", rar = 5, name = "Bota de Marechal", ic = "👢", mats = { "couro", "latao" }, st = { march = 1.2, def = 0.5 } },
	-- mão secundária: binóculo, escudo, rádio
	{ id = "o1", kind = "offhand", rar = 1, name = "Binóculo de Campanha", ic = "🔭", mats = { "latao", "lona" }, st = { hunt = 1, atk = 0.3 } },
	{ id = "o2", kind = "offhand", rar = 2, name = "Escudo de Trincheira", ic = "🛡️", mats = { "aco", "couro" }, st = { def = 1, hp = 0.4 } },
	{ id = "o3", kind = "offhand", rar = 3, name = "Rádio de Campanha", ic = "📻", mats = { "circ", "latao" }, st = { march = 0.8, gather = 0.8 } },
	{ id = "o4", kind = "offhand", rar = 4, name = "Telêmetro de Artilharia", ic = "🔭", mats = { "latao", "circ" }, st = { atk = 0.8, hunt = 0.8 } },
	{ id = "o5", kind = "offhand", rar = 5, name = "Rádio de Comando", ic = "📡", mats = { "circ", "aco" }, st = { atk = 0.6, def = 0.6, march = 0.6 } },
	-- acessórios: medalhas, bússolas e cronômetros (servem em qualquer um dos 3 espaços)
	{ id = "a1", kind = "acc", rar = 1, name = "Bússola de Bolso", ic = "🧭", mats = { "latao", "lona" }, st = { march = 0.6, gather = 0.6 } },
	{ id = "a2", kind = "acc", rar = 1, name = "Medalha de Campanha", ic = "🎖️", mats = { "latao", "couro" }, st = { atk = 0.5, def = 0.5 } },
	{ id = "a3", kind = "acc", rar = 2, name = "Cronômetro de Artilharia", ic = "⏱️", mats = { "latao", "circ" }, st = { atk = 0.6, hunt = 0.6 } },
	{ id = "a4", kind = "acc", rar = 2, name = "Bússola de Navegador", ic = "🧭", mats = { "latao", "lona" }, st = { gather = 1, march = 0.4 } },
	{ id = "a5", kind = "acc", rar = 3, name = "Medalha de Bravura", ic = "🏅", mats = { "latao", "couro" }, st = { atk = 0.7, hp = 0.7 } },
	{ id = "a6", kind = "acc", rar = 3, name = "Relógio de Aviador", ic = "⌚", mats = { "latao", "circ" }, st = { march = 0.8, hunt = 0.6 } },
	{ id = "a7", kind = "acc", rar = 4, name = "Medalha de Serviço Distinto", ic = "🎖️", mats = { "latao", "lona" }, st = { def = 0.8, hp = 0.8 } },
	{ id = "a8", kind = "acc", rar = 5, name = "Medalha de Honra", ic = "🏅", mats = { "latao", "circ" }, st = { atk = 0.8, def = 0.8, hp = 0.6 } },
}
E.ITEM_BY_ID = {}
for _, it in E.ITEMS do
	E.ITEM_BY_ID[it.id] = it
end

-- insígnias (joias): 6 tipos, níveis 1 a 5; 3 iguais viram 1 do nível seguinte
E.JEWELS = {
	{ id = "atk", name = "Insígnia de Ataque", ic = "🔴", icon = "arsenal_joia_atk", per = { 0.001, 0.002, 0.0035, 0.0055, 0.008 } },
	{ id = "def", name = "Insígnia de Defesa", ic = "🔵", icon = "arsenal_joia_def", per = { 0.001, 0.002, 0.0035, 0.0055, 0.008 } },
	{ id = "hp", name = "Insígnia de Vida", ic = "🟢", icon = "arsenal_joia_hp", per = { 0.001, 0.002, 0.0035, 0.0055, 0.008 } },
	{ id = "march", name = "Insígnia de Marcha", ic = "🟡", icon = "arsenal_joia_speed", per = { 0.0015, 0.003, 0.005, 0.008, 0.012 } },
	{ id = "gather", name = "Insígnia de Coleta", ic = "🟤", icon = "arsenal_joia_gather", per = { 0.0015, 0.003, 0.005, 0.008, 0.012 } },
	{ id = "hunt", name = "Insígnia de Caça", ic = "🟣", icon = "arsenal_joia_hunt", per = { 0.0015, 0.003, 0.005, 0.008, 0.012 } },
}
E.JEWEL_BY_ID = {}
for _, j in E.JEWELS do
	E.JEWEL_BY_ID[j.id] = j
end
E.JEWEL_MAX = 5
E.JEWEL_FUSE_N = 3
E.UNSOCKET_GEMS = { 5, 10, 20, 40, 80 } -- Diamantes para tirar uma insígnia (por nível); ela volta inteira

-- presente ao abrir o Arsenal: dá para forjar 2 peças Comuns na hora
E.STARTER = {
	mats = { ["aco:1"] = 8, ["polvora:1"] = 4, ["couro:1"] = 8, ["lona:1"] = 8, ["latao:1"] = 6, ["circ:1"] = 2 },
	jewels = { ["atk:1"] = 1, ["gather:1"] = 1 },
}

-- quedas (chances mostradas no painel): chance de cair, quantidade e grau por nível do inimigo
E.DROP = {
	mon = {
		chance = 0.6,
		n = { 1, 2 },
		-- por faixa de nível do inimigo: pesos do grau (somam 100 = % de cada grau)
		bands = {
			{ max = 3, w = { 85, 15, 0, 0 } },
			{ max = 6, w = { 55, 35, 10, 0 } },
			{ max = 9, w = { 30, 40, 25, 5 } },
			{ max = 99, w = { 0, 35, 45, 20 } },
		},
		jewel = 0.08, -- chance extra de uma insígnia Nv 1 de tipo sorteado
	},
	boss = {
		chance = 1,
		n = { 2, 3 },
		bands = { { max = 99, w = { 0, 40, 45, 15 } } },
		jewel = 0.3,
	},
}

return E
