-- 7x Kingdom — Duelo Tático (lógica pura, roda no servidor): você enfrenta uma escada de 5 generais rivais. Em cada
-- rodada os dois escolhem uma tropa: Cavalaria vence Artilharia, Artilharia vence Infantaria, Infantaria vence
-- Cavalaria; tropas iguais empatam. Cada rival tem a sua preferência, MOSTRADA no painel em porcentagem, e a escolha
-- dele é sorteada AQUI com essas chances depois que você escolhe. Quem fizer 3 pontos primeiro vence a partida.
-- Vencer sobe um degrau (prêmio maior); vencer o 5º rival dá o título de Campeão e a escada recomeça.
local U = if script then require(script.Parent.Util) else require("./Util")

local DU = {}
DU.HQ = 7
DU.FREE_DAY = 3
DU.EXTRA_GEMS, DU.MAX_EXTRA = 10, 3
DU.TARGET = 3 -- pontos para vencer a partida
DU.MAX_ROUNDS = 15 -- empates demais: a partida acaba e vence quem tiver mais pontos (empate = derrota)
DU.UNITS = {
	{ id = "inf", ic = "🪖", name = "Infantaria", beats = "cav" },
	{ id = "cav", ic = "🐎", name = "Cavalaria", beats = "art" },
	{ id = "art", ic = "💣", name = "Artilharia", beats = "inf" },
}
DU.U_BY_ID = {}
for _, u in DU.UNITS do
	DU.U_BY_ID[u.id] = u
end
-- rivais: preferência em % (inf, cav, art), sempre somando 100
DU.RIVALS = {
	{ name = "Coronel Névoa", ic = "🌫️", pref = { 50, 25, 25 }, col = "#7a8a9a" },
	{ name = "General Ferro", ic = "⚙️", pref = { 20, 60, 20 }, col = "#8a6a4a" },
	{ name = "Marechal Granito", ic = "🪨", pref = { 25, 20, 55 }, col = "#6a6a72" },
	{ name = "Almirante Tempestade", ic = "⛈️", pref = { 40, 40, 20 }, col = "#3a5a8a" },
	{ name = "Grão-General Aço", ic = "🛡️", pref = { 34, 33, 33 }, col = "#a83a3a" },
}
DU.WIN = { gold = 400, food = 400 } -- × degrau × nível do QG
DU.WIN_GEMS = 5 -- × degrau
DU.LOSE = { food = 100 } -- × nível do QG
DU.CHAMP = { gems = 50, items = { token = 1 } }
DU.TROPHIES = {
	{ n = 1, ic = "🥉", name = "Estrategista", rew = { gems = 50, items = { sp15 = 2 } } },
	{ n = 3, ic = "🥈", name = "Mestre da Tática", rew = { gems = 150, items = { token = 1 } } },
	{ n = 10, ic = "🥇", name = "Gênio da Guerra", rew = { gems = 400, items = { token = 2, sp60 = 2 } } },
}
DU.TIPS = {
	"A cavalaria ataca rápido e pega a artilharia antes que ela recarregue.",
	"A infantaria em formação de quadrado segura a carga da cavalaria.",
	"A artilharia bombardeia a infantaria de longe.",
	"Olhe a preferência do rival: ela mostra as chances de cada tropa dele.",
}

-- resultado de uma rodada: 1 você vence, -1 rival vence, 0 empate
function DU.round(me: string, foe: string): number
	if me == foe then
		return 0
	end
	return if DU.U_BY_ID[me].beats == foe then 1 else -1
end

-- tropa sorteada por pesos (roll de 0 a 1)
function DU.pick(pref: { number }, roll: number): string
	local x = roll * 100
	for i, p in pref do
		if x < p then
			return DU.UNITS[i].id
		end
		x -= p
	end
	return DU.UNITS[#DU.UNITS].id
end

-- chance de vencer a rodada com cada tropa contra uma preferência (em %)
function DU.winChance(pref: { number }, me: string): number
	local u = DU.U_BY_ID[me]
	for i, x in DU.UNITS do
		if x.id == u.beats then
			return pref[i]
		end
	end
	return 0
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
DU.addRew = addRew

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "duel", name = "Duelo Tático", text = "Partidas vencidas: %s", stat = "duelWins", tiers = { 1, 10, 30, 80 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "duel" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = DU.HQ, ic = "⚔️", name = "Duelo Tático", text = "Infantaria, cavalaria ou artilharia? Leia o rival e suba a escada dos generais!", go = "duel" })
	end
	G.Duel = DU

	-- estado: step (degrau 1..5), match (partida em andamento ou nil), wins, champs, tro, last
	local function st(s)
		local d = s.duel
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, step = 1, match = nil, wins = 0, champs = 0, tro = {}, last = nil }
			s.duel = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.duelState = st
	function G.duelFree(s): number
		return math.max(0, DU.FREE_DAY - st(s).used)
	end
	function G.duelWinReward(s, step: number?)
		local d = st(s)
		local k = step or d.step
		local hq = math.max(1, G.castle(s))
		return { gold = DU.WIN.gold * k * hq, food = DU.WIN.food * k * hq, gems = DU.WIN_GEMS * k }
	end
	function G.duelLoseReward(s)
		return { food = DU.LOSE.food * math.max(1, G.castle(s)) }
	end
	function G.duelTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in DU.TROPHIES do
			if d.champs >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.duelReady(s): number
		if G.castle(s) < DU.HQ then
			return 0
		end
		local d = st(s)
		return (if d.match then 1 else G.duelFree(s)) + G.duelTrophies(s)
	end

	A.duelStart = function(s, a)
		if G.castle(s) < DU.HQ then
			return "O Duelo Tático libera no QG " .. DU.HQ
		end
		local d = st(s)
		if d.match then
			return "Termine a partida em andamento"
		end
		local paid = false
		if G.duelFree(s) <= 0 then
			if not (a and a.paid == true) then
				return "Sem partidas grátis hoje"
			end
			if d.paid >= DU.MAX_EXTRA then
				return string.format("Você já jogou as %d partidas extras de hoje", DU.MAX_EXTRA)
			end
			if (s.gems or 0) < DU.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			paid = true
		end
		if paid then
			s.gems -= DU.EXTRA_GEMS
			d.paid += 1
		else
			d.used += 1
		end
		d.match = { rival = d.step, me = 0, foe = 0, rounds = {} }
		return nil, { rival = d.step }
	end

	A.duelPlay = function(s, a)
		local d = st(s)
		local mt = d.match
		if not mt then
			return "Comece uma partida"
		end
		local me = a and a.u
		if type(me) ~= "string" or not DU.U_BY_ID[me] then
			return "Escolha uma tropa"
		end
		local rv = DU.RIVALS[mt.rival]
		local foe = DU.pick(rv.pref, math.random())
		local r = DU.round(me, foe)
		if r > 0 then
			mt.me += 1
		elseif r < 0 then
			mt.foe += 1
		end
		table.insert(mt.rounds, { m = me, f = foe, r = r })
		local res: any = { me = me, foe = foe, r = r, score = { mt.me, mt.foe } }
		local over = mt.me >= DU.TARGET or mt.foe >= DU.TARGET or #mt.rounds >= DU.MAX_ROUNDS
		if not over then
			return nil, res
		end
		local win = mt.me > mt.foe
		local rew: any = {}
		if win then
			addRew(rew, G.duelWinReward(s, mt.rival))
			d.wins += 1
			s.stats.duelWins = d.wins
			if mt.rival >= #DU.RIVALS then
				addRew(rew, DU.CHAMP)
				d.champs += 1
				d.step = 1
				res.champ = true
				emit(s, "⚔️ Você venceu os 5 generais e é Campeão do Duelo Tático!", "good", true)
			else
				d.step = mt.rival + 1
			end
		else
			addRew(rew, G.duelLoseReward(s))
		end
		G.give(s, rew)
		d.last = { rival = mt.rival, me = mt.me, foe = mt.foe, win = win, rounds = mt.rounds }
		d.match = nil
		res.done, res.win, res.rew = true, win, rew
		return nil, res
	end

	A.duelTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and DU.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.champs < t.n then
			return string.format("Seja Campeão %d vez(es)", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "⚔️ Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= DU.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. DU.HQ
		elseif G.duelTrophies(s) > 0 then
			text = "🏆 Troféu do Duelo Tático pronto!"
		elseif d.match then
			text = string.format("⚔️ Partida em andamento: %d × %d", d.match.me, d.match.foe)
		elseif G.duelFree(s) > 0 then
			text = string.format("⚔️ %d partida(s) grátis · rival: %s", G.duelFree(s), DU.RIVALS[d.step].name)
		else
			text = "Volte amanhã para mais partidas grátis"
		end
		table.insert(list, { id = "duel", ic = "⚔️", name = "Duelo Tático", hq = DU.HQ, open = open, ready = open and G.duelReady(s) > 0, text = text })
		return list
	end
end
