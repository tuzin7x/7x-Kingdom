-- 7x Kingdom — Fábrica da Linha de Montagem (3D): ao sul dos trilhos, um galpão com telhado em dentes de serra
-- e claraboias, engrenagem gigante girando na fachada, esteira saindo por um portão e voltando pelo outro com
-- veículos de brinquedo (bicicleta, jipe, caminhão, avião e foguete), braço robô soldando com faíscas,
-- empilhadeira levando caixas, caixa-d'água listrada, chaminés com fumaça e um mecânico de capacete.
-- Tocar abre a Linha de Montagem. Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(170, 0, 214)
P.HQ = 3
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local STEEL = "#b9bec6"
local BRICK = "#9a3f2a"
local YEL = "#f2c230"
local DARK = "#2e3038"
local TRIM = "#ece4d0"

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

-- veículos de brinquedo para a esteira (frente para -Z, pivô no chão)
local function vehicle(parent: Instance, kind: string): Model
	local m = Instance.new("Model")
	m.Name = "Brinquedo"
	B.root(m)
	local function wheel(x: number, z: number, d: number)
		noShadow(B.part(m, Vector3.new(0.22, d, d), CFrame.new(x, d / 2, z), "#1e1e22", M.SmoothPlastic, Enum.PartType.Cylinder))
	end
	if kind == "bike" then
		wheel(0, -0.55, 0.7)
		wheel(0, 0.55, 0.7)
		B.box(m, 0.12, 0.12, 1.1, 0, 0.55, 0, "#3a9ad8", M.SmoothPlastic)
		B.box(m, 0.12, 0.5, 0.12, 0, 0.55, 0.2, "#3a9ad8", M.SmoothPlastic)
		B.box(m, 0.5, 0.08, 0.1, 0, 1.0, -0.45, "#2a2a2a", M.Metal)
		B.box(m, 0.25, 0.1, 0.35, 0, 1.05, 0.2, "#2a2a2a", M.Fabric)
	elseif kind == "jeep" then
		for _, d in { { -0.55, -0.6 }, { 0.55, -0.6 }, { -0.55, 0.6 }, { 0.55, 0.6 } } do
			wheel(d[1], d[2], 0.6)
		end
		B.box(m, 1.1, 0.5, 1.8, 0, 0.35, 0, "#5a7a3a", M.SmoothPlastic)
		B.box(m, 1.0, 0.08, 0.06, 0, 1.1, -0.35, "#bfe6ff", M.Glass)
		B.box(m, 1.0, 0.06, 0.06, 0, 0.85, -0.35, "#3a4a2a", M.Metal)
		noShadow(B.ball(m, 0.18, -0.35, 0.7, -0.92, "#fff3c4", M.Neon))
		noShadow(B.ball(m, 0.18, 0.35, 0.7, -0.92, "#fff3c4", M.Neon))
		B.cyl(m, 0.5, 0.15, 0, 0.85, 0.85, "#2a2a2a", M.SmoothPlastic)
	elseif kind == "truck" then
		for _, z in { -0.75, 0.2, 0.75 } do
			wheel(-0.55, z, 0.55)
			wheel(0.55, z, 0.55)
		end
		B.box(m, 1.1, 0.9, 0.7, 0, 0.35, -0.75, "#d8483a", M.SmoothPlastic)
		B.box(m, 1.0, 0.35, 0.05, 0, 0.8, -1.11, "#bfe6ff", M.Glass)
		B.box(m, 1.2, 1.1, 1.5, 0, 0.35, 0.4, "#f2ead6", M.SmoothPlastic)
		B.box(m, 1.22, 0.2, 1.52, 0, 0.9, 0.4, "#d8483a", M.SmoothPlastic)
	elseif kind == "plane" then
		B.box(m, 0.3, 0.6, 0.6, 0, 0.0, 0, "#3a3a42", M.Metal)
		local body = B.cylH(m, 0.55, 2.0, CFrame.new(0, 0.9, 0) * CFrame.Angles(0, math.pi / 2, 0), "#cfd6de", M.Metal)
		body.CastShadow = false
		B.box(m, 2.4, 0.08, 0.5, 0, 0.88, -0.05, "#cfd6de", M.Metal)
		B.box(m, 0.9, 0.06, 0.3, 0, 0.95, 0.85, "#cfd6de", M.Metal)
		B.box(m, 0.06, 0.45, 0.3, 0, 0.95, 0.85, "#c8322b", M.SmoothPlastic)
		noShadow(B.ball(m, 0.3, 0, 0.9, -1.0, "#c8322b", M.SmoothPlastic))
		local prop = noShadow(B.box(m, 0.8, 0.08, 0.05, 0, 0.9, -1.12, "#2a2a2a", M.Metal))
		prop.Name = "Helice"
	else -- rocket
		B.box(m, 0.8, 0.12, 0.8, 0, 0, 0, "#5a5a62", M.Metal)
		B.cyl(m, 0.5, 1.6, 0, 0.12, 0, "#f2efe6", M.SmoothPlastic)
		local tip = noShadow(B.ball(m, 0.5, 0, 1.75, 0, "#c8322b", M.SmoothPlastic))
		tip.Size = Vector3.new(0.5, 0.8, 0.5)
		for k = 0, 2 do
			local a = k / 3 * math.pi * 2
			noShadow(B.part(m, Vector3.new(0.06, 0.5, 0.35), CFrame.new(0, 0.4, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 0.3), "#c8322b", M.SmoothPlastic))
		end
		noShadow(B.box(m, 0.52, 0.12, 0.52, 0, 1.0, 0, "#3a6ad8", M.SmoothPlastic))
	end
	m.Parent = parent
	return m
end

-- mecânico de macacão azul e capacete amarelo, chave inglesa na mão (frente para -Z)
local function mechanic(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Mecanico"
	B.root(m)
	for _, x in { -0.26, 0.26 } do
		B.box(m, 0.4, 1.3, 0.42, x, 0, 0, "#2a4a8a", M.Fabric)
		B.box(m, 0.44, 0.25, 0.56, x, 0, -0.05, "#3a2a1a", M.SmoothPlastic)
	end
	B.box(m, 1.15, 1.8, 0.7, 0, 1.25, 0, "#2f5aa8", M.Fabric)
	B.box(m, 0.8, 0.7, 0.06, 0, 2.2, -0.37, "#2f5aa8", M.Fabric)
	B.box(m, 0.36, 0.36, 0.05, 0, 1.75, -0.38, "#f2c230", M.SmoothPlastic)
	for _, x in { -0.69, 0.69 } do
		B.box(m, 0.3, 1.35, 0.32, x, 1.55, 0, "#2f5aa8", M.Fabric)
	end
	-- cabeça em proporção de adulto, com rosto (olhos, nariz, queixo) e capacete de obra
	local skin = "#d8a882"
	B.box(m, 0.22, 0.14, 0.22, 0, 3.03, 0, skin, M.SmoothPlastic)
	B.ball(m, 0.6, 0, 3.42, 0, skin, M.SmoothPlastic)
	for _, x in { -0.11, 0.11 } do
		noShadow(B.ball(m, 0.08, x, 3.45, -0.27, "#231f1c", M.SmoothPlastic))
	end
	noShadow(B.part(m, Vector3.new(0.1, 0.14, 0.11), CFrame.new(0, 3.35, -0.3), skin, M.SmoothPlastic)) -- nariz
	B.part(m, Vector3.new(0.38, 0.25, 0.35), CFrame.new(0, 3.24, -0.1), skin, M.SmoothPlastic) -- queixo
	local hat = B.ball(m, 0.68, 0, 3.62, 0, YEL, M.SmoothPlastic)
	hat.Size = Vector3.new(0.68, 0.4, 0.68)
	B.cyl(m, 0.82, 0.05, 0, 3.56, -0.05, YEL, M.SmoothPlastic)
	noShadow(B.box(m, 0.14, 0.9, 0.14, 0.69, 0.75, -0.3, "#9aa0a8", M.Metal))
	noShadow(B.box(m, 0.4, 0.14, 0.14, 0.69, 0.7, -0.3, "#9aa0a8", M.Metal))
	m.Parent = parent
	return m
end

-- empilhadeira amarela com caixa no garfo (frente para -Z)
local function forklift(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Empilhadeira"
	B.root(m)
	for _, d in { { -0.8, -0.7, 0.8 }, { 0.8, -0.7, 0.8 }, { -0.8, 0.9, 0.7 }, { 0.8, 0.9, 0.7 } } do
		noShadow(B.part(m, Vector3.new(0.4, d[3], d[3]), CFrame.new(d[1], d[3] / 2, d[2]), "#1e1e22", M.SmoothPlastic, Enum.PartType.Cylinder))
	end
	B.box(m, 1.6, 0.9, 2.4, 0, 0.35, 0.2, YEL, M.SmoothPlastic)
	B.box(m, 1.5, 0.7, 0.6, 0, 1.25, 1.1, "#3a3a42", M.Metal)
	for _, x in { -0.65, 0.65 } do
		B.box(m, 0.12, 2.4, 0.12, x, 1.25, -0.1, "#3a3a42", M.Metal)
		B.box(m, 0.12, 2.4, 0.12, x, 1.25, 1.2, "#3a3a42", M.Metal)
	end
	B.box(m, 1.5, 0.1, 1.5, 0, 3.65, 0.55, YEL, M.SmoothPlastic)
	B.box(m, 0.7, 0.9, 0.7, 0, 1.25, 0.5, "#d8a882", M.SmoothPlastic)
	B.box(m, 0.75, 0.4, 0.7, 0, 2.15, 0.5, YEL, M.SmoothPlastic)
	-- mastro e garfo com caixa
	B.box(m, 1.2, 3.0, 0.15, 0, 0.3, -1.05, "#4a4a52", M.Metal)
	for _, x in { -0.4, 0.4 } do
		B.box(m, 0.15, 0.1, 1.2, x, 0.5, -1.7, "#4a4a52", M.Metal)
	end
	B.box(m, 1.2, 1.0, 1.1, 0, 0.6, -1.7, "#b8864a", M.WoodPlanks)
	B.box(m, 1.22, 0.12, 1.12, 0, 1.15, -1.7, "#8a5a2a", M.Wood)
	m.Parent = parent
	return m
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "FabricaDeMontagem"
	m:SetAttribute("Tap", "merge")
	local c = P.POS
	-- pátio de concreto com faixas amarelas
	B.part(m, Vector3.new(32, 0.3, 22), CFrame.new(c.X, 0.15, c.Z), "#a8a69e", M.Concrete)
	for _, d in { { 0, -11, 32.4, 0.5 }, { 0, 11, 32.4, 0.5 }, { -16, 0, 0.5, 22.4 }, { 16, 0, 0.5, 22.4 } } do
		B.part(m, Vector3.new(d[3], 0.45, d[4]), CFrame.new(c.X + d[1], 0.22, c.Z + d[2]), "#d8ccb0", M.Limestone)
	end
	for i = 0, 7 do
		noShadow(B.part(m, Vector3.new(1.2, 0.05, 0.4), CFrame.new(c.X - 13 + i * 3.6, 0.32, c.Z - 9.6), YEL, M.SmoothPlastic))
	end
	-- galpão: base de tijolo, paredes de chapa e telhado em dentes de serra com claraboias
	local hx, hz = c.X + 3, c.Z + 5
	local W, D, Hh = 17, 9, 6.5
	B.box(m, W + 0.6, 1.4, D + 0.6, hx, 0.3, hz, BRICK, M.Brick)
	B.box(m, W, Hh - 1.4, D, hx, 1.7, hz, STEEL, M.CorrodedMetal)
	for i = 0, 8 do
		noShadow(B.box(m, 0.15, Hh - 1.6, 0.12, hx - W / 2 + 1 + i * 1.9, 1.8, hz - D / 2 - 0.06, "#9aa0a8", M.Metal))
	end
	B.box(m, W + 0.4, 0.4, D + 0.4, hx, Hh + 0.3, hz, TRIM, M.Limestone)
	local teeth = 3
	local tw = W / teeth
	for i = 0, teeth - 1 do
		local x0 = hx - W / 2 + tw * i
		local ang = math.atan2(2.6, tw)
		local slope = B.part(m, Vector3.new(math.sqrt(tw * tw + 2.6 * 2.6), 0.3, D + 0.6), CFrame.new(x0 + tw / 2, Hh + 0.7 + 1.3, hz) * CFrame.Angles(0, 0, ang), "#7a3a2a", M.Slate)
		slope.CastShadow = true
		local glass = B.box(m, 0.15, 2.6, D, x0 + tw - 0.05, Hh + 0.6, hz, "#bfe6ff", M.Glass)
		glass.Transparency = 0.3
		local lit = noShadow(B.box(m, 0.06, 2.2, D - 0.6, x0 + tw - 0.15, Hh + 0.8, hz, "#ffe9a8", M.Neon))
		lit.Transparency = 0.55
	end
	-- dois portões na frente (a esteira sai por um e volta pelo outro)
	local doorL, doorR = hx - 5.5, hx + 5.5
	local fz = hz - D / 2
	for _, dx in { doorL, doorR } do
		noShadow(B.box(m, 3.2, 3.2, 0.1, dx, 0.9, fz - 0.08, "#1a1a20", M.SmoothPlastic))
		-- portão de enrolar meio aberto e moldura listrada
		for k = 0, 3 do
			noShadow(B.box(m, 3.2, 0.22, 0.12, dx, 3.5 + k * 0.25, fz - 0.12, "#8a9098", M.Metal))
		end
		for _, sx in { -1.75, 1.75 } do
			for k = 0, 4 do
				noShadow(B.box(m, 0.3, 0.9, 0.16, dx + sx, 0.9 + k * 0.9, fz - 0.14, k % 2 == 0 and YEL or DARK, M.SmoothPlastic))
			end
		end
		local lamp = noShadow(B.ball(m, 0.4, dx, 5.0, fz - 0.4, "#ff8a3a", M.Neon))
		Anim.add(lamp, function(t: number)
			local on = math.floor(t * 2 + (dx > hx and 0.5 or 0)) % 2 == 0
			return CFrame.new(dx, on and 5.0 or -50, fz - 0.4)
		end)
		B.box(m, 0.6, 0.3, 0.3, dx, 4.75, fz - 0.25, DARK, M.Metal)
	end
	-- engrenagem gigante girando entre os portões
	local gc = CFrame.new(hx, 3.6, fz - 0.35)
	local disk = B.part(m, Vector3.new(0.35, 3.4, 3.4), gc * CFrame.Angles(0, math.pi / 2, 0), "#e9b949", M.Metal, Enum.PartType.Cylinder)
	Anim.add(disk, function(t: number)
		return gc * CFrame.Angles(0, 0, -t * 0.8) * CFrame.Angles(0, math.pi / 2, 0)
	end)
	local hub = noShadow(B.part(m, Vector3.new(0.5, 1.2, 1.2), gc * CFrame.new(0, 0, -0.1) * CFrame.Angles(0, math.pi / 2, 0), "#5a4a2a", M.Metal, Enum.PartType.Cylinder))
	hub.Name = "Eixo"
	for k = 0, 9 do
		local a0 = k / 10 * math.pi * 2
		local tooth = noShadow(B.part(m, Vector3.new(0.7, 0.6, 0.35), gc, "#e9b949", M.Metal))
		Anim.add(tooth, function(t: number)
			return gc * CFrame.Angles(0, 0, a0 - t * 0.8) * CFrame.new(0, 1.85, 0)
		end)
	end
	-- letreiro com chave inglesa
	B.box(m, 6.5, 1.0, 0.2, hx, Hh - 0.9, fz - 0.15, DARK, M.Wood)
	for i = 0, 5 do
		noShadow(B.box(m, 0.6, 0.25, 0.06, hx - 1.5 + i * 0.6, Hh - 0.5, fz - 0.28, TRIM, M.SmoothPlastic))
	end
	noShadow(B.box(m, 0.9, 0.22, 0.06, hx - 2.5, Hh - 0.45, fz - 0.28, "#e9b949", M.Metal))
	-- chaminés com fumaça
	for k, ch in { { hx - 6, hz + 3 }, { hx + 6.5, hz + 3 } } do
		B.cyl(m, 1.4, 5, ch[1], Hh + 0.5, ch[2], BRICK, M.Brick)
		B.cyl(m, 1.7, 0.4, ch[1], Hh + 5.5, ch[2], TRIM, M.Limestone)
		for j = 0, 3 do
			local p = noShadow(B.ball(m, 1.3, ch[1], Hh + 6, ch[2], j % 2 == 0 and "#d8d8d8" or "#bcbcbc", M.SmoothPlastic))
			p.Transparency = 0.15
			Anim.add(p, function(t: number)
				local f = (t * 0.22 + j / 4 + k * 0.13) % 1
				return CFrame.new(ch[1] + f * 2.5, Hh + 6 + f * 7, ch[2] + math.sin(t + j) * 0.4)
			end)
		end
	end
	-- caixa-d'água listrada sobre pernas (silhueta alta)
	local wx, wz = c.X - 12, c.Z + 7
	for _, d in { { -1.4, -1.4 }, { 1.4, -1.4 }, { -1.4, 1.4 }, { 1.4, 1.4 } } do
		B.box(m, 0.3, 9, 0.3, wx + d[1], 0.3, wz + d[2], "#6a6e76", M.Metal)
	end
	B.box(m, 3.4, 0.25, 0.15, wx, 4.5, wz - 1.4, "#6a6e76", M.Metal)
	B.box(m, 0.15, 0.25, 3.4, wx - 1.4, 4.5, wz, "#6a6e76", M.Metal)
	B.cyl(m, 4.4, 3.6, wx, 9.3, wz, "#e8e2d4", M.Metal)
	B.cyl(m, 4.5, 0.8, wx, 10.7, wz, "#c8322b", M.Metal)
	local cap = B.ball(m, 4.4, wx, 12.9, wz, "#c8322b", M.Metal)
	cap.Size = Vector3.new(4.4, 1.6, 4.4)
	-- esteira: sai pelo portão esquerdo, passa na frente e entra pelo direito
	local by = 1.35
	local bz = c.Z - 4
	local legs = {}
	local function belt(a: Vector3, b: Vector3)
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt(Vector3.new(mid.X, by - 0.2, mid.Z), Vector3.new(b.X, by - 0.2, b.Z))
		B.part(m, Vector3.new(1.9, 0.3, len + 1.9), cf, "#2a2a30", M.Rubber)
		for _, sx in { -1.05, 1.05 } do
			B.part(m, Vector3.new(0.2, 0.5, len + 1.9), cf * CFrame.new(sx, 0.1, 0), YEL, M.Metal)
		end
		-- frisos que andam (dá a impressão da lona correndo)
		local n = math.floor(len / 1.2)
		for k = 0, n - 1 do
			local s = noShadow(B.part(m, Vector3.new(1.6, 0.05, 0.12), cf, "#4a4a52", M.SmoothPlastic))
			Anim.add(s, function(t: number)
				local f = ((k / n) + t * 1.6 / len) % 1
				return cf * CFrame.new(0, 0.17, len / 2 - f * len)
			end)
		end
		for k = 0, math.floor(len / 3) do
			table.insert(legs, a + (b - a) * (k / math.max(1, math.floor(len / 3))))
		end
	end
	local p1 = Vector3.new(doorL, 0, fz + 1)
	local p2 = Vector3.new(doorL, 0, bz)
	local p3 = Vector3.new(doorR, 0, bz)
	local p4 = Vector3.new(doorR, 0, fz + 1)
	belt(p1, p2)
	belt(p2, p3)
	belt(p3, p4)
	for _, lp in legs do
		if lp.Z < fz - 0.5 then
			B.box(m, 1.6, by - 0.35, 0.25, lp.X, 0.3, lp.Z, "#5a5e66", M.Metal)
		end
	end
	-- brinquedos andando na esteira (o trecho de volta fica escondido dentro do galpão)
	local loop = { p1, p2, p3, p4, Vector3.new(hx, 0, hz + 1) }
	local total = 0
	for i = 1, #loop do
		total += (loop[i % #loop + 1] - loop[i]).Magnitude
	end
	for k, kind in { "bike", "jeep", "truck", "plane", "rocket", "jeep", "truck" } do
		Anim.path(vehicle(m, kind), loop, 1.6, by, total * (k - 1) / 7)
	end
	-- braço robô soldando sobre a esteira, com faíscas
	local rx, rz = (doorL + doorR) / 2 - 2, bz + 2.2
	B.cyl(m, 1.6, 0.8, rx, 0.3, rz, "#3a3a42", M.Metal)
	B.cyl(m, 0.9, 2.2, rx, 1.1, rz, "#e07a2a", M.Metal)
	local elbow = CFrame.new(rx, 3.4, rz)
	local arm1 = B.part(m, Vector3.new(0.6, 0.6, 2.6), elbow * CFrame.new(0, 0, -1.3), "#e07a2a", M.Metal)
	local arm2 = B.part(m, Vector3.new(0.45, 1.6, 0.45), elbow * CFrame.new(0, -0.6, -2.5), "#3a3a42", M.Metal)
	local torch = noShadow(B.ball(m, 0.35, rx, 2.2, rz - 2.5, "#8ae0ff", M.Neon))
	for _, pt in { arm1, arm2, torch } do
		Anim.sway(pt, elbow, 0.45, 1.3, 0)
	end
	for j = 1, 5 do
		local sp = noShadow(B.part(m, Vector3.new(0.12, 0.12, 0.12), elbow, "#ffd75a", M.Neon))
		Anim.add(sp, function(t: number)
			local f = (t * 1.8 + j / 5) % 1
			local a = math.sin(t * 1.3) * 0.45
			local tip = elbow * CFrame.Angles(0, a, 0) * CFrame.new(0, -1.3, -2.5)
			local dir = Vector3.new(math.cos(j * 1.7), 0.8, math.sin(j * 2.3))
			return CFrame.new(tip.Position + dir * f * 1.2 + Vector3.new(0, -f * f * 1.6, 0))
		end)
	end
	-- pilha de caixas e empilhadeira indo e voltando
	local cx, cz = c.X + 13, c.Z - 6
	for _, d in { { 0, 0, 0 }, { 1.3, 0, 0 }, { 0, 0, 1.3 }, { 1.3, 0, 1.3 }, { 0.6, 1.2, 0.6 } } do
		B.box(m, 1.2, 1.1, 1.2, cx + d[1], 0.3 + d[2], cz + d[3], "#b8864a", M.WoodPlanks)
	end
	Anim.path(forklift(m), { Vector3.new(cx - 2.5, 0, cz + 0.6), Vector3.new(doorR + 2.5, 0, bz - 2.5), Vector3.new(cx - 2.5, 0, cz - 2.4) }, 2.4, 0.3, 0)
	-- mecânico andando pelo pátio
	Anim.path(mechanic(m), { Vector3.new(doorL - 3, 0, bz - 2.5), Vector3.new(doorL - 3, 0, fz - 1.5), Vector3.new(c.X - 9, 0, fz - 1.5), Vector3.new(c.X - 9, 0, bz - 2.5) }, 2.0, 0.3, 0)
	-- botão flutuante
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(hx, 16, hz), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "MontagemSign"
	bb.Size = UDim2.fromOffset(160, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#8a4a12")
	btn.Text = "🔧 Montagem"
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 20
	btn.TextColor3 = Color3.fromHex("#f3ecd6")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#ffd75a")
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

-- monta na sua base quando o QG chega ao nível da Linha de Montagem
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
