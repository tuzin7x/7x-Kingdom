-- 7x Kingdom — Pátio Travado (lógica pura, roda no servidor): o jipe do comandante (A) ficou preso num pátio 6×6
-- cheio de jipes e caminhões. Cada veículo só anda para a frente ou para trás, no sentido em que está, e não
-- atravessa os outros. Deslize os veículos até abrir caminho e tirar o jipe pela saída à direita da 3ª fileira.
-- Cada deslize conta 1 manobra, ande quantas casas andar. O tabuleiro e cada manobra são conferidos AQUI; os
-- pátios foram montados com um resolvedor e o mínimo de manobras de cada um é conferido nos testes.
local U = if script then require(script.Parent.Util) else require("./Util")

local JM = {}
JM.HQ = 5
JM.N = 6
JM.ROW = 2 -- fileira da saída (0 = a de cima)
JM.FREE_DAY = 3
JM.EXTRA_GEMS, JM.MAX_EXTRA = 10, 3
JM.MAX_MOVES = 200
JM.TIERS = {
	{ name = "Fácil", gold = 250, gems = { 6, 3, 0 } },
	{ name = "Médio", gold = 500, gems = { 14, 7, 2 } },
	{ name = "Difícil", gold = 900, gems = { 28, 14, 5 } },
}
-- "." vazio, "A" o jipe do comandante, outras letras os veículos (2 casas = jipe, 3 casas = caminhão)
JM.LEVELS = {
	{ name = "Pátio 1", tier = 1, board = ".HH.....EE..AAC..F..C..F.BBB.F.DDGG.", min = 5 },
	{ name = "Pátio 2", tier = 1, board = "E..GGGE...CC.AA.IKJJ..IKDFBBB.DFLLHH", min = 5 },
	{ name = "Pátio 3", tier = 1, board = "EE..BBHHH..J.AAMFJL..MF.LKK.DCIIGGDC", min = 5 },
	{ name = "Pátio 4", tier = 1, board = "CC..D.....DGAA..DG.E.FFG.EBBB.HHH...", min = 7 },
	{ name = "Pátio 5", tier = 2, board = ".IDDJJ.IKCCCAAK.HMBBEEHM.FF..G.LL..G", min = 11 },
	{ name = "Pátio 6", tier = 2, board = "C.KK.JCGG.BJAAE.BIHMELLIHMEDDD.FFF..", min = 11 },
	{ name = "Pátio 7", tier = 2, board = "HHH...FFE.KCAAE.KCL..DDDLGGBBJ.III.J", min = 13 },
	{ name = "Pátio 8", tier = 2, board = "I...DDI.FBEEAAFB.LJ..K.LJCCK.G...HHG", min = 15 },
	{ name = "Pátio 9", tier = 3, board = "G.JJ..GEEICDAA.ICDLNH.C.LNHMMK.BBFFK", min = 20 },
	{ name = "Pátio 10", tier = 3, board = "IIH.D.C.H.DGCAALDG...LFF.JEBBK.JE..K", min = 22 },
	{ name = "Pátio 11", tier = 3, board = "EEE..IKK..DIBAAGD.B.FGD...FJCC.HHJ..", min = 23 },
	{ name = "Pátio 12", tier = 3, board = "MDDJFKMLLJFK.AA.F.H.EE.GHIBNNG.IBCC.", min = 24 },
}
JM.TROPHIES = {
	{ n = 9, ic = "🥉", name = "Manobrista", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 24, ic = "🥈", name = "Sargento do Pátio", rew = { gems = 120, items = { token = 1 } } },
	{ n = 36, ic = "🥇", name = "Mestre das Manobras", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
JM.TIPS = {
	"Olhe o que tranca a saída do jipe e pergunte: para onde esse veículo precisa ir?",
	"Caminhões de 3 casas atravessando a fileira do jipe costumam ser a chave do pátio.",
	"Às vezes é preciso afastar um veículo para longe antes de abrir o caminho certo.",
}

export type Veh = { a: number, len: number, h: boolean }

-- veículos do pátio: letra → casa de cima/esquerda (1 a 36), tamanho e se está deitado
function JM.parse(b: string): { [string]: Veh }
	local out: { [string]: Veh } = {}
	for i = 1, 36 do
		local ch = string.sub(b, i, i)
		if ch ~= "." then
			local v = out[ch]
			if not v then
				out[ch] = { a = i, len = 1, h = false }
			else
				v.len += 1
				v.h = (i - v.a) < JM.N
			end
		end
	end
	return out
end

-- casa de cima/esquerda onde o veículo pode parar (sem contar a atual)
function JM.reach(b: string, ch: string): { number }
	local v = JM.parse(b)[ch]
	local out = {}
	if not v then
		return out
	end
	local N = JM.N
	local r, c = (v.a - 1) // N, (v.a - 1) % N
	for _, d in { -1, 1 } do
		local k = 1
		while true do
			local cell
			if v.h then
				local nc = c + d * k
				if nc < 0 or nc + v.len > N then
					break
				end
				cell = r * N + (if d < 0 then nc else nc + v.len - 1) + 1
			else
				local nr = r + d * k
				if nr < 0 or nr + v.len > N then
					break
				end
				cell = (if d < 0 then nr else nr + v.len - 1) * N + c + 1
			end
			if string.sub(b, cell, cell) ~= "." then
				break
			end
			table.insert(out, v.a + d * k * (if v.h then 1 else N))
			k += 1
		end
	end
	return out
end

-- desliza o veículo até "to" (nova casa de cima/esquerda); nil se não pode
function JM.move(b: string, ch: string, to: number): string?
	local v = JM.parse(b)[ch]
	if not v or ch == "." then
		return nil
	end
	local ok = false
	for _, x in JM.reach(b, ch) do
		if x == to then
			ok = true
		end
	end
	if not ok then
		return nil
	end
	local step = if v.h then 1 else JM.N
	local cells = string.split(b, "")
	for j = 0, v.len - 1 do
		cells[v.a + j * step] = "."
	end
	for j = 0, v.len - 1 do
		cells[to + j * step] = ch
	end
	return table.concat(cells)
end

function JM.solved(b: string): boolean
	local i = JM.ROW * JM.N + JM.N
	return string.sub(b, i, i) == "A"
end

-- todos os pátios a uma manobra de distância (rápido: lê o pátio uma vez só)
local function nexts(x: string): { string }
	local N = JM.N
	local cells = string.split(x, "")
	local out = {}
	local seen: { [string]: boolean } = {}
	for i = 1, 36 do
		local ch = cells[i]
		if ch ~= "." and not seen[ch] then
			seen[ch] = true
			local h = i % N ~= 0 and cells[i + 1] == ch
			local step = if h then 1 else N
			local len = 1
			while i + len * step <= 36 and cells[i + len * step] == ch and (not h or (i - 1) % N + len < N) do
				len += 1
			end
			local r, c = (i - 1) // N, (i - 1) % N
			for _, d in { -1, 1 } do
				local k = 1
				while true do
					local cell
					if h then
						local nc = c + d * k
						if nc < 0 or nc + len > N then
							break
						end
						cell = r * N + (if d < 0 then nc else nc + len - 1) + 1
					else
						local nr = r + d * k
						if nr < 0 or nr + len > N then
							break
						end
						cell = (if d < 0 then nr else nr + len - 1) * N + c + 1
					end
					if cells[cell] ~= "." then
						break
					end
					local nb = table.clone(cells)
					for j = 0, len - 1 do
						nb[i + j * step] = "."
					end
					local to = i + d * k * step
					for j = 0, len - 1 do
						nb[to + j * step] = ch
					end
					table.insert(out, table.concat(nb))
					k += 1
				end
			end
		end
	end
	return out
end

-- menor número de manobras (busca em largura); usado nos testes
function JM.solve(b: string, cap: number?): number?
	if JM.solved(b) then
		return 0
	end
	local seen: { [string]: number } = { [b] = 0 }
	local q, head = { b }, 1
	local limit = cap or 200000
	while head <= #q do
		local x = q[head]
		head += 1
		local dx = seen[x]
		for _, y in nexts(x) do
			if seen[y] == nil then
				seen[y] = dx + 1
				if JM.solved(y) then
					return dx + 1
				end
				table.insert(q, y)
				if #q > limit then
					return nil
				end
			end
		end
	end
	return nil
end

function JM.stars(moves: number, min: number): number
	if moves <= min then
		return 3
	elseif moves <= min + math.ceil(min * 0.5) then
		return 2
	end
	return 1
end

function JM.reward(lvl: number, stars: number, hq: number)
	local L = JM.LEVELS[lvl]
	local t = JM.TIERS[L.tier]
	hq = math.max(1, hq)
	local mult = ({ 0.5, 0.75, 1 })[stars] or 0.5
	local r: any = { gold = math.floor(t.gold * hq * mult), steel = math.floor(t.gold * 0.6 * hq * mult) }
	local gm = t.gems[4 - stars] or 0
	if gm > 0 then
		r.gems = gm
	end
	return r
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "jam", name = "Pátio Travado", text = "Estrelas no Pátio Travado: %s", stat = "jamStars", tiers = { 3, 12, 24, 36 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "jam" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = JM.HQ, ic = "🚙", name = "Pátio Travado", text = "Deslize jipes e caminhões para tirar o jipe do comandante do pátio!", go = "jam" })
	end
	G.Jam = JM

	local function st(s)
		local d = s.jam
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, game = nil, stars = {}, solved = 0, tro = {}, last = nil }
			s.jam = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.jamState = st
	function G.jamFree(s): number
		return math.max(0, JM.FREE_DAY - st(s).used)
	end
	function G.jamStars(s): number
		local n = 0
		for _, v in st(s).stars do
			n += v
		end
		return n
	end
	function G.jamOpen(s, lvl: number): boolean
		return lvl == 1 or st(s).stars[tostring(lvl - 1)] ~= nil
	end
	function G.jamTrophies(s): number
		local d = st(s)
		local total = G.jamStars(s)
		local n = 0
		for i, t in JM.TROPHIES do
			if total >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.jamReady(s): number
		if G.castle(s) < JM.HQ then
			return 0
		end
		local d = st(s)
		return (if d.game then 1 else G.jamFree(s)) + G.jamTrophies(s)
	end

	A.jamNew = function(s, a)
		if G.castle(s) < JM.HQ then
			return "O Pátio Travado libera no QG " .. JM.HQ
		end
		local d = st(s)
		if d.game then
			return "Termine o pátio em andamento"
		end
		local lvl = a and a.lvl
		if type(lvl) ~= "number" or not JM.LEVELS[lvl] then
			return "Escolha um pátio"
		end
		if not G.jamOpen(s, lvl) then
			return "Resolva o pátio anterior primeiro"
		end
		local paid = false
		if G.jamFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem pátios grátis hoje"
			end
			if d.paid >= JM.MAX_EXTRA then
				return string.format("Você já fez os %d pátios extras de hoje", JM.MAX_EXTRA)
			end
			if (s.gems or 0) < JM.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= JM.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		d.game = { lvl = lvl, board = JM.LEVELS[lvl].board, moves = 0 }
		return nil, { lvl = lvl }
	end

	A.jamMove = function(s, a)
		local d = st(s)
		local gm = d.game
		if not gm then
			return "Comece um pátio"
		end
		local ch, to = a and a.v, a and a.to
		if type(ch) ~= "string" or #ch ~= 1 or ch == "." or type(to) ~= "number" or to ~= math.floor(to) then
			return "Manobra inválida"
		end
		local nb = JM.move(gm.board, ch, to)
		if not nb then
			return "Esse veículo não chega lá"
		end
		gm.board = nb
		gm.moves += 1
		local res: any = { board = nb, moves = gm.moves }
		if JM.solved(nb) then
			local L = JM.LEVELS[gm.lvl]
			local stars = JM.stars(gm.moves, L.min)
			local rew = JM.reward(gm.lvl, stars, G.castle(s))
			G.give(s, rew)
			local key = tostring(gm.lvl)
			local before = d.stars[key] or 0
			if stars > before then
				d.stars[key] = stars
			end
			d.solved += 1
			s.stats.jamStars = G.jamStars(s)
			d.last = { win = true, lvl = gm.lvl, moves = gm.moves, stars = stars }
			res.done, res.win, res.stars, res.rew, res.lvl, res.best = true, true, stars, rew, gm.lvl, stars > before
			if stars == 3 and before < 3 then
				emit(s, string.format("🚙 %s com 3 estrelas!", L.name), "good", false)
			end
			d.game = nil
		elseif gm.moves >= JM.MAX_MOVES then
			d.last = { win = false, lvl = gm.lvl, moves = gm.moves }
			d.game = nil
			res.done, res.win = true, false
		end
		return nil, res
	end

	A.jamReset = function(s)
		local d = st(s)
		local gm = d.game
		if not gm then
			return "Nenhum pátio em andamento"
		end
		gm.board = JM.LEVELS[gm.lvl].board
		return nil, { board = gm.board, moves = gm.moves }
	end

	A.jamQuit = function(s)
		local d = st(s)
		if not d.game then
			return "Nenhum pátio em andamento"
		end
		d.last = { win = false, lvl = d.game.lvl, moves = d.game.moves }
		d.game = nil
		return nil, {}
	end

	A.jamTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and JM.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if G.jamStars(s) < t.n then
			return string.format("Junte %d estrelas", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🚙 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= JM.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. JM.HQ
		elseif G.jamTrophies(s) > 0 then
			text = "🏆 Prêmio do Pátio pronto!"
		elseif d.game then
			text = "🚙 Pátio em andamento"
		elseif G.jamFree(s) > 0 then
			text = string.format("🚙 %d pátio(s) grátis hoje · ⭐ %d/%d", G.jamFree(s), G.jamStars(s), #JM.LEVELS * 3)
		else
			text = "Volte amanhã para mais pátios grátis"
		end
		table.insert(list, { id = "jam", ic = "🚙", name = "Pátio Travado", hq = JM.HQ, open = open, ready = open and G.jamReady(s) > 0, text = text })
		return list
	end
end
