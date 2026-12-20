-- 7x Kingdom — servidor. É a autoridade do jogo:
--  • guarda o estado de cada jogador (DataStore) e roda o tempo (G.tick);
--  • recebe pedidos de ação do cliente e VALIDA tudo em Game.luau;
--  • entrega compras com Robux pelo ProcessReceipt (idempotente pelo PurchaseId).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local Products = require(Shared:WaitForChild("Products"))
local Store = require(script.Parent:WaitForChild("Store"))
local Kingdom = require(script.Parent:WaitForChild("Kingdom"))
local Badges = require(script.Parent:WaitForChild("Badges"))
local Titles = require(script.Parent:WaitForChild("Titles"))
local Flags = require(script.Parent:WaitForChild("Flags"))
local NationWar = require(script.Parent:WaitForChild("NationWar"))
local Monument = require(script.Parent:WaitForChild("Monument"))
local Alliance = require(script.Parent:WaitForChild("Alliance"))
local Chronicle = require(script.Parent:WaitForChild("Chronicle"))
local Zeppelin = require(script.Parent:WaitForChild("Zeppelin"))
local Models3D = require(script.Parent:WaitForChild("Models3D"))
local StateSync = require(Shared:WaitForChild("StateSync"))
task.spawn(Models3D.load)
task.spawn(Chronicle.init)

G.now = function()
	return workspace:GetServerTimeNow()
end

-- ---------- Remotes ----------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local ActionRF = Instance.new("RemoteFunction")
ActionRF.Name = "Action"
ActionRF.Parent = remotes
local BuyRF = Instance.new("RemoteFunction")
BuyRF.Name = "Buy"
BuyRF.Parent = remotes
local StateRE = Instance.new("RemoteEvent")
StateRE.Name = "State"
StateRE.Parent = remotes
local AllyRF = Instance.new("RemoteFunction")
AllyRF.Name = "Ally"
AllyRF.Parent = remotes
local AllyRE = Instance.new("RemoteEvent")
AllyRE.Name = "AllyEv"
AllyRE.Parent = remotes
remotes.Parent = ReplicatedStorage

-- ---------- Sessões ----------
type Session = { s: any, dirty: boolean, lastSave: number, sentWorld: number, sentWorldAt: number, calls: number, callsAt: number, ready: boolean, lastSync: number, uid: number, sentBox: string?, sentSig: { [string]: string }?, chronBase: { [string]: number } }
local sessions: { [Player]: Session } = {}

local function sessionByUid(uid: number): (Player?, Session?)
	for p, sess in sessions do
		if sess.uid == uid and sess.ready then
			return p, sess
		end
	end
	return nil, nil
end

-- relatórios e correio são grandes: só vão quando mudam (o cliente guarda a última cópia)
local function boxSig(s): string
	local parts = { #s.reports, s.reports[1] and s.reports[1].id or 0, s.unread or 0, #s.mail }
	for _, m in s.mail do
		table.insert(parts, m.id .. (m.read and "r" or "") .. (m.claimed and "c" or ""))
	end
	return table.concat(parts, ",")
end
local function snapshot(sess: Session, withWorld: boolean)
	local s = sess.s
	local out = {}
	local sig = boxSig(s)
	local sendBox = withWorld or sig ~= sess.sentBox
	sess.sentBox = sig
	for k, v in s do
		if k ~= "receipts" and k ~= "_ev" and k ~= "_out" and k ~= "_rid" and k ~= "_mines" and k ~= "_memo" and k ~= "_spy" and k ~= "_safe" and k ~= "_sea" and k ~= "_navy" and k ~= "_sudo" and k ~= "_mosaic" and k ~= "world" and (sendBox or (k ~= "reports" and k ~= "mail")) then
			out[k] = v
		end
	end
	out.world = { seed = s.world.seed, home = s.world.home }
	if withWorld then
		out.world.objs = s.world.objs
		out.rank = Kingdom.rankFor(sess.uid)
		out.evRank = Kingdom.evRankFor(sess.uid, G.weekNum())
		out.arRank = Kingdom.arRankFor(sess.uid, G.arenaWeek())
		out.bsRank = Kingdom.bsRankFor(sess.uid, G.dayNum())
	end
	out.serverTime = workspace:GetServerTimeNow()
	out.studio = RunService:IsStudio()
	out.saving = Store.available
	-- só as chaves que mudaram vão a cada segundo; o retrato inteiro vai junto com o mapa
	local sent = sess.sentSig or {}
	sess.sentSig = sent
	return StateSync.pack(out, sent, withWorld)
end

local function push(player: Player, force: boolean?)
	local sess = sessions[player]
	if not sess or not sess.ready then
		return
	end
	local s = sess.s
	local now = os.clock()
	local wv = s.worldVer or 0
	local withWorld = force or wv ~= sess.sentWorld or now - sess.sentWorldAt > 8
	if withWorld then
		sess.sentWorld = wv
		sess.sentWorldAt = now
	end
	-- adversários da Arena gerados aqui (com jogadores reais), antes do cliente vê-los
	if s.arena then
		s._arenaPool = Kingdom.arenaPool(sess.uid)
		pcall(G.arenaOpps, s)
		s._arenaPool = nil
	end
	local ev = s._ev
	s._ev = nil
	StateRE:FireClient(player, snapshot(sess, withWorld), ev)
end

-- conta nova que entrou pelo convite de um amigo: castelo ao lado do dele e convite da aliança.
-- A posição e a sigla vêm do cartão público do amigo (servidor), nunca do cliente; o convite da
-- aliança só vale se os dois forem amigos no Roblox.
local function joinViaFriend(player: Player, s)
	local jd = player:GetJoinData()
	local fuid = type(jd) == "table" and tonumber(jd.ReferredByPlayerId) or nil
	if (not fuid or fuid <= 0) and type(jd) == "table" and type(jd.LaunchData) == "string" then
		fuid = tonumber(string.match(jd.LaunchData, "^amigo:(%d+)$"))
	end
	if not fuid or fuid <= 0 or fuid == player.UserId then
		return
	end
	local card = Kingdom.getCard(fuid)
	if type(card) ~= "table" then
		return
	end
	local okf, friends = pcall(function()
		return player:IsFriendsWithAsync(fuid)
	end)
	G.joinFriend(s, { uid = fuid, name = card.name, x = card.x, y = card.y, tag = (okf and friends) and card.tag or nil })
	if s.friend then
		task.spawn(Kingdom.send, fuid, { kind = "friendJoined", from = player.UserId, fromName = player.DisplayName }, Kingdom.deliverLocal)
	end
end

local function onJoin(player: Player)
	local data, err = Store.load(player.UserId)
	if err then
		player:Kick(err)
		return
	end
	if not player.Parent then
		return -- saiu enquanto carregava
	end
	local s
	local isNew = not (data and data.world)
	if data and data.world then
		data.uid = player.UserId
		s = G.migrate(data)
	else
		s = G.newState(player.DisplayName, player.UserId)
	end
	s.name = player.DisplayName
	s.uid = player.UserId
	if isNew then
		pcall(joinViaFriend, player, s)
	end
	G.tick(s) -- produção e filas do tempo offline (até 8 h)
	-- o que chegou enquanto estava fora (ataques, cartas, ajudas)
	for _, ev in Kingdom.drain(player.UserId) do
		pcall(G.applyInbox, s, ev)
	end
	Kingdom.setLocal(player.UserId, G.card(s))
	G.setRivals(s, Kingdom.rivalsFor(player.UserId))
	G.setForts(s, Alliance.forts())
	local chronBase = {}
	G.chronDelta(s, chronBase)
	s._chron = Chronicle.view()
	sessions[player] = { s = s, dirty = true, lastSave = os.clock(), sentWorld = -1, sentWorldAt = 0, calls = 0, callsAt = os.clock(), ready = true, lastSync = os.clock(), uid = player.UserId, chronBase = chronBase }
	pcall(Badges.leaderstats, player, s)
	pcall(G.setTitles, s, Titles.view())
	pcall(G.setFlags, s, Flags.view())
	NationWar.apply(s)
	Monument.apply(s)
	if not Store.available then
		G.emit(s, "Modo de teste: o progresso não está sendo salvo (DataStore desligado no Studio).", "bad")
	end
	push(player, true)
end

local function onLeave(player: Player)
	local sess = sessions[player]
	sessions[player] = nil
	if sess and sess.ready then
		G.tick(sess.s)
		pcall(Chronicle.track, sess.s, sess.chronBase)
		pcall(NationWar.collect, sess.s)
		pcall(Monument.collect, sess.s)
		Store.save(player.UserId, sess.s, true)
		Kingdom.publish(player.UserId, G.card(sess.s))
		Kingdom.removeLocal(player.UserId)
	end
end

Players.PlayerAdded:Connect(function(p)
	task.spawn(onJoin, p)
end)
for _, p in Players:GetPlayers() do
	task.spawn(onJoin, p)
end
Players.PlayerRemoving:Connect(onLeave)
game:BindToClose(function()
	local threads = {}
	table.insert(threads, task.spawn(Chronicle.flush))
	table.insert(threads, task.spawn(NationWar.flush))
	table.insert(threads, task.spawn(Monument.flush))
	for p, sess in sessions do
		table.insert(threads, task.spawn(function()
			G.tick(sess.s)
			Store.save(p.UserId, sess.s, true)
		end))
	end
	task.wait(if RunService:IsStudio() then 1 else 5)
end)

local ownerCache: { [number]: boolean } = {}
-- dono do jogo: no Studio, o criador (conta) ou o dono do grupo (cargo 255)
local function isOwner(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	if ownerCache[player.UserId] ~= nil then
		return ownerCache[player.UserId]
	end
	local ok, yes = pcall(function()
		local info = game:GetService("GroupService"):GetGroupInfoAsync(game.CreatorId)
		return info and info.Owner and info.Owner.Id == player.UserId
	end)
	if ok then
		ownerCache[player.UserId] = yes == true
	end
	return ok and yes == true
end

-- ---------- Ações do cliente ----------
ActionRF.OnServerInvoke = function(player: Player, name: any, args: any)
	local sess = sessions[player]
	if not sess or not sess.ready then
		return "Carregando…", nil
	end
	-- limite de pedidos (anti-spam): 20 por segundo
	local t = os.clock()
	if t - sess.callsAt > 1 then
		sess.calls, sess.callsAt = 0, t
	end
	sess.calls += 1
	if sess.calls > 20 then
		return "Calma, comandante!", nil
	end
	if type(name) ~= "string" then
		return "Inválido", nil
	end
	-- Painel do Dono: só no Studio ou para o criador do jogo (conferido aqui, nunca no cliente)
	if name == "dev" then
		if not isOwner(player) then
			return "Só o dono do jogo pode usar isso", nil
		end
		G.tick(sess.s)
		local err = G.devApply(sess.s, type(args) == "table" and args.op or nil)
		sess.dirty = true
		push(player, true)
		return err, nil
	end
	sess.s._arenaPool = Kingdom.arenaPool(sess.uid)
	sess.s._bossTotal = Kingdom.bsTotal(G.dayNum())
	local ok, err, res = pcall(G.act, sess.s, name, args)
	sess.s._arenaPool = nil
	sess.s._bossTotal = nil
	if not ok then
		warn("[7x] erro na ação " .. name .. ": " .. tostring(err))
		return "Erro inesperado", nil
	end
	sess.dirty = true
	if name == "askHelp" and not err and type(args) == "table" then
		task.spawn(Alliance.postHelp, sess, args.kind, args.i)
	end
	push(player)
	return err, res
end

-- ---------- Alianças de jogadores ----------
AllyRF.OnServerInvoke = function(player: Player, op: any, args: any)
	local sess = sessions[player]
	if not sess or not sess.ready then
		return "Carregando…", nil
	end
	local t = os.clock()
	if t - sess.callsAt > 1 then
		sess.calls, sess.callsAt = 0, t
	end
	sess.calls += 1
	if sess.calls > 20 or type(op) ~= "string" then
		return "Calma, comandante!", nil
	end
	return Alliance.handle(player, sess, op, args)
end

-- ---------- Compras com Robux ----------
-- 1) o cliente pede para comprar → validamos → abrimos a janela oficial do Roblox
BuyRF.OnServerInvoke = function(player: Player, key: any)
	local sess = sessions[player]
	if not sess or not sess.ready or type(key) ~= "string" then
		return "Inválido"
	end
	-- uma janela de compra por vez (evita pedidos repetidos)
	local t = os.clock()
	if t - (sess.buyAt or 0) < 1 then
		return "Aguarde um instante"
	end
	sess.buyAt = t
	G.tick(sess.s)
	local err = G.canBuy(sess.s, key)
	if err then
		return err
	end
	local id = Products.idFor(key)
	if id == 0 then
		if RunService:IsStudio() then
			-- MODO DE TESTE: só no Studio, sem cobrança
			G.grantProduct(sess.s, key, "studio-test-" .. key .. "-" .. tostring(os.clock()))
			sess.dirty = true
			push(player, true)
			return nil, "teste"
		end
		return "Este produto ainda não foi configurado pelo criador do jogo."
	end
	MarketplaceService:PromptProductPurchase(player, id)
	return nil, "janela"
end

-- 2) o Roblox confirma o pagamento → entregamos e SALVAMOS antes de confirmar
MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local sess = player and sessions[player]
	if not sess then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local key = Products.keyForId(info.ProductId)
	if not key then
		warn("[7x] ProductId sem item no catálogo: " .. tostring(info.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	G.tick(sess.s)
	G.grantProduct(sess.s, key, info.PurchaseId)
	if not Store.save(info.PlayerId, sess.s, false) then
		-- o recibo já está anotado no estado: na próxima tentativa só salvamos de novo
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	sess.dirty = false
	sess.lastSave = os.clock()
	push(player, true)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- ---------- Reino compartilhado ----------
-- entrega direta quando o destinatário está neste servidor
local function deliverLocal(uid: number, ev): boolean
	local p, sess = sessionByUid(uid)
	if not p or not sess then
		return false
	end
	pcall(G.tick, sess.s)
	local okA, err = pcall(G.applyInbox, sess.s, ev)
	if not okA then
		warn("[7x] evento recebido com erro: " .. tostring(err))
	end
	sess.dirty = true
	push(p, true)
	return true
end
Kingdom.deliverLocal = deliverLocal
-- eventos que o jogador gerou para outros (ataques PvP…)
local function flushOut(sess: Session)
	local out = sess.s._out
	if out and #out > 0 then
		sess.s._out = nil
		for _, ev in out do
			if ev.kind == "fortTaken" and ev.tag == sess.s.alliance then
				task.spawn(Alliance.fortTaken, ev.fid, ev.tag, ev.garrison, ev.by)
			elseif ev.kind == "announce" and type(ev.text) == "string" then
				task.spawn(Alliance.announce, ev.text)
			elseif ev.kind == "allyGift" and ev.tag == sess.s.alliance then
				task.spawn(Alliance.giftAll, ev.tag, ev.tier, sess.uid)
			elseif type(ev.to) == "number" then
				task.spawn(Kingdom.send, ev.to, ev, deliverLocal)
			end
		end
	end
end
local function drainFor(player: Player, sess: Session)
	local evs = Kingdom.drain(sess.uid)
	if #evs > 0 and sessions[player] == sess then
		for _, ev in evs do
			pcall(G.applyInbox, sess.s, ev)
		end
		sess.dirty = true
		push(player, true)
	end
end
Kingdom.onPing = function(uid: number)
	local p, sess = sessionByUid(uid)
	if p and sess then
		task.spawn(drainFor, p, sess)
	end
end
-- a cada 30 s: cartão atualizado, bases rivais no mapa e caixa de entrada
-- prêmio do ranking do evento da semana passada (10 min depois da virada, para os últimos pontos chegarem)
local function payEvent(sess: Session)
	local last = sess.s.event and sess.s.event.last
	if not last or last.paid or os.time() < (last.wk + 1) * 604800 - 3 * 86400 + 600 then
		return
	end
	local okp, pos = Kingdom.evPosition(sess.uid, last.wk)
	if not okp or sess.s.event.last ~= last then
		return
	end
	last.paid = true
	local ev = G.eventOf(last.wk)
	local rew = pos and G.eventRankRew(pos)
	if rew then
		G.mail(sess.s, "Ranking: " .. ev.name, "Você terminou o evento " .. ev.name .. " em " .. pos .. "º lugar no reino, com " .. last.pts .. " pontos. Parabéns, Comandante!", rew)
	end
	sess.dirty = true
end
local function sync(player: Player, sess: Session)
	sess.lastSync = os.clock()
	task.spawn(payEvent, sess)
	Kingdom.setLocal(sess.uid, G.card(sess.s))
	G.setRivals(sess.s, Kingdom.rivalsFor(sess.uid))
	task.spawn(drainFor, player, sess)
	task.spawn(Alliance.touch, sess)
	pcall(Badges.leaderstats, player, sess.s)
	task.spawn(function()
		Titles.refresh()
		pcall(G.setTitles, sess.s, Titles.view())
		Flags.refresh()
		pcall(G.setFlags, sess.s, Flags.view())
		NationWar.refresh()
		NationWar.apply(sess.s)
		Monument.refresh()
		Monument.apply(sess.s)
	end)
	task.spawn(function()
		if Badges.step(sess.uid, sess.s) > 0 then
			sess.dirty = true
			push(player, true)
		end
	end)
end

Alliance.init({
	Kingdom = Kingdom,
	Titles = Titles,
	Flags = Flags,
	push = push,
	deliverLocal = deliverLocal,
	sessionByUid = sessionByUid,
	allSessions = function()
		local out = {}
		for _, sess in sessions do
			if sess.ready then
				table.insert(out, sess)
			end
		end
		return out
	end,
	-- avisa todos os jogadores deste servidor (Chat do Reino); ok escolhe quem recebe
	notifyAll = function(kind: string, data: any, ok: ((Session) -> boolean)?)
		for p, sess in sessions do
			if sess.ready and (not ok or ok(sess)) then
				AllyRE:FireClient(p, kind, data)
			end
		end
	end,
	-- avisa os membros conectados neste servidor (o painel recarrega)
	notifyLocal = function(tag: string, kind: string)
		for p, sess in sessions do
			if sess.ready and sess.s.alliance == tag then
				AllyRE:FireClient(p, kind)
			end
		end
	end,
})
Titles.init({
	Kingdom = Kingdom,
	Alliance = Alliance,
	sessionByUid = sessionByUid,
	allSessions = function()
		local out = {}
		for _, sess in sessions do
			if sess.ready then
				table.insert(out, sess)
			end
		end
		return out
	end,
})
Flags.init({
	Kingdom = Kingdom,
	Alliance = Alliance,
	sessionByUid = sessionByUid,
	allSessions = function()
		local out = {}
		for _, sess in sessions do
			if sess.ready then
				table.insert(out, sess)
			end
		end
		return out
	end,
})

-- ---------- Relógio do jogo ----------
task.spawn(function()
	while true do
		task.wait(1)
		Kingdom.step(G.weekNum(), G.arenaWeek(), G.dayNum())
		Chronicle.step()
		NationWar.step()
		Monument.step()
		pcall(Zeppelin.step, sessions)
		for player, sess in sessions do
			if sess.ready then
				local ok, err = pcall(G.tick, sess.s)
				if not ok then
					warn("[7x] erro no tick: " .. tostring(err))
				end
				flushOut(sess)
				pcall(Chronicle.track, sess.s, sess.chronBase)
				pcall(NationWar.collect, sess.s)
				pcall(Monument.collect, sess.s)
				if os.clock() - sess.lastSync > 30 then
					sync(player, sess)
				end
				push(player)
				if os.clock() - sess.lastSave > 60 then
					sess.lastSave = os.clock()
					task.spawn(Store.save, player.UserId, sess.s, false)
					task.spawn(Kingdom.publish, player.UserId, G.card(sess.s))
				end
			end
		end
	end
end)
