-- 7x Kingdom — modelos caprichados do mapa-múndi: castelos que crescem com o QG (em cima de um
-- platô de pedra), bolha de escudo, Fortes, muralha da Capital, pontos de recurso e inimigos.
-- Poucas peças grandes e bem pintadas (o mapa tem muitos objetos e roda no celular).
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Castle = require(script.Parent:WaitForChild("Castle"))
local Units = require(script.Parent:WaitForChild("Units"))

local A = {}
local M = Enum.Material
local WT = 10

-- paleta de pedra (arenito quente, como a muralha da cidade)
local STONE = "#dcc8a0" -- mesma paleta do castelo do QG (Castle.luau)
local STONE2 = "#cdb68c"
local TRIM = "#f1e5c8"
local DOOR = "#3a2a1c"
local GOLD = "#e9b949"

-- ---------- peças básicas ----------
-- cunha (rampa para -Z, aresta alta em +Z), respeitando a altura extra do Build3D
function A.wedge(m: Instance, size: Vector3, cf: CFrame, color: Color3 | string, mat: Enum.Material?): WedgePart
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.CanCollide = false
	w.CanTouch = false
	w.CastShadow = size.Magnitude > 5
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Size = size
	w.CFrame = if B.lift ~= 0 then cf + Vector3.new(0, B.lift, 0) else cf
	w.Color = if typeof(color) == "string" then Color3.fromHex(color) else color
	w.Material = mat or M.SmoothPlastic
	w.Parent = m
	return w
end
-- telhado cônico em degraus (três anéis cada vez menores): de cima parece um cone
function A.cone(m: Instance, d: number, h: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?)
	local mt = mat or M.Slate
	B.cyl(m, d, h * 0.36, x, y, z, color, mt)
	B.cyl(m, d * 0.66, h * 0.34, x, y + h * 0.36, z, color, mt)
	B.cyl(m, d * 0.32, h * 0.3, x, y + h * 0.7, z, color, mt)
end
-- disco no chão (cilindro deitado de eixo vertical)
function A.disk(m: Instance, d: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?, thick: number?): Part
	local t = thick or 0.12
	local p = B.part(m, Vector3.new(t, d, d), CFrame.new(x, y + t / 2, z) * CFrame.Angles(0, 0, math.pi / 2), color, mat, Enum.PartType.Cylinder)
	p.CastShadow = false
	return p
end
-- torre redonda: corpo, coroa de pedra clara e telhado (cone, cúpula ou plano)
local function tower(m: Instance, x: number, z: number, y0: number, d: number, h: number, roof: string, style: string, crown: boolean?): number
	B.cyl(m, d, h, x, y0, z, STONE2, M.Limestone)
	local top = y0 + h
	if crown ~= false then
		B.cyl(m, d + 0.8, 0.9, x, top, z, TRIM, M.Limestone)
		top += 0.9
	end
	if style == "cone" then
		-- cone pontudo de verdade (pirâmide de 6 lados), friso dourado e bolinha dourada na ponta
		B.cyl(m, d + 1.1, 0.25, x, top - 0.1, z, GOLD, M.Metal).CastShadow = false
		local tip = Castle.cone(m, d / 2 + 0.6, d * 1.35, x, top, z, roof, 6)
		B.ball(m, 0.6, x, tip, z, GOLD, M.Metal).CastShadow = false
		return tip + 0.3
	elseif style == "dome" then
		B.ball(m, d + 0.2, x, top, z, roof, M.Metal)
		B.ball(m, 0.8, x, top + d / 2 + 0.3, z, GOLD, M.Foil)
		return top + d / 2 + 0.6
	end
	return top
end
-- ameias: dentes de pedra em cima de um trecho de muralha
local function merlons(m: Instance, x: number, z: number, len: number, alongX: boolean, y: number, t: number, n: number)
	for i = 1, n do
		local o = -len / 2 + (i - 0.5) * len / n
		B.box(m, alongX and 1.2 or t, 1, alongX and t or 1.2, alongX and x + o or x, y, alongX and z or z + o, TRIM, M.Limestone)
	end
end
-- muralha quadrada (frente em +Z, aberta para o portão); nm = ameias por trecho
local function ring4(m: Instance, px: number, pz: number, half: number, h: number, t: number, col: string, gate: number, nm: number)
	local size = half * 2
	B.box(m, size, h, t, px, 0, pz - half, col, M.Limestone)
	B.box(m, t, h, size, px - half, 0, pz, col, M.Limestone)
	B.box(m, t, h, size, px + half, 0, pz, col, M.Limestone)
	local seg = half - gate / 2
	for _, sx in { -1, 1 } do
		B.box(m, seg, h, t, px + sx * (gate / 2 + seg / 2), 0, pz + half, col, M.Limestone)
	end
	if nm > 0 then
		merlons(m, px, pz - half, size - 2, true, h, t, nm)
		merlons(m, px - half, pz, size - 2, false, h, t, nm)
		merlons(m, px + half, pz, size - 2, false, h, t, nm)
		local fm = math.max(1, math.floor(nm / 3))
		for _, sx in { -1, 1 } do
			merlons(m, px + sx * (gate / 2 + seg / 2), pz + half, seg - 1, true, h, t, fm)
		end
	end
end
-- portaria: bloco de pedra com porta (ou passagem aberta) e telhado na cor do dono
local function gatehouse(m: Instance, x: number, z: number, w: number, h: number, dp: number, roof: string, open: boolean, turrets: boolean)
	if open then
		for _, sx in { -1, 1 } do
			B.box(m, w * 0.3, h, dp, x + sx * w * 0.35, 0, z, STONE2, M.Limestone)
		end
		B.box(m, w, h * 0.35, dp, x, h * 0.65, z, STONE2, M.Limestone)
	else
		B.box(m, w, h, dp, x, 0, z, STONE2, M.Limestone)
		B.box(m, w * 0.42, h * 0.58, 0.3, x, 0, z + dp / 2, DOOR, M.WoodPlanks)
	end
	B.box(m, w + 0.6, 0.6, dp + 0.6, x, h, z, TRIM, M.Limestone)
	B.gable(m, w + 0.2, dp + 0.2, x, h + 0.6, z, roof, M.Slate)
	if turrets then
		for _, sx in { -1, 1 } do
			tower(m, x + sx * (w / 2 + 0.6), z + 0.4, 0, 2.6, h + 1.6, roof, "cone", false)
		end
	end
end
-- estandarte pendurado na face da frente (+Z) de uma muralha, com barra dourada
local function banner(m: Instance, x: number, ytop: number, z: number, col: string, h: number, w: number?)
	local bw = w or 1.8
	local f = B.box(m, bw, h, 0.16, x, ytop - h, z, col, M.Fabric)
	f.CastShadow = false
end
-- bandeirola simples (mastro e pano balançando): 2 peças
function A.pennant(m: Instance, x: number, z: number, h: number, col: string)
	B.cyl(m, 0.3, h, x, 0, z, "#3a3a36", M.Metal)
	local f = B.part(m, Vector3.new(0.12, 1.8, 2.6), CFrame.new(x, h - 1, z + 1.3), col, M.Fabric)
	f.CastShadow = false
	Anim.sway(f, CFrame.new(x, h - 1, z), 0.3, 2.2)
end
-- casinha com telhado de duas águas
local function house(m: Instance, x: number, z: number, w: number, d: number, h: number, wall: string, roof: string, rot: number?)
	B.box(m, w, h, d, x, 0, z, wall, M.Limestone, rot)
	B.gable(m, w, d, x, h, z, roof, M.Slate, rot)
end
-- platô de pedra onde a base fica (degrau com borda escura); devolve a altura do topo
local function plinth(m: Instance, px: number, pz: number, s: number, h: number, top: string, mat: Enum.Material, rim: string?)
	B.box(m, s + 1.6, h * 0.55, s + 1.6, px, 0, pz, "#6f675a", M.Slate)
	if rim then
		B.box(m, s + 0.5, 0.25, s + 0.5, px, h - 0.3, pz, rim, M.Foil)
	end
	B.box(m, s, h, s, px, 0, pz, top, mat)
	return h
end

-- ---------- castelo (sua base, outros jogadores e nações da IA) ----------
--   QG 1–4 paliçada de madeira · 5–9 muralha de pedra com torres de telhado pontudo
--   10–16 fortaleza com ameias, torre de menagem e fábrica · 17+ cidadela com muralha dupla,
--   palácio de cúpula dourada, torres com cúpulas e holofotes
function A.tier(lvl: number): number
	return lvl >= 17 and 4 or (lvl >= 10 and 3 or (lvl >= 5 and 2 or 1))
end
function A.castle(m: Instance, p: Vector3, lvl: number, col: string, mine: boolean): number
	local tier = A.tier(lvl)
	local size = WT * (2.2 + math.min(lvl, 25) / 25 * 1.2)
	local half = size / 2
	local X, Z = p.X, p.Z
	-- platô (a cidadela ganha um terraço maior para a muralha externa)
	local pad = tier == 4 and size + 9 or size + 3
	local y0 = if tier == 1
		then plinth(m, X, Z, pad, 0.5, "#8d7a52", M.Ground, mine and GOLD or nil)
		else plinth(m, X, Z, pad, 1.1, "#9b927e", M.Cobblestone, mine and GOLD or nil)
	-- caminho de terra saindo do portão
	local path = B.box(m, 3.4, 0.14, 7, X, 0, Z + pad / 2 + 3.2, "#a08a5c", M.Ground)
	path.CastShadow = false
	local keepLift = B.lift
	B.setLift(keepLift + y0)
	local yard = B.box(m, size - 1, 0.1, size - 1, X, 0, Z, tier == 1 and "#a89060" or "#c4b089", tier == 1 and M.Ground or M.Sand)
	yard.CastShadow = false
	local flagTop = 0
	if tier == 1 then
		-- paliçada de troncos com duas guaritas, portão de madeira, salão, barracas e fogueira
		local wc = "#6e4c2c"
		B.box(m, size, 2.8, 0.8, X, 0, Z - half, wc, M.WoodPlanks)
		B.box(m, 0.8, 2.8, size, X - half, 0, Z, wc, M.WoodPlanks)
		B.box(m, 0.8, 2.8, size, X + half, 0, Z, wc, M.WoodPlanks)
		local seg = half - 2
		for _, sx in { -1, 1 } do
			B.box(m, seg, 2.8, 0.8, X + sx * (2 + seg / 2), 0, Z + half, wc, M.WoodPlanks)
			B.box(m, 2.4, 5.4, 2.4, X + sx * half, 0, Z - half, "#7a5532", M.WoodPlanks)
			B.gable(m, 3, 3, X + sx * half, 5.4, Z - half, col, M.Slate)
			B.box(m, 1, 4.2, 1, X + sx * 2.2, 0, Z + half, "#5a3d22", M.Wood)
		end
		B.box(m, 5.4, 0.8, 1, X, 3.6, Z + half, "#5a3d22", M.Wood)
		B.box(m, 7, 3.4, 5, X, 0, Z - 2.6, "#8a6a42", M.WoodPlanks)
		B.gable(m, 7.4, 5.4, X, 3.4, Z - 2.6, col, M.Slate)
		B.box(m, 1.6, 2.2, 0.2, X, 0, Z - 0.05, DOOR, M.WoodPlanks)
		B.tent(m, X - 5, Z + 4, 0.3)
		B.tent(m, X + 5, Z + 4, -0.3)
		B.campfire(m, X, Z + 5.5)
		B.flag(m, X + half, 5.4, Z - half, 6, mine and GOLD or col)
		B.setLift(keepLift)
		return size
	end
	local wallH = tier == 2 and 3.2 or (tier == 3 and 4 or 4.8)
	local t = tier == 2 and 1.6 or 1.9
	local td = tier == 2 and 4 or (tier == 3 and 4.6 or 5.2)
	ring4(m, X, Z, half, wallH, t, STONE, 5, tier == 2 and 0 or (tier == 3 and 2 or 3))
	-- torres dos cantos (cone na cor do dono; a cidadela usa cúpulas de cobre e holofotes)
	for i, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local tx, tz = X + c[1] * half, Z + c[2] * half
		local top = tower(m, tx, tz, 0, td, wallH * 1.6, tier == 4 and "#5f8f7a" or col, tier == 4 and "dome" or "cone", tier ~= 2)
		if i == 1 then
			flagTop = top
		end
		if tier == 4 then
			local beam = B.part(m, Vector3.new(0.8, 0.8, 22), CFrame.lookAt(Vector3.new(tx, top, tz), Vector3.new(tx + c[1] * 14, 30, tz + c[2] * 14)) * CFrame.new(0, 0, -11), "#fff3c4", M.Neon)
			beam.CastShadow = false
			B.nightOnly(beam, 0.75)
		end
	end
	gatehouse(m, X, Z + half, 5.6, wallH + 1.6, t + 1.4, col, false, false)
	-- estandartes na frente da muralha
	for _, sx in { -1, 1 } do
		banner(m, X + sx * (half * 0.55 + 1.2), wallH - 0.2, Z + half + t / 2 + 0.1, col, wallH * 0.7)
	end
	if tier == 4 then
		-- muralha externa baixa com bastiões redondos
		local h2 = half + 3.6
		ring4(m, X, Z, h2, 1.8, 1.2, STONE2, 6, 0)
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			B.cyl(m, 3, 2.6, X + c[1] * h2, 0, Z + c[2] * h2, STONE, M.Cobblestone)
		end
	end
	if tier == 2 then
		-- casa-forte com torre, casas e oficina
		local kh = 5 + lvl * 0.25
		B.box(m, 8, kh, 6, X - 1, 0, Z - 2.8, "#d6c9a8", M.Limestone)
		B.box(m, 8.5, 0.4, 6.5, X - 1, kh, Z - 2.8, TRIM, M.Limestone)
		B.gable(m, 8.4, 6.4, X - 1, kh + 0.4, Z - 2.8, col, M.Slate)
		B.box(m, 1.8, 2.6, 0.2, X - 1, 0, Z + 0.25, DOOR, M.WoodPlanks)
		local tt = tower(m, X + 4.4, Z - 5, 0, 3, kh + 3, col, "flat")
		B.flag(m, X - 1, kh + 0.4 + 2.2, Z - 2.8, 4.5, mine and GOLD or col)
		house(m, X - 5.2, Z + 4, 3.6, 3, 2.6, "#e3d6b4", "#8a3b2a")
		if lvl >= 7 then
			house(m, X + 5.2, Z + 4, 3.6, 3, 2.6, "#d8c9a0", "#6b4a3a", math.pi / 2)
		end
		flagTop = math.max(flagTop, tt)
	elseif tier == 3 then
		-- torre de menagem com telhado pontudo, torre alta, fábrica com chaminé e um tanque no pátio
		local kh = 7 + (lvl - 10) * 0.25
		B.box(m, 9, kh, 8, X - 1.6, 0, Z - 2.6, "#d6c9a8", M.Limestone)
		B.box(m, 9.6, 0.5, 8.6, X - 1.6, kh, Z - 2.6, TRIM, M.Limestone)
		B.gable(m, 9.4, 8.4, X - 1.6, kh + 0.5, Z - 2.6, col, M.Slate, math.pi / 2)
		B.box(m, 2, 3, 0.2, X - 1.6, 0, Z + 1.45, DOOR, M.WoodPlanks)
		B.flag(m, X - 1.6, kh + 3.4, Z - 2.6, 4, mine and GOLD or col)
		tower(m, X + 5.2, Z - 5.4, 0, 3.6, kh + 5 + (lvl - 10) * 0.3, col, "cone", false)
		B.box(m, 5, 3, 4, X - 6, 0, Z + 5, "#7d4a3a", M.Brick)
		B.cyl(m, 1.2, 6.5, X - 7.6, 3, Z + 4, "#7a4a36", M.Brick)
		B.tank(m, CFrame.new(X + 4.8, 0, Z + 5) * CFrame.Angles(0, 0.6, 0), "#56603e", 0.7)
		house(m, X + 5.6, Z + 0.6, 3.2, 3, 2.6, "#e3d6b4", "#8a3b2a", math.pi / 2)
	else
		-- palácio com colunata e cúpula dourada, tanque e depósito
		B.box(m, 12, 6.5, 7, X, 0, Z - 2, "#e2d6b8", M.Limestone)
		B.box(m, 12.6, 0.5, 7.6, X, 6.5, Z - 2, "#a8987a", M.Limestone)
		for i = 0, 4 do
			B.cyl(m, 0.8, 6, X - 4 + i * 2, 0, Z + 2.1, "#f1ecdf", M.Marble)
		end
		B.cyl(m, 5.4, 3.6, X, 7, Z - 2, "#e2d6b8", M.Limestone)
		B.ball(m, 5.4, X, 10.6, Z - 2, GOLD, M.Foil)
		B.flag(m, X, 13, Z - 2, 5, mine and GOLD or col)
		for _, sx in { -1, 1 } do
			tower(m, X + sx * 7.6, Z - 3.6, 0, 2.6, 8.6, col, "cone", false)
		end
		B.cyl(m, 3.4, 3, X + 6.4, 0, Z + 5.4, "#c9c6bb", M.Metal)
		B.tank(m, CFrame.new(X - 6, 0, Z + 5.4) * CFrame.Angles(0, -0.5, 0), "#56603e", 0.7)
	end
	if mine and flagTop > 0 then
		-- estandarte dourado de quem joga, na torre do canto
		B.flag(m, X - half, flagTop, Z - half, 4, GOLD)
	end
	B.setLift(keepLift)
	return size
end

-- ---------- bolha de escudo: cúpula brilhante, anel no chão e emblema girando ----------
function A.shield(m: Instance, p: Vector3, size: number)
	local d = size * 1.55
	local r = d / 2
	local dome = B.part(m, Vector3.new(d, d, d), CFrame.new(p.X, 0, p.Z), "#6fd3ff", M.ForceField, Enum.PartType.Ball)
	dome.Transparency = 0.45
	dome.CastShadow = false
	dome.CanQuery = false
	local tint = B.part(m, Vector3.new(d - 0.6, d - 0.6, d - 0.6), CFrame.new(p.X, 0, p.Z), "#9fe8ff", M.Glass, Enum.PartType.Ball)
	tint.Transparency = 0.9
	tint.CastShadow = false
	tint.CanQuery = false
	local glow = A.disk(m, d, p.X, 0.08, p.Z, "#7fd6ff", M.Neon)
	glow.Transparency = 0.88
	glow.CanQuery = false
	local n = 16
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		local seg = B.part(m, Vector3.new(0.6, 0.35, 2 * math.pi * r / n * 0.7), CFrame.new(p.X + math.cos(a) * r, 0.3, p.Z + math.sin(a) * r) * CFrame.Angles(0, -a, 0), "#8fe9ff", M.Neon)
		seg.CastShadow = false
		seg.CanQuery = false
	end
	-- emblema do escudo flutuando no alto da cúpula
	local ey = r + 2.6
	local rim = B.part(m, Vector3.new(0.35, 4.2, 4.2), CFrame.new(p.X, ey, p.Z), GOLD, M.Foil, Enum.PartType.Cylinder)
	local face = B.part(m, Vector3.new(0.5, 3.4, 3.4), CFrame.new(p.X, ey, p.Z), "#3f9be8", M.Neon, Enum.PartType.Cylinder)
	for _, e in { rim, face } do
		e.CastShadow = false
		e.CanQuery = false
		Anim.spin(e, 1.2)
	end
end

-- ---------- Fortes e Capital: fortaleza de castelo (pedra em blocos, talude, friso dourado, torres redondas
-- com telhado cônico na cor do dono, portaria em arco com brasão, estandartes) ----------
local KS, KS_DK, KS_LT = Castle.STONE, Castle.STONE_DK, Castle.STONE_LT
-- brasão: escudo dourado com o miolo na cor do dono e uma estrela clara (cf na parede, +Z para fora)
local function crest(m: Instance, cf: CFrame, s: number, col: string)
	local a = B.part(m, Vector3.new(0.3, s * 1.2, s * 1.2), cf * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Metal, Enum.PartType.Cylinder)
	a.CastShadow = false
	local b = B.part(m, Vector3.new(0.34, s * 0.9, s * 0.9), cf * CFrame.new(0, 0, 0.05) * CFrame.Angles(0, math.pi / 2, 0), col, M.SmoothPlastic, Enum.PartType.Cylinder)
	b.CastShadow = false
	local c = B.part(m, Vector3.new(s * 0.36, s * 0.36, 0.2), cf * CFrame.new(0, 0, 0.24) * CFrame.Angles(0, 0, math.pi / 4), KS_LT, M.SmoothPlastic)
	c.CastShadow = false
end
-- lance de muralha alinhado a X (alongX) ou a Z, com talude, friso dourado, cornija e ameias
local function fortRun(m: Instance, x: number, z: number, len: number, alongX: boolean, h: number, t: number, nm: number, face: number)
	local sx, sz = alongX and len or t, alongX and t or len
	B.box(m, sx, h, sz, x, 0, z, KS, M.Limestone)
	B.box(m, alongX and len or t + 1.2, 1.2, alongX and t + 1.2 or len, x, 0, z, KS_DK, M.Cobblestone)
	B.box(m, alongX and len or t + 0.5, 0.5, alongX and t + 0.5 or len, x, h - 0.2, z, KS_LT, M.Limestone)
	if face > 0 then
		local g = B.box(m, alongX and len or 0.12, 0.25, alongX and 0.12 or len, x + (alongX and 0 or face * (t / 2 + 0.28)), h - 0.6, z + (alongX and face * (t / 2 + 0.28) or 0), GOLD, M.Metal)
		g.CastShadow = false
	end
	for i = 1, nm do
		local o = -len / 2 + (i - 0.5) * len / nm
		local mm = B.box(m, alongX and 1.4 or 0.8, 1.1, alongX and 0.8 or 1.4, alongX and x + o or x + face * (t / 2 - 0.4), h + 0.3, alongX and z + face * (t / 2 - 0.4) or z + o, KS, M.Limestone)
		mm.CastShadow = false
	end
end
function A.fortWalls(m: Instance, p: Vector3, size: number, h: number, col: string, capital: boolean)
	local half = size / 2
	local t = capital and 3 or 2.4
	local gw = capital and 12 or 9
	local nm = capital and 8 or 4
	local X, Z = p.X, p.Z
	fortRun(m, X, Z - half, size, true, h, t, nm, -1)
	fortRun(m, X - half, Z, size, false, h, t, nm, -1)
	fortRun(m, X + half, Z, size, false, h, t, nm, 1)
	local seg = half - gw / 2
	for _, sx in { -1, 1 } do
		fortRun(m, X + sx * (gw / 2 + seg / 2), Z + half, seg, true, h, t, math.max(2, math.floor(nm / 2)), 1)
	end
	-- torres dos cantos com telhado cônico na cor do dono (bandeiras nas da frente)
	local td = capital and 9 or 7
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local front = c[2] == 1
		Castle.tower(m, X + c[1] * half, Z + c[2] * half, 0, td, h * 1.75, { roof = col, cone = td * 1.15, n = capital and 8 or 6, wins = (capital and front) and 1 or 0, flag = (front and (capital or c[1] == 1)) and 5 or nil, flagCol = col, lite = not front })
	end
	-- torres no meio dos lances laterais (só na Capital)
	if capital then
		for _, sx in { -1, 1 } do
			Castle.tower(m, X + sx * half, Z, 0, 6, h * 1.5, { roof = col, cone = 6.6, n = 6, lite = true })
		end
	end
	-- portaria: bloco com portão em arco, brasão, ameias e duas torres de flanco
	local bw, bd, bh = gw + 2, t + 2.6, h + 3.4
	local gz = Z + half
	B.box(m, bw, bh, bd, X, 0, gz, KS, M.Limestone)
	B.box(m, bw + 1, 1.2, bd + 1, X, 0, gz, KS_DK, M.Cobblestone)
	local gg = B.box(m, bw + 0.1, 0.3, bd + 0.1, X, bh - 0.7, gz, GOLD, M.Metal)
	gg.CastShadow = false
	B.box(m, bw + 0.6, 0.6, bd + 0.6, X, bh - 0.2, gz, KS_LT, M.Limestone)
	for i = 0, 2 do
		local mm = B.box(m, 1.4, 1.1, 0.8, X - bw / 2 + 1 + i * (bw - 2) / 2, bh + 0.4, gz + bd / 2 - 0.4, KS, M.Limestone)
		mm.CastShadow = false
	end
	Castle.gate(m, CFrame.new(X, 0.1, gz + bd / 2 + 0.05), gw * 0.5, bh * 0.42, capital, 5)
	crest(m, CFrame.new(X, bh * 0.42 + gw * 0.25 + 1.6, gz + bd / 2 + 0.2), capital and 2.4 or 2, col)
	for _, sx in { -1, 1 } do
		Castle.tower(m, X + sx * (bw / 2 + 0.8), gz + 0.6, 0, capital and 4.4 or 3.6, bh + 2.2, { roof = col, cone = capital and 4.6 or 3.8, n = 6, lite = true })
		if capital then
			Castle.torch(m, X + sx * (gw * 0.25 + 1.4), 0, gz + bd / 2 + 1.2, 2)
		end
	end
	-- estandartes na cor do dono pendurados na frente da muralha
	for _, sx in { -1, 1 } do
		for k = 0, capital and 1 or 0 do
			local bx = X + sx * (gw / 2 + 5 + k * (half - gw / 2 - 9) * 0.8)
			B.banner(m, CFrame.new(bx, h - 0.6, Z + half + t / 2 + 0.05), capital and 2.6 or 2.2, h * 0.62, col, GOLD)
		end
	end
end
-- interior do Forte: pátio, torre de menagem de pedra em blocos com torrinhas cônicas, quartéis e canhões
function A.fortKeep(m: Instance, p: Vector3, size: number, col: string)
	local X, Z = p.X, p.Z
	local yard = B.box(m, size - 3, 0.12, size - 3, X, 0, Z, "#c4b28c", M.Pavement)
	yard.CastShadow = false
	B.box(m, 16, 1, 16, X, 0, Z - 2, KS_DK, M.Cobblestone)
	local top = Castle.body(m, 12, 9, 12, X, 1, Z - 2, 81, 2)
	B.merlons(m, 12.2, 12.2, X, top, Z - 2, KS, M.Limestone, 2.6)
	-- janelas acesas, portão em arco e estandarte na frente
	Castle.window(m, CFrame.new(X + 3.2, 7.2, Z + 4.08), 1.1, 1.7)
	Castle.window(m, CFrame.new(X + 6.08, 7.2, Z - 2) * CFrame.Angles(0, math.pi / 2, 0), 1.1, 1.7)
	Castle.gate(m, CFrame.new(X, 1.1, Z + 4.05), 2.6, 2.6, false, 5)
	B.banner(m, CFrame.new(X - 3.2, top - 1.2, Z + 4.1), 1.4, 3, col, GOLD)
	-- torre central quadrada com telhado em pirâmide e a bandeira do dono
	local tt = Castle.body(m, 6, 4.4, 6, X, top - 0.35, Z - 2.5, 82, 1)
	local rt = Castle.cone(m, 4.8, 5.2, X, tt + 0.2, Z - 2.5, col, 4, nil, math.pi / 4)
	Castle.finial(m, X, rt - 0.2, Z - 2.5)
	B.flag(m, X, rt + 0.6, Z - 2.5, 5, col)
	-- torrinha na quina da frente da menagem (lado que a câmera vê)
	Castle.tower(m, X + 6, Z + 4, 1, 2.8, 11.6, { roof = col, cone = 3.4, n = 6, lite = true })
	-- quartéis de pedra dos dois lados do pátio e canhões apontados para o portão
	for _, sx in { -1, 1 } do
		B.box(m, 4.4, 3.2, 9, X + sx * 13, 0, Z + 6, KS, M.Limestone)
		B.box(m, 4.8, 0.6, 9.4, X + sx * 13, 0, Z + 6, KS_DK, M.Cobblestone)
		B.gable(m, 9.4, 4.8, X + sx * 13, 3.2, Z + 6, col, M.Slate, math.pi / 2)
		B.cylH(m, 0.8, 4, CFrame.new(X + sx * 8, 1.4, Z + 14.6) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, 0.18), "#2e3236", M.Metal)
	end
end
-- palácio da Capital: terraço, corpo de pedra com ameias e friso, pórtico de colunas (os estandartes do
-- Marechal ficam pendurados nele), alas com torres cônicas, torres laterais com cúpula (os holofotes
-- do Marechal ficam no alto delas) e a grande cúpula dourada com colunata e lanterna
function A.capitalPalace(m: Instance, p: Vector3, col: string)
	local X, Z = p.X, p.Z
	B.box(m, 32, 1.2, 26, X, 0, Z, KS_DK, M.Cobblestone)
	B.box(m, 31.4, 0.15, 25.4, X, 1.1, Z, KS_LT, M.Limestone).CastShadow = false
	for i = 0, 2 do
		B.box(m, 12 - i * 0.6, 0.4 * (3 - i), 1, X, 0, Z + 13.5 + (2 - i) * 1 - 0.5, KS_LT, M.Marble)
	end
	local top = Castle.body(m, 22, 11, 16, X, 1.2, Z - 1, 91, 5)
	Castle.crenel(m, 22, 16, X, top, Z - 1, 2.2)
	for i = 0, 3 do
		Castle.window(m, CFrame.new(X - 7.5 + i * 5, 9.4, Z + 7.08), 1.4, 2.2)
		Castle.window(m, CFrame.new(X + 11.08, 8, Z - 6 + i * 3.4) * CFrame.Angles(0, math.pi / 2, 0), 1.2, 2)
	end
	-- pórtico: colunas, entablamento com friso dourado e frontão na cor do dono
	for i = 0, 7 do
		B.cyl(m, 1.6, 11, X - 10.5 + i * 3, 1.2, Z + 8.5, "#f8f4ea", M.Marble)
	end
	B.box(m, 25, 1.2, 3, X, 12.2, Z + 8.5, KS_LT, M.Marble)
	B.box(m, 25.2, 0.3, 3.2, X, 12.5, Z + 8.5, GOLD, M.Metal).CastShadow = false
	B.roof(m, 25, 3.4, X, 13.4, Z + 8.5, 2.6, KS_LT, col, 0, M.Slate, GOLD)
	crest(m, CFrame.new(X, 14.4, Z + 10.25), 1.8, col)
	-- alas com telhado de duas águas e torre cônica na quina da frente
	for _, sx in { -1, 1 } do
		local ax = X + sx * 13.5
		local at = Castle.body(m, 5, 8, 12, ax, 1.2, Z + 0.5, 92 + sx, 2)
		B.roof(m, 12.4, 5.4, ax, at, Z + 0.5, 2.6, KS, col, math.pi / 2, M.Slate, GOLD)
		Castle.window(m, CFrame.new(ax, 6.2, Z + 6.58), 1.1, 1.8)
		Castle.tower(m, X + sx * 15.6, Z + 6.6, 1.2, 3.6, 10.5, { roof = col, cone = 4.4, n = 6, wins = 1 })
	end
	-- torres laterais altas com cúpula (topo em 24: os holofotes do Marechal ficam ali)
	for _, sx in { -1, 1 } do
		local tx, tz = X + sx * 13, Z - 7
		B.cyl(m, 5.6, 1.2, tx, 1.2, tz, KS_DK, M.Cobblestone)
		B.cyl(m, 5, 20, tx, 1.2, tz, KS, M.Limestone)
		for _, fy in { 8, 14 } do
			B.cyl(m, 5.2, 0.35, tx, fy, tz, KS_DK, M.Limestone).CastShadow = false
		end
		B.cyl(m, 6, 0.9, tx, 20.3, tz, KS_LT, M.Limestone)
		B.cyl(m, 6.05, 0.22, tx, 20.4, tz, GOLD, M.Metal).CastShadow = false
		Castle.window(m, CFrame.new(tx + sx * 0.0, 16, tz + 2.48), 0.9, 1.6)
		B.part(m, Vector3.new(5.6, 5.6, 5.6), CFrame.new(tx, 21.2, tz), col, M.Metal, Enum.PartType.Ball)
	end
	-- grande cúpula dourada: tambor com colunas douradas, cúpula, lanterna e a bandeira
	B.cyl(m, 13, 1, X, top - 0.3, Z - 1, KS_LT, M.Limestone)
	B.cyl(m, 12, 5, X, top + 0.7, Z - 1, KS, M.Limestone)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		B.cyl(m, 0.7, 5, X + math.cos(a) * 6.1, top + 0.7, Z - 1 + math.sin(a) * 6.1, GOLD, M.Metal).CastShadow = false
	end
	for _, a in { math.rad(20), math.rad(60) } do
		Castle.window(m, CFrame.new(X + math.sin(a) * 6, top + 3, Z - 1 + math.cos(a) * 6) * CFrame.Angles(0, a, 0), 1, 1.8)
	end
	B.cyl(m, 13, 0.5, X, top + 5.7, Z - 1, KS_LT, M.Limestone)
	B.part(m, Vector3.new(12, 12, 12), CFrame.new(X, top + 6.2, Z - 1), GOLD, M.Foil, Enum.PartType.Ball)
	B.cyl(m, 2.2, 1.6, X, top + 12, Z - 1, KS_LT, M.Limestone)
	local glow = B.cyl(m, 1.6, 1.2, X, top + 12.2, Z - 1, "#ffcf7a", M.Neon)
	glow.CastShadow = false
	B.cyl(m, 2.6, 0.4, X, top + 13.6, Z - 1, GOLD, M.Metal)
	Castle.finial(m, X, top + 14, Z - 1, 1.4)
	return top + 15
end

-- ---------- pontos de recurso: ilhota caprichada na cor do recurso e uma silhueta marcante ----------
local V3 = Vector3.new
local RED = "#cf3b2c" -- vermelho de celeiro, tanque e torre de petróleo
local CREAM = "#f4ecd8"

-- sobe tudo o que fn monta (peças e pivôs das animações) para cima do chão do ponto
local function lifted(h: number, fn: () -> ())
	local keep = B.lift
	B.setLift(keep + h)
	fn()
	B.setLift(keep)
end

-- chão de um ponto do mapa: "bolo" de três camadas (barranco de terra, grama e meio-fio de pedra clara)
-- com o pátio na cor do recurso por cima; pedras e moitas em volta, uma delas florida. As posições saem
-- do lugar no mapa (sempre iguais para o mesmo ponto). Devolve a altura do pátio.
local PAD_H = 0.5
local function pad(m: Instance, p: Vector3, d: number, col: string): number
	local X, Z = p.X, p.Z
	A.disk(m, d + 2.2, X, -0.3, Z, "#7a5536", M.Ground, 0.5)
	A.disk(m, d + 1.4, X, 0.1, Z, "#74b04a", M.Grass, 0.2)
	A.disk(m, d + 0.2, X, 0.2, Z, STONE, M.Limestone, 0.22)
	A.disk(m, d - 0.6, X, 0.3, Z, col, M.Ground, 0.2)
	local seed = (X * 0.37 + Z * 0.61) % 6.283
	for i = 0, 3 do
		local a = seed + i * 1.571 + (i % 2) * 0.35
		local r = d / 2 + 0.85
		local x, z = X + math.cos(a) * r, Z + math.sin(a) * r
		if i % 2 == 0 then
			B.ball(m, 1.2 + (i % 3) * 0.3, x, 0.2, z, "#a39e92", M.Rock).CastShadow = false
		else
			B.ball(m, 1.7, x, 0.3, z, "#4f8f3a", M.Grass).CastShadow = false
			if i == 1 then
				B.ball(m, 0.6, x, 1.05, z, "#ff7aa8", M.SmoothPlastic).CastShadow = false
			end
		end
	end
	return PAD_H
end
A.pad = pad

-- pás de moinho girando em volta do cubo (eixo Z do cubo)
local function blades(m: Instance, hub: BasePart, n: number, len: number, w: number, col: string, speed: number)
	local hc = hub.CFrame
	for i = 0, n - 1 do
		local a0 = i / n * math.pi * 2
		local bl = B.part(m, V3(w, len, 0.14), hc * CFrame.Angles(0, 0, a0) * CFrame.new(0, len / 2 + 0.3, 0.2), col, M.Fabric)
		bl.CastShadow = false
		Anim.add(bl, function(t: number)
			return hc * CFrame.Angles(0, 0, a0 + t * speed) * CFrame.new(0, len / 2 + 0.3, 0.2)
		end)
	end
end

local NODE: { [string]: (Instance, number, number) -> () } = {}

-- fazenda: celeiro vermelho de portão branco, silo de cúpula, moinho com as pás girando e trigal dourado
NODE.food = function(m, X, Z)
	for i = 0, 2 do
		B.cylH(m, 1.1, 5.2, CFrame.new(X - 2.5, 0.4, Z + 1.2 + i * 1.45), i % 2 == 0 and "#f4c843" or "#e6b02f", M.Grass).CastShadow = false
	end
	local bx, bz = X + 2.6, Z + 0.2
	B.box(m, 4.9, 0.45, 5.2, bx, 0, bz, STONE2, M.Limestone)
	B.box(m, 4.4, 3.2, 4.8, bx, 0.4, bz, RED, M.WoodPlanks)
	B.roof(m, 4.8, 4.4, bx, 3.6, bz, 1.9, RED, "#3d4f66", math.pi / 2, M.Slate, TRIM)
	B.box(m, 2.6, 2.6, 0.2, bx, 0.4, bz + 2.45, TRIM, M.SmoothPlastic).CastShadow = false
	B.box(m, 2.0, 2.2, 0.24, bx, 0.4, bz + 2.48, "#9e2a20", M.WoodPlanks).CastShadow = false
	B.box(m, 1.0, 0.9, 0.2, bx, 4.0, bz + 2.42, TRIM, M.SmoothPlastic).CastShadow = false
	-- silo atrás do celeiro
	B.cyl(m, 2.6, 6.2, X + 3.4, 0, Z - 4.1, CREAM, M.SmoothPlastic)
	B.cyl(m, 2.76, 0.5, X + 3.4, 4.9, Z - 4.1, RED, M.SmoothPlastic).CastShadow = false
	B.ball(m, 2.7, X + 3.4, 6.2, Z - 4.1, RED, M.SmoothPlastic)
	-- moinho: base de pedra, corpo claro, chapéu vermelho e quatro pás
	local wx, wz = X - 2.9, Z - 3.2
	B.cyl(m, 2.8, 1.6, wx, 0, wz, STONE2, M.Cobblestone)
	B.cyl(m, 2.1, 4.6, wx, 1.6, wz, CREAM, M.SmoothPlastic)
	B.ball(m, 2.6, wx, 6.2, wz, RED, M.Slate)
	local hub = B.ball(m, 0.8, wx, 6.2, wz + 1.35, GOLD, M.Metal)
	hub.CastShadow = false
	blades(m, hub, 4, 3.8, 0.95, "#fff6e0", 1.1)
	-- fardos de feno
	for _, f in { { 0.8, 4.4, 0.3 }, { 4.7, 3.7, -0.4 } } do
		B.cylH(m, 1.25, 1.3, CFrame.new(X + f[1], 0.6, Z + f[2]) * CFrame.Angles(0, f[3], 0), "#e8c45a", M.Fabric).CastShadow = false
	end
end

-- ferro-velho: cubos de carro prensados coloridos, monte de sucata com engrenagem, guindaste de ímã
-- balançando, lingotes de aço brilhando e o forno aceso
NODE.steel = function(m, X, Z)
	for _, c in { { -3.6, 2.4, 0, "#d2453a", 0.2 }, { -1.5, 2.9, 0, "#3f7fc8", -0.15 }, { -2.6, 2.6, 1.8, "#f0b429", 0.45 }, { -4.6, 0.3, 0, "#4caf6a", 0.5 } } do
		B.box(m, 2.0, 1.8, 2.0, X + c[1], c[3], Z + c[2], c[4], M.Metal, c[5])
	end
	B.ball(m, 5.2, X - 1.2, -0.9, Z - 2.6, "#a8643c", M.CorrodedMetal)
	B.ball(m, 3.8, X + 1.4, -0.7, Z - 3.8, "#7f8a90", M.CorrodedMetal)
	B.part(m, V3(0.5, 2.8, 2.8), CFrame.new(X + 0.1, 1.7, Z - 1.0) * CFrame.Angles(0, -0.5, 0.35), "#9aa4ab", M.DiamondPlate, Enum.PartType.Cylinder)
	for k = 0, 1 do
		B.cyl(m, 1.6, 0.55, X + 4.6, k * 0.55, Z + 3.0, "#1e1e1e", M.Rubber).CastShadow = false
	end
	B.cyl(m, 1.1, 1.6, X + 5.4, 0, Z + 1.2, "#c8322b", M.Metal).CastShadow = false
	B.cyl(m, 1.1, 1.6, X + 4.2, 0, Z + 1.0, "#2f6fb0", M.Metal).CastShadow = false
	for i = 0, 2 do
		B.box(m, 2.4, 0.6, 0.85, X + 1.2, 0, Z + 3.4 + i * 0.95, "#c9d6e2", M.Metal).CastShadow = false
	end
	B.box(m, 2.2, 0.55, 0.85, X + 1.2, 0.6, Z + 4.35, "#e2ecf5", M.Metal).CastShadow = false
	-- forno de tijolo com a boca acesa
	B.cyl(m, 2.4, 2.6, X + 4.4, 0, Z - 1.6, "#9a5a44", M.Brick)
	B.cyl(m, 0.8, 2.6, X + 4.4, 2.6, Z - 1.6, "#3a3a36", M.Metal)
	local mouth = B.part(m, V3(1.2, 0.9, 0.3), CFrame.new(X + 4.4, 0.9, Z - 0.35), "#ff8a2a", M.Neon)
	mouth.CastShadow = false
	local fl = Instance.new("PointLight")
	fl.Color = Color3.fromHex("#ff9a4a")
	fl.Range = 10
	fl.Brightness = 1.6
	fl.Parent = mouth
	-- guindaste amarelo com o ímã por cima da sucata
	local cx, cz = X + 2.6, Z - 5.0
	B.box(m, 2.0, 0.8, 2.0, cx, 0, cz, "#3a3a36", M.Metal)
	B.box(m, 1.1, 7.6, 1.1, cx, 0.8, cz, "#f2b51d", M.Metal)
	local piv = CFrame.new(cx, 8.6, cz) * CFrame.Angles(0, -1.0, 0)
	local boom = B.part(m, V3(0.7, 0.7, 6.6), piv * CFrame.new(0, 0, 2.8), "#f2b51d", M.Metal)
	local cable = B.part(m, V3(0.12, 3.2, 0.12), piv * CFrame.new(0, -1.6, 5.4), "#2a2a2a", M.Metal)
	local mag = B.part(m, V3(0.6, 2.0, 2.0), piv * CFrame.new(0, -3.4, 5.4) * CFrame.Angles(0, 0, math.pi / 2), "#3a3a36", M.Metal, Enum.PartType.Cylinder)
	local ph = math.random() * 6
	for _, q in { boom, cable, mag } do
		q.CastShadow = false
		Anim.sway(q, piv, 0.45, 0.5, ph)
	end
end

-- campo de petróleo: torre de perfuração vermelha e branca, bomba balançando, tanque de faixa vermelha,
-- tambores coloridos, poça de óleo e o queimador aceso
NODE.oil = function(m, X, Z)
	local dx, dz, H = X - 3.0, Z - 2.6, 10.5
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local a = V3(dx + c[1] * 1.7, 0, dz + c[2] * 1.7)
		local b = V3(dx + c[1] * 0.35, H, dz + c[2] * 0.35)
		B.part(m, V3(0.36, 0.36, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), RED, M.Metal)
	end
	for _, h in { 3.4, 7.0 } do
		local s = 2 * (1.7 - 1.35 * h / H) + 0.5
		B.box(m, s, 0.3, s, dx, h, dz, "#f4f0e6", M.Metal).CastShadow = false
	end
	B.box(m, 1.3, 1.0, 1.3, dx, H, dz, RED, M.Metal)
	B.part(m, V3(0.6, 0.6, 0.6), CFrame.new(dx, H + 1.3, dz), "#ff5a3a", M.Neon, Enum.PartType.Ball).CastShadow = false
	B.pumpjack(m, X + 0.6, Z + 2.4, 0.95)
	-- tanque branco com faixa vermelha
	B.cyl(m, 4.0, 3.6, X + 3.6, 0, Z - 2.4, "#f2efe6", M.Metal)
	B.cyl(m, 4.1, 0.6, X + 3.6, 2.4, Z - 2.4, RED, M.SmoothPlastic).CastShadow = false
	B.cyl(m, 3.4, 0.6, X + 3.6, 3.6, Z - 2.4, "#d9d4c8", M.Metal)
	-- queimador: chama que tremula
	B.cyl(m, 0.5, 5.6, X + 5.0, 0, Z + 2.0, "#3a3a36", M.Metal)
	local flame = B.part(m, V3(0.9, 1.3, 0.9), CFrame.new(X + 5.0, 6.2, Z + 2.0), "#ffa53a", M.Neon, Enum.PartType.Ball)
	flame.CastShadow = false
	local fc = flame.CFrame
	Anim.add(flame, function(t: number)
		local s = math.sin(t * 11 + X) * 0.12 + math.sin(t * 6.7) * 0.08
		return fc * CFrame.new(0, s, 0) * CFrame.Angles(0, t * 3, s)
	end)
	local f = Instance.new("Fire")
	f.Size = 2.4
	f.Heat = 8
	f.Color = Color3.fromHex("#ff8a2a")
	f.SecondaryColor = Color3.fromHex("#ffd36b")
	f.Parent = flame
	A.disk(m, 3.0, X - 1.8, 0, Z + 4.4, "#15110e", M.Glass, 0.08)
	for _, d in { { -4.6, 1.6, "#d2453a" }, { -5.2, 0.1, "#f0b429" }, { -3.8, 2.9, "#3f7fc8" } } do
		B.cyl(m, 1.1, 1.5, X + d[1], 0, Z + d[2], d[3], M.Metal).CastShadow = false
	end
end

-- mina de ouro: morro arredondado com veios de ouro, boca escorada com lanterna, vagonete cheio de
-- pepitas indo e voltando nos trilhos e um monte de ouro brilhando
NODE.gold = function(m, X, Z)
	local hc = V3(X - 0.8, -1.2, Z - 3.4)
	B.ball(m, 9, hc.X, hc.Y, hc.Z, "#b08a64", M.Rock)
	B.ball(m, 6.4, X + 3.4, -1.0, Z - 2.6, "#9c7a58", M.Rock)
	B.ball(m, 5.6, X - 4.4, -1.2, Z - 1.8, "#c09a70", M.Rock)
	B.ball(m, 3.6, X - 1.6, 2.6, Z - 4.6, "#6fb046", M.Grass).CastShadow = false
	B.ball(m, 2.4, X + 3.2, 1.6, Z - 3.6, "#7cbf4e", M.Grass).CastShadow = false
	for _, d in { V3(-0.55, 0.5, 0.67), V3(0.5, 0.62, 0.6), V3(-0.15, 0.85, 0.5), V3(0.8, 0.3, 0.52) } do
		local q = hc + d.Unit * 4.4
		B.ball(m, 0.9, q.X, q.Y, q.Z, "#ffd23f", M.Foil).CastShadow = false
	end
	-- boca da mina
	B.box(m, 2.6, 2.8, 0.6, X - 0.6, 0, Z + 0.7, "#1a1410", M.SmoothPlastic)
	for _, sx in { -1.85, 0.65 } do
		B.box(m, 0.5, 3.2, 0.5, X + sx, 0, Z + 1.0, "#7a5230", M.Wood)
	end
	B.box(m, 3.6, 0.55, 0.6, X - 0.6, 3.2, Z + 1.0, "#7a5230", M.Wood)
	B.part(m, V3(0.6, 0.6, 0.6), CFrame.new(X - 0.6, 2.75, Z + 1.4), "#ffd27a", M.Neon, Enum.PartType.Ball).CastShadow = false
	-- trilhos e vagonete que vai e volta
	B.box(m, 1.6, 0.14, 5.4, X - 0.6, 0, Z + 3.8, "#5b5f63", M.Metal).CastShadow = false
	local cart = B.box(m, 1.8, 1.1, 2.0, X - 0.6, 0.15, Z + 3.6, "#5a6068", M.Metal)
	local heap = B.ball(m, 1.7, X - 0.6, 1.4, Z + 3.6, "#ffd23f", M.Foil)
	cart.CastShadow = false
	heap.CastShadow = false
	for _, q in { cart, heap } do
		local c0 = q.CFrame
		Anim.add(q, function(t: number)
			return c0 + V3(0, 0, math.sin(t * 0.7 + X) * 1.4)
		end)
	end
	local pile = B.ball(m, 2.0, X + 3.2, 0.3, Z + 3.0, "#ffd23f", M.Foil)
	pile.CastShadow = false
	B.ball(m, 0.9, X + 4.3, 0.2, Z + 3.9, "#ffe27a", M.Foil).CastShadow = false
	local sp = Instance.new("Sparkles")
	sp.SparkleColor = Color3.fromHex("#ffe69a")
	sp.Parent = pile
end

-- jazida de Diamantes: rocha escura com cristais azuis e roxos, um diamante enorme flutuando e girando
-- no alto, vagonete de gemas e barraca de garimpo
NODE.gems = function(m, X, Z)
	B.ball(m, 6.6, X, -0.6, Z - 0.6, "#4d4a63", M.Basalt)
	B.ball(m, 4.2, X + 2.6, -0.7, Z + 0.6, "#423f56", M.Basalt)
	B.ball(m, 3.8, X - 2.6, -0.8, Z - 1.4, "#5a5670", M.Basalt)
	local CR = { { 0, 3.0, -0.6, 0.0, 1.0 }, { -1.6, 2.5, 0.2, 0.5, 0.8 }, { 1.5, 2.6, -1.2, -0.45, 0.85 }, { 0.7, 2.3, 1.0, 0.3, 0.6 }, { -1.0, 2.2, -2.0, -0.3, 0.65 } }
	local COLS = { "#3fc8ff", "#b15cff", "#2fa6f0", "#ff5fb8", "#7d6bff" }
	for i, c in CR do
		local k = c[5]
		local cr = B.part(m, V3(1.4 * k, 4.4 * k, 1.4 * k), CFrame.new(X + c[1], c[2] + 0.4, Z + c[3]) * CFrame.Angles(c[4], i * 0.7, c[4] * 0.6), COLS[i], M.Glass)
		cr.Reflectance = 0.25
		if i <= 2 then
			B.part(m, V3(0.95 * k, 1.3 * k, 0.95 * k), cr.CFrame * CFrame.new(0, 2.6 * k, 0) * CFrame.Angles(0, math.pi / 4, 0), i == 1 and "#bff2ff" or "#e7c4ff", M.Neon).CastShadow = false
		end
	end
	-- diamante gigante flutuando (cubo de quina, vidro com miolo aceso)
	local gem = B.part(m, V3(1.8, 1.8, 1.8), CFrame.new(X, 8.8, Z - 0.6), "#8fe8ff", M.Glass)
	gem.Transparency = 0.2
	gem.Reflectance = 0.3
	gem.CastShadow = false
	local core = B.part(m, V3(1.0, 1.0, 1.0), CFrame.new(X, 8.8, Z - 0.6), "#d6faff", M.Neon)
	core.CastShadow = false
	local l = Instance.new("PointLight")
	l.Color = Color3.fromHex("#7fd6ff")
	l.Range = 12
	l.Brightness = 1.4
	l.Parent = core
	local sp = Instance.new("Sparkles")
	sp.SparkleColor = Color3.fromHex("#bff2ff")
	sp.Parent = gem
	for _, q in { gem, core } do
		local c0 = q.CFrame
		Anim.add(q, function(t: number)
			return c0 * CFrame.new(0, math.sin(t * 1.6 + Z) * 0.45, 0) * CFrame.Angles(0, t * 1.2, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35.26))
		end)
	end
	-- vagonete de gemas nos trilhos
	B.box(m, 1.4, 0.14, 4.6, X + 4.0, 0, Z + 2.2, "#5b5f63", M.Metal).CastShadow = false
	B.box(m, 1.8, 1.1, 2.0, X + 4.0, 0.15, Z + 2.8, "#6a4a2a", M.Wood)
	for _, c in { { -0.35, "#38b6ff" }, { 0.4, "#c04cff" } } do
		B.part(m, V3(0.8, 0.8, 0.8), CFrame.new(X + 4.0 + c[1], 1.45, Z + 2.8) * CFrame.Angles(0.6, 0.8, 0), c[2], M.Glass).CastShadow = false
	end
	-- barraquinha de garimpo (lona clara, cumeeira azul)
	B.box(m, 3.2, 0.15, 3.8, X - 4.2, 0, Z + 2.4, "#6f6a52", M.Fabric, 0.5).CastShadow = false
	B.roof(m, 3.8, 3.2, X - 4.2, 0.15, Z + 2.4, 2.2, "#efe3c2", "#efe3c2", 0.5 + math.pi / 2, M.Fabric, "#2f6fb0")
	B.box(m, 0.2, 2.2, 0.2, X + 1.6, 0, Z + 4.4, "#5a4128", M.Wood)
	B.lit(B.box(m, 0.6, 0.7, 0.6, X + 1.6, 2.2, Z + 4.4, "#ffd98a", M.Glass))
end

local NODE_COL = { food = "#d6b46c", steel = "#a3a5a8", oil = "#5b4a3c", gold = "#e3c06a", gems = "#66739a" }
function A.node(m: Instance, p: Vector3, res: string)
	local fn = NODE[res] or NODE.gold
	local h = pad(m, p, 14, NODE_COL[res] or NODE_COL.gold)
	lifted(h, function()
		fn(m, p.X, p.Z)
	end)
end

-- ---------- acampamentos inimigos ----------
-- chão dos inimigos: terra queimada com aro vermelho vivo contornado de escuro (dá para reconhecer
-- de longe). Devolve a altura do chão.
function A.threat(m: Instance, p: Vector3, d: number): number
	A.disk(m, d + 0.5, p.X, -0.2, p.Z, "#3b1612", M.SmoothPlastic, 0.36)
	A.disk(m, d, p.X, -0.16, p.Z, "#d32f2f", M.SmoothPlastic, 0.36)
	A.disk(m, d - 1.8, p.X, -0.12, p.Z, "#5b4636", M.Ground, 0.34)
	return 0.22
end
-- estandarte inimigo: mastro escuro com pomo dourado e pano vermelho de faixa clara balançando.
-- semPoste: só o pano e o pomo (o modelo do Blender já tem o mastro)
function A.warBanner(m: Instance, x: number, z: number, h: number, semPoste: boolean?)
	if not semPoste then
		B.cyl(m, 0.32, h, x, 0, z, "#2e2a28", M.Metal)
	end
	B.ball(m, 0.6, x, h + 0.2, z, GOLD, M.Metal).CastShadow = false
	local piv = CFrame.new(x, h - 1.2, z)
	local cloth = B.part(m, V3(0.14, 2.0, 3.0), piv * CFrame.new(0, 0, 1.55), "#c62828", M.Fabric)
	local band = B.part(m, V3(0.18, 0.4, 3.0), piv * CFrame.new(0, 0, 1.55), "#ffe08a", M.Fabric)
	local ph = math.random() * 6
	for _, q in { cloth, band } do
		q.CastShadow = false
		Anim.sway(q, piv, 0.3, 2.2, ph)
	end
end

-- fogueira barata: três pedras, lenha e fogo de verdade
local function fire(m: Instance, x: number, z: number)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		B.ball(m, 0.7, x + math.cos(a) * 0.8, 0.15, z + math.sin(a) * 0.8, "#7d7a72", M.Slate).CastShadow = false
	end
	local logs = B.box(m, 1.4, 0.45, 0.45, x, 0, z, "#6a4426", M.Wood, 0.6)
	logs.CastShadow = false
	local f = Instance.new("Fire")
	f.Size = 3
	f.Heat = 6
	f.Color = Color3.fromHex("#ff8a2a")
	f.SecondaryColor = Color3.fromHex("#ffd36b")
	f.Parent = logs
	local l = Instance.new("PointLight")
	l.Color = Color3.fromHex("#ffb35a")
	l.Range = 12
	l.Brightness = 1.2
	l.Parent = logs
end
-- barraca de lona com faixa vermelha na cumeeira
local function tent(m: Instance, x: number, z: number, rot: number, col: string)
	B.box(m, 3.0, 0.2, 3.6, x, 0, z, "#6f6a52", M.Fabric, rot).CastShadow = false
	B.roof(m, 3.6, 3.0, x, 0.2, z, 1.8, col, col, rot + math.pi / 2, M.Fabric, "#c62828")
end
-- ouriço antitanque: três vigas cruzadas
local function hedgehog(m: Instance, x: number, z: number, r: number)
	local c = CFrame.new(x, 0.8, z) * CFrame.Angles(0, r, 0)
	for _, a in { CFrame.Angles(0.7, 0, 0), CFrame.Angles(0, 0, 0.7), CFrame.Angles(0.5, 1.57, -0.6) } do
		B.part(m, V3(0.35, 0.35, 2.6), c * a, "#4a4f57", M.Metal).CastShadow = false
	end
end

local CAMP: { [string]: (Instance, number, number) -> () } = {}
-- milícia: torre de vigia de madeira com telhado vermelho, barracas, fogueira, sacos de areia e sentinela
CAMP.militia = function(m, X, Z)
	local tx, tz = X - 3.4, Z - 2.8
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		B.box(m, 0.35, 7.0, 0.35, tx + c[1] * 1.0, 0, tz + c[2] * 1.0, "#7a5230", M.Wood).CastShadow = false
	end
	B.box(m, 3.0, 0.4, 3.0, tx, 4.4, tz, "#8d6238", M.WoodPlanks)
	B.box(m, 2.8, 0.9, 2.8, tx, 4.8, tz, "#a3763f", M.WoodPlanks)
	B.roof(m, 3.4, 3.4, tx, 7.0, tz, 1.4, "#8d6238", "#b3261e", 0, M.Slate, GOLD)
	tent(m, X + 2.6, Z - 3.0, 0.35, "#8f9a5a")
	tent(m, X + 4.2, Z + 1.6, -0.5, "#b5a874")
	fire(m, X + 0.2, Z + 0.4)
	-- sacos de areia em arco na frente
	for i = -1, 1 do
		local a = 1.9 + i * 0.32
		B.cylH(m, 1.0, 1.8, CFrame.new(X + math.cos(a) * 5.0, 0.45, Z + math.sin(a) * 5.0) * CFrame.Angles(0, -a + math.pi / 2, 0), "#d2bd8e", M.Fabric).CastShadow = false
	end
	Units.place(m, "inf", 1, CFrame.new(X - 2.2, 0, Z + 2.4) * CFrame.Angles(0, 0.6, 0), 0.9)
	A.warBanner(m, X - 5.0, Z + 1.6, 7.5)
end
-- comboio: caminhão de tropa e caminhão-tanque, caixotes, tambores e um giroflex laranja girando
CAMP.convoy = function(m, X, Z)
	for i = 0, 1 do
		local tr = B.truck(m, "#5a6a3e", i == 1 and "tank" or nil)
		tr:PivotTo(CFrame.new(X - 2.6 + i * 5.2, B.lift, Z - 0.6 + i * 1.5) * CFrame.Angles(0, 0.4, 0))
	end
	B.box(m, 1.6, 1.6, 1.6, X - 4.4, 0, Z + 3.4, "#8a6a3a", M.WoodPlanks, 0.3)
	B.box(m, 1.4, 1.4, 1.4, X - 2.8, 0, Z + 4.4, "#7a5a32", M.WoodPlanks, -0.2)
	B.box(m, 1.3, 1.3, 1.3, X - 4.2, 1.6, Z + 3.5, "#9a7a44", M.WoodPlanks, 0.6).CastShadow = false
	for _, d in { { 3.4, 4.6, "#d2453a" }, { 4.6, 3.6, "#f0b429" } } do
		B.cyl(m, 1.2, 1.6, X + d[1], 0, Z + d[2], d[3], M.Metal).CastShadow = false
	end
	B.box(m, 0.3, 3.6, 0.3, X + 1.0, 0, Z + 4.8, "#3a3a36", M.Metal).CastShadow = false
	local beacon = B.box(m, 0.9, 0.6, 0.5, X + 1.0, 3.6, Z + 4.8, "#ff8a1a", M.Neon)
	beacon.CastShadow = false
	local l = Instance.new("PointLight")
	l.Color = Color3.fromHex("#ff9a3a")
	l.Range = 10
	l.Brightness = 1.4
	l.Parent = beacon
	Anim.spin(beacon, 4)
	A.warBanner(m, X + 4.8, Z - 4.4, 7.5)
end
-- casamata: cúpula de concreto com faixas de camuflagem, seteira acesa, metralhadora e holofote girando
CAMP.bunker = function(m, X, Z)
	B.part(m, V3(10, 10, 10), CFrame.new(X, -2, Z), "#a3a196", M.Concrete, Enum.PartType.Ball)
	B.part(m, V3(0.5, 9.4, 9.4), CFrame.new(X, 0.35, Z) * CFrame.Angles(0, 0, math.pi / 2), "#6f7a4c", M.Concrete, Enum.PartType.Cylinder)
	B.part(m, V3(4.4, 4.4, 4.4), CFrame.new(X - 0.6, 2.7, Z - 0.6), "#7d8a5a", M.Concrete, Enum.PartType.Ball)
	B.part(m, V3(3.6, 0.55, 0.4), CFrame.new(X, 1.5, Z + 4.45), "#ffb347", M.Neon).CastShadow = false
	B.part(m, V3(4.2, 0.25, 0.7), CFrame.new(X, 1.95, Z + 4.3), "#5e5c52", M.Concrete)
	local gun = B.cylH(m, 0.6, 4, CFrame.new(X, 1.5, Z) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(-5, 0, 0), "#2a2a2a", M.Metal)
	Anim.sway(gun, CFrame.new(X, 1.5, Z), 0.5, 0.4)
	B.part(m, V3(1.6, 1.6, 1.6), CFrame.new(X + 1.6, 4.9, Z + 0.4), "#5e5c52", M.Metal, Enum.PartType.Ball)
	B.sandbags(m, 9, X, 0, Z + 6.0, 0)
	B.sandbags(m, 5, X + 5.4, 0, Z + 3, 1.1)
	B.sandbags(m, 5, X - 5.4, 0, Z + 3, -1.1)
	local lx, lz = X + 4.6, Z - 3.6
	B.box(m, 0.3, 5, 0.3, lx, 0, lz, "#3a3a36", M.Metal)
	local lampP = B.cylH(m, 0.9, 1, CFrame.new(lx, 5.2, lz) * CFrame.new(0.4, 0, 0), "#e8e4d4", M.Metal)
	local glow = B.part(m, V3(0.1, 0.8, 0.8), CFrame.new(lx + 0.92, 5.2, lz) * CFrame.Angles(0, 0, math.pi / 2), "#fff3c4", M.Neon, Enum.PartType.Cylinder)
	glow.CastShadow = false
	for _, q in { lampP, glow } do
		Anim.orbit(q, CFrame.new(lx, 5.2, lz), 0.8)
	end
	A.warBanner(m, X - 4.4, Z - 3.4, 7.5)
end
-- colosso: tanque gigante, ouriços antitanque, fogueira e fumaça do escapamento
CAMP.colossus = function(m, X, Z)
	Units.place(m, "tnk", 3, CFrame.new(X, 0, Z) * CFrame.Angles(0, 0.5, 0), 1.9)
	local ex = B.part(m, V3(0.6, 0.6, 0.6), CFrame.new(X - 3.4, 3.0, Z - 2.6), "#2a2a2a", M.Metal)
	ex.Transparency = 1
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(70, 66, 60)
	smoke.Opacity = 0.25
	smoke.RiseVelocity = 4
	smoke.Size = 2
	smoke.Parent = ex
	hedgehog(m, X + 5.6, Z + 3.6, 0.3)
	hedgehog(m, X - 5.4, Z + 3.2, -0.4)
	fire(m, X + 4.6, Z - 3.6)
	A.warBanner(m, X - 6.0, Z - 4.6, 8.5)
end
-- acampamento inimigo montado por código (quando o modelo do Blender ainda não foi enviado)
function A.camp(m: Instance, p: Vector3, kind: string)
	local d = kind == "colossus" and 18 or 15
	local h = A.threat(m, p, d)
	local fn = CAMP[kind] or CAMP.militia
	lifted(h, function()
		fn(m, p.X, p.Z)
	end)
	-- paliçada de estacas pontudas inclinadas para fora no fundo do acampamento
	local r = d / 2 + 0.6
	for i = 0, 5 do
		local a = math.pi + 0.35 + i / 5 * (math.pi - 0.7)
		local x, z = p.X + math.cos(a) * r, p.Z + math.sin(a) * r
		local stake = B.part(m, V3(0.55, 2.8, 0.55), CFrame.lookAt(V3(x, 1.1, z), V3(p.X, 1.1, p.Z)) * CFrame.Angles(0.35, 0, 0), i % 2 == 0 and "#7a5230" or "#6a4426", M.Wood)
		stake.CastShadow = false
	end
end

-- ---------- nuvens de desenho ----------
-- nuvem fofa: bolas brancas por cima e base achatada levemente azulada (dois discos e duas bolas).
-- Monta na origem e devolve as peças com o deslocamento e a rotação de cada uma (quem chama anima).
export type Puff = { p: Part, off: Vector3, rot: CFrame }
function A.cloud(m: Instance, s: number): { Puff }
	local out: { Puff } = {}
	local DISK = CFrame.Angles(0, 0, math.pi / 2)
	local function add(d: number, x: number, y: number, z: number, col: string, disk: boolean)
		local size = if disk then V3(5 * s, d * s, d * s) else V3(d * s, d * s, d * s)
		local pt = B.part(m, size, CFrame.new(), col, M.SmoothPlastic, if disk then Enum.PartType.Cylinder else Enum.PartType.Ball)
		pt.Transparency = 0.08
		pt.CanQuery = false
		pt.CanTouch = false
		pt.CastShadow = not disk
		table.insert(out, { p = pt, off = V3(x, y, z) * s, rot = if disk then DISK else CFrame.new() })
	end
	add(26, -11, -4, 0, "#d3e2f4", true)
	add(26, 11, -4, 1, "#d3e2f4", true)
	add(17, -19, 2, 2, "#e6eefa", false)
	add(17, 19, 2, -1, "#e6eefa", false)
	add(22, -8, 7, 1, "#ffffff", false)
	add(28, 4, 10, -1, "#ffffff", false)
	add(19, 14, 6, 3, "#ffffff", false)
	return out
end

return A
