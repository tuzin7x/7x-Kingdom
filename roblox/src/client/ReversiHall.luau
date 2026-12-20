-- 7x Kingdom — Clube do Cerco (3D): no fim da fileira ao sul dos trilhos, depois do Banco, um pátio com um
-- tabuleiro gigante 8×8 de feltro verde no chão, fichas grandes azuis e vermelhas (algumas virando no ar, mostrando
-- as duas cores), um pavilhão de lona listrada com dois oficiais jogando numa mesa e torcedores. Tocar abre o Cerco
-- das Fichas (QG 8). Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(248, 0, 214)
P.HQ = 8
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local BLUE, RED, GOLD = "#3d8ee0", "#d84a3a", "#e2b33a"
-- posição das fichas no tabuleiro gigante (1 = azul, 2 = vermelha)
local LAYOUT = {
	"........",
	"...2....",
	"..1121..",
	"..2211..",
	"..1212..",
	"...21...",
	"....1...",
	"........",
}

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

-- ficha deitada: dois discos (cima e baixo de cores diferentes)
local function disc(m: Model, cf: CFrame, d: number, top: string, bottom: string): { BasePart }
	local up = noShadow(B.part(m, Vector3.new(0.18, d, d), cf * CFrame.new(0, 0.09, 0) * CFrame.Angles(0, 0, math.pi / 2), top, M.SmoothPlastic, Enum.PartType.Cylinder))
	local dn = noShadow(B.part(m, Vector3.new(0.18, d, d), cf * CFrame.new(0, -0.09, 0) * CFrame.Angles(0, 0, math.pi / 2), bottom, M.SmoothPlastic, Enum.PartType.Cylinder))
	return { up, dn }
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "ClubeDoCerco"
	m:SetAttribute("Tap", "reversi")
	local c = P.POS
	B.box(m, 30, 0.3, 24, c.X, 0.02, c.Z, "#c8b890", M.Sandstone)
	-- tabuleiro gigante: moldura de madeira, feltro e linhas
	local cs = 1.9
	local bx, bz = c.X - 3, c.Z + 2
	B.box(m, 8 * cs + 1.2, 0.5, 8 * cs + 1.2, bx, 0.3, bz, "#6a4220", M.Wood)
	B.box(m, 8 * cs, 0.15, 8 * cs, bx, 0.8, bz, "#2f8a4a", M.Fabric)
	for k = 1, 7 do
		local o = -4 * cs + k * cs
		noShadow(B.part(m, Vector3.new(0.08, 0.04, 8 * cs), CFrame.new(bx + o, 0.97, bz), "#0e3a1c", M.SmoothPlastic))
		noShadow(B.part(m, Vector3.new(8 * cs, 0.04, 0.08), CFrame.new(bx, 0.97, bz + o), "#0e3a1c", M.SmoothPlastic))
	end
	for r, line in LAYOUT do
		for col = 1, 8 do
			local ch = string.sub(line, col, col)
			if ch ~= "." then
				local x = bx - 4 * cs + (col - 0.5) * cs
				local z = bz - 4 * cs + (r - 0.5) * cs
				local blue = ch == "1"
				disc(m, CFrame.new(x, 1.15, z), cs * 0.8, if blue then BLUE else RED, if blue then RED else BLUE)
			end
		end
	end
	-- fichas virando no ar (giram no eixo X subindo e descendo)
	for k, spot in { { 2, 6 }, { 5, 2 }, { 7, 4 } } do
		local x = bx - 4 * cs + (spot[2] - 0.5) * cs
		local z = bz - 4 * cs + (spot[1] - 0.5) * cs
		local base = CFrame.new(x, 2.4, z)
		for _, p in disc(m, base, cs * 0.8, BLUE, RED) do
			local off = base:ToObjectSpace(p.CFrame)
			local ph = k * 1.3
			Anim.add(p, function(t)
				local u = (t * 0.9 + ph) % 2
				local h = if u < 1 then math.sin(u * math.pi) * 1.4 else 0
				local ang = if u < 1 then u * math.pi else math.pi
				local flip = math.floor((t * 0.9 + ph) / 2) % 2
				return base * CFrame.new(0, h - 1.2, 0) * CFrame.Angles(ang + flip * math.pi, 0, 0) * off
			end)
		end
	end
	-- pavilhão listrado ao fundo com mesa e dois oficiais jogando
	local px, pz = c.X + 10, c.Z - 5
	for _, o in { { -4, -4 }, { 4, -4 }, { -4, 4 }, { 4, 4 } } do
		B.box(m, 0.4, 5, 0.4, px + o[1], 0.3, pz + o[2], "#f2f0ea", M.Wood)
	end
	for k = 0, 7 do
		local col = if k % 2 == 0 then "#2aa04a" else "#f2f0ea"
		noShadow(B.part(m, Vector3.new(1.1, 0.25, 9.4), CFrame.new(px - 3.85 + k * 1.1, 5.45, pz), col, M.Fabric))
	end
	B.roof(m, 9.4, 9.4, px, 5.6, pz, 2.4, "#f2f0ea", "#2aa04a", 0, M.Fabric, GOLD)
	B.box(m, 2.4, 1.2, 2.4, px, 0.3, pz, "#6a4220", M.Wood)
	B.box(m, 2, 0.06, 2, px, 1.5, pz, "#2f8a4a", M.Fabric)
	for k = 0, 5 do
		local q = k % 3
		local col = if k < 3 then BLUE else RED
		noShadow(B.cyl(m, 0.3, 0.08, px - 0.5 + q * 0.5, 1.56, pz - 0.5 + (if k < 3 then 0 else 0.6), col, M.SmoothPlastic))
	end
	B.soldier(m, CFrame.new(px, 0.3, pz + 2.2) * CFrame.Angles(0, math.pi, 0), "#2a5aa0")
	B.soldier(m, CFrame.new(px, 0.3, pz - 2.2), "#a02a2a")
	-- torcedores em volta do tabuleiro
	for k, o in { { -12, 7 }, { -12, -3 }, { 6, 10 }, { 8, 10 } } do
		B.soldier(m, CFrame.lookAt(Vector3.new(c.X + o[1], 0.3, c.Z + o[2]), Vector3.new(bx, 0.3, bz)), if k % 2 == 0 then "#2a5aa0" else "#a02a2a")
	end
	-- bandeirolas azuis e vermelhas
	for k = 0, 9 do
		local fl = noShadow(B.part(m, Vector3.new(0.9, 0.9, 0.05), CFrame.new(c.X - 14 + k * 2.6, 4.2, c.Z + 11.6) * CFrame.Angles(0, 0, math.pi / 4), if k % 2 == 0 then BLUE else RED, M.Fabric))
		Anim.sway(fl, CFrame.new(c.X - 14 + k * 2.6, 4.6, c.Z + 11.6), 0.15, 2)
	end
	for _, x in { -14.5, 14.5 } do
		B.box(m, 0.3, 4.6, 0.3, c.X + x, 0.3, c.Z + 11.6, "#5a3a1e", M.Wood)
	end
	noShadow(B.part(m, Vector3.new(29, 0.06, 0.06), CFrame.new(c.X, 4.6, c.Z + 11.6), "#3a2410", M.SmoothPlastic))
	B.lamp(m, c.X - 14, c.Z - 10)
	B.lamp(m, c.X + 14, c.Z + 8)
	sign(m, Vector3.new(c.X, 11, c.Z), "⚫ Cerco das Fichas", "#1d6a36", function()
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
