-- 7x Kingdom — fogos de artifício baratos (peças Neon com Tween): rastro subindo, estouro em anel e
-- clarão de luz. Usados no Festival da Vitória (sobre a base) e ao abrir caixas no mapa.
local TweenService = game:GetService("TweenService")
local B = require(script.Parent:WaitForChild("Build3D"))

local F = {}
F.COLORS = { "#ffd84a", "#d9343a", "#3d8ad9", "#f2efe6", "#5ad96a", "#c94cd9", "#ff8a3a" }
F.onBurst = nil :: (() -> ())?

local function spark(parent: Instance, size: number, cf: CFrame, col: Color3): Part
	local p = B.part(parent, Vector3.new(size, size, size), cf, col, Enum.Material.Neon, Enum.PartType.Ball)
	p.CastShadow, p.CanCollide, p.CanQuery, p.CanTouch = false, false, false, false
	return p
end

-- estouro em anel no ponto (r = raio do estouro; n = faíscas)
function F.burst(parent: Instance, center: Vector3, color: (string | Color3)?, r: number?, n: number?)
	local col = if typeof(color) == "Color3" then color elseif type(color) == "string" then Color3.fromHex(color) else Color3.fromHex(F.COLORS[math.random(1, #F.COLORS)])
	local rad = r or 14
	local count = n or 16
	for i = 1, count do
		local a = i / count * math.pi * 2
		local e = (math.random() - 0.5) * 1.2
		local dir = Vector3.new(math.cos(a) * math.cos(e), math.sin(e) + 0.15, math.sin(a) * math.cos(e))
		local sp = spark(parent, rad * 0.045 + 0.2, CFrame.new(center), col)
		TweenService:Create(sp, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(center + dir * rad + Vector3.new(0, -rad * 0.3, 0)), Transparency = 1, Size = Vector3.new(0.15, 0.15, 0.15) }):Play()
		task.delay(1.5, function()
			sp:Destroy()
		end)
	end
	-- miolo que acende e apaga
	local core = spark(parent, rad * 0.25, CFrame.new(center), col)
	core.Transparency = 0.2
	TweenService:Create(core, TweenInfo.new(0.5), { Size = Vector3.new(rad * 0.6, rad * 0.6, rad * 0.6), Transparency = 1 }):Play()
	local light = Instance.new("PointLight")
	light.Color = col
	light.Range = rad * 3
	light.Brightness = 3
	light.Parent = core
	task.delay(0.6, function()
		core:Destroy()
	end)
	if F.onBurst then
		F.onBurst()
	end
end

-- rojão: sobe do chão até o ponto e estoura
function F.rocket(parent: Instance, from: Vector3, to: Vector3, color: (string | Color3)?, r: number?, delay: number?)
	task.delay(delay or 0, function()
		if not parent.Parent then
			return
		end
		local col = if typeof(color) == "Color3" then color elseif type(color) == "string" then Color3.fromHex(color) else Color3.fromHex(F.COLORS[math.random(1, #F.COLORS)])
		local trail = spark(parent, 0.5, CFrame.new(from), col)
		local up = TweenService:Create(trail, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(to) })
		up:Play()
		up.Completed:Connect(function()
			trail:Destroy()
			F.burst(parent, to, col, r)
		end)
	end)
end

return F
