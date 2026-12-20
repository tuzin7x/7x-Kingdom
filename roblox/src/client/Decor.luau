-- 7x Kingdom — modelos 3D das decorações da base (cada uma cabe num quadrado de ~7 studs)
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Models3D = require(script.Parent:WaitForChild("Models3D"))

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

-- ===================== Marco da Nação: o monumento famoso de cada país =====================
local MARCO = {}
local GOLDC = "#e0b443"

-- relógio de quatro faces com ponteiros girando devagar (Big Ben e torre do Kremlin)
local function clocks(m: Instance, x: number, y: number, z: number, half: number, d: number)
	for i = 0, 3 do
		local a = i * math.pi / 2
		local out = CFrame.new(x, y, z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, half)
		B.part(m, Vector3.new(0.12, d + 0.3, d + 0.3), out * CFrame.Angles(0, math.pi / 2, 0), GOLDC, M.Metal, Enum.PartType.Cylinder)
		local face = B.part(m, Vector3.new(0.14, d, d), out * CFrame.new(0, 0, 0.02) * CFrame.Angles(0, math.pi / 2, 0), "#f6f1dc", M.SmoothPlastic, Enum.PartType.Cylinder)
		face.CastShadow = false
		B.lit(face)
		local hand = B.part(m, Vector3.new(0.12, d * 0.42, 0.05), out * CFrame.new(0, d * 0.18, 0.1), "#1f1d1a", M.Metal)
		hand.CastShadow = false
		local piv = out * CFrame.new(0, 0, 0.1)
		Anim.add(hand, function(t: number)
			return piv * CFrame.Angles(0, 0, -t * 0.25 + i) * CFrame.new(0, d * 0.18, 0)
		end)
	end
end

-- Brasil: Cristo de braços abertos no alto de um morro verde
function MARCO.br(m, x, z)
	B.ball(m, 7.4, x, -1.2, z, "#5f8f3a", M.Grass)
	B.ball(m, 4.4, x + 1.2, 1.2, z - 0.8, "#7d7a6a", M.Rock)
	B.ball(m, 3.6, x - 1.6, 1.4, z + 0.6, "#4f7d32", M.Grass)
	local y = 2.6
	B.box(m, 1.8, 1.6, 1.8, x, y, z, "#d9d4c4", M.Limestone)
	B.box(m, 2.2, 0.3, 2.2, x, y + 1.6, z, "#c8c2b0", M.Limestone)
	local W = "#ece8dc"
	-- manto afinando para cima, braços estendidos, cabeça
	B.box(m, 1.5, 2.6, 1.2, x, y + 1.9, z, W, M.Marble)
	B.box(m, 1.25, 2.2, 1.0, x, y + 4.5, z, W, M.Marble)
	B.box(m, 7.4, 0.62, 0.62, x, y + 6.0, z, W, M.Marble)
	B.box(m, 0.85, 0.9, 0.8, x, y + 6.0, z, W, M.Marble)
	B.ball(m, 0.95, x, y + 7.35, z, W, M.Marble)
	-- holofotes dourados acesos no pé à noite
	for _, s2 in { -1, 1 } do
		B.lit(B.box(m, 0.4, 0.3, 0.4, x + s2 * 1.1, y + 1.6, z + 1.1, "#ffe7a0", M.Glass))
	end
end

-- Estados Unidos: estátua de cobre verde com a tocha acesa sobre o pedestal de pedra
function MARCO.us(m, x, z)
	local y = plinth(m, x, z, 5, 0.6)
	B.box(m, 3.6, 2.6, 3.6, x, y, z, "#c9c0a8", M.Granite)
	B.box(m, 4, 0.4, 4, x, y + 2.6, z, "#b9b09a", M.Granite)
	B.box(m, 2.8, 1.4, 2.8, x, y + 3, z, "#c9c0a8", M.Granite)
	local G = "#5fa89a"
	local b = y + 4.4
	B.cyl(m, 1.9, 1.2, x, b, z, G, M.Metal)
	B.cyl(m, 1.6, 2.4, x, b + 1.2, z, G, M.Metal)
	B.cyl(m, 1.25, 1.6, x, b + 3.6, z, G, M.Metal)
	B.ball(m, 1.1, x, b + 5.7, z, G, M.Metal)
	-- coroa de raios
	for i = 0, 6 do
		local a = -math.pi / 2 + (i - 3) * 0.32
		B.part(m, Vector3.new(0.12, 0.9, 0.12), CFrame.new(x, b + 6.0, z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.3, 0.55) * CFrame.Angles(0.5, 0, 0), G, M.Metal).CastShadow = false
	end
	-- braço erguido com a tocha (chama dourada acesa) e a tábua no outro braço
	B.part(m, Vector3.new(0.4, 2.8, 0.4), CFrame.new(x + 0.75, b + 6.0, z) * CFrame.Angles(0, 0, -0.12), G, M.Metal)
	B.cyl(m, 0.55, 0.6, x + 0.92, b + 7.3, z, G, M.Metal)
	local flame = B.part(m, Vector3.new(0.55, 0.9, 0.55), CFrame.new(x + 0.92, b + 8.3, z), "#ffc94a", M.Neon, Enum.PartType.Ball)
	flame.CastShadow = false
	local l = Instance.new("PointLight")
	l.Color = Color3.fromHex("#ffcf6a")
	l.Range = 14
	l.Brightness = 1.5
	l.Parent = flame
	Anim.bob(flame, 0.12, 4)
	B.part(m, Vector3.new(0.3, 1.2, 0.8), CFrame.new(x - 0.85, b + 3.6, z + 0.25) * CFrame.Angles(0.2, 0, 0.25), G, M.Metal)
end

-- União Soviética: torre de tijolo vermelho do Kremlin com relógio e pináculo verde
function MARCO.su(m, x, z)
	local y = plinth(m, x, z, 5, 0.4)
	local R, R2 = "#b8433a", "#9a362e"
	B.box(m, 4.2, 4.4, 4.2, x, y, z, R, M.Brick)
	B.box(m, 2.2, 2.6, 0.3, x, y, z + 2.05, "#3a2a20", M.Wood) -- portão
	B.box(m, 4.6, 0.4, 4.6, x, y + 4.4, z, "#f0ece0", M.Limestone)
	B.box(m, 3.4, 3, 3.4, x, y + 4.8, z, R, M.Brick)
	clocks(m, x, y + 6.3, z, 1.72, 2.2)
	B.box(m, 3.8, 0.35, 3.8, x, y + 7.8, z, "#f0ece0", M.Limestone)
	B.box(m, 2.4, 2, 2.4, x, y + 8.15, z, R2, M.Brick)
	-- pináculo verde em degraus e a joia vermelha acesa no topo
	for i = 0, 4 do
		local w = 2.0 - i * 0.38
		B.box(m, w, 1.1, w, x, y + 10.15 + i * 1.1, z, "#3f7a55", M.Slate, math.pi / 4)
	end
	local gem = B.part(m, Vector3.new(1.1, 1.1, 1.1), CFrame.new(x, y + 16.3, z), "#ff3b30", M.Neon, Enum.PartType.Ball)
	gem.CastShadow = false
	Anim.spin(gem, 0.6)
end

-- Reino Unido: torre do relógio de pedra clara com quatro faces e telhado pontudo
function MARCO.uk(m, x, z)
	local y = plinth(m, x, z, 4.6, 0.4)
	local S, S2 = "#d6bd84", "#b99c62"
	B.box(m, 3.4, 9, 3.4, x, y, z, S, M.Sandstone)
	-- frisos verticais e janelas góticas
	for i = 0, 3 do
		local a = i * math.pi / 2
		for k = -1, 1 do
			B.part(m, Vector3.new(0.18, 8.6, 0.12), CFrame.new(x, y + 4.5, z) * CFrame.Angles(0, a, 0) * CFrame.new(k * 1.05, 0, 1.72), S2, M.Sandstone).CastShadow = false
		end
	end
	B.box(m, 3.9, 0.4, 3.9, x, y + 9, z, S2, M.Sandstone)
	B.box(m, 3.6, 3.2, 3.6, x, y + 9.4, z, S, M.Sandstone)
	clocks(m, x, y + 11, z, 1.82, 2.6)
	B.box(m, 3.9, 0.4, 3.9, x, y + 12.6, z, GOLDC, M.Metal)
	B.box(m, 2.6, 1.6, 2.6, x, y + 13, z, S2, M.Sandstone)
	-- telhado pontudo de ardósia com remate dourado
	for i = 0, 4 do
		local w = 2.8 - i * 0.55
		B.box(m, w, 0.9, w, x, y + 14.6 + i * 0.9, z, "#3c4a52", M.Slate)
	end
	B.part(m, Vector3.new(0.18, 1.6, 0.18), CFrame.new(x, y + 19.9, z), GOLDC, M.Metal)
	B.ball(m, 0.4, x, y + 20.8, z, GOLDC, M.Metal)
end

-- França: torre de ferro em treliça com pernas abertas, arco e farol girando no topo
function MARCO.fr(m, x, z)
	B.box(m, 7, 0.3, 7, x, 0, z, STONE2, M.Concrete)
	local I = "#8a6444"
	local y = 0.3
	-- quatro pernas inclinadas para dentro
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local a = Vector3.new(x + c[1] * 2.9, y, z + c[2] * 2.9)
		local b2 = Vector3.new(x + c[1] * 1.3, y + 6, z + c[2] * 1.3)
		B.part(m, Vector3.new(0.7, 0.7, (b2 - a).Magnitude), CFrame.lookAt((a + b2) / 2, b2), I, M.Metal)
		B.box(m, 1.0, 0.6, 1.0, a.X, y, a.Z, STONE2, M.Concrete)
	end
	-- arcos entre as pernas e a primeira plataforma
	for i = 0, 3 do
		local a = i * math.pi / 2
		for k = 1, 5 do
			local t = k / 6 * math.pi
			local ang = math.atan2(math.cos(t) * 1.3, math.sin(t) * 2.0)
			B.part(m, Vector3.new(0.95, 0.35, 0.35), CFrame.new(x, y, z) * CFrame.Angles(0, a, 0) * CFrame.new(-math.cos(t) * 2.0, 2.6 + math.sin(t) * 1.6, 2.05) * CFrame.Angles(0, 0, ang), I, M.Metal).CastShadow = false
		end
	end
	B.box(m, 4, 0.5, 4, x, y + 5.6, z, I, M.Metal)
	-- segundo trecho afinando e a segunda plataforma
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local a = Vector3.new(x + c[1] * 1.4, y + 6.1, z + c[2] * 1.4)
		local b2 = Vector3.new(x + c[1] * 0.6, y + 11.5, z + c[2] * 0.6)
		B.part(m, Vector3.new(0.45, 0.45, (b2 - a).Magnitude), CFrame.lookAt((a + b2) / 2, b2), I, M.Metal)
	end
	B.box(m, 2, 0.4, 2, x, y + 11.3, z, I, M.Metal)
	B.part(m, Vector3.new(0.7, 6.5, 0.7), CFrame.new(x, y + 14.9, z), I, M.Metal)
	B.box(m, 1.1, 0.5, 1.1, x, y + 18.1, z, I, M.Metal)
	B.part(m, Vector3.new(0.14, 2.4, 0.14), CFrame.new(x, y + 19.8, z), "#3a3a36", M.Metal)
	-- farol do topo varrendo o céu (o facho só aparece à noite)
	local piv = CFrame.new(x, y + 18.9, z)
	local lamp = B.part(m, Vector3.new(0.5, 0.5, 0.5), piv, "#fff3c4", M.Neon, Enum.PartType.Ball)
	lamp.CastShadow = false
	local beam = B.part(m, Vector3.new(0.6, 0.6, 26), piv * CFrame.new(0, 0, -13.3), "#fff3c4", M.Neon)
	beam.CastShadow = false
	B.nightOnly(beam, 0.82)
	Anim.orbit(beam, piv, 0.7)
end

-- o marco segue a nação do jogador; sem nação ainda, um obelisco
function BUILD.landmark(m, x, z, nation)
	local fn = MARCO[nation or ""]
	if fn then
		fn(m, x, z)
	else
		BUILD.obelisk(m, x, z)
	end
end

-- largura dos modelos do Blender (maior medida no chão), para não esticar as torres finas
local MESH_W = { decor_landmark_br = 7.4, decor_landmark_us = 7, decor_landmark_su = 4.6, decor_landmark_uk = 4, decor_landmark_fr = 7 }

-- monta a decoração no espaço; devolve o modelo
function Decor.build(parent: Instance, id: string, x: number, z: number, nation: string?): Model?
	local fn = BUILD[id]
	if not fn then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "Decor_" .. id
	-- modelo do Blender, quando enviado (o Marco da Nação tem um por país, no tamanho original)
	local nome = if id == "landmark" then "decor_landmark_" .. tostring(nation) else "decor_" .. id
	local mesh = Models3D.place(nome, CFrame.new(x, 0.4, z), MESH_W[nome] or 7)
	if mesh then
		mesh.Parent = m
	else
		fn(m, x, z, nation)
	end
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
