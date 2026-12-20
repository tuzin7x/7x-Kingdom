-- 7x Kingdom — a cidade viva: moradores cartoon (cabeção) andando nas calçadas e na praça do castelo, alguns
-- param para acenar para você; gente sentada nos bancos, crianças pulando na escadaria do castelo, lavradores
-- no campo e visitantes na estrada; pombas voando em bando em volta do castelo; fumaça em bolinhas saindo das
-- chaminés e do trem; holofotes nas torres de canto (o facho só aparece à noite); obra com operários martelando
-- e brilho nas bolhas de coleta.
-- Desempenho de celular: um único laço por quadro (BulkMoveTo), no máximo Life.MAX moradores, peças pequenas
-- sem sombra e sem consulta de toque; nada se mexe com a base escondida (mapa aberto). No modo leve (Anim.lite)
-- ficam só Life.LITE moradores, e pássaros e fumaça em bolinhas param.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local U = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Util"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Scene = require(script.Parent:WaitForChild("CityScene"))

local Life = {}
local M = Enum.Material
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
Life.MAX = 38 -- moradores no total (andando, sentados e parados)
Life.LITE = 14 -- quantos continuam no modo leve
Life.SMOKE_MAX = 12 -- chaminés com fumaça em bolinhas
local PUFFS = 4 -- bolinhas por chaminé
local HQ = Vector3.new(84, 0, 84) -- centro da praça do castelo
local AZ, AX = Scene.AVE_Z, Scene.AVE_X

local folder: Folder? = nil
local wFolder: Folder? = nil
local birdFolder: Folder? = nil
local smokeFolder: Folder? = nil

-- ===================== peças =====================
local function part(parent: Instance, size: Vector3, col: string, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = B.part(parent, size, CFrame.new(0, -400, 0), col, mat, shape)
	p.CastShadow = false
	p.CanQuery = false
	return p
end

-- ângulo de giro (Y) para olhar na direção (dx, dz); a frente dos bonecos é -Z
local function yawOf(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end
local function turn(a: number, b: number, k: number): number
	local d = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + d * k
end

-- ===================== moradores =====================
-- juntas: 0 = fixa, 1/2 = perna esq./dir., 3/4 = braço esq./dir., 5 = cabeça
type Piece = { p: BasePart, piv: CFrame, off: CFrame, j: number }
type Walker = {
	model: Model,
	pieces: { Piece },
	k: number,
	mode: string, -- "walk", "sit" ou "stand"
	pts: { Vector3 },
	cum: { number },
	total: number,
	i: number,
	s: number,
	speed: number,
	pos: Vector3,
	yaw: number,
	ph: number,
	stopT: number,
	nextStop: number,
	wave: boolean,
	seed: number,
	seat: CFrame?,
	keep: boolean,
}
local walkers: { Walker } = {}

local SHIRTS = { "#e8524a", "#3d8ee0", "#f2c94c", "#5cb847", "#c94cd9", "#ff8a3a", "#f4f1e8", "#2fb3a8", "#e86fa8" }
local PANTS = { "#3b4a6b", "#5a4632", "#2f2f35", "#6b6f78", "#8a6d4a" }
local SKINS = { "#f0c29c", "#d9a074", "#a8714a", "#7a4e30", "#f5d0b0" }
local HAIRS = { "#2a1e16", "#5a3a22", "#c98b3a", "#1a1a1a", "#e0c070", "#8a8a8a" }
local HATS = { "#5a4632", "#3b4a6b", "#2f2f35", "#7a2b22", "#4f5a3a" }

local function pick(list: { string }, r: () -> number): string
	return list[math.floor(r() * #list) + 1]
end

-- morador: pernas, tronco, braços, mão, cabeça com rosto (proporção de adulto) e chapéu/cabelo conforme o tipo
-- tipos: "cap" (boné), "hat" (chapéu), "woman" (vestido e coque), "kid", "leave" (soldado de folga), "farmer"
local function citizen(kind: string, r: () -> number): Walker
	local m = Instance.new("Model")
	m.Name = "Morador"
	local k = kind == "kid" and 0.72 or 1
	local w: Walker = {
		model = m, pieces = {}, k = k, mode = "walk", pts = {}, cum = {}, total = 1, i = 1, s = 0, speed = 2,
		pos = Vector3.zero, yaw = 0, ph = r() * 6, stopT = 0, nextStop = 4 + r() * 14, wave = false, seed = r() * 10,
		seat = nil, keep = false,
	}
	local function add(size: Vector3, piv: CFrame, off: CFrame, col: string, j: number, mat: Enum.Material?, shape: Enum.PartType?)
		local p = part(m, size * k, col, mat or M.SmoothPlastic, shape)
		table.insert(w.pieces, { p = p, piv = piv, off = off, j = j })
	end
	local skin = pick(SKINS, r)
	local shirt = pick(SHIRTS, r)
	local pants = pick(PANTS, r)
	if kind == "leave" then
		shirt, pants = "#5e7a3a", "#4a5f2e"
	elseif kind == "farmer" then
		shirt, pants = pick({ "#d9534a", "#e8d9b0", "#6aa0d8" }, r), "#3d5a8a"
	end
	local hip, sh, neck = 0.62 * k, 1.3 * k, 1.42 * k
	local I = CFrame.identity
	for j, sx in { -1, 1 } do
		add(Vector3.new(0.3, 0.64, 0.32), CFrame.new(sx * 0.17 * k, hip, 0), CFrame.new(0, -0.31 * k, 0), pants, j, M.Fabric)
	end
	add(Vector3.new(0.66, 0.8, 0.42), I, CFrame.new(0, 0.99 * k, 0), shirt, 0, M.Fabric)
	if kind == "woman" then
		-- saia do vestido por cima do quadril
		add(Vector3.new(0.92, 0.46, 0.64), I, CFrame.new(0, 0.66 * k, 0), shirt, 0, M.Fabric)
	elseif kind == "farmer" then
		-- macacão: peitilho na frente
		add(Vector3.new(0.5, 0.42, 0.06), I, CFrame.new(0, 1.12 * k, -0.27 * k), pants, 0, M.Fabric)
	end
	for j, sx in { -1, 1 } do
		add(Vector3.new(0.2, 0.62, 0.22), CFrame.new(sx * 0.44 * k, sh, 0), CFrame.new(0, -0.28 * k, 0), shirt, j + 2, M.Fabric)
	end
	-- mão direita (a que acena)
	add(Vector3.new(0.2, 0.2, 0.2), CFrame.new(0.44 * k, sh, 0), CFrame.new(0, -0.64 * k, 0), skin, 4, M.SmoothPlastic, BALL)
	local hp = CFrame.new(0, neck, 0)
	-- cabeça em proporção de adulto (criança um pouco maior): as peças da cabeça usam a escala HK
	local HK = kind == "kid" and 0.72 or 0.54
	local function H(size: Vector3, off: CFrame, col: string, mat: Enum.Material?, shape: Enum.PartType?)
		add(size * HK, hp, (off - off.Position) + off.Position * HK, col, 5, mat, shape)
	end
	H(Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 0.06 * k, 0), skin, M.SmoothPlastic) -- pescoço
	H(Vector3.new(0.94, 0.94, 0.94), CFrame.new(0, 0.46 * k, 0), skin, M.SmoothPlastic, BALL)
	-- rosto: olhos, sobrancelhas e nariz (frente para -Z)
	for _, sx in { -1, 1 } do
		H(Vector3.new(0.12, 0.13, 0.08), CFrame.new(sx * 0.17 * k, 0.5 * k, -0.43 * k), "#1d1a18", M.SmoothPlastic, BALL)
		H(Vector3.new(0.2, 0.05, 0.06), CFrame.new(sx * 0.17 * k, 0.63 * k, -0.43 * k), "#3a2c20", M.SmoothPlastic)
	end
	H(Vector3.new(0.14, 0.2, 0.14), CFrame.new(0, 0.38 * k, -0.46 * k), skin, M.SmoothPlastic)
	H(Vector3.new(0.5, 0.36, 0.56), CFrame.new(0, 0.22 * k, -0.08 * k), skin, M.SmoothPlastic) -- queixo
	local hat = pick(HATS, r)
	if kind == "hat" then
		H(Vector3.new(0.5, 0.74, 0.74), CFrame.new(0, 0.98 * k, 0) * CFrame.Angles(0, 0, math.pi / 2), hat, M.Fabric, CYL)
		H(Vector3.new(0.07, 1.3, 1.3), CFrame.new(0, 0.76 * k, 0) * CFrame.Angles(0, 0, math.pi / 2), hat, M.Fabric, CYL)
	elseif kind == "woman" then
		local hair = pick(HAIRS, r)
		H(Vector3.new(1.0, 0.72, 1.0), CFrame.new(0, 0.66 * k, 0.07 * k), hair, M.SmoothPlastic, BALL)
		H(Vector3.new(0.46, 0.46, 0.46), CFrame.new(0, 0.8 * k, 0.5 * k), hair, M.SmoothPlastic, BALL)
	elseif kind == "leave" then
		H(Vector3.new(0.5, 0.24, 0.92), CFrame.new(0, 0.88 * k, 0), "#4a5f2e", M.Fabric)
	elseif kind == "farmer" then
		H(Vector3.new(0.07, 1.7, 1.7), CFrame.new(0, 0.74 * k, 0) * CFrame.Angles(0, 0, math.pi / 2), "#e8c96a", M.Fabric, CYL)
		H(Vector3.new(0.4, 0.8, 0.8), CFrame.new(0, 0.92 * k, 0) * CFrame.Angles(0, 0, math.pi / 2), "#e0bb55", M.Fabric, CYL)
	else
		-- boné de pala (as crianças usam cores vivas)
		local cap = kind == "kid" and pick({ "#e8524a", "#3d8ee0", "#f2c94c", "#5cb847" }, r) or hat
		H(Vector3.new(0.98, 0.5, 0.98), CFrame.new(0, 0.76 * k, 0.03 * k), cap, M.Fabric, BALL)
		H(Vector3.new(0.6, 0.08, 0.36), CFrame.new(0, 0.64 * k, -0.5 * k), cap, M.Fabric)
	end
	return w
end

-- percurso fechado: comprimentos acumulados
local function setRoute(w: Walker, pts: { Vector3 }, start: number)
	w.pts = pts
	w.cum = { 0 }
	local tot = 0
	for i = 1, #pts do
		tot += (pts[i % #pts + 1] - pts[i]).Magnitude
		w.cum[i + 1] = tot
	end
	w.total = math.max(tot, 0.1)
	w.s = start % w.total
	w.i = 1
end

-- vai e volta: a, ..., b, ..., a (fecha o circuito sem repetir as pontas)
local function pingpong(pts: { Vector3 }): { Vector3 }
	local out = table.clone(pts)
	for i = #pts - 1, 2, -1 do
		table.insert(out, pts[i])
	end
	return out
end

-- calçada reta no eixo "x" (z = c) ou "z" (x = c) de a até b; desvia de postes e bancos pelo lado "side"
-- obst = { { posição ao longo, meia largura, afastamento } }
function Life.lane(axis: string, c: number, a: number, b: number, y: number, obst: { { number } }, side: number): { Vector3 }
	local function P(u: number, off: number): Vector3
		return if axis == "x" then Vector3.new(u, y, c + off) else Vector3.new(c + off, y, u)
	end
	local dir = b >= a and 1 or -1
	local list = {}
	for _, o in obst do
		if (o[1] - a) * dir > o[2] + 1 and (b - o[1]) * dir > o[2] + 1 then
			table.insert(list, o)
		end
	end
	table.sort(list, function(p, q)
		return (p[1] - q[1]) * dir < 0
	end)
	local pts = { P(a, 0) }
	for _, o in list do
		table.insert(pts, P(o[1] - dir * (o[2] + 0.9), 0))
		table.insert(pts, P(o[1] - dir * o[2], side * o[3]))
		table.insert(pts, P(o[1] + dir * o[2], side * o[3]))
		table.insert(pts, P(o[1] + dir * (o[2] + 0.9), 0))
	end
	table.insert(pts, P(b, 0))
	return pingpong(pts)
end

-- posição e direção numa distância s do percurso
local function sample(w: Walker): (Vector3, Vector3)
	local cum, pts = w.cum, w.pts
	local n = #pts
	if w.s < cum[w.i] then
		w.i = 1
	end
	while w.i < n and w.s >= cum[w.i + 1] do
		w.i += 1
	end
	local a, b = pts[w.i], pts[w.i % n + 1]
	local len = cum[w.i + 1] - cum[w.i]
	local f = len > 0.001 and (w.s - cum[w.i]) / len or 0
	return a:Lerp(b, math.clamp(f, 0, 1)), b - a
end

-- ===================== quadro a quadro =====================
local bulkParts: { BasePart } = {}
local bulkCFs: { CFrame } = {}
local canBulk = (workspace :: any).BulkMoveTo ~= nil
local function push(p: BasePart, cf: CFrame)
	table.insert(bulkParts, p)
	table.insert(bulkCFs, cf)
end
local function flush()
	if #bulkParts == 0 then
		return
	end
	if canBulk then
		workspace:BulkMoveTo(bulkParts, bulkCFs, Enum.BulkMoveMode.FireCFrameChanged)
	else
		for i, p in bulkParts do
			p.CFrame = bulkCFs[i]
		end
	end
	table.clear(bulkParts)
	table.clear(bulkCFs)
end

local function pose(w: Walker, base: CFrame, rL: CFrame, rR: CFrame, aL: CFrame, aR: CFrame, hd: CFrame)
	for _, pc in w.pieces do
		local j = pc.j
		local cf
		if j == 0 then
			cf = base * pc.off
		elseif j == 1 then
			cf = base * pc.piv * rL * pc.off
		elseif j == 2 then
			cf = base * pc.piv * rR * pc.off
		elseif j == 3 then
			cf = base * pc.piv * aL * pc.off
		elseif j == 4 then
			cf = base * pc.piv * aR * pc.off
		else
			cf = base * pc.piv * hd * pc.off
		end
		push(pc.p, cf)
	end
end

local T = 0
local camPos = Vector3.zero
local function waveArm(w: Walker): CFrame
	return CFrame.Angles(0, 0, 2.5 + math.sin(T * 10 + w.seed) * 0.4)
end

local function stepWalker(w: Walker, dt: number, r: () -> number)
	local k = w.k
	if w.mode == "sit" then
		-- sentado no banco: pernas para a frente, acena de vez em quando
		local cyc = (T + w.seed * 3) % 9
		local waving = cyc < 2.2
		local base = (w.seat :: CFrame) * CFrame.new(0, 1.52 - 0.62 * k, 0.08)
		local legs = CFrame.Angles(1.45, 0, 0)
		local rest = CFrame.Angles(0.55, 0, 0)
		pose(w, base, legs, legs, rest, waving and waveArm(w) or rest, CFrame.Angles(0, math.sin(T * 0.8 + w.seed) * 0.5, 0))
		return
	end
	if w.mode == "stand" then
		-- criança parada: vira para você, pula e acena; depois olha em volta
		local cyc = (T + w.seed * 2) % 5
		local waving = cyc < 3
		local tgt = yawOf(camPos.X - w.pos.X, camPos.Z - w.pos.Z)
		w.yaw = turn(w.yaw, waving and tgt or tgt + math.sin(T * 0.7 + w.seed) * 0.9, math.min(1, dt * 4))
		local hop = waving and math.abs(math.sin(T * 7 + w.seed)) * 0.38 or 0
		local base = CFrame.new(w.pos.X, w.pos.Y + hop, w.pos.Z) * CFrame.Angles(0, w.yaw, 0)
		local leg = CFrame.Angles(hop * 0.6, 0, 0)
		local armL = waving and CFrame.Angles(0, 0, -0.5 - math.abs(math.sin(T * 7 + w.seed)) * 0.6) or CFrame.Angles(0.1, 0, 0)
		pose(w, base, leg, leg, armL, waving and waveArm(w) or CFrame.Angles(0.1, 0, 0), CFrame.Angles(0, math.sin(T * 1.6 + w.seed) * 0.3, 0))
		return
	end
	-- andando no percurso; às vezes para (e acena para a câmera)
	local walking = w.stopT <= 0
	if walking then
		w.s = (w.s + w.speed * dt) % w.total
		w.ph += dt * w.speed * 3.3 / k
		w.nextStop -= dt
		if w.nextStop <= 0 then
			w.stopT = 2 + r() * 2.5
			w.wave = r() < 0.65
			w.nextStop = 8 + r() * 16
		end
	else
		w.stopT -= dt
	end
	local pos, dir = sample(w)
	w.pos = pos
	local tgt
	if not walking and w.wave then
		tgt = yawOf(camPos.X - pos.X, camPos.Z - pos.Z)
	elseif dir.Magnitude > 0.01 then
		tgt = yawOf(dir.X, dir.Z)
	else
		tgt = w.yaw
	end
	w.yaw = turn(w.yaw, tgt, math.min(1, dt * 9))
	if (pos - camPos).Magnitude > 330 then
		return -- longe da câmera: anda, mas não redesenha
	end
	local sw = walking and math.sin(w.ph) * 0.6 or 0
	local bob = walking and math.abs(math.sin(w.ph)) * 0.09 * k or 0
	if not walking and w.wave and k < 1 then
		bob = math.abs(math.sin(T * 7 + w.seed)) * 0.3
	end
	local base = CFrame.new(pos.X, pos.Y + bob, pos.Z) * CFrame.Angles(0, w.yaw, 0)
	local look = walking and math.sin(T * 0.7 + w.seed) * 0.15 or (w.wave and 0 or math.sin(T * 1.4 + w.seed) * 0.6)
	pose(w, base, CFrame.Angles(sw, 0, 0), CFrame.Angles(-sw, 0, 0), CFrame.Angles(-sw * 0.8, 0, 0), (not walking and w.wave) and waveArm(w) or CFrame.Angles(sw * 0.8, 0, 0), CFrame.Angles(0, look, 0))
end

-- ===================== pombas em volta do castelo =====================
type Bird = { parts: { Piece }, i: number }
local birds: { Bird } = {}
local function buildBirds(parent: Instance)
	for i = 1, 8 do
		local m = Instance.new("Model")
		m.Name = "Pomba"
		local bd: Bird = { parts = {}, i = i }
		local function add(size: Vector3, piv: CFrame, off: CFrame, col: string, j: number, shape: Enum.PartType?)
			table.insert(bd.parts, { p = part(m, size, col, M.SmoothPlastic, shape), piv = piv, off = off, j = j })
		end
		local col = i % 3 == 0 and "#d9dde3" or "#f7f5ee"
		add(Vector3.new(0.6, 0.52, 1.1), CFrame.identity, CFrame.identity, col, 0, BALL)
		add(Vector3.new(0.44, 0.44, 0.44), CFrame.identity, CFrame.new(0, 0.18, -0.5), col, 0, BALL)
		add(Vector3.new(0.12, 0.1, 0.22), CFrame.identity, CFrame.new(0, 0.14, -0.78), "#f2a03a", 0)
		for j, sx in { -1, 1 } do
			add(Vector3.new(1.3, 0.08, 0.62), CFrame.new(sx * 0.22, 0.08, 0), CFrame.new(sx * 0.66, 0, 0), col, j)
		end
		m.Parent = parent
		table.insert(birds, bd)
	end
end
local function stepBirds()
	for _, bd in birds do
		local i = bd.i
		local a = T * 0.3 + i * 0.2
		local rad = 30 + (i % 3) * 2.6
		local h = 40 + (i % 2) * 1.8 + math.sin(T * 0.9 + i) * 1.3
		local pos = HQ + Vector3.new(math.cos(a) * rad, h, math.sin(a) * rad)
		local yaw = yawOf(-math.sin(a), math.cos(a))
		local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, 0.22)
		local glide = 0.55 + 0.45 * math.sin(T * 0.7 + i * 1.3)
		local f = math.sin(T * 11 + i * 1.7) * 0.7 * glide
		local rl, rr = CFrame.Angles(0, 0, -f), CFrame.Angles(0, 0, f)
		for _, pc in bd.parts do
			if pc.j == 0 then
				push(pc.p, base * pc.off)
			else
				push(pc.p, base * pc.piv * (pc.j == 1 and rl or rr) * pc.off)
			end
		end
	end
end

-- ===================== fumaça em bolinhas =====================
type Src = { smoke: Instance, part: BasePart, puffs: { BasePart }, org: { Vector3 }, last: { number }, sc: number, ph: number }
local sources: { Src } = {}
local RATE = 1 / 2.8 -- cada bolinha vive 2,8 s

-- topo de uma peça em qualquer giro (chaminé em cilindro deitado no eixo X, por exemplo)
local function topOf(p: BasePart): Vector3
	local cf, s = p.CFrame, p.Size
	local hy = math.abs(cf.RightVector.Y) * s.X / 2 + math.abs(cf.UpVector.Y) * s.Y / 2 + math.abs(cf.LookVector.Y) * s.Z / 2
	return cf.Position + Vector3.new(0, hy, 0)
end

local function addSmoke(sm: Instance)
	local sf = smokeFolder
	if not sf or #sources >= Life.SMOKE_MAX then
		return
	end
	local p = sm.Parent
	if not p or not p:IsA("BasePart") then
		return
	end
	local bp = p :: BasePart
	local smk = sm :: Smoke
	local size: number = (smk :: any).Size or 2
	if size >= 5 then
		return -- poeira da obra e fumaça de incêndio (grandes): fica só a fumaça do Roblox
	end
	for _, s in sources do
		if s.smoke == sm then
			return
		end
	end
	local c: Color3 = (smk :: any).Color or Color3.new(1, 1, 1)
	local dark = (c.R + c.G + c.B) / 3 < 0.5
	local sc = math.clamp(size / 2.2, 0.55, 1.4)
	local src: Src = { smoke = sm, part = bp, puffs = {}, org = {}, last = {}, sc = sc, ph = (#sources * 0.37) % 1 }
	local top = topOf(bp)
	for k = 1, PUFFS do
		local pf = part(sf, Vector3.new(1, 1, 1), dark and (k % 2 == 0 and "#8f9298" or "#a3a6ab") or (k % 2 == 0 and "#ecece6" or "#fbfbf7"), M.SmoothPlastic, BALL)
		pf.Name = "Fumaca"
		table.insert(src.puffs, pf)
		src.org[k] = top
		src.last[k] = 0
	end
	table.insert(sources, src)
end

local function stepSmoke()
	for si = #sources, 1, -1 do
		local src = sources[si]
		if src.part.Parent == nil or src.smoke.Parent == nil then
			for _, pf in src.puffs do
				pf:Destroy()
			end
			table.remove(sources, si)
			continue
		end
		local top: Vector3? = nil
		local sc = src.sc
		for k, pf in src.puffs do
			local u = (T * RATE + (k - 1) / PUFFS + src.ph) % 1
			if u < src.last[k] then
				top = top or topOf(src.part)
				src.org[k] = top :: Vector3
			end
			src.last[k] = u
			local o = src.org[k]
			local d = (0.7 + 2.1 * u) * sc
			pf.Size = Vector3.new(d, d, d)
			pf.Transparency = u < 0.45 and 0.06 or 0.06 + (u - 0.45) / 0.55 * 0.94
			push(pf, CFrame.new(o.X + u * 2.4 * sc + math.sin(u * 5 + k) * 0.3, o.Y + 0.4 + u * 6.5 * sc, o.Z + math.cos(u * 4 + k) * 0.3))
		end
	end
end

-- ===================== holofotes nas torres de canto =====================
local function searchlight(parent: Instance, x: number, y: number, z: number, ph: number)
	B.cyl(parent, 2.6, 0.5, x, y, z, "#3a3f45", M.Metal)
	B.cyl(parent, 2.7, 0.14, x, y + 0.5, z, "#e9b949", M.Metal).CastShadow = false
	B.cyl(parent, 0.7, 0.9, x, y + 0.6, z, "#3a3f45", M.Metal).CastShadow = false
	local piv = CFrame.new(x, y + 2.1, z)
	local function yaw(t: number): number
		return ph + math.sin(t * 0.22 + ph) * 1.5
	end
	local function tilt(t: number): number
		return math.rad(50) + math.sin(t * 0.37 + ph * 2) * math.rad(12)
	end
	-- garfo dourado (só gira no eixo vertical)
	local yoke: { { p: BasePart, off: CFrame } } = {}
	for _, o in { { -1.05, -0.35, 0.24, 1.5, 0.5 }, { 1.05, -0.35, 0.24, 1.5, 0.5 }, { 0, -1.05, 2.34, 0.24, 0.7 } } do
		local p = B.part(parent, Vector3.new(o[3], o[4], o[5]), piv, "#e9b949", M.Metal)
		p.CastShadow = false
		table.insert(yoke, { p = p, off = CFrame.new(o[1], o[2], 0) })
	end
	for _, yk in yoke do
		local off = yk.off
		Anim.add(yk.p, function(t: number)
			return piv * CFrame.Angles(0, yaw(t), 0) * off
		end)
	end
	-- tambor, aro, lente e facho (giram e inclinam)
	local aimed: { { p: BasePart, off: CFrame } } = {}
	local function aim(p: BasePart, off: CFrame)
		p.CastShadow = false
		table.insert(aimed, { p = p, off = off })
	end
	local Y90 = CFrame.Angles(0, math.pi / 2, 0)
	aim(B.part(parent, Vector3.new(1.9, 1.7, 1.7), piv, "#4f5a3a", M.Metal, CYL), Y90)
	aim(B.part(parent, Vector3.new(0.22, 1.95, 1.95), piv, "#e9b949", M.Metal, CYL), CFrame.new(0, 0, -0.98) * Y90)
	aim(B.part(parent, Vector3.new(0.1, 1.5, 1.5), piv, "#fff6c8", M.Neon, CYL), CFrame.new(0, 0, -1.1) * Y90)
	local beam = B.part(parent, Vector3.new(80, 3.4, 3.4), piv, "#fff3c4", M.Neon, CYL)
	B.nightOnly(beam, 0.82)
	aim(beam, CFrame.new(0, 0, -41) * Y90)
	for _, a in aimed do
		local off = a.off
		Anim.add(a.p, function(t: number)
			return piv * CFrame.Angles(0, yaw(t), 0) * CFrame.Angles(tilt(t), 0, 0) * off
		end)
	end
end

-- ===================== montagem =====================
local function lanes()
	local sZ, nZ = AZ - 4.5, AZ + 4.5 -- calçadas sul e norte da avenida leste-oeste
	local wX, eX = AX - 4.5, AX + 4.5 -- calçadas oeste e leste da avenida norte-sul
	local south, north, east = {}, {}, {}
	for x = 8, 168, 24 do
		if math.abs(x - AX) > 8 then
			table.insert(south, { x, 0.5, 1.0 })
		end
	end
	for z = 10, 170, 24 do
		if math.abs(z - AZ) > 8 then
			table.insert(east, { z, 0.5, 1.0 })
		end
	end
	for _, x in { 20, 44, 140, 164 } do
		table.insert(south, { x, 1.5, 1.35 })
	end
	for _, x in { 20, 44, 128, 152 } do
		table.insert(north, { x, 1.5, 1.35 })
	end
	for _, z in { 22, 93, 124, 160 } do
		table.insert(east, { z, 1.5, 1.35 })
	end
	local y = 0.7
	local hq = HQ
	return {
		-- { pontos, quantos, tipos }
		{ Life.lane("x", sZ, 6, 92, y, south, -1), 4 },
		{ Life.lane("x", sZ, 107, 172, y, south, -1), 3 },
		{ Life.lane("x", nZ, 107, 172, y, north, 1), 3 },
		{ Life.lane("x", nZ, 6, 64, y, north, 1), 2 },
		{ Life.lane("z", wX, 6, 56, y, {}, -1), 2 },
		{ Life.lane("z", eX, 6, 56, y, east, 1), 2 },
		{ Life.lane("z", eX, 72, 171, y, east, 1), 3 },
		{ Life.lane("z", wX, 104, 171, y, {}, -1), 2 },
		-- da calçada pela faixa de pedestres até a volta da praça (para perto da estátua nas duas pontas)
		{
			pingpong({
				Vector3.new(84, y, sZ), Vector3.new(84, y, hq.Z - 15), Vector3.new(hq.X + 14.5, y, hq.Z - 15),
				Vector3.new(hq.X + 14.5, y, hq.Z + 15), Vector3.new(hq.X - 15, y, hq.Z + 15), Vector3.new(hq.X - 15, y, hq.Z - 7),
			}),
			4,
		},
		-- visitantes na estrada fora do portão
		{ Life.lane("x", AZ + 4.4, 190, 300, 0.35, {}, 1), 2, "out" },
		-- lavradores nas plantações a oeste
		{ Life.lane("z", -36, 40, 100, 0.3, {}, 1), 1, "farm" },
		{ Life.lane("z", -46, 96, 150, 0.3, {}, 1), 1, "farm" },
		{ Life.lane("z", -66, 20, 84, 0.3, {}, 1), 1, "farm" },
	}
end

local CITY_KINDS = { "cap", "hat", "woman", "woman", "kid", "leave", "cap", "hat" }

function Life.init(root: Instance)
	if folder then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "CidadeViva"
	folder = f
	local wf = Instance.new("Folder")
	wf.Name = "Moradores"
	wf.Parent = f
	wFolder = wf
	local bf = Instance.new("Folder")
	bf.Name = "Pombas"
	bf.Parent = f
	birdFolder = bf
	local sf = Instance.new("Folder")
	sf.Name = "Fumaca"
	sf.Parent = f
	smokeFolder = sf
	local r = U.rng(4242)
	local n = 0
	local function new(kind: string): Walker?
		if n >= Life.MAX then
			return nil
		end
		n += 1
		local w = citizen(kind, r)
		w.keep = n % 3 == 1
		w.model.Parent = wf
		table.insert(walkers, w)
		return w
	end
	for _, ln in lanes() do
		local pts, count, tag = ln[1] :: { Vector3 }, ln[2] :: number, ln[3] :: string?
		for c = 1, count do
			local kind = tag == "farm" and "farmer" or CITY_KINDS[math.floor(r() * #CITY_KINDS) + 1]
			local w = new(kind)
			if w then
				local tmp: Walker = w
				setRoute(tmp, pts, 0)
				tmp.s = (c - 1) / count * tmp.total + r() * 6
				tmp.speed = (kind == "kid" and 2.5 or kind == "farmer" and 1.2 or 1.7 + r() * 0.6) * (tag == "out" and 1.1 or 1)
			end
		end
	end
	-- gente sentada nos bancos (olhando para a avenida)
	for _, b in { { 44, AZ - 4.5, math.pi }, { 140, AZ - 4.5, math.pi }, { 128, AZ + 4.5, 0 }, { 20, AZ + 4.5, 0 }, { AX + 4.5, 124, math.pi / 2 } } do
		local w = new(CITY_KINDS[math.floor(r() * 4) + 1])
		if w then
			w.mode = "sit"
			w.seat = CFrame.new(b[1], 0.3, b[2]) * CFrame.Angles(0, b[3], 0)
			w.keep = w.keep or b[1] == 128
		end
	end
	-- crianças na escadaria do castelo, viradas para você
	for _, p in { { -5.2, 13.4 }, { 5.0, 13.6 }, { 6.8, 13.2 } } do
		local w = new("kid")
		if w then
			w.mode = "stand"
			w.pos = Vector3.new(HQ.X + p[1], 0.72, HQ.Z + p[2])
			w.keep = true
		end
	end
	-- modo leve: no máximo LITE moradores continuam (as crianças da escadaria e o banco da frente primeiro)
	local kept = 0
	for i = #walkers, 1, -1 do
		local w = walkers[i]
		if w.keep then
			kept += 1
			if kept > Life.LITE then
				w.keep = false
			end
		end
	end
	buildBirds(bf)
	-- holofotes nas quatro torres de canto (do lado da tangente, longe da sirene e da torrinha)
	searchlight(f, 180 + 3.3, 14.2, -4 + 3.3, 2.3)
	searchlight(f, -4 + 3.3, 14.2, 180 + 3.3, -0.8)
	searchlight(f, 180 - 3.3, 14.2, 180 + 3.3, 0.9)
	searchlight(f, -4 - 3.3, 14.2, -4 + 3.3, 3.9)
	f.Parent = root
	-- fumaça em bolinhas: chaminés que já existem e as que surgirem quando um prédio for (re)construído
	for _, d in root:GetDescendants() do
		if d:IsA("Smoke") then
			addSmoke(d)
		end
	end
	root.DescendantAdded:Connect(function(d: Instance)
		if d.ClassName == "Smoke" then
			addSmoke(d)
		end
	end)
end

-- modo leve: some com os extras (moradores além dos LITE, pássaros e fumaça em bolinhas)
local liteNow: boolean? = nil
local function applyLite(on: boolean)
	liteNow = on
	local wf = wFolder
	for _, w in walkers do
		w.model.Parent = if on and not w.keep then nil else wf
	end
	if birdFolder then
		birdFolder.Parent = if on then nil else folder
	end
	if smokeFolder then
		smokeFolder.Parent = if on then nil else folder
	end
end

local frame = 0
local acc = 0
local visible = true
local rnd = U.rng(77)
RunService.Heartbeat:Connect(function(step: number)
	local f = folder
	if not f or not Anim.enabled then
		return
	end
	frame += 1
	local dt = math.min(step or 1 / 60, 0.1)
	if Anim.lite and frame % 2 == 1 then
		acc += dt
		return
	end
	dt = math.min(dt + acc, 0.2)
	acc = 0
	if frame % 30 == 0 or frame <= 2 then
		visible = f:IsDescendantOf(workspace)
	end
	if not visible then
		return
	end
	T += dt
	if liteNow ~= Anim.lite then
		applyLite(Anim.lite)
	end
	local cam = workspace.CurrentCamera
	camPos = cam and cam.CFrame.Position or HQ
	for _, w in walkers do
		if not Anim.lite or w.keep then
			stepWalker(w, dt, rnd)
		end
	end
	if not Anim.lite then
		stepBirds()
		stepSmoke()
	end
	flush()
end)

-- ===================== obra (prédio melhorando) =====================
-- operários de capacete martelando, um carregando tábua, pilha de tijolos, cavaletes e luz de aviso piscando.
-- Chamado por City dentro do modelo do terreno (com B.lift do platô já ligado); some junto com a obra.
local function builder(m: Instance, x: number, z: number, dir: number, vest: string, ph: number)
	-- frente para +X (dir = 1) ou -X (dir = -1)
	local base = CFrame.new(x, 0.2, z) * CFrame.Angles(0, dir == 1 and -math.pi / 2 or math.pi / 2, 0)
	local function P(size: Vector3, off: CFrame, col: string, mat: Enum.Material?, shape: Enum.PartType?): Part
		local p = B.part(m, size, base * off, col, mat or M.SmoothPlastic, shape)
		p.CastShadow = false
		p.CanQuery = false
		return p
	end
	P(Vector3.new(0.62, 0.64, 0.34), CFrame.new(0, 0.32, 0), "#2f4f7a", M.Fabric)
	P(Vector3.new(0.78, 0.8, 0.5), CFrame.new(0, 0.99, 0), "#3d6fb5", M.Fabric)
	P(Vector3.new(0.82, 0.42, 0.54), CFrame.new(0, 1.12, 0), vest, M.Fabric)
	P(Vector3.new(0.22, 0.62, 0.26), CFrame.new(-0.5, 1.02, 0), "#3d6fb5", M.Fabric)
	P(Vector3.new(0.94, 0.94, 0.94), CFrame.new(0, 1.88, 0), "#f0c29c", M.SmoothPlastic, BALL)
	P(Vector3.new(1.0, 0.56, 1.0), CFrame.new(0, 2.16, 0), "#f2c94c", M.SmoothPlastic, BALL)
	P(Vector3.new(0.07, 1.16, 1.16), CFrame.new(0, 2.04, -0.06) * CFrame.Angles(0, 0, math.pi / 2), "#f2c94c", M.SmoothPlastic, CYL)
	-- braço direito com martelo (gira no ombro)
	-- (as peças nascem com B.lift; o pivô vai sem, porque Anim.rock soma a altura do platô sozinho)
	local sh = CFrame.new(0.5, 1.3, 0)
	local armOff = sh * CFrame.Angles(0.9, 0, 0)
	local arm = P(Vector3.new(0.22, 0.62, 0.26), armOff * CFrame.new(0, -0.3, 0), "#3d6fb5", M.Fabric)
	local handle = P(Vector3.new(0.12, 0.12, 0.8), armOff * CFrame.new(0, -0.6, -0.3), "#8a5a2a", M.Wood)
	local head = P(Vector3.new(0.4, 0.24, 0.24), armOff * CFrame.new(0, -0.6, -0.68), "#4a4e55", M.Metal)
	local pivot = CFrame.new((base * sh).Position)
	for _, p in { arm, handle, head } do
		Anim.rock(p, pivot, 0.6, 7, ph)
	end
	-- cavalete com tábua na frente e faísca no golpe
	local fx = base * CFrame.new(0, 0, -1.2)
	P(Vector3.new(1.4, 0.7, 0.5), CFrame.new(0, 0.35, -1.25), "#9a6a32", M.Wood)
	P(Vector3.new(1.8, 0.14, 0.7), CFrame.new(0, 0.77, -1.25), "#c49a5c", M.WoodPlanks)
	local spark = B.ball(m, 0.42, 0, 0, 0, "#ffe27a", M.Neon)
	spark.CastShadow = false
	spark.CanQuery = false
	spark.CFrame = fx * CFrame.new(0, 1.0, -0.05) + Vector3.new(0, B.lift, 0)
	local scf = spark.CFrame
	Anim.add(spark, function(t: number)
		spark.Transparency = math.sin(t * 7 + ph) * dir < -0.8 and 0.1 or 1
		return scf
	end)
end

function Life.site(m: Instance, c: Vector3, w: number, d: number)
	-- tudo no chão, na frente do platô (o prédio ocupa o alto do platô); a altura do platô volta no fim
	local keepLift = B.lift
	B.setLift(0)
	local fz = c.Z + d / 2 + 2.2 -- frente do platô, ao lado da escadinha
	builder(m, c.X - w * 0.36, fz, 1, "#ff8a2a", 0)
	builder(m, c.X + w * 0.38, fz - 0.4, -1, "#f2c94c", 1.7)
	-- operário levando uma tábua no ombro, indo e voltando
	local cm = Instance.new("Model")
	cm.Name = "Operario"
	B.root(cm)
	local function P(size: Vector3, off: CFrame, col: string, mat: Enum.Material?, shape: Enum.PartType?)
		local p = B.part(cm, size, off, col, mat or M.SmoothPlastic, shape)
		p.CastShadow = false
		p.CanQuery = false
	end
	P(Vector3.new(0.62, 0.64, 0.34), CFrame.new(0, 0.32, 0), "#2f4f7a", M.Fabric)
	P(Vector3.new(0.78, 0.8, 0.5), CFrame.new(0, 0.99, 0), "#ff8a2a", M.Fabric)
	P(Vector3.new(0.94, 0.94, 0.94), CFrame.new(0, 1.88, 0), "#d9a074", M.SmoothPlastic, BALL)
	P(Vector3.new(1.0, 0.56, 1.0), CFrame.new(0, 2.16, 0), "#f4f1e8", M.SmoothPlastic, BALL)
	P(Vector3.new(0.07, 1.16, 1.16), CFrame.new(0, 2.04, -0.06) * CFrame.Angles(0, 0, math.pi / 2), "#f4f1e8", M.SmoothPlastic, CYL)
	P(Vector3.new(0.3, 0.18, 3.2), CFrame.new(0.42, 1.52, 0), "#c49a5c", M.WoodPlanks)
	P(Vector3.new(0.22, 0.5, 0.26), CFrame.new(0.5, 1.2, 0) * CFrame.Angles(0, 0, 0.5), "#ff8a2a", M.Fabric)
	cm.Parent = m
	local cz = fz + 2.4
	Anim.path(cm, { Vector3.new(c.X - w * 0.3, 0, cz), Vector3.new(c.X + w * 0.3, 0, cz) }, 1.8, 0.2, w * 0.1)
	-- pilha de tijolos
	for i = 0, 2 do
		B.box(m, 1.1, 0.42, 0.7, c.X + w * 0.2 + (i % 2) * 0.3, 0.2 + i * 0.42, fz - 0.6, "#b5533a", M.Brick).CastShadow = false
	end
	-- cavalete zebrado e luz de aviso piscando
	for i = 0, 3 do
		local p = B.box(m, 0.9, 0.3, 0.12, c.X - w * 0.2 + i * 0.9, 0.9, cz + 1.5, i % 2 == 0 and "#f2c94c" or "#2a2a2a", M.SmoothPlastic)
		p.CastShadow = false
	end
	for _, x in { c.X - w * 0.2 - 0.3, c.X - w * 0.2 + 3 } do
		B.box(m, 0.12, 1.0, 0.5, x, 0.2, cz + 1.5, "#3a3a36", M.Metal).CastShadow = false
	end
	B.box(m, 0.18, 1.8, 0.18, c.X + w * 0.44, 0.2, fz + 0.6, "#3a3a36", M.Metal).CastShadow = false
	local lamp = B.ball(m, 0.6, c.X + w * 0.44, 2.2, fz + 0.6, "#ff9a2a", M.Neon)
	lamp.CastShadow = false
	local lcf = lamp.CFrame
	Anim.add(lamp, function(t: number)
		lamp.Transparency = (t * 1.6) % 1 < 0.5 and 0 or 0.7
		return lcf
	end)
	B.setLift(keepLift)
end

-- ===================== bolhas de coleta =====================
-- surge com um pulinho, respira devagar e ganha um anel dourado com brilho girando e uma estrelinha piscando
function Life.bubbleFx(btn: GuiObject)
	local sc = Instance.new("UIScale")
	sc.Scale = 0.3
	sc.Parent = btn
	local pop = TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	local lite = Anim.lite
	pop.Completed:Connect(function()
		if not lite and sc.Parent then
			TweenService:Create(sc, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.08 }):Play()
		end
	end)
	pop:Play()
	if lite then
		return
	end
	local ring = Instance.new("Frame")
	ring.Name = "Brilho"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.new(1, 8, 1, 8)
	ring.BackgroundTransparency = 1
	ring.Parent = btn
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(1, 0)
	cr.Parent = ring
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Color3.new(1, 1, 1)
	st.Parent = ring
	local gr = Instance.new("UIGradient")
	gr.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#e9b949")),
		ColorSequenceKeypoint.new(0.5, Color3.fromHex("#fff6c8")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#e9b949")),
	})
	gr.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.15),
		NumberSequenceKeypoint.new(0.75, 0.85),
		NumberSequenceKeypoint.new(1, 0),
	})
	gr.Parent = st
	TweenService:Create(gr, TweenInfo.new(2.2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	local star = Instance.new("TextLabel")
	star.Name = "Estrela"
	star.BackgroundTransparency = 1
	star.AnchorPoint = Vector2.new(0.5, 0.5)
	star.Position = UDim2.fromScale(0.86, 0.12)
	star.Size = UDim2.fromOffset(18, 18)
	star.Text = "✦"
	star.TextSize = 18
	star.TextColor3 = Color3.fromHex("#fff2a8")
	star.TextStrokeTransparency = 0.4
	star.TextStrokeColor3 = Color3.fromHex("#8a5a10")
	star.Parent = btn
	TweenService:Create(star, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { TextTransparency = 0.85, Rotation = 45 }):Play()
end

return Life
