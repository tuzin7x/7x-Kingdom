-- 7x Kingdom — Torres do Depósito (lógica pura, roda no servidor): pilhas de caixas de munição em 3 plataformas.
-- Leve a pilha inteira da primeira para a última movendo uma caixa por vez, sem nunca pôr caixa maior sobre caixa
-- menor (como a Torre de Hanói). Cada movimento é conferido AQUI; o mínimo possível é 2^n − 1 e as estrelas saem dos
-- movimentos a mais. Cada nível vencido libera o próximo, com mais caixas e prêmio maior.
local U = if script then require(script.Parent.Util) else require("./Util")

local DP = {}
DP.HQ = 4
DP.FREE_DAY = 3
DP.EXTRA_GEMS, DP.MAX_EXTRA = 10, 3
DP.LEVELS = {
	{ n = 3, name = "Recruta", gold = 250 },
	{ n = 4, name = "Cabo", gold = 450 },
	{ n = 5, name = "Sargento", gold = 750, gems = 5 },
	{ n = 6, name = "Capitão", gold = 1200, gems = 12 },
}
-- estrelas: 3 no mínimo exato, 2 até 50% a mais, 1 no resto
DP.SLACK2 = 0.5
DP.TROPHIES = {
	{ n = 3, ic = "🥉", name = "Carregador do Quartel", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 15, ic = "🥈", name = "Mestre do Depósito", rew = { gems = 120, items = { token = 1 } } },
	{ n = 50, ic = "🥇", name = "Intendente-Geral", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
DP.TIPS = {
	"A menor caixa anda a cada dois movimentos, sempre na mesma direção.",
	"Para mover a pilha de baixo, primeiro tire de cima todas as caixas menores.",
	"Com número ímpar de caixas, comece levando a menor direto para a última plataforma.",
}

function DP.min(n: number): number
	return 2 ^ n - 1
end

function DP.level(i: any)
	return if type(i) == "number" then DP.LEVELS[i] else nil
end

function DP.stars(moves: number, n: number): number
	local mn = DP.min(n)
	if moves <= mn then
		return 3
	elseif moves <= math.floor(mn * (1 + DP.SLACK2)) then
		return 2
	end
	return 1
end

function DP.maxMoves(n: number): number
	return DP.min(n) * 6
end

function DP.reward(li: number, stars: number, hq: number)
	local L = DP.LEVELS[li]
	hq = math.max(1, hq)
	local mult = ({ 0.5, 0.75, 1 })[stars] or 0.5
	local r: any = { gold = math.floor(L.gold * hq * mult), food = math.floor(L.gold * hq * mult) }
	if L.gems and stars == 3 then
		r.gems = L.gems
	end
	return r
end

-- movimento válido? devolve a caixa movida ou nil
function DP.canMove(pegs: { { number } }, from: number, to: number): number?
	local a, b = pegs[from], pegs[to]
	if not a or not b or from == to or #a == 0 then
		return nil
	end
	local top = a[#a]
	if #b > 0 and b[#b] < top then
		return nil
	end
	return top
end

function DP.start(n: number): { { number } }
	local first = {}
	for k = n, 1, -1 do
		table.insert(first, k)
	end
	return { first, {}, {} }
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "crates", name = "Torres do Depósito", text = "Pilhas levadas: %s", stat = "cratesSolved", tiers = { 1, 10, 30, 80 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "crates" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = DP.HQ, ic = "📦", name = "Torres do Depósito", text = "Leve a pilha de caixas para a última plataforma sem pôr caixa grande sobre pequena!", go = "crates" })
	end
	G.Crates = DP

	-- estado: game {lvl, pegs, moves} ou nil; top = maior nível liberado; best[nível] = menos movimentos
	local function st(s)
		local d = s.crates
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, game = nil, top = 1, solved = 0, best = {}, tro = {}, last = nil }
			s.crates = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.cratesState = st
	function G.cratesFree(s): number
		return math.max(0, DP.FREE_DAY - st(s).used)
	end
	function G.cratesTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in DP.TROPHIES do
			if d.solved >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.cratesReady(s): number
		if G.castle(s) < DP.HQ then
			return 0
		end
		local d = st(s)
		return (if d.game then 1 else G.cratesFree(s)) + G.cratesTrophies(s)
	end

	A.cratesNew = function(s, a)
		if G.castle(s) < DP.HQ then
			return "As Torres do Depósito liberam no QG " .. DP.HQ
		end
		local d = st(s)
		if d.game then
			return "Termine a pilha em andamento"
		end
		local li = a and a.lvl
		local L = DP.level(li)
		if not L then
			return "Escolha o nível"
		end
		if li > d.top then
			return "Vença o nível anterior primeiro"
		end
		local paid = false
		if G.cratesFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem pilhas grátis hoje"
			end
			if d.paid >= DP.MAX_EXTRA then
				return string.format("Você já fez as %d pilhas extras de hoje", DP.MAX_EXTRA)
			end
			if (s.gems or 0) < DP.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= DP.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		d.game = { lvl = li, pegs = DP.start(L.n), moves = 0 }
		return nil, { min = DP.min(L.n) }
	end

	A.cratesMove = function(s, a)
		local d = st(s)
		local gm = d.game
		if not gm then
			return "Comece uma pilha"
		end
		local from, to = a and a.from, a and a.to
		if type(from) ~= "number" or type(to) ~= "number" or not gm.pegs[from] or not gm.pegs[to] or from == to then
			return "Escolha duas plataformas"
		end
		local box = DP.canMove(gm.pegs, from, to)
		if not box then
			return if #gm.pegs[from] == 0 then "Essa plataforma está vazia" else "Caixa grande não vai sobre caixa pequena"
		end
		table.remove(gm.pegs[from])
		table.insert(gm.pegs[to], box)
		gm.moves += 1
		local L = DP.LEVELS[gm.lvl]
		local res: any = { box = box, from = from, to = to, moves = gm.moves }
		if #gm.pegs[3] == L.n then
			local stars = DP.stars(gm.moves, L.n)
			local rew = DP.reward(gm.lvl, stars, G.castle(s))
			G.give(s, rew)
			d.solved += 1
			s.stats.cratesSolved = d.solved
			local key = tostring(gm.lvl)
			if not d.best[key] or gm.moves < d.best[key] then
				d.best[key] = gm.moves
			end
			local unlocked = false
			if gm.lvl == d.top and d.top < #DP.LEVELS then
				d.top += 1
				unlocked = true
			end
			d.last = { win = true, lvl = gm.lvl, stars = stars, moves = gm.moves }
			d.game = nil
			res.done, res.win, res.stars, res.rew, res.unlocked = true, true, stars, rew, unlocked
			if stars == 3 and gm.lvl >= 4 then
				emit(s, string.format("📦 Pilha de %d caixas no mínimo de %d movimentos!", L.n, DP.min(L.n)), "good", false)
			end
		elseif gm.moves >= DP.maxMoves(L.n) then
			d.last = { win = false, lvl = gm.lvl, moves = gm.moves }
			d.game = nil
			res.done, res.win = true, false
		end
		return nil, res
	end

	A.cratesQuit = function(s)
		local d = st(s)
		if not d.game then
			return "Nenhuma pilha em andamento"
		end
		d.last = { win = false, lvl = d.game.lvl, moves = d.game.moves }
		d.game = nil
		return nil, {}
	end

	A.cratesTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and DP.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.solved < t.n then
			return string.format("Leve %d pilhas", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "📦 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= DP.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. DP.HQ
		elseif G.cratesTrophies(s) > 0 then
			text = "🏆 Troféu do Depósito pronto!"
		elseif d.game then
			text = string.format("📦 Pilha em andamento: %d movimento(s)", d.game.moves)
		elseif G.cratesFree(s) > 0 then
			text = string.format("📦 %d pilha(s) grátis hoje", G.cratesFree(s))
		else
			text = "Volte amanhã para mais pilhas grátis"
		end
		table.insert(list, { id = "crates", ic = "📦", name = "Torres do Depósito", hq = DP.HQ, open = open, ready = open and G.cratesReady(s) > 0, text = text })
		return list
	end
end
