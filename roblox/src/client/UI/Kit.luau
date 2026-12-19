-- 7x Kingdom — kit de interface (cores, fontes e componentes reutilizáveis)
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))

local K = {}

K.C = {
	olive = Color3.fromHex("#2a3122"),
	olive2 = Color3.fromHex("#3d4630"),
	olive3 = Color3.fromHex("#56603e"),
	khaki = Color3.fromHex("#d8c99b"),
	paper = Color3.fromHex("#f3ecd6"),
	ink = Color3.fromHex("#1d2117"),
	red = Color3.fromHex("#c8322b"),
	gold = Color3.fromHex("#e9b949"),
	green = Color3.fromHex("#4f8a3a"),
	blue = Color3.fromHex("#3d5a80"),
	gem = Color3.fromHex("#7fd6ff"),
	dim = Color3.fromHex("#9a9a86"),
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

function K.new(class: string, props: { [string]: any }?, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props or {} do
		(o :: any)[k] = v
	end
	if parent then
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
	for k, v in props or {} do
		(f :: any)[k] = v
	end
	return f
end
-- bloco que cresce com o conteúdo (vertical)
function K.auto(parent: Instance?, gap: number?, props: { [string]: any }?)
	local f = K.frame(parent, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.list(f, gap or 6)
	for k, v in props or {} do
		(f :: any)[k] = v
	end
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
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	return l
end
function K.h(parent: Instance?, text: string, size: number?)
	return K.label(parent, text, size or 20, { Font = K.HEAD, TextColor3 = K.C.khaki })
end

K.STYLES = {
	gold = { bg = K.C.gold, fg = K.C.ink },
	red = { bg = K.C.red, fg = K.C.paper },
	green = { bg = K.C.green, fg = K.C.paper },
	ghost = { bg = K.C.olive3, fg = K.C.paper },
	blue = { bg = K.C.blue, fg = K.C.paper },
	gem = { bg = Color3.fromHex("#2f6f8f"), fg = K.C.paper },
}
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
	K.corner(b, 8)
	K.pad(b, 12, 4)
	K.stroke(b, Color3.new(0, 0, 0), 1.5, 0.45)
	-- volume: degradê claro em cima e escuro embaixo (multiplica a cor, então trocar a cor depois continua funcionando)
	K.new("UIGradient", { Name = "Volume", Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(235, 235, 235)), ColorSequenceKeypoint.new(1, Color3.fromRGB(178, 178, 178)),
	}) }, b)
	if st.fg ~= K.C.ink then
		b.TextStrokeTransparency = 0.75
	end
	for k, v in props or {} do
		(b :: any)[k] = v
	end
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
	b.BackgroundTransparency = 0.45
	if why and b:IsA("TextButton") then
		b.Text = why
	end
	return b
end

function K.bar(parent: Instance?, frac: number, color: Color3?, h: number?)
	local bg = K.frame(parent, { Size = UDim2.new(1, 0, 0, h or 8), BackgroundColor3 = Color3.fromHex("#1b2015") })
	K.corner(bg, 4)
	local fg = K.frame(bg, { Size = UDim2.new(math.clamp(frac, 0, 1), 0, 1, 0), BackgroundColor3 = color or K.C.gold })
	K.corner(fg, 4)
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
local ITEM_ICON = { speed = "⏱️", xp = "📘", token = "📜", shield = "🛡️" }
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
	end
	return it.name
end
K.shortItem = shortItem
function K.itemIcon(it): string
	return it.kind == "res" and Data.RES_ICON[it.res] or ITEM_ICON[it.kind] or "📦"
end
function K.rewardTiles(parent: Instance?, rew, size: number?)
	local w = size or 64
	local box = K.frame(parent, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.grid(box, w, w - 4, 6)
	local n = 0
	local function tile(icon: string, cap: string, count: string?)
		n += 1
		local t = K.new("Frame", { BackgroundColor3 = Color3.fromHex("#1f2418"), BackgroundTransparency = 0.15, LayoutOrder = n }, box)
		K.corner(t, 8)
		K.stroke(t, K.C.khaki, 1, 0.75)
		K.new("TextLabel", { Size = UDim2.new(1, 0, 0.6, 0), BackgroundTransparency = 1, Text = icon, TextSize = math.floor(w * 0.4) }, t)
		local capL = K.new("TextLabel", { Position = UDim2.fromScale(0, 0.58), Size = UDim2.new(1, -4, 0.4, 0), BackgroundTransparency = 1, Text = cap, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, TextWrapped = w >= 56 and (utf8.len(cap) or 0) <= 9, TextScaled = w < 56 or (utf8.len(cap) or 0) > 9 }, t)
		K.new("UITextSizeConstraint", { MaxTextSize = math.max(11, math.floor(w * 0.18)) }, capL)
		if count then
			local c = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = K.C.red, Text = count, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, ZIndex = 3 }, t)
			K.corner(c, 6)
			K.pad(c, 4, 0)
		end
	end
	for _, res in { "gems", "food", "steel", "oil", "gold" } do
		if rew[res] and rew[res] > 0 then
			tile(Data.RES_ICON[res], U.fmt(rew[res]))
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
			tile(icon, shortItem(it), cnt > 1 and ("×" .. cnt) or nil)
		end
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

function K.card(parent: Instance?, color: Color3?)
	local c = K.frame(parent, { BackgroundColor3 = color or K.C.olive2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.corner(c, 10)
	K.pad(c, 10, 8)
	K.list(c, 6)
	K.stroke(c, Color3.new(0, 0, 0), 1, 0.7)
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
	return t
end
function K.pulse(o: GuiObject)
	local t = TweenService:Create(o, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundColor3 = K.C.gold })
	t:Play()
	return t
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
	for k, v in props or {} do
		(e :: any)[k] = v
	end
	return e
end

function K.hex(c: string): Color3
	return Color3.fromHex(c)
end

return K
