-- 7x Kingdom — mapa-múndi 3D (Capital Central, 4 Fortes, nações rivais, recursos, inimigos e marchas)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Flag = require(script.Parent:WaitForChild("Flag"))
local Units = require(script.Parent:WaitForChild("Units"))
local Pets = require(script.Parent:WaitForChild("Pets"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local WorldDecor = require(script.Parent:WaitForChild("WorldDecor"))
local Art = require(script.Parent:WaitForChild("WorldArt"))
local Models3D = require(script.Parent:WaitForChild("Models3D"))
local TweenService = game:GetService("TweenService")

local World = {}
local WT = 10 -- studs por quadrado do mapa
local O = Vector3.new(3000, 0, 0)
World.WT, World.O = WT, O
local AirFx = nil :: any -- efeitos do Apoio Aéreo (carregado no fim)
local DigFx = nil :: any -- Caça ao Tesouro (carregado no fim)
local EvFx = nil :: any -- eventos especiais: Chuva de Suprimentos e Dirigível Colosso (carregado no fim)
local gui = Players.LocalPlayer:WaitForChild("PlayerGui")

local root = Instance.new("Folder")
root.Name = "MapaMundi"
World.root = root
local objFolder = Instance.new("Folder")
objFolder.Name = "Objetos"
objFolder.Parent = root
local marchFolder = Instance.new("Folder")
marchFolder.Name = "Marchas"
marchFolder.Parent = root

function World.tilePos(x: number, y: number): Vector3
	return O + Vector3.new((x + 0.5) * WT, 0, (y + 0.5) * WT)
end

-- ---------- terreno (montado uma vez por semente) ----------
-- Usa o Terrain nativo do Roblox (voxels): leve no celular, com água animada,
-- grama, terra, areia, rocha e neve. Árvores, picos de rocha e enfeites são peças (em pedaços que somem longe da câmera).
local builtSeed = nil
local terrain = workspace:WaitForChild("Terrain") :: Terrain
pcall(function()
	terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromHex("#78a246"))
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromHex("#5a8e38"))
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromHex("#8f7f55"))
	terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromHex("#86847a"))
	terrain:SetMaterialColor(Enum.Material.Mud, Color3.fromHex("#6a5a3a"))
	terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromHex("#d4c08a"))
	terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromHex("#7d786d"))
	terrain:SetMaterialColor(Enum.Material.Snow, Color3.fromHex("#f1f4f6"))
	terrain.WaterColor = Color3.fromHex("#2a7fa6")
	terrain.WaterTransparency = 0.42
	terrain.WaterWaveSize = 0.1
	terrain.WaterWaveSpeed = 6
	terrain.WaterReflectance = 0.45
end)
local decorChunks: { { model: Model, at: Vector3, shown: boolean } } = {}
-- detalhes finos (tufos, flores, espuma, copas extras): pedaços menores que só aparecem com a câmera perto
local fineChunks: { { model: Model, at: Vector3, shown: boolean } } = {}
local decorParent: Instance? = nil
local cullDecor: (Vector3, number) -> ()
-- fila do terreno: as dezenas de milhares de Fill* rodam aos poucos, alguns milissegundos por quadro
-- (o mapa aparece em segundos sem travar o celular); a ordem é mantida
local tq: { { any } } = {}
local tqi = 1
local TQ: any = {}
function TQ.FillBlock(_, cf: CFrame, size: Vector3, mat: Enum.Material)
	table.insert(tq, { 1, cf, size, mat })
end
function TQ.FillBall(_, p: Vector3, r: number, mat: Enum.Material)
	table.insert(tq, { 2, p, r, mat })
end
function TQ.FillCylinder(_, cf: CFrame, h: number, r: number, mat: Enum.Material)
	table.insert(tq, { 3, cf, h, r, mat })
end
function TQ.FillWedge(_, cf: CFrame, size: Vector3, mat: Enum.Material)
	table.insert(tq, { 4, cf, size, mat })
end
-- roda a fila (budget em segundos por chamada; sem budget, roda tudo)
function World.flushTerrain(budget: number?)
	local t0 = os.clock()
	while tqi <= #tq do
		local op = tq[tqi]
		tqi += 1
		if op[1] == 1 then
			terrain:FillBlock(op[2], op[3], op[4])
		elseif op[1] == 2 then
			terrain:FillBall(op[2], op[3], op[4])
		elseif op[1] == 4 then
			terrain:FillWedge(op[2], op[3], op[4])
		else
			terrain:FillCylinder(op[2], op[3], op[4], op[5])
		end
		if budget and os.clock() - t0 > budget then
			return
		end
	end
	table.clear(tq)
	tqi = 1
end
local MAX_TREES = 400 -- pinheiros no sopé das serras
-- grade do terreno atual (para assentar os modelos nos quadrados de terra, que ficam 1 stud mais altos)
local curGrid: any = nil
local function tileLift(x: number, y: number): number
	local row = curGrid and curGrid[y]
	local cell = row and row[x]
	return (cell and cell.t == 2) and 1 or 0
end

-- árvores das matas por quadrado (y * MAP + x) e os quadrados com clareira aberta agora
local treeAt: { [number]: { BasePart } } = {}
local cleared: { [number]: boolean } = {}
local function buildTerrain(seed: number, objs: { any }?, home: any?)
	local terrain = TQ -- tudo entra na fila (ver World.flushTerrain)
	local old = root:FindFirstChild("Terreno")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "Terreno"
	local N = Data.MAP
	local grid = G.terrain(seed)
	curGrid = grid
	local size = N * WT
	-- quadrados ocupados por bases, Fortes e objetos (sem árvores nem enfeites por cima)
	local busy: { [number]: boolean } = {}
	local function mark(cx: number, cy: number, r: number)
		for dy = -r, r do
			for dx = -r, r do
				busy[(cy + dy) * N + cx + dx] = true
			end
		end
	end
	for _, o in objs or {} do
		if o.x and o.y then
			mark(o.x, o.y, (o.k == "pl" or o.k == "ai") and 1 or 0)
		end
	end
	if home then
		mark(home.x, home.y, 2)
	end
	local center = O + Vector3.new(size / 2, 0, size / 2)
	-- limpa e enche de água (o mar em volta do continente)
	terrain:FillBlock(CFrame.new(center + Vector3.new(0, 34, 0)), Vector3.new(size + 480, 100, size + 480), Enum.Material.Air)
	-- mar largo: a câmera afastada na borda do mapa não vê o fim da água
	terrain:FillBlock(CFrame.new(center + Vector3.new(0, -4, 0)), Vector3.new(size + 1400, 8, size + 1400), Enum.Material.Water)
	terrain:FillBlock(CFrame.new(center + Vector3.new(0, -10, 0)), Vector3.new(size + 480, 4, size + 480), Enum.Material.Sand)
	local MAT = { [0] = Enum.Material.Grass, [1] = Enum.Material.LeafyGrass, [2] = Enum.Material.Grass }
	local function cellT(x: number, y: number): number
		local row = grid[y]
		local cell = row and row[x]
		return cell and cell.t or 3
	end
	-- 1) chão plano: planícies, matas e colinas (as colinas ficam 1 stud mais altas). Mata e colina só
	-- entram em blocos no miolo (vizinhos iguais); na borda viram discos de tamanho variado, para as
	-- manchas ficarem redondas e orgânicas em vez de quadradinhos
	local function interior(x: number, y: number, t: number): boolean
		for dy = -1, 1 do
			for dx = -1, 1 do
				if cellT(x + dx, y + dy) ~= t then
					return false
				end
			end
		end
		return true
	end
	local rims = {}
	local function eff(x: number, y: number): number
		local t = grid[y][x].t
		if (t == 1 or t == 2) and not interior(x, y, t) then
			table.insert(rims, { x, y, t })
			return 0
		end
		return t
	end
	for y = 0, N - 1 do
		local row = table.create(N, 0)
		for x = 0, N - 1 do
			row[x + 1] = eff(x, y)
		end
		local x = 0
		while x < N do
			local t = row[x + 1]
			local x2 = x
			while x2 + 1 < N and row[x2 + 2] == t do
				x2 += 1
			end
			if t ~= 3 then
				local len = (x2 - x + 1) * WT
				local cx = O.X + (x + (x2 - x + 1) / 2) * WT
				local hy = t == 2 and 1 or 0
				terrain:FillBlock(CFrame.new(cx, -4 + hy / 2, O.Z + (y + 0.5) * WT), Vector3.new(len, 8 + hy, WT), t == 4 and Enum.Material.Ground or MAT[t])
			end
			x = x2 + 1
		end
	end
	-- borda das matas e colinas: disco com raio e centro levemente sorteados (fixos pela posição)
	local disc = CFrame.new()
	for _, e in rims do
		local x, y, t = e[1], e[2], e[3]
		local h1 = ((x * 73 + y * 151) % 97) / 97
		local h2 = ((x * 31 + y * 197) % 89) / 89
		local cx = O.X + (x + 0.5 + (h1 - 0.5) * 0.3) * WT
		local cz = O.Z + (y + 0.5 + (h2 - 0.5) * 0.3) * WT
		if t == 1 then
			terrain:FillCylinder(disc + Vector3.new(cx, -2, cz), 4, WT * (0.62 + h1 * 0.16), Enum.Material.LeafyGrass)
		else
			terrain:FillCylinder(disc + Vector3.new(cx, -1.5, cz), 5, WT * (0.56 + h2 * 0.08), Enum.Material.Grass)
		end
	end
	-- 2) margens redondas: cada quadrado de água junto da terra vira um círculo com praia de areia
	-- (inclui o anel de mar logo fora do mapa, para a costa ter areia também)
	local shore = {}
	for y = -1, N do
		for x = -1, N do
			if cellT(x, y) == 3 then
				local land = false
				for dy = -1, 1 do
					for dx = -1, 1 do
						local t = cellT(x + dx, y + dy)
						if t ~= 3 and x + dx >= 0 and y + dy >= 0 and x + dx < N and y + dy < N then
							land = true
						end
					end
				end
				if land then
					table.insert(shore, Vector3.new(O.X + (x + 0.5) * WT, 0, O.Z + (y + 0.5) * WT))
				end
			end
		end
	end
	local upright = CFrame.new() -- cilindro em pé (eixo Y)
	for _, p in shore do
		terrain:FillCylinder(upright + Vector3.new(p.X, -1.25, p.Z), 2.5, WT * 0.98, Enum.Material.Sand)
	end
	for _, p in shore do
		terrain:FillCylinder(upright + Vector3.new(p.X, -4.5, p.Z), 9, WT * 0.7, Enum.Material.Water)
	end
	-- plataforma rasa de areia junto da costa: a água fica clara e esverdeada na beira (raso de praia)
	-- e escurece onde o fundo cai para o mar aberto
	for _, p in shore do
		terrain:FillCylinder(upright + Vector3.new(p.X, -6.5, p.Z), 5, WT * 0.6, Enum.Material.Sand)
	end
	-- beiradas de pedra nas colinas: onde a colina encontra a planície, uma faixa de rocha marca o
	-- degrau (planaltos com borda rochosa). Só troca o material do chão: nada sobe nem afunda
	for y = 0, N - 1 do
		for x = 0, N - 1 do
			if grid[y][x].t == 2 then
				for di, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
					local nt = cellT(x + d[1], y + d[2])
					if (nt == 0 or nt == 1) and ((x * 7 + y * 13 + di * 5) % 10) < 7 then
						local cxp, czp = O.X + (x + 0.5) * WT + d[1] * (WT / 2 - 2), O.Z + (y + 0.5) * WT + d[2] * (WT / 2 - 2)
						local along = WT * (0.55 + ((x * 3 + y * 11 + di) % 5) * 0.1)
						local sz = if d[1] ~= 0 then Vector3.new(4, 3, along) else Vector3.new(along, 3, 4)
						terrain:FillBlock(CFrame.new(cxp, -0.5, czp), sz, Enum.Material.Rock)
					end
				end
			end
		end
	end
	-- 3) serras: quanto mais para dentro da serra, mais alto o pico; sopé verde, rocha e neve no alto
	local depth: { [number]: number } = {}
	local peaks = {}
	for y = 0, N - 1 do
		for x = 0, N - 1 do
			if grid[y][x].t == 4 then
				local d = 1
				while d < 4 do
					local ring = false
					for k = -d, d do
						if cellT(x + k, y - d) ~= 4 or cellT(x + k, y + d) ~= 4 or cellT(x - d, y + k) ~= 4 or cellT(x + d, y + k) ~= 4 then
							ring = true
							break
						end
					end
					if ring then
						break
					end
					d += 1
				end
				depth[y * N + x] = d
				local v = grid[y][x].v
				table.insert(peaks, { p = Vector3.new(O.X + (x + 0.5) * WT, 0, O.Z + (y + 0.5) * WT), h = d * 12 + v * 4 - 2, d = d, v = v, x = x, y = y })
			end
		end
	end
	-- maciço: cada quadrado vira uma bola larga com o topo na altura dele (borda baixa e verde,
	-- miolo alto de pedra com neve). Larga porque o terreno do Roblox tem voxels de 4 studs:
	-- formas finas somem. Em ordem de altura, para o topo de cada um ficar por cima.
	local RB = WT * 0.9
	local balls = {}
	for _, pk in peaks do
		-- uma bola larga por quadrado (os vizinhos fecham as encostas); neve só no alto dos picos
		local mat = if pk.d == 1 then Enum.Material.LeafyGrass elseif pk.d == 2 then Enum.Material.Rock else Enum.Material.Slate
		table.insert(balls, { pk.p + Vector3.new(0, pk.h - RB, 0), RB, mat })
		if pk.d >= 4 or (pk.d == 3 and pk.v > 0.55) then
			table.insert(balls, { pk.p + Vector3.new(0, pk.h - 4.6, 0), 5.5, Enum.Material.Snow })
		end
	end
	table.sort(balls, function(a, b)
		return a[1].Y < b[1].Y
	end)
	for _, bl in balls do
		terrain:FillBall(bl[1], bl[2], bl[3])
	end
	-- picos pontudos em terreno: cristas que se cruzam (8 rampas em volta do cume) formam uma ponta
	-- de rocha com arestas descendo pelas encostas; uma crista menor de neve cobre a ponta.
	-- Terreno não pesa no celular como peças e o Roblox suaviza as arestas.
	local function crest(cf: CFrame, w: number, h: number, mat: Enum.Material, arms: number)
		for k = 0, arms - 1 do
			for _, flip in { 0, math.pi } do
				local r = cf * CFrame.Angles(0, k * math.pi / arms + flip, 0)
				terrain:FillWedge(r * CFrame.new(0, h / 2, -w / 4), Vector3.new(w * 0.55, h, w / 2), mat)
			end
		end
	end
	local hAt: { [number]: number } = {}
	for _, pk in peaks do
		hAt[pk.y * N + pk.x] = pk.h
	end
	for i, pk in peaks do
		-- só nos cumes de verdade (mais alto que os 8 vizinhos): poucos picos, bem marcados
		local peak = pk.d >= 2
		if peak then
			for dy = -1, 1 do
				for dx = -1, 1 do
					local o = hAt[(pk.y + dy) * N + pk.x + dx]
					if (dx ~= 0 or dy ~= 0) and o and o >= pk.h then
						peak = false
					end
				end
			end
		end
		if peak then
			local sz = 14 + pk.d * 3 + pk.v * 5
			local yaw = pk.v * math.pi * 2
			local base = CFrame.new(pk.p.X, pk.h - sz * 0.35, pk.p.Z) * CFrame.Angles(0, yaw, 0)
			crest(base, sz * 1.7, sz * 1.15, Enum.Material.Slate, 4)
			-- ombro mais baixo ao lado, para o cume não ficar simétrico
			crest(base * CFrame.new(sz * 0.6, -sz * 0.25, sz * 0.2), sz * 1.1, sz * 0.7, Enum.Material.Rock, 3)
			if pk.d >= 3 or (pk.d == 2 and pk.v > 0.5) then
				local hs = sz * 0.46
				crest(base * CFrame.new(0, sz * 1.15 - hs + 0.6, 0), sz * 1.7 * hs / sz + 4, hs + 1, Enum.Material.Snow, 4)
			end
		elseif pk.d >= 2 and i % 4 == 0 then
			-- crista menor de pedra na encosta
			local sz = 8 + pk.v * 4
			local cf = CFrame.new(pk.p.X + (pk.v - 0.5) * 6, pk.h - sz * 0.45, pk.p.Z + ((pk.v * 3) % 1 - 0.5) * 6)
			crest(cf * CFrame.Angles(0, pk.v * 5, 0), sz * 1.6, sz, Enum.Material.Rock, 2)
		end
	end
	-- (as matas fechadas são plantadas no WorldDecor, com as cores variadas)
	local trees = 0
	-- pinheiros subindo o sopé das serras
	for i, pk in peaks do
		if pk.d == 1 and i % 2 == 0 and trees < MAX_TREES then
			-- assenta na encosta do sopé (altura da bola de grama nessa distância)
			local a, dist = i * 2.4, 6.5
			local cy = pk.h - RB
			local ys = cy + math.sqrt(math.max(0, RB * RB - dist * dist))
			local keep = B.lift
			B.setLift(keep + math.max(0, ys - 0.6))
			B.tree(m, pk.p.X + math.cos(a) * dist, pk.p.Z + math.sin(a) * dist, 7 + (i % 4), true)
			B.setLift(keep)
			trees += 1
		end
	end
	-- pedregulhos facetados nas encostas verdes do sopé (lado oposto aos pinheiros): a serra ganha textura
	for i, pk in peaks do
		if pk.d == 1 and i % 4 == 1 then
			local a, dist = i * 2.4 + math.pi, 3.4
			local ys = pk.h - RB + math.sqrt(RB * RB - dist * dist)
			local x, z = pk.p.X + math.cos(a) * dist, pk.p.Z + math.sin(a) * dist
			local col = if i % 3 == 0 then "#8c887d" elseif i % 3 == 1 then "#94897a" else "#7f8487"
			B.part(m, Vector3.new(3.2, 2.4, 2.6), CFrame.new(x, ys + 0.2, z) * CFrame.Angles(0.3, a, 0.25), col, Enum.Material.Slate)
			B.part(m, Vector3.new(1.9, 1.6, 1.7), CFrame.new(x + math.cos(a + 1.2) * 2.2, ys - 0.1, z + math.sin(a + 1.2) * 2.2) * CFrame.Angles(-0.2, a * 2, 0.3), col, Enum.Material.Slate).CastShadow = false
		end
	end
	-- ---------- detalhes do continente (quase tudo em terreno: não pesa no celular) ----------
	local rnd = U.rng(seed + 77)
	local function tileT(x: number, y: number): number
		local row = grid[y]
		local cell = row and row[x]
		return cell and cell.t or 3
	end
	local function onLand(px: number, pz: number): boolean
		local tx, ty = math.floor((px - O.X) / WT), math.floor((pz - O.Z) / WT)
		local t = tileT(tx, ty)
		return t == 0 or t == 1 or t == 2
	end
	-- estradas de terra: Capital → Fortes → borda do mapa, com postes de telégrafo
	local roadSegs: { { Vector3 } } = {} -- (o cenário liga as estradinhas dos vilarejos nelas)
	local function road(a: Vector3, b: Vector3, poles: boolean)
		table.insert(roadSegs, { a, b })
		local d = b - a
		local len = d.Magnitude
		local steps = math.max(1, math.floor(len / 12))
		for i = 0, steps - 1 do
			local p1 = a + d * (i / steps)
			local p2 = a + d * ((i + 1) / steps)
			local mid = (p1 + p2) / 2
			if not onLand(mid.X, mid.Z) and (onLand(p1.X, p1.Z) or onLand(p2.X, p2.Z)) then
				-- ponte de madeira onde a estrada cruza um rio
				B.part(m, Vector3.new(5, 0.6, (p2 - p1).Magnitude + 1), CFrame.lookAt(Vector3.new(mid.X, 0.35, mid.Z), Vector3.new(p2.X, 0.35, p2.Z)), "#7a5a36", Enum.Material.WoodPlanks)
			elseif onLand(mid.X, mid.Z) then
				terrain:FillBlock(CFrame.lookAt(Vector3.new(mid.X, -1.9, mid.Z), Vector3.new(p2.X, -1.9, p2.Z)), Vector3.new(5, 4.2, (p2 - p1).Magnitude + 1), Enum.Material.Ground)
				if poles and i % 3 == 1 then
					local side = d.Unit:Cross(Vector3.yAxis) * 4.5
					local pp = mid + side
					B.cyl(m, 0.35, 6, pp.X, 0, pp.Z, "#5a4128", Enum.Material.Wood)
					B.box(m, 2, 0.25, 0.25, pp.X, 5.4, pp.Z, "#5a4128", Enum.Material.Wood, math.atan2(d.X, d.Z) + math.pi / 2)
				end
			end
		end
	end
	local function fortPos(f): Vector3
		return O + Vector3.new((N / 2 + f.dx + 0.5) * WT, 0, (N / 2 + f.dy + 0.5) * WT)
	end
	local cap = center + Vector3.new(WT / 2, 0, WT / 2)
	for _, f in Data.FORTS do
		if not f.capital then
			local fp = fortPos(f)
			road(cap, fp, true)
			local dir = Vector3.new(f.dx, 0, f.dy).Unit
			road(fp, fp + dir * ((N / 2 - 12) - math.max(math.abs(f.dx), math.abs(f.dy))) * WT, false)
		end
	end
	-- anel de estrada ligando os Fortes
	local forts = {}
	for _, f in Data.FORTS do
		if not f.capital then
			table.insert(forts, fortPos(f))
		end
	end
	table.sort(forts, function(a, b)
		return math.atan2(a.Z - cap.Z, a.X - cap.X) < math.atan2(b.Z - cap.Z, b.X - cap.X)
	end)
	for i = 1, #forts do
		road(forts[i], forts[i % #forts + 1], false)
	end
	-- caminhões de suprimento indo e voltando entre a Capital e os Fortes (do lado direito da estrada)
	for i, fpos in forts do
		local dir = (fpos - cap).Unit
		local side = dir:Cross(Vector3.yAxis) * 1.4
		local a, b = cap + dir * 48, fpos - dir * 32
		local tr = B.truck(m, if i % 2 == 0 then "#5a6a3e" else "#6b5a3a", if i % 2 == 0 then "tank" else nil)
		for _, d in tr:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanQuery = false
			end
		end
		tr:SetAttribute("Movel", true)
		tr:PivotTo(CFrame.new(a + side))
		Anim.path(tr, { a + side, b + side, b - side, a - side }, 9, 0, i * 37)
	end
	-- trincheiras em zigue-zague diante de cada Forte
	for _, f in Data.FORTS do
		if not f.capital then
			local fp = fortPos(f)
			local out = Vector3.new(f.dx, 0, f.dy).Unit
			local side = out:Cross(Vector3.yAxis)
			local base = fp - out * 32
			for k = -3, 2 do
				local a = base + side * (k * 9) + out * ((k % 2 == 0) and 2 or -2)
				local b = base + side * ((k + 1) * 9) + out * ((k % 2 == 0) and -2 or 2)
				local mid = (a + b) / 2
				if onLand(mid.X, mid.Z) then
					terrain:FillBlock(CFrame.lookAt(Vector3.new(mid.X, -2.2, mid.Z), Vector3.new(b.X, -2.2, b.Z)), Vector3.new(4, 4.6, (b - a).Magnitude + 1), Enum.Material.Mud)
				end
			end
		end
	end
	-- crateras de artilharia espalhadas
	local craters = 0
	for _ = 1, math.floor(400 * Data.MAP_K) do
		if craters >= 70 * Data.MAP_K then
			break
		end
		local x, y = math.floor(rnd() * N), math.floor(rnd() * N)
		if tileT(x, y) == 0 then
			local p = O + Vector3.new((x + rnd()) * WT, 0, (y + rnd()) * WT)
			terrain:FillBall(Vector3.new(p.X, -2.6, p.Z), 2.8 + rnd() * 1.4, Enum.Material.Mud)
			craters += 1
		end
	end
	-- vilarejos (posições vindas do jogo: o servidor sabe onde ficam): casinhas, igreja e plantação
	local ROOFS = { "#c0432f", "#2f6fb0", "#d0702a", "#4a8a4a" }
	local WALLS = { "#f2e6c8", "#f5d9b8", "#e8eef2", "#f3e2a8" }
	for _, v in G.villages(seed) do
		local p = World.tilePos(v.x, v.y)
		-- modelo do Blender do vilarejo (quando já foi enviado); senão as casinhas por código
		local vm = Models3D.place("mapa_village", CFrame.new(p.X, 0, p.Z), 24) -- sem girar: o canto do mastro (x+9) fica livre
		if vm then
			vm.Parent = m
			continue
		end
		for h = 0, 3 do
			local hx, hz = p.X + (h - 1.5) * 5.2, p.Z + (h % 2) * 4.5 - 2
			local rot = (h % 2) * math.pi / 2
			B.box(m, 3.6, 2.6, 3, hx, 0, hz, WALLS[(h + v.id * 3) % #WALLS + 1], Enum.Material.SmoothPlastic, rot)
			-- porta de madeira e vigas escuras (enxaimel)
			B.box(m, 0.9, 1.5, 0.1, hx - math.sin(rot) * 1.52, 0, hz - math.cos(rot) * 1.52, "#7a4a2a", Enum.Material.Wood, rot)
			B.box(m, 3.7, 0.22, 3.1, hx, 2.45, hz, "#6b4a32", Enum.Material.Wood, rot).CastShadow = false
			B.gable(m, 3.6, 3, hx, 2.6, hz, ROOFS[(h + v.id) % #ROOFS + 1], Enum.Material.Slate, rot)
			local chim = B.box(m, 0.6, 1.6, 0.6, hx + 1, 3.4, hz, "#6b5a4a", Enum.Material.Brick)
			if h == 1 and not Anim.lite then
				-- fumaça da lareira subindo de uma casa de cada vilarejo
				local sm = Instance.new("Smoke")
				sm.Color = Color3.fromHex("#dcd8d0")
				sm.Opacity = 0.12
				sm.RiseVelocity = 2.4
				sm.Size = 1.3
				sm.Parent = chim
			end
			-- janelas que acendem à noite
			local wx, wz = math.sin(rot) * 1.52, math.cos(rot) * 1.52
			for _, k in { -0.8, 0.8 } do
				local ox, oz = math.cos(rot) * k, -math.sin(rot) * k
				B.lit(B.box(m, 0.7, 0.8, 0.1, hx + wx + ox, 1, hz + wz + oz, "#3a4a5a", Enum.Material.Glass, rot))
			end
		end
		-- igreja com torre pontuda (marco de cada vilarejo europeu)
		local cx, cz = p.X - 1, p.Z - 9
		B.box(m, 4.2, 4, 6, cx, 0, cz, "#f4efe2", Enum.Material.SmoothPlastic)
		B.gable(m, 4.2, 6, cx, 4, cz, "#3e6fa8", Enum.Material.Slate)
		B.box(m, 2.4, 7, 2.4, cx, 0, cz - 3.6, "#f4efe2", Enum.Material.SmoothPlastic)
		B.lit(B.box(m, 1.2, 1.2, 0.1, cx, 4.6, cz - 4.82, "#ffd86a", Enum.Material.Glass)) -- rosácea
		for k, w in { 2.0, 1.5, 1.0, 0.55 } do
			B.box(m, w, 1, w, cx, 6 + k, cz - 3.6, "#3e6fa8", Enum.Material.Slate, math.pi / 4)
		end
		B.box(m, 0.15, 1.4, 0.15, cx, 11, cz - 3.6, "#e2b33a", Enum.Material.Metal)
		B.ball(m, 0.5, cx, 12.4, cz - 3.6, "#e2b33a", Enum.Material.Metal)
		-- poço e plantação
		B.cyl(m, 1.4, 1, p.X + 6, 0, p.Z - 7, "#8a8578", Enum.Material.Cobblestone)
		terrain:FillBlock(CFrame.new(p.X + 1, -2, p.Z + 9), Vector3.new(16, 4.3, 6), Enum.Material.LeafyGrass)
		for r = 0, 2 do
			B.box(m, 14, 0.3, 0.8, p.X + 1, 0, p.Z + 7.5 + r * 1.6, "#d4b04a", Enum.Material.Grass)
		end
	end
	-- cenário vivo: bosques, plantações, moinhos, carcaças, arame farpado e aviões de patrulha
	local fl = {}
	for _, f in Data.FORTS do
		if not f.capital then
			table.insert(fl, { pos = fortPos(f), out = Vector3.new(f.dx, 0, f.dy).Unit })
		end
	end
	table.clear(treeAt)
	table.clear(cleared)
	-- camada fina: o WorldDecor põe nela o que só vale a pena de perto (vira pedaços pequenos lá embaixo)
	local fine = Instance.new("Model")
	fine.Name = "Fino"
	WorldDecor(m, { grid = grid, N = N, O = O, WT = WT, seed = seed, villages = G.villages(seed), forts = fl, cap = cap, size = size, busy = busy, trees = treeAt, terrain = terrain, roads = roadSegs, fine = fine, lite = Anim.lite })
	-- cachoeiras: onde a serra encontra um lago ou rio, um paredão de rocha com a água caindo,
	-- riscos de espuma descendo e a névoa branca no pé
	local falls, fallAt = 0, {}
	for _, pk in peaks do
		if falls >= 6 * Data.MAP_K then
			break
		end
		if pk.d == 1 and pk.v > 0.35 then
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local wx, wy = pk.x + d[1], pk.y + d[2]
				local far = true
				for _, q in fallAt do
					if math.abs(q[1] - pk.x) + math.abs(q[2] - pk.y) < 30 then
						far = false
					end
				end
				-- água dos dois lados do pé da cachoeira (não numa quina de margem)
				if far and cellT(wx, wy) == 3 and cellT(wx + d[1], wy + d[2]) == 3 and wx > 1 and wy > 1 and wx < N - 2 and wy < N - 2 then
					falls += 1
					table.insert(fallAt, { pk.x, pk.y })
					local dir = Vector3.new(d[1], 0, d[2])
					local H = math.max(7, pk.h - 3)
					local edge = pk.p + dir * (WT / 2)
					-- abre o pé da serra na frente (a encosta redonda avança sobre a água) e enche de água
					local front = CFrame.lookAt(edge + dir * 3, edge + dir * 4)
					terrain:FillBlock(front + Vector3.new(0, (H + 4) / 2, 0), Vector3.new(WT * 0.9, H + 4, 6), Enum.Material.Air)
					terrain:FillBlock(front + Vector3.new(0, -4.5, 0), Vector3.new(WT * 0.9, 9, 6), Enum.Material.Water)
					-- paredão de rocha (terreno) atrás da água
					terrain:FillBlock(CFrame.lookAt(edge - dir * 2.2 + Vector3.new(0, H / 2 - 1, 0), edge + Vector3.new(0, H / 2 - 1, 0)), Vector3.new(WT * 0.8, H + 2, 4.4), Enum.Material.Rock)
					-- o paredão também em peças (o terreno tem voxels de 4 studs e arredonda o degrau):
					-- blocos de pedra facetados atrás e dos lados da queda
					edge += dir * 1.6
					local face = CFrame.lookAt(edge, edge + dir)
					for k, rb in { { 0, 6.2, 3.4, 0, 0 }, { -3.6, 4.6, 3, 0.35, -0.12 }, { 3.6, 4.6, 3, -0.4, 0.1 } } do
						local hh = if k == 1 then H + 1.4 else H * 0.8
						local rock = B.part(m, Vector3.new(rb[2], hh, rb[3]), face * CFrame.new(rb[1], hh / 2 - 0.8, 1.6 + math.abs(rb[1]) * 0.15) * CFrame.Angles(rb[5], rb[4], 0), if k == 1 then "#7d7a72" else "#8e8a80", Enum.Material.Slate)
						rock.CanQuery = false
					end
					-- musgo e moitas no alto do paredão
					for k = -1, 1, 2 do
						B.part(m, Vector3.new(3.2, 3.2, 3.2), face * CFrame.new(k * 1.6, H + 0.6, 1.8), "#5f8f3c", Enum.Material.Grass, Enum.PartType.Ball).CastShadow = false
					end
					local sheet = B.part(m, Vector3.new(4.2, H, 0.4), face * CFrame.new(0, H / 2, -0.3), "#8fd4ee", Enum.Material.SmoothPlastic)
					sheet.Name = "Cachoeira"
					sheet.Transparency = 0.18
					sheet.CastShadow = false
					sheet.CanQuery = false
					-- borda branca no alto e riscos de espuma descendo
					local lip = B.part(m, Vector3.new(4.6, 0.6, 0.9), face * CFrame.new(0, H, -0.2), "#f2fbff", Enum.Material.SmoothPlastic)
					lip.CastShadow = false
					for k = 0, 2 do
						local streak = B.part(m, Vector3.new(0.5, 2.4, 0.2), face * CFrame.new((k - 1) * 1.3, H / 2, -0.6), "#ffffff", Enum.Material.SmoothPlastic)
						streak.Transparency = 0.15
						streak.CastShadow = false
						streak.CanQuery = false
						local sx, off = (k - 1) * 1.3 + (k % 2) * 0.3, k * H / 3
						Anim.add(streak, function(t: number): CFrame
							local yy = H - 1.2 - ((t * 7 + off) % (H - 2.2))
							return face * CFrame.new(sx, yy, -0.6)
						end)
					end
					-- espuma e névoa no pé, pulsando
					local pool = face * CFrame.new(0, 0.1, -2.6)
					for k = 0, 1 do
						local md = 3.4 - k * 1.2
						local mist = B.part(m, Vector3.new(md, md, md), pool * CFrame.new((k - 0.5) * 1.8, -md * 0.25 + k * 0.6, k * 0.4), "#ffffff", Enum.Material.SmoothPlastic, Enum.PartType.Ball)
						mist.Transparency = 0.45 + k * 0.2
						mist.CastShadow = false
						mist.CanQuery = false
						local m0 = mist.CFrame
						Anim.add(mist, function(t: number): CFrame
							local sc = math.sin(t * 2.6 + k * 1.7) * 0.18
							return m0 * CFrame.new(0, sc, 0)
						end)
					end
					break
				end
			end
		end
	end
	-- nuvens fofas de desenho passando (com sombra andando pelo chão); não bloqueiam toques
	local W = size + 160
	for _ = 1, math.floor(9 * Data.MAP_K) do
		local cx0, cz = rnd() * W, rnd() * size
		-- acima da câmera no zoom normal (só a sombra passa pelo chão); afastando o zoom, elas aparecem
		local y = 205 + rnd() * 30
		local speed = 3 + rnd() * 2.5
		for _, pf in Art.cloud(m, 0.85 + rnd() * 0.5) do
			local off, rot = pf.off, pf.rot
			pf.p:SetAttribute("Movel", true)
			Anim.add(pf.p, function(t: number)
				local x = (cx0 + t * speed) % W - 80
				return CFrame.new(O.X + x + off.X, y + off.Y, O.Z + cz + off.Z) * rot
			end)
		end
	end
	-- anéis dos setores (Capital e Fortes)
	for ri, r in { 9 * Data.MAP_K, 18 * Data.MAP_K } do
		local segs = math.floor((ri == 1 and 24 or 40) * Data.MAP_K)
		for i = 0, segs - 1 do
			local a = i / segs * math.pi * 2
			local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * r * WT
			local tt = tileT(math.floor((p.X - O.X) / WT), math.floor((p.Z - O.Z) / WT))
			if tt == 3 or tt == 4 then
				continue -- o tracejado não passa por cima de lagos e serras
			end
			-- faixa dourada contínua (fronteira do setor, não tracejado de estrada) e um marco de pedra
			-- com ponta dourada a cada 5 trechos
			local seg = B.part(m, Vector3.new(0.7, 0.16, 2 * math.pi * r * WT / segs * 1.02), CFrame.lookAt(p, center) * CFrame.Angles(0, math.pi / 2, 0) + Vector3.new(0, 0.22, 0), "#f0c65a", Enum.Material.Neon)
			seg.Transparency = 0.45
			seg.CastShadow = false
			if i % 5 == 0 then
				B.part(m, Vector3.new(1.1, 2.4, 1.1), CFrame.new(p + Vector3.new(0, 1.2, 0)), "#cfc6b0", Enum.Material.Slate)
				B.part(m, Vector3.new(0.9, 0.9, 0.9), CFrame.new(p + Vector3.new(0, 2.75, 0)), "#e8bd4a", Enum.Material.Metal, Enum.PartType.Ball).CastShadow = false
			end
		end
	end
	-- cenário em pedaços de 16×16 quadrados: só os perto da câmera ficam montados (celular aguenta o mapa grande)
	decorChunks = {}
	local CH = 16 * WT
	local byKey: { [number]: any } = {}
	for _, ch in m:GetChildren() do
		if ch:GetAttribute("Movel") then
			continue
		end
		local pos: Vector3? = nil
		if ch:IsA("BasePart") then
			pos = ch.Position
		elseif ch:IsA("Model") then
			pos = ch:GetPivot().Position
		end
		if pos then
			local kx, kz = math.floor((pos.X - O.X) / CH), math.floor((pos.Z - O.Z) / CH)
			local key = (kz + 10) * 1000 + kx + 10
			local c = byKey[key]
			if not c then
				local cm = Instance.new("Model")
				cm.Name = "Pedaco"
				cm.Parent = m
				c = { model = cm, at = O + Vector3.new((kx + 0.5) * CH, 0, (kz + 0.5) * CH), shown = true }
				byKey[key] = c
				table.insert(decorChunks, c)
			end
			ch.Parent = c.model
		end
	end
	-- camada fina em pedaços de 8×8 quadrados (raio menor: só aparecem com o zoom perto)
	fineChunks = {}
	local CHF = 8 * WT
	local byKeyF: { [number]: any } = {}
	for _, ch in fine:GetChildren() do
		local pos: Vector3? = nil
		if ch:IsA("BasePart") then
			pos = ch.Position
		elseif ch:IsA("Model") then
			pos = ch:GetPivot().Position
		end
		if pos then
			local kx, kz = math.floor((pos.X - O.X) / CHF), math.floor((pos.Z - O.Z) / CHF)
			local key = (kz + 10) * 1000 + kx + 10
			local c = byKeyF[key]
			if not c then
				local cm = Instance.new("Model")
				cm.Name = "Fino"
				cm.Parent = m
				c = { model = cm, at = O + Vector3.new((kx + 0.5) * CHF, 0, (kz + 0.5) * CHF), shown = true }
				byKeyF[key] = c
				table.insert(fineChunks, c)
			end
			ch.Parent = c.model
		end
	end
	fine:Destroy()
	decorParent = m
	m.Parent = root
	builtSeed = seed
end
-- acha um enfeite do cenário pelo nome, mesmo num pedaço escondido (fotos de teste e atalhos)
-- (com "ok", o primeiro que passar no teste)
function World.findDecor(name: string, ok: ((Instance) -> boolean)?): Instance?
	for _, c in decorChunks do
		if ok then
			for _, f in c.model:GetChildren() do
				if f.Name == name and ok(f) then
					return f
				end
			end
		else
			local f = c.model:FindFirstChild(name)
			if f then
				return f
			end
		end
	end
	return nil
end
-- mostra só os pedaços do cenário perto do ponto que a câmera olha
cullDecor = function(f: Vector3, h: number): ()
	local r = math.clamp(h * 2.0, 260, 900) + 8 * WT * 1.42
	for _, c in decorChunks do
		local want = (c.at.X - f.X) ^ 2 + (c.at.Z - f.Z) ^ 2 < r * r
		if want ~= c.shown then
			c.shown = want
			c.model.Parent = if want then decorParent else nil
		end
	end
	-- (no zoom bem afastado os detalhes finos nem aparecem na tela: some tudo e o celular respira)
	local rf = if h < 340 then math.clamp(h * 1.7, 220, 480) + 4 * WT * 1.42 else 0
	for _, c in fineChunks do
		local want = (c.at.X - f.X) ^ 2 + (c.at.Z - f.Z) ^ 2 < rf * rf
		if want ~= c.shown then
			c.shown = want
			c.model.Parent = if want then decorParent else nil
		end
	end
end

-- ---------- modelos dos objetos ----------
-- todos os rótulos do mapa (somem junto quando você volta para a base)
local allLabels: { [BillboardGui]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local mapVisible = true
function World.trackLabel(b: BillboardGui)
	allLabels[b] = true
	b.Enabled = mapVisible
end
local function label(adornee: BasePart, text: string, color: string, offY: number, w: number?)
	local b = Instance.new("BillboardGui")
	allLabels[b] = true
	b.Enabled = mapVisible
	b.Adornee = adornee
	-- largura pelo tamanho do nome (nomes longos não são cortados; traduções podem ser maiores)
	b.Size = UDim2.fromOffset(math.max(w or 0, math.clamp(math.floor((utf8.len(text) or #text) * 7.6 + 30), 100, 260)), 24)
	b.StudsOffsetWorldSpace = Vector3.new(0, offY, 0)
	b.LightInfluence = 0
	b.MaxDistance = 500
	b.ResetOnSpawn = false
	-- plaquinha escura translúcida com fio dourado e texto claro com contorno: lê bem sobre a grama e a água
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = Color3.fromHex("#0d1a24")
	l.BackgroundTransparency = 0.35
	l.Text = text
	l.TextColor3 = Color3.fromHex(color)
	l.TextStrokeColor3 = Color3.fromHex("#05080f")
	l.TextStrokeTransparency = 0.35
	l.Font = Enum.Font.BuilderSansBold
	l.TextSize = 13
	l.TextScaled = false
	l.Parent = b
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = l
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#e9b949")
	st.Thickness = 1
	st.Transparency = 0.55
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = l
	b.Parent = gui
	return b, l
end

-- bandeirinha azul com o nível, colada à esquerda do nome (como nos jogos de estratégia)
local function levelFlag(l: TextLabel, lvl: number)
	-- abre espaço à esquerda para a bandeirinha não cobrir a primeira letra
	if not l:FindFirstChildOfClass("UIPadding") then
		local pd = Instance.new("UIPadding")
		pd.PaddingLeft = UDim.new(0, 10)
		pd.Parent = l
	end
	local f = Instance.new("TextLabel")
	f.Name = "Nivel"
	f.AnchorPoint = Vector2.new(1, 0.5)
	f.Position = UDim2.new(0, 4, 0.5, 0)
	f.Size = UDim2.fromOffset(28, 22)
	f.Rotation = -6
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.Text = tostring(lvl)
	f.TextColor3 = Color3.new(1, 1, 1)
	f.TextStrokeTransparency = 0.35
	f.TextStrokeColor3 = Color3.fromHex("#0d2244")
	f.Font = Enum.Font.Oswald
	f.TextSize = 15
	f.ZIndex = 2
	f.Parent = l
	local gr = Instance.new("UIGradient")
	gr.Rotation = 90
	gr.Color = ColorSequence.new(Color3.fromHex("#3f8ee0"), Color3.fromHex("#1d4f9a"))
	gr.Parent = f
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 4)
	cr.Parent = f
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#0d2244")
	st.Thickness = 1.4
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = f
end

local M = Enum.Material
local KIND = {}
-- modelo do Blender (quando já foi enviado ao Roblox): centro da base em p, cabendo em "largura" studs.
-- Devolve true se colocou; senão quem chamou monta as peças por código.
local blenderTop = 0 -- altura (acima do chão) do último modelo colocado
-- telhado: pinta as peças desse material (ex.: "ardosia") na cor do dono
local function blender(m: Instance, nome: string, p: Vector3, largura: number, rot: number?, telhado: string?, cor: string?): boolean
	local mdl = Models3D.place(nome, CFrame.new(p.X, B.lift, p.Z) * CFrame.Angles(0, rot or 0, 0), largura)
	if mdl then
		if telhado and cor then
			local fim = "_" .. telhado
			for _, d in mdl:GetDescendants() do
				if d:IsA("BasePart") and string.sub(d.Name, -#fim) == fim then
					d.Color = Color3.fromHex(cor)
				end
			end
		end
		mdl.Parent = m
		local ok, ext = pcall(function()
			return mdl:GetExtentsSize()
		end)
		blenderTop = ok and ext.Y or largura * 0.4
		return true
	end
	return false
end
-- cor do dono em volta de um modelo do Blender: faixa no chão rente à muralha e bandeira no alto do centro
local function ownerMarks(m: Instance, p: Vector3, size: number, col: string, flagH: number)
	local h = size * 0.53
	for _, e in { { 0, h, size * 1.06, 0.7 }, { 0, -h, size * 1.06, 0.7 }, { h, 0, 0.7, size * 1.06 }, { -h, 0, 0.7, size * 1.06 } } do
		local f = B.box(m, e[3], 0.25, e[4], p.X + e[1], 0.05, p.Z + e[2], col, M.SmoothPlastic)
		f.CastShadow = false
	end
	B.flag(m, p.X, blenderTop * 0.7, p.Z, blenderTop * 0.3 + flagH, col)
end
World.blender = blender
KIND.node = function(m, p, o)
	if blender(m, "mapa_node_" .. tostring(o.res), p, 15) then
		return
	end
	-- fazenda, ferro-velho, petróleo, mina de ouro e jazida de Diamantes (WorldArt)
	Art.node(m, p, tostring(o.res))
end
KIND.mon = function(m, p, o)
	local kind = Data.monsterKind(o.lvl).kind
	if G.airOn(o) > 0 and AirFx then
		AirFx.craters(m, p)
	end
	-- modelo do Blender do acampamento inimigo, com o estandarte vermelho por cima
	if blender(m, "mapa_mon_" .. kind, p, kind == "colossus" and 18 or 15) then
		-- o modelo já tem o mastro vazio nestes pontos: só falta o pano vermelho
		local pole = ({ militia = { -4.8, -4.6, 7.5 }, convoy = { 4.6, -4.4, 7.5 }, bunker = { -3.5, -3.4, 7.5 }, colossus = { -5.6, -4.8, 8.5 } })[kind]
		if pole then
			Art.warBanner(m, p.X + pole[1], p.Z + pole[2], pole[3], true)
		end
		return
	end
	-- chão queimado com aro vermelho (inimigo reconhecível de longe) e o acampamento por código
	Art.camp(m, p, kind)
end
-- Trem Blindado (chefão do dia): locomotiva blindada, vagão de artilharia e vagão antiaéreo sobre os trilhos
KIND.boss = function(m, p, _o)
	-- trem blindado do Blender (comprido no eixo X), do tamanho do chefão
	if blender(m, "mapa_boss", p, 72) then
		B.flag(m, p.X + 9, blenderTop * 0.6, p.Z, blenderTop * 0.4 + 4, "#8a2a24")
		return
	end
	local base = CFrame.new(p)
	local function bx(sx: number, sy: number, sz: number, lx: number, ly: number, lz: number, col: string, mat: Enum.Material?): Part
		return B.part(m, Vector3.new(sx, sy, sz), base * CFrame.new(lx, ly + sy / 2, lz), col, mat or M.Metal)
	end
	-- peças animadas: o movimento começa depois de aumentar o modelo
	local sways: { { any } } = {}
	local ARMOR, DARK, CAMO, RED, GOLD = "#6b7a4e", "#353a2c", "#9c8456", "#b8362b", "#e2b33a"
	-- leito, dormentes e trilhos (passam do trem para os dois lados)
	bx(64, 0.4, 6.4, 0, 0, 0, "#6f6a5e", M.Slate)
	for i = -15, 15 do
		bx(0.9, 0.3, 5, i * 2.1, 0.4, 0, "#4a3a2a", M.Wood).CastShadow = false
	end
	for _, z in { -1.6, 1.6 } do
		bx(64, 0.32, 0.32, 0, 0.7, z, "#8a8a86", M.Metal).CastShadow = false
	end
	-- rodas: quatro de cada lado por vagão
	local function bogie(cx: number, len: number)
		bx(len, 0.9, 4.2, cx, 1, 0, DARK)
		for k = 0, 3 do
			local wx = cx - len / 2 + 1.4 + k * (len - 2.8) / 3
			for _, z in { -1.9, 1.9 } do
				B.cylH(m, 1.6, 0.4, base * CFrame.new(wx, 1.6, z) * CFrame.Angles(0, math.pi / 2, 0), "#1b1b1b", M.Metal)
				-- aro vermelho com cubo dourado (rodas de desenho animado)
				B.cylH(m, 1.1, 0.46, base * CFrame.new(wx, 1.6, z) * CFrame.Angles(0, math.pi / 2, 0), RED, M.SmoothPlastic).CastShadow = false
				B.cylH(m, 0.4, 0.52, base * CFrame.new(wx, 1.6, z) * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Metal).CastShadow = false
			end
		end
	end
	-- locomotiva (frente para +X)
	bogie(15, 14)
	bx(14, 0.8, 4.8, 15, 1.9, 0, DARK)
	B.cylH(m, 3.6, 9, base * CFrame.new(18, 4.5, 0), ARMOR, M.Metal)
	-- cintas vermelhas na caldeira e a porta dourada da caixa de fumaça com a estrela
	for _, x in { 15.2, 18, 20.8 } do
		B.cylH(m, 3.8, 0.4, base * CFrame.new(x, 4.5, 0), RED, M.SmoothPlastic).CastShadow = false
	end
	B.cylH(m, 3.4, 0.3, base * CFrame.new(22.55, 4.5, 0), GOLD, M.Metal).CastShadow = false
	B.cylH(m, 2.2, 0.36, base * CFrame.new(22.6, 4.5, 0), RED, M.SmoothPlastic).CastShadow = false
	B.ball(m, 1.6, 18, 6.4, 0, GOLD, M.Metal) -- domo do vapor
	bx(9, 1.6, 4.4, 18, 2.7, 0, ARMOR)
	bx(5, 5, 4.8, 10.5, 2.7, 0, ARMOR)
	bx(5.4, 0.5, 5.2, 10.5, 7.7, 0, RED)
	bx(5.6, 0.25, 5.4, 10.5, 7.5, 0, GOLD).CastShadow = false
	bx(3, 0.6, 0.1, 10.5, 5.6, 2.45, "#111111", M.SmoothPlastic)
	bx(3, 0.6, 0.1, 10.5, 5.6, -2.45, "#111111", M.SmoothPlastic)
	bx(4, 0.5, 4.9, 17, 3.2, 0, CAMO)
	-- limpa-trilhos em cunha
	B.part(m, Vector3.new(4.6, 1.6, 2.2), base * CFrame.new(23.2, 1.6, 0) * CFrame.Angles(0, -math.pi / 2, 0), RED, M.SmoothPlastic, Enum.PartType.Wedge)
	local stack = B.cyl(m, 1.3, 2.6, 0, 0, 0, DARK, M.Metal)
	stack.CFrame = base * CFrame.new(20.6, 7.4, 0) * CFrame.Angles(0, 0, math.pi / 2)
	local rim = B.cyl(m, 1.9, 0.6, 0, 0, 0, GOLD, M.Metal)
	rim.CFrame = base * CFrame.new(20.6, 8.6, 0) * CFrame.Angles(0, 0, math.pi / 2)
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(60, 58, 55)
	smoke.Opacity = 0.35
	smoke.RiseVelocity = 6
	smoke.Size = 3
	smoke.Parent = stack
	local lamp = B.part(m, Vector3.new(0.9, 0.9, 0.9), base * CFrame.new(22.7, 4.5, 0), "#ffe3a0", M.Neon, Enum.PartType.Ball)
	lamp.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("#ffd27a")
	light.Range = 18
	light.Brightness = 2
	light.Parent = lamp
	-- vagão de artilharia com canhão girando
	bogie(0, 13)
	bx(13, 0.8, 4.8, 0, 1.9, 0, DARK)
	bx(12, 2.6, 4.6, 0, 2.7, 0, ARMOR)
	bx(3.2, 0.5, 4.7, -3.5, 4.4, 0, CAMO)
	local tur = B.cyl(m, 4, 1.8, 0, 0, 0, ARMOR, M.Metal)
	tur.CFrame = base * CFrame.new(1, 6.2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	local barrel = B.cylH(m, 0.8, 8, base * CFrame.new(5.2, 6.4, 0), DARK, M.Metal)
	-- freio de boca e estrela branca na torre (giram junto com o canhão)
	local brake = B.part(m, Vector3.new(1, 1.1, 1.1), base * CFrame.new(9.3, 6.4, 0), DARK, M.Metal)
	table.insert(sways, { brake, Vector3.new(1, 6.4, 0), 0.55, 0.25, 0 })
	for _, z in { -2.02, 2.02 } do
		local star = B.part(m, Vector3.new(0.1, 1.4, 1.4), base * CFrame.new(1, 6.2, z) * CFrame.Angles(0, math.pi / 2, 0), "#f2efe4", M.SmoothPlastic, Enum.PartType.Cylinder)
		star.CastShadow = false
		table.insert(sways, { star, Vector3.new(1, 6.2, 0), 0.55, 0.25, 0 })
	end
	for _, z in { -2.33, 2.33 } do
		bx(12.1, 0.45, 0.1, 0, 4.4, z, RED, M.SmoothPlastic).CastShadow = false
		bx(12.1, 0.15, 0.12, 0, 4.95, z, GOLD).CastShadow = false
	end
	table.insert(sways, { barrel, Vector3.new(1, 6.4, 0), 0.55, 0.25, 0 })
	table.insert(sways, { tur, Vector3.new(1, 6.2, 0), 0.55, 0.25, 0 })
	-- vagão antiaéreo: sacos de areia e canhões duplos apontados para o céu
	bogie(-15, 13)
	bx(13, 0.8, 4.8, -15, 1.9, 0, DARK)
	bx(12, 1.8, 4.6, -15, 2.7, 0, ARMOR)
	for _, z in { -2.33, 2.33 } do
		bx(12.1, 0.45, 0.1, -15, 3.6, z, RED, M.SmoothPlastic).CastShadow = false
	end
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		bx(1.6, 0.8, 1, -15 + math.cos(a) * 2.2, 4.5, math.sin(a) * 1.6, "#9c8a62", M.Fabric)
	end
	for _, z in { -0.5, 0.5 } do
		local aa = B.cylH(m, 0.4, 4.2, base * CFrame.new(-14, 6.4, z) * CFrame.Angles(0, 0, math.rad(40)), DARK, M.Metal)
		table.insert(sways, { aa, Vector3.new(-15, 5.2, z), 0.8, 0.35, z })
	end
	-- fumaça de batalha no último vagão e bandeira na cabine
	local burn = bx(1, 0.4, 1, -20, 4.5, 1.4, "#2a2a2a", M.Slate)
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 6
	fire.Parent = burn
	local fp = (base * CFrame.new(9.2, 8.2, -1.6)).Position
	B.flag(m, fp.X, fp.Y, fp.Z, 4, "#8a2a24")
	-- tamanho de chefão: tudo 1,5x maior em volta do centro
	local K = 1.5
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local rel = base:ToObjectSpace(d.CFrame)
			d.Size *= K
			d.CFrame = base * CFrame.new(rel.Position * K) * rel.Rotation
		end
	end
	for _, sw in sways do
		Anim.sway(sw[1], base * CFrame.new(sw[2] * K), sw[3], sw[4], sw[5])
	end
end
KIND.ai = function(m, p, o)
	-- nações rivais: castelo na cor da nação, crescendo com o nível
	local lv = math.clamp(o.lvl or 4, 1, 25)
	local sz = WT * (2.2 + lv / 25 * 1.2)
	if blender(m, "mapa_ai", p, sz, 0, "telha", o.color or "#c0392b") then
		ownerMarks(m, p, sz, o.color or "#c0392b", 5)
		return
	end
	Art.castle(m, p, math.clamp((o.lvl or 4) * 2, 5, 25), o.color or "#c0392b", false)
end
-- Marechal do Reino na Capital: estandartes da aliança no pórtico, tapete vermelho com guarda de
-- honra, coroa dourada girando no alto da cúpula e holofotes varrendo o céu à noite
local function marshalOf(): any
	local st = World.state
	local v = st and st._titles
	return type(v) == "table" and v.marshal or nil
end
local function capitalRegalia(m, p, size: number)
	local mar = marshalOf()
	if not mar then
		return
	end
	local st = World.state
	local mine = st and mar.uid == st.uid
	local ally = st and mar.tag and mar.tag ~= "" and mar.tag == (st.alliance or "")
	local col = mine and "#b8860b" or (ally and "#2f5fa8" or "#8a1f1f")
	-- estandartes pendurados no pórtico, com franja e emblema dourados
	for _, bx in { -6, 0, 6 } do
		local tall = bx == 0 and 10 or 8.4
		local top = 12.2
		B.box(m, 2.6, tall, 0.2, p.X + bx, top - tall, p.Z + 10.1, col, M.Fabric)
		B.box(m, 2.8, 0.5, 0.26, p.X + bx, top - tall - 0.3, p.Z + 10.1, "#e9b949", M.Foil)
		for _, sx in { -1, 1 } do
			B.box(m, 0.22, tall, 0.26, p.X + bx + sx * 1.3, top - tall, p.Z + 10.1, "#e9b949", M.Foil)
		end
		local em = B.part(m, Vector3.new(0.3, 1.5, 1.5), CFrame.new(p.X + bx, top - 2.6, p.Z + 10.3) * CFrame.Angles(0, math.pi / 2, 0), "#e9b949", M.Foil, Enum.PartType.Cylinder)
		em.CastShadow = false
		if bx == 0 then
			B.ball(m, 0.7, p.X, top - 2.6, p.Z + 10.5, "#c0392b", M.Neon)
		end
	end
	-- tapete vermelho do portão ao palácio, com guarda de honra dos dois lados
	local z0, z1 = p.Z + 12, p.Z + size / 2 - 1
	local len = z1 - z0
	B.box(m, 4, 0.5, len, p.X, 0, (z0 + z1) / 2, "#9b1c1c", M.Fabric)
	for _, sx in { -1, 1 } do
		B.box(m, 0.3, 0.54, len, p.X + sx * 2.1, 0, (z0 + z1) / 2, "#e9b949", M.Foil)
		local n = math.floor(len / 5)
		for i = 1, n do
			local z = z0 + i * (len / (n + 1))
			B.soldier(m, CFrame.new(p.X + sx * 3.4, 0, z) * CFrame.Angles(0, sx * math.pi / 2, 0), mine and "#6b5a2a" or "#3d4a2c")
		end
	end
	-- a coroa: aro, cinco pontas com pérolas e rubis, girando devagar acima da bandeira
	local center = CFrame.new(p.X, 39, p.Z - 1)
	local function add(part: BasePart)
		part.CastShadow = false
		local off = center:ToObjectSpace(part.CFrame)
		Anim.add(part, function(t: number)
			return center * CFrame.new(0, math.sin(t * 1.3) * 0.6, 0) * CFrame.Angles(0, t * 0.7, 0) * off
		end)
	end
	add(B.part(m, Vector3.new(1.4, 6.4, 6.4), center * CFrame.Angles(0, 0, math.pi / 2), "#e9b949", M.Foil, Enum.PartType.Cylinder))
	add(B.part(m, Vector3.new(1.5, 5.4, 5.4), center * CFrame.Angles(0, 0, math.pi / 2), "#7a1020", M.Fabric, Enum.PartType.Cylinder))
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local ox, oz = math.cos(a) * 2.9, math.sin(a) * 2.9
		add(B.part(m, Vector3.new(0.9, 2.6, 0.9), center * CFrame.new(ox, 1.8, oz) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, math.pi / 4, 0), "#e9b949", M.Foil))
		add(B.part(m, Vector3.new(0.9, 0.9, 0.9), center * CFrame.new(ox, 3.3, oz), "#fff7e0", M.SmoothPlastic, Enum.PartType.Ball))
		local ga = a + math.pi / 5
		add(B.part(m, Vector3.new(0.8, 0.8, 0.8), center * CFrame.new(math.cos(ga) * 3.25, 0, math.sin(ga) * 3.25), i % 2 == 0 and "#e0303a" or "#2f8fe0", M.Neon, Enum.PartType.Ball))
	end
	local topo = B.part(m, Vector3.new(1.1, 1.1, 1.1), center * CFrame.new(0, 2.4, 0), "#e9b949", M.Foil, Enum.PartType.Ball)
	topo.Name = "CoroaTopo"
	add(topo)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("#ffd86b")
	light.Range = 22
	light.Brightness = 2
	light.Parent = m:FindFirstChild("CoroaTopo") or m
	-- holofotes nas torres laterais, varrendo o céu (só à noite)
	for i, sx in { -1, 1 } do
		local base = CFrame.new(p.X + sx * 13, 23.9, p.Z - 7)
		B.part(m, Vector3.new(1.6, 1.2, 1.6), base, "#3a3d40", M.Metal)
		local beam = B.part(m, Vector3.new(70, 2.2, 2.2), base * CFrame.Angles(0, 0, math.rad(62)) * CFrame.new(35, 0, 0), "#fff3c4", M.Neon, Enum.PartType.Cylinder)
		beam.CastShadow = false
		B.nightOnly(beam, 0.78)
		local off = base:ToObjectSpace(beam.CFrame)
		Anim.add(beam, function(t: number)
			return base * CFrame.Angles(0, t * 0.45 + i * math.pi, 0) * off
		end)
	end
end
-- Pódio da Fama (os 3 mais fortes do ranking em estátuas de bronze, prata e ouro) e o mastro da
-- nação que lidera a Guerra das Nações nesta semana, na praça da frente da Capital
local function fameTop()
	local st = World.state
	local list = st and st.rank and st.rank.list
	local out = {}
	if type(list) == "table" then
		for i = 1, math.min(3, #list) do
			local e = list[i]
			if type(e) == "table" then
				table.insert(out, { uid = e.uid, name = tostring(e.name or "?"), tag = e.tag })
			end
		end
	end
	return out
end
local function warLeader(): any
	local st = World.state
	local v = st and st._nwar
	if type(v) ~= "table" or type(v.t) ~= "table" then
		return nil
	end
	local r = G.nwRank(v.t)
	return (r[1] and r[1].pts > 0) and Data.NATION_BY_ID[r[1].id] or nil
end
local function statue(m: Instance, x: number, y: number, z: number, col: string, mat: Enum.Material)
	local cf = CFrame.new(x, y, z)
	B.part(m, Vector3.new(1.2, 2.2, 0.8), cf * CFrame.new(-0.35, 1.1, 0), col, mat)
	B.part(m, Vector3.new(1.2, 2.2, 0.8), cf * CFrame.new(0.35, 1.1, 0), col, mat)
	B.part(m, Vector3.new(2, 2.4, 1.1), cf * CFrame.new(0, 3.4, 0), col, mat)
	B.part(m, Vector3.new(0.6, 2.2, 0.6), cf * CFrame.new(-1.3, 3.4, 0), col, mat)
	-- braço direito erguido em continência
	B.part(m, Vector3.new(0.6, 2.2, 0.6), cf * CFrame.new(1.15, 4.4, -0.3) * CFrame.Angles(0.4, 0, -2.4), col, mat)
	B.part(m, Vector3.new(1.4, 1.4, 1.4), cf * CFrame.new(0, 5.3, 0), col, mat, Enum.PartType.Ball)
	B.part(m, Vector3.new(1.7, 0.5, 1.7), cf * CFrame.new(0, 5.9, 0), col, mat)
end
local function capitalFame(m, p, size: number)
	local top = fameTop()
	local front = p.Z + size / 2 - 11
	if #top > 0 then
		local px = p.X - 20
		local spots = { { 0, 4.2, "#e9b949", M.Foil }, { -4.6, 2.8, "#c8ccd2", M.Metal }, { 4.6, 1.6, "#b87333", M.Metal } }
		B.box(m, 15, 0.4, 6, px, 0, front, "#cfc8b4", M.Marble)
		for i, e in top do
			local sp = spots[i]
			local h = sp[2]
			local ped = B.box(m, 3.8, h, 3.8, px + sp[1], 0.4, front, "#e6dfcc", M.Marble)
			B.box(m, 4.1, 0.3, 4.1, px + sp[1], 0.4 + h, front, "#cfc8b4", M.Marble)
			statue(m, px + sp[1], 0.7 + h, front, sp[3], sp[4])
			local b, l = label(ped, (i == 1 and "🥇 " or (i == 2 and "🥈 " or "🥉 ")) .. e.name, i == 1 and "#ffe38a" or "#f3ecd6", h + 7.5, 140)
			b.MaxDistance = 220
			l.TextSize = 12
		end
	end
	local na = warLeader()
	if na then
		local fx = p.X + 30
		B.cyl(m, 3.4, 1, fx, 0, front, "#cfc8b4", M.Marble)
		B.cyl(m, 0.6, 20, fx, 1, front, "#d8d8d8", M.Metal)
		B.ball(m, 1, fx, 21.2, front, "#e9b949", M.Foil)
		local top2 = 18.4
		-- bandeira oficial da nação que lidera: pano com 6 de largura na proporção exata
		local fh = 6 / Flag.ratio(na.id)
		local f1 = B.part(m, Vector3.new(0.2, fh, 6), CFrame.new(fx, top2 + 2.2 - fh / 2, front + 3.2), na.c1, M.Fabric)
		f1.CastShadow = false
		Flag.cloth(f1, na.id)
		Anim.sway(f1, CFrame.new(fx, top2, front), 0.18, 1.8, 0.4)
		local b, l = label(f1, "🌍 Lidera a semana: " .. na.name, "#ffe38a", 4, 210)
		b.MaxDistance = 260
		l.TextSize = 12
	end
end
-- Monumento da Vitória na praça da Capital: cresce com as etapas da semana (base em degraus,
-- pedestal com placa, estátua de bronze com a bandeira, chama eterna e coroa de louros). A etapa em
-- obra ganha andaime e guindaste
local function monuStage(): number
	local st = World.state
	if not st then
		return 0
	end
	local ok, k = pcall(function()
		return G.monuStage(G.monuTotal(st))
	end)
	return ok and k or 0
end
local function capitalMonument(m, p, size: number)
	local k = monuStage()
	local x, z = p.X + 18, p.Z + size / 2 - 11
	local bronze, marble = "#b07a3a", "#e6dfcc"
	local top = 0
	local anchor
	if k >= 1 then
		anchor = B.box(m, 12, 0.8, 10, x, 0, z, "#cfc8b4", M.Marble)
		B.box(m, 10, 0.8, 8, x, 0.8, z, "#dcd5c2", M.Marble)
		B.box(m, 8, 0.8, 6, x, 1.6, z, marble, M.Marble)
		top = 2.4
	else
		-- terreno marcado: estacas e cordão
		for _, c in { { -5, -4 }, { 5, -4 }, { -5, 4 }, { 5, 4 } } do
			B.box(m, 0.3, 1.4, 0.3, x + c[1], 0, z + c[2], "#8a6a3a", M.Wood)
		end
		B.box(m, 10, 0.1, 0.1, x, 1.2, z - 4, "#e9b949", M.Fabric)
		B.box(m, 10, 0.1, 0.1, x, 1.2, z + 4, "#e9b949", M.Fabric)
		anchor = B.box(m, 2, 1.2, 0.2, x, 0.6, z + 4.6, "#c9b27a", M.Wood)
	end
	if k >= 2 then
		B.box(m, 4.4, 6, 4.4, x, top, z, marble, M.Marble)
		B.box(m, 5.2, 0.6, 5.2, x, top + 6, z, "#cfc8b4", M.Marble)
		B.box(m, 5.2, 0.5, 5.2, x, top, z, "#cfc8b4", M.Marble)
		B.box(m, 2.6, 1.6, 0.2, x, top + 2.4, z + 2.25, bronze, M.Metal)
		top += 6.6
	end
	if k >= 3 then
		statue(m, x, top, z, bronze, M.Metal)
		-- mastro na mão erguida, com a bandeira tremulando
		local px = x + 2
		B.cyl(m, 0.25, 9, px, top + 3, z - 0.3, "#8a8f96", M.Metal)
		local fl = B.part(m, Vector3.new(0.15, 1.8, 3.2), CFrame.new(px, top + 11, z + 1.4), "#b52a2a", M.Fabric)
		fl.CastShadow = false
		Anim.sway(fl, CFrame.new(px, top + 11, z - 0.3), 0.2, 2, 0.5)
		top += 6.5
	end
	if k >= 4 then
		-- chama eterna: dois braseiros na frente e a coroa de louros girando sobre a estátua
		for _, sx in { -4.4, 4.4 } do
			B.cyl(m, 1.2, 2.2, x + sx, 2.4, z + 3.4, "#55595f", M.Metal)
			B.cyl(m, 1.8, 0.4, x + sx, 4.6, z + 3.4, "#3a3d40", M.Metal)
			local base = CFrame.new(x + sx, 5.6, z + 3.4)
			local f1 = B.part(m, Vector3.new(1.2, 1.2, 1.2), base, "#ff8a2a", M.Neon, Enum.PartType.Ball)
			local f2 = B.part(m, Vector3.new(0.7, 0.7, 0.7), base * CFrame.new(0, 0.7, 0), "#ffe08a", M.Neon, Enum.PartType.Ball)
			for i, f in { f1, f2 } do
				f.CastShadow = false
				Anim.add(f, function(t: number)
					return base * CFrame.new(math.sin(t * 9 + i + sx) * 0.12, (i - 1) * 0.7 + math.abs(math.sin(t * 6 + sx)) * 0.35, 0)
				end)
			end
			local l = Instance.new("PointLight")
			l.Color = Color3.fromHex("#ffb050")
			l.Range = 14
			l.Brightness = 1.6
			l.Parent = f1
		end
		local center = CFrame.new(x, top + 0.6, z)
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			local leaf = B.part(m, Vector3.new(0.5, 0.25, 1), center * CFrame.Angles(0, a, 0) * CFrame.new(2.2, 0, 0) * CFrame.Angles(0, 0, 0.5), "#e9b949", M.Foil)
			leaf.CastShadow = false
			local off = center:ToObjectSpace(leaf.CFrame)
			Anim.add(leaf, function(t: number)
				return center * CFrame.new(0, math.sin(t * 1.4) * 0.3, 0) * CFrame.Angles(0, t * 0.6, 0) * off
			end)
		end
	elseif k < #Data.MONU_STAGES then
		-- andaime e guindaste na etapa em obra
		local h = ({ 3, 7, 8 })[k + 1] or 4
		for _, c in { { -3.4, -3.4 }, { 3.4, -3.4 }, { -3.4, 3.4 }, { 3.4, 3.4 } } do
			B.box(m, 0.25, top + h, 0.25, x + c[1], 0, z + c[2], "#c9a25a", M.Wood)
		end
		for j = 1, 2 do
			local y = (top + h) * j / 2
			B.box(m, 7, 0.2, 0.3, x, y, z - 3.4, "#c9a25a", M.Wood)
			B.box(m, 7, 0.2, 0.3, x, y, z + 3.4, "#c9a25a", M.Wood)
		end
		local cx = x - 7
		B.box(m, 0.6, top + h + 6, 0.6, cx, 0, z - 3, "#e0a020", M.Metal)
		local pivot = CFrame.new(cx, top + h + 6, z - 3)
		local arm = B.part(m, Vector3.new(9, 0.4, 0.4), pivot * CFrame.new(4, 0, 0), "#e0a020", M.Metal)
		local hook = B.part(m, Vector3.new(0.9, 0.9, 0.9), pivot * CFrame.new(7.6, -3, 0), "#9a9284", M.Concrete)
		for _, part in { arm, hook } do
			part.CastShadow = false
			local off = pivot:ToObjectSpace(part.CFrame)
			Anim.add(part, function(t: number)
				return pivot * CFrame.Angles(0, math.sin(t * 0.5) * 0.6, 0) * off * CFrame.new(0, part == hook and math.sin(t * 0.9) * 0.6 or 0, 0)
			end)
		end
	end
	local sg = Data.MONU_STAGES[k]
	local b, l = label(anchor, "🗽 Monumento da Vitória · " .. (sg and ("etapa " .. k .. "/" .. #Data.MONU_STAGES) or "em obra"), "#ffe08a", top + 10, 200)
	b.MaxDistance = 220
	l.TextSize = 12
end
-- estandarte alto na cor do dono, com braseiro aceso ao pé (na frente do portão dos Fortes)
local function fortBanner(m: Instance, x: number, z: number, h: number, col: string)
	B.cyl(m, 0.45, h, x, 0, z, "#3a2e26", Enum.Material.Wood)
	B.ball(m, 0.8, x, h + 0.3, z, "#e2b33a", Enum.Material.Metal).CastShadow = false
	local piv = CFrame.new(x, h - 1.4, z)
	local cloth = B.part(m, Vector3.new(0.18, 4.4, 3), piv * CFrame.new(0, -1.1, 1.6), col, Enum.Material.Fabric)
	local trim = B.part(m, Vector3.new(0.22, 0.55, 3), piv * CFrame.new(0, -3.4, 1.6), "#e2b33a", Enum.Material.Fabric)
	for _, q in { cloth, trim } do
		q.CastShadow = false
		Anim.sway(q, piv, 0.22, 1.8)
	end
	-- braseiro de ferro com fogo
	B.cyl(m, 1.6, 0.9, x + 1.6, 0, z + 0.8, "#3a3a36", Enum.Material.Metal)
	local coal = B.cyl(m, 1.3, 0.3, x + 1.6, 0.9, z + 0.8, "#ff8a2a", Enum.Material.Neon)
	coal.CastShadow = false
	if not Anim.lite then
		local f = Instance.new("Fire")
		f.Size = 2.2
		f.Heat = 6
		f.Color = Color3.fromHex("#ff8a2a")
		f.SecondaryColor = Color3.fromHex("#ffd36b")
		f.Parent = coal
	end
	local l = Instance.new("PointLight")
	l.Color = Color3.fromHex("#ffb35a")
	l.Range = 12
	l.Brightness = 1.3
	l.Parent = coal
end
KIND.fort = function(m, p, o)
	local size = o.capital and WT * 7 or WT * 4.4
	local col = o.owner == "you" and "#e9b949" or "#c0392b"
	-- par de estandartes com braseiros guardando a entrada (+Z), nos dois modelos
	for _, sx in { -1, 1 } do
		fortBanner(m, p.X + sx * (size * 0.22 + 2), p.Z + size / 2 + 5, if o.capital then 13 else 11, col)
	end
	-- modelo do Blender: forte ou capital, com bandeirolas na cor do dono nas torres
	if blender(m, o.capital and "mapa_capital" or "mapa_fort", p, size, 0, "telhado", col) then
		ownerMarks(m, p, size, col, o.capital and 8 or 6)
		if o.capital then
			capitalRegalia(m, p, size)
			capitalFame(m, p, size)
			capitalMonument(m, p, size)
		end
		return
	end
	-- muralha alta com ameias, torres de telhado pontudo e portaria (portão para +Z)
	Art.fortWalls(m, p, size, o.capital and 6 or 5, col, o.capital == true)
	if o.capital then
		-- palácio-castelo com pórtico, alas, torres e a grande cúpula dourada
		local ftop = Art.capitalPalace(m, p, col)
		B.flag(m, p.X, ftop - 0.4, p.Z - 1, 8, col)
		capitalRegalia(m, p, size)
		capitalFame(m, p, size)
		capitalMonument(m, p, size)
	else
		Art.fortKeep(m, p, size, col)
	end
end
-- base no mapa (sua e dos outros jogadores): cresce com o QG, em quatro estágios
--   QG 1–4 paliçada de madeira · 5–9 muralha de pedra · 10–16 fortaleza com ameias e fábrica
--   17+ cidadela com muralha dupla, cúpula, colunas, torres com cúpulas e holofotes
local baseTier = Art.tier
World.baseTier = baseTier
local function cityModel(m, p, lvl: number, col: string, mine: boolean): number
	-- modelo do Blender da faixa do QG (telhados na cor do dono); senão o castelo por código
	local tier = baseTier(lvl)
	local size = WT * (2.2 + math.min(lvl, 25) / 25 * 1.2)
	if blender(m, "mapa_base_" .. tier, p, tier == 4 and size + 6 or size + 2, 0, "telhado", col) then
		return size
	end
	return Art.castle(m, p, lvl, col, mine)
end

-- mastro com a bandeira oficial da nação do jogador, ao lado do castelo
local function nationPole(m, p: Vector3, size: number, nid: any)
	if type(nid) ~= "string" or not Data.NATION_BY_ID[nid] then
		return
	end
	local h = math.clamp(size * 1.1, 14, 26)
	local fx, fz = p.X + size * 0.55, p.Z + size * 0.3
	B.cyl(m, 0.45, h, fx, 0, fz, "#d8d8d8", M.Metal)
	B.ball(m, 0.9, fx, h + 0.2, fz, "#e9b949", M.Foil)
	-- o pano abre para +X, de frente para a câmera do mapa (que olha para -Z): a face de trás é a da frente
	local fw = 8
	local fh = fw / Flag.ratio(nid)
	local top = h - 0.4
	local f = B.part(m, Vector3.new(fw, fh, 0.16), CFrame.new(fx + 0.3 + fw / 2, top - fh / 2, fz), Flag.main(nid), M.Fabric)
	f.CastShadow = false
	Flag.cloth(f, nid, 0, 1, true)
	Anim.sway(f, CFrame.new(fx, top, fz), 0.2, 2, (p.X + p.Z) % 6)
end

KIND.pl = function(m, p, o)
	-- base de outro jogador: cresce com o QG
	local lvl = o.lvl or 1
	local col = (o.tag ~= "" and o.tag == ((World.state and World.state.alliance) or "")) and "#4f86c6" or "#8a3a2a"
	local size = cityModel(m, p, lvl, col, false)
	nationPole(m, p, size, o.nat)
	if (o.shield or 0) > G.now() then
		Art.shield(m, p, size)
	end
end
-- sua base no mapa: miniatura que cresce com o seu QG
local function homeModel(m, p, lvl: number, shielded: boolean, nid: any)
	local size = cityModel(m, p, lvl, "#3f7fd8", true)
	nationPole(m, p, size, nid)
	if shielded then
		Art.shield(m, p, size)
	end
end

type View = { model: Model, label: BillboardGui?, text: TextLabel?, key: string }
local views: { [number]: View } = {}
local homeView: View? = nil

-- vilarejos: bandeira (libertado) ou arame farpado (ainda por explorar), toque abre o painel
local vviews: { [number]: View } = {}
local function villageView(s, v): View
	local m = Instance.new("Model")
	m.Name = "Vilarejo" .. v.id
	m:SetAttribute("Tap", "vil:" .. v.id)
	local p = World.tilePos(v.x, v.y)
	local hit = B.part(m, Vector3.new(WT * 2.6, 8, WT * 2.6), CFrame.new(p + Vector3.new(0, 4, -2)), "#ffffff")
	hit.Transparency = 1
	hit.CastShadow = false
	local freed = G.villageFreed(s, v.id)
	local fx, fz = p.X + 9, p.Z - 2
	if freed then
		B.cyl(m, 0.3, 10, fx, 0, fz, "#d9d4c4", M.Metal)
		B.ball(m, 0.6, fx, 10.1, fz, "#e9b949", M.Metal)
		local flag = B.part(m, Vector3.new(0.12, 2, 3.2), CFrame.new(), "#e9b949", M.Fabric)
		flag.CastShadow = false
		local stripe = B.part(m, Vector3.new(0.14, 0.5, 3.2), CFrame.new(), "#3d7ad0", M.Fabric)
		stripe.CastShadow = false
		Anim.add(flag, function(t: number)
			return CFrame.new(fx, 8.8, fz + 1.7) * CFrame.Angles(0, math.sin(t * 2.4 + v.id) * 0.25, 0)
		end)
		Anim.add(stripe, function(t: number)
			return CFrame.new(fx, 8.8, fz + 1.7) * CFrame.Angles(0, math.sin(t * 2.4 + v.id) * 0.25, 0)
		end)
		-- fumaça saindo das chaminés (vida voltando ao vilarejo)
		for _, h in { 0, 2 } do
			local hx, hz = p.X + (h - 1.5) * 5.2 + 1, p.Z + (h % 2) * 4.5 - 2
			for j = 0, 2 do
				local puff = B.ball(m, 1, hx, 5, hz, "#d9d6cc", M.SmoothPlastic)
				puff.CastShadow = false
				puff.CanQuery = false
				Anim.add(puff, function(t: number)
					local f = ((t * 0.35) + j / 3 + h * 0.17) % 1
					puff.Transparency = 0.25 + f * 0.7
					puff.Size = Vector3.new(1, 1, 1) * (0.8 + f * 2.2)
					return CFrame.new(hx + f * 1.5, 5 + f * 6, hz - f * 0.8)
				end)
			end
		end
		-- canteiro de flores na praça
		for i = 0, 4 do
			B.ball(m, 0.9, p.X - 5 + i * 1.3, 0.3, p.Z + 4, i % 2 == 0 and "#e05a5a" or "#f3ecd6", M.Grass)
		end
	else
		-- cerca de arame farpado e placa de alerta
		for i = 0, 3 do
			local x = p.X - 9 + i * 6
			B.box(m, 0.3, 1.8, 0.3, x, 0, p.Z + 13, "#5a4128", M.Wood)
			if i < 3 then
				B.box(m, 6, 0.12, 0.12, x + 3, 1.2, p.Z + 13, "#4a4a44", M.Metal)
				B.box(m, 6, 0.12, 0.12, x + 3, 0.6, p.Z + 13, "#4a4a44", M.Metal)
			end
		end
		B.cyl(m, 0.25, 4, fx, 0, fz, "#5a4128", M.Wood)
		B.box(m, 0.2, 1.2, 2, fx, 3, fz, "#c9b27a", M.Wood)
	end
	m.Parent = objFolder
	local b, l = label(hit, (freed and "🏳️ " or "🔭 ") .. v.name .. (freed and " · libertado" or " · explorar"), freed and "#e9b949" or "#cfd6c4", 15, 200)
	return { model = m, label = b, text = l, key = tostring(freed) }
end

local function objKey(o): string
	if o.k == "fort" then
		local mar = o.capital and marshalOf()
		local extra = ""
		if o.capital then
			for _, e in fameTop() do
				extra ..= "|" .. tostring(e.uid) .. e.name
			end
			local na = warLeader()
			extra ..= "|n" .. (na and na.id or "") .. "|mo" .. monuStage()
		end
		return "fort|" .. tostring(o.owner) .. "|" .. o.lvl .. (mar and ("|m" .. tostring(mar.uid) .. tostring(mar.tag)) or "") .. extra
	end
	if o.k == "boss" then
		return "boss|" .. tostring(o.day)
	end
	if o.k == "pl" then
		return "pl|" .. o.lvl .. "|" .. tostring((o.shield or 0) > G.now()) .. "|" .. tostring(o.tag) .. "|" .. tostring(o.nat)
	end
	return o.k .. "|" .. tostring(o.lvl) .. "|" .. tostring(o.res) .. (G.airOn(o) > 0 and "|b" or "")
end
local function objText(s, o): (string, string)
	if o.k == "node" then
		return Data.RES_ICON[o.res] .. " " .. Data.NODE[o.res].name, "#f3ecd6"
	elseif o.k == "mon" then
		local bomb = G.airOn(o)
		return Data.monsterKind(o.lvl).name .. (bomb > 0 and (" · 💥 -" .. math.floor(bomb * 100 + 0.5) .. "%") or ""), "#ff8a7a"
	elseif o.k == "ai" then
		return o.name, "#ffb3a7"
	elseif o.k == "pl" then
		local ally = o.tag ~= "" and o.tag == (s.alliance or "")
		return ((o.shield or 0) > G.now() and "🛡 " or "🏰 ") .. (o.tag ~= "" and ("[" .. o.tag .. "] ") or "") .. o.name, ally and "#9cc8ff" or "#ffd0a0"
	elseif o.k == "boss" then
		return "🚂 " .. Data.BOSS_NAME .. " · chefão do dia", "#ff9a6a"
	elseif o.k == "fort" then
		local fo = U.find(Data.FORTS, function(f)
			return f.id == o.fid
		end)
		if o.owner == "you" then
			local left = (s.territory[o.fid] or 0) - G.now()
			return "★ " .. fo.name .. " · SEU (" .. U.fmtTime(left) .. ")", "#e9b949"
		end
		local mar = o.capital and marshalOf()
		if mar then
			return "👑 " .. fo.name .. " · Marechal " .. tostring(mar.name) .. ((mar.tag and mar.tag ~= "") and (" [" .. mar.tag .. "]") or ""), "#ffd98a"
		end
		return "⚔ " .. fo.name .. " · " .. o.owner, "#ffb3a7"
	end
	return "", "#ffffff"
end

local function makeObj(s, o): View
	local m = Instance.new("Model")
	m.Name = o.k .. o.id
	m:SetAttribute("Tap", "obj:" .. o.id)
	local p = World.tilePos(o.x, o.y)
	-- base invisível para facilitar o toque
	local hs = o.k == "fort" and (o.capital and 7 or 4) or (o.k == "boss" and 5) or ((o.k == "ai" or o.k == "pl") and 2.6 or 1.4)
	local hit = B.part(m, Vector3.new(WT * hs, 6, WT * hs), CFrame.new(p + Vector3.new(0, 3, 0)), "#ffffff")
	hit.Transparency = 1
	hit.CastShadow = false
	local fn = KIND[o.k]
	if fn then
		local keepLift = B.lift
		-- Fortes e chefão têm peças animadas com posição absoluta: ficam no chão de sempre
		B.setLift(keepLift + ((o.k == "fort" or o.k == "boss") and 0 or tileLift(o.x, o.y)))
		fn(m, p, o)
		B.setLift(keepLift)
	end
	m.Parent = objFolder
	local txt, col = objText(s, o)
	local offY = o.k == "fort" and (o.capital and 24 or 14) or (o.k == "boss" and 14) or ((o.k == "ai" or o.k == "pl") and 14 or 8)
	local b, l = label(hit, txt, col, offY, (o.k == "fort" or o.k == "boss") and 210 or ((o.k == "ai" or o.k == "pl") and 190 or 150))
	if o.lvl and o.k ~= "boss" then
		levelFlag(l, o.lvl)
	end
	return { model = m, label = b, text = l, key = objKey(o) }
end

local function destroyView(v: View)
	v.model:Destroy()
	if v.label then
		v.label:Destroy()
	end
end

-- ---------- Território da Aliança: bandeiras fincadas e o anel do território ----------
local fviews: { [string]: View } = {}
local FLAG_COLORS = { "#c0392b", "#8e44ad", "#d35400", "#16a085", "#b7950b", "#6d4c41", "#c2185b" }
local function tagColor(s, tag: string): string
	if tag == s.alliance then
		return "#3f7fd8"
	end
	local h = 0
	for i = 1, #tag do
		h = (h * 31 + string.byte(tag, i)) % 9973
	end
	return FLAG_COLORS[h % #FLAG_COLORS + 1]
end
local function flagView(s, f): View
	local m = Instance.new("Model")
	m.Name = "Bandeira_" .. tostring(f.tag)
	local col = tagColor(s, f.tag)
	local p = World.tilePos(f.x, f.y)
	local R = Data.FLAG_R * WT
	-- chão do território: disco translúcido e anel brilhante
	local disc = B.part(m, Vector3.new(0.2, R * 2, R * 2), CFrame.new(p + Vector3.new(0, 0.32, 0)) * CFrame.Angles(0, 0, math.pi / 2), col, M.SmoothPlastic, Enum.PartType.Cylinder)
	disc.Transparency = 0.8
	disc.CastShadow = false
	local segs = 36
	for i = 0, segs - 1 do
		local a = i / segs * math.pi * 2
		local q = p + Vector3.new(math.cos(a), 0, math.sin(a)) * R
		local seg = B.part(m, Vector3.new(1.2, 0.25, 2 * math.pi * R / segs * 0.7), CFrame.lookAt(q, p) * CFrame.Angles(0, math.pi / 2, 0) + Vector3.new(0, 0.4, 0), col, M.Neon)
		seg.Transparency = 0.35
		seg.CastShadow = false
	end
	-- marcos nos quatro cantos do anel
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + math.pi / 4
		local q = p + Vector3.new(math.cos(a), 0, math.sin(a)) * R
		B.cyl(m, 0.5, 5, q.X, 0, q.Z, "#5a4a32", M.Wood)
		local pen = B.part(m, Vector3.new(0.1, 1.4, 2), CFrame.new(q.X, 4.2, q.Z + 1), col, M.Fabric)
		Anim.sway(pen, CFrame.new(q.X, 4.2, q.Z), 0.35, 2.8, i)
	end
	-- mastro grande com o estandarte da aliança, sacos de areia e uma fogueira de vigia
	B.cyl(m, 2.6, 0.8, p.X, 0, p.Z, "#7a6a52", M.Cobblestone)
	B.cyl(m, 0.7, 20, p.X, 0.8, p.Z, "#d8d8d8", M.Metal)
	local knob = B.ball(m, 1.2, p.X, 21, p.Z, "#e9b949", M.Metal)
	knob.CastShadow = false
	local top = 17.6
	local f1 = B.part(m, Vector3.new(0.25, 5, 4.2), CFrame.new(p.X, top, p.Z + 2.2), col, M.Fabric)
	local f2 = B.part(m, Vector3.new(0.22, 4.7, 3.6), CFrame.new(p.X, top - 0.1, p.Z + 6), col, M.Fabric)
	local stripe = B.part(m, Vector3.new(0.28, 1, 4.2), CFrame.new(p.X, top, p.Z + 2.2), "#f4ecd6", M.Fabric)
	local ph = (f.x * 7 + f.y) % 6
	Anim.sway(f1, CFrame.new(p.X, top, p.Z), 0.22, 2.2, ph)
	Anim.sway(stripe, CFrame.new(p.X, top, p.Z), 0.22, 2.2, ph)
	Anim.sway(f2, CFrame.new(p.X, top, p.Z), 0.4, 2.2, ph - 0.7)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2
		B.sandbags(m, 3.4, p.X + math.cos(a) * 3.4, 0, p.Z + math.sin(a) * 3.4, a + math.pi / 2)
	end
	B.campfire(m, p.X + 6, p.Z - 4)
	B.tent(m, p.X - 7, p.Z - 5, 0.4)
	-- toque passa para o chão (abre o painel do lugar com o cartão do território)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	m.Parent = objFolder
	local mine = f.tag == s.alliance
	local b, l = label(knob, "🚩 [" .. tostring(f.tag) .. "]" .. (mine and " · sua aliança" or ""), mine and "#8fc0ff" or "#ffd0c0", 6, mine and 170 or 110)
	return { model = m, label = b, text = l, key = tostring(f.id) .. (mine and ":m" or ":o") }
end
local function flagsUpdate(s)
	local seen = {}
	for _, f in G.flagList(s) do
		local id = tostring(f.id)
		seen[id] = true
		local v = fviews[id]
		local key = id .. (f.tag == s.alliance and ":m" or ":o")
		if v and v.key ~= key then
			destroyView(v)
			v = nil
		end
		if not v then
			fviews[id] = flagView(s, f)
		end
	end
	for id, v in fviews do
		if not seen[id] then
			destroyView(v)
			fviews[id] = nil
		end
	end
end

-- ---------- só monta pontos de coleta e acampamentos perto da câmera (o mapa é grande) ----------
-- Fortes, Capital, nações rivais, bases e o trem ficam sempre montados.
local cullAt: Vector3? = nil
local cullH = 0
local function camFocus(): (Vector3, number)
	local cam = workspace.CurrentCamera
	if not cam then
		return O + Vector3.new(Data.MAP * WT / 2, 0, Data.MAP * WT / 2), 200
	end
	local cf = cam.CFrame
	local lv = cf.LookVector
	if lv.Y < -0.05 then
		return cf.Position + lv * (-cf.Position.Y / lv.Y), cf.Position.Y
	end
	return cf.Position, cf.Position.Y
end
local function cullRadius(h: number): number
	return math.clamp(h * 2.2, 260, 760)
end
local function nearCam(o, f: Vector3, r: number): boolean
	if o.k ~= "node" and o.k ~= "mon" then
		return true
	end
	local p = World.tilePos(o.x, o.y)
	return (p.X - f.X) ^ 2 + (p.Z - f.Z) ^ 2 < r * r
end
function World.update(s)
	if not s.world.objs then
		return
	end
	if builtSeed ~= s.world.seed then
		buildTerrain(s.world.seed, s.world.objs, s.world.home)
	end
	-- base transferida: remonta no lugar novo
	local shielded = (s.shieldUntil or 0) > G.now()
	local homeKey = "home:" .. s.world.home.x .. ":" .. s.world.home.y .. ":" .. G.castle(s) .. ":" .. tostring(shielded) .. ":" .. tostring(s.nation)
	if homeView and homeView.key ~= homeKey then
		homeView.model:Destroy()
		homeView = nil
	end
	if not homeView then
		local m = Instance.new("Model")
		m.Name = "MinhaBaseNoMapa"
		m:SetAttribute("Tap", "home")
		local p = World.tilePos(s.world.home.x, s.world.home.y)
		local hit = B.part(m, Vector3.new(WT * 3, 6, WT * 3), CFrame.new(p + Vector3.new(0, 3, 0)), "#ffffff")
		hit.Transparency = 1
		local keepLift = B.lift
		B.setLift(keepLift + tileLift(s.world.home.x, s.world.home.y))
		homeModel(m, p, G.castle(s), shielded, s.nation)
		B.setLift(keepLift)
		m.Parent = objFolder
		local b, l = label(hit, "🏰 " .. s.name .. " (você)", "#e9b949", 16, 170)
		homeView = { model = m, label = b, text = l, key = homeKey }
	end
	local seen = {}
	local focus, camH = camFocus()
	cullAt, cullH = focus, camH
	cullDecor(focus, camH)
	local rIn = cullRadius(camH)
	local clear: { [number]: boolean } = {}
	for _, o in s.world.objs do
		-- longe da câmera: não monta (e desmonta com uma folga, para não piscar na borda)
		if not nearCam(o, focus, views[o.id] and rIn + 80 or rIn) then
			continue
		end
		seen[o.id] = true
		local v = views[o.id]
		local key = objKey(o)
		if v and v.key ~= key then
			destroyView(v)
			v = nil
		end
		if not v then
			views[o.id] = makeObj(s, o)
		elseif o.k == "fort" and v.text then
			v.text.Text = (objText(s, o))
		end
		-- (bases de outros jogadores e nações também: chegam depois do cenário montado)
		if o.k == "node" or o.k == "mon" or o.k == "pl" or o.k == "ai" then
			for dy = -1, 1 do
				for dx = -1, 1 do
					clear[(o.y + dy) * Data.MAP + o.x + dx] = true
				end
			end
		end
	end
	-- sua base (mesmo depois de transferida para um lugar com árvores)
	for dy = -2, 2 do
		for dx = -2, 2 do
			clear[(s.world.home.y + dy) * Data.MAP + s.world.home.x + dx] = true
		end
	end
	-- clareiras: some com as árvores em volta dos pontos de coleta e acampamentos montados
	for k in clear do
		if not cleared[k] and treeAt[k] then
			cleared[k] = true
			for _, q in treeAt[k] do
				q.Transparency = 1
			end
		end
	end
	for k in cleared do
		if not clear[k] then
			cleared[k] = nil
			for _, q in treeAt[k] do
				q.Transparency = 0
			end
		end
	end
	for id, v in views do
		if not seen[id] then
			destroyView(v)
			views[id] = nil
		end
	end
	flagsUpdate(s)
	if DigFx then
		DigFx.update(s)
	end
	if EvFx then
		EvFx.update(s)
	end
	-- vilarejos
	if s.vil then
		local vseen = {}
		for _, v in G.villageList(s) do
			vseen[v.id] = true
			local cur = vviews[v.id]
			local key = tostring(G.villageFreed(s, v.id))
			if cur and cur.key ~= key then
				destroyView(cur)
				cur = nil
			end
			if not cur then
				vviews[v.id] = villageView(s, v)
			end
		end
		for id, v in vviews do
			if not vseen[id] then
				destroyView(v)
				vviews[id] = nil
			end
		end
	end
end
-- modelos do Blender chegaram depois do mapa montado: remonta o terreno (vilarejos) e os objetos
function World.reloadModels(s)
	builtSeed = nil
	if homeView then
		destroyView(homeView)
		homeView = nil
	end
	for id, v in views do
		destroyView(v)
		views[id] = nil
	end
	World.update(s)
end
function World.villagePos(id: number): Vector3?
	local s = World.state
	if not s then
		return nil
	end
	for _, v in G.villages(s.world.seed) do
		if v.id == id then
			return World.tilePos(v.x, v.y)
		end
	end
	return nil
end
-- libertação: bandeira sobe com fogos de artifício
function World.villageFx(id: number)
	local p = World.villagePos(id)
	if not p then
		return
	end
	World.ping(p)
	for i = 1, 14 do
		local a = i / 14 * math.pi * 2
		local spark = B.part(marchFolder, Vector3.new(0.8, 0.8, 0.8), CFrame.new(p + Vector3.new(0, 6, 0)), i % 3 == 0 and "#3d7ad0" or (i % 3 == 1 and "#e9b949" or "#f3ecd6"), M.Neon, Enum.PartType.Ball)
		spark.CastShadow = false
		TweenService:Create(spark, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = p + Vector3.new(math.cos(a) * 12, 18 + (i % 4) * 3, math.sin(a) * 12), Transparency = 1 }):Play()
		task.delay(1.5, function()
			spark:Destroy()
		end)
	end
end

-- ---------- efeitos de batalha ----------
World.onBoom = nil :: (() -> ())?
function World.boom(pos: Vector3)
	if World.onBoom then
		World.onBoom()
	end
	local fire = B.part(marchFolder, Vector3.new(2, 2, 2), CFrame.new(pos + Vector3.new(0, 2, 0)), "#ffb347", M.Neon, Enum.PartType.Ball)
	fire.CastShadow = false
	TweenService:Create(fire, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(14, 14, 14), Transparency = 1, Color = Color3.fromHex("#ff5a2a") }):Play()
	local smk = B.part(marchFolder, Vector3.new(4, 4, 4), CFrame.new(pos + Vector3.new(0, 3, 0)), "#5a5a5a", M.SmoothPlastic, Enum.PartType.Ball)
	smk.CastShadow = false
	smk.Transparency = 0.2
	TweenService:Create(smk, TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(16, 16, 16), Transparency = 1, Position = pos + Vector3.new(0, 12, 0) }):Play()
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		local bit = B.box(marchFolder, 0.8, 0.8, 0.8, pos.X, 1, pos.Z, "#3a3a36", M.Metal)
		TweenService:Create(bit, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos + Vector3.new(math.cos(a) * 8, 5 + (i % 3) * 2, math.sin(a) * 8), Transparency = 1 }):Play()
		task.delay(0.9, function()
			bit:Destroy()
		end)
	end
	task.delay(2.3, function()
		fire:Destroy()
		smk:Destroy()
	end)
end

-- tiroteio curto antes da explosão: traçantes dos dois lados
local function tracer(a: Vector3, b: Vector3, col: string)
	local d = b - a
	local len = d.Magnitude
	if len < 0.5 then
		return
	end
	local t = B.part(marchFolder, Vector3.new(0.18, 0.18, math.min(len, 5)), CFrame.lookAt(a, b), col, M.Neon)
	t.CastShadow = false
	t.CanQuery = false
	TweenService:Create(t, TweenInfo.new(0.22, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(b, b + d) }):Play()
	task.delay(0.25, function()
		t:Destroy()
	end)
end
function World.skirmish(from: Vector3, target: Vector3)
	local up = Vector3.new(0, 1.6, 0)
	for i = 0, 9 do
		task.delay(i * 0.13, function()
			local jit = Vector3.new(math.random() * 3 - 1.5, 0, math.random() * 3 - 1.5)
			if i % 2 == 0 then
				tracer(from + up, target + up + jit, "#ffd27a")
			else
				tracer(target + up + jit, from + up, "#ff8a5a")
			end
		end)
	end
	task.delay(1.35, function()
		World.boom(target)
	end)
end

-- ---------- marchas (posição calculada a cada quadro) ----------
type MUnit = { m: Model, x: number, z: number, ty: string, ph: number, hid: boolean? }
type MInfo = { units: { MUnit }, rest: Model, flag: Part, bb: BillboardGui?, st: TextLabel?, hpF: Frame?, rgF: Frame?, stAt: number?, headIn: boolean? }
type MView = { model: Model, line: Part, kind: string, phase: string?, info: MInfo?, dots: { Part }?, dustAt: number?, lastP: Vector3?, look: CFrame?, camp: Model?, sel: Part?, ty: string? }
local mviews: { [number]: MView } = {}
-- coluna em marcha: mostra a mistura real de tropas (infantaria, artilharia, tanques)
local MSC = 1.45 -- tropas em marcha um pouco maiores que na base, para ler bem no mapa
local function marchModel(enemy: boolean, troops: { [string]: number }?, mascot: string?, form: string?): (Model, MInfo)
	local m = Instance.new("Model")
	local rest = Instance.new("Model")
	rest.Name = "Bandeira"
	rest.Parent = m
	local units: { MUnit } = {}
	local cnt = { inf = 0, art = 0, tnk = 0 }
	local total = 0
	for k, v in troops or {} do
		local ty = string.sub(k, 1, 3)
		if cnt[ty] then
			cnt[ty] += v
			total += v
		end
	end
	if total <= 0 then
		cnt, total = { inf = 1, art = 0, tnk = 1 }, 2
	end
	-- até 7 unidades na coluna, proporcional (pelo menos 1 do tipo principal)
	local slots = math.clamp(math.floor(math.log10(total + 1) * 2.2), 3, 7)
	local list = {}
	for _, ty in { "tnk", "art", "inf" } do
		local n = math.floor(slots * cnt[ty] / total + 0.5)
		if cnt[ty] > 0 and n == 0 and cnt[ty] / total > 0.15 then
			n = 1
		end
		for _ = 1, n do
			table.insert(list, ty)
		end
	end
	if #list == 0 then
		table.insert(list, "inf")
	end
	-- modelos reais das tropas (do maior nível presente); a cor do time vai na faixa do chão e na bandeira
	local tier = 1
	for k, v in troops or {} do
		if v > 0 then
			tier = math.max(tier, math.clamp(tonumber(string.sub(k, 4, 4)) or 1, 1, 3))
		end
	end
	local team = enemy and "#c8322b" or "#3d7ad0"
	local x = 0
	local zMax = 0
	if form == "cunha" or form == "ourico" or form == "pinca" then
		-- a coluna se arruma no formato da formação (a frente aponta para +X)
		for i, ty in list do
			local px, pz
			if form == "cunha" then
				local rank = math.floor(i / 2)
				px, pz = -rank * 4.4, (i == 1 and 0 or (i % 2 == 0 and 1 or -1) * rank * 3.6)
			elseif form == "ourico" then
				local row = math.floor((i - 1) / 2)
				px, pz = -row * 5, ((i - 1) % 2 == 0 and 1.9 or -1.9)
			else
				local k = math.floor((i - 1) / 2)
				px, pz = -k * 4.6 + (k == 0 and 1.5 or 0), ((i - 1) % 2 == 0 and 1 or -1) * (k == 0 and 5.2 or 3.4)
			end
			local u = Units.build(m, ty, tier)
			u:PivotTo(CFrame.new(px * MSC, 0, pz * MSC))
			u:ScaleTo(MSC)
			table.insert(units, { m = u, x = px * MSC, z = pz * MSC, ty = ty, ph = math.random() * 6.28 })
			x = math.min(x, px - 4.6)
			zMax = math.max(zMax, math.abs(pz))
		end
	else
		for _, ty in list do
			local u = Units.build(m, ty, tier)
			u:PivotTo(CFrame.new(x * MSC, 0, 0))
			u:ScaleTo(MSC)
			table.insert(units, { m = u, x = x * MSC, z = 0, ty = ty, ph = math.random() * 6.28 })
			x -= ty == "tnk" and 5.4 or (ty == "art" and 4.6 or 3.4)
		end
	end
	-- estandarte na frente da coluna (a cor do time fica só na bandeira: visual limpo)
	local _ = team
	local flag = B.part(rest, Vector3.new(0.12, 1.5, 2.3), CFrame.new(1, 4.6, 0.05), enemy and "#c8322b" or "#e9b949", Enum.Material.Fabric)
	flag.Name = "Flag"
	flag.CastShadow = false
	flag.CanQuery = false
	B.part(rest, Vector3.new(0.12, 4.8, 0.12), CFrame.new(1, 2.7, 1.2), "#3a3326", Enum.Material.Wood).CastShadow = false
	local tip = B.part(rest, Vector3.new(0.3, 0.3, 0.3), CFrame.new(1, 5.2, 1.2), "#e9c46a", Enum.Material.Metal, Enum.PartType.Ball)
	tip.CastShadow = false
	-- o mascote em campanha vai trotando ao lado da coluna, na frente
	if mascot and mascot ~= "" then
		local rig = Pets.build(rest, mascot)
		if rig then
			local base = CFrame.new(1.2, 0, 3.4) * CFrame.Angles(0, -math.pi / 2, 0)
			if rig.model.PrimaryPart then
				rig.model.PrimaryPart.CFrame = base
			end
			Pets.pose(rig, base, 0.35, 1, 0.25, 0)
		end
	end
	rest.WorldPivot = CFrame.new()
	rest:ScaleTo(MSC)
	m.WorldPivot = CFrame.new()
	m.Parent = marchFolder
	return m, { units = units, rest = rest, flag = flag }
end
-- nuvem de poeira (bola que cresce e some) — aparece no jogo e no visualizador
local puffs = 0
local function puff(pos: Vector3, big: boolean?)
	if puffs > 28 then
		return
	end
	puffs += 1
	local r = big and 2.4 or 1.3
	local cf = CFrame.new(pos + Vector3.new((math.random() - 0.5) * 1.4, 0.5, (math.random() - 0.5) * 1.4))
	local p = B.part(marchFolder, Vector3.new(r, r * 0.8, r), cf, "#d2c19a", Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	p.CastShadow = false
	p.CanQuery = false
	p.Transparency = 0.4
	local g = r * 2.6
	TweenService:Create(p, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(g, g * 0.7, g), Transparency = 1, CFrame = cf + Vector3.new(0, 1.4, 0) }):Play()
	task.delay(1.15, function()
		puffs -= 1
		p:Destroy()
	end)
end
World.puff = puff
-- raio do portão do castelo: dentro dele as tropas ainda estão lá dentro
local GATE = 11
local SINK = CFrame.new(0, -60, 0)
-- posiciona a coluna: cada unidade anda (balança), sai do castelo uma por uma e a bandeira tremula
local function placeMarch(v: MView, look: CFrame, now: number, moving: boolean, home: Vector3?, axis: Vector3?): Vector3?
	local info = v.info
	if not info then
		v.model:PivotTo(look)
		return nil
	end
	local rear: Vector3? = nil
	for _, u in info.units do
		local base = look * CFrame.new(u.x, 0, u.z)
		local hide = home ~= nil and axis ~= nil and (base.Position - home):Dot(axis) < GATE
		if hide then
			if u.hid ~= true then
				if u.hid == false then
					puff(base.Position, false) -- entrou no castelo
				end
				u.hid = true
				u.m:PivotTo(base * SINK)
			end
		else
			if u.hid == true then
				puff(base.Position, true) -- saiu pelo portão
			end
			u.hid = false
			local cf = base
			if moving then
				local t = now + u.ph
				if u.ty == "inf" then
					cf = base * CFrame.new(0, math.abs(math.sin(t * 9)) * 0.5, 0) * CFrame.Angles(math.sin(t * 4.5) * 0.06, 0, 0)
				elseif u.ty == "art" then
					cf = base * CFrame.new(0, math.abs(math.sin(t * 6)) * 0.14, 0) * CFrame.Angles(0, 0, math.sin(t * 6) * 0.03)
				else
					cf = base * CFrame.new(0, 0.05 + math.sin(t * 22) * 0.05, 0) * CFrame.Angles(0, 0, math.sin(t * 3) * 0.02)
				end
			end
			u.m:PivotTo(cf)
			rear = base.Position
		end
	end
	local headIn = home ~= nil and axis ~= nil and (look.Position - home):Dot(axis) < GATE
	info.headIn = headIn
	if headIn then
		info.rest:PivotTo(look * SINK)
	else
		info.rest:PivotTo(look)
		local w = math.sin(now * 3.4) * 0.32 + math.sin(now * 7.1) * 0.08
		info.flag.CFrame = look * CFrame.new(MSC, 4.6 * MSC, 1.2 * MSC) * CFrame.Angles(0, w, 0) * CFrame.new(0, 0, -1.15 * MSC)
	end
	return rear
end
-- plaquinha sobre a coluna: estado (Marchando, Atacando...), barra de vida e barra de fúria
local function statusBoard(info: MInfo)
	local b = Instance.new("BillboardGui")
	b.Adornee = info.flag
	b.Size = UDim2.fromOffset(92, 30)
	b.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
	b.LightInfluence = 0
	b.MaxDistance = 420
	b.ResetOnSpawn = false
	b.Enabled = mapVisible
	allLabels[b] = true
	local st = Instance.new("TextLabel")
	st.Size = UDim2.new(1, 0, 0, 16)
	st.BackgroundColor3 = Color3.fromHex("#0d1a24")
	st.BackgroundTransparency = 0.3
	st.TextColor3 = Color3.fromHex("#f4e7c2")
	st.TextStrokeTransparency = 0.4
	st.Font = Enum.Font.BuilderSansBold
	st.TextSize = 11
	st.Text = ""
	st.Parent = b
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 6)
	cr.Parent = st
	local function bar(y: number, color: string): Frame
		local bg = Instance.new("Frame")
		bg.Position = UDim2.fromOffset(4, y)
		bg.Size = UDim2.new(1, -8, 0, 5)
		bg.BackgroundColor3 = Color3.fromHex("#0d1a24")
		bg.BackgroundTransparency = 0.2
		bg.BorderSizePixel = 0
		bg.Parent = b
		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundColor3 = Color3.fromHex(color)
		f.BorderSizePixel = 0
		f.Parent = bg
		return f
	end
	info.hpF = bar(18, "#5fd36a")
	info.rgF = bar(24, "#ff9a2a")
	info.bb, info.st = b, st
	b.Parent = gui
end
local function updateBoard(info: MInfo?, st: any, now: number, show: boolean)
	if not info then
		return
	end
	if not info.bb then
		statusBoard(info)
	end
	local b = info.bb :: BillboardGui
	local on = show and mapVisible
	if b.Enabled ~= on then
		b.Enabled = on
	end
	-- texto e barras mudam devagar: atualiza 4x por segundo (poupa o celular)
	if not on or not st or now - (info.stAt or 0) < 0.25 then
		return
	end
	info.stAt = now
	local txt = st.state or ""
	if info.st and info.st.Text ~= txt then
		info.st.Text = txt
	end
	local hp = math.clamp(tonumber(st.hp) or 1, 0, 1)
	local rg = math.clamp(tonumber(st.rage) or 0, 0, 1)
	if info.hpF then
		info.hpF.Size = UDim2.fromScale(hp, 1)
		info.hpF.BackgroundColor3 = Color3.fromHex(hp > 0.5 and "#5fd36a" or (hp > 0.25 and "#e9c44a" or "#e0533a"))
	end
	if info.rgF then
		info.rgF.Size = UDim2.fromScale(rg, 1)
	end
end
-- pontinhos que correm pela linha da rota até o destino
local function makeDots(color: string): { Part }
	local d = {}
	for i = 1, 4 do
		local p = B.part(marchFolder, Vector3.new(0.75, 0.75, 0.75), CFrame.new(0, -60, 0), color, Enum.Material.Neon, Enum.PartType.Ball)
		p.CastShadow = false
		p.CanQuery = false
		d[i] = p
	end
	return d
end
local function moveDots(dots: { Part }?, a: Vector3, b: Vector3, now: number, show: boolean)
	if not dots then
		return
	end
	local len = (b - a).Magnitude
	for i, p in dots do
		if show and len > 4 then
			local f = (now * math.clamp(9 / len, 0.05, 0.6) + i / #dots) % 1
			p.CFrame = CFrame.new(a:Lerp(b, f) + Vector3.new(0, 0.75, 0))
		elseif p.Position.Y > -50 then
			p.CFrame = CFrame.new(0, -60, 0)
		end
	end
end
-- batedor: jipe leve com antena e luz azul
local function scoutModel(): Model
	local m = Instance.new("Model")
	B.box(m, 2.8, 0.7, 1.6, 0, 0.5, 0, "#5b6b3a", M.Metal)
	B.box(m, 1, 0.45, 1.5, 0.9, 1.2, 0, "#4a5830", M.Metal)
	B.box(m, 0.15, 0.6, 1.4, 0.35, 1.2, 0, "#9fc3e0", M.Glass)
	for _, w in { { 0.9, 0.8 }, { 0.9, -0.8 }, { -0.9, 0.8 }, { -0.9, -0.8 } } do
		B.cylH(m, 0.8, 0.35, CFrame.new(w[1], 0.4, w[2]) * CFrame.Angles(0, math.pi / 2, 0), "#1d2117")
	end
	B.box(m, 0.08, 2.2, 0.08, -1.1, 1.2, 0.6, "#2a2a2a")
	local light = B.part(m, Vector3.new(0.35, 0.35, 0.35), CFrame.new(-1.1, 3.5, 0.6), "#7fd6ff", M.Neon, Enum.PartType.Ball)
	light.CastShadow = false
	m.WorldPivot = CFrame.new()
	m.Parent = marchFolder
	return m
end
-- pulso de radar ao chegar no alvo
function World.ping(pos: Vector3)
	local ring = B.part(marchFolder, Vector3.new(0.3, 2, 2), CFrame.new(pos + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, 0, math.pi / 2), "#7fd6ff", M.Neon, Enum.PartType.Cylinder)
	ring.CastShadow = false
	ring.Transparency = 0.3
	TweenService:Create(ring, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, 26, 26), Transparency = 1 }):Play()
	task.delay(1.3, function()
		ring:Destroy()
	end)
end
-- acampamento do exército parado no campo: barraca de lona, fogueira e bandeira
World.selected = nil :: number?
local function campModel(look: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "Acampamento"
	local base = look * CFrame.new(0, 0, 5)
	local function put(size: Vector3, cf: CFrame, color: string, mat: Enum.Material?, shape: Enum.PartType?): Part
		local pt = B.part(m, size, cf, color, mat, shape)
		pt.CanQuery = false
		return pt
	end
	-- duas barracas (prisma de lona: bloco girado 45°, meio enterrado)
	for i, dx in { -3.2, 3.2 } do
		local c = base * CFrame.new(dx, 0.2, i == 1 and 0 or 1.2) * CFrame.Angles(0, 0, math.rad(45))
		put(Vector3.new(2.6, 2.6, 3.6), c, "#6f6a45", Enum.Material.Fabric)
		put(Vector3.new(0.15, 1.7, 0.1), base * CFrame.new(dx, 0.85, (i == 1 and 0 or 1.2) - 1.82), "#2c2a1c", Enum.Material.Fabric)
	end
	-- fogueira
	put(Vector3.new(0.4, 1.6, 1.6), base * CFrame.new(0, 0.15, -2.4) * CFrame.Angles(0, 0, math.pi / 2), "#4a4038", Enum.Material.Slate, Enum.PartType.Cylinder)
	local fire = put(Vector3.new(0.7, 0.9, 0.7), base * CFrame.new(0, 0.6, -2.4), "#ff9a3a", Enum.Material.Neon)
	fire.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("#ffb060")
	light.Range = 12
	light.Brightness = 1.2
	light.Parent = fire
	-- mastro com a bandeira verde de acampamento
	put(Vector3.new(0.22, 5.2, 0.22), base * CFrame.new(4.8, 2.6, -1.6), "#c9c2a8", Enum.Material.Metal)
	local f = put(Vector3.new(0.1, 1.3, 2), base * CFrame.new(4.8, 4.5, -0.6), "#2f7a3a", Enum.Material.Fabric)
	f.CastShadow = false
	m.Parent = marchFolder
	return m
end
local function lineBetween(line: Part, a: Vector3, b: Vector3)
	local d = (b - a)
	local len = math.max(0.1, d.Magnitude)
	line.Size = Vector3.new(0.32, 0.12, len)
	line.CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.6, 0), b + Vector3.new(0, 0.6, 0))
end

World.state = nil :: any
-- câmera andou bastante: monta o que entrou no raio e desmonta o que saiu
local cullClock = 0
RunService.Heartbeat:Connect(function(dt: number)
	if tqi <= #tq then
		World.flushTerrain(0.008)
	end
	cullClock += dt
	if cullClock < 0.4 then
		return
	end
	cullClock = 0
	local s = World.state
	if not s or not root.Parent or not s.world or not s.world.objs or not cullAt then
		return
	end
	local f, h = camFocus()
	if (f - cullAt).Magnitude > 60 or math.abs(h - cullH) > 40 then
		World.update(s)
	end
end)
RunService.RenderStepped:Connect(function()
	local s = World.state
	if not s or not root.Parent then
		return
	end
	local now = G.now()
	local home = World.tilePos(s.world.home.x, s.world.home.y)
	local alive = {}
	for _, m in s.marches do
		alive[m.id] = true
		local v = mviews[m.id]
		if not v then
			local line = B.part(marchFolder, Vector3.new(0.5, 0.2, 1), CFrame.new(), m.type == "gather" and "#7fd6ff" or "#e9b949", Enum.Material.Neon)
			line.CastShadow = false
			line.CanQuery = false
			line.Transparency = 0.45
			local mdl, info = marchModel(false, m.troops, s.masc and s.masc.active, m.form)
			v = { model = mdl, info = info, line = line, kind = "m", dots = makeDots(m.type == "gather" and "#bfeaff" or "#fff1b8") }
			-- acabou de sair: nuvem de poeira e toque de corneta no portão
			if m.phase == "out" and now - m.start < 1.5 then
				local tgt = World.tilePos(m.tx, m.ty)
				local dir = (tgt - home).Magnitude > 0.1 and (tgt - home).Unit or Vector3.new(1, 0, 0)
				for k = 1, 3 do
					puff(home + dir * (GATE - 2 + k), true)
				end
			end
			-- tocar no próprio exército abre as ordens (voltar, mudar de destino)
			v.model:SetAttribute("Tap", "march:" .. m.id)
			mviews[m.id] = v
		end
		local x, y = G.marchPos(s, m, now)
		local p = World.tilePos(x, y)
		local target = World.tilePos(m.tx, m.ty)
		local dest = (m.phase == "back" and home) or (m.phase == "camp" and p) or target
		-- perto do castelo: as unidades ficam escondidas lá dentro até passarem pelo portão
		local rel = p - home
		local nearHome = rel.Magnitude < GATE + 40 and (m.phase == "out" or m.phase == "back")
		local axis: Vector3? = nil
		if nearHome then
			axis = rel.Magnitude > 0.5 and rel.Unit or ((dest - home).Magnitude > 0.1 and (dest - home).Unit or nil)
		end
		local moving = v.lastP ~= nil and (p - v.lastP).Magnitude > 0.0005
		v.lastP = p
		if m.phase == "camp" then
			-- acampado: fica de frente para a base e monta a barraca
			local look = (home - p).Magnitude > 0.1 and CFrame.lookAt(p, Vector3.new(home.X, p.Y, home.Z)) or CFrame.new(p)
			placeMarch(v, look * CFrame.Angles(0, math.pi / 2, 0), now, false, nil, nil)
			if not v.camp then
				v.camp = campModel(look)
			end
		else
			local look = v.look
			if (dest - p).Magnitude > 0.1 then
				look = CFrame.lookAt(p, Vector3.new(dest.X, p.Y, dest.Z))
			elseif not look then
				look = CFrame.new(p)
			end
			v.look = look
			look = CFrame.new(p) * look.Rotation
			local rear = placeMarch(v, look * CFrame.Angles(0, math.pi / 2, 0), now, moving, nearHome and home or nil, axis)
			-- poeira levantada atrás da coluna enquanto anda
			if moving and rear and now - (v.dustAt or 0) > 0.32 then
				v.dustAt = now
				puff(rear - look.LookVector * 2.5, false)
			end
			if v.camp then
				v.camp:Destroy()
				v.camp = nil
			end
		end
		lineBetween(v.line, p, dest)
		moveDots(v.dots, p, dest, now, m.phase == "out" or m.phase == "back")
		updateBoard(v.info, G.marchStatus and G.marchStatus(s, m), now, not (v.info and v.info.headIn))
		if v.ty ~= m.type then
			v.ty = m.type
			v.line.Color = Color3.fromHex(m.type == "gather" and "#7fd6ff" or (m.type == "move" and "#9be37a" or (m.type == "icpt" and "#ff7a4a" or "#e9b949")))
		end
		-- chegou no alvo de ataque: explosão
		if v.phase == "out" and m.phase ~= "out" and m.type ~= "gather" and m.type ~= "move" and m.phase ~= "camp" then
			local dir = home - target
			World.skirmish(dir.Magnitude > 0.1 and target + dir.Unit * 6 or target + Vector3.new(6, 0, 0), target)
		end
		v.phase = m.phase
		v.line.Transparency = (m.phase == "gather" or m.phase == "camp") and 1 or 0.45
		-- exército escolhido para receber uma ordem: anel azul em volta
		if World.selected == m.id then
			if not v.sel then
				local r = B.part(marchFolder, Vector3.new(0.2, 16, 16), CFrame.new(), "#8fd0ff", Enum.Material.Neon, Enum.PartType.Cylinder)
				r.CastShadow = false
				r.Transparency = 0.45
				r.CanQuery = false
				v.sel = r
			end
			local k = 1 + 0.08 * math.sin(now * 5)
			v.sel.Size = Vector3.new(0.2, 16 * k, 16 * k)
			v.sel.CFrame = CFrame.new(p + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		elseif v.sel then
			v.sel:Destroy()
			v.sel = nil
		end
	end
	-- batedores (espionagem)
	for _, sc in s.scouts or {} do
		local id = 1e7 + sc.id
		alive[id] = true
		local v = mviews[id]
		if not v then
			local line = B.part(marchFolder, Vector3.new(0.5, 0.2, 1), CFrame.new(), "#7fd6ff", Enum.Material.Neon)
			line.CastShadow = false
			line.Transparency = 0.5
			v = { model = scoutModel(), line = line, kind = "s" }
			mviews[id] = v
		end
		local target = World.tilePos(sc.tx, sc.ty)
		local p, dest
		if sc.phase == "out" then
			p = home:Lerp(target, math.clamp((now - sc.start) / math.max(0.01, sc.arrive - sc.start), 0, 1))
			dest = target
		else
			p = target:Lerp(home, math.clamp((now - sc.arrive) / math.max(0.01, sc.backEnd - sc.arrive), 0, 1))
			dest = home
		end
		local look = (dest - p).Magnitude > 0.1 and CFrame.lookAt(p, dest) or CFrame.new(p)
		v.model:PivotTo(look * CFrame.Angles(0, math.pi / 2, 0))
		lineBetween(v.line, p, dest)
		if v.phase == "out" and sc.phase ~= "out" then
			World.ping(target)
		end
		v.phase = sc.phase
	end
	-- avião de reconhecimento rumo ao vilarejo (dá uma volta por cima dele ao chegar)
	local tr = s.vil and s.vil.trip
	if tr then
		local id = 2e7 + tr.start
		alive[id] = true
		local v = mviews[id]
		if not v then
			local line = B.part(marchFolder, Vector3.new(0.5, 0.2, 1), CFrame.new(), "#e9b949", Enum.Material.Neon)
			line.CastShadow = false
			line.Transparency = 0.6
			local pl = B.plane(marchFolder, "#7a8a5a")
			v = { model = pl, line = line, kind = "v" }
			mviews[id] = v
		end
		local target = World.tilePos(tr.x, tr.y)
		local ALT = Vector3.new(0, 22, 0)
		local p, dest
		if now < tr.arrive then
			p = home:Lerp(target, math.clamp((now - tr.start) / math.max(0.01, tr.arrive - tr.start), 0, 1))
			dest = target
		else
			local f = math.clamp((now - tr.arrive) / math.max(0.01, tr.back - tr.arrive), 0, 1)
			p = target:Lerp(home, f)
			dest = home
			-- volta curta em círculo logo depois de chegar
			local loop = math.clamp((now - tr.arrive) / 4, 0, 1)
			if loop < 1 then
				local a = loop * math.pi * 2
				local r = 10 * math.sin(loop * math.pi)
				p += Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			end
		end
		local pos = p + ALT
		local nxt = (dest - p).Magnitude > 0.5 and (dest + ALT) or (pos + Vector3.new(0, 0, -1))
		v.model:PivotTo(CFrame.lookAt(pos, nxt) * CFrame.Angles(0, 0, math.sin(now * 1.5) * 0.12))
		lineBetween(v.line, p, dest)
		local phase = now < tr.arrive and "out" or "back"
		if v.phase == "out" and phase == "back" then
			World.ping(target)
		end
		v.phase = phase
	end
	for _, inc in s.incoming do
		local id = -inc.id
		alive[id] = true
		local v = mviews[id]
		if not v then
			local line = B.part(marchFolder, Vector3.new(0.5, 0.2, 1), CFrame.new(), "#c8322b", Enum.Material.Neon)
			line.CastShadow = false
			local mdl, info = marchModel(true, inc.troops)
			v = { model = mdl, info = info, line = line, kind = "i", dots = makeDots("#ffb3a8") }
			mviews[id] = v
		end
		local f = math.clamp((now - inc.start) / math.max(0.01, inc.arrive - inc.start), 0, 1)
		local a = World.tilePos(inc.x, inc.y)
		local p = a:Lerp(home, f)
		placeMarch(v, CFrame.lookAt(p, home + Vector3.new(0.01, 0, 0)) * CFrame.Angles(0, math.pi / 2, 0), now, f < 1, nil, nil)
		lineBetween(v.line, p, home)
		moveDots(v.dots, p, home, now, f < 1)
	end
	for id, v in mviews do
		if not alive[id] then
			v.model:Destroy()
			v.line:Destroy()
			for _, d in v.dots or {} do
				d:Destroy()
			end
			if v.info and v.info.bb then
				v.info.bb:Destroy()
			end
			if v.camp then
				v.camp:Destroy()
			end
			if v.sel then
				v.sel:Destroy()
			end
			mviews[id] = nil
		end
	end
end)

function World.setVisible(on: boolean)
	root.Parent = on and workspace or nil
	mapVisible = on
	for b in allLabels do
		if b.Parent then
			b.Enabled = on
		end
	end
	for _, v in views do
		if v.label then
			v.label.Enabled = on
		end
	end
	if homeView and homeView.label then
		homeView.label.Enabled = on
	end
	for _, v in vviews do
		if v.label then
			v.label.Enabled = on
		end
	end
end
-- modelo 3D de um objeto do mapa (para a prévia girando no painel de toque)
function World.modelFor(id: number): Model?
	local v = views[id]
	return v and v.model or nil
end
function World.homeModel(): Model?
	return homeView and homeView.model or nil
end
function World.objPos(o): Vector3
	return World.tilePos(o.x, o.y)
end

-- Apoio Aéreo: esquadrilha da base até o alvo, bombas e crateras
AirFx = require(script.Parent:WaitForChild("AirFx"))(World, marchFolder)
DigFx = require(script.Parent:WaitForChild("WorldDig"))(World, objFolder)
function World.digReveal(x: number, y: number, tier: number)
	return DigFx.reveal(x, y, tier)
end
EvFx = require(script.Parent:WaitForChild("WorldEvents"))
EvFx.init(World, objFolder)
World.events = EvFx

return World
