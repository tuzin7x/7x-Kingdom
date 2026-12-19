-- 7x Kingdom — Caça aos Submarinos em 3D (cenário próprio, longe da base): mar aberto com o quadriculado
-- de boias, o nosso destróier em primeiro plano com duas torres que miram, o traçador do projétil em arco
-- e o resultado que o servidor confirmou: coluna de água (água), fogo e fumaça (casco atingido) ou o
-- navio inteiro aparecendo e afundando de lado. No fim, os navios que escaparam aparecem como sombras.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local SD = require(Shared:WaitForChild("SeaData"))
local U = require(Shared:WaitForChild("Util"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Cam = require(script.Parent:WaitForChild("Cam"))

local Sea = {}
local M = Enum.Material
local O = Vector3.new(3000, 0, -3000)
local CELL = 11
local W, H = SD.SEA_W, SD.SEA_H
local NEAR = O.Z - 30 -- borda de perto do quadriculado
Sea.O = O
Sea.CELL = CELL
Sea.CAM = CFrame.lookAt(O + Vector3.new(0, 74, 36), Vector3.new(O.X, 0, NEAR - H * CELL / 2 - 4))
Sea.FOV = 58
Sea.onShot = nil :: (() -> ())?
Sea.onSplash = nil :: (() -> ())?
Sea.onHit = nil :: (() -> ())?
Sea.onSink = nil :: (() -> ())?

local folder: Model? = nil
local marks: Model? = nil
local shown: { [number]: string } = {}
local reticle: BasePart? = nil
type Turret = { pivot: CFrame, parts: { { p: BasePart, off: CFrame } }, yaw: number, muzzle: Vector3 }
local turrets: { Turret } = {}

-- centro de uma casa (i de 1 a W*H; linha 0 é a do fundo)
function Sea.cellPos(i: number): Vector3
	local x, y = (i - 1) % W, (i - 1) // W
	return Vector3.new(O.X + (x - (W - 1) / 2) * CELL, 0, NEAR - CELL / 2 - (H - 1 - y) * CELL)
end
-- toque na tela → casa do mar (ou nil)
function Sea.cellAt(screen: Vector2): number?
	local cam = workspace.CurrentCamera
	local ray = cam:ScreenPointToRay(screen.X, screen.Y)
	if ray.Direction.Y >= -1e-4 then
		return nil
	end
	local t = -ray.Origin.Y / ray.Direction.Y
	local p = ray.Origin + ray.Direction * t
	local x = math.floor((p.X - O.X) / CELL + W / 2)
	local y = H - 1 - math.floor((NEAR - p.Z) / CELL)
	if x < 0 or x >= W or y < 0 or y >= H then
		return nil
	end
	return y * W + x + 1
end

-- nosso destróier, de lado para o quadriculado, com torre de proa e de popa
local function destroyer(m: Model, base: CFrame)
	local hull, deck, dark = "#6f7a82", "#8a8f86", "#3c4248"
	B.part(m, Vector3.new(30, 3.2, 4.6), base * CFrame.new(0, 0.6, 0), hull, M.Metal)
	B.part(m, Vector3.new(4.6, 3.2, 3.4), base * CFrame.new(-17.2, 0.6, 0) * CFrame.Angles(0, math.pi / 2, 0), hull, M.Metal, Enum.PartType.Wedge)
	B.part(m, Vector3.new(30.4, 0.25, 4.8), base * CFrame.new(-0.2, -0.9, 0), "#8a2a22", M.Metal)
	B.part(m, Vector3.new(29, 0.2, 4.2), base * CFrame.new(0, 2.3, 0), deck, M.WoodPlanks)
	-- ponte, chaminés e mastro
	B.part(m, Vector3.new(5, 3, 3.4), base * CFrame.new(-5, 3.9, 0), "#9aa1a6", M.Metal)
	B.part(m, Vector3.new(4.4, 1, 3.6), base * CFrame.new(-5.3, 5.9, 0), "#7d858b", M.Metal)
	for k = 0, 2 do
		B.part(m, Vector3.new(0.9, 0.5, 0.08), base * CFrame.new(-7.6, 5.0, -1.2 + k * 1.2) * CFrame.Angles(0, math.pi / 2, 0), "#1c2228", M.Glass)
	end
	for _, x in { 1.5, 5.5 } do
		B.cyl(m, 2.2, 4.2, 0, 0, 0, dark, M.Metal).CFrame = base * CFrame.new(x, 4.4, 0) * CFrame.Angles(0, 0, math.pi / 2)
		B.cyl(m, 2.3, 0.4, 0, 0, 0, "#1e1e1e", M.Metal).CFrame = base * CFrame.new(x, 6.5, 0) * CFrame.Angles(0, 0, math.pi / 2)
	end
	B.part(m, Vector3.new(0.3, 9, 0.3), base * CFrame.new(-3, 7, 0), dark, M.Metal)
	B.part(m, Vector3.new(0.2, 0.2, 4), base * CFrame.new(-3, 10, 0), dark, M.Metal)
	B.flag(m, (base * CFrame.new(-3, 11.5, 0)).X, (base * CFrame.new(-3, 11.5, 0)).Y - 2, (base * CFrame.new(-3, 11.5, 0)).Z, 2, "#e9b949")
	-- cargas de profundidade na popa e botes
	for k = 0, 3 do
		B.cylH(m, 0.8, 1.1, base * CFrame.new(13.5, 2.9, -1.2 + k * 0.8), dark, M.Metal)
	end
	B.part(m, Vector3.new(3, 0.8, 1.2), base * CFrame.new(-1, 3, 2.1), "#d8d2c0", M.Wood)
	-- torres
	for _, x in { -11.5, 9 } do
		local pivot = base * CFrame.new(x, 2.4, 0)
		local parts = {}
		local function tp(p: BasePart)
			table.insert(parts, { p = p, off = pivot:ToObjectSpace(p.CFrame) })
		end
		tp(B.part(m, Vector3.new(2.8, 1.4, 2.8), pivot * CFrame.new(0, 0.7, 0), "#7d858b", M.Metal))
		tp(B.part(m, Vector3.new(2.4, 0.6, 2.2), pivot * CFrame.new(0, 1.6, 0.1), "#6c747a", M.Metal))
		tp(B.part(m, Vector3.new(0.32, 0.32, 4), pivot * CFrame.new(0, 0.9, -3), dark, M.Metal))
		table.insert(turrets, { pivot = pivot, parts = parts, yaw = 0, muzzle = (pivot * CFrame.new(0, 0.9, -5)).Position })
	end
	-- marinheiros no convés
	for k, x in { -8, 3, 11 } do
		B.soldier(m, base * CFrame.new(x, 2.4, 1.4) * CFrame.Angles(0, k, 0), "#e8e4da")
	end
end

local function aim(target: Vector3)
	for _, t in turrets do
		local d = target - t.pivot.Position
		local lp = t.pivot:ToObjectSpace(CFrame.new(t.pivot.Position + d)).Position
		t.yaw = math.atan2(-lp.X, -lp.Z)
		local cf = t.pivot * CFrame.Angles(0, t.yaw, 0)
		for _, e in t.parts do
			e.p.CFrame = cf * e.off
		end
		t.muzzle = (cf * CFrame.new(0, 0.9, -5)).Position
	end
end

function Sea.build()
	if folder and folder.Parent then
		return
	end
	turrets = {}
	local m = Instance.new("Model")
	m.Name = "CacaSubmarinos"
	-- mar, costa ao longe com farol e nuvens
	local water = B.box(m, 700, 1, 520, O.X, -1, O.Z - 120, "#2d5a74", M.SmoothPlastic)
	water.Reflectance = 0.08
	B.box(m, 700, 6, 40, O.X, -2, O.Z - 380, "#7f8f5a", M.Grass)
	for k = 0, 9 do
		B.box(m, 30 + (k * 13) % 25, 8 + (k * 7) % 14, 26, O.X - 300 + k * 64, 0, O.Z - 395, "#6d7a50", M.Grass)
	end
	B.cyl(m, 4, 22, O.X + 120, 2, O.Z - 362, "#f2efe6", M.Concrete)
	B.cyl(m, 4.4, 3, O.X + 120, 24, O.Z - 362, "#b8322a", M.Metal)
	-- cristas de onda balançando
	local r = U.rng(41)
	for _ = 1, 70 do
		local x = O.X - 260 + r() * 520
		local z = O.Z - 300 + r() * 360
		local cap = B.part(m, Vector3.new(3 + r() * 4, 0.15, 0.5), CFrame.new(x, -0.4, z), "#dfeef5", M.SmoothPlastic)
		cap.Transparency = 0.35
		cap.CastShadow = false
		Anim.bob(cap, 0.15, 1.2 + r() * 0.8)
	end
	-- quadriculado: linhas de boias e letras/números nas bordas
	local x0, x1 = O.X - W * CELL / 2, O.X + W * CELL / 2
	local zFar, zNear = NEAR - H * CELL, NEAR
	for k = 0, W do
		local x = x0 + k * CELL
		local ln = B.part(m, Vector3.new(0.45, 0.1, H * CELL), CFrame.new(x, -0.42, (zFar + zNear) / 2), "#cfe6f2", M.Neon)
		ln.Transparency = 0.3
		ln.CastShadow = false
	end
	for k = 0, H do
		local z = zFar + k * CELL
		local ln = B.part(m, Vector3.new(W * CELL, 0.1, 0.45), CFrame.new(O.X, -0.42, z), "#cfe6f2", M.Neon)
		ln.Transparency = 0.3
		ln.CastShadow = false
	end
	-- boias vermelhas nos cantos
	for _, c in { { x0, zFar }, { x1, zFar }, { x0, zNear }, { x1, zNear } } do
		local b = B.cyl(m, 1.4, 2.2, c[1], -0.6, c[2], "#c9362c", M.SmoothPlastic)
		Anim.bob(b, 0.3, 1.4)
	end
	for k = 1, W do
		local lb = B.part(m, Vector3.new(0.2, 0.2, 0.2), CFrame.new(x0 + (k - 0.5) * CELL, 0.5, zNear + 4), "#ffffff")
		lb.Transparency = 1
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(40, 40)
		bb.AlwaysOnTop = true
		bb.Parent = lb
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.GothamBold
		t.TextSize = 22
		t.TextColor3 = Color3.fromHex("#fff3c4")
		t.TextStrokeTransparency = 0.3
		t.Text = string.sub("ABCDEFGHIJ", k, k)
		t.Parent = bb
	end
	destroyer(m, CFrame.new(O.X + 4, 0, O.Z - 6) * CFrame.Angles(0, 0, 0))
	aim(Sea.cellPos(W * H // 2))
	-- mira amarela
	local ret = B.part(m, Vector3.new(CELL - 1.4, 0.1, CELL - 1.4), CFrame.new(O.X, -9999, O.Z), "#ffd76a", M.Neon)
	ret.Transparency = 0.55
	ret.CastShadow = false
	reticle = ret
	local mk = Instance.new("Model")
	mk.Name = "Marcas"
	mk.Parent = m
	marks = mk
	shown = {}
	m.Parent = workspace
	folder = m
end

local function puff(f: Instance, pos: Vector3, size: number, col: string, life: number, rise: number)
	local p = B.part(f, Vector3.new(size, size, size), CFrame.new(pos), col, M.SmoothPlastic, Enum.PartType.Ball)
	p.CastShadow = false
	p.Transparency = 0.25
	TweenService:Create(p, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(size * 2.4, size * 2.4, size * 2.4), Transparency = 1, Position = pos + Vector3.new(0, rise, 0) }):Play()
	task.delay(life + 0.1, function()
		p:Destroy()
	end)
end
-- coluna de água do projétil que caiu no mar
local function splash(f: Instance, pos: Vector3)
	local col = B.part(f, Vector3.new(2.4, 1, 2.4), CFrame.new(pos), "#e8f4fa", M.SmoothPlastic, Enum.PartType.Cylinder)
	col.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	col.CastShadow = false
	col.Transparency = 0.15
	TweenService:Create(col, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(14, 3.4, 3.4), CFrame = CFrame.new(pos + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.pi / 2) }):Play()
	task.delay(0.4, function()
		TweenService:Create(col, TweenInfo.new(0.6), { Transparency = 1, Size = Vector3.new(4, 5, 5), CFrame = CFrame.new(pos + Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.pi / 2) }):Play()
	end)
	task.delay(1.1, function()
		col:Destroy()
	end)
	for k = 1, 6 do
		local a = k / 6 * math.pi * 2
		puff(f, pos + Vector3.new(math.cos(a) * 1.6, 0.5, math.sin(a) * 1.6), 1.2, "#f4fafc", 0.8, 3)
	end
end
local function boom(f: Instance, pos: Vector3, big: boolean)
	local fl = B.part(f, Vector3.new(2, 2, 2), CFrame.new(pos + Vector3.new(0, 1, 0)), "#ffb347", M.Neon, Enum.PartType.Ball)
	fl.CastShadow = false
	local s = big and 14 or 8
	TweenService:Create(fl, TweenInfo.new(0.35), { Size = Vector3.new(s, s, s), Transparency = 1 }):Play()
	task.delay(0.4, function()
		fl:Destroy()
	end)
	puff(f, pos + Vector3.new(0, 2, 0), big and 6 or 4, "#2a2826", 2, 8)
end

-- navio inimigo (casco ao longo das casas)
local function enemyHull(parent: Instance, cells: { number }, sunk: boolean, ghost: boolean): Model
	local m = Instance.new("Model")
	local a, b = Sea.cellPos(cells[1]), Sea.cellPos(cells[#cells])
	local c = (a + b) / 2
	local len = (b - a).Magnitude + CELL * 0.8
	local dir = (b - a).Magnitude > 0.1 and (b - a).Unit or Vector3.new(1, 0, 0)
	local cf = CFrame.lookAt(c, c + dir)
	local sub = #cells == 2
	local col = ghost and "#9fb8c8" or (sub and "#3e464c" or "#5c646a")
	local hull = B.part(m, Vector3.new(3.2, sub and 1.6 or 2.4, len), cf * CFrame.new(0, 0.4, 0), col, M.Metal)
	if sub then
		B.part(m, Vector3.new(1.4, 1.8, 2.6), cf * CFrame.new(0, 1.8, 0), col, M.Metal)
		B.part(m, Vector3.new(0.2, 1.6, 0.2), cf * CFrame.new(0, 3.4, 0.5), "#2a2a2a", M.Metal)
	else
		B.part(m, Vector3.new(2.4, 2, len * 0.25), cf * CFrame.new(0, 2.4, 0), col, M.Metal)
		B.cyl(m, 1.2, 2.2, 0, 0, 0, "#2e3236", M.Metal).CFrame = cf * CFrame.new(0, 4.2, len * 0.15) * CFrame.Angles(0, 0, math.pi / 2)
	end
	if ghost then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Transparency = 0.55
				p.Material = M.SmoothPlastic
			end
		end
	end
	if sunk then
		-- tomba de lado e afunda até ficar com a quilha para fora
		local tilt = CFrame.new(0, -1.2, 0) * CFrame.Angles(0, 0, math.rad(28))
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				local off = cf:ToObjectSpace(p.CFrame)
				TweenService:Create(p, TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = cf * tilt * off }):Play()
			end
		end
		local smoke = B.part(m, Vector3.new(2, 2, 2), cf * CFrame.new(0, 3, 0), "#3a3632", M.SmoothPlastic, Enum.PartType.Ball)
		smoke.Transparency = 0.4
		smoke.CastShadow = false
		Anim.bob(smoke, 0.8, 0.9)
	end
	hull.Name = "Casco"
	m.Parent = parent
	return m
end

-- casco atingido: destroço pegando fogo
local function hitMark(parent: Instance, pos: Vector3): Model
	local m = Instance.new("Model")
	B.part(m, Vector3.new(3, 0.8, 3), CFrame.new(pos + Vector3.new(0, -0.1, 0)), "#3a3a36", M.Metal)
	local fire = B.part(m, Vector3.new(1.8, 1.8, 1.8), CFrame.new(pos + Vector3.new(0, 1, 0)), "#ff8a2a", M.Neon, Enum.PartType.Ball)
	fire.CastShadow = false
	Anim.bob(fire, 0.4, 3)
	local smoke = B.part(m, Vector3.new(2.6, 2.6, 2.6), CFrame.new(pos + Vector3.new(0, 3.4, 0)), "#3a3632", M.SmoothPlastic, Enum.PartType.Ball)
	smoke.Transparency = 0.35
	smoke.CastShadow = false
	Anim.bob(smoke, 0.7, 1.1)
	m.Parent = parent
	return m
end
-- tiro na água: boia branca
local function missMark(parent: Instance, pos: Vector3): Model
	local m = Instance.new("Model")
	local b = B.cyl(m, 1.1, 1.2, pos.X, -0.5, pos.Z, "#f2f2ea", M.SmoothPlastic)
	b.CastShadow = false
	local top = B.ball(m, 0.6, pos.X, 0.9, pos.Z, "#5a9fd4", M.SmoothPlastic)
	top.CastShadow = false
	m.Parent = parent
	return m
end

local views: { [number]: Model } = {}
local hulls: { Model } = {}
-- desenha o quadriculado como o servidor mandou (só o que mudou)
function Sea.render(grid: string)
	Sea.build()
	local mk = marks :: Model
	local doneShips: { [number]: boolean } = {}
	for i = 1, #grid do
		local c = string.sub(grid, i, i)
		if shown[i] ~= c then
			if views[i] then
				views[i]:Destroy()
				views[i] = nil
			end
			shown[i] = c
			if c == "o" then
				views[i] = missMark(mk, Sea.cellPos(i))
			elseif c == "x" or c == "#" then
				views[i] = hitMark(mk, Sea.cellPos(i))
			end
		end
	end
	-- navios afundados/que escaparam: grupos de casas vizinhas com "#" ou "s"
	for _, h in hulls do
		h:Destroy()
	end
	hulls = {}
	for i = 1, #grid do
		local c = string.sub(grid, i, i)
		if (c == "#" or c == "s") and not doneShips[i] then
			local group = { i }
			doneShips[i] = true
			local k = 1
			while k <= #group do
				local j = group[k]
				local x = (j - 1) % W
				for _, n in { j - 1, j + 1, j - W, j + W } do
					local nx = (n - 1) % W
					if n >= 1 and n <= #grid and math.abs(nx - x) <= 1 and not doneShips[n] and string.sub(grid, n, n) == c then
						doneShips[n] = true
						table.insert(group, n)
					end
				end
				k += 1
			end
			table.sort(group)
			table.insert(hulls, enemyHull(mk, group, c == "#", c == "s"))
		end
	end
end

-- grupos de navios afundados por tamanho (para a lista da frota na interface)
function Sea.sunkSizes(grid: string): { [number]: number }
	local out: { [number]: number } = {}
	local seen: { [number]: boolean } = {}
	for i = 1, #grid do
		if string.sub(grid, i, i) == "#" and not seen[i] then
			local group = { i }
			seen[i] = true
			local k = 1
			while k <= #group do
				local j = group[k]
				local x = (j - 1) % W
				for _, n in { j - 1, j + 1, j - W, j + W } do
					local nx = (n - 1) % W
					if n >= 1 and n <= #grid and math.abs(nx - x) <= 1 and not seen[n] and string.sub(grid, n, n) == "#" then
						seen[n] = true
						table.insert(group, n)
					end
				end
				k += 1
			end
			out[#group] = (out[#group] or 0) + 1
		end
	end
	return out
end

-- disparo animado até a casa i; res = resposta do servidor (pode chegar depois). done() no fim
function Sea.fire(i: number, res: any, done: (() -> ())?)
	Sea.build()
	local f = folder :: Model
	local target = Sea.cellPos(i)
	if reticle then
		reticle.CFrame = CFrame.new(target + Vector3.new(0, -0.3, 0))
	end
	aim(target)
	local from = turrets[1] and turrets[1].muzzle or (O + Vector3.new(0, 4, -6))
	local fl = B.part(f, Vector3.new(1.4, 1.4, 1.4), CFrame.new(from), "#ffd27a", M.Neon, Enum.PartType.Ball)
	fl.CastShadow = false
	TweenService:Create(fl, TweenInfo.new(0.2), { Size = Vector3.new(4, 4, 4), Transparency = 1 }):Play()
	task.delay(0.25, function()
		fl:Destroy()
	end)
	puff(f, from, 1.6, "#d8d4cc", 1, 1.5)
	if Sea.onShot then
		Sea.onShot()
	end
	local tr = B.part(f, Vector3.new(0.5, 0.5, 2), CFrame.new(from), "#ffd86b", M.Neon)
	tr.CastShadow = false
	local t0 = os.clock()
	local FLIGHT = 0.8
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local k = math.clamp((os.clock() - t0) / FLIGHT, 0, 1)
		local pos = from:Lerp(target, k) + Vector3.new(0, math.sin(k * math.pi) * 26, 0)
		local nxt = from:Lerp(target, math.min(1, k + 0.02)) + Vector3.new(0, math.sin(math.min(1, k + 0.02) * math.pi) * 26, 0)
		if (nxt - pos).Magnitude > 1e-3 then
			tr.CFrame = CFrame.lookAt(pos, nxt)
		end
		if k >= 1 then
			conn:Disconnect()
			tr:Destroy()
			if res and res.hit then
				boom(f, target, res.sunk ~= nil)
				if res.sunk and Sea.onSink then
					Sea.onSink()
				elseif Sea.onHit then
					Sea.onHit()
				end
			else
				splash(f, target)
				if Sea.onSplash then
					Sea.onSplash()
				end
			end
			if res and res.grid then
				task.delay(0.15, function()
					Sea.render(res.grid)
				end)
			end
			if reticle then
				reticle.CFrame = CFrame.new(O.X, -9999, O.Z)
			end
			if done then
				task.delay(0.5, done)
			end
		end
	end)
end

-- começa (ou retoma) a caçada: câmera de cinema e toques no mar viram pedidos de tiro
function Sea.play(grid: string, onTap: (number) -> ())
	Sea.build()
	Sea.render(grid)
	Cam.cinema(function()
		return Sea.CAM
	end, 3600, true, Sea.FOV)
	Cam.capture = function(screen: Vector2)
		local i = Sea.cellAt(screen)
		if i then
			onTap(i)
		end
	end
end

function Sea.stop()
	Cam.capture = nil
	Cam.stopCinema()
end

-- limpa as marcas (para uma caçada nova)
function Sea.clear()
	for _, v in views do
		v:Destroy()
	end
	views = {}
	for _, h in hulls do
		h:Destroy()
	end
	hulls = {}
	shown = {}
end

return Sea
