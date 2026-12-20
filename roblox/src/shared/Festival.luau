-- 7x Kingdom — Festival da Vitória (lógica pura, roda no servidor): de sexta a domingo, cada atividade
-- dá Confetes (com teto por dia). Os Confetes enchem a trilha de 5 baús e, a cada 200, viram um Rojão.
-- Soltar um rojão sorteia o prêmio aqui no servidor (chances no painel) e estoura fogos sobre a base.
local E = if script then require(script.Parent.EvData) else require("./EvData")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	function G.festOn(t: number?): boolean
		local _, on = E.festWin(t or G.now())
		return on
	end

	local function st(s)
		local d = s.fest
		local wk = E.festWin(G.now())
		if type(d) ~= "table" then
			d = { wk = wk, pts = 0, day = -1, dayPts = 0, got = {}, used = 0, free = -1, n = 0 }
			s.fest = d
		end
		if d.wk ~= wk then
			-- baús do festival passado que ficaram para trás vão pelo correio
			for i, tier in E.FEST_TIERS do
				if (d.pts or 0) >= tier.pts and not d.got["t" .. i] then
					G.mail(s, "Baú do Festival da Vitória", "Você juntou " .. U.fmt(tier.pts) .. " Confetes no festival e não abriu este baú. Aqui está!", tier.rew)
				end
			end
			d = { wk = wk, pts = 0, day = -1, dayPts = 0, got = {}, used = 0, free = -1, n = d.n or 0 }
			s.fest = d
		end
		local today = G.dayNum()
		if d.day ~= today then
			d.day, d.dayPts = today, 0
		end
		return d
	end
	G.festState = st

	function G.festFreeLeft(s): number
		if not G.festOn() then
			return 0
		end
		return st(s).free == G.dayNum() and 0 or E.FEST_FREE
	end
	-- rojões guardados (os ganhos com Confetes, mais o grátis do dia)
	function G.festRockets(s): number
		local d = st(s)
		return math.max(0, math.floor(d.pts / E.FEST_ROCKET_PTS) - d.used) + G.festFreeLeft(s)
	end
	function G.festChestsReady(s): number
		local d = st(s)
		local n = 0
		for i, tier in E.FEST_TIERS do
			if d.pts >= tier.pts and not d.got["t" .. i] then
				n += 1
			end
		end
		return n
	end
	function G.festReady(s): number
		if G.castle(s) < E.FEST_HQ then
			return 0
		end
		return G.festChestsReady(s) + (G.festOn() and G.festRockets(s) or 0)
	end

	-- Confetes por atividade (embrulha G.track; o teto do dia vale para tudo)
	function G.festAdd(s, key: string, n: number?)
		if not G.festOn() or G.castle(s) < E.FEST_HQ then
			return 0
		end
		local per = E.FEST_PTS[key]
		local k = tonumber(n) or 1
		if not per or k <= 0 or k ~= k then
			return 0
		end
		local d = st(s)
		local add = math.min(math.floor(per * k + 0.5), E.FEST_DAY_CAP - d.dayPts)
		if add <= 0 then
			return 0
		end
		d.pts += add
		d.dayPts += add
		return add
	end
	local baseTrack = G.track
	G.track = function(s, key: string, n: number?)
		baseTrack(s, key, n)
		G.festAdd(s, key, n)
	end

	A.festLaunch = function(s)
		if G.castle(s) < E.FEST_HQ then
			return "O Festival da Vitória libera no QG " .. E.FEST_HQ
		end
		if not G.festOn() then
			return "O festival acontece de sexta a domingo"
		end
		local d = st(s)
		if G.festFreeLeft(s) > 0 then
			d.free = G.dayNum()
		elseif math.floor(d.pts / E.FEST_ROCKET_PTS) - d.used > 0 then
			d.used += 1
		else
			return "Sem rojões: junte mais Confetes"
		end
		local g = G.digPick(E.FEST_ROCKETS)
		local idx = table.find(E.FEST_ROCKETS, g) or 1
		local rew = G.digRew(s, g)
		G.give(s, rew)
		d.n = (d.n or 0) + 1
		s.stats.festRockets = (s.stats.festRockets or 0) + 1
		local amount = ""
		if g.res then
			amount = U.fmt(rew[g.res]) .. " "
		elseif g.item then
			amount = tostring(g.n or 1) .. "× "
		end
		d.last = { i = idx, label = amount .. g.label }
		emit(s, string.format("🎆 Rojão estourou: %s%s %s!", amount, g.ic, g.label), "good", g.big and "win" or nil, { t = "fest", i = idx, col = g.col, big = g.big == true })
		return nil, { i = idx, rew = rew }
	end

	A.festClaim = function(s, a)
		local i = tonumber(a.i)
		if not i or i ~= i or i % 1 ~= 0 or i < 1 or i > #E.FEST_TIERS then
			return "Baú inválido"
		end
		local d = st(s)
		local key = "t" .. i
		if d.got[key] then
			return "Esse baú já foi aberto"
		end
		local tier = E.FEST_TIERS[i]
		if d.pts < tier.pts then
			return "Confetes insuficientes"
		end
		d.got[key] = true
		G.give(s, tier.rew)
		emit(s, "🎉 Baú do festival aberto!", "good", nil, { t = "fest", i = 0, col = "#ffd84a", big = i >= #E.FEST_TIERS })
		return nil, { rew = tier.rew }
	end

	-- virada do festival no relógio do servidor (baús esquecidos vão pelo correio)
	local baseTick = G.tick
	G.tick = function(s, ...)
		local r = baseTick(s, ...)
		if G.castle(s) >= E.FEST_HQ then
			st(s)
		end
		return r
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= E.FEST_HQ
		local text
		if G.festOn() then
			local r = G.festRockets(s)
			text = r > 0 and ("🎆 " .. r .. " rojão(ões) para soltar") or (U.fmt(st(s).pts) .. " Confetes")
		else
			local _, _, start = E.festWin(G.now())
			if start <= G.now() then
				start += 604800
			end
			text = "Começa em " .. U.fmtTime(math.max(0, start - G.now()))
		end
		table.insert(list, { id = "fest", ic = "🎆", name = "Festival da Vitória", hq = E.FEST_HQ, open = open, ready = open and G.festReady(s) > 0, text = text })
		return list
	end
end
