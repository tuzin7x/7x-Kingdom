-- 7x Kingdom — modelos caprichados do mapa-múndi: castelos que crescem com o QG (em cima de um
-- platô de pedra), bolha de escudo, Fortes, muralha da Capital, pontos de recurso e inimigos.
-- Poucas peças grandes e bem pintadas (o mapa tem muitos objetos e roda no celular).
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Castle = require(script.Parent:WaitForChild("Castle"))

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

-- ---------- pontos de recurso: um disco de chão na cor do recurso e uma silhueta marcante ----------
-- chão de um ponto do mapa: ilhota com barranco de terra, borda de grama, pedras e moitas em volta
-- (igual aos modelos do Blender). As posições saem do lugar no mapa: sempre iguais para o mesmo ponto.
local function pad(m: Instance, p: Vector3, d: number, col: string)
	A.disk(m, d + 1.4, p.X, -0.12, p.Z, "#6e5236", M.Ground, 0.2)
	A.disk(m, d + 0.6, p.X, -0.04, p.Z, "#6f9a45", M.Grass, 0.16)
	A.disk(m, d, p.X, 0, p.Z, col, M.Ground, 0.14)
	local seed = (p.X * 0.37 + p.Z * 0.61) % 6.283
	for i = 0, 5 do
		local a = seed + i * 1.047 + (i % 2) * 0.3
		local r = d / 2 + 0.35
		local x, z = p.X + math.cos(a) * r, p.Z + math.sin(a) * r
		if i % 2 == 0 then
			local k = 0.8 + (i % 3) * 0.25
			B.ball(m, 1.3 * k, x, 0.05, z, "#8d8a82", M.Rock).CastShadow = false
		else
			B.ball(m, 1.5, x, -0.1, z, "#4f7d3a", M.Grass).CastShadow = false
		end
	end
end
A.pad = pad
function A.node(m: Instance, p: Vector3, res: string)
	local X, Z = p.X, p.Z
	if res == "food" then
		-- fazenda: trigal com sulcos, terra arada, celeiro vermelho, silo e fardos de feno
		pad(m, p, 15, "#a88f4e")
		B.box(m, 6.4, 0.3, 4.4, X - 3.4, 0, Z - 1.6, "#dcb648", M.Grass).CastShadow = false
		B.box(m, 6.4, 0.3, 4.4, X - 3.4, 0, Z + 2.9, "#c9a23e", M.Grass).CastShadow = false
		B.box(m, 5, 0.26, 4.4, X + 3.2, 0, Z + 3.6, "#7a5a36", M.Ground)
		B.box(m, 4, 3.6, 5.2, X + 3, 0, Z - 2.4, "#b0352a", M.WoodPlanks)
		B.gable(m, 5.6, 4.4, X + 3, 3.6, Z - 2.4, "#3e3a34", M.Slate, math.pi / 2)
		B.box(m, 2, 2.4, 0.2, X + 3, 0, Z + 0.25, "#f3ecd6", M.WoodPlanks)
		B.cyl(m, 2.4, 6.4, X + 6, 0, Z - 4.4, "#d8d2c2", M.Metal)
		B.ball(m, 2.4, X + 6, 6.4, Z - 4.4, "#8a3b2a", M.Slate)
		for i = 0, 1 do
			local bale = B.cylH(m, 1.5, 1.3, CFrame.new(X - 5 + i * 2.2, 1.05, Z + 6.2) * CFrame.Angles(0, 0.4 * i, 0), "#e2c25a", M.Fabric)
			bale.CastShadow = false
		end
	elseif res == "steel" then
		-- ferro-velho: montes de sucata, carcaça de carro, vigas e guindaste de ímã balançando
		pad(m, p, 15, "#6a6a66")
		A.wedge(m, Vector3.new(6, 3.2, 4), CFrame.new(X - 2.4, 1.6, Z + 1) * CFrame.Angles(0, 0.4, 0), "#7a5a40", M.CorrodedMetal)
		A.wedge(m, Vector3.new(5, 2.4, 3.6), CFrame.new(X - 1.6, 1.2, Z - 2.6) * CFrame.Angles(0, math.pi + 0.3, 0), "#6b6f72", M.CorrodedMetal)
		B.box(m, 3.6, 1.2, 2, X + 2.4, 0, Z + 3.4, "#8a4a2a", M.CorrodedMetal, 0.5)
		B.box(m, 2, 0.9, 1.8, X + 2.2, 1.2, Z + 3.5, "#6a3a22", M.CorrodedMetal, 0.5)
		-- pneus empilhados e tambores coloridos: sucata que se reconhece de longe
		for k = 0, 2 do
			B.cyl(m, 1.6, 0.5, X - 5.4, k * 0.5, Z + 4.4, "#1e1e1e", M.Rubber).CastShadow = false
		end
		B.cyl(m, 1.1, 1.6, X + 5.6, 0, Z + 0.6, "#c8322b", M.Metal).CastShadow = false
		B.cyl(m, 1.1, 1.6, X + 5.4, 0, Z + 1.9, "#2f6fb0", M.Metal).CastShadow = false
		B.cylH(m, 0.9, 5, CFrame.new(X - 2.6, 3.3, Z + 0.6) * CFrame.Angles(0, 0.7, 0.35), "#8a8f94", M.Metal).CastShadow = false
		-- pilha de lingotes de aço brilhantes e forno aceso (a parte "boa" do ferro-velho)
		for row = 0, 2 do
			for i = 0, 2 - row do
				B.box(m, 0.9, 0.55, 2.6, X - 5.6 + i * 1.0 + row * 0.5, row * 0.55, Z - 0.6, "#b9c3cc", M.Metal, 0.1).CastShadow = false
			end
		end
		B.cyl(m, 2.4, 2.6, X + 0.2, 0, Z + 5.6, "#5b4a40", M.Brick)
		B.cyl(m, 2.6, 0.4, X + 0.2, 2.6, Z + 5.6, "#3a3a36", M.Metal)
		B.cyl(m, 0.8, 2.4, X + 0.2, 3.0, Z + 5.6, "#3a3a36", M.Metal)
		local mouth = B.part(m, Vector3.new(1.2, 0.9, 0.3), CFrame.new(X + 0.2, 0.9, Z + 6.85), "#ff8a2a", M.Neon)
		mouth.CastShadow = false
		local fl = Instance.new("PointLight")
		fl.Color = Color3.fromHex("#ff9a4a")
		fl.Range = 10
		fl.Brightness = 1.6
		fl.Parent = mouth
		-- guindaste amarelo
		local cx, cz = X + 3.6, Z - 2.6
		B.box(m, 1.2, 8, 1.2, cx, 0, cz, "#e0b020", M.Metal)
		local piv = CFrame.new(cx, 8.3, cz)
		local boom = B.part(m, Vector3.new(0.7, 0.7, 7), piv * CFrame.new(0, 0, 2.6), "#e0b020", M.Metal)
		local cable = B.part(m, Vector3.new(0.12, 3.4, 0.12), piv * CFrame.new(0, -1.7, 5.6), "#2a2a2a", M.Metal)
		local mag = B.part(m, Vector3.new(0.6, 2, 2), piv * CFrame.new(0, -3.6, 5.6) * CFrame.Angles(0, 0, math.pi / 2), "#3a3a36", M.Metal, Enum.PartType.Cylinder)
		local ph = math.random() * 6
		for _, q in { boom, cable, mag } do
			q.CastShadow = false
			Anim.sway(q, piv, 0.6, 0.5, ph)
		end
	elseif res == "oil" then
		-- campo de petróleo: torre de perfuração, bomba balançando, tanques e o queimador aceso
		pad(m, p, 13.5, "#4a4034")
		B.pumpjack(m, X - 1.2, Z + 2.2, 0.9, 0.2)
		-- torre de perfuração: quatro pernas inclinadas, plataforma e coroa
		local dx, dz, H = X - 3.4, Z - 3.2, 10
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			local a = Vector3.new(dx + c[1] * 1.6, 0, dz + c[2] * 1.6)
			local b = Vector3.new(dx + c[1] * 0.35, H, dz + c[2] * 0.35)
			B.part(m, Vector3.new(0.3, 0.3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), "#9a3a2a", M.Metal)
		end
		B.box(m, 1.2, 0.8, 1.2, dx, H, dz, "#5b5f63", M.Metal)
		B.cyl(m, 3.2, 3.8, X + 4, 0, Z + 1, "#e2ded3", M.Metal)
		B.cyl(m, 3.3, 0.6, X + 4, 2.6, Z + 1, "#c8322b", M.SmoothPlastic)
		local flare = B.cyl(m, 0.5, 6, X + 4.4, 0, Z - 4.4, "#3a3a36", M.Metal)
		local f = Instance.new("Fire")
		f.Size = 2.4
		f.Heat = 8
		f.Color = Color3.fromHex("#ff8a2a")
		f.SecondaryColor = Color3.fromHex("#ffd36b")
		f.Parent = flare
	else
		-- mina de ouro: morro de rocha com boca escorada, trilhos e vagonete cheio de pepitas
		pad(m, p, 15, "#b8963e")
		-- morro arredondado (bolas meio enterradas) com tufos de grama no alto
		B.ball(m, 9, X - 0.8, -0.6, Z - 3.2, "#8a7560", M.Rock)
		B.ball(m, 6.4, X + 3.4, -0.8, Z - 2.6, "#7a6652", M.Rock)
		B.ball(m, 5.2, X - 4.4, -1, Z - 1.8, "#937e66", M.Rock)
		B.ball(m, 3.6, X - 1.6, 3.2, Z - 4.4, "#6fa046", M.Grass).CastShadow = false
		B.ball(m, 2.6, X + 3, 1.8, Z - 3.6, "#7cb04e", M.Grass).CastShadow = false
		-- pepitas brilhando na encosta
		for k = 0, 4 do
			local a = k * 1.3
			B.ball(m, 0.7, X - 0.8 + math.cos(a) * 3.6, 1.4 + (k % 3) * 0.8, Z - 3.2 + math.sin(a) * 1.5 + 2, "#ffd84a", M.Foil).CastShadow = false
		end
		B.box(m, 2.6, 2.8, 0.5, X - 0.4, 0, Z + 0.5, "#141210", M.SmoothPlastic)
		for _, sx in { -1.6, 0.8 } do
			B.box(m, 0.45, 3.2, 0.45, X + sx, 0, Z + 0.8, "#6b4a2a", M.Wood)
		end
		B.box(m, 3.4, 0.5, 0.55, X - 0.4, 3.2, Z + 0.8, "#6b4a2a", M.Wood)
		B.box(m, 1.4, 0.16, 6, X - 0.4, 0, Z + 4, "#5b5f63", M.Metal).CastShadow = false
		B.box(m, 1.8, 1.2, 2.2, X - 0.4, 0.3, Z + 4.4, "#4a4e52", M.Metal)
		local heap = B.ball(m, 2, X - 0.4, 1.7, Z + 4.4, "#ffd84a", M.Foil)
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = Color3.fromHex("#ffe69a")
		sp.Parent = heap
		-- lanterna na boca da mina
		local lan = B.part(m, Vector3.new(0.6, 0.6, 0.6), CFrame.new(X - 0.4, 2.7, Z + 1.2), "#ffd27a", M.Neon, Enum.PartType.Ball)
		lan.CastShadow = false
	end
end
-- chão dos inimigos: terra queimada com aro vermelho (dá para reconhecer de longe)
function A.threat(m: Instance, p: Vector3, d: number)
	A.disk(m, d, p.X, 0, p.Z, "#8a2a1e", M.Slate, 0.14)
	A.disk(m, d - 1.2, p.X, 0.02, p.Z, "#4e4030", M.Ground, 0.14)
end

return A
