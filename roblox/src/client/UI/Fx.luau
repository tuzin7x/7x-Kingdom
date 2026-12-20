-- 7x Kingdom — efeitos de interface para os momentos marcantes (prêmios, nível, vitória, cartões):
-- raios de luz girando, brilho, faíscas, confete, números contando, estrelas e molduras de metal por raridade.
-- Tudo feito com Frames (sem imagens) e poucos objetos, pensando no celular.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local U = require(Shared:WaitForChild("Util"))
local K = require(script.Parent:WaitForChild("Kit"))

local Fx = {}

local function seq(list: { { any } }): ColorSequence
	local kp = {}
	for _, p in list do
		table.insert(kp, ColorSequenceKeypoint.new(p[1], Color3.fromHex(p[2])))
	end
	return ColorSequence.new(kp)
end

-- metais das molduras: 0 bronze, 1 prata, 2 ouro, 3 lendário (ouro em brasa)
Fx.METALS = {
	[0] = seq({ { 0, "#ffd9b0" }, { 0.35, "#d08a52" }, { 0.7, "#8a4c22" }, { 1, "#4e2810" } }),
	[1] = seq({ { 0, "#ffffff" }, { 0.35, "#d6dee8" }, { 0.7, "#8d9aab" }, { 1, "#4c5666" } }),
	[2] = K.GOLD,
	[3] = seq({ { 0, "#fffbe0" }, { 0.25, "#ffe066" }, { 0.5, "#ffb020" }, { 0.75, "#e2581a" }, { 1, "#7a1a06" } }),
}
-- cor média de cada metal (contornos e textos)
Fx.METAL_MID = { [0] = "#c27a45", [1] = "#c9d2de", [2] = "#f2c14e", [3] = "#ffb03a" }

function Fx.metal(o: Instance, tier: number, rot: number?)
	(o :: any).BackgroundColor3 = Color3.new(1, 1, 1)
	K.new("UIGradient", { Name = "Metal", Rotation = rot or 90, Color = Fx.METALS[math.clamp(tier, 0, 3)] }, o)
	return o
end

local function loop(o: Instance, t: number, goal: { [string]: any }, reverse: boolean?, style: Enum.EasingStyle?, delay: number?): Tween
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, reverse == true, delay or 0), goal)
	tw:Play()
	return tw
end
Fx.loop = loop

-- raios de luz girando atrás de um prêmio. Cada raio atravessa o centro (aparece dos dois lados),
-- alternando largo/fraco e fino/forte para parecer um leque.
type RayOpts = { n: number?, color: Color3?, len: number?, width: number?, z: number?, period: number?, alpha: number?, dir: number? }
function Fx.rays(parent: Instance, opts: RayOpts?)
	local o = opts or {}
	local n = o.n or 8
	local len = o.len or 420
	local w = o.width or 40
	local z = o.z or 1
	local alpha = o.alpha or 0.5
	local holder = K.new("Frame", { Name = "Raios", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(len, len), BackgroundTransparency = 1, ZIndex = z, Active = false }, parent)
	for i = 0, n - 1 do
		local wide = i % 2 == 0
		local ray = K.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, wide and w or math.floor(w * 0.45), 1, 0),
			Rotation = i * 180 / n, BackgroundColor3 = o.color or Color3.fromHex("#ffd76a"), BorderSizePixel = 0, ZIndex = z, Active = false,
		}, holder)
		local a = wide and alpha + 0.15 or alpha
		K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, math.min(1, a + 0.2)), NumberSequenceKeypoint.new(0.5, a),
			NumberSequenceKeypoint.new(0.7, math.min(1, a + 0.2)), NumberSequenceKeypoint.new(1, 1),
		}) }, ray)
	end
	holder.Rotation = 0
	loop(holder, o.period or 14, { Rotation = 360 * (o.dir or 1) })
	return holder
end

-- brilho redondo e macio (cinco discos sobrepostos: a borda some aos poucos)
function Fx.glow(parent: Instance, size: number, color: Color3?, z: number?, alpha: number?)
	local a = alpha or 0.7
	local g = K.new("Frame", { Name = "Brilho", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = z or 1, Active = false }, parent)
	for i, k in { 1, 0.8, 0.62, 0.46, 0.32 } do
		local tr = math.clamp(({ 0.95, 0.92, 0.88, 0.82, 0.74 })[i] + (a - 0.7) * 0.3, 0, 0.98)
		local d = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(k, k), BackgroundColor3 = color or Color3.fromHex("#fff0b0"), BackgroundTransparency = tr, BorderSizePixel = 0, ZIndex = z or 1, Active = false }, g)
		K.round(d)
	end
	return g
end

-- faíscas em losango piscando em volta de um ponto
function Fx.sparkles(parent: Instance, n: number, radius: number, color: Color3?, z: number?)
	local holder = K.new("Frame", { Name = "Faiscas", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(radius * 2, radius * 2), BackgroundTransparency = 1, ZIndex = z or 1, Active = false }, parent)
	for i = 1, n do
		local ang = (i / n) * math.pi * 2 + (i % 2) * 0.4
		local r = radius * (0.72 + 0.28 * ((i * 37) % 10) / 10)
		local sz = 6 + (i % 3) * 3
		local sp = K.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.cos(ang) * r, 0.5, math.sin(ang) * r), Size = UDim2.fromOffset(sz, sz),
			Rotation = 45, BackgroundColor3 = color or Color3.fromHex("#fff4c2"), BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = z or 1, Active = false,
		}, holder)
		-- pisca e encolhe em tempos diferentes
		local sc = K.new("UIScale", { Scale = 1 }, sp)
		loop(sc, 0.7 + (i % 4) * 0.18, { Scale = 0.25 }, true, Enum.EasingStyle.Sine, (i % 5) * 0.15)
	end
	return holder
end

-- confete: pedacinhos coloridos estouram do centro e depois caem girando (some sozinho)
local CONFETTI = { "#ffd76a", "#e44c3e", "#3d8ee0", "#5cb847", "#ffffff", "#7fd6ff", "#ff9a3c" }
function Fx.confetti(parent: Instance, n: number?, z: number?, spread: number?)
	local count = n or 26
	local sp = spread or 260
	local holder = K.new("Frame", { Name = "Confete", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = z or 1, Active = false }, parent)
	local pieces = {}
	for i = 1, count do
		local long = i % 3 == 0
		local p = K.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(long and 5 or 8, long and 12 or 7),
			BackgroundColor3 = Color3.fromHex(CONFETTI[(i % #CONFETTI) + 1]), BorderSizePixel = 0, Rotation = math.random(0, 180), ZIndex = z or 1, Active = false,
		}, holder)
		-- estouro: leque para cima e para os lados
		local ang = math.rad(math.random(-170, -10))
		local dist = sp * (0.45 + math.random() * 0.55)
		local tx, ty = math.cos(ang) * dist * 1.25, math.sin(ang) * dist * 0.8
		TweenService:Create(p, TweenInfo.new(0.45 + math.random() * 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, tx, 0.5, ty), Rotation = p.Rotation + math.random(90, 270) }):Play()
		table.insert(pieces, { p = p, x = tx, y = ty })
	end
	task.delay(0.6, function()
		for _, it in pieces do
			if it.p.Parent then
				local fall = 220 + math.random() * 160
				TweenService:Create(it.p, TweenInfo.new(1.4 + math.random() * 0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
					Position = UDim2.new(0.5, it.x + math.random(-40, 40), 0.5, it.y + fall), Rotation = it.p.Rotation + math.random(180, 540), BackgroundTransparency = 1,
				}):Play()
			end
		end
		task.wait(2.4)
		holder:Destroy()
	end)
	return holder
end

-- número contando do zero até o valor (fmt = como escrever; padrão 12,5K)
function Fx.countUp(l: TextLabel, to: number, dur: number?, fmt: ((number) -> string)?, delay: number?)
	local f = fmt or U.fmt
	local nv = Instance.new("NumberValue")
	nv.Value = 0
	l.Text = f(0)
	local conn: RBXScriptConnection? = nil
	conn = RunService.Heartbeat:Connect(function()
		if not l.Parent then
			if conn then
				conn:Disconnect()
			end
			return
		end
		l.Text = f(math.floor(nv.Value + 0.5))
	end)
	local tw = TweenService:Create(nv, TweenInfo.new(dur or 0.9, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, delay or 0), { Value = to })
	tw.Completed:Connect(function()
		if conn then
			conn:Disconnect()
		end
		l.Text = f(to)
		nv:Destroy()
	end)
	tw:Play()
	return tw
end

-- entrada em cascata: cresce de pequeno com mola, cada item um pouco depois do anterior
function Fx.cascade(o: GuiObject, i: number, step: number?, from: number?)
	local sc = K.scale(o)
	sc.Scale = from or 0.55
	TweenService:Create(sc, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, (i - 1) * (step or 0.07)), { Scale = 1 }):Play()
	return sc
end

-- fileira de estrelas (cheias douradas, vazias escuras)
function Fx.stars(parent: Instance, n: number, max: number, size: number, props: { [string]: any }?)
	local row = K.new("Frame", { Name = "Estrelas", BackgroundTransparency = 1, Size = UDim2.fromOffset(max * (size - 2), size), Active = false }, parent)
	K.list(row, -2, true, Enum.HorizontalAlignment.Center)
	for i = 1, max do
		local on = i <= n
		K.new("TextLabel", {
			Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Text = "★", Font = K.BOLD, TextSize = size,
			TextColor3 = on and Color3.fromHex("#ffd23f") or Color3.fromHex("#2a3550"), TextStrokeColor3 = on and Color3.fromHex("#6a3a06") or Color3.fromHex("#0a0f1a"),
			TextStrokeTransparency = on and 0.1 or 0.5, LayoutOrder = i, ZIndex = row.ZIndex,
		}, row)
	end
	K.set(row, props)
	for _, d in row:GetChildren() do
		if d:IsA("TextLabel") then
			d.ZIndex = row.ZIndex
		end
	end
	return row
end

-- moldura de metal por raridade em volta de um cartão: o próprio cartão vira o aro e
-- devolve o miolo (azul com um toque da cor da raridade). Lendário ganha brilho correndo e aura pulsando.
function Fx.rarityFrame(o: GuiObject, tier: number, radius: number?, tint: Color3?, inset: number?)
	local t = math.clamp(tier, 0, 3)
	local r = radius or 10
	local th = inset or (t >= 2 and 4 or 3)
	Fx.metal(o, t, 135)
	K.corner(o, r)
	K.new("UIStroke", { Name = "Borda", Color = Color3.fromHex("#120a02"), Thickness = 1, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	local base = tint and Color3.fromHex("#1b3d52"):Lerp(tint, 0.14) or Color3.fromHex("#1b3d52")
	local inner = K.new("Frame", { Name = "Miolo", Position = UDim2.fromOffset(th, th), Size = UDim2.new(1, -th * 2, 1, -th * 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = o.ZIndex, Active = false }, o)
	K.corner(inner, math.max(2, r - th + 1))
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(base:Lerp(Color3.new(1, 1, 1), 0.12), base:Lerp(Color3.new(0, 0, 0), 0.55)) }, inner)
	K.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inner)
	if t >= 3 then
		-- aura dourada pulsando por fora + faixa de luz atravessando
		local aura = K.new("Frame", { Name = "Aura", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 6, 1, 6), BackgroundTransparency = 1, ZIndex = o.ZIndex, Active = false }, o)
		K.corner(aura, r + 3)
		local st = K.new("UIStroke", { Color = Color3.fromHex("#ffd23f"), Thickness = 3, Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, aura)
		loop(st, 0.9, { Transparency = 0.05 }, true, Enum.EasingStyle.Sine)
	end
	return inner
end

-- faixa de luz atravessando um objeto que tem filhos com layout (K.shine não aceita esses)
function Fx.sweep(o: GuiObject, z: number?, period: number?)
	local f = K.new("Frame", { Name = "Brilho", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z or o.ZIndex, Active = false }, o)
	local cr = o:FindFirstChildOfClass("UICorner")
	if cr then
		K.new("UICorner", { CornerRadius = cr.CornerRadius }, f)
	end
	local g = K.new("UIGradient", { Rotation = 25, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1),
	}) }, f)
	TweenService:Create(g, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, period or 2.6), { Offset = Vector2.new(1, 0) }):Play()
	return f
end

-- bordas escuras (vinheta) com quatro faixas em degradê
function Fx.vignette(parent: Instance, z: number?, strength: number?)
	local a = 1 - (strength or 0.6)
	local holder = K.new("Frame", { Name = "Vinheta", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z or 1, Active = false }, parent)
	for _, e in {
		{ UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.32), 90 }, { UDim2.fromScale(0, 0.68), UDim2.fromScale(1, 0.32), -90 },
		{ UDim2.fromScale(0, 0), UDim2.fromScale(0.22, 1), 0 }, { UDim2.fromScale(0.78, 0), UDim2.fromScale(0.22, 1), 180 },
	} do
		local f = K.new("Frame", { Position = e[1], Size = e[2], BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = z or 1, Active = false }, holder)
		K.new("UIGradient", { Rotation = e[3], Transparency = NumberSequence.new(a, 1) }, f)
	end
	return holder
end

-- deixa todos os GuiObjects de um bloco pelo menos em z (para ficar acima do fundo)
function Fx.lift(o: Instance, z: number)
	for _, d in o:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = math.max(d.ZIndex or 1, z)
		end
	end
	if o:IsA("GuiObject") then
		o.ZIndex = math.max(o.ZIndex or 1, z)
	end
end

-- aviso discreto de habilidade numa batalha do mapa: faixa estreita no alto que desce, fica um pouco e some
-- (mine = golpe seu, em azul e ouro; do inimigo, em vinho)
local skillToastF: Frame? = nil
function Fx.skillToast(root: Instance?, name: string, dmg: number?, mine: boolean?, extra: string?)
	if not root then
		return
	end
	if skillToastF and skillToastF.Parent then
		skillToastF:Destroy()
	end
	local f = K.new("Frame", { Name = "AvisoHabilidade", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74), Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, ZIndex = 60, Active = false }, root)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(mine ~= false and "#24507e" or "#6a2420"), Color3.fromHex("#0a1222")) }, f)
	K.corner(f, 14)
	K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 1.2, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	K.pad(f, 12, 0)
	local l = K.new("TextLabel", { Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, RichText = true, TextColor3 = Color3.fromHex("#ffd76a"), ZIndex = 61,
		Text = "⚡ " .. name .. "!" .. ((dmg and dmg > 0) and (' <font color="#ff9a8a">−' .. U.fmt(dmg) .. "</font>") or "") .. (extra and ('  <font color="#cfe0f5">' .. extra .. "</font>") or ""),
		TextStrokeColor3 = Color3.fromHex("#05080f"), TextStrokeTransparency = 0.3 }, f)
	skillToastF = f
	f.Position = UDim2.new(0.5, 0, 0, 54)
	l.TextTransparency = 1
	K.tween(f, 0.25, { Position = UDim2.new(0.5, 0, 0, 74) }, Enum.EasingStyle.Back)
	K.tween(l, 0.25, { TextTransparency = 0 })
	task.delay(2.4, function()
		if f.Parent then
			K.tween(f, 0.4, { BackgroundTransparency = 1 })
			K.tween(l, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
			local st = f:FindFirstChildOfClass("UIStroke")
			if st then
				K.tween(st, 0.4, { Transparency = 1 })
			end
			task.delay(0.45, function()
				f:Destroy()
			end)
		end
	end)
	return f
end

return Fx
