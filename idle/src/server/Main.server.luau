-- Hamster Herói — servidor. Toda a batalha, os sorteios do Baú e os ganhos offline rodam aqui.
-- O cliente só pede ações (Act) e recebe o estado para desenhar (State).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DSS = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Shared = RS:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Idle"))

G.now = function(): number
	return workspace:GetServerTimeNow()
end

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local stateEv = Instance.new("RemoteEvent")
stateEv.Name = "State"
stateEv.Parent = remotes
local actFn = Instance.new("RemoteFunction")
actFn.Name = "Act"
actFn.Parent = remotes
remotes.Parent = RS

-- no Studio sem acesso às APIs, o jogo funciona sem salvar
local okStore, store = pcall(function()
	return DSS:GetDataStore("HamsterHeroi_v1")
end)
if not okStore then
	store = nil
end

type Session = { s: any, loaded: boolean, canSave: boolean, budget: number, lastBudget: number, dirty: boolean }
local sessions: { [Player]: Session } = {}

local function retry<T>(tries: number, f: () -> T): (boolean, T?)
	local wait = 1
	for i = 1, tries do
		local ok, r = pcall(f)
		if ok then
			return true, r
		end
		warn("DataStore falhou (" .. i .. "/" .. tries .. "): " .. tostring(r))
		if i < tries then
			task.wait(wait)
			wait *= 2
		end
	end
	return false, nil
end

local function key(p: Player): string
	return "p_" .. p.UserId
end

local function valid(t: any): boolean
	return type(t) == "table" and t.v == 1 and type(t.eq) == "table" and type(t.chest) == "table" and type(t.stage) == "number"
end

local function deepCopy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local o = {}
	for k, x in v do
		o[k] = deepCopy(x)
	end
	return o
end

local function save(p: Player)
	local se = sessions[p]
	if not se or not se.canSave or not store then
		return
	end
	local s = se.s
	local ev = s.ev
	s.ev = {}
	local data = deepCopy(s)
	s.ev = ev
	local ok = retry(3, function()
		return store:UpdateAsync(key(p), function(_old)
			return data
		end)
	end)
	if ok then
		se.dirty = false
	end
end

local function load(p: Player)
	local data = nil
	local canSave = true
	if store then
		local ok, r = retry(3, function()
			return store:GetAsync(key(p))
		end)
		if not ok then
			-- não deixa um save vazio apagar o progresso: avisa e tira do jogo
			p:Kick("Não deu para carregar seu progresso agora. Entre de novo em alguns instantes.")
			return
		end
		data = r
	else
		canSave = false
	end
	local s
	if valid(data) then
		s = data
		s.ev = {}
		G.login(s)
	else
		s = G.newState(p.DisplayName, (p.UserId + os.time()) % 2147483646 + 1)
	end
	sessions[p] = { s = s, loaded = true, canSave = canSave, budget = 20, lastBudget = os.clock(), dirty = true }
	stateEv:FireClient(p, G.view(s))
end

Players.PlayerAdded:Connect(load)
for _, p in Players:GetPlayers() do
	task.spawn(load, p)
end
Players.PlayerRemoving:Connect(function(p)
	save(p)
	sessions[p] = nil
end)
game:BindToClose(function()
	local n = 0
	for p in sessions do
		n += 1
		task.spawn(function()
			save(p)
			n -= 1
		end)
	end
	local t0 = os.clock()
	while n > 0 and os.clock() - t0 < 25 do
		task.wait(0.2)
	end
end)

-- só aceita argumentos simples: nada de tabelas aninhadas vindas do cliente
local function cleanArgs(a: any): { [string]: any }
	local out = {}
	if type(a) == "table" then
		local id = a.id
		if type(id) == "string" and #id <= 32 then
			out.id = id
		end
		if type(a.kind) == "string" and #a.kind <= 16 then
			out.kind = a.kind
		end
		for _, k in { "slot", "n" } do
			local v = a[k]
			if type(v) == "number" and v == v and v >= 1 and v <= 10 and v == math.floor(v) then
				out[k] = v
			end
		end
	end
	return out
end

actFn.OnServerInvoke = function(p: Player, name: any, args: any)
	local se = sessions[p]
	if not se or type(name) ~= "string" or #name > 32 then
		return "Aguarde", nil
	end
	-- limite de ações: 20 por segundo, recarrega aos poucos
	local t = os.clock()
	se.budget = math.min(20, se.budget + (t - se.lastBudget) * 20)
	se.lastBudget = t
	if se.budget < 1 then
		return "Calma! Muitas ações seguidas", nil
	end
	se.budget -= 1
	G.tick(se.s)
	local err = G.act(se.s, name, cleanArgs(args))
	se.dirty = true
	return err, G.view(se.s)
end

-- relógio: simula a batalha 4 vezes por segundo e manda o estado 2 vezes por segundo
local acc, sendAcc, saveAcc = 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	sendAcc += dt
	saveAcc += dt
	if acc >= 0.25 then
		acc = 0
		for _, se in sessions do
			G.tick(se.s)
		end
	end
	if sendAcc >= 0.5 then
		sendAcc = 0
		for p, se in sessions do
			stateEv:FireClient(p, G.view(se.s))
		end
	end
	if saveAcc >= 60 then
		saveAcc = 0
		for p in sessions do
			task.spawn(save, p)
		end
	end
end)
