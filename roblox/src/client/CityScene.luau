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

-- ===================== mobiliário urbano (visual novo: ferro escuro, remates dourados, pedra clara) =====================
local IRON, GOLD = "#2f3338", Castle.GOLD
local FLOWERS = { "#e8524a", "#f2c94c", "#f4f1e8", "#d86fb0", "#ff8a3a" }

-- poste de ferro com lanterna: base, haste, anel dourado, lanterna que brilha e chapéu com remate
local function streetLamp(m: Instance, x: number, z: number)
	B.cyl(m, 1, 0.8, x, 0.3, z, IRON, M.Metal)
	B.cyl(m, 0.36, 5.4, x, 1.1, z, IRON, M.Metal)
	B.cyl(m, 0.62, 0.28, x, 3.4, z, GOLD, M.Metal).CastShadow = false
	B.cyl(m, 1.05, 0.2, x, 6.3, z, IRON, M.Metal).CastShadow = false
	local glass = B.box(m, 0.85, 1.05, 0.85, x, 6.5, z, "#ffe2a0", M.Neon, math.rad(45))
	glass.CastShadow = false
	B.cyl(m, 1.25, 0.28, x, 7.55, z, IRON, M.Metal).CastShadow = false
	B.ball(m, 0.5, x, 8, z, GOLD, M.Metal).CastShadow = false
	local l = Instance.new("PointLight")
	l.Range = 14
	l.Brightness = 0.8
	l.Color = Color3.fromHex("#ffd98a")
	l.Shadows = false
	l.Parent = glass
end

-- banco de praça de madeira com pés de ferro (rot = para onde a pessoa sentada olha)
local function bench(m: Instance, x: number, z: number, rot: number)
	local cf = CFrame.new(x, 0.3, z) * CFrame.Angles(0, rot, 0)
	B.part(m, Vector3.new(2.8, 0.22, 0.85), cf * CFrame.new(0, 0.95, 0), "#9a6236", M.Wood).CastShadow = false
	B.part(m, Vector3.new(2.8, 0.7, 0.18), cf * CFrame.new(0, 1.55, 0.42) * CFrame.Angles(math.rad(-10), 0, 0), "#9a6236", M.Wood).CastShadow = false
	for _, sx in { -1.2, 1.2 } do
		B.part(m, Vector3.new(0.2, 1.1, 0.9), cf * CFrame.new(sx, 0.55, 0.05), IRON, M.Metal).CastShadow = false
	end
end

-- canteiro redondo: borda de pedra clara com friso, terra, arbusto no meio e flores em volta
local function planter(m: Instance, x: number, z: number, d: number)
	B.cyl(m, d, 0.9, x, 0.3, z, Castle.STONE_LT, M.Limestone)
	B.cyl(m, d + 0.3, 0.2, x, 1.1, z, Castle.STONE, M.Limestone).CastShadow = false
	B.cyl(m, d - 0.6, 0.2, x, 1.15, z, "#5a3f2a", M.Ground).CastShadow = false
	B.ball(m, d * 0.36, x, 1.35 + d * 0.12, z, "#4f8a35", M.Grass)
	local n = d >= 4 and 6 or 4
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2 + x
		local fl = B.ball(m, 0.85, x + math.cos(a) * d * 0.33, 1.5, z + math.sin(a) * d * 0.33, FLOWERS[(i + math.floor(z)) % #FLOWERS + 1], M.SmoothPlastic)
		fl.CastShadow = false
	end
end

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
	-- canteiros de flores com borda de pedra
	for _, f in { { 98, 98 }, { 70, 98 }, { 112, 40 }, { 40, 130 }, { 150, 150 }, { 160, 40 } } do
		planter(m, f[1], f[2], 5)
	end
end

-- calçadas de pedra ligando cada terreno à avenida mais perto, com meio-fio e duas sebes na entrada
-- (caminho que cruzaria outro terreno ou a praça do QG fica de fora)
local function lotPaths(m)
	local Data = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"))
	local C = 8
	local az, ax = Scene.AVE_Z, Scene.AVE_X
	local e = 3 + 0.8 + 1.4 -- meia rua + meio-fio + calçada
	local rects = { { x0 = 66, x1 = 102, z0 = 66, z1 = 102, id = "praca" } }
	for _, sl in Data.SLOTS do
		table.insert(rects, { x0 = sl.gx * C - 1, x1 = (sl.gx + sl.w) * C + 1, z0 = sl.gy * C - 1, z1 = (sl.gy + sl.d) * C + 1, id = sl.id })
	end
	local function crosses(id: string, x0: number, x1: number, z0: number, z1: number): boolean
		for _, r in rects do
			if r.id ~= id and x0 < r.x1 and x1 > r.x0 and z0 < r.z1 and z1 > r.z0 then
				return true
			end
		end
		return false
	end
	for _, sl in Data.SLOTS do
		if sl.id ~= "hq" then
			local cx, cz = (sl.gx + sl.w / 2) * C, (sl.gy + sl.d / 2) * C
			local hw, hd = sl.w * C / 2, sl.d * C / 2
			local dz = math.abs(cz - az) - hd - e
			local dx = math.abs(cx - ax) - hw - e
			local a: Vector3?, b: Vector3? = nil, nil
			if dz > 0.5 and (dx <= 0.5 or dz <= dx) then
				local sg = cz < az and 1 or -1
				a, b = Vector3.new(cx, 0, cz + sg * hd), Vector3.new(cx, 0, az - sg * e)
			elseif dx > 0.5 then
				local sg = cx < ax and 1 or -1
				a, b = Vector3.new(cx + sg * hw, 0, cz), Vector3.new(ax - sg * e, 0, cz)
			end
			if a and b and (b - a).Magnitude < 44 then
				local W = 2.6
				local mid = (a + b) / 2
				local alongX = math.abs(b.X - a.X) > 0.1
				local len = (b - a).Magnitude
				local sx, sz = if alongX then len else W, if alongX then W else len
				local x0, x1, z0, z1 = mid.X - sx / 2, mid.X + sx / 2, mid.Z - sz / 2, mid.Z + sz / 2
				if not crosses(sl.id, x0 + (alongX and 0.6 or 0), x1 - (alongX and 0.6 or 0), z0 + (alongX and 0 or 0.6), z1 - (alongX and 0 or 0.6)) then
					local p = B.part(m, Vector3.new(sx, 0.44, sz), CFrame.new(mid.X, 0.47, mid.Z), "#d9ccab", M.Pavement)
					p.CastShadow = false
					-- lajotas: juntas a cada 2 studs
					local n = math.floor(len / 2)
					for k = 1, n - 1 do
						local t = a + (b - a) * (k / n)
						local j = B.part(m, if alongX then Vector3.new(0.12, 0.46, W) else Vector3.new(W, 0.46, 0.12), CFrame.new(t.X, 0.47, t.Z), "#bfb08c", M.Pavement)
						j.CastShadow = false
					end
					for _, o in { -1, 1 } do
						local off = if alongX then Vector3.new(0, 0, o * (W / 2 + 0.2)) else Vector3.new(o * (W / 2 + 0.2), 0, 0)
						local edge = B.part(m, if alongX then Vector3.new(len, 0.6, 0.4) else Vector3.new(0.4, 0.6, len), CFrame.new(mid + off + Vector3.new(0, 0.5, 0)), Castle.STONE_LT, M.Limestone)
						edge.CastShadow = false
						-- sebes aparadas na entrada do terreno
						local hp = a + (b - a).Unit * 1.1 + off * 2.6
						B.box(m, 1.4, 1.1, 1.4, hp.X, 0.4, hp.Z, "#3f7a32", M.Grass)
						B.ball(m, 0.5, hp.X, 1.6, hp.Z, FLOWERS[(math.floor(cx + cz) + o) % #FLOWERS + 1], M.SmoothPlastic).CastShadow = false
					end
				end
			end
		end
	end
end

-- rua: asfalto, meio-fio de pedra clara, calçada (walk = largura; 0 sem calçada) e faixas
local function road(m, x, z, sx, sz, alongX, walk: number?)
	B.part(m, Vector3.new(sx, 0.3, sz), CFrame.new(x, 0.5, z), "#46464a", M.Asphalt)
	local wk = walk or 1.4
	-- meio-fio
	if alongX then
		for _, o in { -1, 1 } do
			B.part(m, Vector3.new(sx, 0.5, 0.8), CFrame.new(x, 0.55, z + o * (sz / 2 + 0.4)), Castle.STONE_LT, M.Limestone)
			if wk > 0 then
				local w = B.part(m, Vector3.new(sx, 0.4, wk), CFrame.new(x, 0.5, z + o * (sz / 2 + 0.8 + wk / 2)), "#cdbf9e", M.Pavement)
				w.CastShadow = false
			end
		end
		for i = 0, math.floor(sx / 8) - 1 do
			local p = B.part(m, Vector3.new(3.2, 0.32, 0.35), CFrame.new(x - sx / 2 + 4 + i * 8, 0.52, z), "#e8e4d4", M.SmoothPlastic)
			p.CastShadow = false
		end
	else
		for _, o in { -1, 1 } do
			B.part(m, Vector3.new(0.8, 0.5, sz), CFrame.new(x + o * (sx / 2 + 0.4), 0.55, z), Castle.STONE_LT, M.Limestone)
			if wk > 0 then
				local w = B.part(m, Vector3.new(wk, 0.4, sz), CFrame.new(x + o * (sx / 2 + 0.8 + wk / 2), 0.5, z), "#cdbf9e", M.Pavement)
				w.CastShadow = false
			end
		end
		for i = 0, math.floor(sz / 8) - 1 do
			local p = B.part(m, Vector3.new(0.35, 0.32, 3.2), CFrame.new(x, 0.52, z - sz / 2 + 4 + i * 8), "#e8e4d4", M.SmoothPlastic)
			p.CastShadow = false
		end
	end
end

local function roads(m)
	local w = 6
	local az, ax = Scene.AVE_Z, Scene.AVE_X
	-- leste-oeste, atravessa o portão e segue pelo campo
	road(m, (LO + 340) / 2, az, 340 - LO, w, true, 0)
	-- norte-sul (interrompe no cruzamento para não sobrepor as faixas)
	road(m, ax, (LO + az - w / 2) / 2, w, az - w / 2 - LO, false, 0)
	road(m, ax, (az + w / 2 + HI) / 2, w, HI - az - w / 2, false, 0)
	-- calçadas dentro da muralha (param no cruzamento e na praça do QG)
	local function walk(x0: number, x1: number, z0: number, z1: number, y: number)
		local p = B.part(m, Vector3.new(x1 - x0, 0.4, z1 - z0), CFrame.new((x0 + x1) / 2, y, (z0 + z1) / 2), "#cdbf9e", M.Pavement)
		p.CastShadow = false
	end
	local e = w / 2 + 0.8 -- borda de fora do meio-fio
	for _, sp in { { 2, ax - e }, { ax + e, 174 } } do
		walk(sp[1], sp[2], az - e - 1.4, az - e, 0.5)
	end
	for _, sp in { { 2, 66 }, { ax + e, 174 } } do
		walk(sp[1], sp[2], az + e, az + e + 1.4, 0.5)
	end
	for _, sp in { { 2, az - e - 1.4 }, { 102, 174 } } do
		walk(ax - e - 1.4, ax - e, sp[1], sp[2], 0.52)
	end
	for _, sp in { { 2, az - e - 1.4 }, { az + e + 1.4, 174 } } do
		walk(ax + e, ax + e + 1.4, sp[1], sp[2], 0.52)
	end
	-- praça do QG: piso claro, faixa dourada embutida e borda de pedra com cornija
	local c = Vector3.new(84, 0, 84)
	B.part(m, Vector3.new(34, 0.5, 34), CFrame.new(c.X, 0.45, c.Z), "#d6c9a8", M.Pavement)
	for _, s in { { 0, -15.6, 31.6, 0.35 }, { 0, 15.6, 31.6, 0.35 }, { -15.6, 0, 0.35, 31.6 }, { 15.6, 0, 0.35, 31.6 } } do
		local g = B.part(m, Vector3.new(s[3], 0.52, s[4]), CFrame.new(c.X + s[1], 0.46, c.Z + s[2]), GOLD, M.Metal)
		g.CastShadow = false
	end
	for _, s in { { 0, -17.4, 35, 0.8 }, { 0, 17.4, 35, 0.8 }, { -17.4, 0, 0.8, 35 }, { 17.4, 0, 0.8, 35 } } do
		B.part(m, Vector3.new(s[3], 0.8, s[4]), CFrame.new(c.X + s[1], 0.6, c.Z + s[2]), Castle.STONE, M.Limestone)
		local cap = B.part(m, Vector3.new(s[3] + 0.2, 0.18, s[4] + 0.2), CFrame.new(c.X + s[1], 1.06, c.Z + s[2]), Castle.STONE_LT, M.Limestone)
		cap.CastShadow = false
	end
	-- postes nos cantos livres (no canto noroeste fica a estátua do comandante)
	for _, q in { { 1, 1 }, { 1, -1 }, { -1, 1 } } do
		streetLamp(m, c.X + q[1] * 16.2, c.Z + q[2] * 16.2)
	end
	-- caminho da praça até as avenidas (faixas de pedestre)
	B.part(m, Vector3.new(6, 0.48, 12), CFrame.new(84, 0.44, 70 - 6), "#cdbf9e", M.Pavement)
	for k = -2, 2 do
		local z = B.part(m, Vector3.new(0.75, 0.5, 5.2), CFrame.new(84 + k * 1.2, 0.46, az), "#f4f1e8", M.SmoothPlastic)
		z.CastShadow = false
	end
	B.part(m, Vector3.new(4, 0.48, 6), CFrame.new(99, 0.44, 84), "#cdbf9e", M.Pavement)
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
			streetLamp(m, x, Scene.AVE_Z - 4.5)
		end
	end
	for z = 10, 170, 24 do
		if math.abs(z - Scene.AVE_Z) > 8 then
			streetLamp(m, Scene.AVE_X + 4.5, z)
		end
	end
	-- bancos nas calçadas, olhando para a avenida
	for _, x in { 20, 44, 140, 164 } do
		bench(m, x, Scene.AVE_Z - 4.5, math.pi)
	end
	for _, x in { 20, 44, 128, 152 } do
		bench(m, x, Scene.AVE_Z + 4.5, 0)
	end
	for _, z in { 22, 93, 124, 160 } do
		bench(m, Scene.AVE_X + 4.5, z, math.pi / 2)
	end
	-- depósito de combustível (nordeste)
	-- tanques creme com faixa vermelha, tampa clara, válvula dourada e escadinha
	for i = 0, 2 do
		local x = 150 + i * 8
		B.cyl(m, 7, 0.6, x, 0.3, 14, Castle.STONE_DK, M.Cobblestone)
		B.cyl(m, 6.5, 6, x, 0.6, 14, "#ece6d4", M.SmoothPlastic)
		B.cyl(m, 6.62, 1, x, 3.2, 14, "#c8322b", M.SmoothPlastic).CastShadow = false
		B.cyl(m, 6.8, 0.5, x, 6.6, 14, "#d9d2bd", M.SmoothPlastic)
		B.cyl(m, 3.6, 0.4, x, 7.1, 14, "#ece6d4", M.SmoothPlastic).CastShadow = false
		B.ball(m, 0.8, x, 7.6, 14, GOLD, M.Metal).CastShadow = false
		B.box(m, 0.3, 6.5, 0.6, x + 3.3, 0.6, 14, IRON, M.Metal).CastShadow = false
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
	-- borda de pedra, piso escuro, anel amarelo, H branco, luzes verdes em volta e biruta balançando
	local hx, hz = 78, 158
	B.cyl(m, 19.2, 0.5, hx, 0.3, hz, Castle.STONE_LT, M.Limestone)
	B.cyl(m, 19.4, 0.12, hx, 0.62, hz, GOLD, M.Metal).CastShadow = false
	B.cyl(m, 17.4, 0.6, hx, 0.3, hz, "#4b5058", M.Concrete)
	B.cyl(m, 15, 0.04, hx, 0.9, hz, "#f2c94c", M.SmoothPlastic).CastShadow = false
	B.cyl(m, 13.8, 0.05, hx, 0.9, hz, "#4b5058", M.Concrete).CastShadow = false
	for _, s in { { -2.2, 0, 0.9, 7 }, { 2.2, 0, 0.9, 7 }, { 0, 0, 4.4, 0.9 } } do
		local p = B.part(m, Vector3.new(s[3], 0.08, s[4]), CFrame.new(hx + s[1], 0.92, hz + s[2]), "#f2efe6", M.SmoothPlastic)
		p.CastShadow = false
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + math.pi / 8
		local lt = B.ball(m, 0.55, hx + math.cos(a) * 9.1, 0.95, hz + math.sin(a) * 9.1, "#6dff8a", M.Neon)
		lt.CastShadow = false
	end
	local wx, wz = hx + 11.5, hz - 6
	B.cyl(m, 0.9, 0.5, wx, 0.3, wz, Castle.STONE_DK, M.Cobblestone)
	B.cyl(m, 0.25, 6.2, wx, 0.8, wz, IRON, M.Metal)
	B.ball(m, 0.45, wx, 7.1, wz, GOLD, M.Metal).CastShadow = false
	local piv = CFrame.new(wx, 6.7, wz)
	for k, col in { "#ff7a2a", "#f4f1e8", "#ff7a2a" } do
		local d = 0.95 - (k - 1) * 0.2
		local sock = B.part(m, Vector3.new(0.95, d, d), piv * CFrame.Angles(0, math.rad(-140), 0) * CFrame.new(0.5 + (k - 1) * 0.92, -0.1 * k, 0), col, M.Fabric, Enum.PartType.Cylinder)
		sock.CastShadow = false
		Anim.sway(sock, piv, 0.35, 0.8, k * 0.3)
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
		-- o terreno da estação (i = 2) fica livre
		if i ~= 2 then
			B.part(m, Vector3.new(46, 0.3, 24), CFrame.new(10 + i * 50, 0.12, 215), cols[(i + 2) % #cols + 1], M.Grass)
		end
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
		local hx = 88 + math.cos(a) * d
		local nearRally = (Vector3.new(hx, 0, hz) - Vector3.new(352, 0, 126)).Magnitude < s * 0.5 + 62
		if math.abs(hz - (Scene.RAIL_Z[1] + Scene.RAIL_Z[2]) / 2) > s * 0.45 + 8 and not nearRally then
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
		local onStation = x > 84 and x < 136 and z > 184 and z < 224
		local onMaze = math.abs(x - 8) < 30 and math.abs(z + 40) < 26
		local onTruce = math.abs(x - 160) < 32 and math.abs(z + 46) < 24 -- Campo da Trégua (Natal)
		local onRally = math.abs(x - 352) < 38 and z > 66 and z < 186 -- Autódromo do Rali
		local onGarden = math.abs(x + 40) < 17 and math.abs(z - 58) < 27 -- Horta da Vitória
		local onMemo = math.abs(x + 40) < 15 and math.abs(z - 12) < 15 -- Tenda dos Oficiais (Memória)
		local onLab = math.abs(x - 44) < 18 and math.abs(z - 216) < 14 -- Laboratório de Inventos
		local onMerge = math.abs(x - 170) < 20 and math.abs(z - 214) < 15 -- Fábrica da Linha de Montagem
		local onBingo = math.abs(x - 6) < 18 and math.abs(z - 214) < 15 -- Salão do Bingo
		local onVault = math.abs(x - 210) < 18 and math.abs(z - 214) < 14 -- Banco do Reino (Cofre)
		local onGlide = math.abs(x + 40) < 16 and math.abs(z - 154) < 26 -- Campo de Aeromodelos
		local onWar = math.abs(x + 70) < 15 and math.abs(z - 58) < 24 -- Torre do Cartógrafo e Mesa de Guerra
		local onDerby = math.abs(x + 55) < 29 and math.abs(z - 106) < 25 -- Hipódromo
		local onNavy = math.abs(x + 55) < 26 and math.abs(z + 44) < 26 -- Tanque do Almirantado
		local onHill = math.abs(x + 64) < 14 and math.abs(z - 14) < 24 -- Colina das Bandeiras
		local onHerald = math.abs(x + 64) < 14 and math.abs(z - 216) < 13 -- Salão dos Brasões
		local onPipe = math.abs(x + 31) < 18 and math.abs(z - 216) < 13 -- Refinaria do Oleoduto
		local onCrates = math.abs(x + 68) < 11 and math.abs(z - 154) < 21 -- Pátio do Depósito
		local onTree = math.abs(x - 73) < 11 and math.abs(z - 216) < 12 -- Árvore de Natal
		local onReversi = math.abs(x - 248) < 17 and math.abs(z - 214) < 14 -- Clube do Cerco
		local onMosaic = math.abs(x - 290) < 17 and math.abs(z - 214) < 14 -- Posto de Reconhecimento
		local onJam = math.abs(x - 332) < 17 and math.abs(z - 214) < 14 -- Pátio de Manobras
		local onDamas = math.abs(x - 374) < 17 and math.abs(z - 214) < 14 -- Praça das Damas
		local onSnow = math.abs(x - 60) < 13 and math.abs(z - 246) < 11 -- Boneco de Neve Gigante
		local onAdvent = math.abs(x - 6) < 13 and math.abs(z - 248) < 11 -- Casa do Advento
		local onSnowFort = math.abs(x - 112) < 18 and math.abs(z - 252) < 13 -- Guerra de Bolas de Neve
		local onHeroHall = math.abs(x - 182) < 26 and math.abs(z - 256) < 18 -- Salão dos Heróis
		local onCircuit = math.abs(x - 416) < 17 and math.abs(z - 214) < 14 -- Arena do Circuito
		if not onGarden and not onMemo and not onLab and not onMerge and not onBingo and not onVault and not onGlide and not onDerby and not onWar and not onNavy and not onHill and not onHerald and not onPipe and not onCrates and not onTree and not onReversi and not onMosaic and not onJam and not onDamas and not onCircuit and not onSnow and not onAdvent and not onSnowFort and not onHeroHall and not onRoad and not inLake and not onRail and not onArena and not onMuseum and not onSpace and not onHarbor and not onStation and not onMaze and not onTruce and not onRally then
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
			B.cylH(c, 1.1, 0.3, CFrame.new(x, 0.55, zz), "#a8322b", M.Metal).CastShadow = false
			B.cylH(c, 0.45, 0.34, CFrame.new(x, 0.55, zz), GOLD, M.Metal).CastShadow = false
		end
	end
	c.Parent = m
	return c
end
-- teto arredondado (meio cilindro deitado ao longo do vagão) com beiral
-- (w = largura do corpo, len = comprimento do corpo, y = topo do corpo)
local function roundRoof(c: Model, w: number, len: number, y: number, col: string)
	local d = w - 0.02
	B.part(c, Vector3.new(len - 0.1, d, d), CFrame.new(0, y - d * 0.35, 0) * CFrame.Angles(0, math.pi / 2, 0), col, M.Metal, Enum.PartType.Cylinder).CastShadow = false
	B.box(c, w + 0.25, 0.2, len + 0.3, 0, y - 0.1, 0, col, M.Metal).CastShadow = false
end
local function train(m)
	local cars = {}
	-- locomotiva verde com frisos dourados, rodas vermelhas, cabine vinho e chaminé de boca larga (frente para -Z)
	local loco = car(m, 10)
	loco.Name = "Locomotiva"
	local GREEN = "#2f6b45"
	local boilerCf = CFrame.new(0, 2.5, -1.4) * CFrame.Angles(0, math.pi / 2, 0)
	B.cylH(loco, 2.3, 6.4, boilerCf, GREEN, M.SmoothPlastic)
	B.cylH(loco, 2.42, 0.6, CFrame.new(0, 2.5, -4.5) * CFrame.Angles(0, math.pi / 2, 0), "#22262a", M.Metal)
	local face = B.cylH(loco, 1.6, 0.12, CFrame.new(0, 2.5, -4.84) * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Metal)
	face.CastShadow = false
	for _, zz in { -3, -0.6, 1.4 } do
		B.cylH(loco, 2.38, 0.2, CFrame.new(0, 2.5, zz) * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Metal).CastShadow = false
	end
	B.cyl(loco, 0.85, 1.3, 0, 3.4, -3.7, "#22262a", M.Metal)
	B.cyl(loco, 1.35, 0.5, 0, 4.6, -3.7, "#22262a", M.Metal).CastShadow = false
	B.cyl(loco, 1.45, 0.14, 0, 5.05, -3.7, GOLD, M.Metal).CastShadow = false
	B.ball(loco, 1.05, 0, 3.75, -1, GOLD, M.Metal).CastShadow = false
	B.ball(loco, 0.7, 0, 3.7, 0.7, GOLD, M.Metal).CastShadow = false
	-- cabine com janelas acesas e teto curvo
	B.box(loco, 2.7, 2.6, 2.8, 0, 1.2, 2.9, "#8a2a2a", M.SmoothPlastic)
	B.box(loco, 2.74, 0.2, 2.84, 0, 2.2, 2.9, GOLD, M.Metal).CastShadow = false
	local win = B.box(loco, 2.76, 0.8, 1.3, 0, 2.6, 2.9, Castle.GLASS, M.Glass)
	win.CastShadow = false
	B.lit(win)
	roundRoof(loco, 2.7, 2.8, 3.8, "#22262a")
	-- rodas motrizes grandes com cubo dourado e biela
	for _, zz in { -2.6, -0.8, 1 } do
		for _, x in { -1.3, 1.3 } do
			B.cylH(loco, 1.6, 0.25, CFrame.new(x, 0.85, zz), "#a8322b", M.Metal).CastShadow = false
			B.cylH(loco, 0.6, 0.3, CFrame.new(x, 0.85, zz), GOLD, M.Metal).CastShadow = false
		end
	end
	for _, x in { -1.48, 1.48 } do
		B.box(loco, 0.12, 0.22, 3.8, x, 0.75, -0.8, "#c9c6bb", M.Metal).CastShadow = false
	end
	-- limpa-trilhos vermelho e farol
	B.part(loco, Vector3.new(2.6, 0.9, 0.9), CFrame.new(0, 0.75, -5.1) * CFrame.Angles(math.rad(35), 0, 0), "#a8322b", M.Metal)
	local lamp = B.ball(loco, 0.6, 0, 3.4, -4.7, "#fff6c8", M.Neon)
	lamp.CastShadow = false
	B.lit(lamp)
	local stack = B.part(loco, Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 5.4, -3.7), "#1a1a1a", M.Metal)
	stack.Transparency = 1
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(235, 235, 230)
	smoke.Opacity = 0.2
	smoke.RiseVelocity = 3
	smoke.Size = 1.4
	smoke.Parent = stack
	table.insert(cars, { loco, 10 })
	-- tênder verde com friso dourado e carvão
	local tender = car(m, 5)
	B.box(tender, 2.6, 1.8, 4.6, 0, 1.15, 0, GREEN, M.SmoothPlastic)
	B.box(tender, 2.64, 0.2, 4.64, 0, 2.5, 0, GOLD, M.Metal).CastShadow = false
	B.box(tender, 2.2, 0.5, 3.8, 0, 2.9, 0, "#1c1c1c", M.Slate)
	table.insert(cars, { tender, 5 })
	-- carro de passageiros creme e verde com janelas que acendem
	local coach = car(m, 9)
	B.box(coach, 2.7, 1.2, 8.6, 0, 1.15, 0, GREEN, M.SmoothPlastic)
	B.box(coach, 2.7, 1.4, 8.6, 0, 2.35, 0, "#f1e5c8", M.SmoothPlastic)
	B.box(coach, 2.74, 0.16, 8.64, 0, 2.3, 0, GOLD, M.Metal).CastShadow = false
	local cw = B.box(coach, 2.76, 0.8, 7.2, 0, 2.6, 0, Castle.GLASS, M.Glass)
	cw.CastShadow = false
	B.lit(cw)
	roundRoof(coach, 2.7, 8.6, 3.75, "#8a2a2a")
	table.insert(cars, { coach, 9 })
	-- prancha com um tanque
	local flat = car(m, 8)
	B.tank(flat, CFrame.new(0, 1.15, 0) * CFrame.Angles(0, math.pi / 2, 0), "#56603e", 0.75)
	table.insert(cars, { flat, 8 })
	-- vagões de carga com teto curvo (vermelho e azul) e porta de correr
	for _, col in { "#a8322b", "#2f62b8" } do
		local bx = car(m, 8)
		B.box(bx, 2.7, 2.5, 7.6, 0, 1.15, 0, col, M.WoodPlanks)
		roundRoof(bx, 2.7, 7.6, 3.65, "#f1e5c8")
		B.box(bx, 2.76, 1.7, 2, 0, 1.45, 0, "#f1e5c8", M.Wood).CastShadow = false
		B.box(bx, 2.8, 0.14, 2.1, 0, 3.2, 0, GOLD, M.Metal).CastShadow = false
		table.insert(cars, { bx, 8 })
	end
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

-- Estação da cidade ao sul dos trilhos: plataforma com faixa amarela, cobertura em colunas de ferro,
-- prédio de pedra clara com telhado azul e torre do relógio, bancos, postes e floreiras
Scene.STATION = Vector3.new(110, 0, 207)
local function station(m)
	local c = Scene.STATION
	local pz = Scene.RAIL_Z[2] + 4.6 -- meio da plataforma
	local L = 38
	B.part(m, Vector3.new(L, 1.3, 4.4), CFrame.new(c.X, 0.65, pz), Castle.STONE, M.Limestone)
	B.part(m, Vector3.new(L + 0.2, 0.2, 4.6), CFrame.new(c.X, 1.35, pz), Castle.STONE_LT, M.Limestone).CastShadow = false
	local edge = B.part(m, Vector3.new(L, 0.06, 0.4), CFrame.new(c.X, 1.47, pz - 1.8), "#f2c94c", M.SmoothPlastic)
	edge.CastShadow = false
	-- cobertura: colunas de ferro com capitel dourado e telhado inclinado listrado
	for i = 0, 4 do
		local x = c.X - 16 + i * 8
		B.cyl(m, 0.45, 4.6, x, 1.45, pz + 0.8, IRON, M.Metal)
		B.cyl(m, 0.8, 0.25, x, 5.8, pz + 0.8, GOLD, M.Metal).CastShadow = false
	end
	local roof = B.part(m, Vector3.new(L - 2, 0.35, 5), CFrame.new(c.X, 6.4, pz) * CFrame.Angles(math.rad(8), 0, 0), "#2f62b8", M.Slate)
	roof.CastShadow = true
	for i = 0, 11 do
		local st = B.part(m, Vector3.new((L - 2) / 12, 0.7, 0.16), CFrame.new(c.X - (L - 2) / 2 + (i + 0.5) * (L - 2) / 12, 5.75, pz - 2.45), i % 2 == 0 and "#c8322b" or "#f2efe6", M.Fabric)
		st.CastShadow = false
	end
	-- bancos e postes na plataforma
	B.setLift(1.15)
	for _, x in { -12, 4 } do
		bench(m, c.X + x, pz + 0.9, 0)
	end
	for _, x in { -18, 18 } do
		streetLamp(m, c.X + x, pz)
	end
	B.setLift(0)
	-- prédio da estação: corpo de pedra, telhado azul, portas e janelas em arco, torre do relógio
	local bz = c.Z + 2.5
	local top = Castle.body(m, 16, 6, 6, c.X, 0, bz, 21, 2)
	B.roof(m, 17, 7, c.X, top - 0.1, bz, 3, Castle.STONE_LT, Castle.ROOF, 0, M.Slate, GOLD)
	for _, face in { -1, 1 } do
		local fz = bz + face * 3.02
		local rot = face < 0 and math.pi or 0
		Castle.gate(m, CFrame.new(c.X, 0, fz) * CFrame.Angles(0, rot, 0), 2.4, 2.4, false, 5)
		for _, wx in { -5, 5 } do
			Castle.window(m, CFrame.new(c.X + wx, 3, fz + face * 0.02) * CFrame.Angles(0, rot, 0), 1.3, 1.8)
		end
	end
	-- torre do relógio no meio, com mostrador dos dois lados e cone azul
	local tTop = Castle.body(m, 3.6, 5, 3.6, c.X, top + 1.6, bz, 22, 0)
	for _, face in { -1, 1 } do
		local cf = CFrame.new(c.X, top + 4.4, bz + face * 1.82) * CFrame.Angles(0, face < 0 and math.pi or 0, 0)
		B.part(m, Vector3.new(0.12, 2.5, 2.5), cf * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Metal, Enum.PartType.Cylinder).CastShadow = false
		local dial = B.part(m, Vector3.new(0.14, 2.1, 2.1), cf * CFrame.new(0, 0, 0.03) * CFrame.Angles(0, math.pi / 2, 0), "#f6f1dc", M.SmoothPlastic, Enum.PartType.Cylinder)
		dial.CastShadow = false
		B.lit(dial)
		local hand = B.part(m, Vector3.new(0.12, 0.85, 0.06), cf * CFrame.new(0, 0.35, 0.12), "#1f1d1a", M.Metal)
		hand.CastShadow = false
		local piv = cf * CFrame.new(0, 0, 0.12)
		Anim.add(hand, function(t: number)
			return piv * CFrame.Angles(0, 0, -t * 0.3) * CFrame.new(0, 0.35, 0)
		end)
	end
	Castle.roofCone(m, 2.6, 3.4, c.X, tTop, bz, Castle.ROOF, 4)
	-- calçada da frente com floreiras
	B.part(m, Vector3.new(22, 0.4, 4), CFrame.new(c.X, 0.3, bz + 5), "#d6c9a8", M.Pavement)
	for _, x in { -9, 9 } do
		planter(m, c.X + x, bz + 5, 3)
	end
end
local function railway(m)
	for _, z in Scene.RAIL_Z do
		track(m, z)
	end
	train(m)
	station(m)
end

-- estádio da Arena de Guerra, fora da muralha a leste (toque abre a Arena): coliseu de pedra clara com
-- arcos e friso dourado, duas arquibancadas com a torcida, cobertura listrada no lado oeste, telão,
-- refletores, bandeirolas no alto e o portão entre duas torres de cone azul (de frente para a avenida)
Scene.ARENA = Vector3.new(246, 0, 128)
local FANS = { "#e9b949", "#f2efe6", "#c8322b", "#2f62b8", "#56a04a", "#e07b39", "#7a3b5a", "#5fb8d9" }
local PENNANT = { "#c8322b", "#e9b949", "#2f62b8", "#f2efe6" }
local function stadium(root: Instance)
	local m = Instance.new("Model")
	m.Name = "Arena"
	m:SetAttribute("Tap", "arena")
	local c = Scene.ARENA
	local RX, RZ = 30, 20 -- raios do campo (elipse)
	local V3 = Vector3.new
	local ST, ST_DK, ST_LT = Castle.STONE, Castle.STONE_DK, Castle.STONE_LT
	-- acesso a partir da avenida
	road(m, c.X, (Scene.AVE_Z + 3 + c.Z - RZ - 32) / 2, 6, c.Z - RZ - 32 - Scene.AVE_Z - 3, false)
	-- praça de entrada com canteiros e postes
	B.part(m, V3(34, 0.5, 12), CFrame.new(c.X, 0.45, c.Z - RZ - 26), "#d6c9a8", M.Pavement)
	for _, x in { -13, 13 } do
		planter(m, c.X + x, c.Z - RZ - 27, 4)
		streetLamp(m, c.X + x * 0.62, c.Z - RZ - 30)
	end
	-- campo: gramado com faixas, pista de terra em volta e linhas brancas
	B.part(m, V3(RX * 2 + 12, 0.4, RZ * 2 + 12), CFrame.new(c.X, 0.2, c.Z), "#b5683d", M.Ground)
	B.part(m, V3(0.5, RX * 2 - 2, RZ * 2 - 2), CFrame.new(c.X, 0.5, c.Z) * CFrame.Angles(0, 0, math.pi / 2), "#5e9a3a", M.Grass, Enum.PartType.Cylinder)
	for i = -3, 3 do
		local p = B.part(m, V3(4.2, 0.52, RZ * 1.4), CFrame.new(c.X + i * 8.4, 0.5, c.Z), i % 2 == 0 and "#6fa944" or "#5e9a3a", M.Grass)
		p.CastShadow = false
	end
	for _, z in { -1, 1 } do
		local p = B.part(m, V3(RX * 1.5, 0.56, 0.4), CFrame.new(c.X, 0.52, c.Z + z * RZ * 0.7), "#f2efe6", M.SmoothPlastic)
		p.CastShadow = false
	end
	local ml = B.part(m, V3(0.4, 0.56, RZ * 1.4), CFrame.new(c.X, 0.52, c.Z), "#f2efe6", M.SmoothPlastic)
	ml.CastShadow = false
	local cc = B.part(m, V3(0.1, 9, 9), CFrame.new(c.X, 0.55, c.Z) * CFrame.Angles(0, 0, math.pi / 2), "#f2efe6", M.SmoothPlastic, Enum.PartType.Cylinder)
	cc.CastShadow = false
	local ci = B.part(m, V3(0.12, 8.2, 8.2), CFrame.new(c.X, 0.56, c.Z) * CFrame.Angles(0, 0, math.pi / 2), "#6fa944", M.Grass, Enum.PartType.Cylinder)
	ci.CastShadow = false

	-- ponto da elipse afastado k studs da borda do campo
	local function at(a: number, k: number): Vector3
		return V3(c.X + math.cos(a) * (RX + k), 0, c.Z + math.sin(a) * (RZ + k))
	end
	-- gomo do anel entre k0 e k1: CFrame no meio (no chão, +Z para fora), largura (corda de fora) e profundidade
	local function seg(a0: number, a1: number, k0: number, k1: number): (CFrame, number, number)
		local mo = (at(a0, k1) + at(a1, k1)) / 2
		local mi = (at(a0, k0) + at(a1, k0)) / 2
		local mid = (mo + mi) / 2
		return CFrame.lookAt(mid, mid - (mo - mi).Unit), (at(a1, k1) - at(a0, k1)).Magnitude + 0.5, (mo - mi).Magnitude
	end
	-- arquibancada inclinada (cunha subindo para fora) com duas fileiras de torcida na rampa; a torcida
	-- faz "ola": um pulo que corre em volta do estádio
	local function tier(a0: number, a1: number, k0: number, k1: number, y0: number, h: number, seat: string, fan: number)
		local am = (a0 + a1) / 2
		local cf, w, d = seg(a0, a1, k0, k1)
		local wc = cf * CFrame.new(0, y0 + h / 2, 0)
		B.wedge(m, V3(w, h, d), wc, seat, M.SmoothPlastic)
		local th = math.atan2(h, d)
		local L = math.sqrt(h * h + d * d)
		for r, off in { -0.2, 0.2 } do
			local f = B.part(m, V3(w - 0.4, 0.6, L * 0.2), wc * CFrame.Angles(-th, 0, 0) * CFrame.new(0, 0.25, L * off), FANS[(fan + r * 3) % #FANS + 1], M.Fabric)
			f.CastShadow = false
			local base = f.CFrame
			local ph = am + r * 0.15
			Anim.add(f, function(t: number)
				local u = math.sin(ph - t * 1.3)
				return if u > 0.8 then base + Vector3.new(0, (u - 0.8) * 3, 0) else base
			end)
		end
	end

	local N = 24
	local GATE0, GATE1 = 17, 18 -- gomos abertos para o portão (lado da avenida, -Z)
	for i = 0, N - 1 do
		if i == GATE0 or i == GATE1 then
			continue
		end
		local a0, a1 = i / N * math.pi * 2, (i + 1) / N * math.pi * 2
		local am = (a0 + a1) / 2
		-- mureta do campo com faixas da torcida
		local cf, w, d = seg(a0, a1, 5, 6)
		B.part(m, V3(w, 1.8, d), cf * CFrame.new(0, 0.9, 0), ST_LT, M.Limestone)
		if i % 2 == 0 then
			local b = B.part(m, V3(w * 0.7, 0.9, 0.12), cf * CFrame.new(0, 1.05, -d / 2 - 0.07), PENNANT[(i // 2) % #PENNANT + 1], M.Fabric)
			b.CastShadow = false
		end
		-- anel de baixo (cadeiras azuis), corredor e anel de cima (cadeiras vermelhas)
		tier(a0, a1, 6, 11.5, 1.8, 3.7, "#2f62b8", i * 3)
		cf, w, d = seg(a0, a1, 11.5, 13)
		B.part(m, V3(w, 5.5, d), cf * CFrame.new(0, 2.75, 0), ST, M.Limestone)
		local rail = B.part(m, V3(w, 0.25, 0.2), cf * CFrame.new(0, 5.6, -d / 2 + 0.1), Castle.GOLD, M.Metal)
		rail.CastShadow = false
		tier(a0, a1, 13, 18.5, 5.5, 5.5, "#c8322b", i * 5 + 2)
		-- fachada de pedra: arcos embaixo, janelas acesas em cima, friso dourado e cornija clara
		cf, w, d = seg(a0, a1, 18.5, 20.5)
		B.part(m, V3(w, 14, d), cf * CFrame.new(0, 7, 0), ST, M.Limestone)
		B.part(m, V3(w + 0.1, 1.2, d + 0.6), cf * CFrame.new(0, 0.6, 0.3), ST_DK, M.Cobblestone)
		local face = cf * CFrame.new(0, 0, d / 2)
		local aw = w * 0.42
		local hole = B.part(m, V3(aw, 3.8, 0.3), face * CFrame.new(0, 1.2 + 1.9, 0.02), "#3a2e24", M.SmoothPlastic)
		hole.CastShadow = false
		local arc = B.part(m, V3(0.3, aw, aw), face * CFrame.new(0, 5, 0.02) * CFrame.Angles(0, math.pi / 2, 0), "#3a2e24", M.SmoothPlastic, Enum.PartType.Cylinder)
		arc.CastShadow = false
		local key = B.part(m, V3(0.7, 0.8, 0.4), face * CFrame.new(0, 5 + aw / 2 + 0.2, 0.05), Castle.GOLD, M.Metal)
		key.CastShadow = false
		local win = B.part(m, V3(aw * 0.7, 2.2, 0.3), face * CFrame.new(0, 9, 0.02), Castle.GLASS, M.Glass)
		win.CastShadow = false
		B.lit(win)
		local fr = B.part(m, V3(w + 0.1, 0.35, 0.2), face * CFrame.new(0, 12.2, 0.06), Castle.GOLD, M.Metal)
		fr.CastShadow = false
		B.part(m, V3(w + 0.2, 0.6, d + 0.8), cf * CFrame.new(0, 14.3, 0.1), ST_LT, M.Limestone)
		-- bandeirolas no alto da fachada
		if i % 2 == 1 then
			local p = at(am, 19.5)
			B.flag(m, p.X, 14.6, p.Z, 5, PENNANT[(i // 2) % #PENNANT + 1])
		end
		-- cobertura listrada (lado oeste, de frente para a câmera do jogo) em colunas sobre a fachada
		if math.cos(am) < -0.3 then
			cf, w, d = seg(a0, a1, 10, 21)
			local roof = B.part(m, V3(w, 0.4, d), cf * CFrame.new(0, 18.2, 0) * CFrame.Angles(math.rad(-6), 0, 0), "#f2efe6", M.Fabric)
			roof.CastShadow = true
			local val = B.part(m, V3(w, 1.1, 0.2), cf * CFrame.new(0, 17.1, -d / 2 + 0.1), i % 2 == 0 and "#c8322b" or "#f2efe6", M.Fabric)
			val.CastShadow = false
			local pc = at(am, 20)
			B.cyl(m, 0.7, 3.8, pc.X, 14.6, pc.Z, ST_LT, M.Limestone).CastShadow = false
			B.ball(m, 0.8, pc.X, 18.6 + 0.6, pc.Z, Castle.GOLD, M.Metal).CastShadow = false
		end
	end
	-- paredes nas pontas da abertura do portão
	for _, ga in { GATE0, GATE1 + 1 } do
		local a = ga / N * math.pi * 2
		local p0, p1 = at(a, 5), at(a, 20.5)
		B.part(m, V3(1.4, 11, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1) * CFrame.new(0, 5.5, 0), ST, M.Limestone)
	end
	-- túnel da entrada: piso calçado até a pista
	local g0 = at(GATE0 / N * math.pi * 2, 20.5)
	local gz = g0.Z
	B.part(m, V3(2 * (c.X - g0.X) - 1, 0.46, c.Z - RZ - 4 - gz), CFrame.new(c.X, 0.42, (gz + c.Z - RZ - 4) / 2), "#cdbf9e", M.Pavement)
	-- portão: corpo de pedra entre duas torres de cone azul, arco aberto, placa dourada com o nome
	local half = c.X - g0.X + 1.5
	local btop = Castle.body(m, half * 2 - 6, 12, 4, c.X, 0, gz - 1, 3, 0)
	Castle.crenel(m, half * 2 - 6, 4, c.X, btop - 0.1, gz - 1, 2.2)
	Castle.gate(m, CFrame.new(c.X, 0, gz - 3.02) * CFrame.Angles(0, math.pi, 0), 7, 5.5, true, 7)
	local sign = B.box(m, 9, 1.8, 0.4, c.X, 9.2, gz - 3.25, Castle.GOLD, M.Neon)
	sign.CastShadow = false
	B.box(m, 9.8, 2.4, 0.3, c.X, 8.9, gz - 3.1, "#7a3b5a", M.SmoothPlastic).CastShadow = false
	for _, sx in { -1, 1 } do
		Castle.tower(m, c.X + sx * half, gz - 1, 0, 7, 15, { roof = Castle.ROOF, cone = 7, wins = 2, flag = 5, nat = true })
		B.banner(m, CFrame.new(c.X + sx * (half - 6.2), 11, gz - 3.05) * CFrame.Angles(0, math.pi, 0), 2.2, 4.4, "#7a3b5a", Castle.GOLD)
	end
	-- refletores nas quatro diagonais: torre de ferro, painel de lâmpadas e facho à noite
	for _, a in { math.rad(45), math.rad(135), math.rad(225), math.rad(315) } do
		local p = at(a, 25)
		local x, z = p.X, p.Z
		B.box(m, 3, 1.2, 3, x, 0, z, ST_DK, M.Cobblestone)
		B.cyl(m, 1.1, 26, x, 1.2, z, "#5d6570", M.SmoothPlastic)
		B.cyl(m, 1.8, 0.4, x, 13, z, Castle.GOLD, M.Metal).CastShadow = false
		local to = V3(c.X, 0.5, c.Z)
		local head = CFrame.lookAt(V3(x, 28, z), V3(to.X, 28, to.Z)) * CFrame.Angles(math.rad(-25), 0, 0)
		B.part(m, V3(5, 2.8, 0.7), head, "#5d6570", M.SmoothPlastic)
		local lampP = B.part(m, V3(4.4, 2.2, 0.2), head * CFrame.new(0, 0, -0.4), "#fff4cc", M.Neon)
		lampP.CastShadow = false
		for _, ox in { -0.75, 0.75 } do
			B.part(m, V3(0.15, 2.3, 0.12), head * CFrame.new(ox, 0, -0.52), "#4a515c", M.Metal).CastShadow = false
		end
		B.part(m, V3(5.4, 0.3, 1.3), head * CFrame.new(0, 1.5, -0.25), Castle.GOLD, M.Metal).CastShadow = false
		B.part(m, V3(5.2, 0.25, 0.3), head * CFrame.new(0, -1.45, 0.1), Castle.GOLD, M.Metal).CastShadow = false
		local beamLen = 34
		local from = V3(x, 27, z)
		local dir = (to - from).Unit
		local beam = B.part(m, V3(6, 6, beamLen), CFrame.lookAt(from + dir * beamLen / 2, to), "#fff4cc", M.Neon)
		beam.CastShadow = false
		B.nightOnly(beam, 0.88)
	end
	-- telão no alto da cobertura (oeste), virado para o campo e para a câmera; a tela troca de cor devagar
	local tx, tz = c.X - RX - 21.5, c.Z
	for _, oz in { -5.5, 5.5 } do
		B.box(m, 1.2, 22, 1.2, tx, 0, tz + oz, IRON, M.Metal)
	end
	B.part(m, V3(1.2, 10.4, 18.4), CFrame.new(tx, 25, tz), Castle.GOLD, M.Metal)
	B.part(m, V3(1.3, 9.4, 17.4), CFrame.new(tx + 0.1, 25, tz), "#1c2230", M.Metal)
	local scr = B.part(m, V3(0.2, 8.2, 16.2), CFrame.new(tx + 0.8, 25, tz), "#2e6f8f", M.Neon)
	scr.CastShadow = false
	-- emblema da Arena na tela: duas espadas cruzadas e o escudo
	for _, sg in { -1, 1 } do
		local sw = B.part(m, V3(0.1, 6.4, 0.5), CFrame.new(tx + 0.95, 25, tz) * CFrame.Angles(sg * math.rad(40), 0, 0), "#f2efe6", M.Neon)
		sw.CastShadow = false
	end
	local shield = B.part(m, V3(0.12, 3, 3), CFrame.new(tx + 1, 25, tz), Castle.GOLD, M.Neon, Enum.PartType.Cylinder)
	shield.CastShadow = false
	B.part(m, V3(1.4, 1.6, 6), CFrame.new(tx, 31, tz), Castle.GOLD, M.Metal)
	Castle.finial(m, tx, 31.8, tz, 1.4)
	local scrCf = scr.CFrame
	local cols = { Color3.fromHex("#2e6f8f"), Color3.fromHex("#7a3b5a"), Color3.fromHex("#2f62b8"), Color3.fromHex("#3f7a55") }
	Anim.add(scr, function(t: number)
		local k = (t / 3) % #cols
		local i0 = math.floor(k)
		scr.Color = cols[i0 + 1]:Lerp(cols[(i0 + 1) % #cols + 1], math.clamp((k - i0) * 4 - 3, 0, 1))
		return scrCf
	end)
	-- dois blindados em exibição no campo, um de frente para o outro
	B.tank(m, CFrame.new(c.X - 12, 0.6, c.Z), "#56603e", 1.6)
	B.tank(m, CFrame.new(c.X + 12, 0.6, c.Z) * CFrame.Angles(0, math.pi, 0), "#7a3b2e", 1.6)
	-- tribuna de honra no lado leste (pano vinho, friso e toldo dourados)
	local tb = at(0, 12.2)
	B.box(m, 2.8, 7.4, 12, tb.X, 0, tb.Z, "#7a3b5a", M.Fabric)
	B.box(m, 3, 0.3, 12.4, tb.X, 7.4, tb.Z, Castle.GOLD, M.Metal).CastShadow = false
	local aw = B.part(m, V3(4.4, 0.35, 13), CFrame.new(tb.X + 0.3, 10.8, tb.Z) * CFrame.Angles(0, 0, math.rad(12)), "#7a3b5a", M.Fabric)
	aw.CastShadow = true
	B.part(m, V3(0.3, 0.8, 13.2), CFrame.new(tb.X - 1.9, 10.25, tb.Z), Castle.GOLD, M.Metal).CastShadow = false
	for _, oz in { -5.8, 5.8 } do
		B.cyl(m, 0.45, 3.2, tb.X - 1.2, 7.4, tb.Z + oz, ST_LT, M.Marble).CastShadow = false
	end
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
	streetLamp(m, c.X - 6, front + 13)
	streetLamp(m, c.X + 6, front + 13)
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
		B.part(w, Vector3.new(0.8, 0.55, 0.7), CFrame.new(0, 2.68, 0), "#8a6a3a", M.WoodPlanks) -- caixa na cabeça (apoiada no quepe)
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
	streetLamp(m, h.X + 2, h.Z + 5)
	streetLamp(m, h.X + 30, h.Z - 5)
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
	streetLamp(m, c.X - 12, c.Z - 12)
	streetLamp(m, c.X + 14, c.Z + 12)
	m.Parent = root
	return m
end

-- Entrada do Labirinto das Trincheiras (noroeste, fora da muralha): portão de troncos com capacete
-- e faixas, trincheiras de sacos de areia em zigue-zague, passarelas de tábua e o baú dourado no fundo
Scene.MAZE = Vector3.new(8, 0, -40)
local function mazeGate(root: Instance)
	local m = Instance.new("Model")
	m.Name = "LabirintoTrincheiras"
	m:SetAttribute("Tap", "maze")
	local c = Scene.MAZE
	local MUD, PLANK, SAND = "#8a6a44", "#9a7448", "#c9b27e"
	-- chão de terra batida com bordas mais escuras
	B.part(m, Vector3.new(46, 0.3, 36), CFrame.new(c.X, 0.15, c.Z), MUD, M.Ground)
	B.part(m, Vector3.new(48, 0.2, 38), CFrame.new(c.X, 0.08, c.Z), "#6e5434", M.Ground)
	-- muros de sacos de areia (paredes do labirinto): fileiras com sacos arredondados por cima
	local function wall(x1: number, z1: number, x2: number, z2: number)
		local a, b = Vector3.new(c.X + x1, 0, c.Z + z1), Vector3.new(c.X + x2, 0, c.Z + z2)
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt(mid + Vector3.new(0, 1.1, 0), b + Vector3.new(0, 1.1, 0))
		B.part(m, Vector3.new(1.8, 2.2, len), cf, SAND, M.Fabric)
		local n = math.max(2, math.floor(len / 1.6))
		for i = 0, n do
			local p = a:Lerp(b, i / n)
			B.part(m, Vector3.new(1.5, 0.9, 1.5), CFrame.new(p.X, 2.3, p.Z), i % 2 == 0 and "#d4bd88" or "#bba675", M.Fabric, Enum.PartType.Ball)
		end
	end
	-- contorno (com a abertura do portão na frente, lado +Z)
	wall(-21, -16, 21, -16)
	wall(-21, -16, -21, 16)
	wall(21, -16, 21, 16)
	wall(-21, 16, -5, 16)
	wall(5, 16, 21, 16)
	-- corredores em zigue-zague
	wall(-14, 10, 12, 10)
	wall(-6, 3, 21, 3)
	wall(-21, -4, 8, -4)
	wall(-8, -10, 14, -10)
	-- passarelas de tábua no fundo dos corredores
	for i, z in { 13, 6.5, -0.5, -7, -13 } do
		local w = 34
		local x = c.X + (i % 2 == 0 and 2 or -2)
		B.part(m, Vector3.new(w, 0.18, 2.2), CFrame.new(x, 0.36, c.Z + z), PLANK, M.WoodPlanks)
		for k = -3, 3 do
			B.part(m, Vector3.new(0.2, 0.2, 2.3), CFrame.new(x + k * 5, 0.47, c.Z + z), "#5a4028", M.Wood)
		end
	end
	-- portão: dois troncos, viga, capacete gigante com estrela dourada e faixas vermelhas
	local gz = c.Z + 16
	for _, sx in { -1, 1 } do
		B.cyl(m, 1.4, 10, c.X + sx * 5, 0, gz, "#6a4a2a", M.Wood)
		B.ball(m, 1.6, c.X + sx * 5, 10.1, gz, "#e9b949", M.Metal)
		B.cyl(m, 1.6, 0.4, c.X + sx * 5, 2, gz, "#3a2a1a", M.Metal)
		B.cyl(m, 1.6, 0.4, c.X + sx * 5, 7, gz, "#3a2a1a", M.Metal)
		-- faixa vermelha com borda dourada pendurada na viga
		B.part(m, Vector3.new(2.2, 4.2, 0.12), CFrame.new(c.X + sx * 2.6, 6.4, gz + 0.9), "#b8362b", M.Fabric)
		B.part(m, Vector3.new(2.3, 0.25, 0.14), CFrame.new(c.X + sx * 2.6, 4.35, gz + 0.92), "#e9b949", M.Metal)
		B.part(m, Vector3.new(0.7, 0.7, 0.16), CFrame.new(c.X + sx * 2.6, 6.6, gz + 0.95) * CFrame.Angles(0, 0, math.rad(45)), "#e9b949", M.Metal)
	end
	B.cylH(m, 1.2, 12.5, CFrame.new(c.X, 8.8, gz), "#7a5432", M.Wood)
	B.cylH(m, 0.9, 11.5, CFrame.new(c.X, 7.6, gz), "#6a4a2a", M.Wood)
	-- capacete (cúpula + aba) sobre a viga
	local hy = 10.2
	B.part(m, Vector3.new(4.6, 4.6, 4.6), CFrame.new(c.X, hy, gz), "#5f7a3a", M.SmoothPlastic, Enum.PartType.Ball)
	B.part(m, Vector3.new(0.35, 6.2, 6.2), CFrame.new(c.X, hy - 0.2, gz) * CFrame.Angles(0, 0, math.pi / 2), "#4f6a2e", M.SmoothPlastic, Enum.PartType.Cylinder)
	-- parte de baixo do capacete: faixa de couro e o forro escuro (esconde a metade de baixo da bola)
	B.part(m, Vector3.new(2.4, 4.75, 4.75), CFrame.new(c.X, hy - 1.4, gz) * CFrame.Angles(0, 0, math.pi / 2), "#3f5226", M.SmoothPlastic, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.5, 4.8, 4.8), CFrame.new(c.X, hy - 0.75, gz) * CFrame.Angles(0, 0, math.pi / 2), "#6a4a2a", M.Leather, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.2, 1.4, 1.4), CFrame.new(c.X, hy + 1.1, gz + 2.2) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, 0), "#e9b949", M.Metal, Enum.PartType.Cylinder)
	-- arame farpado na frente, dos dois lados do portão
	for _, sx in { -1, 1 } do
		for k = 0, 3 do
			B.cyl(m, 0.3, 2, c.X + sx * (8 + k * 4), 0, gz + 3, "#5a4028", M.Wood)
		end
		for _, y in { 0.9, 1.6 } do
			local w = B.part(m, Vector3.new(12.4, 0.08, 0.08), CFrame.new(c.X + sx * 14, y, gz + 3), "#7a7a7a", M.Metal)
			w.CastShadow = false
		end
	end
	-- caixas, periscópio, lampião e bandeirinhas dos andares
	B.crates(m, c.X - 18, c.Z + 12, 3, 2)
	B.cyl(m, 0.3, 4, c.X + 16, 0, c.Z + 6.5, "#3a3c38", M.Metal)
	B.part(m, Vector3.new(0.6, 0.6, 1.2), CFrame.new(c.X + 16, 4.2, c.Z + 6.8), "#3a3c38", M.Metal)
	-- lampião pendurado no tronco: tampa e base de metal com a chama amarela no meio
	B.part(m, Vector3.new(0.3, 1.1, 1.1), CFrame.new(c.X + 5.9, 8.45, gz + 0.9) * CFrame.Angles(0, 0, math.pi / 2), "#2e2e2a", M.Metal, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.25, 1, 1), CFrame.new(c.X + 5.9, 7.2, gz + 0.9) * CFrame.Angles(0, 0, math.pi / 2), "#2e2e2a", M.Metal, Enum.PartType.Cylinder)
	local lamp = B.part(m, Vector3.new(1, 0.75, 0.75), CFrame.new(c.X + 5.9, 7.8, gz + 0.9) * CFrame.Angles(0, 0, math.pi / 2), "#ffb84a", M.Neon, Enum.PartType.Cylinder)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("#ffd98a")
	light.Range = 18
	light.Brightness = 1.4
	light.Parent = lamp
	for i, p in { { -15, 6.5 }, { 10, -0.5 }, { -10, -7 }, { 12, -13 } } do
		B.cyl(m, 0.18, 3.2, c.X + p[1], 0, c.Z + p[2], "#d0d0d0", M.Metal)
		B.part(m, Vector3.new(1.4, 0.9, 0.08), CFrame.new(c.X + p[1] + 0.75, 2.75, c.Z + p[2]), ({ "#3d8ee0", "#5cb847", "#d0702a", "#c94cd9" })[i], M.Fabric)
	end
	-- baú dourado brilhando no fim do labirinto
	local cx, cz = c.X - 14, c.Z - 13
	B.box(m, 3, 1.6, 2, cx, 0.3, cz, "#8a5a2a", M.Wood)
	B.part(m, Vector3.new(2, 3.1, 3.1), CFrame.new(cx, 1.9, cz) * CFrame.Angles(0, 0, math.pi / 2), "#9a6a32", M.Wood, Enum.PartType.Cylinder)
	for _, sx in { -1, 1 } do
		B.box(m, 0.3, 1.7, 2.1, cx + sx * 1.1, 0.3, cz, "#e9b949", M.Metal)
	end
	local glow = B.ball(m, 1.2, cx, 3.6, cz, "#ffe08a", M.Neon)
	glow.Transparency = 0.3
	local sp = Instance.new("Sparkles")
	sp.SparkleColor = Color3.fromHex("#ffe08a")
	sp.Parent = glow
	-- sentinela no portão
	B.soldier(m, CFrame.new(c.X + 7.5, 0.3, gz + 1.6) * CFrame.Angles(0, 0, 0), "#5e7a3a")
	m.Parent = root
	return m
end

function Scene.build(root: Instance)
	local m = Instance.new("Model")
	m.Name = "Cenario"
	ground(m)
	roads(m)
	lotPaths(m)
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
	mazeGate(root)
	return m
end

return Scene
