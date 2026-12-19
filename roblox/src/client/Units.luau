-- 7x Kingdom — modelos 3D das tropas por tipo e nível (frente para +X, apoiados em y = 0)
local B = require(script.Parent:WaitForChild("Build3D"))
local M = Enum.Material

local Units = {}

local function soldier(m: Instance, x: number, z: number, uni: string, helmet: string, beret: boolean?)
	local cf = CFrame.new(x, 0, z)
	B.part(m, Vector3.new(0.45, 0.9, 0.5), cf * CFrame.new(0, 0.45, 0), "#2a2a24", M.SmoothPlastic) -- pernas/botas
	B.part(m, Vector3.new(0.6, 1.0, 0.95), cf * CFrame.new(0, 1.4, 0), uni, M.Fabric)
	B.part(m, Vector3.new(0.58, 0.58, 0.58), cf * CFrame.new(0, 2.2, 0), "#e3b58e", M.SmoothPlastic, Enum.PartType.Ball)
	if beret then
		B.part(m, Vector3.new(0.2, 0.68, 0.68), cf * CFrame.new(0, 2.5, -0.05) * CFrame.Angles(0, 0, math.pi / 2 - 0.25), helmet, M.Fabric, Enum.PartType.Cylinder)
	else
		B.part(m, Vector3.new(0.72, 0.42, 0.72), cf * CFrame.new(0, 2.5, 0), helmet, M.Metal, Enum.PartType.Ball)
	end
	-- fuzil apontado para a frente
	B.part(m, Vector3.new(1.5, 0.12, 0.12), cf * CFrame.new(0.55, 1.55, 0.32) * CFrame.Angles(0, 0, 0.2), "#3a2a1e", M.Wood)
	B.part(m, Vector3.new(0.6, 0.08, 0.08), cf * CFrame.new(1.35, 1.72, 0.32) * CFrame.Angles(0, 0, 0.2), "#2e3236", M.Metal)
end

local function wheels(m: Instance, list: { { number } }, d: number)
	for _, w in list do
		B.cylH(m, d, 0.35, CFrame.new(w[1], d / 2, w[2]) * CFrame.Angles(0, math.pi / 2, 0), "#1e1e1e")
	end
end

-- infantaria: 3 soldiers em formação, uniforme e capacete mudam com o nível
local function inf(m: Instance, tier: number)
	local look = ({ { "#8a7f5a", "#5f5a3c", false }, { "#4f6a3a", "#3e5230", false }, { "#2b2f33", "#7a1f1f", true } })[tier]
	for i, p in { { 0.8, 0 }, { -0.6, -1.3 }, { -0.6, 1.3 } } do
		soldier(m, p[1], p[2], look[1], look[2], look[3])
		if tier == 3 and i == 1 then
			-- óculos de visão noturna
			B.part(m, Vector3.new(0.2, 0.14, 0.4), CFrame.new(p[1] + 0.3, 2.3, p[2]), "#1b1b1b", M.Metal)
		end
	end
end

-- artilharia: canhão de campanha, obuseiro grande, caminhão lança-foguetes
local function art(m: Instance, tier: number)
	if tier == 3 then
		B.box(m, 2.2, 1.5, 2.2, 1.9, 0.6, 0, "#4a5a3a", M.Metal) -- cabine
		B.box(m, 0.15, 0.6, 1.8, 3.0, 1.25, 0, "#20262e", M.Glass)
		B.box(m, 5.4, 0.5, 2.3, -0.6, 0.55, 0, "#3a3a36", M.Metal)
		-- trilhos de foguetes inclinados
		local rack = CFrame.new(-1, 1.9, 0) * CFrame.Angles(0, 0, 0.45)
		B.part(m, Vector3.new(4.2, 0.25, 2), rack, "#56603e", M.Metal)
		for k = -2, 2 do
			B.part(m, Vector3.new(3.8, 0.22, 0.22), rack * CFrame.new(0.1, 0.24, k * 0.42), "#9a9a90", M.Metal, Enum.PartType.Cylinder)
			B.part(m, Vector3.new(0.25, 0.25, 0.25), rack * CFrame.new(2.0, 0.24, k * 0.42), "#c8322b", M.SmoothPlastic, Enum.PartType.Ball)
		end
		wheels(m, { { 2.2, 1.2 }, { 2.2, -1.2 }, { -1.4, 1.2 }, { -1.4, -1.2 }, { -2.6, 1.2 }, { -2.6, -1.2 } }, 1.1)
		return
	end
	local big = tier == 2
	local k = big and 1.3 or 1
	-- escudo, berço e cano
	B.part(m, Vector3.new(0.18, 1.3 * k, 2.2 * k), CFrame.new(0.4, 1.2 * k, 0), "#56603e", M.Metal)
	B.part(m, Vector3.new(1.6 * k, 0.7 * k, 0.9 * k), CFrame.new(-0.2, 1.0 * k, 0), "#4a5230", M.Metal)
	B.cylH(m, 0.4 * k, (big and 4.2 or 3.2), CFrame.new(1.4 * k, 1.35 * k, 0) * CFrame.Angles(0, 0, big and 0.5 or 0.15), "#3a3f36", M.Metal)
	if big then
		B.part(m, Vector3.new(0.6, 0.6, 0.6), CFrame.new(3.0, 2.6, 0), "#3a3f36", M.Metal) -- freio de boca
	end
	-- conteiras (pernas) abertas para trás
	for _, sz in { -1, 1 } do
		B.part(m, Vector3.new(3 * k, 0.25, 0.3), CFrame.new(-1.6 * k, 0.4, sz * 0.5 * k) * CFrame.Angles(0, sz * 0.25, -0.1), "#4a5230", M.Metal)
	end
	wheels(m, { { -0.1, 1.15 * k }, { -0.1, -1.15 * k } }, 1.4 * k)
end

-- blindados: tanque leve com rebites, médio e pesado de cano longo
local function tnk(m: Instance, tier: number)
	local col = ({ "#6b6a4a", "#56603e", "#4a5560" })[tier]
	local k = ({ 0.8, 1, 1.2 })[tier]
	local dark = Color3.fromHex(col):Lerp(Color3.new(0, 0, 0), 0.2)
	B.part(m, Vector3.new(4.6, 1.1, 2.6) * k, CFrame.new(0, 0.95 * k, 0), col, M.Metal)
	-- frente inclinada
	B.part(m, Vector3.new(0.9, 0.9, 2.5) * k, CFrame.new(2.55 * k, 0.9 * k, 0) * CFrame.Angles(0, 0, 0.6), col, M.Metal)
	for _, sz in { -1, 1 } do
		B.part(m, Vector3.new(5, 1, 0.75) * k, CFrame.new(0, 0.5 * k, sz * 1.45 * k), "#2a2a2a", M.Metal)
		for i = -2, 2 do
			B.cylH(m, 0.8 * k, 0.2, CFrame.new(i * 0.95 * k, 0.5 * k, sz * 1.86 * k) * CFrame.Angles(0, math.pi / 2, 0), "#3a3a3a", M.Metal)
		end
	end
	local tw = tier == 3 and 2.6 or 2.1
	B.part(m, Vector3.new(tw, 0.95, 1.9) * k, CFrame.new(-0.3 * k, 1.95 * k, 0), dark, M.Metal)
	if tier == 1 then
		for i = -1, 1 do
			B.part(m, Vector3.new(0.12, 0.12, 0.12), CFrame.new(i * 0.7, 1.55 * k, 1.05 * k), "#c9b98a", M.Metal, Enum.PartType.Ball)
		end
	end
	local len = ({ 2.2, 3.2, 4.4 })[tier]
	B.cylH(m, (tier == 3 and 0.42 or 0.34) * k, len * k, CFrame.new((0.7 + len / 2) * k, 2.0 * k, 0), dark:Lerp(Color3.new(0, 0, 0), 0.2), M.Metal)
	if tier >= 2 then
		B.part(m, Vector3.new(0.5, 0.35, 0.5) * k, CFrame.new(-0.6 * k, 2.6 * k, 0.4 * k), dark, M.Metal, Enum.PartType.Cylinder) -- escotilha
	end
	if tier == 3 then
		B.part(m, Vector3.new(0.08, 1.6, 0.08), CFrame.new(-1.3 * k, 3.2 * k, -0.6 * k), "#2a2a2a", M.Metal) -- antena
	end
end

function Units.build(parent: Instance, ty: string, tier: number): Model
	local m = Instance.new("Model")
	m.Name = "Unidade"
	if ty == "inf" then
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

return Units
