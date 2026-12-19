-- 7x Kingdom — Defesa Antiaérea (lógica pura): três ondas de bombardeiros por dia. O servidor sorteia
-- cada avião (quando entra, de que lado, altura e velocidade) a partir de uma semente; o cliente
-- recebe a semente, desenha os aviões e manda os tiros { t, x, y } no fim. O servidor refaz a onda e
-- confere cada tiro: a granada chega FLAK_FLIGHT segundos depois e derruba o primeiro avião que
-- estiver a até FLAK_R da explosão. Tempo, recarga e munição também são conferidos no servidor.
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	local function st(s)
		local d = s.flak
		local day = G.dayNum()
		if type(d) ~= "table" then
			d = { day = day, n = 0, best = 0, cur = false }
			s.flak = d
		end
		if d.day ~= day then
			d.day, d.n = day, 0
			if d.cur and G.now() > (d.cur.start or 0) + Data.FLAK_DUR + 120 then
				d.cur = false
			end
		end
		return d
	end
	G.flakState = st

	function G.flakLeft(s): number
		return math.max(0, Data.FLAK_WAVES - st(s).n)
	end
	function G.flakReady(s): number
		return G.castle(s) >= Data.FLAK_HQ and G.flakLeft(s) or 0
	end

	-- os aviões da onda: { t0, dir (1 = da esquerda para a direita), y, v }
	function G.flakPlanes(seed: number)
		local r = U.rng(seed)
		local out = {}
		for i = 1, Data.FLAK_PLANES do
			local t0 = 1.5 + (i - 1) * 3.4 + r() * 1.2
			local dir = r() < 0.5 and 1 or -1
			local y = math.floor(Data.FLAK_Y[1] + r() * (Data.FLAK_Y[2] - Data.FLAK_Y[1]) + 0.5)
			local v = math.floor((Data.FLAK_V[1] + r() * (Data.FLAK_V[2] - Data.FLAK_V[1])) * 10 + 0.5) / 10
			table.insert(out, { t0 = t0, dir = dir, y = y, v = v })
		end
		return out
	end
	-- posição x do avião no instante t (nil antes de entrar ou depois de sair do céu)
	function G.flakX(p, t: number): number?
		if t < p.t0 then
			return nil
		end
		local half = Data.FLAK_SPAN / 2
		local x = -p.dir * half + p.dir * p.v * (t - p.t0)
		if math.abs(x) > half then
			return nil
		end
		return x
	end
	-- confere os tiros na ordem: devolve os aviões derrubados { [i] = instante da queda } e quantos
	function G.flakHits(planes, shots): ({ [number]: number }, number)
		local dead: { [number]: number } = {}
		local n = 0
		for _, sh in shots do
			local tb = sh.t + Data.FLAK_FLIGHT
			for i, p in planes do
				if not dead[i] then
					local x = G.flakX(p, tb)
					if x and math.abs(x - sh.x) <= Data.FLAK_R and math.abs(p.y - sh.y) <= Data.FLAK_R then
						dead[i] = tb
						n += 1
						break
					end
				end
			end
		end
		return dead, n
	end

	A.flakStart = function(s)
		if G.castle(s) < Data.FLAK_HQ then
			return "A Defesa Antiaérea abre no QG nível " .. Data.FLAK_HQ
		end
		local d = st(s)
		local now = G.now()
		-- onda em andamento (reconectou): continua a mesma
		if d.cur and now <= d.cur.start + Data.FLAK_DUR + 5 then
			return nil, { seed = d.cur.seed, start = d.cur.start, w = d.cur.w, el = now - d.cur.start }
		end
		if d.n >= Data.FLAK_WAVES then
			return "As ondas de hoje acabaram. Volte amanhã!"
		end
		d.n += 1
		local seed = G.dayNum() * 7919 + d.n * 104729 + ((s.uid or 0) % 100003) * 13 + 17
		d.cur = { seed = seed, start = now, w = d.n }
		return nil, { seed = seed, start = now, w = d.n, el = 0 }
	end

	A.flakEnd = function(s, a)
		local d = st(s)
		local cur = d.cur
		if not cur then
			return "Nenhuma onda em andamento"
		end
		local now = G.now()
		d.cur = false
		if now > cur.start + Data.FLAK_DUR + 120 then
			return "A onda terminou há muito tempo"
		end
		local shots = {}
		local raw = type(a.shots) == "table" and a.shots or {}
		if #raw > Data.FLAK_AMMO then
			return "Tiros demais"
		end
		local elapsed = now - cur.start + 2 -- folga para o atraso da rede
		local last = -1
		local half = Data.FLAK_SPAN / 2 + Data.FLAK_R
		for _, sh in raw do
			local t, x, y = type(sh) == "table" and tonumber(sh.t), type(sh) == "table" and tonumber(sh.x), type(sh) == "table" and tonumber(sh.y)
			if not t or not x or not y or t ~= t or x ~= x or y ~= y then
				return "Tiro inválido"
			end
			if t < 0 or t > Data.FLAK_DUR or t > elapsed then
				return "Tiro fora do tempo"
			end
			if t - last < Data.FLAK_GAP - 0.01 then
				return "O canhão ainda estava recarregando"
			end
			last = t
			if math.abs(x) <= half and y >= 0 and y <= Data.FLAK_Y[2] + 30 then
				table.insert(shots, { t = t, x = x, y = y })
			end
		end
		local planes = G.flakPlanes(cur.seed)
		local _, kills = G.flakHits(planes, shots)
		local rew: any = {}
		if kills > 0 then
			rew.gold = kills * Data.FLAK_GOLD * G.castle(s)
		end
		if kills >= Data.FLAK_PLANES then
			rew.gems = Data.FLAK_ALL_GEMS
		end
		G.give(s, rew)
		d.best = math.max(d.best or 0, kills)
		s.stats.flak = (s.stats.flak or 0) + kills
		G.track(s, "mini")
		local msg = string.format("✈️ Onda %d: %d de %d bombardeiros derrubados com %d tiros", cur.w, kills, Data.FLAK_PLANES, #raw)
		emit(s, msg, kills > 0 and "good" or "info", kills >= Data.FLAK_PLANES and "win" or nil, { t = "flak", kills = kills, total = Data.FLAK_PLANES, shots = #raw, w = cur.w, rew = rew })
		return nil, { kills = kills, rew = rew, shots = #raw }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= Data.FLAK_HQ
		local left = G.flakLeft(s)
		local d = st(s)
		table.insert(list, { id = "flak", ic = "✈️", name = "Defesa Antiaérea", hq = Data.FLAK_HQ, open = open, ready = open and left > 0, text = left > 0 and string.format("%d onda(s) hoje · recorde %d/%d", left, d.best or 0, Data.FLAK_PLANES) or "Volte amanhã para novas ondas" })
		return list
	end
end
