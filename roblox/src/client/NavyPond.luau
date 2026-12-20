-- 7x Kingdom — Tanque do Almirantado (3D): a noroeste da muralha, um tanque de pedra clara com água azul e o fundo
-- riscado em quadrados (o mar da Batalha Naval), dois navios em miniatura dando a volta e balançando, boia, coluna
-- de água subindo onde caiu um tiro, o prédio do Almirantado com colunas, telhado azul e âncora dourada, farolete com
-- luz girando, marinheiros na borda e bandeirolas de sinal. Tocar abre a Batalha Naval do Almirantado (QG 9). Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(-55, 0, -40)
P.HQ = 9
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local STONE, STONE2, GOLD, NAVY, WHITE = "#e3d8bf", "#c9bb98", "#e2b33a", "#24456e", "#f4f1e6"
local PW, PD = 28, 18 -- espelho d'água
local WY = 0.8 -- altura da água

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

local function sign(m: Model, pos: Vector3, text: string, bg: string, cb: () -> ())
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(pos), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(160, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex(bg)
	btn.Text = text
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
	btn.Activated:Connect(cb)
	bb.Parent = anchor
end

-- navio em miniatura dando voltas numa elipse (proa para -Z do quadro)
local function miniShip(m: Model, c: Vector3, rx: number, rz: number, speed: number, phase: number, hull: string, scale: number)
	local function frame(t: number): CFrame
		local a = phase + t * speed
		local pos = Vector3.new(c.X + math.cos(a) * rx, WY + 0.15, c.Z + math.sin(a) * rz)
		local dir = Vector3.new(-math.sin(a) * rx, 0, math.cos(a) * rz) * math.sign(speed)
		return CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, math.sin(t * 1.6 + phase) * 0.05) + Vector3.new(0, math.sin(t * 1.3 + phase) * 0.08, 0)
	end
	local s = scale
	local function add(size: Vector3, off: CFrame, col: string, mat: Enum.Material?, shape: Enum.PartType?, extra: ((number) -> CFrame)?)
		local p = B.part(m, size * s, frame(0) * CFrame.new(off.Position * s) * off.Rotation, col, mat, shape)
		p.CastShadow = false
		local o = CFrame.new(off.Position * s) * off.Rotation
		Anim.add(p, function(t)
			local cf = frame(t) * o
			return if extra then cf * extra(t) else cf
		end)
		return p
	end
	-- casco, faixa vermelha na linha d'água, proa em cunha
	add(Vector3.new(1.4, 0.7, 4.2), CFrame.new(0, 0.2, 0.3), hull, M.Metal)
	add(Vector3.new(1.42, 0.22, 4.22), CFrame.new(0, -0.08, 0.3), "#b8322a", M.SmoothPlastic)
	local bow = B.wedge(m, Vector3.new(1.4, 0.7, 1.3) * s, frame(0) * CFrame.new(Vector3.new(0, 0.2, -2.45) * s) * CFrame.Angles(0, math.pi, 0), hull, M.Metal)
	bow.CastShadow = false
	local bowOff = CFrame.new(Vector3.new(0, 0.2, -2.45) * s) * CFrame.Angles(0, math.pi, 0)
	Anim.add(bow, function(t)
		return frame(t) * bowOff
	end)
	-- convés, ponte, chaminé e torres de canhão
	add(Vector3.new(1.2, 0.08, 4.6), CFrame.new(0, 0.58, 0), "#b08a5a", M.WoodPlanks)
	add(Vector3.new(0.9, 0.7, 1.1), CFrame.new(0, 0.95, 0.4), "#d8dde2", M.SmoothPlastic)
	add(Vector3.new(0.7, 0.35, 0.8), CFrame.new(0, 1.45, 0.4), "#9aa4ae", M.Metal)
	add(Vector3.new(0.9, 0.5, 0.5), CFrame.new(0, 1.2, 1.3) * CFrame.Angles(0, 0, math.pi / 2), "#2c2c2c", M.Metal, Enum.PartType.Cylinder)
	add(Vector3.new(0.52, 0.12, 0.52), CFrame.new(0, 1.62, 1.3), GOLD, M.Metal)
	for _, z in { -1.4, 2.1 } do
		local sw = (z * 0.7)
		add(Vector3.new(0.75, 0.35, 0.75), CFrame.new(0, 0.78, z), "#7d8792", M.Metal, nil, function(t)
			return CFrame.Angles(0, math.sin(t * 0.7 + sw) * 0.6, 0)
		end)
		add(Vector3.new(0.12, 0.12, 0.9), CFrame.new(0, 0.82, z - 0.55), "#3a3f44", M.Metal, nil, function(t)
			return CFrame.new(0, 0, 0.55) * CFrame.Angles(0, math.sin(t * 0.7 + sw) * 0.6, 0) * CFrame.new(0, 0, -0.55)
		end)
	end
	-- mastro com bandeirinha
	add(Vector3.new(0.08, 1.4, 0.08), CFrame.new(0, 1.9, 0.1), "#5a3a1e", M.Wood)
	add(Vector3.new(0.04, 0.32, 0.5), CFrame.new(0, 2.4, 0.38), WHITE, M.Fabric, nil, function(t)
		return CFrame.new(0, 0, -0.25) * CFrame.Angles(0, math.sin(t * 5 + phase) * 0.35, 0) * CFrame.new(0, 0, 0.25)
	end)
end

-- âncora dourada (aro, haste, braço e pontas) no plano XY, de frente para +Z
local function anchorEmblem(m: Model, cf: CFrame, s: number)
	B.part(m, Vector3.new(0.25, 2.2, 0.2) * s, cf, GOLD, M.Metal).CastShadow = false
	B.part(m, Vector3.new(1.4, 0.25, 0.2) * s, cf * CFrame.new(0, 0.55 * s, 0), GOLD, M.Metal).CastShadow = false
	local ring = B.part(m, Vector3.new(0.2, 0.7, 0.7) * s, cf * CFrame.new(0, 1.3 * s, 0) * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Metal, Enum.PartType.Cylinder)
	ring.CastShadow = false
	B.part(m, Vector3.new(1.7, 0.25, 0.2) * s, cf * CFrame.new(0, -1 * s, 0), GOLD, M.Metal).CastShadow = false
	for _, sx in { -1, 1 } do
		B.part(m, Vector3.new(0.25, 0.7, 0.2) * s, cf * CFrame.new(sx * 0.8 * s, -0.75 * s, 0) * CFrame.Angles(0, 0, sx * 0.5), GOLD, M.Metal).CastShadow = false
	end
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "TanqueAlmirantado"
	m:SetAttribute("Tap", "navy")
	local c = P.POS
	-- gramado e passeio de pedra em volta
	B.box(m, 46, 0.3, 46, c.X, 0.02, c.Z - 4, "#5f9a3e", M.Grass)
	B.box(m, PW + 8, 0.12, PD + 8, c.X, 0.3, c.Z, STONE2, M.Slate)
	-- borda do tanque (4 muretas) com remate dourado nos cantos
	local rimH = 1.1
	B.box(m, PW + 3, rimH, 1.5, c.X, 0.3, c.Z - PD / 2 - 0.75, STONE, M.Limestone)
	B.box(m, PW + 3, rimH, 1.5, c.X, 0.3, c.Z + PD / 2 + 0.75, STONE, M.Limestone)
	B.box(m, 1.5, rimH, PD, c.X - PW / 2 - 0.75, 0.3, c.Z, STONE, M.Limestone)
	B.box(m, 1.5, rimH, PD, c.X + PW / 2 + 0.75, 0.3, c.Z, STONE, M.Limestone)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = c.X + sx * (PW / 2 + 0.75), c.Z + sz * (PD / 2 + 0.75)
			B.box(m, 2, 1.5, 2, x, 0.3, z, STONE2, M.Limestone)
			noShadow(B.ball(m, 1.1, x, 2.2, z, GOLD, M.Metal))
		end
	end
	-- fundo azul-escuro riscado em quadrados 6×6 (o mar da Batalha Naval)
	B.box(m, PW, 0.1, PD, c.X, 0.25, c.Z, "#1d4f7a", M.SmoothPlastic)
	for k = 1, 5 do
		noShadow(B.box(m, 0.14, 0.04, PD, c.X - PW / 2 + k * PW / 6, 0.36, c.Z, "#e8f6ff", M.SmoothPlastic))
		noShadow(B.box(m, PW, 0.04, 0.14, c.X, 0.36, c.Z - PD / 2 + k * PD / 6, "#e8f6ff", M.SmoothPlastic))
	end
	-- letras e números no fundo: quadradinhos vermelhos (acertos) e brancos (água)
	for _, q in { { 2, 3, "#e8524a" }, { 3, 3, "#e8524a" }, { 5, 1, WHITE }, { 1, 5, WHITE }, { 4, 6, WHITE } } do
		local x = c.X - PW / 2 + (q[1] - 0.5) * PW / 6
		local z = c.Z - PD / 2 + (q[2] - 0.5) * PD / 6
		noShadow(B.cyl(m, 1.1, 0.06, x, 0.36, z, q[3], M.SmoothPlastic))
	end
	-- espelho d'água
	local water = B.part(m, Vector3.new(PW, 0.12, PD), CFrame.new(c.X, WY, c.Z), "#4aa8e0", M.Glass)
	water.Transparency = 0.55
	water.CastShadow = false
	water.CanQuery = false
	-- dois navios em miniatura dando a volta em sentidos opostos
	miniShip(m, c, 10, 6, 0.32, 0, "#6f7c8a", 1)
	miniShip(m, c, 5, 1.6, -0.45, math.pi, "#4d6a86", 0.8)
	-- boia vermelha e branca
	local buoy = noShadow(B.cyl(m, 0.9, 1, c.X + 10.5, WY - 0.3, c.Z - 6.5, "#e8524a", M.SmoothPlastic))
	local cap = noShadow(B.ball(m, 0.6, c.X + 10.5, WY + 0.9, c.Z - 6.5, WHITE, M.SmoothPlastic))
	Anim.bob(buoy, 0.12, 1.8, 0)
	Anim.bob(cap, 0.12, 1.8, 0)
	-- coluna de água do "tiro" (sobe e afunda)
	local splash = B.part(m, Vector3.new(1, 2.4, 1), CFrame.new(c.X - 8, WY - 1.2, c.Z + 4), "#e8f6ff", M.SmoothPlastic, Enum.PartType.Ball)
	splash.Transparency = 0.25
	splash.CastShadow = false
	local sbase = splash.CFrame
	Anim.add(splash, function(t)
		local k = (t * 0.5) % 1
		local h = if k < 0.25 then math.sin(k / 0.25 * math.pi) * 1.7 else 0
		return sbase + Vector3.new(0, h, 0)
	end)
	-- prédio do Almirantado ao norte do tanque
	local bz = c.Z - PD / 2 - 9
	B.box(m, 18, 0.6, 9, c.X, 0.3, bz, STONE2, M.Limestone)
	B.box(m, 16, 6.2, 7, c.X, 0.9, bz - 0.4, STONE, M.Limestone)
	B.box(m, 16.4, 0.5, 7.4, c.X, 3.8, bz - 0.4, STONE2, M.Limestone) -- friso do meio
	B.box(m, 16.6, 0.45, 7.6, c.X, 7.1, bz - 0.4, GOLD, M.Metal)
	B.roof(m, 16.6, 7.6, c.X, 7.5, bz - 0.4, 3.2, STONE, NAVY, 0, M.Slate, GOLD)
	-- pórtico com colunas e frontão
	for k = -2, 2 do
		noShadow(B.cyl(m, 0.7, 5.6, c.X + k * 2.2, 0.9, bz + 3.8, WHITE, M.Marble))
	end
	B.box(m, 11.4, 0.6, 2.2, c.X, 6.5, bz + 3.6, STONE2, M.Limestone)
	B.box(m, 10.8, 0.25, 1.8, c.X, 0.9, bz + 3.6, STONE2, M.Limestone)
	-- porta azul com âncora dourada em cima
	B.box(m, 2.2, 3.2, 0.2, c.X, 0.9, bz + 3.05, NAVY, M.Wood)
	anchorEmblem(m, CFrame.new(c.X, 5.2, bz + 3.2), 0.75)
	-- janelas redondas (escotilhas)
	for _, x in { -5.6, -3.4, 3.4, 5.6 } do
		for _, y in { 2.4, 5.4 } do
			local w = B.part(m, Vector3.new(0.2, 1.1, 1.1), CFrame.new(c.X + x, y, bz + 3.12) * CFrame.Angles(0, math.pi / 2, 0), "#8fd0ff", M.Glass, Enum.PartType.Cylinder)
			w.CastShadow = false
			B.lit(w)
			local fr = B.part(m, Vector3.new(0.15, 1.35, 1.35), CFrame.new(c.X + x, y, bz + 3.06) * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Metal, Enum.PartType.Cylinder)
			fr.CastShadow = false
		end
	end
	-- mastro de sinais com bandeirolas coloridas até o telhado
	local mx = c.X + 11
	noShadow(B.cyl(m, 0.35, 12, mx, 0.3, bz + 2, WHITE, M.Metal))
	B.part(m, Vector3.new(4, 0.25, 0.25), CFrame.new(mx, 9.5, bz + 2), WHITE, M.Metal).CastShadow = false
	noShadow(B.ball(m, 0.5, mx, 12.4, bz + 2, GOLD, M.Metal))
	local SIG = { "#e8524a", "#f2c94c", "#3d8ee0", WHITE, "#2fae5a", "#e8524a", "#f2c94c" }
	local from, to = Vector3.new(mx, 12, bz + 2), Vector3.new(c.X + 7, 7.4, bz + 2.6)
	for i, col in SIG do
		local p = from:Lerp(to, i / (#SIG + 1))
		local f = B.part(m, Vector3.new(0.05, 0.6, 0.6), CFrame.new(p + Vector3.new(0, -0.35, 0)) * CFrame.Angles(0, math.pi / 2, math.pi / 4), col, M.Fabric)
		f.CastShadow = false
		Anim.sway(f, CFrame.new(p), 0.25, 2.2, i)
	end
	local from2 = Vector3.new(mx, 12, bz + 2)
	local to2 = Vector3.new(c.X + 14, 0.6, bz + 6)
	for i, col in SIG do
		local p = from2:Lerp(to2, i / (#SIG + 1))
		local f = B.part(m, Vector3.new(0.05, 0.6, 0.6), CFrame.new(p + Vector3.new(0, -0.35, 0)) * CFrame.Angles(0, 0.4, math.pi / 4), col, M.Fabric)
		f.CastShadow = false
		Anim.sway(f, CFrame.new(p), 0.25, 2.2, i + 3)
	end
	B.flag(m, c.X - 11, 0.3, bz + 2, 11, NAVY)
	-- farolete listrado no canto sudoeste com luz girando
	local lx, lz = c.X - PW / 2 - 3.5, c.Z + PD / 2 + 3.5
	for k = 0, 3 do
		noShadow(B.cyl(m, 2.2 - k * 0.2, 1.4, lx, 0.3 + k * 1.4, lz, if k % 2 == 0 then WHITE else "#d23a2e", M.SmoothPlastic))
	end
	noShadow(B.cyl(m, 2.2, 0.3, lx, 5.9, lz, NAVY, M.Metal))
	local lamp = B.cyl(m, 1.1, 1, lx, 6.2, lz, "#ffe9a8", M.Neon)
	lamp.CastShadow = false
	noShadow(B.part(m, Vector3.new(1.8, 0.9, 1.8), CFrame.new(lx, 7.6, lz), "#d23a2e", M.SmoothPlastic))
	local beam = B.part(m, Vector3.new(0.4, 0.4, 7), CFrame.new(lx, 6.7, lz - 3.5), "#fff3c4", M.Neon)
	beam.Transparency = 0.55
	beam.CastShadow = false
	beam.CanQuery = false
	Anim.orbit(beam, CFrame.new(lx, 6.7, lz), 1.2)
	-- marinheiros na borda, um deles acenando
	local sailors = {
		{ x = c.X - 6, z = c.Z + PD / 2 + 2.6, ry = math.pi },
		{ x = c.X + 4, z = c.Z + PD / 2 + 2.6, ry = math.pi },
		{ x = c.X + PW / 2 + 2.6, z = c.Z - 2, ry = -math.pi / 2 },
	}
	for i, sl in sailors do
		local sm = B.soldier(m, CFrame.new(sl.x, 0.45, sl.z) * CFrame.Angles(0, sl.ry, 0), "#f4f1e6")
		sm.Name = "Marinheiro" .. i
		-- quepe azul por cima do quepe do soldado (cabeça em proporção de adulto)
		noShadow(B.cyl(m, 0.5, 0.13, sl.x, 2.71, sl.z, NAVY, M.Fabric))
		if i == 2 then
			-- o que acena troca o braço esquerdo caído pelo braço erguido
			local base = CFrame.new(sl.x, 0.45, sl.z) * CFrame.Angles(0, sl.ry, 0)
			for _, p in sm:GetChildren() do
				if p:IsA("BasePart") then
					local o = base:PointToObjectSpace(p.Position)
					if o.X < -0.3 and o.Y > 0.8 and o.Y < 1.8 then
						p:Destroy()
					end
				end
			end
		end
	end
	local sx2, sz2 = c.X + 4.43, c.Z + PD / 2 + 2.6
	local arm = B.part(m, Vector3.new(0.18, 0.72, 0.22), CFrame.new(sx2 + 0.05, 2.58, sz2), "#f4f1e6", M.Fabric)
	arm.CastShadow = false
	local hand = B.part(m, Vector3.new(0.15, 0.15, 0.15), CFrame.new(sx2 + 0.07, 2.98, sz2), "#f0c29c", M.SmoothPlastic, Enum.PartType.Ball)
	hand.CastShadow = false
	for _, p in { arm, hand } do
		Anim.rock(p, CFrame.new(sx2, 2.22, sz2), 0.5, 4, 0)
	end
	-- bancos, postes de luz e âncoras decorativas
	for _, x in { -10, 10 } do
		B.box(m, 3.2, 0.25, 0.9, c.X + x, 1.0, c.Z + PD / 2 + 5.5, "#9a6236", M.Wood)
		for _, dx in { -1.3, 1.3 } do
			B.box(m, 0.25, 0.7, 0.8, c.X + x + dx, 0.3, c.Z + PD / 2 + 5.5, "#3a3a3a", M.Metal)
		end
	end
	B.lamp(m, c.X - PW / 2 - 3, c.Z - PD / 2 - 2)
	B.lamp(m, c.X + PW / 2 + 3, c.Z - PD / 2 - 2)
	B.lamp(m, c.X + PW / 2 + 3, c.Z + PD / 2 + 3)
	anchorEmblem(m, CFrame.new(c.X - 15, 1.6, c.Z - PD / 2 - 3) * CFrame.Angles(0, 0.3, 0), 0.9)
	-- placa
	sign(m, Vector3.new(c.X, 13.5, bz), "⚓ Batalha Naval", "#24456e", function()
		if P.onTap then
			P.onTap()
		end
	end)
	m.Parent = parent
	return m
end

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
