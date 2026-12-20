-- 7x Kingdom — Linha de Montagem (lógica pura, roda no servidor): quebra-cabeça de juntar peças num quadro 4×4.
-- Você desliza tudo para um lado; dois veículos iguais que se encontram viram o próximo da linha (bicicleta → moto
-- → jipe → ... → satélite). A cada movimento entra uma peça nova numa casa vazia, sorteada AQUI com as chances
-- mostradas no painel. A partida acaba quando não há mais movimento (ou quando você entrega); o prêmio depende do
-- melhor veículo montado. O tabuleiro fica no servidor; o cliente só manda a direção.
local U = if script then require(script.Parent.Util) else require("./Util")

local MG = {}
MG.HQ = 3
MG.N = 4
MG.FREE_DAY = 3
MG.EXTRA_GEMS = 10
MG.MAX_EXTRA = 3
MG.SPAWN2 = 0.1 -- chance da peça nova já vir como moto (nível 2)
-- a linha dos veículos (nível = posição)
MG.LINE = {
	{ ic = "🚲", name = "Bicicleta", col = "#d8cfc0" },
	{ ic = "🛵", name = "Motoneta", col = "#e8c47a" },
	{ ic = "🏍️", name = "Moto", col = "#f0a050" },
	{ ic = "🚙", name = "Jipe", col = "#e8784a" },
	{ ic = "🚚", name = "Caminhão", col = "#e05a4a" },
	{ ic = "🛡️", name = "Blindado", col = "#c8a040" },
	{ ic = "🚂", name = "Locomotiva", col = "#a8c040" },
	{ ic = "🚢", name = "Navio", col = "#4ac0a0" },
	{ ic = "✈️", name = "Avião", col = "#4aa0e0" },
	{ ic = "🚁", name = "Helicóptero", col = "#6a7ae8" },
	{ ic = "🚀", name = "Foguete", col = "#a86ae8" },
	{ ic = "🛰️", name = "Satélite", col = "#ffd75a" },
}
-- estrelas pelo melhor veículo (nível mínimo para 1, 2 e 3 estrelas)
MG.STARS = { 6, 8, 10 }
MG.GOLD, MG.FOOD = 150, 200 -- × nível do melhor veículo × nível do QG
MG.GEMS = { [9] = 5, [10] = 10, [11] = 25, [12] = 60 } -- diamantes por melhor veículo
MG.TROPHIES = {
	{ n = 8, ic = "🥉", name = "Mecânico de Linha", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 10, ic = "🥈", name = "Engenheiro-Chefe", rew = { gems = 120, items = { token = 1 } } },
	{ n = 12, ic = "🥇", name = "Mestre da Montagem", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
MG.DIRS = { up = true, down = true, left = true, right = true }

function MG.stars(best: number): number
	local n = 0
	for k, v in MG.STARS do
		if best >= v then
			n = k
		end
	end
	return n
end

-- índice da casa (linha r, coluna c), de 1 a 16
local function idx(r: number, c: number): number
	return (r - 1) * MG.N + c
end
MG.idx = idx

-- desliza uma fileira para o começo, juntando pares iguais uma vez; devolve fileira nova, pontos e maior junção
local function slideLine(line: { number }): ({ number }, number, number)
	local vals = {}
	for _, v in line do
		if v > 0 then
			table.insert(vals, v)
		end
	end
	local out, pts, top = {}, 0, 0
	local i = 1
	while i <= #vals do
		if i < #vals and vals[i] == vals[i + 1] and vals[i] < #MG.LINE then
			local nv = vals[i] + 1
			table.insert(out, nv)
			pts += 2 ^ nv
			top = math.max(top, nv)
			i += 2
		else
			table.insert(out, vals[i])
			i += 1
		end
	end
	while #out < #line do
		table.insert(out, 0)
	end
	return out, pts, top
end
MG.slideLine = slideLine

-- aplica um movimento num tabuleiro (16 números; 0 = vazio). Devolve tabuleiro novo, se mudou, pontos e maior junção
function MG.move(grid: { number }, dir: string): ({ number }, boolean, number, number)
	local N = MG.N
	local g = table.clone(grid)
	local moved, pts, top = false, 0, 0
	for k = 1, N do
		local cells = {}
		for j = 1, N do
			local r, c
			if dir == "left" then
				r, c = k, j
			elseif dir == "right" then
				r, c = k, N + 1 - j
			elseif dir == "up" then
				r, c = j, k
			else
				r, c = N + 1 - j, k
			end
			table.insert(cells, idx(r, c))
		end
		local line = {}
		for _, ci in cells do
			table.insert(line, g[ci])
		end
		local nl, p, t = slideLine(line)
		for j, ci in cells do
			if g[ci] ~= nl[j] then
				moved = true
			end
			g[ci] = nl[j]
		end
		pts += p
		top = math.max(top, t)
	end
	return g, moved, pts, top
end

function MG.canMove(grid: { number }): boolean
	for _, d in { "up", "down", "left", "right" } do
		local _, moved = MG.move(grid, d)
		if moved then
			return true
		end
	end
	return false
end

-- põe uma peça nova numa casa vazia (rnd para os testes); devolve a casa
function MG.spawn(grid: { number }, rnd: (() -> number)?): number?
	local r = rnd or math.random
	local empty = {}
	for i, v in grid do
		if v == 0 then
			table.insert(empty, i)
		end
	end
	if #empty == 0 then
		return nil
	end
	local i = empty[math.clamp(math.floor(r() * #empty) + 1, 1, #empty)]
	grid[i] = (r() < MG.SPAWN2) and 2 or 1
	return i
end

function MG.best(grid: { number }): number
	local b = 0
	for _, v in grid do
		b = math.max(b, v)
	end
	return b
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "merge", name = "Linha de Montagem", text = "Melhor veículo montado: nível %s", stat = "mergeBest", tiers = { 6, 8, 10, 12 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "merge" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = MG.HQ, ic = "🔧", name = "Linha de Montagem", text = "Deslize as peças e junte veículos iguais: da bicicleta ao satélite!", go = "merge" })
	end
	G.Merge = MG

	-- estado: play, grid, score, moves, new (casa da última peça), top (maior veículo já montado), last (fim)
	local function st(s)
		local d = s.merge
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, play = false, grid = {}, score = 0, moves = 0, new = 0, games = 0, top = 0, hi = 0, got = {}, seen = {}, tro = {}, last = nil }
			s.merge = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.mergeState = st
	function G.mergeFree(s): number
		return math.max(0, MG.FREE_DAY - st(s).used)
	end
	function G.mergeTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in MG.TROPHIES do
			if d.top >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.mergeReady(s): number
		if G.castle(s) < MG.HQ then
			return 0
		end
		local d = st(s)
		return (d.play and 1 or 0) + (d.play and 0 or G.mergeFree(s)) + G.mergeTrophies(s)
	end
	function G.mergeReward(s, best: number)
		local hq = math.max(1, G.castle(s))
		local rew: any = { gold = MG.GOLD * best * hq, food = MG.FOOD * best * hq }
		local gm = 0
		for lvl, g in MG.GEMS do
			if best >= lvl then
				gm = math.max(gm, g)
			end
		end
		if gm > 0 then
			rew.gems = gm
		end
		return rew
	end

	-- fim da partida: paga pelo melhor veículo
	local function finish(s, d, why: string)
		local best = MG.best(d.grid)
		local stars = MG.stars(best)
		local rew = G.mergeReward(s, best)
		G.give(s, rew)
		d.play = false
		d.games += 1
		d.hi = math.max(d.hi, d.score)
		d.last = { best = best, score = d.score, stars = stars, rew = rew, why = why }
		local lv = MG.LINE[best]
		emit(s, string.format("🔧 Linha de Montagem: %s %s montado!", lv.ic, lv.name), "good", stars >= 3)
		return { done = true, best = best, stars = stars, rew = rew, score = d.score }
	end

	A.mergeNew = function(s, a)
		if G.castle(s) < MG.HQ then
			return "A Linha de Montagem libera no QG " .. MG.HQ
		end
		local d = st(s)
		if d.play then
			return "Termine a partida atual primeiro"
		end
		local paid = false
		if G.mergeFree(s) <= 0 then
			if not (a and a.paid) then
				return "Sem partidas grátis hoje"
			end
			if d.paid >= MG.MAX_EXTRA then
				return string.format("Você já jogou as %d partidas extras de hoje", MG.MAX_EXTRA)
			end
			if (s.gems or 0) < MG.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			s.gems -= MG.EXTRA_GEMS
			d.paid += 1
			paid = true
		else
			d.used += 1
		end
		local g = {}
		for i = 1, MG.N * MG.N do
			g[i] = 0
		end
		MG.spawn(g)
		d.new = MG.spawn(g) or 0
		d.grid, d.score, d.moves, d.play, d.last = g, 0, 0, true, nil
		for _, v in g do
			if v > 0 then
				d.seen[tostring(v)] = true
			end
		end
		return nil, { paid = paid }
	end

	A.mergeMove = function(s, a)
		if G.castle(s) < MG.HQ then
			return "A Linha de Montagem libera no QG " .. MG.HQ
		end
		local d = st(s)
		if not d.play then
			return "Comece uma partida"
		end
		local dir = a and a.dir
		if type(dir) ~= "string" or not MG.DIRS[dir] then
			return "Direção inválida"
		end
		local g, moved, pts, top = MG.move(d.grid, dir)
		if not moved then
			return nil, { moved = false }
		end
		d.new = MG.spawn(g) or 0
		d.grid = g
		d.score += pts
		d.moves += 1
		local fresh = nil
		for _, v in g do
			if v > 0 and not d.seen[tostring(v)] then
				d.seen[tostring(v)] = true
				if v >= 4 then
					fresh = v
				end
			end
		end
		local best = MG.best(g)
		if best > d.top then
			d.top = best
			s.stats.mergeBest = best
		end
		local r: any = { moved = true, pts = pts, top = top, fresh = fresh }
		if not MG.canMove(g) then
			local f = finish(s, d, "full")
			for k, v in f do
				r[k] = v
			end
		end
		return nil, r
	end

	A.mergeStop = function(s)
		local d = st(s)
		if not d.play then
			return "Nenhuma partida em andamento"
		end
		return nil, finish(s, d, "stop")
	end

	A.mergeTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and MG.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.top < t.n then
			return string.format("Monte um veículo de nível %d", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🔧 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= MG.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. MG.HQ
		elseif G.mergeTrophies(s) > 0 then
			text = "🏆 Troféu da linha de montagem pronto!"
		elseif d.play then
			text = string.format("🔧 Partida em andamento · %d pontos", d.score)
		elseif G.mergeFree(s) > 0 then
			text = string.format("🔧 %d partida(s) grátis hoje", G.mergeFree(s))
		else
			text = "Volte amanhã para novas partidas"
		end
		table.insert(list, { id = "merge", ic = "🔧", name = "Linha de Montagem", hq = MG.HQ, open = open, ready = open and G.mergeReady(s) > 0, text = text })
		return list
	end
end
