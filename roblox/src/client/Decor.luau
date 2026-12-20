-- 7x Kingdom — modelos 3D das decorações da base (cada uma cabe num quadrado de ~7 studs)
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Models3D = require(script.Parent:WaitForChild("Models3D"))
local Castle = require(script.Parent:WaitForChild("Castle"))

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
local ST, ST_DK, ST_LT, GOLD = Castle.STONE, Castle.STONE_DK, Castle.STONE_LT, Castle.GOLD
local IRON = "#2f3338"
local V3 = Vector3.new

-- pedestal no visual novo: degrau escuro, corpo de pedra clara, friso dourado e cornija. Devolve o topo.
local function pedestal(m: Instance, x: number, z: number, w: number, h: number, d: number?): number
	local dd = d or w
	B.box(m, w + 1.4, 0.75, dd + 1.4, x, 0, z, ST_DK, M.Cobblestone)
	B.box(m, w, h, dd, x, 0.75, z, ST, M.Limestone)
	B.box(m, w + 0.12, 0.2, dd + 0.12, x, 0.75 + h - 0.45, z, GOLD, M.Metal).CastShadow = false
	B.box(m, w + 0.45, 0.3, dd + 0.45, x, 0.75 + h - 0.1, z, ST_LT, M.Limestone)
	return 0.75 + h + 0.2
end
-- placa dourada na frente (+Z) de uma face
local function plaque(m: Instance, x: number, y: number, z: number, w: number)
	B.part(m, V3(w + 0.2, 0.75, 0.1), CFrame.new(x, y, z + 0.02), "#7a3b5a", M.SmoothPlastic).CastShadow = false
	B.part(m, V3(w, 0.55, 0.14), CFrame.new(x, y, z + 0.06), GOLD, M.Metal).CastShadow = false
end
-- tufo de flores (bola verde com flores coloridas em volta)
local ROSES = { "#d23a4a", "#f06a8a", "#f4f1e8", "#e9b949", "#c8322b" }
local function bush(m: Instance, x: number, y: number, z: number, s: number, seed: number)
	B.ball(m, s, x, y + s * 0.4, z, "#3f7d32", M.Grass)
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2 + seed
		local f = B.ball(m, s * 0.34, x + math.cos(a) * s * 0.36, y + s * 0.62, z + math.sin(a) * s * 0.36, ROSES[(seed + k) % #ROSES + 1], M.SmoothPlastic)
		f.CastShadow = false
	end
end

-- Fileira de Bandeiras: cinco mastros em arco sobre base de pedra, o do meio mais alto
function BUILD.flags(m, x, z)
	B.box(m, 8.4, 0.75, 3.6, x, 0, z, ST_DK, M.Cobblestone)
	B.box(m, 7.8, 0.3, 3, x, 0.75, z, ST_LT, M.Limestone)
	B.box(m, 7.9, 0.12, 0.12, x, 0.95, z + 1.52, GOLD, M.Metal).CastShadow = false
	for i, col in { "#c8322b", "#e9b949", "#2f62b8", "#4f8a3a", "#c8322b" } do
		local o = i - 3
		local fx, fz = x + o * 1.65, z - 0.5 + math.abs(o) * 0.45
		B.cyl(m, 0.9, 0.5, fx, 1.05, fz, ST, M.Limestone)
		B.cyl(m, 1.05, 0.15, fx, 1.5, fz, GOLD, M.Metal).CastShadow = false
		B.flag(m, fx, 1.6, fz - 0.9, 6.6 - math.abs(o) * 0.7, col)
	end
	bush(m, x - 3.4, 1.05, z + 1, 0.9, 1)
	bush(m, x + 3.4, 1.05, z + 1, 0.9, 3)
end

-- Jardim de Rosas: mureta de pedra com cantos dourados, quatro canteiros de rosas, caminho em cruz,
-- arco de treliça florido e banco no meio
function BUILD.garden(m, x, z)
	B.box(m, 7.4, 0.6, 7.4, x, 0, z, "#6b4a32", M.Ground)
	-- caminho em cruz
	B.box(m, 1.4, 0.66, 7, x, 0, z, "#d6c9a8", M.Pavement).CastShadow = false
	B.box(m, 7, 0.66, 1.4, x, 0, z, "#d6c9a8", M.Pavement).CastShadow = false
	-- mureta baixa com remates dourados nos cantos
	for _, e in { { 0, -3.55, 7.4, 0.35 }, { 0, 3.55, 7.4, 0.35 }, { -3.55, 0, 0.35, 7.4 }, { 3.55, 0, 0.35, 7.4 } } do
		B.box(m, e[3], 1, e[4], x + e[1], 0, z + e[2], ST_LT, M.Limestone).CastShadow = false
	end
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		B.box(m, 0.7, 1.3, 0.7, x + c[1] * 3.55, 0, z + c[2] * 3.55, ST, M.Limestone).CastShadow = false
		B.ball(m, 0.5, x + c[1] * 3.55, 1.5, z + c[2] * 3.55, GOLD, M.Metal).CastShadow = false
	end
	-- canteiros de rosas (cada um de uma cor)
	for i, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local cx, cz = x + c[1] * 1.9, z + c[2] * 1.9
		B.box(m, 2.4, 0.75, 2.4, cx, 0, cz, "#4f8a35", M.Grass).CastShadow = false
		for k = 0, 3 do
			local fx, fz = cx - 0.6 + (k % 2) * 1.2, cz - 0.6 + math.floor(k / 2) * 1.2
			B.ball(m, 0.85, fx, 1.0, fz, "#3f7d32", M.Grass).CastShadow = false
			local f = B.ball(m, 0.55, fx, 1.35, fz, ROSES[i], M.SmoothPlastic)
			f.CastShadow = false
		end
	end
	-- arco de treliça branca coberto de rosas sobre o caminho do fundo
	for _, sx in { -0.9, 0.9 } do
		B.box(m, 0.22, 2.8, 0.22, x + sx, 0.6, z - 2.6, "#f4f1e8", M.Wood).CastShadow = false
	end
	local arc = B.part(m, V3(0.3, 2.1, 2.1), CFrame.new(x, 3.4, z - 2.6) * CFrame.Angles(0, math.pi / 2, 0), "#3f7d32", M.Grass, Enum.PartType.Cylinder)
	arc.CastShadow = false
	for k = 0, 4 do
		local a = k / 4 * math.pi
		local f = B.ball(m, 0.45, x + math.cos(a) * 1.05, 3.4 + math.sin(a) * 1.05, z - 2.45, ROSES[k % 3 + 1], M.SmoothPlastic)
		f.CastShadow = false
	end
	-- banco de praça olhando para a frente
	local cf = CFrame.new(x, 0.66, z + 0.1)
	B.part(m, V3(1.9, 0.18, 0.6), cf * CFrame.new(0, 0.6, 0), "#9a6236", M.Wood).CastShadow = false
	B.part(m, V3(1.9, 0.5, 0.14), cf * CFrame.new(0, 1.0, -0.3), "#9a6236", M.Wood).CastShadow = false
	for _, sx in { -0.8, 0.8 } do
		B.part(m, V3(0.14, 0.6, 0.6), cf * CFrame.new(sx, 0.3, 0), IRON, M.Metal).CastShadow = false
	end
end

-- Chafariz da Vitória: tanque de pedra com borda dourada, duas taças, água caindo e jatos com gotas em arco
function BUILD.fountain(m, x, z)
	B.cyl(m, 7.6, 0.75, x, 0, z, ST_DK, M.Cobblestone)
	B.cyl(m, 6.8, 1.2, x, 0.75, z, ST, M.Limestone)
	B.cyl(m, 7.1, 0.3, x, 1.65, z, ST_LT, M.Limestone).CastShadow = false
	B.cyl(m, 6.86, 0.14, x, 1.2, z, GOLD, M.Metal).CastShadow = false
	local water = B.cyl(m, 6, 0.14, x, 1.95, z, "#4aa6d8", M.Glass)
	water.Transparency = 0.2
	water.CastShadow = false
	-- ondinha que pulsa na água
	local ring = B.cyl(m, 3.4, 0.08, x, 2.08, z, "#cfefff", M.Neon)
	ring.Transparency = 0.6
	ring.CastShadow = false
	local ringCf = ring.CFrame
	Anim.add(ring, function(t: number)
		local k = (t * 0.6) % 1
		ring.Size = V3(0.08, 2.2 + k * 3.6, 2.2 + k * 3.6)
		ring.Transparency = 0.45 + k * 0.5
		return ringCf
	end)
	-- coluna, taça de baixo, taça de cima e remate dourado
	B.cyl(m, 1.1, 2.4, x, 1.95, z, ST_LT, M.Limestone)
	B.cyl(m, 3.6, 0.35, x, 3.9, z, ST, M.Limestone)
	B.cyl(m, 3.7, 0.12, x, 4.2, z, GOLD, M.Metal).CastShadow = false
	local w1 = B.cyl(m, 3.2, 0.1, x, 4.22, z, "#6fc1ee", M.Glass)
	w1.Transparency = 0.25
	w1.CastShadow = false
	B.cyl(m, 0.7, 1.4, x, 4.3, z, ST_LT, M.Limestone)
	B.cyl(m, 1.9, 0.3, x, 5.6, z, ST, M.Limestone)
	B.cyl(m, 2, 0.1, x, 5.85, z, GOLD, M.Metal).CastShadow = false
	Castle.finial(m, x, 5.95, z, 0.9)
	-- cortina de água caindo das taças
	for _, v in { { 3.75, 4.25, 2.4 }, { 2.05, 5.9, 1.5 } } do
		local cur = B.cyl(m, v[1], v[3] - 0.1, x, v[2] - v[3], z, "#bfe6ff", M.Glass)
		cur.Transparency = 0.7
		cur.CastShadow = false
	end
	-- jatos em arco: gotas saem da borda e caem no tanque (cada uma num ponto do ciclo)
	local ly = B.lift
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local drop = B.part(m, V3(0.4, 0.4, 0.4), CFrame.new(x, 2, z), "#dff4ff", M.Neon, Enum.PartType.Ball)
		drop.CastShadow = false
		drop.Transparency = 0.15
		Anim.add(drop, function(t: number)
			local u = (t * 0.9 + i / 6) % 1
			local r = 3.1 - u * 1.5
			local y = 2.3 + math.sin(u * math.pi) * 1.8
			return CFrame.new(x + math.cos(a) * r, y + ly, z + math.sin(a) * r)
		end)
		local spout = B.part(m, V3(0.35, 0.5, 0.35), CFrame.new(x + math.cos(a) * 3.15, 2.2, z + math.sin(a) * 3.15), GOLD, M.Metal)
		spout.CastShadow = false
	end
	-- borrifo no topo
	local spray = B.ball(m, 0.6, x, 7.3, z, "#e6f7ff", M.Neon)
	spray.Transparency = 0.3
	spray.CastShadow = false
	Anim.bob(spray, 0.25, 3)
end

-- Obelisco ao Soldado Desconhecido: escadaria, obelisco afinando com ponta dourada, coroas de flores
-- e chama eterna num braseiro dourado
function BUILD.obelisk(m, x, z)
	local y = pedestal(m, x, z, 4.6, 0.9)
	B.box(m, 3, 0.6, 3, x, y, z, ST_LT, M.Limestone)
	B.box(m, 2.1, 4.6, 2.1, x, y + 0.6, z, ST, M.Limestone)
	B.box(m, 2.2, 0.18, 2.2, x, y + 5.2, z, GOLD, M.Metal).CastShadow = false
	B.box(m, 1.6, 3.6, 1.6, x, y + 5.38, z, ST, M.Limestone)
	local top = Castle.cone(m, 1.1, 1.6, x, y + 8.98, z, GOLD, 4, M.Metal, math.pi / 4)
	B.ball(m, 0.4, x, top, z, GOLD, M.Metal).CastShadow = false
	-- estrela dourada na face da frente
	B.part(m, V3(0.9, 0.9, 0.1), CFrame.new(x, y + 3.6, z + 1.08) * CFrame.Angles(0, 0, math.pi / 4), GOLD, M.Metal).CastShadow = false
	plaque(m, x, y + 1.6, z + 1.05, 1.4)
	-- coroas de flores dos lados
	for _, s in { -1, 1 } do
		local wr = B.cylH(m, 1.2, 0.3, CFrame.new(x + s * 1.75, y + 0.95, z + 1.35) * CFrame.Angles(0, math.pi / 2, 0), "#3f7d32", M.Grass)
		wr.CastShadow = false
		B.ball(m, 0.45, x + s * 1.75, y + 0.5, z + 1.55, "#d23a4a", M.SmoothPlastic).CastShadow = false
	end
	-- chama eterna na frente
	Castle.torch(m, x, 0.75, z + 3.05, 0.9)
end

-- Holofotes Antiaéreos: plataforma com faixa de aviso, sacos de areia e dois holofotes no garfo dourado
function BUILD.search(m, x, z)
	B.box(m, 7.6, 0.75, 4.4, x, 0, z, ST_DK, M.Cobblestone)
	B.box(m, 7, 0.25, 3.8, x, 0.75, z, "#8f8a7c", M.Concrete)
	for k = 0, 6 do
		local p = B.box(m, 0.5, 0.06, 0.2, x - 3 + k, 1.0, z + 1.75, k % 2 == 0 and "#e9b949" or "#2a2a2a", M.SmoothPlastic, math.rad(35))
		p.CastShadow = false
	end
	for i, s in { -1.8, 1.8 } do
		local cx = x + s
		B.cyl(m, 2.7, 0.7, cx, 1, z, "#c2ad7a", M.Fabric)
		B.cyl(m, 1.6, 0.5, cx, 1.7, z, "#4f5a3a", M.Metal)
		-- garfo dourado
		for _, o in { -0.95, 0.95 } do
			B.box(m, 0.22, 1.2, 0.4, cx + o, 2.1, z, GOLD, M.Metal).CastShadow = false
		end
		local pivot = CFrame.new(cx, 2.9, z)
		local tilt = CFrame.Angles(0, math.pi + s * 0.35, 0) * CFrame.Angles(math.rad(50), 0, 0)
		local drum = B.part(m, V3(1.5, 1.5, 1.6), pivot * tilt * CFrame.Angles(0, math.pi / 2, 0), "#4f5a3a", M.Metal, Enum.PartType.Cylinder)
		local rim = B.part(m, V3(0.2, 1.7, 1.7), pivot * tilt * CFrame.new(0, 0, -0.82) * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Metal, Enum.PartType.Cylinder)
		rim.CastShadow = false
		local lens = B.part(m, V3(0.1, 1.3, 1.3), pivot * tilt * CFrame.new(0, 0, -0.95) * CFrame.Angles(0, math.pi / 2, 0), "#fff6c8", M.Neon, Enum.PartType.Cylinder)
		lens.CastShadow = false
		-- facho de luz: só aparece à noite
		local beam = B.part(m, V3(1.6, 1.6, 60), pivot * tilt * CFrame.new(0, 0, -31), "#fff3c4", M.Neon)
		beam.CastShadow = false
		B.nightOnly(beam, 0.8)
		for _, p in { drum, rim, lens, beam } do
			Anim.sway(p, pivot, 0.9, 0.35, i * 2)
		end
	end
end

-- Monumento do Tanque: pedestal de pedra com friso dourado, rampa de degraus e placa
function BUILD.tankmon(m, x, z)
	local y = pedestal(m, x, z, 6, 1.4, 5)
	B.tank(m, CFrame.new(x, y + 0.6, z) * CFrame.Angles(0, math.rad(-30), 0), "#5a6648", 0.85)
	plaque(m, x, 1.45, z + 2.52, 2.6)
	for _, s in { -1, 1 } do
		B.cyl(m, 0.6, 1.2, x + s * 3.4, 0.75, z + 3.1, ST_LT, M.Limestone).CastShadow = false
		B.ball(m, 0.45, x + s * 3.4, 2.05, z + 3.1, GOLD, M.Metal).CastShadow = false
	end
end

-- Caça em Pedestal: pedestal com placa, coluna com rastro de fumaça branca e o caça subindo
function BUILD.planemon(m, x, z)
	local y = pedestal(m, x, z, 4, 0.9)
	plaque(m, x, 1.3, z + 2.02, 2)
	-- rastro em curva (três gomos de nuvem) e coluna inclinada
	for k = 0, 2 do
		local c = B.ball(m, 1.3 - k * 0.15, x - 0.2 + k * 0.15, y + 0.9 + k * 1.7, z + 0.5 - k * 0.35, "#f4f1e8", M.SmoothPlastic)
		c.CastShadow = false
	end
	B.part(m, V3(0.6, 6, 0.6), CFrame.new(x, y + 3, z) * CFrame.Angles(math.rad(-12), 0, 0), ST_LT, M.Metal)
	local plane = B.plane(m, "#6e7d50")
	plane:PivotTo(CFrame.new(x, y + 6.6, z - 0.6) * CFrame.Angles(math.rad(22), math.rad(-25), math.rad(-10)))
end

-- Arco da Vitória: corpo de pedra com arco aberto nas duas faces, ático com placa dourada, estandartes e
-- a figura alada dourada no topo
function BUILD.arch(m, x, z)
	B.box(m, 9.6, 0.75, 4, x, 0, z, ST_DK, M.Cobblestone)
	local top = Castle.body(m, 8.6, 7.2, 2.8, x, 0.75, z, 11, 2)
	for _, rot in { 0, math.pi } do
		local cf = CFrame.new(x, 0.75, z) * CFrame.Angles(0, rot, 0) * CFrame.new(0, 0, 1.42)
		Castle.gate(m, cf, 3, 3.4, true, 7)
	end
	-- ático com placa
	B.box(m, 6, 1.6, 2.2, x, top, z, ST, M.Limestone)
	B.box(m, 6.3, 0.25, 2.5, x, top + 1.6, z, ST_LT, M.Limestone).CastShadow = false
	plaque(m, x, top + 0.8, z + 1.1, 4)
	-- figura alada dourada (globo e duas asas)
	local fy = top + 1.85
	B.box(m, 1.2, 0.6, 1.2, x, fy, z, ST_LT, M.Limestone).CastShadow = false
	B.cyl(m, 0.5, 1.4, x, fy + 0.6, z, GOLD, M.Metal).CastShadow = false
	B.ball(m, 0.9, x, fy + 2.3, z, GOLD, M.Metal).CastShadow = false
	for _, s in { -1, 1 } do
		local w = B.wedge(m, V3(0.15, 1.8, 1.4), CFrame.new(x + s * 0.75, fy + 2.4, z) * CFrame.Angles(0, s * math.pi / 2, 0) * CFrame.Angles(0, 0, s * math.rad(-15)), GOLD, M.Metal)
		w.CastShadow = false
	end
	-- estandartes nos pilares
	for _, s in { -3, 3 } do
		B.banner(m, CFrame.new(x + s, 6.4, z + 1.42), 1.3, 3.2, "#c8322b", GOLD, true)
	end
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
