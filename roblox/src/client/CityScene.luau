-- 7x Kingdom — cenário fixo da base: muralha com torres e portão, avenidas, praça do QG,
-- áreas de apoio (depósito de combustível, estacionamento, acampamento) e o campo ao redor.
-- Medidas em studs; a base ocupa de 0 a 176 nos eixos X e Z (22 células de 8).
local U = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Util"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Castle = require(script.Parent:WaitForChild("Castle"))
local Models3D = require(script.Parent:WaitForChild("Models3D"))

local Scene = {}
local M = Enum.Material

-- avenidas (livres dos terrenos dos prédios): leste-oeste em z = 64 e norte-sul em x = 100
Scene.AVE_Z = 64
Scene.AVE_X = 100
-- ferrovia (via dupla) ao sul da muralha
Scene.RAIL_Z = { 192, 198 }
local LO, HI = -4, 180 -- muralha
local GATE_Z = Scene.AVE_Z

local function ground(m)
	-- campo lá fora
	B.part(m, Vector3.new(1800, 2, 1800), CFrame.new(88, -1.05, 88), "#6e8c3f", M.Grass)
	-- gramado verde e vivo dentro da muralha (como uma capital bem cuidada), com tons variados
	B.part(m, Vector3.new(HI - LO, 0.4, HI - LO), CFrame.new(88, 0.2, 88), "#7fa84a", M.Grass)
	local r = U.rng(5)
	for _ = 1, 34 do
		local dsz = 10 + r() * 22
		local k = r()
		local p = B.cyl(m, dsz, 0.42, 4 + r() * 168, 0, 4 + r() * 168, k < 0.4 and "#86b050" or (k < 0.75 and "#76a044" or "#8fb85a"), M.Grass)
		p.CastShadow = false
	end
	-- terra batida só onde há trabalho pesado (fábricas, depósitos e campo de treino)
	for _, d in { { 22, 52, 30 }, { 130, 92, 26 }, { 146, 128, 16 }, { 60, 102, 14 }, { 136, 86, 30 } } do
		local p = B.cyl(m, d[3], 0.44, d[1], 0, d[2], "#b39c6e", M.Ground)
		p.CastShadow = false
	end
	-- canteiros de flores
	for _, f in { { 70, 70 }, { 98, 98 }, { 70, 98 }, { 112, 40 }, { 40, 130 }, { 150, 150 }, { 160, 40 } } do
		local bed = B.cyl(m, 5, 0.7, f[1], 0, f[2], "#6b4a32", M.Ground)
		bed.CastShadow = false
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local col = ({ "#e8524a", "#f2c94c", "#f4f1e8", "#d86fb0" })[i % 4 + 1]
			local fl = B.ball(m, 0.9, f[1] + math.cos(a) * 1.4, 0.95, f[2] + math.sin(a) * 1.4, col, M.SmoothPlastic)
			fl.CastShadow = false
		end
		B.ball(m, 1.6, f[1], 1.2, f[2], "#4f8a35", M.Grass)
	end
end

local function road(m, x, z, sx, sz, alongX)
	B.part(m, Vector3.new(sx, 0.3, sz), CFrame.new(x, 0.5, z), "#46464a", M.Asphalt)
	-- meio-fio
	if alongX then
		for _, o in { -1, 1 } do
			B.part(m, Vector3.new(sx, 0.5, 0.8), CFrame.new(x, 0.55, z + o * (sz / 2 + 0.4)), "#bdb8aa", M.Concrete)
		end
		for i = 0, math.floor(sx / 8) - 1 do
			local p = B.part(m, Vector3.new(3.2, 0.32, 0.35), CFrame.new(x - sx / 2 + 4 + i * 8, 0.52, z), "#e8e4d4", M.SmoothPlastic)
			p.CastShadow = false
		end
	else
		for _, o in { -1, 1 } do
			B.part(m, Vector3.new(0.8, 0.5, sz), CFrame.new(x + o * (sx / 2 + 0.4), 0.55, z), "#bdb8aa", M.Concrete)
		end
		for i = 0, math.floor(sz / 8) - 1 do
			local p = B.part(m, Vector3.new(0.35, 0.32, 3.2), CFrame.new(x, 0.52, z - sz / 2 + 4 + i * 8), "#e8e4d4", M.SmoothPlastic)
			p.CastShadow = false
		end
	end
end

local function roads(m)
	local w = 6
	-- leste-oeste, atravessa o portão e segue pelo campo
	road(m, (LO + 340) / 2, Scene.AVE_Z, 340 - LO, w, true)
	-- norte-sul (interrompe no cruzamento para não sobrepor as faixas)
	road(m, Scene.AVE_X, (LO + Scene.AVE_Z - w / 2) / 2, w, Scene.AVE_Z - w / 2 - LO, false)
	road(m, Scene.AVE_X, (Scene.AVE_Z + w / 2 + HI) / 2, w, HI - Scene.AVE_Z - w / 2, false)
	-- praça do QG (calçada clara com borda)
	local c = Vector3.new(84, 0, 84)
	B.part(m, Vector3.new(34, 0.5, 34), CFrame.new(c.X, 0.45, c.Z), "#bfb8a6", M.Pavement)
	for _, s in { { 0, -17.4, 35, 0.8 }, { 0, 17.4, 35, 0.8 }, { -17.4, 0, 0.8, 35 }, { 17.4, 0, 0.8, 35 } } do
		B.part(m, Vector3.new(s[3], 0.8, s[4]), CFrame.new(c.X + s[1], 0.6, c.Z + s[2]), "#8f8a7c", M.Concrete)
	end
	-- caminho da praça até as avenidas
	B.part(m, Vector3.new(6, 0.48, 12), CFrame.new(84, 0.44, 70 - 6), "#bfb8a6", M.Pavement)
	B.part(m, Vector3.new(4, 0.48, 6), CFrame.new(99, 0.44, 84), "#bfb8a6", M.Pavement)
end

-- muralha de castelo: pedra clara em blocos com talude, friso dourado, caminho de ronda com ameias por fora,
-- estandartes nas faces que a câmera vê, torres redondas com telhado cônico (as do meio) ou terraço de
-- artilharia com torrinha (as dos cantos), portão em arco entre duas torres quadradas e guardas na ronda.
-- Medidas mantidas (Siege, Siren e a Guarnição usam): muralha de 4,2 × 7 com o caminho em 7,55; torres do
-- portão com topo em 12,8 e a viga do portão com topo em 11,7.
local STONE, STONE_DK, STONE_BASE, STONE_LT = Castle.STONE, "#c4ad86", Castle.STONE_DK, Castle.STONE_LT
local BANNER, TRIM = "#2e5b9e", "#e9b949"
-- modelo do Blender (se enviado) para um pedaço; devolve true se colocou
local function model3d(m, nome: string, cf: CFrame, largura: number): boolean
	local mdl = Models3D.place(nome, cf, largura)
	if mdl then
		mdl.Parent = m
		return true
	end
	return false
end
-- lance de muralha de a até b; out = sentido de fora (só ±X ou ±Z)
local function wallSeg(m, a: Vector3, b: Vector3, out: Vector3)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt(mid, b) -- comprimento ao longo de -Z
	-- modelo do Blender: pedaços iguais de 16 studs, um encostado no outro (o último sobrepõe um pouco)
	if Models3D.has("muralha_reta") then
		local n = math.max(1, math.ceil(len / 16))
		local yaw = CFrame.Angles(0, math.atan2(out.X, out.Z), 0) -- frente (+Z) para fora
		for i = 0, n - 1 do
			local f = n == 1 and 0.5 or (8 + i * (len - 16) / (n - 1)) / len
			local p = a:Lerp(b, f)
			model3d(m, "muralha_reta", CFrame.new(p.X, 0, p.Z) * yaw, 16)
		end
		return
	end
	-- sinal do lado de fora no X local do lance (+1 ou -1)
	local so = (cf.RightVector:Dot(out) > 0) and 1 or -1
	local seen = out.X > 0 or out.Z > 0 -- a câmera vê a face de fora; senão vê a de dentro
	-- talude de pedra rústica, corpo, fiada escura, friso dourado e o caminho de ronda por cima
	B.part(m, Vector3.new(5.6, 1.6, len), cf * CFrame.new(so * 0.2, 0.8, 0), STONE_BASE, M.Cobblestone)
	B.part(m, Vector3.new(4.2, 7, len), cf + Vector3.new(0, 3.5, 0), STONE, M.Limestone)
	local fi = B.part(m, Vector3.new(4.36, 0.35, len), cf + Vector3.new(0, 4.2, 0), STONE_DK, M.Limestone)
	fi.CastShadow = false
	local fr = B.part(m, Vector3.new(4.5, 0.25, len), cf + Vector3.new(0, 6.55, 0), TRIM, M.Metal)
	fr.CastShadow = false
	B.part(m, Vector3.new(4.9, 0.7, len), cf + Vector3.new(0, 7.2, 0), STONE_LT, M.Limestone)
	-- ameias por fora e parapeito baixo por dentro
	local n = math.floor(len / 3.6)
	for i = 0, n - 1 do
		local p = B.part(m, Vector3.new(1, 1.4, 2), cf * CFrame.new(so * 1.95, 8.2, -len / 2 + 1.8 + i * len / n), STONE, M.Limestone)
		p.CastShadow = false
	end
	local par = B.part(m, Vector3.new(0.7, 0.8, len), cf * CFrame.new(-so * 2.05, 7.9, 0), STONE, M.Limestone)
	par.CastShadow = false
	-- blocos salientes (variação de tom) e estandartes na face que aparece
	local fs = seen and so or -so
	Castle.blocks(m, cf * CFrame.new(fs * 2.1, 3.0, 0) * CFrame.Angles(0, fs * math.pi / 2, 0), len - 4, 4, math.floor(len / 9), math.floor(a.X + a.Z * 3))
	local nb = math.max(1, math.floor(len / 26))
	for i = 1, nb do
		local zz = -len / 2 + i * len / (nb + 1)
		B.banner(m, cf * CFrame.new(fs * 2.12, 6.3, zz) * CFrame.Angles(0, fs * math.pi / 2, 0), 2.2, 3.4, BANNER, TRIM)
	end
end
-- torre redonda: big = canto (terraço de artilharia com torrinha cônica do lado de fora), senão telhado cônico
local function tower(m, x, z, big: boolean?)
	local d = big and 15 or 11
	local h = big and 13 or 11
	if Models3D.has("muralha_torre") then
		local yaw = math.atan2(x - 88, z - 88) -- frente para fora, a partir do centro da base
		if model3d(m, "muralha_torre", CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0), d + 2.4) then
			B.natFlag(m, x, (big and 13 or 10) + 1.2, z, 7, "#8b3a2b")
			return
		end
	end
	B.cyl(m, d + 2.4, 1.2, x, 0, z, STONE_BASE, M.Cobblestone)
	B.cyl(m, d + 1.2, 2.2, x, 0, z, STONE_BASE, M.Cobblestone)
	B.cyl(m, d, h, x, 0, z, STONE, M.Limestone)
	for _, fy in { h * 0.36, h * 0.68 } do
		local f = B.cyl(m, d + 0.2, 0.4, x, fy, z, STONE_DK, M.Limestone)
		f.CastShadow = false
	end
	-- mata-cães, friso dourado e ameias
	B.cyl(m, d + 1.4, 1.2, x, h, z, STONE_LT, M.Limestone)
	local g = B.cyl(m, d + 1.46, 0.3, x, h + 0.15, z, TRIM, M.Metal)
	g.CastShadow = false
	local nc = big and 10 or 8
	for i = 0, nc - 1 do
		local a = i / nc * math.pi * 2
		local p = B.box(m, 1.8, 1.6, 1.8, x + math.cos(a) * (d / 2), h + 1.2, z + math.sin(a) * (d / 2), STONE, M.Limestone, -a)
		p.CastShadow = false
	end
	-- janelas acesas viradas para o centro da base e para fora
	local yaw = math.atan2(88 - x, 88 - z)
	for k, a in { yaw, yaw + math.pi } do
		local cfw = CFrame.new(x + math.sin(a) * (d / 2 - 0.02), h * (k == 1 and 0.55 or 0.5), z + math.cos(a) * (d / 2 - 0.02)) * CFrame.Angles(0, a, 0)
		Castle.window(m, cfw, 1.1, 1.8)
	end
	if big then
		-- torrinha de vigia no lado de fora do terraço (as sirenes do alerta ficam no lado de dentro)
		local ox, oz = x + (x < 88 and 2 or -2) * -1, z + (z < 88 and 2 or -2) * -1
		local top = Castle.tower(m, ox, oz, h + 1.2, 4.2, 3.4, { roof = Castle.ROOF, cone = 5.2, n = 6, wins = 1 })
		B.natFlag(m, ox, top - 0.6, oz, 5, "#8b3a2b")
	else
		local top = Castle.roofCone(m, d / 2 + 0.7, 8.5, x, h + 1.2, z, Castle.ROOF, 8)
		B.natFlag(m, x, top - 0.6, z, 6, "#8b3a2b")
	end
end
-- torre quadrada do portão (topo em 12,8; a Guarnição e o cerco usam essas medidas)
local function gateTower(m, z: number, side: number)
	B.box(m, 8.4, 1.6, 6.4, HI, 0, z, STONE_BASE, M.Cobblestone)
	B.box(m, 7, 12, 5, HI, 0, z, STONE, M.Limestone)
	local fi = B.box(m, 7.2, 0.35, 5.2, HI, 4.2, z, STONE_DK, M.Limestone)
	fi.CastShadow = false
	local g = B.box(m, 7.3, 0.25, 5.3, HI, 11.1, z, TRIM, M.Metal)
	g.CastShadow = false
	B.box(m, 7.8, 0.8, 5.8, HI, 12, z, STONE_LT, M.Limestone)
	Castle.blocks(m, CFrame.new(HI + 3.52, 7, z) * CFrame.Angles(0, math.pi / 2, 0), 4, 8, 3, math.floor(z))
	Castle.blocks(m, CFrame.new(HI - 3.52, 7, z) * CFrame.Angles(0, -math.pi / 2, 0), 4, 8, 2, math.floor(z) + 5)
	-- ameias por fora e torrinhas cônicas nos cantos de fora
	for i = -1, 1 do
		local p = B.box(m, 0.8, 1.2, 1.2, HI + 3.5, 12.8, z + i * 1.8, STONE, M.Limestone)
		p.CastShadow = false
	end
	local cz = z + side * 2.3
	B.cyl(m, 0.6, 1.4, HI + 3.6, 10.2, cz, STONE_DK, M.Limestone).CastShadow = false
	B.cyl(m, 1.8, 2.4, HI + 3.6, 11.6, cz, STONE, M.Limestone).CastShadow = false
	Castle.roofCone(m, 1.05, 2.4, HI + 3.6, 14, cz, Castle.ROOF, 6)
	-- janelas acesas (fora e dentro), estandarte e bandeira
	Castle.window(m, CFrame.new(HI + 3.57, 8.8, z - side * 0.9) * CFrame.Angles(0, math.pi / 2, 0), 0.9, 1.5)
	Castle.window(m, CFrame.new(HI - 3.57, 8.8, z) * CFrame.Angles(0, -math.pi / 2, 0), 0.9, 1.5)
	B.banner(m, CFrame.new(HI + 3.58, 7.2, z + side * 0.5) * CFrame.Angles(0, math.pi / 2, 0), 2.6, 4.6, BANNER, TRIM)
	B.natFlag(m, HI - 1.5, 12.8, z, 6, "#56603e")
	-- tochas dos dois lados do vão, por fora e por dentro
	Castle.torch(m, HI + 4.6, 0, z - side * 3.2, 2.6)
	Castle.torch(m, HI - 4.6, 0, z - side * 3.2, 2.2)
end
local function walls(m)
	local g0, g1 = GATE_Z - 8, GATE_Z + 8
	local runs = {
		{ Vector3.new(LO, 0, LO), Vector3.new(HI, 0, LO), Vector3.new(0, 0, -1) },
		{ Vector3.new(LO, 0, HI), Vector3.new(HI, 0, HI), Vector3.new(0, 0, 1) },
		{ Vector3.new(LO, 0, LO), Vector3.new(LO, 0, HI), Vector3.new(-1, 0, 0) },
		{ Vector3.new(HI, 0, LO), Vector3.new(HI, 0, g0), Vector3.new(1, 0, 0) },
		{ Vector3.new(HI, 0, g1), Vector3.new(HI, 0, HI), Vector3.new(1, 0, 0) },
	}
	for _, r in runs do
		wallSeg(m, r[1], r[2], r[3])
	end
	for _, c in { { LO, LO }, { HI, LO }, { LO, HI }, { HI, HI } } do
		tower(m, c[1], c[2], true)
	end
	-- torres no meio dos lances (menos no lado do portão)
	local midP = (LO + HI) / 2
	for _, c in { { midP, LO }, { midP, HI }, { LO, midP }, { HI, (g1 + HI) / 2 + 6 } } do
		tower(m, c[1], c[2], false)
	end
	-- guardas fazendo a ronda no caminho das muralhas norte e oeste (as que a câmera vê de frente)
	local wy = 7.55
	Castle.patrol(m, Vector3.new(14, 0, LO), Vector3.new(74, 0, LO), wy, "#3f5a8a", 0)
	Castle.patrol(m, Vector3.new(104, 0, LO), Vector3.new(164, 0, LO), wy, "#3f5a8a", 30)
	Castle.patrol(m, Vector3.new(LO, 0, 104), Vector3.new(LO, 0, 164), wy, "#3f5a8a", 15)
	-- portão: modelo do Blender ou duas torres quadradas, viga com o brasão e arco de pedra
	local gm = Models3D.has("muralha_portao") and model3d(m, "muralha_portao", CFrame.new(HI, 0, GATE_Z) * CFrame.Angles(0, math.pi / 2, 0), 26.1)
	if not gm then
		gateTower(m, g0 - 1.5, -1)
		gateTower(m, g1 + 1.5, 1)
		B.box(m, 4, 2.2, g1 - g0 + 6, HI, 9.5, GATE_Z, STONE_DK, M.Limestone)
		local gs = B.box(m, 4.2, 0.25, g1 - g0 + 6, HI, 9.5, GATE_Z, TRIM, M.Metal)
		gs.CastShadow = false
		for i = 0, 6 do
			local p = B.box(m, 0.5, 0.7, 1.1, HI + 1.85, 11.7, GATE_Z - 8.4 + i * 2.8, STONE, M.Limestone)
			p.CastShadow = false
		end
		-- brasão dourado na viga (fora) e arco de pedra com aduelas dos dois lados
		B.part(m, Vector3.new(0.3, 1.6, 1.6), CFrame.new(HI + 2.05, 10.6, GATE_Z), TRIM, M.Metal, Enum.PartType.Cylinder)
		local R = 12.2
		local cy = 9.5 - R
		local amax = math.asin(8 / R)
		for _, fx in { HI + 1.9, HI - 1.9 } do
			for i = 0, 6 do
				local a = -amax + (i + 0.5) / 7 * amax * 2
				local zz, yy = GATE_Z + math.sin(a) * (R + 0.4), cy + math.cos(a) * (R + 0.4)
				local col = i == 3 and TRIM or (i % 2 == 0 and STONE_LT or STONE_DK)
				local p = B.part(m, Vector3.new(0.6, 0.9, 2.2), CFrame.new(fx, yy, zz) * CFrame.Angles(a, 0, 0), col, i == 3 and M.Metal or M.Limestone)
				p.CastShadow = false
			end
		end
		-- tímpanos: cunhas preenchendo entre o arco e a viga
		for _, s in { -1, 1 } do
			B.wedge(m, Vector3.new(4, 2.6, 6.2), CFrame.new(HI, 8.2, GATE_Z + s * 4.9) * CFrame.Angles(0, s > 0 and 0 or math.pi, 0) * CFrame.Angles(0, 0, math.pi), STONE, M.Limestone)
		end
	end
	local bar = { parts = {}, base = {}, pivot = CFrame.new(HI - 4, 2.65, GATE_Z - 6.4) }
	for i = 0, 5 do
		local p = B.box(m, 0.5, 0.5, 2, HI - 4, 2.4, GATE_Z - 5 + i * 2, i % 2 == 0 and "#c8322b" or "#f2efe6", M.SmoothPlastic)
		p.CastShadow = false
		table.insert(bar.parts, p)
		table.insert(bar.base, bar.pivot:Inverse() * p.CFrame)
	end
	Scene.gateBar = bar
	B.box(m, 0.8, 3, 0.8, HI - 4, 0, GATE_Z - 6.4, "#3a3a36", M.Metal)
	-- guarita de pedra com telhado azul
	B.box(m, 4, 4.2, 4, HI - 7, 0, GATE_Z + 9, STONE, M.Limestone)
	B.box(m, 4.4, 0.7, 4.4, HI - 7, 0, GATE_Z + 9, STONE_BASE, M.Cobblestone)
	B.gable(m, 4.4, 4.4, HI - 7, 4.2, GATE_Z + 9, Castle.ROOF)
	B.box(m, 2.6, 1.2, 0.2, HI - 7, 2.2, GATE_Z + 6.95, "#20262e", M.Glass)
end

-- cancela do portão: 0 = fechada, 1 = aberta (gira em torno do poste)
Scene.gateBar = nil :: any
function Scene.setGateBar(f: number)
	local bar = Scene.gateBar
	if not bar then
		return
	end
	local rot = bar.pivot * CFrame.Angles(-1.35 * math.clamp(f, 0, 1), 0, 0)
	for i, p in bar.parts do
		if p.Parent then
			p.CFrame = rot * bar.base[i]
		end
	end
end

-- áreas de apoio entre os prédios
local function props(m)
	-- postes nas avenidas
	for x = 8, 168, 24 do
		if math.abs(x - Scene.AVE_X) > 8 then
			B.lamp(m, x, Scene.AVE_Z - 4.4)
		end
	end
	for z = 10, 170, 24 do
		if math.abs(z - Scene.AVE_Z) > 8 then
			B.lamp(m, Scene.AVE_X + 4.4, z)
		end
	end
	-- depósito de combustível (nordeste)
	for i = 0, 2 do
		local x = 150 + i * 8
		B.cyl(m, 6.5, 6, x, 0, 14, "#c9c6bb", M.Metal)
		B.cyl(m, 6.8, 0.5, x, 6, 14, "#8f8b80", M.Metal)
		B.box(m, 0.3, 6, 0.3, x + 3.3, 0, 14, "#3a3a36", M.Metal)
	end
	B.barrels(m, 148, 22, 8, "#7a2b22")
	B.barrels(m, 156, 22, 6, "#2f4a2f")
	-- estacionamento com caminhões (sudeste)
	B.part(m, Vector3.new(30, 0.46, 22), CFrame.new(160, 0.44, 160), "#5b5b5c", M.Asphalt)
	for i = 0, 3 do
		B.part(m, Vector3.new(0.3, 0.47, 9), CFrame.new(147 + i * 8, 0.45, 155), "#e8e4d4", M.SmoothPlastic)
	end
	for i, col in { "#56603e", "#5c6b4a", "#4f5a3a" } do
		local tr = B.truck(m, col, i == 2 and "tank" or nil)
		tr:PivotTo(CFrame.new(151 + (i - 1) * 8, 0.6, 156) * CFrame.Angles(0, math.pi, 0))
	end
	-- acampamento e pista de treino (oeste)
	for i = 0, 2 do
		B.tent(m, 12 + i * 9, 30, 0)
	end
	B.part(m, Vector3.new(26, 0.45, 16), CFrame.new(22, 0.43, 52), "#9c8558", M.Sand)
	for i = 0, 3 do
		B.sandbags(m, 5, 13 + i * 6, 0, 46, 0)
	end
	B.crates(m, 8, 70, 6, 1)
	-- caixas e tambores perto das fábricas e do quartel
	B.crates(m, 122, 92, 5, 2)
	B.crates(m, 58, 102, 4, 3)
	B.barrels(m, 146, 128, 5, "#3d4630")
	-- bosques dentro da muralha
	local r = U.rng(9)
	for _, g in { { 24, 150, 8, 6 }, { 58, 152, 6, 5 }, { 166, 126, 5, 3 }, { 118, 16, 6, 4 }, { 44, 20, 5, 3 }, { 132, 150, 3, 2 } } do
		for _ = 1, g[4] do
			local a, dd = r() * math.pi * 2, r() * g[3]
			B.tree(m, g[1] + math.cos(a) * dd, g[2] + math.sin(a) * dd, 5 + r() * 4, r() < 0.4)
		end
	end
	-- pátio de tanques
	for i = 0, 2 do
		B.tank(m, CFrame.new(128 + i * 7, 0.6, 86) * CFrame.Angles(0, -math.pi / 2, 0), i == 1 and "#5c6b4a" or "#56603e", 0.9)
	end
	B.part(m, Vector3.new(26, 0.45, 10), CFrame.new(135, 0.43, 86), "#8a8478", M.Concrete)
	-- heliponto (sul)
	B.cyl(m, 18, 0.5, 78, 0.4, 158, "#5b5b5c", M.Concrete)
	B.cyl(m, 14, 0.52, 78, 0.4, 158, "#6a6a6b", M.Concrete)
	for _, s in { { -2.2, 0, 0.9, 7 }, { 2.2, 0, 0.9, 7 }, { 0, 0, 4.4, 0.9 } } do
		local p = B.part(m, Vector3.new(s[3], 0.54, s[4]), CFrame.new(78 + s[1], 0.68, 158 + s[2]), "#f2efe6", M.SmoothPlastic)
		p.CastShadow = false
	end
	-- mastro de rádio com luz vermelha
	for i = 0, 4 do
		B.box(m, 1.4 - i * 0.2, 6, 1.4 - i * 0.2, 36, i * 6, 104, "#b0b0aa", M.Metal)
	end
	local tip = B.ball(m, 1, 36, 30.6, 104, "#ff3b2f", M.Neon)
	tip.CastShadow = false
	-- a luz pisca a palavra do Telégrafo do dia em Morse (ponto = 1 tempo, traço = 3)
	local G = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Game"))
	local seqDay, seq, total = -1, {}, 1
	local function build()
		seqDay = G.dayNum()
		seq, total = {}, 0
		local word = G.morseWord(seqDay).w
		for i = 1, #word do
			local code = G.Data.MORSE[string.sub(word, i, i)] or ""
			for j = 1, #code do
				local len = string.sub(code, j, j) == "-" and 3 or 1
				table.insert(seq, { a = total, b = total + len })
				total += len + 1
			end
			total += 2 -- 3 tempos entre letras
		end
		total += 4 -- 7 tempos antes de repetir
	end
	local tipCf = tip.CFrame
	Anim.add(tip, function(t: number)
		if G.dayNum() ~= seqDay then
			build()
		end
		local u = (t / 0.28) % total
		local on = false
		for _, e in seq do
			if u >= e.a and u < e.b then
				on = true
				break
			end
		end
		tip.Transparency = on and 0 or 0.75
		return tipCf
	end)
	-- antiaéreas junto da muralha
	for _, p in { { 20, 160 }, { 160, 104 }, { 128, 10 } } do
		B.cyl(m, 6, 1.4, p[1], 0, p[2], "#b9a77a", M.Fabric)
		local base = B.cyl(m, 2.2, 1.6, p[1], 1.4, p[2], "#4f5a3a", M.Metal)
		local gun = B.cylH(m, 0.4, 4.4, CFrame.new(p[1], 4, p[2]) * CFrame.Angles(0, 0, math.rad(40)) * CFrame.new(1.6, 0, 0), "#2a2a2a", M.Metal)
		Anim.sway(gun, CFrame.new(p[1], 4, p[2]), 0.9, 0.35)
		Anim.sway(base, CFrame.new(p[1], 4, p[2]), 0.9, 0.35)
	end
end

local function countryside(m)
	local r = U.rng(77)
	-- plantações em faixas (oeste e sul)
	local cols = { "#b59a45", "#8aa04a", "#7a8f3e", "#c2a85a", "#6f8a3b" }
	for i = 0, 7 do
		for j = 0, 1 do
			B.part(m, Vector3.new(26, 0.3, 46), CFrame.new(-40 - j * 30, 0.12, 10 + i * 48) * CFrame.Angles(0, 0, 0), cols[(i + j) % #cols + 1], M.Grass)
		end
	end
	for i = 0, 5 do
		B.part(m, Vector3.new(46, 0.3, 24), CFrame.new(10 + i * 50, 0.12, 215), cols[(i + 2) % #cols + 1], M.Grass)
	end
	-- lago a nordeste
	local lake = B.cyl(m, 120, 0.4, 290, 0.05, -70, "#3f7fa3", M.Glass)
	lake.Transparency = 0.15
	lake.CastShadow = false
	B.cyl(m, 128, 0.2, 290, 0, -70, "#c9b17d", M.Sand)
	-- colinas
	for _ = 1, 14 do
		local a, d = r() * math.pi * 2, 230 + r() * 260
		local s = 50 + r() * 70
		local hz = 88 + math.sin(a) * d
		-- colinas não cobrem a ferrovia
		if math.abs(hz - (Scene.RAIL_Z[1] + Scene.RAIL_Z[2]) / 2) > s * 0.45 + 8 then
			B.part(m, Vector3.new(s, s * 0.32, s * 0.9), CFrame.new(88 + math.cos(a) * d, -s * 0.06, hz), "#6a8a3c", M.Grass, Enum.PartType.Ball)
		end
	end
	-- bosques
	for _ = 1, 130 do
		local a, d = r() * math.pi * 2, 125 + r() * 230
		local x, z = 88 + math.cos(a) * d, 88 + math.sin(a) * d
		local onRoad = math.abs(z - Scene.AVE_Z) < 12 and x > 150
		local inLake = (Vector3.new(x, 0, z) - Vector3.new(290, 0, -70)).Magnitude < 70
		local onRail = z > Scene.RAIL_Z[1] - 8 and z < Scene.RAIL_Z[2] + 8
		local onArena = math.abs(x - 246) < 64 and z > Scene.AVE_Z + 4 and z < 186
		local onMuseum = math.abs(x - 246) < 42 and z > -8 and z < Scene.AVE_Z - 3
		local onSpace = math.abs(x - 86) < 40 and z > -80 and z < -20
		local onHarbor = x > 192 and x < 240 and z > -100 and z < -40
		if not onRoad and not inLake and not onRail and not onArena and not onMuseum and not onSpace and not onHarbor then
			B.tree(m, x, z, 6 + r() * 7, r() < 0.45)
		end
	end
end

-- tropas e veículos em movimento
local function life(m)
	-- jipe patrulhando as avenidas
	local jeep = Instance.new("Model")
	jeep.Name = "Jipe"
	B.root(jeep)
	B.box(jeep, 2.4, 1.4, 4, 0, 0.6, 0, "#56603e", M.Metal)
	B.box(jeep, 2.2, 0.9, 1.8, 0, 2, 0.6, "#3d4630", M.Fabric)
	B.box(jeep, 2.2, 0.8, 0.15, 0, 2, -0.8, "#20262e", M.Glass)
	for _, w in { { 1.3, 1.3 }, { -1.3, 1.3 }, { 1.3, -1.3 }, { -1.3, -1.3 } } do
		B.cylH(jeep, 1.2, 0.5, CFrame.new(w[1], 0.6, w[2]), "#1e1e1e")
	end
	jeep.Parent = m
	local az, ax = Scene.AVE_Z, Scene.AVE_X
	Anim.path(jeep, { Vector3.new(8, 0, az + 1.5), Vector3.new(ax - 1.5, 0, az + 1.5), Vector3.new(ax - 1.5, 0, 172), Vector3.new(ax + 1.5, 0, 172), Vector3.new(ax + 1.5, 0, az - 1.5), Vector3.new(172, 0, az - 1.5), Vector3.new(172, 0, az + 1.5), Vector3.new(ax + 1.5, 0, az + 1.5), Vector3.new(ax + 1.5, 0, 6), Vector3.new(ax - 1.5, 0, 6), Vector3.new(ax - 1.5, 0, az - 1.5), Vector3.new(8, 0, az - 1.5) }, 14, 0.5)
	-- caminhão de suprimentos entrando e saindo pelo portão
	local tr = B.truck(m, "#5c6b4a")
	Anim.path(tr, { Vector3.new(320, 0, az + 1.6), Vector3.new(ax + 6, 0, az + 1.6), Vector3.new(ax + 6, 0, az - 1.6), Vector3.new(320, 0, az - 1.6) }, 11, 0.5)
	-- pelotão marchando em volta da pista de treino
	local loop = { Vector3.new(8, 0, 40), Vector3.new(36, 0, 40), Vector3.new(36, 0, 60), Vector3.new(8, 0, 60) }
	for i = 0, 7 do
		local s = B.soldier(m, CFrame.new(), "#56603e")
		-- em fila: cada soldado 2,2 studs à frente do anterior
		Anim.path(s, loop, 4.5, 0.45, i * 2.2)
	end
	-- soldados andando pelas beiradas das avenidas (uniformes variados)
	local walks = {
		{ { 10, az - 3.4 }, { 94, az - 3.4 }, { 94, az + 3.4 }, { 10, az + 3.4 } },
		{ { ax - 3.4, 10 }, { ax - 3.4, az - 6 }, { ax + 3.4, az - 6 }, { ax + 3.4, 10 } },
		{ { ax - 3.4, az + 6 }, { ax - 3.4, 170 }, { ax + 3.4, 170 }, { ax + 3.4, az + 6 } },
		{ { 106, az - 3.4 }, { 170, az - 3.4 }, { 170, az + 3.4 }, { 106, az + 3.4 } },
	}
	local uniforms = { "#56603e", "#3d4630", "#2b3a55", "#6b5a3a", "#4f5a3a" }
	for i, w in walks do
		local pts = {}
		for _, p in w do
			table.insert(pts, Vector3.new(p[1], 0, p[2]))
		end
		for k = 0, 1 do
			local sd = B.soldier(m, CFrame.new(), uniforms[(i + k) % #uniforms + 1])
			Anim.path(sd, pts, 3 + k * 0.4, 0.45, k * 70 + i * 13)
		end
	end
	-- bandos de pássaros circulando sobre o campo
	for f, c in { { 250, 150, 70, 46 }, { -90, 40, 55, 52 } } do
		local ring = {}
		for k = 0, 15 do
			local a = k / 16 * math.pi * 2 * (f == 1 and 1 or -1)
			table.insert(ring, Vector3.new(c[1] + math.cos(a) * c[3], 0, c[2] + math.sin(a) * c[3]))
		end
		for b = 0, 4 do
			local bird = Instance.new("Model")
			bird.Name = "Passaro"
			B.root(bird)
			B.part(bird, Vector3.new(0.35, 0.3, 1), CFrame.new(), "#2a2a2a", M.SmoothPlastic).CastShadow = false
			for _, sg in { -1, 1 } do
				B.part(bird, Vector3.new(1.4, 0.08, 0.5), CFrame.new(sg * 0.7, 0.18, 0.05) * CFrame.Angles(0, 0, sg * math.rad(22)), "#2a2a2a", M.SmoothPlastic).CastShadow = false
			end
			bird.Parent = m
			-- em "V": cada um um pouco atrás e mais alto/baixo
			Anim.path(bird, ring, 11, c[4] + (b % 2) * 1.5 - b * 0.4, b * 3.2)
		end
	end
	-- dupla de aviões de patrulha circulando bem acima da base
	local ring = {}
	for k = 0, 23 do
		local a = -k / 24 * math.pi * 2
		table.insert(ring, Vector3.new(88 + math.cos(a) * 170, 0, 88 + math.sin(a) * 170))
	end
	local lap = 2 * math.pi * 170
	Anim.path(B.plane(m, "#7a8a58"), ring, 34, 62, 0)
	Anim.path(B.plane(m, "#6e7d50"), ring, 34, 66, lap * 0.04)
end

-- ferrovia de via dupla ao sul da muralha, com um trem a vapor indo e voltando
local RAIL_X0, RAIL_X1 = -520, 720
local function track(m, z: number)
	local len = RAIL_X1 - RAIL_X0
	local cx = (RAIL_X0 + RAIL_X1) / 2
	local bed = B.part(m, Vector3.new(len, 0.3, 3.6), CFrame.new(cx, 0.12, z), "#7d7466", M.Pebble)
	bed.CastShadow = false
	local ties = B.part(m, Vector3.new(len, 0.12, 2.6), CFrame.new(cx, 0.32, z), "#5a4630", M.WoodPlanks)
	ties.CastShadow = false
	for _, o in { -0.72, 0.72 } do
		local r = B.part(m, Vector3.new(len, 0.2, 0.18), CFrame.new(cx, 0.46, z + o), "#6e6a64", M.Metal)
		r.CastShadow = false
	end
end
local function car(m, len: number): Model
	local c = Instance.new("Model")
	c.Name = "Vagao"
	B.root(c)
	B.box(c, 2.4, 0.5, len, 0, 0.9, 0, "#2a2a2a", M.Metal)
	for _, zz in { -len / 2 + 1.3, len / 2 - 1.3 } do
		for _, x in { -1.25, 1.25 } do
			B.cylH(c, 1.1, 0.3, CFrame.new(x, 0.55, zz), "#1e1e1e", M.Metal)
		end
	end
	c.Parent = m
	return c
end
local function train(m)
	local cars = {}
	-- locomotiva (frente para -Z)
	local loco = car(m, 10)
	loco.Name = "Locomotiva"
	local boilerCf = CFrame.new(0, 2.5, -1.4) * CFrame.Angles(0, math.pi / 2, 0)
	B.cylH(loco, 2.3, 6.4, boilerCf, "#22262a", M.Metal)
	B.cylH(loco, 2.42, 0.5, CFrame.new(0, 2.5, -4.5) * CFrame.Angles(0, math.pi / 2, 0), "#3a3f44", M.Metal)
	for _, zz in { -3, -0.6, 1.4 } do
		B.cylH(loco, 2.38, 0.2, CFrame.new(0, 2.5, zz) * CFrame.Angles(0, math.pi / 2, 0), "#b08a3a", M.Metal)
	end
	B.cyl(loco, 0.8, 1.5, 0, 3.4, -3.7, "#1a1a1a", M.Metal)
	B.ball(loco, 0.95, 0, 3.75, -1, "#b08a3a", M.Metal)
	B.box(loco, 2.7, 2.6, 2.8, 0, 1.2, 2.9, "#5a2420", M.Metal)
	B.box(loco, 3, 0.25, 3.2, 0, 3.8, 2.9, "#1a1a1a", M.Metal)
	B.box(loco, 2.72, 0.7, 1.2, 0, 2.4, 2.9, "#20262e", M.Glass)
	for _, zz in { -2.6, -0.8, 1 } do
		for _, x in { -1.3, 1.3 } do
			B.cylH(loco, 1.6, 0.25, CFrame.new(x, 0.85, zz), "#9a2a22", M.Metal)
		end
	end
	B.part(loco, Vector3.new(2.6, 0.9, 0.9), CFrame.new(0, 0.75, -5.1) * CFrame.Angles(math.rad(35), 0, 0), "#9a2a22", M.Metal)
	local lamp = B.ball(loco, 0.6, 0, 2.6, -4.85, "#fff6c8", M.Neon)
	lamp.CastShadow = false
	B.lit(lamp)
	local stack = B.part(loco, Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 4.4, -3.7), "#1a1a1a", M.Metal)
	stack.Transparency = 1
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(205, 205, 200)
	smoke.Opacity = 0.18
	smoke.RiseVelocity = 3
	smoke.Size = 1.2
	smoke.Parent = stack
	table.insert(cars, { loco, 10 })
	-- tênder com carvão
	local tender = car(m, 5)
	B.box(tender, 2.6, 1.8, 4.6, 0, 1.15, 0, "#22262a", M.Metal)
	B.box(tender, 2.2, 0.4, 3.8, 0, 2.9, 0, "#141414", M.Slate)
	table.insert(cars, { tender, 5 })
	-- vagões: carga fechada, prancha com tanque, carga fechada
	local box1 = car(m, 8)
	B.box(box1, 2.7, 2.6, 7.6, 0, 1.15, 0, "#6b3a26", M.WoodPlanks)
	B.box(box1, 2.9, 0.2, 7.8, 0, 3.75, 0, "#3a2a20", M.Metal)
	B.box(box1, 2.72, 1.6, 1.6, 0, 1.5, 0, "#4a2a1c", M.Wood)
	table.insert(cars, { box1, 8 })
	local flat = car(m, 8)
	B.tank(flat, CFrame.new(0, 1.15, 0) * CFrame.Angles(0, math.pi / 2, 0), "#56603e", 0.75)
	table.insert(cars, { flat, 8 })
	local box2 = car(m, 8)
	B.box(box2, 2.7, 2.6, 7.6, 0, 1.15, 0, "#4f5a3a", M.WoodPlanks)
	B.box(box2, 2.9, 0.2, 7.8, 0, 3.75, 0, "#2a3020", M.Metal)
	table.insert(cars, { box2, 8 })
	-- via de ida (z1, para leste) e de volta (z2, para oeste); as pontas ficam longe da vista
	local z1, z2 = Scene.RAIL_Z[1], Scene.RAIL_Z[2]
	local pts = { Vector3.new(RAIL_X0 + 20, 0, z2), Vector3.new(RAIL_X1 - 20, 0, z2), Vector3.new(RAIL_X1 - 20, 0, z1), Vector3.new(RAIL_X0 + 20, 0, z1) }
	local d = 400 -- começa a ~400 studs da ponta oeste
	for i, cl in cars do
		Anim.path(cl[1], pts, 16, 0.42, d)
		local nxt = cars[i + 1]
		if nxt then
			d -= cl[2] / 2 + nxt[2] / 2 + 0.6
		end
	end
end
local function railway(m)
	for _, z in Scene.RAIL_Z do
		track(m, z)
	end
	train(m)
end

-- estádio da Arena de Guerra, fora da muralha a leste (toque abre a Arena)
Scene.ARENA = Vector3.new(246, 0, 128)
local function stadium(root: Instance)
	local m = Instance.new("Model")
	m.Name = "Arena"
	m:SetAttribute("Tap", "arena")
	local c = Scene.ARENA
	local RX, RZ = 30, 20 -- raios do campo (elipse)
	-- acesso a partir da avenida
	road(m, c.X, (Scene.AVE_Z + 3 + c.Z - RZ - 10) / 2, 6, c.Z - RZ - 10 - Scene.AVE_Z - 3, false)
	-- praça de entrada
	B.part(m, Vector3.new(30, 0.5, 10), CFrame.new(c.X, 0.45, c.Z - RZ - 13), "#bfb8a6", M.Pavement)
	-- campo: gramado com faixas, pista de terra em volta e linhas brancas
	B.part(m, Vector3.new(RX * 2 + 10, 0.4, RZ * 2 + 10), CFrame.new(c.X, 0.2, c.Z), "#a5653d", M.Ground)
	B.part(m, Vector3.new(0.5, RX * 2 - 2, RZ * 2 - 2), CFrame.new(c.X, 0.5, c.Z) * CFrame.Angles(0, 0, math.pi / 2), "#5e8f3a", M.Grass, Enum.PartType.Cylinder)
	for i = -3, 3 do
		local p = B.part(m, Vector3.new(4.2, 0.52, RZ * 1.4), CFrame.new(c.X + i * 8.4, 0.5, c.Z), i % 2 == 0 and "#6a9a40" or "#5e8f3a", M.Grass)
		p.CastShadow = false
	end
	for _, z in { -1, 1 } do
		local p = B.part(m, Vector3.new(RX * 1.5, 0.56, 0.4), CFrame.new(c.X, 0.52, c.Z + z * RZ * 0.7), "#f2efe6", M.SmoothPlastic)
		p.CastShadow = false
	end
	local ml = B.part(m, Vector3.new(0.4, 0.56, RZ * 1.4), CFrame.new(c.X, 0.52, c.Z), "#f2efe6", M.SmoothPlastic)
	ml.CastShadow = false
	-- arquibancadas: 3 degraus em anel, com a torcida em cubos coloridos
	local r = U.rng(4242)
	local crowd = { "#c8322b", "#3d5a80", "#e9b949", "#f2efe6", "#56603e", "#7a3b5a", "#d98c3a" }
	local N = 28
	for i = 0, N - 1 do
		local a0 = i / N * math.pi * 2
		local a1 = (i + 1) / N * math.pi * 2
		local am = (a0 + a1) / 2
		local front = math.abs(math.sin(am)) > 0.92 and math.sin(am) < 0 -- abertura da entrada (lado da avenida)
		if not front then
			for t = 0, 2 do
				local rx, rz = RX + 7 + t * 4.2, RZ + 7 + t * 4.2
				local p0 = Vector3.new(c.X + math.cos(a0) * rx, 0, c.Z + math.sin(a0) * rz)
				local p1 = Vector3.new(c.X + math.cos(a1) * rx, 0, c.Z + math.sin(a1) * rz)
				local mid = (p0 + p1) / 2
				local len = (p1 - p0).Magnitude + 0.6
				local h = 2.2 + t * 2.4
				local cf = CFrame.lookAt(mid, p1)
				B.part(m, Vector3.new(4.4, h, len), cf + Vector3.new(0, h / 2, 0), t % 2 == 0 and "#b9b3a3" or "#a8a292", M.Concrete)
				-- torcida (alguns lugares vazios)
				for k = 0, math.floor(len / 1.6) - 1 do
					if r() < 0.72 then
						local q = B.part(m, Vector3.new(0.9, 1.1, 0.9), cf * CFrame.new(0, h + 0.55, -len / 2 + 0.8 + k * 1.6), crowd[1 + math.floor(r() * #crowd)], M.SmoothPlastic)
						q.CastShadow = false
					end
				end
			end
			-- parede externa com faixa colorida
			local rx, rz = RX + 19.5, RZ + 19.5
			local p0 = Vector3.new(c.X + math.cos(a0) * rx, 0, c.Z + math.sin(a0) * rz)
			local p1 = Vector3.new(c.X + math.cos(a1) * rx, 0, c.Z + math.sin(a1) * rz)
			local cf = CFrame.lookAt((p0 + p1) / 2, p1)
			local len = (p1 - p0).Magnitude + 0.6
			B.part(m, Vector3.new(1.4, 10, len), cf + Vector3.new(0, 5, 0), "#8f8a7c", M.Concrete)
			local band = B.part(m, Vector3.new(1.5, 1.2, len), cf + Vector3.new(0, 8.6, 0), i % 2 == 0 and "#7a3b5a" or "#e9b949", M.SmoothPlastic)
			band.CastShadow = false
			if i % 4 == 0 then
				B.flag(m, (p0.X + p1.X) / 2, 10, (p0.Z + p1.Z) / 2, 6, i % 8 == 0 and "#c8322b" or "#3d5a80")
			end
		end
	end
	-- portal da entrada com o nome
	local gz = c.Z - RZ - 18
	for _, x in { -7, 7 } do
		B.box(m, 3, 13, 3, c.X + x, 0, gz, "#8a857a", M.Concrete)
		B.box(m, 3.6, 0.8, 3.6, c.X + x, 13, gz, "#6f6b62", M.Concrete)
	end
	B.box(m, 18, 3, 2.4, c.X, 10, gz, "#7a3b5a", M.Concrete)
	local sign = B.box(m, 12, 1.6, 0.3, c.X, 10.7, gz - 1.3, "#e9b949", M.Neon)
	sign.CastShadow = false
	B.lit(sign)
	-- holofotes nos 4 cantos (luz e facho à noite)
	for _, q in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
		local x, z = c.X + q[1] * (RX + 16), c.Z + q[2] * (RZ + 16)
		B.box(m, 1, 22, 1, x, 0, z, "#4a4a48", M.Metal)
		B.box(m, 5, 2.6, 1, x, 22, z, "#2e2e2c", M.Metal, math.atan2(q[2], -q[1]) + math.pi / 2)
		local lamp = B.box(m, 4.4, 2, 0.4, x - q[1] * 0.4, 22.3, z - q[2] * 0.4, "#fff4cc", M.Neon, math.atan2(q[2], -q[1]) + math.pi / 2)
		lamp.CastShadow = false
		B.lit(lamp)
		local beamLen = 30
		local from = Vector3.new(x, 22, z)
		local to = Vector3.new(c.X, 0.5, c.Z)
		local dir = (to - from).Unit
		local beam = B.part(m, Vector3.new(6, 6, beamLen), CFrame.lookAt(from + dir * beamLen / 2, to), "#fff4cc", M.Neon)
		beam.CastShadow = false
		B.nightOnly(beam, 0.88)
	end
	-- placar
	local sx, sz = c.X, c.Z + RZ + 22
	for _, x in { -6, 6 } do
		B.box(m, 1, 12, 1, sx + x, 0, sz, "#4a4a48", M.Metal)
	end
	B.box(m, 16, 7, 1.2, sx, 10, sz, "#1d2117", M.Metal)
	local scr = B.box(m, 14.4, 5.4, 0.2, sx, 10.8, sz - 0.7, "#2e6f8f", M.Neon)
	scr.CastShadow = false
	B.lit(scr)
	-- dois blindados em exibição no campo, um de frente para o outro
	B.tank(m, CFrame.new(c.X - 12, 0.6, c.Z), "#56603e", 1.6)
	B.tank(m, CFrame.new(c.X + 12, 0.6, c.Z) * CFrame.Angles(0, math.pi, 0), "#7a3b2e", 1.6)
	-- tribuna de honra
	B.box(m, 14, 1, 5, c.X, 7.6, c.Z + RZ + 9, "#7a3b5a", M.Fabric)
	B.box(m, 15, 0.5, 6, c.X, 12, c.Z + RZ + 9, "#e9b949", M.Metal)
	m.Parent = root
	return m
end

-- Museu de Guerra (fora da muralha, ao norte da avenida): prédio neoclássico com peças expostas no jardim
Scene.MUSEUM = Vector3.new(246, 0, 22)
local function museum(root: Instance)
	local m = Instance.new("Model")
	m.Name = "Museu"
	m:SetAttribute("Tap", "museum")
	local c = Scene.MUSEUM
	local front = c.Z + 12 -- fachada voltada para a avenida (+Z)
	-- acesso a partir da avenida e praça calçada
	road(m, c.X, (Scene.AVE_Z - 3 + front + 10) / 2, 6, Scene.AVE_Z - 3 - front - 10, false)
	B.part(m, Vector3.new(60, 0.4, 18), CFrame.new(c.X, 0.4, front + 5), "#cfc8b4", M.Pavement)
	-- jardim
	B.part(m, Vector3.new(64, 0.3, 44), CFrame.new(c.X, 0.25, c.Z - 2), "#6a9a40", M.Grass)
	-- pódio, salão principal e cornija
	B.box(m, 40, 2, 26, c.X, 0.4, c.Z, "#d8d1bd", M.Marble)
	for i = 0, 2 do
		B.box(m, 16 - i * 0.01, 0.6, 2.4, c.X, 0.4 + i * 0.6, front + 1.6 + (2 - i) * 1.2, "#e6dfcc", M.Marble)
	end
	B.box(m, 34, 11, 20, c.X, 2.4, c.Z - 1, "#efe8d6", M.Marble)
	B.box(m, 35, 1, 21, c.X, 13.4, c.Z - 1, "#d8d1bd", M.Marble)
	-- pórtico: seis colunas e frontão
	B.box(m, 30, 0.8, 7, c.X, 2.4, front - 2.4, "#e6dfcc", M.Marble)
	for i = 0, 5 do
		local col = B.cyl(m, 1.6, 10, c.X - 12.5 + i * 5, 3.2, front - 0.6, "#f8f4ea", M.Marble)
		col.CastShadow = true
	end
	B.box(m, 31, 1.2, 7.4, c.X, 13.2, front - 2.4, "#e6dfcc", M.Marble)
	-- frontão baixo: tímpano em dois triângulos e telhado inclinado por cima
	local half, rise = 15.5, 4.6
	local ang = math.atan(rise / half)
	for _, sx in { -1, 1 } do
		B.part(m, Vector3.new(0.6, rise, half), CFrame.new(c.X + sx * half / 2, 14.4 + rise / 2, front + 0.4) * CFrame.Angles(0, -sx * math.pi / 2, 0), "#efe8d6", M.Marble, Enum.PartType.Wedge)
		B.part(m, Vector3.new(half / math.cos(ang) + 0.6, 0.6, 8), CFrame.new(c.X + sx * half / 2, 14.4 + rise / 2 + 0.35, front - 2.6) * CFrame.Angles(0, 0, -sx * ang), "#d8d1bd", M.Marble)
	end
	B.gable(m, 34, 20, c.X, 14.4, c.Z - 1, "#8a8f86", M.Slate)
	-- faixa com o nome e portas de bronze
	B.box(m, 18, 1.6, 0.3, c.X, 11.2, front + 0.75, "#2e3a26", M.SmoothPlastic)
	B.box(m, 16, 0.2, 0.32, c.X, 12.9, front + 0.75, "#e9b949", M.Metal)
	B.box(m, 4.4, 6.4, 0.4, c.X, 2.4, c.Z + 9.1, "#7a5a2a", M.Metal)
	B.windows(m, 3, 9, 6.5, c.X - 11, c.Z + 9, 0.05)
	B.windows(m, 3, 9, 6.5, c.X + 11, c.Z + 9, 0.05)
	-- claraboia de vidro no telhado
	local glass = B.box(m, 10, 2.4, 6, c.X, 15.4, c.Z - 1, "#bfe3f2", M.Glass)
	glass.Transparency = 0.35
	-- bandeiras e postes de luz
	B.natFlag(m, c.X - 17, 2.4, front - 3, 9, "#e9b949")
	B.natFlag(m, c.X + 17, 2.4, front - 3, 9, "#e9b949")
	B.lamp(m, c.X - 6, front + 13)
	B.lamp(m, c.X + 6, front + 13)
	-- peças expostas no jardim, cada uma num pedestal
	local function plinth(x: number, z: number, w: number, d: number)
		B.box(m, w, 1.2, d, x, 0.4, z, "#bdb7a6", M.Concrete)
		B.box(m, w + 0.6, 0.3, d + 0.6, x, 1.6, z, "#d8d1bd", M.Marble)
	end
	-- tanque da Grande Guerra (losango, lagartas por cima)
	plinth(c.X - 25, front + 3, 9, 6)
	local tx, tz = c.X - 25, front + 3
	B.part(m, Vector3.new(7.6, 3, 4.4), CFrame.new(tx, 3.6, tz), "#6d6a4a", M.Metal)
	for _, sz in { -1, 1 } do
		B.part(m, Vector3.new(8.2, 3.4, 0.8), CFrame.new(tx, 3.7, tz + sz * 2.5) * CFrame.Angles(0, 0, 0), "#3e3c2c", M.Metal)
		B.cylH(m, 0.5, 2, CFrame.new(tx, 3.4, tz + sz * 3.4) * CFrame.Angles(0, math.pi / 2, 0), "#2a2a22", M.Metal)
	end
	-- avião de caça sobre um mastro
	plinth(c.X + 25, front + 3, 5, 5)
	B.cyl(m, 0.6, 7, c.X + 25, 1.9, front + 3, "#8a8a86", M.Metal)
	local pl = B.plane(m, "#5d6b48")
	pl:PivotTo(CFrame.new(c.X + 25, 10, front + 3) * CFrame.Angles(0, math.rad(-30), math.rad(12)))
	-- pedaços do Muro de Berlim com grafite
	local cols = { "#d94c3d", "#3d8ad9", "#e9c23a", "#5ab04a" }
	for i = 0, 2 do
		local x = c.X - 26 + i * 3.4
		B.part(m, Vector3.new(3, 7, 1.1), CFrame.new(x, 4, c.Z - 8) * CFrame.Angles(0, math.rad(8 * (i - 1)), 0), "#b9b4a6", M.Concrete)
		B.part(m, Vector3.new(2.4, 2.4, 0.12), CFrame.new(x, 3.4, c.Z - 7.4) * CFrame.Angles(0, math.rad(8 * (i - 1)), 0), cols[i + 1], M.SmoothPlastic)
		B.part(m, Vector3.new(1.4, 1.2, 0.12), CFrame.new(x + 0.4, 5.6, c.Z - 7.4) * CFrame.Angles(0, math.rad(8 * (i - 1)), 0), cols[(i + 2) % 4 + 1], M.SmoothPlastic)
	end
	-- canhão antigo do outro lado
	plinth(c.X + 25, c.Z - 7, 6, 4)
	B.cylH(m, 0.9, 5.6, CFrame.new(c.X + 24, 3.4, c.Z - 7) * CFrame.Angles(0, 0, math.rad(12)), "#2e2e2a", M.Metal)
	for _, sz in { -1, 1 } do
		B.cylH(m, 2.4, 0.4, CFrame.new(c.X + 25.6, 3, c.Z - 7 + sz * 1.3) * CFrame.Angles(0, math.pi / 2, 0), "#5a3a22", M.Wood)
	end
	-- visitantes
	for i, v in { { -4, 6, 0.4 }, { 3, 8, -2.6 }, { -14, 10, 2 }, { 15, 7, -1 } } do
		B.soldier(m, CFrame.new(c.X + v[1], 0.6, front + v[2]) * CFrame.Angles(0, v[3], 0), ({ "#7a5a3a", "#3d5a80", "#8a3a2a", "#4f5a3a" })[i])
	end
	m.Parent = root
	return m
end

-- Tribuna de Honra do Desfile Militar (fora do portão, ao norte da avenida, de frente para ela)
Scene.TRIBUNE = Vector3.new(198, 0, 51)
local function tribune(root: Instance)
	local m = Instance.new("Model")
	m.Name = "Tribuna"
	m:SetAttribute("Tap", "parade")
	local c = Scene.TRIBUNE
	local front = c.Z + 5 -- degrau da frente, voltado para a avenida (+Z)
	-- calçada entre a tribuna e a avenida
	B.part(m, Vector3.new(26, 0.4, Scene.AVE_Z - 3 - front), CFrame.new(c.X, 0.3, (front + Scene.AVE_Z - 3) / 2), "#cfc8b4", M.Pavement)
	-- plataforma de concreto com pano vermelho e faixa dourada na frente
	B.box(m, 22, 2.6, 10, c.X, 0.2, c.Z, "#bdb7a6", M.Concrete)
	B.box(m, 22.2, 2.2, 0.3, c.X, 0.4, front + 0.1, "#8a1f1f", M.Fabric)
	B.box(m, 22.3, 0.25, 0.32, c.X, 2.3, front + 0.12, "#e9b949", M.Metal)
	for i = -2, 2 do
		-- dobras do pano
		B.box(m, 0.25, 2.2, 0.36, c.X + i * 4.4, 0.4, front + 0.14, "#6e1818", M.Fabric)
	end
	-- escadinha central até a plataforma
	for i = 0, 2 do
		B.box(m, 4, 0.8 * (i + 1), 1, c.X, 0.2, front + 2.4 - i * 0.9, "#d8d1bd", M.Concrete)
	end
	-- três fileiras de bancos em degraus (a de trás é a mais alta)
	for row = 0, 2 do
		local z = c.Z + 2.4 - row * 2.6
		local top = 2.8 + row * 0.8
		if row > 0 then
			B.box(m, 20, row * 0.8, 2.6, c.X, 2.8, z, "#a9a395", M.Concrete)
		end
		B.box(m, 19, 0.35, 0.9, c.X, top + 0.6, z - 0.6, "#6a4a2a", M.Wood)
		B.box(m, 19, 0.6, 0.25, c.X, top, z - 0.2, "#4a3a22", M.Wood)
	end
	-- cobertura listrada sobre quatro colunas
	for _, x in { -10, 10 } do
		for _, z in { front - 0.6, c.Z - 4.6 } do
			B.cyl(m, 0.5, 9.2, c.X + x, 2.8, z, "#e6dfcc", M.Marble)
		end
	end
	local roof = B.part(m, Vector3.new(23, 0.5, 11), CFrame.new(c.X, 12.4, c.Z) * CFrame.Angles(math.rad(-6), 0, 0), "#e6dfcc", M.SmoothPlastic)
	roof.CastShadow = true
	for i = 0, 11 do
		local stripe = B.part(m, Vector3.new(23 / 12, 1.2, 0.2), CFrame.new(c.X - 11.5 + (i + 0.5) * 23 / 12, 11.6, front + 0.5), i % 2 == 0 and "#8a1f1f" or "#f2efe6", M.Fabric)
		stripe.CastShadow = false
	end
	-- brasão dourado no centro do toldo
	B.cylH(m, 2.2, 0.3, CFrame.new(c.X, 12.2, front + 0.7) * CFrame.Angles(0, math.pi / 2, 0), "#e9b949", M.Metal)
	B.cylH(m, 1.5, 0.36, CFrame.new(c.X, 12.2, front + 0.72) * CFrame.Angles(0, math.pi / 2, 0), "#56603e", M.Metal)
	-- púlpito com microfone e autoridades na primeira fileira
	B.box(m, 2, 2.2, 1.2, c.X, 2.8, front - 1, "#5a3e24", M.Wood)
	B.cyl(m, 0.12, 1, c.X, 5, front - 1.2, "#2a2a2a", M.Metal)
	for _, v in { { -6, "#2e3a26" }, { -3.4, "#3d5a80" }, { 3.4, "#2e3a26" }, { 6, "#5a2a22" } } do
		B.soldier(m, CFrame.new(c.X + v[1], 2.8, front - 1.6) * CFrame.Angles(0, math.pi, 0), v[2])
	end
	B.soldier(m, CFrame.new(c.X, 2.8, front - 2) * CFrame.Angles(0, math.pi, 0), "#1f2a1a")
	-- bandeiras dos lados e vasos de flores
	B.natFlag(m, c.X - 12.6, 0.2, front - 1, 13, "#8b3a2b")
	B.natFlag(m, c.X + 12.6, 0.2, front - 1, 13, "#8b3a2b")
	for _, x in { -8, 8 } do
		B.box(m, 1.4, 1, 1.4, c.X + x, 0.4, front + 1.4, "#8a7a5a", M.Concrete)
		B.ball(m, 1.5, c.X + x, 1.7, front + 1.4, "#4f7a32", M.Grass)
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2
			B.ball(m, 0.5, c.X + x + math.cos(a) * 0.5, 2.25, front + 1.4 + math.sin(a) * 0.5, k % 2 == 0 and "#d9343a" or "#f2c94c", M.SmoothPlastic)
		end
	end
	m.Parent = root
	return m
end

-- Porto dos Comboios na margem oeste do lago: cais de concreto, guindaste, armazém e farol
Scene.HARBOR = Vector3.new(226, 0, -70)
-- vagas dos navios (CFrame do centro do casco, proa para -Z do CFrame)
Scene.BERTHS = {
	CFrame.new(247, 0, -61.2) * CFrame.Angles(0, math.pi / 2, 0),
	CFrame.new(247, 0, -78.8) * CFrame.Angles(0, math.pi / 2, 0),
	CFrame.new(286, 0, -70),
}
local function harbor(root: Instance)
	local m = Instance.new("Model")
	m.Name = "Porto"
	m:SetAttribute("Tap", "convoy")
	local h = Scene.HARBOR
	-- pátio do porto em terra
	B.part(m, Vector3.new(30, 0.3, 40), CFrame.new(h.X - 14, 0.2, h.Z), "#a8a294", M.Concrete)
	-- cais avançando lago adentro, sobre estacas
	B.box(m, 46, 1.2, 8, h.X + 23, 0.4, h.Z, "#9a968a", M.Concrete)
	for x = h.X + 2, h.X + 44, 6 do
		for _, dz in { -3.6, 3.6 } do
			B.cyl(m, 0.8, 1.6, x, -1, h.Z + dz, "#5a4a3a", M.Wood)
		end
	end
	-- cabeço de amarração e defensas de pneu
	for x = h.X + 6, h.X + 42, 8 do
		for _, dz in { -3.7, 3.7 } do
			B.cyl(m, 0.6, 0.7, x, 1.6, h.Z + dz, "#2a2a2a", M.Metal)
			B.cylH(m, 1, 0.5, CFrame.new(x + 2, 1, h.Z + dz * 1.12) * CFrame.Angles(0, math.pi / 2, 0), "#1e1e1e", M.Rubber)
		end
	end
	B.box(m, 10, 1.2, 14, h.X + 50, 0.4, h.Z, "#9a968a", M.Concrete) -- cabeça do cais
	-- guindaste de pórtico sobre trilhos
	local cx = h.X + 14
	for _, dz in { -3.2, 3.2 } do
		B.box(m, 0.5, 0.25, 40, cx - 8, 1.6, h.Z + dz, "#5a5a56", M.Metal, math.pi / 2)
	end
	for _, o in { { -2.8, -3.2 }, { 2.8, -3.2 }, { -2.8, 3.2 }, { 2.8, 3.2 } } do
		B.box(m, 0.6, 12, 0.6, cx + o[1], 1.6, h.Z + o[2], "#d99a2b", M.Metal)
	end
	B.box(m, 6.4, 0.8, 7, cx, 13.6, h.Z, "#d99a2b", M.Metal)
	B.box(m, 2.2, 1.8, 2, cx + 1, 14.4, h.Z, "#3a3f46", M.Metal) -- cabine
	B.box(m, 0.6, 0.6, 22, cx, 14.2, h.Z, "#d99a2b", M.Metal) -- lança sobre as vagas
	B.cyl(m, 0.1, 6, cx, 8.2, h.Z + 9, "#2a2a2a", M.Metal) -- cabo
	B.box(m, 1.6, 0.4, 1.6, cx, 7.8, h.Z + 9, "#c8322b", M.Metal) -- gancho
	-- armazém de tijolos com telhado de duas águas
	B.box(m, 12, 6, 18, h.X - 18, 0.3, h.Z - 4, "#8b4a32", M.Brick)
	B.gable(m, 13, 19, h.X - 18, 6.3, h.Z - 4, "#4a4a48")
	B.box(m, 0.3, 4, 6, h.X - 11.9, 0.3, h.Z - 4, "#3a3a36", M.Metal) -- porta de correr
	B.box(m, 0.25, 1, 14, h.X - 11.9, 5, h.Z - 4, "#e9e4d4", M.SmoothPlastic) -- faixa do letreiro
	-- pilhas de carga e tambores
	B.crates(m, h.X - 6, h.Z + 12, 6, 7)
	B.crates(m, h.X + 4, h.Z - 12, 4, 3)
	B.barrels(m, h.X - 4, h.Z - 15, 6, "#4a5a7a")
	B.barrels(m, h.X - 20, h.Z + 12, 5, "#7a3a2a")
	-- farol na ponta do cais
	local fx, fz = h.X + 53, h.Z - 5
	B.cyl(m, 2.6, 1, fx, 1.6, fz, "#d8d4c8", M.Concrete)
	for i = 0, 3 do
		B.cyl(m, 2.2 - i * 0.2, 2.2, fx, 2.6 + i * 2.2, fz, i % 2 == 0 and "#f2efe6" or "#c8322b", M.SmoothPlastic)
	end
	B.cyl(m, 1.8, 1.4, fx, 11.4, fz, "#20262e", M.Glass)
	local lamp = B.ball(m, 1.1, fx, 12.1, fz, "#fff4c8", M.Neon)
	B.lit(lamp)
	B.cyl(m, 2, 0.5, fx, 12.8, fz, "#3a3a36", M.Metal)
	-- facho do farol girando à noite
	for k = 0, 1 do
		local beam = B.part(m, Vector3.new(26, 1.4, 1.4), CFrame.new(fx, 12.1, fz), "#fff4c8", M.Neon)
		beam.CanCollide = false
		beam.CastShadow = false
		B.nightOnly(beam, 0.72)
		local c0 = Vector3.new(fx, 12.1, fz)
		Anim.add(beam, function(now: number)
			local a = now * 0.9 + k * math.pi
			return CFrame.new(c0) * CFrame.Angles(0, a, 0) * CFrame.new(13.5, 0, 0)
		end)
	end
	B.flag(m, h.X - 26, 0.3, h.Z + 16, 8, "#1f3a5a")
	-- estivadores levando caixas do armazém até o cais
	for i = 0, 2 do
		local w = B.soldier(m, CFrame.new(), ({ "#3d5a80", "#5a4a3a", "#3d5a80" })[i + 1])
		B.part(w, Vector3.new(1, 0.8, 0.9), CFrame.new(0, 2.95, 0), "#8a6a3a", M.WoodPlanks) -- caixa na cabeça
		local zz = h.Z - 1.6 + i * 1.6
		Anim.path(w, { Vector3.new(h.X - 11, 0, zz), Vector3.new(h.X + 30, 0, zz), Vector3.new(h.X + 30, 0, zz + 0.8), Vector3.new(h.X - 11, 0, zz + 0.8) }, 3.2 + i * 0.3, 1.1, i * 9)
	end
	-- gaivotas brancas circulando sobre o lago
	for g = 0, 5 do
		local gx, gz, r, y = 292 + (g % 2) * 8, -72 - (g % 3) * 6, 26 + g * 5, 16 + (g % 3) * 4
		local body = B.part(m, Vector3.new(0.4, 0.35, 1.1), CFrame.new(gx, y, gz), "#f2f2ee", M.SmoothPlastic)
		body.CastShadow = false
		body.CanCollide = false
		local dir = g % 2 == 0 and 1 or -1
		local sp = 0.35 + g * 0.04
		local function at(now: number): CFrame
			local a = now * sp * dir + g * 1.3
			local p = Vector3.new(gx + math.cos(a) * r, y + math.sin(now * 0.7 + g) * 1.5, gz + math.sin(a) * r)
			local tangent = Vector3.new(-math.sin(a) * dir, 0, math.cos(a) * dir)
			return CFrame.lookAt(p, p + tangent) * CFrame.Angles(0, 0, -dir * 0.25)
		end
		Anim.add(body, at)
		for _, sg in { -1, 1 } do
			local wing = B.part(m, Vector3.new(1.5, 0.08, 0.55), CFrame.new(gx, y, gz), "#e4e4de", M.SmoothPlastic)
			wing.CastShadow = false
			wing.CanCollide = false
			Anim.add(wing, function(now: number)
				local flap = math.sin(now * 7 + g) * 0.45
				return at(now) * CFrame.new(sg * 0.2, 0.1, 0) * CFrame.Angles(0, 0, sg * (0.2 + flap)) * CFrame.new(sg * 0.7, 0, 0)
			end)
		end
		local tip = B.part(m, Vector3.new(0.12, 0.12, 0.25), CFrame.new(gx, y, gz), "#e9b949", M.SmoothPlastic)
		tip.CastShadow = false
		tip.CanCollide = false
		Anim.add(tip, function(now: number)
			return at(now) * CFrame.new(0, 0, -0.65)
		end)
	end
	B.lamp(m, h.X + 2, h.Z + 5)
	B.lamp(m, h.X + 30, h.Z - 5)
	m.Parent = root
	return m
end

-- Centro Espacial (ao norte da muralha): plataforma de lançamento, torre de serviço, tanques e bunker de controle
Scene.SPACE = Vector3.new(92, 0, -50)
-- lugares de pouso das caixas da Ponte Aérea (chão livre dentro da muralha)
Scene.DROPS = {
	Vector3.new(28, 0, 14), Vector3.new(70, 0, 44), Vector3.new(43, 0, 98), Vector3.new(70, 0, 134), Vector3.new(70, 0, 152),
	Vector3.new(115, 0, 29), Vector3.new(142, 0, 20), Vector3.new(151, 0, 100), Vector3.new(148, 0, 146), Vector3.new(118, 0, 158),
}
local function spaceport(root: Instance)
	local m = Instance.new("Model")
	m.Name = "CentroEspacial"
	m:SetAttribute("Tap", "space")
	local c = Scene.SPACE
	-- chão de concreto e plataforma
	B.part(m, Vector3.new(64, 0.3, 46), CFrame.new(c.X - 6, 0.2, c.Z + 4), "#b9b4a6", M.Concrete)
	B.cyl(m, 22, 1.2, c.X, 0.3, c.Z, "#9a968a", M.Concrete)
	B.cyl(m, 14, 0.25, c.X, 1.5, c.Z, "#7a766c", M.Concrete)
	-- vala das chamas
	B.box(m, 6, 0.3, 18, c.X, 1.35, c.Z + 9, "#2a2a28", M.Concrete)
	-- torre de serviço treliçada com braços e guindaste no topo
	local tx, tz, H = c.X + 8, c.Z, 38
	for _, o in { { -1.6, -1.6 }, { 1.6, -1.6 }, { -1.6, 1.6 }, { 1.6, 1.6 } } do
		B.box(m, 0.5, H, 0.5, tx + o[1], 1.5, tz + o[2], "#c8322b", M.Metal)
	end
	for y = 4, H, 4 do
		B.box(m, 3.7, 0.3, 0.3, tx, 1.5 + y, tz - 1.6, "#c8322b", M.Metal)
		B.box(m, 3.7, 0.3, 0.3, tx, 1.5 + y, tz + 1.6, "#c8322b", M.Metal)
		B.box(m, 0.3, 0.3, 3.7, tx - 1.6, 1.5 + y, tz, "#c8322b", M.Metal)
		B.box(m, 0.3, 0.3, 3.7, tx + 1.6, 1.5 + y, tz, "#c8322b", M.Metal)
		-- diagonal
		B.part(m, Vector3.new(0.22, 5.6, 0.22), CFrame.new(tx + 1.6, 1.5 + y - 2, tz) * CFrame.Angles(math.rad(45), 0, 0), "#a82a24", M.Metal)
	end
	for _, y in { 12, 22, 30 } do
		B.box(m, 5.2, 0.5, 1.2, tx - 4.2, 1.5 + y, tz, "#8a8a86", M.Metal)
	end
	B.box(m, 5, 0.6, 5, tx, 1.5 + H, tz, "#8a8a86", M.Metal)
	B.box(m, 9, 0.6, 0.8, tx - 2, 2.5 + H, tz, "#e9b949", M.Metal)
	-- tanques esféricos de combustível
	for i, o in { { -24, -10 }, { -24, 0 }, { -24, 10 } } do
		B.ball(m, 7, c.X + o[1], 4.5, c.Z + o[2], i == 2 and "#e8e4d8" or "#d8d4c8", M.Metal)
		for _, a in { 0.8, 2.4, 3.9, 5.5 } do
			B.cyl(m, 0.5, 2, c.X + o[1] + math.cos(a) * 2.4, 0.3, c.Z + o[2] + math.sin(a) * 2.4, "#6a6a66", M.Metal)
		end
	end
	-- bunker de controle com janelas e antena
	B.box(m, 14, 4, 8, c.X - 22, 0.3, c.Z + 21, "#9a968a", M.Concrete)
	B.box(m, 15, 0.6, 9, c.X - 22, 4.3, c.Z + 21, "#7a766c", M.Concrete)
	B.box(m, 10, 1, 0.2, c.X - 22, 2.2, c.Z + 25.1, "#20262e", M.Glass)
	B.cyl(m, 0.3, 7, c.X - 26, 4.9, c.Z + 20, "#8a8a86", M.Metal)
	B.ball(m, 0.8, c.X - 26, 11.9, c.Z + 20, "#d9343a", M.Neon)
	-- holofotes da plataforma
	B.lamp(m, c.X - 12, c.Z - 12)
	B.lamp(m, c.X + 14, c.Z + 12)
	m.Parent = root
	return m
end

function Scene.build(root: Instance)
	local m = Instance.new("Model")
	m.Name = "Cenario"
	ground(m)
	roads(m)
	walls(m)
	props(m)
	countryside(m)
	railway(m)
	life(m)
	m.Parent = root
	stadium(root)
	museum(root)
	tribune(root)
	spaceport(root)
	harbor(root)
	return m
end

return Scene
