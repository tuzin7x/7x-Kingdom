-- 7x Kingdom — Enigma dos Brasões (lógica pura, roda no servidor): um quadro de brasões em que cada fileira, cada
-- coluna e cada bloco tem todos os brasões uma vez só (4×4 para quem está começando, 6×6 para quem quer desafio).
-- O quadro é gerado AQUI, sempre com uma única solução; a solução fica em s._sudo e cada brasão colocado é conferido
-- aqui. Errou, perde um coração (são 3).
local U = if script then require(script.Parent.Util) else require("./Util")

local SU = {}
SU.HQ = 5
SU.FREE_DAY = 3
SU.EXTRA_GEMS, SU.MAX_EXTRA = 10, 3
SU.HEARTS = 3
SU.ICONS = { "🦅", "⚓", "⭐", "🛡️", "⚔️", "🎖️" }
-- n: lado; br, bc: fileiras e colunas de cada bloco; keep: quantos brasões já vêm no quadro (no mínimo)
SU.SIZES = {
	{ id = 4, name = "Recruta (4×4)", n = 4, br = 2, bc = 2, keep = 6, gold = 300, gems = { 10, 5, 0 } },
	{ id = 6, name = "Veterano (6×6)", n = 6, br = 2, bc = 3, keep = 14, gold = 800, gems = { 25, 12, 5 } },
}
SU.TROPHIES = {
	{ n = 3, ic = "🥉", name = "Decifrador de Brasões", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 15, ic = "🥈", name = "Mestre dos Brasões", rew = { gems = 120, items = { token = 1 } } },
	{ n = 50, ic = "🥇", name = "Arauto do Reino", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
SU.TIPS = {
	"Procure a fileira, coluna ou bloco que só tem uma casa vazia: o brasão que falta vai ali.",
	"Escolha um brasão e veja onde ele ainda não aparece em cada bloco.",
	"Se um brasão só cabe numa casa de uma fileira, é lá que ele fica, mesmo que a casa aceite outros.",
}

function SU.size(id: number)
	for _, z in SU.SIZES do
		if z.id == id then
			return z
		end
	end
	return nil
end

-- casas que "enxergam" a casa i (mesma fileira, coluna ou bloco)
function SU.peers(z, i: number): { number }
	local n = z.n
	local r, c = (i - 1) // n, (i - 1) % n
	local br, bc = (r // z.br) * z.br, (c // z.bc) * z.bc
	local seen: { [number]: boolean } = {}
	local out = {}
	local function add(j: number)
		if j ~= i and not seen[j] then
			seen[j] = true
			table.insert(out, j)
		end
	end
	for k = 0, n - 1 do
		add(r * n + k + 1)
		add(k * n + c + 1)
	end
	for rr = br, br + z.br - 1 do
		for cc = bc, bc + z.bc - 1 do
			add(rr * n + cc + 1)
		end
	end
	return out
end

-- o quadro está certo e completo?
function SU.valid(z, g: { number }): boolean
	for i = 1, z.n * z.n do
		local v = g[i]
		if type(v) ~= "number" or v < 1 or v > z.n then
			return false
		end
		for _, j in SU.peers(z, i) do
			if g[j] == v then
				return false
			end
		end
	end
	return true
end

-- quadro completo embaralhado (padrão-base + trocas que mantêm as regras)
function SU.full(z, rnd: (number, number) -> number): { number }
	local n, br, bc = z.n, z.br, z.bc
	local function shuffle(t: { number })
		for i = #t, 2, -1 do
			local j = rnd(1, i)
			t[i], t[j] = t[j], t[i]
		end
		return t
	end
	-- ordem das fileiras: embaralha as faixas e as fileiras dentro de cada faixa
	local rows = {}
	local bands = {}
	for b = 0, n // br - 1 do
		table.insert(bands, b)
	end
	shuffle(bands)
	for _, b in bands do
		local inside = {}
		for k = 0, br - 1 do
			table.insert(inside, b * br + k)
		end
		shuffle(inside)
		for _, r in inside do
			table.insert(rows, r)
		end
	end
	local cols = {}
	local stacks = {}
	for s = 0, n // bc - 1 do
		table.insert(stacks, s)
	end
	shuffle(stacks)
	for _, s in stacks do
		local inside = {}
		for k = 0, bc - 1 do
			table.insert(inside, s * bc + k)
		end
		shuffle(inside)
		for _, c in inside do
			table.insert(cols, c)
		end
	end
	local sym = {}
	for k = 1, n do
		sym[k] = k
	end
	shuffle(sym)
	local g = table.create(n * n, 0)
	for ri, r in rows do
		for ci, c in cols do
			-- padrão-base: (bc*(r%br) + r//br + c) % n
			local v = (bc * (r % br) + r // br + c) % n
			g[(ri - 1) * n + ci] = sym[v + 1]
		end
	end
	return g
end

-- conta soluções (para no limite)
function SU.count(z, g: { number }, limit: number): number
	local n = z.n
	local work = table.clone(g)
	local found = 0
	local peersCache = {}
	for i = 1, n * n do
		peersCache[i] = SU.peers(z, i)
	end
	local function solve(): boolean
		-- casa vazia com menos opções
		local bestI, bestOpts = nil, nil
		for i = 1, n * n do
			if work[i] == 0 then
				local used = {}
				for _, j in peersCache[i] do
					used[work[j]] = true
				end
				local opts = {}
				for v = 1, n do
					if not used[v] then
						table.insert(opts, v)
					end
				end
				if #opts == 0 then
					return false
				end
				if not bestOpts or #opts < #bestOpts then
					bestI, bestOpts = i, opts
				end
			end
		end
		if not bestI then
			found += 1
			return found >= limit
		end
		for _, v in bestOpts :: { number } do
			work[bestI :: number] = v
			if solve() then
				return true
			end
		end
		work[bestI :: number] = 0
		return false
	end
	solve()
	return found
end

-- quadro para jogar: tira brasões ao acaso enquanto a solução continuar única
function SU.puzzle(z, sol: { number }, rnd: (number, number) -> number): { number }
	local n = z.n
	local g = table.clone(sol)
	local order = {}
	for i = 1, n * n do
		order[i] = i
	end
	for i = #order, 2, -1 do
		local j = rnd(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local left = n * n
	for _, i in order do
		if left <= z.keep then
			break
		end
		local v = g[i]
		g[i] = 0
		if SU.count(z, g, 2) == 1 then
			left -= 1
		else
			g[i] = v
		end
	end
	return g
end

function SU.stars(hearts: number): number
	return math.clamp(hearts, 1, 3)
end

function SU.reward(z, stars: number, hq: number)
	hq = math.max(1, hq)
	local r: any = { gold = z.gold * hq, food = z.gold * hq }
	local gm = z.gems[4 - stars] or 0
	if gm > 0 then
		r.gems = gm
	end
	return r
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "sudoku", name = "Enigma dos Brasões", text = "Enigmas resolvidos: %s", stat = "sudokuSolved", tiers = { 1, 10, 30, 80 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "sudoku" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = SU.HQ, ic = "🛡️", name = "Enigma dos Brasões", text = "Complete o quadro sem repetir brasão na fileira, na coluna nem no bloco!", go = "sudoku" })
	end
	G.Sudoku = SU

	-- estado: game (partida ou nil): size, grid (0 = vazia), given (casas que já vieram), hearts, wrong (último erro)
	local function st(s)
		local d = s.sudoku
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, game = nil, solved = 0, perfect = 0, tro = {}, last = nil }
			s.sudoku = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.sudokuState = st
	function G.sudokuFree(s): number
		return math.max(0, SU.FREE_DAY - st(s).used)
	end
	function G.sudokuTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in SU.TROPHIES do
			if d.solved >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.sudokuReady(s): number
		if G.castle(s) < SU.HQ then
			return 0
		end
		local d = st(s)
		return (if d.game then 1 else G.sudokuFree(s)) + G.sudokuTrophies(s)
	end

	A.sudoNew = function(s, a)
		if G.castle(s) < SU.HQ then
			return "O Enigma dos Brasões libera no QG " .. SU.HQ
		end
		local d = st(s)
		if d.game then
			return "Termine o enigma em andamento"
		end
		local z = SU.size(a and a.size)
		if not z then
			return "Escolha o tamanho do quadro"
		end
		local paid = false
		if G.sudokuFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem enigmas grátis hoje"
			end
			if d.paid >= SU.MAX_EXTRA then
				return string.format("Você já fez os %d enigmas extras de hoje", SU.MAX_EXTRA)
			end
			if (s.gems or 0) < SU.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= SU.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		local sol = SU.full(z, math.random)
		local g = SU.puzzle(z, sol, math.random)
		local given = {}
		for i, v in g do
			given[i] = v ~= 0
		end
		d.game = { size = z.id, grid = g, given = given, hearts = SU.HEARTS, wrong = nil }
		s._sudo = { sol = sol }
		return nil, { size = z.id }
	end

	A.sudoPlace = function(s, a)
		local d = st(s)
		local gm = d.game
		local h = s._sudo
		if not gm or type(h) ~= "table" or not h.sol then
			return "Comece um enigma"
		end
		local z = SU.size(gm.size) :: any
		local i, v = a and a.i, a and a.v
		if type(i) ~= "number" or i ~= math.floor(i) or i < 1 or i > z.n * z.n then
			return "Escolha uma casa"
		end
		if type(v) ~= "number" or v ~= math.floor(v) or v < 1 or v > z.n then
			return "Escolha um brasão"
		end
		if gm.grid[i] ~= 0 then
			return "Essa casa já está preenchida"
		end
		local res: any = { i = i, v = v }
		if h.sol[i] ~= v then
			gm.hearts -= 1
			gm.wrong = i
			res.wrong = true
			res.hearts = gm.hearts
			if gm.hearts <= 0 then
				d.last = { size = gm.size, win = false }
				res.done, res.win, res.sol = true, false, U.copy(h.sol)
				d.game = nil
				s._sudo = nil
			end
			return nil, res
		end
		gm.grid[i] = v
		gm.wrong = nil
		for k = 1, z.n * z.n do
			if gm.grid[k] == 0 then
				return nil, res
			end
		end
		local stars = SU.stars(gm.hearts)
		local rew = SU.reward(z, stars, G.castle(s))
		G.give(s, rew)
		d.solved += 1
		if stars == 3 then
			d.perfect += 1
		end
		s.stats.sudokuSolved = d.solved
		d.last = { size = gm.size, win = true, stars = stars }
		d.game = nil
		s._sudo = nil
		res.done, res.win, res.stars, res.rew = true, true, stars, rew
		if stars == 3 and z.id == 6 then
			emit(s, "🛡️ Enigma 6×6 resolvido sem nenhum erro!", "good", false)
		end
		return nil, res
	end

	A.sudoQuit = function(s)
		local d = st(s)
		local gm = d.game
		if not gm then
			return "Nenhum enigma em andamento"
		end
		d.last = { size = gm.size, win = false }
		d.game = nil
		s._sudo = nil
		return nil, {}
	end

	A.sudoTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and SU.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.solved < t.n then
			return string.format("Resolva %d enigmas", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🛡️ Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= SU.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. SU.HQ
		elseif G.sudokuTrophies(s) > 0 then
			text = "🏆 Troféu do Enigma dos Brasões pronto!"
		elseif d.game then
			text = "🛡️ Enigma em andamento"
		elseif G.sudokuFree(s) > 0 then
			text = string.format("🛡️ %d enigma(s) grátis hoje", G.sudokuFree(s))
		else
			text = "Volte amanhã para mais enigmas grátis"
		end
		table.insert(list, { id = "sudoku", ic = "🛡️", name = "Enigma dos Brasões", hq = SU.HQ, open = open, ready = open and G.sudokuReady(s) > 0, text = text })
		return list
	end
end
