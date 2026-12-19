-- 7x Kingdom — Caça ao Tesouro no mapa-múndi: o X vermelho do esconderijo com o facho de luz na cor
-- da qualidade, o jipe dos sapadores saindo da base, a equipe cavando com pás e o baú que se abre
-- com moedas e brilho quando o tesouro sai (efeito "treasure" vindo do servidor).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local M = Enum.Material

return function(World: any, folder: Instance)
	local Dig = {}
	local cur: { key: string, model: Model, gui: BillboardGui? }? = nil
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local function noQuery(m: Instance)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanQuery = false
				d.CanTouch = false
			end
		end
	end
	local function label(adornee: BasePart, text: string, color: string)
		local b = Instance.new("BillboardGui")
		b.Adornee = adornee
		b.Size = UDim2.fromOffset(190, 24)
		b.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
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
		l.Parent = b
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0, 6)
		cr.Parent = l
		b.Parent = gui
		if World.trackLabel then
			World.trackLabel(b)
		end
		return b
	end

	-- jipe com dois sapadores (frente para -Z)
	local function jeep(parent: Instance): Model
		local m = Instance.new("Model")
		m.Name = "JipeSapadores"
		B.root(m)
		B.box(m, 2.6, 0.9, 4.6, 0, 0.6, 0, "#56603e", M.Metal)
		B.box(m, 2.4, 0.5, 1.6, 0, 1.5, -1.4, "#4d5637", M.Metal)
		B.box(m, 2.4, 0.9, 0.12, 0, 1.95, -0.55, "#20262e", M.Glass)
		B.cylH(m, 1, 0.3, CFrame.new(0, 1.4, 2.4) * CFrame.Angles(0, math.pi / 2, 0), "#1e1e1e")
		for _, w in { { 1.35, -1.5 }, { -1.35, -1.5 }, { 1.35, 1.5 }, { -1.35, 1.5 } } do
			B.cylH(m, 1.1, 0.5, CFrame.new(w[1], 0.55, w[2]), "#1e1e1e")
		end
		B.soldier(m, CFrame.new(0.6, 1, 0.2), "#5e6b45")
		B.soldier(m, CFrame.new(-0.6, 1, 0.9), "#5e6b45")
		-- pás e picareta na traseira
		B.part(m, Vector3.new(0.2, 0.2, 2.6), CFrame.new(0.9, 1.3, 1.6) * CFrame.Angles(0.3, 0, 0), "#6b4a2a", M.Wood)
		B.part(m, Vector3.new(0.2, 0.2, 2.6), CFrame.new(-0.9, 1.3, 1.6) * CFrame.Angles(0.3, 0, 0), "#6b4a2a", M.Wood)
		m.Parent = parent
		return m
	end

	-- o esconderijo: X vermelho, placa com o mapa velho e o facho de luz da qualidade
	local function site(m: Model, p: Vector3, tier)
		local col = tier.col
		local mound = B.part(m, Vector3.new(0.8, 6, 6), CFrame.new(p + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), "#7a5a36", M.Ground, Enum.PartType.Cylinder)
		mound.CastShadow = false
		for _, a in { math.pi / 4, -math.pi / 4 } do
			local bar = B.part(m, Vector3.new(0.9, 0.3, 6.4), CFrame.new(p + Vector3.new(0, 0.72, 0)) * CFrame.Angles(0, a, 0), "#c0392b", M.SmoothPlastic)
			bar.CastShadow = false
		end
		-- placa com o mapa preso
		B.cyl(m, 0.3, 3.6, p.X + 3.6, 0, p.Z - 2.6, "#5a4a32", M.Wood)
		local board = B.part(m, Vector3.new(2.4, 1.6, 0.2), CFrame.new(p.X + 3.6, 3.2, p.Z - 2.5), "#6b4a2a", M.WoodPlanks)
		B.part(m, Vector3.new(2, 1.2, 0.05), board.CFrame * CFrame.new(0, 0, 0.13), "#e8dcb0", M.SmoothPlastic)
		B.part(m, Vector3.new(0.5, 0.08, 0.06), board.CFrame * CFrame.new(0.3, 0.1, 0.17) * CFrame.Angles(0, 0, 0.8), "#c0392b", M.SmoothPlastic)
		B.part(m, Vector3.new(0.5, 0.08, 0.06), board.CFrame * CFrame.new(0.3, 0.1, 0.17) * CFrame.Angles(0, 0, -0.8), "#c0392b", M.SmoothPlastic)
		-- facho de luz
		local beam = B.cyl(m, 1.6, 34, p.X, 0.4, p.Z, col, M.Neon)
		beam.Transparency = 0.72
		beam.CastShadow = false
		local glow = B.cyl(m, 3.2, 0.3, p.X, 0.5, p.Z, col, M.Neon)
		glow.Transparency = 0.4
		glow.CastShadow = false
		Anim.spin(glow, 1.2)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex(col)
		light.Range = 18
		light.Brightness = tier.id >= 3 and 3 or 1.6
		light.Parent = glow
		-- moeda girando no alto do facho
		local coin = B.part(m, Vector3.new(0.3, 2.2, 2.2), CFrame.new(p + Vector3.new(0, 9, 0)) * CFrame.Angles(0, 0, math.pi / 2), "#e9b949", M.Metal, Enum.PartType.Cylinder)
		coin.CastShadow = false
		Anim.add(coin, function(t: number)
			return CFrame.new(p + Vector3.new(0, 9 + math.sin(t * 2) * 0.6, 0)) * CFrame.Angles(0, t * 2.4, math.pi / 2)
		end)
		return mound
	end

	-- equipe cavando: três sapadores com pás subindo e descendo, monte de terra e caixotes
	local function crew(m: Model, p: Vector3)
		local hole = B.part(m, Vector3.new(0.85, 3.6, 3.6), CFrame.new(p + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2), "#2b2117", M.Ground, Enum.PartType.Cylinder)
		hole.CastShadow = false
		for i = 0, 2 do
			local a = i / 3 * math.pi * 2 + 0.4
			local sp = p + Vector3.new(math.cos(a) * 2.8, 0, math.sin(a) * 2.8)
			local cf = CFrame.lookAt(sp, Vector3.new(p.X, 0, p.Z))
			B.soldier(m, cf, "#5e6b45")
			local pivot = cf * CFrame.new(0.5, 1.4, -0.3)
			local handle = B.part(m, Vector3.new(0.18, 0.18, 2.4), pivot * CFrame.new(0, 0, -1) * CFrame.Angles(-0.6, 0, 0), "#6b4a2a", M.Wood)
			local blade = B.part(m, Vector3.new(0.7, 0.08, 0.8), pivot * CFrame.new(0, -0.9, -2.2) * CFrame.Angles(-0.6, 0, 0), "#8a8a86", M.Metal)
			for _, part in { handle, blade } do
				local off = pivot:ToObjectSpace(part.CFrame)
				local ph = i * 2.1
				Anim.add(part, function(t: number)
					return pivot * CFrame.Angles(math.sin(t * 5 + ph) * 0.45, 0, 0) * off
				end)
			end
			-- torrões de terra voando
			local clod = B.part(m, Vector3.new(0.5, 0.5, 0.5), CFrame.new(sp), "#7a5a36", M.Ground, Enum.PartType.Ball)
			clod.CastShadow = false
			local out = Vector3.new(math.cos(a), 0, math.sin(a)) * 4.6
			Anim.add(clod, function(t: number)
				local f = ((t * 0.9 + i * 0.33) % 1)
				return CFrame.new(p + out * f + Vector3.new(0, 0.5 + math.sin(f * math.pi) * 3, 0))
			end)
		end
		local pile = B.part(m, Vector3.new(2.4, 2.6, 2.6), CFrame.new(p + Vector3.new(5.2, 0.4, 1.6)), "#7a5a36", M.Ground, Enum.PartType.Ball)
		pile.CastShadow = false
		B.crates(m, p.X - 5, p.Z + 3.4, 2, 7)
		B.lamp(m, p.X - 4.6, p.Z - 3.2)
	end

	local function clear()
		if cur then
			cur.model:Destroy()
			if cur.gui then
				cur.gui:Destroy()
			end
			cur = nil
		end
	end

	function Dig.update(s)
		local d = type(s.dig) == "table" and s.dig or nil
		local st = d and d.site
		if not st then
			clear()
			return
		end
		local ph = G.digPhase(s)
		local key = st.x .. ":" .. st.y .. ":" .. tostring(st.tier) .. ":" .. ph
		if cur and cur.key == key then
			return
		end
		clear()
		local tier = Data.DIG_TIERS[st.tier] or Data.DIG_TIERS[1]
		local m = Instance.new("Model")
		m.Name = "Esconderijo"
		local p = World.tilePos(st.x, st.y)
		local mound = site(m, p, tier)
		local text = tier.ic .. " " .. tier.name
		if ph == "dig" then
			crew(m, p)
			text ..= " · cavando"
		elseif ph == "travel" then
			-- o jipe sai da base e chega no esconderijo na hora certa
			local now = G.now()
			local left = math.max(1, (st.arrive or now) - now)
			local total = math.max(1, (st.arrive or now) - (st.start or now))
			local h = World.tilePos(s.world.home.x, s.world.home.y)
			local from = h:Lerp(p, math.clamp(1 - left / total, 0, 1))
			local to = p + (h - p).Unit * 6
			local j = jeep(m)
			Anim.once(j, { Vector3.new(from.X, 0, from.Z), Vector3.new(to.X, 0, to.Z) }, math.max(0.5, (to - from).Magnitude / left), 0)
			text ..= " · sapadores a caminho"
		end
		noQuery(m)
		m.Parent = folder
		cur = { key = key, model = m, gui = label(mound, text, tier.col) }
	end

	-- o baú se abre: tampa gira, moedas sobem e um clarão na cor da qualidade
	function Dig.reveal(x: number, y: number, tierId: number)
		local tier = Data.DIG_TIERS[tierId] or Data.DIG_TIERS[1]
		local p = World.tilePos(x, y)
		local m = Instance.new("Model")
		m.Name = "BauAberto"
		local wood = tierId >= 3 and "#7a4a1a" or (tierId == 2 and "#3e4a5a" or "#6b5a3a")
		B.box(m, 4, 2.2, 2.6, p.X, 0, p.Z, wood, M.WoodPlanks)
		B.box(m, 4.1, 0.3, 2.7, p.X, 1.2, p.Z, "#e9b949", M.Metal)
		local hinge = CFrame.new(p.X, 2.2, p.Z - 1.3)
		local lid = B.part(m, Vector3.new(4, 0.8, 2.6), hinge * CFrame.new(0, 0.4, 1.3), wood, M.WoodPlanks)
		local gold = B.part(m, Vector3.new(3.6, 0.4, 2.2), CFrame.new(p.X, 2.1, p.Z), "#ffd34a", M.Neon)
		gold.CastShadow = false
		-- moedas e pedras por cima do ouro
		for i = 0, 6 do
			local a = i / 7 * math.pi * 2
			local c = B.part(m, Vector3.new(0.7, 0.7, 0.7), CFrame.new(p.X + math.cos(a) * 1.2, 2.45 + (i % 2) * 0.2, p.Z + math.sin(a) * 0.6), "#e9b949", M.Metal, Enum.PartType.Ball)
			c.CastShadow = false
		end
		if tierId >= 2 then
			local gem = B.part(m, Vector3.new(0.9, 0.9, 0.9), CFrame.new(p.X, 2.8, p.Z) * CFrame.Angles(0.6, 0.8, 0), tierId >= 3 and "#5fd0ff" or "#c0392b", M.Glass)
			gem.CastShadow = false
			Anim.spin(gem, 2)
		end
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex(tier.col)
		light.Range = 24
		light.Brightness = 4
		light.Parent = gold
		noQuery(m)
		m.Parent = folder
		local off = hinge:ToObjectSpace(lid.CFrame)
		local t0: number? = nil
		local function since(t: number): number
			if not t0 then
				t0 = t
			end
			return t - (t0 :: number)
		end
		Anim.add(lid, function(t: number)
			local f = math.clamp(since(t) / 0.6, 0, 1)
			return hinge * CFrame.Angles(-f * 1.9, 0, 0) * off
		end)
		for i = 1, 14 do
			local c = B.part(m, Vector3.new(0.2, 0.9, 0.9), CFrame.new(p + Vector3.new(0, 2.4, 0)) * CFrame.Angles(0, 0, math.pi / 2), "#e9b949", M.Metal, Enum.PartType.Cylinder)
			c.CastShadow = false
			local a = i / 14 * math.pi * 2
			local dir = Vector3.new(math.cos(a), 0, math.sin(a)) * (2 + (i % 3))
			Anim.add(c, function(t: number)
				local f = math.clamp((since(t) - 0.3) / 1.4, 0, 1)
				return CFrame.new(p + dir * f + Vector3.new(0, 2.4 + math.sin(f * math.pi) * 7, 0)) * CFrame.Angles(f * 9, a, math.pi / 2)
			end)
		end
		local flash = B.part(m, Vector3.new(2, 2, 2), CFrame.new(p + Vector3.new(0, 3, 0)), tier.col, M.Neon, Enum.PartType.Ball)
		flash.Transparency = 0.3
		flash.CastShadow = false
		TweenService:Create(flash, TweenInfo.new(0.9), { Size = Vector3.new(16, 16, 16), Transparency = 1 }):Play()
		task.delay(7, function()
			m:Destroy()
		end)
		return m
	end

	return Dig
end
