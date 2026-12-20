-- 7x Kingdom — peças de castelo por código (QG da cidade, muralha e Fortes/Capital do mapa), no mesmo estilo
-- dos modelos do Blender: pedra em blocos com variação de tom, torres redondas com telhado cônico, ameias,
-- frisos dourados, estandartes, janelas que acendem de noite, portão em arco e tochas tremulando.
-- Poucas peças: cone = pirâmide de 6 ou 8 lados feita de cunhas finas; blocos salientes só nas faces que aparecem.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local C = {}
local M = Enum.Material

-- paleta (igual à dos modelos do Blender)
C.STONE = "#dcc8a0"
C.STONE_DK = "#a98f6c"
C.STONE_LT = "#f1e5c8"
C.ROOF = "#2f62b8"
C.GOLD = "#f0c04a"
C.WOOD = "#6e4526"
C.GLASS = "#33415a"
C.FLAME = "#ffb347"

local V3 = Vector3.new

-- triângulo retângulo fino (ângulo reto em a): uma cunha deitada no plano a-b-c, empurrada para dentro
-- (lado oposto a "out") pela metade da espessura
local function rightTri(m: Instance, a: Vector3, b: Vector3, c: Vector3, out: Vector3, col: Color3 | string, mat: Enum.Material, t: number)
	local ab, ac = b - a, c - a
	local lz, ly = ab.Magnitude, ac.Magnitude
	if lz < 0.01 or ly < 0.01 then
		return
	end
	local Z = -ab.Unit -- de b para a
	local Y = ac.Unit
	local X = Y:Cross(Z)
	local sg = X:Dot(out) < 0 and -1 or 1
	local pos = a + Y * (ly / 2) + ab / 2 - X * (sg * t / 2)
	local p = B.wedge(m, V3(t, ly, lz), CFrame.new(pos.X, pos.Y, pos.Z, X.X, Y.X, Z.X, X.Y, Y.Y, Z.Y, X.Z, Y.Z, Z.Z), col, mat)
	p.CastShadow = false
end

-- cone de telhado (pirâmide de n lados) com base de raio r em (x, y, z) e altura h. Devolve o topo.
function C.cone(m: Instance, r: number, h: number, x: number, y: number, z: number, col: string, n: number?, mat: Enum.Material?, rot: number?): number
	local k = n or 8
	local mt = mat or M.Slate
	local a0 = rot or (math.pi / k)
	local apex = V3(x, y + h, z)
	for i = 0, k - 1 do
		local t0 = a0 + i / k * math.pi * 2
		local t1 = a0 + (i + 1) / k * math.pi * 2
		local c0 = V3(x + math.cos(t0) * r, y, z + math.sin(t0) * r)
		local c1 = V3(x + math.cos(t1) * r, y, z + math.sin(t1) * r)
		local mid = (c0 + c1) / 2
		local out = (mid - V3(x, y, z)).Unit * h + V3(0, r * 0.5, 0)
		rightTri(m, mid, c0, apex, out, col, mt, 0.3)
		rightTri(m, mid, c1, apex, out, col, mt, 0.3)
	end
	return y + h
end

-- remate dourado: bola e agulha na ponta de um telhado
function C.finial(m: Instance, x: number, y: number, z: number, s: number?)
	local k = s or 1
	B.ball(m, 0.7 * k, x, y + 0.15 * k, z, C.GOLD, M.Metal).CastShadow = false
	B.cyl(m, 0.22 * k, 1.1 * k, x, y + 0.4 * k, z, C.GOLD, M.Metal).CastShadow = false
end

-- telhado cônico completo: anel dourado de beiral, cone e remate. Devolve o topo.
function C.roofCone(m: Instance, r: number, h: number, x: number, y: number, z: number, col: string?, n: number?): number
	local ring = B.cyl(m, r * 2 + 0.3, 0.3, x, y - 0.15, z, C.GOLD, M.Metal)
	ring.CastShadow = false
	local top = C.cone(m, r + 0.35, h, x, y, z, col or C.ROOF, n)
	C.finial(m, x, top - 0.2, z)
	return top + 1.2
end

-- janela em arco com moldura clara, voltada para "face" (cf na parede, +Z para fora); acende de noite
function C.window(m: Instance, cf: CFrame, w: number, h: number)
	local f = B.part(m, V3(w + 0.4, h + 0.3, 0.14), cf, C.STONE_LT, M.SmoothPlastic)
	f.CastShadow = false
	local g = B.part(m, V3(w, h, 0.2), cf * CFrame.new(0, 0, 0.04), C.GLASS, M.Glass)
	g.CastShadow = false
	local arc = B.part(m, V3(0.2, w, w), cf * CFrame.new(0, h / 2, 0.04) * CFrame.Angles(0, math.pi / 2, 0), C.GLASS, M.Glass, Enum.PartType.Cylinder)
	arc.CastShadow = false
	B.lit(g)
	B.lit(arc)
end

-- tocha: haste, braseiro dourado e chama que tremula (sobe e desce rápido)
function C.torch(m: Instance, x: number, y: number, z: number, h: number?)
	local hh = h or 1.6
	B.cyl(m, 0.22, hh, x, y, z, "#3a3430", M.Metal).CastShadow = false
	B.cyl(m, 0.55, 0.35, x, y + hh, z, C.GOLD, M.Metal).CastShadow = false
	local f = B.part(m, V3(0.55, 0.8, 0.55), CFrame.new(x, y + hh + 0.65, z) * CFrame.Angles(0, math.rad(45), 0), C.FLAME, M.Neon)
	f.CastShadow = false
	local ly = B.lift
	Anim.add(f, function(t: number)
		local s = math.sin(t * 13 + x) * 0.08 + math.sin(t * 7.3 + z) * 0.05
		return CFrame.new(x, y + hh + 0.65 + s + ly, z) * CFrame.Angles(0, t * 2 + x, s)
	end)
	return f
end

-- blocos salientes numa face (variação de tom): cf no meio da face, +Z para fora; w × h é a área
function C.blocks(m: Instance, cf: CFrame, w: number, h: number, n: number, seed: number)
	-- sorteio determinístico (mesma parede, mesmos blocos)
	local st = (seed * 7919 + 13) % 2147483647
	local function r(): number
		st = (st * 48271) % 2147483647
		return st / 2147483647
	end
	for _ = 1, n do
		local bw = 1.6 + r() * 1.6
		local bh = 0.7 + r() * 0.35
		local ox = (r() - 0.5) * math.max(0, w - bw)
		local oy = (r() - 0.5) * math.max(0, h - bh)
		local p = B.part(m, V3(bw, bh, 0.16), cf * CFrame.new(ox, oy, 0.06), r() < 0.55 and C.STONE_DK or C.STONE_LT, M.Limestone)
		p.CastShadow = false
	end
end

-- corpo de pedra (caixa) com rodapé, friso dourado e cornija clara. Devolve o topo.
function C.body(m: Instance, sx: number, sy: number, sz: number, x: number, y: number, z: number, seed: number?, blocks: number?): number
	B.box(m, sx, sy, sz, x, y, z, C.STONE, M.Limestone)
	B.box(m, sx + 0.4, 0.8, sz + 0.4, x, y, z, C.STONE_DK, M.Cobblestone)
	local fr = B.box(m, sx + 0.12, 0.22, sz + 0.12, x, y + sy - 0.55, z, C.GOLD, M.Metal)
	fr.CastShadow = false
	B.box(m, sx + 0.6, 0.45, sz + 0.6, x, y + sy - 0.1, z, C.STONE_LT, M.Limestone)
	local nb = blocks or 0
	if nb > 0 then
		local s = seed or 1
		C.blocks(m, CFrame.new(x, y + 0.8 + (sy - 1.4) / 2, z + sz / 2), sx - 0.6, sy - 1.6, nb, s)
		C.blocks(m, CFrame.new(x + sx / 2, y + 0.8 + (sy - 1.4) / 2, z) * CFrame.Angles(0, math.pi / 2, 0), sz - 0.6, sy - 1.6, math.max(1, nb - 1), s + 7)
	end
	return y + sy + 0.35
end

-- ameias no topo de um retângulo, só nas faces que a câmera vê (+Z e +X) e um parapeito baixo atrás
function C.crenel(m: Instance, sx: number, sz: number, x: number, y: number, z: number, gap: number?)
	B.merlons(m, sx + 0.2, sz + 0.2, x, y, z, C.STONE, M.Limestone, gap or 1.9)
	local b = B.box(m, sx, 0.5, 0.5, x, y, z - sz / 2 + 0.25, C.STONE, M.Limestone)
	b.CastShadow = false
	local l = B.box(m, 0.5, 0.5, sz, x - sx / 2 + 0.25, y, z, C.STONE, M.Limestone)
	l.CastShadow = false
end

-- torre redonda: talude, corpo, fiadas, mata-cães, friso dourado, janelas acesas viradas para a câmera e
-- telhado cônico (ou ameias). opts: roof (cor ou nil), cone (altura), n (lados), wins, flag (altura do
-- mastro), nat (bandeira da nação), merlons. Devolve o topo.
type TowerOpts = { roof: string?, cone: number?, n: number?, wins: number?, flag: number?, flagCol: string?, nat: boolean?, merlons: boolean?, faceYaw: number?, lite: boolean?, rich: boolean?, pennant: string? }
function C.tower(m: Instance, x: number, z: number, y0: number, d: number, h: number, opts: TowerOpts?): number
	local o: TowerOpts = opts or {}
	-- versão leve (torrinhas e torres do fundo): só corpo, coroa e cone
	local lite = o.lite == true
	B.cyl(m, d, h, x, y0, z, C.STONE, M.Limestone)
	B.cyl(m, d + 0.9, 0.9, x, y0 + h, z, C.STONE_LT, M.Limestone)
	if not lite then
		B.cyl(m, d + 1.0, 1.4, x, y0, z, C.STONE_DK, M.Cobblestone)
		local f1 = B.cyl(m, d + 0.18, 0.35, x, y0 + h * 0.42, z, C.STONE_DK, M.Limestone)
		f1.CastShadow = false
		-- friso dourado no mata-cães
		local g = B.cyl(m, d + 0.95, 0.22, x, y0 + h + 0.12, z, C.GOLD, M.Metal)
		g.CastShadow = false
		if o.rich then
			-- caprichada: cinta escura sob a coroa, mata-cães em mísulas (só no lado da câmera) e seteiras
			local f2 = B.cyl(m, d + 0.16, 0.3, x, y0 + h - 1.0, z, C.STONE_DK, M.Limestone)
			f2.CastShadow = false
			local nc = d >= 4 and 7 or 5
			for i = 0, nc - 1 do
				local a = math.rad(-25) + i / (nc - 1) * math.rad(140)
				local r = d / 2 + 0.18
				local p = B.part(m, V3(0.42, 0.62, 0.42), CFrame.new(x + math.sin(a) * r, y0 + h - 0.35, z + math.cos(a) * r) * CFrame.Angles(0, a, 0), C.STONE_LT, M.Limestone)
				p.CastShadow = false
			end
			-- pedras salientes em tons diferentes no lado da câmera (textura de cantaria); poucas, que de
			-- longe só dão o tom (cada torre caprichada custava 6 peças nisso)
			local st = math.floor(x * 13 + z * 7) % 997
			for i = 1, (d >= 4 and 3 or 2) do
				st = (st * 48271 + 11) % 2147483647
				local a = math.rad(-20) + (st % 1000) / 1000 * math.rad(130)
				local fy = 0.12 + ((st // 1000) % 1000) / 1000 * 0.72
				local r = d / 2 + 0.02
				local p = B.part(m, V3(1.1, 0.55, 0.16), CFrame.new(x + math.sin(a) * r, y0 + 1.4 + (h - 2.6) * fy, z + math.cos(a) * r) * CFrame.Angles(0, a, 0), i % 2 == 0 and C.STONE_LT or C.STONE_DK, M.Limestone)
				p.CastShadow = false
			end
			for _, a in { math.rad(10), math.rad(80) } do
				local r = d / 2 - 0.02
				local sl = B.part(m, V3(0.22, math.min(1.3, h * 0.16), 0.12), CFrame.new(x + math.sin(a) * r, y0 + h * 0.46, z + math.cos(a) * r) * CFrame.Angles(0, a, 0), "#2a2420", M.SmoothPlastic)
				sl.CastShadow = false
			end
		end
	end
	-- janelas viradas para +X/+Z (a câmera)
	local yaw = o.faceYaw or math.rad(45)
	local nw = lite and 0 or (o.wins or 2)
	for i = 1, nw do
		local a = yaw + (i - (nw + 1) / 2) * 0.75
		local wy = y0 + h * (i % 2 == 1 and 0.62 or 0.3)
		local cf = CFrame.new(x + math.sin(a) * (d / 2 - 0.02), wy, z + math.cos(a) * (d / 2 - 0.02)) * CFrame.Angles(0, a, 0)
		C.window(m, cf, math.max(0.6, d * 0.12), math.max(1.0, d * 0.2))
	end
	local top = y0 + h + 0.9
	if o.merlons then
		local nc = math.max(6, math.floor(d * 0.8))
		for i = 0, nc - 1 do
			local a = i / nc * math.pi * 2
			local p = B.box(m, 1.2, 1.2, 1.2, x + math.cos(a) * (d / 2 + 0.1), top, z + math.sin(a) * (d / 2 + 0.1), C.STONE, M.Limestone, -a)
			p.CastShadow = false
		end
	end
	if o.roof then
		local ch = o.cone or d * 1.25
		if o.rich then
			top = C.richCone(m, d / 2 + (lite and 0.5 or 0.15), ch, x, top, z, o.roof, o.n or (d >= 6 and 8 or 6), lite, if o.flag then "" else o.pennant)
		elseif lite then
			top = C.cone(m, d / 2 + 0.5, ch, x, top, z, o.roof, o.n or 6)
			B.ball(m, 0.6, x, top, z, C.GOLD, M.Metal).CastShadow = false
		else
			top = C.roofCone(m, d / 2 + 0.15, ch, x, top, z, o.roof, o.n or (d >= 6 and 8 or 6))
		end
		if o.flag then
			if o.nat then
				B.natFlag(m, x, top - 0.3, z, o.flag, o.flagCol or C.ROOF)
			else
				B.flag(m, x, top - 0.3, z, o.flag, o.flagCol or C.ROOF)
			end
			top += o.flag
		end
	elseif o.flag then
		if o.nat then
			B.natFlag(m, x, top, z, o.flag, o.flagCol or C.ROOF)
		else
			B.flag(m, x, top, z, o.flag, o.flagCol or C.ROOF)
		end
	end
	return top
end

-- portão em arco na face +Z de uma parede (cf no pé do portão, na face): folha de madeira com ferragens
-- douradas, aduelas alternando tons e fecho dourado. w = vão, h = altura do ombro (o arco sobe w/2).
function C.gate(m: Instance, cf: CFrame, w: number, h: number, open: boolean?, voussoirs: number?)
	local depth = 0.3
	if open then
		local hole = B.part(m, V3(w, h, depth), cf * CFrame.new(0, h / 2, 0.02), "#2a2018", M.SmoothPlastic)
		hole.CastShadow = false
		local arc = B.part(m, V3(depth, w, w), cf * CFrame.new(0, h, 0.02) * CFrame.Angles(0, math.pi / 2, 0), "#2a2018", M.SmoothPlastic, Enum.PartType.Cylinder)
		arc.CastShadow = false
	else
		local leaf = B.part(m, V3(w, h, depth), cf * CFrame.new(0, h / 2, 0.02), C.WOOD, M.WoodPlanks)
		leaf.CastShadow = false
		local arc = B.part(m, V3(depth, w, w), cf * CFrame.new(0, h, 0.02) * CFrame.Angles(0, math.pi / 2, 0), C.WOOD, M.WoodPlanks, Enum.PartType.Cylinder)
		arc.CastShadow = false
		for _, fy in { 0.3, 0.72 } do
			local band = B.part(m, V3(w * 0.96, 0.2, 0.1), cf * CFrame.new(0, h * fy, 0.2), C.GOLD, M.Metal)
			band.CastShadow = false
		end
	end
	-- aduelas
	local k = voussoirs or 7
	local r = w / 2 + 0.35
	for i = 0, k - 1 do
		local th = (i + 0.5) / k * math.pi
		local col = i == (k - 1) / 2 and C.GOLD or (i % 2 == 0 and C.STONE_LT or C.STONE_DK)
		local p = B.part(m, V3(0.7, math.pi * r / k * 0.94, depth + 0.3), cf * CFrame.new(math.cos(th) * r, h + math.sin(th) * r, 0.06) * CFrame.Angles(0, 0, th), col, i == (k - 1) / 2 and M.Metal or M.Limestone)
		p.CastShadow = false
	end
	for _, s in { -1, 1 } do
		local j = B.part(m, V3(0.7, h, depth + 0.3), cf * CFrame.new(s * (w / 2 + 0.35), h / 2, 0.06), C.STONE_DK, M.Limestone)
		j.CastShadow = false
	end
end

-- guarda patrulhando num caminho (ida e volta), na altura y do pé
function C.patrol(m: Instance, a: Vector3, b: Vector3, y: number, uniform: string?, start: number?)
	-- soldado enxuto (visto de longe, em cima da muralha): poucas peças por guarda
	local s = B.trooper(m, CFrame.new(a.X, y, a.Z), uniform or "#3f5a8a")
	s.Name = "Guarda"
	B.part(s, V3(0.15, 2.2, 0.15), CFrame.new(a.X + 0.5, y + 1.6, a.Z) * CFrame.Angles(0, 0, 0.15), "#3a2a1e", M.Wood).CastShadow = false
	Anim.path(s, { a, b }, 2.2, y + B.lift, start)
	return s
end

-- ===================== peças caprichadas (QG e prédios no estilo novo) =====================
-- cor um pouco mais escura (ou mais clara com f negativo)
function C.shade(col: Color3 | string, f: number): Color3
	local c = if typeof(col) == "string" then Color3.fromHex(col) else col
	return if f >= 0 then c:Lerp(Color3.new(0, 0, 0), f) else c:Lerp(Color3.new(1, 1, 1), -f)
end

-- telhado cônico caprichado: beiral saliente mais escuro, anel dourado, cone em gomos de dois tons (como
-- fileiras de telhas), cinta dourada no meio e remate com agulha e flâmula balançando.
-- small = versão das torrinhas (sem cinta e sem flâmula). Devolve o topo do remate.
function C.richCone(m: Instance, r: number, h: number, x: number, y: number, z: number, col: string, n: number?, small: boolean?, pennant: string?): number
	local k = n or 8
	local c1 = Color3.fromHex(col)
	local c2 = C.shade(c1, 0.27)
	local R = r + 0.35
	if k == 4 then
		-- pirâmide: beiral e anel quadrados, alinhados com as faces
		local sq = 2 * R * math.cos(math.pi / 4)
		local lip = B.box(m, sq + (small and 0.6 or 1.0), 0.3, sq + (small and 0.6 or 1.0), x, y - 0.32, z, c2, M.Slate)
		lip.CastShadow = false
		local ring = B.box(m, sq + 0.2, 0.22, sq + 0.2, x, y - 0.06, z, C.GOLD, M.Metal)
		ring.CastShadow = false
	else
		local lip = B.cyl(m, r * 2 + (small and 0.7 or 1.2), 0.3, x, y - 0.32, z, c2, M.Slate)
		lip.CastShadow = false
		local ring = B.cyl(m, r * 2 + (small and 0.3 or 0.5), 0.22, x, y - 0.06, z, C.GOLD, M.Metal)
		ring.CastShadow = false
	end
	local a0 = math.pi / k
	local apex = V3(x, y + h, z)
	for i = 0, k - 1 do
		local t0 = a0 + i / k * math.pi * 2
		local t1 = a0 + (i + 1) / k * math.pi * 2
		local q0 = V3(x + math.cos(t0) * R, y, z + math.sin(t0) * R)
		local q1 = V3(x + math.cos(t1) * R, y, z + math.sin(t1) * R)
		local mid = (q0 + q1) / 2
		local out = (mid - V3(x, y, z)).Unit * h + V3(0, R * 0.5, 0)
		-- metade de cada lado num tom: o cone fica listrado como telhas em gomos
		rightTri(m, mid, q0, apex, out, c1, M.Slate, 0.3)
		rightTri(m, mid, q1, apex, out, c2, M.Slate, 0.3)
	end
	if small then
		B.ball(m, 0.62, x, y + h, z, C.GOLD, M.Metal).CastShadow = false
		return y + h + 0.3
	end
	local top = y + h
	-- pennant = "" : sem agulha (vai um mastro de bandeira na ponta)
	if pennant == "" then
		local f = 0.4
		local bd = 2 * R * math.cos(math.pi / k) * (1 - f) + 0.28
		local band = if k == 4 then B.box(m, bd, 0.26, bd, x, y + h * f - 0.13, z, C.GOLD, M.Metal) else B.cyl(m, bd, 0.26, x, y + h * f, z, C.GOLD, M.Metal)
		band.CastShadow = false
		B.ball(m, 0.75, x, top, z, C.GOLD, M.Metal).CastShadow = false
		return top + 0.3
	end
	-- cinta dourada a 40% da altura (na distância do meio das faces)
	local f = 0.4
	local bd = 2 * R * math.cos(math.pi / k) * (1 - f) + 0.28
	local band = if k == 4 then B.box(m, bd, 0.26, bd, x, y + h * f - 0.13, z, C.GOLD, M.Metal) else B.cyl(m, bd, 0.26, x, y + h * f, z, C.GOLD, M.Metal)
	band.CastShadow = false
	B.ball(m, 0.75, x, top, z, C.GOLD, M.Metal).CastShadow = false
	B.cyl(m, 0.2, 1.7, x, top + 0.2, z, C.GOLD, M.Metal).CastShadow = false
	B.ball(m, 0.38, x, top + 1.95, z, C.GOLD, M.Metal).CastShadow = false
	-- flâmula em ponta presa na agulha
	local pc = pennant or "#b8322b"
	local fl = B.wedge(m, V3(0.08, 0.5, 1.5), CFrame.new(x, top + 1.45, z + 0.8) * CFrame.Angles(0, 0, 0) * CFrame.Angles(math.pi, 0, 0), pc, M.Fabric)
	fl.CastShadow = false
	Anim.sway(fl, CFrame.new(x, top + 1.45, z), 0.45, 2.2 + (x % 1), x + z)
	return top + 2.1
end

-- grade levadiça de ferro meio erguida dentro do arco de um portão (cf no pé do portão, na face, +Z para
-- fora): barras com ponta, travessas e um rangido lento (sobe e desce um pouco)
function C.portcullis(m: Instance, cf: CFrame, w: number, h: number)
	local nb = math.max(3, math.floor(w / 0.55))
	local y0 = h * 0.5
	local hh = h * 0.5 + w * 0.42
	local parts = {}
	for i = 1, nb do
		local ox = -w / 2 + (i - 0.5) * w / nb
		local bar = B.part(m, V3(0.16, hh, 0.16), cf * CFrame.new(ox, y0 + hh / 2, 0.12), "#5b5650", M.Metal)
		bar.CastShadow = false
		table.insert(parts, bar)
		local tip = B.part(m, V3(0.2, 0.2, 0.2), cf * CFrame.new(ox, y0 - 0.05, 0.12) * CFrame.Angles(0, 0, math.rad(45)), "#5b5650", M.Metal)
		tip.CastShadow = false
		table.insert(parts, tip)
	end
	for _, fy in { 0.25, 0.65 } do
		local tr = B.part(m, V3(w * 0.96, 0.16, 0.14), cf * CFrame.new(0, y0 + hh * fy, 0.2), "#6a645c", M.Metal)
		tr.CastShadow = false
		table.insert(parts, tr)
	end
	for _, p in parts do
		local c0 = p.CFrame
		Anim.add(p, function(t: number)
			return c0 + V3(0, (math.sin(t * 0.6) * 0.5 + 0.5) * h * 0.14, 0)
		end)
	end
end

-- braseiro num pedestal: base de pedra com friso dourado, taça dourada e chama tremulando com luz
function C.brazier(m: Instance, x: number, y: number, z: number, s: number?)
	local k = s or 1
	B.box(m, 1.1 * k, 1.3 * k, 1.1 * k, x, y, z, C.STONE_LT, M.Limestone).CastShadow = false
	B.box(m, 1.25 * k, 0.18 * k, 1.25 * k, x, y + 1.15 * k, z, C.GOLD, M.Metal).CastShadow = false
	B.cyl(m, 1.2 * k, 0.4 * k, x, y + 1.3 * k, z, C.GOLD, M.Metal).CastShadow = false
	local f = B.part(m, V3(0.7, 0.9, 0.7) * k, CFrame.new(x, y + 2.05 * k, z) * CFrame.Angles(0, math.rad(45), 0), C.FLAME, M.Neon)
	f.CastShadow = false
	local l = Instance.new("PointLight")
	l.Color = Color3.fromHex("#ffb35a")
	l.Range = 9
	l.Brightness = 0.9
	l.Shadows = false
	l.Parent = f
	local ly = B.lift
	Anim.add(f, function(t: number)
		local sv = math.sin(t * 11 + x) * 0.1 + math.sin(t * 6.1 + z) * 0.06
		return CFrame.new(x, y + 2.05 * k + sv + ly, z) * CFrame.Angles(0, t * 1.5 + x, sv)
	end)
end

-- relógio na fachada (cf no centro do mostrador, +Z para fora): aro dourado, mostrador claro, marcas e
-- ponteiros girando (o dos minutos dá uma volta por minuto, só para dar vida)
function C.clock(m: Instance, cf: CFrame, d: number)
	local turn = CFrame.Angles(0, math.pi / 2, 0)
	B.part(m, V3(0.2, d + 0.4, d + 0.4), cf * turn, C.GOLD, M.Metal, Enum.PartType.Cylinder).CastShadow = false
	B.part(m, V3(0.22, d, d), cf * CFrame.new(0, 0, 0.04) * turn, "#f7f0dc", M.SmoothPlastic, Enum.PartType.Cylinder).CastShadow = false
	for i = 0, 3 do
		local a = i * math.pi / 2
		local mk = B.part(m, V3(0.14, d * 0.14, 0.06), cf * CFrame.Angles(0, 0, a) * CFrame.new(0, d * 0.38, 0.16), "#2a2a2e", M.SmoothPlastic)
		mk.CastShadow = false
	end
	local cfL = cf + V3(0, B.lift, 0)
	for _, hd in { { d * 0.3, 0.16, 1 / 60 * math.pi * 2 / 12 }, { d * 0.42, 0.11, math.pi * 2 / 60 } } do
		local len, th, sp = hd[1], hd[2], hd[3]
		local hand = B.part(m, V3(th, len, 0.06), cf * CFrame.new(0, len / 2, 0.2), "#2a2a2e", M.Metal)
		hand.CastShadow = false
		local off = cfL:ToObjectSpace(hand.CFrame)
		Anim.add(hand, function(t: number)
			return cfL * CFrame.Angles(0, 0, -t * sp) * off
		end)
	end
	B.part(m, V3(0.3, 0.3, 0.3), cf * CFrame.new(0, 0, 0.22), C.GOLD, M.Metal, Enum.PartType.Ball).CastShadow = false
end

-- bando de pombas brancas voando em círculo (corpo e duas asas batendo) em volta de (x, y, z)
function C.birds(m: Instance, x: number, y: number, z: number, r: number, n: number, seed: number?)
	local sd = seed or 0
	local ly = B.lift
	for i = 1, n do
		local ph = sd + i / n * math.pi * 2
		local rr = r * (0.8 + ((i * 37) % 10) / 25)
		local hy = y + ((i * 53) % 7) * 0.35
		local sp = 0.35 + ((i * 17) % 5) * 0.03
		local body = B.part(m, V3(0.28, 0.26, 0.7), CFrame.new(x, hy, z), "#f4f1ea", M.SmoothPlastic)
		body.CastShadow = false
		local function place(t: number): CFrame
			local a = ph + t * sp
			local bob = math.sin(t * 1.3 + i) * 0.4
			-- frente do corpo (-Z) acompanha a tangente do círculo
			return CFrame.new(x + math.cos(a) * rr, hy + bob + ly, z + math.sin(a) * rr) * CFrame.Angles(0, math.pi - a, 0)
		end
		Anim.add(body, place)
		for _, sg in { -1, 1 } do
			local wing = B.part(m, V3(0.75, 0.06, 0.38), CFrame.new(x, hy, z), "#ffffff", M.SmoothPlastic)
			wing.CastShadow = false
			Anim.add(wing, function(t: number)
				local flap = math.sin(t * 9 + i * 1.7) * 0.6
				return place(t) * CFrame.new(sg * 0.12, 0.08, 0) * CFrame.Angles(0, 0, sg * flap) * CFrame.new(sg * 0.38, 0, 0)
			end)
		end
	end
end

-- lampião de jardim: poste escuro, braço e lanterna que acende de noite
function C.lantern(m: Instance, x: number, y: number, z: number, h: number?)
	local hh = h or 2.4
	B.cyl(m, 0.5, 0.3, x, y, z, C.STONE_DK, M.Limestone).CastShadow = false
	B.cyl(m, 0.18, hh, x, y, z, "#2e2b2a", M.Metal).CastShadow = false
	local g = B.part(m, V3(0.5, 0.6, 0.5), CFrame.new(x, y + hh + 0.25, z), "#ffe2a0", M.Glass)
	g.CastShadow = false
	B.lit(g)
	B.part(m, V3(0.7, 0.16, 0.7), CFrame.new(x, y + hh + 0.6, z), C.GOLD, M.Metal).CastShadow = false
end

-- estátua dourada num pedestal (soldado de honra com lança e escudo), virada para rotY
function C.statue(m: Instance, x: number, y: number, z: number, s: number, rotY: number?)
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, rotY or 0, 0)
	B.part(m, V3(1.6, 1.4, 1.6) * s, base * CFrame.new(0, 0.7 * s, 0), C.STONE_LT, M.Marble)
	B.part(m, V3(1.8, 0.25, 1.8) * s, base * CFrame.new(0, 1.45 * s, 0), C.GOLD, M.Metal).CastShadow = false
	local G, F = C.GOLD, M.Foil
	B.part(m, V3(0.75, 1.0, 0.45) * s, base * CFrame.new(0, 2.1 * s, 0), G, F) -- pernas
	B.part(m, V3(0.9, 1.05, 0.55) * s, base * CFrame.new(0, 3.1 * s, 0), G, F) -- tronco
	B.part(m, V3(0.62, 0.62, 0.62) * s, base * CFrame.new(0, 3.95 * s, 0), G, F, Enum.PartType.Ball)
	B.part(m, V3(0.2, 0.72, 0.72) * s, base * CFrame.new(0, 4.15 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), G, F, Enum.PartType.Cylinder) -- elmo
	B.part(m, V3(0.12, 3.6, 0.12) * s, base * CFrame.new(0.62 * s, 3.2 * s, 0), G, M.Metal).CastShadow = false -- lança
	B.part(m, V3(0.12, 0.9, 0.9) * s, base * CFrame.new(-0.55 * s, 3.0 * s, -0.05 * s) * CFrame.Angles(0, math.pi / 2, 0), G, F, Enum.PartType.Cylinder).CastShadow = false -- escudo
end

return C
