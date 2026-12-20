-- 7x Kingdom — Rali Pequim–Paris (lógica pura, roda no servidor). Em 1907 cinco carros saíram de Pequim
-- para cruzar a Ásia e a Europa até Paris. Aqui o seu carro faz o mesmo caminho em 10 etapas: em cada uma
-- você escolhe o ritmo (cauteloso, normal ou acelerado). Quanto mais rápido, maior a chance de imprevisto
-- (pneu furado, atolado, motor quebrado), que custa horas. As chances aparecem no painel e o sorteio é aqui.
-- Melhorar motor, pneus e chassi deixa o carro mais rápido e seguro. No fim, o tempo total vale medalha.
local U = if script then require(script.Parent.Util) else require("./Util")

local RA = {}
RA.HQ = 4
RA.FREE_DAY = 3 -- etapas grátis por dia (galões de gasolina)
RA.FUEL_GEMS = 20 -- galão extra
RA.PAID_DAY = 5
RA.MAX_LVL = 5
-- etapas: h = horas de prova no ritmo normal; d = dificuldade do terreno (soma no risco)
RA.STAGES = {
	{ id = "nankou", ic = "🏯", name = "Passo de Nankou", h = 24, d = 0.15, fact = "Logo na largada, em 10 de junho de 1907, os carros subiram as montanhas perto de Pequim puxados com cordas por carregadores." },
	{ id = "gobi", ic = "🏜️", name = "Deserto de Gobi", h = 60, d = 0.30, fact = "No Gobi, a gasolina vinha de depósitos deixados semanas antes por caravanas de camelos." },
	{ id = "urga", ic = "⛺", name = "Urga (Mongólia)", h = 30, d = 0.15, fact = "Urga é o antigo nome de Ulan Bator, a capital da Mongólia." },
	{ id = "baikal", ic = "🏞️", name = "Lago Baikal", h = 42, d = 0.20, fact = "Sem estrada, o carro que liderava chegou a andar sobre os trilhos da Ferrovia Transiberiana." },
	{ id = "siberia", ic = "🌲", name = "Lama da Sibéria", h = 54, d = 0.25, fact = "Na Sibéria, lama funda e pontes de madeira fracas eram o maior perigo: uma delas cedeu debaixo do carro líder." },
	{ id = "urais", ic = "⛰️", name = "Montes Urais", h = 42, d = 0.15, fact = "Nos Urais fica a divisa entre a Ásia e a Europa." },
	{ id = "volga", ic = "⛴️", name = "Rio Volga", h = 30, d = 0.10, fact = "Os grandes rios da Rússia eram atravessados de balsa, com o carro amarrado no convés." },
	{ id = "moscou", ic = "🏰", name = "Moscou", h = 24, d = 0.05, fact = "Depois de Moscou as estradas melhoravam e os carros finalmente ganhavam velocidade." },
	{ id = "berlim", ic = "🏛️", name = "Berlim", h = 30, d = 0.05, fact = "A rota inteira tinha cerca de 15 mil quilômetros, quase sem estradas na parte asiática." },
	{ id = "paris", ic = "🗼", name = "Paris", h = 24, d = 0.0, fact = "O primeiro carro chegou a Paris em 10 de agosto de 1907, uns 20 dias antes do segundo colocado." },
}
-- ritmos: speed divide o tempo; risco = risk + d × mult − 2% por nível de pneu
RA.PACES = {
	{ id = "calmo", ic = "🐢", name = "Cauteloso", speed = 0.9, risk = 0.03, mult = 0.3 },
	{ id = "normal", ic = "🚗", name = "Normal", speed = 1.0, risk = 0.10, mult = 1.0 },
	{ id = "turbo", ic = "🔥", name = "Acelerado", speed = 1.25, risk = 0.25, mult = 2.0 },
}
-- imprevisto (quando acontece): w = peso; pen = horas extras em fração do tempo base da etapa
RA.INC = {
	{ id = "pneu", ic = "🛞", name = "Pneu furado", w = 50, pen = 0.25 },
	{ id = "lama", ic = "🌧️", name = "Atolado", w = 35, pen = 0.5 },
	{ id = "motor", ic = "🔧", name = "Motor quebrado", w = 15, pen = 1.0 },
}
-- peças do carro: motor (+5% de velocidade por nível), pneus (−2% de risco), chassi (−8% das horas perdidas)
RA.PARTS = {
	{ id = "eng", ic = "⚙️", name = "Motor", text = "+5% de velocidade por nível" },
	{ id = "tire", ic = "🛞", name = "Pneus", text = "−2% de risco de imprevisto por nível" },
	{ id = "body", ic = "🔩", name = "Chassi", text = "−8% das horas perdidas por nível" },
}
-- medalhas pelo tempo total (horas)
RA.MEDALS = {
	{ ic = "🥇", name = "Ouro", max = 330, rew = { gems = 100, items = { sp60 = 1, token = 1 } } },
	{ ic = "🥈", name = "Prata", max = 390, rew = { gems = 60, items = { sp60 = 1 } } },
	{ ic = "🥉", name = "Bronze", max = math.huge, rew = { gems = 30, items = { sp15 = 2 } } },
}
-- troféus pela melhor medalha (rank: 1 bronze, 2 prata, 3 ouro)
RA.TROPHIES = {
	{ ic = "🏁", name = "Primeira Chegada", rank = 1, text = "Termine o rali", rew = { gems = 50, items = { sp60 = 1 } } },
	{ ic = "🏆", name = "Pódio de Prata", rank = 2, text = "Medalha de prata ou ouro", rew = { gems = 120, items = { token = 1 } } },
	{ ic = "👑", name = "Taça Pequim–Paris", rank = 3, text = "Medalha de ouro", rew = { gems = 300, items = { token = 2 } } },
}
RA.CHECK_GEMS = 20 -- prêmio extra na etapa do meio (5)

-- custo do próximo nível (L = nível que vai ganhar)
function RA.cost(L: number): { [string]: number }
	return { steel = 3000 * L * L, oil = 1500 * L * L, gold = 400 * L * L }
end
-- nível máximo das peças pelo QG
function RA.maxLvl(hq: number): number
	return math.clamp(math.floor(hq / 2), 0, RA.MAX_LVL)
end
-- risco de imprevisto (0..1)
function RA.risk(stage: any, pace: any, tire: number): number
	return math.clamp(pace.risk + stage.d * pace.mult - tire * 0.02, 0.02, 0.9)
end
-- horas sem imprevisto
function RA.hours(stage: any, pace: any, eng: number): number
	return stage.h / (pace.speed * (1 + eng * 0.05))
end
-- horas a mais de um imprevisto
function RA.penalty(stage: any, inc: any, body: number): number
	return stage.h * inc.pen * (1 - body * 0.08)
end
-- medalha pelo tempo (índice em MEDALS)
function RA.medal(hrs: number): number
	for i, m in RA.MEDALS do
		if hrs <= m.max then
			return i
		end
	end
	return #RA.MEDALS
end
-- horas com uma casa decimal, vírgula
function RA.fmtH(h: number): string
	local v = math.floor(h * 10 + 0.5) / 10
	return (string.gsub(string.format("%.1f h", v), "%.", ",", 1))
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "rally", name = "Piloto de Rali", text = "Ralis Pequim–Paris terminados: %s", stat = "rallyDone", tiers = { 1, 5, 15, 40 }, gems = { 20, 60, 150, 300 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	G.Rally = RA
	-- aviso de "novos recursos" quando o QG chega ao nível
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "rally" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = RA.HQ, ic = "🏁", name = "Rali Pequim–Paris", text = "Refaça a corrida de 1907 em 10 etapas: escolha o ritmo e cuidado com os imprevistos.", go = "rally" })
	end

	local function st(s)
		local d = s.rally
		if type(d) ~= "table" then
			d = { day = -1, used = 0, paid = 0, st = 0, t = 0, car = { eng = 0, tire = 0, body = 0 }, best = 0, bestMedal = 0, runs = 0, got = {}, log = {} }
			s.rally = d
		end
		local today = G.dayNum()
		if d.day ~= today then
			d.day, d.used, d.paid = today, 0, 0
		end
		return d
	end
	G.rallyState = st
	-- galões grátis que sobram hoje
	function G.rallyFuel(s): number
		return math.max(0, RA.FREE_DAY - st(s).used)
	end
	-- melhor medalha já ganha (0 nenhuma, 3 ouro)
	local function bestRank(d): number
		return d.bestMedal or 0
	end
	function G.rallyTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in RA.TROPHIES do
			if not d.got[tostring(i)] and bestRank(d) >= t.rank then
				n += 1
			end
		end
		return n
	end
	function G.rallyReady(s): number
		if G.castle(s) < RA.HQ then
			return 0
		end
		local d = st(s)
		local fuel = d.st < #RA.STAGES and G.rallyFuel(s) or 0
		return fuel + G.rallyTrophies(s)
	end
	-- risco, horas e risco de cada ritmo na etapa atual (para o painel)
	function G.rallyPreview(s): { any }
		local d = st(s)
		local stage = RA.STAGES[math.min(d.st + 1, #RA.STAGES)]
		local out = {}
		for i, p in RA.PACES do
			out[i] = { risk = RA.risk(stage, p, d.car.tire), hrs = RA.hours(stage, p, d.car.eng) }
		end
		return out
	end
	-- chance de cada imprevisto, dado que aconteceu um
	function G.rallyIncOdds(): { number }
		return G.digOdds(RA.INC)
	end

	A.rallyStage = function(s, a)
		if G.castle(s) < RA.HQ then
			return "O Rali Pequim–Paris libera no QG " .. RA.HQ
		end
		local pi = a and a.pace
		local pace = type(pi) == "number" and RA.PACES[pi]
		if not pace then
			return "Ritmo inválido"
		end
		local d = st(s)
		if d.st >= #RA.STAGES then
			return "Você já chegou a Paris: comece uma nova corrida"
		end
		local paid = a and a.paid == true
		if paid then
			if d.paid >= RA.PAID_DAY then
				return "Você já comprou os " .. RA.PAID_DAY .. " galões extras de hoje"
			end
			if s.gems < RA.FUEL_GEMS then
				return "Diamantes insuficientes"
			end
			s.gems -= RA.FUEL_GEMS
			d.paid += 1
		else
			if d.used >= RA.FREE_DAY then
				return "Sem gasolina hoje: volte amanhã ou use um galão extra"
			end
			d.used += 1
		end
		local i = d.st + 1
		local stage = RA.STAGES[i]
		local risk = RA.risk(stage, pace, d.car.tire)
		local hrs = RA.hours(stage, pace, d.car.eng)
		local inc = 0
		if math.random() < risk then
			local row = G.digPick(RA.INC)
			for k, r in RA.INC do
				if r == row then
					inc = k
				end
			end
			hrs += RA.penalty(stage, row, d.car.body)
		end
		hrs = math.floor(hrs * 10 + 0.5) / 10
		d.st = i
		d.t = math.floor((d.t + hrs) * 10 + 0.5) / 10
		d.log[i] = { p = pi, h = hrs, inc = inc }
		local hq = math.max(1, G.castle(s))
		local rew = { gold = 120 * hq, food = 200 * hq } :: any
		if i == 5 then
			rew.gems = RA.CHECK_GEMS
		end
		local medal = nil
		if i == #RA.STAGES then
			medal = RA.medal(d.t)
			local m = RA.MEDALS[medal]
			for k, v in m.rew do
				if k == "items" then
					rew.items = U.copy(v)
				else
					rew[k] = (rew[k] or 0) + v
				end
			end
			d.runs += 1
			if d.best == 0 or d.t < d.best then
				d.best = d.t
			end
			local rank = 4 - medal
			if rank > (d.bestMedal or 0) then
				d.bestMedal = rank
			end
			s.stats.rallyDone = (s.stats.rallyDone or 0) + 1
			emit(s, string.format("🏁 Chegada em Paris: %s · medalha de %s!", RA.fmtH(d.t), m.name), "good", true)
			if medal == 1 and G.announce then
				G.announce(s, string.format("🏁 %s venceu o Rali Pequim–Paris com medalha de ouro (%s)!", s.name, RA.fmtH(d.t)))
			end
		end
		G.give(s, rew)
		return nil, { i = i, pace = pi, hrs = hrs, inc = inc, risk = risk, rew = rew, total = d.t, medal = medal }
	end

	A.rallyNew = function(s)
		local d = st(s)
		if d.st < #RA.STAGES then
			return "Termine a corrida atual primeiro"
		end
		d.st, d.t, d.log = 0, 0, {}
		return nil, {}
	end

	A.rallyUp = function(s, a)
		local k = a and a.part
		local part = type(k) == "number" and RA.PARTS[k]
		if not part then
			return "Peça inválida"
		end
		local d = st(s)
		local L = (d.car[part.id] or 0) + 1
		local cap = RA.maxLvl(G.castle(s))
		if L > RA.MAX_LVL then
			return part.name .. " já está no nível máximo"
		end
		if L > cap then
			return string.format("%s nível %d libera no QG %d", part.name, L, L * 2)
		end
		local cost = RA.cost(L)
		for r, v in cost do
			if (s.res[r] or 0) < v then
				return "Recursos insuficientes"
			end
		end
		for r, v in cost do
			s.res[r] -= v
		end
		d.car[part.id] = L
		emit(s, string.format("🔧 %s do carro no nível %d", part.name, L), "good")
		return nil, { lvl = L }
	end

	A.rallyTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and RA.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.got[key] then
			return "Você já pegou este troféu"
		end
		if bestRank(d) < t.rank then
			return t.text
		end
		d.got[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🏁 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= RA.HQ
		local text
		if not open then
			text = "Libera no QG " .. RA.HQ
		else
			local d = st(s)
			if G.rallyTrophies(s) > 0 then
				text = "🏆 Troféu do rali pronto!"
			elseif d.st >= #RA.STAGES then
				text = "🏁 Em Paris · " .. RA.fmtH(d.t)
			else
				text = string.format("Etapa %d/%d · ⛽ %d hoje", d.st + 1, #RA.STAGES, G.rallyFuel(s))
			end
		end
		table.insert(list, { id = "rally", ic = "🏁", name = "Rali Pequim–Paris", hq = RA.HQ, open = open, ready = open and G.rallyReady(s) > 0, text = text })
		return list
	end
end
