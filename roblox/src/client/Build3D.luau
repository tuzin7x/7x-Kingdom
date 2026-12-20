-- 7x Kingdom — peças 3D reutilizáveis (caixas, cilindros, telhados, tanques, soldados, bandeiras)
local Anim = require(script.Parent:WaitForChild("Anim"))
local Flag = require(script.Parent:WaitForChild("Flag"))
local Models3D = require(script.Parent:WaitForChild("Models3D"))
local B = {}
-- altura extra somada a toda peça criada (prédios da cidade em cima dos platôs)
B.lift = 0
-- liga/desliga a altura extra junto com o pivô das animações
function B.setLift(h: number)
	B.lift = h
	Anim.lift = h
end

function B.part(parent: Instance, size: Vector3, cf: CFrame, color: Color3 | string, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	-- sombra só nas peças grandes: as pequenas custam caro no celular e quase não aparecem
	p.CastShadow = size.Magnitude > 5
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = if B.lift ~= 0 then cf + Vector3.new(0, B.lift, 0) else cf
	p.Color = if typeof(color) == "string" then Color3.fromHex(color) else color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end
-- caixa apoiada no chão em (x, y, z) — y é a base
function B.box(m: Instance, sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?, rotY: number?): Part
	return B.part(m, Vector3.new(sx, sy, sz), CFrame.new(x, y + sy / 2, z) * CFrame.Angles(0, rotY or 0, 0), color, mat)
end
-- cilindro em pé (diâmetro d, altura h)
function B.cyl(m: Instance, d: number, h: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, Vector3.new(h, d, d), CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, 0, math.pi / 2), color, mat, Enum.PartType.Cylinder)
end
-- cilindro deitado ao longo do eixo (rotação Y)
function B.cylH(m: Instance, d: number, len: number, cf: CFrame, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, Vector3.new(len, d, d), cf, color, mat, Enum.PartType.Cylinder)
end
function B.ball(m: Instance, d: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, Vector3.new(d, d, d), CFrame.new(x, y, z), color, mat, Enum.PartType.Ball)
end
-- telhado de duas águas sobre um retângulo (sx ao longo de X)
function B.gable(m: Instance, sx: number, sz: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?, rotY: number?)
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, rotY or 0, 0)
	local half = sz / 2
	local ang = math.rad(32)
	local len = half / math.cos(ang) + 0.6
	local rise = half * math.tan(ang)
	for _, sgn in { -1, 1 } do
		local cf = base * CFrame.new(0, rise / 2, sgn * half / 2) * CFrame.Angles(sgn * ang, 0, 0)
		B.part(m, Vector3.new(sx + 0.8, 0.5, len), cf, color, mat or Enum.Material.Slate)
	end
	return rise
end
-- bandeira que tremula (dois panos que balançam em tempos diferentes)
-- bandeiras da nação do jogador: desenho oficial exato (Flag.cloth) e pano na proporção certa
type SwayBox = { pivot: CFrame, off: CFrame }
type NatEntry = { kind: string, a: BasePart, b: BasePart?, sa: SwayBox?, sb: SwayBox?, em: BasePart?, plate: BasePart?, tips: { BasePart }? }
local natFlags: { NatEntry } = {}
B.natId = nil :: string?
local FLAG_AREA = 3.45 * 2.2 -- área do pano padrão (largura × altura), mantida em qualquer proporção

-- balanço com deslocamento ajustável (o pano muda de largura quando a nação muda)
local function swayBox(part: BasePart, pivot: CFrame, amp: number, freq: number, ph: number): SwayBox
	if Anim.lift ~= 0 then
		pivot += Vector3.new(0, Anim.lift, 0)
	end
	local box: SwayBox = { pivot = pivot, off = pivot:ToObjectSpace(part.CFrame) }
	Anim.add(part, function(t)
		return box.pivot * CFrame.Angles(0, math.sin(t * freq + ph) * amp, 0) * box.off
	end)
	return box
end

-- os dois panos de um mastro: mesma altura, largura total = altura × proporção da bandeira
local function layPair(e: NatEntry, nid: string)
	local R = Flag.ratio(nid)
	local H = math.sqrt(FLAG_AREA / R)
	local W = H * R
	local hw = W / 2
	local a, b, sa, sb = e.a, e.b :: BasePart, e.sa :: SwayBox, e.sb :: SwayBox
	a.Size = Vector3.new(0.15, H, hw + 0.06)
	b.Size = Vector3.new(0.12, H, hw)
	sa.off = CFrame.new(sa.off.X, sa.off.Y, 0.1 + (hw + 0.06) / 2)
	sb.off = CFrame.new(sb.off.X, sb.off.Y, 0.1 + hw + hw / 2)
	a.CFrame = sa.pivot * sa.off
	b.CFrame = sb.pivot * sb.off
	Flag.cloth(a, nid, 0, (hw + 0.06) / W)
	Flag.cloth(b, nid, 0.5, 1)
end

-- estandarte: pano na cor principal e, no lugar do losango, a bandeira inteira numa placa
local function layBanner(e: NatEntry, nid: string)
	local main = Flag.main(nid)
	e.a.Color = main
	for _, tp in e.tips or {} do
		tp.Color = main
	end
	local em = e.em :: BasePart
	em.Transparency = 1
	local plate = e.plate
	local w = e.a.Size.X * 0.82
	local h = w / Flag.ratio(nid)
	if not plate then
		local np = Instance.new("Part")
		np.Name = "BandeiraPlaca"
		np.Anchored = true
		np.CanCollide = false
		np.CanQuery = false
		np.CastShadow = false
		np.Material = Enum.Material.Fabric
		np.TopSurface = Enum.SurfaceType.Smooth
		np.BottomSurface = Enum.SurfaceType.Smooth
		np.Parent = e.a.Parent
		e.plate = np
		plate = np
		-- a placa acompanha o losango (que balança com o pano)
		local emp = e.em :: BasePart
		Anim.add(np, function()
			return emp.CFrame * CFrame.Angles(0, 0, -math.pi / 4)
		end)
	end
	local pl = plate :: BasePart
	pl.Size = Vector3.new(w, h, 0.06)
	-- mesma posição do losango, sem o giro de 45°
	pl.CFrame = em.CFrame * CFrame.Angles(0, 0, -math.pi / 4)
	-- o lado da frente do estandarte é +Z (o verso fica espelhado)
	Flag.cloth(pl, nid, 0, 1, true)
end

local function applyNat(e: NatEntry, nid: string)
	if e.kind == "pair" then
		layPair(e, nid)
	else
		layBanner(e, nid)
	end
end

function B.setNation(nid: string)
	B.natId = nid
	for i = #natFlags, 1, -1 do
		local e = natFlags[i]
		if not e.a.Parent then
			table.remove(natFlags, i)
		else
			applyNat(e, nid)
		end
	end
end
function B.natFlag(m: Instance, x: number, y: number, z: number, h: number, fallback: Color3 | string): Part
	local f, f2, sa, sb = B.flagParts(m, x, y, z, h, fallback)
	local e: NatEntry = { kind = "pair", a = f, b = f2, sa = sa, sb = sb }
	table.insert(natFlags, e)
	if B.natId then
		applyNat(e, B.natId)
	end
	return f
end
local flagN = 0
function B.flagParts(m: Instance, x: number, y: number, z: number, h: number, color: Color3 | string): (Part, Part, SwayBox, SwayBox)
	B.cyl(m, 0.35, h, x, y, z, "#d0d0d0", Enum.Material.Metal)
	B.ball(m, 0.6, x, y + h + 0.1, z, "#e9b949", Enum.Material.Metal)
	local top = y + h - 1.3
	local f = B.part(m, Vector3.new(0.15, 2.2, 1.8), CFrame.new(x, top, z + 1), color, Enum.Material.Fabric)
	f.CastShadow = false
	local f2 = B.part(m, Vector3.new(0.12, 2.1, 1.7), CFrame.new(x, top, z + 2.7), color, Enum.Material.Fabric)
	f2.CastShadow = false
	flagN += 1
	f2.Name = "FlagB" .. flagN
	f:SetAttribute("Pair", f2.Name)
	local ph = math.random() * 6
	-- as duas metades balançam quase juntas (a ponta um pouco mais e atrasada), sem degrau no meio do pano
	local sa = swayBox(f, CFrame.new(x, top, z), 0.22, 2.4, ph)
	local sb = swayBox(f2, CFrame.new(x, top, z), 0.27, 2.4, ph - 0.25)
	return f, f2, sa, sb
end
function B.flag(m: Instance, x: number, y: number, z: number, h: number, color: Color3 | string): Part
	local f = B.flagParts(m, x, y, z, h, color)
	return f
end
-- janelas que acendem de noite (o ciclo de dia e noite chama B.setNight)
B.night = false
local lit: { [BasePart]: Color3 } = setmetatable({}, { __mode = "k" }) :: any
local WARM = Color3.fromHex("#ffcf7a")
local function paint(p: BasePart, on: boolean, day: Color3)
	p.Material = on and Enum.Material.Neon or Enum.Material.Glass
	p.Color = on and WARM or day
end
function B.lit(p: BasePart)
	lit[p] = p.Color
	if B.night then
		paint(p, true, p.Color)
	end
end
-- peça que só aparece à noite (fachos de holofote), com a transparência dada
local nightOnly: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any
function B.nightOnly(p: BasePart, transp: number)
	nightOnly[p] = transp
	p.Transparency = B.night and transp or 1
end
function B.setNight(on: boolean)
	if on == B.night then
		return
	end
	B.night = on
	for p, day in lit do
		if p.Parent then
			paint(p, on, day)
		else
			lit[p] = nil
		end
	end
	for p, t in nightOnly do
		if p.Parent then
			p.Transparency = on and t or 1
		else
			nightOnly[p] = nil
		end
	end
end
function B.windows(m: Instance, n: number, w: number, y: number, x: number, z: number, faceZ: number, rotY: number?)
	for i = 1, n do
		local ox = -w / 2 + (i - 0.5) * w / n
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rotY or 0, 0) * CFrame.new(ox, y, faceZ)
		local g = B.part(m, Vector3.new(1.4, 1.8, 0.2), cf, "#20262e", Enum.Material.Glass)
		if math.random() < 0.7 then
			B.lit(g)
		end
	end
end
function B.sandbags(m: Instance, len: number, x: number, y: number, z: number, rotY: number)
	B.part(m, Vector3.new(len, 1.6, 1.6), CFrame.new(x, y + 0.8, z) * CFrame.Angles(0, rotY, 0), "#b9a77a", Enum.Material.Fabric)
end
function B.tank(m: Instance, cf: CFrame, color: Color3 | string, s: number?)
	-- tanque estilizado (frente para +X): lagartas arredondadas com rodas, casco com frente inclinada,
	-- torre redonda, canhão com freio de boca e uma estrela branca na torre
	local k = s or 1
	local col = if typeof(color) == "string" then Color3.fromHex(color) else color
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.22)
	local Mt = Enum.Material.Metal
	local CY = Enum.PartType.Cylinder
	local track = "#2b2a28"
	B.part(m, Vector3.new(4.4, 0.8, 2.1) * k, cf * CFrame.new(0, 0.75 * k, 0), dark, Mt)
	B.part(m, Vector3.new(4.2, 0.7, 2.8) * k, cf * CFrame.new(-0.15 * k, 1.42 * k, 0), col, Mt)
	B.wedge(m, Vector3.new(2.8 * k, 0.7 * k, 0.9 * k), cf * CFrame.new(2.4 * k, 1.42 * k, 0) * CFrame.Angles(0, -math.pi / 2, 0), col, Mt)
	for _, sz in { -1, 1 } do
		local z = sz * 1.45 * k
		B.part(m, Vector3.new(4.2, 0.95, 0.75) * k, cf * CFrame.new(0, 0.55 * k, z), track, Enum.Material.SmoothPlastic)
		for _, ex in { -2.1, 2.1 } do
			B.part(m, Vector3.new(0.75, 0.95, 0.95) * k, cf * CFrame.new(ex * k, 0.55 * k, z) * CFrame.Angles(0, math.pi / 2, 0), track, Enum.Material.SmoothPlastic, CY)
		end
		for i = -1.5, 1.5 do
			B.part(m, Vector3.new(0.12, 0.62 * k, 0.62 * k), cf * CFrame.new(i * 1.15 * k, 0.52 * k, z + sz * 0.39 * k) * CFrame.Angles(0, math.pi / 2, 0), "#7a7666", Mt, CY)
		end
	end
	B.part(m, Vector3.new(0.85, 2.2, 2.2) * k, cf * CFrame.new(-0.35 * k, 2.2 * k, 0) * CFrame.Angles(0, 0, math.pi / 2), col, Mt, CY)
	B.part(m, Vector3.new(0.25, 1.8, 1.8) * k, cf * CFrame.new(-0.35 * k, 2.72 * k, 0) * CFrame.Angles(0, 0, math.pi / 2), dark, Mt, CY)
	B.part(m, Vector3.new(0.55, 0.65, 1.0) * k, cf * CFrame.new(0.85 * k, 2.2 * k, 0), dark, Mt)
	B.part(m, Vector3.new(3.0, 0.36, 0.36) * k, cf * CFrame.new(2.6 * k, 2.2 * k, 0), col:Lerp(Color3.new(0, 0, 0), 0.4), Mt, CY)
	B.part(m, Vector3.new(0.4, 0.56, 0.56) * k, cf * CFrame.new(4.1 * k, 2.2 * k, 0), col:Lerp(Color3.new(0, 0, 0), 0.45), Mt, CY)
	B.part(m, Vector3.new(0.06, 0.6, 0.6) * k, cf * CFrame.new(-0.35 * k, 2.2 * k, 1.11 * k) * CFrame.Angles(0, math.pi / 2, 0), "#f2efe4", Enum.Material.SmoothPlastic, CY)
end
-- pecas = true: sempre o soldado por peças (para quem troca chapéu ou braço depois)
function B.soldier(m: Instance, cf: CFrame, uniform: Color3 | string, pecas: boolean?): Model
	local s = Instance.new("Model")
	s.Name = "Soldier"
	B.root(s, cf)
	-- modelo do Blender ("soldado"), quando enviado: corpo de herói, fuzil com baioneta, mochila e perneiras;
	-- a peça do uniforme ganha a cor pedida. No Blender a frente é -Y (chega aqui como +Z): gira meia volta.
	local mesh = if pecas then nil else Models3D.get("soldado", 2.5)
	if mesh then
		local bcf, ext = mesh:GetBoundingBox()
		local fundo = bcf.Position - Vector3.new(0, ext.Y / 2, 0)
		mesh:PivotTo(cf * CFrame.Angles(0, math.pi, 0) * CFrame.new(mesh:GetPivot().Position - fundo) + Vector3.new(0, B.lift, 0))
		local tint = if typeof(uniform) == "string" then Color3.fromHex(uniform) else uniform
		for _, d in mesh:GetDescendants() do
			if d:IsA("BasePart") then
				if string.find(d.Name, "uniforme", 1, true) then
					d.Color = tint
				end
				d.Parent = s
			end
		end
		mesh:Destroy()
		s.Parent = m
		return s
	end
	-- soldado com proporção de adulto (frente para -Z): botas, pernas, túnica com cinto, braços, cabeça com rosto
	-- e quepe com pala
	local col = if typeof(uniform) == "string" then Color3.fromHex(uniform) else uniform
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.3)
	local F, P = Enum.Material.Fabric, Enum.Material.SmoothPlastic
	local skin = "#f0c29c"
	for _, sx in { -1, 1 } do
		B.part(s, Vector3.new(0.28, 0.26, 0.42), cf * CFrame.new(sx * 0.15, 0.13, -0.04), "#3b2a1e", P)
		B.part(s, Vector3.new(0.26, 0.74, 0.28), cf * CFrame.new(sx * 0.15, 0.62, 0), dark, F)
	end
	B.part(s, Vector3.new(0.66, 0.84, 0.42), cf * CFrame.new(0, 1.38, 0), col, F)
	B.part(s, Vector3.new(0.68, 0.1, 0.44), cf * CFrame.new(0, 1.02, 0), "#4a3322", P)
	for _, sx in { -1, 1 } do
		B.part(s, Vector3.new(0.18, 0.74, 0.22), cf * CFrame.new(sx * 0.43, 1.38, 0) * CFrame.Angles(0, 0, sx * 0.06), col, F)
		B.part(s, Vector3.new(0.15, 0.15, 0.15), cf * CFrame.new(sx * 0.45, 0.98, 0), skin, P, Enum.PartType.Ball)
	end
	B.part(s, Vector3.new(0.16, 0.14, 0.16), cf * CFrame.new(0, 1.86, 0), skin, P)
	B.part(s, Vector3.new(0.44, 0.44, 0.44), cf * CFrame.new(0, 2.1, 0), skin, P, Enum.PartType.Ball)
	B.part(s, Vector3.new(0.28, 0.18, 0.26), cf * CFrame.new(0, 1.97, -0.07), skin, P) -- queixo
	for _, sx in { -1, 1 } do
		B.part(s, Vector3.new(0.055, 0.055, 0.055), cf * CFrame.new(sx * 0.08, 2.12, -0.2), "#231f1c", P, Enum.PartType.Ball)
	end
	B.part(s, Vector3.new(0.07, 0.1, 0.08), cf * CFrame.new(0, 2.04, -0.22), skin, P) -- nariz
	B.part(s, Vector3.new(0.16, 0.46, 0.46), cf * CFrame.new(0, 2.32, 0.01) * CFrame.Angles(0, 0, math.pi / 2), dark, F, Enum.PartType.Cylinder)
	B.part(s, Vector3.new(0.36, 0.04, 0.18), cf * CFrame.new(0, 2.25, -0.25) * CFrame.Angles(0.25, 0, 0), "#1f1d1a", P)
	s.Parent = m
	return s
end
-- soldado enxuto para multidões vistas de longe (pátio do quartel, guardas na muralha): 6 peças em vez de 19
-- (botas e pernas num bloco, túnica com braços, rosto, capacete com aba). Com o modelo do Blender
-- ("soldado") enviado, usa o mesmo do B.soldier. Frente para -Z, pé em cf.
function B.trooper(m: Instance, cf: CFrame, uniform: Color3 | string): Model
	if Models3D.has("soldado") then
		return B.soldier(m, cf, uniform)
	end
	local s = Instance.new("Model")
	s.Name = "Soldier"
	B.root(s, cf)
	local col = if typeof(uniform) == "string" then Color3.fromHex(uniform) else uniform
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.35)
	local F, P = Enum.Material.Fabric, Enum.Material.SmoothPlastic
	B.part(s, Vector3.new(0.6, 0.95, 0.4), cf * CFrame.new(0, 0.48, 0), dark, F)
	B.part(s, Vector3.new(0.92, 0.9, 0.46), cf * CFrame.new(0, 1.38, 0), col, F)
	B.part(s, Vector3.new(0.7, 0.1, 0.48), cf * CFrame.new(0, 1.0, 0), "#4a3322", P)
	B.part(s, Vector3.new(0.46, 0.46, 0.46), cf * CFrame.new(0, 2.06, 0), "#f0c29c", P, Enum.PartType.Ball)
	B.part(s, Vector3.new(0.3, 0.62, 0.62), cf * CFrame.new(0, 2.28, 0) * CFrame.Angles(0, 0, math.pi / 2), dark, P, Enum.PartType.Cylinder)
	B.part(s, Vector3.new(0.08, 0.8, 0.8), cf * CFrame.new(0, 2.16, 0) * CFrame.Angles(0, 0, math.pi / 2), dark, P, Enum.PartType.Cylinder)
	for _, p in s:GetChildren() do
		if p:IsA("BasePart") then
			p.CastShadow = false
		end
	end
	s.Parent = m
	return s
end
-- peça invisível no chão: vira o pivô do modelo (PivotTo coloca o modelo apoiado no chão)
function B.root(m: Model, cf: CFrame?): Part
	local r = B.part(m, Vector3.new(0.2, 0.2, 0.2), cf or CFrame.new(), "#ffffff")
	r.Transparency = 1
	r.CastShadow = false
	r.Name = "Raiz"
	m.PrimaryPart = r
	return r
end
-- caminhão (frente para -Z, como CFrame.lookAt): devolve o modelo, pivô no chão
function B.truck(parent: Instance, color: Color3 | string, cargo: string?): Model
	-- caminhão estilizado (frente para -Z): cabine com capô e para-lamas redondos, faróis, lona
	-- arredondada com arcos ou tanque de combustível, rodas com cubo claro
	local m = Instance.new("Model")
	m.Name = "Caminhao"
	B.root(m)
	local col = if typeof(color) == "string" then Color3.fromHex(color) else color
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.25)
	local MT, CY = Enum.Material.Metal, Enum.PartType.Cylinder
	B.box(m, 2.8, 0.5, 6.6, 0, 0.55, 0.6, "#3a3a36", MT)
	B.box(m, 2.5, 1.5, 1.9, 0, 1.0, -2.2, col, MT)
	B.box(m, 2.2, 0.9, 1.3, 0, 1.0, -3.7, col, MT)
	B.box(m, 2.3, 0.25, 0.12, 0, 1.25, -4.38, "#2a2a2a", MT) -- grade
	B.box(m, 2.2, 0.75, 0.08, 0, 1.75, -3.2, "#1d2a36", Enum.Material.Glass)
	B.box(m, 2.7, 0.14, 2.0, 0, 2.5, -2.2, dark, MT)
	for _, x in { -0.8, 0.8 } do
		B.part(m, Vector3.new(0.35, 0.35, 0.35), CFrame.new(x, 1.55, -4.4), "#ffe7a0", Enum.Material.Glass, Enum.PartType.Ball).CastShadow = false
	end
	if cargo == "tank" then
		B.part(m, Vector3.new(4.4, 2.2, 2.2), CFrame.new(0, 2.15, 1.0) * CFrame.Angles(0, math.pi / 2, 0), "#c9c6b8", MT, CY)
		for _, z in { -1.2, 3.2 } do
			B.part(m, Vector3.new(0.2, 2.4, 2.4), CFrame.new(0, 2.15, z) * CFrame.Angles(0, math.pi / 2, 0), "#8a3b2a", MT, CY).CastShadow = false
		end
	elseif cargo == "armored" then
		-- carro-forte: baú de aço com faixa dourada, rebites e porta traseira
		B.box(m, 2.7, 2.4, 4.6, 0, 0.8, 1.1, col, MT)
		B.box(m, 2.76, 0.22, 4.66, 0, 1.9, 1.1, "#d8a93a", MT).CastShadow = false
		B.box(m, 2.5, 0.12, 4.4, 0, 3.2, 1.1, dark, MT)
		B.box(m, 1.6, 1.8, 0.1, 0, 1.0, 3.42, dark, MT).CastShadow = false
		B.part(m, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 1.9, 3.5), "#d8a93a", MT, Enum.PartType.Ball).CastShadow = false
		for _, x in { -1.37, 1.37 } do
			B.box(m, 0.06, 0.45, 0.9, x, 2.35, -0.3, "#1d2a36", Enum.Material.Glass).CastShadow = false
		end
	else
		B.box(m, 2.8, 0.9, 4.8, 0, 0.8, 1.0, dark, Enum.Material.WoodPlanks)
		B.part(m, Vector3.new(4.8, 2.6, 2.6), CFrame.new(0, 1.9, 1.0) * CFrame.Angles(0, math.pi / 2, 0), "#6f7a4c", Enum.Material.Fabric, CY)
		for _, z in { -0.9, 1.0, 2.9 } do
			B.part(m, Vector3.new(0.14, 2.7, 2.7), CFrame.new(0, 1.9, z) * CFrame.Angles(0, math.pi / 2, 0), "#5a6440", Enum.Material.Fabric, CY).CastShadow = false
		end
	end
	for _, w in { { 1.3, -3.2 }, { -1.3, -3.2 }, { 1.3, 1.6 }, { -1.3, 1.6 }, { 1.3, 3.0 }, { -1.3, 3.0 } } do
		local cf = CFrame.new(w[1], 0.62, w[2])
		B.cylH(m, 1.24, 0.5, cf, "#1e1e1e")
		B.cylH(m, 0.6, 0.56, cf, "#9a9480", MT).CastShadow = false
	end
	for _, x in { -1.3, 1.3 } do
		B.box(m, 0.62, 0.16, 1.6, x, 1.28, -3.2, col, MT) -- para-lama
	end
	m.Parent = parent
	return m
end
-- avião de patrulha de hélice (frente para -Z); pivô no centro da fuselagem
function B.plane(parent: Instance, color: Color3 | string): Model
	-- caça de hélice estilizado (frente para -Z): fuselagem afinando, capô escuro, cubo colorido,
	-- cabine em bolha, asas e lemes com pontas redondas, faixa clara e cocares nas asas
	local m = Instance.new("Model")
	m.Name = "Aviao"
	B.root(m)
	local col = if typeof(color) == "string" then Color3.fromHex(color) else color
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.25)
	local SP, MT = Enum.Material.SmoothPlastic, Enum.Material.Metal
	local CY = Enum.PartType.Cylinder
	local turn = CFrame.Angles(0, math.pi / 2, 0)
	B.cylH(m, 1.9, 6.2, CFrame.new(0, 0, -0.4) * turn, col, SP)
	B.cylH(m, 1.35, 3.2, CFrame.new(0, 0.1, 4.0) * turn, col, SP)
	B.ball(m, 1.3, 0, 0.1, 5.6, col, SP)
	B.cylH(m, 2.05, 1.4, CFrame.new(0, 0, -3.9) * turn, "#2e3136", MT)
	B.cylH(m, 1.95, 0.4, CFrame.new(0, 0, 2.3) * turn, "#f1e9cf", SP).CastShadow = false
	B.ball(m, 0.95, 0, 0, -4.75, "#d8b13a", MT)
	local prop = B.cylH(m, 3.8, 0.08, CFrame.new(0, 0, -4.95) * turn, "#9a9a9a", SP)
	prop.Transparency = 0.7
	prop.CastShadow = false
	B.ball(m, 1.3, 0, 0.85, -0.9, "#3a5068", Enum.Material.Glass)
	B.box(m, 0.12, 0.5, 1.0, 0, 0.9, -0.9, dark, SP)
	-- asas com pontas arredondadas e cocares
	B.box(m, 14, 0.32, 2.5, 0, -0.5, -0.9, col:Lerp(Color3.new(0, 0, 0), 0.06), SP)
	for _, x in { -7, 7 } do
		B.part(m, Vector3.new(0.32, 2.5, 2.5), CFrame.new(x, -0.34, -0.9) * CFrame.Angles(0, 0, math.pi / 2), col:Lerp(Color3.new(0, 0, 0), 0.06), SP, CY)
	end
	for _, x in { -4.8, 4.8 } do
		B.cyl(m, 1.7, 0.06, x, -0.33, -0.9, "#f3ecd6", SP).CastShadow = false
		B.cyl(m, 1.0, 0.08, x, -0.3, -0.9, "#2f4f7a", SP).CastShadow = false
	end
	-- leme horizontal e deriva
	B.box(m, 4.6, 0.24, 1.4, 0, 0.1, 4.7, col, SP)
	for _, x in { -2.3, 2.3 } do
		B.part(m, Vector3.new(0.24, 1.4, 1.4), CFrame.new(x, 0.22, 4.7) * CFrame.Angles(0, 0, math.pi / 2), col, SP, CY)
	end
	B.wedge(m, Vector3.new(0.26, 2.0, 1.9), CFrame.new(0, 1.3, 4.7), col, SP)
	B.box(m, 0.28, 0.5, 0.8, 0, 1.9, 5.3, "#c8322b", SP).CastShadow = false
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanQuery = false
		end
	end
	m.Parent = parent
	return m
end
-- poste de luz com lâmpada que acende de noite
function B.lamp(m: Instance, x: number, z: number)
	B.cyl(m, 0.35, 6, x, 0, z, "#3a3a36", Enum.Material.Metal)
	B.box(m, 1.6, 0.25, 0.4, x + 0.6, 6, z, "#3a3a36", Enum.Material.Metal)
	local bulb = B.box(m, 0.7, 0.4, 0.7, x + 1.2, 5.6, z, "#ffd98a", Enum.Material.Neon)
	bulb.CastShadow = false
	local l = Instance.new("PointLight")
	l.Range = 14
	l.Brightness = 0.8
	l.Color = Color3.fromHex("#ffd98a")
	l.Shadows = false
	l.Parent = bulb
end
function B.crates(m: Instance, x: number, z: number, n: number, seed: number)
	for i = 0, n - 1 do
		local ox, oz = (i % 3) * 2.2, math.floor(i / 3) * 2.2
		local h = ((seed + i) % 3 == 0) and 2 or 0
		B.box(m, 2, 2, 2, x + ox, h * 0, z + oz, (seed + i) % 2 == 0 and "#7a5a32" or "#8a6a3a", Enum.Material.WoodPlanks, ((seed * 7 + i) % 5) * 0.08)
		if h > 0 then
			B.box(m, 1.8, 1.8, 1.8, x + ox, 2, z + oz, "#6d5030", Enum.Material.WoodPlanks, 0.3)
		end
	end
end
function B.barrels(m: Instance, x: number, z: number, n: number, color: Color3 | string)
	for i = 0, n - 1 do
		B.cyl(m, 1.3, 1.8, x + (i % 4) * 1.4, 0, z + math.floor(i / 4) * 1.4, color, Enum.Material.Metal)
	end
end
function B.tent(m: Instance, x: number, z: number, rotY: number?)
	B.box(m, 5.6, 0.2, 7, x, 0, z, "#6f6a52", Enum.Material.Fabric, rotY)
	B.gable(m, 7, 5.6, x, 0.2, z, "#5e6b45", Enum.Material.Fabric, (rotY or 0) + math.pi / 2)
end
-- bomba de petróleo com o cavalo balançando (y0 = altura do chão)
function B.pumpjack(m: Instance, x: number, z: number, s: number, y0: number?)
	local y = y0 or 0
	B.box(m, 4.5 * s, 0.6, 1.6 * s, x, y, z, "#3a3a36", Enum.Material.Metal)
	B.box(m, 0.4, 3.6 * s, 0.4, x - 0.4 * s, y + 0.6, z - 0.5 * s, "#5b5f63", Enum.Material.Metal)
	B.box(m, 0.4, 3.6 * s, 0.4, x - 0.4 * s, y + 0.6, z + 0.5 * s, "#5b5f63", Enum.Material.Metal)
	local piv = CFrame.new(x - 0.4 * s, y + 0.6 + 3.6 * s, z)
	local beam = B.part(m, Vector3.new(5.4 * s, 0.6 * s, 0.6 * s), piv * CFrame.new(0.3 * s, 0.3 * s, 0), "#c8322b", Enum.Material.Metal)
	local head = B.part(m, Vector3.new(0.8 * s, 2 * s, 0.9 * s), piv * CFrame.new(3 * s, -0.3 * s, 0), "#c8322b", Enum.Material.Metal)
	local cw = B.part(m, Vector3.new(1.2 * s, 1.4 * s, 1 * s), piv * CFrame.new(-2.2 * s, -0.8 * s, 0), "#3a3a36", Enum.Material.Metal)
	local ph = math.random() * 6
	for _, p in { beam, head, cw } do
		Anim.rock(p, piv, 0.32, 1.8, ph)
	end
	B.cyl(m, 0.5, 1.4 * s, x + 2.5 * s, y, z, "#2a2a2a", Enum.Material.Metal)
end
-- fogueira com fogo de verdade (efeito Fire do Roblox)
function B.campfire(m: Instance, x: number, z: number)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		B.box(m, 0.5, 0.5, 0.5, x + math.cos(a) * 0.9, 0, z + math.sin(a) * 0.9, "#6b6b66", Enum.Material.Slate)
	end
	local logs = B.box(m, 1.4, 0.4, 0.4, x, 0, z, "#5a3a22", Enum.Material.Wood, 0.6)
	local f = Instance.new("Fire")
	f.Size = 3
	f.Heat = 6
	f.Color = Color3.fromHex("#ff8a2a")
	f.SecondaryColor = Color3.fromHex("#ffd36b")
	f.Parent = logs
	local l = Instance.new("PointLight")
	l.Color = Color3.fromHex("#ffb35a")
	l.Range = 12
	l.Brightness = 1.2
	l.Parent = logs
end
function B.tree(m: Instance, x: number, z: number, h: number, pine: boolean?)
	-- tons variam com a posição para a mata não parecer copiada
	local v = (math.sin(x * 12.9898 + z * 78.233) * 43758.5453) % 1
	local G = Enum.Material.Grass
	B.cyl(m, 0.8, h * 0.45, x, 0, z, "#6b4a2a", Enum.Material.Wood)
	if pine then
		local c1 = Color3.fromHex("#2f5d34"):Lerp(Color3.fromHex("#3f7442"), v)
		for i = 0, 2 do
			local d = h * (0.9 - i * 0.25)
			local c = c1:Lerp(Color3.fromHex("#5a9a52"), i * 0.12)
			B.part(m, Vector3.new(h * 0.25, d, d), CFrame.new(x, h * (0.45 + i * 0.22), z) * CFrame.Angles(0, 0, math.pi / 2), c, G, Enum.PartType.Cylinder)
		end
		B.ball(m, h * 0.16, x, h * 1.02, z, c1:Lerp(Color3.fromHex("#5a9a52"), 0.35), G).CastShadow = false
	else
		-- copa em cachos: uma bola grande e duas menores, mais claras em cima
		local base = Color3.fromHex("#4f7d3a"):Lerp(Color3.fromHex("#6a9a3e"), v)
		B.ball(m, h * 0.72, x, h * 0.66, z, base, G)
		local a = v * 6.283
		B.ball(m, h * 0.5, x + math.cos(a) * h * 0.26, h * 0.82, z + math.sin(a) * h * 0.26, base:Lerp(Color3.fromHex("#9cc45a"), 0.3), G).CastShadow = false
		B.ball(m, h * 0.44, x - math.cos(a) * h * 0.28, h * 0.58, z - math.sin(a) * h * 0.28, base:Lerp(Color3.new(0, 0, 0), 0.12), G).CastShadow = false
	end
end

-- ===================== arquitetura dos prédios (telhados, estandartes, toldos) =====================
-- cunha: base completa, aresta alta no +Z local e rampa descendo para o -Z
function B.wedge(m: Instance, size: Vector3, cf: CFrame, color: Color3 | string, mat: Enum.Material?): WedgePart
	local p = Instance.new("WedgePart")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = size.Magnitude > 5
	p.Size = size
	p.CFrame = if B.lift ~= 0 then cf + Vector3.new(0, B.lift, 0) else cf
	p.Color = if typeof(color) == "string" then Color3.fromHex(color) else color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Parent = m
	return p
end
-- telhado de duas águas maciço: oitão na cor da parede, águas com beiral e cumeeira
-- (cumeeira ao longo do X local; base em y; sx = comprimento, sz = vão, h = altura)
function B.roof(m: Instance, sx: number, sz: number, x: number, y: number, z: number, h: number, wall: Color3 | string, roofCol: Color3 | string, rotY: number?, mat: Enum.Material?, ridge: (Color3 | string)?)
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, rotY or 0, 0)
	local half = sz / 2
	B.wedge(m, Vector3.new(sx, h, half), base * CFrame.new(0, h / 2, -half / 2), wall, Enum.Material.SmoothPlastic)
	B.wedge(m, Vector3.new(sx, h, half), base * CFrame.new(0, h / 2, half / 2) * CFrame.Angles(0, math.pi, 0), wall, Enum.Material.SmoothPlastic)
	local a = math.atan2(h, half)
	local slope = math.sqrt(half * half + h * h)
	local ov, th = math.min(0.9, sz * 0.09), 0.45
	for _, sgn in { -1, 1 } do
		-- água: centro no meio da rampa, empurrada para fora pela espessura e pelo beiral
		local cf = base * CFrame.new(0, h / 2, sgn * half / 2) * CFrame.Angles(sgn * a, 0, 0) * CFrame.new(0, th / 2, sgn * (ov / 2 - 0.1))
		B.part(m, Vector3.new(sx + ov * 1.4, th, slope + ov + 0.2), cf, roofCol, mat or Enum.Material.Slate)
	end
	B.part(m, Vector3.new(sx + ov * 1.6, 0.4, 0.7), base * CFrame.new(0, h + 0.2, 0), ridge or roofCol, Enum.Material.SmoothPlastic)
	return h
end
-- telhado em cruz (torres quadradas): dois telhados de duas águas cruzados
function B.crossRoof(m: Instance, s: number, x: number, y: number, z: number, h: number, wall: Color3 | string, roofCol: Color3 | string, mat: Enum.Material?, ridge: (Color3 | string)?)
	B.roof(m, s, s, x, y, z, h, wall, roofCol, 0, mat, ridge)
	B.roof(m, s, s, x, y, z, h, wall, roofCol, math.pi / 2, mat, ridge)
end
-- pináculo: agulha fina com bola dourada na ponta
function B.spire(m: Instance, x: number, y: number, z: number, h: number, color: Color3 | string?)
	local c = color or "#e9b949"
	B.cyl(m, 0.9, h * 0.35, x, y, z, c, Enum.Material.Metal)
	B.cyl(m, 0.45, h * 0.65, x, y + h * 0.35, z, c, Enum.Material.Metal)
	return B.ball(m, 0.9, x, y + h, z, c, Enum.Material.Metal)
end
-- estandarte pendurado na parede (cf na face da parede, no topo do pano, +Z para fora)
-- cores da nação quando nation = true (recolore junto com as bandeiras)
function B.banner(m: Instance, cf: CFrame, w: number, h: number, color: Color3 | string, trim: Color3 | string?, nation: boolean?): Part
	local rod = B.part(m, Vector3.new(w + 0.6, 0.25, 0.25), cf * CFrame.new(0, 0.1, 0.25), "#e9b949", Enum.Material.Metal)
	rod.CastShadow = false
	local cloth = B.part(m, Vector3.new(w, h, 0.12), cf * CFrame.new(0, -h / 2, 0.14), color, Enum.Material.Fabric)
	cloth.CastShadow = false
	-- ponta em V embaixo (duas cunhas)
	local tipH = math.min(h * 0.3, w * 0.6)
	local bot = cf * CFrame.new(0, -h, 0.14)
	local tips = {}
	for _, sgn in { -1, 1 } do
		local tp = B.wedge(m, Vector3.new(0.12, tipH, w / 2), bot * CFrame.new(sgn * w / 4, -tipH / 2, 0) * CFrame.Angles(0, sgn * -math.pi / 2, 0) * CFrame.Angles(0, 0, math.pi), color, Enum.Material.Fabric)
		tp.CastShadow = false
		table.insert(tips, tp)
	end
	local em = B.part(m, Vector3.new(w * 0.5, w * 0.5, 0.1), cf * CFrame.new(0, -h * 0.45, 0.22) * CFrame.Angles(0, 0, math.pi / 4), trim or "#e9b949", Enum.Material.SmoothPlastic)
	em.CastShadow = false
	-- o pano balança de leve para fora da parede, preso na vara (pivô = vara, já com a altura do platô)
	local piv = rod.CFrame * CFrame.new(0, 0, -0.11)
	local ph = math.random() * 6
	local fr = 1.5 + math.random() * 0.5
	for _, p in { cloth, em, tips[1], tips[2] } do
		local off = piv:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t: number)
			return piv * CFrame.Angles(-(0.5 + 0.5 * math.sin(t * fr + ph)) * 0.13, 0, 0) * off
		end)
	end
	if nation then
		local e: NatEntry = { kind = "banner", a = cloth, em = em, tips = tips }
		table.insert(natFlags, e)
		if B.natId then
			applyNat(e, B.natId)
		end
	end
	return cloth
end
-- toldo listrado inclinado (cf na parede, no meio da borda de cima, +Z para fora)
function B.awning(m: Instance, cf: CFrame, w: number, depth: number, n: number, c1: Color3 | string, c2: Color3 | string)
	local a = math.rad(28)
	for i = 1, n do
		local ox = -w / 2 + (i - 0.5) * w / n
		local p = B.part(m, Vector3.new(w / n, 0.18, depth), cf * CFrame.new(ox, 0, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0, depth / 2), i % 2 == 1 and c1 or c2, Enum.Material.Fabric)
		p.CastShadow = false
	end
end
-- ameias no topo de um retângulo, só nas faces que a câmera vê (+Z e +X)
function B.merlons(m: Instance, sx: number, sz: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?, gap: number?)
	local g = gap or 2.2
	local nx = math.max(2, math.floor(sx / g))
	local nz = math.max(2, math.floor(sz / g))
	for i = 0, nx - 1 do
		B.box(m, 0.9, 0.9, 0.9, x - sx / 2 + 0.45 + i * (sx - 0.9) / (nx - 1), y, z + sz / 2 - 0.45, color, mat)
	end
	for i = 0, nz - 2 do
		B.box(m, 0.9, 0.9, 0.9, x + sx / 2 - 0.45, y, z - sz / 2 + 0.45 + i * (sz - 0.9) / (nz - 1), color, mat)
	end
end

return B
