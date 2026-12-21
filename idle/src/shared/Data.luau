-- Hamster Herói — dados do jogo (valores fáceis de ajustar). Nada aqui roda lógica.
local D = {}

D.NAME = "Hamster Herói"

-- raridades: mult = força do atributo principal; subs = quantos atributos extras a peça traz
D.RARITY = {
	{ id = 1, name = "Comum", color = "#b8b8b8", mult = 1.0, subs = 0, sell = 1 },
	{ id = 2, name = "Incomum", color = "#5cc66a", mult = 1.5, subs = 1, sell = 2 },
	{ id = 3, name = "Raro", color = "#4a9bf0", mult = 2.2, subs = 2, sell = 4 },
	{ id = 4, name = "Épico", color = "#b05cf0", mult = 3.2, subs = 3, sell = 8 },
	{ id = 5, name = "Lendário", color = "#f0a330", mult = 4.6, subs = 4, sell = 16 },
	{ id = 6, name = "Mítico", color = "#f04a4a", mult = 6.5, subs = 4, sell = 32 },
}

-- espaços de equipamento e o atributo principal de cada um
D.SLOTS = {
	{ id = "weapon", name = "Arma", icon = "🗡️", main = "atk" },
	{ id = "helm", name = "Elmo", icon = "⛑️", main = "hp" },
	{ id = "armor", name = "Armadura", icon = "🛡️", main = "hp" },
	{ id = "gloves", name = "Luvas", icon = "🧤", main = "atk" },
	{ id = "boots", name = "Botas", icon = "👢", main = "def" },
	{ id = "neck", name = "Colar", icon = "📿", main = "atk" },
	{ id = "ring", name = "Anel", icon = "💍", main = "atk" },
	{ id = "belt", name = "Cinto", icon = "🎗️", main = "def" },
}
D.SLOT_BY_ID = {} :: { [string]: any }
for _, s in D.SLOTS do
	D.SLOT_BY_ID[s.id] = s
end
-- valor base do atributo principal (peça Comum de nível 1)
D.MAIN_BASE = { atk = 4, hp = 30, def = 2 }
D.ILVL_GROWTH = 1.06 -- cada nível da peça multiplica o atributo principal por 1,06

-- atributos extras (frações: 0.02 = 2%)
D.SUBS = {
	{ id = "crit", name = "Crítico", min = 0.01, max = 0.04 },
	{ id = "critDmg", name = "Dano crítico", min = 0.05, max = 0.15 },
	{ id = "aspd", name = "Vel. de ataque", min = 0.02, max = 0.06 },
	{ id = "steal", name = "Roubo de vida", min = 0.01, max = 0.03 },
	{ id = "dodge", name = "Esquiva", min = 0.01, max = 0.03 },
	{ id = "block", name = "Bloqueio", min = 0.01, max = 0.03 },
}
D.SUB_BY_ID = {} :: { [string]: any }
for _, s in D.SUBS do
	D.SUB_BY_ID[s.id] = s
end
D.STAT_NAME = { atk = "Ataque", hp = "Vida", def = "Defesa", crit = "Crítico", critDmg = "Dano crítico", aspd = "Vel. de ataque", steal = "Roubo de vida", dodge = "Esquiva", block = "Bloqueio" }

-- Baú: chances (%) de cada raridade por nível do Baú (Comum → Mítico). Sempre mostradas na tela.
D.CHEST = {
	{ 80, 18, 2, 0, 0, 0 },
	{ 72, 23, 4.5, 0.5, 0, 0 },
	{ 64, 27, 7.5, 1.5, 0, 0 },
	{ 56, 30, 10.5, 3, 0.5, 0 },
	{ 48, 32, 14, 5, 1, 0 },
	{ 40, 33, 17.5, 7.5, 2, 0 },
	{ 33, 33, 20, 10, 3.8, 0.2 },
	{ 27, 32, 22.5, 12.5, 5.5, 0.5 },
	{ 22, 30, 24, 15, 8, 1 },
	{ 17, 28, 26, 17.5, 10, 1.5 },
	{ 13, 26, 27, 19.5, 12, 2.5 },
	{ 10, 24, 27, 21, 14, 4 },
}
-- subir o Baú do nível n para n+1: Ouro e tempo
function D.chestUpCost(n: number): number
	return math.floor(300 * 2.2 ^ (n - 1))
end
function D.chestUpTime(n: number): number
	return math.floor(60 * 1.8 ^ (n - 1))
end

-- herói
D.HERO = { atk = 10, hp = 100, def = 0, aspd = 1.0, critMul = 1.5 }
D.HERO_GROWTH = { atk = 3, hp = 25, def = 1 }
function D.xpNeed(lvl: number): number
	return math.floor(20 * 1.25 ^ (lvl - 1))
end

-- classes (no nível 10)
D.CLASS_LVL = 10
D.CLASSES = {
	{ id = "warrior", name = "Guerreiro", icon = "⚔️", bonus = { hpPct = 0.2, defPct = 0.1 }, text = "+20% de vida e +10% de defesa" },
	{ id = "archer", name = "Arqueiro", icon = "🏹", bonus = { aspd = 0.15, crit = 0.05 }, text = "+15% de velocidade de ataque e +5% de crítico" },
	{ id = "mage", name = "Mago", icon = "🔮", bonus = { atkPct = 0.2 }, text = "+20% de ataque" },
}
D.CLASS_BY_ID = {} :: { [string]: any }
for _, c in D.CLASSES do
	D.CLASS_BY_ID[c.id] = c
end

-- fases: 5 ondas por fase; a cada 10 fases um Chefe com tempo limite
D.WAVES = 5
D.BOSS_EVERY = 10
D.BOSS_TIME = 30
D.BOSS_HP, D.BOSS_ATK = 10, 2.5
D.WALK = 0.5 -- segundos andando até o próximo monstro
function D.enemyHp(stage: number): number
	return 40 * 1.16 ^ (stage - 1)
end
function D.enemyAtk(stage: number): number
	return 5 * 1.14 ^ (stage - 1)
end
-- prêmios por monstro derrotado (o Chefe vale 10)
function D.killGold(stage: number): number
	return 5 * 1.14 ^ (stage - 1)
end
function D.killXp(stage: number): number
	return 4 * 1.09 ^ (stage - 1)
end
D.KILL_SEEDS = 0.25

-- regiões (10 fases cada): nome, monstros e Chefe
D.REGIONS = {
	{ name = "Campo de Girassóis", mobs = { "Besouro Teimoso", "Lagarta Gulosa", "Sapo Bravo" }, boss = "Corvo Ladrão" },
	{ name = "Floresta Sussurrante", mobs = { "Esquilo Bandido", "Aranha Tecelã", "Coruja Sonâmbula" }, boss = "Texugo Ancião" },
	{ name = "Pântano Borbulhante", mobs = { "Rã Venenosa", "Libélula Faísca", "Caracol Blindado" }, boss = "Jacaré Barão" },
	{ name = "Caverna de Cristal", mobs = { "Morcego Eco", "Toupeira Mineira", "Golem de Pedrinha" }, boss = "Rainha das Toupeiras" },
	{ name = "Vulcão Fumegante", mobs = { "Salamandra Brasa", "Besouro de Lava", "Fênix Filhote" }, boss = "Dragão de Cinzas" },
}

D.OFFLINE_MAX = 8 * 3600 -- ganhos offline: até 8 h
D.OFFLINE_RATE = 0.6 -- longe da tela o herói rende 60% do normal

-- Treino: gasta Ouro para fortalecer o herói. Cada nível multiplica o atributo por (1 + pct).
D.TRAIN = {
	{ id = "atk", name = "Ataque", icon = "⚔️", pct = 0.04, base = 40 },
	{ id = "hp", name = "Vida", icon = "❤️", pct = 0.04, base = 40 },
	{ id = "def", name = "Defesa", icon = "🛡️", pct = 0.04, base = 60 },
}
D.TRAIN_BY_ID = {} :: { [string]: any }
for _, t in D.TRAIN do
	D.TRAIN_BY_ID[t.id] = t
end
D.TRAIN_GROWTH = 1.18
function D.trainCost(t, lvl: number): number
	return math.floor(t.base * D.TRAIN_GROWTH ^ lvl)
end

-- ---------- Gemas: chefes e recordes de fase ----------
D.START_GEMS = 150
D.GEMS_BOSS = 50 -- primeira vitória contra cada Chefe
D.GEMS_RECORD = 5 -- cada fase nova alcançada

-- ---------- Habilidades (até 3 equipadas; disparam sozinhas quando a recarga acaba) ----------
-- kind: dmg = dano de uma vez (× ataque); heal = cura (% da vida); haste = + vel. de ataque por um tempo;
-- shield = não recebe dano por um tempo. Cada nível a mais: +10% no efeito.
-- Masmorras diárias: chaves grátis por dia; vencer sobe o nível, varrer repete o melhor nível já vencido.
-- Nível L equivale à fase 5·L (Chefe mais forte). A luta inteira é calculada no servidor.
D.DUNGEONS = {
	{ id = "gold", name = "Mina de Ouro", mob = "mob_3_4", keys = 2, unlock = 5, text = "Muito Ouro" },
	{ id = "seed", name = "Toca das Sementes", mob = "mob_1_4", keys = 2, unlock = 5, text = "Sementes para o Baú" },
	{ id = "gem", name = "Cofre de Cristal", mob = "mob_4_4", keys = 1, unlock = 15, text = "Gemas para invocar" },
}
D.DUNGEON_TIME = 30
D.DUNGEON_HP = 1.2
D.DUNGEON_BY_ID = {}
for _, d in D.DUNGEONS do
	D.DUNGEON_BY_ID[d.id] = d
end
function D.dungeonReward(id: string, L: number): { gold: number, seeds: number, gems: number }
	if id == "gold" then
		return { gold = math.floor(D.killGold(5 * L) * 80), seeds = 0, gems = 0 }
	elseif id == "seed" then
		return { gold = 0, seeds = 12 + 3 * L, gems = 0 }
	end
	return { gold = 0, seeds = 0, gems = 40 + 10 * L }
end

D.SKILLS = {
	{ id = "spin", r = 1, name = "Golpe Giratório", kind = "dmg", value = 3, cd = 8, text = "Causa 300% do ataque" },
	{ id = "acorn", r = 2, name = "Bolota Explosiva", kind = "dmg", value = 5, cd = 12, text = "Causa 500% do ataque" },
	{ id = "heal", r = 3, name = "Cura de Semente", kind = "heal", value = 0.3, cd = 15, text = "Recupera 30% da vida" },
	{ id = "fury", r = 4, name = "Fúria Peluda", kind = "haste", value = 0.5, dur = 5, cd = 18, text = "+50% de vel. de ataque por 5 s" },
	{ id = "shell", r = 5, name = "Escudo de Casca", kind = "shield", value = 1, dur = 4, cd = 20, text = "Nenhum dano por 4 s" },
	{ id = "stars", r = 6, name = "Chuva de Estrelas", kind = "dmg", value = 15, cd = 20, text = "Causa 1500% do ataque" },
}
D.SKILL_SLOTS = 3
D.SKILL_LVL = 0.1

-- ---------- Mascotes (1 equipado): bônus fixo e ataque próprio (% do ataque do herói por segundo) ----------
D.PETS = {
	{ id = "ladybug", r = 1, name = "Joaninha", bonus = { atkPct = 0.05 }, dps = 0.1, text = "+5% de ataque" },
	{ id = "bee", r = 2, name = "Abelhinha", bonus = { hpPct = 0.05 }, dps = 0.15, text = "+5% de vida" },
	{ id = "hedgehog", r = 3, name = "Ouriço", bonus = { defPct = 0.08 }, dps = 0.2, text = "+8% de defesa" },
	{ id = "bunny", r = 4, name = "Coelho", bonus = { atkPct = 0.08 }, dps = 0.3, text = "+8% de ataque" },
	{ id = "fox", r = 5, name = "Raposinha", bonus = { atkPct = 0.12, hpPct = 0.12 }, dps = 0.45, text = "+12% de ataque e de vida" },
	{ id = "dragon", r = 6, name = "Dragãozinho", bonus = { atkPct = 0.2 }, dps = 0.7, text = "+20% de ataque" },
}
D.PET_LVL = 0.08

D.SKILL_BY_ID = {} :: { [string]: any }
for _, x in D.SKILLS do
	D.SKILL_BY_ID[x.id] = x
end
D.PET_BY_ID = {} :: { [string]: any }
for _, x in D.PETS do
	D.PET_BY_ID[x.id] = x
end

-- Invocação: chances (%) de cada raridade. Sempre mostradas na tela.
D.SUMMON_ODDS = { 60, 25, 10, 4, 0.9, 0.1 }
D.SUMMON_COST = { skill = 50, pet = 80 } -- Gemas por invocação
-- cópias para subir do nível n para n+1
function D.copiesFor(n: number): number
	return n
end

return D
