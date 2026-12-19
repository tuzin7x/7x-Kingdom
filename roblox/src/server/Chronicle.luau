-- 7x Kingdom — Crônica da Guerra no servidor: um registro global no DataStore com a etapa atual e o
-- progresso somado de todos os servidores. Cada servidor junta as contribuições dos seus jogadores e
-- grava a cada minuto (UpdateAsync soma sem perder o que outros servidores gravaram).
-- Sem DataStore (Studio desligado), funciona só com a memória deste servidor.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))

local C = {}
local FLUSH_EVERY = 60
local KEY = "global"

local ds = nil
pcall(function()
	ds = DataStoreService:GetDataStore("7x_chron_v1")
end)
local g = G.chronNew(os.time())
local pending: { [string]: number } = {}
local lastFlush = os.clock()
local busy = false
C.clock = os.time

local function valid(v): boolean
	return type(v) == "table" and type(v.season) == "number" and type(v.stage) == "number" and type(v.prog) == "number" and type(v.start) == "number" and type(v.done) == "table"
end

function C.view()
	return g
end

-- lê o registro ao abrir o servidor
function C.init()
	if not ds then
		return
	end
	local ok, v = pcall(function()
		return ds:GetAsync(KEY)
	end)
	if ok and valid(v) then
		g = v
	end
	G.chronAdvance(g, C.clock())
end

-- contribuição de um jogador deste servidor (já aparece aqui; vai para o global no próximo flush)
function C.add(metric: string, n: number)
	if n <= 0 then
		return
	end
	pending[metric] = (pending[metric] or 0) + n
	G.chronAdd(g, metric, n, C.clock())
end

function C.flush()
	if busy then
		return
	end
	busy = true
	local p = pending
	pending = {}
	local now = C.clock()
	if not ds then
		G.chronAdvance(g, now)
		busy = false
		return
	end
	local ok, res = pcall(function()
		return ds:UpdateAsync(KEY, function(old)
			local rec = valid(old) and old or G.chronNew(now)
			for m, n in p do
				G.chronAdd(rec, m, n, now)
			end
			G.chronAdvance(rec, now)
			return rec
		end)
	end)
	if ok and valid(res) then
		g = res
	else
		-- não gravou: devolve para tentar de novo no próximo minuto
		for m, n in p do
			pending[m] = (pending[m] or 0) + n
		end
		G.chronAdvance(g, now)
	end
	busy = false
end

-- chamado a cada segundo pelo relógio do jogo
function C.step()
	if os.clock() - lastFlush >= FLUSH_EVERY then
		lastFlush = os.clock()
		task.spawn(C.flush)
	end
end

-- olha quanto os contadores do jogador subiram e soma na Crônica (e na contribuição pessoal)
function C.track(s, base: { [string]: number })
	local d = G.chronDelta(s, base)
	for m, n in d do
		G.chronMine(s, g, m, n) -- antes de somar: a soma pode fechar a etapa
		C.add(m, n)
	end
	s._chron = g
end

return C
