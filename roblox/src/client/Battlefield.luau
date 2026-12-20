-- 7x Kingdom — campo de batalha 3D do replay de combate (campanha, arena, muralha, labirinto)
-- Monta um Model com o cenário em estilo desenho animado (grama com relevo e manchas, terra de ninguém com lama,
-- poças, marcas de lagarta e crateras, trincheiras de sacos de areia escoradas com tábuas, arame farpado, árvores
-- quebradas, ninhos de metralhadora, estandartes, moinho e neblina ao longe), as tropas dos dois lados (atacante
-- azul, defensor vermelho) e os comandantes à frente. Tudo é montado em volta de "origin" (o replay usa um
-- WorldModel de ViewportFrame; as fotos de teste montam no workspace, longe do resto).
-- Lado 1 = atacante, à esquerda (x < 0), olhando para +X; lado 2 = defensor, à direita. Câmera em +Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Data = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Data"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Figure = require(script.Parent:WaitForChild("Figure"))
local Castle = require(script.Parent:WaitForChild("Castle"))
local Models3D = require(script.Parent:WaitForChild("Models3D"))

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
local UP = CFrame.Angles(0, 0, math.pi / 2) -- cilindro com o eixo em pé
local SIDEWAYS = CFrame.Angles(0, math.pi / 2, 0) -- cilindro com o eixo ao longo de Z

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
	local p = part(m, V(h, d, d), CFrame.new(x, y + h / 2, z) * UP, col, mat or M.SmoothPlastic, CYL)
	p.CastShadow = false
	return p
end
-- peça fina ligando dois pontos (arame, galho): comprimento no eixo X
local function link(m: Instance, a: Vector3, b: Vector3, t: number, col: Color3 | string, mat: Enum.Material?): Part
	local mid = (a + b) / 2
	local d = b - a
	local p = part(m, V(t, t, d.Magnitude), CFrame.lookAt(mid, b), col, mat or M.SmoothPlastic)
	p.CastShadow = false
	return p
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
type SideState = { cheer: boolean, down: boolean }
type Piece = { p: BasePart, k: number, off: CFrame }

-- soldado com proporção de adulto (frente para +X de cf, cf já em coordenadas do mundo): capacete da época na cor do time,
-- mochila com cobertor, bandoleira e fuzil seguro com as duas mãos. Marcha no lugar balançando o corpo, avança
-- um passo quando o grupo atira, comemora pulando com a arma no alto e murcha na derrota.
local function soldier(m: Instance, cf: CFrame, T: Team, tier: number, st: SideState, sq: Squad?)
	local ph = math.random() * 6.283
	local pieces: { Piece } = {}
	-- k: 0 = corpo, 1 e 2 = pernas, 3 = braços e arma (giram no ombro)
	local function P(size: Vector3, x: number, y: number, z: number, col: Color3 | string, k: number, mat: Enum.Material?, shape: Enum.PartType?, rot: CFrame?)
		local p = B.part(m, size, cf * CFrame.new(x, y, z) * (rot or CFrame.new()), col, mat or M.SmoothPlastic, shape)
		p.CastShadow = false
		table.insert(pieces, { p = p, k = k, off = cf:ToObjectSpace(p.CFrame) })
	end
	-- modelo do Blender ("soldado"), quando enviado: corpo inteiro numa peça por cor, uniforme e capacete
	-- na cor do time; balança, avança e comemora inteiro (sem mexer braço e perna)
	local mesh = Models3D.get("soldado", 3.05)
	if mesh then
		local bcf, ext = mesh:GetBoundingBox()
		local fundo = bcf.Position - V(0, ext.Y / 2, 0)
		-- no Blender a frente é -Y (chega como +Z); aqui o soldado olha para +X
		mesh:PivotTo(cf * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(mesh:GetPivot().Position - fundo) + V(0, B.lift, 0))
		local uni = Color3.fromHex(T.uni)
		local hc = Color3.fromHex(T.helm)
		for _, d in mesh:GetDescendants() do
			if d:IsA("BasePart") then
				if string.find(d.Name, "uniforme", 1, true) then
					d.Color = uni
				elseif string.find(d.Name, "chapeu", 1, true) then
					d.Color = hc
				end
				d.CastShadow = false
				d.Parent = m
				table.insert(pieces, { p = d, k = 0, off = cf:ToObjectSpace(d.CFrame) })
			end
		end
		mesh:Destroy()
	else
		local helm = T.helm
		-- pernas com botas (proporção de adulto: a cabeça é 1/7 da altura)
		for i, z in { -0.17, 0.17 } do
			P(V(0.3, 1.2, 0.3), 0, 0.82, z, T.dark, i, M.Fabric)
			P(V(0.46, 0.3, 0.32), 0.06, 0.15, z, "#2e2219", i)
		end
		-- tronco: túnica, cinto, bandoleira cruzada, mochila e cobertor enrolado
		P(V(0.48, 0.9, 0.7), 0, 1.84, 0, T.uni, 0, M.Fabric)
		P(V(0.5, 0.36, 0.66), 0, 1.5, 0, shade(T.uni, 0.08), 0, M.Fabric) -- quadril
		P(V(0.52, 0.12, 0.72), 0, 1.44, 0, "#4a3322", 0)
		P(V(0.08, 0.08, 0.08), 0.26, 1.44, 0, GOLD, 0, M.Metal) -- fivela
		P(V(0.04, 1.0, 0.13), 0.255, 1.86, 0, tier >= 3 and GOLD or "#6b4a2e", 0, nil, nil, CFrame.Angles(0.6, 0, 0))
		P(V(0.3, 0.56, 0.56), -0.39, 1.92, 0, shade(T.dark, -0.12), 0, M.Fabric)
		P(V(0.6, 0.22, 0.22), -0.44, 2.28, 0, "#a89566", 0, M.Fabric, CYL, SIDEWAYS)
		-- gola, pescoço e cabeça com rosto
		P(V(0.4, 0.1, 0.42), 0.02, 2.3, 0, shade(T.uni, 0.2), 0, M.Fabric)
		P(V(0.2, 0.16, 0.2), 0.03, 2.38, 0, shade(SKIN, 0.08), 0, nil, CYL, UP)
		P(V(0.5, 0.5, 0.5), 0.04, 2.66, 0, SKIN, 0, nil, BALL)
		P(V(0.3, 0.22, 0.34), 0.1, 2.5, 0, SKIN, 0) -- queixo
		for _, z in { -0.09, 0.09 } do
			P(V(0.06, 0.06, 0.06), 0.28, 2.68, z, "#231f1c", 0, nil, BALL)
			P(V(0.03, 0.025, 0.12), 0.28, 2.74, z, "#3a2c20", 0) -- sobrancelha
		end
		P(V(0.1, 0.12, 0.07), 0.3, 2.6, 0, shade(SKIN, 0.06), 0) -- nariz
		P(V(0.03, 0.025, 0.14), 0.25, 2.5, 0, "#8a4a3c", 0) -- boca
		for _, z in { -0.25, 0.25 } do
			P(V(0.08, 0.14, 0.06), 0.02, 2.64, z, shade(SKIN, 0.05), 0) -- orelhas
		end
		-- capacete de cada época, sempre na cor do time
		if tier == 1 then
			-- 1ª Guerra: aba larga e crista no alto
			P(V(0.56, 0.56, 0.56), 0.03, 2.8, 0, helm, 0, M.Metal, BALL)
			P(V(0.06, 0.82, 0.82), 0.03, 2.76, 0, shade(helm, 0.15), 0, M.Metal, CYL, UP)
			P(V(0.46, 0.1, 0.07), 0, 3.08, 0, shade(helm, -0.2), 0, M.Metal)
		else
			-- 2ª Guerra: redondo com aba curta e faixa de rede; Guerra Fria: com óculos de proteção
			P(V(0.6, 0.6, 0.6), 0.02, 2.78, 0, helm, 0, M.Metal, BALL)
			P(V(0.07, 0.68, 0.68), 0.02, 2.7, 0, shade(helm, 0.15), 0, M.Metal, CYL, UP)
			if tier == 2 then
				P(V(0.07, 0.62, 0.62), 0.02, 2.86, 0, "#56603a", 0, M.Fabric, CYL, UP)
			else
				P(V(0.08, 0.63, 0.63), 0.02, 2.9, 0, "#2a2a2c", 0, nil, CYL, UP)
				for _, z in { -0.1, 0.1 } do
					P(V(0.06, 0.15, 0.15), 0.3, 2.92, z, "#8fe0ff", 0, M.Glass, CYL)
				end
			end
		end
		-- braços, mãos e fuzil (com baioneta na 1ª Guerra, fuzil de assalto escuro na Guerra Fria)
		P(V(0.2, 0.62, 0.2), 0.06, 1.92, 0.4, T.uni, 3, M.Fabric, nil, CFrame.Angles(0.25, 0, 0.35))
		P(V(0.5, 0.17, 0.17), 0.32, 1.66, 0.36, T.uni, 3, M.Fabric, nil, CFrame.Angles(0, 0.4, 0.2))
		P(V(0.2, 0.62, 0.2), 0.12, 1.96, -0.36, T.uni, 3, M.Fabric, nil, CFrame.Angles(-0.35, 0, 0.6))
		P(V(0.56, 0.17, 0.17), 0.42, 1.8, -0.18, T.uni, 3, M.Fabric, nil, CFrame.Angles(0, -0.7, 0.25))
		P(V(0.16, 0.16, 0.16), 0.56, 1.72, 0.26, SKIN, 3, nil, BALL)
		P(V(0.15, 0.15, 0.15), 0.66, 1.88, 0.02, SKIN, 3, nil, BALL)
		local stock = tier >= 3 and "#2c2e30" or WOOD
		P(V(0.95, 0.14, 0.1), 0.48, 1.76, 0.16, stock, 3, tier >= 3 and M.Metal or M.Wood, nil, CFrame.Angles(0, 0, 0.32))
		P(V(0.8, 0.06, 0.06), 1.25, 2.04, 0.16, "#2e3236", 3, M.Metal, nil, CFrame.Angles(0, 0, 0.32))
		if tier == 1 then
			P(V(0.36, 0.04, 0.05), 1.78, 2.23, 0.16, "#e4e8ec", 3, M.Metal, nil, CFrame.Angles(0, 0, 0.32))
		elseif tier >= 3 then
			P(V(0.1, 0.26, 0.08), 0.74, 1.72, 0.16, "#1f2022", 3, M.Metal, nil, CFrame.Angles(0, 0, 0.5))
		end
	end
	-- pose do quadro (calculada uma vez e usada por todas as peças)
	local SHO = CFrame.new(0.02, 2.2, 0)
	local SHI = SHO:Inverse()
	local lastT = -1
	local body, arm, leg1, leg2 = cf, cf, cf, cf
	local function pose(t: number)
		if t == lastT then
			return
		end
		lastT = t
		local s = math.sin(t * 4 + ph)
		local hop, roll, lift, raise, lean = math.abs(s) * 0.08, s * 0.07, 0.16, 0, 0
		if st.cheer then
			local c = math.sin(t * 5.5 + ph)
			hop, roll, lift = math.abs(c) * 0.6, c * 0.1, 0.1
			raise = 0.95 + math.sin(t * 11 + ph) * 0.2
		elseif st.down then
			hop, roll, lift, raise, lean = 0, s * 0.02, 0, -0.5, -0.14
		end
		local fwd = 0
		if sq then
			local d = t - sq.shot
			if d > 0 and d < 0.7 then
				local b = math.sin(d / 0.7 * math.pi)
				fwd = b * 0.7
				raise += b * 0.15
			end
		end
		body = cf * CFrame.new(fwd, hop, 0) * CFrame.Angles(roll, 0, lean)
		arm = body * SHO * CFrame.Angles(0, 0, raise) * SHI
		leg1 = body + V(0, math.max(0, s) * lift, 0)
		leg2 = body + V(0, math.max(0, -s) * lift, 0)
	end
	for _, pc in pieces do
		local k, off = pc.k, pc.off
		Anim.add(pc.p, function(t)
			pose(t)
			if k == 0 then
				return body * off
			elseif k == 1 then
				return leg1 * off
			elseif k == 2 then
				return leg2 * off
			end
			return arm * off
		end)
	end
end

-- infantaria: 3 soldados em cunha
local function infantry(m: Model, cf: CFrame, T: Team, tier: number, st: SideState, sq: Squad, bearer: boolean): Vector3
	for _, p in { { 0.8, 0 }, { -0.7, -1.3 }, { -0.7, 1.3 } } do
		soldier(m, cf * CFrame.new(p[1], 0, p[2]), T, tier, st, sq)
	end
	-- porta-estandarte (um por exército): pano na cor do time com faixa dourada
	if bearer then
		local pole = cf * CFrame.new(-1.05, 0, -1.95)
		B.part(m, V(0.12, 4.4, 0.12), pole * CFrame.new(0, 2.2, 0), "#5a3d24", M.Wood).CastShadow = false
		local ph = math.random() * 6
		local pv = pole * CFrame.new(0, 3.75, 0)
		for _, f in { { V(1.6, 1.0, 0.07), T.flag }, { V(1.62, 0.16, 0.09), GOLD } } do
			local fl = B.part(m, f[1], pv * CFrame.new(0.82, 0, 0), f[2], M.Fabric)
			fl.CastShadow = false
			Anim.sway(fl, pv, 0.25, 3, ph)
		end
		B.part(m, V(0.3, 0.3, 0.3), pole * CFrame.new(0, 4.45, 0), GOLD, M.Metal, BALL).CastShadow = false
	end
	return (cf * CFrame.new(3.05, 1.8, 0.3)).Position
end

-- peças que giram/recuam juntas em volta de um pivô (cano do canhão)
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

-- tanque de desenho: casco na cor do time com friso claro, lagartas com rodas que giram, faróis, escapamento
-- soltando fumaça, torre que vigia e canhão que recua. Vai e volta devagar no lugar; no tiro, empina e recua.
local function tank(m: Model, cf: CFrame, T: Team, tier: number, sq: Squad): Vector3
	local k = ({ 0.85, 1, 1.15 })[tier]
	local col = Color3.fromHex(T.metal)
	local dark = shade(col, 0.25)
	local light = shade(col, -0.28)
	local track = "#2b2a28"
	local ph = math.random() * 6.283
	-- kind: 0 = casco, 1 = torre, 2 = cano (recua), 3 = roda (gira); piv = pivô local (já em escala)
	type TP = { p: BasePart, kind: number, piv: CFrame, off: CFrame }
	local list: { TP } = {}
	local TURRET = CFrame.new(-0.35 * k, 0, 0)
	local function reg(p: BasePart, kind: number, piv: CFrame): BasePart
		table.insert(list, { p = p, kind = kind, piv = piv, off = (cf * piv):ToObjectSpace(p.CFrame) })
		return p
	end
	local function P(kind: number, size: Vector3, c: CFrame, color: Color3 | string, mat: Enum.Material?, shape: Enum.PartType?, piv: CFrame?): BasePart
		local p = B.part(m, size * k, cf * CFrame.new(c.Position * k) * c.Rotation, color, mat or M.SmoothPlastic, shape)
		if size.Magnitude * k < 3 then
			p.CastShadow = false
		end
		return reg(p, kind, piv or (if kind == 1 or kind == 2 then TURRET else CFrame.new()))
	end
	-- casco
	P(0, V(4.4, 0.8, 2.1), CFrame.new(0, 0.8, 0), dark)
	P(0, V(4.0, 0.7, 2.8), CFrame.new(-0.15, 1.45, 0), col)
	reg(B.wedge(m, V(2.8, 0.7, 0.9) * k, cf * CFrame.new(2.3 * k, 1.45 * k, 0) * CFrame.Angles(0, -math.pi / 2, 0), col, M.SmoothPlastic), 0, CFrame.new())
	for _, sz in { -1, 1 } do
		P(0, V(4.0, 0.12, 0.14), CFrame.new(-0.15, 1.82, sz * 1.36), light) -- friso
		P(0, V(0.3, 0.3, 0.3), CFrame.new(2.2, 1.0, sz * 0.75), "#fff2c0", M.Neon, BALL) -- faróis
		if tier >= 3 then
			P(0, V(3.0, 0.14, 0.06), CFrame.new(-0.3, 1.45, sz * 1.42), GOLD, M.Metal) -- faixa dourada
		end
	end
	-- lagartas arredondadas, para-lamas e rodas com raio (o raio mostra a roda girando)
	for _, sz in { -1, 1 } do
		local z = sz * 1.45
		P(0, V(3.8, 1.0, 0.76), CFrame.new(0, 0.55, z), track)
		for _, ex in { -1.9, 1.9 } do
			P(0, V(0.76, 1.0, 1.0), CFrame.new(ex, 0.55, z) * SIDEWAYS, track, nil, CYL)
		end
		for _, x in { -1.35, -0.45, 0.45, 1.35 } do
			local piv = CFrame.new(x * k, 0.52 * k, (z + sz * 0.39) * k)
			P(3, V(0.12, 0.62, 0.62), CFrame.new(x, 0.52, z + sz * 0.39) * SIDEWAYS, "#a29c86", M.Metal, CYL, piv)
			P(3, V(0.5, 0.12, 0.08), CFrame.new(x, 0.52, z + sz * 0.46), "#4a463e", M.Metal, nil, piv)
		end
		P(0, V(4.6, 0.14, 0.9), CFrame.new(0, 1.12, z), light)
	end
	-- escapamento e caixas na traseira
	P(0, V(0.5, 0.3, 0.3), CFrame.new(-2.3, 1.35, 0.95), "#3a3836", M.Metal, CYL)
	P(0, V(0.6, 0.45, 1.6), CFrame.new(-2.0, 1.98, 0), "#a87a42", M.Wood)
	-- torre
	local ty = 1.8
	P(1, V(0.9, 2.3, 2.3), CFrame.new(-0.35, ty + 0.45, 0) * UP, col, nil, CYL)
	P(1, V(0.26, 1.9, 1.9), CFrame.new(-0.35, ty + 1.0, 0) * UP, dark, nil, CYL)
	if tier >= 2 then
		P(1, V(0.14, 2.42, 2.42), CFrame.new(-0.35, ty + 0.08, 0) * UP, GOLD, M.Metal, CYL) -- anel dourado
	end
	P(1, V(0.55, 0.7, 1.0), CFrame.new(0.85, ty + 0.45, 0), dark)
	local len = ({ 2.2, 2.9, 3.6 })[tier]
	P(2, V(len, 0.38, 0.38), CFrame.new(1.1 + len / 2, ty + 0.5, 0), "#3a3d40", M.Metal, CYL)
	P(2, V(0.45, 0.56, 0.56), CFrame.new(1.1 + len, ty + 0.5, 0), "#2c2e30", M.Metal, CYL)
	-- estrela na lateral da torre
	for _, sz in { -1, 1 } do
		P(1, V(0.06, 0.62, 0.62), CFrame.new(-0.35, ty + 0.5, sz * 1.16) * SIDEWAYS, tier >= 2 and GOLD or "#f4f1e6", nil, CYL)
	end
	-- tanquista saindo da escotilha e antena com flâmula do time
	P(1, V(0.42, 0.62, 0.62), CFrame.new(-0.85, ty + 1.3, 0.3), T.uni, M.Fabric)
	P(1, V(0.18, 0.14, 0.18), CFrame.new(-0.84, ty + 1.66, 0.3), SKIN, nil, CYL, UP)
	P(1, V(0.44, 0.44, 0.44), CFrame.new(-0.83, ty + 1.92, 0.3), SKIN, nil, BALL)
	P(1, V(0.26, 0.2, 0.3), CFrame.new(-0.78, ty + 1.78, 0.3), SKIN) -- queixo
	for _, z in { 0.22, 0.38 } do
		P(1, V(0.05, 0.05, 0.05), CFrame.new(-0.6, ty + 1.94, z), "#231f1c", nil, BALL)
	end
	P(1, V(0.08, 0.1, 0.06), CFrame.new(-0.58, ty + 1.87, 0.3), SKIN) -- nariz
	-- capacete acolchoado de tanquista
	P(1, V(0.5, 0.5, 0.5), CFrame.new(-0.86, ty + 2.04, 0.3), "#3a2e26", M.Fabric, BALL)
	if tier >= 2 then
		P(1, V(0.1, 0.1, 0.36), CFrame.new(-0.62, ty + 2.12, 0.3), GOLD, M.Metal) -- óculos
	end
	P(1, V(0.07, 1.8, 0.07), CFrame.new(-1.5, ty + 1.8, -0.7), "#2a2a2a", M.Metal)
	P(1, V(0.7, 0.42, 0.04), CFrame.new(-1.15, ty + 2.5, -0.7), T.flag, M.Fabric)
	-- pose do quadro: vai e volta, empina no tiro, torre vigia, rodas giram conforme anda
	local lastT = -1
	local drive, yaw, kick, spin = cf, 0, 0, 0
	local function pose(t: number)
		if t == lastT then
			return
		end
		lastT = t
		local d = math.sin(t * 0.55 + ph) * 0.5 * k
		local rk = recoil(t - sq.shot)
		drive = cf * CFrame.new(d - rk * 0.25 * k, 0, 0) * CFrame.Angles(0, 0, rk * 0.05)
		yaw = math.sin(t * 0.7 + ph) * 0.12
		kick = rk * 0.45 * k
		spin = d / (0.31 * k)
	end
	for _, e in list do
		local kind, piv, off = e.kind, e.piv, e.off
		Anim.add(e.p, function(t)
			pose(t)
			if kind == 0 then
				return drive * off
			elseif kind == 1 then
				return drive * piv * CFrame.Angles(0, yaw, 0) * off
			elseif kind == 2 then
				return drive * piv * CFrame.Angles(0, yaw, 0) * CFrame.new(-kick, 0, 0) * off
			end
			return drive * piv * CFrame.Angles(0, 0, -spin) * off
		end)
	end
	-- fumaça do escapamento (duas bolas que sobem e recomeçam)
	for i = 0, 1 do
		local p = B.part(m, V(0.62, 0.62, 0.62) * k, cf, "#8d8780", M.SmoothPlastic, BALL)
		p.Transparency = 0.35 + i * 0.2
		p.CastShadow = false
		Anim.add(p, function(t)
			pose(t)
			local f = (t * 0.6 + i * 0.5 + ph) % 1
			return drive * CFrame.new((-2.6 - f * 0.8) * k, (1.45 + f * 1.9) * k, 0.95 * k)
		end)
	end
	return (cf * CFrame.new((1.3 + len) * k, (ty + 0.5) * k, 0)).Position
end

-- canhão de campanha: rodas grandes com raios e cubo dourado, escudo na cor do time, cano que recua e um artilheiro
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
		local w = CFrame.new(0, 0.75, sz * 1.1) * SIDEWAYS
		P(V(0.26, 1.5, 1.5), w, "#7a4e2a", M.Wood, CYL)
		P(V(0.3, 1.18, 1.18), w, "#a06a3a", M.Wood, CYL).CastShadow = false
		for _, a in { 0.4, 0.4 + math.pi / 2 } do
			P(V(1.2, 0.12, 0.08), CFrame.new(0, 0.75, sz * 1.27) * CFrame.Angles(0, 0, a), "#5e3a1e", M.Wood).CastShadow = false
		end
		P(V(0.36, 0.42, 0.42), w, GOLD, M.Metal, CYL).CastShadow = false
	end
	-- escudo com remate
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
	soldier(m, cf * CFrame.new(-1.1 * k, 0, -1.8 * k), T, tier, st, nil)
	return (cf * CFrame.new(-0.1 * k, 1.35 * k, 0) * CFrame.Angles(0, 0, up) * CFrame.new((len + 0.4) * k, 0, 0)).Position
end

-- ===================== cenário =====================
-- coluna de fumaça: bolas que sobem e recomeçam
local function smoke(m: Instance, x: number, z: number, h: number, n: number, d0: number)
	for k = 0, n - 1 do
		local d = d0 + k * d0 * 0.45
		local p = ball(m, d, x, 1, z, k < n / 2 and "#7d7872" or "#b4afa8")
		p.Transparency = 0.3 + k * 0.08
		p.CastShadow = false
		local base = O * CFrame.new(x, 1, z)
		Anim.add(p, function(t)
			local f = (t * 0.12 + k / n) % 1
			return base + V(f * h * 0.14, f * h, 0)
		end)
	end
end

-- trincheira: duas fiadas de sacos de areia (três tons), escoramento de tábuas e estacas atrás, chão batido
-- back = lado das próprias tropas (-1 à esquerda, 1 à direita)
local function trench(m: Instance, x: number, z0: number, z1: number, back: number)
	local step = 1.0
	local n = math.floor((z1 - z0) / step)
	local cols = { "#e6cc94", "#cfae74", "#dcc088", "#c4a268" }
	part(m, V(1.5, 0.06, z1 - z0 + 1), CFrame.new(x + back * 1.5, 0.02, (z0 + z1) / 2), "#6a4428", M.Ground).CastShadow = false
	for row = 0, 1 do
		for i = 0, n - row - 1 do
			local z = z0 + step / 2 + i * step + row * step / 2
			local p = part(m, V(0.8, 0.9, 0.9), CFrame.new(x + math.sin(i * 1.7) * 0.1 + row * back * 0.12, 0.42 + row * 0.66, z) * CFrame.Angles(0, math.pi / 2 + math.sin(i * 2.3 + row) * 0.22, math.sin(i * 3.1) * 0.08),
				cols[(i + row * 2) % 4 + 1], M.Fabric, CYL)
			p.CastShadow = row == 0
		end
	end
	-- tábuas e estacas do escoramento
	for _, y in { 0.45, 1.05 } do
		part(m, V(0.14, 0.4, z1 - z0), CFrame.new(x + back * 0.62, y, (z0 + z1) / 2), "#9a6a3a", M.WoodPlanks).CastShadow = false
	end
	local np = math.floor((z1 - z0) / 3.6)
	for i = 0, np do
		local z = z0 + (z1 - z0) * i / np
		part(m, V(0.26, 1.8, 0.26), CFrame.new(x + back * 0.76, 0.9, z), "#7a5232", M.Wood).CastShadow = false
	end
end

-- ninho de metralhadora: meia-lua de sacos de areia e a arma no tripé, apontada para o inimigo (dir)
local function mgNest(m: Instance, x: number, z: number, dir: number)
	for i = 0, 5 do
		local a = (i / 5 - 0.5) * 2.6
		local px, pz = x + math.cos(a) * 1.6 * dir, z + math.sin(a) * 1.6
		local th = math.atan2(-math.cos(a), -math.sin(a) * dir)
		part(m, V(1.0, 0.78, 0.78), CFrame.new(px, 0.38, pz) * CFrame.Angles(0, th, 0), i % 2 == 0 and "#dcc088" or "#cdb07a", M.Fabric, CYL).CastShadow = false
	end
	local g = CFrame.new(x + 0.3 * dir, 1.1, z) * CFrame.Angles(0, dir == 1 and 0 or math.pi, 0)
	for _, a in { 0, 2.1, 4.2 } do
		part(m, V(0.1, 1.1, 0.1), g * CFrame.Angles(0, a, 0) * CFrame.new(-0.28, -0.5, 0) * CFrame.Angles(0, 0, -0.5), "#3a3a36", M.Metal).CastShadow = false
	end
	part(m, V(0.9, 0.36, 0.34), g * CFrame.new(0, 0.12, 0), "#3e4244", M.Metal).CastShadow = false
	part(m, V(1.3, 0.16, 0.16), g * CFrame.new(1.0, 0.16, 0), "#2a2d30", M.Metal, CYL).CastShadow = false
	part(m, V(0.5, 0.36, 0.3), g * CFrame.new(-0.1, -0.85, 0.55), "#5f6b3a", M.Metal).CastShadow = false -- caixa de munição
end

-- arame farpado em estacas cruzadas, com fios retos e em zigue-zague
local function barbed(m: Instance, x0: number, x1: number, z: number)
	local n = math.max(2, math.floor(math.abs(x1 - x0) / 2.2) + 1)
	local prev: number? = nil
	for i = 0, n - 1 do
		local x = x0 + (x1 - x0) * i / (n - 1)
		for _, a in { 0.5, -0.5 } do
			part(m, V(0.16, 1.7, 0.16), CFrame.new(x, 0.75, z) * CFrame.Angles(0, 0, a), "#6b4a2a", M.Wood).CastShadow = false
		end
		if prev then
			local lo, hi = 0.35, 1.15
			if i % 2 == 0 then
				lo, hi = hi, lo
			end
			link(m, V(prev, lo, z), V(x, hi, z), 0.07, "#c2c2b6", M.Metal)
		end
		prev = x
	end
	for _, y in { 0.55, 1.05 } do
		part(m, V(math.abs(x1 - x0), 0.07, 0.07), CFrame.new((x0 + x1) / 2, y, z), "#c2c2b6", M.Metal).CastShadow = false
	end
end

-- árvore partida pela guerra: tronco escuro com o topo lascado e um galho quebrado
local function brokenTree(m: Instance, x: number, z: number, h: number, rot: number)
	part(m, V(h, 0.8, 0.8), CFrame.new(x, h / 2, z) * UP, "#4b3727", M.Wood, CYL)
	part(m, V(0.4, 1.4, 1.4), CFrame.new(x, 0.2, z) * UP, "#3f2e21", M.Wood, CYL).CastShadow = false
	for i = 0, 2 do
		local a = rot + i * 2.1
		part(m, V(0.3, 0.6 + i * 0.25, 0.34), CFrame.new(x + math.cos(a) * 0.2, h + 0.2 + i * 0.1, z + math.sin(a) * 0.2) * CFrame.Angles(0, a, 0.22), "#6b4a2e", M.Wood).CastShadow = false
	end
	local b0 = V(x, h * 0.62, z)
	link(m, b0, b0 + V(math.cos(rot) * 1.4, 1.0, math.sin(rot) * 1.4), 0.24, "#4b3727", M.Wood)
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

-- cratera: borda de terra revirada mais clara, fundo escuro e torrões em volta; algumas ainda soltam fumaça
local function crater(m: Instance, x: number, z: number, d: number, smoky: boolean?)
	disc(m, d * 1.15, 0.2, x, -0.05, z, "#d4a46c", M.Ground)
	disc(m, d * 0.8, 0.24, x, -0.05, z, "#7a4d2a", M.Ground)
	disc(m, d * 0.45, 0.26, x, -0.05, z, "#4a2e1a", M.Ground)
	for i = 0, 4 do
		local a = i * 1.3 + x
		ball(m, 0.45 + (i % 2) * 0.25, x + math.cos(a) * d * 0.58, 0.16, z + math.sin(a) * d * 0.58, i % 2 == 0 and "#b07a46" or "#9a6a3c").CastShadow = false
	end
	if smoky then
		smoke(m, x, z, 6, 3, 0.9)
	end
end

-- ouriço antitanque: três barras cruzadas
local function hedgehog(m: Instance, x: number, z: number, rot: number)
	local c = CFrame.new(x, 0.75, z) * CFrame.Angles(0, rot, 0)
	for i, a in { CFrame.Angles(0.6, 0, 0.6), CFrame.Angles(-0.6, 0, 0.6), CFrame.Angles(0, 0, -0.9) } do
		part(m, V(2.2, 0.28, 0.28), c * a, i == 3 and "#6a5a4e" or "#4d4f52", M.Metal).CastShadow = false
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

-- estandarte em mastro com travessa: pano na cor do time, remate dourado e emblema (de frente para a câmera)
local function standard(m: Instance, x: number, z: number, h: number, col: string)
	part(m, V(0.3, h, 0.3), CFrame.new(x, h / 2, z), "#5a3d24", M.Wood).CastShadow = false
	ball(m, 0.55, x, h + 0.2, z, GOLD, M.Metal).CastShadow = false
	B.banner(m, O * CFrame.new(x, h - 0.3, z + 0.1), 2.2, 3.0, col, GOLD)
end

-- moinho ao fundo com pás girando
local function windmill(m: Instance, x: number, z: number, s: number)
	local y0 = 0
	part(m, V(7 * s, 3.2 * s, 3.2 * s), CFrame.new(x, y0 + 3.5 * s, z) * UP, "#f1e5c8", M.SmoothPlastic, CYL)
	part(m, V(2.5 * s, 2.7 * s, 2.7 * s), CFrame.new(x, y0 + 8.2 * s, z) * UP, "#e6d6b0", M.SmoothPlastic, CYL)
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
			return base + V(math.sin(t * 0.05 + ph) * 12, 0, 0)
		end)
	end
end

local function scenery(m: Instance)
	-- chão: grama viva, manchas claras e escuras e morros baixos (bolas enormes quase enterradas) para dar relevo
	part(m, V(300, 1, 220), CFrame.new(0, -0.5, -60), "#6fb547", M.Grass)
	for _, g in { { -18, 6, 16, "#82c556" }, { 20, -4, 18, "#82c556" }, { -34, -16, 20, "#64aa42" }, { 36, 12, 16, "#7fc254" }, { 0, -30, 26, "#82c556" }, { -8, 16, 12, "#8fcf5e" }, { 14, 18, 10, "#8fcf5e" }, { -26, 22, 14, "#62a740" }, { 30, -30, 22, "#62a740" }, { -44, 2, 18, "#78bd4f" } } do
		disc(m, g[3], 0.1, g[1], -0.07, g[2], g[4], M.Grass)
	end
	for _, h in { { -46, -4, 50, 2.4, "#79bd50" }, { 47, -2, 50, 2.6, "#69ad46" }, { -24, -38, 60, 2.6, "#64a843" }, { 26, -40, 60, 2.8, "#78bb52" } } do
		part(m, V(h[3], h[3], h[3]), CFrame.new(h[1], h[4] - h[3] / 2, h[2]), h[5], M.Grass, BALL).CastShadow = false
	end
	-- terra de ninguém: faixa de terra com borda ondulada, lama mais escura no meio, poças e marcas de lagarta
	part(m, V(11, 1, 120), CFrame.new(0, -0.47, -40), "#c48c54", M.Ground)
	for i = 0, 11 do
		local z = 18 - i * 8.5
		for _, sx in { -1, 1 } do
			disc(m, 4 + (i * 7 + (sx > 0 and 3 or 0)) % 4 * 0.8, 0.1, sx * (5.4 + math.sin(i * 1.3 + sx) * 0.6), -0.05, z + sx * 2, "#c48c54", M.Ground)
		end
	end
	part(m, V(4.6, 1, 104), CFrame.new(0.3, -0.45, -38), "#a9743f", M.Ground).CastShadow = false
	for _, w in { { -1.2, 10, 2.6 }, { 1.4, -8, 3.2 }, { -0.6, -19, 2.2 } } do
		disc(m, w[3], 0.06, w[1], 0.02, w[2], "#86c4e4", M.SmoothPlastic)
		disc(m, w[3] * 0.4, 0.07, w[1] - w[3] * 0.15, 0.02, w[2] - w[3] * 0.12, "#d6f0ff", M.SmoothPlastic)
	end
	for _, tr in { { -2.4, 2, 0.18 }, { 2.2, -26, -0.12 } } do
		for _, dz in { -0.85, 0.85 } do
			part(m, V(0.55, 0.06, 16), CFrame.new(tr[1], 0.03, tr[2]) * CFrame.Angles(0, tr[3], 0) * CFrame.new(dz, 0, 0), "#8a5a32", M.Ground).CastShadow = false
		end
	end
	for _, c in { { -1.8, 5, 3.6, false }, { 2.4, -4, 4.2, false }, { -2.0, -12, 3.2, false }, { 1.6, 14, 3.0, false }, { 0.5, -22, 4.0, true }, { -14, 14, 2.6, false }, { 15, -14, 2.8, false } } do
		crater(m, c[1], c[2], c[3], c[4])
	end
	hedgehog(m, 2.6, 7.5, 0.3)
	hedgehog(m, -2.8, -6.5, 1.1)
	hedgehog(m, 3.0, -15, 0.7)
	barbed(m, -4.6, -0.6, 11)
	barbed(m, 0.8, 4.6, -9)
	barbed(m, -4.2, 2.8, -28)
	-- árvores partidas pela guerra perto da terra de ninguém
	brokenTree(m, -7.6, -13, 3.2, 0.6)
	brokenTree(m, 8.2, -19, 4.0, 2.4)
	brokenTree(m, -6.5, -31, 3.6, 1.2)
	brokenTree(m, 7, -40, 3.0, 4.0)
	-- trincheiras diante de cada exército e ninhos de metralhadora na frente
	for _, sx in { -1, 1 } do
		trench(m, sx * 10.3, -9.5, 9.5, sx)
		mgNest(m, sx * 8.8, 11.2, -sx)
	end
	-- cercas atrás das tropas e no canto da frente
	fence(m, -30, -15, -12.5)
	fence(m, 15, 30, -12.5)
	fence(m, -31, -22, 12)
	fence(m, 22, 31, 13)
	-- barracas e estandartes dos dois lados
	tent(m, -28, -16.5, TEAMS[1].flag, 0.15)
	tent(m, 28, -16.5, TEAMS[2].flag, -0.15 + math.pi)
	standard(m, -22.5, -11.6, 7, TEAMS[1].flag)
	standard(m, 22.5, -11.6, 7, TEAMS[2].flag)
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
			part(m, V(1.2, 0.85, 0.85), CFrame.new(cx + sx * (1.5 + k * 0.95), 0.6, cz + 0.6) * UP, k == 0 and "#3f7a4a" or "#c0453a", M.Metal, CYL).CastShadow = false
		end
	end
	-- florzinhas na grama da frente
	local fc = { "#ffe14d", "#ffffff", "#ff8fb8", "#ffb347" }
	for i = 0, 13 do
		local x = -30 + (i * 37) % 60
		if math.abs(x) > 12 then
			ball(m, 0.42, x, 0.15, 10 + (i * 13) % 9, fc[i % 4 + 1]).CastShadow = false
		end
	end
	-- colinas, serra azulada atrás de uma neblina leve, moinho, nuvens e fumaça ao longe
	for i, h in { { -80, -95, 38 }, { -38, -110, 46 }, { 10, -100, 34 }, { 52, -108, 48 }, { 95, -96, 36 }, { -120, -80, 40 }, { 130, -84, 40 } } do
		part(m, V(h[3] * 2, h[3] * 2, h[3] * 2), CFrame.new(h[1], -h[3] * 0.62, h[2]), i % 2 == 0 and "#5ea444" or "#78bb52", M.Grass, BALL).CastShadow = false
	end
	for i, h in { { -150, -190, 70 }, { -60, -205, 80 }, { 35, -195, 72 }, { 125, -200, 80 }, { 215, -175, 62 }, { -235, -175, 62 } } do
		part(m, V(h[3] * 2, h[3] * 2, h[3] * 2), CFrame.new(h[1], -h[3] * 0.6, h[2]), i % 2 == 0 and "#8db9a2" or "#9cc4b0", M.SmoothPlastic, BALL).CastShadow = false
	end
	-- neblina: placas claras de luz própria (no ViewportFrame não há Atmosphere), mais densa lá no fundo
	for _, hz in { { -140, 36, 0.5 }, { -88, 30, 0.84 } } do
		local haze = part(m, V(600, hz[2], 0.2), CFrame.new(0, hz[2] / 2 - 2, hz[1]), "#e4f2ff", M.Neon)
		haze.Transparency = hz[3]
		haze.CastShadow = false
	end
	windmill(m, 16, -48, 1.0)
	for _, c in { { -60, 34, -130, 1.3 }, { 10, 40, -150, 1.6 }, { 70, 30, -125, 1.2 }, { -20, 26, -110, 0.9 } } do
		cloud(m, c[1], c[2], c[3], c[4])
	end
	smoke(m, -34, -52, 22, 5, 2.6)
	smoke(m, 40, -62, 26, 5, 2.6)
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

	type Side = { hero: Model?, base: CFrame, units: { Squad }, alive: number, dir: number, st: SideState, hx: number, hz: number, planeAt: number }
	local sides: { Side } = {}
	local ids = { opts.me, opts.foe }
	local UNITS = Battlefield.UNITS
	for si = 1, 2 do
		local id = ids[si]
		local dir = si == 1 and 1 or -1
		local T = TEAMS[si]
		local st: SideState = { cheer = false, down = false }
		local hx, hz = -7.4 * dir, 2.4
		local sd: Side = { hero = nil, base = CFrame.new(), units = {}, alive = UNITS, dir = dir, st = st, hx = hx, hz = hz, planeAt = -10 }
		-- comandante na frente, virado para o inimigo e um pouco para a câmera, sobre um tablado na cor do time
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
				return ringPivot * CFrame.Angles(0, t * 0.9 * dir, 0) * off + V(0, math.sin(t * 2 + i) * 0.12, 0)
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
		-- bandeiras grandes do time tremulando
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
		local face = dir == 1 and -0.45 or math.pi + 0.45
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
				return infantry(m, cf, T, tier, st, sq, u == nT + 2)
			end)
			sq.muzzle = ok and mz or cf.Position + V(0, 1.5, 0)
			m.WorldPivot = cf
			table.insert(sd.units, sq)
		end
		sd.alive = #sd.units
		sides[si] = sd
	end
	O = CFrame.new()

	-- ===================== efeitos =====================
	-- peça que cresce e some (tween) e depois é apagada
	local function fx(size: Vector3, cf: CFrame, color: string, mat: Enum.Material, shape: Enum.PartType?, t: number, goal: { [string]: any }, t0: number?, style: Enum.EasingStyle?): Part
		local p = B.part(root, size, cf, color, mat, shape)
		p.CastShadow = false
		p.Transparency = t0 or 0
		TweenService:Create(p, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
		task.delay(t + 0.05, function()
			p:Destroy()
		end)
		return p
	end
	local function flash(pos: Vector3, color: string, size: number, t: number)
		fx(V(0.4, 0.4, 0.4), CFrame.new(pos), color, M.Neon, BALL, t, { Size = V(size, size, size), Transparency = 1 })
	end
	-- nuvem de fumaça que sobe, cresce e some
	local function puff(pos: Vector3, size: number)
		for i = 0, 1 do
			local p0 = pos + V((math.random() - 0.5) * size * 0.3, i * size * 0.15, (math.random() - 0.5) * size * 0.3)
			fx(V(size * 0.45, size * 0.45, size * 0.45), CFrame.new(p0), i == 0 and "#d9d4cc" or "#bdb7ae", M.SmoothPlastic, BALL, 1.1 + i * 0.3,
				{ Size = V(size, size, size) * (1 - i * 0.2), Transparency = 1, CFrame = CFrame.new(p0 + V(size * 0.15, 2.5 + i, 0)) }, 0.25)
		end
	end
	-- poeira baixa levantada pelos pés e pelas lagartas
	local function dust(pos: Vector3, size: number)
		for i = 0, 1 do
			local a = math.random() * 6.283
			local p0 = V(pos.X + math.cos(a) * size * 0.25, origin.Y + 0.4, pos.Z + math.sin(a) * size * 0.25)
			fx(V(size * 0.4, size * 0.4, size * 0.4), CFrame.new(p0), i == 0 and "#e0c79a" or "#cdb084", M.SmoothPlastic, BALL, 0.8,
				{ Size = V(size, size, size) * 0.9, Transparency = 1, CFrame = CFrame.new(p0 + V(math.cos(a) * size * 0.4, 0.6, math.sin(a) * size * 0.4)) }, 0.3)
		end
	end
	-- clarão no cano: bola quente e um raio em cruz apontado para o tiro
	local function muzzle(pos: Vector3, dir: Vector3, s: number, skill: boolean)
		local col = skill and "#ffd76a" or "#fff1b0"
		flash(pos, col, 1.6 * s, 0.16)
		local cf = CFrame.lookAt(pos + dir * 0.5 * s, pos + dir * 2)
		fx(V(0.35 * s, 0.35 * s, 1.8 * s), cf, "#ffb347", M.Neon, nil, 0.14, { Size = V(0.1, 0.1, 2.6 * s), Transparency = 1 })
		fx(V(1.4 * s, 0.25 * s, 0.25 * s), cf, col, M.Neon, nil, 0.12, { Size = V(2 * s, 0.05, 0.05), Transparency = 1 })
	end
	-- faíscas curtas (impacto de bala)
	local function sparks(pos: Vector3)
		flash(pos, "#ffe08a", 1.4, 0.18)
		for _ = 1, 3 do
			local d = V(math.random() - 0.5, math.random() * 0.8 + 0.3, math.random() - 0.5).Unit
			fx(V(0.08, 0.08, 0.6), CFrame.lookAt(pos, pos + d), "#ffd24a", M.Neon, nil, 0.25, { CFrame = CFrame.lookAt(pos + d * 1.4, pos + d * 3), Transparency = 1 })
		end
	end
	-- explosão: clarão, bola de fogo, onda no chão, torrões voando e fumaça escura subindo
	local function explosion(pos: Vector3, s: number)
		flash(pos, "#fff3b0", 3 * s, 0.22)
		fx(V(s, s, s), CFrame.new(pos), "#ff8a2a", M.Neon, BALL, 0.45, { Size = V(4, 4, 4) * s, Transparency = 1 })
		local g = V(pos.X, origin.Y + 0.15, pos.Z)
		fx(V(0.1, 1, 1), CFrame.new(g) * UP, "#ffd27a", M.Neon, CYL, 0.4, { Size = V(0.05, 7 * s, 7 * s), Transparency = 1 })
		for i = 0, 1 do
			fx(V(1.6, 1.6, 1.6) * s, CFrame.new(pos + V(0, 0.4, 0)), i == 0 and "#5d5650" or "#8a837b", M.SmoothPlastic, BALL, 1.3 + i * 0.3,
				{ Size = V(4.6, 4.6, 4.6) * s * (1 - i * 0.15), Transparency = 1, CFrame = CFrame.new(pos + V((i - 0.5) * s, 3.2 * s + i, 0)) }, 0.2)
		end
		for i = 1, 4 do
			local a = i * 1.57 + math.random()
			local top = pos + V(math.cos(a) * 1.4 * s, 2.2 * s, math.sin(a) * 1.4 * s)
			local land = V(pos.X + math.cos(a) * 2.8 * s, origin.Y + 0.15, pos.Z + math.sin(a) * 2.8 * s)
			local chunk = B.part(root, V(0.36, 0.3, 0.32) * s, CFrame.new(pos), i % 2 == 0 and "#7a4d2a" or "#9a9a90", M.SmoothPlastic)
			chunk.CastShadow = false
			local up = TweenService:Create(chunk, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(top) * CFrame.Angles(a, a, 0) })
			up.Completed:Connect(function()
				if chunk.Parent then
					TweenService:Create(chunk, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(land) * CFrame.Angles(a * 2, a, 0), Transparency = 0.6 }):Play()
				end
			end)
			up:Play()
			task.delay(0.7, function()
				chunk:Destroy()
			end)
		end
	end
	-- marca queimada que fica no chão onde um grupo caiu (blindados ainda soltam um fio de fumaça)
	local function scorch(pos: Vector3, d: number, smoky: boolean)
		local p = B.part(root, V(0.08, d, d), CFrame.new(pos.X, origin.Y + 0.08, pos.Z) * UP, "#3b2a1e", M.Ground, CYL)
		p.CastShadow = false
		p.Transparency = 0.05
		TweenService:Create(p, TweenInfo.new(2.5), { Transparency = 0.35 }):Play()
		if smoky then
			local base = CFrame.new(pos.X, origin.Y + 0.8, pos.Z)
			local ph = math.random() * 3
			for k = 0, 1 do
				local s = B.part(root, V(1.3, 1.3, 1.3) + V(0.6, 0.6, 0.6) * k, base, k == 0 and "#6e6862" or "#9d978f", M.SmoothPlastic, BALL)
				s.CastShadow = false
				s.Transparency = 0.35 + k * 0.15
				Anim.add(s, function(t)
					local f = (t * 0.3 + k * 0.5 + ph) % 1
					return base + V(f * 0.8, f * 5, 0)
				end)
			end
		end
	end
	-- avião do time cruzando o céu na habilidade (apoio aéreo)
	local function flyover(sd: Side, color: string)
		local now = os.clock()
		if now - sd.planeAt < 3 then
			return
		end
		sd.planeAt = now
		local ok, pl = pcall(B.plane, root, color)
		if ok and pl then
			local d = sd.dir
			local z0 = origin.Z - 8 + math.random() * 6
			Anim.once(pl, { V(origin.X - 75 * d, 0, z0), V(origin.X + 75 * d, 0, z0 - 6) }, 60, origin.Y + 16)
		end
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
				local heavy = sq.kind ~= "inf"
				explosion(pos + V(0, 0.9, 0), heavy and 1.15 or 0.8)
				scorch(pos, heavy and 4.2 or 3.2, heavy)
				sq.m:Destroy()
			end
		end
		sd.alive = math.min(sd.alive, n)
	end
	function F.hit(si: number)
		local sd = sides[si]
		local p = randomPos(sd)
		explosion(p + V(math.random() - 0.5, 1.0, math.random() - 0.5), 0.7)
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
				local heavy = sq ~= nil and sq.kind ~= "inf"
				if sq then
					sq.shot = now -- canhões e tanques recuam, a infantaria avança um passo
					dust(sq.m.WorldPivot.Position + V(heavy and -1.5 * sd.dir or 0.6 * sd.dir, 0, 0), heavy and 2.6 or 1.8)
				end
				muzzle(from, V(sd.dir, 0.15, 0).Unit, heavy and 1.3 or 0.8, skill)
				if heavy then
					puff(from, 2.2)
				end
				-- traçante em arco até um alvo do outro lado (obus laranja dos pesados explode no alvo)
				local to = randomPos(foe) + V(math.random() - 0.5, 1, math.random() - 0.5)
				local tr = B.part(root, heavy and V(0.36, 0.36, 2.2) or V(0.2, 0.2, 1.8), CFrame.lookAt(from, to), skill and "#ffd76a" or (heavy and "#ffa24a" or "#ffe7a0"), M.Neon)
				tr.CastShadow = false
				local mid = (from + to) / 2 + V(0, 2 + (from - to).Magnitude * (heavy and 0.12 or 0.06), 0)
				local dur = (heavy and 0.34 or 0.22) + k * 0.03
				TweenService:Create(tr, TweenInfo.new(dur / 2, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(mid, to) }):Play()
				task.delay(dur / 2, function()
					if tr.Parent then
						TweenService:Create(tr, TweenInfo.new(dur / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.lookAt(to, to + (to - mid)) }):Play()
					end
				end)
				task.delay(dur + 0.02, function()
					if tr.Parent then
						tr:Destroy()
						if heavy or skill then
							explosion(to, heavy and 0.6 or 0.45)
						else
							sparks(to)
						end
					end
				end)
			end
			nudge(sd, 0.7, 0.15) -- e avança um passo no ataque
			if skill then
				flash(sd.base.Position + V(0, 3, 0), "#ffd76a", 9, 0.6)
				flyover(sd, TEAMS[si].metal)
			end
		end
	end
	function F.finish(win: boolean)
		local w = sides[win and 1 or 2]
		local loser = sides[win and 2 or 1]
		if loser.hero then
			-- o derrotado cai para trás
			loser.hero:PivotTo(loser.base * CFrame.new(0, 0.6, 1.5) * CFrame.Angles(-1.35, 0, 0))
		end
		w.st.cheer = true -- as tropas do vencedor comemoram pulando com a arma no alto
		loser.st.down = true -- e as do perdedor murcham
		local T = TEAMS[win and 1 or 2]
		-- bandeira da vitória: mastro alto sobe do chão ao lado do comandante e o pano tremula no alto
		local px, pz = origin.X + w.hx - 3.4 * w.dir, origin.Z + w.hz - 3.0
		local H = 11
		local function rise(p: BasePart, final: CFrame, after: (() -> ())?)
			p.CFrame = final - V(0, H, 0)
			local tw = TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = final })
			if after then
				tw.Completed:Connect(after)
			end
			tw:Play()
		end
		local y0 = origin.Y
		rise(B.part(root, V(0.32, H, 0.32), CFrame.new(), "#efe6cf", M.Metal), CFrame.new(px, y0 + H / 2, pz))
		local knob = B.part(root, V(0.7, 0.7, 0.7), CFrame.new(), GOLD, M.Metal, BALL)
		knob.CastShadow = false
		rise(knob, CFrame.new(px, y0 + H + 0.25, pz))
		local pv = CFrame.new(px, y0 + H - 1.4, pz) * CFrame.Angles(0, w.dir == 1 and 0 or math.pi, 0)
		local ph = math.random() * 6
		for _, c in { { V(3.6, 2.4, 0.14), T.flag, 0 }, { V(3.62, 0.3, 0.16), GOLD, 0.7 }, { V(0.22, 1.1, 1.1), GOLD, 0 } } do
			local cl = B.part(root, c[1], CFrame.new(), c[2], M.Fabric, c[1].X < 1 and CYL or nil)
			cl.CastShadow = false
			local final = pv * CFrame.new(1.9, c[3], 0) * (if c[1].X < 1 then SIDEWAYS else CFrame.new())
			rise(cl, final, function()
				if cl.Parent then
					Anim.sway(cl, pv, 0.22, 3.2, ph)
				end
			end)
		end
		-- clarão dourado, anel no chão e confete nas cores do time caindo sem parar
		flash(w.base.Position + V(0, 4, 0), "#ffd76a", 12, 0.9)
		fx(V(0.1, 2, 2), CFrame.new(w.base.Position.X, y0 + 0.4, w.base.Position.Z) * UP, "#ffd76a", M.Neon, CYL, 0.8, { Size = V(0.05, 22, 22), Transparency = 1 })
		local cols = { T.flag, GOLD, "#ffffff", T.ring }
		for i = 1, 34 do
			local cp = B.part(root, V(0.5, 0.07, 0.36), CFrame.new(), cols[i % 4 + 1], M.SmoothPlastic)
			cp.CastShadow = false
			local cx = origin.X + w.dir * -(4 + math.random() * 20)
			local cz = origin.Z - 8 + math.random() * 16
			local sp, cph = 0.09 + math.random() * 0.06, math.random()
			Anim.add(cp, function(t)
				local f = (t * sp + cph) % 1
				return CFrame.new(cx + math.sin(t * 2 + i) * 0.8, y0 + 13 - f * 13, cz + math.cos(t * 1.7 + i) * 0.5) * CFrame.Angles(t * 3 + i, t * 2, i)
			end)
		end
		for i = 1, 5 do
			task.delay(i * 0.12, function()
				if root.Parent then
					flash(w.base.Position + V(math.random() * 6 - 3, 5 + math.random() * 3, math.random() * 4 - 2), i % 2 == 0 and "#ffffff" or "#ffd76a", 2, 0.5)
				end
			end)
		end
		-- o perdedor ergue uma bandeirinha branca no meio das tropas que restaram
		local sq = loser.alive > 0 and loser.units[1] or nil
		if sq then
			local p = sq.m.WorldPivot.Position + V(-0.6 * loser.dir, 0, -1.2)
			rise(B.part(root, V(0.12, 4, 0.12), CFrame.new(), "#7a5232", M.Wood), CFrame.new(p.X, y0 + 2, p.Z))
			local wv = CFrame.new(p.X, y0 + 3.9, p.Z)
			local wf = B.part(root, V(1.2, 0.8, 0.06), CFrame.new(), "#ffffff", M.Fabric)
			wf.CastShadow = false
			rise(wf, wv * CFrame.new(0.62 * loser.dir, 0, 0), function()
				if wf.Parent then
					Anim.sway(wf, wv, 0.3, 3)
				end
			end)
		end
	end
	return F
end

return Battlefield
