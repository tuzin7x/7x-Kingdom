-- 7x Kingdom — mapa-múndi 3D (Capital Central, 4 Fortes, nações rivais, recursos, inimigos e marchas)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Units = require(script.Parent:WaitForChild("Units"))
local Pets = require(script.Parent:WaitForChild("Pets"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local WorldDecor = require(script.Parent:WaitForChild("WorldDecor"))
local TweenService = game:GetService("TweenService")

local World = {}
local WT = 10 -- studs por quadrado do mapa
local O = Vector3.new(3000, 0, 0)
World.WT, World.O = WT, O
local AirFx = nil :: any -- efeitos do Apoio Aéreo (carregado no fim)
local DigFx = nil :: any -- Caça ao Tesouro (carregado no fim)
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
-- grama, terra e rocha. Só árvores e anéis dos setores são peças.
local builtSeed = nil
local terrain = workspace:WaitForChild("Terrain") :: Terrain
pcall(function()
	terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromHex("#6f8f45"))
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromHex("#55803a"))
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromHex("#8f7f55"))
	terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromHex("#86847a"))
	terrain:SetMaterialColor(Enum.Material.Mud, Color3.fromHex("#6a5a3a"))
	terrain.WaterColor = Color3.fromHex("#3f6f8f")
	terrain.WaterTransparency = 0.35
	terrain.WaterWaveSize = 0.08
	terrain.WaterWaveSpeed = 6
	terrain.WaterReflectance = 0.4
end)
local MAX_TREES = 300

local function buildTerrain(seed: number, objs: { any }?, home: any?)
	local old = root:FindFirstChild("Terreno")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "Terreno"
	local N = Data.MAP
	local grid = G.terrain(seed)
	local size = N * WT
	local center = O + Vector3.new(size / 2, 0, size / 2)
	-- limpa e enche de água (o mar em volta do continente)
	terrain:FillBlock(CFrame.new(center + Vector3.new(0, 4, 0)), Vector3.new(size + 480, 40, size + 480), Enum.Material.Air)
	terrain:FillBlock(CFrame.new(center + Vector3.new(0, -4, 0)), Vector3.new(size + 480, 8, size + 480), Enum.Material.Water)
	terrain:FillBlock(CFrame.new(center + Vector3.new(0, -10, 0)), Vector3.new(size + 480, 4, size + 480), Enum.Material.Sand)
	local MAT = { [0] = Enum.Material.Grass, [1] = Enum.Material.LeafyGrass, [2] = Enum.Material.Ground }
	local trees = 0
	for y = 0, N - 1 do
		local x = 0
		while x < N do
			local t = grid[y][x].t
			local x2 = x
			while x2 + 1 < N and grid[y][x2 + 1].t == t and t ~= 4 do
				x2 += 1
			end
			local len = (x2 - x + 1) * WT
			local cx = O.X + (x + (x2 - x + 1) / 2) * WT
			local cz = O.Z + (y + 0.5) * WT
			if t == 3 then
				-- água: já está lá
			elseif t == 4 then
				local v = grid[y][x].v
				local hgt = 8 + v * 10
				terrain:FillBlock(CFrame.new(cx, -4, cz), Vector3.new(WT, 8, WT), Enum.Material.Rock)
				terrain:FillBall(Vector3.new(cx, hgt * 0.25, cz), WT * 0.55 + v * 2, Enum.Material.Rock)
				terrain:FillBall(Vector3.new(cx, hgt * 0.6, cz), WT * 0.35 + v, Enum.Material.Rock)
				if hgt > 14 then
					terrain:FillBall(Vector3.new(cx, hgt * 0.8, cz), 2.6, Enum.Material.Snow)
				end
			else
				local hy = t == 2 and 1 or 0
				terrain:FillBlock(CFrame.new(cx, -4 + hy / 2, cz), Vector3.new(len, 8 + hy, WT), MAT[t])
				if t == 1 then
					for i = x, x2 do
						local v = grid[y][i].v
						if v > 0.55 and trees < MAX_TREES then
							trees += 1
							B.tree(m, O.X + (i + 0.3 + v * 0.4) * WT, cz, 6 + v * 4, v > 0.75)
						end
					end
				end
			end
			x = x2 + 1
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
	local function road(a: Vector3, b: Vector3, poles: boolean)
		local d = b - a
		local len = d.Magnitude
		local steps = math.max(1, math.floor(len / 12))
		for i = 0, steps - 1 do
			local p1 = a + d * (i / steps)
			local p2 = a + d * ((i + 1) / steps)
			local mid = (p1 + p2) / 2
			if onLand(mid.X, mid.Z) then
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
			road(fp, fp + dir * (N / 2 - 15) * WT, false)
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
	for _ = 1, 400 do
		if craters >= 70 then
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
	local ROOFS = { "#8a3b2a", "#6b4a3a", "#5a5a52", "#7a4a2a" }
	for _, v in G.villages(seed) do
		local p = World.tilePos(v.x, v.y)
		for h = 0, 3 do
			local hx, hz = p.X + (h - 1.5) * 5.2, p.Z + (h % 2) * 4.5 - 2
			local rot = (h % 2) * math.pi / 2
			B.box(m, 3.6, 2.6, 3, hx, 0, hz, h == 2 and "#e3d6b4" or "#d8c9a0", Enum.Material.Concrete, rot)
			B.gable(m, 3.6, 3, hx, 2.6, hz, ROOFS[(h + v.id) % #ROOFS + 1], Enum.Material.Slate, rot)
			B.box(m, 0.6, 1.6, 0.6, hx + 1, 3.4, hz, "#6b5a4a", Enum.Material.Brick)
			-- janelas que acendem à noite
			local wx, wz = math.sin(rot) * 1.52, math.cos(rot) * 1.52
			for _, k in { -0.8, 0.8 } do
				local ox, oz = math.cos(rot) * k, -math.sin(rot) * k
				B.lit(B.box(m, 0.7, 0.8, 0.1, hx + wx + ox, 1, hz + wz + oz, "#3a4a5a", Enum.Material.Glass, rot))
			end
		end
		-- igreja com torre pontuda (marco de cada vilarejo europeu)
		local cx, cz = p.X - 1, p.Z - 9
		B.box(m, 4.2, 4, 6, cx, 0, cz, "#cfc4a6", Enum.Material.Concrete)
		B.gable(m, 4.2, 6, cx, 4, cz, "#5a5a52", Enum.Material.Slate)
		B.box(m, 2.4, 7, 2.4, cx, 0, cz - 3.6, "#cfc4a6", Enum.Material.Concrete)
		for k, w in { 2.0, 1.5, 1.0, 0.55 } do
			B.box(m, w, 1, w, cx, 6 + k, cz - 3.6, "#4a4a44", Enum.Material.Slate, math.pi / 4)
		end
		B.box(m, 0.15, 1.4, 0.15, cx, 11, cz - 3.6, "#2a2a2a", Enum.Material.Metal)
		-- poço e plantação
		B.cyl(m, 1.4, 1, p.X + 6, 0, p.Z - 7, "#8a8578", Enum.Material.Cobblestone)
		terrain:FillBlock(CFrame.new(p.X + 1, -2, p.Z + 9), Vector3.new(16, 4.3, 6), Enum.Material.LeafyGrass)
		for r = 0, 2 do
			B.box(m, 14, 0.3, 0.8, p.X + 1, 0, p.Z + 7.5 + r * 1.6, "#d4b04a", Enum.Material.Grass)
		end
	end
	-- cenário vivo: bosques, plantações, moinhos, carcaças, arame farpado e aviões de patrulha
	local busy: { [number]: boolean } = {}
	for _, o in objs or {} do
		if o.x and o.y then
			busy[o.y * N + o.x] = true
		end
	end
	if home then
		for dy = -1, 1 do
			for dx = -1, 1 do
				busy[(home.y + dy) * N + home.x + dx] = true
			end
		end
	end
	local fl = {}
	for _, f in Data.FORTS do
		if not f.capital then
			table.insert(fl, { pos = fortPos(f), out = Vector3.new(f.dx, 0, f.dy).Unit })
		end
	end
	WorldDecor(m, { grid = grid, N = N, O = O, WT = WT, seed = seed, villages = G.villages(seed), forts = fl, cap = cap, size = size, busy = busy })
	-- nuvens passando (com sombra andando pelo chão); não bloqueiam toques
	local W = size + 160
	for i = 1, 9 do
		local cx0, cz = rnd() * W, rnd() * size
		-- acima da câmera no zoom normal (só a sombra passa pelo chão); afastando o zoom, elas aparecem
		local y = 205 + rnd() * 30
		local speed = 3 + rnd() * 2.5
		for j = 1, 4 do
			local d = 16 + rnd() * 12
			local off = Vector3.new((j - 2.5) * 12 + rnd() * 5, (j % 2) * 4, rnd() * 10 - 5)
			local puff = B.part(m, Vector3.new(d, d, d), CFrame.new(), "#ffffff", Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			puff.Transparency = 0.3
			puff.CanQuery = false
			puff.CanTouch = false
			Anim.add(puff, function(t: number)
				local x = (cx0 + t * speed) % W - 80
				return CFrame.new(O.X + x + off.X, y + off.Y, O.Z + cz + off.Z)
			end)
		end
	end
	-- anéis dos setores (Capital e Fortes)
	for _, r in { 9, 18 } do
		local segs = r == 9 and 24 or 40
		for i = 0, segs - 1 do
			local a = i / segs * math.pi * 2
			local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * r * WT
			local seg = B.part(m, Vector3.new(1, 0.2, 2 * math.pi * r * WT / segs * 0.6), CFrame.lookAt(p, center) * CFrame.Angles(0, math.pi / 2, 0) + Vector3.new(0, 0.25, 0), "#e9b949", Enum.Material.Neon)
			seg.Transparency = 0.55
			seg.CastShadow = false
		end
	end
	m.Parent = root
	builtSeed = seed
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
	b.Size = UDim2.fromOffset(w or 130, 24)
	b.StudsOffsetWorldSpace = Vector3.new(0, offY, 0)
	b.LightInfluence = 0
	b.MaxDistance = 500
	b.ResetOnSpawn = false
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = Color3.fromHex("#1d2117")
	l.BackgroundTransparency = 0.3
	l.Text = text
	l.TextColor3 = Color3.fromHex(color)
	l.Font = Enum.Font.BuilderSansBold
	l.TextSize = 13
	l.TextScaled = false
	l.Parent = b
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 6)
	cr.Parent = l
	b.Parent = gui
	return b, l
end

-- bandeirinha azul com o nível, colada à esquerda do nome (como nos jogos de estratégia)
local function levelFlag(l: TextLabel, lvl: number)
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
-- muralha quadrada com torres redondas nos cantos
local function walls(m: Instance, p: Vector3, size: number, color: string, h: number, tower: string?)
	for _, sd in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
		local horiz = sd[1] == 0
		B.box(m, horiz and size or 1.4, h, horiz and 1.4 or size, p.X + sd[1] * size / 2, 0, p.Z + sd[2] * size / 2, color, M.Concrete)
	end
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		B.cyl(m, h * 1.15, h * 1.5, p.X + c[1] * size / 2, 0, p.Z + c[2] * size / 2, tower or color, M.Concrete)
	end
end
-- bloco com telhado de duas águas colorido (casa principal das bases)
local function keep(m: Instance, x: number, z: number, w: number, h: number, d: number, wall: string, roof: string)
	B.box(m, w, h, d, x, 0, z, wall, M.Limestone)
	B.box(m, w + 0.5, 0.4, d + 0.5, x, h, z, "#8f8a7c", M.Concrete)
	B.gable(m, w + 0.4, d + 0.4, x, h + 0.4, z, roof, M.Slate)
end

local KIND = {}
KIND.node = function(m, p, o)
	if o.res == "food" then
		-- trigal com fardos de feno e um celeiro
		B.box(m, 8, 0.5, 6, p.X - 0.5, 0, p.Z + 0.5, "#d4b04a", M.Grass)
		for i = 0, 2 do
			B.cyl(m, 1.6, 1.4, p.X - 3 + i * 2.2, 0.5, p.Z + 2.6, "#e2c25a", M.Grass)
			B.ball(m, 1.6, p.X - 3 + i * 2.2, 1.9, p.Z + 2.6, "#e2c25a", M.Grass)
		end
		B.box(m, 3.2, 2.6, 3.4, p.X + 2.6, 0, p.Z - 2.4, "#9b2f24", M.WoodPlanks)
		B.gable(m, 3.2, 3.4, p.X + 2.6, 2.6, p.Z - 2.4, "#4f3b2c", M.WoodPlanks)
	elseif o.res == "steel" then
		-- mina de ferro: rochas, entrada escorada, trilhos e vagonete
		B.part(m, Vector3.new(7, 4.4, 5), CFrame.new(p.X - 0.8, 1.6, p.Z - 1.6) * CFrame.Angles(0.15, 0.5, 0.1), "#7d7468", M.Rock)
		B.part(m, Vector3.new(4, 3, 3.4), CFrame.new(p.X + 2.8, 1, p.Z - 2.4) * CFrame.Angles(0.2, -0.4, 0.2), "#8a6a54", M.Rock)
		B.box(m, 2.4, 2.4, 0.4, p.X - 0.4, 0, p.Z + 0.9, "#141414", M.SmoothPlastic)
		B.box(m, 0.4, 2.8, 0.4, p.X - 1.7, 0, p.Z + 1.1, "#6b4a2a", M.Wood)
		B.box(m, 0.4, 2.8, 0.4, p.X + 0.9, 0, p.Z + 1.1, "#6b4a2a", M.Wood)
		B.box(m, 3.2, 0.4, 0.5, p.X - 0.4, 2.8, p.Z + 1.1, "#6b4a2a", M.Wood)
		for _, sx in { -0.5, 0.5 } do
			B.box(m, 0.2, 0.2, 5, p.X - 0.4 + sx, 0, p.Z + 3.4, "#5b5f63", M.Metal)
		end
		B.box(m, 1.6, 1.2, 2, p.X - 0.4, 0.3, p.Z + 4, "#4a4e52", M.Metal)
		B.box(m, 1.3, 0.5, 1.7, p.X - 0.4, 1.5, p.Z + 4, "#8a5a44", M.Slate)
	elseif o.res == "oil" then
		B.cyl(m, 5, 0.12, p.X, 0, p.Z, "#1a1a1c", M.Slate)
		B.pumpjack(m, p.X - 0.6, p.Z - 1, 0.9, 0.1)
		B.cyl(m, 2.6, 3, p.X + 2.6, 0, p.Z + 2.4, "#d9d5ca", M.Metal)
		B.cyl(m, 2.7, 0.4, p.X + 2.6, 1.3, p.Z + 2.4, "#c8322b", M.SmoothPlastic)
	elseif o.res == "gems" then
		-- jazida de Diamantes: rocha escura com cristais azuis brilhando, lampião e barraca de garimpo
		B.part(m, Vector3.new(6.4, 2.6, 5.4), CFrame.new(p.X, 1, p.Z) * CFrame.Angles(0.1, 0.4, 0.08), "#4a4a52", M.Basalt)
		local CR = { { 0, 3.4, 0, 0.0, 1.0 }, { -1.6, 2.8, 0.8, 0.5, 0.8 }, { 1.5, 2.9, -0.6, -0.45, 0.85 }, { 0.6, 2.6, 1.6, 0.3, 0.6 }, { -0.9, 2.5, -1.4, -0.3, 0.65 } }
		for i, c in CR do
			local k = c[5]
			local cr = B.part(m, Vector3.new(1.4 * k, 4.4 * k, 1.4 * k), CFrame.new(p.X + c[1], c[2] + 0.6, p.Z + c[3]) * CFrame.Angles(c[4], i * 0.7, c[4] * 0.6), i % 2 == 0 and "#38b6ff" or "#1e8fe0", M.Glass)
			cr.Transparency = 0.05
			cr.Reflectance = 0.25
			B.part(m, Vector3.new(0.95 * k, 1.3 * k, 0.95 * k), cr.CFrame * CFrame.new(0, 2.6 * k, 0) * CFrame.Angles(0, math.pi / 4, 0), "#9fe6ff", M.Neon).CastShadow = false
			if i == 1 then
				local sp = Instance.new("Sparkles")
				sp.SparkleColor = Color3.fromHex("#bff2ff")
				sp.Parent = cr
				local l = Instance.new("PointLight")
				l.Color = Color3.fromHex("#7fd6ff")
				l.Range = 12
				l.Brightness = 1.4
				l.Parent = cr
			end
		end
		B.tent(m, p.X - 5, p.Z - 3.4, 0.4)
		B.box(m, 0.2, 2.2, 0.2, p.X + 3, 0, p.Z + 2.4, "#5a4128", M.Wood)
		B.lit(B.box(m, 0.6, 0.7, 0.6, p.X + 3, 2.2, p.Z + 2.4, "#ffd98a", M.Glass))
	else
		-- mina de ouro com pepitas brilhando
		B.part(m, Vector3.new(6, 3.4, 5), CFrame.new(p.X, 1.4, p.Z) * CFrame.Angles(0.2, 0.6, 0.1), "#7a6a5a", M.Rock)
		B.part(m, Vector3.new(3.4, 2.4, 3), CFrame.new(p.X + 3, 0.9, p.Z + 1.5) * CFrame.Angles(-0.2, 0.2, 0.3), "#6f6152", M.Rock)
		for i = 0, 3 do
			local n = B.ball(m, 1.1, p.X - 1.5 + i, 2.9 + (i % 2) * 0.6, p.Z - 1.6, "#ffd84a", M.Foil)
			if i == 1 then
				local sp = Instance.new("Sparkles")
				sp.SparkleColor = Color3.fromHex("#ffe69a")
				sp.Parent = n
			end
		end
		B.box(m, 1.4, 0.8, 1.4, p.X - 3, 0, p.Z + 2.6, "#6b4a2a", M.WoodPlanks)
	end
end
KIND.mon = function(m, p, o)
	local kind = Data.monsterKind(o.lvl).kind
	if G.airOn(o) > 0 and AirFx then
		AirFx.craters(m, p)
	end
	if kind == "militia" then
		-- acampamento rebelde com fogueira
		B.tent(m, p.X - 2.4, p.Z - 1, 0.3)
		B.tent(m, p.X + 2.8, p.Z + 1.4, -0.5)
		B.campfire(m, p.X - 0.2, p.Z + 3.2)
		B.soldier(m, CFrame.new(p.X + 1.6, 0, p.Z - 2.6), "#6b5f48")
		B.soldier(m, CFrame.new(p.X - 1.4, 0, p.Z + 4.4), "#6b5f48")
	elseif kind == "convoy" then
		for i = 0, 1 do
			local tr = B.truck(m, "#5a4a3a")
			tr:PivotTo(CFrame.new(p.X - 2.6 + i * 5.2, 0, p.Z + i * 1.5) * CFrame.Angles(0, 0.4, 0))
		end
		B.crates(m, p.X - 3.4, p.Z + 3.6, 3, 7)
	elseif kind == "bunker" then
		B.part(m, Vector3.new(10, 10, 10), CFrame.new(p.X, -2, p.Z), "#8d8d86", M.Concrete, Enum.PartType.Ball)
		B.box(m, 4, 0.6, 0.3, p.X, 1.4, p.Z + 4.5, "#111111", M.SmoothPlastic)
		local gun = B.cylH(m, 0.6, 4, CFrame.new(p.X, 2.6, p.Z) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(-4.4, 0, 0), "#2a2a2a", M.Metal)
		Anim.sway(gun, CFrame.new(p.X, 2.6, p.Z), 0.7, 0.4)
		B.sandbags(m, 9, p.X, 0, p.Z + 6, 0)
		B.flag(m, p.X - 3.5, 2.6, p.Z - 2.5, 5, "#5a2a24")
	else
		-- colosso: tanque gigante com a torre girando
		B.tank(m, CFrame.new(p.X, 0, p.Z) * CFrame.Angles(0, 0.5, 0), "#5a2a24", 2.2)
		B.campfire(m, p.X + 4.5, p.Z + 4)
	end
end
-- Trem Blindado (chefão do dia): locomotiva blindada, vagão de artilharia e vagão antiaéreo sobre os trilhos
KIND.boss = function(m, p, _o)
	local base = CFrame.new(p)
	local function bx(sx: number, sy: number, sz: number, lx: number, ly: number, lz: number, col: string, mat: Enum.Material?): Part
		return B.part(m, Vector3.new(sx, sy, sz), base * CFrame.new(lx, ly + sy / 2, lz), col, mat or M.Metal)
	end
	-- peças animadas: o movimento começa depois de aumentar o modelo
	local sways: { { any } } = {}
	local ARMOR, DARK, CAMO = "#56604c", "#2e3228", "#7d6a44"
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
			end
		end
	end
	-- locomotiva (frente para +X)
	bogie(15, 14)
	bx(14, 0.8, 4.8, 15, 1.9, 0, DARK)
	B.cylH(m, 3.6, 9, base * CFrame.new(18, 4.5, 0), ARMOR, M.Metal)
	bx(9, 1.6, 4.4, 18, 2.7, 0, ARMOR)
	bx(5, 5, 4.8, 10.5, 2.7, 0, ARMOR)
	bx(5.4, 0.5, 5.2, 10.5, 7.7, 0, DARK)
	bx(3, 0.6, 0.1, 10.5, 5.6, 2.45, "#111111", M.SmoothPlastic)
	bx(3, 0.6, 0.1, 10.5, 5.6, -2.45, "#111111", M.SmoothPlastic)
	bx(4, 0.5, 4.9, 17, 3.2, 0, CAMO)
	-- limpa-trilhos em cunha
	B.part(m, Vector3.new(4.6, 1.6, 2.2), base * CFrame.new(23.2, 1.6, 0) * CFrame.Angles(0, -math.pi / 2, 0), DARK, M.Metal, Enum.PartType.Wedge)
	local stack = B.cyl(m, 1.3, 2.6, 0, 0, 0, DARK, M.Metal)
	stack.CFrame = base * CFrame.new(20.6, 7.4, 0) * CFrame.Angles(0, 0, math.pi / 2)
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
	table.insert(sways, { barrel, Vector3.new(1, 6.4, 0), 0.55, 0.25, 0 })
	table.insert(sways, { tur, Vector3.new(1, 6.2, 0), 0.55, 0.25, 0 })
	-- vagão antiaéreo: sacos de areia e canhões duplos apontados para o céu
	bogie(-15, 13)
	bx(13, 0.8, 4.8, -15, 1.9, 0, DARK)
	bx(12, 1.8, 4.6, -15, 2.7, 0, ARMOR)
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
	local col = o.color or "#c0392b"
	walls(m, p, WT * 2.4, "#9a9284", 2.4, "#8a8274")
	keep(m, p.X, p.Z - 1, 8, 5, 6, "#cfc3a6", col)
	B.box(m, 3, 9, 3, p.X - 5, 0, p.Z + 4, "#b8ab8a", M.Limestone)
	B.box(m, 3.6, 0.6, 3.6, p.X - 5, 9, p.Z + 4, col, M.Slate)
	B.flag(m, p.X + 6, 2.4, p.Z + 6, 9, col)
	B.box(m, 3, 3, 3, p.X + 4.5, 0, p.Z + 4.5, "#a09888", M.Brick)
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
		local f1 = B.part(m, Vector3.new(0.2, 2.2, 6), CFrame.new(fx, top2 + 1.1, front + 3.2), na.c1, M.Fabric)
		local f2 = B.part(m, Vector3.new(0.2, 2.2, 6), CFrame.new(fx, top2 - 1.1, front + 3.2), na.c2, M.Fabric)
		for _, f in { f1, f2 } do
			f.CastShadow = false
			Anim.sway(f, CFrame.new(fx, top2, front), 0.18, 1.8, 0.4)
		end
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
KIND.fort = function(m, p, o)
	local size = o.capital and WT * 7 or WT * 4.4
	local col = o.owner == "you" and "#e9b949" or "#c0392b"
	local h = o.capital and 5 or 3.6
	walls(m, p, size, "#9a9284", h, "#8a8274")
	-- portão para +Z
	B.box(m, 8, h + 2.6, 3, p.X, 0, p.Z + size / 2, "#8a8274", M.Concrete)
	B.box(m, 4, h, 3.2, p.X, 0, p.Z + size / 2, "#2a2420", M.Wood)
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		B.flag(m, p.X + c[1] * size / 2, h * 1.5, p.Z + c[2] * size / 2, 6, col)
	end
	if o.capital then
		-- palácio com colunata e cúpula dourada
		B.box(m, 30, 1.2, 24, p.X, 0, p.Z, "#cfc8b4", M.Marble)
		B.box(m, 22, 12, 16, p.X, 1.2, p.Z - 1, "#e6dfcc", M.Marble)
		B.box(m, 23, 1, 17, p.X, 13.2, p.Z - 1, "#cfc8b4", M.Marble)
		for i = 0, 7 do
			B.cyl(m, 1.6, 11, p.X - 10.5 + i * 3, 1.2, p.Z + 8.5, "#f8f4ea", M.Marble)
		end
		B.box(m, 25, 1.2, 3, p.X, 12.2, p.Z + 8.5, "#e6dfcc", M.Marble)
		B.cyl(m, 12, 5, p.X, 14.2, p.Z - 1, "#e6dfcc", M.Marble)
		B.part(m, Vector3.new(12, 12, 12), CFrame.new(p.X, 19.2, p.Z - 1), "#e9b949", M.Foil, Enum.PartType.Ball)
		B.flag(m, p.X, 25, p.Z - 1, 10, col)
		for _, sx in { -1, 1 } do
			B.cyl(m, 5, 20, p.X + sx * 13, 1.2, p.Z - 7, "#e6dfcc", M.Marble)
			B.part(m, Vector3.new(5.6, 5.6, 5.6), CFrame.new(p.X + sx * 13, 21.2, p.Z - 7), "#5f8f7a", M.Metal, Enum.PartType.Ball)
		end
		capitalRegalia(m, p, size)
		capitalFame(m, p, size)
		capitalMonument(m, p, size)
	else
		-- torre de menagem
		B.box(m, 11, 7, 11, p.X, 0, p.Z, "#8a8274", M.Concrete)
		B.box(m, 12, 0.8, 12, p.X, 7, p.Z, "#6f6b62", M.Concrete)
		B.cyl(m, 5, 6, p.X, 7.8, p.Z, "#9a9284", M.Concrete)
		B.flag(m, p.X, 13.8, p.Z, 8, col)
		B.box(m, 4, 0.2, 0.5, p.X, 4, p.Z + 5.6, "#1b1d1f", M.SmoothPlastic)
	end
end
-- base no mapa (sua e dos outros jogadores): cresce com o QG, em quatro estágios
--   QG 1–4 paliçada de madeira · 5–9 muralha de pedra · 10–16 fortaleza com ameias e fábrica
--   17+ cidadela com muralha dupla, cúpula, colunas, torres com cúpulas e holofotes
local function baseTier(lvl: number): number
	return lvl >= 17 and 4 or (lvl >= 10 and 3 or (lvl >= 5 and 2 or 1))
end
World.baseTier = baseTier
local function merlons(m: Instance, p: Vector3, size: number, h: number, color: string)
	local n = math.max(3, math.floor(size / 3))
	for _, sd in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
		local horiz = sd[1] == 0
		for i = 1, n - 1 do
			local t = -size / 2 + i * size / n
			local x = horiz and p.X + t or p.X + sd[1] * size / 2
			local z = horiz and p.Z + sd[2] * size / 2 or p.Z + t
			B.box(m, 0.9, 0.8, 0.9, x, h, z, color, M.Concrete)
		end
	end
end
local function palisade(m: Instance, p: Vector3, size: number)
	local n = math.floor(size * 4 / 1.3)
	for i = 0, n - 1 do
		local f = i / n * 4
		local side = math.floor(f)
		local t = (f - side) * size - size / 2
		local x = side == 0 and p.X + t or (side == 1 and p.X + size / 2 or (side == 2 and p.X - t or p.X - size / 2))
		local z = side == 0 and p.Z - size / 2 or (side == 1 and p.Z + t or (side == 2 and p.Z + size / 2 or p.Z - t))
		if not (side == 2 and math.abs(t) < 2.2) then
			B.cyl(m, 0.9, 3 + (i % 3) * 0.3, x, 0, z, "#6b4a2a", M.Wood)
		end
	end
end
local function cityModel(m, p, lvl: number, col: string, mine: boolean)
	local tier = baseTier(lvl)
	local size = WT * (2.2 + math.min(lvl, 25) / 25 * 1.2)
	B.box(m, size - 1, 0.3, size - 1, p.X, 0, p.Z, tier == 1 and "#8a7a52" or "#a3916a", M.Ground)
	if tier == 1 then
		palisade(m, p, size)
		B.box(m, 7, 3.2, 5, p.X, 0.3, p.Z - 2, "#8a6a42", M.WoodPlanks)
		B.gable(m, 7.4, 5.4, p.X, 3.5, p.Z - 2, "#5a3e26", M.WoodPlanks)
		B.tent(m, p.X - 5, p.Z + 4, 0.3)
		B.tent(m, p.X + 5, p.Z + 4, -0.3)
		B.campfire(m, p.X, p.Z + 5)
		B.flag(m, p.X + 6, 0.3, p.Z - 5, 8, col)
		return size
	end
	local wallH = tier == 2 and 2.6 or (tier == 3 and 3.4 or 4.2)
	walls(m, p, size, tier >= 3 and "#8f8a7c" or "#7d786a", wallH, tier >= 3 and "#8a857a" or "#6e6a5c")
	if tier >= 3 then
		merlons(m, p, size, wallH, "#8f8a7c")
		-- portão em arco com duas bandeiras
		B.box(m, 5, wallH + 1.6, 1.8, p.X, 0, p.Z + size / 2, "#7a756a", M.Concrete)
		B.box(m, 2.6, wallH - 0.4, 1.9, p.X, 0, p.Z + size / 2, "#2b2620", M.WoodPlanks)
		B.flag(m, p.X - 3.4, wallH + 1.6, p.Z + size / 2 + 0.6, 4, col)
		B.flag(m, p.X + 3.4, wallH + 1.6, p.Z + size / 2 + 0.6, 4, col)
	end
	if tier == 4 then
		-- muralha externa baixa
		walls(m, p, size + 7, "#9a9488", 1.8, "#8f8a7c")
	end
	if tier == 2 then
		keep(m, p.X, p.Z - 1.5, 8, 5 + lvl * 0.2, 6, "#bdb19a", col)
		B.box(m, 5, 2.4, 3.4, p.X - 5, 0.3, p.Z + 4, "#6f6a52", M.WoodPlanks)
		B.box(m, 5.4, 0.3, 3.8, p.X - 5, 2.7, p.Z + 4, "#4f5a3a", M.Metal)
		B.flag(m, p.X + 5.5, 0.3, p.Z + 4.5, 9, col)
	elseif tier == 3 then
		keep(m, p.X - 1.5, p.Z - 2, 9, 6.5, 7, "#c9bea6", col)
		B.cyl(m, 3.6, 12 + lvl * 0.2, p.X + 5, 0.3, p.Z - 5, "#9a9284", M.Concrete)
		B.part(m, Vector3.new(3.8, 3.8, 3.8), CFrame.new(p.X + 5, 12.3 + lvl * 0.2, p.Z - 5), col, M.Metal, Enum.PartType.Ball)
		-- fábrica com chaminé e um tanque no pátio
		B.box(m, 5, 3, 4, p.X - 6, 0.3, p.Z + 5, "#7d4a3a", M.Brick)
		B.cyl(m, 1.2, 7, p.X - 7.5, 3.3, p.Z + 4, "#7a4a36", M.Brick)
		B.tank(m, CFrame.new(p.X + 5, 0.3, p.Z + 5) * CFrame.Angles(0, 0.6, 0), "#56603e", 0.7)
		B.flag(m, p.X - 1.5, 7.3, p.Z - 2, 7, col)
	else
		-- cidadela: palácio com colunas e cúpula, torres com cúpulas e holofotes
		B.box(m, 12, 6.5, 7, p.X, 0.3, p.Z - 1.5, "#e2d6b8", M.Limestone)
		B.box(m, 12.6, 0.5, 7.6, p.X, 6.8, p.Z - 1.5, "#a8987a", M.Concrete)
		for i = 0, 4 do
			B.cyl(m, 0.8, 6, p.X - 4 + i * 2, 0.3, p.Z + 2.6, "#f1ecdf", M.Marble)
		end
		B.cyl(m, 5.4, 4, p.X, 7.3, p.Z - 1.5, "#e2d6b8", M.Limestone)
		B.part(m, Vector3.new(5.4, 5.4, 5.4), CFrame.new(p.X, 11.3, p.Z - 1.5), "#e9b949", M.Foil, Enum.PartType.Ball)
		B.flag(m, p.X, 13.8, p.Z - 1.5, 6, col)
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			local tx, tz = p.X + c[1] * size / 2, p.Z + c[2] * size / 2
			B.cyl(m, wallH * 1.2, wallH * 2.3, tx, 0, tz, "#8a857a", M.Concrete)
			B.part(m, Vector3.new(wallH * 1.25, wallH * 1.25, wallH * 1.25), CFrame.new(tx, wallH * 2.3, tz), "#5f8f7a", M.Metal, Enum.PartType.Ball)
			local beam = B.part(m, Vector3.new(0.8, 0.8, 22), CFrame.lookAt(Vector3.new(tx, wallH * 2.3 + 1, tz), Vector3.new(tx + c[1] * 14, 30, tz + c[2] * 14)) * CFrame.new(0, 0, -11), "#fff3c4", M.Neon)
			beam.CastShadow = false
			B.nightOnly(beam, 0.75)
		end
		B.cyl(m, 3.6, 3, p.X + 7, 0.3, p.Z + 6, "#c9c6bb", M.Metal)
		B.tank(m, CFrame.new(p.X - 6, 0.3, p.Z + 6) * CFrame.Angles(0, -0.5, 0), "#56603e", 0.7)
		B.box(m, 5, 0.3, 4, p.X + 7, 0.3, p.Z - 7, "#d4b04a", M.Grass)
	end
	if mine then
		-- estandarte dourado de quem joga
		B.flag(m, p.X - size / 2 + 1, wallH + 0.8, p.Z - size / 2 + 1, 7, "#e9b949")
	end
	return size
end

KIND.pl = function(m, p, o)
	-- base de outro jogador: cresce com o QG
	local lvl = o.lvl or 1
	local col = (o.tag ~= "" and o.tag == ((World.state and World.state.alliance) or "")) and "#4f86c6" or "#8a3a2a"
	local size = cityModel(m, p, lvl, col, false)
	if (o.shield or 0) > G.now() then
		local dome = B.part(m, Vector3.new(size * 1.2, size * 1.2, size * 1.2), CFrame.new(p.X, 0, p.Z), "#7fd6ff", M.ForceField, Enum.PartType.Ball)
		dome.Transparency = 0.35
		dome.CastShadow = false
	end
end
-- sua base no mapa: miniatura que cresce com o seu QG
local function homeModel(m, p, lvl: number)
	cityModel(m, p, lvl, "#3f7fd8", true)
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
		return "pl|" .. o.lvl .. "|" .. tostring((o.shield or 0) > G.now()) .. "|" .. tostring(o.tag)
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
		fn(m, p, o)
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

function World.update(s)
	if not s.world.objs then
		return
	end
	if builtSeed ~= s.world.seed then
		buildTerrain(s.world.seed, s.world.objs, s.world.home)
	end
	-- base transferida: remonta no lugar novo
	local homeKey = "home:" .. s.world.home.x .. ":" .. s.world.home.y .. ":" .. G.castle(s)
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
		homeModel(m, p, G.castle(s))
		m.Parent = objFolder
		local b, l = label(hit, "🏰 " .. s.name .. " (você)", "#e9b949", 16, 170)
		homeView = { model = m, label = b, text = l, key = homeKey }
	end
	local seen = {}
	for _, o in s.world.objs do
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
type MView = { model: Model, line: Part, kind: string, phase: string? }
local mviews: { [number]: MView } = {}
-- coluna em marcha: mostra a mistura real de tropas (infantaria, artilharia, tanques)
local function marchModel(enemy: boolean, troops: { [string]: number }?, mascot: string?, form: string?): Model
	local m = Instance.new("Model")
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
			u:PivotTo(CFrame.new(px, 0, pz))
			x = math.min(x, px - 4.6)
			zMax = math.max(zMax, math.abs(pz))
		end
	else
		for _, ty in list do
			local u = Units.build(m, ty, tier)
			u:PivotTo(CFrame.new(x, 0, 0))
			x -= ty == "tnk" and 5.4 or (ty == "art" and 4.6 or 3.4)
		end
	end
	local strip = B.part(m, Vector3.new(-x + 2, 0.12, 4.4 + zMax * 2), CFrame.new(x / 2 + 1, 0.06, 0), team, Enum.Material.SmoothPlastic)
	strip.Transparency = 0.55
	strip.CastShadow = false
	local flag = B.part(m, Vector3.new(0.15, 1.6, 2.4), CFrame.new(1, 4.5, 0), enemy and "#c8322b" or "#e9b949", Enum.Material.Fabric)
	flag.Name = "Flag"
	B.part(m, Vector3.new(0.12, 4.6, 0.12), CFrame.new(1, 2.6, 1.2), "#3a3326", Enum.Material.Wood).CastShadow = false
	-- o mascote em campanha vai trotando ao lado da coluna, na frente
	if mascot and mascot ~= "" then
		local rig = Pets.build(m, mascot)
		if rig then
			local base = CFrame.new(1.2, 0, 3.4) * CFrame.Angles(0, -math.pi / 2, 0)
			if rig.model.PrimaryPart then
				rig.model.PrimaryPart.CFrame = base
			end
			Pets.pose(rig, base, 0.35, 1, 0.25, 0)
		end
	end
	m.WorldPivot = CFrame.new()
	m.Parent = marchFolder
	return m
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
local function lineBetween(line: Part, a: Vector3, b: Vector3)
	local d = (b - a)
	local len = math.max(0.1, d.Magnitude)
	line.Size = Vector3.new(0.5, 0.2, len)
	line.CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.6, 0), b + Vector3.new(0, 0.6, 0))
end

World.state = nil :: any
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
			line.Transparency = 0.25
			v = { model = marchModel(false, m.troops, s.masc and s.masc.active, m.form), line = line, kind = "m" }
			mviews[m.id] = v
		end
		local x, y = G.marchPos(s, m, now)
		local p = World.tilePos(x, y)
		local target = World.tilePos(m.tx, m.ty)
		local dest = m.phase == "back" and home or target
		local look = (dest - p).Magnitude > 0.1 and CFrame.lookAt(p, dest) or CFrame.new(p)
		v.model:PivotTo(look * CFrame.Angles(0, math.pi / 2, 0))
		lineBetween(v.line, p, dest)
		-- chegou no alvo de ataque: explosão
		if v.phase == "out" and m.phase ~= "out" and m.type ~= "gather" then
			local dir = home - target
			World.skirmish(dir.Magnitude > 0.1 and target + dir.Unit * 6 or target + Vector3.new(6, 0, 0), target)
		end
		v.phase = m.phase
		v.line.Transparency = m.phase == "gather" and 1 or 0.25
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
			v = { model = marchModel(true, inc.troops), line = line, kind = "i" }
			mviews[id] = v
		end
		local f = math.clamp((now - inc.start) / math.max(0.01, inc.arrive - inc.start), 0, 1)
		local a = World.tilePos(inc.x, inc.y)
		local p = a:Lerp(home, f)
		v.model:PivotTo(CFrame.lookAt(p, home + Vector3.new(0.01, 0, 0)) * CFrame.Angles(0, math.pi / 2, 0))
		lineBetween(v.line, p, home)
	end
	for id, v in mviews do
		if not alive[id] then
			v.model:Destroy()
			v.line:Destroy()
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
function World.objPos(o): Vector3
	return World.tilePos(o.x, o.y)
end

-- Apoio Aéreo: esquadrilha da base até o alvo, bombas e crateras
AirFx = require(script.Parent:WaitForChild("AirFx"))(World, marchFolder)
DigFx = require(script.Parent:WaitForChild("WorldDig"))(World, objFolder)
function World.digReveal(x: number, y: number, tier: number)
	return DigFx.reveal(x, y, tier)
end

return World
