-- 7x Kingdom — Caça ao Tesouro (lógica pura): um mapa de esconderijo revela um ponto de escavação
-- no mapa-múndi. Uma equipe de sapadores vai de jipe até lá, cava e traz o que achar. A qualidade
-- do esconderijo e o que sai dele são sorteados aqui, no servidor, e as chances ficam no painel.
-- Mapas: 1 grátis por dia e uma chance ao mandar marchas de coleta (no máximo alguns por dia).
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	local function st(s)
		local d = s.dig
		if type(d) ~= "table" then
			d = { maps = 0, day = -1, free = 0, gath = 0, site = nil, n = 0 }
			s.dig = d
		end
		local today = G.dayNum()
		if d.day ~= today then
			d.day, d.free, d.gath = today, 0, 0
		end
		return d
	end
	G.digState = st

	local function pick(list, r: number?)
		local total = 0
		for _, g in list do
			total += g.w
		end
		local x = (r or math.random()) * total
		for _, g in list do
			x -= g.w
			if x < 0 then
				return g
			end
		end
		return list[#list]
	end
	G.digPick = pick
	-- chance de cada linha (para o painel)
	function G.digOdds(list): { number }
		local total = 0
		for _, g in list do
			total += g.w
		end
		local out = {}
		for i, g in list do
			out[i] = g.w / total
		end
		return out
	end
	-- recompensa de uma linha da tabela
	function G.digRew(s, g)
		if g.res then
			return { [g.res] = g.perHq * math.max(1, G.castle(s)) }
		elseif g.item then
			return { items = { [g.item] = g.n or 1 } }
		elseif g.gems then
			return { gems = g.gems }
		end
		return {}
	end

	function G.digFreeLeft(s): number
		return math.max(0, Data.DIG_FREE_DAY - st(s).free)
	end
	-- tempo de viagem do jipe até o esconderijo
	function G.digTravel(s, x: number, y: number): number
		local h = s.world.home
		local d = math.sqrt((x - h.x) ^ 2 + (y - h.y) ^ 2)
		return math.floor(math.clamp(10 + d * 2.5, 15, 60))
	end
	-- fase da expedição: "none" (sem esconderijo), "ready" (esperando os sapadores),
	-- "travel" (jipe a caminho), "dig" (cavando)
	function G.digPhase(s): string
		local site = st(s).site
		if not site then
			return "none"
		end
		if not site.start then
			return "ready"
		end
		return G.now() < site.arrive and "travel" or "dig"
	end

	local function free(s, x: number, y: number): boolean
		if not G.walkable(s.world.seed, x, y) then
			return false
		end
		local h = s.world.home
		if math.abs(h.x - x) <= 2 and math.abs(h.y - y) <= 2 then
			return false
		end
		for _, o in s.world.objs or {} do
			if math.abs(o.x - x) <= 1 and math.abs(o.y - y) <= 1 then
				return false
			end
		end
		for _, v in G.villages(s.world.seed) do
			if math.abs(v.x - x) <= 2 and math.abs(v.y - y) <= 2 then
				return false
			end
		end
		return true
	end
	-- lugar do esconderijo: em volta da base, em terreno livre
	function G.digSite(s, rnd: (() -> number)?): (number?, number?)
		local r = rnd or math.random
		local h = s.world.home
		local lo, hi = Data.DIG_DIST[1], Data.DIG_DIST[2]
		for _ = 1, 80 do
			local a = r() * math.pi * 2
			local d = lo + r() * (hi - lo)
			local x, y = math.floor(h.x + math.cos(a) * d + 0.5), math.floor(h.y + math.sin(a) * d + 0.5)
			if free(s, x, y) then
				return x, y
			end
		end
		return nil, nil
	end

	-- mapa grátis do dia
	A.digFree = function(s)
		if G.castle(s) < Data.DIG_HQ then
			return "Caça ao Tesouro libera no QG " .. Data.DIG_HQ
		end
		local d = st(s)
		if d.free >= Data.DIG_FREE_DAY then
			return "O mapa grátis de hoje já foi pego"
		end
		if d.maps >= Data.DIG_MAX_MAPS then
			return "Você já guarda " .. Data.DIG_MAX_MAPS .. " mapas: use algum antes"
		end
		d.free += 1
		d.maps += 1
		emit(s, "🗺️ Um mensageiro trouxe um Mapa do Esconderijo!", "good")
		return nil, { maps = d.maps }
	end
	-- abre um mapa: sorteia a qualidade e o lugar do esconderijo
	A.digOpen = function(s)
		if G.castle(s) < Data.DIG_HQ then
			return "Caça ao Tesouro libera no QG " .. Data.DIG_HQ
		end
		local d = st(s)
		if d.site then
			return "Termine o esconderijo que já está marcado no mapa"
		end
		if d.maps <= 0 then
			return "Você não tem Mapas do Esconderijo"
		end
		local x, y = G.digSite(s)
		if not x then
			return "Nenhum lugar livre perto da base agora. Tente de novo."
		end
		local tier = pick(Data.DIG_TIERS)
		d.maps -= 1
		d.site = { x = x, y = y, tier = tier.id }
		emit(s, string.format("🗺️ %s %s marcado em X %d · Y %d!", tier.ic, tier.name, x, y), "good", tier.id >= 3 and "win" or nil)
		return nil, { x = x, y = y, tier = tier.id }
	end
	-- manda os sapadores
	A.digSend = function(s)
		local d = st(s)
		local site = d.site
		if not site then
			return "Abra um mapa primeiro"
		end
		if site.start then
			return "Os sapadores já estão a caminho"
		end
		local now = G.now()
		site.start = now
		site.arrive = now + G.digTravel(s, site.x, site.y)
		site.done = site.arrive + Data.DIG_SECS
		emit(s, "🚙 Os sapadores partiram para o esconderijo!", "info")
		return nil, { arrive = site.arrive, done = site.done }
	end
	-- desiste do esconderijo marcado (o mapa se perde)
	A.digDrop = function(s)
		local d = st(s)
		if not d.site then
			return "Nenhum esconderijo marcado"
		end
		d.site = nil
		return nil, {}
	end

	-- abre o esconderijo e entrega o que achar
	local function finish(s)
		local d = st(s)
		local site = d.site
		local tier = Data.DIG_TIERS[site.tier] or Data.DIG_TIERS[1]
		local g = pick(Data.DIG_LOOT[tier.id])
		local rew = G.digRew(s, g)
		G.give(s, rew)
		d.site = nil
		d.n = (d.n or 0) + 1
		d.last = { tier = tier.id, label = g.label, ic = g.ic, rew = rew, at = G.now() }
		s.stats.digs = (s.stats.digs or 0) + 1
		local amount = ""
		if g.res then
			amount = U.fmt(rew[g.res]) .. " "
		elseif g.item then
			amount = tostring(g.n or 1) .. "× "
		end
		emit(s, string.format("%s %s aberto: %s%s %s!", tier.ic, tier.name, amount, g.ic, g.label), "good", tier.id >= 3 and "win" or nil,
			{ t = "treasure", tier = tier.id, ic = g.ic, label = amount .. g.label, x = site.x, y = site.y })
		return rew
	end
	-- termina na hora, com diamantes
	A.digRush = function(s)
		local d = st(s)
		if not d.site or not d.site.start then
			return "Mande os sapadores primeiro"
		end
		if s.gems < Data.DIG_RUSH_GEMS then
			return "Diamantes insuficientes"
		end
		s.gems -= Data.DIG_RUSH_GEMS
		return nil, { rew = finish(s) }
	end

	local baseTick = G.tick
	G.tick = function(s, ...)
		local r = baseTick(s, ...)
		local d = s.dig
		if type(d) == "table" and d.site and d.site.done and G.now() >= d.site.done then
			finish(s)
		end
		return r
	end

	-- marchas de coleta às vezes acham um mapa
	local baseMarch = A.march
	if baseMarch then
		A.march = function(s, args, ...)
			local before = s.stats.gathers or 0
			local err, res = baseMarch(s, args, ...)
			if not err and (s.stats.gathers or 0) > before and G.castle(s) >= Data.DIG_HQ then
				local d = st(s)
				if d.gath < Data.DIG_GATHER_DAY and d.maps < Data.DIG_MAX_MAPS and math.random() < Data.DIG_GATHER_CHANCE then
					d.gath += 1
					d.maps += 1
					emit(s, "🗺️ A coluna de coleta achou um Mapa do Esconderijo pelo caminho!", "good")
				end
			end
			return err, res
		end
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= Data.DIG_HQ
		local d = st(s)
		local ph = G.digPhase(s)
		local text
		if ph == "travel" then
			text = "🚙 Sapadores a caminho do esconderijo"
		elseif ph == "dig" then
			text = "⛏️ Sapadores cavando · falta " .. U.fmtTime(math.max(0, (d.site.done or 0) - G.now()))
		elseif ph == "ready" then
			text = "Esconderijo marcado: mande os sapadores"
		elseif G.digFreeLeft(s) > 0 then
			text = "Mapa grátis de hoje esperando"
		else
			text = d.maps > 0 and ("Mapas guardados: " .. d.maps) or "Marchas de coleta às vezes acham mapas"
		end
		local ready = open and (ph == "ready" or (ph == "none" and (d.maps > 0 or G.digFreeLeft(s) > 0)))
		table.insert(list, { id = "treasure", ic = "🗺️", name = "Caça ao Tesouro", hq = Data.DIG_HQ, open = open, ready = ready, text = text })
		return list
	end
end
