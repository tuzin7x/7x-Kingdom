-- 7x Kingdom — cenário vivo do mapa-múndi: bosques, plantações com fardos de feno, cercas vivas,
-- moinhos girando ao lado dos vilarejos, carcaças de tanques fumegando, arame farpado diante dos
-- Fortes, ruínas de casas e aviões de patrulha cruzando o céu. Tudo com orçamento de peças (celular).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local U = require(Shared:WaitForChild("Util"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Ground = require(script.Parent:WaitForChild("WorldGround"))

local M = Enum.Material
local LEAF = { "#4f7d3a", "#5a8a40", "#3f6d34", "#6a8f3a", "#567a36" }
local PINE = { "#2f5d34", "#2a5530", "#36663a" }
local DRY = { "#7f8f3a", "#8c9440", "#76883a", "#93964a" } -- copas do sul, mais secas
local CROPS = { "#d4b04a", "#c9a23e", "#7f9a3e", "#8a6a42", "#a7b34a" }

export type Ctx = {
	grid: any,
	N: number,
	O: Vector3,
	WT: number,
	seed: number,
	villages: { any },
	forts: { { pos: Vector3, out: Vector3 } },
	cap: Vector3,
	size: number,
	busy: { [number]: boolean },
	trees: { [number]: { BasePart } }?,
	terrain: any?, -- fila do terreno (manchas do chão e estradinhas)
	roads: { { Vector3 } }?, -- trechos das estradas grandes
	fine: Instance?, -- camada fina: detalhes que só aparecem com a câmera perto
	lite: boolean?, -- modo leve: menos animação e fumaça
}

-- copas de outono e bétulas de tronco branco salpicadas nas matas (dão cor viva ao mapa visto de cima)
local AUTUMN = { "#d9822b", "#c8502e", "#e3b23c", "#b8452a", "#e09a3a" }
local SUNLIT = Color3.fromHex("#c8e07a") -- tom de luz do sol no alto das copas
-- árvore estilizada: o tronco e a copa principal ficam no cenário; o brilho no alto da copa (e a ponta
-- do pinheiro) vão para a camada fina (fine), que só monta com a câmera perto
local function tree(m: Instance, x: number, z: number, h: number, pine: boolean, k: number, dry: boolean?, fine: Instance?): { BasePart }
	local birch = not pine and k % 11 == 0
	local out = { B.cyl(m, if birch then 0.6 else 0.7, h * 0.4, x, 0, z, if birch then "#e9e4d6" else "#6b4a2a", M.Wood) :: BasePart }
	if pine then
		local col = PINE[k % #PINE + 1]
		local c3 = Color3.fromHex(col)
		for i = 0, 1 do
			local d = h * (0.95 - i * 0.36)
			-- o andar de cima um pouco mais claro: o pinheiro ganha volume com luz de cima
			local tint = if i == 0 then c3 else c3:Lerp(SUNLIT, 0.12)
			table.insert(out, B.part(m, Vector3.new(h * 0.3, d, d), CFrame.new(x, h * (0.5 + i * 0.3), z) * CFrame.Angles(0, 0, math.pi / 2), tint, M.Grass, Enum.PartType.Cylinder))
		end
		if fine then
			local tip = B.part(fine, Vector3.new(h * 0.24, h * 0.26, h * 0.26), CFrame.new(x, h * 1.07, z) * CFrame.Angles(0, 0, math.pi / 2), c3:Lerp(SUNLIT, 0.25), M.Grass, Enum.PartType.Cylinder)
			tip.CastShadow = false
			tip.CanQuery = false
			table.insert(out, tip)
		end
	else
		local col = if k % 17 == 0 then AUTUMN[(k // 17) % #AUTUMN + 1] elseif dry then DRY[k % #DRY + 1] else LEAF[k % #LEAF + 1]
		-- copa larga: as matas fecham vistas de cima, sem buracos mostrando o chão
		local d = h * 0.82
		table.insert(out, B.ball(m, d, x, h * 0.66, z, col, M.Grass))
		if fine then
			-- segunda copa menor, mais clara, deslocada para o lado do sol: a árvore fica "fofa" e 3D
			local hi = B.ball(fine, d * 0.62, x + d * 0.16, h * 0.66 + d * 0.24, z - d * 0.12, Color3.fromHex(col):Lerp(SUNLIT, 0.28), M.Grass)
			hi.CastShadow = false
			hi.CanQuery = false
			table.insert(out, hi)
		end
	end
	return out
end

-- barco a vela de pesca (frente para -Z): casco de madeira, mastro e vela triangular
local SAILS = { "#f2ead8", "#e8d9b0", "#d9b98a", "#f4f1e8" }
local function sailboat(parent: Instance, k: number): Model
	local m = Instance.new("Model")
	m.Name = "Veleiro"
	B.root(m)
	B.part(m, Vector3.new(1.6, 0.7, 4.2), CFrame.new(0, 0.2, 0.2), "#8a5a3a", M.WoodPlanks)
	B.part(m, Vector3.new(1.13, 0.7, 1.13), CFrame.new(0, 0.2, -1.9) * CFrame.Angles(0, math.pi / 4, 0), "#8a5a3a", M.WoodPlanks)
	B.part(m, Vector3.new(1.4, 0.12, 3.6), CFrame.new(0, 0.58, 0.3), "#b08a5a", M.WoodPlanks).CastShadow = false
	B.cyl(m, 0.16, 4.4, 0, 0.5, -0.2, "#5a4128", M.Wood)
	B.wedge(m, Vector3.new(0.08, 3.4, 2.1), CFrame.new(0, 2.6, 0.9) * CFrame.Angles(0, math.pi, 0), SAILS[k % #SAILS + 1], M.Fabric)
	B.part(m, Vector3.new(0.05, 0.4, 0.7), CFrame.new(0, 4.75, 0.15), k % 2 == 0 and "#c8322b" or "#2f5d9a", M.Fabric).CastShadow = false
	m.Parent = parent
	return m
end

-- moinho de vento: torre de pedra, telhado e quatro pás que giram (eixo horizontal)
local function windmill(m: Instance, x: number, z: number, face: number, ph: number)
	B.cyl(m, 3.6, 7, x, 0, z, "#d8ccb0", M.Brick)
	B.cyl(m, 3, 1.4, x, 7, z, "#8a3b2a", M.Slate)
	B.ball(m, 2.6, x, 8.6, z, "#7a3424", M.Slate)
	local hub = CFrame.new(x, 7.2, z) * CFrame.Angles(0, face, 0) * CFrame.new(0, 0, -2.1)
	B.cylH(m, 0.7, 1, hub * CFrame.Angles(0, math.pi / 2, 0), "#4a3a2a", M.Wood)
	for i = 0, 3 do
		local base = i * math.pi / 2
		local blade = B.part(m, Vector3.new(0.9, 5.6, 0.12), hub * CFrame.Angles(0, 0, base) * CFrame.new(0, 3, -0.4), "#efe6cf", M.Fabric)
		blade.CastShadow = false
		Anim.add(blade, function(t: number)
			return hub * CFrame.Angles(0, 0, base + t * 0.9 + ph) * CFrame.new(0, 3, -0.4)
		end)
	end
end

-- carcaça de tanque queimado (torre caída ao lado); algumas soltam fumaça
local function wreck(m: Instance, x: number, z: number, rot: number, smoke: boolean)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rot, 0) * CFrame.Angles(0.06, 0, 0.1)
	local hull = B.part(m, Vector3.new(4.4, 1.1, 2.7), cf * CFrame.new(0, 0.75, 0), "#3b3a34", M.CorrodedMetal)
	B.part(m, Vector3.new(4.8, 0.9, 0.7), cf * CFrame.new(0, 0.4, 1.45), "#24231f", M.Metal)
	B.part(m, Vector3.new(4.8, 0.9, 0.7), cf * CFrame.new(0.3, 0.35, -1.55) * CFrame.Angles(0, 0, 0.3), "#24231f", M.Metal)
	local tcf = CFrame.new(x, 0, z) * CFrame.Angles(0, rot + 0.9, 0) * CFrame.new(3.2, 0.5, 1.4) * CFrame.Angles(0.5, 0, 0.3)
	B.part(m, Vector3.new(2, 0.9, 1.8), tcf, "#46443c", M.CorrodedMetal)
	B.cylH(m, 0.35, 2.6, tcf * CFrame.new(1.8, 0, 0), "#2e2d28", M.Metal)
	-- chão chamuscado
	local burn = B.part(m, Vector3.new(0.12, 7, 7), CFrame.new(x, 0.04, z) * CFrame.Angles(0, 0, math.pi / 2), "#3d3426", M.Ground, Enum.PartType.Cylinder)
	burn.CastShadow = false
	if smoke then
		local s = Instance.new("Smoke")
		s.Color = Color3.fromHex("#4a4642")
		s.Opacity = 0.18
		s.RiseVelocity = 3
		s.Size = 2.5
		s.Parent = hull
	end
end

-- navios da patrulha costeira (proa para -Z, pivô na linha d'água): contratorpedeiro cinza com
-- canhões e duas chaminés fumegando, ou cargueiro de comboio com a carga no convés. A esteira de
-- espuma vai junto, atrás da popa
local function ship(parent: Instance, kind: string, k: number): Model
	local m = Instance.new("Model")
	m.Name = kind == "war" and "Contratorpedeiro" or "Cargueiro"
	B.root(m)
	local war = kind == "war"
	local hull = war and "#7f93a6" or "#2f5a86"
	local L, W = war and 22 or 18, war and 3.2 or 3.8
	B.part(m, Vector3.new(W, 2.2, L), CFrame.new(0, 0.5, 0), hull, M.Metal)
	B.part(m, Vector3.new(W + 0.06, 0.6, L + 0.02), CFrame.new(0, -0.4, 0), "#c0392b", M.SmoothPlastic)
	B.part(m, Vector3.new(W + 0.08, 0.25, L + 0.04), CFrame.new(0, 1.45, 0), "#f4f1e6", M.SmoothPlastic).CastShadow = false
	for _, sx in { -1, 1 } do
		B.part(m, Vector3.new(0.4, 2.2, 3.6), CFrame.new(sx * W * 0.26, 0.5, -L / 2 - 1.4) * CFrame.Angles(0, sx * 0.48, 0), hull, M.Metal)
	end
	B.part(m, Vector3.new(0.6, 2.4, 1.2), CFrame.new(0, 0.6, -L / 2 - 2.6), hull, M.Metal)
	B.cyl(m, W, 2.2, 0, -0.6, L / 2, hull, M.Metal)
	B.box(m, W - 0.3, 0.15, L, 0, 1.6, 0, war and "#5f666c" or "#8a7a5a", war and M.Metal or M.WoodPlanks)
	if war then
		-- ponte, mastro, chaminés e torres de canhão
		B.box(m, W - 0.6, 1.6, 3.4, 0, 1.6, -3.2, "#8e969c", M.Metal)
		B.box(m, W - 1, 1.1, 2.2, 0, 3.2, -3.4, "#8e969c", M.Metal)
		B.box(m, W - 0.95, 0.35, 0.1, 0, 3.8, -4.52, "#20262e", M.Glass)
		B.cyl(m, 0.22, 5, 0, 4.3, -2.8, "#5a5f64", M.Metal)
		B.box(m, 1.8, 0.12, 0.12, 0, 8, -2.8, "#5a5f64", M.Metal)
		for i, z in { 0.2, 2.8 } do
			local fu = B.cyl(m, 1.1, 2.4, 0, 1.6, z, "#6a7076", M.Metal)
			B.cyl(m, 1.14, 0.3, 0, 3.7, z, "#2a2a2a", M.Metal)
			if i == 1 then
				local sm = Instance.new("Smoke")
				sm.Color = Color3.fromHex("#5a5652")
				sm.Opacity = 0.14
				sm.RiseVelocity = 4
				sm.Size = 1.6
				sm.Parent = fu
			end
		end
		for _, z in { -7.4, -5.6, 7.6 } do
			B.cyl(m, 1.5, 0.8, 0, 1.7, z, "#6a7076", M.Metal)
			local dir = z < 0 and -1 or 1
			B.cylH(m, 0.22, 2.2, CFrame.new(0, 2.1, z + dir * 1.4) * CFrame.Angles(0, math.pi / 2, 0), "#4a4f54", M.Metal)
		end
		-- bandeira da marinha na popa
		local fl = B.part(m, Vector3.new(0.08, 0.7, 1.1), CFrame.new(0, 3, L / 2 + 0.4), (k % 2 == 0) and "#2f4f7a" or "#c8322b", M.Fabric)
		fl.CastShadow = false
		B.cyl(m, 0.1, 2, 0, 1.6, L / 2 - 0.1, "#3a3a36", M.Metal)
	else
		-- superestrutura branca, chaminé com faixa e caixotes de carga
		B.box(m, W - 0.4, 1.7, 3.8, 0, 1.6, 2.6, "#e8e4d8", M.SmoothPlastic)
		B.box(m, W - 0.8, 1.2, 2.6, 0, 3.3, 2.3, "#e8e4d8", M.SmoothPlastic)
		B.box(m, W - 0.75, 0.35, 0.1, 0, 3.9, 0.98, "#20262e", M.Glass)
		local fu = B.cyl(m, 1.1, 2, 0, 3.3, 3.8, "#2a2a2a", M.Metal)
		B.cyl(m, 1.14, 0.35, 0, 4.6, 3.8, "#c8322b", M.Metal)
		local sm = Instance.new("Smoke")
		sm.Color = Color3.fromHex("#3a3836")
		sm.Opacity = 0.12
		sm.RiseVelocity = 3
		sm.Size = 1.8
		sm.Parent = fu
		local cols = { "#d9443a", "#3a7fd9", "#e8b83a", "#4cae5a" }
		for i, z in { -6.4, -3.4, -0.6 } do
			for j = -1, 1, 2 do
				B.box(m, 1.2, 1, 2, j * 0.7, 1.7, z, cols[(i + j + k + 4) % #cols + 1], M.Metal)
			end
		end
		B.cyl(m, 0.25, 5, 0, 1.6, -4.9, "#6a5a3a", M.Wood)
	end
	-- esteira de espuma atrás da popa e onda na proa
	local wake = B.part(m, Vector3.new(W * 1.5, 0.08, 9), CFrame.new(0, -0.05, L / 2 + 4.5), "#f4f8fa", M.SmoothPlastic)
	wake.Transparency = 0.55
	wake.CastShadow = false
	local bow = B.part(m, Vector3.new(W * 1.3, 0.08, 2), CFrame.new(0, -0.05, -L / 2 - 2.2), "#f4f8fa", M.SmoothPlastic)
	bow.Transparency = 0.45
	bow.CastShadow = false
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanQuery = false
		end
	end
	m.Parent = parent
	return m
end

-- farol na ponta da costa: torre listrada, lanterna e o facho girando (aceso à noite)
local function lighthouse(m: Instance, x: number, z: number)
	B.cyl(m, 5, 1.2, x, 0, z, "#9a9284", M.Rock)
	for i = 0, 5 do
		B.cyl(m, 3.2 - i * 0.18, 2.2, x, 1.2 + i * 2.2, z, i % 2 == 0 and "#f3ecd6" or "#b52a2a", M.SmoothPlastic)
	end
	local top = 1.2 + 6 * 2.2
	B.cyl(m, 3.4, 0.4, x, top, z, "#2a2a2a", M.Metal)
	local lamp = B.part(m, Vector3.new(1.6, 1.6, 1.6), CFrame.new(x, top + 1.2, z), "#fff3c4", M.Neon, Enum.PartType.Ball)
	lamp.CastShadow = false
	B.cyl(m, 2.2, 0.6, x, top + 2.2, z, "#b52a2a", M.Metal)
	local base = CFrame.new(x, top + 1.2, z)
	local beam = B.part(m, Vector3.new(60, 1.4, 1.4), base * CFrame.new(30, 0, 0), "#fff3c4", M.Neon, Enum.PartType.Cylinder)
	beam.CastShadow = false
	B.nightOnly(beam, 0.8)
	local off = base:ToObjectSpace(beam.CFrame)
	Anim.add(beam, function(t: number)
		return base * CFrame.Angles(0, t * 0.8, 0) * off
	end)
	local l = Instance.new("PointLight")
	l.Color = Color3.fromHex("#ffe9a8")
	l.Range = 26
	l.Brightness = 1.5
	l.Parent = lamp
end

-- casa em ruínas: paredes quebradas, entulho e uma viga caída
local function ruin(m: Instance, x: number, z: number, rot: number)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rot, 0)
	B.part(m, Vector3.new(4.4, 2.6, 0.5), cf * CFrame.new(0, 1.3, -1.8), "#cfc2a2", M.Concrete)
	B.part(m, Vector3.new(0.5, 1.6, 3.6), cf * CFrame.new(-2, 0.8, 0), "#c4b796", M.Concrete)
	B.part(m, Vector3.new(0.5, 3.2, 1.6), cf * CFrame.new(2, 1.6, -1), "#cfc2a2", M.Concrete)
	B.part(m, Vector3.new(3.2, 0.7, 2.4), cf * CFrame.new(0.4, 0.35, 0.6) * CFrame.Angles(0, 0.4, 0.08), "#8a8274", M.Slate)
	B.part(m, Vector3.new(4.6, 0.3, 0.3), cf * CFrame.new(0.2, 0.9, 0.2) * CFrame.Angles(0, -0.5, 0.35), "#5a4128", M.Wood)
end

-- afloramento de pedra: blocos facetados inclinados (cara de pedra lapidada de desenho), uma laje em
-- cunha e, de perto, musgo no alto e pedrinhas soltas. Devolve as peças (o mapa abre clareira nelas)
local CRAG = { { "#8c887d", "#a29e92", "#76736a" }, { "#94897a", "#ab9f8c", "#7b7163" }, { "#7f8487", "#9aa0a3", "#6c7174" } }
local function outcrop(m: Instance, fine: Instance?, x: number, z: number, s: number, k: number): { BasePart }
	local pal = CRAG[k % #CRAG + 1]
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, k * 1.7, 0)
	local out: { BasePart } = {
		B.part(m, Vector3.new(3.4, 2.6, 2.8) * s, cf * CFrame.new(0, 0.9 * s, 0) * CFrame.Angles(0.3, 0.4, 0.22), pal[1], M.Slate),
		B.part(m, Vector3.new(2.3, 3.3, 2.1) * s, cf * CFrame.new(1.8 * s, 1.1 * s, 0.8 * s) * CFrame.Angles(-0.2, 0.9, -0.28), pal[2], M.Slate),
		B.wedge(m, Vector3.new(2.2, 1.5, 3) * s, cf * CFrame.new(-2 * s, 0.6 * s, 0.9 * s) * CFrame.Angles(0, 2.2, 0), pal[3], M.Slate),
	}
	if fine then
		local moss = B.part(fine, Vector3.new(0.5 * s, 2 * s, 2 * s), cf * CFrame.new(0.1 * s, 2 * s, -0.1 * s) * CFrame.Angles(0.25, 0.4, 0.2) * CFrame.Angles(0, 0, math.pi / 2), "#6c9a3e", M.Grass, Enum.PartType.Cylinder)
		local peb = B.part(fine, Vector3.new(1, 0.7, 0.9) * s, cf * CFrame.new(-0.6 * s, 0.2 * s, -2.1 * s) * CFrame.Angles(0.4, 1, 0), pal[2], M.Slate)
		local bush = B.ball(fine, 1.7 * s, x + math.cos(k) * 2.6 * s, 0.4 * s, z + math.sin(k) * 2.6 * s, LEAF[k % #LEAF + 1], M.Grass)
		for _, q in { moss, peb, bush } do
			q.CastShadow = false
			q.CanQuery = false
			table.insert(out, q)
		end
	end
	return out
end

-- bando de pássaros em V dando voltas no céu, batendo as asas (cada peça calcula a própria posição)
local function flock(m: Instance, center: Vector3, r: number, y: number, speed: number, n: number, col: string, ph: number)
	local dir = if speed > 0 then 1 else -1
	for i = 0, n - 1 do
		-- posição no V: o líder na frente, os outros atrás alternando os lados
		local row = (i + 1) // 2
		local side = if i == 0 then 0 elseif i % 2 == 1 then -1 else 1
		local off = CFrame.new(side * row * 2.7, (i % 3) * 0.4, row * 2.5)
		local fp = ph + i * 0.9
		local function base(t: number): CFrame
			local a = t * speed / r + ph
			local pos = center + Vector3.new(math.cos(a) * r, y + math.sin(t * 0.7 + ph) * 1.5, math.sin(a) * r)
			local tan = Vector3.new(-math.sin(a), 0, math.cos(a)) * dir
			return CFrame.lookAt(pos, pos + tan) * off
		end
		-- corpo: cilindro fino deitado na direção do voo (bola do Roblox é sempre redonda)
		local body = B.part(m, Vector3.new(2.1, 0.6, 0.6), CFrame.new(center + Vector3.new(0, y, 0)), col, M.SmoothPlastic, Enum.PartType.Cylinder)
		body.CastShadow = false
		body.CanQuery = false
		body:SetAttribute("Movel", true)
		local AX = CFrame.Angles(0, math.pi / 2, 0)
		Anim.add(body, function(t: number): CFrame
			return base(t) * AX
		end)
		for _, sx in { -1, 1 } do
			local wing = B.part(m, Vector3.new(2.5, 0.1, 1), CFrame.new(center + Vector3.new(0, y, 0)), col, M.SmoothPlastic)
			wing.CastShadow = false
			wing.CanQuery = false
			wing:SetAttribute("Movel", true)
			Anim.add(wing, function(t: number): CFrame
				local flap = math.sin(t * 9 + fp) * 0.55
				return base(t) * CFrame.new(sx * 0.3, 0, 0) * CFrame.Angles(0, 0, sx * flap) * CFrame.new(sx * 1.25, 0, 0.15)
			end)
		end
	end
end

return function(m: Instance, c: Ctx)
	local O, WT, N, grid = c.O, c.WT, c.N, c.grid
	local rnd = U.rng(c.seed + 991)
	local K = math.max(1, N / 72) -- o mapa cresceu: mais enfeites, na mesma densidade
	local function tileT(x: number, y: number): number
		local row = grid[y]
		local cell = row and row[x]
		return cell and cell.t or 3
	end
	local function free(x: number, y: number): boolean
		return not c.busy[y * N + x]
	end
	local function nearVillage(x: number, y: number, r: number): boolean
		for _, v in c.villages do
			if math.abs(v.x - x) <= r and math.abs(v.y - y) <= r then
				return true
			end
		end
		return false
	end
	local cx0, cy0 = math.floor((c.cap.X - O.X) / WT), math.floor((c.cap.Z - O.Z) / WT)
	local function nearFort(x: number, y: number, r: number): boolean
		if math.abs(x - cx0) <= r + 2 and math.abs(y - cy0) <= r + 2 then
			return true
		end
		for _, f in c.forts do
			local fx, fy = math.floor((f.pos.X - O.X) / WT), math.floor((f.pos.Z - O.Z) / WT)
			if math.abs(fx - x) <= r and math.abs(fy - y) <= r then
				return true
			end
		end
		return false
	end
	local function at(x: number, y: number, fx: number, fy: number): (number, number)
		return O.X + (x + fx) * WT, O.Z + (y + fy) * WT
	end
	-- estradinhas dos vilarejos primeiro: as matas e as roças abrem passagem para elas
	local net = Ground.plan(c)

	-- ---------- matas fechadas: 1 a 3 árvores por quadrado de mata, cores e alturas variadas ----------
	-- (são muitas, mas o mapa só deixa montados os pedaços perto da câmera)
	local trees = 0
	local maxTrees = 2000 * K
	-- espalha por igual: chance de plantar em cada quadrado de mata conforme o total de matas
	local forest = 0
	for y = 1, N - 2 do
		for x = 1, N - 2 do
			if grid[y][x].t == 1 then
				forest += 1
			end
		end
	end
	local chance = math.min(1, maxTrees / math.max(1, forest * 1.25))
	for y = 1, N - 2 do
		for x = 1, N - 2 do
			local cell = grid[y][x]
			local h1 = ((x * 92821 + y * 68917) % 1000) / 1000
			if trees < maxTrees and cell.t == 1 and h1 < chance and free(x, y) and not nearFort(x, y, 1) then
				local v = cell.v
				local k = math.floor(v * 97) + x * 3 + y * 7
				local n = v > 0.75 and 2 or 1
				for i = 1, n do
					local fx = 0.22 + ((k * 13 + i * 37) % 11) / 11 * 0.56
					local fz = 0.22 + ((k * 7 + i * 23) % 9) / 9 * 0.56
					local px, pz = at(x, y, fx, fz)
					-- copas grandes: poucas árvores já fecham a mata vista de cima
					-- norte: quase só pinheiros; sul: copas redondas e mais secas
					local f = y / N
					local roll = ((x * 37 + y * 91 + i * 13) % 100) / 100
					local pine = roll < math.clamp(0.85 - f * 1.05, 0.08, 0.85)
					local dry = not pine and f > 0.62 and ((x * 53 + y * 29 + i) % 100) / 100 < (f - 0.62) * 2.6
					local parts = tree(m, px, pz, (n == 1 and 8 or 6.5) + ((k + i) % 4) * 1.1, pine, k + i, dry, c.fine)
					-- guarda as árvores de cada quadrado: o mapa abre clareira onde surgir um ponto de coleta
					local reg = c.trees
					if reg then
						local list = reg[y * N + x] or {}
						reg[y * N + x] = list
						for _, q in parts do
							table.insert(list, q)
						end
					end
					trees += 1
				end
				-- sub-bosque (de perto): moita escura entre os troncos, a mata fica cheia e fechada
				local fine = c.fine
				if fine and not c.lite and (x + y) % 2 == 0 then
					local ux, uz = at(x, y, 0.3 + ((k * 5) % 7) / 7 * 0.4, 0.3 + ((k * 3) % 5) / 5 * 0.4)
					local ud = 2.8 + (k % 3) * 0.5
					local under = B.part(fine, Vector3.new(ud, ud, ud), CFrame.new(ux, ud * 0.12, uz), if y / N > 0.62 then "#5d7a32" else "#3f6a30", M.Grass, Enum.PartType.Ball)
					under.CastShadow = false
					under.CanQuery = false
					local reg = c.trees
					if reg then
						table.insert(reg[y * N + x], under)
					end
				end
			end
		end
	end

	-- ---------- plantações: retalhos de trigo, feno e terra arada (com fardos e cercas vivas) ----------
	local fields = 0
	local function field(x: number, y: number, k: number)
		fields += 1
		c.busy[y * N + x] = true
		local px, pz = at(x, y, 0.5, 0.5)
		local col = CROPS[(x * 5 + y * 3 + k) % #CROPS + 1]
		local f = B.box(m, WT - 1.2, 0.14, WT - 1.2, px, 0, pz, col, M.Grass)
		f.CastShadow = false
		local dark = Color3.fromHex(col):Lerp(Color3.new(0, 0, 0), 0.2)
		for r = -1, 1, 2 do
			local sulco = B.box(m, WT - 1.6, 0.18, 0.6, px, 0, pz + r * 2.2, dark, M.Grass)
			sulco.CastShadow = false
		end
		if col == "#d4b04a" or col == "#c9a23e" then
			for b = 0, 1 do
				local bale = B.cylH(m, 1.3, 1.2, CFrame.new(px - 2 + b * 3.4, 0.65, pz - 2.6 + b * 1.1) * CFrame.Angles(0, 0.4 * b, 0), "#c8a650", M.Fabric)
				bale.CastShadow = false
			end
			-- metade ainda de trigo em pé, balançando ao vento em ondas (de perto)
			if c.fine then
				local rows = {}
				for r = 0, 1 do
					local base = CFrame.new(px, 0, pz + 1.4 + r * 1.9)
					local wheat = B.part(c.fine, Vector3.new(WT - 2.4, 0.9, 1.1), base * CFrame.new(0, 0.45, 0), if r == 0 then "#e6c65c" else "#eed27a", M.Grass)
					wheat.CastShadow = false
					wheat.CanQuery = false
					table.insert(rows, wheat)
					if not c.lite then
						local b0 = wheat.CFrame * CFrame.new(0, -0.45, 0)
						local ph = px * 0.05 + r * 0.6
						Anim.add(wheat, function(t: number): CFrame
							return b0 * CFrame.Angles(math.sin(t * 1.7 + ph) * 0.14, 0, 0) * CFrame.new(0, 0.45, 0)
						end)
					end
				end
				local reg = c.trees
				if reg then
					local cur = reg[y * N + x] or {}
					reg[y * N + x] = cur
					for _, q in rows do
						table.insert(cur, q)
					end
				end
			end
		end
		-- espantalho em algumas roças verdes e de terra arada
		if col ~= "#d4b04a" and col ~= "#c9a23e" and (x * 3 + y * 5 + k) % 3 == 0 then
			local list = Ground.scarecrow(m, px + 1.2, pz - 0.8, (x + y) * 0.7, x + k)
			local reg = c.trees
			if reg then
				local cur = reg[y * N + x] or {}
				reg[y * N + x] = cur
				for _, q in list do
					table.insert(cur, q)
				end
			end
		end
		-- cerca viva baixa num dos lados (o "bocage" da Normandia)
		if (x + y + k) % 2 == 0 then
			local hedge = B.box(m, WT, 0.9, 0.8, px, 0, pz + WT / 2 - 0.4, "#4a6f34", M.Grass)
			hedge.CastShadow = false
		end
	end
	-- longe da água: a margem redonda dos lagos avança um pouco sobre o quadrado vizinho
	local function dry(x: number, y: number): boolean
		for dy = -1, 1 do
			for dx = -1, 1 do
				if tileT(x + dx, y + dy) == 3 then
					return false
				end
			end
		end
		return true
	end
	local function plain(x: number, y: number): boolean
		return tileT(x, y) == 0 and free(x, y) and dry(x, y)
	end
	for vi, v in c.villages do
		for dy = -3, 3 do
			for dx = -3, 3 do
				local x, y = v.x + dx, v.y + dy
				local ring = math.max(math.abs(dx), math.abs(dy))
				if ring >= 2 and fields < 90 * K and plain(x, y) and ((x * 7 + y * 13 + vi) % 3 ~= 0) then
					field(x, y, vi)
				end
			end
		end
		-- moinho de vento a leste de cada vilarejo
		local mx, mz = at(v.x, v.y, 2.35, -0.6)
		if tileT(v.x + 2, v.y - 1) ~= 3 and tileT(v.x + 2, v.y - 1) ~= 4 then
			windmill(m, mx, mz, (vi % 4) * 0.4 - 0.6, vi * 0.7)
		end
	end
	-- sítios isolados nas planícies: casa de fazenda com celeiro e três roças em volta
	local farms = 0
	for _ = 1, math.floor(400 * K) do
		if farms >= 16 * K then
			break
		end
		local x, y = 3 + math.floor(rnd() * (N - 6)), 3 + math.floor(rnd() * (N - 6))
		if plain(x, y) and plain(x + 1, y) and plain(x, y + 1) and plain(x + 1, y + 1) and not nearVillage(x, y, 4) and not nearFort(x, y, 3) then
			farms += 1
			local hx, hz = at(x, y, 0.5, 0.5)
			local rot = (farms % 4) * math.pi / 2
			B.box(m, 4, 2.6, 3.2, hx, 0, hz, "#e3d6b4", M.Concrete, rot)
			B.gable(m, 4, 3.2, hx, 2.6, hz, farms % 2 == 0 and "#8a3b2a" or "#6b4a3a", M.Slate, rot)
			-- chaminé de tijolo com fumacinha subindo
			local chim = B.box(m, 0.65, 1.7, 0.65, hx + math.cos(rot) * 1.2, 3.1, hz - math.sin(rot) * 1.2, "#8a5a44", M.Brick)
			if not c.lite and farms % 2 == 0 then
				local sm = Instance.new("Smoke")
				sm.Color = Color3.fromHex("#d8d4cc")
				sm.Opacity = 0.12
				sm.RiseVelocity = 2.2
				sm.Size = 1.2
				sm.Parent = chim
			end
			B.box(m, 3.4, 3, 4.4, hx + 3.6, 0, hz + 0.6, "#7a2e22", M.WoodPlanks, rot)
			B.gable(m, 3.4, 4.4, hx + 3.6, 3, hz + 0.6, "#3e3a34", M.Slate, rot)
			if farms % 2 == 1 then
				Ground.cart(m, hx - 1.2, hz + 3.4, rot + 0.6, farms)
			end
			c.busy[y * N + x] = true
			field(x + 1, y, farms)
			field(x, y + 1, farms + 1)
			field(x + 1, y + 1, farms + 2)
		end
	end

	-- ---------- carcaças de tanques e ruínas espalhadas pelas planícies ----------
	local wrecks, ruins = 0, 0
	for _ = 1, math.floor(500 * K) do
		if wrecks >= 14 * K and ruins >= 10 * K then
			break
		end
		local x, y = 2 + math.floor(rnd() * (N - 4)), 2 + math.floor(rnd() * (N - 4))
		if tileT(x, y) == 0 and free(x, y) and not nearVillage(x, y, 3) and not nearFort(x, y, 2) then
			local px, pz = at(x, y, 0.25 + rnd() * 0.5, 0.25 + rnd() * 0.5)
			if wrecks < 14 * K then
				wrecks += 1
				wreck(m, px, pz, rnd() * math.pi * 2, wrecks % 2 == 1)
			elseif ruins < 10 * K then
				ruins += 1
				ruin(m, px, pz, rnd() * math.pi * 2)
			end
			c.busy[y * N + x] = true
		end
	end

	-- ---------- bosquetes: 2 a 4 árvores juntas no meio das planícies e colinas (o campo não fica pelado) ----------
	local function regAll(x: number, y: number, parts: { BasePart })
		local reg = c.trees
		if reg then
			local cur = reg[y * N + x] or {}
			reg[y * N + x] = cur
			for _, q in parts do
				table.insert(cur, q)
			end
		end
	end
	local function openLand(x: number, y: number): boolean
		local t = tileT(x, y)
		return (t == 0 or t == 2) and free(x, y) and dry(x, y) and not net.road[y * N + x] and not nearVillage(x, y, 3) and not nearFort(x, y, 2)
	end
	local groves, crags = 0, 0
	for _ = 1, math.floor(900 * K) do
		if groves >= 100 * K then
			break
		end
		local x, y = 3 + math.floor(rnd() * (N - 6)), 3 + math.floor(rnd() * (N - 6))
		if openLand(x, y) then
			groves += 1
			c.busy[y * N + x] = true
			local keep = B.lift
			B.setLift(keep + (if tileT(x, y) == 2 then 1 else 0))
			local px, pz = at(x, y, 0.5, 0.5)
			local n = 2 + math.floor(rnd() * 3)
			local a0 = rnd() * math.pi * 2
			local f = y / N
			local parts = {}
			for i = 1, n do
				local a, r = a0 + i / n * math.pi * 2, if i == 1 then 0.6 else 2.4 + rnd() * 1.2
				local pine = rnd() < math.clamp(0.75 - f * 0.9, 0.1, 0.75)
				local h = (if i == 1 then 8.5 else 5.5) + rnd() * 2
				local k = groves * 7 + i * 3 + math.floor(rnd() * 5)
				for _, q in tree(m, px + math.cos(a) * r, pz + math.sin(a) * r, h, pine, k, f > 0.62, c.fine) do
					table.insert(parts, q)
				end
			end
			if c.fine then
				-- moitas em volta do pé das árvores
				for i = 1, 2 do
					local a = a0 + i * 2.6 + 0.8
					local bush = B.ball(c.fine, 1.6 + rnd() * 0.9, px + math.cos(a) * 3.9, 0.4, pz + math.sin(a) * 3.9, LEAF[(groves + i) % #LEAF + 1], M.Grass)
					bush.CastShadow = false
					bush.CanQuery = false
					table.insert(parts, bush)
				end
			end
			B.setLift(keep)
			regAll(x, y, parts)
		end
	end
	-- ---------- árvores soltas no campo (camada fina: aparecem com o zoom normal, somem bem de longe) ----------
	local lone = 0
	if c.fine then
		for _ = 1, math.floor(2500 * K) do
			if lone >= 150 * K then
				break
			end
			local x, y = 3 + math.floor(rnd() * (N - 6)), 3 + math.floor(rnd() * (N - 6))
			if openLand(x, y) then
				lone += 1
				c.busy[y * N + x] = true
				local keep = B.lift
				B.setLift(keep + (if tileT(x, y) == 2 then 1 else 0))
				local px, pz = at(x, y, 0.3 + rnd() * 0.4, 0.3 + rnd() * 0.4)
				local f = y / N
				local pine = rnd() < math.clamp(0.6 - f * 0.8, 0.08, 0.6)
				local parts = tree(c.fine, px, pz, 6 + rnd() * 3.5, pine, lone * 5 + 2, f > 0.6, c.fine)
				if lone % 2 == 0 then
					-- moita ao pé
					table.insert(parts, B.ball(c.fine, 1.8, px + 2.2, 0.45, pz + 1.2, LEAF[lone % #LEAF + 1], M.Grass))
				end
				for _, q in parts do
					q.CanQuery = false
				end
				B.setLift(keep)
				regAll(x, y, parts)
			end
		end
	end
	-- ---------- pedras na borda das colinas: o degrau da colina vira uma beirada rochosa (de perto) ----------
	local ledges = 0
	if c.fine then
		for y = 2, N - 3 do
			for x = 2, N - 3 do
				if grid[y][x].t == 2 and ledges < 500 * K then
					for di, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
						local nt = tileT(x + d[1], y + d[2])
						if (nt == 0 or nt == 1) and ((x * 17 + y * 23 + di * 11) % 100) < 42 then
							local s0 = (((x * 7 + y * 5 + di * 3) % 9) / 9 - 0.5) * 6
							local px, pz = at(x, y, 0.5, 0.5)
							px += d[1] * (WT / 2 - 0.3) + d[2] * s0
							pz += d[2] * (WT / 2 - 0.3) + d[1] * s0
							local k = x * 3 + y * 5 + di
							local pal = CRAG[k % #CRAG + 1]
							local sd = 2.2 + (k % 3) * 0.45
							local st = B.part(c.fine, Vector3.new(sd, sd, sd), CFrame.new(px, 0.55, pz), pal[(k % 2) + 1], M.Rock, Enum.PartType.Ball)
							st.CastShadow = false
							st.CanQuery = false
							regAll(x, y, { st })
							ledges += 1
						end
					end
				end
			end
		end
	end
	-- ---------- afloramentos de pedra: mais nas colinas e na beira das matas ----------
	for _ = 1, math.floor(900 * K) do
		if crags >= 45 * K then
			break
		end
		local x, y = 3 + math.floor(rnd() * (N - 6)), 3 + math.floor(rnd() * (N - 6))
		local t = tileT(x, y)
		-- nas planícies abertas só às vezes: o afloramento gosta das colinas
		if openLand(x, y) and (t == 2 or rnd() < 0.35) then
			crags += 1
			c.busy[y * N + x] = true
			local keep = B.lift
			B.setLift(keep + (if t == 2 then 1 else 0))
			local px, pz = at(x, y, 0.35 + rnd() * 0.3, 0.35 + rnd() * 0.3)
			regAll(x, y, outcrop(m, c.fine, px, pz, 0.8 + rnd() * 0.55, crags))
			B.setLift(keep)
		end
	end
	-- ---------- moitas na borda das matas: a mata termina macia, não num corte reto (de perto) ----------
	local edgeBush = 0
	if c.fine and not c.lite then
		local DIR4 = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
		for y = 2, N - 3 do
			for x = 2, N - 3 do
				if grid[y][x].t == 1 and c.trees and c.trees[y * N + x] and edgeBush < 900 * K then
					for di, d in DIR4 do
						local nx, ny = x + d[1], y + d[2]
						if tileT(nx, ny) == 0 and free(nx, ny) and not net.road[ny * N + nx] and ((x * 31 + y * 17 + di * 7) % 10) < 5 then
							local s0 = (((x * 13 + y * 29 + di) % 7) / 7 - 0.5) * 6
							local px, pz = at(x, y, 0.5, 0.5)
							px += d[1] * (WT / 2 - 0.4) + d[2] * s0
							pz += d[2] * (WT / 2 - 0.4) + d[1] * s0
							local bd = 2 + ((x + y + di) % 4) * 0.35
							local bush = B.ball(c.fine, bd, px, bd * 0.28, pz, LEAF[(x + y * 3 + di) % #LEAF + 1], M.Grass)
							bush.CastShadow = false
							bush.CanQuery = false
							regAll(x, y, { bush })
							edgeBush += 1
						end
					end
				end
			end
		end
	end

	-- ---------- pedras e arbustos: quebram o gramado liso das planícies (1 a 2 peças cada) ----------
	local rocks, bushes = 0, 0
	local ROCK = { "#8a877c", "#7d7a70", "#969284" }
	for _ = 1, math.floor(600 * K) do
		if rocks >= 40 * K and bushes >= 70 * K then
			break
		end
		local x, y = 2 + math.floor(rnd() * (N - 4)), 2 + math.floor(rnd() * (N - 4))
		local t = tileT(x, y)
		if (t == 0 or t == 1) and free(x, y) and not nearVillage(x, y, 2) and not nearFort(x, y, 3) then
			local px, pz = at(x, y, 0.2 + rnd() * 0.6, 0.2 + rnd() * 0.6)
			if t == 0 and rocks < 40 * K then
				-- pedra grande meio enterrada com uma menor ao lado
				rocks += 1
				local sz = 1.6 + rnd() * 1.6
				local col = ROCK[rocks % #ROCK + 1]
				-- pedregulho redondo (bola meio enterrada): cara de desenho, sem quinas de caixa
				B.ball(m, sz * 1.4, px, sz * 0.05, pz, col, M.Rock)
				if rocks % 2 == 0 then
					B.ball(m, sz * 0.8, px + sz * 0.9, -sz * 0.05, pz + sz * 0.4, col, M.Rock).CastShadow = false
				end
			elseif bushes < 70 * K then
				-- arbusto baixo (moita) no capim
				bushes += 1
				local d = 1.4 + rnd() * 1.2
				local bush = B.ball(m, d, px, d * 0.3, pz, LEAF[(bushes * 3) % #LEAF + 1], M.Grass)
				bush.CastShadow = false
			end
		end
	end

	-- ---------- arame farpado (estacas e fios) diante de cada Forte ----------
	for _, f in c.forts do
		local side = f.out:Cross(Vector3.yAxis)
		local base = f.pos - f.out * 42
		local prev = nil
		for k = -4, 4 do
			local p = base + side * (k * 6) + f.out * ((k % 2 == 0) and 0.8 or -0.8)
			B.box(m, 0.3, 2.2, 0.3, p.X, 0, p.Z, "#5a4128", M.Wood, 0.2 * k)
			if prev then
				local mid = (prev + p) / 2
				for _, hy in { 0.8, 1.6 } do
					local wire = B.part(m, Vector3.new(0.08, 0.08, (p - prev).Magnitude), CFrame.lookAt(mid + Vector3.new(0, hy, 0), p + Vector3.new(0, hy, 0)), "#6b6b66", M.Metal)
					wire.CastShadow = false
				end
			end
			prev = p
		end
	end

	-- ---------- aviões de patrulha em grandes voltas sobre o continente ----------
	local center = O + Vector3.new(c.size / 2, 0, c.size / 2)
	local COLORS = { "#6b7a52", "#56603e", "#7a8a58" }
	for i = 1, 3 do
		local rx, rz = c.size * (0.22 + i * 0.07), c.size * (0.3 - i * 0.04)
		local off = Vector3.new((i - 2) * 60, 0, (2 - i) * 50)
		local ring = {}
		for k = 0, 31 do
			local a = (i % 2 == 0 and 1 or -1) * k / 32 * math.pi * 2
			table.insert(ring, center + off + Vector3.new(math.cos(a) * rx, 0, math.sin(a) * rz))
		end
		local plane = B.plane(m, COLORS[i])
		plane:SetAttribute("Movel", true) -- anda pelo mapa todo: fica fora dos pedaços escondidos
		Anim.path(plane, ring, 30 + i * 4, 58 + i * 7, i * 400)
	end
	-- ---------- bandos de pássaros: andorinhas sobre o continente e gaivotas brancas na costa ----------
	local nf = if c.lite then 3 else 7
	for i = 1, nf do
		local gull = i % 3 == 0
		local cxp: Vector3
		if gull then
			-- na beira do mar, num dos lados do continente
			local sx = (i // 3) % 2 == 0
			cxp = O + Vector3.new(if sx then -20 else c.size * (0.3 + rnd() * 0.4), 0, if sx then c.size * (0.3 + rnd() * 0.4) else -20)
		else
			cxp = O + Vector3.new(c.size * (0.15 + rnd() * 0.7), 0, c.size * (0.15 + rnd() * 0.7))
		end
		flock(m, cxp, 40 + rnd() * 50, 34 + rnd() * 16, (8 + rnd() * 5) * (if i % 2 == 0 then 1 else -1), if gull then 3 else 5, if gull then "#f4f4f0" else "#2e2a2a", rnd() * 6)
	end
	-- ---------- patrulha costeira: contratorpedeiros escoltando um comboio em volta do continente ----------
	local mar = 46
	local x0, z0 = O.X - mar, O.Z - mar
	local x1, z1 = O.X + c.size + mar, O.Z + c.size + mar
	local loop = {}
	local function corner(cx: number, cz: number, a0: number)
		for k = 0, 4 do
			local a = a0 + k / 4 * math.pi / 2
			table.insert(loop, Vector3.new(cx + math.cos(a) * 24, 0, cz + math.sin(a) * 24))
		end
	end
	-- sentido horário visto de cima, com cantos arredondados
	corner(x0 + 24, z0 + 24, math.pi)
	corner(x1 - 24, z0 + 24, -math.pi / 2)
	corner(x1 - 24, z1 - 24, 0)
	corner(x0 + 24, z1 - 24, math.pi / 2)
	local per = 2 * (x1 - x0 + z1 - z0)
	local fleet = { { "war", 0 }, { "cargo", 40 }, { "cargo", 76 }, { "war", 116 }, { "war", per * 0.5 }, { "cargo", per * 0.5 + 40 } }
	for i, f in fleet do
		local sh = ship(m, f[1], i)
		sh:SetAttribute("Movel", true)
		Anim.path(sh, loop, 7, 0.2, f[2])
	end
	-- ---------- veleiros de pesca nos lagos grandes: dão voltas devagar no meio da água ----------
	local boats, spots = 0, {}
	for _ = 1, math.floor(3000 * K) do
		if boats >= 4 * K then
			break
		end
		local x, y = 3 + math.floor(rnd() * (N - 6)), 3 + math.floor(rnd() * (N - 6))
		local open = true
		for dy = -2, 2 do
			for dx = -2, 2 do
				if tileT(x + dx, y + dy) ~= 3 then
					open = false
				end
			end
		end
		for _, q in spots do
			if math.abs(q[1] - x) < 14 and math.abs(q[2] - y) < 14 then
				open = false
			end
		end
		if open then
			boats += 1
			table.insert(spots, { x, y })
			local cx, cz = at(x, y, 0.5, 0.5)
			local rad, dir = 6 + rnd() * 5, rnd() < 0.5 and 1 or -1
			local ring = {}
			for k = 0, 11 do
				local a = dir * k / 12 * math.pi * 2
				table.insert(ring, Vector3.new(cx + math.cos(a) * rad, 0, cz + math.sin(a) * rad))
			end
			local bt = sailboat(m, boats)
			bt:PivotTo(CFrame.new(ring[1])) -- já no lago (o mapa separa o cenário em pedaços pela posição)
			Anim.path(bt, ring, 2 + rnd(), 0.05, rnd() * 40)
		end
	end
	-- ---------- trapiches de pesca: deque de madeira entrando no lago, lanterna na ponta e um bote amarrado ----------
	local piers = 0
	for _ = 1, math.floor(4000 * K) do
		if piers >= 12 * K then
			break
		end
		local x, y = 3 + math.floor(rnd() * (N - 6)), 3 + math.floor(rnd() * (N - 6))
		if tileT(x, y) == 0 and free(x, y) and not nearFort(x, y, 2) and not nearVillage(x, y, 1) then
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				if tileT(x + d[1], y + d[2]) == 3 and tileT(x + d[1] * 2, y + d[2] * 2) == 3 and tileT(x + d[1] * 3, y + d[2] * 3) == 3 and tileT(x + d[1] + d[2], y + d[2] + d[1]) == 3 and tileT(x + d[1] - d[2], y + d[2] - d[1]) == 3 then
					piers += 1
					c.busy[y * N + x] = true
					local cxp, czp = at(x, y, 0.5, 0.5)
					local dir = Vector3.new(d[1], 0, d[2])
					local edge = Vector3.new(cxp, 0, czp) + dir * (WT / 2)
					local face = CFrame.lookAt(edge, edge + dir) -- -Z aponta para a água
					local parts = {}
					local deck = B.part(m, Vector3.new(2.4, 0.3, 11), face * CFrame.new(0, 0.75, -3.5), "#9a7046", M.WoodPlanks)
					deck.Name = "Trapiche"
					table.insert(parts, deck)
					for _, q in { { -1.05, -1 }, { 1.05, -1 }, { -1.05, -5 }, { 1.05, -5 }, { -1.05, -8.8 }, { 1.05, -8.8 } } do
						table.insert(parts, B.part(m, Vector3.new(0.4, 2.6, 0.4), face * CFrame.new(q[1], -0.5, q[2]), "#5a4128", M.Wood))
					end
					-- lanterna na ponta (acende à noite)
					table.insert(parts, B.part(m, Vector3.new(0.25, 2.2, 0.25), face * CFrame.new(0.95, 2, -8.6), "#3a3a36", M.Metal))
					local lamp = B.part(m, Vector3.new(0.6, 0.7, 0.6), face * CFrame.new(0.95, 3.3, -8.6), "#ffd98a", M.Glass)
					B.lit(lamp)
					table.insert(parts, lamp)
					-- bote a remo amarrado ao lado, balançando na água
					local hull = B.part(m, Vector3.new(1.5, 0.6, 3.6), face * CFrame.new(-2.6, 0.15, -6) * CFrame.Angles(0, 0.15, 0), "#b5563a", M.WoodPlanks)
					local seat = B.part(m, Vector3.new(1.2, 0.15, 0.5), face * CFrame.new(-2.6, 0.5, -6) * CFrame.Angles(0, 0.15, 0), "#e8dcc0", M.WoodPlanks)
					for i, q in { hull, seat } do
						q.CastShadow = false
						local q0 = q.CFrame
						local ph = piers * 1.3
						if not c.lite then
							Anim.add(q, function(t: number): CFrame
								return q0 * CFrame.new(0, math.sin(t * 1.4 + ph) * 0.12, 0) * CFrame.Angles(math.sin(t * 1.1 + ph) * 0.05, 0, math.sin(t * 0.9 + ph + i) * 0.04)
							end)
						end
						table.insert(parts, q)
					end
					for _, q in parts do
						q.CanQuery = false
					end
					regAll(x, y, parts)
					break
				end
			end
		end
	end
	-- faróis nas pontas da costa mais perto da Capital
	lighthouse(m, x0 + 34, z1 - 34)
	lighthouse(m, x1 - 34, z0 + 34)
	-- chão vivo das planícies: manchas, prados, flores, estradinhas, rebanhos e margens dos lagos
	local g = Ground.build(m, c, net)
	return { trees = trees, fields = fields, ground = g, farms = farms, wrecks = wrecks, ruins = ruins, rocks = rocks, bushes = bushes, boats = boats, groves = groves, crags = crags, edgeBush = edgeBush, lone = lone, ledges = ledges, piers = piers }
end
