-- 7x Kingdom — Damas do Quartel (lógica pura, roda no servidor): damas 8×8 contra 3 oficiais. As peças andam uma casa
-- na diagonal para a frente; comer é obrigatório (pulando a peça do rival para a casa vazia logo atrás) e, se der para
-- continuar comendo com a mesma peça, ela continua. A peça que chega ao fim do tabuleiro vira General (👑) e anda e
-- come para os dois lados. Quem fica sem jogada perde. As jogadas do rival são calculadas AQUI, com o jeito de cada
-- oficial mostrado no painel. Tabuleiro: 0 vazia, 1 sua peça, 2 seu General, -1 peça do rival, -2 General do rival.
local U = if script then require(script.Parent.Util) else require("./Util")

local DM = {}
DM.HQ = 6
DM.FREE_DAY = 3
DM.EXTRA_GEMS, DM.MAX_EXTRA = 10, 3
DM.QUIET = 50 -- jogadas seguidas sem comer nem promover = empate
DM.MAX_PLIES = 300
DM.RIVALS = {
	{ name = "Soldado Pipoca", ic = "🪖", lvl = 1, text = "Joga ao acaso; só come quando é obrigado." },
	{ name = "Tenente Diagonal", ic = "🎖️", lvl = 2, text = "Olha a sua resposta antes de jogar e não deixa peças soltas." },
	{ name = "Marechal Xeque", ic = "⭐", lvl = 3, text = "Pensa 4 jogadas à frente e corre para fazer Generais." },
}
DM.WIN_BASE = 650 -- ouro e comida × degrau × QG
DM.WIN_GEMS = 7 -- × degrau
DM.DRAW_FOOD, DM.LOSE_FOOD = 200, 120 -- × QG
DM.BIG = 8 -- vencer com 8 peças ou mais = bônus
DM.BIG_GEMS = 8
DM.CHAMP = { gems = 50, items = { token = 1 } }
DM.TROPHIES = {
	{ n = 3, ic = "🥉", name = "Recruta das Damas", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 15, ic = "🥈", name = "Estrategista", rew = { gems = 120, items = { token = 1 } } },
	{ n = 50, ic = "🥇", name = "Grande Marechal", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
DM.TIPS = {
	"Comer é obrigatório: às vezes o rival oferece uma peça para pegar duas depois.",
	"Peças na beirada não podem ser comidas por aquele lado.",
	"Guarde a fileira de trás o máximo possível: ela impede o rival de virar General.",
	"Peças juntas se protegem: uma peça sozinha no meio é presa fácil.",
}

function DM.rc(i: number): (number, number)
	return (i - 1) // 8, (i - 1) % 8
end

function DM.idx(r: number, c: number): number
	return r * 8 + c + 1
end

function DM.start(): { number }
	local b = table.create(64, 0)
	for r = 0, 7 do
		for c = 0, 7 do
			if (r + c) % 2 == 1 then
				if r <= 2 then
					b[DM.idx(r, c)] = -1
				elseif r >= 5 then
					b[DM.idx(r, c)] = 1
				end
			end
		end
	end
	return b
end

function DM.count(b: { number }): (number, number)
	local a, z = 0, 0
	for _, v in b do
		if v > 0 then
			a += 1
		elseif v < 0 then
			z += 1
		end
	end
	return a, z
end

export type Move = { from: number, to: number, path: { number }, caps: { number } }

local DIRS = { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }

-- todas as jogadas de um lado (1 = você, -1 = rival); com captura possível, só as capturas (sequências completas)
function DM.moves(b: { number }, side: number): { Move }
	local caps: { Move } = {}
	local steps: { Move } = {}
	for i = 1, 64 do
		local v = b[i]
		if v ~= 0 and (v > 0) == (side > 0) then
			local king = math.abs(v) == 2
			local r, c = DM.rc(i)
			-- capturas em cadeia (busca em profundidade)
			local function chain(pos: number, rr: number, cc: number, path: { number }, took: { [number]: boolean }, list: { number })
				local any = false
				for _, d in DIRS do
					if king or d[1] == -side then
						local mr, mc, lr, lc = rr + d[1], cc + d[2], rr + 2 * d[1], cc + 2 * d[2]
						if lr >= 0 and lr <= 7 and lc >= 0 and lc <= 7 then
							local mid, land = DM.idx(mr, mc), DM.idx(lr, lc)
							local mv = b[mid]
							if mv ~= 0 and (mv > 0) ~= (side > 0) and not took[mid] and (b[land] == 0 or land == i) then
								any = true
								local p2, l2 = table.clone(path), table.clone(list)
								table.insert(p2, land)
								table.insert(l2, mid)
								local t2 = table.clone(took)
								t2[mid] = true
								local promote = not king and ((side > 0 and lr == 0) or (side < 0 and lr == 7))
								if promote then
									table.insert(caps, { from = i, to = land, path = p2, caps = l2 })
								else
									chain(land, lr, lc, p2, t2, l2)
								end
							end
						end
					end
				end
				if not any and #list > 0 then
					table.insert(caps, { from = i, to = pos, path = path, caps = list })
				end
			end
			chain(i, r, c, {}, {}, {})
			if #caps == 0 then
				for _, d in DIRS do
					if king or d[1] == -side then
						local nr, nc = r + d[1], c + d[2]
						if nr >= 0 and nr <= 7 and nc >= 0 and nc <= 7 and b[DM.idx(nr, nc)] == 0 then
							table.insert(steps, { from = i, to = DM.idx(nr, nc), path = { DM.idx(nr, nc) }, caps = {} })
						end
					end
				end
			end
		end
	end
	return if #caps > 0 then caps else steps
end

-- aplica a jogada (devolve um tabuleiro novo e se houve promoção)
function DM.apply(b: { number }, mv: Move): ({ number }, boolean)
	local nb = table.clone(b)
	local v = nb[mv.from]
	nb[mv.from] = 0
	for _, x in mv.caps do
		nb[x] = 0
	end
	local r = DM.rc(mv.to)
	local promo = false
	if v == 1 and r == 0 then
		v, promo = 2, true
	elseif v == -1 and r == 7 then
		v, promo = -2, true
	end
	nb[mv.to] = v
	return nb, promo
end

-- valor do tabuleiro para o rival (positivo = bom para o rival)
function DM.eval(b: { number }): number
	local sc = 0
	for i = 1, 64 do
		local v = b[i]
		if v ~= 0 then
			local r, c = DM.rc(i)
			local center = if c >= 2 and c <= 5 and r >= 2 and r <= 5 then 0.5 else 0
			if v == -1 then
				sc += 10 + r * 0.6 + center + (if r == 0 then 1 else 0)
			elseif v == -2 then
				sc += 17 + center
			elseif v == 1 then
				sc -= 10 + (7 - r) * 0.6 + center + (if r == 7 then 1 else 0)
			else
				sc -= 17 + center
			end
		end
	end
	return sc
end

local function search(b: { number }, depth: number, side: number, alpha: number, beta: number): number
	local ms = DM.moves(b, side)
	if #ms == 0 then
		return if side < 0 then -1000 - depth else 1000 + depth
	end
	if depth <= 0 then
		return DM.eval(b)
	end
	if side < 0 then
		local best = -math.huge
		for _, mv in ms do
			local v = search((DM.apply(b, mv)), depth - 1, 1, alpha, beta)
			best = math.max(best, v)
			alpha = math.max(alpha, v)
			if beta <= alpha then
				break
			end
		end
		return best
	else
		local best = math.huge
		for _, mv in ms do
			local v = search((DM.apply(b, mv)), depth - 1, -1, alpha, beta)
			best = math.min(best, v)
			beta = math.min(beta, v)
			if beta <= alpha then
				break
			end
		end
		return best
	end
end

-- jogada do rival conforme o nível (rng = função que devolve 1..n)
function DM.foeMove(b: { number }, lvl: number, rng: (number) -> number): Move?
	local ms = DM.moves(b, -1)
	if #ms == 0 then
		return nil
	end
	if lvl <= 1 then
		return ms[rng(#ms)]
	end
	local depth = if lvl == 2 then 1 else 3
	local best, bestV = {}, -math.huge
	for _, mv in ms do
		local v = search((DM.apply(b, mv)), depth, 1, -math.huge, math.huge)
		if v > bestV + 0.01 then
			best, bestV = { mv }, v
		elseif math.abs(v - bestV) <= 0.01 then
			table.insert(best, mv)
		end
	end
	return best[rng(#best)]
end

function DM.winReward(step: number, hq: number, big: boolean)
	hq = math.max(1, hq)
	local r: any = { gold = DM.WIN_BASE * step * hq, food = DM.WIN_BASE * step * hq, gems = DM.WIN_GEMS * step }
	if big then
		r.gems += DM.BIG_GEMS
	end
	return r
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "damas", name = "Damas do Quartel", text = "Partidas vencidas nas Damas: %s", stat = "damasWins", tiers = { 1, 10, 30, 80 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "damas" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = DM.HQ, ic = "♟️", name = "Damas do Quartel", text = "Coma as peças dos oficiais rivais e vire General nas Damas!", go = "damas" })
	end
	G.Damas = DM

	-- estado: game {rival, board, last {from, to, caps} (jogada do rival), quiet, plies} ou nil
	local function st(s)
		local d = s.damas
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, step = 1, game = nil, wins = 0, draws = 0, games = 0, champs = 0, tro = {}, last = nil }
			s.damas = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.damasState = st
	function G.damasFree(s): number
		return math.max(0, DM.FREE_DAY - st(s).used)
	end
	function G.damasTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in DM.TROPHIES do
			if d.wins >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.damasReady(s): number
		if G.castle(s) < DM.HQ then
			return 0
		end
		local d = st(s)
		return (if d.game then 1 else G.damasFree(s)) + G.damasTrophies(s)
	end

	local function finish(s, d, result: string)
		local gm = d.game
		local hq = math.max(1, G.castle(s))
		local a, z = DM.count(gm.board)
		local res: any = { done = true, result = result, you = a, foe = z, board = U.copy(gm.board) }
		d.games += 1
		if result == "win" then
			local big = a >= DM.BIG
			local rew = DM.winReward(d.step, hq, big)
			local champ = d.step >= #DM.RIVALS
			if champ then
				rew.gems += DM.CHAMP.gems
				rew.items = U.copy(DM.CHAMP.items)
				d.champs += 1
			end
			G.give(s, rew)
			d.wins += 1
			s.stats.damasWins = d.wins
			res.rew, res.big, res.champ = rew, big, champ
			if champ then
				d.step = 1
				emit(s, "♟️ Você venceu o Marechal Xeque nas Damas do Quartel!", "good", true)
			else
				d.step += 1
			end
		else
			local rew = { food = (if result == "draw" then DM.DRAW_FOOD else DM.LOSE_FOOD) * hq }
			G.give(s, rew)
			if result == "draw" then
				d.draws += 1
			end
			res.rew = rew
		end
		d.last = { result = result, rival = gm.rival, board = U.copy(gm.board), you = a, foe = z }
		d.game = nil
		return res
	end

	A.damasStart = function(s, a)
		if G.castle(s) < DM.HQ then
			return "As Damas do Quartel liberam no QG " .. DM.HQ
		end
		local d = st(s)
		if d.game then
			return "Termine a partida em andamento"
		end
		local paid = false
		if G.damasFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem partidas grátis hoje"
			end
			if d.paid >= DM.MAX_EXTRA then
				return string.format("Você já jogou as %d partidas extras de hoje", DM.MAX_EXTRA)
			end
			if (s.gems or 0) < DM.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= DM.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		d.game = { rival = math.clamp(d.step, 1, #DM.RIVALS), board = DM.start(), last = nil, quiet = 0, plies = 0 }
		return nil, { rival = d.game.rival }
	end

	A.damasPlay = function(s, a)
		local d = st(s)
		local gm = d.game
		if not gm then
			return "Comece uma partida"
		end
		local from, to = a and a.from, a and a.to
		if type(from) ~= "number" or type(to) ~= "number" then
			return "Escolha a peça e a casa"
		end
		local pick: Move? = nil
		for _, mv in DM.moves(gm.board, 1) do
			if mv.from == from and mv.to == to and (pick == nil or #mv.caps > #(pick :: Move).caps) then
				pick = mv
			end
		end
		if not pick then
			return "Jogada inválida"
		end
		local mv = pick :: Move
		local promo
		gm.board, promo = DM.apply(gm.board, mv)
		gm.plies += 1
		gm.quiet = if #mv.caps > 0 or promo then 0 else gm.quiet + 1
		local res: any = { you = mv }
		local fm = DM.foeMove(gm.board, DM.RIVALS[gm.rival].lvl, function(n)
			return math.random(1, n)
		end)
		if not fm then
			local out = finish(s, d, "win")
			out.you = mv
			return nil, out
		end
		local fpromo
		gm.board, fpromo = DM.apply(gm.board, fm)
		gm.plies += 1
		gm.quiet = if #fm.caps > 0 or fpromo then 0 else gm.quiet + 1
		gm.last = { from = fm.from, to = fm.to, caps = fm.caps, path = fm.path }
		res.foe = gm.last
		if #DM.moves(gm.board, 1) == 0 then
			local out = finish(s, d, "lose")
			out.you, out.foe = mv, res.foe
			return nil, out
		end
		if gm.quiet >= DM.QUIET or gm.plies >= DM.MAX_PLIES then
			local out = finish(s, d, "draw")
			out.you, out.foe = mv, res.foe
			return nil, out
		end
		return nil, res
	end

	A.damasQuit = function(s)
		local d = st(s)
		if not d.game then
			return "Nenhuma partida em andamento"
		end
		local hq = math.max(1, G.castle(s))
		local rew = { food = DM.LOSE_FOOD * hq }
		G.give(s, rew)
		d.games += 1
		d.last = { result = "lose", rival = d.game.rival, board = U.copy(d.game.board) }
		d.game = nil
		return nil, { rew = rew }
	end

	A.damasTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and DM.TROPHIES[i]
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
		emit(s, "♟️ Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= DM.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. DM.HQ
		elseif G.damasTrophies(s) > 0 then
			text = "🏆 Prêmio das Damas pronto!"
		elseif d.game then
			local a, z = DM.count(d.game.board)
			text = string.format("♟️ Partida em andamento: %d × %d", a, z)
		elseif G.damasFree(s) > 0 then
			text = string.format("♟️ %d partida(s) grátis hoje", G.damasFree(s))
		else
			text = "Volte amanhã para mais partidas grátis"
		end
		table.insert(list, { id = "damas", ic = "♟️", name = "Damas do Quartel", hq = DM.HQ, open = open, ready = open and G.damasReady(s) > 0, text = text })
		return list
	end
end
