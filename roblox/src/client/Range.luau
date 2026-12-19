-- 7x Kingdom — Campo de Tiro de Artilharia em 3D (cenário próprio, longe da base)
-- O servidor já calculou onde o tiro cai; aqui o projétil só refaz o mesmo arco na tela.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Units = require(script.Parent:WaitForChild("Units"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local Range = {}
local O = Vector3.new(-3000, 0, 3000)
Range.O = O
local M = Enum.Material
local gui = Players.LocalPlayer:WaitForChild("PlayerGui")

local folder: Model? = nil
local target: Model? = nil
local windNow = 0
local labels: { BillboardGui } = {}
Range.onBoom = nil :: (() -> ())?

local function sign(adornee: BasePart, text: string, color: string, offY: number, w: number): (BillboardGui, TextLabel)
	local b = Instance.new("BillboardGui")
	b.Adornee = adornee
	b.Size = UDim2.fromOffset(w, 24)
	b.StudsOffsetWorldSpace = Vector3.new(0, offY, 0)
	b.LightInfluence = 0
	b.MaxDistance = 400
	b.ResetOnSpawn = false
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = Color3.fromHex("#1d2117")
	l.BackgroundTransparency = 0.25
	l.Text = text
	l.TextColor3 = Color3.fromHex(color)
	l.Font = Enum.Font.BuilderSansBold
	l.TextSize = 14
	l.Parent = b
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 6)
	cr.Parent = l
	b.Parent = gui
	table.insert(labels, b)
	return b, l
end

local function build()
	if folder and folder.Parent then
		return
	end
	local m = Instance.new("Model")
	m.Name = "CampoDeTiro"
	-- campo, pista de terra batida e barranco no fim
	B.box(m, 320, 1, 120, O.X + 120, -1, O.Z, "#6f8f45", M.Grass)
	B.box(m, 250, 0.1, 16, O.X + 115, 0, O.Z, "#8f7f55", M.Ground)
	B.box(m, 12, 8, 60, O.X + 250, 0, O.Z, "#7a6a48", M.Ground)
	-- marcos de distância a cada 20 m
	for d = 20, 220, 20 do
		local post = B.box(m, 0.4, 2.4, 0.4, O.X + d, 0, O.Z - 9, "#f3ecd6", M.Wood)
		B.box(m, 1.6, 0.9, 0.15, O.X + d, 2.4, O.Z - 9, d % 100 == 0 and "#c8322b" or "#f3ecd6", M.Wood)
		sign(post, d .. " m", "#f3ecd6", 3.6, 56)
	end
	-- posição da bateria: obuseiro, sacos de areia, caixas de munição e a guarnição
	local gun = Units.build(m, "art", 2)
	gun:PivotTo(CFrame.new(O))
	for i = 0, 8 do
		local a = math.pi * 0.55 + i / 8 * math.pi * 0.9
		B.box(m, 2.2, 0.9, 1.2, O.X - 1 + math.cos(a) * 6, 0, O.Z + math.sin(a) * 6, "#c9b98a", M.Fabric, -a)
		B.box(m, 2.2, 0.9, 1.2, O.X - 1 + math.cos(a) * 6, 0.9, O.Z + math.sin(a) * 6, "#bfae7e", M.Fabric, -a + 0.1)
	end
	B.crates(m, O.X - 5, O.Z + 4, 3, 7)
	B.soldier(m, CFrame.new(O.X - 3, 0, O.Z - 2.5) * CFrame.Angles(0, -math.pi / 2, 0), "#5b6b3a")
	B.soldier(m, CFrame.new(O.X - 4.5, 0, O.Z + 2) * CFrame.Angles(0, -math.pi / 2, 0), "#5b6b3a")
	-- torre do observador com binóculo
	B.box(m, 4, 0.4, 4, O.X + 6, 7, O.Z + 22, "#6b4a2a", M.Wood)
	for _, c in { { -1.7, -1.7 }, { 1.7, -1.7 }, { -1.7, 1.7 }, { 1.7, 1.7 } } do
		B.box(m, 0.4, 7, 0.4, O.X + 6 + c[1], 0, O.Z + 22 + c[2], "#5a4128", M.Wood)
	end
	B.soldier(m, CFrame.new(O.X + 6, 7.4, O.Z + 22) * CFrame.Angles(0, -math.pi / 2, 0), "#6b5a3a")
	B.flag(m, O.X + 7.6, 7.4, O.Z + 23.6, 4, "#c8322b")
	-- biruta (mostra o vento do tiro)
	B.cyl(m, 0.3, 7, O.X + 8, 0, O.Z - 12, "#d0d0d0", M.Metal)
	local sk = B.part(m, Vector3.new(4, 1.2, 1.2), CFrame.new(), "#ff7a2a", M.Fabric, Enum.PartType.Cylinder)
	sk.CastShadow = false
	Anim.add(sk, function(t: number)
		local dir = windNow >= 0 and 1 or -1
		local droop = 0.5 - math.min(1, math.abs(windNow) / Data.RANGE_WIND) * 0.45
		return CFrame.new(O.X + 8 + dir * 2, 6.6 - droop * 1.5, O.Z - 12) * CFrame.Angles(0, math.sin(t * 3) * 0.15, -dir * droop)
	end)
	-- árvores nas laterais
	for i = 0, 22 do
		local x = O.X - 20 + i * 12
		B.tree(m, x, O.Z + 34 + (i % 3) * 5, 7 + (i % 4), i % 2 == 0)
		B.tree(m, x + 6, O.Z - 36 - (i % 3) * 4, 6 + (i % 5), i % 3 == 0)
	end
	-- alvo: anéis no chão e uma tábua pintada em pé
	local tg = Instance.new("Model")
	tg.Name = "Alvo"
	for k, r in { { 16, "#f3ecd6" }, { 11, "#c8322b" }, { 6, "#f3ecd6" }, { 2.4, "#c8322b" } } do
		local ring = B.part(tg, Vector3.new(0.12 + k * 0.02, r[1], r[1]), CFrame.new(0, 0.06 + k * 0.01, 0) * CFrame.Angles(0, 0, math.pi / 2), r[2], M.SmoothPlastic, Enum.PartType.Cylinder)
		ring.CastShadow = false
	end
	B.box(tg, 0.3, 4, 4, 2, 0, 9, "#f3ecd6", M.Wood)
	B.cylH(tg, 3, 0.34, CFrame.new(1.9, 2, 9), "#c8322b")
	B.flag(tg, -3, 0, 9.5, 6, "#c8322b")
	tg.WorldPivot = CFrame.new()
	tg.Parent = m
	target = tg
	m.Parent = workspace
	folder = m
end

function Range.setTarget(dist: number, wind: number)
	build()
	windNow = wind
	if target then
		target:PivotTo(CFrame.new(O + Vector3.new(dist, 0, 0)))
	end
end

local function boom(pos: Vector3)
	if Range.onBoom then
		Range.onBoom()
	end
	local f = folder :: Model
	local fire = B.part(f, Vector3.new(2, 2, 2), CFrame.new(pos + Vector3.new(0, 1.5, 0)), "#ffb347", M.Neon, Enum.PartType.Ball)
	fire.CastShadow = false
	TweenService:Create(fire, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(11, 11, 11), Transparency = 1, Color = Color3.fromHex("#ff5a2a") }):Play()
	local smk = B.part(f, Vector3.new(4, 4, 4), CFrame.new(pos + Vector3.new(0, 2, 0)), "#5a5650", M.SmoothPlastic, Enum.PartType.Ball)
	smk.CastShadow = false
	smk.Transparency = 0.15
	TweenService:Create(smk, TweenInfo.new(2.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(14, 14, 14), Transparency = 1, Position = pos + Vector3.new(0, 11, 0) }):Play()
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local clod = B.box(f, 0.7, 0.7, 0.7, pos.X, 0.6, pos.Z, "#6a5a3a", M.Ground)
		TweenService:Create(clod, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos + Vector3.new(math.cos(a) * 6, 3 + (i % 3) * 2, math.sin(a) * 6), Transparency = 1 }):Play()
		task.delay(1, function()
			clod:Destroy()
		end)
	end
	-- cratera que fica no chão
	local cr = B.part(f, Vector3.new(0.1, 4, 4), CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), "#4a3f2c", M.Ground, Enum.PartType.Cylinder)
	cr.CastShadow = false
	task.delay(2.5, function()
		fire:Destroy()
		smk:Destroy()
	end)
end

-- refaz o tiro do servidor; devolve quanto tempo a cena dura e a função de câmera
function Range.fire(fx): (number, (number) -> CFrame, number)
	Range.setTarget(fx.dist, fx.wind)
	local f = folder :: Model
	for _, l in labels do
		if l.Name == "Queda" then
			l:Destroy()
		end
	end
	local a = math.rad(fx.angle)
	local v, g, w = fx.power, Data.RANGE_G, fx.wind
	local T = fx.T or (2 * v * math.sin(a) / g)
	local speed = math.max(1, T / 4) -- voos longos andam mais rápido na tela
	local flight = T / speed
	local muzzle = O + Vector3.new(3.2, 2.2, 0)
	local function at(t: number): Vector3
		return muzzle + Vector3.new(v * math.cos(a) * t + 0.5 * w * t * t, v * math.sin(a) * t - 0.5 * g * t * t, 0)
	end
	local land = O + Vector3.new(fx.x, 0, 0)
	-- clarão na boca do canhão
	if Range.onBoom then
		Range.onBoom()
	end
	local flash = B.part(f, Vector3.new(1.5, 1.5, 1.5), CFrame.new(muzzle), "#ffd27a", M.Neon, Enum.PartType.Ball)
	flash.CastShadow = false
	TweenService:Create(flash, TweenInfo.new(0.35), { Size = Vector3.new(6, 6, 6), Transparency = 1 }):Play()
	local shell = B.part(f, Vector3.new(0.9, 0.9, 0.9), CFrame.new(muzzle), "#2a2a26", M.Metal, Enum.PartType.Ball)
	shell.CastShadow = false
	local glow = B.part(f, Vector3.new(0.5, 0.5, 0.5), CFrame.new(muzzle), "#ffb347", M.Neon, Enum.PartType.Ball)
	glow.CastShadow = false
	local el, lastTrail, done = -1.1, 0, false
	local conn
	conn = RunService.Heartbeat:Connect(function(dt: number)
		el += math.min(dt, 0.1)
		local tt = math.min(T, el * speed)
		local p = at(tt)
		if tt >= T then
			p = Vector3.new(land.X, 0.5, land.Z)
		end
		shell.CFrame = CFrame.new(p)
		local vel = Vector3.new(v * math.cos(a) + w * tt, v * math.sin(a) - g * tt, 0)
		glow.CFrame = CFrame.new(p - vel.Unit * 0.6)
		-- rastro de fumaça
		if el - lastTrail > 0.06 and not done then
			lastTrail = el
			local puff = B.part(f, Vector3.new(0.6, 0.6, 0.6), CFrame.new(p), "#d9d6cc", M.SmoothPlastic, Enum.PartType.Ball)
			puff.CastShadow = false
			puff.Transparency = 0.35
			TweenService:Create(puff, TweenInfo.new(1.6), { Size = Vector3.new(2.4, 2.4, 2.4), Transparency = 1 }):Play()
			task.delay(1.7, function()
				puff:Destroy()
			end)
		end
		if tt >= T and not done then
			done = true
			shell:Destroy()
			glow:Destroy()
			flash:Destroy()
			boom(land)
			local col = fx.pts >= 3 and "#e9b949" or (fx.pts > 0 and "#9fe08a" or "#ffb3a7")
			local mark = B.part(f, Vector3.new(0.2, 0.2, 0.2), CFrame.new(land + Vector3.new(0, 1, 0)), "#ffffff")
			mark.Transparency = 1
			local b = sign(mark, fx.msg .. "  ·  " .. fx.label .. (fx.pts > 0 and ("  +" .. fx.pts) or ""), col, 9, 240)
			b.Name = "Queda"
			conn:Disconnect()
		end
	end)
	local dur = 1.1 + flight + 3
	local side = Vector3.new(0, 0, 1)
	local function camFn(t: number): CFrame
		local fl = t - 1.1
		if fl < 0 then
			-- atrás do canhão, olhando o alvo
			return CFrame.lookAt(O + Vector3.new(-14, 6, 5), O + Vector3.new(40, 6, 0))
		end
		local tt = math.min(T, fl * speed)
		local p = at(tt)
		if tt >= T then
			-- depois da queda: perto do ponto de impacto e do alvo
			local mid = O + Vector3.new((fx.x + fx.dist) / 2, 0, 0)
			return CFrame.lookAt(mid + Vector3.new(-18, 16, 34), mid + Vector3.new(0, 1, 0))
		end
		local back = 16 + p.Y * 0.2
		return CFrame.lookAt(p + side * back + Vector3.new(-10, 3, 0), p + Vector3.new(4, -1, 0))
	end
	return dur, camFn, 1.1 + flight
end

return Range
