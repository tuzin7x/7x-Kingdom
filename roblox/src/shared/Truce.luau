-- 7x Kingdom — Futebol da Trégua (lógica pura, roda no servidor). Durante a Trégua de Natal (15/12 a 6/1)
-- você joga até 2 disputas de pênaltis por dia na terra de ninguém, como na trégua de 1914. Cada disputa
-- tem 5 rodadas: você chuta (escolhe canto) e depois defende (escolhe para onde pular).
-- O goleiro rival "lê" seus chutes: cada chute num canto aumenta a chance de ele pular ali da próxima vez.
-- O batedor rival dá uma pista para onde olha. Todas as chances aparecem no painel; o sorteio é aqui.
local U = if script then require(script.Parent.Util) else require("./Util")

local TR = {}
TR.HQ = 2
TR.DAY_MAX = 2 -- disputas por dia
TR.KICKS = 5 -- rodadas por disputa
TR.DIRS = { "Esquerda", "Meio", "Direita" }
-- goleiro rival: peso base de cada canto + quanto cada chute seu ali aumenta o peso
TR.KEEPER_BASE = { 3, 2, 3 }
TR.KEEPER_READ = 2
-- batedor rival: o canto para onde ele olha tem peso 5, os outros 2 e 2 (há 1 chance em 3 de olhar para cada canto)
TR.TELL_W = 5
TR.OTHER_W = 2
-- prêmios (multiplicados pelo nível do QG quando for recurso)
TR.GOAL_GOLD = 300 -- por gol seu
TR.SAVE_FOOD = 300 -- por defesa sua
TR.RESULT = {
	win = { gems = 30, items = { sp15 = 1 } },
	draw = { gems = 15 },
	loss = { gems = 5 },
}
-- prêmios da temporada: gols somados durante o evento
TR.CUPS = {
	{ n = 8, ic = "⚽", name = "Bola de Couro", rew = { gems = 80, items = { sp60 = 1 } } },
	{ n = 20, ic = "👟", name = "Chuteira de Ouro", rew = { gems = 160, items = { token = 1, sp60 = 1 } } },
	{ n = 40, ic = "🏆", name = "Taça da Trégua", rew = { gems = 320, items = { token = 2, sp60 = 2 } } },
}

-- sorteio por pesos (r em [0, 1))
function TR.pick(w: { number }, r: number): number
	local total = 0
	for _, x in w do
		total += x
	end
	local x = r * total
	for i, v in w do
		x -= v
		if x < 0 then
			return i
		end
	end
	return #w
end
-- pesos do goleiro rival depois do histórico de chutes (contagem por canto)
function TR.keeperW(hist: { number }): { number }
	local w = {}
	for i = 1, 3 do
		w[i] = TR.KEEPER_BASE[i] + (hist[i] or 0) * TR.KEEPER_READ
	end
	return w
end
-- pesos do batedor rival olhando para o canto "tell"
function TR.shooterW(tell: number): { number }
	local w = {}
	for i = 1, 3 do
		w[i] = i == tell and TR.TELL_W or TR.OTHER_W
	end
	return w
end
-- chance (0..1) de cada canto: w / soma
function TR.odds(w: { number }): { number }
	local total = 0
	for _, x in w do
		total += x
	end
	local out = {}
	for i, x in w do
		out[i] = x / total
	end
	return out
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	-- conquista do evento (fica aqui para não pesar no verificador de tipos do Game.luau)
	local ach = { id = "truce", name = "Artilheiro da Trégua", text = "Gols no Futebol da Trégua: %s", stat = "truceGoals", tiers = { 3, 15, 40, 80 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	G.Truce = TR

	-- temporada = ano do dezembro em que a trégua começou
	local function season(): number
		local d = os.date("!*t", math.floor(G.now())) :: any
		return d.month == 1 and d.year - 1 or d.year
	end
	local function st(s)
		local d = s.truceFb
		local yr = season()
		if type(d) ~= "table" or d.yr ~= yr then
			d = { yr = yr, day = -1, n = 0, goals = 0, wins = 0, got = {} }
			s.truceFb = d
		end
		local today = G.dayNum()
		if d.day ~= today then
			d.day, d.n = today, 0
		end
		return d
	end
	G.truceState = st
	function G.truceLeft(s): number
		if not G.xmasOn() or G.castle(s) < TR.HQ then
			return 0
		end
		local d = st(s)
		return math.max(0, TR.DAY_MAX - d.n)
	end
	function G.truceCups(s): number
		if not G.xmasOn() then
			return 0
		end
		local d = st(s)
		local n = 0
		for i, c in TR.CUPS do
			if d.goals >= c.n and not d.got[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	-- algo para fazer: disputa em andamento, disputa livre ou taça pronta
	function G.truceReady(s): number
		if not G.xmasOn() or G.castle(s) < TR.HQ then
			return 0
		end
		local d = st(s)
		return (d.m and 1 or 0) + G.truceLeft(s) + G.truceCups(s)
	end
	-- chances que o painel mostra na rodada atual (chute: chance de gol por canto; defesa: chance de o rival chutar ali)
	function G.truceOdds(s): { number }?
		local m = st(s).m
		if not m then
			return nil
		end
		if m.ph == "shoot" then
			local k = TR.odds(TR.keeperW(m.hist))
			return { 1 - k[1], 1 - k[2], 1 - k[3] }
		end
		return TR.odds(TR.shooterW(m.tell))
	end

	A.truceStart = function(s, _a)
		if not G.xmasOn() then
			return "O Futebol da Trégua acontece de 15 de dezembro a 6 de janeiro"
		end
		if G.castle(s) < TR.HQ then
			return "O Futebol da Trégua libera no QG " .. TR.HQ
		end
		local d = st(s)
		if d.m then
			return nil, { m = d.m } -- disputa já em andamento: só continua
		end
		if d.n >= TR.DAY_MAX then
			return "Você já jogou as " .. TR.DAY_MAX .. " disputas de hoje. Volte amanhã!"
		end
		d.n += 1
		d.m = { r = 1, ph = "shoot", you = 0, foe = 0, saves = 0, hist = { 0, 0, 0 }, tell = 1, log = {} }
		return nil, { m = d.m }
	end

	A.truceKick = function(s, a)
		local d = st(s)
		local m = d.m
		if not m then
			return "Comece uma disputa primeiro"
		end
		local dir = a and a.d
		if type(dir) ~= "number" or dir % 1 ~= 0 or dir < 1 or dir > 3 then
			return "Canto inválido"
		end
		if m.ph == "shoot" then
			local dive = TR.pick(TR.keeperW(m.hist), math.random())
			local goal = dive ~= dir
			m.hist[dir] += 1
			if goal then
				m.you += 1
			end
			table.insert(m.log, { k = "s", d = dir, o = dive, g = goal })
			m.ph = "save"
			m.tell = math.random(1, 3)
			return nil, { kind = "shoot", d = dir, dive = dive, goal = goal, m = m }
		end
		-- defesa: o rival chuta conforme a pista
		local shot = TR.pick(TR.shooterW(m.tell), math.random())
		local saved = shot == dir
		if saved then
			m.saves += 1
		else
			m.foe += 1
		end
		table.insert(m.log, { k = "d", d = dir, o = shot, g = not saved })
		m.r += 1
		m.ph = "shoot"
		local res = { kind = "save", d = dir, shot = shot, saved = saved, m = m } :: any
		if m.r > TR.KICKS then
			-- fim da disputa: prêmios por gol, defesa e resultado
			local hq = G.castle(s)
			local out = m.you > m.foe and "win" or (m.you == m.foe and "draw" or "loss")
			local rew = U.copy(TR.RESULT[out]) :: any
			if m.you > 0 then
				rew.gold = (rew.gold or 0) + TR.GOAL_GOLD * hq * m.you
			end
			if m.saves > 0 then
				rew.food = (rew.food or 0) + TR.SAVE_FOOD * hq * m.saves
			end
			G.give(s, rew)
			d.goals += m.you
			if out == "win" then
				d.wins += 1
				s.stats.truceWins = (s.stats.truceWins or 0) + 1
			end
			s.stats.truceGoals = (s.stats.truceGoals or 0) + m.you
			d.last = { you = m.you, foe = m.foe, out = out, log = m.log }
			d.m = nil
			res.done = true
			res.out = out
			res.rew = rew
			local fmt = out == "win" and "⚽ Futebol da Trégua: vitória por %d × %d" or (out == "draw" and "⚽ Futebol da Trégua: empate em %d × %d" or "⚽ Futebol da Trégua: derrota por %d × %d")
			emit(s, string.format(fmt, m.you, m.foe), out == "loss" and "info" or "good")
		end
		return nil, res
	end

	A.truceCup = function(s, a)
		if not G.xmasOn() then
			return "O Futebol da Trégua acabou"
		end
		local i = a and a.i
		local c = type(i) == "number" and TR.CUPS[i]
		if not c then
			return "Prêmio inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.got[key] then
			return "Você já pegou este prêmio"
		end
		if d.goals < c.n then
			return string.format("Marque %d gols para pegar (%d/%d)", c.n, d.goals, c.n)
		end
		d.got[key] = true
		local rew = U.copy(c.rew)
		G.give(s, rew)
		emit(s, "⚽ " .. c.name .. "!", "good", true)
		if i == #TR.CUPS and G.announce then
			G.announce(s, "🏆 " .. s.name .. " ganhou a Taça da Trégua no Futebol de Natal!")
		end
		return nil, { rew = rew }
	end

	-- Central de Atividades (só durante a Trégua de Natal)
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		if G.xmasOn() then
			local d = st(s)
			local text
			if d.m then
				text = string.format("⚽ Disputa em andamento: %d × %d", d.m.you, d.m.foe)
			elseif G.truceCups(s) > 0 then
				text = "🏆 Prêmio de gols pronto!"
			elseif G.truceLeft(s) > 0 then
				text = string.format("⚽ %d disputas de pênaltis hoje", G.truceLeft(s))
			else
				text = "Disputas de hoje jogadas"
			end
			table.insert(list, { id = "truce", ic = "⚽", name = "Futebol da Trégua", hq = TR.HQ, open = G.castle(s) >= TR.HQ, ready = G.truceReady(s) > 0, text = text })
		end
		return list
	end
end
