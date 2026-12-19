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
remotes.Parent = ReplicatedStorage

-- ---------- Sessões ----------
type Session = { s: any, dirty: boolean, lastSave: number, sentWorld: number, sentWorldAt: number, calls: number, callsAt: number, ready: boolean }
local sessions: { [Player]: Session } = {}

local function snapshot(sess: Session, withWorld: boolean)
	local s = sess.s
	local out = {}
	for k, v in s do
		if k ~= "receipts" and k ~= "_ev" and k ~= "world" then
			out[k] = v
		end
	end
	out.world = { seed = s.world.seed, home = s.world.home }
	if withWorld then
		out.world.objs = s.world.objs
	end
	out.serverTime = workspace:GetServerTimeNow()
	out.studio = RunService:IsStudio()
	out.saving = Store.available
	return out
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
	local ev = s._ev
	s._ev = nil
	StateRE:FireClient(player, snapshot(sess, withWorld), ev)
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
	if data and data.world then
		s = G.migrate(data)
	else
		s = G.newState(player.DisplayName)
	end
	s.name = player.DisplayName
	G.tick(s) -- produção e filas do tempo offline (até 8 h)
	sessions[player] = { s = s, dirty = true, lastSave = os.clock(), sentWorld = -1, sentWorldAt = 0, calls = 0, callsAt = os.clock(), ready = true }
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
		Store.save(player.UserId, sess.s, true)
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
	for p, sess in sessions do
		table.insert(threads, task.spawn(function()
			G.tick(sess.s)
			Store.save(p.UserId, sess.s, true)
		end))
	end
	task.wait(if RunService:IsStudio() then 1 else 5)
end)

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
	local ok, err, res = pcall(G.act, sess.s, name, args)
	if not ok then
		warn("[7x] erro na ação " .. name .. ": " .. tostring(err))
		return "Erro inesperado", nil
	end
	sess.dirty = true
	push(player)
	return err, res
end

-- ---------- Compras com Robux ----------
-- 1) o cliente pede para comprar → validamos → abrimos a janela oficial do Roblox
BuyRF.OnServerInvoke = function(player: Player, key: any)
	local sess = sessions[player]
	if not sess or type(key) ~= "string" then
		return "Inválido"
	end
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

-- ---------- Relógio do jogo ----------
task.spawn(function()
	while true do
		task.wait(1)
		for player, sess in sessions do
			if sess.ready then
				local ok, err = pcall(G.tick, sess.s)
				if not ok then
					warn("[7x] erro no tick: " .. tostring(err))
				end
				push(player)
				if os.clock() - sess.lastSave > 60 then
					sess.lastSave = os.clock()
					task.spawn(Store.save, player.UserId, sess.s, false)
				end
			end
		end
	end
end)
