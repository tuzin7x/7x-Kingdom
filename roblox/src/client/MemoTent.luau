-- 7x Kingdom — Tenda dos Oficiais (3D) da Memória do Quartel: fora da muralha oeste, ao lado da horta, uma tenda
-- listrada com mesa de feltro verde e 16 cartas, dois oficiais sentados virando cartas, lampião, caixotes e um
-- cachorrinho dormindo. Tocar abre a Memória. Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(-40, 0, 12)
P.HQ = 3
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

-- oficial sentado (de frente para -Z antes de girar): corpo, cabeça com rosto em proporção de adulto, quepe e
-- braço que vira carta
local function officer(m: Instance, cf: CFrame, coat: string, cap: string, ph: number)
	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, z)
	end
	-- banquinho
	B.part(m, Vector3.new(1.6, 0.3, 1.6), at(0, 1.4, 0.4), "#7a5430", M.Wood)
	for _, d in { { -0.6, -0.2 }, { 0.6, -0.2 }, { -0.6, 1 }, { 0.6, 1 } } do
		B.part(m, Vector3.new(0.2, 1.3, 0.2), at(d[1], 0.65, d[2]), "#5a3c20", M.Wood)
	end
	-- pernas dobradas
	for _, x in { -0.35, 0.35 } do
		B.part(m, Vector3.new(0.45, 0.45, 1.3), at(x, 1.75, -0.2), "#3a3a42", M.Fabric)
		B.part(m, Vector3.new(0.45, 1.4, 0.45), at(x, 1.05, -0.75), "#3a3a42", M.Fabric)
		B.part(m, Vector3.new(0.5, 0.3, 0.7), at(x, 0.2, -0.9), "#1e1a16", M.SmoothPlastic)
	end
	B.part(m, Vector3.new(1.1, 1.6, 0.7), at(0, 2.6, 0.4), coat, M.Fabric)
	B.part(m, Vector3.new(1.15, 0.2, 0.75), at(0, 2.05, 0.4), "#5a3a1a", M.SmoothPlastic) -- cinto
	for _, x in { -0.22, 0.22 } do
		B.part(m, Vector3.new(0.11, 0.11, 0.05), at(x, 2.9, 0.03), "#e9b949", M.Metal)
	end
	-- cabeça em proporção de adulto: pescoço, rosto (olhos, sobrancelhas, nariz, queixo) e quepe com pala
	local skin = "#e0b48a"
	local hc = at(0, 3.8, 0.4)
	local hp: { BasePart } = {
		B.part(m, Vector3.new(0.22, 0.18, 0.22), at(0, 3.47, 0.4), skin, M.SmoothPlastic),
		B.part(m, Vector3.new(0.62, 0.62, 0.62), hc, skin, M.SmoothPlastic, Enum.PartType.Ball),
		B.part(m, Vector3.new(0.4, 0.26, 0.37), hc * CFrame.new(0, -0.19, -0.1), skin, M.SmoothPlastic), -- queixo
		B.part(m, Vector3.new(0.1, 0.14, 0.11), hc * CFrame.new(0, -0.07, -0.31), skin, M.SmoothPlastic), -- nariz
		B.part(m, Vector3.new(0.22, 0.68, 0.68), hc * CFrame.new(0, 0.26, 0.01) * CFrame.Angles(0, 0, math.pi / 2), cap, M.Fabric, Enum.PartType.Cylinder),
		B.part(m, Vector3.new(0.42, 0.04, 0.2), hc * CFrame.new(0, 0.17, -0.34) * CFrame.Angles(0.25, 0, 0), "#1e1a16", M.SmoothPlastic),
		B.part(m, Vector3.new(0.26, 0.07, 0.05), hc * CFrame.new(0, 0.28, -0.35), "#e9b949", M.Metal),
	}
	for _, sx in { -1, 1 } do
		table.insert(hp, B.part(m, Vector3.new(0.08, 0.08, 0.08), hc * CFrame.new(sx * 0.11, 0.03, -0.28), "#231f1c", M.SmoothPlastic, Enum.PartType.Ball))
		table.insert(hp, B.part(m, Vector3.new(0.13, 0.03, 0.04), hc * CFrame.new(sx * 0.11, 0.11, -0.28), "#3a2c20", M.SmoothPlastic))
	end
	for _, pt in hp do
		Anim.rock(pt, at(0, 3.4, 0.4), 0.06, 0.9, ph)
	end
	-- braço esquerdo apoiado e braço direito que levanta a carta
	B.part(m, Vector3.new(0.34, 0.34, 1.2), at(-0.72, 2.6, -0.1), coat, M.Fabric)
	local arm = B.part(m, Vector3.new(0.34, 0.34, 1.3), at(0.72, 2.7, -0.15), coat, M.Fabric)
	local card = B.part(m, Vector3.new(0.45, 0.04, 0.65), at(0.72, 2.95, -0.85), "#f6ecd2", M.SmoothPlastic)
	for _, pt in { arm, card } do
		Anim.rock(pt, at(0.72, 2.7, 0.4), 0.22, 1.6, ph)
	end
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "TendaDosOficiais"
	m:SetAttribute("Tap", "memo")
	local c = P.POS
	-- chão de cascalho com borda de pedra
	B.part(m, Vector3.new(22, 0.34, 22), CFrame.new(c.X, 0.17, c.Z), "#cbb68a", M.Pebble)
	for _, d in { { 0, -11, 22.6, 0.6 }, { 0, 11, 22.6, 0.6 }, { -11, 0, 0.6, 22.6 }, { 11, 0, 0.6, 22.6 } } do
		B.part(m, Vector3.new(d[3], 0.5, d[4]), CFrame.new(c.X + d[1], 0.3, c.Z + d[2]), "#d8ccb0", M.Limestone)
	end
	-- tenda: 4 mastros, lona listrada em duas águas, franja com bandeirolas
	local W, D, H = 14, 12, 6.4
	for _, q in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		B.cyl(m, 0.4, H, c.X + q[1] * W / 2, 0.3, c.Z + q[2] * D / 2, "#7a5430", M.Wood)
		B.ball(m, 0.6, c.X + q[1] * W / 2, H + 0.4, c.Z + q[2] * D / 2, "#e9b949", M.Metal)
	end
	-- lona em duas águas, listras inteiras (uma peça por listra e por água) e cumeeira dourada
	local stripes = 7
	local hd, rise = D / 2 + 0.6, 1.6
	local ang = math.atan2(rise, hd)
	local slen = math.sqrt(hd * hd + rise * rise)
	for k = 0, stripes - 1 do
		local x = c.X - W / 2 + (k + 0.5) * W / stripes
		for _, sg in { -1, 1 } do
			local cf = CFrame.new(x, H + rise / 2 + 0.2, c.Z + sg * hd / 2) * CFrame.Angles(sg * ang, 0, 0)
			B.part(m, Vector3.new(W / stripes, 0.25, slen), cf, k % 2 == 0 and "#c0392b" or "#f2ead6", M.Fabric)
		end
	end
	B.part(m, Vector3.new(W + 0.6, 0.35, 0.5), CFrame.new(c.X, H + rise + 0.35, c.Z), "#e9b949", M.Metal)
	-- franjas recortadas na beira (triângulos alternados)
	for _, sz in { -1, 1 } do
		for k = 0, 9 do
			local x = c.X - W / 2 + 0.7 + k * (W - 1.4) / 9
			B.part(m, Vector3.new(0.9, 0.9, 0.08), CFrame.new(x, H - 0.1, c.Z + sz * (D / 2 + 0.62)) * CFrame.Angles(0, 0, math.pi / 4), k % 2 == 0 and "#e9b949" or "#2e5b9e", M.Fabric)
		end
	end
	B.flag(m, c.X - W / 2, H + 0.6, c.Z - D / 2, 3, "#2e5b9e")
	-- mesa com feltro verde e as 16 cartas (2 × 8, algumas abertas)
	B.box(m, 8.6, 0.35, 3.8, c.X, 2.2, c.Z, "#6a4426", M.Wood)
	B.box(m, 8, 0.08, 3.2, c.X, 2.55, c.Z, "#2f6b3a", M.Fabric)
	for _, d in { { -3.9, -1.6 }, { 3.9, -1.6 }, { -3.9, 1.6 }, { 3.9, 1.6 } } do
		B.box(m, 0.35, 2.2, 0.35, c.X + d[1], 0, c.Z + d[2], "#4a2e18", M.Wood)
	end
	local open = { [2] = "#d04a3a", [5] = "#3d8ad9", [9] = "#d04a3a", [12] = "#3d8ad9", [14] = "#f2c94c" }
	for k = 0, 15 do
		local x = c.X - 3.15 + (k % 8) * 0.9
		local z = c.Z + (k < 8 and -0.55 or 0.55)
		local face = open[k + 1]
		B.part(m, Vector3.new(0.7, 0.05, 0.9), CFrame.new(x, 2.66, z), face and "#f6ecd2" or "#22407a", M.SmoothPlastic)
		if face then
			B.part(m, Vector3.new(0.3, 0.06, 0.3), CFrame.new(x, 2.69, z), face, M.SmoothPlastic)
		else
			B.part(m, Vector3.new(0.5, 0.06, 0.7), CFrame.new(x, 2.68, z), "#c9a64a", M.SmoothPlastic).Transparency = 0.6
		end
	end
	-- lampião no meio da mesa com luzinha
	B.cyl(m, 0.5, 0.2, c.X, 2.63, c.Z, "#3a3a3a", M.Metal)
	local glow = B.ball(m, 0.55, c.X, 3.15, c.Z, "#ffd27a", M.Neon)
	glow.Transparency = 0.2
	B.lit(glow)
	B.cyl(m, 0.7, 0.12, c.X, 3.5, c.Z, "#3a3a3a", M.Metal)
	-- dois oficiais, um de cada lado da mesa
	officer(m, CFrame.new(c.X - 1.5, 0.34, c.Z + 3.2) * CFrame.Angles(0, 0, 0), "#4a5a3a", "#3a4a2e", 0)
	officer(m, CFrame.new(c.X + 1.5, 0.34, c.Z - 3.2) * CFrame.Angles(0, math.pi, 0), "#2e4a7a", "#22365a", 2)
	-- caixotes com mapa enrolado e garrafa térmica
	B.box(m, 1.8, 1.4, 1.8, c.X + 6.2, 0.34, c.Z + 3.6, "#9a7444", M.WoodPlanks)
	B.box(m, 1.4, 1.1, 1.4, c.X + 6.3, 1.74, c.Z + 3.5, "#8a6438", M.WoodPlanks, 0.4)
	B.cylH(m, 0.4, 1.6, CFrame.new(c.X + 6.2, 3, c.Z + 3.5) * CFrame.Angles(0, 0.4, 0), "#e8dcc0", M.Fabric)
	B.cyl(m, 0.5, 1, c.X - 6.3, 0.34, c.Z + 4, "#5a6a4a", M.Metal)
	-- quadro-negro com o placar
	B.box(m, 3.2, 2.2, 0.2, c.X - 5.6, 1.2, c.Z - 4.4, "#26302a", M.Slate, -0.3)
	B.box(m, 3.5, 0.25, 0.3, c.X - 5.6, 1.1, c.Z - 4.4, "#7a5430", M.Wood, -0.3)
	for _, dx in { -1.3, 1.3 } do
		B.part(m, Vector3.new(0.2, 3.6, 0.2), CFrame.new(c.X - 5.6 + dx * math.cos(0.3), 1.8, c.Z - 4.4 - dx * math.sin(0.3)), "#7a5430", M.Wood)
	end
	for k = 0, 2 do
		B.part(m, Vector3.new(0.5, 0.5, 0.05), CFrame.new(c.X - 6.4 + k * 0.75, 2.6, c.Z - 4.15) * CFrame.Angles(0, -0.3, 0), "#f2c94c", M.Neon).Transparency = 0.3
	end
	-- cachorrinho dormindo perto da mesa (respira)
	local dog = B.part(m, Vector3.new(1.4, 0.8, 0.9), CFrame.new(c.X + 4.8, 0.75, c.Z - 0.4), "#c8924a", M.SmoothPlastic, Enum.PartType.Ball)
	Anim.add(dog, function(t)
		local s = 1 + math.sin(t * 2.2) * 0.04
		return CFrame.new(c.X + 4.8, 0.75 * s, c.Z - 0.4)
	end)
	B.ball(m, 0.7, c.X + 4.1, 0.65, c.Z - 0.4, "#c8924a", M.SmoothPlastic)
	B.part(m, Vector3.new(0.25, 0.4, 0.15), CFrame.new(c.X + 4.0, 0.95, c.Z - 0.65) * CFrame.Angles(0, 0, 0.5), "#8a5a2a", M.SmoothPlastic)
	-- botão flutuante
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(c.X, 13, c.Z), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "MemoSign"
	bb.Size = UDim2.fromOffset(136, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#2e4a8a")
	btn.Text = "🃏 Memória"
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

-- monta na sua base quando o QG chega ao nível da Memória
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
