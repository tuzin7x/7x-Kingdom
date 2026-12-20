-- 7x Kingdom — Mosaico Secreto (lógica pura, roda no servidor): uma foto aérea secreta virou um quadro de casas. Os
-- números de cada fileira e coluna dizem quantas casas seguidas estão pintadas, em ordem. Pinte as casas certas (ou
-- marque com ✖ as vazias) até a foto aparecer. A foto é sorteada e girada AQUI, a resposta fica só no servidor e
-- cada casa é conferida lá: errar custa um coração e a casa se revela. As fotos reveladas vão para o álbum.
local U = if script then require(script.Parent.Util) else require("./Util")

local MO = {}
MO.HQ = 7
MO.FREE_DAY = 3
MO.EXTRA_GEMS, MO.MAX_EXTRA = 10, 3
MO.HEARTS = 3
MO.SIZES = {
	{ n = 5, name = "Recruta (5×5)", gold = 300, gems = { 8, 4, 0 } },
	{ n = 8, name = "Veterano (8×8)", gold = 800, gems = { 22, 10, 4 } },
}
-- fotos: "#" = pintada
MO.PICS = {
	{ id = "star", n = 5, ic = "⭐", name = "Estrela", rows = { "..#..", ".###.", "#####", ".###.", ".#.#." } },
	{ id = "heart", n = 5, ic = "❤️", name = "Coração", rows = { ".#.#.", "#####", "#####", ".###.", "..#.." } },
	{ id = "anchor", n = 5, ic = "⚓", name = "Âncora", rows = { "..#..", "#####", "..#..", "#.#.#", ".###." } },
	{ id = "boat", n = 5, ic = "⛵", name = "Veleiro", rows = { "..#..", "..##.", "..#..", "#####", ".###." } },
	{ id = "cup", n = 5, ic = "🏆", name = "Taça", rows = { "#####", "#####", ".###.", "..#..", ".###." } },
	{ id = "arrow", n = 5, ic = "⬆️", name = "Seta", rows = { "..#..", ".###.", "#.#.#", "..#..", "..#.." } },
	{ id = "tank", n = 8, ic = "🛡️", name = "Tanque", rows = { "...##...", "..####..", "..######", ".######.", "########", "#.#..#.#", ".######.", "........" } },
	{ id = "plane", n = 8, ic = "✈️", name = "Avião", rows = { "...##...", "...##...", "########", "########", "...##...", "...##...", "..####..", "...##..." } },
	{ id = "ship", n = 8, ic = "🚢", name = "Navio", rows = { "...#....", "...##...", "...###..", "...#....", "########", ".######.", "..####..", "........" } },
	{ id = "castle", n = 8, ic = "🏰", name = "Castelo", rows = { "#.#..#.#", "########", ".######.", ".#.##.#.", ".######.", ".######.", ".##..##.", ".##..##." } },
	{ id = "medal", n = 8, ic = "🎖️", name = "Medalha", rows = { "##....##", ".##..##.", "..####..", "...##...", "..####..", ".######.", ".######.", "..####.." } },
	{ id = "helmet", n = 8, ic = "🪖", name = "Capacete", rows = { "........", "..####..", ".######.", ".######.", "########", "########", "#......#", "........" } },
}
MO.ALBUM_REW = { gems = 150, items = { token = 2 } }
MO.TROPHIES = {
	{ n = 3, ic = "🥉", name = "Intérprete de Fotos", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 15, ic = "🥈", name = "Olho de Águia", rew = { gems = 120, items = { token = 1 } } },
	{ n = 50, ic = "🥇", name = "Chefe do Reconhecimento", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
MO.TIPS = {
	"Comece pelos números grandes: numa fileira de 5, um 5 pinta tudo e um 4 pinta as 3 do meio.",
	"Fileira com 0 fica toda vazia: marque com ✖ para não errar.",
	"Quando os números de uma fileira já estão completos, o resto dela é vazio.",
}

function MO.size(n: any)
	for _, z in MO.SIZES do
		if z.n == n then
			return z
		end
	end
	return nil
end

function MO.pic(id: string)
	for _, p in MO.PICS do
		if p.id == id then
			return p
		end
	end
	return nil
end

-- quadro da foto (1 = pintada) com giro (0 a 3) e espelho
function MO.grid(p, rot: number, mirror: boolean): { number }
	local n = p.n
	local g = table.create(n * n, 0)
	for r = 0, n - 1 do
		for c = 0, n - 1 do
			local rr, cc = r, c
			if mirror then
				cc = n - 1 - cc
			end
			for _ = 1, rot do
				rr, cc = cc, n - 1 - rr
			end
			if string.sub(p.rows[rr + 1], cc + 1, cc + 1) == "#" then
				g[r * n + c + 1] = 1
			end
		end
	end
	return g
end

local function runs(cells: { number }): { number }
	local out, k = {}, 0
	for _, v in cells do
		if v == 1 then
			k += 1
		elseif k > 0 then
			table.insert(out, k)
			k = 0
		end
	end
	if k > 0 then
		table.insert(out, k)
	end
	if #out == 0 then
		out = { 0 }
	end
	return out
end

-- números das fileiras e das colunas
function MO.clues(g: { number }, n: number): ({ { number } }, { { number } })
	local rows, cols = {}, {}
	for r = 0, n - 1 do
		local line = {}
		for c = 0, n - 1 do
			table.insert(line, g[r * n + c + 1])
		end
		table.insert(rows, runs(line))
	end
	for c = 0, n - 1 do
		local line = {}
		for r = 0, n - 1 do
			table.insert(line, g[r * n + c + 1])
		end
		table.insert(cols, runs(line))
	end
	return rows, cols
end

-- resolve só por lógica de linhas (para conferir que a foto tem uma solução sem chute)
local function placements(clue: { number }, n: number): { { number } }
	local out = {}
	if #clue == 1 and clue[1] == 0 then
		table.insert(out, table.create(n, 0))
		return out
	end
	local function rec(k: number, start: number, line: { number })
		if k > #clue then
			table.insert(out, table.clone(line))
			return
		end
		local rest = 0
		for j = k + 1, #clue do
			rest += clue[j] + 1
		end
		for s = start, n - clue[k] - rest do
			local l2 = table.clone(line)
			for x = s, s + clue[k] - 1 do
				l2[x + 1] = 1
			end
			rec(k + 1, s + clue[k] + 1, l2)
		end
	end
	rec(1, 0, table.create(n, 0))
	return out
end

function MO.lineSolve(rows: { { number } }, cols: { { number } }, n: number): boolean
	local g = table.create(n * n, -1)
	local function pass(isRow: boolean, k: number): boolean
		local clue = if isRow then rows[k + 1] else cols[k + 1]
		local idx = {}
		for j = 0, n - 1 do
			idx[j + 1] = if isRow then k * n + j + 1 else j * n + k + 1
		end
		local fits = {}
		for _, pl in placements(clue, n) do
			local ok = true
			for j = 1, n do
				local v = g[idx[j]]
				if v ~= -1 and v ~= pl[j] then
					ok = false
					break
				end
			end
			if ok then
				table.insert(fits, pl)
			end
		end
		local changed = false
		for j = 1, n do
			if g[idx[j]] == -1 and #fits > 0 then
				local v = fits[1][j]
				local same = true
				for f = 2, #fits do
					if fits[f][j] ~= v then
						same = false
						break
					end
				end
				if same then
					g[idx[j]] = v
					changed = true
				end
			end
		end
		return changed
	end
	for _ = 1, 50 do
		local any = false
		for k = 0, n - 1 do
			any = pass(true, k) or any
			any = pass(false, k) or any
		end
		if not any then
			break
		end
	end
	for i = 1, n * n do
		if g[i] == -1 then
			return false
		end
	end
	return true
end

function MO.stars(hearts: number): number
	return math.clamp(hearts, 1, 3)
end

function MO.reward(z, stars: number, hq: number)
	hq = math.max(1, hq)
	local mult = ({ 0.5, 0.75, 1 })[stars] or 0.5
	local r: any = { gold = math.floor(z.gold * hq * mult), food = math.floor(z.gold * hq * mult) }
	local gm = z.gems[4 - stars] or 0
	if gm > 0 then
		r.gems = gm
	end
	return r
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "mosaic", name = "Mosaico Secreto", text = "Fotos reveladas: %s", stat = "mosaicSolved", tiers = { 1, 10, 30, 80 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "mosaic" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = MO.HQ, ic = "🖼️", name = "Mosaico Secreto", text = "Use os números das fileiras e colunas para revelar fotos aéreas secretas!", go = "mosaic" })
	end
	G.Mosaic = MO

	-- estado: game {size, grid (0 = ?, 1 = pintada, 2 = vazia), rows, cols, hearts, wrong (último erro), bad (casas erradas)} ou nil; album[id] = true
	local function st(s)
		local d = s.mosaic
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, game = nil, solved = 0, album = {}, albumDone = false, tro = {}, last = nil }
			s.mosaic = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.mosaicState = st
	function G.mosaicFree(s): number
		return math.max(0, MO.FREE_DAY - st(s).used)
	end
	function G.mosaicAlbumCount(s): number
		local n = 0
		for _, p in MO.PICS do
			if st(s).album[p.id] then
				n += 1
			end
		end
		return n
	end
	function G.mosaicTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in MO.TROPHIES do
			if d.solved >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		if not d.albumDone and G.mosaicAlbumCount(s) >= #MO.PICS then
			n += 1
		end
		return n
	end
	function G.mosaicReady(s): number
		if G.castle(s) < MO.HQ then
			return 0
		end
		local d = st(s)
		return (if d.game then 1 else G.mosaicFree(s)) + G.mosaicTrophies(s)
	end

	A.mosaicNew = function(s, a)
		if G.castle(s) < MO.HQ then
			return "O Mosaico Secreto libera no QG " .. MO.HQ
		end
		local d = st(s)
		if d.game then
			return "Termine o mosaico em andamento"
		end
		local z = MO.size(a and a.size)
		if not z then
			return "Escolha o tamanho do quadro"
		end
		local paid = false
		if G.mosaicFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem mosaicos grátis hoje"
			end
			if d.paid >= MO.MAX_EXTRA then
				return string.format("Você já fez os %d mosaicos extras de hoje", MO.MAX_EXTRA)
			end
			if (s.gems or 0) < MO.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= MO.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		-- sorteia uma foto do tamanho, dando preferência às que ainda faltam no álbum
		local pool, missing = {}, {}
		for _, p in MO.PICS do
			if p.n == z.n then
				table.insert(pool, p)
				if not d.album[p.id] then
					table.insert(missing, p)
				end
			end
		end
		local list = if #missing > 0 then missing else pool
		local p = list[math.random(1, #list)]
		local sol = MO.grid(p, math.random(0, 3), math.random(1, 2) == 1)
		local rows, cols = MO.clues(sol, z.n)
		d.game = { size = z.n, grid = table.create(z.n * z.n, 0), rows = rows, cols = cols, hearts = MO.HEARTS, wrong = 0, bad = {} }
		s._mosaic = { sol = sol, pic = p.id }
		return nil, { size = z.n }
	end

	A.mosaicMark = function(s, a)
		local d = st(s)
		local gm = d.game
		local hid = s._mosaic
		if not gm or type(hid) ~= "table" then
			return "Comece um mosaico"
		end
		local n = gm.size
		local i = a and a.i
		if type(i) ~= "number" or i ~= math.floor(i) or i < 1 or i > n * n then
			return "Escolha uma casa"
		end
		if gm.grid[i] ~= 0 then
			return "Essa casa já foi revelada"
		end
		local fill = a and a.fill == true
		local real = hid.sol[i]
		local res: any = { i = i }
		gm.grid[i] = if real == 1 then 1 else 2
		if (real == 1) ~= fill then
			gm.hearts -= 1
			gm.wrong = i
			gm.bad = gm.bad or {}
			gm.bad[tostring(i)] = true
			res.wrong = true
		else
			gm.wrong = 0
		end
		res.v = gm.grid[i]
		-- terminou? todas as pintadas reveladas
		local done = true
		for k = 1, n * n do
			if hid.sol[k] == 1 and gm.grid[k] ~= 1 then
				done = false
				break
			end
		end
		if done then
			local z = MO.size(n)
			local stars = MO.stars(gm.hearts)
			local rew = MO.reward(z, stars, G.castle(s))
			G.give(s, rew)
			d.solved += 1
			s.stats.mosaicSolved = d.solved
			local first = not d.album[hid.pic]
			d.album[hid.pic] = true
			d.last = { win = true, pic = hid.pic, stars = stars, sol = hid.sol, size = n }
			d.game = nil
			s._mosaic = nil
			res.done, res.win, res.stars, res.rew, res.pic, res.first, res.sol = true, true, stars, rew, hid.pic, first, d.last.sol
			if first and G.mosaicAlbumCount(s) >= #MO.PICS and not d.albumDone then
				emit(s, "🖼️ Álbum de fotos secretas completo: pegue o prêmio!", "good", true)
			end
		elseif gm.hearts <= 0 then
			d.last = { win = false, pic = hid.pic, sol = hid.sol, size = n }
			d.game = nil
			s._mosaic = nil
			res.done, res.win, res.sol, res.pic = true, false, d.last.sol, hid.pic
		end
		return nil, res
	end

	A.mosaicQuit = function(s)
		local d = st(s)
		if not d.game then
			return "Nenhum mosaico em andamento"
		end
		d.last = { win = false, size = d.game.size }
		d.game = nil
		s._mosaic = nil
		return nil, {}
	end

	A.mosaicAlbum = function(s)
		local d = st(s)
		if d.albumDone then
			return "Você já pegou o prêmio do álbum"
		end
		if G.mosaicAlbumCount(s) < #MO.PICS then
			return string.format("Revele as %d fotos do álbum", #MO.PICS)
		end
		d.albumDone = true
		local rew = U.copy(MO.ALBUM_REW)
		G.give(s, rew)
		emit(s, "🖼️ Álbum de fotos secretas completo!", "good", true)
		return nil, { rew = rew }
	end

	A.mosaicTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and MO.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.solved < t.n then
			return string.format("Revele %d fotos", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🖼️ Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= MO.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. MO.HQ
		elseif G.mosaicTrophies(s) > 0 then
			text = "🏆 Prêmio do Mosaico pronto!"
		elseif d.game then
			text = "🖼️ Mosaico em andamento"
		elseif G.mosaicFree(s) > 0 then
			text = string.format("🖼️ %d mosaico(s) grátis hoje · álbum: %d/%d", G.mosaicFree(s), G.mosaicAlbumCount(s), #MO.PICS)
		else
			text = "Volte amanhã para mais mosaicos grátis"
		end
		table.insert(list, { id = "mosaic", ic = "🖼️", name = "Mosaico Secreto", hq = MO.HQ, open = open, ready = open and G.mosaicReady(s) > 0, text = text })
		return list
	end
end
