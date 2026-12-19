-- 7x Kingdom — Apoio Aéreo no mapa-múndi: três aviões em V saem da sua base, soltam bombas sobre o
-- acampamento e seguem viagem; o alvo fica com crateras e fumaça enquanto o efeito dura.
local TweenService = game:GetService("TweenService")
local B = require(script.Parent:WaitForChild("Build3D"))
local M = Enum.Material

return function(World: any, folder: Instance)
	local Fx = {}

	-- crateras, terra revirada e fumaça subindo (dentro do modelo do acampamento)
	function Fx.craters(m: Instance, p: Vector3)
		for i, c in { { -5.2, 3.4, 3.0 }, { 4.6, -4.2, 2.6 }, { 5.4, 4.4, 2.0 }, { -4.2, -5.0, 2.2 } } do
			local r = c[3]
			local rim = B.part(m, Vector3.new(0.5, r * 2 + 0.8, r * 2 + 0.8), CFrame.new(p.X + c[1], 0.1, p.Z + c[2]) * CFrame.Angles(0, 0, math.pi / 2), "#8a6a42", M.Ground, Enum.PartType.Cylinder)
			rim.CastShadow = false
			local hole = B.part(m, Vector3.new(0.55, r * 2, r * 2), CFrame.new(p.X + c[1], 0.12, p.Z + c[2]) * CFrame.Angles(0, 0, math.pi / 2), "#2b2117", M.Ground, Enum.PartType.Cylinder)
			hole.CastShadow = false
			if i <= 2 then
				-- fogo ainda aceso no fundo da cratera
				for j = 0, 2 do
					local fl = B.part(m, Vector3.new(0.7, 1.2 + j * 0.4, 0.7), CFrame.new(p.X + c[1] + (j - 1) * 0.6, 0.6 + j * 0.2, p.Z + c[2] + (j % 2) * 0.5), j == 1 and "#ffd34a" or "#ff7a2a", M.Neon)
					fl.CastShadow = false
				end
				local smk = Instance.new("Smoke")
				smk.Color = Color3.fromHex("#4a4a4a")
				smk.Opacity = 0.35
				smk.RiseVelocity = 3
				smk.Size = 3
				smk.Parent = hole
			end
		end
		-- estacas tortas e uma caixa estourada
		B.part(m, Vector3.new(0.3, 2.4, 0.3), CFrame.new(p.X - 4.4, 1, p.Z + 0.4) * CFrame.Angles(0.5, 0, 0.3), "#3a2a1a", M.Wood)
		B.part(m, Vector3.new(1.2, 0.5, 1), CFrame.new(p.X + 4.6, 0.3, p.Z - 0.8) * CFrame.Angles(0.2, 0.7, 0.4), "#6b4a2a", M.WoodPlanks)
	end

	local function plane(): Model
		local pl = B.plane(folder, "#5d6b4a")
		return pl
	end

	-- voo da base até o alvo; bombas caem perto do alvo e explodem
	function Fx.strike(x: number, y: number, from: Vector3?)
		local target = World.tilePos(x, y)
		local home = from or (target + Vector3.new(-80, 0, 40))
		local dir = Vector3.new(target.X - home.X, 0, target.Z - home.Z)
		if dir.Magnitude < 1 then
			dir = Vector3.new(1, 0, 0)
		end
		dir = dir.Unit
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local alt = 34
		local start = home - dir * 20 + Vector3.new(0, alt, 0)
		local over = target + Vector3.new(0, alt, 0)
		local away = target + dir * 90 + Vector3.new(0, alt + 14, 0)
		local dist = (over - start).Magnitude
		local t1 = math.clamp(dist / 45, 1.6, 5)
		for k, off in { Vector3.zero, side * 7 - dir * 6, -side * 7 - dir * 6 } do
			local pl = plane()
			local a, b, c = start + off, over + off, away + off
			pl:PivotTo(CFrame.lookAt(a, b))
			local cv = Instance.new("CFrameValue")
			cv.Value = pl:GetPivot()
			cv.Changed:Connect(function(v)
				if pl.Parent then
					pl:PivotTo(v)
				end
			end)
			local tw = TweenService:Create(cv, TweenInfo.new(t1, Enum.EasingStyle.Linear), { Value = CFrame.lookAt(b, c) })
			tw:Play()
			task.delay(t1, function()
				-- bombas: caem com um leve atraso entre si
				for i = 0, 1 do
					local land = target + off * 0.45 + dir * (i * 4 - 2)
					local bomb = B.part(folder, Vector3.new(0.7, 1.6, 0.7), CFrame.new(b + Vector3.new(0, -1.5, 0)), "#2a2a2a", M.Metal, Enum.PartType.Cylinder)
					bomb.CastShadow = false
					TweenService:Create(bomb, TweenInfo.new(0.9 + i * 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = land + Vector3.new(0, 1, 0) }):Play()
					task.delay(0.9 + i * 0.2, function()
						bomb:Destroy()
						World.boom(land)
					end)
				end
				TweenService:Create(cv, TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = CFrame.lookAt(c, c + (c - b)) }):Play()
				task.delay(2.3, function()
					pl:Destroy()
					cv:Destroy()
				end)
			end)
			local _ = k
		end
	end

	World.airStrike = Fx.strike
	return Fx
end
