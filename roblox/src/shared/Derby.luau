-- 7x Kingdom — Grande Prêmio da Cavalaria (lógica pura, roda no servidor): a cada páreo entram 5 cavalos, cada um
-- com a sua chance de vencer mostrada no painel (32%, 24%, 20%, 14% e 10%, embaralhadas entre os cavalos). Você
-- escolhe um; o vencedor e a ordem de chegada são sorteados AQUI, com essas chances. Quanto menor a chance, maior o
-- prêmio (o prêmio é proporcional a 100 ÷ chance, então a média é a mesma em qualquer cavalo). O 2º lugar paga um
-- consolo. Depois de cada páreo vem outro, com cavalos e chances novos.
local U = if script then require(script.Parent.Util) else require("./Util")

local DB = {}
DB.HQ = 6
DB.FREE_DAY = 3
DB.EXTRA_GEMS, DB.MAX_EXTRA = 10, 3 -- páreos extras: 10 Diamantes cada, até 3 por dia
DB.LANES = 5
DB.CHANCES = { 32, 24, 20, 14, 10 } -- soma 100
DB.WIN_BASE = 300 -- ouro e comida do prêmio = 300 × 100 ÷ chance × nível do QG
DB.WIN_GEMS = { { ch = 10, gems = 20 }, { ch = 14, gems = 10 } } -- zebras pagam Diamantes
DB.PLACE_FOOD = 150 -- 2º lugar: comida × nível do QG
DB.HORSES = {
	{ name = "Relâmpago", col = "#d8483a" },
	{ name = "Trovão", col = "#3a6ad8" },
	{ name = "Cometa", col = "#e8a830" },
	{ name = "Furacão", col = "#3aa85a" },
	{ name = "Estrela", col = "#8a5ad8" },
	{ name = "Sombra", col = "#3a3a44" },
	{ name = "Faísca", col = "#ff7a2a" },
	{ name = "Duque", col = "#2a8a9a" },
	{ name = "Tornado", col = "#a83a6a" },
	{ name = "Bala de Prata", col = "#9aa4b0" },
	{ name = "Ventania", col = "#6aa83a" },
	{ name = "Coroa", col = "#c8a030" },
}
DB.TROPHIES = {
	{ n = 1, ic = "🥉", name = "Primeira Vitória", rew = { gems = 30, items = { sp15 = 2 } } },
	{ n = 5, ic = "🥈", name = "Olho de Treinador", rew = { gems = 100, items = { token = 1 } } },
	{ n = 20, ic = "🥇", name = "Lenda do Hipódromo", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
DB.CALLS = {
	"E foi dada a largada!",
	"Que reta final emocionante!",
	"Venceu por uma cabeça!",
	"A torcida vai à loucura!",
	"Disparou na última curva!",
	"Que corrida de tirar o fôlego!",
}

-- prêmio de vitória para uma chance (em %)
function DB.winReward(ch: number, hq: number)
	local v = math.floor(DB.WIN_BASE * 100 / ch) * math.max(1, hq)
	local r: any = { gold = v, food = v }
	for _, g in DB.WIN_GEMS do
		if ch <= g.ch then
			r.gems = g.gems
			break
		end
	end
	return r
end

-- sorteia um índice com pesos (lista de chances); "skip" marca os já sorteados
function DB.pick(ch: { number }, skip: { [number]: boolean }, roll: number): number
	local total = 0
	for i, c in ch do
		if not skip[i] then
			total += c
		end
	end
	local x = roll * total
	local last = 1
	for i, c in ch do
		if not skip[i] then
			last = i
			if x < c then
				return i
			end
			x -= c
		end
	end
	return last
end

-- ordem de chegada: sorteios sucessivos com as chances de quem ainda não chegou
function DB.order(ch: { number }, rnd: () -> number): { number }
	local skip: { [number]: boolean } = {}
	local out = {}
	for _ = 1, #ch do
		local i = DB.pick(ch, skip, rnd())
		skip[i] = true
		table.insert(out, i)
	end
	return out
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "derby", name = "Grande Prêmio da Cavalaria", text = "Vitórias no hipódromo: %s", stat = "derbyWins", tiers = { 1, 5, 15, 40 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "derby" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = DB.HQ, ic = "🏇", name = "Grande Prêmio da Cavalaria", text = "Escolha seu cavalo no hipódromo: as chances de cada um ficam à mostra!", go = "derby" })
	end
	G.Derby = DB

	-- novo páreo: 5 cavalos diferentes e as chances embaralhadas entre eles
	local function newRace()
		local pool = {}
		for i = 1, #DB.HORSES do
			pool[i] = i
		end
		local h = {}
		for k = 1, DB.LANES do
			local j = math.random(k, #pool)
			pool[k], pool[j] = pool[j], pool[k]
			h[k] = pool[k]
		end
		local ch = table.clone(DB.CHANCES)
		for k = #ch, 2, -1 do
			local j = math.random(1, k)
			ch[k], ch[j] = ch[j], ch[k]
		end
		return { h = h, ch = ch }
	end

	-- estado: race (páreo da vez, visível), wins, total, long (menor chance que já venceu), tro, last
	local function st(s)
		local d = s.derby
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, race = newRace(), wins = 0, total = 0, long = 0, tro = {}, last = nil }
			s.derby = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.derbyState = st
	function G.derbyFree(s): number
		return math.max(0, DB.FREE_DAY - st(s).used)
	end
	function G.derbyWinReward(s, lane: number)
		local d = st(s)
		return DB.winReward(d.race.ch[lane] or 10, G.castle(s))
	end
	function G.derbyPlaceReward(s)
		return { food = DB.PLACE_FOOD * math.max(1, G.castle(s)) }
	end
	function G.derbyTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in DB.TROPHIES do
			if d.wins >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.derbyReady(s): number
		if G.castle(s) < DB.HQ then
			return 0
		end
		return G.derbyFree(s) + G.derbyTrophies(s)
	end

	A.derbyBet = function(s, a)
		if G.castle(s) < DB.HQ then
			return "O Grande Prêmio libera no QG " .. DB.HQ
		end
		local d = st(s)
		local lane = a and a.i
		if type(lane) ~= "number" or lane ~= math.floor(lane) or lane < 1 or lane > DB.LANES then
			return "Escolha um cavalo"
		end
		local paid = false
		if G.derbyFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem páreos grátis hoje"
			end
			if d.paid >= DB.MAX_EXTRA then
				return string.format("Você já correu os %d páreos extras de hoje", DB.MAX_EXTRA)
			end
			if (s.gems or 0) < DB.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= DB.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		local race = d.race
		local order = DB.order(race.ch, math.random)
		local place = table.find(order, lane) or DB.LANES
		local ch = race.ch[lane]
		local rew: any = nil
		d.total += 1
		if place == 1 then
			rew = DB.winReward(ch, G.castle(s))
			d.wins += 1
			s.stats.derbyWins = d.wins
			if d.long == 0 or ch < d.long then
				d.long = ch
			end
			emit(s, string.format("🏇 %s venceu o páreo! (chance de %d%%)", DB.HORSES[race.h[lane]].name, ch), "good", ch <= 14)
		elseif place == 2 then
			rew = G.derbyPlaceReward(s)
		end
		if rew then
			G.give(s, rew)
		end
		local call = DB.CALLS[math.random(1, #DB.CALLS)]
		d.last = { h = race.h, ch = race.ch, pick = lane, order = order, place = place, call = call }
		d.race = newRace()
		local res: any = { order = order, place = place, win = place == 1, call = call }
		if rew then
			res.rew = rew
		end
		return nil, res
	end

	A.derbyTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and DB.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.wins < t.n then
			return string.format("Vença %d páreo(s)", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🏇 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= DB.HQ
		local text
		if not open then
			text = "Libera no QG " .. DB.HQ
		elseif G.derbyTrophies(s) > 0 then
			text = "🏆 Troféu do hipódromo pronto!"
		elseif G.derbyFree(s) > 0 then
			text = string.format("🏇 %d páreo(s) grátis hoje", G.derbyFree(s))
		else
			text = "Volte amanhã para mais páreos grátis"
		end
		table.insert(list, { id = "derby", ic = "🏇", name = "Grande Prêmio da Cavalaria", hq = DB.HQ, open = open, ready = open and G.derbyReady(s) > 0, text = text })
		return list
	end
end
