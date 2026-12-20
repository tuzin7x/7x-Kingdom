-- 7x Kingdom — aviões dos Voos para Berlim (3D): cada avião que está voando no painel aparece como um quadrimotor
-- de carga prateado dando voltas alto sobre a base, com faixa colorida e hélices. Se algum leva doces, paraquedinhas
-- de lenço com um doce embaixo descem devagar em volta da base. Só visual: tempos e sorteios ficam no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local G = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
local M = Enum.Material
local CENTER = Vector3.new(88, 0, 88)
local ALT = 72
local folder: Model? = nil
local lastKey = ""
local lastS: any = nil
local lastParent: Instance? = nil

local SILVER = "#c9cfd6"
local STRIPES = { "#2f62b8", "#c8322b", "#3a8a5a", "#e0a526" }

-- quadrimotor de carga (frente para -Z, pivô no centro): fuselagem, asas, 4 motores, cauda e faixa
local function plane(parent: Instance, stripe: string): Model
	local m = Instance.new("Model")
	m.Name = "AviaoDeCarga"
	B.root(m)
	local function cylZ(d: number, len: number, z: number, y: number, x: number, col: string, mat: Enum.Material?): Part
		return B.part(m, Vector3.new(len, d, d), CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0), col, mat or M.Metal, Enum.PartType.Cylinder)
	end
	-- fuselagem com nariz e cauda arredondados
	cylZ(2.6, 13, 0, 0, 0, SILVER)
	local nose = B.ball(m, 2.6, 0, 0, -6.5, SILVER, M.Metal)
	nose.Size = Vector3.new(2.6, 2.6, 3.2)
	local tail = B.ball(m, 2.2, 0, 0.2, 6.6, SILVER, M.Metal)
	tail.Size = Vector3.new(1.8, 2.0, 4.0)
	-- faixa e janelinhas da cabine
	cylZ(2.66, 1.2, -2.2, 0, 0, stripe, M.SmoothPlastic)
	cylZ(2.66, 1.2, 3.6, 0, 0, stripe, M.SmoothPlastic)
	B.part(m, Vector3.new(1.6, 0.5, 0.9), CFrame.new(0, 0.9, -6.6) * CFrame.Angles(-0.4, 0, 0), "#2a3a4a", M.Glass)
	-- asas e motores
	B.part(m, Vector3.new(22, 0.35, 3.2), CFrame.new(0, -0.3, -0.8), SILVER, M.Metal)
	for _, x in { -1, 1 } do
		B.part(m, Vector3.new(1.4, 0.36, 3.2), CFrame.new(x * 10.3, -0.3, -0.8), stripe, M.SmoothPlastic)
	end
	for _, x in { -7, -3.6, 3.6, 7 } do
		cylZ(1.1, 2.6, -1.8, -0.5, x, "#8a9098", M.Metal)
		local hub = B.ball(m, 0.6, x, -0.5, -3.2, "#3a3a3a", M.Metal)
		hub.CastShadow = false
		-- hélice em X (borrão de giro)
		local blade1 = B.part(m, Vector3.new(0.18, 2.4, 0.1), CFrame.new(x, -0.5, -3.3) * CFrame.Angles(0, 0, 0.6), "#2a2a2a", M.SmoothPlastic)
		local blade2 = B.part(m, Vector3.new(0.18, 2.4, 0.1), CFrame.new(x, -0.5, -3.3) * CFrame.Angles(0, 0, -0.9), "#2a2a2a", M.SmoothPlastic)
		blade1.CastShadow = false
		blade2.CastShadow = false
		local disc = B.part(m, Vector3.new(0.05, 2.5, 2.5), CFrame.new(x, -0.5, -3.32) * CFrame.Angles(0, math.pi / 2, 0), "#dfe6ee", M.Glass, Enum.PartType.Cylinder)
		disc.Transparency = 0.75
		disc.CastShadow = false
	end
	-- cauda: estabilizadores e leme com a cor da faixa
	B.part(m, Vector3.new(7.5, 0.25, 1.8), CFrame.new(0, 0.3, 7.2), SILVER, M.Metal)
	local fin = B.part(m, Vector3.new(0.3, 3.4, 2.4), CFrame.new(0, 2.0, 7.4) * CFrame.Angles(-0.25, 0, 0), SILVER, M.Metal)
	fin.CastShadow = false
	B.part(m, Vector3.new(0.34, 1.2, 1.4), CFrame.new(0, 3.0, 7.7) * CFrame.Angles(-0.25, 0, 0), stripe, M.SmoothPlastic).CastShadow = false
	-- luz piscando na ponta da cauda
	local beacon = B.part(m, Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 3.8, 8.0), "#ff5a4a", M.Neon)
	beacon.CastShadow = false
	m.Parent = parent
	return m
end

-- paraquedinha de lenço com um doce embaixo, descendo num ponto fixo em ciclo
local function parachute(parent: Instance, x: number, z: number, ph: number, col: string)
	local cycle = 14
	local canopy = B.part(parent, Vector3.new(2.4, 1.1, 2.4), CFrame.new(x, 40, z), col, M.Fabric, Enum.PartType.Ball)
	local cord = B.part(parent, Vector3.new(0.06, 1.6, 0.06), CFrame.new(x, 39, z), "#f2efe6", M.SmoothPlastic)
	local candy = B.part(parent, Vector3.new(0.7, 0.45, 0.45), CFrame.new(x, 38, z), "#ff6aa0", M.SmoothPlastic, Enum.PartType.Ball)
	for _, pt in { canopy, cord, candy } do
		pt.CastShadow = false
	end
	local offs = { 0, -1.0, -2.0 }
	for k, pt in { canopy, cord, candy } do
		Anim.add(pt, function(t: number)
			local f = ((t + ph) % cycle) / cycle
			local y = ALT - 8 - f * (ALT - 6) + offs[k]
			local sway = math.sin(t * 1.3 + ph) * 1.2
			if f > 0.97 then
				y = -20 -- some embaixo do chão antes de recomeçar
			end
			return CFrame.new(x + sway, y, z) * CFrame.Angles(0, 0, math.sin(t * 1.3 + ph) * 0.15)
		end)
	end
end

local function build(parent: Instance, n: number, candy: boolean): Model
	local m = Instance.new("Model")
	m.Name = "VoosParaBerlim"
	-- rota oval alta, no sentido contrário ao do trenó de Natal
	local loop = {}
	for k = 0, 35 do
		local a = k / 36 * math.pi * 2
		table.insert(loop, Vector3.new(CENTER.X + math.cos(a) * 175, 0, CENTER.Z + math.sin(a) * 140))
	end
	local per = 2 * math.pi * 158
	for i = 1, n do
		Anim.path(plane(m, STRIPES[(i - 1) % #STRIPES + 1]), loop, 26, ALT + (i % 2) * 6, (i - 1) * per / math.max(n, 1))
	end
	if candy then
		local cols = { "#f2efe6", "#ffd0e0", "#bfe6ff", "#fff3a8", "#f2efe6", "#d8f0c0" }
		for k = 1, 6 do
			local a = k / 6 * math.pi * 2 + 0.4
			parachute(m, CENTER.X + math.cos(a) * 70, CENTER.Z + math.sin(a) * 60, k * 2.3, cols[k])
		end
	end
	m.Parent = parent
	return m
end

-- refaz só quando muda quantos aviões estão no ar (ou se algum leva doces)
local function refresh()
	local n, candy = 0, false
	local s = lastS
	if lastParent and s and G.castle(s) >= G.Lift.HQ then
		local now = G.now()
		for _, p in G.liftState(s).planes do
			if now < p.t1 then
				n += 1
				if p.c == "doces" then
					candy = true
				end
			end
		end
	end
	local key = n .. (candy and "d" or "")
	if key == lastKey then
		return
	end
	lastKey = key
	if folder then
		folder:Destroy()
		folder = nil
	end
	if n > 0 and lastParent then
		folder = build(lastParent, n, candy)
	end
end

function P.update(parent: Instance?, s: any?)
	if parent ~= lastParent then
		lastKey = ""
	end
	lastParent = parent
	lastS = s
	refresh()
end

-- chamado pelo relógio do cliente: o avião some quando chega a hora do pouso
function P.tick()
	refresh()
end

P.plane = plane
return P
