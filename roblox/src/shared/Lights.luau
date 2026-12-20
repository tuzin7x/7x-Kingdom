-- 7x Kingdom — Luzes da Árvore (lógica pura, roda no servidor; só no Natal, 15/12 a 6/1): uma árvore de 24
-- lâmpadas. Tocar numa lâmpada troca ela e as vizinhas (cima, baixo, esquerda, direita) entre acesa e apagada; a
-- árvore fica pronta quando todas acendem. O quadro sai da árvore toda acesa com toques ao acaso (sempre tem solução)
-- e o mínimo de toques é calculado AQUI (eliminação de Gauss em GF(2)). Cada árvore acesa pendura um enfeite na
-- Árvore de Natal da cidade; com 24 enfeites na temporada, a estrela do topo acende e dá um prêmio grande.
local U = if script then require(script.Parent.Util) else require("./Util")

local LT = {}
LT.HQ = 3
LT.FREE_DAY = 3
LT.EXTRA_GEMS, LT.MAX_EXTRA = 10, 3
LT.MAX_TAPS = 100
-- formato da árvore: fileira → colunas (de 0 a 6) com lâmpada
LT.SHAPE = { { 3, 3 }, { 2, 4 }, { 1, 5 }, { 2, 4 }, { 1, 5 }, { 0, 6 } }
LT.W = 7
LT.LEVELS = {
	{ id = 1, name = "Pisca-Pisca", taps = 3, gold = 300 },
	{ id = 2, name = "Cordão Dourado", taps = 6, gold = 600, gems = 6 },
	{ id = 3, name = "Grande Iluminação", taps = 10, gold = 1000, gems = 15 },
}
LT.GOAL = 24 -- enfeites na temporada para a estrela do topo
LT.STAR_REW = { gems = 200, items = { token = 2, sp60 = 3 } }
LT.TROPHIES = {
	{ n = 3, ic = "🥉", name = "Ajudante de Natal", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 15, ic = "🥈", name = "Eletricista do Reino", rew = { gems = 120, items = { token = 1 } } },
	{ n = 50, ic = "🥇", name = "Mestre das Luzes", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
LT.TIPS = {
	"Tocar duas vezes na mesma lâmpada desfaz o toque: nunca vale a pena.",
	"A ordem dos toques não importa, só quais lâmpadas você tocou.",
	"Acenda de cima para baixo: toque logo abaixo de cada lâmpada apagada.",
}

-- casas da árvore: lista de {r, c} e índice por posição
LT.cells = {} :: { { number } }
LT.at = {} :: { [number]: number }
for r, span in LT.SHAPE do
	for c = span[1], span[2] do
		table.insert(LT.cells, { r, c })
		LT.at[r * 10 + c] = #LT.cells
	end
end
LT.N = #LT.cells

-- lâmpadas que mudam ao tocar na casa i (ela mesma e as vizinhas)
function LT.hits(i: number): { number }
	local rc = LT.cells[i]
	local out = { i }
	for _, d in { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } } do
		local j = LT.at[(rc[1] + d[1]) * 10 + rc[2] + d[2]]
		if j then
			table.insert(out, j)
		end
	end
	return out
end

function LT.tap(b: { boolean }, i: number)
	for _, j in LT.hits(i) do
		b[j] = not b[j]
	end
end

function LT.allOn(b: { boolean }): boolean
	for i = 1, LT.N do
		if not b[i] then
			return false
		end
	end
	return true
end

-- menor número de toques para acender tudo (GF(2): resolve A·x = apagadas e testa o núcleo)
function LT.minTaps(b: { boolean }): number
	local n = LT.N
	-- matriz aumentada: linha j = lâmpada j; coluna i = toque i
	local rows = {}
	for j = 1, n do
		local row = table.create(n + 1, 0)
		rows[j] = row
	end
	for i = 1, n do
		for _, j in LT.hits(i) do
			rows[j][i] = 1
		end
	end
	for j = 1, n do
		rows[j][n + 1] = if b[j] then 0 else 1
	end
	local pivCol = {}
	local r = 1
	for col = 1, n do
		local p = nil
		for k = r, n do
			if rows[k][col] == 1 then
				p = k
				break
			end
		end
		if p then
			rows[r], rows[p] = rows[p], rows[r]
			for k = 1, n do
				if k ~= r and rows[k][col] == 1 then
					for cc = col, n + 1 do
						rows[k][cc] = bit32.bxor(rows[k][cc], rows[r][cc])
					end
				end
			end
			pivCol[r] = col
			r += 1
		end
	end
	local rank = r - 1
	for k = rank + 1, n do
		if rows[k][n + 1] == 1 then
			return -1 -- sem solução
		end
	end
	local isPiv = {}
	for k = 1, rank do
		isPiv[pivCol[k]] = k
	end
	local free = {}
	for col = 1, n do
		if not isPiv[col] then
			table.insert(free, col)
		end
	end
	local best = math.huge
	for mask = 0, 2 ^ #free - 1 do
		local x = table.create(n, 0)
		for f, col in free do
			x[col] = bit32.band(bit32.rshift(mask, f - 1), 1)
		end
		local w = 0
		for k = 1, rank do
			local v = rows[k][n + 1]
			for _, col in free do
				if rows[k][col] == 1 then
					v = bit32.bxor(v, x[col])
				end
			end
			x[pivCol[k]] = v
		end
		for i = 1, n do
			w += x[i]
		end
		best = math.min(best, w)
	end
	return best
end

-- árvore embaralhada: toques distintos ao acaso a partir de tudo aceso; devolve o quadro e o mínimo
function LT.scramble(taps: number, rnd: (number, number) -> number): ({ boolean }, number)
	for _ = 1, 40 do
		local b = table.create(LT.N, true)
		local used = {}
		local k = 0
		while k < taps do
			local i = rnd(1, LT.N)
			if not used[i] then
				used[i] = true
				LT.tap(b, i)
				k += 1
			end
		end
		local mn = LT.minTaps(b)
		if mn >= math.max(1, taps - 2) then
			return b, mn
		end
	end
	local b = table.create(LT.N, true)
	LT.tap(b, 1)
	return b, 1
end

function LT.stars(taps: number, mn: number): number
	if taps <= mn then
		return 3
	elseif taps <= mn + 4 then
		return 2
	end
	return 1
end

function LT.reward(lvl: number, stars: number, hq: number)
	local L = LT.LEVELS[lvl]
	hq = math.max(1, hq)
	local mult = ({ 0.5, 0.75, 1 })[stars] or 0.5
	local r: any = { gold = math.floor(L.gold * hq * mult), food = math.floor(L.gold * hq * mult) }
	if L.gems and stars == 3 then
		r.gems = L.gems
	end
	return r
end

-- temporada: o Natal que começa em dezembro (janeiro conta para o ano anterior)
function LT.season(t: number): number
	local d = os.date("!*t", math.floor(t)) :: any
	return if d.month == 1 then d.year - 1 else d.year
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "lights", name = "Luzes da Árvore", text = "Árvores acesas: %s", stat = "lightsSolved", tiers = { 1, 10, 30, 80 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "lights" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = LT.HQ, ic = "🎄", name = "Luzes da Árvore", text = "No Natal, acenda todas as lâmpadas da árvore e enfeite a Árvore de Natal da cidade!", go = "lights" })
	end
	G.Lights = LT

	-- estado: game {lvl, b, taps, min} ou nil; season/hung = enfeites da temporada; star = estrela do topo pega
	local function st(s)
		local d = s.lights
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, game = nil, season = 0, hung = 0, star = false, solved = 0, tro = {}, last = nil }
			s.lights = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		local sea = LT.season(G.now())
		if d.season ~= sea then
			d.season, d.hung, d.star = sea, 0, false
		end
		return d
	end
	G.lightsState = st
	function G.lightsFree(s): number
		return math.max(0, LT.FREE_DAY - st(s).used)
	end
	function G.lightsTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in LT.TROPHIES do
			if d.solved >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		if d.hung >= LT.GOAL and not d.star then
			n += 1
		end
		return n
	end
	function G.lightsReady(s): number
		if G.castle(s) < LT.HQ or not G.xmasOn() then
			return 0
		end
		local d = st(s)
		return (if d.game then 1 else G.lightsFree(s)) + G.lightsTrophies(s)
	end

	A.lightsNew = function(s, a)
		if G.castle(s) < LT.HQ then
			return "As Luzes da Árvore liberam no QG " .. LT.HQ
		end
		if not G.xmasOn() then
			return "As Luzes da Árvore voltam no Natal"
		end
		local d = st(s)
		if d.game then
			return "Termine a árvore em andamento"
		end
		local lvl = a and a.lvl
		local L = type(lvl) == "number" and LT.LEVELS[lvl]
		if not L then
			return "Escolha o nível"
		end
		local paid = false
		if G.lightsFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem árvores grátis hoje"
			end
			if d.paid >= LT.MAX_EXTRA then
				return string.format("Você já fez as %d árvores extras de hoje", LT.MAX_EXTRA)
			end
			if (s.gems or 0) < LT.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= LT.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		local b, mn = LT.scramble(L.taps, math.random)
		d.game = { lvl = lvl, b = b, taps = 0, min = mn }
		return nil, { min = mn }
	end

	A.lightsTap = function(s, a)
		local d = st(s)
		local gm = d.game
		if not gm then
			return "Comece uma árvore"
		end
		local i = a and a.i
		if type(i) ~= "number" or i ~= math.floor(i) or i < 1 or i > LT.N then
			return "Escolha uma lâmpada"
		end
		LT.tap(gm.b, i)
		gm.taps += 1
		local res: any = { i = i, taps = gm.taps }
		if LT.allOn(gm.b) then
			local stars = LT.stars(gm.taps, gm.min)
			local rew = LT.reward(gm.lvl, stars, G.castle(s))
			G.give(s, rew)
			d.solved += 1
			s.stats.lightsSolved = d.solved
			if d.hung < LT.GOAL then
				d.hung += 1
			end
			d.last = { win = true, lvl = gm.lvl, stars = stars, taps = gm.taps }
			d.game = nil
			res.done, res.win, res.stars, res.rew, res.hung = true, true, stars, rew, d.hung
			if d.hung == LT.GOAL and not d.star then
				emit(s, "🌟 A Árvore de Natal da cidade está completa: pegue a estrela do topo!", "good", true)
			end
		elseif gm.taps >= LT.MAX_TAPS then
			d.last = { win = false, lvl = gm.lvl, taps = gm.taps }
			d.game = nil
			res.done, res.win = true, false
		end
		return nil, res
	end

	A.lightsQuit = function(s)
		local d = st(s)
		if not d.game then
			return "Nenhuma árvore em andamento"
		end
		d.last = { win = false, lvl = d.game.lvl, taps = d.game.taps }
		d.game = nil
		return nil, {}
	end

	-- estrela do topo: 24 enfeites na temporada
	A.lightsStar = function(s)
		local d = st(s)
		if d.star then
			return "Você já pegou a estrela desta temporada"
		end
		if d.hung < LT.GOAL then
			return string.format("Pendure %d enfeites na árvore da cidade", LT.GOAL)
		end
		d.star = true
		local rew = U.copy(LT.STAR_REW)
		G.give(s, rew)
		emit(s, "🌟 Estrela do topo acesa na Árvore de Natal!", "good", true)
		return nil, { rew = rew }
	end

	A.lightsTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and LT.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.solved < t.n then
			return string.format("Acenda %d árvores", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🎄 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades (só aparece no Natal)
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		if not G.xmasOn() then
			return list
		end
		local open = G.castle(s) >= LT.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. LT.HQ
		elseif G.lightsTrophies(s) > 0 then
			text = if d.hung >= LT.GOAL and not d.star then "🌟 Estrela do topo pronta!" else "🏆 Troféu das Luzes pronto!"
		elseif d.game then
			text = string.format("🎄 Árvore em andamento: %d toque(s)", d.game.taps)
		elseif G.lightsFree(s) > 0 then
			text = string.format("🎄 %d árvore(s) grátis hoje · enfeites: %d/%d", G.lightsFree(s), d.hung, LT.GOAL)
		else
			text = "Volte amanhã para mais árvores grátis"
		end
		table.insert(list, { id = "lights", ic = "🎄", name = "Luzes da Árvore", hq = LT.HQ, open = open, ready = open and G.lightsReady(s) > 0, text = text })
		return list
	end
end
