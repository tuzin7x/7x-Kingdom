-- 7x Kingdom — Cais da Pescaria (3D): na margem sul do lago do porto, um trapiche de madeira com um soldado de
-- folga pescando (a vara balança e a boia sobe e desce), balde, caixa de iscas, um barquinho amarrado, uma
-- cabana de pescador e a placa. Tocar abre a Pescaria do Porto. Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
-- ponto da margem do lago (centro 290, -70; raio 60) virado para dentro da água
local LAKE = Vector3.new(290, 0, -70)
local ANG = math.rad(50)
P.SHORE = LAKE + Vector3.new(math.cos(ANG) * 60, 0, math.sin(ANG) * 60)
P.onTap = nil :: (() -> ())?
local model: Model? = nil
local M = Enum.Material

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "CaisPescaria"
	m:SetAttribute("Tap", "fishing")
	local inward = (LAKE - P.SHORE).Unit
	local base = CFrame.lookAt(P.SHORE, P.SHORE + inward) -- -Z aponta para o meio do lago
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	-- trapiche: tábuas, vigas e estacas avançando 16 studs lago adentro
	local L = 16
	for i = 0, 11 do
		local z = -1 - i * (L / 12)
		B.part(m, Vector3.new(3.6, 0.22, L / 12 - 0.1), at(0, 0.9, z) * CFrame.Angles(0, (i % 3 - 1) * 0.02, 0), i % 2 == 0 and "#a5794a" or "#93693e", M.WoodPlanks)
	end
	for _, sx in { -1.6, 1.6 } do
		B.part(m, Vector3.new(0.3, 0.3, L), at(sx, 0.7, -L / 2 - 0.6), "#6e4a28", M.Wood)
		for k = 0, 3 do
			B.part(m, Vector3.new(2.4, 0.4, 0.4), at(sx, 0.2, -2 - k * 4.6) * CFrame.Angles(0, 0, math.pi / 2), "#5a3a1e", M.Wood, Enum.PartType.Cylinder)
		end
	end
	-- corrimão de corda num dos lados
	for k = 0, 3 do
		B.part(m, Vector3.new(0.18, 1.4, 0.18), at(1.7, 1.6, -2 - k * 4.6), "#6e4a28", M.Wood)
	end
	B.part(m, Vector3.new(0.08, 0.08, 14), at(1.7, 2.2, -8.9), "#c9b48a", M.Fabric).CastShadow = false
	-- pescador sentado na ponta, pernas para fora
	local sit = at(-0.4, 1.0, -L + 0.4)
	B.part(m, Vector3.new(0.7, 0.35, 0.9), sit * CFrame.new(0, 0.17, 0), "#4a5532", M.Fabric) -- quadril
	for _, sx in { -0.18, 0.18 } do
		B.part(m, Vector3.new(0.26, 0.26, 0.7), sit * CFrame.new(sx, 0.1, -0.55), "#4a5532", M.Fabric)
		B.part(m, Vector3.new(0.26, 0.7, 0.26), sit * CFrame.new(sx, -0.25, -0.9), "#4a5532", M.Fabric)
		B.part(m, Vector3.new(0.3, 0.22, 0.42), sit * CFrame.new(sx, -0.62, -0.98), "#3b2a1e", M.SmoothPlastic)
	end
	B.part(m, Vector3.new(0.7, 0.9, 0.46), sit * CFrame.new(0, 0.8, 0.05) * CFrame.Angles(-0.1, 0, 0), "#6b7a3a", M.Fabric) -- túnica
	B.part(m, Vector3.new(0.72, 0.12, 0.48), sit * CFrame.new(0, 0.45, 0.05), "#4a3322", M.SmoothPlastic)
	-- cabeça em proporção de adulto, com rosto (olhos, nariz, queixo)
	local skin = "#f0c29c"
	local hc = sit * CFrame.new(0, 1.5, 0)
	B.part(m, Vector3.new(0.16, 0.14, 0.16), sit * CFrame.new(0, 1.28, 0), skin, M.SmoothPlastic) -- pescoço
	B.part(m, Vector3.new(0.44, 0.44, 0.44), hc, skin, M.SmoothPlastic, Enum.PartType.Ball)
	for _, sx in { -1, 1 } do
		B.part(m, Vector3.new(0.055, 0.055, 0.055), hc * CFrame.new(sx * 0.08, 0.02, -0.2), "#231f1c", M.SmoothPlastic, Enum.PartType.Ball)
	end
	B.part(m, Vector3.new(0.07, 0.1, 0.08), hc * CFrame.new(0, -0.06, -0.22), skin, M.SmoothPlastic) -- nariz
	B.part(m, Vector3.new(0.28, 0.18, 0.26), hc * CFrame.new(0, -0.13, -0.07), skin, M.SmoothPlastic) -- queixo
	-- chapéu de pescador (aba larga) em vez de quepe
	B.part(m, Vector3.new(0.07, 0.8, 0.8), hc * CFrame.new(0, 0.14, 0) * CFrame.Angles(0, 0, math.pi / 2), "#d8c38a", M.Fabric, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.22, 0.46, 0.46), hc * CFrame.new(0, 0.24, 0) * CFrame.Angles(0, 0, math.pi / 2), "#d8c38a", M.Fabric, Enum.PartType.Cylinder)
	for _, sx in { -1, 1 } do
		B.part(m, Vector3.new(0.18, 0.18, 0.6), sit * CFrame.new(sx * 0.27, 0.82, -0.4), "#6b7a3a", M.Fabric) -- braços para a frente
	end
	-- vara de pesca balançando, com linha e boia
	local grip = sit * CFrame.new(0, 0.82, -0.75)
	local rod = B.part(m, Vector3.new(0.1, 0.1, 5.2), grip * CFrame.Angles(math.rad(32), 0, 0) * CFrame.new(0, 0, -2.6), "#7a5230", M.Wood)
	Anim.add(rod, function(t)
		return grip * CFrame.Angles(math.rad(32 + math.sin(t * 1.3) * 4), math.sin(t * 0.7) * 0.05, 0) * CFrame.new(0, 0, -2.6)
	end)
	local tipC = grip * CFrame.Angles(math.rad(32), 0, 0) * CFrame.new(0, 0, -5.2)
	local bobPos = Vector3.new(tipC.Position.X, 0.35, tipC.Position.Z) + inward * 1.5
	local line = B.part(m, Vector3.new(0.04, 0.04, (tipC.Position - bobPos).Magnitude), CFrame.lookAt((tipC.Position + bobPos) / 2, bobPos), "#e8e8e8", M.SmoothPlastic)
	line.CastShadow = false
	local bob = B.part(m, Vector3.new(0.5, 0.5, 0.5), CFrame.new(bobPos), "#e0392b", M.SmoothPlastic, Enum.PartType.Ball)
	local bobTop = B.part(m, Vector3.new(0.52, 0.26, 0.52), CFrame.new(bobPos + Vector3.new(0, 0.14, 0)), "#f4f4f4", M.SmoothPlastic)
	bobTop.CastShadow = false
	local function bobAt(t: number): number
		-- sobe e desce na água; de vez em quando uma fisgada
		local nib = (t % 9 > 8.2) and -0.25 or 0
		return math.sin(t * 2.1) * 0.08 + nib
	end
	Anim.add(bob, function(t)
		return CFrame.new(bobPos + Vector3.new(0, bobAt(t), 0))
	end)
	Anim.add(bobTop, function(t)
		return CFrame.new(bobPos + Vector3.new(0, 0.14 + bobAt(t), 0))
	end)
	-- ondinhas em volta da boia
	local ring = B.part(m, Vector3.new(0.05, 1.4, 1.4), CFrame.new(bobPos + Vector3.new(0, 0.22, 0)) * CFrame.Angles(0, 0, math.pi / 2), "#cfe6f5", M.SmoothPlastic, Enum.PartType.Cylinder)
	ring.Transparency = 0.5
	ring.CastShadow = false
	-- balde com peixes e caixa de iscas ao lado do pescador
	local bk = at(0.9, 1.0, -L + 1.2)
	B.part(m, Vector3.new(0.9, 0.7, 0.7), bk * CFrame.new(0, 0.35, 0) * CFrame.Angles(0, 0, math.pi / 2), "#7a8a92", M.Metal, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.35, 0.18, 0.18), bk * CFrame.new(0.05, 0.78, 0) * CFrame.Angles(0, 0, 0.4), "#9cc8d8", M.SmoothPlastic)
	B.part(m, Vector3.new(0.35, 0.18, 0.18), bk * CFrame.new(-0.1, 0.8, 0.1) * CFrame.Angles(0, 1, -0.3), "#e0a040", M.SmoothPlastic)
	B.part(m, Vector3.new(0.9, 0.5, 0.6), at(0.9, 1.25, -L + 2.4), "#5a3a1e", M.WoodPlanks)
	-- barquinho a remo amarrado ao lado do trapiche
	local boat = at(-3.6, 0.3, -9) * CFrame.Angles(0, 0.08, 0)
	B.part(m, Vector3.new(2.0, 0.7, 5.4), boat * CFrame.new(0, 0.1, 0), "#3d6ad9", M.WoodPlanks)
	B.part(m, Vector3.new(1.6, 0.2, 5.0), boat * CFrame.new(0, 0.42, 0), "#d8c8a0", M.WoodPlanks)
	B.part(m, Vector3.new(2.06, 0.18, 5.46), boat * CFrame.new(0, 0.5, 0), "#f2efe6", M.SmoothPlastic).CastShadow = false
	B.part(m, Vector3.new(1.8, 0.16, 0.5), boat * CFrame.new(0, 0.6, 0.6), "#a5794a", M.WoodPlanks)
	for _, sx in { -1, 1 } do
		B.part(m, Vector3.new(0.12, 0.12, 3.2), boat * CFrame.new(sx * 1.2, 0.6, 0.4) * CFrame.Angles(0, sx * 0.3, 0), "#a5794a", M.Wood).CastShadow = false
	end
	local boatParts = {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and (p.Position - (boat.Position + Vector3.new(0, 0.4, 0))).Magnitude < 3.6 then
			table.insert(boatParts, p)
		end
	end
	for _, p in boatParts do
		local off = boat:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t)
			return boat * CFrame.new(0, math.sin(t * 1.2) * 0.08, 0) * CFrame.Angles(math.sin(t * 0.9) * 0.03, 0, math.sin(t * 1.1) * 0.04) * off
		end)
	end
	-- cabana de pescador na margem
	local hut = at(-5.5, 0, 6)
	B.part(m, Vector3.new(5, 3.4, 4.2), hut * CFrame.new(0, 1.7, 0), "#8a5a34", M.WoodPlanks)
	B.part(m, Vector3.new(1.2, 2.2, 0.15), hut * CFrame.new(0.8, 1.1, -2.12), "#5a3a1e", M.Wood)
	B.part(m, Vector3.new(1.0, 0.9, 0.12), hut * CFrame.new(-1.3, 2.1, -2.12), "#ffe7a6", M.Neon).CastShadow = false
	local yaw = math.atan2(-inward.X, -inward.Z)
	local hp = hut.Position
	B.gable(m, 5, 4.2, hp.X, 3.4, hp.Z, "#b8452f", M.Slate, yaw)
	-- chaminé com fumacinha
	local ch = B.part(m, Vector3.new(0.6, 1.6, 0.6), hut * CFrame.new(1.6, 4.4, 0.8), "#6a5a4a", M.Brick)
	local smoke = Instance.new("Smoke")
	smoke.Size = 1.2
	smoke.Opacity = 0.12
	smoke.RiseVelocity = 2
	smoke.Color = Color3.fromHex("#e8e8e8")
	smoke.Parent = ch
	-- rede de pesca pendurada e boias coloridas
	local net = B.part(m, Vector3.new(0.06, 1.8, 2.6), hut * CFrame.new(2.55, 1.9, 0), "#c9b48a", M.Fabric)
	net.Transparency = 0.35
	for k, ccol in { "#e0392b", "#ffd84a", "#f4f4f4" } do
		B.part(m, Vector3.new(0.45, 0.45, 0.45), hut * CFrame.new(2.62, 1.2 + k * 0.4, -0.8 + k * 0.5), ccol, M.SmoothPlastic, Enum.PartType.Ball).CastShadow = false
	end
	-- placa
	local sp = at(3.4, 0, 2.5)
	B.part(m, Vector3.new(0.25, 2.6, 0.25), sp * CFrame.new(0, 1.3, 0), "#5a3a1e", M.Wood)
	local plank = B.part(m, Vector3.new(3.4, 1.1, 0.18), sp * CFrame.new(0, 2.6, 0), "#a5794a", M.WoodPlanks)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(300, 100)
	sg.LightInfluence = 0.6
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Oswald
	t.TextScaled = true
	t.TextColor3 = Color3.fromHex("#fff3dc")
	t.TextStrokeTransparency = 0.5
	t.Text = "🎣 PESCARIA"
	t.Parent = sg
	sg.Parent = plank
	-- botão flutuante
	local anchor = B.part(m, Vector3.new(1, 1, 1), at(0, 7, -6), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "FishSign"
	bb.Size = UDim2.fromOffset(132, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#2f78a8")
	btn.Text = "🎣 Pescaria"
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 20
	btn.TextColor3 = Color3.fromHex("#f3ecd6")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#f2efe6")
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

-- monta uma vez (chamado a cada estado; visitando outra base, some)
function P.update(parent: Instance?)
	if parent and not model then
		model = build(parent)
	elseif not parent and model then
		model:Destroy()
		model = nil
	end
end

return P
