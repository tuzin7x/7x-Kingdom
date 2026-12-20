-- 7x Kingdom — painel da Horta da Vitória: os canteiros (vazio, brotando, crescendo, maduro), escolha da
-- semente, rega, colheita (uma ou todas), troféus, coleção e a chance do legume de ouro. Plantar, regar e
-- colher vão para o servidor; o sorteio do legume de ouro é feito lá.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local STAGE_TXT = { [1] = "Brotando", [2] = "Crescendo", [3] = "Pronto para colher!" }

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

-- legume de ouro: tela de prêmio com raios dourados
local function goldReveal(r)
	local sd = G.Garden.BY_ID[r.id]
	if not sd then
		return
	end
	SP.reveal(M.rootFn and M.rootFn(), string.format("✨ %s de ouro!", sd.name), sd.ic, K.rewardText(r.rew or {}), "#ffd75a")
	sound("fanfare")
end

local function harvest(i: number)
	local ok, res = SP.claim("gardenHarvest", { plot = i })
	if ok and type(res) == "table" and res.golden then
		goldReveal(res)
	end
end

local function harvestAll()
	local ok, res = SP.claim("gardenHarvestAll")
	if ok and type(res) == "table" and type(res.list) == "table" then
		for _, r in res.list do
			if r.golden then
				goldReveal(r)
				break
			end
		end
	end
end

-- cartão de um canteiro
local function plotCard(parent: Instance, s, st, i: number)
	local GA = G.Garden
	local hq = G.castle(s)
	local open = hq >= GA.PLOTS[i]
	local p = G.gardenPlot(s, i)
	local stage = G.gardenStage(s, i)
	local card = K.frame(parent, { LayoutOrder = i, BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(card, 12)
	local c1, c2 = "#6a4a2a", "#3a2614"
	if not open then
		c1, c2 = "#4a4f58", "#22262c"
	elseif stage == 3 then
		c1, c2 = "#7a9a3a", "#3a5a1a"
	end
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, card)
	K.stroke(card, stage == 3 and Color3.fromHex("#ffe08a") or K.C.gold, stage == 3 and 2.5 or 1.5, 0.15)
	K.new("TextLabel", { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left, Text = "Canteiro " .. i }, card)
	local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 26), Size = UDim2.new(1, -20, 1, -32), BackgroundTransparency = 1 })
	K.list(inner, 4)
	if not open then
		K.label(inner, "🔒 Abre no QG " .. GA.PLOTS[i], 15, { TextColor3 = K.C.khaki })
		return
	end
	if not p then
		K.label(inner, "🟫 Terra pronta para plantar", 14, { TextColor3 = K.C.paper })
		local b = K.button(inner, "🌱 Plantar", st.pick == i and "blue" or "gold", function()
			sound("tab")
			st.pick = (st.pick ~= i) and i or nil
			Panels.refresh()
		end, { Size = UDim2.new(1, 0, 0, 36) })
		K.tag("btn:garden-plant-" .. i, b)
		if st.pick ~= i then
			K.glow(b)
		end
		return
	end
	local sd = GA.BY_ID[p.id]
	local size = ({ 22, 32, 42 })[stage] or 30
	local row = K.frame(inner, { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1 })
	local icon = K.new("TextLabel", { Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = stage == 1 and "🌱" or sd.ic, TextSize = size }, row)
	if stage == 3 then
		K.pop(icon, 0.7, 0.4)
	end
	K.new("TextLabel", { Position = UDim2.new(0, 50, 0, 2), Size = UDim2.new(1, -50, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = sd.name,
		TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.4 }, row)
	K.new("TextLabel", { Position = UDim2.new(0, 50, 0, 24), Size = UDim2.new(1, -50, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = stage == 3 and Color3.fromHex("#e8ffb0") or Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
		Text = STAGE_TXT[stage] or "" }, row)
	if stage == 3 then
		local hb = K.button(inner, "🧺 Colher", "green", function()
			harvest(i)
		end, { Size = UDim2.new(1, 0, 0, 36) })
		K.tag("btn:garden-harvest-" .. i, hb)
		K.glow(hb)
	else
		local left = math.max(0, p.t1 - G.now())
		local f = math.clamp((G.now() - p.t0) / math.max(1, p.t1 - p.t0), 0, 1)
		K.bar(inner, f, Color3.fromHex("#8fd45a"), 10)
		K.label(inner, "⏱ " .. U.fmtTime(left), 13, { TextColor3 = K.C.paper })
		local wb = K.button(inner, p.w and "💧 Regado" or "💧 Regar (−30% do tempo)", "blue", function()
			Panels.act("gardenWater", { plot = i })
		end, { Size = UDim2.new(1, 0, 0, 30), TextSize = 13 })
		K.tag("btn:garden-water-" .. i, wb)
		if p.w then
			K.disable(wb, "💧 Regado")
		end
	end
end

-- escolha da semente para o canteiro st.pick
local function seedPicker(c, s, st)
	local GA = G.Garden
	local i = st.pick
	local box = K.card(c, Color3.fromHex("#2a3a1c"))
	K.stroke(box, Color3.fromHex("#b8f0a0"), 1.5, 0.2)
	K.label(box, string.format("<b>🌱 O que plantar no canteiro %d?</b>", i), 17, { TextColor3 = Color3.fromHex("#e8ffb0") })
	local grid = K.frame(box, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 0, 96), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	local hq = math.max(1, G.castle(s))
	for k, sd in GA.SEEDS do
		local cell = K.new("Frame", { LayoutOrder = k, BackgroundColor3 = Color3.fromHex(hq >= sd.hq and "#1c2c18" or "#1a1d22") }, grid)
		K.corner(cell, 10)
		K.stroke(cell, K.C.gold, 1.2, 0.4)
		K.new("TextLabel", { Position = UDim2.new(0, 6, 0, 4), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Text = sd.ic, TextSize = 30, TextTransparency = hq >= sd.hq and 0 or 0.5 }, cell)
		K.new("TextLabel", { Position = UDim2.new(0, 48, 0, 4), Size = UDim2.new(1, -52, 0, 20), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 17, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = sd.name .. " · ⏱ " .. U.fmtTime(sd.t) }, cell)
		local rew = { food = sd.food * hq } :: any
		if sd.gold > 0 then
			rew.gold = sd.gold * hq
		end
		K.new("TextLabel", { Position = UDim2.new(0, 48, 0, 24), Size = UDim2.new(1, -52, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Text = K.rewardText(rew) }, cell)
		local b = K.button(cell, hq >= sd.hq and "Plantar" or ("🔒 QG " .. sd.hq), "gold", function()
			st.pick = nil
			Panels.act("gardenPlant", { plot = i, seed = sd.id })
		end, { Position = UDim2.new(0, 8, 1, -40), Size = UDim2.new(1, -16, 0, 32), TextSize = 14 })
		K.tag("btn:garden-seed-" .. sd.id, b)
		if hq < sd.hq then
			K.disable(b, "🔒 QG " .. sd.hq)
		end
	end
end

function M.panel(c, s, st)
	local GA = G.Garden
	local ripe, empty = G.gardenRipe(s), G.gardenEmpty(s)
	local d = G.gardenState(s)
	SP.banner(c, "🥕", "Horta da Vitória", string.format("🧺 <b>%d</b> para colher · 🌱 <b>%d</b> vazio(s) · %d colheitas", ripe, empty, d.total), "#5a8a2a", "#2a4a12")
	if G.castle(s) < GA.HQ then
		K.label(c, "🔒 A Horta da Vitória libera no QG " .. GA.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	K.label(c, "Na 2ª Guerra, famílias plantavam hortas em quintais e praças para ajudar no abastecimento. Plante, regue uma vez para crescer mais rápido e colha quando estiver pronto.", 14, { TextColor3 = K.C.khaki })
	if ripe > 0 then
		local hb = K.button(c, string.format("🧺 Colher tudo (%d)", ripe), "green", harvestAll, { Size = UDim2.new(0, 260, 0, 40) })
		K.tag("btn:garden-all", hb)
		K.glow(hb)
	end
	if st.pick and not G.gardenPlot(s, st.pick) then
		seedPicker(c, s, st)
	else
		st.pick = nil
	end
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 0, 150), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i = 1, #GA.PLOTS do
		plotCard(grid, s, st, i)
	end
	-- chance do legume de ouro (sempre à mostra)
	local ob = K.card(c, Color3.fromHex("#3a2e0a"))
	K.stroke(ob, Color3.fromHex("#ffd75a"), 1.2, 0.3)
	local gems = {}
	for _, sd in GA.SEEDS do
		table.insert(gems, sd.ic .. " " .. sd.gems)
	end
	K.label(ob, string.format("<b>🎲 Legume de ouro: %s</b> em cada colheita (sorteio no servidor). Dá comida em dobro e Diamantes: %s 💎", SP.pct(GA.GOLD), table.concat(gems, " · ")), 14, { TextColor3 = Color3.fromHex("#ffe9a8") })
	K.label(ob, string.format("Legumes de ouro colhidos: %d", d.gold), 13, { TextColor3 = K.C.khaki })
	-- coleção
	local kinds = {}
	for _, sd in GA.SEEDS do
		table.insert(kinds, string.format("%s %d", sd.ic, d.kinds[sd.id] or 0))
	end
	K.label(c, "<b>🧺 Colheitas</b> · " .. table.concat(kinds, "   "), 16, { TextColor3 = K.C.gold })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in GA.TROPHIES do
		local got = d.got[tostring(i)] == true
		local ready = not got and d.total >= t.n
		local card = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #GA.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(card, 12)
		local c1, c2 = "#1f3550", "#0f1a2e"
		if ready then
			c1, c2 = "#e0a526", "#7a4a08"
		elseif got then
			c1, c2 = "#3f6a3a", "#1d3a1a"
		end
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, card)
		K.stroke(card, ready and Color3.fromHex("#ffe08a") or K.C.gold, ready and 3 or 1.5, 0.1)
		K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 6), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = t.ic, TextSize = 32 }, card)
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 8), Size = UDim2.new(1, -62, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = t.name }, card)
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 30), Size = UDim2.new(1, -62, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
			Text = string.format("%d colheitas", t.n) }, card)
		local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("gardenTrophy", { i = i })
			end)
			K.tag("btn:garden-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.total / t.n, Color3.fromHex("#8fd45a"), 10)
		end
	end
	-- curiosidades das sementes que você já plantou
	for _, sd in GA.SEEDS do
		if (d.kinds[sd.id] or 0) > 0 then
			K.label(c, sd.ic .. " " .. sd.fact, 13, { TextColor3 = K.C.dim })
		end
	end
end

function M.open()
	Panels.open("garden", "Horta da Vitória", M.panel)
end

return M
