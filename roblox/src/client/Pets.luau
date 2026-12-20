-- 7x Kingdom — Mascotes de Guerra em 3D: cão, gato, cavalo e urso no estilo desenho animado
-- (corpo redondo, cabeça grande com olhos brilhantes, focinho, coleira com medalha e uniforme fofo),
-- com pernas que andam, rabo que abana e cabeça que olha em volta. O mascote em campanha
-- passeia pela praça do QG, para nos cantos e pula de alegria quando é adotado ou alimentado.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local B = require(script.Parent:WaitForChild("Build3D"))

local Pets = {}
local M = Enum.Material
local SM, NEON, FAB = M.SmoothPlastic, M.Neon, M.Fabric
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local UP = CFrame.Angles(0, 0, math.pi / 2) -- cilindro em pé (eixo X vira Y)
local FWD = CFrame.Angles(0, math.pi / 2, 0) -- cilindro deitado para a frente (eixo X vira Z)
local INK = "#1c1a22"
local PINK = "#f28aa0"
local BLUSH = "#ff9fae"
local GOLD = "#f2b632"
local GOLD2 = "#ffe48a"
local OLIVE = "#66733f"
local OLIVE2 = "#4f5a32"
local LEATHER = "#7a5232"

-- peça do boneco: off = posição em relação ao pivô (no chão, frente para -Z)
-- role: leg (gira no quadril), tail (abana), head (olha em volta), ear (cabeça + balanço), body (sobe e desce)
type Bit = { p: BasePart, off: CFrame, role: string, hip: CFrame?, ph: number, ear: CFrame? }
export type Rig = { model: Model, bits: { Bit }, kind: string, speed: number, stride: number }
-- cabeça: pivô do pescoço, centro e raio da bola (no espaço do pescoço)
type Head = { rig: Rig, neck: CFrame, c: Vector3, r: number }

local function bit(rig: Rig, size: Vector3, off: CFrame, color: string, role: string, mat: Enum.Material?, shape: Enum.PartType?, hip: CFrame?, ph: number?): BasePart
	local p = B.part(rig.model, size, off, color, mat or SM, shape)
	p.CanQuery = false
	table.insert(rig.bits, { p = p, off = off, role = role, hip = hip, ph = ph or 0 })
	return p
end
-- calço (orelha pontuda): ear = pivô de balanço da orelha
local function wbit(rig: Rig, size: Vector3, off: CFrame, color: string, role: string, hip: CFrame?, ear: CFrame?): BasePart
	local p = B.wedge(rig.model, size, off, color, SM)
	p.CanQuery = false
	table.insert(rig.bits, { p = p, off = off, role = role, hip = hip, ph = 0, ear = ear })
	return p
end
local function ball(rig: Rig, d: number, pos: Vector3, color: string, role: string, hip: CFrame?, ph: number?, mat: Enum.Material?): BasePart
	return bit(rig, Vector3.new(d, d, d), CFrame.new(pos), color, role, mat, BALL, hip, ph)
end
-- cilindro de a até b (com bolas nas pontas, se pedir): pernas, pescoço, rabo
local function seg(rig: Rig, a: Vector3, b: Vector3, d: number, color: string, role: string, hip: CFrame?, ph: number?, capA: boolean?, capB: boolean?)
	local dir = b - a
	local up = if math.abs(dir.Unit.Y) > 0.95 then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0)
	bit(rig, Vector3.new(dir.Magnitude, d, d), CFrame.lookAt((a + b) / 2, b, up) * FWD, color, role, SM, CYL, hip, ph)
	if capA then
		ball(rig, d, a, color, role, hip, ph)
	end
	if capB then
		ball(rig, d, b, color, role, hip, ph)
	end
end
-- corpo em cápsula ao longo de Z (cilindro + duas bolas)
local function capsule(rig: Rig, d: number, len: number, c: Vector3, color: string, mat: Enum.Material?)
	bit(rig, Vector3.new(len, d, d), CFrame.new(c) * FWD, color, "body", mat, CYL)
	ball(rig, d, c + Vector3.new(0, 0, -len / 2), color, "body", nil, nil, mat)
	ball(rig, d, c + Vector3.new(0, 0, len / 2), color, "body", nil, nil, mat)
end
-- anel em volta do corpo (colete, manta, faixa)
local function band(rig: Rig, d: number, len: number, c: Vector3, color: string, mat: Enum.Material?)
	return bit(rig, Vector3.new(len, d, d), CFrame.new(c) * FWD, color, "body", mat or FAB, CYL)
end
-- a cor mais clara do par (peito, focinho, patas)
local function light(a: string, b: string): (string, string)
	local ca, cb = Color3.fromHex(a), Color3.fromHex(b)
	if ca.R + ca.G + ca.B >= cb.R + cb.G + cb.B then
		return a, b
	end
	return b, a
end
local function mix(a: string, b: string, t: number): string
	return Color3.fromHex(a):Lerp(Color3.fromHex(b), t):ToHex()
end

-- quatro pernas redondas com patinhas: hy = altura do quadril, w = grossura, dx/dz = afastamento
local function legs(rig: Rig, hy: number, w: number, dx: number, dzF: number, dzB: number, color: string, paw: string, pd: number, hoof: boolean?)
	for _, l in { { -dx, dzF, 0 }, { dx, dzF, math.pi }, { -dx, dzB, math.pi }, { dx, dzB, 0 } } do
		local hip = CFrame.new(l[1], hy, l[2])
		local foot = Vector3.new(l[1], pd * 0.5, l[2])
		seg(rig, Vector3.new(l[1], hy + w * 0.2, l[2]), foot, w, color, "leg", hip, l[3])
		if hoof then
			-- casco escuro com meia clara
			bit(rig, Vector3.new(pd * 0.6, pd, pd), CFrame.new(l[1], pd * 0.3, l[2]) * UP, INK, "leg", SM, CYL, hip, l[3])
			bit(rig, Vector3.new(pd * 0.7, w * 1.08, w * 1.08), CFrame.new(l[1], pd * 0.85, l[2]) * UP, paw, "leg", SM, CYL, hip, l[3])
		else
			ball(rig, pd, Vector3.new(l[1], pd * 0.45, l[2] - pd * 0.14), paw, "leg", hip, l[3])
		end
	end
end

-- ---------- cabeça ----------
local function hbit(h: Head, size: Vector3, cf: CFrame, color: string, mat: Enum.Material?, shape: Enum.PartType?, role: string?, pivot: CFrame?): BasePart
	local p = bit(h.rig, size, h.neck * cf, color, role or "head", mat, shape, h.neck)
	if pivot then
		-- orelha: balança em volta da própria base
		h.rig.bits[#h.rig.bits].ear = h.neck * pivot
	end
	return p
end
local function hball(h: Head, d: number, pos: Vector3, color: string, mat: Enum.Material?, role: string?, pivot: CFrame?): BasePart
	return hbit(h, Vector3.new(d, d, d), CFrame.new(pos), color, mat, BALL, role, pivot)
end
-- ponto na superfície da cabeça na direção dir (afundado "inset")
local function surf(h: Head, dir: Vector3, inset: number): Vector3
	return h.c + dir.Unit * (h.r - inset)
end
local function head(rig: Rig, neck: CFrame, c: Vector3, r: number, color: string): Head
	local h: Head = { rig = rig, neck = neck, c = c, r = r }
	hball(h, r * 2, c, color)
	return h
end
-- olhos grandes e brilhantes: bolinha preta (ou íris colorida com pupila) e pontinho branco
local function eyes(h: Head, ex: number, ey: number, d: number, iris: string?)
	for _, sx in { -1, 1 } do
		local dir = Vector3.new(sx * ex, ey, -1).Unit
		local p = h.c + dir * (h.r - d * 0.3)
		if iris then
			hball(h, d, p, iris)
			p += dir * d * 0.28
			hball(h, d * 0.62, p, INK)
		else
			hball(h, d, p, INK)
		end
		hball(h, d * 0.34, p + dir * d * 0.3 + Vector3.new(d * 0.14, d * 0.18, 0), "#ffffff", NEON)
		hball(h, d * 0.16, p + dir * d * 0.32 + Vector3.new(-d * 0.12, -d * 0.12, 0), "#ffffff", NEON)
	end
end
-- bochechas rosadas
local function blush(h: Head, ex: number, ey: number, d: number)
	for _, sx in { -1, 1 } do
		hball(h, d, surf(h, Vector3.new(sx * ex, ey, -1), d * 0.3), BLUSH)
	end
end
-- focinho claro com nariz brilhante e linguinha
local function snout(h: Head, d: number, at: Vector3, color: string, nose: number, tongue: boolean?)
	hball(h, d, at, color)
	local np = at + Vector3.new(0, d * 0.22, -d * 0.4)
	hball(h, nose, np, INK)
	hball(h, nose * 0.35, np + Vector3.new(nose * 0.15, nose * 0.25, -nose * 0.36), "#ffffff", NEON)
	if tongue then
		hball(h, d * 0.3, at + Vector3.new(0, -d * 0.38, -d * 0.22), PINK)
	end
end
-- orelha pontuda: dois calços formando um triângulo, com o miolo rosado na frente
local function triEar(h: Head, cf: CFrame, hgt: number, base: number, th: number, color: string, inner: string?)
	local piv = h.neck * cf
	for _, sx in { -1, 1 } do
		local c1 = h.neck * cf * CFrame.new(sx * base / 4, hgt / 2, 0) * CFrame.Angles(0, -sx * math.pi / 2, 0)
		wbit(h.rig, Vector3.new(th, hgt, base / 2), c1, color, "ear", h.neck, piv)
		if inner then
			local c2 = h.neck * cf * CFrame.new(sx * base * 0.14, hgt * 0.36, -th * 0.55) * CFrame.Angles(0, -sx * math.pi / 2, 0)
			wbit(h.rig, Vector3.new(th * 0.5, hgt * 0.6, base * 0.28), c2, inner, "ear", h.neck, piv)
		end
	end
end
local function pointEars(h: Head, ex: number, ey: number, tilt: number, hgt: number, base: number, color: string, inner: string?)
	for _, sx in { -1, 1 } do
		local p = surf(h, Vector3.new(sx * ex, ey, 0.05), hgt * 0.12)
		triEar(h, CFrame.new(p) * CFrame.Angles(0, 0, -sx * tilt), hgt, base, h.r * 0.18, color, inner)
	end
end
-- orelha caída: duas rodelas formando uma gota ao lado da cabeça
local function flopEars(h: Head, d: number, color: string)
	for _, sx in { -1, 1 } do
		local top = surf(h, Vector3.new(sx * 0.7, 0.62, 0.0), d * 0.05)
		local cf = CFrame.new(top) * CFrame.Angles(0, sx * 0.45, sx * 0.3)
		hbit(h, Vector3.new(d * 0.2, d, d), cf * CFrame.new(sx * d * 0.1, -d * 0.2, 0), color, SM, CYL, "ear", cf)
		hbit(h, Vector3.new(d * 0.2, d * 0.86, d * 0.86), cf * CFrame.new(sx * d * 0.1, -d * 0.62, 0.0), color, SM, CYL, "ear", cf)
		hbit(h, Vector3.new(d * 0.2, d * 0.66, d * 0.66), cf * CFrame.new(sx * d * 0.1, -d * 0.98, 0.0), color, SM, CYL, "ear", cf)
	end
end
-- orelha redonda (urso)
local function roundEars(h: Head, d: number, color: string, inner: string)
	for _, sx in { -1, 1 } do
		local p = surf(h, Vector3.new(sx * 0.62, 0.78, -0.05), d * 0.2)
		local pv = CFrame.new(h.c + (p - h.c) * 0.8)
		hball(h, d, p, color, SM, "ear", pv)
		hball(h, d * 0.58, p + Vector3.new(0, -d * 0.04, -d * 0.24), inner, SM, "ear", pv)
	end
end
-- coleira vermelha com medalha dourada (no pescoço, gira junto com a cabeça)
local function collar(h: Head, at: Vector3, d: number, color: string?, tilt: number?)
	local cf = CFrame.new(at) * CFrame.Angles(-(tilt or 0.5), 0, 0)
	hbit(h, Vector3.new(d * 0.2, d, d), cf * UP, color or "#d23a32", FAB, CYL)
	local md = d * 0.34
	local mp = cf * CFrame.new(0, -md * 0.45, -d * 0.5 - md * 0.05)
	hbit(h, Vector3.new(md * 0.22, md, md), mp * FWD, GOLD, M.Metal, CYL)
	hbit(h, Vector3.new(md * 0.12, md * 0.5, md * 0.5), mp * CFrame.new(0, 0, -md * 0.1) * FWD, GOLD2, NEON, CYL)
end

-- ---------- uniforme fofo ----------
-- colete militar (anel no corpo) com bolsinhas e insígnia dourada dos lados
local function vest(rig: Rig, d: number, len: number, c: Vector3, color: string, trim: string?)
	band(rig, d, len, c, color)
	local t = trim or OLIVE2
	band(rig, d * 1.02, len * 0.14, c + Vector3.new(0, 0, -len * 0.43), t)
	band(rig, d * 1.02, len * 0.14, c + Vector3.new(0, 0, len * 0.43), t)
	for _, sx in { -1, 1 } do
		local side = c + Vector3.new(sx * d * 0.5, -d * 0.02, 0)
		bit(rig, Vector3.new(d * 0.12, d * 0.3, d * 0.3), CFrame.new(side + Vector3.new(0, 0, len * 0.18)) * CFrame.Angles(0, 0, sx * 0.25), t, "body", FAB)
		bit(rig, Vector3.new(d * 0.06, d * 0.24, d * 0.24), CFrame.new(side + Vector3.new(sx * d * 0.03, d * 0.08, -len * 0.18)), GOLD, "body", M.Metal, CYL)
		bit(rig, Vector3.new(d * 0.04, d * 0.12, d * 0.12), CFrame.new(side + Vector3.new(sx * d * 0.06, d * 0.08, -len * 0.18)), GOLD2, "body", NEON, CYL)
	end
end
-- mochilinha com cobertor enrolado em cima
local function pack(rig: Rig, w: number, at: Vector3, color: string?)
	local col = color or LEATHER
	bit(rig, Vector3.new(w, w * 0.5, w * 0.82), CFrame.new(at + Vector3.new(0, w * 0.25, 0)), col, "body", FAB)
	bit(rig, Vector3.new(w * 1.04, w * 0.3, w * 0.3), CFrame.new(at + Vector3.new(0, w * 0.5, w * 0.24)), col, "body", FAB, CYL)
	bit(rig, Vector3.new(w * 1.16, w * 0.34, w * 0.34), CFrame.new(at + Vector3.new(0, w * 0.62, -w * 0.22)), "#c8b88a", "body", FAB, CYL)
	bit(rig, Vector3.new(w * 0.6, w * 0.3, w * 0.06), CFrame.new(at + Vector3.new(0, w * 0.32, -w * 0.43)), mix(col, "#000000", 0.2), "body", FAB)
	bit(rig, Vector3.new(w * 0.04, w * 0.14, w * 0.14), CFrame.new(at + Vector3.new(0, w * 0.32, -w * 0.47)) * FWD, GOLD, "body", M.Metal, CYL)
end
-- capacete redondo com aba (cabeça)
local function helmet(h: Head, d: number, color: string, lift: number?)
	local top = h.c + Vector3.new(0, h.r * (lift or 0.62), h.r * 0.05)
	local cf = CFrame.new(top) * CFrame.Angles(0.12, 0, 0)
	hbit(h, Vector3.new(d * 0.08, d * 1.5, d * 1.5), cf * UP, mix(color, "#000000", 0.12), SM, CYL)
	hbit(h, Vector3.new(d, d, d), cf * CFrame.new(0, d * 0.12, 0), color, SM, BALL)
	hbit(h, Vector3.new(d * 0.1, d * 0.2, d * 0.2), cf * CFrame.new(0, d * 0.22, -d * 0.47) * FWD, GOLD, M.Metal, CYL)
end
-- quepe de marinheiro / bibico: faixa escura, tampo e botão
local function cap(h: Head, d: number, band_: string, top: string, tilt: number)
	local p = h.c + Vector3.new(0, h.r * 0.86, 0)
	local cf = CFrame.new(p) * CFrame.Angles(0.15, 0, tilt)
	hbit(h, Vector3.new(d * 0.28, d, d), cf * UP, band_, FAB, CYL)
	hbit(h, Vector3.new(d * 0.14, d * 1.18, d * 1.18), cf * CFrame.new(0, d * 0.18, 0) * UP, top, FAB, CYL)
	hbit(h, Vector3.new(d * 0.08, d * 0.22, d * 0.22), cf * CFrame.new(0, d * 0.02, -d * 0.5) * FWD, GOLD, M.Metal, CYL)
end

-- ---------- os bichos ----------
-- cão (s = escala); o = { ears = "flop"/"point", hk = cabeça maior }
local function dog(rig: Rig, m, s: number, o: { ears: string, hk: number?, mask: boolean? }): Head
	local f = m.fur
	local lt, dk = light(m.fur, m.fur2)
	local hk = o.hk or 1
	local hy = 0.4 * s
	legs(rig, hy, 0.2 * s, 0.19 * s, -0.33 * s, 0.36 * s, f, lt, 0.27 * s)
	capsule(rig, 0.62 * s, 0.52 * s, Vector3.new(0, 0.62, 0.03) * s, f)
	ball(rig, 0.46 * s, Vector3.new(0, 0.58, -0.36) * s, lt, "body")
	-- rabo curvado para cima com a pontinha clara
	local tb = CFrame.new(0, 0.74 * s, 0.52 * s)
	local t1 = Vector3.new(0, 0.74, 0.52) * s
	local t2 = Vector3.new(0, 0.98, 0.72) * s
	local t3 = Vector3.new(0, 1.2, 0.7) * s
	seg(rig, t1, t2, 0.13 * s, f, "tail", tb, 0, true, true)
	seg(rig, t2, t3, 0.12 * s, f, "tail", tb)
	ball(rig, 0.17 * s, t3, lt, "tail", tb)
	-- cabeça grande
	local neck = CFrame.new(0, 0.86 * s, -0.38 * s)
	local r = 0.43 * s * hk
	local h = head(rig, neck, Vector3.new(0, 0.3 * s * hk, -0.12 * s), r, f)
	local mz = h.c + Vector3.new(0, -0.32 * r, -0.8 * r)
	snout(h, 0.94 * r, mz, if o.mask then mix(dk, f, 0.45) else lt, 0.36 * r, true)
	eyes(h, 0.44, 0.3, 0.36 * r)
	blush(h, 0.66, -0.06, 0.26 * r)
	if o.ears == "flop" then
		flopEars(h, 0.6 * r, mix(f, "#000000", 0.28))
	else
		pointEars(h, 0.52, 0.78, 0.24, 0.72 * r, 0.7 * r, f, PINK)
	end
	collar(h, Vector3.new(0, -0.02, 0.02) * s, 0.5 * s, nil, 0.55)
	return h
end

local BUILD: { [string]: (Rig, any) -> () } = {}
BUILD.dog = function(rig, m)
	local id = m.id
	local h = dog(rig, m, 1, { ears = if id == "stubby" then "flop" else "point", mask = id == "chips" })
	if id == "stubby" then
		-- capacete da Primeira Guerra e a capinha de lã com as medalhas que costuraram para ele
		helmet(h, 0.5, OLIVE)
		vest(rig, 0.66, 0.5, Vector3.new(0, 0.62, 0.05), OLIVE, "#8a3a2a")
		for i, c in { GOLD, "#d8dce4", GOLD } do
			bit(rig, Vector3.new(0.04, 0.12, 0.12), CFrame.new(-0.34, 0.74, -0.14 + i * 0.1), c, "body", M.Metal, CYL)
		end
	elseif id == "laika" then
		-- arreio vermelho da missão com estrela dourada e capacete de vidro de cosmonauta
		vest(rig, 0.66, 0.46, Vector3.new(0, 0.62, 0.02), "#c8322b", "#f2f2ea")
		pack(rig, 0.34, Vector3.new(0, 0.9, 0.12), "#e8e4dc")
		local g = hball(h, h.r * 2.7, h.c + Vector3.new(0, 0.02, -0.02), "#cfe8ff", M.Glass)
		g.Transparency = 0.72
		g.CastShadow = false
		hbit(h, Vector3.new(0.1, h.r * 1.5, h.r * 1.5), CFrame.new(h.c + Vector3.new(0, -h.r * 1.1, 0.06)) * CFrame.Angles(-0.35, 0, 0) * UP, "#f2f0ea", SM, CYL)
	elseif id == "chips" then
		-- pastor-alemão do exército: sela escura nas costas, colete e mochila
		bit(rig, Vector3.new(0.5, 0.6, 0.6), CFrame.new(0, 0.66, 0.12) * FWD, m.fur2, "body", SM, CYL)
		vest(rig, 0.66, 0.42, Vector3.new(0, 0.62, 0.0), OLIVE)
		pack(rig, 0.36, Vector3.new(0, 0.9, 0.06))
	end
end
BUILD.pup = function(rig, m)
	local h = dog(rig, m, 0.62, { ears = "point", hk = 1.2 })
	-- lacinho vermelho no alto da cabeça (yorkshire) e mantinha azul da Força Aérea
	local top = h.c + Vector3.new(0, h.r * 0.95, 0.02)
	for _, sx in { -1, 1 } do
		hbit(h, Vector3.new(0.05, 0.13, 0.13), CFrame.new(top + Vector3.new(sx * 0.07, 0, 0)) * CFrame.Angles(0, math.rad(90), sx * 0.4), "#e8344a", SM, CYL)
	end
	hball(h, 0.07, top, "#ff6a7a")
	vest(rig, 0.41, 0.3, Vector3.new(0, 0.62 * 0.62, 0.02), "#4a6a9a", "#e9b949")
	rig.stride = 0.6
end
BUILD.cat = function(rig, m)
	local f = m.fur
	local lt = light(m.fur, m.fur2)
	local hy = 0.28
	legs(rig, hy, 0.13, 0.13, -0.23, 0.25, f, lt, 0.17)
	capsule(rig, 0.4, 0.4, Vector3.new(0, 0.44, 0.02), f)
	ball(rig, 0.32, Vector3.new(0, 0.42, -0.23), lt, "body")
	-- rabo em pé, em três pedaços, com a ponta curvada
	local tb = CFrame.new(0, 0.5, 0.4)
	local p1, p2, p3, p4 = Vector3.new(0, 0.5, 0.4), Vector3.new(0, 0.85, 0.52), Vector3.new(0, 1.1, 0.44), Vector3.new(0, 1.16, 0.3)
	seg(rig, p1, p2, 0.1, f, "tail", tb, 0, true, true)
	seg(rig, p2, p3, 0.09, f, "tail", tb, 0, false, true)
	seg(rig, p3, p4, 0.085, f, "tail", tb, 0, false, true)
	local neck = CFrame.new(0, 0.6, -0.26)
	local h = head(rig, neck, Vector3.new(0, 0.22, -0.08), 0.32, f)
	-- bochechas brancas, narizinho rosa e bigodes
	for _, sx in { -1, 1 } do
		hball(h, 0.17, h.c + Vector3.new(sx * 0.07, -0.12, -0.25), lt)
		for k = -1, 1, 2 do
			local a = h.c + Vector3.new(sx * 0.12, -0.11 + k * 0.025, -0.28)
			seg(rig, h.neck * a, h.neck * (a + Vector3.new(sx * 0.24, k * 0.04, 0.03)), 0.012, "#f4f4f4", "head", h.neck)
		end
	end
	hball(h, 0.11, h.c + Vector3.new(0, -0.18, -0.24), lt)
	hball(h, 0.075, h.c + Vector3.new(0, -0.06, -0.33), PINK)
	eyes(h, 0.44, 0.24, 0.13, "#8ad04a")
	blush(h, 0.7, -0.1, 0.08)
	pointEars(h, 0.55, 0.8, 0.18, 0.26, 0.24, f, PINK)
	collar(h, Vector3.new(0, -0.02, 0.0), 0.34, "#2a4a8a", 0.5)
	-- quepe de marinheiro do navio
	cap(h, 0.3, "#1f2f52", "#f4f4f0", 0.25)
	rig.stride = 0.55
end
BUILD.horse = function(rig, m)
	local f = m.fur
	local mane = "#3a2216"
	local hy = 0.95
	legs(rig, hy, 0.3, 0.3, -0.62, 0.66, f, m.fur2, 0.36, true)
	capsule(rig, 0.98, 1.1, Vector3.new(0, 1.36, 0.02), f)
	ball(rig, 0.82, Vector3.new(0, 1.3, -0.52), mix(f, "#ffffff", 0.12), "body")
	-- manta vermelha com bordas douradas e as caixas de munição que ela levava para os fuzileiros
	band(rig, 1.03, 0.78, Vector3.new(0, 1.37, 0.08), "#c0302a")
	for _, z in { -0.31, 0.47 } do
		band(rig, 1.06, 0.07, Vector3.new(0, 1.37, z), GOLD, M.Metal)
	end
	bit(rig, Vector3.new(0.6, 0.2, 0.56), CFrame.new(0, 1.9, 0.08), LEATHER, "body", FAB)
	bit(rig, Vector3.new(0.68, 0.18, 0.18), CFrame.new(0, 2.02, -0.16), LEATHER, "body", FAB, CYL)
	for _, sx in { -1, 1 } do
		bit(rig, Vector3.new(0.32, 0.52, 0.68), CFrame.new(sx * 0.64, 1.3, 0.08), OLIVE2, "body", M.Wood)
		bit(rig, Vector3.new(0.34, 0.08, 0.7), CFrame.new(sx * 0.64, 1.47, 0.08), GOLD, "body", M.Metal)
		bit(rig, Vector3.new(0.04, 0.16, 0.16), CFrame.new(sx * 0.81, 1.24, 0.08), GOLD2, "body", NEON, CYL)
	end
	-- rabo comprido
	local tb = CFrame.new(0, 1.62, 0.82)
	seg(rig, Vector3.new(0, 1.62, 0.82), Vector3.new(0, 1.25, 1.08), 0.26, mane, "tail", tb, 0, true, true)
	seg(rig, Vector3.new(0, 1.25, 1.08), Vector3.new(0, 0.85, 1.1), 0.28, mane, "tail", tb, 0, false, true)
	-- pescoço e cabeça (tudo gira junto)
	local neck = CFrame.new(0, 1.62, -0.7)
	local h: Head = { rig = rig, neck = neck, c = Vector3.new(0, 0.8, -0.38), r = 0.43 }
	seg(rig, neck * Vector3.new(0, -0.15, 0.08), neck * Vector3.new(0, 0.62, -0.3), 0.6, f, "head", neck)
	hball(h, h.r * 2, h.c, f)
	local tip = h.c + Vector3.new(0, -0.28, -0.5)
	seg(rig, neck * h.c, neck * tip, 0.52, f, "head", neck)
	hball(h, 0.58, tip, mix(f, "#f2d8c0", 0.45))
	for _, sx in { -1, 1 } do
		hball(h, 0.1, tip + Vector3.new(sx * 0.13, 0.06, -0.24), INK)
	end
	hball(h, 0.2, tip + Vector3.new(0, -0.2, -0.12), PINK)
	-- risca branca na testa
	for i = 0, 2 do
		hball(h, 0.15 - i * 0.02, surf(h, Vector3.new(0, 0.55 - i * 0.4, -1), 0.05) + Vector3.new(0, 0, -i * 0.04), m.fur2)
	end
	eyes(h, 0.6, 0.26, 0.2)
	blush(h, 0.78, -0.18, 0.12)
	pointEars(h, 0.42, 0.85, 0.2, 0.3, 0.2, f, PINK)
	-- crina escura descendo pelo pescoço e topete
	for i = 0, 5 do
		local a = Vector3.new(0, -0.05, 0.2):Lerp(Vector3.new(0, 0.85, -0.2), i / 5)
		hball(h, 0.26 - i * 0.01, a + Vector3.new(0, 0.06, 0.17), mane)
	end
	hball(h, 0.24, surf(h, Vector3.new(0, 1, -0.45), 0.04), mane)
	collar(h, Vector3.new(0, 0.1, 0.0), 0.68, nil, 0.3)
	rig.speed, rig.stride = 3.4, 0.45
end
BUILD.bear = function(rig, m)
	local f = mix(m.fur, "#a8703f", 0.25)
	local tan = "#d8a878"
	local hy = 0.55
	legs(rig, hy, 0.42, 0.38, -0.52, 0.58, f, m.fur2, 0.48)
	capsule(rig, 1.12, 0.8, Vector3.new(0, 1.02, 0.05), f)
	ball(rig, 0.82, Vector3.new(0, 0.9, -0.5), mix(f, tan, 0.55), "body")
	-- a caixa de munição de artilharia nas costas (Monte Cassino, 1944)
	bit(rig, Vector3.new(0.72, 0.42, 0.78), CFrame.new(0, 1.72, 0.28), "#9a6c40", "body", M.Wood)
	bit(rig, Vector3.new(0.74, 0.44, 0.1), CFrame.new(0, 1.72, 0.04), OLIVE2, "body", M.Wood)
	bit(rig, Vector3.new(0.74, 0.44, 0.1), CFrame.new(0, 1.72, 0.52), OLIVE2, "body", M.Wood)
	bit(rig, Vector3.new(0.05, 0.22, 0.22), CFrame.new(0.37, 1.72, 0.28), GOLD, "body", M.Metal, CYL)
	bit(rig, Vector3.new(0.05, 0.12, 0.12), CFrame.new(0.39, 1.72, 0.28), GOLD2, "body", NEON, CYL)
	band(rig, 1.16, 0.12, Vector3.new(0, 1.02, 0.28), LEATHER)
	ball(rig, 0.28, Vector3.new(0, 1.08, 0.98), mix(f, tan, 0.4), "tail", CFrame.new(0, 1.08, 0.9))
	local neck = CFrame.new(0, 1.35, -0.62)
	local h = head(rig, neck, Vector3.new(0, 0.32, -0.3), 0.6, f)
	snout(h, 0.56, h.c + Vector3.new(0, -0.22, -0.46), tan, 0.22, true)
	eyes(h, 0.38, 0.24, 0.2)
	blush(h, 0.62, -0.12, 0.15)
	roundEars(h, 0.38, f, tan)
	collar(h, Vector3.new(0, -0.08, 0.06), 0.84, nil, 0.45)
	-- bibico de soldado com distintivo dourado
	cap(h, 0.5, OLIVE2, OLIVE, -0.2)
	rig.speed, rig.stride = 2.2, 0.35
end
-- monta o mascote (pivô no chão, olhando para -Z)
function Pets.build(parent: Instance, id: string): Rig?
	local m = Data.MASCOT_BY_ID[id]
	if not m then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Mascote_" .. id
	B.root(model)
	local rig: Rig = { model = model, bits = {}, kind = m.kind, speed = 3, stride = 0.5 }
	if m.kind == "pup" then
		rig.speed = 2.4
	elseif m.kind == "cat" then
		rig.speed = 2.2
	end
	BUILD[m.kind](rig, m)
	model.Parent = parent
	return rig
end

-- põe cada peça no lugar: walk 0..1 (andando), t = tempo, look = virada da cabeça, jump = altura do pulo
function Pets.pose(rig: Rig, base: CFrame, t: number, walk: number, look: number, jump: number)
	local fq = 9 * (rig.stride > 0 and 0.5 / rig.stride or 1)
	local swing = math.sin(t * fq)
	local bob = math.abs(swing) * 0.05 * walk + jump
	local wag = math.sin(t * (walk > 0.5 and 10 or 16)) * (rig.kind == "cat" and 0.25 or 0.7)
	local nod = math.sin(t * fq * 2) * 0.05 * walk
	-- parado: inclina a cabeça de lado (jeitinho curioso) e mexe as orelhas
	local tilt = (1 - walk) * math.sin(t * 0.9) * 0.14
	local flap = math.sin(t * 7) * 0.08 + walk * swing * 0.12
	local headCF = CFrame.Angles(nod, look, tilt)
	for _, b in rig.bits do
		local cf
		if b.role == "leg" and b.hip then
			local a = math.sin(t * fq + b.ph) * 0.55 * walk + (jump > 0.05 and (b.ph == 0 and -0.6 or 0.6) or 0)
			cf = b.hip * CFrame.Angles(a, 0, 0) * b.hip:Inverse() * b.off
		elseif b.role == "tail" and b.hip then
			cf = b.hip * CFrame.Angles(0, wag, 0) * b.hip:Inverse() * b.off
		elseif b.role == "head" and b.hip then
			cf = b.hip * headCF * b.hip:Inverse() * b.off
		elseif b.role == "ear" and b.hip then
			local e = b.ear or b.hip
			cf = b.hip * headCF * b.hip:Inverse() * e * CFrame.Angles(flap, 0, 0) * e:Inverse() * b.off
		else
			cf = b.off
		end
		b.p.CFrame = base * CFrame.new(0, bob, 0) * cf
	end
end

-- ---------- o mascote passeando pela praça do QG ----------
-- vai e volta pela calçada da praça (em L, passando na frente da estátua); y = altura do piso da praça
local Y = 0.7
local PATH = { Vector3.new(98.5, Y, 69.8), Vector3.new(75, Y, 69.8), Vector3.new(69.8, Y, 75), Vector3.new(69.8, Y, 98.5), Vector3.new(69.8, Y, 75), Vector3.new(75, Y, 69.8) }
Pets.PATH = PATH
local cur: { id: string, rig: Rig?, i: number, f: number, wait: number, yaw: number, jumpT: number } = { id = "", i = 1, f = 0, wait = 0, yaw = 0, jumpT = -10 }
local holder: Instance? = nil

function Pets.update(root: Instance, s)
	holder = root
	local id = s.masc and s.masc.active or ""
	if id == cur.id then
		return
	end
	if cur.rig then
		cur.rig.model:Destroy()
		cur.rig = nil
	end
	cur.id = id
	if id ~= "" then
		cur.rig = Pets.build(root, id)
		if cur.rig then
			cur.rig.model:SetAttribute("Tap", "mascot")
			for _, b in cur.rig.bits do
				b.p:SetAttribute("Tap", "mascot")
			end
		end
	end
end
function Pets.current(): Rig?
	return cur.rig
end
function Pets.pos(): Vector3?
	local r = cur.rig
	return r and r.model.PrimaryPart and r.model.PrimaryPart.Position or nil
end

-- corações subindo e um pulinho de alegria
local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
function Pets.cheer(text: string?)
	local r = cur.rig
	if not r or not r.model.PrimaryPart then
		return
	end
	cur.jumpT = os.clock()
	for k = 0, 4 do
		local bb = Instance.new("BillboardGui")
		bb.Adornee = r.model.PrimaryPart
		bb.Size = UDim2.fromOffset(40, 40)
		bb.StudsOffsetWorldSpace = Vector3.new((k - 2) * 0.5, 2.5, 0)
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.ResetOnSpawn = false
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.TextScaled = true
		l.Text = k == 2 and (text or "❤️") or "❤️"
		l.Parent = bb
		bb.Parent = gui
		task.delay(k * 0.15, function()
			TweenService:Create(bb, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new((k - 2) * 1.1, 7 + k % 2, 0) }):Play()
			TweenService:Create(l, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
		end)
		task.delay(2 + k * 0.15, function()
			bb:Destroy()
		end)
	end
end

-- avança o passeio (também chamado pelo teste das fotos)
function Pets.step(dt: number)
	local r = cur.rig
	if not r or not holder or not r.model:IsDescendantOf(workspace) then
		return
	end
	local now = os.clock()
	local a, b = PATH[cur.i], PATH[cur.i % #PATH + 1]
	local dir = b - a
	local len = math.max(0.1, dir.Magnitude)
	local want = math.atan2(-dir.X, -dir.Z)
	local walk = 0
	local look = 0
	if cur.wait > 0 then
		-- parado no canto: vira devagar para o próximo trecho e olha em volta
		cur.wait -= dt
		local d = (want - cur.yaw + math.pi) % (2 * math.pi) - math.pi
		cur.yaw += d * math.min(1, dt * 3)
		look = math.sin(now * 1.3) * 0.6
	else
		walk = 1
		cur.f += dt * r.speed / len
		cur.yaw = want
		if cur.f >= 1 then
			cur.f = 0
			cur.i = cur.i % #PATH + 1
			cur.wait = 2.2
		end
	end
	local pos = a + dir * math.min(cur.f, 1)
	local jt = now - cur.jumpT
	local jump = jt < 1.2 and math.abs(math.sin(jt * math.pi * 2.5)) * 0.9 or 0
	if jump > 0 then
		walk = 0
	end
	local base = CFrame.new(pos) * CFrame.Angles(0, cur.yaw, 0)
	if r.model.PrimaryPart then
		r.model.PrimaryPart.CFrame = base
	end
	Pets.pose(r, base, now, walk, look, jump)
end
RunService.Heartbeat:Connect(function(dt: number?)
	Pets.step(math.min(dt or 1 / 60, 0.1))
end)

return Pets
