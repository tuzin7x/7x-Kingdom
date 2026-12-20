-- 7x Kingdom — Bandeiras na Colina (lógica pura, roda no servidor): um painel de 7 colunas e 6 fileiras. Você e um
-- oficial rival soltam bandeiras pelo alto das colunas; a bandeira cai até a casa livre mais baixa. Quem fizer 4 em
-- linha (de pé, deitado ou na diagonal) primeiro vence. A jogada do rival é calculada AQUI, com o jeito de jogar de
-- cada oficial mostrado no painel; você sempre começa.
local U = if script then require(script.Parent.Util) else require("./Util")

local HL = {}
HL.HQ = 10
HL.COLS, HL.ROWS = 7, 6
HL.FREE_DAY = 3
HL.EXTRA_GEMS, HL.MAX_EXTRA = 10, 3
-- lvl: 1 = quase ao acaso, 2 = ganha e bloqueia, 3 = pensa 4 jogadas à frente
HL.RIVALS = {
	{ name = "Recruta Pipoca", ic = "🧒", lvl = 1, smart = 50, text = "Em metade das vezes vê quando pode ganhar; no resto joga ao acaso." },
	{ name = "Sargento Rocha", ic = "💂", lvl = 2, smart = 100, text = "Sempre ganha quando pode e sempre bloqueia a sua vitória." },
	{ name = "Coronel Estrela", ic = "🎖️", lvl = 3, smart = 100, text = "Pensa 4 jogadas à frente e gosta das colunas do meio." },
}
HL.WIN_BASE = 600 -- ouro e comida × degrau × QG
HL.WIN_GEMS = 6 -- × degrau
HL.DRAW_FOOD = 200 -- × QG (empate: painel cheio)
HL.LOSE_FOOD = 120 -- × QG
HL.FAST = 10 -- vitória em até 10 bandeiras suas = bônus
HL.FAST_GEMS = 8
HL.CHAMP = { gems = 50, items = { token = 1 } }
HL.TROPHIES = {
	{ n = 3, ic = "🥉", name = "Porta-Bandeira", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 15, ic = "🥈", name = "Estrategista da Colina", rew = { gems = 120, items = { token = 1 } } },
	{ n = 50, ic = "🥇", name = "Senhor das Bandeiras", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
HL.TIPS = {
	"As colunas do meio fazem parte de mais linhas: comece por elas.",
	"Antes de jogar, veja se o rival já tem 3 em linha e bloqueie.",
	"Cuidado com a casa logo acima de onde o rival precisa: se você jogar embaixo, ele joga em cima.",
	"Duas ameaças ao mesmo tempo garantem a vitória: o rival só consegue bloquear uma.",
}

local function at(b: { number }, r: number, c: number): number
	return b[(r - 1) * HL.COLS + c]
end
-- fileira 1 = a de baixo
function HL.idx(r: number, c: number): number
	return (r - 1) * HL.COLS + c
end

function HL.empty(): { number }
	return table.create(HL.COLS * HL.ROWS, 0)
end

-- fileira onde a bandeira cai na coluna c (nil se cheia)
function HL.dropRow(b: { number }, c: number): number?
	for r = 1, HL.ROWS do
		if at(b, r, c) == 0 then
			return r
		end
	end
	return nil
end

function HL.validCols(b: { number }): { number }
	local out = {}
	for c = 1, HL.COLS do
		if HL.dropRow(b, c) then
			table.insert(out, c)
		end
	end
	return out
end

local DIRS = { { 0, 1 }, { 1, 0 }, { 1, 1 }, { 1, -1 } }

-- 4 em linha passando pela casa (r, c) do jogador p: devolve as casas da linha ou nil
function HL.lineAt(b: { number }, r: number, c: number, p: number): { number }?
	for _, d in DIRS do
		local cells = { HL.idx(r, c) }
		for _, sgn in { 1, -1 } do
			local rr, cc = r + d[1] * sgn, c + d[2] * sgn
			while rr >= 1 and rr <= HL.ROWS and cc >= 1 and cc <= HL.COLS and at(b, rr, cc) == p do
				table.insert(cells, HL.idx(rr, cc))
				rr += d[1] * sgn
				cc += d[2] * sgn
			end
		end
		if #cells >= 4 then
			return cells
		end
	end
	return nil
end

function HL.full(b: { number }): boolean
	return #HL.validCols(b) == 0
end

-- jogar em c ganharia para p?
local function winsWith(b: { number }, c: number, p: number): boolean
	local r = HL.dropRow(b, c)
	if not r then
		return false
	end
	local i = HL.idx(r, c)
	b[i] = p
	local w = HL.lineAt(b, r, c, p) ~= nil
	b[i] = 0
	return w
end
HL.winsWith = winsWith

-- nota da posição para p (janelas de 4 casas): usada pelo coronel
local function score(b: { number }, p: number): number
	local o = 3 - p
	local s = 0
	for r = 1, HL.ROWS do
		if at(b, r, 4) == p then
			s += 3
		end
	end
	for r = 1, HL.ROWS do
		for c = 1, HL.COLS do
			for _, d in DIRS do
				local er, ec = r + d[1] * 3, c + d[2] * 3
				if er >= 1 and er <= HL.ROWS and ec >= 1 and ec <= HL.COLS then
					local mine, theirs, empty = 0, 0, 0
					for k = 0, 3 do
						local v = at(b, r + d[1] * k, c + d[2] * k)
						if v == p then
							mine += 1
						elseif v == o then
							theirs += 1
						else
							empty += 1
						end
					end
					if theirs == 0 then
						if mine == 3 then
							s += 5
						elseif mine == 2 then
							s += 2
						end
					elseif mine == 0 and theirs == 3 then
						s -= 4
					end
				end
			end
		end
	end
	return s
end

local ORDER = { 4, 3, 5, 2, 6, 1, 7 }
local function minimax(b: { number }, depth: number, alpha: number, beta: number, maxing: boolean, p: number): number
	local o = 3 - p
	if depth == 0 or HL.full(b) then
		return score(b, p)
	end
	local who = if maxing then p else o
	local best = if maxing then -math.huge else math.huge
	for _, c in ORDER do
		local r = HL.dropRow(b, c)
		if r then
			local i = HL.idx(r, c)
			b[i] = who
			local v
			if HL.lineAt(b, r, c, who) then
				v = if maxing then 100000 + depth else -100000 - depth
			else
				v = minimax(b, depth - 1, alpha, beta, not maxing, p)
			end
			b[i] = 0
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
	end
	return best
end

-- jogada do rival (sempre o jogador 2)
function HL.aiPick(b: { number }, lvl: number, smart: number, rnd: (number, number) -> number): number
	local valid = HL.validCols(b)
	local p, o = 2, 1
	if lvl <= 1 then
		if rnd(1, 100) <= smart then
			for _, c in valid do
				if winsWith(b, c, p) then
					return c
				end
			end
		end
		return valid[rnd(1, #valid)]
	end
	for _, c in valid do
		if winsWith(b, c, p) then
			return c
		end
	end
	for _, c in valid do
		if winsWith(b, c, o) then
			return c
		end
	end
	if lvl == 2 then
		-- evita jogar embaixo da casa em que você ganharia
		local safe = {}
		for _, c in valid do
			local r = HL.dropRow(b, c) :: number
			local i = HL.idx(r, c)
			b[i] = p
			local bad = winsWith(b, c, o)
			b[i] = 0
			if not bad then
				table.insert(safe, c)
			end
		end
		local pool = if #safe > 0 then safe else valid
		return pool[rnd(1, #pool)]
	end
	local bestV, bestC = -math.huge, {}
	for _, c in ORDER do
		local r = HL.dropRow(b, c)
		if r then
			local i = HL.idx(r, c)
			b[i] = p
			local v = minimax(b, 3, -math.huge, math.huge, false, p)
			b[i] = 0
			if v > bestV then
				bestV, bestC = v, { c }
			elseif v == bestV then
				table.insert(bestC, c)
			end
		end
	end
	return bestC[rnd(1, #bestC)]
end

function HL.winReward(step: number, hq: number, fast: boolean)
	hq = math.max(1, hq)
	local v = HL.WIN_BASE * step * hq
	return { gold = v, food = v, gems = HL.WIN_GEMS * step + (if fast then HL.FAST_GEMS else 0) }
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "hill", name = "Bandeiras na Colina", text = "Partidas vencidas na Colina: %s", stat = "hillWins", tiers = { 1, 10, 30, 80 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "hill" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = HL.HQ, ic = "🚩", name = "Bandeiras na Colina", text = "Solte bandeiras nas colunas e faça 4 em linha antes do oficial rival!", go = "hill" })
	end
	G.Hill = HL

	-- estado: game (partida ou nil): rival, board, mine (bandeiras suas), last (coluna do rival)
	local function st(s)
		local d = s.hill
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, step = 1, game = nil, wins = 0, draws = 0, games = 0, champs = 0, tro = {}, last = nil }
			s.hill = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.hillState = st
	function G.hillFree(s): number
		return math.max(0, HL.FREE_DAY - st(s).used)
	end
	function G.hillTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in HL.TROPHIES do
			if d.wins >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.hillReady(s): number
		if G.castle(s) < HL.HQ then
			return 0
		end
		local d = st(s)
		return (if d.game then 1 else G.hillFree(s)) + G.hillTrophies(s)
	end

	local function finish(s, d, result: string, line: { number }?)
		local gm = d.game
		local hq = math.max(1, G.castle(s))
		local res: any = { done = true, result = result, line = line, board = U.copy(gm.board) }
		d.games += 1
		if result == "win" then
			local fast = gm.mine <= HL.FAST
			local rew = HL.winReward(d.step, hq, fast)
			local champ = d.step >= #HL.RIVALS
			if champ then
				rew.gems += HL.CHAMP.gems
				rew.items = U.copy(HL.CHAMP.items)
				d.champs += 1
			end
			G.give(s, rew)
			d.wins += 1
			s.stats.hillWins = d.wins
			res.rew, res.fast, res.champ = rew, fast, champ
			if champ then
				d.step = 1
				emit(s, "🚩 Você venceu o Coronel Estrela nas Bandeiras na Colina!", "good", true)
			else
				d.step += 1
			end
		elseif result == "draw" then
			local rew = { food = HL.DRAW_FOOD * hq }
			G.give(s, rew)
			d.draws += 1
			res.rew = rew
		else
			local rew = { food = HL.LOSE_FOOD * hq }
			G.give(s, rew)
			res.rew = rew
		end
		d.last = { result = result, rival = gm.rival, board = U.copy(gm.board), line = line }
		d.game = nil
		return res
	end

	A.hillStart = function(s, a)
		if G.castle(s) < HL.HQ then
			return "As Bandeiras na Colina liberam no QG " .. HL.HQ
		end
		local d = st(s)
		if d.game then
			return "Termine a partida em andamento"
		end
		local paid = false
		if G.hillFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem partidas grátis hoje"
			end
			if d.paid >= HL.MAX_EXTRA then
				return string.format("Você já jogou as %d partidas extras de hoje", HL.MAX_EXTRA)
			end
			if (s.gems or 0) < HL.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= HL.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		d.game = { rival = math.clamp(d.step, 1, #HL.RIVALS), board = HL.empty(), mine = 0, last = nil }
		return nil, { rival = d.game.rival }
	end

	A.hillDrop = function(s, a)
		local d = st(s)
		local gm = d.game
		if not gm then
			return "Comece uma partida"
		end
		local c = a and a.c
		if type(c) ~= "number" or c ~= math.floor(c) or c < 1 or c > HL.COLS then
			return "Escolha uma coluna"
		end
		local r = HL.dropRow(gm.board, c)
		if not r then
			return "Essa coluna está cheia"
		end
		gm.board[HL.idx(r, c)] = 1
		gm.mine += 1
		local res: any = { c = c, r = r }
		local line = HL.lineAt(gm.board, r, c, 1)
		if line then
			local fin = finish(s, d, "win", line)
			for k, v in fin do
				res[k] = v
			end
			return nil, res
		end
		if HL.full(gm.board) then
			local fin = finish(s, d, "draw")
			for k, v in fin do
				res[k] = v
			end
			return nil, res
		end
		local rv = HL.RIVALS[gm.rival]
		local fc = HL.aiPick(gm.board, rv.lvl, rv.smart, math.random)
		local fr = HL.dropRow(gm.board, fc) :: number
		gm.board[HL.idx(fr, fc)] = 2
		gm.last = fc
		res.foe, res.foeR = fc, fr
		local fl = HL.lineAt(gm.board, fr, fc, 2)
		if fl then
			local fin = finish(s, d, "lose", fl)
			for k, v in fin do
				res[k] = v
			end
		elseif HL.full(gm.board) then
			local fin = finish(s, d, "draw")
			for k, v in fin do
				res[k] = v
			end
		end
		return nil, res
	end

	A.hillQuit = function(s)
		local d = st(s)
		local gm = d.game
		if not gm then
			return "Nenhuma partida em andamento"
		end
		d.games += 1
		d.last = { result = "quit", rival = gm.rival, board = U.copy(gm.board) }
		d.game = nil
		return nil, {}
	end

	A.hillTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and HL.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.wins < t.n then
			return string.format("Vença %d partidas na Colina", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🚩 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= HL.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. HL.HQ
		elseif G.hillTrophies(s) > 0 then
			text = "🏆 Troféu das Bandeiras na Colina pronto!"
		elseif d.game then
			text = "🚩 Partida em andamento: é a sua vez"
		elseif G.hillFree(s) > 0 then
			text = string.format("🚩 %d partida(s) grátis hoje", G.hillFree(s))
		else
			text = "Volte amanhã para mais partidas grátis"
		end
		table.insert(list, { id = "hill", ic = "🚩", name = "Bandeiras na Colina", hq = HL.HQ, open = open, ready = open and G.hillReady(s) > 0, text = text })
		return list
	end
end
