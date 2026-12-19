-- 7x Kingdom — base 3D do jogador (montada no cliente a partir do estado)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local AR = require(Shared:WaitForChild("Armory"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Scene = require(script.Parent:WaitForChild("CityScene"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Figure = require(script.Parent:WaitForChild("Figure"))
local Units = require(script.Parent:WaitForChild("Units"))
local Decor = require(script.Parent:WaitForChild("Decor"))
local Pets = require(script.Parent:WaitForChild("Pets"))
local Heli = require(script.Parent:WaitForChild("Heli"))
local Siren = require(script.Parent:WaitForChild("Siren"))
local Activity = require(script.Parent:WaitForChild("Activity"))
local Vehicles = require(script.Parent:WaitForChild("Vehicles"))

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

local paradeDot: Frame? = nil -- aviso do desfile liberado (placa da tribuna)
local updateXmas: (s: any) -> () -- definida mais abaixo (árvore de Natal)
local updatePad: (s: any) -> () -- foguete na rampa do Centro Espacial
local updateDrops: (s: any) -> () -- caixas da Ponte Aérea
local updateFire: (s: any) -> () -- incêndio depois de uma defesa perdida
local updateHarbor: (s: any) -> () -- navios do porto dos comboios
local launching = false
local launchHolder: Model? = nil
local spaceDot: Frame? = nil
City.onSlot = nil :: ((string) -> ())?
City.onCollect = nil :: ((string) -> ())?
City.onCollected = nil :: ((string, number, Vector3) -> ())? -- recurso, quantidade, posição (ícones voando para o topo)

function City.slotCenter(sl): Vector3
	return Vector3.new((sl.gx + sl.w / 2) * C, 0, (sl.gy + sl.d / 2) * C)
end

-- ---------- edifícios (modelos em CityBuild) ----------
local BUILD = require(script.Parent:WaitForChild("CityBuild"))

-- ---------- efeitos ----------
-- anel dourado que se expande e faíscas subindo (nível novo)
function City.levelFx(pos: Vector3, big: boolean?)
	local ring = B.part(root, Vector3.new(0.3, 4, 4), CFrame.new(pos + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), "#ffd36b", Enum.Material.Neon, Enum.PartType.Cylinder)
	ring.CastShadow = false
	ring.Transparency = 0.1
	local size = big and 46 or 30
	TweenService:Create(ring, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, size, size), Transparency = 1 }):Play()
	task.delay(1, function()
		ring:Destroy()
	end)
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		local sp = B.ball(root, 0.8, pos.X + math.cos(a) * 3, 3, pos.Z + math.sin(a) * 3, "#ffe69a", Enum.Material.Neon)
		sp.CastShadow = false
		TweenService:Create(sp, TweenInfo.new(1.1 + (i % 3) * 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos + Vector3.new(math.cos(a) * 9, 16 + (i % 4) * 3, math.sin(a) * 9), Transparency = 1 }):Play()
		task.delay(1.6, function()
			sp:Destroy()
		end)
	end
end
-- texto que sobe e some (coleta, nível)
function City.floatText(adornee: BasePart, text: string, color: string?)
	local b = Instance.new("BillboardGui")
	b.Adornee = adornee
	b.Size = UDim2.fromOffset(160, 40)
	b.StudsOffsetWorldSpace = Vector3.new(0, 12, 0)
	b.AlwaysOnTop = true
	b.LightInfluence = 0
	b.ResetOnSpawn = false
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.Oswald
	l.TextSize = 26
	l.Text = text
	l.TextColor3 = Color3.fromHex(color or "#ffe69a")
	l.TextStrokeTransparency = 0.2
	l.Parent = b
	b.Parent = gui
	TweenService:Create(b, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(0, 24, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.5, function()
		b:Destroy()
	end)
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

-- altura do platô de cada tipo de lote (a defesa fica colada na muralha, sem platô)
local function plateauH(sl): number
	if sl.type == "defense" then
		return 0
	end
	return sl.type == "hq" and 3.8 or 2.8
end
City.plateauH = plateauH
-- desenha o platô: saia de pedra larga embaixo, corpo de rocha, topo de grama (ou terra), pedras nos cantos e escadinha
local ROCK, ROCK_DK, ROCK_LT = "#9c927e", "#7f776a", "#b3a994"
local function plateau(m: Model, sl, c: Vector3, w: number, d: number, lvl: number, unlocked: boolean): number
	local h = plateauH(sl)
	if h <= 0 then
		return 0
	end
	local pw, pd = w * 0.97, d * 0.97
	local rock = unlocked and ROCK or ROCK_DK
	B.part(m, Vector3.new(pw + 1.4, h * 0.5, pd + 1.4), CFrame.new(c.X, h * 0.25, c.Z), ROCK_DK, Enum.Material.Slate)
	B.part(m, Vector3.new(pw, h - 0.3, pd), CFrame.new(c.X, (h - 0.3) / 2, c.Z), rock, Enum.Material.Rock)
	-- faixa clara logo abaixo do topo (borda iluminada)
	B.part(m, Vector3.new(pw + 0.3, 0.35, pd + 0.3), CFrame.new(c.X, h - 0.45, c.Z), ROCK_LT, Enum.Material.Rock)
	local top = lvl == 0 and (unlocked and "#9b8358" or "#7d6e52") or "#7fae4a"
	B.part(m, Vector3.new(pw - 0.2, 0.4, pd - 0.2), CFrame.new(c.X, h - 0.1, c.Z), top, lvl == 0 and Enum.Material.Ground or Enum.Material.Grass)
	-- pedras encravadas nos cantos (tamanho varia com a posição para não ficar tudo igual)
	for i, k in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local r = 1.6 + ((sl.gx * 7 + sl.gy * 3 + i) % 3) * 0.5
		local p = B.part(m, Vector3.new(r * 1.3, r, r), CFrame.new(c.X + k[1] * pw / 2, h * 0.35, c.Z + k[2] * pd / 2) * CFrame.Angles(0, i * 0.9, 0.3), ROCK_LT, Enum.Material.Rock, Enum.PartType.Ball)
		p.CastShadow = false
	end
	-- pedras soltas no pé das encostas (lados virados para a câmera)
	for i, k in { { 0.55, 1 }, { 1, -0.4 }, { 1, 0.45 }, { -0.6, 1 } } do
		local r = 1.1 + ((sl.gx * 5 + sl.gy + i) % 3) * 0.35
		local p = B.part(m, Vector3.new(r * 1.4, r * 0.8, r), CFrame.new(c.X + k[1] * (pw / 2 + 0.6), r * 0.25, c.Z + k[2] * (pd / 2 + 0.6)) * CFrame.Angles(0, i * 1.3, 0), ROCK, Enum.Material.Rock, Enum.PartType.Ball)
		p.CastShadow = false
	end
	-- escadinha de pedra na frente (lado +Z, virado para a câmera)
	local steps = 3
	for i = 1, steps do
		local sh = h * (steps - i + 1) / (steps + 1)
		B.part(m, Vector3.new(3.4, sh, 1.1), CFrame.new(c.X, sh / 2, c.Z + pd / 2 + 0.55 + (i - 1) * 1.1), ROCK_LT, Enum.Material.Slate)
	end
	-- tufos de grama pendurados na borda
	if lvl > 0 then
		for _, k in { { -0.3, 1 }, { 0.32, 1 }, { 1, 0.2 }, { -1, -0.25 } } do
			local gx, gz = c.X + k[1] * pw / 2, c.Z + k[2] * pd / 2
			local g = B.part(m, Vector3.new(2.6, 0.9, 2.6), CFrame.new(gx, h - 0.35, gz), "#6f9e3f", Enum.Material.Grass, Enum.PartType.Ball)
			g.CastShadow = false
		end
	end
	return h
end

local function rebuild(s, sl, v: SlotView, lvl: number, inQueue: boolean, unlocked: boolean)
	B.setLift(0)
	local prev = (v :: any).lvl
	clear(v)
	;(v :: any).lvl = lvl
	if prev ~= nil and lvl > prev then
		local c0 = City.slotCenter(sl)
		task.defer(function()
			City.levelFx(c0, sl.type == "hq")
			if v.anchor then
				City.floatText(v.anchor, "Nível " .. lvl .. "!", "#ffe69a")
			end
		end)
	end
	local m = Instance.new("Model")
	m.Name = sl.id
	m:SetAttribute("Tap", "slot:" .. sl.id)
	local c = City.slotCenter(sl)
	local w, d = sl.w * C, sl.d * C
	-- platô de pedra com topo de grama: cada prédio fica num degrau acima das ruas
	local lift = plateau(m, sl, c, w, d, lvl, unlocked)
	B.setLift(lift)
	-- terreno vazio: chão batido com estacas nos cantos
	if lvl == 0 then
		B.part(m, Vector3.new(w * 0.8, 0.3, d * 0.8), CFrame.new(c.X, 0.2, c.Z), unlocked and "#8f7a52" or "#6b5f48", Enum.Material.Ground)
		for _, p in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			B.box(m, 0.4, 1.4, 0.4, c.X + p[1] * w * 0.38, 0, c.Z + p[2] * d * 0.38, unlocked and "#e9b949" or "#6b6b66", Enum.Material.Wood)
		end
	end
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
		-- andaimes, guindaste girando e poeira
		for _, p in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			B.box(m, 0.5, 12, 0.5, c.X + p[1] * w * 0.46, 0, c.Z + p[2] * d * 0.46, "#b08850", Enum.Material.Wood)
		end
		for _, y in { 4, 8, 12 } do
			for _, sz in { -1, 1 } do
				local p = B.box(m, w * 0.94, 0.3, 0.6, c.X, y, c.Z + sz * d * 0.46, "#c49a5c", Enum.Material.WoodPlanks)
				p.CastShadow = false
			end
		end
		local cx, cz = c.X - w * 0.5 + 1, c.Z - d * 0.5 + 1
		for i = 0, 4 do
			B.box(m, 1.2, 4, 1.2, cx, i * 4, cz, "#e9b949", Enum.Material.Metal)
		end
		local piv = CFrame.new(cx, 20, cz)
		local jib = B.box(m, 16, 0.9, 0.9, cx + 5, 20, cz, "#e9b949", Enum.Material.Metal)
		local cab = B.box(m, 1.6, 1.4, 1.6, cx, 20.9, cz, "#3a3a36", Enum.Material.Metal)
		local cw = B.box(m, 2, 1.6, 1.6, cx - 3, 18.6, cz, "#6b6b66", Enum.Material.Concrete)
		local hook = B.box(m, 0.15, 9, 0.15, cx + 10, 11.5, cz, "#2a2a2a", Enum.Material.Metal)
		local load = B.box(m, 2, 1, 2, cx + 10, 10.5, cz, "#8a6a3a", Enum.Material.WoodPlanks)
		for _, p in { jib, cab, cw, hook, load } do
			Anim.sway(p, piv, 1.1, 0.5, 0)
		end
		local dust = Instance.new("Smoke")
		dust.Color = Color3.fromHex("#c9b38f")
		dust.Size = 6
		dust.RiseVelocity = 1.5
		dust.Opacity = 0.12
		dust.Parent = anchor
	end
	B.setLift(0)
	m.Parent = slotsFolder
	v.model = m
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
		-- selo de nível no pé do prédio: bandeirinha azul inclinada com o número (estilo dos jogos de estratégia)
		local b = bill("Lv_" .. sl.id, anchor, UDim2.fromOffset(40, 28), -3.5)
		b.StudsOffset = Vector3.new(math.min(w, d) * 0.42, 0, 0)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.new(1, -6, 1, -6)
		f.Rotation = -8
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BorderSizePixel = 0
		f.Parent = b
		local gr = Instance.new("UIGradient")
		gr.Rotation = 90
		gr.Color = ColorSequence.new(Color3.fromHex("#3f8ee0"), Color3.fromHex("#1d4f9a"))
		gr.Parent = f
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0, 4)
		cr.Parent = f
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromHex("#0d2244")
		st.Thickness = 1.5
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = f
		-- faixa clara em cima (brilho)
		local sh = Instance.new("Frame")
		sh.Size = UDim2.new(1, -4, 0, 3)
		sh.Position = UDim2.fromOffset(2, 2)
		sh.BackgroundColor3 = Color3.fromHex("#9cc8ff")
		sh.BackgroundTransparency = 0.35
		sh.BorderSizePixel = 0
		sh.Parent = f
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Text = tostring(lvl)
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextStrokeTransparency = 0.3
		l.TextStrokeColor3 = Color3.fromHex("#0d2244")
		l.Font = Enum.Font.Oswald
		l.TextSize = 18
		l.Parent = f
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
		local amt = (v :: any).lastAmt
		if amt and amt >= 1 and v.anchor and res then
			City.floatText(v.anchor, "+" .. U.fmt(amt) .. " " .. Data.RES_ICON[res], "#f3ecd6")
			if City.onCollected then
				City.onCollected(res, amt, v.anchor.Position)
			end
		end
	end
	;(v :: any).lastAmt = b and b.acc or 0
	if v.bubbleAmt and b then
		v.bubbleAmt.Text = U.fmt(b.acc or 0)
	end
end

-- estátua do melhor comandante na praça do QG (troca quando surge um melhor)
local statue: { key: string, model: Model? } = { key = "" }
local function bestHero(s): string?
	local best, score = nil, -1
	for _, hd in s.heroes or {} do
		local h = Data.heroById(hd.id)
		if h then
			local sc = h.rarity * 1000 + (hd.stars or 0) * 100 + (hd.lvl or 1)
			if sc > score then
				best, score = hd.id, sc
			end
		end
	end
	return best
end
local function updateStatue(s)
	local id = bestHero(s)
	local key = id and (id .. ":" .. (Data.equippedSkins[id] or "")) or ""
	if key == statue.key then
		return
	end
	statue.key = key
	if statue.model then
		statue.model:Destroy()
		statue.model = nil
	end
	if not id then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Estatua"
	local x, z = 69.8, 69.8
	B.box(m, 4.4, 0.5, 4.4, x, 0.7, z, "#8f8a7c", Enum.Material.Concrete)
	B.box(m, 3.8, 1.1, 3.8, x, 1.2, z, "#b9b2a2", Enum.Material.Marble)
	local ok, fig = pcall(Figure.build, m, id, Data.equippedSkins[id])
	if ok and fig then
		-- de frente para a avenida e a câmera
		fig:PivotTo(CFrame.new(x, 2.3, z) * CFrame.Angles(0, math.rad(-135), 0))
	end
	m.Parent = root
	statue.model = m
end

-- Comandante da Guarnição em pé sobre o portão da muralha, olhando para fora (toque abre a escolha)
local guardView = { key = "", model = nil :: Model? }
local function updateGuard(s)
	local hd = G.guardHero(s)
	local id = hd and hd.id or nil
	local key = id and (id .. ":" .. (Data.equippedSkins[id] or "")) or ""
	if key == guardView.key then
		return
	end
	guardView.key = key
	if guardView.model then
		guardView.model:Destroy()
		guardView.model = nil
	end
	if not id then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Guarnicao"
	local x, y, z = 180, 11.7, Scene.AVE_Z
	-- sacos de areia em volta, mastro com flâmula e o comandante de frente para a estrada
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		B.part(m, Vector3.new(1.2, 0.7, 0.7), CFrame.new(x + math.cos(a) * 1.5, y + 0.35, z + math.sin(a) * 1.5) * CFrame.Angles(0, -a, 0), "#b9a77a", Enum.Material.Fabric)
	end
	B.flag(m, x - 1.2, y, z - 2.6, 4.5, "#e9b949")
	local ok, fig = pcall(Figure.build, m, id, Data.equippedSkins[id])
	if ok and fig then
		fig:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(-90), 0))
	end
	m:SetAttribute("Tap", "guard")
	m.Parent = root
	guardView.model = m
end

-- blindado da Oficina desfilando pelas avenidas (mesmo circuito do jipe, meia volta atrás dele),
-- com uma flâmula dourada no nível máximo
local showView = { key = "", model = nil :: Model? }
local function updateShowcase(s)
	local id = type(s.ws) == "table" and s.ws.show or ""
	local lv = id ~= "" and G.wsLevel(s, id) or 0
	local key = lv > 0 and (id .. ":" .. tostring(lv >= AR.WS_MAX)) or ""
	if key == showView.key then
		return
	end
	showView.key = key
	if showView.model then
		showView.model:Destroy()
		showView.model = nil
	end
	if key == "" then
		return
	end
	local m = Vehicles.build(root, id, 0.62, lv)
	if lv >= AR.WS_MAX then
		-- flâmula de honra fixa (sem balanço: o modelo inteiro se move pela avenida)
		B.part(m, Vector3.new(0.08, 2.2, 0.08), CFrame.new(-0.6, 2.9, 1.2), "#3a3a36", Enum.Material.Metal)
		B.part(m, Vector3.new(0.05, 0.6, 1.0), CFrame.new(-0.6, 3.7, 1.72), "#e9b949", Enum.Material.Fabric)
	end
	local az, ax = Scene.AVE_Z, Scene.AVE_X
	local pts = { Vector3.new(8, 0, az + 1.5), Vector3.new(ax - 1.5, 0, az + 1.5), Vector3.new(ax - 1.5, 0, 172), Vector3.new(ax + 1.5, 0, 172), Vector3.new(ax + 1.5, 0, az - 1.5), Vector3.new(172, 0, az - 1.5), Vector3.new(172, 0, az + 1.5), Vector3.new(ax + 1.5, 0, az + 1.5), Vector3.new(ax + 1.5, 0, 6), Vector3.new(ax - 1.5, 0, 6), Vector3.new(ax - 1.5, 0, az - 1.5), Vector3.new(8, 0, az - 1.5) }
	local total = 0
	for i, p in pts do
		total += (pts[i % #pts + 1] - p).Magnitude
	end
	Anim.path(m, pts, 14, 0.1, total / 2)
	m:SetAttribute("Tap", "ws")
	showView.model = m
end
City.showcase = function()
	return showView.model
end

-- decorações nos 8 espaços fixos (refaz só o espaço que mudou)
local decorFolder = Instance.new("Folder")
decorFolder.Name = "Decoracoes"
decorFolder.Parent = root
local decorViews: { [number]: { id: string, m: Model? } } = {}
local function updateDecor(s)
	local spots = s.decor and s.decor.spots or {}
	for i, p in Data.DECOR_SPOTS do
		local id = spots[tostring(i)] or ""
		local v = decorViews[i]
		if not v or v.id ~= id then
			if v and v.m then
				v.m:Destroy()
			end
			local m = id ~= "" and Decor.build(decorFolder, id, p[1], p[2]) or Decor.empty(decorFolder, p[1], p[2])
			if m then
				m:SetAttribute("Tap", "decor:" .. i)
				if v then
					City.levelFx(Vector3.new(p[1], 0, p[2]), false)
				end
			end
			decorViews[i] = { id = id, m = m }
		end
	end
end
function City.decorPos(i: number): Vector3?
	local p = Data.DECOR_SPOTS[i]
	return p and Vector3.new(p[1], 0, p[2]) or nil
end

local natShown: any = nil
function City.update(s)
	updateXmas(s)
	City.lastState = s
	updateDrops(s)
	updateFire(s)
	updateHarbor(s)
	if not launching then
		updatePad(s)
	end
	if spaceDot then
		spaceDot.Visible = G.spaceCheck(s) == nil
	end
	if paradeDot then
		paradeDot.Visible = G.paradeReady(s) > 0 and G.sumTroops(s.troops) >= Data.PARADE_MIN
	end
	updateStatue(s)
	updateGuard(s)
	updateDecor(s)
	updateShowcase(s)
	Pets.update(root, s)
	Heli.update(root, s)
	Siren.update(root, s, Scene.AVE_Z)
	Activity.update(root, s)
	-- bandeiras da base nas cores da nação escolhida
	if s.nation ~= natShown then
		natShown = s.nation
		local na = s.nation and Data.NATION_BY_ID[s.nation]
		if na then
			B.setNation(Color3.fromHex(na.c1), Color3.fromHex(na.c2))
		end
	end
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

-- tropas recém-treinadas saem do prédio, seguem pelas avenidas e entram na pista de treino
local OUT_ROUTE = {
	inf = { Vector3.new(110, 0, 110), Vector3.new(101, 0, 110), Vector3.new(101, 0, Scene.AVE_Z + 1.5), Vector3.new(24, 0, Scene.AVE_Z + 1.5), Vector3.new(24, 0, 50) },
	art = { Vector3.new(48, 0, 48), Vector3.new(48, 0, Scene.AVE_Z - 1.5), Vector3.new(24, 0, Scene.AVE_Z - 1.5), Vector3.new(24, 0, 50) },
	tnk = { Vector3.new(136, 0, 113.6), Vector3.new(136, 0, Scene.AVE_Z + 1.5), Vector3.new(24, 0, Scene.AVE_Z + 1.5), Vector3.new(24, 0, 50) },
}
local outFolder = Instance.new("Folder")
outFolder.Name = "TropasSaindo"
outFolder.Parent = root
function City.troopsOut(ty: string, tier: number, n: number?)
	local route = OUT_ROUTE[ty]
	if not route or #outFolder:GetChildren() > 40 then
		return
	end
	local count = math.clamp(math.ceil((n or 10) / 25), 2, 5)
	local gap = ty == "tnk" and 8.5 or (ty == "art" and 7 or 3.6)
	local speed = ty == "tnk" and 9 or (ty == "art" and 7 or 6)
	for k = 1, count do
		local holder = Instance.new("Model")
		holder.Name = "Coluna"
		local u = Units.build(holder, ty, tier)
		-- as unidades olham para +X; o Anim usa -Z como frente
		u:PivotTo(CFrame.Angles(0, math.pi / 2, 0))
		holder.WorldPivot = CFrame.new()
		holder.Parent = outFolder
		Anim.once(holder, route, speed, 0.1, (k - 1) * gap / speed)
	end
	City.levelFx(route[1], false)
end

-- Posto de Intendência: caminhão carregado sai pelo portão (remessa enviada) ou entra com a
-- bandeira da aliança (remessa recebida), pela avenida principal
local CARGO_COL = { food = "#c9a14a", steel = "#8a9096", oil = "#3a3a36", gold = "#e9b949" }
function City.supplyTruck(dir: string, res: string?)
	if #outFolder:GetChildren() > 40 then
		return
	end
	local lane = dir == "in" and 1.6 or -1.6
	local a, b = Vector3.new(118, 0, Scene.AVE_Z + lane), Vector3.new(262, 0, Scene.AVE_Z + lane)
	local route = dir == "in" and { b, a } or { a, b }
	for k = 1, 2 do
		local holder = Instance.new("Model")
		holder.Name = "Remessa"
		local t = B.truck(holder, dir == "in" and "#3d5a80" or "#4b5a34")
		-- carga à mostra: caixotes da cor do recurso sobre a carroceria
		for i = 0, 2 do
			B.box(t, 1.1, 0.9, 1.2, (i % 2 == 0) and -0.6 or 0.6, 2.65, -0.6 + i * 1.3, CARGO_COL[res or ""] or "#7a5a32", Enum.Material.WoodPlanks)
		end
		if dir == "in" then
			B.flag(t, 1.2, 1.5, -3.4, 2.4, "#e9b949")
		end
		holder.WorldPivot = CFrame.new()
		holder.Parent = outFolder
		Anim.once(holder, route, 11, 0, (k - 1) * 0.9)
	end
	City.levelFx(route[1], false)
	City.openGate(dir == "in" and 6.2 or 4.6, 5)
end
-- a cancela sobe para os caminhões passarem e desce depois
local gateHold = 0
function City.openGate(after: number, hold: number)
	task.delay(after, function()
		gateHold += 1
		local my = gateHold
		for i = 1, 12 do
			Scene.setGateBar(i / 12)
			task.wait(0.05)
		end
		task.wait(hold)
		if my ~= gateHold then
			return -- outra remessa chegou: deixa aberta para ela
		end
		for i = 11, 0, -1 do
			Scene.setGateBar(i / 12)
			task.wait(0.05)
		end
	end)
end

-- Natal: árvore enfeitada na praça do Museu e guirlanda no portão (só durante o evento de fim de ano)
local xmasModel: Model? = nil
local xmasDot: Frame? = nil
City.onXmas = nil :: (() -> ())?
local XMAS_POS = Vector3.new(232, 0, 45) -- na praça do Museu, de frente para a avenida
local function buildXmas()
	local m = Instance.new("Model")
	m.Name = "Natal"
	m:SetAttribute("Tap", "xmas")
	local x, z = XMAS_POS.X, XMAS_POS.Z
	local M = Enum.Material
	-- base, tronco e copa em camadas
	B.box(m, 4.4, 0.6, 4.4, x, 0.6, z, "#8f8a7c", M.Concrete)
	B.cyl(m, 0.9, 1.6, x, 1.2, z, "#5a3a22", M.Wood)
	-- galhos em camadas: saia larga e fina embaixo, miolo mais estreito por cima
	local tiers = { 6.2, 5.2, 4.3, 3.4, 2.6, 1.8 }
	for i, d in tiers do
		local y = 1.9 + (i - 1) * 1.3
		B.cyl(m, d, 0.45, x, y, z, "#1f5226", M.Grass)
		B.cyl(m, d * 0.78, 0.6, x, y + 0.45, z, "#2a6630", M.Grass)
		B.cyl(m, d * 0.55, 0.5, x, y + 1.05, z, "#347a3a", M.Grass)
	end
	B.cyl(m, 0.6, 1.2, x, 1.9 + 6 * 1.3, z, "#347a3a", M.Grass)
	-- bolas e luzinhas em espiral
	local cols = { "#d9343a", "#f2c94c", "#3d8ad9", "#f2efe6", "#c94cd9" }
	for k = 0, 34 do
		local f = k / 34
		local y = 2.3 + f * 6.6
		local r = 3.0 - f * 2.2
		local a = k * 0.95
		local ball = B.ball(m, k % 3 == 0 and 0.55 or 0.32, x + math.cos(a) * r, y, z + math.sin(a) * r, cols[k % #cols + 1], M.Neon)
		ball.CastShadow = false
	end
	-- estrela no topo
	for _, rot in { 0, math.pi / 4 } do
		B.part(m, Vector3.new(1.4, 1.4, 0.25), CFrame.new(x, 10.6, z) * CFrame.Angles(0, math.rad(-20), 0) * CFrame.Angles(0, 0, rot), "#ffd84a", M.Neon)
	end
	local glow = Instance.new("PointLight")
	glow.Range = 16
	glow.Brightness = 1.2
	glow.Color = Color3.fromHex("#ffd98a")
	glow.Shadows = false
	glow.Parent = m:GetChildren()[#m:GetChildren()]
	-- presentes embrulhados
	for i, g in { { -2.4, 1.6, "#c8322b", "#f2c94c" }, { 1.8, 2.3, "#3d6ad9", "#f2efe6" }, { 2.6, -1.4, "#2f8a3a", "#d9343a" }, { -1.6, -2.2, "#f2efe6", "#c8322b" } } do
		local sz = 0.9 + (i % 2) * 0.4
		local gx, gz = x + g[1], z + g[2]
		B.box(m, sz, sz, sz, gx, 0.9, gz, g[3], M.SmoothPlastic, i * 0.4)
		B.box(m, sz + 0.04, sz + 0.04, 0.18, gx, 0.88, gz, g[4], M.Fabric, i * 0.4)
		B.box(m, 0.18, sz + 0.04, sz + 0.04, gx, 0.88, gz, g[4], M.Fabric, i * 0.4)
	end
	-- guirlanda na viga do portão (lado de fora)
	local gx, gy, gz = 182.3, 10.6, Scene.AVE_Z
	for k = 0, 13 do
		local a = k / 14 * math.pi * 2
		B.ball(m, 0.75, gx, gy + math.sin(a) * 1.25, gz + math.cos(a) * 1.25, k % 2 == 0 and "#285c2d" or "#2f6a34", M.Grass).CastShadow = false
	end
	B.box(m, 0.3, 0.6, 1.0, gx + 0.2, gy - 1.5, gz, "#c8322b", M.Fabric)
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2 + 0.3
		B.ball(m, 0.3, gx + 0.35, gy + math.sin(a) * 1.25, gz + math.cos(a) * 1.25, "#d9343a", M.Neon).CastShadow = false
	end
	m.Parent = root
	return m
end
updateXmas = function(s)
	local on = G.xmasOn()
	if on and not xmasModel then
		xmasModel = buildXmas()
		-- placa tocável com aviso da caixa do dia
		local a = B.part(xmasModel :: Model, Vector3.new(1, 1, 1), CFrame.new(XMAS_POS + Vector3.new(0, 14, 0)), "#000000")
		a.Transparency = 1
		a.CanQuery = false
		local b = bill("XmasSign", a, UDim2.fromOffset(118, 34), 4, false)
		local btn = Instance.new("TextButton")
		btn.Name = "Btn"
		btn.Size = UDim2.fromScale(1, 1)
		btn.BackgroundColor3 = Color3.fromHex("#2f6a34")
		btn.Text = "🎄 Natal"
		btn.Font = Enum.Font.Oswald
		btn.TextSize = 20
		btn.TextColor3 = Color3.fromHex("#f3ecd6")
		btn.TextStrokeTransparency = 0.4
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0, 8)
		cr.Parent = btn
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromHex("#d9343a")
		st.Thickness = 1.5
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = btn
		btn.Parent = b
		btn.Activated:Connect(function()
			if City.onXmas then
				City.onXmas()
			end
		end)
		local dot = Instance.new("Frame")
		dot.Name = "Dot"
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.new(1, -2, 0, 2)
		dot.Size = UDim2.fromOffset(14, 14)
		dot.BackgroundColor3 = Color3.fromHex("#e0392b")
		local dc = Instance.new("UICorner")
		dc.CornerRadius = UDim.new(1, 0)
		dc.Parent = dot
		dot.Parent = btn
		xmasDot = dot
		TweenService:Create(b, TweenInfo.new(1.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffsetWorldSpace = Vector3.new(0, 6, 0) }):Play()
	elseif not on and xmasModel then
		xmasModel:Destroy()
		xmasModel, xmasDot = nil, nil
	end
	if xmasDot then
		xmasDot.Visible = G.xmasReady(s) > 0
	end
end

-- Desfile Militar: bandeiras, banda, tropas e aviões em formação pela avenida, com público nas calçadas
local paradeFolder: Folder? = nil
local function flagBearer(holder: Model)
	B.soldier(holder, CFrame.new(-0.3, 0, 0), "#2e3a26")
	B.cyl(holder, 0.2, 6, 0.4, 0, -0.2, "#d0d0d0", Enum.Material.Metal)
	B.ball(holder, 0.45, 0.4, 6.1, -0.2, "#e9b949", Enum.Material.Metal)
	local cols = B.natColors or { Color3.fromHex("#8b3a2b"), Color3.fromHex("#e9b949") }
	local a = B.part(holder, Vector3.new(0.12, 0.9, 2.6), CFrame.new(0.4, 5.35, 1.1), cols[1], Enum.Material.Fabric)
	local b = B.part(holder, Vector3.new(0.12, 0.9, 2.6), CFrame.new(0.4, 4.45, 1.1), cols[2], Enum.Material.Fabric)
	a.CastShadow, b.CastShadow = false, false
end
local function drummer(holder: Model, big: boolean)
	B.soldier(holder, CFrame.new(), "#2e3a5a")
	if big then
		B.cylH(holder, 1.3, 0.7, CFrame.new(0, 1.25, -0.75), "#e8e4d8")
		B.cylH(holder, 1.36, 0.16, CFrame.new(0, 1.25, -0.75), "#c8322b")
	else
		B.cyl(holder, 0.9, 0.5, 0, 1.0, -0.6, "#c8322b")
		B.cyl(holder, 0.92, 0.06, 0, 1.5, -0.6, "#e8e4d8")
	end
end
-- pessoa do público: roupa colorida, chapéu ou cabelo, às vezes uma bandeirinha
local function civilian(m: Instance, cf: CFrame, shirt: string, r: () -> number)
	local p = Instance.new("Model")
	p.Name = "Pessoa"
	B.part(p, Vector3.new(0.8, 0.8, 0.5), cf * CFrame.new(0, 0.4, 0), r() < 0.5 and "#2e3440" or "#5a4a3a", Enum.Material.Fabric)
	B.part(p, Vector3.new(0.9, 1.0, 0.55), cf * CFrame.new(0, 1.3, 0), shirt, Enum.Material.Fabric)
	B.part(p, Vector3.new(0.62, 0.62, 0.62), cf * CFrame.new(0, 2.1, 0), r() < 0.8 and "#e3b58e" or "#8a5a3a", Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	local k = r()
	if k < 0.4 then
		-- chapéu de aba
		B.part(p, Vector3.new(1.0, 0.08, 1.0), cf * CFrame.new(0, 2.34, 0), "#3a2e24", Enum.Material.Fabric, Enum.PartType.Cylinder).CFrame = cf * CFrame.new(0, 2.34, 0) * CFrame.Angles(0, 0, math.pi / 2)
		B.part(p, Vector3.new(0.5, 0.62, 0.62), cf * CFrame.new(0, 2.55, 0) * CFrame.Angles(0, 0, math.pi / 2), "#3a2e24", Enum.Material.Fabric, Enum.PartType.Cylinder)
	elseif k < 0.75 then
		B.part(p, Vector3.new(0.66, 0.3, 0.66), cf * CFrame.new(0, 2.32, 0.04), ({ "#2a1e14", "#6a4a2a", "#c9a45a", "#1b1b1b" })[math.floor(r() * 4) + 1], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
	if r() < 0.35 then
		-- bandeirinha erguida
		local cols = B.natColors or { Color3.fromHex("#8b3a2b"), Color3.fromHex("#e9b949") }
		B.part(p, Vector3.new(0.08, 1.6, 0.08), cf * CFrame.new(0.55, 2.4, -0.1), "#8a6a3a", Enum.Material.Wood)
		B.part(p, Vector3.new(0.05, 0.4, 0.7), cf * CFrame.new(0.55, 3.0, 0.25), cols[1], Enum.Material.Fabric)
		B.part(p, Vector3.new(0.05, 0.4, 0.7), cf * CFrame.new(0.55, 2.6, 0.25), cols[2], Enum.Material.Fabric)
	end
	p.Parent = m
end
function City.parade(best: { [string]: number })
	if paradeFolder then
		paradeFolder:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Desfile"
	folder.Parent = root
	paradeFolder = folder
	local z = Scene.AVE_Z
	local x0, x1 = 12, 336
	local speed = 6
	local function route(dz: number): { Vector3 }
		return { Vector3.new(x0, 0, z + dz), Vector3.new(x1, 0, z + dz) }
	end
	local t = 0 -- atraso acumulado de cada fileira
	local function rank(build: (Model) -> (), dz: number)
		local holder = Instance.new("Model")
		holder.Name = "Fileira"
		build(holder)
		holder.WorldPivot = CFrame.new()
		holder.Parent = folder
		Anim.once(holder, route(dz), speed, 0.1, t)
	end
	local function row(build: (Model) -> (), gap: number)
		for _, dz in { -1.7, 0, 1.7 } do
			rank(build, dz)
		end
		t += gap / speed
	end
	-- porta-bandeiras e banda
	row(flagBearer, 4)
	row(function(h)
		drummer(h, false)
	end, 3)
	row(function(h)
		drummer(h, true)
	end, 5)
	-- tropas: o melhor nível de cada tipo que o jogador tem
	local plan = { { "inf", 4, 3.6 }, { "art", 2, 7.5 }, { "tnk", 3, 9 } }
	for _, p in plan do
		local ty, n, gap = p[1] :: string, p[2] :: number, p[3] :: number
		local tier = best[ty]
		if tier then
			for _ = 1, n do
				rank(function(h)
					local u = Units.build(h, ty, tier)
					u:PivotTo(CFrame.Angles(0, math.pi / 2, 0))
				end, 0)
				t += gap / speed
			end
			t += 1.2
		end
	end
	local total = t + (x1 - x0) / speed
	-- esquadrilha passando sobre a tribuna quando o meio do desfile chega
	local tribX = Scene.TRIBUNE.X
	local mid = t * 0.5 + (tribX - x0) / speed
	local pSpeed = 34
	for i, off in { { 0, 0 }, { -7, 6 }, { 7, 6 } } do
		local pl = B.plane(folder, i == 1 and "#56603e" or "#6b7a52")
		local holder = Instance.new("Model")
		holder.Name = "Esquadrilha"
		pl.Parent = holder
		pl:PivotTo(CFrame.new())
		holder.WorldPivot = CFrame.new()
		holder.Parent = folder
		local startX = tribX - 260
		local delay = math.max(0, mid - (tribX - startX) / pSpeed) + off[2] / pSpeed
		Anim.once(holder, { Vector3.new(startX, 0, z + off[1]), Vector3.new(tribX + 260, 0, z + off[1]) }, pSpeed, 36, delay)
	end
	-- público nas calçadas do lado de fora do portão
	local r = U.rng(math.floor(os.clock() * 10) % 1000 + 1)
	local shirts = { "#c8322b", "#3d5a80", "#e9b949", "#f2efe6", "#5a7a3a", "#7a3b5a", "#d98a3a", "#4a4a52" }
	local crowd = Instance.new("Model")
	crowd.Name = "Publico"
	crowd.Parent = folder
	local x = 188
	while x < 330 do
		for _, side in { -1, 1 } do
			local onTribune = side == -1 and x < 212
			local onRoad = math.abs(x - 246) < 5
			if not onTribune and not onRoad and r() < 0.75 then
				local zz = z + side * (4.6 + r() * 2.2)
				local face = side == -1 and 0 or math.pi
				civilian(crowd, CFrame.new(x + r() * 1.4, 0.1, zz) * CFrame.Angles(0, face + (r() - 0.5) * 0.6, 0), shirts[math.floor(r() * #shirts) + 1], r)
			end
		end
		x += 2.2
	end
	-- confete sobre a tribuna (no jogo; o visualizador ignora partículas)
	local conf = B.part(folder, Vector3.new(30, 1, 14), CFrame.new(Scene.TRIBUNE.X, 18, z), "#ffffff")
	conf.Transparency = 1
	conf.CanCollide = false
	conf.CanQuery = false
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 40
	pe.Lifetime = NumberRange.new(4, 6)
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(40, 40)
	pe.Acceleration = Vector3.new(0, -3, 0)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-180, 180)
	pe.Size = NumberSequence.new(0.35)
	pe.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#e9b949")), ColorSequenceKeypoint.new(0.33, Color3.fromHex("#c8322b")), ColorSequenceKeypoint.new(0.66, Color3.fromHex("#f2efe6")), ColorSequenceKeypoint.new(1, Color3.fromHex("#3d8ad9")) })
	pe.Parent = conf
	task.delay(total + 2, function()
		if paradeFolder == folder then
			folder:Destroy()
			paradeFolder = nil
		end
	end)
	City.levelFx(Scene.TRIBUNE + Vector3.new(0, 6, 0), true)
	return total
end

-- ---------- Corrida Espacial: foguetes da plataforma ----------
-- monta o foguete de uma etapa (pivô na base, centro do foguete). Retorna o modelo e a altura.
local function rocketModel(parent: Instance, i: number): (Model, number)
	local m = Instance.new("Model")
	m.Name = "Foguete"
	local M = Enum.Material
	local id = Data.SPACE[i] and Data.SPACE[i].id or "sputnik"
	local white, gray, dark = "#eeeae0", "#b9bcb4", "#2a2a2c"
	local function stack(d: number, h: number, y: number, col: string, mat: Enum.Material?)
		B.cyl(m, d, h, 0, y, 0, col, mat or M.SmoothPlastic)
		return y + h
	end
	local function cone(d: number, h: number, y: number, col: string)
		-- ogiva em degraus
		local n = 4
		for k = 0, n - 1 do
			B.cyl(m, d * (1 - k / n), h / n, 0, y + k * h / n, 0, col, M.SmoothPlastic)
		end
		return y + h
	end
	local function fins(d: number, y: number, h: number, col: string)
		for k = 0, 3 do
			local a = k * math.pi / 2 + math.pi / 4
			B.part(m, Vector3.new(0.25, h, d * 0.5), CFrame.new(math.cos(a) * d * 0.55, y + h / 2, math.sin(a) * d * 0.55) * CFrame.Angles(0, -a + math.pi / 2, 0), col, M.SmoothPlastic)
		end
	end
	local function tower(y: number, h: number)
		B.cyl(m, 0.3, h, 0, y, 0, "#c8322b", M.Metal)
		B.cyl(m, 0.7, 0.6, 0, y + h, 0, "#c8322b", M.Metal)
		return y + h + 0.6
	end
	local function r7(upper: number, top: string)
		-- núcleo central + quatro boosters cônicos (família R-7)
		local y = 0
		for k = 0, 3 do
			local a = k * math.pi / 2
			local bx, bz = math.cos(a) * 2.3, math.sin(a) * 2.3
			for j = 0, 3 do
				local d = 2.4 - j * 0.45
				B.cyl(m, d, 3.2, bx * (1 - j * 0.12), j * 3.2, bz * (1 - j * 0.12), j == 0 and gray or white, M.SmoothPlastic)
			end
			B.cyl(m, 1.4, 0.8, bx, -0.6, bz, dark, M.Metal)
		end
		y = stack(2.8, 15, 0, white)
		B.cyl(m, 2.9, 0.5, 0, 6, 0, gray, M.Metal)
		y = stack(1.2, 0.8, y, dark, M.Metal) -- treliça entre estágios
		y = stack(2.6, upper, y, white)
		if top == "sat" then
			y = cone(2.6, 3, y, gray)
			B.ball(m, 1.0, 0, y + 0.3, 0, "#d8d8d0", M.Metal)
			for k = 0, 3 do
				local a = k * math.pi / 2
				B.part(m, Vector3.new(0.08, 0.08, 3), CFrame.new(math.cos(a) * 0.4, y, math.sin(a) * 0.4) * CFrame.Angles(math.rad(55), a, 0), "#d8d8d0", M.Metal)
			end
		else
			y = stack(2.6, 3.4, y, top == "soyuz" and "#6f7a5a" or gray)
			y = cone(2.6, 3.2, y, top == "soyuz" and "#6f7a5a" or gray)
			y = tower(y, 3)
		end
		return y
	end
	local H = 0
	if id == "sputnik" then
		H = r7(4, "sat")
	elseif id == "vostok" then
		H = r7(6, "vostok")
	elseif id == "voskhod" then
		H = r7(8, "vostok")
	elseif id == "soyuz" then
		H = r7(9, "soyuz")
	elseif id == "explorer" then
		-- Jupiter-C: corpo fino branco com faixas pretas e estágios superiores
		local y = stack(2.4, 16, 0, white)
		for _, by in { 2, 7, 12 } do
			B.cyl(m, 2.45, 1.2, 0, by, 0, dark)
		end
		fins(2.4, 0, 3, dark)
		y = stack(1.8, 2.5, y, gray, M.Metal)
		y = stack(1.2, 3, y, "#d8d4c8")
		H = cone(1.2, 2.4, y, "#d8d4c8")
	elseif id == "glenn" then
		-- Atlas prateado + cápsula Mercury com torre de escape
		local y = stack(3.2, 4, 0, gray, M.Metal)
		B.cyl(m, 4.4, 2.4, 0, 0, 0, gray, M.Metal) -- saia dos motores laterais
		y = stack(3.0, 14, y, "#d6d8d6", M.Metal)
		B.part(m, Vector3.new(0.4, 14, 0.4), CFrame.new(1.55, 4 + 7, 0), dark, M.Metal) -- duto
		y = stack(2.2, 1, y, gray, M.Metal)
		y = cone(2.0, 2.6, y, dark)
		H = tower(y, 3.2)
	else
		-- Saturn V: três estágios brancos com faixas pretas, aletas, módulo e torre
		local y = 0
		for k = 0, 4 do
			local a = k * 2 * math.pi / 5
			B.cyl(m, 1.4, 1.2, math.cos(a) * 1.4, -1, math.sin(a) * 1.4, dark, M.Metal)
		end
		y = stack(5.4, 14, 0, white)
		for k = 0, 3 do
			local a = k * math.pi / 2 + math.pi / 4
			B.box(m, 2.2, 4.5, 0.5, math.cos(a) * 3.2, 0, math.sin(a) * 3.2, dark, M.SmoothPlastic, -a)
		end
		B.cyl(m, 5.5, 2.4, 0, 3.5, 0, dark)
		y = stack(5.4, 1.2, y, gray, M.Metal)
		y = stack(5.4, 9, y, white)
		B.cyl(m, 5.5, 1.2, 0, y - 1.5, 0, dark)
		y = stack(4.0, 1.2, y, gray, M.Metal)
		y = stack(4.0, 6, y, white)
		B.cyl(m, 4.05, 2, 0, y - 6, 0, dark)
		y = stack(3.2, 3, y, "#c8c8c0", M.Metal)
		y = cone(3.2, 2.6, y, "#e4e4dc")
		H = tower(y, 3.6)
		-- bandeira pintada no primeiro estágio
		local flag = B.part(m, Vector3.new(1.4, 0.9, 0.1), CFrame.new(0, 17.5, -2.72), "#f2efe6", M.SmoothPlastic)
		flag.Name = "Pintura"
		B.part(m, Vector3.new(0.6, 0.45, 0.12), CFrame.new(-0.4, 17.73, -2.73), "#2b3d80", M.SmoothPlastic)
		B.part(m, Vector3.new(1.4, 0.12, 0.12), CFrame.new(0, 17.25, -2.73), "#c8322b", M.SmoothPlastic)
	end
	m.WorldPivot = CFrame.new()
	m.Parent = parent
	return m, H
end
City.rocketModel = rocketModel
local padRocket: Model? = nil
local padStage = -1
updatePad = function(s)
	local n = #Data.SPACE
	local stage = s.space and s.space.stage or 0
	local show = math.min(stage + 1, n)
	if show == padStage and padRocket and padRocket.Parent then
		return
	end
	padStage = show
	if padRocket then
		padRocket:Destroy()
	end
	local holder = Instance.new("Model")
	holder.Name = "FogueteNaRampa"
	rocketModel(holder, show)
	holder.WorldPivot = CFrame.new()
	holder:PivotTo(CFrame.new(Scene.SPACE + Vector3.new(0, 1.8, 0)))
	holder.Parent = root
	padRocket = holder
end
-- posição atual do foguete subindo (para a câmera seguir)
function City.launchPos(): Vector3?
	local h = launchHolder
	if h and h.Parent then
		return h:GetPivot().Position
	end
	return nil
end
-- decolagem: some o foguete da rampa, um igual sobe com chama e fumaça, depois a rampa recebe o próximo
function City.launch(i: number)
	if launching then
		return 0
	end
	launching = true
	local M = Enum.Material
	if padRocket then
		padRocket:Destroy()
		padRocket = nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "Lancamento"
	folder.Parent = root
	local holder = Instance.new("Model")
	holder.Name = "FogueteSubindo"
	local _, H = rocketModel(holder, i)
	local id = Data.SPACE[i] and Data.SPACE[i].id or ""
	local fw = id == "apollo11" and 5 or ((id == "explorer" or id == "glenn") and 2.6 or 4.2)
	local up = CFrame.Angles(0, 0, math.pi / 2) -- cilindro em pé
	-- chama: cilindros de neon sob os motores (o de fora laranja, o miolo quase branco)
	local flame = B.part(holder, Vector3.new(8, fw, fw), CFrame.new(0, -4.5, 0) * up, "#ff9a2a", M.Neon, Enum.PartType.Cylinder)
	flame.Transparency = 0.15
	local core = B.part(holder, Vector3.new(5, fw * 0.55, fw * 0.55), CFrame.new(0, -3, 0) * up, "#fff4c8", M.Neon, Enum.PartType.Cylinder)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromHex("#ffb43a")
	glow.Range = 40
	glow.Brightness = 4
	glow.Parent = core
	local fire = Instance.new("Fire")
	fire.Size = 10
	fire.Heat = -25
	fire.Parent = flame
	local trail = Instance.new("ParticleEmitter")
	trail.Rate = 60
	trail.Lifetime = NumberRange.new(3, 5)
	trail.Speed = NumberRange.new(2, 5)
	trail.SpreadAngle = Vector2.new(15, 15)
	trail.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 9) })
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	trail.Color = ColorSequence.new(Color3.fromHex("#dcd8d0"))
	trail.EmissionDirection = Enum.NormalId.Bottom
	trail.Parent = flame
	holder.WorldPivot = CFrame.new()
	holder.Parent = folder
	launchHolder = holder
	-- nuvem de fumaça no chão da rampa
	local base = Scene.SPACE + Vector3.new(0, 1.6, 0)
	local cloud = Instance.new("Model")
	cloud.Name = "Fumaca"
	cloud.Parent = folder
	for k = 1, 14 do
		local a = k * 2 * math.pi / 14
		local p = B.ball(cloud, 5 + (k % 3) * 1.5, base.X + math.cos(a) * 8, base.Y + 1.5, base.Z + math.sin(a) * 8, "#e6e2da", M.SmoothPlastic)
		p.Transparency = 0.25
		p.CanCollide = false
		TweenService:Create(p, TweenInfo.new(6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = base + Vector3.new(math.cos(a) * 22, 3 + (k % 4), math.sin(a) * 22),
			Size = p.Size * 2.2,
			Transparency = 1,
		}):Play()
	end
	-- subida: devagar no começo, depois acelera e inclina de leve
	local t = 0
	local dur = 9
	local conn
	conn = RunService.Heartbeat:Connect(function(dt: number)
		t += math.min(dt, 0.1)
		if t > dur or not holder.Parent then
			conn:Disconnect()
			return
		end
		local k = math.max(0, t - 0.8) -- motores acendem antes de soltar
		local y = 2 * k * k + 2 * k
		local tilt = math.min(0.35, k * k * 0.01)
		local shake = t < 1.6 and (math.random() - 0.5) * 0.15 or 0
		-- inclina para longe da torre de serviço
		local cf = CFrame.new(base + Vector3.new(shake - y * tilt * 0.4, y, 0)) * CFrame.Angles(0, 0, tilt)
		holder:PivotTo(cf)
		local len = 8 + math.sin(t * 40) * 0.8 + math.min(14, k * 3)
		flame.Size = Vector3.new(len, fw, fw)
		flame.CFrame = cf * CFrame.new(0, -0.5 - len / 2, 0) * up
		core.CFrame = cf * CFrame.new(0, -0.5 - len * 0.3, 0) * up
	end)
	holder:PivotTo(CFrame.new(base))
	task.delay(dur + 1, function()
		folder:Destroy()
		launching = false
		padStage = -1
		if City.lastState then
			updatePad(City.lastState)
		end
	end)
	City.levelFx(base + Vector3.new(0, H + 6, 0), true)
	return dur
end
City.lastState = nil :: any

-- ---------- Ponte Aérea: caixas de suprimentos de paraquedas ----------
City.onDrop = nil :: ((id: number) -> ())?
local function crateModel(parent: Instance, id: number, chute: boolean): (Model, Model?)
	local m = Instance.new("Model")
	m.Name = "Caixa" .. id
	m:SetAttribute("Tap", "drop:" .. id)
	local M = Enum.Material
	B.box(m, 2.6, 2.2, 2.6, 0, 0, 0, "#8a6a3a", M.WoodPlanks)
	for _, z in { -0.9, 0.9 } do
		B.box(m, 2.7, 0.3, 0.3, 0, 0.3, z, "#5a4426", M.Wood)
		B.box(m, 2.7, 0.3, 0.3, 0, 1.6, z, "#5a4426", M.Wood)
	end
	B.box(m, 0.5, 2.25, 2.7, 0, 0, 0, "#c9a45a", M.Fabric) -- cinta
	B.box(m, 1.1, 0.06, 1.1, 0, 2.2, 0, "#f2efe6", M.SmoothPlastic) -- estrela pintada (quadro branco)
	local c: Model? = nil
	if chute then
		-- paraquedas: copa em degraus, gomos alternados e cordas até a caixa
		local cm = Instance.new("Model")
		cm.Name = "Paraquedas"
		local y0 = 9
		B.cyl(cm, 8, 0.5, 0, y0, 0, "#e9e4d4", M.Fabric)
		B.cyl(cm, 6.6, 0.6, 0, y0 + 0.5, 0, "#c8322b", M.Fabric)
		B.cyl(cm, 4.6, 0.6, 0, y0 + 1.1, 0, "#e9e4d4", M.Fabric)
		B.cyl(cm, 2.2, 0.5, 0, y0 + 1.7, 0, "#c8322b", M.Fabric)
		for k = 0, 5 do
			local a = k * math.pi / 3
			local top = Vector3.new(math.cos(a) * 3.8, y0, math.sin(a) * 3.8)
			local bot = Vector3.new(math.cos(a) * 1.1, 2.2, math.sin(a) * 1.1)
			local mid = (top + bot) / 2
			B.part(cm, Vector3.new(0.06, 0.06, (top - bot).Magnitude), CFrame.lookAt(mid, top), "#d8d4c8", M.SmoothPlastic)
		end
		cm.Parent = m
		c = cm
	end
	m.WorldPivot = CFrame.new()
	m.Parent = parent
	return m, c
end
type DropView = { m: Model, sign: BillboardGui? }
local dropViews: { [number]: DropView } = {}
local dropsSeen = false
local dropFolder = Instance.new("Folder")
dropFolder.Name = "PonteAerea"
dropFolder.Parent = root
local function dropSign(v: DropView, id: number, anchorPart: BasePart)
	local b = bill("DropSign", anchorPart, UDim2.fromOffset(46, 46), 4, false)
	local btn = Instance.new("TextButton")
	btn.Name = "Btn"
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#3d5a80")
	btn.Text = "📦"
	btn.TextSize = 26
	btn.Font = Enum.Font.GothamBold
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(1, 0)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#e9b949")
	st.Thickness = 2
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = btn
	btn.Parent = b
	btn.Activated:Connect(function()
		if City.onDrop then
			City.onDrop(id)
		end
	end)
	TweenService:Create(b, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffsetWorldSpace = Vector3.new(0, 5.5, 0) }):Play()
	v.sign = b
end
-- avião de carga cruzando a base; a caixa sai da porta e desce de paraquedas
local function dropAnim(v: DropView, id: number, pos: Vector3, chute: Model?)
	local m = v.m
	local H = 70
	local plane = B.plane(dropFolder, "#6b7a52")
	local ph = Instance.new("Model")
	ph.Name = "AviaoCarga"
	plane.Parent = ph
	plane:PivotTo(CFrame.new())
	ph.WorldPivot = CFrame.new()
	ph.Parent = dropFolder
	local speed = 40
	local fromX = pos.X - 220
	Anim.once(ph, { Vector3.new(fromX, 0, pos.Z), Vector3.new(pos.X + 220, 0, pos.Z) }, speed, H, 0)
	local reach = (pos.X - fromX) / speed
	m:PivotTo(CFrame.new(pos.X, -500, pos.Z))
	local t = 0
	local fall = 6
	local conn
	conn = RunService.Heartbeat:Connect(function(dt: number)
		t += math.min(dt, 0.1)
		if not m.Parent then
			conn:Disconnect()
			return
		end
		local k = t - reach
		if k < 0 then
			return
		end
		local f = math.min(1, k / fall)
		local y = H - 6 - (H - 6) * f
		local sway = math.sin(k * 1.7) * 0.18 * (1 - f)
		m:PivotTo(CFrame.new(pos.X + math.sin(k * 0.9) * 2 * (1 - f), y, pos.Z) * CFrame.Angles(sway, 0, sway * 0.6))
		if f >= 1 then
			conn:Disconnect()
			-- pousou: o paraquedas murcha ao lado da caixa
			if chute then
				chute:Destroy()
			end
			local M = Enum.Material
			local lay = B.part(m, Vector3.new(0.3, 5, 3.6), CFrame.new(pos.X + 3.4, 0.5, pos.Z) * CFrame.Angles(0, 0, math.pi / 2), "#e9e4d4", M.Fabric)
			lay.Name = "Lona"
			City.levelFx(pos + Vector3.new(0, 1, 0), false)
			dropSign(v, id, m:FindFirstChildWhichIsA("BasePart") :: BasePart)
			task.delay(8, function()
				ph:Destroy()
			end)
		end
	end)
end
updateDrops = function(s)
	local ad = s.airdrop
	if not ad then
		return
	end
	local alive = {}
	for _, c in ad.list do
		alive[c.id] = true
		if not dropViews[c.id] then
			local pos = Scene.DROPS[c.spot] or Scene.DROPS[1]
			local fresh = dropsSeen
			local m, chute = crateModel(dropFolder, c.id, fresh)
			local v: DropView = { m = m }
			dropViews[c.id] = v
			if fresh then
				dropAnim(v, c.id, pos, chute)
			else
				m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, (c.id * 1.3) % 6.28, 0))
				local lay = B.part(m, Vector3.new(0.3, 5, 3.6), CFrame.new(pos + Vector3.new(3.4, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), "#e9e4d4", Enum.Material.Fabric)
				lay.Name = "Lona"
				dropSign(v, c.id, m:FindFirstChildWhichIsA("BasePart") :: BasePart)
			end
		end
	end
	for id, v in dropViews do
		if not alive[id] then
			-- aberta: some com brilho
			local p = v.m:GetPivot().Position
			City.levelFx(p + Vector3.new(0, 1.5, 0), false)
			v.m:Destroy()
			if v.sign then
				v.sign:Destroy()
			end
			dropViews[id] = nil
		end
	end
	dropsSeen = true
end

-- ---------- Defesa da base: cerco no portão e incêndio ----------
City.onBoom = nil :: (() -> ())?
City.onExtinguish = nil :: (() -> ())?
local sieging = false
local function cityBoom(parent: Instance, pos: Vector3, size: number?)
	local k = size or 1
	if City.onBoom then
		City.onBoom()
	end
	local M = Enum.Material
	local fire = B.part(parent, Vector3.new(2, 2, 2) * k, CFrame.new(pos + Vector3.new(0, 1.5 * k, 0)), "#ffb347", M.Neon, Enum.PartType.Ball)
	fire.CastShadow = false
	fire.CanCollide = false
	TweenService:Create(fire, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(9, 9, 9) * k, Transparency = 1, Color = Color3.fromHex("#ff5a2a") }):Play()
	local smk = B.part(parent, Vector3.new(3, 3, 3) * k, CFrame.new(pos + Vector3.new(0, 2 * k, 0)), "#4a4844", M.SmoothPlastic, Enum.PartType.Ball)
	smk.CastShadow = false
	smk.CanCollide = false
	smk.Transparency = 0.15
	TweenService:Create(smk, TweenInfo.new(2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(11, 11, 11) * k, Transparency = 1, Position = pos + Vector3.new(0, 9 * k, 0) }):Play()
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		local bit = B.box(parent, 0.5, 0.5, 0.5, pos.X, 0.6, pos.Z, "#3a3a36", M.Metal)
		bit.CanCollide = false
		TweenService:Create(bit, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos + Vector3.new(math.cos(a) * 5 * k, 3 + (i % 3) * 1.5, math.sin(a) * 5 * k), Transparency = 1 }):Play()
		task.delay(0.8, function()
			bit:Destroy()
		end)
	end
	task.delay(2.1, function()
		fire:Destroy()
		smk:Destroy()
	end)
end
-- traço luminoso de um disparo
local function tracer(parent: Instance, a: Vector3, b: Vector3, col: string, dur: number)
	local len = (b - a).Magnitude
	local p = B.part(parent, Vector3.new(0.35, 0.35, 2.2), CFrame.lookAt(a, b), col, Enum.Material.Neon)
	p.CanCollide = false
	p.CastShadow = false
	TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(b, b + (b - a).Unit) }):Play()
	task.delay(dur, function()
		p:Destroy()
	end)
	return len
end
-- tropas inimigas: mesmas unidades, tingidas de cinza-azulado e com flâmula vermelha
local function enemyUnit(parent: Instance, ty: string, tier: number): Model
	local holder = Instance.new("Model")
	holder.Name = "Inimigo"
	local u = Units.build(holder, ty, tier)
	u:PivotTo(CFrame.Angles(0, math.pi / 2, 0))
	local gray = Color3.fromHex("#5d6470")
	for _, d in u:GetDescendants() do
		if d:IsA("BasePart") then
			local c = d.Color
			if c.R + c.G + c.B > 0.4 and d.Material ~= Enum.Material.Glass then
				d.Color = c:Lerp(gray, 0.55)
			end
		end
	end
	local top = ty == "inf" and 3.6 or (ty == "tnk" and 4.2 or 3.4)
	B.part(holder, Vector3.new(0.08, 1.6, 0.08), CFrame.new(0.4, top, 0), "#2a2a2a", Enum.Material.Metal)
	B.part(holder, Vector3.new(0.05, 0.5, 0.9), CFrame.new(0.4, top + 0.5, 0.45), "#b3261e", Enum.Material.Fabric)
	holder.WorldPivot = CFrame.new()
	holder.Parent = parent
	return holder
end
-- cerco: a coluna inimiga chega pela avenida, troca tiros com a muralha e é destruída (ou invade)
function City.siege(defWin: boolean, tier: number): number
	if sieging then
		return 0
	end
	sieging = true
	tier = math.clamp(tier or 1, 1, 3)
	local folder = Instance.new("Folder")
	folder.Name = "Cerco"
	folder.Parent = root
	local z = Scene.AVE_Z
	local gateX = 180
	local units = {}
	local function add(ty: string, x: number, dz: number, delay: number)
		local m = enemyUnit(folder, ty, tier)
		local from = Vector3.new(300 + (x - 196), 0.1, z + dz)
		local to = Vector3.new(x, 0.1, z + dz)
		table.insert(units, { m = m, from = from, to = to, delay = delay, spd = ty == "tnk" and 16 or 13, alive = true, ty = ty })
		m:PivotTo(CFrame.lookAt(from, from + Vector3.new(-1, 0, 0)))
	end
	for i, dz in { -3, 3, -3, 3 } do
		add("tnk", 196 + math.floor((i - 1) / 2) * 7, dz, 0)
	end
	for i = 0, 5 do
		add("inf", 211 + math.floor(i / 2) * 4, (i % 2 == 0) and -3 or 3, 0.3)
	end
	for i = 0, 2 do
		add("art", 228 + i * 5, (i - 1) * 3.5, 0.6)
	end
	-- disparos já marcados no tempo
	local shots = {}
	local T_FIRE, T_END = 7, 15
	local r = U.rng(tier * 97 + (defWin and 1 or 2))
	local tAt = T_FIRE
	while tAt < T_END do
		table.insert(shots, { at = tAt, def = r() < (defWin and 0.62 or 0.4) })
		tAt += 0.25 + r() * 0.35
	end
	local towers = { Vector3.new(gateX, 13, z - 10), Vector3.new(gateX, 13, z + 10), Vector3.new(gateX - 0.5, 7.5, z - 20), Vector3.new(gateX - 0.5, 7.5, z + 22) }
	local t = 0
	local si = 1
	local finished = false
	local conn
	local function aliveUnits()
		local out = {}
		for _, u in units do
			if u.alive then
				table.insert(out, u)
			end
		end
		return out
	end
	local function posOf(u, tt: number): Vector3
		local len = (u.to - u.from).Magnitude
		local f = math.clamp((tt - u.delay) * u.spd / len, 0, 1)
		return u.from:Lerp(u.to, f)
	end
	conn = RunService.Heartbeat:Connect(function(dt: number)
		t += math.min(dt, 0.1)
		if not folder.Parent then
			conn:Disconnect()
			return
		end
		for _, u in units do
			if u.alive and u.m.Parent then
				local p = posOf(u, t)
				local dir = (u.to - u.from).Unit
				if u.push then
					local f = math.clamp((t - u.push.t0) / 3, 0, 1)
					p = u.push.a:Lerp(u.push.b, f)
					dir = (u.push.b - u.push.a).Unit
				end
				local bob = u.ty == "inf" and math.abs(math.sin(t * 8)) * 0.15 or 0
				u.m:PivotTo(CFrame.lookAt(p + Vector3.new(0, bob, 0), p + dir + Vector3.new(0, bob, 0)))
			end
		end
		-- troca de tiros
		while si <= #shots and shots[si].at <= t do
			local sh = shots[si]
			si += 1
			local al = aliveUnits()
			if #al > 0 then
				local u = al[math.floor(r() * #al) + 1]
				local up = posOf(u, t)
				if sh.def then
					local a = towers[math.floor(r() * #towers) + 1]
					local hit = up + Vector3.new((r() - 0.5) * 6, 0, (r() - 0.5) * 6)
					tracer(folder, a, hit + Vector3.new(0, 1, 0), "#ffe08a", 0.3)
					task.delay(0.3, function()
						if folder.Parent then
							cityBoom(folder, hit, 0.8)
						end
					end)
				else
					local hit = Vector3.new(gateX + 1.5, 2 + r() * 5, z + (r() - 0.5) * 34)
					tracer(folder, up + Vector3.new(0, 2.5, 0), hit, "#ff8a5a", 0.35)
					task.delay(0.35, function()
						if folder.Parent then
							cityBoom(folder, hit - Vector3.new(0, 2, 0), 0.9)
						end
					end)
				end
			end
		end
		-- desfecho
		if not finished and t >= T_END then
			finished = true
			if defWin then
				-- a muralha destrói a coluna, um por um
				for i, u in units do
					task.delay(i * 0.18, function()
						if folder.Parent and u.m.Parent then
							cityBoom(folder, posOf(u, t), u.ty == "tnk" and 1.2 or 0.8)
							u.alive = false
							u.m:Destroy()
						end
					end)
				end
			else
				-- os sobreviventes invadem pelo portão
				for i, u in units do
					local a = posOf(u, t)
					local zz = z + ((i % 3) - 1) * 3
					u.push = { t0 = t + i * 0.12, a = a, b = Vector3.new(gateX - 26 - (i % 4) * 5, 0.1, zz) }
				end
				cityBoom(folder, Vector3.new(gateX, 0, z), 1.6)
			end
		end
		if t >= T_END + 5 then
			conn:Disconnect()
			folder:Destroy()
			sieging = false
			if City.lastState then
				updateFire(City.lastState)
			end
		end
	end)
	return T_END + 2
end
-- incêndio: chamas e fumaça sobre alguns edifícios até apagar
local fireFolder: Folder? = nil
local fireSign: BillboardGui? = nil
local fireKey = 0
local function flame(parent: Instance, pos: Vector3, k: number, list: { any })
	local M = Enum.Material
	local scorch = B.cyl(parent, 6 * k, 0.12, pos.X, pos.Y + 0.05, pos.Z, "#2a2622", M.Slate)
	scorch.CanCollide = false
	local parts = {}
	for i, c in { { "#ff7a1a", 2.2, 0, 0 }, { "#ffb43a", 1.6, 0.8, 0.5 }, { "#ffe08a", 1.0, -0.6, -0.4 } } do
		local p = B.part(parent, Vector3.new(c[2], c[2] * 1.8, c[2]) * k, CFrame.new(pos + Vector3.new(c[3], c[2] * 0.9, c[4]) * k), c[1], M.Neon)
		p.CanCollide = false
		p.CastShadow = false
		p.Transparency = 0.1
		table.insert(parts, { p = p, base = pos + Vector3.new(c[3] * k, 0, c[4] * k), h = c[2] * k, ph = i * 1.7 })
	end
	local smoke = {}
	for i = 1, 6 do
		local sm = B.ball(parent, 2.5 * k, pos.X, pos.Y + 3, pos.Z, "#2e2c2a", M.SmoothPlastic)
		sm.CanCollide = false
		sm.CastShadow = false
		table.insert(smoke, { p = sm, ph = (i - 1) / 6 })
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("#ff8a3a")
	light.Range = 18
	light.Brightness = 2
	light.Parent = parts[1].p
	local fi = Instance.new("Fire")
	fi.Size = 6 * k
	fi.Parent = parts[1].p
	table.insert(list, { parts = parts, smoke = smoke, pos = pos, k = k })
end
updateFire = function(s)
	if sieging then
		return
	end
	local burning = G.burning(s)
	local key = burning and (s.burnUntil or 0) or 0
	if key == fireKey then
		return
	end
	fireKey = key
	if fireFolder then
		-- apagou: nuvem de vapor branco onde havia fogo
		local old = fireFolder
		for _, d in old:GetChildren() do
			if d:IsA("BasePart") and d.Material == Enum.Material.Slate then
				local p = d.Position
				for i = 1, 3 do
					local st = B.ball(root, 3, p.X + (i - 2) * 1.5, p.Y + 1.5, p.Z, "#f2f2f2", Enum.Material.SmoothPlastic)
					st.CanCollide = false
					st.Transparency = 0.2
					TweenService:Create(st, TweenInfo.new(2.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(10, 10, 10), Position = st.Position + Vector3.new(0, 10, 0), Transparency = 1 }):Play()
					task.delay(2.5, function()
						st:Destroy()
					end)
				end
			end
		end
		old:Destroy()
		fireFolder = nil
	end
	if fireSign then
		fireSign:Destroy()
		fireSign = nil
	end
	if not burning then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Incendio"
	folder.Parent = root
	fireFolder = folder
	-- edifícios construídos, escolhidos pela hora do incêndio
	local built = {}
	for _, sl in Data.SLOTS do
		local b = s.b[sl.id]
		if b and (b.lvl or 0) > 0 and sl.id ~= "hq" then
			table.insert(built, sl)
		end
	end
	local rr = U.rng(math.floor(key) % 100000 + 1)
	local list = {}
	for _ = 1, math.min(4, #built) do
		local i = math.floor(rr() * #built) + 1
		local sl = table.remove(built, i)
		-- em cima do telhado do edifício
		local v = views[sl.id]
		local pos = City.slotCenter(sl) + Vector3.new(0, 3.5, 0)
		if v and v.model then
			local cf, size = v.model:GetBoundingBox()
			pos = Vector3.new(cf.Position.X + (rr() - 0.5) * size.X * 0.3, cf.Position.Y + size.Y / 2 - 0.6, cf.Position.Z + (rr() - 0.5) * size.Z * 0.3)
		end
		flame(folder, pos, 1.5, list)
	end
	flame(folder, Vector3.new(180, 12.6, Scene.AVE_Z - 9.5), 1.1, list) -- torre do portão
	-- chamas tremulando e fumaça subindo em ciclo
	local tt = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt: number)
		tt += math.min(dt, 0.1)
		if not folder.Parent then
			conn:Disconnect()
			return
		end
		for _, f in list do
			for _, q in f.parts do
				local s2 = 1 + math.sin(tt * 9 + q.ph) * 0.18
				local h = q.h * 1.8 * s2
				q.p.Size = Vector3.new(q.h * (2 - s2), h, q.h * (2 - s2))
				q.p.CFrame = CFrame.new(q.base + Vector3.new(0, f.pos.Y - q.base.Y + h / 2, 0)) * CFrame.Angles(0, tt * 0.8 + q.ph, 0)
			end
			for _, sm in f.smoke do
				local c = (tt * 0.25 + sm.ph) % 1
				sm.p.Position = f.pos + Vector3.new(math.sin(c * 6 + sm.ph * 9) * 1.5, 3 + c * 16 * f.k, c * 4)
				sm.p.Size = Vector3.new(1, 1, 1) * (2.5 + c * 6) * f.k
				sm.p.Transparency = 0.15 + c * 0.85
			end
		end
	end)
	-- botão de apagar sobre o primeiro foco
	local first = list[1]
	if first then
		local a = first.parts[1].p
		local b = bill("FireSign", a, UDim2.fromOffset(150, 38), 7, false)
		fireSign = b
		local btn = Instance.new("TextButton")
		btn.Name = "Btn"
		btn.Size = UDim2.fromScale(1, 1)
		btn.BackgroundColor3 = Color3.fromHex("#b3261e")
		btn.Text = "🚒 Apagar fogo"
		btn.Font = Enum.Font.Oswald
		btn.TextSize = 20
		btn.TextColor3 = Color3.fromHex("#f3ecd6")
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0, 8)
		cr.Parent = btn
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromHex("#ffd27a")
		st.Thickness = 1.5
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = btn
		btn.Parent = b
		btn.Activated:Connect(function()
			if City.onExtinguish then
				City.onExtinguish()
			end
		end)
	end
end

-- ---------- Comboios do Atlântico: navios Liberty no porto do lago ----------
City.onConvoy = nil :: (() -> ())?
local WATER_Y = 0.45
local function shipModel(parent: Instance, i: number, cargo: boolean): Model
	local m = Instance.new("Model")
	m.Name = "Navio" .. i
	m:SetAttribute("Tap", "convoy")
	local M = Enum.Material
	local hull, red, deck, white = "#4a4e52", "#8a2b22", "#8a7a5a", "#e8e4d8"
	local L, W = 18, 3.6
	-- casco: corpo, proa em cunha e popa arredondada (proa para -Z)
	B.part(m, Vector3.new(W, 2.6, L), CFrame.new(0, 0.5, 0), hull, M.Metal)
	B.part(m, Vector3.new(W + 0.06, 0.5, L + 0.02), CFrame.new(0, -0.35, 0), red, M.SmoothPlastic)
	for _, sx in { -1, 1 } do
		B.part(m, Vector3.new(0.4, 2.6, 3.4), CFrame.new(sx * W * 0.27, 0.5, -L / 2 - 1.3) * CFrame.Angles(0, sx * 0.5, 0), hull, M.Metal)
	end
	B.part(m, Vector3.new(0.6, 2.8, 1.2), CFrame.new(0, 0.6, -L / 2 - 2.4), hull, M.Metal)
	B.cyl(m, W, 2.6, 0, -0.8, L / 2, hull, M.Metal)
	B.box(m, W - 0.3, 0.2, L, 0, 1.8, 0, deck, M.WoodPlanks)
	-- castelos de proa e popa
	B.box(m, W, 0.9, 3, 0, 1.8, -L / 2 + 1.5, hull, M.Metal)
	B.box(m, W, 0.9, 2.6, 0, 1.8, L / 2 - 1.3, hull, M.Metal)
	-- superestrutura branca no meio, ponte com janelas
	B.box(m, W - 0.4, 1.8, 4.2, 0, 2, 1.6, white, M.SmoothPlastic)
	B.box(m, W - 0.8, 1.3, 2.8, 0, 3.8, 1.2, white, M.SmoothPlastic)
	B.box(m, W - 0.75, 0.4, 0.1, 0, 4.4, -0.22, "#20262e", M.Glass)
	B.box(m, W + 0.6, 0.15, 1.2, 0, 3.8, 0.2, white, M.SmoothPlastic) -- asas da ponte
	-- chaminé preta com faixa
	B.cyl(m, 1.2, 2.2, 0, 3.8, 2.6, "#2a2a2a", M.Metal)
	B.cyl(m, 1.24, 0.4, 0, 5.2, 2.6, "#c8322b", M.Metal)
	-- escotilhas de carga, mastros e paus de carga
	for _, z in { -5.5, -2.6, 5.4 } do
		B.box(m, 2.2, 0.35, 2, 0, 1.95, z, "#3e5230", M.Metal)
	end
	for _, z in { -4, 6.6 } do
		B.cyl(m, 0.25, 6, 0, 2, z, "#6a5a3a", M.Wood)
		B.part(m, Vector3.new(0.12, 0.12, 4), CFrame.new(0, 4.6, z - 1.6) * CFrame.Angles(math.rad(-35), 0, 0), "#6a5a3a", M.Wood)
	end
	-- carga no convés quando o comboio voltou
	if cargo then
		local cols = { "#8a6a3a", "#6b7a52", "#7a5a3a", "#4a5a7a" }
		for k, z in { -5.6, -2.6, 5.4 } do
			for j = -1, 1, 2 do
				B.box(m, 0.95, 0.9, 1.6, j * 0.55, 2.3, z, cols[(k + j + 4) % #cols + 1], M.WoodPlanks)
			end
		end
	end
	m.WorldPivot = CFrame.new()
	m.Parent = parent
	return m
end
local harborFolder = Instance.new("Folder")
harborFolder.Name = "Navios"
harborFolder.Parent = root
type ShipView = { state: string, m: Model?, sailing: boolean? }
local shipViews: { [number]: ShipView } = {}
local harborSeen = false
local EXIT = Vector3.new(338, 0, -96)
local function berthCF(i: number): CFrame
	local cf = Scene.BERTHS[i]
	return cf + Vector3.new(0, WATER_Y, 0)
end
-- caminho de saída: afasta do cais, vira e segue para a outra margem
local function sailPath(i: number): { Vector3 }
	local cf = berthCF(i)
	local p0 = cf.Position
	local side = i == 1 and Vector3.new(0, 0, 10) or (i == 2 and Vector3.new(0, 0, -10) or Vector3.new(12, 0, 0))
	return { p0, p0 + side, Vector3.new(300, WATER_Y, -70) + side * 0.5, EXIT + Vector3.new(0, WATER_Y, 0) }
end
local function sail(m: Model, pts: { Vector3 }, finalCF: CFrame?, onDone: () -> ())
	local seg, f = 1, 0
	local speed = 7
	local conn
	conn = RunService.Heartbeat:Connect(function(dt: number)
		if not m.Parent then
			conn:Disconnect()
			return
		end
		local a, b = pts[seg], pts[seg + 1]
		if not b then
			conn:Disconnect()
			if finalCF then
				m:PivotTo(finalCF)
			end
			onDone()
			return
		end
		local len = math.max(0.1, (b - a).Magnitude)
		f += math.min(dt, 0.1) * speed / len
		if f >= 1 then
			seg += 1
			f = 0
			return
		end
		local p = a:Lerp(b, f)
		local roll = math.sin(os.clock() * 1.3) * 0.03
		m:PivotTo(CFrame.lookAt(p, p + (b - a)) * CFrame.Angles(0, 0, roll))
	end)
end
local harborDot: Frame? = nil
updateHarbor = function(s)
	if not s.convoy then
		return
	end
	local open = G.castle(s) >= Data.CONVOY_HQ
	for i = 1, Data.CONVOY_SHIPS do
		local st = open and G.convoyState(s, i) or "idle"
		local v = shipViews[i]
		if not v then
			v = { state = "" }
			shipViews[i] = v
		end
		if v.state ~= st and not v.sailing then
			local prev = v.state
			v.state = st
			if st == "sea" then
				if harborSeen and prev == "idle" and v.m then
					-- zarpa: o navio do cais sai navegando e some na outra margem
					local m = v.m
					v.m = nil
					v.sailing = true
					local pts = sailPath(i)
					sail(m, pts, nil, function()
						m:Destroy()
						v.sailing = false
					end)
				elseif v.m then
					v.m:Destroy()
					v.m = nil
				end
			elseif st == "back" then
				if v.m then
					v.m:Destroy()
				end
				local m = shipModel(harborFolder, i, true)
				v.m = m
				if harborSeen and prev == "sea" then
					-- volta carregado pelo caminho inverso
					local pts = sailPath(i)
					local rev = {}
					for k = #pts, 1, -1 do
						table.insert(rev, pts[k])
					end
					v.sailing = true
					m:PivotTo(CFrame.new(rev[1]))
					sail(m, rev, berthCF(i), function()
						v.sailing = false
					end)
				else
					m:PivotTo(berthCF(i))
				end
			else
				-- no porto e vazio (descarregado agora: brilho sobre o cais)
				if v.m then
					if prev == "back" then
						City.levelFx(v.m:GetPivot().Position + Vector3.new(0, 3, 0), false)
					end
					v.m:Destroy()
				end
				local m = shipModel(harborFolder, i, false)
				m:PivotTo(berthCF(i))
				v.m = m
			end
		end
	end
	harborSeen = true
	if harborDot then
		harborDot.Visible = G.convoyReady(s) > 0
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

Scene.build(root)
-- placas tocáveis sobre o estádio da Arena e o Museu
City.onArena = nil :: (() -> ())?
City.onMuseum = nil :: (() -> ())?
City.onParade = nil :: (() -> ())?
local function floatSign(name: string, pos: Vector3, text: string, color: string, onTap: () -> ())
	local a = B.part(root, Vector3.new(1, 1, 1), CFrame.new(pos), "#000000")
	a.Transparency = 1
	a.Name = name
	local b = bill(name, a, UDim2.fromOffset(124, 34), 4, false)
	local btn = Instance.new("TextButton")
	btn.Name = "Btn"
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex(color)
	btn.Text = text
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 20
	btn.TextColor3 = Color3.fromHex("#f3ecd6")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#e9b949")
	st.Thickness = 1.5
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = btn
	btn.Parent = b
	btn.Activated:Connect(onTap)
	TweenService:Create(b, TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffsetWorldSpace = Vector3.new(0, 7, 0) }):Play()
	return btn
end
do
	local btn = floatSign("ParadeSign", Scene.TRIBUNE + Vector3.new(0, 19, 0), "🎺 Desfile", "#8a1f1f", function()
		if City.onParade then
			City.onParade()
		end
	end)
	-- bolinha vermelha quando o desfile do dia está liberado
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(1, -2, 0, 2)
	dot.Size = UDim2.fromOffset(14, 14)
	dot.BackgroundColor3 = Color3.fromHex("#e0392b")
	dot.Visible = false
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(1, 0)
	dc.Parent = dot
	local ds = Instance.new("UIStroke")
	ds.Color = Color3.new(1, 1, 1)
	ds.Thickness = 1.5
	ds.Parent = dot
	dot.Parent = btn
	paradeDot = dot
end
do
	local btn = floatSign("HarborSign", Scene.HARBOR + Vector3.new(-14, 20, -4), "⚓ Porto", "#1f3a5a", function()
		if City.onConvoy then
			City.onConvoy()
		end
	end)
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(1, -2, 0, 2)
	dot.Size = UDim2.fromOffset(14, 14)
	dot.BackgroundColor3 = Color3.fromHex("#e0392b")
	dot.Visible = false
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(1, 0)
	dc.Parent = dot
	local ds = Instance.new("UIStroke")
	ds.Color = Color3.new(1, 1, 1)
	ds.Thickness = 1.5
	ds.Parent = dot
	dot.Parent = btn
	harborDot = dot
end
City.onSpace = nil :: (() -> ())?
do
	local btn = floatSign("SpaceSign", Scene.SPACE + Vector3.new(-14, 30, 0), "🚀 Espacial", "#1f3a5a", function()
		if City.onSpace then
			City.onSpace()
		end
	end)
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(1, -2, 0, 2)
	dot.Size = UDim2.fromOffset(14, 14)
	dot.BackgroundColor3 = Color3.fromHex("#e0392b")
	dot.Visible = false
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(1, 0)
	dc.Parent = dot
	local ds = Instance.new("UIStroke")
	ds.Color = Color3.new(1, 1, 1)
	ds.Thickness = 1.5
	ds.Parent = dot
	dot.Parent = btn
	spaceDot = dot
end
floatSign("MuseumSign", Scene.MUSEUM + Vector3.new(0, 22, 4), "🏛️ Museu", "#5a4a2a", function()
	if City.onMuseum then
		City.onMuseum()
	end
end)
do
	local a = B.part(root, Vector3.new(1, 1, 1), CFrame.new(Scene.ARENA + Vector3.new(0, 16, 0)), "#000000")
	a.Transparency = 1
	a.Name = "ArenaSign"
	local b = bill("ArenaSign", a, UDim2.fromOffset(118, 34), 4, false)
	local btn = Instance.new("TextButton")
	btn.Name = "Btn"
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#7a3b5a")
	btn.Text = "🏟️ Arena"
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 20
	btn.TextColor3 = Color3.fromHex("#f3ecd6")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#e9b949")
	st.Thickness = 1.5
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = btn
	btn.Parent = b
	btn.Activated:Connect(function()
		if City.onArena then
			City.onArena()
		end
	end)
	-- sobe e desce devagar
	TweenService:Create(b, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffsetWorldSpace = Vector3.new(0, 7, 0) }):Play()
end
-- Ano-Novo: fogos de artifício sobre a base nas noites de 31/12 e 1/1 (horário UTC)
local function newYear(): boolean
	local d = os.date("!*t", os.time()) :: any
	return (d.month == 12 and d.day == 31) or (d.month == 1 and d.day == 1)
end
local fwFolder = Instance.new("Folder")
fwFolder.Name = "Fogos"
fwFolder.Parent = root
local function burst(center: Vector3)
	local cols = { "#ffd84a", "#d9343a", "#3d8ad9", "#f2efe6", "#5ad96a", "#c94cd9" }
	local col = Color3.fromHex(cols[math.random(1, #cols)])
	-- rastro subindo
	local trail = B.part(fwFolder, Vector3.new(0.4, 0.4, 0.4), CFrame.new(center.X, 2, center.Z), col, Enum.Material.Neon)
	trail.CastShadow, trail.CanCollide, trail.CanQuery = false, false, false
	local up = TweenService:Create(trail, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(center) })
	up:Play()
	up.Completed:Connect(function()
		trail:Destroy()
		local n = 18
		for i = 1, n do
			local a = i / n * math.pi * 2
			local e = (math.random() - 0.5) * 1.2
			local dir = Vector3.new(math.cos(a) * math.cos(e), math.sin(e) + 0.15, math.sin(a) * math.cos(e))
			local sp = B.part(fwFolder, Vector3.new(0.6, 0.6, 0.6), CFrame.new(center), col, Enum.Material.Neon, Enum.PartType.Ball)
			sp.CastShadow, sp.CanCollide, sp.CanQuery = false, false, false
			TweenService:Create(sp, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(center + dir * 14 + Vector3.new(0, -4, 0)), Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2) }):Play()
			task.delay(1.5, function()
				sp:Destroy()
			end)
		end
		local light = Instance.new("PointLight")
		light.Color = col
		light.Range = 40
		light.Brightness = 3
		local holder = B.part(fwFolder, Vector3.new(0.2, 0.2, 0.2), CFrame.new(center), col)
		holder.Transparency, holder.CanCollide, holder.CanQuery = 1, false, false
		light.Parent = holder
		TweenService:Create(light, TweenInfo.new(1.2), { Brightness = 0 }):Play()
		task.delay(1.3, function()
			holder:Destroy()
		end)
		if City.onFirework then
			City.onFirework()
		end
	end)
end
City.onFirework = nil :: (() -> ())?
task.spawn(function()
	while true do
		task.wait(1.6 + math.random() * 2.4)
		if B.night and newYear() and root.Parent and #fwFolder:GetChildren() < 80 then
			burst(Vector3.new(30 + math.random() * 120, 50 + math.random() * 25, 30 + math.random() * 120))
		end
	end
end)

return City
