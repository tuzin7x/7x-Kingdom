
local s
-- ======================================================================
-- Servidor simulado: aplica as ações com G.act e manda o estado como o Roblox mandaria
-- ======================================================================
local G = require(scripts["Shared/Game"])
local Data = require(scripts["Shared/Data"])
local Products = require(scripts["Shared/Products"])

s = G.newState("Teste")
-- registro da Crônica da Guerra (o servidor de verdade lê do DataStore)
s._chron = G.chronNew(os.time() - 86400)
s._chron.prog = 64000
G.chronAdd(s._chron, "trained", 50000, os.time())
s._chron.prog = 120
local remotes = RS:WaitForChild("Remotes")
local StateRE = remotes:WaitForChild("State")
local warnings = {}

-- cópia como o Roblox manda pela rede: acusa tabela mista e NaN
local function netcopy(v, path)
	if type(v) == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			error("número inválido em " .. path)
		end
		return v
	end
	if type(v) == "function" then
		error("função no estado em " .. path)
	end
	if type(v) ~= "table" then
		return v
	end
	local n = #v
	local count, strs, nums = 0, 0, 0
	for k in v do
		count += 1
		if type(k) == "string" then
			strs += 1
		else
			nums += 1
		end
	end
	if strs > 0 and nums > 0 then
		error("tabela mista em " .. path)
	end
	if nums > 0 and count ~= n then
		error("array esparso em " .. path)
	end
	local out = {}
	for k, x in v do
		out[k] = netcopy(x, path .. "." .. tostring(k))
	end
	return out
end

local StateSync = require(scripts["Shared/StateSync"])
local sentSig: { [string]: string } = {}
local pushes = 0
local function push()
	-- Títulos do Reino: no teste, você é o Marechal (a sua aliança domina a Capital)
	if s._titles == nil then
		s._titles = { marshal = { uid = s.uid, name = s.name, tag = "ACO" }, list = {} }
	end
	-- Guerra das Nações: placar de exemplo (no jogo vem do servidor)
	if s._nwar == nil then
		s._nwar = { week = G.weekNum(), t = { br = 182400, us = 214900, su = 199300, uk = 120800, fr = 98700 }, prev = { week = G.weekNum() - 1, t = { br = 301000, us = 288000, su = 310500, uk = 190000, fr = 150000 } } }
	end
	-- Monumento da Vitória: total de exemplo (no jogo vem do servidor)
	if s._monu == nil then
		s._monu = { week = G.weekNum(), n = 1870 }
	end
	local snap = {}
	for k, v in s do
		if k ~= "receipts" and k ~= "_ev" and k ~= "_out" and k ~= "_rid" then
			snap[k] = v
		end
	end
	snap.rank = snap.rank or { list = { { uid = 9, name = "Rival", power = 123456, tag = "ABC" }, { uid = 0, name = s.name, power = 1000, tag = "" } }, me = 2 }
	snap.evRank = { wk = G.weekNum(), list = { { uid = 9, name = "Rival", pts = 5000 }, { uid = 0, name = s.name, pts = s.event and s.event.pts or 0 } }, me = 2 }
	snap.serverTime = os.time()
	snap.studio = true
	snap.saving = false
	-- como o servidor de verdade: só as chaves que mudaram; o retrato inteiro a cada 8 envios
	pushes += 1
	local pk = netcopy(StateSync.pack(snap, sentSig, pushes % 8 == 1), "s")
	local ev = s._ev or {}
	s._ev = nil
	StateRE.OnClientEvent:Fire(pk, ev)
end

rawset(remotes:WaitForChild("Action"), "_invoke", function(name, args)
	-- Painel do Dono: o servidor de verdade confere o dono e chama G.devApply (aqui é sempre "Studio")
	if name == "dev" then
		local okd, errd = pcall(G.devApply, s, type(args) == "table" and args.op or nil)
		if not okd then
			report("AÇÃO dev: " .. tostring(errd))
		end
		push()
		return okd and errd or "Erro", nil
	end
	local ok, err, res = pcall(G.act, s, name, netcopy(args or {}, "args"))
	if not ok then
		report("AÇÃO " .. name .. ": " .. tostring(err))
		return "Erro", nil
	end
	if err == "Inválido" or err == "Ação desconhecida" then
		report("AÇÃO " .. name .. " recusou os argumentos: " .. tostring(err))
	end
	push()
	return err, res
end)
rawset(remotes:WaitForChild("Buy"), "_invoke", function(key)
	local err = G.canBuy(s, key)
	if err then
		return err
	end
	local ok, e = pcall(G.grantProduct, s, key, "t-" .. key .. os.clock())
	if not ok then
		report("COMPRA " .. key .. ": " .. tostring(e))
	end
	push()
	return nil, "teste"
end)


-- ---------- aliança de jogadores simulada (o servidor real fica em server/Alliance.luau) ----------
local ally = { docs = {}, helps = {}, rallies = {}, chat = {}, forts = {} }
local function allyState()
	if not G.realAlly(s) or not ally.docs[s.alliance] then
		local list = {}
		for _, d in ally.docs do
			table.insert(list, { tag = d.tag, name = d.name, n = 1, power = 5000, open = d.open })
		end
		table.insert(list, { tag = "FUL", name = "Cheia", n = Data.ALLY_MAX, power = 1, open = true })
		return { none = true, list = list, npc = s.alliance or false }
	end
	local d = ally.docs[s.alliance]
	local helps = {}
	for _, h in ally.helps do
		local c = table.clone(h)
		c.mine = h.uid == 0
		c.helped = table.find(h.helpers, 0) ~= nil
		table.insert(helps, c)
	end
	return { doc = d, helps = helps, rallies = ally.rallies, chat = ally.chat, forts = ally.forts, me = 0, chatOk = true }
end
local ALLY = {}
ALLY.state = function()
	return nil, allyState()
end
ALLY.create = function(a)
	if type(a.tag) ~= "string" or #a.tag < 2 then
		return "A sigla precisa ter de 2 a 4 letras ou números"
	end
	s.gems -= Data.ALLY_CREATE_GEMS
	ally.docs[a.tag] = { tag = a.tag, name = a.name, leader = 0, open = true, notice = "Olá", members = {
		["0"] = { name = s.name, role = 5, power = G.power(s) },
		["55"] = { name = "Oficial", role = 4, power = 9000 },
		["56"] = { name = "Recruta", role = 1, power = 100 },
	} }
	G.setAlliance(s, a.tag)
	ally.helps = { { id = "h1", uid = 55, name = "Oficial", label = "Quartel Nv 3", max = 10, helpers = {} }, { id = "h2", uid = 0, name = s.name, label = "Fazenda Nv 2", max = 10, helpers = { 55 } } }
	ally.chat = { { uid = 55, name = "Oficial", text = "Bem-vindo!", t = os.time() } }
	ally.rallies = { { rid = "r1", leader = 55, leaderName = "Oficial", fid = "fortN", target = "Forte Norte", launch = G.now() + 50, parts = { ["55"] = { name = "Oficial", troops = { inf1 = 100 } } } } }
	ally.forts = { "fortL" }
end
ALLY.join = function(a)
	if not ally.docs[a.tag] then
		return "Aliança não encontrada"
	end
	G.setAlliance(s, a.tag)
end
ALLY.leave = function()
	G.setAlliance(s, false)
end
ALLY.rallyStart = function(a)
	return G.rallyJoin(s, "r" .. os.clock(), a.hero, G.cleanTroops(a.troops) or {}, G.now() + 400)
end
ALLY.rallyJoin = function(a)
	return G.rallyJoin(s, a.rid, a.hero, G.cleanTroops(a.troops) or {}, G.now() + 400)
end
ALLY.donate = function(a)
	local d = ally.docs[s.alliance]
	if not d or not Data.ALLY_TECH_BY_ID[a.tech] then
		return "Inválido"
	end
	local err, r = G.donatePay(s, 0.5)
	if err then
		return err
	end
	d.tech = d.tech or {}
	local b, aft = G.techAdd(d.tech, a.tech, r.pts)
	d.members["0"].don = (d.members["0"].don or 0) + r.pts
	G.setAllyTech(s, d.tech)
	return nil, { pts = r.pts, honor = r.honor, mult = r.mult, lvl = aft, up = aft > b }
end
ALLY.assist = function(a)
	local d = ally.docs[s.alliance]
	local m = d and d.members[tostring(a.to)]
	if not m or tostring(a.to) == "0" then
		return "Este jogador não está na sua aliança"
	end
	local err, r = G.assistPay(s, m.name, a.res, a.amt)
	if err then
		return err
	end
	return nil, { got = r.got, res = r.res }
end
ALLY.reinforce = function(a)
	local d = ally.docs[s.alliance]
	local m = d and d.members[tostring(a.to)]
	if not m or tostring(a.to) == "0" then
		return "Este jogador não está na sua aliança"
	end
	local err, r = G.reinfSend(s, a.to, m.name, a.troops)
	if err then
		return err
	end
	return nil, { n = r.n }
end
-- Território da Aliança: no teste, você é oficial; o registro fica só no seu estado
ALLY.flagPlace = function(a)
	if not G.realAlly(s) then
		return "Entre numa aliança de jogadores"
	end
	local now = G.now()
	local list = s._flags or {}
	local e = G.flagCheck(list, s.alliance, a.x, a.y, 10, s.world.seed, now)
		or G.flagPay(s)
	if e then
		return e
	end
	local id = s.alliance .. ":" .. now .. ":" .. #list
	G.setFlags(s, G.flagAdd(list, { id = id, tag = s.alliance, x = a.x, y = a.y, at = now, exp = now + Data.FLAG_DAYS * 86400, by = s.name }, now))
	return nil, { id = id }
end
ALLY.flagRemove = function(a)
	local e, nl = G.flagRemove(s._flags or {}, a.id, s.alliance, G.now())
	if e then
		return e
	end
	G.setFlags(s, nl)
	return nil, { id = a.id }
end
ALLY.titleSet = function(a)
	local v = s._titles or { list = {} }
	if not v.marshal or v.marshal.uid ~= s.uid then
		return "Só o Marechal do Reino (líder da aliança que domina a Capital) nomeia ministros"
	end
	local name = ""
	for _, e in (s.rank and s.rank.list) or {} do
		if e.uid == a.uid then
			name = e.name
		end
	end
	if a.uid ~= 0 and name == "" then
		return "Jogador não encontrado no reino"
	end
	local err = G.titleAssign(v, s.uid, a.title, a.uid, name, os.time())
	if err then
		return err
	end
	G.setTitles(s, v)
	return nil, { title = a.title, uid = a.uid }
end
-- Chat do Reino
local kchat = {
	{ id = "1", uid = 0, name = "Estado-Maior", text = "⚔️ A aliança [ACO] tomou o Forte Norte (ataque liderado por Ferro)!", t = os.time() - 900, sys = true },
	{ id = "2", uid = 77, name = "Coronel_Ana", tag = "ACO", text = "Alguém para o ataque em grupo no Forte Leste às 20h?", t = os.time() - 600 },
	{ id = "3", uid = 78, name = "Tenente_Rui", text = "Eu vou! Já estou com 3 marchas prontas", t = os.time() - 540 },
	{ id = "4", uid = 0, name = "Estado-Maior", text = "🌟 Coronel_Ana recrutou o comandante lendário Winston Churchill!", t = os.time() - 300, sys = true },
	{ id = "5", uid = 0, name = s.name, text = "Boa! Quem tem sapadores sobrando?", t = os.time() - 120 },
}
ALLY.kstate = function()
	return nil, { chat = kchat, chatOk = true, me = 0, hq = 3 }
end
ALLY.ksay = function(a)
	if type(a.text) ~= "string" or #a.text == 0 then
		return "Mensagem vazia ou longa demais"
	end
	table.insert(kchat, { id = tostring(#kchat + 1), uid = 0, name = s.name, text = a.text, t = os.time() })
	return nil
end
for _, k in { "kick", "promote", "settings", "chat", "help", "helpAll" } do
	ALLY[k] = function()
		return nil
	end
end
rawset(remotes:WaitForChild("Ally"), "_invoke", function(op, args)
	local fn = ALLY[op]
	if not fn then
		report("ALIANÇA operação desconhecida: " .. tostring(op))
		return "Inválido"
	end
	local ok, err, res = pcall(fn, netcopy(args or {}, "allyArgs"))
	if not ok then
		report("ALIANÇA " .. op .. ": " .. tostring(err))
		return "Erro"
	end
	if op ~= "state" and op ~= "kstate" then
		push()
	else
		res = netcopy(res, "allyState")
	end
	return err, res
end)
