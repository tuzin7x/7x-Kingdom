-- Teste do servidor (Alliance + Kingdom) num Roblox falso: Chat do Reino, filtro, avisos e presentes
local fails, oks = 0, 0
local function ok(c, msg)
	if c then
		oks += 1
	else
		fails += 1
		print("FALHOU: " .. msg)
	end
end
-- serviços falsos
local TS = game:GetService("TextService")
TS.FilterStringAsync = function(_, text, _uid, _ctx)
	return { GetNonChatStringForBroadcastAsync = function()
		return (string.gsub(text, "palavrao", "########"))
	end }
end
local blocked = { [3] = true }
game:GetService("TextChatService").CanUserChatAsync = function(_, uid)
	return not blocked[uid]
end
local subs, published = {}, {}
local MS = game:GetService("MessagingService")
MS.SubscribeAsync = function(_, topic, fn)
	subs[topic] = subs[topic] or {}
	table.insert(subs[topic], fn)
	return { Disconnect = function() end }
end
MS.PublishAsync = function(_, topic, data)
	table.insert(published, { topic = topic, data = data })
	for _, fn in subs[topic] or {} do
		fn({ Data = data })
	end
end

local G = require(scripts["Shared/Game"])
local Data = require(scripts["Shared/Data"])
local Kingdom = require(scripts["Server/Kingdom"])
local A = require(scripts["Server/Alliance"])

local sessions = {}
local function newSess(uid, name)
	local s = G.newState(name, uid)
	G.tick(s)
	local se = { uid = uid, s = s, ready = true, dirty = false }
	sessions[uid] = se
	return se
end
local a, b, c = newSess(1, "Ana"), newSess(2, "Rui"), newSess(3, "Leo")
local fired = {}
local function firedFor(uid, kind)
	local n = 0
	for _, f in fired do
		if f.uid == uid and f.kind == kind then
			n += 1
		end
	end
	return n
end
A.init({
	Kingdom = Kingdom,
	push = function() end,
	deliverLocal = function(uid, ev)
		local se = sessions[uid]
		if se then
			G.applyInbox(se.s, ev)
			return true
		end
		return false
	end,
	sessionByUid = function(uid)
		return sessions[uid] and {} or nil, sessions[uid]
	end,
	allSessions = function()
		local out = {}
		for _, se in sessions do
			table.insert(out, se)
		end
		return out
	end,
	notifyAll = function(kind, data, filt)
		for _, se in sessions do
			if not filt or filt(se) then
				table.insert(fired, { uid = se.uid, kind = kind, data = data })
			end
		end
	end,
	notifyLocal = function() end,
})
local P = {}
-- roda uma função que espera (task.wait) até o fim
local function run(fn, ...)
	local co = task.spawn(fn, ...)
	for _ = 1, 500 do
		if coroutine.status(co) == "dead" then
			return
		end
		stepSleeping()
	end
	error("função não terminou")
end

-- Chat do Reino
local e0, st0 = A.handle(P, a, "kstate", {})
ok(e0 == nil and type(st0) == "table" and #st0.chat == 0 and st0.chatOk == true, "estado do chat vazio")
ok(A.handle(P, a, "ksay", { text = "oi" }) ~= nil, "escrever precisa de QG 3")
a.s.b.hq.lvl, b.s.b.hq.lvl, c.s.b.hq.lvl = 5, 5, 5
ok(A.handle(P, a, "ksay", { text = "   " }) ~= nil, "mensagem vazia recusada")
ok(A.handle(P, a, "ksay", { text = string.rep("a", 151) }) ~= nil, "mensagem longa recusada")
local e1 = A.handle(P, a, "ksay", { text = "  olá palavrao  " })
ok(e1 == nil, "mensagem enviada (" .. tostring(e1) .. ")")
ok(firedFor(1, "kchat") == 1 and firedFor(2, "kchat") == 1, "entregue uma vez neste servidor (mesmo com o eco do MessagingService)")
ok(firedFor(3, "kchat") == 0, "quem não pode usar o chat não recebe mensagem de jogador")
local last = fired[#fired]
ok(last.data.text == "olá ########" and last.data.name == "Ana" and type(last.data.id) == "string", "texto filtrado e sem espaços nas pontas")
ok(#published >= 1 and published[#published].data.tag == "*", "mandada para os outros servidores")
ok(A.handle(P, a, "ksay", { text = "de novo" }) ~= nil, "intervalo entre mensagens")
ok(A.handle(P, c, "ksay", { text = "oi" }) ~= nil, "chat desligado na conta não escreve")
-- mensagem que veio de outro servidor
local before = #fired
for _, fn in subs["7x_ally"] or {} do
	fn({ Data = { tag = "*", kind = "kchat", msg = { id = "9999999999999_77", uid = 77, name = "Outro", text = "de longe", t = os.time() } } })
end
ok(#fired - before == 2, "mensagem de outro servidor chega a quem pode ler")
for _, fn in subs["7x_ally"] or {} do
	fn({ Data = { tag = "*", kind = "kchat", msg = { id = "9999999999999_77", uid = 77, name = "Outro", text = "de longe", t = os.time() } } })
end
ok(#fired - before == 2, "mesma mensagem não chega duas vezes")
-- aviso do Estado-Maior chega a todos
before = #fired
A.announce("🌟 teste de aviso")
ok(#fired - before == 3, "aviso chega também a quem tem o chat desligado")
local _, stc = A.handle(P, c, "kstate", {})
local onlySys = true
for _, m in stc.chat do
	onlySys = onlySys and m.sys == true
end
ok(stc.chatOk == false and #stc.chat >= 1 and onlySys, "chat desligado vê só os avisos")
local _, sta = A.handle(P, a, "kstate", {})
ok(#sta.chat >= 2, "histórico guarda as mensagens (" .. #sta.chat .. ")")

-- aliança, presentes e Forte tomado
a.s.gems = 1000
-- portão do QG 5 (Gates.luau): abaixo do nível o servidor recusa criar ou entrar numa aliança
a.s.b.hq.lvl = 4
local eg = A.handle(P, a, "create", { tag = "aco", name = "Brigada de Aço" })
ok(eg ~= nil and string.find(eg, "QG 5", 1, true) ~= nil and a.s.alliance ~= "ACO", "criar aliança abaixo do QG 5: recusado (" .. tostring(eg) .. ")")
a.s.b.hq.lvl = 5
local ec = A.handle(P, a, "create", { tag = "aco", name = "Brigada de Aço" })
ok(ec == nil and a.s.alliance == "ACO", "aliança criada (" .. tostring(ec) .. ")")
ok(A.handle(P, b, "join", { tag = "ACO" }) == nil and b.s.alliance == "ACO", "segundo membro entrou")
run(A.giftAll, "ACO", 2, 1)
ok(G.agiftReady(a.s) == 1 and G.agiftReady(b.s) == 1 and G.agiftReady(c.s) == 0, "presente para cada membro")
run(A.giftAll, "ACO", 2, 3)
ok(G.agiftReady(a.s) == 1, "quem não é da aliança não gera presente")
before = #fired
A.fortTaken("fortN", "ACO", {}, "Ana")
local ann = fired[#fired]
ok(#fired - before == 3 and ann.data.sys and string.find(ann.data.text, "tomou o Forte Norte") ~= nil, "Forte tomado vira aviso do reino")

-- Posto de Intendência: só entre membros, cobra e entrega
a.s.b.hq.lvl = 6
a.s.res.steel = 50000
local bs0 = b.s.res.steel
local ea = A.handle(P, a, "assist", { to = 2, res = "steel", amt = 10000 })
ok(ea == nil and a.s.res.steel == 40000 and b.s.res.steel == bs0 + 8500, "remessa entregue ao membro (" .. tostring(ea) .. ")")
ok(A.handle(P, a, "assist", { to = 3, res = "steel", amt = 10000 }) ~= nil and a.s.res.steel == 40000, "quem não é da aliança não recebe")
ok(A.handle(P, a, "assist", { to = 1, res = "steel", amt = 10000 }) ~= nil, "não manda para si mesmo")
ok(A.handle(P, c, "assist", { to = 1, res = "steel", amt = 10000 }) ~= nil, "sem aliança não manda")

-- Reforços da Aliança: só para membros; as tropas saem de quem manda e chegam na hora (mesmo servidor)
a.s.troops.inf1 = 3000
b.s.b.embassy = { lvl = 3, acc = 0 }
local er = A.handle(P, a, "reinforce", { to = 2, troops = { inf1 = 1200 } })
ok(er == nil and a.s.troops.inf1 == 1800 and G.reinfHere(b.s) == 1200 and G.reinfAway(a.s) == 1200, "reforço entregue ao membro (" .. tostring(er) .. ")")
ok(A.handle(P, a, "reinforce", { to = 3, troops = { inf1 = 100 } }) ~= nil and a.s.troops.inf1 == 1800, "quem não é da aliança não recebe reforço")
ok(A.handle(P, a, "reinforce", { to = 2, troops = { inf1 = 99999 } }) ~= nil, "não manda o que não tem")
ok(A.handle(P, c, "reinforce", { to = 1, troops = { inf1 = 10 } }) ~= nil, "sem aliança não reforça")
ok(G.card(b.s).troops.inf1 >= 1200, "a defesa pública de quem recebeu soma os reforços")

-- Emblemas do Roblox e placar da lista de jogadores
local Badges = require(scripts["Server/Badges"])
local Products = require(scripts["Shared/Products"])
local awarded = {}
Badges.service = {
	UserHasBadgeAsync = function(_, uid, id)
		return awarded[uid .. ":" .. id] == true
	end,
	AwardBadge = function(_, uid, id)
		awarded[uid .. ":" .. id] = true
		return true
	end,
}
local bs = G.newState("Medalhista", 4242)
bs.b.hq.lvl = 6
ok(Badges.step(4242, bs) == 0, "sem IDs configurados nenhum emblema é entregue")
Products.BADGE_IDS.hq5 = 555
Products.BADGE_IDS.start = 556
ok(Badges.step(4242, bs) == 2 and awarded["4242:555"] and bs.badges.hq5 ~= nil, "emblemas configurados entregues")
ok(Badges.step(4242, bs) == 0, "emblema não é entregue duas vezes")
Products.BADGE_IDS.hq5, Products.BADGE_IDS.start = nil, nil

-- Crônica da Guerra: registro global num DataStore falso, somado por vários servidores
local store = {}
local storeFail = false
local function deep(v)
	if type(v) ~= "table" then
		return v
	end
	local o = {}
	for k, x in v do
		o[k] = deep(x)
	end
	return o
end
game:GetService("DataStoreService").GetDataStore = function(_, _name)
	-- como o Roblox: cada leitura/gravação devolve uma cópia (o valor vai serializado)
	return {
		GetAsync = function(_, key)
			return deep(store[key])
		end,
		UpdateAsync = function(_, key, fn)
			if storeFail then
				error("DataStore fora do ar")
			end
			local nv = fn(deep(store[key]))
			if nv == nil then
				return nil -- como o Roblox: devolver nil cancela a gravação
			end
			store[key] = deep(nv)
			return deep(store[key])
		end,
	}
end
local cnow = 5e8
store.global = G.chronNew(cnow - 3600)
store.global.prog = 30000 -- outro servidor já contribuiu
local Chron = require(scripts["Server/Chronicle"])
Chron.clock = function()
	return cnow
end
Chron.init()
ok(Chron.view().prog == 30000, "Crônica lê o progresso gravado por outros servidores")
local cs = G.newState("Cronista", 1944)
cs.b.hq.lvl = 4
local base = {}
Chron.track(cs, base)
ok(Chron.view().prog == 30000 and cs._chron == Chron.view(), "primeira olhada só marca a base")
cs.stats.trained = (cs.stats.trained or 0) + 80000
Chron.track(cs, base)
ok(Chron.view().stage == 2 and Chron.view().done[1].ok, "meta batida neste servidor fecha a etapa")
ok(cs.chronMy and cs.chronMy.key == "1:mob" and cs.chronMy.n == 80000, "contribuição pessoal registrada")
ok(store.global.prog == 30000, "ainda não gravou (espera o minuto)")
Chron.flush()
ok(store.global.stage == 2 and store.global.done[1].ok and store.global.prog == 0, "gravou: a etapa fechou para todos os servidores")
store.global.prog = 50 -- outro servidor somou 50 melhorias enquanto isso
Chron.add("built", 10)
Chron.flush()
ok(store.global.prog == 60 and Chron.view().prog == 60, "UpdateAsync soma sem apagar o que os outros gravaram")
storeFail = true
Chron.add("built", 5)
Chron.flush()
ok(store.global.prog == 60, "DataStore fora do ar: nada gravado")
storeFail = false
Chron.flush()
ok(store.global.prog == 65, "contribuição guardada e gravada na tentativa seguinte")
local e1, r1 = G.act(cs, "chronClaim", { key = "all" })
ok(e1 == nil and r1.rew.gems == Data.CHRON[1].rew.gems, "jogador resgata o prêmio da etapa vencida")

-- Títulos do Reino: só o Marechal (líder da aliança que domina a Capital) nomeia
local Titles = require(scripts["Server/Titles"])
local tnow = G.now()
Titles.clock = function()
	return tnow
end
Titles.init({
	Kingdom = Kingdom,
	Alliance = A,
	sessionByUid = function(uid)
		return sessions[uid] and {} or nil, sessions[uid]
	end,
	allSessions = function()
		local out = {}
		for _, se in sessions do
			table.insert(out, se)
		end
		return out
	end,
})
ok(Titles.set(a, { title = "guerra", uid = 2 }) ~= nil, "sem a Capital, ninguém nomeia")
A.fortTaken("capital", "ACO", {}, "Ana")
ok(Titles.view().marshal and Titles.view().marshal.uid == 1, "líder da aliança da Capital é o Marechal")
ok(Titles.set(b, { title = "guerra", uid = 1 }) ~= nil, "membro comum não nomeia")
ok(Titles.set(a, { title = "guerra", uid = 1 }) ~= nil, "Marechal não nomeia a si mesmo")
local et = Titles.set(a, { title = "guerra", uid = 2 })
ok(et == nil and store.cur and store.cur.list.guerra.uid == 2, "nomeação gravada para todos os servidores (" .. tostring(et) .. ")")
ok(G.myTitle(b.s) == "guerra" and G.titleBonus(b.s, "atk") == 0.05, "ministro recebe o bônus")
local cer = false
for _, e in b.s._ev or {} do
	if e.fx and e.fx.t == "title" and e.fx.id == "guerra" and e.fx.by == "Ana" then
		cer = true
	end
end
ok(cer, "o nomeado recebe a cerimônia com a medalha")
ok(G.myTitle(a.s) == nil and G.titleBonus(c.s, "atk") == 0, "os outros não")
ok(Titles.set(a, { title = "defesa", uid = 2 }) ~= nil, "um cargo por jogador")
ok(Titles.set(a, { title = "guerra", uid = 3 }) ~= nil, "troca do mesmo cargo espera 1 h")
tnow += Data.TITLE_CD + 1
ok(Titles.set(a, { title = "guerra", uid = 3 }) == nil and G.myTitle(c.s) == "guerra" and G.myTitle(b.s) == nil, "depois da espera, o cargo troca de dono")
ok(Titles.set(a, { title = "industria", uid = 999 }) ~= nil, "jogador desconhecido recusado")
ok(G.saveCopy(c.s)._titles == nil, "títulos não vão para o save")

-- Território da Aliança: só oficiais fincam, quem finca paga, vale para todos os servidores
local Flags = require(scripts["Server/Flags"])
ok(A.handle(P, a, "flagPlace", { x = 1, y = 1 }) ~= nil, "sem o módulo, a operação responde indisponível")
local fnow = G.now()
Flags.clock = function()
	return fnow
end
Flags.init({ Kingdom = Kingdom, Alliance = A, allSessions = function()
	local out = {}
	for _, se in sessions do
		table.insert(out, se)
	end
	return out
end })
local hx, hy = a.s.world.home.x, a.s.world.home.y
a.s.b.hq.lvl = math.max(a.s.b.hq.lvl, Data.FLAG_HQ)
b.s.b.hq.lvl = math.max(b.s.b.hq.lvl, Data.FLAG_HQ)
a.s.res.steel, a.s.res.oil = 100000, 100000
b.s.res.steel, b.s.res.oil = 100000, 100000
ok(Flags.place(b, { x = hx, y = hy }) ~= nil and b.s.res.steel == 100000, "membro comum não finca bandeira")
ok(Flags.place(c, { x = hx, y = hy }) ~= nil, "sem aliança não finca")
local ef = Flags.place(a, { x = hx, y = hy })
ok(ef == nil and #Flags.view() == 1 and a.s.res.steel == 100000 - Data.FLAG_COST.steel, "líder finca e paga (" .. tostring(ef) .. ")")
ok(#G.flagList(b.s) == 1 and #G.flagList(c.s) == 1, "todos os jogadores do servidor veem a bandeira")
ok(store.all and #store.all == 1 and store.all[1].tag == "ACO", "registro global gravado")
ok(Flags.place(a, { x = hx + 1, y = hy }) ~= nil and a.s.res.steel == 100000 - Data.FLAG_COST.steel, "bandeira recusada devolve o material")
ok(G.inTerritory(a.s), "a base do líder está no território")
local fid = Flags.view()[1].id
ok(Flags.remove(b, { id = fid }) ~= nil, "membro comum não recolhe")
ok(Flags.remove(a, { id = fid }) == nil and #Flags.view() == 0 and #G.flagList(b.s) == 0, "oficial recolhe a bandeira")

-- Guerra das Nações: pontos dos jogadores somam no placar global da semana
local NW = require(scripts["Server/NationWar"])
a.s.nation, b.s.nation, c.s.nation = "br", "br", "su"
for _, se in { a, b, c } do
	se.s.b.hq.lvl = math.max(se.s.b.hq.lvl, Data.NW_HQ)
	G.nwState(se.s)
end
G.track(a.s, "kill", 2)
G.track(b.s, "build", 1)
G.track(c.s, "pvp", 1)
for _, se in { a, b, c } do
	NW.collect(se.s)
end
local v = NW.view()
ok(v.t.br == 2 * Data.NW_PTS.kill + Data.NW_PTS.build and v.t.su == Data.NW_PTS.pvp, "placar soma os pontos de cada nação")
ok(a.s.nw.pend == 0 and a.s.nw.pts == 2 * Data.NW_PTS.kill, "pontos recolhidos e guardados no jogador")
NW.flush()
local wk = "w" .. G.weekNum()
ok(store[wk] and store[wk].br == v.t.br and store[wk].su == v.t.su, "placar gravado no registro global")
NW.collect(a.s)
NW.flush()
ok(store[wk].br == v.t.br, "nada em dobro quando não há pontos novos")
-- outro servidor somou ao mesmo tempo
store[wk].us = 999
NW.refresh()
ok(NW.view().t.us == 999 and NW.view().t.br == store[wk].br, "relê o que os outros servidores somaram")
NW.apply(c.s)
ok(c.s._nwar and c.s._nwar.week == G.weekNum() and c.s._nwar.prev ~= nil, "jogador recebe o placar e a semana anterior")

-- Monumento da Vitória: doações de todos os servidores somam no total da semana
local MO = require(scripts["Server/Monument"])
for _, se in { a, b } do
	se.s.b.hq.lvl = math.max(se.s.b.hq.lvl, Data.MONU_HQ)
	se.s.res.food = math.max(se.s.res.food, 1e7)
end
ok(G.act(a.s, "monuGive", { r = "food" }) == nil and G.act(a.s, "monuGive", { r = "food" }) == nil and G.act(b.s, "monuGive", { r = "food" }) == nil, "jogadores doam")
MO.collect(a.s)
MO.collect(b.s)
ok(MO.view().n == 3 and a.s._monu and a.s._monu.n >= 2, "total soma as doações do servidor")
MO.flush()
local mk = "m" .. G.weekNum()
ok(store[mk] == 3, "total gravado no registro global")
MO.collect(a.s)
MO.flush()
ok(store[mk] == 3 and MO.view().n == 3, "nada em dobro quando não há doação nova")
store[mk] = 500
MO.refresh()
MO.apply(c.s)
ok(MO.view().n == 500 and c.s._monu.n == 500 and G.monuStage(c.s._monu.n) == 1, "relê o que os outros servidores somaram")

-- Dirigível Colosso: o servidor soma o dano dos jogadores, guarda quem saiu e paga o ranking no fim
do
	local ZP = require(scripts["Server/Zeppelin"])
	local E = G.EvData
	local keepNow = G.now
	local _, _, zs = E.zepWin(os.time() + E.ZEP_EVERY)
	local t = zs + 10
	G.now = function()
		return t
	end
	local zs1 = { [1] = a, [2] = b }
	for _, se in zs1 do
		se.s.b.hq.lvl = math.max(se.s.b.hq.lvl, 10)
		G.tick(se.s)
	end
	ZP.step(zs1)
	ok(a.s._zep and a.s._zep.hp == G.zepHpFor(2) and a.s._zep.total == 0, "placar: blindagem pelos 2 jogadores presentes")
	ok(G.act(a.s, "zepFire") == nil, "Ana atira")
	t += E.ZEP_GAP
	ok(G.act(b.s, "zepFire") == nil, "Rui atira")
	ZP.step(zs1)
	local da, db = G.zepState(a.s).dmg, G.zepState(b.s).dmg
	ok(a.s._zep.total == da + db and b.s._zep.total == da + db, "dano somado no servidor")
	ok(#a.s._zep.top == 2 and a.s._zep.me >= 1, "ranking do servidor")
	-- Rui sai: o dano dele continua no total
	zs1[2] = nil
	ZP.step(zs1)
	ok(a.s._zep.total == da + db and a.s._zep.hp == G.zepHpFor(2), "quem saiu continua no placar e a blindagem não cai")
	-- o servidor derruba o dirigível
	G.zepState(a.s).dmg = a.s._zep.hp
	ZP.step(zs1)
	ok(a.s._zep.down and G.zepDown(a.s), "dirigível abatido")
	ok(G.act(a.s, "zepBox") == nil, "Ana abre o Baú do Colosso")
	-- o dirigível vai embora: ranking pelo correio
	local mails = #a.s.mail
	t = zs + E.ZEP_DUR + 5
	ZP.step(zs1)
	ok(#a.s.mail == mails + 1 and string.find(a.s.mail[1].title, "Dirigível") ~= nil, "1º lugar recebe o prêmio pelo correio")
	ZP.step(zs1)
	ok(#a.s.mail == mails + 1, "ranking pago uma vez só")
	G.now = keepNow
end

-- modelos 3D do Blender: sem IDs enviados, não carrega nada (o jogo segue com as peças por código)
local M3 = require(scripts["Server/Models3D"])
local okLoad = pcall(M3.load)
ok(okLoad and game:GetService("ReplicatedStorage"):FindFirstChild("Modelos3D") == nil, "sem modelos enviados: não cria a pasta Modelos3D")

print(oks .. " ok, " .. fails .. " falhas (servidor)")
if fails > 0 then
	error("falhas no teste do servidor")
end
