-- 7x Kingdom — o Pombo-Correio em 3D: um pombo gordinho de desenho (cabeção, pescoço furta-cor, tubinho
-- vermelho da mensagem na perna) rodeando o QG enquanto a carta está esperando. As asas batem, ele balança
-- no voo e um envelope dourado pisca em cima. Tocar nele abre o painel (Tap = "pigeon").
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local Pigeon = {}
local M = Enum.Material
local R, H, SPEED = 26, 34, 0.32 -- raio do círculo, altura e velocidade (rad/s)
local model: Model? = nil

-- pombo com a frente para -Z, centro do corpo na origem
local function build(parent: Instance, center: Vector3)
	local m = Instance.new("Model")
	m.Name = "PomboCorreio"
	m:SetAttribute("Tap", "pigeon")
	local parts: { { p: BasePart, off: CFrame, wing: number? } } = {}
	local function add(p: BasePart, off: CFrame, wing: number?)
		p.CastShadow = false
		table.insert(parts, { p = p, off = off, wing = wing })
	end
	local GREY, LIGHT, DARK = "#c9ced6", "#eef0f3", "#8d95a1"
	add(B.part(m, Vector3.new(2.4, 2.4, 2.4), CFrame.new(), GREY, M.SmoothPlastic, Enum.PartType.Ball), CFrame.new())
	add(B.part(m, Vector3.new(1.9, 1.9, 1.9), CFrame.new(), LIGHT, M.SmoothPlastic, Enum.PartType.Ball), CFrame.new(0, -0.35, -0.35)) -- peito claro
	add(B.part(m, Vector3.new(1.3, 1.3, 1.3), CFrame.new(), "#5aa58a", M.SmoothPlastic, Enum.PartType.Ball), CFrame.new(0, 0.85, -0.95)) -- pescoço furta-cor
	add(B.part(m, Vector3.new(1.6, 1.6, 1.6), CFrame.new(), GREY, M.SmoothPlastic, Enum.PartType.Ball), CFrame.new(0, 1.45, -1.25)) -- cabeção
	for _, sx in { -1, 1 } do
		add(B.part(m, Vector3.new(0.5, 0.5, 0.5), CFrame.new(), "#ffffff", M.SmoothPlastic, Enum.PartType.Ball), CFrame.new(sx * 0.55, 1.65, -1.75))
		add(B.part(m, Vector3.new(0.28, 0.28, 0.28), CFrame.new(), "#1a1a1a", M.SmoothPlastic, Enum.PartType.Ball), CFrame.new(sx * 0.6, 1.68, -1.95))
	end
	add(B.wedge(m, Vector3.new(0.35, 0.3, 0.7), CFrame.new(), "#f0a03a", M.SmoothPlastic), CFrame.new(0, 1.3, -2.25) * CFrame.Angles(0, math.pi, 0)) -- bico
	add(B.part(m, Vector3.new(0.45, 0.25, 0.45), CFrame.new(), "#e8b6c0", M.SmoothPlastic, Enum.PartType.Ball), CFrame.new(0, 1.55, -2.1)) -- narina
	-- cauda em leque
	add(B.wedge(m, Vector3.new(1.4, 0.3, 1.6), CFrame.new(), DARK, M.SmoothPlastic), CFrame.new(0, 0.1, 1.7) * CFrame.Angles(0.2, 0, 0))
	-- tubinho vermelho com a mensagem preso na perna, com aro dourado
	add(B.part(m, Vector3.new(0.9, 0.4, 0.4), CFrame.new(), "#c0392b", M.SmoothPlastic, Enum.PartType.Cylinder), CFrame.new(0.3, -1.25, 0.1) * CFrame.Angles(0, math.pi / 2, 0))
	add(B.part(m, Vector3.new(0.15, 0.46, 0.46), CFrame.new(), "#e2b33a", M.Metal, Enum.PartType.Cylinder), CFrame.new(0.3, -1.25, 0.1) * CFrame.Angles(0, math.pi / 2, 0))
	for _, sx in { -1, 1 } do
		add(B.part(m, Vector3.new(0.18, 0.7, 0.18), CFrame.new(), "#f08a5a", M.SmoothPlastic), CFrame.new(sx * 0.4, -1.3, 0.2))
	end
	-- asas (giram em volta da junta no ombro); ponta mais escura
	for _, sx in { -1, 1 } do
		add(B.part(m, Vector3.new(2.6, 0.22, 1.5), CFrame.new(), GREY, M.SmoothPlastic), CFrame.new(sx * 1.3, 0, 0), sx)
		add(B.part(m, Vector3.new(0.9, 0.24, 1.2), CFrame.new(), DARK, M.SmoothPlastic), CFrame.new(sx * 2.4, 0, 0.15), sx)
	end
	-- envelope dourado brilhando em cima (mostra que tem carta para pegar)
	local env = B.part(m, Vector3.new(1.4, 1, 0.15), CFrame.new(), "#ffd86a", M.Neon)
	add(env, CFrame.new(0, 3.6, 0))
	-- lacre vermelho dos dois lados (gira junto com o envelope)
	for _, sz in { -1, 1 } do
		local seal = B.part(m, Vector3.new(0.4, 0.4, 0.4), CFrame.new(), "#c0392b", M.SmoothPlastic, Enum.PartType.Ball)
		seal.CastShadow = false
		local rel = CFrame.new(0, 0, sz * 0.1)
		Anim.add(seal, function(t: number)
			return env.CFrame * rel
		end)
	end
	local root = parts[1].p
	m.PrimaryPart = root
	-- caminho: círculo em volta do QG, balançando para cima e para baixo; asas batendo
	local ph = math.random() * 6
	local function pose(t: number): CFrame
		local a = t * SPEED + ph
		local pos = center + Vector3.new(math.cos(a) * R, H + math.sin(t * 1.3) * 1.6, math.sin(a) * R)
		local ahead = center + Vector3.new(math.cos(a + 0.1) * R, H, math.sin(a + 0.1) * R)
		return CFrame.lookAt(pos, Vector3.new(ahead.X, pos.Y, ahead.Z)) * CFrame.Angles(0, 0, -0.25) -- inclina para dentro da curva
	end
	for _, e in parts do
		local off, wing = e.off, e.wing
		if wing then
			local joint = CFrame.new(wing * 0.9, 0.2, 0)
			local rel = joint:Inverse() * off
			Anim.add(e.p, function(t: number)
				return pose(t) * joint * CFrame.Angles(0, 0, wing * math.sin(t * 9 + ph) * 0.7) * rel
			end)
		elseif e.p == env then
			Anim.add(e.p, function(t: number)
				local base = pose(t)
				return CFrame.new((base * off).Position) * CFrame.Angles(0, t * 2, 0)
			end)
		else
			Anim.add(e.p, function(t: number)
				return pose(t) * off
			end)
		end
		e.p.CFrame = pose(0) * off
	end
	local sp = Instance.new("Sparkles")
	sp.SparkleColor = Color3.fromHex("#ffe69a")
	sp.Parent = env
	m.Parent = parent
	return m
end

-- a cada estado: o pombo aparece quando a carta está esperando e some quando é pega ou ele vai embora
function Pigeon.update(s, parent: Instance?, hq: Vector3?)
	local want = s ~= nil and parent ~= nil and hq ~= nil and G.pigeonReady(s)
	if want and not model then
		model = build(parent :: Instance, hq :: Vector3)
	elseif not want and model then
		model:Destroy()
		model = nil
	end
end

function Pigeon.model(): Model?
	return model
end

return Pigeon
