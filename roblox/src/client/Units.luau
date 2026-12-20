-- 7x Kingdom — modelos 3D das tropas por tipo e nível (frente para +X, apoiados em y = 0)
-- Visual de miniatura: soldados com proporção de adulto, formas arredondadas, detalhes dourados nos níveis altos.
local B = require(script.Parent:WaitForChild("Build3D"))
local Models3D = require(script.Parent:WaitForChild("Models3D"))
local M = Enum.Material
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball

local Units = {}

local SKIN = "#f0c29c"
local GOLD = "#e0b443"
local BLACK = Color3.new(0, 0, 0)

local function shade(c: Color3 | string, k: number): Color3
	local col = if typeof(c) == "string" then Color3.fromHex(c) else c
	return col:Lerp(BLACK, k)
end

-- disco (cilindro fino) deitado no plano horizontal
local function disc(m: Instance, d: number, t: number, cf: CFrame, col: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, Vector3.new(t, d, d), cf * CFrame.Angles(0, 0, math.pi / 2), col, mat, CYL)
end

-- soldado com proporção de adulto: botas, pernas, túnica com cinto, mochila, cabeça com rosto, capacete com
-- aba (ou boina) e fuzil
local function soldier(m: Instance, cf: CFrame, uni: string, helmet: string, beret: boolean?, badge: boolean?)
	local dark = shade(uni, 0.28)
	for _, z in { -0.16, 0.16 } do
		B.part(m, Vector3.new(0.42, 0.28, 0.3), cf * CFrame.new(0.05, 0.14, z), "#3b2a1e", M.SmoothPlastic) -- botas
		B.part(m, Vector3.new(0.28, 1.1, 0.28), cf * CFrame.new(0, 0.78, z), dark, M.Fabric) -- pernas
	end
	B.part(m, Vector3.new(0.46, 0.86, 0.66), cf * CFrame.new(0, 1.74, 0), uni, M.Fabric) -- túnica
	B.part(m, Vector3.new(0.48, 0.12, 0.68), cf * CFrame.new(0, 1.36, 0), "#4a3322", M.SmoothPlastic) -- cinto
	B.part(m, Vector3.new(0.28, 0.54, 0.52), cf * CFrame.new(-0.37, 1.8, 0), dark, M.Fabric) -- mochila
	if badge then
		B.part(m, Vector3.new(0.05, 0.12, 0.12), cf * CFrame.new(0.24, 1.9, 0.18), GOLD, M.Metal) -- medalha
	end
	B.part(m, Vector3.new(0.17, 0.16, 0.17), cf * CFrame.new(0.02, 2.24, 0), shade(SKIN, 0.08), M.SmoothPlastic) -- pescoço
	B.part(m, Vector3.new(0.48, 0.48, 0.48), cf * CFrame.new(0.04, 2.5, 0), SKIN, M.SmoothPlastic, BALL) -- cabeça
	B.part(m, Vector3.new(0.28, 0.2, 0.32), cf * CFrame.new(0.1, 2.36, 0), SKIN, M.SmoothPlastic) -- queixo
	for _, z in { -0.09, 0.09 } do
		B.part(m, Vector3.new(0.06, 0.06, 0.06), cf * CFrame.new(0.27, 2.52, z), "#231f1c", M.SmoothPlastic, BALL) -- olhos
	end
	B.part(m, Vector3.new(0.09, 0.11, 0.06), cf * CFrame.new(0.29, 2.44, 0), shade(SKIN, 0.06), M.SmoothPlastic) -- nariz
	if beret then
		B.part(m, Vector3.new(0.12, 0.54, 0.54), cf * CFrame.new(0.0, 2.74, -0.04) * CFrame.Angles(0.18, 0, math.pi / 2 - 0.2), helmet, M.Fabric, CYL)
		B.part(m, Vector3.new(0.05, 0.09, 0.09), cf * CFrame.new(0.24, 2.74, -0.08), GOLD, M.Metal) -- distintivo
	else
		B.part(m, Vector3.new(0.58, 0.58, 0.58), cf * CFrame.new(0.02, 2.64, 0), helmet, M.Metal, BALL)
		disc(m, 0.72, 0.06, cf * CFrame.new(0.02, 2.58, 0), shade(helmet, 0.12), M.Metal) -- aba
	end
	-- braço e fuzil apontado para a frente
	B.part(m, Vector3.new(0.56, 0.17, 0.17), cf * CFrame.new(0.24, 1.82, 0.32) * CFrame.Angles(0, 0, -0.35), uni, M.Fabric)
	B.part(m, Vector3.new(1.1, 0.12, 0.1), cf * CFrame.new(0.5, 1.84, 0.34) * CFrame.Angles(0, 0, 0.22), "#6b4226", M.Wood)
	B.part(m, Vector3.new(0.6, 0.06, 0.06), cf * CFrame.new(1.2, 2.0, 0.34) * CFrame.Angles(0, 0, 0.22), "#2e3236", M.Metal)
end

-- roda com cubo claro (eixo ao longo de Z)
local function wheel(m: Instance, x: number, z: number, d: number, hub: (Color3 | string)?)
	local cf = CFrame.new(x, d / 2, z) * CFrame.Angles(0, math.pi / 2, 0)
	B.cylH(m, d, 0.42, cf, "#24221f", M.SmoothPlastic)
	B.cylH(m, d * 0.5, 0.48, cf, hub or "#8a8466", M.Metal)
end

-- infantaria: 3 soldados em formação, uniforme e capacete mudam com o nível
local function inf(m: Instance, tier: number)
	local look = ({ { "#a99464", "#6f6a45", false }, { "#5f7f3f", "#4a6431", false }, { "#323a44", "#b3262b", true } })[tier]
	for _, p in { { 0.8, 0 }, { -0.7, -1.35 }, { -0.7, 1.35 } } do
		soldier(m, CFrame.new(p[1], 0, p[2]), look[1], look[2], look[3], tier >= 2)
	end
	-- porta-bandeira no nível de elite
	if tier == 3 then
		B.part(m, Vector3.new(0.1, 3.4, 0.1), CFrame.new(-0.95, 2.3, -1.75), "#5a3d24", M.Wood)
		B.part(m, Vector3.new(1.2, 0.75, 0.06), CFrame.new(-0.35, 3.55, -1.75), "#2f5fa8", M.Fabric)
		B.part(m, Vector3.new(0.22, 0.22, 0.22), CFrame.new(-0.95, 4.05, -1.75), GOLD, M.Metal, BALL)
	end
end

-- artilharia: canhão de campanha, obuseiro grande, caminhão lança-foguetes
local function art(m: Instance, tier: number)
	if tier == 3 then
		local body = "#55653f"
		-- cabine arredondada com capô inclinado
		B.box(m, 1.6, 1.5, 2.3, 2.1, 0.75, 0, body, M.Metal)
		B.part(m, Vector3.new(2.3, 0.7, 1.0), CFrame.new(3.35, 1.45, 0) * CFrame.Angles(0, math.pi / 2, 0), body, M.Metal) -- capô
		B.wedge(m, Vector3.new(2.3, 0.6, 0.7), CFrame.new(2.6, 2.55, 0) * CFrame.Angles(0, -math.pi / 2, 0), body, M.Metal)
		B.box(m, 0.1, 0.55, 1.9, 2.92, 1.6, 0, "#1d2a36", M.Glass)
		B.part(m, Vector3.new(0.12, 0.3, 2.35), CFrame.new(3.88, 1.2, 0), "#9a9a90", M.Metal) -- para-choque
		B.box(m, 5.4, 0.5, 2.4, -0.6, 0.6, 0, "#3a3a36", M.Metal)
		-- trilhos de foguetes inclinados, pontas vermelhas
		local rack = CFrame.new(-1, 2.0, 0) * CFrame.Angles(0, 0, 0.45)
		B.part(m, Vector3.new(4.2, 0.3, 2.1), rack, shade(body, 0.1), M.Metal)
		for k = -2, 2 do
			B.part(m, Vector3.new(3.8, 0.26, 0.26), rack * CFrame.new(0.1, 0.28, k * 0.42), "#c9c6b8", M.Metal, CYL)
			B.part(m, Vector3.new(0.3, 0.3, 0.3), rack * CFrame.new(2.0, 0.28, k * 0.42), "#d63a2f", M.SmoothPlastic, BALL)
		end
		for _, w in { { 2.4, 1.25 }, { 2.4, -1.25 }, { -1.3, 1.25 }, { -1.3, -1.25 }, { -2.5, 1.25 }, { -2.5, -1.25 } } do
			wheel(m, w[1], w[2], 1.15, "#6f7a52")
		end
		return
	end
	local big = tier == 2
	local k = big and 1.3 or 1
	local col = big and "#5a6a3c" or "#66704a"
	-- escudo com borda, berço e cano com freio de boca
	B.part(m, Vector3.new(0.2, 1.3 * k, 2.3 * k), CFrame.new(0.4, 1.25 * k, 0), col, M.Metal)
	B.part(m, Vector3.new(0.24, 0.14, 2.4 * k), CFrame.new(0.42, 1.9 * k, 0), shade(col, 0.25), M.Metal)
	B.part(m, Vector3.new(1.6 * k, 0.72 * k, 0.95 * k), CFrame.new(-0.2, 1.0 * k, 0), shade(col, 0.12), M.Metal)
	local len = big and 4.2 or 3.2
	local up = big and 0.5 or 0.15
	local bar = CFrame.new(-0.2, 1.3 * k, 0) * CFrame.Angles(0, 0, up)
	B.cylH(m, 0.42 * k, len * k, bar * CFrame.new(len * k / 2, 0, 0), "#3c4238", M.Metal)
	B.cylH(m, 0.62 * k, 0.45 * k, bar * CFrame.new(len * k, 0, 0), "#2f332c", M.Metal) -- freio de boca
	B.cylH(m, 0.7 * k, 0.5 * k, bar * CFrame.new(0.5 * k, 0, 0), shade(col, 0.2), M.Metal) -- recuperador
	-- conteiras abertas para trás
	for _, sz in { -1, 1 } do
		B.part(m, Vector3.new(3 * k, 0.28, 0.32), CFrame.new(-1.6 * k, 0.4, sz * 0.5 * k) * CFrame.Angles(0, sz * 0.25, -0.1), shade(col, 0.15), M.Metal)
	end
	wheel(m, -0.1, 1.2 * k, 1.45 * k)
	wheel(m, -0.1, -1.2 * k, 1.45 * k)
	-- caixote de munição e um artilheiro ao lado
	B.box(m, 0.9, 0.55, 0.7, -2.2 * k, 0, 1.6 * k, "#8a6a3a", M.Wood)
	B.part(m, Vector3.new(0.92, 0.1, 0.72), CFrame.new(-2.2 * k, 0.58, 1.6 * k), "#5a3d24", M.Wood)
	soldier(m, CFrame.new(-1.0 * k, 0, -1.9 * k), big and "#5f7f3f" or "#a99464", big and "#4a6431" or "#6f6a45", false, big)
end

-- blindados: tanque leve com rebites, médio e pesado de cano longo, todos com o comandante na escotilha
local function tnk(m: Instance, tier: number)
	local col = Color3.fromHex(({ "#7c7a52", "#5e6e3e", "#5d6e80" })[tier])
	local k = ({ 0.8, 1, 1.2 })[tier]
	local dark = shade(col, 0.22)
	local track = "#2b2a28"
	-- casco inferior, superior e frente inclinada
	B.part(m, Vector3.new(4.4, 0.8, 2.1) * k, CFrame.new(0, 0.75 * k, 0), dark, M.Metal)
	B.part(m, Vector3.new(4.2, 0.7, 2.7) * k, CFrame.new(-0.15 * k, 1.42 * k, 0), col, M.Metal)
	B.wedge(m, Vector3.new(2.7 * k, 0.7 * k, 0.9 * k), CFrame.new(2.4 * k, 1.42 * k, 0) * CFrame.Angles(0, -math.pi / 2, 0), col, M.Metal)
	-- lagartas arredondadas, rodas com cubo e para-lamas
	for _, sz in { -1, 1 } do
		local z = sz * 1.42 * k
		B.part(m, Vector3.new(4.2, 0.95, 0.72) * k, CFrame.new(0, 0.55 * k, z), track, M.SmoothPlastic)
		for _, ex in { -2.1, 2.1 } do
			B.cylH(m, 0.95 * k, 0.72 * k, CFrame.new(ex * k, 0.55 * k, z) * CFrame.Angles(0, math.pi / 2, 0), track, M.SmoothPlastic)
		end
		for i = -1.5, 1.5 do
			B.cylH(m, 0.62 * k, 0.12, CFrame.new(i * 1.15 * k, 0.52 * k, z + sz * 0.37 * k) * CFrame.Angles(0, math.pi / 2, 0), "#7a7666", M.Metal)
		end
		B.part(m, Vector3.new(4.9, 0.12, 0.86) * k, CFrame.new(0, 1.1 * k, z), col, M.Metal)
		if tier == 3 then
			B.part(m, Vector3.new(3.6, 0.55, 0.1) * k, CFrame.new(0, 0.85 * k, z + sz * 0.44 * k), dark, M.Metal) -- saias
		end
	end
	-- torre redonda
	local tw = ({ 1.9, 2.25, 2.6 })[tier]
	local ty = 1.77 * k
	B.cyl(m, tw * k, 0.85 * k, -0.35 * k, ty, 0, col, M.Metal)
	B.cyl(m, (tw - 0.35) * k, 0.25 * k, -0.35 * k, ty + 0.85 * k, 0, dark, M.Metal)
	B.part(m, Vector3.new(0.55, 0.65, 1.0) * k, CFrame.new((tw / 2 - 0.25) * k, ty + 0.45 * k, 0), dark, M.Metal) -- mantelete
	local len = ({ 2.2, 3.2, 4.4 })[tier]
	local gun = CFrame.new((tw / 2 + 0.05 + len / 2) * k, ty + 0.45 * k, 0)
	B.cylH(m, (tier == 3 and 0.42 or 0.34) * k, len * k, gun, shade(col, 0.4), M.Metal)
	if tier >= 2 then
		B.cylH(m, 0.56 * k, 0.4 * k, gun * CFrame.new(len * k / 2, 0, 0), shade(col, 0.45), M.Metal) -- freio de boca
	end
	-- estrela de identificação na lateral da torre
	B.part(m, Vector3.new(0.06, 0.6 * k, 0.6 * k), CFrame.new(-0.35 * k, ty + 0.45 * k, (tw / 2 + 0.01) * k) * CFrame.Angles(0, math.pi / 2, 0), "#f2efe4", M.SmoothPlastic, CYL)
	if tier == 1 then
		for i = -1, 1 do
			B.part(m, Vector3.new(0.12, 0.12, 0.12), CFrame.new(i * 0.7 * k, 1.8 * k, 1.36 * k), "#d9c890", M.Metal, BALL)
		end
	end
	-- caixas de carga atrás e comandante saindo da escotilha
	B.part(m, Vector3.new(0.6, 0.45, 1.6) * k, CFrame.new(-2.1 * k, 1.95 * k, 0), "#8a6a3a", M.Wood)
	local hx = -0.85 * k
	local top = ty + 1.1 * k
	B.cyl(m, 0.75 * k, 0.1, hx, top, 0.3 * k, dark, M.Metal)
	B.part(m, Vector3.new(0.5, 0.45, 0.6) * k, CFrame.new(hx, top + 0.22 * k, 0.3 * k), ({ "#a99464", "#5f7f3f", "#323a44" })[tier], M.Fabric)
	B.part(m, Vector3.new(0.42, 0.42, 0.42) * k, CFrame.new(hx, top + 0.72 * k, 0.3 * k), SKIN, M.SmoothPlastic, BALL)
	B.part(m, Vector3.new(0.24, 0.18, 0.28) * k, CFrame.new(hx + 0.05 * k, top + 0.58 * k, 0.3 * k), SKIN, M.SmoothPlastic) -- queixo
	for _, z in { 0.22, 0.38 } do
		B.part(m, Vector3.new(0.05, 0.05, 0.05) * k, CFrame.new(hx + 0.21 * k, top + 0.74 * k, z * k), "#231f1c", M.SmoothPlastic, BALL)
	end
	B.part(m, Vector3.new(0.48, 0.48, 0.48) * k, CFrame.new(hx - 0.02 * k, top + 0.84 * k, 0.3 * k), "#2d2a26", M.Fabric, BALL) -- capacete de tanquista
	if tier >= 2 then
		B.part(m, Vector3.new(0.1, 0.1, 0.36) * k, CFrame.new(hx + 0.2 * k, top + 0.92 * k, 0.3 * k), GOLD, M.Metal) -- óculos
	end
	if tier == 3 then
		B.part(m, Vector3.new(0.07, 1.8, 0.07), CFrame.new(-1.6 * k, ty + 1.9 * k, -0.7 * k), "#2a2a2a", M.Metal) -- antena
		B.part(m, Vector3.new(0.6, 0.38, 0.03), CFrame.new(-1.3 * k, ty + 2.6 * k, -0.7 * k), "#e0b443", M.Fabric) -- flâmula
	end
end

-- largura (maior medida no chão) de cada unidade, igual às montadas por peças
local WIDTH = {
	inf = { 4.0, 4.0, 4.2 },
	art = { 5.2, 6.8, 7.4 },
	tnk = { 5.0, 6.4, 7.9 },
}

function Units.build(parent: Instance, ty: string, tier: number): Model
	local m = Instance.new("Model")
	m.Name = "Unidade"
	-- modelo do Blender (tropa_<tipo>_<nível>), quando enviado: olha para -Y no Blender, aqui gira para +X
	local mesh = Models3D.place("tropa_" .. ty .. "_" .. tier, CFrame.new(0, B.lift, 0) * CFrame.Angles(0, math.pi / 2, 0), WIDTH[ty][tier])
	if mesh then
		for _, d in mesh:GetChildren() do
			d.Parent = m
		end
		mesh:Destroy()
	elseif ty == "inf" then
		inf(m, tier)
	elseif ty == "art" then
		art(m, tier)
	else
		tnk(m, tier)
	end
	m.WorldPivot = CFrame.new()
	m.Parent = parent
	return m
end

-- monta a unidade já posicionada e em escala (s = 1 é o tamanho normal)
function Units.place(parent: Instance, ty: string, tier: number, cf: CFrame, s: number?): Model
	local k = s or 1
	local u = Units.build(parent, ty, tier)
	local up = Vector3.new(0, B.lift, 0)
	for _, d in u:GetDescendants() do
		if d:IsA("BasePart") then
			local rel = d.CFrame - up
			local rot = rel - rel.Position
			d.Size = d.Size * k
			d.CFrame = cf * (CFrame.new(rel.Position * k) * rot) + up
		end
	end
	u.WorldPivot = cf + up
	return u
end

return Units
