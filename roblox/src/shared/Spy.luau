-- 7x Kingdom — Caça ao Espião (lógica pura, roda no servidor). Na estação de Berlim, 9 suspeitos esperam o
-- trem; um deles é o espião. O servidor sorteia os suspeitos e o espião e prepara as pistas (cada uma é
-- verdade sobre o espião). Você começa com 1 pista, pode pedir mais e acusa quem achar que é. Menos pistas e
-- menos erros = mais estrelas. Quem é o espião e as pistas que faltam ficam em s._spy (o cliente não recebe).
local U = if script then require(script.Parent.Util) else require("./Util")

local SY = {}
SY.HQ = 5
SY.FREE_DAY = 2
SY.EXTRA_GEMS = 20
SY.MAX_EXTRA = 2
SY.N = 9 -- suspeitos
SY.CHANCES = 3 -- acusações erradas permitidas
SY.GOLD, SY.STEEL = 400, 300 -- × estrelas × nível do QG
SY.PERFECT_GEMS = 15
-- características (a ordem dos valores é a usada no desenho)
SY.ATTRS = {
	{
		id = "hat",
		name = "Chapéu",
		vals = { "quepe", "cartola", "boina", "nada" },
		pos = { "O espião usa quepe", "O espião usa cartola", "O espião usa boina", "O espião está sem chapéu" },
		neg = { "O espião não usa quepe", "O espião não usa cartola", "O espião não usa boina", "O espião está de chapéu" },
	},
	{
		id = "coat",
		name = "Casaco",
		vals = { "vermelho", "azul", "verde", "marrom" },
		pos = { "O espião veste casaco vermelho", "O espião veste casaco azul", "O espião veste casaco verde", "O espião veste casaco marrom" },
		neg = { "O espião não veste casaco vermelho", "O espião não veste casaco azul", "O espião não veste casaco verde", "O espião não veste casaco marrom" },
	},
	{ id = "glass", name = "Óculos", vals = { "sim", "nao" }, pos = { "O espião usa óculos", "O espião não usa óculos" }, neg = { "O espião não usa óculos", "O espião usa óculos" } },
	{ id = "stache", name = "Bigode", vals = { "sim", "nao" }, pos = { "O espião tem bigode", "O espião não tem bigode" }, neg = { "O espião não tem bigode", "O espião tem bigode" } },
	{
		id = "item",
		name = "Na mão",
		vals = { "maleta", "jornal", "guarda-chuva", "nada" },
		pos = { "O espião leva uma maleta", "O espião leva um jornal", "O espião leva um guarda-chuva", "O espião está de mãos vazias" },
		neg = { "O espião não leva maleta", "O espião não leva jornal", "O espião não leva guarda-chuva", "O espião leva alguma coisa na mão" },
	},
}
SY.ATTR_BY_ID = {} :: { [string]: any }
for _, a in SY.ATTRS do
	SY.ATTR_BY_ID[a.id] = a
end
SY.NAMES = { "Sr. Albrecht", "Sra. Brandt", "Sr. Costa", "Sra. Dubois", "Sr. Ekman", "Sra. Fischer", "Sr. Garcia", "Sra. Horvat", "Sr. Ivanov", "Sra. Jansen", "Sr. Kowalski", "Sra. Lindqvist" }
SY.FACTS = {
	"Em 1962, a Ponte Glienicke, em Berlim, ficou famosa por uma troca de espiões entre os dois lados da Guerra Fria.",
	"Espiões usavam microfilmes: fotos minúsculas de documentos que cabiam dentro de uma moeda oca.",
	"A máquina Enigma embaralhava mensagens; decifrá-la na 2ª Guerra exigiu matemáticos e as primeiras máquinas de calcular.",
	"Na Guerra Fria, câmeras espiãs eram escondidas em isqueiros, relógios e até botões de casaco.",
	"Mensagens secretas podiam ser escritas com tinta invisível, que só aparecia com calor ou um produto químico.",
}
SY.TROPHIES = {
	{ n = 10, ic = "🥉", name = "Detetive Novato", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 40, ic = "🥈", name = "Olho de Águia", rew = { gems = 120, items = { token = 1 } } },
	{ n = 120, ic = "🥇", name = "Mestre da Contraespionagem", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
-- texto de uma pista: { a = atributo, v = índice do valor, neg = true para "não ..." }
function SY.clueText(c): string
	local at = SY.ATTR_BY_ID[c.a]
	if not at then
		return "?"
	end
	return (if c.neg then at.neg[c.v] else at.pos[c.v]) or "?"
end
-- o suspeito combina com a pista?
function SY.fits(p, c): boolean
	local same = p[c.a] == c.v
	if c.neg then
		return not same
	end
	return same
end
function SY.stars(clues: number, wrong: number): number
	if clues <= 2 and wrong == 0 then
		return 3
	elseif clues <= 3 and wrong <= 1 then
		return 2
	end
	return 1
end

-- suspeitos todos diferentes + pistas que levam só ao espião (rnd para os testes)
function SY.deal(rnd: (() -> number)?)
	local r = rnd or math.random
	local function pick(n: number): number
		return math.clamp(math.floor(r() * n) + 1, 1, n)
	end
	local people, seen = {}, {}
	local names = table.clone(SY.NAMES)
	local tries = 0
	while #people < SY.N and tries < 500 do
		tries += 1
		local p: any = {}
		local key = {}
		for _, at in SY.ATTRS do
			p[at.id] = pick(#at.vals)
			table.insert(key, tostring(p[at.id]))
		end
		local k = table.concat(key, "")
		if not seen[k] then
			seen[k] = true
			p.name = table.remove(names, pick(#names))
			table.insert(people, p)
		end
	end
	local spy = pick(#people)
	local me = people[spy]
	-- pistas: sempre verdade sobre o espião; escolhe as que cortam mais suspeitos (com um pouco de sorte)
	local alive = {}
	for i = 1, #people do
		alive[i] = true
	end
	local clues = {}
	local used = {}
	for _ = 1, 12 do
		local left = 0
		for i in alive do
			if i ~= spy then
				left += 1
			end
		end
		if left == 0 then
			break
		end
		local best, bestScore = nil, -1
		for _, at in SY.ATTRS do
			for v = 1, #at.vals do
				local c = { a = at.id, v = v, neg = me[at.id] ~= v }
				local key = at.id .. v
				if not used[key] then
					local cut = 0
					for i in alive do
						if not SY.fits(people[i], c) then
							cut += 1
						end
					end
					-- a 1ª pista não pode resolver tudo sozinha
					local score = if #clues == 0 and cut >= left then -1 else cut + r() * 0.9
					if cut > 0 and score > bestScore then
						best, bestScore = c, score
					end
				end
			end
		end
		if not best then
			break
		end
		used[best.a .. best.v] = true
		table.insert(clues, best)
		for i in alive do
			if not SY.fits(people[i], best) then
				alive[i] = nil
			end
		end
	end
	return people, spy, clues
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "spy", name = "Caça ao Espião", text = "Espiões descobertos: %s", stat = "spyCaught", tiers = { 5, 25, 80, 250 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "spy" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = SY.HQ, ic = "🕵️", name = "Caça ao Espião", text = "Use as pistas para achar o espião entre 9 suspeitos na estação de Berlim.", go = "spy" })
	end
	G.Spy = SY

	-- estado visível: play, people (suspeitos), clues (pistas já mostradas), wrong (acusados errados), left (chances)
	local function st(s)
		local d = s.spy
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, play = false, people = {}, clues = {}, wrong = {}, left = SY.CHANCES, cases = 0, caught = 0, stars = 0, got = {}, last = nil }
			s.spy = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.spyState = st
	function G.spyFree(s): number
		return math.max(0, SY.FREE_DAY - st(s).used)
	end
	function G.spyTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in SY.TROPHIES do
			if d.stars >= t.n and not d.got[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.spyReady(s): number
		if G.castle(s) < SY.HQ then
			return 0
		end
		local d = st(s)
		return (d.play and 1 or 0) + G.spyFree(s) + G.spyTrophies(s)
	end
	function G.spyReward(s, stars: number)
		local hq = math.max(1, G.castle(s))
		local rew: any = { gold = SY.GOLD * stars * hq, steel = SY.STEEL * stars * hq }
		if stars >= 3 then
			rew.gems = SY.PERFECT_GEMS
		end
		return rew
	end
	-- pistas que ainda dá para pedir
	function G.spyMore(s): number
		local h = s._spy
		if type(h) ~= "table" or type(h.clues) ~= "table" then
			return 0
		end
		return math.max(0, #h.clues - #st(s).clues)
	end

	A.spyNew = function(s, a)
		if G.castle(s) < SY.HQ then
			return "A Caça ao Espião libera no QG " .. SY.HQ
		end
		local d = st(s)
		if d.play then
			return "Termine o caso atual primeiro"
		end
		local paid = false
		if G.spyFree(s) <= 0 then
			if not (a and a.paid) then
				return "Sem casos grátis hoje"
			end
			if d.paid >= SY.MAX_EXTRA then
				return string.format("Você já abriu os %d casos extras de hoje", SY.MAX_EXTRA)
			end
			if s.gems < SY.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			s.gems -= SY.EXTRA_GEMS
			d.paid += 1
			paid = true
		else
			d.used += 1
		end
		local people, spy, clues = SY.deal()
		s._spy = { spy = spy, clues = clues }
		d.play, d.people, d.clues, d.wrong, d.left, d.last = true, people, { clues[1] }, {}, SY.CHANCES, nil
		return nil, { paid = paid }
	end

	A.spyClue = function(s)
		local d = st(s)
		local h = s._spy
		if not d.play or type(h) ~= "table" then
			return "Abra um caso"
		end
		if #d.clues >= #h.clues then
			return "Não há mais pistas: hora de acusar"
		end
		local c = h.clues[#d.clues + 1]
		table.insert(d.clues, c)
		return nil, { clue = c }
	end

	local function finish(s, d, h, won: boolean)
		local stars = if won then SY.stars(#d.clues, SY.CHANCES - d.left) else 0
		local rew: any
		if won then
			rew = G.spyReward(s, stars)
			d.caught += 1
			d.stars += stars
			s.stats.spyCaught = (s.stats.spyCaught or 0) + 1
			emit(s, string.format("🕵️ Espião descoberto: %s! %s", d.people[h.spy].name, string.rep("⭐", stars)), "good", stars >= 3)
		else
			rew = { gold = SY.GOLD * math.max(1, G.castle(s)) // 2 }
		end
		G.give(s, rew)
		d.cases += 1
		d.play = false
		local fact = SY.FACTS[(d.cases - 1) % #SY.FACTS + 1]
		d.last = { won = won, spy = h.spy, stars = stars, rew = rew, fact = fact }
		s._spy = nil
		return { done = true, won = won, spy = h.spy, stars = stars, rew = rew, fact = fact }
	end

	A.spyAccuse = function(s, a)
		local d = st(s)
		local h = s._spy
		if not d.play or type(h) ~= "table" then
			return "Abra um caso"
		end
		local i = a and a.i
		if type(i) ~= "number" or i % 1 ~= 0 or i < 1 or i > #d.people then
			return "Suspeito inválido"
		end
		if d.wrong[tostring(i)] then
			return "Você já acusou este suspeito"
		end
		if i == h.spy then
			return nil, finish(s, d, h, true)
		end
		d.wrong[tostring(i)] = true
		d.left -= 1
		if d.left <= 0 then
			return nil, finish(s, d, h, false)
		end
		return nil, { wrong = i, left = d.left }
	end

	A.spyTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and SY.TROPHIES[i]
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
		emit(s, "🕵️ Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= SY.HQ
		local text
		if not open then
			text = "Libera no QG " .. SY.HQ
		elseif G.spyTrophies(s) > 0 then
			text = "🏆 Troféu de detetive pronto!"
		elseif st(s).play then
			text = "🕵️ Caso aberto: ache o espião"
		elseif G.spyFree(s) > 0 then
			text = string.format("🕵️ %d caso(s) grátis hoje", G.spyFree(s))
		else
			text = "Volte amanhã para novos casos"
		end
		table.insert(list, { id = "spy", ic = "🕵️", name = "Caça ao Espião", hq = SY.HQ, open = open, ready = open and G.spyReady(s) > 0, text = text })
		return list
	end
end
