-- 7x Kingdom — tela de carregamento: céu de entardecer em camadas, holofotes, serras, castelo e
-- tanques em silhueta, brasão com raios girando, barra dourada com brilho correndo e dicas.
-- Só Frames (nada para baixar) e poucas animações, para abrir rápido no celular.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local L = {}

local function inst(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end
local function hex(c: string): Color3
	return Color3.fromHex(c)
end
local function corner(o: Instance, r: number?)
	inst("UICorner", { CornerRadius = r and UDim.new(0, r) or UDim.new(0.5, 0) }, o)
end
local function grad(o: Instance, rot: number, cols: { { any } }, tr: NumberSequence?)
	local kp = {}
	for _, c in cols do
		table.insert(kp, ColorSequenceKeypoint.new(c[1], hex(c[2])))
	end
	return inst("UIGradient", { Rotation = rot, Color = ColorSequence.new(kp), Transparency = tr }, o)
end
local function fade(a: number, b: number): NumberSequence
	return NumberSequence.new(a, b)
end
local function loop(o: Instance, t: number, goal: { [string]: any }, reverse: boolean?, style: Enum.EasingStyle?, delay: number?)
	TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, reverse == true, delay or 0), goal):Play()
end
-- retângulo simples (silhuetas)
local function box(parent: Instance, x: number, y: number, w: number, h: number, color: string, z: number, props: { [string]: any }?): Frame
	local f = inst("Frame", { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = hex(color), BorderSizePixel = 0, ZIndex = z }, parent)
	if props then
		for k, v in props do
			(f :: any)[k] = v
		end
	end
	return f
end

local TIPS = {
	"Toque nas bolhas sobre os edifícios para coletar recursos.",
	"Espione antes de atacar: o relatório mostra tropas e recursos do alvo.",
	"Blindados vencem infantaria, infantaria vence artilharia e artilharia vence blindados.",
	"Entre numa aliança: os membros aceleram suas obras com ajuda.",
	"Capture Fortes para ganhar bônus de território.",
	"Toda semana há um evento diferente, com baús e ranking do reino.",
	"Recursos guardados no Depósito ficam protegidos de saques.",
	"Comandantes ganham estrelas, talentos e equipamentos de conjunto.",
}
L.TIPS = TIPS

-- tanque em silhueta (lagarta, casco, torre e cano); flip = virado para a esquerda
-- h = altura em fração da tela (a largura acompanha a altura, então não estica em telas largas)
local function tank(parent: Instance, x: number, y: number, h: number, col: string, z: number, flip: boolean)
	local t = inst("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(h * 2, h), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, ZIndex = z }, parent)
	local w = h * 390
	local function px(fx: number, fw: number): number
		-- espelha a posição horizontal quando o tanque olha para o outro lado
		return flip and (1 - fx - fw) or fx
	end
	local tr = box(t, px(0.02, 0.96), 0.66, 0.96, 0.34, col, z)
	corner(tr, math.floor(w * 0.09))
	-- rodas (pontinhos mais claros na lagarta)
	for i = 0, 4 do
		local wh = box(tr, 0.1 + i * 0.18, 0.28, 0.1, 0.48, "#1b2944", z)
		corner(wh)
	end
	box(t, px(0.06, 0.86), 0.48, 0.86, 0.22, col, z)
	local tur = box(t, px(0.28, 0.42), 0.22, 0.42, 0.3, col, z)
	corner(tur, math.floor(w * 0.06))
	box(t, px(0.66, 0.42), 0.3, 0.42, 0.07, col, z)
	box(t, px(0.4, 0.04), 0.06, 0.04, 0.18, col, z) -- antena
	return t
end

-- torre com telhado pontudo e bandeira
local function tower(parent: Instance, x: number, w: number, h: number, col: string, z: number, flagCol: string?)
	local base = 0.8
	box(parent, x, base - h, w, h, col, z)
	-- ameias
	for i = 0, 2 do
		box(parent, x - w * 0.08 + i * w * 0.46, base - h - 0.025, w * 0.24, 0.03, col, z)
	end
	-- telhado: losango cortado pela torre
	inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x + w / 2, base - h - 0.03), Size = UDim2.fromScale(w * 0.82, w * 0.82), SizeConstraint = Enum.SizeConstraint.RelativeXX, Rotation = 45, BackgroundColor3 = hex(col), BorderSizePixel = 0, ZIndex = z }, parent)
	if flagCol then
		box(parent, x + w / 2 - 0.0015, base - h - 0.17, 0.003, 0.12, col, z)
		local fl = box(parent, x + w / 2 + 0.0015, base - h - 0.17, w * 0.55, 0.04, flagCol, z)
		loop(fl, 1.4, { Size = UDim2.fromScale(w * 0.42, 0.04) }, true, Enum.EasingStyle.Sine)
	end
end

-- monta a tela; devolve a ScreenGui
function L.show(playerGui: Instance)
	local sg = inst("ScreenGui", { Name = "Carregando", IgnoreGuiInset = true, DisplayOrder = 100, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local bg = inst("Frame", { Name = "Fundo", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true }, sg)
	-- 1) céu: azul profundo em cima, entardecer laranja no horizonte
	grad(bg, 90, { { 0, "#0a1530" }, { 0.42, "#1f3a66" }, { 0.66, "#a8603a" }, { 0.78, "#e8a050" }, { 1, "#e8a050" } })
	-- estrelas no alto do céu
	for i = 1, 16 do
		local st = box(bg, ((i * 53) % 97) / 97, ((i * 31) % 23) / 70, 0, 0, "#fff6d8", 1, { Size = UDim2.fromOffset(2 + i % 2, 2 + i % 2), BackgroundTransparency = 0.25 })
		corner(st)
		loop(st, 1.2 + (i % 5) * 0.3, { BackgroundTransparency = 0.85 }, true, Enum.EasingStyle.Sine, (i % 4) * 0.4)
	end
	-- sol se pondo atrás do castelo (discos macios)
	for i, k in { 0.7, 0.5, 0.34, 0.2 } do
		local d = box(bg, 0.5, 0.76, 0, 0, i == 4 and "#fff0c0" or "#ffc27a", 2, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(k, k), SizeConstraint = Enum.SizeConstraint.RelativeXX, BackgroundTransparency = ({ 0.94, 0.88, 0.76, 0.35 })[i] })
		corner(d)
	end
	-- 2) holofotes varrendo o céu
	for i, side in { -1, 1 } do
		local beam = box(bg, 0.5 + side * 0.34, 0.86, 0, 0, "#fff2c8", 3, { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.new(0, 34, 1.1, 0), Rotation = side * 18 })
		grad(beam, 90, { { 0, "#ffffff" }, { 1, "#ffffff" } }, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.82), NumberSequenceKeypoint.new(1, 0.55) }))
		beam.Rotation = side * 30
		loop(beam, 5 + i, { Rotation = side * 6 }, true, Enum.EasingStyle.Sine)
	end
	-- 3) nuvens de fumaça passando devagar
	for i = 1, 3 do
		local cl = box(bg, -0.1 + i * 0.3, 0.18 + (i % 2) * 0.16, 0.34, 0.09, "#c9d4ea", 3, { BackgroundTransparency = 0.93 })
		corner(cl)
		loop(cl, 18 + i * 4, { Position = UDim2.fromScale(0.1 + i * 0.3, 0.18 + (i % 2) * 0.16) }, true, Enum.EasingStyle.Sine)
	end
	-- 4) serras ao longe (losangos azulados cortados pelo horizonte)
	for i, m in { { 0.06, 0.2 }, { 0.2, 0.15 }, { 0.82, 0.17 }, { 0.95, 0.22 } } do
		box(bg, m[1], 0.8, 0, 0, i % 2 == 0 and "#2a3c62" or "#31466e", 4, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(m[2], m[2]), SizeConstraint = Enum.SizeConstraint.RelativeXX, Rotation = 45 })
	end
	-- névoa no pé das serras
	local mist = box(bg, 0, 0.64, 1, 0.16, "#e8a050", 5)
	grad(mist, 90, { { 0, "#ffffff" }, { 1, "#ffffff" } }, fade(1, 0.55))
	-- 5) castelo em silhueta no horizonte
	local cast = "#14223c"
	box(bg, 0.22, 0.7, 0.56, 0.1, cast, 6)
	for i = 0, 17 do
		box(bg, 0.22 + i * 0.0318, 0.685, 0.016, 0.02, cast, 6)
	end
	tower(bg, 0.19, 0.06, 0.2, cast, 6, "#c8382e")
	tower(bg, 0.75, 0.06, 0.2, cast, 6, "#c8382e")
	tower(bg, 0.465, 0.07, 0.27, cast, 6, "#f2c14e")
	tower(bg, 0.33, 0.045, 0.15, cast, 6, nil)
	tower(bg, 0.625, 0.045, 0.15, cast, 6, nil)
	-- janelas acesas
	for i, wx in { 0.21, 0.345, 0.495, 0.64, 0.77 } do
		box(bg, wx, 0.66 + (i % 2) * 0.05, 0.008, 0.03, "#ffcf6a", 7, { BackgroundTransparency = 0.1 })
	end
	-- 6) chão escuro na frente, com tanques e brasas subindo
	local ground = box(bg, 0, 0.8, 1, 0.2, "#ffffff", 8)
	grad(ground, 90, { { 0, "#26395e" }, { 0.3, "#132140" }, { 1, "#0a1324" } })
	tank(bg, 0.13, 0.9, 0.19, "#070d19", 9, false)
	tank(bg, 0.87, 0.9, 0.19, "#070d19", 9, true)
	tank(bg, 0.27, 0.84, 0.11, "#0d1830", 8, false)
	tank(bg, 0.73, 0.84, 0.11, "#0d1830", 8, true)
	for i = 1, 12 do
		local x = ((i * 41) % 100) / 100
		local e = box(bg, x, 0.98, 0, 0, i % 3 == 0 and "#ffd76a" or "#ff8a3c", 10, { Size = UDim2.fromOffset(3, 3), Rotation = 45 })
		loop(e, 4 + (i % 4), { Position = UDim2.fromScale(x + ((i % 2) * 2 - 1) * 0.04, 0.55), BackgroundTransparency = 1 }, false, Enum.EasingStyle.Linear, (i % 6) * 0.6)
	end
	-- 7) vinheta escura nas bordas
	for _, e in { { 0, 0, 1, 0.3, 90 }, { 0, 0.75, 1, 0.25, -90 }, { 0, 0, 0.2, 1, 0 }, { 0.8, 0, 0.2, 1, 180 } } do
		local v = box(bg, e[1], e[2], e[3], e[4], "#000000", 11)
		inst("UIGradient", { Rotation = e[5], Transparency = fade(0.5, 1) }, v)
	end

	-- ---------- brasão no centro com raios girando ----------
	local crest = inst("Frame", { Name = "Brasao", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.27), Size = UDim2.fromOffset(110, 110), BackgroundTransparency = 1, ZIndex = 20 }, bg)
	local rays = inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(330, 330), BackgroundTransparency = 1, ZIndex = 20 }, crest)
	for i = 0, 11 do
		local wide = i % 2 == 0
		local r = inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, wide and 30 or 12, 1, 0), Rotation = i * 15, BackgroundColor3 = hex("#ffd98a"), BorderSizePixel = 0, ZIndex = 20 }, rays)
		inst("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.32, 0.9), NumberSequenceKeypoint.new(0.5, wide and 0.55 or 0.4), NumberSequenceKeypoint.new(0.68, 0.9), NumberSequenceKeypoint.new(1, 1) }) }, r)
	end
	loop(rays, 30, { Rotation = 360 })
	local halo = inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(150, 150), BackgroundColor3 = hex("#ffe7a8"), BackgroundTransparency = 0.82, ZIndex = 20 }, crest)
	corner(halo)
	loop(halo, 1.6, { BackgroundTransparency = 0.92 }, true, Enum.EasingStyle.Sine)
	-- aro dourado (metal) com miolo azul e escudo
	local ring = inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(104, 104), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 21 }, crest)
	corner(ring)
	grad(ring, 135, { { 0, "#fff1b8" }, { 0.35, "#f2c14e" }, { 0.7, "#b9801f" }, { 1, "#7a4c10" } })
	inst("UIStroke", { Color = hex("#3a2406"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
	local core = inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -12, 1, -12), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 22 }, ring)
	corner(core)
	grad(core, 90, { { 0, "#35588f" }, { 1, "#0e1a30" } })
	-- escudo: topo arredondado + ponta em losango
	local shield = inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(52, 44), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 23 }, core)
	corner(shield, 8)
	grad(shield, 90, { { 0, "#e0493c" }, { 1, "#8a1d16" } })
	inst("UIStroke", { Color = hex("#f2c14e"), Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, shield)
	local tip = inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(37, 37), Rotation = 45, BackgroundColor3 = hex("#8a1d16"), BorderSizePixel = 0, ZIndex = 22 }, shield)
	inst("UIStroke", { Color = hex("#f2c14e"), Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tip)
	inst("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(52, 46), BackgroundTransparency = 1, Text = "★", TextSize = 40, Font = Enum.Font.BuilderSansBold, TextColor3 = hex("#ffd76a"), TextStrokeColor3 = hex("#4a1a06"), TextStrokeTransparency = 0.2, ZIndex = 24 }, shield)
	-- o brasão respira devagar
	local csc = inst("UIScale", { Scale = 1 }, ring)
	loop(csc, 1.8, { Scale = 1.05 }, true, Enum.EasingStyle.Sine)

	-- ---------- título ----------
	local title = inst("TextLabel", { Name = "Titulo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.new(1, 0, 0, 72), BackgroundTransparency = 1, Text = "7x KINGDOM", TextSize = 66, Font = Enum.Font.Oswald, TextColor3 = hex("#ffd76a"), ZIndex = 25 }, bg)
	inst("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(235, 220, 200)), ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 130, 70)) }) }, title)
	inst("UIStroke", { Color = hex("#2a1604"), Thickness = 3, Transparency = 0.05 }, title)
	-- fita vermelha com as eras
	local rib = inst("Frame", { Name = "Fita", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.645), Size = UDim2.fromOffset(250, 28), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 25 }, bg)
	corner(rib, 4)
	grad(rib, 90, { { 0, "#e0544a" }, { 0.5, "#c8382e" }, { 1, "#7a1c16" } })
	inst("UIStroke", { Color = hex("#f2c14e"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, rib)
	for _, side in { -1, 1 } do
		local tl = inst("Frame", { AnchorPoint = Vector2.new(side < 0 and 1 or 0, 0.5), Position = UDim2.new(side < 0 and 0 or 1, side * 2, 0.5, 5), Size = UDim2.fromOffset(26, 24), BackgroundColor3 = hex("#7a1c16"), BorderSizePixel = 0, ZIndex = 24, ClipsDescendants = true }, rib)
		inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(side < 0 and 0 or 1, 0, 0.5, 0), Size = UDim2.fromOffset(16, 16), Rotation = 45, BackgroundColor3 = hex("#0b1426"), BorderSizePixel = 0, ZIndex = 24 }, tl)
	end
	inst("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "1914  ·  1945  ·  1991", TextSize = 17, Font = Enum.Font.BuilderSansBold, TextColor3 = hex("#fff1cf"), TextStrokeColor3 = hex("#3a0d08"), TextStrokeTransparency = 0.3, ZIndex = 26 }, rib)

	-- ---------- barra de progresso dourada ----------
	local barW = 380
	local frame = inst("Frame", { Name = "Barra", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.785), Size = UDim2.fromOffset(barW + 8, 22), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 25 }, bg)
	corner(frame, 11)
	grad(frame, 90, { { 0, "#fff1b8" }, { 0.4, "#e9b949" }, { 1, "#7a4c10" } })
	inst("UIStroke", { Color = hex("#2a1604"), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
	local track = inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = hex("#081020"), ClipsDescendants = true, ZIndex = 26 }, frame)
	corner(track, 7)
	local fill = inst("Frame", { Name = "Cheio", Size = UDim2.fromScale(0.08, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 27, ClipsDescendants = true }, track)
	corner(fill, 7)
	grad(fill, 90, { { 0, "#fff4c2" }, { 0.45, "#ffcf4a" }, { 0.55, "#e9a52a" }, { 1, "#b06d12" } })
	-- brilho correndo dentro da parte cheia
	local shine = inst("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 28 }, fill)
	local sg2 = inst("UIGradient", { Rotation = 0, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }) }, shine)
	TweenService:Create(sg2, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 0.3), { Offset = Vector2.new(1, 0) }):Play()
	-- ponta acesa da barra
	local spark = inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.08, 0, 0.5, 0), Size = UDim2.fromOffset(10, 10), Rotation = 45, BackgroundColor3 = hex("#fffbe8"), BorderSizePixel = 0, ZIndex = 29 }, frame)
	local ssc = inst("UIScale", { Scale = 1 }, spark)
	loop(ssc, 0.4, { Scale = 0.55 }, true, Enum.EasingStyle.Sine)
	inst("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, -barW / 2, 0.785, -14), Size = UDim2.fromOffset(200, 18), BackgroundTransparency = 1, Text = "Carregando…", TextSize = 14, Font = Enum.Font.BuilderSansBold, TextColor3 = hex("#f3ecd6"), TextXAlignment = Enum.TextXAlignment.Left, TextStrokeColor3 = hex("#050a14"), TextStrokeTransparency = 0.3, ZIndex = 25 }, bg)
	local pctL = inst("TextLabel", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, barW / 2, 0.785, -14), Size = UDim2.fromOffset(80, 18), BackgroundTransparency = 1, Text = "8%", TextSize = 15, Font = Enum.Font.Oswald, TextColor3 = hex("#ffd76a"), TextXAlignment = Enum.TextXAlignment.Right, TextStrokeColor3 = hex("#050a14"), TextStrokeTransparency = 0.3, ZIndex = 25 }, bg)

	-- ---------- dica numa plaquinha ----------
	local plate = inst("Frame", { Name = "Dica", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.905), Size = UDim2.new(0.8, 0, 0, 40), BackgroundColor3 = hex("#0b1426"), BackgroundTransparency = 0.25, ZIndex = 25 }, bg)
	corner(plate, 10)
	inst("UIStroke", { Color = hex("#c8922e"), Thickness = 1, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, plate)
	inst("TextLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Text = "💡", TextSize = 18, ZIndex = 26 }, plate)
	local tipL = inst("TextLabel", { Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -44, 1, 0), BackgroundTransparency = 1, TextWrapped = true, Text = TIPS[math.random(1, #TIPS)], TextSize = 14, Font = Enum.Font.BuilderSans, TextColor3 = hex("#f3ecd6"), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 26 }, plate)
	task.spawn(function()
		local last = tipL.Text
		while sg.Parent do
			task.wait(4)
			if not sg.Parent then
				break
			end
			-- troca com um fade curto, sem repetir a mesma dica
			local nxt = last
			while nxt == last and #TIPS > 1 do
				nxt = TIPS[math.random(1, #TIPS)]
			end
			last = nxt
			TweenService:Create(tipL, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
			task.wait(0.22)
			tipL.Text = nxt
			TweenService:Create(tipL, TweenInfo.new(0.25), { TextTransparency = 0 }):Play()
		end
	end)

	-- progresso: corre até a etapa marcada (setProgress), depois segue devagarinho até 95%; completa no hide()
	local prog = 0.08
	local target = 0.55
	local conn: RBXScriptConnection? = nil
	local function setP(p: number)
		prog = math.clamp(p, 0, 1)
		fill.Size = UDim2.fromScale(prog, 1)
		spark.Position = UDim2.new(0.5, (prog - 0.5) * barW, 0.5, 0)
		pctL.Text = math.floor(prog * 100 + 0.5) .. "%"
	end
	setP(prog)
	conn = RunService.Heartbeat:Connect(function(dt: number)
		if not sg.Parent then
			if conn then
				conn:Disconnect()
			end
			return
		end
		if target - prog < 0.02 then
			target = math.min(0.95, target + dt * 0.012)
		end
		setP(prog + (target - prog) * math.min(1, dt * 1.5))
	end)
	L.gui = sg
	L.setProgress = function(p: number)
		target = math.max(target, math.min(p, 1))
	end
	L.hide = function()
		if conn then
			conn:Disconnect()
			conn = nil
		end
		-- completa a barra e some com fade
		local fw = TweenService:Create(fill, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) })
		fw:Play()
		pctL.Text = "100%"
		spark.Position = UDim2.new(0.5, barW / 2, 0.5, 0)
		task.delay(0.25, function()
			local ti = TweenInfo.new(0.5)
			for _, d in sg:GetDescendants() do
				if d:IsA("TextLabel") then
					TweenService:Create(d, ti, { TextTransparency = 1, TextStrokeTransparency = 1, BackgroundTransparency = 1 }):Play()
				elseif d:IsA("Frame") then
					TweenService:Create(d, ti, { BackgroundTransparency = 1 }):Play()
				elseif d:IsA("UIStroke") then
					TweenService:Create(d, ti, { Transparency = 1 }):Play()
				end
			end
			task.delay(0.55, function()
				sg:Destroy()
			end)
		end)
	end
	sg.Parent = playerGui
	return sg
end
L.setProgress = function(_p: number) end
L.hide = function() end
L.gui = nil :: ScreenGui?

return L
