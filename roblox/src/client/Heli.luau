-- 7x Kingdom — helicóptero das Operações Especiais no heliponto da base.
-- Fica pousado enquanto não há missão em andamento; quando uma equipe parte, o rotor acelera,
-- ele sobe, inclina o nariz e some no horizonte. Quando a missão termina, volta e pousa.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))

local Heli = {}
local M = Enum.Material
local PAD = Vector3.new(78, 0.92, 158)
Heli.PAD = PAD
local OUT = Vector3.new(-160, 46, 40) -- para onde ele voa (a oeste, longe da base)
local OLIVE, DARK = "#6f8a4a", "#3a4230"

type Piece = { p: BasePart, off: CFrame, kind: string }
local pieces: { Piece } = {}
local model: Model? = nil
local holder: Instance? = nil
local HUB = CFrame.new(0, 3.35, -0.2)
local TAIL = CFrame.new(0.32, 2.75, 6.7)

local function add(size: Vector3, off: CFrame, color: string, mat: Enum.Material?, kind: string?, shape: Enum.PartType?)
	local m = model :: Model
	local p = B.part(m, size, off, color, mat or M.Metal, shape)
	table.insert(pieces, { p = p, off = off, kind = kind or "body" })
	return p
end

local function build(parent: Instance)
	pieces = {}
	local m = Instance.new("Model")
	m.Name = "Helicoptero"
	model = m
	B.root(m)
	-- cabine arredondada: corpo em cilindro com a bolha de vidro na frente e a traseira em bola
	local along = CFrame.Angles(0, math.pi / 2, 0)
	add(Vector3.new(2.8, 2.6, 2.6), CFrame.new(0, 1.8, 0.1) * along, OLIVE, M.SmoothPlastic, "body", Enum.PartType.Cylinder)
	add(Vector3.new(2.6, 2.6, 2.6), CFrame.new(0, 1.8, 1.5), OLIVE, M.SmoothPlastic, "body", Enum.PartType.Ball)
	local bubble = add(Vector3.new(2.5, 2.5, 2.5), CFrame.new(0, 1.85, -1.3), "#9fd3ff", M.Glass, "body", Enum.PartType.Ball)
	bubble.Transparency = 0.25
	add(Vector3.new(2.66, 0.7, 2.66), CFrame.new(0, 0.95, -1.1), OLIVE, M.SmoothPlastic, "body", Enum.PartType.Ball) -- queixo
	-- portas laterais abertas (escuro por dentro) com faixa amarela
	for _, sx in { -1, 1 } do
		add(Vector3.new(0.1, 1.3, 1.4), CFrame.new(sx * 1.28, 1.8, 0.5), "#1e2418", M.SmoothPlastic)
		add(Vector3.new(0.08, 0.28, 2.6), CFrame.new(sx * 1.3, 1.0, 0.3), "#f2c230", M.SmoothPlastic)
		-- estrela branca de identificação na traseira
		add(Vector3.new(0.06, 0.8, 0.8), CFrame.new(sx * 1.31, 2.0, 1.9) * CFrame.Angles(0, math.pi / 2, 0), "#f2efe4", M.SmoothPlastic, "body", Enum.PartType.Cylinder)
	end
	-- motor carenado e mastro do rotor
	add(Vector3.new(2.2, 1.2, 1.2), CFrame.new(0, 3.1, 0.5) * along, DARK, M.SmoothPlastic, "body", Enum.PartType.Cylinder)
	add(Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 3.1, 1.6), DARK, M.SmoothPlastic, "body", Enum.PartType.Ball)
	add(Vector3.new(0.5, 0.4, 0.5), CFrame.new(0, 3.1, 2.2), "#2a2a2a", M.Metal, "body", Enum.PartType.Ball) -- escape
	add(Vector3.new(0.3, 0.5, 0.3), CFrame.new(0, 3.35, -0.2), "#1a1a1a")
	add(Vector3.new(0.7, 0.3, 0.7), CFrame.new(0, 3.66, -0.2), "#f2c230", M.Metal, "body", Enum.PartType.Ball)
	-- cauda afinando, com faixa amarela, deriva e estabilizador
	add(Vector3.new(2.6, 0.9, 0.9), CFrame.new(0, 2.4, 3.4) * along, OLIVE, M.SmoothPlastic, "body", Enum.PartType.Cylinder)
	add(Vector3.new(2.6, 0.62, 0.62), CFrame.new(0, 2.5, 5.4) * along, OLIVE, M.SmoothPlastic, "body", Enum.PartType.Cylinder)
	add(Vector3.new(0.4, 0.66, 0.66), CFrame.new(0, 2.5, 6.2) * along, "#f2c230", M.SmoothPlastic, "body", Enum.PartType.Cylinder)
	add(Vector3.new(0.2, 1.6, 1.1), CFrame.new(0, 3.1, 6.6) * CFrame.Angles(math.rad(-15), 0, 0), OLIVE, M.SmoothPlastic)
	add(Vector3.new(0.22, 0.4, 1.12), CFrame.new(0, 3.75, 6.75) * CFrame.Angles(math.rad(-15), 0, 0), "#c0392b", M.SmoothPlastic)
	add(Vector3.new(2, 0.12, 0.6), CFrame.new(0, 2.5, 5.7), OLIVE, M.SmoothPlastic)
	local tl = add(Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 2.5, 6.95), "#ff4a3a", M.Neon, "body", Enum.PartType.Ball)
	tl.CastShadow = false
	-- esquis
	for _, sx in { -1, 1 } do
		add(Vector3.new(4.8, 0.18, 0.18), CFrame.new(sx * 1.25, 0.12, -0.2) * CFrame.Angles(0, math.pi / 2, 0), DARK, M.Metal, "body", Enum.PartType.Cylinder)
		for _, z in { -1.2, 1.0 } do
			add(Vector3.new(0.12, 0.7, 0.12), CFrame.new(sx * 1.15, 0.5, z) * CFrame.Angles(0, 0, sx * 0.3), DARK)
		end
	end
	-- rotor principal (duas pás) e rotor de cauda
	for _, a in { 0, math.pi / 2 } do
		local p = add(Vector3.new(0.45, 0.06, 10.5), HUB * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.3, 0), "#1a1a1a", M.Metal, "rotor")
		p.CastShadow = true
		-- pontas amarelas das pás
		for _, z in { -5, 5 } do
			add(Vector3.new(0.47, 0.07, 0.5), HUB * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.3, z), "#f2c230", M.SmoothPlastic, "rotor").CastShadow = false
		end
	end
	for _, a in { 0, math.pi / 2 } do
		add(Vector3.new(0.06, 1.7, 0.2), TAIL * CFrame.Angles(a, 0, 0), "#1a1a1a", M.Metal, "tail")
	end
	m:SetAttribute("Tap", "ops")
	for _, pc in pieces do
		pc.p:SetAttribute("Tap", "ops")
	end
	m.Parent = parent
end

-- anim: "pad" (pousado), "up" (decolando), "away" (fora), "down" (pousando)
local mode = "pad"
local t0 = 0
local spin = 0
local function place(base: CFrame, rotorSpeed: number, dt: number)
	spin += rotorSpeed * dt
	for _, pc in pieces do
		local cf
		if pc.kind == "rotor" then
			cf = HUB * CFrame.Angles(0, spin, 0) * HUB:Inverse() * pc.off
		elseif pc.kind == "tail" then
			cf = TAIL * CFrame.Angles(spin * 1.6, 0, 0) * TAIL:Inverse() * pc.off
		else
			cf = pc.off
		end
		pc.p.CFrame = base * cf
	end
end
local FACE = CFrame.Angles(0, math.rad(-60), 0) -- nariz virado para oeste, para onde vai voar
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- posição no voo: k = 0 (no chão) até 1 (no horizonte)
local function flight(k: number): CFrame
	local rise = smooth(k / 0.35) * 14
	local go = smooth((k - 0.3) / 0.7)
	local p = PAD:Lerp(OUT, go) + Vector3.new(0, rise * (1 - go), 0)
	local dir = (OUT - PAD) * Vector3.new(1, 0, 1)
	local yaw = CFrame.lookAt(Vector3.zero, dir.Unit)
	local face = CFrame.new(p) * FACE:Lerp(yaw, smooth((k - 0.2) / 0.3))
	return face * CFrame.Angles(math.rad(-14) * go * (1 - go) * 4, 0, 0)
end
local UP_T, DOWN_T = 7, 7

function Heli.away(s): boolean
	local t = G.now()
	for _, r in (s.ops and s.ops.run or {}) do
		if t < (r.done or 0) then
			return true
		end
	end
	return false
end
function Heli.update(root: Instance, s)
	holder = root
	if not model then
		build(root)
		mode = Heli.away(s) and "away" or "pad"
		if model then
			model.Parent = mode == "pad" and root or nil
		end
		return
	end
	local want = Heli.away(s)
	if want and mode == "pad" then
		mode, t0 = "up", os.clock()
	elseif not want and mode == "away" then
		mode, t0 = "down", os.clock()
		if model then
			model.Parent = root
		end
	end
end
function Heli.flying(): boolean
	return mode == "up" or mode == "down"
end
function Heli.pos(): Vector3
	local m = model
	return m and m.PrimaryPart and m.PrimaryPart.Position or PAD
end

function Heli.step(dt: number)
	local m = model
	if not m or not m.Parent or not holder or not m:IsDescendantOf(workspace) then
		return
	end
	local root = m.PrimaryPart :: BasePart
	if mode == "pad" then
		local base = CFrame.new(PAD) * FACE
		root.CFrame = base
		place(base, 0.6, dt)
	elseif mode == "up" then
		local e = os.clock() - t0
		-- 1,5 s acelerando o rotor no chão, depois sobe e vai embora
		local k = math.max(0, e - 1.5) / (UP_T - 1.5)
		local base = flight(k)
		root.CFrame = base
		place(base, 4 + math.min(e, 1.5) * 16, dt)
		if e >= UP_T then
			mode = "away"
			m.Parent = nil
		end
	elseif mode == "down" then
		local e = os.clock() - t0
		local k = 1 - math.min(1, e / (DOWN_T - 1.2))
		local base = flight(k)
		root.CFrame = base
		place(base, e < DOWN_T - 1.2 and 28 or math.max(2, 28 - (e - DOWN_T + 1.2) * 20), dt)
		if e >= DOWN_T then
			mode = "pad"
		end
	end
end
RunService.Heartbeat:Connect(function(dt: number?)
	Heli.step(math.min(dt or 1 / 60, 0.1))
end)

return Heli
