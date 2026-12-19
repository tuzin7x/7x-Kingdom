-- 7x Kingdom — Visão do Reino: mapa de pergaminho com a sua base, a Capital, os quatro Fortes,
-- o chefão do dia e as bases vizinhas. Tocar num ponto fecha o mapa e leva a câmera até lá.
-- Só desenha o que o estado já trouxe do servidor; não decide nada.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local G = require(Shared:WaitForChild("Game"))
local TweenService = game:GetService("TweenService")
local K = require(script.Parent:WaitForChild("Kit"))

local M = {}

local INK = Color3.fromHex("#4a3216")
local PAPER_HI = Color3.fromHex("#e8d3a4")
local PAPER_LO = Color3.fromHex("#c9ac72")
local EDGE = Color3.fromHex("#6b4a22")

-- rosa dos ventos: oito pontas finas e um anel
local function compass(parent: Instance, x: number, y: number, r: number)
	local c = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, x, 0, y), Size = UDim2.fromOffset(r * 2, r * 2), BackgroundTransparency = 1, ZIndex = 132 }, parent)
	for i = 0, 7 do
		local long = i % 2 == 0
		K.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(long and 4 or 3, long and r * 2 or r * 1.3),
			Rotation = i * 45, BackgroundColor3 = INK, BackgroundTransparency = long and 0.55 or 0.7, BorderSizePixel = 0, ZIndex = 132,
		}, c)
	end
	local ring = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(r * 0.9, r * 0.9), BackgroundTransparency = 1, ZIndex = 132 }, c)
	K.round(ring)
	K.stroke(ring, INK, 2, 0.5)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(20, 16), BackgroundTransparency = 1, Text = "N", Font = K.HEAD, TextSize = 16, TextColor3 = INK, TextTransparency = 0.3, ZIndex = 132 }, c)
end

-- um marcador: ícone grande, nome embaixo e, se tiver, bandeirinha azul de nível
local function marker(map: Frame, px: number, py: number, icon: string, size: number, name: string?, lvl: number?, flag: Color3?, onTap: () -> ())
	local b = K.new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(px, py), Size = UDim2.fromOffset(size + 12, size + 12),
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 134,
	}, map)
	-- sombra no papel
	local sh = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, size * 0.38), Size = UDim2.fromOffset(size * 0.9, size * 0.28), BackgroundColor3 = INK, BackgroundTransparency = 0.75, ZIndex = 134 }, b)
	K.round(sh)
	K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = icon, TextSize = size, Font = K.BOLD, TextColor3 = Color3.new(1, 1, 1), ZIndex = 135 }, b)
	if flag then
		local f = K.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, size * 0.15, 0.5, -size * 0.3), Size = UDim2.fromOffset(12, 8), BackgroundColor3 = flag, BorderSizePixel = 0, ZIndex = 136 }, b)
		K.new("Frame", { AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(-2, 0), Size = UDim2.fromOffset(2, 16), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 136 }, f)
	end
	if name then
		K.new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(150, 18), BackgroundTransparency = 1,
			Text = name, Font = K.HEAD, TextSize = 15, TextColor3 = Color3.fromHex("#fff6dc"), TextStrokeColor3 = INK, TextStrokeTransparency = 0.1, ZIndex = 136,
		}, b)
	end
	if lvl then
		local t = K.new("TextLabel", {
			AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(1, -10, 0.5, 2), Size = UDim2.fromOffset(24, 16), Rotation = -8,
			BackgroundColor3 = Color3.new(1, 1, 1), Text = tostring(lvl), Font = K.HEAD, TextSize = 12, TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0.4, ZIndex = 137,
		}, b)
		K.corner(t, 3)
		K.stroke(t, Color3.fromHex("#0d2244"), 1.2, 0)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#3f8ee0"), Color3.fromHex("#1d4f9a")) }, t)
	end
	b.Activated:Connect(function()
		if K.onPress then
			K.onPress(b)
		end
		onTap()
	end)
	-- respira de leve
	local sc = K.new("UIScale", { Scale = 1 }, b)
	TweenService:Create(sc, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.06 }):Play()
	return b
end

-- cor da bandeira de quem manda no Forte
local function owner(s, o): (Color3, string)
	if o.owner == "you" then
		return Color3.fromHex("#e9b949"), "Seu"
	end
	local kf = s.kforts
	if kf and o.fid and kf[o.fid] and kf[o.fid] == s.alliance then
		return Color3.fromHex("#4a8fe0"), "Aliança"
	end
	return Color3.fromHex("#c8322b"), "Inimigo"
end

function M.open(root: Instance, s, onGo: (number, number) -> ())
	if not s or not s.world or not s.world.objs then
		return nil
	end
	local old = root:FindFirstChild("Overview")
	if old then
		old:Destroy()
	end
	local ov = K.new("TextButton", { Name = "Overview", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#0b0d08"), BackgroundTransparency = 0.35, Text = "", AutoButtonColor = false, ZIndex = 130 }, root)
	local function close()
		K.tween(ov, 0.2, { BackgroundTransparency = 1 })
		task.delay(0.2, function()
			ov:Destroy()
		end)
	end
	ov.Activated:Connect(close)

	-- pergaminho
	local paper = K.new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.94), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = false, ZIndex = 131 }, ov)
	K.new("UIAspectRatioConstraint", { AspectRatio = 1.15, DominantAxis = Enum.DominantAxis.Height }, paper)
	K.corner(paper, 6)
	K.stroke(paper, EDGE, 5, 0)
	K.new("UIGradient", { Rotation = 35, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, PAPER_LO), ColorSequenceKeypoint.new(0.3, PAPER_HI), ColorSequenceKeypoint.new(0.7, PAPER_HI), ColorSequenceKeypoint.new(1, PAPER_LO),
	}) }, paper)
	-- moldura interna e manchas do papel velho
	local inner = K.new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16), BackgroundTransparency = 1, ZIndex = 131 }, paper)
	K.corner(inner, 4)
	K.stroke(inner, EDGE, 1.5, 0.45)
	-- manchas em posições fixas (sem sorteio: o mapa é sempre igual)
	local BLOTS = { { 0.18, 0.3, 90 }, { 0.72, 0.22, 120 }, { 0.4, 0.62, 130 }, { 0.85, 0.7, 80 }, { 0.12, 0.82, 110 }, { 0.55, 0.88, 70 }, { 0.3, 0.12, 60 }, { 0.62, 0.45, 100 }, { 0.9, 0.4, 60 } }
	for _, bl in BLOTS do
		local sz = bl[3]
		local blot = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(bl[1], bl[2]), Size = UDim2.fromOffset(sz, sz * 0.7), BackgroundColor3 = Color3.fromHex("#a88550"), BackgroundTransparency = 0.86, ZIndex = 131 }, paper)
		K.round(blot)
	end
	-- linhas de rumo cruzando a rosa dos ventos (giram em volta do próprio centro)
	for i = 0, 5 do
		K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -60, 0, 72), Size = UDim2.new(2.6, 0, 0, 1), Rotation = 8 + i * 30, BackgroundColor3 = INK, BackgroundTransparency = 0.86, BorderSizePixel = 0, ZIndex = 131 }, paper)
	end
	paper.ClipsDescendants = true
	compass(paper, -60, 72, 42)

	K.new("TextLabel", { Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "Visão do Reino", Font = K.HEAD, TextSize = 26, TextColor3 = Color3.fromHex("#fff6dc"), TextStrokeColor3 = INK, TextStrokeTransparency = 0, ZIndex = 133 }, paper)

	-- área útil do mapa (o mapa todo, D.MAP × D.MAP casas)
	local map = K.new("Frame", { Position = UDim2.new(0.08, 0, 0, 48), Size = UDim2.new(0.84, 0, 1, -92), BackgroundTransparency = 1, ZIndex = 133 }, paper)
	-- enquadra só a região que importa (base, Fortes, Capital, chefão) com uma folga
	local n = Data.MAP
	local h0 = s.world.home
	local x0, y0, x1, y1 = h0.x, h0.y, h0.x, h0.y
	for _, o in s.world.objs do
		if o.k == "fort" or o.k == "boss" then
			x0, y0, x1, y1 = math.min(x0, o.x), math.min(y0, o.y), math.max(x1, o.x), math.max(y1, o.y)
		end
	end
	local span = math.max(x1 - x0, y1 - y0) + 10
	local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
	x0 = math.clamp(cx - span / 2, 0, math.max(0, n - span))
	y0 = math.clamp(cy - span / 2, 0, math.max(0, n - span))
	local function go(x: number, y: number)
		close()
		onGo(x, y)
	end
	local function inside(x: number, y: number): boolean
		return x >= x0 and y >= y0 and x <= x0 + span and y <= y0 + span
	end
	-- posição no papel; empurra para o lado quem cairia em cima de um ponto já desenhado
	local placed: { { number } } = {}
	local function pos(x: number, y: number): (number, number)
		local px = math.clamp((x + 0.5 - x0) / span, 0.05, 0.95)
		local py = math.clamp((y + 0.5 - y0) / span, 0.05, 0.95)
		for _ = 1, 6 do
			local moved = false
			for _, q in placed do
				local dx, dy = px - q[1], py - q[2]
				if math.abs(dx) < 0.12 and math.abs(dy) < 0.18 then
					local sx = dx >= 0 and 1 or -1
					px = math.clamp(q[1] + sx * 0.13, 0.05, 0.95)
					if math.abs(px - q[1]) < 0.12 then
						px = math.clamp(q[1] - sx * 0.13, 0.05, 0.95)
					end
					moved = true
				end
			end
			if not moved then
				break
			end
		end
		table.insert(placed, { px, py })
		return px, py
	end

	-- a sua base por cima de tudo
	local h = s.world.home
	local hx, hy = pos(h.x, h.y)
	local hm = marker(map, hx, hy, "🏯", 40, "Sua Base", G.lvl(s, "hq"), Color3.fromHex("#e9b949"), function()
		go(h.x, h.y)
	end)
	K.tag("btn:ov-home", hm)
	-- Fortes e Capital antes do resto, para ficarem no lugar certo
	local objs = table.clone(s.world.objs)
	table.sort(objs, function(p, q)
		return (p.k == "fort" and 0 or 1) < (q.k == "fort" and 0 or 1)
	end)
	for _, o in objs do
		local x, y = o.x, o.y
		if o.k == "fort" then
			local px, py = pos(x, y)
			local fo
			for _, f in Data.FORTS do
				if f.id == o.fid then
					fo = f
				end
			end
			local col = owner(s, o)
			local m = marker(map, px, py, o.capital and "🏛️" or "🏰", o.capital and 40 or 30, fo and fo.name or "Forte", o.lvl, col, function()
				go(x, y)
			end)
			K.tag("btn:ov-" .. tostring(o.fid), m)
		elseif o.k == "boss" then
			local px, py = pos(x, y)
			marker(map, px, py, "💀", 22, "Chefão", o.lvl, nil, function()
				go(x, y)
			end)
		elseif (o.k == "ai" or o.k == "pl") and inside(x, y) then
			local px, py = math.clamp((x + 0.5 - x0) / span, 0.03, 0.97), math.clamp((y + 0.5 - y0) / span, 0.03, 0.97)
			local ally = o.k == "pl" and o.tag ~= "" and o.tag == (s.alliance or "")
			local d = K.new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(px, py), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = ally and Color3.fromHex("#4a8fe0") or Color3.fromHex("#9a3a2a"), Text = "", AutoButtonColor = false, ZIndex = 134 }, map)
			K.round(d)
			K.stroke(d, INK, 1, 0.2)
			d.Activated:Connect(function()
				go(x, y)
			end)
		end
	end

	-- legenda (um rótulo por item, para a tradução achar cada palavra)
	local leg = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -40, 0, 16), BackgroundTransparency = 1, ZIndex = 133 }, paper)
	local ll = K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, leg)
	ll.Name = "Lista"
	local order = 0
	local function item(col: string?, txt: string)
		order += 1
		if col then
			local sq = K.new("Frame", { Size = UDim2.fromOffset(10, 10), BackgroundColor3 = Color3.fromHex(col), BorderSizePixel = 0, LayoutOrder = order, ZIndex = 133 }, leg)
			K.stroke(sq, INK, 1, 0.3)
			order += 1
		end
		K.new("TextLabel", { Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = txt, Font = K.BOLD, TextSize = 12, TextColor3 = INK, LayoutOrder = order, ZIndex = 133 }, leg)
	end
	item("#e9b949", "Seu")
	item("#4a8fe0", "Aliança")
	item("#c8322b", "Inimigo")
	item(nil, "  ·  Toque para ir até lá")

	-- fechar
	local x = K.new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(40, 40), Rotation = 45, BackgroundColor3 = Color3.fromHex("#c0504a"), Text = "", ZIndex = 140 }, ov)
	K.corner(x, 6)
	K.stroke(x, Color3.fromHex("#ffd9a0"), 2, 0)
	K.new("TextLabel", { Size = UDim2.fromScale(1, 1), Rotation = -45, BackgroundTransparency = 1, Text = "✕", Font = K.HEAD, TextSize = 24, TextColor3 = Color3.fromHex("#ffe7b0"), ZIndex = 141 }, x)
	K.tag("btn:ovClose", x)
	x.Activated:Connect(close)

	local sc = K.new("UIScale", { Scale = 0.85 }, paper)
	K.tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	return ov
end

return M
