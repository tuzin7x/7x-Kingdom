-- 7x Kingdom — Cerco das Fichas (lógica pura, roda no servidor): tabuleiro 8×8 no estilo Reversi. Você (azul) e um
-- rival (vermelho) põem fichas; cada ficha precisa cercar, em linha reta, fichas do rival entre ela e outra ficha
-- sua, e todas as cercadas viram para a sua cor. Quem não tem jogada passa a vez; quando ninguém mais joga, vence quem
-- tiver mais fichas. As jogadas do rival são calculadas AQUI, com o jeito de cada oficial mostrado no painel.
local U = if script then require(script.Parent.Util) else require("./Util")

local RV = {}
RV.HQ = 8
RV.N = 8
RV.FREE_DAY = 3
RV.EXTRA_GEMS, RV.MAX_EXTRA = 10, 3
RV.RIVALS = {
	{ name = "Cadete Faísca", ic = "🧑‍✈️", lvl = 1, text = "Em metade das vezes pega a jogada que vira mais fichas; no resto joga ao acaso." },
	{ name = "Major Quina", ic = "🎖️", lvl = 2, text = "Sabe que os cantos valem ouro e foge das casas vizinhas a eles." },
	{ name = "General Muralha", ic = "⭐", lvl = 3, text = "Pensa 3 jogadas à frente, cuida dos cantos e tenta deixar você sem jogadas." },
}
RV.WIN_BASE = 700 -- ouro e comida × degrau × QG
RV.WIN_GEMS = 7 -- × degrau
RV.DRAW_FOOD, RV.LOSE_FOOD = 200, 120 -- × QG
RV.BIG = 40 -- vencer com 40 fichas ou mais = bônus
RV.BIG_GEMS = 8
RV.CHAMP = { gems = 50, items = { token = 1 } }
RV.TROPHIES = {
	{ n = 3, ic = "🥉", name = "Cercador Novato", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 15, ic = "🥈", name = "Mestre do Cerco", rew = { gems = 120, items = { token = 1 } } },
	{ n = 50, ic = "🥇", name = "Senhor dos Cantos", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
RV.TIPS = {
	"Os cantos nunca viram: pegue-os sempre que puder.",
	"Evite as casas coladas nos cantos vazios: elas entregam o canto ao rival.",
	"Virar muitas fichas no começo nem sempre é bom: o que conta é ter jogadas sobrando.",
	"As bordas são fortes: fichas nelas são difíceis de cercar.",
}
-- valor de cada casa para o Major e o General (cantos ótimos, vizinhas dos cantos ruins)
RV.WEIGHTS = {
	100, -20, 10, 5, 5, 10, -20, 100,
	-20, -40, -2, -2, -2, -2, -40, -20,
	10, -2, 2, 1, 1, 2, -2, 10,
	5, -2, 1, 0, 0, 1, -2, 5,
	5, -2, 1, 0, 0, 1, -2, 5,
	10, -2, 2, 1, 1, 2, -2, 10,
	-20, -40, -2, -2, -2, -2, -40, -20,
	100, -20, 10, 5, 5, 10, -20, 100,
}

local DIRS = { { -1, -1 }, { -1, 0 }, { -1, 1 }, { 0, -1 }, { 0, 1 }, { 1, -1 }, { 1, 0 }, { 1, 1 } }

function RV.idx(r: number, c: number): number
	return r * RV.N + c + 1
end
function RV.rc(i: number): (number, number)
	return (i - 1) // RV.N, (i - 1) % RV.N
end

function RV.start(): { number }
	local b = table.create(RV.N * RV.N, 0)
	b[RV.idx(3, 3)], b[RV.idx(4, 4)] = 2, 2
	b[RV.idx(3, 4)], b[RV.idx(4, 3)] = 1, 1
	return b
end

-- fichas que viram se p jogar em i (vazio se a jogada não vale)
function RV.flips(b: { number }, i: number, p: number): { number }
	local out = {}
	if b[i] ~= 0 then
		return out
	end
	local o = 3 - p
	local r0, c0 = RV.rc(i)
	for _, d in DIRS do
		local r, c = r0 + d[1], c0 + d[2]
		local run = {}
		while r >= 0 and r < RV.N and c >= 0 and c < RV.N and b[RV.idx(r, c)] == o do
			table.insert(run, RV.idx(r, c))
			r += d[1]
			c += d[2]
		end
		if #run > 0 and r >= 0 and r < RV.N and c >= 0 and c < RV.N and b[RV.idx(r, c)] == p then
			for _, j in run do
				table.insert(out, j)
			end
		end
	end
	return out
end

function RV.moves(b: { number }, p: number): { number }
	local out = {}
	for i = 1, RV.N * RV.N do
		if b[i] == 0 and #RV.flips(b, i, p) > 0 then
			table.insert(out, i)
		end
	end
	return out
end

-- joga e devolve as fichas viradas
function RV.apply(b: { number }, i: number, p: number): { number }
	local fl = RV.flips(b, i, p)
	b[i] = p
	for _, j in fl do
		b[j] = p
	end
	return fl
end

function RV.count(b: { number }): (number, number)
	local a, z = 0, 0
	for i = 1, RV.N * RV.N do
		if b[i] == 1 then
			a += 1
		elseif b[i] == 2 then
			z += 1
		end
	end
	return a, z
end

local function eval(b: { number }, p: number): number
	local o = 3 - p
	local s = 0
	for i = 1, RV.N * RV.N do
		if b[i] == p then
			s += RV.WEIGHTS[i]
		elseif b[i] == o then
			s -= RV.WEIGHTS[i]
		end
	end
	return s + 5 * (#RV.moves(b, p) - #RV.moves(b, o))
end

local function minimax(b: { number }, depth: number, alpha: number, beta: number, who: number, p: number): number
	local mv = RV.moves(b, who)
	if depth == 0 then
		return eval(b, p)
	end
	if #mv == 0 then
		if #RV.moves(b, 3 - who) == 0 then
			local a, z = RV.count(b)
			local mine = if p == 1 then a else z
			local theirs = if p == 1 then z else a
			return (mine - theirs) * 1000
		end
		return minimax(b, depth - 1, alpha, beta, 3 - who, p)
	end
	local maxing = who == p
	local best = if maxing then -math.huge else math.huge
	for _, i in mv do
		local nb = table.clone(b)
		RV.apply(nb, i, who)
		local v = minimax(nb, depth - 1, alpha, beta, 3 - who, p)
		if maxing then
			best = math.max(best, v)
			alpha = math.max(alpha, v)
		else
			best = math.min(best, v)
			beta = math.min(beta, v)
		end
		if alpha >= beta then
			break
		end
	end
	return best
end

-- jogada do rival (sempre o jogador 2); nil se não tem jogada
function RV.aiPick(b: { number }, lvl: number, rnd: (number, number) -> number): number?
	local mv = RV.moves(b, 2)
	if #mv == 0 then
		return nil
	end
	local best, pool = -math.huge, {}
	local function consider(i: number, v: number)
		if v > best then
			best, pool = v, { i }
		elseif v == best then
			table.insert(pool, i)
		end
	end
	if lvl <= 1 then
		if rnd(1, 100) > 50 then
			return mv[rnd(1, #mv)]
		end
		for _, i in mv do
			consider(i, #RV.flips(b, i, 2))
		end
	elseif lvl == 2 then
		for _, i in mv do
			consider(i, RV.WEIGHTS[i] + #RV.flips(b, i, 2))
		end
	else
		for _, i in mv do
			local nb = table.clone(b)
			RV.apply(nb, i, 2)
			-- empate na busca: desempata pelo valor da casa (canto primeiro)
			consider(i, minimax(nb, 2, -math.huge, math.huge, 1, 2) + RV.WEIGHTS[i] * 0.01)
		end
	end
	return pool[rnd(1, #pool)]
end

function RV.winReward(step: number, hq: number, big: boolean)
	hq = math.max(1, hq)
	local v = RV.WIN_BASE * step * hq
	return { gold = v, food = v, gems = RV.WIN_GEMS * step + (if big then RV.BIG_GEMS else 0) }
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "reversi", name = "Cerco das Fichas", text = "Partidas vencidas no Cerco: %s", stat = "reversiWins", tiers = { 1, 10, 30, 80 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "reversi" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = RV.HQ, ic = "⚫", name = "Cerco das Fichas", text = "Cerque as fichas do rival para virá-las e termine com mais fichas no tabuleiro!", go = "reversi" })
	end
	G.Reversi = RV

	-- estado: game {rival, board, last (casa do rival)} ou nil
	local function st(s)
		local d = s.reversi
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, step = 1, game = nil, wins = 0, draws = 0, games = 0, champs = 0, tro = {}, last = nil }
			s.reversi = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.reversiState = st
	function G.reversiFree(s): number
		return math.max(0, RV.FREE_DAY - st(s).used)
	end
	function G.reversiTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in RV.TROPHIES do
			if d.wins >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.reversiReady(s): number
		if G.castle(s) < RV.HQ then
			return 0
		end
		local d = st(s)
		return (if d.game then 1 else G.reversiFree(s)) + G.reversiTrophies(s)
	end

	local function finish(s, d)
		local gm = d.game
		local hq = math.max(1, G.castle(s))
		local a, z = RV.count(gm.board)
		local result = if a > z then "win" elseif a == z then "draw" else "lose"
		local res: any = { done = true, result = result, you = a, foe = z, board = U.copy(gm.board) }
		d.games += 1
		if result == "win" then
			local big = a >= RV.BIG
			local rew = RV.winReward(d.step, hq, big)
			local champ = d.step >= #RV.RIVALS
			if champ then
				rew.gems += RV.CHAMP.gems
				rew.items = U.copy(RV.CHAMP.items)
				d.champs += 1
			end
			G.give(s, rew)
			d.wins += 1
			s.stats.reversiWins = d.wins
			res.rew, res.big, res.champ = rew, big, champ
			if champ then
				d.step = 1
				emit(s, "⚫ Você venceu o General Muralha no Cerco das Fichas!", "good", true)
			else
				d.step += 1
			end
		elseif result == "draw" then
			local rew = { food = RV.DRAW_FOOD * hq }
			G.give(s, rew)
			d.draws += 1
			res.rew = rew
		else
			local rew = { food = RV.LOSE_FOOD * hq }
			G.give(s, rew)
			res.rew = rew
		end
		d.last = { result = result, rival = gm.rival, board = U.copy(gm.board), you = a, foe = z }
		d.game = nil
		return res
	end

	A.reversiStart = function(s, a)
		if G.castle(s) < RV.HQ then
			return "O Cerco das Fichas libera no QG " .. RV.HQ
		end
		local d = st(s)
		if d.game then
			return "Termine a partida em andamento"
		end
		local paid = false
		if G.reversiFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem partidas grátis hoje"
			end
			if d.paid >= RV.MAX_EXTRA then
				return string.format("Você já jogou as %d partidas extras de hoje", RV.MAX_EXTRA)
			end
			if (s.gems or 0) < RV.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= RV.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		d.game = { rival = math.clamp(d.step, 1, #RV.RIVALS), board = RV.start(), last = nil }
		return nil, { rival = d.game.rival }
	end

	A.reversiPlay = function(s, a)
		local d = st(s)
		local gm = d.game
		if not gm then
			return "Comece uma partida"
		end
		local i = a and a.i
		if type(i) ~= "number" or i ~= math.floor(i) or i < 1 or i > RV.N * RV.N then
			return "Escolha uma casa"
		end
		if gm.board[i] ~= 0 then
			return "Essa casa já tem ficha"
		end
		local fl = RV.flips(gm.board, i, 1)
		if #fl == 0 then
			return "Essa ficha não cerca nenhuma do rival"
		end
		RV.apply(gm.board, i, 1)
		local res: any = { i = i, flipped = fl, foeMoves = {} }
		-- vez do rival; ele joga de novo enquanto você não tiver jogada
		local rv = RV.RIVALS[gm.rival]
		while true do
			local fi = RV.aiPick(gm.board, rv.lvl, math.random)
			if not fi then
				if #RV.moves(gm.board, 1) == 0 then
					local fin = finish(s, d)
					for k, v in fin do
						res[k] = v
					end
					return nil, res
				end
				res.pass = true
				break
			end
			local ffl = RV.apply(gm.board, fi, 2)
			gm.last = fi
			table.insert(res.foeMoves, { i = fi, flipped = ffl })
			if #RV.moves(gm.board, 1) > 0 then
				break
			end
			if #RV.moves(gm.board, 2) == 0 then
				local fin = finish(s, d)
				for k, v in fin do
					res[k] = v
				end
				return nil, res
			end
			res.youPass = true
		end
		return nil, res
	end

	A.reversiQuit = function(s)
		local d = st(s)
		if not d.game then
			return "Nenhuma partida em andamento"
		end
		local hq = math.max(1, G.castle(s))
		local rew = { food = RV.LOSE_FOOD * hq }
		G.give(s, rew)
		d.games += 1
		d.last = { result = "lose", rival = d.game.rival, board = U.copy(d.game.board) }
		d.game = nil
		return nil, { rew = rew }
	end

	A.reversiTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and RV.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.wins < t.n then
			return string.format("Vença %d partidas", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "⚫ Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= RV.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. RV.HQ
		elseif G.reversiTrophies(s) > 0 then
			text = "🏆 Troféu do Cerco pronto!"
		elseif d.game then
			local a, z = RV.count(d.game.board)
			text = string.format("⚫ Partida em andamento: %d × %d", a, z)
		elseif G.reversiFree(s) > 0 then
			text = string.format("⚫ %d partida(s) grátis hoje", G.reversiFree(s))
		else
			text = "Volte amanhã para mais partidas grátis"
		end
		table.insert(list, { id = "reversi", ic = "⚫", name = "Cerco das Fichas", hq = RV.HQ, open = open, ready = open and G.reversiReady(s) > 0, text = text })
		return list
	end
end
