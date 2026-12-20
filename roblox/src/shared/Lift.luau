-- 7x Kingdom — Ponte Aérea de Berlim (lógica pura, roda no servidor). Em 1948–49 a cidade ficou cercada por terra e
-- foi abastecida só por aviões. Aqui, a cada dia, a cidade faz um pedido (carvão, farinha, leite e doces). Você manda
-- os aviões do seu hangar, cada um com uma carga; o voo leva um tempo e, no pouso, há uma chance de neblina (mostrada
-- no painel) que faz o avião voltar sem entregar. Pedido completo = baú do dia e uma carta das crianças da cidade.
-- Entregar doces também pode trazer uma carta (chance mostrada). Todos os sorteios acontecem aqui.
local U = if script then require(script.Parent.Util) else require("./Util")

local LI = {}
LI.HQ = 4
LI.PLANES = { 4, 4, 7, 11 } -- nível do QG que abre cada avião
LI.FLY = 900 -- segundos de voo
LI.FOG = 0.12 -- chance de neblina no pouso (volta sem entregar)
LI.LETTER = 0.25 -- chance de carta ao entregar doces
LI.BOOST_GEMS = 5 -- pousar na hora
-- cargas: prêmio de cada entrega × nível do QG
LI.CARGO = {
	{ id = "carvao", ic = "🪨", name = "Carvão", rew = { steel = 40 } },
	{ id = "farinha", ic = "🌾", name = "Farinha", rew = { food = 80 } },
	{ id = "leite", ic = "🥛", name = "Leite", rew = { food = 50, gold = 20 } },
	{ id = "doces", ic = "🍬", name = "Doces", rew = { gold = 40 } },
}
LI.BY_ID = {} :: { [string]: any }
for i, c in LI.CARGO do
	c.i = i
	LI.BY_ID[c.id] = c
end
-- faixa do pedido diário de cada carga (mín, máx)
LI.NEED = { carvao = { 2, 3 }, farinha = { 1, 2 }, leite = { 1, 2 }, doces = { 1, 1 } }
-- baú do pedido completo (× nível do QG, menos os Diamantes)
LI.DAY = { gold = 300, food = 300, steel = 200, gems = 15 }
-- cartas das crianças da cidade (coleção)
LI.LETTERS = {
	{ id = "asas", ic = "✈️", from = "Greta, 8 anos", text = "Um piloto balançava as asas antes de soltar doces, para as crianças saberem que eram para elas. Ganhou o apelido de \"Tio Asas Balançantes\"." },
	{ id = "lencos", ic = "🪂", from = "Paul, 9 anos", text = "Os doces desciam em paraquedinhas feitos de lenços. Foram quase 23 toneladas de doces na Operação Lanchinho." },
	{ id = "passas", ic = "🍇", from = "Lotte, 7 anos", text = "As crianças chamavam os aviões de cargas de \"bombardeiros de passas\", porque traziam comida em vez de bombas." },
	{ id = "carvao", ic = "🪨", from = "Hans, 10 anos", text = "Quase dois terços de tudo o que chegou pelo ar foi carvão, para aquecer as casas e mover as usinas." },
	{ id = "tegel", ic = "🏗️", from = "Ilse, 11 anos", text = "Milhares de moradores, muitos deles mulheres, construíram um aeroporto novo, o de Tegel, em cerca de 90 dias." },
	{ id = "pascoa", ic = "🐣", from = "Kurt, 8 anos", text = "Na Páscoa de 1949, os aviões fizeram cerca de 1.400 voos em um só dia, quase um pouso por minuto." },
	{ id = "toneladas", ic = "⚖️", from = "Anna, 9 anos", text = "Ao todo, mais de 2,3 milhões de toneladas de suprimentos chegaram à cidade pelo ar." },
	{ id = "tempelhof", ic = "🛬", from = "Otto, 10 anos", text = "O aeroporto de Tempelhof, no meio da cidade, recebia aviões dia e noite, com qualquer tempo." },
	{ id = "leite", ic = "🥛", from = "Marie, 6 anos", text = "Para economizar espaço, chegavam leite em pó, ovos em pó e batatas desidratadas." },
	{ id = "skymaster", ic = "🛩️", from = "Fritz, 11 anos", text = "Os aviões mais usados eram os bimotores C-47 e os quadrimotores C-54, maiores e mais rápidos." },
	{ id = "galinhas", ic = "🐔", from = "Mercedes, 7 anos", text = "Uma menina escreveu ao piloto pedindo doces perto da casa dela, onde ficavam as galinhas brancas. A carta virou história famosa." },
	{ id = "fim", ic = "🎉", from = "Erika, 12 anos", text = "O bloqueio por terra terminou em 12 de maio de 1949, mas os voos continuaram por mais alguns meses, por segurança." },
}
LI.LETTER_BY_ID = {} :: { [string]: any }
for _, l in LI.LETTERS do
	LI.LETTER_BY_ID[l.id] = l
end
-- troféus pelo total de entregas
LI.TROPHIES = {
	{ n = 15, ic = "🥉", name = "Piloto de Carga", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 60, ic = "🥈", name = "Rota do Céu", rew = { gems = 120, items = { token = 1 } } },
	{ n = 200, ic = "🥇", name = "Herói dos Céus de Berlim", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}

-- quantos aviões num nível de QG
function LI.planes(hq: number): number
	local n = 0
	for _, h in LI.PLANES do
		if hq >= h then
			n += 1
		end
	end
	return n
end

-- pedido do dia (rnd para os testes)
function LI.makeNeed(rnd: (() -> number)?): { [string]: number }
	local r = rnd or math.random
	local need = {}
	for _, c in LI.CARGO do
		local f = LI.NEED[c.id]
		need[c.id] = f[1] + math.clamp(math.floor(r() * (f[2] - f[1] + 1)), 0, f[2] - f[1])
	end
	return need
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "airlift", name = "Voos para Berlim", text = "Entregas nos voos para Berlim: %s", stat = "liftFlights", tiers = { 10, 50, 200, 600 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "lift" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = LI.HQ, ic = "✈️", name = "Voos para Berlim", text = "Mande aviões com carvão, farinha, leite e doces para a cidade cercada e ganhe cartas das crianças.", go = "lift" })
	end
	G.Lift = LI

	-- estado: need/got do dia, planes (slot → { c = carga, t1 = pouso }), total, days, letters, got (troféus)
	local function st(s)
		local d = s.lift
		if type(d) ~= "table" then
			d = { day = 0, need = {}, got = {}, done = false, planes = {}, total = 0, fog = 0, candy = 0, days = 0, letters = {}, tro = {}, last = nil }
			s.lift = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.need, d.got, d.done = day, LI.makeNeed(), {}, false
		end
		return d
	end
	G.liftState = st
	-- quanto de uma carga já está a caminho
	local function flying(d, id: string): number
		local n = 0
		for _, p in d.planes do
			if p.c == id then
				n += 1
			end
		end
		return n
	end
	G.liftFlying = flying
	-- quanto ainda falta mandar de uma carga hoje
	function G.liftLeft(s, id: string): number
		local d = st(s)
		return math.max(0, (d.need[id] or 0) - (d.got[id] or 0) - flying(d, id))
	end
	function G.liftComplete(s): boolean
		local d = st(s)
		for id, n in d.need do
			if (d.got[id] or 0) < n then
				return false
			end
		end
		return true
	end
	function G.liftLanded(s): number
		local n, now = 0, G.now()
		for i = 1, LI.planes(G.castle(s)) do
			local p = st(s).planes[tostring(i)]
			if p and now >= p.t1 then
				n += 1
			end
		end
		return n
	end
	function G.liftIdle(s): number
		local d = st(s)
		if d.done then
			return 0
		end
		local want = 0
		for _, c in LI.CARGO do
			want += G.liftLeft(s, c.id)
		end
		local idle = 0
		for i = 1, LI.planes(G.castle(s)) do
			if not d.planes[tostring(i)] then
				idle += 1
			end
		end
		return math.min(idle, want)
	end
	function G.liftTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in LI.TROPHIES do
			if d.total >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.liftReady(s): number
		if G.castle(s) < LI.HQ then
			return 0
		end
		local d = st(s)
		local claim = (not d.done and G.liftComplete(s)) and 1 or 0
		return G.liftLanded(s) + G.liftIdle(s) + claim + G.liftTrophies(s)
	end
	-- prêmio de uma entrega e do baú do dia
	function G.liftReward(s, id: string)
		local hq = math.max(1, G.castle(s))
		local rew = {}
		for k, v in LI.BY_ID[id].rew do
			rew[k] = v * hq
		end
		return rew
	end
	function G.liftDayReward(s)
		local hq = math.max(1, G.castle(s))
		return { gold = LI.DAY.gold * hq, food = LI.DAY.food * hq, steel = LI.DAY.steel * hq, gems = LI.DAY.gems }
	end
	-- próxima carta ainda não ganha (nil se já tem todas)
	local function newLetter(d): string?
		local pool = {}
		for _, l in LI.LETTERS do
			if not d.letters[l.id] then
				table.insert(pool, l.id)
			end
		end
		if #pool == 0 then
			return nil
		end
		local id = pool[math.random(1, #pool)]
		d.letters[id] = true
		return id
	end

	local function slotErr(s, i: any): string?
		if G.castle(s) < LI.HQ then
			return "Os Voos para Berlim liberam no QG " .. LI.HQ
		end
		if type(i) ~= "number" or i < 1 or i > #LI.PLANES or i % 1 ~= 0 then
			return "Avião inválido"
		end
		if G.castle(s) < LI.PLANES[i] then
			return "Este avião chega no QG " .. LI.PLANES[i]
		end
		return nil
	end

	A.liftSend = function(s, a)
		local i = a and a.slot
		local e = slotErr(s, i)
		if e then
			return e
		end
		local c = a and type(a.cargo) == "string" and LI.BY_ID[a.cargo]
		if not c then
			return "Carga inválida"
		end
		local d = st(s)
		if d.done then
			return "O pedido de hoje já foi entregue. Volte amanhã!"
		end
		if d.planes[tostring(i)] then
			return "Este avião já está voando"
		end
		if G.liftLeft(s, c.id) <= 0 then
			return "A cidade já tem " .. string.lower(c.name) .. " suficiente hoje"
		end
		d.planes[tostring(i)] = { c = c.id, t1 = G.now() + LI.FLY }
		return nil, { slot = i }
	end

	-- pouso: sorteia a neblina e entrega (sem conferir o horário: quem chama confere)
	local function land(s, i: number): any
		local d = st(s)
		local key = tostring(i)
		local p = d.planes[key]
		d.planes[key] = nil
		if math.random() < LI.FOG then
			d.fog += 1
			return { slot = i, id = p.c, fog = true }
		end
		local rew = G.liftReward(s, p.c)
		G.give(s, rew)
		d.got[p.c] = (d.got[p.c] or 0) + 1
		d.total += 1
		s.stats.liftFlights = (s.stats.liftFlights or 0) + 1
		local r = { slot = i, id = p.c, fog = false, rew = rew } :: any
		if p.c == "doces" then
			d.candy += 1
			if math.random() < LI.LETTER then
				r.letter = newLetter(d)
			end
		end
		return r
	end

	A.liftLand = function(s, a)
		local i = a and a.slot
		local e = slotErr(s, i)
		if e then
			return e
		end
		local d = st(s)
		local p = d.planes[tostring(i)]
		if not p then
			return "Este avião está no hangar"
		end
		local paid = false
		if G.now() < p.t1 then
			if not (a and a.boost) then
				return "Ainda voando: pousa em " .. U.fmtTime(p.t1 - G.now())
			end
			if (s.gems or 0) < LI.BOOST_GEMS then
				return "Diamantes insuficientes"
			end
			s.gems -= LI.BOOST_GEMS
			paid = true
		end
		local r = land(s, i)
		r.paid = paid
		if r.fog then
			emit(s, "🌫️ Neblina na pista! O avião voltou sem entregar. Mande de novo.", "info")
		elseif r.letter then
			emit(s, "💌 Carta nova das crianças de Berlim!", "good", true)
		end
		return nil, r
	end

	A.liftClaim = function(s)
		if G.castle(s) < LI.HQ then
			return "Os Voos para Berlim liberam no QG " .. LI.HQ
		end
		local d = st(s)
		if d.done then
			return "Você já pegou o baú de hoje"
		end
		if not G.liftComplete(s) then
			return "Entregue todo o pedido da cidade primeiro"
		end
		d.done = true
		d.days += 1
		local rew = G.liftDayReward(s)
		G.give(s, rew)
		local letter = newLetter(d)
		emit(s, "✈️ Pedido da cidade entregue!", "good", true)
		return nil, { rew = rew, letter = letter }
	end

	A.liftTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and LI.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.total < t.n then
			return string.format("Faça %d entregas (%d/%d)", t.n, d.total, t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "✈️ Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= LI.HQ
		local text
		if not open then
			text = "Libera no QG " .. LI.HQ
		else
			local d = st(s)
			if G.liftTrophies(s) > 0 then
				text = "🏆 Troféu dos voos pronto!"
			elseif G.liftLanded(s) > 0 then
				text = string.format("🛬 %d avião(ões) pousando", G.liftLanded(s))
			elseif not d.done and G.liftComplete(s) then
				text = "🎁 Baú do pedido pronto!"
			elseif G.liftIdle(s) > 0 then
				text = string.format("✈️ %d avião(ões) parado(s) no hangar", G.liftIdle(s))
			elseif d.done then
				text = "Pedido de hoje entregue ✔"
			else
				local soon = math.huge
				for _, p in d.planes do
					soon = math.min(soon, p.t1 - G.now())
				end
				text = soon < math.huge and ("Próximo pouso em " .. U.fmtTime(math.max(0, soon))) or "Mande um avião"
			end
		end
		table.insert(list, { id = "lift", ic = "✈️", name = "Voos para Berlim", hq = LI.HQ, open = open, ready = open and G.liftReady(s) > 0, text = text })
		return list
	end
end
