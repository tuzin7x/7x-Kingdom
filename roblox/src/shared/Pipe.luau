-- 7x Kingdom — Oleoduto do Reino (lógica pura, roda no servidor): um quadro 5×5 de canos girados. O poço fica na
-- borda esquerda; toque num cano para girá-lo e faça o petróleo chegar a todos os canos. O quadro é gerado AQUI a
-- partir de uma rede de canos que passa por todas as casas (sempre tem solução) e depois cada cano é girado ao acaso.
-- Cada giro é conferido aqui; menos giros = mais estrelas.
local U = if script then require(script.Parent.Util) else require("./Util")

local PI = {}
PI.HQ = 6
PI.N = 5
PI.SRC = 3 -- fileira do poço (na borda esquerda)
PI.FREE_DAY = 3
PI.EXTRA_GEMS, PI.MAX_EXTRA = 10, 3
PI.MAX_MOVES = 150
-- lados: 1 = cima, 2 = direita, 4 = baixo, 8 = esquerda
PI.UP, PI.RIGHT, PI.DOWN, PI.LEFT = 1, 2, 4, 8
-- estrelas: giros além do mínimo
PI.TIERS = {
	{ extra = 4, stars = 3, name = "Engenheiro-Chefe", gold = 700, gems = 15 },
	{ extra = 14, stars = 2, name = "Encanador Habilidoso", gold = 500, gems = 6 },
	{ extra = PI.MAX_MOVES, stars = 1, name = "Petróleo Chegou", gold = 300 },
}
PI.TROPHIES = {
	{ n = 3, ic = "🥉", name = "Aprendiz de Encanador", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 15, ic = "🥈", name = "Mestre dos Canos", rew = { gems = 120, items = { token = 1 } } },
	{ n = 50, ic = "🥇", name = "Barão do Petróleo", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
PI.TIPS = {
	"Comece pelos cantos e pelas bordas: um cano ali tem poucas posições possíveis.",
	"Ponta de cano (só uma saída) nunca aponta para a borda do quadro.",
	"Siga o petróleo a partir do poço: cano aceso já está ligado.",
}

local function rc(i: number): (number, number)
	return (i - 1) // PI.N, (i - 1) % PI.N
end
local function idx(r: number, c: number): number
	return r * PI.N + c + 1
end
PI.rc, PI.idx = rc, idx

-- gira 90° no sentido do relógio
function PI.rot(m: number): number
	return bit32.band(bit32.bor(bit32.lshift(m, 1), bit32.rshift(m, 3)), 15)
end

local OPP = { [1] = 4, [2] = 8, [4] = 1, [8] = 2 }
local STEP = { [1] = { -1, 0 }, [2] = { 0, 1 }, [4] = { 1, 0 }, [8] = { 0, -1 } }

-- casas acesas a partir do poço (o poço entra pela esquerda da casa (SRC, 1))
function PI.lit(b: { number }): { [number]: boolean }
	local start = idx(PI.SRC - 1, 0)
	local on: { [number]: boolean } = {}
	if bit32.band(b[start], PI.LEFT) == 0 then
		return on
	end
	local stack = { start }
	on[start] = true
	while #stack > 0 do
		local i = table.remove(stack) :: number
		local r, c = rc(i)
		for side, d in STEP do
			if bit32.band(b[i], side) ~= 0 then
				local rr, cc = r + d[1], c + d[2]
				if rr >= 0 and rr < PI.N and cc >= 0 and cc < PI.N then
					local j = idx(rr, cc)
					if not on[j] and bit32.band(b[j], OPP[side]) ~= 0 then
						on[j] = true
						table.insert(stack, j)
					end
				end
			end
		end
	end
	return on
end

function PI.solved(b: { number }): boolean
	local on = PI.lit(b)
	for i = 1, PI.N * PI.N do
		if not on[i] then
			return false
		end
	end
	return true
end

-- rede de canos por todas as casas (árvore aleatória a partir do poço)
function PI.network(rnd: (number, number) -> number): { number }
	local n = PI.N
	local b = table.create(n * n, 0)
	local seen: { [number]: boolean } = {}
	local start = idx(PI.SRC - 1, 0)
	b[start] = PI.LEFT
	seen[start] = true
	local frontier = { start }
	-- crescimento aleatório: escolhe uma casa da rede e liga a um vizinho livre
	while #frontier > 0 do
		local k = rnd(1, #frontier)
		local i = frontier[k]
		local r, c = rc(i)
		local opts = {}
		for side, d in STEP do
			local rr, cc = r + d[1], c + d[2]
			if rr >= 0 and rr < n and cc >= 0 and cc < n and not seen[idx(rr, cc)] then
				table.insert(opts, side)
			end
		end
		if #opts == 0 then
			table.remove(frontier, k)
		else
			local side = opts[rnd(1, #opts)]
			local d = STEP[side]
			local j = idx(r + d[1], c + d[2])
			b[i] = bit32.bor(b[i], side)
			b[j] = bit32.bor(b[j], OPP[side])
			seen[j] = true
			table.insert(frontier, j)
		end
	end
	return b
end

-- giros mínimos para levar a peça "from" até "to"
function PI.turns(from: number, to: number): number
	local m = from
	for k = 0, 3 do
		if m == to then
			return k
		end
		m = PI.rot(m)
	end
	return 0
end

-- quadro embaralhado: gira cada cano 0 a 3 vezes; devolve o quadro e os giros mínimos para voltar
function PI.scramble(sol: { number }, rnd: (number, number) -> number): ({ number }, number)
	for _ = 1, 30 do
		local b = {}
		local need = 0
		for i, m in sol do
			local x = m
			for _ = 1, rnd(0, 3) do
				x = PI.rot(x)
			end
			b[i] = x
			need += PI.turns(x, m)
		end
		if not PI.solved(b) and need >= 6 then
			return b, need
		end
	end
	local b = table.clone(sol)
	b[1] = PI.rot(b[1])
	return b, PI.turns(b[1], sol[1])
end

function PI.tier(moves: number, min: number): number
	for i, t in PI.TIERS do
		if moves - min <= t.extra then
			return i
		end
	end
	return #PI.TIERS
end

function PI.reward(ti: number, hq: number)
	local t = PI.TIERS[ti]
	hq = math.max(1, hq)
	local r: any = { gold = t.gold * hq, food = t.gold * hq }
	if t.gems then
		r.gems = t.gems
	end
	return r
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "pipe", name = "Oleoduto do Reino", text = "Oleodutos ligados: %s", stat = "pipeSolved", tiers = { 1, 10, 30, 80 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "pipe" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = PI.HQ, ic = "🛢️", name = "Oleoduto do Reino", text = "Gire os canos e faça o petróleo chegar a todo o quadro!", go = "pipe" })
	end
	G.Pipe = PI

	-- estado: board (partida ou nil), moves, min (giros mínimos), solved, best (menor sobra), tro, last
	local function st(s)
		local d = s.pipe
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, board = nil, moves = 0, min = 0, solved = 0, best = -1, tro = {}, last = nil }
			s.pipe = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.pipeState = st
	function G.pipeFree(s): number
		return math.max(0, PI.FREE_DAY - st(s).used)
	end
	function G.pipeTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in PI.TROPHIES do
			if d.solved >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.pipeReady(s): number
		if G.castle(s) < PI.HQ then
			return 0
		end
		local d = st(s)
		return (if d.board then 1 else G.pipeFree(s)) + G.pipeTrophies(s)
	end

	A.pipeNew = function(s, a)
		if G.castle(s) < PI.HQ then
			return "O Oleoduto libera no QG " .. PI.HQ
		end
		local d = st(s)
		if d.board then
			return "Termine o oleoduto em andamento"
		end
		local paid = false
		if G.pipeFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem oleodutos grátis hoje"
			end
			if d.paid >= PI.MAX_EXTRA then
				return string.format("Você já fez os %d oleodutos extras de hoje", PI.MAX_EXTRA)
			end
			if (s.gems or 0) < PI.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= PI.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		local sol = PI.network(math.random)
		local b, need = PI.scramble(sol, math.random)
		d.board, d.moves, d.min = b, 0, need
		return nil, { min = need }
	end

	A.pipeTurn = function(s, a)
		local d = st(s)
		local b = d.board
		if not b then
			return "Comece um oleoduto"
		end
		local i = a and a.i
		if type(i) ~= "number" or i ~= math.floor(i) or i < 1 or i > PI.N * PI.N then
			return "Escolha um cano"
		end
		b[i] = PI.rot(b[i])
		d.moves += 1
		local res: any = { i = i, moves = d.moves }
		if PI.solved(b) then
			local ti = PI.tier(d.moves, d.min)
			local rew = PI.reward(ti, G.castle(s))
			G.give(s, rew)
			d.solved += 1
			s.stats.pipeSolved = d.solved
			local over = math.max(0, d.moves - d.min)
			if d.best < 0 or over < d.best then
				d.best = over
			end
			d.last = { win = true, stars = PI.TIERS[ti].stars, moves = d.moves, board = table.clone(b) }
			d.board = nil
			res.done, res.win, res.stars, res.rew = true, true, PI.TIERS[ti].stars, rew
			if ti == 1 then
				emit(s, string.format("🛢️ Oleoduto ligado com só %d giros!", d.moves), "good", false)
			end
		elseif d.moves >= PI.MAX_MOVES then
			d.last = { win = false, moves = d.moves }
			d.board = nil
			res.done, res.win = true, false
		end
		return nil, res
	end

	A.pipeQuit = function(s)
		local d = st(s)
		if not d.board then
			return "Nenhum oleoduto em andamento"
		end
		d.last = { win = false, moves = d.moves }
		d.board = nil
		return nil, {}
	end

	A.pipeTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and PI.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.solved < t.n then
			return string.format("Ligue %d oleodutos", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🛢️ Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= PI.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. PI.HQ
		elseif G.pipeTrophies(s) > 0 then
			text = "🏆 Troféu do Oleoduto pronto!"
		elseif d.board then
			text = string.format("🛢️ Oleoduto em andamento: %d giro(s)", d.moves)
		elseif G.pipeFree(s) > 0 then
			text = string.format("🛢️ %d oleoduto(s) grátis hoje", G.pipeFree(s))
		else
			text = "Volte amanhã para mais oleodutos grátis"
		end
		table.insert(list, { id = "pipe", ic = "🛢️", name = "Oleoduto do Reino", hq = PI.HQ, open = open, ready = open and G.pipeReady(s) > 0, text = text })
		return list
	end
end
