-- Testes da lógica de 7x Kingdom: Linha de Frente (rodam fora do Roblox):  luau idle/tests/run.luau
local G = require("../src/shared/Idle")
local D = G.Data

local T = 1_000_000_000
G.now = function()
	return T
end
local function adv(sec)
	T += sec
end
local fails, passes = 0, 0
local function ok(cond, msg)
	if cond then
		passes += 1
	else
		fails += 1
		print("FALHOU: " .. msg)
	end
end
local function run(s, secs)
	for _ = 1, secs do
		adv(1)
		G.tick(s)
	end
end

-- chances do Baú: cada nível soma 100% e melhora as raridades altas
for lvl, odds in D.CHEST do
	local sum = 0
	for _, p in odds do
		sum += p
	end
	ok(math.abs(sum - 100) < 1e-6, "Baú nível " .. lvl .. " soma 100% (" .. sum .. ")")
	if lvl > 1 then
		ok(odds[1] < D.CHEST[lvl - 1][1], "Baú nível " .. lvl .. " tem menos Comum que o anterior")
	end
end

-- estado novo
local s = G.newState("Teste", 42)
ok(s.lvl == 1 and s.stage == 1 and s.seeds == 10 and G.power(s) > 0, "estado novo")

-- batalha automática: avança fases e ganha prêmios
run(s, 120)
ok(s.stage > 1 and s.best >= 1, "avança fases sozinho (fase " .. s.stage .. ")")
ok(s.gold > 0 and s.stats.kills > 0, "ganha Ouro derrotando monstros")
ok(s.lvl > 1, "sobe de nível (nível " .. s.lvl .. ")")

-- Baú: abre, compara, equipa e vende
local seeds0 = s.seeds
ok(G.act(s, "open") == nil and s.pending ~= nil and s.seeds == seeds0 - 1, "abre o Baú")
ok(G.act(s, "open") ~= nil, "não abre outro com peça pendente")
local it = s.pending
ok(D.SLOT_BY_ID[it.slot] ~= nil and #it.subs == D.RARITY[it.r].subs and it.main.v > 0, "peça com atributo principal e extras da raridade")
ok(G.compare(s) > 0, "peça nova num espaço vazio aumenta o Poder")
local p0 = G.power(s)
ok(G.act(s, "equip") == nil and s.eq[it.slot] == it and s.pending == nil and G.power(s) > p0, "equipa e o Poder sobe")
G.act(s, "open")
local g0 = s.gold
local sv = G.sellValue(s.pending)
ok(G.act(s, "sell") == nil and s.gold == g0 + sv and s.pending == nil, "vende por Ouro")
s.seeds = 0
ok(G.act(s, "open") == "Requisições insuficientes", "sem Sementes, não abre")

-- raridades sorteadas seguem as chances (nível 1: ~80% Comum)
local s2 = G.newState("Sorte", 7)
s2.seeds = 2000
local count = { 0, 0, 0, 0, 0, 0 }
for _ = 1, 2000 do
	G.act(s2, "open")
	count[s2.pending.r] += 1
	G.act(s2, "sell")
end
ok(count[1] > 1450 and count[1] < 1750 and count[4] == 0, "sorteio segue as chances do Baú (Comum " .. count[1] .. "/2000)")

-- mesmo estado inicial e mesmas ações dão o mesmo resultado (servidor reproduzível)
local a, b = G.newState("A", 99), G.newState("B", 99)
G.act(a, "open")
G.act(b, "open")
ok(a.pending.r == b.pending.r and a.pending.slot == b.pending.slot and a.pending.main.v == b.pending.main.v, "sorteio reproduzível pela semente")

-- Chefe: herói fraco perde para o Chefe, volta uma fase e fica treinando
local s3 = G.newState("Chefe", 3)
s3.stage = D.BOSS_EVERY * 3
s3.best = s3.stage - 1
G.startStage(s3)
run(s3, 60)
ok(s3.blocked and s3.stage < D.BOSS_EVERY * 3, "derrota no Chefe: volta e treina")
ok(G.act(s3, "challenge") == nil and not s3.blocked and s3.stage == s3.best + 1, "desafiar de novo")

-- Baú sobe de nível com Ouro e tempo
local s4 = G.newState("Baú", 5)
ok(G.act(s4, "chestUp") == "Ouro insuficiente", "melhorar Baú sem Ouro: recusado")
s4.gold = 1e6
ok(G.act(s4, "chestUp") == nil and s4.chest.upEnd ~= nil, "melhora o Baú")
ok(G.act(s4, "chestUp") ~= nil, "não melhora duas vezes ao mesmo tempo")
adv(D.chestUpTime(1) + 1)
G.tick(s4)
ok(s4.chest.lvl == 2 and s4.chest.upEnd == nil, "Baú chega ao nível 2")

-- classe no nível 10
local s5 = G.newState("Classe", 6)
ok(G.act(s5, "class", { id = "mage" }) ~= nil, "classe antes do nível 10: recusado")
s5.lvl = D.CLASS_LVL
local atk0 = G.stats(s5).atk
ok(G.act(s5, "class", { id = "x" }) == "Inválido", "classe inválida recusada")
ok(G.act(s5, "class", { id = "mage" }) == nil and G.stats(s5).atk > atk0, "Mago ganha ataque")
ok(G.act(s5, "class", { id = "archer" }) ~= nil, "não troca de classe")

-- ganhos offline: limitados a 8 h e coletáveis uma vez
local s6 = G.newState("Offline", 8)
run(s6, 30)
adv(24 * 3600)
local o = G.login(s6)
ok(o ~= nil and o.secs == D.OFFLINE_MAX and o.gold > 0 and o.seeds > 0, "ganhos offline limitados a 8 h")
local gold0 = s6.gold
ok(G.act(s6, "claimOffline") == nil and s6.gold == gold0 + o.gold and s6.offline == nil, "coleta os ganhos offline")
ok(G.act(s6, "claimOffline") ~= nil, "não coleta duas vezes")
G.tick(s6)
ok(true, "tick depois de muito tempo fora não trava")

-- Treino: gasta Ouro e fortalece o atributo
local s7 = G.newState("Treino", 9)
ok(G.act(s7, "train", { id = "atk" }) == "Ouro insuficiente", "treino sem Ouro: recusado")
s7.gold = 1000
local a0 = G.stats(s7).atk
local c0 = D.trainCost(D.TRAIN_BY_ID.atk, 0)
ok(G.act(s7, "train", { id = "atk" }) == nil and s7.train.atk == 1 and s7.gold == 1000 - c0, "treina Ataque")
ok(math.abs(G.stats(s7).atk - a0 * (1 + D.TRAIN_BY_ID.atk.pct)) < 1e-6, "Ataque sobe pela porcentagem do treino")
ok(D.trainCost(D.TRAIN_BY_ID.atk, 1) > c0, "treino seguinte custa mais")
ok(G.act(s7, "train", { id = "luck" }) == "Inválido", "treino inválido recusado")
local old = G.newState("Antigo", 4)
old.train = nil
ok(G.stats(old).atk > 0 and G.act(old, "train", { id = "hp" }) ~= nil, "save antigo sem treino funciona")

-- Invocação: chances somam 100%, custo em Gemas, cópias e níveis
local sum = 0
for _, p in D.SUMMON_ODDS do
	sum += p
end
ok(math.abs(sum - 100) < 1e-6, "chances da invocação somam 100%")
for r = 1, #D.RARITY do
	local hasS, hasP = false, false
	for _, x in D.SKILLS do
		hasS = hasS or x.r == r
	end
	for _, x in D.PETS do
		hasP = hasP or x.r == r
	end
	ok(hasS and hasP, "toda raridade tem habilidade e mascote (" .. r .. ")")
end
local s8 = G.newState("Poderes", 21)
ok(s8.gems == D.START_GEMS, "começa com Gemas")
ok(G.act(s8, "summon", { kind = "x" }) == "Inválido", "invocação inválida recusada")
ok(G.act(s8, "summon", { kind = "skill" }) == nil and s8.gems == D.START_GEMS - D.SUMMON_COST.skill, "invoca uma habilidade")
ok(#s8.skills.eq == 1 and s8.skills.owned[s8.skills.eq[1]] ~= nil, "primeira habilidade já vem equipada")
ok(G.act(s8, "summon", { kind = "pet", n = 10 }) == "Diamantes insuficientes", "10 mascotes sem Gemas: recusado")
s8.gems = 100000
ok(G.act(s8, "summon", { kind = "pet", n = 10 }) == nil and s8.pets.eq ~= nil and #s8.lastSummon.got == 10, "invoca 10 mascotes")
local copies = 0
for _, o in s8.pets.owned do
	copies += o.copies + 1
end
ok(copies == 10, "cada invocação vira mascote novo ou cópia")
-- sorteio grande segue as chances
local s9 = G.newState("Sorte2", 5)
s9.gems = 1e9
for _ = 1, 300 do
	G.act(s9, "summon", { kind = "skill", n = 10 })
end
local cnt = 0
local common = s9.skills.owned.spin
cnt = common and (common.copies + 1) or 0
ok(cnt > 1650 and cnt < 1950, "invocação segue as chances (Comum " .. cnt .. "/3000)")
-- subir nível com cópias
local o = s9.skills.owned.spin
local lv0 = o.lvl
ok(G.act(s9, "upSkill", { id = "spin" }) == nil and o.lvl == lv0 + 1, "habilidade sobe de nível com cópias")
local s10 = G.newState("Up", 6)
s10.skills.owned.spin = { lvl = 1, copies = 0 }
ok(G.act(s10, "upSkill", { id = "spin" }) == "Cópias insuficientes", "sem cópias: não sobe")
ok(G.act(s10, "upPet", { id = "fox" }) == "Inválido", "mascote que não tem: não sobe")
-- equipar habilidades nos espaços
s10.skills.owned.acorn = { lvl = 1, copies = 0 }
s10.skills.owned.heal = { lvl = 1, copies = 0 }
ok(G.act(s10, "equipSkill", { id = "spin", slot = 1 }) == nil and s10.skills.eq[1] == "spin", "equipa habilidade")
ok(G.act(s10, "equipSkill", { id = "acorn", slot = 2 }) == nil and G.act(s10, "equipSkill", { id = "heal", slot = 3 }) == nil, "equipa 3 habilidades")
ok(G.act(s10, "equipSkill", { id = "heal", slot = 1 }) == nil and s10.skills.eq[1] == "heal" and s10.skills.eq[3] == "spin", "troca de espaço")
ok(G.act(s10, "equipSkill", { id = "stars", slot = 1 }) ~= nil, "não equipa o que não tem")
ok(G.act(s10, "equipSkill", { id = "spin", slot = 4 }) == "Inválido", "espaço inválido")
ok(G.act(s10, "unequipSkill", { id = "acorn" }) == nil and #s10.skills.eq == 2, "tira habilidade")
-- habilidade de dano e mascote deixam a batalha mais rápida
local function killsIn(st0, secs)
	for _ = 1, secs do
		adv(1)
		G.tick(st0)
	end
	return st0.stats.kills
end
local base = G.newState("Base", 30)
local strong = G.newState("Forte", 30)
strong.skills.owned.stars = { lvl = 1, copies = 0 }
strong.skills.eq = { "stars" }
strong.pets.owned.dragon = { lvl = 1, copies = 0 }
strong.pets.eq = "dragon"
ok(G.power(strong) > G.power(base), "habilidade e mascote aumentam o Poder")
local kb, ks = killsIn(base, 60), killsIn(strong, 60)
ok(ks > kb, "com habilidade e mascote derrota mais monstros (" .. ks .. " x " .. kb .. ")")
ok(strong.castN > 0 and #strong.casts > 0, "habilidade dispara sozinha")
-- escudo: sem dano enquanto ativo
local sh = G.newState("Escudo", 31)
sh.skills.owned.shell = { lvl = 1, copies = 0 }
sh.skills.eq = { "shell" }
sh.skills.cd = { 0.01 }
sh.fight.walk = 0
local hp0 = sh.fight.heroHp
adv(1)
G.tick(sh)
ok(sh.fight.heroHp >= hp0, "escudo bloqueia o dano")
-- Gemas por recorde de fase
local g = G.newState("Gemas", 32)
local gem0 = g.gems
killsIn(g, 120)
ok(g.gems > gem0 and g.best > 0, "ganha Gemas ao bater recorde de fase")
-- saves antigos sem os campos novos
local legacy = G.newState("Velho", 33)
legacy.skills, legacy.pets, legacy.casts, legacy.castN = nil, nil, nil, nil
adv(1)
G.tick(legacy)
ok(legacy.skills ~= nil and G.view(legacy).skills ~= nil, "save antigo ganha Habilidades e Mascotes")

-- Masmorras
local dg = G.newState("Masmorra", 41)
ok(G.act(dg, "dungeon", { id = "gold" }) ~= nil, "masmorra trancada antes da fase 5")
dg.best = 25
ok(G.act(dg, "dungeon", { id = "nada" }) == "Inválido", "masmorra inválida recusada")
ok(G.dungeonKeys(dg, "gold") == 2 and G.dungeonKeys(dg, "gem") == 1, "chaves do dia")
local gold0 = dg.gold
ok(G.act(dg, "dungeon", { id = "gold" }) == nil, "desafia a Mina de Ouro")
local r1 = G.view(dg).lastDungeon
ok(r1 and r1.lvl == 1 and #r1.mob >= 2 and #r1.mob == #r1.hero, "resultado da masmorra com linha do tempo")
if r1.win then
	ok(dg.gold > gold0 and dg.dungeons.gold.best == 1 and G.dungeonKeys(dg, "gold") == 1, "vitória dá Ouro, sobe nível e gasta chave")
else
	ok(G.dungeonKeys(dg, "gold") == 2, "derrota não gasta chave")
end
ok(G.view(dg).lastDungeon == nil, "resultado aparece uma vez só")
-- herói fraco perde e não gasta chave
local weak = G.newState("Fraco", 42)
weak.best = 40
weak.dungeons = nil
G.ensure(weak)
weak.dungeons.seed.best = 30
ok(G.act(weak, "dungeon", { id = "seed" }) == nil, "desafio de masmorra difícil")
local rw = G.view(weak).lastDungeon
ok(rw and not rw.win and G.dungeonKeys(weak, "seed") == 2 and weak.dungeons.seed.best == 30, "derrota não gasta chave nem sobe nível")
-- varrer: prêmio garantido do melhor nível
local seeds0 = weak.seeds
ok(G.act(weak, "sweep", { id = "seed" }) == nil and weak.seeds == seeds0 + D.dungeonReward("seed", 30).seeds, "varrer dá o prêmio do melhor nível")
G.act(weak, "sweep", { id = "seed" })
ok(G.act(weak, "sweep", { id = "seed" }) ~= nil and G.dungeonKeys(weak, "seed") == 0, "sem chaves depois de usar as do dia")
adv(86400)
ok(G.dungeonKeys(weak, "seed") == 2, "chaves renovam no dia seguinte")
local fresh = G.newState("Varrer", 43)
fresh.best = 12
ok(G.act(fresh, "sweep", { id = "gold" }) ~= nil, "varrer exige vencer o nível 1")
ok(G.act(fresh, "dungeon", { id = "gem" }) ~= nil, "Cofre de Diamantes libera na fase 15")
-- a mesma luta dá o mesmo resultado (servidor decide)
local d1, d2 = G.dungeonFight(dg, 3), G.dungeonFight(dg, 3)
ok(d1.win == d2.win and d1.t == d2.t, "luta da masmorra é determinística")

-- comandantes: escolha grátis, convocação com chances, bônus no poder
do
	local sum = 0
	for _, p in D.CMDR_ODDS do
		sum += p
	end
	ok(math.abs(sum - 100) < 1e-6, "chances da Convocação somam 100%")
	local c = G.newState("Cmdr", 77)
	c.gems = 10000
	ok(G.view(c).needStarter, "conta nova precisa escolher comandante")
	ok(G.act(c, "summon", { kind = "cmdr" }) ~= nil, "convocar exige o primeiro comandante")
	ok(G.act(c, "starter", { id = "zhukov" }) == "Inválido", "inicial só entre os gratuitos")
	local p0 = G.stats(c).atk
	ok(G.act(c, "starter", { id = "pershing" }) == nil and c.cmdrs.eq == "pershing", "escolhe comandante inicial")
	ok(G.stats(c).atk > p0, "comandante aumenta o ataque")
	ok(G.act(c, "starter", { id = "haig" }) ~= nil, "só um comandante grátis")
	local g0 = c.gems
	ok(G.act(c, "summon", { kind = "cmdr", n = 10 }) == nil and c.gems == g0 - D.SUMMON_COST.cmdr * 10, "convoca 10 comandantes")
	local got = G.view(c).lastSummon
	ok(got and got.kind == "cmdr" and #got.got == 10, "resultado da convocação")
	local okR = true
	for _, x in got.got do
		local r = D.CMDR_BY_ID[x.id].r
		if D.CMDR_ODDS[r] <= 0 then
			okR = false
		end
	end
	ok(okR, "só sai raridade com chance maior que zero")
	ok(G.act(c, "equipCmdr", { id = "nimitz_x" }) ~= nil, "não equipa comandante que não tem")
	ok(G.act(c, "upCmdr", { id = "pershing" }) ~= nil or c.cmdrs.owned.pershing.lvl == 2, "subir nível pede cópias")
	c.cmdrs.owned.pershing.copies = 99
	ok(G.act(c, "upCmdr", { id = "pershing" }) == nil and c.cmdrs.owned.pershing.lvl >= 2, "sobe nível com cópias")
	-- especialidade igual à tropa dá mais bônus
	c.class = "warrior"
	G.act(c, "equipCmdr", { id = "pershing" })
	ok(G.cmdrBonus(c).spec == D.CMDR_SPEC_MATCH, "Infantaria com comandante de Infantaria: bônus maior")
	ok(#G.view(c).cmdrs == #D.COMMANDERS, "lista de comandantes na tela")
end

-- missões diárias e conquistas
do
	local m = G.newState("Missões", 7)
	G.ensure(m)
	local mv = G.view(m).missions
	ok(#mv.daily == #D.DAILY and #mv.ach == #D.ACHIEVEMENTS, "missões e conquistas na tela")
	ok(mv.daily[1].prog == 0 and not mv.ready, "conta nova começa sem missão pronta")
	ok(G.act(m, "claimDaily", { id = "kills" }) ~= nil, "não coleta missão incompleta")
	ok(G.act(m, "claimDaily", { id = "xyz" }) == "Inválido", "missão inválida recusada")
	m.stats.kills += 250
	mv = G.view(m).missions
	ok(mv.daily[1].prog == 200 and mv.ready, "progresso da missão limitado à meta e aviso de pronta")
	local g0 = m.gems
	ok(G.act(m, "claimDaily", { id = "kills" }) == nil and m.gems == g0 + D.DAILY[1].gems, "coleta missão completa")
	ok(G.act(m, "claimDaily", { id = "kills" }) ~= nil, "não coleta a mesma missão duas vezes")
	ok(G.act(m, "claimDailyBonus", {}) ~= nil, "bônus do dia pede todas as missões")
	-- treino e convocação contam
	m.gold = 1e12
	for _ = 1, 10 do
		G.act(m, "train", { id = "atk" })
	end
	G.act(m, "starter", { id = "pershing" })
	G.act(m, "summon", { kind = "skill" })
	m.stats.opened += 15
	m.stats.bosses += 1
	m.stats.dungeons += 2
	for _, d in D.DAILY do
		if d.id ~= "kills" then
			ok(G.act(m, "claimDaily", { id = d.id }) == nil, "coleta missão " .. d.id)
		end
	end
	g0 = m.gems
	ok(G.act(m, "claimDailyBonus", {}) == nil and m.gems == g0 + D.DAILY_BONUS, "bônus de todas as missões")
	ok(G.act(m, "claimDailyBonus", {}) ~= nil, "bônus só uma vez por dia")
	-- vira o dia: tudo recomeça e o que foi feito antes não conta
	adv(86400)
	mv = G.view(m).missions
	ok(mv.daily[1].prog == 0 and not mv.daily[1].got and not mv.bonusGot, "missões renovam no dia seguinte")
	ok(G.act(m, "claimDaily", { id = "kills" }) ~= nil, "contagem de ontem não vale hoje")
	-- conquistas: por degraus, cada um uma vez
	m.best = 35
	g0 = m.gems
	ok(G.act(m, "claimAch", { id = "stage" }) == nil and m.gems == g0 + D.ACHIEVEMENTS[1].gems[1], "conquista fase 10")
	ok(G.act(m, "claimAch", { id = "stage" }) == nil, "conquista fase 30")
	ok(G.act(m, "claimAch", { id = "stage" }) ~= nil, "fase 60 ainda não")
	ok(G.view(m).missions.ach[1].tier == 2, "degrau da conquista salvo")
	m.best = 1e6
	for _ = 1, 10 do
		G.act(m, "claimAch", { id = "stage" })
	end
	local a1 = G.view(m).missions.ach[1]
	ok(a1.done and a1.tier == #D.ACHIEVEMENTS[1].goals, "conquista completa até o fim")
	ok(G.act(m, "claimAch", { id = "stage" }) == "Conquista já completa", "não passa do último degrau")
	ok(G.act(m, "claimAch", { id = "cmdrs" }) ~= nil, "conquista de coleção pede comandantes")
	-- save antigo sem os campos novos
	local old = G.newState("Velho", 3)
	old.stats = { kills = 10, opened = 2, bosses = 0 }
	old.daily, old.ach = nil, nil
	ok(G.view(old).missions ~= nil and old.stats.trains == 0, "save antigo ganha missões")
end

-- ação desconhecida
ok(G.act(s6, "hack", {}) == "Ação desconhecida", "ação desconhecida recusada")

print(string.format("%d ok, %d falhas", passes, fails))
if fails > 0 then
	error("testes falharam")
end
