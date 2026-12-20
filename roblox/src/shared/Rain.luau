-- 7x Kingdom — Chuva de Suprimentos (lógica pura, roda no servidor): a cada 3 h, por 40 min, caixas
-- descem de paraquedas em volta da base. O tipo de cada caixa é sorteado aqui quando a chuva começa e o
-- conteúdo é sorteado aqui quando a patrulha chega. O cliente só diz QUAL caixa buscar (id); tempo de
-- viagem, limite de patrulhas, limite do dia e a janela do evento são conferidos aqui.
local E = if script then require(script.Parent.EvData) else require("./EvData")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	local function st(s)
		local d = s.rain
		if type(d) ~= "table" then
			d = { w = -1, list = {}, day = -1, n = 0, total = 0, seq = 0 }
			s.rain = d
		end
		local today = G.dayNum()
		if d.day ~= today then
			d.day, d.n = today, 0
		end
		return d
	end
	G.rainState = st

	function G.rainOn(t: number?): boolean
		local _, on = E.rainWin(t or G.now())
		return on
	end
	-- patrulhas na rua agora
	function G.rainBusy(s): number
		local n = 0
		for _, c in st(s).list do
			if c.go then
				n += 1
			end
		end
		return n
	end
	-- caixas no chão que ainda dá para buscar (já pousadas e sem patrulha)
	function G.rainFree(s): number
		local n = 0
		local now = G.now()
		for _, c in st(s).list do
			if not c.go and now >= c.at + E.RAIN_FALL then
				n += 1
			end
		end
		return n
	end
	function G.rainReady(s): number
		if G.castle(s) < E.RAIN_HQ or not G.rainOn() then
			return 0
		end
		local d = st(s)
		if G.rainBusy(s) >= E.RAIN_SQUADS or d.n + G.rainBusy(s) >= E.RAIN_DAY_MAX then
			return 0
		end
		return G.rainFree(s)
	end
	-- tempo do jipe até a caixa (segundos)
	function G.rainTravel(s, x: number, y: number): number
		local h = s.world.home
		local dd = math.sqrt((x - h.x) ^ 2 + (y - h.y) ^ 2)
		return math.floor(math.clamp(8 + dd * 2.2, 10, 40))
	end

	local function free(s, x: number, y: number, list): boolean
		if x < 1 or y < 1 or x >= G.Data.MAP - 1 or y >= G.Data.MAP - 1 or not G.walkable(s.world.seed, x, y) then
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
		-- fora dos vilarejos (as casas cobririam a caixa)
		for _, v in G.villages(s.world.seed) do
			if math.abs(v.x - x) <= 2 and math.abs(v.y - y) <= 2 then
				return false
			end
		end
		for _, c in list do
			if math.abs(c.x - x) <= 2 and math.abs(c.y - y) <= 2 then
				return false
			end
		end
		return true
	end
	-- lugar de pouso em volta da base
	function G.rainSpot(s, list, rnd: (() -> number)?): (number?, number?)
		local r = rnd or math.random
		local h = s.world.home
		local lo, hi = E.RAIN_DIST[1], E.RAIN_DIST[2]
		local grid = G.terrain(s.world.seed)
		for k = 1, 80 do
			local a = r() * math.pi * 2
			local dd = lo + r() * (hi - lo)
			local x, y = math.floor(h.x + math.cos(a) * dd + 0.5), math.floor(h.y + math.sin(a) * dd + 0.5)
			-- prefere campo aberto (na mata as copas escondem a caixa)
			local row = grid[y]
			local open = k > 50 or not (row and row[x] and row[x].t == 1)
			if open and free(s, x, y, list) then
				return x, y
			end
		end
		return nil, nil
	end

	-- chuva nova: sorteia as caixas (tipo e lugar); caixas velhas sem patrulha somem
	local function refresh(s)
		local d = st(s)
		local now = G.now()
		local w, on = E.rainWin(now)
		if not on or d.w == w then
			if not on then
				-- a chuva acabou: só ficam as caixas com patrulha a caminho
				for i = #d.list, 1, -1 do
					if not d.list[i].go then
						table.remove(d.list, i)
					end
				end
			end
			return
		end
		if G.castle(s) < E.RAIN_HQ or not s.world or not s.world.home then
			return
		end
		d.w = w
		local keep = {}
		for _, c in d.list do
			if c.go then
				table.insert(keep, c)
			end
		end
		d.list = keep
		for i = 1, E.RAIN_CRATES do
			local x, y = G.rainSpot(s, d.list)
			if x and y then
				local tier = G.digPick(E.RAIN_TIERS)
				d.seq += 1
				table.insert(d.list, { id = d.seq, x = x, y = y, tier = tier.id, at = now + (i - 1) * 1.5 })
			end
		end
		emit(s, "🪂 Chuva de Suprimentos! Caixas estão caindo em volta da sua base.", "good")
	end
	G.rainRefresh = refresh

	-- a patrulha chegou: abre a caixa e entrega o que sair
	local function open(s, c)
		local d = st(s)
		local tier = E.RAIN_TIERS[c.tier] or E.RAIN_TIERS[1]
		local g = G.digPick(E.RAIN_LOOT[tier.id])
		local rew = G.digRew(s, g)
		G.give(s, rew)
		d.n += 1
		d.total = (d.total or 0) + 1
		s.stats.rainCrates = (s.stats.rainCrates or 0) + 1
		local amount = ""
		if g.res then
			amount = U.fmt(rew[g.res]) .. " "
		elseif g.item then
			amount = tostring(g.n or 1) .. "× "
		end
		d.last = { tier = tier.id, ic = g.ic, label = amount .. g.label }
		emit(s, string.format("%s %s aberta: %s%s %s!", tier.ic, tier.name, amount, g.ic, g.label), "good", tier.id >= 3 and "win" or nil,
			{ t = "rain", tier = tier.id, ic = g.ic, label = amount .. g.label, x = c.x, y = c.y })
		return rew
	end

	A.rainSend = function(s, a)
		if G.castle(s) < E.RAIN_HQ then
			return "A Chuva de Suprimentos libera no QG " .. E.RAIN_HQ
		end
		refresh(s)
		if not G.rainOn() then
			return "A chuva acabou. Veja na agenda quando volta."
		end
		local id = tonumber(a.id)
		if not id or id ~= id or id % 1 ~= 0 then
			return "Caixa inválida"
		end
		local d = st(s)
		local c
		for _, x in d.list do
			if x.id == id then
				c = x
			end
		end
		if not c then
			return "Essa caixa não existe mais"
		end
		if c.go then
			return "Uma patrulha já está indo buscar essa caixa"
		end
		local now = G.now()
		if now < c.at + E.RAIN_FALL then
			return "A caixa ainda está descendo de paraquedas"
		end
		local busy = G.rainBusy(s)
		if busy >= E.RAIN_SQUADS then
			return "Suas " .. E.RAIN_SQUADS .. " patrulhas já estão na rua"
		end
		if d.n + busy >= E.RAIN_DAY_MAX then
			return "Você já buscou " .. E.RAIN_DAY_MAX .. " caixas hoje. Volte amanhã!"
		end
		local tt = G.rainTravel(s, c.x, c.y)
		c.go = { start = now, arrive = now + tt }
		emit(s, "🚙 Uma patrulha saiu para buscar a caixa!", "info")
		return nil, { id = c.id, arrive = c.go.arrive }
	end

	local baseTick = G.tick
	G.tick = function(s, ...)
		local r = baseTick(s, ...)
		if s.world and s.world.home and G.castle(s) >= E.RAIN_HQ then
			refresh(s)
			local d = s.rain
			if type(d) == "table" then
				local now = G.now()
				for i = #d.list, 1, -1 do
					local c = d.list[i]
					if c.go and now >= c.go.arrive then
						table.remove(d.list, i)
						open(s, c)
					end
				end
			end
		end
		return r
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open_ = G.castle(s) >= E.RAIN_HQ
		local text
		if G.rainOn() then
			local nfree = G.rainFree(s)
			text = nfree > 0 and (nfree .. " caixa(s) no chão") or (G.rainBusy(s) > 0 and "🚙 Patrulha na rua" or "Chuva passando")
		else
			local _, _, start = E.rainWin(G.now() + E.RAIN_EVERY)
			text = "Próxima em " .. U.fmtTime(math.max(0, start - G.now()))
		end
		table.insert(list, { id = "srain", ic = "🪂", name = "Chuva de Suprimentos", hq = E.RAIN_HQ, open = open_, ready = open_ and G.rainReady(s) > 0, text = text })
		return list
	end
end
