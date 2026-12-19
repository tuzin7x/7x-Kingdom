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

-- base de concreto com borda
local function pad(m, x, z, w, d, col: string?)
	B.box(m, w * 0.96, 0.7, d * 0.96, x, 0.4, z, col or "#a39d8d", M.Concrete)
	B.box(m, w * 0.9, 0.12, d * 0.9, x, 1.1, z, "#b7b1a1", M.Pavement)
end
-- janela com moldura numa face: cf aponta para fora da parede (+Z local)
local function win(m, cf: CFrame, w: number, h: number, frame: string?)
	local f = B.part(m, Vector3.new(w + 0.35, h + 0.35, 0.16), cf, frame or "#e8e1cf", M.SmoothPlastic)
	f.CastShadow = false
	local g = B.part(m, Vector3.new(w, h, 0.2), cf * CFrame.new(0, 0, 0.04), "#2b3440", M.Glass)
	g.CastShadow = false
end
-- fileira de janelas na face +Z (rot = 0) ou +X (rot = math.pi/2) de um bloco centrado em (x, z)
local function windowRow(m, x, z, face: number, span: number, y: number, n: number, rot: number, w: number?, h: number?, frame: string?)
	for i = 1, n do
		local ox = -span / 2 + (i - 0.5) * span / n
		win(m, CFrame.new(x, 0, z) * CFrame.Angles(0, rot, 0) * CFrame.new(ox, y, face), w or 1.3, h or 1.7, frame)
	end
end
-- bloco com cornija (beiral) por cima
local function block(m, sx, sy, sz, x, y, z, col, mat, trim: string?)
	B.box(m, sx, sy, sz, x, y, z, col, mat)
	B.box(m, sx + 0.6, 0.5, sz + 0.6, x, y + sy, z, trim or "#8f8a7c", M.Concrete)
end
local function door(m, cf: CFrame, w: number, h: number, col: string?)
	local p = B.part(m, Vector3.new(w, h, 0.25), cf * CFrame.new(0, h / 2, 0), col or "#3a2a1e", M.Wood)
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
local function chimney(m, x, y, z, h, d, col: string?)
	local c = B.cyl(m, d, h, x, y, z, col or "#7a4a36", M.Brick)
	B.cyl(m, d + 0.5, 0.6, x, y + h - 0.6, z, "#4a3a30", M.Brick)
	smoke(c, d * 1.2, true)
	return c
end

-- ===================== Quartel-General =====================
BUILD.hq = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#9a9484")
	-- escadaria para +Z
	for i = 0, 2 do
		B.box(m, 9 - i, 0.5, 2.2, x, 1.2 + i * 0.5, z + d * 0.36 - i * 0.9, "#cfc8b4", M.Marble)
	end
	-- bloco principal
	local bw, bd, bh = w * 0.62, d * 0.42, 8 * k
	local by = 1.2
	block(m, bw, bh, bd, x, by, z - 1, "#d6c7a5", M.Limestone, "#a8987a")
	B.box(m, bw * 0.98, 0.6, bd * 0.98, x, by + bh * 0.5, z - 1, "#b9a985", M.Limestone)
	windowRow(m, x, z - 1, bd / 2 + 0.08, bw * 0.9, by + bh * 0.28, 6, 0)
	windowRow(m, x, z - 1, bd / 2 + 0.08, bw * 0.9, by + bh * 0.75, 6, 0)
	windowRow(m, x, z - 1, bw / 2 + 0.08, bd * 0.8, by + bh * 0.28, 3, math.pi / 2)
	windowRow(m, x, z - 1, bw / 2 + 0.08, bd * 0.8, by + bh * 0.75, 3, math.pi / 2)
	-- pórtico com colunas e frontão
	local pz = z - 1 + bd / 2 + 1.6
	for i = 0, 5 do
		B.cyl(m, 1, bh - 0.4, x - 5 + i * 2, by, pz, "#f1ecdf", M.Marble)
	end
	B.box(m, 12.4, 0.8, 3.6, x, by + bh - 0.4, pz - 0.2, "#e6dfcc", M.Marble)
	B.gable(m, 12.4, 3.6, x, by + bh + 0.4, pz - 0.2, "#e6dfcc", M.Marble, 0)
	door(m, CFrame.new(x, by, z - 1 + bd / 2 + 0.1), 2.6, 3.6, "#4a3420")
	-- torre central com relógio e cúpula
	local th = 7 * k + t * 1.5
	local ty = by + bh + 0.5
	block(m, 6, th, 6, x, ty, z - 2, "#d6c7a5", M.Limestone, "#a8987a")
	for _, f in { { 0, 3.05, 0 }, { 3.05, 0, math.pi / 2 } } do
		local cf = CFrame.new(x + f[1], ty + th * 0.68, z - 2 + f[2]) * CFrame.Angles(0, f[3], 0)
		B.part(m, Vector3.new(0.2, 3.6, 3.6), cf * CFrame.Angles(0, math.pi / 2, 0), "#f3eee0", M.SmoothPlastic, Enum.PartType.Cylinder)
		local hand = B.part(m, Vector3.new(0.25, 1.4, 0.1), cf * CFrame.new(0, 0.5, 0.15), "#1d1d1d", M.SmoothPlastic)
		hand.CastShadow = false
		local hand2 = B.part(m, Vector3.new(1.1, 0.25, 0.1), cf * CFrame.new(0.45, 0, 0.16), "#1d1d1d", M.SmoothPlastic)
		hand2.CastShadow = false
	end
	local domeY = ty + th + 0.5
	local domeCol = t >= 5 and "#e9b949" or "#5f8f7a"
	B.cyl(m, 5.4, 1, x, domeY, z - 2, "#a8987a", M.Concrete)
	B.part(m, Vector3.new(5.2, 5.2, 5.2), CFrame.new(x, domeY + 1, z - 2), domeCol, t >= 5 and M.Foil or M.Metal, Enum.PartType.Ball)
	B.flag(m, x, domeY + 3.4, z - 2, 6, "#8b3a2b")
	-- alas laterais (estágio 2+)
	if t >= 2 then
		for _, sx in { -1, 1 } do
			local wx = x + sx * (bw / 2 + 2.6)
			block(m, 5, bh * 0.75, bd * 0.85, wx, by, z - 1, "#cdbd99", M.Limestone, "#a8987a")
			windowRow(m, wx, z - 1, bd * 0.425 + 0.08, 4, by + bh * 0.35, 2, 0)
			if t >= 3 then
				B.cyl(m, 2.6, bh * 0.75 + 3, wx, by, z - 1 - bd * 0.3, "#cdbd99", M.Limestone)
				B.part(m, Vector3.new(3, 3, 3), CFrame.new(wx, by + bh * 0.75 + 3, z - 1 - bd * 0.3), "#5f8f7a", M.Metal, Enum.PartType.Ball)
			end
		end
	end
	-- mastros na frente
	for _, sx in { -1, 1 } do
		B.flag(m, x + sx * 9.5, 1.2, z + d * 0.4, 9 + t, sx < 0 and "#8b3a2b" or "#56603e")
	end
	-- estágio 3+: canteiros e canhões cerimoniais
	if t >= 3 then
		for _, sx in { -1, 1 } do
			B.box(m, 4, 0.8, 2.4, x + sx * 6.5, 1.2, z + d * 0.3, "#5a7a3a", M.Grass)
			B.cylH(m, 0.6, 3, CFrame.new(x + sx * 6.5, 2.6, z + d * 0.3) * CFrame.Angles(0, -math.pi / 2, math.rad(15)), "#3a3a36", M.Metal)
		end
	end
	-- estágio 4+: emblema dourado e holofotes
	if t >= 4 then
		B.box(m, 2.6, 2.6, 0.4, x, by + bh + 1.6, pz + 1.5, "#e9b949", M.Foil)
		for _, sx in { -1, 1 } do
			local base = B.cyl(m, 1.2, 1.2, x + sx * bw * 0.42, by + bh + 0.5, z - 1 - bd * 0.3, "#3a3a36", M.Metal)
			local lamp = B.part(m, Vector3.new(1.2, 1.2, 1.6), CFrame.new(x + sx * bw * 0.42, by + bh + 2.3, z - 1 - bd * 0.3), "#fff2c2", M.Neon)
			Anim.sway(lamp, CFrame.new(x + sx * bw * 0.42, by + bh + 2.3, z - 1 - bd * 0.3), 1.2, 0.4)
			base.CastShadow = false
		end
	end
	-- estágio 5: antena de rádio no telhado
	if t >= 5 then
		for i = 0, 3 do
			B.box(m, 0.8 - i * 0.15, 3, 0.8 - i * 0.15, x + bw * 0.35, by + bh + 0.5 + i * 3, z - 1 + bd * 0.2, "#b0b0aa", M.Metal)
		end
		B.ball(m, 0.7, x + bw * 0.35, by + bh + 13, z - 1 + bd * 0.2, "#ff3b2f", M.Neon)
	end
end

-- ===================== Fortificação (muralha) =====================
BUILD.defense = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	pad(m, x, z, w, d, "#8f8a7c")
	-- casamata
	B.box(m, w * 0.8, 3.6, d * 0.5, x, 1.1, z, "#8a857a", M.Concrete)
	B.box(m, w * 0.85, 0.8, d * 0.55, x, 4.7, z, "#77736a", M.Concrete)
	B.box(m, 0.2, 0.6, d * 0.35, x + w * 0.4 + 0.1, 3, z, "#1b1d1f", M.SmoothPlastic)
	-- sacos de areia na frente
	for i = -1, 1 do
		B.sandbags(m, d * 0.28, x + w * 0.42, 1.1, z + i * d * 0.3, math.pi / 2)
	end
	-- torre de canhão que gira devagar
	local tx, tz = x, z - d * 0.05
	local ty = 5.5
	local base = B.cyl(m, 4.2, 1.4, tx, ty, tz, "#56603e", M.Metal)
	local dome = B.part(m, Vector3.new(3.6, 2.4, 3.6), CFrame.new(tx, ty + 1.8, tz), "#5c6b4a", M.Metal, Enum.PartType.Ball)
	local guns = {}
	for i = 1, (t >= 3 and 2 or 1) do
		local off = t >= 3 and (i == 1 and -0.5 or 0.5) or 0
		table.insert(guns, B.cylH(m, 0.45, 4.5 + t * 0.4, CFrame.new(tx + 3, ty + 1.9, tz + off), "#2a2a2a", M.Metal))
	end
	local piv = CFrame.new(tx, ty, tz)
	for _, p in { base, dome, table.unpack(guns) } do
		Anim.sway(p, piv, 0.6, 0.3, 1)
	end
	-- holofote (estágio 2+) e arame farpado
	if t >= 2 then
		B.cyl(m, 0.4, 5, x - w * 0.3, 4.7, z + d * 0.38, "#3a3a36", M.Metal)
		local l = B.part(m, Vector3.new(1, 1, 1.4), CFrame.new(x - w * 0.3, 10, z + d * 0.38), "#fff2c2", M.Neon)
		Anim.sway(l, CFrame.new(x - w * 0.3, 10, z + d * 0.38), 1.4, 0.5)
	end
	for i = 0, 3 do
		B.cyl(m, 0.25, 2.2, x + w * 0.48, 1.1, z - d * 0.45 + i * d * 0.3, "#5a4a3a", M.Wood)
	end
	if t >= 4 then
		B.cyl(m, 3, 0.6, x - w * 0.15, 4.7, z - d * 0.35, "#4f5a3a", M.Metal)
		B.cylH(m, 0.35, 3, CFrame.new(x - w * 0.15 + 1.4, 6, z - d * 0.35) * CFrame.Angles(0, 0, math.rad(35)), "#2a2a2a", M.Metal)
	end
end

-- ===================== Fazenda =====================
BUILD.farm = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	B.box(m, w * 0.96, 0.5, d * 0.96, x, 0.4, z, "#7a6a45", M.Ground)
	-- canteiros de trigo e verduras
	local cols = { "#d4b04a", "#7da140", "#c9a43a", "#93b04a" }
	for i = 0, 4 do
		B.box(m, w * 0.5, 0.6 + (i % 2) * 0.35, d * 0.13, x - w * 0.2, 0.9, z - d * 0.38 + i * d * 0.17, cols[i % 4 + 1], M.Grass)
	end
	-- celeiro vermelho
	local bx, bz = x + w * 0.25, z + d * 0.18
	B.box(m, 6, 4.6 * k, 7, bx, 0.9, bz, "#9b2f24", M.WoodPlanks)
	B.box(m, 6.2, 0.3, 0.3, bx, 0.9 + 4.6 * k, bz + 3.55, "#f2efe6", M.SmoothPlastic)
	B.gable(m, 7, 6.4, bx, 0.9 + 4.6 * k, bz, "#4f3b2c", M.WoodPlanks, math.pi / 2)
	door(m, CFrame.new(bx, 0.9, bz + 3.56), 2.6, 3, "#6d2018")
	B.box(m, 0.2, 3, 2.6, bx, 0.9, bz + 3.6, "#f2efe6", M.SmoothPlastic, 0.785)
	-- silo
	local sx, sz = x + w * 0.3, z - d * 0.3
	B.cyl(m, 3.4, 8 * k, sx, 0.9, sz, "#c7c3b8", M.Metal)
	B.part(m, Vector3.new(3.4, 3.4, 3.4), CFrame.new(sx, 0.9 + 8 * k, sz), "#a8a49a", M.Metal, Enum.PartType.Ball)
	if t >= 2 then
		B.cyl(m, 3, 6.5 * k, sx - 3.4, 0.9, sz, "#c7c3b8", M.Metal)
		B.part(m, Vector3.new(3, 3, 3), CFrame.new(sx - 3.4, 0.9 + 6.5 * k, sz), "#a8a49a", M.Metal, Enum.PartType.Ball)
	end
	-- trator (estágio 3+)
	if t >= 3 then
		local tx, tz = x - w * 0.05, z + d * 0.38
		B.box(m, 1.8, 1.2, 2.6, tx, 1.3, tz, "#c8322b", M.Metal)
		B.box(m, 1.4, 1.2, 1.2, tx, 2.5, tz + 0.5, "#c8322b", M.Metal)
		B.cylH(m, 1.8, 0.5, CFrame.new(tx + 1, 1.8, tz + 0.7), "#1e1e1e")
		B.cylH(m, 1.8, 0.5, CFrame.new(tx - 1, 1.8, tz + 0.7), "#1e1e1e")
	end
	-- moinho com pás girando (estágio 4+)
	if t >= 4 then
		local mx, mz = x - w * 0.38, z + d * 0.38
		for i = 0, 2 do
			B.box(m, 2.2 - i * 0.5, 3.4, 2.2 - i * 0.5, mx, 0.9 + i * 3.4, mz, "#d8d0bb", M.WoodPlanks)
		end
		local hub = CFrame.new(mx + 1.1, 11, mz)
		for i = 0, 3 do
			local blade = B.part(m, Vector3.new(0.15, 5, 0.9), hub * CFrame.Angles(i * math.pi / 2, 0, 0) * CFrame.new(0, 2.5, 0), "#f2efe6", M.WoodPlanks)
			local off = hub:ToObjectSpace(blade.CFrame)
			Anim.add(blade, function(tt)
				return hub * CFrame.Angles(tt * 1.2, 0, 0) * off
			end)
		end
	end
	if t >= 5 then
		for i = 0, 3 do
			B.box(m, 1.3, 1.3, 1.3, x - w * 0.42 + i * 1.5, 0.9, z - d * 0.45, "#d4b04a", M.Grass)
		end
	end
end

-- ===================== Siderúrgica =====================
BUILD.steelmill = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#8a8478")
	-- galpão de tijolos com telhado em dente de serra
	local hw, hd, hh = w * 0.75, d * 0.5, 5.5 * k
	B.box(m, hw, hh, hd, x - w * 0.05, 1.1, z + d * 0.1, "#7d4a3a", M.Brick)
	for i = 0, 3 do
		local px = x - w * 0.05 - hw / 2 + hw / 8 + i * hw / 4
		local wd = Instance.new("WedgePart")
		wd.Anchored, wd.CanCollide, wd.CanTouch = true, false, false
		wd.Size = Vector3.new(hd, 2.2, hw / 4)
		wd.CFrame = CFrame.new(px, 1.1 + hh + 1.1, z + d * 0.1) * CFrame.Angles(0, math.pi / 2, 0)
		wd.Color = Color3.fromHex("#5b5f63")
		wd.Material = M.CorrodedMetal
		wd.Parent = m
	end
	windowRow(m, x - w * 0.05, z + d * 0.1, hd / 2 + 0.08, hw * 0.85, 1.1 + hh * 0.55, 5, 0, 1.6, 1.4, "#c9b38f")
	-- porta do forno brilhando
	local fire = B.part(m, Vector3.new(3, 2.4, 0.3), CFrame.new(x + w * 0.2, 2.3, z + d * 0.1 + hd / 2 + 0.1), "#ff8a2a", M.Neon)
	fire.CastShadow = false
	-- chaminés
	chimney(m, x - w * 0.3, 1.1, z - d * 0.3, 13 * k, 2.2)
	if t >= 2 then
		chimney(m, x - w * 0.12, 1.1, z - d * 0.3, 15 * k, 2.4)
	end
	-- alto-forno (estágio 3+)
	if t >= 3 then
		B.cyl(m, 4, 9 * k, x + w * 0.3, 1.1, z - d * 0.28, "#4a4e52", M.CorrodedMetal)
		B.cyl(m, 2.6, 3, x + w * 0.3, 1.1 + 9 * k, z - d * 0.28, "#3a3e42", M.Metal)
		B.cylH(m, 0.8, 5, CFrame.new(x + w * 0.1, 7 * k, z - d * 0.28), "#5b5f63", M.Metal)
	end
	-- monte de carvão e lingotes
	for i = 0, 2 do
		B.ball(m, 2.2 - i * 0.4, x + w * 0.35 + i * 0.6, 1.2, z + d * 0.42 - i * 0.5, "#1e1e20", M.Slate)
	end
	if t >= 4 then
		for i = 0, 3 do
			B.box(m, 2, 0.5, 0.8, x - w * 0.35, 1.1 + i * 0.5, z + d * 0.42, "#9aa0a6", M.Metal, (i % 2) * 0.2)
		end
	end
	if t >= 5 then
		local cr = B.box(m, 0.6, 0.6, d * 0.9, x + w * 0.45, 9, z, "#e9b949", M.Metal)
		cr.CastShadow = false
		B.box(m, 0.6, 8, 0.6, x + w * 0.45, 1.1, z - d * 0.44, "#e9b949", M.Metal)
		B.box(m, 0.6, 8, 0.6, x + w * 0.45, 1.1, z + d * 0.44, "#e9b949", M.Metal)
	end
end

-- ===================== Poço de petróleo =====================
local function pumpjack(m, x, z, s)
	B.box(m, 4.5 * s, 0.6, 1.6 * s, x, 1.1, z, "#3a3a36", M.Metal)
	-- cavalete
	B.box(m, 0.4, 3.6 * s, 0.4, x - 0.4 * s, 1.7, z - 0.5 * s, "#5b5f63", M.Metal)
	B.box(m, 0.4, 3.6 * s, 0.4, x - 0.4 * s, 1.7, z + 0.5 * s, "#5b5f63", M.Metal)
	local piv = CFrame.new(x - 0.4 * s, 1.7 + 3.6 * s, z)
	local beam = B.part(m, Vector3.new(5.4 * s, 0.6 * s, 0.6 * s), piv * CFrame.new(0.3 * s, 0.3 * s, 0), "#c8322b", M.Metal)
	local head = B.part(m, Vector3.new(0.8 * s, 2 * s, 0.9 * s), piv * CFrame.new(3 * s, -0.3 * s, 0), "#c8322b", M.Metal)
	local cw = B.part(m, Vector3.new(1.2 * s, 1.4 * s, 1 * s), piv * CFrame.new(-2.2 * s, -0.8 * s, 0), "#3a3a36", M.Metal)
	local ph = math.random() * 6
	for _, p in { beam, head, cw } do
		Anim.rock(p, piv, 0.32, 1.8, ph)
	end
	B.cyl(m, 0.5, 1.4 * s, x + 2.5 * s, 1.1, z, "#2a2a2a", M.Metal)
end
BUILD.oilwell = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	B.box(m, w * 0.96, 0.5, d * 0.96, x, 0.4, z, "#7d7258", M.Ground)
	B.cyl(m, 4.5, 0.15, x - w * 0.1, 0.65, z - d * 0.05, "#1a1a1c", M.Slate)
	pumpjack(m, x - w * 0.12, z + d * 0.25, 1)
	if t >= 2 then
		pumpjack(m, x - w * 0.15, z - d * 0.2, 0.85)
	end
	-- tanques
	local n = t >= 4 and 3 or t >= 3 and 2 or 1
	for i = 1, n do
		local tx, tz = x + w * 0.3, z + d * 0.32 - (i - 1) * d * 0.3
		B.cyl(m, 4.4, 4 * k, tx, 0.9, tz, "#d9d5ca", M.Metal)
		B.cyl(m, 4.6, 0.4, tx, 0.9 + 4 * k, tz, "#a7a398", M.Metal)
		B.cyl(m, 4.5, 0.5, tx, 0.9 + 2 * k, tz, "#c8322b", M.SmoothPlastic)
	end
	-- torre de perfuração (estágio 3+)
	if t >= 3 then
		local th = 15 * k
		local bx, bz = x - w * 0.35, z - d * 0.35
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			local base = Vector3.new(bx + c[1] * 2, 0.9, bz + c[2] * 2)
			local top = Vector3.new(bx + c[1] * 0.4, th, bz + c[2] * 0.4)
			B.part(m, Vector3.new(0.35, (top - base).Magnitude, 0.35), CFrame.lookAt((base + top) / 2, top) * CFrame.Angles(math.pi / 2, 0, 0), "#3a3a3a", M.Metal)
		end
		for i = 1, 4 do
			local sz = 4 - i * 0.75
			B.box(m, sz, 0.25, sz, bx, i * th / 5, bz, "#3a3a3a", M.Metal)
		end
		B.ball(m, 0.6, bx, th + 0.3, bz, "#ff3b2f", M.Neon)
	end
	-- dutos
	B.cylH(m, 0.6, w * 0.5, CFrame.new(x + w * 0.05, 1.3, z - d * 0.42), "#5b5f63", M.Metal)
end

-- ===================== Casa da Moeda =====================
BUILD.mint = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#b0a994")
	for i = 0, 1 do
		B.box(m, w * 0.72 - i, 0.5, 2, x, 1.1 + i * 0.5, z + d * 0.33 - i * 0.6, "#e6dfcc", M.Marble)
	end
	B.box(m, w * 0.72, 6.5 * k, d * 0.42, x, 1.1, z - d * 0.06, "#ece6d6", M.Marble)
	for i = 0, 5 do
		B.cyl(m, 1, 6.5 * k, x - w * 0.31 + i * w * 0.124, 1.1, z + d * 0.18, "#f8f4ea", M.Marble)
	end
	B.box(m, w * 0.8, 0.8, d * 0.56, x, 1.1 + 6.5 * k, z, "#d8d0bb", M.Marble)
	B.gable(m, w * 0.8, d * 0.56, x, 1.9 + 6.5 * k, z, "#e0d8c3", M.Marble)
	-- moeda dourada no frontão
	B.part(m, Vector3.new(0.3, 2, 2), CFrame.new(x, 3.6 + 6.5 * k, z + d * 0.25) * CFrame.Angles(0, math.pi / 2, 0), "#e9b949", M.Foil, Enum.PartType.Cylinder)
	door(m, CFrame.new(x, 1.6, z + d * 0.15), 2.4, 3.6, "#7a5a32")
	if t >= 3 then
		for _, sx in { -1, 1 } do
			B.box(m, 1.6, 2.4, 1.6, x + sx * w * 0.42, 1.1, z + d * 0.4, "#d8d0bb", M.Marble)
			B.ball(m, 1.2, x + sx * w * 0.42, 4.1, z + d * 0.4, "#e9b949", M.Foil)
		end
	end
	if t >= 4 then
		local tr = B.truck(m, "#3d4630")
		tr:PivotTo(CFrame.new(x - w * 0.3, 1.1, z + d * 0.38) * CFrame.Angles(0, math.pi / 2, 0))
	end
	if t >= 5 then
		B.part(m, Vector3.new(3.4, 3.4, 3.4), CFrame.new(x, 2 + 6.5 * k + 3.4, z - d * 0.1), "#e9b949", M.Foil, Enum.PartType.Ball)
	end
end

-- ===================== Quartel (infantaria) =====================
BUILD.barracks = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	B.box(m, w * 0.96, 0.5, d * 0.96, x, 0.4, z, "#9c8558", M.Ground)
	-- alojamentos de madeira
	local n = t >= 3 and 3 or 2
	for i = 1, n do
		local hz = z - d * 0.35 + (i - 1) * 5.2
		B.box(m, w * 0.55, 3, 4, x - w * 0.18, 0.9, hz, "#7d6a4a", M.WoodPlanks)
		B.gable(m, w * 0.55, 4, x - w * 0.18, 3.9, hz, "#4f5a3a", M.Slate, 0)
		windowRow(m, x - w * 0.18, hz, 2.08, w * 0.45, 2.3, 3, 0, 0.9, 1, "#d8d0bb")
	end
	-- pátio de formatura com mastro e soldados treinando
	B.box(m, w * 0.34, 0.12, d * 0.6, x + w * 0.3, 0.92, z + d * 0.1, "#b7a57a", M.Sand)
	B.flag(m, x + w * 0.42, 0.9, z - d * 0.32, 10 + t, "#56603e")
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
	if t >= 4 then
		B.tent(m, x - w * 0.3, z + d * 0.33, 0)
	end
	if t >= 5 then
		for i = 0, 2 do
			B.box(m, 0.4, 1.6, 2.4, x - w * 0.05, 0.9, z + d * 0.25 + i * 0.1 - 1, "#6b4a2a", M.Wood)
		end
	end
end

-- ===================== Base de artilharia =====================
BUILD.artillery = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = 1 + math.min(lvl, 25) * 0.02
	B.box(m, w * 0.96, 0.5, d * 0.96, x, 0.4, z, "#8f7a52", M.Ground)
	-- fosso circular de sacos de areia
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		B.box(m, 3.4, 1.6, 1.4, x + math.cos(a) * 6, 0.9, z + math.sin(a) * 6, "#b9a77a", M.Fabric, -a + math.pi / 2)
	end
	-- obuseiro que vira de um lado para o outro
	local piv = CFrame.new(x, 2.2, z)
	local parts = {
		B.box(m, 3.4, 1.6, 3, x, 1.3, z, "#56603e", M.Metal),
		B.cylH(m, 1 * k, 7.5 * k, CFrame.new(x + 3 * k, 3.6, z) * CFrame.Angles(0, 0, math.rad(22)), "#4a5238", M.Metal),
		B.box(m, 2.6, 1.8, 0.2, x + 0.6, 3, z, "#4f5a3a", M.Metal),
	}
	for _, sgn in { -1, 1 } do
		table.insert(parts, B.cylH(m, 2.2, 0.5, CFrame.new(x, 2, z + sgn * 1.7) * CFrame.Angles(0, math.pi / 2, 0), "#2a2a2a"))
	end
	for _, p in parts do
		Anim.sway(p, piv, 0.7, 0.25)
	end
	B.crates(m, x - w * 0.42, z + d * 0.3, 3, 4)
	if t >= 2 then
		for i = 0, 3 do
			B.cylH(m, 0.7, 2, CFrame.new(x + w * 0.35, 1.3 + (i % 2) * 0.7, z - d * 0.38 + i * 0.75), "#a88a3a", M.Metal)
		end
	end
	if t >= 3 then
		B.box(m, 4, 2.6, 3, x - w * 0.32, 0.9, z - d * 0.33, "#6f6b62", M.Concrete)
	end
	if t >= 4 then
		local p2 = CFrame.new(x + w * 0.3, 1.5, z + d * 0.35)
		B.cylH(m, 0.6, 4, p2 * CFrame.Angles(0, -math.pi / 2, math.rad(30)) * CFrame.new(1.6, 0, 0), "#3a3a36", M.Metal)
	end
end

-- ===================== Fábrica de tanques =====================
BUILD.tankfactory = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#8a8478")
	-- hangar em arco com a porta virada para +Z
	local hx, hz = x - w * 0.05, z - d * 0.12
	local hw, hl = w * 0.68 * k, d * 0.6
	B.part(m, Vector3.new(hl, hw, hw), CFrame.new(hx, 1.1, hz) * CFrame.Angles(0, math.pi / 2, 0), "#6f777f", M.CorrodedMetal, Enum.PartType.Cylinder)
	B.box(m, hw, 1, hl, hx, 0.9, hz, "#8a8478", M.Concrete)
	B.part(m, Vector3.new(hw * 0.95, hw * 0.48, 0.3), CFrame.new(hx, 1.1 + hw * 0.24, hz + hl / 2 + 0.05), "#56606a", M.DiamondPlate)
	B.part(m, Vector3.new(hw * 0.5, hw * 0.36, 0.3), CFrame.new(hx, 1.1 + hw * 0.18, hz + hl / 2 + 0.15), "#1f2226", M.SmoothPlastic)
	for i = 0, 3 do
		B.box(m, 0.3, 0.3, hl, hx - hw * 0.3 + i * hw * 0.2, 1.1 + hw * 0.47, hz, "#4a5056", M.Metal)
	end
	-- tanque pronto na frente
	B.tank(m, CFrame.new(x + w * 0.22, 1.1, z + d * 0.33) * CFrame.Angles(0, math.rad(-70), 0), t >= 3 and "#5c6b4a" or "#6b6a4a", 0.85)
	if t >= 2 then
		B.tank(m, CFrame.new(x - w * 0.28, 1.1, z + d * 0.35) * CFrame.Angles(0, math.rad(-100), 0), "#56603e", 0.75)
	end
	-- pórtico rolante (estágio 4+)
	if t >= 4 then
		for _, sx in { -1, 1 } do
			B.box(m, 0.6, 9, 0.6, x + sx * w * 0.44, 1.1, z + d * 0.42, "#e9b949", M.Metal)
		end
		B.box(m, w * 0.9, 0.6, 0.8, x, 10, z + d * 0.42, "#e9b949", M.Metal)
	end
	chimney(m, x + w * 0.38, 1.1, z - d * 0.38, 9 * k, 1.6, "#5b5f63")
end

-- ===================== Hospital =====================
BUILD.hospital = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d)
	local floors = t >= 3 and 3 or 2
	local hh = floors * 2.8 * k
	block(m, w * 0.72, hh, d * 0.5, x, 1.1, z - d * 0.05, "#f1efe8", M.Concrete, "#c9c6bb")
	for f = 0, floors - 1 do
		windowRow(m, x, z - d * 0.05, d * 0.25 + 0.08, w * 0.62, 1.1 + 1.5 + f * 2.8 * k, 5, 0, 1.1, 1.3, "#c9c6bb")
		windowRow(m, x, z - d * 0.05, w * 0.36 + 0.08, d * 0.4, 1.1 + 1.5 + f * 2.8 * k, 3, math.pi / 2, 1.1, 1.3, "#c9c6bb")
	end
	-- cruz vermelha no telhado e na fachada
	local roof = 1.6 + hh
	for _, s in { Vector3.new(5, 0.25, 1.5), Vector3.new(1.5, 0.25, 5) } do
		local p = B.part(m, s, CFrame.new(x, roof + 0.15, z - d * 0.05), "#d9332b", M.SmoothPlastic)
		p.CastShadow = false
	end
	for _, s in { Vector3.new(2.6, 0.8, 0.15), Vector3.new(0.8, 2.6, 0.15) } do
		local p = B.part(m, s, CFrame.new(x, 1.1 + hh - 1.5, z - d * 0.05 + d * 0.25 + 0.15), "#d9332b", M.SmoothPlastic)
		p.CastShadow = false
	end
	-- entrada coberta e ambulância
	B.box(m, 4.4, 0.4, 2.6, x - w * 0.18, 3.8, z + d * 0.28, "#c9c6bb", M.Concrete)
	door(m, CFrame.new(x - w * 0.18, 1.1, z + d * 0.2 + 0.1), 2.2, 2.6, "#8fb3c9")
	local amb = Instance.new("Model")
	B.root(amb)
	B.box(amb, 2.4, 2.2, 4.2, 0, 0.6, 0, "#f1efe8", M.Metal)
	B.box(amb, 0.8, 0.3, 0.8, 0, 2.8, -1, "#d9332b", M.Neon)
	for _, wv in { { 1.2, 1.3 }, { -1.2, 1.3 }, { 1.2, -1.3 }, { -1.2, -1.3 } } do
		B.cylH(amb, 1, 0.4, CFrame.new(wv[1], 0.5, wv[2]), "#1e1e1e")
	end
	amb:PivotTo(CFrame.new(x + w * 0.22, 1.1, z + d * 0.35) * CFrame.Angles(0, math.pi / 2, 0))
	amb.Parent = m
	if t >= 2 then
		B.tent(m, x + w * 0.3, z - d * 0.38, math.pi / 2)
	end
	if t >= 4 then
		B.cyl(m, 7, 0.3, x - w * 0.1, roof, z - d * 0.12, "#4a4a4a", M.Concrete)
	end
end

-- ===================== Centro de Pesquisa =====================
BUILD.lab = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#9a9a96")
	local hh = 6.5 * k
	block(m, w * 0.68, hh, d * 0.55, x - w * 0.05, 1.1, z - d * 0.05, "#a9b1b8", M.Concrete, "#7d858c")
	-- faixa de vidro
	B.box(m, w * 0.66, hh * 0.35, 0.3, x - w * 0.05, 1.1 + hh * 0.45, z - d * 0.05 + d * 0.275, "#3a5a78", M.Glass)
	windowRow(m, x - w * 0.05, z - d * 0.05, w * 0.34 + 0.08, d * 0.45, 1.1 + hh * 0.6, 3, math.pi / 2, 1, 1.8, "#7d858c")
	door(m, CFrame.new(x - w * 0.05, 1.1, z - d * 0.05 + d * 0.275 + 0.05), 2, 2.6, "#2b3440")
	-- antena parabólica girando
	local dx, dz = x + w * 0.05, z - d * 0.12
	local top = 1.6 + hh
	B.cyl(m, 0.9, 3, dx, top, dz, "#c0c0c0", M.Metal)
	local dish = B.part(m, Vector3.new(0.5, 6.4, 6.4), CFrame.new(dx, top + 4.2, dz) * CFrame.Angles(0, 0, math.rad(55)), "#e3e3e3", M.Metal, Enum.PartType.Cylinder)
	local feed = B.part(m, Vector3.new(0.3, 0.3, 2.8), CFrame.new(dx, top + 4.2, dz) * CFrame.Angles(0, 0, math.rad(55)) * CFrame.new(-1.4, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), "#9a9a9a", M.Metal)
	for _, p in { dish, feed } do
		Anim.orbit(p, CFrame.new(dx, 0, dz), 0.6)
	end
	-- mastro com luz piscando (estágio 2+)
	if t >= 2 then
		for i = 0, 2 do
			B.box(m, 0.6 - i * 0.12, 3, 0.6 - i * 0.12, x - w * 0.3, top + i * 3, z - d * 0.2, "#b0b0aa", M.Metal)
		end
		B.ball(m, 0.6, x - w * 0.3, top + 9.3, z - d * 0.2, "#ff3b2f", M.Neon)
	end
	if t >= 3 then
		B.cyl(m, 3, 3.2, x + w * 0.35, 1.1, z + d * 0.33, "#d9dde0", M.Metal)
		B.part(m, Vector3.new(3, 3, 3), CFrame.new(x + w * 0.35, 4.3, z + d * 0.33), "#d9dde0", M.Metal, Enum.PartType.Ball)
	end
	if t >= 4 then
		for i = 0, 2 do
			B.box(m, 1.6, 0.2, 2.6, x - w * 0.2 + i * 2, top + 0.25, z + d * 0.1, "#2b3a5a", M.Glass, 0)
		end
	end
end

-- ===================== Gabinete de Guerra (recrutamento) =====================
BUILD.command = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#8f8a7c")
	local hh = 6 * k
	block(m, w * 0.7, hh, d * 0.55, x, 1.1, z - d * 0.05, "#6b7550", M.Concrete, "#4f5a3a")
	windowRow(m, x, z - d * 0.05, d * 0.275 + 0.08, w * 0.6, 1.1 + hh * 0.6, 4, 0, 1.2, 1.4, "#d8d0bb")
	windowRow(m, x, z - d * 0.05, w * 0.35 + 0.08, d * 0.45, 1.1 + hh * 0.6, 3, math.pi / 2, 1.2, 1.4, "#d8d0bb")
	door(m, CFrame.new(x, 1.1, z - d * 0.05 + d * 0.275 + 0.08), 2.4, 3, "#3a2a1e")
	-- toldo listrado e placa
	for i = 0, 4 do
		local p = B.box(m, 1, 0.3, 1.8, x - 2 + i, 4.4, z + d * 0.3, i % 2 == 0 and "#8b3a2b" or "#f2efe6", M.Fabric)
		p.CastShadow = false
	end
	B.box(m, 4, 1.2, 0.2, x, 1.1 + hh - 1.2, z - d * 0.05 + d * 0.275 + 0.12, "#e9b949", M.Metal)
	-- antenas de rádio
	local top = 1.6 + hh
	B.cyl(m, 0.3, 9, x - w * 0.22, top, z - d * 0.15, "#c0c0c0", M.Metal)
	B.cyl(m, 0.3, 6 + t, x - w * 0.12, top, z - d * 0.2, "#c0c0c0", M.Metal)
	B.flag(m, x + w * 0.25, top, z - d * 0.2, 7, "#e9b949")
	if t >= 3 then
		local jeep = Instance.new("Model")
		B.root(jeep)
		B.box(jeep, 2.4, 1.4, 4, 0, 0.6, 0, "#4f5a3a", M.Metal)
		for _, wv in { { 1.3, 1.3 }, { -1.3, 1.3 }, { 1.3, -1.3 }, { -1.3, -1.3 } } do
			B.cylH(jeep, 1.2, 0.5, CFrame.new(wv[1], 0.6, wv[2]), "#1e1e1e")
		end
		jeep:PivotTo(CFrame.new(x + w * 0.32, 1.1, z + d * 0.35) * CFrame.Angles(0, 0.4, 0))
		jeep.Parent = m
	end
	if t >= 4 then
		B.box(m, w * 0.4, 2.6, 0.3, x - w * 0.15, 1.1, z + d * 0.42, "#2c3b2a", M.Wood)
	end
end

-- ===================== Armazém =====================
BUILD.depot = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#8f8a7c")
	local hh = 4.5 * k
	B.box(m, w * 0.78, hh, d * 0.55, x, 1.1, z - d * 0.08, "#9a8c70", M.WoodPlanks)
	B.gable(m, w * 0.78, d * 0.55, x, 1.1 + hh, z - d * 0.08, "#5b5f63", M.CorrodedMetal, 0)
	-- portas de carga para +Z
	for i = -1, 1, 2 do
		B.part(m, Vector3.new(3.2, 3.4, 0.25), CFrame.new(x + i * w * 0.2, 2.8, z - d * 0.08 + d * 0.275 + 0.05), "#5b5f63", M.DiamondPlate)
	end
	B.crates(m, x - w * 0.4, z + d * 0.3, t >= 3 and 6 or 3, 5)
	B.barrels(m, x + w * 0.15, z + d * 0.36, t >= 2 and 6 or 3, "#3d4630")
	if t >= 3 then
		-- empilhadeira
		B.box(m, 1.4, 1.2, 2, x + w * 0.38, 1.1, z + d * 0.32, "#e9b949", M.Metal)
		B.box(m, 0.2, 2.6, 0.2, x + w * 0.38 - 0.5, 1.1, z + d * 0.32 - 1.1, "#3a3a36", M.Metal)
		B.box(m, 0.2, 2.6, 0.2, x + w * 0.38 + 0.5, 1.1, z + d * 0.32 - 1.1, "#3a3a36", M.Metal)
	end
	if t >= 4 then
		B.box(m, w * 0.3, hh * 0.8, d * 0.3, x - w * 0.3, 1.1, z - d * 0.38, "#8a7c60", M.WoodPlanks)
	end
end

-- ===================== Embaixada (aliança) =====================
BUILD.embassy = function(m, x, z, w, d, lvl)
	local t = tier(lvl)
	local k = grow(lvl)
	pad(m, x, z, w, d, "#b0a994")
	local hh = 5.5 * k
	block(m, w * 0.7, hh, d * 0.45, x, 1.1, z - d * 0.08, "#e2d8bf", M.Limestone, "#b8ab8a")
	windowRow(m, x, z - d * 0.08, d * 0.225 + 0.08, w * 0.6, 1.1 + hh * 0.55, 5, 0, 1, 1.8)
	door(m, CFrame.new(x, 1.1, z - d * 0.08 + d * 0.225 + 0.1), 2, 3, "#4a3420")
	-- cúpula
	B.cyl(m, 5, 1.2, x, 1.6 + hh, z - d * 0.08, "#b8ab8a", M.Limestone)
	B.part(m, Vector3.new(4.8, 4.8, 4.8), CFrame.new(x, 2.8 + hh, z - d * 0.08), t >= 4 and "#e9b949" or "#5f8f7a", t >= 4 and M.Foil or M.Metal, Enum.PartType.Ball)
	-- fileira de bandeiras das nações amigas
	local cols = { "#3d5a80", "#c8322b", "#e9b949", "#56603e", "#f2efe6" }
	local n = math.min(5, 2 + t)
	for i = 1, n do
		B.flag(m, x - w * 0.4 + (i - 1) * w * 0.2, 1.1, z + d * 0.4, 8, cols[i])
	end
	if t >= 3 then
		B.box(m, w * 0.6, 0.5, 2, x, 1.1, z + d * 0.24, "#5a7a3a", M.Grass)
	end
end

return BUILD
