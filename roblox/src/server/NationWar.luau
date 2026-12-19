-- 7x Kingdom — Guerra das Nações no servidor: o placar global da semana no DataStore (uma chave por
-- semana). Cada servidor recolhe os pontos dos seus jogadores (G.nwTake) e soma no registro a cada
-- minuto com UpdateAsync, sem perder o que os outros servidores gravaram. A semana anterior fica
-- guardada para o prêmio de colocação. Sem DataStore (Studio desligado), funciona só na memória.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local Data = require(Shared:WaitForChild("Data"))

local N = {}
local FLUSH_EVERY = 60
local ds = nil
local cur = { week = -1, t = {} }
local prev = { week = -1, t = {} }
local pending: { [number]: { [string]: number } } = {}
local lastFlush = -1e9
local busy = false
N.clock = os.clock

local function store()
	if ds == nil then
		local ok, v = pcall(function()
			return DataStoreService:GetDataStore("7x_nwar_v1")
		end)
		ds = ok and v or false
	end
	return ds
end
local function clean(v): { [string]: number }
	local out = {}
	if type(v) == "table" then
		for _, na in Data.NATIONS do
			local n = tonumber(v[na.id])
			if n and n > 0 then
				out[na.id] = math.floor(n)
			end
		end
	end
	return out
end
local function read(week: number): { [string]: number }?
	local d = store()
	if not d then
		return nil
	end
	local ok, v = pcall(function()
		return d:GetAsync("w" .. week)
	end)
	if ok then
		return clean(v)
	end
	return nil
end

-- semana virou: a atual passa a ser a anterior e lê as duas do registro
local function roll()
	local w = G.weekNum()
	if cur.week == w then
		return
	end
	if cur.week == w - 1 then
		prev = { week = cur.week, t = cur.t }
	else
		prev = { week = w - 1, t = read(w - 1) or {} }
	end
	cur = { week = w, t = read(w) or {} }
end

function N.view()
	roll()
	return { week = cur.week, t = cur.t, prev = prev }
end
function N.apply(s)
	pcall(G.setNationWar, s, N.view())
end

-- pontos do jogador ainda não somados: já aparecem aqui e vão para o global no próximo envio
function N.collect(s)
	local nation, n, week = G.nwTake(s)
	if not nation or n <= 0 then
		return
	end
	roll()
	local p = pending[week] or {}
	pending[week] = p
	p[nation] = (p[nation] or 0) + n
	if week == cur.week then
		cur.t[nation] = (cur.t[nation] or 0) + n
	end
	s._nwar = N.view()
end

function N.flush()
	if busy then
		return
	end
	busy = true
	local all = pending
	pending = {}
	local d = store()
	for week, p in all do
		if d then
			local ok, res = pcall(function()
				return d:UpdateAsync("w" .. week, function(old)
					local rec = clean(old)
					for na, n in p do
						rec[na] = (rec[na] or 0) + n
					end
					return rec
				end)
			end)
			if ok and type(res) == "table" then
				if week == cur.week then
					cur.t = clean(res)
				elseif week == prev.week then
					prev.t = clean(res)
				end
			elseif week >= G.weekNum() - 1 then
				-- não gravou: tenta de novo no próximo envio
				local back = pending[week] or {}
				pending[week] = back
				for na, n in p do
					back[na] = (back[na] or 0) + n
				end
			end
		end
	end
	busy = false
end

-- a cada segundo, pelo relógio do jogo
function N.step()
	roll()
	if N.clock() - lastFlush >= FLUSH_EVERY then
		lastFlush = N.clock()
		task.spawn(N.flush)
	end
end

-- relê o placar (para ver o que os outros servidores somaram)
function N.refresh()
	local w = G.weekNum()
	roll()
	local t = read(w)
	if t then
		-- o que ainda está pendente aqui continua contando
		local p = pending[w] or {}
		for na, n in p do
			t[na] = (t[na] or 0) + n
		end
		cur.t = t
	end
end

return N
