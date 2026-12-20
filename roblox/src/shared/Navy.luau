-- 7x Kingdom — Batalha Naval do Almirantado (lógica pura, roda no servidor): duas frotas escondidas num mar 6×6.
-- Você atira no mar do rival; acertou, atira de novo; errou, o almirante rival atira no seu mar. Afunde os 4 navios
-- dele antes que ele afunde os seus. A posição da frota inimiga fica só no servidor (s._navy) e cada tiro do rival é
-- sorteado aqui, com a "pontaria" mostrada no painel. Uma vez por partida dá para usar o radar numa área 3×3.
local U = if script then require(script.Parent.Util) else require("./Util")

local NV = {}
NV.HQ = 9
NV.N = 6
NV.FREE_DAY = 3
NV.EXTRA_GEMS, NV.MAX_EXTRA = 10, 3
NV.FLEET = {
	{ name = "Encouraçado", ic = "🚢", len = 3 },
	{ name = "Cruzador", ic = "🛳️", len = 2 },
	{ name = "Destróier", ic = "⛴️", len = 2 },
	{ name = "Lancha", ic = "🚤", len = 1 },
}
-- smart = chance (%) de o rival mirar em volta de um acerto em vez de atirar a esmo
NV.RIVALS = {
	{ name = "Capitã Marina", ic = "⚓", smart = 35, text = "Atira quase sempre a esmo." },
	{ name = "Almirante Ferro", ic = "🎖️", smart = 70, text = "Quando acerta, costuma caçar o resto do navio." },
	{ name = "Almirante Tormenta", ic = "🌊", smart = 100, text = "Sempre caça o navio que acertou e evita a água em volta dos navios afundados." },
}
NV.WIN_BASE = 500 -- ouro e comida × degrau × QG
NV.WIN_GEMS = 5 -- × degrau
NV.PERFECT_GEMS = 10 -- vitória sem perder navio
NV.LOSE_FOOD = 120 -- × QG
NV.CHAMP = { gems = 40, items = { token = 1 } }
NV.TROPHIES = {
	{ n = 3, ic = "🥉", name = "Marinheiro de Primeira", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 15, ic = "🥈", name = "Capitão de Mar e Guerra", rew = { gems = 120, items = { token = 1 } } },
	{ n = 50, ic = "🥇", name = "Lobo do Mar", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
NV.TIPS = {
	"Acertou? Atire nas casas do lado (cima, baixo, esquerda, direita) até afundar o navio.",
	"Os navios nunca encostam uns nos outros, nem na diagonal: em volta de um navio afundado só tem água.",
	"Use o radar numa área grande e ainda sem tiros: o número diz quantas partes de navio estão ali.",
	"Antes do primeiro tiro você pode reposicionar a sua frota de graça.",
}

local function rc(i: number): (number, number)
	return (i - 1) // NV.N, (i - 1) % NV.N
end
local function idx(r: number, c: number): number
	return r * NV.N + c + 1
end
NV.rc, NV.idx = rc, idx

-- vizinhos em cruz (dentro do mar)
function NV.cross(i: number): { number }
	local r, c = rc(i)
	local out = {}
	for _, d in { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } } do
		local rr, cc = r + d[1], c + d[2]
		if rr >= 0 and rr < NV.N and cc >= 0 and cc < NV.N then
			table.insert(out, idx(rr, cc))
		end
	end
	return out
end

-- área 3×3 em volta (inclui a própria casa)
function NV.area(i: number): { number }
	local r, c = rc(i)
	local out = {}
	for dr = -1, 1 do
		for dc = -1, 1 do
			local rr, cc = r + dr, c + dc
			if rr >= 0 and rr < NV.N and cc >= 0 and cc < NV.N then
				table.insert(out, idx(rr, cc))
			end
		end
	end
	return out
end

-- posiciona a frota: devolve 36 casas com o número do navio (0 = água). Navios não encostam nem na diagonal.
function NV.place(rnd: (number, number) -> number): { number }
	local total = NV.N * NV.N
	for attempt = 1, 60 do
		local g = table.create(total, 0)
		local ok = true
		for k, sh in NV.FLEET do
			local placed = false
			for _ = 1, 200 do
				local horiz = rnd(1, 2) == 1
				local r = rnd(0, NV.N - (if horiz then 1 else sh.len))
				local c = rnd(0, NV.N - (if horiz then sh.len else 1))
				local cells = {}
				local free = true
				for j = 0, sh.len - 1 do
					local i = if horiz then idx(r, c + j) else idx(r + j, c)
					table.insert(cells, i)
					for _, a in NV.area(i) do
						if g[a] ~= 0 and (attempt < 60) then
							free = false
						end
					end
					if g[i] ~= 0 then
						free = false
					end
				end
				if free then
					for _, i in cells do
						g[i] = k
					end
					placed = true
					break
				end
			end
			if not placed then
				ok = false
				break
			end
		end
		if ok then
			return g
		end
	end
	error("frota sem espaço") -- nunca chega aqui: com 6×6 e 8 casas de navio sempre cabe
end

-- casas de um navio
function NV.cellsOf(g: { number }, k: number): { number }
	local out = {}
	for i, v in g do
		if v == k then
			table.insert(out, i)
		end
	end
	return out
end

-- o navio k afundou? (todas as casas acertadas em `hits`, onde 2/3 = acerto)
function NV.isSunk(g: { number }, hits: { number }, k: number): boolean
	for i, v in g do
		if v == k and (hits[i] or 0) < 2 then
			return false
		end
	end
	return true
end

function NV.allSunk(g: { number }, hits: { number }): boolean
	for k in NV.FLEET do
		if not NV.isSunk(g, hits, k) then
			return false
		end
	end
	return true
end

-- tiro do rival no seu mar. hitMe: 0 = sem tiro, 1 = água, 2 = acerto, 3 = navio afundado.
function NV.aiPick(hitMe: { number }, smart: number, rnd: (number, number) -> number): number
	local open = {}
	local banned: { [number]: boolean } = {}
	if smart >= 100 then
		-- conhece a regra: em volta de navio afundado só tem água
		for i, v in hitMe do
			if v == 3 then
				for _, a in NV.area(i) do
					banned[a] = true
				end
			end
		end
	end
	for i, v in hitMe do
		if v == 0 then
			table.insert(open, i)
		end
	end
	local live = {}
	for i, v in hitMe do
		if v == 2 then
			table.insert(live, i)
		end
	end
	if #live > 0 and rnd(1, 100) <= smart then
		-- dois acertos em linha: só continua na mesma linha
		local horiz, vert = false, false
		for _, a in live do
			for _, b in live do
				if b == a + 1 and rc(a) == rc(b) then
					horiz = true
				elseif b == a + NV.N then
					vert = true
				end
			end
		end
		local cand = {}
		for _, a in live do
			local ra, ca = rc(a)
			for _, n in NV.cross(a) do
				local rn, cn = rc(n)
				if hitMe[n] == 0 and not banned[n] and (not horiz or rn == ra) and (not vert or cn == ca) then
					table.insert(cand, n)
				end
			end
		end
		if #cand > 0 then
			return cand[rnd(1, #cand)]
		end
	end
	local pool = {}
	for _, i in open do
		if not banned[i] then
			table.insert(pool, i)
		end
	end
	if #pool == 0 then
		pool = open
	end
	return pool[rnd(1, #pool)]
end

-- quantas partes de navio ainda não atingidas há na área 3×3
function NV.scan(g: { number }, shots: { number }, i: number): number
	local n = 0
	for _, a in NV.area(i) do
		if g[a] ~= 0 and (shots[a] or 0) < 2 then
			n += 1
		end
	end
	return n
end

function NV.winReward(step: number, hq: number, perfect: boolean)
	hq = math.max(1, hq)
	local v = NV.WIN_BASE * step * hq
	local r: any = { gold = v, food = v, gems = NV.WIN_GEMS * step + (if perfect then NV.PERFECT_GEMS else 0) }
	return r
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "navy", name = "Batalha Naval do Almirantado", text = "Batalhas navais vencidas: %s", stat = "navyWins", tiers = { 1, 10, 30, 80 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "navy" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = NV.HQ, ic = "⚓", name = "Batalha Naval do Almirantado", text = "Encontre e afunde a frota escondida do almirante rival antes que ele afunde a sua!", go = "navy" })
	end
	G.Navy = NV

	-- estado: game (partida ou nil): rival, mine (sua frota), hitMe (tiros recebidos), shots (seus tiros), sunk (navios
	-- inimigos afundados), scan, fired
	local function st(s)
		local d = s.navy
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, step = 1, game = nil, wins = 0, games = 0, champs = 0, tro = {}, last = nil }
			s.navy = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.navyState = st
	function G.navyFree(s): number
		return math.max(0, NV.FREE_DAY - st(s).used)
	end
	function G.navyTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in NV.TROPHIES do
			if d.wins >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.navyReady(s): number
		if G.castle(s) < NV.HQ then
			return 0
		end
		local d = st(s)
		return (if d.game then 1 else G.navyFree(s)) + G.navyTrophies(s)
	end

	local function hidden(s)
		local h = s._navy
		if type(h) ~= "table" then
			h = {}
			s._navy = h
		end
		return h
	end

	-- casas afundadas viram 3 no mar indicado
	local function markSunk(g: { number }, hits: { number }, k: number)
		for _, i in NV.cellsOf(g, k) do
			hits[i] = 3
		end
	end

	local function finish(s, d, win: boolean)
		local gm = d.game
		local hq = G.castle(s)
		local res: any = { done = true, win = win }
		d.games += 1
		if win then
			local lost = 0
			for k in NV.FLEET do
				if NV.isSunk(gm.mine, gm.hitMe, k) then
					lost += 1
				end
			end
			local perfect = lost == 0
			local rew = NV.winReward(d.step, hq, perfect)
			local champ = d.step >= #NV.RIVALS
			if champ then
				rew.gems = (rew.gems or 0) + NV.CHAMP.gems
				rew.items = U.copy(NV.CHAMP.items)
				d.champs += 1
			end
			G.give(s, rew)
			d.wins += 1
			s.stats.navyWins = d.wins
			res.rew, res.perfect, res.champ = rew, perfect, champ
			d.last = { win = true, rival = gm.rival, perfect = perfect }
			if champ then
				d.step = 1
				emit(s, "⚓ Você venceu o Almirante Tormenta e é o campeão dos mares!", "good", true)
			else
				d.step += 1
			end
		else
			local rew = { food = NV.LOSE_FOOD * math.max(1, hq) }
			G.give(s, rew)
			res.rew = rew
			d.last = { win = false, rival = gm.rival }
			-- mostra onde estava a frota inimiga
			res.foe = U.copy(hidden(s).foe or {})
		end
		d.game = nil
		s._navy = nil
		return res
	end

	A.navyStart = function(s, a)
		if G.castle(s) < NV.HQ then
			return "A Batalha Naval libera no QG " .. NV.HQ
		end
		local d = st(s)
		if d.game then
			return "Termine a batalha em andamento"
		end
		local paid = false
		if G.navyFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem batalhas grátis hoje"
			end
			if d.paid >= NV.MAX_EXTRA then
				return string.format("Você já jogou as %d batalhas extras de hoje", NV.MAX_EXTRA)
			end
			if (s.gems or 0) < NV.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= NV.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		local total = NV.N * NV.N
		d.game = { rival = math.clamp(d.step, 1, #NV.RIVALS), mine = NV.place(math.random), hitMe = table.create(total, 0), shots = table.create(total, 0), sunk = {}, scan = nil, fired = 0 }
		hidden(s).foe = NV.place(math.random)
		return nil, { rival = d.game.rival }
	end

	A.navyShuffle = function(s)
		local d = st(s)
		local gm = d.game
		if not gm then
			return "Comece uma batalha"
		end
		if gm.fired > 0 then
			return "A frota só muda antes do primeiro tiro"
		end
		gm.mine = NV.place(math.random)
		return nil, {}
	end

	A.navyFire = function(s, a)
		local d = st(s)
		local gm = d.game
		local foe = hidden(s).foe
		if not gm or not foe then
			return "Comece uma batalha"
		end
		local i = a and a.i
		local total = NV.N * NV.N
		if type(i) ~= "number" or i ~= math.floor(i) or i < 1 or i > total then
			return "Escolha uma casa do mar inimigo"
		end
		if gm.shots[i] ~= 0 then
			return "Você já atirou aí"
		end
		gm.fired += 1
		local res: any = { i = i }
		local k = foe[i]
		if k ~= 0 then
			gm.shots[i] = 2
			res.hit = true
			if NV.isSunk(foe, gm.shots, k) then
				markSunk(foe, gm.shots, k)
				table.insert(gm.sunk, k)
				res.sunk = k
				if NV.allSunk(foe, gm.shots) then
					local fin = finish(s, d, true)
					for kk, v in fin do
						res[kk] = v
					end
					return nil, res
				end
			end
			return nil, res
		end
		gm.shots[i] = 1
		-- vez do rival: atira até errar
		local smart = NV.RIVALS[gm.rival].smart
		local foeShots = {}
		for _ = 1, total do
			local j = NV.aiPick(gm.hitMe, smart, math.random)
			local kk = gm.mine[j]
			local shot: any = { i = j }
			if kk ~= 0 then
				gm.hitMe[j] = 2
				shot.hit = true
				if NV.isSunk(gm.mine, gm.hitMe, kk) then
					markSunk(gm.mine, gm.hitMe, kk)
					shot.sunk = kk
				end
				table.insert(foeShots, shot)
				if NV.allSunk(gm.mine, gm.hitMe) then
					res.foeShots = foeShots
					local fin = finish(s, d, false)
					for x, v in fin do
						res[x] = v
					end
					return nil, res
				end
			else
				gm.hitMe[j] = 1
				table.insert(foeShots, shot)
				break
			end
		end
		res.foeShots = foeShots
		return nil, res
	end

	A.navyScan = function(s, a)
		local d = st(s)
		local gm = d.game
		local foe = hidden(s).foe
		if not gm or not foe then
			return "Comece uma batalha"
		end
		if gm.scan then
			return "O radar já foi usado nesta batalha"
		end
		local i = a and a.i
		if type(i) ~= "number" or i ~= math.floor(i) or i < 1 or i > NV.N * NV.N then
			return "Escolha onde usar o radar"
		end
		local n = NV.scan(foe, gm.shots, i)
		gm.scan = { i = i, n = n }
		return nil, { i = i, n = n }
	end

	A.navyQuit = function(s)
		local d = st(s)
		local gm = d.game
		if not gm then
			return "Nenhuma batalha em andamento"
		end
		d.games += 1
		d.last = { win = false, rival = gm.rival, quit = true }
		d.game = nil
		s._navy = nil
		return nil, {}
	end

	A.navyTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and NV.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.wins < t.n then
			return string.format("Vença %d batalhas navais", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "⚓ Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= NV.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. NV.HQ
		elseif G.navyTrophies(s) > 0 then
			text = "🏆 Troféu da Batalha Naval pronto!"
		elseif d.game then
			text = "⚓ Batalha em andamento: é a sua vez de atirar"
		elseif G.navyFree(s) > 0 then
			text = string.format("⚓ %d batalha(s) grátis hoje", G.navyFree(s))
		else
			text = "Volte amanhã para mais batalhas grátis"
		end
		table.insert(list, { id = "navy", ic = "⚓", name = "Batalha Naval do Almirantado", hq = NV.HQ, open = open, ready = open and G.navyReady(s) > 0, text = text })
		return list
	end
end
