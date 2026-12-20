-- 7x Kingdom — modelos 3D dos edifícios da base.
-- A câmera olha de +X/+Z para o centro, então as fachadas ficam viradas para +Z (sul) e +X (leste).
-- Cada edifício muda de visual em 5 estágios (níveis 1-4, 5-9, 10-14, 15-19, 20+).
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Castle = require(script.Parent:WaitForChild("Castle"))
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

-- ===================== Quartel-General (castelo) =====================
-- evolui de um fortim de madeira e pedra (1-4) para castelinho de pedra (5-9), castelo com quatro torres e
-- portaria (10-14), grande castelo com palácio e torre de menagem redonda (15-19) e cidadela com torre
-- central alta e cúpula dourada (20+). Pedra em blocos, telhados cônicos azuis, frisos dourados,
-- estandartes da nação, janelas que acendem de noite, tochas e um guarda na ronda.
local K = Castle
local HQ_BANNER = "#b8322b"

-- lance reto de muralha de (x0, z0) a (x1, z1) (alinhado a X ou a Z), face de fora no sentido "out"
local function hqWall(m, x0: number, z0: number, x1: number, z1: number, y: number, h: number, out: Vector3, seed: number)
	local alongX = math.abs(x1 - x0) > math.abs(z1 - z0)
	local len = alongX and math.abs(x1 - x0) or math.abs(z1 - z0)
	local cxm, czm = (x0 + x1) / 2, (z0 + z1) / 2
	local t = 1.2
	local sx, sz = alongX and len or t, alongX and t or len
	B.box(m, sx, h, sz, cxm, y, czm, K.STONE, M.Limestone)
	B.box(m, alongX and sx or sx + 0.5, 0.8, alongX and sz + 0.5 or sz, cxm, y, czm, K.STONE_DK, M.Cobblestone)
	B.box(m, alongX and sx or sx + 0.5, 0.35, alongX and sz + 0.5 or sz, cxm, y + h - 0.1, czm, K.STONE_LT, M.Limestone)
	if out.X > 0 or out.Z > 0 then
		local f = B.box(m, alongX and len or 0.1, 0.2, alongX and 0.1 or len, cxm + out.X * (t / 2 + 0.28), y + h - 0.45, czm + out.Z * (t / 2 + 0.28), K.GOLD, M.Metal)
		f.CastShadow = false
		local face = CFrame.new(cxm + out.X * t / 2, y + 0.8 + (h - 1.3) / 2, czm + out.Z * t / 2) * CFrame.Angles(0, alongX and 0 or math.pi / 2, 0)
		K.blocks(m, face, len - 1, h - 1.4, math.max(1, math.floor(len / 4)), seed)
	end
	local n = math.max(2, math.floor(len / 2.6))
	for i = 0, n - 1 do
		local f = (i + 0.5) / n
		local p = B.box(m, alongX and 0.9 or 0.5, 0.75, alongX and 0.5 or 0.9, x0 + (x1 - x0) * f + out.X * 0.35, y + h + 0.25, z0 + (z1 - z0) * f + out.Z * 0.35, K.STONE, M.Limestone)
		p.CastShadow = false
	end
end

-- muralha retangular com portão na frente (+Z): meia largura X, frente em vf, fundo em vb, vão gw
local function hqCurtain(m, x: number, z: number, y: number, X: number, vf: number, vb: number, h: number, gw: number)
	hqWall(m, x - X, z + vf, x - gw / 2, z + vf, y, h, Vector3.new(0, 0, 1), 11)
	hqWall(m, x + gw / 2, z + vf, x + X, z + vf, y, h, Vector3.new(0, 0, 1), 12)
	hqWall(m, x - X, z + vb, x + X, z + vb, y, h, Vector3.new(0, 0, -1), 13)
	hqWall(m, x - X, z + vb, x - X, z + vf, y, h, Vector3.new(-1, 0, 0), 14)
	hqWall(m, x + X, z + vb, x + X, z + vf, y, h, Vector3.new(1, 0, 0), 15)
end

-- portaria: bloco de pedra com portão em arco, ameias e (estágio 3+) duas torrinhas de flanco
local function hqGatehouse(m, x: number, z: number, y: number, gw: number, h: number, turrets: boolean)
	local bw, bd = gw + 2.2, 2.6
	local top = K.body(m, bw, h, bd, x, y, z, 21, 2)
	K.gate(m, CFrame.new(x, y + 0.1, z + bd / 2 + 0.05), gw * 0.62, h * 0.42, false, 5)
	K.crenel(m, bw, bd, x, top, z, 1.6)
	if turrets then
		for _, s in { -1, 1 } do
			K.tower(m, x + s * (bw / 2 + 0.6), z + 0.5, y, 2.4, h + 1.6, { roof = K.ROOF, cone = 2.8, n = 6, lite = true })
		end
	end
	for _, s in { -1, 1 } do
		K.torch(m, x + s * (gw * 0.31 + 1.1), y, z + bd / 2 + 0.9, 1.5)
	end
	return top
end

-- janelas acesas numa fachada +Z (n em fileira) e na fachada +X
local function hqWindowsZ(m, x: number, zFace: number, y: number, span: number, n: number, w: number, h: number)
	for i = 1, n do
		K.window(m, CFrame.new(x - span / 2 + (i - 0.5) * span / n, y, zFace + 0.07), w, h)
	end
end
local function hqWindowsX(m, xFace: number, z: number, y: number, span: number, n: number, w: number, h: number)
	for i = 1, n do
		K.window(m, CFrame.new(xFace + 0.07, y, z - span / 2 + (i - 0.5) * span / n) * CFrame.Angles(0, math.pi / 2, 0), w, h)
	end
end

-- jardim: sebes, canteiros floridos, topiarias e (estágio 4+) chafariz com taça dourada
local function hqGarden(m, x: number, z: number, y: number, fountain: boolean)
	for _, s in { -1, 1 } do
		local hb = B.box(m, 3.6, 0.6, 1.4, x + s * 3.8, y, z, "#4f8a35", M.Grass)
		hb.CastShadow = false
		local fl = B.box(m, 3.0, 0.2, 0.8, x + s * 3.8, y + 0.6, z, s < 0 and "#e8524a" or "#f2c94c", M.Grass)
		fl.CastShadow = false
		B.box(m, 0.7, 0.5, 0.7, x + s * 1.7, y, z + 0.8, K.STONE_LT, M.Limestone).CastShadow = false
		B.ball(m, 1.1, x + s * 1.7, y + 1.0, z + 0.8, "#4f8a35", M.Grass).CastShadow = false
	end
	if fountain then
		B.cyl(m, 3.2, 0.6, x, y, z - 0.4, K.STONE_LT, M.Marble)
		local wtr = B.cyl(m, 2.6, 0.62, x, y + 0.05, z - 0.4, "#5fa8d8", M.Glass)
		wtr.CastShadow = false
		B.cyl(m, 0.4, 1.4, x, y, z - 0.4, K.STONE_LT, M.Marble).CastShadow = false
		B.cyl(m, 1.1, 0.3, x, y + 1.4, z - 0.4, K.GOLD, M.Metal).CastShadow = false
		B.ball(m, 0.45, x, y + 1.85, z - 0.4, K.GOLD, M.Metal).CastShadow = false
	end
end

-- estágio 1: fortim de madeira e pedra (paliçada de toras, casa-forte, torre de vigia e fogueira)
local function hqFort(m, x: number, z: number, y: number)
	local yard = B.box(m, 21.4, 0.2, 19.4, x, y - 0.1, z, "#a88457", M.Ground)
	yard.CastShadow = false
	local TORA, TORA2 = "#9a6a3c", "#86592f"
	local function logs(x0: number, z0: number, x1: number, z1: number)
		local len = math.max(math.abs(x1 - x0), math.abs(z1 - z0))
		local n = math.floor(len / 1.1)
		for i = 0, n - 1 do
			local f = (i + 0.5) / n
			local hh = 3.0 + ((i * 7) % 3) * 0.25
			B.cyl(m, 1.05, hh, x0 + (x1 - x0) * f, y, z0 + (z1 - z0) * f, i % 2 == 0 and TORA or TORA2, M.Wood)
		end
	end
	local X, VB, VF = 10, -9, 8.6
	logs(x - X, z + VB, x + X, z + VB)
	logs(x - X, z + VB, x - X, z + VF)
	logs(x + X, z + VB, x + X, z + VF)
	logs(x - X, z + VF, x - 2.2, z + VF)
	logs(x + 2.2, z + VF, x + X, z + VF)
	-- portão: postes, verga, telhadinho, estandarte e tochas
	for _, s in { -1, 1 } do
		B.cyl(m, 1.4, 4.8, x + s * 2.0, y, z + VF, TORA2, M.Wood)
		K.torch(m, x + s * 2.9, y, z + VF + 1.0, 1.5)
	end
	B.box(m, 5.2, 0.7, 0.8, x, y + 4.0, z + VF, K.WOOD, M.Wood)
	B.gable(m, 5.2, 1.8, x, y + 4.7, z + VF, K.ROOF, M.Slate)
	B.banner(m, CFrame.new(x, y + 3.9, z + VF + 0.45), 1.6, 2.0, HQ_BANNER, K.GOLD, true)
	-- torre de vigia de madeira (frente, à direita) com telhadinho e tocha
	local tx, tz = x + 7.2, z + 5.8
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		B.box(m, 0.45, 6.2, 0.45, tx + c[1] * 1.1, y, tz + c[2] * 1.1, TORA2, M.Wood)
	end
	B.box(m, 3.0, 0.3, 3.0, tx, y + 5.0, tz, K.WOOD, M.WoodPlanks)
	B.box(m, 3.0, 0.8, 0.2, tx, y + 5.3, tz + 1.4, TORA, M.WoodPlanks).CastShadow = false
	B.box(m, 0.2, 0.8, 3.0, tx + 1.4, y + 5.3, tz, TORA, M.WoodPlanks).CastShadow = false
	K.cone(m, 2.4, 1.8, tx, y + 6.2, tz, K.ROOF, 4, nil, math.pi / 4)
	K.torch(m, tx - 0.9, y + 5.3, tz + 0.9, 0.8)
	-- casa-forte: térreo de pedra em blocos, sobrado de madeira, telhado em pirâmide e a bandeira
	local kx, kz = x - 1, z - 2.2
	local top = K.body(m, 7.4, 4.2, 6.4, kx, y, kz, 31, 3)
	B.box(m, 8.2, 2.8, 7.2, kx, top, kz, "#a0703f", M.WoodPlanks)
	for _, u in { -3.6, -1.2, 1.2, 3.6 } do
		B.box(m, 0.3, 2.8, 0.2, kx + u, top, kz + 3.65, K.WOOD, M.Wood).CastShadow = false
	end
	hqWindowsZ(m, kx, kz + 3.6, top + 1.4, 6.6, 3, 0.8, 0.9)
	hqWindowsX(m, kx + 4.1, kz, top + 1.4, 4.6, 2, 0.8, 0.9)
	local rt = K.cone(m, 6.0, 3.4, kx, top + 2.8, kz, K.ROOF, 4, nil, math.pi / 4)
	K.finial(m, kx, rt - 0.2, kz)
	B.natFlag(m, kx, rt + 0.6, kz, 4, "#8b3a2b")
	K.gate(m, CFrame.new(kx, y + 0.1, kz + 3.25), 1.7, 1.7)
	B.banner(m, CFrame.new(kx - 2.4, y + 3.6, kz + 3.25), 1.2, 2.0, HQ_BANNER, K.GOLD, true)
	B.banner(m, CFrame.new(kx + 2.4, y + 3.6, kz + 3.25), 1.2, 2.0, HQ_BANNER, K.GOLD, true)
	-- alpendre de lenha, fogueira (fogo de verdade) e caixotes
	B.box(m, 3.4, 2.2, 3.6, x - 7.2, y, z + 3.0, TORA, M.WoodPlanks)
	B.gable(m, 3.6, 3.8, x - 7.2, y + 2.2, z + 3.0, K.ROOF, M.Slate, math.pi / 2)
	local keep = B.lift
	B.setLift(keep + y)
	B.campfire(m, x + 3.4, z + 4.2)
	B.setLift(keep)
	for i, c in { { 6.6, -4.6 }, { 7.6, -3.6 }, { 6.8, -3.4 } } do
		B.box(m, 1.1, 1.1, 1.1, x + c[1], y + (i == 3 and 1.1 or 0), z + c[2], "#8a6a3a", M.WoodPlanks, i * 0.4)
	end
end

BUILD.hq = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	pad(m, x, z, w, d)
	local y = 1.1
	if t == 1 then
		hqFort(m, x, z, y)
		return
	end
	-- terraço de pedra com escadaria (estágio 3+)
	if t >= 3 then
		local tz = z - 0.4
		B.box(m, 21.6, 0.9, 19, x, y, tz, K.STONE_DK, M.Cobblestone)
		B.box(m, 21.2, 0.15, 18.6, x, y + 0.85, tz, K.STONE_LT, M.Limestone).CastShadow = false
		for i = 0, 2 do
			B.box(m, 5.4 - i * 0.3, 0.3 * (3 - i), 0.8, x, y, z + 9.1 + 0.8 - i * 0.8 + 0.4, K.STONE_LT, M.Marble)
		end
		y += 0.9
	end
	local yard = B.box(m, 18.6, 0.12, 15.6, x, y, z - 0.4, "#cbbd9c", M.Pavement)
	yard.CastShadow = false
	-- muralha, torres de canto e portaria
	local X, VF, VB = 9.6, 7.8, -8.4
	local wh = ({ 0, 2.8, 3.2, 3.4, 3.6 })[t]
	local gw = t >= 3 and 4.2 or 3.6
	hqCurtain(m, x, z, y, X, VF, VB, wh, gw + 2.2)
	local tdF = ({ 0, 3.4, 3.8, 4.0, 4.2 })[t]
	for _, s in { -1, 1 } do
		K.tower(m, x + s * X, z + VF, y, tdF, wh + 2.6 + t * 0.3, { roof = K.ROOF, cone = tdF * 1.2, n = 6, wins = 1, flag = s > 0 and 3 or nil, flagCol = HQ_BANNER })
		if t >= 3 then
			K.tower(m, x + s * X, z + VB, y, tdF - 0.6, wh + 2.4, { roof = K.ROOF, cone = (tdF - 0.6) * 1.2, n = 6, lite = true })
		end
	end
	hqGatehouse(m, x, z + VF, y, gw, wh + 1.6, t >= 3)
	-- guarda fazendo a ronda na muralha da frente
	if t >= 3 then
		K.patrol(m, Vector3.new(x - X + 2.2, 0, z + VF - 0.1), Vector3.new(x - gw / 2 - 2.0, 0, z + VF - 0.1), y + wh, "#3f5a8a", lvl)
	end
	if t == 2 then
		-- torre de menagem de três andares com telhado de duas águas, guaritas e estandartes
		local kx, kz = x, z - 2.6
		local top = K.body(m, 9, 7, 6.4, kx, y, kz, 41, 4)
		hqWindowsZ(m, kx, kz + 3.2, y + 5.0, 6.4, 3, 0.8, 1.2)
		hqWindowsZ(m, kx, kz + 3.2, y + 2.4, 6.4, 2, 0.8, 1.1)
		hqWindowsX(m, kx + 4.5, kz, y + 5.0, 4, 2, 0.8, 1.2)
		K.gate(m, CFrame.new(kx, y + 0.1, kz + 3.25), 1.6, 1.8)
		B.banner(m, CFrame.new(kx - 1.9, top - 1.4, kz + 3.25), 1.1, 2.2, HQ_BANNER, K.GOLD, true)
		B.banner(m, CFrame.new(kx + 1.9, top - 1.4, kz + 3.25), 1.1, 2.2, HQ_BANNER, K.GOLD, true)
		K.crenel(m, 9, 6.4, kx, top, kz)
		B.roof(m, 7.4, 5, kx, top, kz, 2.6, K.STONE, K.ROOF, 0, M.Slate, K.GOLD)
		for _, s in { -1, 1 } do
			K.tower(m, kx + s * 4.6, kz + 3.3, top - 2.2, 1.6, 2.0, { roof = K.ROOF, cone = 2.2, n = 6, lite = true })
		end
		B.natFlag(m, kx, top + 2.8, kz, 4, "#8b3a2b")
		local ch = B.box(m, 0.9, 2.6, 0.9, kx - 2.6, top, kz - 1.4, K.STONE_DK, M.Cobblestone)
		smoke(ch, 1.2)
		hqGarden(m, x, z + 4.0, y, false)
		return
	end
	if t == 3 then
		-- castelo: menagem larga com torre quadrada central de telhado em pirâmide
		local kx, kz = x, z - 2.8
		local top = K.body(m, 11.4, 7.2, 6.6, kx, y, kz, 51, 4)
		hqWindowsZ(m, kx, kz + 3.3, y + 5.2, 9, 4, 0.8, 1.3)
		hqWindowsZ(m, kx, kz + 3.3, y + 2.5, 9, 2, 0.8, 1.1)
		hqWindowsX(m, kx + 5.7, kz, y + 5.2, 4, 2, 0.8, 1.3)
		K.gate(m, CFrame.new(kx, y + 0.1, kz + 3.35), 1.8, 2.0)
		for _, s in { -1, 1 } do
			B.banner(m, CFrame.new(kx + s * 2.2, top - 1.4, kz + 3.35), 1.2, 2.4, HQ_BANNER, K.GOLD, true)
			K.tower(m, kx + s * 5.8, kz + 3.4, top - 2.2, 1.7, 2.1, { roof = K.ROOF, cone = 2.4, n = 6, lite = true })
		end
		K.crenel(m, 11.4, 6.6, kx, top, kz)
		local ts = 4.6
		local t2 = K.body(m, ts, 5.0, ts, kx, top - 0.35, kz - 0.2, 52, 2)
		K.window(m, CFrame.new(kx, top + 2.3, kz - 0.2 + ts / 2 + 0.07), 1.0, 1.5)
		K.window(m, CFrame.new(kx + ts / 2 + 0.07, top + 2.3, kz - 0.2) * CFrame.Angles(0, math.pi / 2, 0), 1.0, 1.5)
		K.crenel(m, ts, ts, kx, t2, kz - 0.2, 1.5)
		local rt = K.cone(m, ts / math.sqrt(2) + 0.3, 4.0, kx, t2 + 0.2, kz - 0.2, K.ROOF, 4, nil, math.pi / 4)
		K.finial(m, kx, rt - 0.2, kz - 0.2)
		B.natFlag(m, kx, rt + 0.6, kz - 0.2, 4.5, "#8b3a2b")
		hqGarden(m, x, z + 4.0, y, false)
		return
	end
	-- palácio (estágios 4 e 5): corpo central, alas com telhado de duas águas e guaritas
	local kx, kz = x, z - 2.8
	local yp = y
	if t >= 5 then
		-- segundo terraço com escadinha
		B.box(m, 16.4, 0.8, 8.2, kx, y, kz - 0.4, K.STONE_DK, M.Cobblestone)
		B.box(m, 16.2, 0.12, 8.0, kx, y + 0.75, kz - 0.4, K.STONE_LT, M.Limestone).CastShadow = false
		for i = 0, 1 do
			B.box(m, 3.4, 0.4 * (2 - i), 0.7, kx, y, kz + 3.9 + 0.7 - i * 0.7 + 0.35, K.STONE_LT, M.Marble)
		end
		yp = y + 0.8
	end
	local ph = t >= 5 and 8.4 or 8.0
	local top = K.body(m, 8, ph, 6.4, kx, yp, kz, 61, 3)
	hqWindowsZ(m, kx, kz + 3.2, yp + ph * 0.7, 6, 3, 0.85, 1.4)
	hqWindowsZ(m, kx, kz + 3.2, yp + ph * 0.36, 6, 2, 0.85, 1.2)
	hqWindowsX(m, kx + 4.0, kz, yp + ph * 0.7, 4, 2, 0.85, 1.4)
	K.gate(m, CFrame.new(kx, yp + 0.1, kz + 3.25), 2.0, 2.2)
	K.crenel(m, 8, 6.4, kx, top, kz)
	for _, s in { -1, 1 } do
		local ax = kx + s * 6.2
		local ah = ph - 1.6
		local at = K.body(m, 4.4, ah, 5.4, ax, yp, kz + 0.4, 62 + s, 1)
		hqWindowsZ(m, ax, kz + 0.4 + 2.7, yp + ah * 0.62, 2.6, 2, 0.75, 1.2)
		B.roof(m, 5.6, 4.6, ax, at, kz + 0.4, 2.4, K.STONE, K.ROOF, math.pi / 2, M.Slate, K.GOLD)
		B.banner(m, CFrame.new(ax, at - 1.1, kz + 3.15), 1.2, 2.2, HQ_BANNER, K.GOLD, true)
		K.tower(m, kx + s * 4.1, kz + 3.3, top - 2.3, 1.7, 2.2, { roof = K.ROOF, cone = 2.6, n = 6, lite = true })
	end
	if t == 4 then
		-- torre de menagem redonda, alta, com cone pontudo e a bandeira da nação
		K.tower(m, kx, kz - 0.4, top - 0.3, 4.8, 6.6, { roof = K.ROOF, cone = 6.0, n = 8, wins = 2, flag = 5, nat = true, flagCol = "#8b3a2b" })
		hqGarden(m, x, z + 4.2, y, true)
		return
	end
	-- estágio 5: torre central alta — base quadrada, tambor com colunas douradas, cúpula dourada e lanterna
	local cz = kz - 0.2
	local ts = 5.2
	local t1 = K.body(m, ts, 6.6, ts, kx, top - 0.35, cz, 71, 2)
	K.window(m, CFrame.new(kx, top + 3.0, cz + ts / 2 + 0.07), 1.1, 1.8)
	K.window(m, CFrame.new(kx + ts / 2 + 0.07, top + 3.0, cz) * CFrame.Angles(0, math.pi / 2, 0), 1.1, 1.8)
	B.banner(m, CFrame.new(kx, t1 - 0.9, cz + ts / 2 + 0.1), 1.6, 1.9, HQ_BANNER, K.GOLD, true)
	for _, s in { -1, 1 } do
		K.tower(m, kx + s * (ts / 2 + 0.1), cz + ts / 2 + 0.1, t1 - 2.0, 1.4, 1.9, { roof = K.ROOF, cone = 2.2, n = 6, lite = true })
	end
	B.cyl(m, 5.0, 0.5, kx, t1, cz, K.STONE_LT, M.Limestone)
	B.cyl(m, 4.2, 2.4, kx, t1 + 0.5, cz, K.STONE, M.Limestone)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local c = B.cyl(m, 0.4, 2.4, kx + math.cos(a) * 2.15, t1 + 0.5, cz + math.sin(a) * 2.15, K.GOLD, M.Metal)
		c.CastShadow = false
	end
	for _, a in { math.rad(25), math.rad(65) } do
		K.window(m, CFrame.new(kx + math.sin(a) * 2.05, t1 + 1.7, cz + math.cos(a) * 2.05) * CFrame.Angles(0, a, 0), 0.6, 1.0)
	end
	B.cyl(m, 4.9, 0.35, kx, t1 + 2.9, cz, K.STONE_LT, M.Limestone)
	B.cyl(m, 4.6, 0.2, kx, t1 + 2.8, cz, K.GOLD, M.Metal).CastShadow = false
	B.part(m, Vector3.new(4.5, 4.5, 4.5), CFrame.new(kx, t1 + 3.25, cz), K.GOLD, M.Foil, Enum.PartType.Ball)
	local lt = t1 + 3.25 + 2.1
	B.cyl(m, 1.1, 1.0, kx, lt, cz, K.STONE_LT, M.Limestone)
	local glow = B.cyl(m, 0.8, 0.8, kx, lt + 0.1, cz, "#ffcf7a", M.Neon)
	glow.CastShadow = false
	B.cyl(m, 1.3, 0.25, kx, lt + 1.0, cz, K.GOLD, M.Metal)
	K.finial(m, kx, lt + 1.25, cz, 1.2)
	B.natFlag(m, kx, lt + 2.2, cz, 4.5, "#8b3a2b")
	hqGarden(m, x, z + 4.6, y, true)
	-- holofotes dourados nos cantos do terraço
	for _, s in { -1, 1 } do
		local hx, hz = x + s * 6.6, z + 6.0
		B.cyl(m, 0.4, 2.6, hx, y, hz, "#3a3a36", M.Metal)
		local lamp = B.part(m, Vector3.new(0.9, 0.9, 1.3), CFrame.new(hx, y + 3.0, hz), "#fff2c2", M.Neon)
		lamp.CastShadow = false
		Anim.sway(lamp, CFrame.new(hx, y + 3.0, hz), 1.2, 0.4)
	end
end

-- ===================== Fortificação (muralha) =====================
-- baluarte de pedra clara igual à muralha (ameias, estandarte azul), torre de canhão girando no topo,
-- sacos de areia e arame farpado; holofote (2+), torreão redondo (3+), antiaéreo (4+)
local SAND, SAND_DK, SAND_BASE = Castle.STONE, "#c4ad86", Castle.STONE_DK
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
