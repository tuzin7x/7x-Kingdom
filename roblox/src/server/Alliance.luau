-- 7x Kingdom — alianças de jogadores (valem em todos os servidores)
--  • criar / entrar / sair / expulsar / promover oficial;
--  • chat da aliança (texto filtrado pelo Roblox, histórico de 7 dias no MemoryStore);
--  • pedidos de ajuda nas filas: cada membro que ajuda reduz o tempo de quem pediu;
--  • ataque em grupo (rally) contra Fortes e Capital, com membros de qualquer servidor;
--  • Fortes dominados pela aliança dão o bônus a todos os membros.
local DataStoreService = game:GetService("DataStoreService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local TextService = game:GetService("TextService")
local TextChatService = game:GetService("TextChatService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local Retry = require(script.Parent:WaitForChild("Retry"))

local A = {}
local ctx: any = nil -- funções do Main (sessões, push, entrega)

local allyDS, fortsDS
local okDS = pcall(function()
	allyDS = DataStoreService:GetDataStore("7x_ally_v1")
	fortsDS = DataStoreService:GetDataStore("7x_forts_v1")
end)
local DS_OK = okDS and allyDS ~= nil

-- sem DataStore (Studio sem API): tudo fica na memória deste servidor
local memDocs: { [string]: any } = {}
local memIndex: { any } = {}
local memForts: { [string]: any } = {}
local memMaps: { [string]: { [string]: any } } = {}

local docCache: { [string]: { doc: any, at: number } } = {}
local forts: { [string]: any } = {}
local fortsAt = -999

-- ---------- utilidades ----------
local function dsUpdate(key: string, fn: (any) -> any)
	if not DS_OK then
		local new = fn(memDocs[key])
		if new ~= nil then
			memDocs[key] = new
		end
		return memDocs[key]
	end
	local out
	local ok, err = Retry.call(function()
		out = allyDS:UpdateAsync(key, fn)
	end, { attempts = 3 })
	if not ok then
		warn("[7x] aliança: " .. tostring(err))
		error("O servidor de alianças não respondeu. Tente de novo.", 0)
	end
	return out
end
local function dsGet(key: string)
	if not DS_OK then
		return memDocs[key]
	end
	local ok, res = Retry.call(function()
		return allyDS:GetAsync(key)
	end, { attempts = 3 })
	return ok and res or nil
end
local function dsRemove(key: string)
	if not DS_OK then
		memDocs[key] = nil
		return
	end
	pcall(function()
		allyDS:RemoveAsync(key)
	end)
end

-- mapas temporários (ajuda, chat, rally) por aliança
local function sortedMap(name: string)
	local ok, m = pcall(function()
		return MemoryStoreService:GetSortedMap(name)
	end)
	if ok and m and not RunService:IsStudio() then
		return m
	end
	-- no Studio usamos a memória do servidor (MemoryStore também funciona lá, mas pode estar desligado)
	memMaps[name] = memMaps[name] or {}
	local mem = memMaps[name]
	return {
		SetAsync = function(_, k, v)
			mem[k] = v
			return true
		end,
		GetAsync = function(_, k)
			return mem[k]
		end,
		RemoveAsync = function(_, k)
			mem[k] = nil
		end,
		UpdateAsync = function(_, k, fn)
			local new = fn(mem[k])
			if new ~= nil then
				mem[k] = new
			end
			return new
		end,
		GetRangeAsync = function(_, dir, count)
			local keys = {}
			for k in mem do
				table.insert(keys, k)
			end
			table.sort(keys, function(a, b)
				if dir == Enum.SortDirection.Descending then
					return a > b
				end
				return a < b
			end)
			local out = {}
			for i = 1, math.min(count, #keys) do
				table.insert(out, { key = keys[i], value = mem[keys[i]] })
			end
			return out
		end,
	}
end
local function msCall(fn)
	local ok, res = pcall(fn)
	if not ok then
		warn("[7x] memória da aliança: " .. tostring(res))
		return nil
	end
	return res
end

-- avisa os membros conectados (em qualquer servidor) que algo mudou
local function notify(tag: string, kind: string)
	if ctx then
		ctx.notifyLocal(tag, kind)
		ctx.Kingdom.broadcast("ally", { tag = tag, kind = kind })
	end
end

-- texto digitado por jogadores: sempre passa pelo filtro do Roblox
local function filter(text: string, uid: number): string?
	local ok, res = pcall(function()
		local r = TextService:FilterStringAsync(text, uid, Enum.TextFilterContext.PublicChat)
		return r:GetNonChatStringForBroadcastAsync()
	end)
	if ok and type(res) == "string" then
		return res
	end
	return nil
end
local chatAllowed: { [number]: boolean } = {}
local function canChat(uid: number): boolean
	if chatAllowed[uid] ~= nil then
		return chatAllowed[uid]
	end
	local ok, res = pcall(function()
		return TextChatService:CanUserChatAsync(uid)
	end)
	local allowed = (ok and res == true) or (not ok and RunService:IsStudio())
	chatAllowed[uid] = allowed
	return allowed
end

-- ---------- documentos de aliança ----------
local function docKey(tag: string)
	return "a_" .. tag
end
local function getDoc(tag: string, fresh: boolean?)
	local c = docCache[tag]
	if c and not fresh and os.clock() - c.at < 30 then
		return c.doc
	end
	local d = dsGet(docKey(tag))
	docCache[tag] = { doc = d, at = os.clock() }
	return d
end
local function setCache(tag: string, d)
	docCache[tag] = { doc = d, at = os.clock() }
end
local function memberCount(d): number
	local n = 0
	for _ in d.members do
		n += 1
	end
	return n
end
local function docPower(d): number
	local p = 0
	for _, m in d.members do
		p += m.power or 0
	end
	return p
end
local function updateIndex(d, removedTag: string?)
	local function fn(list)
		list = type(list) == "table" and list or {}
		for i = #list, 1, -1 do
			if list[i].tag == (removedTag or (d and d.tag)) then
				table.remove(list, i)
			end
		end
		if d and not removedTag then
			table.insert(list, { tag = d.tag, name = d.name, n = memberCount(d), power = docPower(d), open = d.open })
		end
		table.sort(list, function(a, b)
			return (a.power or 0) > (b.power or 0)
		end)
		while #list > 200 do
			table.remove(list)
		end
		return list
	end
	if not DS_OK then
		memIndex = fn(memIndex)
		return
	end
	Retry.call(function()
		allyDS:UpdateAsync("index", fn)
	end, { attempts = 3, label = "índice das alianças" })
end
local function getIndex()
	if not DS_OK then
		return memIndex
	end
	local ok, res = pcall(function()
		return allyDS:GetAsync("index")
	end)
	return (ok and type(res) == "table") and res or {}
end

-- ---------- Fortes da aliança (globais) ----------
local function loadForts(force: boolean?)
	if not force and os.clock() - fortsAt < 60 then
		return
	end
	fortsAt = os.clock()
	if not DS_OK then
		forts = memForts
		return
	end
	local ok, res = Retry.call(function()
		return fortsDS:GetAsync("forts")
	end, { attempts = 3 })
	if ok and type(res) == "table" then
		forts = res
	end
end
local function applyForts()
	if not ctx then
		return
	end
	for _, sess in ctx.allSessions() do
		pcall(G.setForts, sess.s, forts)
	end
end
-- uma aliança tomou um Forte
function A.fortTaken(fid: string, tag: string, garrison, byName: string)
	local rec = { tag = tag, garrison = garrison, since = os.time(), by = byName }
	if not DS_OK then
		memForts[fid] = rec
		forts = memForts
	else
		Retry.call(function()
			fortsDS:UpdateAsync("forts", function(old)
				old = type(old) == "table" and old or {}
				old[fid] = rec
				forts = old
				return old
			end)
		end, { attempts = 4, label = "Forte capturado" })
	end
	applyForts()
	if ctx then
		ctx.Kingdom.broadcast("forts", { fid = fid, tag = tag })
	end
	A.announce(G.fortAnnounce(fid, tag, byName or ""))
end

-- um membro comprou um pacote: uma caixa para cada membro (em qualquer servidor ou offline)
function A.giftAll(tag: string, tier: number, fromUid: number)
	local d = getDoc(tag, true)
	if not d or not d.members[tostring(fromUid)] or not ctx then
		return
	end
	local ev = { kind = "allyGift", tag = tag, tier = tier, at = os.time() }
	-- um por vez, com folga: membros offline custam uma gravação no DataStore cada
	for k in d.members do
		local uid = tonumber(k)
		if uid then
			pcall(ctx.Kingdom.send, uid, ev, ctx.deliverLocal)
			task.wait(0.25)
		end
	end
end

-- ---------- estado da aliança para o painel ----------
local function chatList(tag: string)
	local m = sortedMap("chat_" .. tag)
	local res = msCall(function()
		return m:GetRangeAsync(Enum.SortDirection.Descending, 40)
	end) or {}
	local out = {}
	for i = #res, 1, -1 do
		table.insert(out, res[i].value)
	end
	return out
end
local function helpList(tag: string)
	local m = sortedMap("help_" .. tag)
	local res = msCall(function()
		return m:GetRangeAsync(Enum.SortDirection.Ascending, 100)
	end) or {}
	local out = {}
	for _, e in res do
		local v = e.value
		if type(v) == "table" and (v.untilT or 0) > os.time() then
			v.id = e.key
			table.insert(out, v)
		end
	end
	return out
end
local function rallyList(tag: string)
	local m = sortedMap("rally_" .. tag)
	local res = msCall(function()
		return m:GetRangeAsync(Enum.SortDirection.Ascending, 20)
	end) or {}
	local out = {}
	for _, e in res do
		local v = e.value
		if type(v) == "table" and not v.done and (v.launch or 0) > os.time() - 5 then
			table.insert(out, v)
		end
	end
	return out
end

-- ---------- operações pedidas pelo cliente ----------
local OPS = {}

OPS.state = function(player, sess, args)
	local s = sess.s
	if not G.realAlly(s) then
		return { none = true, list = getIndex(), npc = s.alliance or false }
	end
	local d = getDoc(s.alliance, args and args.fresh)
	if not d or not d.members[tostring(sess.uid)] then
		-- a aliança acabou ou você foi removido
		G.setAlliance(s, false)
		ctx.push(player, true)
		return { none = true, list = getIndex() }
	end
	local helps = {}
	for _, h in helpList(s.alliance) do
		h.mine = h.uid == sess.uid
		h.helped = h.helpers and table.find(h.helpers, sess.uid) ~= nil
		table.insert(helps, h)
	end
	local myForts = {}
	for fid, f in forts do
		if f.tag == s.alliance then
			table.insert(myForts, fid)
		end
	end
	return { doc = d, helps = helps, rallies = rallyList(s.alliance), chat = chatList(s.alliance), forts = myForts, me = sess.uid, chatOk = canChat(sess.uid) }
end

-- aviso do sistema no chat da aliança (sem texto digitado por jogadores)
local function postSystem(tag: string, text: string)
	local key = string.format("%013d_0", math.floor(workspace:GetServerTimeNow() * 1000))
	local m = sortedMap("chat_" .. tag)
	msCall(function()
		return m:SetAsync(key, { uid = 0, name = "Estado-Maior", text = text, t = os.time(), sys = true }, 7 * 86400)
	end)
	notify(tag, "chat")
end
-- doação para a tecnologia da aliança: cobra do jogador, soma no documento (ou devolve se falhar)
local function applyTechLocal(tag: string, tech)
	if not ctx then
		return
	end
	for _, ss in ctx.allSessions() do
		if ss.s.alliance == tag then
			G.setAllyTech(ss.s, tech)
		end
	end
end
OPS.donate = function(player, sess, args)
	local s = sess.s
	if not G.realAlly(s) then
		return "Entre numa aliança de jogadores"
	end
	local def = type(args) == "table" and type(args.tech) == "string" and Data.ALLY_TECH_BY_ID[args.tech]
	if not def then
		return "Inválido"
	end
	local tag, key = s.alliance, tostring(sess.uid)
	local d = getDoc(tag)
	if not d or not d.members[key] then
		return "Você não está nesta aliança"
	end
	local cur = d.tech and d.tech[def.id]
	if cur and (cur.lvl or 0) >= def.max then
		return "Tecnologia no nível máximo"
	end
	local err, r = G.donatePay(s, math.random())
	if err then
		return err
	end
	local before, after = 0, 0
	local okU, nd = pcall(dsUpdate, docKey(tag), function(old)
		if not old or not old.members[key] then
			return nil
		end
		old.tech = old.tech or {}
		before, after = G.techAdd(old.tech, def.id, r.pts)
		local m = old.members[key]
		m.don = (m.don or 0) + r.pts
		return old
	end)
	if not okU or not nd then
		G.donateRefund(s, r)
		return okU and "Você não está nesta aliança" or tostring(nd)
	end
	setCache(tag, nd)
	applyTechLocal(tag, nd.tech)
	if after > before then
		G.emit(s, def.icon .. " " .. def.name .. " subiu para o nível " .. after .. "! Bônus para toda a aliança.", "good", "Tecnologia da aliança")
		task.spawn(postSystem, tag, "🔬 " .. s.name .. " completou " .. def.name .. " nível " .. after .. "!")
	end
	notify(tag, "tech")
	return nil, { pts = r.pts, honor = r.honor, mult = r.mult, lvl = after, up = after > before }
end

-- Posto de Intendência: manda recursos a outro membro (cobra aqui, entrega pela caixa de eventos)
OPS.assist = function(player, sess, args)
	local s = sess.s
	if not G.realAlly(s) or not ctx then
		return "Entre numa aliança de jogadores"
	end
	local to = tonumber(args.to)
	if not to or to == sess.uid then
		return "Inválido"
	end
	local tag = s.alliance
	local d = getDoc(tag, true)
	if not d or not d.members[tostring(sess.uid)] then
		return "Você não está nesta aliança"
	end
	local m = d.members[tostring(to)]
	if not m then
		return "Este jogador não está na sua aliança"
	end
	local err, r = G.assistPay(s, m.name or "?", args.res, args.amt)
	if err then
		return err
	end
	local ev = { kind = "allyRes", tag = tag, from = sess.uid, fromName = s.name, res = r.res, amt = r.got, at = os.time() }
	local okS, sent = pcall(ctx.Kingdom.send, to, ev, ctx.deliverLocal)
	if not okS or not sent then
		G.assistRefund(s, r)
		return "Não foi possível entregar agora. Nada foi cobrado."
	end
	G.emit(s, "📦 " .. U.fmt(r.got) .. " de " .. Data.RES_NAME[r.res] .. " a caminho de " .. (m.name or "?") .. "!", "good", nil, { t = "assist", dir = "out", res = r.res })
	return nil, { got = r.got, res = r.res }
end

-- Reforços da Aliança: tropas para guarnecer a base de um membro (lógica em shared/Reinf.luau)
OPS.reinforce = function(player, sess, args)
	local s = sess.s
	if not G.realAlly(s) or not ctx then
		return "Entre numa aliança de jogadores"
	end
	local to = tonumber(args.to)
	if not to or to == sess.uid then
		return "Inválido"
	end
	local tag = s.alliance
	local d = getDoc(tag, true)
	if not d or not d.members[tostring(sess.uid)] then
		return "Você não está nesta aliança"
	end
	local m = d.members[tostring(to)]
	if not m then
		return "Este jogador não está na sua aliança"
	end
	local err, r = G.reinfSend(s, to, m.name or "?", args.troops)
	if err then
		return err
	end
	local ev = { kind = "reinf", tag = tag, from = sess.uid, fromName = s.name, troops = r.troops, at = os.time() }
	local okS, sent = pcall(ctx.Kingdom.send, to, ev, ctx.deliverLocal)
	if not okS or not sent then
		G.reinfUndo(s, to, r.troops)
		return "Não foi possível entregar agora. As tropas ficaram na base."
	end
	G.emit(s, "🪖 " .. U.fmt(r.n) .. " soldados partiram para defender a base de " .. (m.name or "?") .. "!", "good")
	return nil, { n = r.n }
end

-- Território da Aliança: bandeiras no mapa (lógica em server/Flags.luau)
OPS.flagPlace = function(player, sess, args)
	if not ctx or not ctx.Flags then
		return "Indisponível"
	end
	return ctx.Flags.place(sess, args)
end
OPS.flagRemove = function(player, sess, args)
	if not ctx or not ctx.Flags then
		return "Indisponível"
	end
	return ctx.Flags.remove(sess, args)
end

-- Títulos do Reino: o Marechal nomeia ministros (lógica em server/Titles.luau)
OPS.titleSet = function(player, sess, args)
	if not ctx or not ctx.Titles then
		return "Indisponível"
	end
	return ctx.Titles.set(sess, args)
end

OPS.list = function()
	return { list = getIndex() }
end

OPS.create = function(player, sess, args)
	local s = sess.s
	local tag, name = args.tag, args.name
	if type(tag) ~= "string" or type(name) ~= "string" then
		return "Inválido"
	end
	tag = string.upper(tag)
	if not string.match(tag, "^[A-Z0-9][A-Z0-9][A-Z0-9]?[A-Z0-9]?$") then
		return "A sigla precisa ter de 2 a 4 letras ou números"
	end
	if #name < 3 or #name > 24 then
		return "O nome precisa ter de 3 a 24 letras"
	end
	if G.npcAlly(tag) then
		return "Esta sigla é reservada"
	end
	if G.realAlly(s) then
		return "Saia da sua aliança antes"
	end
	if s.gems < Data.ALLY_CREATE_GEMS then
		return "Precisa de " .. Data.ALLY_CREATE_GEMS .. " Diamantes"
	end
	local fTag, fName = filter(tag, sess.uid), filter(name, sess.uid)
	if not fTag or not fName or fTag ~= tag or string.find(fName, "#") then
		return "Nome ou sigla não permitidos. Escolha outro."
	end
	local created = false
	local d = dsUpdate(docKey(tag), function(old)
		if old then
			return nil
		end
		created = true
		return {
			tag = tag, name = fName, leader = sess.uid, open = true, created = os.time(),
			notice = "Bem-vindos! Ajudem uns aos outros e conquistem os Fortes juntos.",
			members = { [tostring(sess.uid)] = { name = s.name, role = 5, power = G.power(s), joined = os.time() } },
		}
	end)
	if not created then
		return "Esta sigla já está em uso"
	end
	s.gems -= Data.ALLY_CREATE_GEMS
	G.setAlliance(s, tag)
	G.setForts(s, forts)
	setCache(tag, d)
	updateIndex(d)
	G.emit(s, "Aliança [" .. tag .. "] " .. fName .. " fundada!", "good")
	return nil
end

OPS.join = function(player, sess, args)
	local s = sess.s
	local tag = type(args.tag) == "string" and string.upper(args.tag) or nil
	if not tag then
		return "Inválido"
	end
	if G.realAlly(s) then
		return "Saia da sua aliança antes"
	end
	local reason = nil
	local d = dsUpdate(docKey(tag), function(old)
		if not old then
			reason = "Aliança não encontrada"
			return nil
		end
		if not old.open and not G.friendInvite(s, tag) then
			reason = "Esta aliança está fechada"
			return nil
		end
		if memberCount(old) >= Data.ALLY_MAX then
			reason = "Aliança cheia"
			return nil
		end
		old.members[tostring(sess.uid)] = { name = s.name, role = 1, power = G.power(s), joined = os.time() }
		return old
	end)
	if reason then
		return reason
	end
	G.setAlliance(s, tag)
	G.setForts(s, forts)
	if s.friend and s.friend.tag then
		s.friend.tag = nil -- convite do amigo usado (ou trocado por outra aliança)
	end
	setCache(tag, d)
	updateIndex(d)
	notify(tag, "doc")
	G.emit(s, "Você entrou na aliança [" .. tag .. "]!", "good")
	return nil
end

local function removeMember(tag: string, uid: number)
	local empty = false
	local d = dsUpdate(docKey(tag), function(old)
		if not old then
			return nil
		end
		old.members[tostring(uid)] = nil
		if memberCount(old) == 0 then
			empty = true
			return old
		end
		if old.leader == uid then
			-- passa a liderança para o membro mais forte
			local best, bp = nil, -1
			for k, m in old.members do
				if (m.power or 0) > bp then
					best, bp = tonumber(k), m.power or 0
				end
			end
			old.leader = best
			if best then
				old.members[tostring(best)].role = 5
			end
		end
		return old
	end)
	if empty then
		dsRemove(docKey(tag))
		docCache[tag] = nil
		updateIndex(nil, tag)
	elseif d then
		setCache(tag, d)
		updateIndex(d)
	end
end

OPS.leave = function(player, sess)
	local s = sess.s
	if not G.realAlly(s) then
		return "Você não está em uma aliança de jogadores"
	end
	local tag = s.alliance
	removeMember(tag, sess.uid)
	G.setAlliance(s, false)
	G.setForts(s, {})
	notify(tag, "doc")
	G.emit(s, "Você saiu da aliança [" .. tag .. "].")
	return nil
end

local function myRole(d, uid: number): number
	local m = d and d.members[tostring(uid)]
	return m and m.role or 0
end

OPS.kick = function(player, sess, args)
	local s = sess.s
	local target = tonumber(args.uid)
	if not G.realAlly(s) or not target or target == sess.uid then
		return "Inválido"
	end
	local d = getDoc(s.alliance, true)
	if not d or myRole(d, sess.uid) < 4 then
		return "Só o líder e os oficiais podem expulsar"
	end
	if myRole(d, target) >= myRole(d, sess.uid) then
		return "Você não pode expulsar este membro"
	end
	removeMember(s.alliance, target)
	ctx.Kingdom.send(target, { kind = "kicked", tag = s.alliance }, ctx.deliverLocal)
	notify(s.alliance, "doc")
	return nil
end

OPS.promote = function(player, sess, args)
	local s = sess.s
	local target = tonumber(args.uid)
	if not G.realAlly(s) or not target then
		return "Inválido"
	end
	local tag = s.alliance
	local err = nil
	local d = dsUpdate(docKey(tag), function(old)
		if not old or old.leader ~= sess.uid then
			err = "Só o líder pode promover"
			return nil
		end
		local m = old.members[tostring(target)]
		if not m or target == sess.uid then
			err = "Membro não encontrado"
			return nil
		end
		m.role = m.role >= 4 and 1 or 4
		return old
	end)
	if err then
		return err
	end
	setCache(tag, d)
	notify(tag, "doc")
	return nil
end

OPS.settings = function(player, sess, args)
	local s = sess.s
	if not G.realAlly(s) then
		return "Inválido"
	end
	local tag = s.alliance
	local notice = nil
	if type(args.notice) == "string" then
		if #args.notice > 200 then
			return "Aviso muito longo"
		end
		notice = filter(args.notice, sess.uid)
		if not notice then
			return "Não foi possível filtrar o texto"
		end
	end
	local err = nil
	local d = dsUpdate(docKey(tag), function(old)
		if not old or myRole(old, sess.uid) < 4 then
			err = "Só o líder e os oficiais mudam isso"
			return nil
		end
		if notice then
			old.notice = notice
		end
		if type(args.open) == "boolean" then
			old.open = args.open
		end
		return old
	end)
	if err then
		return err
	end
	setCache(tag, d)
	updateIndex(d)
	notify(tag, "doc")
	return nil
end

local lastChat: { [number]: number } = {}

-- ---------- Chat do Reino (todos os servidores) ----------
-- Guarda as últimas mensagens por 2 dias no MemoryStore e manda cada nova para todos os servidores.
-- O texto já sai filtrado para todos (GetNonChatStringForBroadcastAsync); quem não pode usar o chat
-- só vê os avisos do Estado-Maior.
local KCHAT_TTL = 2 * 86400
local seenK: { [string]: boolean } = {}
local seenN = 0
local function seen(id: string): boolean
	if seenK[id] then
		return true
	end
	seenN += 1
	if seenN > 400 then
		seenK, seenN = {}, 0
	end
	seenK[id] = true
	return false
end
-- entrega neste servidor: mensagens de jogadores só para quem pode usar o chat
local function deliverK(msg)
	if ctx then
		ctx.notifyAll("kchat", msg, function(sess)
			return msg.sys == true or canChat(sess.uid)
		end)
	end
end
local KCHAT_HQ = 3
local lastKChat: { [number]: number } = {}
local function kchatList()
	local m = sortedMap("chat_reino")
	local res = msCall(function()
		return m:GetRangeAsync(Enum.SortDirection.Descending, 40)
	end) or {}
	local out = {}
	for i = #res, 1, -1 do
		local v = res[i].value
		if type(v) == "table" then
			v.id = res[i].key
			table.insert(out, v)
		end
	end
	return out
end
local function kpost(msg)
	local key = string.format("%013d_%d", math.floor(workspace:GetServerTimeNow() * 1000), msg.uid or 0)
	msg.id = key
	local m = sortedMap("chat_reino")
	msCall(function()
		return m:SetAsync(key, msg, KCHAT_TTL)
	end)
	seen(key)
	deliverK(msg)
	if ctx then
		ctx.Kingdom.broadcast("ally", { tag = "*", kind = "kchat", msg = msg })
	end
end
-- aviso do Estado-Maior para o reino todo (texto montado pelo jogo, sem nada digitado)
function A.announce(text: string)
	if type(text) ~= "string" or #text == 0 then
		return
	end
	kpost({ uid = 0, name = "Estado-Maior", text = string.sub(text, 1, 200), t = os.time(), sys = true })
end
OPS.kstate = function(player, sess)
	local ok = canChat(sess.uid)
	local list = kchatList()
	if not ok then
		local sys = {}
		for _, m in list do
			if m.sys then
				table.insert(sys, m)
			end
		end
		list = sys
	end
	return { chat = list, chatOk = ok, me = sess.uid, hq = KCHAT_HQ }
end
OPS.ksay = function(player, sess, args)
	local s = sess.s
	local text = args.text
	if type(text) ~= "string" then
		return "Inválido"
	end
	if G.castle(s) < KCHAT_HQ then
		return "O Chat do Reino abre no QG nível " .. KCHAT_HQ
	end
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	if #text == 0 or #text > 150 then
		return "Mensagem vazia ou longa demais"
	end
	if not canChat(sess.uid) then
		return "O chat está desativado nas configurações da sua conta Roblox"
	end
	if os.clock() - (lastKChat[sess.uid] or 0) < 5 then
		return "Espere um pouco para enviar outra mensagem"
	end
	lastKChat[sess.uid] = os.clock()
	local clean = filter(text, sess.uid)
	if not clean then
		return "Não foi possível enviar (filtro indisponível)"
	end
	kpost({ uid = sess.uid, name = s.name, tag = G.realAlly(s) and s.alliance or nil, text = clean, t = os.time() })
	return nil
end
OPS.chat = function(player, sess, args)
	local s = sess.s
	local text = args.text
	if not G.realAlly(s) or type(text) ~= "string" then
		return "Inválido"
	end
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	if #text == 0 or #text > 200 then
		return "Mensagem vazia ou longa demais"
	end
	if not canChat(sess.uid) then
		return "O chat está desativado nas configurações da sua conta Roblox"
	end
	if os.clock() - (lastChat[sess.uid] or 0) < 2 then
		return "Espere um pouco para enviar outra mensagem"
	end
	lastChat[sess.uid] = os.clock()
	local clean = filter(text, sess.uid)
	if not clean then
		return "Não foi possível enviar (filtro indisponível)"
	end
	local key = string.format("%013d_%d", math.floor(workspace:GetServerTimeNow() * 1000), sess.uid)
	local m = sortedMap("chat_" .. s.alliance)
	msCall(function()
		return m:SetAsync(key, { uid = sess.uid, name = s.name, text = clean, t = os.time() }, 7 * 86400)
	end)
	notify(s.alliance, "chat")
	return nil
end

-- pedido de ajuda (chamado pelo Main quando a ação askHelp dá certo)
function A.postHelp(sess, kind: string, i)
	local s = sess.s
	if not G.realAlly(s) then
		return
	end
	local q = G.getQueue(s, kind, i)
	if not q then
		return
	end
	local left = math.max(60, q["end"] - G.now())
	local key = string.format("%d_%s_%s", sess.uid, kind, tostring(i))
	local m = sortedMap("help_" .. s.alliance)
	msCall(function()
		return m:SetAsync(key, { uid = sess.uid, name = s.name, label = q.label, qkind = kind, qi = i, qstart = q.start, max = G.maxHelps(s), helpers = {}, untilT = os.time() + left }, math.min(left + 60, 86400 * 7))
	end)
	notify(s.alliance, "help")
end

local function helpOne(sess, tag: string, id: string): boolean
	local m = sortedMap("help_" .. tag)
	local req = nil
	msCall(function()
		return m:UpdateAsync(id, function(old)
			if type(old) ~= "table" or old.uid == sess.uid or (old.untilT or 0) < os.time() then
				return nil
			end
			old.helpers = old.helpers or {}
			if table.find(old.helpers, sess.uid) or #old.helpers >= (old.max or 3) then
				return nil
			end
			table.insert(old.helpers, sess.uid)
			req = old
			return old
		end, 86400)
	end)
	if not req then
		return false
	end
	ctx.Kingdom.send(req.uid, { kind = "help", qkind = req.qkind, qi = req.qi, qstart = req.qstart, by = sess.s.name }, ctx.deliverLocal)
	G.track(sess.s, "help")
	return true
end

OPS.help = function(player, sess, args)
	local s = sess.s
	if not G.realAlly(s) or type(args.id) ~= "string" then
		return "Inválido"
	end
	if not helpOne(sess, s.alliance, args.id) then
		return "Este pedido já foi atendido"
	end
	notify(s.alliance, "help")
	return nil
end

OPS.helpAll = function(player, sess)
	local s = sess.s
	if not G.realAlly(s) then
		return "Inválido"
	end
	local n = 0
	for _, h in helpList(s.alliance) do
		if h.uid ~= sess.uid and helpOne(sess, s.alliance, h.id) then
			n += 1
		end
	end
	if n > 0 then
		G.emit(s, "Você ajudou " .. n .. " membro(s) da aliança!", "good")
		notify(s.alliance, "help")
	end
	return nil
end

-- ---------- ataque em grupo ----------
local function fortById(fid: string)
	return U.find(Data.FORTS, function(f)
		return f.id == fid
	end)
end
local function garrisonOf(fid: string)
	local f = forts[fid]
	local fo = fortById(fid)
	if f and f.garrison then
		return U.copy(f.garrison), fo
	end
	return G.fortTroops(fo), fo
end

local function launch(tag: string, rid: string)
	local m = sortedMap("rally_" .. tag)
	local rally = nil
	msCall(function()
		return m:UpdateAsync(rid, function(old)
			if type(old) ~= "table" or old.done then
				return nil
			end
			old.done = true
			rally = old
			return old
		end, 600)
	end)
	if not rally then
		return
	end
	local parts = {}
	for k, p in rally.parts do
		table.insert(parts, { uid = tonumber(k), troops = p.troops })
	end
	local fo = fortById(rally.fid)
	local cur = forts[rally.fid]
	local target = fo and fo.name or "?"
	if cur and cur.tag == tag then
		-- o Forte já é da aliança: ninguém luta, todos voltam
		for _, p in parts do
			ctx.Kingdom.send(p.uid, { kind = "rallyResult", rid = rid, win = true, target = target, left = p.troops, wounded = {} }, ctx.deliverLocal)
		end
		return
	end
	local def, _ = garrisonOf(rally.fid)
	local _, leaderSess = ctx.sessionByUid(rally.leader)
	local leaderHero = leaderSess and G.heroData(leaderSess.s, rally.hero) or nil
	local res = G.rallyResolve(parts, def, { def = (fo and fo.lvl or 5) * 0.03 + (cur and 0.1 or 0) }, leaderHero, {})
	if res.win then
		local garrison = {}
		for k, n in G.fortTroops(fo) do
			garrison[k] = math.floor(n * Data.RALLY_GARRISON)
		end
		A.fortTaken(rally.fid, tag, garrison, rally.leaderName)
		notify(tag, "doc")
	elseif cur then
		-- a guarnição perdeu tropas na defesa
		cur.garrison = res.defLeft
	end
	for _, p in parts do
		local per = res.per[tostring(p.uid)] or { left = {}, wounded = {} }
		ctx.Kingdom.send(p.uid, { kind = "rallyResult", rid = rid, win = res.win, target = target, left = per.left, wounded = per.wounded, gems = res.win and 20 * (fo and fo.lvl or 1) or 0 }, ctx.deliverLocal)
	end
	if leaderSess then
		G.emit(leaderSess.s, (res.win and "Seu ataque em grupo tomou " or "Seu ataque em grupo falhou contra ") .. target, res.win and "good" or "bad")
	end
end

OPS.rallyStart = function(player, sess, args)
	local s = sess.s
	if not G.realAlly(s) then
		return "Entre em uma aliança de jogadores"
	end
	local fo = type(args.fid) == "string" and fortById(args.fid)
	if not fo then
		return "Escolha um Forte ou a Capital"
	end
	if forts[fo.id] and forts[fo.id].tag == s.alliance then
		return "Este alvo já é da sua aliança"
	end
	local troops = G.cleanTroops(args.troops)
	if not troops or type(args.hero) ~= "string" then
		return "Inválido"
	end
	local rid = HttpService:GenerateGUID(false)
	local launchAt = os.time() + Data.RALLY_WAIT
	local err = G.rallyJoin(s, rid, args.hero, troops, G.now() + Data.RALLY_WAIT + 300)
	if err then
		return err
	end
	local rec = {
		rid = rid, leader = sess.uid, leaderName = s.name, hero = args.hero, fid = fo.id, target = fo.name, launch = launchAt,
		parts = { [tostring(sess.uid)] = { name = s.name, troops = troops } },
	}
	local m = sortedMap("rally_" .. s.alliance)
	msCall(function()
		return m:SetAsync(rid, rec, 1800)
	end)
	local tag = s.alliance
	task.delay(Data.RALLY_WAIT, function()
		local ok, e = pcall(launch, tag, rid)
		if not ok then
			warn("[7x] ataque em grupo: " .. tostring(e))
		end
	end)
	notify(tag, "rally")
	G.emit(s, "Ataque em grupo contra " .. fo.name .. " parte em " .. Data.RALLY_WAIT .. " s. Chame a aliança!", "good")
	return nil
end

OPS.rallyJoin = function(player, sess, args)
	local s = sess.s
	if not G.realAlly(s) or type(args.rid) ~= "string" or type(args.hero) ~= "string" then
		return "Inválido"
	end
	local troops = G.cleanTroops(args.troops)
	if not troops then
		return "Inválido"
	end
	local m = sortedMap("rally_" .. s.alliance)
	local rec = msCall(function()
		return m:GetAsync(args.rid)
	end)
	if type(rec) ~= "table" or rec.done or rec.launch <= os.time() then
		return "Este ataque já partiu"
	end
	local err = G.rallyJoin(s, args.rid, args.hero, troops, G.now() + (rec.launch - os.time()) + 300)
	if err then
		return err
	end
	local joined = false
	msCall(function()
		return m:UpdateAsync(args.rid, function(old)
			if type(old) ~= "table" or old.done then
				return nil
			end
			old.parts[tostring(sess.uid)] = { name = s.name, troops = troops }
			joined = true
			return old
		end, 1800)
	end)
	if not joined then
		-- não deu tempo: devolve as tropas
		local r = s.rallies[args.rid]
		if r then
			for k, n in r.troops do
				s.troops[k] = (s.troops[k] or 0) + n
			end
			s.rallies[args.rid] = nil
		end
		return "Este ataque já partiu"
	end
	notify(s.alliance, "rally")
	return nil
end

-- chamado pelo RemoteFunction "Ally"
function A.handle(player, sess, op: string, args)
	local f = OPS[op]
	if not f then
		return "Inválido", nil
	end
	if type(args) ~= "table" then
		args = {}
	end
	G.tick(sess.s)
	-- portões por QG (Gates.luau): criar/entrar numa aliança no QG 5, reunião contra Forte no QG 9
	local gate = G.allyOpGate and G.allyOpGate(sess.s, op)
	if gate then
		return gate, nil
	end
	local ok, err, res = pcall(f, player, sess, args)
	if not ok then
		return tostring(err), nil
	end
	if type(err) == "table" then
		return nil, err -- operações de leitura devolvem dados
	end
	sess.dirty = true
	ctx.push(player, true)
	return err, res
end

-- atualiza o poder do membro no documento (de vez em quando)
function A.touch(sess)
	local s = sess.s
	if not G.realAlly(s) then
		return
	end
	local d = getDoc(s.alliance)
	if not d then
		return
	end
	local m = d.members[tostring(sess.uid)]
	if not m then
		G.setAlliance(s, false)
		return
	end
	G.setAllyTech(s, d.tech)
	local p = G.power(s)
	if math.abs((m.power or 0) - p) > math.max(500, p * 0.05) or m.name ~= s.name then
		pcall(function()
			local nd = dsUpdate(docKey(s.alliance), function(old)
				if not old or not old.members[tostring(sess.uid)] then
					return nil
				end
				old.members[tostring(sess.uid)].power = p
				old.members[tostring(sess.uid)].name = s.name
				return old
			end)
			if nd then
				setCache(s.alliance, nd)
				updateIndex(nd)
			end
		end)
	end
end

function A.init(c)
	ctx = c
	-- expulso por um oficial (em qualquer servidor)
	G.inboxHandlers.kicked = function(s, ev)
		if s.alliance == ev.tag then
			G.setAlliance(s, false)
			G.setForts(s, {})
			G.emit(s, "Você foi removido da aliança [" .. tostring(ev.tag) .. "].", "bad")
		end
	end
	c.Kingdom.subscribe("ally", function(data)
		if type(data) == "table" and data.tag == "*" then
			-- Chat do Reino vindo de outro servidor (o daqui já foi entregue)
			if data.kind == "kchat" and type(data.msg) == "table" and type(data.msg.id) == "string" and not seen(data.msg.id) then
				task.spawn(deliverK, data.msg)
			end
		elseif type(data) == "table" and type(data.tag) == "string" then
			docCache[data.tag] = nil
			c.notifyLocal(data.tag, data.kind)
		end
	end)
	c.Kingdom.subscribe("forts", function()
		task.spawn(function()
			loadForts(true)
			applyForts()
		end)
	end)
	task.spawn(function()
		while true do
			loadForts()
			applyForts()
			task.wait(60)
		end
	end)
end
function A.forts()
	return forts
end
-- cargo de um membro e o tamanho da aliança (para as bandeiras)
function A.memberInfo(tag: string, uid: number): (any, number)
	local d = getDoc(tag, true)
	if not d then
		return nil, 0
	end
	local n = 0
	for _ in d.members do
		n += 1
	end
	return d.members[tostring(uid)], n
end
-- quem domina a Capital Central: aliança e líder (o Marechal do Reino)
function A.capital()
	loadForts()
	local f = forts and forts.capital
	if type(f) ~= "table" or type(f.tag) ~= "string" then
		return nil
	end
	local d = getDoc(f.tag)
	if not d or not d.leader then
		return nil
	end
	local m = d.members[tostring(d.leader)]
	return { tag = f.tag, uid = d.leader, name = m and m.name or "?" }
end

return A
