-- 7x Kingdom — Trenó de Natal (lógica pura, roda no servidor): durante a Trégua de Natal (15/12 a 6/1) um trenó puxado
-- por renas sobrevoa a cidade a cada 10 minutos e fica 90 segundos no céu. Quem toca nele pega um presente sorteado
-- (as chances aparecem no painel de Natal), uma vez por passagem e até 3 por dia. A janela de cada passagem é
-- calculada pelo relógio do servidor, então não dá para pegar fora de hora.
local U = if script then require(script.Parent.Util) else require("./Util")

local SL = {}
SL.PERIOD = 600 -- uma passagem a cada 10 minutos
SL.DUR = 90 -- segundos no céu
SL.MAX_DAY = 3
SL.GIFTS = {
	{ w = 35, label = "10 💎 Diamantes", rew = { gems = 10 } },
	{ w = 25, label = "Aceleração 15 min", rew = { items = { sp15 = 1 } } },
	{ w = 20, label = "3.000 🌾 Comida", rew = { food = 3000 } },
	{ w = 12, label = "Aceleração 1 h", rew = { items = { sp60 = 1 } } },
	{ w = 6, label = "50 💎 Diamantes", rew = { gems = 50 } },
	{ w = 2, label = "Ordem de Convocação", rew = { items = { token = 1 } } },
}

-- passagem em andamento: número da passagem e segundos que faltam (nil fora da janela)
function SL.window(t: number): (number?, number)
	local k = math.floor(t / SL.PERIOD)
	local into = t - k * SL.PERIOD
	if into < SL.DUR then
		return k, SL.DUR - into
	end
	return nil, SL.PERIOD - into
end

-- 0 a 1: quanto da passagem já foi (para o voo no cliente); nil fora da janela
function SL.progress(t: number): number?
	local into = t % SL.PERIOD
	if into < SL.DUR then
		return into / SL.DUR
	end
	return nil
end

function SL.chances(): { number }
	local total = 0
	for _, g in SL.GIFTS do
		total += g.w
	end
	local out = {}
	for i, g in SL.GIFTS do
		out[i] = g.w / total
	end
	return out
end

return function(G: any)
	local A = G.actions
	G.Sleigh = SL

	local function st(s)
		local d = s.sleigh
		if type(d) ~= "table" then
			d = { day = 0, n = 0, pass = -1, total = 0 }
			s.sleigh = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.n = day, 0
		end
		return d
	end
	G.sleighState = st
	-- dá para pegar o presente agora?
	function G.sleighReady(s): number
		if not G.xmasOn() then
			return 0
		end
		local d = st(s)
		local k = SL.window(G.now())
		return (k ~= nil and d.pass ~= k and d.n < SL.MAX_DAY) and 1 or 0
	end

	A.sleighCatch = function(s)
		if not G.xmasOn() then
			return "O trenó só voa no Natal"
		end
		local d = st(s)
		local k = SL.window(G.now())
		if not k then
			return "O trenó já foi embora"
		end
		if d.pass == k then
			return "Você já pegou o presente desta passagem"
		end
		if d.n >= SL.MAX_DAY then
			return string.format("Você já pegou os %d presentes do trenó de hoje", SL.MAX_DAY)
		end
		local total = 0
		for _, g in SL.GIFTS do
			total += g.w
		end
		local x, pick = math.random() * total, #SL.GIFTS
		for i, g in SL.GIFTS do
			x -= g.w
			if x < 0 then
				pick = i
				break
			end
		end
		local rew = U.copy(SL.GIFTS[pick].rew)
		G.give(s, rew)
		d.pass = k
		d.n += 1
		d.total += 1
		return nil, { rew = rew, i = pick }
	end
end
