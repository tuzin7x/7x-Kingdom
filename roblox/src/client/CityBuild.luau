-- 7x Kingdom — modelos 3D dos edifícios da base.
-- A câmera olha de +X/+Z para o centro, então as fachadas ficam viradas para +Z (sul) e +X (leste).
-- Cada edifício muda de visual em 5 estágios (níveis 1-4, 5-9, 10-14, 15-19, 20+).
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local M = Enum.Material

local BUILD = {}

local function tier(lvl: number): number
	return lvl >= 20 and 5 or lvl >= 15 and 4 or lvl >= 10 and 3 or lvl >= 5 and 2 or 1
end
local function grow(lvl: number): number
	return 1 + math.min(lvl, 25) * 0.025
end
BUILD.tier = tier

-- paleta comum (cores vivas mas harmônicas)
local P = {
	stoneD = "#77716a", stone = "#a39b88", pave = "#c9c1ab",
	cream = "#f0e2bf", creamD = "#d9c595", white = "#fbf6e8", gold = "#e9b949",
	blue = "#3a6cb5", blueD = "#2b528c", red = "#c2412f", terra = "#c9603c", green = "#4d7b45",
	olive = "#6b7a45", oliveD = "#4f5a33", brick = "#a4503a", wood = "#7a5534", woodD = "#553a24",
	steel = "#5d6670", dark = "#262a30",
}

-- base de pedra do lote: rodapé escuro, bloco de pedra e calçamento por cima (topo em y = 1.1)
local function pad(m, x, z, w, d, col: string?)
	B.box(m, w * 0.98, 0.5, d * 0.98, x, 0, z, P.stoneD, M.Slate)
	B.box(m, w * 0.95, 0.62, d * 0.95, x, 0.4, z, col or P.stone, M.Cobblestone)
	B.box(m, w * 0.9, 0.1, d * 0.9, x, 1.0, z, P.pave, M.Pavement)
end
-- chão de terra batida com meio-fio de pedra (prédios rurais/militares; topo em y = 0.9)
local function yard(m, x, z, w, d, col: string)
	B.box(m, w * 0.98, 0.45, d * 0.98, x, 0, z, P.stoneD, M.Slate)
	B.box(m, w * 0.94, 0.5, d * 0.94, x, 0.4, z, col, M.Ground)
end
-- janela com moldura numa face: cf aponta para fora da parede (+Z local)
local function win(m, cf: CFrame, w: number, h: number, frame: string?)
	local f = B.part(m, Vector3.new(w + 0.4, h + 0.4, 0.16), cf, frame or P.white, M.SmoothPlastic)
	f.CastShadow = false
	local g = B.part(m, Vector3.new(w, h, 0.2), cf * CFrame.new(0, 0, 0.04), "#2b3a4c", M.Glass)
	g.CastShadow = false
	if math.random() < 0.7 then
		B.lit(g)
	end
end
-- fileira de janelas na face +Z (rot = 0) ou +X (rot = math.pi/2) de um bloco centrado em (x, z):
-- uma faixa de moldura contínua (peitoril e verga) e os vidros por cima, gasta n+1 peças
local function windowRow(m, x, z, face: number, span: number, y: number, n: number, rot: number, w: number?, h: number?, frame: string?)
	local ww, hh = w or 1.3, h or 1.7
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, rot, 0)
	local band = B.part(m, Vector3.new(span, hh + 0.5, 0.14), base * CFrame.new(0, y, face - 0.02), frame or P.white, M.SmoothPlastic)
	band.CastShadow = false
	for i = 1, n do
		local ox = -span / 2 + (i - 0.5) * span / n
		local g = B.part(m, Vector3.new(ww, hh, 0.2), base * CFrame.new(ox, y, face + 0.04), "#2b3a4c", M.Glass)
		g.CastShadow = false
		if math.random() < 0.7 then
			B.lit(g)
		end
	end
end
-- bloco com rodapé e cornija (beiral); deck = laje do terraço por dentro da cornija (telhado plano)
-- devolve a altura do topo da cornija
local function body(m, sx, sy, sz, x, y, z, col, mat, trim: string?, foot: string?, deck: string?)
	B.box(m, sx, sy, sz, x, y, z, col, mat)
	B.box(m, sx + 0.3, 0.7, sz + 0.3, x, y, z, foot or P.stoneD, M.Slate)
	B.box(m, sx + 0.7, 0.5, sz + 0.7, x, y + sy, z, trim or P.white, M.SmoothPlastic)
	if deck then
		local dk = B.box(m, sx - 0.5, 0.12, sz - 0.5, x, y + sy + 0.45, z, deck, M.Concrete)
		dk.CastShadow = false
	end
	return y + sy + 0.5
end
local function door(m, cf: CFrame, w: number, h: number, col: string?, frame: string?)
	if frame then
		local f = B.part(m, Vector3.new(w + 0.6, h + 0.4, 0.18), cf * CFrame.new(0, (h + 0.4) / 2, -0.04), frame, M.SmoothPlastic)
		f.CastShadow = false
	end
	local p = B.part(m, Vector3.new(w, h, 0.25), cf * CFrame.new(0, h / 2, 0.02), col or "#3a2a1e", M.Wood)
	p.CastShadow = false
end
-- cantoneiras (pilastras) nas quinas visíveis de um bloco centrado em (x, z)
local function pilasters(m, sx, sz, sy, x, y, z, col)
	for _, c in { { -1, 1 }, { 1, 1 }, { 1, -1 } } do
		B.box(m, 0.7, sy, 0.7, x + c[1] * sx / 2, y, z + c[2] * sz / 2, col, M.SmoothPlastic)
	end
end
-- relógio na fachada (cf na face, +Z para fora)
local function clock(m, cf: CFrame, dia: number)
	B.part(m, Vector3.new(0.2, dia + 0.5, dia + 0.5), cf * CFrame.Angles(0, math.pi / 2, 0), P.gold, M.Metal, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.2, dia, dia), cf * CFrame.new(0, 0, 0.08) * CFrame.Angles(0, math.pi / 2, 0), "#fbf8ee", M.SmoothPlastic, Enum.PartType.Cylinder)
	local h1 = B.part(m, Vector3.new(0.22, dia * 0.4, 0.1), cf * CFrame.new(0, dia * 0.17, 0.22), "#1d1d1d", M.SmoothPlastic)
	h1.CastShadow = false
	local h2 = B.part(m, Vector3.new(dia * 0.3, 0.22, 0.1), cf * CFrame.new(dia * 0.13, 0, 0.23), "#1d1d1d", M.SmoothPlastic)
	h2.CastShadow = false
end
local function smoke(p: BasePart, size: number, dark: boolean?)
	local s = Instance.new("Smoke")
	s.Color = dark and Color3.fromRGB(70, 70, 72) or Color3.fromRGB(200, 200, 200)
	s.Size = size
	s.RiseVelocity = 5
	s.Opacity = dark and 0.18 or 0.1
	s.Parent = p
end
-- chaminé de tijolo com faixas branca e vermelha perto do topo
local function chimney(m, x, y, z, h, d, col: string?)
	local c = B.cyl(m, d, h, x, y, z, col or "#9a4a36", M.Brick)
	B.cyl(m, d + 0.15, 0.7, x, y + h - 2.6, z, P.white, M.SmoothPlastic)
	B.cyl(m, d + 0.15, 0.7, x, y + h - 1.9, z, P.red, M.SmoothPlastic)
	B.cyl(m, d + 0.6, 0.6, x, y + h - 0.6, z, "#3a302a", M.Brick)
	smoke(c, d * 1.2, true)
	return c
end

-- ===================== Quartel-General =====================
-- palácio de governo: terraço com escadaria, pórtico de colunas com frontão, torre do relógio
-- com telhado em cruz, alas com oitão para a frente (2+), torreões de cúpula azul (3+),
-- emblema dourado e holofotes (4+), cúpula dourada e antena de rádio (5)
BUILD.hq = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d)
	-- terraço de pedra clara e escadaria para +Z
	local ty0 = 2.0
	B.box(m, w * 0.88, ty0 - 1.1, d * 0.66, x, 1.1, z - d * 0.07, "#cfc6ae", M.Limestone)
	local front = z - d * 0.07 + d * 0.33
	for i = 0, 2 do
		B.box(m, 7.6 - i * 0.4, 0.3 * (i + 1), 0.95, x, 1.1, front + 2.4 - i * 0.95, "#ece5d2", M.Marble)
	end
	for _, sx in { -1, 1 } do
		B.box(m, 1.3, 1.5, 2.8, x + sx * 4.5, 1.1, front + 1.3, "#cfc6ae", M.Limestone)
		if t >= 2 then
			B.ball(m, 1.1, x + sx * 4.5, 3.1, front + 1.3, P.gold, M.Metal)
		end
	end
	-- bloco principal
	local bw, bd, bh = 12, 8, 6.4 * k
	local zc = z - 2.2
	local top = body(m, bw, bh, bd, x, ty0, zc, P.cream, M.Limestone, P.white, P.creamD)
	B.box(m, bw + 0.2, 0.35, bd + 0.2, x, ty0 + bh * 0.52, zc, P.white, M.SmoothPlastic)
	pilasters(m, bw, bd, bh, x, ty0, zc, P.white)
	B.roof(m, bw + 0.2, bd + 0.2, x, top, zc, 3, P.cream, P.blue, 0, M.Slate, P.white)
	for _, sx in { -1, 1 } do
		windowRow(m, x + sx * 4.1, zc, bd / 2 + 0.08, 3.2, ty0 + bh * 0.28, 2, 0, 1.1, 1.7)
		windowRow(m, x + sx * 4.1, zc, bd / 2 + 0.08, 3.2, ty0 + bh * 0.76, 2, 0, 1.1, 1.7)
	end
	windowRow(m, x, zc, bw / 2 + 0.08, bd * 0.75, ty0 + bh * 0.28, 3, math.pi / 2, 1.1, 1.7)
	windowRow(m, x, zc, bw / 2 + 0.08, bd * 0.75, ty0 + bh * 0.76, 3, math.pi / 2, 1.1, 1.7)
	door(m, CFrame.new(x, ty0, zc + bd / 2 + 0.1), 2.2, 3.4, "#5a3a22", P.gold)
	-- pórtico: 4 colunas, entablamento e frontão triangular virado para +Z
	local pz = zc + bd / 2 + 1.5
	for i = 0, 3 do
		B.cyl(m, 0.95, bh - 0.5, x - 2.55 + i * 1.7, ty0, pz, P.white, M.Marble)
	end
	B.box(m, 7, 0.9, 3.4, x, ty0 + bh - 0.5, pz - 0.9, "#ece5d2", M.Marble)
	B.roof(m, 3.6, 7.4, x, ty0 + bh + 0.4, pz - 0.9, 2.3, P.white, P.blue, math.pi / 2, M.Slate, P.white)
	if t >= 4 then
		B.part(m, Vector3.new(0.3, 1.5, 1.5), CFrame.new(x, ty0 + bh + 1.2, pz + 0.95) * CFrame.Angles(0, math.pi / 2, 0), P.gold, M.Foil, Enum.PartType.Cylinder)
	end
	-- torre do relógio (atravessa o telhado)
	local ts = 5
	local tz = zc - 0.6
	local th = 6 * k + t * 1
	local tTop = body(m, ts, th, ts, x, top, tz, P.cream, M.Limestone, P.white, P.creamD)
	pilasters(m, ts, ts, th, x, top, tz, P.white)
	for _, f in { { 0, ts / 2 + 0.1, 0 }, { ts / 2 + 0.1, 0, math.pi / 2 } } do
		local cf = CFrame.new(x + f[1], 0, tz + f[2]) * CFrame.Angles(0, f[3], 0)
		clock(m, cf + Vector3.new(0, tTop - 2.4, 0), 2.8)
		B.banner(m, cf + Vector3.new(0, tTop - 4.4, 0.05), 1.7, math.max(2.4, th - 7.2), "#b8322b", P.gold, true)
	end
	local peak
	if t >= 5 then
		-- cúpula dourada sobre tambor
		B.cyl(m, ts + 0.2, 1.2, x, tTop, tz, P.white, M.Marble)
		B.part(m, Vector3.new(ts, ts, ts), CFrame.new(x, tTop + 1.2, tz), P.gold, M.Foil, Enum.PartType.Ball)
		peak = tTop + 1.2 + ts / 2 - 0.2
		B.spire(m, x, peak, tz, 2)
		peak += 2
	else
		B.crossRoof(m, ts + 0.6, x, tTop, tz, 3.4, P.cream, P.blue, M.Slate, P.white)
		peak = tTop + 3.6
	end
	B.natFlag(m, x, peak, tz, 5, "#8b3a2b")
	-- alas laterais com oitão para a frente (estágio 2+)
	if t >= 2 then
		local ww, wd, wh = 4.6, 6.6, bh * 0.8
		for _, sx in { -1, 1 } do
			local wx = x + sx * (bw / 2 + ww / 2)
			local wz = zc + 0.5
			local wTop = body(m, ww, wh, wd, wx, ty0, wz, P.cream, M.Limestone, P.white, P.creamD)
			B.roof(m, wd + 0.2, ww + 0.2, wx, wTop, wz, 2.4, P.cream, P.blue, math.pi / 2, M.Slate, P.white)
			windowRow(m, wx, wz, wd / 2 + 0.08, 3, ty0 + wh * 0.3, 2, 0, 1, 1.6)
			B.banner(m, CFrame.new(wx, wTop - 0.6, wz + wd / 2 + 0.08), 1.3, wh * 0.38, "#b8322b", P.gold, true)
			if sx > 0 then
				windowRow(m, wx, wz, ww / 2 + 0.08, wd * 0.6, ty0 + wh * 0.3, 2, math.pi / 2, 1, 1.6)
			end
			if t >= 4 then
				B.part(m, Vector3.new(0.3, 1.2, 1.2), CFrame.new(wx, wTop + 0.8, wz + wd / 2 + 0.25) * CFrame.Angles(0, math.pi / 2, 0), P.gold, M.Foil, Enum.PartType.Cylinder)
			end
			-- torreão redondo com cúpula azul (estágio 3+)
			if t >= 3 then
				local rx, rz = wx + sx * (ww / 2), wz + wd / 2
				B.cyl(m, 2.6, wh + 2.4, rx, ty0, rz, P.cream, M.Limestone)
				B.cyl(m, 3.1, 0.6, rx, ty0 + wh + 2, rz, P.white, M.SmoothPlastic)
				B.part(m, Vector3.new(2.8, 2.8, 2.8), CFrame.new(rx, ty0 + wh + 2.7, rz), P.blue, M.Metal, Enum.PartType.Ball)
				B.cyl(m, 0.3, 1.6, rx, ty0 + wh + 3.9, rz, P.gold, M.Metal)
			end
		end
	end
	-- mastros na frente
	for _, sx in { -1, 1 } do
		B.flag(m, x + sx * 9.6, 1.1, z + d * 0.4, 9 + t, sx < 0 and "#b8322b" or "#2f5d9a")
	end
	-- estágio 3+: canteiros floridos e canhões cerimoniais no terraço
	if t >= 3 then
		for _, sx in { -1, 1 } do
			B.box(m, 3.4, 0.7, 2, x + sx * 6.6, 1.1, front + 1.6, P.green, M.Grass)
			B.box(m, 2.8, 0.25, 1.4, x + sx * 6.6, 1.8, front + 1.6, "#e0566a", M.Grass)
			B.cylH(m, 0.6, 2.8, CFrame.new(x + sx * 6.2, ty0 + 0.7, front - 1) * CFrame.Angles(0, -math.pi / 2, math.rad(15)), "#3a3a36", M.Metal)
		end
	end
	-- estágio 4+: holofotes nos cantos do terraço
	if t >= 4 then
		for _, sx in { -1, 1 } do
			local hx, hz = x + sx * 9.8, front - 0.6
			B.cyl(m, 0.4, 3.2, hx, ty0, hz, "#3a3a36", M.Metal)
			local lamp = B.part(m, Vector3.new(1.1, 1.1, 1.5), CFrame.new(hx, ty0 + 3.6, hz), "#fff2c2", M.Neon)
			Anim.sway(lamp, CFrame.new(hx, ty0 + 3.6, hz), 1.2, 0.4)
		end
	end
	-- estágio 5: antena de rádio no telhado
	if t >= 5 then
		for i = 0, 3 do
			B.box(m, 0.8 - i * 0.15, 3, 0.8 - i * 0.15, x + 4.4, top + 1 + i * 3, zc - 2.2, "#b0b0aa", M.Metal)
		end
		B.ball(m, 0.7, x + 4.4, top + 13.3, zc - 2.2, "#ff3b2f", M.Neon)
	end
end

-- ===================== Fortificação (muralha) =====================
-- baluarte de arenito igual à muralha (ameias, estandarte azul), torre de canhão girando no topo,
-- sacos de areia e arame farpado; holofote (2+), torreão redondo (3+), antiaéreo (4+)
local SAND, SAND_DK, SAND_BASE = "#d9b382", "#c39a66", "#a8946f"
BUILD.defense = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	pad(m, x, z, w, d, "#8f8a7c")
	local bw, bd, bh = w * 0.66, d * 0.6, 4 + t * 0.3
	local bx = x - w * 0.08
	local top = body(m, bw, bh, bd, bx, 1.1, z, SAND, M.Sandstone, SAND_DK, SAND_BASE, "#8f8a7c")
	B.merlons(m, bw + 0.4, bd + 0.4, bx, top, z, SAND, M.Sandstone, 2.4)
	-- portão escuro e estandarte azul na face +X
	local fx = bx + bw / 2 + 0.08
	door(m, CFrame.new(fx, 1.1, z + bd * 0.2) * CFrame.Angles(0, math.pi / 2, 0), 1.8, 2.4, "#3a2a1e", SAND_DK)
	B.banner(m, CFrame.new(fx, top - 0.7, z - bd * 0.18) * CFrame.Angles(0, math.pi / 2, 0), 1.5, bh * 0.5, "#2f5d9a", P.gold)
	-- seteira na frente (+Z)
	B.box(m, 1.6, 0.5, 0.2, bx, 1.1 + bh * 0.62, z + bd / 2 + 0.02, "#16181a", M.SmoothPlastic)
	-- sacos de areia na frente
	for i = -1, 1 do
		B.sandbags(m, d * 0.26, x + w * 0.43, 1.1, z + i * d * 0.31, math.pi / 2)
	end
	-- torre de canhão que gira devagar
	local tx, tz = bx, z - d * 0.04
	local ty = top
	local base = B.cyl(m, 4.2, 1.2, tx, ty, tz, "#56603e", M.Metal)
	local ring = B.cyl(m, 4.5, 0.3, tx, ty + 1.2, tz, P.gold, M.Metal)
	local dome = B.part(m, Vector3.new(3.6, 2.5, 3.6), CFrame.new(tx, ty + 1.6, tz), "#5c6b4a", M.Metal, Enum.PartType.Ball)
	local guns = {}
	for i = 1, (t >= 3 and 2 or 1) do
		local off = t >= 3 and (i == 1 and -0.5 or 0.5) or 0
		table.insert(guns, B.cylH(m, 0.45, 4.5 + t * 0.4, CFrame.new(tx + 3, ty + 1.8, tz + off), "#2a2a2a", M.Metal))
	end
	local piv = CFrame.new(tx, ty, tz)
	for _, p in { base, ring, dome, table.unpack(guns) } do
		Anim.sway(p, piv, 0.6, 0.3, 1)
	end
	-- arame farpado
	for i = 0, 3 do
		B.cyl(m, 0.25, 2.2, x + w * 0.48, 1.1, z - d * 0.45 + i * d * 0.3, "#5a4a3a", M.Wood)
	end
	local wire = B.box(m, 0.12, 0.12, d * 0.92, x + w * 0.48, 2.6, z, "#9a9a9a", M.Metal)
	wire.CastShadow = false
	-- holofote (estágio 2+)
	if t >= 2 then
		local lx, lz = x - w * 0.32, z + d * 0.4
		B.cyl(m, 0.4, 5.4, lx, 1.1, lz, "#3a3a36", M.Metal)
		B.box(m, 1.6, 0.3, 1.6, lx, 6.5, lz, "#3a3a36", M.Metal)
		local l = B.part(m, Vector3.new(1, 1, 1.4), CFrame.new(lx, 7.4, lz), "#fff2c2", M.Neon)
		Anim.sway(l, CFrame.new(lx, 7.4, lz), 1.4, 0.5)
	end
	-- torreão redondo de arenito com bandeira (estágio 3+)
	if t >= 3 then
		local rx, rz = bx + bw / 2, z - bd / 2
		B.cyl(m, 3.2, bh + 2.2, rx, 1.1, rz, SAND, M.Sandstone)
		B.cyl(m, 3.8, 0.7, rx, 1.1 + bh + 1.8, rz, SAND_DK, M.Sandstone)
		B.natFlag(m, rx, 1.1 + bh + 2.5, rz, 5, "#8b3a2b")
	else
		B.natFlag(m, x - w * 0.36, 1.1, z - d * 0.42, 7 + t, "#8b3a2b")
	end
	-- antiaéreo no fundo (estágio 4+)
	if t >= 4 then
		B.cyl(m, 2.6, 0.6, bx - bw * 0.2, ty, z - d * 0.22, "#4f5a3a", M.Metal)
		B.cylH(m, 0.35, 3, CFrame.new(bx - bw * 0.2 + 1.3, ty + 1.3, z - d * 0.22) * CFrame.Angles(0, 0, math.rad(35)), "#2a2a2a", M.Metal)
	end
end

-- ===================== Fazenda =====================
-- celeiro vermelho com arremates brancos, silos de cúpula, canteiros, cerca, fardos de feno
BUILD.farm = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	yard(m, x, z, w, d, "#7a6a45")
	-- canteiros de trigo e verduras (fundo e esquerda)
	local cols = { "#e2bf4a", "#7fb043", "#d9a93a", "#93b84a" }
	for i = 0, 3 do
		B.box(m, w * 0.46, 0.55 + (i % 2) * 0.3, d * 0.15, x - w * 0.22, 0.9, z - d * 0.36 + i * d * 0.2, cols[i % 4 + 1], M.Grass)
	end
	-- cerca branca na frente e no lado
	local fx, fz = x + w * 0.46, z + d * 0.46
	local ra = B.box(m, w * 0.9, 0.5, 0.18, x, 1.5, fz, P.white, M.Wood)
	ra.CastShadow = false
	local rb = B.box(m, 0.18, 0.5, d * 0.9, fx, 1.5, z, P.white, M.Wood)
	rb.CastShadow = false
	B.box(m, 0.4, 1.6, 0.4, fx, 0.9, fz, P.white, M.Wood)
	-- celeiro: oitão para a frente (+Z)
	local bx, bz = x + w * 0.22, z + d * 0.14
	local bw, bd, bh = 6, 7, 4.2 * k
	B.box(m, bw, bh, bd, bx, 0.9, bz, "#b8392b", M.WoodPlanks)
	B.box(m, bw + 0.3, 0.6, bd + 0.3, bx, 0.9, bz, P.stoneD, M.Slate)
	pilasters(m, bw, bd, bh, bx, 0.9, bz, P.white)
	B.box(m, bw + 0.4, 0.35, bd + 0.4, bx, 0.9 + bh, bz, P.white, M.SmoothPlastic)
	B.roof(m, bd + 0.4, bw + 0.4, bx, 1.25 + bh, bz, 3.2, "#b8392b", "#4a5468", math.pi / 2, M.Slate, P.white)
	-- portão com X branco, porta do feno e feno aparecendo
	local fz2 = bz + bd / 2 + 0.1
	door(m, CFrame.new(bx, 0.9, fz2), 2.8, 3, "#7a2219", P.white)
	for _, r in { 0.83, -0.83 } do
		local xb = B.part(m, Vector3.new(0.22, 3.8, 0.1), CFrame.new(bx, 2.4, fz2 + 0.2) * CFrame.Angles(0, 0, r), P.white, M.SmoothPlastic)
		xb.CastShadow = false
	end
	win(m, CFrame.new(bx, 1.25 + bh + 1, fz2 + 0.05), 1.2, 1.1, P.white)
	B.cylH(m, 1.7, 1.5, CFrame.new(bx + bw / 2 + 0.6, 1.75, bz + 1) * CFrame.Angles(0, math.pi / 2, 0), "#e8c55a", M.Grass)
	-- silo com faixa e cúpula
	local sx, sz = x + w * 0.31, z - d * 0.3
	local sh = 7.5 * k
	B.cyl(m, 3.4, sh, sx, 0.9, sz, "#d8d4c8", M.Metal)
	B.cyl(m, 3.55, 0.5, sx, 0.9 + sh * 0.55, sz, P.red, M.SmoothPlastic)
	B.part(m, Vector3.new(3.5, 3.5, 3.5), CFrame.new(sx, 0.9 + sh, sz), "#3f8f7a", M.Metal, Enum.PartType.Ball)
	if t >= 2 then
		local sh2 = 6 * k
		B.cyl(m, 3, sh2, sx - 3.3, 0.9, sz, "#d8d4c8", M.Metal)
		B.cyl(m, 3.15, 0.5, sx - 3.3, 0.9 + sh2 * 0.55, sz, P.red, M.SmoothPlastic)
		B.part(m, Vector3.new(3.1, 3.1, 3.1), CFrame.new(sx - 3.3, 0.9 + sh2, sz), "#3f8f7a", M.Metal, Enum.PartType.Ball)
	end
	-- fardos de feno
	for i = 0, (t >= 2 and 1 or 0) do
		B.cylH(m, 1.5, 1.3, CFrame.new(x - w * 0.36 + i * 1.7, 1.65, z + d * 0.36), "#e8c55a", M.Grass)
	end
	-- trator (estágio 3+)
	if t >= 3 then
		local tx, tz = x - w * 0.02, z + d * 0.34
		B.box(m, 1.8, 1.2, 2.6, tx, 1.3, tz, P.red, M.Metal)
		B.box(m, 1.4, 1.2, 1.2, tx, 2.5, tz + 0.5, P.red, M.Metal)
		B.cylH(m, 1.8, 0.5, CFrame.new(tx + 1, 1.8, tz + 0.7), "#1e1e1e")
		B.cylH(m, 1.8, 0.5, CFrame.new(tx - 1, 1.8, tz + 0.7), "#1e1e1e")
		B.cyl(m, 0.3, 1.2, tx + 0.5, 2.5, tz - 0.8, "#2a2a2a", M.Metal)
	end
	-- moinho com pás girando (estágio 4+)
	if t >= 4 then
		local mx, mz = x - w * 0.4, z + d * 0.06
		for i = 0, 2 do
			B.box(m, 2.2 - i * 0.5, 3.4, 2.2 - i * 0.5, mx, 0.9 + i * 3.4, mz, P.white, M.WoodPlanks)
		end
		B.roof(m, 1.6, 1.6, mx, 11.1, mz, 1.1, P.white, P.red, 0, M.Slate)
		local hub = CFrame.new(mx + 1.1, 10.4, mz)
		for i = 0, 3 do
			local blade = B.part(m, Vector3.new(0.15, 5, 0.9), hub * CFrame.Angles(i * math.pi / 2, 0, 0) * CFrame.new(0, 2.5, 0), "#f2efe6", M.WoodPlanks)
			local hubL = hub + Vector3.new(0, B.lift, 0)
			local off = hubL:ToObjectSpace(blade.CFrame)
			Anim.add(blade, function(tt)
				return hubL * CFrame.Angles(tt * 1.2, 0, 0) * off
			end)
		end
	end
	if t >= 5 then
		for i = 0, 3 do
			B.box(m, 1.3, 1.1, 1.3, x - w * 0.42 + i * 1.5, 0.9, z - d * 0.47, i % 2 == 0 and "#e07a3a" or "#c8322b", M.Grass)
		end
	end
end

-- ===================== Siderúrgica =====================
-- galpão de tijolo com telhado em dente de serra envidraçado, forno em brasa, chaminés listradas
BUILD.steelmill = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#8a8478")
	local hw, hd, hh = w * 0.74, d * 0.5, 5.2 * k
	local hx, hz = x - w * 0.05, z + d * 0.1
	local top = body(m, hw, hh, hd, hx, 1.1, hz, P.brick, M.Brick, "#e0cfa8", P.stoneD, "#4a4e55")
	-- dentes de serra: rampa descendo para -X, face envidraçada para +X (acende de noite)
	for i = 0, 3 do
		local px = hx - hw / 2 + hw / 8 + i * hw / 4
		B.wedge(m, Vector3.new(hd + 0.4, 2.4, hw / 4), CFrame.new(px, top + 1.2, hz) * CFrame.Angles(0, math.pi / 2, 0), "#56657a", M.CorrodedMetal)
		local g = B.part(m, Vector3.new(0.15, 1.7, hd * 0.85), CFrame.new(px + hw / 8 + 0.05, top + 1.1, hz), "#2b3a4c", M.Glass)
		g.CastShadow = false
		B.lit(g)
	end
	windowRow(m, hx, hz, hd / 2 + 0.08, hw * 0.86, 1.1 + hh * 0.58, 5, 0, 1.5, 1.6, "#e0cfa8")
	-- porta do forno em brasa com moldura de ferro
	local fx = x + w * 0.2
	B.part(m, Vector3.new(3.6, 3, 0.3), CFrame.new(fx, 2.6, hz + hd / 2 + 0.05), "#2a2a2a", M.Metal)
	local fire = B.part(m, Vector3.new(2.8, 2.3, 0.3), CFrame.new(fx, 2.4, hz + hd / 2 + 0.15), "#ff8a2a", M.Neon)
	fire.CastShadow = false
	local l = Instance.new("PointLight")
	l.Color = Color3.fromHex("#ff9a40")
	l.Range = 10
	l.Brightness = 1
	l.Parent = fire
	-- chaminés
	chimney(m, x - w * 0.32, 1.1, z - d * 0.3, 13 * k, 2.2)
	if t >= 2 then
		chimney(m, x - w * 0.12, 1.1, z - d * 0.3, 15 * k, 2.4)
	end
	-- alto-forno (estágio 3+)
	if t >= 3 then
		local ax, az = x + w * 0.3, z - d * 0.28
		B.cyl(m, 4, 8 * k, ax, 1.1, az, "#4a4e52", M.CorrodedMetal)
		B.cyl(m, 4.3, 0.5, ax, 1.1 + 3 * k, az, "#e07a2a", M.Neon)
		B.cyl(m, 4.3, 0.4, ax, 1.1 + 6 * k, az, "#2f3236", M.Metal)
		B.cyl(m, 2.6, 2.6, ax, 1.1 + 8 * k, az, "#3a3e42", M.Metal)
		B.cylH(m, 0.8, 5, CFrame.new(x + w * 0.1, 6.5 * k, az), "#5b5f63", M.Metal)
	end
	-- monte de carvão
	for i = 0, 2 do
		B.ball(m, 2.2 - i * 0.4, x + w * 0.37 + i * 0.6, 1.2, z + d * 0.42 - i * 0.5, "#1e1e20", M.Slate)
	end
	-- lingotes ainda em brasa (estágio 4+)
	if t >= 4 then
		for i = 0, 3 do
			local ig = B.box(m, 2, 0.5, 0.8, x - w * 0.35, 1.1 + i * 0.5, z + d * 0.42, i == 3 and "#ff9a3a" or "#9aa0a6", i == 3 and M.Neon or M.Metal, (i % 2) * 0.2)
			ig.CastShadow = false
		end
	end
	if t >= 5 then
		local cr = B.box(m, 0.6, 0.6, d * 0.9, x + w * 0.45, 9, z, P.gold, M.Metal)
		cr.CastShadow = false
		B.box(m, 0.6, 8, 0.6, x + w * 0.45, 1.1, z - d * 0.44, P.gold, M.Metal)
		B.box(m, 0.6, 8, 0.6, x + w * 0.45, 1.1, z + d * 0.44, P.gold, M.Metal)
		B.box(m, 1.2, 0.8, 1.2, x + w * 0.45, 8.2, z + d * 0.1, "#2a2a2a", M.Metal)
	end
end

-- ===================== Poço de petróleo =====================
local function pumpjack(m, x, z, s)
	B.pumpjack(m, x, z, s, 0.9)
end
-- tanque branco com faixa vermelha, teto e escada
local function oilTank(m, x, z, dia, h, y)
	B.cyl(m, dia, h, x, y, z, "#e6e2d6", M.Metal)
	B.cyl(m, dia + 0.15, h * 0.18, x, y + h * 0.55, z, P.red, M.SmoothPlastic)
	B.cyl(m, dia + 0.3, 0.4, x, y + h, z, "#a7a398", M.Metal)
	B.cyl(m, dia * 0.6, 0.5, x, y + h + 0.4, z, "#bdb9ae", M.Metal)
	local lad = B.box(m, 0.5, h, 0.15, x + dia * 0.36, y, z + dia * 0.36, "#4a4a4a", M.Metal, -math.pi / 4)
	lad.CastShadow = false
end
BUILD.oilwell = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	yard(m, x, z, w, d, "#7d7258")
	-- poça de óleo
	B.cyl(m, 4.5, 0.12, x - w * 0.1, 0.88, z - d * 0.02, "#121214", M.Glass)
	pumpjack(m, x - w * 0.12, z + d * 0.27, 1)
	if t >= 2 then
		pumpjack(m, x - w * 0.15, z - d * 0.16, 0.85)
	end
	-- tanques
	local n = t >= 4 and 3 or t >= 3 and 2 or 1
	for i = 1, n do
		oilTank(m, x + w * 0.3, z + d * 0.32 - (i - 1) * d * 0.3, 4.2, 3.8 * k, 0.9)
	end
	-- casa de bombas (tijolo com telhado vermelho)
	local px, pz = x - w * 0.36, z + d * 0.04
	B.box(m, 3, 2.6, 3.4, px, 0.9, pz, "#c9b48a", M.Brick)
	B.roof(m, 3.4, 3.4, px, 3.5, pz, 1.3, "#c9b48a", P.terra, math.pi / 2)
	door(m, CFrame.new(px + 1.52, 0.9, pz) * CFrame.Angles(0, math.pi / 2, 0), 1.2, 1.9, "#5a3a22")
	-- torre de perfuração vermelha e branca (estágio 3+)
	if t >= 3 then
		local th = 15 * k
		local bx, bz = x - w * 0.33, z - d * 0.36
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			local base = Vector3.new(bx + c[1] * 2, 0.9, bz + c[2] * 2)
			local top = Vector3.new(bx + c[1] * 0.4, th, bz + c[2] * 0.4)
			B.part(m, Vector3.new(0.35, (top - base).Magnitude, 0.35), CFrame.lookAt((base + top) / 2, top) * CFrame.Angles(math.pi / 2, 0, 0), "#b8322b", M.Metal)
		end
		for i = 1, 4 do
			local sz = 4 - i * 0.75
			B.box(m, sz, 0.3, sz, bx, i * th / 5, bz, i % 2 == 0 and P.red or P.white, M.Metal)
		end
		B.ball(m, 0.6, bx, th + 0.3, bz, "#ff3b2f", M.Neon)
	end
	-- dutos amarelos
	B.cylH(m, 0.6, w * 0.5, CFrame.new(x + w * 0.05, 1.2, z - d * 0.43), P.gold, M.Metal)
	B.barrels(m, x + w * 0.05, z + d * 0.42, 2, "#2f4f7a")
end

-- ===================== Casa da Moeda =====================
-- templo de mármore com telhado vermelho, frontão com moeda de ouro, barras de ouro e guaritas
BUILD.mint = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#b0a994")
	-- pódio com degraus
	local py = 2.0
	B.box(m, w * 0.8, py - 1.1, d * 0.66, x, 1.1, z - d * 0.04, "#ddd5c0", M.Marble)
	local fz = z - d * 0.04 + d * 0.33
	for i = 0, 1 do
		B.box(m, w * 0.56, 0.3 * (i + 1), 0.9, x, 1.1, fz + 1.4 - i * 0.9, "#ece6d6", M.Marble)
	end
	-- cela (corpo) e colunata
	local cw, cd, chh = w * 0.62, d * 0.4, 5.6 * k
	local cz = z - d * 0.12
	local top = body(m, cw, chh, cd, x, py, cz, "#f3eddd", M.Marble, P.gold, "#c9c0a8")
	windowRow(m, x, cz, cw / 2 + 0.08, cd * 0.7, py + chh * 0.5, 2, math.pi / 2, 1, 2.2, P.gold)
	door(m, CFrame.new(x, py, cz + cd / 2 + 0.1), 2.2, 3.4, "#7a5a32", P.gold)
	local colZ = cz + cd / 2 + 2.2
	for i = 0, 5 do
		local cx = x - cw / 2 + 0.6 + i * (cw - 1.2) / 5
		B.cyl(m, 0.9, chh, cx, py, colZ, "#fbf8ee", M.Marble)
	end
	-- entablamento e telhado vermelho com o frontão virado para +Z
	B.box(m, cw + 0.8, 0.7, cd + 3.2, x, top - 0.5, cz + 1.1, "#e8e0cc", M.Marble)
	B.box(m, cw + 0.9, 0.2, 0.2, x, top - 0.1, colZ + 0.75, P.gold, M.Metal)
	B.roof(m, cd + 3.4, cw + 1, x, top + 0.2, cz + 1.1, 2.6, "#f3eddd", P.red, math.pi / 2, M.Slate, P.gold)
	-- moeda de ouro no frontão
	B.part(m, Vector3.new(0.35, 1.9, 1.9), CFrame.new(x, top + 1.1, colZ + 0.75) * CFrame.Angles(0, math.pi / 2, 0), P.gold, M.Foil, Enum.PartType.Cylinder)
	-- barras de ouro empilhadas (estágio 2+)
	if t >= 2 then
		for i = 0, 2 do
			local gb = B.box(m, 1.4, 0.5, 0.7, x + w * 0.38, py + i * 0.5, fz - 0.6 - (i % 2) * 0.3, P.gold, M.Foil, i * 0.3)
			gb.CastShadow = false
		end
	end
	-- guaritas listradas (estágio 3+)
	if t >= 3 then
		for _, sx in { -1, 1 } do
			local gx, gz = x + sx * w * 0.42, z + d * 0.42
			B.box(m, 1.6, 2.4, 1.6, gx, 1.1, gz, P.white, M.WoodPlanks)
			B.roof(m, 2, 2, gx, 3.5, gz, 0.8, P.white, P.red, 0)
		end
	end
	if t >= 4 then
		local tr = B.truck(m, "#3d4630")
		tr:PivotTo(CFrame.new(x - w * 0.3, 1.1 + B.lift, z + d * 0.4) * CFrame.Angles(0, math.pi / 2, 0))
	end
	-- cúpula dourada atrás do frontão (estágio 5)
	if t >= 5 then
		B.cyl(m, 4.2, 1.2, x, top, cz - 1.2, "#f3eddd", M.Marble)
		B.part(m, Vector3.new(3.8, 3.8, 3.8), CFrame.new(x, top + 1.2, cz - 1.2), P.gold, M.Foil, Enum.PartType.Ball)
		B.spire(m, x, top + 3, cz - 1.2, 1.6)
	end
end

-- ===================== Quartel (infantaria) =====================
-- alojamentos de madeira com telhado verde, pátio de formatura, torre de vigia, soldados marchando
BUILD.barracks = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	yard(m, x, z, w, d, "#a08a5c")
	-- alojamentos: oitão para +X
	local n = t >= 3 and 3 or 2
	for i = 1, n do
		local hx, hz = x - w * 0.2, z - d * 0.36 + (i - 1) * 4.9
		local lw, ld = w * 0.52, 3.8
		B.box(m, lw, 2.8, ld, hx, 0.9, hz, "#8a6a42", M.WoodPlanks)
		B.box(m, lw + 0.3, 0.55, ld + 0.3, hx, 0.9, hz, P.stoneD, M.Slate)
		B.roof(m, lw + 0.3, ld + 0.3, hx, 3.7, hz, 1.6, "#8a6a42", "#56703e", 0, M.Slate, "#e9dfc2")
		windowRow(m, hx, hz, ld / 2 + 0.08, lw * 0.7, 2.3, 2, 0, 0.9, 1, P.white)
		door(m, CFrame.new(hx + lw / 2 + 0.05, 0.9, hz) * CFrame.Angles(0, math.pi / 2, 0), 1.2, 2, "#4a3420", P.white)
	end
	-- pátio de formatura com faixa branca, mastro e soldados treinando
	B.box(m, w * 0.36, 0.12, d * 0.62, x + w * 0.29, 0.9, z + d * 0.1, "#c9b483", M.Sand)
	local ln = B.box(m, w * 0.36, 0.14, 0.25, x + w * 0.29, 0.9, z - d * 0.21, P.white, M.SmoothPlastic)
	ln.CastShadow = false
	B.natFlag(m, x + w * 0.42, 0.9, z - d * 0.32, 10 + t, "#56603e")
	local rows = t >= 2 and 3 or 2
	for r = 0, rows - 1 do
		for c = 0, 2 do
			local s = B.soldier(m, CFrame.new(x + w * 0.2 + c * 2, 0.9, z + d * 0.38 - r * 2.2) * CFrame.Angles(0, math.pi / 2, 0), "#5e6b45")
			-- marcando passo
			for _, p in s:GetChildren() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					Anim.bob(p, 0.15, 6, (r + c) % 2 * math.pi)
				end
			end
		end
	end
	-- torre de vigia de madeira (estágio 2+)
	if t >= 2 then
		local vx, vz = x - w * 0.4, z + d * 0.4
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			B.box(m, 0.35, 6, 0.35, vx + c[1] * 0.9, 0.9, vz + c[2] * 0.9, "#6b4a2a", M.Wood)
		end
		B.box(m, 2.6, 0.9, 2.6, vx, 6.9, vz, "#8a6a42", M.WoodPlanks)
		B.roof(m, 2.8, 2.8, vx, 8.8, vz, 1.1, "#8a6a42", "#56703e", 0)
	end
	-- palanque do comandante com estandarte (estágio 4+)
	if t >= 4 then
		local px, pz = x + w * 0.45, z + d * 0.1
		B.box(m, 1.4, 1.2, 3, px, 0.9, pz, "#8a6a42", M.WoodPlanks)
		B.box(m, 0.2, 0.9, 3, px - 0.6, 2.1, pz, "#6b4a2a", M.Wood)
		B.banner(m, CFrame.new(px + 0.72, 2, pz) * CFrame.Angles(0, math.pi / 2, 0), 1.2, 0.9, "#b8322b", P.gold, true)
	end
	if t >= 5 then
		for i = 0, 2 do
			B.box(m, 0.4, 1.6, 2.4, x + w * 0.05 + i * 0.1, 0.9, z - d * 0.1 + i * 1.6, "#6b4a2a", M.Wood)
		end
	end
end

-- ===================== Base de artilharia =====================
-- casamata circular de concreto e sacos de areia, obuseiro girando, munição e bunker
BUILD.artillery = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = 1 + math.min(lvl, 25) * 0.02
	yard(m, x, z, w, d, "#8f7a52")
	-- anel de concreto, chão de areia e sacos de areia
	B.cyl(m, 13.4, 0.5, x, 0.9, z, "#8a877a", M.Concrete)
	B.cyl(m, 10.6, 0.55, x, 0.9, z, "#c2a878", M.Sand)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		B.box(m, 3.4, 1.5, 1.4, x + math.cos(a) * 6, 1.4, z + math.sin(a) * 6, i % 2 == 0 and "#b9a77a" or "#a8966a", M.Fabric, -a + math.pi / 2)
	end
	-- obuseiro que vira de um lado para o outro
	local piv = CFrame.new(x, 2.2, z)
	local parts = {
		B.box(m, 3.4, 1.4, 3, x, 1.5, z, "#56603e", M.Metal),
		B.cylH(m, 1 * k, 7.5 * k, CFrame.new(x + 3 * k, 3.6, z) * CFrame.Angles(0, 0, math.rad(22)), "#4a5238", M.Metal),
		B.cylH(m, 1.4 * k, 1.2, CFrame.new(x + 6.4 * k, 3.6 + 2.65 * k, z) * CFrame.Angles(0, 0, math.rad(22)), "#3a4028", M.Metal),
		B.box(m, 0.2, 2, 3.4, x + 1.6, 2.6, z, "#4f5a3a", M.Metal),
		B.box(m, 4, 0.5, 0.5, x - 2.4, 1.4, z - 0.8, "#4a5238", M.Metal, -0.25),
		B.box(m, 4, 0.5, 0.5, x - 2.4, 1.4, z + 0.8, "#4a5238", M.Metal, 0.25),
	}
	for _, sgn in { -1, 1 } do
		table.insert(parts, B.cylH(m, 2.2, 0.5, CFrame.new(x, 2.2, z + sgn * 1.75) * CFrame.Angles(0, math.pi / 2, 0), "#2a2a2a"))
	end
	for _, p in parts do
		Anim.sway(p, piv, 0.7, 0.25)
	end
	B.crates(m, x - w * 0.42, z + d * 0.3, 3, 4)
	-- cápsulas de munição de latão (estágio 2+)
	if t >= 2 then
		for i = 0, 3 do
			B.cylH(m, 0.7, 2, CFrame.new(x + w * 0.36, 1.25 + (i % 2) * 0.7, z - d * 0.4 + i * 0.75), "#d4a73a", M.Metal)
		end
	end
	-- bunker com teto de camuflagem (estágio 3+)
	if t >= 3 then
		local ux, uz = x - w * 0.32, z - d * 0.34
		B.box(m, 4, 2.4, 3, ux, 0.9, uz, "#7a776a", M.Concrete)
		B.box(m, 4.6, 0.35, 3.6, ux, 3.3, uz, "#5d6b3e", M.Fabric)
		B.box(m, 2.4, 0.4, 0.1, ux, 2.4, uz + 1.52, "#16181a", M.SmoothPlastic)
	end
	-- segundo canhão e bandeira (estágio 4+)
	if t >= 4 then
		local p2 = CFrame.new(x + w * 0.3, 1.5, z + d * 0.36)
		B.box(m, 1.6, 0.8, 1.4, x + w * 0.3, 0.9, z + d * 0.36, "#4f5a3a", M.Metal)
		B.cylH(m, 0.6, 4, p2 * CFrame.Angles(0, -math.pi / 2, math.rad(30)) * CFrame.new(1.6, 0, 0), "#3a3a36", M.Metal)
		B.natFlag(m, x - w * 0.44, 0.9, z - d * 0.05, 8, "#56603e")
	end
end

-- ===================== Fábrica de tanques =====================
-- hangar em arco com fachada de tijolo, portão listrado de amarelo, escritório de telhado vermelho
BUILD.tankfactory = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#8a8478")
	local hx, hz = x - w * 0.08, z - d * 0.14
	local hw, hl = w * 0.6 * k, d * 0.56
	hw = math.min(hw, w * 0.78)
	B.part(m, Vector3.new(hl, hw, hw), CFrame.new(hx, 1.1, hz) * CFrame.Angles(0, math.pi / 2, 0), "#62738a", M.CorrodedMetal, Enum.PartType.Cylinder)
	B.box(m, hw, 1, hl, hx, 0.9, hz, "#8a8478", M.Concrete)
	for i = 0, 2 do
		local rib = B.part(m, Vector3.new(0.4, hw + 0.25, hw + 0.25), CFrame.new(hx, 1.1, hz - hl / 2 + 0.4 + i * (hl - 0.8) / 2) * CFrame.Angles(0, math.pi / 2, 0), "#4a5668", M.Metal, Enum.PartType.Cylinder)
		rib.CastShadow = false
	end
	-- fachada em arco de tijolo com moldura clara, portão listrado e engrenagem dourada
	local fz = hz + hl / 2
	B.part(m, Vector3.new(0.5, hw + 1, hw + 1), CFrame.new(hx, 1.1, fz) * CFrame.Angles(0, math.pi / 2, 0), "#e0cfa8", M.SmoothPlastic, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.6, hw + 0.2, hw + 0.2), CFrame.new(hx, 1.1, fz + 0.1) * CFrame.Angles(0, math.pi / 2, 0), P.brick, M.Brick, Enum.PartType.Cylinder)
	B.box(m, hw * 0.62, hw * 0.36 + 0.4, 0.2, hx, 1.1, fz + 0.45, P.gold, M.Metal)
	B.box(m, hw * 0.5, hw * 0.36, 0.2, hx, 1.1, fz + 0.55, "#2a3038", M.DiamondPlate)
	B.part(m, Vector3.new(0.3, 1.8, 1.8), CFrame.new(hx, 1.1 + hw * 0.36 + 1.6, fz + 0.45) * CFrame.Angles(0, math.pi / 2, 0), P.gold, M.Metal, Enum.PartType.Cylinder)
	-- escritório com telhado vermelho (lado +X)
	local ox, oz = x + w * 0.34, z - d * 0.22
	B.box(m, 4, 3.4, 5, ox, 1.1, oz, "#d9cfb6", M.Concrete)
	B.roof(m, 5.4, 4.4, ox, 4.5, oz, 1.6, "#d9cfb6", P.terra, math.pi / 2)
	windowRow(m, ox, oz, 2.05, 4, 2.8, 2, math.pi / 2, 1, 1.2, P.white)
	-- tanque pronto na frente
	B.tank(m, CFrame.new(x + w * 0.2, 1.1, z + d * 0.34) * CFrame.Angles(0, math.rad(-70), 0), t >= 3 and "#5c6b4a" or "#6b6a4a", 0.85)
	if t >= 2 then
		B.tank(m, CFrame.new(x - w * 0.28, 1.1, z + d * 0.36) * CFrame.Angles(0, math.rad(-100), 0), "#56603e", 0.75)
	end
	-- pórtico rolante (estágio 4+)
	if t >= 4 then
		for _, sx in { -1, 1 } do
			B.box(m, 0.6, 9, 0.6, x + sx * w * 0.44, 1.1, z + d * 0.44, P.gold, M.Metal)
		end
		B.box(m, w * 0.9, 0.6, 0.8, x, 10, z + d * 0.44, P.gold, M.Metal)
		B.box(m, 1.2, 0.8, 1.2, x - w * 0.1, 9.2, z + d * 0.44, "#2a2a2a", M.Metal)
	end
	chimney(m, x + w * 0.4, 1.1, z - d * 0.42, 9 * k, 1.6, "#5b5f63")
end

-- ===================== Hospital =====================
-- bloco branco de vários andares, pavilhão de entrada com telhado vermelho e cruz, ambulância
BUILD.hospital = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d)
	local floors = t >= 3 and 3 or 2
	local fh = 2.7 * k
	local hh = floors * fh
	local bw, bd = w * 0.72, d * 0.46
	local bz = z - d * 0.1
	local top = body(m, bw, hh, bd, x, 1.1, bz, "#f4f2ec", M.Concrete, "#d0ccc0", "#9a978c", "#a9adb2")
	for f = 0, floors - 1 do
		local y = 1.1 + 1.4 + f * fh
		B.box(m, bw + 0.15, 0.3, bd + 0.15, x, 1.1 + (f + 1) * fh - 0.25, bz, "#7fb7c9", M.SmoothPlastic)
		windowRow(m, x - bw * 0.22, bz, bd / 2 + 0.08, bw * 0.4, y, 2, 0, 1.1, 1.3, "#d0ccc0")
		windowRow(m, x + bw * 0.3, bz, bd / 2 + 0.08, bw * 0.3, y, 2, 0, 1.1, 1.3, "#d0ccc0")
		windowRow(m, x, bz, bw / 2 + 0.08, bd * 0.75, y, 3, math.pi / 2, 1.1, 1.3, "#d0ccc0")
	end
	-- cruz verde de saúde no telhado (a cruz vermelha é símbolo protegido), sobre círculo branco a partir do estágio 4
	if t >= 4 then
		B.cyl(m, 7, 0.2, x, top, bz, "#fbfbf8", M.SmoothPlastic)
	end
	for _, sz in { Vector3.new(5, 0.3, 1.5), Vector3.new(1.5, 0.3, 5) } do
		local p = B.part(m, sz, CFrame.new(x, top + 0.2, bz), "#2f9a4c", M.SmoothPlastic)
		p.CastShadow = false
	end
	-- pavilhão de entrada com oitão vermelho e cruz verde
	local ex, ez = x - bw * 0.02, bz + bd / 2 + 1.4
	local eh = fh + 1
	B.box(m, 4.4, eh, 2.8, ex, 1.1, ez, "#f4f2ec", M.Concrete)
	B.roof(m, 3.2, 5, ex, 1.1 + eh, ez, 1.8, "#f4f2ec", P.red, math.pi / 2)
	for _, sz in { Vector3.new(1.6, 0.5, 0.15), Vector3.new(0.5, 1.6, 0.15) } do
		local p = B.part(m, sz, CFrame.new(ex, 1.1 + eh + 0.7, ez + 1.62), "#2f9a4c", M.SmoothPlastic)
		p.CastShadow = false
	end
	door(m, CFrame.new(ex, 1.1, ez + 1.42), 2, 2.4, "#8fb3c9", P.white)
	B.awning(m, CFrame.new(ex, 1.1 + eh - 0.5, ez + 1.45), 4.4, 1.4, 4, "#2f8f6f", P.white)
	-- ambulância
	local amb = Instance.new("Model")
	B.root(amb)
	B.box(amb, 2.4, 2.2, 4.2, 0, 0.6, 0, "#f1efe8", M.Metal)
	B.box(amb, 2.45, 0.4, 4.25, 0, 1.4, 0, "#d9332b", M.SmoothPlastic)
	B.box(amb, 0.8, 0.3, 0.8, 0, 2.8, -1, "#d9332b", M.Neon)
	for _, wv in { { 1.2, 1.3 }, { -1.2, 1.3 }, { 1.2, -1.3 }, { -1.2, -1.3 } } do
		B.cylH(amb, 1, 0.4, CFrame.new(wv[1], 0.5, wv[2]), "#1e1e1e")
	end
	amb:PivotTo(CFrame.new(x + w * 0.3, 1.1 + B.lift, z + d * 0.36) * CFrame.Angles(0, math.pi / 2, 0))
	amb.Parent = m
	-- canteiro com sebe e bandeira branca (estágio 2+)
	if t >= 2 then
		B.box(m, 3.6, 0.8, 1.6, x - w * 0.34, 1.1, z + d * 0.4, P.green, M.Grass)
		B.ball(m, 1.2, x - w * 0.42, 2.3, z + d * 0.4, "#3f6f3a", M.Grass)
		B.flag(m, x - w * 0.42, 1.1, z + d * 0.2, 7, "#fbfbf8")
	end
end

-- ===================== Centro de Pesquisa =====================
-- prédio moderno branco com faixa de vidro azul, radar girando, tanques verdes brilhando, observatório
BUILD.lab = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#9a9a96")
	local hh = 6.2 * k
	local bw, bd = w * 0.68, d * 0.55
	local bx, bz = x - w * 0.05, z - d * 0.05
	local top = body(m, bw, hh, bd, bx, 1.1, bz, "#e8edf0", M.Concrete, "#5a7896", "#6a7680", "#9aa3ab")
	-- faixas de vidro azul (frente e lado)
	local g1 = B.box(m, bw * 0.9, hh * 0.32, 0.3, bx, 1.1 + hh * 0.5, bz + bd / 2, "#3f7fb8", M.Glass)
	B.lit(g1)
	local g2 = B.box(m, 0.3, hh * 0.32, bd * 0.8, bx + bw / 2, 1.1 + hh * 0.5, bz, "#3f7fb8", M.Glass)
	B.lit(g2)
	B.box(m, bw + 0.1, 0.3, bd + 0.1, bx, 1.1 + hh * 0.5 - 0.3, bz, "#5a7896", M.SmoothPlastic)
	door(m, CFrame.new(bx - bw * 0.25, 1.1, bz + bd / 2 + 0.05), 2, 2.6, "#2b3440", "#5a7896")
	-- antena parabólica girando
	local dx, dz = bx + bw * 0.15, bz - bd * 0.12
	B.cyl(m, 0.9, 3, dx, top, dz, "#c0c0c0", M.Metal)
	local dish = B.part(m, Vector3.new(0.5, 6.4, 6.4), CFrame.new(dx, top + 4.2, dz) * CFrame.Angles(0, 0, math.rad(55)), "#eef0f2", M.Metal, Enum.PartType.Cylinder)
	local feed = B.part(m, Vector3.new(0.3, 0.3, 2.8), CFrame.new(dx, top + 4.2, dz) * CFrame.Angles(0, 0, math.rad(55)) * CFrame.new(-1.4, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), "#9a9a9a", M.Metal)
	local tip = B.ball(m, 0.6, dx, top + 4.2, dz, P.red, M.SmoothPlastic)
	local tipCF = CFrame.new(dx, top + 4.2, dz) * CFrame.Angles(0, 0, math.rad(55)) * CFrame.new(-2.8, 0, 0)
	tip.CFrame = tipCF + Vector3.new(0, B.lift, 0)
	for _, p in { dish, feed, tip } do
		Anim.orbit(p, CFrame.new(dx, 0, dz), 0.6)
	end
	-- tanques de vidro com líquido verde brilhando
	local tz2 = z + d * 0.38
	for i = 0, (t >= 2 and 1 or 0) do
		local tx = x - w * 0.36 + i * 2.2
		B.cyl(m, 1.7, 0.4, tx, 1.1, tz2, "#5a6672", M.Metal)
		local liq = B.cyl(m, 1.2, 2.2, tx, 1.5, tz2, "#5cff7a", M.Neon)
		liq.CastShadow = false
		local gl = B.cyl(m, 1.6, 2.6, tx, 1.5, tz2, "#bfe6ff", M.Glass)
		gl.Transparency = 0.6
		B.cyl(m, 1.7, 0.35, tx, 4.1, tz2, "#5a6672", M.Metal)
	end
	-- mastro com luz piscando (estágio 2+)
	if t >= 2 then
		for i = 0, 2 do
			B.box(m, 0.6 - i * 0.12, 3, 0.6 - i * 0.12, bx - bw * 0.32, top + i * 3, bz - bd * 0.25, "#b0b0aa", M.Metal)
		end
		B.ball(m, 0.6, bx - bw * 0.32, top + 9.3, bz - bd * 0.25, "#ff3b2f", M.Neon)
	end
	-- observatório com cúpula branca (estágio 3+)
	if t >= 3 then
		local ox, oz = x + w * 0.34, z + d * 0.33
		B.cyl(m, 3.4, 2.6, ox, 1.1, oz, "#d9dde0", M.Concrete)
		B.part(m, Vector3.new(3.4, 3.4, 3.4), CFrame.new(ox, 3.7, oz), "#f4f6f8", M.Metal, Enum.PartType.Ball)
		B.box(m, 0.7, 1.8, 0.2, ox + 0.6, 3.6, oz + 1.55, "#20262e", M.SmoothPlastic, 0.4)
	end
	-- claraboias no telhado (estágio 4+)
	if t >= 4 then
		for i = 0, 2 do
			B.box(m, 1.6, 0.2, 2.6, bx - bw * 0.15 + i * 2, top, bz + bd * 0.15, "#2b3a5a", M.Glass, 0)
		end
	end
end

-- ===================== Gabinete de Guerra (recrutamento) =====================
-- sobrado de tijolo e verde-oliva, toldo listrado, cartazes, placa com estrela, antenas de rádio
BUILD.command = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#8f8a7c")
	local bw, bd = w * 0.7, d * 0.52
	local bz = z - d * 0.07
	local h1, h2 = 3.2 * k, 3 * k
	-- térreo de tijolo, andar de cima verde-oliva
	B.box(m, bw, h1, bd, x, 1.1, bz, P.brick, M.Brick)
	B.box(m, bw + 0.3, 0.6, bd + 0.3, x, 1.1, bz, P.stoneD, M.Slate)
	B.box(m, bw + 0.4, 0.35, bd + 0.4, x, 1.1 + h1, bz, "#e9dfc2", M.SmoothPlastic)
	local top = body(m, bw, h2, bd, x, 1.45 + h1, bz, P.olive, M.Concrete, "#e9dfc2", "#e9dfc2", "#5b6250")
	windowRow(m, x, bz, bd / 2 + 0.08, bw * 0.84, 1.45 + h1 + h2 * 0.5, 4, 0, 1.1, 1.3, "#e9dfc2")
	windowRow(m, x, bz, bw / 2 + 0.08, bd * 0.7, 1.45 + h1 + h2 * 0.5, 3, math.pi / 2, 1.1, 1.3, "#e9dfc2")
	windowRow(m, x, bz, bw / 2 + 0.08, bd * 0.7, 1.1 + h1 * 0.5, 3, math.pi / 2, 1.1, 1.3, "#e9dfc2")
	local fz = bz + bd / 2 + 0.08
	door(m, CFrame.new(x, 1.1, fz), 2.2, 2.6, "#3a2a1e", P.white)
	-- toldo listrado sobre a porta e cartazes de recrutamento
	B.awning(m, CFrame.new(x, 1.1 + h1 - 0.3, fz), 4.4, 1.6, 5, P.red, P.white)
	for i, c in { "#e9b949", "#3a6cb5" } do
		local ps = B.part(m, Vector3.new(1.2, 1.6, 0.1), CFrame.new(x + (i == 1 and -1 or 1) * bw * 0.32, 1.1 + h1 * 0.5, fz + 0.05), c, M.SmoothPlastic)
		ps.CastShadow = false
	end
	-- placa no topo com estrela dourada
	B.box(m, 5, 1.4, 0.3, x, top, bz + bd / 2 - 0.4, "#2c3b2a", M.Wood)
	local st = B.part(m, Vector3.new(0.9, 0.9, 0.1), CFrame.new(x, top + 0.7, bz + bd / 2 - 0.2) * CFrame.Angles(0, 0, math.pi / 4), P.gold, M.Metal)
	st.CastShadow = false
	B.banner(m, CFrame.new(x + bw * 0.36, top - 0.7, fz), 1.2, h2 * 0.6, "#b8322b", P.gold, true)
	-- antenas de rádio
	B.cyl(m, 0.3, 9, x - w * 0.22, top, bz - bd * 0.2, "#c0c0c0", M.Metal)
	B.cyl(m, 0.3, 6 + t, x - w * 0.12, top, bz - bd * 0.3, "#c0c0c0", M.Metal)
	B.ball(m, 0.5, x - w * 0.22, top + 9, bz - bd * 0.2, "#ff3b2f", M.Neon)
	B.flag(m, x + w * 0.25, top, bz - bd * 0.25, 6, P.gold)
	-- sacos de areia na porta (estágio 2+)
	if t >= 2 then
		for _, sx in { -1, 1 } do
			B.sandbags(m, 2.2, x + sx * 3.2, 1.1, fz + 1.4, 0)
		end
	end
	if t >= 3 then
		local jeep = Instance.new("Model")
		B.root(jeep)
		B.box(jeep, 2.4, 1.4, 4, 0, 0.6, 0, "#4f5a3a", M.Metal)
		B.box(jeep, 2.2, 0.7, 0.15, 0, 2, -0.6, "#2b3440", M.Glass)
		for _, wv in { { 1.3, 1.3 }, { -1.3, 1.3 }, { 1.3, -1.3 }, { -1.3, -1.3 } } do
			B.cylH(jeep, 1.2, 0.5, CFrame.new(wv[1], 0.6, wv[2]), "#1e1e1e")
		end
		jeep:PivotTo(CFrame.new(x + w * 0.34, 1.1 + B.lift, z + d * 0.36) * CFrame.Angles(0, 0.4, 0))
		jeep.Parent = m
	end
	if t >= 4 then
		B.box(m, w * 0.34, 2.4, 0.3, x - w * 0.24, 1.1, z + d * 0.44, "#2c3b2a", M.Wood)
		B.box(m, w * 0.3, 1.6, 0.1, x - w * 0.24, 1.5, z + d * 0.44 + 0.2, "#e9dfc2", M.SmoothPlastic)
	end
end

-- ===================== Armazém =====================
-- galpão de madeira com telhado de zinco vermelho, plataforma de carga, portões e caixotes
BUILD.depot = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#8f8a7c")
	local hh = 4.4 * k
	local bw, bd = w * 0.76, d * 0.52
	local bz = z - d * 0.1
	B.box(m, bw, hh, bd, x, 1.1, bz, "#a8875a", M.WoodPlanks)
	B.box(m, bw + 0.3, 0.7, bd + 0.3, x, 1.1, bz, P.stoneD, M.Slate)
	B.box(m, bw + 0.3, 0.35, bd + 0.3, x, 1.1 + hh, bz, "#6b4a2a", M.Wood)
	B.roof(m, bw + 0.3, bd + 0.3, x, 1.45 + hh, bz, 2.8, "#a8875a", "#b5452f", 0, M.CorrodedMetal, "#7a2f20")
	-- plataforma de carga e portões com moldura amarela
	local fz = bz + bd / 2
	B.box(m, bw * 0.9, 0.7, 2, x, 1.1, fz + 1, "#9a968a", M.Concrete)
	for i = -1, 1, 2 do
		B.part(m, Vector3.new(3.5, 3.6, 0.2), CFrame.new(x + i * w * 0.2, 1.8 + 1.8, fz + 0.06), P.gold, M.Metal)
		B.part(m, Vector3.new(3, 3.3, 0.25), CFrame.new(x + i * w * 0.2, 1.8 + 1.65, fz + 0.12), "#5b5f63", M.DiamondPlate)
	end
	windowRow(m, x, bz, bw / 2 + 0.08, bd * 0.6, 1.1 + hh * 0.65, 2, math.pi / 2, 1.2, 1, P.white)
	B.crates(m, x - w * 0.42, z + d * 0.33, t >= 3 and 6 or 3, 5)
	B.barrels(m, x + w * 0.12, z + d * 0.4, t >= 2 and 6 or 3, "#3d4630")
	if t >= 3 then
		-- empilhadeira
		B.box(m, 1.4, 1.2, 2, x + w * 0.4, 1.1, z + d * 0.34, P.gold, M.Metal)
		B.box(m, 1.2, 0.15, 1.2, x + w * 0.4, 2.9, z + d * 0.34 + 0.2, "#3a3a36", M.Metal)
		B.box(m, 0.2, 2.6, 0.2, x + w * 0.4 - 0.5, 1.1, z + d * 0.34 - 1.1, "#3a3a36", M.Metal)
		B.box(m, 0.2, 2.6, 0.2, x + w * 0.4 + 0.5, 1.1, z + d * 0.34 - 1.1, "#3a3a36", M.Metal)
	end
	if t >= 4 then
		-- puxadinho com telhado
		local ax, az = x - w * 0.3, z - d * 0.4
		B.box(m, w * 0.3, hh * 0.7, d * 0.18, ax, 1.1, az, "#977a52", M.WoodPlanks)
		B.roof(m, w * 0.32, d * 0.2, ax, 1.1 + hh * 0.7, az, 1, "#977a52", "#b5452f", 0, M.CorrodedMetal)
	end
end

-- ===================== Embaixada (aliança) =====================
-- palacete com pórtico, cúpula sobre tambor, jardim e fileira de bandeiras das nações amigas
BUILD.embassy = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#b0a994")
	local hh = 5.2 * k
	local bw, bd = w * 0.7, d * 0.44
	local bz = z - d * 0.1
	local top = body(m, bw, hh, bd, x, 1.1, bz, "#efe3c6", M.Limestone, P.white, "#c4b58f")
	B.roof(m, bw + 0.2, bd + 0.2, x, top, bz, 2.4, "#efe3c6", "#3f8f7a", 0)
	windowRow(m, x - bw * 0.3, bz, bd / 2 + 0.08, bw * 0.3, 1.1 + hh * 0.5, 2, 0, 0.9, 1.8)
	windowRow(m, x + bw * 0.3, bz, bd / 2 + 0.08, bw * 0.3, 1.1 + hh * 0.5, 2, 0, 0.9, 1.8)
	windowRow(m, x, bz, bw / 2 + 0.08, bd * 0.7, 1.1 + hh * 0.5, 3, math.pi / 2, 0.9, 1.8)
	-- pórtico com frontão verde
	local pz = bz + bd / 2 + 1.3
	for i = 0, 3 do
		B.cyl(m, 0.8, hh - 0.3, x - 1.8 + i * 1.2, 1.1, pz, P.white, M.Marble)
	end
	B.box(m, 5, 0.7, 2.6, x, 0.8 + hh, pz - 0.7, "#ece5d2", M.Marble)
	B.roof(m, 2.8, 5.4, x, 1.5 + hh, pz - 0.7, 1.6, P.white, "#3f8f7a", math.pi / 2)
	door(m, CFrame.new(x, 1.1, bz + bd / 2 + 0.1), 1.8, 3, "#4a3420", P.gold)
	-- cúpula sobre tambor com anel de janelas
	local dz = bz - 0.4
	local dy = top + 1.6
	B.cyl(m, 4.6, 3.4, x, top, dz, "#efe3c6", M.Limestone)
	local g = B.cyl(m, 4.7, 0.8, x, dy + 0.6, dz, "#2b3a4c", M.Glass)
	B.lit(g)
	B.cyl(m, 5.1, 0.4, x, dy + 1.8, dz, P.white, M.SmoothPlastic)
	local gold = t >= 4
	B.part(m, Vector3.new(4.4, 4.4, 4.4), CFrame.new(x, dy + 2.2, dz), gold and P.gold or "#3f8f7a", gold and M.Foil or M.Metal, Enum.PartType.Ball)
	B.spire(m, x, dy + 4.2, dz, 1.6)
	-- fileira de bandeiras das nações amigas
	local cols = { "#3d5a80", "#c8322b", "#e9b949", "#56603e", "#f2efe6" }
	local n = math.min(5, 2 + t)
	for i = 1, n do
		B.flag(m, x - w * 0.4 + (i - 1) * w * 0.2, 1.1, z + d * 0.42, 7.5, cols[i])
	end
	-- jardim com sebes (estágio 3+)
	if t >= 3 then
		for _, sx in { -1, 1 } do
			B.box(m, w * 0.22, 0.9, 1.4, x + sx * w * 0.26, 1.1, z + d * 0.26, P.green, M.Grass)
			B.ball(m, 1.3, x + sx * w * 0.38, 2.4, z + d * 0.26, "#3f6f3a", M.Grass)
		end
	end
end

return BUILD
