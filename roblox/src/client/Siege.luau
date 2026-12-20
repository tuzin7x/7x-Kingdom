-- 7x Kingdom — cerco à base: batalha grande na muralha leste
-- Uma onda inimiga (blocos de infantaria, tanques, artilharia, caminhões, escadas e aríete) chega pela avenida
-- e os defensores respondem das ameias, do portão e das torres. Tudo anda num laço só, guiado pelo tempo t
-- (sem task.delay), com peças de efeito reaproveitadas, e mora numa Folder destruída no fim.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local U = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"))
local Units = require(script.Parent:WaitForChild("Units"))
local Scene = require(script.Parent:WaitForChild("CityScene"))
local Cam = require(script.Parent:WaitForChild("Cam"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local Siege = {}

local M = Enum.Material
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local V3 = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local TURN = ANG(0, math.pi / 2, 0) -- frente dos modelos (+X) para onde o lookAt aponta
local FAR = CF(0, -400, 0)
local PI = math.pi

-- muralha leste (ver CityScene): eixo, face externa, caminho de ronda e portão
local WALL_X, FACE_X, WALK_Y = 180, 182.1, 7.55
local GZ = Scene.AVE_Z
local TOWER_Y, BEAM_Y = 12.8, 11.7
local DOOR_X = 182.7

-- tempos da batalha (segundos)
Siege.DUR = 18 -- quando o resultado aparece
local T_MARCH, T_CHARGE, T_BREACH, T_OUT, T_END = 1, 7, 13.2, 13.5, 21

local function hex(h: string): Color3
	return Color3.fromHex(h)
end
local COL = {
	uni = hex("#6a7f9c"), helm = hex("#3d4d63"), boots = hex("#24262a"), skin = hex("#e3b58e"), wood = hex("#3a2a1e"),
	red = hex("#c4261d"), pole = hex("#2a2a2a"), dUni = hex("#5e8a3e"), dHelm = hex("#46663a"),
	gray = hex("#5d6470"), wreck = hex("#2b2723"), fire = hex("#ffb347"), fire2 = hex("#ff5a2a"), core = hex("#ffe7a0"),
	smoke = hex("#4a4844"), smokeD = hex("#2f2d2b"), smokeL = hex("#8a857c"), dust = hex("#b59a6a"),
	tracerD = hex("#ffe08a"), tracerE = hex("#ff8a4a"), ladder = hex("#8a6a3a"), door = hex("#6b4a2a"),
	iron = hex("#2e3034"), scorch = hex("#2a2622"), truck = hex("#4e5560"), canvas = hex("#6a6e62"),
	ramWood = hex("#6e4e2e"), hide = hex("#7a5a3a"), gun = hex("#3a4030"),
}

-- estado da batalha em andamento (uma por vez)
local S: any = nil

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function P(size: Vector3, cf: CFrame, col: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = mat or M.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Parent = S.folder
	return p
end

local function flat(v: Vector3): Vector3
	return V3(v.X, 0, v.Z)
end
local function facing(pos: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(pos, pos + V3(dir.X, 0, dir.Z)) * TURN
end

-- ---------- efeitos com peças reaproveitadas ----------
local KINDS: { [string]: { mat: Enum.Material, shape: Enum.PartType? } } = {
	neon = { mat = M.Neon, shape = BALL },
	neonB = { mat = M.Neon },
	smoke = { mat = M.SmoothPlastic, shape = BALL },
	bit = { mat = M.Metal },
	disc = { mat = M.SmoothPlastic, shape = CYL },
	shell = { mat = M.Metal, shape = BALL },
	trail = { mat = M.SmoothPlastic },
}
local function grab(key: string, size: Vector3, cf: CFrame, col: Color3, tr: number?): Part
	local list = S.pools[key]
	local p: Part
	if list and #list > 0 then
		p = table.remove(list) :: Part
		p.Size = size
		p.CFrame = cf
		p.Color = col
	else
		local k = KINDS[key]
		p = P(size, cf, col, k.mat, k.shape)
	end
	p.Transparency = tr or 0
	return p
end
local function release(key: string, p: Part)
	p.Transparency = 1
	p.CFrame = FAR
	local list = S.pools[key]
	if not list then
		list = {}
		S.pools[key] = list
	end
	table.insert(list, p)
end
-- efeito que cresce, sobe e some: a→b, tamanho s0→s1, transparência tr0→tr1, cor c0→c1
local function grow(key: string, a: Vector3, b: Vector3, s0: Vector3, s1: Vector3, tr0: number, tr1: number, life: number, c0: Color3, c1: Color3?, rot: CFrame?)
	local p = grab(key, s0, CF(a), c0, tr0)
	table.insert(S.fx, { k = "grow", key = key, p = p, t0 = S.t, life = life, a = a, b = b, s0 = s0, s1 = s1, tr0 = tr0, tr1 = tr1, c0 = c0, c1 = c1, rot = rot })
end
local function flash(pos: Vector3, size: number, col: Color3?)
	grow("neon", pos, pos, V3(size, size, size), V3(size, size, size) * 1.7, 0.05, 1, 0.1, col or COL.core)
end
local function puff(pos: Vector3, size: number, life: number, col: Color3, rise: number, tr: number?)
	local wind = V3(1.6, 0, -0.8) * life
	grow("smoke", pos, pos + V3(0, rise, 0) + wind, V3(size, size, size), V3(size, size, size) * 2.1, tr or 0.25, 1, life, col)
end
local function tracer(a: Vector3, b: Vector3, col: Color3, dur: number)
	local p = grab("neonB", V3(0.16, 0.16, 2.6), CFrame.lookAt(a, b), col, 0)
	table.insert(S.fx, { k = "tracer", key = "neonB", p = p, t0 = S.t, life = dur, a = a, b = b })
end
local function scorch(pos: Vector3, d: number)
	local list = S.scorches
	local p: Part
	if #list >= 30 then
		p = table.remove(list, 1) :: Part
		p.Size = V3(0.12, d, d)
		p.CFrame = CF(pos.X, 0.62, pos.Z) * ANG(0, 0, PI / 2)
	else
		p = P(V3(0.12, d, d), CF(pos.X, 0.62, pos.Z) * ANG(0, 0, PI / 2), COL.scorch, M.Slate, CYL)
	end
	p.Transparency = 0.15
	table.insert(list, p)
end
local function sound()
	if S.t - S.lastSnd > 0.2 and S.ctx.onBoom then
		S.lastSnd = S.t
		S.ctx.onBoom()
	end
end
-- explosão: clarão, bola de fogo, fumaça, poeira, estilhaços e marca no chão
local function explode(pos: Vector3, k: number, ground: boolean?)
	sound()
	S.shake = math.max(S.shake, 0.25 * k)
	local up = V3(0, 1.2 * k, 0)
	grow("neon", pos + up, pos + up * 1.6, V3(2, 2, 2) * k, V3(8, 8, 8) * k, 0, 1, 0.45, COL.fire, COL.fire2)
	grow("neon", pos + up, pos + up, V3(2.4, 2.4, 2.4) * k, V3(4, 4, 4) * k, 0.1, 1, 0.14, COL.core)
	puff(pos + up, 2 * k, 1.4, COL.smokeD, 5 * k, 0.2)
	if ground then
		grow("disc", pos + V3(0, 0.7, 0), pos + V3(0, 0.7, 0), V3(0.4, 2 * k, 2 * k), V3(0.2, 13 * k, 13 * k), 0.25, 1, 0.55, COL.dust, nil, ANG(0, 0, PI / 2))
		scorch(pos, 4 * k)
	end
	local r = S.r
	for i = 1, 3 do
		local a = i / 3 * PI * 2 + r()
		local v = V3(math.cos(a) * (5 + r() * 4), 9 + r() * 6, math.sin(a) * (5 + r() * 4)) * math.sqrt(k)
		local p = grab("bit", V3(0.5, 0.5, 0.5) * math.sqrt(k), CF(pos + up), i % 2 == 0 and COL.wreck or COL.dust, 0)
		table.insert(S.fx, { k = "bit", key = "bit", p = p, t0 = S.t, life = 0.9, a = pos + up, v = v })
	end
end
-- granada em arco (a→b, altura h, duração dur); ao cair chama onHit
local function shell(a: Vector3, b: Vector3, h: number, dur: number, rocket: boolean, onHit: (Vector3) -> (), bomb: boolean?)
	local p = grab(rocket and "neonB" or "shell", rocket and V3(0.35, 0.35, 1.4) or (if bomb then V3(0.8, 0.8, 1.6) else V3(0.55, 0.55, 0.55)), CF(a), rocket and COL.fire or COL.wreck, 0)
	table.insert(S.fx, { k = "shell", key = rocket and "neonB" or "shell", p = p, t0 = S.t, life = dur, a = a, b = b, h = h, rocket = rocket, onHit = onHit, nxt = if bomb then math.huge else 0 })
end
local function arcPos(e: any, f: number): Vector3
	local p = e.a:Lerp(e.b, f)
	return p + V3(0, e.h * 4 * f * (1 - f), 0)
end
local function updFx()
	local t = S.t
	local list = S.fx
	local i = 1
	while i <= #list do
		local e = list[i]
		local f = (t - e.t0) / e.life
		local p: Part = e.p
		if f >= 1 then
			if e.k == "shell" and e.onHit then
				e.onHit(e.b)
			end
			release(e.key, p)
			list[i] = list[#list]
			list[#list] = nil
		else
			if e.k == "grow" then
				local g = 1 - (1 - f) * (1 - f)
				local pos = e.a:Lerp(e.b, g)
				p.Size = e.s0:Lerp(e.s1, g)
				p.CFrame = if e.rot then CF(pos) * e.rot else CF(pos)
				p.Transparency = e.tr0 + (e.tr1 - e.tr0) * f
				if e.c1 then
					p.Color = e.c0:Lerp(e.c1, f)
				end
			elseif e.k == "tracer" then
				local pos = e.a:Lerp(e.b, f)
				p.CFrame = CFrame.lookAt(pos, pos + (e.b - e.a))
			elseif e.k == "bit" then
				local tt = t - e.t0
				local pos = e.a + e.v * tt + V3(0, -30 * tt * tt, 0)
				if pos.Y < 0.4 then
					pos = V3(pos.X, 0.4, pos.Z)
				end
				p.CFrame = CF(pos) * ANG(tt * 7, tt * 5, 0)
				p.Transparency = math.max(0, f * 2 - 1)
			elseif e.k == "shell" then
				local pos = arcPos(e, f)
				local nxt = arcPos(e, math.min(1, f + 0.02))
				if (nxt - pos).Magnitude > 0.01 then
					p.CFrame = CFrame.lookAt(pos, nxt)
				end
				if t >= e.nxt then
					e.nxt = t + (e.rocket and 0.05 or 0.08)
					local last = e.last or e.a
					local seg = pos - last
					if seg.Magnitude > 0.2 then
						local mid = (pos + last) / 2
						local rot = CFrame.lookAt(mid, pos) - mid
						local w = if e.rocket then 0.4 else 0.22
						grow("trail", mid, mid + V3(0.2, 0.3, -0.1), V3(w, w, seg.Magnitude + 0.2), V3(w * 2.2, w * 2.2, seg.Magnitude + 0.4), 0.4, 1, 0.42, COL.smokeL, nil, rot)
						if e.rocket then
							grow("neon", pos, pos, V3(0.9, 0.9, 0.9), V3(0.3, 0.3, 0.3), 0.1, 1, 0.2, COL.fire, COL.fire2)
						end
					end
					e.last = pos
				end
			end
			i += 1
		end
	end
	-- colunas de fumaça e chamas (destroços, portão, muralha)
	for _, sm in S.smokes do
		if t >= sm.nxt and t < sm.till then
			sm.nxt = t + sm.int
			local j = V3((S.r() - 0.5) * sm.size, 0, (S.r() - 0.5) * sm.size)
			puff(sm.pos + j, sm.size, sm.life, S.r() < 0.5 and COL.smoke or COL.smokeD, sm.rise, 0.2)
		end
	end
	for _, fl in S.flames do
		for j, p in fl.parts do
			local n = 0.75 + 0.5 * math.abs(math.sin(t * (11 + j * 3) + j * 1.7))
			p.Size = fl.size[j] * n
			p.CFrame = CF(fl.pos[j] + V3(0, fl.size[j].Y * (n - 1) * 0.5, 0))
		end
	end
end
-- fumaça que sobe de um ponto até o fim da batalha
local function smokeAt(pos: Vector3, size: number, int: number)
	table.insert(S.smokes, { pos = pos, size = size, int = int * 1.3, nxt = S.t, till = T_END - 2.5, life = 2.3, rise = 8 + size * 2 })
end
-- fogo: chamas de neon que tremem (e o Fire do Roblox no jogo)
local function fireAt(pos: Vector3, k: number)
	local parts, sizes, poss = {}, {}, {}
	for j = 1, 3 do
		local a = j / 3 * PI * 2
		local o = V3(math.cos(a), 0, math.sin(a)) * 0.6 * k
		local sz = V3(1.1, 1.8 + j * 0.4, 1.1) * k
		local p = P(sz, CF(pos + o), j == 2 and COL.fire2 or COL.fire, M.Neon, BALL)
		p.Transparency = 0.15
		table.insert(parts, p)
		table.insert(sizes, sz)
		table.insert(poss, pos + o + V3(0, sz.Y * 0.4, 0))
	end
	-- modo leve (celular fraco): só as chamas de neon, sem o efeito de partículas do Roblox
	if not Anim.lite then
		local fi = Instance.new("Fire")
		fi.Size = 4 * k
		fi.Heat = 8
		fi.Color = COL.fire
		fi.SecondaryColor = COL.fire2
		fi.Parent = parts[1]
	end
	table.insert(S.flames, { parts = parts, size = sizes, pos = poss })
end

-- ---------- soldados (6 peças: pernas, tronco, cabeça, capacete e fuzil ou bandeira) ----------
local K = 1.1
local HIP = 0.95 * K
local LEG = V3(0.3, 0.95, 0.27) * K
local OFF_TORSO = CF(0, 1.45 * K, 0)
local OFF_HEAD = CF(0, 2.2 * K, 0)
local OFF_HELM = CF(0, 2.37 * K, 0)
local OFF_CARRY = CF(0.32 * K, 1.5 * K, 0.36 * K) * ANG(0, 0, 0.95)
local OFF_AIM = CF(0.8 * K, 1.9 * K, 0.3 * K) * ANG(0, 0, 0.18)
local OFF_POLE = CF(-0.1 * K, 2.6 * K, -0.45 * K)
local OFF_FLAG = CF(-0.1 * K, 3.75 * K, -1.2 * K)
local OFF_UP = CF(0.15 * K, 2.7 * K, 0.4 * K) * ANG(0, 0, 1.4)
local MUZZLE = V3(1.55 * K, 2.05 * K, 0.3 * K)

local function newSoldier(pos: Vector3, dir: Vector3, enemy: boolean, flag: boolean?): any
	local parts = {
		P(LEG, FAR, COL.boots),
		P(LEG, FAR, COL.boots),
		P(V3(0.46, 1.0, 0.68) * K, FAR, enemy and COL.uni or COL.dUni, M.Fabric),
		P(V3(0.46, 0.46, 0.46) * K, FAR, COL.skin, M.SmoothPlastic, BALL), -- cabeça em proporção de adulto
		P(V3(0.58, 0.34, 0.58) * K, FAR, enemy and COL.helm or COL.dHelm, M.SmoothPlastic, BALL),
	}
	local offs = { CF(), CF(), OFF_TORSO, OFF_HEAD, OFF_HELM }
	if flag then
		table.insert(parts, P(V3(0.1, 3.6, 0.1), FAR, COL.pole, M.Metal))
		table.insert(offs, OFF_POLE)
		table.insert(parts, P(V3(0.06, 1.1, 1.5), FAR, if enemy then COL.red else S.nat, M.Fabric))
		table.insert(offs, OFF_FLAG)
	else
		table.insert(parts, P(V3(1.4, 0.13, 0.13) * K, FAR, COL.wood, M.Wood))
		table.insert(offs, OFF_CARRY)
	end
	local u = {
		kind = "sold", enemy = enemy, flag = flag, parts = parts, offs = offs, pos = pos, dir = dir, tdir = dir,
		state = "form", ph = S.r() * 6, aim = false, kneel = enemy and S.r() < 0.5, nxt = 0, alive = true, dirty = true, spd = 0,
	}
	table.insert(S.units, u)
	return u
end
local function poseSoldier(u: any, base: CFrame, swing: number, kneel: boolean?)
	local p = u.parts
	local a1, a2 = swing, -swing
	if kneel then
		-- ajoelhado: um joelho à frente, a outra perna deitada para trás
		base *= CF(0, -0.5 * K, 0)
		a1, a2 = 1.45, -1.35
	end
	p[1].CFrame = base * CF(0, HIP, -0.15 * K) * ANG(0, 0, a1) * CF(0, -HIP / 2, 0)
	p[2].CFrame = base * CF(0, HIP, 0.15 * K) * ANG(0, 0, a2) * CF(0, -HIP / 2, 0)
	for i = 3, #p do
		local o = u.offs[i]
		if i == 6 and not u.flag then
			if u.up then
				o = OFF_UP
			elseif u.aim then
				o = OFF_AIM
			end
		end
		p[i].CFrame = base * o
	end
end
local function setVisible(u: any, on: boolean)
	for _, p in u.parts do
		p.Transparency = on and 0 or 1
	end
end
-- caminho: segue os pontos na velocidade dada e chama onArrive no fim
local function goTo(u: any, pts: { Vector3 }, spd: number, state: string, onArrive: ((any) -> ())?)
	u.path = pts
	u.wi = 1
	u.spd = spd
	u.state = state
	u.onArrive = onArrive
	u.dirty = true
end
local function stepMove(u: any, dt: number)
	local remain = u.spd * dt
	while remain > 0 and u.path do
		local wp = u.path[u.wi]
		local d = flat(wp - u.pos)
		local dist = d.Magnitude
		if dist <= remain then
			u.pos = V3(wp.X, u.pos.Y, wp.Z)
			remain -= dist
			u.wi += 1
			if u.wi > #u.path then
				u.path = nil
				local cb = u.onArrive
				u.onArrive = nil
				if cb then
					cb(u)
				end
			end
		else
			u.pos += d / dist * remain
			u.tdir = d / dist
			remain = 0
		end
	end
	if u.tdir and not u.lockDir then
		local nd = u.dir:Lerp(u.tdir, math.min(1, dt * 9))
		if nd.Magnitude > 0.05 then
			u.dir = nd.Unit
		end
	end
end
-- morte: voa (ou só tomba) de a até b e fica deitado
local function kill(u: any, b: Vector3?, h: number?, spin: boolean?)
	if not u.alive then
		return
	end
	u.alive = false
	u.state = "dead"
	u.path = nil
	local a = u.pos
	local to = b or (a + V3(0, 0, 0))
	local dur = if b then 0.55 + (h or 0) * 0.08 + math.abs(a.Y - to.Y) * 0.04 else 0.45
	u.fly = { t0 = S.t, dur = dur, a = a, b = to, h = h or 0, rot = if spin then PI / 2 + PI * 2 else PI / 2, dir = u.dir }
	if u.ladder then
		u.ladder = nil
	end
end
local function updSoldier(u: any, dt: number)
	local t = S.t
	local s = u.state
	if s == "hidden" then
		return
	end
	if s == "dead" then
		local fl = u.fly
		if fl then
			local f = math.min(1, (t - fl.t0) / fl.dur)
			local xz = fl.a:Lerp(fl.b, f)
			local y = fl.a.Y + (fl.b.Y - fl.a.Y) * f * f + fl.h * 4 * f * (1 - f) + 0.3 * K * f
			poseSoldier(u, facing(V3(xz.X, y, xz.Z), fl.dir) * ANG(0, 0, fl.rot * smooth(f)), 0.35 * f)
			if f >= 1 then
				u.fly = nil
			end
		end
		return
	end
	if u.path then
		stepMove(u, dt)
	end
	local swing, bob, lean = 0, 0, 0
	local moving = u.path ~= nil or u.follow == true
	if s == "climb" then
		local c = u.climb
		local f = math.clamp((t - c.t0) / c.dur, 0, 1)
		local lad = c.ladder
		u.pos = lad.base:Lerp(lad.top, f) + V3(0.75, 0, 0)
		u.dir = V3(-1, 0, 0)
		swing = math.sin(t * 11 + u.ph) * 0.6
		lean = 0.3
		moving = true
		if f >= 1 and c.onTop then
			local cb = c.onTop
			c.onTop = nil
			cb(u)
		end
	elseif s == "cheer" then
		bob = math.abs(math.sin(t * 8 + u.ph)) * 0.8
		moving = true
	elseif moving then
		if s == "walk" then
			swing = math.sin(t * 9 + u.ph) * 0.45
			bob = math.abs(math.sin(t * 9 + u.ph)) * 0.1
		else
			swing = math.sin(t * 14 + u.ph) * 0.75
			bob = math.abs(math.sin(t * 14 + u.ph)) * 0.16
			lean = 0.2
		end
	end
	if u.face and not moving then
		local d = flat(u.face - u.pos)
		if d.Magnitude > 0.1 then
			u.dir = d.Unit
		end
		u.face = nil
		u.dirty = true
	end
	if moving or u.dirty then
		u.dirty = false
		poseSoldier(u, facing(u.pos + V3(0, bob, 0), u.dir) * ANG(0, 0, -lean), swing, u.kneel and s == "shoot" and not moving)
	end
end

-- ---------- veículos (tanques, artilharia, caminhões, aríete) ----------
local function vehicle(kind: string, model: Model, pos: Vector3, dir: Vector3, muzzle: Vector3?): any
	local parts, offs = {}, {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			table.insert(offs, d.CFrame)
		end
	end
	local u = { kind = kind, model = model, parts = parts, offs = offs, pos = pos, dir = dir, tdir = dir, state = "idle", alive = true, dirty = true, muzzle = muzzle, kick = -9, nxt = 0, spd = 0 }
	table.insert(S.units, u)
	return u
end
local function enemyTint(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local c = d.Color
			if c.R + c.G + c.B > 0.4 and d.Material ~= M.Glass then
				d.Color = c:Lerp(COL.gray, 0.55)
			end
			d.CastShadow = false
		end
	end
end
local function redFlag(m: Model, x: number, y: number)
	local pole = Instance.new("Part")
	pole.Anchored = true
	pole.CanCollide = false
	pole.Size = V3(0.1, 2.2, 0.1)
	pole.CFrame = CF(x, y + 1.1, -0.5)
	pole.Color = COL.pole
	pole.Material = M.Metal
	pole.Parent = m
	local f = Instance.new("Part")
	f.Anchored = true
	f.CanCollide = false
	f.Size = V3(0.06, 0.8, 1.2)
	f.CFrame = CF(x, y + 1.8, -1.1)
	f.Color = COL.red
	f.Material = M.Fabric
	f.Parent = m
end
local function newTank(pos: Vector3, tier: number): any
	local m = Units.build(S.folder, "tnk", tier)
	enemyTint(m)
	local k = ({ 0.8, 1, 1.2 })[tier]
	local len = ({ 2.2, 3.2, 4.4 })[tier]
	redFlag(m, -1.6 * k, 2.4 * k)
	local u = vehicle("tank", m, pos, V3(-1, 0, 0), V3((0.7 + len) * k, 2.0 * k, 0))
	u.k = k
	return u
end
local function newArt(pos: Vector3, tier: number): any
	local m = Units.build(S.folder, "art", tier)
	enemyTint(m)
	local mz = ({ V3(3, 1.6, 0), V3(3.7, 2.8, 0), V3(0.7, 3, 0) })[tier]
	local u = vehicle("art", m, pos, V3(-1, 0, 0), mz)
	u.rocket = tier == 3
	return u
end
local function newTruck(pos: Vector3): any
	local m = Instance.new("Model")
	m.Name = "Caminhao"
	m.Parent = S.folder
	local function add(size: Vector3, cf: CFrame, col: Color3, mat: Enum.Material?, shape: Enum.PartType?)
		local p = P(size, cf, col, mat, shape)
		p.Parent = m
	end
	add(V3(6.6, 0.5, 2.4), CF(0, 0.95, 0), COL.iron, M.Metal)
	add(V3(2.0, 1.8, 2.3), CF(2.2, 2.05, 0), COL.truck, M.Metal)
	add(V3(1.1, 1.1, 2.1), CF(3.6, 1.7, 0), COL.truck, M.Metal)
	add(V3(0.12, 0.8, 2.0), CF(3.21, 2.45, 0), hex("#20262e"), M.Glass)
	add(V3(4.0, 2.2, 2.5), CF(-1.1, 2.3, 0), COL.canvas, M.Fabric)
	for _, x in { 2.6, -0.6, -2.2 } do
		add(V3(2.6, 1.25, 1.25), CF(x, 0.62, 0) * ANG(0, PI / 2, 0), hex("#1e1e1e"), M.SmoothPlastic, CYL)
	end
	redFlag(m, 1.4, 2.95)
	return vehicle("truck", m, pos, V3(-1, 0, 0), nil)
end
local function newRam(pos: Vector3): any
	local m = Instance.new("Model")
	m.Name = "Ariete"
	m.Parent = S.folder
	local logIdx = 0
	local list = {}
	local function add(size: Vector3, cf: CFrame, col: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
		local p = P(size, cf, col, mat, shape)
		p.Parent = m
		table.insert(list, p)
		return p
	end
	add(V3(5.2, 0.5, 3), CF(0, 0.95, 0), COL.ramWood, M.WoodPlanks)
	for _, x in { 1.6, -1.6 } do
		add(V3(3.3, 1.4, 1.4), CF(x, 0.7, 0) * ANG(0, PI / 2, 0), hex("#3a2a1a"), M.Wood, CYL)
	end
	for _, z in { 1.4, -1.4 } do
		add(V3(5, 2.2, 0.25), CF(0, 2.3, z), COL.ramWood, M.WoodPlanks)
		add(V3(5.6, 0.3, 2.1), CF(0, 3.75, z * 0.55) * ANG(z > 0 and 0.62 or -0.62, 0, 0), COL.hide, M.Fabric)
	end
	add(V3(6.4, 0.95, 0.95), CF(0.9, 2.0, 0), hex("#5a3e22"), M.Wood, CYL)
	logIdx = #list
	add(V3(0.8, 1.2, 1.2), CF(4.1, 2.0, 0), COL.iron, M.Metal, CYL)
	redFlag(m, -2.2, 4.1)
	local u = vehicle("ram", m, pos, V3(-1, 0, 0), nil)
	-- índices do tronco e da ponta de ferro (balançam ao bater)
	for i, p in u.parts do
		if p == list[logIdx] or p == list[logIdx + 1] then
			u.logs = u.logs or {}
			table.insert(u.logs, i)
		end
	end
	return u
end
local function updVehicle(u: any, dt: number)
	local t = S.t
	local moving = u.path ~= nil
	if moving then
		stepMove(u, dt)
	end
	local kick = t - u.kick
	local logSwing = 0
	if u.kind == "ram" and u.hit then
		local f = (t - u.hit) / 1.05
		if f < 1 then
			-- recua devagar e bate de uma vez
			logSwing = if f < 0.8 then -1.6 * smooth(f / 0.8) else -1.6 + 2.4 * ((f - 0.8) / 0.2)
			moving = true
		end
	end
	if not (moving or u.dirty or kick < 0.3) then
		return
	end
	u.dirty = false
	local base = facing(u.pos, u.dir)
	if u.tilt then
		base *= u.tilt
	end
	if kick < 0.3 then
		base *= CF(-0.5 * (1 - kick / 0.3), 0, 0)
	elseif u.path and u.kind ~= "ram" then
		base *= ANG(0, 0, math.sin(t * 7 + u.pos.X) * 0.012)
	end
	for i, p in u.parts do
		p.CFrame = base * u.offs[i]
	end
	if u.logs then
		for _, i in u.logs do
			u.parts[i].CFrame = base * CF(logSwing, 0, 0) * u.offs[i]
		end
	end
end
-- veículo destruído: escurece, inclina, pega fogo e solta fumaça
local function wreck(u: any, big: boolean?)
	if not u.alive then
		return
	end
	u.alive = false
	u.path = nil
	explode(u.pos, big and 1.8 or 1.4, true)
	for _, p in u.parts do
		p.Color = p.Color:Lerp(COL.wreck, 0.75)
	end
	u.tilt = ANG(0.08 * (S.r() - 0.5), 0, 0.1 * (S.r() - 0.5))
	u.dirty = true
	fireAt(u.pos + V3(0, 1.6, 0), big and 1.3 or 1)
	smokeAt(u.pos + V3(0, 3, 0), big and 2.4 or 1.8, 0.4)
end

-- ---------- aviões: passagem rasante de três aviões soltando bombas ----------
-- voam pelos pontos pts (com as filas deslocadas por lanes); drops = frações do voo em que cada um solta a bomba
local function flyover(col: Color3, t0: number, dur: number, pts: { Vector3 }, lanes: { Vector3 }, drops: { number }, onBomb: (Vector3) -> ())
	for i, off in lanes do
		local m = B.plane(S.folder, col)
		local parts, offs = {}, {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
				table.insert(offs, d.CFrame)
				d.CFrame = FAR
			end
		end
		local path, total = {}, 0
		for j, p in pts do
			path[j] = p + off
			if j > 1 then
				total += (pts[j] - pts[j - 1]).Magnitude
			end
		end
		table.insert(S.planes, { parts = parts, offs = offs, t0 = t0 + (i - 1) * 0.12, dur = dur, path = path, total = total, drops = table.clone(drops), onBomb = onBomb, ph = i })
	end
end
local function updPlanes()
	local t = S.t
	for _, pl in S.planes do
		local f = (t - pl.t0) / pl.dur
		if f >= 0 and f <= 1 then
			-- posição na linha quebrada e direção (suavizada perto das curvas)
			local d = f * pl.total
			local pos, dir = pl.path[1], pl.path[2] - pl.path[1]
			for j = 2, #pl.path do
				local seg = pl.path[j] - pl.path[j - 1]
				local len = seg.Magnitude
				if d <= len or j == #pl.path then
					local k = math.clamp(d / len, 0, 1)
					pos = pl.path[j - 1] + seg * k
					dir = seg
					if j < #pl.path and k > 0.75 then
						dir = seg.Unit:Lerp((pl.path[j + 1] - pl.path[j]).Unit, (k - 0.75) * 2)
					end
					break
				end
				d -= len
			end
			local bank = if dir.Z < -0.1 then 0.45 else math.sin(t * 2 + pl.ph) * 0.1
			local base = CFrame.lookAt(pos, pos + dir) * ANG(0, 0, bank)
			for i, p in pl.parts do
				p.CFrame = base * pl.offs[i]
			end
			for j = #pl.drops, 1, -1 do
				if f >= pl.drops[j] then
					table.remove(pl.drops, j)
					pl.onBomb(pos)
				end
			end
		elseif f > 1 and not pl.gone then
			pl.gone = true
			for _, p in pl.parts do
				p.CFrame = FAR
			end
		end
	end
end

-- ---------- escadas (sobem encostadas na muralha) ----------
local LAD_LEN = 9.6
local LAD_ANGLE = 0.3
local function newLadder(z: number): any
	local parts, offs = {}, {}
	for _, sz in { -0.62, 0.62 } do
		table.insert(parts, P(V3(0.26, LAD_LEN, 0.26), FAR, COL.ladder, M.Wood))
		table.insert(offs, CF(0, LAD_LEN / 2, sz))
	end
	for i = 1, 4 do
		table.insert(parts, P(V3(0.18, 0.18, 1.3), FAR, COL.ladder, M.Wood))
		table.insert(offs, CF(0, i * LAD_LEN / 5, 0))
	end
	local base = V3(FACE_X + LAD_LEN * math.sin(LAD_ANGLE) + 0.2, 0, z)
	local l = { parts = parts, offs = offs, z = z, base = base, top = base + V3(-LAD_LEN * math.sin(LAD_ANGLE), LAD_LEN * math.cos(LAD_ANGLE) - 0.5, 0), state = "carry", queue = {} }
	table.insert(S.ladders, l)
	return l
end
local function poseLadder(l: any, basePos: Vector3, angle: number)
	local cf = CF(basePos) * ANG(0, 0, angle)
	for i, p in l.parts do
		p.CFrame = cf * l.offs[i]
	end
end
local function updLadder(l: any)
	local t = S.t
	if l.state == "carry" then
		local c = l.carrier
		if c and c.alive then
			-- deitada no ombro, com a ponta de cima na frente
			local fwd = c.dir
			local side = V3(-fwd.Z, 0, fwd.X)
			local b = c.pos + fwd * -7 + side * 0.55 + V3(0, 1.85 * K, 0)
			local ang = math.atan2(fwd.Z, fwd.X)
			local cf = CF(b) * ANG(0, -ang, 0) * ANG(0, 0, -PI / 2 + 0.03)
			for i, p in l.parts do
				p.CFrame = cf * l.offs[i]
			end
			l.from = b
		end
	elseif l.state == "raise" then
		local f = smooth((t - l.t0) / 0.9)
		local b = l.from:Lerp(l.base, f)
		poseLadder(l, b, PI / 2 + (LAD_ANGLE - PI / 2) * f)
		if f >= 1 then
			l.state = "up"
		end
	elseif l.state == "fall" then
		local f = math.clamp((t - l.t0) / 1.1, 0, 1)
		poseLadder(l, l.base, LAD_ANGLE - (LAD_ANGLE + PI / 2 - 0.05) * f * f)
		if f >= 1 then
			l.state = "down"
		end
	end
end

-- ---------- portão de madeira (só durante o cerco) ----------
local function newDoor(): any
	local leaves = {}
	for _, side in { -1, 1 } do
		local hinge = CF(DOOR_X, 4.7, GZ + side * 7)
		local parts, offs = {}, {}
		table.insert(parts, P(V3(0.8, 9.4, 7), FAR, COL.door, M.WoodPlanks))
		table.insert(offs, CF(0, 0, -side * 3.5))
		for _, y in { -3, 0.4, 3.4 } do
			table.insert(parts, P(V3(0.95, 0.5, 7), FAR, COL.iron, M.Metal))
			table.insert(offs, CF(0.05, y, -side * 3.5))
		end
		table.insert(leaves, { hinge = hinge, side = side, parts = parts, offs = offs })
	end
	return { leaves = leaves, open = 0, shakeT = -9, dmg = 0 }
end
local function poseDoor(d: any)
	local t = S.t
	local sh = t - d.shakeT
	local push = if sh >= 0 and sh < 0.25 then -0.35 * (1 - sh / 0.25) else 0
	for _, lf in d.leaves do
		local cf = lf.hinge * CF(push, 0, 0) * ANG(0, lf.side * 1.75 * d.open, 0)
		for i, p in lf.parts do
			p.CFrame = cf * lf.offs[i]
		end
	end
end

-- ---------- câmera do cerco (tomadas com cortes) ----------
local function shot(t: number, t0: number, t1: number, p0: Vector3, p1: Vector3, l0: Vector3, l1: Vector3): CFrame
	local f = smooth((t - t0) / (t1 - t0))
	return CFrame.lookAt(p0:Lerp(p1, f), l0:Lerp(l1, f))
end
function Siege.camAt(t: number, win: boolean): CFrame
	local cf: CFrame
	if t < 4.4 then
		-- atrás da onda que marcha para a muralha
		cf = shot(t, 0, 4.4, V3(296, 13, 74), V3(280, 15, 70), V3(200, 6, 64), V3(196, 7, 64))
	elseif t < 9.8 then
		-- vista alta do campo: blocos, tanques, caminhões e a carga
		cf = shot(t, 4.4, 9.8, V3(262, 34, 30), V3(248, 31, 38), V3(205, 2, 76), V3(198, 2, 76))
	elseif t < T_OUT then
		-- de perto: escadas na muralha e o aríete no portão
		cf = shot(t, 9.8, T_OUT, V3(208, 12, 82), V3(213, 14, 85), V3(183, 7, 88), V3(184, 6, 69))
	elseif win then
		-- a muralha vence: abre para a barragem e a retirada
		cf = shot(t, T_OUT, Siege.DUR, V3(213, 14, 85), V3(250, 34, 66), V3(184, 6, 69), V3(198, 3, 67))
	elseif t < 15.6 then
		cf = shot(t, T_OUT, 15.6, V3(213, 14, 85), V3(220, 18, 86), V3(184, 6, 69), V3(184, 5, 66))
	else
		-- invasão: de dentro da base, o portão em chamas
		cf = shot(t, 15.6, Siege.DUR, V3(134, 19, 66), V3(143, 16, 64), V3(180, 5, 64), V3(180, 4, 64))
	end
	local sh = if S then S.shake else 0
	if sh > 0.02 then
		cf *= CF(math.sin(t * 47) * sh, math.sin(t * 59 + 1) * sh, 0)
	end
	return cf
end

-- ---------- montagem da batalha ----------
local function pick(list: { any }, ok: (any) -> boolean): any
	local n = 0
	for _, u in list do
		if ok(u) then
			n += 1
		end
	end
	if n == 0 then
		return nil
	end
	local k = math.floor(S.r() * n) + 1
	for _, u in list do
		if ok(u) then
			k -= 1
			if k == 0 then
				return u
			end
		end
	end
	return nil
end
local function aliveEnemy(u: any): boolean
	return u.alive and u.state ~= "hidden" and u.pos.X < 268
end
local function at(time: number, fn: () -> ())
	table.insert(S.events, { at = time, fn = fn })
end
-- soldados perto de uma explosão: morrem arremessados (exceto os protegidos)
local function blast(pos: Vector3, rad: number, chance: number)
	for _, u in S.units do
		if u.kind == "sold" and u.alive and u.enemy and not u.keep and u.state ~= "hidden" then
			local d = flat(u.pos - pos)
			if d.Magnitude < rad and S.r() < chance then
				local away = if d.Magnitude > 0.1 then d.Unit else V3(1, 0, 0)
				kill(u, flat(u.pos) + away * (2.5 + S.r() * 2.5), 2.5 + S.r() * 2, true)
			end
		end
	end
end
-- defensores perto de um tiro na muralha: caem para fora da muralha
local function wallBlast(pos: Vector3, rad: number)
	for _, d in S.defs do
		if d.alive and (d.pos - pos).Magnitude < rad and S.defDead < S.defMax then
			S.defDead += 1
			kill(d, V3(FACE_X + 2.5 + S.r() * 3, 0, d.pos.Z + (S.r() - 0.5) * 3), 2, true)
		end
	end
end
-- marca de tiro na muralha (mancha escura e entulho no pé)
local function wallMark(pos: Vector3)
	if #S.marks >= 12 then
		return
	end
	local p = P(V3(0.14, 2.4 + S.r() * 1.5, 2.6 + S.r() * 2), CF(FACE_X + 0.08, math.clamp(pos.Y, 2.5, 6.5), pos.Z) * ANG(S.r() - 0.5, 0, 0), COL.scorch, M.Slate)
	p.Transparency = 0.2
	table.insert(S.marks, p)
	for i = 1, 2 do
		local q = P(V3(1, 0.7, 1.2) * (0.7 + S.r() * 0.6), CF(FACE_X + 1 + S.r() * 2, 0.35, pos.Z + (i - 1.5) * 1.6) * ANG(0, S.r() * 2, 0.3), hex("#c39a66"), M.Sandstone)
		q.CastShadow = false
	end
end
local function wallTarget(): Vector3
	local r = S.r()
	if r < 0.18 then
		return V3(WALL_X + (S.r() - 0.5) * 4, TOWER_Y + 0.5, GZ + (S.r() < 0.5 and -9.5 or 9.5))
	elseif r < 0.32 then
		return V3(DOOR_X + 0.4, 3 + S.r() * 5, GZ + (S.r() - 0.5) * 10)
	end
	local z = if S.r() < 0.6 then 76 + S.r() * 32 else 22 + S.r() * 28
	return V3(FACE_X + (S.r() - 0.3) * 2, 4 + S.r() * 5, z)
end
-- tiro de canhão/artilharia que acerta a muralha
local function hitWall(p: Vector3, k: number)
	explode(p, k, false)
	if p.Y < 9 and math.abs(p.Z - GZ) > 8 then
		wallMark(p)
	end
	if math.abs(p.Z - GZ) < 7.5 and p.Y < 9.5 and S.door then
		S.door.shakeT = S.t
	end
	wallBlast(p, 3.2)
end

local function build(win: boolean, tier: number)
	local r = S.r
	-- portão de madeira reforçado
	S.door = newDoor()
	poseDoor(S.door)
	-- defensores nas ameias (entre os merlões), no portão e nas torres do portão
	local function guard(x: number, y: number, z: number)
		local d = newSoldier(V3(x, y, z), V3(1, 0, 0), false)
		d.state = "guard"
		d.aim = true
		d.nxt = 1 + r() * 2
		table.insert(S.defs, d)
	end
	for z = 24, 112, 4 do
		if (z <= 52 or z >= 80) and z ~= 40 and z ~= 92 then
			guard(WALL_X + 0.9, WALK_Y, z)
		end
	end
	for _, z in { 60.5, 64, 67.5 } do
		guard(WALL_X + 1.2, BEAM_Y, z)
	end
	for _, z in { 52.7, 54.6, 73.4, 75.3 } do
		guard(WALL_X + 2.6, TOWER_Y, z)
	end
	S.defMax = if win then 5 else #S.defs
	-- canhões da muralha: dois nas torres do portão e dois no caminho de ronda
	local function gun(x: number, y: number, z: number)
		local cf = CF(x, y, z)
		P(V3(1.8, 0.8, 1.8), cf * CF(0, 0.4, 0), COL.iron, M.Metal)
		P(V3(0.25, 1.3, 2.0), cf * CF(0.8, 1.3, 0), COL.gun, M.Metal)
		P(V3(3.6, 0.6, 0.6), cf * CF(1.6, 1.3, 0) * ANG(0, 0, 0.12), hex("#2a2e26"), M.Metal, CYL)
		table.insert(S.guns, { pos = cf * V3(3.4, 1.55, 0), nxt = 1.2 + r() * 1.5 })
	end
	gun(WALL_X - 0.5, TOWER_Y, GZ - 7.7)
	gun(WALL_X - 0.5, TOWER_Y, GZ + 7.7)
	gun(WALL_X - 0.8, WALK_Y, 40)
	gun(WALL_X - 0.8, WALK_Y, 92)
	-- aríete com a guarnição, pela avenida
	local ram = newRam(V3(262, 0, GZ))
	S.ram = ram
	at(T_MARCH - 0.6, function()
		goTo(ram, { V3(DOOR_X + 5.7, 0, GZ) }, (262 - DOOR_X - 5.7) / (9.2 - T_MARCH + 0.6), "move", function(u)
			u.hit = S.t
			u.atGate = true
		end)
	end)
	local crew = {}
	for i, o in { { -1.2, -2.3 }, { 1.4, -2.3 }, { -1.2, 2.3 }, { 1.4, 2.3 } } do
		local s = newSoldier(V3(262 + o[1], 0, GZ + o[2]), V3(-1, 0, 0), true)
		s.keep = true
		s.crew = o
		s.aim = i % 2 == 0
		table.insert(crew, s)
	end
	S.crew = crew
	-- tanques: dois na avenida, dois no gramado sul e um no norte
	local tanks = {}
	local function tank(p0: Vector3, p1: Vector3, arrive: number)
		local tk = newTank(p0, tier)
		at(0.3, function()
			goTo(tk, { p1 }, (p0 - p1).Magnitude / (arrive - 0.3), "move")
		end)
		tk.nxt = 3 + r() * 2
		table.insert(tanks, tk)
		return tk
	end
	tank(V3(280, 0, GZ - 0.4), V3(210, 0, GZ - 0.4), 8.2)
	tank(V3(294, 0, GZ + 0.4), V3(224, 0, GZ + 0.4), 8.6)
	tank(V3(286, 0, 69.5), V3(222, 0, 69.5), 8)
	tank(V3(300, 0, 84), V3(236, 0, 84), 8.4)
	tank(V3(304, 0, 55.5), V3(246, 0, 55.5), 8.8)
	S.tanks = tanks
	-- artilharia ao fundo
	local arts = {}
	for _, p in { V3(292, 0, 77), V3(302, 0, 86), V3(300, 0, 53) } do
		local a = newArt(p, tier)
		a.nxt = 2.4 + r() * 1.6
		table.insert(arts, a)
	end
	S.arts = arts
	-- caminhões que trazem a segunda leva
	local trucks = {}
	for i, z in { GZ - 1.5, GZ + 1.5 } do
		local tr = newTruck(V3(306 + i * 14, 0, z))
		at(0.2, function()
			goTo(tr, { V3(252 + i * 14, 0, z) }, 54 / 6.6, "move", function(u)
				u.parked = S.t
			end)
		end)
		table.insert(trucks, tr)
	end
	S.trucks = trucks

	-- infantaria: equipes de escada, blocos de tiro e a leva dos caminhões
	local walkT = T_CHARGE - T_MARCH
	local function soldier(p0: Vector3, approach: Vector3, flag: boolean?): any
		local s = newSoldier(p0, V3(-1, 0, 0), true, flag)
		s.app = approach
		at(T_MARCH + r() * 0.3, function()
			if s.alive then
				goTo(s, { approach }, (approach - p0).Magnitude / walkT, "walk")
			end
		end)
		return s
	end
	-- escadas: 2 carregadores + 2 que sobem depois
	local function ladderTeam(x0: number, zStart: number, zWall: number, via: Vector3?)
		local lad = newLadder(zWall)
		local mates = {}
		local front = soldier(V3(x0, 0, zStart), V3(x0 - 36, 0, zStart))
		local back = soldier(V3(x0 + 5.6, 0, zStart), V3(x0 - 30.4, 0, zStart))
		front.keep = true
		back.keep = true
		lad.carrier = front
		for j, o in { { 1.6, 1.7 }, { 4.2, 1.7 } } do
			mates[j] = soldier(V3(x0 + o[1], 0, zStart + o[2]), V3(x0 - 36 + o[1], 0, zStart + o[2]))
			mates[j].keep = true
		end
		local queue = { front, back, mates[1], mates[2] }
		lad.queue = queue
		local stopX = FACE_X + 2.6
		at(T_CHARGE + r() * 0.2, function()
			local function path(dz: number, dx: number): { Vector3 }
				local pts = {}
				if via then
					table.insert(pts, via + V3(dx, 0, dz))
				end
				table.insert(pts, V3(stopX + 7 + dx, 0, zWall + dz))
				table.insert(pts, V3(stopX + dx, 0, zWall + dz))
				return pts
			end
			local function wait(u: any)
				u.state = "shoot"
				u.aim = true
				u.face = V3(WALL_X, 0, u.pos.Z)
				u.nxt = S.t + S.r()
			end
			goTo(front, path(0, 0), 10.5, "run", function()
				lad.t0 = S.t
				lad.state = "raise"
			end)
			goTo(back, path(0, 5.6), 10.5, "run", wait)
			goTo(mates[1], path(1.8, 2.8), 10, "run", wait)
			goTo(mates[2], path(-1.8, 3.6), 10, "run", wait)
		end)
		lad.team = queue
		return lad
	end
	ladderTeam(250, 77, 80)
	ladderTeam(256, 83, 87)
	ladderTeam(262, 89, 96)
	ladderTeam(252, 51, 44, V3(213, 0, 43))
	ladderTeam(262, 57, 30, V3(214, 0, 41))
	-- blocos com bandeira: atiram parados perto da muralha
	local function block(cx: number, cz: number, rows: number, cols: number, tx: number, tz: number, via: Vector3?)
		for row = 0, rows - 1 do
			for col = 0, cols - 1 do
				local dz = (col - (cols - 1) / 2) * 2.3
				local dx = row * 2.4
				local s = soldier(V3(cx + dx, 0, cz + dz), V3(cx + dx - 36, 0, cz + dz), row == 0 and col == 1)
				local tgt = V3(tx + dx * 1.2 + r() * 1.5, 0, tz + dz * 1.3 + (r() - 0.5))
				at(T_CHARGE + 0.2 + r() * 0.4, function()
					if s.alive then
						local pts = {}
						if via then
							table.insert(pts, via + V3(dx, 0, dz))
						end
						table.insert(pts, tgt)
						goTo(s, pts, 9 + r() * 1.5, "run", function(u)
							u.state = "shoot"
							u.aim = true
							u.face = V3(WALL_X, 0, u.pos.Z)
							u.nxt = S.t + r() * 0.8
						end)
					end
				end)
			end
		end
	end
	block(262, 77, 3, 5, 194, 74)
	block(272, 54, 2, 4, 192, 30, V3(214, 0, 44))
	-- segunda leva: desce dos caminhões e corre para a linha de tiro
	for i = 1, 10 do
		local tr = trucks[(i % 2) + 1]
		local s = newSoldier(V3(0, 0, 0), V3(-1, 0, 0), true, i == 3)
		s.state = "hidden"
		setVisible(s, false)
		local tz = if i % 2 == 0 then 66 + i * 1.6 else 70 + i * 1.8
		local tgt = V3(202 + r() * 8, 0, tz)
		at(7.2 + i * 0.22, function()
			if not tr.alive then
				return
			end
			s.pos = tr.pos + V3(3.6, 0, (r() - 0.5) * 1.4)
			setVisible(s, true)
			goTo(s, { tr.pos + V3(5, 0, (i % 2 == 0) and 3 or -3), tgt }, 9.5, "run", function(u)
				u.state = "shoot"
				u.aim = true
				u.face = V3(WALL_X, 0, u.pos.Z)
			end)
		end)
	end
	-- reservas pela avenida (entram no fim)
	for i = 1, 6 do
		local s = newSoldier(V3(296 + i * 2.5, 0, GZ + (i % 2 == 0 and -1.8 or 1.8)), V3(-1, 0, 0), true, i == 1)
		s.state = "hidden"
		setVisible(s, false)
		s.reserve = true
		at(8 + i * 0.25, function()
			setVisible(s, true)
			s.state = "run"
			goTo(s, { V3(214 + i * 1.5, 0, GZ + (i % 2 == 0 and -2.2 or 2.2)) }, 10, "run", function(u)
				u.state = "shoot"
				u.aim = true
				u.face = V3(WALL_X, 0, u.pos.Z)
			end)
		end)
	end
end

-- ---------- tiros durante a batalha ----------
local function fire(win: boolean)
	local t = S.t
	local r = S.r
	-- defensores
	if t > 2.2 then
		for _, d in S.defs do
			if d.alive and t >= d.nxt and d.state == "guard" then
				d.nxt = t + (if t > T_OUT and win then 0.35 else 0.7) + r() * 0.9
				local target = nil
				if r() < 0.5 then
					target = pick(S.units, function(u)
						return u.kind == "sold" and u.alive and u.state == "climb" and math.abs(u.pos.Z - d.pos.Z) < 14
					end)
				end
				target = target or pick(S.units, function(u)
					return u.kind == "sold" and aliveEnemy(u) and math.abs(u.pos.Z - d.pos.Z) < 40
				end)
				if target then
					local from = facing(d.pos, d.dir) * MUZZLE
					local to = target.pos + V3(0, 1.6, 0) + V3(r() - 0.5, r() - 0.5, r() - 0.5) * 1.5
					flash(from, 0.7)
					tracer(from, to, COL.tracerD, 0.18)
					local pk = if win then 0.12 else 0.05
					if not target.keep and target.state ~= "climb" and r() < pk then
						kill(target)
					end
				end
			end
		end
	end
	-- canhões da muralha (granadas em arco sobre a onda)
	if t > 1.4 and t < T_OUT + (if win then 4 else 0.5) then
		for _, g in S.guns do
			if t >= g.nxt then
				g.nxt = t + 1.6 + r() * 1.2
				local target = pick(S.units, function(u)
					return u.alive and u.state ~= "hidden" and u.kind == "sold" and u.pos.X > 196 and u.pos.X < 300
				end)
				if target then
					local aim = target.pos + V3((r() - 0.5) * 4, 0, (r() - 0.5) * 4)
					flash(g.pos, 2.2)
					puff(g.pos + V3(1.5, 0, 0), 2, 1.4, COL.smokeL, 3)
					shell(g.pos, aim, 8 + (aim - g.pos).Magnitude * 0.08, 0.9 + (aim - g.pos).Magnitude * 0.006, false, function(p)
						explode(p, 1, true)
						blast(p, 3.2, if win then 0.8 else 0.45)
					end)
				end
			end
		end
	end
	if t > T_OUT + 0.3 and win then
		return
	end
	-- infantaria inimiga atirando na muralha
	if t > 4 then
		for _, u in S.units do
			if u.kind == "sold" and u.enemy and u.alive and (u.state == "shoot" or u.state == "onwall" or (u.state == "walk" and t > 5)) and t >= u.nxt then
				u.nxt = t + (if u.state == "walk" then 2.2 else 1.1) + r() * 1.6
				local target = pick(S.defs, function(d)
					return d.alive and math.abs(d.pos.Z - u.pos.Z) < 30
				end)
				if target then
					u.aim = true
					u.dirty = true
					local from = facing(u.pos, u.dir) * MUZZLE
					local to = target.pos + V3(0, 1.5, 0) + V3(r() - 0.5, r() - 0.3, r() - 0.5) * 2.2
					flash(from, 0.6)
					tracer(from, to, COL.tracerE, 0.2)
					if r() < (if win then 0.025 else 0.07) and S.defDead < S.defMax then
						S.defDead += 1
						kill(target)
					elseif r() < 0.3 then
						grow("neon", to, to, V3(0.5, 0.5, 0.5), V3(1, 1, 1), 0, 1, 0.12, COL.tracerD)
					end
				end
			end
		end
	end
	-- tanques: tiro direto no portão e na muralha
	for _, tk in S.tanks do
		if tk.alive and t > 3 and t >= tk.nxt then
			tk.nxt = t + 2 + r() * 1.6
			tk.kick = t
			local from = facing(tk.pos, tk.dir) * tk.muzzle
			local to = if r() < 0.45 then V3(DOOR_X + 0.4, 2.5 + r() * 5, GZ + (r() - 0.5) * 10) else wallTarget()
			flash(from, 2.4)
			puff(from, 1.8, 1.2, COL.smokeL, 2)
			tracer(from, to, COL.tracerE, 0.16)
			S.pending = S.pending or {}
			table.insert(S.pending, { at = t + 0.16, p = to, k = 1.1 })
		end
	end
	-- artilharia em arco (foguetes no nível 3)
	for _, a in S.arts do
		if a.alive and t >= a.nxt then
			a.nxt = t + (if a.rocket then 3.2 else 2.2) + r() * 1.2
			a.kick = t
			local n = if a.rocket then 4 else 1
			for j = 1, n do
				local from = facing(a.pos, a.dir) * a.muzzle + V3(0, 0, (j - 2.5) * 0.4)
				local to = wallTarget()
				flash(from, a.rocket and 1.4 or 2.6)
				puff(from, 2, 1.6, COL.smokeL, 2)
				local dist = (to - from).Magnitude
				shell(from, to, 16 + dist * 0.12, 1.5 + dist * 0.004 + j * 0.12, a.rocket, function(p)
					hitWall(p, 1.1)
				end)
			end
		end
	end
	-- granadas pendentes dos tanques
	if S.pending then
		local i = 1
		while i <= #S.pending do
			local pe = S.pending[i]
			if t >= pe.at then
				hitWall(pe.p, pe.k)
				table.remove(S.pending, i)
			else
				i += 1
			end
		end
	end
end

-- ---------- roteiro: escadas, aríete e desfecho ----------
local function climbNext(lad: any, win: boolean)
	local i = (lad.ci or 0) + 1
	lad.ci = i
	local s = lad.queue[i]
	if not s then
		return
	end
	if not s.alive then
		climbNext(lad, win)
		return
	end
	-- vai até o pé da escada e sobe
	goTo(s, { lad.base + V3(0.8, 0, 0) }, 8, "run", function(u)
		u.state = "climb"
		u.climb = {
			t0 = S.t, dur = 2.2, ladder = lad,
			onTop = function(c)
				if win or i == 1 then
					-- derrubado lá de cima
					kill(c, V3(FACE_X + 3 + S.r() * 3, 0, lad.z + (S.r() - 0.5) * 4), 1.5, true)
				else
					c.state = "onwall"
					c.pos = V3(WALL_X + 0.6, WALK_Y, lad.z + (S.r() - 0.5))
					c.dir = V3(-1, 0, 0)
					c.aim = true
					c.dirty = true
					c.keep = true
					c.nxt = S.t + 0.3
					-- o defensor mais perto cai
					local near = pick(S.defs, function(d)
						return d.alive and math.abs(d.pos.Z - lad.z) < 6
					end)
					if near then
						kill(near)
					end
				end
			end,
		}
		u.dirty = true
	end)
	if i < #lad.queue then
		S.climbAt = S.climbAt or {}
		table.insert(S.climbAt, { at = S.t + 1.4, lad = lad })
	end
end

local function plan(win: boolean)
	-- o aríete bate a cada 1,05 s depois de chegar
	local function ramHits()
		local ram = S.ram
		if ram.atGate and S.t - (ram.hit or 0) >= 1.05 and S.t < T_BREACH then
			ram.hit = S.t
			S.door.shakeT = S.t + 0.84
		end
		if ram.hit and S.t >= ram.hit + 0.84 and not ram.hitDone and S.t < T_BREACH + 0.2 then
			ram.hitDone = true
			local p = V3(DOOR_X + 0.6, 2.2, GZ)
			flash(p, 1.6, COL.tracerD)
			puff(p + V3(0.6, 0, 0), 1.5, 1, COL.dust, 2, 0.3)
			S.shake = math.max(S.shake, 0.15)
		end
		if ram.hit and S.t < ram.hit + 0.84 then
			ram.hitDone = false
		end
	end
	S.ramHits = ramHits
	-- uma granada da torre acerta um tanque no meio da batalha
	if win then
		at(10.6, function()
			local tk = S.tanks[4]
			local g = S.guns[2]
			if tk and tk.alive then
				flash(g.pos, 2.4)
				shell(g.pos, tk.pos, 12, 1, false, function()
					wreck(tk)
					blast(tk.pos, 4, 1)
				end)
			end
		end)
	end
	if win then
		-- barragem final: canhões da muralha e baterias de dentro da base
		at(T_OUT, function()
			local targets = {}
			for _, list in { S.tanks, S.trucks, S.arts } do
				for _, v in list do
					if v.alive and v ~= S.tanks[1] then
						table.insert(targets, v)
					end
				end
			end
			for _ = 1, 9 do
				local s = pick(S.units, function(u)
					return u.kind == "sold" and aliveEnemy(u) and u.state ~= "climb" and u.pos.X > 186
				end)
				if s then
					table.insert(targets, { pos = s.pos, soldier = true })
				end
			end
			local origins = { V3(150, 3, 36), V3(150, 3, 92), V3(158, 3, 64) }
			for _, g in S.guns do
				table.insert(origins, g.pos)
			end
			for i, tg in targets do
				local o = origins[(i - 1) % #origins + 1]
				local p = tg.pos
				local launch = 0.12 * (i - 1)
				table.insert(S.events, {
					at = T_OUT + launch,
					fn = function()
						flash(o, 2.6)
						shell(o, p, 14 + (p - o).Magnitude * 0.1, 1.1, false, function(hp)
							if tg.parts then
								wreck(tg, tg.kind == "truck" or tg.kind == "art")
								blast(tg.pos, 4.5, 1)
							else
								explode(hp, 1.3, true)
								blast(hp, 4.5, 0.95)
							end
						end)
					end,
				})
			end
		end)
		-- esquadrilha amiga passa rasante e bombardeia o campo
		at(T_OUT + 1.3, function()
			-- cruzam o campo de norte a sul, rente à muralha, bombardeando quem sobrou
			flyover(hex("#4f6a3a"), S.t, 3.6, { V3(203, 17, -50), V3(203, 17, 180) }, { V3(0, 0, 0), V3(8, 1.5, -10), V3(16, -1, -20) }, { 0.46, 0.51, 0.56, 0.61 }, function(pos)
				local aim = V3(pos.X + 8, 0, pos.Z + (S.r() - 0.5) * 6)
				shell(pos - V3(0, 1, 0), aim, 0.5, 0.7, false, function(hp)
					explode(hp, 1.3, true)
					blast(hp, 4.5, 1)
					for _, v in S.units do
						if v.kind ~= "sold" and v.alive and v ~= S.tanks[1] and flat(v.pos - hp).Magnitude < 5 then
							wreck(v)
						end
					end
				end, true)
			end)
		end)
		-- escadas empurradas para trás
		for i, lad in S.ladders do
			at(T_OUT + 0.3 + i * 0.28, function()
				if lad.state == "up" then
					lad.state = "fall"
					lad.t0 = S.t
					for _, s in lad.queue do
						if s.alive and s.state == "climb" then
							kill(s, V3(FACE_X + 5 + S.r() * 4, 0, lad.z + (S.r() - 0.5) * 3), 1, true)
						end
					end
				end
			end)
		end
		-- quem sobrou foge pela avenida; o primeiro tanque recua
		at(T_OUT + 1.4, function()
			for _, u in S.units do
				if u.kind == "sold" and u.enemy and u.alive and u.state ~= "climb" then
					u.keep = false
					u.aim = false
					local dz = (S.r() - 0.5) * 10
					goTo(u, { V3(300 + S.r() * 30, 0, math.clamp(u.pos.Z + dz, 50, 92)) }, 10 + S.r() * 2, "flee")
				end
			end
			local tk = S.tanks[1]
			if tk.alive then
				goTo(tk, { tk.pos + V3(40, 0, 0) }, 5, "move")
				tk.lockDir = true
			end
			local ram = S.ram
			ram.atGate = false
			fireAt(ram.pos + V3(0, 3.5, 0), 1)
			smokeAt(ram.pos + V3(0, 4, 0), 1.6, 0.45)
		end)
		-- os defensores comemoram
		at(T_OUT + 2.4, function()
			for _, d in S.defs do
				if d.alive then
					d.state = "cheer"
					d.up = true
				end
			end
		end)
	else
		-- o portão cede
		at(T_BREACH, function()
			local door = S.door
			door.broken = S.t
			explode(V3(DOOR_X + 1, 2.5, GZ), 2.3, true)
			S.shake = 1
			for _, lf in door.leaves do
				for _, p in lf.parts do
					p.Color = p.Color:Lerp(COL.wreck, 0.6)
				end
			end
			fireAt(V3(DOOR_X - 0.5, 0.6, GZ - 5.5), 1.2)
			fireAt(V3(WALL_X + 1.5, BEAM_Y + 0.5, GZ + 3), 1)
			smokeAt(V3(WALL_X + 2, BEAM_Y + 1, GZ), 3, 0.3)
			Scene.setGateBar(1)
			S.gateOpened = true
		end)
		at(T_OUT, function()
			explode(V3(FACE_X, WALK_Y + 1, 86), 1.6, false)
			wallBlast(V3(FACE_X, WALK_Y, 86), 6)
			fireAt(V3(WALL_X, WALK_Y + 0.4, 86), 1)
			smokeAt(V3(WALL_X, WALK_Y + 2, 86), 2.4, 0.4)
		end)
		at(T_OUT + 0.6, function()
			explode(V3(FACE_X, WALK_Y + 1, 36), 1.5, false)
			wallBlast(V3(FACE_X, WALK_Y, 36), 6)
			smokeAt(V3(WALL_X, WALK_Y + 2, 36), 2, 0.45)
			smokeAt(V3(WALL_X, TOWER_Y + 1, GZ - 9.5), 1.8, 0.5)
		end)
		-- defensores que sobraram caem aos poucos
		for i = 1, 24 do
			at(T_OUT + 0.5 + i * 0.15, function()
				local d = pick(S.defs, function(x)
					return x.alive
				end)
				if d then
					kill(d)
				end
			end)
		end
		-- a onda entra pelo portão
		at(T_OUT + 0.1, function()
			local ram = S.ram
			ram.atGate = false
			goTo(ram, { V3(176, 0, GZ - 4.5), V3(170, 0, GZ - 5) }, 4, "move")
			local n = 0
			for _, u in S.units do
				if u.kind == "sold" and u.enemy and u.alive and u.state ~= "climb" and u.state ~= "onwall" and u.state ~= "hidden" then
					n += 1
					local lane = (n % 3 - 1) * 2.6
					local inside = V3(166 - S.r() * 26, 0, GZ + (S.r() - 0.5) * 16)
					local d = (u.pos - V3(196, 0, GZ)).Magnitude
					local start = T_OUT + 0.1 + d * 0.012 + S.r() * 0.3
					table.insert(S.events, {
						at = start,
						fn = function()
							if u.alive then
								u.keep = true
								u.aim = false
								goTo(u, { V3(197, 0, GZ + lane), V3(184, 0, GZ + lane), V3(174, 0, GZ + lane * 1.4), inside }, 10 + S.r() * 2, "run", function(x)
									x.state = "shoot"
									x.aim = true
									x.dirty = true
								end)
							end
						end,
					})
				end
			end
			local tk = S.tanks[1]
			if tk.alive then
				goTo(tk, { V3(192, 0, GZ + 2), V3(170, 0, GZ + 2.5), V3(158, 0, GZ + 3) }, 6, "move")
			end
			local tk2 = S.tanks[2]
			if tk2.alive then
				goTo(tk2, { V3(196, 0, GZ - 0.5) }, 5, "move")
			end
		end)
		-- bandeiras inimigas sobem nas torres do portão
		at(T_OUT + 0.8, function()
			for _, z in { GZ - 9.5, GZ + 9.5 } do
				local pole = P(V3(0.25, 7, 0.25), CF(WALL_X + 1.8, TOWER_Y - 3, z), COL.pole, M.Metal)
				local fl = P(V3(0.12, 2.4, 3.4), CF(WALL_X + 1.8, TOWER_Y - 3, z + 1.8), COL.red, M.Fabric)
				table.insert(S.raise, { p = pole, f = fl, z = z, t0 = S.t })
			end
		end)
	end
end

-- ---------- laço principal ----------
local function step(dt: number)
	local t = S.t
	local win = S.win
	while S.ei <= #S.events do
		-- eventos fora de ordem: acha o próximo vencido
		local best, bi = nil, 0
		for i = S.ei, #S.events do
			local e = S.events[i]
			if e.at <= t and (not best or e.at < best.at) then
				best, bi = e, i
			end
		end
		if not best then
			break
		end
		S.events[bi] = S.events[S.ei]
		S.events[S.ei] = best
		S.ei += 1
		best.fn()
	end
	-- guarnição do aríete acompanha
	local ram = S.ram
	for _, c in S.crew do
		if c.alive and (c.state == "form" or c.state == "push" or c.state == "walk") and ram.alive then
			if ram.path or c.state == "form" then
				c.pos = ram.pos + V3(c.crew[1], 0, c.crew[2])
				c.dir = ram.dir
				c.state = if ram.path then "walk" else "form"
				c.follow = ram.path ~= nil
				c.dirty = true
			elseif not ram.path and c.state ~= "push" then
				c.state = "push"
				c.follow = false
				c.pos = ram.pos + V3(c.crew[1] + 0.4, 0, c.crew[2] * 0.8)
				c.dirty = true
			end
		end
	end
	if S.ramHits then
		S.ramHits()
	end
	-- fila das escadas
	for _, lad in S.ladders do
		if lad.state == "up" and not lad.climbing then
			lad.climbing = true
			climbNext(lad, win)
		end
	end
	if S.climbAt then
		local i = 1
		while i <= #S.climbAt do
			local c = S.climbAt[i]
			if t >= c.at then
				table.remove(S.climbAt, i)
				if c.lad.state == "up" then
					climbNext(c.lad, win)
				end
			else
				i += 1
			end
		end
	end
	for _, u in S.units do
		if u.kind == "sold" then
			updSoldier(u, dt)
		else
			updVehicle(u, dt)
		end
	end
	for _, l in S.ladders do
		updLadder(l)
	end
	local door = S.door
	if door.broken then
		door.open = smooth((t - door.broken) / 0.35)
	end
	if (t >= door.shakeT and t - door.shakeT < 0.3) or door.broken then
		poseDoor(door)
	end
	for _, fl in S.raise do
		local f = smooth((t - fl.t0) / 1.6)
		local y = TOWER_Y - 3 + 6.5 * f
		fl.p.CFrame = CF(WALL_X + 1.8, y, fl.z)
		fl.f.CFrame = CF(WALL_X + 1.8, y + 2.1, fl.z + 1.8) * ANG(0, math.sin(t * 3 + fl.z) * 0.15, 0)
	end
	fire(win)
	updPlanes()
	updFx()
	S.shake *= 0.86
end

local function cleanup(sess: any)
	if sess.dead then
		return
	end
	sess.dead = true
	if sess.conn then
		sess.conn:Disconnect()
	end
	if sess.gateOpened then
		Scene.setGateBar(0)
	end
	for p, tr in sess.hidden do
		if p.Parent then
			p.Transparency = tr
		end
	end
	sess.folder:Destroy()
	if S == sess then
		S = nil
	end
	if sess.ctx.onDone then
		sess.ctx.onDone()
	end
end

-- ctx: { parent = Instance, onBoom = () -> ()?, onDone = () -> ()? }; devolve a duração até o resultado
function Siege.play(ctx: any, defWin: boolean, tier: number): number
	if S then
		cleanup(S)
	end
	tier = math.clamp(tier or 1, 1, 3)
	local folder = Instance.new("Folder")
	folder.Name = "Cerco"
	folder.Parent = ctx.parent
	local nat = hex("#2e5b9e")
	local sess: any = {
		ctx = ctx, folder = folder, t = 0, win = defWin, tier = tier, r = U.rng(tier * 131 + (defWin and 7 or 3)),
		units = {}, defs = {}, guns = {}, ladders = {}, fx = {}, pools = {}, smokes = {}, flames = {}, events = {}, ei = 1,
		scorches = {}, marks = {}, raise = {}, planes = {}, shake = 0, lastSnd = -9, defDead = 0, defMax = 0, nat = nat,
	}
	S = sess
	-- veículos da cidade (caminhão de suprimentos, ambulância, jipe) somem durante o cerco: passariam no meio da batalha
	local hidden = {}
	local VEIC = { Caminhao = true, Ambulancia = true, Jipe = true }
	if ctx.parent then
		for _, m in ctx.parent:GetDescendants() do
			if m:IsA("Model") and VEIC[m.Name] and not m:IsDescendantOf(folder) then
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") then
						hidden[p] = p.Transparency
						p.Transparency = 1
					end
				end
			end
		end
	end
	sess.hidden = hidden
	build(defWin, tier)
	plan(defWin)
	step(0)
	sess.conn = RunService.Heartbeat:Connect(function(dt: number)
		if sess.dead or S ~= sess then
			return
		end
		if not folder.Parent then
			cleanup(sess)
			return
		end
		sess.t += math.min(dt, 0.1)
		step(math.min(dt, 0.1))
		if sess.t >= T_END then
			cleanup(sess)
		end
	end)
	-- a batalha dirige a própria câmera (entra depois da tomada padrão de quem chamou)
	task.defer(function()
		if S == sess then
			Cam.cinema(function(tt: number)
				return Siege.camAt(tt, defWin)
			end, Siege.DUR)
		end
	end)
	return Siege.DUR
end
-- tempo atual da batalha (para as vistas de teste)
function Siege.time(): number
	return if S then S.t else -1
end

return Siege
