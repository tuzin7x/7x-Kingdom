-- 7x Kingdom — Banco do Reino (3D) do Cofre do General: ao sul dos trilhos, um prédio clássico de pedra clara com
-- colunas, frontão com relógio e escadaria; ao lado, a porta redonda gigante do cofre aberta com o volante girando,
-- pilhas de barras de ouro brilhando lá dentro, luzinhas coloridas da senha piscando, carro-forte estacionado e um
-- guarda fazendo a ronda. Tocar abre o Cofre do General. Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(210, 0, 214)
P.HQ = 5
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local STONE = "#ece4d0"
local STONE2 = "#d8ccb0"
local GOLD = "#e9b949"
local STEEL = "#9aa4ae"
local LIGHTS = { "#e0483a", "#f2c230", "#3ab85a", "#3a8ae0", "#9a5ad8", "#f08a2a" }

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "BancoDoReino"
	m:SetAttribute("Tap", "safe")
	local c = P.POS
	-- praça de pedra
	B.part(m, Vector3.new(30, 0.3, 22), CFrame.new(c.X, 0.15, c.Z), "#c9c2b2", M.Pavement)
	for _, d in { { 0, -11, 30.4, 0.5 }, { 0, 11, 30.4, 0.5 }, { -15, 0, 0.5, 22.4 }, { 15, 0, 0.5, 22.4 } } do
		B.part(m, Vector3.new(d[3], 0.45, d[4]), CFrame.new(c.X + d[1], 0.22, c.Z + d[2]), STONE2, M.Limestone)
	end
	-- prédio: base, corpo e cornija
	local bx, bz = c.X - 3, c.Z + 3.5
	local W, D, H = 16, 10, 7
	B.box(m, W + 1, 0.8, D + 1, bx, 0.3, bz, STONE2, M.Limestone)
	B.box(m, W, H, D, bx, 1.1, bz, STONE, M.Limestone)
	B.box(m, W + 0.8, 0.6, D + 0.8, bx, 1.1 + H, bz, STONE2, M.Limestone)
	B.box(m, W + 0.4, 0.3, D + 0.4, bx, 1.1 + H + 0.6, bz, GOLD, M.Metal)
	-- telhado de duas águas e frontão triangular na frente
	local top = 1.1 + H + 0.9
	B.gable(m, D + 0.6, W + 0.6, bx, top, bz, "#7a8a9a", M.Slate, math.pi / 2)
	local fz = bz - D / 2
	local ph = (W + 0.6) / 2 * math.tan(math.rad(32))
	local halfW = (W + 0.6) / 2
	B.wedge(m, Vector3.new(0.6, ph, halfW), CFrame.new(bx - halfW / 2, top + ph / 2, fz - 0.35) * CFrame.Angles(0, math.pi / 2, 0), STONE, M.Limestone)
	B.wedge(m, Vector3.new(0.6, ph, halfW), CFrame.new(bx + halfW / 2, top + ph / 2, fz - 0.35) * CFrame.Angles(0, -math.pi / 2, 0), STONE, M.Limestone)
	-- relógio no frontão com ponteiros
	local clk = CFrame.new(bx, top + ph * 0.4, fz - 0.7)
	B.part(m, Vector3.new(0.2, 2.0, 2.0), clk * CFrame.Angles(0, math.pi / 2, 0), "#fbf6ea", M.SmoothPlastic, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.15, 2.3, 2.3), clk * CFrame.new(0, 0, 0.06) * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Metal, Enum.PartType.Cylinder)
	local hand1 = noShadow(B.part(m, Vector3.new(0.12, 0.75, 0.05), clk, "#2a2a2a", M.Metal))
	local hand2 = noShadow(B.part(m, Vector3.new(0.1, 0.5, 0.05), clk, "#2a2a2a", M.Metal))
	Anim.add(hand1, function(t: number)
		return clk * CFrame.new(0, 0, -0.14) * CFrame.Angles(0, 0, -t * 0.6) * CFrame.new(0, 0.33, 0)
	end)
	Anim.add(hand2, function(t: number)
		return clk * CFrame.new(0, 0, -0.16) * CFrame.Angles(0, 0, -t * 0.05) * CFrame.new(0, 0.22, 0)
	end)
	-- colunata e escadaria
	for k = 0, 5 do
		local x = bx - W / 2 + 1.2 + k * (W - 2.4) / 5
		B.cyl(m, 1.0, H - 0.2, x, 1.2, fz - 1.4, "#f6f0e0", M.Marble)
		B.box(m, 1.4, 0.35, 1.4, x, 1.1, fz - 1.4, STONE2, M.Limestone)
		B.box(m, 1.4, 0.35, 1.4, x, 1.1 + H - 0.4, fz - 1.4, STONE2, M.Limestone)
	end
	B.box(m, W + 0.6, 0.4, 2.6, bx, 1.1 + H - 0.05, fz - 1.3, STONE, M.Limestone)
	for k = 0, 2 do
		B.box(m, 8 - k * 0.6, 0.3, 1.0, bx, 0.3 + k * 0.3, fz - 3.6 + k * 0.7, STONE2, M.Limestone)
	end
	-- porta de bronze e janelas altas
	B.box(m, 2.6, 4.0, 0.2, bx, 1.1, fz - 0.05, "#8a5a2a", M.Metal)
	B.box(m, 0.15, 4.0, 0.25, bx, 1.1, fz - 0.1, GOLD, M.Metal)
	for _, wx in { -5, 5 } do
		B.box(m, 1.6, 3.2, 0.12, bx + wx, 2.2, fz - 0.04, "#3a5a8a", M.Glass)
		local glow = noShadow(B.box(m, 1.3, 2.8, 0.05, bx + wx, 2.4, fz - 0.08, "#ffe9a8", M.Neon))
		glow.Transparency = 0.6
	end
	-- letreiro com moeda dourada girando
	B.box(m, 6, 0.8, 0.2, bx, 6.2, fz - 0.15, "#2a3a5a", M.Wood)
	for i = 0, 4 do
		noShadow(B.box(m, 0.55, 0.22, 0.06, bx - 1.4 + i * 0.7, 6.45, fz - 0.28, STONE, M.SmoothPlastic))
	end
	local coin = B.part(m, Vector3.new(0.25, 1.6, 1.6), CFrame.new(bx, top + ph + 0.9, fz + 0.2), GOLD, M.Metal, Enum.PartType.Cylinder)
	Anim.spin(coin, 1.2)
	-- porta redonda do cofre, aberta, na lateral direita
	local vx, vz = c.X + 9.5, c.Z + 1
	B.box(m, 6, 7.2, 6, vx, 0.3, vz + 1, "#8a8f98", M.Concrete)
	B.cyl(m, 5.4, 0.1, vx, 0.31, vz - 2.05, "#2a2e36", M.Metal).CFrame = CFrame.new(vx, 3.9, vz - 2.05) * CFrame.Angles(0, math.pi / 2, 0)
	-- interior iluminado com barras de ouro
	local inner = noShadow(B.part(m, Vector3.new(0.1, 4.8, 4.8), CFrame.new(vx, 3.9, vz - 2.14) * CFrame.Angles(0, math.pi / 2, 0), "#6a4818", M.Neon, Enum.PartType.Cylinder))
	inner.Name = "FundoDoCofre"
	for r = 0, 2 do
		for k = 0, 3 - r do
			local bar = noShadow(B.box(m, 0.9, 0.4, 0.5, vx - 1.35 + k * 0.95 + r * 0.45, 1.9 + r * 0.42, vz - 2.3, "#ffd75a", M.Neon))
			bar.Transparency = 0.05
		end
	end
	-- a porta (disco grosso) aberta para o lado, com trancas e volante girando
	local hinge = CFrame.new(vx + 2.7, 3.9, vz - 2.2)
	local doorCf = hinge * CFrame.Angles(0, math.rad(-70), 0) * CFrame.new(-2.7, 0, -0.5)
	B.part(m, Vector3.new(1.0, 5.2, 5.2), doorCf * CFrame.Angles(0, math.pi / 2, 0), STEEL, M.DiamondPlate, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(1.1, 4.0, 4.0), doorCf * CFrame.Angles(0, math.pi / 2, 0), "#b8c0c8", M.Metal, Enum.PartType.Cylinder)
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		noShadow(B.part(m, Vector3.new(0.5, 0.5, 1.3), doorCf * CFrame.Angles(0, 0, a) * CFrame.new(0, 2.5, 0), "#c8ccd2", M.Metal))
	end
	local wheelC = doorCf * CFrame.new(0, 0, -0.7)
	local spokes = {}
	table.insert(spokes, B.part(m, Vector3.new(0.25, 2.2, 2.2), wheelC * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Metal, Enum.PartType.Cylinder))
	for k = 0, 2 do
		table.insert(spokes, noShadow(B.part(m, Vector3.new(0.18, 2.6, 0.18), wheelC * CFrame.Angles(0, 0, k * math.pi / 3), GOLD, M.Metal)))
	end
	for _, sp in spokes do
		local off = wheelC:ToObjectSpace(sp.CFrame)
		Anim.add(sp, function(t: number)
			return wheelC * CFrame.Angles(0, 0, math.sin(t * 0.8) * 2.5) * off
		end)
	end
	-- painel da senha com 4 luzes coloridas piscando
	local px, pz = vx - 3.4, vz - 2.15
	B.box(m, 1.4, 2.0, 0.3, px, 2.6, pz, "#2a2e36", M.Metal)
	for k = 0, 3 do
		local lt = noShadow(B.ball(m, 0.36, px, 4.2 - k * 0.42, pz - 0.2, LIGHTS[k + 1], M.Neon))
		local y = 4.2 - k * 0.42
		Anim.add(lt, function(t: number)
			local on = math.floor(t * 1.5 + k * 0.7) % 3 ~= 0
			return CFrame.new(px, on and y or -50, pz - 0.2)
		end)
	end
	-- carro-forte estacionado na frente
	local truck = B.truck(m, "#3a5a7a", "armored")
	truck:PivotTo(CFrame.new(c.X - 9.5, 0.3, c.Z - 7) * CFrame.Angles(0, math.rad(-90), 0))
	-- guarda fazendo a ronda
	local guard = B.soldier(m, CFrame.new(), "#2a3a6a")
	Anim.path(guard, { Vector3.new(c.X - 5, 0, c.Z - 9.5), Vector3.new(c.X + 5, 0, c.Z - 9.5), Vector3.new(c.X + 5, 0, c.Z - 6.5), Vector3.new(c.X - 5, 0, c.Z - 6.5) }, 2.0, 0.3, 0)
	-- postes com lampiões e sacos de moedas
	for _, lx in { c.X - 13, c.X + 4.5 } do
		B.cyl(m, 0.35, 4.2, lx, 0.3, c.Z - 10, "#2a2a32", M.Metal)
		local lamp = noShadow(B.ball(m, 0.8, lx, 4.8, c.Z - 10, "#ffe9a8", M.Neon))
		B.lit(lamp)
	end
	for k = 0, 2 do
		local sk = B.ball(m, 1.0, c.X - 12 + k * 0.9, 0.75, c.Z + 9, "#c8a060", M.Fabric)
		sk.Size = Vector3.new(1.0, 1.2, 1.0)
		noShadow(B.box(m, 0.4, 0.15, 0.4, c.X - 12 + k * 0.9, 1.3, c.Z + 9, "#8a6a3a", M.Fabric))
	end
	-- botão flutuante
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(bx, top + ph + 4, bz), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "CofreSign"
	bb.Size = UDim2.fromOffset(140, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#3a4452")
	btn.Text = "🔐 Cofre"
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
	btn.Activated:Connect(function()
		if P.onTap then
			P.onTap()
		end
	end)
	bb.Parent = anchor
	m.Parent = parent
	return m
end

-- monta na sua base quando o QG chega ao nível do Cofre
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
