-- 7x Kingdom — dados e calendário dos eventos especiais (Chuva de Suprimentos, Festival da Vitória e
-- Dirigível Colosso). Fica fora do Data.luau para não engordar o módulo; as funções do calendário são
-- puras (recebem o horário) e dão o mesmo resultado no servidor e no cliente.
local E = {}

-- ======================================================================
-- Chuva de Suprimentos: a cada 3 h, por 40 min, caixas descem de paraquedas em volta da base.
-- O jogador manda uma patrulha de jipe até cada caixa; o conteúdo é sorteado no servidor quando
-- a patrulha chega (as chances ficam no painel).
-- ======================================================================
E.RAIN_HQ = 2
E.RAIN_EVERY = 3 * 3600
E.RAIN_OFFSET = 30 * 60 -- começa na meia hora: 00:30, 03:30, 06:30... (UTC)
E.RAIN_DUR = 40 * 60
E.RAIN_CRATES = 6 -- caixas por chuva
E.RAIN_SQUADS = 2 -- patrulhas na rua ao mesmo tempo
E.RAIN_DAY_MAX = 24 -- caixas abertas por dia, no máximo
E.RAIN_DIST = { 4, 13 } -- distância da base (em casas)
E.RAIN_FALL = 6 -- segundos de queda do paraquedas antes de a caixa poder ser buscada
E.RAIN_TIERS = {
	{ id = 1, name = "Caixa de Madeira", ic = "📦", col = "#c08a4a", w = 70 },
	{ id = 2, name = "Caixa de Prata", ic = "🎁", col = "#cfd8e0", w = 25 },
	{ id = 3, name = "Caixa de Ouro", ic = "💰", col = "#f2c94c", w = 5 },
}
-- conteúdo por tipo de caixa (perHq: quantidade × nível do QG)
E.RAIN_LOOT = {
	{
		{ w = 32, label = "Comida", ic = "🌾", res = "food", perHq = 600 },
		{ w = 26, label = "Aço", ic = "🔩", res = "steel", perHq = 400 },
		{ w = 18, label = "Petróleo", ic = "🛢️", res = "oil", perHq = 220 },
		{ w = 16, label = "Aceleração 5 min", ic = "⏩", item = "sp5", n = 2 },
		{ w = 8, label = "5 Diamantes", ic = "💎", gems = 5 },
	},
	{
		{ w = 28, label = "Ouro", ic = "🪙", res = "gold", perHq = 500 },
		{ w = 24, label = "Petróleo", ic = "🛢️", res = "oil", perHq = 700 },
		{ w = 22, label = "Aceleração 15 min", ic = "⏩", item = "sp15", n = 2 },
		{ w = 16, label = "Manual de Tática", ic = "📘", item = "xp1", n = 2 },
		{ w = 10, label = "20 Diamantes", ic = "💎", gems = 20 },
	},
	{
		{ w = 35, label = "80 Diamantes", ic = "💎", gems = 80 },
		{ w = 25, label = "Aceleração 1 h", ic = "⏩", item = "sp60", n = 2 },
		{ w = 25, label = "Ouro", ic = "🪙", res = "gold", perHq = 2500 },
		{ w = 15, label = "Ordem de Convocação", ic = "📜", item = "token", n = 1 },
	},
}

-- ======================================================================
-- Festival da Vitória: de sexta a domingo (UTC). Atividades dão Confetes; os Confetes enchem a trilha
-- de baús e viram Rojões. Cada rojão estoura sobre a base e traz um prêmio sorteado no servidor.
-- ======================================================================
E.FEST_HQ = 2
E.FEST_DAYS = { [4] = true, [5] = true, [6] = true } -- 0 = segunda ... 4 = sexta, 6 = domingo
E.FEST_PTS = { collect = 8, build = 40, train = 30, research = 40, gather = 35, kill = 30, camp = 25, mini = 30, recruit = 25, heal = 10, help = 4, quiz = 20, rally = 60, pvp = 40, scout = 10 }
E.FEST_PTS_NAME = { collect = "Coleta na base", build = "Obra iniciada", train = "Treino de tropas", research = "Pesquisa", gather = "Marcha de coleta", kill = "Inimigo derrotado", camp = "Campanha / Arena", mini = "Minijogo do dia", recruit = "Convocação", heal = "Hospital", help = "Ajuda na aliança", quiz = "Quiz da Academia", rally = "Ataque em grupo", pvp = "Vitória contra comandante", scout = "Reconhecimento" }
E.FEST_DAY_CAP = 2400 -- Confetes por dia, no máximo
E.FEST_ROCKET_PTS = 200 -- cada 200 Confetes = 1 rojão
E.FEST_FREE = 1 -- rojão grátis por dia do festival
E.FEST_TIERS = {
	{ pts = 300, rew = { food = 15000, steel = 15000, items = { sp15 = 2 } } },
	{ pts = 900, rew = { oil = 8000, gold = 4000, items = { sp60 = 1 } } },
	{ pts = 1800, rew = { gems = 60, items = { xp1 = 4, sp60 = 1 } } },
	{ pts = 3200, rew = { gems = 120, items = { sp480 = 1, token = 1 } } },
	{ pts = 5400, rew = { gems = 250, items = { token = 2, xp5 = 2 } } },
}
-- prêmio de cada rojão (col = cor dos fogos)
E.FEST_ROCKETS = {
	{ w = 30, label = "Comida", ic = "🌾", res = "food", perHq = 900, col = "#ffd84a" },
	{ w = 24, label = "Aço", ic = "🔩", res = "steel", perHq = 600, col = "#3d8ad9" },
	{ w = 18, label = "Ouro", ic = "🪙", res = "gold", perHq = 300, col = "#f2a33a" },
	{ w = 14, label = "Aceleração 15 min", ic = "⏩", item = "sp15", n = 1, col = "#5ad96a" },
	{ w = 10, label = "15 Diamantes", ic = "💎", gems = 15, col = "#c94cd9" },
	{ w = 3, label = "Ordem de Convocação", ic = "📜", item = "token", n = 1, col = "#ff5a5a" },
	{ w = 1, label = "Grande Final: 200 Diamantes", ic = "🎆", gems = 200, col = "#ffffff", big = true },
}

-- ======================================================================
-- Dirigível Colosso: chefe do servidor. A cada 4 h um zepelim gigante passa 45 min rodeando a Capital.
-- Todos no servidor disparam contra o mesmo casco; o dano de cada tiro é sorteado no servidor, a soma
-- é feita no servidor e há ranking de dano, metas pessoais e o Baú do Colosso se ele cair.
-- ======================================================================
E.ZEP_HQ = 3
E.ZEP_EVERY = 4 * 3600
E.ZEP_OFFSET = 2 * 3600 -- 02:00, 06:00, 10:00... (UTC)
E.ZEP_DUR = 45 * 60
E.ZEP_SHOTS = 6 -- disparos por passagem
E.ZEP_GAP = 15 -- segundos entre disparos (recarga do canhão)
E.ZEP_BASE = 1000 -- dano base de um tiro (cresce com o QG)
E.ZEP_HQ_K = 0.12 -- +12% de dano por nível do QG acima do 1
E.ZEP_SPREAD = { 0.85, 1.15 } -- variação do tiro
E.ZEP_CRIT = 0.12 -- chance de tiro certeiro (dano em dobro)
E.ZEP_HP_PER = 11000 -- blindagem por jogador presente (no máximo ZEP_HP_MAX_PL jogadores)
E.ZEP_HP_MAX_PL = 8
E.ZEP_TIERS = { -- metas de dano pessoal na passagem
	{ dmg = 2500, rew = { food = 12000, steel = 8000 } },
	{ dmg = 7000, rew = { gold = 3000, items = { sp60 = 1 } } },
	{ dmg = 14000, rew = { gems = 50, items = { sp60 = 2 } } },
}
-- ranking de dano do servidor (enviado pelo correio quando o dirigível vai embora)
E.ZEP_RANK_REW = {
	{ upTo = 1, rew = { gems = 150, items = { token = 1, sp60 = 2 } } },
	{ upTo = 3, rew = { gems = 90, items = { sp60 = 2 } } },
	{ upTo = 10, rew = { gems = 40, items = { sp15 = 3 } } },
}
-- Baú do Colosso: para quem acertou ao menos um tiro, se o servidor derrubar o dirigível
E.ZEP_LOOT = {
	{ w = 30, label = "Ouro", ic = "🪙", res = "gold", perHq = 1500 },
	{ w = 25, label = "Petróleo", ic = "🛢️", res = "oil", perHq = 1500 },
	{ w = 20, label = "Aceleração 1 h", ic = "⏩", item = "sp60", n = 2 },
	{ w = 15, label = "60 Diamantes", ic = "💎", gems = 60 },
	{ w = 8, label = "Ordem de Convocação", ic = "📜", item = "token", n = 1 },
	{ w = 2, label = "Hélice de Ouro: 300 Diamantes", ic = "🏅", gems = 300 },
}

-- ======================================================================
-- Calendário (puro: recebe o horário em segundos UTC)
-- ======================================================================
-- janela periódica: número da janela, se está aberta, quando começa e quando termina
local function window(t: number, every: number, offset: number, dur: number): (number, boolean, number, number)
	local w = math.floor((t - offset) / every)
	local start = w * every + offset
	return w, t < start + dur, start, start + dur
end
function E.rainWin(t: number): (number, boolean, number, number)
	return window(t, E.RAIN_EVERY, E.RAIN_OFFSET, E.RAIN_DUR)
end
function E.zepWin(t: number): (number, boolean, number, number)
	return window(t, E.ZEP_EVERY, E.ZEP_OFFSET, E.ZEP_DUR)
end
-- dia da semana: 0 = segunda ... 6 = domingo
function E.dow(t: number): number
	return math.floor((t + 3 * 86400) / 86400) % 7
end
-- festival: id = número da semana; aberto de sexta 00:00 a domingo 24:00 (UTC)
function E.festWin(t: number): (number, boolean, number, number)
	local wk = math.floor((t + 3 * 86400) / 604800)
	local monday = wk * 604800 - 3 * 86400
	local start, stop = monday + 4 * 86400, monday + 7 * 86400
	return wk, t >= start and t < stop, start, stop
end
-- próxima abertura (ou a atual): devolve início e fim
local function nextOf(fn: (number) -> (number, boolean, number, number), t: number, period: number): (number, number)
	local _, on, start, stop = fn(t)
	if on and t >= start then
		return start, stop
	end
	if start > t then
		return start, stop
	end
	local _, _, s2, e2 = fn(t + period)
	return s2, e2
end
-- agenda dos três eventos: { id, ic, name, on, start, stop }, aberto primeiro e depois o que começa antes
function E.agenda(t: number)
	local out = {}
	local rs, re = nextOf(E.rainWin, t, E.RAIN_EVERY)
	table.insert(out, { id = "srain", ic = "🪂", name = "Chuva de Suprimentos", on = t >= rs and t < re, start = rs, stop = re, hq = E.RAIN_HQ, every = "a cada 3 h, por 40 min" })
	local fs, fe = nextOf(E.festWin, t, 604800)
	table.insert(out, { id = "fest", ic = "🎆", name = "Festival da Vitória", on = t >= fs and t < fe, start = fs, stop = fe, hq = E.FEST_HQ, every = "de sexta a domingo" })
	local zs, ze = nextOf(E.zepWin, t, E.ZEP_EVERY)
	table.insert(out, { id = "zep", ic = "🎈", name = "Dirigível Colosso", on = t >= zs and t < ze, start = zs, stop = ze, hq = E.ZEP_HQ, every = "a cada 4 h, por 45 min" })
	table.sort(out, function(a, b)
		if a.on ~= b.on then
			return a.on
		end
		return a.start < b.start
	end)
	return out
end

return E
