-- 7x Kingdom — Banca da Estação (3D) da Caça ao Espião: ao lado da estação de trem, uma coluna de cartazes,
-- uma banca de jornal com toldo listrado, um sujeito de sobretudo e chapéu que espia por cima do jornal,
-- um detetive de lupa rondando a coluna e um pombo bicando o chão. Tocar abre a Caça ao Espião. Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(129, 0, 213)
P.HQ = 5
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local GREEN = "#2f5a3a"
local GREEN_DK = "#1f3d28"
local GOLD = "#e9b949"
local SKIN = "#e0b48a"

-- rosto simples na cabeça de centro hc (frente para -Z de hc), em proporção ao diâmetro d: olhos escuros,
-- nariz e queixo; devolve as peças para animar junto com a cabeça
local function face(m: Instance, hc: CFrame, d: number, skin: string, eyes: boolean?): { BasePart }
	local out: { BasePart } = {}
	if eyes ~= false then
		for _, sx in { -1, 1 } do
			table.insert(out, B.part(m, Vector3.new(0.13, 0.13, 0.13) * d, hc * CFrame.new(sx * 0.18 * d, 0.05 * d, -0.45 * d), "#231f1c", M.SmoothPlastic, Enum.PartType.Ball))
		end
	end
	table.insert(out, B.part(m, Vector3.new(0.16, 0.23, 0.18) * d, hc * CFrame.new(0, -0.12 * d, -0.5 * d), skin, M.SmoothPlastic))
	table.insert(out, B.part(m, Vector3.new(0.64, 0.41, 0.59) * d, hc * CFrame.new(0, -0.3 * d, -0.16 * d), skin, M.SmoothPlastic))
	return out
end

-- coluna de cartazes redonda (verde-escura, cúpula e ponteira dourada) com cartazes coloridos em volta
local function column(m: Instance, x: number, z: number)
	B.cyl(m, 3.2, 0.5, x, 0.3, z, GREEN_DK, M.Metal)
	B.cyl(m, 2.6, 5.2, x, 0.8, z, GREEN, M.Metal)
	B.cyl(m, 3.0, 0.35, x, 6.0, z, GREEN_DK, M.Metal)
	local dome = B.ball(m, 2.8, x, 6.35, z, GREEN, M.Metal)
	dome.Size = Vector3.new(2.8, 1.6, 2.8)
	B.ball(m, 0.5, x, 7.3, z, GOLD, M.Metal)
	local posters = { "#c8322b", "#f2c94c", "#2f62b8", "#f2efe6", "#e07a2a", "#6a3a8a", "#3a8a5a", "#f2efe6" }
	for k, col in posters do
		local a = (k - 1) / #posters * math.pi * 2
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, a, 0)
		local p = B.part(m, Vector3.new(0.9, 2.2 + (k % 3) * 0.4, 0.06), cf * CFrame.new(0, 2.2 + (k % 2) * 1.3 + 1.1, -1.32), col, M.SmoothPlastic)
		p.CastShadow = false
		-- faixa de título no cartaz
		local t = B.part(m, Vector3.new(0.7, 0.18, 0.04), cf * CFrame.new(0, 2.2 + (k % 2) * 1.3 + 1.9, -1.36), col == "#f2efe6" and "#1f1d1a" or "#f6f1dc", M.SmoothPlastic)
		t.CastShadow = false
	end
end

-- banca de jornal: caixa verde com balcão aberto, toldo listrado, pilhas de jornais e revistas, jornaleiro
local function kiosk(m: Instance, x: number, z: number)
	B.box(m, 5.2, 0.3, 3.4, x, 0.3, z, "#5a4a3a", M.Wood)
	-- fundo e laterais
	B.box(m, 5.2, 4.2, 0.3, x, 0.6, z - 1.55, GREEN, M.Wood)
	for _, sx in { -1, 1 } do
		B.box(m, 0.3, 4.2, 3.4, x + sx * 2.45, 0.6, z, GREEN, M.Wood)
	end
	-- balcão da frente (meia altura) e teto
	B.box(m, 5.2, 1.6, 0.3, x, 0.6, z + 1.55, GREEN, M.Wood)
	B.box(m, 5.6, 0.12, 0.6, x, 2.2, z + 1.75, "#c9a46a", M.Wood)
	B.box(m, 5.8, 0.35, 3.8, x, 4.8, z, GREEN_DK, M.Wood)
	B.box(m, 4.4, 0.6, 0.12, x, 4.1, z + 1.74, "#f6f1dc", M.SmoothPlastic).CastShadow = false
	for i = 0, 4 do
		local l = B.box(m, 0.55, 0.36, 0.06, x - 1.6 + i * 0.8, 4.22, z + 1.82, "#1f3d28", M.SmoothPlastic)
		l.CastShadow = false
	end
	-- toldo listrado inclinado
	for i = 0, 7 do
		local st = B.part(m, Vector3.new(5.8 / 8, 0.12, 1.8), CFrame.new(x - 2.9 + (i + 0.5) * 5.8 / 8, 4.4, z + 2.55) * CFrame.Angles(math.rad(-22), 0, 0), i % 2 == 0 and "#c8322b" or "#f2efe6", M.Fabric)
		st.CastShadow = i % 2 == 0
	end
	-- pilhas de jornal no balcão e revistas na parede
	for k, dx in { -1.7, -0.6, 0.6, 1.7 } do
		local h = 0.25 + (k % 3) * 0.12
		B.box(m, 0.9, h, 0.6, x + dx, 2.32, z + 1.75, "#f2efe6", M.SmoothPlastic)
		B.box(m, 0.92, 0.05, 0.62, x + dx, 2.32 + h, z + 1.75, "#8a8a8a", M.SmoothPlastic).CastShadow = false
	end
	local mags = { "#c8322b", "#2f62b8", "#f2c94c", "#3a8a5a", "#e07a2a", "#6a3a8a" }
	for k, col in mags do
		local r, c = (k - 1) // 3, (k - 1) % 3
		local p = B.box(m, 0.7, 0.9, 0.06, x - 1.4 + c * 1.4, 2.6 + r * 1.0, z - 1.35, col, M.SmoothPlastic)
		p.CastShadow = false
	end
	-- jornaleiro atrás do balcão (boina, bigode) balançando de leve; proporção de adulto, rosto para +Z
	local jx, jz = x + 0.6, z + 0.4
	local hc = CFrame.new(jx, 3.88, jz) * CFrame.Angles(0, math.pi, 0)
	local pts: { BasePart } = {
		B.box(m, 1.05, 1.6, 0.62, jx, 1.9, jz, "#6a4a3a", M.Fabric),
		B.box(m, 0.26, 1.0, 0.28, jx - 0.66, 2.45, jz, "#6a4a3a", M.Fabric),
		B.box(m, 0.26, 1.0, 0.28, jx + 0.66, 2.45, jz, "#6a4a3a", M.Fabric),
		B.box(m, 0.2, 0.16, 0.2, jx, 3.48, jz, SKIN, M.SmoothPlastic), -- pescoço
		B.ball(m, 0.6, jx, 3.88, jz, SKIN, M.SmoothPlastic),
		B.part(m, Vector3.new(0.68, 0.22, 0.68), CFrame.new(jx, 4.14, jz - 0.05), "#7a1f2e", M.Fabric, Enum.PartType.Ball), -- boina
		B.box(m, 0.26, 0.06, 0.07, jx, 3.7, jz + 0.3, "#3a2414", M.SmoothPlastic), -- bigode
	}
	for _, pt in face(m, hc, 0.6, SKIN) do
		table.insert(pts, pt)
	end
	for _, pt in pts do
		Anim.rock(pt, CFrame.new(jx, 1.9, jz), 0.05, 0.7)
	end
end

-- o "espião" sentado no banco, de sobretudo e chapéu, com o jornal que baixa de vez em quando para espiar
local function spy(m: Instance, x: number, z: number)
	-- banco de praça virado para +Z
	B.box(m, 3.6, 0.25, 1.1, x, 1.0, z, "#7a5430", M.Wood)
	B.box(m, 3.6, 1.0, 0.2, x, 1.3, z - 0.55, "#7a5430", M.Wood)
	for _, sx in { -1.6, 1.6 } do
		B.box(m, 0.2, 1.0, 1.0, x + sx, 0, z, "#2a2a2a", M.Metal)
	end
	local sx = x - 0.6
	-- pernas e sapatos
	for _, dx in { -0.3, 0.3 } do
		B.box(m, 0.42, 0.42, 1.2, sx + dx, 1.25, z + 0.2, "#3a3a42", M.Fabric)
		B.box(m, 0.42, 1.2, 0.42, sx + dx, 0.15, z + 0.75, "#3a3a42", M.Fabric)
		B.box(m, 0.5, 0.25, 0.7, sx + dx, 0, z + 0.9, "#1e1a16", M.SmoothPlastic)
	end
	-- sobretudo bege com cinto e gola levantada (proporção de adulto)
	B.box(m, 1.15, 1.75, 0.75, sx, 1.25, z - 0.1, "#b8935a", M.Fabric)
	B.box(m, 1.2, 0.18, 0.8, sx, 1.9, z - 0.1, "#7a5a32", M.Fabric)
	B.box(m, 1.2, 0.35, 0.8, sx, 2.95, z - 0.1, "#a8834a", M.Fabric)
	-- cabeça com rosto (para +Z), óculos escuros e chapéu de aba
	local hp = CFrame.new(sx, 3.57, z - 0.1)
	local headParts: { BasePart } = {
		B.ball(m, 0.64, sx, 3.57, z - 0.1, SKIN, M.SmoothPlastic),
		B.box(m, 0.44, 0.1, 0.06, sx, 3.55, z + 0.18, "#141414", M.Glass),
		B.part(m, Vector3.new(0.45, 0.6, 0.6), CFrame.new(sx, 3.98, z - 0.1) * CFrame.Angles(0, 0, math.pi / 2), "#2a2420", M.Fabric, Enum.PartType.Cylinder),
		B.part(m, Vector3.new(0.07, 1.05, 1.05), CFrame.new(sx, 3.78, z - 0.1) * CFrame.Angles(0, 0, math.pi / 2), "#2a2420", M.Fabric, Enum.PartType.Cylinder),
		B.part(m, Vector3.new(0.11, 0.62, 0.62), CFrame.new(sx, 3.84, z - 0.1) * CFrame.Angles(0, 0, math.pi / 2), "#7a1f2e", M.Fabric, Enum.PartType.Cylinder),
	}
	for _, pt in face(m, hp * CFrame.Angles(0, math.pi, 0), 0.64, SKIN, false) do
		table.insert(headParts, pt)
	end
	-- a cabeça vira devagar para os lados (desconfiado)
	for _, pt in headParts do
		local off = hp:ToObjectSpace(pt.CFrame)
		Anim.add(pt, function(t: number)
			return hp * CFrame.Angles(0, math.sin(t * 0.6) * 0.5, 0) * off
		end)
	end
	-- braços e jornal aberto na frente do rosto; a cada ciclo ele baixa o jornal e espia
	local paperBase = CFrame.new(sx, 3.45, z + 0.6)
	local parts = {
		B.part(m, Vector3.new(0.85, 1.1, 0.05), paperBase * CFrame.new(-0.42, 0, 0) * CFrame.Angles(0, 0.18, 0), "#f2efe6", M.SmoothPlastic),
		B.part(m, Vector3.new(0.85, 1.1, 0.05), paperBase * CFrame.new(0.42, 0, 0) * CFrame.Angles(0, -0.18, 0), "#f2efe6", M.SmoothPlastic),
		B.part(m, Vector3.new(0.56, 0.16, 0.06), paperBase * CFrame.new(-0.42, 0.36, 0.03) * CFrame.Angles(0, 0.18, 0), "#1f1d1a", M.SmoothPlastic),
		B.part(m, Vector3.new(0.5, 0.35, 0.06), paperBase * CFrame.new(0.42, 0.07, 0.03) * CFrame.Angles(0, -0.18, 0), "#8a8a8a", M.SmoothPlastic),
		B.part(m, Vector3.new(0.28, 0.28, 0.9), paperBase * CFrame.new(-0.62, -0.5, -0.4), "#b8935a", M.Fabric),
		B.part(m, Vector3.new(0.28, 0.28, 0.9), paperBase * CFrame.new(0.62, -0.5, -0.4), "#b8935a", M.Fabric),
	}
	for _, pt in parts do
		local off = paperBase:ToObjectSpace(pt.CFrame)
		Anim.add(pt, function(t: number)
			-- ciclo de 6 s: fica em cima, baixa rápido, espia 1,2 s e sobe
			local k = (t % 6)
			local d = 0
			if k > 3.6 and k < 4.0 then
				d = (k - 3.6) / 0.4
			elseif k >= 4.0 and k < 5.2 then
				d = 1
			elseif k >= 5.2 and k < 5.6 then
				d = 1 - (k - 5.2) / 0.4
			end
			return paperBase * CFrame.new(0, -0.6 * d, 0) * CFrame.Angles(-0.35 * d, 0, 0) * off
		end)
	end
	-- maleta ao lado no banco
	B.box(m, 1.0, 0.75, 0.35, x + 1.0, 1.25, z - 0.1, "#5a3a1a", M.Leather)
	B.box(m, 0.4, 0.12, 0.1, x + 1.0, 2.0, z - 0.1, "#3a2414", M.Leather)
	B.box(m, 0.14, 0.14, 0.04, x + 1.0, 1.75, z + 0.09, GOLD, M.Metal).CastShadow = false
end

-- detetive de capa xadrez, boné de duas abas e lupa (frente para -Z)
local function detective(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Detetive"
	B.root(m)
	for _, x in { -0.26, 0.26 } do
		B.box(m, 0.4, 1.3, 0.42, x, 0, 0, "#3a3a42", M.Fabric)
	end
	B.box(m, 1.1, 1.6, 0.7, 0, 1.3, 0, "#8a6a3a", M.Fabric)
	B.box(m, 1.25, 0.5, 0.85, 0, 2.5, 0, "#a07a42", M.Fabric) -- capinha
	for _, x in { -0.66, 0.66 } do
		B.box(m, 0.3, 1.3, 0.32, x, 1.5, 0, "#8a6a3a", M.Fabric)
	end
	-- cabeça em proporção de adulto, com rosto, bigode e boné de duas abas
	B.box(m, 0.2, 0.14, 0.2, 0, 2.98, 0, SKIN, M.SmoothPlastic) -- pescoço
	B.ball(m, 0.6, 0, 3.32, 0, SKIN, M.SmoothPlastic)
	face(m, CFrame.new(0, 3.32, 0), 0.6, SKIN)
	B.part(m, Vector3.new(0.66, 0.32, 0.8), CFrame.new(0, 3.56, 0), "#8a6a3a", M.Fabric, Enum.PartType.Ball)
	B.box(m, 0.24, 0.06, 0.06, 0, 3.12, -0.3, "#3a2414", M.SmoothPlastic)
	-- lupa estendida à frente
	B.box(m, 0.3, 0.3, 1.0, 0.66, 2.3, -0.55, "#8a6a3a", M.Fabric)
	B.part(m, Vector3.new(0.12, 0.12, 0.6), CFrame.new(0.66, 2.4, -1.2), "#5a3a1a", M.Wood)
	local ring = B.part(m, Vector3.new(0.1, 0.75, 0.75), CFrame.new(0.66, 2.75, -1.55) * CFrame.Angles(0, 0, math.pi / 2), GOLD, M.Metal, Enum.PartType.Cylinder)
	ring.CastShadow = false
	local lens = B.part(m, Vector3.new(0.11, 0.6, 0.6), ring.CFrame, "#bfe6ff", M.Glass, Enum.PartType.Cylinder)
	lens.Transparency = 0.35
	lens.CastShadow = false
	m.Parent = parent
	return m
end

local function pigeon(m: Instance, x: number, z: number, ph: number)
	local body = B.part(m, Vector3.new(0.8, 0.7, 1.15), CFrame.new(x, 0.75, z), "#8a8f9a", M.SmoothPlastic, Enum.PartType.Ball)
	B.part(m, Vector3.new(0.5, 0.1, 0.6), CFrame.new(x, 0.95, z + 0.55) * CFrame.Angles(0.4, 0, 0), "#4a5260", M.SmoothPlastic)
	local head = B.ball(m, 0.5, x, 1.2, z - 0.55, "#5a6a7a", M.SmoothPlastic)
	local beak = B.part(m, Vector3.new(0.12, 0.12, 0.26), CFrame.new(x, 1.16, z - 0.85), "#e0a040", M.SmoothPlastic)
	local neck = B.part(m, Vector3.new(0.42, 0.2, 0.3), CFrame.new(x, 1.0, z - 0.42), "#5aa08a", M.SmoothPlastic)
	Anim.bob(body, 0.03, 3, ph)
	-- bica o chão
	for _, pt in { head, beak, neck } do
		local pivot = CFrame.new(x, 0.85, z - 0.3)
		local off = pivot:ToObjectSpace(pt.CFrame)
		Anim.add(pt, function(t: number)
			local k = math.max(0, math.sin(t * 2.4 + ph)) ^ 6
			return pivot * CFrame.Angles(-k * 1.0, 0, 0) * off
		end)
	end
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "BancaDaEstacao"
	m:SetAttribute("Tap", "spy")
	local c = P.POS
	-- piso de pedras com meio-fio
	B.part(m, Vector3.new(15, 0.3, 11), CFrame.new(c.X, 0.15, c.Z), "#b8ad98", M.Cobblestone)
	for _, d in { { 0, -5.5, 15.4, 0.5 }, { 0, 5.5, 15.4, 0.5 }, { -7.5, 0, 0.5, 11.4 }, { 7.5, 0, 0.5, 11.4 } } do
		B.part(m, Vector3.new(d[3], 0.45, d[4]), CFrame.new(c.X + d[1], 0.22, c.Z + d[2]), "#d8ccb0", M.Limestone)
	end
	column(m, c.X + 4.6, c.Z + 1.4)
	kiosk(m, c.X - 3.4, c.Z - 2.6)
	spy(m, c.X - 2.4, c.Z + 3.0)
	pigeon(m, c.X + 1.2, c.Z + 4.2, 0)
	pigeon(m, c.X + 2.0, c.Z + 3.4, 1.7)
	-- poste de luz antigo
	B.cyl(m, 0.35, 6, c.X + 6.4, 0.3, c.Z - 4.2, "#2a2a2a", M.Metal)
	local lamp = B.part(m, Vector3.new(0.8, 0.9, 0.8), CFrame.new(c.X + 6.4, 6.7, c.Z - 4.2), "#ffe9a8", M.Neon)
	lamp.CastShadow = false
	B.part(m, Vector3.new(1.1, 0.25, 1.1), CFrame.new(c.X + 6.4, 7.25, c.Z - 4.2), "#2a2a2a", M.Metal)
	-- detetive rondando a coluna
	local r = 3.2
	local ring = {}
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		table.insert(ring, Vector3.new(c.X + 4.6 + math.cos(a) * r, 0, c.Z + 1.4 + math.sin(a) * r))
	end
	Anim.path(detective(m), ring, 1.4, 0.3, 0)
	-- botão flutuante
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(c.X, 11, c.Z), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "SpySign"
	bb.Size = UDim2.fromOffset(136, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#3a2a4a")
	btn.Text = "🕵️ Espião"
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 20
	btn.TextColor3 = Color3.fromHex("#f3ecd6")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex(GOLD)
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

-- monta na sua base quando o QG chega ao nível da Caça ao Espião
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
