-- 7x Kingdom — mapa-múndi 3D (Capital Central, 4 Fortes, nações rivais, recursos, inimigos e marchas)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))

local World = {}
local WT = 10 -- studs por quadrado do mapa
local O = Vector3.new(3000, 0, 0)
World.WT, World.O = WT, O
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
local builtSeed = nil
local function buildTerrain(seed: number)
	local old = root:FindFirstChild("Terreno")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "Terreno"
	local N = Data.MAP
	local grid = G.terrain(seed)
	B.part(m, Vector3.new(N * WT + 400, 2, N * WT + 400), CFrame.new(O + Vector3.new(N * WT / 2, -1.2, N * WT / 2)), "#4f7fa8", Enum.Material.SmoothPlastic)
	local COLORS = { [0] = "#7d9a4a", [1] = "#5f8a3e", [2] = "#8f8a5a", [3] = "#4f7fa8", [4] = "#8a8a86" }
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
				B.part(m, Vector3.new(len, 0.6, WT), CFrame.new(cx, -0.5, cz), COLORS[3], Enum.Material.Glass).Transparency = 0.15
			elseif t == 4 then
				local hgt = 7 + grid[y][x].v * 9
				B.part(m, Vector3.new(WT, 0.6, WT), CFrame.new(cx, -0.2, cz), "#7a7a70", Enum.Material.Rock)
				B.part(m, Vector3.new(WT * 0.9, hgt, WT * 0.9), CFrame.new(cx, hgt / 2 - 1, cz) * CFrame.Angles(0, grid[y][x].v * 3, math.rad(8)), COLORS[4], Enum.Material.Rock)
				if hgt > 13 then
					B.part(m, Vector3.new(WT * 0.4, 1.2, WT * 0.4), CFrame.new(cx, hgt - 0.6, cz), "#f2f2f2", Enum.Material.Snow)
				end
			else
				local hy = t == 2 and 1.4 or 0
				B.part(m, Vector3.new(len, 0.6 + hy, WT), CFrame.new(cx, -0.3 + hy / 2, cz), COLORS[t], t == 2 and Enum.Material.Ground or Enum.Material.Grass)
				if t == 1 then
					for i = x, x2 do
						if grid[y][i].v > 0.45 then
							B.tree(m, O.X + (i + 0.3 + grid[y][i].v * 0.4) * WT, cz, 6 + grid[y][i].v * 4, grid[y][i].v > 0.7)
						end
					end
				end
			end
			x = x2 + 1
		end
	end
	-- anéis dos setores
	local c = O + Vector3.new(N * WT / 2, 0, N * WT / 2)
	for _, r in { 9, 18 } do
		local segs = 48
		for i = 0, segs - 1 do
			local a = i / segs * math.pi * 2
			local p = c + Vector3.new(math.cos(a), 0, math.sin(a)) * r * WT
			local seg = B.part(m, Vector3.new(1, 0.2, 2 * math.pi * r * WT / segs * 0.6), CFrame.lookAt(p, c) * CFrame.Angles(0, math.pi / 2, 0) + Vector3.new(0, 0.2, 0), "#e9b949", Enum.Material.Neon)
			seg.Transparency = 0.55
			seg.CastShadow = false
		end
	end
	m.Parent = root
	builtSeed = seed
end

-- ---------- modelos dos objetos ----------
local function label(adornee: BasePart, text: string, color: string, offY: number, w: number?)
	local b = Instance.new("BillboardGui")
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

local function walls(m: Instance, p: Vector3, size: number, color: string, h: number)
	for _, sd in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
		local horiz = sd[1] == 0
		B.box(m, horiz and size or 1.2, h, horiz and 1.2 or size, p.X + sd[1] * size / 2, 0, p.Z + sd[2] * size / 2, color, Enum.Material.Cobblestone)
	end
end

local KIND = {}
KIND.node = function(m, p, o)
	if o.res == "food" then
		for i = 0, 2 do
			B.cyl(m, 2.2, 2.6, p.X - 2.5 + i * 2.5, 0, p.Z + (i % 2) * 1.5, "#d9a43a", Enum.Material.Grass)
		end
		B.box(m, 3, 2.4, 3, p.X + 2, 0, p.Z - 2.5, "#9b2f24", Enum.Material.WoodPlanks)
	elseif o.res == "steel" then
		for i = 0, 5 do
			B.part(m, Vector3.new(2.6, 1, 1.6), CFrame.new(p.X - 2 + (i % 3) * 2, 0.6 + math.floor(i / 3) * 0.9, p.Z - 1 + math.floor(i / 3)) * CFrame.Angles(0, i * 0.9, 0.2), i % 2 == 0 and "#8a5a44" or "#7d858d", Enum.Material.CorrodedMetal)
		end
	elseif o.res == "oil" then
		B.box(m, 0.6, 8, 0.6, p.X, 0, p.Z, "#2a2a2a", Enum.Material.Metal)
		B.box(m, 2.6, 0.4, 2.6, p.X, 6, p.Z, "#2a2a2a", Enum.Material.Metal)
		B.cyl(m, 2.2, 2.6, p.X + 2.6, 0, p.Z + 1.8, "#22252a", Enum.Material.Metal)
		B.cyl(m, 2.2, 2.6, p.X - 2.6, 0, p.Z + 1.8, "#22252a", Enum.Material.Metal)
	else
		B.part(m, Vector3.new(6, 3.4, 5), CFrame.new(p.X, 1.4, p.Z) * CFrame.Angles(0.2, 0.6, 0.1), "#7a6a5a", Enum.Material.Rock)
		for i = 0, 3 do
			B.ball(m, 1.1, p.X - 1.5 + i, 2.8 + (i % 2) * 0.6, p.Z - 1.6, "#ffd84a", Enum.Material.Foil)
		end
	end
end
KIND.mon = function(m, p, o)
	local kind = Data.monsterKind(o.lvl).kind
	if kind == "militia" then
		B.gable(m, 4, 4, p.X - 2, 0, p.Z, "#7a6a4a", Enum.Material.Fabric)
		B.gable(m, 4, 4, p.X + 3, 0, p.Z + 2, "#6b5f48", Enum.Material.Fabric, 0.8)
		B.cyl(m, 1.2, 0.6, p.X, 0, p.Z + 3.5, "#ff7a2a", Enum.Material.Neon)
		B.soldier(m, CFrame.new(p.X + 1.5, 0, p.Z - 2), "#6b5f48")
	elseif kind == "convoy" then
		for i = 0, 1 do
			local cf = CFrame.new(p.X - 3 + i * 6, 0.4, p.Z) * CFrame.Angles(0, 0.3, 0)
			B.part(m, Vector3.new(5, 2.6, 2.6), cf * CFrame.new(0, 1.5, 0), "#5a4a3a", Enum.Material.Fabric)
			B.part(m, Vector3.new(1.8, 2, 2.4), cf * CFrame.new(3.2, 1.2, 0), "#3d3d38", Enum.Material.Metal)
		end
	elseif kind == "bunker" then
		B.part(m, Vector3.new(9, 9, 9), CFrame.new(p.X, -1.5, p.Z), "#8d8d86", Enum.Material.Concrete, Enum.PartType.Ball)
		B.box(m, 4, 0.5, 0.3, p.X, 1.6, p.Z - 4.1, "#111111")
		B.sandbags(m, 9, p.X, 0, p.Z + 5, 0)
	else
		B.tank(m, CFrame.new(p.X, 0, p.Z) * CFrame.Angles(0, 0.5, 0), "#5a2a24", 2.2)
	end
end
KIND.ai = function(m, p, o)
	walls(m, p, WT * 2.6, "#8d8d86", 2.6)
	B.box(m, 8, 7, 7, p.X, 0, p.Z, "#b8b0a0", Enum.Material.Brick)
	B.gable(m, 8, 7, p.X, 7, p.Z, o.color or "#c0392b", Enum.Material.Slate)
	B.flag(m, p.X + 6, 0, p.Z + 6, 12, o.color or "#c0392b")
	B.box(m, 4, 4, 4, p.X - 6, 0, p.Z + 5, "#a09888", Enum.Material.Brick)
end
KIND.fort = function(m, p, o)
	local size = o.capital and WT * 7 or WT * 4.4
	local col = o.owner == "you" and "#e9b949" or "#c0392b"
	walls(m, p, size, "#9a9284", o.capital and 5 or 3.6)
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		B.part(m, Vector3.new(7, o.capital and 9 or 6, 7), CFrame.new(p.X + c[1] * size / 2, (o.capital and 4.5 or 3), p.Z + c[2] * size / 2) * CFrame.Angles(0, math.pi / 4, 0), "#8a8274", Enum.Material.Cobblestone)
	end
	if o.capital then
		B.box(m, 22, 12, 18, p.X, 0, p.Z, "#d8d0bb", Enum.Material.Marble)
		B.cyl(m, 10, 6, p.X, 12, p.Z, "#d8d0bb", Enum.Material.Marble)
		B.ball(m, 11, p.X, 18, p.Z, "#e9b949", Enum.Material.Foil)
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			B.cyl(m, 4, 16, p.X + c[1] * 14, 0, p.Z + c[2] * 12, "#cfc8b4", Enum.Material.Marble)
		end
		B.flag(m, p.X, 23, p.Z, 12, col)
	else
		B.box(m, 10, 8, 10, p.X, 0, p.Z, "#8a8274", Enum.Material.Cobblestone)
		B.flag(m, p.X, 8, p.Z, 10, col)
	end
end
local function homeModel(m, p)
	walls(m, p, WT * 3, "#56603e", 3)
	B.box(m, 10, 8, 8, p.X, 0, p.Z, "#8b3a2b", Enum.Material.Brick)
	B.box(m, 4, 12, 4, p.X, 0, p.Z, "#7a3326", Enum.Material.Brick)
	B.flag(m, p.X, 12, p.Z, 9, "#e9b949")
	B.cyl(m, 5, 2, p.X + 9, 0, p.Z + 9, "#c9a43a", Enum.Material.Grass)
end

type View = { model: Model, label: BillboardGui?, text: TextLabel?, key: string }
local views: { [number]: View } = {}
local homeView: View? = nil

local function objKey(o): string
	if o.k == "fort" then
		return "fort|" .. tostring(o.owner) .. "|" .. o.lvl
	end
	return o.k .. "|" .. tostring(o.lvl) .. "|" .. tostring(o.res)
end
local function objText(s, o): (string, string)
	if o.k == "node" then
		return Data.RES_ICON[o.res] .. " " .. Data.NODE[o.res].name .. " Nv " .. o.lvl, "#f3ecd6"
	elseif o.k == "mon" then
		return Data.monsterKind(o.lvl).name .. " Nv " .. o.lvl, "#ff8a7a"
	elseif o.k == "ai" then
		return o.name .. " · Nv " .. o.lvl, "#ffb3a7"
	elseif o.k == "fort" then
		local fo = U.find(Data.FORTS, function(f)
			return f.id == o.fid
		end)
		if o.owner == "you" then
			local left = (s.territory[o.fid] or 0) - G.now()
			return "★ " .. fo.name .. " · SEU (" .. U.fmtTime(left) .. ")", "#e9b949"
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
	local hit = B.part(m, Vector3.new(WT * (o.k == "fort" and (o.capital and 7 or 4) or (o.k == "ai" and 2.6 or 1.4)), 6, WT * (o.k == "fort" and (o.capital and 7 or 4) or (o.k == "ai" and 2.6 or 1.4))), CFrame.new(p + Vector3.new(0, 3, 0)), "#ffffff")
	hit.Transparency = 1
	hit.CastShadow = false
	local fn = KIND[o.k]
	if fn then
		fn(m, p, o)
	end
	m.Parent = objFolder
	local txt, col = objText(s, o)
	local offY = o.k == "fort" and (o.capital and 24 or 14) or (o.k == "ai" and 14 or 8)
	local b, l = label(hit, txt, col, offY, o.k == "fort" and 210 or (o.k == "ai" and 170 or 150))
	return { model = m, label = b, text = l, key = objKey(o) }
end

local function destroyView(v: View)
	v.model:Destroy()
	if v.label then
		v.label:Destroy()
	end
end

function World.update(s)
	if not s.world.objs then
		return
	end
	if builtSeed ~= s.world.seed then
		buildTerrain(s.world.seed)
	end
	if not homeView then
		local m = Instance.new("Model")
		m.Name = "MinhaBaseNoMapa"
		m:SetAttribute("Tap", "home")
		local p = World.tilePos(s.world.home.x, s.world.home.y)
		local hit = B.part(m, Vector3.new(WT * 3, 6, WT * 3), CFrame.new(p + Vector3.new(0, 3, 0)), "#ffffff")
		hit.Transparency = 1
		homeModel(m, p)
		m.Parent = objFolder
		local b, l = label(hit, "🏰 " .. s.name .. " (você)", "#e9b949", 16, 170)
		homeView = { model = m, label = b, text = l, key = "home" }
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
end

-- ---------- marchas (posição calculada a cada quadro) ----------
type MView = { model: Model, line: Part, kind: string }
local mviews: { [number]: MView } = {}
local function marchModel(enemy: boolean): Model
	local m = Instance.new("Model")
	B.tank(m, CFrame.new(), enemy and "#8a2a24" or "#3d5a80", 1)
	for i = 0, 2 do
		B.soldier(m, CFrame.new(-3, 0, -1.5 + i * 1.5), enemy and "#6b2a24" or "#3d5a80")
	end
	local flag = B.part(m, Vector3.new(0.15, 1.6, 2.4), CFrame.new(-1, 4.5, 0), enemy and "#c8322b" or "#e9b949", Enum.Material.Fabric)
	flag.Name = "Flag"
	m.WorldPivot = CFrame.new()
	m.Parent = marchFolder
	return m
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
			v = { model = marchModel(false), line = line, kind = "m" }
			mviews[m.id] = v
		end
		local x, y = G.marchPos(s, m, now)
		local p = World.tilePos(x, y)
		local target = World.tilePos(m.tx, m.ty)
		local dest = m.phase == "back" and home or target
		local look = (dest - p).Magnitude > 0.1 and CFrame.lookAt(p, dest) or CFrame.new(p)
		v.model:PivotTo(look * CFrame.Angles(0, math.pi / 2, 0))
		lineBetween(v.line, p, dest)
		v.line.Transparency = m.phase == "gather" and 1 or 0.25
	end
	for _, inc in s.incoming do
		local id = -inc.id
		alive[id] = true
		local v = mviews[id]
		if not v then
			local line = B.part(marchFolder, Vector3.new(0.5, 0.2, 1), CFrame.new(), "#c8322b", Enum.Material.Neon)
			line.CastShadow = false
			v = { model = marchModel(true), line = line, kind = "i" }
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
	for _, v in views do
		if v.label then
			v.label.Enabled = on
		end
	end
	if homeView and homeView.label then
		homeView.label.Enabled = on
	end
end
function World.objPos(o): Vector3
	return World.tilePos(o.x, o.y)
end

return World
