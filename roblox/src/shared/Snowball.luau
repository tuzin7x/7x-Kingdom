-- 7x Kingdom — Guerra de Bolas de Neve (lógica pura, roda no servidor): evento da Trégua de Natal (15/12 a 6/1),
-- inspirado no Natal de 1914, quando soldados das trincheiras saíram para jogar na neve. Você enfrenta um pelotão
-- rival. Em cada rodada você escolhe em qual dos 3 montes de neve mirar e atrás de qual se esconder. O rival se esconde
-- com as preferências MOSTRADAS no painel (em %) e mira num monte ao acaso (1 em 3). As duas escolhas dele são sorteadas
-- AQUI, depois da sua. Quem acertar 3 bolas primeiro vence; empatou em 3, segue até alguém passar na frente.
-- Vitórias da temporada liberam medalhas com prêmios fixos. A temporada recomeça a cada Natal.
local SB = {}
SB.HQ = 2
SB.FREE = 3 -- guerras grátis por dia
SB.EXTRA, SB.MAX_EXTRA = 10, 3 -- guerra extra por diamantes (até 3 por dia)
SB.TARGET = 3 -- bolas certeiras para vencer
SB.MAX_ROUNDS = 12 -- rodadas demais: vence quem tiver mais acertos (empate = derrota)
SB.FORTS = {
	{ ic = "⛄", name = "Boneco" },
	{ ic = "🌲", name = "Pinheiro" },
	{ ic = "🧱", name = "Muralha de gelo" },
}
-- pelotões rivais (um diferente a cada guerra): chance (%) de se esconder em cada monte, sempre somando 100
SB.RIVALS = {
	{ name = "Pelotão do Gorro Vermelho", ic = "🎅", hide = { 50, 30, 20 }, col = "#c0392b" },
	{ name = "Esquadrão Pinguim", ic = "🐧", hide = { 20, 50, 30 }, col = "#2c3e50" },
	{ name = "Brigada do Cachecol", ic = "🧣", hide = { 25, 25, 50 }, col = "#16a085" },
	{ name = "Companhia da Rena", ic = "🦌", hide = { 45, 10, 45 }, col = "#8e5b3a" },
	{ name = "Batalhão do Floco", ic = "❄️", hide = { 34, 33, 33 }, col = "#5dade2" },
}
SB.WIN = { gems = 8 } -- mais 600 de ouro × QG
SB.WIN_GOLD = 600
SB.LOSE = { food = 300 } -- × QG
SB.MEDALS = {
	{ n = 1, ic = "❄️", name = "Primeira bola", rew = { gems = 20, items = { sp15 = 1 } } },
	{ n = 3, ic = "⛄", name = "Atirador de neve", rew = { items = { sp60 = 1 }, gems = 20 } },
	{ n = 6, ic = "🧤", name = "Luva de ouro", rew = { gems = 40, items = { token = 1 } } },
	{ n = 10, ic = "🏔️", name = "Rei da montanha", rew = { gems = 80, items = { sp480 = 1 } } },
	{ n = 15, ic = "🏆", name = "Campeão da Trégua", rew = { gems = 150, items = { xp5 = 1, token = 1 } } },
}
SB.TIPS = {
	"Olhe as preferências do rival: mire no monte com a maior chance.",
	"O rival mira ao acaso: qualquer esconderijo tem 1 chance em 3 de levar bola.",
	"No Natal de 1914, soldados saíram das trincheiras para jogar futebol e bolas de neve.",
}

-- sorteio do servidor (os testes trocam por uma sequência fixa)
SB.rnd = function(a: number?, b: number?): number
	if a and b then
		return math.random(a, b)
	end
	return math.random()
end

-- temporada de Natal: dezembro conta para o ano dele, janeiro para o ano anterior
function SB.season(t: number): number
	local d = os.date("!*t", math.floor(t)) :: any
	return if d.month == 1 then d.year - 1 else d.year
end

-- monte sorteado por pesos (roll de 0 a 1)
function SB.pick(pref: { number }, roll: number): number
	local x = roll * 100
	for i, p in pref do
		if x < p then
			return i
		end
		x -= p
	end
	return #pref
end

-- fim da guerra? (true, venceu?)
function SB.over(me: number, foe: number, rounds: number): (boolean, boolean)
	if (me >= SB.TARGET or foe >= SB.TARGET) and me ~= foe then
		return true, me > foe
	end
	if rounds >= SB.MAX_ROUNDS then
		return true, me > foe
	end
	return false, false
end

local function addRew(a: any, b: any)
	for k, v in b do
		if type(v) == "number" then
			a[k] = (a[k] or 0) + v
		elseif type(v) == "table" then
			a[k] = a[k] or {}
			for k2, v2 in v do
				a[k][k2] = (a[k][k2] or 0) + v2
			end
		end
	end
	return a
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	G.Snowball = SB
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "snowball" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = SB.HQ, ic = "❄️", name = "Guerra de Bolas de Neve", text = "No Natal, mire, esconda-se e vença os pelotões rivais numa guerra de bolas de neve!", go = "snowball" })
	end

	-- estado: season, day, used, paid, wins (temporada), games, med {["i"]=true}, match, last
	local function st(s)
		local d = s.snowball
		if type(d) ~= "table" then
			d = { season = 0, day = 0, used = 0, paid = 0, wins = 0, games = 0, med = {}, match = nil, last = nil }
			s.snowball = d
		end
		local season = SB.season(G.now())
		if d.season ~= season then
			d.season, d.wins, d.games, d.med, d.match, d.last = season, 0, 0, {}, nil, nil
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		if type(d.med) ~= "table" then
			d.med = {}
		end
		return d
	end
	G.snowballState = st

	function G.snowballOn(): boolean
		return G.xmasOn()
	end
	function G.snowballFree(s): number
		return math.max(0, SB.FREE - st(s).used)
	end
	-- pelotão da próxima guerra (gira a cada partida)
	function G.snowballRival(s): number
		return (st(s).games % #SB.RIVALS) + 1
	end
	function G.snowballWinReward(s)
		return { gems = SB.WIN.gems, gold = SB.WIN_GOLD * math.max(1, G.castle(s)) }
	end
	function G.snowballLoseReward(s)
		return { food = SB.LOSE.food * math.max(1, G.castle(s)) }
	end
	function G.snowballMedals(s): number
		local d = st(s)
		local n = 0
		for i, m in SB.MEDALS do
			if d.wins >= m.n and not d.med[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.snowballReady(s): number
		if not G.snowballOn() or G.castle(s) < SB.HQ then
			return 0
		end
		local d = st(s)
		return (if d.match then 1 else G.snowballFree(s)) + G.snowballMedals(s)
	end

	local function gate(s): string?
		if not G.snowballOn() then
			return "A Guerra de Bolas de Neve só acontece no Natal (15/12 a 6/1)"
		end
		if G.castle(s) < SB.HQ then
			return "A Guerra de Bolas de Neve libera no QG " .. SB.HQ
		end
		return nil
	end

	A.snowballStart = function(s, a)
		local err = gate(s)
		if err then
			return err
		end
		local d = st(s)
		if d.match then
			return "Termine a guerra em andamento"
		end
		local paid = false
		if G.snowballFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem guerras grátis hoje"
			end
			if d.paid >= SB.MAX_EXTRA then
				return string.format("Você já jogou as %d guerras extras de hoje", SB.MAX_EXTRA)
			end
			if (s.gems or 0) < SB.EXTRA then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= SB.EXTRA
			d.paid += 1
		else
			d.used += 1
		end
		local rival = G.snowballRival(s)
		d.match = { rival = rival, me = 0, foe = 0, rounds = {} }
		return nil, { rival = rival }
	end

	A.snowballThrow = function(s, a)
		local d = st(s)
		local mt = d.match
		if not mt then
			return "Comece uma guerra"
		end
		local aim, hide = a and tonumber(a.aim), a and tonumber(a.hide)
		if not aim or not SB.FORTS[aim] or aim ~= math.floor(aim) then
			return "Escolha onde mirar"
		end
		if not hide or not SB.FORTS[hide] or hide ~= math.floor(hide) then
			return "Escolha onde se esconder"
		end
		local rv = SB.RIVALS[mt.rival]
		local foeHide = SB.pick(rv.hide, SB.rnd())
		local foeAim = SB.rnd(1, #SB.FORTS)
		local hit, hurt = aim == foeHide, foeAim == hide
		if hit then
			mt.me += 1
		end
		if hurt then
			mt.foe += 1
		end
		table.insert(mt.rounds, { a = aim, h = hide, fa = foeAim, fh = foeHide })
		local res: any = { aim = aim, hide = hide, foeAim = foeAim, foeHide = foeHide, hit = hit, hurt = hurt, score = { mt.me, mt.foe } }
		local done, win = SB.over(mt.me, mt.foe, #mt.rounds)
		if not done then
			return nil, res
		end
		local rew: any = {}
		if win then
			addRew(rew, G.snowballWinReward(s))
			d.wins += 1
			s.stats.snowballWins = (s.stats.snowballWins or 0) + 1
		else
			addRew(rew, G.snowballLoseReward(s))
		end
		d.games += 1
		G.give(s, rew)
		d.last = { rival = mt.rival, me = mt.me, foe = mt.foe, win = win }
		d.match = nil
		res.done, res.win, res.rew = true, win, rew
		for i, m in SB.MEDALS do
			if win and d.wins == m.n then
				emit(s, string.format("%s Medalha liberada na Guerra de Bolas de Neve: %s!", m.ic, m.name), "good", true)
				res.medal = i
			end
		end
		return nil, res
	end

	A.snowballMedal = function(s, a)
		local i = a and tonumber(a.i)
		local m = i and SB.MEDALS[i]
		if not m then
			return "Medalha inválida"
		end
		local d = st(s)
		local key = tostring(i)
		if d.med[key] then
			return "Você já pegou esta medalha"
		end
		if d.wins < m.n then
			return string.format("Vença %d guerras nesta temporada", m.n)
		end
		d.med[key] = true
		G.give(s, m.rew)
		return nil, { i = i, rew = m.rew }
	end

	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		if G.snowballOn() then
			local open = G.castle(s) >= SB.HQ
			local text
			if not open then
				text = "Libera no QG " .. SB.HQ
			else
				local d = st(s)
				if d.match then
					text = string.format("❄️ Guerra em andamento: %d × %d", d.match.me, d.match.foe)
				elseif G.snowballMedals(s) > 0 then
					text = "🏅 Medalha pronta para pegar!"
				else
					text = string.format("❄️ %d guerra(s) grátis hoje · %d vitória(s)", G.snowballFree(s), d.wins)
				end
			end
			table.insert(list, { id = "snowball", ic = "❄️", name = "Guerra de Bolas de Neve", hq = SB.HQ, open = open, ready = open and G.snowballReady(s) > 0, text = text })
		end
		return list
	end
end
