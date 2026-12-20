-- 7x Kingdom — kit de interface (cores, fontes e componentes reutilizáveis)
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local Art = require(script.Parent:WaitForChild("Art"))

local K = {}

-- paleta "azul-petróleo e latão" (Rise of Kingdoms + Lords Mobile): painéis azul-petróleo, frisos dourados e pergaminho
K.C = {
	olive = Color3.fromHex("#0f2b3b"), -- fundo das janelas (nome antigo mantido: todo o jogo usa)
	olive2 = Color3.fromHex("#183f54"), -- cartões
	olive3 = Color3.fromHex("#2c5d78"), -- botões neutros / destaque
	khaki = Color3.fromHex("#ecd8a4"),
	paper = Color3.fromHex("#f7f0de"),
	ink = Color3.fromHex("#0c1220"),
	red = Color3.fromHex("#d0392f"),
	gold = Color3.fromHex("#f2c14e"),
	green = Color3.fromHex("#4f9e3a"),
	blue = Color3.fromHex("#2f78c4"),
	gem = Color3.fromHex("#7fd6ff"),
	dim = Color3.fromHex("#9eabc0"),
	navy = Color3.fromHex("#0f1a2e"),
	brass = Color3.fromHex("#c8922e"),
	parch = Color3.fromHex("#f2e4c0"),
	parchInk = Color3.fromHex("#3a2a14"),
}
K.HEAD = Enum.Font.Oswald
K.BODY = Enum.Font.BuilderSans
K.BOLD = Enum.Font.BuilderSansBold

-- registro de alvos do tutorial (nome → GuiObject)
K.tags = {}
K.onPress = nil :: ((GuiButton) -> ())? -- som/animação ao apertar botões
function K.tag(name: string, obj: any): any
	K.tags[name] = obj
	return obj
end

-- tema: os tons oliva antigos espalhados pelas telas viram o azul-marinho equivalente (mesma claridade)
local THEME: { [string]: Color3 } = {}
for old, new in {
	["0b0d08"] = "070b14", ["14170f"] = "0b111d", ["14180f"] = "0b111d", ["1a1f14"] = "0f1728", ["1b2015"] = "0f1728",
	["1c2015"] = "101829", ["1c2116"] = "101829", ["1d2117"] = "111a2b", ["1e2218"] = "121b2d", ["1e2417"] = "121c2f",
	["1f2418"] = "131d31", ["20261a"] = "142036", ["22261e"] = "162136", ["23271e"] = "172238", ["262c1c"] = "19253c",
	["262c1e"] = "19253c", ["26301e"] = "1a273f", ["273020"] = "1b2840", ["2a2e26"] = "1d2a42", ["2a2f22"] = "1d2a42",
	["2a3122"] = "1e2c46", ["2a3222"] = "1e2c46", ["2c3024"] = "1f2e48", ["2c3324"] = "1f2e48", ["2c3424"] = "203049",
	["2e3326"] = "213251", ["2f3725"] = "223453", ["30352a"] = "233554", ["313a27"] = "243756", ["343c2a"] = "263a5a",
	["3a3f30"] = "2b3f62", ["3a4030"] = "2c4064", ["3a4130"] = "2c4064", ["3d4630"] = "2e4468", ["3e4831"] = "2f466b",
	["414b34"] = "324a70", ["46523a"] = "354f77", ["4a5238"] = "3a547c", ["4a5436"] = "3a547c", ["4a5638"] = "3b567e",
	["4c5a3a"] = "3c5880", ["56603e"] = "435f8a", ["5a6444"] = "48638e",
	["0d0f0a"] = "080d14", ["0f120b"] = "0a0f18", ["0f120c"] = "0a0f18", ["0f140c"] = "0b101a", ["151a12"] = "0f1624",
	["161a12"] = "0f1624", ["161b12"] = "0f1725", ["1d2618"] = "152033", ["1e2618"] = "152033", ["1f2a1c"] = "172439",
	["23261f"] = "172338", ["232a20"] = "19263c", ["2a2f20"] = "1a2841", ["2b2d2a"] = "1d2c47", ["2f3d2a"] = "223554",
	["33382c"] = "213352", ["3a3c38"] = "273b5f", ["3a3f33"] = "263a5d", ["3a4630"] = "273c60", ["4a5240"] = "314b77",
	-- marrons-oliva dos cartões de oferta viram bronze quente (contrasta com o azul)
	["3a3322"] = "4a3318", ["3b3320"] = "4a3318", ["33301f"] = "40301a", ["3a3524"] = "463420", ["2a2618"] = "2e2214",
} do
	THEME[old] = Color3.fromHex(new)
end
-- azul-petróleo (Rise of Kingdoms): azuis-marinho escuros (matiz 205°–245°) giram para ~200°, mesma claridade e
-- saturação. Botões e selos azuis claros (brilho > 50%) ficam como estão.
local function petrol(c: Color3): Color3
	local r, g, b = c.R, c.G, c.B
	local mx = math.max(r, g, b)
	local mn = math.min(r, g, b)
	local d = mx - mn
	if mx <= 0 or mx > 0.5 or b < mx or d / mx < 0.25 then
		return c
	end
	local hue = 60 * ((r - g) / d + 4)
	if hue < 205 or hue > 245 then
		return c
	end
	return Color3.new(mn, mn + d * (2 / 3), mx)
end
K.petrol = petrol
function K.theme(c: Color3): Color3
	return petrol(THEME[string.lower(c:ToHex())] or c)
end
local THEMED = { Frame = true, TextLabel = true, TextButton = true, TextBox = true, ScrollingFrame = true, CanvasGroup = true, ViewportFrame = true, ImageLabel = true, ImageButton = true }

-- aplica propriedades já passando as cores pelo tema
local function set(o: Instance, props: { [string]: any }?)
	if not props then
		return
	end
	for k, v in props do
		(o :: any)[k] = v
	end
	local cl = o.ClassName
	if THEMED[cl] and props.BackgroundColor3 then
		(o :: any).BackgroundColor3 = K.theme(props.BackgroundColor3)
	elseif cl == "UIStroke" and props.Color then
		(o :: any).Color = K.theme(props.Color)
	end
end
K.set = set

function K.new(class: string, props: { [string]: any }?, parent: Instance?): any
	local o = Instance.new(class)
	set(o, props)
	if parent then
		-- degradê/borda pedidos pela tela substituem os padrões do kit (só um vale por objeto)
		if class == "UIGradient" or class == "UIStroke" then
			local old = parent:FindFirstChild(class == "UIGradient" and "Volume" or "Borda")
			if old and old:IsA(class) then
				old:Destroy()
			end
		end
		o.Parent = parent
	end
	return o
end
function K.corner(o: Instance, r: number?)
	K.new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o)
	return o
end
function K.round(o: Instance)
	K.new("UICorner", { CornerRadius = UDim.new(1, 0) }, o)
	return o
end
function K.stroke(o: Instance, color: Color3?, th: number?, transp: number?)
	K.new("UIStroke", { Color = color or K.C.ink, Thickness = th or 1.5, Transparency = transp or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	return o
end
function K.pad(o: Instance, p: number, py: number?)
	K.new("UIPadding", { PaddingLeft = UDim.new(0, p), PaddingRight = UDim.new(0, p), PaddingTop = UDim.new(0, py or p), PaddingBottom = UDim.new(0, py or p) }, o)
	return o
end
function K.list(o: Instance, gap: number?, horizontal: boolean?, align: Enum.HorizontalAlignment?)
	return K.new("UIListLayout", {
		Padding = UDim.new(0, gap or 6),
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		VerticalAlignment = horizontal and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top,
	}, o)
end
function K.grid(o: Instance, cellW: number, cellH: number, gap: number?)
	return K.new("UIGridLayout", { CellSize = UDim2.fromOffset(cellW, cellH), CellPadding = UDim2.fromOffset(gap or 8, gap or 8), SortOrder = Enum.SortOrder.LayoutOrder }, o)
end

local order = 0
local function nextOrder()
	order += 1
	return order
end

function K.frame(parent: Instance?, props: { [string]: any }?)
	local f = K.new("Frame", { BackgroundColor3 = K.C.olive2, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = nextOrder() }, parent)
	set(f, props)
	return f
end
-- bloco que cresce com o conteúdo (vertical)
function K.auto(parent: Instance?, gap: number?, props: { [string]: any }?)
	local f = K.frame(parent, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.list(f, gap or 6)
	set(f, props)
	return f
end
function K.row(parent: Instance?, gap: number?, h: number?)
	local f = K.frame(parent, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h or 0), AutomaticSize = h and Enum.AutomaticSize.None or Enum.AutomaticSize.Y })
	local l = K.list(f, gap or 6, true)
	l.Wraps = true
	return f
end
function K.label(parent: Instance?, text: string, size: number?, props: { [string]: any }?)
	local l = K.new("TextLabel", {
		BackgroundTransparency = 1, Text = text, TextColor3 = K.C.paper, Font = K.BODY, TextSize = size or 15,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, RichText = true, LayoutOrder = nextOrder(),
	}, parent)
	set(l, props)
	return l
end
function K.h(parent: Instance?, text: string, size: number?)
	-- título de seção: dourado-claro com contorno escuro (lê bem sobre qualquer fundo)
	return K.label(parent, text, size or 20, { Font = K.HEAD, TextColor3 = K.C.khaki, TextStrokeColor3 = Color3.fromHex("#1a1206"), TextStrokeTransparency = 0.45 })
end

-- botões: cor base, cor do texto e da borda (o degradê de "vidro" escurece a metade de baixo)
K.STYLES = {
	gold = { bg = Color3.fromHex("#ffd25e"), fg = Color3.fromHex("#3a2406"), edge = Color3.fromHex("#8a5410") },
	red = { bg = Color3.fromHex("#e44c3e"), fg = K.C.paper, edge = Color3.fromHex("#6a140f") },
	green = { bg = Color3.fromHex("#5cb847"), fg = K.C.paper, edge = Color3.fromHex("#1f4f16") },
	ghost = { bg = Color3.fromHex("#4f74a6"), fg = K.C.paper, edge = Color3.fromHex("#14223c") },
	blue = { bg = Color3.fromHex("#3d8ee0"), fg = K.C.paper, edge = Color3.fromHex("#123a6a") },
	gem = { bg = Color3.fromHex("#2ea6cf"), fg = K.C.paper, edge = Color3.fromHex("#0d4760") },
}
-- degradê de "vidro": metade de cima clara, corte suave e base mais escura (multiplica a cor de fundo)
K.GLASS = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.46, Color3.fromRGB(232, 232, 232)),
	ColorSequenceKeypoint.new(0.54, Color3.fromRGB(196, 196, 196)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 150, 150)),
})
-- botão principal: ouro em degradê vertical (claro em cima, âmbar queimado embaixo)
K.GLASS_GOLD = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 252, 240)), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(252, 236, 205)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(238, 204, 150)), ColorSequenceKeypoint.new(1, Color3.fromRGB(206, 150, 92)),
})
-- botão secundário: azul metálico (reflexo claro no alto, corte e base escura)
K.GLASS_METAL = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)), ColorSequenceKeypoint.new(0.4, Color3.fromRGB(222, 232, 242)),
	ColorSequenceKeypoint.new(0.52, Color3.fromRGB(178, 190, 206)), ColorSequenceKeypoint.new(1, Color3.fromRGB(132, 144, 166)),
})
K.BUTTON_GRAD = { gold = K.GLASS_GOLD, ghost = K.GLASS_METAL, blue = K.GLASS_METAL, gem = K.GLASS_METAL } :: { [string]: ColorSequence }
-- metal dourado (molduras, aros e medalhões): fundo branco + este degradê
K.GOLD = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("#fff1b8")), ColorSequenceKeypoint.new(0.35, Color3.fromHex("#f2c14e")),
	ColorSequenceKeypoint.new(0.7, Color3.fromHex("#b9801f")), ColorSequenceKeypoint.new(1, Color3.fromHex("#7a4c10")),
})
function K.gold(o: Instance, rot: number?)
	(o :: any).BackgroundColor3 = Color3.new(1, 1, 1)
	K.new("UIGradient", { Name = "Metal", Rotation = rot or 90, Color = K.GOLD }, o)
	return o
end
-- painel azul-petróleo com degradê vertical (claro em cima); cores azul-marinho antigas passam pelo tema
function K.navy(o: Instance, top: string?, bottom: string?)
	(o :: any).BackgroundColor3 = Color3.new(1, 1, 1)
	K.new("UIGradient", { Name = "Fundo", Rotation = 90, Color = ColorSequence.new(petrol(Color3.fromHex(top or "#1d4a62")), petrol(Color3.fromHex(bottom or "#0b2230"))) }, o)
	return o
end
-- texto com contorno (números do topo, rótulos sobre a cidade)
function K.outline(l: Instance, color: Color3?, t: number?)
	(l :: any).TextStrokeColor3 = color or Color3.fromHex("#0a0f1a");
	(l :: any).TextStrokeTransparency = t or 0.2
	return l
end
-- animações curtas de interface
function K.tween(o: Instance, t: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end
function K.scale(o: Instance): UIScale
	local s = o:FindFirstChildOfClass("UIScale")
	if not s then
		s = K.new("UIScale", { Name = "Anim" }, o)
	end
	return s :: UIScale
end
-- "salta" para o tamanho normal (abrir janela, recompensa)
function K.pop(o: Instance, from: number?, t: number?)
	local s = K.scale(o)
	s.Scale = from or 0.85
	K.tween(s, t or 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
end
-- botão afunda ao toque e volta com mola
local function squish(b: GuiButton)
	b.InputBegan:Connect(function(io: InputObject)
		local ty = io.UserInputType
		if ty == Enum.UserInputType.MouseButton1 or ty == Enum.UserInputType.Touch then
			K.tween(K.scale(b), 0.08, { Scale = 0.92 })
		end
	end)
	b.InputEnded:Connect(function(io: InputObject)
		local ty = io.UserInputType
		if ty == Enum.UserInputType.MouseButton1 or ty == Enum.UserInputType.Touch then
			K.tween(K.scale(b), 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
end
K.squish = squish

function K.button(parent: Instance?, text: string, style: string?, onClick: (() -> ())?, props: { [string]: any }?)
	local st = K.STYLES[style or "gold"] or K.STYLES.gold
	local b = K.new("TextButton", {
		Text = text, Font = K.BOLD, TextSize = 15, TextColor3 = st.fg, BackgroundColor3 = st.bg, AutoButtonColor = true,
		Size = UDim2.new(0, 0, 0, 36), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = nextOrder(), RichText = true,
	}, parent)
	K.corner(b, 9)
	K.pad(b, 12, 4)
	-- borda escura da mesma cor (relevo) + degradê de vidro; trocar a cor depois continua funcionando
	K.new("UIStroke", { Name = "Borda", Color = st.edge or Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	K.new("UIGradient", { Name = "Volume", Rotation = 90, Color = K.BUTTON_GRAD[style or "gold"] or K.GLASS }, b)
	if st.fg == K.C.paper then
		b.TextStrokeColor3 = st.edge or Color3.new(0, 0, 0)
		b.TextStrokeTransparency = 0.35
	end
	-- arte pintada (se já enviada): o botão veste a textura do estilo e troca junto quando a cor muda
	if Art.skin(b, Art.BUTTON[style or "gold"] or "ui_botao_ouro", 0.5) then
		b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
			local pele = b:FindFirstChild("Pele")
			if not (pele and pele:IsA("ImageLabel")) or b:GetAttribute("Apagado") then
				return
			end
			local c, best, bestD = b.BackgroundColor3, "gold", math.huge
			for k, s0 in K.STYLES do
				local d = (c.R - s0.bg.R) ^ 2 + (c.G - s0.bg.G) ^ 2 + (c.B - s0.bg.B) ^ 2
				if d < bestD then
					best, bestD = k, d
				end
			end
			pele.Image = Art.id(Art.BUTTON[best]) or pele.Image
			b.BackgroundTransparency = 1
		end)
	end
	set(b, props)
	if onClick then
		squish(b)
		local busy = false
		b.Activated:Connect(function()
			if busy then
				return
			end
			if K.onPress then
				K.onPress(b)
			end
			busy = true
			task.spawn(function()
				onClick()
				busy = false
			end)
		end)
	end
	return b
end
function K.disable(b: GuiButton, why: string?)
	b.Active = false
	b.AutoButtonColor = false
	-- cinza-azulado apagado (o degradê de vidro continua dando volume)
	b.BackgroundColor3 = Color3.fromHex("#5d6a80")
	b.BackgroundTransparency = 0.25
	local vol = b:FindFirstChild("Volume")
	if vol and vol:IsA("UIGradient") then
		vol.Color = K.GLASS
	end
	if b:IsA("TextButton") then
		b.TextColor3 = Color3.fromHex("#d6dbe4")
		b.TextStrokeTransparency = 0.6
	end
	local st = b:FindFirstChild("Borda")
	if st and st:IsA("UIStroke") then
		st.Color = Color3.fromHex("#2a3242")
	end
	local pele = b:FindFirstChild("Pele")
	if pele and pele:IsA("ImageLabel") then
		b:SetAttribute("Apagado", true)
		pele.Image = Art.id("ui_botao_cinza") or pele.Image
		pele.ImageColor3 = Color3.fromHex("#a3abb8")
		b.BackgroundTransparency = 1
	end
	if why and b:IsA("TextButton") then
		b.Text = why
	end
	return b
end

function K.bar(parent: Instance?, frac: number, color: Color3?, h: number?)
	local hh = h or 8
	local bg = K.frame(parent, { Size = UDim2.new(1, 0, 0, hh), BackgroundColor3 = Color3.fromHex("#0a1120") })
	K.corner(bg, math.ceil(hh / 2))
	K.stroke(bg, Color3.fromHex("#c8922e"), 1, 0.55)
	local fg = K.frame(bg, { Size = UDim2.new(math.clamp(frac, 0, 1), 0, 1, 0), BackgroundColor3 = color or K.C.gold })
	K.corner(fg, math.ceil(hh / 2))
	-- brilho de vidro na parte cheia
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(225, 225, 225)), ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 140, 140)),
	}) }, fg)
	return bg, fg
end

-- linha de custos; fica vermelho o que falta
function K.costs(parent: Instance?, cost, s)
	local r = K.row(parent, 10)
	for _, res in { "food", "steel", "oil", "gold", "gems" } do
		local v = cost[res]
		if v and v > 0 then
			local have = if res == "gems" then s.gems else s.res[res]
			local enough = have >= v
			K.label(r, Data.RES_ICON[res] .. " " .. U.fmt(v), 15, {
				Size = UDim2.new(0, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.X, TextWrapped = false,
				TextColor3 = enough and K.C.paper or Color3.fromHex("#ff8a7a"), Font = K.BOLD,
			})
		end
	end
	return r
end
-- lista de recompensas
function K.rewardText(rew): string
	local parts = {}
	for _, res in { "gems", "food", "steel", "oil", "gold" } do
		if rew[res] and rew[res] > 0 then
			table.insert(parts, Data.RES_ICON[res] .. " " .. U.fmt(rew[res]))
		end
	end
	if rew.items then
		local keys = {}
		for k in rew.items do
			table.insert(keys, k)
		end
		table.sort(keys, function(a, b)
			return (Data.ITEMS[a].order or 0) < (Data.ITEMS[b].order or 0)
		end)
		for _, k in keys do
			table.insert(parts, rew.items[k] .. "× " .. Data.ITEMS[k].name)
		end
	end
	return table.concat(parts, "  ·  ")
end

-- recompensa em quadradinhos (ícone grande + quantidade), para ofertas e baús
local ITEM_ICON = { speed = "⏱️", xp = "📘", token = "📜", shield = "🛡️", tp = "📍", tpr = "🎲", boost = "📯", merit = "🏅" }
local function shortItem(it): string
	if it.kind == "speed" then
		local sec = it.sec
		return sec >= 3600 and (math.floor(sec / 3600) .. " h") or (math.floor(sec / 60) .. " min")
	elseif it.kind == "xp" then
		return "+" .. U.fmt(it.amt) .. " XP"
	elseif it.kind == "token" then
		return "Convocação"
	elseif it.kind == "shield" then
		return "Escudo " .. (it.sec >= 3600 and (math.floor(it.sec / 3600) .. " h") or (math.floor(it.sec / 60) .. " min"))
	elseif it.kind == "res" then
		return U.fmt(it.amt)
	elseif it.kind == "boost" then
		return (it.stat == "def" and "Defesa +" or "Ataque +") .. math.floor((it.pct or 0.2) * 100 + 0.5) .. "%"
	elseif it.kind == "merit" then
		return "Mérito"
	end
	return it.name
end
K.shortItem = shortItem
function K.itemIcon(it): string
	return it.kind == "res" and Data.RES_ICON[it.res] or ITEM_ICON[it.kind] or "📦"
end
-- cor da insígnia de cada recurso e tipo de item (K.icon)
local RES_THEME = { gems = "gem", food = "base", steel = "steel", oil = "navy", gold = "economy" }
local ITEM_THEME = { speed = "blue", xp = "games", token = "rose", shield = "teal", tp = "gold", tpr = "games", boost = "red", merit = "gold" }
K.RES_THEME = RES_THEME
function K.itemTheme(it): string
	return it.kind == "res" and RES_THEME[it.res] or ITEM_THEME[it.kind] or "navy"
end
function K.rewardTiles(parent: Instance?, rew, size: number?)
	local w = size or 64
	local box = K.frame(parent, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.grid(box, w, w - 4, 6)
	local n = 0
	local function tile(icon: string, cap: string, count: string?, theme: string?)
		n += 1
		-- medalhão: azul com brilho em cima e aro dourado
		local t = K.new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = n }, box)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#3a5a8e"), Color3.fromHex("#14213a")) }, t)
		K.corner(t, 10)
		K.stroke(t, K.C.gold, 1.5, 0.25)
		K.icon(t, icon, math.floor(w * 0.5), theme, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2) })
		local capL = K.new("TextLabel", { Position = UDim2.new(0, 2, 0.58, 0), Size = UDim2.new(1, -4, 0.4, 0), BackgroundTransparency = 1, Text = cap, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.3, TextWrapped = w >= 56 and (utf8.len(cap) or 0) <= 9, TextScaled = w < 56 or (utf8.len(cap) or 0) > 9 }, t)
		K.new("UITextSizeConstraint", { MaxTextSize = math.max(11, math.floor(w * 0.18)) }, capL)
		if count then
			local c = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = K.C.red, Text = count, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, ZIndex = 3 }, t)
			K.corner(c, 6)
			K.stroke(c, Color3.fromHex("#ffe7a0"), 1, 0.2)
			K.pad(c, 4, 0)
		end
	end
	for _, res in { "gems", "food", "steel", "oil", "gold" } do
		if rew[res] and rew[res] > 0 then
			tile(Data.RES_ICON[res], U.fmt(rew[res]), nil, RES_THEME[res])
		end
	end
	if rew.items then
		local keys = {}
		for k in rew.items do
			table.insert(keys, k)
		end
		table.sort(keys, function(a, b)
			return (Data.ITEMS[a].order or 0) < (Data.ITEMS[b].order or 0)
		end)
		for _, k in keys do
			local it = Data.ITEMS[k]
			local icon = it.kind == "res" and Data.RES_ICON[it.res] or ITEM_ICON[it.kind] or "📦"
			local cnt = rew.items[k]
			tile(icon, shortItem(it), cnt > 1 and ("×" .. cnt) or nil, K.itemTheme(it))
		end
	end
	-- fragmentos de um comandante exclusivo (trilha premium do Passe)
	if type(rew.frag) == "number" and rew.frag > 0 and type(rew.fragHero) == "string" then
		local h = Data.heroById(rew.fragHero)
		tile("🧩", h and (string.match(h.name, "(%S+)$") or h.name) or "Fragmentos", "×" .. rew.frag, "rose")
	end
	return box
end
-- quanto o pacote vale em Diamantes (itens pelo preço da loja, recursos pela troca dos itens de recurso)
function K.gemValue(rew): number
	local v = rew.gems or 0
	v += (rew.food or 0) / 100 + (rew.steel or 0) / 100 + (rew.oil or 0) / 40 + (rew.gold or 0) / 12.5
	for k, n in rew.items or {} do
		local it = Data.ITEMS[k]
		v += (it and it.price or 0) * n
	end
	return v
end

-- relevo dos cartões: friso claro no alto (chanfro), corpo levemente mais escuro embaixo
K.CARD = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.04, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.1, Color3.fromRGB(232, 232, 232)), ColorSequenceKeypoint.new(1, Color3.fromRGB(188, 188, 188)),
})
function K.card(parent: Instance?, color: Color3?)
	local c = K.frame(parent, { BackgroundColor3 = color or K.C.olive2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.corner(c, 10)
	K.pad(c, 10, 8)
	K.list(c, 6)
	-- fio dourado e leve relevo (claro em cima); o degradê multiplica, então a cor pode mudar depois
	K.new("UIStroke", { Name = "Borda", Color = Color3.fromHex("#d9a843"), Thickness = 1.2, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, c)
	K.new("UIGradient", { Name = "Volume", Rotation = 90, Color = K.CARD }, c)
	return c
end

-- contorno dourado pulsando (chama atenção sem mudar a cor do botão)
function K.glow(o: GuiObject)
	local st = o:FindFirstChildOfClass("UIStroke") or K.new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	st.Color = Color3.fromHex("#ffd76a")
	st.Thickness = 2.5
	st.Transparency = 0.8
	local t = TweenService:Create(st, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0 })
	t:Play()
	if o:IsA("TextButton") then
		K.shine(o)
	end
	return t
end
function K.pulse(o: GuiObject)
	local t = TweenService:Create(o, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundColor3 = K.C.gold })
	t:Play()
	return t
end

-- faixa de luz passando (ofertas e prêmios prontos); só em objetos sem layout de filhos
function K.shine(o: GuiObject, period: number?)
	if o:FindFirstChild("Brilho") or o:FindFirstChildOfClass("UIListLayout") or o:FindFirstChildOfClass("UIGridLayout") then
		return nil
	end
	local f = K.new("Frame", { Name = "Brilho", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = o.ZIndex, Active = false }, o)
	local cr = o:FindFirstChildOfClass("UICorner")
	if cr then
		K.new("UICorner", { CornerRadius = cr.CornerRadius }, f)
	end
	local g = K.new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1),
	}) }, f)
	local t = TweenService:Create(g, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, period or 2.2), { Offset = Vector2.new(1, 0) })
	t:Play()
	return t
end
-- "batida" de novidade: cresce e volta devagar, sem parar (use num filho, não no botão que afunda ao toque)
function K.beat(o: GuiObject, amt: number?)
	local s = K.scale(o)
	s.Scale = 1
	local t = TweenService:Create(s, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1 + (amt or 0.08) })
	t:Play()
	return t
end
-- moldura dourada chanfrada: aro de metal, filete interno e tachas em losango nos cantos (poucos objetos)
function K.ornate(o: GuiObject, radius: number?, z: number?)
	local r = radius or 12
	local zz = z or (o.ZIndex + 2)
	K.new("UIStroke", { Name = "Borda", Color = Color3.fromHex("#e9b949"), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	local inner = K.new("Frame", { Name = "Filete", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1, ZIndex = zz, Active = false }, o)
	K.corner(inner, math.max(2, r - 4))
	K.new("UIStroke", { Color = Color3.fromHex("#f6d27a"), Thickness = 1.2, Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inner)
	for i, ap in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		local d = K.new("Frame", { Name = "Tacha" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(ap.X, ap.X == 0 and 3 or -3, ap.Y, ap.Y == 0 and 3 or -3), Size = UDim2.fromOffset(13, 13), Rotation = 45, ZIndex = zz + 1, Active = false }, o)
		K.gold(d, 135)
		K.new("UIStroke", { Color = Color3.fromHex("#4a2c08"), Thickness = 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, d)
	end
	return o
end
-- fita de título (vermelha com borda dourada e pontas dobradas); devolve o texto. notch = cor do fundo atrás das pontas
function K.ribbon(parent: Instance?, text: string, props: { [string]: any }?, color: string?, notch: string?)
	local base = Color3.fromHex(color or "#c8382e")
	local l = K.new("TextLabel", {
		Name = "Fita", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Color3.new(1, 1, 1), Text = text, Font = K.HEAD, TextSize = 22, TextColor3 = Color3.fromHex("#fff4d6"),
		TextStrokeColor3 = Color3.fromHex("#3a0d08"), TextStrokeTransparency = 0.25, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = nextOrder(),
	}, parent)
	K.new("UIGradient", { Name = "Volume", Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, base:Lerp(Color3.new(1, 1, 1), 0.18)), ColorSequenceKeypoint.new(0.5, base), ColorSequenceKeypoint.new(1, base:Lerp(Color3.new(0, 0, 0), 0.4)),
	}) }, l)
	K.corner(l, 5)
	K.pad(l, 28, 0)
	K.new("UIStroke", { Name = "Borda", Color = Color3.fromHex("#f2c14e"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, l)
	-- pontas: pedaços mais escuros colados na faixa, um pouco abaixo, com corte em "V" na ponta
	for _, side in { -1, 1 } do
		local tail = K.new("Frame", {
			Name = "Ponta", AnchorPoint = Vector2.new(side < 0 and 1 or 0, 0.5), Position = UDim2.new(side < 0 and 0 or 1, side * 28, 0.5, 5), -- 28 = recuo interno
			Size = UDim2.fromOffset(24, 26), BackgroundColor3 = base:Lerp(Color3.new(0, 0, 0), 0.42), BorderSizePixel = 0, ZIndex = l.ZIndex, ClipsDescendants = true,
		}, l)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)) }, tail)
		K.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(side < 0 and 0 or 1, 0, 0.5, 0), Size = UDim2.fromOffset(17, 17), Rotation = 45,
			BackgroundColor3 = Color3.fromHex(notch or "#1f3456"), BorderSizePixel = 0, ZIndex = l.ZIndex,
		}, tail)
	end
	if (color == nil or color == "#c8382e") and Art.skin(l, "ui_fita", 0.75) then
		for _, c in l:GetChildren() do
			if c.Name == "Ponta" or c:IsA("UICorner") then
				c:Destroy()
			end
		end
		-- o texto fica só sobre o corpo vermelho: recuo maior que as pontas e dobras da textura
		local pad = l:FindFirstChildOfClass("UIPadding")
		if pad then
			pad.PaddingLeft = UDim.new(0, 34)
			pad.PaddingRight = UDim.new(0, 34)
		end
	end
	set(l, props)
	return l
end
K.Art = Art
-- ícone num medalhão redondo com aro dourado
function K.medal(parent: Instance?, icon: string, size: number, color: string?, props: { [string]: any }?)
	local ring = K.new("Frame", { Name = "Medalhao", Size = UDim2.fromOffset(size, size), LayoutOrder = nextOrder() }, parent)
	K.gold(ring, 135)
	K.round(ring)
	K.new("UIStroke", { Color = Color3.fromHex("#3a2406"), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
	local base = Color3.fromHex(color or "#2e4a78")
	local core = K.new("Frame", { Name = "Centro", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = ring.ZIndex }, ring)
	K.round(core)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(base:Lerp(Color3.new(1, 1, 1), 0.25), base:Lerp(Color3.new(0, 0, 0), 0.4)) }, core)
	K.new("UIStroke", { Color = Color3.fromHex("#2e1a04"), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, core)
	-- luz no centro e reflexo de vidro no alto (o mesmo acabamento de K.icon)
	local halo = K.new("Frame", { Name = "Luz", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.7, 0.7), BackgroundColor3 = base:Lerp(Color3.new(1, 1, 1), 0.6), BackgroundTransparency = 0.74, BorderSizePixel = 0, ZIndex = 1, Active = false }, core)
	K.round(halo)
	local gl = K.new("Frame", { Name = "Vidro", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.05, 0), Size = UDim2.fromScale(0.78, 0.44), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 1, Active = false }, core)
	K.round(gl)
	K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.5, 1) }, gl)
	K.new("TextLabel", { Name = "Icone", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = icon, TextSize = math.floor(size * 0.52), Font = K.BOLD, TextColor3 = K.C.paper, ZIndex = 2 }, core)
	set(ring, props)
	return ring
end

-- brasão da aliança: escudo com a sigla; a cor sai da própria sigla (sempre a mesma)
local EMBLEM = { "#8b2f2a", "#2f4f7a", "#3f6b35", "#6b4a8a", "#8a6a2a", "#2f6b6b", "#7a3355", "#4a4a4a" }
function K.emblem(parent: Instance?, tag: string, size: number, props: { [string]: any }?)
	local hsh = 7
	for i = 1, #tag do
		hsh = (hsh * 31 + string.byte(tag, i)) % 9973
	end
	local col = Color3.fromHex(EMBLEM[hsh % #EMBLEM + 1])
	local e = K.new("Frame", { Size = UDim2.fromOffset(size, size * 1.15), BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = nextOrder() }, parent)
	K.new("UICorner", { CornerRadius = UDim.new(0.32, 0) }, e)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(col:Lerp(Color3.new(1, 1, 1), 0.18), col:Lerp(Color3.new(0, 0, 0), 0.45)) }, e)
	K.stroke(e, K.C.gold, math.max(1.5, size / 28), 0)
	-- faixa diagonal e estrela
	K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1.3, 0, 0.16, 0), Rotation = -32, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, BorderSizePixel = 0 }, e)
	K.new("TextLabel", { Size = UDim2.new(1, 0, 0.3, 0), Position = UDim2.fromScale(0, 0.04), BackgroundTransparency = 1, Text = "★", TextScaled = true, Font = K.BOLD, TextColor3 = K.C.gold, ZIndex = 2 }, e)
	K.new("TextLabel", { Name = "Tag", Size = UDim2.new(0.9, 0, 0.42, 0), Position = UDim2.fromScale(0.05, 0.36), BackgroundTransparency = 1, Text = tag, TextScaled = true, Font = K.HEAD, TextColor3 = K.C.paper, ZIndex = 2 }, e)
	e.ClipsDescendants = true
	set(e, props)
	return e
end

function K.hex(c: string): Color3
	return Color3.fromHex(c)
end

-- ---------- acabamentos do HUD e da loja (cartoon "metal e vidro") ----------
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
-- degradê vertical de uma cor: clara em cima, escura embaixo
function K.shade(o: Instance, base: Color3, light: number?, dark: number?, rot: number?)
	(o :: any).BackgroundColor3 = WHITE
	K.new("UIGradient", { Name = "Volume", Rotation = rot or 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, base:Lerp(WHITE, light or 0.3)), ColorSequenceKeypoint.new(0.5, base), ColorSequenceKeypoint.new(1, base:Lerp(BLACK, dark or 0.45)),
	}) }, o)
	return o
end
-- reflexo de vidro: meia-lua clara no alto, sumindo para baixo
function K.gloss(parent: Instance, h: number?, alpha: number?, z: number?)
	local g = K.new("Frame", { Name = "Vidro", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.04, 0), Size = UDim2.new(0.78, 0, h or 0.46, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z or 1, Active = false }, parent)
	K.round(g)
	K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(alpha or 0.45, 1) }, g)
	return g
end
-- medalhão redondo: aro escuro, anel de ouro, chanfro invertido e miolo colorido de vidro; devolve (aro, miolo)
function K.medallion(parent: Instance?, size: number, color: string?, props: { [string]: any }?): (Frame, Frame)
	local rim = K.new("Frame", { Name = "Medalha", Size = UDim2.fromOffset(size, size), BackgroundColor3 = Color3.fromHex("#1a1004"), BorderSizePixel = 0, LayoutOrder = nextOrder() }, parent)
	K.round(rim)
	local ring = K.new("Frame", { Name = "Aro", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -2, 1, -2), BorderSizePixel = 0, Active = false }, rim)
	K.gold(ring, 135)
	K.round(ring)
	local bevel = K.new("Frame", { Name = "Chanfro", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(math.floor(size * 0.86), math.floor(size * 0.86)), BackgroundColor3 = WHITE, BorderSizePixel = 0, Active = false }, rim)
	K.new("UIGradient", { Rotation = -45, Color = K.GOLD }, bevel)
	K.round(bevel)
	local core = K.new("Frame", { Name = "Miolo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(math.floor(size * 0.74), math.floor(size * 0.74)), BorderSizePixel = 0, Active = false }, rim)
	K.round(core)
	K.shade(core, Color3.fromHex(color or "#33507e"), 0.35, 0.5)
	K.new("UIStroke", { Color = Color3.fromHex("#3a2406"), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, core)
	-- luz no centro (o ícone "acende") e sombra oval embaixo dele
	local base = Color3.fromHex(color or "#33507e")
	local halo = K.new("Frame", { Name = "Luz", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.7, 0.7), BackgroundColor3 = base:Lerp(WHITE, 0.6), BackgroundTransparency = 0.72, BorderSizePixel = 0, Active = false }, core)
	K.round(halo)
	if size >= 30 then
		local cs = K.new("Frame", { Name = "SombraIcone", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.fromScale(0.56, 0.13), BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, BorderSizePixel = 0, Active = false }, core)
		K.round(cs)
	end
	K.gloss(core, 0.46, 0.5)
	set(rim, props)
	return rim, core
end

-- ---------- insígnia de ícone (estilo jogo de estratégia: aro de ouro chanfrado, miolo de vidro colorido) ----------
-- temas por assunto: guerra vermelha, minijogos roxa, eventos dourada, base verde, economia âmbar...
K.ICON_THEMES = {
	war = "#c43a2c", games = "#7b4bc8", events = "#e0961c", base = "#3e9440", economy = "#cf8a1d", blue = "#2f72c4", gem = "#2a9fd6",
	navy = "#34507e", teal = "#1f8d86", rose = "#c4407a", steel = "#5d7090", gold = "#d9a22a", locked = "#4d5566", red = "#c8382e", green = "#4f9e3a",
}
local STEEL = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("#f2f5fa")), ColorSequenceKeypoint.new(0.35, Color3.fromHex("#b9c3d2")),
	ColorSequenceKeypoint.new(0.7, Color3.fromHex("#76839a")), ColorSequenceKeypoint.new(1, Color3.fromHex("#444e60")),
})
local function iconColor(theme: string?): Color3
	if theme and string.sub(theme, 1, 1) == "#" then
		return Color3.fromHex(theme)
	end
	return Color3.fromHex(K.ICON_THEMES[theme or "navy"] or K.ICON_THEMES.navy)
end
-- estrelinhas que piscam (prêmio pronto, item raro)
local function sparkle(parent: Instance, x: number, y: number, sz: number, z: number, delay: number)
	local l = K.new("TextLabel", { Name = "Faisca", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(sz, sz), BackgroundTransparency = 1, Text = "✦", Font = K.BOLD, TextSize = sz,
		TextColor3 = Color3.fromHex("#fff6c8"), TextStrokeColor3 = Color3.fromHex("#a8640e"), TextTransparency = 0.85, TextStrokeTransparency = 1, ZIndex = z, Active = false }, parent)
	TweenService:Create(l, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, delay), { TextTransparency = 0, TextStrokeTransparency = 0.35 }):Play()
	return l
end
-- K.icon(pai, emoji, tamanho, tema, props, opções) → (insígnia, rótulo do emoji)
-- camadas: sombra no chão, brilho dourado (pronto), aro de metal com contorno escuro, chanfro invertido,
-- miolo em degradê do tema com luz no centro, sombra oval sob o emoji, reflexo de vidro e luz de borda embaixo.
-- shape "disc" (redondo, padrão) ou "tile" (quadrado arredondado: inventário, missões). O emoji fica num rótulo que dá para trocar depois.
export type IconOpts = { shape: string?, ready: boolean?, locked: boolean?, z: number?, emoji: number? }
function K.icon(parent: Instance?, emoji: string, size: number, theme: string?, props: { [string]: any }?, opts: IconOpts?): (Frame, TextLabel)
	local o: IconOpts = opts or {}
	local z = o.z or 1
	local tile = o.shape == "tile"
	local locked = o.locked == true
	local base = if locked then Color3.fromHex(K.ICON_THEMES.locked) else iconColor(theme)
	local function shape(f: Instance, sz: number)
		if tile then
			K.corner(f, math.max(4, math.floor(sz * 0.24)))
		else
			K.round(f)
		end
	end
	local h = K.new("Frame", { Name = "Insignia", Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z, LayoutOrder = nextOrder() }, parent)
	-- sombra projetada no chão
	local drop = math.max(2, math.floor(size * 0.05))
	local sh = K.new("Frame", { Name = "Sombra", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, drop), Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = z, Active = false }, h)
	shape(sh, size)
	-- pronto: auréola dourada pulsando atrás do aro
	if o.ready and not locked then
		local aura = K.new("Frame", { Name = "Aura", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 8), BackgroundColor3 = Color3.fromHex("#ffd76a"), BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = z, Active = false }, h)
		shape(aura, size + 8)
		TweenService:Create(aura, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.5 }):Play()
	end
	-- aro de metal (ouro; aço quando bloqueado) com contorno escuro
	local rim = K.new("Frame", { Name = "Aro", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z + 1, Active = false }, h)
	K.new("UIGradient", { Name = "Metal", Rotation = 135, Color = if locked then STEEL else K.GOLD }, rim)
	shape(rim, size)
	K.new("UIStroke", { Color = Color3.fromHex(if locked then "#1c2230" else "#2e1a04"), Thickness = math.max(1, size / 44), Transparency = 0.05, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, rim)
	-- chanfro: o mesmo metal com a luz invertida (dá a borda "cunhada")
	local bevS = size - 2 * math.max(2, math.floor(size * 0.06 + 0.5))
	local bevel = K.new("Frame", { Name = "Chanfro", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(bevS, bevS), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z + 1, Active = false }, rim)
	K.new("UIGradient", { Rotation = -45, Color = if locked then STEEL else K.GOLD }, bevel)
	shape(bevel, bevS)
	-- miolo de vidro colorido
	local coreS = size - 2 * math.max(if size < 34 then 3 else 4, math.floor(size * 0.12 + 0.5))
	local core = K.new("Frame", { Name = "Miolo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(coreS, coreS), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z + 2, Active = false }, rim)
	K.new("UIGradient", { Name = "Volume", Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, base:Lerp(WHITE, 0.42)), ColorSequenceKeypoint.new(0.45, base), ColorSequenceKeypoint.new(1, base:Lerp(BLACK, 0.58)),
	}) }, core)
	shape(core, coreS)
	K.new("UIStroke", { Color = Color3.fromHex("#1a0f02"), Thickness = math.max(1, size / 50), Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, core)
	-- luz no centro em dois anéis (parece um brilho radial)
	for i, f in { 0.86, 0.56 } do
		local l = K.new("Frame", { Name = "Luz", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromScale(f, f), BackgroundColor3 = base:Lerp(WHITE, 0.7), BackgroundTransparency = if i == 1 then 0.8 else 0.7, BorderSizePixel = 0, ZIndex = z + 1, Active = false }, core)
		K.round(l)
	end
	-- sombra oval sob o emoji (dá volume, como se ele flutuasse)
	local cs = K.new("Frame", { Name = "SombraIcone", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.83), Size = UDim2.fromScale(0.62, 0.14), BackgroundColor3 = BLACK, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = z + 2, Active = false }, core)
	K.round(cs)
	-- reflexo de vidro no alto e luz de borda embaixo
	local gl = K.new("Frame", { Name = "Vidro", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, math.max(1, math.floor(coreS * 0.05))), Size = UDim2.fromScale(0.8, 0.44), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z + 2, Active = false }, core)
	shape(gl, coreS)
	K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.42, 1) }, gl)
	local rl = K.new("Frame", { Name = "LuzBorda", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -1), Size = UDim2.fromScale(0.6, 0.18), BackgroundColor3 = base:Lerp(WHITE, 0.55), BorderSizePixel = 0, ZIndex = z + 2, Active = false }, core)
	K.round(rl)
	K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.55) }, rl)
	-- o emoji ocupa quase todo o miolo
	local es = o.emoji or math.floor(coreS * 0.72)
	local lab = K.new("TextLabel", { Name = "Emoji", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -1), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = emoji, TextSize = es, Font = K.BOLD,
		TextColor3 = K.C.paper, TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.5, TextTransparency = if locked then 0.4 else 0, ZIndex = z + 3, Active = false }, core)
	-- ícone 3D pintado no lugar do emoji (se a arte já foi enviada): um pouco maior que o miolo, "saltando" do aro
	local arte = Art.image(core, Art.EMOJI[emoji], {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(1.22, 1.22), ZIndex = z + 3,
		ImageTransparency = if locked then 0.45 else 0,
	})
	if arte then
		lab.TextTransparency = 1
		lab.TextStrokeTransparency = 1
		cs.Visible = false
		-- casa quadrada (inventário, missões): veste a casa de item pintada no lugar do aro e do vidro
		if tile and Art.has("ui_casa") then
			for _, o2 in { rim, bevel, core } do
				o2.BackgroundTransparency = 1
				for _, c in o2:GetChildren() do
					if c:IsA("UIGradient") or c:IsA("UIStroke") or (c:IsA("Frame") and c ~= bevel and c ~= core) then
						c:Destroy()
					end
				end
			end
			Art.skin(rim, if locked then "ui_casa_roxa" else "ui_casa", math.clamp(size / 80, 0.4, 1))
			arte.Size = UDim2.fromScale(1.12, 1.12)
		end
	end
	if o.ready and not locked then
		sparkle(h, 0.86, 0.12, math.max(9, math.floor(size * 0.26)), z + 4, 0)
		sparkle(h, 0.1, 0.78, math.max(7, math.floor(size * 0.16)), z + 4, 0.5)
	end
	set(h, props)
	return h, lab
end
-- selo de aviso: bolinha vermelha com borda branca e "!" (a bolinha é o próprio Frame; ligue com .Visible)
function K.alertDot(parent: Instance?, size: number?, props: { [string]: any }?): Frame
	local sz = size or 16
	local d = K.new("Frame", { Name = "Aviso", Size = UDim2.fromOffset(sz, sz), BorderSizePixel = 0, Visible = false, ZIndex = 6 }, parent)
	K.round(d)
	K.shade(d, Color3.fromHex("#e0362b"), 0.35, 0.35)
	K.new("UIStroke", { Color = WHITE, Thickness = 1.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, d)
	K.new("TextLabel", { Name = "Marca", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "!", Font = K.BOLD, TextSize = math.floor(sz * 0.72), TextColor3 = WHITE, ZIndex = 7, TextStrokeColor3 = Color3.fromHex("#5a0a06"), TextStrokeTransparency = 0.4 }, d)
	set(d, props)
	return d
end
-- selo estrelado (oito pontas) com texto no meio: "350% de valor", "1ª compra em dobro"...
function K.seal(parent: Instance?, text: string, size: number, color: string?, props: { [string]: any }?): Frame
	local base = Color3.fromHex(color or "#d0392f")
	local h = K.new("Frame", { Name = "Selo", Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 8, LayoutOrder = nextOrder() }, parent)
	for _, r in { 0, 45 } do
		local sq = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72), Rotation = r, BorderSizePixel = 0, ZIndex = 8, Active = false }, h)
		K.corner(sq, 4)
		K.shade(sq, base, 0.25, 0.35)
		K.new("UIStroke", { Color = Color3.fromHex("#ffd76a"), Thickness = 1.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sq)
	end
	local disc = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.7, 0.7), BorderSizePixel = 0, ZIndex = 9, Active = false }, h)
	K.round(disc)
	K.shade(disc, base, 0.15, 0.25)
	K.new("UIStroke", { Color = Color3.fromHex("#fff1b8"), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, disc)
	-- tamanho fixo pelo comprimento (texto longo quebra em até três linhas)
	local n = utf8.len(text) or #text
	local oneWord = string.find(text, " ", 1, true) == nil
	local ts = math.max(8, math.floor(size * (n <= 6 and 0.24 or (n <= 12 and 0.17 or 0.15))))
	if oneWord then
		-- palavra única não quebra: encolhe para caber na largura (até "DOUBLE"/"DOBLE")
		ts = math.max(8, math.min(ts, math.floor(size * 0.84 / (math.max(n, 6) * 0.64))))
	end
	K.new("TextLabel", { Name = "Texto", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 0.7), BackgroundTransparency = 1, Text = text, Font = K.BOLD, TextSize = ts, TextWrapped = not oneWord,
		TextColor3 = Color3.fromHex("#fff8e0"), TextStrokeColor3 = Color3.fromHex("#3a0806"), TextStrokeTransparency = 0.2, ZIndex = 10 }, h)
	set(h, props)
	return h
end
-- faixa diagonal no canto de cima à direita (o cartão precisa de ClipsDescendants)
function K.sash(card: Instance, text: string, color: string?, z: number?): TextLabel
	local base = Color3.fromHex(color or "#d0392f")
	local l = K.new("TextLabel", { Name = "Faixa", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -21, 0, 21), Size = UDim2.fromOffset(96, 17), Rotation = 45, Text = text, Font = K.BOLD, TextSize = 11,
		TextColor3 = WHITE, TextStrokeColor3 = Color3.fromHex("#3a0806"), TextStrokeTransparency = 0.3, BorderSizePixel = 0, ZIndex = z or 9 }, card)
	K.shade(l, base, 0.25, 0.3)
	K.new("UIStroke", { Color = Color3.fromHex("#ffd76a"), Thickness = 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, l)
	return l
end
-- pílula de informação (ícone opcional fora do texto: o texto continua traduzível)
function K.pill(parent: Instance?, text: string, color: string?, icon: string?, props: { [string]: any }?): Frame
	local f = K.new("Frame", { Name = "Pilula", Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BorderSizePixel = 0, LayoutOrder = nextOrder() }, parent)
	K.corner(f, 11)
	K.shade(f, Color3.fromHex(color or "#1d3358"), 0.15, 0.4)
	K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 1, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	K.pad(f, 9, 0)
	local l = K.list(f, 4, true)
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	if icon then
		K.new("TextLabel", { Size = UDim2.fromOffset(16, 22), BackgroundTransparency = 1, Text = icon, TextSize = 13, LayoutOrder = 1 }, f)
	end
	K.new("TextLabel", { Name = "Texto", Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = text, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.paper, RichText = true,
		TextStrokeColor3 = Color3.fromHex("#060a12"), TextStrokeTransparency = 0.45, LayoutOrder = 2 }, f)
	set(f, props)
	return f
end
-- botão de preço: verde grande com aro dourado e brilho passando ("80 Robux")
function K.priceButton(parent: Instance?, text: string, onClick: (() -> ())?, props: { [string]: any }?): TextButton
	local b = K.button(parent, text, "green", onClick, { TextSize = 18 })
	local st = b:FindFirstChild("Borda")
	if st and st:IsA("UIStroke") then
		st.Color = Color3.fromHex("#f6cf5c")
		st.Thickness = 2.4
		st.Transparency = 0
	end
	set(b, props)
	return b
end

-- ---------- brasões, retratos de membro, títulos de seção e abas (aliança, relatórios, correio, nação) ----------
-- cor do brasão a partir da sigla (a mesma de K.emblem)
function K.emblemColor(tag: string): Color3
	local hsh = 7
	for i = 1, #tag do
		hsh = (hsh * 31 + string.byte(tag, i)) % 9973
	end
	return Color3.fromHex(EMBLEM[hsh % #EMBLEM + 1])
end
-- escudo pontudo (retângulo + losango) numa camada; devolve as duas peças
local function shieldLayer(h: Frame, x: number, y: number, w: number, rectH: number, half: number, z: number, r: number)
	local rect = K.new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, rectH), BorderSizePixel = 0, ZIndex = z + 1, Active = false }, h)
	K.corner(rect, r)
	local side = math.floor(half * 2 / math.sqrt(2) + 0.5)
	local dia = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + w / 2, y + rectH), Size = UDim2.fromOffset(side, side), Rotation = 45, BorderSizePixel = 0, ZIndex = z, Active = false }, h)
	K.corner(dia, math.max(2, math.floor(r / 2)))
	return rect, dia
end
-- brasão grande da aliança: escudo com aro de ouro, chefe escuro com estrelas, sigla, coroa e louros opcionais.
-- A sigla fica num filho direto chamado "Tag" (dá para trocar ao vivo, como em K.emblem).
type CrestOpts = { crown: boolean?, laurel: boolean?, color: Color3? }
function K.crest(parent: Instance?, tag: string, size: number, props: { [string]: any }?, opts: CrestOpts?): Frame
	local o = opts or {}
	local w = size
	local col = o.color or K.emblemColor(tag)
	local top = o.crown and math.floor(w * 0.16) or 0
	local holder = K.new("Frame", { Name = "Brasao", Size = UDim2.fromOffset(w, top + math.floor(w * 1.22)), BackgroundTransparency = 1, LayoutOrder = nextOrder() }, parent)
	local z = holder.ZIndex or 1
	local rectH = math.floor(w * 0.7)
	local r = math.max(4, math.floor(w * 0.12))
	-- contorno escuro, aro de ouro e campo colorido
	local e1, e2 = shieldLayer(holder, -2, top - 2, w + 4, rectH + 2, w / 2 + 2, z, r + 2)
	e1.BackgroundColor3, e2.BackgroundColor3 = Color3.fromHex("#2a1804"), Color3.fromHex("#2a1804")
	local g1, g2 = shieldLayer(holder, 0, top, w, rectH, w / 2, z + 2, r)
	K.gold(g1, 90)
	K.gold(g2, 45)
	local i = math.max(3, math.floor(w * 0.07))
	local f1, f2 = shieldLayer(holder, i, top + i, w - 2 * i, rectH - i, w / 2 - i, z + 4, math.max(2, r - i + 2))
	f1.BackgroundColor3, f2.BackgroundColor3 = WHITE, WHITE
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(col:Lerp(WHITE, 0.28), col) }, f1)
	K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, col), ColorSequenceKeypoint.new(0.5, col), ColorSequenceKeypoint.new(1, col:Lerp(BLACK, 0.5)),
	}) }, f2)
	-- chefe (faixa de cima) com três estrelas e filete dourado
	local chief = K.new("Frame", { Name = "Chefe", Size = UDim2.new(1, 0, 0.3, 0), BackgroundColor3 = col:Lerp(BLACK, 0.4), BorderSizePixel = 0, ZIndex = z + 6, Active = false }, f1)
	K.corner(chief, math.max(2, r - i + 2))
	K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "★ ★ ★", Font = K.BOLD, TextScaled = true, TextColor3 = K.C.gold, TextStrokeColor3 = Color3.fromHex("#3a2406"), TextStrokeTransparency = 0.4, ZIndex = z + 7 }, chief)
	local line = K.new("Frame", { Position = UDim2.new(0, 0, 0.3, 0), Size = UDim2.new(1, 0, 0, math.max(2, math.floor(w / 40))), BorderSizePixel = 0, ZIndex = z + 7, Active = false }, f1)
	K.gold(line, 0)
	-- brilho de vidro no alto do campo
	K.new("TextLabel", {
		Name = "Tag", Position = UDim2.fromOffset(i + 2, top + math.floor(w * 0.36)), Size = UDim2.fromOffset(w - 2 * i - 4, math.floor(w * 0.42)), BackgroundTransparency = 1,
		Text = tag, TextScaled = true, Font = K.HEAD, TextColor3 = Color3.fromHex("#fff6dc"), TextStrokeColor3 = col:Lerp(BLACK, 0.7), TextStrokeTransparency = 0.1, ZIndex = z + 8,
	}, holder)
	if o.crown then
		-- coroa: aro com três pontas em losango e pérolas
		local cw = math.floor(w * 0.5)
		local cx = math.floor((w - cw) / 2)
		for k = -1, 1 do
			local sp = math.floor(w * (k == 0 and 0.15 or 0.12))
			local d = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w / 2 + k * cw * 0.36, top - math.floor(w * 0.02)), Size = UDim2.fromOffset(sp, sp), Rotation = 45, BorderSizePixel = 0, ZIndex = z + 8, Active = false }, holder)
			K.gold(d, 135)
			K.new("UIStroke", { Color = Color3.fromHex("#4a2c08"), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, d)
			local pearl = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w / 2 + k * cw * 0.36, top - math.floor(w * 0.02) - sp * 0.72), Size = UDim2.fromOffset(math.max(4, math.floor(w * 0.06)), math.max(4, math.floor(w * 0.06))), BackgroundColor3 = k == 0 and Color3.fromHex("#e0362b") or Color3.fromHex("#fff4d6"), BorderSizePixel = 0, ZIndex = z + 9, Active = false }, holder)
			K.round(pearl)
		end
		local band = K.new("Frame", { Position = UDim2.fromOffset(cx, top - math.floor(w * 0.02)), Size = UDim2.fromOffset(cw, math.max(5, math.floor(w * 0.08))), BorderSizePixel = 0, ZIndex = z + 9, Active = false }, holder)
		K.gold(band, 90)
		K.corner(band, 3)
		K.new("UIStroke", { Color = Color3.fromHex("#4a2c08"), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, band)
	end
	if o.laurel then
		-- louros dourados abraçando a ponta do escudo
		for _, sd in { -1, 1 } do
			for k = 0, 4 do
				local deg = 205 - (k / 4) * 95
				local ang = math.rad(deg)
				local cxp = w / 2 - sd * math.cos(ang) * w * 0.64
				local cyp = top + w * 0.6 + math.sin(ang) * w * 0.62
				local leaf = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cxp, cyp), Size = UDim2.fromOffset(math.floor(w * 0.2), math.floor(w * 0.085)),
					Rotation = sd < 0 and (deg + 90) or -(deg + 90), BorderSizePixel = 0, ZIndex = z, Active = false }, holder)
				K.round(leaf)
				K.gold(leaf, 90)
				K.new("UIStroke", { Color = Color3.fromHex("#5a3608"), Thickness = 1, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, leaf)
			end
		end
	end
	set(holder, props)
	return holder
end

-- retrato desenhado de um membro (sem foto): busto com capacete ou quepe pelo cargo, pele e fundo pelo nome
local SKINS = { "#f1c9a5", "#e0ac7e", "#c68a5e", "#8d5a3b" }
local AV_BG = { "#3d6db0", "#7a4bb0", "#2f8a6a", "#b0573d", "#3d8ab0", "#8a7a2a", "#a03d5a", "#4a6a8a" }
function K.avatar(parent: Instance?, name: string, role: number, size: number, props: { [string]: any }?): Frame
	local hsh = 5
	for k = 1, #name do
		hsh = (hsh * 33 + string.byte(name, k)) % 7919
	end
	local box = K.new("Frame", { Name = "Retrato", Size = UDim2.fromOffset(size, size), BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = nextOrder() }, parent)
	K.new("UICorner", { CornerRadius = UDim.new(0.2, 0) }, box)
	K.shade(box, Color3.fromHex(AV_BG[hsh % #AV_BG + 1]), 0.35, 0.55)
	local z = box.ZIndex or 1
	local function f(x: number, y: number, w: number, h: number, c: string | Color3, round: number?, zz: number?): Frame
		local o = K.new("Frame", { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = if type(c) == "string" then Color3.fromHex(c) else c :: Color3, BorderSizePixel = 0, ZIndex = z + (zz or 1), Active = false }, box)
		if round then
			K.new("UICorner", { CornerRadius = UDim.new(round, 0) }, o)
		end
		return o
	end
	local halo = f(0.12, 0.08, 0.76, 0.76, "#fff4d6", 1)
	halo.BackgroundTransparency = 0.82
	local leader, officer = role >= 5, role >= 4
	local uni = leader and "#2b3a58" or (officer and "#46583a" or "#5f6c3e")
	local sh = f(0.06, 0.72, 0.88, 0.5, uni, 0.4, 2)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(170, 170, 170)) }, sh)
	f(0.4, 0.7, 0.2, 0.1, Color3.fromHex(uni):Lerp(BLACK, 0.3), 0.3, 3) -- gola
	local skin = Color3.fromHex(SKINS[(hsh // 7) % #SKINS + 1])
	f(0.42, 0.6, 0.16, 0.14, skin:Lerp(BLACK, 0.15), 0.3, 2) -- pescoço
	local head = f(0.28, 0.26, 0.44, 0.44, skin, 1, 3)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(205, 205, 205)) }, head)
	f(0.24, 0.44, 0.08, 0.1, skin:Lerp(BLACK, 0.1), 1, 2) -- orelhas
	f(0.68, 0.44, 0.08, 0.1, skin:Lerp(BLACK, 0.1), 1, 2)
	f(0.39, 0.47, 0.06, 0.07, "#1a1208", 1, 4) -- olhos
	f(0.55, 0.47, 0.06, 0.07, "#1a1208", 1, 4)
	f(0.44, 0.6, 0.12, 0.03, "#6a2a1a", 1, 4) -- sorriso
	if officer then
		-- quepe: copa, faixa, pala e distintivo (líder: azul com faixa de ouro e dragonas)
		f(0.22, 0.13, 0.56, 0.18, leader and "#22304a" or "#3a4a30", 0.35, 5)
		f(0.25, 0.28, 0.5, 0.06, leader and "#e9b949" or "#7a1f1f", nil, 6)
		f(0.27, 0.33, 0.46, 0.05, "#14100a", 0.5, 6)
		f(0.46, 0.17, 0.08, 0.08, "#f2c14e", 1, 7)
		if leader then
			f(0.06, 0.74, 0.2, 0.06, "#f2c14e", 0.5, 4)
			f(0.74, 0.74, 0.2, 0.06, "#f2c14e", 0.5, 4)
			f(0.62, 0.84, 0.07, 0.07, "#e0362b", 1, 4)
			f(0.71, 0.84, 0.07, 0.07, "#f2c14e", 1, 4)
		end
	else
		-- capacete redondo com aba
		f(0.22, 0.14, 0.56, 0.26, "#4f6a3a", 0.5, 5)
		f(0.17, 0.34, 0.66, 0.07, "#3e5530", 1, 6)
	end
	set(box, props)
	return box
end

-- título de seção: losango dourado, texto e filete que some para a direita
function K.section(parent: Instance?, text: string, icon: string?): Frame
	local f = K.frame(parent, { Name = "Secao", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30) })
	local dia = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(8, 14), Size = UDim2.fromOffset(11, 11), Rotation = 45, BorderSizePixel = 0 }, f)
	K.gold(dia, 135)
	K.new("UIStroke", { Color = Color3.fromHex("#3a2406"), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, dia)
	local x = 20
	if icon then
		K.icon(f, icon, 26, "navy", { Position = UDim2.fromOffset(19, 0) })
		x = 50
	end
	K.new("TextLabel", { Name = "Texto", Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x, 0, 28), BackgroundTransparency = 1, Text = text, Font = K.HEAD, TextSize = 20, TextColor3 = K.C.khaki,
		TextXAlignment = Enum.TextXAlignment.Left, TextStrokeColor3 = Color3.fromHex("#1a1206"), TextStrokeTransparency = 0.4, TextTruncate = Enum.TextTruncate.AtEnd }, f)
	local rule = K.new("Frame", { Position = UDim2.new(0, 2, 1, -3), Size = UDim2.new(1, -2, 0, 2), BorderSizePixel = 0 }, f)
	K.new("UIGradient", { Color = K.GOLD, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.5), NumberSequenceKeypoint.new(1, 1) }) }, rule)
	rule.BackgroundColor3 = WHITE
	return f
end

-- abas num trilho escuro (mesma linguagem da loja): a escolhida é dourada, com brilho; dot = selo vermelho
type TabDef = { id: string, label: string, dot: boolean?, tag: string? }
function K.tabs(parent: Instance?, list: { TabDef }, cur: string, onPick: (string) -> ()): Frame
	local strip = K.frame(parent, { Name = "Abas", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE, BackgroundTransparency = 0.2 })
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#050a14"), Color3.fromHex("#14223c")) }, strip)
	K.corner(strip, 12)
	K.stroke(strip, Color3.fromHex("#e9b949"), 1.2, 0.55)
	K.pad(strip, 6, 3)
	local tl = K.list(strip, 6, true)
	tl.Wraps = true
	for _, t in list do
		local on = cur == t.id
		local b = K.button(strip, t.label, on and "gold" or "ghost", function()
			onPick(t.id)
		end, { Size = UDim2.fromOffset(0, on and 32 or 30), TextSize = on and 14 or 13 })
		local pd = b:FindFirstChildOfClass("UIPadding")
		if pd then
			pd.PaddingLeft, pd.PaddingRight = UDim.new(0, 9), UDim.new(0, 9)
		end
		if on then
			K.shine(b, 3)
		end
		if t.dot and not on then
			K.alertDot(b, 15, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 16, 0, -6), Visible = true })
		end
		if t.tag then
			K.tag(t.tag, b)
		end
	end
	return strip
end

return K
