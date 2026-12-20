-- 7x Kingdom — estátua 3D de um comandante (a partir do mesmo "look" dos retratos)
-- Modelo em pé sobre um pedestal de mármore com friso dourado, olhando para +Z; base do pedestal em y = 0,
-- pés em y = 1 (topo do pedestal). Com o modelo do Blender enviado (Models3D "heroi_<id>") usa ele, repintado
-- com o uniforme vestido; sem ele, monta a estatueta por peças (cabeça grande, ombros largos, detalhes dourados).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Data"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Flag = require(script.Parent:WaitForChild("Flag"))
local Models3D = require(script.Parent:WaitForChild("Models3D"))

local Figure = {}
local M = Enum.Material
local V = Vector3.new

local PED_D = 3.64 -- diâmetro do pedestal (o mesmo do modelo do Blender)
local PT = 1.0 -- topo do pedestal
local GOLD = "#e9b949"
local MARBLE = "#ece6da"
local DARK = "#221c18"

local function darker(hex: string, k: number): Color3
	return Color3.fromHex(hex):Lerp(Color3.new(0, 0, 0), k)
end
local function at(m: Instance, sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?, shape: Enum.PartType?): Part
	return B.part(m, V(sx, sy, sz), CFrame.new(x, y, z), color, mat, shape)
end
local function ball(m: Instance, d: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, V(d, d, d), CFrame.new(x, y, z), color, mat, Enum.PartType.Ball)
end
-- cilindro em pé centrado em y
local function cylC(m: Instance, d: number, h: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, V(h, d, d), CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2), color, mat, Enum.PartType.Cylinder)
end
-- caixa de cantos arredondados (vista de cima): dois blocos cruzados e um cilindro em cada canto
local function rbox(m: Instance, w: number, h: number, d: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?, r: number): Part
	local core = at(m, w - 2 * r, h, d, x, y, z, color, mat)
	at(m, w, h, d - 2 * r, x, y, z, color, mat)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			cylC(m, 2 * r, h, x + sx * (w / 2 - r), y, z + sz * (d / 2 - r), color, mat)
		end
	end
	return core
end
-- disco virado para a frente (+Z): medalhas, lentes
local function disc(m: Instance, d: number, t: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, V(t, d, d), CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0), color, mat, Enum.PartType.Cylinder)
end
-- cilindro de a até b (braços, charuto, mapa)
local function limb(m: Instance, a: Vector3, b: Vector3, d: number, color: Color3 | string, mat: Enum.Material?): Part
	local len = (b - a).Magnitude
	return B.part(m, V(len, d, d), CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), color, mat, Enum.PartType.Cylinder)
end
-- faixa chata de a até b, de frente para +Z (talabarte, lapelas, gravata)
local function bar(m: Instance, a: Vector3, b: Vector3, w: number, t: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, V(w, t, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b, V(0, 0, 1)), color, mat)
end
-- prisma triangular com ângulo reto em a (b e c nas pontas dos catetos), espessura d
local function tri(m: Instance, a: Vector3, b: Vector3, c: Vector3, d: number, color: Color3 | string, mat: Enum.Material?): WedgePart
	local vz = (a - b).Unit
	local vy = (c - a).Unit
	local vx = vy:Cross(vz)
	local p = a + (b - a) / 2 + (c - a) / 2
	local cf = CFrame.new(p.X, p.Y, p.Z, vx.X, vy.X, vz.X, vx.Y, vy.Y, vz.Y, vx.Z, vy.Z, vz.Z)
	return B.wedge(m, V(d, (c - a).Magnitude, (b - a).Magnitude), cf, color, mat)
end

-- ---------------------------------------------------------------- modelo do Blender
local PAINT = { "pele", "cabelo", "uniforme", "chapeu", "faixa", "ouro", "escuro", "marmore" }
local function paintModel(mdl: Model, L: any)
	local faixa = (L.suit and L.tie) or L.band or (L.suit and "#7a1f1f" or "#3a3626")
	local cores: { [string]: { any } } = {
		pele = { L.skin or "#f0c9a8", M.SmoothPlastic },
		cabelo = { L.hair or "#5a4a3a", M.SmoothPlastic },
		uniforme = { L.uniform or "#56603e", M.Fabric },
		chapeu = { L.hatColor or "#444444", M.Fabric },
		faixa = { faixa, M.Fabric },
		ouro = { GOLD, M.Metal },
		escuro = { DARK, M.SmoothPlastic },
		marmore = { MARBLE, M.Marble },
	}
	for _, d in mdl:GetDescendants() do
		if d:IsA("BasePart") then
			for _, key in PAINT do
				if string.sub(d.Name, -#key - 1) == "_" .. key then
					local c = cores[key]
					d.Color = Color3.fromHex(c[1])
					d.Material = c[2]
					break
				end
			end
		end
	end
end

-- ---------------------------------------------------------------- estatueta por peças
local function pedestal(m: Instance)
	cylC(m, PED_D, 0.28, 0, 0.14, 0, MARBLE, M.Marble)
	cylC(m, 3.4, 0.16, 0, 0.36, 0, GOLD, M.Metal) -- friso dourado
	cylC(m, 3.12, 0.4, 0, 0.64, 0, MARBLE, M.Marble)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + math.pi / 8
		local p = B.part(m, V(0.09, 0.3, 0.09), CFrame.new(math.sin(a) * 1.56, 0.64, math.cos(a) * 1.56) * CFrame.Angles(0, a, 0), GOLD, M.Metal)
		p.CastShadow = false
	end
	cylC(m, 3.5, 0.05, 0, 0.845, 0, GOLD, M.Metal)
	cylC(m, 3.44, 0.15, 0, 0.92, 0, MARBLE, M.Marble)
	at(m, 0.95, 0.24, 0.07, 0, 0.64, 1.57, GOLD, M.Metal) -- placa
	for _, sx in { -0.62, 0.62 } do
		ball(m, 0.2, sx, 0.64, 1.55, GOLD, M.Metal)
	end
end

local function legs(m: Instance, L: any, arab: boolean)
	local uni = L.uniform
	if arab then
		cylC(m, 1.34, 1.8, 0, PT + 0.9, 0, uni, M.Fabric) -- túnica longa
		cylC(m, 1.42, 0.12, 0, PT + 0.08, 0, GOLD, M.Metal)
		bar(m, V(0, PT + 1.78, 0.68), V(0, PT + 0.14, 0.7), 0.07, 0.04, GOLD, M.Metal)
		for _, sx in { -0.28, 0.28 } do
			ball(m, 0.26, sx, PT + 0.08, 0.62, DARK)
		end
		return
	end
	for _, sx in { -1, 1 } do
		local x = sx * 0.3
		local fz = sx < 0 and 0.07 or 0 -- pé direito um pouco à frente
		if L.suit then
			cylC(m, 0.44, 1.7, x, PT + 1.0, fz * 0.5, uni, M.Fabric)
			limb(m, V(x, PT + 0.13, fz - 0.12), V(x, PT + 0.13, fz + 0.22), 0.26, DARK)
			ball(m, 0.27, x, PT + 0.135, fz + 0.24, DARK)
		else
			-- culote alargado na coxa e bota de montaria alta
			cylC(m, 0.48, 0.85, x, PT + 1.43, fz * 0.4, uni, M.Fabric)
			ball(m, 0.64, x + sx * 0.04, PT + 1.4, fz * 0.4, uni, M.Fabric)
			cylC(m, 0.4, 0.88, x, PT + 0.62, fz, DARK)
			cylC(m, 0.45, 0.09, x, PT + 1.03, fz, DARK)
			limb(m, V(x, PT + 0.14, fz - 0.14), V(x, PT + 0.14, fz + 0.24), 0.28, DARK)
			ball(m, 0.3, x, PT + 0.15, fz + 0.25, DARK)
		end
	end
end

local function medals(m: Instance, h: any, L: any, band: string, suit: boolean)
	local rib = { band, "#c8322b", "#3f8fd8", GOLD }
	if not suit and (h.rarity >= 1 or L.medals) then
		local rows = (L.medals or h.rarity >= 2) and 2 or 1
		for j = 0, rows - 1 do
			for i = 0, 2 do
				local p = at(m, 0.1, 0.06, 0.04, 0.22 + i * 0.1 + j * 0.05, 3.98 + j * 0.07, 0.465, rib[(i + j) % 4 + 1], M.Fabric)
				p.CastShadow = false
			end
		end
	end
	if L.medals then
		local y = suit and 3.9 or 3.5
		for i = 0, suit and 1 or 2 do
			local x = (suit and 0.3 or 0.2) + i * 0.14
			at(m, 0.08, 0.12, 0.03, x, y + 0.11, 0.47, rib[i + 1], M.Fabric)
			disc(m, 0.15, 0.04, x, y, 0.48, GOLD, M.Metal)
		end
	end
	if h.rarity >= 3 and not suit and not L.suit then
		disc(m, 0.22, 0.04, -0.36, 3.98, 0.47, GOLD, M.Metal)
		disc(m, 0.12, 0.05, -0.36, 3.98, 0.48, band, M.Fabric)
	end
end

local function torso(m: Instance, h: any, L: any, arab: boolean)
	local uni = L.uniform
	local suit = L.suit == true
	local band = (suit and L.tie) or L.band or (suit and "#7a1f1f" or "#3a3626")
	local cw = suit and 1.44 or 1.56 -- largura do peito
	local ww = suit and 1.14 or 1.12 -- largura da cintura
	-- aba da túnica / paletó, cintura, peito
	if not arab then
		rbox(m, suit and 1.2 or 1.24, 0.55, suit and 0.82 or 0.88, 0, suit and 2.67 or 2.575, 0, uni, M.Fabric, 0.24)
	end
	rbox(m, ww, 0.45, 0.76, 0, 3.175, 0, uni, M.Fabric, 0.22)
	local chest = rbox(m, cw, 0.9, 0.9, 0, 3.8, 0, uni, M.Fabric, 0.26)
	chest.CastShadow = true
	-- afinando do peito para a cintura (lados, frente e costas) e caimento dos ombros
	for _, sx in { -1, 1 } do
		tri(m, V(sx * ww / 2, 3.36, 0), V(sx * cw / 2, 3.36, 0), V(sx * ww / 2, 2.98, 0), 0.76, uni, M.Fabric)
		tri(m, V(sx * 0.3, 4.24, 0), V(sx * (cw / 2 - 0.05), 4.24, 0), V(sx * 0.3, 4.42, 0), 0.7, uni, M.Fabric)
	end
	for _, sz in { -1, 1 } do
		tri(m, V(0, 3.36, sz * 0.38), V(0, 3.36, sz * 0.45), V(0, 3.0, sz * 0.38), ww, uni, M.Fabric)
	end
	for _, sx in { -1, 1 } do
		ball(m, suit and 0.56 or 0.64, sx * (cw / 2 - 0.02), 4.05, 0, uni, M.Fabric)
	end
	-- gola
	cylC(m, 0.64, 0.22, 0, 4.36, 0, suit and "#f4f1ea" or uni, M.Fabric)
	if suit then
		-- camisa branca em V, lapelas, gravata, botões e lenço
		for _, sx in { -1, 1 } do
			tri(m, V(0, 4.25, 0.46), V(sx * 0.27, 4.25, 0.46), V(0, 3.45, 0.46), 0.03, "#f4f1ea")
			bar(m, V(sx * 0.36, 4.22, 0.475), V(sx * 0.1, 3.4, 0.475), 0.14, 0.04, darker(uni, 0.25), M.Fabric)
		end
		if L.cigar then
			for _, sx in { -1, 1 } do
				B.part(m, V(0.16, 0.12, 0.06), CFrame.new(sx * 0.08, 4.28, 0.49) * CFrame.Angles(0, 0, sx * 0.35), band, M.Fabric)
			end
			ball(m, 0.08, 0, 4.28, 0.51, band, M.Fabric)
		else
			at(m, 0.12, 0.1, 0.07, 0, 4.2, 0.48, band, M.Fabric)
			bar(m, V(0, 4.16, 0.475), V(0, 3.58, 0.475), 0.12, 0.04, band, M.Fabric)
		end
		for _, y in { 3.12, 3.32 } do
			ball(m, 0.08, 0.04, y, 0.39, DARK)
		end
		B.part(m, V(0.16, 0.07, 0.04), CFrame.new(0.42, 3.9, 0.46) * CFrame.Angles(0, 0, 0.3), "#f4f1ea")
		medals(m, h, L, band, true)
		return
	end
	if arab then
		cylC(m, 1.36, 0.2, 0, PT + 1.85, 0, GOLD, M.Metal) -- cinto dourado
		bar(m, V(0.02, 4.22, 0.46), V(0.02, PT + 1.95, 0.39), 0.07, 0.04, GOLD, M.Metal)
		bar(m, V(0.52, 4.2, 0.47), V(-0.42, PT + 2.02, 0.4), 0.11, 0.04, band, M.Fabric)
		-- adaga curva no cinto
		limb(m, V(0.05, PT + 1.86, 0.72), V(0.14, PT + 1.58, 0.74), 0.11, GOLD, M.Metal)
		limb(m, V(0.14, PT + 1.58, 0.74), V(0.3, PT + 1.4, 0.72), 0.08, GOLD, M.Metal)
		ball(m, 0.15, 0.03, PT + 2.0, 0.72, GOLD, M.Metal)
		return
	end
	-- cinto com fivela, talabarte, botões e bolsos
	rbox(m, 1.24, 0.2, 0.9, 0, 2.85, 0, DARK, M.Leather, 0.25)
	at(m, 0.26, 0.18, 0.06, 0, 2.85, 0.45, GOLD, M.Metal)
	at(m, 0.12, 0.08, 0.06, 0, 2.85, 0.47, DARK)
	bar(m, V(-0.55, 4.2, 0.465), V(0.46, 2.95, 0.42), 0.09, 0.04, DARK, M.Leather)
	for i, y in { 3.12, 3.52, 3.84, 4.12 } do
		ball(m, 0.1, 0.04, y, i == 1 and 0.385 or 0.455, GOLD, M.Metal)
	end
	for _, sx in { -1, 1 } do
		at(m, 0.32, 0.32, 0.06, sx * 0.36, 3.68, 0.46, uni, M.Fabric)
		at(m, 0.35, 0.1, 0.08, sx * 0.36, 3.84, 0.47, darker(uni, 0.08), M.Fabric)
		ball(m, 0.07, sx * 0.36, 3.82, 0.51, GOLD, M.Metal)
		-- insígnias coloridas na gola
		B.part(m, V(0.14, 0.12, 0.05), CFrame.new(sx * 0.18, 4.36, 0.31) * CFrame.Angles(0, sx * 0.5, 0), band, M.Fabric)
	end
	-- dragonas douradas a partir de épico; nos demais, platinas de pano com botão
	for _, sx in { -1, 1 } do
		if h.rarity >= 2 then
			B.part(m, V(0.46, 0.08, 0.32), CFrame.new(sx * 0.72, 4.33, 0) * CFrame.Angles(0, 0, -sx * 0.3), GOLD, M.Metal)
			ball(m, 0.26, sx * 0.96, 4.22, 0, GOLD, M.Metal)
		else
			B.part(m, V(0.42, 0.07, 0.22), CFrame.new(sx * 0.7, 4.33, 0) * CFrame.Angles(0, 0, -sx * 0.3), band, M.Fabric)
			ball(m, 0.08, sx * 0.55, 4.39, 0, GOLD, M.Metal)
		end
	end
	medals(m, h, L, band, false)
end

local function arms(m: Instance, h: any, L: any, arab: boolean)
	local uni, skin = L.uniform, L.skin
	local cuff = (h.rarity >= 2 and not L.suit and not arab) and GOLD or darker(uni, 0.1)
	local cuffMat = cuff == GOLD and M.Metal or M.Fabric
	local wristD = arab and 0.46 or 0.36
	local function arm(s: Vector3, e: Vector3, w: Vector3)
		limb(m, s, e, 0.42, uni, M.Fabric)
		ball(m, 0.39, e.X, e.Y, e.Z, uni, M.Fabric)
		limb(m, e, w, 0.36, uni, M.Fabric)
		limb(m, w + (e - w).Unit * 0.14, w, wristD + 0.04, cuff, cuffMat)
	end
	-- esquerdo (+X): mão no cinto
	arm(V(0.8, 4.1, -0.02), V(1.22, 3.42, -0.14), V(0.8, PT + 2.0, 0.02))
	ball(m, 0.32, 0.71, PT + 1.93, 0.05, skin)
	-- comandantes de ataque apontam para a frente; os demais seguram um mapa enrolado
	local role = h.role or ""
	if string.find(role, "Ataque", 1, true) or string.find(role, "Emboscada", 1, true) then
		arm(V(-0.8, 4.1, -0.02), V(-1.12, 4.0, 0.38), V(-1.3, 4.36, 0.95))
		ball(m, 0.3, -1.36, 4.44, 1.1, skin)
		limb(m, V(-1.38, 4.5, 1.15), V(-1.45, 4.6, 1.4), 0.09, skin)
	else
		arm(V(-0.8, 4.1, -0.02), V(-1.06, 3.36, -0.06), V(-0.97, PT + 1.74, 0.12))
		ball(m, 0.32, -0.95, PT + 1.63, 0.17, skin)
		local a, b = V(-0.92, PT + 1.42, 0.72), V(-0.99, PT + 1.78, -0.28)
		limb(m, a, b, 0.17, "#f1ead8")
		for _, p in { a, b } do
			limb(m, p + (b - a).Unit * -0.03, p + (b - a).Unit * 0.03, 0.19, GOLD, M.Metal)
		end
	end
end

local function head(m: Instance, h: any, L: any)
	local skin, hair = L.skin, L.hair
	local rnd = L.round == true
	cylC(m, 0.42, 0.6, 0, 4.6, 0.02, skin)
	local hd = rnd and 1.2 or 1.14
	local hy = 5.3
	at(m, hd, hd, hd, 0, hy, 0, skin, M.SmoothPlastic, Enum.PartType.Ball)
	ball(m, rnd and 1.0 or 0.9, 0, 5.0, 0.02, skin) -- queixo e bochechas
	for _, sx in { -1, 1 } do
		ball(m, 0.26, sx * hd * 0.49, 5.24, -0.04, skin)
	end
	ball(m, 0.2, 0, 5.12, 0.56, skin) -- nariz
	-- olhos com brilho e sobrancelhas decididas
	for _, sx in { -1, 1 } do
		ball(m, 0.15, sx * 0.2, 5.27, 0.5, "#1b1b1b")
		ball(m, 0.05, sx * 0.2 - 0.03, 5.3, 0.57, "#ffffff").CastShadow = false
		B.part(m, V(0.27, 0.07, 0.08), CFrame.new(sx * 0.2, 5.44, 0.5) * CFrame.Angles(0, 0, sx * 0.18), hair)
	end
	-- boca sorrindo
	at(m, 0.16, 0.045, 0.05, 0, 4.92, 0.45, "#8a3a30")
	for _, sx in { -1, 1 } do
		B.part(m, V(0.08, 0.04, 0.05), CFrame.new(sx * 0.1, 4.94, 0.44) * CFrame.Angles(0, 0, sx * 0.5), "#8a3a30")
	end
	-- bigode
	if L.must == "small" then
		at(m, 0.2, 0.08, 0.08, 0, 5.0, 0.49, hair)
	elseif L.must then
		local big = L.must == "big"
		for _, sx in { -1, 1 } do
			B.part(m, V(big and 0.28 or 0.2, big and 0.13 or 0.1, 0.1), CFrame.new(sx * (big and 0.13 or 0.1), 4.99, 0.48) * CFrame.Angles(0, 0, -sx * (big and 0.35 or 0.25)), hair)
		end
	end
	-- óculos
	if L.glasses or L.shades then
		for _, sx in { -1, 1 } do
			local g = disc(m, 0.28, 0.03, sx * 0.2, 5.27, 0.585, L.shades and "#111111" or "#1b1b1b", L.shades and M.SmoothPlastic or M.Glass)
			g.Transparency = L.shades and 0 or 0.5
			bar(m, V(sx * 0.33, 5.3, 0.5), V(sx * 0.55, 5.3, 0.02), 0.03, 0.03, L.shades and GOLD or "#1b1b1b", L.shades and M.Metal or nil)
		end
		at(m, 0.12, 0.03, 0.03, 0, 5.3, 0.6, L.shades and GOLD or "#1b1b1b", L.shades and M.Metal or nil)
	end
	-- charuto / cachimbo / piteira, de lado para aparecer de frente
	if L.cigar then
		limb(m, V(0.1, 4.93, 0.45), V(0.46, 4.86, 0.66), 0.11, "#6b3e1f")
		local e = ball(m, 0.09, 0.47, 4.86, 0.67, "#ff7a2a", M.Neon)
		e.CastShadow = false
	elseif L.pipe then
		limb(m, V(0.1, 4.92, 0.45), V(0.42, 4.76, 0.62), 0.06, "#3a2a1e")
		cylC(m, 0.18, 0.26, 0.46, 4.84, 0.64, "#e8dcb0", M.Wood)
	elseif L.holder then
		limb(m, V(0.1, 4.93, 0.45), V(0.5, 5.13, 0.66), 0.05, "#1b1b1b")
		limb(m, V(0.5, 5.13, 0.66), V(0.6, 5.2, 0.71), 0.07, "#f4f1ea")
	end
	-- cabelo
	local hat = L.hat or "none"
	if hat == "keffiyeh" then
		-- nada: o pano cobre
	elseif L.bald then
		for _, sx in { -1, 1 } do
			ball(m, 0.26, sx * 0.52, 5.32, -0.12, hair)
		end
		ball(m, 0.8, 0, 5.25, -0.22, hair)
	elseif hat == "none" then
		ball(m, L.volume and 1.24 or 1.2, 0, 5.42, -0.1, hair)
		-- topete penteado de lado (rolo de cabelo na testa)
		local d = L.volume and 0.4 or 0.32
		B.part(m, V(0.78, d, d), CFrame.new(-0.06, 5.74, 0.24) * CFrame.Angles(0, 0.15, 0.12), hair, M.SmoothPlastic, Enum.PartType.Cylinder)
	else
		for _, sx in { -1, 1 } do
			ball(m, 0.22, sx * 0.52, 5.38, -0.08, hair)
		end
		ball(m, 0.85, 0, 5.4, -0.2, hair)
	end
	-- chapéus
	local hc = L.hatColor or "#444444"
	local band = L.band or "#2a2a2a"
	if hat == "peaked" then
		cylC(m, 1.2, 0.2, 0, 5.7, 0, band, M.Fabric)
		cylC(m, 1.38, 0.12, 0, 5.84, -0.02, hc, M.Fabric)
		cylC(m, 1.56, 0.18, 0, 5.97, -0.04, hc, M.Fabric)
		B.part(m, V(0.95, 0.06, 0.42), CFrame.new(0, 5.62, 0.68) * CFrame.Angles(0.3, 0, 0), "#161616")
		ball(m, 0.18, 0, 5.94, 0.74, GOLD, M.Metal)
		B.part(m, V(1.0, 0.05, 0.05), CFrame.new(0, 5.67, 0.6), GOLD, M.Metal, Enum.PartType.Cylinder)
	elseif hat == "kepi" then
		cylC(m, 1.14, 0.62, 0, 5.89, 0.02, hc, M.Fabric)
		cylC(m, 1.19, 0.12, 0, 5.64, 0.02, GOLD, M.Metal)
		cylC(m, 1.16, 0.05, 0, 5.83, 0.02, GOLD, M.Metal)
		B.part(m, V(0.85, 0.05, 0.38), CFrame.new(0, 5.6, 0.66) * CFrame.Angles(0.45, 0, 0), "#161616")
		ball(m, 0.12, 0, 6.2, 0.02, GOLD, M.Metal)
	elseif hat == "beret" then
		B.part(m, V(0.24, 1.46, 1.46), CFrame.new(0.15, 5.86, -0.02) * CFrame.Angles(0, 0, math.pi / 2 - 0.3), hc, M.Fabric, Enum.PartType.Cylinder)
		cylC(m, 1.18, 0.12, 0, 5.7, 0, hc, M.Fabric)
		ball(m, 0.15, -0.28, 5.78, 0.5, GOLD, M.Metal)
	elseif hat == "helmet" then
		ball(m, 1.3, 0, 5.72, 0, hc, M.Metal)
		cylC(m, 1.52, 0.07, 0, 5.58, 0, hc, M.Metal)
		for i = -1, 1 do
			ball(m, 0.09, i * 0.16, 6.0, 0.57, "#f4f1ea").CastShadow = false
		end
	elseif hat == "garrison" then
		B.part(m, V(0.5, 0.32, 1.24), CFrame.new(0.08, 5.92, 0) * CFrame.Angles(0, 0, -0.2), hc, M.Fabric)
		B.part(m, V(0.05, 0.05, 1.24), CFrame.new(0.11, 6.08, 0) * CFrame.Angles(0, 0, -0.2), GOLD, M.Metal)
	elseif hat == "bowler" then
		cylC(m, 1.18, 0.14, 0, 5.67, 0, DARK)
		ball(m, 1.18, 0, 5.86, 0, hc)
		cylC(m, 1.64, 0.07, 0, 5.6, 0, hc)
	elseif hat == "kalpak" then
		cylC(m, 1.24, 0.78, 0, 5.97, 0, hc, M.Fabric)
		cylC(m, 1.1, 0.06, 0, 6.38, 0, darker(hc, 0.15), M.Fabric)
	elseif hat == "pith" then
		ball(m, 1.32, 0, 5.76, 0, hc, M.Fabric)
		cylC(m, 2.0, 0.07, 0, 5.55, 0, hc, M.Fabric)
		cylC(m, 1.32, 0.12, 0, 5.64, 0, band, M.Fabric)
	elseif hat == "keffiyeh" then
		ball(m, 1.3, 0, 5.45, -0.15, hc, M.Fabric)
		for _, sx in { -1, 1 } do
			B.part(m, V(0.16, 1.1, 0.7), CFrame.new(sx * 0.62, 5.0, -0.1) * CFrame.Angles(0, 0, sx * 0.1), hc, M.Fabric)
		end
		B.part(m, V(1.2, 1.2, 0.18), CFrame.new(0, 4.95, -0.5) * CFrame.Angles(-0.12, 0, 0), hc, M.Fabric)
		for i = 0, 1 do
			cylC(m, 1.28, 0.07, 0, 5.72 + i * 0.1, -0.15, band, M.Fabric)
		end
	end
end

-- mastro atrás: bandeira oficial das 5 nações jogáveis; dos demais, o estandarte da era
local function banner(m: Instance, h: any)
	local era = Data.ERA_COLOR[h.era] or "#56603e"
	local px, pz = -1.2, -1.1
	B.cyl(m, 0.12, 7.0, px, PT, pz, "#c9c9c9", M.Metal)
	B.ball(m, 0.3, px, PT + 7.1, pz, GOLD, M.Metal)
	local nid = Flag.fromCountry(h.from)
	if nid then
		local fh = 2.3 / Flag.ratio(nid)
		local fl = B.part(m, V(2.3, fh, 0.08), CFrame.new(px + 1.2, PT + 6.85 - fh / 2, pz), Flag.main(nid), M.Fabric)
		fl.CastShadow = false
		Flag.cloth(fl, nid, 0, 1, true)
	else
		local fl = B.part(m, V(2.2, 1.5, 0.08), CFrame.new(px + 1.15, PT + 6.1, pz), era, M.Fabric)
		fl.CastShadow = false
		B.part(m, V(0.5, 0.5, 0.1), CFrame.new(px + 1.15, PT + 6.1, pz + 0.05) * CFrame.Angles(0, 0, math.pi / 4), GOLD, M.Metal)
	end
end

function Figure.build(parent: Instance, heroId: string, skinId: string?): Model
	local h = Data.heroById(heroId)
	local L = Data.lookFor(heroId, skinId)
	local m = Instance.new("Model")
	m.Name = "Comandante"
	local rar = Data.RARITY[h.rarity].color
	local mdl = Models3D.place("heroi_" .. heroId, CFrame.new(), PED_D)
	if mdl then
		paintModel(mdl, L)
		mdl.Parent = m
	else
		pedestal(m)
		local arab = L.hat == "keffiyeh"
		legs(m, L, arab)
		torso(m, h, L, arab)
		arms(m, h, L, arab)
		head(m, h, L)
	end
	-- anel na cor da raridade em volta da base
	local ring = cylC(m, PED_D + 0.1, 0.07, 0, 0.05, 0, rar, M.Neon)
	ring.CastShadow = false
	banner(m, h)
	m.WorldPivot = CFrame.new()
	m.Parent = parent
	return m
end

return Figure
