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
local function rightTri(m: Instance, a: Vector3, b: Vector3, c: Vector3, out: Vector3, col: string, mat: Enum.Material, t: number)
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
type TowerOpts = { roof: string?, cone: number?, n: number?, wins: number?, flag: number?, flagCol: string?, nat: boolean?, merlons: boolean?, faceYaw: number?, lite: boolean? }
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
		if lite then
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
	local s = B.soldier(m, CFrame.new(a.X, y, a.Z), uniform or "#3f5a8a")
	s.Name = "Guarda"
	B.part(s, V3(0.15, 2.2, 0.15), CFrame.new(a.X + 0.5, y + 1.6, a.Z) * CFrame.Angles(0, 0, 0.15), "#3a2a1e", M.Wood).CastShadow = false
	Anim.path(s, { a, b }, 2.2, y + B.lift, start)
	return s
end

return C
