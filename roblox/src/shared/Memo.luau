-- 7x Kingdom — Memória do Quartel (lógica pura, roda no servidor): jogo da memória com 16 cartas viradas
-- (8 pares de objetos históricos). As cartas embaralhadas ficam em s._memo, que o servidor não manda para o
-- cliente: cada carta virada é revelada aqui, uma por vez. Menos erros = mais estrelas e prêmio maior.
-- Cada par achado pela primeira vez entra na coleção com uma curiosidade.
local U = if script then require(script.Parent.Util) else require("./Util")

local MO = {}
MO.HQ = 3
MO.FREE_DAY = 3 -- partidas grátis por dia
MO.EXTRA_GEMS = 15 -- partida extra
MO.MAX_EXTRA = 3 -- partidas extras por dia
MO.PAIRS = 8
MO.STARS = { 4, 8 } -- até 4 erros: 3 estrelas · até 8: 2 · mais: 1
MO.GOLD, MO.FOOD = 250, 400 -- × estrelas × nível do QG
MO.PERFECT_GEMS = 10 -- 3 estrelas
-- cartas (cada partida usa 8 destas, sorteadas)
MO.CARDS = {
	{ id = "capacete", ic = "🪖", name = "Capacete de Aço", fact = "Os capacetes de aço voltaram aos campos de batalha em 1915, na 1ª Guerra, para proteger dos estilhaços." },
	{ id = "pombo", ic = "🕊️", name = "Pombo-Correio", fact = "Em 1918, a pomba Cher Ami levou um recado que ajudou a salvar quase 200 soldados cercados." },
	{ id = "radio", ic = "📻", name = "Rádio de Campanha", fact = "Na 2ª Guerra, surgiram rádios portáteis que cabiam numa mão, os avós dos celulares." },
	{ id = "biplano", ic = "✈️", name = "Biplano", fact = "Na 1ª Guerra, os aviões começaram só observando o inimigo; depois ganharam metralhadoras." },
	{ id = "trem", ic = "🚂", name = "Trem a Vapor", fact = "Os trens levavam tropas e suprimentos; na 1ª Guerra, as ferrovias decidiam quem chegava primeiro." },
	{ id = "ancora", ic = "⚓", name = "Âncora Naval", fact = "Os navios couraçados da 1ª Guerra eram tão grandes que tinham padaria e hospital a bordo." },
	{ id = "mapa", ic = "🗺️", name = "Mapa de Campanha", fact = "Antes do GPS, os generais planejavam tudo em mapas de papel com alfinetes coloridos." },
	{ id = "medalha", ic = "🎖️", name = "Medalha", fact = "Muitos países criaram medalhas novas nas guerras mundiais para homenagear a coragem." },
	{ id = "satelite", ic = "🛰️", name = "Sputnik", fact = "Em 1957, a União Soviética lançou o Sputnik, o primeiro satélite artificial, e começou a corrida espacial." },
	{ id = "foguete", ic = "🚀", name = "Foguete", fact = "Em 1969, durante a Guerra Fria, a missão Apollo 11 levou pessoas à Lua pela primeira vez." },
	{ id = "telegrafo", ic = "📟", name = "Telégrafo", fact = "Mensagens em código Morse cruzavam oceanos por cabos no fundo do mar." },
	{ id = "bussola", ic = "🧭", name = "Bússola", fact = "Soldados e marinheiros usavam a bússola para não se perder à noite ou na neblina." },
}
MO.BY_ID = {} :: { [string]: any }
for _, c in MO.CARDS do
	MO.BY_ID[c.id] = c
end
MO.TROPHIES = {
	{ n = 10, ic = "🥉", name = "Boa Memória", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 40, ic = "🥈", name = "Memória de Elefante", rew = { gems = 120, items = { token = 1 } } },
	{ n = 120, ic = "🥇", name = "Arquivo Vivo", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
function MO.stars(miss: number): number
	return if miss <= MO.STARS[1] then 3 elseif miss <= MO.STARS[2] then 2 else 1
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "memo", name = "Memória do Quartel", text = "Estrelas na memória: %s", stat = "memoStars", tiers = { 10, 50, 150, 400 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "memo" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = MO.HQ, ic = "🃏", name = "Memória do Quartel", text = "Jogo da memória com objetos históricos: ache os pares com poucos erros.", go = "memo" })
	end
	G.Memo = MO

	-- estado visível: play, m (pares achados: posição → carta), first (1ª carta virada), miss, moves
	local function st(s)
		local d = s.memo
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, play = false, m = {}, first = nil, miss = 0, moves = 0, games = 0, stars = 0, best = nil, seen = {}, got = {}, last = nil }
			s.memo = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.memoState = st
	function G.memoFree(s): number
		return math.max(0, MO.FREE_DAY - st(s).used)
	end
	function G.memoTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in MO.TROPHIES do
			if d.stars >= t.n and not d.got[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.memoReady(s): number
		if G.castle(s) < MO.HQ then
			return 0
		end
		local d = st(s)
		return (d.play and 1 or 0) + G.memoFree(s) + G.memoTrophies(s)
	end
	-- prêmio de uma partida com tantas estrelas
	function G.memoReward(s, stars: number)
		local hq = math.max(1, G.castle(s))
		local rew: any = { gold = MO.GOLD * stars * hq, food = MO.FOOD * stars * hq }
		if stars >= 3 then
			rew.gems = MO.PERFECT_GEMS
		end
		return rew
	end
	-- embaralha 8 cartas sorteadas, em pares (rnd para os testes)
	function G.memoDeal(rnd: (() -> number)?): { string }
		local r = rnd or math.random
		local pool = {}
		for _, c in MO.CARDS do
			table.insert(pool, c.id)
		end
		local deck = {}
		for _ = 1, MO.PAIRS do
			local k = math.floor(r() * #pool) + 1
			local id = table.remove(pool, math.clamp(k, 1, #pool))
			table.insert(deck, id)
			table.insert(deck, id)
		end
		for i = #deck, 2, -1 do
			local j = math.clamp(math.floor(r() * i) + 1, 1, i)
			deck[i], deck[j] = deck[j], deck[i]
		end
		return deck
	end

	A.memoNew = function(s, a)
		if G.castle(s) < MO.HQ then
			return "A Memória do Quartel libera no QG " .. MO.HQ
		end
		local d = st(s)
		if d.play then
			return "Termine a partida atual primeiro"
		end
		local paid = false
		if G.memoFree(s) <= 0 then
			if not (a and a.paid) then
				return "Sem partidas grátis hoje"
			end
			if d.paid >= MO.MAX_EXTRA then
				return string.format("Você já jogou as %d partidas extras de hoje", MO.MAX_EXTRA)
			end
			if s.gems < MO.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			s.gems -= MO.EXTRA_GEMS
			d.paid += 1
			paid = true
		end
		if not paid then
			d.used += 1
		end
		s._memo = G.memoDeal()
		d.play, d.m, d.first, d.miss, d.moves, d.last = true, {}, nil, 0, 0, nil
		return nil, { paid = paid }
	end

	A.memoFlip = function(s, a)
		local d = st(s)
		local deck = s._memo
		if not d.play or type(deck) ~= "table" or #deck ~= MO.PAIRS * 2 then
			return "Comece uma partida"
		end
		local i = a and a.i
		if type(i) ~= "number" or i % 1 ~= 0 or i < 1 or i > #deck then
			return "Carta inválida"
		end
		if d.m[tostring(i)] then
			return "Este par já foi achado"
		end
		local id = deck[i]
		if not d.first then
			d.first = { i = i, id = id }
			d.last = nil
			return nil, { i = i, id = id }
		end
		local f = d.first
		if f.i == i then
			return "Esta carta já está virada"
		end
		d.first = nil
		d.moves += 1
		if f.id ~= id then
			d.miss += 1
			d.last = { i = f.i, a = f.id, j = i, b = id }
			return nil, { i = i, id = id, j = f.i, jd = f.id, match = false }
		end
		d.last = nil
		d.m[tostring(i)], d.m[tostring(f.i)] = id, id
		local new = not d.seen[id]
		d.seen[id] = true
		local res: any = { i = i, id = id, j = f.i, jd = id, match = true, new = new }
		local found = 0
		for _ in d.m do
			found += 1
		end
		if found >= #deck then
			-- fim da partida
			local stars = MO.stars(d.miss)
			local rew = G.memoReward(s, stars)
			G.give(s, rew)
			d.play = false
			d.games += 1
			d.stars += stars
			if not d.best or d.miss < d.best then
				d.best = d.miss
			end
			s.stats.memoStars = (s.stats.memoStars or 0) + stars
			s._memo = nil
			res.done, res.stars, res.rew, res.miss = true, stars, rew, d.miss
			emit(s, string.format("🃏 Memória completa com %d erro(s): %s", d.miss, string.rep("⭐", stars)), "good", stars >= 3)
		end
		return nil, res
	end

	A.memoTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and MO.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.got[key] then
			return "Você já pegou este troféu"
		end
		if d.stars < t.n then
			return string.format("Junte %d estrelas (%d/%d)", t.n, d.stars, t.n)
		end
		d.got[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🃏 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= MO.HQ
		local text
		if not open then
			text = "Libera no QG " .. MO.HQ
		elseif G.memoTrophies(s) > 0 then
			text = "🏆 Troféu da memória pronto!"
		elseif st(s).play then
			text = "🃏 Partida em andamento"
		elseif G.memoFree(s) > 0 then
			text = string.format("🃏 %d partida(s) grátis hoje", G.memoFree(s))
		else
			text = "Volte amanhã para mais partidas"
		end
		table.insert(list, { id = "memo", ic = "🃏", name = "Memória do Quartel", hq = MO.HQ, open = open, ready = open and G.memoReady(s) > 0, text = text })
		return list
	end
end
