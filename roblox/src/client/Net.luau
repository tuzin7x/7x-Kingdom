-- 7x Kingdom — rede do cliente: recebe o estado do servidor e pede ações.
-- O cliente nunca muda o estado sozinho: tudo passa pelo servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}
Net.s = nil :: any -- último estado recebido
Net.world = nil :: any -- objetos do mapa (chegam com menos frequência)
Net.rank = nil :: any
Net.evRank = nil :: any
Net.reports = nil :: any -- relatórios e correio (chegam só quando mudam)
Net.mail = nil :: any
Net.listeners = {} :: { (any, any?) -> () }
Net.onToast = nil :: ((string, string?) -> ())?
Net.onAct = nil :: ((string) -> ())? -- ação aceita pelo servidor (para tocar som)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local ActionRF = remotes:WaitForChild("Action") :: RemoteFunction
local BuyRF = remotes:WaitForChild("Buy") :: RemoteFunction
local StateRE = remotes:WaitForChild("State") :: RemoteEvent
local AllyRF = remotes:WaitForChild("Ally") :: RemoteFunction
local AllyRE = remotes:WaitForChild("AllyEv") :: RemoteEvent
local StateSync = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StateSync"))
Net.onAlly = nil :: ((string) -> ())?
Net.onKChat = nil :: ((any) -> ())? -- mensagem nova no Chat do Reino
AllyRE.OnClientEvent:Connect(function(kind, data)
	if kind == "kchat" then
		if Net.onKChat then
			Net.onKChat(data)
		end
		return
	end
	if Net.onAlly then
		Net.onAlly(kind)
	end
end)

function Net.on(fn: (any, any?) -> ())
	table.insert(Net.listeners, fn)
end

StateRE.OnClientEvent:Connect(function(pk, events)
	-- o servidor manda só o que mudou; junta à última cópia
	local snap = StateSync.merge(Net.s, pk)
	if snap.world and snap.world.objs then
		Net.world = snap.world.objs
	end
	if Net.world then
		snap.world.objs = Net.world
	end
	-- o ranking chega a cada poucos segundos: guarda o último
	if snap.rank then
		Net.rank = snap.rank
	else
		snap.rank = Net.rank
	end
	if snap.evRank then
		Net.evRank = snap.evRank
	else
		snap.evRank = Net.evRank
	end
	-- relatórios e correio só chegam quando mudam
	if snap.reports ~= nil then
		Net.reports = snap.reports
	else
		snap.reports = Net.reports or {}
	end
	if snap.mail ~= nil then
		Net.mail = snap.mail
	else
		snap.mail = Net.mail or {}
	end
	Net.s = snap
	for _, fn in Net.listeners do
		task.spawn(fn, snap, events)
	end
end)

local function toast(msg: string, kind: string?)
	if Net.onToast then
		Net.onToast(msg, kind)
	end
end

-- pede uma ação; mostra o erro como aviso. Retorna (ok, resultado)
function Net.act(name: string, args: { [string]: any }?): (boolean, any)
	local ok, err, res = pcall(function()
		return ActionRF:InvokeServer(name, args or {})
	end)
	if not ok then
		toast("Sem conexão com o servidor.", "bad")
		return false, nil
	end
	if err then
		toast(err, "bad")
		return false, nil
	end
	if Net.onAct then
		Net.onAct(name)
	end
	return true, res
end

-- operações da aliança de jogadores. Retorna (ok, dados)
function Net.ally(op: string, args: { [string]: any }?): (boolean, any)
	local ok, err, res = pcall(function()
		return AllyRF:InvokeServer(op, args or {})
	end)
	if not ok then
		toast("Sem conexão com o servidor.", "bad")
		return false, nil
	end
	if err then
		toast(err, "bad")
		return false, nil
	end
	return true, res
end

-- compra com Robux (o servidor valida e abre a janela oficial do Roblox)
function Net.buy(key: string): boolean
	local ok, err, how = pcall(function()
		return BuyRF:InvokeServer(key)
	end)
	if not ok then
		toast("Sem conexão com o servidor.", "bad")
		return false
	end
	if err then
		toast(err, "bad")
		return false
	end
	if how == "teste" then
		toast("MODO DE TESTE (Studio): compra simulada, nada foi cobrado.", "good")
	end
	return true
end

return Net
