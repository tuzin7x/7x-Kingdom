-- 7x Kingdom — modelos 3D das decorações da base (cada uma cabe num quadrado de ~7 studs)
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local Decor = {}
local M = Enum.Material
local STONE, STONE2 = "#cfc8b4", "#a9a28e"

-- base de pedra comum a quase todas
local function plinth(m: Instance, x: number, z: number, w: number, h: number)
	B.box(m, w + 1.2, 0.3, w + 1.2, x, 0, z, STONE2, M.Concrete)
	B.box(m, w, h, w, x, 0.3, z, STONE, M.Limestone)
	return 0.3 + h
end

local BUILD = {}

function BUILD.flags(m, x, z)
	B.box(m, 8, 0.3, 2.4, x, 0, z, STONE2, M.Concrete)
	for i, col in { "#c8322b", "#e9b949", "#3d5a80", "#4f8a3a", "#c8322b" } do
		B.flag(m, x - 3.2 + (i - 1) * 1.6, 0.3, z - 0.6, 6 + (i % 2) * 0.8, col)
	end
end

function BUILD.garden(m, x, z)
	B.box(m, 7, 0.3, 7, x, 0, z, "#8a7a5a", M.Ground)
	local cols = { "#d23a4a", "#f0e6e0", "#e9b949", "#d23a4a" }
	for i, c in { { -2, -2 }, { 2, -2 }, { -2, 2 }, { 2, 2 } } do
		B.box(m, 2.4, 0.6, 2.4, x + c[1], 0.3, z + c[2], "#3d6b2c", M.Grass)
		for k = 0, 3 do
			local fx, fz = x + c[1] - 0.7 + (k % 2) * 1.4, z + c[2] - 0.7 + math.floor(k / 2) * 1.4
			local f = B.ball(m, 0.6, fx, 1.15, fz, cols[i], M.SmoothPlastic)
			f.CastShadow = false
		end
	end
	-- banco de praça no meio
	B.box(m, 2.2, 0.2, 0.7, x, 0.8, z, "#6b4a2a", M.Wood)
	B.box(m, 2.2, 0.6, 0.15, x, 1, z + 0.35, "#6b4a2a", M.Wood)
	for _, s in { -0.9, 0.9 } do
		B.box(m, 0.15, 0.5, 0.6, x + s, 0.3, z, "#2a2a2a", M.Metal)
	end
end

function BUILD.fountain(m, x, z)
	B.cyl(m, 7.5, 0.4, x, 0, z, STONE2, M.Concrete)
	B.cyl(m, 6.6, 1, x, 0.4, z, STONE, M.Limestone)
	local water = B.cyl(m, 5.8, 0.15, x, 1.3, z, "#4f8fbf", M.Glass)
	water.Transparency = 0.25
	water.CastShadow = false
	B.cyl(m, 1, 2.6, x, 1.4, z, STONE, M.Limestone)
	B.cyl(m, 2.6, 0.3, x, 3.8, z, STONE, M.Limestone)
	B.ball(m, 0.8, x, 4.4, z, "#e9b949", M.Metal)
	-- jatos de água subindo e descendo
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2
		local jet = B.part(m, Vector3.new(0.25, 1.6, 0.25), CFrame.new(x + math.cos(a) * 1.4, 3.4, z + math.sin(a) * 1.4), "#bfe6ff", M.Neon)
		jet.Transparency = 0.45
		jet.CastShadow = false
		Anim.bob(jet, 0.35, 3, i * 1.5)
	end
end

function BUILD.obelisk(m, x, z)
	local y = plinth(m, x, z, 4.6, 1)
	B.box(m, 2.4, 0.8, 2.4, x, y, z, STONE2, M.Limestone)
	-- obelisco afinando em blocos
	for i = 0, 5 do
		local w = 1.8 - i * 0.22
		B.box(m, w, 1.6, w, x, y + 0.8 + i * 1.6, z, STONE, M.Limestone)
	end
	B.part(m, Vector3.new(0.5, 0.5, 0.5), CFrame.new(x, y + 10.6, z) * CFrame.Angles(0, math.pi / 4, math.pi / 4), "#e9b949", M.Metal)
	-- chama eterna na frente
	B.cyl(m, 1, 0.5, x, y, z + 2, "#3a3a36", M.Metal)
	local fire = Instance.new("Fire")
	fire.Size = 2
	fire.Heat = 4
	local holder = B.part(m, Vector3.new(0.3, 0.3, 0.3), CFrame.new(x, y + 0.6, z + 2), "#3a3a36", M.Metal)
	holder.Transparency = 1
	fire.Parent = holder
	-- coroas de flores
	for _, s in { -1, 1 } do
		B.cylH(m, 1.1, 0.3, CFrame.new(x + s * 1.6, y + 0.6, z + 1.3) * CFrame.Angles(0, math.pi / 2, 0), "#3d6b2c", M.Grass)
	end
end

function BUILD.search(m, x, z)
	B.box(m, 7, 0.3, 4, x, 0, z, STONE2, M.Concrete)
	for i, s in { -2, 2 } do
		B.cyl(m, 2.4, 0.8, x + s, 0.3, z, "#b9a77a", M.Fabric)
		B.cyl(m, 1, 1.4, x + s, 1.1, z, "#3a3f30", M.Metal)
		local pivot = CFrame.new(x + s, 2.6, z)
		local head = B.cylH(m, 1.4, 1.2, pivot * CFrame.Angles(0, 0, math.rad(55)), "#4a5038", M.Metal)
		local lens = B.part(m, Vector3.new(0.1, 1.2, 1.2), pivot * CFrame.Angles(0, 0, math.rad(55)) * CFrame.new(0.62, 0, 0), "#fff6c8", M.Neon, Enum.PartType.Cylinder)
		lens.CastShadow = false
		B.lit(lens)
		-- facho de luz: só aparece à noite (peças "lit" acendem com os postes)
		local beam = B.part(m, Vector3.new(1.6, 60, 1.6), pivot * CFrame.Angles(0, 0, math.rad(-35)) * CFrame.new(0, 30.5, 0), "#fff3c4", M.Neon)
		beam.CastShadow = false
		B.nightOnly(beam, 0.8)
		for _, p in { head, lens, beam } do
			Anim.sway(p, pivot, 0.9, 0.35, i * 2)
		end
	end
end

function BUILD.tankmon(m, x, z)
	local y = plinth(m, x, z, 6, 1.4)
	B.tank(m, CFrame.new(x, y + 0.6, z) * CFrame.Angles(0, math.rad(-30), 0), "#5a6648", 0.85)
	B.box(m, 2.6, 0.7, 0.1, x, 0.7, z + 3.05, "#b08a3a", M.Metal)
end

function BUILD.planemon(m, x, z)
	local y = plinth(m, x, z, 4, 0.8)
	-- coluna inclinada e o caça subindo
	B.part(m, Vector3.new(0.8, 6, 0.8), CFrame.new(x, y + 3, z) * CFrame.Angles(math.rad(-12), 0, 0), "#8a8478", M.Metal)
	local plane = B.plane(m, "#6e7d50")
	plane:PivotTo(CFrame.new(x, y + 6.6, z - 0.6) * CFrame.Angles(math.rad(22), math.rad(-25), math.rad(-10)))
end

function BUILD.arch(m, x, z)
	B.box(m, 9, 0.3, 3.4, x, 0, z, STONE2, M.Concrete)
	for _, s in { -3, 3 } do
		B.box(m, 2.4, 6, 2.6, x + s, 0.3, z, STONE, M.Limestone)
		B.box(m, 2.6, 0.4, 2.8, x + s, 0.3, z, STONE2, M.Limestone)
	end
	B.box(m, 8.6, 2, 2.8, x, 6.3, z, STONE, M.Limestone)
	B.box(m, 9, 0.5, 3, x, 8.3, z, STONE2, M.Limestone)
	-- arco: blocos em semicírculo sob a viga
	for i = 1, 5 do
		local a = i / 6 * math.pi
		B.part(m, Vector3.new(1.1, 0.8, 2.6), CFrame.new(x - math.cos(a) * 1.9, 4.6 + math.sin(a) * 1.4, z) * CFrame.Angles(0, 0, a - math.pi / 2), STONE, M.Limestone)
	end
	-- estandartes e friso dourado
	B.box(m, 8.6, 0.3, 0.1, x, 7.2, z + 1.45, "#b08a3a", M.Metal)
	for _, s in { -3, 3 } do
		local f = B.part(m, Vector3.new(1.4, 3, 0.1), CFrame.new(x + s, 4, z + 1.36), "#c8322b", M.Fabric)
		f.CastShadow = false
	end
	B.flag(m, x, 8.8, z, 3, "#e9b949")
end

-- monta a decoração no espaço; devolve o modelo
function Decor.build(parent: Instance, id: string, x: number, z: number): Model?
	local fn = BUILD[id]
	if not fn then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "Decor_" .. id
	fn(m, x, z)
	m.Parent = parent
	return m
end

-- marcador de espaço vazio: placa de concreto com moldura (o jogador vê onde dá para decorar)
function Decor.empty(parent: Instance, x: number, z: number): Model
	local m = Instance.new("Model")
	m.Name = "DecorVazio"
	local p = B.box(m, 6, 0.12, 6, x, 0.4, z, "#b9b2a0", M.Concrete)
	p.CastShadow = false
	for _, e in { { 0, -3, 6, 0.3 }, { 0, 3, 6, 0.3 }, { -3, 0, 0.3, 6 }, { 3, 0, 0.3, 6 } } do
		local b = B.box(m, e[3], 0.2, e[4], x + e[1], 0.4, z + e[2], "#8a8478", M.Concrete)
		b.CastShadow = false
	end
	m.Parent = parent
	return m
end

return Decor
