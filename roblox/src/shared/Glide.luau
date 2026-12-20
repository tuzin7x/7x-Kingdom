-- 7x Kingdom — Concurso de Aeromodelos (lógica pura, roda no servidor): escolha o modelo e o ângulo e lance.
-- O vento do próximo lançamento é sorteado AQUI e mostrado antes (de −3 contra a +3 a favor, chances iguais);
-- a distância sai da conta do modelo, do ângulo e do vento, mais um sopro sorteado de −3 a +3 m. Ângulo baixo
-- sofre pouco com vento contra; ângulo alto voa longe com vento a favor. Metas do dia pagam uma vez por dia;
-- recordes abrem modelos novos e troféus.
local U = if script then require(script.Parent.Util) else require("./Util")

local GL = {}
GL.HQ = 2
GL.FREE_DAY = 5
GL.PACK, GL.PACK_GEMS, GL.MAX_PACKS = 3, 5, 3 -- 3 lançamentos por 5 Diamantes, até 3 pacotes por dia
GL.WIND_MIN, GL.WIND_MAX = -3, 3
GL.JITTER = 3 -- sopro de −3 a +3 m, chances iguais
GL.MODELS = {
	{ id = "paper", ic = "📄", name = "Avião de Papel", base = 24, need = 0 },
	{ id = "glider", ic = "🪁", name = "Planador de Balsa", base = 34, need = 30 },
	{ id = "biplane", ic = "🛩️", name = "Biplano de Elástico", base = 44, need = 42 },
}
GL.ANGLES = {
	{ id = "low", ic = "↘️", name = "Baixo", bonus = -0.05, tail = 0.02, head = 0.01 },
	{ id = "mid", ic = "➡️", name = "Médio", bonus = 0, tail = 0.05, head = 0.06 },
	{ id = "high", ic = "↗️", name = "Alto", bonus = 0.05, tail = 0.10, head = 0.12 },
}
GL.TARGETS = {
	{ m = 30, gold = 300, food = 300 },
	{ m = 42, gold = 600, food = 600, gems = 5 },
	{ m = 55, gold = 1000, food = 1000, gems = 15 },
}
GL.TROPHIES = {
	{ n = 40, ic = "🥉", name = "Piloto de Papel", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 52, ic = "🥈", name = "Ás do Planador", rew = { gems = 120, items = { token = 1 } } },
	{ n = 60, ic = "🥇", name = "Recordista do Céu", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
GL.M_BY_ID, GL.A_BY_ID = {}, {}
for _, m in GL.MODELS do
	GL.M_BY_ID[m.id] = m
end
for _, a in GL.ANGLES do
	GL.A_BY_ID[a.id] = a
end

-- distância sem o sopro (arredondada para baixo)
function GL.dist(mid: string, aid: string, wind: number): number
	local m, a = GL.M_BY_ID[mid], GL.A_BY_ID[aid]
	local f = 1 + a.bonus + (if wind >= 0 then wind * a.tail else wind * a.head)
	return math.max(1, math.floor(m.base * f))
end

-- texto do vento
function GL.windText(w: number): string
	if w > 0 then
		return string.format("a favor +%d", w)
	elseif w < 0 then
		return string.format("contra %d", w)
	end
	return "calmo"
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "glide", name = "Concurso de Aeromodelos", text = "Recorde de distância: %s m", stat = "glideBest", tiers = { 30, 42, 52, 60 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "glide" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = GL.HQ, ic = "✈️", name = "Concurso de Aeromodelos", text = "Lance aeromodelos, leia o vento e bata as metas do dia!", go = "glide" })
	end
	G.Glide = GL

	local function rollWind(): number
		return math.random(GL.WIND_MIN, GL.WIND_MAX)
	end

	-- estado: wind (vento do próximo lançamento), best (hoje), rec (recorde), got (metas de hoje), extra, last
	local function st(s)
		local d = s.glide
		if type(d) ~= "table" then
			d = { day = 0, used = 0, packs = 0, extra = 0, wind = rollWind(), best = 0, rec = 0, got = {}, tro = {}, last = nil, total = 0 }
			s.glide = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.packs, d.best, d.got = day, 0, 0, 0, {}
		end
		return d
	end
	G.glideState = st
	function G.glideFree(s): number
		return math.max(0, GL.FREE_DAY - st(s).used)
	end
	function G.glideThrows(s): number
		return G.glideFree(s) + st(s).extra
	end
	function G.glideHas(s, mid: string): boolean
		local m = GL.M_BY_ID[mid]
		return m ~= nil and st(s).rec >= m.need
	end
	function G.glideTargetReward(s, i: number)
		local t = GL.TARGETS[i]
		local hq = math.max(1, G.castle(s))
		local r: any = { gold = t.gold * hq, food = t.food * hq }
		if t.gems then
			r.gems = t.gems
		end
		return r
	end
	function G.glideTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in GL.TROPHIES do
			if d.rec >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.glideReady(s): number
		if G.castle(s) < GL.HQ then
			return 0
		end
		return G.glideThrows(s) + G.glideTrophies(s)
	end

	A.glideThrow = function(s, a)
		if G.castle(s) < GL.HQ then
			return "O Concurso de Aeromodelos libera no QG " .. GL.HQ
		end
		local d = st(s)
		local mid, aid = a and a.m, a and a.a
		if type(mid) ~= "string" or not GL.M_BY_ID[mid] or type(aid) ~= "string" or not GL.A_BY_ID[aid] then
			return "Escolha o modelo e o ângulo"
		end
		if not G.glideHas(s, mid) then
			return string.format("Faça %d m para liberar este modelo", GL.M_BY_ID[mid].need)
		end
		local fromFree = G.glideFree(s) > 0
		if not fromFree and d.extra <= 0 then
			return "Sem lançamentos agora: volte amanhã ou compre mais"
		end
		if fromFree then
			d.used += 1
		else
			d.extra -= 1
		end
		local wind = d.wind
		local dist = math.max(1, GL.dist(mid, aid, wind) + math.random(-GL.JITTER, GL.JITTER))
		d.total += 1
		d.best = math.max(d.best, dist)
		local rec = dist > d.rec
		if rec then
			d.rec = dist
			s.stats.glideBest = dist
		end
		local rew: any = {}
		local hits = {}
		for i, t in GL.TARGETS do
			if dist >= t.m and not d.got[tostring(i)] then
				d.got[tostring(i)] = true
				table.insert(hits, i)
				for k, v in G.glideTargetReward(s, i) do
					rew[k] = (rew[k] or 0) + v
				end
			end
		end
		d.last = { m = mid, a = aid, w = wind, d = dist }
		d.wind = rollWind()
		local res: any = { dist = dist, wind = wind, rec = rec, hits = hits, next = d.wind }
		if next(rew) then
			G.give(s, rew)
			res.rew = rew
		end
		if rec then
			emit(s, string.format("✈️ Recorde de aeromodelo: %d m!", dist), "good", false)
		end
		return nil, res
	end

	A.glideBuy = function(s)
		if G.castle(s) < GL.HQ then
			return "O Concurso de Aeromodelos libera no QG " .. GL.HQ
		end
		local d = st(s)
		if d.packs >= GL.MAX_PACKS then
			return string.format("Você já comprou os %d pacotes de hoje", GL.MAX_PACKS)
		end
		if (s.gems or 0) < GL.PACK_GEMS then
			return "Diamantes insuficientes"
		end
		s.gems -= GL.PACK_GEMS
		d.packs += 1
		d.extra += GL.PACK
		return nil, { extra = d.extra }
	end

	A.glideTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and GL.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.rec < t.n then
			return string.format("Faça %d m", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "✈️ Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= GL.HQ
		local text
		if not open then
			text = "Libera no QG " .. GL.HQ
		elseif G.glideTrophies(s) > 0 then
			text = "🏆 Troféu de aeromodelo pronto!"
		elseif G.glideThrows(s) > 0 then
			text = string.format("✈️ %d lançamento(s) · vento %s", G.glideThrows(s), GL.windText(st(s).wind))
		else
			text = "Volte amanhã para mais lançamentos"
		end
		table.insert(list, { id = "glide", ic = "✈️", name = "Concurso de Aeromodelos", hq = GL.HQ, open = open, ready = open and G.glideReady(s) > 0, text = text })
		return list
	end
end
