-- 7x Kingdom — animações das peças 3D (bandeiras, radares, bombas de petróleo, guindastes, veículos)
-- Um único laço por quadro move tudo; peças destruídas saem da lista e peças fora da tela ficam paradas.
local RunService = game:GetService("RunService")

local Anim = {}
type Entry = { p: BasePart, fn: (number) -> CFrame, vis: boolean }
local list: { Entry } = {}
local movers: { { m: Model, pts: { Vector3 }, speed: number, i: number, f: number, y: number, vis: boolean } } = {}
Anim.enabled = true
-- altura extra dos pivôs (acompanha B.lift quando o prédio fica em cima de um platô)
Anim.lift = 0
local function lifted(pivot: CFrame): CFrame
	return if Anim.lift ~= 0 then pivot + Vector3.new(0, Anim.lift, 0) else pivot
end

function Anim.add(part: BasePart, fn: (number) -> CFrame)
	table.insert(list, { p = part, fn = fn, vis = true })
end

-- gira no próprio eixo Y
function Anim.spin(part: BasePart, speed: number)
	local base = part.CFrame
	Anim.add(part, function(t)
		return base * CFrame.Angles(0, t * speed, 0)
	end)
end
-- balança em torno de um pivô (eixo Y do pivô): bandeiras, guindastes
function Anim.sway(part: BasePart, pivot: CFrame, amp: number, freq: number, phase: number?)
	pivot = lifted(pivot)
	local off = pivot:ToObjectSpace(part.CFrame)
	local ph = phase or math.random() * 6
	Anim.add(part, function(t)
		return pivot * CFrame.Angles(0, math.sin(t * freq + ph) * amp, 0) * off
	end)
end
-- gira em torno de um pivô (eixo Y), sem voltar: braço de guindaste, holofote
function Anim.orbit(part: BasePart, pivot: CFrame, speed: number)
	pivot = lifted(pivot)
	local off = pivot:ToObjectSpace(part.CFrame)
	Anim.add(part, function(t)
		return pivot * CFrame.Angles(0, t * speed, 0) * off
	end)
end
-- gangorra em torno do eixo Z do pivô: cavalo de bomba de petróleo
function Anim.rock(part: BasePart, pivot: CFrame, amp: number, freq: number, phase: number?)
	pivot = lifted(pivot)
	local off = pivot:ToObjectSpace(part.CFrame)
	local ph = phase or 0
	Anim.add(part, function(t)
		return pivot * CFrame.Angles(0, 0, math.sin(t * freq + ph) * amp) * off
	end)
end
-- sobe e desce
function Anim.bob(part: BasePart, amp: number, freq: number, phase: number?)
	local base = part.CFrame
	local ph = phase or math.random() * 6
	Anim.add(part, function(t)
		return base + Vector3.new(0, math.sin(t * freq + ph) * amp, 0)
	end)
end

-- modelo andando em circuito (pontos no chão; y = altura do pivô). start = distância já percorrida
function Anim.path(m: Model, pts: { Vector3 }, speed: number, y: number?, start: number?)
	local mv = { m = m, pts = pts, speed = speed, i = 1, f = 0, y = y or 0, vis = true }
	local d = start or 0
	for _ = 1, 200 do
		local a, b = pts[mv.i], pts[mv.i % #pts + 1]
		local len = math.max(0.1, (b - a).Magnitude)
		if d < len then
			mv.f = d / len
			break
		end
		d -= len
		mv.i = mv.i % #pts + 1
	end
	table.insert(movers, mv)
end

-- percorre os pontos uma única vez (depois de esperar "delay" segundos) e some no fim
function Anim.once(m: Model, pts: { Vector3 }, speed: number, y: number?, delay: number?)
	local mv = { m = m, pts = pts, speed = speed, i = 1, f = 0, y = y or 0, vis = true, once = true, wait = delay or 0 }
	local p, q = pts[1], pts[2] or pts[1]
	local dir = Vector3.new(q.X - p.X, 0, q.Z - p.Z)
	local pos = Vector3.new(p.X, mv.y, p.Z)
	m:PivotTo(dir.Magnitude > 0.01 and CFrame.lookAt(pos, pos + dir) or CFrame.new(pos))
	if mv.wait > 0 then
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 1
			end
		end
	end
	table.insert(movers, mv)
end

local function reveal(m: Model)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 0
		end
	end
end

-- visível = no workspace ou dentro de um WorldModel (cenas em ViewportFrame, como o campo de batalha do replay)
local function shown(p: Instance): boolean
	if p:IsDescendantOf(workspace) then
		return true
	end
	local a = p.Parent
	while a do
		if a:IsA("WorldModel") then
			return true
		end
		a = a.Parent
	end
	return false
end

local frame = 0
local last = os.clock()
local skipped = 0
-- modo leve (celulares fracos): anima um quadro sim, outro não, sem perder o tempo dos veículos
Anim.lite = false
RunService.Heartbeat:Connect(function(step: number?)
	if not Anim.enabled then
		return
	end
	frame += 1
	if Anim.lite and frame % 2 == 1 then
		skipped += step or 0
		return
	end
	local now = os.clock()
	local dt = math.min((step or (now - last)) + skipped, 0.1)
	skipped = 0
	last = now
	local check = frame % 30 == 0
	for i = #list, 1, -1 do
		local e = list[i]
		if e.p.Parent == nil then
			table.remove(list, i)
		else
			if check then
				e.vis = shown(e.p)
			end
			if e.vis then
				e.p.CFrame = e.fn(now)
			end
		end
	end
	for i = #movers, 1, -1 do
		local mv = movers[i]
		if mv.m.Parent == nil then
			table.remove(movers, i)
		else
			if check then
				mv.vis = shown(mv.m)
			end
			if mv.wait and mv.wait > 0 then
				mv.wait -= dt
				if mv.wait <= 0 then
					reveal(mv.m)
				end
				continue
			end
			if mv.once and mv.i >= #mv.pts then
				mv.m:Destroy()
				table.remove(movers, i)
				continue
			end
			if mv.vis then
				local a = mv.pts[mv.i]
				local b = mv.pts[mv.i % #mv.pts + 1]
				local len = math.max(0.1, (b - a).Magnitude)
				mv.f += dt * mv.speed / len
				if mv.f >= 1 then
					mv.f = 0
					mv.i = mv.i % #mv.pts + 1
					if mv.once and mv.i >= #mv.pts then
						continue
					end
					a, b = mv.pts[mv.i], mv.pts[mv.i % #mv.pts + 1]
				end
				local p = a:Lerp(b, mv.f)
				local pos = Vector3.new(p.X, mv.y, p.Z)
				local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
				if dir.Magnitude > 0.01 then
					mv.m:PivotTo(CFrame.lookAt(pos, pos + dir))
				end
			end
		end
	end
end)

return Anim
