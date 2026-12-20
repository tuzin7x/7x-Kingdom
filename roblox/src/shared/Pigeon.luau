-- 7x Kingdom — Pombo-Correio (lógica pura, roda no servidor): a cada 20 min um pombo chega voando sobre a
-- base e fica 6 min rodeando o QG. Quem toca nele pega a carta: o servidor confere a janela, se o pombo
-- desta janela já foi pego e o limite do dia, sorteia o prêmio (chances no painel) e escolhe a curiosidade
-- histórica da carta. O cliente só pede "pegar a carta".
local U = if script then require(script.Parent.Util) else require("./Util")

local P = {}
P.HQ = 2 -- libera no QG 2
P.EVERY = 20 * 60 -- um pombo a cada 20 min
P.STAY = 6 * 60 -- fica 6 min rodeando a base
P.DAY_MAX = 12 -- cartas por dia
-- prêmios da carta (w = peso; chance = w / soma, mostrada no painel)
P.LOOT = {
	{ w = 30, label = "Ouro", ic = "🪙", res = "gold", perHq = 350 },
	{ w = 24, label = "Comida", ic = "🌾", res = "food", perHq = 450 },
	{ w = 18, label = "Aço", ic = "🔩", res = "steel", perHq = 300 },
	{ w = 14, label = "Aceleração 5 min", ic = "⏩", item = "sp5", n = 1 },
	{ w = 9, label = "Manual de Tática", ic = "📘", item = "xp1", n = 1 },
	{ w = 5, label = "10 Diamantes", ic = "💎", gems = 10 },
}
-- curiosidades que vêm escritas na carta (uma por carta, em ordem pela contagem total)
P.FACTS = {
	"Na 1ª Guerra, a pomba Cher Ami levou uma mensagem que salvou cerca de 190 soldados cercados em 1918.",
	"Pombos-correio voltam para casa de até mil quilômetros de distância, guiados pelo Sol e pelo campo magnético da Terra.",
	"Na 2ª Guerra, o pombo G.I. Joe chegou a tempo de cancelar um bombardeio sobre uma vila italiana já libertada.",
	"Os exércitos levavam pombais sobre rodas: caminhões e até ônibus adaptados acompanhavam as tropas.",
	"Mensagens iam num tubinho leve preso na perna do pombo, escritas em papel bem fino.",
	"Na Guerra Fria, linhas de telefone vermelho ligavam governos rivais para evitar mal-entendidos.",
	"Antes do rádio portátil, sinaleiros usavam bandeiras e lanternas para mandar recados letra por letra.",
	"O código Morse transforma letras em pontos e traços: S.O.S. é ··· ––– ···.",
	"Na 1ª Guerra, cães mensageiros corriam entre as trincheiras levando recados presos à coleira.",
	"Durante a 2ª Guerra, mais de 30 pombos receberam a Medalha Dickin, a medalha dos animais heróis.",
	"Pombos voam a cerca de 80 km/h e conseguem voar por horas sem parar.",
	"Telegramas eram cobrados por palavra, por isso as mensagens eram curtas: \"CHEGO AMANHÃ PT\".",
}

return function(G: any)
	local A = G.actions
	local emit = G.emit
	G.Pigeon = P

	local function st(s)
		local d = s.pigeon
		if type(d) ~= "table" then
			d = { w = -1, day = -1, n = 0, total = 0 }
			s.pigeon = d
		end
		local today = G.dayNum()
		if d.day ~= today then
			d.day, d.n = today, 0
		end
		return d
	end
	G.pigeonState = st

	-- janela atual: índice, se o pombo está no céu agora, início e fim da estadia
	function G.pigeonWin(t: number?): (number, boolean, number, number)
		local now = t or G.now()
		local w = math.floor(now / P.EVERY)
		local start = w * P.EVERY
		return w, now - start < P.STAY, start, start + P.STAY
	end
	-- o pombo desta janela está esperando você (no céu, ainda não pego, dentro do limite do dia)
	function G.pigeonReady(s): boolean
		if G.castle(s) < P.HQ then
			return false
		end
		local w, on = G.pigeonWin()
		local d = st(s)
		return on and d.w ~= w and d.n < P.DAY_MAX
	end
	-- segundos até o próximo pombo chegar
	function G.pigeonNext(): number
		local _, on, start = G.pigeonWin()
		local now = G.now()
		if on then
			return start + P.EVERY - now
		end
		return math.max(0, start + P.EVERY - now)
	end
	function G.pigeonOdds(): { number }
		local total = 0
		for _, g in P.LOOT do
			total += g.w
		end
		local out = {}
		for i, g in P.LOOT do
			out[i] = g.w / total
		end
		return out
	end

	A.pigeonCatch = function(s, _a)
		if G.castle(s) < P.HQ then
			return "O Pombo-Correio libera no QG " .. P.HQ
		end
		local w, on = G.pigeonWin()
		if not on then
			return "O pombo já foi embora. Ele volta em " .. U.fmtTime(G.pigeonNext())
		end
		local d = st(s)
		if d.w == w then
			return "Você já pegou a carta deste pombo"
		end
		if d.n >= P.DAY_MAX then
			return "Você já pegou " .. P.DAY_MAX .. " cartas hoje. Volte amanhã!"
		end
		d.w = w
		d.n += 1
		d.total = (d.total or 0) + 1
		local g = G.digPick(P.LOOT)
		local rew = G.digRew(s, g)
		G.give(s, rew)
		s.stats.pigeons = (s.stats.pigeons or 0) + 1
		local fact = P.FACTS[(d.total - 1) % #P.FACTS + 1]
		local amount = ""
		if g.res then
			amount = U.fmt(rew[g.res]) .. " "
		elseif g.item then
			amount = tostring(g.n or 1) .. "× "
		end
		d.last = { ic = g.ic, label = amount .. g.label, fact = fact }
		emit(s, string.format("🕊️ Carta do Pombo-Correio: %s%s %s!", amount, g.ic, g.label), "good", nil,
			{ t = "pigeon", ic = g.ic, label = amount .. g.label, fact = fact })
		return nil, { rew = rew, fact = fact }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open_ = G.castle(s) >= P.HQ
		local _, on = G.pigeonWin()
		local text
		if G.pigeonReady(s) then
			text = "🕊️ Pombo sobre a base!"
		elseif st(s).n >= P.DAY_MAX then
			text = "Cartas de hoje completas"
		else
			text = (on and "Próximo pombo em " or "Chega em ") .. U.fmtTime(G.pigeonNext())
		end
		table.insert(list, { id = "pigeon", ic = "🕊️", name = "Pombo-Correio", hq = P.HQ, open = open_, ready = G.pigeonReady(s), text = text })
		return list
	end
end
