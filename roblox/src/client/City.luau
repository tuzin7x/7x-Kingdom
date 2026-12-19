-- 7x Kingdom — base 3D do jogador (montada no cliente a partir do estado)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))

local City = {}
local C = 8 -- studs por célula da grade
City.C = C
local gui = Players.LocalPlayer:WaitForChild("PlayerGui")

local root = Instance.new("Folder")
root.Name = "MinhaBase"
root.Parent = workspace
City.root = root
local slotsFolder = Instance.new("Folder")
slotsFolder.Name = "Edificios"
slotsFolder.Parent = root

City.onSlot = nil :: ((string) -> ())?
City.onCollect = nil :: ((string) -> ())?

function City.slotCenter(sl): Vector3
	return Vector3.new((sl.gx + sl.w / 2) * C, 0, (sl.gy + sl.d / 2) * C)
end

-- ---------- cenário fixo ----------
local function scenery()
	local m = Instance.new("Model")
	m.Name = "Cenario"
	B.part(m, Vector3.new(1600, 2, 1600), CFrame.new(88, -1, 88), "#6f8a3e", Enum.Material.Grass)
	B.part(m, Vector3.new(178, 0.4, 178), CFrame.new(88, 0.2, 88), "#a68f63", Enum.Material.Ground)
	-- estradas
	for _, r in { { 88, 76, 6, 178 }, { 76, 88, 178, 6 } } do
		B.part(m, Vector3.new(r[3], 0.3, r[4]), CFrame.new(r[1], 0.45, r[2]), "#4a4a46", Enum.Material.Asphalt)
	end
	B.part(m, Vector3.new(14, 0.3, 80), CFrame.new(160, 0.45, 220), "#4a4a46", Enum.Material.Asphalt)
	-- muralha de sacos de areia e torres de vigia
	for _, side in { { 88, -1, 0 }, { 88, 177, 0 }, { -1, 88, math.pi / 2 }, { 177, 88, math.pi / 2 } } do
		for i = -5, 5 do
			local off = i * 16
			local x = side[1] + (side[3] == 0 and off or 0)
			local z = side[2] + (side[3] == 0 and 0 or off)
			if not (side[1] == 177 and math.abs(off) < 10) then
				B.sandbags(m, 14, x, 0, z, side[3])
			end
		end
	end
	for _, c in { { -1, -1 }, { 177, -1 }, { -1, 177 }, { 177, 177 } } do
		for _, l in { { -1.5, -1.5 }, { 1.5, -1.5 }, { -1.5, 1.5 }, { 1.5, 1.5 } } do
			B.box(m, 0.6, 12, 0.6, c[1] + l[1], 0, c[2] + l[2], "#6b4a2a", Enum.Material.Wood)
		end
		B.box(m, 5, 0.6, 5, c[1], 12, c[2], "#6b4a2a", Enum.Material.WoodPlanks)
		B.gable(m, 5, 5, c[1], 12.6, c[2], "#56603e")
	end
	-- árvores ao redor
	local r = U.rng(77)
	for _ = 1, 90 do
		local a, d = r() * math.pi * 2, 120 + r() * 160
		B.tree(m, 88 + math.cos(a) * d, 88 + math.sin(a) * d, 6 + r() * 6, r() < 0.5)
	end
	-- soldados em formação e um jipe patrulhando
	for i = 0, 5 do
		B.soldier(m, CFrame.new(70 + i * 2.5, 0.6, 112), "#56603e")
	end
	local jeep = Instance.new("Model")
	jeep.Name = "Jipe"
	local body = B.box(jeep, 4, 1.6, 2.6, 0, 0.6, 0, "#56603e", Enum.Material.Metal)
	B.box(jeep, 1.8, 1, 2.4, -0.6, 2.2, 0, "#3d4630", Enum.Material.Fabric)
	for _, w in { { 1.4, 1.3 }, { -1.4, 1.3 }, { 1.4, -1.3 }, { -1.4, -1.3 } } do
		B.cylH(jeep, 1.2, 0.5, CFrame.new(w[1], 0.6, w[2]) * CFrame.Angles(0, math.pi / 2, 0), "#1e1e1e")
	end
	jeep.PrimaryPart = body
	jeep:PivotTo(CFrame.new(88, 0.6, 20))
	jeep.Parent = m
	m.Parent = root
	task.spawn(function()
		local pts = { Vector3.new(88, 0.6, 20), Vector3.new(88, 0.6, 160), Vector3.new(88, 0.6, 76), Vector3.new(160, 0.6, 76), Vector3.new(20, 0.6, 76) }
		local i = 1
		while jeep.Parent do
			local a, b = pts[i], pts[i % #pts + 1]
			local cf0 = CFrame.lookAt(a, b) * CFrame.Angles(0, math.pi / 2, 0)
			local dist = (b - a).Magnitude
			local tval = Instance.new("NumberValue")
			tval.Changed:Connect(function(f)
				jeep:PivotTo((cf0 - a) + a:Lerp(b, f))
			end)
			local tw = TweenService:Create(tval, TweenInfo.new(dist / 14, Enum.EasingStyle.Linear), { Value = 1 })
			tw:Play()
			tw.Completed:Wait()
			tval:Destroy()
			i = i % #pts + 1
		end
	end)
end

-- ---------- edifícios ----------
local BUILD = {}
local function h(lvl: number)
	return 1 + math.min(lvl, 25) * 0.035
end
BUILD.hq = function(m, x, z, w, d, lvl)
	local k = h(lvl)
	B.box(m, w * 0.92, 1, d * 0.92, x, 0, z, "#8d8d86", Enum.Material.Concrete)
	B.box(m, w * 0.7, 11 * k, d * 0.45, x, 1, z, "#8b3a2b", Enum.Material.Brick)
	B.box(m, w * 0.3, 15 * k, d * 0.3, x, 1, z, "#7a3326", Enum.Material.Brick)
	B.box(m, w * 0.74, 0.8, d * 0.5, x, 1 + 11 * k, z, "#5a5a55", Enum.Material.Concrete)
	B.windows(m, 6, w * 0.65, 5, x, z, -d * 0.23)
	B.windows(m, 6, w * 0.65, 9 * k, x, z, -d * 0.23)
	B.box(m, 4, 5, 0.4, x, 1, z - d * 0.23, "#3a2a1e", Enum.Material.Wood)
	B.flag(m, x, 1 + 15 * k, z, 8, "#c8322b")
	if lvl >= 5 then
		for _, sx in { -1, 1 } do
			B.cyl(m, 4.5, 16 * k, x + sx * w * 0.38, 1, z, "#7a3326", Enum.Material.Brick)
			B.part(m, Vector3.new(5.5, 5.5, 5.5), CFrame.new(x + sx * w * 0.38, 1 + 16 * k, z), "#56603e", Enum.Material.Metal, Enum.PartType.Ball)
		end
	end
	if lvl >= 10 then
		B.ball(m, 8, x, 1 + 15 * k, z, "#e9b949", Enum.Material.Foil)
	end
	if lvl >= 15 then
		B.cyl(m, 0.6, 14, x + 3, 1 + 15 * k, z + 3, "#c0c0c0", Enum.Material.Metal)
	end
end
BUILD.defense = function(m, x, z, w, d, lvl)
	local k = h(lvl)
	for i = -1, 1 do
		B.sandbags(m, w * 0.9, x, 0, z + i * d * 0.3, 0)
	end
	B.box(m, w * 0.8, 3.5 * k, d * 0.35, x, 0, z, "#8d8d86", Enum.Material.Concrete)
	B.box(m, w * 0.6, 0.5, 0.2, x, 2.2 * k, z - d * 0.18, "#111111")
	for i = -2, 2 do
		B.box(m, 0.3, 2.5, 0.3, x - w * 0.5, 0, z + i * d * 0.2, "#6b4a2a", Enum.Material.Wood)
	end
	if lvl >= 5 then
		B.cylH(m, 0.6, 5, CFrame.new(x - 2, 3.5 * k + 0.5, z - 2) * CFrame.Angles(0, math.pi / 2, 0), "#2a2a2a", Enum.Material.Metal)
	end
end
BUILD.farm = function(m, x, z, w, d, lvl)
	local cols = { "#c9a43a", "#7b9a3c" }
	for i = 0, 3 do
		B.box(m, w * 0.9, 0.5 + (i % 2) * 0.4, d * 0.2, x, 0, z - d * 0.35 + i * d * 0.2, cols[i % 2 + 1], Enum.Material.Grass)
	end
	local k = h(lvl)
	B.box(m, w * 0.35, 5 * k, d * 0.3, x + w * 0.22, 0, z + d * 0.25, "#9b2f24", Enum.Material.WoodPlanks)
	B.gable(m, w * 0.35, d * 0.3, x + w * 0.22, 5 * k, z + d * 0.25, "#5a4a3a")
	B.cyl(m, 3.4, 9 * k, x - w * 0.3, 0, z + d * 0.28, "#b8b8b0", Enum.Material.Metal)
	B.ball(m, 3.4, x - w * 0.3, 9 * k, z + d * 0.28, "#9a9a92", Enum.Material.Metal)
end
BUILD.steelmill = function(m, x, z, w, d, lvl)
	local k = h(lvl)
	B.box(m, w * 0.8, 6 * k, d * 0.6, x, 0, z, "#6e7377", Enum.Material.CorrodedMetal)
	B.box(m, w * 0.82, 0.6, d * 0.62, x, 6 * k, z, "#4a4e52", Enum.Material.DiamondPlate)
	for i, sx in { -0.25, 0.15 } do
		local c = B.cyl(m, 2, (12 + i * 2) * k, x + sx * w, 6 * k, z - d * 0.1, "#5a3d30", Enum.Material.Brick)
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(90, 90, 90)
		smoke.Size = 3
		smoke.RiseVelocity = 4
		smoke.Opacity = 0.15
		smoke.Parent = c
	end
	B.box(m, 3, 3, 3, x + w * 0.35, 0, z + d * 0.35, "#e07a2a", Enum.Material.Neon)
end
BUILD.oilwell = function(m, x, z, w, d, lvl)
	local k = h(lvl)
	local th = 14 * k
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local base = Vector3.new(x - w * 0.2 + c[1] * 2.6, 0, z - d * 0.1 + c[2] * 2.6)
		local top = Vector3.new(x - w * 0.2, th, z - d * 0.1)
		local mid = (base + top) / 2
		B.part(m, Vector3.new(0.4, (top - base).Magnitude, 0.4), CFrame.lookAt(mid, top) * CFrame.Angles(math.pi / 2, 0, 0), "#3a3a3a", Enum.Material.Metal)
	end
	for i = 1, 3 do
		B.box(m, 5.2 - i * 1.3, 0.3, 5.2 - i * 1.3, x - w * 0.2, i * th / 4, z - d * 0.1, "#3a3a3a", Enum.Material.Metal)
	end
	B.cyl(m, 5, 4, x + w * 0.25, 0, z + d * 0.22, "#22252a", Enum.Material.Metal)
	if lvl >= 3 then
		B.cyl(m, 4, 3.4, x + w * 0.25, 0, z - d * 0.25, "#22252a", Enum.Material.Metal)
	end
end
BUILD.mint = function(m, x, z, w, d, lvl)
	local k = h(lvl)
	B.box(m, w * 0.85, 1.2, d * 0.7, x, 0, z, "#cfc8b4", Enum.Material.Marble)
	B.box(m, w * 0.7, 7 * k, d * 0.45, x, 1.2, z + d * 0.08, "#e6dfcc", Enum.Material.Marble)
	for i = 0, 4 do
		B.cyl(m, 1.1, 7 * k, x - w * 0.3 + i * w * 0.15, 1.2, z - d * 0.2, "#f4efe2", Enum.Material.Marble)
	end
	B.box(m, w * 0.78, 0.8, d * 0.6, x, 1.2 + 7 * k, z, "#d8d0bb", Enum.Material.Marble)
	B.gable(m, w * 0.78, d * 0.6, x, 2 + 7 * k, z, "#cfc8b4", Enum.Material.Marble)
	B.box(m, 2.4, 1.2, 0.2, x, 4 + 7 * k, z - d * 0.3, "#e9b949", Enum.Material.Foil)
end
BUILD.barracks = function(m, x, z, w, d, lvl)
	local n = lvl >= 5 and 3 or 2
	for i = 1, n do
		local tx = x - w * 0.3 + (i - 1) * w * 0.3
		B.gable(m, 5, 6, tx, 0, z - d * 0.1, "#56603e", Enum.Material.Fabric, math.pi / 2)
	end
	B.flag(m, x + w * 0.38, 0, z + d * 0.35, 10, "#56603e")
	for i = 0, 3 do
		B.soldier(m, CFrame.new(x - w * 0.3 + i * 2.4, 0, z + d * 0.3), "#5e6b45")
	end
end
BUILD.artillery = function(m, x, z, w, d, lvl)
	B.cyl(m, w * 0.75, 1.8, x, 0, z, "#b9a77a", Enum.Material.Fabric)
	B.cyl(m, w * 0.55, 1.9, x, 0, z, "#a68f63", Enum.Material.Ground)
	local k = 1 + math.min(lvl, 25) * 0.02
	local barrel = CFrame.new(x, 3.4, z) * CFrame.Angles(0, math.rad(-35), math.rad(25))
	B.cylH(m, 1 * k, 9 * k, barrel * CFrame.new(3 * k, 0, 0), "#4a5238", Enum.Material.Metal)
	B.box(m, 3.4, 2.4, 3, x, 1.9, z, "#56603e", Enum.Material.Metal)
	for _, sgn in { -1, 1 } do
		B.cylH(m, 2.4, 0.5, CFrame.new(x, 2.1, z + sgn * 1.8) * CFrame.Angles(0, math.pi / 2, 0), "#2a2a2a")
	end
	B.box(m, 2, 1.2, 1.4, x + w * 0.3, 0, z + d * 0.3, "#6b4a2a", Enum.Material.WoodPlanks)
end
BUILD.tankfactory = function(m, x, z, w, d, lvl)
	local k = h(lvl)
	B.box(m, w * 0.85, 0.6, d * 0.8, x, 0, z, "#7a7a74", Enum.Material.Concrete)
	B.cylH(m, w * 0.62 * k, d * 0.6, CFrame.new(x, 0.6, z - d * 0.1) * CFrame.Angles(0, math.pi / 2, 0), "#5f676f", Enum.Material.CorrodedMetal)
	B.box(m, w * 0.4, 4.5 * k, 0.3, x, 0.6, z - d * 0.4, "#3a3f44", Enum.Material.DiamondPlate)
	B.tank(m, CFrame.new(x + w * 0.22, 0.6, z + d * 0.3) * CFrame.Angles(0, math.rad(20), 0), lvl >= 10 and "#5c6b4a" or "#6b6a4a", 0.9)
end
BUILD.hospital = function(m, x, z, w, d, lvl)
	local k = h(lvl)
	B.box(m, w * 0.75, 6 * k, d * 0.5, x, 0, z, "#efefe8", Enum.Material.Concrete)
	B.box(m, w * 0.78, 0.5, d * 0.53, x, 6 * k, z, "#cfcfc8", Enum.Material.Concrete)
	B.box(m, 5, 0.2, 1.4, x, 6.5 * k, z, "#c8322b", Enum.Material.Neon)
	B.box(m, 1.4, 0.2, 5, x, 6.5 * k, z, "#c8322b", Enum.Material.Neon)
	B.windows(m, 4, w * 0.6, 3, x, z, -d * 0.26)
	B.gable(m, 4, 5, x + w * 0.3, 0, z + d * 0.3, "#d8d0bb", Enum.Material.Fabric, math.pi / 2)
end
BUILD.lab = function(m, x, z, w, d, lvl)
	local k = h(lvl)
	B.box(m, w * 0.7, 7 * k, d * 0.55, x, 0, z, "#9aa0a6", Enum.Material.Concrete)
	B.windows(m, 4, w * 0.6, 4, x, z, -d * 0.28)
	B.cyl(m, 0.8, 5, x + w * 0.15, 7 * k, z, "#c0c0c0", Enum.Material.Metal)
	B.part(m, Vector3.new(0.6, 7, 7), CFrame.new(x + w * 0.15, 7 * k + 6, z) * CFrame.Angles(0, math.rad(30), math.rad(30)) * CFrame.Angles(0, 0, math.pi / 2), "#d9d9d9", Enum.Material.Metal, Enum.PartType.Cylinder)
end
BUILD.command = function(m, x, z, w, d, lvl)
	local k = h(lvl)
	B.box(m, w * 0.75, 7 * k, d * 0.6, x, 0, z, "#5e6b45", Enum.Material.Concrete)
	B.box(m, w * 0.8, 0.6, d * 0.65, x, 7 * k, z, "#3d4630", Enum.Material.Concrete)
	B.windows(m, 4, w * 0.6, 4, x, z, -d * 0.31)
	B.cyl(m, 0.35, 10, x - w * 0.2, 7 * k, z, "#c0c0c0", Enum.Material.Metal)
	B.cyl(m, 0.35, 7, x - w * 0.1, 7 * k, z + 1.5, "#c0c0c0", Enum.Material.Metal)
	B.flag(m, x + w * 0.25, 7 * k, z, 7, "#e9b949")
end
BUILD.depot = function(m, x, z, w, d, lvl)
	local k = h(lvl)
	B.box(m, w * 0.85, 4.5 * k, d * 0.6, x, 0, z, "#8d8d86", Enum.Material.Concrete)
	B.box(m, w * 0.4, 3.5 * k, 0.3, x, 0, z - d * 0.31, "#4a4e52", Enum.Material.DiamondPlate)
	for i = 0, 2 do
		B.box(m, 2, 2, 2, x - w * 0.3 + i * 2.3, 0, z + d * 0.38, "#7a5a32", Enum.Material.WoodPlanks)
	end
end
BUILD.embassy = function(m, x, z, w, d, lvl)
	local k = h(lvl)
	B.box(m, w * 0.75, 6 * k, d * 0.5, x, 0, z, "#e0d6bd", Enum.Material.Limestone)
	B.gable(m, w * 0.78, d * 0.53, x, 6 * k, z, "#5a4a3a")
	B.windows(m, 4, w * 0.6, 3, x, z, -d * 0.26)
	for i, c in { "#3d5a80", "#c8322b", "#e9b949" } do
		B.flag(m, x - w * 0.3 + (i - 1) * w * 0.3, 0, z - d * 0.42, 9, c)
	end
end

-- ---------- placas e bolhas (BillboardGui no PlayerGui para serem clicáveis) ----------
local function bill(name: string, adornee: BasePart, size: UDim2, offY: number, onTop: boolean?)
	local b = Instance.new("BillboardGui")
	b.Name = name
	b.Adornee = adornee
	b.Size = size
	b.StudsOffsetWorldSpace = Vector3.new(0, offY, 0)
	b.AlwaysOnTop = onTop or false
	b.LightInfluence = 0
	b.MaxDistance = 600
	b.ResetOnSpawn = false
	b.Parent = gui
	return b
end

type SlotView = { model: Model?, key: string, anchor: Part?, badge: BillboardGui?, bubble: BillboardGui?, sign: BillboardGui?, bubbleAmt: TextLabel?, bubbleRes: string? }
local views: { [string]: SlotView } = {}

local function clear(v: SlotView)
	for _, k in { "model", "badge", "bubble", "sign" } do
		local o = (v :: any)[k]
		if o then
			o:Destroy()
			;(v :: any)[k] = nil
		end
	end
end

local function rebuild(s, sl, v: SlotView, lvl: number, inQueue: boolean, unlocked: boolean)
	clear(v)
	local m = Instance.new("Model")
	m.Name = sl.id
	m:SetAttribute("Tap", "slot:" .. sl.id)
	local c = City.slotCenter(sl)
	local w, d = sl.w * C, sl.d * C
	-- terreno
	B.part(m, Vector3.new(w, 0.3, d), CFrame.new(c.X, 0.55, c.Z), unlocked and "#8f7a52" or "#6b5f48", Enum.Material.Ground)
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(c.X, 6, c.Z), "#ffffff")
	anchor.Transparency = 1
	anchor.CastShadow = false
	v.anchor = anchor
	if lvl > 0 then
		local fn = BUILD[sl.type]
		if fn then
			fn(m, c.X, c.Z, w, d, lvl)
		end
	end
	if inQueue then
		-- andaimes
		for _, p in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			B.box(m, 0.5, 14, 0.5, c.X + p[1] * w * 0.45, 0, c.Z + p[2] * d * 0.45, "#b08850", Enum.Material.Wood)
		end
		for _, y in { 5, 10 } do
			B.box(m, w * 0.92, 0.4, 0.4, c.X, y, c.Z - d * 0.45, "#b08850", Enum.Material.Wood)
			B.box(m, w * 0.92, 0.4, 0.4, c.X, y, c.Z + d * 0.45, "#b08850", Enum.Material.Wood)
		end
		B.box(m, 0.8, 18, 0.8, c.X + w * 0.5, 0, c.Z, "#e9b949", Enum.Material.Metal)
		B.box(m, 12, 0.8, 0.8, c.X + w * 0.5 - 5, 18, c.Z, "#e9b949", Enum.Material.Metal)
	end
	m.Parent = slotsFolder
	v.model = m
	local topY = 8 + (sl.type == "hq" and 12 or 4)
	if not unlocked then
		local b = bill("Lock_" .. sl.id, anchor, UDim2.fromOffset(70, 26), 0)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundColor3 = Color3.fromHex("#1d2117")
		l.BackgroundTransparency = 0.25
		l.Text = "🔒 QG " .. sl.unlock
		l.TextColor3 = Color3.fromHex("#d8c99b")
		l.Font = Enum.Font.BuilderSansBold
		l.TextSize = 14
		l.Parent = b
		Instance.new("UICorner").Parent = l
		v.sign = b
	elseif lvl == 0 and not inQueue then
		local b = bill("Plus_" .. sl.id, anchor, UDim2.fromOffset(34, 34), 0, true)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromScale(1, 1)
		btn.BackgroundColor3 = Color3.fromHex("#e9b949")
		btn.Text = "+"
		btn.TextSize = 24
		btn.Font = Enum.Font.BuilderSansBold
		btn.TextColor3 = Color3.fromHex("#1d2117")
		btn.Parent = b
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(1, 0)
		cr.Parent = btn
		btn.Activated:Connect(function()
			if City.onSlot then
				City.onSlot(sl.id)
			end
		end)
		v.sign = b
	end
	if lvl > 0 then
		local b = bill("Lv_" .. sl.id, anchor, UDim2.fromOffset(30, 30), topY - 6)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundColor3 = Color3.fromHex("#1d2117")
		l.Text = tostring(lvl)
		l.TextColor3 = Color3.fromHex("#e9b949")
		l.Font = Enum.Font.Oswald
		l.TextSize = 16
		l.Parent = b
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(1, 0)
		cr.Parent = l
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromHex("#e9b949")
		st.Thickness = 1.5
		st.Parent = l
		v.badge = b
	end
end

local function updateBubble(s, sl, v: SlotView)
	local b = s.b[sl.id]
	local res = Data.BUILDINGS[sl.type].prod
	local show = res ~= nil and b ~= nil and (b.acc or 0) >= 1 and v.anchor ~= nil
	if show and not v.bubble then
		local bb = bill("Bubble_" .. sl.id, v.anchor :: Part, UDim2.fromOffset(58, 58), 14, true)
		local btn = Instance.new("TextButton")
		btn.Name = "Btn"
		btn.Size = UDim2.fromScale(1, 1)
		btn.BackgroundColor3 = Color3.fromHex("#f3ecd6")
		btn.Text = ""
		btn.Parent = bb
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(1, 0)
		cr.Parent = btn
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromHex("#1d2117")
		st.Thickness = 2
		st.Parent = btn
		local icon = Instance.new("TextLabel")
		icon.BackgroundTransparency = 1
		icon.Size = UDim2.new(1, 0, 0.62, 0)
		icon.Text = Data.RES_ICON[res]
		icon.TextSize = 24
		icon.Parent = btn
		local amt = Instance.new("TextLabel")
		amt.BackgroundTransparency = 1
		amt.Position = UDim2.fromScale(0, 0.55)
		amt.Size = UDim2.new(1, 0, 0.4, 0)
		amt.Font = Enum.Font.BuilderSansBold
		amt.TextSize = 13
		amt.TextColor3 = Color3.fromHex("#1d2117")
		amt.Parent = btn
		btn.Activated:Connect(function()
			if City.onCollect then
				City.onCollect(sl.id)
			end
		end)
		v.bubble = bb
		v.bubbleAmt = amt
		-- balança de leve
		TweenService:Create(bb, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffsetWorldSpace = Vector3.new(0, 15.5, 0) }):Play()
	elseif not show and v.bubble then
		v.bubble:Destroy()
		v.bubble = nil
	end
	if v.bubbleAmt and b then
		v.bubbleAmt.Text = U.fmt(b.acc or 0)
	end
end

function City.update(s)
	local castle = G.castle(s)
	for _, sl in Data.SLOTS do
		local v = views[sl.id]
		if not v then
			v = { key = "" }
			views[sl.id] = v
		end
		local lvl = G.lvl(s, sl.id)
		local inQueue = G.buildingInQueue(s, sl.id) ~= nil
		local unlocked = castle >= sl.unlock
		local key = lvl .. "|" .. tostring(inQueue) .. "|" .. tostring(unlocked)
		if key ~= v.key then
			v.key = key
			rebuild(s, sl, v, lvl, inQueue, unlocked)
		end
		updateBubble(s, sl, v)
	end
end

function City.setVisible(on: boolean)
	root.Parent = on and workspace or nil
	for _, v in views do
		for _, k in { "badge", "bubble", "sign" } do
			local o = (v :: any)[k]
			if o then
				o.Enabled = on
			end
		end
	end
end

-- posição de um terreno (tutorial)
function City.slotPos(id: string): Vector3?
	local sl = Data.SLOT_BY_ID[id]
	return sl and City.slotCenter(sl) + Vector3.new(0, 10, 0) or nil
end
function City.bubbleButton(id: string): GuiObject?
	local v = views[id]
	if v and v.bubble and v.bubble.Enabled then
		return v.bubble:FindFirstChild("Btn") :: GuiObject?
	end
	return nil
end

scenery()
return City
