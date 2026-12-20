-- 7x Kingdom — Pescaria do Porto (lógica pura, roda no servidor). Nas folgas, a tropa pesca no lago do porto.
-- Uma isca grátis a cada 30 min (guarda até 6); iscas extras custam diamantes (até 10 por dia). Há 3 pontos
-- de pesca, liberados pelo nível do QG, cada um com sua tabela de peixes (chances no painel). O peixe, o peso
-- e o prêmio são sorteados aqui. Cada espécie nova entra na coleção; a coleção dá troféus.
local U = if script then require(script.Parent.Util) else require("./Util")

local FI = {}
FI.HQ = 3
FI.BAIT_EVERY = 1800 -- uma isca grátis a cada 30 min
FI.BAIT_MAX = 6
FI.BAIT_GEMS = 20 -- isca extra
FI.PAID_DAY = 10
-- r: 0 sucata, 1 comum, 2 raro, 3 épico, 4 lendário
FI.RAR = {
	[0] = { name = "Sucata", col = "#8a8a80" },
	[1] = { name = "Comum", col = "#9cc8a0" },
	[2] = { name = "Raro", col = "#5aa8ff" },
	[3] = { name = "Épico", col = "#c07aff" },
	[4] = { name = "Lendário", col = "#ffc23a" },
}
FI.FISH = {
	{ id = "bota", name = "Bota Velha", ic = "👢", r = 0, kg = { 0.6, 1.4 }, res = "steel", perHq = 60, fact = "Alguém vai voltar descalço do porto hoje." },
	{ id = "concha", name = "Concha", ic = "🐚", r = 1, kg = { 0.05, 0.3 }, res = "gold", perHq = 100, fact = "Encostada no ouvido, dizem que dá para ouvir o mar." },
	{ id = "sardinha", name = "Sardinha", ic = "🐟", r = 1, kg = { 0.05, 0.25 }, res = "food", perHq = 150, fact = "Sardinha em lata foi comida comum dos soldados nas duas guerras mundiais." },
	{ id = "camarao", name = "Camarão", ic = "🦐", r = 1, kg = { 0.02, 0.1 }, res = "food", perHq = 150, fact = "O camarão nada para trás, batendo a cauda." },
	{ id = "caranguejo", name = "Caranguejo", ic = "🦀", r = 1, kg = { 0.2, 1.2 }, res = "gold", perHq = 130, fact = "Caranguejos andam de lado porque as pernas dobram para os lados." },
	{ id = "baiacu", name = "Baiacu", ic = "🐡", r = 2, kg = { 0.3, 1.5 }, res = "gold", perHq = 300, fact = "Quando se assusta, o baiacu engole água e vira uma bola de espinhos." },
	{ id = "lula", name = "Lula", ic = "🦑", r = 2, kg = { 0.4, 3 }, res = "food", perHq = 400, fact = "A lula solta tinta escura para fugir dos predadores." },
	{ id = "lagosta", name = "Lagosta", ic = "🦞", r = 2, kg = { 0.5, 4 }, res = "gold", perHq = 400, fact = "Lagostas podem viver mais de 50 anos." },
	{ id = "palhaco", name = "Peixe-Palhaço", ic = "🐠", r = 2, kg = { 0.1, 0.3 }, res = "food", perHq = 350, fact = "Ele mora entre os tentáculos da anêmona, que não o queimam." },
	{ id = "polvo", name = "Polvo", ic = "🐙", r = 3, kg = { 1, 9 }, gems = 15, fact = "O polvo tem três corações e sangue azul." },
	{ id = "garrafa", name = "Garrafa com Mensagem", ic = "🍾", r = 3, kg = { 0.4, 0.8 }, item = "xp1", n = 1, fact = "Na Primeira Guerra, soldados jogaram mensagens em garrafas; algumas só foram achadas cem anos depois." },
	{ id = "ancora", name = "Âncora Antiga", ic = "⚓", r = 3, kg = { 20, 60 }, item = "sp60", n = 1, fact = "Âncoras de navios afundados nas guerras ainda aparecem nas redes de pesca." },
	{ id = "tartaruga", name = "Tartaruga-Marinha", ic = "🐢", r = 3, kg = { 30, 120 }, gems = 20, fact = "Você tirou a foto e soltou de volta no mar: tartarugas marinhas são protegidas." },
	{ id = "tubarao", name = "Tubarão", ic = "🦈", r = 4, kg = { 80, 400 }, gems = 50, fact = "Tubarões trocam de dente a vida inteira: podem usar milhares deles." },
	{ id = "baleia", name = "Baleia", ic = "🐋", r = 4, kg = { 20000, 60000 }, gems = 80, item = "token", n = 1, fact = "Ninguém pesca uma baleia: você só a viu passar bem perto do barco. Que sorte!" },
}
FI.BY_ID = {} :: { [string]: any }
for i, f in FI.FISH do
	f.i = i
	FI.BY_ID[f.id] = f
end
-- pontos de pesca (w = peso de cada peixe; chance = w / soma, mostrada no painel)
FI.SPOTS = {
	{ id = "cais", name = "Cais do Porto", ic = "🪵", hq = 3, fish = { bota = 14, concha = 12, sardinha = 22, camarao = 18, caranguejo = 16, baiacu = 8, lula = 5, lagosta = 3, garrafa = 2 } },
	{ id = "barco", name = "Barco de Pesca", ic = "🚣", hq = 6, fish = { bota = 6, sardinha = 12, camarao = 10, caranguejo = 8, baiacu = 14, lula = 14, lagosta = 12, palhaco = 10, polvo = 6, garrafa = 4, ancora = 3, tartaruga = 1 } },
	{ id = "mar", name = "Alto-Mar", ic = "🌊", hq = 10, fish = { bota = 4, lula = 12, lagosta = 12, palhaco = 12, polvo = 16, garrafa = 8, ancora = 8, tartaruga = 10, tubarao = 12, baleia = 6 } },
}
-- troféus da coleção (espécies diferentes pescadas)
FI.TROPHIES = {
	{ n = 5, ic = "🥉", name = "Pescador de Folga", rew = { gems = 60, items = { sp60 = 1 } } },
	{ n = 10, ic = "🥈", name = "Mestre do Anzol", rew = { gems = 150, items = { token = 1 } } },
	{ n = 15, ic = "🥇", name = "Lenda do Porto", rew = { gems = 400, items = { token = 2, sp60 = 2 } } },
}

-- lista ordenada {fish, w} de um ponto (ordem da tabela de peixes)
function FI.table(spot: any): { any }
	local out = {}
	for _, f in FI.FISH do
		local w = spot.fish[f.id]
		if w then
			table.insert(out, { f = f, w = w })
		end
	end
	return out
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	-- conquista do evento (fica aqui para não pesar no verificador de tipos do Game.luau)
	local ach = { id = "fish", name = "Pescador", text = "Peixes pescados no porto: %s", stat = "fishCaught", tiers = { 5, 30, 100, 300 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	G.Fishing = FI
	-- aviso de "novos recursos" quando o QG chega ao nível
	local function unlock(u)
		for _, x in G.Data.UNLOCKS do
			if x.go == u.go and x.name == u.name then
				return
			end
		end
		table.insert(G.Data.UNLOCKS, u)
	end
	unlock({ hq = FI.HQ, ic = "🎣", name = "Pescaria do Porto", text = "Iscas grátis a cada 30 min: pesque no cais do lago e complete a coleção de 15 peixes.", go = "fishing" })

	local function st(s)
		local d = s.fishing
		if type(d) ~= "table" then
			d = { bait = FI.BAIT_MAX, at = G.now(), day = -1, paid = 0, caught = {}, best = {}, total = 0, got = {} }
			s.fishing = d
		end
		-- iscas que chegaram desde a última conta
		if d.bait >= FI.BAIT_MAX then
			d.at = G.now()
		else
			local k = math.floor((G.now() - d.at) / FI.BAIT_EVERY)
			if k > 0 then
				d.bait = math.min(FI.BAIT_MAX, d.bait + k)
				d.at = d.bait >= FI.BAIT_MAX and G.now() or d.at + k * FI.BAIT_EVERY
			end
		end
		local today = G.dayNum()
		if d.day ~= today then
			d.day, d.paid = today, 0
		end
		return d
	end
	G.fishState = st
	-- segundos até a próxima isca grátis (0 se o balde está cheio)
	function G.fishNext(s): number
		local d = st(s)
		if d.bait >= FI.BAIT_MAX then
			return 0
		end
		return math.max(0, d.at + FI.BAIT_EVERY - G.now())
	end
	function G.fishKinds(s): number
		local n = 0
		for _ in st(s).caught do
			n += 1
		end
		return n
	end
	function G.fishTrophies(s): number
		local d = st(s)
		local kinds = G.fishKinds(s)
		local n = 0
		for i, t in FI.TROPHIES do
			if kinds >= t.n and not d.got[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.fishReady(s): number
		if G.castle(s) < FI.HQ then
			return 0
		end
		return st(s).bait + G.fishTrophies(s)
	end
	function G.fishOdds(i: number): { number }
		local spot = FI.SPOTS[i]
		if not spot then
			return {}
		end
		return G.digOdds(FI.table(spot))
	end

	A.fishCast = function(s, a)
		if G.castle(s) < FI.HQ then
			return "A Pescaria do Porto libera no QG " .. FI.HQ
		end
		local i = a and a.spot
		local spot = type(i) == "number" and FI.SPOTS[i]
		if not spot then
			return "Ponto de pesca inválido"
		end
		if G.castle(s) < spot.hq then
			return spot.name .. " libera no QG " .. spot.hq
		end
		local d = st(s)
		local paid = a and a.paid == true
		if paid then
			if d.paid >= FI.PAID_DAY then
				return "Você já comprou as " .. FI.PAID_DAY .. " iscas extras de hoje"
			end
			if s.gems < FI.BAIT_GEMS then
				return "Diamantes insuficientes"
			end
			s.gems -= FI.BAIT_GEMS
			d.paid += 1
		else
			if d.bait <= 0 then
				return "Sem isca: a próxima chega em " .. U.fmtTime(G.fishNext(s))
			end
			if d.bait >= FI.BAIT_MAX then
				d.at = G.now() -- o relógio da próxima isca começa agora
			end
			d.bait -= 1
		end
		local row = G.digPick(FI.table(spot))
		local f = row.f
		-- peso: mais perto do mínimo na maioria das vezes, peixão de vez em quando
		local u = math.random()
		local kg = f.kg[1] + (f.kg[2] - f.kg[1]) * u * u
		kg = math.floor(kg * 100 + 0.5) / 100
		local rew = {} :: any
		if f.res then
			rew[f.res] = f.perHq * math.max(1, G.castle(s))
		end
		if f.gems then
			rew.gems = f.gems
		end
		if f.item then
			rew.items = { [f.item] = f.n or 1 }
		end
		G.give(s, rew)
		local isNew = d.caught[f.id] == nil
		d.caught[f.id] = (d.caught[f.id] or 0) + 1
		local record = (d.best[f.id] or 0) < kg
		if record then
			d.best[f.id] = kg
		end
		d.total += 1
		s.stats.fishCaught = (s.stats.fishCaught or 0) + 1
		s.stats.fishKinds = G.fishKinds(s)
		if f.r >= 4 and G.announce then
			G.announce(s, string.format("%s %s fisgou: %s!", f.ic, s.name, f.name))
		end
		return nil, { id = f.id, kg = kg, rew = rew, new = isNew, record = record and not isNew }
	end

	A.fishTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and FI.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.got[key] then
			return "Você já pegou este troféu"
		end
		local kinds = G.fishKinds(s)
		if kinds < t.n then
			return string.format("Pesque %d espécies diferentes (%d/%d)", t.n, kinds, t.n)
		end
		d.got[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🎣 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= FI.HQ
		local text
		if not open then
			text = "Libera no QG " .. FI.HQ
		elseif G.fishTrophies(s) > 0 then
			text = "🏆 Troféu de pesca pronto!"
		else
			local d = st(s)
			if d.bait > 0 then
				text = string.format("🪱 %d iscas no balde", d.bait)
			else
				text = "Próxima isca em " .. U.fmtTime(G.fishNext(s))
			end
		end
		table.insert(list, { id = "fishing", ic = "🎣", name = "Pescaria do Porto", hq = FI.HQ, open = open, ready = open and G.fishReady(s) > 0, text = text })
		return list
	end
end
