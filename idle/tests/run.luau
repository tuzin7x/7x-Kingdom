-- Testes da lógica do Hamster Herói (rodam fora do Roblox):  luau idle/tests/run.luau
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
ok(G.act(s, "open") == "Sementes insuficientes", "sem Sementes, não abre")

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

-- ação desconhecida
ok(G.act(s6, "hack", {}) == "Ação desconhecida", "ação desconhecida recusada")

print(string.format("%d ok, %d falhas", passes, fails))
if fails > 0 then
	error("testes falharam")
end
