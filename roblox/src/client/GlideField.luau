-- 7x Kingdom — Campo de Aeromodelos (3D): a oeste da muralha, numa faixa de plantação. Gramado listrado com linhas de
-- giz e bandeiras dos alvos (30, 42 e 55 m), torre de lançamento de madeira com criança arremessando, avião de papel
-- planando da torre até o chão, planador e biplano dando voltas no céu, biruta balançando, tenda dos juízes com
-- troféu, arquibancada com torcida pulando e varal de bandeirinhas. Tocar abre o Concurso de Aeromodelos. Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(-40, 0, 154)
P.HQ = 2
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local SKIN = { "#f1c9a5", "#c98e62", "#8a5a3a", "#e8b890" }
local SHIRTS = { "#d8483a", "#3a8ad8", "#e8a830", "#3aa85a", "#8a5ad8", "#e86aa0" }
local FLAGS = { "#c07a3a", "#c8ccd2", "#f0c040" } -- bronze, prata, ouro
local SCALE = 0.55 -- metros do concurso → studs do campo

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

-- criança (frente para -Z): pernas, camiseta, cabeça com rosto (proporção de criança, não de boneco) e boné;
-- devolve o braço direito para animar
local function kid(m: Instance, cf: CFrame, i: number): (BasePart, CFrame)
	local shirt, skin = SHIRTS[(i - 1) % #SHIRTS + 1], SKIN[(i - 1) % #SKIN + 1]
	local function bx(sx: number, sy: number, sz: number, x: number, y: number, z: number, col: string, mat: Enum.Material?)
		return B.part(m, Vector3.new(sx, sy, sz), cf * CFrame.new(x, y + sy / 2, z), col, mat or M.SmoothPlastic)
	end
	for _, x in { -0.22, 0.22 } do
		bx(0.32, 0.8, 0.34, x, 0, 0, "#3a4a6a", M.Fabric)
	end
	bx(0.78, 1.0, 0.45, 0, 0.8, 0, shirt, M.Fabric)
	bx(0.24, 0.85, 0.26, -0.52, 0.95, 0, shirt, M.Fabric)
	local arm = bx(0.24, 0.85, 0.26, 0.52, 0.95, 0, shirt, M.Fabric)
	bx(0.18, 0.1, 0.18, 0, 1.8, 0, skin) -- pescoço
	local hc = cf * CFrame.new(0, 2.1, 0)
	B.part(m, Vector3.new(0.52, 0.52, 0.52), hc, skin, M.SmoothPlastic, Enum.PartType.Ball)
	for _, sx in { -1, 1 } do
		noShadow(B.part(m, Vector3.new(0.075, 0.075, 0.075), hc * CFrame.new(sx * 0.1, 0.0, -0.23), "#231f1c", M.SmoothPlastic, Enum.PartType.Ball))
	end
	noShadow(B.part(m, Vector3.new(0.08, 0.1, 0.09), hc * CFrame.new(0, -0.07, -0.25), skin, M.SmoothPlastic)) -- nariz
	B.part(m, Vector3.new(0.32, 0.2, 0.3), hc * CFrame.new(0, -0.15, -0.08), skin, M.SmoothPlastic) -- queixo
	B.part(m, Vector3.new(0.56, 0.3, 0.56), hc * CFrame.new(0, 0.13, 0.02), shirt, M.Fabric, Enum.PartType.Ball) -- boné
	bx(0.34, 0.05, 0.26, 0, 2.2, -0.32, shirt, M.Fabric) -- pala
	return arm, cf * CFrame.new(0.52, 1.75, 0)
end

-- monta um modelo voador (frente para -Z) e anima todas as peças por uma trajetória fn(t) -> CFrame
local function flyer(m: Instance, build: ((Vector3, CFrame, string, Enum.Material?, Enum.PartType?) -> BasePart) -> (), fn: (number) -> CFrame)
	local parts: { { p: BasePart, off: CFrame } } = {}
	build(function(size: Vector3, cf: CFrame, col: string, mat: Enum.Material?, shape: Enum.PartType?): BasePart
		local p = noShadow(B.part(m, size, cf, col, mat or M.SmoothPlastic, shape))
		table.insert(parts, { p = p, off = cf })
		return p
	end)
	for _, e in parts do
		local off = e.off
		Anim.add(e.p, function(t: number)
			return fn(t) * off
		end)
	end
end

-- voo em círculo inclinado, subindo e descendo um pouco
local function circle(center: Vector3, r: number, h: number, w: number, ph: number): (number) -> CFrame
	return function(t: number): CFrame
		local a = t * w + ph
		local pos = center + Vector3.new(math.cos(a) * r, h + math.sin(a * 2) * 0.8, math.sin(a) * r)
		local dir = Vector3.new(-math.sin(a), 0, math.cos(a)) * (if w > 0 then 1 else -1)
		return CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, if w > 0 then -0.35 else 0.35)
	end
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "CampoAeromodelos"
	m:SetAttribute("Tap", "glide")
	local c = P.POS
	-- gramado aparado em listras
	B.box(m, 25, 0.3, 46, c.X, 0.02, c.Z, "#5f9a3e", M.Grass)
	for k = 0, 5 do
		noShadow(B.box(m, 25, 0.04, 3.8, c.X, 0.32, c.Z - 21 + k * 7.6 + 1.9, "#78b450", M.Grass))
	end
	-- borda de cerquinha branca
	for _, sx in { -1, 1 } do
		noShadow(B.box(m, 0.2, 0.5, 45, c.X + sx * 12.3, 0.32, c.Z, "#f4f2ea", M.Wood))
		for k = 0, 11 do
			noShadow(B.box(m, 0.3, 0.9, 0.3, c.X + sx * 12.3, 0.32, c.Z - 22 + k * 4, "#f4f2ea", M.Wood))
		end
	end
	-- torre de lançamento ao sul; arremesso para o norte (-Z)
	local tz = c.Z + 17
	local towerH = 4
	for _, dx in { -1.6, 1.6 } do
		for _, dz in { -1.6, 1.6 } do
			B.box(m, 0.4, towerH, 0.4, c.X + dx, 0.3, tz + dz, "#8a5a2a", M.Wood)
		end
	end
	for _, dz in { -1.6, 1.6 } do
		noShadow(B.part(m, Vector3.new(0.2, 4.6, 0.2), CFrame.new(c.X, 0.3 + towerH / 2, tz + dz) * CFrame.Angles(0, 0, 0.75), "#6a4220", M.Wood))
	end
	B.box(m, 4.2, 0.35, 4.2, c.X, 0.3 + towerH, tz, "#b07a40", M.WoodPlanks)
	for _, sx in { -1, 1 } do
		noShadow(B.box(m, 0.15, 0.9, 4.2, c.X + sx * 2.0, 0.65 + towerH, tz, "#f4f2ea", M.Wood))
	end
	noShadow(B.box(m, 4.2, 0.9, 0.15, c.X, 0.65 + towerH, tz + 2.0, "#f4f2ea", M.Wood))
	-- escada de mão atrás
	for _, dx in { -0.6, 0.6 } do
		noShadow(B.part(m, Vector3.new(0.15, 4.6, 0.15), CFrame.new(c.X + dx, 2.4, tz + 3.1) * CFrame.Angles(-0.3, 0, 0), "#8a5a2a", M.Wood))
	end
	for k = 0, 5 do
		local y = 0.7 + k * 0.7
		noShadow(B.box(m, 1.3, 0.1, 0.1, c.X, y, tz + 3.7 - (y - 0.3) * 0.31, "#8a5a2a", M.Wood))
	end
	-- criança arremessando do alto da torre
	local arm, pivot = kid(m, CFrame.new(c.X, 0.65 + towerH, tz), 1)
	Anim.rock(arm, pivot * CFrame.Angles(0, math.pi / 2, 0), 0.9, 2.4, 0)
	-- linhas de giz e bandeiras dos alvos
	for i, d in { 30, 42, 55 } do
		local zl = tz - d * SCALE
		noShadow(B.box(m, 22, 0.05, 0.35, c.X, 0.33, zl, "#f6f6ee", M.SmoothPlastic))
		for _, sx in { -1, 1 } do
			local px = c.X + sx * 10.5
			B.cyl(m, 0.25, 4.6, px, 0.3, zl, "#f4f2ea", M.Metal)
			local flag = noShadow(B.part(m, Vector3.new(0.08, 1.4, 2.2), CFrame.new(px, 4.1, zl + 1.15), FLAGS[i], M.Fabric))
			Anim.sway(flag, CFrame.new(px, 4.1, zl), 0.35, 2.2 + i * 0.3, i + sx)
			noShadow(B.ball(m, 0.4, px, 5.0, zl, "#f0c040", M.Metal))
		end
		-- alvo redondo no chão (anéis branco e da cor do alvo)
		local d0 = 5.2 - i * 0.6
		noShadow(B.cyl(m, d0, 0.06, c.X, 0.32, zl, FLAGS[i], M.SmoothPlastic))
		noShadow(B.cyl(m, d0 * 0.66, 0.08, c.X, 0.32, zl, "#f6f6ee", M.SmoothPlastic))
		noShadow(B.cyl(m, d0 * 0.33, 0.1, c.X, 0.32, zl, FLAGS[i], M.SmoothPlastic))
	end
	-- avião de papel planando da torre até o chão e começando de novo
	local fromP = Vector3.new(c.X + 0.6, 0.65 + towerH + 2.2, tz - 0.6)
	local land = 42 * SCALE
	flyer(m, function(add)
		add(Vector3.new(0.8, 0.06, 1.6), CFrame.new(-0.35, 0, 0) * CFrame.Angles(0, 0, 0.35), "#fbfbf6")
		add(Vector3.new(0.8, 0.06, 1.6), CFrame.new(0.35, 0, 0) * CFrame.Angles(0, 0, -0.35), "#fbfbf6")
		add(Vector3.new(0.08, 0.3, 1.5), CFrame.new(0, -0.15, 0.05), "#e8e8e0")
	end, function(t: number): CFrame
		local cyc = (t % 6.5) / 5.0
		if cyc > 1 then
			return CFrame.new(0, -60, 0)
		end
		local pos = fromP + Vector3.new(math.sin(cyc * 7) * 0.6, -(fromP.Y - 0.45) * cyc ^ 1.4 + math.sin(cyc * 3.1) * 0.8, -land * cyc)
		return CFrame.new(pos) * CFrame.Angles(-0.12 + cyc * 0.2, 0, math.sin(cyc * 7) * 0.25)
	end)
	-- planador azul e branco dando voltas largas
	flyer(m, function(add)
		add(Vector3.new(0.35, 0.35, 2.6), CFrame.new(), "#f4f4f0")
		add(Vector3.new(6.2, 0.08, 0.7), CFrame.new(0, 0.18, -0.3), "#2f6ab8")
		add(Vector3.new(1.8, 0.06, 0.45), CFrame.new(0, 0.1, 1.15), "#2f6ab8")
		add(Vector3.new(0.06, 0.6, 0.45), CFrame.new(0, 0.4, 1.15), "#d8483a")
		add(Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0, -1.35), "#d8483a", M.SmoothPlastic, Enum.PartType.Ball)
	end, circle(Vector3.new(c.X, 0, c.Z - 4), 11, 10, 0.32, 0))
	-- biplano vermelho e amarelo com hélice girando, voando no sentido contrário
	local prop: BasePart? = nil
	local biFn = circle(Vector3.new(c.X - 2, 0, c.Z - 8), 7, 13.5, -0.5, 2)
	flyer(m, function(add)
		add(Vector3.new(0.7, 0.7, 3.0), CFrame.new(), "#c8322b")
		add(Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, 0, -1.5), "#3a3a3a", M.Metal, Enum.PartType.Ball)
		for _, y in { -0.35, 0.55 } do
			add(Vector3.new(4.6, 0.1, 0.9), CFrame.new(0, y, -0.6), "#f0c040")
		end
		for _, x in { -1.6, 1.6 } do
			add(Vector3.new(0.07, 0.9, 0.07), CFrame.new(x, 0.1, -0.6), "#5a3a1a", M.Wood)
		end
		add(Vector3.new(1.8, 0.08, 0.6), CFrame.new(0, 0.1, 1.35), "#f0c040")
		add(Vector3.new(0.08, 0.8, 0.6), CFrame.new(0, 0.45, 1.35), "#c8322b")
		add(Vector3.new(0.5, 0.3, 0.6), CFrame.new(0, 0.45, -0.3), "#2a2a32") -- cabine
	end, biFn)
	prop = noShadow(B.part(m, Vector3.new(0.08, 1.5, 0.18), CFrame.new(), "#5a3a1a", M.Wood))
	local pp = prop :: BasePart
	Anim.add(pp, function(t: number)
		return biFn(t) * CFrame.new(0, 0, -1.85) * CFrame.Angles(0, 0, t * 25)
	end)
	-- biruta listrada balançando no mastro
	local wx, wz = c.X + 9.5, tz + 2
	B.cyl(m, 0.25, 6, wx, 0.3, wz, "#d8d8d8", M.Metal)
	local sockPivot = CFrame.new(wx, 6, wz)
	for k = 0, 3 do
		local d = 1.0 - k * 0.18
		local seg = noShadow(B.part(m, Vector3.new(0.7, d, d), sockPivot * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(0.45 + k * 0.7, -k * 0.08, 0), if k % 2 == 0 then "#ff7a2a" else "#f6f6ee", M.Fabric, Enum.PartType.Cylinder))
		Anim.sway(seg, sockPivot, 0.4, 0.9, k * 0.25)
	end
	-- tenda dos juízes com mesa e troféu
	local jx, jz = c.X + 8, c.Z + 1
	for _, dx in { -2.2, 2.2 } do
		for _, dz in { -1.8, 1.8 } do
			B.cyl(m, 0.18, 3.2, jx + dx, 0.3, jz + dz, "#f4f2ea", M.Metal)
		end
	end
	for k = 0, 4 do
		local col = if k % 2 == 0 then "#d8483a" else "#f6f0e0"
		B.box(m, 0.92, 0.18, 4.2, jx - 1.84 + k * 0.92, 3.5, jz, col, M.Fabric)
		noShadow(B.box(m, 0.92, 0.5, 0.06, jx - 1.84 + k * 0.92, 3.0, jz - 2.1, col, M.Fabric))
	end
	B.box(m, 3.4, 0.15, 1.2, jx, 1.3, jz - 0.8, "#f6f6ee", M.Fabric)
	for _, dx in { -1.5, 1.5 } do
		B.box(m, 0.15, 1.0, 1.0, jx + dx, 0.3, jz - 0.8, "#8a5a2a", M.Wood)
	end
	-- troféu dourado
	B.cyl(m, 0.5, 0.2, jx, 1.45, jz - 0.8, "#3a2a1a", M.Wood)
	B.cyl(m, 0.14, 0.4, jx, 1.65, jz - 0.8, "#f0c040", M.Metal)
	local cup = B.ball(m, 0.6, jx, 2.25, jz - 0.8, "#f0c040", M.Metal)
	Anim.spin(cup, 0.8)
	noShadow(B.ball(m, 0.35, jx - 0.35, 2.3, jz - 0.8, "#e0b030", M.Metal))
	noShadow(B.ball(m, 0.35, jx + 0.35, 2.3, jz - 0.8, "#e0b030", M.Metal))
	B.soldier(m, CFrame.new(jx - 0.8, 0.3, jz + 0.2), "#4a5a3a")
	B.soldier(m, CFrame.new(jx + 0.8, 0.3, jz + 0.2), "#4a5a3a")
	-- arquibancada a oeste com torcida pulando
	local sx0 = c.X - 10
	for row = 0, 2 do
		B.box(m, 1.4, 0.5 + row * 0.6, 12, sx0 - row * 1.3, 0.3, c.Z - 4, "#9a6a3a", M.WoodPlanks)
	end
	for k = 0, 5 do
		local row = k % 3
		local z = c.Z - 9 + k * 2
		local base = CFrame.new(sx0 - row * 1.3, 0.8 + row * 0.6, z) * CFrame.Angles(0, -math.pi / 2, 0)
		local before = #m:GetChildren()
		kid(m, base, k + 2)
		local ch = m:GetChildren()
		for j = before + 1, #ch do
			local p = ch[j]
			if p:IsA("BasePart") then
				Anim.bob(p, 0.25, 6 + k * 0.4, k)
			end
		end
	end
	-- crianças no gramado com aviõezinhos na mão
	for k, pos in { Vector3.new(c.X + 5, 0.3, c.Z + 9), Vector3.new(c.X + 7, 0.3, c.Z + 11), Vector3.new(c.X - 3.5, 0.3, c.Z + 12) } do
		local a2, piv = kid(m, CFrame.new(pos) * CFrame.Angles(0, k * 0.4 - 0.4, 0), k + 3)
		Anim.rock(a2, piv * CFrame.Angles(0, math.pi / 2, 0), 0.5, 3 + k, k)
		noShadow(B.part(m, Vector3.new(1.1, 0.06, 0.5), piv * CFrame.new(0, 0.25, 0), "#fbfbf6"))
	end
	-- varal de bandeirinhas na entrada (lado sul)
	local by = 4.2
	for _, sx in { -1, 1 } do
		B.cyl(m, 0.25, by + 0.4, c.X + sx * 11.8, 0.3, c.Z + 22, "#8a5a2a", M.Wood)
	end
	noShadow(B.box(m, 23.6, 0.05, 0.05, c.X, by + 0.5, c.Z + 22, "#3a3a3a"))
	for k = 0, 14 do
		local x = c.X - 10.5 + k * 1.5
		local sag = -math.sin(k / 14 * math.pi) * 0.7
		noShadow(B.wedge(m, Vector3.new(0.05, 0.8, 0.7), CFrame.new(x, by + sag + 0.15, c.Z + 22) * CFrame.Angles(math.pi, math.pi / 2, 0), SHIRTS[k % #SHIRTS + 1], M.Fabric))
	end
	-- botão flutuante
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(c.X, 10.5, tz), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "GlideSign"
	bb.Size = UDim2.fromOffset(170, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#2f6ab8")
	btn.Text = "✈️ Aeromodelos"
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

-- monta na sua base quando o QG chega ao nível do concurso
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
