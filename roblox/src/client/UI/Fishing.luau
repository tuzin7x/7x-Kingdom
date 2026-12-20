-- 7x Kingdom — painel da Pescaria do Porto: balde de iscas, os 3 pontos de pesca (cais, barco e alto-mar),
-- coleção de peixes com recorde de peso, troféus e as chances de cada ponto. A pescada vai para o servidor
-- (fishCast); peixe, peso e prêmio vêm de lá. Aqui só tem a animação da boia e o cartão do peixe.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
-- o Main liga aqui a raiz da interface e os sons
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local SPOT_COL = {
	{ "#6a8a3c", "#2f4418" }, -- cais
	{ "#3d8ad9", "#163f6e" }, -- barco
	{ "#1f4a8a", "#0a1a3a" }, -- alto-mar
}

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end
local function kgText(kg: number): string
	if kg >= 1000 then
		return string.format("%s t", U.fmt(math.floor(kg / 100 + 0.5) / 10))
	elseif kg < 1 then
		return string.format("%d g", math.floor(kg * 1000 + 0.5))
	end
	return string.format("%s kg", (string.gsub(string.format("%.1f", kg), "%.", ",")))
end
M.kgText = kgText

-- cartão do peixe pescado: água, boia afundando e o peixe pulando para fora
local function catchReveal(res)
	local root = M.rootFn and M.rootFn()
	local FI = G.Fishing
	local f = FI.BY_ID[res.id]
	if not root or not f then
		return
	end
	local rar = FI.RAR[f.r]
	local col = Color3.fromHex(rar.col)
	local ov = K.new("TextButton", { Name = "Pescaria", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#07121c"), BackgroundTransparency = 0.15, Text = "", AutoButtonColor = false, ZIndex = 80 }, root)
	-- água com ondinhas
	local water = K.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.42), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 81 }, ov)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#3f8fc0"), Color3.fromHex("#123a5e")) }, water)
	for i = 0, 7 do
		local wv = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.06 + i * 0.13, 0, 0, 10 + (i % 2) * 18), Size = UDim2.fromOffset(60, 6), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, ZIndex = 82 }, water)
		K.round(wv)
	end
	-- boia vermelha e branca afundando
	local bob = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.58, 0), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = Color3.fromHex("#e0392b"), ZIndex = 83 }, ov)
	K.round(bob)
	local top = K.new("Frame", { Size = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 84 }, bob)
	K.round(top)
	K.tween(bob, 0.18, { Position = UDim2.new(0.5, 0, 0.62, 0) }, Enum.EasingStyle.Sine)
	task.delay(0.2, function()
		if bob.Parent then
			K.tween(bob, 0.18, { Position = UDim2.new(0.5, 0, 0.57, 0) }, Enum.EasingStyle.Sine)
		end
	end)
	task.delay(0.45, function()
		if bob.Parent then
			K.tween(bob, 0.15, { Position = UDim2.new(0.5, 0, 0.7, 0), BackgroundTransparency = 1 })
		end
	end)
	-- raios na cor da raridade, peixe grande, nome, peso e prêmio
	local rays = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(300, 300), BackgroundTransparency = 1, ZIndex = 85 }, ov)
	for i = 0, 9 do
		local r = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 24, 1, 0), Rotation = i * 18, BackgroundColor3 = col, BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 85 }, rays)
		K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) }) }, r)
	end
	K.pop(rays, 0.7, 0.5)
	local big = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(120, 120), BackgroundTransparency = 1, Text = f.ic, TextSize = 88, ZIndex = 87, TextTransparency = 1 }, ov)
	task.delay(0.6, function()
		if big.Parent then
			big.TextTransparency = 0
			K.tween(big, 0.4, { Position = UDim2.fromScale(0.5, 0.36), Rotation = 20 }, Enum.EasingStyle.Back)
			sound(f.r >= 3 and "fanfare" or "good")
		end
	end)
	local card = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromOffset(460, 128), BackgroundColor3 = Color3.fromHex("#0f1a2e"), BackgroundTransparency = 0.05, ZIndex = 88 }, ov)
	K.corner(card, 12)
	K.stroke(card, col, 2.5, 0)
	local tag = res.new and "✨ ESPÉCIE NOVA!" or (res.record and "🏅 RECORDE DE PESO!" or rar.name)
	K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 6), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = col, Text = tag, ZIndex = 89 }, card)
	K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 24), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 30, TextColor3 = K.C.paper, Text = string.format("%s · %s", f.name, kgText(res.kg)), ZIndex = 89 }, card)
	K.new("TextLabel", { Position = UDim2.new(0, 12, 0, 60), Size = UDim2.new(1, -24, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.gold, Text = K.rewardText(res.rew or {}), ZIndex = 89 }, card)
	K.new("TextLabel", { Position = UDim2.new(0, 12, 0, 82), Size = UDim2.new(1, -24, 0, 40), BackgroundTransparency = 1, Font = Enum.Font.Merriweather, TextSize = 13, TextWrapped = true, TextColor3 = K.C.khaki, Text = f.fact, ZIndex = 89 }, card)
	card.Visible = false
	task.delay(0.8, function()
		if card.Parent then
			card.Visible = true
			K.pop(card, 0.7, 0.3)
		end
	end)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextColor3 = K.C.paper, Text = "Toque para guardar no balde", ZIndex = 89 }, ov)
	local closing = false
	local function close()
		if closing then
			return
		end
		closing = true
		K.tween(ov, 0.2, { BackgroundTransparency = 1 })
		task.delay(0.2, function()
			ov:Destroy()
		end)
	end
	ov.MouseButton1Click:Connect(close)
	task.delay(7, close)
end
M.catchReveal = catchReveal

local function cast(i: number, paid: boolean)
	sound("tab")
	local ok, res = Panels.act("fishCast", { spot = i, paid = paid })
	if ok and type(res) == "table" and res.id then
		catchReveal(res)
	end
end

local function spotCard(parent: Instance, s, i: number, spot, d)
	local FI = G.Fishing
	local open = G.castle(s) >= spot.hq
	local card = K.frame(parent, { LayoutOrder = i, Size = UDim2.new(1 / #FI.SPOTS, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(card, 12)
	local c = SPOT_COL[i]
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(open and c[1] or "#4a4f58"), Color3.fromHex(open and c[2] or "#22262c")) }, card)
	K.stroke(card, K.C.gold, 1.5, 0.15)
	K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 4), Size = UDim2.fromOffset(52, 52), BackgroundTransparency = 1, Text = spot.ic, TextSize = 38 }, card)
	K.new("TextLabel", { Position = UDim2.new(0, 62, 0, 8), Size = UDim2.new(1, -68, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 20, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = spot.name,
		TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.4 }, card)
	-- quantas espécies do ponto você já pegou
	local tot, have = 0, 0
	for id in spot.fish do
		tot += 1
		if d.caught[id] then
			have += 1
		end
	end
	K.new("TextLabel", { Position = UDim2.new(0, 62, 0, 32), Size = UDim2.new(1, -68, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format("%d/%d espécies", have, tot) }, card)
	local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 60), Size = UDim2.new(1, -20, 1, -66), BackgroundTransparency = 1 })
	K.list(inner, 6)
	if not open then
		K.label(inner, "🔒 Libera no QG " .. spot.hq, 15, { TextColor3 = K.C.khaki })
		return
	end
	local b = K.button(inner, "🎣 Pescar", "gold", function()
		cast(i, false)
	end, { Size = UDim2.new(1, 0, 0, 40) })
	K.tag("btn:fish-" .. i, b)
	if d.bait <= 0 then
		K.disable(b, "Sem isca")
	else
		K.glow(b)
	end
	local pb = K.button(inner, string.format("🪱 Isca extra · %d 💎", FI.BAIT_GEMS), "gem", function()
		cast(i, true)
	end, { Size = UDim2.new(1, 0, 0, 34), TextSize = 14 })
	K.tag("btn:fish-paid-" .. i, pb)
	if d.paid >= FI.PAID_DAY then
		K.disable(pb, "Extras de hoje usadas")
	elseif s.gems < FI.BAIT_GEMS then
		K.disable(pb, string.format("🪱 %d 💎", FI.BAIT_GEMS))
	end
end

function M.panel(c, s)
	local FI = G.Fishing
	local d = G.fishState(s)
	local nxt = G.fishNext(s)
	local status = string.format("🪱 <b>%d/%d</b> iscas no balde", d.bait, FI.BAIT_MAX) .. (nxt > 0 and (" · próxima em " .. U.fmtTime(nxt)) or " · balde cheio")
	SP.banner(c, "🎣", "Pescaria do Porto", status, "#2f78a8", "#123a5e")
	if G.castle(s) < FI.HQ then
		K.label(c, "🔒 A Pescaria do Porto libera no QG " .. FI.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	-- pontos de pesca
	local spots = K.frame(c, { Size = UDim2.new(1, 0, 0, 152), BackgroundTransparency = 1 })
	K.list(spots, 10, true, Enum.HorizontalAlignment.Center)
	for i, spot in FI.SPOTS do
		spotCard(spots, s, i, spot, d)
	end
	K.label(c, string.format("Uma isca grátis a cada %d min (o balde guarda %d). Iscas extras: até %d por dia. Paga ou grátis, o sorteio é o mesmo.", FI.BAIT_EVERY // 60, FI.BAIT_MAX, FI.PAID_DAY), 13, { TextColor3 = K.C.dim })
	-- coleção
	local kinds = G.fishKinds(s)
	K.label(c, string.format("<b>🐟 Coleção</b> · %d/%d espécies · %d pescados", kinds, #FI.FISH, d.total), 17, { TextColor3 = K.C.gold })
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.fromOffset(112, 104), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, grid)
	for i, f in FI.FISH do
		local n = d.caught[f.id]
		local rar = FI.RAR[f.r]
		local cell = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = Color3.fromHex(n and "#1c2c44" or "#151a22") }, grid)
		K.corner(cell, 10)
		K.stroke(cell, Color3.fromHex(rar.col), n and 2 or 1, n and 0.1 or 0.6)
		local disc = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = Color3.fromHex(n and "#e8f2fa" or "#2a313c") }, cell)
		K.round(disc)
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = n and f.ic or "❔", TextSize = 32, TextTransparency = n and 0 or 0.3 }, disc)
		K.new("TextLabel", { Position = UDim2.new(0, 2, 0, 58), Size = UDim2.new(1, -4, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = n and K.C.paper or K.C.dim, TextTruncate = Enum.TextTruncate.AtEnd, Text = n and f.name or "???" }, cell)
		K.new("TextLabel", { Position = UDim2.new(0, 2, 0, 78), Size = UDim2.new(1, -4, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextColor3 = Color3.fromHex(rar.col),
			Text = n and string.format("×%d · %s", n, kgText(d.best[f.id] or 0)) or rar.name }, cell)
	end
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in FI.TROPHIES do
		local got = d.got[tostring(i)] == true
		local ready = not got and kinds >= t.n
		local card = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #FI.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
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
			Text = string.format("%d espécies", t.n) }, card)
		local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local ob = K.button(inner, "Pegar", "green", function()
				SP.claim("fishTrophy", { i = i })
			end)
			K.tag("btn:fish-trophy-" .. i, ob)
			K.glow(ob)
		else
			K.bar(inner, kinds / t.n, Color3.fromHex("#5aa8ff"), 10)
		end
	end
	-- chances de cada ponto (sempre à mostra)
	for i, spot in FI.SPOTS do
		local box = K.card(c, Color3.fromHex("#1c2a3a"))
		K.stroke(box, K.C.gold, 1.2, 0.4)
		K.label(box, string.format("<b>🎲 Chances: %s %s</b>  ·  sorteio no servidor", spot.ic, spot.name), 15)
		local odds = G.fishOdds(i)
		local list = G.Fishing.table(spot)
		local og = K.frame(box, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		K.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 0, 26), CellPadding = UDim2.fromOffset(8, 4), SortOrder = Enum.SortOrder.LayoutOrder }, og)
		for k, row in list do
			local f = row.f
			local chip = K.new("TextLabel", { LayoutOrder = k, BackgroundColor3 = Color3.fromHex("#141e2a"), Font = K.BODY, TextSize = 13, TextColor3 = K.C.paper, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
				Text = '<font color="#e9b949"><b>' .. SP.pct(odds[k]) .. "</b></font>  " .. f.ic .. " " .. f.name }, og)
			K.corner(chip, 6)
			K.pad(chip, 8, 0)
			K.stroke(chip, Color3.fromHex(FI.RAR[f.r].col), 1.2, 0.3)
		end
	end
	K.label(c, "O peso de cada peixe também é sorteado: quase sempre perto do mínimo, de vez em quando um peixão.", 13, { TextColor3 = K.C.dim })
end

function M.open()
	Panels.open("fishing", "Pescaria do Porto", M.panel)
end

return M
