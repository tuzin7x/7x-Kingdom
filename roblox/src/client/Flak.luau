-- 7x Kingdom — Defesa Antiaérea em 3D (cenário próprio, longe da base): canhão antiaéreo de dois canos
-- num ninho de sacos de areia, balões de barragem, holofotes e a cidade ao fundo. Os bombardeiros
-- seguem a mesma conta do servidor (G.flakPlanes / G.flakX); cada toque no céu vira um tiro: o
-- traçador sobe, a granada explode depois de FLAK_FLIGHT segundos e, se pegou, o avião cai fumegando.
-- Quem decide o resultado é o servidor (ação flakEnd), que refaz a onda com os mesmos tiros.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Cam = require(script.Parent:WaitForChild("Cam"))

local Flak = {}
local O = Vector3.new(-3000, 0, -3000)
local Z0 = O.Z - 110 -- plano onde voam os aviões
Flak.O = O
Flak.Z0 = Z0
local M = Enum.Material
local folder: Model? = nil
local CAM = CFrame.lookAt(O + Vector3.new(5, 8, 16), Vector3.new(O.X, 50, Z0))
Flak.CAM = CAM
Flak.FOV = 62
Flak.onShot = nil :: (() -> ())?
Flak.onBoom = nil :: (() -> ())?
Flak.onHit = nil :: (() -> ())?
Flak.stop = nil :: (() -> ())?
Flak.fireAt = nil :: ((Vector3) -> ())?
-- estado da onda para a interface: tempo, tiros restantes, aviões derrubados
Flak.state = { active = false, el = 0, ammo = Data.FLAK_AMMO, kills = 0, w = 1 }

-- canhão: a base fica parada; o reparo gira (yaw) e o berço com os canos sobe e desce (pitch)
type Gun = { pivot: CFrame, yawParts: { { p: BasePart, off: CFrame } }, pitchParts: { { p: BasePart, off: CFrame } }, yaw: number, pitch: number, muzzle: Vector3 }
local gun: Gun? = nil

local function bomber(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Bombardeiro"
	B.root(m)
	local col, dark = "#6e6f5c", "#4e4f40"
	local turn = CFrame.Angles(0, math.pi / 2, 0)
	-- fuselagem ao longo de Z (frente para -Z), nariz envidraçado, asas com dois motores e leme duplo
	B.cylH(m, 2.6, 15, CFrame.new(0, 0, 0) * turn, col, M.SmoothPlastic)
	B.part(m, Vector3.new(2.5, 2.5, 2.5), CFrame.new(0, 0, -7.4), "#9fb4c4", M.Glass, Enum.PartType.Ball)
	B.cylH(m, 1.6, 2, CFrame.new(0, 0, 8.2) * turn, dark, M.SmoothPlastic)
	B.box(m, 24, 0.4, 3.4, 0, -0.1, -1, col, M.SmoothPlastic)
	for _, x in { -5, 5 } do
		B.cylH(m, 1.5, 4.2, CFrame.new(x, -0.1, -2.4) * turn, dark, M.Metal)
		local prop = B.cylH(m, 3.4, 0.08, CFrame.new(x, -0.1, -4.6) * turn, "#9a9a9a", M.SmoothPlastic)
		prop.Transparency = 0.6
		prop.CastShadow = false
	end
	B.box(m, 8, 0.3, 2, 0, 0.3, 7.4, col, M.SmoothPlastic)
	for _, x in { -3.8, 3.8 } do
		B.box(m, 0.3, 2.6, 1.8, x, 0.4, 7.6, col, M.SmoothPlastic)
	end
	-- estrela branca nas asas
	for _, x in { -8, 8 } do
		local st = B.part(m, Vector3.new(0.1, 1.6, 1.6), CFrame.new(x, 0.13, -1) * CFrame.Angles(0, 0, math.pi / 2), "#e8e4d8", M.SmoothPlastic, Enum.PartType.Cylinder)
		st.CastShadow = false
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanQuery = false
		end
	end
	m.Parent = parent
	return m
end

local function buildGun(m: Model)
	local base = CFrame.new(O)
	-- ninho de sacos de areia em volta
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		if not (a > math.pi * 1.3 and a < math.pi * 1.7) then
			B.box(m, 2.6, 1, 1.4, O.X + math.cos(a) * 8, 0, O.Z + math.sin(a) * 8, "#c9b98a", M.Fabric, -a + math.pi / 2)
			B.box(m, 2.6, 1, 1.4, O.X + math.cos(a + 0.2) * 8, 1, O.Z + math.sin(a + 0.2) * 8, "#bfae7e", M.Fabric, -a + math.pi / 2)
		end
	end
	-- plataforma em cruz com macacos de apoio
	B.cyl(m, 5, 0.6, O.X, 0, O.Z, "#4a4f3a", M.Metal)
	for k = 0, 3 do
		local a = k * math.pi / 2 + math.pi / 4
		B.part(m, Vector3.new(6, 0.4, 0.8), base * CFrame.Angles(0, a, 0) * CFrame.new(3, 0.3, 0), "#3e4232", M.Metal)
		B.cyl(m, 0.9, 0.3, O.X + math.cos(a) * 5.8, 0, O.Z - math.sin(a) * 5.8, "#2e3226", M.Metal)
	end
	-- reparo giratório (yaw): coluna, assentos e escudo
	local pivot = base * CFrame.new(0, 0.9, 0)
	local yawParts, pitchParts = {}, {}
	local function yp(p: BasePart)
		table.insert(yawParts, { p = p, off = pivot:ToObjectSpace(p.CFrame) })
	end
	yp(B.part(m, Vector3.new(3, 1.6, 3), pivot * CFrame.new(0, 0.8, 0), "#55604a", M.Metal))
	yp(B.part(m, Vector3.new(0.4, 2.2, 3.6), pivot * CFrame.new(-1.7, 2.2, 0), "#55604a", M.Metal))
	yp(B.part(m, Vector3.new(0.4, 2.2, 3.6), pivot * CFrame.new(1.7, 2.2, 0), "#55604a", M.Metal))
	yp(B.part(m, Vector3.new(4.6, 2.4, 0.25), pivot * CFrame.new(0, 2.8, -1.9) * CFrame.Angles(math.rad(-12), 0, 0), "#5f6a52", M.Metal))
	for _, x in { -2.4, 2.4 } do
		yp(B.part(m, Vector3.new(0.9, 0.3, 0.9), pivot * CFrame.new(x, 1.8, 0.8), "#2e2e2a", M.Metal))
	end
	-- berço com os dois canos (pitch em torno do munhão)
	local trunnion = CFrame.new(0, 2.4, 0)
	local function pp(p: BasePart)
		table.insert(pitchParts, { p = p, off = (pivot * trunnion):ToObjectSpace(p.CFrame) })
	end
	local tr = pivot * trunnion
	pp(B.part(m, Vector3.new(2.4, 1.2, 3), tr, "#4a5440", M.Metal))
	for _, x in { -0.55, 0.55 } do
		pp(B.part(m, Vector3.new(0.38, 0.38, 7), tr * CFrame.new(x, 0.1, -4.6), "#2a2c26", M.Metal))
		pp(B.part(m, Vector3.new(0.6, 0.6, 1.2), tr * CFrame.new(x, 0.1, -7.6), "#3a3c34", M.Metal))
		pp(B.part(m, Vector3.new(0.8, 0.8, 0.6), tr * CFrame.new(x, 0.9, -0.2), "#7a6a3a", M.Metal)) -- pentes de munição
	end
	gun = { pivot = pivot, yawParts = yawParts, pitchParts = pitchParts, yaw = 0, pitch = math.rad(30), muzzle = O + Vector3.new(0, 4, -8) }
	-- guarnição e caixas de munição
	B.soldier(m, CFrame.new(O.X - 2.4, 0, O.Z + 1.6), "#5b6b3a")
	B.soldier(m, CFrame.new(O.X + 2.4, 0, O.Z + 1.6), "#5b6b3a")
	B.soldier(m, CFrame.new(O.X + 4.6, 0, O.Z + 3.4) * CFrame.Angles(0, -0.6, 0), "#5b6b3a")
	B.crates(m, O.X - 5.6, O.Z + 3.8, 3, 11)
end

local function aimGun(target: Vector3, dt: number)
	local g = gun
	if not g then
		return
	end
	local d = target - g.pivot.Position
	local yaw = math.atan2(-d.X, -d.Z)
	local pitch = math.clamp(math.atan2(d.Y, Vector2.new(d.X, d.Z).Magnitude), math.rad(8), math.rad(80))
	local k = math.min(1, dt * 10)
	g.yaw += (yaw - g.yaw) * k
	g.pitch += (pitch - g.pitch) * k
	local yawCF = g.pivot * CFrame.Angles(0, g.yaw, 0)
	for _, e in g.yawParts do
		e.p.CFrame = yawCF * e.off
	end
	local pitchCF = yawCF * CFrame.new(0, 2.4, 0) * CFrame.Angles(g.pitch, 0, 0)
	for _, e in g.pitchParts do
		e.p.CFrame = pitchCF * e.off
	end
	g.muzzle = (pitchCF * CFrame.new(0, 0.1, -8.2)).Position
end

function Flak.build()
	if folder and folder.Parent then
		return
	end
	local m = Instance.new("Model")
	m.Name = "DefesaAntiaerea"
	-- campo, estrada e a cidade que o canhão protege
	B.box(m, 420, 1, 260, O.X, -1, O.Z - 70, "#6f8f45", M.Grass)
	B.box(m, 420, 0.1, 10, O.X, 0, O.Z + 24, "#8f7f55", M.Ground)
	for i = 0, 16 do
		local x = O.X - 190 + i * 24
		local h = 10 + (i * 7) % 18
		B.box(m, 14, h, 12, x, 0, Z0 - 50, i % 3 == 0 and "#8a7a6a" or "#9a9284", M.Concrete)
		B.box(m, 15, 1, 13, x, h, Z0 - 50, "#6a6258", M.Concrete)
		if i % 4 == 1 then
			B.cyl(m, 2, 10, x + 4, h, Z0 - 50, "#5a5450", M.Brick)
		end
	end
	B.box(m, 4, 34, 4, O.X + 30, 0, Z0 - 58, "#9a9284", M.Concrete) -- torre da igreja
	B.part(m, Vector3.new(5, 8, 5), CFrame.new(O.X + 30, 38, Z0 - 58) * CFrame.Angles(0, math.pi / 4, 0), "#5a5450", M.Slate)
	-- linha de árvores entre o canhão e a cidade
	for i = 0, 26 do
		B.tree(m, O.X - 160 + i * 12 + (i % 3) * 2, O.Z - 34 - (i % 4) * 3, 6 + (i % 5), i % 2 == 0)
	end
	-- balões de barragem presos por cabos, balançando devagar
	for i, bx in { -90, 15, 100 } do
		local bz = Z0 - 20 - i * 6
		local by = 108 + i * 4
		local bal = B.part(m, Vector3.new(12, 5, 5), CFrame.new(O.X + bx, by, bz), "#b8bcc0", M.SmoothPlastic, Enum.PartType.Ball)
		bal.CastShadow = false
		local fins = B.part(m, Vector3.new(0.3, 3, 2.4), CFrame.new(O.X + bx + 5.6, by + 1.2, bz), "#a8acb0", M.SmoothPlastic)
		fins.CastShadow = false
		local cable = B.part(m, Vector3.new(0.12, by, 0.12), CFrame.new(O.X + bx, by / 2, bz), "#3a3a36", M.Metal)
		cable.CastShadow = false
		Anim.bob(bal, 1.2, 0.5, i)
		Anim.bob(fins, 1.2, 0.5, i)
	end
	-- holofotes varrendo o céu
	for i, sx in { -40, 40 } do
		local base = CFrame.new(O.X + sx, 1.6, O.Z - 6)
		B.cyl(m, 3, 1.6, O.X + sx, 0, O.Z - 6, "#3a3d40", M.Metal)
		local beam = B.part(m, Vector3.new(160, 3, 3), base * CFrame.Angles(0, math.pi / 2, math.rad(60)) * CFrame.new(80, 0, 0), "#fff3c4", M.Neon, Enum.PartType.Cylinder)
		beam.CastShadow = false
		B.nightOnly(beam, 0.8)
		local off = base:ToObjectSpace(beam.CFrame)
		Anim.add(beam, function(t: number)
			return base * CFrame.Angles(0, math.sin(t * 0.4 + i * 2) * 0.6, 0) * off
		end)
	end
	buildGun(m)
	aimGun(Vector3.new(O.X, 48, Z0), 1)
	m.Parent = workspace
	folder = m
end

local function puff(f: Instance, pos: Vector3, size: number, col: string, life: number, rise: number)
	local p = B.part(f, Vector3.new(size, size, size), CFrame.new(pos), col, M.SmoothPlastic, Enum.PartType.Ball)
	p.CastShadow = false
	p.Transparency = 0.2
	TweenService:Create(p, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(size * 2.6, size * 2.6, size * 2.6), Transparency = 1, Position = pos + Vector3.new(0, rise, 0) }):Play()
	task.delay(life + 0.1, function()
		p:Destroy()
	end)
end

-- explosão da granada no céu: clarão laranja e nuvem preta de fumaça
local function burst(f: Instance, pos: Vector3)
	local fl = B.part(f, Vector3.new(2, 2, 2), CFrame.new(pos), "#ffb347", M.Neon, Enum.PartType.Ball)
	fl.CastShadow = false
	TweenService:Create(fl, TweenInfo.new(0.35), { Size = Vector3.new(9, 9, 9), Transparency = 1 }):Play()
	task.delay(0.4, function()
		fl:Destroy()
	end)
	puff(f, pos, 5, "#2a2826", 1.8, 2)
	for k = 1, 3 do
		local a = k / 3 * math.pi * 2
		puff(f, pos + Vector3.new(math.cos(a) * 2.2, math.sin(a) * 1.6, 0), 2.6, "#3a3632", 1.4, 1)
	end
end

-- toque na tela → ponto no plano dos aviões (ou nil se tocou fora do céu)
function Flak.toSky(screen: Vector2): Vector3?
	local cam = workspace.CurrentCamera
	local ray = cam:ScreenPointToRay(screen.X, screen.Y)
	if math.abs(ray.Direction.Z) < 1e-4 then
		return nil
	end
	local t = (Z0 - ray.Origin.Z) / ray.Direction.Z
	if t <= 0 then
		return nil
	end
	local p = ray.Origin + ray.Direction * t
	if p.Y < 4 then
		return nil
	end
	return p
end

-- joga uma onda. w = resposta de flakStart { seed, w, el }. onEnd(shots) quando termina
local running: RBXScriptConnection? = nil
function Flak.play(w, onEnd: ({ { t: number, x: number, y: number } }) -> ())
	Flak.build()
	local f = folder :: Model
	if running then
		running:Disconnect()
	end
	local planes = G.flakPlanes(w.seed)
	local models: { Model } = {}
	local dead: { [number]: number } = {}
	local fall: { [number]: { x: number, y: number, t: number, boom: boolean } } = {}
	for i in planes do
		local pm = bomber(f)
		pm:PivotTo(CFrame.new(O.X + 9999, -500, Z0))
		models[i] = pm
	end
	local shots: { { t: number, x: number, y: number } } = {}
	local shells: { { t: number, x: number, y: number, from: Vector3, part: BasePart, done: boolean } } = {}
	local st = Flak.state
	st.active, st.el, st.ammo, st.kills, st.w = true, w.el or 0, Data.FLAK_AMMO, 0, w.w or 1
	local lastShot = -10
	local aimAt = Vector3.new(O.X, 48, Z0)
	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		st.active = false
		Cam.capture = nil
		if running then
			running:Disconnect()
			running = nil
		end
		task.delay(1.2, function()
			Cam.stopCinema()
			for _, pm in models do
				pm:Destroy()
			end
			for _, sh in shells do
				if sh.part.Parent then
					sh.part:Destroy()
				end
			end
		end)
		onEnd(shots)
	end
	Flak.stop = finish
	Cam.cinema(function()
		return CAM
	end, Data.FLAK_DUR + 30, true, Flak.FOV)
	-- atira num ponto do céu (o toque passa por Flak.toSky)
	local function fireAt(p: Vector3)
		if not st.active or st.ammo <= 0 or st.el - lastShot < Data.FLAK_GAP then
			return
		end
		lastShot = st.el
		st.ammo -= 1
		local x, y = p.X - O.X, p.Y
		table.insert(shots, { t = math.floor(st.el * 1000) / 1000, x = math.floor(x * 100) / 100, y = math.floor(y * 100) / 100 })
		aimAt = p
		local tr = B.part(f, Vector3.new(0.5, 0.5, 2.4), CFrame.new(gun and gun.muzzle or O), "#ffd86b", M.Neon)
		tr.CastShadow = false
		table.insert(shells, { t = st.el, x = x, y = y, from = gun and gun.muzzle or O, part = tr, done = false })
		if Flak.onShot then
			Flak.onShot()
		end
		-- clarão na boca dos canos
		if gun then
			local fl = B.part(f, Vector3.new(1.4, 1.4, 1.4), CFrame.new(gun.muzzle), "#ffd27a", M.Neon, Enum.PartType.Ball)
			fl.CastShadow = false
			TweenService:Create(fl, TweenInfo.new(0.2), { Size = Vector3.new(4, 4, 4), Transparency = 1 }):Play()
			task.delay(0.25, function()
				fl:Destroy()
			end)
		end
	end
	Flak.fireAt = fireAt
	Cam.capture = function(screen: Vector2)
		local p = Flak.toSky(screen)
		if p then
			fireAt(p)
		end
	end
	running = RunService.Heartbeat:Connect(function(dt: number)
		dt = math.min(dt, 0.1)
		st.el += dt
		local t = st.el
		aimGun(aimAt, dt)
		-- granadas: traçador subindo e explosão na hora certa
		for _, sh in shells do
			if not sh.done then
				local k = math.clamp((t - sh.t) / Data.FLAK_FLIGHT, 0, 1)
				local target = Vector3.new(O.X + sh.x, sh.y, Z0)
				local pos = sh.from:Lerp(target, k)
				sh.part.CFrame = CFrame.lookAt(pos, target + (target - sh.from).Unit)
				if k >= 1 then
					sh.done = true
					sh.part:Destroy()
					burst(f, target)
					if Flak.onBoom then
						Flak.onBoom()
					end
					local tb = sh.t + Data.FLAK_FLIGHT
					for i, p in planes do
						if not dead[i] then
							local px = G.flakX(p, tb)
							if px and math.abs(px - sh.x) <= Data.FLAK_R and math.abs(p.y - sh.y) <= Data.FLAK_R then
								dead[i] = tb
								fall[i] = { x = px, y = p.y, t = tb, boom = false }
								st.kills += 1
								if Flak.onHit then
									Flak.onHit()
								end
								break
							end
						end
					end
				end
			end
		end
		-- aviões: voando, ou caindo em parafuso com fumaça
		local alive = 0
		for _, sh in shells do
			if not sh.done then
				alive += 1
			end
		end
		for i, p in planes do
			local pm = models[i]
			local fd = fall[i]
			if fd then
				local ft = t - fd.t
				local x = fd.x + p.dir * p.v * 0.8 * ft
				local y = fd.y - 9 * ft * ft
				if y > 0.5 then
					alive += 1
					local cf = CFrame.lookAt(Vector3.new(O.X + x, y, Z0), Vector3.new(O.X + x + p.dir, y - 0.4 - ft * 0.4, Z0)) * CFrame.Angles(0, 0, ft * 2.4 * p.dir)
					pm:PivotTo(cf)
					if math.random() < 0.5 then
						puff(f, Vector3.new(O.X + x, y, Z0), 1.6, "#3a3632", 1.6, 3)
					end
				elseif not fd.boom then
					fd.boom = true
					pm:PivotTo(CFrame.new(O.X + 9999, -500, Z0))
					burst(f, Vector3.new(O.X + x, 2, Z0))
					puff(f, Vector3.new(O.X + x, 3, Z0), 6, "#4a4642", 3, 10)
				end
			else
				local x = G.flakX(p, t)
				if x then
					alive += 1
					local pos = Vector3.new(O.X + x, p.y + math.sin(t * 1.3 + i) * 0.4, Z0)
					pm:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(p.dir, 0, 0)))
				else
					if t < p.t0 then
						alive += 1
					end
					pm:PivotTo(CFrame.new(O.X + 9999, -500, Z0))
				end
			end
		end
		if t >= Data.FLAK_DUR or (alive == 0 and t > 2) then
			finish()
		end
	end)
end

return Flak
