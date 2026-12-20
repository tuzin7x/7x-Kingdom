-- 7x Kingdom — HUD: perfil, recursos, filas, missão, atalhos (Loja, Ofertas, VIP, Campanha, Login), menu e avisos
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Flag = require(script.Parent.Parent:WaitForChild("Flag"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local Fx = require(script.Parent:WaitForChild("Fx"))

local H = {}
H.handlers = {} :: { [string]: (...any) -> () } -- ações dos botões (definidas no Main)
local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")

local screen, root, scale
local profileName, profilePower, vipBadge, avatarBox
local levelLabel: TextLabel? = nil
local resLabels = {}
local queuesFrame, questBox, questTitle, questText, questPulse
local offersBtn, offersTime, vipBtn, loginDot, repDot, navViewText, navViewIcon
local allyDot: Frame? = nil
local missionDot, mailDot
local eventIcon, eventTime, eventDot
local wheelDot
local passDot
local arenaDot
local hubDot: GuiObject? = nil
local xmasBtn, xmasDot
-- portões por nível do QG (Gates.luau): atalhos escondidos e abas com cadeado
local vipSideB: GuiObject? = nil
local passSideB: GuiObject? = nil
local arsenalB: GuiObject? = nil
local arsenalDot: Frame? = nil
local navLocks: { { id: string, lock: GuiObject, icon: TextLabel, face: GuiObject } } = {}
local natFlag, natFlagId
-- Ordens de Ataque/Defesa ativas: selinhos ao lado do perfil com o tempo restante
local buffFrame: Frame? = nil
local buffChips: { [string]: { f: TextButton, l: TextLabel } } = {}
local toastsFrame, alertFrame, alertText, worldHud, coordsLabel
local lastS: any = nil -- último estado (o alerta de ataque lê a ofensiva da vez)
local miniFrame: TextButton? = nil
local miniScroll: TextButton? = nil
local chatStrip: TextButton? = nil
local chatText: TextLabel? = nil
local chatDot: Frame? = nil
local MINI = 128 -- lado do minimapa (px)
local miniSeed: number? = nil
local miniDots: Frame? = nil
local miniView: Frame? = nil
local miniKey = ""
local avatarId = ""

local function fire(name: string, ...)
	local f = H.handlers[name]
	if f then
		f(...)
	end
end

-- números do topo sobem/descem animados, com cor de ganho/gasto
local shown: { [string]: number } = {}
local counting: { [string]: any } = {}
local chips: { [string]: Frame } = {}
local function countTo(key: string, l: TextLabel, v: number)
	local old = shown[key]
	shown[key] = v
	if old == nil or old == v then
		l.Text = U.fmt(v)
		return
	end
	local prev = counting[key]
	if prev then
		prev.tw:Cancel()
		prev.nv:Destroy()
		counting[key] = nil
	end
	local d = v - old
	if math.abs(d) < math.max(2, math.abs(old) * 0.004) then
		l.Text = U.fmt(v) -- produção normal: sem alarde
		return
	end
	local nv = Instance.new("NumberValue")
	nv.Value = old
	nv.Changed:Connect(function(x: number)
		l.Text = U.fmt(math.floor(x + 0.5))
	end)
	local tw = K.tween(nv, 0.7, { Value = v }, Enum.EasingStyle.Quart)
	counting[key] = { tw = tw, nv = nv }
	tw.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and counting[key] and counting[key].nv == nv then
			counting[key] = nil
			l.Text = U.fmt(v)
			nv:Destroy()
		end
	end)
	l.TextColor3 = d > 0 and Color3.fromHex("#9be36b") or Color3.fromHex("#ff8a7a")
	K.tween(l, 0.9, { TextColor3 = K.C.paper })
	local c = chips[key]
	if c and d > 0 then
		K.pop(c, 1.12, 0.35)
	end
end

-- cor do medalhão de cada recurso (o ícone fica num botão de metal em relevo)
local RES_TINT = { food = "#5f9a2e", steel = "#5d7090", oil = "#34465e", gold = "#a8781c", gems = "#2a78c0" }
-- cápsula de recurso: trilho escuro "afundado", medalhão de ouro saltando à esquerda e número contornado
local function chip(parent: Instance, icon: string, w: number, tint: string?)
	local f = K.frame(parent, { Size = UDim2.fromOffset(w, 26), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(f, 13)
	K.stroke(f, Color3.fromHex("#c8922e"), 1.2, 0.35)
	-- escuro em cima, mais claro embaixo: parece cavado no painel
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#060b16")), ColorSequenceKeypoint.new(0.45, Color3.fromHex("#13213b")), ColorSequenceKeypoint.new(1, Color3.fromHex("#25395e")),
	}) }, f)
	local rim, core = K.medallion(f, 32, tint, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -5, 0.5, 0), ZIndex = 2 })
	rim.ZIndex = 2
	local em = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = icon, TextSize = 16, ZIndex = 3 }, core)
	-- ícone 3D pintado (arte enviada) no lugar do emoji, um pouco maior que o medalhão
	if K.Art.image(core, K.Art.EMOJI[icon], { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.45, 1.45), ZIndex = 4 }) then
		em.TextTransparency = 1
	end
	local l = K.new("TextLabel", { Position = UDim2.fromOffset(31, 0), Size = UDim2.new(1, -35, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 16, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = "0", ZIndex = 2 }, f)
	K.outline(l, Color3.fromHex("#060a12"), 0.1)
	return f, l
end

-- brilho de vidro (meia-lua clara em cima, some para baixo)
local function gloss(parent: Instance, h: number, z: number?, t: number?)
	local g = K.new("Frame", { Name = "Vidro", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.new(0.8, 0, h, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z or 1, Active = false }, parent)
	K.round(g)
	K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(t or 0.5, 1) }, g)
	return g
end

-- plaquinha do rótulo (azul-escura com fio dourado e texto contornado que encolhe para caber)
local function labelPlate(parent: Instance, text: string, y: number, w: number, h: number, z: number?): TextLabel
	local zz = z or 3
	local plate = K.new("Frame", { Name = "Placa", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = zz, Active = false }, parent)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#2a4470"), Color3.fromHex("#08101e")) }, plate)
	K.corner(plate, math.floor(h / 2))
	K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 1, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, plate)
	local tl = K.new("TextLabel", { Position = UDim2.fromOffset(2, 0), Size = UDim2.new(1, -4, 1, 0), BackgroundTransparency = 1, Text = text, Font = K.BOLD, TextSize = 12, TextScaled = true, TextColor3 = K.C.paper,
		TextStrokeColor3 = Color3.fromHex("#060a12"), TextStrokeTransparency = 0, ZIndex = zz + 1 }, plate)
	K.new("UITextSizeConstraint", { MaxTextSize = 12, MinTextSize = 8 }, tl)
	return tl
end

-- aba da barra de baixo: ladrilho ilustrado na cor do assunto, ícone grande saltando para fora e rótulo numa plaquinha
local NAV_TAB, NAV_GAP, NAV_MAP = 64, 5, 84
local function navButton(parent: Instance, x: number, icon: string, text: string, color: string, onClick: () -> ())
	local b = K.new("TextButton", { Name = "Aba", Position = UDim2.fromOffset(x, 6), Size = UDim2.fromOffset(NAV_TAB, 70), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, parent)
	local base = Color3.fromHex(color)
	-- ladrilho: aro dourado fino, face colorida com luz no centro e rebites
	local tile = K.new("Frame", { Name = "Ladrilho", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.fromOffset(NAV_TAB, 54), BorderSizePixel = 0, Active = false }, b)
	K.gold(tile, 90)
	K.corner(tile, 11)
	K.new("UIStroke", { Color = Color3.fromHex("#2a1a04"), Thickness = 1.2, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tile)
	local face = K.new("Frame", { Name = "Face", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -5, 1, -5), BorderSizePixel = 0, Active = false }, tile)
	K.corner(face, 9)
	K.shade(face, base, 0.3, 0.55)
	K.new("UIStroke", { Color = Color3.fromHex("#5a3608"), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, face)
	-- luz redonda atrás do ícone (o "cenário" da aba)
	local spot = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(44, 34), BackgroundColor3 = base:Lerp(Color3.new(1, 1, 1), 0.65), BackgroundTransparency = 0.55, BorderSizePixel = 0, Active = false }, face)
	K.round(spot)
	-- sombra oval sob o ícone que salta (dá volume)
	local drop = K.new("Frame", { Name = "SombraIcone", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.fromOffset(38, 9), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6, BorderSizePixel = 0, Active = false }, face)
	K.round(drop)
	gloss(face, 0.36, 1, 0.7)
	for _, p in { { 0, 0 }, { 1, 0 } } do
		local r = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(p[1], p[1] == 0 and 5 or -5, 0, 5), Size = UDim2.fromOffset(4, 4), BorderSizePixel = 0, ZIndex = 2, Active = false }, face)
		K.gold(r, 135)
		K.round(r)
	end
	-- ícone grande, um pouco acima do ladrilho (salta para fora da barra)
	local ic = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(NAV_TAB, 40), BackgroundTransparency = 1, Text = icon, TextSize = 32, ZIndex = 4 }, b)
	local tl = labelPlate(b, text, 51, NAV_TAB - 4, 17, 4)
	local dot = K.alertDot(b, 17, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 3, 0, 12) })
	K.squish(b)
	b.Activated:Connect(onClick)
	return b, ic, tl, dot, face
end

local sideDots: { Frame } = {}
local histBtn: GuiObject? = nil
local histIcon: TextLabel? = nil
local histDot: Frame? = nil
local sideToggleDot: Frame? = nil
-- atalho lateral: medalhão redondo de metal (aro escuro, ouro chanfrado, miolo de vidro colorido),
-- sombra no chão, rótulo numa plaquinha e selo vermelho de aviso
local SIDE_W, SIDE_H, SIDE_GAP = 58, 64, 4
local function sideButton(parent: Instance, icon: string, text: string, color: string?, onClick: () -> ())
	local b = K.new("TextButton", { Size = UDim2.fromOffset(SIDE_W, SIDE_H), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = #parent:GetChildren() }, parent)
	-- sombra oval no chão
	local sh = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 1, 0, 47), Size = UDim2.fromOffset(42, 10), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0, Active = false }, b)
	K.round(sh)
	local ring, circ = K.medallion(b, 50, color or "#33507e", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0) })
	local ic = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = icon, TextSize = 22, ZIndex = 2 }, circ)
	-- o texto encolhe para caber (o rótulo do evento muda: "Evento", "18h 40m"...)
	local tl = labelPlate(b, text, 46, SIDE_W, 16, 3)
	local dot = K.alertDot(b, 17, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0.5, 27, 0, -2) })
	K.squish(b)
	b.Activated:Connect(onClick)
	-- novidade: o medalhão "bate" enquanto o ponto vermelho estiver aceso
	local beat: Tween? = nil
	local function syncBeat()
		if dot.Visible and b.Visible and not beat then
			beat = K.beat(ring, 0.07)
		elseif not (dot.Visible and b.Visible) and beat then
			beat:Cancel()
			beat = nil
			K.scale(ring).Scale = 1
		end
	end
	dot:GetPropertyChangedSignal("Visible"):Connect(syncBeat)
	b:GetPropertyChangedSignal("Visible"):Connect(syncBeat)
	table.insert(sideDots, dot)
	return b, ic, tl, dot, circ
end

function H.init()
	screen = K.new("ScreenGui", { Name = "HUD7x", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5 }, gui)
	root = K.new("Frame", { Name = "Root", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, screen)
	scale = K.new("UIScale", {}, root)
	local function rescale()
		local vp = workspace.CurrentCamera.ViewportSize
		local k = math.clamp(math.min(vp.X / 880, vp.Y / 420), 0.6, 1.6)
		scale.Scale = k
		root.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()
	H.root = root
	H.screen = screen

	-- faixa escura no alto: o topo vira uma barra e os números leem bem sobre a cidade clara
	local band = K.new("Frame", { Name = "FaixaTopo", Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = Color3.fromHex("#040811"), BorderSizePixel = 0, ZIndex = 0, Active = false }, root)
	K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.55, 0.62), NumberSequenceKeypoint.new(1, 1) }) }, band)

	-- perfil: retrato em moldura de ouro chanfrada, selo do nível (QG), placa azul com nome, VIP e poder
	local prof = K.new("TextButton", { Name = "Perfil", Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(242, 64), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, root)
	local plate = K.new("Frame", { Name = "Placa", Position = UDim2.fromOffset(36, 8), Size = UDim2.new(1, -36, 0, 48), BorderSizePixel = 0, Active = false }, prof)
	K.corner(plate, 12)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#3d64a0")), ColorSequenceKeypoint.new(0.48, Color3.fromHex("#1d3256")), ColorSequenceKeypoint.new(1, Color3.fromHex("#0b1424")),
	}) }, plate)
	K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 2.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, plate)
	local pf = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1, Active = false }, plate)
	K.corner(pf, 9)
	K.new("UIStroke", { Color = Color3.fromHex("#f6d27a"), Thickness = 1, Transparency = 0.7, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pf)
	-- moldura do retrato: aro escuro, ouro e chanfro invertido
	local fo = K.new("Frame", { Name = "Moldura", Size = UDim2.fromOffset(64, 64), BackgroundColor3 = Color3.fromHex("#1a1004"), BorderSizePixel = 0, ZIndex = 2, Active = false }, prof)
	K.corner(fo, 16)
	local fg = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60), BorderSizePixel = 0, ZIndex = 2, Active = false }, fo)
	K.gold(fg, 135)
	K.corner(fg, 14)
	local fb = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(53, 53), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2, Active = false }, fo)
	K.new("UIGradient", { Rotation = -45, Color = K.GOLD }, fb)
	K.corner(fb, 12)
	avatarBox = K.new("Frame", { Name = "Retrato", Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1, ZIndex = 3 }, prof)
	-- selo do nível do jogador (nível do QG)
	local lvRim, lvCore = K.medallion(prof, 26, "#b3261e", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(10, 55), ZIndex = 5 })
	for _, d in lvRim:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 5
		end
	end
	lvRim.ZIndex = 5
	levelLabel = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 14, TextColor3 = Color3.fromHex("#fff4d6"), Text = "1", ZIndex = 6, TextStrokeColor3 = Color3.fromHex("#2a0604"), TextStrokeTransparency = 0.2 }, lvCore)
	profileName = K.new("TextLabel", { Position = UDim2.fromOffset(70, 10), Size = UDim2.new(1, -128, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextStrokeColor3 = Color3.fromHex("#060a12"), TextStrokeTransparency = 0.25 }, prof)
	-- poder: cápsula escura com espadas
	local powCap = K.new("Frame", { Name = "Poder", Position = UDim2.fromOffset(68, 33), Size = UDim2.new(1, -110, 0, 18), BackgroundColor3 = Color3.fromHex("#050a14"), BackgroundTransparency = 0.15, BorderSizePixel = 0, Active = false }, prof)
	K.corner(powCap, 9)
	K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 1, Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, powCap)
	K.new("TextLabel", { Position = UDim2.fromOffset(3, 0), Size = UDim2.fromOffset(16, 18), BackgroundTransparency = 1, Text = "⚔️", TextSize = 12 }, powCap)
	profilePower = K.new("TextLabel", { Position = UDim2.fromOffset(21, 0), Size = UDim2.new(1, -24, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#ffd978"), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextStrokeColor3 = Color3.fromHex("#060a12"), TextStrokeTransparency = 0.3 }, powCap)
	natFlag = K.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 33), Size = UDim2.fromOffset(26, 17), BackgroundTransparency = 1, Visible = false }, prof)
	vipBadge = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -7, 0, 12), Size = UDim2.fromOffset(50, 19), Font = K.HEAD, TextSize = 14, TextColor3 = Color3.fromHex("#3a2406"), Text = "VIP 0" }, prof)
	K.gold(vipBadge, 90)
	K.corner(vipBadge, 6)
	K.stroke(vipBadge, Color3.fromHex("#5a3608"), 1.2, 0)
	K.squish(prof)
	prof.Activated:Connect(function()
		fire("profile")
	end)
	-- selos das Ordens ativas (aparecem só com a ordem ligada; toque abre o inventário)
	buffFrame = K.new("Frame", { Name = "Ordens", Position = UDim2.fromOffset(252, 14), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Active = false }, root)
	K.list(buffFrame :: Frame, 4, true)
	for i, b in { { "atk", "⚔️", "#9a2a20" }, { "def", "🛡️", "#24507e" } } do
		local f = K.new("TextButton", { Name = "Ordem_" .. b[1], Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromHex(b[3]), Text = "", AutoButtonColor = false, Visible = false, LayoutOrder = i }, buffFrame)
		K.corner(f, 11)
		K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 1.2, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
		K.pad(f, 6, 0)
		local l = K.new("TextLabel", { Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#fff4d6"), Text = b[2],
			TextStrokeColor3 = Color3.fromHex("#05080f"), TextStrokeTransparency = 0.3 }, f)
		f.Activated:Connect(function()
			fire("items")
		end)
		K.tag("btn:buff-" .. b[1], f)
		buffChips[b[1]] = { f = f, l = l }
	end

	-- recursos: bandeja escura com fio de ouro; cada recurso num trilho com medalhão em relevo
	local res = K.new("Frame", { Name = "Recursos", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15 }, root)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#22385e"), Color3.fromHex("#070c18")) }, res)
	K.corner(res, 17)
	K.stroke(res, Color3.fromHex("#e9b949"), 1.5, 0.3)
	K.new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 4) }, res)
	K.list(res, 9, true)
	for _, r in Data.RES do
		local c, l = chip(res, Data.RES_ICON[r], 86, RES_TINT[r])
		resLabels[r] = l
		chips[r] = c
	end
	local gemsChip, gl = chip(res, "💎", 112, RES_TINT.gems)
	resLabels.gems = gl
	chips.gems = gemsChip
	gl.TextColor3 = Color3.fromHex("#bfeeff")
	local plus = K.new("TextButton", { Name = "Mais", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 1, 0.5, 0), Size = UDim2.fromOffset(26, 26), Text = "+", Font = K.BOLD, TextSize = 20, TextColor3 = K.C.paper, ZIndex = 3 }, gemsChip)
	K.round(plus)
	K.shade(plus, Color3.fromHex("#4fae3a"), 0.35, 0.4)
	K.new("UIStroke", { Color = Color3.fromHex("#f6cf5c"), Thickness = 1.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, plus)
	K.outline(plus, Color3.fromHex("#14400c"), 0.2)
	K.squish(plus)
	plus.Activated:Connect(function()
		fire("shop", "gems")
	end)

	-- filas
	queuesFrame = K.new("Frame", { Name = "Filas", Position = UDim2.fromOffset(8, 72), Size = UDim2.fromOffset(222, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, root)
	K.list(queuesFrame, 4)

	-- missão: pergaminho com pontas enroladas, bordas de latão e selo de cera com fitas
	questBox = K.new("TextButton", { Name = "Missao", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 46), Size = UDim2.fromOffset(248, 52), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = true }, root)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#fff6dc")), ColorSequenceKeypoint.new(0.55, Color3.fromHex("#efdcaa")), ColorSequenceKeypoint.new(1, Color3.fromHex("#cfb174")),
	}) }, questBox)
	K.corner(questBox, 6)
	K.stroke(questBox, Color3.fromHex("#8a5a1c"), 2, 0)
	-- rolinho do pergaminho à direita
	local roll = K.new("Frame", { Name = "Rolo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0, 10, 1, 8), BorderSizePixel = 0, ZIndex = 2, Active = false }, questBox)
	K.corner(roll, 5)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#8a5a1c")), ColorSequenceKeypoint.new(0.4, Color3.fromHex("#f6e2b0")), ColorSequenceKeypoint.new(1, Color3.fromHex("#9a6a2a")),
	}) }, roll)
	K.new("UIStroke", { Color = Color3.fromHex("#5a3608"), Thickness = 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, roll)
	-- fitas e selo de cera
	for _, rx in { -6, 4 } do
		local rib = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0, 2 + rx, 0.5, 4), Size = UDim2.fromOffset(7, 20), Rotation = rx * 2, BackgroundColor3 = Color3.fromHex("#9a1e16"), BorderSizePixel = 0, ZIndex = 2, Active = false }, questBox)
		K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#ffffff"), Color3.fromHex("#9a9a9a")) }, rib)
	end
	local seal = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 2, 0.5, 0), Size = UDim2.fromOffset(30, 30), BorderSizePixel = 0, ZIndex = 3 }, questBox)
	K.round(seal)
	K.shade(seal, Color3.fromHex("#c0281f"), 0.3, 0.4)
	K.stroke(seal, Color3.fromHex("#5e0f0a"), 1.5, 0)
	local sealIn = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(21, 21), BackgroundTransparency = 1, ZIndex = 3, Active = false }, seal)
	K.round(sealIn)
	K.new("UIStroke", { Color = Color3.fromHex("#7a140e"), Thickness = 1.2, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sealIn)
	K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "★", Font = K.BOLD, TextSize = 16, TextColor3 = Color3.fromHex("#ffd978"), ZIndex = 4 }, seal)
	questTitle = K.new("TextLabel", { Position = UDim2.fromOffset(22, 3), Size = UDim2.new(1, -32, 0, 18), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 15, TextColor3 = Color3.fromHex("#8a1f14"), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, questBox)
	questText = K.new("TextLabel", { Position = UDim2.fromOffset(22, 20), Size = UDim2.new(1, -32, 0, 30), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#3a2a14"), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, questBox)
	K.squish(questBox)
	questBox.Activated:Connect(function()
		fire("quests")
	end)
	K.tag("quest", questBox)

	-- atalhos laterais: duas fileiras de 8 medalhões, alinhadas à direita (cabe em celular deitado;
	-- os atalhos de recursos trancados pelo QG ficam escondidos, então raramente enchem as duas fileiras)
	local sideW = 8 * SIDE_W + 7 * SIDE_GAP
	local SIDE_Y = 104
	local side = K.new("Frame", { Name = "Atalhos", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, SIDE_Y), Size = UDim2.fromOffset(sideW, 2 * SIDE_H + SIDE_GAP), BackgroundTransparency = 1 }, root)
	local sg = K.grid(side, SIDE_W, SIDE_H, SIDE_GAP)
	sg.HorizontalAlignment = Enum.HorizontalAlignment.Right
	local shopB, _, _, _, shopC = sideButton(side, "💎", "Loja", "#2f8ac8", function()
		fire("shop", "gems")
	end)
	K.tag("side:shop", shopB)
	K.shine(shopC, 3.4)
	local ob, _, otl, _, ocirc = sideButton(side, "🎁", "Oferta", "#c0402a", function()
		fire("shop", "hq")
	end)
	K.shine(ocirc, 2.6)
	offersBtn, offersTime = ob, otl
	local vipB, _, vtl = sideButton(side, "👑", "VIP", "#8a6a1e", function()
		fire("shop", "vip")
	end)
	vipBtn = vtl
	vipSideB = vipB
	local pb, _, _, pd = sideButton(side, "🎖️", "Passe", "#9a5a1e", function()
		fire("shop", "pass")
	end)
	passDot = pd
	passSideB = pb
	K.tag("side:pass", pb)
	local cb = sideButton(side, "🗡️", "Campanha", "#7a3424", function()
		fire("campaign")
	end)
	K.tag("side:camp", cb)
	-- Arsenal (QG 5): equipamento para todo o exército
	local asB, _, _, asD = sideButton(side, "⚒️", "Arsenal", "#7a5a2a", function()
		fire("arsenal")
	end)
	arsenalB, arsenalDot = asB, asD
	asB.Visible = false
	K.tag("side:arsenal", asB)
	local arB, _, _, ad = sideButton(side, "🏟️", "Arena", "#8a3a64", function()
		fire("arena")
	end)
	arenaDot = ad
	K.tag("side:arena", arB)
	local _, _, _, ld = sideButton(side, "🗓️", "Login", "#2e6a8a", function()
		fire("login")
	end)
	loginDot = ld
	local mb, _, _, md = sideButton(side, "🎯", "Missões", "#3a5a9a", function()
		fire("missions")
	end)
	missionDot = md
	K.tag("side:missions", mb)
	local _, _, _, mld = sideButton(side, "✉️", "Correio", "#4a6a8e", function()
		fire("mail")
	end)
	mailDot = mld
	sideButton(side, "🏆", "Ranking", "#9a7a1e", function()
		fire("rank")
	end)
	local wb, _, _, wd = sideButton(side, "🎡", "Roleta", "#6b4a9a", function()
		fire("wheel")
	end)
	wheelDot = wd
	K.tag("side:wheel", wb)
	-- Central de Atividades: Trem, Ponte Aérea, Mascotes, Vilarejos, Desfile, Operações, Porto, Espaço, Museu e Decorações
	local hb2, _, _, hd2 = sideButton(side, "🧭", "Atividades", "#6a5426", function()
		fire("hub")
	end)
	hubDot = hd2
	K.tag("side:hub", hb2)
	local eb, eic, etl, ed = sideButton(side, "📈", "Evento", "#2e5a7e", function()
		fire("event")
	end)
	eventIcon, eventTime, eventDot = eic, etl, ed
	K.tag("side:event", eb)
	-- evento de fim de ano (só aparece de 15/12 a 6/1)
	local xb, _, _, xd = sideButton(side, "🎄", "Natal", "#2f7a3a", function()
		fire("xmas")
	end)
	xmasBtn, xmasDot = xb, xd
	xb.Visible = false
	local hb, hic, _, hd = sideButton(side, "📜", "Data", "#8a6224", function()
		fire("hist")
	end)
	histBtn, histIcon, histDot = hb, hic, hd
	hb.Visible = false
	-- aba de metal para recolher os atalhos e ver a base inteira
	-- começa recolhido: a tela fica limpa e a base aparece inteira (a bolinha vermelha avisa novidades)
	local open = false
	local TOG_Y = SIDE_Y + 6
	side.Position = UDim2.new(1, sideW + 20, 0, SIDE_Y)
	local tog = K.new("TextButton", { Name = "Recolher", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, TOG_Y), Size = UDim2.fromOffset(22, 52), BackgroundColor3 = Color3.new(1, 1, 1), Text = "◀", Font = K.BOLD, TextSize = 15, TextColor3 = Color3.fromHex("#ffd978"), AutoButtonColor = false }, root)
	K.navy(tog, "#3a63a0", "#0d1729")
	K.corner(tog, 8)
	K.stroke(tog, Color3.fromHex("#e9b949"), 1.8, 0)
	K.outline(tog, Color3.fromHex("#2a1a04"), 0.2)
	local td = K.alertDot(tog, 14, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 2, 0, 2) })
	sideToggleDot = td
	K.tag("btn:sideToggle", tog)
	tog.Activated:Connect(function()
		open = not open
		K.tween(side, 0.25, { Position = open and UDim2.new(1, -6, 0, SIDE_Y) or UDim2.new(1, sideW + 20, 0, SIDE_Y) })
		K.tween(tog, 0.25, { Position = open and UDim2.new(1, -6 - sideW - 4, 0, TOG_Y) or UDim2.new(1, -6, 0, TOG_Y) })
		tog.Text = open and "▶" or "◀"
		tog:SetAttribute("Closed", not open)
		td.Visible = not open and H.anySideDot()
	end)
	tog:SetAttribute("Closed", true)
	H.sideOpen = function()
		return open
	end

	-- barra de baixo: base de metal azul com friso de ouro; à esquerda o grande medalhão Mapa/Base,
	-- depois as abas ilustradas (cada uma na cor do assunto)
	local TABS = 6
	local navW = NAV_MAP + TABS * (NAV_TAB + NAV_GAP) + 4
	local nav = K.new("Frame", { Name = "Menu", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -2), Size = UDim2.fromOffset(navW, 84), BackgroundTransparency = 1 }, root)
	local base = K.new("Frame", { Name = "Base", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 0), Size = UDim2.new(1, -36, 0, 52), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.04, BorderSizePixel = 0, Active = false }, nav)
	K.navy(base, "#2c4a7c", "#0a1222")
	K.corner(base, 14)
	K.stroke(base, Color3.fromHex("#e9b949"), 2, 0)
	-- friso de ouro no alto da base
	local frieze = K.new("Frame", { Name = "Friso", Position = UDim2.fromOffset(14, 3), Size = UDim2.new(1, -28, 0, 2), BorderSizePixel = 0, Active = false }, base)
	K.gold(frieze, 0)
	local vbtn = K.new("TextButton", { Name = "Mapa", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(NAV_MAP, 84), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, nav)
	local glowM = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 40), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = Color3.fromHex("#ffd76a"), BackgroundTransparency = 0.82, BorderSizePixel = 0, Active = false }, vbtn)
	K.round(glowM)
	local _, mCore = K.medallion(vbtn, 74, "#c8382e", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3) })
	local vic = K.new("TextLabel", { Position = UDim2.fromOffset(0, -2), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "🗺️", TextSize = 34, ZIndex = 3 }, mCore)
	local vtxt = labelPlate(vbtn, "Mapa", 63, 68, 19, 4)
	vtxt.Font = K.HEAD
	local cst = vtxt:FindFirstChildOfClass("UITextSizeConstraint")
	if cst then
		cst.MaxTextSize = 15
	end
	K.shine(mCore, 4.2)
	K.squish(vbtn)
	vbtn.Activated:Connect(function()
		fire("toggleView")
	end)
	navViewText, navViewIcon = vtxt, vic
	K.tag("nav:world", vbtn)
	local function tabX(i: number): number
		return NAV_MAP + (i - 1) * (NAV_TAB + NAV_GAP)
	end
	navButton(nav, tabX(1), "⭐", "Líderes", "#c08a1e", function()
		fire("heroes")
	end)
	navButton(nav, tabX(2), "⚔️", "Exército", "#b0402e", function()
		fire("army")
	end)
	-- cadeado da aba (recurso trancado pelo QG): ícone apagado e selo com o nível
	local function navLock(id: string, b: GuiObject, ic: TextLabel, face: GuiObject)
		local lk = K.new("TextLabel", { Name = "Cadeado", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(NAV_TAB - 10, 16), BackgroundColor3 = Color3.fromHex("#0a1220"), BackgroundTransparency = 0.15,
			Font = K.BOLD, TextSize = 11, TextColor3 = Color3.fromHex("#ffd978"), Text = "🔒 QG " .. G.featureHq(id), Visible = false, ZIndex = 6 }, b)
		K.corner(lk, 6)
		K.stroke(lk, Color3.fromHex("#e9b949"), 1, 0.3)
		-- véu escuro sobre a face colorida enquanto estiver trancada
		local veil = K.new("Frame", { Name = "Veu", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#05080e"), BackgroundTransparency = 0.45, BorderSizePixel = 0, Visible = false, ZIndex = 3, Active = false }, face)
		K.corner(veil, 9)
		table.insert(navLocks, { id = id, lock = lk, icon = ic, face = veil })
	end
	local rb3, ric, _, _, rface = navButton(nav, tabX(3), "🔬", "Pesquisa", "#2a8a8a", function()
		fire("research")
	end)
	navLock("research", rb3, ric, rface)
	K.tag("nav:research", rb3)
	local ab, aic, _, adot, aface = navButton(nav, tabX(4), "🚩", "Aliança", "#2f6ab8", function()
		fire("alliance")
	end)
	navLock("alliance", ab, aic, aface)
	allyDot = adot
	K.tag("nav:alliance", ab)
	navButton(nav, tabX(5), "🎒", "Itens", "#8a5a2e", function()
		fire("items")
	end)
	local _, _, _, rd = navButton(nav, tabX(6), "📜", "Relatórios", "#6a4a9a", function()
		fire("reports")
	end)
	repDot = rd

	-- mapa: coordenadas e voltar para a base
	worldHud = K.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Visible = false }, root)
	K.list(worldHud, 6, true)
	coordsLabel = K.label(worldHud, "", 14, { Size = UDim2.fromOffset(134, 36), AutomaticSize = Enum.AutomaticSize.None, BackgroundTransparency = 0.1, TextXAlignment = Enum.TextXAlignment.Center, Font = K.BOLD })
	K.navy(coordsLabel, "#2a4774", "#0a1222")
	K.corner(coordsLabel, 10)
	K.stroke(coordsLabel, Color3.fromHex("#e9b949"), 1.5, 0.2)
	K.outline(coordsLabel, Color3.fromHex("#060a12"), 0.4)
	K.button(worldHud, "📍 Minha base", "gold", function()
		fire("focusHome")
	end)
	K.button(worldHud, "★ Território", "ghost", function()
		fire("profile")
	end)

	-- faixa do Chat do Reino (canto de baixo, na base): última mensagem; toque abre o chat
	local strip = K.new("TextButton", { Name = "ChatReino", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.fromOffset(356, 38), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.12, Text = "", AutoButtonColor = true }, root)
	K.navy(strip, "#2a4774", "#0a1222")
	K.corner(strip, 19)
	K.stroke(strip, Color3.fromHex("#e9b949"), 1.5, 0.2)
	local _, chatCore = K.medallion(strip, 34, "#2f7fb0", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0) })
	K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, Text = "💬", TextColor3 = K.C.paper, ZIndex = 2 }, chatCore)
	chatText = K.new("TextLabel", {
		Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -54, 1, 0), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13,
		TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true,
		Text = '<font color="#c9b98a">Chat do Reino: toque para conversar</font>',
	}, strip)
	local dot = K.alertDot(strip, 14, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(32, 6) })
	chatDot = dot
	K.squish(strip)
	K.tag("hud:chat", strip)
	strip.Activated:Connect(function()
		fire("chat")
	end)
	chatStrip = strip

	-- minimapa do mapa-múndi (toque para ir até o lugar)
	miniFrame = K.new("TextButton", { Name = "Minimapa", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -54), Size = UDim2.fromOffset(MINI, MINI), BackgroundColor3 = K.C.ink, Text = "", AutoButtonColor = false, Visible = false, ClipsDescendants = true }, root)
	K.corner(miniFrame, 8)
	K.stroke(miniFrame, Color3.fromHex("#3a2406"), 1.5, 0)
	K.tag("hud:minimap", miniFrame)
	-- moldura de metal dourado atrás do minimapa (irmã: o minimapa limpa os próprios filhos ao redesenhar)
	local mold = K.new("Frame", { Name = "MiniMoldura", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -49), Size = UDim2.fromOffset(MINI + 10, MINI + 10), Visible = false, ZIndex = 0 }, root)
	K.gold(mold, 135)
	K.corner(mold, 12)
	K.stroke(mold, Color3.fromHex("#2a1a04"), 1.2, 0.2)
	local north = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = Color3.fromHex("#b3261e"), Text = "N", Font = K.HEAD, TextSize = 14, TextColor3 = Color3.fromHex("#fff4d6"), ZIndex = 6, Visible = false }, root)
	K.round(north)
	K.stroke(north, Color3.fromHex("#f2c14e"), 1.5, 0)
	north.Position = UDim2.new(0, 8 + MINI / 2, 1, -54 - MINI)
	local mf = miniFrame :: TextButton
	mf:GetPropertyChangedSignal("Visible"):Connect(function()
		mold.Visible = mf.Visible
		north.Visible = mf.Visible
	end)
	miniFrame.InputBegan:Connect(function(io: InputObject)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			local rel = Vector2.new(io.Position.X, io.Position.Y) - miniFrame.AbsolutePosition
			local n = Data.MAP
			local x = math.clamp(math.floor(rel.X / MINI * n), 0, n - 1)
			local y = math.clamp(math.floor(rel.Y / MINI * n), 0, n - 1)
			fire("miniTap", x, y)
		end
	end)
	-- pergaminho: abre a Visão do Reino
	local scroll = K.new("TextButton", { Name = "VisaoReino", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8 + MINI - 18, 1, -54 - MINI + 18), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.fromHex("#2f6fb8"), Text = "📜", TextSize = 22, Font = K.BOLD, Visible = false, ZIndex = 5 }, root)
	K.corner(scroll, 8)
	K.stroke(scroll, K.C.gold, 2, 0)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#4f95e0"), Color3.fromHex("#1f4f90")) }, scroll)
	K.squish(scroll)
	K.tag("hud:overview", scroll)
	scroll.Activated:Connect(function()
		fire("overview")
	end)
	miniScroll = scroll

	-- alerta de ataque
	alertFrame = K.new("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -24, 0, 44), Size = UDim2.fromOffset(340, 34), BackgroundColor3 = K.C.red, Visible = false, Text = "", AutoButtonColor = true }, root)
	K.corner(alertFrame, 10)
	alertText = K.new("TextLabel", { Size = UDim2.new(1, -12, 1, -4), Position = UDim2.fromOffset(6, 2), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextScaled = true, TextColor3 = K.C.paper }, alertFrame)
	K.new("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 9 }, alertText)
	K.squish(alertFrame)
	alertFrame.Activated:Connect(function()
		-- ofensiva do mapa: abre a interceptação; de jogador real: Cessar-Fogo (itens)
		local inc = lastS and lastS.incoming and lastS.incoming[1]
		if inc and not inc.pl then
			fire("intercept", inc.id)
		else
			fire("items")
		end
	end)
	TweenService:Create(alertFrame, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundColor3 = Color3.fromHex("#7a1f1f") }):Play()

	-- avisos
	toastsFrame = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 84), Size = UDim2.fromOffset(380, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 50 }, root)
	K.list(toastsFrame, 4, false, Enum.HorizontalAlignment.Center)
end

-- abertura: faixas de cinema + título que aparece e some
function H.introTitle(cityName: string?, dur: number?)
	if not root then
		return
	end
	local hold = dur or 3.6
	local ov = K.new("Frame", { Name = "Intro", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 90 }, root)
	local function bar(top: boolean)
		local b = K.new("Frame", {
			AnchorPoint = Vector2.new(0, top and 0 or 1), Position = UDim2.fromScale(0, top and 0 or 1),
			Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 90,
		}, ov)
		K.tween(b, 0.6, { Size = UDim2.new(1, 0, 0.11, 0) })
		return b
	end
	-- véu escuro com vinheta: o título fica legível por cima do HUD
	local veil = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#0b0d08"), BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 89 }, ov)
	K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 0) }) }, veil)
	local b1, b2 = bar(true), bar(false)
	local box = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(560, 170), BackgroundTransparency = 1, ZIndex = 91 }, ov)
	local title = K.new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 86), BackgroundTransparency = 1, Text = "7x KINGDOM", Font = K.HEAD, TextSize = 78,
		TextColor3 = K.C.gold, TextStrokeTransparency = 0.35, TextStrokeColor3 = Color3.fromHex("#2a1a05"), TextTransparency = 1, ZIndex = 92,
	}, box)
	local line = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 92), Size = UDim2.fromOffset(0, 3), BackgroundColor3 = K.C.gold, BorderSizePixel = 0, ZIndex = 92 }, box)
	local sub = K.new("TextLabel", {
		Position = UDim2.fromOffset(0, 104), Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1,
		Text = "1914 – 1991  ·  GUERRA · ESTRATÉGIA · IMPÉRIO", Font = K.BOLD, TextSize = 20,
		TextColor3 = K.C.paper, TextStrokeTransparency = 0.5, TextTransparency = 1, ZIndex = 92,
	}, box)
	local city = K.new("TextLabel", {
		Position = UDim2.fromOffset(0, 136), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1,
		Text = (cityName and cityName ~= "") and ("Bem-vindo, Comandante " .. cityName) or "Bem-vindo, Comandante", Font = K.BODY, TextSize = 17,
		TextColor3 = K.C.khaki, TextStrokeTransparency = 0.6, TextTransparency = 1, ZIndex = 92,
	}, box)
	local sc = K.new("UIScale", { Scale = 1.25 }, box)
	K.tween(sc, 1.4, { Scale = 1 })
	K.tween(title, 0.9, { TextTransparency = 0 })
	K.tween(line, 1.1, { Size = UDim2.fromOffset(420, 3) })
	K.tween(sub, 1.3, { TextTransparency = 0 })
	K.tween(city, 1.6, { TextTransparency = 0 })
	local gone = false
	local function close()
		if gone then
			return
		end
		gone = true
		for _, l in { title, sub, city } do
			TweenService:Create(l, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
		TweenService:Create(line, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(veil, TweenInfo.new(1.0), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(b1, TweenInfo.new(0.7), { Size = UDim2.new(1, 0, 0, 0) }):Play()
		TweenService:Create(b2, TweenInfo.new(0.7), { Size = UDim2.new(1, 0, 0, 0) }):Play()
		task.delay(1.05, function()
			ov:Destroy()
		end)
	end
	task.delay(hold, close)
	return close
end

-- primeira entrada: escolher o idioma (textos bilíngues, nunca traduzidos)
function H.langPicker(current: string, onPick: (string) -> ())
	if not root then
		return
	end
	local function keep(class: string, props: { [string]: any }, parent: Instance): any
		local o = Instance.new(class)
		o:SetAttribute("NoTr", true)
		for k, v in props do
			(o :: any)[k] = v
		end
		o.Parent = parent
		return o
	end
	local ov = K.new("TextButton", { Name = "LangPicker", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#0b0d08"), BackgroundTransparency = 0.25, Text = "", AutoButtonColor = false, ZIndex = 120 }, root)
	local box = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 250), BackgroundColor3 = K.C.olive2, ZIndex = 121 }, ov)
	K.corner(box, 16)
	K.navy(box, "#2b4370", "#111c31")
	K.ornate(box, 16, 124)
	keep("TextLabel", { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Text = "🌐  Idioma  ·  Language", Font = K.HEAD, TextSize = 32, TextColor3 = K.C.gold, TextStrokeTransparency = 0.5, ZIndex = 122 }, box)
	keep("TextLabel", { Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "Escolha o idioma  ·  Choose your language  ·  Elige tu idioma", Font = K.BODY, TextSize = 15, TextColor3 = K.C.paper, ZIndex = 122 }, box)
	local opts = { { "pt", "🇧🇷", "Português" }, { "en", "🇺🇸", "English" }, { "es", "🇪🇸", "Español" } }
	for i, o in opts do
		local on = o[1] == current
		local b = keep("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5 + (i - 2) * 0.31, 0, 0, 100), Size = UDim2.fromOffset(180, 120),
			BackgroundColor3 = on and Color3.fromHex("#6b5a22") or Color3.fromHex("#1e2c46"), Text = "", AutoButtonColor = true, ZIndex = 122,
		}, box)
		K.corner(b, 14)
		K.stroke(b, on and K.C.gold or Color3.fromHex("#3b567e"), on and 3 or 2, 0)
		keep("TextLabel", { Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Text = o[2], TextSize = 48, Font = K.BOLD, TextColor3 = Color3.new(1, 1, 1), ZIndex = 123 }, b)
		keep("TextLabel", { Position = UDim2.fromOffset(0, 72), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Text = o[3], TextSize = 24, Font = K.HEAD, TextColor3 = on and K.C.gold or K.C.paper, ZIndex = 123 }, b)
		K.tag("btn:pickLang-" .. o[1], b)
		b.Activated:Connect(function()
			if K.onPress then
				K.onPress(b)
			end
			onPick(o[1])
			K.tween(box, 0.2, { Size = UDim2.fromOffset(580, 225) })
			K.tween(ov, 0.25, { BackgroundTransparency = 1 })
			task.delay(0.25, function()
				ov:Destroy()
			end)
		end)
	end
	local sc = K.new("UIScale", { Scale = 0.85 }, box)
	K.tween(sc, 0.3, { Scale = 1 })
	return ov
end

function H.toast(msg: string, kind: string?)
	if not toastsFrame then
		return
	end
	local col = (kind == "good" and Color3.fromHex("#2f6a2a")) or (kind == "bad" and Color3.fromHex("#8a2a22")) or Color3.fromHex("#2a4572")
	local t = K.new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = col, Text = msg, TextWrapped = true,
		Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper, ZIndex = 51, LayoutOrder = math.floor(os.clock() * 100),
		TextStrokeColor3 = Color3.fromHex("#060a12"), TextStrokeTransparency = 0.5,
	}, toastsFrame)
	-- aviso em placa de vidro: cor do tipo em cima, escurecendo, com fio dourado
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(120, 120, 120)) }, t)
	K.corner(t, 10)
	K.stroke(t, Color3.fromHex("#e9b949"), 1.2, 0.35)
	K.pad(t, 12, 7)
	-- entra deslizando/saltando
	t.BackgroundTransparency = 1
	t.TextTransparency = 1
	K.tween(t, 0.2, { BackgroundTransparency = 0, TextTransparency = 0 })
	K.pop(t, 0.7, 0.32)
	local kids = toastsFrame:GetChildren()
	local labels = {}
	for _, k in kids do
		if k:IsA("TextLabel") then
			table.insert(labels, k)
		end
	end
	if #labels > 4 then
		table.sort(labels, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		labels[1]:Destroy()
	end
	task.delay(3.6, function()
		if t.Parent then
			TweenService:Create(t, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			task.wait(0.45)
			t:Destroy()
		end
	end)
end

-- janela de recompensas: raios de luz girando em duas camadas, faixa com o título que "salta",
-- prêmios em medalhões entrando um a um com os números contando, faíscas e confete.
-- Ao tocar, os recursos voam para os contadores do topo.
local rewardView: GuiObject? = nil
local REW_ORDER = { "gems", "food", "steel", "oil", "gold" }
function H.rewards(rew, title: string?)
	if not root or type(rew) ~= "table" or next(rew) == nil then
		return
	end
	if rewardView then
		rewardView:Destroy()
	end
	local ov = K.new("TextButton", { Name = "Recompensas", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#03060d"), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 60 }, root)
	rewardView = ov
	K.tween(ov, 0.2, { BackgroundTransparency = 0.28 })
	Fx.vignette(ov, 60, 0.55)
	local center = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(560, 300), BackgroundTransparency = 1, ZIndex = 61 }, ov)
	-- luz atrás dos prêmios: brilho macio, leque largo dourado e leque fino claro girando ao contrário
	local back = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 61 }, center)
	Fx.glow(back, 340, Color3.fromHex("#ffe9a0"), 61, 0.6)
	Fx.rays(back, { n = 12, len = 560, width = 48, alpha = 0.5, period = 14, z = 61 })
	Fx.rays(back, { n = 8, len = 400, width = 16, alpha = 0.55, period = 20, dir = -1, z = 61, color = Color3.fromHex("#fff8e0") })
	Fx.sparkles(back, 10, 210, nil, 62)
	-- faixa do título (pontas lisas: o fundo atrás muda o tempo todo)
	local ribbon = K.ribbon(center, title or "RECOMPENSAS", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(0, 52), TextSize = 30, ZIndex = 64 })
	for _, d in ribbon:GetChildren() do
		if d.Name == "Ponta" then
			for _, n in d:GetChildren() do
				if n:IsA("Frame") then
					n:Destroy()
				end
			end
			(d :: Frame).Size = UDim2.fromOffset(26, 36)
		end
	end
	K.new("UISizeConstraint", { MaxSize = Vector2.new(460, 48) }, ribbon)
	K.pop(ribbon, 1.5, 0.45)
	-- prêmios em medalhões
	local tiles = {}
	for _, res in REW_ORDER do
		local v = rew[res]
		if type(v) == "number" and v > 0 then
			table.insert(tiles, { icon = Data.RES_ICON[res], amt = v, gem = res == "gems", theme = K.RES_THEME[res] })
		end
	end
	if rew.items then
		local keys = {}
		for k in rew.items do
			if Data.ITEMS[k] then
				table.insert(keys, k)
			end
		end
		table.sort(keys, function(a, b)
			return (Data.ITEMS[a].order or 0) < (Data.ITEMS[b].order or 0)
		end)
		for _, k in keys do
			local it = Data.ITEMS[k]
			local cnt = rew.items[k]
			table.insert(tiles, { icon = K.itemIcon(it), cap = K.shortItem(it), count = cnt > 1 and ("×" .. cnt) or nil, theme = K.itemTheme(it) })
		end
	end
	local n = #tiles
	local per = math.min(math.max(n, 1), 5)
	local TW, TH, GAP = 84, 92, 10 -- medalhão: largura, altura e espaço
	local holder = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(per * (TW + GAP) - GAP, math.ceil(n / 5) * (TH + GAP)), BackgroundTransparency = 1, ZIndex = 63 }, center)
	K.list(holder, GAP, false, Enum.HorizontalAlignment.Center)
	local rowF: Frame? = nil
	for i, t in tiles do
		if (i - 1) % 5 == 0 then
			rowF = K.new("Frame", { Size = UDim2.new(1, 0, 0, TH), BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 63 }, holder)
			K.list(rowF :: Frame, GAP, true, Enum.HorizontalAlignment.Center)
		end
		local cell = K.new("Frame", { Size = UDim2.fromOffset(TW, TH), LayoutOrder = i, BackgroundTransparency = 1, ZIndex = 64 }, rowF)
		local tile = K.new("Frame", { Size = UDim2.fromScale(1, 1), ZIndex = 64 }, cell)
		local inner = Fx.rarityFrame(tile, 2, 12, t.gem and Color3.fromHex("#2ea6cf") or nil, 3)
		inner.ZIndex = 64
		-- reflexo de vidro na metade de cima
		local gl = K.new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 0.42, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = 64 }, inner)
		K.corner(gl, 9)
		K.icon(inner, t.icon, 54, t.theme, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), ZIndex = 65 }, { z = 65 })
		local plate = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -8, 0, 24), BackgroundColor3 = Color3.fromHex("#060b16"), BackgroundTransparency = 0.35, ZIndex = 65 }, inner)
		K.corner(plate, 7)
		local cap = K.new("TextLabel", { Position = UDim2.fromOffset(3, 0), Size = UDim2.new(1, -6, 1, 0), BackgroundTransparency = 1, Text = t.cap or "", Font = K.BOLD, TextSize = 15, TextColor3 = t.gem and K.C.gem or K.C.paper, TextScaled = true, TextStrokeColor3 = Color3.fromHex("#05080f"), TextStrokeTransparency = 0.2, ZIndex = 66 }, plate)
		K.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 9 }, cap)
		if t.amt then
			Fx.countUp(cap, t.amt, 0.9, U.fmt, 0.25 + i * 0.09)
		end
		if t.count then
			local c = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -5), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = K.C.red, Text = t.count, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, ZIndex = 68 }, tile)
			K.corner(c, 7)
			K.stroke(c, Color3.fromHex("#ffe7a0"), 1.5, 0)
			K.pad(c, 5, 0)
		end
		-- entra com mola, um depois do outro
		local sc = K.scale(cell)
		sc.Scale = 0
		TweenService:Create(sc, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.15 + i * 0.09), { Scale = 1 }):Play()
	end
	Fx.confetti(center, 32, 67, 280)
	local hint = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70 + math.ceil(n / 5) * (TH + GAP) + 4), Size = UDim2.fromOffset(300, 24), BackgroundTransparency = 1, Text = "Toque para continuar", Font = K.BOLD, TextSize = 17, TextColor3 = Color3.fromHex("#fff1cf"), TextStrokeColor3 = Color3.fromHex("#05080f"), TextStrokeTransparency = 0.3, ZIndex = 63 }, center)
	TweenService:Create(hint, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { TextTransparency = 0.45 }):Play()
	if H.onRewards then
		H.onRewards()
	end
	local opened = os.clock()
	ov.Activated:Connect(function()
		if os.clock() - opened < 0.5 or ov:GetAttribute("closing") then
			return
		end
		ov:SetAttribute("closing", true)
		local from = holder.AbsolutePosition + holder.AbsoluteSize / 2
		for _, r in { "food", "steel", "oil", "gold", "gems" } do
			if (rew[r] or 0) > 0 then
				H.flyRes(r, from)
			end
		end
		K.tween(ov, 0.2, { BackgroundTransparency = 1 })
		K.tween(K.scale(center), 0.2, { Scale = 0.6 })
		task.delay(0.22, function()
			ov:Destroy()
			if rewardView == ov then
				rewardView = nil
			end
		end)
	end)
	K.tag("rewards", ov)
end
H.onRewards = nil :: (() -> ())?

-- ícones do recurso coletado voam da construção até o contador do topo
function H.flyRes(res: string, from: Vector2)
	local c = chips[res]
	if not c or not screen then
		return
	end
	local k = scale and scale.Scale or 1
	local target = c.AbsolutePosition + Vector2.new(16 * k, c.AbsoluteSize.Y / 2)
	local icon = Data.RES_ICON[res] or "💰"
	for i = 1, 6 do
		local start = from + Vector2.new(math.random(-26, 26), math.random(-18, 18))
		local l = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(start.X, start.Y), Size = UDim2.fromOffset(30 * k, 30 * k), BackgroundTransparency = 1, Text = icon, TextScaled = true, ZIndex = 80 }, screen)
		K.pop(l, 0.3, 0.2)
		task.delay(0.12 + i * 0.05, function()
			local tw = K.tween(l, 0.5, { Position = UDim2.fromOffset(target.X, target.Y), Size = UDim2.fromOffset(18 * k, 18 * k) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tw.Completed:Connect(function()
				l:Destroy()
				if i == 6 then
					K.pop(c, 1.18, 0.3)
				end
			end)
		end)
	end
end

-- comemoração no centro da tela para momentos importantes (vitória, derrota, nível, VIP, captura):
-- medalhão com raios girando, fita com o título, número contando (nível/VIP) e confete. Não bloqueia toques.
local BANNER = {
	win = { title = "VITÓRIA", col = "#ffd76a", ray = "#ffd76a", medal = "#8a5a12", ribbon = "#c8382e", icon = "🏆", party = true },
	lose = { title = "DERROTA", col = "#ff9a8a", ray = "#ff6a5a", medal = "#5a1a16", ribbon = "#4a4f5e", icon = "💥", party = false },
	level = { title = "QG MELHORADO", col = "#b8f27a", ray = "#c8ff8a", medal = "#2f6a22", ribbon = "#2f7a3a", icon = "🏛️", party = true },
	vip = { title = "VIP AUMENTOU", col = "#ffd76a", ray = "#ffe08a", medal = "#6a4a0c", ribbon = "#8a5a12", icon = "👑", party = true },
	capture = { title = "FORTE CAPTURADO", col = "#9fe2ff", ray = "#9fe2ff", medal = "#14466a", ribbon = "#1f5f9a", icon = "🚩", party = true },
}
local bannerQ: { { big: string, msg: string } } = {}
local bannerBusy = false
H.onBanner = nil :: ((string) -> ())?
-- monta a comemoração e devolve o quadro e quanto tempo ele fica na tela
function H.celebrate(big: string, msg: string): (Frame?, number)
	if not root then
		return nil, 0
	end
	local st = BANNER[big] or BANNER.win
	local col = Color3.fromHex(st.col)
	local f = K.new("Frame", { Name = "Banner", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 60, Active = false }, root) :: Frame
	local mid = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 60, Active = false }, f)
	-- faixa escura atravessando a tela, com filetes na cor do momento abrindo dos lados
	local band = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.fromOffset(880, 96), BackgroundColor3 = Color3.fromHex("#060b16"), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 60, Active = false }, mid)
	K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.25), NumberSequenceKeypoint.new(0.75, 0.25), NumberSequenceKeypoint.new(1, 1) }) }, band)
	local lines = {}
	for _, y in { 0, 1 } do
		local ln = K.new("Frame", { AnchorPoint = Vector2.new(0.5, y), Position = UDim2.fromScale(0.5, y), Size = UDim2.new(0, 0, 0, 2), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 61, Active = false }, band)
		K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, ln)
		table.insert(lines, ln)
	end
	-- medalhão com raios atrás
	local medal = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -34), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 62, Active = false }, mid)
	-- sombra redonda atrás dos raios: destaca a luz mesmo sobre a cidade clara
	Fx.glow(medal, 360, Color3.fromHex("#05080f"), 60, 0.35)
	if st.party then
		Fx.glow(medal, 230, col, 61, 0.55)
		Fx.rays(medal, { n = 12, len = 400, width = 40, alpha = 0.5, period = 12, z = 61, color = Color3.fromHex(st.ray) })
		Fx.sparkles(medal, 8, 82, nil, 63)
	else
		Fx.rays(medal, { n = 8, len = 300, width = 30, alpha = 0.7, period = 30, z = 61, color = Color3.fromHex(st.ray) })
	end
	local m = K.medal(medal, st.icon, 86, st.medal, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 63 })
	Fx.lift(m, 63)
	-- nível / VIP: o número aparece grande e conta até o novo valor
	local num = (big == "level" or big == "vip") and tonumber(string.match(msg, "(%d+)")) or nil
	if num then
		local core = m:FindFirstChild("Centro")
		local icon = core and core:FindFirstChild("Icone")
		if icon and icon:IsA("TextLabel") then
			icon.Position = UDim2.fromOffset(0, -18)
			icon.TextSize = 24
			local nl = K.new("TextLabel", { Position = UDim2.fromScale(0, 0.3), Size = UDim2.fromScale(1, 0.62), BackgroundTransparency = 1, Text = tostring(num), Font = K.HEAD, TextSize = 40, TextColor3 = Color3.fromHex("#fff4d6"), TextStrokeColor3 = Color3.fromHex("#1a1206"), TextStrokeTransparency = 0.1, ZIndex = 66 }, icon.Parent)
			Fx.countUp(nl, num, 0.8, function(v: number): string
				return tostring(v)
			end, 0.25)
		end
	end
	local msc = K.scale(m)
	msc.Scale = 0.2
	K.tween(msc, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	-- fita com o título
	local rib = K.ribbon(mid, st.title, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 30), Size = UDim2.fromOffset(0, 52), TextSize = 32, ZIndex = 64 }, st.ribbon)
	for _, d in rib:GetChildren() do
		if d.Name == "Ponta" then
			for _, nn in d:GetChildren() do
				if nn:IsA("Frame") then
					nn:Destroy()
				end
			end
			(d :: Frame).Size = UDim2.fromOffset(24, 34)
		end
	end
	rib.TextColor3 = col:Lerp(Color3.new(1, 1, 1), 0.55)
	K.pop(rib, 1.7, 0.42)
	local sub = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 60), Size = UDim2.fromOffset(700, 26), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 17, TextColor3 = K.C.paper, Text = msg, TextTransparency = 1, TextTruncate = Enum.TextTruncate.AtEnd, TextStrokeColor3 = Color3.fromHex("#05080f"), TextStrokeTransparency = 0.25, ZIndex = 64 }, mid)
	K.tween(band, 0.25, { BackgroundTransparency = 0 })
	for _, ln in lines do
		K.tween(ln, 0.5, { Size = UDim2.new(0.8, 0, 0, 2) }, Enum.EasingStyle.Quart)
	end
	K.tween(sub, 0.4, { TextTransparency = 0 })
	if st.party then
		Fx.confetti(mid, 36, 65, 320)
	else
		-- derrota: tremidinha
		local t0 = TweenService:Create(m, TweenInfo.new(0.06, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 5, true), { Rotation = 8 })
		t0.Completed:Connect(function()
			m.Rotation = 0
		end)
		t0:Play()
	end
	return f, 2.7
end
local function showNextBanner()
	local item = table.remove(bannerQ, 1)
	if not item or not root then
		bannerBusy = false
		return
	end
	bannerBusy = true
	local f, dur = H.celebrate(item.big, item.msg)
	if H.onBanner then
		H.onBanner(item.big)
	end
	task.delay(dur, function()
		if f then
			-- some encolhendo e apagando
			for _, d in f:GetDescendants() do
				if d:IsA("TextLabel") then
					K.tween(d, 0.3, { TextTransparency = 1, TextStrokeTransparency = 1, BackgroundTransparency = 1 })
				elseif d:IsA("Frame") then
					K.tween(d, 0.3, { BackgroundTransparency = 1 })
				elseif d:IsA("UIStroke") then
					K.tween(d, 0.3, { Transparency = 1 })
				end
			end
			task.wait(0.35)
			f:Destroy()
		end
		showNextBanner()
	end)
end
function H.banner(big: string, msg: string)
	if #bannerQ >= 3 then
		return -- não acumula fila infinita
	end
	table.insert(bannerQ, { big = big, msg = msg })
	if not bannerBusy then
		showNextBanner()
	end
end

-- ---------- filas (estrutura) + timers ----------
local qKey = ""
local timers = {} :: { { label: TextLabel, fill: Frame, kind: string, i: any } }
-- ícone e cor do medalhão de cada fila
local Q_ICON = { build = { "🔨", "#a8701e" }, train = { "⚔️", "#a83a2a" }, research = { "🔬", "#2a7a8a" }, heal = { "🩹", "#3a8a4a" } }
local function rebuildQueues(s)
	for _, c in queuesFrame:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	timers = {}
	for n, q in G.queues(s) do
		local busy = q.q ~= nil
		local b = K.new("TextButton", { Size = UDim2.new(1, 0, 0, busy and 40 or 26), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = busy and 0.06 or 0.3, Text = "", AutoButtonColor = true, LayoutOrder = n }, queuesFrame)
		K.corner(b, busy and 20 or 13)
		K.stroke(b, Color3.fromHex(busy and "#e9b949" or "#c8922e"), busy and 1.5 or 1, busy and 0.15 or 0.55)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(busy and "#34558a" or "#1d3050"), Color3.fromHex("#0a1222")) }, b)
		if busy then
			local qi = Q_ICON[q.kind] or Q_ICON.build
			local _, core = K.medallion(b, 36, qi[2], { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0) })
			K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = qi[1], TextSize = 15, ZIndex = 2 }, core)
			local l = K.new("TextLabel", { Position = UDim2.fromOffset(42, 3), Size = UDim2.new(1, -52, 0, 17), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true, TextStrokeColor3 = Color3.fromHex("#060a12"), TextStrokeTransparency = 0.3 }, b)
			-- trilho cavado com enchimento dourado e reflexo
			local bg = K.new("Frame", { Position = UDim2.fromOffset(42, 23), Size = UDim2.new(1, -54, 0, 10), BackgroundColor3 = Color3.fromHex("#050a14"), BorderSizePixel = 0 }, b)
			K.corner(bg, 5)
			K.stroke(bg, Color3.fromHex("#c8922e"), 1, 0.45)
			local fill = K.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = K.C.gold, BorderSizePixel = 0 }, bg)
			K.corner(fill, 5)
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("#fff6c8")), ColorSequenceKeypoint.new(0.45, Color3.fromHex("#f2c14e")), ColorSequenceKeypoint.new(1, Color3.fromHex("#b07418")),
			}) }, fill)
			table.insert(timers, { label = l, fill = fill, kind = q.kind, i = q.i })
			K.squish(b)
			b.Activated:Connect(function()
				fire("speed", q.kind, q.i)
			end)
		else
			K.new("TextLabel", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -16, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "🔨 " .. q.title .. ": livre", TextStrokeColor3 = Color3.fromHex("#060a12"), TextStrokeTransparency = 0.4 }, b)
		end
	end
end

local function updateBuffs(s)
	for stat, ch in buffChips do
		local left = G.boostLeft and G.boostLeft(s, stat) or 0
		ch.f.Visible = left > 0
		if left > 0 then
			ch.l.Text = (stat == "atk" and "⚔️ +20% " or "🛡️ +20% ") .. U.fmtTime(left)
		end
	end
end

function H.tickTimers()
	local s = lastS
	if not s then
		return
	end
	local now = G.now()
	for _, t in timers do
		local q = G.getQueue(s, t.kind, t.i)
		if q then
			local left = q["end"] - now
			local free = t.kind == "build" and left <= G.perks(s).freeSec
			t.label.Text = q.label .. " · " .. (free and '<font color="#9fd18a">GRÁTIS</font>' or U.fmtTime(left))
			t.fill.Size = UDim2.fromScale(math.clamp(1 - left / math.max(1, q["end"] - q.start), 0, 1), 1)
		end
	end
	local offers = G.activeHqOffers(s)
	offersBtn.Visible = #offers > 0
	if #offers > 0 then
		offersTime.Text = U.fmtTime(G.hqOfferLeft(s, offers[1].lvl))
	end
	if eventTime then
		eventTime.Text = U.fmtTime(G.eventEnds() - now)
	end
	updateBuffs(s)
	alertFrame.Visible = #s.incoming > 0
	if #s.incoming > 0 then
		local inc = s.incoming[1]
		local who = inc.pl and ("🚨 " .. inc.name .. ((inc.tag and inc.tag ~= "") and (" [" .. inc.tag .. "]") or "")) or ("⚠ " .. inc.name)
		local more = #s.incoming > 1 and (" (+" .. (#s.incoming - 1) .. ")") or ""
		alertText.Text = who .. " ataca em " .. U.fmtTime(math.max(0, inc.arrive - now)) .. more .. (inc.pl and " · toque para Cessar-Fogo" or (G.interceptFor(s, inc.id) and " · interceptação a caminho" or " · toque para interceptar"))
	end
end

function H.update(s)
	lastS = s
	profileName.Text = s.name
	profilePower.Text = "Poder " .. U.fmt(G.power(s))
	updateBuffs(s)
	local na = s.nation and Data.NATION_BY_ID[s.nation]
	natFlag.Visible = na ~= nil
	if na then
		if natFlagId ~= na.id then
			natFlagId = na.id
			natFlag:ClearAllChildren()
			Flag.icon(natFlag, na.id, 26, 17)
		end
	end
	if levelLabel then
		levelLabel.Text = tostring(G.castle(s))
	end
	local v = G.vipLevel(s)
	vipBadge.Text = "VIP " .. v
	vipBtn.Text = "VIP " .. v
	if avatarId ~= s.heroes[1].id then
		avatarId = s.heroes[1].id
		for _, c in avatarBox:GetChildren() do
			c:Destroy()
		end
		Portrait.make(avatarBox, avatarId)
	end
	for _, r in Data.RES do
		countTo(r, resLabels[r], s.res[r])
	end
	countTo("gems", resLabels.gems, s.gems)
	-- filas: reconstrói só quando muda a estrutura
	local key = ""
	for _, q in G.queues(s) do
		key ..= q.kind .. tostring(q.i) .. (q.q and q.q.label or "-") .. "|"
	end
	if key ~= qKey then
		qKey = key
		rebuildQueues(s)
	end
	-- missão
	local q = Data.QUESTS[s.quest]
	if q then
		local done = q.check(s)
		questTitle.Text = done and "✔ Missão cumprida! Toque para resgatar" or ("Missão " .. s.quest)
		questText.Text = q.text
		if done and not questPulse then
			questPulse = K.pulse(questBox)
		elseif not done and questPulse then
			questPulse:Cancel()
			questPulse = nil
			questBox.BackgroundColor3 = Color3.new(1, 1, 1)
		end
		questBox.Visible = true
	else
		questBox.Visible = false
	end
	loginDot.Visible = s.login.gift == true
	repDot.Visible = (s.unread or 0) > 0
	if allyDot then
		allyDot.Visible = G.sideDotAllowed(s, "alliance") and (G.agiftReady(s) > 0 or s.giftReady == true)
	end
	-- portões por QG: atalhos de recursos trancados somem; abas essenciais ganham cadeado
	for _, nl in navLocks do
		local locked = not G.featureOn(s, nl.id)
		nl.lock.Visible = locked
		nl.icon.TextTransparency = locked and 0.55 or 0
		nl.face.Visible = locked
	end
	if vipSideB then
		vipSideB.Visible = G.featureOn(s, "vip")
	end
	if passSideB then
		passSideB.Visible = G.featureOn(s, "pass")
	end
	if arsenalB and arsenalDot then
		local on = G.featureOn(s, "arsenal")
		arsenalB.Visible = on
		arsenalDot.Visible = on and H.arsenalReady(s)
	end
	missionDot.Visible = G.dailyReady(s) + G.achReady(s) + G.quizReady(s) + G.newsReady(s) + G.cipherReady(s) + G.rangeReady(s) + G.morseReady(s) + G.minesReady(s) > 0
	wheelDot.Visible = G.wheelReady(s) > 0
	passDot.Visible = G.sideDotAllowed(s, "pass") and (G.passReady(s) > 0 or G.cardReady(s))
	if s.arena then
		local ar = s.arena
		local today = G.dayNum() ~= ar.day
		arenaDot.Visible = G.castle(s) >= 3 and (ar.pending ~= nil or today or ar.tickets > 0 or ar.week ~= G.arenaWeek())
	end
	mailDot.Visible = G.mailUnread(s) > 0
	if hubDot then
		hubDot.Visible = G.activitiesReady(s) > 0
	end
	xmasBtn.Visible = G.xmasOn() and G.featureOn(s, "xmas")
	xmasDot.Visible = G.sideDotAllowed(s, "xmas") and G.xmasReady(s) > 0
	local hday = G.histToday()
	if histBtn and histIcon and histDot then
		histBtn.Visible = hday ~= nil and G.featureOn(s, "hist")
		histIcon.Text = hday and hday.ic or "📜"
		histDot.Visible = G.sideDotAllowed(s, "hist") and G.histReady(s) > 0
	end
	if s.event then
		eventIcon.Text = G.event(s).icon
		eventDot.Visible = G.eventReady(s) > 0
	end
	H.tickTimers()
	if sideToggleDot and H.sideOpen and not H.sideOpen() then
		sideToggleDot.Visible = H.anySideDot()
	end
end
-- Arsenal: dá para forjar alguma peça agora? (prédio pronto, forja livre e receita completa)
function H.arsenalReady(s): boolean
	local E = G.EquipData
	if not E or G.equipBuildingLvl(s) < 1 or type(s.eq) ~= "table" or s.eq.q then
		return false
	end
	for _, tpl in E.ITEMS do
		if G.equipCan(s, tpl.id) == nil then
			return true
		end
	end
	return false
end
-- algum atalho lateral com aviso (bolinha vermelha)?
function H.anySideDot(): boolean
	for _, d in sideDots do
		local b = d.Parent :: GuiObject?
		if d.Visible and b and b.Visible then
			return true
		end
	end
	return false
end
H.sideOpen = nil :: (() -> boolean)?

-- minijogo em tela cheia (Defesa Antiaérea): some o HUD enquanto o jogo usa a tela toda
function H.focus(on: boolean)
	if screen then
		screen.Enabled = not on
	end
end
-- modo foto: some a interface; fica só um botão discreto para sair e outro para o giro de câmera
local photoGui: ScreenGui? = nil
function H.photo(on: boolean, onSpin: (() -> ())?, onExit: (() -> ())?)
	if screen then
		screen.Enabled = not on
	end
	if photoGui then
		photoGui:Destroy()
		photoGui = nil
	end
	if not on then
		return
	end
	local g = K.new("ScreenGui", { Name = "ModoFoto", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 6 }, gui)
	photoGui = g
	local bar = K.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1 }, g)
	K.list(bar, 6, true)
	local spin = K.button(bar, "🎬 Giro", "ghost", function()
		if onSpin then
			onSpin()
		end
	end, { BackgroundTransparency = 0.4 })
	K.tag("btn:photoSpin", spin)
	local ex = K.button(bar, "✕ Sair", "ghost", function()
		H.photo(false)
		if onExit then
			onExit()
		end
	end, { BackgroundTransparency = 0.4 })
	K.tag("btn:photoExit", ex)
end
-- visita à base de outro jogador: some o HUD e aparece só a faixa com o nome e o botão de voltar
local visitGui: ScreenGui? = nil
function H.visit(title: string?, onBack: (() -> ())?, salute: { text: string, why: string?, onClick: () -> () }?)
	if screen then
		screen.Enabled = title == nil
	end
	if visitGui then
		visitGui:Destroy()
		visitGui = nil
	end
	if not title then
		return
	end
	local g = K.new("ScreenGui", { Name = "Visita", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 6 }, gui) :: ScreenGui
	visitGui = g
	local bar = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(0, 52), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = K.C.ink, BackgroundTransparency = 0.15 }, g)
	K.corner(bar, 12)
	K.stroke(bar, K.C.gold, 1.5, 0.2)
	K.pad(bar, 6, 10)
	K.list(bar, 10, true)
	K.label(bar, "👁  Visitando a base de <b>" .. title .. "</b>", 17, { Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, TextWrapped = false, TextYAlignment = Enum.TextYAlignment.Center })
	if salute then
		local sb = K.button(bar, salute.text, "blue", salute.onClick)
		K.tag("btn:salute", sb)
		if salute.why then
			K.disable(sb, salute.why)
		end
	end
	K.tag("btn:visitBack", K.button(bar, "🏰 Voltar à minha base", "gold", function()
		if onBack then
			onBack()
		end
	end))
end
-- última mensagem do Chat do Reino na faixa (texto já formatado)
function H.chatLine(text: string, unread: boolean)
	if chatText then
		chatText.Text = text
	end
	if chatDot then
		chatDot.Visible = unread
	end
	if chatStrip and unread then
		K.pop(chatStrip, 0.96, 0.2)
	end
end
function H.setView(v: string)
	if chatStrip then
		chatStrip.Visible = v ~= "world"
	end
	navViewText.Text = v == "world" and "Base" or "Mapa"
	navViewIcon.Text = v == "world" and "🏰" or "🗺️"
	worldHud.Visible = v == "world"
	if miniFrame then
		miniFrame.Visible = v == "world"
	end
	if miniScroll then
		miniScroll.Visible = v == "world"
	end
end
-- minimapa: terreno em blocos de casas e pontos para base, Fortes, vilarejos, chefão e outras nações
local TERR_COL = { [0] = "#8fae5a", [1] = "#4a7a3a", [2] = "#7f9a4e", [3] = "#3f6f8f", [4] = "#a29e92" }
function H.minimap(s)
	if not miniFrame or not s.world or not s.world.objs then
		return
	end
	local n = Data.MAP
	if miniSeed ~= s.world.seed then
		miniSeed = s.world.seed
		for _, c in miniFrame:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		local grid = G.terrain(s.world.seed)
		local B = math.max(1, math.floor(n / 54)) -- blocos de B×B casas
		local nb = math.ceil(n / B)
		local cell = MINI / nb
		local function blockT(bx: number, by: number): number
			local cnt = {}
			for y = by * B, by * B + B - 1 do
				for x = bx * B, bx * B + B - 1 do
					local t = grid[y] and grid[y][x] and grid[y][x].t or 3
					cnt[t] = (cnt[t] or 0) + 1
				end
			end
			local best, bn = 0, -1
			for t, c in cnt do
				if c > bn then
					best, bn = t, c
				end
			end
			return best
		end
		-- blocos iguais lado a lado viram uma faixa só (bem menos Frames no celular)
		for by = 0, nb - 1 do
			local bx = 0
			while bx < nb do
				local t = blockT(bx, by)
				local b2 = bx
				while b2 + 1 < nb and blockT(b2 + 1, by) == t do
					b2 += 1
				end
				K.new("Frame", { Position = UDim2.fromOffset(math.floor(bx * cell), math.floor(by * cell)), Size = UDim2.fromOffset(math.ceil((b2 - bx + 1) * cell) + 1, math.ceil(cell) + 1), BorderSizePixel = 0, BackgroundColor3 = Color3.fromHex(TERR_COL[t]) }, miniFrame)
				bx = b2 + 1
			end
		end
		miniDots = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, miniFrame)
		miniView = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(16, 10), BackgroundTransparency = 1, ZIndex = 4 }, miniFrame)
		K.stroke(miniView, Color3.new(1, 1, 1), 1.5, 0)
		miniKey = ""
	end
	-- pontos (refaz só quando algo muda)
	local key = s.world.home.x .. ":" .. s.world.home.y .. "|" .. #s.world.objs .. "|" .. tostring(s.worldVer or 0)
	if s.vil then
		key ..= "|" .. G.villageCount(s)
	end
	if key == miniKey or not miniDots then
		return
	end
	miniKey = key
	for _, c in miniDots:GetChildren() do
		c:Destroy()
	end
	local function dot(x: number, y: number, col: string, size: number, z: number?)
		local d = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((x + 0.5) / n * MINI, (y + 0.5) / n * MINI), Size = UDim2.fromOffset(size, size), BackgroundColor3 = Color3.fromHex(col), BorderSizePixel = 0, ZIndex = z or 2 }, miniDots)
		K.round(d)
		return d
	end
	for _, o in s.world.objs do
		if o.k == "fort" then
			local d = dot(o.x, o.y, o.owner == "you" and "#e9b949" or (o.ally and o.ally == s.alliance and "#9cc8ff" or "#c8322b"), o.capital and 9 or 7, 3)
			K.stroke(d, Color3.new(0, 0, 0), 1, 0.3)
		elseif o.k == "boss" then
			dot(o.x, o.y, "#ff9a6a", 7, 3)
		elseif o.k == "ai" or o.k == "pl" then
			local ally = o.k == "pl" and o.tag ~= "" and o.tag == (s.alliance or "")
			dot(o.x, o.y, ally and "#9cc8ff" or "#ffb3a7", 4)
		end
	end
	if s.vil then
		for _, v in G.villageList(s) do
			dot(v.x, v.y, G.villageFreed(s, v.id) and "#e9b949" or "#f3ecd6", 4)
		end
	end
	local h = dot(s.world.home.x, s.world.home.y, "#e9b949", 10, 3)
	K.stroke(h, Color3.new(1, 1, 1), 2, 0)
end
-- retângulo branco = onde a câmera está olhando
function H.miniFocus(x: number, y: number)
	if miniView then
		miniView.Position = UDim2.fromOffset((x + 0.5) / Data.MAP * MINI, (y + 0.5) / Data.MAP * MINI)
	end
end
function H.setCoords(x: number, y: number)
	if coordsLabel then
		coordsLabel.Text = string.format("📍 X %d · Y %d", x, y)
	end
end

return H
