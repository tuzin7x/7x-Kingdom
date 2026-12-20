-- 7x Kingdom — Réveillon do Reino (lógica pura, roda no servidor). De 30 de dezembro a 3 de janeiro
-- (horário universal) o céu da base enche de fogos. Todo dia você solta até 8 foguetes: cada um sorteia
-- um prêmio no servidor (chances no painel) e conta para os 3 baús da virada. O cliente só pede
-- "soltar foguete" e "abrir baú"; data, limite, sorteio e baús são conferidos aqui.
local U = if script then require(script.Parent.Util) else require("./Util")

local NY = {}
NY.HQ = 2
NY.DAY_MAX = 8 -- foguetes por dia
-- prêmio de cada foguete (w = peso; chance = w / soma, mostrada no painel). col = cor do estouro
NY.LOOT = {
	{ w = 28, label = "Ouro", ic = "🪙", res = "gold", perHq = 400, col = "#ffd84a" },
	{ w = 22, label = "Comida", ic = "🌾", res = "food", perHq = 500, col = "#5ad96a" },
	{ w = 18, label = "Aço", ic = "🔩", res = "steel", perHq = 350, col = "#3d8ad9" },
	{ w = 14, label = "Aceleração 15 min", ic = "⏩", item = "sp15", n = 1, col = "#f2efe6" },
	{ w = 10, label = "Manual de Tática", ic = "📘", item = "xp1", n = 1, col = "#c94cd9" },
	{ w = 6, label = "25 Diamantes", ic = "💎", gems = 25, col = "#5ad9e6" },
	{ w = 2, label = "Ordem de Convocação", ic = "📜", item = "token", n = 1, col = "#ff8a3a" },
}
-- baús da virada: abrem quando você soltou foguetes suficientes no evento
NY.CHESTS = {
	{ n = 8, ic = "🎁", name = "Baú da Contagem", rew = { gems = 60, items = { sp60 = 1 } } },
	{ n = 20, ic = "🎆", name = "Baú da Meia-Noite", rew = { gems = 150, items = { token = 1, sp60 = 1 } } },
	{ n = 35, ic = "👑", name = "Baú do Ano Novo", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}

return function(G: any)
	local A = G.actions
	local emit = G.emit
	G.NewYear = NY

	-- o evento: 30/12 a 3/1; o "ano" é o que começa nessa virada
	function G.nyOn(t: number?): boolean
		local d = os.date("!*t", math.floor(t or G.now())) :: any
		return (d.month == 12 and d.day >= 30) or (d.month == 1 and d.day <= 3)
	end
	function G.nyYear(t: number?): number
		local d = os.date("!*t", math.floor(t or G.now())) :: any
		return d.month == 12 and d.year + 1 or d.year
	end
	local function st(s)
		local d = s.newyear
		local yr = G.nyYear()
		if type(d) ~= "table" or d.yr ~= yr then
			d = { yr = yr, day = -1, n = 0, total = 0, got = {} }
			s.newyear = d
		end
		local today = G.dayNum()
		if d.day ~= today then
			d.day, d.n = today, 0
		end
		return d
	end
	G.nyState = st
	function G.nyLeft(s): number
		if not G.nyOn() or G.castle(s) < NY.HQ then
			return 0
		end
		return math.max(0, NY.DAY_MAX - st(s).n)
	end
	-- baús prontos para abrir
	function G.nyChests(s): number
		if not G.nyOn() then
			return 0
		end
		local d = st(s)
		local n = 0
		for i, c in NY.CHESTS do
			if d.total >= c.n and not d.got[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.nyOdds(): { number }
		return G.digOdds(NY.LOOT)
	end

	A.nyLaunch = function(s, _a)
		if not G.nyOn() then
			return "O Réveillon do Reino acontece de 30 de dezembro a 3 de janeiro"
		end
		if G.castle(s) < NY.HQ then
			return "O Réveillon libera no QG " .. NY.HQ
		end
		local d = st(s)
		if d.n >= NY.DAY_MAX then
			return "Você já soltou os " .. NY.DAY_MAX .. " foguetes de hoje. Volte amanhã!"
		end
		d.n += 1
		d.total += 1
		s.stats.rockets = (s.stats.rockets or 0) + 1
		local g = G.digPick(NY.LOOT)
		local rew = G.digRew(s, g)
		G.give(s, rew)
		local amount = ""
		if g.res then
			amount = U.fmt(rew[g.res]) .. " "
		elseif g.item then
			amount = tostring(g.n or 1) .. "× "
		end
		emit(s, string.format("🎆 Foguete do Réveillon: %s%s %s!", amount, g.ic, g.label), "good", nil,
			{ t = "ny", ic = g.ic, label = amount .. g.label, col = g.col })
		return nil, { rew = rew, col = g.col }
	end

	A.nyChest = function(s, a)
		if not G.nyOn() then
			return "O Réveillon do Reino acabou"
		end
		local i = a and a.i
		local c = type(i) == "number" and NY.CHESTS[i]
		if not c then
			return "Baú inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.got[key] then
			return "Você já abriu este baú"
		end
		if d.total < c.n then
			return string.format("Solte %d foguetes para abrir (%d/%d)", c.n, d.total, c.n)
		end
		d.got[key] = true
		local rew = U.copy(c.rew)
		G.give(s, rew)
		emit(s, "🎆 " .. c.name .. " aberto!", "good", true)
		if i == #NY.CHESTS and G.announce then
			G.announce(s, "🎆 " .. s.name .. " abriu o Baú do Ano Novo! Feliz " .. G.nyYear() .. "!")
		end
		return nil, { rew = rew }
	end

	-- Central de Atividades (só aparece durante o evento)
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		if G.nyOn() then
			local left = G.nyLeft(s)
			local text
			if G.nyChests(s) > 0 then
				text = "🎁 Baú da virada pronto!"
			elseif left > 0 then
				text = string.format("🚀 %d foguetes para soltar hoje", left)
			else
				text = "Foguetes de hoje soltos"
			end
			table.insert(list, { id = "newyear", ic = "🎆", name = "Réveillon do Reino", hq = NY.HQ, open = G.castle(s) >= NY.HQ, ready = left > 0 or G.nyChests(s) > 0, text = text })
		end
		return list
	end
end
