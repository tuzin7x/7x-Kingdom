-- 7x Kingdom — Pátio do Depósito (3D): na faixa oeste, ao lado do Campo de Aeromodelos, um pátio de cascalho com
-- galpão de munição, três plataformas de madeira com pilhas de caixas coloridas (a maior embaixo, como no jogo) e um
-- pórtico amarelo que corre sobre trilhos carregando uma caixa pendurada no gancho. Um soldado faz a ronda entre as
-- pilhas e uma luz giratória pisca no galpão. Tocar abre as Torres do Depósito (QG 4). Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(-68, 0, 154)
P.HQ = 4
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local COLS = { "#e8524a", "#f2a33a", "#f2d04c", "#5ab84a", "#3d8ee0", "#8a5ad0" }
local WOOD, DARK, YELLOW = "#8a5a2a", "#3a2410", "#f2c230"

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

local function sign(m: Model, pos: Vector3, text: string, bg: string, cb: () -> ())
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(pos), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(190, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex(bg)
	btn.Text = text
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 20
	btn.TextColor3 = Color3.fromHex("#f3ecd6")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#ffd75a")
	st.Thickness = 1.5
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = btn
	btn.Parent = bb
	btn.Activated:Connect(cb)
	bb.Parent = anchor
end

-- caixa de munição: corpo colorido, tiras escuras nas pontas e estrela no lado (+X)
local function crate(m: Model, cf: CFrame, w: number, h: number, col: string): { BasePart }
	local parts = {}
	table.insert(parts, B.part(m, Vector3.new(w, h, w), cf, col, M.WoodPlanks))
	for _, o in { -0.36, 0.36 } do
		table.insert(parts, noShadow(B.part(m, Vector3.new(w + 0.06, h + 0.04, 0.18), cf * CFrame.new(0, 0, o * w), DARK, M.Wood)))
	end
	table.insert(parts, noShadow(B.part(m, Vector3.new(0.05, h * 0.45, h * 0.45), cf * CFrame.new(w / 2 + 0.03, 0, 0) * CFrame.Angles(math.pi / 4, 0, 0), "#fff3c4", M.SmoothPlastic)))
	return parts
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "PatioDeposito"
	m:SetAttribute("Tap", "crates")
	local c = P.POS
	-- pátio de cascalho com cerca baixa
	B.box(m, 20, 0.3, 40, c.X, 0.02, c.Z, "#9a9284", M.Pebble)
	B.box(m, 18.6, 0.15, 38.6, c.X, 0.3, c.Z, "#b4aa96", M.Ground)
	for _, z in { -19.6, 19.6 } do
		for k = -4, 4 do
			B.box(m, 0.3, 1.2, 0.3, c.X + k * 2.2, 0.3, c.Z + z, WOOD, M.Wood)
		end
		noShadow(B.part(m, Vector3.new(18, 0.2, 0.15), CFrame.new(c.X, 1.2, c.Z + z), WOOD, M.Wood))
	end

	-- galpão de munição no fundo (lado -X), porta virada para o pátio
	local gx = c.X - 6.5
	B.box(m, 6, 4.6, 14, gx, 0.45, c.Z, "#6a7a52", M.Brick)
	B.roof(m, 6.6, 14.6, gx, 5.05, c.Z, 2.2, "#6a7a52", "#4a5a3a", math.pi / 2, M.Slate, YELLOW)
	B.box(m, 0.2, 3, 4, gx + 3.05, 0.45, c.Z, "#4a3018", M.Wood)
	noShadow(B.part(m, Vector3.new(0.1, 0.12, 4.2), CFrame.new(gx + 3.18, 2.6, c.Z), YELLOW, M.Metal))
	for _, z in { -4.8, 4.8 } do
		noShadow(B.part(m, Vector3.new(0.1, 1, 1.6), CFrame.new(gx + 3.08, 2.8, c.Z + z), "#ffe9a8", M.Neon))
	end
	-- luz giratória laranja em cima da porta
	B.cyl(m, 0.6, 0.4, gx + 3.2, 3.55, c.Z, DARK, M.Metal)
	local beacon = noShadow(B.part(m, Vector3.new(0.5, 0.7, 0.3), CFrame.new(gx + 3.2, 4.3, c.Z + 0.1), "#ff8a10", M.Neon))
	Anim.orbit(beacon, CFrame.new(gx + 3.2, 4.3, c.Z), 4)
	noShadow(B.part(m, Vector3.new(0.45, 0.6, 0.45), CFrame.new(gx + 3.2, 4.3, c.Z), "#ffd0a0", M.Glass)).Transparency = 0.4

	-- três plataformas com pilhas: a primeira cheia (maior embaixo), as outras começando
	local px = c.X + 2.5
	local stacks = { { 5, 4, 3, 2 }, { 6 }, { 1 } }
	for i, z in { -11, 0, 11 } do
		B.box(m, 7, 0.5, 7, px, 0.45, c.Z + z, WOOD, M.WoodPlanks)
		noShadow(B.part(m, Vector3.new(0.4, 6.4, 0.4), CFrame.new(px, 3.9, c.Z + z), DARK, M.Wood))
		local y = 0.95
		for _, k in stacks[i] do
			local w = 1.9 + (k - 1) * 0.85
			local h = 1.2
			crate(m, CFrame.new(px, y + h / 2, c.Z + z), w, h, COLS[7 - k])
			y += h
		end
	end
	-- bandeirinha de chegada na última plataforma
	local flag = noShadow(B.part(m, Vector3.new(0.1, 1, 1.6), CFrame.new(px, 7.2, c.Z + 11.8), "#e8524a", M.Fabric))
	Anim.sway(flag, CFrame.new(px, 7.2, c.Z + 11), 0.3, 2)

	-- pórtico amarelo sobre trilhos, indo e voltando com uma caixa no gancho
	for _, x in { c.X - 2.5, c.X + 7.6 } do
		noShadow(B.part(m, Vector3.new(0.4, 0.2, 36), CFrame.new(x, 0.5, c.Z), "#5a5a5a", M.Metal))
	end
	local bridge = {}
	local function piece(p: BasePart)
		table.insert(bridge, p)
	end
	for _, x in { c.X - 2.5, c.X + 7.6 } do
		piece(B.part(m, Vector3.new(0.5, 8.6, 0.5), CFrame.new(x, 4.9, c.Z - 0.9), YELLOW, M.Metal))
		piece(B.part(m, Vector3.new(0.5, 8.6, 0.5), CFrame.new(x, 4.9, c.Z + 0.9), YELLOW, M.Metal))
		piece(noShadow(B.part(m, Vector3.new(0.9, 0.5, 2.6), CFrame.new(x, 0.85, c.Z), DARK, M.Metal)))
	end
	piece(B.part(m, Vector3.new(11, 0.8, 1.2), CFrame.new(c.X + 2.55, 9.4, c.Z), YELLOW, M.Metal))
	for k = 0, 4 do
		piece(noShadow(B.part(m, Vector3.new(0.4, 0.82, 1.24), CFrame.new(c.X - 1.5 + k * 2.2, 9.4, c.Z), DARK, M.Metal)))
	end
	piece(noShadow(B.part(m, Vector3.new(1.2, 0.8, 1.4), CFrame.new(px, 8.6, c.Z), "#c0392b", M.Metal)))
	piece(noShadow(B.part(m, Vector3.new(0.08, 1.6, 0.08), CFrame.new(px, 7.4, c.Z), DARK, M.Metal)))
	piece(noShadow(B.part(m, Vector3.new(0.5, 0.3, 0.5), CFrame.new(px, 6.5, c.Z), "#5a5a5a", M.Metal)))
	for _, p in crate(m, CFrame.new(px, 5.75, c.Z), 2.6, 1.2, "#3d8ee0") do
		piece(p)
	end
	for _, p in bridge do
		local base = p.CFrame
		Anim.add(p, function(t)
			return base + Vector3.new(0, 0, math.sin(t * 0.45) * 11)
		end)
	end

	-- soldado fazendo a ronda entre as pilhas
	local guard = B.soldier(m, CFrame.new(c.X + 7.2, 0.45, c.Z - 15), "#5a6a3a")
	Anim.path(guard, { Vector3.new(c.X + 7.2, 0, c.Z - 15), Vector3.new(c.X + 7.2, 0, c.Z + 15), Vector3.new(c.X - 2.6, 0, c.Z + 15), Vector3.new(c.X - 2.6, 0, c.Z - 15) }, 2.2, 0.45)
	-- carrinho de mão com caixinhas e um sargento com prancheta
	B.box(m, 1.6, 0.5, 1, c.X + 7.5, 0.7, c.Z + 6, "#5a5a5a", M.Metal)
	crate(m, CFrame.new(c.X + 7.5, 1.65, c.Z + 6), 0.9, 0.8, "#f2d04c")
	B.soldier(m, CFrame.new(c.X + 7.8, 0.45, c.Z - 6) * CFrame.Angles(0, math.pi / 2, 0), "#7a5a2a")
	noShadow(B.part(m, Vector3.new(0.6, 0.8, 0.08), CFrame.new(c.X + 8.4, 2.1, c.Z - 6.3) * CFrame.Angles(-0.4, math.pi / 2, 0), "#fff8e6", M.SmoothPlastic))
	B.lamp(m, c.X + 9, c.Z - 18)
	B.lamp(m, c.X + 9, c.Z + 18)
	sign(m, Vector3.new(c.X, 14, c.Z), "📦 Torres do Depósito", "#6a4220", function()
		if P.onTap then
			P.onTap()
		end
	end)
	m.Parent = parent
	return m
end

function P.update(parent: Instance?, hq: number?)
	local show = parent ~= nil and (hq or 0) >= P.HQ
	if show and not model then
		model = build(parent :: Instance)
	elseif not show and model then
		model:Destroy()
		model = nil
	end
end

return P
