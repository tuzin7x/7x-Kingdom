-- 7x Kingdom — Laboratório de Inventos (3D): ao sul dos trilhos, um prédio de tijolos com cúpula de vidro e luneta,
-- uma bobina elétrica com faísca girando, bancada ao ar livre com frascos borbulhando, antena parabólica girando,
-- maquete de foguete, chaminé soltando fumaça colorida e uma cientista de jaleco andando entre a bancada e a porta.
-- Tocar abre o Laboratório. Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(44, 0, 216)
P.HQ = 6
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local BRICK = "#a8482e"
local TRIM = "#f2ead6"
local GOLD = "#e9b949"

-- cientista de jaleco branco, cabelo armado e óculos (frente para -Z)
local function scientist(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Cientista"
	B.root(m)
	for _, x in { -0.26, 0.26 } do
		B.box(m, 0.4, 1.3, 0.42, x, 0, 0, "#3a3a52", M.Fabric)
	end
	B.box(m, 1.15, 1.9, 0.72, 0, 1.2, 0, "#f6f6f2", M.Fabric) -- jaleco
	B.box(m, 0.42, 0.9, 0.06, 0, 2.0, -0.38, "#6a8ad8", M.Fabric) -- camisa
	for _, x in { -0.69, 0.69 } do
		B.box(m, 0.3, 1.4, 0.32, x, 1.5, 0, "#f6f6f2", M.Fabric)
	end
	-- cabeça em proporção de adulto: pescoço, rosto (nariz e queixo atrás dos óculos)
	local skin = "#e8c0a0"
	B.box(m, 0.22, 0.14, 0.22, 0, 3.08, 0, skin, M.SmoothPlastic)
	B.ball(m, 0.62, 0, 3.52, 0, skin, M.SmoothPlastic)
	B.part(m, Vector3.new(0.1, 0.14, 0.11), CFrame.new(0, 3.45, -0.31), skin, M.SmoothPlastic) -- nariz
	B.part(m, Vector3.new(0.4, 0.25, 0.36), CFrame.new(0, 3.33, -0.1), skin, M.SmoothPlastic) -- queixo
	-- cabelo armado em tufos
	for _, d in { { -0.27, 3.76, 0.06 }, { 0.27, 3.76, 0.06 }, { 0, 3.88, 0.15 }, { -0.15, 3.85, -0.09 }, { 0.15, 3.85, -0.09 } } do
		local h = B.ball(m, 0.33, d[1], d[2], d[3], "#e8e4dc", M.SmoothPlastic)
		h.CastShadow = false
	end
	-- óculos redondos com os olhos atrás das lentes
	for _, x in { -0.12, 0.12 } do
		local g = B.part(m, Vector3.new(0.04, 0.17, 0.17), CFrame.new(x, 3.55, -0.3) * CFrame.Angles(0, math.pi / 2, 0), "#2a2a2a", M.Metal, Enum.PartType.Cylinder)
		g.CastShadow = false
		local lens = B.part(m, Vector3.new(0.045, 0.13, 0.13), g.CFrame, "#f4f8ff", M.SmoothPlastic, Enum.PartType.Cylinder)
		lens.CastShadow = false
		B.ball(m, 0.06, x, 3.55, -0.33, "#231f1c", M.SmoothPlastic).CastShadow = false
	end
	-- frasco verde na mão
	local fl = B.ball(m, 0.45, 0.69, 1.0, -0.4, "#6ae08a", M.Glass)
	fl.Transparency = 0.2
	fl.CastShadow = false
	m.Parent = parent
	return m
end

-- frasco com líquido e bolhas que sobem
local function flask(m: Instance, x: number, y: number, z: number, col: string, ph: number)
	local glass = B.part(m, Vector3.new(0.7, 0.9, 0.7), CFrame.new(x, y + 0.45, z), "#dff4ff", M.Glass, Enum.PartType.Ball)
	glass.Transparency = 0.45
	glass.CastShadow = false
	local liq = B.part(m, Vector3.new(0.6, 0.55, 0.6), CFrame.new(x, y + 0.32, z), col, M.Neon, Enum.PartType.Ball)
	liq.CastShadow = false
	local neck = B.part(m, Vector3.new(0.22, 0.45, 0.22), CFrame.new(x, y + 1.05, z), "#dff4ff", M.Glass)
	neck.Transparency = 0.45
	neck.CastShadow = false
	for k = 1, 2 do
		local b = B.ball(m, 0.18, x, y + 1.2, z, col, M.Neon)
		b.CastShadow = false
		Anim.add(b, function(t: number)
			local f = ((t * 0.7 + ph + k * 0.5) % 1)
			return CFrame.new(x + math.sin(t * 3 + k) * 0.1, y + 1.2 + f * 1.6, z)
		end)
	end
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "LaboratorioDeInventos"
	m:SetAttribute("Tap", "lab")
	local c = P.POS
	-- quintal de lajotas com meio-fio
	B.part(m, Vector3.new(28, 0.3, 20), CFrame.new(c.X, 0.15, c.Z), "#c9c2b2", M.Pavement)
	for _, d in { { 0, -10, 28.4, 0.5 }, { 0, 10, 28.4, 0.5 }, { -14, 0, 0.5, 20.4 }, { 14, 0, 0.5, 20.4 } } do
		B.part(m, Vector3.new(d[3], 0.45, d[4]), CFrame.new(c.X + d[1], 0.22, c.Z + d[2]), "#d8ccb0", M.Limestone)
	end
	-- prédio de tijolos (fundo do quintal), porta virada para os trilhos (-Z)
	local bx, bz = c.X - 4, c.Z + 3
	B.box(m, 12, 0.6, 9, bx, 0.3, bz, TRIM, M.Limestone)
	B.box(m, 11, 6.5, 8, bx, 0.9, bz, BRICK, M.Brick)
	B.box(m, 11.4, 0.5, 8.4, bx, 7.4, bz, TRIM, M.Limestone)
	-- frisos e janelas em arco
	for _, wx in { -3.4, 3.4 } do
		B.box(m, 1.8, 2.4, 0.12, bx + wx, 3.0, bz - 4.02, "#3a5a8a", M.Glass)
		B.box(m, 2.2, 0.3, 0.2, bx + wx, 5.45, bz - 4.05, TRIM, M.Limestone)
		B.box(m, 2.2, 0.25, 0.25, bx + wx, 2.85, bz - 4.1, TRIM, M.Limestone)
		local glow = B.box(m, 1.5, 2.0, 0.05, bx + wx, 3.2, bz - 4.08, "#ffe9a8", M.Neon)
		glow.Transparency = 0.6
		glow.CastShadow = false
	end
	-- porta com arco e degrau
	B.box(m, 2.4, 3.6, 0.2, bx, 0.9, bz - 4.05, "#5a3a1a", M.Wood)
	B.box(m, 2.9, 0.4, 0.3, bx, 4.5, bz - 4.1, TRIM, M.Limestone)
	B.box(m, 3.2, 0.4, 1.2, bx, 0.3, bz - 4.6, TRIM, M.Limestone)
	B.box(m, 0.25, 0.25, 0.12, bx + 0.8, 2.6, bz - 4.18, GOLD, M.Metal).CastShadow = false
	-- placa com frasco dourado
	B.box(m, 4.6, 0.9, 0.2, bx, 5.7, bz - 4.15, "#2a2244", M.Wood)
	B.box(m, 0.5, 0.6, 0.1, bx - 1.6, 5.85, bz - 4.27, GOLD, M.Metal).CastShadow = false
	for i = 0, 3 do
		B.box(m, 0.5, 0.2, 0.06, bx - 0.6 + i * 0.6, 5.95, bz - 4.27, "#f2ead6", M.SmoothPlastic).CastShadow = false
	end
	-- cúpula de vidro no telhado com luneta
	B.cyl(m, 6.4, 0.6, bx + 2, 7.9, bz, TRIM, M.Limestone)
	local dome = B.ball(m, 6, bx + 2, 8.5, bz, "#bfe6ff", M.Glass)
	dome.Transparency = 0.35
	B.cyl(m, 6.2, 0.2, bx + 2, 8.5, bz, GOLD, M.Metal).CastShadow = false
	local scope = B.cylH(m, 0.7, 4.2, CFrame.new(bx + 2, 10.6, bz - 0.8) * CFrame.Angles(0.7, math.pi / 2, 0), "#3a3a52", M.Metal)
	Anim.sway(scope, CFrame.new(bx + 2, 9, bz), 0.6, 0.25)
	-- chaminé com fumaça colorida
	B.box(m, 1.4, 3.2, 1.4, bx - 4, 7.6, bz + 2, BRICK, M.Brick)
	B.box(m, 1.8, 0.4, 1.8, bx - 4, 10.8, bz + 2, TRIM, M.Limestone)
	local puffs = { "#c8a8ff", "#8ae0ff", "#ffd0a0", "#b8f0a0" }
	for k, col in puffs do
		local p = B.ball(m, 1.2, bx - 4, 11.6, bz + 2, col, M.SmoothPlastic)
		p.Transparency = 0.25
		p.CastShadow = false
		Anim.add(p, function(t: number)
			local f = ((t * 0.25 + k / #puffs) % 1)
			return CFrame.new(bx - 4 + f * 2.2, 11.4 + f * 7, bz + 2 + math.sin(t + k) * 0.4) * CFrame.Angles(0, f * 3, 0)
		end)
	end
	-- bobina elétrica com esfera e faísca girando
	local tx, tz = c.X + 7.5, c.Z + 5
	B.cyl(m, 2.6, 0.6, tx, 0.3, tz, "#3a3a52", M.Metal)
	B.cyl(m, 1.2, 5, tx, 0.9, tz, "#b87333", M.Metal)
	for i = 0, 7 do
		B.cyl(m, 1.35, 0.15, tx, 1.3 + i * 0.55, tz, "#d8904a", M.Metal).CastShadow = false
	end
	local orb = B.ball(m, 2.2, tx, 6.8, tz, "#d8dde4", M.Metal)
	orb.Size = Vector3.new(2.6, 1.4, 2.6)
	local spark = B.part(m, Vector3.new(2.4, 0.12, 0.12), CFrame.new(tx + 2.1, 6.9, tz), "#bfa8ff", M.Neon)
	spark.CastShadow = false
	Anim.orbit(spark, CFrame.new(tx, 6.9, tz), 4)
	local spark2 = B.part(m, Vector3.new(1.8, 0.1, 0.1), CFrame.new(tx - 1.8, 7.1, tz), "#8ae0ff", M.Neon)
	spark2.CastShadow = false
	Anim.orbit(spark2, CFrame.new(tx, 7.1, tz), -5.5)
	-- bancada ao ar livre com frascos
	local wx, wz = c.X + 1, c.Z - 4.5
	B.box(m, 6, 0.3, 2.2, wx, 2.2, wz, "#7a5430", M.Wood)
	for _, d in { { -2.7, -0.9 }, { 2.7, -0.9 }, { -2.7, 0.9 }, { 2.7, 0.9 } } do
		B.box(m, 0.25, 2.2, 0.25, wx + d[1], 0, wz + d[2], "#5a3c20", M.Wood)
	end
	flask(m, wx - 2, 2.5, wz, "#6ae08a", 0)
	flask(m, wx - 0.6, 2.5, wz + 0.3, "#ff6aa0", 0.4)
	flask(m, wx + 0.8, 2.5, wz - 0.2, "#8ae0ff", 0.7)
	-- suporte com tubos de ensaio
	B.box(m, 1.6, 0.2, 0.5, wx + 2.2, 2.5, wz, "#5a3c20", M.Wood)
	for i = 0, 3 do
		local tcol = ({ "#ffd75a", "#6ae08a", "#c8a8ff", "#ff6aa0" })[i + 1]
		local tb = B.part(m, Vector3.new(0.2, 0.8, 0.2), CFrame.new(wx + 1.65 + i * 0.37, 2.95, wz), tcol, M.Neon, Enum.PartType.Cylinder)
		tb.CFrame = CFrame.new(wx + 1.65 + i * 0.37, 2.95, wz) * CFrame.Angles(0, 0, math.pi / 2)
		tb.CastShadow = false
	end
	-- antena parabólica girando
	local ax, az = c.X + 10, c.Z - 5
	B.cyl(m, 0.5, 4, ax, 0.3, az, "#8a9098", M.Metal)
	local dish = B.part(m, Vector3.new(0.4, 3.4, 3.4), CFrame.new(ax, 5, az) * CFrame.Angles(0, 0, math.rad(35)), "#e6e9ee", M.Metal, Enum.PartType.Cylinder)
	local horn = B.part(m, Vector3.new(1.4, 0.18, 0.18), CFrame.new(ax + 0.6, 5.4, az) * CFrame.Angles(0, 0, math.rad(35)), "#3a3a52", M.Metal)
	horn.CastShadow = false
	local blink = B.ball(m, 0.35, ax + 1.25, 5.85, az, "#ff5a4a", M.Neon)
	blink.CastShadow = false
	for _, pt in { dish, horn, blink } do
		Anim.orbit(pt, CFrame.new(ax, 5, az), 0.5)
	end
	-- maquete de foguete num pedestal
	local rx, rz = c.X - 11, c.Z - 5.5
	B.cyl(m, 2, 1, rx, 0.3, rz, TRIM, M.Limestone)
	local body = B.cyl(m, 0.9, 3.4, rx, 1.3, rz, "#f2efe6", M.SmoothPlastic)
	body.CastShadow = false
	local tip = B.part(m, Vector3.new(0.9, 1.2, 0.9), CFrame.new(rx, 5.3, rz), "#c8322b", M.SmoothPlastic, Enum.PartType.Ball)
	tip.Size = Vector3.new(0.9, 1.6, 0.9)
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2
		B.part(m, Vector3.new(0.1, 1.0, 0.7), CFrame.new(rx, 1.8, rz) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 0.6), "#c8322b", M.SmoothPlastic).CastShadow = false
	end
	-- cientista andando da bancada até a porta
	Anim.path(scientist(m), { Vector3.new(wx - 3.5, 0, wz - 1.6), Vector3.new(bx, 0, bz - 5.8), Vector3.new(tx - 2.5, 0, tz - 3), Vector3.new(wx + 3.5, 0, wz - 1.6) }, 2.2, 0.3, 0)
	-- botão flutuante
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(c.X, 15, c.Z), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "LabSign"
	bb.Size = UDim2.fromOffset(160, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#4a2a8a")
	btn.Text = "⚗️ Laboratório"
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 20
	btn.TextColor3 = Color3.fromHex("#f3ecd6")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#c8a8ff")
	st.Thickness = 1.5
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = btn
	btn.Parent = bb
	btn.Activated:Connect(function()
		if P.onTap then
			P.onTap()
		end
	end)
	bb.Parent = anchor
	m.Parent = parent
	return m
end

-- monta na sua base quando o QG chega ao nível do Laboratório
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
