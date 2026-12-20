-- 7x Kingdom — Loja (Robux): Diamantes, Ofertas do QG, VIP 0–15, Campanha do Deserto (Lawrence),
-- Comandantes Exclusivos (Premium.luau) e Pacotes com limite diário (chances dos baús à mostra)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local Products = require(Shared:WaitForChild("Products"))
local K = require(script.Parent:WaitForChild("Kit"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local Fx = require(script.Parent:WaitForChild("Fx"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))

local S = {}

local function pct(x: number): string
	local v = math.floor(x * 1000 + 0.5) / 10
	return (string.gsub(tostring(v), "%.", ","))
end

-- preço sempre por extenso (10.000 Robux, nunca "10,0K")
local function price(p): string
	local n = math.floor(p.robux)
	local t = tostring(n)
	if n >= 1000 then
		t = string.sub(t, 1, #t - 3) .. "." .. string.sub(t, -3)
	end
	return t .. " Robux"
end

local function testBanner(c, s)
	local unconfigured = false
	for _, p in Products.list do
		if Products.idFor(p.key) == 0 then
			unconfigured = true
			break
		end
	end
	if unconfigured and s.studio then
		K.label(c, "🧪 MODO DE TESTE (Studio): os produtos ainda não têm ID. As compras são simuladas e nada é cobrado.", 13, { TextColor3 = K.C.gold })
	end
end

-- valor do pacote comparado a comprar Diamantes avulsos (100 💎 por 80 Robux)
local GEMS_PER_ROBUX = 100 / 80
local function valuePct(p): number?
	if not p.give or p.robux <= 0 then
		return nil
	end
	local v = K.gemValue(p.give) / (p.robux * GEMS_PER_ROBUX) * 100
	if v < 150 then
		return nil
	end
	return math.floor(v / 50 + 0.5) * 50
end

-- ---------- arte dos pacotes de Diamantes (só Frames e degradês) ----------
-- cresce do saquinho às joias da coroa: mais peças, mais brilho e raios girando nos maiores
local TweenService = game:GetService("TweenService")
local WHITE = Color3.new(1, 1, 1)
local function seq(...: string): ColorSequence
	local t = { ... }
	local kp = {}
	for i, h in t do
		table.insert(kp, ColorSequenceKeypoint.new((i - 1) / math.max(1, #t - 1), Color3.fromHex(h)))
	end
	return ColorSequence.new(kp)
end
-- peça posicionada a partir do centro de baixo da área da arte
local function piece(parent: Instance, x: number, y: number, w: number, h: number, z: number, cols: { string }, props: { [string]: any }?): Frame
	local f = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, x, 1, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z }, parent)
	K.new("UIGradient", { Rotation = 90, Color = seq(table.unpack(cols)) }, f)
	if props then
		K.set(f, props)
	end
	return f
end
local function edge(o: Instance, hex: string, th: number?, tr: number?)
	K.new("UIStroke", { Color = Color3.fromHex(hex), Thickness = th or 1.2, Transparency = tr or 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
-- diamante: losango com degradê ciano, faceta clara e contorno azul-escuro
local function gem(parent: Instance, x: number, y: number, sz: number, z: number, tint: string?)
	local g = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 1, y), Size = UDim2.fromOffset(sz, sz), Rotation = 45, BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z }, parent)
	K.new("UIGradient", { Rotation = 45, Color = seq("#ffffff", tint or "#8fe6ff", "#2284c8") }, g)
	edge(g, "#0b3f6a", 1, 0.15)
	K.new("Frame", { Position = UDim2.fromScale(0.14, 0.14), Size = UDim2.fromScale(0.36, 0.36), BackgroundColor3 = WHITE, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = z }, g)
	return g
end
local function coin(parent: Instance, x: number, y: number, sz: number, z: number)
	local c = piece(parent, x, y, sz, sz, z, { "#fff1b8", "#f2c14e", "#a8701a" })
	K.round(c)
	edge(c, "#6a420c", 1, 0.2)
end
-- auréola: discos claros sobrepostos (parece luz radial)
local function halo(parent: Instance, w: number, hex: string, strong: number)
	for i, k in { 1, 0.66 } do
		local d = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.55, 0), Size = UDim2.fromOffset(w * k, w * k * 0.82), BackgroundColor3 = Color3.fromHex(hex), BackgroundTransparency = 1 - strong * (0.22 + i * 0.12), BorderSizePixel = 0, ZIndex = 1 }, parent)
		K.round(d)
	end
end
-- raios de luz girando devagar (só nos pacotes grandes)
local function rays(parent: Instance, len: number, hex: string, speed: number)
	local r = K.new("Frame", { Name = "Raios", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.55, 0), Size = UDim2.fromOffset(len, len), BackgroundTransparency = 1, ZIndex = 1 }, parent)
	for i = 0, 3 do
		local b = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 7), Rotation = i * 45, BackgroundColor3 = Color3.fromHex(hex), BorderSizePixel = 0, ZIndex = 1 }, r)
		K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) }) }, b)
	end
	TweenService:Create(r, TweenInfo.new(speed, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()
end
-- caixa com tampa aberta (estojo, porta-joias e baú): corpo, tampa inclinada atrás, friso dourado e fecho
local function box(a: Instance, w: number, h: number, body: { string }, lidH: number, trim: boolean, round: boolean)
	local lid = piece(a, -2, -h - 4, w, lidH, 2, { body[1], body[#body] }, { Rotation = -10 })
	K.corner(lid, round and 10 or 3)
	edge(lid, "#2a1406", 1.2)
	local inner = piece(a, 0, -h + 5, w - 6, 10, 3, { "#6a1020", "#2a0610" })
	K.corner(inner, 3)
	local b = piece(a, 0, -6, w, h, 5, body)
	K.corner(b, 4)
	edge(b, "#2a1406", 1.4)
	if trim then
		piece(a, 0, -6 - h + 6, w, 4, 6, { "#fff1b8", "#d9a334", "#8a5a14" })
		piece(a, -w * 0.3, -6, 5, h, 6, { "#fff1b8", "#d9a334", "#8a5a14" })
		piece(a, w * 0.3, -6, 5, h, 6, { "#fff1b8", "#d9a334", "#8a5a14" })
	end
	local lock = piece(a, 0, -6 - h * 0.25, 10, 12, 7, { "#fff1b8", "#e2ad3e", "#8a5a14" })
	K.corner(lock, 3)
	edge(lock, "#5a3608", 1, 0.2)
	return b
end
local GEM_ART: { (Instance) -> () } = {
	-- 1. saquinho de couro amarrado com um diamante espiando
	function(a)
		halo(a, 70, "#7fd6ff", 0.6)
		local bag = piece(a, 0, -6, 46, 40, 3, { "#d9a066", "#a8692e", "#5e3612" })
		K.new("UICorner", { CornerRadius = UDim.new(0.48, 0) }, bag)
		edge(bag, "#3a1e06", 1.4)
		piece(a, 0, -42, 20, 10, 2, { "#c08a4a", "#6a4218" }, { Rotation = 0 })
		local tie = piece(a, 0, -40, 26, 5, 4, { "#fff1b8", "#e2ad3e", "#8a5a14" })
		K.corner(tie, 2)
		gem(a, 0, -52, 14, 2)
		gem(a, 20, -10, 11, 5)
	end,
	-- 2. estojo vermelho aberto com três diamantes
	function(a)
		halo(a, 80, "#7fd6ff", 0.7)
		box(a, 56, 28, { "#c24a3c", "#8a2420", "#4a0e0c" }, 14, false, false)
		gem(a, -14, -36, 12, 4)
		gem(a, 0, -40, 15, 4)
		gem(a, 14, -36, 12, 4)
	end,
	-- 3. porta-joias roxo com frisos dourados
	function(a)
		halo(a, 90, "#b98cff", 0.8)
		box(a, 64, 32, { "#9a5ac8", "#5e2e8a", "#2a1040" }, 16, true, false)
		gem(a, -20, -41, 12, 4, "#d6b8ff")
		gem(a, -7, -46, 15, 4)
		gem(a, 8, -45, 14, 4)
		gem(a, 21, -40, 12, 4, "#d6b8ff")
		coin(a, 30, -4, 12, 8)
	end,
	-- 4. cofre de aço com disco dourado e diamantes saindo
	function(a)
		halo(a, 100, "#9fe6ff", 0.85)
		rays(a, 110, "#bff0ff", 22)
		local safe = piece(a, 0, -6, 60, 54, 3, { "#e2e8ef", "#9aa6b4", "#4e5a6a" })
		K.corner(safe, 6)
		edge(safe, "#1e2632", 1.6)
		local door = piece(a, 0, -12, 48, 42, 4, { "#b8c2ce", "#6a7686", "#3a4452" })
		K.corner(door, 4)
		edge(door, "#232c38", 1, 0.3)
		local dial = piece(a, 0, -21, 22, 22, 5, { "#fff1b8", "#e2ad3e", "#8a5a14" })
		K.round(dial)
		edge(dial, "#4a2c08", 1.2)
		local hub = piece(a, 0, -27, 10, 10, 6, { "#3a4452", "#14181e" })
		K.round(hub)
		piece(a, 18, -26, 4, 16, 5, { "#fff1b8", "#b9801f" })
		gem(a, -34, -8, 13, 6)
		gem(a, -26, -4, 10, 6)
		gem(a, 33, -8, 14, 6)
		gem(a, 0, -64, 14, 6)
		coin(a, 24, -2, 11, 7)
	end,
	-- 5. baú do tesouro com monte de diamantes e moedas
	function(a)
		halo(a, 110, "#ffd76a", 0.9)
		rays(a, 124, "#ffe9a8", 18)
		local mound = piece(a, 0, -30, 64, 26, 4, { "#d8f6ff", "#6cc8f0", "#1f6aa0" })
		K.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, mound)
		box(a, 74, 34, { "#b8742e", "#7a4618", "#3e200a" }, 20, true, true)
		gem(a, -20, -50, 13, 6)
		gem(a, -4, -56, 16, 6)
		gem(a, 13, -52, 14, 6)
		gem(a, 26, -46, 11, 6, "#d6b8ff")
		coin(a, -40, -4, 13, 8)
		coin(a, -30, -2, 11, 8)
		coin(a, 40, -3, 12, 8)
	end,
	-- 6. joias da coroa: montanha de diamantes com coroa no topo
	function(a)
		halo(a, 124, "#ffd76a", 1)
		rays(a, 140, "#fff1c0", 14)
		local mound = piece(a, 0, -4, 108, 40, 3, { "#e8fbff", "#7fd6ff", "#1f6aa0" })
		K.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, mound)
		edge(mound, "#0b3f6a", 1.2, 0.3)
		for i, p in { { -40, -10, 13 }, { -24, -20, 15 }, { 24, -20, 15 }, { 40, -10, 13 }, { -10, -12, 12 }, { 12, -10, 12 } } do
			gem(a, p[1], p[2], p[3], 4, i % 3 == 0 and "#d6b8ff" or nil)
		end
		coin(a, -50, -2, 12, 6)
		coin(a, 50, -2, 12, 6)
		-- coroa: base dourada, três pontas em losango e pedras coloridas
		for _, px in { -14, 0, 14 } do
			local tip = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, px, 1, px == 0 and -58 or -54), Size = UDim2.fromOffset(14, 14), Rotation = 45, BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 5 }, a)
			K.new("UIGradient", { Rotation = 90, Color = seq("#fff1b8", "#e2ad3e", "#8a5a14") }, tip)
			edge(tip, "#5a3608", 1, 0.2)
		end
		local band = piece(a, 0, -30, 46, 18, 6, { "#fff1b8", "#f2c14e", "#b9801f", "#7a4c10" })
		K.corner(band, 3)
		edge(band, "#5a3608", 1.2)
		for i, px in { -13, 0, 13 } do
			local st = piece(a, px, -35, 8, 8, 7, i == 2 and { "#ff8a7a", "#b3261e" } or { "#8fe6ff", "#2a5fc8" })
			K.round(st)
		end
	end,
}
-- estilo do cartão por faixa de tamanho: azul → roxo → ouro (metal da moldura: prata, ouro, ouro em brasa)
local GEM_TIER = {
	{ top = "#3d6c9c", bot = "#101a30", edge = "#7fd6ff", band = "#2a5a8e", metal = 1 },
	{ top = "#3a72a8", bot = "#10203a", edge = "#7fd6ff", band = "#2a6aa8", metal = 1 },
	{ top = "#6a52b8", bot = "#170f3a", edge = "#c4a2ff", band = "#5a3ea6", metal = 2 },
	{ top = "#5266b4", bot = "#12163a", edge = "#b8ccff", band = "#3e4ea0", metal = 2 },
	{ top = "#9a6420", bot = "#2a1406", edge = "#f2c14e", band = "#8a4e14", metal = 3 },
	{ top = "#a8701e", bot = "#2e1406", edge = "#ffd76a", band = "#9a5a12", metal = 3 },
}
-- faixa de canto (MELHOR VALOR, MAIOR PACOTE...)
local function cornerTag(cell: Instance, text: string, right: boolean, col: string, y: number?)
	local rib = K.new("TextLabel", { AnchorPoint = Vector2.new(right and 1 or 0, 0), Position = UDim2.new(right and 1 or 0, right and 7 or -7, 0, y or -18), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Rotation = right and 6 or -6,
		BackgroundColor3 = WHITE, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, Text = text, ZIndex = 12, TextStrokeColor3 = Color3.fromHex("#2a0806"), TextStrokeTransparency = 0.3 }, cell)
	local c = Color3.fromHex(col)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(c:Lerp(WHITE, 0.25), c:Lerp(Color3.new(0, 0, 0), 0.3)) }, rib)
	K.corner(rib, 6)
	K.pad(rib, 8, 0)
	edge(rib, "#ffd76a", 1.6, 0)
	return rib
end
-- cabeçalho colorido no alto de um cartão de cantos redondos (faixa de destaque com o nome)
local function headBand(card: Instance, h: number, col: string, r: number): Frame
	local base = Color3.fromHex(col)
	local band = K.new("Frame", { Name = "Faixa", Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = base, BorderSizePixel = 0, ZIndex = 3 }, card)
	K.corner(band, r)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(base:Lerp(WHITE, 0.3), base:Lerp(Color3.new(0, 0, 0), 0.15)) }, band)
	-- metade de baixo sem canto (o canto redondo só em cima)
	local sq = K.new("Frame", { Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = base:Lerp(Color3.new(0, 0, 0), 0.1), BorderSizePixel = 0, ZIndex = 3 }, band)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(235, 235, 235), Color3.fromRGB(215, 215, 215)) }, sq)
	-- friso de ouro embaixo
	local line = K.new("Frame", { Name = "Friso", Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 3), BorderSizePixel = 0, ZIndex = 5 }, band)
	K.gold(line, 90)
	return band
end
local function gemCard(grid: Instance, s, i: number, g, bestI: number)
	local p = Products.byKey[g.key]
	local first = (s.bought[p.key] or 0) == 0
	local tier = GEM_TIER[i] or GEM_TIER[#GEM_TIER]
	local cell = K.frame(grid, { LayoutOrder = i, BackgroundTransparency = 1 })
	-- sombra embaixo do cartão
	local sh = K.new("Frame", { Position = UDim2.fromOffset(2, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0 }, cell)
	K.corner(sh, 14)
	-- moldura de metal (prata nos pequenos, ouro nos médios, ouro em brasa nos grandes)
	local frame = K.new("Frame", { Name = "Moldura", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 1 }, cell)
	Fx.metal(frame, tier.metal, 135)
	K.corner(frame, 14)
	edge(frame, "#140a02", 1, 0.3)
	local card = K.new("Frame", { Name = "Cartao", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2 }, cell)
	K.corner(card, 12)
	K.new("UIGradient", { Rotation = 90, Color = seq(tier.top, tier.bot) }, card)
	-- faixa de destaque com o nome
	local band = headBand(card, 26, tier.band, 12)
	K.new("TextLabel", { Position = UDim2.fromOffset(8, 1), Size = UDim2.new(1, -16, 1, -3), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 15, TextColor3 = Color3.fromHex("#fff4d6"), Text = g.name, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6, TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.2 }, band)
	-- arte no meio, com brilho atrás
	local art = K.new("Frame", { Name = "Arte", Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1, ZIndex = 2 }, card)
	local draw = GEM_ART[i] or GEM_ART[#GEM_ART]
	draw(art)
	if i >= 3 then
		local sp = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.55, 0), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, ZIndex = 8 }, art)
		Fx.sparkles(sp, 3 + math.floor(i / 2), 44 + i * 2, nil, 8)
	end
	-- quantidade grande (dobrada na 1ª compra) e bônus em relação ao pacote menor
	local amt = U.fmt(g.gems * (first and 2 or 1))
	K.new("TextLabel", { Position = UDim2.fromOffset(4, 93), Size = UDim2.new(1, -8, 0, 26), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 22, RichText = true, TextColor3 = K.C.paper, ZIndex = 6,
		Text = "💎 <b>" .. amt .. "</b>" .. (first and ' <font color="#ffd76a">(2×)</font>' or ""), TextStrokeColor3 = Color3.fromHex("#060a12"), TextStrokeTransparency = 0.1 }, card)
	local base = Products.GEMS[1]
	local bonus = math.floor((g.gems / g.robux) / (base.gems / base.robux) * 100 - 100 + 0.5)
	local pillRow = K.new("Frame", { Position = UDim2.fromOffset(0, 119), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, ZIndex = 6 }, card)
	K.list(pillRow, 0, true, Enum.HorizontalAlignment.Center)
	local pill = K.pill(pillRow, bonus > 0 and ("+" .. bonus .. "% de bônus") or "Pacote inicial", bonus > 0 and "#2f7a2a" or "#3a4a66", nil, { Size = UDim2.fromOffset(0, 19), ZIndex = 6 })
	for _, d in pill:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 7
		end
	end
	-- preço: botão verde grande com aro dourado
	local gb = K.priceButton(card, price(p), function()
		Net.buy(p.key)
		task.wait(0.3)
		Panels.refresh()
	end, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -16, 0, 40), AutomaticSize = Enum.AutomaticSize.None, TextSize = 19, ZIndex = 6 })
	K.tag("btn:gems-" .. i, gb)
	-- brilho passando no cartão (cada um no seu ritmo)
	K.shine(card, 3 + i * 0.45)
	if first then
		K.shine(gb, 2.4 + i * 0.3)
		K.seal(card, "DOBRO", 52, "#d0392f", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 26), Rotation = 12, ZIndex = 9 })
	end
	if i == bestI then
		cornerTag(cell, "★ MELHOR VALOR", false, "#2f8a3a")
	elseif i == #Products.GEMS then
		cornerTag(cell, "👑 MAIOR PACOTE", false, "#7a4ab0")
	elseif i == 1 then
		cornerTag(cell, "🌱 INICIANTE", false, "#2f6a9a")
	end
end

-- cartão de oferta: moldura de ouro, faixa vinho com o nome, selo estrelado do valor,
-- prêmios em medalhões e rodapé com pontos VIP e o botão de preço grande
local function productCard(c, s, p, extra: string?, locked: boolean?)
	local outer = K.frame(c, { Name = "Oferta", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE })
	Fx.metal(outer, locked and 1 or 2, 135)
	K.corner(outer, 14)
	K.pad(outer, 3, 3)
	K.list(outer, 0)
	edge(outer, "#140a02", 1, 0.3)
	local inner = K.frame(outer, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE })
	K.corner(inner, 12)
	K.new("UIGradient", { Rotation = 90, Color = locked and seq("#3a3f4c", "#161a24") or seq("#5a3c1c", "#2a1a0c", "#1c1208") }, inner)
	K.list(inner, 0)
	local head = K.frame(inner, { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 })
	local band = headBand(head, 34, locked and "#4a4f5e" or "#9a2a20", 12)
	band.ZIndex = 1
	K.new("TextLabel", { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -96, 1, -2), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = Color3.fromHex("#ffe08a"), Text = p.name, ZIndex = 6, TextStrokeColor3 = Color3.fromHex("#2a0806"), TextStrokeTransparency = 0.25 }, band)
	local val = valuePct(p)
	if val then
		K.seal(head, val .. "% de valor", 68, locked and "#6a6f7e" or "#d0392f", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, -12), ZIndex = 12 })
	end
	local body = K.frame(inner, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
	K.pad(body, 12, 10)
	K.list(body, 8)
	if p.give then
		K.rewardTiles(body, p.give, 62)
	end
	if extra then
		K.label(body, extra, 13, { TextColor3 = K.C.gold })
	end
	local bought = (s.bought[p.key] or 0) > 0 and p.kind ~= "gems"
	local err = G.canBuy(s, p.key)
	local row = K.frame(body, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46) })
	K.pill(row, "+" .. U.fmt(Products.vipPoints(p.robux)) .. " pontos VIP", "#4a3a12", "👑", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0) })
	local b = K.priceButton(row, bought and "Comprado ✔" or price(p), function()
		Net.buy(p.key)
		task.wait(0.3)
		Panels.refresh()
	end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(200, 44), AutomaticSize = Enum.AutomaticSize.None, TextSize = 19 })
	if err and not bought then
		-- texto do bloqueio é comprido: o botão cresce para caber
		b.AutomaticSize = Enum.AutomaticSize.X
		b.TextSize = 16
	end
	if bought then
		K.disable(b)
	elseif err then
		K.disable(b, "🔒 " .. err)
	else
		K.glow(b)
	end
	return outer
end

function S.shopPanel(c, s, st, tab: string?, focus: string?)
	st.tab = st.tab or tab or "gems"
	if st.focus == nil then
		st.focus = focus or false
	end
	-- abas num trilho escuro: a escolhida é dourada e maior; selo vermelho onde há algo para pegar
	local strip = K.frame(c, { Name = "Abas", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE, BackgroundTransparency = 0.2 })
	K.new("UIGradient", { Rotation = 90, Color = seq("#050a14", "#14223c") }, strip)
	K.corner(strip, 12)
	K.stroke(strip, Color3.fromHex("#e9b949"), 1.2, 0.55)
	K.pad(strip, 6, 3)
	local tl = K.list(strip, 7, true)
	tl.Wraps = true
	local ready = {
		pass = G.passReady(s) > 0 or G.cardReady(s),
		vip = G.vipLevel(s) >= 1 and s.vip.chestDay ~= G.dayNum(),
		hq = #G.activeHqOffers(s) > 0,
	}
	for _, t in { { "gems", "💎 Diamantes" }, { "pass", "🎖️ Passe" }, { "excl", "⭐ Exclusivos" }, { "packs", "📦 Pacotes" }, { "hq", "🎁 Ofertas do QG" }, { "vip", "👑 VIP" }, { "lawrence", "🏜️ Lawrence" } } do
		local on = st.tab == t[1]
		local b = K.button(strip, t[2], on and "gold" or "ghost", function()
			st.tab = t[1]
			Panels.refresh()
		end, { Size = UDim2.fromOffset(0, on and 32 or 30), TextSize = on and 16 or 15 })
		K.tag("btn:shoptab-" .. t[1], b)
		if on then
			K.shine(b, 3)
		end
		if ready[t[1]] and not on then
			K.alertDot(b, 15, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 16, 0, -6), Visible = true })
		end
	end
	testBanner(c, s)
	if st.tab == "gems" then
		-- vitrine: medalhão de Diamantes com brilho, texto e selo da 1ª compra em dobro
		local hero = K.frame(c, { Name = "Vitrine", Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = WHITE })
		K.new("UIGradient", { Rotation = 0, Color = seq("#2a5c9a", "#16305a", "#0e1a30") }, hero)
		K.corner(hero, 12)
		K.stroke(hero, Color3.fromHex("#7fd6ff"), 1.2, 0.45)
		local gl = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(34, 24), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1 }, hero)
		Fx.glow(gl, 84, Color3.fromHex("#9fe6ff"), 1, 0.75)
		local _, gcore = K.medallion(hero, 42, "#2a78c0", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(34, 24), ZIndex = 2 })
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "💎", TextSize = 19, ZIndex = 3 }, gcore)
		local anyFirst = false
		for _, g in Products.GEMS do
			if (s.bought[g.key] or 0) == 0 then
				anyFirst = true
			end
		end
		K.new("TextLabel", { Position = UDim2.fromOffset(64, 0), Size = UDim2.new(1, anyFirst and -150 or -76, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.C.khaki,
			Text = "Diamantes são a moeda premium do 7x Kingdom: acelerações, recrutamento e itens. A 1ª compra de cada pacote vale em DOBRO.", TextStrokeColor3 = Color3.fromHex("#060a12"), TextStrokeTransparency = 0.5 }, hero)
		if anyFirst then
			local sl = K.seal(hero, "1ª COMPRA EM DOBRO", 66, "#d0392f", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Rotation = 8 })
			K.beat(sl, 0.05)
		end
		local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		K.pad(grid, 8, 12)
		K.grid(grid, 182, 190, 12)
		-- melhor valor = mais Diamantes por Robux (calculado, não inventado)
		local bestI, bestR = 1, 0
		for i, g in Products.GEMS do
			if g.gems / g.robux > bestR then
				bestI, bestR = i, g.gems / g.robux
			end
		end
		for i, g in Products.GEMS do
			gemCard(grid, s, i, g, bestI)
		end
	elseif st.tab == "hq" then
		K.label(c, "A cada nível novo do Quartel-General aparece uma oferta especial por " .. Products.HQ_OFFER_HOURS .. " h. Cada uma só pode ser comprada uma vez.", 14, { TextColor3 = K.C.khaki })
		local offers = G.activeHqOffers(s)
		if #offers == 0 then
			K.label(c, "Nenhuma oferta ativa agora. Melhore o QG para liberar a próxima (QG " .. (G.castle(s) + 1) .. ").", 15)
		end
		for _, p in offers do
			productCard(c, s, p, "⏱ termina em " .. U.fmtTime(G.hqOfferLeft(s, p.lvl)))
		end
		local nxt = Products.byKey["hq_" .. (G.castle(s) + 1)]
		if nxt then
			K.h(c, "Próxima oferta (QG " .. nxt.lvl .. ")", 16)
			productCard(c, s, nxt, "🔒 Aparece quando o Quartel-General chegar ao nível " .. nxt.lvl, true)
		end
	elseif st.tab == "vip" then
		S.vipBlock(c, s)
		K.h(c, "Ofertas VIP (uma por nível, compra única)", 18)
		local v = G.vipLevel(s)
		for lvl = 1, 15 do
			local p = Products.byKey["vip_" .. lvl]
			if lvl <= v + 2 then
				productCard(c, s, p)
			end
		end
		if v + 2 < 15 then
			K.label(c, "Ofertas dos próximos níveis VIP aparecem conforme você avança.", 13, { TextColor3 = K.C.dim })
		end
	elseif st.tab == "lawrence" then
		S.lawrenceBlock(c, s)
	elseif st.tab == "excl" then
		S.exclBlock(c, s, st)
	elseif st.tab == "packs" then
		S.packsBlock(c, s, st)
	elseif st.tab == "pass" then
		S.cardBlock(c, s)
		S.fundBlock(c, s)
		S.passPanel(c, s, st)
	end
end

-- ---------- Cartão Mensal de Suprimentos ----------
function S.cardBlock(c, s)
	local p = Products.byKey.card_month
	local card = K.frame(c, { Size = UDim2.new(1, 0, 0, 112), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(card, 12)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#356a96"), Color3.fromHex("#13203a")) }, card)
	K.stroke(card, Color3.fromHex("#9fe6ff"), 2, 0.15)
	Fx.sweep(card, 3, 3.6)
	-- cartão desenhado
	local art = K.new("Frame", { Position = UDim2.fromOffset(14, 16), Size = UDim2.fromOffset(120, 80), BackgroundColor3 = Color3.new(1, 1, 1), Rotation = -6 }, card)
	K.corner(art, 10)
	K.new("UIGradient", { Rotation = 35, Color = ColorSequence.new(Color3.fromHex("#9fe3ff"), Color3.fromHex("#3d6f9a")) }, art)
	K.stroke(art, Color3.fromHex("#e8fbff"), 2, 0.2)
	K.new("TextLabel", { Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 20), BackgroundTransparency = 1, Text = "SUPRIMENTOS", Font = K.HEAD, TextSize = 14, TextColor3 = K.C.ink, TextXAlignment = Enum.TextXAlignment.Left }, art)
	K.new("TextLabel", { Position = UDim2.fromOffset(8, 26), Size = UDim2.new(1, -16, 0, 30), BackgroundTransparency = 1, Text = "💎 ×30", Font = K.HEAD, TextSize = 24, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left }, art)
	K.new("Frame", { Position = UDim2.fromOffset(8, 60), Size = UDim2.fromOffset(26, 14), BackgroundColor3 = K.C.gold }, art)
	local left = G.cardDaysLeft(s)
	local info = K.frame(card, { Position = UDim2.fromOffset(150, 10), Size = UDim2.new(1, -366, 1, -20), BackgroundTransparency = 1 })
	K.list(info, 2)
	K.label(info, "<b>Cartão Mensal de Suprimentos</b>", 19, { Font = K.HEAD, TextColor3 = K.C.gem })
	K.label(info, "+" .. Data.CARD_NOW.gems .. " 💎 na hora e, por " .. Data.CARD_DAYS .. " dias, +" .. Data.CARD_DAILY.gems .. " 💎 e 1 Aceleração 15 min todo dia.", 13, { TextColor3 = K.C.paper })
	local total = Data.CARD_NOW.gems + Data.CARD_DAILY.gems * Data.CARD_DAYS
	K.label(info, left > 0 and ("✅ Ativo: <b>" .. left .. " dias</b> de resgate restantes") or ("Total: <b>" .. U.fmt(total) .. " 💎</b> · +" .. Products.vipPoints(p.robux) .. " pontos VIP"), 13, { TextColor3 = left > 0 and Color3.fromHex("#9be07a") or K.C.gold })
	local col = K.frame(card, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(186, 90), BackgroundTransparency = 1 })
	K.list(col, 6, false, Enum.HorizontalAlignment.Right)
	if left > 0 then
		local ready = G.cardReady(s)
		local cb = K.button(col, ready and ("Resgatar hoje · 💎" .. Data.CARD_DAILY.gems) or "Resgatado ✔ volte amanhã", ready and "green" or "ghost", function()
			Panels.act("claimCard", {})
		end, { Size = UDim2.fromOffset(186, 40) })
		K.tag("btn:card-claim", cb)
		if ready then
			K.glow(cb)
		else
			K.disable(cb)
		end
	end
	local err = G.canBuy(s, p.key)
	local bb = K.priceButton(col, left > 0 and ("Renovar · " .. price(p)) or price(p), function()
		Net.buy(p.key)
		task.wait(0.3)
		Panels.refresh()
	end, { Size = UDim2.fromOffset(186, 42), AutomaticSize = Enum.AutomaticSize.None })
	K.tag("btn:card-buy", bb)
	if err then
		K.disable(bb, "🔒 renova com " .. Data.CARD_RENEW_DAYS .. " dias ou menos")
	elseif left <= 0 then
		K.glow(bb)
	end
end

-- ---------- Bônus de Guerra (fundo de crescimento) ----------
function S.fundBlock(c, s)
	local p = Products.byKey[Data.FUND_KEY]
	local owned = G.fundOwned(s)
	local card = K.frame(c, { Size = UDim2.new(1, 0, 0, 196), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(card, 12)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#6a4c1e"), Color3.fromHex("#2a1c10")) }, card)
	K.stroke(card, Color3.fromHex("#f2c14e"), 2, 0.1)
	-- o título de guerra desenhado: papel com borda verde, selo e valor
	local art = K.new("Frame", { Position = UDim2.fromOffset(14, 18), Size = UDim2.fromOffset(120, 78), BackgroundColor3 = Color3.fromHex("#efe6c8"), Rotation = 5 }, card)
	K.corner(art, 4)
	K.stroke(art, Color3.fromHex("#2f6b45"), 3, 0)
	local artT = K.new("TextLabel", { Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 16), BackgroundTransparency = 1, Text = "BÔNUS DE GUERRA", Font = K.HEAD, TextSize = 13, TextScaled = true, TextColor3 = Color3.fromHex("#2f6b45") }, art)
	K.new("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 7 }, artT)
	K.new("TextLabel", { Position = UDim2.fromOffset(6, 22), Size = UDim2.new(1, -12, 0, 30), BackgroundTransparency = 1, Text = "💎 " .. U.fmt(G.fundTotal()), Font = K.HEAD, TextSize = 22, TextColor3 = Color3.fromHex("#3a2a10") }, art)
	local seal = K.new("TextLabel", { Position = UDim2.fromOffset(84, 48), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = Color3.fromHex("#b52a2a"), Text = "★", Font = K.HEAD, TextSize = 16, TextColor3 = Color3.fromHex("#ffe08a") }, art)
	K.round(seal)
	local info = K.frame(card, { Position = UDim2.fromOffset(150, 10), Size = UDim2.new(1, -366, 0, 92), BackgroundTransparency = 1 })
	K.list(info, 2)
	K.label(info, "<b>Bônus de Guerra</b>", 19, { Font = K.HEAD, TextColor3 = K.C.gold })
	K.label(info, string.format("Compra única: <b>%s 💎</b> no total, liberados em %d marcos do QG (do QG %d ao QG %d). Quem compra cedo resgata os marcos que já passou.", U.fmt(G.fundTotal()), #Data.FUND_STEPS, Data.FUND_STEPS[1].hq, Data.FUND_STEPS[#Data.FUND_STEPS].hq), 13, { TextColor3 = K.C.paper })
	K.label(info, owned and "✅ Comprado: resgate cada marco quando o QG chegar nele" or ("+" .. Products.vipPoints(p.robux) .. " pontos VIP"), 13, { TextColor3 = owned and Color3.fromHex("#9be07a") or K.C.gold })
	local col = K.frame(card, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 14), Size = UDim2.fromOffset(186, 90), BackgroundTransparency = 1 })
	K.list(col, 6, false, Enum.HorizontalAlignment.Right)
	if owned then
		local n = G.fundReady(s)
		local cb = K.button(col, n > 0 and ("Resgatar " .. n .. " marco(s)") or "Tudo resgatado ✔", n > 0 and "green" or "ghost", function()
			Panels.act("fundClaimAll", {})
		end, { Size = UDim2.fromOffset(186, 40) })
		K.tag("btn:fund-claim", cb)
		if n > 0 then
			K.glow(cb)
		else
			K.disable(cb)
		end
	else
		local bb = K.priceButton(col, price(p), function()
			Net.buy(p.key)
			task.wait(0.3)
			Panels.refresh()
		end, { Size = UDim2.fromOffset(186, 42), AutomaticSize = Enum.AutomaticSize.None })
		K.tag("btn:fund-buy", bb)
		K.glow(bb)
	end
	-- trilha dos marcos
	local lane = K.frame(card, { Position = UDim2.fromOffset(14, 116), Size = UDim2.new(1, -28, 0, 70), BackgroundTransparency = 1 })
	local NS = #Data.FUND_STEPS
	local hq = G.castle(s)
	local g = type(s.fund) == "table" and s.fund or {}
	local track = K.new("Frame", { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = Color3.fromHex("#14180f") }, lane)
	K.corner(track, 3)
	local reached = 0
	for i, st in Data.FUND_STEPS do
		if hq >= st.hq then
			reached = i
		end
	end
	K.new("Frame", { Size = UDim2.fromScale(reached > 0 and (reached - 0.5) / NS or 0, 1), BackgroundColor3 = K.C.gold }, track)
	for i, st in Data.FUND_STEPS do
		local x = (i - 0.5) / NS
		local done = g[tostring(i)]
		local can = owned and not done and hq >= st.hq
		local dot = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, 0, 0, 21), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = done and Color3.fromHex("#3a4a2a") or (hq >= st.hq and Color3.fromHex("#e9b949") or Color3.fromHex("#3a3f33")), Font = K.HEAD, TextSize = 13, TextColor3 = K.C.ink, Text = done and "✔" or tostring(st.hq) }, lane)
		K.round(dot)
		K.stroke(dot, K.C.gold, 1.5, can and 0 or 0.6)
		if can then
			K.pop(dot, 0.1, 0.4)
		end
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0, 40), Size = UDim2.fromOffset(70, 14), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = hq >= st.hq and K.C.gold or K.C.dim, Text = "QG " .. st.hq }, lane)
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0, 54), Size = UDim2.fromOffset(70, 14), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextColor3 = K.C.khaki, Text = U.fmt(st.gems) .. " 💎" }, lane)
	end
end

-- ---------- Passe de Guerra ----------
local COL = 100
-- recompensa como lista (ícone, texto), na ordem: Diamantes, recursos, itens
local function rewardEntries(rew)
	local out = {}
	-- fragmentos do exclusivo da temporada (trilha premium): vêm primeiro, com o busto do comandante
	if type(rew.frag) == "number" and rew.frag > 0 and type(rew.fragHero) == "string" then
		table.insert(out, { "🧩", rew.frag .. " frag.", rew.fragHero })
	end
	for _, res in { "gems", "food", "steel", "oil", "gold" } do
		if rew[res] and rew[res] > 0 then
			table.insert(out, { Data.RES_ICON[res], U.fmt(rew[res]) })
		end
	end
	local keys = {}
	for k in rew.items or {} do
		table.insert(keys, k)
	end
	table.sort(keys, function(x, y)
		return (Data.ITEMS[x].order or 0) < (Data.ITEMS[y].order or 0)
	end)
	for _, k in keys do
		local it = Data.ITEMS[k]
		local n = rew.items[k]
		table.insert(out, { K.itemIcon(it), K.shortItem(it) .. (n > 1 and (" ×" .. n) or "") })
	end
	return out
end

local function passCell(parent, x: number, y: number, rew, state: string, paid: boolean, onClaim)
	-- state: "got" (resgatado), "ready" (pronto), "locked" (premium sem compra), "far" (nível não alcançado)
	local cell = K.new("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(COL - 8, 116), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = false }, parent)
	K.corner(cell, 10)
	local top = paid and Color3.fromHex("#6a5320") or Color3.fromHex("#3d4630")
	local bot = paid and Color3.fromHex("#2a2214") or Color3.fromHex("#1f2418")
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, bot) }, cell)
	K.stroke(cell, paid and K.C.gold or K.C.khaki, state == "ready" and 2 or 1, state == "ready" and 0 or 0.6)
	local list = rewardEntries(rew)
	local main = list[1]
	if main and main[3] then
		-- busto do comandante exclusivo com a pecinha de quebra-cabeça no canto
		local pic = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), Size = UDim2.fromOffset(36, 36), BackgroundTransparency = 1 }, cell)
		pcall(Portrait.make, pic, main[3])
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -2, 1, -2), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Text = "🧩", TextSize = 14, ZIndex = 3 }, pic)
		K.new("TextLabel", { Position = UDim2.fromOffset(2, 38), Size = UDim2.new(1, -4, 0, 22), BackgroundTransparency = 1, Text = main[2], Font = K.HEAD, TextSize = 17, TextColor3 = Color3.fromHex("#ff9ad0") }, cell)
	elseif main then
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = main[1], TextSize = 28 }, cell)
		K.new("TextLabel", { Position = UDim2.fromOffset(2, 38), Size = UDim2.new(1, -4, 0, 22), BackgroundTransparency = 1, Text = main[2], Font = K.HEAD, TextSize = 19, TextColor3 = paid and K.C.gold or K.C.paper, TextScaled = #main[2] > 8 }, cell)
	end
	if list[2] then
		local sub = K.new("TextLabel", { Position = UDim2.fromOffset(4, 62), Size = UDim2.new(1, -8, 0, 16), BackgroundTransparency = 1, Text = list[2][1] .. " " .. list[2][2], Font = K.BOLD, TextScaled = true, TextColor3 = K.C.khaki }, cell)
		K.new("UITextSizeConstraint", { MaxTextSize = 13 }, sub)
	end
	if #list > 2 then
		-- mais prêmios: selo "+N" no canto
		local more = K.new("TextLabel", { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(28, 18), BackgroundColor3 = K.C.red, Text = "+" .. (#list - 2), Font = K.BOLD, TextSize = 12, TextColor3 = K.C.paper, ZIndex = 3 }, cell)
		K.corner(more, 6)
	end
	if state == "got" or state == "far" or state == "locked" then
		local veil = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = K.C.ink, BackgroundTransparency = state == "far" and 0.55 or 0.3, ZIndex = 4 }, cell)
		K.corner(veil, 10)
		local mark = state == "got" and "✔" or (state == "locked" and "🔒" or "")
		if mark ~= "" then
			local m = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = state == "got" and K.C.green or K.C.ink, Text = mark, Font = K.BOLD, TextSize = 18, TextColor3 = state == "got" and K.C.paper or K.C.gold, ZIndex = 5 }, veil)
			K.round(m)
		end
	end
	if state == "ready" then
		K.glow(cell)
		local tag = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(76, 20), BackgroundColor3 = K.C.green, Text = "RESGATAR", Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, ZIndex = 5 }, cell)
		K.corner(tag, 6)
		cell.Activated:Connect(onClaim)
	end
	return cell
end

function S.passPanel(c, s, st)
	G.passReset(s)
	local ps = s.pass
	local lv = G.passLevel(s)
	local maxLv = Data.PASS_LEVELS
	local ready = G.passReady(s)
	-- cabeçalho: medalha com o nível, temporada, barra de XP e compra do premium
	local head = K.frame(c, { Size = UDim2.new(1, 0, 0, 130), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(head, 12)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#6a4c1c"), Color3.fromHex("#13203a")) }, head)
	K.stroke(head, K.C.gold, 1.5, 0.3)
	local medal = K.new("Frame", { Position = UDim2.fromOffset(16, 14), Size = UDim2.fromOffset(100, 100), BackgroundColor3 = Color3.new(1, 1, 1) }, head)
	K.round(medal)
	K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromHex("#ffe08a"), Color3.fromHex("#8a6a22")) }, medal)
	K.stroke(medal, K.C.ink, 2, 0.2)
	local inner = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(80, 80), BackgroundColor3 = Color3.fromHex("#2a3122") }, medal)
	K.round(inner)
	K.new("TextLabel", { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Text = tostring(lv), Font = K.HEAD, TextSize = 40, TextColor3 = K.C.gold }, inner)
	K.new("TextLabel", { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "NÍVEL", Font = K.BOLD, TextSize = 12, TextColor3 = K.C.khaki }, inner)
	local mid = K.frame(head, { Position = UDim2.fromOffset(132, 12), Size = UDim2.new(1, -360, 1, -24), BackgroundTransparency = 1 })
	K.list(mid, 4)
	K.label(mid, "<b>PASSE DE GUERRA</b>" .. (ps.prem and '  <font color="#ffd76a">★ PREMIUM</font>' or ""), 24, { Font = K.HEAD, TextColor3 = K.C.gold })
	K.label(mid, "Temporada <b>" .. G.passName(ps.season) .. "</b> · termina em " .. U.fmtTime(G.passLeft()), 13, { TextColor3 = K.C.paper })
	local cur = lv >= maxLv and Data.PASS_XP or ps.xp - lv * Data.PASS_XP
	K.bar(mid, cur / Data.PASS_XP, K.C.gold, 12)
	K.label(mid, lv >= maxLv and "Nível máximo alcançado!" or (cur .. " / " .. Data.PASS_XP .. " XP para o nível " .. (lv + 1) .. " · XP vem das missões diárias"), 12, { TextColor3 = K.C.khaki })
	local col = K.frame(head, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(210, 106), BackgroundTransparency = 1 })
	K.list(col, 6, false, Enum.HorizontalAlignment.Right)
	local pp = Products.byKey.pass_war
	if not ps.prem then
		local bb = K.button(col, "Liberar Premium · " .. price(pp), "gold", function()
			Net.buy(pp.key)
			task.wait(0.3)
			Panels.refresh()
		end, { Size = UDim2.fromOffset(210, 44), TextSize = 16 })
		K.tag("btn:pass-buy", bb)
		K.glow(bb)
	else
		local badge = K.new("TextLabel", { Size = UDim2.fromOffset(210, 44), BackgroundColor3 = Color3.fromHex("#3a2f16"), Text = "★ Premium ativo", Font = K.HEAD, TextSize = 18, TextColor3 = K.C.gold }, col)
		K.corner(badge, 10)
		K.stroke(badge, K.C.gold, 1.5, 0.2)
	end
	local lb = K.button(col, "+1 nível · 💎 " .. Data.PASS_LEVEL_GEMS, "ghost", function()
		Panels.act("passBuyLevel", {})
	end, { Size = UDim2.fromOffset(210, 36), TextSize = 14 })
	K.tag("btn:pass-level", lb)
	if lv >= maxLv then
		K.disable(lb)
	elseif s.gems < Data.PASS_LEVEL_GEMS then
		K.disable(lb, "💎 insuficientes")
	end
	-- resumo do premium e resgatar tudo
	local bar = K.frame(c, { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 })
	local premTotal = { gems = 0, items = {} }
	for i = 1, maxLv do
		local r = Data.passReward(i, true)
		premTotal.gems += r.gems or 0
		for k, n in r.items or {} do
			premTotal.items[k] = (premTotal.items[k] or 0) + n
		end
	end
	local fragTotal, fragHero = 0, nil
	for i = 1, maxLv do
		local r = Data.passReward(i, true)
		if type(r.frag) == "number" then
			fragTotal += r.frag
			fragHero = r.fragHero
		end
	end
	local fh = fragHero and Data.heroById(fragHero)
	K.label(bar, "Trilha premium: <b>" .. U.fmt(premTotal.gems) .. " 💎</b>, " .. ((premTotal.items.token or 0) .. " Ordens de Convocação, ") .. ((premTotal.items.xp5 or 0) .. " Diários de Campanha") .. (fh and (", <b>" .. fragTotal .. " fragmentos de " .. fh.name .. "</b> (exclusivo)") or " e mais"), 13, { TextColor3 = K.C.khaki, Size = UDim2.new(1, -200, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = true })
	local ab = K.button(bar, ready > 0 and ("Resgatar tudo (" .. ready .. ")") or "Nada para resgatar", ready > 0 and "green" or "ghost", function()
		Panels.act("passClaim", { all = true })
	end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(190, 38) })
	K.tag("btn:pass-all", ab)
	if ready > 0 then
		K.glow(ab)
	else
		K.disable(ab)
	end
	-- trilha: grátis em cima, nível no meio, premium embaixo
	local track = K.frame(c, { Size = UDim2.new(1, 0, 0, 300), BackgroundColor3 = Color3.fromHex("#161a12"), BackgroundTransparency = 0.2 })
	K.corner(track, 12)
	local labels = K.frame(track, { Size = UDim2.new(0, 78, 1, 0), BackgroundTransparency = 1 })
	local function side(y: number, text: string, color: Color3)
		local l = K.new("TextLabel", { Position = UDim2.fromOffset(6, y), Size = UDim2.fromOffset(68, 116), BackgroundColor3 = Color3.fromHex("#20261a"), Text = text, Font = K.HEAD, TextSize = 15, TextColor3 = color, TextWrapped = true, TextScaled = true }, labels)
		K.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 8 }, l)
		K.pad(l, 3, 4)
		K.corner(l, 10)
		K.stroke(l, color, 1, 0.5)
	end
	side(10, "GRÁTIS", K.C.khaki)
	side(174, ps.prem and "PREMIUM ★" or "PREMIUM 🔒", K.C.gold)
	local sc = K.new("ScrollingFrame", { Name = "PassTrack", Position = UDim2.fromOffset(80, 0), Size = UDim2.new(1, -84, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.fromOffset(maxLv * COL + 8, 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 6, ScrollBarImageColor3 = K.C.gold, ElasticBehavior = Enum.ElasticBehavior.Never }, track)
	-- linha do progresso
	local lineY = 150
	K.new("Frame", { Position = UDim2.fromOffset(COL / 2, lineY - 3), Size = UDim2.fromOffset((maxLv - 1) * COL, 6), BackgroundColor3 = Color3.fromHex("#3a3f30"), BorderSizePixel = 0 }, sc)
	local fillW = math.clamp((lv - 1) * COL + (lv < maxLv and lv >= 1 and (cur / Data.PASS_XP) * COL or 0), 0, (maxLv - 1) * COL)
	if lv == 0 then
		fillW = 0
	end
	K.new("Frame", { Position = UDim2.fromOffset(COL / 2, lineY - 3), Size = UDim2.fromOffset(fillW, 6), BackgroundColor3 = K.C.gold, BorderSizePixel = 0 }, sc)
	for i = 1, maxLv do
		local x = (i - 1) * COL + 4
		local key = tostring(i)
		local reached = i <= lv
		local fState = not reached and "far" or (ps.free[key] and "got" or "ready")
		local pState = not reached and "far" or (not ps.prem and "locked" or (ps.paid[key] and "got" or "ready"))
		if not reached and not ps.prem then
			pState = "locked"
		end
		local fc = passCell(sc, x, 10, Data.passReward(i, false), fState, false, function()
			Panels.act("passClaim", { lv = i })
		end)
		K.tag("btn:pass-f" .. i, fc)
		local pc = passCell(sc, x, 174, Data.passReward(i, true), pState, true, function()
			Panels.act("passClaim", { lv = i, paid = true })
		end)
		K.tag("btn:pass-p" .. i, pc)
		local big = i % 10 == 0
		local node = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + (COL - 8) / 2, lineY), Size = UDim2.fromOffset(big and 38 or 30, big and 38 or 30), BackgroundColor3 = reached and K.C.gold or Color3.fromHex("#3a3f30"),
			Text = tostring(i), Font = K.HEAD, TextSize = big and 18 or 15, TextColor3 = reached and K.C.ink or K.C.dim, ZIndex = 2 }, sc)
		K.round(node)
		K.stroke(node, reached and Color3.fromHex("#fff0b0") or K.C.ink, big and 2.5 or 1.5, 0.1)
	end
	-- começa mostrando o nível atual; depois mantém a rolagem do jogador entre atualizações
	local maxX = math.max(0, maxLv * COL + 8 - 600)
	sc.CanvasPosition = Vector2.new(st.passX or math.clamp((lv - 2) * COL, 0, maxX), 0)
	sc:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		st.passX = sc.CanvasPosition.X
	end)
end

function S.vipBlock(c, s)
	local v = G.vipLevel(s)
	local nxt = G.vipNext(s)
	-- cartão VIP: moldura de ouro, faixa roxa com o escudo do nível e a barra de pontos
	local outer = K.frame(c, { Name = "VipCartao", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE })
	Fx.metal(outer, 2, 135)
	K.corner(outer, 14)
	K.pad(outer, 3, 3)
	K.list(outer, 0)
	edge(outer, "#140a02", 1, 0.3)
	local inner = K.frame(outer, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE })
	K.corner(inner, 12)
	K.new("UIGradient", { Rotation = 90, Color = seq("#3a2a5e", "#1a1430", "#100c1e") }, inner)
	K.list(inner, 0)
	local head = K.frame(inner, { Size = UDim2.new(1, 0, 0, 76), BackgroundTransparency = 1 })
	local band = headBand(head, 76, "#5a3a8e", 12)
	band.ZIndex = 1
	-- escudo do nível: medalhão dourado com "VIP" e o número
	local rays = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(46, 38), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, ZIndex = 5 }, band)
	Fx.rays(rays, { n = 8, len = 120, width = 14, alpha = 0.55, period = 18, z = 5, color = Color3.fromHex("#ffe9a0") })
	local _, vc = K.medallion(band, 62, "#8a5a12", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(46, 38), ZIndex = 6 })
	K.new("TextLabel", { Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = "VIP", Font = K.HEAD, TextSize = 13, TextColor3 = Color3.fromHex("#ffe9a6"), ZIndex = 8, TextStrokeColor3 = Color3.fromHex("#2a1404"), TextStrokeTransparency = 0.3 }, vc)
	K.new("TextLabel", { Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 1, -16), BackgroundTransparency = 1, Text = tostring(v), Font = K.HEAD, TextSize = 26, TextColor3 = Color3.fromHex("#fff6dc"), ZIndex = 8, TextStrokeColor3 = Color3.fromHex("#2a1404"), TextStrokeTransparency = 0.1 }, vc)
	local hInfo = K.new("Frame", { Position = UDim2.fromOffset(92, 8), Size = UDim2.new(1, -104, 1, -16), BackgroundTransparency = 1, ZIndex = 6 }, band)
	K.list(hInfo, 6)
	K.label(hInfo, "<b>VIP " .. v .. "</b>" .. (nxt and (" · " .. U.fmt(s.vip.pts) .. " / " .. U.fmt(nxt) .. " pontos para o VIP " .. (v + 1)) or " · nível máximo!"), 20, { Font = K.HEAD, TextColor3 = K.C.gold, ZIndex = 7, TextStrokeColor3 = Color3.fromHex("#1a0c04"), TextStrokeTransparency = 0.4 })
	if nxt then
		local base = Data.VIP_PTS[v + 1]
		local bg, fg = K.bar(hInfo, (s.vip.pts - base) / (nxt - base), K.C.gold, 14)
		bg.ZIndex = 7
		fg.ZIndex = 8
	end
	local body = K.frame(inner, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
	K.pad(body, 12, 10)
	K.list(body, 6)
	K.label(body, string.format("Login diário: dia %d seguido · hoje +%d pontos VIP (até %d por dia mantendo a sequência). Compras: +1,25 ponto por Robux.", s.login.streak, Data.vipDailyPts(s.login.streak), Data.vipDailyPts(99)), 13, { TextColor3 = K.C.khaki })
	local pk = Data.vipPerks(v)
	K.label(body, string.format("Seus bônus: +%s%% construção · +%s%% pesquisa · +%s%% treino · +%s%% produção · +%s%% coleta · +%s%% liderança · +%d marchas · término grátis até %s · +%d ajudas",
		pct(pk.build), pct(pk.research), pct(pk.train), pct(pk.prod), pct(pk.gather), pct(pk.leader), pk.marches, U.fmtTime(pk.freeSec), pk.helps), 13)
	if v < Data.VIP_MAX then
		local pn = Data.vipPerks(v + 1)
		K.label(body, string.format("VIP %d: +%s%% construção · +%s%% produção · +%d marchas · término grátis até %s", v + 1, pct(pn.build), pct(pn.prod), pn.marches, U.fmtTime(pn.freeSec)), 12, { TextColor3 = K.C.dim })
	end
	local chestOk = v >= 1 and s.vip.chestDay ~= G.dayNum()
	local b = K.button(body, chestOk and "🎁 Abrir baú VIP diário" or (v < 1 and "Baú VIP: a partir do VIP 1" or "Baú VIP: volte amanhã"), chestOk and "green" or "ghost", function()
		Panels.act("claimVipChest")
	end, { Size = UDim2.fromOffset(0, 40), TextSize = 17 })
	if not chestOk then
		K.disable(b)
	else
		K.glow(b)
		K.label(body, "Baú de hoje:", 12, { TextColor3 = K.C.khaki })
		K.rewardTiles(body, Data.vipChest(v), 54)
	end
end

function S.lawrenceBlock(c, s)
	local h = Data.heroById("lawrence")
	-- palco do comandante exclusivo: areia do deserto ao fundo, raios de sol girando atrás do retrato
	local top = K.frame(c, { Name = "Palco", BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 0, 140), ClipsDescendants = true })
	K.new("UIGradient", { Rotation = 0, Color = seq("#b8742e", "#5a3a1c", "#16223a") }, top)
	K.corner(top, 12)
	K.stroke(top, Color3.fromHex("#f2c14e"), 2, 0.1)
	local sun = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(70, 70), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1 }, top)
	Fx.glow(sun, 200, Color3.fromHex("#ffe08a"), 1, 0.8)
	Fx.rays(sun, { n = 10, len = 300, width = 26, alpha = 0.6, period = 24, z = 1, color = Color3.fromHex("#fff0c0") })
	local pic = K.new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(120, 120), BackgroundTransparency = 1, ZIndex = 3 }, top)
	Portrait.make(pic, "lawrence")
	cornerTag(pic, "LENDÁRIO", true, "#c8382e", 2)
	local info = K.new("Frame", { Position = UDim2.fromOffset(146, 8), Size = UDim2.new(1, -154, 1, -16), BackgroundColor3 = Color3.fromHex("#0a1222"), BackgroundTransparency = 0.3, ZIndex = 3 }, top)
	K.corner(info, 10)
	K.pad(info, 10, 6)
	K.list(info, 2)
	K.label(info, "<b>Campanha do Deserto · " .. h.name .. "</b>", 19, { Font = K.HEAD, TextColor3 = K.C.gold })
	K.label(info, "Comandante Lendário EXCLUSIVO: só sai nestes pacotes. " .. h.bio, 13, { TextColor3 = K.C.khaki })
	K.label(info, "Bônus: " .. Panels.bonusText(h.bonus) .. " · Habilidade: " .. h.skill.name .. " (×" .. (string.gsub(tostring(h.skill.mult), "%.", ",")) .. ")", 13)
	local total = 0
	for _, pk in Products.LAWRENCE do
		total += pk.robux
	end
	local hd = G.heroData(s, "lawrence")
	K.label(c, string.format("7 pacotes em sequência · total %s Robux · cada um exige o anterior e um nível VIP. Com os 7, Lawrence chega a ★5 (máximo).%s",
		U.fmt(total), hd and (" Você tem: Nv " .. hd.lvl .. " · " .. string.rep("★", hd.stars) .. " · " .. hd.medals .. " insígnias") or ""), 13)
	for i in Products.LAWRENCE do
		local p = Products.byKey["law_" .. i]
		local extra = "Requer VIP " .. p.vip .. (i > 1 and (" e o pacote " .. (i - 1)) or "")
		if p.unlock then
			extra = "LIBERA o comandante · " .. extra
		elseif p.medals > 0 then
			extra = "+" .. p.medals .. " insígnias do Lawrence · " .. extra
		end
		productCard(c, s, p, extra)
	end
end

-- ---------- Comandantes Exclusivos ----------
-- vitrine de cada exclusivo: arte de corpo inteiro (ou busto), bônus e habilidade, fragmentos X/50,
-- pacote que libera (1.700 Robux), insígnias extras (800 Robux, até 8 vezes), marcos VIP e o selo do Passe
local function buyBtn(parent: Instance, p, err: string?, bought: boolean, props: { [string]: any }): TextButton
	local b = K.priceButton(parent, bought and "Comprado ✔" or price(p), function()
		Net.buy(p.key)
		task.wait(0.3)
		Panels.refresh()
	end, props)
	if bought then
		K.disable(b)
	elseif err then
		K.disable(b, "🔒 " .. err)
		b.TextSize = 12
		b.TextWrapped = true
	end
	return b
end
local function exclCard(c, s, x, focus: boolean)
	local h = Data.heroById(x.hero)
	if not h then
		return
	end
	local outer = K.frame(c, { Name = "Exclusivo", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE })
	Fx.metal(outer, 3, 135)
	K.corner(outer, 14)
	K.pad(outer, 3, 3)
	K.list(outer, 0)
	edge(outer, "#140a02", 1, 0.3)
	if focus then
		K.glow(outer)
	end
	local inner = K.frame(outer, { Size = UDim2.new(1, 0, 0, 196), BackgroundColor3 = WHITE, ClipsDescendants = true })
	K.corner(inner, 12)
	K.new("UIGradient", { Rotation = 0, Color = seq("#5a2a1c", "#1c2a48", "#0c1424") }, inner)
	-- arte: corpo inteiro pintado (heroi_<id>) ou o busto numa moldura, com raios atrás
	local art = K.new("Frame", { Name = "Arte", Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(140, 188), BackgroundTransparency = 1, ZIndex = 2 }, inner)
	local sun = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, ZIndex = 1 }, art)
	Fx.glow(sun, 170, Color3.fromHex("#ffe08a"), 1, 0.8)
	Fx.rays(sun, { n = 8, len = 220, width = 20, alpha = 0.6, period = 22, z = 1, color = Color3.fromHex("#fff0c0") })
	local full = K.Art and K.Art.id("heroi_" .. x.hero)
	if full then
		K.new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(140, 184), BackgroundTransparency = 1, Image = full, ScaleType = Enum.ScaleType.Fit, ZIndex = 3,
			ImageTransparency = x.owned and 0 or 0.05 }, art)
	else
		local pic = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(118, 118), BackgroundTransparency = 1, ZIndex = 3 }, art)
		Portrait.make(pic, x.hero)
	end
	cornerTag(art, "EXCLUSIVO", false, "#c8382e", 4)
	-- informações
	local info = K.new("Frame", { Position = UDim2.fromOffset(150, 8), Size = UDim2.new(1, -150 - 226, 1, -16), BackgroundTransparency = 1, ZIndex = 3 }, inner)
	K.list(info, 3)
	K.label(info, "<b>" .. h.name .. "</b>", 19, { Font = K.HEAD, TextColor3 = K.C.gold, ZIndex = 3 })
	K.label(info, h.role .. " · " .. h.from, 12, { TextColor3 = K.C.khaki, ZIndex = 3 })
	K.label(info, "Bônus: " .. Panels.bonusText(h.bonus), 12, { ZIndex = 3 })
	K.label(info, "⚡ " .. h.skill.name .. " (×" .. (string.gsub(tostring(h.skill.mult), "%.", ",")) .. ")", 12, { TextColor3 = Color3.fromHex("#ffd76a"), ZIndex = 3 })
	if x.owned then
		local hd = G.heroData(s, x.hero)
		K.label(info, "✔ <b>No seu exército</b> · " .. string.rep("★", hd and hd.stars or 0) .. " · " .. (hd and hd.medals or 0) .. " insígnias", 13, { TextColor3 = Color3.fromHex("#9fe08a"), ZIndex = 3 })
	else
		K.label(info, "🧩 Fragmentos: <b>" .. x.frag .. " / " .. x.need .. "</b> (" .. x.need .. " liberam o comandante)", 13, { ZIndex = 3 })
		local bg, fg = K.bar(info, x.frag / math.max(1, x.need), Color3.fromHex("#c4407a"), 10)
		bg.ZIndex = 3
		fg.ZIndex = 4
	end
	-- selos: Passe da temporada e marcos VIP
	local chips = K.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 3 }, info)
	local cl = K.list(chips, 4, true)
	cl.Wraps = true
	if x.pass then
		Fx.lift(K.pill(chips, "Passe desta temporada: fragmentos na trilha premium", "#6a4c12", "🎖️"), 3)
	end
	for _, v in x.vip or {} do
		Fx.lift(K.pill(chips, "VIP " .. v.vip .. ": " .. v.frag .. " 🧩" .. (v.got and " ✔" or ""), v.got and "#2a6a32" or "#4a3a6e", "👑"), 3)
	end
	-- compras
	local col = K.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(214, 180), BackgroundColor3 = Color3.fromHex("#050a14"), BackgroundTransparency = 0.35, ZIndex = 3 }, inner)
	K.corner(col, 10)
	K.pad(col, 7, 6)
	K.list(col, 4)
	local pEx = Products.byKey[x.buy]
	local pMed = Products.byKey[x.medals]
	if pEx then
		K.label(col, x.owned and "Pacote do comandante (você já tem: vira " .. ((G.Premium and G.Premium.EXCL_DUP_MEDALS) or 50) .. " insígnias)" or "<b>LIBERA o comandante</b> + " .. K.rewardText(pEx.give), 11, { TextColor3 = K.C.khaki, ZIndex = 4 })
		K.tag("btn:excl-" .. x.hero, buyBtn(col, pEx, G.canBuy(s, pEx.key), (s.bought[pEx.key] or 0) > 0, { Size = UDim2.new(1, 0, 0, 38), AutomaticSize = Enum.AutomaticSize.None, TextSize = 17, ZIndex = 4 }))
	end
	if pMed then
		local n = s.bought[pMed.key] or 0
		K.label(col, "+" .. pMed.medals .. " insígnias de " .. (string.match(h.name, "(%S+)$") or h.name) .. " · " .. n .. "/" .. pMed.total .. " compras", 11, { TextColor3 = K.C.khaki, ZIndex = 4 })
		K.tag("btn:exclm-" .. x.hero, buyBtn(col, pMed, G.canBuy(s, pMed.key), n >= pMed.total, { Size = UDim2.new(1, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.None, TextSize = 15, ZIndex = 4 }))
		K.label(col, "+" .. U.fmt(Products.vipPoints(pEx and pEx.robux or 0)) .. " pontos VIP no pacote", 10, { TextColor3 = K.C.dim, ZIndex = 4 })
	end
	return outer
end
function S.exclBlock(c, s, st)
	K.label(c, "Comandantes Exclusivos ficam fora do recrutamento. <b>50 fragmentos</b> liberam; depois, cada fragmento vira 1 insígnia dele. Fragmentos vêm do pacote, da trilha premium do Passe (um exclusivo por temporada) e dos marcos VIP 8, 11 e 14.", 13, { TextColor3 = K.C.khaki })
	local list = G.exclusives and G.exclusives(s) or {}
	-- o comandante escolhido na lista dos Líderes vem primeiro (com brilho)
	local focus = type(st.focus) == "string" and st.focus or nil
	table.sort(list, function(a, b)
		if (a.hero == focus) ~= (b.hero == focus) then
			return a.hero == focus
		end
		return false
	end)
	for _, x in list do
		exclCard(c, s, x, x.hero == focus)
	end
end

-- ---------- Pacotes com limite diário ----------
local PACK_ICON = { speed = "⏱️", arsenal = "⚒️", move = "📍", shield = "🛡️", boost = "📯", hero = "🏅" }
local PACK_COL = { speed = "#2f5a9a", arsenal = "#7a4a1c", move = "#2a6a5a", shield = "#2a5a7a", boost = "#9a2a20", hero = "#6a4c12" }
local function pctText(v: number): string
	return (string.gsub(tostring(math.floor(v * 10 + 0.5) / 10), "%.", ",")) .. "%"
end
-- chances do baú, em linhas (sorteio feito no servidor)
local function oddsLines(o): { string }
	local E = G.EquipData
	local out = {}
	local nm = E and #E.MATS or 6
	table.insert(out, "<b>" .. o.n .. " materiais</b> · tipo: " .. nm .. " tipos, " .. pctText(o.matPct) .. " cada")
	local gs = table.clone(o.grades or {})
	table.sort(gs, function(a, b)
		return (a.grade or 0) < (b.grade or 0)
	end)
	local parts = {}
	for _, g in gs do
		if (g.pct or 0) > 0 then
			table.insert(parts, g.name .. " " .. pctText(g.pct))
		end
	end
	table.insert(out, "Grau: " .. table.concat(parts, " · "))
	if (o.jewels or 0) > 0 then
		table.insert(out, "<b>+" .. o.jewels .. " insígnia(s) Nv 1</b> · " .. (E and #E.JEWELS or 0) .. " tipos, " .. pctText(o.jewelPct) .. " cada")
	end
	return out
end
S.oddsLines = oddsLines
local function packCard(grid: Instance, s, st, pk, i: number)
	local p = Products.byKey[pk.key]
	local cell = K.new("Frame", { Name = "Pacote", LayoutOrder = i, BackgroundColor3 = WHITE }, grid)
	K.corner(cell, 12)
	local col = PACK_COL[pk.tag] or "#2f5a9a"
	K.new("UIGradient", { Rotation = 90, Color = seq("#1c2d4c", "#0e1729") }, cell)
	edge(cell, "#e9b949", 1.2, 0.35)
	local band = headBand(cell, 28, col, 12)
	local nm = K.new("TextLabel", { Position = UDim2.fromOffset(8, 1), Size = UDim2.new(1, -16, 1, -3), BackgroundTransparency = 1, Font = K.HEAD, TextScaled = true, TextColor3 = Color3.fromHex("#fff4d6"), TextXAlignment = Enum.TextXAlignment.Left,
		Text = (PACK_ICON[pk.tag] or "📦") .. " " .. pk.name, ZIndex = 6, TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.3 }, band)
	K.new("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 9 }, nm)
	local body = K.new("Frame", { Position = UDim2.fromOffset(8, 32), Size = UDim2.new(1, -16, 1, -82), BackgroundTransparency = 1, ZIndex = 2 }, cell)
	K.list(body, 4)
	local soldOut = (pk.left or 0) <= 0
	K.label(body, "Hoje: <b>" .. (pk.left or 0) .. "/" .. (pk.daily or 0) .. "</b> restantes" .. (soldOut and " · volta amanhã" or ""), 12, { TextColor3 = soldOut and Color3.fromHex("#ff8a7a") or K.C.khaki })
	if st.odds == pk.key and pk.odds then
		-- verso do cartão: as chances do sorteio
		local box = K.frame(body, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromHex("#050a14"), BackgroundTransparency = 0.3 })
		K.corner(box, 8)
		K.pad(box, 6, 4)
		K.list(box, 2)
		K.label(box, "🎲 <b>Chances do sorteio</b>", 12, { TextColor3 = K.C.gold })
		for _, l in oddsLines(pk.odds) do
			K.label(box, l, 11)
		end
	else
		if pk.give then
			K.rewardTiles(body, pk.give, 46)
		end
		if pk.odds then
			K.label(body, "🎲 + " .. pk.odds.n .. " materiais" .. ((pk.odds.jewels or 0) > 0 and (" e " .. pk.odds.jewels .. " insígnia(s)") or "") .. " sorteados", 12, { TextColor3 = Color3.fromHex("#9fd0ff") })
		end
		K.label(body, "👑 +" .. U.fmt(Products.vipPoints(pk.robux)) .. " pontos VIP", 11, { TextColor3 = K.C.dim })
	end
	local foot = K.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 38), BackgroundTransparency = 1, ZIndex = 3 }, cell)
	local bought = false
	local bw = pk.odds and UDim2.new(1, -92, 1, 0) or UDim2.fromScale(1, 1)
	local b = buyBtn(foot, p, pk.err, bought, { Size = bw, AutomaticSize = Enum.AutomaticSize.None, TextSize = 16, ZIndex = 4 })
	K.tag("btn:pack-" .. pk.key, b)
	if pk.odds then
		local ob = K.button(foot, st.odds == pk.key and "Voltar" or "🎲 Chances", "blue", function()
			st.odds = st.odds ~= pk.key and pk.key or nil
			Panels.refresh()
		end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 104, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextSize = 12, TextScaled = true, ZIndex = 4 })
		K.new("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 8 }, ob)
		K.tag("btn:odds-" .. pk.key, ob)
	end
end
function S.packsBlock(c, s, st)
	K.label(c, "Pacotes com limite por dia: acelerações, baús de materiais do Arsenal, mudança de base, escudos e Ordens de Ataque/Defesa. Nos baús, o sorteio é feito no servidor e as chances ficam à mostra (🎲 Chances).", 13, { TextColor3 = K.C.khaki })
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -7, 0, 200), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, pk in (G.packList and G.packList(s) or {}) do
		packCard(grid, s, st, pk, i)
	end
end

function S.loginPanel(c, s)
	local k = math.min(7, math.max(1, s.login.streak))
	K.label(c, "<b>Dia " .. s.login.streak .. " seguido</b> · entre todo dia para ganhar pontos VIP e presentes maiores (até o 7º dia).", 16)
	local row = K.row(c, 6)
	for d = 1, 7 do
		local cell = K.frame(row, { Size = UDim2.fromOffset(74, 58), BackgroundColor3 = d <= k and K.C.olive3 or K.C.olive2 })
		K.corner(cell, 8)
		if d == k then
			K.stroke(cell, K.C.gold, 2)
		end
		K.new("TextLabel", { Size = UDim2.fromScale(1, 0.5), BackgroundTransparency = 1, Text = "Dia " .. d, Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper }, cell)
		K.new("TextLabel", { Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.5), BackgroundTransparency = 1, Text = "💎 " .. 20 * d, Font = K.BODY, TextSize = 13, TextColor3 = K.C.gem }, cell)
	end
	K.label(c, "Presente de hoje:", 14, { TextColor3 = K.C.khaki })
	K.rewardTiles(c, G.loginGift(s.login.streak), 58)
	K.label(c, "Pontos VIP de hoje: +" .. Data.vipDailyPts(s.login.streak) .. " (já somados)", 14, { TextColor3 = K.C.gem })
	local b = K.tag("btn:login", K.button(c, s.login.gift and "Resgatar presente" or "Resgatado hoje ✔", s.login.gift and "green" or "ghost", function()
		Panels.act("claimLogin")
	end))
	if not s.login.gift then
		K.disable(b)
	end
end

return S
