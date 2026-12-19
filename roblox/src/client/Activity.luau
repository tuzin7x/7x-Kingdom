-- 7x Kingdom — a base trabalhando: cenas que aparecem só enquanto a tarefa corre.
--  • Hospital tratando feridos: ambulância indo e voltando do portão e padioleiros levando a maca.
--  • Pesquisa em andamento: bobina de Tesla com faíscas ao lado do Centro de Pesquisa e um cientista.
--  • Treino de infantaria: um pelotão correndo em volta do pátio do quartel.
--  • Treino de blindados: um tanque fazendo o teste de pista diante da fábrica.
--  • Reforços aliados na base: acampamento com barracas e a bandeira azul ao lado da Embaixada.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local Act = {}
local M = Enum.Material
local C = 8 -- studs por célula (igual à City)
local Y = 1.1 -- altura do piso dos terrenos
local GATE = Vector3.new(184, 0, 64) -- portão leste (AVE_Z)
local AVE_X = 100

local function center(id: string): Vector3
	local sl = Data.SLOT_BY_ID[id]
	return Vector3.new((sl.gx + sl.w / 2) * C, 0, (sl.gy + sl.d / 2) * C)
end

local function ambulance(): Model
	local m = Instance.new("Model")
	m.Name = "Ambulancia"
	B.root(m)
	B.box(m, 2.4, 2.2, 4.2, 0, 0.6, 0.3, "#f1efe8", M.Metal)
	B.box(m, 2.3, 1.4, 1.4, 0, 0.6, -2.4, "#f1efe8", M.Metal)
	B.box(m, 2.0, 0.7, 0.1, 0, 1.6, -3.12, "#2c3e4e", M.Glass)
	for _, s in { Vector3.new(0.12, 1.2, 0.4), Vector3.new(0.12, 0.4, 1.2) } do
		for _, sx in { -1.22, 1.22 } do
			B.part(m, s, CFrame.new(sx, 1.8, 0.4), "#2f9a4c", M.SmoothPlastic)
		end
	end
	local siren = B.box(m, 0.9, 0.3, 0.5, 0, 2.8, -0.6, "#ff3a2a", M.Neon)
	siren.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("#ff4a3a")
	light.Range = 10
	light.Parent = siren
	for _, wv in { { 1.2, 1.4 }, { -1.2, 1.4 }, { 1.2, -1.8 }, { -1.2, -1.8 } } do
		B.cylH(m, 1, 0.4, CFrame.new(wv[1], 0.5, wv[2]), "#1e1e1e")
	end
	return m
end

local function stretcher(): Model
	local m = Instance.new("Model")
	m.Name = "Maca"
	B.root(m)
	B.soldier(m, CFrame.new(0, 0, -1.6), "#e8e4da")
	B.soldier(m, CFrame.new(0, 0, 1.6), "#e8e4da")
	B.box(m, 0.9, 0.15, 2.6, 0, 1.25, 0, "#c9b98f", M.Fabric)
	B.box(m, 0.7, 0.35, 1.6, 0, 1.4, 0.2, "#5e6b45", M.Fabric)
	B.ball(m, 0.45, 0, 1.55, -0.8, "#e3b58e", M.SmoothPlastic)
	return m
end

local function buildHeal(): Model
	local m = Instance.new("Model")
	m.Name = "Hospital_Atividade"
	local h = center("hospital")
	local stop = Vector3.new(h.X + 10.5, 0, h.Z + 1)
	local amb = ambulance()
	amb.Parent = m
	-- vai do portão até a porta do hospital e volta pela outra faixa
	Anim.path(amb, {
		GATE + Vector3.new(-4, 0, 1.6), Vector3.new(AVE_X + 1.6, 0, 65.6), Vector3.new(AVE_X + 1.6, 0, stop.Z),
		stop, Vector3.new(AVE_X - 1.6 + 3.2, 0, stop.Z - 3), Vector3.new(AVE_X - 1.6 + 3.2, 0, 62.4), GATE + Vector3.new(-4, 0, -1.6),
	}, 12, Y - 0.6)
	-- padioleiros entre a parada da ambulância e a porta
	local door = Vector3.new(h.X - 2.9, 0, h.Z + 4.4)
	for i = 0, 1 do
		local st = stretcher()
		st.Parent = m
		Anim.path(st, { door + Vector3.new(0, 0, 1.5), stop + Vector3.new(-3, 0, 0) }, 2.6, Y, i * 6)
	end
	return m
end

local function buildResearch(): Model
	local m = Instance.new("Model")
	m.Name = "Pesquisa_Atividade"
	local c = center("lab")
	local x, z = c.X - 5.4, c.Z + 7.4
	-- bobina: base, enrolamento em anéis de cobre e a esfera brilhante no alto
	B.cyl(m, 2.6, 0.8, x, Y, z, "#3a3d40", M.Metal)
	B.cyl(m, 1.1, 5.4, x, Y + 0.8, z, "#5a4a3a", M.Wood)
	for i = 0, 8 do
		B.cyl(m, 1.4, 0.22, x, Y + 1.1 + i * 0.56, z, "#c47a3a", M.Metal)
	end
	local orb = B.ball(m, 2, x, Y + 7.1, z, "#8fd8ff", M.Neon)
	orb.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("#9fdcff")
	light.Range = 16
	light.Brightness = 2.5
	light.Parent = orb
	local top = CFrame.new(x, Y + 7.1, z)
	-- faíscas: raios finos que saltam da esfera em direções que mudam rápido
	for i = 1, 5 do
		local arc = B.part(m, Vector3.new(0.14, 0.14, 3.2), top, "#e8f6ff", M.Neon)
		arc.CastShadow = false
		Anim.add(arc, function(t: number)
			local k = math.floor(t * 9 + i * 3.7)
			local yaw = (k * 2.399) % (math.pi * 2)
			local pitch = math.rad(-35 + (k * 37 % 70))
			return top * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 0, -2.2)
		end)
	end
	-- cientista de jaleco andando entre a bobina e a porta
	local sci = Instance.new("Model")
	B.root(sci)
	B.soldier(sci, CFrame.new(), "#f4f2ec")
	sci.Parent = m
	Anim.path(sci, { Vector3.new(x + 2.4, 0, z + 0.6), Vector3.new(c.X + 3, 0, z + 0.6) }, 1.8, Y)
	return m
end

local function buildInf(): Model
	local m = Instance.new("Model")
	m.Name = "Quartel_Atividade"
	local c = center("barracks")
	local w = 16
	-- volta em torno do pátio de formatura
	local x0, x1 = c.X + w * 0.12, c.X + w * 0.48
	local z0, z1 = c.Z - w * 0.22, c.Z + w * 0.46
	local loop = { Vector3.new(x0, 0, z0), Vector3.new(x1, 0, z0), Vector3.new(x1, 0, z1), Vector3.new(x0, 0, z1) }
	for i = 0, 5 do
		local sd = Instance.new("Model")
		B.root(sd)
		B.soldier(sd, CFrame.new(), i == 0 and "#3d4a2c" or "#6b7a4f")
		sd.Parent = m
		Anim.path(sd, loop, 4.2, Y, i * 1.6)
	end
	return m
end

local function buildTnk(): Model
	local m = Instance.new("Model")
	m.Name = "Fabrica_Atividade"
	local c = center("tankfactory")
	local tk = Instance.new("Model")
	B.root(tk)
	B.tank(tk, CFrame.new(), "#5c6b4a", 0.8)
	tk.Parent = m
	local zf = c.Z + 9.6
	Anim.path(tk, { Vector3.new(c.X - 9, 0, zf), Vector3.new(c.X + 10, 0, zf), Vector3.new(c.X + 10, 0, zf + 2.6), Vector3.new(c.X - 9, 0, zf + 2.6) }, 5, Y - 0.6)
	return m
end

-- acampamento dos reforços aliados ao lado da Embaixada: barracas, bandeira azul da aliança,
-- pelotão em forma e uma fogueira
local function buildReinf(): Model
	local m = Instance.new("Model")
	m.Name = "Reforcos_Acampamento"
	local x, z = 138, 141
	B.box(m, 18, 0.2, 13, x, Y - 0.3, z, "#8a7a55", M.Ground)
	B.tent(m, x - 5, z - 3.6, 0)
	B.tent(m, x + 1.5, z - 3.6, 0)
	B.campfire(m, x + 6, z - 3)
	local pole = B.cyl(m, 0.35, 9, x - 7.6, Y, z + 4.4, "#d9d4c4", M.Metal)
	pole.CastShadow = false
	local flag = B.part(m, Vector3.new(0.12, 2.2, 3.4), CFrame.new(x - 7.6, Y + 7.8, z + 6.1), "#2f5fa8", M.Fabric)
	flag.CastShadow = false
	local stripe = B.part(m, Vector3.new(0.14, 0.5, 3.4), CFrame.new(x - 7.6, Y + 7.8, z + 6.1), "#e9b949", M.Fabric)
	stripe.CastShadow = false
	local piv = CFrame.new(x - 7.6, Y + 7.8, z + 4.4)
	Anim.sway(flag, piv, 0.25, 2.2)
	Anim.sway(stripe, piv, 0.25, 2.2)
	for r = 0, 1 do
		for c = 0, 3 do
			local sd = B.soldier(m, CFrame.new(x - 3 + c * 2.2, Y, z + 2 + r * 2.2) * CFrame.Angles(0, math.pi, 0), "#3e4f6a")
			for _, p in sd:GetChildren() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					Anim.bob(p, 0.06, 2, (r + c) * 0.7)
				end
			end
		end
	end
	return m
end

local BUILDERS = {
	reinf = { slot = "embassy", fn = buildReinf, on = function(s)
		return type(s.reinfIn) == "table" and next(s.reinfIn) ~= nil
	end },
	heal = { slot = "hospital", fn = buildHeal, on = function(s)
		return s.healQ ~= nil
	end },
	research = { slot = "lab", fn = buildResearch, on = function(s)
		return s.researchQ ~= nil
	end },
	inf = { slot = "barracks", fn = buildInf, on = function(s)
		return s.training and s.training.inf ~= nil
	end },
	tnk = { slot = "tankfactory", fn = buildTnk, on = function(s)
		return s.training and s.training.tnk ~= nil
	end },
}
local models: { [string]: Model } = {}
local shown: { [string]: boolean } = {}

-- quais cenas estão ativas agora (também usado pelos testes)
function Act.active(s): { [string]: boolean }
	local out = {}
	for key, b in BUILDERS do
		if G.lvl(s, b.slot) > 0 and b.on(s) then
			out[key] = true
		end
	end
	return out
end

function Act.update(root: Instance, s)
	local want = Act.active(s)
	for key, b in BUILDERS do
		local on = want[key] == true
		if on and not models[key] then
			models[key] = b.fn()
		end
		local m = models[key]
		if m and on ~= (shown[key] == true) then
			m.Parent = on and root or nil
		end
		shown[key] = on
	end
end

return Act
