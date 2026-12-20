-- 7x Kingdom — campo de batalha 3D do replay de combate (campanha, arena, muralha, labirinto)
-- Monta um Model com o cenário em estilo desenho animado (grama, terra de ninguém com crateras, sacos de areia,
-- cercas, árvores e pedras redondas, moinho, bandeiras), as tropas dos dois lados (atacante azul, defensor
-- vermelho) e os comandantes à frente. Tudo é montado em volta de "origin" (o replay usa um WorldModel de
-- ViewportFrame; as fotos de teste montam no workspace, longe do resto).
-- Lado 1 = atacante, à esquerda (x < 0), olhando para +X; lado 2 = defensor, à direita. Câmera em +Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Data = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Data"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Figure = require(script.Parent:WaitForChild("Figure"))
local Castle = require(script.Parent:WaitForChild("Castle"))

local Battlefield = {}
Battlefield.UNITS = 12 -- grupos por exército (somem conforme as baixas)

local M = Enum.Material
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local V = Vector3.new
local SKIN = "#f2c6a0"
local GOLD = "#f5c542"
local WOOD = "#8a5a32"
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)

-- cores de cada lado: uniforme, sombra, capacete, blindado e bandeira
type Team = { uni: string, dark: string, helm: string, metal: string, flag: string, ring: string }
local TEAMS: { Team } = {
	{ uni = "#3f86e6", dark = "#22508f", helm = "#2b64c2", metal = "#4f8ad8", flag = "#2f6fd6", ring = "#7fc0ff" },
	{ uni = "#e04b3c", dark = "#8c2820", helm = "#b8352a", metal = "#d25a48", flag = "#d63a2f", ring = "#ff9a7a" },
}

local function shade(c: Color3 | string, k: number): Color3
	local col = if typeof(c) == "string" then Color3.fromHex(c) else c
	return if k >= 0 then col:Lerp(BLACK, k) else col:Lerp(WHITE, -k)
end

-- ===================== peças em coordenadas locais do campo =====================
local O = CFrame.new() -- origem da montagem atual
local function part(m: Instance, size: Vector3, cf: CFrame, col: Color3 | string, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = B.part(m, size, O * cf, col, mat, shape)
	return p
end
local function ball(m: Instance, d: number, x: number, y: number, z: number, col: Color3 | string, mat: Enum.Material?): Part
	return part(m, V(d, d, d), CFrame.new(x, y, z), col, mat or M.SmoothPlastic, BALL)
end
-- disco deitado (cilindro em pé) com base em y
local function disc(m: Instance, d: number, h: number, x: number, y: number, z: number, col: Color3 | string, mat: Enum.Material?): Part
	local p = part(m, V(h, d, d), CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, 0, math.pi / 2), col, mat or M.SmoothPlastic, CYL)
	p.CastShadow = false
	return p
end
-- disco no referencial de cf (cilindro com eixo no Y de cf)
local function discAt(m: Instance, d: number, h: number, cf: CFrame, col: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, V(h, d, d), cf * CFrame.Angles(0, 0, math.pi / 2), col, mat or M.SmoothPlastic, CYL)
end

-- recuo do cano depois do tiro: volta devagar em 0,5 s
local function recoil(dt: number): number
	if dt < 0 or dt > 0.5 then
		return 0
	end
	local k = 1 - dt / 0.5
	return k * k
end

-- ===================== tropas =====================
type Squad = { m: Model, kind: string, muzzle: Vector3, shot: number }
type SideState = { cheer: boolean }

-- soldado cabeçudo (frente para +X de cf, cf já em coordenadas do mundo), marchando no lugar
local function soldier(m: Instance, cf: CFrame, T: Team, tier: number, st: SideState)
	local ph = math.random() * 6.283
	local body: { BasePart } = {}
	local function add(p: BasePart)
		p.CastShadow = false
		table.insert(body, p)
	end
	local legs = {}
	for i, z in { -0.19, 0.19 } do
		local leg = B.part(m, V(0.3, 0.82, 0.3), cf * CFrame.new(0, 0.41, z), T.dark, M.SmoothPlastic)
		leg.CastShadow = false
		legs[i] = leg
	end
	add(B.part(m, V(0.66, 0.86, 0.9), cf * CFrame.new(0, 1.22, 0), T.uni, M.SmoothPlastic)) -- túnica
	add(B.part(m, V(0.7, 0.14, 0.94), cf * CFrame.new(0, 0.92, 0), "#4a3322", M.SmoothPlastic)) -- cinto
	add(B.part(m, V(0.4, 0.62, 0.72), cf * CFrame.new(-0.5, 1.28, 0), shade(T.dark, -0.1), M.SmoothPlastic)) -- mochila
	add(B.part(m, V(0.86, 0.86, 0.86), cf * CFrame.new(0.05, 2.06, 0), SKIN, M.SmoothPlastic, BALL)) -- cabeça
	add(B.part(m, V(0.94, 0.94, 0.94), cf * CFrame.new(0.02, 2.3, 0), T.helm, M.SmoothPlastic, BALL)) -- capacete
	add(discAt(m, 1.22, 0.1, cf * CFrame.new(0.02, 2.26, 0), shade(T.helm, 0.15))) -- aba
	if tier >= 2 then
		add(B.part(m, V(0.06, 0.2, 0.2), cf * CFrame.new(0.34, 1.42, 0.22), GOLD, M.Metal)) -- medalha
	end
	if tier >= 3 then
		add(discAt(m, 0.98, 0.12, cf * CFrame.new(0.02, 2.4, 0), GOLD, M.Metal)) -- faixa dourada
	end
	add(B.part(m, V(0.66, 0.26, 0.26), cf * CFrame.new(0.3, 1.32, 0.4) * CFrame.Angles(0, 0, -0.35), T.uni, M.SmoothPlastic)) -- braço
	add(B.part(m, V(1.3, 0.16, 0.14), cf * CFrame.new(0.62, 1.44, 0.46) * CFrame.Angles(0, 0, 0.22), WOOD, M.Wood)) -- fuzil
	add(B.part(m, V(0.7, 0.09, 0.09), cf * CFrame.new(1.45, 1.65, 0.46) * CFrame.Angles(0, 0, 0.22), "#2e3236", M.Metal))
	-- marcha no lugar: pernas alternadas e o corpo sobe um pouco a cada passo; na vitória, pulinhos
	local function hop(t: number): number
		if st.cheer then
			return math.abs(math.sin(t * 5 + ph)) * 0.55
		end
		return math.abs(math.sin(t * 4 + ph)) * 0.08
	end
	for _, p in body do
		local base = p.CFrame
		Anim.add(p, function(t)
			return base + Vector3.new(0, hop(t), 0)
		end)
	end
	for i, leg in legs do
		local base = leg.CFrame
		local lp = ph + (i - 1) * math.pi
		Anim.add(leg, function(t)
			return base + Vector3.new(0, hop(t) * 0.6 + math.max(0, math.sin(t * 4 + lp)) * 0.16, 0)
		end)
	end
end

-- infantaria: 3 soldados em cunha
local function infantry(m: Model, cf: CFrame, T: Team, tier: number, st: SideState, bearer: boolean): Vector3
	for _, p in { { 0.8, 0 }, { -0.7, -1.3 }, { -0.7, 1.3 } } do
		soldier(m, cf * CFrame.new(p[1], 0, p[2]), T, tier, st)
	end
	-- porta-bandeira (um por exército)
	if bearer then
		B.part(m, V(0.1, 3.2, 0.1), cf * CFrame.new(-1.0, 2.2, -1.75), "#5a3d24", M.Wood).CastShadow = false
		local fl = B.part(m, V(1.2, 0.75, 0.06), cf * CFrame.new(-0.38, 3.4, -1.75), T.flag, M.Fabric)
		fl.CastShadow = false
		Anim.sway(fl, cf * CFrame.new(-1.0, 3.4, -1.75), 0.25, 3)
		B.part(m, V(0.24, 0.24, 0.24), cf * CFrame.new(-1.0, 3.85, -1.75), GOLD, M.Metal, BALL).CastShadow = false
	end
	return (cf * CFrame.new(2.2, 1.7, 0.46)).Position
end

-- peças que giram/recuam juntas em volta de um pivô (torre do tanque, cano do canhão)
local function rig(parts: { BasePart }, pivot: CFrame, sq: Squad, kick: number, swayAmp: number)
	local ph = math.random() * 6.283
	for _, p in parts do
		local off = pivot:ToObjectSpace(p.CFrame)
		local isGun = p:GetAttribute("Cano") == true
		Anim.add(p, function(t)
			local r = isGun and -recoil(t - sq.shot) * kick or 0
			return pivot * CFrame.Angles(0, math.sin(t * 0.7 + ph) * swayAmp, 0) * CFrame.new(r, 0, 0) * off
		end)
	end
end

-- tanque de desenho: casco na cor do time, lagartas arredondadas, torre redonda que vigia e canhão que recua
local function tank(m: Model, cf: CFrame, T: Team, tier: number, sq: Squad): Vector3
	local k = ({ 0.85, 1, 1.15 })[tier]
	local col = Color3.fromHex(T.metal)
	local dark = shade(col, 0.25)
	local track = "#2b2a28"
	local function P(size: Vector3, c: CFrame, color: Color3 | string, mat: Enum.Material?, shape: Enum.PartType?): Part
		return B.part(m, size * k, cf * CFrame.new(c.Position * k) * c.Rotation, color, mat or M.SmoothPlastic, shape)
	end
	P(V(4.4, 0.8, 2.1), CFrame.new(0, 0.78, 0), dark)
	P(V(4.0, 0.7, 2.8), CFrame.new(-0.15, 1.45, 0), col)
	B.wedge(m, V(2.8, 0.7, 0.9) * k, cf * CFrame.new(2.3 * k, 1.45 * k, 0) * CFrame.Angles(0, -math.pi / 2, 0), col, M.SmoothPlastic)
	for _, sz in { -1, 1 } do
		local z = sz * 1.45
		P(V(3.8, 1.0, 0.76), CFrame.new(0, 0.55, z), track)
		for _, ex in { -1.9, 1.9 } do
			P(V(0.76, 1.0, 1.0), CFrame.new(ex, 0.55, z) * CFrame.Angles(0, math.pi / 2, 0), track, nil, CYL)
		end
		for i = -1, 1 do
			P(V(0.12, 0.66, 0.66), CFrame.new(i * 1.2, 0.52, z + sz * 0.39) * CFrame.Angles(0, math.pi / 2, 0), "#9a9480", M.Metal, CYL).CastShadow = false
		end
		P(V(4.6, 0.14, 0.9), CFrame.new(0, 1.12, z), shade(col, -0.15)).CastShadow = false -- para-lama
	end
	-- torre
	local ty = 1.8
	local tp: { BasePart } = {}
	local function T_(p: BasePart): BasePart
		table.insert(tp, p)
		return p
	end
	T_(P(V(0.9, 2.3, 2.3), CFrame.new(-0.35, ty + 0.45, 0) * CFrame.Angles(0, 0, math.pi / 2), col, nil, CYL))
	T_(P(V(0.26, 1.9, 1.9), CFrame.new(-0.35, ty + 1.0, 0) * CFrame.Angles(0, 0, math.pi / 2), dark, nil, CYL)).CastShadow = false
	T_(P(V(0.55, 0.7, 1.0), CFrame.new(0.85, ty + 0.45, 0), dark)).CastShadow = false
	local len = ({ 2.2, 2.9, 3.6 })[tier]
	local gun = T_(P(V(len, 0.38, 0.38), CFrame.new(1.1 + len / 2, ty + 0.5, 0), "#3a3d40", M.Metal, CYL))
	gun.CastShadow = false
	gun:SetAttribute("Cano", true)
	local brake = T_(P(V(0.45, 0.56, 0.56), CFrame.new(1.1 + len, ty + 0.5, 0), "#2c2e30", M.Metal, CYL))
	brake.CastShadow = false
	brake:SetAttribute("Cano", true)
	-- estrela dourada na lateral da torre (virada para a câmera)
	for _, sz in { -1, 1 } do
		T_(P(V(0.06, 0.62, 0.62), CFrame.new(-0.35, ty + 0.5, sz * 1.16) * CFrame.Angles(0, math.pi / 2, 0), tier >= 2 and GOLD or "#f4f1e6", nil, CYL)).CastShadow = false
	end
	-- tanquista saindo da escotilha
	T_(P(V(0.5, 0.5, 0.6), CFrame.new(-0.85, ty + 1.3, 0.3), T.uni)).CastShadow = false
	T_(P(V(0.66, 0.66, 0.66), CFrame.new(-0.85, ty + 1.75, 0.3), SKIN, nil, BALL)).CastShadow = false
	T_(P(V(0.72, 0.72, 0.72), CFrame.new(-0.88, ty + 1.92, 0.3), "#3a2e26", nil, BALL)).CastShadow = false
	if tier >= 2 then
		T_(P(V(0.2, 0.14, 0.52), CFrame.new(-0.56, ty + 1.95, 0.3), GOLD, M.Metal)).CastShadow = false -- óculos
	end
	if tier >= 3 then
		T_(P(V(0.07, 1.8, 0.07), CFrame.new(-1.5, ty + 1.8, -0.7), "#2a2a2a", M.Metal)).CastShadow = false
		T_(P(V(0.6, 0.38, 0.04), CFrame.new(-1.2, ty + 2.5, -0.7), T.flag, M.Fabric)).CastShadow = false
	end
	-- caixas na traseira
	P(V(0.6, 0.45, 1.6), CFrame.new(-2.0, 1.98, 0), "#a87a42", M.Wood).CastShadow = false
	local pivot = cf * CFrame.new(-0.35 * k, 0, 0)
	rig(tp, pivot, sq, 0.45 * k, 0.12)
	return (cf * CFrame.new((1.3 + len) * k, (ty + 0.5) * k, 0)).Position
end

-- canhão de campanha: rodas grandes com cubo dourado, escudo na cor do time, cano que recua e um artilheiro
local function cannon(m: Model, cf: CFrame, T: Team, tier: number, sq: Squad, st: SideState): Vector3
	local k = ({ 0.95, 1.1, 1.25 })[tier]
	local function P(size: Vector3, c: CFrame, color: Color3 | string, mat: Enum.Material?, shape: Enum.PartType?): Part
		return B.part(m, size * k, cf * CFrame.new(c.Position * k) * c.Rotation, color, mat or M.SmoothPlastic, shape)
	end
	-- conteiras abertas para trás e berço
	for _, sz in { -1, 1 } do
		P(V(2.8, 0.26, 0.3), CFrame.new(-1.5, 0.4, sz * 0.45) * CFrame.Angles(0, sz * 0.25, -0.12), "#6b4a2a", M.Wood).CastShadow = false
	end
	P(V(1.5, 0.6, 0.9), CFrame.new(-0.1, 1.0, 0), "#5a5d55", M.Metal)
	-- rodas de madeira com raios e cubo dourado
	for _, sz in { -1, 1 } do
		local w = CFrame.new(0, 0.75, sz * 1.1) * CFrame.Angles(0, math.pi / 2, 0)
		P(V(0.26, 1.5, 1.5), w, "#7a4e2a", M.Wood, CYL)
		P(V(0.3, 1.18, 1.18), w, "#a06a3a", M.Wood, CYL).CastShadow = false
		P(V(0.36, 0.42, 0.42), w, GOLD, M.Metal, CYL).CastShadow = false
	end
	-- escudo
	P(V(0.2, 1.25, 2.4), CFrame.new(0.45, 1.25, 0), T.metal)
	P(V(0.24, 0.16, 2.5), CFrame.new(0.47, 1.9, 0), tier >= 2 and GOLD or shade(T.metal, 0.3), M.Metal).CastShadow = false
	-- cano (sobe um pouco); as peças com "Cano" recuam no tiro
	local up = 0.22
	local bar = CFrame.new(-0.1, 1.35, 0) * CFrame.Angles(0, 0, up)
	local gp: { BasePart } = {}
	local len = 3.0
	for _, g in {
		{ V(len, 0.46, 0.46), bar * CFrame.new(len / 2, 0, 0), "#3c4044" },
		{ V(0.5, 0.66, 0.66), bar * CFrame.new(len, 0, 0), "#2a2d30" },
		{ V(0.7, 0.72, 0.72), bar * CFrame.new(0.3, 0, 0), "#55595e" },
	} do
		local p = P(g[1], g[2], g[3], M.Metal, CYL)
		p.CastShadow = false
		p:SetAttribute("Cano", true)
		table.insert(gp, p)
	end
	rig(gp, cf, sq, 0.55 * k, 0)
	-- caixote de munição e o artilheiro
	P(V(0.9, 0.55, 0.7), CFrame.new(-2.2, 0.28, 1.5), "#a87a42", M.Wood).CastShadow = false
	soldier(m, cf * CFrame.new(-1.1 * k, 0, -1.8 * k), T, tier, st)
	return (cf * CFrame.new(-0.1 * k, 1.35 * k, 0) * CFrame.Angles(0, 0, up) * CFrame.new((len + 0.4) * k, 0, 0)).Position
end

-- ===================== cenário =====================
local function sandbagWall(m: Instance, x: number, z0: number, z1: number)
	local step = 1.15
	local n = math.floor((z1 - z0) / step)
	local cols = { "#e6cc94", "#d2b47c", "#dcc088" }
	for row = 0, 1 do
		for i = 0, n - row - 1 do
			local z = z0 + step / 2 + i * step + row * step / 2
			local p = part(m, V(1.0, 0.8, 0.8), CFrame.new(x + math.sin(i * 1.7) * 0.08, 0.38 + row * 0.62, z) * CFrame.Angles(0, math.pi / 2 + math.sin(i * 2.3 + row) * 0.12, 0),
				cols[(i + row * 2) % 3 + 1], M.Fabric, CYL)
			p.CastShadow = row == 0
		end
	end
end

local function fence(m: Instance, x0: number, x1: number, z: number)
	local n = math.max(2, math.floor((x1 - x0) / 1.6) + 1)
	for i = 0, n - 1 do
		local x = x0 + (x1 - x0) * i / (n - 1)
		part(m, V(0.32, 1.7, 0.32), CFrame.new(x, 0.85, z), "#b07a44", M.Wood).CastShadow = false
		part(m, V(0.4, 0.4, 0.4), CFrame.new(x, 1.78, z) * CFrame.Angles(0, math.pi / 4, math.pi / 4), "#c68d52", M.Wood).CastShadow = false
	end
	for _, y in { 0.65, 1.3 } do
		part(m, V(x1 - x0 + 0.4, 0.22, 0.14), CFrame.new((x0 + x1) / 2, y, z + 0.2), "#d09a5c", M.Wood).CastShadow = false
	end
end

local function rocks(m: Instance, x: number, z: number, s: number)
	ball(m, 1.6 * s, x, 0.35 * s, z, "#9aa0a6")
	ball(m, 1.0 * s, x + 0.9 * s, 0.2 * s, z + 0.4 * s, "#b4b9be").CastShadow = false
	ball(m, 0.7 * s, x - 0.8 * s, 0.12 * s, z + 0.5 * s, "#868c92").CastShadow = false
end

local function bush(m: Instance, x: number, z: number, s: number)
	ball(m, 1.8 * s, x, 0.6 * s, z, "#4f9a3c", M.Grass)
	ball(m, 1.3 * s, x + 1.0 * s, 0.45 * s, z + 0.3 * s, "#66b246", M.Grass).CastShadow = false
	ball(m, 1.1 * s, x - 0.9 * s, 0.4 * s, z + 0.35 * s, "#5aa840", M.Grass).CastShadow = false
end

local function crater(m: Instance, x: number, z: number, d: number)
	disc(m, d, 0.3, x, -0.1, z, "#b98450", M.Ground)
	disc(m, d * 0.66, 0.34, x, -0.1, z, "#6e4526", M.Ground)
	for i = 0, 3 do
		local a = i * 1.7 + x
		ball(m, 0.4 + (i % 2) * 0.2, x + math.cos(a) * d * 0.5, 0.15, z + math.sin(a) * d * 0.5, "#a06c3e").CastShadow = false
	end
end

-- ouriço antitanque: três barras cruzadas
local function hedgehog(m: Instance, x: number, z: number, rot: number)
	local c = CFrame.new(x, 0.75, z) * CFrame.Angles(0, rot, 0)
	for _, a in { CFrame.Angles(0.6, 0, 0.6), CFrame.Angles(-0.6, 0, 0.6), CFrame.Angles(0, 0, -0.9) } do
		part(m, V(2.2, 0.26, 0.26), c * a, "#4d4f52", M.Metal).CastShadow = false
	end
end

local function tent(m: Instance, x: number, z: number, col: string, rot: number)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, rot, 0)
	for _, sgn in { -1, 1 } do
		local w = B.wedge(m, V(4.2, 2.6, 1.8), O * base * CFrame.new(0, 1.3, sgn * 0.9) * CFrame.Angles(0, sgn == 1 and math.pi or 0, 0), sgn == 1 and col or shade(col, 0.15), M.Fabric)
		w.CastShadow = true
	end
	part(m, V(0.1, 1.5, 0.9), base * CFrame.new(2.11, 0.75, 0), "#3a2a20", M.Fabric).CastShadow = false
	part(m, V(4.4, 0.18, 0.2), base * CFrame.new(0, 2.62, 0), GOLD, M.Metal).CastShadow = false
end

-- moinho ao fundo com pás girando
local function windmill(m: Instance, x: number, z: number, s: number)
	local y0 = 0
	part(m, V(7 * s, 3.2 * s, 3.2 * s), CFrame.new(x, y0 + 3.5 * s, z) * CFrame.Angles(0, 0, math.pi / 2), "#f1e5c8", M.SmoothPlastic, CYL)
	part(m, V(2.5 * s, 2.7 * s, 2.7 * s), CFrame.new(x, y0 + 8.2 * s, z) * CFrame.Angles(0, 0, math.pi / 2), "#e6d6b0", M.SmoothPlastic, CYL)
	disc(m, 3.5 * s, 0.4 * s, x, y0 + 6.8 * s, z, GOLD, M.Metal)
	Castle.cone(m, 1.9 * s, 3.2 * s, O.X + x, y0 + 9.4 * s, O.Z + z, "#d8463a", 8, M.SmoothPlastic)
	part(m, V(0.9 * s, 1.5 * s, 0.2), CFrame.new(x, y0 + 0.75 * s, z + 1.6 * s), "#6e4526", M.Wood).CastShadow = false
	-- pás (giram no eixo Z, de frente para a câmera)
	local hub = O * CFrame.new(x, y0 + 8.4 * s, z + 1.6 * s)
	local hp = B.part(m, V(0.8 * s, 0.8 * s, 0.8 * s), hub, "#5a3d24", M.Wood, BALL)
	local blades = { hp }
	for i = 0, 3 do
		local a = i * math.pi / 2
		local arm = hub * CFrame.Angles(0, 0, a)
		table.insert(blades, B.part(m, V(0.25 * s, 4.6 * s, 0.15), arm * CFrame.new(0, 2.4 * s, 0), "#7a5232", M.Wood))
		local sail = B.part(m, V(1.2 * s, 3.4 * s, 0.1), arm * CFrame.new(0.7 * s, 2.8 * s, -0.05), i % 2 == 0 and "#fff6e0" or "#ffd9a0", M.Fabric)
		sail.CastShadow = false
		table.insert(blades, sail)
	end
	for _, p in blades do
		local off = hub:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t)
			return hub * CFrame.Angles(0, 0, -t * 0.8) * off
		end)
	end
end

-- nuvem fofa que passa devagar
local function cloud(m: Instance, x: number, y: number, z: number, s: number)
	local ps = {
		ball(m, 9 * s, x, y, z, "#ffffff"),
		ball(m, 7 * s, x + 6 * s, y - 1 * s, z + 1, "#f4f8ff"),
		ball(m, 6.5 * s, x - 6 * s, y - 1.4 * s, z + 1, "#f4f8ff"),
		ball(m, 5 * s, x + 2 * s, y + 3 * s, z, "#ffffff"),
	}
	local ph = math.random() * 6
	for _, p in ps do
		p.CastShadow = false
		local base = p.CFrame
		Anim.add(p, function(t)
			return base + Vector3.new(math.sin(t * 0.05 + ph) * 12, 0, 0)
		end)
	end
end

-- coluna de fumaça ao longe: bolas que sobem e recomeçam
local function smoke(m: Instance, x: number, z: number, h: number)
	for k = 0, 4 do
		local d = 2.6 + k * 1.2
		local p = ball(m, d, x, 1, z, k < 2 and "#7d7872" or "#b4afa8")
		p.Transparency = 0.3 + k * 0.08
		p.CastShadow = false
		local base = O * CFrame.new(x, 1, z)
		Anim.add(p, function(t)
			local f = (t * 0.12 + k / 5) % 1
			return base + Vector3.new(f * 3, f * h, 0)
		end)
	end
end

local function scenery(m: Instance)
	-- chão: grama viva em dois tons, manchas mais claras e a terra de ninguém no meio (borda ondulada)
	part(m, V(300, 1, 220), CFrame.new(0, -0.5, -60), "#6fb547", M.Grass)
	for _, g in { { -18, 6, 16 }, { 20, -4, 18 }, { -34, -16, 20 }, { 36, 12, 16 }, { 0, -30, 26 }, { -8, 16, 12 }, { 14, 18, 10 } } do
		disc(m, g[3], 0.1, g[1], -0.07, g[2], "#82c556", M.Grass)
	end
	part(m, V(11, 1, 120), CFrame.new(0, -0.47, -40), "#c48c54", M.Ground)
	for i = 0, 15 do
		local z = 18 - i * 6.4
		for _, sx in { -1, 1 } do
			disc(m, 3.4 + (i * 7 + (sx > 0 and 3 or 0)) % 4 * 0.7, 0.1, sx * (5.4 + math.sin(i * 1.3 + sx) * 0.6), -0.05, z + sx * 1.6, "#c48c54", M.Ground)
		end
	end
	for _, c in { { -1.8, 5, 3.6 }, { 2.4, -4, 4.2 }, { -2.0, -12, 3.2 }, { 1.6, 13, 3.0 }, { 0.5, -22, 4.0 } } do
		crater(m, c[1], c[2], c[3])
	end
	hedgehog(m, 2.6, 7.5, 0.3)
	hedgehog(m, -2.8, -6.5, 1.1)
	hedgehog(m, 3.0, -15, 0.7)
	-- arame farpado curto em estacas cruzadas
	for _, w in { { 11, -4.6, -0.6 }, { -9, 0.8, 4.4 } } do
		for _, x in { w[2], w[3] } do
			for _, a in { 0.5, -0.5 } do
				part(m, V(0.18, 1.6, 0.18), CFrame.new(x, 0.7, w[1]) * CFrame.Angles(0, 0, a), "#6b4a2a", M.Wood).CastShadow = false
			end
		end
		local len = math.abs(w[3] - w[2])
		for _, y in { 0.55, 1.05 } do
			part(m, V(len, 0.08, 0.08), CFrame.new((w[2] + w[3]) / 2, y, w[1]), "#a6a69c", M.Metal).CastShadow = false
		end
	end
	-- sacos de areia diante de cada exército
	for _, sx in { -1, 1 } do
		sandbagWall(m, sx * 10.3, -9.5, 9.5)
	end
	-- cercas atrás das tropas e no canto da frente
	fence(m, -30, -15, -12.5)
	fence(m, 15, 30, -12.5)
	fence(m, -31, -22, 12)
	fence(m, 22, 31, 13)
	-- barracas dos dois lados
	tent(m, -28, -16.5, TEAMS[1].flag, 0.15)
	tent(m, 28, -16.5, TEAMS[2].flag, -0.15 + math.pi)
	-- bosque redondo ao fundo, arbustos e pedras
	local trees = { { -44, -24, 7 }, { -37, -21, 6 }, { -30, -25, 8 }, { -21, -22, 6.5 }, { -13, -27, 7.5 }, { -8, -21, 5.5 }, { 9, -22, 6 }, { 14, -27, 7.5 }, { 22, -22, 6.5 }, { 31, -25, 8 }, { 38, -21, 6 }, { 45, -24, 7 } }
	for i, t in trees do
		B.tree(m, O.X + t[1], O.Z + t[2], t[3], i % 5 == 0)
	end
	for _, b in { { -17, -16, 1 }, { 18, -17, 1.1 }, { -40, -13, 1.2 }, { 41, -14, 1.1 }, { -26, 15, 1.3 }, { 27, 16, 1.2 }, { 8, -17, 0.8 }, { -9, -18, 0.9 } } do
		bush(m, b[1], b[2], b[3])
	end
	for _, r in { { -20, 16, 1.4 }, { 21, 15, 1.2 }, { -6.5, 15, 0.8 }, { 7, -9.5, 0.7 }, { -35, 4, 1.3 }, { 35, -6, 1.4 }, { -8, -15, 0.9 } } do
		rocks(m, r[1], r[2], r[3])
	end
	-- caixotes de munição e barris perto da frente
	for _, c in { { -15, 10.5, 1 }, { 16, 11, -1 } } do
		local cx, cz, sx = c[1], c[2], c[3]
		part(m, V(1.6, 1.1, 1.1), CFrame.new(cx, 0.55, cz) * CFrame.Angles(0, 0.2 * sx, 0), "#b8844a", M.WoodPlanks)
		part(m, V(1.2, 0.9, 0.9), CFrame.new(cx + 0.3 * sx, 1.55, cz - 0.1) * CFrame.Angles(0, -0.3 * sx, 0), "#c8955a", M.WoodPlanks).CastShadow = false
		part(m, V(1.64, 0.16, 1.14), CFrame.new(cx, 0.75, cz) * CFrame.Angles(0, 0.2 * sx, 0), "#6b4a2a", M.Wood).CastShadow = false
		for k = 0, 1 do
			part(m, V(1.2, 0.85, 0.85), CFrame.new(cx + sx * (1.5 + k * 0.95), 0.6, cz + 0.6) * CFrame.Angles(0, 0, math.pi / 2), k == 0 and "#3f7a4a" or "#c0453a", M.Metal, CYL).CastShadow = false
		end
	end
	-- florzinhas na grama da frente
	local fc = { "#ffe14d", "#ffffff", "#ff8fb8", "#ffb347" }
	for i = 0, 17 do
		local x = -30 + (i * 37) % 60
		if math.abs(x) > 7 then
			ball(m, 0.42, x, 0.15, 10 + (i * 13) % 9, fc[i % 4 + 1]).CastShadow = false
		end
	end
	-- colinas, moinho, nuvens e fumaça ao longe
	for i, h in { { -80, -95, 38 }, { -38, -110, 46 }, { 10, -100, 34 }, { 52, -108, 48 }, { 95, -96, 36 }, { -120, -80, 40 }, { 130, -84, 40 } } do
		local hill = part(m, V(h[3] * 2, h[3] * 2, h[3] * 2), CFrame.new(h[1], -h[3] * 0.62, h[2]), i % 2 == 0 and "#5ea444" or "#78bb52", M.Grass, BALL)
		hill.CastShadow = false
	end
	windmill(m, 16, -48, 1.0)
	for _, c in { { -60, 34, -130, 1.3 }, { 10, 40, -150, 1.6 }, { 70, 30, -125, 1.2 }, { -20, 26, -110, 0.9 } } do
		cloud(m, c[1], c[2], c[3], c[4])
	end
	smoke(m, -34, -52, 22)
	smoke(m, 40, -62, 26)
end

-- ===================== montagem =====================
export type Opts = { me: string?, foe: string?, mixes: { any }?, vice: string?, origin: Vector3? }

function Battlefield.build(parent: Instance, opts: Opts)
	local root = Instance.new("Model")
	root.Name = "CampoBatalha"
	root.Parent = parent
	O = CFrame.new(opts.origin or Vector3.zero)
	local origin = O
	scenery(root)

	type Side = { hero: Model?, base: CFrame, units: { Squad }, alive: number, dir: number, st: SideState }
	local sides: { Side } = {}
	local ids = { opts.me, opts.foe }
	local UNITS = Battlefield.UNITS
	for si = 1, 2 do
		local id = ids[si]
		local dir = si == 1 and 1 or -1
		local T = TEAMS[si]
		local st: SideState = { cheer = false }
		local sd: Side = { hero = nil, base = CFrame.new(), units = {}, alive = UNITS, dir = dir, st = st }
		-- comandante na frente, virado para o inimigo e um pouco para a câmera, sobre um tablado na cor do time
		local hx, hz = -7.4 * dir, 2.4
		disc(root, 5.0, 0.18, hx, 0, hz, GOLD, M.Metal)
		disc(root, 4.5, 0.3, hx, 0, hz, T.flag)
		disc(root, 3.3, 0.32, hx, 0, hz, shade(T.flag, -0.25))
		-- losangos dourados girando em volta do tablado
		local ringPivot = origin * CFrame.new(hx, 0.6, hz)
		for i = 0, 5 do
			local a = i * math.pi / 3
			local dp = B.part(root, V(0.36, 0.36, 0.36), ringPivot * CFrame.new(math.cos(a) * 2.6, 0, math.sin(a) * 2.6) * CFrame.Angles(math.pi / 4, 0, math.pi / 4), GOLD, M.Neon)
			dp.CastShadow = false
			local off = ringPivot:ToObjectSpace(dp.CFrame)
			Anim.add(dp, function(t)
				return ringPivot * CFrame.Angles(0, t * 0.9 * dir, 0) * off + Vector3.new(0, math.sin(t * 2 + i) * 0.12, 0)
			end)
		end
		local yaw = dir * (math.pi / 2 - 0.55)
		sd.base = origin * CFrame.new(hx, 0.3, hz) * CFrame.Angles(0, yaw, 0)
		if id and Data.heroById(id) then
			local okF, fig = pcall(Figure.build, root, id, si == 1 and Data.equippedSkins[id] or nil)
			if okF and fig then
				fig:PivotTo(sd.base)
				sd.hero = fig
			end
			-- vice-comandante ao lado, um passo atrás
			if si == 1 and opts.vice and Data.heroById(opts.vice) then
				local okV, vfig = pcall(Figure.build, root, opts.vice, Data.equippedSkins[opts.vice])
				if okV and vfig then
					disc(root, 4.0, 0.22, hx - 2.6 * dir, 0, hz - 4.2, T.flag)
					vfig:PivotTo(origin * CFrame.new(hx - 2.6 * dir, 0.22, hz - 4.2) * CFrame.Angles(0, yaw, 0))
				end
			end
		else
			B.flag(root, origin.X + hx, 0.3, origin.Z + hz, 6, T.flag)
		end
		-- bandeiras grandes do time balançando
		B.flag(root, origin.X - 18 * dir, 0, origin.Z - 11.5, 9, T.flag)
		B.flag(root, origin.X - 10.3 * dir, 1.2, origin.Z - 10.2, 5.5, T.flag)
		-- tropas em formação (tanques na frente, infantaria no meio, artilharia atrás), proporcionais à mistura;
		-- as baixas somem de trás para a frente
		local mix = (opts.mixes and opts.mixes[si]) or { inf = 5, art = 3, tnk = 2, t = 1 }
		local tot = math.max(1, (mix.inf or 0) + (mix.art or 0) + (mix.tnk or 0))
		local nT = math.floor(UNITS * (mix.tnk or 0) / tot + 0.5)
		local nA = math.floor(UNITS * (mix.art or 0) / tot + 0.5)
		if (mix.tnk or 0) > 0 then
			nT = math.max(nT, 1)
		end
		if (mix.art or 0) > 0 then
			nA = math.max(nA, 1)
		end
		nT = math.min(nT, 4)
		nA = math.min(nA, UNITS - nT, 4)
		local order = {}
		for _ = 1, nT do
			table.insert(order, "tnk")
		end
		for _ = 1, UNITS - nT - nA do
			table.insert(order, "inf")
		end
		for _ = 1, nA do
			table.insert(order, "art")
		end
		local tier = math.clamp(mix.t or 1, 1, 3)
		local face = dir == 1 and -0.3 or math.pi + 0.3
		for u, ty in order do
			local row, colI = (u - 1) % 4, (u - 1) // 4
			local x = (-12.6 - colI * 4.7) * dir
			local z = -7.2 + row * 4.8 + (colI % 2) * 1.0
			local cf = origin * CFrame.new(x, 0, z) * CFrame.Angles(0, face, 0)
			local m = Instance.new("Model")
			m.Name = "Grupo_" .. ty
			m.Parent = root
			local sq: Squad = { m = m, kind = ty, muzzle = Vector3.zero, shot = -10 }
			local ok, mz = pcall(function()
				if ty == "tnk" then
					return tank(m, cf, T, tier, sq)
				elseif ty == "art" then
					return cannon(m, cf, T, tier, sq, st)
				end
				return infantry(m, cf, T, tier, st, u == nT + 2)
			end)
			sq.muzzle = ok and mz or cf.Position + Vector3.new(0, 1.5, 0)
			m.WorldPivot = cf
			table.insert(sd.units, sq)
		end
		sd.alive = #sd.units
		sides[si] = sd
	end
	O = CFrame.new()

	-- ===================== efeitos =====================
	local function flash(pos: Vector3, color: string, size: number, t: number)
		local p = B.part(root, V(0.4, 0.4, 0.4), CFrame.new(pos), color, M.Neon, BALL)
		p.CastShadow = false
		TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = V(size, size, size), Transparency = 1 }):Play()
		task.delay(t + 0.05, function()
			p:Destroy()
		end)
	end
	-- nuvem de fumaça que sobe e some
	local function puff(pos: Vector3, size: number)
		local p = B.part(root, V(size * 0.5, size * 0.5, size * 0.5), CFrame.new(pos), "#d9d4cc", M.SmoothPlastic, BALL)
		p.CastShadow = false
		p.Transparency = 0.25
		TweenService:Create(p, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = V(size, size, size), Transparency = 1, CFrame = CFrame.new(pos + V(0, 2.5, 0)) }):Play()
		task.delay(1.15, function()
			p:Destroy()
		end)
	end
	local function randomSquad(sd: Side): Squad?
		if sd.alive <= 0 then
			return nil
		end
		return sd.units[math.random(1, sd.alive)]
	end
	local function randomPos(sd: Side): Vector3
		local sq = randomSquad(sd)
		if sq then
			return sq.m.WorldPivot.Position
		end
		return sd.base.Position
	end
	local function nudge(sd: Side, dz: number, dur: number)
		local hero = sd.hero
		if hero then
			local base = sd.base
			hero:PivotTo(base * CFrame.new(0, 0, dz))
			task.delay(dur, function()
				if hero.Parent then
					hero:PivotTo(base)
				end
			end)
		end
	end

	local F = {}
	F.model = root
	F.units = UNITS
	-- câmera: entra de cima com suavidade e depois respira devagar
	function F.cam(t: number): CFrame
		local k = 1 - (1 - math.min(t / 2.5, 1)) ^ 3
		local pos = V(math.sin(t * 0.25) * 3.5, 22 - 7 * k + math.sin(t * 0.4) * 0.4, 54 - 14 * k)
		return origin * CFrame.lookAt(pos, V(0, 2.4, -1))
	end
	function F.setAlive(si: number, frac: number)
		local sd = sides[si]
		local n = math.clamp(math.ceil(frac * UNITS - 0.001), 0, UNITS)
		for i = n + 1, sd.alive do
			local sq = sd.units[i]
			if sq and sq.m.Parent then
				local pos = sq.m.WorldPivot.Position
				flash(pos + V(0, 1, 0), "#ffb347", 4, 0.45)
				puff(pos + V(0, 1.2, 0), 4)
				sq.m:Destroy()
			end
		end
		sd.alive = math.min(sd.alive, n)
	end
	function F.hit(si: number)
		local sd = sides[si]
		local p = randomPos(sd)
		flash(p + V(math.random() - 0.5, 1.2, math.random() - 0.5), "#ff7a2a", 5, 0.5)
		puff(p + V(0, 2, 0), 5)
		nudge(sd, -0.3, 0.08) -- o comandante recua com o impacto
	end
	function F.volley(meSkill: boolean, foeSkill: boolean)
		local now = os.clock()
		for si, sd in sides do
			local skill = (si == 1 and meSkill) or (si == 2 and foeSkill)
			local foe = sides[3 - si]
			for k = 1, skill and 5 or 3 do
				local sq = randomSquad(sd)
				local from = sq and sq.muzzle or (sd.base.Position + V(1.8 * sd.dir, 1.6, 0))
				if sq then
					sq.shot = now -- canhões e tanques recuam
				end
				flash(from, skill and "#ffd76a" or "#fff1b0", skill and 2.4 or 1.6, 0.18)
				if sq and sq.kind ~= "inf" then
					puff(from, 2.2)
				end
				-- traçante em arco até um alvo do outro lado
				local to = randomPos(foe) + V(math.random() - 0.5, 1, math.random() - 0.5)
				local tr = B.part(root, V(0.2, 0.2, 1.8), CFrame.lookAt(from, to), skill and "#ffd76a" or "#ffe7a0", M.Neon)
				tr.CastShadow = false
				local mid = (from + to) / 2 + V(0, 2 + (from - to).Magnitude * 0.06, 0)
				local dur = 0.22 + k * 0.03
				TweenService:Create(tr, TweenInfo.new(dur / 2, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(mid, to) }):Play()
				task.delay(dur / 2, function()
					if tr.Parent then
						TweenService:Create(tr, TweenInfo.new(dur / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.lookAt(to, to + (to - mid)) }):Play()
					end
				end)
				task.delay(dur + 0.02, function()
					if tr.Parent then
						tr:Destroy()
						flash(to, "#ff9a3a", 2.4, 0.3)
					end
				end)
			end
			nudge(sd, 0.7, 0.15) -- e avança um passo no ataque
			if skill then
				flash(sd.base.Position + V(0, 3, 0), "#ffd76a", 9, 0.6)
			end
		end
	end
	function F.finish(win: boolean)
		local loser = sides[win and 2 or 1]
		if loser.hero then
			-- o derrotado cai para trás
			loser.hero:PivotTo(loser.base * CFrame.new(0, 0.6, 1.5) * CFrame.Angles(-1.35, 0, 0))
		end
		local w = sides[win and 1 or 2]
		w.st.cheer = true -- as tropas do vencedor comemoram pulando
		flash(w.base.Position + V(0, 4, 0), "#ffd76a", 12, 0.9)
		for i = 1, 5 do
			task.delay(i * 0.12, function()
				if root.Parent then
					flash(w.base.Position + V(math.random() * 6 - 3, 5 + math.random() * 3, math.random() * 4 - 2), i % 2 == 0 and "#ffffff" or "#ffd76a", 2, 0.5)
				end
			end)
		end
	end
	return F
end

return Battlefield
