-- 7x Kingdom: Linha de Frente — dados do jogo (valores fáceis de ajustar). Nada aqui roda lógica.
local D = {}

D.NAME = "7x Kingdom: Linha de Frente"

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
	{ id = "weapon", name = "Fuzil", icon = "🔫", main = "atk" },
	{ id = "helm", name = "Capacete", icon = "🪖", main = "hp" },
	{ id = "armor", name = "Farda", icon = "🧥", main = "hp" },
	{ id = "gloves", name = "Binóculo", icon = "🔭", main = "atk" },
	{ id = "boots", name = "Coturno", icon = "🥾", main = "def" },
	{ id = "neck", name = "Medalha", icon = "🎖️", main = "atk" },
	{ id = "ring", name = "Bússola", icon = "🧭", main = "atk" },
	{ id = "belt", name = "Relógio", icon = "⏱️", main = "def" },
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
	{ id = "warrior", name = "Infantaria", icon = "🪖", bonus = { hpPct = 0.2, defPct = 0.1 }, text = "+20% de vida e +10% de defesa" },
	{ id = "archer", name = "Artilharia", icon = "💥", bonus = { aspd = 0.15, crit = 0.05 }, text = "+15% de velocidade de ataque e +5% de crítico" },
	{ id = "mage", name = "Blindados", icon = "🛡️", bonus = { atkPct = 0.2 }, text = "+20% de ataque" },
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
	{ name = "Vale das Trincheiras", mobs = { "Fuzileiro Rival", "Canhão Rival", "Tanque Leve Rival" }, boss = "Tanque Losango" },
	{ name = "Floresta Nevada", mobs = { "Patrulha de Inverno", "Canhão de Campanha", "Tanque Leve Rival" }, boss = "Lança-Foguetes" },
	{ name = "Deserto de Areia", mobs = { "Batedor do Deserto", "Canhão de Campanha", "Tanque Médio Rival" }, boss = "Tanque de Batalha" },
	{ name = "Cidade em Ruínas", mobs = { "Guarda de Elite", "Lança-Foguetes Leve", "Tanque Médio Rival" }, boss = "Trem Blindado" },
	{ name = "Fortaleza de Aço", mobs = { "Guarda de Elite", "Lança-Foguetes Pesado", "Tanque Pesado Rival" }, boss = "Fortaleza Rival" },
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
	{ id = "gold", name = "Comboio do Tesouro", mob = "boss_convoy", keys = 2, unlock = 5, text = "Muito Ouro" },
	{ id = "seed", name = "Depósito de Suprimentos", mob = "boss_militia", keys = 2, unlock = 5, text = "Requisições para a Caixa" },
	{ id = "gem", name = "Cofre de Diamantes", mob = "boss_bunker", keys = 1, unlock = 15, text = "Diamantes para convocar" },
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

-- ---------- Comandantes (fotos do 7x Kingdom): o ativo lidera a batalha; cada um da coleção soma bônus ----------
-- r: raridade (2 Incomum .. 5 Lendário). Apresentados de forma neutra: nome, época e especialidade.
D.COMMANDERS = {
	{ id = "pershing", name = "John J. Pershing", r = 2, era = "Primeira Guerra", spec = "Infantaria" },
	{ id = "haig", name = "Douglas Haig", r = 2, era = "Primeira Guerra", spec = "Artilharia" },
	{ id = "montgomery", name = "Bernard Montgomery", r = 2, era = "Segunda Guerra", spec = "Infantaria" },
	{ id = "konev", name = "Ivan Konev", r = 2, era = "Segunda Guerra", spec = "Blindados" },
	{ id = "joffre", name = "Joseph Joffre", r = 2, era = "Primeira Guerra", spec = "Infantaria" },
	{ id = "brusilov", name = "Aleksei Brusilov", r = 2, era = "Primeira Guerra", spec = "Artilharia" },
	{ id = "bradley", name = "Omar Bradley", r = 2, era = "Segunda Guerra", spec = "Blindados" },
	{ id = "mascarenhas", name = "Mascarenhas de Moraes", r = 3, era = "Segunda Guerra", spec = "Infantaria" },
	{ id = "patton", name = "George S. Patton", r = 3, era = "Segunda Guerra", spec = "Blindados" },
	{ id = "degaulle", name = "Charles de Gaulle", r = 3, era = "Segunda Guerra", spec = "Todas as tropas" },
	{ id = "foch", name = "Ferdinand Foch", r = 3, era = "Primeira Guerra", spec = "Todas as tropas" },
	{ id = "rokossovsky", name = "Konstantin Rokossovsky", r = 3, era = "Segunda Guerra", spec = "Blindados" },
	{ id = "slim", name = "William Slim", r = 3, era = "Segunda Guerra", spec = "Infantaria" },
	{ id = "zhukov", name = "Georgy Zhukov", r = 4, era = "Segunda Guerra", spec = "Todas as tropas" },
	{ id = "eisenhower", name = "Dwight D. Eisenhower", r = 4, era = "Segunda Guerra", spec = "Todas as tropas" },
	{ id = "roosevelt", name = "Franklin D. Roosevelt", r = 4, era = "Segunda Guerra", spec = "Logística" },
	{ id = "ataturk", name = "Mustafa Kemal Atatürk", r = 4, era = "Primeira Guerra", spec = "Infantaria" },
	{ id = "macarthur", name = "Douglas MacArthur", r = 4, era = "Guerra Fria", spec = "Artilharia" },
	{ id = "giap", name = "Võ Nguyên Giáp", r = 4, era = "Guerra Fria", spec = "Artilharia" },
	{ id = "ridgway", name = "Matthew Ridgway", r = 4, era = "Guerra Fria", spec = "Infantaria" },
	{ id = "marshall", name = "George C. Marshall", r = 4, era = "Segunda Guerra", spec = "Logística" },
	{ id = "stalin", name = "Joseph Stalin", r = 5, era = "Segunda Guerra", spec = "Infantaria" },
	{ id = "churchill", name = "Winston Churchill", r = 5, era = "Segunda Guerra", spec = "Todas as tropas" },
	{ id = "kennedy", name = "John F. Kennedy", r = 5, era = "Guerra Fria", spec = "Artilharia" },
	{ id = "khrushchev", name = "Nikita Khrushchev", r = 5, era = "Guerra Fria", spec = "Blindados" },
	{ id = "lawrence", name = "T. E. Lawrence", r = 5, era = "Primeira Guerra", spec = "Todas as tropas" },
	{ id = "chuikov", name = "Vasily Chuikov", r = 5, era = "Segunda Guerra", spec = "Infantaria" },
	{ id = "nimitz", name = "Chester W. Nimitz", r = 5, era = "Segunda Guerra", spec = "Artilharia" },
	{ id = "leclerc", name = "Philippe Leclerc", r = 5, era = "Segunda Guerra", spec = "Blindados" },
	{ id = "mannerheim", name = "Carl Gustaf Mannerheim", r = 5, era = "Segunda Guerra", spec = "Todas as tropas" },
}
D.CMDR_BY_ID = {} :: { [string]: any }
for _, c in D.COMMANDERS do
	D.CMDR_BY_ID[c.id] = c
end
D.STARTERS = { "pershing", "haig", "bradley" } -- um destes de graça no começo
D.CMDR_ODDS = { 0, 62, 28, 8.5, 1.5, 0 } -- chances (%) por raridade na Convocação (mostradas na tela)
D.CMDR_BONUS = { 0, 0.06, 0.1, 0.16, 0.25, 0.35 } -- +ataque e +vida do comandante ativo, por raridade
D.CMDR_LVL = 0.1 -- cada nível soma 10% ao bônus do comandante
D.CMDR_COLLECTION = 0.01 -- +1% de ataque por comandante na coleção
D.CMDR_SPEC_MATCH = 1.5 -- especialidade igual à sua tropa: bônus x1,5
D.CMDR_SPEC_ANY = 1.25 -- "Todas as tropas" / "Logística": bônus x1,25

D.SKILLS = {
	{ id = "spin", r = 1, name = "Rajada", kind = "dmg", value = 3, cd = 8, text = "Causa 300% do ataque" },
	{ id = "acorn", r = 2, name = "Granada", kind = "dmg", value = 5, cd = 12, text = "Causa 500% do ataque" },
	{ id = "heal", r = 3, name = "Kit Médico", kind = "heal", value = 0.3, cd = 15, text = "Recupera 30% da vida" },
	{ id = "fury", r = 4, name = "Avançar!", kind = "haste", value = 0.5, dur = 5, cd = 18, text = "+50% de vel. de ataque por 5 s" },
	{ id = "shell", r = 5, name = "Trincheira", kind = "shield", value = 1, dur = 4, cd = 20, text = "Nenhum dano por 4 s" },
	{ id = "stars", r = 6, name = "Apoio Aéreo", kind = "dmg", value = 15, cd = 20, text = "Causa 1500% do ataque" },
}
D.SKILL_SLOTS = 3
D.SKILL_LVL = 0.1

-- ---------- Mascotes (1 equipado): bônus fixo e ataque próprio (% do ataque do herói por segundo) ----------
D.PETS = {
	{ id = "ladybug", r = 1, name = "Jipe de Comando", bonus = { atkPct = 0.05 }, dps = 0.1, text = "+5% de ataque" },
	{ id = "bee", r = 2, name = "Tanque Losango", bonus = { hpPct = 0.05 }, dps = 0.15, text = "+5% de vida" },
	{ id = "hedgehog", r = 3, name = "Tanque Médio", bonus = { defPct = 0.08 }, dps = 0.2, text = "+8% de defesa" },
	{ id = "bunny", r = 4, name = "Tanque de Batalha", bonus = { atkPct = 0.08 }, dps = 0.3, text = "+8% de ataque" },
	{ id = "fox", r = 5, name = "Tanque Médio Dourado", bonus = { atkPct = 0.12, hpPct = 0.12 }, dps = 0.45, text = "+12% de ataque e de vida" },
	{ id = "dragon", r = 6, name = "Tanque de Batalha Dourado", bonus = { atkPct = 0.2 }, dps = 0.7, text = "+20% de ataque" },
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
D.SUMMON_COST = { skill = 50, pet = 80, cmdr = 120 } -- Gemas por invocação
-- cópias para subir do nível n para n+1
function D.copiesFor(n: number): number
	return n
end

-- ---------- Missões diárias (renovam à meia-noite UTC) e conquistas ----------
-- stat: contador de s.stats que a missão acompanha (a contagem do dia parte do valor da virada)
D.DAILY = {
	{ id = "kills", name = "Derrote 200 rivais", stat = "kills", goal = 200, gems = 15 },
	{ id = "open", name = "Abra 15 Caixas de Suprimentos", stat = "opened", goal = 15, gems = 15 },
	{ id = "train", name = "Treine suas tropas 10 vezes", stat = "trains", goal = 10, gems = 10 },
	{ id = "summon", name = "Faça 1 convocação", stat = "summons", goal = 1, gems = 10 },
	{ id = "dungeon", name = "Vença 2 Operações especiais", stat = "dungeons", goal = 2, gems = 15 },
	{ id = "boss", name = "Derrote 1 Chefe", stat = "bosses", goal = 1, gems = 15 },
}
D.DAILY_BONUS = 50 -- Diamantes extras ao completar todas
-- stat "best", "lvl" e "cmdrs" vêm do estado; os outros de s.stats
D.ACHIEVEMENTS = {
	{ id = "stage", name = "Chegue à fase", stat = "best", goals = { 10, 30, 60, 100, 200, 400 }, gems = { 20, 40, 60, 90, 140, 200 } },
	{ id = "kills", name = "Derrote rivais", stat = "kills", goals = { 500, 3000, 15000, 60000, 250000 }, gems = { 20, 40, 70, 110, 160 } },
	{ id = "opened", name = "Abra Caixas", stat = "opened", goals = { 50, 300, 1500, 6000 }, gems = { 20, 40, 80, 140 } },
	{ id = "bosses", name = "Derrote Chefes", stat = "bosses", goals = { 3, 10, 30, 80 }, gems = { 20, 40, 80, 140 } },
	{ id = "lvl", name = "Nível das tropas", stat = "lvl", goals = { 10, 25, 50, 80, 120 }, gems = { 20, 40, 70, 110, 160 } },
	{ id = "cmdrs", name = "Comandantes na coleção", stat = "cmdrs", goals = { 3, 8, 15, 22, 30 }, gems = { 30, 50, 80, 120, 200 } },
}

return D
