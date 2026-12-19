-- 7x Kingdom — Mascotes de Guerra em 3D: cão, gato, cavalo e urso montados com peças,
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

-- peça do boneco: off = posição em relação ao pivô (no chão, frente para -Z)
-- role: leg (gira no quadril), tail (abana), head (olha em volta), body (sobe e desce)
type Bit = { p: BasePart, off: CFrame, role: string, hip: CFrame?, ph: number }
export type Rig = { model: Model, bits: { Bit }, kind: string, speed: number, stride: number }

local function bit(rig: Rig, size: Vector3, off: CFrame, color: string, role: string, mat: Enum.Material?, shape: Enum.PartType?, hip: CFrame?, ph: number?): BasePart
	local p = B.part(rig.model, size, off, color, mat or M.SmoothPlastic, shape)
	p.CanQuery = false
	table.insert(rig.bits, { p = p, off = off, role = role, hip = hip, ph = ph or 0 })
	return p
end

-- quatro pernas: hy = altura do quadril, len = comprimento, w = grossura, dx/dz = afastamento
local function legs(rig: Rig, hy: number, len: number, w: number, dx: number, dzF: number, dzB: number, color: string, paw: string?)
	for _, l in { { -dx, dzF, 0 }, { dx, dzF, math.pi }, { -dx, dzB, math.pi }, { dx, dzB, 0 } } do
		local hip = CFrame.new(l[1], hy, l[2])
		bit(rig, Vector3.new(w, len, w), hip * CFrame.new(0, -len / 2, 0), color, "leg", M.SmoothPlastic, nil, hip, l[3])
		if paw then
			bit(rig, Vector3.new(w * 1.1, w * 0.6, w * 1.3), hip * CFrame.new(0, -len + w * 0.3, -w * 0.12), paw, "leg", M.SmoothPlastic, nil, hip, l[3])
		end
	end
end

local function dog(rig: Rig, m, s: number)
	local f, f2 = m.fur, m.fur2
	local hy = 0.72 * s
	legs(rig, hy, 0.72 * s, 0.22 * s, 0.24 * s, -0.5 * s, 0.5 * s, f, f2)
	bit(rig, Vector3.new(0.62, 0.58, 1.5) * s, CFrame.new(0, hy + 0.22 * s, 0), f, "body", M.Fabric)
	bit(rig, Vector3.new(0.56, 0.5, 0.5) * s, CFrame.new(0, hy + 0.18 * s, -0.62 * s), f2, "body", M.Fabric)
	local neck = CFrame.new(0, hy + 0.5 * s, -0.72 * s)
	bit(rig, Vector3.new(0.5, 0.48, 0.52) * s, neck * CFrame.new(0, 0.18 * s, -0.12 * s), f, "head", M.Fabric, nil, neck)
	bit(rig, Vector3.new(0.3, 0.26, 0.36) * s, neck * CFrame.new(0, 0.06 * s, -0.5 * s), f2, "head", M.Fabric, nil, neck)
	bit(rig, Vector3.new(0.14, 0.12, 0.1) * s, neck * CFrame.new(0, 0.16 * s, -0.69 * s), "#1a1a1a", "head", M.SmoothPlastic, nil, neck)
	for _, sx in { -1, 1 } do
		bit(rig, Vector3.new(0.08, 0.08, 0.04) * s, neck * CFrame.new(sx * 0.13 * s, 0.26 * s, -0.385 * s), "#111111", "head", M.SmoothPlastic, nil, neck)
		bit(rig, Vector3.new(0.12, 0.26, 0.18) * s, neck * CFrame.new(sx * 0.2 * s, 0.46 * s, -0.02 * s) * CFrame.Angles(0, 0, sx * 0.35), f2 == "#e8dcc4" and f or f2, "head", M.Fabric, nil, neck)
	end
	local tb = CFrame.new(0, hy + 0.4 * s, 0.74 * s)
	bit(rig, Vector3.new(0.12, 0.12, 0.55) * s, tb * CFrame.Angles(math.rad(35), 0, 0) * CFrame.new(0, 0, 0.26 * s), f, "tail", M.Fabric, nil, tb)
	return hy
end

local BUILD: { [string]: (Rig, any) -> () } = {}
BUILD.dog = function(rig, m)
	local hy = dog(rig, m, 1)
	if m.id == "stubby" then
		-- a capinha de lã com as medalhas que as moças de Chateau-Thierry costuraram para ele
		bit(rig, Vector3.new(0.68, 0.36, 0.9), CFrame.new(0, hy + 0.38, 0.02), "#4f5a3a", "body", M.Fabric)
		for i, c in { "#e9b949", "#c0c0c8", "#e9b949" } do
			bit(rig, Vector3.new(0.04, 0.12, 0.12), CFrame.new(-0.35, hy + 0.36, -0.22 + i * 0.16), c, "body", M.Metal)
		end
	elseif m.id == "laika" then
		-- arreio vermelho da missão
		bit(rig, Vector3.new(0.66, 0.2, 0.3), CFrame.new(0, hy + 0.32, -0.2), "#b8322a", "body", M.Fabric)
		bit(rig, Vector3.new(0.66, 0.2, 0.3), CFrame.new(0, hy + 0.32, 0.3), "#b8322a", "body", M.Fabric)
	elseif m.id == "chips" then
		bit(rig, Vector3.new(0.6, 0.08, 0.14), CFrame.new(0, hy + 0.5, -0.66), "#6b3a22", "body", M.Fabric)
	end
end
BUILD.pup = function(rig, m)
	dog(rig, m, 0.62)
	rig.stride = 0.6
end
BUILD.cat = function(rig, m)
	local f, f2 = m.fur, m.fur2
	local hy = 0.42
	legs(rig, hy, 0.42, 0.13, 0.15, -0.32, 0.32, f, f2)
	bit(rig, Vector3.new(0.4, 0.36, 0.95), CFrame.new(0, hy + 0.14, 0), f, "body", M.Fabric)
	bit(rig, Vector3.new(0.36, 0.3, 0.3), CFrame.new(0, hy + 0.1, -0.38), f2, "body", M.Fabric)
	local neck = CFrame.new(0, hy + 0.3, -0.48)
	bit(rig, Vector3.new(0.38, 0.34, 0.34), neck * CFrame.new(0, 0.1, -0.08), f, "head", M.Fabric, nil, neck)
	bit(rig, Vector3.new(0.22, 0.14, 0.08), neck * CFrame.new(0, 0.02, -0.27), f2, "head", M.Fabric, nil, neck)
	for _, sx in { -1, 1 } do
		bit(rig, Vector3.new(0.07, 0.07, 0.03), neck * CFrame.new(sx * 0.09, 0.14, -0.255), "#9ac83a", "head", M.Neon, nil, neck)
		bit(rig, Vector3.new(0.12, 0.12, 0.05), neck * CFrame.new(sx * 0.11, 0.3, -0.06) * CFrame.Angles(0, 0, math.rad(45)), f, "head", M.Fabric, nil, neck)
	end
	-- rabo em pé, em dois pedaços, com a ponta curvada
	local tb = CFrame.new(0, hy + 0.28, 0.46)
	bit(rig, Vector3.new(0.09, 0.5, 0.09), tb * CFrame.Angles(math.rad(-20), 0, 0) * CFrame.new(0, 0.25, 0), f, "tail", M.Fabric, nil, tb)
	bit(rig, Vector3.new(0.09, 0.09, 0.24), tb * CFrame.new(0, 0.5, 0.06), f, "tail", M.Fabric, nil, tb)
	rig.stride = 0.55
end
BUILD.horse = function(rig, m)
	local f, f2 = m.fur, m.fur2
	local hy = 1.7
	legs(rig, hy, 1.7, 0.3, 0.36, -0.95, 0.9, f, "#2a2a2a")
	bit(rig, Vector3.new(0.95, 0.95, 2.4), CFrame.new(0, hy + 0.35, 0), f, "body", M.Fabric)
	local neck = CFrame.new(0, hy + 0.6, -1.1)
	bit(rig, Vector3.new(0.5, 1.2, 0.6), neck * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.new(0, 0.5, 0), f, "head", M.Fabric, nil, neck)
	bit(rig, Vector3.new(0.12, 1.1, 0.3), neck * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.new(0, 0.55, 0.32), "#2a1a12", "head", M.Fabric, nil, neck)
	bit(rig, Vector3.new(0.44, 0.44, 1.0), neck * CFrame.new(0, 1.15, -0.75), f, "head", M.Fabric, nil, neck)
	bit(rig, Vector3.new(0.12, 0.3, 0.6), neck * CFrame.new(0, 1.3, -0.85), f2, "head", M.Fabric, nil, neck)
	for _, sx in { -1, 1 } do
		bit(rig, Vector3.new(0.1, 0.26, 0.12), neck * CFrame.new(sx * 0.14, 1.48, -0.42), f, "head", M.Fabric, nil, neck)
		bit(rig, Vector3.new(0.05, 0.09, 0.09), neck * CFrame.new(sx * 0.23, 1.25, -0.82), "#111111", "head", M.SmoothPlastic, nil, neck)
	end
	-- cangalha com as caixas de munição que ela levava para os fuzileiros
	bit(rig, Vector3.new(1.1, 0.12, 1.0), CFrame.new(0, hy + 0.86, -0.1), "#6b4a2a", "body", M.Fabric)
	for _, sx in { -1, 1 } do
		bit(rig, Vector3.new(0.34, 0.6, 0.8), CFrame.new(sx * 0.66, hy + 0.5, -0.1), "#4f5a3a", "body", M.Wood)
		bit(rig, Vector3.new(0.36, 0.08, 0.82), CFrame.new(sx * 0.66, hy + 0.72, -0.1), "#e9b949", "body", M.Metal)
	end
	local tb = CFrame.new(0, hy + 0.7, 1.2)
	bit(rig, Vector3.new(0.2, 0.9, 0.2), tb * CFrame.Angles(math.rad(25), 0, 0) * CFrame.new(0, -0.45, 0), "#2a1a12", "tail", M.Fabric, nil, tb)
	rig.speed, rig.stride = 3.4, 0.45
end
BUILD.bear = function(rig, m)
	local f, f2 = m.fur, m.fur2
	local hy = 0.9
	legs(rig, hy, 0.9, 0.46, 0.42, -0.7, 0.7, f, f2)
	bit(rig, Vector3.new(1.25, 1.1, 2.0), CFrame.new(0, hy + 0.4, 0), f, "body", M.Fabric)
	bit(rig, Vector3.new(1.0, 0.5, 0.6), CFrame.new(0, hy + 1.0, -0.6), f, "body", M.Fabric)
	local neck = CFrame.new(0, hy + 0.7, -1.0)
	bit(rig, Vector3.new(0.85, 0.75, 0.75), neck * CFrame.new(0, 0.05, -0.25), f, "head", M.Fabric, nil, neck)
	bit(rig, Vector3.new(0.42, 0.34, 0.36), neck * CFrame.new(0, -0.08, -0.74), "#8a6a48", "head", M.Fabric, nil, neck)
	bit(rig, Vector3.new(0.18, 0.12, 0.08), neck * CFrame.new(0, 0.02, -0.93), "#111111", "head", M.SmoothPlastic, nil, neck)
	for _, sx in { -1, 1 } do
		bit(rig, Vector3.new(0.24, 0.24, 0.24), neck * CFrame.new(sx * 0.34, 0.46, -0.16), f2, "head", M.Fabric, Enum.PartType.Ball, neck)
		bit(rig, Vector3.new(0.09, 0.09, 0.04), neck * CFrame.new(sx * 0.2, 0.18, -0.63), "#111111", "head", M.SmoothPlastic, nil, neck)
	end
	-- a caixa de munição de artilharia nas costas (Monte Cassino, 1944)
	bit(rig, Vector3.new(0.7, 0.42, 0.9), CFrame.new(0, hy + 1.16, 0.25), "#4f5a3a", "body", M.Wood)
	bit(rig, Vector3.new(0.72, 0.06, 0.18), CFrame.new(0, hy + 1.2, 0.25), "#e9b949", "body", M.Metal)
	local tb = CFrame.new(0, hy + 0.7, 1.0)
	bit(rig, Vector3.new(0.22, 0.22, 0.22), tb, f2, "tail", M.Fabric, Enum.PartType.Ball, tb)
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
	for _, b in rig.bits do
		local cf
		if b.role == "leg" and b.hip then
			local a = math.sin(t * fq + b.ph) * 0.55 * walk + (jump > 0.05 and (b.ph == 0 and -0.6 or 0.6) or 0)
			cf = b.hip * CFrame.Angles(a, 0, 0) * b.hip:Inverse() * b.off
		elseif b.role == "tail" and b.hip then
			cf = b.hip * CFrame.Angles(0, wag, 0) * b.hip:Inverse() * b.off
		elseif b.role == "head" and b.hip then
			cf = b.hip * CFrame.Angles(nod, look, 0) * b.hip:Inverse() * b.off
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
