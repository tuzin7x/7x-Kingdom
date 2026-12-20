-- 7x Kingdom — Laboratório de Inventos (lógica pura, roda no servidor). Você começa com 5 elementos (metal, fogo,
-- água, eletricidade e ar) e combina dois de cada vez para descobrir as invenções do século XX: motor, rádio,
-- avião, radar, foguete, satélite, computador... Cada invenção nova dá um prêmio uma vez só e uma curiosidade.
-- Cada combinação que não dá em nada gasta um experimento do dia; repetir uma receita conhecida não gasta.
-- Uma dica por dia mostra um ingrediente de uma invenção que você já consegue fazer.
local U = if script then require(script.Parent.Util) else require("./Util")

local LB = {}
LB.HQ = 6
LB.TRIES = 8 -- experimentos que falham, por dia
LB.EXTRA_GEMS = 10 -- comprar mais 4 experimentos
LB.EXTRA_N = 4
LB.MAX_EXTRA = 3
LB.HINTS = 1 -- dicas grátis por dia
LB.HINT_GEMS = 15
-- elementos iniciais
LB.BASE = {
	{ id = "metal", ic = "🔩", name = "Metal" },
	{ id = "fogo", ic = "🔥", name = "Fogo" },
	{ id = "agua", ic = "💧", name = "Água" },
	{ id = "eletr", ic = "⚡", name = "Eletricidade" },
	{ id = "ar", ic = "💨", name = "Ar" },
}
-- invenções: a + b (sem ordem); tier = degrau da árvore (prêmio maior nos últimos)
LB.INV = {
	{ id = "vapor", ic = "♨️", name = "Vapor", a = "agua", b = "fogo", tier = 1, y = "séc. XVIII", fact = "A força do vapor moveu fábricas, navios e trens antes dos motores a gasolina." },
	{ id = "motor", ic = "⚙️", name = "Motor", a = "metal", b = "fogo", tier = 1, y = "1876", fact = "O motor a combustão queima combustível dentro de cilindros para empurrar pistões." },
	{ id = "telegrafo", ic = "📟", name = "Telégrafo", a = "eletr", b = "metal", tier = 1, y = "1837", fact = "O telégrafo mandava mensagens por fios usando pulsos curtos e longos: o código Morse." },
	{ id = "ondas", ic = "〰️", name = "Ondas de Rádio", a = "eletr", b = "ar", tier = 1, y = "1887", fact = "Ondas de rádio viajam pelo ar na velocidade da luz, sem precisar de fios." },
	{ id = "trem", ic = "🚂", name = "Locomotiva", a = "vapor", b = "metal", tier = 2, y = "1804", fact = "Na Primeira Guerra, trens levavam soldados e suprimentos até perto das frentes de batalha." },
	{ id = "aviao", ic = "✈️", name = "Avião", a = "motor", b = "ar", tier = 2, y = "1903", fact = "Apenas onze anos depois do primeiro voo motorizado, aviões já voavam na Primeira Guerra." },
	{ id = "tanque", ic = "🛡️", name = "Tanque", a = "motor", b = "metal", tier = 2, y = "1916", fact = "Os primeiros tanques apareceram em 1916 para atravessar trincheiras e arame farpado." },
	{ id = "navio", ic = "🚢", name = "Navio a Motor", a = "motor", b = "agua", tier = 2, y = "1903", fact = "Navios a diesel precisavam de menos tripulantes que os antigos navios a carvão." },
	{ id = "radio", ic = "📻", name = "Rádio", a = "telegrafo", b = "ondas", tier = 2, y = "1906", fact = "Na Segunda Guerra, o rádio levava notícias e mensagens codificadas para o mundo inteiro." },
	{ id = "radar", ic = "📡", name = "Radar", a = "ondas", b = "metal", tier = 2, y = "1935", fact = "O radar manda ondas de rádio e escuta o eco para achar aviões longe, mesmo de noite." },
	{ id = "submarino", ic = "🐋", name = "Submarino", a = "navio", b = "agua", tier = 3, y = "1900", fact = "Submarinos mergulham enchendo tanques de água e sobem esvaziando-os com ar comprimido." },
	{ id = "helicoptero", ic = "🚁", name = "Helicóptero", a = "aviao", b = "ar", tier = 3, y = "1939", fact = "O helicóptero sobe na vertical e para no ar: ótimo para resgates." },
	{ id = "jato", ic = "🛩️", name = "Avião a Jato", a = "aviao", b = "fogo", tier = 3, y = "1939", fact = "O motor a jato empurra o avião soltando ar quente bem rápido para trás." },
	{ id = "computador", ic = "💻", name = "Computador", a = "telegrafo", b = "eletr", tier = 3, y = "1945", fact = "Os primeiros computadores eletrônicos ocupavam salas inteiras e usavam milhares de válvulas." },
	{ id = "foguete", ic = "🚀", name = "Foguete", a = "jato", b = "fogo", tier = 4, y = "1942", fact = "Foguetes levam o próprio oxigênio, por isso funcionam até no espaço, onde não há ar." },
	{ id = "satelite", ic = "🛰️", name = "Satélite", a = "foguete", b = "radio", tier = 5, y = "1957", fact = "O Sputnik, de 1957, foi o primeiro satélite artificial: fazia \"bip-bip\" no rádio." },
	{ id = "internet", ic = "🌐", name = "Internet", a = "computador", b = "satelite", tier = 6, y = "1969", fact = "A rede que deu origem à internet ligou seus primeiros computadores em 1969." },
}
LB.BY_ID = {} :: { [string]: any }
for _, e in LB.BASE do
	LB.BY_ID[e.id] = e
end
for i, v in LB.INV do
	v.i = i
	LB.BY_ID[v.id] = v
end
-- prêmio por degrau (× nível do QG, menos os Diamantes)
LB.REW = {
	{ gold = 200, steel = 150 },
	{ gold = 350, steel = 250, gems = 5 },
	{ gold = 500, steel = 400, gems = 10 },
	{ gold = 700, steel = 500, gems = 20 },
	{ gold = 900, steel = 700, gems = 30 },
	{ gold = 1200, steel = 900, gems = 60 },
}
-- troféus por invenções descobertas
LB.TROPHIES = {
	{ n = 5, ic = "🥉", name = "Aprendiz de Inventor", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 11, ic = "🥈", name = "Engenheiro Genial", rew = { gems = 120, items = { token = 1 } } },
	{ n = 17, ic = "🥇", name = "Gênio do Século", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}

-- chave da receita (sem ordem)
function LB.key(a: string, b: string): string
	if a > b then
		a, b = b, a
	end
	return a .. "+" .. b
end
LB.RECIPE = {} :: { [string]: string }
for _, v in LB.INV do
	LB.RECIPE[LB.key(v.a, v.b)] = v.id
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "lab", name = "Laboratório de Inventos", text = "Invenções descobertas: %s", stat = "labInventions", tiers = { 3, 8, 13, 17 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "lab" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = LB.HQ, ic = "⚗️", name = "Laboratório de Inventos", text = "Combine metal, fogo, água, eletricidade e ar para descobrir as invenções do século XX.", go = "lab" })
	end
	G.Lab = LB

	-- estado: has (invenções), tried (combinações que falharam), fails/paid/hints do dia, hint (dica aberta), tro
	local function st(s)
		local d = s.lab
		if type(d) ~= "table" then
			d = { day = 0, fails = 0, paid = 0, hints = 0, has = {}, tried = {}, hint = nil, tro = {}, exp = 0, last = nil }
			s.lab = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.fails, d.paid, d.hints = day, 0, 0, 0
		end
		return d
	end
	G.labState = st
	function G.labHas(s, id: string): boolean
		if LB.BY_ID[id] and not LB.BY_ID[id].a then
			return true -- elemento inicial
		end
		return st(s).has[id] == true
	end
	function G.labCount(s): number
		local n = 0
		for _ in st(s).has do
			n += 1
		end
		return n
	end
	function G.labTries(s): number
		local d = st(s)
		return math.max(0, LB.TRIES + d.paid * LB.EXTRA_N - d.fails)
	end
	-- invenções que você já consegue fazer (os dois ingredientes conhecidos) e ainda não descobriu
	function G.labReachable(s): { string }
		local out = {}
		for _, v in LB.INV do
			if not G.labHas(s, v.id) and G.labHas(s, v.a) and G.labHas(s, v.b) then
				table.insert(out, v.id)
			end
		end
		return out
	end
	function G.labTrophies(s): number
		local d = st(s)
		local n, have = 0, G.labCount(s)
		for i, t in LB.TROPHIES do
			if have >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.labReady(s): number
		if G.castle(s) < LB.HQ then
			return 0
		end
		local d = st(s)
		local hint = (d.hints < LB.HINTS and #G.labReachable(s) > 0) and 1 or 0
		local play = (G.labTries(s) > 0 and #G.labReachable(s) > 0) and 1 or 0
		return play + hint + G.labTrophies(s)
	end
	function G.labReward(s, tier: number)
		local hq = math.max(1, G.castle(s))
		local r = LB.REW[math.clamp(tier, 1, #LB.REW)]
		local rew: any = {}
		for k, v in r do
			rew[k] = if k == "gems" then v else v * hq
		end
		return rew
	end

	A.labMix = function(s, a)
		if G.castle(s) < LB.HQ then
			return "O Laboratório de Inventos libera no QG " .. LB.HQ
		end
		local x, y = a and a.a, a and a.b
		if type(x) ~= "string" or type(y) ~= "string" or not LB.BY_ID[x] or not LB.BY_ID[y] then
			return "Escolha dois itens"
		end
		if not G.labHas(s, x) or not G.labHas(s, y) then
			return "Você ainda não tem esse item"
		end
		local d = st(s)
		local k = LB.key(x, y)
		local id = LB.RECIPE[k]
		if id and d.has[id] then
			return nil, { known = true, id = id }
		end
		if not id and d.tried[k] then
			return nil, { known = true, none = true }
		end
		if G.labTries(s) <= 0 then
			return "Sem experimentos hoje"
		end
		d.exp += 1
		if not id then
			d.fails += 1
			d.tried[k] = true
			return nil, { none = true, left = G.labTries(s) }
		end
		local v = LB.BY_ID[id]
		d.has[id] = true
		if d.hint and d.hint.id == id then
			d.hint = nil
		end
		local rew = G.labReward(s, v.tier)
		G.give(s, rew)
		d.last = id
		s.stats.labInventions = G.labCount(s)
		emit(s, string.format("⚗️ Invenção nova: %s %s!", v.ic, v.name), "good", true)
		return nil, { id = id, new = true, rew = rew }
	end

	A.labHint = function(s, a)
		if G.castle(s) < LB.HQ then
			return "O Laboratório de Inventos libera no QG " .. LB.HQ
		end
		local d = st(s)
		local list = G.labReachable(s)
		if #list == 0 then
			return "Não há invenção nova para dar dica agora"
		end
		if d.hint and not d.has[d.hint.id] then
			return "Você já tem uma dica aberta"
		end
		local paid = false
		if d.hints >= LB.HINTS then
			if not (a and a.paid) then
				return "Sem dicas grátis hoje"
			end
			if (s.gems or 0) < LB.HINT_GEMS then
				return "Diamantes insuficientes"
			end
			s.gems -= LB.HINT_GEMS
			paid = true
		end
		d.hints += 1
		local id = list[math.random(1, #list)]
		local v = LB.BY_ID[id]
		d.hint = { id = id, with = (math.random() < 0.5) and v.a or v.b }
		return nil, { hint = d.hint, paid = paid }
	end

	A.labExtra = function(s)
		if G.castle(s) < LB.HQ then
			return "O Laboratório de Inventos libera no QG " .. LB.HQ
		end
		local d = st(s)
		if G.labTries(s) > 0 then
			return "Você ainda tem experimentos hoje"
		end
		if d.paid >= LB.MAX_EXTRA then
			return "Volte amanhã para mais experimentos"
		end
		if (s.gems or 0) < LB.EXTRA_GEMS then
			return "Diamantes insuficientes"
		end
		s.gems -= LB.EXTRA_GEMS
		d.paid += 1
		return nil, { left = G.labTries(s) }
	end

	A.labTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and LB.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if G.labCount(s) < t.n then
			return string.format("Descubra %d invenções (%d/%d)", t.n, G.labCount(s), t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "⚗️ Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= LB.HQ
		local text
		if not open then
			text = "Libera no QG " .. LB.HQ
		elseif G.labTrophies(s) > 0 then
			text = "🏆 Troféu do laboratório pronto!"
		elseif G.labCount(s) >= #LB.INV then
			text = "Todas as invenções descobertas ✔"
		elseif G.labTries(s) > 0 then
			text = string.format("⚗️ %d experimento(s) hoje · %d/%d invenções", G.labTries(s), G.labCount(s), #LB.INV)
		else
			text = "Volte amanhã para mais experimentos"
		end
		table.insert(list, { id = "lab", ic = "⚗️", name = "Laboratório de Inventos", hq = LB.HQ, open = open, ready = open and G.labReady(s) > 0, text = text })
		return list
	end
end
