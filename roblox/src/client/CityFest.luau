-- 7x Kingdom — Festival da Vitória na base: enquanto o festival está aberto, cachos de balões coloridos
-- flutuam sobre o QG e fogos de artifício estouram no céu de tempos em tempos (de dia e de noite).
-- Cada rojão solto pelo jogador faz uma salva na cor do prêmio; a Grande Final faz um show maior.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Fireworks = require(script.Parent:WaitForChild("Fireworks"))
local M = Enum.Material

local F = {}
local folder: Folder? = nil
local deco: Model? = nil
local center = Vector3.new(88, 0, 92) -- meio da base (o QG fica perto)
local on = false
local BALLOON = { "#d9343a", "#ffd84a", "#3d8ad9", "#5ad96a", "#c94cd9", "#ff8a3a", "#f2efe6" }

-- cacho de balões amarrados num poste com fita (balançam devagar)
local function cluster(m: Model, base: Vector3, seed: number)
	B.part(m, Vector3.new(0.5, 9, 0.5), CFrame.new(base + Vector3.new(0, 4.5, 0)), "#e9b949", M.Metal)
	B.part(m, Vector3.new(1.6, 0.5, 1.6), CFrame.new(base + Vector3.new(0, 0.25, 0)), "#8a6a2a", M.Metal)
	for i = 1, 5 do
		local a = (i + seed) * 1.26
		local off = Vector3.new(math.cos(a) * 1.6, 13 + (i % 3) * 1.4, math.sin(a) * 1.6)
		local col = BALLOON[(i + seed) % #BALLOON + 1]
		local b = B.part(m, Vector3.new(2.6, 2.6, 2.6), CFrame.new(base + off), col, M.SmoothPlastic, Enum.PartType.Ball)
		b.CastShadow = false
		local len = (off - Vector3.new(0, 9, 0)).Magnitude
		local str = B.part(m, Vector3.new(0.08, 0.08, len), CFrame.lookAt(base + Vector3.new(0, 9, 0):Lerp(off, 0.5), base + off), "#f3ecd6", M.Fabric)
		str.CastShadow = false
		Anim.sway(b, CFrame.new(base + Vector3.new(0, 9, 0)), 0.08, 0.9, i + seed)
		Anim.sway(str, CFrame.new(base + Vector3.new(0, 9, 0)), 0.08, 0.9, i + seed)
	end
	-- bandeirolas penduradas entre o poste e o chão
	for k = 0, 5 do
		local f = k / 6
		local p = base + Vector3.new(f * 6, 8.5 - f * 7 + math.sin(f * math.pi) * -1.2, 0)
		local fl = B.wedge(m, Vector3.new(0.1, 1, 0.8), CFrame.new(p) * CFrame.Angles(math.pi, math.pi / 2, 0), BALLOON[(k + seed) % #BALLOON + 1], M.Fabric)
		fl.CastShadow = false
	end
end

function F.init(cityRoot: Instance, hqPos: Vector3?)
	local f = Instance.new("Folder")
	f.Name = "Festival"
	f.Parent = cityRoot
	folder = f
	if hqPos then
		center = hqPos
	end
	-- fogos de tempos em tempos enquanto o festival está aberto e a base aparece
	task.spawn(function()
		while true do
			task.wait(2.4 + math.random() * 2.2)
			local fd = folder
			if on and fd and cityRoot.Parent and #fd:GetChildren() < 90 then
				local c = center + Vector3.new((math.random() - 0.5) * 120, 0, (math.random() - 0.5) * 120)
				Fireworks.rocket(fd, Vector3.new(c.X, 2, c.Z), Vector3.new(c.X, 48 + math.random() * 22, c.Z))
			end
		end
	end)
end

function F.update(s, hqPos: Vector3?)
	local now = G.festOn() and G.castle(s) >= G.EvData.FEST_HQ
	if now == on then
		return
	end
	on = now
	if hqPos then
		center = Vector3.new(hqPos.X, 0, hqPos.Z)
	end
	if deco then
		deco:Destroy()
		deco = nil
	end
	if on and folder then
		local m = Instance.new("Model")
		m.Name = "EnfeitesFestival"
		m:SetAttribute("Tap", "fest")
		cluster(m, center + Vector3.new(-16, 0, 18), 0)
		cluster(m, center + Vector3.new(18, 0, 16), 2)
		cluster(m, center + Vector3.new(16, 0, -18), 4)
		m.Parent = folder
		deco = m
	end
end
F.isOn = function(): boolean
	return on
end

-- salva de fogos (rojão do jogador): big = Grande Final
function F.show(col: string?, big: boolean?)
	local fd = folder
	if not fd then
		return
	end
	local n = big and 9 or 3
	for i = 1, n do
		local c = center + Vector3.new((i - (n + 1) / 2) * 12, 0, (math.random() - 0.5) * 30)
		local c2 = if big and i % 2 == 0 then nil else col
		Fireworks.rocket(fd, Vector3.new(center.X, 2, center.Z), Vector3.new(c.X, 52 + (i % 3) * 8, c.Z), c2, big and 20 or 16, (i - 1) * 0.22)
	end
end

return F
