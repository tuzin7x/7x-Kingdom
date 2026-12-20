-- 7x Kingdom — decoração de Natal da base (3D, só durante a Trégua de Natal, 15/12 a 6/1): cordão de
-- luzinhas coloridas no parapeito das muralhas, guirlandas com laço nas torres, gorrinhos de neve nas
-- ameias do portão e bonecos de neve espalhados pela cidade. Só visual.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local X = {}
local LO, HI = -4, 180 -- muralha (igual ao CityScene)
local GATE_Z = 64
local M = Enum.Material
local BULBS = { "#ff4a4a", "#ffd84a", "#4ad96a", "#4aa8ff", "#ff7ae0" }
local model: Model? = nil

-- luzinhas em cima do parapeito interno, de a até b (pula o vão do portão se pedir)
local function lights(m: Model, a: Vector3, b: Vector3, skip0: number?, skip1: number?)
	local len = (b - a).Magnitude
	local n = math.floor(len / 2.6)
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		local along = math.abs(b.Z - a.Z) > math.abs(b.X - a.X) and p.Z or p.X
		if not (skip0 and skip1 and along > skip0 and along < skip1) then
			-- fio pendendo entre as lâmpadas: as pares ficam um pouco mais baixas
			local y = 8.55 - (i % 2) * 0.22
			local bulb = B.part(m, Vector3.new(0.75, 0.75, 0.75), CFrame.new(p.X, y, p.Z), BULBS[i % #BULBS + 1], M.Neon, Enum.PartType.Ball)
			bulb.CastShadow = false
		end
	end
end

-- guirlanda redonda com laço vermelho e 4 luzinhas, virada para "face"
local function wreath(m: Model, pos: Vector3, face: Vector3, r: number)
	local cf = CFrame.lookAt(pos, pos + face)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		local p = B.part(m, Vector3.new(r * 0.55, r * 0.55, r * 0.55), cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, 0), k % 2 == 0 and "#285c2d" or "#2f6a34", M.Grass, Enum.PartType.Ball)
		p.CastShadow = false
	end
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2 + 0.4
		local p = B.part(m, Vector3.new(r * 0.24, r * 0.24, r * 0.24), cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, -r * 0.25), BULBS[k + 1], M.Neon, Enum.PartType.Ball)
		p.CastShadow = false
	end
	-- laço: dois "lóbulos" e as fitas caindo
	for _, s in { -1, 1 } do
		B.part(m, Vector3.new(r * 0.5, r * 0.34, r * 0.2), cf * CFrame.new(s * r * 0.26, -r, -r * 0.2) * CFrame.Angles(0, 0, s * 0.4), "#d9343a", M.Fabric).CastShadow = false
		B.part(m, Vector3.new(r * 0.14, r * 0.6, r * 0.1), cf * CFrame.new(s * r * 0.14, -r * 1.35, -r * 0.2) * CFrame.Angles(0, 0, s * 0.25), "#c8322b", M.Fabric).CastShadow = false
	end
	B.part(m, Vector3.new(r * 0.2, r * 0.2, r * 0.22), cf * CFrame.new(0, -r, -r * 0.22), "#b02a24", M.Fabric).CastShadow = false
end

-- boneco de neve com cartola, cachecol, nariz de cenoura e braços de galho; balança de leve
local function snowman(m: Model, x: number, z: number, rot: number, ph: number)
	local S = 1.7 -- tamanho (visível de longe, na câmera da base)
	local s = Instance.new("Model")
	s.Name = "BonecoDeNeve"
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rot, 0)
	local parts = {}
	local function add(p: BasePart)
		table.insert(parts, p)
		return p
	end
	add(B.part(s, Vector3.new(3.0, 3.0, 3.0) * S, cf * CFrame.new((0) * S, (1.3) * S, (0) * S), "#f4f8fb", M.Snow, Enum.PartType.Ball))
	add(B.part(s, Vector3.new(2.2, 2.2, 2.2) * S, cf * CFrame.new((0) * S, (3.3) * S, (0) * S), "#f4f8fb", M.Snow, Enum.PartType.Ball))
	add(B.part(s, Vector3.new(1.6, 1.6, 1.6) * S, cf * CFrame.new((0) * S, (4.85) * S, (0) * S), "#f4f8fb", M.Snow, Enum.PartType.Ball))
	-- botões de carvão
	for i = 0, 2 do
		add(B.part(s, Vector3.new(0.22, 0.22, 0.22) * S, cf * CFrame.new((0) * S, (2.8 + i * 0.45) * S, (-1.05 + math.abs(i - 1) * 0.04) * S), "#1d1d1d", M.SmoothPlastic, Enum.PartType.Ball))
	end
	-- olhos e nariz
	for _, sx in { -0.28, 0.28 } do
		add(B.part(s, Vector3.new(0.18, 0.18, 0.18) * S, cf * CFrame.new((sx) * S, (5.05) * S, (-0.72) * S), "#1d1d1d", M.SmoothPlastic, Enum.PartType.Ball))
	end
	add(B.part(s, Vector3.new(0.7, 0.16, 0.16) * S, cf * CFrame.new((0) * S, (4.85) * S, (-0.95) * S) * CFrame.Angles(0, math.pi / 2, 0), "#ff8a2a", M.SmoothPlastic, Enum.PartType.Cylinder))
	-- cachecol
	add(B.part(s, Vector3.new(0.4, 1.75, 1.75) * S, cf * CFrame.new((0) * S, (4.15) * S, (0) * S) * CFrame.Angles(0, 0, math.pi / 2), "#d9343a", M.Fabric, Enum.PartType.Cylinder))
	add(B.part(s, Vector3.new(0.4, 0.9, 0.12) * S, cf * CFrame.new((0.4) * S, (3.7) * S, (-0.85) * S) * CFrame.Angles(0, 0, 0.15), "#d9343a", M.Fabric))
	-- cartola
	add(B.part(s, Vector3.new(0.12, 1.7, 1.7) * S, cf * CFrame.new((0) * S, (5.55) * S, (0) * S) * CFrame.Angles(0, 0, math.pi / 2), "#1d1d1d", M.SmoothPlastic, Enum.PartType.Cylinder))
	add(B.part(s, Vector3.new(1.0, 1.05, 1.05) * S, cf * CFrame.new((0) * S, (6.1) * S, (0) * S) * CFrame.Angles(0, 0, math.pi / 2), "#1d1d1d", M.SmoothPlastic, Enum.PartType.Cylinder))
	add(B.part(s, Vector3.new(0.2, 1.08, 1.08) * S, cf * CFrame.new((0) * S, (5.75) * S, (0) * S) * CFrame.Angles(0, 0, math.pi / 2), "#c8322b", M.Fabric, Enum.PartType.Cylinder))
	-- braços de galho
	for _, sx in { -1, 1 } do
		add(B.part(s, Vector3.new(1.8, 0.14, 0.14) * S, cf * CFrame.new((sx * 1.6) * S, (3.6) * S, (0) * S) * CFrame.Angles(0, 0, sx * 0.5), "#5a3a22", M.Wood))
	end
	s.Parent = m
	-- balanço suave (um "olá")
	local pivot = cf
	for _, p in parts do
		local off = pivot:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t)
			return pivot * CFrame.Angles(0, 0, math.sin(t * 1.6 + ph) * 0.05) * off
		end)
	end
end

-- pilha de presentes embrulhados
local function gifts(m: Model, x: number, z: number, seed: number)
	local cols = { { "#c8322b", "#f2c94c" }, { "#3d6ad9", "#f2efe6" }, { "#2f8a3a", "#d9343a" }, { "#f2efe6", "#c8322b" } }
	for i = 1, 3 do
		local c = cols[(i + seed) % #cols + 1]
		local sz = 0.9 + ((i + seed) % 2) * 0.5
		local gx, gz = x + (i - 2) * 1.3, z + ((i + seed) % 3 - 1) * 0.7
		B.box(m, sz, sz, sz, gx, 0, gz, c[1], M.SmoothPlastic, i * 0.5)
		B.box(m, sz + 0.04, sz + 0.04, 0.18, gx, -0.02, gz, c[2], M.Fabric, i * 0.5).CastShadow = false
		B.box(m, 0.18, sz + 0.04, sz + 0.04, gx, -0.02, gz, c[2], M.Fabric, i * 0.5).CastShadow = false
	end
end

-- trenó voando sobre a base (frente para -Z, como pede o Anim.path): renas puxando, saco de presentes e
-- um rastro de faíscas douradas
local function sleigh(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Treno"
	B.root(m)
	-- trenó vermelho com frisos dourados e esquis curvos
	B.box(m, 3.2, 1.4, 4.4, 0, 1.0, 1.2, "#c8322b", M.SmoothPlastic)
	B.box(m, 3.3, 0.18, 4.5, 0, 2.4, 1.2, "#f0c04a", M.Metal)
	B.box(m, 3.2, 1.6, 0.6, 0, 2.2, 3.1, "#c8322b", M.SmoothPlastic) -- encosto alto
	B.box(m, 3.3, 0.16, 0.7, 0, 3.8, 3.1, "#f0c04a", M.Metal)
	B.part(m, Vector3.new(3.0, 1.4, 1.4), CFrame.new(0, 1.7, -0.9), "#c8322b", M.SmoothPlastic, Enum.PartType.Cylinder) -- frente enrolada
	for _, x in { -1.3, 1.3 } do
		B.box(m, 0.22, 0.22, 5.6, x, 0.1, 0.9, "#f0c04a", M.Metal)
		B.part(m, Vector3.new(0.22, 1.2, 1.2), CFrame.new(x, 0.75, -1.9) * CFrame.Angles(0, 0, math.pi / 2), "#f0c04a", M.Metal, Enum.PartType.Cylinder).CastShadow = false
		for _, z in { -0.6, 2.4 } do
			B.box(m, 0.16, 0.9, 0.16, x, 0.2, z, "#f0c04a", M.Metal).CastShadow = false
		end
	end
	-- o bom velhinho: casaco vermelho, barba branca, gorro com pompom
	B.box(m, 1.6, 1.5, 1.2, 0, 2.3, 1.9, "#d9343a", M.Fabric)
	B.box(m, 1.65, 0.2, 1.25, 0, 2.8, 1.9, "#2a1c14", M.Leather)
	B.part(m, Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 4.2, 1.8), "#f0c29c", M.SmoothPlastic, Enum.PartType.Ball)
	B.part(m, Vector3.new(1.0, 0.9, 0.7), CFrame.new(0, 3.85, 1.35), "#f4f4f4", M.Fabric, Enum.PartType.Ball)
	B.part(m, Vector3.new(0.25, 1.25, 1.25), CFrame.new(0, 4.7, 1.8) * CFrame.Angles(0, 0, math.pi / 2), "#f4f4f4", M.Fabric, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 5.1, 1.9), "#d9343a", M.Fabric, Enum.PartType.Ball)
	B.part(m, Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 5.5, 2.3), "#f4f4f4", M.Fabric, Enum.PartType.Ball)
	for _, x in { -0.9, 0.9 } do
		B.box(m, 0.4, 0.4, 1.1, x, 2.9, 1.3, "#d9343a", M.Fabric) -- braços segurando as rédeas
	end
	-- saco de presentes atrás, com laços aparecendo
	B.part(m, Vector3.new(2.0, 2.2, 1.8), CFrame.new(0, 3.0, 3.9), "#8a5a2a", M.Fabric, Enum.PartType.Ball)
	for i, c in { "#3d8ad9", "#2f8a3a", "#f2c94c" } do
		B.box(m, 0.7, 0.7, 0.7, -0.6 + (i - 1) * 0.6, 3.8 + (i % 2) * 0.2, 3.8, c, M.SmoothPlastic, i * 0.5)
	end
	-- duas parelhas de renas com sininho dourado no pescoço
	for row = 0, 1 do
		for _, x in { -1.1, 1.1 } do
			local z = -4.6 - row * 3.4
			B.box(m, 1.0, 1.0, 2.0, x, 1.6, z, "#8a5a32", M.Fabric) -- corpo
			B.part(m, Vector3.new(0.6, 1.1, 0.6), CFrame.new(x, 2.6, z - 1.0) * CFrame.Angles(math.rad(-25), 0, 0), "#8a5a32", M.Fabric) -- pescoço
			B.part(m, Vector3.new(0.7, 0.7, 0.9), CFrame.new(x, 3.2, z - 1.5), "#8a5a32", M.Fabric, Enum.PartType.Ball) -- cabeça
			B.part(m, Vector3.new(0.25, 0.25, 0.25), CFrame.new(x, 3.1, z - 1.95), "#2a1c14", M.SmoothPlastic, Enum.PartType.Ball).CastShadow = false
			B.part(m, Vector3.new(0.3, 0.3, 0.3), CFrame.new(x, 2.4, z - 0.9), "#f0c04a", M.Neon, Enum.PartType.Ball).CastShadow = false
			for _, sx in { -0.25, 0.25 } do
				-- chifres
				B.part(m, Vector3.new(0.12, 0.9, 0.12), CFrame.new(x + sx, 3.85, z - 1.4) * CFrame.Angles(0, 0, sx * 1.6), "#d8c8a0", M.Wood).CastShadow = false
				B.part(m, Vector3.new(0.1, 0.5, 0.1), CFrame.new(x + sx * 1.9, 4.1, z - 1.2) * CFrame.Angles(math.rad(30), 0, sx * 2), "#d8c8a0", M.Wood).CastShadow = false
			end
			-- pernas esticadas, em pose de galope no ar
			for _, lz in { -0.7, 0.7 } do
				for _, sx in { -0.3, 0.3 } do
					B.part(m, Vector3.new(0.22, 1.1, 0.22), CFrame.new(x + sx, 0.9, z + lz) * CFrame.Angles(lz * 0.9, 0, 0), "#6a4428", M.Fabric).CastShadow = false
				end
			end
			B.part(m, Vector3.new(0.35, 0.35, 0.35), CFrame.new(x, 2.0, z + 1.05), "#f4f4f4", M.Fabric, Enum.PartType.Ball).CastShadow = false -- rabinho
		end
	end
	-- rédeas douradas até o trenó
	for _, x in { -1.1, 1.1 } do
		B.box(m, 0.08, 0.08, 7.0, x, 2.2, -4.2, "#f0c04a", M.Metal).CastShadow = false
	end
	-- rastro de faíscas atrás do trenó
	for k = 1, 10 do
		local sp = B.part(m, Vector3.new(1, 1, 1) * (0.7 - k * 0.05), CFrame.new(math.sin(k * 1.7) * 0.8, 1.2 + math.cos(k * 1.3) * 0.5, 5 + k * 1.6), k % 2 == 0 and "#ffe9a0" or "#fff6d8", M.Neon, Enum.PartType.Ball)
		sp.CastShadow = false
		sp.Transparency = math.min(0.85, 0.15 + k * 0.07)
	end
	m.Parent = parent
	return m
end

X.sleigh = sleigh

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "NatalBase"
	local ins = 2.05
	-- luzinhas no parapeito de dentro das 4 muralhas (no leste, pula o portão)
	lights(m, Vector3.new(LO + 4, 0, LO + ins), Vector3.new(HI - 4, 0, LO + ins))
	lights(m, Vector3.new(LO + 4, 0, HI - ins), Vector3.new(HI - 4, 0, HI - ins))
	lights(m, Vector3.new(LO + ins, 0, LO + 4), Vector3.new(LO + ins, 0, HI - 4))
	lights(m, Vector3.new(HI - ins, 0, LO + 4), Vector3.new(HI - ins, 0, HI - 4), GATE_Z - 11, GATE_Z + 11)
	-- guirlandas nas torres, viradas para o centro da base
	local mid = (LO + HI) / 2
	local center = Vector3.new(88, 0, 88)
	for _, c in { { LO, LO, 15 }, { HI, LO, 15 }, { LO, HI, 15 }, { HI, HI, 15 }, { mid, LO, 11 }, { mid, HI, 11 }, { LO, mid, 11 }, { HI, (GATE_Z + 8 + HI) / 2 + 6, 11 } } do
		local p = Vector3.new(c[1], 0, c[2])
		local dir = (center - p).Unit
		local r = c[3] / 2 + 0.25
		wreath(m, p + dir * (r + 0.2) + Vector3.new(0, 7.6, 0), dir, c[3] > 12 and 2.2 or 1.8)
	end
	-- guirlanda grande na viga do portão (lado de dentro)
	wreath(m, Vector3.new(HI - 2.2, 10.4, GATE_Z), Vector3.new(-1, 0, 0), 2.2)
	-- bonecos de neve e presentes perto das muralhas, onde a grama fica livre
	for i, p in { { 12, 24 }, { 12, 150 }, { 60, 10 }, { 168, 160 } } do
		-- de frente para o centro da base
		snowman(m, p[1], p[2], math.atan2(-(center.X - p[1]), -(center.Z - p[2])), i * 1.3)
		gifts(m, p[1] + 4.2, p[2] + 2.4, i)
	end
	-- trenó dando voltas bem alto sobre a base (rota em círculo)
	local loop = {}
	for k = 0, 35 do
		local a = -k / 36 * math.pi * 2
		table.insert(loop, Vector3.new(center.X + math.cos(a) * 150, 0, center.Z + math.sin(a) * 120))
	end
	Anim.path(sleigh(m), loop, 22, 58, 0)
	m.Parent = parent
	return m
end

-- liga/desliga conforme a data (chamado a cada estado)
function X.update(parent: Instance?)
	local want = parent ~= nil and G.xmasOn()
	if want and not model then
		model = build(parent :: Instance)
	elseif not want and model then
		model:Destroy()
		model = nil
	end
end

return X
