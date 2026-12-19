-- 7x Kingdom — Monumento da Vitória no servidor: o total de blocos da semana no DataStore (uma chave
-- por semana). Cada servidor recolhe as doações dos seus jogadores (G.monuTake) e soma no registro a
-- cada minuto com UpdateAsync, sem perder o que os outros servidores gravaram. Sem DataStore
-- (Studio desligado), funciona só na memória.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))

local M = {}
local FLUSH_EVERY = 60
local ds = nil
local cur = { week = -1, n = 0 }
local pending: { [number]: number } = {}
local lastFlush = -1e9
local busy = false
M.clock = os.clock

local function store()
	if ds == nil then
		local ok, v = pcall(function()
			return DataStoreService:GetDataStore("7x_monu_v1")
		end)
		ds = ok and v or false
	end
	return ds
end
local function key(week: number): string
	return "m" .. week
end
local function num(v): number
	local n = tonumber(v)
	return (n and n > 0) and math.floor(n) or 0
end
local function read(week: number): number?
	local d = store()
	if not d then
		return nil
	end
	local ok, v = pcall(function()
		return d:GetAsync(key(week))
	end)
	if ok then
		return num(v)
	end
	return nil
end

local function roll()
	local w = G.weekNum()
	if cur.week ~= w then
		cur = { week = w, n = read(w) or 0 }
	end
end

function M.view()
	roll()
	return { week = cur.week, n = cur.n + (pending[cur.week] or 0) }
end
function M.apply(s)
	pcall(G.setMonument, s, M.view())
end

-- doações do jogador ainda não somadas: já contam aqui e vão para o global no próximo envio
function M.collect(s)
	local n, week = G.monuTake(s)
	if n <= 0 then
		return
	end
	roll()
	pending[week] = (pending[week] or 0) + n
	M.apply(s)
end

function M.flush()
	if busy then
		return
	end
	busy = true
	local all = pending
	pending = {}
	local d = store()
	for week, n in all do
		local done = false
		if d then
			local ok, res = pcall(function()
				return d:UpdateAsync(key(week), function(old)
					return num(old) + n
				end)
			end)
			if ok and tonumber(res) then
				done = true
				if week == cur.week then
					cur.n = num(res)
				end
			end
		end
		if not done and week >= G.weekNum() - 1 then
			-- não gravou (ou sem DataStore): fica guardado para o próximo envio
			pending[week] = (pending[week] or 0) + n
		end
	end
	busy = false
end

function M.step()
	roll()
	if M.clock() - lastFlush >= FLUSH_EVERY then
		lastFlush = M.clock()
		task.spawn(M.flush)
	end
end

-- relê o total (para ver o que os outros servidores somaram)
function M.refresh()
	roll()
	local n = read(cur.week)
	if n then
		cur.n = n
	end
end

return M
