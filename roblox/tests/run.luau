-- Testes da lógica do 7x Kingdom (rodam fora do Roblox com o luau CLI):
--   luau roblox/tests/run.luau
local G = require("../src/shared/Game")
local Data = G.Data
local AR = G.Armory
local P = G.Products
-- portões por QG (Gates.luau): os testes antigos exercitam todos os sistemas em qualquer nível do QG;
-- as seções "Portões por QG" e "Arsenal" no fim desligam isto e conferem as regras do jogo publicado
G.allFeatures = true
-- avisos de desbloqueio: minijogos desligados por bandeira saem da lista (Gates.luau)
local function unlWant(go: string): number
	local f = G.featureOfHub(go)
	return (f and G.featureOff(f)) and 0 or 1
end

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
local function act(s, name, args)
	local err, res = G.act(s, name, args or {})
	return err, res
end

-- verifica se o estado pode ser salvo no DataStore (JSON: sem funções, sem tabelas mistas/esparsas)
local function jsonSafe(v, path)
	local tv = type(v)
	if tv == "function" or tv == "userdata" then
		return false, path
	end
	if tv == "number" and v ~= v then
		return false, path .. " (NaN)"
	end
	if tv ~= "table" then
		return true
	end
	local n, hasStr, maxI = 0, false, 0
	for k, x in v do
		if type(k) == "string" then
			hasStr = true
		elseif type(k) == "number" then
			n += 1
			maxI = math.max(maxI, k)
		else
			return false, path .. " (chave estranha)"
		end
		local good, p = jsonSafe(x, path .. "." .. tostring(k))
		if not good then
			return false, p
		end
	end
	if n > 0 and (hasStr or maxI ~= n) then
		return false, path .. " (tabela mista/esparsa)"
	end
	return true
end

math.randomseed(7)
local s = G.newState("Teste")
G.tick(s)
ok(#s.world.objs > 100, "mundo gerado com objetos")
local forts = 0
for _, o in s.world.objs do
	if o.k == "fort" then
		forts += 1
	end
end
ok(forts == 5, "Capital + 4 Fortes no mapa")
ok(G.walkable(s.world.seed, s.world.home.x, s.world.home.y), "base em terreno livre")
ok(s.vip.pts == 200 and G.vipLevel(s) == 1, "login do 1º dia dá VIP 1")

-- coletar e construir
local err = act(s, "collect", { slot = "farm1" })
ok(err == nil and s.stats.collected >= 400, "coleta da fazenda")
err = act(s, "build", { slot = "command" })
ok(err == nil and s.builders[1] ~= false, "construir Gabinete")
err = act(s, "build", { slot = "lab" })
ok(err ~= nil, "terreno bloqueado não constrói: " .. tostring(err))
adv(60)
G.tick(s)
ok(G.lvl(s, "command") == 1, "construção termina no tempo")

-- treinar
err = act(s, "train", { key = "inf1", n = 30 })
ok(err == nil and s.training.inf.n == 21, "treino limitado à capacidade do Quartel Nv 1 (21)")
adv(60)
G.tick(s)
ok(s.troops.inf1 == 81 and s.stats.trained == 21, "tropas prontas")

-- validação de entrada (cliente mal-intencionado)
ok(act(s, "train", { key = "inf1", n = -5 }) ~= nil, "rejeita quantidade negativa")
ok(act(s, "train", { key = "xxx9", n = 5 }) ~= nil, "rejeita tropa inexistente")
ok(act(s, "march", { target = 1, hero = "mascarenhas", troops = { inf1 = 1e9 }, type = "attack" }) ~= nil, "rejeita tropas acima do que tem")
ok(act(s, "nada", {}) ~= nil, "rejeita ação desconhecida")
ok(act(s, "buyItem", { item = "sp60", n = 1e6 }) ~= nil, "rejeita compra exagerada")

-- recrutar (grátis) e quest
err = act(s, "recruit", { how = "free" })
ok(err == nil and #s.heroes == 2 or (err == nil), "recrutamento grátis")
ok(act(s, "recruit", { how = "free" }) ~= nil, "grátis só a cada 10 min")
for _, h in s.heroes do
	ok(h.id ~= "lawrence", "Lawrence não sai no recrutamento")
end

-- marcha contra milícia
local mon
for _, o in s.world.objs do
	if o.k == "mon" and o.lvl == 1 then
		mon = o
		break
	end
end
if not mon then
	for _, o in s.world.objs do
		if o.k == "mon" and (not mon or o.lvl < mon.lvl) then
			mon = o
		end
	end
end
local kills0 = s.stats.kills
err = act(s, "march", { target = mon.id, hero = "mascarenhas", troops = { inf1 = 80, art1 = 30, tnk1 = 20 }, type = "attack" })
ok(err == nil, "marcha de ataque enviada: " .. tostring(err))
local m = s.marches[1]
ok(m.travel >= 5 and m.travel <= 30, "viagem entre 5 e 30 s (" .. string.format("%.1f", m.travel) .. ")")
adv(31)
G.tick(s)
ok(#s.reports >= 1, "relatório de batalha")
print("  batalha Nv " .. mon.lvl .. ": " .. s.reports[1].title)
adv(31)
G.tick(s)
ok(#s.marches == 0, "marcha voltou")
if mon.lvl <= 2 then
	ok(s.stats.kills == kills0 + 1, "venceu milícia nível baixo")
end

-- coleta
local node
for _, o in s.world.objs do
	if o.k == "node" and o.res == "food" then
		node = o
		break
	end
end
local food0 = s.res.food
err = act(s, "march", { target = node.id, hero = "mascarenhas", troops = { inf1 = 50 }, type = "gather" })
ok(err == nil, "marcha de coleta")
adv(s.marches[1].travel + 0.5)
G.tick(s)
ok(s.marches[1] and s.marches[1].phase == "gather", "coletando " .. tostring(s.marches[1] and s.marches[1].phase) .. " viagem " .. tostring(s.marches[1] and s.marches[1].travel) .. " n=" .. #s.marches)
adv(400)
G.tick(s)
adv(31)
G.tick(s)
ok(#s.marches == 0 and s.res.food > food0, "coleta trouxe comida")

-- campanha
err = select(1, act(s, "campaign", { path = 1, stage = 1, hero = "mascarenhas" }))
ok(err == nil, "campanha fase 1: " .. tostring(err))
ok((s.camp.prog.p1 or 0) == 1 and (s.gear["trench:head"] or 0) == 1, "1ª vitória da campanha dá peça de Trincheiras")
ok(act(s, "campaign", { path = 1, stage = 3, hero = "mascarenhas" }) ~= nil, "não pula fases")
ok(act(s, "campaign", { path = 2, stage = 1, hero = "mascarenhas" }) ~= nil, "caminho 2 bloqueado no começo")

-- equipamento + conjunto
err = act(s, "equip", { hero = "mascarenhas", slot = "head", set = "trench" })
ok(err == nil and s.heroes[1].gear.head == "trench", "equipar peça")
ok(act(s, "equip", { hero = s.heroes[2] and s.heroes[2].id or "x", slot = "head", set = "trench" }) ~= nil, "peça não pode estar em 2 comandantes")
local hd = s.heroes[1]
local kk = (1 + 0.03 * (hd.lvl - 1)) * (1 + 0.1 * hd.stars)
ok(math.abs(G.heroBonus(hd, "atk_inf") - (0.12 * kk + 0.03)) < 1e-6, "peça soma bônus")
s.gear["trench:body"] = 1
s.gear["trench:feet"] = 1
s.gear["trench:badge"] = 1
act(s, "equip", { hero = "mascarenhas", slot = "body", set = "trench" })
act(s, "equip", { hero = "mascarenhas", slot = "feet", set = "trench" })
act(s, "equip", { hero = "mascarenhas", slot = "badge", set = "trench" })
ok(math.abs(G.heroBonus(hd, "hp_inf") - (0.05 * kk + 0.10)) < 1e-6, "bônus de 4 peças do conjunto")

-- talentos
hd.lvl = 5
ok(G.talentPoints(hd) == 4, "4 pontos de talento no nível 5")
ok(act(s, "talent", { hero = "mascarenhas", branch = "log" }) == nil, "gasta talento")
local lead0 = G.leadership(s, hd)
act(s, "talentReset", { hero = "mascarenhas" })
ok(G.leadership(s, hd) < lead0 and G.talentPoints(hd) == 4, "redefinir talentos")

-- compras com Robux (entregues pelo servidor)
local gems0 = s.gems
G.grantProduct(s, "gems_100", "r1")
ok(s.gems == gems0 + 200, "1ª compra de diamantes em dobro")
G.grantProduct(s, "gems_100", "r1")
ok(s.gems == gems0 + 200, "mesmo recibo não entrega duas vezes")
G.grantProduct(s, "gems_100", "r2")
ok(s.gems == gems0 + 300, "2ª compra normal")
ok(s.vip.pts == 200 + 2 * 100, "VIP por Robux: 80 Robux = 100 pontos")
ok(G.canBuy(s, "hq_2") ~= nil, "oferta do QG 2 só depois de chegar ao nível")
s.res.food, s.res.steel, s.res.oil = 1e6, 1e6, 1e6
act(s, "build", { slot = "hq" })
adv(30)
G.tick(s)
ok(G.castle(s) == 2 and G.canBuy(s, "hq_2") == nil, "oferta do QG 2 liberada")
for _ = 1, 49 do
	adv(3600)
	G.tick(s)
end
ok(G.canBuy(s, "hq_2") == "Oferta expirada", "oferta do QG expira em 48 h")
ok(s.login.streak >= 2, "sequência de login continua em dias seguidos")
-- Lawrence: sequência com exigência de VIP
s.vip.pts = 0
ok(G.canBuy(s, "law_1") ~= nil, "Lawrence exige VIP 1")
s.vip.pts = 200
ok(G.canBuy(s, "law_2") ~= nil, "pacote 2 exige o 1 e VIP 2")
local total = 0
for i = 1, 7 do
	s.vip.pts = math.max(s.vip.pts, Data.VIP_PTS[i + 1])
	ok(G.canBuy(s, "law_" .. i) == nil, "pode comprar Lawrence " .. i)
	G.grantProduct(s, "law_" .. i, "law" .. i)
	total += P.byKey["law_" .. i].robux
end
local law = G.heroData(s, "lawrence")
ok(law ~= nil, "Lawrence liberado")
for _ = 1, 5 do
	G.starUp(s, law)
end
ok(law.stars == 5, "Lawrence chega a ★5 com os 7 pacotes")
print(string.format("  Lawrence completo: %d Robux (≈ US$ %.2f)", total, total / 80 * 0.99))
ok(total >= 11500 and total <= 12500, "Lawrence custa ~US$ 150")
-- oferta VIP
s.vip.pts = Data.VIP_PTS[6]
ok(G.vipLevel(s) == 5 and G.canBuy(s, "vip_5") == nil and G.canBuy(s, "vip_6") ~= nil, "ofertas VIP por nível")
s.vip.pts = Data.VIP_PTS[7]
local mm = G.maxMarches(s)
s.vip.pts = Data.VIP_PTS[6]
ok(mm == G.maxMarches(s) + 1, "VIP 6 dá marcha extra")
ok(act(s, "claimVipChest") == nil and act(s, "claimVipChest") ~= nil, "baú VIP 1x por dia")

-- capturar um Forte com um exército grande
local fort
for _, o in s.world.objs do
	if o.k == "fort" and o.fid == "fortN" then
		fort = o
	end
end
s.troops.inf3, s.troops.art3, s.troops.tnk3 = 3000, 3000, 3000
law.lvl = 30
local lead = G.leadership(s, law)
err = act(s, "march", { target = fort.id, hero = "lawrence", troops = { inf3 = math.floor(lead * 0.4), art3 = math.floor(lead * 0.3), tnk3 = math.floor(lead * 0.3) }, type = "attack" })
ok(err == nil, "marcha contra o forte: " .. tostring(err))
adv(31)
G.tick(s)
ok(fort.owner == "you" and G.terr(s, "atk") > 0, "Forte capturado dá bônus de ataque")
adv(Data.TERRITORY_HOURS * 3600 + 60)
G.tick(s)
ok(fort.owner ~= "you" and G.terr(s, "atk") - G.relicBonus(s, "atk") == 0, "Forte volta a ficar em disputa")

-- ataques de rivais e cessar-fogo
s.b.hq.lvl = 4
s.nextRaid = T - 1
G.tick(s)
ok(#s.incoming == 1, "nação rival ataca a partir do QG 4")
adv(31)
G.tick(s)
ok(#s.incoming == 0, "ataque resolvido")

-- salvar
s._ev = nil
local good, where = jsonSafe(s, "s")
ok(good, "estado salvável no DataStore " .. tostring(where))

-- missões diárias, conquistas e correio
do
	local s2 = G.newState("Diário")
	ok(#s2.mail == 1 and s2.mail[1].rew and G.mailUnread(s2) == 1, "carta de boas-vindas com presente")
	local g0 = s2.gems
	ok(act(s2, "claimMail", { id = s2.mail[1].id }) == nil and s2.gems == g0 + 100, "resgata presente do correio")
	ok(act(s2, "claimMail", { id = s2.mail[1].id }) ~= nil, "não resgata duas vezes")
	act(s2, "collect", { slot = "farm1" })
	ok((s2.daily.prog.collect or 0) == 1, "coletar conta na diária")
	ok(act(s2, "claimDaily", { id = "collect" }) ~= nil, "diária incompleta não resgata")
	for _ = 1, 4 do
		G.track(s2, "collect")
	end
	ok(act(s2, "claimDaily", { id = "collect" }) == nil and G.dailyPts(s2) == 10, "diária resgatada dá pontos")
	ok(act(s2, "claimDaily", { id = "collect" }) ~= nil, "diária não repete")
	ok(act(s2, "claimDailyChest", { i = 1 }) ~= nil, "baú precisa de pontos")
	G.track(s2, "kill", 3)
	act(s2, "claimDaily", { id = "kill" })
	local f0 = s2.res.food
	ok(act(s2, "claimDailyChest", { i = 1 }) == nil and s2.res.food > f0, "baú de 20 pontos abre")
	ok(act(s2, "claimDailyChest", { i = 1 }) ~= nil, "baú não abre duas vezes")
	ok(act(s2, "claimDailyChest", { i = 99 }) == "Inválido", "baú inexistente recusado")
	adv(86400)
	G.tick(s2)
	ok(G.dailyPts(s2) == 0 and next(s2.daily.prog) == nil, "diárias renovam no dia seguinte")
	-- conquistas
	ok(act(s2, "claimAch", { id = "hq" }) ~= nil, "conquista não alcançada")
	s2.b.hq.lvl = 5
	local g1 = s2.gems
	ok(G.achReady(s2) >= 1 and act(s2, "claimAch", { id = "hq" }) == nil and s2.gems == g1 + 30, "conquista do QG 5 dá Diamantes")
	ok(act(s2, "claimAch", { id = "hq" }) ~= nil, "próximo degrau ainda não")
	ok(act(s2, "claimAch", { id = "naoexiste" }) == "Inválido", "conquista inválida")
	-- correio cheio e apagar
	for i = 1, 70 do
		G.mail(s2, "teste " .. i, "x")
	end
	ok(#s2.mail == Data.MAIL_MAX, "correio limitado")
	ok(act(s2, "delMail", { id = s2.mail[1].id }) == nil and #s2.mail == Data.MAIL_MAX - 1, "apaga carta")
	G.mail(s2, "prêmio", "x", { gems = 5 })
	ok(act(s2, "delMail", { id = s2.mail[1].id }) ~= nil, "não apaga carta com prêmio não resgatado")
	act(s2, "claimAllMail", {})
	ok(G.mailUnread(s2) == 0, "resgatar tudo zera o correio")
	s2._ev = nil
	local good2, where2 = jsonSafe(s2, "s2")
	ok(good2, "estado com diário/correio salvável " .. tostring(where2))
end

-- multiplayer: bases de outros jogadores, ataque e caixa de entrada
do
	local A = G.newState("Ana", 1001)
	local Bs = G.newState("Beto", 2002)
	ok(A.world.seed == Data.KINGDOM_SEED and Bs.world.seed == Data.KINGDOM_SEED, "todos no mesmo continente")
	local A2 = G.newState("Ana", 1001)
	ok(A2.world.home.x == A.world.home.x and A2.world.home.y == A.world.home.y, "posição da base depende só da conta")
	-- iniciante protegido
	local cb = G.card(Bs)
	ok(cb.shield > G.now() + 86400, "iniciante tem proteção")
	for _, st in { A, Bs } do
		for _, sl in Data.SLOTS do
			st.b[sl.id] = st.b[sl.id] or { lvl = 0, acc = 0 }
			st.b[sl.id].lvl = math.max(st.b[sl.id].lvl, 6)
		end
	end
	Bs.res.food = 500000
	Bs.troops = { inf1 = 50 }
	A.troops.tnk1 = 3000
	A.troops.inf1 = 3000
	cb = G.card(Bs)
	ok(cb.shield <= G.now() and cb.stash.food > 0, "QG 6 sem escudo e com saque disponível")
	ok(G.setRivals(A, { cb, G.card(A) }) == 1, "rival aparece no mapa (sem você mesmo)")
	local rival
	for _, o in A.world.objs do
		if o.k == "pl" then
			rival = o
		end
	end
	ok(rival and rival.uid == 2002 and rival.name == "Beto", "base do Beto no mapa da Ana")
	local rid = rival.id
	G.setRivals(A, { cb })
	local again
	for _, o in A.world.objs do
		if o.k == "pl" then
			again = o
		end
	end
	ok(again.id == rid, "id do rival estável entre atualizações")
	local hero = A.heroes[1].id
	local lead = G.leadership(A, G.heroData(A, hero))
	local err = G.act(A, "march", { target = rid, hero = hero, troops = { tnk1 = math.floor(lead / 2), inf1 = lead - math.floor(lead / 2) }, type = "attack" })
	ok(err == nil, "ataque PvP enviado " .. tostring(err))
	for _ = 1, 40 do
		adv(1)
		G.tick(A)
	end
	local ev, radarEv
	for _, e in A._out or {} do
		if e.kind == "attacked" then
			ev = e
		elseif e.kind == "plIncoming" then
			radarEv = e
		end
	end
	ok(ev and ev.to == 2002 and radarEv and radarEv.to == 2002 and #A._out == 2, "evento de ataque (e o aviso do radar) gerados para o defensor")
	ok(ev.win == true and (ev.loot.food or 0) > 0, "atacante venceu e saqueou")
	local f0 = Bs.res.food
	G.applyInbox(Bs, ev)
	ok(Bs.res.food < f0 and Bs.reports[1] and Bs.reports[1].title:find("Defesa falhou"), "defensor perde recursos e recebe relatório")
	ok(Bs.res.food >= Data.protectCap(G.lvl(Bs, "depot")), "depósito protege o mínimo")
	-- escudo impede ataque
	Bs.shieldUntil = G.now() + 3600
	G.setRivals(A, { G.card(Bs) })
	ok(G.act(A, "march", { target = rid, hero = A.heroes[1].id, troops = { inf1 = 10 }, type = "attack" }) ~= nil, "escudo bloqueia ataque")
	-- salvar sem rivais nem temporários
	local sc = G.saveCopy(A)
	local hasPl = false
	for _, o in sc.world.objs do
		if o.k == "pl" then
			hasPl = true
		end
	end
	ok(not hasPl and sc._out == nil and sc._rid == nil, "save sem bases de outros jogadores")
	local good3, where3 = jsonSafe(sc, "save")
	ok(good3, "save PvP salvável " .. tostring(where3))
	-- correio entre jogadores
	G.applyInbox(Bs, { kind = "mail", title = "Oi", text = "Teste" })
	ok(Bs.mail[1].title == "Oi", "carta de outro jogador chega")
	G.applyInbox(Bs, "lixo")
	ok(true, "evento inválido ignorado")
	-- migração de mundo antigo para o continente comum
	local old = G.newState("Velho", 3003)
	old.world.seed = 12345
	table.insert(old.marches, { troops = { inf1 = 7 } })
	local inf0 = old.troops.inf1
	G.migrate(old)
	ok(old.world.seed == Data.KINGDOM_SEED and old.troops.inf1 == inf0 + 7 and #old.marches == 0, "mundo antigo migrado e tropas devolvidas")
end

-- alianças reais: ajuda, Fortes da aliança e ataque em grupo
do
	local a = G.newState("Líder", 5005)
	local b = G.newState("Membro", 6006)
	G.setAlliance(a, "ABC")
	G.setAlliance(b, "ABC")
	ok(G.realAlly(a) and not G.npcAlly("ABC") and G.npcAlly(Data.ALLIANCES[1].tag), "aliança real x NPC")
	-- ajuda
	b.b.embassy = { lvl = 3, acc = 0 }
	b.res.food, b.res.steel, b.res.oil = 1e6, 1e6, 1e6
	ok(act(b, "build", { slot = "hq" }) == nil, "membro começa obra")
	ok(act(b, "askHelp", { kind = "build", i = 1 }) == nil, "pede ajuda")
	local q = b.builders[1]
	local end0 = q["end"]
	G.applyInbox(b, { kind = "help", qkind = "build", qi = 1, qstart = q.start, by = "Líder" })
	ok(q["end"] < end0 and q.helps == 1, "ajuda de membro reduz o tempo")
	G.applyInbox(b, { kind = "help", qkind = "build", qi = 1, qstart = q.start + 999, by = "X" })
	ok(q.helps == 1, "ajuda para obra antiga é ignorada")
	adv(5)
	G.tick(b)
	ok(q.helps == 1, "aliança real não recebe ajuda automática de NPC")
	-- Fortes da aliança dão bônus a todos os membros
	local fortId = Data.FORTS[1].id
	G.setForts(b, { [fortId] = { tag = "ABC", garrison = { inf1 = 10 } } })
	ok(G.terr(b, next(Data.FORTS[1].buff)) > 0, "Forte da aliança dá bônus ao membro")
	G.setForts(b, {})
	ok(G.terr(b, next(Data.FORTS[1].buff)) == 0, "Forte perdido tira o bônus")
	-- ataque em grupo
	a.troops = { inf1 = 2000, tnk1 = 2000 }
	b.troops = { inf1 = 2000, art1 = 1000 }
	local ha = G.heroData(a, a.heroes[1].id)
	local la = G.leadership(a, ha)
	ok(G.rallyJoin(a, "r1", a.heroes[1].id, { tnk1 = la }, G.now() + 120) == nil, "líder entra no ataque em grupo")
	ok(G.heroBusy(a, a.heroes[1].id), "comandante fica ocupado")
	ok(G.rallyJoin(a, "r1", a.heroes[1].id, { tnk1 = 1 }, G.now() + 120) ~= nil, "não entra duas vezes")
	ok(G.rallyJoin(b, "r1", b.heroes[1].id, { inf1 = 99999 }, G.now() + 120) ~= nil, "não passa da liderança/tropas")
	local lb = G.leadership(b, G.heroData(b, b.heroes[1].id))
	ok(G.rallyJoin(b, "r1", b.heroes[1].id, { inf1 = lb }, G.now() + 120) == nil, "membro entra")
	local parts = { { uid = 5005, troops = a.rallies.r1.troops }, { uid = 6006, troops = b.rallies.r1.troops } }
	local res = G.rallyResolve(parts, { inf1 = 30 }, {}, ha, {})
	ok(res.win and res.per["5005"] and res.per["6006"], "ataque em grupo vence guarnição fraca")
	local tb0 = b.troops.inf1
	G.applyInbox(b, { kind = "rallyResult", rid = "r1", win = true, target = "Forte", left = res.per["6006"].left, wounded = res.per["6006"].wounded })
	ok(b.rallies.r1 == nil and b.troops.inf1 > tb0, "tropas do membro voltam")
	G.applyInbox(b, { kind = "rallyResult", rid = "r1", win = true, target = "Forte", left = { inf1 = 999999 } })
	ok(b.troops.inf1 <= tb0 + lb, "resultado repetido não cria tropas")
	-- ataque que nunca partiu: tropas voltam sozinhas
	local ta0 = a.troops.tnk1
	adv(200)
	G.tick(a)
	ok(a.rallies.r1 == nil and a.troops.tnk1 == ta0 + la, "ataque expirado devolve tropas")
	-- captura de Forte pela aliança gera evento global
	local fortObj
	for _, o in a.world.objs do
		if o.k == "fort" and not o.capital then
			fortObj = o
		end
	end
	fortObj.troops = { inf1 = 5 }
	for _, sl in Data.SLOTS do
		a.b[sl.id] = a.b[sl.id] or { lvl = 0, acc = 0 }
		a.b[sl.id].lvl = math.max(a.b[sl.id].lvl, 8)
	end
	a.troops.tnk1 = 5000
	local err = act(a, "march", { target = fortObj.id, hero = a.heroes[1].id, troops = { tnk1 = 300 }, type = "attack" })
	ok(err == nil, "ataque ao Forte " .. tostring(err))
	for _ = 1, 40 do
		adv(1)
		if a.marches[1] and a.marches[1].phase == "out" then
			fortObj.troops = { inf1 = 5 } -- guarnição não se refaz no meio do teste
		end
		G.tick(a)
	end
	local ft
	for _, e in a._out or {} do
		if e.kind == "fortTaken" then
			ft = e
		end
	end
	ok(ft and ft.tag == "ABC" and fortObj.ally == "ABC", "Forte tomado pela aliança")
	ok(act(a, "march", { target = fortObj.id, hero = a.heroes[1].id, troops = { tnk1 = 10 }, type = "attack" }) ~= nil, "não ataca Forte da própria aliança")
	local good4, w4 = jsonSafe(G.saveCopy(a), "a")
	ok(good4, "save com aliança salvável " .. tostring(w4))
	ok(act(a, "leaveAlliance", {}) ~= nil, "aliança real sai pelo painel")
end

-- eventos semanais
do
	local e = G.newState("Evento")
	G.tick(e)
	local wk = G.weekNum()
	ok(e.event.wk == wk and e.event.pts == 0, "evento começa zerado")
	ok(G.eventOf(wk) ~= nil and G.eventEnds() > G.now(), "evento da semana e fim")
	-- força cada tipo de evento e confere que pontua
	for i, ev in Data.EVENTS do
		e.event.wk = -1
		-- acha uma semana com este evento
		local w = wk
		while G.eventOf(w).id ~= ev.id do
			w += 1
		end
		local saveNow = G.now
		G.now = function()
			return w * 604800 - 3 * 86400 + 1000
		end
		G.eventReset(e)
		ok(e.event.pts == 0 and G.event(e).id == ev.id, "evento " .. ev.id .. " ativo")
		for key, per in ev.pts do
			G.evAdd(e, key, 10)
		end
		ok(e.event.pts > 0, "evento " .. ev.id .. " pontua")
		G.now = saveNow
	end
	-- baús: pontos suficientes abrem, repetidos não
	e.event.wk = -1
	G.eventReset(e)
	e.event.pts = Data.EVENT_TIERS[2].pts
	local gems0 = e.gems
	ok(act(e, "claimEvent", { i = 1 }) == nil, "abre baú 1 do evento")
	ok(act(e, "claimEvent", { i = 1 }) ~= nil, "baú 1 não abre duas vezes")
	ok(act(e, "claimEvent", { i = 3 }) ~= nil, "baú 3 precisa de pontos")
	ok(G.eventReady(e) == 1, "um baú pronto")
	-- treino pontua na Mobilização; poder ganho pontua no Esforço de Guerra (via tick)
	local mail0 = #e.mail
	adv(604800)
	G.tick(e)
	ok(e.event.wk == G.weekNum() and e.event.last and e.event.last.pts == Data.EVENT_TIERS[2].pts, "semana virou e guardou o resultado")
	ok(#e.mail == mail0 + 1, "baú esquecido chega pelo correio")
	ok(G.eventRankRew(1).gems > G.eventRankRew(50).gems and G.eventRankRew(1000) == nil, "prêmios do ranking")
	local good, w = jsonSafe(G.saveCopy(e), "e")
	ok(good, "evento salvável " .. tostring(w))
	ok(gems0 >= 0, "")
end

-- linha do tempo da batalha (replay)
do
	local r = G.battle({ troops = { inf1 = 2000, tnk1 = 500 }, hero = nil, mods = {} }, { troops = G.monsterTroops(5), mods = {} })
	ok(#r.tl == r.rounds + 1, "uma entrada por rodada mais o início")
	ok(r.tl[1][1] == 2500 and r.tl[#r.tl][1] <= 2500, "começa com o total e só cai")
	local mono = true
	for i = 2, #r.tl do
		if r.tl[i][1] > r.tl[i - 1][1] or r.tl[i][2] > r.tl[i - 1][2] then
			mono = false
		end
	end
	ok(mono, "tropas nunca aumentam no replay")
end

-- espionagem
do
	local A = G.newState("Ana", 1001)
	local Bs = G.newState("Beto", 2002)
	for _, st in { A, Bs } do
		for _, sl in Data.SLOTS do
			st.b[sl.id] = st.b[sl.id] or { lvl = 0, acc = 0 }
			st.b[sl.id].lvl = math.max(st.b[sl.id].lvl, 6)
		end
	end
	Bs.troops = { inf1 = 777 }
	Bs.res.food = 400000
	G.setRivals(A, { G.card(Bs) })
	local rid, monId, aiId
	for _, o in A.world.objs do
		if o.k == "pl" then
			rid = o.id
		elseif o.k == "mon" then
			monId = o.id
		elseif o.k == "ai" then
			aiId = o.id
		end
	end
	ok(act(A, "scout", { target = monId }) ~= nil, "não espiona tropas inimigas soltas")
	A.res.gold = 0
	ok(act(A, "scout", { target = rid }) ~= nil, "espionar custa ouro")
	A.res.gold = 100000
	local gold0 = A.res.gold
	ok(act(A, "scout", { target = rid }) == nil, "envia batedor")
	ok(A.res.gold == gold0 - G.scoutCost(A) and #A.scouts == 1, "cobrou e saiu")
	ok(act(A, "scout", { target = rid }) ~= nil, "não manda dois para o mesmo alvo")
	ok(G.intel(A, rid) == nil, "sem relatório antes de chegar")
	adv(13)
	G.tick(A)
	local it = G.intel(A, rid)
	ok(it and it.troops.inf1 == 777 and it.stash.food > 0, "relatório com tropas e recursos")
	ok(A.reports[1].scout and string.find(A.reports[1].title, "Espionagem") ~= nil, "relatório de espionagem")
	local out = A._out and A._out[#A._out]
	ok(out and out.kind == "scouted" and out.to == 2002, "Beto é avisado")
	G.applyInbox(Bs, out)
	ok(string.find(Bs.reports[1].title, "espionada") ~= nil, "aviso no relatório do Beto")
	adv(13)
	G.tick(A)
	ok(#A.scouts == 0, "batedor voltou")
	ok(act(A, "scout", { target = aiId }) == nil and act(A, "scout", { target = aiId }) ~= nil, "nação rival espionável, uma vez por vez")
	adv(Data.INTEL_TTL + 30)
	G.tick(A)
	ok(G.intel(A, rid) == nil, "relatório expira")
	local good, w = jsonSafe(G.saveCopy(A), "a")
	ok(good, "espionagem salvável " .. tostring(w))
end

-- Academia Militar (quiz diário)
do
	for _, Q in Data.QUIZ do
		ok(#Q.a == 4 and Q.ok >= 1 and Q.ok <= 4 and #Q.q > 10 and #Q.note > 10, "pergunta bem formada: " .. Q.q)
	end
	local seen = {}
	for d = 20000, 20060 do
		local today = G.quizToday(d)
		local uniq = {}
		for _, qi in today do
			uniq[qi] = true
			seen[qi] = true
		end
		local n = 0
		for _ in uniq do
			n += 1
		end
		if n ~= Data.QUIZ_PER_DAY then
			ok(false, "perguntas repetidas no dia " .. d)
		end
	end
	local cover = 0
	for _ in seen do
		cover += 1
	end
	ok(cover >= #Data.QUIZ * 0.9, "o rodízio usa quase todas as perguntas (" .. cover .. ")")
	local s = G.newState("Quiz", 77)
	s.res.gold = 0
	local today = G.quizToday()
	ok(G.quizReady(s) == 1, "quiz disponível")
	ok(act(s, "quiz", { pick = 9 }) ~= nil, "resposta inválida recusada")
	for k = 1, Data.QUIZ_PER_DAY do
		ok(act(s, "quiz", { pick = Data.QUIZ[today[k]].ok }) == nil, "responde " .. k)
	end
	ok(s.quiz.right == Data.QUIZ_PER_DAY and s.res.gold == Data.QUIZ_GOLD * G.castle(s) * Data.QUIZ_PER_DAY, "ouro por acerto")
	ok(s.gems >= Data.QUIZ_BONUS.gems and (s.items.xp1 or 0) >= 1, "bônus por acertar tudo")
	ok(act(s, "quiz", { pick = 1 }) ~= nil, "só uma vez por dia")
	ok((s.daily.prog.quiz or 0) == 1, "conta na missão diária")
	ok(G.quizReady(s) == 0, "sem aviso depois de responder")
	adv(86400)
	ok(G.quizReady(s) == 1 and G.quizState(s).i == 0, "renova no dia seguinte")
	local wrong = Data.QUIZ[G.quizToday()[1]].ok % 4 + 1
	local g0 = s.res.gold
	ok(act(s, "quiz", { pick = wrong }) == nil and s.res.gold == g0 and s.quiz.last.ok == false, "erro não dá ouro")
end

-- composição do exército para o replay 3D
do
	local m = G.armyMix({ inf1 = 100, inf2 = 50, tnk3 = 10, art1 = 0 })
	ok(m.inf == 150 and m.tnk == 10 and m.art == 0 and m.t == 3, "mistura por tipo e maior nível")
	local r = G.battle({ troops = { inf1 = 500, tnk1 = 100 }, mods = {} }, { troops = G.monsterTroops(3), mods = {} })
	ok(r.mix and r.mix[1].inf == 500 and r.mix[1].tnk == 100 and r.mix[2].inf > 0, "batalha devolve a mistura dos dois lados")
end

-- Roleta de Suprimentos
do
	local total = 0
	for _, w in Data.WHEEL do
		total += w.w
		ok(w.w > 0 and type(w.rew) == "table" and w.label ~= nil, "fatia " .. w.label)
		for k in w.rew.items or {} do
			ok(Data.ITEMS[k] ~= nil, "item da roleta existe: " .. k)
		end
	end
	ok(total == 100, "pesos da roleta somam 100 (a chance mostrada é o peso)")
	local odds = G.wheelOdds()
	local sum = 0
	for _, o in odds do
		sum += o
	end
	ok(math.abs(sum - 100) < 1e-6, "chances somam 100%")
	ok(G.wheelPick(0) == 1 and G.wheelPick(0.999999) == #Data.WHEEL, "sorteio cobre as pontas")
	-- frequência observada perto da chance anunciada
	local hits = {}
	local N = 20000
	for k = 1, N do
		local i = G.wheelPick((k - 0.5) / N)
		hits[i] = (hits[i] or 0) + 1
	end
	local fair = true
	for i, o in odds do
		if math.abs((hits[i] or 0) / N * 100 - o) > 0.1 then
			fair = false
		end
	end
	ok(fair, "sorteio segue as chances anunciadas")
	local s = G.newState("Roleta", 78)
	s.gems = 100
	ok(G.wheelReady(s) == 1, "giro grátis disponível")
	local err, res = act(s, "wheel", {})
	ok(err == nil and res and Data.WHEEL[res.i] ~= nil, "giro grátis")
	ok(s.gems >= 100, "giro grátis não cobra")
	ok(act(s, "wheel", {}) ~= nil, "só um giro grátis por dia")
	ok(G.wheelReady(s) == 0, "sem aviso depois do giro grátis")
	local g0 = s.gems
	local e2, r2 = act(s, "wheel", { paid = true })
	ok(e2 == nil and r2 ~= nil, "giro pago")
	local gotGems = (Data.WHEEL[r2.i].rew.gems or 0)
	ok(s.gems == g0 - Data.WHEEL_COST + gotGems, "giro pago custa " .. Data.WHEEL_COST .. " 💎")
	s.gems = 10
	ok(act(s, "wheel", { paid = true }) ~= nil, "sem Diamantes, sem giro")
	s.gems = 99999
	for _ = 2, Data.WHEEL_PAID_MAX do
		act(s, "wheel", { paid = true })
	end
	ok(act(s, "wheel", { paid = true }) ~= nil, "limite de giros extras por dia")
	adv(86400)
	ok(G.wheelReady(s) == 1 and G.wheelState(s).paid == 0, "renova no dia seguinte")
end

-- Passe de Guerra
do
	for lv = 1, Data.PASS_LEVELS do
		for _, paid in { false, true } do
			local r = Data.passReward(lv, paid)
			for k in r.items or {} do
				ok(Data.ITEMS[k] ~= nil, "item do passe existe: " .. k)
			end
			if paid then
				ok((r.gems or 0) > 0, "premium nível " .. lv .. " dá Diamantes")
			end
		end
	end
	local s = G.newState("Passe", 91)
	ok(G.passLevel(s) == 0 and G.passReady(s) == 0, "passe começa no nível 0")
	ok(act(s, "passClaim", { lv = 1 }) ~= nil, "nível não alcançado não resgata")
	G.passXp(s, Data.PASS_XP * 2 + 10)
	ok(G.passLevel(s) == 2 and G.passReady(s) == 2, "XP vira nível (só trilha grátis pronta)")
	local f0 = s.res.food
	ok(act(s, "passClaim", { lv = 1 }) == nil and s.res.food > f0, "resgata grátis do nível 1")
	ok(act(s, "passClaim", { lv = 1 }) ~= nil, "não resgata duas vezes")
	ok(act(s, "passClaim", { lv = 1, paid = true }) ~= nil, "premium exige compra")
	ok(G.canBuy(s, "pass_war") == nil, "pode comprar o premium")
	G.grantProduct(s, "pass_war", "rc-pass-1")
	ok(s.pass.prem and G.canBuy(s, "pass_war") ~= nil, "premium ativo bloqueia nova compra")
	local g0 = s.gems
	local e, r = act(s, "passClaim", { all = true })
	ok(e == nil and r.rew.gems == 100 and s.gems == g0 + 100, "resgatar tudo: premium 1 e 2 + grátis 2")
	ok(G.passReady(s) == 0, "nada pendente")
	s.gems = Data.PASS_LEVEL_GEMS
	ok(act(s, "passBuyLevel", {}) == nil and G.passLevel(s) == 3 and s.gems == 0, "compra nível com Diamantes")
	ok(act(s, "passBuyLevel", {}) ~= nil, "sem Diamantes, sem nível")
	G.passXp(s, 999999)
	ok(G.passLevel(s) == Data.PASS_LEVELS, "XP limitado ao nível máximo")
	s.gems = 9999
	ok(act(s, "passBuyLevel", {}) ~= nil, "não passa do nível máximo")
	-- missão diária dá XP do passe
	local x0 = s.pass.xp
	G.passXp(s, -s.pass.xp)
	s.daily.prog.collect = 99
	ok(act(s, "claimDaily", { id = "collect" }) == nil and s.pass.xp == 10, "missão diária soma XP no passe")
	-- temporada nova zera tudo
	adv(Data.PASS_DAYS * 86400)
	ok(G.passLevel(s) == 0 and not s.pass.prem, "temporada nova recomeça o passe")
	ok(G.passLeft() > 0 and G.passLeft() <= Data.PASS_DAYS * 86400, "tempo restante da temporada")
	ok(G.passName(0) ~= nil and G.passName(7) ~= nil, "temporadas com nome")
	local _ = x0
end

-- Cartão Mensal
do
	local s = G.newState("Cartao", 92)
	ok(G.cardDaysLeft(s) == 0 and not G.cardReady(s), "sem cartão no início")
	ok(act(s, "claimCard", {}) ~= nil, "sem cartão, sem resgate")
	local g0 = s.gems
	G.grantProduct(s, "card_month", "rc-card-1")
	ok(s.gems == g0 + Data.CARD_NOW.gems, "Diamantes na hora")
	ok(G.cardDaysLeft(s) == Data.CARD_DAYS and G.cardReady(s), "30 dias de resgate")
	ok(G.canBuy(s, "card_month") ~= nil, "não renova com muitos dias restantes")
	ok(act(s, "claimCard", {}) == nil and s.gems == g0 + Data.CARD_NOW.gems + Data.CARD_DAILY.gems, "resgate diário")
	ok(act(s, "claimCard", {}) ~= nil and not G.cardReady(s), "um resgate por dia")
	adv(86400)
	ok(G.cardReady(s) and G.cardDaysLeft(s) == Data.CARD_DAYS - 1, "dia seguinte libera")
	adv(86400 * (Data.CARD_DAYS - Data.CARD_RENEW_DAYS - 1))
	ok(G.cardDaysLeft(s) == Data.CARD_RENEW_DAYS and G.canBuy(s, "card_month") == nil, "renova nos últimos dias")
	G.grantProduct(s, "card_month", "rc-card-2")
	ok(G.cardDaysLeft(s) == Data.CARD_RENEW_DAYS + Data.CARD_DAYS, "renovação soma os dias")
	adv(86400 * 40)
	ok(G.cardDaysLeft(s) == 0 and act(s, "claimCard", {}) ~= nil, "cartão expira")
end

-- promoção de tropas
do
	local s = G.newState("Promo", 94)
	s.b.barracks.lvl = 10
	s.troops.inf1 = 500
	s.res.food, s.res.steel, s.res.oil, s.res.gold = 1e7, 1e7, 1e7, 1e7
	local c = G.promoteCost("inf1", "inf2", 10)
	ok(c.food == 500 and c.steel == 400 and c.oil == 200, "custo é a diferença entre os níveis")
	ok(G.promoteTime(s, "inf1", "inf2", 100) < G.trainTime(s, "inf2", 100), "promover é mais rápido que treinar")
	ok(act(s, "promote", { from = "inf2", to = "inf1", n = 5 }) ~= nil, "não rebaixa")
	ok(act(s, "promote", { from = "inf1", to = "art2", n = 5 }) ~= nil, "não muda de tipo")
	local f0 = s.res.food
	ok(act(s, "promote", { from = "inf1", to = "inf3", n = 100 }) == nil, "promove T1 para T3")
	ok(s.troops.inf1 == 400 and s.training.inf.from == "inf1" and s.training.inf.key == "inf3", "tropas saem do exército durante a promoção")
	ok(s.res.food == f0 - (170 - 40) * 100, "paga a diferença de comida")
	ok(act(s, "train", { key = "inf1", n = 1 }) ~= nil, "fila ocupada pela promoção")
	adv(G.promoteTime(s, "inf1", "inf3", 100) + 2)
	G.tick(s)
	ok((s.troops.inf3 or 0) == 100 and s.training.inf == nil, "voltam no nível novo")
	ok(act(s, "promote", { from = "inf1", to = "inf2", n = 9999 }) == nil and s.troops.inf1 == math.max(0, 400 - G.trainCapS(s, "inf")), "limite pela capacidade do prédio")
	local s2 = G.newState("Promo2", 95)
	s2.troops.inf1 = 50
	s2.res.food, s2.res.steel, s2.res.oil = 1e7, 1e7, 1e7
	ok(act(s2, "promote", { from = "inf1", to = "inf2", n = 10 }) ~= nil, "nível bloqueado sem Quartel 5")
end

-- Mercador Itinerante
do
	for _, e in Data.MERCHANT_POOL do
		ok(Data.ITEMS[e.k] ~= nil, "item do mercador existe: " .. e.k)
	end
	local s = G.newState("Merc", 97)
	local d1 = G.merchantDeals(s)
	local d2 = G.merchantDeals(s)
	ok(#d1 == Data.MERCHANT_SLOTS, "6 ofertas")
	local same, uniq, cheaper = true, true, true
	local seen = {}
	for i, d in d1 do
		same = same and d.k == d2[i].k and d.price == d2[i].price
		uniq = uniq and not seen[d.k]
		seen[d.k] = true
		local full = Data.ITEMS[d.k].price * d.n * (d.cur == "gold" and Data.MERCHANT_GOLD_PER_GEM or 1)
		cheaper = cheaper and d.price < full and d.price > 0
		if Data.MERCHANT_POOL then
			for _, e in Data.MERCHANT_POOL do
				if e.k == d.k and e.gems then
					ok(d.cur == "gems", "item raro só por Diamantes: " .. d.k)
				end
			end
		end
	end
	ok(same, "ofertas são as mesmas a cada consulta (servidor e cliente)")
	ok(uniq, "sem item repetido")
	ok(cheaper, "toda oferta tem desconto")
	s.gems, s.res.gold = 99999, 999999
	local d = d1[1]
	local before = s.items[d.k] or 0
	ok(act(s, "merchantBuy", { i = 1 }) == nil and s.items[d.k] == before + d.n, "compra a oferta")
	ok(act(s, "merchantBuy", { i = 1 }) ~= nil, "uma vez por oferta")
	ok(act(s, "merchantBuy", { i = 9 }) ~= nil, "oferta inválida")
	local g0 = s.gems
	ok(act(s, "merchantRefresh", {}) == nil and s.gems == g0 - Data.MERCHANT_REFRESH_GEMS, "renovar custa Diamantes")
	ok(act(s, "merchantBuy", { i = 1 }) == nil, "renovação libera compras de novo")
	local diff = false
	for i, x in G.merchantDeals(s) do
		diff = diff or x.k ~= d1[i].k or x.n ~= d1[i].n
	end
	ok(diff, "renovação traz ofertas novas")
	act(s, "merchantRefresh", {})
	act(s, "merchantRefresh", {})
	ok(act(s, "merchantRefresh", {}) ~= nil and G.merchantRefreshLeft(s) == 0, "limite de renovações por dia")
	adv(86400)
	ok(G.merchantRefreshLeft(s) == Data.MERCHANT_REFRESH_MAX and next(s.merchant.bought) == nil, "dia novo, mercador novo")
	s.gems, s.res.gold = 0, 0
	ok(act(s, "merchantBuy", { i = 2 }) ~= nil, "sem dinheiro, sem compra")
end

-- decorações da base
do
	local total = 0
	for _, d in Data.DECOR do
		ok((d.gems or 0) > 0 or (d.cost and d.cost.gold), "decoração tem preço: " .. d.id)
		total += 1
	end
	ok(total >= #Data.DECOR_SPOTS, "catálogo cobre os espaços")
	local s = G.newState("Decor", 96)
	s.res.gold, s.gems = 4000, 100
	local p0 = G.power(s)
	ok(act(s, "decorBuy", { id = "flags" }) == nil and s.res.gold == 1000, "compra com ouro")
	ok(s.decor.spots["1"] == "flags", "vai para o primeiro espaço livre")
	ok(G.power(s) == p0 + Data.DECOR_BY_ID.flags.power, "decoração colocada soma poder")
	ok(act(s, "decorBuy", { id = "flags" }) ~= nil, "não compra duas vezes")
	ok(act(s, "decorBuy", { id = "arch" }) ~= nil, "sem Diamantes")
	ok(act(s, "decorBuy", { id = "garden" }) ~= nil, "sem ouro")
	s.gems = 2000
	ok(act(s, "decorBuy", { id = "arch" }) == nil and s.gems == 800 and s.decor.spots["2"] == "arch", "compra com Diamantes")
	ok(act(s, "decorPlace", { spot = 5, id = "flags" }) == nil and s.decor.spots["5"] == "flags" and s.decor.spots["1"] == nil, "muda de lugar")
	ok(act(s, "decorPlace", { spot = 3, id = "tankmon" }) ~= nil, "não coloca o que não tem")
	ok(act(s, "decorPlace", { spot = 99, id = "flags" }) ~= nil, "espaço inválido")
	ok(act(s, "decorPlace", { spot = 5 }) == nil and s.decor.spots["5"] == nil, "guarda a decoração")
	ok(G.power(s) == p0 + Data.DECOR_BY_ID.arch.power, "guardada não soma poder")
end

-- resgates devolvem a recompensa (para a janela de recompensas)
do
	local s = G.newState("Premios", 93)
	s.login.gift = true
	local e, r = act(s, "claimLogin", {})
	ok(e == nil and r and r.rew and r.rew.food > 0, "login devolve a recompensa")
	s.mail = {}
	G.mail(s, "Teste", "corpo", { gems = 5 })
	G.mail(s, "Teste 2", "corpo", { gems = 7, items = { sp5 = 1 } })
	local e2, r2 = act(s, "claimAllMail", {})
	ok(e2 == nil and r2 and r2.rew.gems == 12 and r2.rew.items.sp5 == 1, "correio soma tudo que foi resgatado")
	local sum = G.addRew({ gems = 1 }, { gems = 2, items = { token = 1 } })
	ok(sum.gems == 3 and sum.items.token == 1, "soma de recompensas")
end

-- Arena de Guerra
do
	local st = G.newState("Arena", 4242)
	local ar = G.arenaCheck(st)
	ok(ar.tickets == Data.ARENA_TICKETS and ar.pts == Data.ARENA_START, "arena começa com 5 lutas e 1000 pontos")
	local opp = G.arenaOpps(st)
	ok(#opp == 3 and opp[1].diff == 1 and opp[3].diff == 3, "3 adversários: fácil, médio, difícil")
	ok(G.arenaOpps(st) == opp, "adversários ficam guardados até lutar")
	ok(G.arenaPower(opp[3]) > G.arenaPower(opp[1]), "difícil é mais forte que fácil")
	local hid = st.heroes[1].id
	ok(G.act(st, "arenaFight", { i = 4, hero = hid }) ~= nil, "índice inválido recusado")
	ok(G.act(st, "arenaFight", { i = 1, hero = "ninguem" }) ~= nil, "comandante inexistente recusado")
	local pts0 = ar.pts
	local err, res = G.act(st, "arenaFight", { i = 1, hero = hid })
	ok(err == nil and res and res.tl ~= nil and res.foe == opp[1].name, "luta na arena devolve replay")
	ok(ar.pts == math.max(0, pts0 + res.delta) and ar.tickets == Data.ARENA_TICKETS - 1, "pontos e lutas atualizados")
	ok((res.win and res.delta > 0) or (not res.win and res.delta < 0), "vitória soma, derrota tira")
	ok(G.arenaOpps(st) ~= opp, "adversários novos depois da luta")
	ok(#ar.log == 1, "histórico registrado")
	-- lutas acabam
	ar.tickets = 0
	ok(G.act(st, "arenaFight", { i = 2, hero = hid }) ~= nil, "sem lutas: recusado")
	st.gems = 1000
	ok(G.act(st, "arenaBuy", {}) == nil and ar.tickets == 1 and st.gems == 1000 - Data.ARENA_BUY_GEMS, "compra luta extra")
	for _ = 1, Data.ARENA_BUY_MAX - 1 do
		G.act(st, "arenaBuy", {})
	end
	ok(G.act(st, "arenaBuy", {}) ~= nil, "limite de lutas extras")
	local seed = ar.seed
	ok(G.act(st, "arenaRefresh", {}) == nil and ar.seed == seed + 1, "trocar adversários custa diamantes")
	-- ligas
	ok(Data.league(0) == 1 and Data.league(1100) == 2 and Data.league(2500) == #Data.LEAGUES, "ligas por pontos")
	-- virada da semana: prêmio da melhor liga e pontos pela metade
	ar.best = 1500
	ar.pts = 1400
	ar.week -= 1
	G.arenaCheck(st)
	ok(ar.pending == Data.league(1500) and ar.pts == 1200 and ar.wins == 0, "temporada nova: prêmio pendente e pontos pela metade")
	local g0 = st.gems
	local e2, r2 = G.act(st, "arenaClaim", {})
	ok(e2 == nil and r2.rew and st.gems == g0 + Data.LEAGUES[Data.league(1500)].season.gems, "resgata prêmio da temporada")
	ok(G.act(st, "arenaClaim", {}) ~= nil, "não resgata duas vezes")
	-- dia novo devolve as lutas
	ar.tickets = 0
	ar.day -= 1
	G.arenaCheck(st)
	ok(ar.tickets == Data.ARENA_TICKETS and ar.bought == 0, "dia novo: 5 lutas de novo")
end

-- Arena com jogadores reais (lista do servidor) e aviso ao defensor
do
	local me = G.newState("Desafiante", 777)
	local rival = G.newState("Rival", 888)
	for _, st in { me, rival } do
		st.b.hq.lvl = 5
	end
	local card = G.card(rival)
	ok(type(card.ar) == "table" and card.ar.hero ~= nil and next(card.ar.troops) ~= nil, "cartão público leva a defesa da Arena")
	me._arenaPool = { card, { uid = 999, name = "Quebrado", ar = { troops = { xyz9 = 5 }, hero = "nada" } } }
	G.arenaCheck(me)
	me.arena.seed += 1
	local opps = G.arenaOpps(me)
	me._arenaPool = nil
	local real
	for _, o in opps do
		if o.real then
			real = o
		end
	end
	ok(real ~= nil and real.uid == 888 and real.name == "Rival", "jogador real entra como adversário (cartão inválido ignorado)")
	ok(#opps == 3, "continua com 3 adversários")
	local idx = table.find(opps, real)
	local err, res = G.act(me, "arenaFight", { i = idx, hero = me.heroes[1].id })
	ok(err == nil and res ~= nil, "luta contra jogador real")
	local evt = me._out and me._out[#me._out]
	ok(evt and evt.kind == "arenaDef" and evt.to == 888, "defensor recebe aviso")
	local nRep = #rival.reports
	G.applyInbox(rival, evt)
	ok(#rival.reports == nRep + 1 and rival.arena.pts == Data.ARENA_START, "defensor ganha relatório e não perde pontos")
	ok(G.card(G.newState("Novato", 5)).ar == false, "QG baixo: sem defesa de Arena")
	-- conquistas da Arena
	me.stats.arenaWins = 10
	ok(G.achValue(me, "arenaWins") == 10, "conquista conta vitórias na Arena")
	me.arena.best = 1300
	ok(G.achValue(me, "league") == Data.league(1300), "conquista de liga usa a melhor liga")
	me.arena.best = 1000
	me.stats.league = 3
	ok(G.achValue(me, "league") == 3, "conquista de liga não cai na temporada nova")
end

-- Tecnologia da Aliança: doações, críticos, níveis, bônus e Loja de Honra
do
	local st = G.newState("Doador", 31337)
	ok(select(1, G.donatePay(st, 0.5)) ~= nil, "sem aliança de jogadores: não doa")
	st.alliance = "ZQX"
	st.res.food, st.res.steel = 1e6, 1e6
	local food0 = st.res.food
	local err, r = G.donatePay(st, 0.5)
	ok(err == nil and r.mult == 1 and r.pts == Data.ALLY_DON_PTS and st.honor == Data.ALLY_DON_PTS / 10, "doação normal: pontos e Honra")
	ok(st.res.food == food0 - Data.allyDonateCost(G.castle(st)).food, "doação cobra recursos")
	local _, r5 = G.donatePay(st, 0.01)
	ok(r5.mult == 5 and r5.pts == Data.ALLY_DON_PTS * 5, "crítico ×5 (2%)")
	local _, r2 = G.donatePay(st, 0.05)
	ok(r2.mult == 2, "crítico ×2 (10%)")
	local h = st.honor
	G.donateRefund(st, r2)
	ok(st.honor == h - r2.honor and G.donateLeft(st) == Data.ALLY_DON_MAX - 2, "reembolso se a aliança não recebeu")
	st.allyDon.n = Data.ALLY_DON_MAX
	ok(select(1, G.donatePay(st, 0.5)) ~= nil, "limite diário de doações")
	st.allyDon.day -= 1
	ok(G.donateLeft(st) == Data.ALLY_DON_MAX, "dia novo: doações de volta")
	-- documento: pontos sobem de nível
	local tech = {}
	local b0, a0 = G.techAdd(tech, "build", Data.allyTechNeed(0) + Data.allyTechNeed(1) + 5)
	ok(b0 == 0 and a0 == 2 and tech.build.pts == 5, "pontos sobram para o próximo nível")
	tech.atk = { lvl = Data.ALLY_TECH_BY_ID.atk.max, pts = 0 }
	local b1, a1 = G.techAdd(tech, "atk", 999)
	ok(b1 == a1 and tech.atk.pts == 0, "nível máximo não passa")
	-- bônus valem para o membro
	local speed0 = G.buildSpeed(st)
	G.setAllyTech(st, tech)
	ok(math.abs(G.buildSpeed(st) - speed0 - 2 * Data.ALLY_TECH_BY_ID.build.per) < 1e-9, "tecnologia acelera a construção")
	ok(G.allyTechBonus(st, "atk") > 0, "tecnologia dá ataque")
	G.setAllyTech(st, { build = { lvl = 99 }, hack = { lvl = 5 } })
	ok(st.allyTech.build == Data.ALLY_TECH_BY_ID.build.max and st.allyTech.hack == nil, "níveis inválidos são limpos")
	G.setAlliance(st, false)
	ok(next(st.allyTech) == nil and G.allyTechBonus(st, "build") == 0, "sair da aliança tira o bônus")
	-- Loja de Honra
	st.honor = 100
	ok(G.act(st, "honorBuy", { i = 1 }) == nil and st.honor == 100 - Data.HONOR_SHOP[1].cost and (st.items[Data.HONOR_SHOP[1].k] or 0) >= 1, "compra na Loja de Honra")
	ok(G.act(st, "honorBuy", { i = #Data.HONOR_SHOP }) ~= nil, "Honra insuficiente")
	ok(G.act(st, "honorBuy", { i = 99 }) ~= nil, "item inválido")
end

-- aprimorar encaixes de equipamento
do
	local st = G.newState("Ferreiro", 4040)
	local hd = st.heroes[1]
	st.gear["trench:head"] = 1
	G.act(st, "equip", { hero = hd.id, slot = "head", set = "trench" })
	local b0 = G.heroBonus(hd, "atk_inf")
	st.res.steel, st.res.gold = 1e6, 1e6
	local err, res = G.act(st, "gearUp", { hero = hd.id, slot = "head" })
	ok(err == nil and res.lvl == 1 and hd.gearLv.head == 1, "encaixe aprimorado para +1")
	ok(math.abs(G.heroBonus(hd, "atk_inf") - b0 - Data.SETS.trench.piece.atk_inf * Data.GEAR_UP_BONUS) < 1e-9, "bônus da peça sobe 20%")
	for _ = 2, Data.GEAR_UP_MAX do
		G.act(st, "gearUp", { hero = hd.id, slot = "head" })
	end
	ok(hd.gearLv.head == Data.GEAR_UP_MAX and G.act(st, "gearUp", { hero = hd.id, slot = "head" }) ~= nil, "máximo +5")
	ok(G.act(st, "gearUp", { hero = hd.id, slot = "nariz" }) ~= nil, "encaixe inválido")
	st.res.steel = 0
	ok(G.act(st, "gearUp", { hero = hd.id, slot = "body" }) ~= nil, "sem recursos: recusado")
	hd.gearLv.feet = 999
	st.gear["trench:feet"] = 1
	G.act(st, "equip", { hero = hd.id, slot = "feet", set = "trench" })
	ok(G.heroBonus(hd, "atk_inf") < 1, "nível adulterado é limitado")
end

-- Nações
do
	local st = G.newState("Patriota", 1822)
	ok(st.nation == false and G.nationBonus(st, "gather") == 0, "começa sem nação")
	local g0 = st.gems
	local med0 = st.heroes[1].medals
	local err, res = G.act(st, "nationSet", { id = "br" })
	ok(err == nil and res.first and st.nation == "br" and st.gems == g0, "primeira escolha é grátis")
	ok(res.medals == Data.NATION_GIFT_MEDALS and st.heroes[1].medals == med0 + Data.NATION_GIFT_MEDALS, "já tinha o comandante: ganha insígnias")
	ok(G.nationBonus(st, "gather") == Data.NATION_BY_ID.br.bonus.gather, "bônus de coleta do Brasil")
	ok(G.act(st, "nationSet", { id = "br" }) ~= nil, "mesma nação: recusado")
	st.gems = 0
	ok(G.act(st, "nationSet", { id = "us" }) ~= nil and st.nation == "br", "trocar sem Diamantes: recusado")
	st.gems = Data.NATION_CHANGE_GEMS
	local n0 = #st.heroes
	local e2, r2 = G.act(st, "nationSet", { id = "us" })
	ok(e2 == nil and not r2.first and st.gems == 0 and #st.heroes == n0, "troca custa Diamantes e não dá presente")
	local sp0 = G.buildSpeed(st)
	ok(G.nationBonus(st, "build") == 0.05 and sp0 >= 1.05, "bônus de construção dos EUA")
	ok(G.act(st, "nationSet", { id = "xx" }) ~= nil, "nação inválida")
	local st2 = G.newState("Novo", 1917)
	local _, r3 = G.act(st2, "nationSet", { id = "su" })
	ok(r3.hero == "konev" and G.heroData(st2, "konev") ~= nil, "ganha o comandante da nação")
	ok(math.abs(G.nationBonus(st2, "hp") + Data.NATION_BY_ID.su.malus.hp) < 1e-9, "desvantagem da URSS tira vida")
	ok(math.abs(G.nationBonus(st, "march") + Data.NATION_BY_ID.us.malus.march) < 1e-9, "desvantagem dos EUA tira marcha")
	-- toda nação tem vantagem, desvantagem com texto e motivo, e um comandante que existe
	for _, na in Data.NATIONS do
		local nm = 0
		for k, v in na.malus or {} do
			nm += 1
			ok(v > 0 and v <= 0.1 and (na.bonus[k] == nil), na.id .. ": desvantagem pequena e em outro atributo (" .. k .. ")")
		end
		ok(nm >= 1 and type(na.bad) == "string" and na.bad ~= "" and type(na.why) == "string" and na.why ~= "", na.id .. ": tem desvantagem explicada")
		ok(Data.heroById(na.hero) ~= nil and next(Data.heroById(na.hero).bonus) ~= nil, na.id .. ": comandante com bônus próprio")
	end
end

-- relatório histórico em todas as fases da campanha
do
	local all = true
	for _, path in Data.CAMPAIGN do
		local info = Data.CAMP_INFO[path.id]
		if not info or #info ~= #path.stages then
			all = false
		else
			for _, it in info do
				if type(it.y) ~= "string" or #it.x < 40 then
					all = false
				end
			end
		end
	end
	ok(all, "toda fase da campanha tem relatório histórico")
end
-- Transferência de Base
do
	local st = G.newState("Nomade", 1917)
	local h0 = { x = st.world.home.x, y = st.world.home.y }
	-- acha um lugar livre perto da base
	local tx, ty
	for d = 6, 30 do
		for _, v in { { d, 0 }, { -d, 0 }, { 0, d }, { 0, -d }, { d, d }, { -d, -d } } do
			if not tx and G.relocateCheck(st, h0.x + v[1], h0.y + v[2]) == nil then
				tx, ty = h0.x + v[1], h0.y + v[2]
			end
		end
	end
	ok(tx ~= nil, "existe lugar livre para a base")
	ok(G.relocateCheck(st, h0.x, h0.y) ~= nil, "não muda para o mesmo lugar")
	ok(G.relocateCheck(st, 0, 0) ~= nil, "fora do mapa: recusado")
	local fort
	for _, o in st.world.objs do
		if o.k == "fort" then
			fort = o
		end
	end
	ok(G.relocateCheck(st, fort.x, fort.y) ~= nil, "em cima de um Forte: recusado")
	-- primeira transferência grátis com QG baixo
	ok(G.relocateCost(st) == "free", "primeira transferência grátis")
	local g0 = st.gems
	local err, res = G.act(st, "relocate", { x = tx, y = ty })
	ok(err == nil and res.how == "free" and st.world.home.x == tx and st.world.home.y == ty and st.gems == g0, "base transferida de graça")
	-- depois: item, e sem item, diamantes
	st.items.tp = 1
	ok(G.relocateCost(st) == "item", "segunda usa o item")
	local back = G.act(st, "relocate", { x = h0.x, y = h0.y })
	ok(back == nil and st.items.tp == 0 and st.world.home.x == h0.x, "transferência com item")
	st.gems = Data.TP_GEMS - 1
	ok(G.relocateCost(st) == "gems" and G.act(st, "relocate", { x = tx, y = ty }) ~= nil, "sem diamantes: recusado")
	st.gems = Data.TP_GEMS
	ok(G.act(st, "relocate", { x = tx, y = ty }) == nil and st.gems == 0, "transferência com diamantes")
	-- com marcha fora não pode
	table.insert(st.marches, { id = 999 })
	ok(G.relocateCheck(st, h0.x, h0.y) ~= nil, "marcha fora: espere voltar")
	table.remove(st.marches)
end
-- Corrida Espacial
do
	local st = G.newState("Cosmos", 1957)
	ok(G.spaceBonus(st, "prod") == 0, "sem lançamentos: sem bônus")
	st.b.hq.lvl = 7
	ok(G.spaceCheck(st) ~= nil and G.act(st, "spaceLaunch") ~= nil, "Sputnik precisa do QG 8")
	st.b.hq.lvl = 8
	st.res.steel, st.res.oil, st.res.gold = 0, 0, 0
	ok(G.act(st, "spaceLaunch") ~= nil, "sem recursos: sem lançamento")
	local c = Data.SPACE[1].cost
	st.res.steel, st.res.oil, st.res.gold = c.steel, c.oil, c.gold
	local p0, g0 = G.terr(st, "prod"), st.gems
	st._ev = {}
	local err = G.act(st, "spaceLaunch")
	ok(err == nil and st.space.stage == 1 and st.res.steel == 0 and st.gems - g0 == Data.SPACE[1].gems, "lança o Sputnik")
	ok(math.abs(G.terr(st, "prod") - p0 - 0.02) < 1e-9, "Sputnik: +2% produção")
	local fx
	for _, e in st._ev do
		if e.fx and e.fx.t == "launch" then
			fx = e.fx
		end
	end
	ok(fx and fx.i == 1, "lançamento pede a animação do foguete")
	st._ev = nil
	ok(G.act(st, "spaceLaunch") ~= nil, "Explorer 1 precisa do QG 10")
	-- todos os marcos
	st.b.hq.lvl = 25
	for i = 2, #Data.SPACE do
		for k, v in Data.SPACE[i].cost do
			st.res[k] = v
		end
		G.act(st, "spaceLaunch")
	end
	ok(st.space.stage == #Data.SPACE and G.spaceCheck(st) ~= nil, "programa espacial completo")
	ok(math.abs(G.spaceBonus(st, "prod") - 0.05) < 1e-9, "bônus somados")
	ok(st.stats.space == #Data.SPACE, "conquista conta os lançamentos")
end
-- fatos de cada comandante
do
	local all = true
	for _, h in Data.HEROES do
		local f = Data.HERO_FACTS[h.id]
		if not f or #f ~= 3 then
			all = false
			print("  sem fatos: " .. h.id)
		end
	end
	ok(all, "todo comandante tem 3 fatos históricos")
end
-- Datas Históricas
do
	local realNow = G.now
	local function at(y, m, d)
		local t = os.time({ year = y, month = m, day = d, hour = 12 })
		G.now = function()
			return t
		end
	end
	at(2027, 6, 5)
	ok(G.histToday() == nil and G.histBonus("march") == 0, "dia comum: sem data histórica")
	local nx, k = G.histNext()
	ok(nx and nx.name == "Dia D" and k == 1, "próxima data: Dia D amanhã")
	at(2027, 6, 6)
	local st = G.newState("Normandia", 1944)
	ok(G.histToday().name == "Dia D" and math.abs(G.histBonus("march") - 0.15) < 1e-9, "Dia D: +15% marcha")
	ok(G.histReady(st) == 1, "presente do dia pronto")
	local g0 = st.gems
	ok(G.act(st, "histGift") == nil and st.gems - g0 == 50, "pega o presente")
	ok(G.act(st, "histGift") ~= nil and G.histReady(st) == 0, "um presente por data")
	at(2027, 6, 7)
	ok(G.act(st, "histGift") ~= nil, "fora da data: sem presente")
	G.now = realNow
end
-- Comboios do Atlântico
do
	local realNow = G.now
	local t = 3000000
	G.now = function()
		return t
	end
	local st = G.newState("Atlantico", 1942)
	st.b.hq.lvl = 4
	ok(G.act(st, "convoySend", { ship = 1, route = "halifax" }) ~= nil and G.convoyReady(st) == 0, "porto fechado antes do QG 5")
	st.b.hq.lvl = 6
	ok(G.convoyReady(st) == 3, "três navios livres")
	ok(G.act(st, "convoySend", { ship = 4, route = "halifax" }) ~= nil, "navio inválido")
	ok(G.act(st, "convoySend", { ship = 1, route = "lua" }) ~= nil, "rota inválida")
	st.res.oil = 10
	ok(G.act(st, "convoySend", { ship = 1, route = "halifax", escort = true }) ~= nil, "escolta precisa de petróleo")
	st._ev = {}
	ok(G.act(st, "convoySend", { ship = 1, route = "halifax" }) == nil and G.convoyState(st, 1) == "sea", "navio zarpa")
	local fx
	for _, e in st._ev do
		if e.fx and e.fx.t == "convoy" then
			fx = e.fx
		end
	end
	ok(fx and fx.ship == 1, "partida pede a animação do navio")
	ok(G.act(st, "convoySend", { ship = 1, route = "halifax" }) ~= nil, "navio no mar não zarpa de novo")
	ok(G.act(st, "convoyClaim", { ship = 1 }) ~= nil, "não descarrega antes de voltar")
	t += 60 * 60
	ok(G.convoyState(st, 1) == "back", "navio voltou depois de 1 h")
	local food0 = st.res.food
	local err, res = G.act(st, "convoyClaim", { ship = 1 })
	local full = G.convoyCargo(st, G.convoyRoute("halifax")).food
	ok(err == nil and (st.res.food - food0 == full or st.res.food - food0 == math.floor(full * (1 - Data.CONVOY_LOSS))), "descarrega a carga (inteira ou meia)")
	ok(res.hit == (st.res.food - food0 < full), "ataque de U-boat corta a carga")
	ok(G.convoyState(st, 1) == "idle" and st.stats.convoys == 1, "navio livre de novo e conquista contada")
	-- escolta corta o risco pela metade
	local r = G.convoyRoute("murmansk")
	ok(G.convoyRisk(r, true) == r.risk / 2, "escolta: metade do risco")
	st.res.oil = 1e6
	local oil0 = st.res.oil
	G.act(st, "convoySend", { ship = 2, route = "murmansk", escort = true })
	ok(oil0 - st.res.oil == Data.CONVOY_ESCORT_OIL * 6, "escolta cobra petróleo")
	-- estatística das perdas bate com a chance mostrada
	local hits, N = 0, 4000
	for _ = 1, N do
		st.convoy.ships[3] = { route = "halifax", start = 0, done = 0, esc = false }
		local e3, r2 = G.act(st, "convoyClaim", { ship = 3 })
		if e3 == nil and r2.hit then
			hits += 1
		end
	end
	ok(math.abs(hits / N - 0.2) < 0.03, "ataques perto de 20% no Atlântico Norte (" .. hits / N .. ")")
	G.now = realNow
end
-- Vilarejos do mapa-múndi
do
	local realNow = G.now
	local t = 4000000
	G.now = function()
		return t
	end
	local st = G.newState("Libertador", 1944)
	local all = G.villages(st.world.seed)
	ok(#all == #Data.VILLAGES, "todos os vilarejos cabem no mapa (" .. #all .. ")")
	local minN = 999
	for sd = 1, 25 do
		minN = math.min(minN, #G.villages(sd * 7919))
	end
	ok(minN == #Data.VILLAGES, "vilarejos cabem longe da água em várias sementes (mín " .. minN .. ")")
	local same = G.villages(st.world.seed)
	ok(same == all, "posições guardadas por semente")
	local okTiles = true
	for i, v in all do
		if not G.walkable(st.world.seed, v.x, v.y) or v.id ~= i then
			okTiles = false
		end
		for j = i + 1, #all do
			if math.abs(all[j].x - v.x) + math.abs(all[j].y - v.y) < 8 then
				okTiles = false
			end
		end
		for _, o in st.world.objs do
			if math.abs(o.x - v.x) < 2 and math.abs(o.y - v.y) < 2 and o.k ~= "fort" then
				okTiles = false
			end
		end
	end
	ok(okTiles, "vilarejos em terra firme, espaçados e sem objetos em cima")
	local list = G.villageList(st)
	local v = list[1]
	st.b.hq.lvl = 3
	ok(G.act(st, "villageScout", { id = v.id }) ~= nil, "vilarejos fechados antes do QG 4")
	st.b.hq.lvl = 5
	ok(G.act(st, "villageScout", { id = 0 }) ~= nil and G.act(st, "villageScout", { id = "x" }) ~= nil, "id inválido")
	st.res.oil = 10
	ok(G.act(st, "villageScout", { id = v.id }) ~= nil, "voo precisa de petróleo")
	st.res.oil = 1e6
	st._ev = {}
	local err, res = G.act(st, "villageScout", { id = v.id })
	ok(err == nil and res.travel == G.villageTravel(st, v) and st.vil.trip, "avião decola")
	ok(1e6 - st.res.oil == Data.VIL_OIL * 5, "cobra petróleo pelo nível do QG")
	ok(G.act(st, "villageScout", { id = list[2].id }) ~= nil, "um voo por vez")
	ok(not G.villageFreed(st, v.id), "ainda não libertado")
	ok(G.act(st, "villageTribute") ~= nil, "sem vilarejo, sem tributo")
	t += res.travel
	st._ev = {}
	G.tick(st)
	local fx
	for _, e in st._ev do
		if e.fx and e.fx.t == "village" then
			fx = e.fx
		end
	end
	ok(G.villageFreed(st, v.id) and st.stats.villages == 1 and G.villageCount(st) == 1, "chegou: vilarejo libertado")
	ok(fx and fx.id == v.id, "libertação pede a animação da bandeira")
	ok(st.vil.trip and G.act(st, "villageScout", { id = list[2].id }) ~= nil, "espera o avião voltar")
	t += res.travel
	G.tick(st)
	ok(st.vil.trip == false, "avião voltou")
	ok(G.act(st, "villageScout", { id = v.id }) ~= nil, "não liberta duas vezes")
	ok(G.villageTributeReady(st), "tributo pronto")
	local g0 = st.res.gold
	local e2, r2 = G.act(st, "villageTribute")
	ok(e2 == nil and r2.rew.gold == Data.VIL_TRIBUTE.gold * 5 and st.res.gold - g0 >= r2.rew.gold * 0.99, "tributo pelo nível do QG")
	ok(G.act(st, "villageTribute") ~= nil and not G.villageTributeReady(st), "um tributo por dia")
	t += 86400
	ok(G.villageTributeReady(st), "tributo volta no dia seguinte")
	-- vilarejo colado na base não aparece
	st.world.home = { x = all[2].x + 1, y = all[2].y }
	ok(G.villageById(st, all[2].id) == nil, "vilarejo encostado na base fica fora")
	local tot = 0
	for _, gl in Data.VIL_LOOT do
		tot += gl.w
	end
	ok(tot == 100, "chances do saque somam 100%")
	G.now = realNow
end
-- Campo de Tiro de Artilharia
do
	local realNow = G.now
	local t = 5000000
	G.now = function()
		return t
	end
	local st = G.newState("Artilheiro", 1916)
	st.b.hq.lvl = 1
	ok(G.act(st, "rangeFire", { angle = 45, power = 30 }) ~= nil, "campo fechado antes do QG 2")
	st.b.hq.lvl = 4
	ok(G.rangeReady(st) == 3, "três tiros por dia")
	ok(G.act(st, "rangeFire", { angle = 10, power = 30 }) ~= nil and G.act(st, "rangeFire", { angle = 45, power = 99 }) ~= nil, "ângulo e carga validados")
	ok(G.act(st, "rangeFire", { angle = 45.5, power = 30 }) ~= nil, "só números inteiros")
	-- física: sem vento, 45° e 30 m/s caem em v²/g
	local x0 = G.rangeImpact(45, 30, 0)
	ok(math.abs(x0 - 30 * 30 / Data.RANGE_G) < 0.1, "alcance sem vento = v²/g (" .. x0 .. ")")
	ok(G.rangeImpact(45, 30, 1) > x0 and G.rangeImpact(45, 30, -1) < x0, "vento a favor alonga, contra encurta")
	local d1, w1 = G.rangeTarget(st, 1)
	local d1b, w1b = G.rangeTarget(st, 1)
	ok(d1 == d1b and w1 == w1b and d1 >= Data.RANGE_DIST[1] and d1 <= Data.RANGE_DIST[2] and math.abs(w1) <= Data.RANGE_WIND, "alvo do dia fixo e dentro dos limites")
	-- melhor tiro possível (busca) sempre acerta na mosca: o minijogo é justo
	local function best(dist, wind)
		local bm, ba, bp = 1e9, 45, 30
		for ang = Data.RANGE_ANGLE[1], Data.RANGE_ANGLE[2] do
			for pw = Data.RANGE_POWER[1], Data.RANGE_POWER[2] do
				local m = math.abs(G.rangeImpact(ang, pw, wind) - dist)
				if m < bm then
					bm, ba, bp = m, ang, pw
				end
			end
		end
		return bm, ba, bp
	end
	local fair = true
	for day = 1, 60 do
		for i = 1, 3 do
			local dd, ww = G.rangeTarget(st, i, day)
			if best(dd, ww) > Data.RANGE_SCORE[1].m then
				fair = false
			end
		end
	end
	ok(fair, "todo alvo tem um tiro na mosca possível")
	local g0, gem0 = st.res.gold, st.gems
	st._ev = {}
	local total = 0
	for i = 1, 3 do
		local dd, ww = G.rangeTarget(st, i)
		local _, ang, pw = best(dd, ww)
		local e, r = G.act(st, "rangeFire", { angle = ang, power = pw })
		ok(e == nil and r.pts == 3, "tiro " .. i .. " na mosca")
		total += r.pts
	end
	local fx
	for _, e in st._ev do
		if e.fx and e.fx.t == "range" then
			fx = e.fx
		end
	end
	ok(fx and fx.dist and fx.x and fx.T > 0, "tiro pede a animação do projétil")
	ok(st.res.gold - g0 >= 9 * Data.RANGE_GOLD * 4 * 0.99 and st.gems - gem0 == Data.RANGE_PERFECT_GEMS, "ouro por ponto e bônus de dia perfeito")
	ok(st.stats.bullseyes == 3, "conquista conta tiros na mosca")
	ok(G.act(st, "rangeFire", { angle = 45, power = 30 }) ~= nil and G.rangeLeft(st) == 0, "munição acaba")
	t += 86400
	ok(G.rangeLeft(st) == 3, "munição volta no dia seguinte")
	local dd, _ww = G.rangeTarget(st, 1)
	local e2, r2 = G.act(st, "rangeFire", { angle = 15, power = 20 })
	ok(e2 == nil and r2.side == (r2.x < dd and "curto" or "longo"), "observador diz curto ou longo")
	G.now = realNow
end
-- Bem-vindo de volta
do
	local realNow = G.now
	local t = 6000000
	G.now = function()
		return t
	end
	local st = G.newState("Ausente", 1918)
	G.tick(st)
	ok(st.away == nil, "sem ausência logo ao começar")
	t += 600
	G.tick(st)
	ok(st.away == nil, "10 min fora não conta")
	t += Data.AWAY_MIN + 5
	G.tick(st)
	ok(st.away and st.away.sec == Data.AWAY_MIN + 5 and st.away.at == t, "registra quanto tempo ficou fora")
	st.b.hq.lvl = 6
	st.airdrop.list = { { id = 1, spot = 1, at = t } }
	st.unread = 2
	local list = G.awayList(st)
	local has = {}
	for _, it in list do
		has[it.go .. (it.tab or "")] = true
		assert(type(it.text) == "string" and type(it.ic) == "string")
	end
	ok(has.airdrop and has.reports, "lista mostra caixas e relatórios")
	ok(has.questsrange, "lista lembra do Campo de Tiro")
	G.now = realNow
end
-- Mascotes de Guerra
do
	local realNow = G.now
	local t = 7000000
	G.now = function()
		return t
	end
	local st = G.newState("Tratador", 1917)
	st.b.hq.lvl = 2
	ok(G.act(st, "mascotAdopt", { id = "stubby" }) ~= nil and G.mascotReady(st) == 0, "mascotes fechados antes do QG 3")
	st.b.hq.lvl = 3
	ok(G.mascotReady(st) == 1, "Stubby grátis para adotar")
	ok(G.act(st, "mascotAdopt", { id = "xx" }) ~= nil and G.act(st, "mascotAdopt", { id = "chips" }) ~= nil, "id inválido e QG baixo")
	st._ev = {}
	local e1 = G.act(st, "mascotAdopt", { id = "stubby" })
	ok(e1 == nil and G.mascotLvl(st, "stubby") == 1 and st.masc.active == "stubby", "adota e põe em campanha")
	ok(st._ev[1] and st._ev[1].fx and st._ev[1].fx.t == "mascot", "adoção pede a animação")
	ok(G.act(st, "mascotAdopt", { id = "stubby" }) ~= nil, "não adota duas vezes")
	ok(math.abs(G.mascotBonus(st, "hp") - Data.MASCOT_PER) < 1e-9 and G.mascotBonus(st, "atk") == 0, "bônus só da chave do mascote")
	local withM = G.terr(st, "hp")
	st.masc.active = ""
	ok(math.abs(withM - G.terr(st, "hp") - Data.MASCOT_PER) < 1e-9, "bônus entra na soma geral")
	st.masc.active = "stubby"
	st.res.gems = 100
	ok(G.act(st, "mascotAdopt", { id = "smoky" }) ~= nil, "Smoky custa Diamantes")
	st.res.gems = 600
	ok(G.act(st, "mascotAdopt", { id = "smoky" }) == nil and st.res.gems == 100 and st.masc.active == "stubby", "compra sem trocar o ativo")
	ok(G.act(st, "mascotAdopt", { id = "laika" }) ~= nil, "Laika só depois do Sputnik")
	st.space.stage = 1
	ok(G.mascotLock(st, Data.MASCOT_BY_ID.laika) == nil, "Laika liberada pela Corrida Espacial")
	st.res.food = 0
	ok(G.act(st, "mascotFeed", { id = "stubby" }) ~= nil, "ração custa comida")
	ok(G.act(st, "mascotFeed", { id = "wojtek" }) ~= nil, "não alimenta quem não adotou")
	st.res.food = 1e9
	for _ = 1, 20 do
		G.act(st, "mascotFeed", { id = "stubby" })
	end
	ok(G.mascotLvl(st, "stubby") == Data.MASCOT_MAX and math.abs(G.mascotBonus(st, "hp") - 0.05) < 1e-9, "nível 10 dá 5%")
	ok(st.stats.mascotLv == Data.MASCOT_MAX + 1, "conquista conta os níveis")
	ok(G.act(st, "mascotSet", { id = "wojtek" }) ~= nil, "não põe em campanha quem não adotou")
	ok(G.act(st, "mascotSet", { id = "smoky" }) == nil and G.mascotBonus(st, "hp") == 0 and G.mascotBonus(st, "build") > 0, "troca o mascote ativo")
	local g0 = st.res.gold
	local e2, r2 = G.act(st, "mascotPlay")
	ok(e2 == nil and r2.rew.gems == Data.MASCOT_PLAY_GEMS and st.res.gold > g0, "brincadeira do dia")
	ok(G.act(st, "mascotPlay") ~= nil, "uma brincadeira por dia")
	t += 86400
	ok(G.mascotReady(st) >= 1 and G.act(st, "mascotPlay") == nil, "volta no dia seguinte")
	local prev = 0
	for lv = 1, Data.MASCOT_MAX - 1 do
		local c = Data.mascotFeedCost(lv)
		ok(c > prev and c % 50 == 0, "ração cresce por nível " .. lv)
		prev = c
	end
	for _, m in Data.MASCOTS do
		ok(m.text ~= "" and Data.RELIC_KEY_NAME[m.key] ~= nil, "mascote " .. m.id .. " tem texto e bônus conhecido")
	end
	G.now = realNow
end
-- Operações Especiais
do
	local realNow = G.now
	local t = 9000000
	G.now = function()
		return t
	end
	local st = G.newState("Comando", 1943)
	st.b.hq.lvl = 3
	local offers = G.opsOffers(st)
	ok(#offers == 3 and offers[1].d == 1 and offers[2].d == 2 and offers[3].d == 3, "três operações por dia, uma de cada dificuldade")
	local same = G.opsOffers(st)
	ok(same[1].id == offers[1].id and same[3].id == offers[3].id, "as mesmas o dia todo")
	local hero = st.heroes[1].id
	ok(G.act(st, "opStart", { id = offers[1].id, hero = hero }) ~= nil and G.opsReady(st) == 0, "fechadas antes do QG 4")
	st.b.hq.lvl = 4
	ok(G.opsReady(st) == 3, "três para fazer")
	ok(G.act(st, "opStart", { id = "xx", hero = hero }) ~= nil, "operação inexistente")
	local other
	for _, o in Data.OPS do
		if o.id ~= offers[1].id and o.id ~= offers[2].id and o.id ~= offers[3].id then
			other = o
		end
	end
	ok(G.act(st, "opStart", { id = other.id, hero = hero }) ~= nil, "só as do dia")
	ok(G.act(st, "opStart", { id = offers[3].id, hero = "ninguem" }) ~= nil, "comandante inválido")
	local c = G.opsChance(st, hero, offers[3])
	ok(c >= Data.OPS_MIN and c <= Data.OPS_MAX, "chance dentro dos limites")
	ok(G.opsChance(st, hero, offers[1]) > c, "operação fácil tem mais chance")
	st._ev = {}
	local e1, r1 = G.act(st, "opStart", { id = offers[3].id, hero = hero })
	ok(e1 == nil and math.abs(r1.chance - c) < 1e-9 and G.heroBusy(st, hero), "parte e o comandante fica ocupado")
	ok(st._ev[1] and st._ev[1].fx and st._ev[1].fx.t == "op", "helicóptero decola")
	ok(G.act(st, "opStart", { id = offers[2].id, hero = hero }) ~= nil, "comandante ocupado não vai em outra")
	ok(G.act(st, "opStart", { id = offers[3].id, hero = hero }) ~= nil, "a mesma operação não repete")
	ok(G.act(st, "opClaim", { id = offers[3].id }) ~= nil, "ainda não voltou")
	t += Data.OPS_HOURS[3] * 3600
	ok(G.opsDone(st) == 1 and G.opsReady(st) >= 1, "voltou: pronta para resgatar")
	local found = false
	for _, it in G.awayList(st) do
		if it.go == "ops" then
			found = true
		end
	end
	ok(found, "aparece no relatório de volta ao jogo")
	st.res.gems, st.res.gold = 0, 0
	local e2, r2 = G.act(st, "opClaim", { id = offers[3].id })
	ok(e2 == nil and type(r2.ok) == "boolean" and r2.rew.gold > 0 and not G.heroBusy(st, hero), "resgata e o comandante fica livre")
	if r2.ok then
		ok(r2.rew.gems == Data.OPS_GEMS[3] and st.stats.ops == 1, "sucesso dá Diamantes")
	else
		ok(r2.rew.gems == nil and (st.stats.ops or 0) == 0, "falha dá só um pouco de ouro")
	end
	ok(G.act(st, "opClaim", { id = offers[3].id }) ~= nil, "não resgata duas vezes")
	-- sorteio respeita a chance guardada
	local wins = 0
	for _ = 1, 400 do
		table.insert(st.ops.run, { id = offers[1].id, hero = hero, start = t, done = t, chance = 0.7 })
		local _, rr = G.act(st, "opClaim", { id = offers[1].id })
		if rr.ok then
			wins += 1
		end
	end
	ok(wins > 220 and wins < 340, "sucesso perto de 70% (" .. wins .. "/400)")
	t += 86400
	ok(G.opsReady(st) == 3, "no dia seguinte, três novas")
	for _, o in Data.OPS do
		ok(o.text ~= "" and o.d >= 1 and o.d <= 3 and o.place ~= "", "operação " .. o.id .. " completa")
	end
	G.now = realNow
end
-- Visita à base de outro jogador
do
	local st = G.newState("Anfitrião", 4242)
	st.b.hq.lvl = 9
	st.b.farm1.lvl = 7
	st.nation = Data.NATIONS[1].id
	st.masc.own.stubby, st.masc.active = 5, "stubby"
	st.decor.spots["2"] = Data.DECOR[1].id
	local card = G.card(st)
	ok(type(card.base) == "table" and card.base.b.hq == 9 and card.base.masc == "stubby" and card.base.mlv == 5, "cartão leva o resumo da base")
	ok(jsonSafe(card, "card"), "cartão com a base continua salvável")
	local me = G.newState("Visitante", 7)
	G.setRivals(me, { card })
	local pl
	for _, o in me.world.objs do
		if o.k == "pl" then
			pl = o
		end
	end
	ok(pl and pl.base and pl.base.b.farm1 == 7, "base chega no objeto do mapa")
	local fs = G.visitState(pl)
	ok(fs.visit and G.lvl(fs, "hq") == 9 and G.lvl(fs, "farm1") == 7, "estado da visita com os níveis dele")
	ok(fs.nation == st.nation and fs.masc.active == "stubby" and fs.decor.spots["2"] == Data.DECOR[1].id, "nação, mascote e decorações")
	ok(fs.heroes[1] and fs.heroes[1].id == card.hero.id, "estátua com o comandante dele")
	local bad = G.visitState({ name = "x", uid = 1, base = { b = { hq = 999, farm1 = "a" }, nat = "zz", masc = "dragao", decor = { ["1"] = "nada" } } })
	ok(G.lvl(bad, "hq") == 25 and G.lvl(bad, "farm1") == 0 and not bad.nation and bad.masc.active == "" and bad.decor.spots["1"] == nil, "dados estranhos são ignorados")
	ok(G.lvl(G.visitState({ name = "y", uid = 2 }), "hq") == 0, "sem resumo, base vazia")
	-- continência
	local g0 = me.res.gold
	ok(G.act(me, "salute", { uid = 1234567 }) ~= nil, "só bases do seu mapa")
	me._out = nil
	local e3, r3 = G.act(me, "salute", { uid = pl.uid })
	ok(e3 == nil and r3.rew.gold > 0 and me.res.gold > g0, "continência dá ouro")
	ok(me._out and me._out[1].kind == "salute" and me._out[1].to == pl.uid, "aviso vai para o dono")
	ok(G.act(me, "salute", { uid = pl.uid }) ~= nil and G.saluteLeft(me) == Data.SALUTE_DAY - 1, "uma por jogador por dia")
	st._ev = {}
	G.applyInbox(st, me._out[1])
	ok(st.stats.salutes == 1 and st._ev[1] and string.find(st._ev[1].msg, "Visitante") ~= nil, "dono recebe a continência")
end
-- Central de Atividades
do
	local st = G.newState("Central", 55)
	G.tick(st)
	local list = G.activities(st)
	ok(#list >= 10, "lista com os sistemas da base")
	local locked = 0
	for _, a in list do
		if not a.open then
			locked += 1
			ok(not a.ready, a.id .. " fechado não pede atenção")
		end
		ok(type(a.text) == "string" and a.text ~= "", a.id .. " tem status")
	end
	ok(locked >= 5, "no começo quase tudo está fechado")
	st.b.hq.lvl = 6
	local n = G.activitiesReady(st)
	ok(n >= 2, "no QG 6 há coisas para fazer (" .. n .. ")")
	-- bolinha só no que está pronto de verdade: avisos permanentes não acendem
	st.b.hq.lvl = 30
	for _, a in G.activities(st) do
		if a.id == "bonds" then
			ok(not a.ready, "Títulos de Guerra sem título vencido não pedem atenção")
		elseif a.id == "air" then
			ok(not a.ready, "Apoio Aéreo (habilidade do mapa) não pede atenção")
		elseif a.id == "villages" then
			ok(a.ready == G.villageTributeReady(st), "Vilarejos só pedem atenção com tributo pronto")
		end
	end
	st.b.hq.lvl = 6
end
-- Sapadores (campo minado)
do
	local st = G.newState("Sapador", 66)
	G.tick(st)
	local W, H, N = Data.MINES_W, Data.MINES_H, Data.MINES_N
	ok(G.act(st, "minesNew") ~= nil and G.minesReady(st) == 0, "fechado antes do QG " .. Data.MINES_HQ)
	st.b.hq.lvl = Data.MINES_HQ
	ok(G.minesReady(st) == 1 and G.minesLeft(st) == Data.MINES_DAY, "campos do dia disponíveis")
	ok(G.act(st, "minesOpen", { i = 1 }) ~= nil, "sem campo aberto não dá para pisar")
	local e1 = G.act(st, "minesNew")
	ok(e1 == nil and st.mines.state == "play" and #st.mines.grid == W * H and st._mines == "", "campo novo, minas ainda não sorteadas")
	ok(G.act(st, "minesNew") ~= nil, "um campo de cada vez")
	ok(G.act(st, "minesOpen", { i = 0 }) ~= nil and G.act(st, "minesOpen", { i = 2.5 }) ~= nil and G.act(st, "minesOpen", { i = "3" }) ~= nil, "casa inválida recusada")
	local first = 2 * W + 5
	local e2 = G.act(st, "minesOpen", { i = first })
	ok(e2 == nil and #st._mines == W * H, "minas sorteadas no primeiro passo")
	local cnt = 0
	for i = 1, W * H do
		if string.sub(st._mines, i, i) == "1" then
			cnt += 1
		end
	end
	ok(cnt == N, "número certo de minas (" .. cnt .. ")")
	ok(string.sub(st.mines.grid, first, first) == "0", "primeiro passo é seguro e sem minas em volta")
	for _, j in G.minesNeighbors(first) do
		ok(string.sub(st._mines, j, j) == "0", "vizinha do primeiro passo livre")
	end
	ok(G.minesCleared(st) >= 9, "casas vazias abrem as vizinhas (" .. G.minesCleared(st) .. ")")
	-- os números batem com as minas
	local good = true
	for i = 1, W * H do
		local c = string.sub(st.mines.grid, i, i)
		if c ~= "." then
			local n = 0
			for _, j in G.minesNeighbors(i) do
				if string.sub(st._mines, j, j) == "1" then
					n += 1
				end
			end
			good = good and tonumber(c) == n
		end
	end
	ok(good, "números das casas abertas batem com as minas")
	-- limpa tudo o que não é mina: vitória
	local g0, d0 = st.res.gold, st.gems
	local res
	for i = 1, W * H do
		if string.sub(st._mines, i, i) == "0" and string.sub(st.mines.grid, i, i) == "." then
			local _, r = G.act(st, "minesOpen", { i = i })
			res = r
		end
	end
	ok(st.mines.state == "win" and res and res.win, "campo limpo por completo")
	ok(st.gems == d0 + Data.MINES_WIN_GEMS and st.res.gold - g0 == G.minesGold(st, W * H - N), "prêmio da vitória")
	ok(st.stats.minesWon == 1 and st.mines.won == 1 and st._mines == "", "conta a vitória e esconde de novo")
	local stars = 0
	for i = 1, W * H do
		if string.sub(st.mines.grid, i, i) == "*" then
			stars += 1
		end
	end
	ok(stars == N, "no fim as minas aparecem")
	-- segundo campo: pisa numa mina
	ok(G.act(st, "minesNew") == nil, "segundo campo do dia")
	G.act(st, "minesOpen", { i = 1 })
	local mine
	for i = 1, W * H do
		if string.sub(st._mines, i, i) == "1" then
			mine = i
			break
		end
	end
	local cleared = G.minesCleared(st)
	local g1 = st.res.gold
	local _, rb = G.act(st, "minesOpen", { i = mine })
	ok(rb and rb.boom and st.mines.state == "boom" and string.sub(st.mines.grid, mine, mine) == "X", "mina explode")
	ok(st.res.gold - g1 == math.floor(G.minesGold(st, cleared) / 2), "leva metade do ouro")
	ok(G.act(st, "minesNew") ~= nil and G.minesReady(st) == 0, "acabaram os campos do dia")
	-- recuar
	st.mines.day = G.dayNum() - 1
	ok(G.minesLeft(st) == Data.MINES_DAY and G.act(st, "minesNew") == nil, "no dia seguinte há campos novos")
	G.act(st, "minesOpen", { i = W * H })
	local c2 = G.minesCleared(st)
	local g2 = st.res.gold
	local _, rs = G.act(st, "minesStop")
	ok(rs and st.mines.state == "stop" and st.res.gold - g2 == G.minesGold(st, c2), "recuar leva o ouro todo, sem diamantes")
	ok(jsonSafe(G.saveCopy(st), "mines"), "estado do campo continua salvável")
	-- o sorteio respeita o primeiro passo em qualquer canto
	for _, f in { 1, W, W * H, W * (H - 1) + 1 } do
		local lay = G.minesLay(f)
		local n = 0
		for i = 1, W * H do
			if string.sub(lay, i, i) == "1" then
				n += 1
			end
		end
		ok(n == N and string.sub(lay, f, f) == "0", "sorteio no canto " .. f)
	end
end
-- Arauto do Reino (avisos no Chat do Reino)
do
	local st = G.newState("Arauto", 88)
	G.tick(st)
	st._out = nil
	st.b.hq.lvl = 9
	G.tick(st)
	ok(st._out == nil, "sem aviso sem subir de nível")
	-- a obra do QG 10 termina dentro do tick
	local now = G.now()
	st.builders[1] = { slot = "hq", to = 10, start = now - 10, ["end"] = now - 1, helps = 0, ask = false, label = "QG Nv 10" }
	G.tick(st)
	ok(G.castle(st) == 10, "obra do QG terminou")
	ok(st._out and st._out[1] and st._out[1].kind == "announce" and string.find(st._out[1].text, "nível 10") ~= nil, "QG 10 vira aviso do reino")
	st._out = nil
	G.tick(st)
	ok(st._out == nil, "aviso só uma vez")
	-- lendário novo
	st.gems = 1e7
	local legend = 0
	for _ = 1, 300 do
		local e, r = G.act(st, "recruit", { how = "gems" })
		if e then
			break
		end
		local h = Data.heroById(r.hero)
		if h.rarity == 3 and not r.dup then
			legend += 1
		end
	end
	local ann = 0
	for _, ev in st._out or {} do
		if ev.kind == "announce" and string.find(ev.text, "lendário") then
			ann += 1
		end
	end
	ok(legend > 0 and ann == legend, "um aviso por lendário novo (" .. legend .. ")")
	ok(string.find(G.fortAnnounce("capital", "ACO", "Ana"), "a Capital Central") ~= nil and string.find(G.fortAnnounce("fortN", "ACO", ""), "o Forte Norte!") ~= nil, "texto do Forte tomado")
end
-- Presentes da Aliança
do
	local P = require("../src/shared/Products")
	local st = G.newState("Doador", 91)
	G.tick(st)
	-- sem aliança de jogadores: compra não gera presente
	st._out = nil
	G.grantProduct(st, "gems_100", "r-a1")
	local any = false
	for _, ev in st._out or {} do
		any = any or ev.kind == "allyGift"
	end
	ok(not any, "sem aliança real, sem presente")
	G.setAlliance(st, "ACO")
	st._out = nil
	local cheap, big
	for _, p in P.list do
		if p.kind == "gems" then
			if not cheap or p.robux < cheap.robux then
				cheap = p
			end
			if not big or p.robux > big.robux then
				big = p
			end
		end
	end
	G.grantProduct(st, cheap.key, "r-a2")
	local ev = st._out and st._out[#st._out]
	ok(ev and ev.kind == "allyGift" and ev.tag == "ACO" and ev.tier == G.agiftTier(cheap.robux), "compra avisa a aliança com o tamanho da caixa")
	st._out = nil
	G.grantProduct(st, cheap.key, "r-a2")
	ok(st._out == nil or #st._out == 0, "recibo repetido não gera outra caixa")
	ok(G.agiftTier(0) == 1 and G.agiftTier(big.robux) >= 2 and G.agiftTier(99999) == #Data.AGIFT_TIERS, "faixas de preço")
	-- membro recebe
	local mb = G.newState("Membro", 92)
	G.tick(mb)
	G.setAlliance(mb, "ACO")
	G.applyInbox(mb, { kind = "allyGift", tag = "XXX", tier = 1 })
	ok(G.agiftReady(mb) == 0, "caixa de outra aliança é ignorada")
	G.applyInbox(mb, { kind = "allyGift", tag = "ACO", tier = 9 })
	ok(G.agiftReady(mb) == 0, "caixa com faixa estranha é ignorada")
	G.applyInbox(mb, { kind = "allyGift", tag = "ACO", tier = 1 })
	G.applyInbox(mb, { kind = "allyGift", tag = "ACO", tier = 3 })
	ok(G.agiftReady(mb) == 2, "duas caixas guardadas")
	local g0, d0 = mb.res.gold, mb.gems
	local e1, r1 = G.act(mb, "agiftOpen", { id = 0 })
	local want = Data.AGIFT_TIERS[1].rew.gold + Data.AGIFT_TIERS[3].rew.gold
	ok(e1 == nil and r1.n == 2 and mb.res.gold - g0 == want and mb.gems - d0 == Data.AGIFT_TIERS[3].rew.gems, "abrir todas soma os prêmios")
	ok(G.agiftReady(mb) == 0 and G.act(mb, "agiftOpen", { id = 0 }) ~= nil, "nada mais para abrir")
	-- vence em 24 h
	G.applyInbox(mb, { kind = "allyGift", tag = "ACO", tier = 2 })
	mb.agift.list[1].exp = G.now() - 1
	ok(G.agiftReady(mb) == 0 and G.act(mb, "agiftOpen", { id = 0 }) ~= nil, "caixa vencida some")
	for _ = 1, Data.AGIFT_MAX + 5 do
		G.applyInbox(mb, { kind = "allyGift", tag = "ACO", tier = 1 })
	end
	ok(#mb.agift.list == Data.AGIFT_MAX, "limite de caixas guardadas")
	ok(jsonSafe(G.saveCopy(mb), "agift"), "presentes continuam salváveis")
end
-- Muralha do Atlântico (torre de desafio)
do
	local st = G.newState("Muralha", 93)
	G.tick(st)
	local hid = st.heroes[1].id
	ok(G.act(st, "atwFight", { hero = hid }) ~= nil and G.atwReady(st) == 0, "fechada antes do QG " .. Data.ATW_HQ)
	st.b.hq.lvl = Data.ATW_HQ
	ok(G.atwReady(st) == 1 and G.atwTries(st) == Data.ATW_TRIES, "aberta com as tentativas do dia")
	ok(G.act(st, "atwFight", { hero = "ninguem" }) ~= nil, "precisa de comandante")
	-- inimigo cresce a cada casamata e o comandante é sempre o mesmo
	local function total(t)
		local n = 0
		for _, v in t do
			n += v
		end
		return n
	end
	ok(total(Data.atwEnemy(2)) > total(Data.atwEnemy(1)) and total(Data.atwEnemy(40)) > 50 * total(Data.atwEnemy(1)), "casamatas ficam mais fortes")
	ok(G.atwFoe(7).id == G.atwFoe(7).id and not Data.heroById(G.atwFoe(7).id).vipOnly, "inimigo fixo e nunca o exclusivo VIP")
	ok(Data.atwRew(5).items ~= nil and Data.atwRew(4).items == nil and Data.atwRew(10).items.token == 1, "prêmio maior a cada 5")
	-- herói fortíssimo vence a primeira
	local hd = st.heroes[1]
	hd.lvl, hd.stars = 60, 5
	st.research.leadership = 10
	local g0, d0 = st.res.gold, st.gems
	local e1, r1 = G.act(st, "atwFight", { hero = hid })
	ok(e1 == nil and r1 and r1.floor == 1 and type(r1.tl) == "table", "luta com replay")
	if r1.win then
		ok(st.atw.top == 1 and st.gems - d0 == Data.atwRew(1).gems and st.res.gold - g0 == Data.atwRew(1).gold, "vitória sobe um andar e paga o prêmio")
		ok(G.atwTries(st) == Data.ATW_TRIES, "vitória não gasta tentativa")
	else
		ok(G.atwTries(st) == Data.ATW_TRIES - 1, "derrota gasta tentativa")
	end
	-- derrotas acabam com as tentativas do dia
	st.atw.top = 39
	hd.lvl, hd.stars = 1, 0
	st.research.leadership = 0
	local losses = 0
	for _ = 1, Data.ATW_TRIES + 2 do
		local e, r = G.act(st, "atwFight", { hero = hid })
		if e then
			break
		end
		if not r.win then
			losses += 1
		end
	end
	ok(losses == Data.ATW_TRIES and G.atwTries(st) == 0 and G.atwReady(st) == 0, "cinco derrotas por dia")
	st.atw.day = G.dayNum() - 1
	ok(G.atwTries(st) == Data.ATW_TRIES, "tentativas voltam no dia seguinte")
	-- topo: aviso do reino
	st.atw.top = 39
	st._out = nil
	local realBattle = G.battle
	G.battle = function(a, d)
		local r = realBattle(a, d)
		r.win = true
		return r
	end
	local e2, r2 = G.act(st, "atwFight", { hero = hid })
	G.battle = realBattle
	ok(e2 == nil and r2.win and st.atw.top == 40 and st.stats.atwTop == 40, "última casamata")
	ok(st._out and st._out[1].kind == "announce", "romper a muralha vira aviso do reino")
	ok(G.act(st, "atwFight", { hero = hid }) ~= nil and G.atwReady(st) == 0, "nada depois da 40")
end
-- Missão diária dos minijogos e da Muralha
do
	local st = G.newState("Diaria", 94)
	G.tick(st)
	st.b.hq.lvl = 6
	G.act(st, "minesNew")
	ok(st.daily.prog.mini == 1, "abrir campo minado conta como minijogo")
	G.act(st, "atwFight", { hero = st.heroes[1].id })
	ok(st.daily.prog.camp == 1, "luta na Muralha conta como luta do dia")
	ok(Data.DAILY_BY_ID.mini ~= nil, "missão diária de minijogo existe")
end
-- Comandante da Guarnição
do
	local realNow = G.now
	local t = 9e8
	G.now = function()
		return t
	end
	local st = G.newState("Guarda", 1941)
	table.insert(st.heroes, G.newHero("patton"))
	table.insert(st.heroes, G.newHero("zhukov"))
	st.heroes[2].lvl = 1
	st.heroes[3].lvl = 20
	ok(G.guardHero(st).id == "zhukov", "sem escolha: defende o comandante mais forte")
	ok(G.act(st, "setGuard", { hero = "nada" }) ~= nil, "não escolhe comandante que não tem")
	ok(G.act(st, "setGuard", { hero = "patton" }) == nil and st.guard == "patton", "escolhe o defensor")
	ok(G.guardHero(st).id == "patton", "o escolhido defende mesmo sendo mais fraco")
	ok(G.act(st, "setGuard", { hero = "patton" }) ~= nil, "já é o defensor")
	ok(G.card(st).hero.id == "patton", "cartão público (PvP) usa o defensor escolhido")
	table.insert(st.marches, { id = 77, hero = "patton", troops = {}, phase = "out" })
	ok(G.guardAway(st) and G.guardHero(st).id == "zhukov", "defensor fora numa marcha: o substituto defende")
	st.marches = {}
	-- ataque repelido dá XP ao defensor
	st.b.hq.lvl = 6
	st.shieldUntil = 0
	st.shield = 0
	st.troops.inf3 = 200000
	st.nextRaid = t - 1
	G.tick(st)
	ok(#st.incoming == 1, "ofensiva rival chega")
	st.incoming[1].troops = { inf1 = 10 }
	local xp0 = st.heroes[2].xp + st.heroes[2].lvl * 1e6
	t += 31
	G.tick(st)
	ok(st.heroes[2].xp + st.heroes[2].lvl * 1e6 > xp0, "defensor ganha XP ao repelir o ataque")
	local rep = st.reports[1]
	ok(rep and string.find(table.concat(rep.lines, " "), "XP defendendo", 1, true) ~= nil, "relatório cita o XP do defensor")
	ok(st.stats.defWins == 1, "ataque repelido conta na conquista Muralha Viva")
	ok(G.act(st, "setGuard", { hero = false }) == nil and st.guard == nil, "volta ao automático")
	G.now = realNow
end
-- Títulos de Guerra
do
	local realNow = G.now
	local t = 9.1e8
	G.now = function()
		return t
	end
	local st = G.newState("Banco", 1942)
	st.res.gold = 100000
	ok(G.act(st, "bondBuy", { kind = "b1", amt = 1000 }) ~= nil, "títulos fechados antes do QG 5")
	st.b.hq.lvl = 5
	ok(G.act(st, "bondBuy", { kind = "x", amt = 1000 }) ~= nil, "título inválido recusado")
	ok(G.act(st, "bondBuy", { kind = "b1", amt = 100 }) ~= nil, "abaixo do mínimo recusado")
	ok(G.act(st, "bondBuy", { kind = "b1", amt = Data.bondCap(5) + 1 }) ~= nil, "acima do limite do banco recusado")
	local vip = G.vipLevel(st)
	ok(G.act(st, "bondBuy", { kind = "b1", amt = 2000 }) == nil and st.res.gold == 98000, "compra título e desconta o Ouro")
	ok(math.abs(st.bonds.list[1].rate - 0.05 * (1 + Data.BOND_VIP * vip)) < 1e-9, "juros do título com bônus VIP")
	ok(G.act(st, "bondBuy", { kind = "b7", amt = 3000 }) == nil, "compra título de 7 dias")
	ok(G.bondRoom(st) == Data.bondCap(5) - 5000, "limite desconta o que está aplicado")
	ok(G.act(st, "bondCash", { id = 1 }) ~= nil, "não resgata antes de vencer")
	ok(G.bondsReady(st) == 0, "nada vencido ainda")
	t += 86400
	ok(G.bondsReady(st) == 1, "título de 1 dia venceu")
	local hub = nil
	for _, a in G.activities(st) do
		if a.id == "bonds" then
			hub = a
		end
	end
	ok(hub and hub.ready, "Central de Atividades avisa título vencido")
	local away = false
	for _, w in G.awayList(st) do
		if w.go == "bonds" then
			away = true
		end
	end
	ok(away, "relatório de volta avisa título vencido")
	local g0 = st.res.gold
	local err, res = G.act(st, "bondCash", { id = 0 })
	ok(err == nil and res.rew.gold == 2000 + math.floor(2000 * 0.05 * (1 + Data.BOND_VIP * vip)), "resgata com juros")
	ok(st.res.gold == g0 + res.rew.gold and #st.bonds.list == 1, "Ouro volta e o título sai da lista")
	ok(G.act(st, "bondCash", { id = 0 }) ~= nil, "título de 7 dias ainda rendendo")
	st.bonds.list[1].amt = 1
	ok(G.act(st, "bondBuy", { kind = "b3", amt = 500 }) == nil and G.act(st, "bondBuy", { kind = "b3", amt = 500 }) == nil, "até 3 títulos ao mesmo tempo")
	ok(G.act(st, "bondBuy", { kind = "b3", amt = 500 }) ~= nil, "quarto título recusado")
	t += 7 * 86400
	err, res = G.act(st, "bondCash", { id = 0 })
	ok(err == nil and #st.bonds.list == 0 and st.stats.bondsCashed == 4, "resgatar todos de uma vez")
	G.now = realNow
end
-- Crônica da Guerra
do
	local D = 86400
	local g = G.chronNew(1000)
	ok(g.stage == 1 and g.season == 1 and G.chronKey(g) == "1:mob", "crônica começa na Mobilização Geral")
	G.chronAdd(g, "built", 50, 2000)
	ok(g.prog == 0, "contador de outra etapa não conta")
	G.chronAdd(g, "trained", 40000, 2000)
	ok(g.prog == 40000 and g.stage == 1, "soma tropas treinadas na etapa")
	G.chronAdd(g, "trained", 70000, 3000)
	ok(g.stage == 2 and g.prog == 0 and g.done[1].ok and g.done[1].key == "1:mob" and g.start == 3000, "meta batida: etapa concluída e a próxima começa")
	ok(not G.chronAdvance(g, 3000 + D), "prazo ainda não acabou")
	ok(G.chronAdvance(g, 3000 + Data.CHRON_DAYS * D) and g.stage == 3 and g.done[2].ok == false, "prazo esgotado: etapa não concluída")
	-- pula várias etapas de uma vez (servidores parados) e vira a temporada
	G.chronAdvance(g, 3000 + Data.CHRON_DAYS * D * 7)
	ok(g.season == 2 and g.stage == 1, "depois da última etapa começa a temporada 2")
	ok(Data.chronTarget(1, 2) == math.floor(Data.CHRON[1].target * 1.5), "temporada 2 com metas maiores")
	ok(G.chronKey(g) == "2:mob", "chave da etapa inclui a temporada")
	-- contribuição e resgate do jogador
	local st = G.newState("Cronista", 1943)
	local base = {}
	G.chronDelta(st, base)
	st.stats.trained = (st.stats.trained or 0) + 500
	local d = G.chronDelta(st, base)
	ok(d.trained == 500 and G.chronDelta(st, base).trained == nil, "diferença dos contadores desde a última olhada")
	G.chronMine(st, g, "trained", 500)
	G.chronMine(st, g, "built", 9)
	ok(st.chronMy.key == "2:mob" and st.chronMy.n == 500, "contribuição pessoal da etapa")
	st._chron = g
	st.b.hq.lvl = 1
	ok(#G.chronClaimable(st) == 0 and G.act(st, "chronClaim", { key = "all" }) ~= nil, "crônica fechada no QG 1")
	st.b.hq.lvl = 3
	ok(#G.chronClaimable(st) == 1, "uma etapa vencida para resgatar")
	local gems0 = st.gems
	local err, res = G.act(st, "chronClaim", { key = "1:mob" })
	ok(err == nil and st.gems == gems0 + Data.CHRON[1].rew.gems and res.rew.gems == Data.CHRON[1].rew.gems, "resgata o prêmio da etapa")
	ok(G.act(st, "chronClaim", { key = "1:mob" }) ~= nil, "não resgata duas vezes")
	ok(G.act(st, "chronClaim", { key = g.done[2].key }) ~= nil, "etapa não concluída não dá prêmio")
	local hub = nil
	for _, a in G.activities(st) do
		if a.id == "chron" then
			hub = a
		end
	end
	ok(hub and hub.open and not hub.ready, "Central de Atividades mostra a Crônica")
	ok(G.saveCopy(st)._chron == nil, "registro global não vai para o save do jogador")
	ok(st.stats.chronClaims == 1 and Data.ACH_BY_ID.chron ~= nil, "resgate conta na conquista Cronista")
end
-- Convocação Especial
do
	local st = G.newState("Recruta", 1945)
	local feat = G.featHero()
	ok(#G.featPool == 4 and table.find(G.featPool, feat) ~= nil and Data.heroById(feat).rarity == 3, "destaque da semana é um lendário (sem o exclusivo VIP)")
	ok(G.featHero(1) ~= G.featHero(2), "destaque muda de semana para semana")
	local sum = 0
	for _, o in Data.FEAT_ODDS do
		sum += o.p
	end
	ok(math.abs(sum - 1) < 1e-9, "chances da Convocação Especial somam 100%")
	st.gems = 100
	ok(G.act(st, "featRecruit", { n = 1 }) ~= nil, "sem Diamantes não recruta")
	ok(G.act(st, "featRecruit", { n = 3 }) ~= nil, "só 1 ou 10 de uma vez")
	-- sorteio com números fixos: lendário + parte do destaque
	local seq = { 0.01, 0.2 }
	local i = 0
	local function fixed()
		i += 1
		return seq[(i - 1) % #seq + 1]
	end
	local r = G.featRoll(st, fixed)
	ok(r.hero == feat and r.feat and not r.dup and G.heroData(st, feat) ~= nil and st.feat.pity == 0, "lendário dentro da parte do destaque dá o destaque")
	r = G.featRoll(st, fixed)
	ok(r.dup and r.medals == 40, "destaque repetido vira insígnias")
	-- lendário fora da parte do destaque dá outro lendário
	seq = { 0.01, 0.9, 0.0 }
	i = 0
	r = G.featRoll(st, fixed)
	ok(Data.heroById(r.hero).rarity == 3 and r.hero ~= feat and not r.feat, "outro lendário fora da parte do destaque")
	-- garantia: 30 sorteios comuns seguidos dão o destaque no 30º
	seq = { 0.99 }
	i = 0
	st.feat.pity = 0
	local guaranteed = nil
	for k = 1, Data.FEAT_PITY do
		r = G.featRoll(st, fixed)
		if r.feat then
			guaranteed = k
		end
	end
	ok(guaranteed == Data.FEAT_PITY, "destaque garantido no " .. Data.FEAT_PITY .. "º recrutamento")
	ok(G.featPityLeft(st) == Data.FEAT_PITY, "garantia recomeça depois do destaque")
	st.gems = 5000
	local err, res = G.act(st, "featRecruit", { n = 10 })
	ok(err == nil and #res.list == 10 and st.gems == 5000 - Data.FEAT_GEMS10, "10 recrutamentos de uma vez com desconto")
	ok(st.stats.featRecruits == 10, "conta os recrutamentos especiais")
	st.feat.wk -= 1
	ok(G.featPityLeft(st) == Data.FEAT_PITY, "garantia zera quando muda a semana")
end
-- Jazidas de Diamantes
do
	local realNow = G.now
	local t = 9.3e8
	G.now = function()
		return t
	end
	local st = G.newState("Garimpo", 1946)
	G.tick(st)
	ok(G.gemNodes(st) == 0, "sem jazidas antes do QG 4")
	st.b.hq.lvl = 4
	G.tick(st)
	ok(G.gemNodes(st) == 1, "primeira jazida aparece no QG 4")
	G.tick(st)
	ok(G.gemNodes(st) == 1, "a próxima espera o intervalo")
	for _ = 1, 5 do
		t += Data.GEM_NODE_EVERY
		G.tick(st)
	end
	ok(G.gemNodes(st) == Data.GEM_NODES, "no máximo " .. Data.GEM_NODES .. " jazidas no mapa")
	local node
	for _, o in st.world.objs do
		if o.k == "node" and o.res == "gems" then
			node = o
		end
	end
	ok(node.amt == Data.gemNodeAmt(node.lvl) and node.lvl >= 1 and node.lvl <= 3, "jazida com Diamantes pelo nível")
	-- coleta e volta: Diamantes vão para o jogador
	st.troops.inf1 = 5000
	local hero = st.heroes[1].id
	local err = G.act(st, "march", { target = node.id, type = "gather", hero = hero, troops = { inf1 = 200 } })
	ok(err == nil, "marcha de coleta para a jazida (" .. tostring(err) .. ")")
	local gems0 = st.gems
	for _ = 1, 40 do
		t += 600
		G.tick(st)
	end
	ok(st.gems > gems0 and #st.marches == 0, "marcha volta com Diamantes (" .. (st.gems - gems0) .. ")")
	G.now = realNow
end
-- Códigos de Resgate
do
	local realNow = G.now
	local t = os.time({ year = 2026, month = 3, day = 10, hour = 12 })
	G.now = function()
		return t
	end
	local st = G.newState("Cupom", 1947)
	ok(G.codeNorm(" bem-vindo 7x ") == "BEMVINDO7X", "código ignora espaços, traços e caixa")
	ok(G.codeNorm("armistício") == "ARMISTICIO", "código ignora acentos")
	local g0 = st.gems
	local err, res = G.act(st, "redeemCode", { code = "bemvindo7x" })
	ok(err == nil and st.gems == g0 + 200 and res.rew.gems == 200, "código de boas-vindas dá Diamantes")
	ok((st.items.token or 0) >= 1, "código dá itens")
	err = G.act(st, "redeemCode", { code = "BEMVINDO7X" })
	ok(err ~= nil and string.find(err, "já resgatou") ~= nil, "cada código vale uma vez")
	err = G.act(st, "redeemCode", { code = "ENIGMA" })
	ok(err ~= nil and string.find(err, "QG") ~= nil, "código pode pedir nível do QG")
	st.b.hq.lvl = 3
	err = G.act(st, "redeemCode", { code = "ENIGMA" })
	ok(err == nil, "com o QG certo o código vale")
	err = G.act(st, "redeemCode", { code = "DIAD1944" })
	ok(err ~= nil and string.find(err, "1/6") ~= nil, "código de data fora da janela avisa quando vale")
	t = os.time({ year = 2026, month = 6, day = 6, hour = 12 })
	err = G.act(st, "redeemCode", { code = "Dia-D 1944" })
	ok(err == nil and st.codes.used.DIAD1944 ~= nil, "código de data vale perto do Dia D")
	ok(G.codeOpen(Data.CODE_BY.TREGUA1914, os.time({ year = 2027, month = 12, day = 24, hour = 0 })), "a janela volta todo ano")
	ok(not G.codeOpen(Data.CODE_BY.TREGUA1914, os.time({ year = 2027, month = 1, day = 2, hour = 0 })), "fora da janela no começo do ano")
	-- erros demais seguidos: espera de um minuto
	for i = 1, Data.CODE_TRIES do
		err = G.act(st, "redeemCode", { code = "CHUTE" .. i })
	end
	ok(err == "Código inválido", "código errado avisa")
	err = G.act(st, "redeemCode", { code = "LUA1969" })
	ok(err ~= nil and string.find(err, "Muitas tentativas") ~= nil, "depois de errar demais, espera")
	t += Data.CODE_WAIT + 1
	err = G.act(st, "redeemCode", { code = "SPUTNIK" })
	ok(err ~= nil and string.find(err, "QG") ~= nil, "a espera acaba")
	err = G.act(st, "redeemCode", { code = "" })
	ok(err == "Digite um código", "código vazio")
	ok(st.stats.codes == 3, "estatística conta os códigos resgatados")
	local seen = {}
	for _, c in Data.CODES do
		ok(G.codeNorm(c.code) == c.code and not seen[c.code], "código " .. c.code .. " normalizado e único")
		seen[c.code] = true
	end
	G.now = realNow
end
-- Posto de Intendência
do
	local a = G.newState("Remetente", 3101)
	local b = G.newState("Destino", 3102)
	local err, r = G.assistPay(a, "Destino", "food", 5000)
	ok(err ~= nil and string.find(err, "QG") ~= nil, "Posto de Intendência pede QG " .. Data.ASSIST_HQ)
	a.b.hq.lvl = 6
	a.res.food, a.res.gold = 100000, 50000
	err = G.assistPay(a, "Destino", "gems", 5000)
	ok(err == "Recurso inválido", "Diamantes não viajam pelo Posto")
	err = G.assistPay(a, "Destino", "food", 10)
	ok(err ~= nil and string.find(err, "pelo menos") ~= nil, "remessa mínima")
	err = G.assistPay(a, "Destino", "food", 0 / 0)
	ok(err ~= nil, "quantidade inválida recusada")
	err = G.assistPay(a, "Destino", "steel", 999999)
	ok(err ~= nil and string.find(err, "insuficiente") ~= nil, "não manda o que não tem")
	err, r = G.assistPay(a, "Destino", "food", 20000)
	ok(err == nil and a.res.food == 80000 and r.got == 17000, "cobra a remessa e 15% ficam no transporte")
	ok(G.assistLeft(a) == Data.assistCap(6) - 20000, "a remessa conta no limite do dia")
	local cap = G.assistMax(a, "gold")
	ok(cap == math.floor((Data.assistCap(6) - 20000) / 8), "Ouro pesa mais no limite")
	err = G.assistPay(a, "Destino", "gold", cap + 1)
	ok(err ~= nil and string.find(err, "limite") ~= nil, "não passa do limite diário")
	-- entrega pela caixa de eventos
	local f0 = b.res.food
	G.applyInbox(b, { kind = "allyRes", tag = "X", from = 3101, fromName = "Remetente", res = "food", amt = r.got })
	ok(b.res.food == f0 + 17000, "destino recebe a remessa")
	ok(b.assist.log[1].dir == "in" and b.assist.log[1].name == "Remetente", "histórico de quem recebeu")
	ok(a.assist.log[1].dir == "out" and a.assist.log[1].name == "Destino", "histórico de quem mandou")
	G.applyInbox(b, { kind = "allyRes", res = "gems", amt = 500 })
	ok(b.gems == G.newState("x").gems, "evento com recurso inválido é ignorado")
	-- entrega falhou: devolve tudo
	local before, used = a.res.food, a.assist.used
	local _, r2 = G.assistPay(a, "Destino", "food", 4000)
	G.assistRefund(a, r2)
	ok(a.res.food == before and a.assist.used == used and a.assist.log[1].amt == 17000, "entrega falhou: nada cobrado")
	-- o limite volta no dia seguinte
	a.assist.day -= 1
	ok(G.assistLeft(a) == Data.assistCap(6), "limite renova a cada dia")
	ok(a.stats.assistSent == 1, "estatística das remessas")
end
-- Emblemas do Roblox
do
	local st = G.newState("Emblemas", 1950)
	local due = G.badgesDue(st)
	ok(#due == 0 or (#due == 1 and due[1] == "legend"), "conta nova sem emblemas de progresso")
	st.b.hq.lvl = 10
	st.stats.forts = 1
	local set = {}
	for _, k in G.badgesDue(st) do
		set[k] = true
	end
	ok(set.start and set.hq5 and set.hq10 and not set.hq15 and set.fort, "metas cumpridas pelo QG e pelos Fortes")
	G.badgeGot(st, "hq5")
	local again = {}
	for _, k in G.badgesDue(st) do
		again[k] = true
	end
	ok(not again.hq5 and again.hq10, "emblema entregue sai da lista")
	ok(type(st.badges.hq5) == "number", "guarda quando foi entregue")
	for _, b in Data.BADGES do
		ok(G.badgeCheck[b.key] ~= nil, "emblema " .. b.key .. " tem meta")
	end
end
-- Apoio Aéreo
do
	local realNow = G.now
	local t = 9.4e8
	G.now = function()
		return t
	end
	local st = G.newState("Esquadrilha", 1951)
	G.tick(st)
	local mon
	for _, o in st.world.objs do
		if o.k == "mon" and not mon then
			mon = o
		end
	end
	local err = G.act(st, "airStrike", { target = mon.id })
	ok(err ~= nil and string.find(err, "QG") ~= nil, "Apoio Aéreo pede QG " .. Data.AIR_HQ)
	st.b.hq.lvl = 10
	local node
	for _, o in st.world.objs do
		if o.k == "node" and not node then
			node = o
		end
	end
	err = G.act(st, "airStrike", { target = node.id })
	ok(err ~= nil, "só acampamentos inimigos podem ser bombardeados")
	local base = G.sumTroops(G.monsterTroops(mon.lvl))
	local res
	err, res = G.act(st, "airStrike", { target = mon.id })
	ok(err == nil and res.pct == Data.airPct(10) and G.airOn(mon) == res.pct, "bombardeio marca o alvo")
	ok(G.airLeft(st) == Data.AIR_CD, "esquadrilha reabastece depois")
	err = G.act(st, "airStrike", { target = mon.id })
	ok(err ~= nil and string.find(err, "reabastecendo") ~= nil, "um bombardeio por vez")
	local hit = G.sumTroops(G.monFoe(st, mon, mon.lvl))
	ok(hit < base and hit >= math.floor(base * (1 - res.pct)) - 3, "batalha enfrenta menos tropas (" .. hit .. " de " .. base .. ")")
	ok(G.airOn(mon) == 0 and mon.bombed == nil, "o bombardeio se gasta na batalha")
	ok(G.sumTroops(G.monFoe(st, mon, mon.lvl)) == base, "sem bombardeio, força cheia")
	-- o efeito acaba sozinho
	t += Data.AIR_CD
	err = G.act(st, "airStrike", { target = mon.id })
	ok(err == nil, "depois do intervalo, nova missão")
	t += Data.AIR_LAST + 1
	ok(G.airOn(mon) == 0, "efeito some depois de " .. Data.AIR_LAST / 60 .. " min")
	ok(Data.airPct(25) == 0.25 and Data.airPct(6) < Data.airPct(20), "bombardeio mais forte com o QG, até 25%")
	local found = false
	for _, a in G.activities(st) do
		found = found or a.id == "air"
	end
	ok(found and st.stats.airStrikes == 2, "Central de Atividades e estatística")
	ok(Data.ACH_BY_ID.air ~= nil and Data.ACH_BY_ID.assist ~= nil and Data.ACH_BY_ID.codes ~= nil, "conquistas Ás da Aviação, Intendente e Mensageiro")
	G.now = realNow
end
-- Formações de combate
do
	local st = G.newState("Formacao", 1952)
	G.tick(st)
	st.troops.inf1, st.troops.art1, st.troops.tnk1 = 5000, 5000, 5000
	local mon
	for _, o in st.world.objs do
		if o.k == "mon" and not mon then
			mon = o
		end
	end
	local hero = st.heroes[1].id
	local err = G.act(st, "march", { target = mon.id, type = "attack", hero = hero, troops = { inf1 = 100 }, form = "cunha" })
	ok(err == "Formação indisponível", "Cunha abre no QG 4")
	err = G.act(st, "march", { target = mon.id, type = "attack", hero = hero, troops = { inf1 = 100 }, form = 7 })
	ok(err ~= nil, "formação inválida recusada")
	st.b.hq.lvl = 8
	err = G.act(st, "march", { target = mon.id, type = "attack", hero = hero, troops = { inf1 = 100 }, form = "cunha" })
	ok(err == nil and st.marches[#st.marches].form == "cunha" and st.formDef == "cunha", "marcha leva a formação e ela vira padrão")
	local m = st.marches[#st.marches]
	local base = G.battleMods(st)
	local mm = G.marchMods(st, m)
	ok(math.abs(mm.atk - base.atk - 0.08) < 1e-9 and math.abs(mm.def - base.def + 0.05) < 1e-9, "Cunha: +8% ataque, −5% defesa")
	local pin = Data.FORM_BY_ID.pinca
	ok(not G.formOk(pin, { inf1 = 100 }), "Pinça pede os três tipos de tropa")
	ok(G.formOk(pin, { inf1 = 40, art1 = 30, tnk1 = 30 }), "Pinça vale com tropas mistas")
	ok(not G.formOk(pin, { inf1 = 90, art1 = 5, tnk1 = 5 }), "Pinça pede pelo menos 15% de cada")
	local fm = G.formMods("pinca", { inf1 = 100 })
	ok(fm.atk == 0 and fm.hp == 0, "sem a mistura, a Pinça não dá bônus")
	ok(G.marchMods(st, { troops = {} }).atk == base.atk, "marcha sem formação: bônus de sempre")
	-- a batalha com formação de ataque mata mais que com a de defesa
	local foe = { troops = G.monsterTroops(8), mods = {} }
	local function fight(id)
		local f = G.formMods(id, { inf1 = 3000, art1 = 3000, tnk1 = 3000 })
		local r = G.battle({ troops = { inf1 = 3000, art1 = 3000, tnk1 = 3000 }, mods = f }, { troops = table.clone(foe.troops), mods = {} })
		return G.sumTroops(r.def.lost)
	end
	ok(fight("cunha") >= fight("ourico"), "Cunha causa mais perdas que o Ouriço")
end
-- Títulos do Reino
do
	local now = 1e9
	local cur = { list = {} }
	local e = G.titleAssign(cur, 1, "guerra", 1, "Eu", now)
	ok(e ~= nil, "Marechal não se nomeia")
	e = G.titleAssign(cur, 1, "xyz", 2, "Rui", now)
	ok(e == "Cargo inválido", "cargo desconhecido recusado")
	local e2, nv = G.titleAssign(cur, 1, "guerra", 2, "Rui", now)
	ok(e2 == nil and nv.list.guerra.uid == 2 and nv.list.guerra.exp == now + Data.TITLE_HOURS * 3600, "nomeação dura 24 h")
	ok(G.titleAssign(cur, 1, "defesa", 2, "Rui", now) ~= nil, "um cargo por jogador")
	ok(G.titleAssign(cur, 1, "guerra", 3, "Leo", now + 60) ~= nil, "troca do cargo espera")
	ok(G.titleAssign(cur, 1, "guerra", 0, "", now + Data.TITLE_CD) == nil and cur.list.guerra.uid == 0, "Marechal pode deixar o cargo vago")
	ok(G.titleAssign(cur, 1, "defesa", 2, "Rui", now + Data.TITLE_CD) == nil, "com o cargo anterior vago, pode receber outro")
	local st = G.newState("Ministro", 77)
	local t0 = G.terr(st, "prod")
	G.setTitles(st, { list = { industria = { uid = 77, name = "Ministro", exp = G.now() + 100, at = 0 } } })
	ok(G.myTitle(st) == "industria" and math.abs(G.terr(st, "prod") - t0 - 0.10) < 1e-9, "Ministério da Indústria: +10% produção")
	st._titles.list.industria.exp = G.now() - 1
	ok(G.myTitle(st) == nil and G.terr(st, "prod") == t0, "nomeação vencida não vale mais")
	ok(G.saveCopy(st)._titles == nil, "títulos não são salvos")
end

-- Radar de Alerta: ataque de jogador real avisado antes, escudo a tempo e recuo
do
	local At = G.newState("Atacante", 5001)
	local Df = G.newState("Defensor", 5002)
	for _, st in { At, Df } do
		for _, sl in Data.SLOTS do
			st.b[sl.id] = st.b[sl.id] or { lvl = 0, acc = 0 }
			st.b[sl.id].lvl = math.max(st.b[sl.id].lvl, 6)
		end
		st.shieldUntil = 0
	end
	At.troops.inf1 = 5000
	Df.troops = { inf1 = 20 }
	Df.res.food = 400000
	G.setRivals(At, { G.card(Df) })
	G.setRivals(Df, { G.card(At) })
	local tgt
	for _, o in At.world.objs do
		if o.k == "pl" then
			tgt = o
		end
	end
	tgt.shield = 0
	local hero = At.heroes[1].id
	ok(G.act(At, "march", { target = tgt.id, hero = hero, troops = { inf1 = 300 }, type = "attack" }) == nil, "ataque enviado")
	local m = At.marches[#At.marches]
	local alert = At._out and At._out[1]
	ok(alert and alert.kind == "plIncoming" and alert.to == 5002 and alert.arrive == m.arrive and alert.n == 300 and m.radar == 5002, "radar do defensor é avisado com a hora da chegada")
	At._out = nil
	G.applyInbox(Df, alert)
	local inc = G.plIncoming(Df)
	ok(#inc == 1 and inc[1].name == "Atacante" and inc[1].troops.inf1 == 300, "alerta aparece para o defensor")
	local rv
	for _, o in Df.world.objs do
		if o.k == "pl" and o.uid == 5001 then
			rv = o
		end
	end
	ok(rv and inc[1].x == rv.x and inc[1].y == rv.y, "a coluna sai da base do atacante no mapa do defensor")
	ok(Df._ev and Df._ev[#Df._ev].fx and Df._ev[#Df._ev].fx.t == "radar", "sirene no cliente")
	G.tick(Df)
	ok(#G.plIncoming(Df) == 1 and Df.reports[1] == nil, "alerta de jogador não vira batalha contra a IA")
	G.applyInbox(Df, alert)
	ok(#G.plIncoming(Df) == 2, "dois avisos de marchas diferentes ficam na lista")
	table.remove(Df.incoming)
	-- escudo a tempo
	Df.items.shield = 1
	ok(G.act(Df, "useItem", { item = "shield" }) == nil, "Cessar-Fogo ativado")
	local sh = Df._out and Df._out[1]
	ok(sh and sh.kind == "plShield" and sh.to == 5001 and sh.untilT == Df.shieldUntil and #Df._out == 1, "atacante é avisado do escudo (uma vez só)")
	Df._out = nil
	G.applyInbox(At, sh)
	ok(tgt.shield == Df.shieldUntil, "a base alvo aparece protegida para o atacante")
	G.setRivals(At, { (function()
		local c = G.card(Df)
		c.shield = 0 -- cópia pública ainda antiga
		return c
	end)() })
	G.tick(At)
	local tgt2
	for _, o in At.world.objs do
		if o.k == "pl" then
			tgt2 = o
		end
	end
	ok(tgt2.shield == Df.shieldUntil, "o escudo avisado vale mesmo com a cópia antiga")
	for _ = 1, 60 do
		adv(1)
		G.tick(At)
	end
	local hit = false
	for _, e in At._out or {} do
		if e.kind == "attacked" then
			hit = true
		end
	end
	ok(not hit, "o ataque encontra o escudo e volta")
	-- recuo apaga o alerta
	Df.shieldUntil = 0
	At.plShield = nil
	At._out = nil
	for _ = 1, 120 do
		adv(1)
		G.tick(At)
	end
	tgt2.shield = 0
	ok(G.act(At, "march", { target = tgt2.id, hero = hero, troops = { inf1 = 100 }, type = "attack" }) == nil, "novo ataque")
	local m2 = At.marches[#At.marches]
	G.applyInbox(Df, At._out[1])
	At._out = nil
	ok(#G.plIncoming(Df) == 1, "novo alerta")
	ok(G.act(At, "recall", { id = m2.id }) == nil, "atacante chama a marcha de volta")
	local cancel = At._out and At._out[1]
	ok(cancel and cancel.kind == "plCancel" and cancel.mid == m2.id, "aviso de recuo enviado")
	G.applyInbox(Df, cancel)
	ok(#G.plIncoming(Df) == 0, "alerta some quando o atacante recua")
	-- chegada: o relatório do ataque tira o alerta
	G.applyInbox(Df, { kind = "plIncoming", from = 5001, fromName = "Atacante", fromTag = "", mid = 99, start = G.now(), arrive = G.now() + 30, n = 10, troops = { inf1 = 10 } })
	G.applyInbox(Df, { kind = "attacked", from = 5001, fromName = "Atacante", fromTag = "", win = false, loot = {}, lost = {}, killed = {}, at = G.now() })
	ok(#G.plIncoming(Df) == 0, "o ataque chegou: alerta sai")
	G.applyInbox(Df, { kind = "plIncoming", from = 5001, fromName = "X", arrive = G.now() - 5 })
	G.applyInbox(Df, { kind = "plIncoming", from = "x", arrive = G.now() + 5 })
	ok(#G.plIncoming(Df) == 0, "avisos vencidos ou inválidos ignorados")
	G.applyInbox(Df, { kind = "plIncoming", from = 5001, fromName = "Atacante", fromTag = "", mid = 98, start = G.now(), arrive = G.now() + 10, n = 10, troops = {} })
	adv(Data.RADAR_GRACE + 11)
	G.tick(Df)
	ok(#G.plIncoming(Df) == 0, "alerta antigo expira sozinho")
end

-- Reforços da Aliança
do
	local Ra = G.newState("Reforco", 7001)
	local Rb = G.newState("Guarnecida", 7002)
	Ra.troops = { inf1 = 5000, tnk1 = 2000 }
	Rb.troops = { inf1 = 1000 }
	Rb.b.embassy = { lvl = 2, acc = 0 }
	ok(G.reinfCap(Rb) == Data.reinfCap(2) and G.reinfCap(Ra) == 0, "vagas pela Embaixada")
	ok(G.reinfSend(Ra, 7002, "Guarnecida", {}) ~= nil, "sem tropas não envia")
	ok(G.reinfSend(Ra, 7002, "Guarnecida", { inf1 = 9999 }) == "Tropas insuficientes", "não manda o que não tem")
	ok(G.reinfSend(Ra, 7002, "Guarnecida", { inf1 = -5, xyz = 3 }) ~= nil, "tropas inválidas ignoradas")
	local e, r = G.reinfSend(Ra, 7002, "Guarnecida", { inf1 = 3000, tnk1 = 1000 })
	ok(e == nil and r.n == 4000 and Ra.troops.inf1 == 2000 and Ra.troops.tnk1 == 1000 and G.reinfAway(Ra) == 4000, "tropas saem da base de quem manda")
	G.applyInbox(Rb, { kind = "reinf", from = 7001, fromName = "Reforco", troops = r.troops })
	ok(G.reinfHere(Rb) == 4000 and G.reinfIn(Rb)["7001"].troops.tnk1 == 1000, "reforços chegam e ficam na base")
	local c = G.card(Rb)
	ok(c.troops.inf1 == 4000 and c.troops.tnk1 == 1000, "a defesa que os outros veem soma os reforços")
	-- sem vaga: o excesso volta
	local cap = G.reinfCap(Rb)
	G.applyInbox(Rb, { kind = "reinf", from = 7003, fromName = "Outro", troops = { inf1 = cap } })
	local back = Rb._out and Rb._out[#Rb._out]
	ok(G.reinfHere(Rb) == cap and back and back.kind == "reinfHome" and back.to == 7003 and back.troops.inf1 == 4000 and back.why == "full", "o que passa da vaga volta para quem mandou")
	G.reinfIn(Rb)["7003"] = nil
	Rb._out = nil
	-- ataque: baixas divididas na proporção (1000 suas, 3000 dos reforços de infantaria)
	G.applyInbox(Rb, { kind = "attacked", from = 9, fromName = "Inimigo", fromTag = "", win = false, loot = {}, lost = { inf1 = 400, tnk1 = 100 }, killed = {}, at = G.now() })
	ok(Rb.troops.inf1 == 900, "você perde a sua parte (100 de 400)")
	local rl = Rb._out and Rb._out[1]
	ok(rl and rl.kind == "reinfLost" and rl.to == 7001 and rl.lost.inf1 == 300 and rl.lost.tnk1 == 100 and rl.by == "Inimigo", "os reforços perdem a parte deles e quem mandou é avisado")
	ok(G.reinfIn(Rb)["7001"].troops.inf1 == 2700 and G.reinfIn(Rb)["7001"].troops.tnk1 == 900, "reforços diminuem")
	Rb._out = nil
	G.applyInbox(Ra, rl)
	ok(G.reinfOut(Ra)["7002"].troops.inf1 == 2700 and G.reinfOut(Ra)["7002"].troops.tnk1 == 900, "quem mandou vê as baixas")
	-- chamar de volta
	ok(G.act(Ra, "reinfRecall", { uid = 7002 }) == nil and Ra.troops.inf1 == 4700 and Ra.troops.tnk1 == 1900 and G.reinfAway(Ra) == 0, "chamar de volta devolve as tropas na hora")
	local gone = Ra._out and Ra._out[1]
	ok(gone and gone.kind == "reinfGone" and gone.to == 7002, "a base reforçada é avisada")
	Ra._out = nil
	G.applyInbox(Rb, gone)
	ok(G.reinfHere(Rb) == 0, "os reforços saem da base")
	ok(G.act(Ra, "reinfRecall", { uid = 7002 }) ~= nil, "nada para chamar de volta")
	-- baixa que chega depois da volta sai do quartel (sem duplicar tropas)
	G.applyInbox(Ra, { kind = "reinfLost", from = 7002, fromName = "Guarnecida", by = "X", lost = { inf1 = 50 } })
	ok(Ra.troops.inf1 == 4650, "baixa atrasada desconta das tropas")
	-- dispensar
	local _, r2 = G.reinfSend(Ra, 7002, "Guarnecida", { inf1 = 500 })
	G.applyInbox(Rb, { kind = "reinf", from = 7001, fromName = "Reforco", troops = r2.troops })
	ok(G.act(Rb, "reinfDismiss", { uid = 7001 }) == nil and G.reinfHere(Rb) == 0, "dispensar tira os reforços")
	local home = Rb._out and Rb._out[1]
	ok(home and home.kind == "reinfHome" and home.troops.inf1 == 500, "dispensados voltam para quem mandou")
	Rb._out = nil
	home.troops.inf1 = 99999 -- nunca volta mais do que foi
	G.applyInbox(Ra, home)
	ok(Ra.troops.inf1 == 4650 and G.reinfAway(Ra) == 0, "volta só o que tinha ido")
	-- limite de bases reforçadas ao mesmo tempo
	for i = 1, Data.REINF_MAX_OUT do
		G.reinfSend(Ra, 8000 + i, "B" .. i, { inf1 = 10 })
	end
	ok(G.reinfSend(Ra, 8100, "Mais", { inf1 = 10 }) ~= nil and G.reinfSend(Ra, 8001, "B1", { inf1 = 10 }) == nil, "limite de bases reforçadas (mais tropas para a mesma base pode)")
	G.reinfUndo(Ra, 8001, { inf1 = 20 })
	ok(G.reinfOut(Ra)["8001"] == nil, "entrega falhou: as tropas voltam")
	local good, where = jsonSafe(G.saveCopy(Ra), "reinf")
	ok(good, "save com reforços salvável " .. tostring(where))
	local act = nil
	for _, x in G.activities(Rb) do
		if x.id == "reinf" then
			act = x
		end
	end
	ok(act and act.open, "Reforços na Central de Atividades")
end

-- Território da Aliança (bandeiras)
do
	local fs = G.newState("Porta-Bandeira", 7301)
	local seed = fs.world.seed
	local h = fs.world.home
	local now = G.now()
	local R = Data.FLAG_R
	ok(G.flagCheck({}, "ACO", h.x, h.y, 1, seed, now) == nil, "primeira bandeira na base pode")
	ok(G.flagCheck({}, "ACO", 0, 5, 1, seed, now) ~= nil and G.flagCheck({}, "ACO", 1.5, 5, 1, seed, now) ~= nil, "fora do mapa ou quebrado recusa")
	local list = G.flagAdd({}, { id = "a1", tag = "ACO", x = h.x, y = h.y, at = now, exp = now + 3600, by = "X" }, now)
	ok(G.flagCheck(list, "ACO", h.x + 2, h.y, 20, seed, now) ~= nil, "bandeira própria muito perto recusa")
	ok(G.flagCheck(list, "ACO", h.x + 3, h.y + 3, 1, seed, now) ~= nil, "limite de bandeiras pelo número de membros")
	ok(G.flagCheck(list, "BRA", h.x + 2 * R, h.y, 20, seed, now) ~= nil, "não encosta no território de outra aliança")
	local far
	for dx = 2 * R + 1, 2 * R + 12 do
		if G.walkable(seed, h.x + dx, h.y) and h.x + dx <= Data.MAP then
			far = h.x + dx
			break
		end
	end
	if far then
		ok(G.flagCheck(list, "BRA", far, h.y, 20, seed, now) == nil, "longe o bastante, outra aliança pode")
	end
	ok(Data.flagMax(1) == 1 and Data.flagMax(10) == 3 and Data.flagMax(99) == 6, "bandeiras crescem com os membros")
	-- vencidas não contam
	local old = { { id = "v", tag = "BRA", x = h.x, y = h.y, at = now - 9e5, exp = now - 1 } }
	ok(G.flagCheck(old, "ACO", h.x, h.y, 1, seed, now) == nil and #G.flagAdd(old, { id = "n", tag = "ACO", x = h.x, y = h.y, exp = now + 1 }, now) == 1, "bandeira vencida sai do registro")
	-- recolher
	local e1 = G.flagRemove(list, "a1", "BRA", now)
	local e2, l2 = G.flagRemove(list, "a1", "ACO", now)
	ok(e1 ~= nil and e2 == nil and #l2 == 0 and G.flagRemove(list, "zz", "ACO", now) ~= nil, "só a própria aliança recolhe a bandeira")
	-- bônus com a base no território
	fs.alliance = "ACO"
	local g0, d0 = G.terr(fs, "gather"), G.terr(fs, "def")
	G.setFlags(fs, list)
	ok(G.inTerritory(fs) and math.abs(G.terr(fs, "gather") - g0 - Data.FLAG_BUFF.gather) < 1e-9 and math.abs(G.terr(fs, "def") - d0 - Data.FLAG_BUFF.def) < 1e-9, "base no território: bônus de coleta e defesa")
	ok(G.flagAt(fs, h.x + R, h.y) ~= nil and G.flagAt(fs, h.x + R + 1, h.y) == nil, "o território cobre o raio")
	fs.alliance = "BRA"
	ok(not G.inTerritory(fs), "território de outra aliança não dá bônus")
	fs.alliance = "ACO"
	list[1].exp = now - 1
	ok(not G.inTerritory(fs), "bandeira vencida não dá bônus")
	-- material
	fs.res.steel, fs.res.oil = 0, 0
	fs.b.hq.lvl = Data.FLAG_HQ
	ok(G.flagPay(fs) ~= nil, "sem material não finca")
	fs.res.steel, fs.res.oil = Data.FLAG_COST.steel, Data.FLAG_COST.oil
	ok(G.flagPay(fs) == nil and fs.res.steel == 0, "paga o material")
	G.flagRefund(fs)
	ok(fs.res.steel == Data.FLAG_COST.steel, "devolve se não gravar")
	ok(G.saveCopy(fs)._flags == nil, "bandeiras não vão para o save")
end

-- Caça ao Tesouro
do
	local ts = G.newState("Arqueóloga", 7401)
	G.tick(ts)
	ok(act(ts, "digFree") ~= nil, "Caça ao Tesouro trancada antes do QG")
	ts.b.hq.lvl = Data.DIG_HQ
	ok(act(ts, "digOpen") ~= nil, "sem mapa não abre")
	ok(act(ts, "digFree") == nil and ts.dig.maps == 1, "mapa grátis do dia")
	ok(act(ts, "digFree") ~= nil, "só um mapa grátis por dia")
	local e, r = act(ts, "digOpen")
	ok(e == nil and ts.dig.maps == 0 and ts.dig.site ~= nil, "abrir o mapa marca o esconderijo (" .. tostring(e) .. ")")
	local h = ts.world.home
	local d = math.sqrt((r.x - h.x) ^ 2 + (r.y - h.y) ^ 2)
	ok(d >= Data.DIG_DIST[1] - 1 and d <= Data.DIG_DIST[2] + 1 and G.walkable(ts.world.seed, r.x, r.y), "esconderijo em volta da base, em terra")
	ok(G.digPhase(ts) == "ready", "esperando os sapadores")
	ts.dig.maps = 1
	ok(act(ts, "digOpen") ~= nil, "um esconderijo de cada vez")
	ok(act(ts, "digSend") == nil and G.digPhase(ts) == "travel", "sapadores a caminho")
	ok(act(ts, "digSend") ~= nil, "não manda duas vezes")
	adv(G.digTravel(ts, r.x, r.y) + 1)
	ok(G.digPhase(ts) == "dig", "chegaram e estão cavando")
	local gems0, gold0, food0, steel0, oil0 = ts.gems, ts.res.gold, ts.res.food, ts.res.steel, ts.res.oil
	adv(Data.DIG_SECS + 1)
	G.tick(ts)
	ok(ts.dig.site == nil and ts.dig.last ~= nil and ts.stats.digs == 1, "o esconderijo foi aberto no tique do servidor")
	ok(ts.gems > gems0 or ts.res.gold > gold0 or ts.res.food > food0 or ts.res.steel > steel0 or ts.res.oil > oil0 or next(ts.dig.last.rew.items or {}) ~= nil, "o tesouro foi entregue")
	-- chances somam 100% e toda linha dá alguma coisa
	local sum = 0
	for _, p in G.digOdds(Data.DIG_TIERS) do
		sum += p
	end
	ok(math.abs(sum - 1) < 1e-9, "chances das qualidades somam 100%")
	local allGood = true
	for _, t in Data.DIG_LOOT do
		local ss = 0
		for _, p in G.digOdds(t) do
			ss += p
		end
		allGood = allGood and math.abs(ss - 1) < 1e-9
		for _, g in t do
			local rw = G.digRew(ts, g)
			allGood = allGood and next(rw) ~= nil
			if g.item then
				allGood = allGood and Data.ITEMS[g.item] ~= nil
			end
		end
	end
	ok(allGood and #Data.DIG_LOOT == #Data.DIG_TIERS, "tabelas do tesouro completas e com chances fechadas")
	ok(G.digPick(Data.DIG_TIERS, 0).id == 1 and G.digPick(Data.DIG_TIERS, 0.999).id == 3, "sorteio pelas chances")
	-- acelerar com diamantes
	act(ts, "digOpen")
	act(ts, "digSend")
	ts.gems = Data.DIG_RUSH_GEMS
	local e2 = act(ts, "digRush")
	ok(e2 == nil and ts.gems <= Data.DIG_RUSH_GEMS * 0 + (ts.dig.last.rew.gems or 0) and ts.dig.site == nil and ts.stats.digs == 2, "terminar na hora com diamantes")
	-- desistir
	ts.dig.maps = 1
	act(ts, "digOpen")
	ok(act(ts, "digDrop") == nil and ts.dig.site == nil, "desistir do esconderijo")
	-- novo dia: mapa grátis de novo
	adv(86400)
	ok(G.digFreeLeft(ts) == 1, "novo dia, novo mapa grátis")
	-- coleta acha mapas, com limite por dia
	ts.dig.maps = 0
	local found = 0
	ts.troops.inf1 = 100000
	local node
	for _, o in ts.world.objs do
		if o.k == "node" then
			node = o
		end
	end
	local hid = ts.heroes[1] and ts.heroes[1].id or "mascarenhas"
	for _ = 1, 60 do
		local before = ts.dig.maps
		ts.marches = {}
		act(ts, "march", { target = node.id, hero = hid, troops = { inf1 = 10 }, type = "gather" })
		if ts.dig.maps > before then
			found += 1
		end
	end
	ts.marches = {}
	ok(found >= 1 and found <= Data.DIG_GATHER_DAY, "coletas acham mapas, com limite por dia (" .. found .. ")")
	local list = G.activities(ts)
	local hub
	for _, a in list do
		if a.id == "treasure" then
			hub = a
		end
	end
	ok(hub ~= nil and hub.open, "Caça ao Tesouro na Central de Atividades")
end

-- Guerra das Nações
do
	local ns = G.newState("Patriota", 7501)
	G.tick(ns)
	G.track(ns, "kill", 3)
	ok(G.nwState(ns).pts == 0, "sem nação e sem QG, sem pontos de guerra")
	ns.b.hq.lvl = Data.NW_HQ
	ns.nation = "br"
	G.track(ns, "kill", 3)
	G.track(ns, "build")
	local d = G.nwState(ns)
	ok(d.pts == 3 * Data.NW_PTS.kill + Data.NW_PTS.build and d.pend == d.pts, "atividades somam pontos de guerra")
	local na, n, wk = G.nwTake(ns)
	ok(na == "br" and n == d.pts and wk == G.weekNum() and d.pend == 0, "o servidor recolhe os pontos pendentes")
	ok(select(2, G.nwTake(ns)) == 0, "recolher de novo não dá nada")
	-- baús
	ok(act(ns, "nwChest", { i = 1 }) ~= nil, "baú sem pontos suficientes recusa")
	d.pts = Data.NW_CHESTS[2].pts
	local gems0 = ns.gems
	ok(act(ns, "nwChest", { i = 1 }) == nil and act(ns, "nwChest", { i = 2 }) == nil, "abre os baús alcançados")
	ok(act(ns, "nwChest", { i = 2 }) ~= nil and act(ns, "nwChest", { i = 3 }) ~= nil and act(ns, "nwChest", { i = 9 }) ~= nil, "baú repetido, longe ou inexistente recusa")
	ok(ns.gems == gems0 and d.chests["1"] and d.chests["2"], "baús guardados por chave de texto")
	-- classificação
	local r = G.nwRank({ br = 50, us = 900, su = 900, fr = 10 })
	ok(r[1].id == "us" and r[2].id == "su" and r[3].id == "br" and r[5].id == "uk", "classificação com empate pela ordem das nações")
	ok(G.nwPlace({ br = 50, us = 900 }, "br") == 2, "colocação da nação")
	-- semana vira: resultado guardado e prêmio pela colocação
	local pts = d.pts
	adv(7 * 86400)
	d = G.nwState(ns)
	ok(d.pts == 0 and d.last and d.last.pts == pts and d.last.nation == "br" and next(d.chests) == nil, "semana nova guarda o resultado da anterior")
	ok(act(ns, "nwClaim") ~= nil, "sem o placar do servidor não recebe")
	ns._nwar = { week = G.weekNum(), t = {}, prev = { week = d.last.week, t = { br = 5000, us = 3000 } } }
	gems0 = ns.gems
	local e, res = act(ns, "nwClaim")
	ok(e == nil and res.place == 1 and ns.gems == gems0 + Data.NW_RANK_REW[1].gems, "prêmio do 1º lugar (" .. tostring(e) .. ")")
	ok(act(ns, "nwClaim") ~= nil, "prêmio da semana só uma vez")
	-- abaixo do mínimo não recebe
	d.last = { week = d.last.week, pts = Data.NW_MIN - 1, nation = "br" }
	d.claimed = -1
	ok(act(ns, "nwClaim") ~= nil, "abaixo do mínimo de pontos não recebe")
	-- placar falso vindo do cliente não é salvo
	ok(G.saveCopy(ns)._nwar == nil, "placar global não vai para o save")
	local hub
	for _, h in G.activities(ns) do
		if h.id == "nwar" then
			hub = h
		end
	end
	ok(hub and hub.open, "Guerra das Nações na Central de Atividades")
	ok(jsonSafe(G.saveCopy(ns), "s"), "estado da guerra grava no DataStore")
end

-- Forja de Campanha
do
	local fs = G.newState("Ferreira", 7601)
	G.tick(fs)
	fs.gear["trench:head"] = 2
	ok(act(fs, "forgeSalvage", { set = "trench", slot = "head" }) ~= nil, "forja trancada antes do QG")
	fs.b.hq.lvl = Data.FORGE_HQ
	-- uma peça em uso não pode ser desmontada
	fs.heroes[1].gear.head = "trench"
	ok(G.gearFree(fs, "trench", "head") == 1, "uma peça em uso, uma sobrando")
	ok(act(fs, "forgeSalvage", { set = "trench", slot = "head", n = 2 }) ~= nil, "não desmonta a peça em uso")
	ok(act(fs, "forgeSalvage", { set = "trench", slot = "head" }) == nil and fs.gear["trench:head"] == 1 and G.scrap(fs) == Data.FORGE_SALVAGE, "desmonta a sobrando e ganha Sucata")
	ok(act(fs, "forgeSalvage", { set = "trench", slot = "head" }) ~= nil, "sem sobra, não desmonta mais")
	ok(act(fs, "forgeSalvage", { set = "nada", slot = "head" }) ~= nil and act(fs, "forgeSalvage", { set = "trench", slot = "x" }) ~= nil and act(fs, "forgeSalvage", { set = "trench", slot = "head", n = 0 }) ~= nil, "pedidos inválidos recusam")
	-- forjar
	ok(act(fs, "forgeMake", { set = "armor", slot = "feet" }) ~= nil, "sem Sucata não forja")
	fs.scrap = Data.FORGE_COST.scrap
	fs.res.steel, fs.res.gold = Data.FORGE_COST.steel, Data.FORGE_COST.gold
	local e = act(fs, "forgeMake", { set = "armor", slot = "feet" })
	ok(e == nil and fs.gear["armor:feet"] == 1 and G.scrap(fs) == 0 and fs.res.steel == 0 and fs.res.gold == 0 and fs.stats.forged == 1, "forja a peça escolhida e cobra tudo (" .. tostring(e) .. ")")
	ok(G.forgeSpare(fs) == 1, "conta as peças sobrando")
	-- Sucata dos inimigos
	local before = G.scrap(fs)
	for _ = 1, 60 do
		G.track(fs, "kill")
	end
	ok(G.scrap(fs) > before and G.scrap(fs) <= before + 60 * Data.FORGE_KILL[2], "inimigos derrotados deixam Sucata às vezes")
	local hub
	for _, h in G.activities(fs) do
		if h.id == "forge" then
			hub = h
		end
	end
	ok(hub and hub.open, "Forja na Central de Atividades")
	ok(jsonSafe(G.saveCopy(fs), "s"), "estado da forja grava no DataStore")
end

-- Monumento da Vitória
do
	local ms = G.newState("Pedreira", 7701)
	G.tick(ms)
	ms.res.food = 1e7
	ms.res.gold = 1e7
	ok(act(ms, "monuGive", { r = "food" }) ~= nil, "monumento trancado antes do QG")
	ms.b.hq.lvl = Data.MONU_HQ
	ok(act(ms, "monuGive", { r = "nada" }) ~= nil, "recurso inválido recusa")
	local food0, gems0 = ms.res.food, ms.gems
	local e = act(ms, "monuGive", { r = "food" })
	ok(e == nil and ms.res.food == food0 - G.monuGift(ms, "food") and ms.gems == gems0 + Data.MONU_GIFT_REW.gems, "doação cobra o recurso e agradece (" .. tostring(e) .. ")")
	ok(G.monuGift(ms, "food") == Data.MONU_GIFT[1].perHq * Data.MONU_HQ, "doação cresce com o QG")
	for _ = 2, Data.MONU_DAY do
		act(ms, "monuGive", { r = "gold" })
	end
	local d = G.monuState(ms)
	ok(d.today == Data.MONU_DAY and d.n == Data.MONU_DAY and act(ms, "monuGive", { r = "food" }) ~= nil, "limite de doações por dia")
	local n, wk = G.monuTake(ms)
	ok(n == Data.MONU_DAY and wk == G.weekNum() and d.pend == 0 and G.monuTake(ms) == 0, "o servidor recolhe os blocos pendentes")
	-- etapas
	ok(G.monuStage(0) == 0 and G.monuStage(Data.MONU_STAGES[1].n) == 1 and G.monuStage(Data.MONU_STAGES[4].n + 5) == 4, "etapas pelo total de blocos")
	ok(act(ms, "monuClaim", { i = 1 }) ~= nil, "etapa não alcançada recusa")
	G.setMonument(ms, { week = G.weekNum(), n = 0 })
	G.setMonument(ms, { week = G.weekNum(), n = Data.MONU_STAGES[2].n })
	ok(G.monuTotal(ms) == Data.MONU_STAGES[2].n, "total global vem do servidor")
	local fx = false
	for _, ev in ms._ev or {} do
		if ev.fx and ev.fx.t == "monu" and ev.fx.stage == 2 then
			fx = true
		end
	end
	ok(fx, "avisa quando o monumento sobe de etapa")
	ok(act(ms, "monuClaim", { i = 1 }) == nil and act(ms, "monuClaim", { i = 2 }) == nil, "abre os baús das etapas alcançadas")
	ok(act(ms, "monuClaim", { i = 1 }) ~= nil and act(ms, "monuClaim", { i = 3 }) ~= nil and act(ms, "monuClaim", { i = 9 }) ~= nil, "baú repetido, longe ou inexistente recusa")
	ok(d.got["1"] and d.got["2"], "baús guardados por chave de texto")
	-- quem não doou o mínimo não recebe
	local ls = G.newState("Ausente", 7702)
	G.tick(ls)
	ls.b.hq.lvl = Data.MONU_HQ
	G.setMonument(ls, { week = G.weekNum(), n = 99999 })
	ok(act(ls, "monuClaim", { i = 1 }) ~= nil, "sem o mínimo de doações não recebe")
	-- dia e semana viram
	adv(86400)
	ok(G.monuState(ms).today == 0 and G.monuState(ms).n == Data.MONU_DAY, "dia novo libera doações e mantém a semana")
	adv(7 * 86400)
	d = G.monuState(ms)
	ok(d.n == 0 and next(d.got) == nil and G.monuTotal(ms) == 0, "semana nova recomeça o monumento")
	ok(G.saveCopy(ms)._monu == nil, "total global não vai para o save")
	local hub
	for _, h in G.activities(ms) do
		if h.id == "monu" then
			hub = h
		end
	end
	ok(hub and hub.open and hub.ready, "Monumento na Central de Atividades")
	ok(jsonSafe(G.saveCopy(ms), "s"), "estado do monumento grava no DataStore")
end

-- Bônus de Guerra (fundo de crescimento)
do
	local bs = G.newState("Poupador", 7801)
	G.tick(bs)
	ok(not G.fundOwned(bs) and G.fundReady(bs) == 0, "sem compra, nada a resgatar")
	ok(act(bs, "fundClaim", { i = 1 }) ~= nil, "sem compra não resgata")
	bs.b.hq.lvl = 9
	ok(G.canBuy(bs, Data.FUND_KEY) == nil, "Bônus à venda")
	local okb = G.grantProduct(bs, Data.FUND_KEY, "rcpt-fund-1")
	ok(okb and G.fundOwned(bs) and G.canBuy(bs, Data.FUND_KEY) ~= nil, "compra entregue uma vez só")
	ok(G.fundReady(bs) == 3, "marcos já passados ficam prontos (QG 5, 7 e 9)")
	local gems0 = bs.gems
	ok(act(bs, "fundClaim", { i = 1 }) == nil and bs.gems == gems0 + Data.FUND_STEPS[1].gems, "resgata o primeiro marco")
	ok(act(bs, "fundClaim", { i = 1 }) ~= nil and act(bs, "fundClaim", { i = 4 }) ~= nil and act(bs, "fundClaim", { i = 99 }) ~= nil, "repetido, QG baixo ou inexistente recusa")
	gems0 = bs.gems
	local e, res = act(bs, "fundClaimAll")
	ok(e == nil and res.rew.gems == Data.FUND_STEPS[2].gems + Data.FUND_STEPS[3].gems and bs.gems == gems0 + res.rew.gems, "resgatar tudo junta os marcos prontos")
	ok(act(bs, "fundClaimAll") ~= nil and G.fundReady(bs) == 0, "nada mais até o próximo marco")
	bs.b.hq.lvl = 25
	ok(G.fundReady(bs) == #Data.FUND_STEPS - 3, "QG alto libera o resto")
	ok(bs.fund["1"] and jsonSafe(G.saveCopy(bs), "s"), "marcos guardados por chave de texto")
	local hub
	for _, h in G.activities(bs) do
		if h.id == "fund" then
			hub = h
		end
	end
	ok(hub and hub.ready, "Bônus na Central de Atividades")
end

-- Ranking de Alianças
do
	local r = G.allyRank({ { name = "A", tag = "XX", power = 100 }, { name = "B", tag = "YY", power = 300 }, { name = "C", tag = "XX", power = 250 }, { name = "D", tag = "", power = 999 }, { name = "E", power = 50 } })
	ok(#r == 2 and r[1].tag == "XX" and r[1].power == 350 and r[1].n == 2 and r[1].best == "C", "soma o poder dos membros da aliança")
	ok(r[2].tag == "YY" and r[2].power == 300, "segunda aliança")
	ok(#G.allyRank(nil) == 0 and #G.allyRank({}) == 0, "ranking vazio não quebra")
	local t = G.allyRank({ { name = "A", tag = "BB", power = 10 }, { name = "B", tag = "AA", power = 5 }, { name = "C", tag = "AA", power = 5 } })
	ok(t[1].tag == "AA" and t[2].tag == "BB", "desempate por mais membros")
end

-- Defesa Antiaérea
do
	local fs = G.newState("Artilheira", 7901)
	G.tick(fs)
	ok(act(fs, "flakStart") ~= nil, "antiaérea trancada antes do QG")
	fs.b.hq.lvl = Data.FLAK_HQ
	ok(act(fs, "flakEnd", { shots = {} }) ~= nil, "terminar sem onda recusa")
	local e, w = act(fs, "flakStart")
	ok(e == nil and w.seed and G.flakLeft(fs) == Data.FLAK_WAVES - 1, "começa a onda e gasta uma do dia (" .. tostring(e) .. ")")
	local e2, w2 = act(fs, "flakStart")
	ok(e2 == nil and w2.seed == w.seed and G.flakLeft(fs) == Data.FLAK_WAVES - 1, "reconectar continua a mesma onda")
	local planes = G.flakPlanes(w.seed)
	ok(#planes == Data.FLAK_PLANES and G.flakPlanes(w.seed)[3].y == planes[3].y, "aviões iguais para a mesma semente")
	-- tiros certeiros: cada avião no meio do céu, mirando à frente
	local order = {}
	for i, p in planes do
		table.insert(order, { i = i, tm = p.t0 + (Data.FLAK_SPAN / 2) / p.v })
	end
	table.sort(order, function(a, b)
		return a.tm < b.tm
	end)
	local shots, last = {}, -1
	for _, o in order do
		local p = planes[o.i]
		local t = math.max(last + 0.4, o.tm - Data.FLAK_FLIGHT)
		local x = G.flakX(p, t + Data.FLAK_FLIGHT)
		if x then
			table.insert(shots, { t = t, x = x, y = p.y })
			last = t
		end
	end
	-- tiro no lugar do avião (sem mirar à frente) erra quando ele é rápido
	local p1 = planes[1]
	local tA = p1.t0 + 2
	local _, miss = G.flakHits({ p1 }, { { t = tA, x = G.flakX(p1, tA), y = p1.y } })
	ok(miss == (p1.v * Data.FLAK_FLIGHT <= Data.FLAK_R and 1 or 0), "a granada leva tempo para chegar")
	adv(30)
	ok(act(fs, "flakEnd", { shots = { { t = 40, x = 0, y = 40 } } }) ~= nil, "tiro no futuro recusa")
	e, w = act(fs, "flakStart")
	ok(e == nil and w.seed ~= nil, "a onda continua depois do tiro recusado? não: começa a próxima")
	planes = G.flakPlanes(w.seed)
	shots, last = {}, -1
	order = {}
	for i, p in planes do
		table.insert(order, { i = i, tm = p.t0 + (Data.FLAK_SPAN / 2) / p.v })
	end
	table.sort(order, function(a, b)
		return a.tm < b.tm
	end)
	for _, o in order do
		local p = planes[o.i]
		local t = math.max(last + 0.4, o.tm - Data.FLAK_FLIGHT)
		local x = G.flakX(p, t + Data.FLAK_FLIGHT)
		if x then
			table.insert(shots, { t = t, x = x, y = p.y })
			last = t
		end
	end
	adv(Data.FLAK_DUR)
	local gold0, gems0 = fs.res.gold, fs.gems
	local e3, r3 = act(fs, "flakEnd", { shots = shots })
	ok(e3 == nil and r3.kills >= Data.FLAK_PLANES - 1, "tiros certeiros derrubam os bombardeiros (" .. tostring(e3) .. ", " .. tostring(r3 and r3.kills) .. ")")
	ok(fs.res.gold == gold0 + r3.kills * Data.FLAK_GOLD * Data.FLAK_HQ and (r3.kills < Data.FLAK_PLANES or fs.gems == gems0 + Data.FLAK_ALL_GEMS), "ouro por avião e diamantes se derrubar todos")
	ok(act(fs, "flakEnd", { shots = shots }) ~= nil, "não dá para mandar a mesma onda duas vezes")
	-- recarga, munição e tiros malformados
	e, w = act(fs, "flakStart")
	ok(e == nil and G.flakLeft(fs) == 0, "terceira onda do dia")
	adv(Data.FLAK_DUR)
	ok(act(fs, "flakEnd", { shots = { { t = 5, x = 0, y = 40 }, { t = 5.1, x = 0, y = 40 } } }) ~= nil, "tiro antes da recarga recusa")
	ok(act(fs, "flakStart") ~= nil, "acabaram as ondas de hoje")
	adv(86400)
	ok(G.flakLeft(fs) == Data.FLAK_WAVES, "dia novo, ondas novas")
	e, w = act(fs, "flakStart")
	adv(Data.FLAK_DUR)
	local many = {}
	for i = 1, Data.FLAK_AMMO + 1 do
		table.insert(many, { t = i * 0.5, x = 0, y = 40 })
	end
	ok(act(fs, "flakEnd", { shots = many }) ~= nil, "mais tiros que a munição recusa")
	e, w = act(fs, "flakStart")
	adv(Data.FLAK_DUR)
	ok(act(fs, "flakEnd", { shots = { { t = "x", x = 0, y = 0 } } }) ~= nil, "tiro malformado recusa")
	e, w = act(fs, "flakStart")
	adv(Data.FLAK_DUR)
	local e4, r4 = act(fs, "flakEnd", { shots = { { t = 1, x = 500, y = 40 } } })
	ok(e4 == nil and r4.kills == 0, "tiro fora do céu não acerta nada")
	ok(fs.stats.flak >= Data.FLAK_PLANES - 1 and jsonSafe(G.saveCopy(fs), "s"), "estado da antiaérea grava no DataStore")
	local hub
	for _, h in G.activities(fs) do
		if h.id == "flak" then
			hub = h
		end
	end
	ok(hub and hub.open, "Antiaérea na Central de Atividades")
end

-- Oficina de Blindados
do
	local fs = G.newState("Mecânica", 7902)
	G.tick(fs)
	ok(act(fs, "wsUp", { id = "willys" }) ~= nil and G.wsParts(fs) == 0, "oficina trancada antes do QG")
	fs.b.hq.lvl = AR.WS_HQ
	ok(G.wsParts(fs) == AR.WS_START and G.wsLine(fs) == 0, "presente inicial de Peças ao abrir")
	ok(act(fs, "wsCollect") ~= nil, "linha vazia não coleta")
	ok(act(fs, "wsUp", { id = "markv" }) ~= nil, "Mark V ainda trancado no QG " .. AR.WS_HQ)
	ok(act(fs, "wsUp", { id = "tiger" }) ~= nil and act(fs, "wsUp", { id = 5 }) ~= nil, "veículo inválido recusa")
	fs.res.gold = 10 ^ 7
	local atk0, march0 = G.terr(fs, "atk"), G.terr(fs, "march")
	local e = act(fs, "wsUp", { id = "willys" })
	ok(e == nil and G.wsLevel(fs, "willys") == 1 and G.wsParts(fs) == AR.WS_START - AR.WS_PARTS[1], "monta o jipe (" .. tostring(e) .. ")")
	ok(math.abs(G.terr(fs, "march") - march0 - AR.VEHICLE_BY_ID.willys.per) < 1e-9 and G.terr(fs, "atk") == atk0, "bônus de marcha entra no exército")
	ok(fs.ws.show == "willys" and fs.stats.ws == 1, "primeiro veículo vai desfilar")
	ok(act(fs, "wsUp", { id = "willys" }) ~= nil, "sem Peças não melhora")
	adv(AR.WS_RATE * 3 + 10)
	ok(G.wsLine(fs) == 3, "linha fabrica uma Peça por hora")
	local e2, r2 = act(fs, "wsCollect")
	ok(e2 == nil and r2.n == 3 and G.wsLine(fs) == 0 and G.wsNext(fs) > AR.WS_RATE - 20, "coleta e mantém o relógio da linha")
	adv(AR.WS_RATE * 50)
	ok(G.wsLine(fs) == AR.WS_CAP, "linha para quando enche")
	act(fs, "wsCollect")
	ok(G.wsLine(fs) == 0 and G.wsNext(fs) == AR.WS_RATE, "linha cheia recomeça do zero")
	fs.gems = 1000
	ok(act(fs, "wsBuy", { n = AR.WS_BUY_DAY + 1 }) ~= nil, "não compra acima do limite do dia")
	local p0 = G.wsParts(fs)
	ok(act(fs, "wsBuy", { n = 5 }) == nil and G.wsParts(fs) == p0 + 5 and fs.gems == 1000 - 5 * AR.WS_GEMS, "compra Peças com diamantes")
	ok(act(fs, "wsBuy", { n = AR.WS_BUY_DAY }) ~= nil, "limite diário conta o que já comprou")
	fs.gems = 0
	ok(act(fs, "wsBuy", { n = 1 }) ~= nil, "sem diamantes não compra")
	ok(act(fs, "wsShow", { id = "t34" }) ~= nil and act(fs, "wsShow", { id = "xx" }) ~= nil, "só desfila veículo montado")
	ok(act(fs, "wsShow", { id = "" }) == nil and fs.ws.show == "", "pode tirar o veículo do desfile")
	fs.b.hq.lvl = 15
	fs.ws.parts = 10 ^ 4
	for _ = 1, AR.WS_MAX + 2 do
		act(fs, "wsUp", { id = "t34" })
	end
	ok(G.wsLevel(fs, "t34") == AR.WS_MAX and G.wsCost(fs, "t34") == nil, "para no nível máximo")
	ok(math.abs(G.wsBonus(fs, "atk") - AR.VEHICLE_BY_ID.t34.per * AR.WS_MAX) < 1e-9, "bônus de ataque do T-34 no máximo")
	fs.ws.lv.m48 = 99
	ok(G.wsLevel(fs, "m48") == AR.WS_MAX and math.abs(G.wsBonus(fs, "hp") - AR.VEHICLE_BY_ID.m48.per * AR.WS_MAX) < 1e-9, "nível corrompido fica preso no máximo")
	ok(jsonSafe(G.saveCopy(fs), "s"), "oficina grava no DataStore")
	local hub
	for _, h in G.activities(fs) do
		if h.id == "ws" then
			hub = h
		end
	end
	ok(hub and hub.open and hub.ready, "Oficina na Central de Atividades")
end

-- Caça aos Submarinos
do
	local SD = G.SeaData
	local fs = G.newState("Almirantado", 7903)
	G.tick(fs)
	ok(act(fs, "seaNew") ~= nil, "caçada trancada antes do QG")
	fs.b.hq.lvl = SD.SEA_HQ
	-- a frota cabe, não se sobrepõe e não encosta
	local good = true
	for seed = 1, 40 do
		local lay = G.seaLay(G.U and G.U.rng(seed) or nil)
		local count = 0
		for i = 1, #lay do
			local c = string.sub(lay, i, i)
			if c ~= "0" then
				count += 1
				local x, y = (i - 1) % SD.SEA_W, (i - 1) // SD.SEA_W
				for dy = -1, 1 do
					for dx = -1, 1 do
						local nx, ny = x + dx, y + dy
						if nx >= 0 and ny >= 0 and nx < SD.SEA_W and ny < SD.SEA_H then
							local o = string.sub(lay, ny * SD.SEA_W + nx + 1, ny * SD.SEA_W + nx + 1)
							if o ~= "0" and o ~= c then
								good = false
							end
						end
					end
				end
			end
		end
		local need = 0
		for _, sh in SD.SEA_FLEET do
			need += sh.len
		end
		if #lay ~= SD.SEA_W * SD.SEA_H or count ~= need then
			good = false
		end
		for idx, sh in SD.SEA_FLEET do
			if #G.seaShip(lay, idx) ~= sh.len then
				good = false
			end
		end
	end
	ok(good, "frota espalhada sem sobrepor nem encostar")
	local e, r = act(fs, "seaNew")
	ok(e == nil and r.resumed == false and G.seaLeft(fs) == SD.SEA_DAY - 1 and #fs.sea.grid == SD.SEA_W * SD.SEA_H, "começa a caçada (" .. tostring(e) .. ")")
	local e2, r2 = act(fs, "seaNew")
	ok(e2 == nil and r2.resumed and G.seaLeft(fs) == SD.SEA_DAY - 1, "caçada em andamento continua sem gastar outra")
	ok(act(fs, "seaFire", { i = 0 }) ~= nil and act(fs, "seaFire", { i = 65 }) ~= nil and act(fs, "seaFire", { i = 1.5 }) ~= nil and act(fs, "seaFire", { i = "x" }) ~= nil, "casa inválida recusa")
	-- água e acerto conferidos contra a frota escondida
	local hidden = fs._sea
	local water, shipCell
	for i = 1, #hidden do
		if string.sub(hidden, i, i) == "0" and not water then
			water = i
		elseif string.sub(hidden, i, i) == "4" and not shipCell then
			shipCell = i
		end
	end
	local g0 = fs.res.gold
	local e3, r3 = act(fs, "seaFire", { i = water })
	ok(e3 == nil and r3.hit == false and string.sub(fs.sea.grid, water, water) == "o" and fs.res.gold == g0, "tiro na água")
	ok(act(fs, "seaFire", { i = water }) ~= nil, "não atira duas vezes na mesma casa")
	local e4, r4 = act(fs, "seaFire", { i = shipCell })
	ok(e4 == nil and r4.hit and not r4.sunk and fs.res.gold == g0 + SD.SEA_GOLD * SD.SEA_HQ, "acerto dá ouro")
	local gems0 = fs.gems
	local rest = G.seaShip(hidden, 4)
	local last
	for _, j in rest do
		if j ~= shipCell then
			local _, rr = act(fs, "seaFire", { i = j })
			last = rr
		end
	end
	ok(last and last.sunk == 4 and #last.cells == SD.SEA_FLEET[4].len and fs.gems == gems0 + SD.SEA_SINK_GEMS and fs.sea.sunk == 1 and fs.stats.seaSunk == 1, "afunda o submarino")
	ok(string.sub(fs.sea.grid, shipCell, shipCell) == "#", "casas do navio afundado marcadas")
	-- afunda o resto: vitória
	for idx in SD.SEA_FLEET do
		if idx ~= 4 then
			for _, j in G.seaShip(hidden, idx) do
				local _, rr = act(fs, "seaFire", { i = j })
				last = rr
			end
		end
	end
	ok(last and last.over == "won" and fs.sea.state == "won" and fs._sea == "" and fs.sea.best == #SD.SEA_FLEET, "frota inteira afundada vence a caçada")
	ok(act(fs, "seaFire", { i = 2 }) ~= nil, "caçada encerrada não aceita tiro")
	-- segunda caçada: munição acaba
	local e5 = act(fs, "seaNew")
	ok(e5 == nil and G.seaLeft(fs) == 0, "segunda caçada do dia")
	local h2 = fs._sea
	local shots = 0
	local fin
	for i = 1, #h2 do
		if string.sub(h2, i, i) == "0" and shots < SD.SEA_SHOTS then
			local _, rr = act(fs, "seaFire", { i = i })
			fin = rr
			shots += 1
		end
	end
	ok(fin and fin.over == "lost" and fs.sea.state == "lost" and #fin.left > 0 and string.find(fs.sea.grid, "s") ~= nil, "munição acabou: mostra os navios que escaparam")
	ok(act(fs, "seaNew") ~= nil, "acabaram as caçadas de hoje")
	adv(86400)
	ok(G.seaLeft(fs) == SD.SEA_DAY, "dia novo, caçadas novas")
	ok(jsonSafe(G.saveCopy(fs), "s"), "caçada grava no DataStore")
	local hub
	for _, h in G.activities(fs) do
		if h.id == "sea" then
			hub = h
		end
	end
	ok(hub and hub.open and hub.ready, "Caça aos Submarinos na Central de Atividades")
end

-- Idioma: Português / English
do
	local s = G.newState("Lang", 77)
	ok(s.settings.lang == nil, "idioma começa sem escolha (o cliente pergunta)")
	ok(act(s, "setting", { key = "lang", value = "en" }) == nil and s.settings.lang == "en", "escolhe inglês")
	ok(act(s, "setting", { key = "lang", value = "pt" }) == nil and s.settings.lang == "pt", "volta ao português")
	ok(act(s, "setting", { key = "lang", value = "es" }) == nil and s.settings.lang == "es", "escolhe espanhol")
	ok(act(s, "setting", { key = "lang", value = "pt" }) == nil and s.settings.lang == "pt", "volta ao português de novo")
	ok(act(s, "setting", { key = "lang", value = "fr" }) ~= nil and s.settings.lang == "pt", "idioma desconhecido recusado")
	ok(act(s, "setting", { key = "lang", value = true }) ~= nil, "idioma precisa ser texto")
	-- tradutor do cliente
	local L = require("../src/client/Lang")
	L.setDict({
		["Coletar"] = "Collect",
		["Ouro"] = "Gold",
		["Nível {}"] = "Level {}",
		["Você recebeu {} de {}"] = "You got {} of {}",
		["Oficina de Blindados"] = "Armor Workshop",
		["Precisa do QG {}"] = "Requires HQ {}",
		["º lugar"] = "º place",
		[" de "] = " of ",
	})
	ok(L.t("Coletar") == "Coletar", "em português nada muda")
	L.lang = "en"
	ok(L.t("Coletar") == "Collect", "texto exato")
	ok(L.t("  Coletar ") == "  Collect ", "espaços nas pontas")
	ok(L.t("Nível 7") == "Level 7", "modelo com número")
	ok(L.t("Você recebeu 500 de Ouro") == "You got 500 of Gold", "modelo traduz os pedaços: " .. L.t("Você recebeu 500 de Ouro"))
	ok(L.t("Nível 3\nColetar") == "Level 3\nCollect", "várias linhas")
	ok(L.t("🛠️ Oficina de Blindados · Nível 2") == "🛠️ Armor Workshop · Level 2", "partes com ponto: " .. L.t("🛠️ Oficina de Blindados · Nível 2"))
	ok(L.t("Ourives") == "Ourives", "não troca pedaço no meio de palavra")
	ok(L.t("1.234") == "1,234" and L.t("42,5K") == "42.5K" and L.t("2,5×") == "2.5×", "números no jeito inglês: " .. L.t("42,5K"))
	ok(L.t("1.234.567 Ouro") == "1,234,567 Gold", "milhares em inglês: " .. L.t("1.234.567 Ouro"))
	ok(L.t("Comandante123") == "Comandante123", "nome desconhecido fica igual")
	ok(L.t("Mascarenhas de Moraes") == "Mascarenhas de Moraes", "pedaço curto não troca dentro de nomes")
	ok(L.t("Ouro: 2º lugar") == "Gold: 2nd place", "ordinal em inglês: " .. L.t("Ouro: 2º lugar"))
	ok(L.t("13º lugar") == "13th place" and L.t("21º lugar") == "21st place", "ordinais 13th e 21st")
	-- espanhol: outro dicionário, números como no português
	L.setDict({ ["Coletar"] = "Recolectar", ["Nível {}"] = "Nivel {}", ["º lugar"] = "º lugar" }, "es")
	L.lang = "es"
	L.loaded = false
	ok(L.t("Coletar") == "Recolectar" and L.t("Nível 1.500") == "Nivel 1.500", "espanhol: " .. L.t("Nível 1.500"))
	ok(L.t("2º lugar") == "2º lugar", "espanhol mantém o ordinal")
	L.lang = "en"
	L.loaded = false
	ok(L.t("Coletar") == "Collect", "inglês continua com o seu dicionário")
	ok(L.guess("es-mx") == "es" and L.guess("pt-br") == "pt" and L.guess("en-us") == "en" and L.guess("fr-fr") == "en", "palpite pelo idioma da conta")
	L.lang = "pt"
	-- o dicionário de verdade: todo modelo tem os mesmos marcadores {} que o original
	local bad, total, totalEs = 0, 0, 0
	for _, f in { "EN1", "EN2", "EN3", "EN4", "EN5", "EN6", "ES1", "ES2", "ES3", "ES4", "ES5", "ES6" } do
		local okReq, part = pcall(require, "../src/client/Locale/" .. f)
		if okReq and type(part) == "table" then
			for pt, en in part do
				if string.sub(f, 1, 2) == "ES" then
					totalEs += 1
				else
					total += 1
				end
				local _, a = string.gsub(pt, "{}", "")
				local _, b = string.gsub(en, "{}", "")
				if a ~= b then
					bad += 1
					print("marcadores diferentes: " .. pt)
				end
			end
		end
	end
	ok(total > 3000, "dicionário inglês carregado: " .. total)
	ok(totalEs > 3000, "dicionário espanhol carregado: " .. totalEs)
	ok(bad == 0, "marcadores {} iguais nas traduções")
end

-- Painel do Dono (atalhos de teste; o servidor só deixa o dono usar)
do
	local d = G.newState("Dono")
	ok(G.act(d, "dev", { op = "res" }) ~= nil, "dev não é ação comum de G.act")
	local f0 = d.res.food
	ok(G.devApply(d, "res") == nil and d.res.food == f0 + 1000000 and d.gems >= 50000, "dev: recursos")
	-- obra em andamento termina na hora
	ok(G.act(d, "build", { slot = "hq" }) == nil, "dev: começa obra")
	local lv = d.b.hq.lvl
	ok(G.devApply(d, "timers") == nil and d.b.hq.lvl == lv + 1, "dev: terminar tempos conclui a obra")
	ok(G.devApply(d, "hq") == nil and d.b.hq.lvl == 3, "dev: QG sobe 1")
	ok(G.devApply(d, "all") == nil and d.b.command and d.b.command.lvl == 3, "dev: prédios liberados no nível do QG")
	local function vl(pts)
		local l = 0
		for i, need in Data.VIP_PTS do
			if pts >= need then
				l = i - 1
			end
		end
		return l
	end
	local v0 = vl(d.vip.pts)
	ok(G.devApply(d, "vip") == nil and vl(d.vip.pts) == v0 + 1, "dev: VIP sobe 1")
	local i0 = d.troops.inf3 or 0
	ok(G.devApply(d, "troops") == nil and d.troops.inf3 == i0 + 2000, "dev: tropas")
	ok(G.devApply(d, "items") == nil and (d.items.sp480 or 0) >= 10, "dev: itens")
	-- ataque simulado chega em 6 s
	local n0 = #d.incoming
	ok(G.devApply(d, "raid") == nil and #d.incoming == n0 + 1 and d.incoming[#d.incoming].arrive == G.now() + 6, "dev: ataque simulado")
	ok(G.devApply(d, "nada") ~= nil and G.devApply(d, 5) ~= nil, "dev: atalho inválido recusado")
	for _ = 1, 30 do
		G.devApply(d, "hq")
	end
	ok(d.b.hq.lvl == Data.BUILDINGS.hq.max and G.devApply(d, "hq") ~= nil, "dev: QG para no máximo")
end

-- Telégrafo Morse
do
	local realNow = G.now
	local t = 7000000
	G.now = function()
		return t
	end
	ok(G.morseOf("SOS") == ".../---/...", "SOS em Morse")
	local n = 0
	for _ in Data.MORSE do
		n += 1
	end
	ok(n == 26, "alfabeto completo")
	for _, w in Data.MORSE_WORDS do
		assert(not string.find(w.w, "[^A-Z]"), "palavra só com A-Z: " .. w.w)
	end
	ok(true, "palavras transmissíveis")
	local st = G.newState("Telegrafista", 1837)
	st.b.hq.lvl = 1
	ok(G.act(st, "morseSend", { code = "..." }) ~= nil and G.morseReady(st) == 0, "telégrafo fechado antes do QG 2")
	st.b.hq.lvl = 3
	ok(G.morseReady(st) == 1, "mensagem do dia pronta")
	ok(G.act(st, "morseSend", { code = "abc" }) ~= nil and G.act(st, "morseSend", { code = 5 }) ~= nil, "só pontos, traços e barras")
	local word = G.morseWord().w
	local right = G.morseOf(word)
	local wrong = (string.gsub(right, "^[%.%-]+", "........"))
	local e1 = G.act(st, "morseSend", { code = wrong })
	ok(e1 ~= nil and string.find(e1, "letra 1") ~= nil, "aponta a letra errada")
	local g0, gem0 = st.res.gold, st.gems
	local e2, r2 = G.act(st, "morseSend", { code = right })
	ok(e2 == nil and st.gems - gem0 == Data.MORSE_GEMS and st.res.gold - g0 >= Data.MORSE_GOLD * 3 * 0.99 and r2.rew.gems == Data.MORSE_GEMS, "transmissão certa dá prêmio")
	ok(G.act(st, "morseSend", { code = right }) ~= nil and G.morseReady(st) == 0 and st.stats.morse == 1, "uma por dia")
	t += 86400
	ok(G.morseReady(st) == 1, "palavra nova no dia seguinte")
	G.now = realNow
end
-- avisos de recursos novos por nível do QG
do
	local hqs = { range = Data.RANGE_HQ, morse = Data.MORSE_HQ, airdrop = Data.AIRDROP_HQ, boss = Data.BOSS_HQ, villages = Data.VIL_HQ, parade = Data.PARADE_HQ, convoy = Data.CONVOY_HQ, chron = Data.CHRON_HQ, bonds = Data.BOND_HQ, air = Data.AIR_HQ, alliance = Data.ASSIST_HQ, reinf = Data.REINF_HQ, flags = Data.FLAG_HQ, treasure = Data.DIG_HQ, nwar = math.max(Data.NW_HQ, G.featureHq("nwar")), forge = Data.FORGE_HQ, monu = Data.MONU_HQ, flak = Data.FLAK_HQ, ws = AR.WS_HQ, sea = G.SeaData.SEA_HQ }
	local good = true
	for _, u in Data.UNLOCKS do
		local want = hqs[u.tab or u.go]
		if want and want ~= u.hq then
			good = false
			print("  aviso fora do nível: " .. u.name)
		end
	end
	ok(good, "avisos de recurso novo batem com o nível que libera")
end
-- Sala de Criptografia
do
	ok(G.caesar("ABC XYZ", 3) == "DEF ABC", "cifra de César")
	ok(G.caesar(G.caesar("TORA TORA", 11), 26 - 11) == "TORA TORA", "decifra voltando o rotor")
	for _, c in Data.CIPHERS do
		assert(not string.find(c.msg, "[^A-Z ]"), "mensagem só com letras sem acento: " .. c.msg)
	end
	ok(true, "mensagens cifráveis (A-Z e espaço)")
	local st = G.newState("Turing", 1912)
	st.b.hq.lvl = 3
	ok(G.cipherReady(st) == 1, "mensagem do dia pronta")
	local c, shift = G.cipherOf(G.dayNum())
	ok(c ~= nil and shift >= 1 and shift <= 25, "mensagem e deslocamento do dia")
	local wrong = (26 - shift + 1) % 26
	ok(G.act(st, "cipherSolve", { shift = wrong }) ~= nil, "posição errada não decifra")
	ok(G.act(st, "cipherSolve", { shift = 99 }) ~= nil, "posição inválida")
	local g0 = st.gems
	local err = G.act(st, "cipherSolve", { shift = (26 - shift) % 26 })
	ok(err == nil and st.gems - g0 == Data.CIPHER_GEMS and G.cipherReady(st) == 0, "decifra e ganha o prêmio")
	ok(G.act(st, "cipherSolve", { shift = (26 - shift) % 26 }) ~= nil, "uma mensagem por dia")
	ok(st.stats.ciphers == 1, "conquista conta as mensagens")
	local seen = {}
	for d = 0, #Data.CIPHERS - 1 do
		seen[G.cipherOf(20000 + d).msg] = true
	end
	local cnt = 0
	for _ in seen do
		cnt += 1
	end
	ok(cnt == #Data.CIPHERS, "todas as mensagens aparecem num ciclo")
end
-- Defesa da base: incêndio depois de perder
do
	local realNow = G.now
	local t = 2000000
	G.now = function()
		return t
	end
	local st = G.newState("Cerco", 1940)
	st.b.hq.lvl = 6
	st.shieldUntil = 0
	st.shield = 0
	for k in st.troops do
		st.troops[k] = 0
	end
	st.nextRaid = t - 1
	G.tick(st)
	ok(#st.incoming == 1, "ofensiva rival a caminho")
	st.incoming[1].troops = { inf3 = 5000, tnk3 = 2000 }
	local p0 = G.terr(st, "prod")
	t += 31
	st._ev = {}
	G.tick(st)
	local fx
	for _, e in st._ev do
		if e.fx and e.fx.t == "siege" then
			fx = e.fx
		end
	end
	ok(fx and fx.def == false and fx.tier == 3, "defesa perdida pede a animação do cerco")
	ok(G.burning(st), "base pega fogo")
	ok(math.abs((p0 - G.terr(st, "prod")) - Data.FIRE_PROD) < 1e-9, "fogo corta a produção")
	ok(G.act(st, "extinguish") == nil and not G.burning(st), "apaga o incêndio")
	ok(math.abs(G.terr(st, "prod") - p0) < 1e-9, "produção volta ao normal")
	ok(G.act(st, "extinguish") ~= nil, "nada para apagar")
	st.burnUntil = t + 10
	t += 11
	ok(not G.burning(st), "o fogo apaga sozinho com o tempo")
	-- defesa vencida: animação sem fogo
	st.troops.inf3 = 200000
	st.troops.tnk3 = 50000
	st.nextRaid = t - 1
	G.tick(st)
	if #st.incoming > 0 then
		st.incoming[1].troops = { inf1 = 10 }
		t += 31
		st._ev = {}
		G.tick(st)
		fx = nil
		for _, e in st._ev do
			if e.fx and e.fx.t == "siege" then
				fx = e.fx
			end
		end
		ok(fx and fx.def == true and not G.burning(st), "defesa vencida: sem incêndio")
	end
	G.now = realNow
end
-- Ponte Aérea
do
	local realNow = G.now
	local t = 1000000
	G.now = function()
		return t
	end
	local st = G.newState("Berlim", 1948)
	st.b.hq.lvl = 2
	t += Data.AIRDROP_EVERY * 2
	G.tick(st)
	ok(#st.airdrop.list == 0, "QG baixo: sem caixas")
	st.b.hq.lvl = 5
	t += Data.AIRDROP_EVERY - 1
	G.tick(st)
	ok(#st.airdrop.list == 0 and G.airdropNext(st) == 1, "caixa chega a cada 2 h")
	t += 1
	G.tick(st)
	ok(#st.airdrop.list == 1, "primeira caixa caiu")
	t += Data.AIRDROP_EVERY * 10
	G.tick(st)
	ok(#st.airdrop.list == Data.AIRDROP_MAX, "no máximo " .. Data.AIRDROP_MAX .. " caixas no chão")
	local spots = {}
	local okSpots = true
	for _, c in st.airdrop.list do
		if spots[c.spot] or c.spot < 1 or c.spot > Data.AIRDROP_SPOTS then
			okSpots = false
		end
		spots[c.spot] = true
	end
	ok(okSpots, "cada caixa num lugar de pouso diferente")
	ok(G.airdropNext(st) == Data.AIRDROP_EVERY, "chão cheio: relógio parado")
	local first = st.airdrop.list[1].id
	ok(G.act(st, "airdropOpen", { id = 99999 }) ~= nil, "caixa que não existe")
	ok(G.act(st, "airdropOpen", { id = "x" }) ~= nil, "id inválido")
	local err, res = G.act(st, "airdropOpen", { id = first })
	ok(err == nil and #res.picks == 1 and #st.airdrop.list == Data.AIRDROP_MAX - 1, "abre uma caixa")
	err, res = G.act(st, "airdropOpen", {})
	ok(err == nil and #res.picks == Data.AIRDROP_MAX - 1 and #st.airdrop.list == 0, "abre todas")
	ok(st.stats.airdrops == Data.AIRDROP_MAX and st.airdrop.n == Data.AIRDROP_MAX, "conta as caixas abertas")
	ok(G.act(st, "airdropOpen", {}) ~= nil, "nada para abrir")
	local total = 0
	for _, g in Data.AIRDROP_LOOT do
		total += g.w
	end
	ok(total == 100, "chances da caixa somam 100%")
	-- recompensas escalam com o QG
	local got = {}
	for _ = 1, 200 do
		table.insert(st.airdrop.list, { id = 1, spot = 1, at = t })
		local e2, r = G.act(st, "airdropOpen", { id = 1 })
		assert(e2 == nil)
		if r.rew.food then
			got.food = r.rew.food
		end
	end
	ok(got.food == 800 * 5, "comida = 800 × nível do QG")
	G.now = realNow
end
-- Trégua de Natal
do
	local realNow = G.now
	local function at(y, m, d)
		local t = os.time({ year = y, month = m, day = d, hour = 12 }) -- aproximado; o teste só olha o dia
		G.now = function()
			return t
		end
	end
	at(2026, 11, 30)
	ok(not G.xmasOn(), "fora de dezembro: sem evento")
	at(2026, 12, 20)
	ok(G.xmasOn() and not G.truceOn(), "20/12: evento sem trégua")
	at(2027, 1, 3)
	ok(G.xmasOn(), "3/1: evento ainda ativo")
	at(2027, 1, 8)
	ok(not G.xmasOn(), "8/1: evento acabou")
	at(2026, 12, 25)
	ok(G.truceOn(), "25/12: trégua")
	local st = G.newState("Natal", 1914)
	ok(G.xmasReady(st) == 1, "caixa de Natal pronta")
	local err, res = G.act(st, "xmasGift")
	ok(err == nil and res.rew and Data.XMAS_GIFTS[res.i] ~= nil, "abre a caixa de Natal")
	ok(G.act(st, "xmasGift") ~= nil and G.xmasReady(st) == 0, "uma caixa por dia")
	-- na trégua as nações rivais não atacam
	st.b.hq.lvl = 6
	st.nextRaid = 1
	st.incoming = {}
	G.tick(st)
	ok(#st.incoming == 0, "trégua: sem ataques das nações rivais")
	local tw = 0
	for _, g in Data.XMAS_GIFTS do
		tw += g.w
	end
	ok(tw == 100, "chances da caixa somam 100%")
	at(2027, 2, 1)
	ok(G.act(st, "xmasGift") ~= nil, "fora do evento: sem caixa")
	G.now = realNow
end
-- Desfile Militar
do
	local st = G.newState("Desfile", 1919)
	ok(G.paradeBonus(st, "atk") == 0, "sem desfile: sem bônus")
	st.b.hq.lvl = Data.PARADE_HQ - 1
	ok(G.paradeReady(st) == 0 and G.act(st, "parade") ~= nil, "desfile só a partir do QG " .. Data.PARADE_HQ)
	st.b.hq.lvl = Data.PARADE_HQ
	st.troops = { inf1 = 10 }
	ok(G.act(st, "parade") ~= nil, "poucas tropas: sem desfile")
	st.troops = { inf2 = 80, inf1 = 50, tnk3 = 20 }
	ok(G.paradeReady(st) == 1, "desfile pronto")
	local g0, a0 = st.res.gold, G.terr(st, "atk")
	st._ev = {}
	local err, res = G.act(st, "parade")
	ok(err == nil and res.rew.gold == Data.PARADE_GOLD * Data.PARADE_HQ and st.res.gold - g0 == res.rew.gold, "desfile dá ouro")
	ok(math.abs(G.terr(st, "atk") - a0 - Data.PARADE_BONUS.atk) < 1e-9, "moral alto: +ataque")
	local fx
	for _, e in st._ev do
		if e.fx and e.fx.t == "parade" then
			fx = e.fx
		end
	end
	ok(fx and fx.best.inf == 2 and fx.best.tnk == 3 and fx.best.art == nil, "desfile leva o melhor nível de cada tipo")
	ok(G.act(st, "parade") ~= nil and G.paradeReady(st) == 0, "um desfile por dia")
	st.parade.untilT = G.now() - 1
	ok(G.paradeBonus(st, "atk") == 0, "moral acaba depois das horas")
	ok(G.paradeOf(0) ~= nil and G.paradeOf(#Data.PARADES) == G.paradeOf(0), "desfiles giram pelo calendário")
	st._ev = nil
end
-- Museu de Guerra
do
	local st = G.newState("Curador", 1945)
	local base = G.terr(st, "def")
	ok(G.relicBonus(st, "def") == 0, "museu vazio: sem bônus")
	-- chance 100% (Forte): sempre encontra; a primeira cópia entra na coleção
	local got = G.relicRoll(st, "fort")
	ok(got ~= nil and got.new and st.museum.own[got.id] == 1, "relíquia nova vai para a vitrine")
	-- repetida vira fragmentos
	st.museum.own = {}
	for _, r in Data.RELICS do
		st.museum.own[r.id] = 1
	end
	local f0 = st.museum.frag
	local dup = G.relicRoll(st, "fort")
	ok(dup and not dup.new and st.museum.frag - f0 == Data.RELIC_RARITY[Data.RELIC_BY_ID[dup.id].rar].dup, "repetida vira fragmentos")
	ok(G.relicRoll(st, "nada") == nil, "fonte desconhecida não dá relíquia")
	-- aviso: peça nova pede a vitrine animada; repetida é só um aviso
	st._ev = {}
	G.relicNote(st, { id = "marki", new = true })
	G.relicNote(st, { id = "marki", frag = 5 })
	ok(st._ev[1].fx and st._ev[1].fx.t == "relic" and st._ev[1].fx.id == "marki" and st._ev[2].fx == nil, "relíquia nova abre a vitrine")
	st._ev = nil
	-- coleções completas
	ok(math.abs(G.relicBonus(st, "def") - (0.004 * 3 + 0.02)) < 1e-9, "bônus das peças + coleção da Grande Guerra")
	ok(G.terr(st, "def") > base, "museu entra no bônus geral")
	-- restaurar
	st.museum.frag = 0
	ok(G.act(st, "relicUp", { id = "marki" }) ~= nil, "restaurar sem fragmentos: recusado")
	st.museum.frag = 100
	ok(G.act(st, "relicUp", { id = "marki" }) == nil and st.museum.own.marki == 2 and st.museum.frag == 80, "restaura a relíquia")
	ok(G.act(st, "relicUp", { id = "zzz" }) ~= nil, "relíquia inválida")
	st.museum.own.marki = Data.RELIC_MAX
	ok(G.act(st, "relicUp", { id = "marki" }) ~= nil, "nível máximo")
	local fresh = G.newState("Visitante", 1946)
	fresh.museum.frag = 999
	ok(G.act(fresh, "relicUp", { id = "enigma" }) ~= nil, "não restaura relíquia que não tem")
	-- chances somam 100% e todas as eras têm 5 peças
	local per = { 0, 0, 0 }
	for _, r in Data.RELICS do
		per[r.era] += 1
		ok(Data.RELIC_KEY_NAME[r.key] ~= nil, "bônus conhecido: " .. r.id)
	end
	ok(per[1] == 5 and per[2] == 5 and per[3] == 5, "5 relíquias por era")
end

-- Trem Blindado (chefão diário)
do
	local st = G.newState("Ferroviário", 1943)
	local function bossObj()
		local found, n = nil, 0
		for _, o in st.world.objs do
			if o.k == "boss" then
				found, n = o, n + 1
			end
		end
		return found, n
	end
	st.b.hq.lvl = Data.BOSS_HQ - 1
	G.tick(st)
	ok(bossObj() == nil, "trem só aparece a partir do QG " .. Data.BOSS_HQ)
	st.b.hq.lvl = Data.BOSS_HQ
	G.tick(st)
	G.tick(st)
	local bo, n = bossObj()
	ok(bo ~= nil and n == 1 and bo.day == G.dayNum(), "um trem por dia no mapa")
	local clear = true
	for dx = -5, 5 do
		for dy = -1, 1 do
			if not G.walkable(st.world.seed, bo.x + dx, bo.y + dy) then
				clear = false
			end
		end
	end
	ok(clear, "trilhos em terreno livre")
	st.troops.inf1, st.troops.tnk1 = 5000, 2000
	local hero = st.heroes[1].id
	local err = G.act(st, "march", { target = bo.id, hero = hero, troops = { inf1 = 400, tnk1 = 100 }, type = "attack" })
	ok(err == nil and G.bossHitsLeft(st) == Data.BOSS_HITS - 1, "ataque ao trem conta ao sair: " .. tostring(err))
	adv(st.marches[1].travel + 0.5)
	G.tick(st)
	ok(st.boss.hits == 1 and st.boss.dmg > 0 and st.stats.bossDmg == st.boss.dmg, "dano no trem (" .. st.boss.dmg .. ")")
	ok(string.find(st.reports[1].title, "Trem Blindado", 1, true) ~= nil, "relatório do ataque ao trem")
	ok(G.card(st).bs and G.card(st).bs.v == st.boss.dmg, "cartão público leva o dano do dia")
	ok(G.achValue(st, "bossDmg") == st.stats.bossDmg, "conquista Descarrilador conta o dano")
	adv(st.marches[1].travel + 1)
	G.tick(st)
	st.boss.hits = Data.BOSS_HITS
	ok(G.act(st, "march", { target = bo.id, hero = hero, troops = { inf1 = 100 }, type = "attack" }) ~= nil, "limite de ataques por dia")
	-- metas
	st.boss.dmg = Data.BOSS_TIERS[2].pts
	local gem0 = st.gems
	ok(G.act(st, "bossClaim", { i = 3 }) ~= nil, "meta sem dano suficiente")
	ok(G.act(st, "bossClaim", { i = 2 }) == nil and st.gems - gem0 == Data.BOSS_TIERS[2].rew.gems, "resgata meta de dano")
	ok(G.act(st, "bossClaim", { i = 2 }) ~= nil, "meta só uma vez")
	-- prêmio do reino
	ok(G.act(st, "bossGlobal", {}) ~= nil, "reino ainda não derrubou o trem")
	st._bossTotal = Data.BOSS_GLOBAL_HP
	local gem1 = st.gems
	ok(G.act(st, "bossGlobal", {}) == nil and st.gems - gem1 == Data.BOSS_GLOBAL_REW.gems, "prêmio do reino para quem atacou")
	ok(G.act(st, "bossGlobal", {}) ~= nil, "prêmio do reino só uma vez")
	st._bossTotal = nil
	-- dia seguinte: trem novo e contadores zerados
	local oldId = bo.id
	adv(86400)
	G.tick(st)
	local bo2, n2 = bossObj()
	ok(n2 == 1 and bo2.id ~= oldId and bo2.day == G.dayNum(), "trem novo no dia seguinte")
	ok(G.bossReset(st).hits == 0 and st.boss.dmg == 0 and G.bossHitsLeft(st) == Data.BOSS_HITS, "contadores do dia zerados")
	local fresh = G.newState("Novato", 1950)
	fresh.b.hq.lvl = Data.BOSS_HQ
	fresh.boss.hits = 1
	fresh._bossTotal = Data.BOSS_GLOBAL_HP
	fresh.boss.day = G.dayNum()
	ok(G.act(fresh, "bossGlobal", {}) == nil, "participou e o reino derrubou: prêmio")
	local outsider = G.newState("Ausente", 1951)
	outsider._bossTotal = Data.BOSS_GLOBAL_HP
	ok(G.act(outsider, "bossGlobal", {}) ~= nil, "quem não atacou não ganha o prêmio do reino")
end

-- vice-comandante
do
	local st = G.newState("Dupla", 1944)
	table.insert(st.heroes, G.newHero("patton"))
	local a, b = st.heroes[1].id, "patton"
	st.troops.inf1 = 2000
	local mon
	for _, o in st.world.objs do
		if o.k == "mon" and (not mon or o.lvl < mon.lvl) then
			mon = o
		end
	end
	st.b.hq.lvl = Data.VICE_HQ - 1
	ok(G.act(st, "march", { target = mon.id, hero = a, hero2 = b, troops = { inf1 = 100 }, type = "attack" }) ~= nil, "vice só a partir do QG " .. Data.VICE_HQ)
	st.b.hq.lvl = Data.VICE_HQ
	ok(G.act(st, "march", { target = mon.id, hero = a, hero2 = a, troops = { inf1 = 100 }, type = "attack" }) ~= nil, "vice não pode ser o mesmo comandante")
	ok(G.act(st, "march", { target = mon.id, hero = a, hero2 = 7, troops = { inf1 = 100 }, type = "attack" }) ~= nil, "vice inválido recusado")
	local err = G.act(st, "march", { target = mon.id, hero = a, hero2 = b, troops = { inf1 = 100 }, type = "attack" })
	ok(err == nil and st.marches[1].hero2 == b and G.heroBusy(st, b), "marcha com vice: " .. tostring(err))
	local hp2 = G.heroData(st, b)
	local xp0, lv0 = hp2.xp, hp2.lvl
	adv(st.marches[1].travel + 0.5)
	G.tick(st)
	ok(hp2.xp ~= xp0 or hp2.lvl ~= lv0, "vice ganha XP")
	local rep = st.reports[1]
	ok(rep.me2 == b and string.find(rep.lines[1], "(vice)", 1, true) ~= nil, "relatório mostra o vice")
	adv(st.marches[1] and st.marches[1].travel + 1 or 1)
	G.tick(st)
	-- a mesma batalha com e sem vice: com vice o inimigo perde mais
	local function foeLost(r)
		local n = 0
		for _, v in r.def.lost do
			n += v
		end
		return n
	end
	local foe = { inf1 = 400, art1 = 200 }
	local h1 = G.heroData(st, a)
	local r1 = G.battle({ troops = { inf1 = 300, tnk1 = 100 }, hero = h1, mods = {} }, { troops = foe, mods = {} })
	local r2 = G.battle({ troops = { inf1 = 300, tnk1 = 100 }, hero = h1, hero2 = hp2, mods = {} }, { troops = foe, mods = {} })
	ok(foeLost(r2) > foeLost(r1), "vice aumenta o dano")
	local viceLog = false
	for _, l in r2.log do
		if string.find(l, "(vice)", 1, true) then
			viceLog = true
		end
	end
	ok(viceLog, "habilidade do vice aparece no relatório")
end

-- Jornal do Front
do
	local st = G.newState("Leitor", 1946)
	-- 6 de junho (Dia D): dia exato
	local dDay = math.floor(os.time({ year = 2026, month = 6, day = 6, hour = 12 }) / 86400)
	local m, d = G.dateOf(dDay)
	ok(m == 6 and d == 6, "data do dia de jogo")
	local ids, exact = G.newsFor(dDay)
	ok(exact and Data.HISTORY[ids[1]].y == 1944, "6 de junho: Dia D")
	local ids2, exact2 = G.newsFor(math.floor(os.time({ year = 2026, month = 1, day = 15, hour = 12 }) / 86400))
	ok(not exact2 and #ids2 == 1, "dia sem fato: o mais próximo")
	local _, ex28 = G.newsFor(math.floor(os.time({ year = 2026, month = 6, day = 28, hour = 12 }) / 86400))
	ok(ex28 and #G.newsFor(math.floor(os.time({ year = 2026, month = 6, day = 28, hour = 12 }) / 86400)) == 2, "28 de junho: dois fatos (1914 e 1919)")
	local nx = G.newsNext(3, dDay)
	ok(#nx == 3 and Data.HISTORY[nx[1]].m == 6 and Data.HISTORY[nx[1]].d == 22, "próximas edições em ordem")
	local nxEnd = G.newsNext(3, math.floor(os.time({ year = 2026, month = 12, day = 30, hour = 12 }) / 86400))
	ok(Data.HISTORY[nxEnd[1]].m == 1, "virada do ano nas próximas edições")
	for i, h in Data.HISTORY do
		if not (h.y >= 1914 and h.y <= 1991 and h.d >= 1 and h.d <= 31 and Data.NEWS_ERA[h.era]) then
			ok(false, "fato histórico inválido " .. i)
		end
	end
	local g0, gem0 = st.res.gold, st.gems
	ok(G.newsReady(st) == 1 and G.act(st, "newsRead", {}) == nil, "lê a edição do dia")
	ok(st.res.gold - g0 == Data.NEWS_GOLD * G.castle(st) and st.gems - gem0 == Data.NEWS_BONUS.gems, "recompensa da leitura")
	ok(G.act(st, "newsRead", {}) ~= nil and G.newsReady(st) == 0, "uma leitura por dia")
	st.news.day = G.dayNum() - 1
	st.news.streak = Data.NEWS_STREAK - 1
	local gem1 = st.gems
	local err, res = G.act(st, "newsRead", {})
	ok(err == nil and res.streak and st.gems - gem1 == Data.NEWS_BONUS.gems + Data.NEWS_STREAK_REW.gems and st.news.streak == 0, "7 dias seguidos: bônus de leitor fiel")
	st.news.day = G.dayNum() - 3
	st.news.streak = 4
	G.act(st, "newsRead", {})
	ok(st.news.streak == 1, "pulou dias: sequência recomeça")
end

-- uniformes dos comandantes
do
	local st = G.newState("Alfaiate", 1945)
	local hd = st.heroes[1]
	local a0 = G.heroBonus(hd, "atk_all")
	st.gems = 600
	ok(G.act(st, "skinBuy", { hero = hd.id, skin = "gala" }) ~= nil, "uniforme caro demais: recusado")
	ok(G.act(st, "skinBuy", { hero = hd.id, skin = "selva" }) == nil and st.gems == 100 and hd.skin == "selva", "compra e veste o uniforme")
	ok(math.abs(G.heroBonus(hd, "atk_all") - a0 - Data.SKIN_BY_ID.selva.bonus) < 1e-9, "uniforme dá bônus de ataque")
	ok(G.act(st, "skinBuy", { hero = hd.id, skin = "selva" }) ~= nil, "não compra duas vezes")
	ok(G.act(st, "skinWear", { hero = hd.id, skin = false }) == nil and hd.skin == false and G.heroBonus(hd, "atk_all") == a0, "tirar o uniforme tira o bônus")
	ok(G.act(st, "skinWear", { hero = hd.id, skin = "gala" }) ~= nil, "não veste uniforme que não tem")
	ok(G.act(st, "skinWear", { hero = hd.id, skin = "selva" }) == nil and hd.skin == "selva", "veste de novo")
	ok(Data.lookFor(hd.id, "gala").uniform == Data.SKIN_BY_ID.gala.look.uniform and Data.lookFor(hd.id, "").uniform == Data.heroById(hd.id).look.uniform, "aparência com e sem uniforme")
	local suited
	for _, h in Data.HEROES do
		if h.look.suit then
			suited = h
			break
		end
	end
	if suited then
		table.insert(st.heroes, G.newHero(suited.id))
		st.gems = 5000
		ok(G.act(st, "skinBuy", { hero = suited.id, skin = "selva" }) ~= nil, "quem usa terno não tem uniforme")
	end
	ok(G.card(st).hero.skin ~= nil, "cartão público leva o uniforme")
end

-- configurações (abertura e clima)
do
	local st = G.newState("Config")
	ok(G.act(st, "setting", { key = "intro", value = false }) == nil and st.settings.intro == false, "desliga a abertura")
	ok(G.act(st, "setting", { key = "weather", value = false }) == nil and st.settings.weather == false, "desliga o clima")
	ok(G.act(st, "setting", { key = "fx", value = false }) == nil and st.settings.fx == false, "modo leve: desliga sombras e efeitos")
	ok(G.act(st, "setting", { key = "hack", value = true }) ~= nil, "chave desconhecida recusada")
	ok(G.act(st, "setting", { key = "intro", value = 1 }) ~= nil, "valor não booleano recusado")
end

-- ======================================================================
-- Eventos especiais: Chuva de Suprimentos, Festival da Vitória e Dirigível Colosso
-- ======================================================================
do
	local E = G.EvData
	-- calendário: janelas periódicas e festival de sexta a domingo
	local w0, on0, st0, en0 = E.rainWin(T)
	ok(st0 <= T and en0 - st0 == E.RAIN_DUR and (on0 == (T < en0)), "janela da chuva: início, fim e se está aberta")
	local w1 = E.rainWin(st0 + E.RAIN_EVERY)
	ok(w1 == w0 + 1, "a chuva seguinte é a janela seguinte")
	local _, zon = E.zepWin(st0)
	ok(type(zon) == "boolean", "janela do dirigível")
	local fwk, fon, fst, fen = E.festWin(T)
	ok(fen - fst == 3 * 86400 and E.dow(fst) == 4 and E.dow(fen - 1) == 6, "festival vai de sexta a domingo")
	ok(fon == (T >= fst and T < fen) and fwk == G.weekNum(T), "festival: id é a semana do jogo")
	local ag = E.agenda(T)
	ok(#ag == 3 and (not ag[2].on or ag[1].on), "agenda com os 3 eventos, abertos primeiro")
	for _, a in ag do
		ok(a.stop > a.start and (a.on or a.start > T), "agenda: " .. a.id .. " aberto agora ou no futuro")
	end
	ok(#G.activities(G.newState("Hub")) >= 3, "eventos especiais na Central de Atividades")
	-- traduções dos eventos (EN8/ES8): mesmos marcadores {} e textos do servidor traduzidos
	do
		local Lg = require("../src/client/Lang")
		local en, es = require("../src/client/Locale/EN8"), require("../src/client/Locale/ES8")
		local badM, nEn = 0, 0
		for pt, tr in en do
			nEn += 1
			local _, a = string.gsub(pt, "{}", "")
			local _, b = string.gsub(tr, "{}", "")
			local _, c = string.gsub(es[pt] or "", "{}", "")
			if a ~= b or a ~= c or es[pt] == nil then
				badM += 1
				print("tradução de evento com problema: " .. pt)
			end
		end
		ok(nEn > 100 and badM == 0, "traduções dos eventos em inglês e espanhol, com os mesmos marcadores")
		Lg.setDict(en, "en")
		Lg.lang = "en"
		Lg.loaded = false
		ok(Lg.t("Você já buscou 24 caixas hoje. Volte amanhã!") == "You already picked up 24 crates today. Come back tomorrow!", "erro da chuva em inglês")
		ok(Lg.t("Caixa de Ouro") == "Gold Crate" and Lg.t("Dirigível Colosso") == "Colossus Airship", "nomes dos eventos em inglês")
		Lg.setDict(es, "es")
		Lg.lang = "es"
		Lg.loaded = false
		ok(Lg.t("🎆 3 rojão(ões) para soltar") == "🎆 3 cohete(s) para lanzar", "festival em espanhol: " .. Lg.t("🎆 3 rojão(ões) para soltar"))
		Lg.lang = "pt"
	end

	-- ---------- Chuva de Suprimentos ----------
	local keepT = T
	local _, _, rs = E.rainWin(T + E.RAIN_EVERY)
	T = rs - 60 -- um minuto antes da chuva
	local st = G.newState("Chuva")
	st.b.hq.lvl = E.RAIN_HQ - 1
	G.tick(st)
	T = rs + 1
	G.tick(st)
	ok(#G.rainState(st).list == 0, "chuva: QG baixo não recebe caixas")
	ok(G.act(st, "rainSend", { id = 1 }) ~= nil, "chuva: QG baixo não manda patrulha")
	st.b.hq.lvl = 10
	T = rs - 60
	G.tick(st)
	ok(#G.rainState(st).list == 0 and not G.rainOn(), "antes da chuva: nenhuma caixa")
	T = rs + 2
	G.tick(st)
	local d = G.rainState(st)
	ok(#d.list == E.RAIN_CRATES, "chuva começou: " .. E.RAIN_CRATES .. " caixas sorteadas no servidor")
	local h = st.world.home
	local spotsOk, tiersOk = true, true
	for _, c in d.list do
		local dd = math.sqrt((c.x - h.x) ^ 2 + (c.y - h.y) ^ 2)
		if dd < E.RAIN_DIST[1] - 1 or dd > E.RAIN_DIST[2] + 1 or not G.walkable(st.world.seed, c.x, c.y) then
			spotsOk = false
		end
		if not E.RAIN_TIERS[c.tier] then
			tiersOk = false
		end
	end
	ok(spotsOk and tiersOk, "caixas em terreno livre em volta da base, com tipo válido")
	G.tick(st)
	ok(#d.list == E.RAIN_CRATES, "a mesma chuva não sorteia caixas de novo")
	local c1, c2, c3 = d.list[1], d.list[2], d.list[3]
	ok(G.act(st, "rainSend", { id = c1.id }) ~= nil, "caixa ainda descendo de paraquedas: espera pousar")
	T += E.RAIN_FALL + 6
	-- anti-trapaça: o cliente só escolhe a caixa
	ok(G.act(st, "rainSend", { id = "abc" }) ~= nil, "id inválido recusado")
	ok(G.act(st, "rainSend", { id = 999999 }) ~= nil, "caixa que não existe recusada")
	ok(G.act(st, "rainSend", { id = 1.5 }) ~= nil, "id quebrado recusado")
	local tierBefore = c1.tier
	local err, res = G.act(st, "rainSend", { id = c1.id, tier = 3, loot = { gems = 99999 } })
	ok(err == nil and res and res.arrive > T and c1.tier == tierBefore, "patrulha sai; o cliente não escolhe tipo nem prêmio")
	ok(G.act(st, "rainSend", { id = c1.id }) ~= nil, "a mesma caixa não recebe duas patrulhas")
	ok(G.act(st, "rainSend", { id = c2.id }) == nil, "segunda patrulha")
	ok(E.RAIN_SQUADS ~= 2 or G.act(st, "rainSend", { id = c3.id }) ~= nil, "limite de patrulhas na rua")
	local gemsB, foodB, n0 = st.gems, st.res.food, d.n
	-- a patrulha mais perto chega primeiro
	T = math.min(c1.go.arrive, c2.go.arrive) + 0.5
	G.tick(st)
	local arrived = (c1.go.arrive <= T and 1 or 0) + (c2.go.arrive <= T and 1 or 0)
	ok(d.n == n0 + arrived and #d.list == E.RAIN_CRATES - arrived and d.last ~= nil, "a patrulha chegou: caixa aberta no servidor")
	ok(st.gems >= gemsB and st.res.food >= foodB, "prêmio entregue")
	T = math.max(c1.go.arrive, c2.go.arrive) + 1
	G.tick(st)
	-- sorteio do tipo segue os pesos (amostra grande)
	math.randomseed(11)
	local cnt = { 0, 0, 0 }
	for _ = 1, 4000 do
		local tr = G.digPick(E.RAIN_TIERS)
		cnt[tr.id] += 1
	end
	ok(cnt[1] > cnt[2] and cnt[2] > cnt[3] and cnt[3] > 80 and cnt[3] < 360, "tipos de caixa seguem as chances mostradas (70/25/5)")
	local wsum = 0
	for _, tr in E.RAIN_TIERS do
		wsum += tr.w
	end
	ok(wsum == 100, "chances dos tipos de caixa somam 100%")
	for i, list in E.RAIN_LOOT do
		local sum = 0
		for _, g in list do
			sum += g.w
			ok(g.res or g.item or g.gems, "item de caixa " .. i .. " tem prêmio: " .. g.label)
			ok(not g.item or Data.ITEMS[g.item] ~= nil, "item existe: " .. tostring(g.item))
		end
		ok(sum == 100, "chances da caixa " .. i .. " somam 100%")
	end
	-- limite do dia
	d.n = E.RAIN_DAY_MAX
	local free
	for _, c in d.list do
		if not c.go then
			free = c
		end
	end
	ok(free and G.act(st, "rainSend", { id = free.id }) ~= nil, "limite de caixas por dia")
	d.n = 0
	-- patrulha a caminho quando a chuva acaba ainda volta com a caixa
	local _, _, _, rEnd = E.rainWin(T)
	ok(free and G.act(st, "rainSend", { id = free.id }) == nil, "manda patrulha perto do fim")
	T = rEnd + 1
	G.tick(st)
	ok(G.act(st, "rainSend", { id = d.list[1] and d.list[1].id or 1 }) ~= nil, "fora da janela: nada de patrulha nova")
	local onlyGo = true
	for _, c in d.list do
		if not c.go then
			onlyGo = false
		end
	end
	ok(onlyGo, "fim da chuva: caixas sem patrulha somem")
	T += 60
	G.tick(st)
	ok(#d.list == 0, "a patrulha atrasada voltou com a caixa")
	ok(jsonSafe(st.rain, "rain"), "estado da chuva pode ser salvo")

	-- ---------- Festival da Vitória ----------
	local _, _, fs1 = E.festWin(keepT + 7 * 86400)
	T = fs1 - 3600 -- quinta à noite: festival fechado
	local sf = G.newState("Festa")
	sf.b.hq.lvl = 10
	G.tick(sf)
	ok(not G.festOn() and G.act(sf, "festLaunch") ~= nil, "sem festival: nada de rojão")
	G.track(sf, "build", 3)
	ok(G.festState(sf).pts == 0, "fora do festival: atividades não dão Confetes")
	T = fs1 + 60
	G.tick(sf)
	local fd = G.festState(sf)
	ok(G.festOn() and fd.pts == 0, "festival aberto na sexta")
	G.track(sf, "build", 1)
	ok(fd.pts == E.FEST_PTS.build, "obra dá Confetes")
	G.track(sf, "nada", 5)
	ok(fd.pts == E.FEST_PTS.build, "atividade desconhecida não conta")
	G.track(sf, "train", -4)
	ok(fd.pts == E.FEST_PTS.build, "quantidade negativa não conta")
	for _ = 1, 400 do
		G.track(sf, "rally", 1)
	end
	ok(fd.dayPts == E.FEST_DAY_CAP and fd.pts == E.FEST_DAY_CAP, "teto de Confetes por dia")
	-- rojões: 1 grátis + 1 a cada 200 Confetes
	local rockets = G.festRockets(sf)
	ok(rockets == math.floor(E.FEST_DAY_CAP / E.FEST_ROCKET_PTS) + E.FEST_FREE, "rojões = grátis + Confetes / 200")
	local okAll, rewSeen = true, true
	for _ = 1, rockets do
		local e2, r2 = G.act(sf, "festLaunch", { i = 7, big = true })
		if e2 or not r2 or not E.FEST_ROCKETS[r2.i] then
			okAll = false
		elseif type(r2.rew) ~= "table" then
			rewSeen = false
		end
	end
	ok(okAll and rewSeen, "todos os rojões estouram com prêmio sorteado no servidor")
	ok(G.festRockets(sf) == 0 and G.act(sf, "festLaunch") ~= nil, "sem rojões sobrando")
	ok(fd.n == rockets and (sf.stats.festRockets or 0) == rockets, "conta os rojões soltos")
	-- baús da trilha
	ok(G.act(sf, "festClaim", { i = 0 }) ~= nil and G.act(sf, "festClaim", { i = "x" }) ~= nil and G.act(sf, "festClaim", { i = 99 }) ~= nil, "baú inválido recusado")
	ok(G.act(sf, "festClaim", { i = 1 }) == nil, "baú 1 aberto")
	ok(G.act(sf, "festClaim", { i = 1 }) ~= nil, "baú não abre duas vezes")
	ok(G.act(sf, "festClaim", { i = 5 }) ~= nil, "baú sem Confetes suficientes recusado")
	-- dia seguinte: teto zera e rojão grátis volta
	T += 86400
	G.tick(sf)
	ok(fd.dayPts == 0 and G.festFreeLeft(sf) == 1, "dia novo: teto zera e o rojão grátis volta")
	-- semana seguinte: baús esquecidos vão pelo correio
	local mails = #sf.mail
	T = fs1 + 7 * 86400 + 60
	G.tick(sf)
	ok(G.festState(sf).pts == 0 and #sf.mail > mails, "festival novo: baús esquecidos chegam pelo correio")
	local fsum = 0
	for _, g in E.FEST_ROCKETS do
		fsum += g.w
		ok(not g.item or Data.ITEMS[g.item] ~= nil, "prêmio de rojão existe: " .. g.label)
	end
	ok(fsum == 100, "chances dos rojões somam 100%")
	ok(jsonSafe(sf.fest, "fest"), "estado do festival pode ser salvo")

	-- ---------- Dirigível Colosso ----------
	local _, _, zs = E.zepWin(keepT + E.ZEP_EVERY)
	T = zs - 30
	local sz = G.newState("Zepelim")
	sz.b.hq.lvl = 10
	G.tick(sz)
	ok(G.act(sz, "zepFire") ~= nil, "dirigível fora do céu: não atira")
	T = zs + 5
	G.tick(sz)
	local zd = G.zepState(sz)
	local low = G.newState("Baixo")
	low.b.hq.lvl = E.ZEP_HQ - 1
	ok(G.act(low, "zepFire") ~= nil, "QG baixo não atira")
	-- dano: cresce com o QG, variação e tiro certeiro dobrado
	local dLo = G.zepDmg(1, 0, 1)
	local dHi = G.zepDmg(1, 1, 1)
	local d10 = G.zepDmg(10, 0.5, 1)
	local dCrit, isCrit = G.zepDmg(10, 0.5, 0)
	ok(dLo == math.floor(E.ZEP_BASE * E.ZEP_SPREAD[1]) and dHi == math.floor(E.ZEP_BASE * E.ZEP_SPREAD[2]), "variação do tiro")
	ok(d10 > dHi and isCrit and dCrit == math.floor(E.ZEP_BASE * (1 + 9 * E.ZEP_HQ_K) * 2), "QG mais alto bate mais; certeiro dobra")
	-- placar do servidor com 8 jogadores presentes (o dirigível aguenta mais)
	G.setZep(sz, { w = zd.w, total = 0, hp = E.ZEP_HP_PER * 8, down = false, top = {} })
	local e1, r1 = G.act(sz, "zepFire", { dmg = 999999999, crit = true })
	ok(e1 == nil and r1.dmg > 0 and r1.dmg < 100000 and zd.dmg == r1.dmg, "tiro: dano sorteado no servidor (o cliente não manda dano)")
	ok(G.act(sz, "zepFire") ~= nil, "canhão recarregando")
	G.setZep(sz, { w = zd.w - 1, total = 9e9, hp = 1, down = true, top = {} })
	ok(not G.zepDown(sz) and not zd.fell, "placar de outra passagem não vale")
	G.setZep(sz, { w = zd.w, total = 0, hp = E.ZEP_HP_PER * 8, down = false, top = {} })
	for _ = 2, E.ZEP_SHOTS do
		T += E.ZEP_GAP
		G.act(sz, "zepFire")
	end
	ok(zd.shots == E.ZEP_SHOTS and G.zepShotsLeft(sz) == 0, "todos os disparos da passagem")
	T += E.ZEP_GAP
	ok(G.act(sz, "zepFire") ~= nil, "sem disparos sobrando")
	ok(G.zepHp(sz) == E.ZEP_HP_PER * 8 and G.zepHp(low) == E.ZEP_HP_PER and G.zepHpFor(50) == E.ZEP_HP_PER * E.ZEP_HP_MAX_PL and G.zepHpFor(0) == E.ZEP_HP_PER, "blindagem por jogador presente, com teto")
	-- metas de dano
	ok(G.act(sz, "zepClaim", { i = 0 }) ~= nil and G.act(sz, "zepClaim", { i = 9 }) ~= nil, "meta inválida recusada")
	local need1 = zd.dmg >= E.ZEP_TIERS[1].dmg
	ok(need1 and G.act(sz, "zepClaim", { i = 1 }) == nil, "meta 1 aberta")
	ok(G.act(sz, "zepClaim", { i = 1 }) ~= nil, "meta não abre duas vezes")
	-- Baú do Colosso: só com o dirigível abatido pelo servidor
	G.setZep(sz, { w = zd.w, total = zd.dmg, hp = E.ZEP_HP_PER * 8, down = false, top = {} })
	ok(not G.zepDown(sz) and G.act(sz, "zepBox") ~= nil, "baú fechado enquanto o dirigível voa")
	ok(G.act(low, "zepBox") ~= nil, "quem não acertou não abre o baú")
	G.setZep(sz, { w = zd.w, total = E.ZEP_HP_PER * 8, hp = E.ZEP_HP_PER * 8, down = true, top = {} })
	ok(G.zepDown(sz) and zd.fell, "servidor derrubou o dirigível")
	local okB = G.act(sz, "zepBox") == nil
	ok(okB and zd.box and G.act(sz, "zepBox") ~= nil, "Baú do Colosso abre uma vez")
	T += E.ZEP_GAP
	ok(G.act(sz, "zepFire") ~= nil, "dirigível abatido: não atira mais")
	ok(G.zepRankRew(1) ~= nil and G.zepRankRew(3) ~= nil and G.zepRankRew(10) ~= nil and G.zepRankRew(11) == nil, "prêmios do ranking por faixa")
	local zsum = 0
	for _, g in E.ZEP_LOOT do
		zsum += g.w
		ok(not g.item or Data.ITEMS[g.item] ~= nil, "prêmio do baú existe: " .. g.label)
	end
	ok(zsum == 100, "chances do Baú do Colosso somam 100%")
	-- metas esquecidas vão pelo correio na passagem seguinte
	local before = #sz.mail
	T = zs + E.ZEP_EVERY + 5
	G.tick(sz)
	ok(#sz.mail > before and G.zepState(sz).dmg == 0, "passagem nova: metas esquecidas pelo correio")
	ok(G.saveCopy(sz)._zep == nil, "placar do servidor não é salvo")
	ok(jsonSafe(sz.zep, "zep"), "estado do dirigível pode ser salvo")
	T = keepT
end

-- ======================================================================
-- Pombo-Correio
-- ======================================================================
do
	local PG = G.Pigeon
	local keepT = T
	local sp = G.newState("Pombos")
	sp.b.hq.lvl = 1
	local w0, _, st0 = G.pigeonWin(T)
	T = st0 + PG.EVERY + 10 -- pombo no céu
	ok(G.act(sp, "pigeonCatch") ~= nil and not G.pigeonReady(sp), "QG 1: pombo ainda não vem")
	sp.b.hq.lvl = 3
	ok(G.pigeonReady(sp), "pombo esperando no QG 3")
	local gold0 = sp.res.gold
	local err, res = G.act(sp, "pigeonCatch")
	ok(err == nil and type(res) == "table" and type(res.fact) == "string", "pega a carta com curiosidade")
	ok(G.pigeonState(sp).n == 1 and (sp.res.gold >= gold0), "carta contada no dia")
	ok(G.act(sp, "pigeonCatch") ~= nil and not G.pigeonReady(sp), "mesmo pombo não dá duas cartas")
	T = st0 + PG.EVERY + PG.STAY + 30 -- pombo foi embora
	ok(G.act(sp, "pigeonCatch") ~= nil, "fora da janela: sem carta")
	-- limite do dia
	local d = G.pigeonState(sp)
	d.n = PG.DAY_MAX
	T = st0 + 2 * PG.EVERY + 5
	ok(G.act(sp, "pigeonCatch") ~= nil, "limite de cartas por dia")
	local sum = 0
	for _, o in G.pigeonOdds() do
		sum += o
	end
	ok(math.abs(sum - 1) < 1e-9 and w0 >= 0, "chances da carta somam 100%")
	ok(jsonSafe(sp.pigeon, "pigeon"), "estado do pombo pode ser salvo")
	local en, es = require("../src/client/Locale/EN9"), require("../src/client/Locale/ES9")
	local bad = 0
	for pt, tr in en do
		local _, a = string.gsub(pt, "{}", "")
		local _, b = string.gsub(tr, "{}", "")
		local _, c = string.gsub(es[pt] or "", "{}", "")
		if a ~= b or a ~= c or es[pt] == nil then
			bad += 1
			print("tradução do pombo com problema: " .. pt)
		end
	end
	for _, f in PG.FACTS do
		if en[f] == nil then
			bad += 1
			print("curiosidade sem tradução: " .. f)
		end
	end
	ok(bad == 0, "Pombo-Correio traduzido em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Labirinto das Trincheiras
-- ======================================================================
do
	local Z = G.Maze
	local sm = G.newState("Trincheiras")
	sm.b.hq.lvl = 3
	ok(G.act(sm, "mazeDoor", { i = 1 }) ~= nil and not G.mazeReady(sm), "QG baixo: labirinto fechado")
	sm.b.hq.lvl = Z.HQ
	local d = G.mazeState(sm)
	ok(d.f == 1 and d.sta == Z.STAMINA and #d.doors == 3 and G.mazeReady(sm), "expedição começa no andar 1 com 3 portas")
	ok(G.act(sm, "mazeDoor", { i = 4 }) ~= nil and G.act(sm, "mazeDoor", { i = 1.5 }) ~= nil, "porta inválida recusada")
	-- força portas conhecidas para testar cada tipo
	d.doors = { "rest", "chest", "shrine" }
	d.sta = 50
	local err, res = G.act(sm, "mazeDoor", { i = 1 })
	ok(err == nil and res.heal == Z.REST and d.sta == 50 + Z.REST and d.f == 2, "enfermaria recupera fôlego e sobe o andar")
	d.doors = { "shrine", "chest", "fight" }
	err, res = G.act(sm, "mazeDoor", { i = 1 })
	ok(err == nil and d.buf[res.buff] == Z.BUFF and d.f == 3, "estandarte dá bônus")
	d.doors = { "chest", "fight", "fight" }
	err, res = G.act(sm, "mazeDoor", { i = 1 })
	ok(err == nil and type(res.label) == "string" and next(res.rewards) ~= nil and d.f == 4, "baú dá prêmio")
	d.doors = { "fight", "fight", "fight" }
	ok(G.act(sm, "mazeDoor", { i = 1 }) ~= nil, "luta sem comandante recusada")
	local hero = sm.heroes[1] and sm.heroes[1].id
	if hero == nil then
		for id in sm.heroes do
			hero = id
			break
		end
	end
	local sta0 = d.sta
	err, res = G.act(sm, "mazeDoor", { i = 2, hero = hero })
	ok(err == nil and type(res.win) == "boolean" and res.tl ~= nil and d.sta < sta0, "luta no servidor cansa a tropa")
	-- o andar 5 é sempre do chefe
	d.f, d.doors = 4, { "rest", "rest", "rest" }
	G.act(sm, "mazeDoor", { i = 1 })
	ok(d.f == 5 and #d.doors == 1 and d.doors[1] == "boss", "andar 5: só a porta do chefe")
	-- sem fôlego: não escolhe porta; recomeça uma vez por semana
	d.sta = 0
	ok(G.act(sm, "mazeDoor", { i = 1, hero = hero }) ~= nil and not G.mazeReady(sm), "sem fôlego não avança")
	ok(G.act(sm, "mazeRestart") == nil and d.f == 1 and d.sta == Z.STAMINA and d.buf.atk == 0, "nova expedição do andar 1")
	d.f = 3
	ok(G.act(sm, "mazeRestart") ~= nil, "limite de expedições por semana")
	-- portas sorteadas: só uma de cada tipo que não é luta
	local okRoll = true
	for _ = 1, 200 do
		d.f, d.sta, d.doors = 1, 100, { "rest", "rest", "rest" }
		G.act(sm, "mazeDoor", { i = 1 })
		local seen = {}
		for _, k in d.doors do
			if k ~= "fight" and seen[k] then
				okRoll = false
			end
			seen[k] = true
		end
	end
	ok(okRoll, "portas do andar sem repetir baú, enfermaria, estandarte ou elite")
	-- inimigo cresce com o andar e fica mais forte na elite e no chefe
	local hd = G.heroData(sm, hero)
	local function total(t)
		local n = 0
		for _, v in t do
			n += v
		end
		return n
	end
	ok(total(G.mazeEnemy(sm, hd, 1, "fight")) < total(G.mazeEnemy(sm, hd, 20, "fight")) and total(G.mazeEnemy(sm, hd, 10, "fight")) < total(G.mazeEnemy(sm, hd, 10, "boss")), "inimigo do labirinto escala com andar e tipo")
	local sum = 0
	for _, o in G.mazeOdds() do
		sum += o
	end
	ok(math.abs(sum - 1) < 1e-9, "chances do baú somam 100%")
	ok(jsonSafe(sm.maze, "maze"), "estado do labirinto pode ser salvo")
	-- semana nova zera tudo
	d.wk = d.wk - 1
	G.mazeState(sm)
	ok(d.f == 1 and d.runs == 1, "labirinto reinicia na semana nova")
	local en, es = require("../src/client/Locale/EN10"), require("../src/client/Locale/ES10")
	local miss = 0
	for _, k in { "Labirinto das Trincheiras", "Enfermaria", "Estandarte", "Chances do baú" } do
		if en[k] == nil or es[k] == nil then
			miss += 1
			print("labirinto sem tradução: " .. k)
		end
	end
	for pt, tr in en do
		local _, a = string.gsub(pt, "{}", "")
		local _, b = string.gsub(tr, "{}", "")
		local _, c = string.gsub(es[pt] or "", "{}", "")
		if a ~= b or a ~= c or es[pt] == nil then
			miss += 1
			print("tradução do labirinto com problema: " .. pt)
		end
	end
	ok(miss == 0, "Labirinto traduzido em inglês e espanhol")
end

-- ======================================================================
-- Réveillon do Reino
-- ======================================================================
do
	local NY = G.NewYear
	local keepT = T
	local sn = G.newState("Réveillon")
	sn.b.hq.lvl = 5
	T = 1797768000 -- 20/12: ainda não é Réveillon
	ok(not G.nyOn() and G.act(sn, "nyLaunch") ~= nil and G.nyLeft(sn) == 0, "fora da época: sem foguetes")
	T = 1798718400 -- 31/12
	ok(G.nyOn() and G.nyYear() == 2027 and G.nyLeft(sn) == NY.DAY_MAX, "Réveillon aberto com foguetes do dia")
	local err, res = G.act(sn, "nyLaunch")
	ok(err == nil and type(res.rew) == "table" and G.nyState(sn).total == 1, "foguete dá prêmio sorteado")
	ok(G.act(sn, "nyChest", { i = 1 }) ~= nil, "baú da contagem ainda fechado")
	for _ = 2, NY.DAY_MAX do
		G.act(sn, "nyLaunch")
	end
	ok(G.act(sn, "nyLaunch") ~= nil and G.nyLeft(sn) == 0, "limite de foguetes por dia")
	ok(G.nyChests(sn) == 1, "baú da contagem pronto com 8 foguetes")
	local gems0 = sn.gems
	ok(G.act(sn, "nyChest", { i = 1 }) == nil and sn.gems > gems0, "abre o baú da contagem")
	ok(G.act(sn, "nyChest", { i = 1 }) ~= nil and G.act(sn, "nyChest", { i = 9 }) ~= nil, "baú não abre duas vezes nem baú inválido")
	T = 1798891200 -- 2/1: dia novo, mesmo evento
	ok(G.nyYear() == 2027 and G.nyLeft(sn) == NY.DAY_MAX and G.nyState(sn).total == NY.DAY_MAX, "dia novo renova foguetes e mantém o total")
	T = 1799150400 -- 5/1: acabou
	ok(not G.nyOn(), "Réveillon termina em 3 de janeiro")
	local sum = 0
	for _, o in G.nyOdds() do
		sum += o
	end
	ok(math.abs(sum - 1) < 1e-9, "chances do foguete somam 100%")
	ok(jsonSafe(sn.newyear, "newyear"), "estado do Réveillon pode ser salvo")
	local en, es = require("../src/client/Locale/EN11"), require("../src/client/Locale/ES11")
	local bad = 0
	for pt, tr in en do
		local _, a = string.gsub(pt, "{}", "")
		local _, b = string.gsub(tr, "{}", "")
		local _, c = string.gsub(es[pt] or "", "{}", "")
		if a ~= b or a ~= c or es[pt] == nil then
			bad += 1
			print("tradução do Réveillon com problema: " .. pt)
		end
	end
	ok(bad == 0 and en["Réveillon do Reino"] ~= nil, "Réveillon traduzido em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Álbum de Figurinhas da Guerra
-- ======================================================================
do
	local AL = G.Album
	local keepT = T
	local sa = G.newState("Figurinhas")
	sa.b.hq.lvl = 2
	ok(G.act(sa, "albumPack") ~= nil, "QG 2: álbum fechado")
	sa.b.hq.lvl = 5
	ok(#AL.CARDS == 32 and G.albumReady(sa) >= 1, "32 figurinhas e pacote grátis pronto")
	local err, res = G.act(sa, "albumPack")
	ok(err == nil and #res.cards == AL.PACK and G.albumFreeIn(sa) > 0, "pacote grátis com 3 figurinhas")
	ok(G.act(sa, "albumPack") ~= nil, "grátis só a cada 8 horas")
	sa.gems = 10
	ok(G.act(sa, "albumPack", { paid = true }) ~= nil, "pacote pago sem diamantes recusado")
	sa.gems = 1000
	err = G.act(sa, "albumPack", { paid = true })
	ok(err == nil and sa.gems == 1000 - AL.PACK_GEMS, "pacote pago cobra os diamantes")
	-- repetidas viram pontos
	local d = G.albumState(sa)
	local pts0 = d.pts
	d.have = { t1 = 1 }
	for _ = 1, 40 do
		G.act(sa, "albumPack", { paid = true })
	end
	ok(d.pts > pts0, "repetidas dão pontos de troca")
	-- troca: só figurinha que falta e com pontos suficientes
	d.have.t2 = nil
	d.pts = 5
	ok(G.act(sa, "albumTrade", { id = "t2" }) ~= nil, "troca sem pontos recusada")
	d.pts = 50
	ok(G.act(sa, "albumTrade", { id = "t2" }) == nil and d.have.t2 == 1 and d.pts == 40, "troca cola a figurinha")
	ok(G.act(sa, "albumTrade", { id = "t2" }) ~= nil and G.act(sa, "albumTrade", { id = "zz" }) ~= nil, "não troca a que já tem nem figurinha inválida")
	-- página e álbum completos
	d.have = {}
	for _, c in AL.CARDS do
		if c.p == 1 then
			d.have[c.id] = 1
		end
	end
	ok(G.albumPageDone(sa, 1) and not G.albumPageDone(sa, 2), "página 1 completa")
	local g0 = sa.gems
	ok(G.act(sa, "albumClaim", { p = 1 }) == nil and sa.gems > g0, "prêmio da página")
	ok(G.act(sa, "albumClaim", { p = 1 }) ~= nil and G.act(sa, "albumClaim", { p = 2 }) ~= nil, "prêmio só uma vez e só de página completa")
	ok(G.act(sa, "albumClaim", { p = 0 }) ~= nil, "álbum incompleto não dá prêmio final")
	for _, c in AL.CARDS do
		d.have[c.id] = 1
	end
	ok(G.albumOwned(sa) == 32 and G.act(sa, "albumClaim", { p = 0 }) == nil and d.all, "prêmio do álbum completo")
	-- chances
	local sum, sumCards = 0, 0
	for _, o in G.albumOdds() do
		sum += o
	end
	for _, c in AL.CARDS do
		sumCards += G.albumCardOdds(c.id)
	end
	ok(math.abs(sum - 1) < 1e-9 and math.abs(sumCards - 1) < 1e-9, "chances do pacote somam 100%")
	local per = { 0, 0, 0, 0 }
	for _, c in AL.CARDS do
		per[c.p] += 1
	end
	ok(per[1] == 8 and per[2] == 8 and per[3] == 8 and per[4] == 8, "8 figurinhas por página")
	ok(jsonSafe(sa.album, "album"), "álbum pode ser salvo")
	local en, es = require("../src/client/Locale/EN12"), require("../src/client/Locale/ES12")
	local bad = 0
	for pt, tr in en do
		local _, a = string.gsub(pt, "{}", "")
		local _, b = string.gsub(tr, "{}", "")
		local _, c = string.gsub(es[pt] or "", "{}", "")
		if a ~= b or a ~= c or es[pt] == nil then
			bad += 1
			print("tradução do álbum com problema: " .. pt)
		end
	end
	for _, c in AL.CARDS do
		if en[c.fact] == nil then
			bad += 1
			print("curiosidade da figurinha sem tradução: " .. c.id)
		end
	end
	ok(bad == 0, "Álbum traduzido em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Futebol da Trégua
-- ======================================================================
do
	local TR = G.Truce
	local keepT = T
	local sf = G.newState("Futebol")
	sf.b.hq.lvl = 5
	T = 1795089600 -- 20/11: sem trégua
	ok(G.act(sf, "truceStart") ~= nil and G.truceLeft(sf) == 0, "fora da Trégua de Natal: sem futebol")
	T = 1797768000 -- 20/12
	sf.b.hq.lvl = 1
	ok(G.act(sf, "truceStart") ~= nil, "QG 1: futebol fechado")
	sf.b.hq.lvl = 5
	ok(G.truceLeft(sf) == TR.DAY_MAX, "duas disputas por dia")
	ok(G.act(sf, "truceKick", { d = 1 }) ~= nil, "não chuta sem disputa")
	ok(G.act(sf, "truceStart") == nil and G.truceState(sf).m ~= nil, "começa a disputa")
	ok(G.act(sf, "truceKick", { d = 4 }) ~= nil and G.act(sf, "truceKick", { d = 1.5 }) ~= nil and G.act(sf, "truceKick", "x") ~= nil, "canto inválido recusado")
	local o = G.truceOdds(sf) :: any
	ok(math.abs(o[1] - 5 / 8) < 1e-9 and math.abs(o[2] - 6 / 8) < 1e-9, "chance de gol começa 62,5% nos cantos e 75% no meio")
	local err, res = G.act(sf, "truceKick", { d = 2 })
	ok(err == nil and res.kind == "shoot" and (res.goal == (res.dive ~= 2)), "chute: gol quando o goleiro pula para outro canto")
	ok(G.truceState(sf).m.ph == "save" and G.truceState(sf).m.hist[2] == 1, "depois do chute vem a defesa")
	local tell = G.truceState(sf).m.tell
	o = G.truceOdds(sf) :: any
	ok(math.abs(o[tell] - 5 / 9) < 1e-9, "pista do batedor: 5 em 9 para o canto que ele olha")
	err, res = G.act(sf, "truceKick", { d = 3 })
	ok(err == nil and res.kind == "save" and res.saved == (res.shot == 3), "defesa: pega quando pula no canto do chute")
	-- o goleiro lê: depois de um chute no meio, a chance de gol no meio cai
	o = G.truceOdds(sf) :: any
	ok(math.abs(o[2] - (1 - 4 / 10)) < 1e-9, "goleiro rival aprende com seus chutes")
	ok(G.act(sf, "truceStart") == nil and G.truceState(sf).n == 1, "começar de novo só continua a disputa")
	local gold0, gems0 = sf.res.gold, sf.gems
	local last
	for _ = 1, 8 do
		local _, r = G.act(sf, "truceKick", { d = 1 })
		last = r
	end
	local d = G.truceState(sf)
	ok(last and last.done and d.m == nil and d.last ~= nil and sf.gems > gems0, "5 rodadas encerram a disputa com prêmio")
	ok((d.last.you == 0) or sf.res.gold > gold0, "ouro por gol")
	ok(d.goals == d.last.you and G.truceLeft(sf) == 1, "gols contam para a temporada")
	G.act(sf, "truceStart")
	for _ = 1, 10 do
		G.act(sf, "truceKick", { d = 3 })
	end
	ok(G.act(sf, "truceStart") ~= nil and G.truceLeft(sf) == 0, "limite de disputas por dia")
	-- taças da temporada
	ok(G.act(sf, "truceCup", { i = 3 }) ~= nil and G.act(sf, "truceCup", { i = 9 }) ~= nil, "taça trancada ou inválida")
	d.goals = TR.CUPS[1].n
	ok(G.truceCups(sf) == 1, "taça pronta com gols suficientes")
	gems0 = sf.gems
	ok(G.act(sf, "truceCup", { i = 1 }) == nil and sf.gems > gems0 and G.act(sf, "truceCup", { i = 1 }) ~= nil, "pega a taça uma vez só")
	T = 1797768000 + 86400
	ok(G.truceLeft(sf) == TR.DAY_MAX and G.truceState(sf).goals == TR.CUPS[1].n, "dia novo: novas disputas, gols mantidos")
	T = 1798891200 -- 2/1: ainda é a temporada que começou em dezembro
	ok(G.truceState(sf).goals == TR.CUPS[1].n, "janeiro continua a mesma temporada")
	-- sorteio por pesos e chances somando 100%
	ok(TR.pick({ 1, 1, 2 }, 0) == 1 and TR.pick({ 1, 1, 2 }, 0.3) == 2 and TR.pick({ 1, 1, 2 }, 0.99) == 3, "sorteio por pesos")
	local sum = 0
	for _, x in TR.odds(TR.keeperW({ 2, 0, 1 })) do
		sum += x
	end
	ok(math.abs(sum - 1) < 1e-9, "chances do goleiro somam 100%")
	local found = false
	for _, a in G.activities(sf) do
		if a.id == "truce" then
			found = true
		end
	end
	ok(found, "Futebol da Trégua na Central de Atividades")
	local en, es = require("../src/client/Locale/EN13"), require("../src/client/Locale/ES13")
	local bad = 0
	for pt, tr in en do
		local _, a = string.gsub(pt, "{}", "")
		local _, b = string.gsub(tr, "{}", "")
		local _, c = string.gsub(es[pt] or "", "{}", "")
		if a ~= b or a ~= c or es[pt] == nil then
			bad += 1
			print("tradução do futebol com problema: " .. pt)
		end
	end
	for _, c in TR.CUPS do
		if en[c.name] == nil then
			bad += 1
		end
	end
	ok(bad == 0, "Futebol da Trégua traduzido em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Pescaria do Porto
-- ======================================================================
do
	local FI = G.Fishing
	local keepT = T
	T = 1797768000
	local sp = G.newState("Pescador")
	sp.b.hq.lvl = 2
	ok(G.act(sp, "fishCast", { spot = 1 }) ~= nil, "QG 2: pescaria fechada")
	sp.b.hq.lvl = 5
	ok(G.act(sp, "fishCast", { spot = 2 }) ~= nil and G.act(sp, "fishCast", { spot = 9 }) ~= nil and G.act(sp, "fishCast", {}) ~= nil, "ponto trancado ou inválido")
	ok(G.fishState(sp).bait == FI.BAIT_MAX and G.fishNext(sp) == 0, "balde começa cheio")
	local err, res = G.act(sp, "fishCast", { spot = 1 })
	local f = res and FI.BY_ID[res.id]
	ok(err == nil and f ~= nil and res.kg >= f.kg[1] and res.kg <= f.kg[2] and res.new, "pesca sorteia peixe e peso no servidor")
	ok(FI.SPOTS[1].fish[res.id] ~= nil, "peixe é da tabela do ponto")
	ok(G.fishState(sp).bait == FI.BAIT_MAX - 1 and G.fishNext(sp) == FI.BAIT_EVERY, "gasta uma isca e o relógio começa")
	for _ = 2, FI.BAIT_MAX do
		G.act(sp, "fishCast", { spot = 1 })
	end
	ok(G.act(sp, "fishCast", { spot = 1 }) ~= nil, "sem isca não pesca")
	T += FI.BAIT_EVERY * 2 + 10
	ok(G.fishState(sp).bait == 2, "iscas grátis chegam com o tempo")
	T += FI.BAIT_EVERY * 100
	ok(G.fishState(sp).bait == FI.BAIT_MAX, "balde não passa do máximo")
	-- iscas pagas
	sp.gems = FI.BAIT_GEMS * (FI.PAID_DAY + 2)
	local g0 = sp.gems
	ok(G.act(sp, "fishCast", { spot = 1, paid = true }) == nil and sp.gems == g0 - FI.BAIT_GEMS and G.fishState(sp).bait == FI.BAIT_MAX, "isca extra custa diamantes e não gasta o balde")
	for _ = 2, FI.PAID_DAY do
		G.act(sp, "fishCast", { spot = 1, paid = true })
	end
	ok(G.act(sp, "fishCast", { spot = 1, paid = true }) ~= nil, "limite de iscas extras por dia")
	sp.gems = 0
	-- coleção e troféus
	ok(G.act(sp, "fishTrophy", { i = 3 }) ~= nil and G.act(sp, "fishTrophy", { i = 7 }) ~= nil, "troféu trancado ou inválido")
	local d = G.fishState(sp)
	d.caught = { bota = 1, concha = 1, sardinha = 1, camarao = 1, caranguejo = 1 }
	ok(G.fishKinds(sp) == 5 and G.fishTrophies(sp) == 1, "5 espécies liberam o primeiro troféu")
	ok(G.act(sp, "fishTrophy", { i = 1 }) == nil and sp.gems > 0 and G.act(sp, "fishTrophy", { i = 1 }) ~= nil, "troféu uma vez só")
	-- tabelas: chances somam 100% e todo peixe aparece em algum ponto
	local seen, badSum = {}, 0
	for i, spot in FI.SPOTS do
		local sum = 0
		for _, o in G.fishOdds(i) do
			sum += o
		end
		if math.abs(sum - 1) > 1e-9 then
			badSum += 1
		end
		for id in spot.fish do
			ok(FI.BY_ID[id] ~= nil, "peixe da tabela existe: " .. id)
			seen[id] = true
		end
	end
	local missing = 0
	for _, fsh in FI.FISH do
		if not seen[fsh.id] then
			missing += 1
		end
	end
	ok(badSum == 0 and missing == 0 and #FI.FISH >= FI.TROPHIES[#FI.TROPHIES].n, "chances somam 100% e todo peixe pode ser pescado")
	local found = false
	for _, a in G.activities(sp) do
		if a.id == "fishing" then
			found = true
		end
	end
	ok(found, "Pescaria na Central de Atividades")
	ok(G.Data.ACH_BY_ID.fish ~= nil and G.Data.ACH_BY_ID.truce ~= nil, "conquistas da pescaria e do futebol registradas")
	local en, es = require("../src/client/Locale/EN14"), require("../src/client/Locale/ES14")
	local bad = 0
	for pt, tr in en do
		local _, a = string.gsub(pt, "{}", "")
		local _, b = string.gsub(tr, "{}", "")
		local _, c = string.gsub(es[pt] or "", "{}", "")
		if a ~= b or a ~= c or es[pt] == nil then
			bad += 1
			print("tradução da pescaria com problema: " .. pt)
		end
	end
	for _, fsh in FI.FISH do
		if en[fsh.name] == nil or en[fsh.fact] == nil then
			bad += 1
			print("peixe sem tradução: " .. fsh.id)
		end
	end
	ok(bad == 0, "Pescaria traduzida em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Rali Pequim–Paris
-- ======================================================================
do
	local RA = G.Rally
	local keepT = T
	T = 1797768000
	local sr = G.newState("Piloto")
	sr.b.hq.lvl = 3
	ok(G.act(sr, "rallyStage", { pace = 2 }) ~= nil, "QG 3: rali fechado")
	sr.b.hq.lvl = 4
	ok(G.act(sr, "rallyStage", { pace = 9 }) ~= nil and G.act(sr, "rallyStage", {}) ~= nil, "ritmo inválido")
	ok(G.rallyFuel(sr) == RA.FREE_DAY and G.rallyReady(sr) == RA.FREE_DAY, "começa com a gasolina do dia")
	local f0 = sr.res.food
	local err, res = G.act(sr, "rallyStage", { pace = 1 })
	ok(err == nil and res.i == 1 and res.hrs > 0 and res.inc >= 0 and res.inc <= #RA.INC, "etapa corrida no servidor")
	ok(sr.res.food > f0 and G.rallyState(sr).st == 1 and G.rallyFuel(sr) == RA.FREE_DAY - 1, "etapa dá prêmio e gasta gasolina")
	-- risco e horas
	local sg = RA.STAGES[2]
	ok(RA.risk(sg, RA.PACES[3], 0) > RA.risk(sg, RA.PACES[2], 0) and RA.risk(sg, RA.PACES[2], 0) > RA.risk(sg, RA.PACES[1], 0), "acelerar arrisca mais")
	ok(RA.hours(sg, RA.PACES[3], 0) < RA.hours(sg, RA.PACES[1], 0) and RA.hours(sg, RA.PACES[2], 5) < RA.hours(sg, RA.PACES[2], 0), "acelerar e o motor encurtam o tempo")
	ok(RA.risk(sg, RA.PACES[3], 5) < RA.risk(sg, RA.PACES[3], 0) and RA.penalty(sg, RA.INC[3], 5) < RA.penalty(sg, RA.INC[3], 0), "pneus e chassi ajudam")
	local inc = 0
	for _, o in G.rallyIncOdds() do
		inc += o
	end
	ok(math.abs(inc - 1) < 1e-9 and #G.rallyPreview(sr) == #RA.PACES, "chances dos imprevistos somam 100%")
	-- sem gasolina, galão pago
	G.act(sr, "rallyStage", { pace = 1 })
	G.act(sr, "rallyStage", { pace = 1 })
	ok(G.act(sr, "rallyStage", { pace = 1 }) ~= nil and G.rallyState(sr).st == 3, "sem gasolina não corre")
	sr.gems = RA.FUEL_GEMS * (RA.PAID_DAY + 2)
	local g0 = sr.gems
	ok(G.act(sr, "rallyStage", { pace = 2, paid = true }) == nil and sr.gems == g0 - RA.FUEL_GEMS, "galão extra custa diamantes")
	for _ = 2, RA.PAID_DAY do
		G.act(sr, "rallyStage", { pace = 2, paid = true })
	end
	ok(G.act(sr, "rallyStage", { pace = 2, paid = true }) ~= nil, "limite de galões extras por dia")
	-- dia seguinte: termina a corrida e ganha medalha
	T += 86400
	ok(G.rallyFuel(sr) == RA.FREE_DAY, "gasolina volta no outro dia")
	ok(G.act(sr, "rallyNew") ~= nil, "não recomeça no meio da corrida")
	local last
	while G.rallyState(sr).st < #RA.STAGES do
		local e2, r2 = G.act(sr, "rallyStage", { pace = 2 })
		if e2 then
			T += 86400
		else
			last = r2
		end
	end
	local d = G.rallyState(sr)
	ok(last ~= nil and last.medal ~= nil and last.medal == RA.medal(d.t) and d.runs == 1 and d.best == d.t, "chegada em Paris dá medalha pelo tempo")
	ok(sr.stats.rallyDone == 1 and d.bestMedal == 4 - last.medal, "conta a corrida e a melhor medalha")
	ok(G.act(sr, "rallyStage", { pace = 2 }) ~= nil, "depois de Paris precisa recomeçar")
	ok(G.act(sr, "rallyNew") == nil and G.rallyState(sr).st == 0 and G.rallyState(sr).t == 0, "nova corrida zera a rota")
	ok(RA.medal(300) == 1 and RA.medal(360) == 2 and RA.medal(999) == 3, "faixas das medalhas")
	-- troféus
	d.bestMedal = 1
	d.got = {}
	ok(G.rallyTrophies(sr) == 1 and G.act(sr, "rallyTrophy", { i = 2 }) ~= nil, "bronze só libera o primeiro troféu")
	ok(G.act(sr, "rallyTrophy", { i = 1 }) == nil and G.act(sr, "rallyTrophy", { i = 1 }) ~= nil, "troféu uma vez só")
	d.bestMedal = 3
	ok(G.rallyTrophies(sr) == 2, "ouro libera os outros dois")
	-- melhorias do carro
	sr.res.steel, sr.res.oil, sr.res.gold = 0, 0, 0
	ok(G.act(sr, "rallyUp", { part = 1 }) ~= nil and G.act(sr, "rallyUp", { part = 7 }) ~= nil, "sem recursos ou peça inválida")
	sr.res.steel, sr.res.oil, sr.res.gold = 1e7, 1e7, 1e7
	ok(G.act(sr, "rallyUp", { part = 1 }) == nil and G.act(sr, "rallyUp", { part = 1 }) == nil, "motor sobe com recursos")
	ok(G.act(sr, "rallyUp", { part = 1 }) ~= nil and d.car.eng == 2, "nível da peça limitado pelo QG")
	ok(sr.res.steel == 1e7 - RA.cost(1).steel - RA.cost(2).steel, "cobra o custo de cada nível")
	sr.b.hq.lvl = 25
	for _ = 1, 10 do
		G.act(sr, "rallyUp", { part = 2 })
	end
	ok(d.car.tire == RA.MAX_LVL, "peça para no nível máximo")
	-- soma das etapas no ritmo normal bate com as faixas
	local base = 0
	for _, stg in RA.STAGES do
		base += stg.h
	end
	ok(base == 360 and RA.MEDALS[1].max < base and RA.MEDALS[2].max > base, "ritmo normal sem imprevisto fica na prata")
	local found = false
	for _, a in G.activities(sr) do
		if a.id == "rally" then
			found = true
		end
	end
	ok(found and G.Data.ACH_BY_ID.rally ~= nil, "Rali na Central de Atividades e conquista registrada")
	local unl = {}
	for _, u in G.Data.UNLOCKS do
		unl[u.go] = (unl[u.go] or 0) + 1
	end
	ok((unl.rally or 0) == unlWant("rally") and (unl.fishing or 0) == unlWant("fishing"), "Rali e Pescaria no aviso de novos recursos (uma vez só)")
	local en, es = require("../src/client/Locale/EN15"), require("../src/client/Locale/ES15")
	local bad = 0
	for pt, tr in en do
		local _, a = string.gsub(pt, "{}", "")
		local _, b = string.gsub(tr, "{}", "")
		local _, c = string.gsub(es[pt] or "", "{}", "")
		if a ~= b or a ~= c or es[pt] == nil then
			bad += 1
			print("tradução do rali com problema: " .. pt)
		end
	end
	-- nomes curtos (Moscou, Berlim…) podem já estar em outro dicionário
	local all = {}
	for n = 1, 30 do
		local okReq, d2 = pcall(require, "../src/client/Locale/EN" .. n)
		if okReq and type(d2) == "table" then
			for k in d2 do
				all[k] = true
			end
		end
	end
	for _, list in { RA.STAGES, RA.PACES, RA.INC, RA.PARTS, RA.TROPHIES, RA.MEDALS } do
		for _, x in list do
			if not all[x.name] or (x.fact and not all[x.fact]) or (x.text and not all[x.text]) then
				bad += 1
				print("rali sem tradução: " .. x.name)
			end
		end
	end
	ok(bad == 0, "Rali traduzido em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Horta da Vitória
-- ======================================================================
do
	local GA = G.Garden
	local keepT = T
	T = 1797768000
	local sg = G.newState("Horteiro")
	sg.b.hq.lvl = 1
	ok(G.act(sg, "gardenPlant", { plot = 1, seed = "alface" }) ~= nil, "QG 1: horta fechada")
	sg.b.hq.lvl = 2
	ok(GA.open(2) == 2 and GA.open(10) == #GA.PLOTS and G.gardenEmpty(sg) == 2, "QG 2 abre 2 canteiros")
	ok(G.act(sg, "gardenPlant", { plot = 3, seed = "alface" }) ~= nil and G.act(sg, "gardenPlant", { plot = 1, seed = "abobora" }) ~= nil and G.act(sg, "gardenPlant", { plot = 1, seed = "xx" }) ~= nil and G.act(sg, "gardenPlant", { plot = 1.5, seed = "alface" }) ~= nil, "canteiro ou semente trancada/inválida")
	ok(G.act(sg, "gardenPlant", { plot = 1, seed = "cenoura" }) == nil and G.gardenStage(sg, 1) == 1, "planta e começa a brotar")
	ok(G.act(sg, "gardenPlant", { plot = 1, seed = "alface" }) ~= nil, "canteiro ocupado")
	ok(G.act(sg, "gardenHarvest", { plot = 1 }) ~= nil and G.act(sg, "gardenHarvest", { plot = 2 }) ~= nil, "não colhe verde nem vazio")
	T += 1800
	ok(G.gardenStage(sg, 1) == 2, "metade do tempo: crescendo")
	local t1 = G.gardenPlot(sg, 1).t1
	ok(G.act(sg, "gardenWater", { plot = 1 }) == nil and G.gardenPlot(sg, 1).t1 == math.floor(t1 - 1800 * GA.WATER), "regar corta 30% do que falta")
	ok(G.act(sg, "gardenWater", { plot = 1 }) ~= nil and G.act(sg, "gardenWater", { plot = 2 }) ~= nil, "rega uma vez só e não rega vazio")
	T += 3600
	ok(G.gardenStage(sg, 1) == 3 and G.gardenRipe(sg) == 1 and G.gardenReady(sg) == 2, "amadurece (e o vazio conta como pronto)")
	ok(G.act(sg, "gardenWater", { plot = 1 }) ~= nil, "maduro não precisa regar")
	local f0 = sg.res.food
	local err, r = G.act(sg, "gardenHarvest", { plot = 1 })
	ok(err == nil and r.id == "cenoura" and sg.res.food - f0 == r.rew.food and r.rew.food >= GA.BY_ID.cenoura.food * 2, "colhe no servidor e dá comida")
	ok(G.gardenPlot(sg, 1) == nil and G.gardenState(sg).total == 1 and sg.stats.gardenHarvest == 1, "canteiro esvazia e conta a colheita")
	-- legume de ouro: a chance aparece e dá diamantes
	local golds, n = 0, 400
	sg.b.hq.lvl = 10
	for _ = 1, n do
		G.act(sg, "gardenPlant", { plot = 1, seed = "alface" })
		T += GA.BY_ID.alface.t
		local _, rr = G.act(sg, "gardenHarvest", { plot = 1 })
		if rr and rr.golden then
			golds += 1
			ok(rr.rew.gems == GA.BY_ID.alface.gems, "ouro dá diamantes")
		end
	end
	ok(golds > 0 and golds < n * 0.15, "legume de ouro é raro (" .. golds .. "/" .. n .. ")")
	-- colher tudo
	for i = 1, GA.open(10) do
		G.act(sg, "gardenPlant", { plot = i, seed = "alface" })
	end
	ok(G.act(sg, "gardenHarvestAll") ~= nil, "nada maduro para colher")
	T += 1200
	local e2, all = G.act(sg, "gardenHarvestAll")
	ok(e2 == nil and #all.list == GA.open(10) and all.rew.food > 0 and G.gardenEmpty(sg) == GA.open(10), "colher tudo")
	-- troféus
	local d = G.gardenState(sg)
	ok(d.total >= GA.TROPHIES[1].n and G.act(sg, "gardenTrophy", { i = 1 }) == nil and G.act(sg, "gardenTrophy", { i = 1 }) ~= nil, "troféu uma vez só")
	d.total = 10
	ok(G.act(sg, "gardenTrophy", { i = 3 }) ~= nil and G.act(sg, "gardenTrophy", { i = 9 }) ~= nil, "troféu trancado ou inválido")
	local found = false
	for _, a in G.activities(sg) do
		if a.id == "garden" then
			found = true
		end
	end
	local unl = 0
	for _, u in G.Data.UNLOCKS do
		if u.go == "garden" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("garden") and G.Data.ACH_BY_ID.garden ~= nil, "Horta na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for k = 1, 30 do
		local okReq, d2 = pcall(require, "../src/client/Locale/EN" .. k)
		if okReq and type(d2) == "table" then
			for key in d2 do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN17"), require("../src/client/Locale/ES17")
	local bad = 0
	for pt, tr in en do
		local _, a = string.gsub(pt, "{}", "")
		local _, b = string.gsub(tr, "{}", "")
		local _, c = string.gsub(es[pt] or "", "{}", "")
		if a ~= b or a ~= c or es[pt] == nil then
			bad += 1
			print("tradução da horta com problema: " .. pt)
		end
	end
	for _, list in { GA.SEEDS, GA.TROPHIES } do
		for _, x in list do
			if not all2[x.name] or (x.fact and not all2[x.fact]) then
				bad += 1
				print("horta sem tradução: " .. x.name)
			end
		end
	end
	ok(bad == 0, "Horta traduzida em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Memória do Quartel
-- ======================================================================
do
	local MO = G.Memo
	local keepT = T
	T = 1797768000
	local sm = G.newState("Memorioso")
	sm.b.hq.lvl = 2
	ok(G.act(sm, "memoNew") ~= nil, "QG 2: memória fechada")
	sm.b.hq.lvl = 5
	ok(G.act(sm, "memoFlip", { i = 1 }) ~= nil, "sem partida não vira carta")
	ok(G.act(sm, "memoNew") == nil and G.memoFree(sm) == MO.FREE_DAY - 1, "começa partida grátis")
	local deck = sm._memo
	local count = {}
	for _, id in deck do
		count[id] = (count[id] or 0) + 1
	end
	local okPairs = #deck == 16
	for id, n in count do
		okPairs = okPairs and n == 2 and MO.BY_ID[id] ~= nil
	end
	ok(okPairs, "16 cartas em 8 pares, embaralhadas no servidor")
	local leak = false
	for _, v in sm.memo do
		if type(v) == "table" and #v == 16 then
			leak = true
		end
	end
	ok(not leak and sm.memo.first == nil, "o estado visível não guarda o baralho")
	ok(G.act(sm, "memoNew") ~= nil, "não começa outra no meio")
	ok(G.act(sm, "memoFlip", { i = 0 }) ~= nil and G.act(sm, "memoFlip", { i = 17 }) ~= nil and G.act(sm, "memoFlip", { i = 1.5 }) ~= nil, "carta inválida")
	-- erro de propósito: duas cartas diferentes
	local a, b = 1, nil
	for j = 2, 16 do
		if deck[j] ~= deck[1] then
			b = j
			break
		end
	end
	local e1, r1 = G.act(sm, "memoFlip", { i = a })
	ok(e1 == nil and r1.id == deck[a] and sm.memo.first.i == a, "primeira carta revelada pelo servidor")
	ok(G.act(sm, "memoFlip", { i = a }) ~= nil, "não vira a mesma duas vezes")
	local e2, r2 = G.act(sm, "memoFlip", { i = b })
	ok(e2 == nil and r2.match == false and sm.memo.miss == 1 and sm.memo.first == nil, "par errado conta erro")
	-- agora acerta todos os pares
	local g0, f0 = sm.res.gold, sm.res.food
	local last
	local done = {}
	for i = 1, 16 do
		if not done[i] then
			for j = i + 1, 16 do
				if not done[j] and deck[j] == deck[i] then
					G.act(sm, "memoFlip", { i = i })
					local _, r = G.act(sm, "memoFlip", { i = j })
					ok(r and r.match == true, "par certo " .. deck[i])
					done[i], done[j] = true, true
					last = r
					break
				end
			end
		end
	end
	ok(last and last.done and last.stars == 3 and last.miss == 1, "fim com 1 erro: 3 estrelas")
	ok(sm.res.gold - g0 == last.rew.gold and sm.res.food - f0 == last.rew.food and last.rew.gems == MO.PERFECT_GEMS, "prêmio entregue no servidor")
	ok(not sm.memo.play and sm._memo == nil and sm.memo.stars == 3 and sm.stats.memoStars == 3 and sm.memo.best == 1, "partida fecha e soma estrelas")
	local seen = 0
	for _ in sm.memo.seen do
		seen += 1
	end
	ok(seen == 8, "8 cartas na coleção")
	ok(MO.stars(0) == 3 and MO.stars(4) == 3 and MO.stars(5) == 2 and MO.stars(8) == 2 and MO.stars(9) == 1, "tabela de estrelas")
	-- partidas grátis e extras
	G.act(sm, "memoNew")
	sm.memo.play = false
	G.act(sm, "memoNew")
	sm.memo.play = false
	ok(G.memoFree(sm) == 0 and G.act(sm, "memoNew") ~= nil, "acabaram as grátis")
	sm.gems = 100
	ok(G.act(sm, "memoNew", { paid = true }) == nil and sm.gems == 100 - MO.EXTRA_GEMS, "partida extra custa diamantes")
	sm.memo.paid = MO.MAX_EXTRA
	sm.memo.play = false
	ok(G.act(sm, "memoNew", { paid = true }) ~= nil, "limite de extras por dia")
	T += 86400
	ok(G.memoFree(sm) == MO.FREE_DAY, "dia novo: partidas grátis de volta")
	-- baralho com sorteio fixo é sempre válido
	local x = 7
	local function lcg()
		x = (x * 1103515245 + 12345) % 2147483648
		return x / 2147483648
	end
	local valid = true
	for _ = 1, 50 do
		local dk = G.memoDeal(lcg)
		local c2 = {}
		for _, id in dk do
			c2[id] = (c2[id] or 0) + 1
		end
		local kinds = 0
		for _, n in c2 do
			kinds += 1
			valid = valid and n == 2
		end
		valid = valid and kinds == 8 and #dk == 16
	end
	ok(valid, "embaralhar sempre dá 8 pares")
	-- troféus
	sm.memo.stars = 12
	ok(G.memoTrophies(sm) == 1 and G.act(sm, "memoTrophy", { i = 1 }) == nil and G.act(sm, "memoTrophy", { i = 1 }) ~= nil, "troféu uma vez só")
	ok(G.act(sm, "memoTrophy", { i = 2 }) ~= nil and G.act(sm, "memoTrophy", { i = 9 }) ~= nil, "troféu trancado ou inválido")
	local found, unl = false, 0
	for _, act in G.activities(sm) do
		if act.id == "memo" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "memo" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("memo") and G.Data.ACH_BY_ID.memo ~= nil, "Memória na Central, no aviso de novos recursos e conquista")
	-- traduções
	local all2 = {}
	for k = 1, 30 do
		local okReq, d2 = pcall(require, "../src/client/Locale/EN" .. k)
		if okReq and type(d2) == "table" then
			for key in d2 do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN18"), require("../src/client/Locale/ES18")
	local bad = 0
	for pt, tr in en do
		local _, n1 = string.gsub(pt, "{}", "")
		local _, n2 = string.gsub(tr, "{}", "")
		local _, n3 = string.gsub(es[pt] or "", "{}", "")
		if n1 ~= n2 or n1 ~= n3 or es[pt] == nil then
			bad += 1
			print("tradução da memória com problema: " .. pt)
		end
	end
	for _, list in { MO.CARDS, MO.TROPHIES } do
		for _, c in list do
			if not all2[c.name] or (c.fact and not all2[c.fact]) then
				bad += 1
				print("memória sem tradução: " .. c.name)
			end
		end
	end
	ok(bad == 0, "Memória traduzida em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Caça ao Espião
-- ======================================================================
do
	local SY = G.Spy
	local keepT = T
	T = 1797768000
	-- sorteio: 9 suspeitos diferentes e pistas que sempre levam só ao espião
	local x = 11
	local function lcg()
		x = (x * 1103515245 + 12345) % 2147483648
		return x / 2147483648
	end
	local allGood = true
	for _ = 1, 200 do
		local people, spy, clues = SY.deal(lcg)
		local keys = {}
		for _, p in people do
			local k = ""
			for _, at in SY.ATTRS do
				k ..= tostring(p[at.id])
			end
			allGood = allGood and not keys[k]
			keys[k] = true
		end
		allGood = allGood and #people == SY.N and #clues >= 1
		-- toda pista é verdade sobre o espião
		for _, c in clues do
			allGood = allGood and SY.fits(people[spy], c)
		end
		-- com todas as pistas sobra só o espião; a 1ª sozinha não resolve
		local left, left1 = 0, 0
		for i, p in people do
			local fitsAll = true
			for _, c in clues do
				fitsAll = fitsAll and SY.fits(p, c)
			end
			if fitsAll then
				left += 1
				allGood = allGood and i == spy
			end
			if SY.fits(p, clues[1]) then
				left1 += 1
			end
		end
		allGood = allGood and left == 1 and left1 >= 2
	end
	ok(allGood, "suspeitos únicos e pistas que levam só ao espião (200 sorteios)")
	ok(SY.stars(1, 0) == 3 and SY.stars(2, 0) == 3 and SY.stars(2, 1) == 2 and SY.stars(3, 1) == 2 and SY.stars(4, 0) == 1 and SY.stars(1, 2) == 1, "tabela de estrelas")
	ok(SY.clueText({ a = "hat", v = 2 }) == "O espião usa cartola" and SY.clueText({ a = "glass", v = 1, neg = true }) == "O espião não usa óculos" and SY.clueText({ a = "stache", v = 2 }) == "O espião não tem bigode", "texto das pistas")
	local sy = G.newState("Detetive")
	sy.b.hq.lvl = 4
	ok(G.act(sy, "spyNew") ~= nil, "QG 4: caça fechada")
	sy.b.hq.lvl = 6
	ok(G.act(sy, "spyClue") ~= nil and G.act(sy, "spyAccuse", { i = 1 }) ~= nil, "sem caso não dá pista nem acusa")
	ok(G.act(sy, "spyNew") == nil and sy.spy.play and #sy.spy.people == SY.N and #sy.spy.clues == 1, "abre caso com 1 pista")
	local leak = false
	for k, v in sy.spy do
		if k == "spy" or (type(v) == "table" and #v == #sy._spy.clues and #sy._spy.clues > 1 and k == "clues") then
			leak = true
		end
	end
	ok(not leak and sy.spy.spy == nil, "o estado visível não diz quem é o espião")
	ok(G.act(sy, "spyNew") ~= nil, "um caso por vez")
	ok(G.act(sy, "spyAccuse", { i = 0 }) ~= nil and G.act(sy, "spyAccuse", { i = 10 }) ~= nil and G.act(sy, "spyAccuse", { i = 2.5 }) ~= nil, "suspeito inválido")
	local spy = sy._spy.spy
	local e1, r1 = G.act(sy, "spyClue")
	ok(e1 == nil and #sy.spy.clues == 2 and r1.clue ~= nil and SY.fits(sy.spy.people[spy], r1.clue), "pista nova é verdade sobre o espião")
	local innocent = spy % SY.N + 1
	local e2, r2 = G.act(sy, "spyAccuse", { i = innocent })
	ok(e2 == nil and r2.wrong == innocent and sy.spy.left == SY.CHANCES - 1, "acusação errada perde chance")
	ok(G.act(sy, "spyAccuse", { i = innocent }) ~= nil, "não acusa o mesmo duas vezes")
	local g0 = sy.res.gold
	local e3, r3 = G.act(sy, "spyAccuse", { i = spy })
	ok(e3 == nil and r3.done and r3.won and r3.stars == 2 and sy.res.gold - g0 == r3.rew.gold, "pega o espião: 2 pistas e 1 erro = 2 estrelas")
	ok(not sy.spy.play and sy._spy == nil and sy.spy.caught == 1 and sy.spy.stars == 2 and sy.stats.spyCaught == 1 and sy.spy.last.spy == spy, "caso fecha e mostra quem era")
	-- perder: 3 erros
	G.act(sy, "spyNew")
	local sp2 = sy._spy.spy
	local wrongs = 0
	local r4
	for i = 1, SY.N do
		if i ~= sp2 and wrongs < SY.CHANCES then
			wrongs += 1
			local _, rr = G.act(sy, "spyAccuse", { i = i })
			r4 = rr
		end
	end
	ok(r4 and r4.done and not r4.won and r4.stars == 0 and r4.rew.gold > 0 and not sy.spy.play, "3 erros: o espião foge (prêmio de consolo)")
	ok(G.spyFree(sy) == 0 and G.act(sy, "spyNew") ~= nil, "acabaram os casos grátis")
	sy.gems = 100
	ok(G.act(sy, "spyNew", { paid = true }) == nil and sy.gems == 100 - SY.EXTRA_GEMS, "caso extra custa diamantes")
	-- pistas acabam
	while G.spyMore(sy) > 0 do
		G.act(sy, "spyClue")
	end
	ok(G.act(sy, "spyClue") ~= nil, "sem mais pistas")
	local _, r5 = G.act(sy, "spyAccuse", { i = sy._spy.spy })
	ok(r5 and r5.won and r5.stars >= 1, "acusa com todas as pistas")
	T += 86400
	ok(G.spyFree(sy) == SY.FREE_DAY, "dia novo: casos grátis de volta")
	sy.spy.stars = 12
	ok(G.spyTrophies(sy) == 1 and G.act(sy, "spyTrophy", { i = 1 }) == nil and G.act(sy, "spyTrophy", { i = 1 }) ~= nil and G.act(sy, "spyTrophy", { i = 2 }) ~= nil, "troféus")
	local found, unl = false, 0
	for _, act in G.activities(sy) do
		if act.id == "spy" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "spy" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("spy") and G.Data.ACH_BY_ID.spy ~= nil, "Caça ao Espião na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for k = 1, 30 do
		local okReq, d2 = pcall(require, "../src/client/Locale/EN" .. k)
		if okReq and type(d2) == "table" then
			for key in d2 do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN19"), require("../src/client/Locale/ES19")
	local bad = 0
	for pt, tr in en do
		local _, n1 = string.gsub(pt, "{}", "")
		local _, n2 = string.gsub(tr, "{}", "")
		local _, n3 = string.gsub(es[pt] or "", "{}", "")
		if n1 ~= n2 or n1 ~= n3 or es[pt] == nil then
			bad += 1
			print("tradução do espião com problema: " .. pt)
		end
	end
	local need = {}
	for _, n in SY.NAMES do
		table.insert(need, n)
	end
	for _, f in SY.FACTS do
		table.insert(need, f)
	end
	for _, t in SY.TROPHIES do
		table.insert(need, t.name)
	end
	for _, at in SY.ATTRS do
		for _, t in at.pos do
			table.insert(need, t)
		end
		for _, t in at.neg do
			table.insert(need, t)
		end
	end
	for _, n in need do
		if not all2[n] then
			bad += 1
			print("espião sem tradução: " .. n)
		end
	end
	ok(bad == 0, "Caça ao Espião traduzida em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Ponte Aérea de Berlim
-- ======================================================================
do
	local LI = G.Lift
	local keepT = T
	T = 1797768000
	local sl = G.newState("Piloto")
	sl.b.hq.lvl = 3
	ok(G.act(sl, "liftSend", { slot = 1, cargo = "carvao" }) ~= nil, "QG 3: ponte aérea fechada")
	sl.b.hq.lvl = 4
	ok(LI.planes(4) == 2 and LI.planes(20) == #LI.PLANES, "QG 4 tem 2 aviões")
	-- pedido do dia dentro das faixas
	local okNeed = true
	for _ = 1, 100 do
		local nd = LI.makeNeed()
		for id, f in LI.NEED do
			if nd[id] < f[1] or nd[id] > f[2] then
				okNeed = false
			end
		end
	end
	ok(okNeed, "pedido diário dentro das faixas")
	local d = G.liftState(sl)
	d.need = { carvao = 2, farinha = 1, leite = 1, doces = 1 }
	ok(G.liftIdle(sl) == 2 and G.liftReady(sl) == 2, "2 aviões parados contam como prontos")
	ok(G.act(sl, "liftSend", { slot = 3, cargo = "carvao" }) ~= nil and G.act(sl, "liftSend", { slot = 1, cargo = "xx" }) ~= nil and G.act(sl, "liftSend", { slot = 0.5, cargo = "carvao" }) ~= nil, "avião trancado/inválido ou carga inválida")
	ok(G.act(sl, "liftSend", { slot = 1, cargo = "doces" }) == nil and G.act(sl, "liftSend", { slot = 1, cargo = "carvao" }) ~= nil, "manda e não manda de novo voando")
	ok(G.act(sl, "liftSend", { slot = 2, cargo = "doces" }) ~= nil, "não manda mais do que a cidade pediu")
	ok(G.act(sl, "liftLand", { slot = 1 }) ~= nil and G.act(sl, "liftLand", { slot = 2 }) ~= nil, "não pousa antes da hora nem avião no hangar")
	-- pousar com diamantes
	sl.gems = 3
	ok(G.act(sl, "liftLand", { slot = 1, boost = true }) ~= nil, "sem diamantes para pousar agora")
	sl.gems = 100
	local e1, r1 = G.act(sl, "liftLand", { slot = 1, boost = true })
	ok(e1 == nil and r1.paid == true and sl.gems == 100 - LI.BOOST_GEMS and d.planes["1"] == nil, "pousa agora com diamantes")
	-- muitos voos: neblina e cartas aparecem nas chances certas
	sl.b.hq.lvl = 20
	local fogs, n, lets = 0, 600, 0
	for _ = 1, n do
		d.done = false
		d.got = {}
		d.need = { carvao = 0, farinha = 0, leite = 0, doces = 5 }
		G.act(sl, "liftSend", { slot = 1, cargo = "doces" })
		T += LI.FLY
		local e, r = G.act(sl, "liftLand", { slot = 1 })
		if e == nil and r.fog then
			fogs += 1
		elseif e == nil and r.letter then
			lets += 1
		end
	end
	ok(fogs > n * 0.05 and fogs < n * 0.2, "neblina perto de 12% (" .. fogs .. "/" .. n .. ")")
	ok(lets > 0 and lets <= #LI.LETTERS, "cartas pelos doces, sem repetir (" .. lets .. ")")
	ok(d.total == sl.stats.liftFlights and d.total >= n - fogs and d.candy == d.total, "conta as entregas")
	-- pedido completo e baú
	T += 86400
	d = G.liftState(sl)
	ok(d.done == false and next(d.got) == nil, "dia novo, pedido novo")
	ok(G.act(sl, "liftClaim") ~= nil, "baú só com o pedido completo")
	d.need = { carvao = 1, farinha = 1, leite = 0, doces = 0 }
	-- pousa na hora (com diamantes) para o relógio não virar o dia no meio do teste
	sl.gems = 10000
	for _ = 1, 40 do
		for i, id in { "carvao", "farinha" } do
			if (d.got[id] or 0) < 1 and not d.planes[tostring(i)] then
				G.act(sl, "liftSend", { slot = i, cargo = id })
			end
		end
		for i = 1, 2 do
			if d.planes[tostring(i)] then
				G.act(sl, "liftLand", { slot = i, boost = true })
			end
		end
	end
	ok(G.liftComplete(sl) and G.liftReady(sl) >= 1, "pedido completo fica pronto")
	local g0, gm0 = sl.res.gold, sl.gems
	local e3, r3 = G.act(sl, "liftClaim")
	ok(e3 == nil and sl.res.gold - g0 == LI.DAY.gold * 20 and sl.gems - gm0 == LI.DAY.gems and d.done and d.days == 1, "abre o baú do pedido")
	ok(G.act(sl, "liftClaim") ~= nil and G.act(sl, "liftSend", { slot = 1, cargo = "carvao" }) ~= nil, "baú uma vez e nada de voos depois do pedido")
	-- troféus
	ok(G.liftTrophies(sl) >= 1 and G.act(sl, "liftTrophy", { i = 1 }) == nil and G.act(sl, "liftTrophy", { i = 1 }) ~= nil and G.act(sl, "liftTrophy", { i = 9 }) ~= nil, "troféus")
	local found, unl = false, 0
	for _, a in G.activities(sl) do
		if a.id == "lift" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "lift" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("lift") and G.Data.ACH_BY_ID.airlift ~= nil, "Ponte Aérea na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for k = 1, 30 do
		local okReq, d2 = pcall(require, "../src/client/Locale/EN" .. k)
		if okReq and type(d2) == "table" then
			for key in d2 do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN21"), require("../src/client/Locale/ES21")
	local bad = 0
	for pt, tr in en do
		local _, n1 = string.gsub(pt, "{}", "")
		local _, n2 = string.gsub(tr, "{}", "")
		local _, n3 = string.gsub(es[pt] or "", "{}", "")
		if n1 ~= n2 or n1 ~= n3 or es[pt] == nil then
			bad += 1
			print("tradução da ponte aérea com problema: " .. pt)
		end
	end
	local need = {}
	for _, l in LI.LETTERS do
		table.insert(need, l.text)
		table.insert(need, l.from)
	end
	for _, c in LI.CARGO do
		table.insert(need, c.name)
	end
	for _, tr in LI.TROPHIES do
		table.insert(need, tr.name)
	end
	for _, x in need do
		if not all2[x] then
			bad += 1
			print("ponte aérea sem tradução: " .. x)
		end
	end
	ok(bad == 0, "Ponte Aérea traduzida em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Laboratório de Inventos
-- ======================================================================
do
	local LB = G.Lab
	local keepT = T
	T = 1797768000
	local sb = G.newState("Inventor")
	sb.b.hq.lvl = 5
	ok(G.act(sb, "labMix", { a = "metal", b = "fogo" }) ~= nil, "QG 5: laboratório fechado")
	sb.b.hq.lvl = 6
	-- receitas únicas, ingredientes existem e toda invenção dá para alcançar a partir dos elementos
	local keys, okR = {}, true
	for _, v in LB.INV do
		local k = LB.key(v.a, v.b)
		if keys[k] or not LB.BY_ID[v.a] or not LB.BY_ID[v.b] then
			okR = false
		end
		keys[k] = true
	end
	ok(okR and LB.key("fogo", "agua") == LB.key("agua", "fogo"), "receitas únicas e sem ordem")
	local known = {}
	for _, e in LB.BASE do
		known[e.id] = true
	end
	for _ = 1, #LB.INV do
		for _, v in LB.INV do
			if known[v.a] and known[v.b] then
				known[v.id] = true
			end
		end
	end
	local reach = true
	for _, v in LB.INV do
		if not known[v.id] then
			reach = false
		end
	end
	ok(reach, "árvore inteira alcançável")
	ok(G.act(sb, "labMix", { a = "metal", b = "aviao" }) ~= nil and G.act(sb, "labMix", { a = "metal", b = "xx" }) ~= nil and G.act(sb, "labMix", {}) ~= nil, "não mistura item que não tem ou inválido")
	ok(G.labTries(sb) == LB.TRIES and #G.labReachable(sb) == 4 and G.labReady(sb) >= 2, "8 experimentos, 4 invenções ao alcance, dica e jogo prontos")
	local g0 = sb.res.gold
	local e1, r1 = G.act(sb, "labMix", { a = "fogo", b = "metal" })
	ok(e1 == nil and r1.new and r1.id == "motor" and sb.res.gold - g0 == LB.REW[1].gold * 6 and G.labHas(sb, "motor") and sb.stats.labInventions == 1, "inventa o motor e ganha o prêmio")
	local e2, r2 = G.act(sb, "labMix", { a = "metal", b = "fogo" })
	ok(e2 == nil and r2.known and not r2.new and G.labTries(sb) == LB.TRIES and sb.res.gold - g0 == LB.REW[1].gold * 6, "repetir receita não gasta nem paga de novo")
	local e3, r3 = G.act(sb, "labMix", { a = "agua", b = "ar" })
	ok(e3 == nil and r3.none and G.labTries(sb) == LB.TRIES - 1, "combinação vazia gasta experimento")
	local _, r4 = G.act(sb, "labMix", { a = "ar", b = "agua" })
	ok(r4.known and r4.none and G.labTries(sb) == LB.TRIES - 1, "testar a mesma combinação vazia não gasta de novo")
	-- dica
	local e5, r5 = G.act(sb, "labHint")
	local hv = r5 and LB.BY_ID[r5.hint.id]
	ok(e5 == nil and hv and (r5.hint.with == hv.a or r5.hint.with == hv.b) and not G.labHas(sb, hv.id), "dica aponta um ingrediente de invenção ao alcance")
	ok(G.act(sb, "labHint") ~= nil, "uma dica aberta por vez")
	G.act(sb, "labMix", { a = hv.a, b = hv.b })
	ok(G.labState(sb).hint == nil and G.act(sb, "labHint") ~= nil, "dica some ao inventar; sem dica grátis de novo")
	sb.gems = 0
	ok(G.act(sb, "labHint", { paid = true }) ~= nil, "dica paga sem diamantes")
	sb.gems = 100
	ok(G.act(sb, "labHint", { paid = true }) == nil and sb.gems == 100 - LB.HINT_GEMS, "dica paga")
	-- gasta os experimentos e compra mais
	local items = { "metal", "fogo", "agua", "eletr", "ar" }
	local guard = 0
	while G.labTries(sb) > 0 and guard < 400 do
		guard += 1
		local a, b = items[math.random(1, 5)], items[math.random(1, 5)]
		G.act(sb, "labMix", { a = a, b = b })
	end
	ok(G.labTries(sb) == 0, "gasta os experimentos do dia")
	sb.gems = 100
	ok(G.act(sb, "labExtra") == nil and G.labTries(sb) == LB.EXTRA_N and sb.gems == 100 - LB.EXTRA_GEMS, "compra mais experimentos")
	ok(G.act(sb, "labExtra") ~= nil, "só compra quando acabar")
	-- descobre tudo (pela árvore) e pega os troféus
	sb.gems = 100000
	for _ = 1, 30 do
		for _, v in LB.INV do
			if G.labHas(sb, v.a) and G.labHas(sb, v.b) and not G.labHas(sb, v.id) then
				if G.labTries(sb) <= 0 then
					G.labState(sb).paid = 0
					G.labState(sb).fails = 0
				end
				G.act(sb, "labMix", { a = v.a, b = v.b })
			end
		end
	end
	ok(G.labCount(sb) == #LB.INV and sb.stats.labInventions == #LB.INV and #G.labReachable(sb) == 0, "descobre as 17 invenções")
	ok(G.labTrophies(sb) == 3 and G.act(sb, "labTrophy", { i = 3 }) == nil and G.act(sb, "labTrophy", { i = 3 }) ~= nil and G.act(sb, "labTrophy", { i = 7 }) ~= nil, "troféus")
	-- dia novo zera os experimentos
	G.labState(sb).fails = 99
	T += 86400
	ok(G.labTries(sb) == LB.TRIES, "dia novo, experimentos novos")
	local found, unl = false, 0
	for _, a in G.activities(sb) do
		if a.id == "lab" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "lab" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("lab") and G.Data.ACH_BY_ID.lab ~= nil, "Laboratório na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for k = 1, 30 do
		local okReq, d2 = pcall(require, "../src/client/Locale/EN" .. k)
		if okReq and type(d2) == "table" then
			for key in d2 do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN22"), require("../src/client/Locale/ES22")
	local bad = 0
	for pt, tr in en do
		local _, n1 = string.gsub(pt, "{}", "")
		local _, n2 = string.gsub(tr, "{}", "")
		local _, n3 = string.gsub(es[pt] or "", "{}", "")
		if n1 ~= n2 or n1 ~= n3 or es[pt] == nil then
			bad += 1
			print("tradução do laboratório com problema: " .. pt)
		end
	end
	local need = {}
	for _, e in LB.BASE do
		table.insert(need, e.name)
	end
	for _, v in LB.INV do
		table.insert(need, v.name)
		table.insert(need, v.fact)
	end
	for _, tr in LB.TROPHIES do
		table.insert(need, tr.name)
	end
	for _, x in need do
		if not all2[x] then
			bad += 1
			print("laboratório sem tradução: " .. x)
		end
	end
	ok(bad == 0, "Laboratório traduzido em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Linha de Montagem
-- ======================================================================
do
	local MG = G.Merge
	local keepT = T
	T = 1797768000
	local sb = G.newState("Mecanico")
	sb.b.hq.lvl = 2
	ok(G.act(sb, "mergeNew") ~= nil, "QG 2: linha de montagem fechada")
	sb.b.hq.lvl = 3
	-- regras do deslizar
	local l1, p1, t1 = MG.slideLine({ 1, 1, 1, 1 })
	ok(l1[1] == 2 and l1[2] == 2 and l1[3] == 0 and l1[4] == 0 and p1 == 8 and t1 == 2, "quatro iguais viram dois")
	local l2 = MG.slideLine({ 2, 0, 2, 3 })
	ok(l2[1] == 3 and l2[2] == 3 and l2[3] == 0, "junta pulando o vazio, só uma vez por peça")
	local l3 = MG.slideLine({ 0, 0, 0, 5 })
	ok(l3[1] == 5 and l3[4] == 0, "desliza até a ponta")
	local l4 = MG.slideLine({ 12, 12, 0, 0 })
	ok(l4[1] == 12 and l4[2] == 12, "satélite é o último: não junta mais")
	local g0 = { 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2 }
	local gl, ml = MG.move(g0, "left")
	ok(ml and gl[1] == 2 and gl[2] == 0 and gl[13] == 2 and g0[1] == 1, "mover para a esquerda junta a fileira (sem mexer no original)")
	local gr = MG.move(g0, "right")
	ok(gr[4] == 2 and gr[16] == 2, "mover para a direita")
	local gu = MG.move(g0, "up")
	ok(gu[1] == 1 and gu[4] == 1 and gu[8] == 2, "mover para cima")
	local gd = MG.move(g0, "down")
	ok(gd[13] == 1 and gd[16] == 2 and gd[12] == 1, "mover para baixo")
	local _, mx = MG.move({ 1, 2, 3, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, "up")
	ok(not mx, "nada para mexer")
	local full = {}
	for i = 1, 16 do
		full[i] = ((i + math.floor((i - 1) / 4)) % 2) + 1
	end
	ok(not MG.canMove(full) and MG.canMove(g0), "quadro travado é fim de jogo")
	local gs = table.clone(full)
	gs[5] = 0
	local seq = { 0.0, 0.05 }
	local k = 0
	local si = MG.spawn(gs, function()
		k += 1
		return seq[k]
	end)
	ok(si == 5 and gs[5] == 2 and MG.spawn(full) == nil, "peça nova só na casa vazia (10% moto)")
	ok(MG.stars(5) == 0 and MG.stars(6) == 1 and MG.stars(9) == 2 and MG.stars(12) == 3, "estrelas pelo melhor veículo")
	-- partida
	ok(G.act(sb, "mergeMove", { dir = "left" }) ~= nil and G.act(sb, "mergeStop") ~= nil, "sem partida não mexe nem entrega")
	ok(G.mergeFree(sb) == MG.FREE_DAY and G.mergeReady(sb) >= MG.FREE_DAY, "3 partidas grátis")
	local e1 = G.act(sb, "mergeNew")
	local d = G.mergeState(sb)
	local cnt = 0
	for _, v in d.grid do
		if v > 0 then
			cnt += 1
		end
	end
	ok(e1 == nil and d.play and cnt == 2 and #d.grid == 16 and G.mergeFree(sb) == MG.FREE_DAY - 1, "partida nova com 2 peças")
	ok(G.act(sb, "mergeNew") ~= nil, "uma partida por vez")
	ok(G.act(sb, "mergeMove", { dir = "diag" }) ~= nil and G.act(sb, "mergeMove", {}) ~= nil, "direção inválida")
	d.grid = { 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
	local e2, r2 = G.act(sb, "mergeMove", { dir = "left" })
	cnt = 0
	for _, v in d.grid do
		if v > 0 then
			cnt += 1
		end
	end
	ok(e2 == nil and r2.moved and r2.pts == 4 and d.grid[1] == 2 and cnt == 2 and d.score == 4 and d.moves == 1, "junta, pontua e chega peça nova")
	d.grid = { 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
	local _, r3 = G.act(sb, "mergeMove", { dir = "left" })
	ok(r3.moved == false and d.moves == 1, "movimento que não mexe não conta")
	d.grid = { 3, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
	local _, r4 = G.act(sb, "mergeMove", { dir = "left" })
	ok(r4.fresh == 4 and d.top == 4 and sb.stats.mergeBest == 4, "veículo novo na linha (jipe)")
	-- entregar paga pelo melhor
	d.grid = { 8, 7, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
	local gold0, gem0 = sb.res.gold, sb.gems
	local e5, r5 = G.act(sb, "mergeStop")
	ok(e5 == nil and r5.done and r5.best == 8 and r5.stars == 2 and sb.res.gold - gold0 == MG.GOLD * 8 * 3 and sb.gems == gem0 and not d.play and d.last.best == 8, "entregar paga pelo melhor veículo")
	-- fim de jogo automático quando trava
	G.act(sb, "mergeNew")
	local lock = {}
	for i = 1, 16 do
		lock[i] = ((i + math.floor((i - 1) / 4)) % 2) + 3
	end
	lock[16] = 0
	lock[15] = 11
	lock[14] = 11
	d.grid = lock
	local e6, r6 = G.act(sb, "mergeMove", { dir = "right" })
	ok(e6 == nil and r6.moved and d.grid[16] == 12 and d.top == 12, "monta o satélite")
	if d.play then
		local e7, r7 = G.act(sb, "mergeStop")
		ok(e7 == nil and r7.best == 12 and r7.rew.gems == MG.GEMS[12], "satélite dá diamantes")
	else
		ok(r6.done and r6.best == 12 and r6.rew.gems == MG.GEMS[12], "quadro travou: fim automático com diamantes")
	end
	-- partidas pagas
	G.mergeState(sb).used = MG.FREE_DAY
	ok(G.mergeFree(sb) == 0 and G.act(sb, "mergeNew") ~= nil, "sem partida grátis precisa pagar")
	sb.gems = 0
	ok(G.act(sb, "mergeNew", { paid = true }) ~= nil, "extra sem diamantes")
	sb.gems = 100
	ok(G.act(sb, "mergeNew", { paid = true }) == nil and sb.gems == 100 - MG.EXTRA_GEMS, "partida extra paga")
	G.act(sb, "mergeStop")
	sb.gems = 1000
	G.act(sb, "mergeNew", { paid = true })
	G.act(sb, "mergeStop")
	G.act(sb, "mergeNew", { paid = true })
	G.act(sb, "mergeStop")
	ok(G.act(sb, "mergeNew", { paid = true }) ~= nil, "limite de partidas extras")
	-- troféus
	ok(G.mergeTrophies(sb) == 3 and G.act(sb, "mergeTrophy", { i = 1 }) == nil and G.act(sb, "mergeTrophy", { i = 1 }) ~= nil and G.act(sb, "mergeTrophy", { i = 9 }) ~= nil and G.mergeTrophies(sb) == 2, "troféus")
	T += 86400
	ok(G.mergeFree(sb) == MG.FREE_DAY, "dia novo, partidas novas")
	local found, unl = false, 0
	for _, a in G.activities(sb) do
		if a.id == "merge" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "merge" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("merge") and G.Data.ACH_BY_ID.merge ~= nil, "Linha de Montagem na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 30 do
		local okReq, d2 = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(d2) == "table" then
			for key in d2 do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN24"), require("../src/client/Locale/ES24")
	local bad = 0
	for pt, tr in en do
		local _, n1 = string.gsub(pt, "{}", "")
		local _, n2 = string.gsub(tr, "{}", "")
		local _, n3 = string.gsub(es[pt] or "", "{}", "")
		if n1 ~= n2 or n1 ~= n3 or es[pt] == nil then
			bad += 1
			print("tradução da linha de montagem com problema: " .. pt)
		end
	end
	local need = {}
	for _, v in MG.LINE do
		table.insert(need, v.name)
	end
	for _, tr in MG.TROPHIES do
		table.insert(need, tr.name)
	end
	for _, x in need do
		if not all2[x] then
			bad += 1
			print("linha de montagem sem tradução: " .. x)
		end
	end
	ok(bad == 0, "Linha de Montagem traduzida em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Bingo do Quartel
-- ======================================================================
do
	local BG = G.Bingo
	local keepT = T
	T = 1797768000
	local sb = G.newState("Locutor")
	sb.b.hq.lvl = 3
	ok(G.act(sb, "bingoDraw") ~= nil and G.act(sb, "bingoBuy") ~= nil, "QG 3: bingo fechado")
	sb.b.hq.lvl = 4
	-- cartela válida: números distintos na faixa da coluna, centro livre
	local okC = true
	for _ = 1, 30 do
		local cd = BG.makeCard()
		local seen = {}
		for i, v in cd do
			local col = (i - 1) % 5 + 1
			if i == BG.FREE_CELL then
				if v ~= 0 then
					okC = false
				end
			elseif seen[v] or BG.colOf(v) ~= col then
				okC = false
			end
			seen[v] = true
		end
	end
	ok(okC and #BG.LINES == 12 and BG.label(1) == "B-1" and BG.label(75) == "O-75" and BG.label(31) == "N-31", "cartela, linhas e rótulos")
	ok(G.bingoBalls(sb) == BG.FREE_DAY and G.bingoReady(sb) >= BG.FREE_DAY, "10 bolas grátis")
	local onCard, left = G.bingoOdds(sb)
	ok(onCard == 24 and left == 75, "chance inicial: 24 em 75")
	local e1, r1 = G.act(sb, "bingoDraw")
	local d = G.bingoState(sb)
	ok(e1 == nil and type(r1.ball) == "number" and d.drawn[tostring(r1.ball)] and #d.order == 1 and G.bingoFree(sb) == BG.FREE_DAY - 1, "sorteia uma bola")
	-- sorteio controlado: todas as bolas já saíram menos a 61 (canto de cima à direita da cartela)
	d.card = { 1, 16, 31, 46, 61, 2, 17, 32, 47, 62, 3, 18, 0, 48, 63, 4, 19, 33, 49, 64, 5, 20, 34, 50, 65 }
	d.drawn, d.order, d.lines, d.corners = {}, {}, {}, false
	for n = 1, 75 do
		if n ~= 61 then
			d.drawn[tostring(n)] = true
			table.insert(d.order, n)
		end
	end
	ok(BG.lineDone(d.card, d.drawn, 6) and not BG.lineDone(d.card, d.drawn, 1) and select(1, G.bingoOdds(sb)) == 1, "linha pronta só depois da bola certa")
	local g0 = sb.res.gold
	local e2, r2 = G.act(sb, "bingoDraw")
	ok(e2 == nil and r2.ball == 61 and r2.hit == 5 and #r2.lines >= 1 and sb.res.gold > g0 and sb.stats.bingoLines >= 1, "completa linha e paga na hora")
	local d2 = G.bingoState(sb)
	ok(r2.full and d2.cards == 1 and #d2.order == 0 and sb.stats.bingoCards == 1 and r2.corners, "cartela cheia: prêmio grande, quatro cantos e cartela nova")
	-- gasta as bolas grátis e compra
	while G.bingoFree(sb) > 0 do
		G.act(sb, "bingoDraw")
	end
	ok(G.act(sb, "bingoDraw") ~= nil, "sem bolas")
	sb.gems = 0
	ok(G.act(sb, "bingoBuy") ~= nil, "pacote sem diamantes")
	sb.gems = 100
	ok(G.act(sb, "bingoBuy") == nil and G.bingoBalls(sb) == BG.PACK and sb.gems == 100 - BG.PACK_GEMS, "compra pacote de bolas")
	G.act(sb, "bingoBuy")
	G.act(sb, "bingoBuy")
	ok(G.act(sb, "bingoBuy") ~= nil and G.bingoBalls(sb) == BG.PACK * BG.MAX_PACKS, "limite de pacotes")
	local n0 = #G.bingoState(sb).order
	ok(G.act(sb, "bingoDraw") == nil and G.bingoBalls(sb) == BG.PACK * BG.MAX_PACKS - 1 and #G.bingoState(sb).order == n0 + 1, "bola extra")
	-- nunca repete bola na mesma cartela
	local d3 = G.bingoState(sb)
	d3.extra = 200
	local rep = false
	local seenB = {}
	for _, n in d3.order do
		seenB[n] = true
	end
	for _ = 1, 60 do
		local e, r = G.act(sb, "bingoDraw")
		if e == nil then
			if seenB[r.ball] and not r.full then
				rep = true
			end
			seenB[r.ball] = true
			if r.full then
				seenB = {}
			end
		end
	end
	ok(not rep, "bola não repete na cartela")
	-- troféus
	ok(G.bingoTrophies(sb) >= 1 and G.act(sb, "bingoTrophy", { i = 1 }) == nil and G.act(sb, "bingoTrophy", { i = 1 }) ~= nil and G.act(sb, "bingoTrophy", { i = 9 }) ~= nil, "troféu")
	T += 86400
	ok(G.bingoFree(sb) == BG.FREE_DAY and G.bingoState(sb).packs == 0, "dia novo, bolas novas")
	local found, unl = false, 0
	for _, a in G.activities(sb) do
		if a.id == "bingo" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "bingo" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("bingo") and G.Data.ACH_BY_ID.bingo ~= nil, "Bingo na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 30 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN26"), require("../src/client/Locale/ES26")
	local bad = 0
	for pt, tr in en do
		local _, n1 = string.gsub(pt, "{}", "")
		local _, n2 = string.gsub(tr, "{}", "")
		local _, n3 = string.gsub(es[pt] or "", "{}", "")
		if n1 ~= n2 or n1 ~= n3 or es[pt] == nil then
			bad += 1
			print("tradução do bingo com problema: " .. pt)
		end
	end
	local need = { "Bingo do Quartel" }
	for _, x in BG.CALLS do
		table.insert(need, x)
	end
	for _, tr in BG.TROPHIES do
		table.insert(need, tr.name)
	end
	for _, x in need do
		if not all2[x] then
			bad += 1
			print("bingo sem tradução: " .. x)
		end
	end
	ok(bad == 0, "Bingo traduzido em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Cofre do General
-- ======================================================================
do
	local SF = G.Safe
	local keepT = T
	T = 1797768000
	local sb = G.newState("Arrombador")
	sb.b.hq.lvl = 4
	ok(G.act(sb, "safeNew") ~= nil, "QG 4: cofre fechado")
	sb.b.hq.lvl = 5
	-- pistas
	local e1, n1 = SF.score({ "r", "y", "g", "b" }, { "r", "g", "p", "o" })
	local e2, n2 = SF.score({ "r", "y", "g", "b" }, { "b", "g", "y", "r" })
	local e3 = SF.score({ "r", "y", "g", "b" }, { "r", "y", "g", "b" })
	ok(e1 == 1 and n1 == 1 and e2 == 0 and n2 == 4 and e3 == 4, "pistas: lugar certo e outro lugar")
	ok(SF.valid({ "r", "y", "g", "b" }) and not SF.valid({ "r", "r", "g", "b" }) and not SF.valid({ "r", "y", "g" }) and not SF.valid({ "r", "y", "g", "x" }) and not SF.valid("rygb"), "tentativa válida: 4 cores diferentes")
	local okC = true
	for _ = 1, 40 do
		if not SF.valid(SF.makeCode()) then
			okC = false
		end
	end
	ok(okC and SF.tier(3).stars == 3 and SF.tier(5).stars == 2 and SF.tier(8).stars == 1, "senha sorteada válida e faixas de prêmio")
	ok(G.act(sb, "safeGuess", { g = { "r", "y", "g", "b" } }) ~= nil and G.act(sb, "safeHint") ~= nil, "sem cofre não tenta nem pede dica")
	local e4 = G.act(sb, "safeNew")
	local d = G.safeState(sb)
	ok(e4 == nil and d.play and sb._safe and SF.valid(sb._safe.code) and G.safeFree(sb) == SF.FREE_DAY - 1 and d.code == nil, "cofre novo com senha só no servidor")
	ok(G.act(sb, "safeNew") ~= nil and G.act(sb, "safeGuess", { g = { "r", "r", "g", "b" } }) ~= nil and #d.guesses == 0, "um cofre por vez e tentativa inválida não conta")
	-- acerta na terceira
	local code = sb._safe.code
	local wrong = {}
	for _, cc in SF.COLORS do
		if not table.find(code, cc.id) then
			table.insert(wrong, cc.id)
		end
	end
	local _, r5 = G.act(sb, "safeGuess", { g = { code[2], code[1], code[4], code[3] } })
	ok(r5.ex == 0 and r5.near == 4 and not r5.done and G.safeLeft(sb) == SF.TRIES - 1, "pista: todas as cores em outro lugar")
	local _, r6 = G.act(sb, "safeGuess", { g = { code[1], code[2], wrong[1], wrong[2] } })
	ok(r6.ex == 2 and r6.near == 0, "pista: duas no lugar")
	-- dica
	sb.gems = 0
	ok(G.act(sb, "safeHint") ~= nil, "dica sem diamantes")
	sb.gems = 100
	local e7, r7 = G.act(sb, "safeHint")
	ok(e7 == nil and r7.hint and code[r7.hint.i] == r7.hint.c and r7.hint.i >= 3 and sb.gems == 100 - SF.HINT_GEMS, "dica mostra uma luz que você ainda não acertou")
	ok(G.act(sb, "safeHint") ~= nil, "uma dica por cofre")
	local gold0 = sb.res.gold
	local _, r8 = G.act(sb, "safeGuess", { g = { code[1], code[2], code[3], code[4] } })
	ok(r8.done and r8.win and r8.tries == 3 and r8.stars == 3 and sb.res.gold - gold0 == SF.TIERS[1].gold * 5 and not d.play and sb._safe == nil and d.opened == 1 and sb.stats.safeOpened == 1 and d.best == 3, "abre em 3: prêmio máximo")
	ok(d.last.code[1] == code[1] and d.last.fact ~= nil, "mostra a senha e a curiosidade")
	-- perde: 8 tentativas erradas
	G.act(sb, "safeNew")
	local c2 = sb._safe.code
	local bad = { c2[2], c2[1], c2[4], c2[3] }
	local last
	for _ = 1, SF.TRIES do
		local _, r = G.act(sb, "safeGuess", { g = bad })
		last = r
	end
	ok(last.done and not last.win and d.opened == 1 and not d.play and last.rew.gold == SF.LOSE.gold * 5, "8 erros: cofre fecha com consolação")
	-- extras
	ok(G.safeFree(sb) == 0 and G.act(sb, "safeNew") ~= nil, "sem cofre grátis precisa pagar")
	sb.gems = 0
	ok(G.act(sb, "safeNew", { paid = true }) ~= nil, "extra sem diamantes")
	sb.gems = 1000
	for _ = 1, SF.MAX_EXTRA do
		G.act(sb, "safeNew", { paid = true })
		local cc = sb._safe.code
		G.act(sb, "safeGuess", { g = { cc[1], cc[2], cc[3], cc[4] } })
	end
	ok(G.act(sb, "safeNew", { paid = true }) ~= nil and d.opened == 1 + SF.MAX_EXTRA and sb.gems == 1000 + (SF.TIERS[1].gems - SF.EXTRA_GEMS) * SF.MAX_EXTRA, "limite de cofres extras")
	ok(G.safeTrophies(sb) == 1 and G.act(sb, "safeTrophy", { i = 1 }) == nil and G.act(sb, "safeTrophy", { i = 1 }) ~= nil and G.act(sb, "safeTrophy", { i = 2 }) ~= nil and G.act(sb, "safeTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.safeFree(sb) == SF.FREE_DAY, "dia novo, cofres novos")
	local found, unl = false, 0
	for _, a in G.activities(sb) do
		if a.id == "safe" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "safe" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("safe") and G.Data.ACH_BY_ID.safe ~= nil, "Cofre na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 30 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN27"), require("../src/client/Locale/ES27")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução do cofre com problema: " .. pt)
		end
	end
	local need = { "Cofre do General" }
	for _, x in SF.FACTS do
		table.insert(need, x)
	end
	for _, t in SF.TIERS do
		table.insert(need, t.name)
	end
	for _, t in SF.TROPHIES do
		table.insert(need, t.name)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("cofre sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Cofre traduzido em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Concurso de Aeromodelos
-- ======================================================================
do
	local GL = G.Glide
	local keepT = T
	T = 1797768000
	local sb = G.newState("Piloto")
	sb.b.hq.lvl = 1
	ok(G.act(sb, "glideThrow", { m = "paper", a = "mid" }) ~= nil, "QG 1: concurso fechado")
	sb.b.hq.lvl = 2
	-- conta da distância
	ok(GL.dist("paper", "mid", 0) == 24 and GL.dist("biplane", "high", 3) == math.floor(44 * 1.35) and GL.dist("paper", "low", -3) > GL.dist("paper", "high", -3) and GL.dist("glider", "high", 2) > GL.dist("glider", "low", 2), "distância: baixo no vento contra, alto no vento a favor")
	ok(GL.windText(2) == "a favor +2" and GL.windText(-1) == "contra -1" and GL.windText(0) == "calmo", "texto do vento")
	local d = G.glideState(sb)
	ok(d.wind >= -3 and d.wind <= 3 and G.glideThrows(sb) == GL.FREE_DAY and G.glideHas(sb, "paper") and not G.glideHas(sb, "glider"), "vento sorteado, 5 lançamentos, só o avião de papel")
	ok(G.act(sb, "glideThrow", { m = "glider", a = "mid" }) ~= nil and G.act(sb, "glideThrow", { m = "xx", a = "mid" }) ~= nil and G.act(sb, "glideThrow", { m = "paper", a = "zz" }) ~= nil and G.glideThrows(sb) == GL.FREE_DAY, "modelo trancado ou inválido não gasta")
	-- lançamento com vento conhecido: distância dentro da faixa prevista
	d.wind = 3
	local e1, r1 = G.act(sb, "glideThrow", { m = "paper", a = "high" })
	local c1 = GL.dist("paper", "high", 3)
	ok(e1 == nil and r1.wind == 3 and r1.dist >= c1 - GL.JITTER and r1.dist <= c1 + GL.JITTER and G.glideFree(sb) == GL.FREE_DAY - 1, "usa o vento mostrado e cai na faixa prevista")
	ok(r1.next == d.wind and d.last.d == r1.dist and d.rec == r1.dist and sb.stats.glideBest == r1.dist and r1.rec, "recorde e vento novo")
	-- metas: força uma distância alta pelo recorde e lança com o biplano
	d.rec = 42
	d.wind = 3
	local g0 = sb.res.gold
	local _, r2 = G.act(sb, "glideThrow", { m = "biplane", a = "high" })
	local expectHits = 0
	for _, t in GL.TARGETS do
		if r2.dist >= t.m then
			expectHits += 1
		end
	end
	ok(r2.dist >= 56 and #r2.hits >= 2 and sb.res.gold > g0 and d.got["1"] and d.got["2"], "metas do dia pagam")
	local nGot = 0
	for _ in d.got do
		nGot += 1
	end
	d.wind = 3
	local _, r3 = G.act(sb, "glideThrow", { m = "biplane", a = "high" })
	ok(#r3.hits <= 1 and (r3.rew == nil or #r3.hits == 1), "meta já paga não paga de novo")
	-- pacotes
	while G.glideFree(sb) > 0 do
		G.act(sb, "glideThrow", { m = "paper", a = "mid" })
	end
	ok(G.act(sb, "glideThrow", { m = "paper", a = "mid" }) ~= nil, "sem lançamentos")
	sb.gems = 0
	ok(G.act(sb, "glideBuy") ~= nil, "pacote sem diamantes")
	sb.gems = 100
	ok(G.act(sb, "glideBuy") == nil and G.glideThrows(sb) == GL.PACK and sb.gems == 100 - GL.PACK_GEMS, "compra lançamentos")
	G.act(sb, "glideBuy")
	G.act(sb, "glideBuy")
	ok(G.act(sb, "glideBuy") ~= nil and G.glideThrows(sb) == GL.PACK * GL.MAX_PACKS, "limite de pacotes")
	ok(G.act(sb, "glideThrow", { m = "paper", a = "low" }) == nil and G.glideThrows(sb) == GL.PACK * GL.MAX_PACKS - 1, "lançamento extra")
	-- troféus pelo recorde
	d.rec = 53
	ok(G.glideTrophies(sb) == 2 and G.act(sb, "glideTrophy", { i = 2 }) == nil and G.act(sb, "glideTrophy", { i = 2 }) ~= nil and G.act(sb, "glideTrophy", { i = 3 }) ~= nil and G.act(sb, "glideTrophy", { i = 9 }) ~= nil, "troféus")
	-- vento uniforme de −3 a +3
	local seenW = {}
	for _ = 1, 400 do
		d.extra = 5
		local _, r = G.act(sb, "glideThrow", { m = "paper", a = "mid" })
		if r then
			seenW[r.next] = true
		end
	end
	local all7 = true
	for wv = -3, 3 do
		if not seenW[wv] then
			all7 = false
		end
	end
	ok(all7 and seenW[4] == nil and seenW[-4] == nil, "vento vai de −3 a +3")
	T += 86400
	ok(G.glideFree(sb) == GL.FREE_DAY and G.glideState(sb).best == 0 and next(G.glideState(sb).got) == nil and G.glideState(sb).rec >= 53, "dia novo: metas e melhor do dia zeram, recorde fica")
	local found, unl = false, 0
	for _, a in G.activities(sb) do
		if a.id == "glide" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "glide" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("glide") and G.Data.ACH_BY_ID.glide ~= nil, "Aeromodelos na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 30 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN28"), require("../src/client/Locale/ES28")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução dos aeromodelos com problema: " .. pt)
		end
	end
	local need = { "Concurso de Aeromodelos" }
	for _, x in GL.MODELS do
		table.insert(need, x.name)
	end
	for _, x in GL.ANGLES do
		table.insert(need, x.name)
	end
	for _, t in GL.TROPHIES do
		table.insert(need, t.name)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("aeromodelos sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Aeromodelos traduzido em inglês e espanhol")
	T = keepT
end

-- telas de aliança, relatórios, correio e nação refeitas: EN29/ES29 com as mesmas chaves e os mesmos {}
do
	local en, es = require("../src/client/Locale/EN29"), require("../src/client/Locale/ES29")
	local bad = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			bad += 1
			print("tradução da aliança com problema: " .. pt)
		end
	end
	for pt in es do
		if en[pt] == nil then
			bad += 1
			print("tradução da aliança só em espanhol: " .. pt)
		end
	end
	ok(bad == 0, "Aliança, relatórios e nação traduzidos em inglês e espanhol")
end

-- ======================================================================
-- Grande Prêmio da Cavalaria
-- ======================================================================
do
	local DB = G.Derby
	local keepT = T
	T = 1797768000
	local sb = G.newState("Joquei")
	sb.b.hq.lvl = 1
	ok(G.act(sb, "derbyBet", { i = 1 }) ~= nil, "QG 1: hipódromo fechado")
	sb.b.hq.lvl = DB.HQ
	local hq = G.castle(sb)
	local sum = 0
	for _, c in DB.CHANCES do
		sum += c
	end
	ok(sum == 100 and #DB.CHANCES == DB.LANES, "chances somam 100%")
	local d = G.derbyState(sb)
	local sumR, seen = 0, {}
	for k = 1, DB.LANES do
		sumR += d.race.ch[k]
		seen[d.race.h[k]] = true
	end
	local nSeen = 0
	for _ in seen do
		nSeen += 1
	end
	ok(sumR == 100 and nSeen == DB.LANES and G.derbyFree(sb) == DB.FREE_DAY, "páreo com 5 cavalos diferentes e chances somando 100")
	-- prêmio proporcional a 100 ÷ chance (média igual em qualquer cavalo)
	local w32, w10 = DB.winReward(32, 2), DB.winReward(10, 2)
	ok(w32.gold == math.floor(300 * 100 / 32) * 2 and w10.gold == 3000 * 2 and w10.gems == 20 and DB.winReward(14, 1).gems == 10 and DB.winReward(20, 1).gems == nil, "prêmio pela chance")
	-- sorteio com pesos
	ok(DB.pick({ 32, 24, 20, 14, 10 }, {}, 0) == 1 and DB.pick({ 32, 24, 20, 14, 10 }, {}, 0.999) == 5 and DB.pick({ 32, 24, 20, 14, 10 }, { [1] = true }, 0) == 2 and DB.pick({ 50, 50 }, {}, 0.5) == 2, "sorteio com pesos")
	ok(G.act(sb, "derbyBet", { i = 0 }) ~= nil and G.act(sb, "derbyBet", { i = 6 }) ~= nil and G.act(sb, "derbyBet", { i = 1.5 }) ~= nil and G.act(sb, "derbyBet", {}) ~= nil and G.derbyFree(sb) == DB.FREE_DAY, "cavalo inválido não gasta")
	-- aposta: ordem de chegada com todos os cavalos e prêmio certo
	local oldRace = d.race
	local g0, f0 = sb.res.gold, sb.res.food
	local e1, r1 = G.act(sb, "derbyBet", { i = 2 })
	local okOrder = r1 and #r1.order == DB.LANES
	local inOrder = {}
	for _, x in r1.order do
		inOrder[x] = true
	end
	for k = 1, DB.LANES do
		okOrder = okOrder and inOrder[k] == true
	end
	ok(e1 == nil and okOrder and r1.place == table.find(r1.order, 2) and G.derbyFree(sb) == DB.FREE_DAY - 1, "ordem de chegada completa")
	ok(d.race ~= oldRace and d.last.pick == 2 and d.last.ch == oldRace.ch and d.total == 1, "páreo novo depois da corrida")
	if r1.place == 1 then
		local w = DB.winReward(oldRace.ch[2], hq)
		ok(sb.res.gold - g0 == w.gold and d.wins == 1 and sb.stats.derbyWins == 1, "vitória paga")
	elseif r1.place == 2 then
		ok(sb.res.food - f0 == DB.PLACE_FOOD * hq and sb.res.gold == g0 and r1.rew ~= nil, "2º lugar paga consolo")
	else
		ok(sb.res.gold == g0 and sb.res.food == f0 and r1.rew == nil, "fora do pódio não paga")
	end
	-- frequência: o favorito vence perto de 32% e a zebra perto de 10%
	local wins = {}
	for _ = 1, 4000 do
		local o = DB.order({ 32, 24, 20, 14, 10 }, math.random)
		wins[o[1]] = (wins[o[1]] or 0) + 1
	end
	ok(math.abs(wins[1] / 4000 - 0.32) < 0.04 and math.abs(wins[5] / 4000 - 0.10) < 0.03, "vitórias batem com as chances")
	-- páreos pagos
	while G.derbyFree(sb) > 0 do
		G.act(sb, "derbyBet", { i = 1 })
	end
	ok(G.act(sb, "derbyBet", { i = 1 }) ~= nil, "sem páreo grátis pede pagamento")
	sb.gems = 0
	ok(G.act(sb, "derbyBet", { i = 1, paid = true }) ~= nil, "páreo pago sem diamantes")
	sb.gems = 1000
	local gemsBefore = sb.gems
	local spent = 0
	for _ = 1, DB.MAX_EXTRA do
		local g1 = sb.gems
		local e, r = G.act(sb, "derbyBet", { i = 1, paid = true })
		ok(e == nil, "páreo pago")
		spent += g1 - sb.gems + ((r and r.rew and r.rew.gems) or 0)
	end
	ok(spent == DB.EXTRA_GEMS * DB.MAX_EXTRA and G.act(sb, "derbyBet", { i = 1, paid = true }) ~= nil and gemsBefore > 0, "limite de páreos pagos")
	-- troféus
	d.wins = 5
	ok(G.derbyTrophies(sb) >= 1 and G.act(sb, "derbyTrophy", { i = 2 }) == nil and G.act(sb, "derbyTrophy", { i = 2 }) ~= nil and G.act(sb, "derbyTrophy", { i = 3 }) ~= nil and G.act(sb, "derbyTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.derbyFree(sb) == DB.FREE_DAY and G.derbyState(sb).paid == 0 and G.derbyState(sb).wins == 5, "dia novo: páreos voltam, vitórias ficam")
	local found, unl = false, 0
	for _, a in G.activities(sb) do
		if a.id == "derby" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "derby" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("derby") and G.Data.ACH_BY_ID.derby ~= nil, "Grande Prêmio na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 32 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN30"), require("../src/client/Locale/ES30")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução do hipódromo com problema: " .. pt)
		end
	end
	local need = { "Grande Prêmio da Cavalaria" }
	for _, x in DB.HORSES do
		table.insert(need, x.name)
	end
	for _, t in DB.TROPHIES do
		table.insert(need, t.name)
	end
	for _, x in DB.CALLS do
		table.insert(need, x)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("hipódromo sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Grande Prêmio traduzido em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Duelo Tático
-- ======================================================================
do
	local DU = G.Duel
	local keepT = T
	T = 1797768000
	local sb = G.newState("Tatico")
	sb.b.hq.lvl = 1
	ok(G.act(sb, "duelStart") ~= nil, "QG 1: duelo fechado")
	sb.b.hq.lvl = DU.HQ
	ok(DU.round("cav", "art") == 1 and DU.round("art", "inf") == 1 and DU.round("inf", "cav") == 1 and DU.round("art", "cav") == -1 and DU.round("inf", "inf") == 0, "triângulo das tropas")
	local allSum = true
	for _, r in DU.RIVALS do
		local t = 0
		for _, p in r.pref do
			t += p
		end
		allSum = allSum and t == 100 and #r.pref == #DU.UNITS
	end
	ok(allSum, "preferências dos rivais somam 100%")
	ok(DU.pick({ 50, 25, 25 }, 0) == "inf" and DU.pick({ 50, 25, 25 }, 0.6) == "cav" and DU.pick({ 50, 25, 25 }, 0.99) == "art", "sorteio da tropa do rival")
	ok(DU.winChance({ 50, 25, 25 }, "art") == 50 and DU.winChance({ 50, 25, 25 }, "inf") == 25 and DU.winChance({ 20, 60, 20 }, "inf") == 60, "chance de vencer a rodada")
	ok(G.act(sb, "duelPlay", { u = "inf" }) ~= nil, "sem partida não joga")
	local d = G.duelState(sb)
	ok(G.act(sb, "duelStart") == nil and d.match and d.match.rival == 1 and G.duelFree(sb) == DU.FREE_DAY - 1 and G.act(sb, "duelStart") ~= nil, "começa partida (uma por vez)")
	ok(G.act(sb, "duelPlay", { u = "xx" }) ~= nil and #d.match.rounds == 0, "tropa inválida não conta")
	-- joga até acabar e confere placar e prêmio
	local g0 = sb.res.gold
	local res
	for _ = 1, DU.MAX_ROUNDS do
		local e, r = G.act(sb, "duelPlay", { u = "art" })
		ok(e == nil and DU.round(r.me, r.foe) == r.r, "rodada coerente")
		res = r
		if r.done then
			break
		end
	end
	ok(res.done and d.match == nil and d.last ~= nil and (d.last.me >= DU.TARGET or d.last.foe >= DU.TARGET or #d.last.rounds == DU.MAX_ROUNDS), "partida termina")
	if res.win then
		ok(d.step == 2 and d.wins == 1 and sb.stats.duelWins == 1 and sb.res.gold - g0 == DU.WIN.gold * 1 * G.castle(sb), "vitória sobe um degrau e paga")
	else
		ok(d.step == 1 and sb.res.gold == g0 and res.rew.food == DU.LOSE.food * G.castle(sb), "derrota paga consolo e fica no degrau")
	end
	-- frequência do sorteio bate com a preferência
	local cnt = { inf = 0, cav = 0, art = 0 }
	for _ = 1, 4000 do
		local u = DU.pick(DU.RIVALS[2].pref, math.random())
		cnt[u] += 1
	end
	ok(math.abs(cnt.cav / 4000 - 0.60) < 0.04 and math.abs(cnt.inf / 4000 - 0.20) < 0.04, "rival escolhe com a preferência mostrada")
	-- campeão: força o último degrau e vitória
	d.step = #DU.RIVALS
	d.match = { rival = #DU.RIVALS, me = DU.TARGET - 1, foe = 0, rounds = {} }
	local champ = false
	for _ = 1, 40 do
		if not d.match then
			break
		end
		d.match.foe = 0
		local _, r = G.act(sb, "duelPlay", { u = "cav" })
		if r.done then
			champ = r.champ == true
		end
	end
	ok(champ and d.champs == 1 and d.step == 1, "vencer o 5º rival dá o título e recomeça a escada")
	-- empates demais: vence quem tem mais pontos
	d.match = { rival = 1, me = 1, foe = 1, rounds = {} }
	for _ = 1, DU.MAX_ROUNDS - 1 do
		table.insert(d.match.rounds, { m = "inf", f = "inf", r = 0 })
	end
	local _, rLast = G.act(sb, "duelPlay", { u = "inf" })
	ok(rLast.done and #d.last.rounds == DU.MAX_ROUNDS, "limite de rodadas encerra a partida")
	-- partidas pagas
	while G.duelFree(sb) > 0 do
		G.act(sb, "duelStart")
		d.match = nil
	end
	ok(G.act(sb, "duelStart") ~= nil, "sem partida grátis")
	sb.gems = 0
	ok(G.act(sb, "duelStart", { paid = true }) ~= nil, "partida paga sem diamantes")
	sb.gems = 100
	for _ = 1, DU.MAX_EXTRA do
		ok(G.act(sb, "duelStart", { paid = true }) == nil, "partida paga")
		d.match = nil
	end
	ok(sb.gems == 100 - DU.EXTRA_GEMS * DU.MAX_EXTRA and G.act(sb, "duelStart", { paid = true }) ~= nil, "limite de partidas pagas")
	-- troféus
	d.champs = 3
	ok(G.duelTrophies(sb) == 2 and G.act(sb, "duelTrophy", { i = 2 }) == nil and G.act(sb, "duelTrophy", { i = 2 }) ~= nil and G.act(sb, "duelTrophy", { i = 3 }) ~= nil and G.act(sb, "duelTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.duelFree(sb) == DU.FREE_DAY and G.duelState(sb).paid == 0 and G.duelState(sb).champs == 3, "dia novo")
	local found, unl = false, 0
	for _, a in G.activities(sb) do
		if a.id == "duel" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "duel" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("duel") and G.Data.ACH_BY_ID.duel ~= nil, "Duelo na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 32 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN31"), require("../src/client/Locale/ES31")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução do duelo com problema: " .. pt)
		end
	end
	local need = { "Duelo Tático" }
	for _, x in DU.UNITS do
		table.insert(need, x.name)
	end
	for _, x in DU.RIVALS do
		table.insert(need, x.name)
	end
	for _, t in DU.TROPHIES do
		table.insert(need, t.name)
	end
	for _, x in DU.TIPS do
		table.insert(need, x)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("duelo sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Duelo Tático traduzido em inglês e espanhol")
	T = keepT
end

-- ======================================================================
-- Quebra-Cabeça do Cartógrafo
-- ======================================================================
do
	local PZ = G.Puzzle
	local keepT = T
	T = 1797768000
	local sb = G.newState("Cartografo")
	sb.b.hq.lvl = 1
	ok(G.act(sb, "puzzleNew") ~= nil, "QG 1: quebra-cabeça fechado")
	sb.b.hq.lvl = PZ.HQ
	ok(#PZ.neighbors(5) == 4 and #PZ.neighbors(1) == 2 and #PZ.neighbors(2) == 3 and table.find(PZ.neighbors(9), 6) and table.find(PZ.neighbors(9), 8), "vizinhos das casas")
	ok(PZ.isSolved(PZ.solved()) and PZ.inPlace(PZ.solved()) == 8, "figura pronta")
	local allOk = true
	for _ = 1, 200 do
		local b = PZ.scramble(math.random)
		local seen = {}
		for _, v in b do
			seen[v] = true
		end
		for v = 0, 8 do
			allOk = allOk and seen[v] == true
		end
		allOk = allOk and not PZ.isSolved(b) and #b == 9
	end
	ok(allOk, "embaralhado tem todas as peças e nunca vem pronto")
	ok(PZ.tier(20) == 1 and PZ.tier(30) == 1 and PZ.tier(31) == 2 and PZ.tier(51) == 3, "estrelas por movimentos")
	local d = G.puzzleState(sb)
	ok(G.act(sb, "puzzleMove", { i = 1 }) ~= nil, "sem mapa não mexe")
	ok(G.act(sb, "puzzleNew") == nil and d.board and G.puzzleFree(sb) == PZ.FREE_DAY - 1 and G.act(sb, "puzzleNew") ~= nil, "começa mapa (um por vez)")
	-- monta um tabuleiro a um passo da solução
	d.board = { 1, 2, 3, 4, 5, 6, 7, 0, 8 }
	d.moves = 0
	ok(G.act(sb, "puzzleMove", { i = 1 }) ~= nil and G.act(sb, "puzzleMove", { i = 8 }) ~= nil and G.act(sb, "puzzleMove", { i = 0 }) ~= nil and G.act(sb, "puzzleMove", { i = 2.5 }) ~= nil and d.moves == 0, "movimento inválido não conta")
	local g0 = sb.res.gold
	local e1, r1 = G.act(sb, "puzzleMove", { i = 9 })
	ok(e1 == nil and r1.done and r1.win and r1.stars == 3 and d.board == nil and d.solved == 1 and sb.stats.puzzleSolved == 1 and d.best == 1, "mapa montado")
	ok(sb.res.gold - g0 == PZ.TIERS[1].gold * G.castle(sb) and r1.rew.gems == PZ.TIERS[1].gems, "prêmio de 3 estrelas")
	-- movimento comum troca a peça com a casa vazia
	G.act(sb, "puzzleNew", { paid = true }) -- ainda tinha um grátis
	ok(d.paid == 0 and G.puzzleFree(sb) == 0, "grátis antes do pago")
	d.board = nil
	sb.gems = 100
	ok(G.act(sb, "puzzleNew", { paid = true }) == nil and sb.gems == 100 - PZ.EXTRA_GEMS and d.paid == 1, "mapa extra pago")
	d.board = { 1, 2, 3, 4, 0, 5, 7, 8, 6 }
	d.moves = 10
	local _, r2 = G.act(sb, "puzzleMove", { i = 6 })
	ok(r2.moves == 11 and d.board[5] == 5 and d.board[6] == 0 and not r2.done, "peça desliza para a casa vazia")
	local _, r3 = G.act(sb, "puzzleMove", { i = 9 })
	ok(r3.done and r3.win and r3.stars == 3, "montado em 12")
	-- desistir
	G.act(sb, "puzzleNew", { paid = true })
	ok(G.act(sb, "puzzleQuit") == nil and d.board == nil and d.last.win == false and G.act(sb, "puzzleQuit") ~= nil, "desistir")
	-- limite de movimentos
	G.act(sb, "puzzleNew", { paid = true })
	d.moves = PZ.MAX_MOVES - 1
	d.board = { 2, 1, 3, 4, 5, 6, 7, 0, 8 }
	local _, r4 = G.act(sb, "puzzleMove", { i = 7 })
	ok(r4.done and not r4.win and d.board == nil, "passou do limite de movimentos")
	ok(G.act(sb, "puzzleNew", { paid = true }) ~= nil, "limite de mapas extras")
	-- troféus
	d.solved = 15
	ok(G.puzzleTrophies(sb) == 2 and G.act(sb, "puzzleTrophy", { i = 2 }) == nil and G.act(sb, "puzzleTrophy", { i = 2 }) ~= nil and G.act(sb, "puzzleTrophy", { i = 3 }) ~= nil and G.act(sb, "puzzleTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.puzzleFree(sb) == PZ.FREE_DAY and G.puzzleState(sb).paid == 0 and G.puzzleState(sb).solved == 15, "dia novo")
	local found, unl = false, 0
	for _, a in G.activities(sb) do
		if a.id == "puzzle" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "puzzle" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("puzzle") and G.Data.ACH_BY_ID.puzzle ~= nil, "Quebra-Cabeça na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 34 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN32"), require("../src/client/Locale/ES32")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução do quebra-cabeça com problema: " .. pt)
		end
	end
	local need = { "Quebra-Cabeça do Cartógrafo" }
	for _, x in PZ.PICS do
		table.insert(need, x.name)
	end
	for _, x in PZ.TIERS do
		table.insert(need, x.name)
	end
	for _, t in PZ.TROPHIES do
		table.insert(need, t.name)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("quebra-cabeça sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Quebra-Cabeça traduzido em inglês e espanhol")
	T = keepT
end

-- Batalha Naval do Almirantado
do
	local NV = G.Navy
	local keepT = T
	T = 1797768000
	local sb = G.newState("Almirante")
	sb.b.hq.lvl = 1
	ok(G.act(sb, "navyStart") ~= nil, "QG 1: batalha naval fechada")
	sb.b.hq.lvl = NV.HQ
	ok(#NV.cross(1) == 2 and #NV.cross(8) == 4 and #NV.area(1) == 4 and #NV.area(8) == 9 and #NV.cross(36) == 2, "vizinhos no mar 6×6")
	-- frota: 8 casas, navios inteiros em linha e sem encostar
	local placeOk = true
	for _ = 1, 300 do
		local g = NV.place(math.random)
		local cnt = 0
		for _, v in g do
			if v ~= 0 then
				cnt += 1
			end
		end
		placeOk = placeOk and cnt == 8 and #g == 36
		for k, sh in NV.FLEET do
			local cells = NV.cellsOf(g, k)
			placeOk = placeOk and #cells == sh.len
			if #cells > 1 then
				local r1, c1 = NV.rc(cells[1])
				local r2, c2 = NV.rc(cells[#cells])
				placeOk = placeOk and ((r1 == r2 and c2 - c1 == sh.len - 1) or (c1 == c2 and r2 - r1 == sh.len - 1))
			end
			for _, i in cells do
				for _, a in NV.area(i) do
					placeOk = placeOk and (g[a] == 0 or g[a] == k)
				end
			end
		end
	end
	ok(placeOk, "frota posicionada certinho e sem navios encostados")
	-- radar e afundamento
	local g = table.create(36, 0)
	g[1], g[2], g[3] = 1, 1, 1
	local hits = table.create(36, 0)
	ok(NV.scan(g, hits, 8) == 3 and NV.scan(g, hits, 36) == 0, "radar conta partes de navio")
	hits[1], hits[2] = 2, 2
	ok(not NV.isSunk(g, hits, 1) and NV.scan(g, hits, 8) == 1, "navio ainda não afundou")
	hits[3] = 2
	ok(NV.isSunk(g, hits, 1), "navio afundado")
	-- pontaria do rival: 100% caça em volta do acerto, seguindo a linha
	local hm = table.create(36, 0)
	hm[15] = 2
	local huntOk = true
	for _ = 1, 100 do
		local j = NV.aiPick(hm, 100, math.random)
		huntOk = huntOk and table.find(NV.cross(15), j) ~= nil
	end
	hm[16] = 2
	for _ = 1, 100 do
		local j = NV.aiPick(hm, 100, math.random)
		huntOk = huntOk and (j == 14 or j == 17)
	end
	ok(huntOk, "rival esperto caça o navio na linha certa")
	local hm2 = table.create(36, 0)
	hm2[1] = 3
	local banOk = true
	for _ = 1, 200 do
		local j = NV.aiPick(hm2, 100, math.random)
		banOk = banOk and j ~= 2 and j ~= 7 and j ~= 8 and j ~= 1
	end
	ok(banOk, "rival esperto não atira em volta de navio afundado")
	-- partida
	local d = G.navyState(sb)
	ok(G.act(sb, "navyFire", { i = 1 }) ~= nil, "sem batalha não atira")
	ok(G.act(sb, "navyStart") == nil and d.game and sb._navy and sb._navy.foe and G.navyFree(sb) == NV.FREE_DAY - 1 and G.act(sb, "navyStart") ~= nil, "começa batalha (uma por vez)")
	ok(G.act(sb, "navyShuffle") == nil, "reposiciona antes do primeiro tiro")
	-- mar inimigo conhecido para o teste
	local foe = table.create(36, 0)
	foe[1], foe[2], foe[3] = 1, 1, 1
	foe[13], foe[19] = 2, 2
	foe[6], foe[12] = 3, 3
	foe[36] = 4
	sb._navy.foe = foe
	-- sua frota longe dos primeiros tiros possíveis não importa: o rival só atira quando você erra
	local e1, r1 = G.act(sb, "navyFire", { i = 1 })
	ok(e1 == nil and r1.hit and not r1.foeShots and d.game.shots[1] == 2, "acertou e atira de novo")
	ok(G.act(sb, "navyFire", { i = 1 }) ~= nil and G.act(sb, "navyFire", { i = 0 }) ~= nil and G.act(sb, "navyFire", { i = 2.5 }) ~= nil and G.act(sb, "navyFire", { i = 37 }) ~= nil, "tiro inválido")
	ok(G.act(sb, "navyShuffle") ~= nil, "frota fixa depois do primeiro tiro")
	G.act(sb, "navyFire", { i = 2 })
	local _, r3 = G.act(sb, "navyFire", { i = 3 })
	ok(r3.sunk == 1 and d.game.shots[1] == 3 and d.game.shots[3] == 3, "afundou o encouraçado")
	local _, r4 = G.act(sb, "navyFire", { i = 20 })
	local missOk = r4 and not r4.hit and d.game and d.game.shots[20] == 1 and type(r4.foeShots) == "table" and #r4.foeShots >= 1
	ok(missOk, "errou e o rival atira")
	local any = 0
	for _, v in d.game.hitMe do
		if v ~= 0 then
			any += 1
		end
	end
	ok(any == #r4.foeShots, "tiros do rival marcados no seu mar")
	ok(G.act(sb, "navyScan", { i = 33 }) == nil and d.game.scan.n == 0 and G.act(sb, "navyScan", { i = 8 }) ~= nil, "radar uma vez por batalha")
	-- impede derrota para o teste: frota sua sem tiros recebidos
	for i = 1, 36 do
		d.game.hitMe[i] = 0
	end
	for _, i in { 13, 19, 6, 12 } do
		G.act(sb, "navyFire", { i = i })
	end
	local g0, gm0 = sb.res.gold, sb.gems
	local e5, r5 = G.act(sb, "navyFire", { i = 36 })
	ok(e5 == nil and r5.done and r5.win and r5.perfect and d.game == nil and sb._navy == nil and d.wins == 1 and d.step == 2 and sb.stats.navyWins == 1, "venceu a batalha")
	ok(sb.res.gold - g0 == NV.WIN_BASE * G.castle(sb) and sb.gems - gm0 == NV.WIN_GEMS + NV.PERFECT_GEMS, "prêmio da vitória perfeita")
	-- derrota: deixa a frota inimiga longe e a sua quase toda afundada
	G.act(sb, "navyStart")
	local gm = d.game
	for i = 1, 36 do
		gm.mine[i] = 0
		gm.hitMe[i] = 1
	end
	gm.mine[36] = 4
	gm.hitMe[36] = 0
	for k = 1, 3 do
		gm.mine[k] = k
		gm.hitMe[k] = 3
	end
	sb._navy.foe = foe
	local f0 = sb.res.food
	local _, r6 = G.act(sb, "navyFire", { i = 30 })
	ok(r6.done and not r6.win and r6.foe and r6.foe[1] == 1 and d.game == nil and d.step == 2 and sb.res.food - f0 == NV.LOSE_FOOD * G.castle(sb), "perdeu e vê a frota inimiga")
	-- campeão
	sb.gems = 100
	d.used = NV.FREE_DAY
	ok(G.act(sb, "navyStart", { paid = true }) == nil and sb.gems == 100 - NV.EXTRA_GEMS and d.paid == 1, "batalha extra paga")
	d.step = #NV.RIVALS
	d.game.rival = #NV.RIVALS
	local foe2 = table.create(36, 0)
	foe2[36] = 1
	sb._navy.foe = foe2
	local _, r7 = G.act(sb, "navyFire", { i = 36 })
	ok(r7.win and r7.champ and d.step == 1 and d.champs == 1 and r7.rew.items and r7.rew.items.token == 1, "campeão dos mares")
	G.act(sb, "navyStart", { paid = true })
	ok(G.act(sb, "navyQuit") == nil and d.game == nil and sb._navy == nil and G.act(sb, "navyQuit") ~= nil, "desistir")
	G.act(sb, "navyStart", { paid = true })
	G.act(sb, "navyQuit")
	ok(G.act(sb, "navyStart", { paid = true }) ~= nil, "limite de batalhas extras")
	d.wins = 15
	ok(G.navyTrophies(sb) == 2 and G.act(sb, "navyTrophy", { i = 2 }) == nil and G.act(sb, "navyTrophy", { i = 2 }) ~= nil and G.act(sb, "navyTrophy", { i = 3 }) ~= nil and G.act(sb, "navyTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.navyFree(sb) == NV.FREE_DAY and G.navyState(sb).paid == 0 and G.navyState(sb).wins == 15, "dia novo")
	-- partida inteira com tiros a esmo sempre termina
	local endOk = true
	for _ = 1, 20 do
		local sx = G.newState("Mar")
		sx.b.hq.lvl = NV.HQ
		G.act(sx, "navyStart")
		local dx = G.navyState(sx)
		local n = 0
		while dx.game and n < 80 do
			local free = {}
			for i, v in dx.game.shots do
				if v == 0 then
					table.insert(free, i)
				end
			end
			G.act(sx, "navyFire", { i = free[math.random(1, #free)] })
			n += 1
		end
		endOk = endOk and dx.game == nil and dx.games == 1
	end
	ok(endOk, "partidas inteiras terminam")
	local found, unl = false, 0
	for _, a in G.activities(sb) do
		if a.id == "navy" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "navy" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("navy") and G.Data.ACH_BY_ID.navy ~= nil, "Batalha Naval na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN33"), require("../src/client/Locale/ES33")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução da batalha naval com problema: " .. pt)
		end
	end
	local need = { "Batalha Naval do Almirantado" }
	for _, x in NV.FLEET do
		table.insert(need, x.name)
	end
	for _, x in NV.RIVALS do
		table.insert(need, x.name)
		table.insert(need, x.text)
	end
	for _, x in NV.TROPHIES do
		table.insert(need, x.name)
	end
	for _, x in NV.TIPS do
		table.insert(need, x)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("batalha naval sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Batalha Naval traduzida em inglês e espanhol")
	T = keepT
end

-- Bandeiras na Colina
do
	local HL = G.Hill
	local keepT = T
	T = 1797768000
	local sb = G.newState("Colina")
	sb.b.hq.lvl = 1
	ok(G.act(sb, "hillStart") ~= nil, "QG 1: colina fechada")
	sb.b.hq.lvl = HL.HQ
	local b = HL.empty()
	ok(#b == 42 and HL.dropRow(b, 1) == 1 and #HL.validCols(b) == 7, "painel vazio")
	for r = 1, 6 do
		b[HL.idx(r, 3)] = 1
	end
	ok(HL.dropRow(b, 3) == nil and #HL.validCols(b) == 6, "coluna cheia")
	local b2 = HL.empty()
	b2[HL.idx(1, 1)], b2[HL.idx(1, 2)], b2[HL.idx(1, 3)] = 1, 1, 1
	ok(HL.winsWith(b2, 4, 1) and not HL.winsWith(b2, 5, 1) and b2[HL.idx(1, 4)] == 0, "deitado: ganha na 4ª coluna")
	b2[HL.idx(1, 4)] = 1
	local ln = HL.lineAt(b2, 1, 4, 1)
	ok(ln ~= nil and #ln == 4, "linha de 4 achada")
	-- diagonal
	local b3 = HL.empty()
	for k = 1, 4 do
		for r = 1, k - 1 do
			b3[HL.idx(r, k)] = 2
		end
		b3[HL.idx(k, k)] = 1
	end
	ok(HL.lineAt(b3, 4, 4, 1) ~= nil and HL.lineAt(b3, 1, 2, 2) == nil, "diagonal")
	-- sargento e coronel ganham e bloqueiam
	local b4 = HL.empty()
	b4[HL.idx(1, 1)], b4[HL.idx(1, 2)], b4[HL.idx(1, 3)] = 1, 1, 1
	local blockOk = true
	for _ = 1, 30 do
		blockOk = blockOk and HL.aiPick(b4, 2, 100, math.random) == 4 and HL.aiPick(b4, 3, 100, math.random) == 4
	end
	ok(blockOk, "rival bloqueia a sua vitória")
	b4[HL.idx(2, 5)], b4[HL.idx(1, 5)], b4[HL.idx(1, 6)], b4[HL.idx(1, 7)] = 0, 2, 2, 2
	b4[HL.idx(2, 6)], b4[HL.idx(2, 7)] = 2, 2
	b4[HL.idx(1, 5)] = 0
	b4[HL.idx(1, 4)] = 2
	-- agora o rival tem 4,6,7 na fileira 1 e ganha em 5
	local winOk = true
	for _ = 1, 30 do
		winOk = winOk and HL.aiPick(b4, 2, 100, math.random) == 5 and HL.aiPick(b4, 3, 100, math.random) == 5
	end
	ok(winOk, "rival ganha quando pode")
	-- partida
	local d = G.hillState(sb)
	ok(G.act(sb, "hillDrop", { c = 1 }) ~= nil, "sem partida não joga")
	ok(G.act(sb, "hillStart") == nil and d.game and G.hillFree(sb) == HL.FREE_DAY - 1 and G.act(sb, "hillStart") ~= nil, "começa partida (uma por vez)")
	ok(G.act(sb, "hillDrop", { c = 0 }) ~= nil and G.act(sb, "hillDrop", { c = 8 }) ~= nil and G.act(sb, "hillDrop", { c = 2.5 }) ~= nil, "coluna inválida")
	local e1, r1 = G.act(sb, "hillDrop", { c = 4 })
	ok(e1 == nil and r1.r == 1 and type(r1.foe) == "number" and d.game.board[HL.idx(1, 4)] == 1 and d.game.mine == 1, "solta bandeira e o rival responde")
	local twos = 0
	for _, v in d.game.board do
		if v == 2 then
			twos += 1
		end
	end
	ok(twos == 1, "uma bandeira do rival")
	-- vitória: monta 3 deitadas e o rival longe
	local gm = d.game
	gm.board = HL.empty()
	gm.board[HL.idx(1, 1)], gm.board[HL.idx(1, 2)], gm.board[HL.idx(1, 3)] = 1, 1, 1
	gm.board[HL.idx(2, 1)], gm.board[HL.idx(2, 2)] = 2, 2
	gm.mine = 3
	local g0, gm0 = sb.res.gold, sb.gems
	local _, r2 = G.act(sb, "hillDrop", { c = 4 })
	ok(r2.done and r2.result == "win" and r2.fast and #r2.line == 4 and d.game == nil and d.wins == 1 and d.step == 2 and sb.stats.hillWins == 1, "vitória")
	ok(sb.res.gold - g0 == HL.WIN_BASE * G.castle(sb) and sb.gems - gm0 == HL.WIN_GEMS + HL.FAST_GEMS, "prêmio com bônus de rapidez")
	-- derrota
	G.act(sb, "hillStart")
	gm = d.game
	gm.board[HL.idx(1, 5)], gm.board[HL.idx(1, 6)], gm.board[HL.idx(1, 7)] = 2, 2, 2
	gm.board[HL.idx(1, 1)] = 1
	local f0 = sb.res.food
	local _, r3 = G.act(sb, "hillDrop", { c = 1 })
	ok(r3.done and r3.result == "lose" and r3.foe == 4 and d.game == nil and d.step == 2 and sb.res.food - f0 == HL.LOSE_FOOD * G.castle(sb), "derrota: rival completa a linha")
	-- empate: painel cheio
	sb.gems = 100
	d.used = HL.FREE_DAY
	ok(G.act(sb, "hillStart", { paid = true }) == nil and sb.gems == 100 - HL.EXTRA_GEMS and d.paid == 1, "partida extra paga")
	gm = d.game
	local pat = { 1, 1, 2, 2, 1, 1, 2 }
	for r = 1, 6 do
		for c = 1, 7 do
			local v = pat[((c - 1 + (if (r - 1) % 2 == 1 then 2 else 0)) % 7) + 1]
			gm.board[HL.idx(r, c)] = v
		end
	end
	gm.board[HL.idx(6, 7)] = 0
	local fullOk = HL.lineAt(gm.board, 1, 1, 1) == nil
	local _, r4 = G.act(sb, "hillDrop", { c = 7 })
	ok(r4 and r4.done and (r4.result == "draw" or r4.result == "win"), "painel cheio termina")
	ok(fullOk, "padrão do empate sem linha")
	-- campeão
	G.act(sb, "hillStart", { paid = true })
	d.step = #HL.RIVALS
	gm = d.game
	gm.rival = #HL.RIVALS
	gm.board[HL.idx(1, 1)], gm.board[HL.idx(1, 2)], gm.board[HL.idx(1, 3)] = 1, 1, 1
	gm.board[HL.idx(2, 1)], gm.board[HL.idx(2, 2)] = 2, 2
	local _, r5 = G.act(sb, "hillDrop", { c = 4 })
	ok(r5.result == "win" and r5.champ and d.step == 1 and d.champs == 1 and r5.rew.items.token == 1, "campeão da colina")
	G.act(sb, "hillStart", { paid = true })
	ok(G.act(sb, "hillQuit") == nil and d.game == nil and G.act(sb, "hillQuit") ~= nil, "desistir")
	ok(G.act(sb, "hillStart", { paid = true }) ~= nil, "limite de partidas extras")
	d.wins = 15
	ok(G.hillTrophies(sb) == 2 and G.act(sb, "hillTrophy", { i = 2 }) == nil and G.act(sb, "hillTrophy", { i = 2 }) ~= nil and G.act(sb, "hillTrophy", { i = 3 }) ~= nil and G.act(sb, "hillTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.hillFree(sb) == HL.FREE_DAY and G.hillState(sb).paid == 0, "dia novo")
	-- partidas inteiras ao acaso contra os 3 sempre terminam; o coronel ganha quase sempre de quem joga ao acaso
	local endOk, colonel = true, 0
	for k = 1, 30 do
		local sx = G.newState("C")
		sx.b.hq.lvl = HL.HQ
		local dx = G.hillState(sx)
		dx.step = (k % 3) + 1
		G.act(sx, "hillStart")
		local n = 0
		local res
		while dx.game and n < 30 do
			local v = HL.validCols(dx.game.board)
			_, res = G.act(sx, "hillDrop", { c = v[math.random(1, #v)] })
			n += 1
		end
		endOk = endOk and dx.game == nil
		if k % 3 == 2 and res and res.result == "lose" then
			colonel += 1
		end
	end
	ok(endOk, "partidas inteiras terminam")
	ok(colonel >= 7, "coronel vence quem joga ao acaso (" .. colonel .. "/10)")
	local found, unl = false, 0
	for _, a in G.activities(sb) do
		if a.id == "hill" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "hill" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("hill") and G.Data.ACH_BY_ID.hill ~= nil, "Colina na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN34"), require("../src/client/Locale/ES34")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução da colina com problema: " .. pt)
		end
	end
	local need = { "Bandeiras na Colina" }
	for _, x in HL.RIVALS do
		table.insert(need, x.name)
		table.insert(need, x.text)
	end
	for _, x in HL.TROPHIES do
		table.insert(need, x.name)
	end
	for _, x in HL.TIPS do
		table.insert(need, x)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("colina sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Bandeiras na Colina traduzidas em inglês e espanhol")
	T = keepT
end

-- Enigma dos Brasões
do
	local SU = G.Sudoku
	local keepT = T
	T = 1797768000
	local sb = G.newState("Arauto")
	sb.b.hq.lvl = 1
	ok(G.act(sb, "sudoNew", { size = 4 }) ~= nil, "QG 1: enigma fechado")
	sb.b.hq.lvl = SU.HQ
	local z4, z6 = SU.size(4), SU.size(6)
	ok(#SU.peers(z4, 1) == 7 and #SU.peers(z6, 1) == 12 and SU.size(5) == nil, "vizinhos da casa (fileira, coluna e bloco)")
	local fullOk, uniqOk, keepOk = true, true, true
	for k = 1, 40 do
		local z = if k % 2 == 0 then z4 else z6
		local sol = SU.full(z, math.random)
		fullOk = fullOk and SU.valid(z, sol)
		local g = SU.puzzle(z, sol, math.random)
		uniqOk = uniqOk and SU.count(z, g, 2) == 1
		local givens = 0
		for i, v in g do
			if v ~= 0 then
				givens += 1
				uniqOk = uniqOk and v == sol[i]
			end
		end
		keepOk = keepOk and givens >= z.keep and givens < z.n * z.n
	end
	ok(fullOk, "quadro completo segue as regras")
	ok(uniqOk, "enigma tem uma única solução")
	ok(keepOk, "enigma deixa casas vazias")
	ok(SU.stars(3) == 3 and SU.stars(1) == 1 and SU.reward(z6, 3, 2).gems == 25 and SU.reward(z4, 1, 2).gems == nil and SU.reward(z4, 2, 3).gold == 900, "estrelas e prêmios")
	local d = G.sudokuState(sb)
	ok(G.act(sb, "sudoPlace", { i = 1, v = 1 }) ~= nil, "sem enigma não joga")
	ok(G.act(sb, "sudoNew", { size = 5 }) ~= nil and G.act(sb, "sudoNew") ~= nil, "tamanho inválido")
	ok(G.act(sb, "sudoNew", { size = 4 }) == nil and d.game and sb._sudo and G.sudokuFree(sb) == SU.FREE_DAY - 1 and G.act(sb, "sudoNew", { size = 4 }) ~= nil, "começa enigma (um por vez)")
	local sol = sb._sudo.sol
	local gm = d.game
	local empty = {}
	for i, v in gm.grid do
		if v == 0 then
			table.insert(empty, i)
		end
	end
	local e1 = empty[1]
	local wrongV = (sol[e1] % 4) + 1
	local g1 = empty[2] and gm.grid
	ok(G.act(sb, "sudoPlace", { i = e1, v = 0 }) ~= nil and G.act(sb, "sudoPlace", { i = 0, v = 1 }) ~= nil and G.act(sb, "sudoPlace", { i = e1, v = 1.5 }) ~= nil, "jogada inválida")
	local given1
	for i, v in gm.given do
		if v then
			given1 = i
			break
		end
	end
	ok(G.act(sb, "sudoPlace", { i = given1, v = 1 }) ~= nil, "casa que já veio não muda")
	local _, rw = G.act(sb, "sudoPlace", { i = e1, v = wrongV })
	ok(rw.wrong and gm.hearts == SU.HEARTS - 1 and gm.grid[e1] == 0 and gm.wrong == e1, "errou e perde coração")
	local g0 = sb.res.gold
	local last
	for _, i in empty do
		_, last = G.act(sb, "sudoPlace", { i = i, v = sol[i] })
	end
	ok(last.done and last.win and last.stars == 2 and d.game == nil and sb._sudo == nil and d.solved == 1 and sb.stats.sudokuSolved == 1, "enigma resolvido com 2 estrelas")
	ok(sb.res.gold - g0 == z4.gold * G.castle(sb) and last.rew.gems == z4.gems[2], "prêmio de 2 estrelas")
	ok(g1 ~= nil, "tinha mais de uma casa vazia")
	-- perder todos os corações
	G.act(sb, "sudoNew", { size = 6 })
	gm = d.game
	sol = sb._sudo.sol
	local ev
	for i, v in gm.grid do
		if v == 0 then
			ev = i
			break
		end
	end
	local res
	for _ = 1, SU.HEARTS do
		_, res = G.act(sb, "sudoPlace", { i = ev, v = (sol[ev] % 6) + 1 })
	end
	ok(res.done and not res.win and res.sol and #res.sol == 36 and d.game == nil and sb._sudo == nil, "sem corações acaba e mostra a solução")
	sb.gems = 100
	ok(G.act(sb, "sudoNew", { size = 4 }) == nil and d.paid == 0, "último grátis")
	ok(G.act(sb, "sudoQuit") == nil and d.game == nil and G.act(sb, "sudoQuit") ~= nil, "desistir")
	ok(G.act(sb, "sudoNew", { size = 4 }) ~= nil, "sem grátis precisa pagar")
	ok(G.act(sb, "sudoNew", { size = 6, paid = true }) == nil and sb.gems == 100 - SU.EXTRA_GEMS and d.paid == 1, "enigma extra pago")
	G.act(sb, "sudoQuit")
	G.act(sb, "sudoNew", { size = 4, paid = true })
	G.act(sb, "sudoQuit")
	G.act(sb, "sudoNew", { size = 4, paid = true })
	G.act(sb, "sudoQuit")
	ok(G.act(sb, "sudoNew", { size = 4, paid = true }) ~= nil, "limite de enigmas extras")
	d.solved = 15
	ok(G.sudokuTrophies(sb) == 2 and G.act(sb, "sudoTrophy", { i = 2 }) == nil and G.act(sb, "sudoTrophy", { i = 2 }) ~= nil and G.act(sb, "sudoTrophy", { i = 3 }) ~= nil and G.act(sb, "sudoTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.sudokuFree(sb) == SU.FREE_DAY and G.sudokuState(sb).paid == 0, "dia novo")
	local found, unl = false, 0
	for _, a in G.activities(sb) do
		if a.id == "sudoku" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "sudoku" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("sudoku") and G.Data.ACH_BY_ID.sudoku ~= nil, "Enigma na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN35"), require("../src/client/Locale/ES35")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução do enigma com problema: " .. pt)
		end
	end
	local need = { "Enigma dos Brasões" }
	for _, x in SU.SIZES do
		table.insert(need, x.name)
	end
	for _, x in SU.TROPHIES do
		table.insert(need, x.name)
	end
	for _, x in SU.TIPS do
		table.insert(need, x)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("enigma sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Enigma dos Brasões traduzido em inglês e espanhol")
	T = keepT
end

-- Oleoduto do Reino
do
	local PI = G.Pipe
	local keepT = T
	T = 1797768000
	local sp = G.newState("Encanador")
	sp.b.hq.lvl = 1
	ok(G.act(sp, "pipeNew") ~= nil, "QG 1: oleoduto fechado")
	sp.b.hq.lvl = PI.HQ
	ok(PI.rot(PI.UP) == PI.RIGHT and PI.rot(PI.LEFT) == PI.UP and PI.rot(5) == 10 and PI.rot(15) == 15, "girar cano")
	ok(PI.turns(1, 2) == 1 and PI.turns(1, 8) == 3 and PI.turns(5, 5) == 0 and PI.turns(5, 10) == 1, "giros mínimos")
	local netOk, scrOk = true, true
	for _ = 1, 60 do
		local sol = PI.network(math.random)
		netOk = netOk and PI.solved(sol)
		for i, m in sol do
			netOk = netOk and m ~= 0
			local r, c = PI.rc(i)
			-- nunca aponta para fora (só o poço, na esquerda da fileira do poço)
			if r == 0 then netOk = netOk and bit32.band(m, PI.UP) == 0 end
			if r == PI.N - 1 then netOk = netOk and bit32.band(m, PI.DOWN) == 0 end
			if c == PI.N - 1 then netOk = netOk and bit32.band(m, PI.RIGHT) == 0 end
			if c == 0 and r ~= PI.SRC - 1 then netOk = netOk and bit32.band(m, PI.LEFT) == 0 end
		end
		local b, need = PI.scramble(sol, math.random)
		scrOk = scrOk and not PI.solved(b) and need >= 1
		local back = 0
		for i, m in b do
			back += PI.turns(m, sol[i])
		end
		scrOk = scrOk and back == need
	end
	ok(netOk, "rede de canos passa por todas as casas sem sair do quadro")
	ok(scrOk, "quadro embaralhado não vem resolvido")
	ok(PI.tier(10, 10) == 1 and PI.tier(15, 10) == 2 and PI.tier(30, 10) == 3 and PI.reward(1, 2).gems == 15 and PI.reward(3, 2).gems == nil and PI.reward(2, 3).gold == 1500, "estrelas e prêmios")
	local d = G.pipeState(sp)
	ok(G.act(sp, "pipeTurn", { i = 1 }) ~= nil, "sem quadro não gira")
	local _, r0 = G.act(sp, "pipeNew")
	ok(r0 and d.board and d.min == r0.min and G.pipeFree(sp) == PI.FREE_DAY - 1 and G.act(sp, "pipeNew") ~= nil, "começa oleoduto (um por vez)")
	ok(G.act(sp, "pipeTurn", { i = 0 }) ~= nil and G.act(sp, "pipeTurn", { i = 26 }) ~= nil and G.act(sp, "pipeTurn", { i = 1.5 }) ~= nil and G.act(sp, "pipeTurn") ~= nil, "giro inválido")
	-- resolver: gira cada cano até a posição certa, sem saber a solução (busca pela forma mais simples: força bruta por cano não serve)
	-- usamos uma solução calculada: refaz a rede a partir do quadro? Mais simples: troca o quadro por um conhecido
	local sol = PI.network(math.random)
	local b = {}
	for i, m in sol do
		b[i] = m
	end
	local i1 = PI.idx(PI.SRC - 1, 0)
	b[i1] = PI.rot(PI.rot(PI.rot(sol[i1])))
	d.board, d.min, d.moves = b, PI.turns(b[i1], sol[i1]), 0
	local g0 = sp.res.gold
	local last
	repeat
		_, last = G.act(sp, "pipeTurn", { i = i1 })
	until last.done or d.moves > 4
	ok(last.done and last.win and last.stars == 3 and d.board == nil and d.solved == 1 and sp.stats.pipeSolved == 1 and d.best <= 1, "oleoduto ligado com 3 estrelas")
	ok(sp.res.gold - g0 == PI.TIERS[1].gold * G.castle(sp) and last.rew.gems == PI.TIERS[1].gems, "prêmio de 3 estrelas")
	-- limite de giros
	G.act(sp, "pipeNew")
	local res
	local n = 0
	repeat
		-- gira sempre um canto que nunca liga sozinho: a ponta (1,1) gira e volta
		_, res = G.act(sp, "pipeTurn", { i = 1 })
		n += 1
	until res.done or n > PI.MAX_MOVES + 5
	ok(res.done and n <= PI.MAX_MOVES and d.board == nil, "oleoduto acaba no limite de giros ou ligado")
	sp.gems = 100
	ok(G.act(sp, "pipeNew") == nil and d.paid == 0, "último grátis")
	ok(G.act(sp, "pipeQuit") == nil and d.board == nil and G.act(sp, "pipeQuit") ~= nil, "desistir")
	ok(G.act(sp, "pipeNew") ~= nil, "sem grátis precisa pagar")
	ok(G.act(sp, "pipeNew", { paid = true }) == nil and sp.gems == 100 - PI.EXTRA_GEMS and d.paid == 1, "oleoduto extra pago")
	G.act(sp, "pipeQuit")
	G.act(sp, "pipeNew", { paid = true })
	G.act(sp, "pipeQuit")
	G.act(sp, "pipeNew", { paid = true })
	G.act(sp, "pipeQuit")
	ok(G.act(sp, "pipeNew", { paid = true }) ~= nil, "limite de oleodutos extras")
	d.solved = 15
	ok(G.pipeTrophies(sp) == 2 and G.act(sp, "pipeTrophy", { i = 2 }) == nil and G.act(sp, "pipeTrophy", { i = 2 }) ~= nil and G.act(sp, "pipeTrophy", { i = 3 }) ~= nil and G.act(sp, "pipeTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.pipeFree(sp) == PI.FREE_DAY and G.pipeState(sp).paid == 0, "dia novo")
	local found, unl = false, 0
	for _, a in G.activities(sp) do
		if a.id == "pipe" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "pipe" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("pipe") and G.Data.ACH_BY_ID.pipe ~= nil, "Oleoduto na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN36"), require("../src/client/Locale/ES36")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução do oleoduto com problema: " .. pt)
		end
	end
	local need = { "Oleoduto do Reino" }
	for _, x in PI.TIERS do
		table.insert(need, x.name)
	end
	for _, x in PI.TROPHIES do
		table.insert(need, x.name)
	end
	for _, x in PI.TIPS do
		table.insert(need, x)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("oleoduto sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Oleoduto do Reino traduzido em inglês e espanhol")
	T = keepT
end

-- Torres do Depósito
do
	local DP = G.Crates
	local keepT = T
	T = 1797768000
	local sc = G.newState("Intendente")
	sc.b.hq.lvl = 1
	ok(G.act(sc, "cratesNew", { lvl = 1 }) ~= nil, "QG 1: depósito fechado")
	sc.b.hq.lvl = DP.HQ
	ok(DP.min(3) == 7 and DP.min(6) == 63 and DP.stars(7, 3) == 3 and DP.stars(10, 3) == 2 and DP.stars(11, 3) == 1 and DP.stars(15, 4) == 3, "mínimo e estrelas")
	ok(DP.reward(1, 3, 2).gold == 500 and DP.reward(1, 1, 2).gold == 250 and DP.reward(4, 3, 1).gems == 12 and DP.reward(4, 2, 1).gems == nil, "prêmios")
	local pg = DP.start(3)
	ok(#pg[1] == 3 and pg[1][1] == 3 and pg[1][3] == 1 and DP.canMove(pg, 1, 2) == 1 and DP.canMove(pg, 2, 1) == nil and DP.canMove(pg, 1, 1) == nil, "pilha inicial e movimento")
	local d = G.cratesState(sc)
	ok(G.act(sc, "cratesMove", { from = 1, to = 3 }) ~= nil, "sem pilha não move")
	ok(G.act(sc, "cratesNew") ~= nil and G.act(sc, "cratesNew", { lvl = 9 }) ~= nil and G.act(sc, "cratesNew", { lvl = 2 }) ~= nil, "nível inválido ou ainda fechado")
	ok(G.act(sc, "cratesNew", { lvl = 1 }) == nil and d.game and G.cratesFree(sc) == DP.FREE_DAY - 1 and G.act(sc, "cratesNew", { lvl = 1 }) ~= nil, "começa pilha (uma por vez)")
	ok(G.act(sc, "cratesMove", { from = 2, to = 3 }) ~= nil and G.act(sc, "cratesMove", { from = 1, to = 1 }) ~= nil and G.act(sc, "cratesMove", { from = 1, to = 4 }) ~= nil and G.act(sc, "cratesMove", { from = 1.5, to = 2 }) ~= nil, "movimento inválido")
	G.act(sc, "cratesMove", { from = 1, to = 2 })
	ok(G.act(sc, "cratesMove", { from = 1, to = 2 }) ~= nil and d.game.moves == 1, "caixa grande não vai sobre pequena")
	G.act(sc, "cratesMove", { from = 2, to = 1 })
	d.game.moves = 0
	-- solução ótima (recursiva)
	local function solve(n: number, a: number, b: number, c: number, out: { { number } })
		if n == 0 then
			return
		end
		solve(n - 1, a, c, b, out)
		table.insert(out, { a, c })
		solve(n - 1, b, a, c, out)
	end
	local moves = {}
	solve(3, 1, 2, 3, moves)
	local g0 = sc.res.gold
	local last
	for _, mv in moves do
		local err
		err, last = G.act(sc, "cratesMove", { from = mv[1], to = mv[2] })
		if err then
			print("erro: " .. err)
		end
	end
	ok(last.done and last.win and last.stars == 3 and last.unlocked and d.top == 2 and d.game == nil and d.solved == 1 and sc.stats.cratesSolved == 1 and d.best["1"] == 7, "pilha levada no mínimo, libera o próximo nível")
	ok(sc.res.gold - g0 == DP.reward(1, 3, G.castle(sc)).gold, "prêmio de 3 estrelas")
	-- nível 2 com movimentos a mais (2 estrelas)
	G.act(sc, "cratesNew", { lvl = 2 })
	G.act(sc, "cratesMove", { from = 1, to = 2 })
	G.act(sc, "cratesMove", { from = 2, to = 1 })
	moves = {}
	solve(4, 1, 2, 3, moves)
	for _, mv in moves do
		_, last = G.act(sc, "cratesMove", { from = mv[1], to = mv[2] })
	end
	ok(last.done and last.win and last.stars == 2 and last.moves == 17 and d.top == 3, "nível 2 com 2 estrelas")
	-- limite de movimentos
	sc.gems = 100
	d.used = DP.FREE_DAY
	G.act(sc, "cratesNew", { lvl = 1, paid = true })
	ok(d.paid == 1 and sc.gems == 100 - DP.EXTRA_GEMS, "pilha extra pago")
	local res
	for _ = 1, DP.maxMoves(3) do
		_, res = G.act(sc, "cratesMove", { from = 1, to = 2 })
		if res.done then
			break
		end
		_, res = G.act(sc, "cratesMove", { from = 2, to = 1 })
		if res.done then
			break
		end
	end
	ok(res.done and not res.win and d.game == nil, "acaba no limite de movimentos")
	ok(G.act(sc, "cratesNew", { lvl = 1 }) ~= nil, "sem grátis precisa pagar")
	G.act(sc, "cratesNew", { lvl = 1, paid = true })
	ok(G.act(sc, "cratesQuit") == nil and d.game == nil and G.act(sc, "cratesQuit") ~= nil, "desistir")
	G.act(sc, "cratesNew", { lvl = 1, paid = true })
	G.act(sc, "cratesQuit")
	ok(G.act(sc, "cratesNew", { lvl = 1, paid = true }) ~= nil, "limite de pilhas extras")
	d.solved = 15
	ok(G.cratesTrophies(sc) == 2 and G.act(sc, "cratesTrophy", { i = 2 }) == nil and G.act(sc, "cratesTrophy", { i = 2 }) ~= nil and G.act(sc, "cratesTrophy", { i = 3 }) ~= nil and G.act(sc, "cratesTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.cratesFree(sc) == DP.FREE_DAY and G.cratesState(sc).paid == 0, "dia novo")
	local found, unl = false, 0
	for _, a in G.activities(sc) do
		if a.id == "crates" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "crates" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("crates") and G.Data.ACH_BY_ID.crates ~= nil, "Depósito na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN37"), require("../src/client/Locale/ES37")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução do depósito com problema: " .. pt)
		end
	end
	local need = { "Torres do Depósito" }
	for _, x in DP.LEVELS do
		table.insert(need, x.name)
	end
	for _, x in DP.TROPHIES do
		table.insert(need, x.name)
	end
	for _, x in DP.TIPS do
		table.insert(need, x)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("depósito sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Torres do Depósito traduzido em inglês e espanhol")
	T = keepT
end

-- Luzes da Árvore (Natal)
do
	local LT = G.Lights
	local keepT = T
	T = 1797768000 -- 20/12
	local sl = G.newState("Eletricista")
	sl.b.hq.lvl = 1
	ok(G.act(sl, "lightsNew", { lvl = 1 }) ~= nil, "QG 1: luzes fechadas")
	sl.b.hq.lvl = LT.HQ
	ok(LT.N == 24 and #LT.hits(LT.at[33]) == 5 and #LT.hits(1) == 2 and #LT.hits(LT.at[60]) == 2, "árvore de 24 lâmpadas e vizinhas")
	local b0 = table.create(LT.N, true)
	ok(LT.minTaps(b0) == 0 and LT.allOn(b0), "árvore acesa: zero toques")
	LT.tap(b0, 5)
	ok(LT.minTaps(b0) == 1 and not LT.allOn(b0), "um toque desfaz um toque")
	LT.tap(b0, 5)
	ok(LT.allOn(b0), "tocar duas vezes volta ao começo")
	-- mínimo confere com força bruta (até 3 toques)
	local bruteOk = true
	for _ = 1, 25 do
		local b = table.create(LT.N, true)
		for _ = 1, 3 do
			LT.tap(b, math.random(1, LT.N))
		end
		local mn = LT.minTaps(b)
		local best = 99
		if LT.allOn(b) then
			best = 0
		end
		for i = 1, LT.N do
			local c1 = table.clone(b)
			LT.tap(c1, i)
			if LT.allOn(c1) then
				best = math.min(best, 1)
			end
			for j = i + 1, LT.N do
				local c2 = table.clone(c1)
				LT.tap(c2, j)
				if LT.allOn(c2) then
					best = math.min(best, 2)
				end
				for k = j + 1, LT.N do
					local c3 = table.clone(c2)
					LT.tap(c3, k)
					if LT.allOn(c3) then
						best = math.min(best, 3)
					end
				end
			end
		end
		bruteOk = bruteOk and best == mn
	end
	ok(bruteOk, "mínimo de toques confere com força bruta")
	local scrOk = true
	for _, L in LT.LEVELS do
		for _ = 1, 10 do
			local b, mn = LT.scramble(L.taps, math.random)
			scrOk = scrOk and not LT.allOn(b) and mn >= 1 and mn <= L.taps and LT.minTaps(b) == mn
		end
	end
	ok(scrOk, "árvore embaralhada tem solução e mínimo certo")
	ok(LT.stars(3, 3) == 3 and LT.stars(7, 3) == 2 and LT.stars(8, 3) == 1 and LT.reward(1, 3, 2).gold == 600 and LT.reward(3, 3, 1).gems == 15 and LT.reward(3, 2, 1).gems == nil, "estrelas e prêmios")
	ok(LT.season(1797768000) == 2026 and LT.season(1799000000) == 2026, "temporada de Natal atravessa o ano")
	local d = G.lightsState(sl)
	ok(G.act(sl, "lightsTap", { i = 1 }) ~= nil and G.act(sl, "lightsNew") ~= nil and G.act(sl, "lightsNew", { lvl = 7 }) ~= nil, "sem árvore não toca; nível inválido")
	ok(G.act(sl, "lightsNew", { lvl = 1 }) == nil and d.game and G.lightsFree(sl) == LT.FREE_DAY - 1 and G.act(sl, "lightsNew", { lvl = 1 }) ~= nil, "começa árvore (uma por vez)")
	ok(G.act(sl, "lightsTap", { i = 0 }) ~= nil and G.act(sl, "lightsTap", { i = 25 }) ~= nil and G.act(sl, "lightsTap", { i = 2.5 }) ~= nil, "toque inválido")
	-- árvore conhecida: dois toques para resolver
	local b = table.create(LT.N, true)
	LT.tap(b, 1)
	LT.tap(b, 20)
	d.game.b, d.game.min, d.game.taps = b, LT.minTaps(b), 0
	local g0 = sl.res.gold
	G.act(sl, "lightsTap", { i = 1 })
	local _, last = G.act(sl, "lightsTap", { i = 20 })
	ok(last.done and last.win and last.stars == 3 and last.hung == 1 and d.game == nil and d.solved == 1 and sl.stats.lightsSolved == 1, "árvore acesa no mínimo, enfeite pendurado")
	ok(sl.res.gold - g0 == LT.reward(1, 3, G.castle(sl)).gold, "prêmio de 3 estrelas")
	-- limite de toques
	G.act(sl, "lightsNew", { lvl = 2 })
	local res
	for _ = 1, LT.MAX_TAPS do
		_, res = G.act(sl, "lightsTap", { i = 3 })
		if res.done then
			break
		end
	end
	ok(res.done and d.game == nil, "acaba no limite de toques")
	sl.gems = 100
	ok(G.act(sl, "lightsNew", { lvl = 1 }) == nil and d.paid == 0, "último grátis")
	ok(G.act(sl, "lightsQuit") == nil and d.game == nil and G.act(sl, "lightsQuit") ~= nil, "desistir")
	ok(G.act(sl, "lightsNew", { lvl = 1 }) ~= nil, "sem grátis precisa pagar")
	ok(G.act(sl, "lightsNew", { lvl = 3, paid = true }) == nil and sl.gems == 100 - LT.EXTRA_GEMS and d.paid == 1, "árvore extra paga")
	G.act(sl, "lightsQuit")
	G.act(sl, "lightsNew", { lvl = 1, paid = true })
	G.act(sl, "lightsQuit")
	G.act(sl, "lightsNew", { lvl = 1, paid = true })
	G.act(sl, "lightsQuit")
	ok(G.act(sl, "lightsNew", { lvl = 1, paid = true }) ~= nil, "limite de árvores extras")
	-- estrela do topo
	ok(G.act(sl, "lightsStar") ~= nil, "estrela só com 24 enfeites")
	d.hung = LT.GOAL
	local gem0 = sl.gems
	ok(G.lightsTrophies(sl) == 1 and G.act(sl, "lightsStar") == nil and sl.gems == gem0 + LT.STAR_REW.gems and G.act(sl, "lightsStar") ~= nil, "estrela do topo uma vez por temporada")
	d.solved = 15
	ok(G.lightsTrophies(sl) == 2 and G.act(sl, "lightsTrophy", { i = 2 }) == nil and G.act(sl, "lightsTrophy", { i = 2 }) ~= nil and G.act(sl, "lightsTrophy", { i = 3 }) ~= nil and G.act(sl, "lightsTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.lightsFree(sl) == LT.FREE_DAY and G.lightsState(sl).paid == 0, "dia novo")
	local found, unl = false, 0
	for _, a in G.activities(sl) do
		if a.id == "lights" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "lights" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("lights") and G.Data.ACH_BY_ID.lights ~= nil, "Luzes na Central, no aviso de novos recursos e conquista")
	-- fora do Natal: some da Central e não começa; temporada nova zera os enfeites
	T = 1797768000 + 86400 * 60 -- fevereiro
	local found2 = false
	for _, a in G.activities(sl) do
		if a.id == "lights" then
			found2 = true
		end
	end
	ok(not found2 and G.act(sl, "lightsNew", { lvl = 1 }) ~= nil and G.lightsReady(sl) == 0, "fora do Natal fica fechado")
	T = 1797768000 + 86400 * 365
	ok(G.lightsState(sl).hung == 0 and not G.lightsState(sl).star and G.lightsState(sl).solved == 15, "Natal novo: árvore da cidade recomeça")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN38"), require("../src/client/Locale/ES38")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução das luzes com problema: " .. pt)
		end
	end
	local need = { "Luzes da Árvore" }
	for _, x in LT.LEVELS do
		table.insert(need, x.name)
	end
	for _, x in LT.TROPHIES do
		table.insert(need, x.name)
	end
	for _, x in LT.TIPS do
		table.insert(need, x)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("luzes sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Luzes da Árvore traduzido em inglês e espanhol")
	T = keepT
end

-- Cerco das Fichas
do
	local RV = G.Reversi
	local keepT = T
	T = 1797768000
	local sr = G.newState("Cercador")
	sr.b.hq.lvl = 1
	ok(G.act(sr, "reversiStart") ~= nil, "QG 1: cerco fechado")
	sr.b.hq.lvl = RV.HQ
	local b = RV.start()
	local a0, z0 = RV.count(b)
	ok(a0 == 2 and z0 == 2 and #RV.moves(b, 1) == 4 and #RV.moves(b, 2) == 4, "tabuleiro inicial: 4 jogadas para cada lado")
	local m1 = RV.idx(2, 3)
	ok(#RV.flips(b, m1, 1) == 1 and #RV.flips(b, RV.idx(0, 0), 1) == 0 and #RV.flips(b, RV.idx(3, 3), 1) == 0, "cercar vira fichas")
	RV.apply(b, m1, 1)
	local a1, z1 = RV.count(b)
	ok(a1 == 4 and z1 == 1 and b[RV.idx(3, 3)] == 1, "jogada vira a ficha cercada")
	-- vira em várias direções ao mesmo tempo
	local b2 = table.create(64, 0)
	b2[RV.idx(2, 3)], b2[RV.idx(4, 3)], b2[RV.idx(3, 2)], b2[RV.idx(3, 4)] = 2, 2, 2, 2
	b2[RV.idx(1, 3)], b2[RV.idx(5, 3)], b2[RV.idx(3, 1)], b2[RV.idx(3, 5)] = 1, 1, 1, 1
	ok(#RV.flips(b2, RV.idx(3, 3), 1) == 4 and #RV.flips(b2, RV.idx(3, 3), 2) == 0, "cerca em várias direções")
	-- os três rivais sempre fazem jogadas válidas e as partidas aleatórias terminam
	local aiOk, endOk = true, true
	for lvl = 1, 3 do
		for _ = 1, 3 do
			local bb = RV.start()
			local turn, passes, n = 1, 0, 0
			while passes < 2 and n < 80 do
				n += 1
				local i
				if turn == 1 then
					local mv = RV.moves(bb, 1)
					i = if #mv > 0 then mv[math.random(1, #mv)] else nil
				else
					i = RV.aiPick(bb, lvl, math.random)
					if i and #RV.flips(bb, i, 2) == 0 then
						aiOk = false
					end
				end
				if i then
					RV.apply(bb, i, turn)
					passes = 0
				else
					passes += 1
				end
				turn = 3 - turn
			end
			endOk = endOk and passes == 2
		end
	end
	ok(aiOk, "rivais só fazem jogadas válidas")
	ok(endOk, "partidas terminam quando ninguém joga")
	-- o Major e o General pegam o canto quando podem
	local bc = table.create(64, 0)
	bc[RV.idx(0, 1)], bc[RV.idx(0, 2)] = 1, 2
	bc[RV.idx(4, 4)], bc[RV.idx(4, 5)] = 1, 2
	local cornerOk = true
	for _, rr in { function(a: number, _b: number) return a end, function(_a: number, b2: number) return b2 end } do
		cornerOk = cornerOk and RV.aiPick(bc, 2, rr) == RV.idx(0, 0) and RV.aiPick(bc, 3, rr) == RV.idx(0, 0)
	end
	ok(cornerOk, "Major e General pegam o canto")
	ok(RV.winReward(2, 3, false).gold == 4200 and RV.winReward(1, 1, true).gems == RV.WIN_GEMS + RV.BIG_GEMS, "prêmio de vitória")
	local d = G.reversiState(sr)
	ok(G.act(sr, "reversiPlay", { i = m1 }) ~= nil, "sem partida não joga")
	ok(G.act(sr, "reversiStart") == nil and d.game and d.game.rival == 1 and G.reversiFree(sr) == RV.FREE_DAY - 1 and G.act(sr, "reversiStart") ~= nil, "começa partida (uma por vez)")
	ok(G.act(sr, "reversiPlay", { i = 0 }) ~= nil and G.act(sr, "reversiPlay", { i = 65 }) ~= nil and G.act(sr, "reversiPlay", { i = 2.5 }) ~= nil and G.act(sr, "reversiPlay", { i = RV.idx(3, 3) }) ~= nil and G.act(sr, "reversiPlay", { i = RV.idx(0, 0) }) ~= nil, "jogada inválida")
	local _, r1 = G.act(sr, "reversiPlay", { i = m1 })
	ok(r1 and #r1.flipped == 1 and #r1.foeMoves == 1 and d.game and d.game.last == r1.foeMoves[1].i, "você joga e o rival responde")
	-- jogar até o fim (sempre a primeira jogada válida)
	local last = r1
	local guard = 0
	while d.game and guard < 70 do
		guard += 1
		local mv = RV.moves(d.game.board, 1)
		_, last = G.act(sr, "reversiPlay", { i = mv[1] })
	end
	ok(last.done and (last.result == "win" or last.result == "draw" or last.result == "lose") and d.game == nil and d.games == 1 and last.you + last.foe <= 64, "partida completa termina com placar")
	-- vitória forçada: tabuleiro quase cheio a seu favor
	G.act(sr, "reversiStart")
	local fb = table.create(64, 1)
	fb[RV.idx(7, 7)] = 0
	fb[RV.idx(7, 6)] = 2
	d.game.board = fb
	d.step = 1
	local g0 = sr.res.gold
	local _, rw = G.act(sr, "reversiPlay", { i = RV.idx(7, 7) })
	ok(rw.done and rw.result == "win" and rw.you == 64 and rw.big and d.step == 2 and sr.stats.reversiWins >= 1, "vitória sobe um degrau")
	ok(sr.res.gold - g0 == RV.winReward(1, G.castle(sr), true).gold, "prêmio da vitória")
	-- campeão no último degrau
	sr.gems = 100
	d.step = #RV.RIVALS
	G.act(sr, "reversiStart")
	local fb2 = table.create(64, 1)
	fb2[RV.idx(7, 7)] = 0
	fb2[RV.idx(7, 6)] = 2
	d.game.board = fb2
	local gem0 = sr.gems
	local _, rc = G.act(sr, "reversiPlay", { i = RV.idx(7, 7) })
	ok(rc.champ and d.step == 1 and d.champs == 1 and sr.gems - gem0 == RV.winReward(#RV.RIVALS, 1, true).gems + RV.CHAMP.gems, "vence o General: campeão e volta ao começo")
	ok(G.act(sr, "reversiStart") ~= nil, "sem grátis precisa pagar")
	ok(G.act(sr, "reversiStart", { paid = true }) == nil and d.paid == 1 and G.act(sr, "reversiQuit") == nil and d.game == nil and G.act(sr, "reversiQuit") ~= nil, "partida extra paga e desistir")
	G.act(sr, "reversiStart", { paid = true })
	G.act(sr, "reversiQuit")
	G.act(sr, "reversiStart", { paid = true })
	G.act(sr, "reversiQuit")
	ok(G.act(sr, "reversiStart", { paid = true }) ~= nil, "limite de partidas extras")
	d.wins = 15
	ok(G.reversiTrophies(sr) == 2 and G.act(sr, "reversiTrophy", { i = 2 }) == nil and G.act(sr, "reversiTrophy", { i = 2 }) ~= nil and G.act(sr, "reversiTrophy", { i = 3 }) ~= nil and G.act(sr, "reversiTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.reversiFree(sr) == RV.FREE_DAY and G.reversiState(sr).paid == 0, "dia novo")
	local found, unl = false, 0
	for _, a in G.activities(sr) do
		if a.id == "reversi" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "reversi" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("reversi") and G.Data.ACH_BY_ID.reversi ~= nil, "Cerco na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN39"), require("../src/client/Locale/ES39")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução do cerco com problema: " .. pt)
		end
	end
	local need = { "Cerco das Fichas" }
	for _, x in RV.RIVALS do
		table.insert(need, x.name)
		table.insert(need, x.text)
	end
	for _, x in RV.TROPHIES do
		table.insert(need, x.name)
	end
	for _, x in RV.TIPS do
		table.insert(need, x)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("cerco sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Cerco das Fichas traduzido em inglês e espanhol")
	T = keepT
end

-- Mosaico Secreto
do
	local MO = G.Mosaic
	local keepT = T
	T = 1797768000
	local sm = G.newState("Fotografo")
	sm.b.hq.lvl = 1
	ok(G.act(sm, "mosaicNew", { size = 5 }) ~= nil, "QG 1: mosaico fechado")
	sm.b.hq.lvl = MO.HQ
	-- toda foto tem o tamanho certo e uma solução só por lógica, em qualquer giro e espelho
	local badPic, ids = 0, {}
	for _, p in MO.PICS do
		ids[p.id] = (ids[p.id] or 0) + 1
		local good = #p.rows == p.n and MO.size(p.n) ~= nil
		for _, r in p.rows do
			if #r ~= p.n then
				good = false
			end
		end
		if good then
			for rot = 0, 3 do
				for m = 0, 1 do
					local g = MO.grid(p, rot, m == 1)
					local rr, cc = MO.clues(g, p.n)
					if not MO.lineSolve(rr, cc, p.n) then
						good = false
					end
				end
			end
		end
		if not good then
			badPic += 1
			print("foto do mosaico com problema: " .. p.id)
		end
	end
	local dup = false
	for _, k in ids do
		if k > 1 then
			dup = true
		end
	end
	ok(badPic == 0 and not dup and #MO.PICS == 12, "12 fotos válidas, cada uma com solução única sem chute")
	local g0 = MO.grid(MO.pic("arrow"), 0, false)
	local r0, c0 = MO.clues(g0, 5)
	ok(r0[1][1] == 1 and r0[2][1] == 3 and #r0[3] == 3 and c0[3][1] == 5 and c0[1][1] == 1, "números das fileiras e colunas")
	local g1 = MO.grid(MO.pic("arrow"), 2, false)
	ok(g1[23] == 1 and g1[3] == 1 and g1[17] == 1 and g1[12] == 0, "giro de 180° vira a seta para baixo")
	local hole = {}
	for i = 1, 5 do
		hole[i] = 0
	end
	local rr0, _ = MO.clues(hole, 1)
	ok(rr0[1][1] == 0, "fileira vazia mostra 0")
	ok(MO.stars(3) == 3 and MO.stars(1) == 1 and MO.reward(MO.SIZES[2], 3, 10).gems == 22 and MO.reward(MO.SIZES[1], 1, 10).gems == nil, "estrelas e prêmios")
	local d = G.mosaicState(sm)
	ok(G.act(sm, "mosaicNew", {}) ~= nil and G.act(sm, "mosaicMark", { i = 1, fill = true }) ~= nil, "pede o tamanho / sem mosaico não marca")
	ok(G.act(sm, "mosaicNew", { size = 5 }) == nil and d.game and d.game.size == 5 and G.mosaicFree(sm) == MO.FREE_DAY - 1 and G.act(sm, "mosaicNew", { size = 8 }) ~= nil, "começa mosaico (um por vez)")
	local sol = sm._mosaic.sol
	ok(type(sol) == "table" and d.game.sol == nil and d.game.grid[1] == 0, "resposta só no servidor")
	-- resolve certo
	local gold0 = sm.res.gold
	local lastRes
	for i = 1, 25 do
		if d.game then
			local e, r = G.act(sm, "mosaicMark", { i = i, fill = sol[i] == 1 })
			ok(e == nil, "marca certa " .. i)
			lastRes = r
		end
	end
	ok(lastRes and lastRes.done and lastRes.win and lastRes.stars == 3 and d.solved == 1 and sm.res.gold > gold0 and d.game == nil and sm._mosaic == nil and sm.stats.mosaicSolved == 1, "foto revelada com 3 estrelas")
	ok(G.mosaicAlbumCount(sm) == 1, "foto vai para o álbum")
	-- erra três vezes
	G.act(sm, "mosaicNew", { size = 8 })
	sol = sm._mosaic.sol
	ok(G.act(sm, "mosaicMark", { i = 0 }) ~= nil and G.act(sm, "mosaicMark", { i = 65 }) ~= nil and G.act(sm, "mosaicMark", { i = 1.5 }) ~= nil, "casa inválida")
	local wrongs, res = 0, nil
	for i = 1, 64 do
		if d.game and wrongs < 3 then
			local e, r = G.act(sm, "mosaicMark", { i = i, fill = sol[i] ~= 1 })
			if e == nil and r.wrong then
				wrongs += 1
				ok(d.game == nil or (d.game.grid[i] == (if sol[i] == 1 then 1 else 2) and G.act(sm, "mosaicMark", { i = i, fill = true }) ~= nil and d.game.bad[tostring(i)] == true), "erro revela a casa e não deixa marcar de novo")
				res = r
			end
		end
	end
	ok(res and res.done and res.win == false and d.game == nil and res.wrong and d.solved == 1 and d.last and d.last.win == false, "3 erros: foto perdida")
	-- sem grátis, pago
	d.used = MO.FREE_DAY
	ok(G.act(sm, "mosaicNew", { size = 5 }) ~= nil, "sem mosaico grátis")
	sm.gems = 100
	ok(G.act(sm, "mosaicNew", { size = 5, paid = true }) == nil and sm.gems == 100 - MO.EXTRA_GEMS and d.paid == 1, "mosaico extra com diamantes")
	ok(G.act(sm, "mosaicQuit") == nil and d.game == nil and sm._mosaic == nil and G.act(sm, "mosaicQuit") ~= nil, "desistir")
	-- álbum completo
	ok(G.act(sm, "mosaicAlbum") ~= nil, "álbum incompleto")
	for _, p in MO.PICS do
		d.album[p.id] = true
	end
	local g2 = sm.gems
	ok(G.mosaicTrophies(sm) == 1 and G.act(sm, "mosaicAlbum") == nil and sm.gems == g2 + MO.ALBUM_REW.gems and G.act(sm, "mosaicAlbum") ~= nil, "prêmio do álbum uma vez")
	d.solved = 15
	ok(G.mosaicTrophies(sm) == 2 and G.act(sm, "mosaicTrophy", { i = 2 }) == nil and G.act(sm, "mosaicTrophy", { i = 2 }) ~= nil and G.act(sm, "mosaicTrophy", { i = 3 }) ~= nil and G.act(sm, "mosaicTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.mosaicFree(sm) == MO.FREE_DAY and G.mosaicState(sm).paid == 0, "dia novo")
	local found, unl = false, 0
	for _, a in G.activities(sm) do
		if a.id == "mosaic" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "mosaic" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("mosaic") and G.Data.ACH_BY_ID.mosaic ~= nil, "Mosaico na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN40"), require("../src/client/Locale/ES40")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução do mosaico com problema: " .. pt)
		end
	end
	local need = { "Mosaico Secreto" }
	for _, x in MO.SIZES do
		table.insert(need, x.name)
	end
	for _, x in MO.PICS do
		table.insert(need, x.name)
	end
	for _, x in MO.TROPHIES do
		table.insert(need, x.name)
	end
	for _, x in MO.TIPS do
		table.insert(need, x)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("mosaico sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Mosaico Secreto traduzido em inglês e espanhol")
	T = keepT
end

-- Pátio Travado
do
	local JM = G.Jam
	local keepT = T
	T = 1797768000
	local sj = G.newState("Manobrista")
	sj.b.hq.lvl = 1
	ok(G.act(sj, "jamNew", { lvl = 1 }) ~= nil, "QG 1: pátio fechado")
	sj.b.hq.lvl = JM.HQ
	-- todo pátio: 36 casas, jipe A deitado na fileira da saída, veículos de 2 ou 3 casas e mínimo conferido
	local badL, lastTier, lastMin = 0, 1, 0
	for i, L in JM.LEVELS do
		local good = #L.board == 36 and JM.TIERS[L.tier] ~= nil and L.tier >= lastTier
		local vs = JM.parse(L.board)
		local a = vs.A
		if not a or not a.h or a.len ~= 2 or (a.a - 1) // 6 ~= JM.ROW then
			good = false
		end
		for ch, v in vs do
			local step = if v.h then 1 else 6
			if v.len < 2 or v.len > 3 then
				good = false
			end
			for j = 0, v.len - 1 do
				if string.sub(L.board, v.a + j * step, v.a + j * step) ~= ch then
					good = false
				end
			end
			if v.h and (v.a - 1) % 6 + v.len > 6 then
				good = false
			end
			if ch ~= "A" and v.h and (v.a - 1) // 6 == JM.ROW then
				good = false
			end
		end
		if good and JM.solve(L.board) ~= L.min then
			good = false
		end
		if good and L.min < lastMin then
			good = false
		end
		lastTier, lastMin = L.tier, L.min
		if not good then
			badL += 1
			print("pátio com problema: " .. i)
		end
	end
	ok(badL == 0 and #JM.LEVELS == 12, "12 pátios válidos, mínimo de manobras conferido pelo resolvedor")
	local b1 = JM.LEVELS[1].board
	ok(JM.move(b1, "A", 13) == nil and JM.move(b1, "A", 99) == nil and JM.move(b1, "Z", 1) == nil and JM.move(b1, ".", 1) == nil, "manobra impossível recusada")
	local r1 = JM.reach(b1, "H")
	ok(#r1 == 4 and JM.move(b1, "H", r1[1]) ~= nil, "jipe anda nas casas livres")
	ok(JM.stars(5, 5) == 3 and JM.stars(8, 5) == 2 and JM.stars(9, 5) == 1 and JM.reward(12, 3, 10).gems == 28 and JM.reward(1, 1, 10).gems == nil, "estrelas e prêmios")
	local d = G.jamState(sj)
	ok(G.act(sj, "jamNew", { lvl = 2 }) ~= nil and G.act(sj, "jamNew", { lvl = 13 }) ~= nil and G.act(sj, "jamMove", { v = "A", to = 15 }) ~= nil, "pátio trancado / inválido / sem partida")
	ok(G.act(sj, "jamNew", { lvl = 1 }) == nil and d.game and d.game.board == b1 and G.jamFree(sj) == JM.FREE_DAY - 1 and G.act(sj, "jamNew", { lvl = 1 }) ~= nil, "começa pátio (um por vez)")
	ok(G.act(sj, "jamMove", { v = "A", to = 30 }) ~= nil and G.act(sj, "jamMove", { v = "A" }) ~= nil and G.act(sj, "jamMove", { v = "AB", to = 1 }) ~= nil and d.game.moves == 0, "manobra inválida não conta")
	-- resolve pela busca: reconstrói o caminho mínimo
	local function path(b: string): { { string | number } }
		local prev: { [string]: any } = { [b] = false }
		local q, head = { b }, 1
		local goal
		while head <= #q do
			local x = q[head]
			head += 1
			if JM.solved(x) then
				goal = x
				break
			end
			for ch in JM.parse(x) do
				for _, to in JM.reach(x, ch) do
					local y = JM.move(x, ch, to) :: string
					if prev[y] == nil then
						prev[y] = { x, ch, to }
						table.insert(q, y)
					end
				end
			end
		end
		local out = {}
		while goal and prev[goal] do
			local p = prev[goal]
			table.insert(out, 1, { p[2], p[3] })
			goal = p[1]
		end
		return out
	end
	local steps = path(b1)
	local gold0 = sj.res.gold
	local res
	for _, sp in steps do
		local e, r = G.act(sj, "jamMove", { v = sp[1], to = sp[2] })
		ok(e == nil, "manobra certa")
		res = r
	end
	ok(#steps == 5 and res and res.done and res.win and res.stars == 3 and d.stars["1"] == 3 and sj.res.gold > gold0 and d.game == nil and G.jamOpen(sj, 2) and sj.stats.jamStars == 3, "pátio 1 liberado com 3 estrelas e abre o 2")
	-- recomeçar e desistir
	G.act(sj, "jamNew", { lvl = 2 })
	local v2 = JM.reach(d.game.board, "E")
	local mv = nil
	for ch in JM.parse(d.game.board) do
		local rr = JM.reach(d.game.board, ch)
		if #rr > 0 and not mv then
			mv = { ch, rr[1] }
		end
	end
	ok(v2 ~= nil and mv ~= nil and G.act(sj, "jamMove", { v = mv[1], to = mv[2] }) == nil and d.game.board ~= JM.LEVELS[2].board, "manobra muda o pátio")
	ok(G.act(sj, "jamReset") == nil and d.game.board == JM.LEVELS[2].board and d.game.moves == 1, "arrumar de novo mantém as manobras")
	ok(G.act(sj, "jamQuit") == nil and d.game == nil and G.act(sj, "jamQuit") ~= nil and G.act(sj, "jamReset") ~= nil, "desistir")
	-- pior estrela não apaga a melhor
	G.act(sj, "jamNew", { lvl = 1 })
	local bb = d.game.board
	for _ = 1, 4 do
		local rr = JM.reach(d.game.board, "H")
		G.act(sj, "jamMove", { v = "H", to = rr[1] })
	end
	for _, sp in path(d.game.board) do
		G.act(sj, "jamMove", { v = sp[1], to = sp[2] })
	end
	ok(bb == b1 and d.game == nil and d.last.win and d.last.stars < 3 and d.stars["1"] == 3, "estrela melhor fica guardada")
	-- sem grátis, pago
	ok(G.act(sj, "jamNew", { lvl = 1 }) ~= nil, "sem pátio grátis")
	sj.gems = 100
	ok(G.act(sj, "jamNew", { lvl = 1, paid = true }) == nil and sj.gems == 100 - JM.EXTRA_GEMS and d.paid == 1, "pátio extra com diamantes")
	G.act(sj, "jamQuit")
	-- limite de manobras
	G.act(sj, "jamNew", { lvl = 1, paid = true })
	d.game.moves = JM.MAX_MOVES - 1
	local rr = JM.reach(d.game.board, "H")
	local _, rl = G.act(sj, "jamMove", { v = "H", to = rr[1] })
	ok(rl and rl.done and rl.win == false and d.game == nil, "manobras demais encerram o pátio")
	for i = 1, 12 do
		d.stars[tostring(i)] = 2
	end
	ok(G.jamStars(sj) == 24 and G.jamTrophies(sj) == 2 and G.act(sj, "jamTrophy", { i = 2 }) == nil and G.act(sj, "jamTrophy", { i = 2 }) ~= nil and G.act(sj, "jamTrophy", { i = 3 }) ~= nil and G.act(sj, "jamTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.jamFree(sj) == JM.FREE_DAY and G.jamState(sj).paid == 0, "dia novo")
	local found, unl = false, 0
	for _, a in G.activities(sj) do
		if a.id == "jam" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "jam" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("jam") and G.Data.ACH_BY_ID.jam ~= nil, "Pátio na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN41"), require("../src/client/Locale/ES41")
	local badT = 0
	for pt, tr in en do
		local _, a1 = string.gsub(pt, "{}", "")
		local _, a2 = string.gsub(tr, "{}", "")
		local _, a3 = string.gsub(es[pt] or "", "{}", "")
		if a1 ~= a2 or a1 ~= a3 or es[pt] == nil then
			badT += 1
			print("tradução do pátio com problema: " .. pt)
		end
	end
	local need = { "Pátio Travado", "Pátio {}" }
	for _, x in JM.TIERS do
		table.insert(need, x.name)
	end
	for _, x in JM.TROPHIES do
		table.insert(need, x.name)
	end
	for _, x in JM.TIPS do
		table.insert(need, x)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("pátio sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Pátio Travado traduzido em inglês e espanhol")
	T = keepT
end

-- Damas do Quartel
do
	local DM = G.Damas
	local keepT = T
	T = 1797768000
	local sd = G.newState("Damista")
	sd.b.hq.lvl = 1
	ok(G.act(sd, "damasStart") ~= nil, "QG 1: damas fechadas")
	sd.b.hq.lvl = DM.HQ
	local b = DM.start()
	local a0, z0 = DM.count(b)
	ok(a0 == 12 and z0 == 12 and #DM.moves(b, 1) == 7 and #DM.moves(b, -1) == 7, "tabuleiro inicial: 12 peças e 7 jogadas para cada lado")
	-- captura obrigatória
	local e = table.create(64, 0)
	e[DM.idx(5, 2)] = 1
	e[DM.idx(4, 3)] = -1
	e[DM.idx(6, 7)] = 1
	local ms = DM.moves(e, 1)
	ok(#ms == 1 and ms[1].from == DM.idx(5, 2) and ms[1].to == DM.idx(3, 4) and ms[1].caps[1] == DM.idx(4, 3), "comer é obrigatório")
	-- captura em cadeia
	local e2 = table.create(64, 0)
	e2[DM.idx(7, 0)] = 1
	e2[DM.idx(6, 1)] = -1
	e2[DM.idx(4, 3)] = -1
	e2[DM.idx(0, 7)] = -1
	local m2 = DM.moves(e2, 1)
	ok(#m2 == 1 and #m2[1].caps == 2 and m2[1].to == DM.idx(3, 4) and #m2[1].path == 2, "come duas em sequência")
	local nb = DM.apply(e2, m2[1])
	local na, nz = DM.count(nb)
	ok(na == 1 and nz == 1 and nb[DM.idx(3, 4)] == 1, "peças comidas saem do tabuleiro")
	-- peça comum não come para trás; General come
	local e3 = table.create(64, 0)
	e3[DM.idx(3, 3)] = 1
	e3[DM.idx(4, 4)] = -1
	e3[DM.idx(0, 1)] = -1
	local m3 = DM.moves(e3, 1)
	ok(#m3 == 2 and #m3[1].caps == 0, "peça comum não come para trás")
	e3[DM.idx(3, 3)] = 2
	local m4 = DM.moves(e3, 1)
	ok(#m4 == 1 and m4[1].to == DM.idx(5, 5), "General come para trás")
	-- promoção encerra a jogada
	local e4 = table.create(64, 0)
	e4[DM.idx(2, 1)] = 1
	e4[DM.idx(1, 2)] = -1
	e4[DM.idx(1, 4)] = -1
	local m5 = DM.moves(e4, 1)
	local nb5, promo = DM.apply(e4, m5[1])
	ok(#m5 == 1 and m5[1].to == DM.idx(0, 3) and #m5[1].caps == 1 and promo and nb5[DM.idx(0, 3)] == 2, "chegar ao fim vira General e encerra a jogada")
	local nb6, promo2 = DM.apply(table.create(64, 0), { from = 1, to = 2, path = { 2 }, caps = {} })
	ok(not promo2 and nb6[2] == 0, "aplicar sem peça não cria peça")
	-- rival sempre joga lances válidos e o General não entrega peça à toa
	local seed = 1
	local function rng(n: number): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return (seed % n) + 1
	end
	local legal = true
	for lvl = 1, 3 do
		local bb = DM.start()
		local fm = DM.foeMove(bb, lvl, rng)
		local found = false
		for _, mv in DM.moves(bb, -1) do
			if fm and mv.from == fm.from and mv.to == fm.to then
				found = true
			end
		end
		legal = legal and found
	end
	ok(legal, "rival joga lances válidos nos 3 níveis")
	local e5 = table.create(64, 0)
	e5[DM.idx(2, 3)] = -1
	e5[DM.idx(0, 7)] = -1
	e5[DM.idx(5, 2)] = 1
	e5[DM.idx(5, 6)] = 1
	e5[DM.idx(6, 1)] = 1
	local fm3 = DM.foeMove(e5, 3, rng)
	ok(fm3 ~= nil, "General acha jogada")
	-- partidas completas contra os 3 oficiais (você joga ao acaso)
	local d = G.damasState(sd)
	ok(G.act(sd, "damasPlay", { from = 1, to = 2 }) ~= nil, "sem partida não joga")
	ok(G.act(sd, "damasStart") == nil and d.game and d.game.rival == 1 and G.damasFree(sd) == DM.FREE_DAY - 1 and G.act(sd, "damasStart") ~= nil, "começa partida (uma por vez)")
	ok(G.act(sd, "damasPlay", { from = DM.idx(5, 0), to = DM.idx(3, 2) }) ~= nil and G.act(sd, "damasPlay", { from = "x" }) ~= nil, "jogada inválida recusada")
	local first = DM.moves(d.game.board, 1)[1]
	local e1, r1 = G.act(sd, "damasPlay", { from = first.from, to = first.to })
	ok(e1 == nil and r1.you and r1.foe and d.game.last and d.game.plies == 2, "você joga e o rival responde")
	local ended, results = 0, {}
	for _ = 1, 3 do
		if not d.game then
			d.used = 0
			G.act(sd, "damasStart")
		end
		local guard = 0
		while d.game and guard < 400 do
			guard += 1
			local mvs = DM.moves(d.game.board, 1)
			local mv = mvs[rng(#mvs)]
			local err, res = G.act(sd, "damasPlay", { from = mv.from, to = mv.to })
			if err then
				break
			end
			if res.done then
				ended += 1
				table.insert(results, res.result)
			end
		end
	end
	ok(ended == 3 and d.game == nil and d.games == 3, "partidas terminam (vitória, empate ou derrota)")
	-- vitória: rival sem jogada
	d.used = 0
	d.step = 3
	G.act(sd, "damasStart")
	local w = table.create(64, 0)
	w[DM.idx(5, 2)] = 1
	w[DM.idx(6, 1)] = 1
	w[DM.idx(7, 0)] = 1
	w[DM.idx(7, 2)] = 1
	w[DM.idx(6, 3)] = 1
	w[DM.idx(7, 4)] = 1
	w[DM.idx(6, 5)] = 1
	w[DM.idx(7, 6)] = 1
	w[DM.idx(4, 3)] = -1
	d.game.board = w
	local gems0, wins0, champs0 = sd.gems, d.wins, d.champs
	local ew, rw = G.act(sd, "damasPlay", { from = DM.idx(5, 2), to = DM.idx(3, 4) })
	ok(ew == nil and rw.done and rw.result == "win" and rw.champ and rw.big and d.wins == wins0 + 1 and d.champs == champs0 + 1 and d.step == 1 and sd.gems >= gems0 + DM.CHAMP.gems + DM.BIG_GEMS and sd.stats.damasWins == d.wins, "vitória sobre o Marechal: campeão, bônus e escada volta ao 1")
	-- derrota: você sem jogada depois do rival
	d.used = 0
	G.act(sd, "damasStart")
	local l = table.create(64, 0)
	l[DM.idx(1, 0)] = 1
	l[DM.idx(0, 1)] = -1
	l[DM.idx(3, 0)] = -1
	l[DM.idx(7, 6)] = -1
	d.game.board = l
	local losses = d.games
	local el, rl = G.act(sd, "damasPlay", { from = DM.idx(1, 0), to = DM.idx(0, 1) })
	ok(el ~= nil, "não anda em casa ocupada")
	l[DM.idx(0, 1)] = 0
	l[DM.idx(1, 2)] = -1
	l[DM.idx(0, 3)] = -1
	el, rl = G.act(sd, "damasPlay", { from = DM.idx(1, 0), to = DM.idx(0, 1) })
	ok(el == nil and (rl.done == nil or rl.result ~= "win"), "jogada vira General")
	ok(G.act(sd, "damasQuit") == nil or d.game == nil, "desistir")
	ok(d.game == nil and d.games >= losses + 1 and G.act(sd, "damasQuit") ~= nil, "partida encerrada")
	-- sem grátis, pago
	d.used = DM.FREE_DAY
	ok(G.act(sd, "damasStart") ~= nil, "sem partida grátis")
	sd.gems = 100
	ok(G.act(sd, "damasStart", { paid = true }) == nil and sd.gems == 100 - DM.EXTRA_GEMS and d.paid == 1, "partida extra com diamantes")
	G.act(sd, "damasQuit")
	d.wins = 15
	ok(G.damasTrophies(sd) == 2 and G.act(sd, "damasTrophy", { i = 2 }) == nil and G.act(sd, "damasTrophy", { i = 2 }) ~= nil and G.act(sd, "damasTrophy", { i = 3 }) ~= nil and G.act(sd, "damasTrophy", { i = 9 }) ~= nil, "troféus")
	T += 86400
	ok(G.damasFree(sd) == DM.FREE_DAY and G.damasState(sd).paid == 0, "dia novo")
	local found, unl = false, 0
	for _, a in G.activities(sd) do
		if a.id == "damas" then
			found = true
		end
	end
	for _, u in G.Data.UNLOCKS do
		if u.go == "damas" then
			unl += 1
		end
	end
	ok(found and unl == unlWant("damas") and G.Data.ACH_BY_ID.damas ~= nil, "Damas na Central, no aviso de novos recursos e conquista")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local en, es = require("../src/client/Locale/EN42"), require("../src/client/Locale/ES42")
	local badT = 0
	for pt, tr in en do
		local _, x1 = string.gsub(pt, "{}", "")
		local _, x2 = string.gsub(tr, "{}", "")
		local _, x3 = string.gsub(es[pt] or "", "{}", "")
		if x1 ~= x2 or x1 ~= x3 or es[pt] == nil then
			badT += 1
			print("tradução das damas com problema: " .. pt)
		end
	end
	local need = { "Damas do Quartel" }
	for _, x in DM.RIVALS do
		table.insert(need, x.name)
		table.insert(need, x.text)
	end
	for _, x in DM.TROPHIES do
		table.insert(need, x.name)
	end
	for _, x in DM.TIPS do
		table.insert(need, x)
	end
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("damas sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Damas do Quartel traduzido em inglês e espanhol")
	T = keepT
end

-- Trenó de Natal
do
	local SL = G.Sleigh
	local keepT = T
	local sl = G.newState("Renas")
	T = 1797768000 + 86400 * 200 -- julho: sem Natal
	ok(not G.xmasOn() and G.act(sl, "sleighCatch") ~= nil and G.sleighReady(sl) == 0, "fora do Natal o trenó não voa")
	T = 1797768000 -- 20/12
	T = math.floor(T / SL.PERIOD) * SL.PERIOD + SL.DUR + 5
	local k0, left0 = SL.window(T)
	ok(G.xmasOn() and k0 == nil and left0 == SL.PERIOD - SL.DUR - 5 and G.act(sl, "sleighCatch") ~= nil and G.sleighReady(sl) == 0, "fora da janela: o trenó já foi")
	T = math.floor(T / SL.PERIOD) * SL.PERIOD + SL.PERIOD + 10
	local k1, left1 = SL.window(T)
	ok(k1 ~= nil and left1 == SL.DUR - 10 and math.abs((SL.progress(T) :: number) - 10 / SL.DUR) < 1e-9 and G.sleighReady(sl) == 1, "na janela: dá para pegar")
	local ch, sum = SL.chances(), 0
	for _, x in ch do
		sum += x
	end
	ok(math.abs(sum - 1) < 1e-9 and #ch == #SL.GIFTS, "chances somam 100%")
	local e1, r1 = G.act(sl, "sleighCatch")
	ok(e1 == nil and r1 and SL.GIFTS[r1.i] ~= nil and G.sleighState(sl).n == 1 and G.sleighReady(sl) == 0, "pega o presente")
	ok(G.act(sl, "sleighCatch") ~= nil, "uma vez por passagem")
	T += SL.PERIOD
	ok(G.act(sl, "sleighCatch") == nil, "próxima passagem")
	T += SL.PERIOD
	ok(G.act(sl, "sleighCatch") == nil and G.sleighState(sl).n == SL.MAX_DAY, "terceiro presente")
	T += SL.PERIOD
	ok(G.act(sl, "sleighCatch") ~= nil and G.sleighReady(sl) == 0, "no máximo 3 por dia")
	T += 86400
	ok(G.sleighReady(sl) == 1 and G.act(sl, "sleighCatch") == nil and G.sleighState(sl).total == 4, "dia novo")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local need = { "🎁 Toque no trenó!", "O trenó só voa no Natal", "O trenó já foi embora" }
	for _, g in SL.GIFTS do
		table.insert(need, g.label)
	end
	local badT = 0
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("trenó sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Trenó de Natal traduzido")
	T = keepT
end

-- Circuito do Dia
do
	local CI = G.Circuit
	local keepT = T
	T = 1797768000
	local sc = G.newState("Circuito")
	sc.b.hq.lvl = 1
	ok(G.act(sc, "circuitClaim") ~= nil and G.circuitReady(sc) == 0, "QG 1: circuito fechado")
	sc.b.hq.lvl = CI.HQ
	T += 86400 -- dia novo: sorteia com o QG atual
	local d = G.circuitState(sc)
	ok(#d.picks == CI.PICKS, "3 minijogos sorteados")
	local seen, okHQ = {}, true
	for _, id in d.picks do
		local g = CI.game(id)
		if not g or seen[id] or (G[g.mod].HQ or 99) > CI.HQ or type(G[id .. "State"]) ~= "function" then
			okHQ = false
		end
		seen[id] = true
	end
	ok(okHQ, "sorteados sem repetir, liberados no QG e com contador do dia")
	local _, n0 = G.circuitDone(sc)
	ok(n0 == 0 and G.circuitReady(sc) == 0 and G.act(sc, "circuitClaim") ~= nil, "sem jogar: baú fechado")
	G[d.picks[1] .. "State"](sc).used = 1
	G[d.picks[2] .. "State"](sc).paid = 1
	local _, n2 = G.circuitDone(sc)
	ok(n2 == 2 and G.circuitReady(sc) == 0, "2 de 3 jogados (grátis ou extra)")
	G[d.picks[3] .. "State"](sc).used = 2
	ok(G.circuitReady(sc) == 1, "3 de 3: baú pronto")
	local hasAct = false
	for _, a in G.activities(sc) do
		if a.id == "circuit" and a.ready then
			hasAct = true
		end
	end
	ok(hasAct, "aparece pronto na Central de Atividades")
	local g0 = sc.gems
	local e1, r1 = G.act(sc, "circuitClaim")
	ok(e1 == nil and r1 and CI.BONUS[r1.bonus] ~= nil and r1.streak == 1 and sc.gems >= g0 + CI.BASE.gems and r1.rew.gold == CI.GOLD * CI.HQ, "abre o baú: prêmio fixo e bônus")
	ok(G.act(sc, "circuitClaim") ~= nil and G.circuitReady(sc) == 0, "uma vez por dia")
	local ch, sum = CI.chances(), 0
	for _, x in ch do
		sum += x
	end
	ok(math.abs(sum - 1) < 1e-9 and #ch == #CI.BONUS, "chances do bônus somam 100%")
	-- sequência: 6 dias seguidos a mais dão o bônus do 7º
	local function playAll()
		for _, id in G.circuitState(sc).picks do
			G[id .. "State"](sc).used = 1
		end
	end
	local last
	for _ = 2, CI.STREAK_EVERY do
		T += 86400
		local dd = G.circuitState(sc)
		ok(not dd.claimed, "dia novo zera o baú")
		playAll()
		local _, r = G.act(sc, "circuitClaim")
		last = r
	end
	ok(last and last.streak == CI.STREAK_EVERY and last.streakBonus == true, "7 dias seguidos: bônus de Diamantes")
	T += 86400 * 2
	playAll()
	local _, rr = G.act(sc, "circuitClaim")
	ok(rr and rr.streak == 1 and G.circuitState(sc).total == CI.STREAK_EVERY + 1, "pulou um dia: sequência recomeça")
	local unl = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "circuit" then
			unl = true
		end
	end
	ok(unl == (unlWant("circuit") == 1), "aparece nas liberações do QG")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local need = { "Circuito do Dia", "Você já abriu o baú de hoje", "🎁 Baú do Circuito pronto!", "✔ Baú aberto hoje · volte amanhã" }
	for _, b in CI.BONUS do
		table.insert(need, b.label)
	end
	for _, g in CI.GAMES do
		table.insert(need, g.name)
	end
	local badT = 0
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("circuito sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Circuito do Dia traduzido")
	T = keepT
end

-- Boneco de Neve Gigante
do
	local SN = G.Snowman
	local CI = G.Circuit
	local keepT = T
	local sn = G.newState("Neve")
	sn.b.hq.lvl = 12
	T = 1797768000 + 86400 * 200 -- julho
	ok(not G.xmasOn() and G.act(sn, "snowAdd") ~= nil and G.snowReady(sn) == 0, "fora do Natal: sem boneco")
	local inList = false
	for _, a in G.activities(sn) do
		if a.id == "snow" then
			inList = true
		end
	end
	ok(not inList, "fora do Natal não aparece na Central")
	T = 1797768000 -- 20/12
	ok(SN.season(T) == SN.season(T + 86400 * 20) and SN.totalCost() == 35, "temporada atravessa o Ano Novo e custa 35 bolas")
	ok(G.snowLeft(sn) == SN.FREE and G.snowReady(sn) == 1, "1 bola grátis por dia")
	local e1, r1 = G.act(sn, "snowAdd")
	ok(e1 == nil and r1.done and r1.stage == 1 and sn.res.food ~= nil, "etapa 1 pronta com 1 bola")
	ok(G.act(sn, "snowAdd") ~= nil and G.snowReady(sn) == 0, "acabaram as bolas do dia")
	-- jogar minijogos dá mais bolas (até 5)
	local played = 0
	for _, g in CI.GAMES do
		if played < 7 and (G[g.mod].HQ or 99) <= 12 then
			G[g.id .. "State"](sn).used = 1
			played += 1
		end
	end
	ok(G.snowGames(sn) == 7 and G.snowEarned(sn) == SN.FREE + SN.MAX_GAMES and G.snowLeft(sn) == SN.MAX_GAMES, "1 bola por minijogo, até 5")
	local g0 = sn.gems
	local _, r2 = G.act(sn, "snowAdd")
	ok(r2 and not r2.done and r2.prog == 1, "barriga: 1/2")
	local _, r3 = G.act(sn, "snowAdd")
	ok(r3 and r3.done and r3.stage == 2 and sn.gems == g0 + 15, "barriga pronta: +15 💎")
	-- completa tudo em vários dias
	local days = 0
	while G.snowState(sn).stage < #SN.STAGES and days < 30 do
		T += 86400
		days += 1
		for _, g in CI.GAMES do
			if (G[g.mod].HQ or 99) <= 12 then
				G[g.id .. "State"](sn).used = 1
			end
		end
		while G.snowLeft(sn) > 0 and G.snowState(sn).stage < #SN.STAGES do
			G.act(sn, "snowAdd")
		end
	end
	ok(G.snowState(sn).stage == #SN.STAGES and days <= 6 and G.snowState(sn).total == SN.totalCost(), "boneco pronto em poucos dias jogando tudo")
	ok(G.act(sn, "snowAdd") ~= nil and G.snowReady(sn) == 0, "pronto: não aceita mais bolas")
	T = 1797768000 + 86400 * 365
	ok(G.xmasOn() and G.snowState(sn).stage == 0 and G.snowState(sn).prog == 0, "Natal seguinte: boneco recomeça")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local need = { "Boneco de Neve Gigante", "O boneco de neve já está pronto!", "Sem bolas de neve agora: jogue minijogos para ganhar mais", "✔ Boneco de neve pronto!" }
	for _, s in SN.STAGES do
		table.insert(need, s.name)
	end
	local badT = 0
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("boneco sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Boneco de Neve traduzido")
	T = keepT
end

-- Calendário do Advento
do
	local AD = G.Advent
	local keepT = T
	local ad = G.newState("Advento")
	T = 1797768000 + 86400 * 200 -- julho
	ok(not G.adventOn() and G.act(ad, "adventOpen", { n = 1 }) ~= nil and G.adventReady(ad) == 0, "fora de dezembro: sem calendário")
	local inList = false
	for _, a in G.activities(ad) do
		if a.id == "advent" then
			inList = true
		end
	end
	ok(not inList, "fora de dezembro não aparece na Central")
	ok(#AD.DOORS == AD.LAST, "24 janelas")
	T = 1797768000 -- 20/12
	ok(G.adventOn() and G.adventReady(ad) == 1 and G.adventDoor(ad, 20) == "today", "dia 20: janela 20 grátis")
	ok(G.adventDoor(ad, 21) == "locked" and G.act(ad, "adventOpen", { n = 21 }) ~= nil, "janela do futuro fechada")
	ok(G.act(ad, "adventOpen", { n = 0 }) ~= nil and G.act(ad, "adventOpen", { n = 25 }) ~= nil and G.act(ad, "adventOpen", { n = 2.5 }) ~= nil and G.act(ad, "adventOpen", { n = "x" }) ~= nil, "janela inválida recusada")
	local g0 = ad.gems
	local e1, r1 = G.act(ad, "adventOpen", { n = 20 })
	ok(e1 == nil and r1.n == 20 and r1.paid == 0 and ad.items.sp60 ~= nil, "janela 20 aberta de graça")
	ok(G.act(ad, "adventOpen", { n = 20 }) ~= nil and G.adventReady(ad) == 0, "não abre duas vezes")
	ok(G.adventDoor(ad, 5) == "late", "dia que passou: atrasada")
	ad.gems = 5
	ok(G.act(ad, "adventOpen", { n = 5 }) ~= nil and ad.gems == 5, "atrasada sem diamantes: recusa")
	ad.gems = 1000
	local _, r5 = G.act(ad, "adventOpen", { n = 5 })
	ok(r5 and r5.paid == AD.LATE and ad.gems == 1000 - AD.LATE + 10, "atrasada custa " .. AD.LATE .. " e dá o prêmio")
	-- abre as demais até a véspera e ganha a estrela
	for n = 1, 19 do
		if G.adventDoor(ad, n) == "late" then
			G.act(ad, "adventOpen", { n = n })
		end
	end
	ok(G.adventCount(ad) == 20, "20 janelas abertas")
	local star = false
	for day = 21, 24 do
		T = 1797768000 + 86400 * (day - 20)
		ok(G.adventReady(ad) == 1, "dia " .. day .. ": janela pronta")
		local _, rr = G.act(ad, "adventOpen", { n = day })
		star = star or (rr and rr.star)
	end
	ok(star and G.adventCount(ad) == 24 and G.adventState(ad).star, "24 janelas: Estrela do Advento")
	T = 1797768000 + 86400 * 8 -- 28/12
	ok(G.adventOn() and G.adventReady(ad) == 0, "depois do Natal: nada novo de graça")
	T = 1797768000 + 86400 * 365
	ok(G.adventCount(ad) == 0 and not G.adventState(ad).star, "dezembro seguinte: calendário recomeça")
	ad.gems = g0
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local need = { "Calendário do Advento", "O Calendário do Advento só aparece em dezembro", "Essa janela já foi aberta", "Janela inválida", "Em dezembro, abra uma janelinha por dia até a véspera de Natal e ganhe prêmios!" }
	for _, d in AD.DOORS do
		table.insert(need, d.name)
	end
	local badT = 0
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("advento sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Calendário do Advento traduzido")
	T = keepT
end

-- ======================================================================
-- todos os produtos válidos
for _, p in P.list do
	ok(p.robux > 0 and p.name ~= nil, "produto " .. p.key)
end

-- textos da interface premium (EN16/ES16): mesmas chaves nos dois idiomas e nenhuma repetida de outro dicionário
do
	local en, es = require("../src/client/Locale/EN16"), require("../src/client/Locale/ES16")
	local bad = 0
	for pt, tr in en do
		local _, a = string.gsub(pt, "{}", "")
		local _, b = string.gsub(tr, "{}", "")
		local _, c = string.gsub(es[pt] or "", "{}", "")
		if a ~= b or a ~= c or es[pt] == nil then
			bad += 1
		end
		for n = 1, 15 do
			local okReq, d2 = pcall(require, "../src/client/Locale/EN" .. n)
			if okReq and type(d2) == "table" and d2[pt] ~= nil then
				bad += 1
				print("chave repetida em EN" .. n .. ": " .. pt)
			end
		end
	end
	for pt in es do
		if en[pt] == nil then
			bad += 1
		end
	end
	ok(bad == 0, "traduções da interface premium completas e sem repetição")
end

-- textos da tela do comandante (EN20/ES20): mesmas chaves, mesmos {} e nenhuma repetida de outro dicionário
do
	local en, es = require("../src/client/Locale/EN20"), require("../src/client/Locale/ES20")
	local bad = 0
	for pt, tr in en do
		local _, a = string.gsub(pt, "{}", "")
		local _, b = string.gsub(tr, "{}", "")
		local _, c = string.gsub(es[pt] or "", "{}", "")
		if a ~= b or a ~= c or es[pt] == nil then
			bad += 1
			print("tradução do comandante com problema: " .. pt)
		end
		for n = 1, 30 do
			if n ~= 20 then
				for _, pre in { "EN", "ES" } do
					local okReq, d2 = pcall(require, "../src/client/Locale/" .. pre .. n)
					if okReq and type(d2) == "table" and d2[pt] ~= nil then
						bad += 1
						print("chave repetida em " .. pre .. n .. ": " .. pt)
					end
				end
			end
		end
	end
	for pt in es do
		if en[pt] == nil then
			bad += 1
		end
	end
	ok(bad == 0, "traduções da tela do comandante completas e sem repetição")
end

-- textos das telas dos prédios (EN23/ES23): mesmas chaves, mesmos {} e nenhuma repetida de outro dicionário
do
	local en, es = require("../src/client/Locale/EN23"), require("../src/client/Locale/ES23")
	local bad = 0
	for pt, tr in en do
		local _, a = string.gsub(pt, "{}", "")
		local _, b = string.gsub(tr, "{}", "")
		local _, c = string.gsub(es[pt] or "", "{}", "")
		if a ~= b or a ~= c or es[pt] == nil then
			bad += 1
			print("tradução dos prédios com problema: " .. pt)
		end
		for n = 1, 30 do
			if n ~= 23 then
				for _, pre in { "EN", "ES" } do
					local okReq, d2 = pcall(require, "../src/client/Locale/" .. pre .. n)
					if okReq and type(d2) == "table" and d2[pt] ~= nil then
						bad += 1
						print("chave repetida em " .. pre .. n .. ": " .. pt)
					end
				end
			end
		end
	end
	for pt in es do
		if en[pt] == nil then
			bad += 1
		end
	end
	-- os nomes dos selos e das linhas "agora → próximo" usados na tela estão traduzidos
	local all = {}
	for n = 1, 30 do
		local okReq, d2 = pcall(require, "../src/client/Locale/EN" .. n)
		if okReq and type(d2) == "table" then
			for k in d2 do
				all[k] = true
			end
		end
	end
	for _, k in { "Centro de comando", "Defesa da base", "Produz recursos", "Treino de tropas", "Cura tropas", "Pesquisa", "Comandantes", "Protege recursos", "Aliança" } do
		if not all[k] then
			bad += 1
			print("selo de prédio sem tradução: " .. k)
		end
	end
	ok(bad == 0, "traduções das telas dos prédios completas e sem repetição")
end
-- Guerra de Bolas de Neve
do
	local SB = G.Snowball
	local keepT = T
	local sb = G.newState("Neve")
	sb.b.hq.lvl = 5
	T = 1797768000 + 86400 * 200 -- julho
	ok(not G.snowballOn() and G.act(sb, "snowballStart", {}) ~= nil and G.snowballReady(sb) == 0, "fora do Natal: sem guerra de neve")
	T = 1797768000 -- 20/12
	ok(G.snowballOn() and G.snowballFree(sb) == SB.FREE and G.snowballReady(sb) == SB.FREE, "Natal: 3 guerras grátis")
	for _, r in SB.RIVALS do
		local sum = 0
		for _, p in r.hide do
			sum += p
		end
		ok(sum == 100 and #r.hide == #SB.FORTS, r.name .. ": chances somam 100%")
	end
	ok(SB.pick({ 50, 30, 20 }, 0) == 1 and SB.pick({ 50, 30, 20 }, 0.55) == 2 and SB.pick({ 50, 30, 20 }, 0.999) == 3, "sorteio do esconderijo por peso")
	local o1, w1 = SB.over(3, 1, 4)
	local o2 = SB.over(3, 3, 6)
	local o3, w3 = SB.over(4, 3, 7)
	local o4, w4 = SB.over(2, 2, SB.MAX_ROUNDS)
	ok(o1 and w1 and not o2 and o3 and w3 and o4 and not w4, "fim da guerra: 3 acertos, empate segue, limite de rodadas")
	ok(G.act(sb, "snowballThrow", { aim = 1, hide = 1 }) ~= nil, "sem guerra: não lança")
	local e0, r0 = G.act(sb, "snowballStart", {})
	ok(e0 == nil and r0.rival == 1 and G.snowballFree(sb) == SB.FREE - 1, "guerra começa contra o 1º pelotão")
	ok(G.act(sb, "snowballStart", {}) ~= nil, "não começa duas guerras")
	ok(G.act(sb, "snowballThrow", { aim = 0, hide = 1 }) ~= nil and G.act(sb, "snowballThrow", { aim = 1, hide = 4 }) ~= nil and G.act(sb, "snowballThrow", { aim = 1.5, hide = 1 }) ~= nil and G.act(sb, "snowballThrow", { aim = "x", hide = 1 }) ~= nil, "mira/esconderijo inválidos recusados")
	-- servidor sorteia: força uma vitória com math.random controlado
	local keepR = SB.rnd
	local seq = {}
	SB.rnd = function(a, b)
		local v = table.remove(seq, 1)
		if a then
			return v or a
		end
		return v or 0
	end
	local gold0, gems0 = sb.res.gold, sb.gems
	local last
	for _ = 1, 3 do
		seq = { 0.1, 2 } -- rival se esconde no 1 (50%) e mira no 2
		local _, rr = G.act(sb, "snowballThrow", { aim = 1, hide = 3 })
		last = rr
		ok(rr and rr.hit and not rr.hurt and rr.foeHide == 1 and rr.foeAim == 2, "acertou e escapou")
	end
	ok(last.done and last.win and sb.gems == gems0 + SB.WIN.gems and sb.res.gold == gold0 + SB.WIN_GOLD * 5, "vitória: prêmio fixo")
	local d = G.snowballState(sb)
	ok(d.wins == 1 and d.games == 1 and d.match == nil and G.snowballMedals(sb) == 1 and last.medal == 1, "1 vitória libera a 1ª medalha")
	ok(G.act(sb, "snowballMedal", { i = 2 }) ~= nil, "medalha sem vitórias suficientes: recusa")
	local gm = sb.gems
	ok(G.act(sb, "snowballMedal", { i = 1 }) == nil and sb.gems == gm + 20 and G.act(sb, "snowballMedal", { i = 1 }) ~= nil, "medalha pega uma vez")
	-- derrota: rival acerta 3, você erra 3
	G.act(sb, "snowballStart", {})
	ok(G.snowballState(sb).match.rival == 2, "próxima guerra: 2º pelotão")
	local food0 = sb.res.food
	for _ = 1, 3 do
		seq = { 0.1, 3 }
		last = select(2, G.act(sb, "snowballThrow", { aim = 2, hide = 3 }))
	end
	ok(last.done and not last.win and sb.res.food == food0 + SB.LOSE.food * 5 and G.snowballState(sb).wins == 1, "derrota: prêmio de consolação")
	-- empate em 3 segue até alguém passar
	G.act(sb, "snowballStart", {})
	for _ = 1, 3 do
		seq = { 0.1, 1 }
		last = select(2, G.act(sb, "snowballThrow", { aim = 1, hide = 1 }))
	end
	ok(not last.done and last.score[1] == 3 and last.score[2] == 3, "3 × 3 continua")
	seq = { 0.1, 2 }
	last = select(2, G.act(sb, "snowballThrow", { aim = 1, hide = 1 }))
	ok(last.done and last.win and last.score[1] == 4, "4 × 3: vitória")
	SB.rnd = keepR
	ok(G.snowballFree(sb) == 0 and G.act(sb, "snowballStart", {}) ~= nil, "sem grátis: pede diamantes")
	sb.gems = 5
	ok(G.act(sb, "snowballStart", { paid = true }) ~= nil, "extra sem diamantes: recusa")
	sb.gems = 100
	ok(G.act(sb, "snowballStart", { paid = true }) == nil and sb.gems == 100 - SB.EXTRA, "guerra extra por " .. SB.EXTRA .. " diamantes")
	G.snowballState(sb).match = nil
	T = 1797768000 + 86400
	ok(G.snowballFree(sb) == SB.FREE and G.snowballState(sb).wins == 2, "dia seguinte: guerras grátis de novo, vitórias ficam")
	T = 1797768000 + 86400 * 365
	ok(G.snowballState(sb).wins == 0, "Natal seguinte: temporada recomeça")
	local inList = false
	for _, a in G.activities(sb) do
		if a.id == "snowball" then
			inList = true
		end
	end
	ok(inList, "aparece na Central no Natal")
	local all2 = {}
	for kk = 1, 60 do
		local okReq, dd = pcall(require, "../src/client/Locale/EN" .. kk)
		if okReq and type(dd) == "table" then
			for key in dd do
				all2[key] = true
			end
		end
	end
	local need = { "Guerra de Bolas de Neve", "Termine a guerra em andamento", "Escolha onde mirar", "Escolha onde se esconder", "Comece uma guerra", "Sem guerras grátis hoje", "Medalha inválida", "Você já pegou esta medalha",
		"No Natal, mire, esconda-se e vença os pelotões rivais numa guerra de bolas de neve!", "A Guerra de Bolas de Neve só acontece no Natal (15/12 a 6/1)", "❄️ Lançar!", "🏅 Medalhas da temporada", "🏅 Medalha pronta para pegar!" }
	for _, f in SB.FORTS do
		table.insert(need, f.name)
	end
	for _, r in SB.RIVALS do
		table.insert(need, r.name)
	end
	for _, m in SB.MEDALS do
		table.insert(need, m.name)
	end
	for _, x in SB.TIPS do
		table.insert(need, x)
	end
	local badT = 0
	for _, x in need do
		if not all2[x] then
			badT += 1
			print("guerra de neve sem tradução: " .. x)
		end
	end
	ok(badT == 0, "Guerra de Bolas de Neve traduzida")
	T = keepT
end
-- HUD e loja no visual novo: textos novos com tradução em inglês e espanhol
do
	local en, es = require("../src/client/Locale/EN25"), require("../src/client/Locale/ES25")
	local bad = 0
	for pt, tr in en do
		local _, n1 = string.gsub(pt, "{}", "")
		local _, n2 = string.gsub(tr, "{}", "")
		local _, n3 = string.gsub(es[pt] or "", "{}", "")
		if es[pt] == nil or n1 ~= n2 or n1 ~= n3 then
			bad += 1
			print("tradução do HUD/loja com problema: " .. pt)
		end
	end
	for pt in es do
		if en[pt] == nil then
			bad += 1
		end
	end
	for _, k in { "🎁 Ofertas do QG", "🌱 INICIANTE", "1ª COMPRA EM DOBRO", "LENDÁRIO" } do
		if not en[k] then
			bad += 1
			print("texto novo da loja sem tradução: " .. k)
		end
	end
	ok(bad == 0, "traduções do HUD e da loja novos completas")
end
-- Entrar junto com um amigo: castelo ao lado do dele e convite da aliança
do
	local host = G.newState("Amigo", 5151)
	local hc = G.card(host)
	local me = G.newState("Novato", 6262)
	local moved = G.joinFriend(me, { uid = 5151, name = "Amigo", x = hc.x, y = hc.y, tag = "abc" })
	local h = me.world.home
	local cheb = math.max(math.abs(h.x - hc.x), math.abs(h.y - hc.y))
	ok(moved and cheb >= 5 and cheb <= 24, "castelo nasce perto do amigo sem encostar")
	ok(G.relocateCheck(me, h.x, h.y) == "Sua base já está aqui", "lugar escolhido é terreno bom")
	local good = true
	for dx = -2, 2 do
		for dy = -2, 2 do
			good = good and G.walkable(me.world.seed, h.x + dx, h.y + dy)
		end
	end
	ok(good, "base 5x5 inteira em terra firme")
	ok(me.friend and me.friend.tag == "ABC" and G.friendInvite(me, "ABC") and not G.friendInvite(me, "XYZ"), "convite vale só para a aliança do amigo")
	ok(not G.joinFriend(me, { uid = 5151, name = "Amigo", x = 20, y = 20 }), "só vale uma vez")
	ok(not G.joinFriend(G.newState("Eu", 77), { uid = 77, name = "Eu", x = hc.x, y = hc.y }), "não dá para convidar a si mesmo")
	local npc = G.newState("Novato2", 6363)
	G.joinFriend(npc, { uid = 5151, name = "Amigo", x = hc.x, y = hc.y, tag = Data.ALLIANCES[1].tag })
	ok(not G.friendInvite(npc), "aliança de oficiais não vira convite")
	local realNow = G.now
	G.now = function()
		return realNow() + 8 * 86400
	end
	ok(not G.friendInvite(me, "ABC"), "convite vence em 7 dias")
	G.now = realNow
	ok(G.spotNear(me, "x", 3) == nil, "posição inválida é recusada")
	ok(jsonSafe(me.friend, "friend"), "convite salvável")
	G.applyInbox(host, { kind = "friendJoined", from = 6262, fromName = "Novato" })
	ok(host.stats.friends == 1 and host._ev and string.find(host._ev[#host._ev].msg, "Novato", 1, true) ~= nil, "quem convidou recebe o aviso")
end
-- Transferência de Base (escolhida) e Transferência Aleatória
do
	local st = G.newState("Viajante", 8181)
	local h = st.world.home
	-- outra base logo ao lado: a 5 × 5 não pode encostar
	local viz = { id = 99001, k = "pl", uid = 4, name = "Vizinho", lvl = 5, power = 1, tag = "", x = h.x + 12, y = h.y }
	table.insert(st.world.objs, viz)
	local e1 = G.relocateCheck(st, viz.x + 3, viz.y)
	ok(e1 ~= nil and string.find(e1, "base", 1, true) ~= nil, "não pousa encostado em outra base")
	-- água: acha um quadrado que não é terra firme e confere a recusa
	local agua
	for y = 10, Data.MAP - 10, 3 do
		for x = 10, Data.MAP - 10, 3 do
			if not agua and not G.walkable(st.world.seed, x, y) then
				agua = { x = x, y = y }
			end
		end
	end
	ok(agua ~= nil and G.relocateCheck(st, agua.x, agua.y) ~= nil, "não pousa na água nem na montanha")
	-- recurso ou inimigo dentro do quadrado da base
	local o = { id = 99002, k = "node", res = "food", lvl = 1, x = h.x + 30, y = h.y + 1, amt = 100, busy = 0 }
	table.insert(st.world.objs, o)
	local e2 = G.relocateCheck(st, o.x + 2, o.y)
	ok(e2 ~= nil, "não pousa em cima de recurso")
	-- aleatória
	st.gems = 100
	ok(G.act(st, "relocateRandom", {}) ~= nil, "aleatória sem item e sem diamantes é recusada")
	st.gems = 1000
	local g0 = st.gems
	ok(G.act(st, "relocateRandom", {}) == nil and st.gems == g0 - 250, "aleatória sem item custa 250 diamantes")
	h = st.world.home
	st.items.tpr = 2
	local before = { x = h.x, y = h.y }
	local err, res = G.act(st, "relocateRandom", {})
	local nh = st.world.home
	ok(err == nil and res and nh.x == res.x and st.items.tpr == 1, "aleatória gasta 1 item e muda a base")
	ok(math.max(math.abs(nh.x - before.x), math.abs(nh.y - before.y)) >= 25, "aleatória vai para longe da base")
	local good = true
	for dx = -2, 2 do
		for dy = -2, 2 do
			good = good and G.walkable(st.world.seed, nh.x + dx, nh.y + dy)
		end
	end
	ok(good, "aleatória cai em terra firme (5 × 5)")
	local spread = {}
	for i = 1, 6 do
		local p = G.randomSpot(st)
		if p then
			spread[p.x .. ":" .. p.y] = true
		end
	end
	local n = 0
	for _ in spread do
		n += 1
	end
	ok(n >= 4, "sorteios caem em lugares diferentes")
	ok(G.act(st, "useItem", { item = "tpr", n = 1 }) == nil and st.items.tpr == 0, "usar no inventário também transfere")
	st.marches = { {} }
	st.items.tpr = 1
	ok(G.act(st, "relocateRandom", {}) ~= nil and st.items.tpr == 1, "não transfere com marcha fora")
	st.marches = {}
	ok(Data.ITEMS.tpr.price == 250 and Data.ITEMS.tp.price == 500 and Data.TP_GEMS == 500, "preços: aleatória 250, escolhida 500")
end
-- pontos de recurso: Nv 5 perto da Capital, Nv 1 na borda, em 5 anéis
do
	local K = Data.MAP_K
	ok(G.nodeLevelAt(5 * K) == 5 and G.nodeLevelAt(10 * K) == 5, "anel de dentro: Nv 5")
	ok(G.nodeLevelAt(34 * K - 0.1) == 1 and G.nodeLevelAt(60 * K) == 1, "borda: Nv 1")
	local last, all = 6, true
	for d = 5 * K, 34 * K, 1 do
		local l = G.nodeLevelAt(d)
		all = all and l <= last and l >= 1 and l <= 5
		last = l
	end
	ok(all, "o nível só cai com a distância")
	local seen = {}
	for d = 5 * K, 34 * K, 1 do
		seen[G.nodeLevelAt(d)] = true
	end
	ok(seen[1] and seen[2] and seen[3] and seen[4] and seen[5], "os 5 níveis existem no mapa")
	local sw = G.newState("Coletor", 8383)
	local c = Data.MAP / 2
	local good = true
	for _, o in sw.world.objs do
		if o.k == "node" and o.res ~= "gems" then
			good = good and o.lvl == G.nodeLevelAt(math.sqrt((o.x - c) ^ 2 + (o.y - c) ^ 2))
		end
	end
	ok(good, "cada ponto do mapa tem o nível do seu anel")
	local old = G.newState("Antigo", 8384)
	table.insert(old.world.objs, { id = 99990, k = "node", res = "food", lvl = 6, x = 5, y = 5, amt = 100, busy = 0 })
	local mig = G.migrate(old)
	local n6
	for _, o in (mig or old).world.objs do
		if o.id == 99990 then
			n6 = o
		end
	end
	ok(n6 and n6.lvl == 5, "save antigo: ponto Nv 6 vira Nv 5")
end
-- movimento livre: segurar no mapa manda o exército, que acampa, muda de destino e volta de onde estiver
do
	local st = G.newState("Marechal", 8282)
	st.troops.inf1 = 2000
	local h = st.world.home
	local hero = st.heroes[1].id
	local function land(dx0: number, dy0: number)
		for r = 0, 20 do
			for dy = -r, r do
				for dx = -r, r do
					local x, y = h.x + dx0 + dx, h.y + dy0 + dy
					if G.walkable(st.world.seed, x, y) and (x ~= h.x or y ~= h.y) then
						return x, y
					end
				end
			end
		end
		return nil, nil
	end
	local x1, y1 = land(8, 0)
	local x2, y2 = land(0, 9)
	ok(x1 ~= nil and x2 ~= nil, "acha terra firme perto da base")
	ok(act(st, "move", { x = -1, y = 5, hero = hero, troops = { inf1 = 100 } }) ~= nil, "fora do mapa: recusado")
	ok(act(st, "move", { x = 1.5, y = 5, hero = hero, troops = { inf1 = 100 } }) ~= nil, "coordenada quebrada: recusada")
	ok(act(st, "move", { x = h.x, y = h.y, hero = hero, troops = { inf1 = 100 } }) ~= nil, "não marcha para a própria base")
	local agua
	for y = 10, Data.MAP - 10, 2 do
		for x = 10, Data.MAP - 10, 2 do
			if not agua and not G.walkable(st.world.seed, x, y) then
				agua = { x = x, y = y }
			end
		end
	end
	ok(agua ~= nil and act(st, "move", { x = agua.x, y = agua.y, hero = hero, troops = { inf1 = 100 } }) ~= nil, "não marcha para água nem montanha")
	ok(act(st, "move", { x = x1, y = y1, hero = hero, troops = { inf1 = 999999 } }) ~= nil, "tropas que não tem: recusado")
	ok(act(st, "move", { x = x1, y = y1, hero = "ninguem", troops = { inf1 = 100 } }) ~= nil, "comandante que não tem: recusado")
	local inf0 = st.troops.inf1
	ok(act(st, "move", { x = x1, y = y1, hero = hero, troops = { inf1 = 200 } }) == nil, "exército enviado para um quadrado livre")
	local m = st.marches[#st.marches]
	ok(m.type == "move" and m.phase == "out" and st.troops.inf1 == inf0 - 200 and G.heroBusy(st, hero), "tropas saem da base e o comandante fica ocupado")
	ok(act(st, "move", { x = x2, y = y2, hero = hero, troops = { inf1 = 10 } }) ~= nil, "o mesmo comandante não sai duas vezes")
	local mx, my = G.marchPos(st, m, G.now() + (m.arrive - m.start) / 2)
	ok(math.abs(mx - (h.x + x1) / 2) < 0.01 and math.abs(my - (h.y + y1) / 2) < 0.01, "no meio do caminho fica no meio da linha")
	adv(m.arrive - G.now() + 1)
	G.tick(st)
	ok(m.phase == "camp" and #st.marches == 1, "chegou: acampa no campo (sem procurar alvo)")
	local cx, cy = G.marchPos(st, m, G.now())
	ok(cx == x1 and cy == y1, "acampado fica parado no quadrado")
	adv(3600)
	G.tick(st)
	ok(m.phase == "camp", "continua acampado até receber ordem")
	-- muda de destino a partir do acampamento
	ok(act(st, "redirect", { id = m.id, x = x1, y = y1 }) ~= nil, "mesmo lugar: recusado")
	ok(act(st, "redirect", { id = m.id, x = agua.x, y = agua.y }) ~= nil, "novo destino na água: recusado")
	ok(act(st, "redirect", { id = m.id, x = x2, y = y2 }) == nil, "muda de destino a partir do acampamento")
	ok(m.phase == "out" and m.ox == x1 and m.oy == y1 and m.tx == x2 and m.ty == y2, "sai de onde estava")
	local leg = m.arrive - m.start
	local d12 = math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2)
	ok(math.abs(leg - G.travelTime(st, d12, m.troops, G.heroData(st, hero))) < 0.01, "tempo do trecho calculado do ponto atual")
	-- desvia no meio do caminho
	adv(leg / 2)
	local px, py = G.marchPos(st, m, G.now())
	ok(act(st, "redirect", { id = m.id, x = x1, y = y1 }) == nil, "desvia no meio do caminho")
	ok(math.abs(m.ox - px) < 0.01 and math.abs(m.oy - py) < 0.01, "o desvio parte da posição atual")
	-- chama de volta do meio do caminho: volta em linha reta de onde está
	adv((m.arrive - m.start) / 2)
	local qx, qy = G.marchPos(st, m, G.now())
	ok(act(st, "recall", { id = m.id }) == nil and m.phase == "back", "chamado de volta no meio do desvio")
	local rx, ry = G.marchPos(st, m, G.now())
	ok(math.abs(rx - qx) < 0.01 and math.abs(ry - qy) < 0.01, "a volta começa onde o exército estava")
	adv(m.backEnd - G.now() + 1)
	G.tick(st)
	ok(#st.marches == 0 and st.troops.inf1 == inf0, "exército voltou inteiro para a base")
	-- do campo para um ataque
	local mon
	for _, o in st.world.objs do
		if o.k == "mon" and not mon then
			mon = o
		end
	end
	local node
	for _, o in st.world.objs do
		if o.k == "node" and not node then
			node = o
		end
	end
	ok(act(st, "move", { x = x1, y = y1, hero = hero, troops = { inf1 = 300 } }) == nil, "novo exército no campo")
	m = st.marches[#st.marches]
	adv(m.arrive - G.now() + 1)
	G.tick(st)
	ok(m.phase == "camp", "acampou de novo")
	ok(act(st, "redirect", { id = m.id, target = node.id, type = "attack" }) ~= nil, "não ataca recurso")
	ok(act(st, "redirect", { id = m.id, target = mon.id, type = "gather" }) ~= nil, "não coleta em inimigo")
	ok(act(st, "redirect", { id = m.id, target = 987654321, type = "attack" }) ~= nil, "alvo que não existe: recusado")
	ok(act(st, "redirect", { id = 424242, x = x2, y = y2 }) ~= nil, "marcha que não existe: recusada")
	ok(act(st, "redirect", { id = m.id, target = mon.id, type = "attack" }) == nil, "do acampamento parte para o ataque")
	ok(m.type == "attack" and m.target == mon.id and m.ox == x1, "ataque sai do acampamento")
	local dh = math.sqrt((mon.x - h.x) ^ 2 + (mon.y - h.y) ^ 2)
	ok(math.abs(m.travel - G.travelTime(st, dh, m.troops, G.heroData(st, hero))) < 0.01, "a volta depois do ataque sai do alvo")
	local nrep = #st.reports
	adv(m.arrive - G.now() + 1)
	G.tick(st)
	ok(#st.reports > nrep and (m.phase == "back" or #st.marches == 0), "chegou no alvo: batalha calculada no servidor e volta")
	ok(act(st, "redirect", { id = m.id, x = x2, y = y2 }) ~= nil or #st.marches == 0, "voltando não muda de destino")
	adv(120)
	G.tick(st)
	ok(#st.marches == 0, "voltou para casa depois do ataque")
	-- do campo para a coleta
	ok(act(st, "move", { x = x1, y = y1, hero = hero, troops = { inf1 = 100 } }) == nil, "mais um exército no campo")
	m = st.marches[#st.marches]
	adv(m.arrive - G.now() + 1)
	G.tick(st)
	ok(act(st, "redirect", { id = m.id, target = node.id, type = "gather" }) == nil, "do acampamento vai coletar")
	adv(m.arrive - G.now() + 1)
	G.tick(st)
	ok(m.phase == "gather", "coletando no recurso")
	ok(act(st, "redirect", { id = m.id, x = x2, y = y2 }) ~= nil, "coletando: chame de volta antes de mudar")
	ok(act(st, "recall", { id = m.id }) == nil and m.phase == "back", "coleta chamada de volta")
	adv(120)
	G.tick(st)
	ok(#st.marches == 0, "coleta voltou")
	-- acampado chamado de volta
	ok(act(st, "move", { x = x2, y = y2, hero = hero, troops = { inf1 = 50 } }) == nil, "exército para acampar")
	m = st.marches[#st.marches]
	adv(m.arrive - G.now() + 1)
	G.tick(st)
	local hd = G.heroData(st, hero)
	local back = G.travelTime(st, math.sqrt((x2 - h.x) ^ 2 + (y2 - h.y) ^ 2), m.troops, hd)
	ok(act(st, "recall", { id = m.id }) == nil and math.abs((m.backEnd - m.backStart) - back) < 0.01, "acampado volta com o tempo da distância")
	ok(act(st, "redirect", { id = m.id }) ~= nil and act(st, "redirect", { id = m.id, x = "a", y = 2 }) ~= nil, "pedido sem destino: recusado")
	local okSave = jsonSafe(st, "st")
	ok(okSave, "estado com exército no campo pode ser salvo")
	adv(120)
	G.tick(st)
	ok(#st.marches == 0, "voltou")
	-- radar: ataque desviado para outro jogador avisa o novo alvo e cancela o antigo
	st.troops.inf1 = 2000
	local ca = { id = 99101, k = "pl", uid = 7001, name = "A", lvl = 5, power = 1, tag = "", x = x1, y = y1 + 1, shield = 0 }
	local cb = { id = 99102, k = "pl", uid = 7002, name = "B", lvl = 5, power = 1, tag = "", x = x2, y = y2 + 1, shield = 0 }
	table.insert(st.world.objs, ca)
	table.insert(st.world.objs, cb)
	st.buildings = st.buildings or {}
	local oldCastle = G.castle
	G.castle = function()
		return 30
	end
	st._out = nil
	ok(act(st, "march", { target = ca.id, hero = hero, troops = { inf1 = 100 }, type = "attack" }) == nil, "ataque a jogador")
	m = st.marches[#st.marches]
	st._out = nil
	adv(1)
	ok(act(st, "redirect", { id = m.id, target = cb.id, type = "attack" }) == nil, "ataque desviado para outro jogador")
	local kinds = {}
	for _, e in st._out or {} do
		kinds[e.kind .. ":" .. tostring(e.to)] = true
	end
	ok(kinds["plCancel:7001"] and kinds["plIncoming:7002"] and m.radar == 7002, "radar: antigo cancelado, novo avisado")
	st._out = nil
	ok(act(st, "redirect", { id = m.id, x = x1, y = y1 }) == nil and m.type == "move" and m.radar == nil, "desvio para o campo tira o alerta")
	ok(st._out and st._out[1] and st._out[1].kind == "plCancel" and st._out[1].to == 7002, "cancelamento enviado")
	G.castle = oldCastle
end
-- ======================================================================
-- Portões por QG (Gates.luau): regras do jogo publicado (sem o atalho dos testes antigos)
-- ======================================================================
do
	G.allFeatures = false
	local function has(err, txt)
		return type(err) == "string" and string.find(err, txt, 1, true) ~= nil
	end
	local sg = G.newState("Portões")
	G.tick(sg)
	ok(G.castle(sg) == 1 and G.featureOn(sg, "base") and G.featureOn(sg, "march") and G.featureOn(sg, "shop"), "QG 1: base, marcha e loja ligadas")
	ok(not G.featureOn(sg, "research") and not G.featureOn(sg, "arsenal") and not G.featureOn(sg, "alliance") and not G.featureOn(sg, "militia"), "QG 1: pesquisa, Arsenal, aliança e inimigos fortes trancados")
	ok(not G.featureOn(sg, "forts") and not G.featureOn(sg, "nwar") and not G.featureOn(sg, "pass") and not G.featureOn(sg, "mascots") and not G.featureOn(sg, "xmas") and not G.featureOn(sg, "quiz"), "QG 1: recursos do QG 9 trancados")
	ok(G.featureHq("research") == 5 and G.featureHq("arsenal") == 5 and G.featureHq("forts") == 9 and G.featureHq("inexistente") == 1, "níveis dos portões")
	ok(G.featureOn(sg, "inexistente") == true, "id desconhecido fica ligado")
	local offAll = true
	for _, id in { "fishing", "garden", "damas", "reversi", "sudoku", "navy", "memo", "puzzle", "pipe", "lights", "mosaic", "jam", "crates", "bingo", "safe", "glide", "derby", "hill", "duel", "maze", "snowball", "merge", "inventos", "spy", "lift", "rally", "truce", "circuit", "flak", "sea" } do
		offAll = offAll and G.featureOff(id) and not G.featureOn(sg, id)
	end
	ok(offAll, "minijogos casuais desligados por bandeira")
	-- o servidor recusa as ações dos recursos trancados
	ok(has(act(sg, "memoNew"), "desativado"), "minijogo desligado: ação recusada")
	ok(has(act(sg, "fishCast", { spot = 1 }), "desativado") and has(act(sg, "sudoNew"), "desativado") and has(act(sg, "navyStart"), "desativado"), "pesca, sudoku e batalha naval recusados")
	ok(has(act(sg, "research", { id = "build" }), "libera no QG 5"), "pesquisa recusada no QG 1")
	ok(has(act(sg, "build", { slot = "lab" }), "libera no QG 5"), "Centro de Pesquisa não pode ser construído no QG 1")
	ok(has(act(sg, "joinAlliance", { tag = "7XK" }), "libera no QG 5") and sg.alliance == false, "aliança recusada no QG 1")
	ok(has(act(sg, "quiz", { a = 1 }), "libera no QG 9") and has(act(sg, "mascotAdopt", { id = "stubby" }), "libera no QG 9"), "quiz e mascotes no QG 9")
	ok(has(act(sg, "claimVipChest"), "libera no QG 9") and has(act(sg, "passClaim", { lvl = 1 }), "libera no QG 9") and has(act(sg, "nwClaim"), "libera no QG 9") and has(act(sg, "xmasGift"), "libera no QG 9"), "VIP, Passe, Guerra das Nações e Natal no QG 9")
	ok(act(sg, "collect", { slot = "farm1" }) == nil, "coleta segue livre no QG 1")
	-- bolinhas: nunca em recurso trancado
	ok(G.quizReady(sg) == 0 and G.mascotReady(sg) == 0 and G.passReady(sg) == 0 and G.fishReady(sg) == 0, "avisos zerados nos recursos trancados")
	ok(G.sideDotAllowed(sg, "pass") == false and G.sideDotAllowed(sg, "xmas") == false and G.sideDotAllowed(sg, "missions") == true and G.sideDotAllowed(sg, "hub") == true, "bolinha só em atalho liberado")
	-- Central de Atividades e avisos de desbloqueio
	local ids = {}
	for _, a in G.activities(sg) do
		ids[a.id] = a
	end
	ok(ids.fishing == nil and ids.memo == nil and ids.navy == nil and ids.lab == nil and ids.circuit == nil, "minijogos desligados somem da Central")
	ok(ids.nwar and ids.nwar.hq == 9 and ids.nwar.open == false and ids.nwar.ready == false, "Guerra das Nações aparece no QG 9")
	ok(ids.arsenal and ids.arsenal.hq == 5 and ids.arsenal.open == false and ids.mascots.hq == 9, "Arsenal no QG 5 e mascotes no QG 9 na Central")
	local unl = {}
	for _, u in Data.UNLOCKS do
		unl[u.go] = u
	end
	ok(unl.fishing == nil and unl.memo == nil and unl.navy == nil and unl.nwar.hq == 9 and unl.mascots.hq == 9 and unl.research.hq == 5, "avisos de desbloqueio seguem os portões")
	-- marchas: Fortes no QG 9 e inimigos Nv 4+ no QG 5 (coleta e milícia Nv 1–3 livres)
	local h = sg.world.home
	local fortO = { id = 99301, k = "fort", fid = "fortN", lvl = 3, x = h.x + 9, y = h.y, troops = {} }
	local monO = { id = 99302, k = "mon", lvl = 5, x = h.x + 7, y = h.y }
	local milO = { id = 99303, k = "mon", lvl = 2, x = h.x + 6, y = h.y }
	table.insert(sg.world.objs, fortO)
	table.insert(sg.world.objs, monO)
	table.insert(sg.world.objs, milO)
	ok(has(act(sg, "march", { target = fortO.id, hero = "mascarenhas", troops = { inf1 = 10 }, type = "attack" }), "libera no QG 9"), "ataque a Forte recusado antes do QG 9")
	ok(has(act(sg, "march", { target = monO.id, hero = "mascarenhas", troops = { inf1 = 10 }, type = "attack" }), "libera no QG 5"), "inimigo Nv 5 recusado antes do QG 5")
	ok(G.gateTarget(sg, milO, "attack") == nil and G.gateTarget(sg, monO, "gather") == nil, "milícia Nv 2 e coleta liberadas")
	ok(act(sg, "march", { target = milO.id, hero = "mascarenhas", troops = { inf1 = 10 }, type = "attack" }) == nil, "milícia Nv 2 aceita o ataque no QG 1")
	ok(G.allyOpGate(sg, "create") ~= nil and G.allyOpGate(sg, "join") ~= nil and G.allyOpGate(sg, "chat") == nil, "aliança de jogadores: criar/entrar só no QG 5")
	-- compras com Robux de recurso trancado: não abre a janela; recibo que chega vira Diamantes
	ok(has(G.canBuy(sg, "pass_war"), "libera no QG 9"), "Passe não abre a compra antes do QG 9")
	local gem0 = sg.gems
	G.grantProduct(sg, "pass_war", "rcpt-gate-1")
	ok(sg.pass.prem ~= true and sg.gems > gem0, "recibo do Passe trancado vira Diamantes (nunca perde a compra)")
	ok(G.grantProduct(sg, "pass_war", "rcpt-gate-1") == true and sg.gems > gem0, "mesmo recibo não entrega duas vezes")
	-- QG 5 e QG 9 abrem os grupos
	sg.b.hq.lvl = 5
	ok(G.featureOn(sg, "research") and G.featureOn(sg, "arsenal") and G.featureOn(sg, "alliance") and G.featureOn(sg, "militia") and not G.featureOn(sg, "forts"), "QG 5 abre pesquisa, Arsenal, aliança e inimigos fortes")
	ok(act(sg, "joinAlliance", { tag = "7XK" }) == nil and sg.alliance == "7XK", "entra na aliança no QG 5")
	ok(not has(act(sg, "build", { slot = "lab" }), "libera no QG"), "Centro de Pesquisa liberado no QG 5")
	ok(G.gateTarget(sg, monO, "attack") == nil and G.gateTarget(sg, fortO, "attack") ~= nil and G.allyOpGate(sg, "rallyStart") ~= nil, "QG 5: inimigos fortes sim, Fortes não")
	sg.b.hq.lvl = 9
	ok(G.featureOn(sg, "forts") and G.featureOn(sg, "pass") and G.featureOn(sg, "quiz") and G.gateTarget(sg, fortO, "attack") == nil and G.allyOpGate(sg, "rallyStart") == nil, "QG 9 abre Fortes, Passe e quiz")
	ok(G.quizReady(sg) == 1 and G.sideDotAllowed(sg, "pass") == true and G.canBuy(sg, "pass_war") == nil, "QG 9: aviso do quiz e compra do Passe")
	ok(not G.featureOn(sg, "fishing") and has(act(sg, "fishCast", { spot = 1 }), "desativado"), "minijogo desligado continua desligado no QG 9")
	for _, a in G.activities(sg) do
		ids[a.id] = a
	end
	ok(ids.nwar.open == true, "Guerra das Nações aberta na Central no QG 9")
	-- save antigo abaixo do nível: quem já usava continua usando (nada é apagado)
	local so = G.newState("Antigo")
	so.b.hq.lvl = 3
	so.b.lab = { lvl = 2, acc = 0 }
	so.alliance = "FRN"
	so.masc.active = "stubby"
	ok(G.featureOn(so, "research") and G.featureOn(so, "alliance") and G.featureOn(so, "mascots") and not G.featureOn(so, "quiz"), "save antigo mantém pesquisa, aliança e mascote")
	-- Painel do Dono libera tudo para testar
	ok(G.devApply(so, "features") == nil and so.devAll == true and G.featureOn(so, "fishing") and G.featureOn(so, "forts"), "Painel do Dono: libera tudo")
	ok(G.devApply(so, "features") == nil and so.devAll == nil and not G.featureOn(so, "fishing"), "Painel do Dono: tranca de novo")
	-- missões: nova ordem (pesquisa e aliança depois do QG 5) e saves no meio da sequência
	ok(string.find(Data.QUESTS[14].text, "nível 5", 1, true) ~= nil and string.find(Data.QUESTS[15].text, "Centro de Pesquisa", 1, true) ~= nil and string.find(Data.QUESTS[17].text, "aliança", 1, true) ~= nil, "missões 14–17: QG 5, Centro de Pesquisa, pesquisa e aliança")
	local qn = 0
	for _, q in Data.QUESTS do
		if string.find(q.text, "Forte", 1, true) then
			qn += 1
		end
	end
	ok(qn == 1 and string.find(Data.QUESTS[#Data.QUESTS].text, "Forte", 1, true) ~= nil, "capturar Forte é a última missão")
	local sq = G.newState("Missões")
	ok(sq.qv == 2 and sq.quest == 1 and sq.qskip == nil, "save novo já na ordem nova")
	sq.qv, sq.quest = nil, 13 -- ordem antiga: lab feito, faltava a pesquisa
	G.migrate(sq)
	ok(sq.quest == 12 and sq.qskip and #sq.qskip == 1 and sq.qskip[1] == 15, "save antigo na missão 13: volta à 12 e pula o lab já resgatado")
	sq.qv, sq.quest, sq.qskip = nil, 17, nil -- faltava só o QG 5
	G.migrate(sq)
	ok(sq.quest == 14 and sq.qskip and #sq.qskip == 3, "save antigo na missão 17: vai para a do QG 5")
	sq.b.hq.lvl = 5
	ok(act(sq, "claimQuest") == nil and sq.quest == 18 and sq.qskip == nil, "resgatar a do QG 5 pula as já feitas")
	sq.qv, sq.quest = nil, 20
	G.migrate(sq)
	ok(sq.quest == 20, "saves fora do trecho mudado ficam iguais")
	ok(jsonSafe(sg, "sg") and jsonSafe(sq, "sq"), "estado com portões pode ser salvo")
	G.allFeatures = true
end

-- ======================================================================
-- Arsenal (Equipment.luau): forja, fusão, desmontagem, refino, insígnias, conjuntos e bônus
-- ======================================================================
do
	G.allFeatures = false
	local E = G.EquipData
	local function near(a, b)
		return math.abs(a - b) < 1e-9
	end
	local function has(err, txt)
		return type(err) == "string" and string.find(err, txt, 1, true) ~= nil
	end
	local se = G.newState("Arsenal")
	G.tick(se)
	ok(has(act(se, "eqForge", { id = "w1" }), "libera no QG 5") and se.eq.kit ~= true, "Arsenal trancado antes do QG 5 (sem presente)")
	ok(has(act(se, "eqClear"), "libera no QG 5") and has(act(se, "eqFuse", { mat = "aco", g = 1 }), "libera no QG 5"), "todas as ações do Arsenal esperam o QG 5")
	se.b.hq.lvl = 5
	G.tick(se)
	ok(se.eq.kit == true and G.equipMat(se, "aco", 1) == 8 and G.equipMat(se, "polvora", 1) == 4 and G.equipJewel(se, "atk", 1) == 1, "presente de abertura do Arsenal")
	G.tick(se)
	ok(G.equipMat(se, "aco", 1) == 8, "presente chega uma vez só")
	ok(#E.SLOTS == 8 and #E.RARITY == 5 and E.RARITY[5].color == "#f5b700" and E.SOCKETS == 3, "8 espaços, 5 raridades com cor, 3 insígnias")
	for _, it in E.ITEMS do
		local sl = false
		for _, x in E.SLOTS do
			sl = sl or x.kind == it.kind
		end
		ok(sl and E.RARITY[it.rar] and #it.mats == 2 and E.MAT_BY_ID[it.mats[1]] and E.MAT_BY_ID[it.mats[2]], "peça " .. it.id .. " bem definida")
	end
	-- forja com fila
	se.res.gold = 1000000
	local gold0 = se.res.gold
	ok(act(se, "eqForge", { id = "zzz" }) == "Inválido" and act(se, "eqForge", { id = 5 }) == "Inválido" and act(se, "eqForge") == "Inválido", "forja: peça inválida recusada")
	ok(has(act(se, "eqForge", { id = "w1" }), "Construa o prédio do Arsenal"), "forja pede o prédio do Arsenal")
	ok(Data.BUILDINGS.arsenal and Data.SLOT_BY_ID.arsenal and Data.SLOT_BY_ID.arsenal.unlock == G.featureHq("arsenal") and Data.SLOT_BY_ID.arsenal.type == "arsenal", "prédio do Arsenal na base (QG 5)")
	se.b.arsenal = { lvl = 11, acc = 0 }
	ok(G.equipForgeSec(se, "w1") < E.RECIPE_SEC[1] and G.equipForgeSec(se, "w1") == math.floor(E.RECIPE_SEC[1] / (1 + E.LEVEL_SPEED * 10) + 0.5), "nível do prédio acelera a forja")
	se.b.arsenal.lvl = 1
	ok(G.equipForgeSec(se, "w1") == E.RECIPE_SEC[1], "Arsenal Nv 1: tempo da receita")
	ok(has(act(se, "eqForge", { id = "w3" }), "QG 8"), "peça Rara só no QG 8")
	local e1, r1 = act(se, "eqForge", { id = "w1" })
	ok(e1 == nil and r1.sec == G.equipForgeSec(se, "w1") and G.equipMat(se, "aco", 1) == 4 and G.equipMat(se, "polvora", 1) == 0 and se.res.gold == gold0 - E.RECIPE_GOLD[1], "forja paga materiais e Ouro")
	ok(has(act(se, "eqForge", { id = "h1" }), "já está forjando"), "uma peça por vez")
	local inQ = false
	for _, q in G.queues(se) do
		inQ = inQ or (q.kind == "eqforge" and q.q.label == "Forjando Fuzil de Ferrolho")
	end
	ok(inQ and G.getQueue(se, "eqforge", 0) == se.eq.q, "forja aparece nas filas")
	local gemsB = se.gems
	ok(act(se, "speedGems", { kind = "eqforge", i = 0 }) == nil and se.gems < gemsB, "acelerar a forja com Diamantes")
	G.tick(se)
	local w = se.eq.items[1]
	ok(se.eq.q == false and #se.eq.items == 1 and w.t == "w1" and w.lv == 0 and #w.j == 3, "peça pronta no Arsenal")
	-- segunda peça com item de aceleração e ajuda da aliança
	ok(act(se, "eqForge", { id = "f1" }) == nil, "forja as botas")
	se.items.sp60 = 10
	se.eq.q["end"] = G.now() + 100000 -- fila longa para a aceleração não terminar a peça
	local endB = se.eq.q["end"]
	ok(act(se, "speedItem", { kind = "eqforge", i = 0, item = "sp60", n = 1 }) == nil and se.eq.q["end"] < endB, "acelerar a forja com item")
	se.alliance = "7XK"
	ok(act(se, "askHelp", { kind = "eqforge", i = 0 }) == nil and se.eq.q.ask == true, "pedir ajuda na forja")
	se.eq.q["end"] = G.now() + 30
	ok(G.devApply(se, "timers") == nil and se.eq.q["end"] <= G.now(), "Painel do Dono termina a forja")
	G.tick(se)
	local b = se.eq.items[2]
	ok(b and b.t == "f1" and b.u ~= w.u, "botas prontas")
	-- equipar e bônus de verdade
	local atk0, march0 = G.terr(se, "atk"), G.terr(se, "march")
	local sp0 = G.marchSpeed(se, { inf1 = 10 }, nil)
	ok(act(se, "eqEquip", { u = w.u, slot = "head" }) == "Esta peça não serve neste espaço", "peça no espaço errado recusada")
	ok(act(se, "eqEquip", { u = 999 }) == "Peça não encontrada" and act(se, "eqEquip", { u = "x" }) == "Peça não encontrada" and act(se, "eqEquip", { u = w.u, slot = "zz" }) == "Inválido", "equipar: entrada inválida recusada")
	ok(act(se, "eqEquip", { u = w.u }) == nil and se.eq.on.weapon == w.u, "arma equipada")
	ok(act(se, "eqEquip", { u = b.u }) == nil and se.eq.on.feet == b.u, "botas equipadas")
	local bon = G.equipBonus(se)
	ok(near(bon.atk, E.BASE) and near(bon.hunt, E.BASE * 0.5) and near(bon.march, E.BASE) and near(bon.def, E.BASE * 0.3), "soma dos bônus das peças")
	ok(near(G.terr(se, "atk") - atk0, E.BASE) and near(G.terr(se, "march") - march0, E.BASE), "bônus entram na soma geral (batalha e marcha)")
	ok(G.marchSpeed(se, { inf1 = 10 }, nil) > sp0, "botas deixam a marcha mais rápida")
	ok(near(G.battleMods(se).atk - (atk0 + G.rbonus(se, "ballistics")), E.BASE), "ataque da arma entra na batalha")
	local h = se.world.home
	local mon = { id = 99401, k = "mon", lvl = 2, x = h.x + 5, y = h.y }
	local pl = { id = 99402, k = "ai", lvl = 2, grow = 0, x = h.x + 6, y = h.y, troops = {}, stash = { food = 0, steel = 0, oil = 0, gold = 0 } }
	table.insert(se.world.objs, mon)
	table.insert(se.world.objs, pl)
	ok(near(G.marchMods(se, { target = mon.id }).atk - G.battleMods(se).atk, E.BASE * 0.5) and near(G.marchMods(se, { target = pl.id }).atk, G.battleMods(se).atk), "dano de caça só contra inimigos do mapa")
	local res = G.equipResults(se)
	ok(#res == 6 and res[1].id == "atk" and res[1].text == "+0,6%", "resumo dos bônus para o painel")
	-- refino
	se.eq.mat["aco:1"] = 40
	local c1 = G.equipRefineCost(w)
	ok(c1.id == "aco" and c1.g == 1 and c1.n == 1 and c1.gold == 500, "custo do refino +1")
	ok(act(se, "eqRefine", { u = w.u }) == nil and w.lv == 1 and near(G.equipBonus(se).atk, E.BASE * (1 + E.REFINE_PER)), "refino +1 soma 12%")
	for _ = 1, 10 do
		act(se, "eqRefine", { u = w.u })
	end
	ok(w.lv == E.REFINE_MAX and act(se, "eqRefine", { u = w.u }) == "Refino máximo" and G.equipRefineCost(w) == nil, "refino para no máximo")
	ok(act(se, "eqRefine", { u = 12345 }) == "Peça não encontrada", "refino de peça inexistente recusado")
	-- insígnias
	ok(act(se, "eqSocket", { u = w.u, k = 1, j = "atk", lv = 1 }) == nil and w.j[1] == "atk:1" and G.equipJewel(se, "atk", 1) == 0, "insígnia encaixada")
	ok(near(G.equipBonus(se).atk, E.BASE * (1 + E.REFINE_PER * E.REFINE_MAX) + E.JEWELS[1].per[1]), "insígnia soma no bônus")
	ok(has(act(se, "eqSocket", { u = w.u, k = 1, j = "gather", lv = 1 }), "ocupado"), "espaço ocupado recusado")
	ok(act(se, "eqSocket", { u = w.u, k = 2, j = "atk", lv = 1 }) == "Você não tem esta insígnia", "sem a insígnia: recusado")
	ok(act(se, "eqSocket", { u = w.u, k = 4, j = "atk", lv = 1 }) == "Inválido" and act(se, "eqSocket", { u = w.u, k = 2, j = "zz", lv = 1 }) == "Inválido" and act(se, "eqSocket", { u = w.u, k = 2, j = "atk", lv = 9 }) == "Inválido", "insígnia: entrada inválida recusada")
	ok(G.equipUnsocketCost(w, 1) == E.UNSOCKET_GEMS[1] and G.equipUnsocketCost(w, 2) == nil, "custo para tirar insígnia à mostra")
	se.gems = 100
	ok(act(se, "eqUnsocket", { u = w.u, k = 1 }) == nil and se.gems == 100 - E.UNSOCKET_GEMS[1] and w.j[1] == "" and G.equipJewel(se, "atk", 1) == 1, "tirar insígnia custa Diamantes e ela volta")
	ok(act(se, "eqUnsocket", { u = w.u, k = 1 }) == "Espaço vazio", "tirar de espaço vazio recusado")
	se.gems = 0
	act(se, "eqSocket", { u = w.u, k = 3, j = "atk", lv = 1 })
	ok(has(act(se, "eqUnsocket", { u = w.u, k = 3 }), "Diamantes insuficientes") and w.j[3] == "atk:1", "sem Diamantes a insígnia fica")
	se.eq.jw["hunt:1"] = 7
	ok(act(se, "eqJewelFuse", { j = "hunt", lv = 1, n = 2 }) == nil and G.equipJewel(se, "hunt", 1) == 1 and G.equipJewel(se, "hunt", 2) == 2, "fusão de insígnias 3→1")
	ok(has(act(se, "eqJewelFuse", { j = "hunt", lv = 1 }), "Precisa de 3") and act(se, "eqJewelFuse", { j = "hunt", lv = 5 }) == "Inválido", "fusão de insígnias: faltando ou no máximo")
	-- fusão de materiais 4→1
	se.eq.mat["couro:1"] = 9
	local g1 = se.res.gold
	ok(act(se, "eqFuse", { mat = "couro", g = 1, n = 2 }) == nil and G.equipMat(se, "couro", 1) == 1 and G.equipMat(se, "couro", 2) == 2 and se.res.gold == g1 - 2 * E.FUSE_GOLD[1], "fusão de materiais 4→1")
	ok(has(act(se, "eqFuse", { mat = "couro", g = 1 }), "Precisa de 4") and act(se, "eqFuse", { mat = "couro", g = 4 }) == "Inválido" and act(se, "eqFuse", { mat = "ouro", g = 1 }) == "Inválido" and act(se, "eqFuse", { mat = "couro", g = 1, n = 0 }) == "Inválido", "fusão: entrada inválida recusada")
	-- conjuntos rápidos
	ok(se.eq.pre[1].name == "Guerra" and se.eq.pre[4].name == "Construção" and #se.eq.pre == E.PRESETS, "4 conjuntos com nomes padrão")
	ok(act(se, "eqPresetSave", { i = 1 }) == nil and se.eq.pre[1].set.weapon == w.u and se.eq.pre[1].set.feet == b.u, "Salvar Set")
	ok(act(se, "eqClear") == nil and se.eq.on.weapon == 0 and se.eq.on.feet == 0 and G.equipBonus(se).atk == 0, "Limpar Tudo")
	local ep, rp = act(se, "eqPresetEquip", { i = 1 })
	ok(ep == nil and rp.n == 2 and se.eq.on.weapon == w.u and se.eq.on.feet == b.u, "Equipar Set: as peças de uma vez")
	ok(act(se, "eqPresetSave", { i = 5 }) == "Inválido" and act(se, "eqPresetEquip", { i = 0 }) == "Inválido" and act(se, "eqPresetEquip", { i = "1" }) == "Inválido", "conjunto inválido recusado")
	-- acessórios: 3 espaços
	se.eq.mat["latao:1"], se.eq.mat["lona:1"] = 20, 20
	for _ = 1, 4 do
		act(se, "eqForge", { id = "a1" })
		se.eq.q["end"] = G.now()
		G.tick(se)
	end
	local accs = {}
	for _, it in se.eq.items do
		if it.t == "a1" then
			table.insert(accs, it)
		end
	end
	ok(#accs == 4, "4 bússolas forjadas")
	for i = 1, 3 do
		act(se, "eqEquip", { u = accs[i].u })
	end
	ok(se.eq.on.acc1 == accs[1].u and se.eq.on.acc2 == accs[2].u and se.eq.on.acc3 == accs[3].u, "acessórios ocupam os 3 espaços")
	ok(act(se, "eqEquip", { u = accs[1].u, slot = "acc3" }) == nil and se.eq.on.acc3 == accs[1].u and se.eq.on.acc1 == 0, "acessório muda de espaço sem duplicar")
	ok(near(G.equipBonus(se).gather, 2 * 0.6 * E.BASE), "dois acessórios somam coleta")
	-- desmontagem
	ok(has(act(se, "eqDismantle", { u = w.u }), "Tire a peça"), "não desmonta peça equipada")
	ok(act(se, "eqUnequip", { slot = "weapon" }) == nil and se.eq.on.weapon == 0 and act(se, "eqUnequip", { slot = "x" }) == "Inválido", "tirar a arma")
	local gives = G.equipDismantleGives(w)
	local aco0, pol0, jw0 = G.equipMat(se, "aco", 1), G.equipMat(se, "polvora", 1), G.equipJewel(se, "atk", 1)
	local ed = act(se, "eqDismantle", { u = w.u })
	ok(ed == nil and G.equipItem(se, w.u) == nil and se.eq.pre[1].set.weapon == nil, "desmontada some do Arsenal e dos conjuntos")
	ok(G.equipMat(se, "polvora", 1) == pol0 + 2 and G.equipMat(se, "aco", 1) == aco0 + gives.mats["aco:1"] and gives.mats["aco:1"] > 2 and G.equipJewel(se, "atk", 1) == jw0 + 1, "desmontar devolve metade dos materiais, parte do refino e as insígnias")
	ok(act(se, "eqDismantle", { u = w.u }) == "Peça não encontrada", "desmontar duas vezes recusado")
	-- Arsenal cheio
	local keep = se.eq.items
	se.eq.items = table.clone(keep)
	while #se.eq.items < E.BAG_MAX do
		table.insert(se.eq.items, { u = 5000 + #se.eq.items, t = "a1", lv = 0, j = { "", "", "" }, sp = 0 })
	end
	ok(has(act(se, "eqForge", { id = "a1" }), "Arsenal cheio"), "Arsenal cheio recusa forja")
	se.eq.items = keep
	-- quedas: chances à mostra e materiais de inimigos do mapa
	for _, src in { "mon", "boss" } do
		for _, band in E.DROP[src].bands do
			local tot = 0
			for _, x in band.w do
				tot += x
			end
			ok(tot == 100, "chances do grau somam 100% (" .. src .. ")")
		end
	end
	local od = G.equipDropOdds("mon", 2)
	ok(od.chance == E.DROP.mon.chance and od.grades[1] == 85 and G.equipDropOdds("mon", 11).grades[4] == 20 and G.equipDropOdds("nada") == nil, "chances de queda por nível do inimigo")
	math.randomseed(11)
	local gotAny, gotText = false, false
	for _ = 1, 40 do
		local r = G.relicRoll(se, "mon")
		if r and r.eq then
			gotAny = true
			gotText = gotText or string.find(G.relicText(r), "Arsenal:", 1, true) ~= nil
		end
	end
	ok(gotAny and gotText, "inimigos do mapa deixam materiais (texto no relatório)")
	-- batalha de verdade: o relatório mostra os materiais
	local keepChance = E.DROP.mon.chance
	E.DROP.mon.chance = 1
	se.troops.tnk1 = 300
	local foe = { id = 99403, k = "mon", lvl = 1, x = h.x + 4, y = h.y + 1 }
	table.insert(se.world.objs, foe)
	local em = act(se, "march", { target = foe.id, hero = "mascarenhas", troops = { tnk1 = 200 }, type = "attack" })
	adv(40)
	G.tick(se)
	local rep = se.reports[1]
	local line = false
	for _, l in rep and rep.lines or {} do
		line = line or string.find(l, "Arsenal:", 1, true) ~= nil
	end
	ok(em == nil and rep and rep.win and line, "relatório da batalha mostra os materiais do Arsenal")
	E.DROP.mon.chance = keepChance
	adv(60)
	G.tick(se)
	-- saves antigos e estado salvável
	local so = G.newState("Velho")
	so.eq = nil
	so.b.hq.lvl = 6
	local eo = G.equipState(so)
	ok(type(eo.items) == "table" and eo.on.weapon == 0 and #eo.pre == 4 and eo.kit == true, "save antigo sem Arsenal: campos novos com padrão")
	so.eq = "lixo"
	ok(type(G.equipState(so).items) == "table", "Arsenal corrompido é refeito")
	ok(G.equipBonus({ res = {} }).atk == 0, "bônus sem Arsenal é zero")
	local okSave, path = jsonSafe(se, "se")
	ok(okSave, "estado com Arsenal pode ser salvo " .. tostring(path))
	local found = false
	for _, a in G.activities(se) do
		found = found or (a.id == "arsenal" and a.open == true)
	end
	ok(found, "Arsenal na Central de Atividades")
	G.allFeatures = true
end
-- ======================================================================
-- Combate: fúria, habilidade ativa, cerco, feridos primeiro, vantagem de tropa e barras da marcha
-- ======================================================================
do
	local CB = G.Combat
	local function hero(id, lvl, stars, extra)
		local h = { id = id, lvl = lvl or 10, stars = stars or 0, talents = {}, gear = {} }
		for k, v in extra or {} do
			h[k] = v
		end
		return h
	end
	local function lostOf(t)
		local n = 0
		for _, v in t do
			n += v
		end
		return n
	end
	local foe = { inf1 = 600, art1 = 300, tnk1 = 300 }
	local r = G.battle({ troops = { inf1 = 800, art1 = 400 }, hero = hero("pershing", 5), mods = {} }, { troops = foe, hero = hero("haig", 9), mods = {} })
	ok(type(r.ev) == "table" and #r.ev > 0 and #r.ev <= CB.EV_MAX, "batalha com eventos de habilidade")
	local e1 = r.ev[1]
	ok(e1.kind == "skill" and e1.round == 3 and e1.hero == "pershing" and e1.name == "Força Expedicionária" and e1.dmg > 0, "habilidade do principal na rodada 3 com dano extra")
	local five, rageOk = true, true
	for _, x in r.tl do
		five = five and #x == 5
		rageOk = rageOk and x[4] >= 0 and x[4] < CB.RAGE_MAX and x[5] >= 0 and x[5] < CB.RAGE_MAX
	end
	ok(five and rageOk, "linha do tempo com a fúria dos dois lados (0 a 999)")
	ok(r.tl[2][4] >= CB.RAGE_ROUND and r.tl[4][4] < r.tl[3][4], "fúria enche e zera quando a habilidade sai")
	ok(#r.rage == 2 and r.rage[1] >= 0, "fúria final no resultado")
	local nh = G.battle({ troops = { inf1 = 800 }, mods = {} }, { troops = foe, mods = {} })
	ok(#nh.ev == 0 and nh.tl[2][4] == 0, "sem comandante: sem fúria nem habilidade")
	-- força da habilidade: nível 1 = força antiga; níveis e Despertar aumentam
	ok(G.skillMult(hero("pershing")) == Data.heroById("pershing").skill.mult, "nível 1 mantém a habilidade de sempre")
	ok(G.skillMult(hero("pershing", 10, 0, { skLv = 5 })) > G.skillMult(hero("pershing")), "nível 5 mais forte")
	ok(G.skillMult(hero("pershing", 10, 0, { skLv = 5, awake = true })) > G.skillMult(hero("pershing", 10, 0, { skLv = 5 })), "desperto mais forte ainda")
	ok(G.skillLevel({ id = "pershing", skLv = 99 }) == CB.SKILL_MAX and G.skillLevel({ id = "pershing", skLv = "x" }) == 1, "nível da habilidade sempre válido")
	local r5 = G.battle({ troops = { inf1 = 800, art1 = 400 }, hero = hero("pershing", 5, 0, { skLv = 5 }), mods = {} }, { troops = foe, hero = hero("haig", 9), mods = {} })
	ok(lostOf(r5.def.lost) > lostOf(r.def.lost) or (r5.win and lostOf(r5.att.lost) < lostOf(r.att.lost)), "habilidade no nível 5 vence com menos perdas")
	-- vice: barra própria, evento marcado
	local rv = G.battle({ troops = { inf2 = 3000, art2 = 2000 }, hero = hero("zhukov", 20, 2), hero2 = hero("patton"), mods = {} }, { troops = { inf2 = 3000, art2 = 2000, tnk2 = 2000 }, hero = hero("churchill", 20, 2), mods = {} })
	local vice = false
	for _, x in rv.ev do
		vice = vice or (x.vice == true and x.hero == "patton" and x.side == 1)
	end
	ok(vice, "habilidade do vice nos eventos")
	-- fúria inicial (exército que já lutou no campo)
	local rr = G.battle({ troops = { inf1 = 800 }, hero = hero("pershing"), mods = { rage0 = 900 } }, { troops = foe, mods = {} })
	ok(rr.ev[1] and rr.ev[1].round == 1, "fúria guardada solta a habilidade logo na 1ª rodada")
	-- vantagem de tropa
	local st = G.newState("Tático", 4242)
	local mon = { k = "mon", lvl = 1, id = 999001 }
	local ci = G.counterInfo(st, { tnk1 = 100, inf1 = 10 }, mon)
	ok(ci.adv == "good" and ci.text == "Seus Blindados vencem a Infantaria deles (+30%)", "vantagem: " .. tostring(ci.text))
	local cb = G.counterInfo(st, { art1 = 100 }, mon)
	ok(cb.adv == "bad" and cb.text == "A Infantaria deles vence a sua Artilharia (−20%)", "desvantagem: " .. tostring(cb.text))
	ok(G.counterInfo(st, { inf2 = 5 }, mon).adv == "even", "mesmo tipo: sem vantagem")
	local base = { k = "ai", id = 999002, troops = { art1 = 500, inf1 = 10 } }
	ok(G.counterInfo(st, { inf1 = 100 }, base).adv == "unknown", "base sem espionagem: tipo escondido")
	st.intel[tostring(base.id)] = { t = G.now() }
	ok(G.counterInfo(st, { inf1 = 100 }, base).adv == "good", "base espionada: Infantaria vence Artilharia")
	ok(G.mainType({ inf1 = 1, tnk3 = 2, bogus = 50 }) == "tnk" and G.mainType({}) == nil, "tipo principal ignora lixo")
	-- vantagem segue a tabela da batalha
	for a, b in Data.COUNTER do
		ok(G.counterInfo(st, { [a .. "1"] = 10 }, { k = "boss", id = 1 }).adv ~= nil, "contra o trem: " .. a .. ">" .. b)
	end
	-- cerco
	ok(G.siegeHit(st, 77, 1, 1000) == 0, "1ª marcha no alvo: sem cerco")
	ok(G.siegeHit(st, 77, 2, 1030) == 1 and G.siegeHit(st, 77, 3, 1060) == 2, "2ª e 3ª marchas contam")
	ok(G.siegeHit(st, 77, 2, 1030) == 2, "a mesma marcha não conta duas vezes")
	ok(G.siegeHit(st, 77, 9, 1000 + 400) == 0, "fora da janela: sem cerco")
	ok(G.siegeBonus(1) == 0.05 and G.siegeBonus(9) == CB.SIEGE_MAX, "cerco +5% por marcha, até +15%")
	local target = { k = "mon", lvl = 1 }
	local m1 = { id = 501, type = "attack", phase = "out", target = 4321, arrive = G.now() }
	local m2 = { id = 502, type = "attack", phase = "out", target = 4321, arrive = G.now() + 20 }
	local mods1 = G.marchMods(st, m1)
	local mods2 = G.marchMods(st, m2)
	ok(mods1.siege == nil and mods2.siege == 0.05 and math.abs(mods2.atk - mods1.atk - 0.05) < 1e-9, "segunda marcha no mesmo alvo ganha +5% de ataque")
	ok(G.marchMods(st, { target = 4321 }).siege == nil, "prévia da interface não conta como cerco")
	local rs = G.battle({ troops = { inf1 = 500 }, mods = mods2 }, { troops = foe, mods = {} })
	ok(string.find(rs.log[1], "Cerco: +5%", 1, true) ~= nil and rs.ev[1].kind == "siege" and rs.ev[1].pct == 5, "relatório mostra o cerco")
	ok(target.k == "mon", "")
	-- rally: participantes extras contam como cerco
	local parts1 = { { uid = 1, troops = { inf1 = 900 } } }
	local parts3 = { { uid = 1, troops = { inf1 = 300 } }, { uid = 2, troops = { inf1 = 300 } }, { uid = 3, troops = { inf1 = 300 } } }
	local ra = G.rallyResolve(parts1, { inf1 = 700, art1 = 300 }, {}, nil, {})
	local rb = G.rallyResolve(parts3, { inf1 = 700, art1 = 300 }, {}, nil, {})
	ok(lostOf(rb.defLeft) < lostOf(ra.defLeft), "ataque em grupo com 3 participantes bate mais forte")
	-- campo aberto: feridos primeiro
	local cap = G.hospitalCapS(st)
	st.wounded = {}
	local dead, wounded = G.fieldLoss(st, { inf1 = 50, art1 = 20 })
	ok(lostOf(dead) == 0 and lostOf(wounded) == 70, "campo aberto: com vaga no Hospital ninguém morre")
	st.wounded = { inf1 = cap - 30 }
	dead, wounded = G.fieldLoss(st, { inf1 = 50, art1 = 20 })
	ok(lostOf(wounded) == 30 and lostOf(dead) == 40, "Hospital lotado: o que não cabe morre")
	st.wounded = {}
	table.insert(st.marches, { id = 1, troops = {}, wounded = { inf1 = cap } })
	ok(G.hospitalRoom(st) == 0, "feridos voltando nas marchas ocupam vaga")
	st.marches = {}
	-- marcha de verdade contra um inimigo do mapa: barras e fúria guardada
	local sm = G.newState("Barras", 4343)
	sm.troops.inf1 = 3000
	sm.troops.tnk1 = 1000
	local mo
	for _, o in sm.world.objs do
		if o.k == "mon" and (not mo or o.lvl < mo.lvl) then
			mo = o
		end
	end
	local err = act(sm, "march", { target = mo.id, hero = sm.heroes[1].id, troops = { inf1 = 400, tnk1 = 200 }, type = "attack" })
	local mm = sm.marches[1]
	ok(err == nil and mm.n0 == 600, "marcha guarda o total enviado: " .. tostring(err))
	local ms = G.marchStatus(sm, mm)
	ok(ms.state == "Marchando" and ms.key == "out" and ms.hp == 1 and ms.rage == 0, "barras: marchando, vida cheia, sem fúria")
	adv(mm.travel - 1)
	ok(G.marchStatus(sm, mm).state == "Atacando", "chegando ao alvo: atacando")
	adv(1.5)
	G.tick(sm)
	local rep = sm.reports[1]
	ok(rep and type(rep.ev) == "table" and #rep.tl[1] == 5, "relatório guarda eventos e fúria")
	local back = G.marchStatus(sm, mm)
	ok(back.state == "Voltando" and back.hp <= 1 and back.rage > 0, "voltando com a fúria da batalha")
	local w = 0
	for _, v in mm.wounded do
		w += v
	end
	local deadLine = rep.lines[2] or ""
	ok(string.find(deadLine, "Suas perdas: 0 mortos", 1, true) ~= nil or w == 0, "campo aberto: perdas viram feridos (" .. deadLine .. ")")
	ok(G.marchStatus(sm, nil) == nil, "status sem marcha")
	local good, path = jsonSafe(G.saveCopy(sm), "sm")
	ok(good, "estado com fúria e cerco pode ser salvo " .. tostring(path))
end

-- ======================================================================
-- Camada premium: exclusivos, fragmentos, nível da habilidade, Despertar, pacotes e Ordens
-- ======================================================================
do
	local PR = G.Premium
	-- catálogo: exclusivos fora do recrutamento, produtos válidos
	for _, id in PR.EXCL do
		local h = Data.heroById(id)
		ok(h and h.exclusive == true and h.vipOnly == true and Data.HERO_FACTS[id] and #Data.HERO_FACTS[id] == 3, "exclusivo " .. id .. " com fatos e fora do recrutamento")
		ok(P.byKey["ex_" .. id] and P.byKey["exm_" .. id], "pacotes do exclusivo " .. id)
	end
	for _, p in P.list do
		for k in (p.give and p.give.items) or {} do
			ok(Data.ITEMS[k] ~= nil, "item do pacote existe: " .. p.key .. "/" .. k)
		end
		ok(type(p.robux) == "number" and p.robux > 0 and not string.find(p.name, "R%$"), "preço em Robux: " .. p.key)
	end
	local sr = G.newState("Sorte", 5151)
	sr.gems = 1e7
	local gotExcl = false
	for _ = 1, 400 do
		local res = G.recruit(sr, "gems")
		if res and Data.heroById(res.hero).exclusive then
			gotExcl = true
		end
	end
	ok(not gotExcl, "recrutamento nunca dá exclusivo")
	-- compra do exclusivo (idempotente pelo recibo)
	local s = G.newState("Mecenas", 5252)
	ok(G.canBuy(s, "exm_chuikov") ~= nil, "insígnias só depois de liberar")
	local okG = G.grantProduct(s, "ex_chuikov", "rc-1")
	ok(okG and G.heroData(s, "chuikov") ~= nil, "pacote libera Chuikov")
	local n0 = #s.heroes
	G.grantProduct(s, "ex_chuikov", "rc-1")
	ok(#s.heroes == n0, "mesmo recibo não entrega duas vezes")
	ok(G.canBuy(s, "ex_chuikov") == "Já comprado", "pacote do exclusivo é compra única")
	local med0 = G.heroData(s, "chuikov").medals
	G.grantProduct(s, "exm_chuikov", "rc-2")
	ok(G.heroData(s, "chuikov").medals == med0 + 40, "pacote de insígnias do exclusivo")
	s.bought.exm_chuikov = P.EXCL_MEDAL_TOTAL
	ok(G.canBuy(s, "exm_chuikov") ~= nil, "insígnias com limite de compras")
	local gems0 = s.gems
	G.grantProduct(s, "exm_chuikov", "rc-3")
	ok(s.gems > gems0 and G.heroData(s, "chuikov").medals == med0 + 40, "recibo acima do limite vira Diamantes")
	-- fragmentos
	ok(G.addFrag(s, "nimitz", 30) ~= "" and G.exclFrag(s, "nimitz") == 30 and not G.heroData(s, "nimitz"), "fragmentos acumulam")
	G.addFrag(s, "nimitz", 25)
	local nim = G.heroData(s, "nimitz")
	ok(nim and nim.medals == 5 and G.exclFrag(s, "nimitz") == 0, "50 fragmentos liberam; sobra vira insígnia")
	G.addFrag(s, "nimitz", 7)
	ok(nim.medals == 12, "fragmento de quem você já tem vira insígnia")
	ok(G.addFrag(s, "pershing", 10) == "" and G.addFrag(s, "nimitz", -5) == "", "fragmento só de exclusivo e positivo")
	-- pacote de um exclusivo que você já tem: insígnias
	G.grantProduct(s, "ex_nimitz", "rc-4")
	ok(nim.medals == 12 + PR.EXCL_DUP_MEDALS, "pacote repetido vira insígnias")
	-- Passe: trilha premium com fragmentos do exclusivo da temporada
	local tot = 0
	for lv = 1, Data.PASS_LEVELS do
		local rw = Data.passReward(lv, true)
		tot += rw.frag or 0
		ok(Data.passReward(lv, false).frag == nil, "")
	end
	ok(tot == PR.FRAG_NEED, "trilha premium completa libera o exclusivo")
	ok(Data.passReward(30, true).fragHero == G.passHero(), "exclusivo da temporada")
	ok(G.passHero(0) ~= G.passHero(1), "exclusivo gira por temporada")
	local sp = G.newState("Passe", 5353)
	G.passReset(sp)
	sp.pass.prem = true
	sp.pass.xp = Data.PASS_LEVELS * Data.PASS_XP
	local wasAll = G.allFeatures
	G.allFeatures = true
	local errP = act(sp, "passClaim", { all = true })
	ok(errP == nil and G.heroData(sp, G.passHero()) ~= nil, "resgatar o passe premium libera o exclusivo: " .. tostring(errP))
	G.allFeatures = wasAll
	-- marcos VIP
	local sv = G.newState("Vip", 5454)
	sv.vip.pts = Data.VIP_PTS[9]
	G.tick(sv)
	ok(G.heroData(sv, "mannerheim") ~= nil and sv.excl.vip["8"] == true, "VIP 8 libera Mannerheim")
	local m8 = G.heroData(sv, "mannerheim").medals
	G.tick(sv)
	ok(G.heroData(sv, "mannerheim").medals == m8, "marco VIP entregue uma vez só")
	-- Transferência grátis no QG 5
	local st5 = G.newState("Mudança", 5555)
	local tp0 = st5.items.tp or 0
	G.tick(st5)
	ok((st5.items.tp or 0) == tp0, "abaixo do QG 5: sem transferência grátis")
	st5.b.hq.lvl = PR.FREE_TP_HQ
	G.tick(st5)
	G.tick(st5)
	ok(st5.items.tp == tp0 + 1, "QG 5: 1 transferência grátis (uma vez)")
	-- nível da habilidade e Despertar
	local hd = s.heroes[1]
	hd.medals, hd.stars, hd.lvl = 0, 0, 1
	ok(act(s, "skillUp", { hero = hd.id }) == "Precisa de ★1", "nível 2 pede ★1")
	hd.stars = 1
	ok(act(s, "skillUp", { hero = hd.id }) ~= nil, "sem insígnias não sobe")
	hd.medals = 1000
	local mult1 = G.skillMult(hd)
	local errS, resS = act(s, "skillUp", { hero = hd.id })
	ok(errS == nil and hd.skLv == 2 and hd.medals == 1000 - PR.SKILL_COST[2] and resS.mult > mult1, "habilidade sobe para o nível 2")
	ok(act(s, "skillUp", { hero = 5 }) == "Inválido" and act(s, "skillUp", { hero = "zzz" }) ~= nil, "comandante inválido recusado")
	hd.stars = 5
	for _ = 1, 10 do
		act(s, "skillUp", { hero = hd.id })
	end
	ok(hd.skLv == 5 and act(s, "skillUp", { hero = hd.id }) == "Habilidade no nível máximo", "habilidade para no nível 5")
	ok(G.awakenCheck(s, hd) ~= nil, "Despertar pede nível do comandante e medalhas")
	hd.lvl = PR.AWAKE_LVL
	s.items.merit = PR.AWAKE_MERIT
	local hb0 = G.heroBonus(hd, "atk_inf")
	local info = G.skillInfo(s, hd)
	ok(info.lv == 5 and info.awakeErr == nil and info.nextMult == nil, "ficha da habilidade pronta para despertar")
	ok(act(s, "awaken", { hero = hd.id }) == nil and hd.awake == true and (s.items.merit or 0) == 0, "comandante desperto")
	ok(math.abs(G.heroBonus(hd, "atk_inf") - hb0 * (1 + PR.AWAKE_BONUS)) < 1e-9, "desperto: +10% nos bônus")
	ok(act(s, "awaken", { hero = hd.id }) == "Comandante já desperto", "Despertar uma vez só")
	-- Ordens de Ataque/Defesa
	local sb = G.newState("Ordens", 5656)
	local atk0, def0 = G.battleMods(sb).atk, G.battleMods(sb).def
	ok(act(sb, "useItem", { item = "boostA" }) == "Item insuficiente", "sem a ordem não ativa")
	sb.items.boostA, sb.items.merit = 2, 1
	ok(act(sb, "useItem", { item = "merit" }) ~= nil and sb.items.merit == 1, "Medalha de Mérito não se usa no inventário")
	ok(act(sb, "useItem", { item = "boostA", n = 0 }) == "Inválido", "quantidade inválida")
	ok(act(sb, "useItem", { item = "boostA" }) == nil and sb.items.boostA == 1, "Ordem de Ataque ativa")
	ok(math.abs(G.battleMods(sb).atk - atk0 - PR.BOOST_PCT) < 1e-9 and G.battleMods(sb).def == def0, "ordem soma +20% de ataque na batalha")
	ok(G.boostLeft(sb, "atk") == Data.ITEMS.boostA.sec, "tempo da ordem")
	adv(Data.ITEMS.boostA.sec + 1)
	ok(G.battleMods(sb).atk == atk0, "ordem acaba no tempo")
	-- pacotes com limite diário
	local sk = G.newState("Pacotes", 5757)
	for i = 1, 3 do
		ok(G.canBuy(sk, "spd_build") == nil, "pacote de aceleração " .. i .. "/3 hoje")
		G.grantProduct(sk, "spd_build", "pk-" .. i)
	end
	ok(sk.items.sp480 == 3 and G.packLeft(sk, "spd_build") == 0 and G.canBuy(sk, "spd_build") ~= nil, "limite diário do pacote")
	adv(86400)
	ok(G.canBuy(sk, "spd_build") == nil and G.packLeft(sk, "spd_build") == 3, "limite volta no dia seguinte")
	local odds = G.packOdds("mat_big")
	local pct = 0
	for _, gr in odds.grades do
		pct += gr.pct
	end
	ok(odds.n == 40 and math.abs(pct - 100) < 0.01 and odds.jewels == 4, "chances do baú do Arsenal à mostra")
	ok(G.packOdds("spd_build") == nil, "pacote sem sorteio não tem chances")
	G.allFeatures = false
	ok(G.canBuy(sk, "mat_small") ~= nil, "baú do Arsenal pede o Arsenal (QG 5)")
	G.allFeatures = true
	local e = G.equipState(sk)
	local function count(t)
		local n = 0
		for _, v in t do
			n += v
		end
		return n
	end
	local mats0, jw0 = count(e.mat), count(e.jw)
	G.grantProduct(sk, "mat_small", "pk-mat")
	ok(count(e.mat) == mats0 + 10 and count(e.jw) == jw0 + 1, "baú entrega 10 materiais e 1 insígnia")
	local list = G.packList(sk)
	ok(#list == #P.PACKS and list[1].left ~= nil, "vitrine de pacotes")
	local ex = G.exclusives(sk)
	ok(#ex == #PR.EXCL and ex[1].buy == "ex_" .. ex[1].hero and ex[1].need == PR.FRAG_NEED, "vitrine dos exclusivos")
	local passCount = 0
	for _, x in ex do
		passCount += x.pass and 1 or 0
	end
	ok(passCount == 1, "um exclusivo por temporada no Passe")
	local good, path = jsonSafe(G.saveCopy(s), "s")
	ok(good, "estado premium pode ser salvo " .. tostring(path))
	good, path = jsonSafe(G.saveCopy(sk), "sk")
	ok(good, "estado com pacotes pode ser salvo " .. tostring(path))
end

-- ======================================================================
-- Servidor: novas tentativas no DataStore (Retry.luau)
-- ======================================================================
do
	local R = require("../src/server/Retry")
	ok(R.delay(1, 1) == R.BASE and R.delay(2, 1) == R.BASE * 2 and R.delay(20, 1) == R.CAP, "espera dobra até o teto")
	ok(R.delay(1, 0) == R.BASE * (1 - R.JITTER), "sorteio reduz a espera até a metade")
	local waits, calls = {}, 0
	local okR, res = R.call(function()
		calls += 1
		if calls < 3 then
			error("502: servidor ocupado", 0)
		end
		return "salvo"
	end, { wait = function(sec)
		table.insert(waits, sec)
	end })
	ok(okR and res == "salvo" and calls == 3 and #waits == 2 and waits[2] > waits[1] * 0.4, "falha passageira: tenta de novo e salva")
	calls = 0
	okR = R.call(function()
		calls += 1
		error("403: Studio sem acesso à API", 0)
	end, { wait = function() end })
	ok(not okR and calls == 1, "acesso negado: não insiste")
	calls = 0
	okR = R.call(function()
		calls += 1
		error("105: valor grande demais", 0)
	end, { wait = function() end })
	ok(not okR and calls == 1, "dado grande demais: não insiste")
	calls = 0
	okR = R.call(function()
		calls += 1
		error("timeout")
	end, { attempts = 3, wait = function() end })
	ok(not okR and calls == 3, "teto de tentativas")
end
-- ---------- Interceptação: cruzar com uma ofensiva no caminho ----------
do
	local function mk(seed)
		local st = G.newState("Interceptor", seed)
		st.troops.inf1 = 5000
		st.troops.art1 = 2000
		st.shield = 0
		G.tick(st)
		return st
	end
	local function raid(st, n, dx)
		local h = st.world.home
		local inc = { id = st.seq, ai = 1, name = "Milícia Teste", troops = { inf1 = n }, start = G.now(), arrive = G.now() + 30, x = h.x + dx, y = h.y }
		st.seq += 1
		table.insert(st.incoming, inc)
		return inc
	end
	local st = mk(7171)
	local hero = st.heroes[1].id
	local inc = raid(st, 30, 20)
	ok(act(st, "intercept", { inc = inc.id, hero = hero, troops = { inf1 = 999999 } }) ~= nil, "interceptar: tropas que não tem, recusado")
	ok(act(st, "intercept", { inc = 424242, hero = hero, troops = { inf1 = 100 } }) ~= nil, "interceptar: ofensiva que não existe, recusado")
	ok(act(st, "intercept", { inc = "x", hero = hero, troops = { inf1 = 100 } }) == "Inválido", "interceptar: pedido quebrado, recusado")
	local lead = G.leadership(st, G.heroData(st, hero))
	local army = { inf1 = math.floor(lead * 0.7), art1 = math.floor(lead * 0.3) }
	local info = G.interceptInfo(st, inc.id, army, hero)
	ok(info.ok and info.secs > 0 and info.secs < 30, "interceptar: prévia mostra o encontro antes da chegada")
	local err = act(st, "intercept", { inc = inc.id, hero = hero, troops = army })
	ok(err == nil, "interceptar: exército enviado (" .. tostring(err) .. ")")
	local m = st.marches[#st.marches]
	ok(m and m.type == "icpt" and m.arrive < inc.arrive and G.marchStatus(st, m).state == "Interceptando", "interceptar: marcha chega antes da ofensiva")
	local rep0 = #st.reports
	adv(math.ceil(m.arrive - G.now()) + 1)
	G.tick(st)
	local still = false
	for _, x in st.incoming do
		if x == inc then
			still = true
		end
	end
	ok(not still, "interceptar: vitória desfaz a ofensiva")
	ok(m.phase == "back" and #st.reports == rep0 + 1 and st.reports[1].win == true, "interceptar: relatório de vitória e volta para a base")
	ok(m.load and (m.load.food or 0) > 0, "interceptar: prêmio em recursos")
	-- derrota: a ofensiva segue com menos gente
	local st2 = mk(7272)
	local hero2 = st2.heroes[1].id
	local inc2 = raid(st2, 4000, 20)
	ok(act(st2, "intercept", { inc = inc2.id, hero = hero2, troops = { inf1 = 40 } }) == nil, "interceptar: exército pequeno enviado")
	local m2 = st2.marches[#st2.marches]
	adv(math.ceil(m2.arrive - G.now()) + 1)
	G.tick(st2)
	local left = 0
	for _, x in st2.incoming do
		if x == inc2 then
			left = x.troops.inf1 or 0
		end
	end
	ok(left > 0 and left < 4000, "interceptar: derrota deixa a ofensiva mais fraca (" .. left .. ")")
	ok(st2.reports[1].win == false, "interceptar: relatório de derrota")
	-- tarde demais
	local st3 = mk(7373)
	local inc3 = raid(st3, 30, 20)
	adv(29)
	ok(act(st3, "intercept", { inc = inc3.id, hero = st3.heroes[1].id, troops = { inf1 = 100 } }) ~= nil, "interceptar: tarde demais, recusado")
	ok(not G.interceptInfo(st3, inc3.id, { inf1 = 100 }, st3.heroes[1].id).ok, "interceptar: prévia avisa que não dá tempo")
	-- exército já no campo desvia para interceptar
	local st4 = mk(7474)
	local h4 = st4.world.home
	local fx, fy
	for r = 1, 10 do
		for dx = -r, r do
			if not fx and G.walkable(st4.world.seed, h4.x + dx, h4.y + r) then
				fx, fy = h4.x + dx, h4.y + r
			end
		end
	end
	ok(fx ~= nil and act(st4, "move", { x = fx, y = fy, hero = st4.heroes[1].id, troops = { inf1 = math.floor(G.leadership(st4, G.heroData(st4, st4.heroes[1].id)) * 0.9) } }) == nil, "interceptar: exército no campo")
	local m4 = st4.marches[#st4.marches]
	adv(31)
	G.tick(st4)
	ok(m4.phase == "camp", "interceptar: exército acampado")
	local inc4 = raid(st4, 20, 18)
	ok(act(st4, "intercept", { inc = inc4.id, id = m4.id }) == nil and m4.type == "icpt", "interceptar: exército acampado desvia para a ofensiva")
	adv(math.ceil(m4.arrive - G.now()) + 1)
	G.tick(st4)
	ok(m4.phase == "back" and st4.reports[1].win == true, "interceptar: desvio luta e volta")
end
-- ---------- Envio do estado em partes (StateSync) ----------
do
	local SS = require("../src/shared/StateSync")
	local sent = {}
	local base = { a = 1, t = { x = 1, y = { 2, 3 } }, gone = "z" }
	local p1 = SS.pack(base, sent, true)
	ok(p1._d == nil and p1.a == 1 and p1.gone == "z", "StateSync: primeiro envio completo")
	local c1 = SS.merge(nil, p1)
	local nxt = { a = 1, t = { x = 1, y = { 2, 4 } }, novo = true }
	local p2 = SS.pack(nxt, sent, false)
	ok(p2._d == true and p2.a == nil and p2.t ~= nil and p2.novo == true, "StateSync: só as chaves mudadas")
	ok(p2._del ~= nil and p2._del[1] == "gone", "StateSync: chave apagada vai em _del")
	local c2 = SS.merge(c1, p2)
	ok(c2.a == 1 and c2.t.y[2] == 4 and c2.novo == true and c2.gone == nil, "StateSync: junta ao estado anterior")
	ok(c1.gone == "z" and c1.t.y[2] == 3, "StateSync: a cópia anterior não muda")
	local p3 = SS.pack(nxt, sent, false)
	local n = 0
	for _ in p3 do
		n += 1
	end
	ok(n == 1, "StateSync: nada mudou, pacote vazio")
	-- estado real: depois de um passo do jogo, o pacote é bem menor que o estado
	local s = G.newState("Sync", 1)
	G.tick(s)
	local snt = {}
	SS.pack(s, snt, true)
	adv(1)
	G.tick(s)
	local keys, total = 0, 0
	for k in SS.pack(s, snt, false) do
		keys += 1
	end
	for _ in s do
		total += 1
	end
	ok(keys < total / 4, "StateSync: passo do jogo manda poucas chaves (" .. keys .. " de " .. total .. ")")
end
print(string.format("%d ok, %d falhas", passes, fails))
if fails > 0 then
	error("testes falharam")
end
