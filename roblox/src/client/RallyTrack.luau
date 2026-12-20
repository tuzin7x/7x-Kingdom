-- 7x Kingdom — Autódromo do Rali (3D): fora da muralha, a leste do estádio, uma pista oval de terra com zebras,
-- linha de chegada quadriculada embaixo de um pórtico, dois carros de 1907 dando voltas (capotas abertas, rodas
-- de raio altas, pilotos de óculos), arquibancada de madeira com torcida, boxe com pneus e galões, fiscal agitando
-- a bandeira quadriculada e a placa com a rota Pequim–Paris. Tocar abre o Rali. Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(346, 0, 126) -- centro do oval
P.HALF = 30 -- meio comprimento das retas (ao longo de Z)
P.R = 22 -- raio das curvas (eixo da pista)
P.onTap = nil :: (() -> ())?
local model: Model? = nil
local M = Enum.Material
local W = 7 -- largura da pista
local SKIN = "#f0c29c"

-- rosto simples na cabeça de centro hc (frente para -Z de hc), em proporção ao diâmetro d: olhos escuros,
-- nariz e (se pedir) queixo; devolve as peças para animar junto com a cabeça
local function face(m: Instance, hc: CFrame, d: number, chin: boolean?): { BasePart }
	local out: { BasePart } = {}
	for _, sx in { -1, 1 } do
		table.insert(out, B.part(m, Vector3.new(0.13, 0.13, 0.13) * d, hc * CFrame.new(sx * 0.18 * d, 0.05 * d, -0.45 * d), "#231f1c", M.SmoothPlastic, Enum.PartType.Ball))
	end
	table.insert(out, B.part(m, Vector3.new(0.16, 0.23, 0.18) * d, hc * CFrame.new(0, -0.12 * d, -0.5 * d), SKIN, M.SmoothPlastic))
	if chin then
		table.insert(out, B.part(m, Vector3.new(0.64, 0.41, 0.59) * d, hc * CFrame.new(0, -0.3 * d, -0.16 * d), SKIN, M.SmoothPlastic))
	end
	return out
end

-- figura em pé (frente para -Z de cf, pés em cf): pernas, tronco, braços, pescoço e cabeça com rosto em proporção
-- de adulto (o braço direito só se pedir); devolve o centro da cabeça e as peças da cabeça (chapéus e animação)
local function person(m: Instance, cf: CFrame, shirt: string, pants: string, right: boolean?): (CFrame, { BasePart })
	for _, sx in { -1, 1 } do
		B.part(m, Vector3.new(0.26, 0.24, 0.38), cf * CFrame.new(sx * 0.15, 0.12, -0.04), "#2a2018", M.SmoothPlastic)
		B.part(m, Vector3.new(0.25, 0.78, 0.27), cf * CFrame.new(sx * 0.15, 0.63, 0), pants, M.Fabric)
	end
	B.part(m, Vector3.new(0.62, 0.84, 0.4), cf * CFrame.new(0, 1.44, 0), shirt, M.Fabric)
	for _, sx in (if right then { -1, 1 } else { -1 }) do
		B.part(m, Vector3.new(0.17, 0.72, 0.2), cf * CFrame.new(sx * 0.41, 1.44, 0) * CFrame.Angles(0, 0, sx * 0.06), shirt, M.Fabric)
		B.part(m, Vector3.new(0.14, 0.14, 0.14), cf * CFrame.new(sx * 0.43, 1.04, 0), SKIN, M.SmoothPlastic, Enum.PartType.Ball)
	end
	B.part(m, Vector3.new(0.15, 0.12, 0.15), cf * CFrame.new(0, 1.91, 0), SKIN, M.SmoothPlastic)
	local hc = cf * CFrame.new(0, 2.14, 0)
	local hp: { BasePart } = { B.part(m, Vector3.new(0.42, 0.42, 0.42), hc, SKIN, M.SmoothPlastic, Enum.PartType.Ball) }
	for _, pt in face(m, hc, 0.42, true) do
		table.insert(hp, pt)
	end
	return hc, hp
end

-- ponto do eixo da pista (u de 0 a 1 dá uma volta), raio r a partir do centro das curvas
local function oval(u: number, r: number): Vector3
	local L = 2 * P.HALF
	local arc = math.pi * r
	local total = 2 * L + 2 * arc
	local d = (u % 1) * total
	local c = P.POS
	if d < L then -- reta leste, indo para -Z
		return c + Vector3.new(r, 0, P.HALF - d)
	end
	d -= L
	if d < arc then -- curva norte
		local a = d / r
		return c + Vector3.new(math.cos(a) * r, 0, -P.HALF - math.sin(a) * r)
	end
	d -= arc
	if d < L then -- reta oeste, indo para +Z
		return c + Vector3.new(-r, 0, -P.HALF + d)
	end
	d -= L
	local a = d / r
	return c + Vector3.new(-math.cos(a) * r, 0, P.HALF + math.sin(a) * r)
end

-- carro de 1907 (frente para -Z): chassi comprido, capô com radiador de latão, dois bancos, pneus de reserva
local function car(parent: Instance, body: string, trim: string): Model
	local m = Instance.new("Model")
	m.Name = "CarroRali"
	B.root(m)
	local MT = M.Metal
	B.box(m, 1.9, 0.35, 5.6, 0, 0.9, 0, "#2a2420", MT) -- longarinas
	B.box(m, 1.7, 0.9, 2.2, 0, 1.15, -1.6, body, MT) -- capô
	B.part(m, Vector3.new(1.75, 0.3, 2.2), CFrame.new(0, 2.05, -1.6) * CFrame.Angles(0, 0, math.pi / 2), body, MT, Enum.PartType.Cylinder) -- capô arredondado
	B.box(m, 1.5, 1.3, 0.22, 0, 0.95, -2.78, "#c9a23e", MT) -- radiador de latão
	B.box(m, 1.2, 1.0, 0.06, 0, 1.1, -2.9, "#3a3020", M.DiamondPlate)
	B.box(m, 1.9, 0.75, 2.6, 0, 1.15, 0.9, body, MT) -- carroceria dos bancos
	B.box(m, 1.95, 0.1, 2.7, 0, 1.9, 0.9, trim, MT) -- friso
	for _, z in { 0.2, 1.5 } do
		B.box(m, 1.6, 0.7, 0.3, 0, 1.9, z + 0.4, "#5a2a1a", M.Leather) -- encosto
	end
	-- para-lamas sobre as rodas
	for _, w in { { 1.05, -1.7 }, { -1.05, -1.7 }, { 1.05, 1.5 }, { -1.05, 1.5 } } do
		B.box(m, 0.55, 0.1, 1.9, w[1], 2.0, w[2], "#1e1a18", MT)
		local cf = CFrame.new(w[1] * 1.05, 1.0, w[2])
		B.cylH(m, 2.0, 0.3, cf, "#1b1b1b", M.Rubber) -- pneu fino e alto
		B.cylH(m, 1.5, 0.32, cf, "#d8c8a0", M.Wood) -- roda de raios de madeira
		B.cylH(m, 0.45, 0.36, cf, "#c9a23e", MT) -- cubo de latão
		for k = 0, 3 do
			B.part(m, Vector3.new(0.34, 1.45, 0.12), cf * CFrame.Angles(k * math.pi / 4, 0, 0), "#8a6a3a", M.Wood).CastShadow = false
		end
	end
	-- estribos, faróis de latão e pneus de reserva na traseira
	for _, x in { -1.15, 1.15 } do
		B.box(m, 0.35, 0.08, 1.4, x, 1.0, -0.1, "#3a3028", M.Wood)
		B.part(m, Vector3.new(0.45, 0.45, 0.45), CFrame.new(x * 0.6, 1.95, -2.85), "#ffe7a0", M.Glass, Enum.PartType.Ball).CastShadow = false
	end
	for k = 0, 1 do
		B.part(m, Vector3.new(0.28, 1.8, 1.8), CFrame.new(0, 1.55, 2.4 + k * 0.3) * CFrame.Angles(0, math.pi / 2, 0), "#1b1b1b", M.Rubber, Enum.PartType.Cylinder)
	end
	-- volante e os dois pilotos (macacão, boné de couro e óculos)
	B.part(m, Vector3.new(0.08, 0.7, 0.7), CFrame.new(0.4, 2.45, -0.15) * CFrame.Angles(math.rad(-40), 0, 0) * CFrame.Angles(0, math.pi / 2, 0), "#2a2420", M.Wood, Enum.PartType.Cylinder)
	for i, x in { 0.4, -0.45 } do
		local z = i == 1 and 0.35 or 0.4
		-- piloto em proporção de adulto: tronco, pescoço, cabeça com rosto, boné de couro e óculos na testa
		B.box(m, 0.66, 0.95, 0.42, x, 1.85, z, i == 1 and "#d8cfb8" or "#6a5a44", M.Fabric)
		B.box(m, 0.16, 0.12, 0.16, x, 2.8, z, SKIN, M.SmoothPlastic)
		local hc = CFrame.new(x, 3.1, z)
		B.part(m, Vector3.new(0.42, 0.42, 0.42), hc, SKIN, M.SmoothPlastic, Enum.PartType.Ball)
		face(m, hc, 0.42, true)
		B.part(m, Vector3.new(0.46, 0.24, 0.46), hc * CFrame.new(0, 0.12, 0.01), "#4a3020", M.Leather, Enum.PartType.Ball)
		for _, gx in { -0.08, 0.08 } do
			B.part(m, Vector3.new(0.11, 0.11, 0.05), hc * CFrame.new(gx, 0.13, -0.24), "#9ad0ff", M.Glass, Enum.PartType.Ball).CastShadow = false
		end
		B.part(m, Vector3.new(0.44, 0.04, 0.04), hc * CFrame.new(0, 0.13, -0.21), "#3a2a1a", M.Leather).CastShadow = false
		-- cachecol voando para trás
		B.box(m, 0.14, 0.07, 0.8, x + 0.12, 2.72, z + 0.45, i == 1 and "#e0392b" or "#f2efe6", M.Fabric).CastShadow = false
	end
	m.Parent = parent
	return m
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "AutodromoRali"
	m:SetAttribute("Tap", "rally")
	local c = P.POS
	-- gramado do miolo e pista de terra (segmentos curtos acompanhando o oval)
	B.part(m, Vector3.new(2 * P.R - W, 0.24, 2 * P.HALF), CFrame.new(c + Vector3.new(0, 0.12, 0)), "#6f9a48", M.Grass)
	for _, z in { -P.HALF, P.HALF } do
		B.part(m, Vector3.new(0.24, 2 * P.R - W, 2 * P.R - W), CFrame.new(c + Vector3.new(0, 0.12, z)) * CFrame.Angles(0, 0, math.pi / 2), "#6f9a48", M.Grass, Enum.PartType.Cylinder)
	end
	local N = 56
	for k = 0, N - 1 do
		local a, b = oval(k / N, P.R), oval((k + 1) / N, P.R)
		local mid = (a + b) / 2
		local len = (b - a).Magnitude + 0.9
		B.part(m, Vector3.new(W, 0.3, len), CFrame.lookAt(mid + Vector3.new(0, 0.15, 0), b + Vector3.new(0, 0.15, 0)), k % 2 == 0 and "#a5835a" or "#9c7b52", M.Ground)
		-- zebras vermelhas e brancas na beirada de dentro e muretas de pneus por fora
		local ia, ib = oval(k / N, P.R - W / 2 - 0.4), oval((k + 1) / N, P.R - W / 2 - 0.4)
		B.part(m, Vector3.new(0.8, 0.36, (ib - ia).Magnitude + 0.1), CFrame.lookAt((ia + ib) / 2 + Vector3.new(0, 0.18, 0), ib + Vector3.new(0, 0.18, 0)), k % 2 == 0 and "#d9342b" or "#f4f1e8", M.SmoothPlastic).CastShadow = false
		if k % 2 == 0 then
			local o = oval((k + 0.5) / N, P.R + W / 2 + 0.8)
			B.part(m, Vector3.new(0.5, 1.2, 1.2), CFrame.new(o + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), "#1e1e1e", M.Rubber, Enum.PartType.Cylinder)
			B.part(m, Vector3.new(0.5, 1.2, 1.2), CFrame.new(o + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, 0, math.pi / 2), (k // 2) % 2 == 0 and "#e0392b" or "#f4f1e8", M.Rubber, Enum.PartType.Cylinder).CastShadow = false
		end
	end
	-- linha de chegada quadriculada na reta leste e o pórtico
	local fx = c.X + P.R
	for i = 0, 6 do
		for j = 0, 1 do
			B.part(m, Vector3.new(1, 0.32, 0.9), CFrame.new(fx - W / 2 + 0.5 + i, 0.17, c.Z + j * 0.9), (i + j) % 2 == 0 and "#111111" or "#f4f4f4", M.SmoothPlastic).CastShadow = false
		end
	end
	for _, sx in { -1, 1 } do
		B.box(m, 0.6, 7.5, 0.6, fx + sx * (W / 2 + 0.9), 0, c.Z + 0.45, "#6e4a28", M.Wood)
		B.part(m, Vector3.new(0.9, 0.9, 0.9), CFrame.new(fx + sx * (W / 2 + 0.9), 7.9, c.Z + 0.45), "#e9b949", M.Metal, Enum.PartType.Ball)
	end
	local beam = B.box(m, W + 2.4, 1.6, 0.4, fx, 6.2, c.Z + 0.45, "#f4f1e8", M.SmoothPlastic)
	for i = 0, 9 do
		for j = 0, 1 do
			B.part(m, Vector3.new((W + 2.4) / 10, 0.8, 0.44), CFrame.new(fx - (W + 2.4) / 2 + (i + 0.5) * (W + 2.4) / 10, 6.6 + j * 0.8, c.Z + 0.45), (i + j) % 2 == 0 and "#111111" or "#f4f4f4", M.SmoothPlastic).CastShadow = false
		end
	end
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(400, 80)
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Font = Enum.Font.Oswald
	tl.TextScaled = true
	tl.TextColor3 = Color3.fromHex("#b8442a")
	tl.Text = "RALI PEQUIM–PARIS 1907"
	tl.Parent = sg
	sg.Parent = beam
	-- bandeirinhas penduradas no pórtico
	for i = 0, 7 do
		local p = B.part(m, Vector3.new(0.08, 0.7, 0.6), CFrame.new(fx - W / 2 - 0.4 + i * (W + 0.8) / 7, 5.6, c.Z + 0.45) * CFrame.Angles(0, math.pi / 2, 0), ({ "#e0392b", "#f2c230", "#2f78a8", "#3f8a4a" })[i % 4 + 1], M.Fabric)
		p.CastShadow = false
		Anim.add(p, function(t)
			return CFrame.new(fx - W / 2 - 0.4 + i * (W + 0.8) / 7, 5.6, c.Z + 0.45) * CFrame.Angles(math.sin(t * 3 + i) * 0.25, math.pi / 2, 0)
		end)
	end
	-- arquibancada de madeira do lado de fora da reta leste, com a torcida
	local gx = c.X + P.R + W / 2 + 4.5
	for row = 0, 3 do
		B.box(m, 2, 0.6 + row * 1.1, 26, gx + row * 2, 0, c.Z, row % 2 == 0 and "#8a6a42" or "#7a5a36", M.WoodPlanks)
	end
	B.box(m, 0.4, 7, 0.4, gx + 7.5, 0, c.Z - 13, "#6e4a28", M.Wood)
	B.box(m, 0.4, 7, 0.4, gx + 7.5, 0, c.Z + 13, "#6e4a28", M.Wood)
	local roofP = B.box(m, 9.5, 0.3, 27, gx + 3, 7, c.Z, "#e8e2d0", M.Fabric)
	roofP.CFrame *= CFrame.Angles(0, 0, math.rad(-8))
	for k = 0, 8 do
		local stripe = B.box(m, 9.6, 0.32, 1.5, gx + 3, 7.02, c.Z - 12 + k * 3, k % 2 == 0 and "#c0392b" or "#e8e2d0", M.Fabric)
		stripe.CFrame *= CFrame.Angles(0, 0, math.rad(-8))
	end
	local cols = { "#e0392b", "#2f78a8", "#f2c230", "#3f8a4a", "#8a4ab8", "#e07a2a", "#f4f1e8" }
	local HAIR = { "#2a1e16", "#5a3a22", "#c9a25a", "#1a1a1a", "#7a4a2a" }
	local fans = 0
	for row = 0, 3 do
		for k = 0, 10 do
			if (row * 7 + k * 3) % 4 ~= 0 then
				fans += 1
				local p = Vector3.new(gx + row * 2, 0.6 + row * 1.1, c.Z - 11 + k * 2.2 + (row % 2) * 0.6)
				-- torcedor sentado em proporção de adulto, olhando para a pista (-X): tronco, cabeça com rosto e cabelo
				local body = B.part(m, Vector3.new(0.62, 1.05, 0.5), CFrame.new(p + Vector3.new(0, 0.525, 0)), cols[(k + row) % #cols + 1], M.Fabric)
				local hc = CFrame.new(p + Vector3.new(0, 1.27, 0)) * CFrame.Angles(0, math.pi / 2, 0)
				local hp: { BasePart } = { B.part(m, Vector3.new(0.38, 0.38, 0.38), hc, SKIN, M.SmoothPlastic, Enum.PartType.Ball) }
				table.insert(hp, B.part(m, Vector3.new(0.41, 0.2, 0.41), hc * CFrame.new(0, 0.11, 0.02), HAIR[fans % #HAIR + 1], M.SmoothPlastic, Enum.PartType.Ball))
				for _, pt in face(m, hc, 0.38) do
					table.insert(hp, pt)
				end
				-- uma parte da torcida pula
				if fans % 3 == 0 then
					local ph = fans * 0.7
					Anim.add(body, function(t)
						return CFrame.new(p + Vector3.new(0, 0.525 + math.max(0, math.sin(t * 5 + ph)) * 0.4, 0))
					end)
					for _, pt in hp do
						local cf0 = pt.CFrame
						Anim.add(pt, function(t)
							return CFrame.new(0, math.max(0, math.sin(t * 5 + ph)) * 0.4, 0) * cf0
						end)
					end
				end
			end
		end
	end
	-- fiscal de prova agitando a bandeira quadriculada ao lado da linha
	local mx, mz = fx - W / 2 - 1.6, c.Z - 1.5
	-- de frente para a pista (+X), com o braço direito erguido segurando a bandeira
	local mcf = CFrame.new(mx, 0.3, mz) * CFrame.Angles(0, -math.pi / 2, 0)
	local mhc = person(m, mcf, "#f2efe6", "#2a2a32")
	B.part(m, Vector3.new(0.17, 0.64, 0.2), CFrame.new(mx + 0.07, 2.4, mz + 0.45) * CFrame.Angles(0, 0, -0.2), "#f2efe6", M.Fabric)
	B.part(m, Vector3.new(0.14, 0.14, 0.14), CFrame.new(mx + 0.15, 2.72, mz + 0.48), SKIN, M.SmoothPlastic, Enum.PartType.Ball)
	B.part(m, Vector3.new(0.12, 0.44, 0.44), mhc * CFrame.new(0, 0.17, 0) * CFrame.Angles(0, 0, math.pi / 2), "#2a2420", M.Fabric, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.3, 0.04, 0.16), mhc * CFrame.new(0, 0.12, -0.24) * CFrame.Angles(0.25, 0, 0), "#1a1614", M.SmoothPlastic)
	local hand = CFrame.new(mx + 0.15, 2.72, mz + 0.48)
	local pole = B.part(m, Vector3.new(0.08, 2.2, 0.08), hand * CFrame.new(0, 1.1, 0), "#6e4a28", M.Wood)
	local cloth = Instance.new("Model")
	cloth.Name = "Quadriculada"
	local tiles = {}
	for i = 0, 3 do
		for j = 0, 2 do
			table.insert(tiles, { B.part(cloth, Vector3.new(0.05, 0.35, 0.35), CFrame.new(), (i + j) % 2 == 0 and "#111111" or "#f4f4f4", M.Fabric), i, j })
		end
	end
	cloth.Parent = m
	local function wave(t: number): CFrame
		return hand * CFrame.Angles(math.sin(t * 6) * 0.6, 0, 0)
	end
	Anim.add(pole, function(t)
		return wave(t) * CFrame.new(0, 1.1, 0)
	end)
	for _, tt in tiles do
		local part, i, j = tt[1], tt[2], tt[3]
		part.CastShadow = false
		Anim.add(part, function(t)
			return wave(t) * CFrame.new(0, 2.0 - j * 0.35, -0.2 - i * 0.35) * CFrame.Angles(math.sin(t * 8 + i) * 0.2, 0, 0)
		end)
	end
	-- boxe no miolo: galpão de madeira com telhado vermelho, pneus empilhados, galões e um mecânico
	local bx, bz = c.X - 4, c.Z - 14
	B.box(m, 8, 3.6, 6, bx, 0.2, bz, "#b08a5a", M.WoodPlanks)
	B.gable(m, 8.8, 6.8, bx, 3.8, bz, "#b8442a", M.Slate)
	B.box(m, 4.2, 2.8, 0.2, bx + 0.5, 0.2, bz + 3.05, "#3a2a1e", M.Wood) -- porta aberta (escuro)
	for k = 0, 2 do
		for h = 0, 2 - k % 2 do
			B.part(m, Vector3.new(0.45, 1.3, 1.3), CFrame.new(bx + 5, 0.45 + h * 0.48, bz - 2 + k * 1.5) * CFrame.Angles(0, 0, math.pi / 2), "#1b1b1b", M.Rubber, Enum.PartType.Cylinder)
		end
	end
	for k = 0, 3 do
		B.cyl(m, 0.9, 1.3, bx - 5 + (k % 2) * 1, 0.2, bz - 1.5 + k * 0.9, k % 2 == 0 and "#c0392b" or "#3f6a3a", M.Metal)
	end
	local mech = Vector3.new(bx + 2.5, 0.2, bz + 4.4)
	-- mecânico de macacão (de frente para a pista, +Z) olhando para os lados
	local kcf = CFrame.new(mech) * CFrame.Angles(0, math.pi, 0)
	local khc, khp = person(m, kcf, "#3d5a80", "#3d5a80", true)
	table.insert(khp, B.part(m, Vector3.new(0.46, 0.2, 0.46), khc * CFrame.new(0, 0.12, 0.02), "#3d5a80", M.Fabric, Enum.PartType.Ball))
	table.insert(khp, B.part(m, Vector3.new(0.3, 0.04, 0.16), khc * CFrame.new(0, 0.1, -0.24) * CFrame.Angles(0.25, 0, 0), "#2a3a50", M.Fabric))
	for _, pt in khp do
		local off = khc:ToObjectSpace(pt.CFrame)
		Anim.add(pt, function(t)
			return khc * CFrame.Angles(0, math.sin(t * 0.8) * 0.8, 0) * off
		end)
	end
	local wrench = B.part(m, Vector3.new(0.12, 0.8, 0.12), CFrame.new(mech + Vector3.new(0.5, 1.0, 0)), "#a8a8a8", M.Metal)
	Anim.add(wrench, function(t)
		return CFrame.new(mech + Vector3.new(0.5, 1.0, 0)) * CFrame.Angles(0, 0, math.sin(t * 4) * 0.5)
	end)
	-- placa da rota: poste com setas para Pequim e Paris
	local px, pz = c.X - 6, c.Z + 14
	B.box(m, 0.4, 5, 0.4, px, 0.2, pz, "#6e4a28", M.Wood)
	for i, a in { 0.3, -0.25, 0.1 } do
		local arrow = B.box(m, 3.6, 0.7, 0.18, px + 1.2, 1.8 + i * 0.95, pz, ({ "#e9b949", "#c0392b", "#2f78a8" })[i], M.Wood)
		arrow.CFrame = CFrame.new(px, 2.15 + i * 0.95, pz) * CFrame.Angles(0, a + (i == 2 and math.pi or 0), 0) * CFrame.new(1.6, 0, 0)
	end
	-- os dois carros dando voltas (um mais rápido)
	local pts = {}
	for k = 0, 47 do
		table.insert(pts, oval(k / 48, P.R))
	end
	local lane2 = {}
	for k = 0, 47 do
		table.insert(lane2, oval(k / 48, P.R + 1.6))
	end
	local red = car(m, "#c0392b", "#e9b949")
	Anim.path(red, pts, 15, 0.3, 0)
	local green = car(m, "#2f5a3a", "#d8c8a0")
	Anim.path(green, lane2, 13.5, 0.3, 24)
	-- botão flutuante
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(fx, 11, c.Z), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "RallySign"
	bb.Size = UDim2.fromOffset(112, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 280
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#b8442a")
	btn.Text = "🏁 Rali"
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

-- monta uma vez (visitando outra base, some)
function P.update(parent: Instance?)
	if parent and not model then
		model = build(parent)
	elseif not parent and model then
		model:Destroy()
		model = nil
	end
end

return P
