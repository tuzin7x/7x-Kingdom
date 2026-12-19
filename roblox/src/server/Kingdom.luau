-- 7x Kingdom — reino compartilhado entre todos os servidores:
--  • cartão público de cada jogador (o que os outros veem e atacam);
--  • ranking global de poder (OrderedDataStore);
--  • lista de jogadores ativos para colocar bases rivais no mapa;
--  • caixa de entrada entre servidores (DataStore + MessagingService):
--    ataques sofridos, cartas, ajudas e presentes chegam mesmo com o jogador em outro servidor.
-- Tudo em pcall: sem acesso à API (Studio), o jogo continua com os jogadores do próprio servidor.
local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")
local UserService = game:GetService("UserService")

local Kingdom = {}
Kingdom.onPing = nil :: ((number) -> ())? -- alguém mandou algo para este jogador
Kingdom.onBroadcast = nil :: ((string, any) -> ())? -- mensagens de outros servidores (aliança, ataque em grupo…)

local INBOX_MAX = 50
local CARD_TTL = 120 -- segundos que um cartão lido fica em cache
local RANK_EVERY = 60
local ACTIVE_EVERY = 120

local cardsDS, inboxDS, powerODS, activeODS
local ok = pcall(function()
	cardsDS = DataStoreService:GetDataStore("7x_cards_v1")
	inboxDS = DataStoreService:GetDataStore("7x_inbox_v1")
	powerODS = DataStoreService:GetOrderedDataStore("7x_power_v1")
	activeODS = DataStoreService:GetOrderedDataStore("7x_active_v1")
end)
Kingdom.available = ok and cardsDS ~= nil

local localCards: { [number]: any } = {} -- jogadores deste servidor (sempre frescos)
local cardCache: { [number]: { card: any, at: number } } = {}
local rank = { list = {}, at = -999 }
local evRank = { wk = -1, list = {}, at = -999 }
local arRank = { wk = -1, list = {}, at = -999 } -- ranking semanal da Arena
local bsRank = { d = -1, list = {}, total = 0, at = -999 } -- dano no Trem Blindado do dia
local evPos: { [number]: { [number]: number } } = {} -- semana -> uid -> posição final (para o prêmio)
local active = { uids = {} :: { number }, at = -999 }
local names: { [number]: string } = {}

local function warnOnce(msg: string)
	if not Kingdom._warned then
		Kingdom._warned = true
		warn("[7x] Reino: " .. msg)
	end
end

-- ---------- cartões ----------
function Kingdom.setLocal(uid: number, card)
	localCards[uid] = card
	names[uid] = card.name
end
function Kingdom.removeLocal(uid: number)
	localCards[uid] = nil
end

-- salva o cartão público e as posições nos rankings (chamado junto com o save)
function Kingdom.publish(uid: number, card)
	Kingdom.setLocal(uid, card)
	if not Kingdom.available then
		return
	end
	local okc, err = pcall(function()
		cardsDS:SetAsync(tostring(uid), card)
		powerODS:SetAsync(tostring(uid), math.floor(card.power))
		activeODS:SetAsync(tostring(uid), math.floor(os.time() / 60))
		if type(card.ev) == "table" and card.ev.pts > 0 then
			DataStoreService:GetOrderedDataStore("7x_ev_" .. card.ev.wk):SetAsync(tostring(uid), math.floor(card.ev.pts))
		end
		if type(card.bs) == "table" and type(card.bs.d) == "number" and type(card.bs.v) == "number" and card.bs.v > 0 then
			DataStoreService:GetOrderedDataStore("7x_bs_" .. card.bs.d):SetAsync(tostring(uid), math.floor(card.bs.v))
		end
		if type(card.ar) == "table" and type(card.ar.wk) == "number" and card.ar.wk >= 0 then
			DataStoreService:GetOrderedDataStore("7x_ar_" .. card.ar.wk):SetAsync(tostring(uid), math.floor(card.ar.pts))
		end
	end)
	if not okc then
		warnOnce(tostring(err))
	end
end

local function getCard(uid: number)
	if localCards[uid] then
		return localCards[uid]
	end
	local c = cardCache[uid]
	if c and os.clock() - c.at < CARD_TTL then
		return c.card
	end
	if not Kingdom.available then
		return nil
	end
	local okg, res = pcall(function()
		return cardsDS:GetAsync(tostring(uid))
	end)
	if okg and type(res) == "table" then
		cardCache[uid] = { card = res, at = os.clock() }
		names[uid] = res.name
		return res
	end
	cardCache[uid] = { card = c and c.card or nil, at = os.clock() }
	return c and c.card or nil
end
Kingdom.getCard = getCard

-- ---------- ranking ----------
local function refreshRank()
	if not Kingdom.available or os.clock() - rank.at < RANK_EVERY then
		return
	end
	rank.at = os.clock()
	local okr, err = pcall(function()
		local page = powerODS:GetSortedAsync(false, 100):GetCurrentPage()
		local list, missing = {}, {}
		for _, e in page do
			local uid = tonumber(e.key)
			if uid then
				table.insert(list, { uid = uid, power = e.value })
				if not names[uid] then
					table.insert(missing, uid)
				end
			end
		end
		if #missing > 0 then
			local okn, infos = pcall(function()
				return UserService:GetUserInfosByUserIdsAsync(missing)
			end)
			if okn then
				for _, info in infos do
					names[info.Id] = info.DisplayName
				end
			end
		end
		for _, e in list do
			e.name = names[e.uid] or ("Comandante " .. e.uid)
			local c = localCards[e.uid] or (cardCache[e.uid] and cardCache[e.uid].card)
			e.tag = c and c.tag or ""
		end
		rank.list = list
	end)
	if not okr then
		warnOnce(tostring(err))
	end
end

-- ranking como o cliente vê (lista + sua posição)
function Kingdom.rankFor(uid: number)
	local list = rank.list
	if #list == 0 then
		-- sem DataStore: ranking só com quem está neste servidor
		list = {}
		for u, c in localCards do
			table.insert(list, { uid = u, name = c.name, power = c.power, tag = c.tag })
		end
		table.sort(list, function(a, b)
			return a.power > b.power
		end)
	end
	local me = false
	for i, e in list do
		if e.uid == uid then
			me = i
		end
	end
	return { list = list, me = me }
end

-- ---------- ranking do evento semanal ----------
local function fillNames(list)
	local missing = {}
	for _, e in list do
		if not names[e.uid] then
			table.insert(missing, e.uid)
		end
	end
	if #missing > 0 then
		local okn, infos = pcall(function()
			return UserService:GetUserInfosByUserIdsAsync(missing)
		end)
		if okn then
			for _, info in infos do
				names[info.Id] = info.DisplayName
			end
		end
	end
	for _, e in list do
		e.name = names[e.uid] or ("Comandante " .. e.uid)
	end
end
local function topOfWeek(wk: number, prefix: string?): { any }
	local list = {}
	local page = DataStoreService:GetOrderedDataStore((prefix or "7x_ev_") .. wk):GetSortedAsync(false, 100):GetCurrentPage()
	for _, e in page do
		local uid = tonumber(e.key)
		if uid then
			table.insert(list, { uid = uid, pts = e.value })
		end
	end
	return list
end
local function refreshEvRank(wk: number)
	if not Kingdom.available or (evRank.wk == wk and os.clock() - evRank.at < RANK_EVERY) then
		return
	end
	evRank.at = os.clock()
	local oke, err = pcall(function()
		local list = topOfWeek(wk)
		fillNames(list)
		evRank.wk, evRank.list = wk, list
	end)
	if not oke then
		warnOnce(tostring(err))
	end
end
function Kingdom.evRankFor(uid: number, wk: number)
	local list = evRank.wk == wk and evRank.list or {}
	if #list == 0 then
		list = {}
		for u, c in localCards do
			if type(c.ev) == "table" and c.ev.wk == wk and c.ev.pts > 0 then
				table.insert(list, { uid = u, name = c.name, pts = c.ev.pts })
			end
		end
		table.sort(list, function(a, b)
			return a.pts > b.pts
		end)
	end
	local me = false
	for i, e in list do
		if e.uid == uid then
			me = i
		end
	end
	return { wk = wk, list = list, me = me }
end
-- posição final de um jogador numa semana que já acabou: (true, pos|nil) ou (false) se o DataStore falhou
function Kingdom.evPosition(uid: number, wk: number): (boolean, number?)
	if not Kingdom.available then
		return true, nil
	end
	if not evPos[wk] then
		local oke, list = pcall(topOfWeek, wk, "7x_ev_")
		if not oke then
			warnOnce(tostring(list))
			return false
		end
		local m = {}
		for i, e in list do
			m[e.uid] = i
		end
		evPos[wk] = m
	end
	return true, evPos[wk][uid]
end

-- ---------- Arena: ranking semanal e adversários reais ----------
local function refreshArRank(wk: number)
	if not Kingdom.available or (arRank.wk == wk and os.clock() - arRank.at < RANK_EVERY) then
		return
	end
	arRank.at = os.clock()
	local oka, err = pcall(function()
		local list = topOfWeek(wk, "7x_ar_")
		fillNames(list)
		arRank.wk, arRank.list = wk, list
	end)
	if not oka then
		warnOnce(tostring(err))
		return
	end
	-- traz os cartões dos primeiros colocados: viram adversários reais na Arena
	for i, e in arRank.list do
		if i > 24 then
			break
		end
		getCard(e.uid)
	end
end
function Kingdom.arRankFor(uid: number, wk: number)
	local list = arRank.wk == wk and arRank.list or {}
	if #list == 0 then
		list = {}
		for u, c in localCards do
			if type(c.ar) == "table" and c.ar.wk == wk then
				table.insert(list, { uid = u, name = c.name, pts = c.ar.pts })
			end
		end
		table.sort(list, function(a, b)
			return a.pts > b.pts
		end)
	end
	local me = false
	for i, e in list do
		if e.uid == uid then
			me = i
		end
	end
	local top = {}
	for i = 1, math.min(#list, 20) do
		top[i] = list[i]
	end
	return { wk = wk, list = top, me = me }
end
-- cartões com defesa de Arena que este servidor já conhece (não espera o DataStore)
function Kingdom.arenaPool(uid: number)
	local out, seen = {}, {}
	for u, c in localCards do
		if u ~= uid and type(c.ar) == "table" then
			table.insert(out, c)
			seen[u] = true
		end
	end
	for u, e in cardCache do
		local c = e.card
		if u ~= uid and not seen[u] and type(c) == "table" and type(c.ar) == "table" then
			table.insert(out, c)
		end
	end
	return out
end

-- ---------- Trem Blindado: ranking do dia e dano somado do reino ----------
local function refreshBsRank(d: number)
	if not Kingdom.available or (bsRank.d == d and os.clock() - bsRank.at < RANK_EVERY) then
		return
	end
	bsRank.at = os.clock()
	local okb, err = pcall(function()
		local list = topOfWeek(d, "7x_bs_")
		fillNames(list)
		local total = 0
		for _, e in list do
			total += e.pts
		end
		bsRank.d, bsRank.list, bsRank.total = d, list, total
	end)
	if not okb then
		warnOnce(tostring(err))
	end
end
-- ranking do dia; sem DataStore, usa os jogadores deste servidor
local function bsList(d: number): ({ any }, number)
	if bsRank.d == d and #bsRank.list > 0 then
		return bsRank.list, bsRank.total
	end
	local list, total = {}, 0
	for u, c in localCards do
		if type(c.bs) == "table" and c.bs.d == d and type(c.bs.v) == "number" and c.bs.v > 0 then
			table.insert(list, { uid = u, name = c.name, pts = c.bs.v })
			total += c.bs.v
		end
	end
	table.sort(list, function(a, b)
		return a.pts > b.pts
	end)
	return list, total
end
function Kingdom.bsRankFor(uid: number, d: number)
	local list, total = bsList(d)
	local me = false
	for i, e in list do
		if e.uid == uid then
			me = i
		end
	end
	local top = {}
	for i = 1, math.min(#list, 20) do
		top[i] = list[i]
	end
	return { d = d, list = top, me = me, total = total }
end
function Kingdom.bsTotal(d: number): number
	local _, total = bsList(d)
	return total
end

-- ---------- bases rivais ----------
local function refreshActive()
	if not Kingdom.available or os.clock() - active.at < ACTIVE_EVERY then
		return
	end
	active.at = os.clock()
	local oka, err = pcall(function()
		local page = activeODS:GetSortedAsync(false, 40):GetCurrentPage()
		local uids = {}
		for _, e in page do
			local u = tonumber(e.key)
			if u then
				table.insert(uids, u)
			end
		end
		active.uids = uids
	end)
	if not oka then
		warnOnce(tostring(err))
	end
end

-- cartões de outros jogadores para pôr no mapa deste jogador
function Kingdom.rivalsFor(uid: number)
	local out, seen = {}, {}
	for u, c in localCards do
		if u ~= uid then
			table.insert(out, c)
			seen[u] = true
		end
	end
	for _, u in active.uids do
		if u ~= uid and not seen[u] then
			local c = getCard(u)
			if c then
				table.insert(out, c)
				seen[u] = true
			end
		end
	end
	return out
end

-- ---------- caixa de entrada entre servidores ----------
-- entrega um evento para outro jogador: direto, se ele estiver aqui; senão, no DataStore + aviso
function Kingdom.send(toUid: number, ev, deliverLocal: (number, any) -> boolean)
	if deliverLocal(toUid, ev) then
		return true
	end
	if not Kingdom.available then
		return false
	end
	local okw, err = pcall(function()
		inboxDS:UpdateAsync(tostring(toUid), function(old)
			old = type(old) == "table" and old or {}
			table.insert(old, ev)
			while #old > INBOX_MAX do
				table.remove(old, 1)
			end
			return old
		end)
	end)
	if not okw then
		warnOnce(tostring(err))
		return false
	end
	pcall(function()
		MessagingService:PublishAsync("7x_inbox", { to = toUid })
	end)
	return true
end

-- retira tudo o que chegou para este jogador (retorna a lista de eventos)
function Kingdom.drain(uid: number)
	if not Kingdom.available then
		return {}
	end
	local got = {}
	local okd, err = pcall(function()
		inboxDS:UpdateAsync(tostring(uid), function(old)
			if type(old) ~= "table" or #old == 0 then
				return nil -- nada para retirar: não grava
			end
			got = old
			return {}
		end)
	end)
	if not okd then
		warnOnce(tostring(err))
	end
	return got
end

-- mensagem para todos os servidores (tópico livre)
function Kingdom.broadcast(topic: string, data)
	pcall(function()
		MessagingService:PublishAsync("7x_" .. topic, data)
	end)
end
function Kingdom.subscribe(topic: string, fn: (any) -> ())
	pcall(function()
		MessagingService:SubscribeAsync("7x_" .. topic, function(msg)
			fn(msg.Data)
		end)
	end)
end

Kingdom.subscribe("inbox", function(data)
	if type(data) == "table" and type(data.to) == "number" and Kingdom.onPing then
		Kingdom.onPing(data.to)
	end
end)

-- manutenção periódica (chamada pelo laço do servidor)
function Kingdom.step(wk: number?, arWk: number?, bsDay: number?)
	task.spawn(refreshRank)
	if wk then
		task.spawn(refreshEvRank, wk)
	end
	if arWk then
		task.spawn(refreshArRank, arWk)
	end
	if bsDay then
		task.spawn(refreshBsRank, bsDay)
	end
	task.spawn(refreshActive)
end

return Kingdom
