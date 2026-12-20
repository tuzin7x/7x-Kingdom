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

local function shade(c: string, f: number): Color3
	return Color3.fromHex(c):Lerp(Color3.new(0, 0, 0), f)
end
-- base de pedra do lote: rodapé escuro, bloco de pedra e calçamento por cima (topo em y = 1.1)
local function pad(m, x, z, w, d, col: string?)
	B.box(m, w * 0.98, 0.5, d * 0.98, x, 0, z, P.stoneD, M.Slate)
	B.box(m, w * 0.95, 0.62, d * 0.95, x, 0.4, z, col or P.stone, M.Cobblestone)
	B.box(m, w * 0.9, 0.1, d * 0.9, x, 1.0, z, P.pave, M.Pavement)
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
	-- peitoril saliente embaixo da fileira (dá relevo à fachada)
	local sill = B.part(m, Vector3.new(span + 0.3, 0.16, 0.4), base * CFrame.new(0, y - hh / 2 - 0.3, face + 0.1), shade(frame or P.white, 0.18), M.SmoothPlastic)
	sill.CastShadow = false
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
-- A peça principal da base: cresce em altura e riqueza a cada estágio.
-- 1 (1-4) forte de madeira: paliçada, casa-forte com mirante, duas torres de vigia, fogueira e sentinela
-- 2 (5-9) castelo de pedra: muralha, portaria, quatro torres e menagem com torre quadrada
-- 3 (10-14) fortaleza: terraço, torres grandes, salão e torre de menagem alta com guaritas
-- 4 (15-19) palácio: alas com pórtico de colunas, cúpula dourada, torres traseiras altas e chafariz
-- 5 (20+) cidadela imperial: baluartes com bandeirões, torre central altíssima com cúpula, lanterna e coroa
--   girando, agulhas ligadas por pontes cobertas, estandartes gigantes e holofotes de noite
-- Fachadas para +Z (frente) e +X (a câmera vê essas); as peças altas ficam no fundo para não tapar a entrada.
local K = Castle
local HQ_BANNER = "#b8322b"
local HQ_ROOF = K.ROOF
local WATER = "#5fb4e6"
local FORT_ROOF = "#a8492f" -- telhas de barro do forte de madeira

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
		-- contrafortes de pedra mais escura ao longo da face de fora, com capitel claro
		local np = math.max(1, math.floor(len / 3.6))
		for i = 1, np do
			local fp = i / (np + 1)
			local px, pz = x0 + (x1 - x0) * fp + out.X * (t / 2 + 0.16), z0 + (z1 - z0) * fp + out.Z * (t / 2 + 0.16)
			local pl = B.box(m, alongX and 0.7 or 0.34, h - 1.0, alongX and 0.34 or 0.7, px, y + 0.6, pz, K.STONE_DK, M.Limestone)
			pl.CastShadow = false
			local cap = B.box(m, alongX and 0.9 or 0.5, 0.25, alongX and 0.5 or 0.9, px, y + h - 0.45, pz, K.STONE_LT, M.Limestone)
			cap.CastShadow = false
		end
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

-- terraço de pedra (centro em zc) com friso dourado e escadaria na frente. Devolve o topo.
local function hqTerrace(m, x: number, zc: number, y: number, sw: number, sd: number, h: number, stairW: number): number
	B.box(m, sw, h, sd, x, y, zc, K.STONE_DK, M.Cobblestone)
	local fr = B.box(m, sw + 0.06, 0.14, sd + 0.06, x, y + h - 0.42, zc, K.GOLD, M.Metal)
	fr.CastShadow = false
	local cap = B.box(m, sw + 0.3, 0.18, sd + 0.3, x, y + h - 0.12, zc, K.STONE_LT, M.Limestone)
	cap.CastShadow = false
	local n = 3
	for i = 0, n - 1 do
		B.box(m, stairW - i * 0.3, h * (n - i) / n, 0.7, x, y, zc + sd / 2 + 0.35 + i * 0.7, K.STONE_LT, M.Marble)
	end
	return y + h
end

-- portaria: bloco de pedra com portão em arco, ameias, torrinhas de flanco (opcional) e tochas;
-- grand = portaria da cidadela (estandarte grande da nação sobre o arco e remates dourados)
local function hqGatehouse(m, x: number, z: number, y: number, gw: number, h: number, turrets: boolean, grand: boolean?)
	local bw, bd = gw + 2.4, 2.8
	local top = K.body(m, bw, h, bd, x, y, z, 21, 2)
	-- arco aberto com a grade levadiça meio erguida
	local gcf = CFrame.new(x, y + 0.1, z + bd / 2 + 0.05)
	local gwid, gh = gw * 0.62, h * (grand and 0.36 or 0.42)
	K.gate(m, gcf, gwid, gh, true, 5)
	K.portcullis(m, gcf, gwid, gh)
	K.crenel(m, bw, bd, x, top, z, 1.6)
	if grand then
		B.banner(m, CFrame.new(x, top - 0.7, z + bd / 2 + 0.08), 1.9, 1.7, HQ_BANNER, K.GOLD, true)
	elseif turrets then
		-- balcão de mata-cães sobre o arco: laje saliente em mísulas com escudo dourado
		local gy = top - 1.4
		B.box(m, bw * 0.62, 0.7, 0.9, x, gy, z + bd / 2 + 0.4, K.STONE_LT, M.Limestone).CastShadow = false
		for i = 0, 3 do
			local cx = x - bw * 0.27 + i * bw * 0.18
			B.box(m, 0.36, 0.5, 0.5, cx, gy - 0.5, z + bd / 2 + 0.3, K.STONE_DK, M.Limestone).CastShadow = false
		end
		B.part(m, Vector3.new(0.2, 1.0, 1.0), CFrame.new(x, gy + 0.35, z + bd / 2 + 0.88) * CFrame.Angles(0, math.pi / 2, 0), K.GOLD, M.Foil, Enum.PartType.Cylinder).CastShadow = false
	end
	if turrets then
		for _, s in { -1, 1 } do
			K.tower(m, x + s * (bw / 2 + 0.6), z + 0.5, y, 2.5, h + 1.8, { roof = HQ_ROOF, cone = grand and 3.6 or 3.0, n = 6, lite = true, rich = true })
		end
		-- braseiros ao pé da escadaria
		for _, s in { -1, 1 } do
			K.brazier(m, x + s * (gw / 2 + 2.0), 1.1, z + bd / 2 + 2.6, 0.9)
		end
	else
		for _, s in { -1, 1 } do
			K.torch(m, x + s * (gw * 0.31 + 1.1), y, z + bd / 2 + 0.9, 1.5)
		end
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

-- chafariz: tanque de mármore, água, coluna com taça dourada e jato que pulsa, gotas girando em volta
local function hqFountain(m, x: number, z: number, y: number, s: number)
	B.cyl(m, 3.7 * s, 0.5, x, y, z, K.STONE_DK, M.Cobblestone)
	B.cyl(m, 3.3 * s, 0.75, x, y, z, K.STONE_LT, M.Marble)
	local wtr = B.cyl(m, 2.8 * s, 0.1, x, y + 0.7, z, WATER, M.Glass)
	wtr.CastShadow = false
	B.cyl(m, 0.5 * s, 1.7 * s, x, y + 0.5, z, K.STONE_LT, M.Marble).CastShadow = false
	B.cyl(m, 1.5 * s, 0.3, x, y + 0.5 + 1.7 * s, z, K.GOLD, M.Metal).CastShadow = false
	local jy = y + 0.6 + 1.7 * s
	local jet = B.cyl(m, 0.34 * s, 1.3 * s, x, jy, z, "#c9ecff", M.Glass)
	jet.Transparency = 0.2
	jet.CastShadow = false
	local cap = B.ball(m, 0.75 * s, x, jy + 1.3 * s, z, "#e4f6ff", M.Glass)
	cap.Transparency = 0.25
	cap.CastShadow = false
	Anim.bob(jet, 0.3 * s, 3.4, 0)
	Anim.bob(cap, 0.3 * s, 3.4, 0)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2
		local dr = B.ball(m, 0.32 * s, x + math.cos(a) * 1.0 * s, jy + 0.2, z + math.sin(a) * 1.0 * s, "#c9ecff", M.Glass)
		dr.Transparency = 0.2
		dr.CastShadow = false
		Anim.orbit(dr, CFrame.new(x, 0, z), 1.1)
	end
end

-- jardim: sebes com flores, topiarias em vasos e (opcional) chafariz no meio
local function hqGarden(m, x: number, z: number, y: number, fountain: boolean, wide: number?)
	local ox = wide or 3.8
	for _, s in { -1, 1 } do
		local hb = B.box(m, 3.6, 0.6, 1.4, x + s * ox, y, z, "#4f8a35", M.Grass)
		hb.CastShadow = false
		local fl = B.box(m, 3.0, 0.2, 0.8, x + s * ox, y + 0.6, z, s < 0 and "#e8524a" or "#f2c94c", M.Grass)
		fl.CastShadow = false
		B.box(m, 0.7, 0.5, 0.7, x + s * (ox - 2.1), y, z + 0.9, K.STONE_LT, M.Limestone).CastShadow = false
		B.ball(m, 1.1, x + s * (ox - 2.1), y + 1.0, z + 0.9, "#4f8a35", M.Grass).CastShadow = false
	end
	if fountain then
		hqFountain(m, x, z - 0.3, y, 1)
	end
end

-- cipreste podado (tronco, copa alongada e ponta), para enfileirar dentro das muralhas
local function hqCypress(m, x: number, y: number, z: number, h: number)
	B.cyl(m, 0.9, 0.5, x, y, z, K.STONE_LT, M.Limestone).CastShadow = false
	B.cyl(m, 0.25, 0.8, x, y + 0.5, z, "#6b4a2a", M.Wood).CastShadow = false
	B.part(m, Vector3.new(1.1, h, 1.1), CFrame.new(x, y + 0.9 + h / 2, z), "#3f7a3a", M.Grass, Enum.PartType.Ball)
	B.ball(m, 0.6, x + 0.15, y + 0.9 + h * 0.82, z + 0.15, "#5a9a4a", M.Grass).CastShadow = false
end

-- pátio: tapete vermelho de borda dourada do portão até a entrada e gramados dos lados (cor vista de cima)
local function hqYard(m, x: number, y: number, z0: number, z1: number, X: number, gw: number)
	local len = z1 - z0
	if len < 1 then
		return
	end
	local zc = (z0 + z1) / 2
	local gb = B.box(m, 2.6, 0.1, len, x, y + 0.08, zc, K.GOLD, M.Metal)
	gb.CastShadow = false
	local cp = B.box(m, 2.1, 0.12, len, x, y + 0.09, zc, "#b02a2a", M.Fabric)
	cp.CastShadow = false
	-- lampiões dos dois lados do tapete (perto do portão e perto da entrada)
	for _, zz in { z0 + 0.6, z1 - 0.6 } do
		for _, s in { -1, 1 } do
			K.lantern(m, x + s * 2.0, y, zz, 2.2)
		end
	end
	local lw = X - gw / 2 - 2.4
	if lw > 1 then
		for _, s in { -1, 1 } do
			local g = B.box(m, lw, 0.14, len - 0.6, x + s * (gw / 2 + 1.2 + lw / 2), y + 0.06, zc, "#74a84a", M.Grass)
			g.CastShadow = false
		end
	end
end

-- telhado de ardósia azul do castelo: B.roof com cumeeira dourada, duas fileiras de telhas mais escuras
-- por água e pomos dourados nas pontas da cumeeira (mesmos parâmetros do B.roof)
local function hqRoof(m, sx: number, sz: number, x: number, y: number, z: number, h: number, rotY: number)
	B.roof(m, sx, sz, x, y, z, h, K.STONE, HQ_ROOF, rotY, M.Slate, K.GOLD)
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, rotY, 0)
	local half = sz / 2
	local a = math.atan2(h, half)
	local ov = math.min(0.9, sz * 0.09)
	local row = K.shade(HQ_ROOF, 0.25)
	for _, sgn in { -1, 1 } do
		for _, f in { 0.4, 0.76 } do
			local cf = base * CFrame.new(0, h * (1 - f), sgn * half * f) * CFrame.Angles(sgn * a, 0, 0) * CFrame.new(0, 0.48, 0)
			local p = B.part(m, Vector3.new(sx + ov * 1.4, 0.16, 0.38), cf, row, M.Slate)
			p.CastShadow = false
		end
	end
	for _, e in { -1, 1 } do
		local tip = base * CFrame.new(e * (sx / 2 + ov * 0.6), h + 0.55, 0)
		B.part(m, Vector3.new(0.6, 0.6, 0.6), tip, K.GOLD, M.Foil, Enum.PartType.Ball).CastShadow = false
	end
end

-- cata-vento dourado girando devagar na ponta de um telhado
local function hqVane(m, x: number, y: number, z: number)
	B.cyl(m, 0.16, 1.2, x, y, z, K.GOLD, M.Metal).CastShadow = false
	local arrow = B.part(m, Vector3.new(1.6, 0.14, 0.14), CFrame.new(x, y + 1.0, z), K.GOLD, M.Metal)
	arrow.CastShadow = false
	local tail = B.part(m, Vector3.new(0.08, 0.5, 0.5), CFrame.new(x - 0.7, y + 1.0, z) * CFrame.Angles(math.rad(45), 0, 0), K.GOLD, M.Metal)
	tail.CastShadow = false
	for _, p in { arrow, tail } do
		Anim.orbit(p, CFrame.new(x, y + 1.0, z), 0.35)
	end
end

-- trapeira (janelinha com telhado) na água da frente de um telhado
local function hqDormer(m, x: number, y: number, z: number)
	B.box(m, 1.5, 1.5, 1.6, x, y, z, K.STONE_LT, M.Limestone).CastShadow = false
	K.window(m, CFrame.new(x, y + 0.7, z + 0.82), 0.7, 0.8)
	B.roof(m, 1.6, 1.5, x, y + 1.5, z, 0.9, K.STONE_LT, HQ_ROOF, math.pi / 2, M.Slate, K.GOLD)
end

-- chaminé de pedra com fumaça
local function hqChimney(m, x: number, y: number, z: number, h: number)
	local ch = B.box(m, 0.9, h, 0.9, x, y, z, K.STONE_DK, M.Cobblestone)
	B.box(m, 1.2, 0.35, 1.2, x, y + h - 0.35, z, K.STONE_LT, M.Limestone).CastShadow = false
	smoke(ch, 1.2)
end

-- bandeirão: mastro alto com pano grande vermelho de faixa dourada que tremula (duas metades)
local function hqBigFlag(m, x: number, y: number, z: number, h: number, col: string)
	B.cyl(m, 0.45, h, x, y, z, "#e2dccd", M.Metal)
	B.cyl(m, 0.8, 0.3, x, y, z, K.GOLD, M.Metal).CastShadow = false
	B.ball(m, 0.85, x, y + h + 0.2, z, K.GOLD, M.Metal).CastShadow = false
	local top = y + h - 1.7
	local ph = math.random() * 6
	local piv = CFrame.new(x, top, z)
	for i, seg in { { 1.35, 2.5, 0.22 }, { 3.75, 2.4, 0.29 } } do
		local zc, len, amp = seg[1], seg[2], seg[3]
		local c = B.part(m, Vector3.new(0.16, 3.0, len), CFrame.new(x, top, z + zc), col, M.Fabric)
		c.CastShadow = false
		local st = B.part(m, Vector3.new(0.2, 0.42, len), CFrame.new(x, top - 0.9, z + zc), K.GOLD, M.Fabric)
		st.CastShadow = false
		for _, p in { c, st } do
			Anim.sway(p, piv, amp, 2.1, ph - (i - 1) * 0.3)
		end
	end
end

-- holofote: base, lâmpada e facho (só de noite) girando devagar
local function hqSearchlight(m, x: number, y: number, z: number, phase: number)
	B.cyl(m, 1.1, 0.4, x, y, z, "#3a3a36", M.Metal).CastShadow = false
	B.cyl(m, 0.35, 0.9, x, y + 0.4, z, "#4a5058", M.Metal).CastShadow = false
	local piv = CFrame.new(x, y + 1.5, z) * CFrame.Angles(0, phase, 0)
	local body = B.part(m, Vector3.new(0.9, 0.9, 1.2), piv * CFrame.Angles(math.rad(35), 0, 0), "#8a7448", M.Metal)
	body.CastShadow = false
	local lamp = B.part(m, Vector3.new(0.8, 0.8, 0.12), piv * CFrame.Angles(math.rad(35), 0, 0) * CFrame.new(0, 0, -0.66), "#fff2c2", M.Neon)
	lamp.CastShadow = false
	local beam = B.part(m, Vector3.new(1.3, 1.3, 26), piv * CFrame.Angles(math.rad(35), 0, 0) * CFrame.new(0, 0, -13.5), "#fff6d0", M.Neon)
	beam.CastShadow = false
	B.nightOnly(beam, 0.8)
	for _, p in { body, lamp, beam } do
		Anim.orbit(p, CFrame.new(x, y + 1.5, z), 0.45)
	end
end

-- ponte coberta entre dois pontos (tabuleiro de pedra, friso dourado, parapeitos e telhadinho azul)
local function hqBridge(m, x0: number, z0: number, x1: number, z1: number, y: number)
	local dx, dz = x1 - x0, z1 - z0
	local len = math.sqrt(dx * dx + dz * dz)
	local yaw = math.atan2(-dz, dx)
	local cf = CFrame.new((x0 + x1) / 2, y, (z0 + z1) / 2) * CFrame.Angles(0, yaw, 0)
	B.part(m, Vector3.new(len, 0.8, 1.7), cf, K.STONE, M.Limestone)
	local fr = B.part(m, Vector3.new(len, 0.18, 1.78), cf * CFrame.new(0, -0.15, 0), K.GOLD, M.Metal)
	fr.CastShadow = false
	local keel = B.part(m, Vector3.new(len * 0.6, 0.7, 1.0), cf * CFrame.new(0, -0.7, 0), K.STONE_DK, M.Limestone)
	keel.CastShadow = false
	for _, s in { -1, 1 } do
		local w = B.part(m, Vector3.new(len, 1.1, 0.25), cf * CFrame.new(0, 0.95, s * 0.72), K.STONE_LT, M.Limestone)
		w.CastShadow = false
	end
	B.gable(m, len, 1.9, (x0 + x1) / 2, y + 1.45, (z0 + z1) / 2, HQ_ROOF, M.Slate, yaw)
end

-- coroa dourada girando (anel e pontas) no alto da cidadela
local function hqCrown(m, x: number, y: number, z: number, s: number)
	B.cyl(m, 1.9 * s, 0.5 * s, x, y, z, K.GOLD, M.Foil).CastShadow = false
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local px, pz = x + math.cos(a) * 0.85 * s, z + math.sin(a) * 0.85 * s
		local p = B.part(m, Vector3.new(0.34, 0.5, 0.34) * s, CFrame.new(px, y + 0.7 * s, pz) * CFrame.Angles(0, -a, math.rad(45)), K.GOLD, M.Foil)
		p.CastShadow = false
		local gem = B.ball(m, 0.32 * s, px, y + 0.25 * s, pz, i % 2 == 0 and "#e0403a" or "#3a8be0", M.Glass)
		gem.CastShadow = false
		for _, q in { p, gem } do
			Anim.orbit(q, CFrame.new(x, 0, z), 0.7)
		end
	end
end

-- tambor com colunas douradas, cúpula dourada e lanterna acesa (d = diâmetro do tambor). Devolve o topo.
local function hqDome(m, x: number, y: number, z: number, d: number, cols: number, light: boolean?): number
	B.cyl(m, d + 0.7, 0.45, x, y, z, K.STONE_LT, M.Limestone)
	local dh = d * 0.48
	B.cyl(m, d, dh, x, y + 0.45, z, K.STONE, M.Limestone)
	for i = 0, cols - 1 do
		local a = (i + 0.5) / cols * math.pi * 2
		local c = B.cyl(m, 0.42, dh, x + math.cos(a) * (d / 2 + 0.05), y + 0.45, z + math.sin(a) * (d / 2 + 0.05), K.GOLD, M.Metal)
		c.CastShadow = false
	end
	for _, a in { math.rad(22), math.rad(68) } do
		K.window(m, CFrame.new(x + math.sin(a) * (d / 2 - 0.03), y + 0.45 + dh * 0.5, z + math.cos(a) * (d / 2 - 0.03)) * CFrame.Angles(0, a, 0), d * 0.11, dh * 0.45)
	end
	local ct = y + 0.45 + dh
	B.cyl(m, d + 0.8, 0.4, x, ct, z, K.STONE_LT, M.Limestone)
	local gr = B.cyl(m, d + 0.86, 0.16, x, ct + 0.1, z, K.GOLD, M.Metal)
	gr.CastShadow = false
	local dd = d + 0.2
	B.part(m, Vector3.new(dd, dd, dd), CFrame.new(x, ct + 0.4, z), K.GOLD, M.Foil, Enum.PartType.Ball)
	-- costelas da cúpula (anéis finos mais escuros)
	local rib = B.cyl(m, dd * 0.87, 0.14, x, ct + 0.4 + dd * 0.25, z, "#d9a237", M.Metal)
	rib.CastShadow = false
	-- lanterna: quatro pilares, luz no meio e chapéu dourado
	local ly = ct + 0.4 + dd / 2 - 0.25
	local lw = math.max(1.1, d * 0.24)
	local glow = B.cyl(m, lw * 0.8, lw * 1.05, x, ly, z, "#ffd98a", M.Neon)
	glow.CastShadow = false
	if light then
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromHex("#ffcf7a")
		pl.Range = 18
		pl.Brightness = 1.4
		pl.Parent = glow
	end
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + math.pi / 4
		B.box(m, 0.28, lw * 1.05, 0.28, x + math.cos(a) * lw * 0.5, ly, z + math.sin(a) * lw * 0.5, K.STONE_LT, M.Limestone).CastShadow = false
	end
	local ht = K.cone(m, lw * 0.85, lw * 0.9, x, ly + lw * 1.05, z, K.GOLD, 6, M.Metal)
	return ht
end

-- pórtico clássico na fachada +Z (face em zf): colunas de mármore com capitel dourado e frontão
local function hqPortico(m, x: number, zf: number, y: number, w: number, h: number, n: number)
	local zc = zf + 1.0
	for i = 1, n do
		local cx = x - w / 2 + (i - 0.5) * w / n
		B.cyl(m, 0.62, h - 0.3, cx, y, zc, K.STONE_LT, M.Marble).CastShadow = false
		B.box(m, 0.85, 0.3, 0.85, cx, y + h - 0.3, zc, K.GOLD, M.Metal).CastShadow = false
	end
	B.box(m, w + 0.6, 0.55, 2.2, x, y + h, zc, K.STONE_LT, M.Limestone)
	local fr = B.box(m, w + 0.66, 0.16, 2.26, x, y + h + 0.12, zc, K.GOLD, M.Metal)
	fr.CastShadow = false
	B.roof(m, 2.2, w + 0.4, x, y + h + 0.55, zc, 1.3, K.STONE_LT, HQ_ROOF, math.pi / 2, M.Slate, K.GOLD)
end

-- torre quadrada com pirâmide (menagem): corpo em blocos, mata-cães mais largo, ameias, guaritas
-- nos cantos da frente, telhado em pirâmide com remate e bandeira. Devolve o topo do telhado.
local function hqDonjon(m, x: number, z: number, y: number, s: number, h: number, roofH: number, seed: number, flagH: number): number
	local top = K.body(m, s, h, s, x, y, z, seed, 3)
	local mc = B.box(m, s + 0.9, 0.9, s + 0.9, x, top - 0.1, z, K.STONE_LT, M.Limestone)
	mc.CastShadow = true
	local g = B.box(m, s + 0.96, 0.18, s + 0.96, x, top + 0.1, z, K.GOLD, M.Metal)
	g.CastShadow = false
	K.crenel(m, s + 0.9, s + 0.9, x, top + 0.8, z, 1.5)
	for _, c in { { -1, 1 }, { 1, 1 }, { 1, -1 } } do
		K.tower(m, x + c[1] * (s / 2 + 0.35), z + c[2] * (s / 2 + 0.35), top - 1.6, 1.5, 2.6, { roof = HQ_ROOF, cone = 2.2, n = 6, lite = true, rich = true })
	end
	local rt = K.richCone(m, s / math.sqrt(2), roofH, x, top + 0.8, z, HQ_ROOF, 4, false, "")
	B.natFlag(m, x, rt - 0.3, z, flagH, "#8b3a2b")
	return rt
end

-- estágio 1: forte de madeira (paliçada de toras, casa-forte com mirante, torres de vigia, fogueira)
local function hqFort(m, x: number, z: number, y: number, lvl: number)
	local yard = B.box(m, 21.6, 0.2, 20.2, x, y - 0.1, z - 0.2, "#a88457", M.Ground)
	yard.CastShadow = false
	local TORA, TORA2 = "#9a6a3c", "#86592f"
	local function logs(x0: number, z0: number, x1: number, z1: number)
		local len = math.max(math.abs(x1 - x0), math.abs(z1 - z0))
		local n = math.floor(len / 1.2)
		for i = 0, n - 1 do
			local f = (i + 0.5) / n
			local hh = 3.2 + ((i * 7) % 3) * 0.3
			B.cyl(m, 1.15, hh, x0 + (x1 - x0) * f, y, z0 + (z1 - z0) * f, i % 2 == 0 and TORA or TORA2, M.Wood)
		end
		-- travessa por dentro (amarra as toras)
		local cxm, czm = (x0 + x1) / 2, (z0 + z1) / 2
		local alongX = math.abs(x1 - x0) > math.abs(z1 - z0)
		B.box(m, alongX and len or 0.3, 0.35, alongX and 0.3 or len, cxm, y + 2.2, czm, K.WOOD, M.Wood).CastShadow = false
	end
	local X, VB, VF = 10.4, -9.8, 9.0
	logs(x - X, z + VB, x + X, z + VB)
	logs(x - X, z + VB, x - X, z + VF)
	logs(x + X, z + VB, x + X, z + VF)
	logs(x - X, z + VF, x - 2.6, z + VF)
	logs(x + 2.6, z + VF, x + X, z + VF)
	-- portão: torreão de toras por cima, telhadinho, estandarte e tochas
	for _, s in { -1, 1 } do
		B.cyl(m, 1.5, 5.6, x + s * 2.3, y, z + VF, TORA2, M.Wood)
		K.torch(m, x + s * 3.2, y, z + VF + 1.1, 1.5)
	end
	B.box(m, 6.2, 0.6, 2.4, x, y + 4.2, z + VF, K.WOOD, M.WoodPlanks)
	B.box(m, 6.0, 1.0, 0.25, x, y + 4.8, z + VF + 1.1, TORA, M.WoodPlanks).CastShadow = false
	B.gable(m, 6.2, 2.8, x, y + 6.0, z + VF, FORT_ROOF, M.Slate)
	for _, s in { -1, 1 } do
		B.box(m, 0.3, 1.4, 0.3, x + s * 2.9, y + 4.8, z + VF - 1.0, TORA2, M.Wood).CastShadow = false
		B.box(m, 0.3, 1.4, 0.3, x + s * 2.9, y + 4.8, z + VF + 1.0, TORA2, M.Wood).CastShadow = false
	end
	B.banner(m, CFrame.new(x, y + 4.0, z + VF + 1.25), 1.6, 2.0, HQ_BANNER, K.GOLD, true)
	-- torres de vigia de madeira nos cantos da frente, com telhadinho, tocha e bandeirinha
	for _, sx in { -1, 1 } do
		local tx, tz = x + sx * 8.0, z + 6.6
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			B.box(m, 0.45, 6.8, 0.45, tx + c[1] * 1.15, y, tz + c[2] * 1.15, TORA2, M.Wood)
		end
		B.box(m, 0.25, 0.25, 2.9, tx + 1.15, y + 3.0, tz, TORA, M.Wood).CastShadow = false
		B.box(m, 3.2, 0.3, 3.2, tx, y + 5.4, tz, K.WOOD, M.WoodPlanks)
		B.box(m, 3.2, 0.8, 0.2, tx, y + 5.7, tz + 1.5, TORA, M.WoodPlanks).CastShadow = false
		B.box(m, 0.2, 0.8, 3.2, tx + 1.5, y + 5.7, tz, TORA, M.WoodPlanks).CastShadow = false
		local ct = K.richCone(m, 2.15, 2.0, tx, y + 6.8, tz, FORT_ROOF, 4, true)
		B.flag(m, tx, ct - 0.5, tz, 2.4, HQ_BANNER)
		K.torch(m, tx - 0.9 * sx, y + 5.7, tz + 0.9, 0.8)
	end
	-- casa-forte: térreo de pedra em blocos, sobrado de madeira com varanda, mirante e a bandeira
	local kx, kz = x - 0.6, z - 2.8
	local top = K.body(m, 8.2, 4.4, 6.8, kx, y, kz, 31, 3)
	B.box(m, 9.0, 3.0, 7.6, kx, top, kz, "#a0703f", M.WoodPlanks)
	for _, u in { -4.0, -1.35, 1.35, 4.0 } do
		B.box(m, 0.32, 3.0, 0.2, kx + u, top, kz + 3.85, K.WOOD, M.Wood).CastShadow = false
	end
	B.box(m, 9.4, 0.3, 0.3, kx, top + 1.5, kz + 3.9, K.WOOD, M.Wood).CastShadow = false
	hqWindowsZ(m, kx, kz + 3.8, top + 1.5, 7.0, 3, 0.8, 0.9)
	hqWindowsX(m, kx + 4.5, kz, top + 1.5, 5.0, 2, 0.8, 0.9)
	K.richCone(m, 6.25, 3.0, kx, top + 3.0, kz, FORT_ROOF, 4, true)
	-- mirante de toras em cima do telhado
	local my = top + 4.4
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		B.box(m, 0.3, 2.6, 0.3, kx + c[1] * 0.9, my, kz + c[2] * 0.9, TORA2, M.Wood).CastShadow = false
	end
	B.box(m, 2.4, 0.6, 2.4, kx, my + 0.4, kz, TORA, M.WoodPlanks).CastShadow = false
	local mt = K.richCone(m, 1.65, 1.7, kx, my + 2.6, kz, FORT_ROOF, 4, true)
	K.finial(m, kx, mt - 0.5, kz)
	B.natFlag(m, kx, mt + 0.3, kz, 4, "#8b3a2b")
	K.gate(m, CFrame.new(kx, y + 0.1, kz + 3.45), 1.8, 1.8)
	B.banner(m, CFrame.new(kx - 2.6, y + 3.8, kz + 3.45), 1.2, 2.0, HQ_BANNER, K.GOLD, true)
	B.banner(m, CFrame.new(kx + 2.6, y + 3.8, kz + 3.45), 1.2, 2.0, HQ_BANNER, K.GOLD, true)
	hqChimney(m, kx - 2.8, top + 1.0, kz - 2.0, 4.0)
	-- alpendre de lenha, fogueira (fogo de verdade), caixotes e a sentinela fazendo a ronda no pátio
	B.box(m, 3.4, 2.2, 3.6, x - 7.6, y, z + 2.6, TORA, M.WoodPlanks)
	B.gable(m, 3.6, 3.8, x - 7.6, y + 2.2, z + 2.6, FORT_ROOF, M.Slate, math.pi / 2)
	local keep = B.lift
	B.setLift(keep + y)
	B.campfire(m, x + 3.6, z + 4.6)
	B.setLift(keep)
	for i, c in { { 7.0, -5.4 }, { 8.0, -4.4 }, { 7.2, -4.2 } } do
		B.box(m, 1.1, 1.1, 1.1, x + c[1], y + (i == 3 and 1.1 or 0), z + c[2], "#8a6a3a", M.WoodPlanks, i * 0.4)
	end
	-- poço com telhadinho e fardos de feno
	local wx, wz = x + 6.8, z + 0.6
	B.cyl(m, 2.0, 0.9, wx, y, wz, K.STONE_DK, M.Cobblestone)
	B.cyl(m, 1.5, 0.1, wx, y + 0.82, wz, WATER, M.Glass).CastShadow = false
	for _, s in { -1, 1 } do
		B.box(m, 0.25, 2.2, 0.25, wx + s * 0.85, y, wz, TORA2, M.Wood).CastShadow = false
	end
	B.gable(m, 2.4, 1.8, wx, y + 2.2, wz, FORT_ROOF, M.Slate)
	for i, c in { { -6.6, -6.2 }, { -5.2, -6.6 } } do
		local hb = B.part(m, Vector3.new(1.4, 1.3, 1.3), CFrame.new(x + c[1], y + 0.65, z + c[2]) * CFrame.Angles(0, i * 0.5, math.pi / 2), "#e2c25a", M.Fabric, Enum.PartType.Cylinder)
		hb.CastShadow = false
	end
	K.patrol(m, Vector3.new(x - 5.5, 0, z + 6.4), Vector3.new(x + 5.0, 0, z + 6.4), y, "#5a6b3a", lvl)
end

BUILD.hq = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	pad(m, x, z, w, d)
	local y = 1.1
	if t == 1 then
		hqFort(m, x, z, y, lvl)
		return
	end
	-- medidas da muralha por estágio (cresce um pouco e ocupa melhor o lote)
	local X = ({ 0, 9.8, 10.0, 10.2, 10.5 })[t]
	local VF = ({ 0, 8.0, 8.2, 8.4, 8.6 })[t]
	local VB = ({ 0, -9.0, -9.2, -9.4, -9.7 })[t]
	local wh = ({ 0, 3.4, 3.9, 4.2, 4.5 })[t]
	local gw = t >= 3 and 4.4 or 3.8
	-- terraço de pedra com escadaria (estágio 3+)
	if t >= 3 then
		local zc = z + (VF + VB) / 2
		y = hqTerrace(m, x, zc, y, X * 2 + 1.6, VF - VB + 1.8, t >= 5 and 1.1 or 0.9, gw + 1.8)
	end
	local yard = B.box(m, X * 2 - 0.8, 0.12, VF - VB - 0.8, x, y, z + (VF + VB) / 2, "#cbbd9c", M.Pavement)
	yard.CastShadow = false
	hqCurtain(m, x, z, y, X, VF, VB, wh, gw + 2.4)
	-- torres de canto: frente (com janelas e bandeira) e fundo (mais altas, só silhueta)
	local tdF = ({ 0, 3.6, 4.2, 4.6, 5.4 })[t]
	local tdB = ({ 0, 2.8, 3.6, 4.0, 4.6 })[t]
	for _, s in { -1, 1 } do
		if t >= 5 then
			-- baluartes com ameias, bandeirão e holofote
			local bx, bz = x + s * X, z + VF
			local tt = K.tower(m, bx, bz, y, tdF, wh + 3.0, { wins = 2, rich = true })
			-- ameias miúdas em volta do terraço do baluarte
			for i = 0, 11 do
				local a = (i + 0.5) / 12 * math.pi * 2
				local r = tdF / 2 + 0.25
				B.box(m, 0.75, 0.8, 0.6, bx + math.cos(a) * r, tt, bz + math.sin(a) * r, K.STONE, M.Limestone, -a + math.pi / 2).CastShadow = false
			end
			hqBigFlag(m, bx - s * 0.9, tt, bz - 0.9, 8.5, HQ_BANNER)
			hqSearchlight(m, bx + s * 0.8, tt, bz + 0.9, s > 0 and 0 or math.pi)
		else
			K.tower(m, x + s * X, z + VF, y, tdF, wh + 3.0 + t * 0.6, { roof = HQ_ROOF, cone = tdF * 1.5, n = 8, wins = 2, flag = 3.2, flagCol = HQ_BANNER, rich = true })
		end
		local hb = wh + 4.0 + t * 1.1
		K.tower(m, x + s * X, z + VB, y, tdB, hb, { roof = HQ_ROOF, cone = tdB * (t >= 4 and 1.6 or 1.4), n = t >= 4 and 8 or 6, lite = t < 4, wins = 0, flag = t >= 4 and 2.6 or nil, flagCol = HQ_BANNER, rich = true })
	end
	-- torres do meio das muralhas laterais (estágio 4+)
	if t >= 4 then
		for _, s in { -1, 1 } do
			K.tower(m, x + s * X, z + (VF + VB) / 2, y, 2.8, wh + 2.4, { roof = HQ_ROOF, cone = 3.4, n = 6, lite = true, rich = true })
		end
	end
	hqGatehouse(m, x, z + VF, y, gw, wh + (t >= 5 and 3.0 or 1.8), t >= 3, t >= 5)
	if t >= 3 then
		for _, s in { -1, 1 } do
			local mx = x + s * ((gw + 2.4) / 2 + 1.85 + X - tdF / 2) / 2
			B.banner(m, CFrame.new(mx, y + wh - 0.55, z + VF + 0.62), 1.1, wh * 0.55, HQ_BANNER, K.GOLD, true)
		end
	end
	K.birds(m, x - 1, ({ 0, 17, 25, 27, 35 })[t], z - 3, 6 + t * 0.5, t >= 4 and 5 or 3, lvl)
	-- ciprestes enfileirados por dentro das muralhas laterais
	for _, s in { -1, 1 } do
		for _, zz in { VF - 2.6, VF - 5.0 } do
			hqCypress(m, x + s * (X - 2.1), y, z + zz, 2.4 + t * 0.15)
		end
	end
	-- guardas na ronda da muralha
	local gy = y + wh
	K.patrol(m, Vector3.new(x - X + 2.4, 0, z + VF - 0.15), Vector3.new(x - gw / 2 - 2.6, 0, z + VF - 0.15), gy, "#3f5a8a", lvl)
	if t >= 3 then
		K.patrol(m, Vector3.new(x + X - 0.15, 0, z + VF - 3.0), Vector3.new(x + X - 0.15, 0, z + VB + 3.2), gy, "#3f5a8a", lvl * 3)
	end
	if t >= 5 then
		K.patrol(m, Vector3.new(x + gw / 2 + 2.6, 0, z + VF - 0.15), Vector3.new(x + X - 2.6, 0, z + VF - 0.15), gy, "#8a3f3f", lvl * 2)
	end

	if t == 2 then
		-- castelo: menagem de pedra com ameias, torre quadrada de pirâmide e duas guaritas
		local kx, kz = x - 0.4, z - 3.2
		local top = K.body(m, 9.6, 7.6, 6.6, kx, y, kz, 41, 4)
		hqWindowsZ(m, kx, kz + 3.3, y + 5.5, 7.0, 3, 0.85, 1.3)
		hqWindowsZ(m, kx, kz + 3.3, y + 2.8, 7.0, 2, 0.8, 1.1)
		hqWindowsX(m, kx + 4.8, kz, y + 5.5, 4.2, 2, 0.8, 1.3)
		K.gate(m, CFrame.new(kx, y + 0.1, kz + 3.35), 1.7, 1.9)
		B.banner(m, CFrame.new(kx - 2.2, top - 1.3, kz + 3.35), 1.2, 2.3, HQ_BANNER, K.GOLD, true)
		B.banner(m, CFrame.new(kx + 2.2, top - 1.3, kz + 3.35), 1.2, 2.3, HQ_BANNER, K.GOLD, true)
		K.crenel(m, 9.6, 6.6, kx, top, kz)
		for _, s in { -1, 1 } do
			K.tower(m, kx + s * 4.9, kz + 3.4, top - 2.2, 1.7, 2.2, { roof = HQ_ROOF, cone = 2.4, n = 6, lite = true, rich = true })
		end
		-- torre quadrada no fundo da menagem
		local tx, tz = kx - 1.6, kz - 0.9
		local ts = 4.4
		local t2 = K.body(m, ts, 5.8, ts, tx, top - 0.35, tz, 42, 2)
		K.window(m, CFrame.new(tx, top + 2.8, tz + ts / 2 + 0.07), 0.9, 1.4)
		K.window(m, CFrame.new(tx + ts / 2 + 0.07, top + 2.8, tz) * CFrame.Angles(0, math.pi / 2, 0), 0.9, 1.4)
		K.crenel(m, ts, ts, tx, t2, tz, 1.5)
		local rt = K.richCone(m, ts / math.sqrt(2), 4.8, tx, t2 + 0.2, tz, HQ_ROOF, 4, false, "")
		B.natFlag(m, tx, rt - 0.3, tz, 4, "#8b3a2b")
		hqVane(m, kx + 4.9, top + 3.3, kz + 3.4)
		hqChimney(m, kx + 3.0, top, kz - 1.8, 2.4)
		hqYard(m, x, y, kz + 3.6, z + VF - 1.4, X, gw)
		hqGarden(m, x, z + 4.2, y, false)
		return
	end
	if t == 3 then
		-- fortaleza: salão comprido de telhado azul e, atrás, a torre de menagem alta com guaritas
		local kx, kz = x, z - 2.0
		local top = K.body(m, 12, 6.0, 5.4, kx, y, kz, 51, 4)
		hqWindowsZ(m, kx, kz + 2.7, y + 4.0, 10, 5, 0.8, 1.4)
		hqWindowsX(m, kx + 6.0, kz, y + 4.0, 3.4, 2, 0.8, 1.4)
		K.gate(m, CFrame.new(kx, y + 0.1, kz + 2.75), 1.8, 1.7)
		for _, s in { -1, 1 } do
			B.banner(m, CFrame.new(kx + s * 3.4, top - 0.9, kz + 2.75), 1.1, 2.2, HQ_BANNER, K.GOLD, true)
		end
		hqRoof(m, 12, 5.4, kx, top - 0.1, kz, 2.6, 0)
		for _, u in { -3.4, 3.4 } do
			hqDormer(m, kx + u, top - 0.2, kz + 2.0)
		end
		hqVane(m, kx - 4.6, top + 2.6, kz)
		hqDonjon(m, x - 0.6, z - 5.6, y, 6.0, 14.5, 6.2, 52, 4.8)
		K.clock(m, CFrame.new(x - 0.6, y + 11.4, z - 5.6 + 3.2), 2.2)
		hqChimney(m, kx + 4.2, top, kz - 1.0, 3.4)
		hqYard(m, x, y, kz + 2.9, z + VF - 1.4, X, gw)
		hqGarden(m, x, z + 4.6, y, false)
		return
	end
	-- palácio (estágios 4 e 5): segundo terraço, corpo central com pórtico, alas de telhado azul e guaritas
	local kx, kz = x, z - (t >= 5 and 4.0 or 3.2)
	local yp = y
	if t >= 5 then
		yp = hqTerrace(m, kx, kz + 0.2, y, 17.0, 10.0, 1.0, 4.2)
	end
	local ph = t >= 5 and 7.4 or 8.6
	local pw, pd = 8.4, 7.0
	local top = K.body(m, pw, ph, pd, kx, yp, kz, 61, 3)
	hqWindowsZ(m, kx, kz + pd / 2, yp + ph * 0.72, 6.4, 3, 0.85, 1.4)
	hqWindowsX(m, kx + pw / 2, kz, yp + ph * 0.7, 4.4, 2, 0.85, 1.4)
	K.gate(m, CFrame.new(kx, yp + 0.1, kz + pd / 2 + 0.05), 2.0, 2.2)
	hqPortico(m, kx, kz + pd / 2, yp, 6.4, ph * 0.55, 4)
	K.crenel(m, pw, pd, kx, top, kz)
	for _, s in { -1, 1 } do
		local ax = kx + s * (pw / 2 + 2.2)
		local ah = ph - 1.6
		local at = K.body(m, 4.4, ah, 5.6, ax, yp, kz + 0.5, 62 + s, 1)
		hqWindowsZ(m, ax, kz + 0.5 + 2.8, yp + ah * 0.62, 2.6, 2, 0.75, 1.2)
		hqRoof(m, 5.8, 4.8, ax, at, kz + 0.5, 2.6, math.pi / 2)
		B.banner(m, CFrame.new(ax, at - 1.0, kz + 3.35), 1.3, 2.4, HQ_BANNER, K.GOLD, true)
		K.tower(m, ax + s * 2.4, kz + 3.3, yp, 2.0, ah + 1.4, { roof = HQ_ROOF, cone = 2.8, n = 6, lite = true, rich = true })
	end
	if t == 4 then
		-- cúpula dourada sobre o corpo central e duas torres redondas altas atrás
		local at = K.body(m, 6.0, 2.2, 6.0, kx, top - 0.35, kz - 0.4, 64, 0)
		K.clock(m, CFrame.new(kx, top + 0.75, kz - 0.4 + 3.12), 1.6)
		local dt = hqDome(m, kx, at, kz - 0.4, 5.4, 8, false)
		K.finial(m, kx, dt - 0.2, kz - 0.4, 1.2)
		B.natFlag(m, kx, dt + 0.9, kz - 0.4, 4.5, "#8b3a2b")
		for _, s in { -1, 1 } do
			K.tower(m, kx + s * 4.4, kz - 3.6, yp, 3.0, ph + 5.8, { roof = HQ_ROOF, cone = 4.8, n = 8, wins = 0, flag = 2.6, flagCol = HQ_BANNER, rich = true })
			K.statue(m, x + s * 2.6, y, z + 2.6, 0.62, 0)
		end
		hqChimney(m, kx - 2.6, top, kz - 2.6, 2.2)
		hqYard(m, x, y, kz + pd / 2 + 2.2, z + VF - 1.4, X, gw)
		hqGarden(m, x, z + 4.8, y, true, 4.4)
		-- holofotes dourados nos cantos do pátio
		for _, s in { -1, 1 } do
			local hx, hz = x + s * 7.4, z + 6.2
			B.cyl(m, 0.4, 2.6, hx, y, hz, "#3a3a36", M.Metal)
			local lamp = B.part(m, Vector3.new(0.9, 0.9, 1.3), CFrame.new(hx, y + 3.0, hz), "#fff2c2", M.Neon)
			lamp.CastShadow = false
			Anim.sway(lamp, CFrame.new(hx, y + 3.0, hz), 1.2, 0.4)
		end
		return
	end
	-- estágio 5: torre central altíssima (base quadrada com estandartes gigantes, guaritas, tambor com
	-- colunas, cúpula dourada, lanterna acesa e coroa girando) e quatro agulhas, as de trás ligadas por pontes
	local cz = kz - 0.6
	local ts = 6.6
	local t1 = K.body(m, ts, 10.4, ts, kx, top - 0.35, cz, 71, 2)
	B.banner(m, CFrame.new(kx, t1 - 0.8, cz + ts / 2 + 0.06), 2.8, 5.4, HQ_BANNER, K.GOLD, true)
	B.banner(m, CFrame.new(kx + ts / 2 + 0.06, t1 - 0.8, cz) * CFrame.Angles(0, math.pi / 2, 0), 2.8, 5.4, HQ_BANNER, K.GOLD, true)
	for _, c in { { -1, 1 }, { 1, 1 }, { 1, -1 } } do
		K.tower(m, kx + c[1] * (ts / 2 + 0.2), cz + c[2] * (ts / 2 + 0.2), t1 - 2.4, 1.6, 2.8, { roof = HQ_ROOF, cone = 2.8, n = 6, lite = true, rich = true })
	end
	local dt = hqDome(m, kx, t1, cz, 6.2, 10, true)
	B.cyl(m, 0.5, 0.6, kx, dt - 0.1, cz, K.GOLD, M.Metal).CastShadow = false
	hqCrown(m, kx, dt + 0.4, cz, 1.0)
	-- auréola: orbes dourados girando devagar em volta da coroa
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local orb = B.ball(m, 0.42, kx + math.cos(a) * 2.2, dt + 1.0 + (i % 2) * 0.4, cz + math.sin(a) * 2.2, "#ffe08a", M.Neon)
		orb.CastShadow = false
		Anim.orbit(orb, CFrame.new(kx, 0, cz), -0.4)
	end
	K.finial(m, kx, dt + 1.0, cz, 1.4)
	B.natFlag(m, kx, dt + 2.4, cz, 5, "#8b3a2b")
	-- agulhas de trás (altas, com pontes até a torre central) e da frente (nas pontas das alas)
	for _, s in { -1, 1 } do
		local sx, sz = kx + s * 7.0, kz - 3.6
		K.tower(m, sx, sz, yp, 2.8, 11.0, { roof = K.GOLD, cone = 5.4, n = 8, wins = 1, faceYaw = math.rad(s > 0 and 60 or 20), flag = 2.4, flagCol = HQ_BANNER, rich = true })
		K.statue(m, x + s * 3.3, y, z + 2.3, 0.7, 0)
		hqBridge(m, sx - s * 1.3, sz + 0.6, kx + s * (ts / 2), cz - 1.2, yp + 9.4)
	end
	hqChimney(m, kx - 3.0, top, kz - 2.8, 2.0)
	hqYard(m, x, y, kz + 5.2 + 2.1, z + VF - 1.4, X, gw)
	hqGarden(m, x, z + 5.0, y, true, 4.8)
end

-- ===================== Fortificação (muralha) =====================
-- baluarte de pedra clara igual à muralha (ameias, estandarte azul), torre de canhão girando no topo,
-- sacos de areia e arame farpado; holofote (2+), torreão redondo (3+), antiaéreo (4+)
local SAND, SAND_DK, SAND_BASE = Castle.STONE, "#c4ad86", Castle.STONE_DK
local DEF_DECK = "#6b7a45"
BUILD.defense = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	pad(m, x, z, w, d, "#8f8a7c")
	local bw, bd, bh = w * 0.66, d * 0.6, 4 + t * 0.3
	local bx = x - w * 0.08
	-- laje do teto verde-oliva (de cima, a fortificação se lê como casamata militar) e quinas chanfradas
	local top = body(m, bw, bh, bd, bx, 1.1, z, SAND, M.Sandstone, t >= 5 and P.gold or SAND_DK, SAND_BASE, DEF_DECK)
	for _, c in { { 1, 1 }, { -1, 1 }, { 1, -1 } } do
		local q = B.part(m, Vector3.new(0.9, bh - 0.4, 0.9), CFrame.new(bx + c[1] * bw / 2, 1.3 + bh / 2, z + c[2] * bd / 2) * CFrame.Angles(0, math.rad(45), 0), SAND_DK, M.Sandstone)
		q.CastShadow = false
	end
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
	-- anel de sacos de areia em volta da torre de canhão (silhueta redonda bem visível de cima)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2 + math.pi / 6
		B.part(m, Vector3.new(1.7, 0.75, 0.8), CFrame.new(tx + math.cos(a) * 2.5, ty + 0.38, tz + math.sin(a) * 2.5) * CFrame.Angles(0, -a + math.pi / 2, 0), "#b9a77a", M.Fabric).CastShadow = false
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

-- ===================== Estilo novo dos prédios da cidade (todos menos QG e fortificação) =====================
-- Cada estágio troca o material e os remates: 1 madeira, 2 enxaimel (reboco e vigas), 3 tijolo com cantaria,
-- 4 pedra clara com ouro, 5 pedra nobre com ornamentos dourados. Telhados com fileiras de telhas, pomos
-- dourados, platô de pedra com quinas e vida em volta (fumaça, bandeirinhas, engrenagens, guindastes).
local STY = {
	{ wall = "#c99a5e", wallM = M.WoodPlanks, trim = "#74492b", trimM = M.Wood, stone = "#9a8f80", top = "#8f7a52", topM = M.Ground, roofM = M.WoodPlanks },
	{ wall = "#f0e2c0", wallM = M.SmoothPlastic, trim = "#6a4227", trimM = M.Wood, stone = "#a39a8a", top = "#b9ab8c", topM = M.Cobblestone, roofM = M.Slate },
	{ wall = "#b9583d", wallM = M.Brick, trim = "#eadfc4", trimM = M.SmoothPlastic, stone = "#a8a090", top = "#c4b89c", topM = M.Pavement, roofM = M.Slate },
	{ wall = "#e7d9b8", wallM = M.Limestone, trim = "#fbf4e2", trimM = M.SmoothPlastic, stone = "#b3ab98", top = "#d2c7ad", topM = M.Pavement, roofM = M.Slate },
	{ wall = "#f3ead4", wallM = M.Marble, trim = "#fffaf0", trimM = M.Marble, stone = "#bdb4a0", top = "#ddd3bb", topM = M.Pavement, roofM = M.Slate },
}
-- platô do lote (topo em y = 1.1): pedra bruta e terra (1), calçamento (2), cantaria clara (3),
-- quinas com capitéis (4) e bolas douradas nas quinas (5). top = cor do chão por cima (opcional)
local function plinth(m, x, z, w, d, t: number, top: string?, topM: Enum.Material?)
	local S = STY[t]
	if t == 1 then
		B.box(m, w * 0.98, 0.45, d * 0.98, x, 0, z, S.stone, M.Slate)
		B.box(m, w * 0.94, 0.65, d * 0.94, x, 0.45, z, top or S.top, topM or M.Ground)
		return 1.1
	end
	B.box(m, w * 0.98, 0.5, d * 0.98, x, 0, z, P.stoneD, M.Slate)
	B.box(m, w * 0.95, 0.52, d * 0.95, x, 0.4, z, S.stone, M.Cobblestone)
	if t >= 3 then
		local band = B.box(m, w * 0.96, 0.14, d * 0.96, x, 0.84, z, S.trim, M.SmoothPlastic)
		band.CastShadow = false
	end
	B.box(m, w * 0.91, 0.2, d * 0.91, x, 0.9, z, top or S.top, topM or S.topM)
	if t >= 4 then
		for _, c in { { -1, 1 }, { 1, 1 }, { 1, -1 } } do
			local cx, cz = x + c[1] * w * 0.44, z + c[2] * d * 0.44
			B.box(m, 1.1, 0.6, 1.1, cx, 0.9, cz, S.trim, M.SmoothPlastic)
			if t >= 5 then
				B.ball(m, 0.75, cx, 1.75, cz, P.gold, M.Foil).CastShadow = false
			end
		end
	end
	return 1.1
end
-- paredes com rodapé, quinas por estágio (toras, vigas, cantaria, pilastras com capitel dourado) e cornija;
-- devolve a altura do topo da cornija
local function walls(m, sx, sy, sz, x, y, z, t: number, col: string?, mat: Enum.Material?)
	local S = STY[t]
	B.box(m, sx, sy, sz, x, y, z, col or S.wall, mat or S.wallM)
	B.box(m, sx + 0.3, 0.6, sz + 0.3, x, y, z, P.stoneD, M.Slate)
	local qc = t == 1 and "#7a5232" or S.trim
	for _, c in { { -1, 1 }, { 1, 1 }, { 1, -1 } } do
		local q = B.box(m, t == 1 and 0.6 or 0.7, sy - 0.3, t == 1 and 0.6 or 0.7, x + c[1] * sx / 2, y + 0.3, z + c[2] * sz / 2, qc, t <= 2 and M.Wood or S.trimM)
		q.CastShadow = false
		if t >= 5 then
			B.box(m, 0.95, 0.35, 0.95, x + c[1] * sx / 2, y + sy - 0.55, z + c[2] * sz / 2, P.gold, M.Foil).CastShadow = false
		end
	end
	if t == 2 then
		-- enxaimel: viga no meio da fachada da frente e da lateral
		local b1 = B.box(m, sx + 0.05, 0.3, 0.15, x, y + sy * 0.55, z + sz / 2 + 0.02, S.trim, M.Wood)
		b1.CastShadow = false
		local b2 = B.box(m, 0.15, 0.3, sz + 0.05, x + sx / 2 + 0.02, y + sy * 0.55, z, S.trim, M.Wood)
		b2.CastShadow = false
	end
	if t >= 3 and sy >= 3 then
		-- cinta de cantaria entre os andares (só nas faces da câmera)
		local c1 = B.box(m, sx + 0.12, 0.26, 0.12, x, y + sy * 0.5, z + sz / 2 + 0.03, S.trim, S.trimM)
		c1.CastShadow = false
		local c2 = B.box(m, 0.12, 0.26, sz + 0.12, x + sx / 2 + 0.03, y + sy * 0.5, z, S.trim, S.trimM)
		c2.CastShadow = false
	end
	B.box(m, sx + 0.7, 0.5, sz + 0.7, x, y + sy, z, t == 1 and "#7a5232" or S.trim, t == 1 and M.Wood or S.trimM)
	if t >= 5 then
		local g = B.box(m, sx + 0.75, 0.14, sz + 0.75, x, y + sy + 0.12, z, P.gold, M.Foil)
		g.CastShadow = false
	end
	return y + sy + 0.5
end
-- telhado de telhas: B.roof com duas fileiras salientes por água, cumeeira (dourada a partir do estágio 4)
-- e pomos dourados nas pontas. Mesmos parâmetros do B.roof (cumeeira ao longo do X local girado por rotY)
local function tiles(m, sx, sz, x, y, z, h, wall: string, roofCol: string, rotY: number?, t: number)
	local S = STY[t]
	B.roof(m, sx, sz, x, y, z, h, wall, roofCol, rotY, S.roofM, t >= 4 and P.gold or (t >= 3 and S.trim or roofCol))
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, rotY or 0, 0)
	local half = sz / 2
	local a = math.atan2(h, half)
	local ov = math.min(0.9, sz * 0.09)
	local row = shade(roofCol, 0.28)
	for _, sgn in { -1, 1 } do
		for _, f in (sz < 4.5 and { 0.55 } or { 0.35, 0.72 }) do
			-- fileira: ponto da água a uma fração f da cumeeira até o beiral, um pouco por fora
			local cf = base * CFrame.new(0, h * (1 - f), sgn * half * f) * CFrame.Angles(sgn * a, 0, 0) * CFrame.new(0, 0.48, 0)
			local p = B.part(m, Vector3.new(sx + ov * 1.4, 0.16, 0.38), cf, row, S.roofM)
			p.CastShadow = false
		end
	end
	-- tábuas de beiral (madeira, creme ou ouro) nas bordas dos oitões e óculo aceso no meio de cada oitão
	local slope = math.sqrt(half * half + h * h)
	local bc = t >= 5 and P.gold or (t <= 2 and S.trim or (t >= 4 and P.gold or S.trim))
	for _, e in { -1, 1 } do
		for _, sgn in { -1, 1 } do
			local cf = base * CFrame.new(e * (sx / 2 + ov * 0.7 + 0.06), h / 2, sgn * half / 2) * CFrame.Angles(sgn * a, 0, 0) * CFrame.new(0, 0.42, sgn * (ov / 2 - 0.1))
			local bb = B.part(m, Vector3.new(0.18, 0.34, slope + ov + 0.3), cf, bc, t >= 4 and M.Foil or S.trimM)
			bb.CastShadow = false
		end
		if t >= 2 and h >= 1.4 then
			local od = math.min(h * 0.42, sz * 0.2, 1.4)
			local ring = B.part(m, Vector3.new(0.14, od + 0.3, od + 0.3), base * CFrame.new(e * (sx / 2 + 0.05), h * 0.36, 0), t >= 4 and P.gold or S.trim, M.SmoothPlastic, Enum.PartType.Cylinder)
			ring.CastShadow = false
			local g = B.part(m, Vector3.new(0.16, od, od), base * CFrame.new(e * (sx / 2 + 0.08), h * 0.36, 0), "#2b3a4c", M.Glass, Enum.PartType.Cylinder)
			g.CastShadow = false
			B.lit(g)
		end
	end
	for _, e in { -1, 1 } do
		local tip = base * CFrame.new(e * (sx / 2 + ov * 0.6), h + 0.55, 0)
		if t >= 4 then
			B.part(m, Vector3.new(0.6, 0.6, 0.6), tip, P.gold, M.Foil, Enum.PartType.Ball).CastShadow = false
		elseif t >= 2 then
			B.part(m, Vector3.new(0.45, 0.45, 0.45), tip, S.trim, M.SmoothPlastic, Enum.PartType.Ball).CastShadow = false
		end
	end
end
-- chaminé com fumaça (pedra nos estágios 1–2, tijolo com capa depois)
local function stack(m, x, y, z, h, t: number, dark: boolean?)
	local c = B.box(m, 1, h, 1, x, y, z, t <= 2 and P.stoneD or P.brick, t <= 2 and M.Slate or M.Brick)
	B.box(m, 1.3, 0.35, 1.3, x, y + h, z, t <= 2 and "#3a302a" or STY[t].trim, M.SmoothPlastic)
	smoke(c, 1.4, dark)
	return c
end
-- varal de bandeirinhas (losangos alternando duas cores) entre dois pontos na altura y
local function bunting(m, x0, z0, x1, z1, y, n: number, c1: string, c2: string)
	local a, b = Vector3.new(x0, y, z0), Vector3.new(x1, y, z1)
	local cord = B.part(m, Vector3.new(0.08, 0.08, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), "#3a3a36", M.SmoothPlastic)
	cord.CastShadow = false
	local rot = math.atan2(-(x1 - x0), -(z1 - z0))
	for i = 1, n do
		local f = (i - 0.5) / n
		local p = a:Lerp(b, f) - Vector3.new(0, 0.25 + 0.5 * f * (1 - f), 0)
		local fl = B.part(m, Vector3.new(0.08, 0.7, 0.7), CFrame.new(p) * CFrame.Angles(0, rot + math.pi / 2, 0) * CFrame.Angles(math.pi / 4, 0, 0), i % 2 == 0 and c1 or c2, M.Fabric)
		fl.CastShadow = false
		Anim.sway(fl, CFrame.new(p), 0.18, 1.3, i)
	end
end
-- engrenagem dourada girando numa fachada (cf na face, +Z para fora)
local function gear(m, cf: CFrame, dia: number, col: string?)
	local c = col or P.gold
	local hub = B.part(m, Vector3.new(0.3, dia, dia), cf * CFrame.Angles(0, math.pi / 2, 0), c, M.Metal, Enum.PartType.Cylinder)
	local parts = { hub }
	for i = 0, 3 do
		local tooth = B.part(m, Vector3.new(dia * 1.35, dia * 0.22, 0.28), cf * CFrame.Angles(0, 0, i * math.pi / 4), c, M.Metal)
		tooth.CastShadow = false
		table.insert(parts, tooth)
	end
	local cfL = cf + Vector3.new(0, B.lift, 0)
	for _, p in parts do
		local off = cfL:ToObjectSpace(p.CFrame)
		Anim.add(p, function(tt)
			return cfL * CFrame.Angles(0, 0, tt * 0.8) * off
		end)
	end
end
-- árvore ou arbusto redondo (copa em duas bolas)
local function bush(m, x, y, z, s: number, flower: string?)
	B.ball(m, 1.6 * s, x, y + 0.6 * s, z, "#4f8a3c", M.Grass).CastShadow = false
	if flower then
		B.ball(m, 0.6 * s, x + 0.4 * s, y + 1.1 * s, z + 0.3 * s, flower, M.SmoothPlastic).CastShadow = false
	end
end

-- ===================== vida e máquinas dos prédios (peças animadas reaproveitadas) =====================
-- galinhas ciscando: corpo, cabeça que bica o chão e crista vermelha
local function chickens(m, x, y, z, n: number, gap: number)
	for i = 1, n do
		local cx = x + (i - 1) * gap
		local cz = z + ((i * 37) % 5 - 2) * 0.18
		local a = (i * 1.9) % 6.28
		local base = CFrame.new(cx, y, cz) * CFrame.Angles(0, a, 0)
		B.part(m, Vector3.new(0.55, 0.5, 0.75), base * CFrame.new(0, 0.42, 0), i % 3 == 0 and "#c98a4a" or "#f4f0e6", M.SmoothPlastic, Enum.PartType.Ball).CastShadow = false
		local head = B.part(m, Vector3.new(0.32, 0.32, 0.32), base * CFrame.new(0, 0.78, -0.32), "#f4f0e6", M.SmoothPlastic, Enum.PartType.Ball)
		head.CastShadow = false
		local comb = B.part(m, Vector3.new(0.08, 0.16, 0.18), base * CFrame.new(0, 0.97, -0.32), "#d23a2a", M.SmoothPlastic)
		comb.CastShadow = false
		local piv = base * CFrame.new(0, 0.6, -0.15) + Vector3.new(0, B.lift, 0)
		for _, p in { head, comb } do
			local off = piv:ToObjectSpace(p.CFrame)
			local ph = i * 1.3
			Anim.add(p, function(t: number)
				-- bica de vez em quando (pulso curto)
				local k = math.max(0, math.sin(t * 2.2 + ph)) ^ 6
				return piv * CFrame.Angles(-k * 0.9, 0, 0) * off
			end)
		end
	end
end

-- espantalho: estaca, braços, camisa xadrez, cabeça de palha e chapéu
local function scarecrow(m, x, y, z)
	B.box(m, 0.22, 2.6, 0.22, x, y, z, "#6b4a2a", M.Wood).CastShadow = false
	B.box(m, 2.0, 0.18, 0.18, x, y + 1.9, z, "#6b4a2a", M.Wood).CastShadow = false
	B.box(m, 0.8, 0.9, 0.4, x, y + 1.3, z, "#b8392b", M.Fabric).CastShadow = false
	B.ball(m, 0.6, x, y + 2.55, z, "#e8c55a", M.Fabric).CastShadow = false
	B.cyl(m, 1.0, 0.12, x, y + 2.75, z, "#7a5532", M.Fabric).CastShadow = false
	B.cyl(m, 0.5, 0.4, x, y + 2.8, z, "#7a5532", M.Fabric).CastShadow = false
end

-- esteira ao longo do X (de x0 a x1) com cargas andando em fila; glow = cargas em brasa
local function conveyor(m, x0, x1, z, y, n: number, col: string, glow: boolean?)
	local len = x1 - x0
	B.box(m, len, 0.35, 1.1, (x0 + x1) / 2, y + 0.75, z, "#2e3034", M.Metal)
	for _, sx in { x0 + 0.4, x1 - 0.4 } do
		B.box(m, 0.3, 0.75, 0.9, sx, y, z, "#4a4e54", M.Metal).CastShadow = false
	end
	local rl = B.box(m, len + 0.1, 0.12, 0.14, (x0 + x1) / 2, y + 1.08, z + 0.55, P.gold, M.Metal)
	rl.CastShadow = false
	local ly = B.lift
	for i = 1, n do
		local item = B.box(m, 0.9, 0.35, 0.6, x0, y + 1.1, z, col, glow and M.Neon or M.Metal)
		item.CastShadow = false
		Anim.add(item, function(t: number)
			local f = (t * 0.9 / len + i / n) % 1
			return CFrame.new(x0 + 0.5 + f * (len - 1), y + 1.28 + ly, z)
		end)
	end
end

-- radar: mastro, base e grade girando
local function radar(m, x, y, z, h: number, s: number?)
	local k = s or 1
	B.cyl(m, 0.3, h, x, y, z, "#8a8f96", M.Metal).CastShadow = false
	B.cyl(m, 0.7 * k, 0.35, x, y + h, z, "#4a4e54", M.Metal).CastShadow = false
	local grid = B.part(m, Vector3.new(2.6 * k, 1.0 * k, 0.18), CFrame.new(x, y + h + 0.9 * k, z + 0.2) * CFrame.Angles(math.rad(-15), 0, 0), "#d8dde2", M.DiamondPlate)
	grid.CastShadow = false
	local arm = B.part(m, Vector3.new(0.18, 0.18, 0.7), CFrame.new(x, y + h + 0.6 * k, z + 0.05), "#4a4e54", M.Metal)
	arm.CastShadow = false
	for _, p in { grid, arm } do
		Anim.orbit(p, CFrame.new(x, 0, z), 1.1)
	end
end

-- helicóptero pousado com o rotor girando devagar (frente para -Z)
local function helicopter(m, x, y, z, rotY: number, col: string)
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, rotY, 0)
	for _, sx in { -0.75, 0.75 } do
		B.part(m, Vector3.new(0.14, 0.14, 3.0), base * CFrame.new(sx, 0.1, 0), "#3a3a3e", M.Metal).CastShadow = false
	end
	B.part(m, Vector3.new(1.7, 1.5, 2.6), base * CFrame.new(0, 1.0, 0), col, M.Metal, Enum.PartType.Ball)
	B.part(m, Vector3.new(1.3, 0.8, 0.9), base * CFrame.new(0, 1.2, -0.9), "#2b3a4c", M.Glass).CastShadow = false
	B.part(m, Vector3.new(0.4, 0.4, 2.8), base * CFrame.new(0, 1.3, 2.3), col, M.Metal).CastShadow = false
	B.part(m, Vector3.new(0.12, 1.0, 0.6), base * CFrame.new(0, 1.75, 3.55), "#2f9a4c", M.SmoothPlastic).CastShadow = false
	B.part(m, Vector3.new(1.75, 0.28, 0.9), base * CFrame.new(0, 1.0, 0.2), "#2f9a4c", M.SmoothPlastic).CastShadow = false
	B.cyl(m, 0.3, 0.35, x, y + 1.75, z, "#3a3a3e", M.Metal).CastShadow = false
	for i = 0, 1 do
		local bl = B.part(m, Vector3.new(5.2, 0.06, 0.32), CFrame.new(x, y + 2.15, z) * CFrame.Angles(0, i * math.pi / 2, 0), "#2a2a2e", M.Metal)
		bl.CastShadow = false
		Anim.spin(bl, 2.5)
	end
end

-- bobina de Tesla: base, coluna com anéis, esfera e faíscas de néon piscando em volta
local function tesla(m, x, y, z, h: number)
	B.cyl(m, 1.5, 0.5, x, y, z, "#3a3e44", M.Metal)
	B.cyl(m, 0.6, h, x, y + 0.5, z, "#b87333", M.Metal)
	for _, f in { 0.35, 0.65 } do
		B.cyl(m, 1.1, 0.18, x, y + 0.5 + h * f, z, "#c9ced4", M.Metal).CastShadow = false
	end
	B.cyl(m, 1.8, 0.4, x, y + 0.5 + h, z, "#c9ced4", M.Metal).CastShadow = false
	B.ball(m, 1.0, x, y + 1.1 + h, z, "#e8ecf0", M.Metal).CastShadow = false
	local ly = B.lift
	for i = 1, 2 do
		local arc = B.part(m, Vector3.new(0.08, 0.08, 1.6), CFrame.new(x, y + 1.1 + h, z), "#9fd8ff", M.Neon)
		arc.CastShadow = false
		Anim.add(arc, function(t: number)
			-- salta de posição em posição (como um raio)
			local k = math.floor(t * 7 + i * 3)
			local a = (k * 2.39) % 6.283
			local tilt = ((k * 1.7) % 1.2) - 0.6
			return CFrame.new(x, y + 1.1 + h + ly, z) * CFrame.Angles(0, a, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.new(0, 0, -1.2)
		end)
	end
end

-- globo terrestre girando num pedestal de mármore (continentes giram junto)
local function globe(m, x, y, z, s: number)
	B.box(m, 1.3 * s, 1.0 * s, 1.3 * s, x, y, z, P.white, M.Marble)
	B.box(m, 1.45 * s, 0.16 * s, 1.45 * s, x, y + 0.92 * s, z, P.gold, M.Foil).CastShadow = false
	B.cyl(m, 0.2 * s, 0.6 * s, x, y + 1.0 * s, z, P.gold, M.Metal).CastShadow = false
	local gy = y + 1.0 * s + 0.6 * s + 0.85 * s
	B.ball(m, 1.7 * s, x, gy, z, "#3a7bd5", M.SmoothPlastic)
	local ring = B.cyl(m, 2.1 * s, 0.1, x, gy - 0.05, z, P.gold, M.Foil)
	ring.CastShadow = false
	for i, c in { { 0.55, 0.3, 0.2 }, { -0.4, -0.15, 0.45 }, { 0.1, 0.4, -0.55 } } do
		local o = Vector3.new(c[1], c[2], c[3]).Unit * 0.68 * s
		local land = B.part(m, Vector3.new(0.7, 0.55, 0.7) * s, CFrame.new(x + o.X, gy + o.Y, z + o.Z), i == 2 and "#e2c25a" or "#5fae4a", M.SmoothPlastic, Enum.PartType.Ball)
		land.CastShadow = false
		Anim.orbit(land, CFrame.new(x, 0, z), 0.5)
	end
end

-- ===================== Fazenda =====================
-- celeiro vermelho (madeira crua no estágio 1), silos de cúpula, canteiros, cerca, fardos de feno,
-- casinha com fumaça (1–2), trator (3+), moinho girando (4+), bandeirinhas da colheita (5)
BUILD.farm = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	local S = STY[t]
	local y0 = plinth(m, x, z, w, d, t, "#7a6a45")
	-- canteiros de trigo e verduras (fundo e esquerda)
	local cols = { "#e2bf4a", "#7fb043", "#d9a93a", "#93b84a" }
	for i = 0, 3 do
		B.box(m, w * 0.46, 0.55 + (i % 2) * 0.3, d * 0.15, x - w * 0.22, y0 - 0.2, z - d * 0.36 + i * d * 0.2, cols[i % 4 + 1], M.Grass)
	end
	-- cerca branca (1–2) ou mureta de pedra com capa clara (3+)
	local fx, fz = x + w * 0.46, z + d * 0.46
	if t <= 2 then
		local ra = B.box(m, w * 0.9, 0.5, 0.18, x, y0 + 0.4, fz, P.white, M.Wood)
		ra.CastShadow = false
		local rb = B.box(m, 0.18, 0.5, d * 0.9, fx, y0 + 0.4, z, P.white, M.Wood)
		rb.CastShadow = false
	else
		B.box(m, w * 0.5, 0.7, 0.5, x - w * 0.2, y0, fz, S.stone, M.Cobblestone)
		B.box(m, w * 0.52, 0.18, 0.62, x - w * 0.2, y0 + 0.7, fz, S.trim, M.SmoothPlastic).CastShadow = false
	end
	-- celeiro: oitão para a frente (+Z)
	local bx, bz = x + w * 0.22, z + d * 0.14
	local bw, bd, bh = 6, 7, 4.2 * k
	local wall = t == 1 and "#a8673a" or "#b8392b"
	local top = walls(m, bw, bh, bd, bx, y0, bz, t, wall, M.WoodPlanks)
	tiles(m, bd + 0.4, bw + 0.4, bx, top, bz, 3.2, wall, t == 1 and "#8a5a36" or "#4a5468", math.pi / 2, t)
	-- portão com X, porta do feno com luz e feno aparecendo
	local fz2 = bz + bd / 2 + 0.1
	door(m, CFrame.new(bx, y0, fz2), 2.8, 3, "#7a2219", P.white)
	for _, r in { 0.83, -0.83 } do
		local xb = B.part(m, Vector3.new(0.22, 3.8, 0.1), CFrame.new(bx, y0 + 1.5, fz2 + 0.2) * CFrame.Angles(0, 0, r), P.white, M.SmoothPlastic)
		xb.CastShadow = false
	end
	win(m, CFrame.new(bx, top + 1, fz2 + 0.05), 1.2, 1.1, S.trim)
	B.cylH(m, 1.7, 1.5, CFrame.new(bx + bw / 2 + 0.6, y0 + 0.85, bz + 1) * CFrame.Angles(0, math.pi / 2, 0), "#e8c55a", M.Grass)
	-- cúpula de ventilação no alto do celeiro com cata-vento girando (estágio 2+)
	if t >= 2 then
		local cy = top + 2.7
		B.box(m, 1.3, 1.1, 1.3, bx, cy, bz - 0.6, P.white, M.WoodPlanks)
		B.box(m, 0.9, 0.6, 0.08, bx, cy + 0.25, bz + 0.07, "#3a2a1e", M.SmoothPlastic).CastShadow = false
		B.roof(m, 1.5, 1.5, bx, cy + 1.1, bz - 0.6, 0.7, P.white, t == 1 and "#8a5a36" or "#4a5468", math.pi / 2, M.Slate, t >= 4 and P.gold or nil)
		hqVane(m, bx, cy + 1.75, bz - 0.6)
	end
	chickens(m, x + w * 0.1, y0, z + d * 0.42, t >= 3 and 4 or 3, w * 0.07)
	if t <= 3 then
		scarecrow(m, x - w * 0.22, y0, z - d * 0.06)
	end
	-- casinha da família com fumaça (estágios 1–2) ou silo de cúpula (2+)
	local sx, sz = x + w * 0.31, z - d * 0.3
	if t <= 2 then
		local hx = x - w * 0.02
		local htop = walls(m, 3.6, 2.6, 3, hx, y0, sz, t)
		tiles(m, 3.8, 3.2, hx, htop, sz, 1.5, S.wall, P.terra, 0, t)
		stack(m, hx - 1, htop, sz - 0.6, 2.2, t)
		win(m, CFrame.new(hx, y0 + 1.5, sz + 1.6), 0.9, 0.9, S.trim)
	end
	if t >= 2 then
		local sh = 7.5 * k
		B.cyl(m, 3.4, sh, sx, y0, sz, t == 2 and "#9a6a3e" or "#d8d4c8", t == 2 and M.WoodPlanks or M.Metal)
		B.cyl(m, 3.55, 0.5, sx, y0 + sh * 0.55, sz, t >= 4 and P.gold or P.red, t >= 4 and M.Foil or M.SmoothPlastic)
		B.part(m, Vector3.new(3.5, 3.5, 3.5), CFrame.new(sx, y0 + sh, sz), t >= 5 and P.gold or "#3f8f7a", t >= 5 and M.Foil or M.Metal, Enum.PartType.Ball)
		if t >= 4 then
			B.ball(m, 0.6, sx, y0 + sh + 1.9, sz, P.gold, M.Foil)
		end
	end
	if t >= 3 then
		local sh2 = 6 * k
		B.cyl(m, 3, sh2, sx - 3.3, y0, sz, "#d8d4c8", M.Metal)
		B.cyl(m, 3.15, 0.5, sx - 3.3, y0 + sh2 * 0.55, sz, t >= 4 and P.gold or P.red, t >= 4 and M.Foil or M.SmoothPlastic)
		B.part(m, Vector3.new(3.1, 3.1, 3.1), CFrame.new(sx - 3.3, y0 + sh2, sz), t >= 5 and P.gold or "#3f8f7a", t >= 5 and M.Foil or M.Metal, Enum.PartType.Ball)
	end
	-- fardos de feno
	for i = 0, (t >= 2 and 1 or 0) do
		B.cylH(m, 1.5, 1.3, CFrame.new(x - w * 0.36 + i * 1.7, y0 + 0.75, z + d * 0.36), "#e8c55a", M.Grass)
	end
	-- trator (estágio 3+)
	if t >= 3 then
		local tx, tz = x - w * 0.02, z + d * 0.34
		B.box(m, 1.8, 1.2, 2.6, tx, y0 + 0.2, tz, P.red, M.Metal)
		B.box(m, 1.4, 1.2, 1.2, tx, y0 + 1.4, tz + 0.5, P.red, M.Metal)
		B.cylH(m, 1.8, 0.5, CFrame.new(tx + 1, y0 + 0.7, tz + 0.7), "#1e1e1e")
		B.cylH(m, 1.8, 0.5, CFrame.new(tx - 1, y0 + 0.7, tz + 0.7), "#1e1e1e")
		local ex = B.cyl(m, 0.3, 1.2, tx + 0.5, y0 + 1.4, tz - 0.8, "#2a2a2a", M.Metal)
		smoke(ex, 0.6, true)
	end
	-- moinho com pás girando (estágio 4+)
	if t >= 4 then
		local mx, mz = x - w * 0.4, z + d * 0.06
		for i = 0, 2 do
			B.box(m, 2.2 - i * 0.5, 3.4, 2.2 - i * 0.5, mx, y0 - 0.2 + i * 3.4, mz, S.wall, S.wallM)
		end
		B.roof(m, 1.6, 1.6, mx, y0 + 10, mz, 1.1, S.wall, P.red, 0, M.Slate, P.gold)
		local hub = CFrame.new(mx + 1.1, y0 + 9.3, mz)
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
		bunting(m, x - w * 0.46, z + d * 0.47, x + w * 0.1, z + d * 0.47, y0 + 3, 6, P.red, P.gold)
		for i = 0, 2 do
			B.box(m, 1.3, 1.1, 1.3, x - w * 0.42 + i * 1.5, y0 - 0.2, z - d * 0.47, i % 2 == 0 and "#e07a3a" or "#c8322b", M.Grass)
		end
	end
end

-- ===================== Siderúrgica =====================
-- oficina de pedra com forja (1), galpão de tijolo com dentes de serra envidraçados (2+), forno em brasa,
-- chaminés com fumaça, alto-forno (3+), lingotes em brasa (4+), ponte rolante dourada (5)
BUILD.steelmill = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	local S = STY[t]
	local y0 = plinth(m, x, z, w, d, t, "#8a8478", M.Concrete)
	local hw, hd, hh = w * 0.74, d * 0.5, 5.2 * k
	if t == 1 then
		hw, hh = w * 0.5, 3.6
	end
	local hx, hz = x - w * 0.05 - (t == 1 and w * 0.12 or 0), z + d * 0.1
	local top = walls(m, hw, hh, hd, hx, y0, hz, t, t >= 3 and P.brick or nil, t >= 3 and M.Brick or nil)
	if t == 1 then
		tiles(m, hw + 0.3, hd + 0.3, hx, top, hz, 2.4, S.wall, "#6f5a4a", 0, t)
		stack(m, hx - hw / 2 + 1, top, hz - 1, 3.5, t, true)
	else
		-- dentes de serra: rampa descendo para -X, face envidraçada para +X (acende de noite)
		local n = t >= 4 and 4 or 3
		for i = 0, n - 1 do
			local px = hx - hw / 2 + hw / (2 * n) + i * hw / n
			B.wedge(m, Vector3.new(hd + 0.4, 2.4, hw / n), CFrame.new(px, top + 1.2, hz) * CFrame.Angles(0, math.pi / 2, 0), "#56657a", M.Slate)
			local g = B.part(m, Vector3.new(0.15, 1.7, hd * 0.85), CFrame.new(px + hw / (2 * n) + 0.05, top + 1.1, hz), "#2b3a4c", M.Glass)
			g.CastShadow = false
			B.lit(g)
		end
		if t >= 4 then
			local rid = B.box(m, hw, 0.25, 0.3, hx, top + 2.4, hz + hd / 2 + 0.15, P.gold, M.Foil)
			rid.CastShadow = false
		end
	end
	windowRow(m, hx, hz, hd / 2 + 0.08, hw * 0.86, y0 + hh * 0.58, t == 1 and 2 or 5, 0, 1.5, 1.6, S.trim)
	-- porta do forno em brasa com moldura de ferro
	local fx = x + w * 0.2 - (t == 1 and w * 0.12 or 0)
	B.part(m, Vector3.new(3.6, 3, 0.3), CFrame.new(fx, y0 + 1.5, hz + hd / 2 + 0.05), "#2a2a2a", M.Metal)
	local fire = B.part(m, Vector3.new(2.8, 2.3, 0.3), CFrame.new(fx, y0 + 1.3, hz + hd / 2 + 0.15), "#ff8a2a", M.Neon)
	fire.CastShadow = false
	local l = Instance.new("PointLight")
	l.Color = Color3.fromHex("#ff9a40")
	l.Range = 10
	l.Brightness = 1
	l.Parent = fire
	-- forja e bigorna ao ar livre (estágio 1)
	if t == 1 then
		local ox, oz = x + w * 0.3, z + d * 0.05
		B.box(m, 2, 1.2, 1.6, ox, y0, oz, P.stoneD, M.Slate)
		local br = B.box(m, 1.4, 0.2, 1, ox, y0 + 1.2, oz, "#ff7a2a", M.Neon)
		br.CastShadow = false
		B.box(m, 1.2, 0.5, 0.6, ox, y0, oz + 1.6, "#3a3a3a", M.Metal)
		B.roof(m, 3, 2.8, ox, y0 + 3, oz + 0.5, 0.8, "#7a5232", "#6f5a4a", 0, M.WoodPlanks)
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			B.box(m, 0.25, 3, 0.25, ox + c[1] * 1.3, y0, oz + 0.5 + c[2] * 1.2, "#6b4a2a", M.Wood)
		end
	end
	-- chaminés listradas com fumaça
	if t >= 2 then
		chimney(m, x - w * 0.32, y0, z - d * 0.3, 13 * k, 2.2)
	end
	if t >= 3 then
		chimney(m, x - w * 0.12, y0, z - d * 0.3, 15 * k, 2.4)
	end
	-- alto-forno (estágio 3+)
	if t >= 3 then
		local ax, az = x + w * 0.3, z - d * 0.28
		B.cyl(m, 4, 8 * k, ax, y0, az, "#4a4e52", M.CorrodedMetal)
		B.cyl(m, 4.3, 0.5, ax, y0 + 3 * k, az, "#e07a2a", M.Neon)
		B.cyl(m, 4.3, 0.4, ax, y0 + 6 * k, az, t >= 4 and P.gold or "#2f3236", t >= 4 and M.Foil or M.Metal)
		B.cyl(m, 2.6, 2.6, ax, y0 + 8 * k, az, "#3a3e42", M.Metal)
		B.cylH(m, 0.8, 5, CFrame.new(x + w * 0.1, 6.5 * k, az), "#5b5f63", M.Metal)
	end
	-- esteira levando lingotes em brasa para o forno (estágio 2+)
	if t >= 2 then
		conveyor(m, x - w * 0.24, x + w * 0.1, z + d * 0.42, y0, 3, "#ff8a2a", true)
	end
	if t >= 3 then
		gear(m, CFrame.new(hx + hw / 2 + 0.12, y0 + hh * 0.72, hz) * CFrame.Angles(0, math.pi / 2, 0), 2.0)
	end
	-- monte de carvão
	for i = 0, 2 do
		B.ball(m, 2.2 - i * 0.4, x + w * 0.37 + i * 0.6, y0 + 0.1, z + d * 0.42 - i * 0.5, "#1e1e20", M.Slate)
	end
	-- lingotes ainda em brasa (estágio 4+)
	if t >= 4 then
		for i = 0, 3 do
			local ig = B.box(m, 2, 0.5, 0.8, x - w * 0.35, y0 + i * 0.5, z + d * 0.42, i == 3 and "#ff9a3a" or "#9aa0a6", i == 3 and M.Neon or M.Metal, (i % 2) * 0.2)
			ig.CastShadow = false
		end
	end
	-- ponte rolante dourada com o carro indo e voltando (estágio 5)
	if t >= 5 then
		local gx = x + w * 0.45
		local cr = B.box(m, 0.6, 0.6, d * 0.9, gx, 9, z, P.gold, M.Metal)
		cr.CastShadow = false
		B.box(m, 0.6, 8, 0.6, gx, y0, z - d * 0.44, P.gold, M.Metal)
		B.box(m, 0.6, 8, 0.6, gx, y0, z + d * 0.44, P.gold, M.Metal)
		local cab = B.box(m, 1.2, 0.8, 1.2, gx, 8.2, z, "#2a2a2a", M.Metal)
		local hook = B.box(m, 0.15, 3, 0.15, gx, 5.2, z, "#2a2a2a", M.Metal)
		local load = B.box(m, 1.4, 0.6, 0.8, gx, 4.6, z, "#ff9a3a", M.Neon)
		for _, p in { cab, hook, load } do
			local c0 = p.CFrame
			Anim.add(p, function(tt)
				return c0 * CFrame.new(0, 0, math.sin(tt * 0.5) * d * 0.3)
			end)
		end
	end
end

-- ===================== Poço de petróleo =====================
-- torre de madeira (1–2) ou de aço listrada (3+), cavalos de bomba balançando, tanques brancos com faixa
-- (dourada no 5), casa de bombas com telhado de telhas, dutos, tambores e refinaria (4+)
local function oilTank(m, x, z, dia, h, y, band: string?)
	B.cyl(m, dia, h, x, y, z, "#e6e2d6", M.Metal)
	B.cyl(m, dia + 0.15, h * 0.18, x, y + h * 0.55, z, band or P.red, band and M.Foil or M.SmoothPlastic)
	B.cyl(m, dia + 0.3, 0.4, x, y + h, z, "#a7a398", M.Metal)
	B.cyl(m, dia * 0.6, 0.5, x, y + h + 0.4, z, "#bdb9ae", M.Metal)
	local lad = B.box(m, 0.5, h, 0.15, x + dia * 0.36, y, z + dia * 0.36, "#4a4a4a", M.Metal, -math.pi / 4)
	lad.CastShadow = false
end
BUILD.oilwell = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	local S = STY[t]
	local y0 = plinth(m, x, z, w, d, t, "#7d7258")
	-- poça de óleo
	B.cyl(m, 4.5, 0.12, x - w * 0.1, y0 - 0.02, z - d * 0.02, "#121214", M.Glass)
	B.pumpjack(m, x - w * 0.12, z + d * 0.27, 1, y0)
	if t >= 2 then
		B.pumpjack(m, x - w * 0.15, z - d * 0.16, 0.85, y0)
	end
	-- tanques
	local n = t >= 4 and 3 or t >= 2 and 2 or 1
	for i = 1, n do
		oilTank(m, x + w * 0.3, z + d * 0.32 - (i - 1) * d * 0.3, 4.2, 3.8 * k, y0, t >= 5 and P.gold or nil)
	end
	-- casa de bombas com telhado de telhas
	local px, pz = x - w * 0.36, z + d * 0.04
	local ptop = walls(m, 3, 2.6, 3.4, px, y0, pz, t)
	tiles(m, 3.4, 3.4, px, ptop, pz, 1.3, S.wall, P.terra, math.pi / 2, t)
	door(m, CFrame.new(px + 1.52, y0, pz) * CFrame.Angles(0, math.pi / 2, 0), 1.2, 1.9, "#5a3a22")
	-- torre de perfuração: madeira (1–2) ou aço vermelho e branco (3+), luz piscando no topo
	local th = (t <= 2 and 11 or 15) * k
	local bx, bz = x - w * 0.33, z - d * 0.36
	local leg = t <= 2 and "#7a5532" or "#b8322b"
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local base = Vector3.new(bx + c[1] * 2, y0, bz + c[2] * 2)
		local top = Vector3.new(bx + c[1] * 0.4, th, bz + c[2] * 0.4)
		B.part(m, Vector3.new(0.35, (top - base).Magnitude, 0.35), CFrame.lookAt((base + top) / 2, top) * CFrame.Angles(math.pi / 2, 0, 0), leg, t <= 2 and M.Wood or M.Metal)
	end
	for i = 1, (t <= 2 and 2 or 4) do
		local sz = 4 - i * 0.75 * (t <= 2 and 1.5 or 1)
		B.box(m, sz, 0.3, sz, bx, i * th / (t <= 2 and 3 or 5), bz, t <= 2 and "#7a5532" or (i % 2 == 0 and P.red or P.white), t <= 2 and M.Wood or M.Metal)
	end
	local beacon = B.ball(m, 0.6, bx, th + 0.3, bz, t >= 4 and P.gold or "#ff3b2f", M.Neon)
	beacon.CastShadow = false
	-- refinaria: coluna de destilação com plataformas e luz (estágio 4+)
	if t >= 4 then
		local rx, rz = x + w * 0.02, z - d * 0.4
		B.cyl(m, 1.4, 9 * k, rx, y0, rz, "#e6e2d6", M.Metal)
		for _, f in { 0.35, 0.7 } do
			B.cyl(m, 2.2, 0.25, rx, y0 + 9 * k * f, rz, "#4a4a4a", M.Metal)
		end
		local fl = B.ball(m, 0.8, rx, y0 + 9 * k + 0.5, rz, "#ff9a3a", M.Neon)
		fl.CastShadow = false
		local f = Instance.new("Fire")
		f.Size = 2
		f.Heat = 4
		f.Parent = fl
	end
	-- tocha de gás queimando no lugar do terceiro tanque (estágios 2–3)
	if t == 2 or t == 3 then
		local fx, fz = x + w * 0.3, z - d * 0.3
		B.cyl(m, 1.6, 0.4, fx, y0, fz, "#4a4a4a", M.Metal)
		B.cyl(m, 0.7, 7 * k, fx, y0 + 0.4, fz, "#e6e2d6", M.Metal)
		for _, f in { 0.3, 0.6 } do
			B.cyl(m, 0.85, 0.5, fx, y0 + 0.4 + 7 * k * f, fz, P.red, M.SmoothPlastic).CastShadow = false
		end
		local fl = B.ball(m, 0.7, fx, y0 + 0.6 + 7 * k, fz, "#ff9a3a", M.Neon)
		fl.CastShadow = false
		local fi = Instance.new("Fire")
		fi.Size = 2
		fi.Heat = 5
		fi.Parent = fl
	end
	-- dutos amarelos (dourados no 5) e tambores, com volantes de válvula girando
	B.cylH(m, 0.6, w * 0.5, CFrame.new(x + w * 0.05, y0 + 0.3, z - d * 0.43), P.gold, t >= 5 and M.Foil or M.Metal)
	if t >= 2 then
		for _, vx in { -0.12, 0.18 } do
			B.box(m, 0.25, 0.7, 0.25, x + w * vx, y0 + 0.3, z - d * 0.43 + 0.35, "#4a4a4a", M.Metal).CastShadow = false
			gear(m, CFrame.new(x + w * vx, y0 + 1.15, z - d * 0.43 + 0.5), 0.8, t >= 4 and P.gold or P.red)
		end
	end
	B.barrels(m, x + w * 0.05, z + d * 0.42, t >= 3 and 3 or 2, "#2f4f7a")
	if t >= 5 then
		bunting(m, x - w * 0.46, z + d * 0.47, x + w * 0.2, z + d * 0.47, y0 + 3, 6, P.red, P.gold)
	end
end

-- ===================== Casa da Moeda =====================
-- casinha-cofre de madeira com baús (1–2) e templo de mármore com colunata, frontão com moeda de ouro,
-- barras de ouro e guaritas (3+); cúpula dourada (5)
BUILD.mint = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	local S = STY[t]
	local y0 = plinth(m, x, z, w, d, t)
	if t <= 2 then
		local hx, hz = x - w * 0.04, z - d * 0.1
		local top = walls(m, w * 0.6, 3.6 * k, d * 0.42, hx, y0, hz, t)
		tiles(m, w * 0.6 + 0.3, d * 0.42 + 0.3, hx, top, hz, 2.4, S.wall, t == 1 and "#8c5a34" or "#a8463a", 0, t)
		windowRow(m, hx, hz, d * 0.21 + 0.08, w * 0.45, y0 + 2.1, 2, 0, 1, 1.2, S.trim)
		door(m, CFrame.new(hx, y0, hz + d * 0.21 + 0.1), 1.6, 2.4, "#4a3420", "#3a3a36")
		-- placa com moeda de ouro e toldo
		local coin = B.part(m, Vector3.new(0.3, 1.6, 1.6), CFrame.new(hx, y0 + 3.2, hz + d * 0.21 + 0.45) * CFrame.Angles(0, math.pi / 2, 0), P.gold, M.Foil, Enum.PartType.Cylinder)
		Anim.spin(coin, 1.6)
		if t == 2 then
			B.awning(m, CFrame.new(hx + w * 0.18, y0 + 2.6, hz + d * 0.21 + 0.1), 2.6, 1.2, 4, "#2f6a5a", P.white)
		end
		stack(m, hx + w * 0.22, top, hz - 1, 2.4, t)
		-- baús de moedas na frente
		for _, sx in { -1, 1 } do
			local cx2, cz2 = x + sx * w * 0.3, z + d * 0.36
			B.box(m, 1.6, 1, 1.1, cx2, y0, cz2, "#7a5232", M.WoodPlanks)
			B.box(m, 1.4, 0.3, 0.9, cx2, y0 + 1, cz2, P.gold, M.Foil).CastShadow = false
		end
		bush(m, x - w * 0.4, y0, z - d * 0.4, 1)
		return
	end
	-- pódio com degraus
	local py = y0 + 0.9
	B.box(m, w * 0.8, py - y0, d * 0.66, x, y0, z - d * 0.04, "#ddd5c0", M.Marble)
	local fz = z - d * 0.04 + d * 0.33
	for i = 0, 1 do
		B.box(m, w * 0.56, 0.3 * (i + 1), 0.9, x, y0, fz + 1.4 - i * 0.9, "#ece6d6", M.Marble)
	end
	-- cela (corpo) e colunata
	local cw, cd, chh = w * 0.62, d * 0.4, 5.6 * k
	local cz = z - d * 0.12
	local top = walls(m, cw, chh, cd, x, py, cz, t, t == 3 and "#e6dcc6" or "#f3eddd", M.Marble)
	windowRow(m, x, cz, cw / 2 + 0.08, cd * 0.7, py + chh * 0.5, 2, math.pi / 2, 1, 2.2, P.gold)
	door(m, CFrame.new(x, py, cz + cd / 2 + 0.1), 2.2, 3.4, "#7a5a32", P.gold)
	local colZ = cz + cd / 2 + 2.2
	local nc = t >= 4 and 5 or 3
	for i = 0, nc do
		local cx = x - cw / 2 + 0.6 + i * (cw - 1.2) / nc
		B.cyl(m, 0.9, chh, cx, py, colZ, "#fbf8ee", M.Marble)
		if t >= 5 then
			B.box(m, 1.2, 0.35, 1.2, cx, py + chh - 0.35, colZ, P.gold, M.Foil).CastShadow = false
		end
	end
	-- entablamento e telhado de telhas com o frontão virado para +Z
	B.box(m, cw + 0.8, 0.7, cd + 3.2, x, top - 0.5, cz + 1.1, "#e8e0cc", M.Marble)
	B.box(m, cw + 0.9, 0.2, 0.2, x, top - 0.1, colZ + 0.75, P.gold, M.Metal)
	tiles(m, cd + 3.4, cw + 1, x, top + 0.2, cz + 1.1, 2.6, "#f3eddd", t == 3 and "#2f6a5a" or "#2a5f8a", math.pi / 2, t)
	-- moeda de ouro no frontão
	local coin = B.part(m, Vector3.new(0.35, 1.9, 1.9), CFrame.new(x, top + 1.1, colZ + 1.0) * CFrame.Angles(0, math.pi / 2, 0), P.gold, M.Foil, Enum.PartType.Cylinder)
	Anim.spin(coin, 1.2)
	-- volante dourado do cofre na porta
	gear(m, CFrame.new(x, py + 1.7, cz + cd / 2 + 0.3), 1.1)
	-- barras de ouro empilhadas
	for i = 0, (t >= 4 and 3 or 2) do
		local gb = B.box(m, 1.4, 0.5, 0.7, x + w * 0.38, py + i * 0.5, fz - 0.6 - (i % 2) * 0.3, P.gold, M.Foil, i * 0.3)
		gb.CastShadow = false
	end
	-- guaritas listradas com telhado vermelho
	for _, sx in { -1, 1 } do
		local gx, gz = x + sx * w * 0.42, z + d * 0.42
		B.box(m, 1.6, 2.4, 1.6, gx, y0, gz, P.white, M.WoodPlanks)
		B.roof(m, 2, 2, gx, y0 + 2.4, gz, 0.8, P.white, P.red, 0, M.Slate, t >= 4 and P.gold or nil)
	end
	if t >= 4 then
		local tr = B.truck(m, "#3d4630")
		tr:PivotTo(CFrame.new(x - w * 0.3, y0 + B.lift, z + d * 0.4) * CFrame.Angles(0, math.pi / 2, 0))
	end
	-- cúpula dourada atrás do frontão (estágio 5)
	if t >= 5 then
		B.cyl(m, 4.2, 1.2, x, top + 1, cz - 1.2, "#f3eddd", M.Marble)
		B.part(m, Vector3.new(3.8, 3.8, 3.8), CFrame.new(x, top + 2.2, cz - 1.2), P.gold, M.Foil, Enum.PartType.Ball)
		B.spire(m, x, top + 4, cz - 1.2, 1.6)
	end
end

-- ===================== Quartel (infantaria) =====================
-- barracas de lona e cabana (1), alojamentos com telhado de telhas verdes (2+), pátio de formatura,
-- torre de vigia (2+), soldados marchando, palanque com estandarte (4+), torre do relógio dourada (5)
BUILD.barracks = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local S = STY[t]
	local y0 = plinth(m, x, z, w, d, t, "#a08a5c")
	if t == 1 then
		B.tent(m, x - w * 0.3, z - d * 0.28, 0)
		B.tent(m, x - w * 0.02, z - d * 0.3, 0.1)
		B.campfire(m, x - w * 0.2, z + d * 0.05)
		local htop = walls(m, 4.4, 2.6, 3.6, x - w * 0.3, y0, z + d * 0.3, t)
		tiles(m, 4.6, 3.8, x - w * 0.3, htop, z + d * 0.3, 1.5, S.wall, "#56703e", 0, t)
		stack(m, x - w * 0.3 - 1.4, htop, z + d * 0.3 - 0.8, 2, t)
	else
		-- alojamentos: oitão para +X
		local n = t >= 3 and 3 or 2
		for i = 1, n do
			local hx, hz = x - w * 0.2, z - d * 0.36 + (i - 1) * 4.9
			local lw, ld = w * 0.52, 3.8
			local htop = walls(m, lw, 2.8, ld, hx, y0, hz, t)
			tiles(m, lw + 0.3, ld + 0.3, hx, htop, hz, 1.6, S.wall, "#56703e", 0, t)
			windowRow(m, hx, hz, ld / 2 + 0.08, lw * 0.7, y0 + 1.4, 2, 0, 0.9, 1, S.trim)
			door(m, CFrame.new(hx + lw / 2 + 0.05, y0, hz) * CFrame.Angles(0, math.pi / 2, 0), 1.2, 2, "#4a3420", S.trim)
		end
	end
	-- pátio de formatura com faixa branca, mastro e soldados treinando
	B.box(m, w * 0.36, 0.12, d * 0.62, x + w * 0.29, y0 - 0.2, z + d * 0.1, "#c9b483", M.Sand)
	local ln = B.box(m, w * 0.36, 0.14, 0.25, x + w * 0.29, y0 - 0.2, z - d * 0.21, P.white, M.SmoothPlastic)
	ln.CastShadow = false
	B.natFlag(m, x + w * 0.42, y0 - 0.2, z - d * 0.32, 10 + t, "#56603e")
	local rows = t >= 2 and 3 or 2
	for r = 0, rows - 1 do
		for c = 0, 2 do
			local s = B.trooper(m, CFrame.new(x + w * 0.2 + c * 2, y0 - 0.2, z + d * 0.38 - r * 2.2) * CFrame.Angles(0, math.pi / 2, 0), "#5e6b45")
			-- marcando passo
			for _, p in s:GetChildren() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					Anim.bob(p, 0.15, 6, (r + c) % 2 * math.pi)
				end
			end
		end
	end
	-- alvo de treino de tiro no canto do pátio (estágio 2+)
	if t >= 2 then
		local ax, az = x + w * 0.45, z + d * 0.4
		for _, sz in { -0.5, 0.5 } do
			B.box(m, 0.18, 2.4, 0.18, ax, y0 - 0.2, az + sz, "#6b4a2a", M.Wood).CastShadow = false
		end
		for i, c in { { 1.7, "#f2efe6" }, { 1.15, "#c8322b" }, { 0.55, P.gold } } do
			local disc = B.part(m, Vector3.new(0.12 + i * 0.03, c[1], c[1]), CFrame.new(ax - 0.1 - i * 0.03, y0 + 1.9, az), c[2], M.SmoothPlastic, Enum.PartType.Cylinder)
			disc.CastShadow = false
		end
	end
	-- torre de vigia: madeira (2–3) ou pedra com telhado cônico de telhas (4+)
	if t >= 2 then
		local vx, vz = x - w * 0.4, z + d * 0.4
		if t <= 3 then
			for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
				B.box(m, 0.35, 6, 0.35, vx + c[1] * 0.9, y0 - 0.2, vz + c[2] * 0.9, "#6b4a2a", M.Wood)
			end
			B.box(m, 2.6, 0.9, 2.6, vx, y0 + 5.8, vz, "#8a6a42", M.WoodPlanks)
			tiles(m, 2.8, 2.8, vx, y0 + 7.7, vz, 1.1, "#8a6a42", "#56703e", 0, t)
		else
			B.cyl(m, 2.8, 7, vx, y0 - 0.2, vz, S.wall, S.wallM)
			B.cyl(m, 3.4, 0.6, vx, y0 + 6.8, vz, S.trim, M.SmoothPlastic)
			B.part(m, Vector3.new(3.6, 3.2, 3.6), CFrame.new(vx, y0 + 7.4 + 0.9, vz), "#56703e", M.Slate, Enum.PartType.Ball)
			B.ball(m, 0.6, vx, y0 + 10.4, vz, P.gold, M.Foil)
		end
	end
	-- palanque do comandante com estandarte (estágio 4+)
	if t >= 4 then
		local px, pz = x + w * 0.45, z + d * 0.1
		B.box(m, 1.4, 1.2, 3, px, y0 - 0.2, pz, "#8a6a42", M.WoodPlanks)
		B.box(m, 0.2, 0.9, 3, px - 0.6, y0 + 1, pz, P.gold, M.Foil)
		B.banner(m, CFrame.new(px + 0.72, y0 + 0.9, pz) * CFrame.Angles(0, math.pi / 2, 0), 1.2, 0.9, "#b8322b", P.gold, true)
	end
	if t >= 5 then
		bunting(m, x + w * 0.1, z - d * 0.46, x + w * 0.46, z - d * 0.46, y0 + 3.4, 5, "#56703e", P.gold)
	end
end

-- ===================== Base de artilharia =====================
-- casamata circular de concreto e sacos de areia, obuseiro virando, munição e bunker; abrigo de madeira (1),
-- bunker com rede (3+), segundo canhão (4+), anel de cantaria com remates dourados (5)
BUILD.artillery = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local S = STY[t]
	local k = 1 + math.min(lvl, 25) * 0.02
	local y0 = plinth(m, x, z, w, d, t, "#8f7a52")
	-- anel de concreto (cantaria no 4+), chão de areia e sacos de areia
	B.cyl(m, 13.4, 0.5, x, y0 - 0.2, z, t >= 4 and S.trim or "#8a877a", t >= 4 and M.Limestone or M.Concrete)
	B.cyl(m, 10.6, 0.55, x, y0 - 0.2, z, "#c2a878", M.Sand)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		B.box(m, 3.4, 1.5, 1.4, x + math.cos(a) * 6, y0 + 0.3, z + math.sin(a) * 6, i % 2 == 0 and "#b9a77a" or "#a8966a", M.Fabric, -a + math.pi / 2)
	end
	if t >= 5 then
		for i = 0, 3 do
			local a = i / 4 * math.pi * 2 + math.pi / 4
			B.ball(m, 0.8, x + math.cos(a) * 6.7, y0 + 0.7, z + math.sin(a) * 6.7, P.gold, M.Foil).CastShadow = false
		end
	end
	-- obuseiro que vira de um lado para o outro
	local piv = CFrame.new(x, y0 + 1.1, z)
	local parts = {
		B.box(m, 3.4, 1.4, 3, x, y0 + 0.4, z, "#56603e", M.Metal),
		B.cylH(m, 1 * k, 7.5 * k, CFrame.new(x + 3 * k, y0 + 2.5, z) * CFrame.Angles(0, 0, math.rad(22)), "#4a5238", M.Metal),
		B.cylH(m, 1.4 * k, 1.2, CFrame.new(x + 6.4 * k, y0 + 2.5 + 2.65 * k, z) * CFrame.Angles(0, 0, math.rad(22)), t >= 4 and P.gold or "#3a4028", M.Metal),
		B.box(m, 0.2, 2, 3.4, x + 1.6, y0 + 1.5, z, "#4f5a3a", M.Metal),
		B.box(m, 4, 0.5, 0.5, x - 2.4, y0 + 0.3, z - 0.8, "#4a5238", M.Metal, -0.25),
		B.box(m, 4, 0.5, 0.5, x - 2.4, y0 + 0.3, z + 0.8, "#4a5238", M.Metal, 0.25),
	}
	for _, sgn in { -1, 1 } do
		table.insert(parts, B.cylH(m, 2.2, 0.5, CFrame.new(x, y0 + 1.1, z + sgn * 1.75) * CFrame.Angles(0, math.pi / 2, 0), "#2a2a2a"))
	end
	for _, p in parts do
		Anim.sway(p, piv, 0.7, 0.25)
	end
	B.crates(m, x - w * 0.42, z + d * 0.3, t >= 2 and 3 or 2, 4)
	-- cápsulas de munição de latão (estágio 2+)
	if t >= 2 then
		for i = 0, 3 do
			B.cylH(m, 0.7, 2, CFrame.new(x + w * 0.36, y0 + 0.15 + (i % 2) * 0.7, z - d * 0.4 + i * 0.75), "#d4a73a", M.Metal)
		end
	end
	-- abrigo de toras com telhado de telhas (1–2) ou bunker com rede de camuflagem (3+)
	local ux, uz = x - w * 0.32, z - d * 0.34
	if t <= 2 then
		local atop = walls(m, 4, 2.2, 3, ux, y0, uz, t)
		tiles(m, 4.2, 3.2, ux, atop, uz, 1.2, S.wall, "#5d6640", 0, t)
	else
		B.box(m, 4, 2.4, 3, ux, y0 - 0.2, uz, t >= 4 and S.wall or "#7a776a", t >= 4 and S.wallM or M.Concrete)
		B.box(m, 4.6, 0.35, 3.6, ux, y0 + 2.2, uz, "#5d6b3e", M.Fabric)
		B.box(m, 2.4, 0.4, 0.1, ux, y0 + 1.3, uz + 1.52, "#16181a", M.SmoothPlastic)
		radar(m, ux + 1.0, y0 + 2.55, uz - 0.4, 1.8, 0.9)
	end
	-- segundo canhão e bandeira (estágio 4+)
	if t >= 4 then
		local p2 = CFrame.new(x + w * 0.3, y0 + 0.4, z + d * 0.36)
		B.box(m, 1.6, 0.8, 1.4, x + w * 0.3, y0 - 0.2, z + d * 0.36, "#4f5a3a", M.Metal)
		B.cylH(m, 0.6, 4, p2 * CFrame.Angles(0, -math.pi / 2, math.rad(30)) * CFrame.new(1.6, 0, 0), "#3a3a36", M.Metal)
		B.natFlag(m, x - w * 0.44, y0 - 0.2, z - d * 0.05, 8, "#56603e")
	end
end

-- ===================== Fábrica de tanques =====================
-- oficina de tábuas (1) e hangar em arco com fachada de tijolo (2+), portão listrado, engrenagem girando,
-- escritório de telhas, tanques prontos, pórtico rolante dourado com o carro andando (4+)
BUILD.tankfactory = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	local S = STY[t]
	local y0 = plinth(m, x, z, w, d, t, "#8a8478", M.Concrete)
	local hx, hz = x - w * 0.08, z - d * 0.14
	if t == 1 then
		-- oficina de tábuas com portão aberto
		local ow, od = w * 0.55, d * 0.5
		local top = walls(m, ow, 4, od, hx, y0, hz, t)
		tiles(m, ow + 0.3, od + 0.3, hx, top, hz, 2.2, S.wall, "#6a5a4a", 0, t)
		B.box(m, ow * 0.6, 3.2, 0.2, hx, y0, hz + od / 2 + 0.05, "#1e1e20", M.SmoothPlastic)
	else
		local hw, hl = w * 0.6 * k, d * 0.56
		hw = math.min(hw, w * 0.78)
		B.part(m, Vector3.new(hl, hw, hw), CFrame.new(hx, y0, hz) * CFrame.Angles(0, math.pi / 2, 0), "#62738a", M.CorrodedMetal, Enum.PartType.Cylinder)
		B.box(m, hw, 1, hl, hx, y0 - 0.2, hz, "#8a8478", M.Concrete)
		for i = 0, 2 do
			local rib = B.part(m, Vector3.new(0.4, hw + 0.25, hw + 0.25), CFrame.new(hx, y0, hz - hl / 2 + 0.4 + i * (hl - 0.8) / 2) * CFrame.Angles(0, math.pi / 2, 0), t >= 4 and P.gold or "#4a5668", M.Metal, Enum.PartType.Cylinder)
			rib.CastShadow = false
		end
		-- fachada em arco de tijolo (pedra no 4+) com moldura clara, portão listrado e engrenagem girando
		local fz = hz + hl / 2
		B.part(m, Vector3.new(0.5, hw + 1, hw + 1), CFrame.new(hx, y0, fz) * CFrame.Angles(0, math.pi / 2, 0), S.trim, M.SmoothPlastic, Enum.PartType.Cylinder)
		B.part(m, Vector3.new(0.6, hw + 0.2, hw + 0.2), CFrame.new(hx, y0, fz + 0.1) * CFrame.Angles(0, math.pi / 2, 0), t >= 4 and S.wall or P.brick, t >= 4 and S.wallM or M.Brick, Enum.PartType.Cylinder)
		B.box(m, hw * 0.62, hw * 0.36 + 0.4, 0.2, hx, y0, fz + 0.45, P.gold, M.Metal)
		B.box(m, hw * 0.5, hw * 0.36, 0.2, hx, y0, fz + 0.55, "#2a3038", M.DiamondPlate)
		gear(m, CFrame.new(hx, y0 + hw * 0.36 + 1.6, fz + 0.5), 1.8)
	end
	-- escritório com telhado de telhas (lado +X)
	local ox, oz = x + w * 0.34, z - d * 0.22
	local otop = walls(m, 4, 3.4, 5, ox, y0, oz, t)
	tiles(m, 5.4, 4.4, ox, otop, oz, 1.6, S.wall, P.terra, math.pi / 2, t)
	windowRow(m, ox, oz, 2.05, 4, y0 + 1.7, 2, math.pi / 2, 1, 1.2, S.trim)
	-- tanques prontos na frente; do estágio 3 em diante o da direita roda para lá e para cá no teste
	if t >= 3 then
		local tm = Instance.new("Model")
		tm.Name = "TanqueTeste"
		B.root(tm)
		B.tank(tm, CFrame.Angles(0, math.pi / 2, 0), "#5c6b4a", 0.8)
		tm.Parent = m
		local zt = z + d * 0.35
		Anim.path(tm, { Vector3.new(x - w * 0.04, 0, zt), Vector3.new(x + w * 0.34, 0, zt) }, 2.4, y0 + B.lift, lvl)
	else
		B.tank(m, CFrame.new(x + w * 0.2, y0, z + d * 0.34) * CFrame.Angles(0, math.rad(-70), 0), "#6b6a4a", 0.85)
	end
	if t >= 2 then
		B.tank(m, CFrame.new(x - w * 0.28, y0, z + d * 0.36) * CFrame.Angles(0, math.rad(-100), 0), "#56603e", 0.75)
	end
	-- pórtico rolante com o carro andando (estágio 4+)
	if t >= 4 then
		for _, sx in { -1, 1 } do
			B.box(m, 0.6, 9, 0.6, x + sx * w * 0.44, y0, z + d * 0.44, P.gold, M.Metal)
		end
		B.box(m, w * 0.9, 0.6, 0.8, x, y0 + 8.9, z + d * 0.44, P.gold, M.Metal)
		local cab = B.box(m, 1.2, 0.8, 1.2, x - w * 0.1, y0 + 8.1, z + d * 0.44, "#2a2a2a", M.Metal)
		local hook = B.box(m, 0.15, 3, 0.15, x - w * 0.1, y0 + 5.1, z + d * 0.44, "#2a2a2a", M.Metal)
		for _, p in { cab, hook } do
			local c0 = p.CFrame
			Anim.add(p, function(tt)
				return c0 * CFrame.new(math.sin(tt * 0.45) * w * 0.3, 0, 0)
			end)
		end
	end
	if t >= 2 then
		chimney(m, x + w * 0.4, y0, z - d * 0.42, 9 * k, 1.6, "#5b5f63")
	end
	if t >= 5 then
		bunting(m, x - w * 0.46, z + d * 0.47, x + w * 0.0, z + d * 0.47, y0 + 3, 5, P.red, P.gold)
	end
end

-- ===================== Hospital =====================
-- clínica de madeira (1) e bloco branco de vários andares (2+), pavilhão de entrada com telhado de telhas e
-- cruz verde, ambulância com sirene, jardim, círculo branco no terraço (4+) e cúpula dourada (5)
BUILD.hospital = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	local S = STY[t]
	local y0 = plinth(m, x, z, w, d, t)
	local floors = t >= 3 and 3 or t == 2 and 2 or 1
	local fh = 2.7 * k
	local hh = floors * fh
	local bw, bd = w * 0.72, d * 0.46
	local bz = z - d * 0.1
	local wallC = t == 1 and S.wall or (t >= 4 and S.wall or "#f4f2ec")
	local top = walls(m, bw, hh, bd, x, y0, bz, t, wallC, t == 1 and M.WoodPlanks or (t >= 4 and S.wallM or M.Concrete))
	for f = 0, floors - 1 do
		local y = y0 + 1.4 + f * fh
		if f < floors - 1 then
			B.box(m, bw + 0.15, 0.3, bd + 0.15, x, y0 + (f + 1) * fh - 0.25, bz, t >= 4 and P.gold or "#7fb7c9", t >= 4 and M.Foil or M.SmoothPlastic).CastShadow = false
		end
		windowRow(m, x - bw * 0.22, bz, bd / 2 + 0.08, bw * 0.4, y, 2, 0, 1.1, 1.3, S.trim)
		windowRow(m, x + bw * 0.3, bz, bd / 2 + 0.08, bw * 0.3, y, 2, 0, 1.1, 1.3, S.trim)
		windowRow(m, x, bz, bw / 2 + 0.08, bd * 0.75, y, 3, math.pi / 2, 1.1, 1.3, S.trim)
	end
	if t <= 2 then
		tiles(m, bw + 0.3, bd + 0.3, x, top, bz, 2.4, wallC, P.red, 0, t)
		stack(m, x - bw * 0.36, top, bz - 1, 2.6, t)
	else
		-- terraço com cruz verde (a cruz vermelha é símbolo protegido), sobre círculo branco a partir do 4
		local dk = B.box(m, bw - 0.5, 0.12, bd - 0.5, x, top - 0.05, bz, "#a9adb2", M.Concrete)
		dk.CastShadow = false
		if t >= 4 then
			B.cyl(m, 7, 0.2, x, top, bz, "#fbfbf8", M.SmoothPlastic)
		end
		for _, sz in { Vector3.new(5, 0.3, 1.5), Vector3.new(1.5, 0.3, 5) } do
			local p = B.part(m, sz, CFrame.new(x, top + 0.2, bz), "#2f9a4c", M.SmoothPlastic)
			p.CastShadow = false
		end
		if t >= 4 then
			helicopter(m, x + bw * 0.08, top + 0.3, bz, math.rad(-60), "#f4f2ec")
		end
	end
	-- pavilhão de entrada com oitão de telhas e cruz verde
	local ex, ez = x - bw * 0.02, bz + bd / 2 + 1.4
	local eh = fh + 1
	local etop = walls(m, 4.4, eh, 2.8, ex, y0, ez, t, wallC, t == 1 and M.WoodPlanks or M.Concrete)
	tiles(m, 3.2, 5, ex, etop - 0.4, ez, 1.8, wallC, P.red, math.pi / 2, t)
	for _, sz in { Vector3.new(1.6, 0.5, 0.15), Vector3.new(0.5, 1.6, 0.15) } do
		local p = B.part(m, sz, CFrame.new(ex, etop + 0.3, ez + 1.62), "#2f9a4c", M.Neon)
		p.CastShadow = false
	end
	door(m, CFrame.new(ex, y0, ez + 1.42), 2, 2.4, "#8fb3c9", P.white)
	B.awning(m, CFrame.new(ex, y0 + eh - 0.5, ez + 1.45), 4.4, 1.4, 4, "#2f8f6f", P.white)
	-- ambulância com sirene piscando (estágio 2+); carroça de maca no 1
	if t >= 2 then
		local amb = Instance.new("Model")
		B.root(amb)
		B.box(amb, 2.4, 2.2, 4.2, 0, 0.6, 0, "#f1efe8", M.Metal)
		B.box(amb, 2.45, 0.4, 4.25, 0, 1.4, 0, "#d9332b", M.SmoothPlastic)
		local siren = B.box(amb, 0.8, 0.3, 0.8, 0, 2.8, -1, "#d9332b", M.Neon)
		for _, wv in { { 1.2, 1.3 }, { -1.2, 1.3 }, { 1.2, -1.3 }, { -1.2, -1.3 } } do
			B.cylH(amb, 1, 0.4, CFrame.new(wv[1], 0.5, wv[2]), "#1e1e1e")
		end
		amb:PivotTo(CFrame.new(x + w * 0.3, y0 + B.lift, z + d * 0.36) * CFrame.Angles(0, math.pi / 2, 0))
		amb.Parent = m
		Anim.spin(siren, 3)
	else
		B.box(m, 1.2, 0.5, 2.6, x + w * 0.3, y0 + 0.4, z + d * 0.36, "#f2efe6", M.Fabric)
	end
	-- canteiro com sebe e bandeira branca (estágio 2+)
	if t >= 2 then
		B.box(m, 3.6, 0.8, 1.6, x - w * 0.34, y0, z + d * 0.4, P.green, M.Grass)
		bush(m, x - w * 0.42, y0 + 0.6, z + d * 0.4, 0.8, "#f2c6d8")
		B.flag(m, x - w * 0.42, y0, z + d * 0.2, 7, "#fbfbf8")
	end
	-- cúpula dourada sobre o terraço (estágio 5)
	if t >= 5 then
		B.cyl(m, 3.6, 1, x - bw * 0.3, top, bz - bd * 0.15, S.trim, M.Marble)
		B.part(m, Vector3.new(3.2, 3.2, 3.2), CFrame.new(x - bw * 0.3, top + 1, bz - bd * 0.15), P.gold, M.Foil, Enum.PartType.Ball)
	end
end

-- ===================== Centro de Pesquisa =====================
-- oficina de madeira com luneta (1) e prédio moderno com faixa de vidro (2+), antena parabólica girando,
-- tanques de líquido verde brilhando, observatório (3+), claraboias (4+) e cúpula dourada (5)
BUILD.lab = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	local S = STY[t]
	local y0 = plinth(m, x, z, w, d, t, "#9a9a96", M.Concrete)
	local hh = 6.2 * k
	local bw, bd = w * 0.68, d * 0.55
	local bx, bz = x - w * 0.05, z - d * 0.05
	local top
	if t == 1 then
		hh = 3.6
		top = walls(m, bw, hh, bd, bx, y0, bz, t)
		tiles(m, bw + 0.3, bd + 0.3, bx, top, bz, 2.2, S.wall, "#6a5a48", 0, t)
		windowRow(m, bx, bz, bd / 2 + 0.08, bw * 0.7, y0 + 2, 2, 0, 1, 1.2, S.trim)
		door(m, CFrame.new(bx - bw * 0.25, y0, bz + bd / 2 + 0.05), 1.6, 2.4, "#4a3420", S.trim)
		stack(m, bx + bw * 0.3, top, bz - 1, 2.2, t)
		-- luneta no tripé
		local tx, tz = x + w * 0.34, z + d * 0.33
		for i = 0, 2 do
			local a = i / 3 * math.pi * 2
			B.part(m, Vector3.new(0.2, 2.6, 0.2), CFrame.new(tx + math.cos(a) * 0.5, y0 + 1.2, tz + math.sin(a) * 0.5) * CFrame.Angles(math.sin(a) * 0.3, 0, -math.cos(a) * 0.3), "#6b4a2a", M.Wood).CastShadow = false
		end
		B.cylH(m, 0.6, 2.4, CFrame.new(tx, y0 + 2.7, tz) * CFrame.Angles(0, 0.6, math.rad(35)), "#3a3a3a", M.Metal)
	else
		top = walls(m, bw, hh, bd, bx, y0, bz, t, t >= 4 and S.wall or "#e8edf0", t >= 4 and S.wallM or M.Concrete)
		local dk = B.box(m, bw - 0.5, 0.12, bd - 0.5, bx, top - 0.05, bz, "#9aa3ab", M.Concrete)
		dk.CastShadow = false
		-- faixas de vidro azul (frente e lado)
		local g1 = B.box(m, bw * 0.9, hh * 0.32, 0.3, bx, y0 + hh * 0.5, bz + bd / 2, "#3f7fb8", M.Glass)
		B.lit(g1)
		local g2 = B.box(m, 0.3, hh * 0.32, bd * 0.8, bx + bw / 2, y0 + hh * 0.5, bz, "#3f7fb8", M.Glass)
		B.lit(g2)
		B.box(m, bw + 0.1, 0.3, bd + 0.1, bx, y0 + hh * 0.5 - 0.3, bz, t >= 4 and P.gold or "#5a7896", t >= 4 and M.Foil or M.SmoothPlastic)
		door(m, CFrame.new(bx - bw * 0.25, y0, bz + bd / 2 + 0.05), 2, 2.6, "#2b3440", S.trim)
	end
	-- antena parabólica girando (no telhado; no 1, num poste ao lado)
	local dx, dz = bx + bw * 0.15, bz - bd * 0.12
	local dy = t == 1 and y0 + 6 or top
	if t == 1 then
		dx, dz = x - w * 0.36, z + d * 0.34
		B.cyl(m, 0.5, 6, dx, y0, dz, "#6b4a2a", M.Wood)
	end
	B.cyl(m, 0.9, 3, dx, dy, dz, "#c0c0c0", M.Metal)
	local dsz = t == 1 and 4 or 6.4
	local dish = B.part(m, Vector3.new(0.5, dsz, dsz), CFrame.new(dx, dy + 4.2, dz) * CFrame.Angles(0, 0, math.rad(55)), "#eef0f2", M.Metal, Enum.PartType.Cylinder)
	local feed = B.part(m, Vector3.new(0.3, 0.3, 2.8), CFrame.new(dx, dy + 4.2, dz) * CFrame.Angles(0, 0, math.rad(55)) * CFrame.new(-1.4, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), "#9a9a9a", M.Metal)
	local tip = B.ball(m, 0.6, dx, dy + 4.2, dz, t >= 4 and P.gold or P.red, M.SmoothPlastic)
	local tipCF = CFrame.new(dx, dy + 4.2, dz) * CFrame.Angles(0, 0, math.rad(55)) * CFrame.new(-2.8, 0, 0)
	tip.CFrame = tipCF + Vector3.new(0, B.lift, 0)
	for _, p in { dish, feed, tip } do
		Anim.orbit(p, CFrame.new(dx, 0, dz), 0.6)
	end
	-- tanques de vidro com líquido verde brilhando
	local tz2 = z + d * 0.38
	for i = 0, (t >= 2 and 1 or 0) do
		local tx = x - w * 0.36 + i * 2.2 + (t == 1 and w * 0.3 or 0)
		B.cyl(m, 1.7, 0.4, tx, y0, tz2, t >= 4 and P.gold or "#5a6672", M.Metal)
		local liq = B.cyl(m, 1.2, 2.2, tx, y0 + 0.4, tz2, "#5cff7a", M.Neon)
		liq.CastShadow = false
		local gl = B.cyl(m, 1.6, 2.6, tx, y0 + 0.4, tz2, "#bfe6ff", M.Glass)
		gl.Transparency = 0.6
		B.cyl(m, 1.7, 0.35, tx, y0 + 3, tz2, t >= 4 and P.gold or "#5a6672", M.Metal)
	end
	-- mastro com luz piscando (estágio 2+)
	if t >= 2 then
		for i = 0, 2 do
			B.box(m, 0.6 - i * 0.12, 3, 0.6 - i * 0.12, bx - bw * 0.32, top + i * 3, bz - bd * 0.25, "#b0b0aa", M.Metal)
		end
		B.ball(m, 0.6, bx - bw * 0.32, top + 9.3, bz - bd * 0.25, "#ff3b2f", M.Neon)
	end
	-- observatório com cúpula (dourada no 5) e fenda (estágio 3+)
	if t >= 3 then
		local ox, oz = x + w * 0.34, z + d * 0.33
		B.cyl(m, 3.4, 2.6, ox, y0, oz, S.wall, S.wallM)
		B.cyl(m, 3.7, 0.3, ox, y0 + 2.5, oz, t >= 4 and P.gold or S.trim, t >= 4 and M.Foil or M.SmoothPlastic)
		B.part(m, Vector3.new(3.4, 3.4, 3.4), CFrame.new(ox, y0 + 2.6, oz), t >= 5 and P.gold or "#f4f6f8", t >= 5 and M.Foil or M.Metal, Enum.PartType.Ball)
		local slit = B.box(m, 0.7, 1.8, 0.2, ox + 0.6, y0 + 2.5, oz + 1.55, "#20262e", M.SmoothPlastic, 0.4)
		slit.CastShadow = false
		Anim.orbit(slit, CFrame.new(ox, 0, oz), 0.25)
	end
	if t >= 2 then
		tesla(m, x - w * 0.04, y0, z + d * 0.38, 3.2 + t * 0.3)
	end
	-- claraboias no telhado (estágio 4+)
	if t >= 4 then
		for i = 0, 2 do
			local g = B.box(m, 1.6, 0.2, 2.6, bx - bw * 0.15 + i * 2, top, bz + bd * 0.15, "#2b3a5a", M.Glass, 0)
			B.lit(g)
		end
	end
end

-- ===================== Gabinete de Guerra (recrutamento) =====================
-- barraca de comando com mesa de mapas (1), sobrado de tijolo e verde-oliva (2+) com toldo listrado,
-- cartazes, placa com estrela, antenas de rádio, sacos de areia, jipe (3+), mural (4+), telhado dourado (5)
-- telhado do Gabinete: azul em todos os estágios (de longe, o prédio azul é o dos comandantes)
local CMD_ROOF = { "#3f5f7a", "#3a5d7c", "#2f5a7a", "#2f5a7a", "#2f5a7a" }
BUILD.command = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	local S = STY[t]
	local y0 = plinth(m, x, z, w, d, t)
	local bw, bd = w * 0.7, d * 0.52
	local bz = z - d * 0.07
	if t == 1 then
		-- posto de comando de tábuas com telhado azul (a cor do Gabinete em todos os estágios), mesa de mapas
		-- na frente, rádio de campanha, antena com luz e sacos de areia
		local hx, hz = x - w * 0.14, bz - d * 0.06
		local hw, hd = w * 0.5, d * 0.42
		local top = walls(m, hw, 3.0, hd, hx, y0, hz, t)
		tiles(m, hw + 0.3, hd + 0.3, hx, top - 0.1, hz, 1.9, S.wall, CMD_ROOF[1], 0, t)
		door(m, CFrame.new(hx + hw * 0.22, y0, hz + hd / 2 + 0.08), 1.4, 2.2, "#3a2a1e", S.trim)
		windowRow(m, hx - hw * 0.2, hz, hd / 2 + 0.08, hw * 0.3, y0 + 1.7, 1, 0, 1.0, 1.0, S.trim)
		windowRow(m, hx, hz, hw / 2 + 0.08, hd * 0.5, y0 + 1.7, 2, math.pi / 2, 0.9, 1.0, S.trim)
		B.box(m, 3, 1, 1.8, x + w * 0.24, y0, z + d * 0.3, "#7a5532", M.WoodPlanks)
		B.box(m, 2.6, 0.08, 1.4, x + w * 0.24, y0 + 1, z + d * 0.3, "#efe6c8", M.SmoothPlastic).CastShadow = false
		B.box(m, 1.4, 1.2, 1, x + w * 0.38, y0, z - d * 0.04, "#4a4f57", M.Metal)
		B.cyl(m, 0.3, 9, x + w * 0.38, y0, z - d * 0.38, "#7a5532", M.Wood)
		B.ball(m, 0.5, x + w * 0.38, y0 + 9, z - d * 0.38, "#ff3b2f", M.Neon)
		B.flag(m, x - w * 0.42, y0, z + d * 0.38, 7, "#56603e")
		B.sandbags(m, 4, x - w * 0.12, y0, z + d * 0.42, 0)
		return
	end
	local h1, h2 = 3.2 * k, 3 * k
	-- térreo de tijolo (madeira no 2), andar de cima verde-oliva (pedra no 4+)
	B.box(m, bw, h1, bd, x, y0, bz, t == 2 and S.wall or P.brick, t == 2 and S.wallM or M.Brick)
	B.box(m, bw + 0.3, 0.6, bd + 0.3, x, y0, bz, P.stoneD, M.Slate)
	B.box(m, bw + 0.4, 0.35, bd + 0.4, x, y0 + h1, bz, t >= 5 and P.gold or S.trim, t >= 5 and M.Foil or M.SmoothPlastic)
	local top = walls(m, bw, h2, bd, x, y0 + 0.35 + h1, bz, t, t >= 4 and S.wall or P.olive, t >= 4 and S.wallM or M.Concrete)
	windowRow(m, x, bz, bd / 2 + 0.08, bw * 0.84, y0 + 0.35 + h1 + h2 * 0.5, 4, 0, 1.1, 1.3, S.trim)
	windowRow(m, x, bz, bw / 2 + 0.08, bd * 0.7, y0 + 0.35 + h1 + h2 * 0.5, 3, math.pi / 2, 1.1, 1.3, S.trim)
	windowRow(m, x, bz, bw / 2 + 0.08, bd * 0.7, y0 + h1 * 0.5, 3, math.pi / 2, 1.1, 1.3, S.trim)
	tiles(m, bw + 0.3, bd + 0.3, x, top - 0.1, bz, 2.6, t >= 4 and S.wall or P.olive, CMD_ROOF[t], 0, t)
	local fz = bz + bd / 2 + 0.08
	door(m, CFrame.new(x, y0, fz), 2.2, 2.6, "#3a2a1e", S.trim)
	-- toldo listrado sobre a porta e cartazes de recrutamento
	B.awning(m, CFrame.new(x, y0 + h1 - 0.3, fz), 4.4, 1.6, 5, P.red, P.white)
	for i, c in { "#e9b949", "#3a6cb5" } do
		local ps = B.part(m, Vector3.new(1.2, 1.6, 0.1), CFrame.new(x + (i == 1 and -1 or 1) * bw * 0.32, y0 + h1 * 0.5, fz + 0.05), c, M.SmoothPlastic)
		ps.CastShadow = false
	end
	-- placa com estrela dourada sobre o beiral
	B.box(m, 5, 1.4, 0.3, x, top - 0.5, bz + bd / 2 + 0.5, "#2c3b2a", M.Wood)
	local st = B.part(m, Vector3.new(0.9, 0.9, 0.1), CFrame.new(x, top + 0.2, bz + bd / 2 + 0.7) * CFrame.Angles(0, 0, math.pi / 4), P.gold, M.Metal)
	st.CastShadow = false
	B.banner(m, CFrame.new(x + bw * 0.36, top - 0.9, fz), 1.2, h2 * 0.6, "#b8322b", P.gold, true)
	radar(m, x + bw * 0.34, top + 0.6, bz - bd * 0.1, 2.2, 1)
	-- antenas de rádio
	B.cyl(m, 0.3, 9, x - w * 0.22, top, bz - bd * 0.2, "#c0c0c0", M.Metal)
	B.cyl(m, 0.3, 6 + t, x - w * 0.12, top, bz - bd * 0.3, "#c0c0c0", M.Metal)
	B.ball(m, 0.5, x - w * 0.22, top + 9, bz - bd * 0.2, "#ff3b2f", M.Neon)
	-- sacos de areia na porta
	for _, sx in { -1, 1 } do
		B.sandbags(m, 2.2, x + sx * 3.2, y0, fz + 1.4, 0)
	end
	if t >= 3 then
		local jeep = Instance.new("Model")
		B.root(jeep)
		B.box(jeep, 2.4, 1.4, 4, 0, 0.6, 0, "#4f5a3a", M.Metal)
		B.box(jeep, 2.2, 0.7, 0.15, 0, 2, -0.6, "#2b3440", M.Glass)
		for _, wv in { { 1.3, 1.3 }, { -1.3, 1.3 }, { 1.3, -1.3 }, { -1.3, -1.3 } } do
			B.cylH(jeep, 1.2, 0.5, CFrame.new(wv[1], 0.6, wv[2]), "#1e1e1e")
		end
		jeep:PivotTo(CFrame.new(x + w * 0.34, y0 + B.lift, z + d * 0.36) * CFrame.Angles(0, 0.4, 0))
		jeep.Parent = m
	end
	if t >= 4 then
		B.box(m, w * 0.34, 2.4, 0.3, x - w * 0.24, y0, z + d * 0.44, "#2c3b2a", M.Wood)
		B.box(m, w * 0.3, 1.6, 0.1, x - w * 0.24, y0 + 0.4, z + d * 0.44 + 0.2, "#e9dfc2", M.SmoothPlastic)
	end
	if t >= 5 then
		bunting(m, x - w * 0.42, z + d * 0.47, x + w * 0.2, z + d * 0.47, y0 + 3.2, 5, P.red, P.gold)
	end
end

-- ===================== Armazém =====================
-- galpão de madeira (1–2), tijolo (3) e pedra (4+) com telhado de telhas, plataforma de carga, portões,
-- caixotes, barris, empilhadeira (3+), guindaste girando com carga (4+), puxadinho (4+)
BUILD.depot = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	local S = STY[t]
	local y0 = plinth(m, x, z, w, d, t)
	local hh = 4.4 * k
	local bw, bd = w * 0.76, d * 0.52
	local bz = z - d * 0.1
	local top = walls(m, bw, hh, bd, x, y0, bz, t, t <= 2 and "#a8875a" or nil, t <= 2 and M.WoodPlanks or nil)
	tiles(m, bw + 0.3, bd + 0.3, x, top - 0.1, bz, 2.8, t <= 2 and "#a8875a" or S.wall, "#b5452f", 0, t)
	-- plataforma de carga e portões com moldura amarela
	local fz = bz + bd / 2
	B.box(m, bw * 0.9, 0.7, 2, x, y0, fz + 1, "#9a968a", M.Concrete)
	for i = -1, 1, 2 do
		B.part(m, Vector3.new(3.5, 3.6, 0.2), CFrame.new(x + i * w * 0.2, y0 + 2.5, fz + 0.06), P.gold, M.Metal)
		B.part(m, Vector3.new(3, 3.3, 0.25), CFrame.new(x + i * w * 0.2, y0 + 2.35, fz + 0.12), t <= 2 and "#6b4a2a" or "#5b5f63", t <= 2 and M.WoodPlanks or M.DiamondPlate)
	end
	windowRow(m, x, bz, bw / 2 + 0.08, bd * 0.6, y0 + hh * 0.65, 2, math.pi / 2, 1.2, 1, S.trim)
	B.crates(m, x - w * 0.42, z + d * 0.33, t >= 3 and 6 or 3, 5)
	B.barrels(m, x + w * 0.12, z + d * 0.4, t >= 2 and 6 or 3, "#3d4630")
	if t >= 3 then
		-- empilhadeira
		B.box(m, 1.4, 1.2, 2, x + w * 0.4, y0, z + d * 0.34, P.gold, M.Metal)
		local fork = B.box(m, 1.2, 0.15, 1.2, x + w * 0.4, y0 + 0.5, z + d * 0.34 - 1.6, "#3a3a36", M.Metal)
		local crate = B.box(m, 1.1, 1.0, 1.1, x + w * 0.4, y0 + 0.65, z + d * 0.34 - 1.6, "#8a6a3a", M.WoodPlanks)
		for _, p in { fork, crate } do
			local c0 = p.CFrame
			Anim.add(p, function(tt: number)
				return c0 + Vector3.new(0, (0.5 - 0.5 * math.cos(tt * 0.8)) * 1.6, 0)
			end)
		end
		B.box(m, 0.2, 2.6, 0.2, x + w * 0.4 - 0.5, y0, z + d * 0.34 - 1.1, "#3a3a36", M.Metal)
		B.box(m, 0.2, 2.6, 0.2, x + w * 0.4 + 0.5, y0, z + d * 0.34 - 1.1, "#3a3a36", M.Metal)
	end
	if t >= 4 then
		-- puxadinho com telhado de telhas
		local ax, az = x - w * 0.3, z - d * 0.4
		B.box(m, w * 0.3, hh * 0.7, d * 0.18, ax, y0, az, S.wall, S.wallM)
		B.roof(m, w * 0.32, d * 0.2, ax, y0 + hh * 0.7, az, 1, S.wall, "#b5452f", 0, M.Slate, P.gold)
		-- guindaste girando devagar com um caixote no gancho
		local gx, gz = x + w * 0.42, z - d * 0.38
		B.box(m, 0.8, 11, 0.8, gx, y0, gz, P.gold, M.Metal)
		local piv = CFrame.new(gx, y0 + 11, gz)
		local jib = B.box(m, 8, 0.6, 0.6, gx - 3, y0 + 11, gz, P.gold, M.Metal)
		local cw = B.box(m, 1.6, 1.2, 1.2, gx + 1.4, y0 + 10.4, gz, "#5b5f63", M.Concrete)
		local hook = B.box(m, 0.12, 4, 0.12, gx - 6.4, y0 + 7, gz, "#2a2a2a", M.Metal)
		local load = B.box(m, 1.6, 1.2, 1.6, gx - 6.4, y0 + 5.8, gz, "#8a6a3a", M.WoodPlanks)
		for _, p in { jib, cw, hook, load } do
			Anim.sway(p, piv, 0.9, 0.35, 0.5)
		end
	end
	if t >= 5 then
		bunting(m, x - w * 0.46, z + d * 0.47, x + w * 0.0, z + d * 0.47, y0 + 3, 5, "#b5452f", P.gold)
	end
end

-- ===================== Embaixada (aliança) =====================
-- chalé de madeira (1), palacete com pórtico e frontão de telhas (2+), cúpula sobre tambor (3+, dourada no
-- 4+), jardim com sebes (3+) e fileira de bandeiras das nações amigas balançando
BUILD.embassy = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	local S = STY[t]
	local y0 = plinth(m, x, z, w, d, t)
	local hh = 5.2 * k
	local bw, bd = w * 0.7, d * 0.44
	local bz = z - d * 0.1
	if t == 1 then
		hh = 3.4
	end
	local top = walls(m, bw, hh, bd, x, y0, bz, t, t >= 3 and S.wall or nil, t >= 3 and S.wallM or nil)
	tiles(m, bw + 0.2, bd + 0.2, x, top - 0.1, bz, 2.4, S.wall, "#3f8f7a", 0, t)
	windowRow(m, x - bw * 0.3, bz, bd / 2 + 0.08, bw * 0.3, y0 + hh * 0.5, 2, 0, 0.9, math.min(1.8, hh * 0.4), S.trim)
	windowRow(m, x + bw * 0.3, bz, bd / 2 + 0.08, bw * 0.3, y0 + hh * 0.5, 2, 0, 0.9, math.min(1.8, hh * 0.4), S.trim)
	windowRow(m, x, bz, bw / 2 + 0.08, bd * 0.7, y0 + hh * 0.5, 3, math.pi / 2, 0.9, math.min(1.8, hh * 0.4), S.trim)
	door(m, CFrame.new(x, y0, bz + bd / 2 + 0.1), 1.8, math.min(3, hh - 0.6), "#4a3420", t >= 3 and P.gold or S.trim)
	if t == 1 then
		stack(m, x - bw * 0.3, top, bz - 1, 2.2, t)
	else
		-- pórtico com frontão de telhas
		local pz = bz + bd / 2 + 1.3
		for i = 0, 3 do
			B.cyl(m, 0.8, hh - 0.3, x - 1.8 + i * 1.2, y0, pz, t >= 3 and P.white or "#8a6a42", t >= 3 and M.Marble or M.Wood)
		end
		B.box(m, 5, 0.7, 2.6, x, y0 - 0.3 + hh, pz - 0.7, S.trim, M.Marble)
		tiles(m, 2.8, 5.4, x, y0 + 0.4 + hh, pz - 0.7, 1.6, S.trim, "#3f8f7a", math.pi / 2, t)
	end
	-- cúpula sobre tambor com anel de janelas (estágio 3+)
	if t >= 3 then
		local dz = bz - 0.4
		local dy = top + 1.6
		B.cyl(m, 4.6, 3.4, x, top, dz, S.wall, S.wallM)
		local g = B.cyl(m, 4.7, 0.8, x, dy + 0.6, dz, "#2b3a4c", M.Glass)
		B.lit(g)
		B.cyl(m, 5.1, 0.4, x, dy + 1.8, dz, t >= 4 and P.gold or P.white, t >= 4 and M.Foil or M.SmoothPlastic)
		local gold = t >= 4
		B.part(m, Vector3.new(4.4, 4.4, 4.4), CFrame.new(x, dy + 2.2, dz), gold and P.gold or "#3f8f7a", gold and M.Foil or M.Metal, Enum.PartType.Ball)
		B.spire(m, x, dy + 4.2, dz, 1.6)
	end
	-- fileira de bandeiras das nações amigas
	local cols = { "#3d5a80", "#c8322b", "#e9b949", "#56603e", "#f2efe6" }
	local n = math.min(5, 2 + t)
	for i = 1, n do
		B.flag(m, x - w * 0.4 + (i - 1) * w * 0.2, y0, z + d * 0.42, 7.5, cols[i])
	end
	if t >= 2 then
		globe(m, x, y0, z + d * 0.3, 0.8 + t * 0.06)
	end
	-- jardim com sebes floridas (estágio 3+), canteiro simples antes
	if t >= 3 then
		for _, sx in { -1, 1 } do
			B.box(m, w * 0.22, 0.9, 1.4, x + sx * w * 0.26, y0, z + d * 0.26, P.green, M.Grass)
			bush(m, x + sx * w * 0.38, y0 + 0.7, z + d * 0.26, 0.8, t >= 4 and "#f2c6d8" or nil)
		end
	else
		bush(m, x + w * 0.38, y0, z + d * 0.22, 0.9, "#f2c6d8")
	end
	if t >= 5 then
		bunting(m, x - w * 0.45, z + d * 0.33, x + w * 0.45, z + d * 0.33, y0 + 4.2, 8, "#3d5a80", P.gold)
	end
end

-- ===================== Arsenal (oficina de equipamentos dos comandantes) =====================
-- Forja onde se fazem, fundem e refinam os equipamentos. Telhado de cobre (a cor do Arsenal em todos os
-- estágios) com o oitão virado para a frente e escudo com fuzis cruzados; portão aberto com o brilho da
-- fornalha lá dentro, bigorna com martelo batendo, esmeril girando e cavalete de fuzis no pátio.
-- 1 oficina de tábuas com fornalha de pedra; 2 enxaimel e esmeril; 3 tijolo, chaminé alta e escudo dourado;
-- 4 pedra clara com ala de vitrine (capacete e colete em exposição); 5 mármore, segunda chaminé e bandeirinhas.
-- Para usar no jogo: um tipo "arsenal" em Data (BUILDINGS e SLOTS); City.luau chama BUILD[tipo] sozinho e,
-- com o modelo "predio_arsenal_<estágio>" enviado (Models3D), usa o modelo no lugar das peças.
local ARS_ROOF = "#b0662e"
local function arsenalEmblem(m, cf: CFrame, s: number, gold: boolean)
	-- medalhão redondo (aro, miolo vermelho) com dois fuzis cruzados por cima; cf na parede, +Z para fora
	local disc = CFrame.Angles(0, math.pi / 2, 0)
	local rim = B.part(m, Vector3.new(0.14, 1.9 * s, 1.9 * s), cf * disc, gold and P.gold or "#7a5534", gold and M.Foil or M.Wood, Enum.PartType.Cylinder)
	rim.CastShadow = false
	local fc = B.part(m, Vector3.new(0.12, 1.45 * s, 1.45 * s), cf * CFrame.new(0, 0, 0.05) * disc, "#8f2f25", M.SmoothPlastic, Enum.PartType.Cylinder)
	fc.CastShadow = false
	for _, a in { 0.7, -0.7 } do
		local r = B.part(m, Vector3.new(0.18 * s, 1.7 * s, 0.1), cf * CFrame.new(0, 0, 0.13) * CFrame.Angles(0, 0, a), gold and "#fff0c0" or "#e6d3a3", M.SmoothPlastic)
		r.CastShadow = false
	end
end
BUILD.arsenal = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	local S = STY[t]
	local y0 = plinth(m, x, z, w, d, t, t >= 3 and "#a49c8c" or nil, t >= 3 and M.Concrete or nil)
	-- oficina: o oitão (frente) fica para +Z
	local hw, hd = w * 0.5, d * 0.52
	local hx, hz = x - w * 0.18, z - d * 0.14
	local hh = (t == 1 and 3.2 or 3.8) * math.min(k, 1.35)
	local top = walls(m, hw, hh, hd, hx, y0, hz, t)
	local rh = 2.4 + hw * 0.08
	tiles(m, hd + 0.3, hw + 0.3, hx, top - 0.1, hz, rh, S.wall, ARS_ROOF, math.pi / 2, t)
	local fz = hz + hd / 2 + 0.08
	-- portão aberto, escuro, com o brilho alaranjado da fornalha no fundo
	local gw, gh = hw * 0.5, math.min(hh - 0.6, 2.8)
	if t >= 2 then
		local fr = B.part(m, Vector3.new(gw + 0.6, gh + 0.4, 0.18), CFrame.new(hx, y0 + (gh + 0.4) / 2, fz - 0.04), t >= 4 and P.gold or S.trim, M.SmoothPlastic)
		fr.CastShadow = false
	end
	local hole = B.part(m, Vector3.new(gw, gh, 0.2), CFrame.new(hx, y0 + gh / 2, fz + 0.02), "#1c1612", M.SmoothPlastic)
	hole.CastShadow = false
	local glow = B.part(m, Vector3.new(gw * 0.7, gh * 0.38, 0.1), CFrame.new(hx, y0 + gh * 0.2, fz + 0.1), "#ff8a2a", M.Neon)
	glow.CastShadow = false
	-- escudo com fuzis cruzados no oitão (madeira no 1–2, dourado do 3 em diante)
	arsenalEmblem(m, CFrame.new(hx, top + rh * 0.34, fz + 0.12), t >= 3 and 1.25 or 1.0, t >= 3)
	windowRow(m, hx, hz, hw / 2 + 0.08, hd * 0.66, y0 + hh * 0.55, t >= 3 and 3 or 2, math.pi / 2, 0.9, math.min(1.4, hh * 0.32), S.trim)
	-- fornalha e chaminé no fundo (pedra no 1–2; tijolo alto com fumaça escura do 3 em diante)
	if t <= 2 then
		B.box(m, 2.2, 1.6, 2.2, hx - hw / 2 - 0.6, y0, hz - hd * 0.3, P.stoneD, M.Slate)
		stack(m, hx - hw / 2 - 0.6, y0 + 1.6, hz - hd * 0.3, top + rh * 0.6 - y0 - 1.6, t, true)
	else
		chimney(m, hx - hw * 0.28, top, hz - hd * 0.32, rh + 3.2 * k, 1.5, P.brick)
		if t >= 5 then
			chimney(m, hx + hw * 0.28, top, hz - hd * 0.32, rh + 2.2 * k, 1.2, P.brick)
		end
	end
	-- pátio: bigorna no toco com martelo batendo e barra em brasa
	local ax, az = x + w * 0.2, z + d * 0.3
	B.cyl(m, 1.4, 0.9, ax, y0, az, "#6b4a2a", M.Wood)
	B.box(m, 1.5, 0.55, 0.75, ax, y0 + 0.9, az, "#3a3f46", M.Metal)
	B.box(m, 0.8, 0.35, 0.55, ax, y0 + 1.45, az, "#4a5058", M.Metal)
	B.wedge(m, Vector3.new(0.55, 0.35, 0.7), CFrame.new(ax + 1.1, y0 + 1.62, az) * CFrame.Angles(0, -math.pi / 2, 0), "#4a5058", M.Metal).CastShadow = false
	B.box(m, 2.3, 0.45, 1.2, ax, y0 + 1.45 + 0.35, az, "#4a5058", M.Metal).CastShadow = false
	local hot = B.part(m, Vector3.new(1.2, 0.16, 0.24), CFrame.new(ax - 0.1, y0 + 2.33, az), "#ff9a3a", M.Neon)
	hot.CastShadow = false
	local hpiv = CFrame.new(ax - 1.6, y0 + 2.6, az)
	local handle = B.part(m, Vector3.new(1.4, 0.16, 0.16), hpiv * CFrame.new(0.7, 0, 0), "#6b4a2a", M.Wood)
	local head = B.part(m, Vector3.new(0.34, 0.5, 0.34), hpiv * CFrame.new(1.4, 0, 0), "#2a2a2a", M.Metal)
	for _, p in { handle, head } do
		p.CastShadow = false
		local piv = hpiv + Vector3.new(0, B.lift, 0)
		local off = piv:ToObjectSpace(p.CFrame)
		Anim.add(p, function(tt)
			-- bate rápido e sobe devagar
			local f = (tt * 1.3) % 1
			local a = if f < 0.2 then 0.6 * (1 - f / 0.2) else 0.6 * (f - 0.2) / 0.8
			return piv * CFrame.Angles(0, 0, a) * off
		end)
	end
	-- tina de água para temperar e cavalete com fuzis encostados
	local tb = B.cyl(m, 1.3, 1.0, ax + 1.9, y0, az - 1.6, "#6b4a2a", M.WoodPlanks)
	tb.CastShadow = false
	B.cyl(m, 1.1, 0.1, ax + 1.9, y0 + 0.92, az - 1.6, "#4f86a8", M.Glass).CastShadow = false
	local rx, rz = x + w * 0.4, z + d * 0.02
	for _, sz in { -1, 1 } do
		B.box(m, 0.25, 1.9, 0.25, rx, y0, rz + sz * d * 0.12, "#6b4a2a", M.Wood).CastShadow = false
	end
	B.box(m, 0.3, 0.25, d * 0.28, rx, y0 + 1.7, rz, "#6b4a2a", M.Wood).CastShadow = false
	for i = 0, (t >= 3 and 3 or 2) do
		local gz = rz - d * 0.09 + i * d * 0.06
		local g = B.part(m, Vector3.new(0.18, 2.3, 0.22), CFrame.new(rx - 0.28, y0 + 1.15, gz) * CFrame.Angles(0, 0, -0.14), "#2a2622", M.Metal)
		g.CastShadow = false
		local st = B.part(m, Vector3.new(0.24, 0.8, 0.3), CFrame.new(rx - 0.4, y0 + 0.4, gz) * CFrame.Angles(0, 0, -0.14), "#8a5a32", M.Wood)
		st.CastShadow = false
	end
	-- caixas de munição verde-oliva com faixa amarela
	for i = 0, (t >= 2 and 2 or 1) do
		local cxp, czp = x - w * 0.4 + i * 1.55, z + d * 0.4
		B.box(m, 1.4, 0.9, 1.0, cxp, y0, czp, "#56603e", M.Metal, (i % 2) * 0.12)
		B.box(m, 1.42, 0.16, 1.02, cxp, y0 + 0.55, czp, P.gold, M.SmoothPlastic, (i % 2) * 0.12).CastShadow = false
	end
	-- esmeril girando (2+)
	if t >= 2 then
		local ex, ez = x + w * 0.05, z + d * 0.38
		B.box(m, 0.9, 1.1, 0.6, ex, y0, ez, "#5d6670", M.Metal)
		local wheel = B.part(m, Vector3.new(0.3, 1.2, 1.2), CFrame.new(ex, y0 + 1.55, ez) * CFrame.Angles(0, math.pi / 2, 0), "#b9b2a2", M.Slate, Enum.PartType.Cylinder)
		wheel.CastShadow = false
		local c0 = wheel.CFrame
		Anim.add(wheel, function(tt)
			return c0 * CFrame.Angles(tt * 4, 0, 0)
		end)
	end
	-- ala da vitrine (4+): bloco baixo com vidraça e um capacete e colete em exposição
	if t >= 4 then
		local vx, vz = x + w * 0.26, z - d * 0.34
		local vw, vd = w * 0.32, d * 0.24
		local vt = walls(m, vw, 2.8, vd, vx, y0, vz, t)
		local deck = B.box(m, vw - 0.2, 0.12, vd - 0.2, vx, vt - 0.05, vz, ARS_ROOF, M.Slate)
		deck.CastShadow = false
		local gl = B.part(m, Vector3.new(vw * 0.8, 1.7, 0.16), CFrame.new(vx, y0 + 1.5, vz + vd / 2 + 0.06), "#2b3a4c", M.Glass)
		gl.CastShadow = false
		B.lit(gl)
		B.part(m, Vector3.new(0.9, 0.9, 0.9), CFrame.new(vx - 0.9, y0 + 1.9, vz + vd / 2 - 0.4), "#6b7a45", M.Metal, Enum.PartType.Ball).CastShadow = false
		B.box(m, 0.9, 1.1, 0.5, vx + 0.9, y0 + 0.9, vz + vd / 2 - 0.4, "#56603e", M.Fabric).CastShadow = false
	end
	if t >= 3 then
		B.banner(m, CFrame.new(hx + hw / 2 + 0.08, top - 0.6, hz + hd * 0.32) * CFrame.Angles(0, math.pi / 2, 0), 1.2, hh * 0.45, "#8f2f25", P.gold, true)
	end
	if t >= 5 then
		bunting(m, x - w * 0.46, z + d * 0.47, x + w * 0.46, z + d * 0.47, y0 + 3.2, 7, ARS_ROOF, P.gold)
	end
end

return BUILD
