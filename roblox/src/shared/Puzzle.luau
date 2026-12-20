-- 7x Kingdom — Quebra-Cabeça do Cartógrafo (lógica pura, roda no servidor): um mapa rasgado em 3×3 peças, com uma
-- casa vazia. Toque numa peça vizinha da casa vazia para deslizá-la; monte a figura com poucos movimentos para ganhar
-- mais estrelas. O embaralhamento é feito AQUI andando a casa vazia ao acaso a partir da figura pronta (sempre tem
-- solução), e cada movimento é conferido aqui. Há várias figuras; cada partida nova escolhe uma.
local U = if script then require(script.Parent.Util) else require("./Util")

local PZ = {}
PZ.HQ = 8
PZ.N = 3
PZ.FREE_DAY = 2
PZ.EXTRA_GEMS, PZ.MAX_EXTRA = 10, 3
PZ.SCRAMBLE = 60 -- passos aleatórios da casa vazia
PZ.MAX_MOVES = 200 -- passou disso, a partida acaba sem prêmio
PZ.PICS = {
	{ name = "Vale do Castelo", tiles = { "🏔️", "☁️", "🏔️", "🌲", "🏰", "🌲", "🌾", "🛤️", "" } },
	{ name = "Porto da Baía", tiles = { "☀️", "🕊️", "☁️", "⛵", "🌊", "🚢", "🏖️", "⚓", "" } },
	{ name = "Campo de Batalha", tiles = { "✈️", "☁️", "🎈", "🪖", "🚩", "🐎", "🛡️", "💣", "" } },
	{ name = "Floresta Encantada", tiles = { "🌙", "⭐", "🦉", "🌳", "🦌", "🌳", "🍄", "🦊", "" } },
	{ name = "Ilha do Tesouro", tiles = { "🦜", "☀️", "🌴", "🌊", "🏝️", "🌊", "🐚", "💰", "" } },
}
PZ.TIERS = {
	{ max = 30, stars = 3, name = "Cartógrafo Mestre", gold = 900, food = 900, gems = 20 },
	{ max = 50, stars = 2, name = "Bom Navegador", gold = 600, food = 600, gems = 8 },
	{ max = PZ.MAX_MOVES, stars = 1, name = "Mapa Montado", gold = 350, food = 350 },
}
PZ.TROPHIES = {
	{ n = 3, ic = "🥉", name = "Aprendiz de Cartógrafo", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 15, ic = "🥈", name = "Desenhista de Mapas", rew = { gems = 120, items = { token = 1 } } },
	{ n = 50, ic = "🥇", name = "Mestre dos Mapas", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}

-- vizinhos (índices 1..9) de uma casa
function PZ.neighbors(i: number): { number }
	local n = PZ.N
	local r, c = (i - 1) // n, (i - 1) % n
	local out = {}
	if r > 0 then
		table.insert(out, i - n)
	end
	if r < n - 1 then
		table.insert(out, i + n)
	end
	if c > 0 then
		table.insert(out, i - 1)
	end
	if c < n - 1 then
		table.insert(out, i + 1)
	end
	return out
end

-- figura pronta: peças 1..8 nas casas 1..8 e a vazia (0) na 9
function PZ.solved(): { number }
	local b = {}
	for i = 1, PZ.N * PZ.N - 1 do
		b[i] = i
	end
	b[PZ.N * PZ.N] = 0
	return b
end

function PZ.isSolved(b: { number }): boolean
	for i = 1, #b - 1 do
		if b[i] ~= i then
			return false
		end
	end
	return b[#b] == 0
end

-- quantas peças já estão no lugar
function PZ.inPlace(b: { number }): number
	local n = 0
	for i, v in b do
		if v ~= 0 and v == i then
			n += 1
		end
	end
	return n
end

-- embaralha andando a casa vazia ao acaso (sem voltar no mesmo passo); nunca devolve a figura pronta
function PZ.scramble(rnd: (number, number) -> number): { number }
	local b = PZ.solved()
	for _ = 1, 20 do
		local e, prev = #b, -1
		for _ = 1, PZ.SCRAMBLE do
			local opts = {}
			for _, j in PZ.neighbors(e) do
				if j ~= prev then
					table.insert(opts, j)
				end
			end
			local j = opts[rnd(1, #opts)]
			b[e], b[j] = b[j], 0
			prev, e = e, j
		end
		if not PZ.isSolved(b) then
			return b
		end
	end
	b[1], b[2] = b[2], b[1] -- nunca chega aqui na prática
	return b
end

function PZ.tier(moves: number): number
	for i, t in PZ.TIERS do
		if moves <= t.max then
			return i
		end
	end
	return #PZ.TIERS
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "puzzle", name = "Quebra-Cabeça do Cartógrafo", text = "Mapas montados: %s", stat = "puzzleSolved", tiers = { 1, 10, 30, 80 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "puzzle" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = PZ.HQ, ic = "🧩", name = "Quebra-Cabeça do Cartógrafo", text = "Deslize as peças do mapa rasgado e monte a figura com poucos movimentos!", go = "puzzle" })
	end
	G.Puzzle = PZ

	-- estado: board (partida em andamento ou nil), moves, pic, solved, best (menos movimentos), tro, last
	local function st(s)
		local d = s.puzzle
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, board = nil, moves = 0, pic = 1, solved = 0, best = 0, tro = {}, last = nil }
			s.puzzle = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.puzzleState = st
	function G.puzzleFree(s): number
		return math.max(0, PZ.FREE_DAY - st(s).used)
	end
	function G.puzzleReward(s, tierIdx: number)
		local t = PZ.TIERS[tierIdx]
		local hq = math.max(1, G.castle(s))
		local r: any = { gold = t.gold * hq, food = t.food * hq }
		if t.gems then
			r.gems = t.gems
		end
		return r
	end
	function G.puzzleTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in PZ.TROPHIES do
			if d.solved >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.puzzleReady(s): number
		if G.castle(s) < PZ.HQ then
			return 0
		end
		local d = st(s)
		return (if d.board then 1 else G.puzzleFree(s)) + G.puzzleTrophies(s)
	end

	A.puzzleNew = function(s, a)
		if G.castle(s) < PZ.HQ then
			return "O Quebra-Cabeça libera no QG " .. PZ.HQ
		end
		local d = st(s)
		if d.board then
			return "Termine o mapa em andamento"
		end
		local paid = false
		if G.puzzleFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem mapas grátis hoje"
			end
			if d.paid >= PZ.MAX_EXTRA then
				return string.format("Você já montou os %d mapas extras de hoje", PZ.MAX_EXTRA)
			end
			if (s.gems or 0) < PZ.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= PZ.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		d.board = PZ.scramble(math.random)
		d.moves = 0
		d.pic = math.random(1, #PZ.PICS)
		return nil, { pic = d.pic }
	end

	A.puzzleMove = function(s, a)
		local d = st(s)
		local b = d.board
		if not b then
			return "Comece um mapa"
		end
		local i = a and a.i
		if type(i) ~= "number" or i ~= math.floor(i) or i < 1 or i > #b or b[i] == 0 then
			return "Escolha uma peça"
		end
		local e = table.find(b, 0) :: number
		if not table.find(PZ.neighbors(e), i) then
			return "Essa peça não está do lado da casa vazia"
		end
		b[e], b[i] = b[i], 0
		d.moves += 1
		local res: any = { moves = d.moves }
		if PZ.isSolved(b) then
			local ti = PZ.tier(d.moves)
			local rew = G.puzzleReward(s, ti)
			G.give(s, rew)
			d.solved += 1
			s.stats.puzzleSolved = d.solved
			if d.best == 0 or d.moves < d.best then
				d.best = d.moves
			end
			d.last = { pic = d.pic, moves = d.moves, stars = PZ.TIERS[ti].stars, win = true }
			d.board = nil
			res.done, res.win, res.stars, res.rew = true, true, PZ.TIERS[ti].stars, rew
			if ti == 1 then
				emit(s, string.format("🧩 Mapa montado em só %d movimentos!", d.moves), "good", false)
			end
		elseif d.moves >= PZ.MAX_MOVES then
			d.last = { pic = d.pic, moves = d.moves, stars = 0, win = false }
			d.board = nil
			res.done, res.win = true, false
		end
		return nil, res
	end

	A.puzzleQuit = function(s)
		local d = st(s)
		if not d.board then
			return "Nenhum mapa em andamento"
		end
		d.last = { pic = d.pic, moves = d.moves, stars = 0, win = false }
		d.board = nil
		return nil, {}
	end

	A.puzzleTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and PZ.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.solved < t.n then
			return string.format("Monte %d mapas", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🧩 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= PZ.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. PZ.HQ
		elseif G.puzzleTrophies(s) > 0 then
			text = "🏆 Troféu do Quebra-Cabeça pronto!"
		elseif d.board then
			text = string.format("🧩 Mapa em andamento: %d movimento(s)", d.moves)
		elseif G.puzzleFree(s) > 0 then
			text = string.format("🧩 %d mapa(s) grátis hoje", G.puzzleFree(s))
		else
			text = "Volte amanhã para mais mapas grátis"
		end
		table.insert(list, { id = "puzzle", ic = "🧩", name = "Quebra-Cabeça do Cartógrafo", hq = PZ.HQ, open = open, ready = open and G.puzzleReady(s) > 0, text = text })
		return list
	end
end
