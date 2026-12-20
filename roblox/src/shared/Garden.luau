-- 7x Kingdom — Horta da Vitória (lógica pura, roda no servidor). Na 2ª Guerra, famílias plantavam hortas em
-- quintais e praças para ajudar no abastecimento. Aqui há até 6 canteiros fora da muralha (abrem com o QG).
-- Você planta uma semente, pode regar uma vez (encurta o tempo que falta) e colhe quando estiver madura.
-- Na colheita há uma chance (mostrada no painel) de sair um legume de ouro, que dá Diamantes. Sorteio aqui.
local U = if script then require(script.Parent.Util) else require("./Util")

local GA = {}
GA.HQ = 2
GA.PLOTS = { 2, 2, 4, 6, 8, 10 } -- nível do QG que abre cada canteiro
GA.WATER = 0.3 -- regar corta 30% do tempo que falta
GA.GOLD = 0.05 -- chance de legume de ouro
-- sementes: t = segundos até amadurecer; food/gold = prêmio × nível do QG; gems = legume de ouro
GA.SEEDS = {
	{ id = "alface", ic = "🥬", name = "Alface", hq = 2, t = 1200, food = 60, gold = 0, gems = 5, fact = "Na 2ª Guerra, milhões de famílias plantaram Hortas da Vitória em quintais, parques e até em telhados." },
	{ id = "cenoura", ic = "🥕", name = "Cenoura", hq = 2, t = 3600, food = 150, gold = 10, gems = 8, fact = "Na Inglaterra, a propaganda dizia que comer cenoura ajudava a enxergar no escuro." },
	{ id = "batata", ic = "🥔", name = "Batata", hq = 3, t = 7200, food = 300, gold = 15, gems = 10, fact = "A campanha britânica \"Dig for Victory\" (Cave pela Vitória) chamava todo mundo para plantar batatas." },
	{ id = "tomate", ic = "🍅", name = "Tomate", hq = 4, t = 14400, food = 420, gold = 60, gems = 12, fact = "Em 1943, as hortas caseiras dos Estados Unidos chegaram perto de 40% dos legumes frescos do país." },
	{ id = "milho", ic = "🌽", name = "Milho", hq = 6, t = 21600, food = 700, gold = 60, gems = 15, fact = "Em 1943, até o jardim da Casa Branca ganhou uma horta da vitória." },
	{ id = "abobora", ic = "🎃", name = "Abóbora", hq = 8, t = 36000, food = 1100, gold = 120, gems = 30, fact = "Feiras de bairro davam fita de campeão para o maior legume da estação." },
}
GA.BY_ID = {} :: { [string]: any }
for i, sd in GA.SEEDS do
	sd.i = i
	GA.BY_ID[sd.id] = sd
end
-- troféus pelo total de colheitas
GA.TROPHIES = {
	{ n = 20, ic = "🥉", name = "Horta Caprichada", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 80, ic = "🥈", name = "Mão Verde", rew = { gems = 120, items = { token = 1 } } },
	{ n = 250, ic = "🥇", name = "Fazendeiro da Vitória", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}

-- quantos canteiros abertos num nível de QG
function GA.open(hq: number): number
	local n = 0
	for _, h in GA.PLOTS do
		if hq >= h then
			n += 1
		end
	end
	return n
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "garden", name = "Horta da Vitória", text = "Colheitas na horta: %s", stat = "gardenHarvest", tiers = { 10, 50, 200, 600 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "garden" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = GA.HQ, ic = "🥕", name = "Horta da Vitória", text = "Plante, regue e colha nos canteiros fora da muralha. Às vezes sai um legume de ouro!", go = "garden" })
	end
	G.Garden = GA

	local function st(s)
		local d = s.garden
		if type(d) ~= "table" then
			d = { plots = {}, total = 0, gold = 0, got = {}, kinds = {} }
			s.garden = d
		end
		return d
	end
	G.gardenState = st
	-- canteiro i: nil (vazio) ou { id, t0, t1, w (regado) }
	local function plot(s, i: number)
		return st(s).plots[tostring(i)]
	end
	G.gardenPlot = plot
	-- 0 vazio · 1 brotando · 2 crescendo · 3 maduro
	function G.gardenStage(s, i: number): number
		local p = plot(s, i)
		if not p then
			return 0
		end
		local now = G.now()
		if now >= p.t1 then
			return 3
		end
		local f = (now - p.t0) / math.max(1, p.t1 - p.t0)
		return f < 0.4 and 1 or 2
	end
	function G.gardenRipe(s): number
		local n = 0
		for i = 1, GA.open(G.castle(s)) do
			if G.gardenStage(s, i) == 3 then
				n += 1
			end
		end
		return n
	end
	function G.gardenEmpty(s): number
		local n = 0
		for i = 1, GA.open(G.castle(s)) do
			if not plot(s, i) then
				n += 1
			end
		end
		return n
	end
	function G.gardenTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in GA.TROPHIES do
			if d.total >= t.n and not d.got[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.gardenReady(s): number
		if G.castle(s) < GA.HQ then
			return 0
		end
		return G.gardenRipe(s) + G.gardenEmpty(s) + G.gardenTrophies(s)
	end

	local function plotErr(s, i: any): string?
		if G.castle(s) < GA.HQ then
			return "A Horta da Vitória libera no QG " .. GA.HQ
		end
		if type(i) ~= "number" or i < 1 or i > #GA.PLOTS or i % 1 ~= 0 then
			return "Canteiro inválido"
		end
		if G.castle(s) < GA.PLOTS[i] then
			return "Este canteiro abre no QG " .. GA.PLOTS[i]
		end
		return nil
	end

	A.gardenPlant = function(s, a)
		local i = a and a.plot
		local e = plotErr(s, i)
		if e then
			return e
		end
		local sd = a and type(a.seed) == "string" and GA.BY_ID[a.seed]
		if not sd then
			return "Semente inválida"
		end
		if G.castle(s) < sd.hq then
			return sd.name .. " libera no QG " .. sd.hq
		end
		local d = st(s)
		if d.plots[tostring(i)] then
			return "Este canteiro já está plantado"
		end
		local now = G.now()
		d.plots[tostring(i)] = { id = sd.id, t0 = now, t1 = now + sd.t, w = false }
		return nil, { plot = i }
	end

	A.gardenWater = function(s, a)
		local i = a and a.plot
		local e = plotErr(s, i)
		if e then
			return e
		end
		local p = plot(s, i)
		if not p then
			return "Nada plantado neste canteiro"
		end
		if p.w then
			return "Este canteiro já foi regado"
		end
		local now = G.now()
		if now >= p.t1 then
			return "Já está maduro: é só colher"
		end
		p.w = true
		p.t1 = math.floor(p.t1 - (p.t1 - now) * GA.WATER)
		return nil, { plot = i, left = p.t1 - now }
	end

	-- colhe um canteiro maduro (sem conferir, para o "colher tudo")
	local function harvest(s, i: number): any
		local d = st(s)
		local p = d.plots[tostring(i)]
		local sd = GA.BY_ID[p.id]
		local hq = math.max(1, G.castle(s))
		local golden = math.random() < GA.GOLD
		local rew = { food = sd.food * hq } :: any
		if sd.gold > 0 then
			rew.gold = sd.gold * hq
		end
		if golden then
			rew.gems = sd.gems
			rew.food *= 2
			d.gold += 1
		end
		G.give(s, rew)
		d.plots[tostring(i)] = nil
		d.total += 1
		d.kinds[sd.id] = (d.kinds[sd.id] or 0) + 1
		s.stats.gardenHarvest = (s.stats.gardenHarvest or 0) + 1
		return { plot = i, id = sd.id, golden = golden, rew = rew }
	end

	A.gardenHarvest = function(s, a)
		local i = a and a.plot
		local e = plotErr(s, i)
		if e then
			return e
		end
		if not plot(s, i) then
			return "Nada plantado neste canteiro"
		end
		if G.gardenStage(s, i) < 3 then
			return "Ainda não está maduro: falta " .. U.fmtTime(plot(s, i).t1 - G.now())
		end
		local r = harvest(s, i)
		if r.golden then
			local sd = GA.BY_ID[r.id]
			emit(s, string.format("✨ %s de ouro na horta! +%d 💎", sd.name, sd.gems), "good", true)
		end
		return nil, r
	end

	A.gardenHarvestAll = function(s)
		if G.castle(s) < GA.HQ then
			return "A Horta da Vitória libera no QG " .. GA.HQ
		end
		local out, sum = {}, {} :: any
		for i = 1, GA.open(G.castle(s)) do
			if G.gardenStage(s, i) == 3 then
				local r = harvest(s, i)
				table.insert(out, r)
				for k, v in r.rew do
					sum[k] = (sum[k] or 0) + v
				end
			end
		end
		if #out == 0 then
			return "Nenhum canteiro maduro"
		end
		local golds = 0
		for _, r in out do
			if r.golden then
				golds += 1
			end
		end
		if golds > 0 then
			emit(s, string.format("✨ %d legume(s) de ouro na colheita!", golds), "good", true)
		end
		return nil, { list = out, rew = sum }
	end

	A.gardenTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and GA.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.got[key] then
			return "Você já pegou este troféu"
		end
		if d.total < t.n then
			return string.format("Faça %d colheitas (%d/%d)", t.n, d.total, t.n)
		end
		d.got[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🥕 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= GA.HQ
		local text
		if not open then
			text = "Libera no QG " .. GA.HQ
		elseif G.gardenTrophies(s) > 0 then
			text = "🏆 Troféu da horta pronto!"
		else
			local ripe, empty = G.gardenRipe(s), G.gardenEmpty(s)
			if ripe > 0 then
				text = string.format("🧺 %d canteiro(s) para colher", ripe)
			elseif empty > 0 then
				text = string.format("🌱 %d canteiro(s) vazio(s)", empty)
			else
				local soon = math.huge
				for i = 1, GA.open(G.castle(s)) do
					local p = plot(s, i)
					if p then
						soon = math.min(soon, p.t1 - G.now())
					end
				end
				text = "Próxima colheita em " .. U.fmtTime(math.max(0, soon))
			end
		end
		table.insert(list, { id = "garden", ic = "🥕", name = "Horta da Vitória", hq = GA.HQ, open = open, ready = open and G.gardenReady(s) > 0, text = text })
		return list
	end
end
