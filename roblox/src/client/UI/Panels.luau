-- 7x Kingdom — painéis (janela central com rolagem) de todas as telas do jogo
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UIS = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local Fx = require(script.Parent:WaitForChild("Fx"))
local Orders = require(script.Parent:WaitForChild("Orders"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))
local Lang = require(script.Parent.Parent:WaitForChild("Lang"))
local Flag = require(script.Parent.Parent:WaitForChild("Flag"))
local CityBuild = require(script.Parent.Parent:WaitForChild("CityBuild"))
local Figure = require(script.Parent.Parent:WaitForChild("Figure"))
local B3 = require(script.Parent.Parent:WaitForChild("Build3D"))
local Units = require(script.Parent.Parent:WaitForChild("Units"))
local Battlefield = require(script.Parent.Parent:WaitForChild("Battlefield"))
local Decor = require(script.Parent.Parent:WaitForChild("Decor"))
local Pets = require(script.Parent.Parent:WaitForChild("Pets"))
local Models3D = require(script.Parent.Parent:WaitForChild("Models3D"))
local RunService = game:GetService("RunService")

local P = {}

-- dono do jogo (só para mostrar o Painel do Dono; quem decide de verdade é o servidor)
local ownerCache: boolean? = nil
function P.isOwner(): boolean
	if ownerCache ~= nil then
		return ownerCache
	end
	local ok, res = pcall(function()
		if RunService:IsStudio() then
			return true
		end
		local lp = game:GetService("Players").LocalPlayer
		if game.CreatorType == Enum.CreatorType.User then
			return lp.UserId == game.CreatorId
		end
		local info = game:GetService("GroupService"):GetGroupInfoAsync(game.CreatorId)
		return info ~= nil and info.Owner ~= nil and info.Owner.Id == lp.UserId
	end)
	ownerCache = ok and res == true
	return ownerCache :: boolean
end
P.hooks = {} :: { [string]: any } -- setView, focusObj, openShop
P.cur = nil :: any

local modal: Frame, titleL: TextLabel, body: ScrollingFrame, sheet: Frame

local rootRef: Frame? = nil
function P.init(root: Frame)
	rootRef = root
	modal = K.new("Frame", { Name = "Modal", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Visible = false, ZIndex = 20, Active = true }, root) :: Frame
	-- sombra macia sob a janela (mesmo tamanho, um pouco abaixo)
	local drop = K.new("Frame", { Name = "SombraJanela", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 7), Size = UDim2.new(0.9, 10, 0.94, 8), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 20, Active = false }, modal)
	K.new("UISizeConstraint", { MaxSize = Vector2.new(870, 2010) }, drop)
	K.corner(drop, 18)
	sheet = K.new("Frame", { Name = "Sheet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.9, 0, 0.94, 0), BackgroundColor3 = K.C.olive, BackgroundTransparency = 0.06, ZIndex = 21 }, modal)
	K.new("UISizeConstraint", { MaxSize = Vector2.new(860, 2000) }, sheet)
	K.corner(sheet, 14)
	-- janela: azul-petróleo semitransparente com moldura dourada chanfrada; cabeçalho escuro com friso de ouro e fita do título
	K.navy(sheet, "#173f55", "#0b2230")
	K.ornate(sheet, 14, 26)
	-- arte pintada da janela (se já enviada): painel azul com moldura de ouro no lugar do degradê e do contorno
	if K.Art.skin(sheet, "ui_painel", 0.6) then
		local f = sheet:FindFirstChild("Filete")
		if f then
			f:Destroy()
		end
	end
	local header = K.new("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 22 }, sheet)
	K.corner(header, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#2a6380"), Color3.fromHex("#0f2c3d")) }, header)
	K.gold(K.new("Frame", { Name = "Friso", Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 3), BorderSizePixel = 0, ZIndex = 23 }, sheet), 90)
	-- sombra suave sob o friso (dá profundidade ao conteúdo)
	local shade = K.new("Frame", { Position = UDim2.fromOffset(0, 53), Size = UDim2.new(1, 0, 0, 10), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 23, Active = false }, sheet)
	K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.55, 1) }, shade)
	-- vinheta: bordas laterais um pouco mais escuras (profundidade sem textura)
	local vig = K.new("Frame", { Name = "Vinheta", Position = UDim2.fromOffset(0, 53), Size = UDim2.new(1, 0, 1, -53), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 21, Active = false }, sheet)
	K.corner(vig, 14)
	K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.18, 1), NumberSequenceKeypoint.new(0.82, 1), NumberSequenceKeypoint.new(1, 0.6) }) }, vig)
	-- acabamento do cabeçalho: filete claro no alto e um fio dourado que corre atrás da fita, sumindo nas pontas
	local hl = K.new("Frame", { Name = "Reflexo", Position = UDim2.new(0, 14, 0, 2), Size = UDim2.new(1, -28, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 23, Active = false }, header)
	K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, hl)
	for _, y in { 20, 31 } do
		local ln = K.new("Frame", { Name = "Fio", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.new(0.78, 0, 0, 2), BackgroundColor3 = Color3.fromHex("#e9b949"), BorderSizePixel = 0, ZIndex = 23, Active = false }, header)
		K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.25), NumberSequenceKeypoint.new(0.75, 0.25), NumberSequenceKeypoint.new(1, 1) }) }, ln)
	end
	-- losangos de latão nas pontas dos fios
	for _, x in { 0.11, 0.89 } do
		local d = K.new("Frame", { Name = "Losango", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, 0, 0, 26), Size = UDim2.fromOffset(9, 9), Rotation = 45, BorderSizePixel = 0, ZIndex = 23, Active = false }, header)
		K.gold(d, 135)
		K.new("UIStroke", { Color = Color3.fromHex("#4a2c08"), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, d)
	end
	titleL = K.ribbon(header, "", { Position = UDim2.new(0.5, 0, 0, 26), ZIndex = 24 }) :: TextLabel
	K.new("UISizeConstraint", { MaxSize = Vector2.new(560, 34) }, titleL)
	-- fecha: botão redondo vermelho com aro dourado
	local x = K.button(header, "✕", "red", function()
		P.close()
	end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, 26), Size = UDim2.fromOffset(38, 38), AutomaticSize = Enum.AutomaticSize.None, ZIndex = 24, TextSize = 20 })
	local xp = x:FindFirstChildOfClass("UIPadding")
	if xp then
		xp:Destroy()
	end
	local xc = x:FindFirstChildOfClass("UICorner")
	if xc then
		xc.CornerRadius = UDim.new(1, 0)
	end
	local xb = x:FindFirstChild("Borda")
	if xb and xb:IsA("UIStroke") then
		xb.Color = Color3.fromHex("#f2c14e")
		xb.Thickness = 2.5
	end
	local xpele = x:FindFirstChild("Pele")
	if xpele and xpele:IsA("ImageLabel") then
		xpele.SliceScale = 1 -- cantos grandes: botão quase redondo
		xpele.Position = UDim2.new() -- o recuo (UIPadding) do botão foi tirado acima
		xpele.Size = UDim2.fromScale(1, 1)
	end
	K.tag("close", x)
	body = K.new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -60), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ZIndex = 22,
		ScrollBarImageColor3 = K.C.gold, ScrollingDirection = Enum.ScrollingDirection.Y,
	}, sheet) :: ScrollingFrame
end

-- prévia 3D do edifício (guardada entre redesenhos para não remontar a cada segundo)
local preview: { key: string?, vpf: ViewportFrame?, cam: Camera?, center: Vector3, dist: number, swing: boolean } = { center = Vector3.zero, dist = 40, swing = false }
-- janela 3D reaproveitada (uma por vez): build monta o modelo; swing = balança em vez de girar
local function viewport3D(parent: Instance, key: string, build: (Model) -> (), center: Vector3, dist: number, swing: boolean?, bg: { string }?): ViewportFrame?
	if preview.key ~= key or not preview.vpf then
		if preview.vpf then
			preview.vpf:Destroy()
		end
		local colors = bg or { "#cfe3f2", "#6f8f5a" }
		local vpf = K.new("ViewportFrame", { Name = "Previa3D", BackgroundColor3 = Color3.new(1, 1, 1), Ambient = Color3.fromHex("#9a9a9a"), LightColor = Color3.fromHex("#fff4dc"), LightDirection = Vector3.new(-1, -2, -0.6) }) :: ViewportFrame
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(colors[1]), Color3.fromHex(colors[2])) }, vpf)
		K.corner(vpf, 10)
		local world = K.new("WorldModel", {}, vpf)
		local m = Instance.new("Model")
		local ok = pcall(build, m)
		if not ok then
			vpf:Destroy()
			return nil
		end
		-- ViewportFrame não mostra SurfaceGui: bandeiras viram peças
		pcall(Flag.solid, m)
		m.Parent = world
		local cam = Instance.new("Camera")
		cam.FieldOfView = 40
		cam.Parent = vpf
		vpf.CurrentCamera = cam
		preview.key, preview.vpf, preview.cam = key, vpf, cam
		preview.center, preview.dist, preview.swing = center, dist, swing == true
	end
	local vpf = preview.vpf :: ViewportFrame
	vpf.Parent = parent
	return vpf
end
P.viewport3D = viewport3D
-- prévia girando de um modelo que já existe no mundo (objetos do mapa): copia as peças para a janela 3D,
-- com um chão de grama embaixo, e a câmera gira em volta do centro dele
local function worldPreview(parent: Instance, key: string, src: Model?, height: number?): ViewportFrame?
	if not src then
		return nil
	end
	-- caixa só das peças visíveis (a base invisível de toque é bem maior que o modelo)
	local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, d in src:GetDescendants() do
		local sz, q = d:IsA("BasePart") and d.Transparency < 1 and d.Size, d:IsA("BasePart") and d.Position
		if sz and q then
			local h = sz * 0.5
			lo = Vector3.new(math.min(lo.X, q.X - h.X), math.min(lo.Y, q.Y - h.Y), math.min(lo.Z, q.Z - h.Z))
			hi = Vector3.new(math.max(hi.X, q.X + h.X), math.max(hi.Y, q.Y + h.Y), math.max(hi.Z, q.Z + h.Z))
		end
	end
	if lo.X == math.huge then
		return nil
	end
	local ext = hi - lo
	local cf = CFrame.new((lo + hi) * 0.5)
	local size = math.max(ext.X, ext.Z, 8)
	local vpf = viewport3D(parent, key, function(m)
		for _, ch in src:GetChildren() do
			if not ch:IsA("BillboardGui") then
				local cl = ch:Clone()
				if cl then
					for _, d in cl:GetDescendants() do
						if d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire") then
							d:Destroy()
						end
					end
					cl.Parent = m
				end
			end
		end
		-- chão redondo de grama com borda de terra, como uma peça de tabuleiro
		local gy = cf.Position.Y - ext.Y / 2
		for i, g in { { size * 1.3, 0.8, "#6e5236", Enum.Material.Ground }, { size * 1.22, 0.82, "#6f8f45", Enum.Material.Grass } } do
			local ground = Instance.new("Part")
			ground.Anchored = true
			ground.Shape = Enum.PartType.Cylinder
			ground.Size = Vector3.new(g[2], g[1], g[1])
			ground.CFrame = CFrame.new(cf.Position.X, gy - g[2] / 2 - 0.05 + (i - 1) * 0.02, cf.Position.Z) * CFrame.Angles(0, 0, math.pi / 2)
			ground.Color = Color3.fromHex(g[3])
			ground.Material = g[4]
			ground.Parent = m
		end
	end, cf.Position - Vector3.new(0, ext.Y * 0.1, 0), size * 1.15 + 6)
	if vpf then
		vpf.Size = UDim2.new(1, 0, 0, height or 170)
	end
	return vpf
end
P.worldPreview = worldPreview
local function buildingPreview(parent: Instance, btype: string, w: number, d: number, lvl: number): any
	local fn = (CityBuild :: any)[btype]
	if not fn then
		return nil
	end
	-- foto de estúdio do prédio na faixa de nível (arte enviada): fica no lugar da janela 3D
	local tier = CityBuild.tier(lvl)
	for _, foto in { "predio_" .. btype .. "_" .. tier, "predio_" .. btype } do
		local im = K.Art.image(parent, foto, { Size = UDim2.new(1, 0, 0, 170) })
		if im then
			return im
		end
	end
	-- modelo do Blender do prédio (versão da faixa de nível, se houver), igual ao da cidade
	local nome = Models3D.building(btype, tier)
	return viewport3D(parent, btype .. ":" .. lvl .. ":" .. tostring(nome), function(m)
		local mdl = nome and Models3D.place(nome, CFrame.new(0, 0.3, 0), math.min(w, d) * 0.9)
		if mdl then
			mdl.Parent = m
		else
			fn(m, 0, 0, w, d, lvl)
		end
		-- chão redondo de grama com borda de terra (assenta no pedestal da vitrine)
		local sz = math.max(w, d) * 1.25 + 6
		for i, g in { { sz + 2, 0.8, "#6e5236", Enum.Material.Ground }, { sz, 0.82, "#6f8f45", Enum.Material.Grass } } do
			local ground = Instance.new("Part")
			ground.Anchored = true
			ground.Shape = Enum.PartType.Cylinder
			ground.Size = Vector3.new(g[2], g[1], g[1])
			ground.CFrame = CFrame.new(0, 0.3 - g[2] / 2 + (i - 1) * 0.02, 0) * CFrame.Angles(0, 0, math.pi / 2)
			ground.Color = Color3.fromHex(g[3])
			ground.Material = g[4]
			ground.Parent = m
		end
	end, Vector3.new(0, math.max(w, d) * 0.28, 0), math.max(w, d) * 1.9 + 8)
end
-- grade de N colunas que ocupa a largura toda
local function gridOf(c, cols: number, h: number, gap: number?)
	local g = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	local gp = gap or 10
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / cols, -gp * (cols - 1) / cols - 1, 0, h), CellPadding = UDim2.fromOffset(gp, gp), SortOrder = Enum.SortOrder.LayoutOrder }, g)
	return g
end
-- estátua 3D do comandante (Guerra de Nações e Salão dos Heróis; a ficha do comandante usa o retrato 2D)
local function heroPreview(parent: Instance, heroId: string, skinId: string?): ViewportFrame?
	local sk = skinId or Data.equippedSkins[heroId] or ""
	return viewport3D(parent, "hero:" .. heroId .. ":" .. sk, function(m)
		Figure.build(m, heroId, sk ~= "" and sk or nil)
	end, Vector3.new(0, 3.9, 0), 11.5, true, { "#3b4a5e", "#14181f" })
end
RunService.RenderStepped:Connect(function()
	local vpf, cam = preview.vpf, preview.cam
	if vpf and cam and vpf.Parent and modal and modal.Visible then
		local a = preview.swing and math.sin(os.clock() * 0.8) * 0.55 or os.clock() * 0.35
		local up = preview.swing and 0.12 or 0.55
		local eye = preview.center + Vector3.new(math.sin(a) * preview.dist, preview.dist * up, math.cos(a) * preview.dist)
		cam.CFrame = CFrame.lookAt(eye, preview.center)
	end
end)

-- janelas 3D das tropas (uma por tipo/nível, reaproveitadas; câmera fixa, sem custo por quadro)
local unitVP: { [string]: ViewportFrame } = {}
local function unitViewport(parent: Instance, ty: string, tier: number): ViewportFrame?
	local key = ty .. tier
	local vpf = unitVP[key]
	if not vpf then
		local v = K.new("ViewportFrame", { Name = "Tropa3D", BackgroundColor3 = Color3.new(1, 1, 1), Ambient = Color3.fromHex("#9a9a9a"), LightColor = Color3.fromHex("#fff4dc"), LightDirection = Vector3.new(-1, -2, -0.6) }) :: ViewportFrame
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#b9c9b0"), Color3.fromHex("#4d5a3a")) }, v)
		K.corner(v, 10)
		local wm = K.new("WorldModel", {}, v)
		local ok = pcall(function()
			Units.build(wm, ty, tier)
			B3.part(wm, Vector3.new(9, 0.3, 6), CFrame.new(0, -0.15, 0), "#6f8f45", Enum.Material.Grass)
		end)
		if not ok then
			v:Destroy()
			return nil
		end
		local cam = Instance.new("Camera")
		cam.FieldOfView = 36
		if ty == "inf" then
			cam.CFrame = CFrame.lookAt(Vector3.new(2.9, 3.6, 6.6), Vector3.new(0.2, 1.3, 0))
		else
			local far = tier == 3 and 1.15 or 1
			cam.CFrame = CFrame.lookAt(Vector3.new(4.2, 5.0, 9.2) * far, Vector3.new(0.2, 1.1, 0))
		end
		cam.Parent = v
		v.CurrentCamera = cam
		unitVP[key] = v
		vpf = v
	end
	vpf.Parent = parent
	return vpf
end

local function clearBody()
	if preview.vpf then
		preview.vpf.Parent = nil -- reaproveitada no próximo desenho
	end
	for _, v in unitVP do
		v.Parent = nil
	end
	for _, c in body:GetChildren() do
		c:Destroy()
	end
	local content = K.new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, body)
	K.pad(content, 14, 10)
	K.list(content, 8)
	return content
end

local pendingRefresh = false
function P.open(name: string, title: string, fn: (Instance, any, any, ...any) -> (), ...: any)
	P.cur = { name = name, title = title, fn = fn, args = table.pack(...), st = {} }
	if not modal.Visible then
		-- janela entra com fundo escurecendo e um pequeno salto
		modal.BackgroundTransparency = 1
		K.tween(modal, 0.2, { BackgroundTransparency = 0.45 })
		K.pop(sheet, 0.82, 0.34)
	end
	modal.Visible = true
	body.CanvasPosition = Vector2.zero
	P.refresh()
end
function P.refresh()
	local cur = P.cur
	if not cur or not Net.s then
		return
	end
	if GuiService.SelectedObject ~= nil and GuiService.SelectedObject:IsDescendantOf(body) then
		return -- jogador navegando com controle: não reconstruir
	end
	local typing = UIS:GetFocusedTextBox()
	if typing and typing:IsDescendantOf(body) then
		pendingRefresh = true -- jogador digitando: redesenha quando sair da caixa de texto
		return
	end
	pendingRefresh = false
	local pos = body.CanvasPosition
	titleL.Text = cur.title
	local content = clearBody()
	local ok, err = pcall(cur.fn, content, Net.s, cur.st, table.unpack(cur.args, 1, cur.args.n))
	if not ok then
		warn("[7x] painel " .. cur.name .. ": " .. tostring(err))
	end
	task.defer(function()
		body.CanvasPosition = pos
	end)
end
UIS.TextBoxFocusReleased:Connect(function()
	if pendingRefresh then
		task.defer(P.refresh)
	end
end)
-- rola o conteúdo até o fim (chat)
function P.scrollEnd()
	task.delay(0.05, function()
		if body then
			body.CanvasPosition = Vector2.new(0, 1e6)
		end
	end)
end
function P.close()
	P.cur = nil
	if modal then
		modal.Visible = false
	end
end
function P.isOpen(name: string?): boolean
	return P.cur ~= nil and (name == nil or P.cur.name == name)
end
P.retitle = function(t: string)
	if P.cur then
		P.cur.title = t
		titleL.Text = t
	end
end

-- executa ação e redesenha
-- ações cujo resgate abre a janela de recompensas
local SHOW_REWARDS = { sleighCatch = true, redeemCode = true, bondCash = true, chronClaim = true, merchantBuy = true, newsRead = true, xmasGift = true, airdropOpen = true, cipherSolve = true, convoyClaim = true, histGift = true, villageTribute = true, morseSend = true, agiftOpen = true, minesOpen = true, minesStop = true, mascotPlay = true, opClaim = true, bossClaim = true, bossGlobal = true, claimLogin = true, claimVipChest = true, claimGift = true, claimAch = true, claimMail = true, claimAllMail = true,
	claimDailyChest = true, claimEvent = true, claimCard = true, passClaim = true, arenaClaim = true, honorBuy = true }
local function act(name: string, args: any?): (boolean, any)
	local ok, res = Net.act(name, args)
	P.refresh()
	if ok and SHOW_REWARDS[name] and type(res) == "table" and type(res.rew) == "table" and P.hooks.rewards then
		P.hooks.rewards(res.rew)
	end
	return ok, res
end
P.act = act

local function bonusText(bonus): string
	local names = { atk = "ataque", def = "defesa", hp = "vida" }
	local types = { inf = "infantaria", art = "artilharia", tnk = "blindados", all = "todas as tropas" }
	local parts = {}
	for k, v in bonus do
		local a, b = string.match(k, "^(%a+)_(%a+)$")
		if a and names[a] then
			table.insert(parts, string.format("+%d%% %s (%s)", math.floor(v * 100 + 0.5), names[a], types[b] or b))
		elseif k == "gather" then
			table.insert(parts, string.format("+%d%% velocidade de coleta", math.floor(v * 100 + 0.5)))
		elseif k == "march" then
			table.insert(parts, string.format("+%d%% velocidade de marcha", math.floor(v * 100 + 0.5)))
		elseif k == "leader" then
			table.insert(parts, string.format("+%d%% liderança", math.floor(v * 100 + 0.5)))
		end
	end
	table.sort(parts)
	return table.concat(parts, " · ")
end
P.bonusText = bonusText

local function queueBlock(parent: Instance, s, kind: string, i: any, q)
	local c = K.card(parent, K.C.olive3)
	local left = q["end"] - G.now()
	-- ampulheta no medalhão, nome e tempo, barra azul brilhante
	local top = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36) })
	K.medal(top, "⏳", 34, "#2f78c4", { Position = UDim2.fromOffset(0, 1) })
	K.label(top, "<b>" .. q.label .. "</b> · falta " .. U.fmtTime(left), 15, { Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -44, 1, 0), AutomaticSize = Enum.AutomaticSize.None })
	local _, fg = K.bar(c, 1 - left / math.max(1, q["end"] - q.start), Color3.fromHex("#5fc4ff"), 12)
	K.shine(fg)
	local r = K.row(c, 8)
	K.tag("btn:speed", K.button(r, "Acelerar", "gold", function()
		P.open("speed", "Acelerar", P.speedPanel, kind, i)
	end))
	if kind == "build" and left <= G.perks(s).freeSec then
		K.tag("btn:free", K.button(r, "Grátis", "green", function()
			act("freeFinish", { kind = kind, i = i })
		end))
	end
	if s.alliance and not q.ask then
		K.button(r, "Pedir ajuda", "blue", function()
			act("askHelp", { kind = kind, i = i })
		end)
	end
end

P.queueBlock = queueBlock

-- ---------- peças visuais comuns (telas dos prédios, das tropas e do comandante) ----------
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
-- ícone do tipo de tropa (cartões dos comandantes, selo da ficha e reserva das tropas sem 3D)
local SPEC_ICON = { inf = "🪖", art = "💥", tnk = "🛡️", all = "⭐", gather = "🚚" }
local function shade3(col: Color3, light: number, dark: number): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, col:Lerp(WHITE, light)), ColorSequenceKeypoint.new(0.5, col), ColorSequenceKeypoint.new(1, col:Lerp(BLACK, dark)),
	})
end
-- pílula com bandeira ou ícone e texto (origem, época, função)
local function heroChip(parent: Instance, order: number, text: string, col: Color3, flagId: string?, icon: string?)
	local f = K.new("Frame", { Name = "Selo", Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, LayoutOrder = order }, parent)
	K.corner(f, 12)
	K.new("UIGradient", { Rotation = 90, Color = shade3(col, 0.22, 0.4) }, f)
	K.new("UIStroke", { Color = Color3.fromHex("#f2c14e"), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	K.pad(f, 7, 0)
	K.list(f, 5, true)
	if flagId then
		Flag.icon(f, flagId, 24, 15, { LayoutOrder = 1 })
	elseif icon then
		K.new("TextLabel", { Size = UDim2.fromOffset(16, 24), BackgroundTransparency = 1, Text = icon, TextSize = 12, Font = K.BOLD, LayoutOrder = 1 }, f)
	end
	K.new("TextLabel", {
		Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = text, Font = K.BOLD, TextSize = 12,
		TextColor3 = K.C.paper, TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.45, LayoutOrder = 2,
	}, f)
	return f
end

-- ======================================================================
-- Edifício
-- ======================================================================
-- ---------- tela do prédio: vitrine com raios, ficha "agora → próximo" e cartão de melhoria em pergaminho ----------
-- emoji de reserva (sem 3D) e cor da vitrine de cada prédio
local BUILD_LOOK: { [string]: { string } } = {
	hq = { "🏰", "#2f5aa8", "Centro de comando" }, defense = { "🛡️", "#66707e", "Defesa da base" }, farm = { "🌾", "#4f9e3a", "Produz recursos" },
	steelmill = { "⚙️", "#56708f", "Produz recursos" }, oilwell = { "🛢️", "#8a5a2b", "Produz recursos" }, mint = { "🏦", "#b8862a", "Produz recursos" },
	barracks = { "🪖", "#5f7a3a", "Treino de tropas" }, artillery = { "💥", "#9a4a2a", "Treino de tropas" }, tankfactory = { "🏭", "#3f6b72", "Treino de tropas" },
	hospital = { "🏥", "#b8433b", "Cura tropas" }, lab = { "🔬", "#6a4bb0", "Pesquisa" }, command = { "🎖️", "#8a2a3a", "Comandantes" },
	depot = { "📦", "#7a6a4a", "Protege recursos" }, embassy = { "🤝", "#2a8a8a", "Aliança" },
}
local RES_HEX = { food = "#8fd14f", steel = "#9fb7d6", oil = "#5b6b8a", gold = "#ffcf4a", gems = "#7fd6ff" }

-- conta do jogo como se o prédio estivesse noutro nível (só para mostrar; o estado volta como estava)
local function atLevel(s, id: string, n: number, fn: () -> number): number
	local b = s.b[id]
	local old = b and b.lvl
	if b then
		b.lvl = n
	else
		s.b[id] = { lvl = n, acc = 0 }
	end
	local ok, v = pcall(fn)
	if b then
		b.lvl = old
	else
		s.b[id] = nil
	end
	return ok and v or 0
end

type BStat = { icon: string, name: string, now: number, nxt: number?, max: number, fmt: (number) -> string, color: string }
-- o que o prédio faz, em números: agora, no próximo nível e no nível máximo (para a barra)
local function buildStats(s, sl, bd, lvl: number, id: string): { BStat }
	local out: { BStat } = {}
	local nxt = lvl < bd.max and lvl + 1 or nil
	local function add(icon: string, name: string, color: string, fn: () -> number, fmt: ((number) -> string)?)
		table.insert(out, {
			icon = icon, name = name, color = color, fmt = fmt or U.fmt,
			now = fn(), nxt = nxt and atLevel(s, id, nxt, fn), max = atLevel(s, id, bd.max, fn),
		})
	end
	if bd.prod then
		add(Data.RES_ICON[bd.prod], "Produção por hora", RES_HEX[bd.prod] or "#8fd14f", function()
			return math.floor(G.slotRate(s, id) * 60 + 0.5)
		end)
	end
	if bd.trains then
		local ty = bd.trains
		add("🪖", "Tropas por lote", "#ffb04a", function()
			return G.trainCapS(s, ty)
		end)
	end
	local t = sl.type
	if t == "hospital" then
		add("🏥", "Vagas no hospital", "#ff7a7a", function()
			return G.hospitalCapS(s)
		end)
	elseif t == "lab" then
		add("🔬", "Nível máximo das pesquisas", "#b48cff", function()
			return math.min(G.lvl(s, "lab"), Data.RESEARCH_MAX)
		end)
	elseif t == "command" then
		add("🎖️", "Nível máximo dos comandantes", "#ff8a6a", function()
			return G.heroMaxLvl(s)
		end)
	elseif t == "depot" then
		add("🔐", "Proteção por recurso", "#e8c46a", function()
			return Data.protectCap(G.lvl(s, "depot"))
		end)
	elseif t == "defense" then
		add("🛡️", "Defesa da guarnição", "#5fb2ff", function()
			return G.lvl(s, "defense") * 3
		end, function(v: number): string
			return "+" .. v .. "%"
		end)
	elseif t == "hq" then
		add("🚩", "Marchas simultâneas", "#ff7a4d", function()
			return G.maxMarches(s)
		end)
		add("🏗️", "Limite dos prédios", "#7fd6ff", function()
			return G.castle(s)
		end)
	end
	-- poder que o próprio prédio dá (diferença para o prédio no nível 0)
	local base = atLevel(s, id, 0, function()
		return G.power(s)
	end)
	add("💪", "Poder do prédio", "#ffd23f", function()
		return G.power(s) - base
	end)
	-- com poucas linhas, o próprio nível também vira barra
	if #out < 3 then
		add("⬆️", "Nível do prédio", "#7fd6ff", function()
			return G.lvl(s, id)
		end)
	end
	return out
end

-- linha "ícone nome [barra] agora ➜ próximo"; a parte clara da barra mostra o ganho do próximo nível
local function buildStatRow(parent: Instance, y: number, st: BStat)
	local col = Color3.fromHex(st.color)
	local row = K.new("Frame", { Name = "Numero", Position = UDim2.fromOffset(8, y), Size = UDim2.new(1, -16, 0, 20), BackgroundTransparency = 1, ZIndex = 3 }, parent)
	K.new("TextLabel", { Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Text = st.icon, TextSize = 14, Font = K.BOLD, ZIndex = 3 }, row)
	K.new("TextLabel", {
		Position = UDim2.fromOffset(23, 0), Size = UDim2.new(0.44, -23, 1, 0), BackgroundTransparency = 1, Text = st.name, Font = K.BOLD, TextSize = 13,
		TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3,
	}, row)
	local track = K.new("Frame", { Position = UDim2.new(0.44, 4, 0, 5), Size = UDim2.new(0.24, -8, 0, 10), BackgroundColor3 = Color3.fromHex("#070d19"), ZIndex = 3 }, row)
	K.corner(track, 5)
	K.stroke(track, K.C.brass, 1, 0.45)
	local mx = math.max(st.max, 1)
	if st.nxt and st.nxt > st.now then
		local ghost = K.new("Frame", { Size = UDim2.new(math.clamp(st.nxt / mx, 0.06, 1), 0, 1, 0), BackgroundColor3 = Color3.fromHex("#9cf07a"), BackgroundTransparency = 0.55, ZIndex = 3 }, track)
		K.corner(ghost, 5)
	end
	local fill = K.new("Frame", { Size = UDim2.new(math.clamp(st.now / mx, st.now > 0 and 0.06 or 0, 1), 0, 1, 0), BackgroundColor3 = WHITE, ZIndex = 4 }, track)
	K.corner(fill, 5)
	K.new("UIGradient", { Rotation = 90, Color = shade3(col, 0.5, 0.35) }, fill)
	K.new("Frame", { Position = UDim2.new(0, 3, 0, 2), Size = UDim2.new(1, -6, 0, 2), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 4 }, fill)
	local txt = st.fmt(st.now)
	if st.nxt and st.nxt ~= st.now then
		txt ..= '  <font color="#ffd76a">➜</font>  <font color="#9cf07a">' .. st.fmt(st.nxt) .. "</font>"
	elseif not st.nxt then
		txt ..= '  <font color="#ffd76a" size="11">★ Máx</font>'
	end
	K.new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, -1), Size = UDim2.new(0.32, 0, 0, 22), BackgroundTransparency = 1, RichText = true,
		Text = txt, Font = K.HEAD, TextSize = 16, TextColor3 = col:Lerp(WHITE, 0.45), TextXAlignment = Enum.TextXAlignment.Right,
		TextStrokeColor3 = Color3.fromHex("#05080f"), TextStrokeTransparency = 0.35, ZIndex = 3,
	}, row)
end

-- vitrine do prédio: raios atrás da prévia 3D (ou do emoji grande), estrelas e fita do nível; à direita a ficha
local function buildHeader(c: Instance, s, sl, bd, lvl: number, id: string)
	local look = BUILD_LOOK[sl.type] or { "🏠", "#3d5a80", "Centro de comando" }
	local tint = Color3.fromHex(look[2])
	local stats = buildStats(s, sl, bd, lvl, id)
	local H = 244
	local top = K.frame(c, { Name = "Vitrine", Size = UDim2.new(1, 0, 0, H), BackgroundColor3 = WHITE })
	K.corner(top, 14)
	K.new("UIGradient", { Rotation = 20, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, tint:Lerp(BLACK, 0.1)), ColorSequenceKeypoint.new(0.34, tint:Lerp(Color3.fromHex("#16223a"), 0.55)),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#0e1729")),
	}) }, top)
	K.ornate(top, 14, 12)
	local clip = K.new("Frame", { Name = "Recorte", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 1 }, top)
	-- marca d'água: o emoji do prédio bem grande e apagado à direita, e faixas de luz inclinadas
	K.new("TextLabel", {
		Name = "Marca", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 16, 0, -30), Size = UDim2.fromOffset(230, 230), BackgroundTransparency = 1,
		Text = look[1], Font = K.BOLD, TextSize = 190, TextTransparency = 0.9, ZIndex = 1,
	}, clip)
	for i, x in { 0.34, 0.42 } do
		K.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.5), Size = UDim2.new(0, i == 1 and 46 or 18, 2, 0), Rotation = 24,
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.94, BorderSizePixel = 0, ZIndex = 1,
		}, clip)
	end

	-- vitrine: raios e brilho dourados, emoji de reserva por baixo e a prévia 3D por cima
	local stars = lvl > 0 and math.min(5, math.floor(lvl / 5) + 1) or 0
	local stage = K.new("Frame", { Name = "Palco", Position = UDim2.fromOffset(10, 10), Size = UDim2.new(0, 226, 1, -20), BackgroundTransparency = 1, ZIndex = 2 }, clip)
	local rays = Fx.rays(stage, { n = 12, color = Color3.fromHex("#ffe9a8"):Lerp(tint, 0.25), len = 400, width = 56, z = 2, alpha = 0.64, period = 26 })
	rays.Position = UDim2.fromScale(0.5, 0.42)
	local glow = Fx.glow(stage, 240, Color3.fromHex("#fff0b0"):Lerp(tint, 0.2), 2, 0.85)
	glow.Position = UDim2.fromScale(0.5, 0.42)
	if stars >= 3 then
		local sp = Fx.sparkles(stage, stars >= 5 and 8 or 5, 96, Color3.fromHex("#fff4c2"), 5)
		sp.Position = UDim2.fromScale(0.5, 0.42)
	end
	-- pedestal: disco de pedra clara com aro dourado e sombra
	local floor = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 160), Size = UDim2.fromOffset(196, 34), BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, ZIndex = 3 }, stage)
	K.round(floor)
	local disc = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 154), Size = UDim2.fromOffset(180, 30), BackgroundColor3 = WHITE, ZIndex = 3 }, stage)
	K.round(disc)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#e9e2cf"), Color3.fromHex("#8f8670")) }, disc)
	K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, disc)
	local spare = K.new("TextLabel", {
		Name = "Reserva", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 92), Size = UDim2.fromOffset(130, 130), BackgroundTransparency = 1,
		Text = look[1], Font = K.BOLD, TextSize = 96, ZIndex = 3,
	}, stage)
	local vpf = buildingPreview(stage, sl.type, sl.w * 8, sl.d * 8, math.max(1, lvl))
	if vpf then
		vpf.AnchorPoint = Vector2.new(0.5, 0)
		vpf.Position = UDim2.new(0.5, 0, 0, -2)
		vpf.Size = UDim2.fromOffset(226, 172)
		vpf.ZIndex = 4
		vpf.BackgroundTransparency = 1
		vpf.ImageTransparency = lvl > 0 and 0 or 0.3
		for _, d in vpf:GetChildren() do
			if d:IsA("UIStroke") then
				d:Destroy()
			end
		end
		-- com o 3D na frente, o emoji vira só um vulto atrás (aparece inteiro se a prévia não carregar)
		spare.TextTransparency = 0.85
	end
	if stars > 0 then
		Fx.stars(stage, stars, 5, 22, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 172), ZIndex = 6 })
	end
	K.ribbon(stage, lvl > 0 and ("Nv " .. lvl) or "Terreno livre", { Position = UDim2.new(0.5, 0, 1, -13), Size = UDim2.fromOffset(0, 26), TextSize = 17, ZIndex = 7 }, "#c8382e", "#101a2e")

	-- ficha à direita: medalhão, nome, selos, descrição e os números "agora ➜ próximo"
	local info = K.new("Frame", { Name = "Ficha", Position = UDim2.fromOffset(246, 12), Size = UDim2.new(1, -258, 1, -24), BackgroundTransparency = 1, ZIndex = 3 }, clip)
	K.medal(info, look[1], 48, look[2], { Position = UDim2.fromOffset(0, 0), ZIndex = 3 })
	local nm = K.new("TextLabel", {
		Name = "Nome", Position = UDim2.fromOffset(58, 2), Size = UDim2.new(1, -58, 0, 36), BackgroundTransparency = 1, Text = bd.name, Font = K.HEAD,
		TextScaled = true, TextColor3 = Color3.fromHex("#fff6dc"), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, info)
	K.new("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 16 }, nm)
	K.new("UIStroke", { Color = Color3.fromHex("#1a0f04"), Thickness = 2, Transparency = 0.1 }, nm)
	local rule = K.new("Frame", { Position = UDim2.fromOffset(58, 42), Size = UDim2.new(1, -58, 0, 3), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, info)
	K.new("UIGradient", { Color = K.GOLD, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 1) }) }, rule)
	local dia = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(10, 10), Rotation = 45, ZIndex = 4 }, rule)
	K.gold(dia, 135)
	local chips = K.new("Frame", { Name = "Selos", Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, ZIndex = 3 }, info)
	K.list(chips, 6, true).Wraps = true
	heroChip(chips, 1, lvl > 0 and string.format("Nível %d / %d", lvl, bd.max) or ("Nível máximo: " .. bd.max), Color3.fromHex("#2a3c5e"), nil, "⬆️")
	if lvl > 0 then
		heroChip(chips, 2, "Estágio " .. stars .. " de 5", Color3.fromHex("#7a5a14"), nil, "★")
	end
	heroChip(chips, 3, look[3], tint, nil, look[1])
	K.new("TextLabel", {
		Name = "Descricao", Position = UDim2.fromOffset(2, 84), Size = UDim2.new(1, -2, 0, 34), BackgroundTransparency = 1, Text = bd.desc, Font = K.BODY, TextSize = 13,
		TextWrapped = true, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3,
	}, info)
	local y0 = 122
	local box = K.new("Frame", { Name = "Numeros", Position = UDim2.fromOffset(0, y0), Size = UDim2.new(1, 0, 1, -y0), BackgroundColor3 = Color3.fromHex("#060b16"), BackgroundTransparency = 0.35, ZIndex = 3 }, info)
	K.corner(box, 10)
	K.new("UIStroke", { Color = Color3.fromHex("#d9a843"), Thickness = 1, Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
	K.new("TextLabel", {
		Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.dim,
		Text = lvl < bd.max and string.format("O que melhora no nível %d", lvl + 1) or "Nível máximo alcançado.", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, box)
	-- linhas espaçadas para ocupar a caixa (até 3)
	local gap = math.min(30, math.floor(72 / math.max(1, math.min(#stats, 3))))
	for i, stt in stats do
		if i <= 3 then
			buildStatRow(box, 24 + (i - 1) * gap, stt)
		end
	end
	return top
end

-- pílula de custo (vermelha quando falta) e de tempo; light = sobre pergaminho; small = cartões pequenos
local function costPill(parent: Instance, icon: string, text: string, ok: boolean, light: boolean, order: number, small: boolean?)
	local h = small and 20 or 28
	local f = K.new("Frame", { Name = "Custo", Size = UDim2.fromOffset(0, h), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, LayoutOrder = order }, parent)
	K.corner(f, h // 2)
	local bg = if light then (ok and { "#fffaf0", "#ead9b0" } or { "#ffd9d2", "#f19c8e" }) else (ok and { "#22385e", "#0b1426" } or { "#6a1d16", "#2e0b08" })
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(bg[1]), Color3.fromHex(bg[2])) }, f)
	K.new("UIStroke", { Color = Color3.fromHex(ok and (light and "#b08a4a" or "#d9a843") or (light and "#c0392b" or "#ff8a7a")), Thickness = small and 1 or 1.5, Transparency = ok and 0.3 or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	K.pad(f, small and 6 or 9, 0)
	K.list(f, small and 2 or 4, true)
	K.new("TextLabel", { Size = UDim2.fromOffset(small and 14 or 20, h), BackgroundTransparency = 1, Text = icon, TextSize = small and 11 or 15, Font = K.BOLD, LayoutOrder = 1 }, f)
	K.new("TextLabel", {
		Size = UDim2.fromOffset(0, h), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = text, Font = K.BOLD, TextSize = small and 12 or 15, LayoutOrder = 2,
		TextColor3 = Color3.fromHex(ok and (light and "#3a2406" or "#f7f0de") or (light and "#a31c12" or "#ff8a7a")),
	}, f)
	return f
end
-- fileira de pílulas com os custos (mesma ordem e mesma regra de "falta" de K.costs)
local function costPills(parent: Instance, cost, s, light: boolean, timeText: string?, small: boolean?)
	local r = K.row(parent, small and 4 or 6)
	local n = 0
	for _, res in { "food", "steel", "oil", "gold", "gems" } do
		local v = cost[res]
		if v and v > 0 then
			local have = if res == "gems" then s.gems else s.res[res]
			n += 1
			costPill(r, Data.RES_ICON[res], U.fmt(v), have >= v, light, n, small)
		end
	end
	if timeText then
		local tp = costPill(r, "⏱", timeText, true, light, 99, small)
		local g = tp:FindFirstChildOfClass("UIGradient")
		if g then
			g.Color = light and ColorSequence.new(Color3.fromHex("#e6f2ff"), Color3.fromHex("#b9d3ee")) or ColorSequence.new(Color3.fromHex("#2b5a8c"), Color3.fromHex("#112a48"))
		end
	end
	return r
end
-- selo de requisito (verde cumprido, vermelho pendente)
local function reqSeal(parent: Instance, ok: boolean, text: string, order: number)
	local f = K.new("Frame", { Name = "Requisito", Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, LayoutOrder = order }, parent)
	K.corner(f, 12)
	local col = Color3.fromHex(ok and "#3f8f32" or "#b8322a")
	K.new("UIGradient", { Rotation = 90, Color = shade3(col, 0.25, 0.35) }, f)
	K.new("UIStroke", { Color = Color3.fromHex(ok and "#1f4f16" or "#5a0f0a"), Thickness = 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	K.pad(f, 9, 0)
	K.list(f, 0, true)
	K.new("TextLabel", {
		Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = (ok and "✔ " or "✘ ") .. text, Font = K.BOLD, TextSize = 13,
		TextColor3 = WHITE, TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.5,
	}, f)
	return f
end
-- medalha redonda com número (nível atual / próximo)
local function lvlBadge(parent: Instance, n: number, next: boolean, order: number)
	local b = K.new("Frame", { Size = UDim2.fromOffset(40, 40), LayoutOrder = order }, parent)
	if next then
		b.BackgroundColor3 = WHITE
		K.new("UIGradient", { Rotation = 90, Color = shade3(Color3.fromHex("#4fb83a"), 0.45, 0.4) }, b)
	else
		K.gold(b, 135)
	end
	K.round(b)
	K.new("UIStroke", { Color = Color3.fromHex(next and "#1f4f16" or "#4a2c08"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	K.new("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = tostring(n), Font = K.HEAD, TextSize = 20,
		TextColor3 = next and WHITE or Color3.fromHex("#3a2406"), TextStrokeColor3 = Color3.fromHex("#0d2a08"), TextStrokeTransparency = next and 0.3 or 1,
	}, b)
	return b
end
-- cartão de pergaminho entre dois rolos de madeira com remate dourado (melhoria do prédio); devolve o papel
local function parchCard(c: Instance)
	local wrap = K.frame(c, { Name = "Pergaminho", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.list(wrap, -4, false, Enum.HorizontalAlignment.Center)
	local function roll(order: number)
		local r = K.new("Frame", { Name = "Rolo", Size = UDim2.new(1, 0, 0, 16), BackgroundColor3 = WHITE, LayoutOrder = order, ZIndex = 3 }, wrap)
		K.corner(r, 8)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("#f0d79a")), ColorSequenceKeypoint.new(0.45, Color3.fromHex("#c9994e")), ColorSequenceKeypoint.new(1, Color3.fromHex("#6e4a1c")),
		}) }, r)
		K.new("UIStroke", { Color = Color3.fromHex("#4a2f10"), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, r)
		for _, side in { 0, 1 } do
			local knob = K.new("Frame", { AnchorPoint = Vector2.new(side, 0.5), Position = UDim2.new(side, 0, 0.5, 0), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = WHITE, ZIndex = 4 }, r)
			K.round(knob)
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#8a4f22"), Color3.fromHex("#3a1d08")) }, knob)
			K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, knob)
		end
	end
	roll(1)
	local up = K.new("Frame", { Name = "Papel", Size = UDim2.new(1, -28, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE, LayoutOrder = 2, ZIndex = 2 }, wrap)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#e9d6a6")), ColorSequenceKeypoint.new(0.1, Color3.fromHex("#fbf1d6")),
		ColorSequenceKeypoint.new(0.88, Color3.fromHex("#f3e6c4")), ColorSequenceKeypoint.new(1, Color3.fromHex("#dcc590")),
	}) }, up)
	K.new("UIStroke", { Color = Color3.fromHex("#b08a4a"), Thickness = 1, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, up)
	K.new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 14) }, up)
	K.list(up, 8)
	roll(3)
	return up
end

function P.slotPanel(c, s, st, id: string)
	local sl = Data.SLOT_BY_ID[id]
	local bd = Data.BUILDINGS[sl.type]
	local lvl = G.lvl(s, id)
	local q, qi = G.buildingInQueue(s, id)
	P.retitle(bd.name .. (lvl > 0 and (" · Nv " .. lvl) or ""))
	-- topo: vitrine com a prévia 3D (nível atual, ou o próximo para terreno vazio) e a ficha do prédio
	buildHeader(c, s, sl, bd, lvl, id)
	if lvl == 0 then
		K.label(c, "Terreno livre: construa para começar.", 14, { TextColor3 = K.C.gold })
	end
	if lvl > 0 then
		local info = K.card(c)
		if bd.prod then
			local rate = G.slotRate(s, id)
			local b = s.b[id]
			local pr = K.frame(info, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
			K.list(pr, 10, true)
			local left = K.auto(pr, 4, { Size = UDim2.new(1, (b.acc or 0) >= 1 and -190 or 0, 0, 0) })
			K.label(left, string.format("Produção: <b>%s %s/h</b> · guardado: %s (até 30 min)", Data.RES_ICON[bd.prod], U.fmt(rate * 60), U.fmt(b.acc or 0)), 15)
			-- armazém da bolha: enche até 30 minutos de produção
			K.bar(left, (b.acc or 0) / math.max(1, rate * 30), Color3.fromHex(RES_HEX[bd.prod] or "#8fd14f"), 12)
			if (b.acc or 0) >= 1 then
				local cb = K.button(pr, "Coletar " .. Data.RES_ICON[bd.prod] .. " " .. U.fmt(b.acc), "green", function()
					act("collect", { slot = id })
				end, { Size = UDim2.fromOffset(180, 42), AutomaticSize = Enum.AutomaticSize.None, TextSize = 17 })
				K.glow(cb)
			end
		end
		if bd.trains then
			local r = K.row(info, 10)
			K.label(r, "Capacidade por lote: <b>" .. G.trainCapS(s, bd.trains) .. "</b> tropas", 15, { Size = UDim2.new(1, -210, 0, 0) })
			K.tag("btn:train-open", K.button(r, "Treinar " .. Data.TROOP_NAME[bd.trains], "gold", function()
				P.open("train", "Treinar", P.trainPanel, bd.trains)
			end, { Size = UDim2.fromOffset(200, 42), AutomaticSize = Enum.AutomaticSize.None, TextSize = 17 }))
		end
		if sl.type == "hospital" then
			K.label(info, string.format("Feridos: <b>%d</b> / capacidade %s", G.sumTroops(s.wounded), U.fmt(G.hospitalCapS(s))), 15)
			K.bar(info, G.sumTroops(s.wounded) / math.max(1, G.hospitalCapS(s)), Color3.fromHex("#ff7a7a"), 10)
			K.button(info, "Curar tropas", "gold", function()
				P.open("heal", "Hospital", P.healPanel)
			end)
		elseif sl.type == "lab" then
			K.tag("btn:research-open", K.button(info, "Pesquisar", "gold", function()
				P.open("research", "Centro de Pesquisa", P.researchPanel)
			end, { Size = UDim2.fromOffset(200, 42), AutomaticSize = Enum.AutomaticSize.None, TextSize = 17 }))
		elseif sl.type == "command" then
			K.label(info, "Nível máximo dos comandantes: <b>" .. G.heroMaxLvl(s) .. "</b>", 15)
			local r = K.row(info, 8)
			K.tag("btn:recruit-open", K.button(r, "Recrutar", "gold", function()
				P.open("recruit", "Recrutar comandantes", P.recruitPanel)
			end))
			K.button(r, "Comandantes", "ghost", function()
				P.open("heroes", "Comandantes", P.heroesPanel)
			end)
		elseif sl.type == "arsenal" then
			local r = K.row(info, 10)
			local e = G.featureErr(s, "arsenal")
			local ED = G.EquipData
			K.label(r, e or ("Forja " .. math.floor(ED.LEVEL_SPEED * 100 * math.max(0, lvl - 1) + 0.5) .. "% mais rápida · peças: " .. G.equipBagUsed(s) .. "/" .. ED.BAG_MAX), 15, { Size = UDim2.new(1, -230, 0, 0) })
			local ab = K.tag("btn:arsenal-open", K.button(r, "🪖 Abrir Arsenal", "gold", function()
				if P.hooks.arsenal then
					P.hooks.arsenal()
				end
			end, { Size = UDim2.fromOffset(220, 42), AutomaticSize = Enum.AutomaticSize.None, TextSize = 17 }))
			if e then
				K.disable(ab, "🔒 QG " .. G.featureHq("arsenal"))
			end
		elseif sl.type == "embassy" then
			K.button(info, "Aliança", "gold", function()
				P.open("alliance", "Aliança", P.hooks.alliance or P.alliancePanel)
			end)
		elseif sl.type == "mint" then
			K.tag("btn:bonds-open", K.button(info, "📜 Títulos de Guerra", "gold", function()
				if P.hooks.bonds then
					P.hooks.bonds()
				end
			end))
		elseif sl.type == "depot" then
			K.label(info, "Protege <b>" .. U.fmt(Data.protectCap(lvl)) .. "</b> de cada recurso contra saques.", 15)
		elseif sl.type == "defense" then
			K.label(info, "Defesa da guarnição: <b>+" .. lvl * 3 .. "%</b>", 15)
			if P.hooks.guardCard then
				P.hooks.guardCard(info, s)
			end
		elseif sl.type == "hq" then
			local r = K.row(info, 10)
			K.label(r, "Marchas simultâneas: <b>" .. G.maxMarches(s) .. "</b> · Poder: <b>" .. U.fmt(G.power(s)) .. "</b>", 15, { Size = UDim2.new(1, -260, 0, 0) })
			local ob = K.button(r, "Ofertas especiais do QG", "gem", function()
				if P.hooks.openShop then
					P.hooks.openShop("hq")
				end
			end, { Size = UDim2.fromOffset(250, 42), AutomaticSize = Enum.AutomaticSize.None, TextSize = 16 })
			K.shine(ob)
		end
	end
	if q then
		queueBlock(c, s, "build", qi, q)
		return
	end
	local nxt = lvl + 1
	if nxt > bd.max then
		-- nível máximo: fita dourada no lugar do cartão de melhoria
		local mx = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46) })
		K.ribbon(mx, "👑  Nível máximo alcançado.", { TextSize = 20, Size = UDim2.fromOffset(0, 36) }, "#b8862a", "#16223a")
		return
	end
	-- cartão de melhoria em pergaminho: nível atual ➜ próximo, requisitos em selos, custos em pílulas, tempo e botão
	local up = parchCard(c)
	local head = K.frame(up, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42) })
	K.list(head, 8, true)
	if lvl > 0 then
		lvlBadge(head, lvl, false, 1)
		K.new("TextLabel", { Size = UDim2.fromOffset(22, 40), BackgroundTransparency = 1, Text = "➜", Font = K.BOLD, TextSize = 24, TextColor3 = Color3.fromHex("#b8862a"), LayoutOrder = 2 }, head)
	end
	lvlBadge(head, nxt, true, 3)
	K.new("TextLabel", {
		Size = UDim2.new(1, -150, 0, 40), BackgroundTransparency = 1, Text = lvl == 0 and "Construir" or ("Melhorar para o nível " .. nxt), Font = K.HEAD, TextSize = 24,
		TextColor3 = Color3.fromHex("#3a2406"), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 4,
	}, head)
	K.frame(up, { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromHex("#8a6a3a"), BackgroundTransparency = 0.5 })
	local reqs = G.buildReq(s, id)
	if #reqs > 0 then
		local rr = K.row(up, 6)
		for i, r in reqs do
			reqSeal(rr, r.ok, r.text, i)
		end
	end
	local cost = Data.buildCost(sl.type, nxt)
	local body = K.frame(up, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.list(body, 10, true)
	local pills = costPills(body, cost, s, true, U.fmtTime(Data.buildTime(sl.type, nxt) / G.buildSpeed(s)))
	pills.Size = UDim2.new(1, -222, 0, 0)
	local okReq = true
	for _, r in reqs do
		okReq = okReq and r.ok
	end
	local free = false
	for _, b in s.builders do
		if not b then
			free = true
		end
	end
	local btn = K.tag("btn:build", K.button(body, lvl == 0 and "Construir" or "Melhorar", "gold", function()
		local ok = act("build", { slot = id })
		if ok and P.cur and P.cur.name == "slot" then
			P.close()
		end
	end, { Size = UDim2.fromOffset(212, 48), AutomaticSize = Enum.AutomaticSize.None, TextSize = 19 }))
	if not okReq then
		K.disable(btn, "Requisitos pendentes")
	elseif not free then
		K.disable(btn, "Construtores ocupados")
	elseif not G.canAfford(s, cost) then
		btn.BackgroundColor3 = K.C.olive3
		btn.Text = "Recursos insuficientes (ver itens)"
		btn.TextColor3 = K.C.paper
		btn.TextSize = 14
		btn.TextWrapped = true
	else
		K.glow(btn)
	end
end

-- ======================================================================
-- Treino
-- ======================================================================
function P.trainPanel(c, s, st, ty: string)
	P.retitle("Treinar " .. Data.TROOP_NAME[ty])
	local q = s.training[ty]
	if q then
		queueBlock(c, s, "train", ty, q)
	end
	if G.lvl(s, Data.TRAIN_BUILDING[ty]) < 1 then
		local bt = Data.TRAIN_BUILDING[ty]
		local bname = Data.BUILDINGS[bt].name
		local box = K.card(c, K.C.olive3)
		K.label(box, "Construa o " .. bname .. " primeiro.", 15)
		-- atalho para o terreno do prédio (ou o nível do QG que libera)
		local slot
		for _, sl in Data.SLOTS do
			if sl.type == bt then
				slot = sl
				break
			end
		end
		if slot and (slot.unlock or 0) > G.castle(s) then
			K.label(box, "🔒 O terreno libera no QG " .. slot.unlock .. ".", 14, { TextColor3 = K.C.khaki })
		elseif slot then
			K.button(box, "🏗️ Construir " .. bname, "gold", function()
				P.open("slot", bname, P.slotPanel, slot.id)
			end)
		end
		return
	end
	st.tier = st.tier or 1
	local cap = G.trainCapS(s, ty)
	st.n = math.clamp(st.n or cap, 1, cap)
	-- cartões dos três níveis: moldura de bronze, prata e ouro; vitrine com a tropa 3D (raios no escolhido)
	local tiers = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 0, 190), CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder }, tiers)
	local most = 1
	for t = 1, 3 do
		most = math.max(most, s.troops[ty .. t] or 0)
	end
	for t = 1, 3 do
		local d = Data.TROOPS[ty][t]
		local unlocked = G.tierUnlocked(s, ty, t)
		local chosen = st.tier == t
		local card = K.new("TextButton", { Name = "Nivel" .. t, LayoutOrder = t, Text = "", AutoButtonColor = unlocked }, tiers)
		local inner = Fx.rarityFrame(card, t - 1, 12, nil, chosen and 4 or 3)
		local edge = card:FindFirstChild("Borda")
		if chosen and edge and edge:IsA("UIStroke") then
			edge.Color = Color3.fromHex("#ffe27a")
			edge.Thickness = 3
			edge.Transparency = 0
		end
		local metal = Color3.fromHex(Fx.METAL_MID[t - 1] or "#f2c14e")
		local stage = K.new("Frame", { Name = "Palco", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 0, 98), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 2 }, inner)
		K.corner(stage, 8)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#cfe0ee"):Lerp(metal, 0.25), Color3.fromHex("#4d5a3a"):Lerp(metal, 0.15)) }, stage)
		if chosen then
			local rays = Fx.rays(stage, { n = 10, color = Color3.fromHex("#fff4c2"), len = 300, width = 40, z = 2, alpha = 0.55, period = 20 })
			rays.Position = UDim2.fromScale(0.5, 0.55)
		end
		local spare = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(70, 70), BackgroundTransparency = 1, Text = SPEC_ICON[ty] or "🪖", TextSize = 50, Font = K.BOLD, ZIndex = 3 }, stage)
		-- foto de estúdio da tropa (arte enviada) sobre pergaminho; sem ela, o modelo 3D gira na janela
		local fotoNome = "carta_" .. ty .. t
		local vpf = if K.Art.has(fotoNome) then nil else unitViewport(stage, ty, t)
		if K.Art.has(fotoNome) then
			K.Art.skin(stage, "ui_carta", 0.6)
			K.Art.image(stage, fotoNome, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, -10, 1, -8), ZIndex = 4, ImageTransparency = unlocked and 0 or 0.5 })
			spare.Visible = false
		end
		if vpf then
			vpf.Position = UDim2.fromOffset(0, 0)
			vpf.Size = UDim2.fromScale(1, 1)
			vpf.BackgroundTransparency = 1
			vpf.ZIndex = 4
			vpf.ImageTransparency = unlocked and 0 or 0.55
			spare.TextTransparency = 0.85
		end
		-- selo do nível (metal da moldura) e cadeado
		local badge = K.new("TextLabel", { Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(36, 26), Text = "T" .. t, Font = K.HEAD, TextSize = 18, TextColor3 = Color3.fromHex("#2a1a08"), ZIndex = 5 }, stage)
		Fx.metal(badge, t - 1, 135)
		K.corner(badge, 8)
		K.new("UIStroke", { Color = Color3.fromHex("#2a1a08"), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, badge)
		if not unlocked then
			local lock = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.fromHex("#05080f"), BackgroundTransparency = 0.25, Text = "🔒", TextSize = 20, Font = K.BOLD, ZIndex = 6 }, stage)
			K.round(lock)
			K.stroke(lock, K.C.gold, 1.5, 0.2)
		end
		K.new("TextLabel", {
			Position = UDim2.fromOffset(8, 106), Size = UDim2.new(1, -16, 0, 20), BackgroundTransparency = 1, RichText = true, Text = "<b>T" .. t .. " · " .. d.name .. "</b>", Font = K.BOLD, TextSize = 15,
			TextColor3 = chosen and Color3.fromHex("#fff1b8") or K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3,
		}, inner)
		-- selo da classe no canto da vitrine
		local cls = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, 5), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Color3.fromHex("#0b2230"), Text = SPEC_ICON[ty] or "🪖", TextSize = 13, Font = K.BOLD, ZIndex = 5 }, stage)
		K.round(cls)
		K.new("UIStroke", { Color = metal, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, cls)
		-- números da tropa em pílulas coloridas
		local pr = K.new("Frame", { Position = UDim2.fromOffset(8, 128), Size = UDim2.new(1, -16, 0, 22), BackgroundTransparency = 1, ZIndex = 3 }, inner)
		K.list(pr, 4, true)
		for i, x in { { "⚔", d.atk, "#b8432a" }, { "🛡", d.def, "#2f6fb0" }, { "❤", d.hp, "#3f8f32" }, { "📦", d.load, "#8a6a2a" } } do
			local pill = K.new("TextLabel", { Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Text = x[1] .. " " .. x[2], Font = K.BOLD, TextSize = 12, TextColor3 = WHITE, LayoutOrder = i, ZIndex = 3,
				TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.5 }, pr)
			K.new("UIGradient", { Rotation = 90, Color = shade3(Color3.fromHex(x[3]), 0.25, 0.35) }, pill)
			pill.BackgroundColor3 = WHITE
			K.corner(pill, 10)
			K.pad(pill, 6, 0)
		end
		if not unlocked then
			K.new("TextLabel", {
				Position = UDim2.new(0, 8, 1, -24), Size = UDim2.new(1, -16, 0, 18), BackgroundTransparency = 1, Text = "🔒 " .. Data.BUILDINGS[Data.TRAIN_BUILDING[ty]].name .. " Nv " .. ({ 1, 5, 10 })[t], Font = K.BOLD, TextSize = 12,
				TextColor3 = Color3.fromHex("#ff8a7a"), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3,
			}, inner)
		else
			-- barra de quantidade no rodapé: quantas você tem deste nível (cheia = o nível com mais tropas)
			local own = s.troops[ty .. t] or 0
			local qb, qf = K.bar(inner, own / most, chosen and Color3.fromHex("#ffcf4a") or Color3.fromHex("#7fd6ff"), 14)
			qb.Position = UDim2.new(0, 8, 1, -22)
			qb.Size = UDim2.new(1, -16, 0, 14)
			qb.ZIndex = 3
			qf.ZIndex = 3
			K.new("TextLabel", {
				Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = (chosen and "✔ " or "") .. U.fmt(own), Font = K.BOLD, TextSize = 11, TextColor3 = WHITE,
				TextStrokeColor3 = Color3.fromHex("#05080f"), TextStrokeTransparency = 0.2, ZIndex = 4,
			}, qb)
		end
		card.Activated:Connect(function()
			if unlocked then
				st.tier = t
				P.refresh()
			end
		end)
	end
	local ctr = Data.COUNTER[ty]
	local adv = K.frame(c, { Name = "Vantagem", Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = WHITE })
	K.corner(adv, 17)
	K.new("UIGradient", { Color = ColorSequence.new(Color3.fromHex("#2c4a2a"), Color3.fromHex("#4a2222")) }, adv)
	K.new("UIStroke", { Color = Color3.fromHex("#d9a843"), Thickness = 1, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, adv)
	K.medal(adv, "⚔️", 28, "#8a2a2a", { Position = UDim2.fromOffset(3, 3) })
	K.label(adv, "Vence " .. Data.TROOP_NAME[ctr] .. " (+30% de dano). Perde para " .. Data.TROOP_NAME[Data.COUNTER[ctr]] .. ".", 13, {
		Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -48, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextColor3 = K.C.khaki, Font = K.BOLD,
	})
	local key = ty .. st.tier
	-- quantidade: botões e um visor dourado; a barra mostra quanto do lote está escolhido
	local qty = K.row(c, 6)
	local function setN(n)
		st.n = math.clamp(n, 1, cap)
		P.refresh()
	end
	K.button(qty, "−10", "ghost", function() setN(st.n - 10) end)
	K.button(qty, "−1", "ghost", function() setN(st.n - 1) end)
	local show = K.label(qty, "<b>" .. st.n .. "</b> / " .. cap, 18, { Size = UDim2.fromOffset(110, 36), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, BackgroundColor3 = Color3.fromHex("#0a1120") })
	K.corner(show, 9)
	K.stroke(show, K.C.gold, 1.5, 0.2)
	K.button(qty, "+1", "ghost", function() setN(st.n + 1) end)
	K.button(qty, "+10", "ghost", function() setN(st.n + 10) end)
	K.button(qty, "Máx", "ghost", function() setN(cap) end)
	K.bar(c, st.n / math.max(1, cap), Color3.fromHex("#ffcf4a"), 10)
	local cost = G.trainCost(key, st.n)
	local body = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.list(body, 10, true)
	local pills = costPills(body, cost, s, false, U.fmtTime(G.trainTime(s, key, st.n)))
	pills.Size = UDim2.new(1, -232, 0, 0)
	local b = K.tag("btn:train", K.button(body, "Treinar " .. st.n, "gold", function()
		act("train", { key = key, n = st.n })
	end, { Size = UDim2.fromOffset(222, 46), AutomaticSize = Enum.AutomaticSize.None, TextSize = 19 }))
	if q then
		K.disable(b, "Aguarde o lote atual")
	elseif G.canAfford(s, cost) then
		K.glow(b)
	end
	-- promoção: tropas de nível menor sobem para o nível escolhido pagando só a diferença
	if st.tier > 1 then
		local sources = {}
		for t = 1, st.tier - 1 do
			if (s.troops[ty .. t] or 0) > 0 then
				table.insert(sources, t)
			end
		end
		local card = K.card(c, Color3.fromHex("#2a3f63"))
		local cb = card:FindFirstChild("Borda")
		if cb and cb:IsA("UIStroke") then
			cb.Transparency = 0.15
		end
		K.label(card, "<b>⬆ Promover para T" .. st.tier .. "</b>  ·  paga só a diferença de custo e de tempo", 15, { TextColor3 = K.C.gold })
		if #sources == 0 then
			K.label(card, "Você não tem tropas de nível menor deste tipo para promover.", 13, { TextColor3 = K.C.dim })
		else
			if not table.find(sources, st.from or 0) then
				st.from = sources[#sources]
			end
			local fromKey = ty .. st.from
			local pick = K.row(card, 6)
			for _, t in sources do
				K.button(pick, "De T" .. t .. " (" .. U.fmt(s.troops[ty .. t]) .. ")", st.from == t and "gold" or "ghost", function()
					st.from = t
					P.refresh()
				end)
			end
			local pcap = math.min(cap, s.troops[fromKey] or 0)
			st.pn = math.clamp(st.pn or pcap, 1, math.max(1, pcap))
			local prow = K.row(card, 6)
			local function setP(n)
				st.pn = math.clamp(n, 1, math.max(1, pcap))
				P.refresh()
			end
			K.button(prow, "−10", "ghost", function() setP(st.pn - 10) end)
			K.label(prow, "<b>" .. st.pn .. "</b> / " .. pcap, 16, { Size = UDim2.fromOffset(90, 36), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Center })
			K.button(prow, "+10", "ghost", function() setP(st.pn + 10) end)
			K.button(prow, "Máx", "ghost", function() setP(pcap) end)
			local toKey = ty .. st.tier
			costPills(card, G.promoteCost(fromKey, toKey, st.pn), s, false)
			K.label(card, "⏱ " .. U.fmtTime(G.promoteTime(s, fromKey, toKey, st.pn)) .. "  (treinar do zero: " .. U.fmtTime(G.trainTime(s, toKey, st.pn)) .. ")", 13, { TextColor3 = K.C.khaki })
			local pb = K.tag("btn:promote", K.button(card, "Promover " .. st.pn .. " para T" .. st.tier, "green", function()
				act("promote", { from = fromKey, to = toKey, n = st.pn })
			end))
			if q then
				K.disable(pb, "Aguarde o lote atual")
			end
		end
	end
end

-- ======================================================================
-- Acelerar
-- ======================================================================
function P.speedPanel(c, s, st, kind: string, i: any)
	local q = G.getQueue(s, kind, i)
	if not q then
		K.label(c, "Concluído!", 18, { TextColor3 = K.C.gold })
		task.delay(0.6, function()
			if P.isOpen("speed") then
				P.close()
			end
		end)
		return
	end
	local left = q["end"] - G.now()
	K.label(c, "<b>" .. q.label .. "</b> · falta " .. U.fmtTime(left), 17)
	K.bar(c, 1 - left / math.max(1, q["end"] - q.start), nil, 12)
	if kind == "build" and left <= G.perks(s).freeSec then
		K.tag("btn:free", K.button(c, "Terminar grátis", "green", function()
			act("freeFinish", { kind = kind, i = i })
		end))
	end
	local gems = G.gemCost(left)
	K.button(c, "Terminar agora · 💎 " .. gems, "gem", function()
		act("speedGems", { kind = kind, i = i })
	end)
	K.h(c, "Acelerações", 17)
	local any = false
	for _, id in { "sp1", "sp5", "sp15", "sp60", "sp480" } do
		local n = s.items[id] or 0
		if n > 0 then
			any = true
			local r = K.row(c, 8)
			K.label(r, Data.ITEMS[id].name .. " × " .. n, 15, { Size = UDim2.fromOffset(240, 36), AutomaticSize = Enum.AutomaticSize.None })
			K.button(r, "Usar", "gold", function()
				act("speedItem", { kind = kind, i = i, item = id, n = 1 })
			end)
		end
	end
	if not any then
		K.label(c, "Você não tem acelerações. Compre na loja de itens com Diamantes.", 14, { TextColor3 = K.C.khaki })
	end
end

-- ======================================================================
-- Exército, hospital e pesquisa
-- ======================================================================
function P.armyPanel(c, s)
	-- faixa do resumo com medalhão
	local sum0 = K.frame(c, { Name = "Resumo", Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = WHITE })
	K.corner(sum0, 20)
	K.new("UIGradient", { Color = ColorSequence.new(Color3.fromHex("#5a4a1a"), Color3.fromHex("#152440")) }, sum0)
	K.new("UIStroke", { Color = Color3.fromHex("#d9a843"), Thickness = 1.2, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sum0)
	K.medal(sum0, "🎖️", 34, "#8a6a2a", { Position = UDim2.fromOffset(3, 3) })
	K.label(sum0, "Poder: <b>" .. U.fmt(G.power(s)) .. "</b> · Marchas: " .. #s.marches .. "/" .. G.maxMarches(s) .. " · Total: <b>" .. U.fmt(G.sumTroops(s.troops)) .. "</b> tropas", 16, {
		Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -54, 1, 0), AutomaticSize = Enum.AutomaticSize.None,
	})
	for _, ty in Data.TROOP_TYPES do
		local card = K.card(c)
		local box = K.frame(card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 108) })
		-- maior nível que você tem (ou o T1) em 3D
		local best = 1
		for t = 3, 1, -1 do
			if (s.troops[ty .. t] or 0) > 0 then
				best = t
				break
			end
		end
		-- vitrine: fundo claro com raios girando atrás da tropa 3D (emoji de reserva por baixo)
		local stage = K.new("Frame", { Name = "Palco", Size = UDim2.fromOffset(144, 108), BackgroundColor3 = WHITE, ClipsDescendants = true }, box)
		K.corner(stage, 10)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#d8e6f0"), Color3.fromHex("#55663f")) }, stage)
		K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, stage)
		local rays = Fx.rays(stage, { n = 10, color = Color3.fromHex("#fff4c2"), len = 300, width = 40, z = 1, alpha = 0.6, period = 22 })
		rays.Position = UDim2.fromScale(0.5, 0.55)
		local spare = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(80, 80), BackgroundTransparency = 1, Text = SPEC_ICON[ty] or "🪖", TextSize = 56, Font = K.BOLD, ZIndex = 2 }, stage)
		-- foto de estúdio da tropa (arte enviada) ou, sem ela, a tropa 3D montada por código
		local foto = K.Art.image(stage, "carta_" .. ty .. best, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, -8, 1, -6), ZIndex = 3 })
		local vpf = if foto then nil else unitViewport(stage, ty, best)
		if foto then
			spare.TextTransparency = 1
		end
		if vpf then
			vpf.Position = UDim2.fromOffset(0, 0)
			vpf.Size = UDim2.fromScale(1, 1)
			vpf.BackgroundTransparency = 1
			vpf.ZIndex = 3
			vpf.ImageTransparency = 0
			spare.TextTransparency = 0.85
		end
		local tb = K.new("TextLabel", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(36, 24), Text = "T" .. best, Font = K.HEAD, TextSize = 17, TextColor3 = Color3.fromHex("#2a1a08"), ZIndex = 4 }, stage)
		Fx.metal(tb, best - 1, 135)
		K.corner(tb, 7)
		local right = K.new("Frame", { Position = UDim2.fromOffset(154, 0), Size = UDim2.new(1, -154, 1, 0), BackgroundTransparency = 1 }, box)
		local sum = 0
		for t = 1, 3 do
			sum += s.troops[ty .. t] or 0
		end
		K.new("TextLabel", { Size = UDim2.new(1, -130, 0, 26), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 20, TextColor3 = K.C.gold, TextXAlignment = Enum.TextXAlignment.Left, RichText = true,
			Text = Data.TROOP_NAME[ty] .. '  <font size="15" color="#d8cfae">' .. U.fmt(sum) .. "</font>" }, right)
		K.tag("btn:train-" .. ty, K.button(right, "Treinar", "gold", function()
			P.open("train", "Treinar", P.trainPanel, ty)
		end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(120, 30), AutomaticSize = Enum.AutomaticSize.None }))
		local tiles = K.new("Frame", { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 72), BackgroundTransparency = 1 }, right)
		K.list(tiles, 8, true)
		local most = 1
		for t = 1, 3 do
			most = math.max(most, s.troops[ty .. t] or 0)
		end
		for t = 1, 3 do
			local u = Data.TROOPS[ty][t]
			local n = s.troops[ty .. t] or 0
			-- ladrilho com moldura de bronze, prata ou ouro (o nível mais alto que você tem brilha)
			local frameT = K.new("Frame", { LayoutOrder = t, Size = UDim2.new(1 / 3, -6, 1, 0), ZIndex = 2 }, tiles)
			local tile = Fx.rarityFrame(frameT, t - 1, 9, nil, 3)
			tile.ZIndex = 2
			if n <= 0 then
				frameT.BackgroundTransparency = 0.45
			end
			if t == best and n > 0 then
				local fe = frameT:FindFirstChild("Borda")
				if fe and fe:IsA("UIStroke") then
					fe.Color = Color3.fromHex("#ffe27a")
					fe.Thickness = 2.5
					fe.Transparency = 0
				end
			end
			-- cartão compacto: nível e nome numa linha, ícone da classe no canto, número grande e barra de quantidade
			local nm = K.new("TextLabel", { Position = UDim2.fromOffset(6, 3), Size = UDim2.new(1, -32, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextScaled = true, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
				Text = "T" .. t .. " · " .. u.name }, tile)
			K.new("UITextSizeConstraint", { MaxTextSize = 12, MinTextSize = 8 }, nm)
			local cls = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 3), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = Color3.fromHex("#0b2230"), Text = SPEC_ICON[ty] or "🪖", TextSize = 11, Font = K.BOLD, ZIndex = 4 }, tile)
			K.round(cls)
			K.new("UIStroke", { Color = Color3.fromHex(Fx.METAL_MID[t - 1] or "#f2c14e"), Thickness = 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, cls)
			K.new("TextLabel", { Position = UDim2.fromOffset(6, 20), Size = UDim2.new(1, -12, 0, 26), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 24, TextColor3 = n > 0 and K.C.paper or K.C.dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
				Text = U.fmt(n) }, tile)
			local qb, qf = K.bar(tile, n / most, t == best and Color3.fromHex("#ffcf4a") or Color3.fromHex("#7fd6ff"), 8)
			qb.Position = UDim2.new(0, 6, 1, -13)
			qb.Size = UDim2.new(1, -12, 0, 8)
			qb.ZIndex = 3
			qf.ZIndex = 3
		end
	end
	local w = G.sumTroops(s.wounded)
	if w > 0 then
		K.button(c, "🏥 " .. w .. " feridos no hospital · curar", "red", function()
			P.open("heal", "Hospital", P.healPanel)
		end)
	end
	if #s.marches > 0 then
		K.h(c, "Marchas", 18)
		for _, m in s.marches do
			local card = K.card(c, K.C.olive3)
			local phase = ({ out = "indo", gather = "coletando", back = "voltando", camp = "acampado" })[m.phase] or m.phase
			local kind = ({ gather = "coleta", move = "deslocamento" })[m.type] or "ataque"
			K.label(card, "<b>" .. Data.heroById(m.hero).name .. (m.hero2 and Data.heroById(m.hero2) and (" + " .. Data.heroById(m.hero2).name) or "") .. "</b> · " .. kind .. " · " .. phase, 15)
			K.label(card, G.fmtTroops(m.troops), 13, { TextColor3 = K.C.khaki })
			if m.phase ~= "back" then
				local br = K.row(card, 8)
				K.button(br, "Chamar de volta", "ghost", function()
					act("recall", { id = m.id })
				end)
				if (m.phase == "out" or m.phase == "camp") and P.hooks.pickDest then
					K.button(br, "🎯 Mudar destino", "gold", function()
						P.close()
						P.hooks.pickDest(m.id)
					end)
				end
			end
		end
	end
end

function P.healPanel(c, s)
	K.label(c, string.format("Capacidade do hospital: %s · Feridos: %d", U.fmt(G.hospitalCapS(s)), G.sumTroops(s.wounded)), 15)
	if s.healQ then
		queueBlock(c, s, "heal", 0, s.healQ)
	end
	if G.sumTroops(s.wounded) > 0 then
		K.label(c, G.fmtTroops(s.wounded), 14, { TextColor3 = K.C.khaki })
		K.costs(c, G.healCost(s.wounded), s)
		K.button(c, "Curar todos", "gold", function()
			act("heal")
		end)
	else
		K.label(c, "Nenhuma tropa ferida.", 15)
	end
end

local RESEARCH_ICON = { agri = "🚜", metal = "⚙️", refine = "🛢️", economy = "🏦", build = "🏗️", drill = "🎖️", ballistics = "🎯", armor = "🛡️", logistics = "🚂", gathering = "⛏️", medicine = "💉", radio = "📡" }
local RESEARCH_HEX = { "#4f9e3a", "#56708f", "#8a5a2b", "#b8862a", "#2f78c4", "#8a2a3a", "#b8432a", "#3f6b72", "#6b5a2a", "#7a6a4a", "#b8433b", "#6a4bb0" }
function P.researchPanel(c, s)
	local lab = G.lvl(s, "lab")
	-- faixa do Centro: medalhão e a regra do nível
	local top = K.frame(c, { Name = "Centro", Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = WHITE })
	K.corner(top, 20)
	K.new("UIGradient", { Color = ColorSequence.new(Color3.fromHex("#4a3a7a"), Color3.fromHex("#152440")) }, top)
	K.new("UIStroke", { Color = Color3.fromHex("#d9a843"), Thickness = 1.2, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, top)
	K.medal(top, "🔬", 34, "#6a4bb0", { Position = UDim2.fromOffset(3, 3) })
	K.label(top, "Centro de Pesquisa Nv " .. lab .. " · cada nível de pesquisa exige o mesmo nível do Centro.", 14, {
		Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -54, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextColor3 = K.C.khaki, Font = K.BOLD,
	})
	if s.researchQ then
		queueBlock(c, s, "research", 0, s.researchQ)
	end
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 0, 156), CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	local tagged = false
	for i, r in Data.RESEARCH do
		local lv = G.rlv(s, r.id)
		local maxed = lv >= Data.RESEARCH_MAX
		local running = s.researchQ and s.researchQ.id == r.id
		local col = Color3.fromHex(RESEARCH_HEX[(i - 1) % #RESEARCH_HEX + 1])
		-- cartão azul com um toque da cor da pesquisa (verde quando completa), fio dourado e medalhão
		local card = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = WHITE, ClipsDescendants = true }, grid)
		K.corner(card, 12)
		local base = maxed and Color3.fromHex("#2f5a2a") or Color3.fromHex("#22385e"):Lerp(col, 0.18)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(base:Lerp(WHITE, 0.12), base:Lerp(BLACK, 0.45)) }, card)
		local edge = K.new("UIStroke", { Color = running and Color3.fromHex("#ffd76a") or (maxed and Color3.fromHex("#9cf07a") or Color3.fromHex("#d9a843")), Thickness = running and 2.5 or 1.2, Transparency = running and 0 or 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		if running then
			Fx.loop(edge, 0.8, { Transparency = 0.6 }, true, Enum.EasingStyle.Sine)
		end
		-- marca d'água do ícone no canto
		K.new("TextLabel", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 14, 1, 10), Size = UDim2.fromOffset(90, 90), BackgroundTransparency = 1, Text = RESEARCH_ICON[r.id] or "🔬", TextSize = 76, TextTransparency = 0.9, ZIndex = 1 }, card)
		K.medal(card, RESEARCH_ICON[r.id] or "🔬", 46, RESEARCH_HEX[(i - 1) % #RESEARCH_HEX + 1], { Position = UDim2.fromOffset(8, 8), ZIndex = 2 })
		K.new("TextLabel", { Position = UDim2.fromOffset(62, 7), Size = UDim2.new(1, -68, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = Color3.fromHex("#fff6dc"), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = r.name, ZIndex = 2,
			TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.5 }, card)
		K.new("TextLabel", { Position = UDim2.fromOffset(62, 27), Size = UDim2.new(1, -68, 0, 30), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Text = r.desc .. " por nível", ZIndex = 2 }, card)
		-- barra de nível em gomos (um por nível)
		local seg = K.new("Frame", { Position = UDim2.fromOffset(8, 62), Size = UDim2.new(1, -16, 0, 10), BackgroundTransparency = 1, ZIndex = 2 }, card)
		K.list(seg, 2, true)
		for k = 1, Data.RESEARCH_MAX do
			local on = k <= lv
			local g = K.new("Frame", { Size = UDim2.new(1 / Data.RESEARCH_MAX, -2, 1, 0), BackgroundColor3 = on and WHITE or Color3.fromHex("#0a1120"), LayoutOrder = k, ZIndex = 2 }, seg)
			K.corner(g, 3)
			if on then
				K.new("UIGradient", { Rotation = 90, Color = shade3(maxed and Color3.fromHex("#5cb847") or Color3.fromHex("#f2c14e"), 0.45, 0.3) }, g)
			else
				K.new("UIStroke", { Color = Color3.fromHex("#c8922e"), Thickness = 1, Transparency = 0.7, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, g)
			end
		end
		K.new("TextLabel", { Position = UDim2.fromOffset(8, 74), Size = UDim2.new(1, -16, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.dim, TextXAlignment = Enum.TextXAlignment.Left, Text = "Nv " .. lv .. " / " .. Data.RESEARCH_MAX, ZIndex = 2 }, card)
		if maxed then
			local done = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(150, 32), Font = K.HEAD, TextSize = 18, TextColor3 = WHITE, Text = "✔ Completa", ZIndex = 2,
				TextStrokeColor3 = Color3.fromHex("#0d2a08"), TextStrokeTransparency = 0.3 }, card)
			done.BackgroundColor3 = WHITE
			K.new("UIGradient", { Rotation = 90, Color = shade3(Color3.fromHex("#4fb83a"), 0.35, 0.4) }, done)
			K.corner(done, 16)
			K.new("UIStroke", { Color = Color3.fromHex("#1f4f16"), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, done)
		else
			local nxt = lv + 1
			local cost = Data.researchCost(r, nxt)
			local costRow = costPills(card, cost, s, false, nil, true)
			costRow.Position = UDim2.fromOffset(8, 90)
			costRow.Size = UDim2.new(1, -16, 0, 20)
			costRow.AutomaticSize = Enum.AutomaticSize.None
			costRow.ZIndex = 2
			local b = K.button(card, (running and "⏳ " or "Pesquisar · ") .. U.fmtTime(Data.researchTime(r, nxt) / G.researchSpeed(s)), running and "ghost" or "gold", function()
				act("research", { id = r.id })
			end, { Position = UDim2.new(0, 8, 1, -38), Size = UDim2.new(1, -16, 0, 30), AutomaticSize = Enum.AutomaticSize.None, TextSize = 14, ZIndex = 2 })
			if s.researchQ then
				K.disable(b, running and "Em andamento" or "Pesquisa em andamento")
			elseif lab < nxt then
				K.disable(b, "Centro de Pesquisa Nv " .. nxt)
			elseif not tagged then
				tagged = true
				K.tag("btn:research", b)
			end
		end
	end
end

-- ======================================================================
-- Comandantes
-- ======================================================================
function P.heroesPanel(c, s, st)
	st = st or {}
	local top = K.row(c, 8)
	K.tag("btn:recruit-open", K.button(top, "Recrutar", "gold", function()
		P.open("recruit", "Recrutar comandantes", P.recruitPanel)
	end))
	K.label(top, "Você tem " .. #s.heroes .. " de " .. #Data.HEROES, 14, { Size = UDim2.fromOffset(160, 36), AutomaticSize = Enum.AutomaticSize.None, TextColor3 = K.C.khaki })
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	-- colunas que enchem a largura (cartão com pelo menos 128 de largura; conteúdo centralizado)
	local gw = (c :: any).AbsoluteSize and (c :: any).AbsoluteSize.X or 0
	local cols = gw > 200 and math.max(3, math.floor((gw - 28 + 8) / 136)) or 5
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / cols, -8 * (cols - 1) / cols - 1, 0, 186), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	local list = table.clone(Data.HEROES)
	table.sort(list, function(a, b)
		local ha, hb = G.heroData(s, a.id), G.heroData(s, b.id)
		if (ha ~= nil) ~= (hb ~= nil) then
			return ha ~= nil
		end
		if a.rarity ~= b.rarity then
			return a.rarity > b.rarity
		end
		return a.name < b.name
	end)
	-- cartões entram em cascata só quando a janela abre (não a cada atualização)
	local enter = not st.entered
	st.entered = true
	local step = math.min(0.035, 0.7 / math.max(1, #list))
	for i, h in list do
		local hd = G.heroData(s, h.id)
		local rarCol = K.hex(Data.RARITY[h.rarity].color)
		local b = K.new("TextButton", { LayoutOrder = i, BackgroundColor3 = K.C.olive2, Text = "", AutoButtonColor = false }, grid)
		-- moldura de metal pela raridade: bronze, prata, ouro e lendário (com aura e brilho)
		Fx.rarityFrame(b, h.rarity, 12, rarCol)
		-- halo na cor da raridade atrás do retrato
		local halo = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(112, 112), BackgroundColor3 = rarCol, BackgroundTransparency = hd and 0.72 or 0.86, ZIndex = 2 }, b)
		K.round(halo)
		-- retrato num aro fino do mesmo metal
		local ring = K.new("Frame", { Position = UDim2.new(0.5, -48, 0, 8), Size = UDim2.fromOffset(96, 96), ZIndex = 2 }, b)
		Fx.metal(ring, h.rarity, 135)
		K.corner(ring, 12)
		local pic = K.new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(90, 90), BackgroundTransparency = 1, ZIndex = 2 }, ring)
		Portrait.make(pic, h.id)
		if not hd then
			local lock = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#03060c"), BackgroundTransparency = 0.45, ZIndex = 9 }, pic)
			K.corner(lock, 11)
			K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, Text = "🔒", TextSize = 16, ZIndex = 10 }, lock)
		end
		-- pedra da raridade no canto
		local gem = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(15, 15), Rotation = 45, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4 }, b)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rarCol:Lerp(Color3.new(1, 1, 1), 0.45), rarCol:Lerp(Color3.new(0, 0, 0), 0.35)) }, gem)
		K.new("UIStroke", { Color = Color3.fromHex("#fff4d6"), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, gem)
		-- selo do tipo de tropa no canto do retrato
		local spec = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 44, 0, 94), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Color3.fromHex("#0b1426"), Text = SPEC_ICON[h.spec] or "⭐", TextSize = 13, Font = K.BOLD, ZIndex = 6 }, b)
		K.round(spec)
		K.new("UIStroke", { Color = Color3.fromHex(Fx.METAL_MID[math.clamp(h.rarity, 0, 3)]), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, spec)
		-- faixa escura com filete dourado atrás do nome
		local plate = K.new("Frame", { Position = UDim2.fromOffset(5, 121), Size = UDim2.new(1, -10, 0, 32), BackgroundColor3 = Color3.fromHex("#050a14"), BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = 2 }, b)
		K.new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromHex(Fx.METAL_MID[math.clamp(h.rarity, 0, 3)]), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 2 }, plate)
		-- estrelas sobre a base do retrato
		if hd then
			Fx.stars(b, hd.stars, 5, 16, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 113), ZIndex = 5 })
		end
		K.new("TextLabel", { Position = UDim2.fromOffset(6, 121), Size = UDim2.new(1, -12, 0, 32), BackgroundTransparency = 1, Text = h.name, TextWrapped = true, Font = K.BOLD, TextSize = 13, TextColor3 = hd and K.C.paper or K.C.dim, TextStrokeColor3 = Color3.fromHex("#05080f"), TextStrokeTransparency = 0.4, ZIndex = 3 }, b)
		if hd then
			-- nível num selo dourado + barra de XP até o próximo nível
			local lvl = K.new("TextLabel", { Position = UDim2.fromOffset(9, 155), Size = UDim2.fromOffset(40, 19), BackgroundColor3 = Color3.new(1, 1, 1), Text = "Nv " .. hd.lvl, Font = K.HEAD, TextSize = 14, TextColor3 = Color3.fromHex("#3a2406"), ZIndex = 4 }, b)
			K.gold(lvl, 90)
			K.corner(lvl, 6)
			K.new("UIStroke", { Color = Color3.fromHex("#4a2c08"), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, lvl)
			local need = Data.heroXpNeed(hd.lvl)
			local bg = K.bar(b, (hd.xp or 0) / math.max(1, need), Color3.fromHex("#7fd6ff"), 10)
			bg.Position = UDim2.fromOffset(53, 160)
			bg.Size = UDim2.new(1, -62, 0, 10)
			bg.ZIndex = 4
		else
			local sub = h.vipOnly and "Exclusivo VIP" or "Não recrutado"
			if h.exclusive and G.exclFrag then
				sub = "Exclusivo · 🧩 " .. G.exclFrag(s, h.id) .. "/" .. ((G.Premium and G.Premium.FRAG_NEED) or 50)
			end
			K.new("TextLabel", { Position = UDim2.fromOffset(6, 153), Size = UDim2.new(1, -12, 0, 22), BackgroundTransparency = 1, Text = sub, Font = K.BODY, TextSize = 12, TextColor3 = h.vipOnly and K.C.gold or K.C.dim, ZIndex = 3 }, b)
		end
		if h.rarity >= 3 then
			Fx.sweep(b, 8, 2.4 + (i % 4) * 0.4)
		end
		if enter then
			Fx.cascade(b, i, step, 0.6)
		end
		K.squish(b)
		b.Activated:Connect(function()
			if K.onPress then
				K.onPress(b)
			end
			-- exclusivo que você ainda não tem: vai direto para a vitrine dele na Loja
			if h.exclusive and not hd and P.hooks.openShop then
				P.hooks.openShop("excl", h.id)
				return
			end
			P.open("hero", h.name, P.heroPanel, h.id)
		end)
	end
end

-- ---------- tela do comandante: vitrine com raios, ficha, habilidade e pergaminho ----------
local HERO_STATS = {
	{ key = "atk", name = "Ataque", icon = "⚔️", color = "#ff7a4d" },
	{ key = "def", name = "Defesa", icon = "🛡️", color = "#5fb2ff" },
	{ key = "hp", name = "Vida", icon = "❤️", color = "#6fdc5a" },
}
-- cor do fundo da vitrine: nação jogável do comandante, senão a cor da era
local function heroTint(h): Color3
	local nid = Flag.fromCountry(h.from)
	local n = nid and Data.NATION_BY_ID[nid]
	local era = Color3.fromHex(Data.ERA_COLOR[h.era] or "#3d5a80")
	return n and Color3.fromHex(n.c1):Lerp(era, 0.35) or era
end
-- barra de atributo: ícone, nome, trilho com enchimento brilhante e valor
local function heroStatBar(parent: Instance, y: number, stat, v: number)
	local col = Color3.fromHex(stat.color)
	local row = K.new("Frame", { Name = "Atributo", Position = UDim2.fromOffset(8, y), Size = UDim2.new(1, -16, 0, 18), BackgroundTransparency = 1 }, parent)
	K.new("TextLabel", { Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Text = stat.icon, TextSize = 13, Font = K.BOLD }, row)
	K.new("TextLabel", {
		Position = UDim2.fromOffset(21, 0), Size = UDim2.fromOffset(64, 18), BackgroundTransparency = 1, Text = stat.name, Font = K.BOLD, TextSize = 13,
		TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	local track = K.new("Frame", { Position = UDim2.fromOffset(88, 4), Size = UDim2.new(1, -140, 0, 10), BackgroundColor3 = Color3.fromHex("#070d19") }, row)
	K.corner(track, 5)
	K.stroke(track, K.C.brass, 1, 0.45)
	-- raiz quadrada: valores pequenos continuam visíveis (é só a barra; o número ao lado é o valor real)
	local fill = K.new("Frame", { Size = UDim2.new(math.clamp(math.sqrt(math.max(v, 0) / 1.2), 0.05, 1), 0, 1, 0), BackgroundColor3 = WHITE }, track)
	K.corner(fill, 5)
	K.new("UIGradient", { Rotation = 90, Color = shade3(col, 0.5, 0.35) }, fill)
	K.new("Frame", { Position = UDim2.new(0, 3, 0, 2), Size = UDim2.new(1, -6, 0, 2), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, BorderSizePixel = 0 }, fill)
	K.new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, -1), Size = UDim2.fromOffset(48, 20), BackgroundTransparency = 1,
		Text = string.format("+%d%%", math.floor(v * 100 + 0.5)), Font = K.HEAD, TextSize = 16, TextColor3 = col:Lerp(WHITE, 0.4),
		TextXAlignment = Enum.TextXAlignment.Right, TextStrokeColor3 = Color3.fromHex("#05080f"), TextStrokeTransparency = 0.35,
	}, row)
end
-- valor do atributo para a tela (só lê as contas do jogo: G.heroB / G.heroBonus; sem recrutar, o bônus base)
local function heroStatValue(h, hd, key: string): number
	local spec = h.spec
	local typed = spec == "inf" or spec == "art" or spec == "tnk"
	if not hd then
		return (typed and (h.bonus[key .. "_" .. spec] or 0) or 0) + (h.bonus[key .. "_all"] or 0)
	end
	if typed then
		return G.heroB(hd, key, spec)
	end
	-- comandante de todas as tropas: tira a parte só da infantaria
	return G.heroB(hd, key, "inf") - G.heroBonus(hd, key .. "_inf")
end
-- número da habilidade no jeito do português (1,8)
local function multText(m: number): string
	return (string.gsub(string.format("%g", m), "%.", ","))
end
local function round2(x: number): number
	return math.floor(x * 100 + 0.5) / 100
end

-- ordem dos comandantes nas listas: recrutados primeiro, depois raridade e nome
local function heroOrder(s): { any }
	local list = table.clone(Data.HEROES)
	table.sort(list, function(a, b)
		local ha, hb = G.heroData(s, a.id), G.heroData(s, b.id)
		if (ha ~= nil) ~= (hb ~= nil) then
			return ha ~= nil
		end
		if a.rarity ~= b.rarity then
			return a.rarity > b.rarity
		end
		return a.name < b.name
	end)
	return list
end

-- coluna da esquerda: todos os comandantes com a borda na cor da raridade; toque troca a ficha
local HERO_ROW = 56
local HERO_LIST_W = 122
local function heroSideList(parent: Instance, s, st, id: string, H: number)
	local sc = K.new("ScrollingFrame", {
		Name = "ListaLideres", Size = UDim2.new(0, HERO_LIST_W, 0, H), BackgroundColor3 = Color3.fromHex("#071822"), BackgroundTransparency = 0.35, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = K.C.gold, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3,
	}, parent)
	K.corner(sc, 10)
	K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 1, Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sc)
	K.pad(sc, 4, 4)
	K.list(sc, 4)
	local sel = 1
	for i, h in heroOrder(s) do
		local hd = G.heroData(s, h.id)
		local me = h.id == id
		if me then
			sel = i
		end
		local rarCol = K.hex(Data.RARITY[h.rarity].color)
		local b = K.new("TextButton", { Name = "Lider", LayoutOrder = i, Size = UDim2.new(1, 0, 0, HERO_ROW - 4), BackgroundColor3 = me and Color3.fromHex("#2a5a74") or Color3.fromHex("#10303f"), Text = "", AutoButtonColor = not me, ZIndex = 3 }, sc)
		K.corner(b, 8)
		K.new("UIStroke", { Color = me and Color3.fromHex("#ffe27a") or rarCol, Thickness = me and 2.5 or 1.5, Transparency = me and 0 or 0.15, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		local pic = K.new("Frame", { Position = UDim2.fromOffset(3, 4), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, ZIndex = 3 }, b)
		Portrait.make(pic, h.id)
		if not hd then
			local lock = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#03060c"), BackgroundTransparency = 0.5, Text = "🔒", TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 9 }, pic)
			K.corner(lock, 6)
		end
		local nameL = K.new("TextLabel", {
			Position = UDim2.fromOffset(51, 2), Size = UDim2.new(1, -53, 1, -4), BackgroundTransparency = 1, Text = h.name, Font = K.BOLD, TextSize = 10, TextWrapped = true, TextScaled = true,
			TextColor3 = hd and K.C.paper or K.C.dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
		}, b)
		-- nome inteiro: diminui a letra em vez de quebrar no meio da palavra
		K.new("UITextSizeConstraint", { MaxTextSize = 10, MinTextSize = 6 }, nameL)
		if not me then
			K.squish(b)
			b.Activated:Connect(function()
				if K.onPress then
					K.onPress(b)
				end
				P.open("hero", h.name, P.heroPanel, h.id)
			end)
		end
	end
	-- mantém o comandante escolhido à vista (e a rolagem do jogador entre os redesenhos)
	local y = st.listY or math.max(0, (sel - 0.5) * HERO_ROW - H / 2)
	sc.CanvasPosition = Vector2.new(0, y)
	task.defer(function()
		if sc.Parent then
			sc.CanvasPosition = Vector2.new(0, y)
		end
	end)
	pcall(function()
		sc:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			st.listY = sc.CanvasPosition.Y
		end)
	end)
	return sc
end

-- vitrine do centro: fundo escuro com brilho da raridade, retrato 2D grande de pé sobre um pedestal, estrelas e fita
local function heroStage(parent: Instance, h, hd, id: string, x: number, w: number, H: number)
	local rarCol = K.hex(Data.RARITY[h.rarity].color)
	local stage = K.new("Frame", { Name = "Vitrine", Position = UDim2.fromOffset(x, 0), Size = UDim2.new(0, w, 0, H), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 2 }, parent)
	K.corner(stage, 12)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, heroTint(h):Lerp(Color3.fromHex("#0b2230"), 0.55)), ColorSequenceKeypoint.new(0.6, Color3.fromHex("#0d2837")), ColorSequenceKeypoint.new(1, Color3.fromHex("#050f16")),
	}) }, stage)
	K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 1.5, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, stage)
	-- luz da raridade atrás do retrato (fraca, para o retrato ser o destaque)
	local rays = Fx.rays(stage, { n = 10, color = rarCol:Lerp(WHITE, 0.4), len = 360, width = 40, z = 2, alpha = 0.8, period = 30 })
	rays.Position = UDim2.fromScale(0.5, 0.42)
	local glow = Fx.glow(stage, 190, rarCol:Lerp(WHITE, 0.25), 2, 0.55)
	glow.Position = UDim2.fromScale(0.5, 0.42)
	if h.rarity >= 2 then
		local sp = Fx.sparkles(stage, h.rarity >= 3 and 8 or 5, 82, Color3.fromHex("#fff4c2"), 3)
		sp.Position = UDim2.fromScale(0.5, 0.4)
	end
	-- pedestal: sombra, corpo de pedra, base e tampo com aro dourado
	local pw = math.min(w - 30, 156)
	local yTop = H - 62
	local shadow = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, yTop + 34), Size = UDim2.fromOffset(pw + 30, 24), BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 3 }, stage)
	K.round(shadow)
	local foot = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, yTop + 24), Size = UDim2.fromOffset(pw, 22), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, stage)
	K.round(foot)
	K.new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#2a3a44")), ColorSequenceKeypoint.new(0.5, Color3.fromHex("#5e7480")), ColorSequenceKeypoint.new(1, Color3.fromHex("#22313a")) }) }, foot)
	local body = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, yTop), Size = UDim2.fromOffset(pw, 24), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, stage)
	K.new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#2a3a44")), ColorSequenceKeypoint.new(0.5, Color3.fromHex("#5e7480")), ColorSequenceKeypoint.new(1, Color3.fromHex("#22313a")) }) }, body)
	local rim = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, yTop), Size = UDim2.fromOffset(pw, 30), BorderSizePixel = 0, ZIndex = 4 }, stage)
	K.gold(rim, 90)
	K.round(rim)
	local cap = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.new(1, -12, 1, -9), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 4 }, rim)
	K.round(cap)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#8fa4ae"), Color3.fromHex("#3c4f5a")) }, cap)
	-- retrato 2D: corpo inteiro pintado (heroi_<id>) de pé no pedestal; sem ele, o busto (ou o desenho) numa moldura
	local skin = Data.equippedSkins[id]
	local skinned = skin ~= nil and skin ~= "" and not h.look.suit
	local full = not skinned and K.Art.id("heroi_" .. id) or nil
	if full then
		local fig = K.new("ImageLabel", {
			Name = "Retrato2D", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, yTop + 8), Size = UDim2.fromOffset(math.min(w - 8, yTop + 4), yTop + 4),
			BackgroundTransparency = 1, Image = full, ScaleType = Enum.ScaleType.Fit, ImageTransparency = hd and 0 or 0.35, ZIndex = 5,
		}, stage)
		if not hd then
			fig.ImageColor3 = Color3.fromHex("#8a8f99")
		end
	else
		local bw = math.min(w - 40, yTop - 14)
		local frame = K.new("Frame", { Name = "Moldura", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, yTop - 6), Size = UDim2.fromOffset(bw, bw), ZIndex = 5 }, stage)
		local hole = Fx.rarityFrame(frame, h.rarity, 14, rarCol, 4)
		local pic = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, hole)
		Portrait.make(pic, id, skin)
	end
	-- estrelas na frente do pedestal (ou cadeado) e a fita da raridade embaixo
	if hd then
		Fx.stars(stage, hd.stars, 5, 18, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, yTop + 15), ZIndex = 6 })
	else
		local lock = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, yTop + 14), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromHex("#05080f"), BackgroundTransparency = 0.25, Text = "🔒", Font = K.BOLD, TextSize = 15, ZIndex = 6 }, stage)
		K.round(lock)
		K.stroke(lock, K.C.gold, 1.5, 0.2)
	end
	K.ribbon(stage, Data.RARITY[h.rarity].name, { Position = UDim2.new(0.5, 0, 1, -13), Size = UDim2.fromOffset(0, 22), TextSize = 15, ZIndex = 7 }, Data.RARITY[h.rarity].color, "#071822")
	return stage
end

-- cabeçalho no estilo Rise of Kingdoms: lista à esquerda, retrato no pedestal ao centro, ficha e botões à direita
local HERO_HEAD_H = 250
local function heroHeader(c: Instance, s, st, h, hd, id: string, onSec: (string) -> ())
	local H = HERO_HEAD_H
	local top = K.frame(c, { Name = "Cabecalho", Size = UDim2.new(1, 0, 0, H), BackgroundTransparency = 1 })
	heroSideList(top, s, st, id, H)
	local SX, SW = HERO_LIST_W + 6, 190
	heroStage(top, h, hd, id, SX, SW, H)
	local info = K.new("Frame", { Name = "Ficha", Position = UDim2.fromOffset(SX + SW + 8, 0), Size = UDim2.new(1, -(SX + SW + 8), 0, H), BackgroundColor3 = Color3.fromHex("#071822"), BackgroundTransparency = 0.35, ZIndex = 2 }, top)
	K.corner(info, 12)
	K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 1, Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, info)
	local pad = 8
	local nm = K.new("TextLabel", {
		Name = "Nome", Position = UDim2.fromOffset(pad, 4), Size = UDim2.new(1, -pad * 2, 0, 28), BackgroundTransparency = 1, Text = h.name, Font = K.HEAD,
		TextScaled = true, TextColor3 = Color3.fromHex("#fff6dc"), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, info)
	K.new("UITextSizeConstraint", { MaxTextSize = 26, MinTextSize = 14 }, nm)
	K.new("UIStroke", { Color = Color3.fromHex("#1a0f04"), Thickness = 1.5, Transparency = 0.2 }, nm)
	local rule = K.new("Frame", { Position = UDim2.fromOffset(pad, 33), Size = UDim2.new(1, -pad * 2, 0, 2), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, info)
	K.new("UIGradient", { Color = K.GOLD, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 1) }) }, rule)
	-- selos: bandeira e país/anos, função
	local chips = K.new("Frame", { Name = "Selos", Position = UDim2.fromOffset(pad, 39), Size = UDim2.new(1, -pad * 2, 0, 22), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3 }, info)
	K.list(chips, 5, true)
	heroChip(chips, 1, h.from, Color3.fromHex("#1f4a62"), Flag.fromCountry(h.from), "🌍")
	heroChip(chips, 2, h.role, Color3.fromHex("#3a2f55"), nil, SPEC_ICON[h.spec] or "⭐")
	-- nível, liderança e XP (ou "não recrutado")
	if hd then
		local badge = K.new("Frame", { Position = UDim2.fromOffset(pad, 66), Size = UDim2.fromOffset(36, 36), ZIndex = 3 }, info)
		K.gold(badge, 135)
		K.round(badge)
		K.new("UIStroke", { Color = Color3.fromHex("#4a2c08"), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, badge)
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = tostring(hd.lvl), Font = K.HEAD, TextSize = 19, TextColor3 = Color3.fromHex("#3a2406"), ZIndex = 3 }, badge)
		K.new("TextLabel", {
			Position = UDim2.fromOffset(pad + 44, 64), Size = UDim2.new(1, -pad * 2 - 44, 0, 20), BackgroundTransparency = 1, Text = string.format("Nível %d / %d", hd.lvl, G.heroMaxLvl(s)),
			Font = K.HEAD, TextSize = 17, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		}, info)
		K.new("TextLabel", {
			Position = UDim2.fromOffset(pad + 44, 84), Size = UDim2.new(1, -pad * 2 - 44, 0, 18), BackgroundTransparency = 1, Text = string.format("🎖️ Liderança %s", U.fmt(G.leadership(s, hd))),
			Font = K.BOLD, TextSize = 13, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		}, info)
		local need = Data.heroXpNeed(hd.lvl)
		local xb = K.new("Frame", { Position = UDim2.fromOffset(pad, 106), Size = UDim2.new(1, -pad * 2, 0, 13), BackgroundColor3 = Color3.fromHex("#050f16"), ZIndex = 3 }, info)
		K.corner(xb, 7)
		K.stroke(xb, K.C.brass, 1, 0.4)
		local xf = K.new("Frame", { Size = UDim2.new(math.clamp(hd.xp / math.max(1, need), 0, 1), 0, 1, 0), BackgroundColor3 = WHITE, ZIndex = 3 }, xb)
		K.corner(xf, 7)
		K.new("UIGradient", { Rotation = 90, Color = shade3(Color3.fromHex("#3fb6f0"), 0.55, 0.3) }, xf)
		K.new("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "XP " .. U.fmt(hd.xp) .. " / " .. U.fmt(need), Font = K.BOLD, TextSize = 10,
			TextColor3 = WHITE, TextStrokeColor3 = Color3.fromHex("#05080f"), TextStrokeTransparency = 0.2, ZIndex = 4,
		}, xb)
	else
		K.new("TextLabel", {
			Position = UDim2.fromOffset(pad, 64), Size = UDim2.new(1, -pad * 2, 0, 22), BackgroundTransparency = 1, Text = "Não recrutado", Font = K.HEAD, TextSize = 18,
			TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		}, info)
		K.new("TextLabel", {
			Position = UDim2.fromOffset(pad, 88), Size = UDim2.new(1, -pad * 2, 0, 30), BackgroundTransparency = 1, Text = (h.exclusive and G.exclFrag) and ("Exclusivo · 🧩 " .. G.exclFrag(s, id) .. "/50 fragmentos") or (h.vipOnly and "Exclusivo VIP" or "Recrute no Gabinete de Guerra."),
			Font = K.BODY, TextSize = 13, TextWrapped = true, TextColor3 = h.vipOnly and K.C.gold or K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3,
		}, info)
	end
	-- atributos (barras)
	for i, stat in HERO_STATS do
		heroStatBar(info, 104 + i * 20, stat, heroStatValue(h, hd, stat.key))
	end
	-- habilidade: ícone e nome numa linha
	local skRow = K.new("Frame", { Name = "HabilidadeLinha", Position = UDim2.fromOffset(pad, 186), Size = UDim2.new(1, -pad * 2, 0, 22), BackgroundTransparency = 1, ZIndex = 3 }, info)
	K.medal(skRow, "⚡", 22, "#b8322a", { Position = UDim2.fromOffset(0, 0), ZIndex = 3 })
	local skn = K.new("TextLabel", {
		Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -28, 1, 0), BackgroundTransparency = 1, RichText = true, Font = K.BOLD, TextScaled = true,
		Text = h.skill.name .. '  <font color="#ffd76a">×' .. multText(hd and G.skillMult and round2(G.skillMult(hd)) or h.skill.mult) .. "</font>" .. ((hd and G.skillLevel) and ('  <font color="#9fd0ff">Nv ' .. G.skillLevel(hd) .. "</font>") or "") .. ((hd and hd.awake) and " 🌟" or ""),
		TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, skRow)
	K.new("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 9 }, skn)
	-- botões grandes: Talentos (ouro) e Habilidades (azul metálico)
	local bw = UDim2.new(0.5, -pad - 3, 0, 34)
	local tb = K.button(info, "📜 Talentos", "gold", function()
		onSec("tal")
	end, { Name = "Talentos", Position = UDim2.new(0, pad, 1, -40), Size = bw, AutomaticSize = Enum.AutomaticSize.None, TextSize = 15, ZIndex = 3 })
	K.tag("btn:hero-talents", tb)
	if not hd then
		K.disable(tb)
	elseif G.talentPoints(hd) > 0 then
		K.glow(tb)
	end
	local hb = K.button(info, "⚡ Habilidades", "blue", function()
		onSec("hab")
	end, { Name = "Habilidades", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -pad, 1, -40), Size = bw, AutomaticSize = Enum.AutomaticSize.None, TextSize = 15, ZIndex = 3 })
	K.tag("btn:hero-skills", hb)
	return top
end

-- cartão da habilidade em pergaminho dourado (aberto pelo botão "Habilidades"): nível 1 a 5 com insígnias,
-- próximo multiplicador, botão "Melhorar habilidade" e o Despertar (requisitos e brilho quando desperto)
local function heroSkillCard(c: Instance, s, h, hd, id: string)
	local info = hd and G.skillInfo and G.skillInfo(s, hd) or nil
	local awake = info ~= nil and info.awake == true
	local sk = K.frame(c, { Name = "Habilidade", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE })
	K.corner(sk, 10)
	K.new("UIGradient", { Rotation = 90, Color = awake and ColorSequence.new(Color3.fromHex("#fff4cf"), Color3.fromHex("#f0c86a")) or ColorSequence.new(Color3.fromHex("#fbf1d6"), Color3.fromHex("#e3cf9c")) }, sk)
	K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sk)
	if awake then
		K.glow(sk)
		Fx.sweep(sk, 6, 3.2)
	end
	K.pad(sk, 10, 8)
	K.list(sk, 5)
	local skTop = K.new("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, LayoutOrder = 1 }, sk)
	K.medal(skTop, awake and "🌟" or "⚡", 42, awake and "#c88a12" or "#b8322a", { Position = UDim2.fromOffset(0, 0) })
	K.new("TextLabel", {
		Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -50, 0, 14), BackgroundTransparency = 1, Text = awake and "HABILIDADE · DESPERTA" or "HABILIDADE", Font = K.BOLD, TextSize = 11,
		TextColor3 = Color3.fromHex(awake and "#8a5a06" or "#9a2a1f"), TextXAlignment = Enum.TextXAlignment.Left,
	}, skTop)
	K.new("TextLabel", {
		Position = UDim2.fromOffset(50, 14), Size = UDim2.new(1, -170, 0, 28), BackgroundTransparency = 1, Text = h.skill.name, Font = K.HEAD, TextSize = 20,
		TextColor3 = Color3.fromHex("#2a1a08"), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, skTop)
	-- nível da habilidade: 5 bolinhas (douradas até o nível atual)
	if info then
		local dots = K.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2), Size = UDim2.fromOffset(116, 38), BackgroundTransparency = 1 }, skTop)
		K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = "Nível " .. info.lv .. "/" .. info.max, Font = K.BOLD, TextSize = 11, TextColor3 = Color3.fromHex("#6a4a1c"), TextXAlignment = Enum.TextXAlignment.Right }, dots)
		for i = 1, info.max do
			local on = i <= info.lv
			local d = K.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -(info.max - i) * 22, 0, 18), Size = UDim2.fromOffset(17, 17), BackgroundColor3 = WHITE }, dots)
			K.round(d)
			if on then
				K.gold(d, 90)
			else
				d.BackgroundColor3 = Color3.fromHex("#cbb88a")
			end
			K.new("UIStroke", { Color = Color3.fromHex(on and "#6a3e08" or "#9a8a64"), Thickness = 1.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, d)
		end
	end
	local mult = info and info.mult or h.skill.mult
	local mrow = K.new("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = 2 }, sk)
	K.list(mrow, 8, true)
	local pill = K.new("TextLabel", {
		Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, Text = "×" .. multText(round2(mult)), Font = K.HEAD, TextSize = 18,
		TextColor3 = Color3.fromHex("#3a2406"), LayoutOrder = 1,
	}, mrow)
	K.gold(pill, 90)
	K.corner(pill, 7)
	K.pad(pill, 8, 0)
	K.new("UIStroke", { Color = Color3.fromHex("#8a5410"), Thickness = 1.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
	K.new("TextLabel", {
		Size = UDim2.new(1, -80, 0, 28), BackgroundTransparency = 1, Text = "de dano a cada 3 rodadas", Font = K.BOLD, TextSize = 13, TextWrapped = true,
		TextColor3 = Color3.fromHex("#4a3418"), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2,
	}, mrow)
	-- melhorar a habilidade (insígnias do próprio comandante + estrelas)
	if info then
		local up = K.new("Frame", { Name = "Melhorar", Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromHex("#5a3a14"), BackgroundTransparency = 0.82, LayoutOrder = 3 }, sk)
		K.corner(up, 8)
		local txt
		if info.nextMult then
			txt = string.format("Próximo nível: <b>×%s</b> · custo <b>%d</b> insígnias (você tem %d) · precisa de ★%d", multText(round2(info.nextMult)), info.cost or 0, hd.medals or 0, info.stars or 0)
		else
			txt = "Habilidade no nível máximo"
		end
		K.new("TextLabel", { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -196, 1, 0), BackgroundTransparency = 1, RichText = true, TextWrapped = true, Font = K.BODY, TextSize = 12,
			TextColor3 = Color3.fromHex("#2e2210"), TextXAlignment = Enum.TextXAlignment.Left, Text = txt }, up)
		local ub = K.tag("btn:skill-up", K.button(up, "⚡ Melhorar habilidade", "gold", function()
			act("skillUp", { hero = id })
		end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(184, 34), AutomaticSize = Enum.AutomaticSize.None, TextSize = 14 }))
		if info.upErr then
			K.disable(ub, info.upErr)
			ub.TextSize = 12
		else
			K.glow(ub)
		end
		-- Despertar: requisitos com ✔/✖ e o botão; desperto = brilho dourado no cartão
		local P2 = G.Premium or {}
		local aw = K.new("Frame", { Name = "Despertar", Size = UDim2.new(1, 0, 0, awake and 40 or 56), BackgroundColor3 = Color3.fromHex(awake and "#c88a12" or "#3a2a5e"), BackgroundTransparency = awake and 0.7 or 0.85, LayoutOrder = 4 }, sk)
		K.corner(aw, 8)
		if awake then
			K.new("TextLabel", { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), BackgroundTransparency = 1, RichText = true, TextWrapped = true, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#4a2c04"), TextXAlignment = Enum.TextXAlignment.Left,
				Text = "🌟 <b>Comandante desperto</b>: habilidade +" .. math.floor((G.Combat and G.Combat.AWAKE_POW or 0.25) * 100 + 0.5) .. "% mais forte e +" .. math.floor((info.awakeBonus or 0.1) * 100 + 0.5) .. "% em todos os bônus." }, aw)
		else
			local function req(ok: boolean, text: string): string
				return (ok and '<font color="#2f7a2a">✔</font> ' or '<font color="#a8322a">✖</font> ') .. text
			end
			local merit = s.items.merit or 0
			local needMerit = info.awakeMerit or P2.AWAKE_MERIT or 10
			local reqs = table.concat({
				req((hd.stars or 0) >= (P2.AWAKE_STARS or 5), "★" .. (P2.AWAKE_STARS or 5)),
				req(info.lv >= info.max, "Habilidade nível " .. info.max),
				req((hd.lvl or 1) >= (P2.AWAKE_LVL or 30), "Comandante nível " .. (P2.AWAKE_LVL or 30)),
				req(merit >= needMerit, "Medalhas de Mérito " .. merit .. "/" .. needMerit),
			}, " · ")
			K.new("TextLabel", { Position = UDim2.fromOffset(8, 3), Size = UDim2.new(1, -204, 0, 16), BackgroundTransparency = 1, RichText = true, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#2e2210"), TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd, Text = "🌟 <b>Despertar</b>: habilidade mais forte e +" .. math.floor((info.awakeBonus or 0.1) * 100 + 0.5) .. "% nos bônus." }, aw)
			K.new("TextLabel", { Position = UDim2.fromOffset(8, 20), Size = UDim2.new(1, -204, 0, 32), BackgroundTransparency = 1, RichText = true, TextWrapped = true, Font = K.BODY, TextSize = 11, TextColor3 = Color3.fromHex("#2e2210"), TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top, Text = reqs }, aw)
			local ab = K.tag("btn:awaken", K.button(aw, "🌟 Despertar", "gem", function()
				act("awaken", { hero = id })
			end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(184, 40), AutomaticSize = Enum.AutomaticSize.None, TextSize = 14 }))
			if info.awakeErr then
				K.disable(ab, info.awakeErr)
				ab.TextSize = 11
				ab.TextWrapped = true
			else
				K.glow(ab)
			end
		end
	end
	K.new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromHex("#8a6a3a"), BackgroundTransparency = 0.5, BorderSizePixel = 0, LayoutOrder = 5 }, sk)
	K.new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, RichText = true, TextWrapped = true, Font = K.BODY, TextSize = 13,
		Text = hd and ("<b>Bônus atuais:</b> " .. bonusText(h.bonus)) or ("Bônus: " .. bonusText(h.bonus)),
		TextColor3 = Color3.fromHex("#2e2210"), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 6,
	}, sk)
	return sk
end

-- pergaminho com rolos nas pontas: biografia e fatos históricos
local function heroScroll(c: Instance, h, id: string)
	local wrap = K.frame(c, { Name = "Pergaminho", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.list(wrap, -4, false, Enum.HorizontalAlignment.Center)
	local function roll(order: number)
		local r = K.new("Frame", { Name = "Rolo", Size = UDim2.new(1, 0, 0, 16), BackgroundColor3 = WHITE, LayoutOrder = order, ZIndex = 3 }, wrap)
		K.corner(r, 8)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("#f0d79a")), ColorSequenceKeypoint.new(0.45, Color3.fromHex("#c9994e")), ColorSequenceKeypoint.new(1, Color3.fromHex("#6e4a1c")),
		}) }, r)
		K.new("UIStroke", { Color = Color3.fromHex("#4a2f10"), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, r)
		-- pontas de madeira escura com remate dourado
		for _, side in { 0, 1 } do
			local knob = K.new("Frame", { AnchorPoint = Vector2.new(side, 0.5), Position = UDim2.new(side, 0, 0.5, 0), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = WHITE, ZIndex = 4 }, r)
			K.round(knob)
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#8a4f22"), Color3.fromHex("#3a1d08")) }, knob)
			K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, knob)
		end
	end
	roll(1)
	local paper = K.new("Frame", { Name = "Papel", Size = UDim2.new(1, -28, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE, LayoutOrder = 2, ZIndex = 2 }, wrap)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#e9d6a6")), ColorSequenceKeypoint.new(0.12, Color3.fromHex("#f8eed4")),
		ColorSequenceKeypoint.new(0.88, Color3.fromHex("#f3e6c4")), ColorSequenceKeypoint.new(1, Color3.fromHex("#dcc590")),
	}) }, paper)
	K.new("UIStroke", { Color = Color3.fromHex("#b08a4a"), Thickness = 1, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, paper)
	K.new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14) }, paper)
	K.list(paper, 5)
	K.label(paper, h.bio, 15, { Font = K.BOLD, TextColor3 = Color3.fromHex("#4a2a10"), LayoutOrder = 1 })
	local facts = Data.HERO_FACTS[id]
	if facts then
		K.new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromHex("#8a6a3a"), BackgroundTransparency = 0.55, BorderSizePixel = 0, LayoutOrder = 2 }, paper)
		K.label(paper, "📜  FATOS HISTÓRICOS", 12, { Font = K.BOLD, TextColor3 = Color3.fromHex("#8a1f1f"), LayoutOrder = 3 })
		for i, f in facts do
			K.label(paper, "•  " .. f, 14, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#2a2418"), LayoutOrder = 3 + i })
		end
	end
	roll(3)
	return wrap
end

-- dois cartões lado a lado (alinhados pelo topo)
local function heroPair(c: Instance)
	local row = K.frame(c, { Name = "Par", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	local l = K.list(row, 10, true)
	l.VerticalAlignment = Enum.VerticalAlignment.Top
	local a, b = K.card(row), K.card(row)
	a.Size = UDim2.new(0.5, -5, 0, 0)
	b.Size = UDim2.new(0.5, -5, 0, 0)
	a.LayoutOrder, b.LayoutOrder = 1, 2
	return a, b
end

local TALENT_ICON = { atk = "⚔️", def = "🛡️", log = "🚚" }

-- talentos: um quadro por ramo, com barra de pontos e botão +
local function heroTalents(c: Instance, hd, id: string)
	local tc = K.card(c)
	local pts = G.talentPoints(hd)
	K.h(tc, "Talentos · " .. pts .. " ponto(s) livre(s)", 17)
	local tg = gridOf(tc, #Data.TALENTS, 106, 8)
	for i, t in Data.TALENTS do
		local v = hd.talents[t.id] or 0
		local tile = K.new("Frame", { Name = "Talento", LayoutOrder = i, BackgroundColor3 = WHITE }, tg)
		K.corner(tile, 10)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#215470"), Color3.fromHex("#0f2c3d")) }, tile)
		K.new("UIStroke", { Color = Color3.fromHex("#d9a843"), Thickness = 1.2, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tile)
		K.medal(tile, TALENT_ICON[t.id] or "✦", 34, "#2e6078", { Position = UDim2.fromOffset(8, 8) })
		K.new("TextLabel", {
			Position = UDim2.fromOffset(48, 8), Size = UDim2.new(1, -100, 0, 20), BackgroundTransparency = 1, Text = t.name, Font = K.HEAD, TextSize = 17,
			TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		}, tile)
		K.new("TextLabel", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(52, 20), BackgroundTransparency = 1,
			Text = v .. "/" .. Data.TALENT_MAX, Font = K.HEAD, TextSize = 17, TextColor3 = v > 0 and K.C.gold or K.C.dim, TextXAlignment = Enum.TextXAlignment.Right,
		}, tile)
		K.new("TextLabel", {
			Position = UDim2.fromOffset(48, 28), Size = UDim2.new(1, -56, 0, 40), BackgroundTransparency = 1, Text = t.desc, Font = K.BODY, TextSize = 12,
			TextWrapped = true, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		}, tile)
		local bar = K.bar(tile, v / Data.TALENT_MAX, Color3.fromHex("#ffcf4a"), 10)
		bar.Position = UDim2.new(0, 8, 1, -24)
		bar.Size = UDim2.new(1, -66, 0, 10)
		local b = K.button(tile, "+", "gold", function()
			act("talent", { hero = id, branch = t.id })
		end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.fromOffset(44, 32), AutomaticSize = Enum.AutomaticSize.None })
		if pts <= 0 or v >= Data.TALENT_MAX then
			K.disable(b)
		end
	end
	K.button(tc, "Redefinir (grátis)", "ghost", function()
		act("talentReset", { hero = id })
	end)
end

function P.heroPanel(c, s, st, id: string)
	local h = Data.heroById(id)
	local hd = G.heroData(s, id)
	-- botões Talentos / Habilidades: a seção escolhida vem logo abaixo do cabeçalho e a janela rola até ela
	heroHeader(c, s, st, h, hd, id, function(sec: string)
		st.sec = sec
		P.refresh()
		task.delay(0.05, function()
			if body and P.isOpen("hero") then
				body.CanvasPosition = Vector2.new(0, HERO_HEAD_H + 8)
			end
		end)
	end)
	if st.sec == "hab" then
		heroSkillCard(c, s, h, hd, id)
	elseif st.sec == "tal" and hd then
		heroTalents(c, hd, id)
	end
	heroScroll(c, h, id)
	if st.sec ~= "hab" then
		heroSkillCard(c, s, h, hd, id)
	end
	if not hd then
		if h.exclusive then
			K.label(c, "Comandante exclusivo: 50 fragmentos liberam (pacote com Robux, marcos VIP e trilha premium do Passe). Você tem 🧩 " .. (G.exclFrag and G.exclFrag(s, id) or 0) .. "/50.", 15, { TextColor3 = K.C.gold })
			K.tag("btn:excl-shop", K.button(c, "⭐ Ver Exclusivos", "gem", function()
				if P.hooks.openShop then
					P.hooks.openShop("excl", id)
				end
			end))
		elseif h.vipOnly then
			K.label(c, "Comandante exclusivo: liberado pelas ofertas da Campanha do Deserto (VIP).", 15, { TextColor3 = K.C.gold })
			K.button(c, "Ver Campanha do Deserto", "gem", function()
				if P.hooks.openShop then
					P.hooks.openShop("lawrence")
				end
			end)
		end
		return
	end
	-- treinamento (XP e itens) e estrelas lado a lado
	local lv, stc = heroPair(c)
	local need = Data.heroXpNeed(hd.lvl)
	K.h(lv, "📘 Treinamento", 17)
	K.label(lv, string.format("<b>Nível %d</b> / %d · XP %s / %s · Liderança <b>%s</b>", hd.lvl, G.heroMaxLvl(s), U.fmt(hd.xp), U.fmt(need), U.fmt(G.leadership(s, hd))), 13, { TextColor3 = K.C.khaki })
	K.bar(lv, hd.xp / need, Color3.fromHex("#7fd6ff"), 12)
	local r = K.row(lv, 8)
	for _, it in { "xp1", "xp5" } do
		local n = s.items[it] or 0
		local b = K.button(r, Data.ITEMS[it].name .. " (" .. n .. ")", "ghost", function()
			act("heroXp", { hero = id, item = it, n = 1 })
		end)
		if n <= 0 then
			K.disable(b)
		end
	end
	if P.hooks.guardButton then
		P.hooks.guardButton(lv, s, id)
	end
	-- estrelas
	local cost = Data.STAR_COST[hd.stars + 1]
	K.h(stc, "⭐ Estrelas", 17)
	local srow = K.row(stc, 10)
	Fx.stars(srow, hd.stars, 5, 30)
	K.label(srow, "Insígnias: <b>" .. hd.medals .. (cost and (" / " .. cost) or " (máximo)") .. "</b>", 16, { TextColor3 = K.C.gold, Size = UDim2.new(0, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.X, TextWrapped = false })
	if cost then
		local mb = K.bar(stc, hd.medals / cost, Color3.fromHex("#ffcf4a"), 12)
		mb.Size = UDim2.new(1, 0, 0, 12)
	end
	K.label(stc, "Cada estrela: +10% nos bônus, +400 de liderança e +2 pontos de talento. Insígnias vêm de cópias repetidas no recrutamento.", 13, { TextColor3 = K.C.khaki })
	if cost then
		local b = K.button(stc, "Subir estrela", "gold", function()
			act("starUp", { hero = id })
		end)
		if hd.medals < cost then
			K.disable(b)
		else
			K.glow(b)
		end
	end
	if st.sec ~= "tal" then
		heroTalents(c, hd, id)
	end
	-- uniformes
	if not (h.look and h.look.suit) then
		local uc = K.card(c)
		K.h(uc, "Uniformes", 17)
		K.label(uc, "Muda o retrato e a estátua do comandante. Vestido, dá bônus de ataque e defesa a todas as tropas que ele lidera.", 13, { TextColor3 = K.C.khaki })
		local ug = gridOf(uc, 6, 150, 8)
		local function tile(order: number, skinId: string?, name: string, sub: string, bg: string)
			local wearing = (hd.skin or false) == (skinId or false)
			local owned = skinId == nil or (hd.skins and hd.skins[skinId])
			local t = K.new("Frame", { LayoutOrder = order, BackgroundColor3 = Color3.fromHex(bg) }, ug)
			K.corner(t, 10)
			K.stroke(t, wearing and K.C.gold or Color3.new(0, 0, 0), wearing and 3 or 1, wearing and 0 or 0.5)
			local pic = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1 }, t)
			Portrait.make(pic, id, skinId or "")
			K.new("TextLabel", { Position = UDim2.fromOffset(4, 68), Size = UDim2.new(1, -8, 0, 32), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.paper, TextWrapped = true, Text = name }, t)
			K.new("TextLabel", { Position = UDim2.fromOffset(4, 98), Size = UDim2.new(1, -8, 0, 14), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextColor3 = Color3.fromHex("#9be07a"), TextScaled = true, Text = sub }, t)
			local label = wearing and "✔ Vestido" or (owned and "Vestir" or ("💎 " .. U.fmt(Data.SKIN_BY_ID[skinId :: string].gems)))
			local b = K.new("TextButton", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -10, 0, 26), BackgroundColor3 = wearing and Color3.fromHex("#3a3a32") or (owned and K.C.green or K.C.gold),
				Font = K.BOLD, TextSize = 13, TextColor3 = wearing and K.C.dim or (owned and K.C.paper or K.C.ink), Text = label, AutoButtonColor = not wearing }, t)
			K.corner(b, 6)
			K.tag("btn:skin-" .. (skinId or "none"), b)
			K.squish(b)
			b.Activated:Connect(function()
				if wearing then
					return
				end
				if owned then
					act("skinWear", { hero = id, skin = skinId or false })
				else
					act("skinBuy", { hero = id, skin = skinId })
				end
			end)
		end
		tile(0, nil, "Padrão", "sem bônus", "#3d4630")
		for i, sk in Data.SKINS do
			tile(i, sk.id, sk.name, string.format("+%s%% atq e def", (string.gsub(string.format("%g", sk.bonus * 100), "%.", ","))), sk.bg)
		end
	end
	-- equipamento
	local gc = K.card(c)
	K.h(gc, "Equipamento", 17)
	K.label(gc, "Peças vêm da Campanha e dos Fortes. 2 peças do mesmo conjunto = bônus extra; 4 peças = bônus completo. Aprimorar o encaixe (+1 a +" .. Data.GEAR_UP_MAX .. ") aumenta em " .. math.floor(Data.GEAR_UP_BONUS * 100) .. "% por nível o bônus da peça que estiver nele, mesmo trocando de peça.", 13, { TextColor3 = K.C.khaki })
	for _, slot in Data.GEAR_SLOTS do
		local cur = hd.gear[slot.id]
		local up = (hd.gearLv or {})[slot.id] or 0
		local gr = K.row(gc, 6)
		K.label(gr, "<b>" .. slot.name .. (up > 0 and (" <font color='#e9b949'>+" .. up .. "</font>") or "") .. ":</b> " .. (cur and Data.SETS[cur].name or "vazio"), 14, { Size = UDim2.fromOffset(190, 32), AutomaticSize = Enum.AutomaticSize.None })
		if up < Data.GEAR_UP_MAX then
			local upCost = Data.gearUpCost(up)
			local can = (s.res.steel or 0) >= upCost.steel and (s.res.gold or 0) >= upCost.gold
			local ub = K.button(gr, string.format("⬆ +%d  🔩%s 🪙%s", up + 1, U.fmt(upCost.steel), U.fmt(upCost.gold)), can and "gold" or "ghost", function()
				act("gearUp", { hero = id, slot = slot.id })
			end, { Size = UDim2.new(0, 0, 0, 30), TextSize = 13 })
			K.tag("btn:gearup-" .. slot.id, ub)
		else
			K.label(gr, "✦ Máximo", 13, { TextColor3 = K.C.gold, Size = UDim2.fromOffset(80, 30), AutomaticSize = Enum.AutomaticSize.None })
		end
		for _, setId in Data.SET_ORDER do
			local free = G.gearFree(s, setId, slot.id)
			if setId ~= cur and free > 0 then
				K.button(gr, Data.SETS[setId].name .. " (" .. free .. ")", "ghost", function()
					act("equip", { hero = id, slot = slot.id, set = setId })
				end, { Size = UDim2.new(0, 0, 0, 30), TextSize = 13 })
			end
		end
		if cur then
			K.button(gr, "Tirar", "red", function()
				act("equip", { hero = id, slot = slot.id, set = false })
			end, { Size = UDim2.new(0, 0, 0, 30), TextSize = 13 })
		end
	end
	local counts = {}
	for _, setId in hd.gear do
		counts[setId] = (counts[setId] or 0) + 1
	end
	for setId, n in counts do
		local set = Data.SETS[setId]
		if n >= 2 then
			K.label(gc, "✔ " .. set.name .. " (2): " .. set.text2, 13, { TextColor3 = Color3.fromHex("#9fd18a") })
		end
		if n >= 4 then
			K.label(gc, "✔ " .. set.name .. " (4): " .. set.text4, 13, { TextColor3 = Color3.fromHex("#9fd18a") })
		end
	end
end

-- revelação do comandante recrutado: raios na cor da raridade, retrato saltando e nome
function P.reveal(heroId: string, dup: boolean?, medals: number?)
	local root = rootRef
	if not root then
		return
	end
	local h = Data.heroById(heroId)
	if not h then
		return
	end
	local rar = Data.RARITY[h.rarity]
	local col = Color3.fromHex(rar.color)
	local ov = K.new("TextButton", { Name = "Revelacao", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 70 }, root)
	K.tween(ov, 0.25, { BackgroundTransparency = 0.12 })
	local center = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 71 }, ov)
	-- raios girando
	local rays = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 71 }, center)
	local n = 6 + h.rarity * 2
	for i = 1, n do
		local r = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 0), Rotation = i / n * 180, BackgroundColor3 = col, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 71 }, rays)
		K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90 }, r)
		K.tween(r, 0.5, { Size = UDim2.fromOffset(16, 560) }, Enum.EasingStyle.Quart)
	end
	K.tween(rays, 14, { Rotation = 360 }, Enum.EasingStyle.Linear)
	-- brilho atrás do retrato
	local glow = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0), BackgroundColor3 = col, BackgroundTransparency = 0.35, ZIndex = 72 }, center)
	K.round(glow)
	K.tween(glow, 0.45, { Size = UDim2.fromOffset(190, 190) }, Enum.EasingStyle.Back)
	-- brilho macio maior, segundo leque girando ao contrário e faíscas em volta
	Fx.glow(center, 330, col, 71, 0.55)
	Fx.rays(center, { n = 8, len = 420, width = 14, alpha = 0.45, period = 22, dir = -1, z = 71, color = col:Lerp(Color3.new(1, 1, 1), 0.6) })
	Fx.sparkles(center, 6 + h.rarity * 2, 150, nil, 74)
	if h.rarity >= 2 then
		Fx.confetti(center, 18 + h.rarity * 8, 75, 300)
	end
	-- estátua 3D girando para dentro; se não der, o retrato 2D
	local spin: RBXScriptConnection? = nil
	local vpf = K.new("ViewportFrame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(160, 190), BackgroundTransparency = 1, Ambient = Color3.fromHex("#a8a8a8"), LightColor = Color3.fromHex("#fff4dc"), LightDirection = Vector3.new(-1, -1.5, -1), ZIndex = 73 }, center) :: ViewportFrame
	local wm = K.new("WorldModel", {}, vpf)
	local okFig = pcall(Figure.build, wm, h.id, nil)
	if okFig then
		local cam = Instance.new("Camera")
		cam.FieldOfView = 40
		cam.Parent = vpf
		vpf.CurrentCamera = cam
		local t0 = os.clock()
		local function place()
			local t = os.clock() - t0
			local a
			if t < 1.1 then
				local k = 1 - (1 - t / 1.1) ^ 3
				a = (1 - k) * math.pi * 2
			else
				a = math.sin((t - 1.1) * 0.8) * 0.45
			end
			local eye = Vector3.new(0, 3.9, 0) + Vector3.new(math.sin(a) * 11.5, 1.4, math.cos(a) * 11.5)
			cam.CFrame = CFrame.lookAt(eye, Vector3.new(0, 3.9, 0))
		end
		place()
		spin = RunService.RenderStepped:Connect(function()
			if not vpf.Parent then
				if spin then
					spin:Disconnect()
				end
				return
			end
			place()
		end)
		K.pop(vpf, 0.1, 0.55)
	else
		vpf:Destroy()
		local pic = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(150, 150), BackgroundTransparency = 1, ZIndex = 73 }, center)
		Portrait.make(pic, h.id)
		for _, d in pic:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 73 + (d.ZIndex or 1)
			end
		end
		K.stroke(pic:FindFirstChild("Retrato") or pic, col, 4, 0)
		K.pop(pic, 0.1, 0.55)
	end
	local name = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.45, 98), Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 34, TextColor3 = K.C.paper, Text = h.name, TextTransparency = 1, ZIndex = 74 }, ov)
	K.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.3 }, name)
	local sub = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.45, 136), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 18, TextColor3 = col, RichText = true,
		Text = string.rep("★", h.rarity + 1) .. "  " .. rar.name .. "  ·  " .. h.role .. (dup and ("  ·  repetido: +" .. tostring(medals or 0) .. " insígnias") or "  ·  NOVO!"), TextTransparency = 1, ZIndex = 74 }, ov)
	local hint = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = K.BODY, TextSize = 14, TextColor3 = K.C.khaki, Text = "Toque para continuar", TextTransparency = 1, ZIndex = 74 }, ov)
	task.delay(0.35, function()
		K.tween(name, 0.3, { TextTransparency = 0 })
		K.tween(sub, 0.4, { TextTransparency = 0 })
		K.tween(hint, 0.6, { TextTransparency = 0.2 })
	end)
	if P.hooks.onReveal then
		P.hooks.onReveal(h.rarity)
	end
	local closing = false
	ov.Activated:Connect(function()
		if closing then
			return
		end
		closing = true
		K.tween(ov, 0.2, { BackgroundTransparency = 1 })
		K.tween(K.scale(center), 0.2, { Scale = 0 })
		task.delay(0.22, function()
			if spin then
				spin:Disconnect()
			end
			ov:Destroy()
		end)
	end)
end

-- ======================================================================
-- Linha do Tempo: os fatos do Jornal do Front em ordem, de 1914 a 1991
-- ======================================================================
local ERA_HEX = { "#8a6d3b", "#56603e", "#3d5a80" }
function P.timelinePanel(c, s, st)
	st.era = st.era or 0
	st.open = st.open or {}
	-- volta ao museu e filtro por era
	local tabs = K.row(c, 6)
	K.button(tabs, "← Museu", "ghost", function()
		P.open("museum", "Museu de Guerra", P.museumPanel)
	end)
	for e = 0, 3 do
		local name = e == 0 and "Todas" or Data.NEWS_ERA[e]
		K.button(tabs, name, st.era == e and "gold" or "ghost", function()
			st.era = e
			P.refresh()
		end)
	end
	local list = {}
	for i, h in Data.HISTORY do
		if st.era == 0 or h.era == st.era then
			table.insert(list, i)
		end
	end
	table.sort(list, function(a, b)
		local x, y = Data.HISTORY[a], Data.HISTORY[b]
		if x.y ~= y.y then
			return x.y < y.y
		end
		if x.m ~= y.m then
			return x.m < y.m
		end
		return x.d < y.d
	end)
	K.label(c, string.format("%d fatos · toque num fato para ler", #list), 13, { TextColor3 = K.C.dim })
	local lastYear = nil
	for _, i in list do
		local h = Data.HISTORY[i]
		local hex = ERA_HEX[h.era] or "#56603e"
		local col = Color3.fromHex(hex)
		-- marco do ano
		if h.y ~= lastYear then
			lastYear = h.y
			K.label(c, string.format('<font color="%s">━━━━</font>  %d  <font color="%s">━━━━</font>', hex, h.y, hex), 20, { Font = K.HEAD, TextColor3 = K.C.gold })
		end
		local open = st.open[i] == true
		local card = K.button(c, "", "ghost", function()
			st.open[i] = not open
			P.refresh()
		end, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = open and Color3.fromHex("#efe5c8") or Color3.fromHex("#2e3326") })
		K.stroke(card, col, 2, open and 0 or 0.35)
		K.list(card, 4)
		local ink = open and Color3.fromHex("#2a2418") or K.C.paper
		K.label(card, string.format('<font color="%s">●</font>  %s  <b>%02d/%02d/%d</b>  ·  %s', hex, h.ic, h.d, h.m, h.y, h.t), 15, { TextColor3 = ink })
		if open then
			K.label(card, h.x, 14, { TextColor3 = Color3.fromHex("#4a3e2a"), Font = Enum.Font.Merriweather })
		end
	end
end

-- ======================================================================
-- Trégua de Natal: história de 1914, caixa diária com chances e dias de trégua
-- ======================================================================
function P.xmasPanel(c, s, st)
	local today = G.dayNum()
	local left = 0
	for d = today, today + 40 do
		if G.xmasOn(d * 86400 + 43200) then
			left += 1
		else
			break
		end
	end
	local head = K.card(c, Color3.fromHex("#2a3a26"))
	K.stroke(head, Color3.fromHex("#d9343a"), 2, 0)
	K.label(head, "<b>🎄 Trégua de Natal</b>  ·  de 15/12 a 06/01" .. (left > 0 and ("  ·  " .. (left == 1 and "último dia" or (left .. " dias restantes"))) or ""), 18)
	if G.truceOn() then
		K.label(head, "🕊️ <b>Trégua em vigor:</b> as nações rivais não atacam sua base até 26/12.", 15, { TextColor3 = Color3.fromHex("#9be37a") })
	else
		K.label(head, "🕊️ De 24 a 26/12 vale a trégua: as nações rivais não atacam sua base.", 14, { TextColor3 = K.C.khaki })
	end
	-- a história
	local story = K.card(c, Color3.fromHex("#efe5c8"))
	K.stroke(story, Color3.fromHex("#8a6a3a"), 2, 0)
	K.label(story, "NATAL DE 1914 · FRENTE OCIDENTAL", 13, { Font = K.BOLD, TextColor3 = Color3.fromHex("#8a1f1f") })
	K.label(story, Data.XMAS_TEXT, 15, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#3a3020") })
	-- caixa do dia
	local box = K.card(c)
	local row = K.row(box, 12)
	local gift = K.new("TextLabel", { Size = UDim2.fromOffset(70, 70), BackgroundTransparency = 1, Text = "🎁", TextSize = 58, LayoutOrder = 1 }, row)
	local ready = G.xmasReady(s) > 0
	if ready then
		K.tween(gift, 0.35, { Rotation = 8 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end
	local col = K.frame(row, { BackgroundTransparency = 1, Size = UDim2.new(1, -90, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 })
	K.list(col, 6)
	K.label(col, "<b>Caixa de Natal</b> · uma por dia durante o evento (" .. U.fmt(s.xmas and s.xmas.n or 0) .. " abertas)", 16)
	local b = K.button(col, "🎁  Abrir a caixa de hoje", "red", function()
		act("xmasGift")
	end)
	K.tag("btn:xmasGift", b)
	if not G.xmasOn() then
		K.disable(b, "O evento acabou")
	elseif not ready then
		K.disable(b, "✔ Aberta hoje · volte amanhã")
	end
	-- chances
	local total = 0
	for _, g in Data.XMAS_GIFTS do
		total += g.w
	end
	local parts = {}
	for _, g in Data.XMAS_GIFTS do
		table.insert(parts, string.format("%s <b>%d%%</b>", g.label, math.floor(g.w / total * 100 + 0.5)))
	end
	K.label(box, "<b>Chances:</b> " .. table.concat(parts, " · "), 13, { TextColor3 = K.C.khaki })
	-- trenó de Natal
	local SL = G.Sleigh
	if SL then
		local sd = G.sleighState(s)
		local sled = K.card(c, Color3.fromHex("#3a1a1e"))
		K.stroke(sled, Color3.fromHex("#ffd75a"), 2, 0)
		K.label(sled, string.format("<b>🛷 Trenó de Natal</b> · passa sobre a sua cidade a cada %d minutos e fica %d segundos no céu", SL.PERIOD // 60, SL.DUR), 16)
		local k, wleft = SL.window(G.now())
		local status
		if not G.xmasOn() then
			status = "O trenó só voa durante a Trégua de Natal."
		elseif sd.n >= SL.MAX_DAY then
			status = string.format("✔ Você já pegou os %d presentes de hoje. Volte amanhã!", SL.MAX_DAY)
		elseif k and sd.pass ~= k then
			status = string.format("🎁 O trenó está no céu agora! Feche esta janela e toque nele (%d s).", math.ceil(wleft))
		else
			status = string.format("Próxima passagem em %s.", U.fmtTime(math.ceil(if k then wleft + SL.PERIOD - SL.DUR else wleft)))
		end
		K.label(sled, status, 14, { TextColor3 = Color3.fromHex("#ffe08a") })
		K.label(sled, string.format("Presentes do trenó hoje: %d/%d · uma vez por passagem", sd.n, SL.MAX_DAY), 13, { TextColor3 = K.C.paper })
		local ch = SL.chances()
		local sp = {}
		for i, g in SL.GIFTS do
			table.insert(sp, string.format("%s <b>%d%%</b>", g.label, math.floor(ch[i] * 100 + 0.5)))
		end
		K.label(sled, "<b>Chances:</b> " .. table.concat(sp, " · "), 13, { TextColor3 = K.C.khaki })
	end
end

-- ======================================================================
-- Lugar vazio do mapa-múndi: informações e Transferência de Base
-- ======================================================================
local TERRAIN_NAME = { [0] = "🌾 Planície", [1] = "🌲 Floresta", [2] = "⛰️ Colina", [3] = "🌊 Lago", [4] = "🏔️ Montanha" }
function P.tilePanel(c, s, st, x: number, y: number)
	local cell = G.terrain(s.world.seed)[y] and G.terrain(s.world.seed)[y][x]
	local h = s.world.home
	local dist = math.floor(math.sqrt((x - h.x) ^ 2 + (y - h.y) ^ 2) + 0.5)
	local row = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 196) })
	-- radar: 15×15 quadrados em volta do lugar tocado, com terreno e o que há por perto
	local R, CS = 7, 12
	local radar = K.new("Frame", { Size = UDim2.fromOffset(CS * (2 * R + 1) + 8, CS * (2 * R + 1) + 8), BackgroundColor3 = Color3.fromHex("#1b2015"), ClipsDescendants = true }, row)
	K.corner(radar, 8)
	K.stroke(radar, K.C.gold, 1.5, 0.3)
	local tcol = { [0] = "#7a9a4a", [1] = "#3e6a2e", [2] = "#9a8a5a", [3] = "#3f7fa3", [4] = "#7a746a" }
	local ter = G.terrain(s.world.seed)
	for dy = -R, R do
		for dx = -R, R do
			local tt = ter[y + dy] and ter[y + dy][x + dx]
			K.new("Frame", { Position = UDim2.fromOffset(4 + (dx + R) * CS, 4 + (dy + R) * CS), Size = UDim2.fromOffset(CS, CS), BorderSizePixel = 0,
				BackgroundColor3 = Color3.fromHex(tt and tcol[tt.t] or "#101410") }, radar)
		end
	end
	local function dot(ox: number, oy: number, size: number, text: string)
		if math.abs(ox - x) > R or math.abs(oy - y) > R then
			return
		end
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(4 + (ox - x + R + 0.5) * CS, 4 + (oy - y + R + 0.5) * CS), Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1, Text = text, TextSize = size, ZIndex = 3 }, radar)
	end
	local icons = { fort = "🏰", ai = "🚩", pl = "🏴", mon = "💀", boss = "🚂", camp = "⛺" }
	local resIcon = Data.RES_ICON
	for _, o in s.world.objs do
		local ic = icons[o.k] or (o.k == "node" and resIcon[o.res]) or nil
		if ic then
			dot(o.x, o.y, (o.k == "fort" or o.k == "boss") and 20 or 13, ic)
		end
	end
	-- território das alianças: quadrados cobertos pelas bandeiras ficam tingidos
	for _, f in G.flagList(s) do
		local fr = Data.FLAG_R
		local fc = Color3.fromHex(f.tag == s.alliance and "#3f7fd8" or "#c0392b")
		for dy = -R, R do
			for dx = -R, R do
				local tx, ty = x + dx, y + dy
				if (tx - f.x) ^ 2 + (ty - f.y) ^ 2 <= fr * fr then
					K.new("Frame", { Position = UDim2.fromOffset(4 + (dx + R) * CS, 4 + (dy + R) * CS), Size = UDim2.fromOffset(CS, CS), BorderSizePixel = 0, BackgroundColor3 = fc, BackgroundTransparency = 0.55, ZIndex = 2 }, radar)
				end
			end
		end
		dot(f.x, f.y, 16, "🚩")
	end
	dot(h.x, h.y, 22, "⭐")
	-- o lugar escolhido
	local mark = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(4 + (R + 0.5) * CS, 4 + (R + 0.5) * CS), Size = UDim2.fromOffset(CS * 5, CS * 5), BackgroundTransparency = 1, ZIndex = 4 }, radar)
	K.stroke(mark, Color3.fromHex("#ffd76a"), 2, 0)
	K.corner(mark, 4)
	local info = K.frame(row, { BackgroundTransparency = 1, Position = UDim2.fromOffset(CS * (2 * R + 1) + 22, 0), Size = UDim2.new(1, -(CS * (2 * R + 1) + 22), 1, 0) })
	K.list(info, 6)
	K.label(info, string.format("<b>📍 X %d · Y %d</b>  ·  %s", x, y, cell and TERRAIN_NAME[cell.t] or "?"), 20)
	K.label(info, dist == 0 and "Sua base fica aqui." or string.format("A %d quadrados da sua base (X %d · Y %d).", dist, h.x, h.y), 15, { TextColor3 = K.C.khaki })
	K.label(info, "⭐ sua base · 🏰 Forte · 🚩 nação rival · 🏴 jogador · 💀 inimigo · 🌾🔩🛢️🪙 recursos", 13, { TextColor3 = K.C.dim })
	K.label(info, "O quadrado dourado mostra o espaço que a base ocupa (5 × 5).", 13, { TextColor3 = K.C.dim })
	if dist > 0 and not G.moveCheck(s, x, y) then
		K.tag("btn:move-here", K.button(info, "🚩 Mandar tropas para cá", "gold", function()
			P.open("move", "Mover tropas", P.movePanel, x, y)
		end, { Size = UDim2.new(0, 0, 0, 40) }))
	end
	if P.hooks.tileFlag then
		P.hooks.tileFlag(c, s, x, y)
	end
	-- transferência
	local box = K.card(c)
	K.label(box, "<b>🏰 Transferência de Base</b>", 17)
	K.label(box, "Leve a base inteira, com prédios e tropas, para este lugar. Bom para ficar perto dos Fortes, da aliança ou dos recursos.", 14, { TextColor3 = K.C.khaki })
	local how = G.relocateCost(s)
	local costText = how == "free" and '<font color="#9be37a">Grátis</font> (primeira transferência com QG abaixo de ' .. Data.TP_FREE_HQ .. ")"
		or how == "item" and ("1 " .. Data.ITEMS.tp.name .. string.format(" (você tem %d)", s.items.tp or 0))
		or (U.fmt(Data.TP_GEMS) .. " 💎 Diamantes")
	K.label(box, "Custo: " .. costText, 15)
	local err = G.relocateCheck(s, x, y)
	if err then
		K.label(box, "⚠️ " .. err, 14, { TextColor3 = Color3.fromHex("#ff8a7a") })
	end
	-- sorteio: o servidor escolhe um lugar livre longe daqui, em qualquer parte do mapa
	local nr = s.items.tpr or 0
	K.label(box, string.format("🎲 %s: o servidor sorteia um lugar livre em qualquer parte do mapa, longe da sua base. Custo: %s.", Data.ITEMS.tpr.name,
		nr > 0 and string.format("1 item (você tem %d)", nr) or (U.fmt(Data.ITEMS.tpr.price) .. " 💎")), 13, { TextColor3 = K.C.dim })
	local brow = K.row(box, 10)
	local b = K.button(brow, "🏰  Mudar a base para cá", "gold", function()
		local ok = act("relocate", { x = x, y = y })
		if ok then
			P.close()
		end
	end)
	K.tag("btn:relocate", b)
	if err then
		K.disable(b)
	elseif how == "gems" and s.gems < Data.TP_GEMS then
		K.disable(b, "Diamantes insuficientes")
	end
	local br = K.button(brow, "🎲  Transferência aleatória", "ghost", function()
		if act("relocateRandom", {}) then
			P.close()
		end
	end)
	if nr < 1 and s.gems < Data.ITEMS.tpr.price then
		K.disable(br, "Diamantes insuficientes")
	end
end

-- ======================================================================
-- Desfile Militar: um por dia, na avenida da base, com moral alto por algumas horas
-- ======================================================================
function P.paradePanel(c, s, st)
	local d = G.dayNum()
	local p = G.paradeOf(d)
	local pa = s.parade or { day = -1, untilT = 0, n = 0 }
	-- cartaz do dia: o desfile histórico que inspira o de hoje
	local poster = K.card(c, Color3.fromHex("#efe5c8"))
	K.stroke(poster, Color3.fromHex("#8a1f1f"), 3, 0)
	K.label(poster, "🎺  DESFILE DE HOJE  ·  inspirado em " .. p.place .. ", " .. p.y, 14, { Font = K.BOLD, TextColor3 = Color3.fromHex("#8a1f1f") })
	K.label(poster, p.name, 26, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#2a2418") })
	K.label(poster, p.x, 15, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#4a3e2a") })
	-- estado e botão
	local box = K.card(c, Color3.fromHex("#2e3326"))
	K.stroke(box, K.C.gold, 1.5, 0.3)
	local left = (pa.untilT or 0) - G.now()
	if left > 0 then
		K.label(box, "<b>💪 Moral alto!</b>  " .. Data.PARADE_TEXT .. "  ·  faltam " .. U.fmtTime(left), 17, { TextColor3 = Color3.fromHex("#9be37a") })
	else
		K.label(box, "<b>Bônus do desfile:</b> " .. Data.PARADE_TEXT .. " por " .. Data.PARADE_HOURS .. " h, e +" .. U.fmt(Data.PARADE_GOLD * G.castle(s)) .. " 🪙 Ouro do público.", 16)
	end
	local troops = G.sumTroops(s.troops)
	local reqCol = troops >= Data.PARADE_MIN and "#9be37a" or "#ff8a7a"
	K.label(box, string.format('Tropas na base: <font color="%s">%s / %s</font>  ·  as melhores de cada tipo vão desfilar, com banda e esquadrilha.', reqCol, U.fmt(troops), U.fmt(Data.PARADE_MIN)), 14, { TextColor3 = K.C.khaki })
	local b = K.button(box, "🎺  Começar o desfile", "gold", function()
		act("parade")
	end)
	K.tag("btn:parade", b)
	if G.castle(s) < Data.PARADE_HQ then
		K.disable(b, "🔒 Precisa do QG " .. Data.PARADE_HQ)
	elseif pa.day == d then
		K.disable(b, "✔ Desfile de hoje feito · volte amanhã")
	elseif troops < Data.PARADE_MIN then
		K.disable(b, "Treine mais tropas para desfilar")
	end
	-- próximos desfiles
	K.label(c, "<b>Próximos desfiles</b>  ·  " .. U.fmt(pa.n or 0) .. " já feitos", 16, { Font = K.HEAD, TextColor3 = K.C.khaki })
	for i = 1, 3 do
		local q = G.paradeOf(d + i)
		local m, dd = G.dateOf(d + i)
		K.label(c, string.format("%02d/%02d  ·  <b>%s</b> (%s, %s)", dd, m, q.name, q.place, q.y), 14, { TextColor3 = K.C.paper })
	end
end

-- porcentagem curta com vírgula (0,4%)
local function pct(v: number): string
	return (string.gsub(string.format("%.1f", v * 100), "%.0$", ""):gsub("%.", ",")) .. "%"
end
-- Data histórica do dia: cartaz, bônus de 24 h e presente
function P.histPanel(c, s, st)
	local h = G.histToday()
	if not h then
		local nx, k = G.histNext()
		local box = K.card(c, Color3.fromHex("#2e3326"))
		K.label(box, "Hoje não é uma data histórica.", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		if nx then
			K.label(box, string.format("Próxima: %s %s em %d dia(s)", nx.ic, nx.name, k), 15)
		end
		P.histCalendar(c)
		return
	end
	local poster = K.card(c, Color3.fromHex("#efe5c8"))
	K.stroke(poster, Color3.fromHex("#7a5a22"), 3, 0)
	K.label(poster, string.format("%s  DATA HISTÓRICA  ·  %02d/%02d/%s", h.ic, h.d, h.m, h.y), 14, { Font = K.BOLD, TextColor3 = Color3.fromHex("#7a5a22") })
	K.label(poster, h.name, 28, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#2a2418") })
	K.label(poster, h.x, 15, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#4a3e2a") })
	local box = K.card(c, Color3.fromHex("#2e3326"))
	K.stroke(box, K.C.gold, 1.5, 0.3)
	local parts = {}
	for k, v in h.bonus do
		table.insert(parts, "+" .. math.floor(v * 100 + 0.5) .. "% " .. (Data.SPACE_KEY_NAME[k] or k))
	end
	K.label(box, "<b>Bônus de hoje para todos:</b> " .. table.concat(parts, ", ") .. "  ·  acaba em " .. U.fmtTime((G.dayNum() + 1) * 86400 - G.now()), 16)
	K.label(box, "Presente da data: " .. K.rewardText(h.rew), 15, { TextColor3 = K.C.khaki })
	local b = K.button(box, "🎁  Pegar presente", "gold", function()
		act("histGift")
	end)
	K.tag("btn:histGift", b)
	if G.histReady(s) == 0 then
		K.disable(b, "✔ Presente de hoje já pego")
	end
	P.histCalendar(c)
end
-- todas as datas do ano, com o bônus de cada uma
function P.histCalendar(c)
	K.label(c, "<b>Calendário de datas históricas</b>  ·  um dia de bônus e presente em cada", 16, { Font = K.HEAD, TextColor3 = K.C.khaki })
	local today = G.histToday()
	for _, h in Data.HIST_DAYS do
		local parts = {}
		for k, v in h.bonus do
			table.insert(parts, "+" .. math.floor(v * 100 + 0.5) .. "% " .. (Data.SPACE_KEY_NAME[k] or k))
		end
		local on = today == h
		K.label(c, string.format("%s  <b>%02d/%02d</b>  ·  %s (%s)  ·  %s", h.ic, h.d, h.m, h.name, h.y, table.concat(parts, ", ")), 14, { TextColor3 = on and K.C.gold or K.C.paper })
	end
end

-- Ponte Aérea: caixas de suprimentos que caem de paraquedas na base
function P.airdropPanel(c, s, st, id: number?)
	local ad = s.airdrop or { list = {}, n = 0 }
	local has = false
	for _, cr in ad.list do
		if cr.id == id then
			has = true
		end
	end
	local poster = K.card(c, Color3.fromHex("#e4e8ee"))
	K.stroke(poster, Color3.fromHex("#3d5a80"), 3, 0)
	K.label(poster, "✈️  PONTE AÉREA DE BERLIM  ·  1948–1949", 14, { Font = K.BOLD, TextColor3 = Color3.fromHex("#3d5a80") })
	K.label(poster, Data.AIRDROP_TEXT, 14, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#2a2e36") })
	local box = K.card(c, Color3.fromHex("#2e3326"))
	K.stroke(box, K.C.gold, 1.5, 0.3)
	local n = #ad.list
	local nextTxt = n >= Data.AIRDROP_MAX and "chão cheio: abra caixas para chegarem mais" or ("próxima em " .. U.fmtTime(G.airdropNext(s)))
	K.label(box, string.format("<b>📦 %d / %d caixas no chão</b>  ·  %s", n, Data.AIRDROP_MAX, nextTxt), 16)
	K.label(box, "Um avião de carga solta uma caixa na base a cada 2 horas (a partir do QG " .. Data.AIRDROP_HQ .. "). Toque no 📦 sobre a caixa para abrir.  ·  " .. U.fmt(ad.n or 0) .. " já abertas", 13, { TextColor3 = K.C.khaki })
	local row = K.row(box, 8)
	if has then
		local b1 = K.button(row, "📦  Abrir esta caixa", "gold", function()
			act("airdropOpen", { id = id })
		end)
		K.tag("btn:airdropOne", b1)
	end
	local b2 = K.button(row, "Abrir todas (" .. n .. ")", has and "ghost" or "gold", function()
		act("airdropOpen", {})
	end)
	K.tag("btn:airdropAll", b2)
	if n == 0 then
		K.disable(b2, "Nenhuma caixa no chão")
	end
	-- chances de cada conteúdo
	K.label(c, "<b>Conteúdo possível</b>  ·  chances por caixa", 16, { Font = K.HEAD, TextColor3 = K.C.khaki })
	local total = 0
	for _, g in Data.AIRDROP_LOOT do
		total += g.w
	end
	local lv = G.castle(s)
	for _, g in Data.AIRDROP_LOOT do
		local what = g.label
		if g.perHq then
			what = U.fmt(g.perHq * lv) .. " " .. g.label .. " (" .. U.fmt(g.perHq) .. " × QG)"
		end
		K.label(c, string.format("%s  %s  ·  <b>%s</b>", g.ic, what, pct(g.w / total)), 14, { TextColor3 = K.C.paper })
	end
end

-- Vilarejos do mapa-múndi: um voo de reconhecimento liberta, e cada um paga tributo diário
local function villageOdds(c, s)
	K.label(c, "<b>O que a patrulha pode achar</b>  ·  chances ao libertar", 16, { Font = K.HEAD, TextColor3 = K.C.khaki })
	local total = 0
	for _, g in Data.VIL_LOOT do
		total += g.w
	end
	local lv = G.castle(s)
	for _, g in Data.VIL_LOOT do
		local what = g.label
		if g.perHq then
			what = U.fmt(g.perHq * lv) .. " " .. g.label .. " (" .. U.fmt(g.perHq) .. " × QG)"
		end
		K.label(c, string.format("%s  %s  ·  <b>%s</b>", g.ic, what, pct(g.w / total)), 14, { TextColor3 = K.C.paper })
	end
end
local function villageTrip(c, s)
	local tr = s.vil and s.vil.trip
	if not tr then
		return
	end
	local v = G.villageById(s, tr.id)
	local now = G.now()
	local box = K.card(c, Color3.fromHex("#2e3a4a"))
	K.stroke(box, Color3.fromHex("#7fd6ff"), 1.5, 0.3)
	if now < tr.arrive then
		K.label(box, "✈️ Avião rumo a " .. (v and v.name or "?") .. "  ·  chega em " .. U.fmtTime(tr.arrive - now), 15, { Font = K.BOLD, TextColor3 = Color3.fromHex("#bfe6ff") })
	else
		K.label(box, "✈️ Avião voltando para a base  ·  " .. U.fmtTime(tr.back - now), 15, { Font = K.BOLD, TextColor3 = Color3.fromHex("#bfe6ff") })
	end
end
local function villageTributeCard(c, s)
	local n = G.villageCount(s)
	local box = K.card(c, Color3.fromHex("#2e3326"))
	K.stroke(box, K.C.gold, 1.5, 0.3)
	local rew = G.villageTribute(s)
	local per = {}
	for k, v in Data.VIL_TRIBUTE do
		table.insert(per, U.fmt(v * G.castle(s)) .. " " .. Data.RES_NAME[k])
	end
	table.sort(per)
	K.label(box, string.format("<b>🏳️ %d / %d vilarejos libertados</b>", n, #G.villageList(s)), 16)
	K.label(box, "Cada vilarejo libertado manda por dia: " .. table.concat(per, " + ") .. " (cresce com o QG).", 13, { TextColor3 = K.C.khaki })
	local ready = G.villageTributeReady(s)
	local parts = {}
	for k, v in rew do
		if v > 0 then
			table.insert(parts, U.fmt(v) .. " " .. Data.RES_NAME[k])
		end
	end
	table.sort(parts)
	local b = K.button(box, ready and ("Coletar tributo: " .. table.concat(parts, " + ")) or (n == 0 and "Liberte um vilarejo primeiro" or "Tributo de hoje já coletado"), "gold", function()
		act("villageTribute", {})
	end)
	K.tag("btn:villageTribute", b)
	if not ready then
		K.disable(b, n == 0 and "Nenhum vilarejo" or "Volte amanhã")
	end
end
function P.villageList(c, s, st)
	if G.castle(s) < Data.VIL_HQ then
		local lock = K.card(c, Color3.fromHex("#2e3326"))
		K.label(lock, "🔒 Os vilarejos abrem no QG " .. Data.VIL_HQ .. ".", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		return
	end
	K.label(c, "Vilarejos de verdade das duas guerras mundiais estão espalhados pelo mapa-múndi. Mande o avião de reconhecimento para libertar cada um: ele volta com suprimentos, e o vilarejo passa a mandar tributo todo dia.", 14, { TextColor3 = K.C.khaki })
	villageTrip(c, s)
	villageTributeCard(c, s)
	for _, v in G.villageList(s) do
		local info = Data.VILLAGES[v.id]
		local freed = G.villageFreed(s, v.id)
		local card = K.card(c, Color3.fromHex(freed and "#3a3a22" or "#2a2e26"))
		K.stroke(card, freed and K.C.gold or K.C.khaki, 1, 0.5)
		local row = K.row(card, 8)
		K.label(row, string.format("%s <b>%s</b> · %s  ·  %s", freed and "🏳️" or "🔭", v.name, info.country, freed and "libertado" or ("voo de " .. U.fmtTime(G.villageTravel(s, v)))), 14, { TextColor3 = K.C.paper, Size = UDim2.new(1, -110, 0, 0) })
		local b = K.button(row, "📍 Ver", "ghost", function()
			if P.hooks.focusVillage then
				P.hooks.focusVillage(v.id)
			end
		end)
		K.tag("btn:villageGo" .. v.id, b)
	end
	villageOdds(c, s)
end
function P.villagePanel(c, s, st, id: number?)
	local v = id and G.villageById(s, id)
	if not v then
		K.label(c, "Vilarejo não encontrado.", 15)
		return
	end
	local info = Data.VILLAGES[v.id]
	local freed = G.villageFreed(s, v.id)
	local poster = K.card(c, Color3.fromHex("#ece4cf"))
	K.stroke(poster, Color3.fromHex("#5a4a2a"), 3, 0)
	K.label(poster, (freed and "🏳️  " or "🔭  ") .. v.name .. "  ·  " .. info.country, 17, { Font = K.BOLD, TextColor3 = Color3.fromHex("#5a4a2a") })
	K.label(poster, info.text, 14, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#2a2e36") })
	if G.castle(s) < Data.VIL_HQ then
		local lock = K.card(c, Color3.fromHex("#2e3326"))
		K.label(lock, "🔒 Os vilarejos abrem no QG " .. Data.VIL_HQ .. ".", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		return
	end
	villageTrip(c, s)
	if freed then
		villageTributeCard(c, s)
		return
	end
	local box = K.card(c, Color3.fromHex("#2e3326"))
	K.stroke(box, K.C.gold, 1.5, 0.3)
	local cost = G.villageCost(s)
	local travel = G.villageTravel(s, v)
	K.label(box, string.format("<b>✈️ Voo de reconhecimento</b>  ·  ida %s, volta %s  ·  🛢️ %s petróleo", U.fmtTime(travel), U.fmtTime(travel), U.fmt(cost)), 15)
	K.label(box, "Quando o avião chega, o vilarejo é libertado na hora: a bandeira sobe e a patrulha traz suprimentos.", 13, { TextColor3 = K.C.khaki })
	local b = K.button(box, "✈️  Enviar avião", "gold", function()
		local ok = act("villageScout", { id = v.id })
		if ok and P.hooks.focusVillage then
			P.hooks.focusVillage(v.id)
		end
	end)
	K.tag("btn:villageScout", b)
	if s.vil.trip then
		K.disable(b, "Avião em voo")
	elseif (s.res.oil or 0) < cost then
		K.disable(b, "Petróleo insuficiente")
	end
	villageOdds(c, s)
end

-- Mascotes de Guerra: canil com os animais reais das guerras
local function mascotPreview(parent: Instance, id: string): ViewportFrame?
	local mk = Data.MASCOT_BY_ID[id]
	local big = mk and (mk.kind == "horse" or mk.kind == "bear")
	local small = mk and (mk.kind == "pup" or mk.kind == "cat")
	return viewport3D(parent, "pet:" .. id, function(m)
		local rig = Pets.build(m, id)
		if rig then
			-- de frente para a câmera, um pouco de lado
			Pets.pose(rig, CFrame.Angles(0, math.rad(145), 0), 0.3, 0, -0.3, 0)
		end
		local ground = Instance.new("Part")
		ground.Anchored = true
		ground.Size = Vector3.new(10, 0.4, 10)
		ground.CFrame = CFrame.new(0, -0.2, 0)
		ground.Color = Color3.fromHex("#7a9a4a")
		ground.Material = Enum.Material.Grass
		ground.Parent = m
	end, Vector3.new(0, big and 1.5 or small and 0.45 or 0.8, 0), big and 9 or small and 3.6 or 5.2, true, { "#d9e8f2", "#8fae6a" })
end
local function mascotUnlockText(m): string
	local u = m.unlock
	if u.gems > 0 then
		return "💎 " .. U.fmt(u.gems)
	elseif u.space > 0 then
		return "🚀 após o " .. Data.SPACE[u.space].name
	end
	return "🏰 QG " .. math.max(u.hq, Data.MASCOT_HQ)
end
local PET_SHORT = { atk = "ataque", def = "defesa", hp = "vida", march = "marcha", gather = "coleta", train = "treino", build = "construção", prod = "produção" }
function P.mascotPanel(c, s, st)
	if G.castle(s) < Data.MASCOT_HQ then
		local lock = K.card(c, Color3.fromHex("#2e3326"))
		K.label(lock, "🔒 Os Mascotes de Guerra abrem no QG " .. Data.MASCOT_HQ .. ".", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		return
	end
	local mc = s.masc
	st.sel = st.sel or (mc.active ~= "" and mc.active) or Data.MASCOTS[1].id
	local sel = Data.MASCOT_BY_ID[st.sel] or Data.MASCOTS[1]
	local lv = G.mascotLvl(s, sel.id)
	K.label(c, "Animais de verdade serviram ao lado dos soldados: levavam mensagens, achavam feridos, carregavam munição e animavam a tropa. O mascote em campanha passeia pela praça do QG e dá o bônus dele.", 14, { TextColor3 = K.C.khaki })
	-- mascote escolhido: janela 3D + história + nível
	local det = K.card(c, Color3.fromHex("#efe5c8"))
	K.stroke(det, mc.active == sel.id and K.C.gold or Color3.fromHex("#5a4a2a"), 2.5, 0)
	local row = K.frame(det, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 210) })
	local vpHolder = K.frame(row, { BackgroundTransparency = 1, Size = UDim2.fromOffset(220, 210) })
	local vp = mascotPreview(vpHolder, sel.id)
	if vp then
		vp.Size = UDim2.fromScale(1, 1)
		vp.ImageTransparency = lv > 0 and 0 or 0.35
	end
	local info = K.frame(row, { BackgroundTransparency = 1, Position = UDim2.fromOffset(232, 0), Size = UDim2.new(1, -232, 1, 0) })
	K.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, info)
	K.label(info, sel.ic .. "  <b>" .. sel.name .. "</b>  ·  " .. sel.y, 18, { TextColor3 = Color3.fromHex("#2a2418"), Font = Enum.Font.Merriweather })
	K.label(info, sel.text, 14, { TextColor3 = Color3.fromHex("#4a3e2a"), Font = Enum.Font.Merriweather })
	K.label(info, string.format("Bônus em campanha: <b>+%s %s</b>  (+%s por nível)", pct(Data.MASCOT_PER * math.max(lv, 1)), Data.RELIC_KEY_NAME[sel.key], pct(Data.MASCOT_PER)), 14, { TextColor3 = Color3.fromHex("#6a5a3a") })
	if lv > 0 then
		K.label(info, string.format("Nível %d/%d", lv, Data.MASCOT_MAX), 14, { Font = K.BOLD, TextColor3 = Color3.fromHex("#5a4a2a") })
		K.bar(info, lv / Data.MASCOT_MAX, K.C.gold, 10)
	end
	local acts = K.row(det, 8)
	if lv == 0 then
		local why = G.mascotLock(s, sel)
		local gems = sel.unlock.gems
		local b = K.button(acts, gems > 0 and ("🐾 Adotar  💎 " .. U.fmt(gems)) or "🐾 Adotar grátis", "gold", function()
			local ok = act("mascotAdopt", { id = sel.id })
			if ok then
				Pets.cheer("🐾")
			end
		end)
		K.tag("btn:mascotAdopt", b)
		if why then
			K.disable(b, why)
		elseif s.res.gems < gems then
			K.disable(b, "Diamantes insuficientes")
		end
	else
		local cost = lv < Data.MASCOT_MAX and Data.mascotFeedCost(lv) or 0
		local fb = K.button(acts, lv >= Data.MASCOT_MAX and "Nível máximo" or ("🍖 Ração  🌾 " .. U.fmt(cost)), "gold", function()
			local ok = act("mascotFeed", { id = sel.id })
			if ok and mc.active == sel.id then
				Pets.cheer("⬆")
			end
		end)
		K.tag("btn:mascotFeed", fb)
		if lv >= Data.MASCOT_MAX then
			K.disable(fb, "Nível máximo")
		elseif (s.res.food or 0) < cost then
			K.disable(fb, "🍖 Falta comida: 🌾 " .. U.fmt(cost))
		end
		if mc.active ~= sel.id then
			K.tag("btn:mascotSet", K.button(acts, "🎖️ Pôr em campanha", "blue", function()
				act("mascotSet", { id = sel.id })
			end))
		else
			local pb = K.button(acts, "🦴 Brincar", "ghost", function()
				local ok = act("mascotPlay")
				if ok then
					Pets.cheer()
				end
			end)
			K.tag("btn:mascotPlay", pb)
			if mc.day == G.dayNum() then
				K.disable(pb, "Já brincou hoje")
			end
			K.tag("btn:mascotSee", K.button(acts, "📍 Ver na base", "ghost", function()
				if P.hooks.focusMascot then
					P.hooks.focusMascot()
				end
			end))
		end
	end
	if lv > 0 and mc.active == sel.id then
		K.label(det, string.format("🦴 Brincar uma vez por dia dá 💰 %s ouro e 💎 %d.", U.fmt(Data.MASCOT_PLAY_GOLD * G.castle(s)), Data.MASCOT_PLAY_GEMS), 13, { TextColor3 = Color3.fromHex("#6a5a3a") })
	end
	-- canil: todos os mascotes
	K.label(c, "<b>Canil</b>", 16, { Font = K.HEAD, TextColor3 = K.C.gold })
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 4, -6, 0, 118), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, m in Data.MASCOTS do
		local mlv = G.mascotLvl(s, m.id)
		local isSel = st.sel == m.id
		local cell = K.new("TextButton", { BackgroundColor3 = isSel and Color3.fromHex("#3e4a30") or Color3.fromHex("#262c1e"), Text = "", AutoButtonColor = true, LayoutOrder = i }, grid)
		K.corner(cell, 10)
		K.stroke(cell, mc.active == m.id and K.C.gold or K.C.khaki, isSel and 3 or 1.5, mlv > 0 and 0 or 0.5)
		K.tag("btn:mascot-" .. m.id, cell)
		K.icon(cell, m.ic, 46, "base", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4) }, { locked = mlv <= 0 })
		K.new("TextLabel", { Position = UDim2.new(0, 4, 0, 52), Size = UDim2.new(1, -8, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = mlv > 0 and K.C.paper or K.C.dim, Text = m.name, TextTruncate = Enum.TextTruncate.AtEnd }, cell)
		K.new("TextLabel", { Position = UDim2.new(0, 4, 0, 72), Size = UDim2.new(1, -8, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextColor3 = K.C.khaki, Text = m.y .. " · " .. (PET_SHORT[m.key] or m.key) }, cell)
		local foot = mlv > 0 and ((mc.active == m.id and "🎖️ " or "") .. "Nível " .. mlv) or mascotUnlockText(m)
		K.new("TextLabel", { Position = UDim2.new(0, 4, 0, 92), Size = UDim2.new(1, -8, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = mlv > 0 and K.C.gold or K.C.paper, Text = foot }, cell)
		cell.Activated:Connect(function()
			st.sel = m.id
			P.refresh()
		end)
	end
end

-- Operações Especiais: três missões históricas por dia, com a chance de sucesso à vista
local function opsIdle(s, op)
	local list = {}
	for _, hd in s.heroes do
		if not G.heroBusy(s, hd.id) then
			table.insert(list, { id = hd.id, c = G.opsChance(s, hd.id, op) })
		end
	end
	table.sort(list, function(a, b)
		return a.c > b.c
	end)
	return list
end
local function opsStars(d: number): string
	return string.rep("★", d) .. string.rep("☆", 3 - d)
end
function P.opsPanel(c, s, st)
	if G.castle(s) < Data.OPS_HQ then
		local lock = K.card(c, Color3.fromHex("#2e3326"))
		K.label(lock, "🔒 As Operações Especiais abrem no QG " .. Data.OPS_HQ .. ".", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		return
	end
	st.pick = st.pick or {}
	K.label(c, Data.OPS_TEXT .. " Mande um comandante parado: quanto mais raro, mais estrelas e mais nível, maior a chance de sucesso.", 14, { TextColor3 = K.C.khaki })
	-- equipes em campo
	local now = G.now()
	for _, r in s.ops.run do
		local op = Data.OP_BY_ID[r.id]
		local h = Data.heroById(r.hero)
		if op then
			local back = now >= r.done
			local card = K.card(c, Color3.fromHex(back and "#3a3a22" or "#24303a"))
			K.stroke(card, back and K.C.gold or K.C.blue, 1.5, 0.2)
			K.label(card, string.format("%s <b>%s</b>  ·  %s  ·  chance de %s", back and "📻" or "🚁", op.name, h and h.name or "?", pct(r.chance or 0)), 15)
			if back then
				K.tag("btn:opClaim", K.button(card, "📋 Ler o relatório", "gold", function()
					act("opClaim", { id = r.id })
				end))
			else
				local tot = math.max(1, r.done - r.start)
				K.bar(card, math.clamp((now - r.start) / tot, 0, 1), K.C.blue, 10)
				K.label(card, "Volta em " .. U.fmtTime(r.done - now), 13, { TextColor3 = K.C.khaki })
			end
		end
	end
	-- missões do dia
	for _, op in G.opsOffers(s) do
		local used = G.opsUsed(s, op.id) or G.opsRun(s, op.id) ~= nil
		local poster = K.card(c, Color3.fromHex(used and "#cfc8b4" or "#ece4cf"))
		K.stroke(poster, Color3.fromHex("#5a4a2a"), 2.5, 0)
		K.label(poster, string.format("<font color=\"#b8862a\">%s</font>  <b>%s</b>  ·  %s  ·  %s", opsStars(op.d), op.name, op.y, op.place), 17, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#2a2418") })
		K.label(poster, op.text, 14, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#4a3e2a") })
		local win, lose = G.opsRew(s, op, true), G.opsRew(s, op, false)
		local extra = op.d == 3 and string.format("  ·  🏛️ %s de chance de relíquia", pct(Data.RELIC_SOURCE_BY_ID.ops.chance)) or ""
		K.label(poster, string.format("⏱ %d h  ·  Sucesso: 💰 %s + 💎 %d%s  ·  Falha: 💰 %s", Data.OPS_HOURS[op.d], U.fmt(win.gold), win.gems, extra, U.fmt(lose.gold)), 13, { TextColor3 = Color3.fromHex("#6a5a3a") })
		if used then
			K.label(poster, G.opsRun(s, op.id) and "🚁 Equipe em campo" or "✔ Feita hoje · amanhã há novas operações", 14, { Font = K.BOLD, TextColor3 = Color3.fromHex("#5a6a3a") })
		else
			local idle = opsIdle(s, op)
			if #idle == 0 then
				K.label(poster, "Todos os comandantes estão ocupados.", 14, { Font = K.BOLD, TextColor3 = Color3.fromHex("#8a3b2e") })
			else
				local i = math.clamp(st.pick[op.id] or 1, 1, #idle)
				local cur = idle[i]
				local h = Data.heroById(cur.id)
				local row = K.row(poster, 8)
				local function step(d: number)
					st.pick[op.id] = (i - 1 + d) % #idle + 1
					P.refresh()
				end
				K.button(row, "◀", "ghost", function()
					step(-1)
				end)
				K.label(row, string.format("<b>%s</b>  ·  chance de sucesso <b>%s</b>", h and h.name or cur.id, pct(cur.c)), 15, { TextColor3 = Color3.fromHex("#2a2418"), Size = UDim2.new(0, 440, 0, 0), TextXAlignment = Enum.TextXAlignment.Center })
				K.button(row, "▶", "ghost", function()
					step(1)
				end)
				K.tag("btn:opStart-" .. op.d, K.button(row, "🚁 Enviar", "gold", function()
					act("opStart", { id = op.id, hero = cur.id })
				end))
			end
		end
	end
	K.label(c, string.format("Chance = %s / %s / %s pela dificuldade + %s por raridade + %s por estrela + %s por nível (entre %s e %s). Na falha, a equipe volta com um quarto do ouro.", pct(Data.OPS_BASE[1]), pct(Data.OPS_BASE[2]), pct(Data.OPS_BASE[3]), pct(Data.OPS_RAR), pct(Data.OPS_STAR), pct(Data.OPS_LVL), pct(Data.OPS_MIN), pct(Data.OPS_MAX)), 12, { TextColor3 = K.C.dim })
end

-- Central de Atividades: todos os sistemas da base num lugar, com status e bolinha.
-- Ordem: prontas primeiro, depois as abertas e por fim as bloqueadas (cartões menores).
-- categorias das abas (o que não estiver na lista fica em "Base e coleções")
local HUB_CAT: { [string]: string } = {
	arsenal = "war", boss = "war", airdrop = "war", villages = "war", ops = "war", atw = "war", convoy = "war", air = "war", reinf = "war", flags = "war", treasure = "war", nwar = "war", flak = "war", sea = "war", ws = "war",
	maze = "games", truce = "games", fishing = "games", rally = "games", memo = "games", spy = "games", lab = "games", merge = "games", bingo = "games", safe = "games", glide = "games", derby = "games", duel = "games", puzzle = "games", navy = "games", hill = "games", sudoku = "games", pipe = "games", crates = "games", lights = "games", reversi = "games", mosaic = "games", jam = "games", damas = "games", circuit = "games", space = "games",
	srain = "events", fest = "events", zep = "events", pigeon = "events", lift = "events", chron = "events", parade = "events", snow = "events", advent = "events", snowball = "events",
}
local HUB_TABS = {
	{ id = "all", label = "⭐ Todas" },
	{ id = "games", label = "🎮 Minijogos" },
	{ id = "war", label = "⚔️ Guerra" },
	{ id = "events", label = "🎉 Eventos" },
	{ id = "base", label = "🏰 Base e coleções" },
}
P.HUB_CAT = HUB_CAT
local HUB_THEME: { [string]: string } = { war = "war", games = "games", events = "events", base = "base" }

function P.hubPanel(c, s, st)
	st = st or {}
	local tab = st.tab or "all"
	local all = G.activities(s)
	local readyIn: { [string]: boolean } = {}
	for _, a in all do
		if a.open and a.ready then
			readyIn[HUB_CAT[a.id] or "base"] = true
		end
	end
	-- abas sem nenhuma atividade (minijogos desligados nesta versão) não aparecem
	local has: { [string]: boolean } = { all = true }
	for _, a in all do
		has[HUB_CAT[a.id] or "base"] = true
	end
	if not has[tab] then
		tab = "all"
	end
	local tabs = {}
	for _, t in HUB_TABS do
		if not has[t.id] then
			continue
		end
		table.insert(tabs, { id = t.id, label = t.label, dot = t.id ~= "all" and readyIn[t.id] == true, tag = "btn:hubtab-" .. t.id })
	end
	K.tabs(c, tabs, tab, function(id)
		st.tab = id
		P.refresh()
	end)
	local ready, open, locked = {}, {}, {}
	for _, a in all do
		if tab == "all" or (HUB_CAT[a.id] or "base") == tab then
			table.insert(if not a.open then locked elseif a.ready then ready else open, a)
		end
	end
	table.sort(locked, function(x, y)
		if x.hq ~= y.hq then
			return x.hq < y.hq
		end
		return x.name < y.name
	end)
	local sum = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30) })
	K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center }, sum)
	local function chip(txt: string, col: Color3)
		local f = K.new("TextLabel", { BackgroundColor3 = col, BackgroundTransparency = 0.15, Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper, Text = "  " .. txt .. "  ", RichText = true }, sum)
		K.corner(f, 14)
	end
	chip("⚡ " .. #ready .. " para fazer agora", if #ready > 0 then K.C.red else Color3.fromHex("#3a4030"))
	chip("✅ " .. #open .. " em andamento", Color3.fromHex("#3a4a2e"))
	if #locked > 0 then
		chip("🔒 " .. #locked .. " a liberar", Color3.fromHex("#2a2e26"))
	end
	local function head(txt: string)
		K.label(c, txt, 15, { Font = K.BOLD, TextColor3 = K.C.gold })
	end
	local function grid(list, small: boolean)
		local g = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		K.new("UIGridLayout", { CellSize = if small then UDim2.new(1 / 8, -7, 0, 92) else UDim2.new(1 / 6, -7, 0, 144), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, g)
		for i, a in list do
			local cell = K.new("TextButton", { BackgroundColor3 = if a.ready then Color3.fromHex("#33301f") elseif a.open then Color3.fromHex("#2a3222") else Color3.fromHex("#1e2218"), Text = "", AutoButtonColor = a.open, LayoutOrder = i }, g)
			K.corner(cell, 12)
			-- relevo: claro em cima, mais escuro embaixo (os prontos ficam em bronze quente)
			K.new("UIGradient", { Rotation = 90, Color = K.CARD }, cell)
			K.stroke(cell, a.ready and K.C.gold or K.C.khaki, a.ready and 2.5 or 1.2, a.open and 0 or 0.6)
			K.tag("btn:hub-" .. a.id, cell)
			if small then
				K.icon(cell, a.ic, 34, nil, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4) }, { locked = true })
				K.new("TextLabel", { Position = UDim2.new(0, 4, 0, 40), Size = UDim2.new(1, -8, 0, 30), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextWrapped = true, TextColor3 = K.C.dim, Text = a.name }, cell)
				K.new("TextLabel", { Position = UDim2.new(0, 4, 0, 70), Size = UDim2.new(1, -8, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextColor3 = K.C.khaki, Text = "🔒 QG " .. a.hq }, cell)
			else
				-- insígnia na cor da categoria (guerra vermelha, minijogos roxa, eventos dourada, base verde); pronta brilha
				K.icon(cell, a.ic, 54, HUB_THEME[HUB_CAT[a.id] or "base"], { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4) }, { ready = a.ready })
				-- nome e status empilhados (o nome ocupa 1 ou 2 linhas em qualquer idioma); o status usa o que sobra, sem cortar
				local txt = K.new("Frame", { Position = UDim2.new(0, 5, 0, 60), Size = UDim2.new(1, -10, 0, 78), BackgroundTransparency = 1, ClipsDescendants = true }, cell)
				K.new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, txt)
				K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextWrapped = true, TextColor3 = K.C.paper, Text = a.name, LayoutOrder = 1, TextStrokeColor3 = Color3.fromHex("#060a12"), TextStrokeTransparency = 0.6 }, txt)
				local nameH = if (utf8.len(a.name) or 0) > 13 then 34 else 18
				local sh = 78 - nameH - 2
				local n = utf8.len(a.text) or #a.text
				local sz = 12
				while sz > 10 and math.ceil(n / (108 / (sz * 0.52))) * sz * 1.2 > sh do
					sz -= 1
				end
				K.new("TextLabel", { Size = UDim2.new(1, 0, 0, sh), BackgroundTransparency = 1, Font = K.BODY, TextSize = sz, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = a.ready and K.C.gold or K.C.khaki, Text = a.text, LayoutOrder = 2 }, txt)
			end
			-- bolinha só quando há algo pronto de verdade (a lógica fica em G.activities)
			if a.ready then
				local dot = K.new("Frame", { Name = "Bolinha", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -9, 0, 9), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 3 }, cell)
				K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#ff7a6a"), Color3.fromHex("#b3261e")) }, dot)
				K.round(dot)
				K.stroke(dot, K.C.paper, 1.5, 0)
			end
			if a.open then
				cell.Activated:Connect(function()
					if P.hooks.go then
						P.hooks.go(a.id)
					end
				end)
			end
		end
	end
	if #ready > 0 then
		head("⚡ Prontas para agora")
		grid(ready, false)
	end
	if #open > 0 then
		head("✅ Em andamento")
		grid(open, false)
	end
	if #locked > 0 then
		head("🔒 Próximas liberações (suba o QG)")
		grid(locked, true)
	end
end

-- Bem-vindo de volta: resumo do que ficou pronto enquanto o jogador estava fora
function P.welcomePanel(c, s, st)
	local away = s.away and s.away.sec or 0
	local head = K.card(c, Color3.fromHex("#ece4cf"))
	K.stroke(head, Color3.fromHex("#5a4a2a"), 3, 0)
	K.label(head, "📋  RELATÓRIO DO ESTADO-MAIOR", 15, { Font = K.BOLD, TextColor3 = Color3.fromHex("#5a4a2a") })
	K.label(head, string.format("Comandante, você ficou fora por <b>%s</b>. Enquanto isso, a base continuou trabalhando:", U.fmtTime(away)), 15, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#2a2e36") })
	local list = G.awayList(s)
	if #list == 0 then
		K.label(c, "Nada pendente: tudo em ordem na base.", 15, { TextColor3 = K.C.khaki })
	end
	for i, it in list do
		local card = K.card(c, Color3.fromHex(i % 2 == 0 and "#2a2e26" or "#30352a"))
		local row = K.row(card, 8)
		K.label(row, it.ic .. "  " .. it.text, 15, { TextColor3 = K.C.paper, Size = UDim2.new(1, -90, 0, 0) })
		if it.go ~= "none" then
			local b = K.button(row, "Ir ▶", "gold", function()
				if P.hooks.go then
					P.hooks.go(it.go, it.tab)
				end
			end)
			K.tag("btn:away_" .. it.go .. (it.tab or ""), b)
		end
	end
	local ok = K.button(c, "Entendido", "ghost", function()
		P.close()
	end)
	K.tag("btn:awayOk", ok)
end

-- recursos novos ao subir o QG
function P.unlockPanel(c, s, st, hq: number?)
	local lv = hq or G.castle(s)
	-- cabeçalho de comemoração: medalhão com o nível contando, raios girando atrás e brilho passando
	local head = K.frame(c, { Size = UDim2.new(1, 0, 0, 84), ClipsDescendants = true })
	K.corner(head, 12)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#3a5a2a")), ColorSequenceKeypoint.new(0.45, Color3.fromHex("#1d3352")), ColorSequenceKeypoint.new(1, Color3.fromHex("#101b30")) }) }, head)
	head.BackgroundColor3 = Color3.new(1, 1, 1)
	K.new("UIStroke", { Name = "Borda", Color = Color3.fromHex("#f2c14e"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, head)
	local spot = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(48, 42), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1 }, head)
	Fx.glow(spot, 150, Color3.fromHex("#d8ff9a"), 1, 0.6)
	Fx.rays(spot, { n = 10, len = 260, width = 26, alpha = 0.55, period = 16, color = Color3.fromHex("#e8ffb0") })
	local m = K.medal(spot, "", 64, "#2f6a22", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 })
	local core = m:FindFirstChild("Centro")
	local icon = core and core:FindFirstChild("Icone")
	if icon and icon:IsA("TextLabel") then
		icon.Font = K.HEAD
		icon.TextSize = 32
		icon.TextStrokeColor3 = Color3.fromHex("#0a1406")
		icon.TextStrokeTransparency = 0.2
		if not st.counted then
			st.counted = true
			Fx.countUp(icon, lv, 0.8, function(v: number): string
				return tostring(v)
			end, 0.2)
			K.pop(m, 0.3, 0.5)
		else
			icon.Text = tostring(lv)
		end
	end
	K.label(head, string.format("<b>🏰 QG nível %d!</b>  Novos recursos liberados:", lv), 20, { Position = UDim2.fromOffset(96, 0), Size = UDim2.new(1, -108, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextColor3 = K.C.gold, TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.4, ZIndex = 3 })
	Fx.sweep(head, 4, 2.8)
	for _, u in Data.UNLOCKS do
		if u.hq == lv then
			local card = K.card(c, Color3.fromHex("#30352a"))
			local row = K.row(card, 8)
			K.label(row, string.format("%s  <b>%s</b>\n%s", u.ic, u.name, u.text), 15, { TextColor3 = K.C.paper, Size = UDim2.new(1, -90, 0, 0) })
			if u.go ~= "none" then
				local b = K.button(row, "Ir ▶", "gold", function()
					if P.hooks.go then
						P.hooks.go(u.go, u.tab)
					end
				end)
				K.tag("btn:unlock_" .. u.go .. (u.tab or ""), b)
			end
		end
	end
	K.button(c, "Continuar", "ghost", function()
		P.close()
	end)
end

-- Comboios do Atlântico: três navios, três rotas, risco de U-boat mostrado
function P.convoyPanel(c, s, st)
	local lv = G.castle(s)
	local poster = K.card(c, Color3.fromHex("#dfe6ee"))
	K.stroke(poster, Color3.fromHex("#1f3a5a"), 3, 0)
	K.label(poster, "⚓  BATALHA DO ATLÂNTICO  ·  1939–1945", 14, { Font = K.BOLD, TextColor3 = Color3.fromHex("#1f3a5a") })
	K.label(poster, Data.CONVOY_TEXT, 14, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#2a2e36") })
	if lv < Data.CONVOY_HQ then
		local lock = K.card(c, Color3.fromHex("#2e3326"))
		K.label(lock, "🔒 O porto abre no QG " .. Data.CONVOY_HQ .. ".", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		return
	end
	st.esc = st.esc or {}
	for i = 1, Data.CONVOY_SHIPS do
		local state = G.convoyState(s, i)
		local sh = s.convoy.ships[i]
		local card = K.card(c, state == "back" and Color3.fromHex("#2f3d2a") or (state == "sea" and Color3.fromHex("#22324a") or Color3.fromHex("#2e3326")))
		K.stroke(card, K.C.gold, 1, 0.5)
		local route = sh and sh.route and G.convoyRoute(sh.route)
		if state == "sea" and route then
			K.label(card, string.format("🚢 <b>%s</b>  ·  no mar: %s (%s)%s", Data.CONVOY_SHIP_NAMES[i], route.name, route.path, sh.esc and "  ·  🛡️ com escolta" or ""), 16)
			K.label(card, "Volta em " .. U.fmtTime(sh.done - G.now()), 15, { TextColor3 = Color3.fromHex("#9fc4f0") })
		elseif state == "back" and route then
			K.label(card, string.format("🚢 <b>%s</b>  ·  voltou de %s, carregado!", Data.CONVOY_SHIP_NAMES[i], route.name), 16, { TextColor3 = Color3.fromHex("#cfe8b8") })
			local b = K.button(card, "📦  Descarregar", "green", function()
				act("convoyClaim", { ship = i })
			end)
			K.tag("btn:convoyClaim" .. i, b)
		else
			K.label(card, string.format("🚢 <b>%s</b>  ·  no porto, pronto para zarpar", Data.CONVOY_SHIP_NAMES[i]), 16)
			local esc = st.esc[i] == true
			local escCost = Data.CONVOY_ESCORT_OIL * lv
			local eb = K.button(card, (esc and "☑" or "☐") .. "  Escolta naval (🛢️ " .. U.fmt(escCost) .. ")  ·  metade do risco", esc and "blue" or "ghost", function()
				st.esc[i] = not esc
				P.refresh()
			end)
			K.tag("btn:convoyEsc" .. i, eb)
			local row = K.row(card, 8)
			for _, r in Data.CONVOY_ROUTES do
				local cargo = G.convoyCargo(s, r)
				local parts = {}
				for _, res in Data.RES do
					if cargo[res] then
						table.insert(parts, Data.RES_ICON[res] .. U.fmt(cargo[res]))
					end
				end
				local risk = G.convoyRisk(r, esc)
				local box = K.frame(row, { BackgroundColor3 = Color3.fromHex("#1e2a33"), Size = UDim2.new(0.32, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
				K.corner(box, 8)
				K.pad(box, 8, 6)
				K.list(box, 3)
				K.label(box, "<b>" .. r.name .. "</b>", 15, { TextColor3 = K.C.gold })
				K.label(box, r.path .. "  ·  " .. U.fmtTime(r.min * 60), 12, { TextColor3 = K.C.khaki })
				K.label(box, table.concat(parts, "  "), 13)
				K.label(box, string.format('Risco de U-boat: <font color="#ff9a8a"><b>%s</b></font> (perde %d%% da carga)', pct(risk), math.floor(Data.CONVOY_LOSS * 100)), 12)
				local b = K.button(box, "⚓ Zarpar", "gold", function()
					act("convoySend", { ship = i, route = r.id, escort = esc })
				end)
				K.tag("btn:convoy" .. i .. r.id, b)
				if esc and s.res.oil < escCost then
					K.disable(b, "Falta petróleo")
				end
			end
		end
	end
end

-- Corrida Espacial: marcos reais de 1957 a 1975, cada lançamento dá bônus permanente
local function spaceBonusText(b: { [string]: number }): string
	local parts = {}
	for _, k in { "atk", "def", "hp", "prod", "gather", "march", "train", "build" } do
		if b[k] then
			table.insert(parts, "+" .. math.floor(b[k] * 100 + 0.5) .. "% " .. Data.SPACE_KEY_NAME[k])
		end
	end
	return table.concat(parts, ", ")
end
local SPACE_SIDE = { su = "☭ União Soviética", us = "★ Estados Unidos", both = "🤝 Missão conjunta EUA–URSS" }
function P.spacePanel(c, s, st)
	local stage = s.space and s.space.stage or 0
	local n = #Data.SPACE
	-- cabeçalho: céu noturno com progresso
	local head = K.card(c, Color3.fromHex("#13213a"))
	K.stroke(head, Color3.fromHex("#6f9fd8"), 2, 0.2)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#ffffff"), Color3.fromHex("#8fa0c0")) }, head)
	K.label(head, "🚀  CORRIDA ESPACIAL  ·  1957–1975", 15, { Font = K.BOLD, TextColor3 = Color3.fromHex("#9fc4f0") })
	K.label(head, "Na Guerra Fria, soviéticos e americanos disputaram cada passo rumo ao espaço. Refaça os marcos dessa corrida no seu Centro Espacial: cada lançamento dá um bônus permanente.", 14, { TextColor3 = Color3.fromHex("#dfe6f2") })
	local bar = K.frame(head, { BackgroundColor3 = Color3.fromHex("#0a1222"), Size = UDim2.new(1, 0, 0, 14) })
	K.corner(bar, 7)
	local fill = K.new("Frame", { BackgroundColor3 = Color3.fromHex("#e9b949"), BorderSizePixel = 0, Size = UDim2.fromScale(stage / n, 1) }, bar)
	K.corner(fill, 7)
	-- soma dos bônus já ganhos
	local tot: { [string]: number } = {}
	for i = 1, stage do
		for k, v in Data.SPACE[i].bonus do
			tot[k] = (tot[k] or 0) + v
		end
	end
	local got = spaceBonusText(tot)
	K.label(head, string.format("<b>%d / %d lançamentos</b>  ·  %s", stage, n, got ~= "" and ("bônus: " .. got) or "nenhum bônus ainda"), 14, { TextColor3 = K.C.gold })
	-- próximo lançamento em destaque
	local nx = Data.SPACE[stage + 1]
	if nx then
		local card = K.card(c, Color3.fromHex("#efe5c8"))
		K.stroke(card, Color3.fromHex("#1f3a5a"), 3, 0)
		K.label(card, "PRÓXIMO LANÇAMENTO  ·  " .. nx.y .. "  ·  " .. SPACE_SIDE[nx.side], 13, { Font = K.BOLD, TextColor3 = Color3.fromHex("#1f3a5a") })
		K.label(card, nx.name, 26, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#2a2418") })
		K.label(card, nx.x, 15, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#4a3e2a") })
		local costRow = K.row(card, 12)
		for _, res in Data.RES do
			local v = nx.cost[res]
			if v then
				local enough = (s.res[res] or 0) >= v
				K.label(costRow, Data.RES_ICON[res] .. " " .. U.fmt(v), 16, { Font = K.BOLD, Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY, TextColor3 = enough and Color3.fromHex("#2a2418") or Color3.fromHex("#b3261e") })
			end
		end
		K.label(card, "Recompensa: <b>" .. spaceBonusText(nx.bonus) .. "</b> para sempre e <b>" .. nx.gems .. " 💎</b>", 15, { TextColor3 = Color3.fromHex("#2e5a1e") })
		local b = K.button(card, "🚀  Lançar " .. nx.name, "blue", function()
			act("spaceLaunch")
		end)
		K.tag("btn:spaceLaunch", b)
		local why = G.spaceCheck(s)
		if why then
			K.disable(b, (G.castle(s) < nx.hq and "🔒 " or "") .. why)
		end
	else
		local done = K.card(c, Color3.fromHex("#2e3326"))
		K.stroke(done, K.C.gold, 1.5, 0.3)
		K.label(done, "🌕  Programa espacial completo! Todos os marcos da corrida foram refeitos.", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
	end
	-- linha do tempo de todos os marcos
	K.label(c, "<b>Marcos da corrida</b>", 16, { Font = K.HEAD, TextColor3 = K.C.khaki })
	for i, m in Data.SPACE do
		local isDone = i <= stage
		local isNext = i == stage + 1
		local row = K.card(c, isDone and Color3.fromHex("#2f3d2a") or (isNext and Color3.fromHex("#22324a") or Color3.fromHex("#2a2a26")))
		if isNext then
			K.stroke(row, Color3.fromHex("#6f9fd8"), 1.5, 0.2)
		end
		local mark = isDone and "✅" or (isNext and "🚀" or "🔒")
		K.label(row, string.format("%s  <b>%s</b>  ·  %s  ·  %s", mark, m.y, m.name, SPACE_SIDE[m.side]), 15, { TextColor3 = isDone and Color3.fromHex("#cfe8b8") or K.C.paper })
		K.label(row, string.format("QG %d  ·  %s", m.hq, spaceBonusText(m.bonus)), 13, { TextColor3 = isDone and Color3.fromHex("#9be37a") or K.C.dim })
	end
end

-- vitrine animada: relíquia nova encontrada para o Museu de Guerra
local relicQueue: { string } = {}
function P.relicReveal(relicId: string)
	local root = rootRef
	local r = Data.RELIC_BY_ID[relicId]
	if not root or not r then
		return
	end
	if root:FindFirstChild("Relicario") then
		table.insert(relicQueue, relicId)
		return
	end
	local rr = Data.RELIC_RARITY[r.rar]
	local col = K.hex(rr.color)
	local eraName = ""
	for _, set in Data.RELIC_SETS do
		if set.era == r.era then
			eraName = set.name
		end
	end
	local ov = K.new("TextButton", { Name = "Relicario", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#0b0d08"), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 70 }, root)
	K.tween(ov, 0.25, { BackgroundTransparency = 0.1 })
	-- cabeçalho
	local head = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 26, TextColor3 = K.C.gold, Text = "🏛️  NOVA RELÍQUIA PARA O MUSEU", ZIndex = 74 }, ov)
	K.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.3 }, head)
	-- lado esquerdo: a vitrine
	local stage = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.3, 0.55), Size = UDim2.fromOffset(250, 300), BackgroundTransparency = 1, ZIndex = 71 }, ov)
	-- facho de luz vindo do teto, na cor da raridade
	local beam = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -40), Size = UDim2.new(0, 0, 0, 280), BackgroundTransparency = 1, ZIndex = 71 }, stage)
	for i = 1, 9 do
		-- faixas mais fracas nas bordas: o facho fica macio dos lados
		local edge = math.abs(i - 5) / 4
		local strip = K.new("Frame", { Position = UDim2.fromScale((i - 1) / 9, 0), Size = UDim2.fromScale(1 / 9 + 0.005, 1), BackgroundColor3 = col:Lerp(Color3.new(1, 1, 1), 0.3), BackgroundTransparency = 0.55 + edge * 0.4, BorderSizePixel = 0, ZIndex = 71 }, beam)
		K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.1), NumberSequenceKeypoint.new(0.85, 0.6), NumberSequenceKeypoint.new(1, 1) }) }, strip)
	end
	K.tween(beam, 0.5, { Size = UDim2.new(0, 190, 0, 280) }, Enum.EasingStyle.Quart)
	-- brilho redondo atrás da peça
	local glow = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 118), Size = UDim2.fromOffset(0, 0), BackgroundColor3 = col, BackgroundTransparency = 0.5, ZIndex = 72 }, stage)
	K.round(glow)
	K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.85) }) }, glow)
	K.tween(glow, 0.6, { Size = UDim2.fromOffset(170, 170) }, Enum.EasingStyle.Back)
	-- pedestal de madeira com placa de latão
	local plinth = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 212), Size = UDim2.fromOffset(200, 74), BackgroundColor3 = Color3.fromHex("#5a3e24"), ZIndex = 73 }, stage)
	K.corner(plinth, 4)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#8a6238"), Color3.fromHex("#3e2a18")) }, plinth)
	local cap = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(1, 16, 0, 10), BackgroundColor3 = Color3.fromHex("#9a7044"), ZIndex = 74 }, plinth)
	K.corner(cap, 3)
	local plate = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(150, 28), BackgroundColor3 = Color3.fromHex("#c9a44a"), Font = Enum.Font.Merriweather, TextSize = 14, TextColor3 = Color3.fromHex("#3a2a10"), Text = r.y, ZIndex = 75 }, plinth)
	K.corner(plate, 3)
	K.stroke(plate, Color3.fromHex("#7a5a20"), 1.5, 0)
	-- caixa de vidro
	local glass = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 202), Size = UDim2.fromOffset(176, 176), BackgroundColor3 = Color3.fromHex("#bfe3f2"), BackgroundTransparency = 0.82, ZIndex = 74 }, stage)
	K.corner(glass, 4)
	K.stroke(glass, Color3.fromHex("#e8f8ff"), 2, 0.25)
	-- reflexo diagonal no vidro
	local shine = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.3, 0.4), Size = UDim2.new(0, 22, 1.4, 0), Rotation = 28, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 76 }, glass)
	K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) }) }, shine)
	glass.ClipsDescendants = true
	K.tween(shine, 1.4, { Position = UDim2.fromScale(0.85, 0.4) }, Enum.EasingStyle.Sine)
	-- a peça desce e gira para dentro da vitrine
	local item = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(120, 120), BackgroundTransparency = 1, Text = r.ic, TextSize = 92, Rotation = -18, ZIndex = 75 }, glass)
	K.tween(item, 0.7, { Rotation = 0 }, Enum.EasingStyle.Back)
	K.pop(item, 0.2, 0.6)
	-- faíscas da raridade
	for i = 1, 4 + r.rar * 3 do
		local a = i / (4 + r.rar * 3) * math.pi * 2
		local sp = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 118), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Text = "✦", TextSize = 14 + (i % 3) * 5, TextColor3 = col:Lerp(Color3.new(1, 1, 1), 0.45), ZIndex = 77 }, stage)
		local rad = 96 + (i % 2) * 22
		K.tween(sp, 0.8, { Position = UDim2.new(0.5, math.cos(a) * rad, 0, 118 + math.sin(a) * rad * 0.8), TextTransparency = 0.15 }, Enum.EasingStyle.Quart)
	end
	-- lado direito: a ficha do museu
	local info = K.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.52, 0, 0.55, 0), Size = UDim2.new(0.42, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromHex("#efe5c8"), ZIndex = 72 }, ov)
	K.corner(info, 8)
	K.stroke(info, col, 3, 0)
	K.new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14) }, info)
	K.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, info)
	local function line(txt: string, size: number, color: Color3, font: Enum.Font, order: number)
		return K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Font = font, TextSize = size, TextColor3 = color, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, Text = txt, LayoutOrder = order, ZIndex = 73 }, info)
	end
	line(string.format('<font color="%s">%s</font>  ·  %s', rr.color, string.upper(rr.name), eraName), 14, Color3.fromHex("#6a5a3a"), K.BOLD, 1)
	line(r.name, 26, Color3.fromHex("#2a2418"), Enum.Font.Merriweather, 2)
	K.new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.fromHex("#b8a47a"), BorderSizePixel = 0, LayoutOrder = 3, ZIndex = 73 }, info)
	line(r.text, 16, Color3.fromHex("#4a3e2a"), Enum.Font.Merriweather, 4)
	line(string.format("<b>Bônus permanente:</b> +%s %s (sobe até o nível %d com fragmentos 🧩)", pct(rr.per), Data.RELIC_KEY_NAME[r.key], Data.RELIC_MAX), 14, Color3.fromHex("#3e5a2a"), K.BOLD, 5)
	info.Position = UDim2.new(1.1, 0, 0.55, 0)
	K.tween(info, 0.45, { Position = UDim2.new(0.52, 0, 0.55, 0) }, Enum.EasingStyle.Quart)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = K.BODY, TextSize = 14, TextColor3 = K.C.khaki, Text = "Toque para guardar no Museu", TextTransparency = 0.2, ZIndex = 74 }, ov)
	if P.hooks.onReveal then
		P.hooks.onReveal(r.rar)
	end
	local closing = false
	ov.Activated:Connect(function()
		if closing then
			return
		end
		closing = true
		K.tween(ov, 0.2, { BackgroundTransparency = 1 })
		K.tween(K.scale(stage), 0.2, { Scale = 0 })
		K.tween(info, 0.2, { Position = UDim2.new(1.1, 0, 0.55, 0) })
		task.delay(0.22, function()
			ov:Destroy()
			local nxt = table.remove(relicQueue, 1)
			if nxt then
				P.relicReveal(nxt)
			end
		end)
	end)
end

function P.recruitPanel(c, s, st)
	if P.hooks.featBanner then
		P.hooks.featBanner(c, s, st)
	end
	local odds = {}
	for _, o in Data.RECRUIT_ODDS do
		table.insert(odds, string.format('<font color="%s">%s %d%%</font>', Data.RARITY[o.rarity].color, Data.RARITY[o.rarity].name, math.floor(o.p * 100 + 0.5)))
	end
	K.label(c, "<b>Chances por recrutamento:</b> " .. table.concat(odds, " · "), 15)
	K.label(c, "Cópias repetidas viram insígnias para subir estrelas. T. E. Lawrence não sai aqui (exclusivo VIP).", 13, { TextColor3 = K.C.khaki })
	if st.last then
		local h = Data.heroById(st.last.hero)
		local card = K.card(c, K.C.olive3)
		local pic = K.new("Frame", { Size = UDim2.fromOffset(110, 110), BackgroundTransparency = 1, LayoutOrder = 0 }, card)
		Portrait.make(pic, h.id)
		K.label(card, string.format('<font color="%s"><b>%s</b></font> · %s', Data.RARITY[h.rarity].color, h.name, Data.RARITY[h.rarity].name), 18)
		K.label(card, st.last.dup and ("Repetido: +" .. st.last.medals .. " insígnias") or "Novo comandante recrutado!", 14, { TextColor3 = K.C.gold })
	end
	local function go(how)
		local ok, res = Net.act("recruit", { how = how })
		if ok and res then
			st.last = res
			P.reveal(res.hero, res.dup, res.medals)
		end
		P.refresh()
	end
	local left = s.recruitFree - G.now()
	local b1 = K.tag("btn:recruit-free", K.button(c, left <= 0 and "Recrutar grátis" or ("Grátis em " .. U.fmtTime(left)), "green", function()
		go("free")
	end))
	if left > 0 then
		K.disable(b1)
	end
	local tokens = s.items.token or 0
	local b2 = K.button(c, "Usar Ordem de Convocação (" .. tokens .. ")", "gold", function()
		go("token")
	end)
	if tokens <= 0 then
		K.disable(b2)
	end
	K.button(c, "Recrutar por 💎 " .. Data.RECRUIT_GEMS, "gem", function()
		go("gems")
	end)
end

-- ======================================================================
-- Itens
-- ======================================================================
local function sortedItems()
	local keys = {}
	for k in Data.ITEMS do
		table.insert(keys, k)
	end
	table.sort(keys, function(a, b)
		return Data.ITEMS[a].order < Data.ITEMS[b].order
	end)
	return keys
end
function P.itemsPanel(c, s, st)
	st.tab = st.tab or "inv"
	local tabs = K.row(c, 8)
	K.button(tabs, "Inventário", st.tab == "inv" and "gold" or "ghost", function()
		st.tab = "inv"
		P.refresh()
	end)
	K.button(tabs, "Loja (💎)", st.tab == "shop" and "gold" or "ghost", function()
		st.tab = "shop"
		P.refresh()
	end)
	K.tag("btn:merchant", K.button(tabs, "🛒 Mercador", st.tab == "merchant" and "gold" or "ghost", function()
		st.tab = "merchant"
		P.refresh()
	end))
	if st.tab == "merchant" then
		P.merchantBlock(c, s)
		return
	end
	K.label(c, "Você tem 💎 <b>" .. U.fmt(s.gems) .. "</b> Diamantes", 15)
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.25, -7, 0, 168), CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	local shown = 0
	for i, k in sortedItems() do
		local it = Data.ITEMS[k]
		local n = s.items[k] or 0
		if st.tab == "shop" or n > 0 then
			shown += 1
			local card = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = K.C.olive2 }, grid)
			K.corner(card, 10)
			K.stroke(card, Color3.fromHex("#4a5238"), 1, 0)
			local icon = K.icon(card, K.itemIcon(it), 60, K.itemTheme(it), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5) }, { shape = "tile", z = 2 })
			local cap = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 4), Size = UDim2.new(1, 8, 0, 16), BackgroundColor3 = Color3.fromHex("#0b111d"), BackgroundTransparency = 0.1, Font = K.BOLD, TextSize = 11, TextScaled = true, TextColor3 = K.C.gold, Text = K.shortItem(it), ZIndex = 8 }, icon)
			K.new("UITextSizeConstraint", { MaxTextSize = 11, MinTextSize = 7 }, cap)
			K.corner(cap, 8)
			K.stroke(cap, K.C.gold, 1, 0.45)
			if st.tab == "inv" then
				local badge = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = K.C.red, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, Text = "×" .. U.fmt(n), ZIndex = 4 }, card)
				K.corner(badge, 8)
				K.pad(badge, 6, 0)
			end
			K.new("TextLabel", { Position = UDim2.fromOffset(6, 70), Size = UDim2.new(1, -12, 0, 34), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, TextWrapped = true, Text = it.name, ZIndex = 2 }, card)
			local function btn(text: string, style: string, y: number, w: number, x: number, f: () -> ()): GuiButton
				return K.button(card, text, style, f, { Position = UDim2.new(x, x > 0 and 3 or 6, 1, y), Size = UDim2.new(w, -9, 0, 28), AutomaticSize = Enum.AutomaticSize.None, TextSize = 13 })
			end
			if st.tab == "shop" then
				btn("💎 " .. it.price, "gem", -62, 1, 0, function()
					act("buyItem", { item = k, n = 1 })
				end)
				local b10 = btn("×10 · 💎 " .. it.price * 10, "gem", -32, 1, 0, function()
					act("buyItem", { item = k, n = 10 })
				end)
				if s.gems < it.price * 10 then
					K.disable(b10)
				end
			elseif it.kind == "res" or it.kind == "shield" or it.kind == "tpr" then
				btn(it.kind == "tpr" and "🎲 Usar" or "Usar", "gold", -34, it.kind == "res" and n >= 10 and 0.5 or 1, 0, function()
					act("useItem", { item = k, n = 1 })
				end)
				if it.kind == "res" and n >= 10 then
					btn("Usar 10", "gold", -34, 0.5, 0.5, function()
						act("useItem", { item = k, n = 10 })
					end)
				end
			elseif it.kind == "boost" then
				-- Ordens de Ataque/Defesa: +20% por 4 h, somam até 7 dias; mostra quanto ainda resta
				local left = G.boostLeft and G.boostLeft(s, it.stat) or 0
				if left > 0 then
					local tl = K.new("TextLabel", { AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromHex("#2a6a32"),
						Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, Text = "Ativa · " .. U.fmtTime(left), ZIndex = 4 }, card)
					K.corner(tl, 7)
					K.pad(tl, 5, 0)
				end
				local ub = btn("📯 Usar", "gold", -34, 1, 0, function()
					act("useItem", { item = k, n = 1 })
				end)
				K.tag("btn:use-" .. k, ub)
				if left + (it.sec or 0) > ((G.Premium and G.Premium.BOOST_MAX) or 7 * 86400) then
					K.disable(ub, "Máximo 7 dias")
				end
			else
				K.new("TextLabel", { Position = UDim2.new(0, 6, 1, -50), Size = UDim2.new(1, -12, 0, 44), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextColor3 = K.C.khaki, TextWrapped = true, ZIndex = 2,
					Text = it.kind == "speed" and "Use nas filas (botão Acelerar)" or (it.kind == "xp" and "Use na ficha do comandante" or (it.kind == "tp" and "Toque num lugar livre do mapa-múndi" or (it.kind == "merit" and "Use para despertar um comandante (ficha do comandante)" or "Use no recrutamento"))) }, card)
			end
		end
	end
	if shown == 0 then
		K.label(c, "Inventário vazio. Itens vêm de missões, baús, eventos e da loja.", 15)
	end
end

-- Mercador Itinerante: 6 ofertas com desconto, renovação paga
function P.merchantBlock(c, s)
	local deals = G.merchantDeals(s)
	local head = K.frame(c, { Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(head, 12)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#5a3a22"), Color3.fromHex("#1c2015")) }, head)
	K.stroke(head, K.C.gold, 1.5, 0.35)
	-- carroça do mercador desenhada com emojis grandes
	K.icon(head, "🧳", 76, "economy", { Position = UDim2.fromOffset(12, 9) })
	local info = K.frame(head, { Position = UDim2.fromOffset(100, 10), Size = UDim2.new(1, -330, 1, -20), BackgroundTransparency = 1 })
	K.list(info, 2)
	K.label(info, "<b>Mercador Itinerante</b>", 22, { Font = K.HEAD, TextColor3 = K.C.gold })
	local left = 86400 - (G.now() % 86400)
	K.label(info, "Ofertas novas em " .. U.fmtTime(left) .. " · cada oferta pode ser comprada uma vez", 13, { TextColor3 = K.C.paper })
	K.label(info, "🪙 " .. U.fmt(s.res.gold) .. "   💎 " .. U.fmt(s.gems), 14, { TextColor3 = K.C.khaki })
	local refLeft = G.merchantRefreshLeft(s)
	local rb = K.tag("btn:merchant-refresh", K.button(head, refLeft > 0 and ("🔄 Renovar · 💎 " .. Data.MERCHANT_REFRESH_GEMS .. " (" .. refLeft .. ")") or "Renovações esgotadas", "ghost", function()
		act("merchantRefresh", {})
	end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(210, 42), TextSize = 14 }))
	if refLeft <= 0 then
		K.disable(rb)
	elseif s.gems < Data.MERCHANT_REFRESH_GEMS then
		K.disable(rb, "💎 insuficientes")
	end
	local grid = gridOf(c, 3, 150, 10)
	for i, d in deals do
		local it = Data.ITEMS[d.k]
		local got = s.merchant and s.merchant.bought[tostring(i)]
		local gem = d.cur == "gems"
		local card = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = Color3.new(1, 1, 1) }, grid)
		K.corner(card, 12)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(gem and Color3.fromHex("#2f4a5e") or Color3.fromHex("#4a4026"), Color3.fromHex("#1c2015")) }, card)
		K.stroke(card, gem and K.C.gem or K.C.gold, 1.2, 0.45)
		local icon = K.icon(card, K.itemIcon(it), 64, K.itemTheme(it), { Position = UDim2.fromOffset(12, 12) }, { shape = "tile" })
		local cnt = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 2, 1, 2), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = K.C.red, Text = "×" .. d.n, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, ZIndex = 9 }, icon)
		K.corner(cnt, 6)
		K.pad(cnt, 5, 0)
		local nm = K.new("TextLabel", { Position = UDim2.fromOffset(86, 12), Size = UDim2.new(1, -96, 0, 40), BackgroundTransparency = 1, Text = it.name, Font = K.BOLD, TextScaled = true, TextColor3 = K.C.paper, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, card)
		K.new("UITextSizeConstraint", { MaxTextSize = 14 }, nm)
		local off = K.new("TextLabel", { Position = UDim2.fromOffset(86, 54), Size = UDim2.fromOffset(64, 22), BackgroundColor3 = K.C.green, Text = "-" .. d.off .. "%", Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper, Rotation = -3 }, card)
		K.corner(off, 6)
		local full = math.floor(Data.ITEMS[d.k].price * d.n * (gem and 1 or Data.MERCHANT_GOLD_PER_GEM) + 0.5)
		K.new("TextLabel", { Position = UDim2.fromOffset(158, 54), Size = UDim2.new(1, -166, 0, 22), BackgroundTransparency = 1, Text = "<s>" .. (gem and "💎 " or "🪙 ") .. U.fmt(full) .. "</s>", RichText = true, Font = K.BODY, TextSize = 13, TextColor3 = K.C.dim, TextXAlignment = Enum.TextXAlignment.Left }, card)
		local afford = gem and s.gems >= d.price or (not gem and s.res.gold >= d.price)
		local b = K.button(card, got and "Comprado ✔" or ((gem and "💎 " or "🪙 ") .. U.fmt(d.price)), got and "ghost" or (gem and "gem" or "gold"), function()
			act("merchantBuy", { i = i })
		end, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -24, 0, 40), AutomaticSize = Enum.AutomaticSize.None, TextSize = 17 })
		K.tag("btn:merchant-" .. i, b)
		if got then
			K.disable(b)
			card.BackgroundTransparency = 0.4
		elseif not afford then
			K.disable(b, (gem and "💎 " or "🪙 ") .. U.fmt(d.price) .. " · falta")
		end
	end
end

-- ======================================================================
-- Relatórios, missões, aliança
-- ======================================================================
-- relatórios: faixa colorida (vitória verde, derrota vermelha, espionagem azul), placar das tropas com
-- barras de quem sobrou, linhas com ícone e os espólios em quadradinhos
local REPORT_LOOK = {
	win = { "#2f8a3a", "🏆", "VITÓRIA" },
	lose = { "#b8322a", "💥", "DERROTA" },
	scout = { "#3d6db0", "🔭", "ESPIONAGEM" },
}
-- ícone de cada linha do relatório pelo começo do texto (as linhas vêm prontas do servidor)
local LINE_ICON = {
	{ "Suas perdas", "💀" }, { "Inimigo", "⚔️" }, { "Defensor", "🛡️" }, { "Comandante", "🎖️" }, { "XP", "📘" }, { "Item", "🎁" },
	{ "Rodadas", "🔁" }, { "Dano", "💥" }, { "Recursos", "💰" }, { "Tropas", "🪖" }, { "Avaliação", "📋" }, { "Espião", "🕵️" },
	{ "Marcha", "🚚" }, { "Ataques restantes", "⏳" },
}
local function lineIcon(l: string): string
	for _, e in LINE_ICON do
		if string.sub(l, 1, #e[1]) == e[1] then
			return e[2]
		end
	end
	return "▪"
end
-- uma fileira do placar: retrato (ou emoji), nome, barra de quem sobrou e as baixas
local function reportSide(parent: Instance, heroId: string?, icon: string, name: string, start: number, left: number, color: string, order: number)
	local row = K.new("Frame", { Name = "Lado", Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Color3.fromHex("#08101e"), BackgroundTransparency = 0.35, LayoutOrder = order }, parent)
	K.corner(row, 8)
	local pic = K.new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = WHITE }, row)
	K.gold(pic, 135)
	K.corner(pic, 8)
	local inner = K.new("Frame", { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundColor3 = Color3.fromHex("#1d3050") }, pic)
	K.corner(inner, 6)
	if heroId and Data.heroById(heroId) then
		Portrait.make(inner, heroId)
	else
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = icon, TextSize = 20 }, inner)
	end
	local nm = K.new("TextLabel", { Position = UDim2.fromOffset(48, 3), Size = UDim2.new(0.55, -48, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = name }, row)
	nm.TextStrokeTransparency = 0.6
	K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 3), Size = UDim2.new(0.45, -8, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, RichText = true,
		TextColor3 = K.C.khaki, Text = U.fmt(left) .. " / " .. U.fmt(start) .. (start > left and (' <font color="#ff8a7a">−' .. U.fmt(start - left) .. "</font>") or "") }, row)
	local bg = K.new("Frame", { Position = UDim2.fromOffset(48, 25), Size = UDim2.new(1, -56, 0, 11), BackgroundColor3 = Color3.fromHex("#3a1410") }, row)
	K.corner(bg, 6)
	K.new("UIStroke", { Color = Color3.fromHex("#c8922e"), Thickness = 1, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, bg)
	local fg = K.new("Frame", { Size = UDim2.new(math.clamp(left / math.max(1, start), 0, 1), 0, 1, 0), BackgroundColor3 = Color3.fromHex(color) }, bg)
	K.corner(fg, 6)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(150, 150, 150)) }, fg)
	return row
end
-- ---------- combate: fúria, habilidades, cerco e feridos (relatório e replay) ----------
local RAGE_MAX = 1000
-- soma os números de uma lista de tropas ("60 Fuzileiro, 30 Obuseiro" ou "nenhuma")
local function sumTroopText(txt: string): number
	-- só o número no começo de cada item (o "1" de "T1" não conta; "1.234" vale mil duzentos e trinta e quatro)
	local n = 0
	for item in string.gmatch(txt, "[^,]+") do
		local d = string.match(item, "^%s*([%d%.]+)")
		if d then
			n += tonumber((string.gsub(d, "%.", ""))) or 0
		end
	end
	return n
end
-- feridos e mortos do seu lado, lidos das linhas prontas do relatório
local function reportCasualties(r): (number?, number?)
	for _, l in r.lines or {} do
		if type(l) == "string" then
			local dead, wounded = string.match(l, "^Suas perdas: (.-) mortos, (.-) feridos")
			if dead and wounded then
				return sumTroopText(wounded), sumTroopText(dead)
			end
			local w = string.match(l, "^Seus feridos: (.*)$")
			if w then
				local over = tonumber(string.match(w, "%((%d+) morreram") or "0") or 0
				local list = string.gsub(w, "%s*%(.*$", "")
				return sumTroopText(list), over
			end
		end
	end
	return nil, nil
end
P.reportCasualties = reportCasualties
-- habilidades da batalha agrupadas por lado e nome: { side, name, hero, n, dmg, vice }
local function skillSummary(r): { any }
	local out, by = {}, {}
	for _, e in (type(r.ev) == "table" and r.ev or {}) do
		if type(e) == "table" and e.kind == "skill" and type(e.name) == "string" then
			local key = tostring(e.side) .. ":" .. e.name
			local x = by[key]
			if not x then
				x = { side = e.side, name = e.name, hero = e.hero, n = 0, dmg = 0, vice = e.vice == true, round = e.round }
				by[key] = x
				table.insert(out, x)
			end
			x.n += 1
			x.dmg += tonumber(e.dmg) or 0
		end
	end
	return out
end
local function siegeOf(r): number?
	for _, e in (type(r.ev) == "table" and r.ev or {}) do
		if type(e) == "table" and e.kind == "siege" then
			return tonumber(e.pct)
		end
	end
	return nil
end
P.skillSummary, P.siegeOf = skillSummary, siegeOf
-- faixa de fúria rodada a rodada: colunas sobem até a habilidade (coluna dourada) e zeram
local function rageLane(parent: Instance, tl, idx: number, flagSide: number, color: string, label: string, order: number)
	local lane = K.new("Frame", { Name = "Furia", Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = order }, parent)
	K.new("TextLabel", { Size = UDim2.fromOffset(60, 18), BackgroundTransparency = 1, Text = label, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left }, lane)
	local bg = K.new("Frame", { Position = UDim2.fromOffset(62, 1), Size = UDim2.new(1, -62, 1, -2), BackgroundColor3 = Color3.fromHex("#08101e"), BackgroundTransparency = 0.2, ClipsDescendants = true }, lane)
	K.corner(bg, 4)
	local n = #tl - 1
	for i = 2, #tl do
		local e = tl[i]
		local rage = tonumber(e[idx]) or 0
		local fired = (tonumber(e[3]) or 0) == flagSide or (tonumber(e[3]) or 0) == 3
		local h = fired and 1 or math.clamp(rage / RAGE_MAX, 0.06, 1)
		local col = K.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((i - 2) / n, 1, 1, 0), Size = UDim2.new(1 / n, -2, h, 0), BorderSizePixel = 0,
			BackgroundColor3 = fired and Color3.fromHex("#ffd76a") or Color3.fromHex(color), BackgroundTransparency = fired and 0 or 0.25 }, bg)
		if fired then
			K.new("UIStroke", { Color = Color3.fromHex("#fff6c8"), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, col)
		end
	end
	return lane
end
-- quadro de combate do relatório: cerco, feridos x mortos, habilidades e fúria dos dois lados
local function battleStrip(parent: Instance, r)
	local tl = r.tl
	local mine = r.swap and 2 or 1
	local wounded, dead = reportCasualties(r)
	local siege = siegeOf(r)
	local skills = skillSummary(r)
	local hasRage = type(tl) == "table" and #tl > 1 and type(tl[1]) == "table" and tl[1][4] ~= nil
	if not wounded and not siege and #skills == 0 and not hasRage then
		return
	end
	local box = K.new("Frame", { Name = "Combate", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromHex("#08101e"), BackgroundTransparency = 0.45, LayoutOrder = 5 }, parent)
	K.corner(box, 8)
	K.pad(box, 6, 5)
	K.list(box, 4)
	local pills = K.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1 }, box)
	local pl = K.list(pills, 5, true)
	pl.Wraps = true
	if siege then
		K.pill(pills, (mine == 1 and "Cerco +" or "Cerco inimigo +") .. siege .. "%", mine == 1 and "#6a4c12" or "#7a2a22", "🏰")
	end
	if wounded then
		K.pill(pills, "Feridos: " .. U.fmt(wounded), "#1f5a3a", "🩹")
		K.pill(pills, "Mortos: " .. U.fmt(dead or 0), "#5a1f1a", "💀")
	end
	for _, x in skills do
		local me = x.side == mine
		K.pill(pills, x.name .. (x.n > 1 and (" ×" .. x.n) or "") .. ' <font color="#ffb0a0">−' .. U.fmt(x.dmg) .. "</font>", me and "#1d4a7a" or "#6a2220", "⚡")
	end
	if hasRage then
		rageLane(box, tl, 3 + mine, mine, "#e0922a", "⚡ Você", 2)
		rageLane(box, tl, 3 + (3 - mine), 3 - mine, "#c8483a", "⚡ Inimigo", 3)
	end
end

function P.reportsPanel(c, s)
	if (s.unread or 0) > 0 then
		task.spawn(Net.act, "readReports", {})
	end
	if #s.reports == 0 then
		local e = K.card(c, Color3.fromHex("#1e3152"))
		K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Text = "📜", TextSize = 44, LayoutOrder = 1 }, e)
		K.label(e, "Nenhum relatório ainda. Ataque inimigos no mapa!", 15, { TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 2 })
		return
	end
	-- resumo no topo: vitórias e derrotas guardadas
	local wins, losses = 0, 0
	for _, r in s.reports do
		if not r.scout then
			if r.win then
				wins += 1
			else
				losses += 1
			end
		end
	end
	local sum = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24) })
	K.list(sum, 6, true)
	K.pill(sum, string.format("Vitórias: %d", wins), "#2a6a32", "🏆")
	K.pill(sum, string.format("Derrotas: %d", losses), "#7a2a22", "💥")
	K.pill(sum, string.format("Relatórios: %d", #s.reports), "#25406a", "📜")
	for _, r in s.reports do
		local kind = r.scout and "scout" or (r.win and "win" or "lose")
		local look = REPORT_LOOK[kind]
		local col = Color3.fromHex(look[1])
		local hasReplay = r.tl and #r.tl > 1
		local card = K.frame(c, { Name = "Relatorio", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE })
		K.corner(card, 12)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#1c2d4c"), Color3.fromHex("#0e1729")) }, card)
		K.new("UIStroke", { Name = "Borda", Color = col:Lerp(WHITE, 0.25), Thickness = 1.6, Transparency = 0.15, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		K.list(card, 0)
		-- faixa colorida: medalhão, resultado e alvo; à direita o tempo e "Ver batalha"
		local band = K.new("Frame", { Name = "Faixa", Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = WHITE, LayoutOrder = 1 }, card)
		K.corner(band, 12)
		K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, col:Lerp(WHITE, 0.12)), ColorSequenceKeypoint.new(0.55, col:Lerp(BLACK, 0.2)), ColorSequenceKeypoint.new(1, col:Lerp(Color3.fromHex("#0e1729"), 0.75)),
		}) }, band)
		K.gloss(band, 0.4, 0.75, 2)
		local _, core = K.medallion(band, 46, look[1], { Position = UDim2.fromOffset(6, 3), ZIndex = 3 })
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = look[2], TextSize = 22, ZIndex = 4 }, core)
		local rw = hasReplay and 166 or 12
		K.new("TextLabel", { Position = UDim2.fromOffset(60, 3), Size = UDim2.new(1, -60 - rw - 110, 0, 26), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 22, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
			TextStrokeColor3 = col:Lerp(BLACK, 0.6), TextStrokeTransparency = 0.1, Text = look[3], ZIndex = 3 }, band)
		local title = string.gsub(string.gsub(string.gsub(r.title, "^Vitória · ", ""), "^Derrota · ", ""), "^Espionagem · ", "")
		K.new("TextLabel", { Position = UDim2.fromOffset(60, 28), Size = UDim2.new(1, -60 - rw, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = Color3.fromHex("#fff4d6"), TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, TextStrokeColor3 = Color3.fromHex("#05080f"), TextStrokeTransparency = 0.4, Text = title, ZIndex = 3 }, band)
		local tp = K.pill(band, "há " .. U.fmtTime(G.now() - r.t), "#0e1729", "🕑", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -rw, 0, 6), ZIndex = 3 })
		Fx.lift(tp, 3)
		if hasReplay then
			K.tag("btn:replay", K.button(band, "▶ Ver batalha", "blue", function()
				P.replay(r)
			end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(150, 38), AutomaticSize = Enum.AutomaticSize.None, ZIndex = 3 }))
		end
		-- corpo: placar e linhas à esquerda, espólios à direita
		local body = K.new("Frame", { Name = "Corpo", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2 }, card)
		K.pad(body, 10, 8)
		local bl = K.list(body, 10, true)
		bl.VerticalAlignment = Enum.VerticalAlignment.Top
		local battle = not r.scout
		local left = K.new("Frame", { Size = UDim2.new(battle and 0.6 or 1, battle and -5 or 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1 }, body)
		K.list(left, 4)
		if hasReplay then
			local tl = r.tl
			local mi, fi = r.swap and 2 or 1, r.swap and 1 or 2
			reportSide(left, r.me, "🪖", "Você", tl[1][mi], tl[#tl][mi], "#5cb847", 1)
			reportSide(left, r.foeHero, "☠️", tostring(r.foe or "Inimigo"), tl[1][fi], tl[#tl][fi], "#e44c3e", 2)
		end
		if not r.scout then
			battleStrip(left, r)
		end
		for i, l in r.lines do
			local lr = K.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 10 + i }, left)
			K.list(lr, 2, true).VerticalAlignment = Enum.VerticalAlignment.Top
			K.new("TextLabel", { Size = UDim2.fromOffset(20, 18), BackgroundTransparency = 1, Text = lineIcon(l), TextSize = 12, TextColor3 = K.C.gold, LayoutOrder = 1 }, lr)
			K.new("TextLabel", { LayoutOrder = 2, Size = UDim2.new(1, -22, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = l, Font = K.BODY, TextSize = 13,
				TextColor3 = K.C.khaki, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, RichText = true }, lr)
		end
		if battle then
			local right = K.new("Frame", { Name = "Espolios", Size = UDim2.new(0.4, -5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE, LayoutOrder = 2 }, body)
			K.corner(right, 10)
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#4a3518"), Color3.fromHex("#1e160c")) }, right)
			K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 1.2, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, right)
			K.pad(right, 8, 6)
			K.list(right, 4)
			K.label(right, "💰 <b>Espólios</b>", 14, { TextColor3 = K.C.gold })
			if r.loot and next(r.loot) then
				K.rewardTiles(right, r.loot, 50)
			else
				K.label(right, "Sem espólios desta vez.", 12, { TextColor3 = K.C.dim })
			end
		end
	end
end

-- replay animado: barras dos dois exércitos caindo rodada a rodada
-- campo de batalha 3D do replay (ViewportFrame): o cenário, as tropas e os comandantes vêm do módulo Battlefield
local function battlefield(parent: Instance, meId: string?, foeId: string?, mixes: { any }?, viceId: string?)
	local vpf = K.new("ViewportFrame", { Name = "Campo3D", Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -150), BackgroundColor3 = Color3.new(1, 1, 1), Ambient = Color3.fromHex("#a2a2a2"), LightColor = Color3.fromHex("#fff4dc"), LightDirection = Vector3.new(-0.6, -1, -0.5), ZIndex = 71 }, parent) :: ViewportFrame
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#62b4f0"), Color3.fromHex("#cfeeff")) }, vpf)
	local wm = K.new("WorldModel", {}, vpf)
	local ok, F = pcall(Battlefield.build, wm, { me = meId, foe = foeId, mixes = mixes, vice = viceId })
	if not ok or not F then
		vpf:Destroy()
		return nil
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 34
	cam.CFrame = F.cam(0)
	cam.Parent = vpf
	vpf.CurrentCamera = cam
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		if not vpf.Parent or not parent.Parent then
			conn:Disconnect()
			return
		end
		cam.CFrame = F.cam(os.clock() - t0)
	end)
	function F.stop()
		conn:Disconnect()
	end
	return F
end

function P.replay(r)
	local root = rootRef
	if not root or not r.tl or #r.tl < 2 then
		return
	end
	local old = root:FindFirstChild("Replay")
	if old then
		old:Destroy()
	end
	local tl = r.tl
	local mi, fi = r.swap and 2 or 1, r.swap and 1 or 2
	local total = { me = math.max(1, tl[1][mi]), foe = math.max(1, tl[1][fi]) }
	local ov = K.new("TextButton", { Name = "Replay", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#0d0f0a"), BackgroundTransparency = 0.1, Text = "", AutoButtonColor = false, ZIndex = 70 }, root)
	local roundL = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(300, 36), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 28, TextColor3 = K.C.khaki, Text = "Preparando…", ZIndex = 72 }, ov)
	K.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.3 }, roundL)
	-- campo de batalha 3D: os dois comandantes e suas tropas, que somem conforme as baixas
	local field = battlefield(ov, r.me, r.foeHero, r.mix and (r.swap and { r.mix[2], r.mix[1] } or r.mix) or nil, (not r.swap) and r.me2 or nil)
	-- fúria guardada no relatório (r.tl[i][4] e [5]); relatórios antigos não têm
	local hasRage = type(tl[1]) == "table" and tl[1][4] ~= nil
	local function side(xs: number, name: string, color: Color3, mirror: boolean)
		local f = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(xs, 0, 1, -36), Size = UDim2.fromOffset(280, 72), BackgroundTransparency = 1, ZIndex = 71 }, ov)
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 17, TextColor3 = K.C.paper, Text = name, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 72 }, f)
		local bg = K.new("Frame", { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = Color3.fromHex("#1b2015"), ZIndex = 72 }, f)
		K.corner(bg, 6)
		K.stroke(bg, Color3.new(0, 0, 0), 1, 0.4)
		local fill = K.new("Frame", { AnchorPoint = Vector2.new(mirror and 1 or 0, 0), Position = UDim2.fromScale(mirror and 1 or 0, 0), Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, ZIndex = 73 }, bg)
		K.corner(fill, 6)
		-- barra de fúria (laranja; brilha em ouro quando a habilidade dispara)
		local rage, rageBg
		if hasRage then
			rageBg = K.new("Frame", { Position = UDim2.fromOffset(mirror and 0 or 0, 46), Size = UDim2.new(1, 0, 0, 7), BackgroundColor3 = Color3.fromHex("#1a1208"), ZIndex = 72 }, f)
			K.corner(rageBg, 4)
			K.stroke(rageBg, Color3.fromHex("#e9b949"), 1, 0.55)
			rage = K.new("Frame", { AnchorPoint = Vector2.new(mirror and 1 or 0, 0), Position = UDim2.fromScale(mirror and 1 or 0, 0), Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromHex("#f0a030"), ZIndex = 73 }, rageBg)
			K.corner(rage, 4)
			K.new("TextLabel", { AnchorPoint = Vector2.new(mirror and 0 or 1, 0.5), Position = UDim2.new(mirror and 0 or 1, mirror and -22 or 22, 0.5, 0), Size = UDim2.fromOffset(18, 14), BackgroundTransparency = 1, Text = "⚡", TextSize = 12, ZIndex = 73 }, rageBg)
		end
		local cnt = K.new("TextLabel", { Position = UDim2.fromOffset(0, hasRage and 54 or 48), Size = UDim2.new(1, 0, 0, hasRage and 18 or 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = hasRage and 15 or 16, TextColor3 = K.C.khaki, Text = "", ZIndex = 72 }, f)
		local fx = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -40), Size = UDim2.fromOffset(220, 30), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 26, TextColor3 = Color3.fromHex("#ff8a7a"), Text = "", ZIndex = 75 }, f)
		K.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.2 }, fx)
		return { fill = fill, cnt = cnt, fx = fx, side = mirror and 2 or 1, rage = rage, f = f }
	end
	local A = side(0.24, "Você", K.C.green, false)
	local B = side(0.76, tostring(r.foe or "Inimigo"), K.C.red, true)
	-- fúria da rodada (0..1000) na barra de cada lado
	local function showRage(sd: any, v: number?, fired: boolean)
		if not sd.rage or not v then
			return
		end
		if fired then
			sd.rage.Size = UDim2.fromScale(1, 1)
			sd.rage.BackgroundColor3 = Color3.fromHex("#ffe28a")
			task.delay(0.12, function()
				if sd.rage.Parent then
					sd.rage.BackgroundColor3 = Color3.fromHex("#f0a030")
					K.tween(sd.rage, 0.15, { Size = UDim2.fromScale(math.clamp(v / RAGE_MAX, 0, 1), 1) })
				end
			end)
		else
			K.tween(sd.rage, 0.2, { Size = UDim2.fromScale(math.clamp(v / RAGE_MAX, 0, 1), 1) })
		end
	end
	-- golpe flutuante da habilidade: "⚡ A Cobra Vai Fumar! −1.234" subindo do lado de quem usou
	local function callout(sd: any, name: string, dmg: number?, k: number)
		-- um golpe novo tira os da rodada anterior do mesmo lado (não empilha)
		if k == 0 then
			for _, old in sd.calls or {} do
				if old.Parent then
					old:Destroy()
				end
			end
			sd.calls = {}
		end
		local t = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -6 - k * 26), Size = UDim2.fromOffset(300, 26), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, RichText = true,
			TextColor3 = Color3.fromHex("#ffd76a"), Text = "⚡ " .. name .. "!" .. ((dmg and dmg > 0) and (' <font color="#ff9a8a">−' .. U.fmt(dmg) .. "</font>") or ""), ZIndex = 76 }, sd.f)
		K.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.15 }, t)
		sd.calls = sd.calls or {}
		table.insert(sd.calls, t)
		K.pop(t, 1.4, 0.25)
		task.delay(0.9, function()
			if t.Parent then
				K.tween(t, 0.5, { Position = UDim2.new(0.5, 0, 0, -36 - k * 26), TextTransparency = 1 })
				task.delay(0.55, function()
					t:Destroy()
				end)
			end
		end)
	end
	-- eventos da batalha por rodada (habilidades) e o cerco
	local evByRound: { [number]: { any } } = {}
	local siegePct: number? = nil
	for _, e in (type(r.ev) == "table" and r.ev or {}) do
		if type(e) == "table" then
			if e.kind == "skill" and type(e.round) == "number" then
				evByRound[e.round] = evByRound[e.round] or {}
				table.insert(evByRound[e.round], e)
			elseif e.kind == "siege" then
				siegePct = tonumber(e.pct)
			end
		end
	end
	local mySide = r.swap and 2 or 1
	if siegePct then
		local sg = K.pill(ov, (mySide == 1 and "Cerco +" or "Cerco inimigo +") .. siegePct .. "% de ataque", mySide == 1 and "#6a4c12" or "#7a2a22", "🏰",
			{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 46), ZIndex = 74 })
		for _, d in sg:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 75
			end
		end
		K.pop(sg, 1.3, 0.3)
	end
	local function show(sd: any, n: number, tot: number, prev: number?)
		K.tween(sd.fill, 0.2, { Size = UDim2.fromScale(math.clamp(n / tot, 0, 1), 1) })
		sd.cnt.Text = U.fmt(n) .. " tropas"
		if field then
			field.setAlive(sd.side, n / tot)
		end
		if prev and prev > n then
			sd.fx.Text = "−" .. U.fmt(prev - n)
			sd.fx.TextTransparency = 0
			sd.fx.Position = UDim2.new(0.5, 0, 0, -40)
			K.tween(sd.fx, 0.5, { Position = UDim2.new(0.5, 0, 0, -70), TextTransparency = 1 })
			if field then
				field.hit(sd.side)
			end
		end
	end
	show(A, tl[1][mi], total.me)
	show(B, tl[1][fi], total.foe)
	local hint = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(300, 20), BackgroundTransparency = 1, Font = K.BODY, TextSize = 14, TextColor3 = K.C.dim, Text = "Toque para pular", ZIndex = 72 }, ov)
	local done, skip = false, false
	local function finish()
		if done then
			return
		end
		done = true
		local last = tl[#tl]
		show(A, last[mi], total.me)
		show(B, last[fi], total.foe)
		roundL.Text = "Rodada " .. (#tl - 1)
		if field then
			field.finish(r.win)
		end
		local res = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(420, 60), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 52,
			TextColor3 = r.win and K.C.gold or Color3.fromHex("#ff8a7a"), Text = r.win and "🏆 VITÓRIA" or "💥 DERROTA", ZIndex = 74 }, ov)
		K.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2.5, Transparency = 0.2 }, res)
		K.pop(res, 1.8, 0.45)
		if hasRage then
			showRage(A, last[3 + mi], false)
			showRage(B, last[3 + fi], false)
		end
		-- feridos (vão para o Hospital) e mortos do seu lado
		local wounded, dead = reportCasualties(r)
		if wounded then
			local cas = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.36, 34), Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, ZIndex = 74 }, ov)
			K.list(cas, 8, true)
			for _, pl in { K.pill(cas, "Feridos: " .. U.fmt(wounded), "#1f5a3a", "🩹"), K.pill(cas, "Mortos: " .. U.fmt(dead or 0), "#5a1f1a", "💀") } do
				pl.ZIndex = 74
				for _, d in pl:GetDescendants() do
					if d:IsA("GuiObject") then
						d.ZIndex = 75
					end
				end
			end
		end
		hint.Text = "Toque para fechar"
		if P.hooks.onReplayEnd then
			P.hooks.onReplayEnd(r.win)
		end
	end
	ov.Activated:Connect(function()
		if not done then
			skip = true
			finish()
		else
			if field then
				field.stop()
			end
			ov:Destroy()
			if r.after then
				r.after()
			end
		end
	end)
	-- "cut-in" de habilidade: o retrato do comandante entra deslizando com o nome do golpe
	local cuts = { me = 0, foe = 0 }
	local function cutIn(isMe: boolean, heroId: string?)
		local h = heroId and Data.heroById(heroId)
		local key = isMe and "me" or "foe"
		if not h or cuts[key] >= 2 then
			return
		end
		cuts[key] += 1
		local y = isMe and 0.31 or 0.57
		local f = K.new("Frame", { Name = "CutIn", AnchorPoint = Vector2.new(isMe and 0 or 1, 0.5), Position = UDim2.new(isMe and -0.6 or 1.6, 0, y, 0), Size = UDim2.fromOffset(440, 100),
			BackgroundColor3 = Color3.fromHex(isMe and "#1f3a5a" or "#5a1f1a"), BorderSizePixel = 0, ZIndex = 76 }, ov)
		K.new("UIGradient", { Rotation = isMe and 0 or 180, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.15), NumberSequenceKeypoint.new(1, 1) }) }, f)
		K.new("Frame", { Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = K.C.gold, BorderSizePixel = 0, ZIndex = 77 }, f)
		K.new("Frame", { Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = K.C.gold, BorderSizePixel = 0, ZIndex = 77 }, f)
		local pic = K.new("Frame", { AnchorPoint = Vector2.new(isMe and 0 or 1, 0), Position = UDim2.new(isMe and 0 or 1, isMe and 10 or -10, 0, 6), Size = UDim2.fromOffset(88, 88), BackgroundTransparency = 1, ZIndex = 78 }, f)
		pcall(Portrait.make, pic, h.id, Data.equippedSkins[h.id])
		local tx = isMe and 108 or 10
		local align = isMe and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
		K.new("TextLabel", { Position = UDim2.fromOffset(tx, 12), Size = UDim2.fromOffset(320, 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.paper, TextXAlignment = align, Text = "⚡ " .. h.name, ZIndex = 78 }, f)
		local nm = K.new("TextLabel", { Position = UDim2.fromOffset(tx, 36), Size = UDim2.fromOffset(320, 44), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 32, TextColor3 = K.C.gold, TextXAlignment = align, Text = h.skill.name, TextScaled = false, ZIndex = 78 }, f)
		K.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.3 }, nm)
		K.tween(f, 0.22, { Position = UDim2.new(isMe and 0 or 1, 0, y, 0) }, Enum.EasingStyle.Back)
		task.delay(0.95, function()
			if f.Parent then
				K.tween(f, 0.2, { Position = UDim2.new(isMe and -0.6 or 1.6, 0, y, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				task.delay(0.25, function()
					f:Destroy()
				end)
			end
		end)
	end
	local step = math.clamp(5 / #tl, 0.12, 0.35)
	task.spawn(function()
		task.wait(0.5)
		for i = 2, #tl do
			if skip or not ov.Parent then
				return
			end
			local e, p = tl[i], tl[i - 1]
			roundL.Text = "Rodada " .. (i - 1)
			show(A, e[mi], total.me, p[mi])
			show(B, e[fi], total.foe, p[fi])
			local sk = e[3] or 0
			local meSkill = r.swap and (sk == 2 or sk == 3) or (sk == 1 or sk == 3)
			local foeSkill = r.swap and (sk == 1 or sk == 3) or (sk == 2 or sk == 3)
			if hasRage then
				showRage(A, e[3 + mi], meSkill)
				showRage(B, e[3 + fi], foeSkill)
			end
			-- nome do golpe e o dano extra (r.ev); sem eventos, o aviso genérico
			local calls = evByRound[i - 1]
			local kA, kB = 0, 0
			for _, ev in calls or {} do
				-- principal e vice na mesma rodada: o segundo golpe fica numa linha logo acima
				local isMe = ev.side == mySide
				callout(isMe and A or B, tostring(ev.name or "Habilidade"), tonumber(ev.dmg), isMe and kA or kB)
				if isMe then
					kA += 1
				else
					kB += 1
				end
			end
			if kA > 0 then
				A.fx.Text = ""
			end
			if kB > 0 then
				B.fx.Text = ""
			end
			if meSkill then
				if kA == 0 then
					A.fx.Text = "⚡ Habilidade!"
					A.fx.TextColor3 = K.C.gold
				end
				cutIn(true, r.me)
			end
			if foeSkill then
				if kB == 0 then
					B.fx.Text = "⚡ Habilidade!"
					B.fx.TextColor3 = K.C.gold
				end
				cutIn(false, r.foeHero)
			end
			if field then
				field.volley(meSkill, foeSkill)
			end
			if P.hooks.onReplayHit then
				P.hooks.onReplayHit()
			end
			task.wait(step)
			A.fx.TextColor3 = Color3.fromHex("#ff8a7a")
			B.fx.TextColor3 = Color3.fromHex("#ff8a7a")
		end
		finish()
	end)
end

function P.questsPanel(c, s)
	local q = Data.QUESTS[s.quest]
	if not q then
		K.label(c, "Você concluiu todas as missões principais! Continue evoluindo, capturando Fortes e avançando na Campanha.", 16)
		return
	end
	local done = q.check(s)
	local card = K.card(c)
	K.label(card, "<b>Missão " .. s.quest .. " de " .. #Data.QUESTS .. "</b>", 15, { TextColor3 = K.C.khaki })
	K.label(card, q.text, 18, { Font = K.HEAD })
	K.rewardTiles(card, q.reward, 56)
	local b = K.tag("btn:claim", K.button(card, done and "Resgatar recompensa" or "Em andamento", done and "green" or "ghost", function()
		local ok = act("claimQuest")
		if ok and s.settings.tutorial and s.quest <= 15 then
			P.close()
		end
	end))
	if not done then
		K.disable(b)
	end
end

function P.alliancePanel(c, s)
	if not s.alliance then
		K.label(c, "Alianças de oficiais NPC ajudam sozinhas a acelerar suas filas e mandam suprimentos. Boas para começar; depois, junte-se a jogadores de verdade.", 14, { TextColor3 = K.C.khaki })
		local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		K.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -7, 0, 176), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		for i, a in Data.ALLIANCES do
			local col = K.emblemColor(a.tag)
			-- cartão nas cores do brasão, com o escudo coroado e o botão de entrar embaixo
			local card = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = WHITE, ClipsDescendants = true }, grid)
			K.corner(card, 12)
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(col:Lerp(Color3.fromHex("#16223a"), 0.45), Color3.fromHex("#0e1729")) }, card)
			K.new("UIStroke", { Color = Color3.fromHex("#d9a843"), Thickness = 1.4, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
			local glow = Fx.glow(card, 120, Color3.fromHex("#fff0b0"):Lerp(col, 0.3), 1, 0.8)
			glow.Position = UDim2.fromOffset(38, 44)
			K.crest(card, a.tag, 52, { Position = UDim2.fromOffset(12, 8), ZIndex = 2 }, { crown = true })
			K.new("TextLabel", { Position = UDim2.fromOffset(74, 10), Size = UDim2.new(1, -82, 0, 44), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextColor3 = Color3.fromHex("#fff4d6"), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
				TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.4, Text = a.name, ZIndex = 2 }, card)
			K.pill(card, "NPC", "#4a5f86", "🎖️", { Position = UDim2.fromOffset(74, 56), ZIndex = 2 })
			K.new("TextLabel", { Position = UDim2.fromOffset(10, 86), Size = UDim2.new(1, -20, 0, 44), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
				Text = a.desc, ZIndex = 2 }, card)
			local b = K.button(card, "Entrar", "gold", function()
				act("joinAlliance", { tag = a.tag })
			end, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -20, 0, 34), AutomaticSize = Enum.AutomaticSize.None, ZIndex = 3 })
			if i == 1 then
				K.tag("btn:join", b)
			end
		end
		return
	end
	local a = U.find(Data.ALLIANCES, function(x)
		return x.tag == s.alliance
	end)
	if a then
		-- faixa da aliança de oficiais: brasão entre raios, nome e descrição
		local col = K.emblemColor(a.tag)
		local head = K.frame(c, { Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = WHITE })
		K.corner(head, 14)
		K.new("UIGradient", { Rotation = 20, Color = ColorSequence.new(col:Lerp(BLACK, 0.1), Color3.fromHex("#0e1729")) }, head)
		K.ornate(head, 14, 12)
		local clip = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true }, head)
		local stage = K.new("Frame", { Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(110, 112), BackgroundTransparency = 1 }, clip)
		Fx.rays(stage, { n = 10, color = Color3.fromHex("#ffe9a8"), len = 230, width = 36, z = 1, alpha = 0.7, period = 26 })
		K.crest(stage, a.tag, 66, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 }, { crown = true })
		K.new("TextLabel", { Position = UDim2.fromOffset(124, 12), Size = UDim2.new(1, -140, 0, 32), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 26, TextColor3 = Color3.fromHex("#fff6dc"), TextXAlignment = Enum.TextXAlignment.Left,
			TextStrokeColor3 = Color3.fromHex("#1a0f04"), TextStrokeTransparency = 0.2, Text = "[" .. a.tag .. "] " .. a.name }, clip)
		K.pill(clip, "NPC", "#4a5f86", "🎖️", { Position = UDim2.fromOffset(124, 46) })
		K.new("TextLabel", { Position = UDim2.fromOffset(124, 72), Size = UDim2.new(1, -140, 0, 40), BackgroundTransparency = 1, Font = K.BODY, TextSize = 14, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
			Text = a.desc }, clip)
	end
	local box = K.card(c, Color3.fromHex("#1e3152"))
	K.label(box, "Ajudas por tarefa: <b>" .. G.maxHelps(s) .. "</b> (melhore a Embaixada e o VIP para mais)", 15)
	if s.giftReady then
		K.glow(K.button(box, "🎁 Resgatar suprimentos da aliança", "green", function()
			act("claimGift")
		end))
	else
		K.label(box, "Próximos suprimentos em " .. U.fmtTime(s.nextGift - G.now()), 14, { TextColor3 = K.C.khaki })
	end
	local row = K.row(c, 8)
	K.button(row, "Pedir ajuda em todas as filas", "blue", function()
		for _, q in G.queues(s) do
			if q.q and not q.q.ask then
				Net.act("askHelp", { kind = q.kind, i = q.i })
			end
		end
		P.refresh()
	end)
	if a then
		K.button(row, "Sair da aliança de oficiais", "red", function()
			act("leaveAlliance")
		end)
	end
end

-- ======================================================================
-- Mapa: objeto, marcha
-- ======================================================================
-- espionagem: sem relatório recente, as tropas do alvo ficam ocultas
local function scoutBlock(c, s, id: number, o, showStash: boolean)
	local it = G.intel(s, id)
	local going = false
	for _, sc in s.scouts or {} do
		if sc.target == id and sc.phase == "out" then
			going = true
		end
	end
	if it then
		K.label(c, "🔍 Espionado há " .. U.fmtTime(math.max(0, G.now() - it.t)) .. ": <b>" .. U.fmt(G.sumTroops(it.troops)) .. "</b> tropas (" .. G.fmtTroops(it.troops) .. ")", 14)
		if it.hero then
			K.label(c, "Defensor: " .. Data.heroById(it.hero.id).name .. " Nv " .. it.hero.lvl .. " " .. string.rep("★", it.hero.stars or 0), 14, { TextColor3 = K.C.khaki })
		end
		if showStash then
			K.label(c, "Recursos à vista: " .. K.rewardText(it.stash), 14)
		end
		if it.verdict then
			K.label(c, "Avaliação: <b>" .. it.verdict .. "</b>", 14, { TextColor3 = K.C.gold })
		end
	else
		K.label(c, "Tropas: <b>?</b> · " .. (showStash and "recursos: <b>?</b> · " or "") .. "envie um batedor para descobrir antes de atacar.", 14, { TextColor3 = K.C.khaki })
	end
	local b = K.tag("btn:scout", K.button(c, going and "Batedor a caminho…" or ("🔍 " .. (it and "Espionar de novo" or "Espionar") .. " · 🪙 " .. U.fmt(G.scoutCost(s))), "blue", function()
		act("scout", { target = id })
	end))
	if going then
		K.disable(b, "A caminho")
	elseif #(s.scouts or {}) >= Data.SCOUT_MAX then
		K.disable(b, "Batedores ocupados")
	end
end

-- Trem Blindado: o chefão do dia (dano do reino, metas pessoais e ranking)
function P.bossBlock(c, s, id: number)
	local b = G.bossReset(s)
	local total = G.bossTotal(s)
	local rk = s.bsRank
	if rk and rk.d == b.day then
		total = math.max(total, rk.total or 0)
	end
	local hpMax = Data.BOSS_GLOBAL_HP
	local down = total >= hpMax
	-- cabeçalho com a barra de vida do trem
	local head = K.card(c, Color3.fromHex("#3a2a20"))
	K.stroke(head, Color3.fromHex("#c0602a"), 2, 0.2)
	K.label(head, down and "<b>💥 O reino derrubou o Trem Blindado de hoje!</b>" or "<b>Chefão do dia</b> · todos os comandantes do reino atacam o mesmo trem e o dano soma", 15, { TextColor3 = Color3.fromHex("#ffd2a8") })
	K.bar(head, 1 - math.min(1, total / hpMax), Color3.fromHex("#d8452c"), 18)
	K.label(head, string.format("Blindagem: <b>%s</b> / %s  ·  dano do reino hoje: %s", U.fmt(math.max(0, hpMax - total)), U.fmt(hpMax), U.fmt(total)), 13, { TextColor3 = K.C.khaki })
	K.label(head, "Um trem novo chega todo dia às 00:00 UTC · próximo em " .. U.fmtTime((b.day + 1) * 86400 - G.now()), 12, { TextColor3 = K.C.dim })
	if down then
		local gb = K.button(head, b.gk and "✔ Prêmio do reino resgatado" or ("🎖️ Prêmio do reino · " .. K.rewardText(Data.BOSS_GLOBAL_REW)), "gold", function()
			act("bossGlobal")
		end)
		K.tag("btn:bossGlobal", gb)
		if b.gk then
			K.disable(gb, "Resgatado")
		elseif b.hits <= 0 then
			K.disable(gb, "Ataque o trem hoje para participar")
		else
			K.glow(gb)
		end
	end
	-- seus ataques
	local left = G.bossHitsLeft(s)
	local me = K.card(c, K.C.olive3)
	K.label(me, string.format("<b>Seu dano hoje: %s</b>  ·  ataques: %d de %d%s", U.fmt(b.dmg), Data.BOSS_HITS - left, Data.BOSS_HITS, (rk and rk.me) and ("  ·  posição #" .. rk.me) or ""), 15)
	K.label(me, "Assaltos curtos de " .. Data.BOSS_ROUNDS .. " rodadas: o trem não morre num ataque só. " .. math.floor((1 - Data.BOSS_DEAD) * 100) .. "% das suas baixas vão para o hospital. Vice-comandante e tropas de nível alto causam mais dano.", 13, { TextColor3 = K.C.khaki })
	local ab = K.button(me, "⚔️ Atacar o trem", "red", function()
		P.open("march", "Ataque ao Trem Blindado", P.marchPanel, id, "attack")
	end)
	K.tag("btn:attack-boss", ab)
	if G.castle(s) < Data.BOSS_HQ then
		K.disable(ab, "Libera no QG " .. Data.BOSS_HQ)
	elseif left <= 0 then
		K.disable(ab, "Volte amanhã")
	end
	-- metas de dano pessoal
	K.h(c, "Metas de dano do dia", 17)
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.2, -7, 0, 150), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, tier in Data.BOSS_TIERS do
		local got = b.got[tostring(i)] == true
		local ready = not got and b.dmg >= tier.pts
		local cell = K.frame(grid, { BackgroundColor3 = ready and Color3.fromHex("#4a3a14") or Color3.fromHex("#2a3122"), LayoutOrder = i })
		K.corner(cell, 10)
		K.stroke(cell, ready and K.C.gold or Color3.new(0, 0, 0), ready and 2 or 1, ready and 0 or 0.6)
		K.pad(cell, 6, 6)
		K.list(cell, 4)
		K.label(cell, (got and "📭" or "🎁") .. " " .. U.fmt(tier.pts), 16, { Font = K.HEAD, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = ready and K.C.gold or K.C.paper })
		K.bar(cell, b.dmg / tier.pts, got and K.C.green or (ready and K.C.gold or Color3.fromHex("#d8452c")), 6)
		K.label(cell, K.rewardText(tier.rew), 12, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.C.khaki })
		local cb = K.button(cell, got and "✔" or "Resgatar", ready and "green" or "ghost", function()
			act("bossClaim", { i = i })
		end, { Size = UDim2.new(1, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.None, TextSize = 13 })
		K.tag("btn:bossClaim" .. i, cb)
		if not ready then
			K.disable(cb, got and "Resgatado" or "Falta dano")
		end
	end
	-- ranking do dia (todos os servidores)
	if rk and rk.d == b.day and #rk.list > 0 then
		K.h(c, "Ranking de dano de hoje", 17)
		for i, e in rk.list do
			if i > 10 then
				break
			end
			local mine = e.uid == s.uid
			local row = K.frame(c, { BackgroundColor3 = mine and Color3.fromHex("#4a3a14") or (i % 2 == 0 and Color3.fromHex("#2a3122") or Color3.fromHex("#313a27")), Size = UDim2.new(1, 0, 0, 30) })
			K.corner(row, 6)
			local medal = ({ "🥇", "🥈", "🥉" })[i] or ("#" .. i)
			K.new("TextLabel", { Position = UDim2.fromOffset(8, 0), Size = UDim2.fromOffset(44, 30), BackgroundTransparency = 1, Font = K.BOLD, TextSize = i <= 3 and 20 or 15, TextColor3 = K.C.khaki, Text = medal }, row)
			K.new("TextLabel", { Position = UDim2.fromOffset(56, 0), Size = UDim2.new(1, -200, 1, 0), BackgroundTransparency = 1, Font = mine and K.BOLD or K.BODY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.C.paper, Text = tostring(e.name) }, row)
			K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.fromOffset(140, 30), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromHex("#ffb08a"), Text = "💥 " .. U.fmt(e.pts) }, row)
		end
	end
end

function P.objPanel(c, s, st, id: number)
	local o = G.objAt(s, id)
	if not o then
		K.label(c, "Este alvo não está mais aqui.", 15)
		return
	end
	local h = s.world.home
	local dist = math.sqrt((o.x - h.x) ^ 2 + (o.y - h.y) ^ 2)
	-- o alvo em 3D, girando (cópia do modelo do mapa)
	if P.hooks.objModel then
		worldPreview(c, "obj:" .. id .. ":" .. tostring(o.lvl), P.hooks.objModel(id), 170)
	end
	K.label(c, string.format("Coordenadas %d, %d · distância %.0f", o.x, o.y, dist), 13, { TextColor3 = K.C.khaki })
	if o.k == "node" then
		P.retitle(Data.NODE[o.res].name .. " Nv " .. o.lvl)
		K.label(c, Data.RES_ICON[o.res] .. " Restante: <b>" .. U.fmt(o.amt) .. "</b> " .. Data.RES_NAME[o.res], 16)
		K.label(c, o.res == "gems" and "Jazida rara: os Diamantes coletados vão direto para você quando a marcha voltar. Corra antes que outro comandante chegue!" or "Envie tropas para coletar. Quanto mais carga as tropas levam, mais trazem.", 14, { TextColor3 = o.res == "gems" and Color3.fromHex("#9fe8ff") or K.C.khaki })
		if o.res ~= "gems" then
			K.label(c, "📶 Pontos de recurso vão do Nv 1 (borda do mapa) ao Nv 5 (perto da Capital): quanto maior o nível, mais recurso e mais rápida a coleta.", 13, { TextColor3 = K.C.dim })
		end
		local b = K.tag("btn:gather", K.button(c, "Coletar", "gold", function()
			P.open("march", "Marcha de coleta", P.marchPanel, id, "gather")
		end))
		if o.busy and o.busy ~= 0 then
			K.disable(b, "Já em coleta")
		end
	elseif o.k == "mon" then
		local kind = Data.monsterKind(o.lvl)
		P.retitle(kind.name .. " Nv " .. o.lvl)
		local troops = G.monFoe(s, { lvl = o.lvl }, o.lvl)
		local bomb = G.airOn(o)
		if bomb > 0 then
			for k, n in troops do
				troops[k] = math.max(1, math.floor(n * (1 - bomb) + 0.5))
			end
		end
		K.label(c, "Força estimada: <b>" .. U.fmt(G.sumTroops(troops)) .. "</b> tropas (" .. G.fmtTroops(troops) .. ")" .. (bomb > 0 and (" · 💥 <b>-" .. math.floor(bomb * 100 + 0.5) .. "%</b> pelo bombardeio") or ""), 14)
		K.label(c, "Vitória dá recursos, XP do comandante e chance de itens e Diamantes.", 14, { TextColor3 = K.C.khaki })
		K.tag("btn:attack", K.button(c, "Atacar", "red", function()
			P.open("march", "Marcha de ataque", P.marchPanel, id, "attack")
		end))
		if P.hooks.airButton then
			P.hooks.airButton(c, s, o)
		end
	elseif o.k == "ai" then
		P.retitle(o.name)
		K.label(c, "Nação rival · nível " .. o.lvl, 15)
		scoutBlock(c, s, id, o, true)
		K.button(c, "Atacar e saquear", "red", function()
			P.open("march", "Marcha de ataque", P.marchPanel, id, "attack")
		end)
	elseif o.k == "pl" then
		P.retitle("🏰 " .. o.name)
		K.label(c, "Comandante real" .. (o.tag ~= "" and (" · aliança [" .. o.tag .. "]") or "") .. " · QG " .. o.lvl .. " · poder <b>" .. U.fmt(o.power or 0) .. "</b>", 15)
		if type(o.base) == "table" and P.hooks.visit then
			K.tag("btn:visit", K.button(c, "👁 Visitar a base", "ghost", function()
				P.hooks.visit(o)
			end))
		end
		local shield = (o.shield or 0) - G.now()
		if shield > 0 then
			K.label(c, shield > 300 * 86400 and "🛡 Protegido (iniciante, QG abaixo de " .. Data.PVP_MIN_HQ .. ")" or ("🛡 Escudo ativo por " .. U.fmtTime(shield)), 15, { TextColor3 = K.C.gold })
		elseif G.castle(s) < Data.PVP_MIN_HQ then
			K.label(c, "Ataques a outros comandantes liberam no QG " .. Data.PVP_MIN_HQ .. ".", 15, { TextColor3 = K.C.gold })
		elseif s.alliance and o.tag ~= "" and o.tag == s.alliance then
			K.label(c, "Membro da sua aliança.", 15, { TextColor3 = K.C.green })
		else
			scoutBlock(c, s, id, o, true)
			K.label(c, "Ao vencer, você leva parte dos recursos desprotegidos. As tropas dele vão para o hospital.", 14, { TextColor3 = K.C.khaki })
			K.tag("btn:attack-pl", K.button(c, "Atacar base", "red", function()
				P.open("march", "Marcha de ataque", P.marchPanel, id, "attack")
			end))
		end
	elseif o.k == "boss" then
		P.retitle("🚂 " .. Data.BOSS_NAME)
		P.bossBlock(c, s, id)
	elseif o.k == "fort" then
		local fo = U.find(Data.FORTS, function(f)
			return f.id == o.fid
		end)
		P.retitle(fo.name)
		K.label(c, "<b>Bônus de território:</b> " .. fo.buffText .. " por " .. Data.TERRITORY_HOURS .. " h após a captura.", 15, { TextColor3 = K.C.gold })
		if fo.capital and P.hooks.titlesButton then
			K.label(c, "👑 O líder da aliança que domina a Capital vira <b>Marechal do Reino</b> e nomeia quatro ministros com bônus para todo o reino.", 14, { TextColor3 = K.C.khaki })
			P.hooks.titlesButton(c)
		end
		if o.owner == "you" then
			K.label(c, "Sob seu controle por mais " .. U.fmtTime((s.territory[o.fid] or 0) - G.now()) .. ".", 15)
		else
			K.label(c, "Controlado por " .. o.owner .. " · nível " .. o.lvl, 15)
			scoutBlock(c, s, id, o, false)
			K.label(c, "Ao capturar: Diamantes e uma peça de equipamento de conjunto.", 14, { TextColor3 = K.C.khaki })
			K.button(c, "Atacar " .. (fo.capital and "a Capital" or "o Forte"), "red", function()
				P.open("march", "Marcha de ataque", P.marchPanel, id, "attack")
			end)
		end
	end
end

local function autoFill(s, hd)
	local lead = G.leadership(s, hd)
	local out = {}
	local left = lead
	local keys = table.clone(Data.TROOP_KEYS)
	table.sort(keys, function(a, b)
		return Data.troopTier(a) > Data.troopTier(b)
	end)
	for _, k in keys do
		local n = math.min(s.troops[k] or 0, left)
		if n > 0 then
			out[k] = n
			left -= n
		end
	end
	return out
end
function P.marchPanel(c, s, st, id: number, mtype: string, px: number?, py: number?)
	-- "move": destino é um quadrado livre do mapa (px, py), não um objeto
	-- "icpt": id é a ofensiva inimiga (s.incoming); o destino é o ponto de encontro no caminho dela
	local inc
	if mtype == "icpt" then
		for _, x in s.incoming or {} do
			if x.id == id then
				inc = x
			end
		end
		if not inc then
			K.label(c, "Essa ofensiva já chegou ou recuou.", 15)
			return
		end
	end
	local o
	if mtype == "move" then
		o = { x = px or 0, y = py or 0 }
	elseif inc then
		local ix, iy = G.incPos(s, inc, G.now())
		o = { x = ix, y = iy }
	else
		o = G.objAt(s, id)
	end
	if not o then
		K.label(c, "Alvo não encontrado.", 15)
		return
	end
	if inc then
		local box = K.card(c, Color3.fromHex("#5a1f1f"))
		K.label(box, "<b>⚠ Ofensiva de " .. inc.name .. "</b> · " .. U.fmt(G.sumTroops(inc.troops)) .. " tropas · chega à base em " .. U.fmtTime(math.max(0, inc.arrive - G.now())), 15)
		K.label(box, "Cruze com ela no caminho e lute em campo aberto. Vitória: a ofensiva se desfaz e você leva recursos. Derrota: ela chega à base mais fraca.", 13, { TextColor3 = K.C.khaki })
	end
	-- exércitos já no campo (a caminho ou acampados) partem de onde estão, sem voltar à base
	if mtype ~= "move" and P.fieldArmies then
		local field = P.fieldArmies(s)
		if inc then
			local free = {}
			for _, m in field do
				if G.inField(m) then
					table.insert(free, m)
				end
			end
			field = free
		end
		if #field > 0 then
			local box = K.card(c, K.C.olive3)
			K.label(box, "<b>🚩 Exércitos no campo</b> · partem de onde estão", 15)
			local t = G.now()
			for _, m in field do
				local r = K.row(box, 8)
				local mx, my = G.marchPos(s, m, t)
				local d = math.sqrt((mx - o.x) ^ 2 + (my - o.y) ^ 2)
				local adv = ""
				if mtype == "attack" then
					local ci = G.counterInfo(s, m.troops, o)
					local a = ci and Orders.ADV[ci.adv]
					if a then
						adv = ' · <font color="' .. a.edge .. '">' .. a.icon .. " " .. a.tag .. "</font>"
					end
				end
				K.label(r, P.armyLine(m) .. " · ⏱ " .. U.fmtTime(G.travelTime(s, d, m.troops, G.heroData(s, m.hero))) .. adv, 13, { Size = UDim2.new(1, -170, 0, 36), AutomaticSize = Enum.AutomaticSize.None, TextWrapped = true })
				K.tag("btn:field-" .. m.id, K.button(r, (inc and "Interceptar") or (mtype == "gather" and "Coletar") or "Atacar", mtype == "gather" and "gold" or "red", function()
					local okr
					if inc then
						okr = Net.act("intercept", { inc = id, id = m.id })
					else
						okr = Net.act("redirect", { id = m.id, target = id, type = mtype })
					end
					if okr then
						P.close()
					end
				end, { Size = UDim2.new(0, 150, 0, 36) }))
			end
		end
	end
	if #s.marches >= G.maxMarches(s) then
		K.label(c, "Todas as marchas estão ocupadas (" .. G.maxMarches(s) .. "). Aumente o QG ou o VIP para mais marchas.", 15, { TextColor3 = Color3.fromHex("#ff8a7a") })
	end
	-- comandante
	if not st.hero or not G.heroData(s, st.hero) or G.heroBusy(s, st.hero) then
		st.hero = nil
		local best
		for _, hd in s.heroes do
			if not G.heroBusy(s, hd.id) and (not best or G.leadership(s, hd) > G.leadership(s, best)) then
				best = hd
			end
		end
		st.hero = best and best.id
		st.troops = nil
	end
	if not st.hero then
		K.label(c, "Todos os comandantes estão em marcha.", 15)
		return
	end
	local hd = G.heroData(s, st.hero)
	local pick = K.row(c, 6)
	for _, x in s.heroes do
		local busy = G.heroBusy(s, x.id)
		local b = K.new("TextButton", { Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Text = "" }, pick)
		local pic = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, b)
		Portrait.make(pic, x.id, Data.equippedSkins[x.id])
		if x.id == st.hero then
			K.stroke(b, K.C.gold, 3)
		end
		if busy then
			b.Active = false
			pic.BackgroundTransparency = 0.5
		else
			b.Activated:Connect(function()
				st.hero = x.id
				st.troops = nil
				P.refresh()
			end)
		end
	end
	-- vice-comandante (QG 5+): metade dos bônus, habilidade própria a cada 4 rodadas
	local vice: string? = nil
	if G.castle(s) >= Data.VICE_HQ and #s.heroes > 1 then
		if st.hero2 ~= false and (st.hero2 == nil or st.hero2 == st.hero or not G.heroData(s, st.hero2) or G.heroBusy(s, st.hero2)) then
			-- sugere o comandante livre mais forte (nível e estrelas)
			local best, bestV = nil, -1
			for _, x in s.heroes do
				local v = x.lvl + x.stars * 10 + Data.heroById(x.id).rarity * 5
				if x.id ~= st.hero and not G.heroBusy(s, x.id) and v > bestV then
					best, bestV = x.id, v
				end
			end
			st.hero2 = best
		end
		vice = st.hero2 or nil
		local vrow = K.card(c, K.C.olive3)
		K.label(vrow, "<b>Vice-comandante</b> · dá metade dos bônus de combate e coleta, usa a própria habilidade a cada " .. Data.VICE_SKILL_EVERY .. " rodadas e ganha metade do XP", 13, { TextColor3 = K.C.khaki })
		local vpick = K.row(vrow, 6)
		local none = K.button(vpick, "Nenhum", vice and "ghost" or "gold", function()
			st.hero2 = false
			P.refresh()
		end, { Size = UDim2.fromOffset(0, 52), LayoutOrder = 0 })
		K.tag("btn:vice-none", none)
		for xi, x in s.heroes do
			if x.id ~= st.hero then
				local busy = G.heroBusy(s, x.id)
				local b = K.new("TextButton", { Size = UDim2.fromOffset(52, 52), BackgroundTransparency = 1, Text = "", LayoutOrder = xi }, vpick)
				local pic = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, b)
				Portrait.make(pic, x.id, Data.equippedSkins[x.id])
				if x.id == vice then
					K.stroke(b, Color3.fromHex("#8fd0ff"), 3)
				end
				if busy then
					b.Active = false
					pic.BackgroundTransparency = 0.5
				else
					b.Activated:Connect(function()
						st.hero2 = x.id
						P.refresh()
					end)
				end
				K.tag("btn:vice-" .. x.id, b)
			end
		end
	end
	local lead = G.leadership(s, hd)
	st.troops = st.troops or autoFill(s, hd)
	local total = G.sumTroops(st.troops)
	K.label(c, string.format("<b>%s</b>%s · liderança %s · tropas %s", Data.heroById(st.hero).name, vice and (" + " .. Data.heroById(vice).name .. " (vice)") or "", U.fmt(lead), U.fmt(total)), 15)
	K.bar(c, total / lead, total > lead and K.C.red or K.C.gold)
	for _, k in Data.TROOP_KEYS do
		local have = s.troops[k] or 0
		if have > 0 then
			local r = K.row(c, 6)
			local n = st.troops[k] or 0
			K.label(r, Data.troopName(k) .. ": <b>" .. n .. "</b> / " .. have, 14, { Size = UDim2.fromOffset(250, 32), AutomaticSize = Enum.AutomaticSize.None })
			for _, d in { -50, -10, 10, 50 } do
				K.button(r, (d > 0 and "+" or "") .. d, "ghost", function()
					st.troops[k] = math.clamp(n + d, 0, have)
					P.refresh()
				end, { Size = UDim2.new(0, 0, 0, 30), TextSize = 13 })
			end
			K.button(r, "Tudo", "ghost", function()
				st.troops[k] = have
				P.refresh()
			end, { Size = UDim2.new(0, 0, 0, 30), TextSize = 13 })
		end
	end
	local r = K.row(c, 8)
	K.button(r, "Automático", "ghost", function()
		st.troops = autoFill(s, hd)
		P.refresh()
	end)
	K.button(r, "Limpar", "ghost", function()
		st.troops = {}
		P.refresh()
	end)
	local h = s.world.home
	local dist = math.sqrt((o.x - h.x) ^ 2 + (o.y - h.y) ^ 2)
	local plan
	if inc then
		plan = G.interceptInfo(s, id, st.troops, st.hero)
		K.label(c, (plan.ok and "⏱ " or "⛔ ") .. plan.text, 14, { TextColor3 = plan.ok and K.C.khaki or Color3.fromHex("#ff8a7a") })
	elseif total > 0 then
		K.label(c, "⏱ Viagem: " .. U.fmtTime(G.travelTime(s, dist, st.troops, hd)), 14, { TextColor3 = K.C.khaki })
	end
	-- vantagem de tropa contra o alvo (verde/vermelho/cinza; "?" sem espionagem) e o triângulo
	if mtype == "attack" then
		local ci = G.counterInfo(s, st.troops, o)
		Orders.counterBadge(c, ci)
		Orders.counterLegend(c, ci and ci.mine, ci and ci.theirs)
	elseif inc then
		Orders.counterLegend(c, G.mainType(st.troops), G.mainType(inc.troops))
	elseif mtype == "move" then
		Orders.counterLegend(c, G.mainType(st.troops), nil)
	end
	if mtype == "attack" and P.hooks.formPicker then
		P.hooks.formPicker(c, s, st)
	end
	local sendText = (inc and "⚔ Interceptar") or (mtype == "move" and "🚩 Marchar para cá") or (mtype == "gather" and "Enviar coleta") or "Enviar ataque"
	local b = K.tag("btn:send", K.button(c, sendText, (mtype == "attack" or inc) and "red" or "gold", function()
		local ok
		if inc then
			ok = Net.act("intercept", { inc = id, hero = st.hero, hero2 = vice, troops = st.troops })
		elseif mtype == "move" then
			ok = Net.act("move", { x = o.x, y = o.y, hero = st.hero, hero2 = vice, troops = st.troops })
		else
			ok = Net.act("march", { target = id, hero = st.hero, hero2 = vice, troops = st.troops, type = mtype, form = mtype == "attack" and st.form or nil })
		end
		if ok then
			P.close()
		else
			P.refresh()
		end
	end))
	if total <= 0 or total > lead then
		K.disable(b, total > lead and "Acima da liderança" or "Escolha tropas")
	elseif plan and not plan.ok then
		K.disable(b, "Não dá tempo")
	end
end

-- ======================================================================
-- Movimento livre: toque e segure no mapa para mandar tropas; toque no exército para dar ordens
-- ======================================================================
local PHASE_NAME = { out = "a caminho", gather = "coletando", back = "voltando", camp = "acampado" }
local TYPE_NAME = { attack = "ataque", gather = "coleta", move = "deslocamento", icpt = "interceptação" }
P.PHASE_NAME, P.TYPE_NAME = PHASE_NAME, TYPE_NAME
-- exércitos que podem receber nova ordem (a caminho ou acampados)
local function fieldArmies(s)
	local out = {}
	for _, m in s.marches do
		if m.phase == "out" or m.phase == "camp" then
			table.insert(out, m)
		end
	end
	return out
end
P.fieldArmies = fieldArmies
local function armyLine(m): string
	local name = Data.heroById(m.hero) and Data.heroById(m.hero).name or "?"
	return string.format("<b>%s</b> · %s · %s · %s tropas", name, TYPE_NAME[m.type] or m.type, PHASE_NAME[m.phase] or m.phase, U.fmt(G.sumTroops(m.troops)))
end
P.armyLine = armyLine
function P.movePanel(c, s, st, x: number, y: number)
	local h = s.world.home
	local cell = G.terrain(s.world.seed)[y] and G.terrain(s.world.seed)[y][x]
	local head = K.card(c, K.C.olive3)
	K.label(head, string.format("<b>🚩 Destino: X %d · Y %d</b>  ·  %s", x, y, cell and TERRAIN_NAME[cell.t] or "?"), 18)
	K.label(head, string.format("A %d quadrados da sua base. Ao chegar, o exército acampa aqui até você dar outra ordem.", math.floor(math.sqrt((x - h.x) ^ 2 + (y - h.y) ^ 2) + 0.5)), 14, { TextColor3 = K.C.khaki })
	local err = G.moveCheck(s, x, y)
	if err then
		K.label(head, "⚠️ " .. err, 15, { TextColor3 = Color3.fromHex("#ff8a7a") })
		return
	end
	-- exércitos já no campo: mudam de destino a partir de onde estão
	local field = fieldArmies(s)
	if #field > 0 then
		K.h(c, "Exércitos no campo", 17)
		local t = G.now()
		for _, m in field do
			local card = K.card(c)
			K.label(card, armyLine(m), 14)
			local mx, my = G.marchPos(s, m, t)
			local d = math.sqrt((mx - x) ^ 2 + (my - y) ^ 2)
			K.label(card, "⏱ Até aqui: " .. U.fmtTime(G.travelTime(s, d, m.troops, G.heroData(s, m.hero))), 13, { TextColor3 = K.C.khaki })
			K.tag("btn:redirect-" .. m.id, K.button(card, "🚩 Mover para cá", "gold", function()
				if Net.act("redirect", { id = m.id, x = x, y = y }) then
					P.close()
				end
			end, { Size = UDim2.new(0, 0, 0, 40) }))
		end
	end
	K.h(c, "Novo exército", 17)
	P.marchPanel(c, s, st, 0, "move", x, y)
end
-- ordens para um exército seu no mapa
function P.armyOrders(c, s, st, mid: number)
	local m
	for _, x in s.marches do
		if x.id == mid then
			m = x
		end
	end
	if not m then
		K.label(c, "Este exército já voltou para a base.", 15)
		return
	end
	local top = K.row(c, 10)
	local pic = K.new("Frame", { Size = UDim2.fromOffset(72, 72), BackgroundTransparency = 1 }, top)
	Portrait.make(pic, m.hero, Data.equippedSkins[m.hero])
	local info = K.frame(top, { BackgroundTransparency = 1, Size = UDim2.new(1, -90, 0, 72) })
	K.list(info, 4)
	K.label(info, armyLine(m), 16)
	K.label(info, G.fmtTroops(m.troops), 13, { TextColor3 = K.C.khaki })
	local t = G.now()
	local x, y = G.marchPos(s, m, t)
	if m.phase == "out" then
		K.label(c, string.format("Indo para X %d · Y %d · chega em %s", m.tx, m.ty, U.fmtTime(math.max(0, m.arrive - t))), 14)
	elseif m.phase == "camp" then
		K.label(c, string.format("Acampado em X %d · Y %d", m.tx, m.ty), 14)
	elseif m.phase == "back" then
		K.label(c, "Voltando para a base · chega em " .. U.fmtTime(math.max(0, m.backEnd - t)), 14)
	elseif m.phase == "gather" then
		K.label(c, "Coletando · termina em " .. U.fmtTime(math.max(0, (m.gatherEnd or t) - t)), 14)
	end
	local r = K.row(c, 10)
	if m.phase == "out" or m.phase == "camp" then
		K.tag("btn:pick-dest", K.button(r, "🎯 Mudar destino", "gold", function()
			P.close()
			if P.hooks.pickDest then
				P.hooks.pickDest(m.id)
			end
		end))
	end
	if m.phase ~= "back" then
		K.tag("btn:recall", K.button(r, "↩️ Chamar de volta", "ghost", function()
			if Net.act("recall", { id = m.id }) then
				P.close()
			end
		end))
	end
	if P.hooks.focusTile then
		K.button(r, "📍 Ver no mapa", "ghost", function()
			P.close()
			P.hooks.focusTile(x, y)
		end)
	end
	if m.phase == "out" or m.phase == "camp" then
		K.label(c, "Dica: toque em “Mudar destino” e depois num lugar do mapa, num inimigo ou num ponto de recurso. Também dá para tocar e segurar no mapa.", 13, { TextColor3 = K.C.dim })
	end
end

-- ======================================================================
-- Campanha
-- ======================================================================
-- relatório da fase escolhida: história, inimigo e botão de ataque
local function campFight(st, pi: number, si: number)
	local name = Data.CAMPAIGN[pi].stages[si]
	local ok, res = Net.act("campaign", { path = pi, stage = si, hero = st.hero })
	if ok and res then
		st.result = res
		st.pick = nil
		local newRelic = type(res.relic) == "table" and res.relic.new and res.relic.id or nil
		if res.tl then
			P.replay({ tl = res.tl, ev = res.ev, mix = res.mix, win = res.win, me = st.hero, foe = name, foeHero = res.foeHero, after = newRelic and function()
				P.relicReveal(newRelic)
			end or nil })
		elseif newRelic then
			P.relicReveal(newRelic)
		end
	end
	P.refresh()
end
local function campBriefing(c, s, st, pi: number, si: number)
	local path = Data.CAMPAIGN[pi]
	local info = Data.CAMP_INFO[path.id] and Data.CAMP_INFO[path.id][si]
	local prog = s.camp.prog[path.id] or 0
	local card = K.card(c, Color3.fromHex("#efe5c8"))
	K.stroke(card, Color3.fromHex(Data.ERA_COLOR[path.era]), 3, 0)
	K.label(card, "📜  RELATÓRIO DE INTELIGÊNCIA  ·  " .. Data.ERA_SHORT[path.era] .. "  ·  fase " .. si .. " de 8", 13, { Font = K.BOLD, TextColor3 = Color3.fromHex("#8a1f1f") })
	K.label(card, path.stages[si] .. (info and ("  ·  " .. info.y) or ""), 24, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#2a2418") })
	if info then
		K.label(card, info.x, 15, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#4a3e2a") })
	end
	local enemy = Data.campEnemy(pi, si)
	local hd = st.hero and G.heroData(s, st.hero)
	local lead = hd and G.leadership(s, hd) or 0
	K.label(card, string.format("⚔️ Inimigo: <b>%s</b> tropas  ·  🎖 liderança do seu comandante: <b>%s</b>", U.fmt(G.sumTroops(enemy)), U.fmt(lead)), 14, { TextColor3 = Color3.fromHex("#3a3020") })
	K.label(card, si > prog and ("1ª vitória: peça do conjunto <b>" .. Data.SETS[path.set].name .. "</b>") or "Fase já vencida: dá para lutar de novo pelas recompensas.", 13, { TextColor3 = Color3.fromHex("#3e5a2a") })
	local row = K.row(card, 8)
	local go = K.button(row, string.format("⚔️  Atacar  (⚡ %d)", Data.CAMP_COST), "red", function()
		campFight(st, pi, si)
	end)
	K.tag("btn:campGo", go)
	if G.campEnergy(s) < Data.CAMP_COST then
		K.disable(go, "⚡ Sem energia")
	end
	K.button(row, "Fechar", "ghost", function()
		st.pick = nil
		P.refresh()
	end)
end
function P.campaignPanel(c, s, st)
	local energy = G.campEnergy(s)
	K.label(c, string.format("⚡ Energia: <b>%d</b>/%d (cada batalha gasta %d; recarrega 1 por minuto)", energy, Data.CAMP_ENERGY_MAX, Data.CAMP_COST), 15)
	K.bar(c, energy / Data.CAMP_ENERGY_MAX, K.C.gem)
	K.label(c, "Na campanha suas tropas são simuladas pela liderança do comandante: você não perde soldados. A 1ª vitória de cada fase dá uma peça de equipamento do conjunto do caminho.", 13, { TextColor3 = K.C.khaki })
	if not st.hero or not G.heroData(s, st.hero) then
		local best
		for _, hd in s.heroes do
			if not best or G.leadership(s, hd) > G.leadership(s, best) then
				best = hd
			end
		end
		st.hero = best and best.id
	end
	local pick = K.row(c, 6)
	for _, x in s.heroes do
		local b = K.new("TextButton", { Size = UDim2.fromOffset(56, 56), BackgroundTransparency = 1, Text = "" }, pick)
		local pic = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, b)
		Portrait.make(pic, x.id)
		if x.id == st.hero then
			K.stroke(b, K.C.gold, 3)
		end
		b.Activated:Connect(function()
			st.hero = x.id
			P.refresh()
		end)
	end
	if st.result then
		local r = st.result
		local card = K.card(c, r.win and Color3.fromHex("#33452a") or Color3.fromHex("#4a2a24"))
		K.label(card, "<b>" .. (r.win and "Vitória!" or "Derrota") .. "</b> · " .. r.rounds .. " rodadas", 17)
		if r.win then
			K.label(card, "Recompensas: " .. K.rewardText(r.rewards) .. (r.xp and (" · XP +" .. U.fmt(r.xp)) or ""), 14)
			if r.gear then
				local setId, slot = string.match(r.gear, "^(%a+):(%a+)$")
				K.label(card, "🎖 Peça obtida: <b>" .. Data.gearName(setId :: string, slot :: string) .. "</b> (equipe na tela do comandante)", 14, { TextColor3 = K.C.gold })
			end
			if type(r.relic) == "table" and Data.RELIC_BY_ID[r.relic.id] then
				K.label(card, "🏛️ " .. G.relicText(r.relic), 14, { TextColor3 = Color3.fromHex("#d6b3ff") })
			end
		else
			K.label(card, "Suba o nível, as estrelas, os talentos e o equipamento do comandante, ou libere tropas de nível maior.", 13)
		end
	end
	for pi, path in Data.CAMPAIGN do
		local card = K.card(c)
		local prog = s.camp.prog[path.id] or 0
		local locked = G.castle(s) < path.hq or (pi > 1 and (s.camp.prog[Data.CAMPAIGN[pi - 1].id] or 0) < 4)
		K.label(card, string.format("<b>%s</b> · %s · conjunto <b>%s</b> · %d/8", path.name, Data.ERA_SHORT[path.era], Data.SETS[path.set].name, prog), 15)
		if locked then
			K.label(card, "🔒 Precisa do QG " .. path.hq .. (pi > 1 and " e 4 fases do caminho anterior" or ""), 13, { TextColor3 = Color3.fromHex("#ff8a7a") })
		else
			-- trilha da campanha: fases em círculos ligados por uma linha
			local track = K.frame(card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 86) })
			local n = #path.stages
			local line = K.new("Frame", { Position = UDim2.new(0.5 / n, 0, 0, 23), Size = UDim2.new(1 - 1 / n, 0, 0, 6), BackgroundColor3 = Color3.fromHex("#1b2015"), BorderSizePixel = 0 }, track)
			K.corner(line, 3)
			if prog > 0 then
				local done = K.new("Frame", { Size = UDim2.fromScale(math.min(1, (prog - (prog >= n and 1 or 0.5)) / (n - 1)), 1), BackgroundColor3 = K.C.gold, BorderSizePixel = 0 }, line)
				K.corner(done, 3)
			end
			for si, name in path.stages do
				local cleared = si <= prog
				local nextOne = si == prog + 1
				local enemy = Data.campEnemy(pi, si)
				local x = (si - 0.5) / n
				local b = K.new("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0, 4), Size = UDim2.fromOffset(nextOne and 46 or 40, nextOne and 46 or 40), AutoButtonColor = nextOne or cleared,
					BackgroundColor3 = cleared and K.C.gold or (nextOne and Color3.fromHex("#c8322b") or Color3.fromHex("#2a2f22")), Font = K.HEAD, TextSize = nextOne and 22 or 18,
					TextColor3 = cleared and Color3.fromHex("#2a2414") or (nextOne and K.C.paper or K.C.dim), Text = cleared and "✔" or (nextOne and "⚔" or tostring(si)), ZIndex = 2 }, track)
				K.round(b)
				K.stroke(b, nextOne and K.C.gold or Color3.new(0, 0, 0), nextOne and 3 or 1, nextOne and 0 or 0.5)
				if nextOne then
					K.pulse(b)
				end
				K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0, 54), Size = UDim2.new(1 / n, -4, 0, 30), BackgroundTransparency = 1, Font = nextOne and K.BOLD or K.BODY, TextSize = 12, TextWrapped = true,
					TextColor3 = (cleared or nextOne) and K.C.paper or K.C.dim, Text = si .. ". " .. name, ZIndex = 2 }, track)
				b:SetAttribute("Enemy", G.sumTroops(enemy))
				if st.pick and st.pick.pi == pi and st.pick.si == si then
					K.stroke(b, Color3.new(1, 1, 1), 3, 0)
				end
				if si <= prog + 1 then
					-- escolhe a fase: o relatório aparece logo abaixo do caminho
					b.Activated:Connect(function()
						st.pick = { pi = pi, si = si }
						P.refresh()
					end)
				end
				if pi == 1 and si == 1 then
					K.tag("btn:camp1", b)
				end
			end
		end
		local pk = st.pick
		if pk and pk.pi == pi and not locked and pk.si <= prog + 1 then
			campBriefing(c, s, st, pi, pk.si)
		end
	end
end

-- ======================================================================
-- Arena de Guerra: liga, 3 adversários, lutas do dia e prêmios da temporada
-- ======================================================================
function P.arenaPanel(c, s, st)
	local ar = G.arenaCheck(s)
	if G.castle(s) < 3 then
		K.label(c, "🔒 A Arena abre no QG nível 3.", 16, { TextColor3 = Color3.fromHex("#ff8a7a") })
		return
	end
	local li = Data.league(ar.pts)
	local lg = Data.LEAGUES[li]
	local nextL = Data.LEAGUES[li + 1]
	local lcol = K.hex(lg.color)
	-- cabeçalho: brasão da liga, pontos e barra até a próxima
	local head = K.frame(c, { BackgroundColor3 = lcol:Lerp(Color3.new(0, 0, 0), 0.62), Size = UDim2.new(1, 0, 0, 104) })
	K.corner(head, 12)
	K.stroke(head, lcol, 2, 0.1)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("#8a8a8a")) }, head)
	K.icon(head, lg.icon, 80, "#" .. lcol:ToHex(), { Position = UDim2.fromOffset(12, 11) }, { ready = true })
	K.new("TextLabel", { Position = UDim2.fromOffset(106, 10), Size = UDim2.new(1, -120, 0, 30), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = lcol:Lerp(Color3.new(1, 1, 1), 0.3), TextStrokeTransparency = 0.5, Text = "Liga " .. lg.name }, head)
	K.new("TextLabel", { Position = UDim2.fromOffset(106, 40), Size = UDim2.new(1, -120, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.C.paper, RichText = true,
		Text = string.format("🏅 <b>%s</b> pontos   ·   ✅ %d   ❌ %d   ·   melhor da semana: %s", U.fmt(ar.pts), ar.wins, ar.losses, U.fmt(ar.best)) }, head)
	local frac = nextL and (ar.pts - lg.min) / (nextL.min - lg.min) or 1
	local barBg = K.new("Frame", { Position = UDim2.fromOffset(106, 66), Size = UDim2.new(1, -122, 0, 10), BackgroundColor3 = Color3.fromHex("#1b2015") }, head)
	K.corner(barBg, 5)
	local fill = K.new("Frame", { Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1), BackgroundColor3 = lcol }, barBg)
	K.corner(fill, 5)
	K.new("TextLabel", { Position = UDim2.fromOffset(106, 79), Size = UDim2.new(1, -120, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.C.khaki,
		Text = (nextL and string.format("Faltam %d pontos para a Liga %s", nextL.min - ar.pts, nextL.name) or "Liga máxima!") .. "  ·  temporada termina em " .. U.fmtTime(G.arenaLeft()) }, head)

	-- prêmio da temporada passada
	if ar.pending and Data.LEAGUES[ar.pending] then
		local pl = Data.LEAGUES[ar.pending]
		local card = K.card(c, Color3.fromHex("#4a3a14"))
		K.stroke(card, K.C.gold, 2, 0)
		K.label(card, "🏆 <b>Temporada encerrada!</b> Sua melhor liga foi <b>" .. pl.icon .. " " .. pl.name .. "</b>.", 16)
		K.rewardTiles(card, pl.season, 58)
		local b = K.button(card, "Resgatar prêmio", "gold", function()
			act("arenaClaim")
		end)
		K.glow(b)
		K.tag("btn:arena-claim", b)
	end

	-- lutas do dia
	local bar = K.row(c, 8)
	K.label(bar, string.format("⚔️ Lutas hoje: <b>%d</b>  ", ar.tickets), 16, { Size = UDim2.fromOffset(150, 36), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center })
	local bb = K.button(bar, string.format("+1 luta  💎 %d", Data.ARENA_BUY_GEMS), "gem", function()
		act("arenaBuy")
	end)
	K.tag("btn:arena-buy", bb)
	if ar.bought >= Data.ARENA_BUY_MAX then
		K.disable(bb, "Limite de hoje")
	end
	K.tag("btn:arena-refresh", K.button(bar, string.format("🔄 Trocar adversários  💎 %d", Data.ARENA_REFRESH_GEMS), "ghost", function()
		act("arenaRefresh")
	end))

	-- comandante
	if not st.hero or not G.heroData(s, st.hero) then
		local best
		for _, hd in s.heroes do
			if not best or G.leadership(s, hd) > G.leadership(s, best) then
				best = hd
			end
		end
		st.hero = best and best.id
	end
	K.label(c, "Comandante que vai lutar (as tropas são simuladas pela liderança, ninguém morre de verdade):", 13, { TextColor3 = K.C.khaki })
	local pickRow = K.row(c, 6)
	for _, x in s.heroes do
		local b = K.new("TextButton", { Size = UDim2.fromOffset(52, 52), BackgroundTransparency = 1, Text = "" }, pickRow)
		local pic = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, b)
		Portrait.make(pic, x.id)
		if x.id == st.hero then
			K.stroke(b, K.C.gold, 3)
		end
		b.Activated:Connect(function()
			st.hero = x.id
			P.refresh()
		end)
	end

	-- resultado da última luta
	if st.result then
		local r = st.result
		local card = K.card(c, r.win and Color3.fromHex("#33452a") or Color3.fromHex("#4a2a24"))
		K.label(card, string.format("<b>%s</b> contra %s · %d rodadas · <b>%+d</b> pontos", r.win and "Vitória!" or "Derrota", r.foe or "?", r.rounds, r.delta or 0), 16)
		if r.win and r.rewards then
			K.label(card, "Recompensas: " .. K.rewardText(r.rewards) .. (r.xp and (" · XP do comandante +" .. U.fmt(r.xp)) or ""), 14)
		end
		if r.promoted then
			K.label(card, "⬆️ Você subiu para a Liga <b>" .. Data.LEAGUES[r.promoted].name .. "</b>!", 15, { TextColor3 = K.C.gold })
		end
	end

	-- os 3 adversários
	local opps = G.arenaOpps(s)
	local myPow = 0
	local hd = st.hero and G.heroData(s, st.hero)
	if hd then
		myPow = G.arenaPower({ troops = G.campArmy(s, hd), lvl = hd.lvl, stars = hd.stars })
	end
	local grid = gridOf(c, 3, 236, 10)
	for i, o in opps do
		local df = Data.ARENA_DIFF[o.diff]
		local dcol = K.hex(df.color)
		local card = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = K.C.olive2 }, grid)
		K.corner(card, 12)
		K.stroke(card, dcol, 2, 0.2)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("#9a9a9a")) }, card)
		local chipF = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -1), Size = UDim2.fromOffset(86, 20), BackgroundColor3 = dcol, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, Text = df.name, ZIndex = 3 }, card)
		K.corner(chipF, 6)
		local pic = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.fromOffset(72, 72), BackgroundTransparency = 1 }, card)
		Portrait.make(pic, o.hero)
		local heroDef = Data.heroById(o.hero)
		local em = K.emblem(card, o.tag, 26, { Position = UDim2.fromOffset(8, 26) })
		em.ZIndex = 3
		if o.real then
			local rb = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 26), Size = UDim2.fromOffset(74, 18), BackgroundColor3 = K.C.blue, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, Text = "👤 JOGADOR", ZIndex = 3 }, card)
			K.corner(rb, 5)
		end
		K.new("TextLabel", { Position = UDim2.fromOffset(6, 100), Size = UDim2.new(1, -12, 0, 20), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 17, TextColor3 = K.C.paper, TextScaled = true, Text = "[" .. o.tag .. "] " .. o.name }, card)
		K.new("TextLabel", { Position = UDim2.fromOffset(6, 120), Size = UDim2.new(1, -12, 0, 16), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextColor3 = K.C.khaki, TextScaled = true,
			Text = (heroDef and heroDef.name or o.hero) .. " · Nv " .. o.lvl .. (o.stars > 0 and (" · " .. string.rep("★", o.stars)) or "") }, card)
		local pow = G.arenaPower(o)
		local ratio = myPow > 0 and pow / myPow or 1
		K.new("TextLabel", { Position = UDim2.fromOffset(6, 140), Size = UDim2.new(1, -12, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, RichText = true,
			TextColor3 = ratio > 1.08 and Color3.fromHex("#ff8a7a") or (ratio < 0.92 and Color3.fromHex("#9be07a") or K.C.paper), Text = "⚡ " .. U.fmt(pow) .. "   🏅 " .. U.fmt(o.pts) }, card)
		K.new("TextLabel", { Position = UDim2.fromOffset(6, 160), Size = UDim2.new(1, -12, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, RichText = true, TextColor3 = K.C.paper,
			Text = string.format("<font color='#9be07a'>+%d</font> se vencer · <font color='#ff8a7a'>-%d</font> se perder", df.win + math.clamp(math.floor((o.pts - ar.pts) / 20), -5, 10), df.lose) }, card)
		local fb = K.new("TextButton", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -20, 0, 38), BackgroundColor3 = ar.tickets > 0 and K.C.red or Color3.fromHex("#3a3a32"),
			Font = K.HEAD, TextSize = 20, TextColor3 = K.C.paper, Text = ar.tickets > 0 and "⚔ LUTAR" or "Sem lutas", AutoButtonColor = ar.tickets > 0 }, card)
		K.corner(fb, 8)
		K.stroke(fb, Color3.new(0, 0, 0), 1, 0.5)
		K.tag("btn:arena-fight" .. i, fb)
		K.squish(fb)
		if ar.tickets > 0 and i == 2 then
			K.glow(fb)
		end
		fb.Activated:Connect(function()
			if ar.tickets <= 0 or not st.hero then
				return
			end
			local ok, res = Net.act("arenaFight", { i = i, hero = st.hero })
			if ok and res then
				st.result = res
				if res.tl then
					P.replay({ tl = res.tl, ev = res.ev, mix = res.mix, win = res.win, me = st.hero, foe = res.foe, foeHero = res.foeHero })
				end
			end
			P.refresh()
		end)
	end

	-- ligas e prêmios da temporada
	K.h(c, "Ligas e prêmios da temporada (toda segunda-feira)", 17)
	for i, l in Data.LEAGUES do
		local row = K.frame(c, { BackgroundColor3 = i == li and K.hex(l.color):Lerp(Color3.new(0, 0, 0), 0.55) or Color3.fromHex("#2a3122"), Size = UDim2.new(1, 0, 0, 54) })
		K.corner(row, 8)
		if i == li then
			K.stroke(row, K.hex(l.color), 2, 0)
		end
		K.icon(row, l.icon, 40, l.color, { Position = UDim2.fromOffset(7, 6) })
		K.new("TextLabel", { Position = UDim2.fromOffset(52, 6), Size = UDim2.fromOffset(150, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.hex(l.color):Lerp(Color3.new(1, 1, 1), 0.3), Text = l.name }, row)
		K.new("TextLabel", { Position = UDim2.fromOffset(52, 28), Size = UDim2.fromOffset(150, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.C.khaki, Text = l.min > 0 and (U.fmt(l.min) .. "+ pontos") or "início" }, row)
		K.new("TextLabel", { Position = UDim2.fromOffset(206, 0), Size = UDim2.new(1, -214, 1, 0), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextColor3 = K.C.paper, Text = K.rewardText(l.season) }, row)
	end
	-- ranking semanal (todos os servidores)
	local rk = s.arRank
	if rk and rk.wk == ar.week and #rk.list > 0 then
		K.h(c, "Ranking da semana", 17)
		for i, e in rk.list do
			if i > 10 then
				break
			end
			local mine = e.uid == s.uid
			local row = K.frame(c, { BackgroundColor3 = mine and Color3.fromHex("#4a3a14") or (i % 2 == 0 and Color3.fromHex("#2a3122") or Color3.fromHex("#313a27")), Size = UDim2.new(1, 0, 0, 30) })
			K.corner(row, 6)
			local medal = ({ "🥇", "🥈", "🥉" })[i] or ("#" .. i)
			K.new("TextLabel", { Position = UDim2.fromOffset(8, 0), Size = UDim2.fromOffset(44, 30), BackgroundTransparency = 1, Font = K.BOLD, TextSize = i <= 3 and 20 or 15, TextColor3 = K.C.khaki, Text = medal }, row)
			K.new("TextLabel", { Position = UDim2.fromOffset(56, 0), Size = UDim2.new(1, -200, 1, 0), BackgroundTransparency = 1, Font = mine and K.BOLD or K.BODY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.C.paper, Text = tostring(e.name) }, row)
			local el = Data.LEAGUES[Data.league(e.pts)]
			K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.fromOffset(140, 30), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = K.hex(el.color):Lerp(Color3.new(1, 1, 1), 0.3), Text = el.icon .. " " .. U.fmt(e.pts) }, row)
		end
		if rk.me and rk.me > 10 then
			K.label(c, "Sua posição: #" .. rk.me, 14, { TextColor3 = K.C.gold })
		end
	end
	if #ar.log > 0 then
		K.h(c, "Últimas lutas", 17)
		for _, e in ar.log do
			K.label(c, string.format("%s %s  <b>%+d</b>", e.win and "✅" or "❌", e.foe, e.d), 14)
		end
	end
	K.label(c, "Os adversários são jogadores reais (👤) ou comandantes gerados, sempre com força parecida com a sua. Sua defesa é o comandante de maior liderança. Vencer dá Ouro e XP ao comandante; perder só tira pontos.", 12, { TextColor3 = K.C.dim })
end

-- ======================================================================
-- Museu de Guerra: vitrines das relíquias por era
-- ======================================================================
function P.museumPanel(c, s, st)
	local mu = s.museum or { own = {}, frag = 0 }
	local owned = 0
	for _, r in Data.RELICS do
		if (mu.own[r.id] or 0) > 0 then
			owned += 1
			st.sel = st.sel or r.id
		end
	end
	-- cabeçalho: coleção, fragmentos e bônus somados
	local head = K.card(c, Color3.fromHex("#2e3326"))
	K.stroke(head, K.C.gold, 1.5, 0.3)
	K.label(head, string.format("<b>🏛️ %d de %d relíquias</b>  ·  🧩 %s fragmentos", owned, #Data.RELICS, U.fmt(mu.frag)), 17)
	local parts = {}
	for _, key in { "atk", "def", "hp", "march", "gather", "train", "build", "prod" } do
		local v = G.relicBonus(s, key)
		if v > 0 then
			table.insert(parts, "+" .. pct(v) .. " " .. Data.RELIC_KEY_NAME[key])
		end
	end
	K.label(head, #parts > 0 and ("Bônus do museu: " .. table.concat(parts, " · ")) or "Encontre relíquias em batalhas para ganhar bônus permanentes.", 13, { TextColor3 = K.C.khaki })
	K.tag("btn:timeline", K.button(head, "📜 Linha do Tempo 1914–1991", "ghost", function()
		P.open("timeline", "Linha do Tempo", P.timelinePanel)
	end))
	-- relíquia escolhida: história completa
	local sel = st.sel and Data.RELIC_BY_ID[st.sel]
	if sel then
		local lv = mu.own[sel.id] or 0
		local rr = Data.RELIC_RARITY[sel.rar]
		local det = K.card(c, Color3.fromHex("#efe5c8"))
		K.stroke(det, K.hex(rr.color), 2, 0)
		K.label(det, sel.ic .. "  <b>" .. sel.name .. "</b>  ·  " .. sel.y .. "  ·  <font color=\"" .. rr.color .. "\">" .. rr.name .. "</font>", 18, { TextColor3 = Color3.fromHex("#2a2418"), Font = Enum.Font.Merriweather })
		K.label(det, sel.text, 15, { TextColor3 = Color3.fromHex("#4a3e2a"), Font = Enum.Font.Merriweather })
		K.label(det, string.format("Nível %d/%d · +%s %s (+%s por nível)", lv, Data.RELIC_MAX, pct(rr.per * lv), Data.RELIC_KEY_NAME[sel.key], pct(rr.per)), 13, { TextColor3 = Color3.fromHex("#6a5a3a") })
	end
	-- vitrines por era
	for _, set in Data.RELIC_SETS do
		local have = 0
		for _, r in Data.RELICS do
			if r.era == set.era and (mu.own[r.id] or 0) > 0 then
				have += 1
			end
		end
		local done = have >= 5
		K.label(c, string.format("<b>%s</b>  ·  %d/5  ·  coleção completa: %s %s", set.name, have, set.text, done and '<font color="#9be37a">✔ ativo</font>' or ""), 16, { Font = K.HEAD, TextColor3 = done and K.C.gold or K.C.khaki })
		local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		K.new("UIGridLayout", { CellSize = UDim2.new(0.2, -7, 0, 192), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		for ri, r in Data.RELICS do
			if r.era == set.era then
				local lv = mu.own[r.id] or 0
				local rr = Data.RELIC_RARITY[r.rar]
				local isSel = st.sel == r.id
				local cell = K.new("TextButton", { BackgroundColor3 = isSel and Color3.fromHex("#3e4a30") or Color3.fromHex("#262c1e"), Text = "", AutoButtonColor = lv > 0, LayoutOrder = ri }, grid)
				K.corner(cell, 10)
				K.stroke(cell, K.hex(rr.color), isSel and 3 or 1.5, lv > 0 and 0 or 0.6)
				-- vitrine de vidro com a peça
				local case = K.new("Frame", { Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(1, -16, 0, 78), BackgroundColor3 = Color3.fromHex("#bfe3f2"), BackgroundTransparency = lv > 0 and 0.75 or 0.9 }, cell)
				K.corner(case, 6)
				K.stroke(case, Color3.fromHex("#dff4ff"), 1, 0.4)
				K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(0.8, 0, 0, 8), BackgroundColor3 = Color3.fromHex("#8a7a5a") }, case)
				K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = lv > 0 and r.ic or "❔", TextSize = 44, TextTransparency = lv > 0 and 0 or 0.5 }, case)
				K.new("TextLabel", { Position = UDim2.new(0, 6, 0, 90), Size = UDim2.new(1, -12, 0, 36), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextWrapped = true, TextColor3 = lv > 0 and K.C.paper or K.C.dim, Text = lv > 0 and r.name or ("??? · " .. rr.name) }, cell)
				local stars = string.rep("★", lv) .. string.rep("☆", Data.RELIC_MAX - lv)
				K.new("TextLabel", { Position = UDim2.new(0, 6, 0, 126), Size = UDim2.new(1, -12, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextColor3 = K.hex(rr.color):Lerp(Color3.new(1, 1, 1), 0.3), Text = lv > 0 and (stars .. "  +" .. pct(rr.per * lv)) or r.y }, cell)
				if lv > 0 then
					cell.Activated:Connect(function()
						st.sel = r.id
						P.refresh()
					end)
					local cost = Data.relicUpCost(lv)
					local up = K.button(cell, lv >= Data.RELIC_MAX and "MÁX" or ("⬆ 🧩 " .. cost), "gold", function()
						act("relicUp", { id = r.id })
					end, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -12, 0, 30), AutomaticSize = Enum.AutomaticSize.None, TextSize = 13 })
					K.tag("btn:relic-" .. r.id, up)
					if lv >= Data.RELIC_MAX then
						K.disable(up, "Nível máximo")
					elseif mu.frag < cost then
						K.disable(up, "🧩 " .. mu.frag .. "/" .. cost)
					end
				end
			end
		end
	end
	-- onde encontrar e chances
	local odds = K.card(c, K.C.olive3)
	K.label(odds, "<b>Onde encontrar relíquias</b>", 15)
	local srcs = {}
	for _, src in Data.RELIC_SOURCES do
		table.insert(srcs, src.name .. ": <b>" .. pct(src.chance) .. "</b>")
	end
	K.label(odds, table.concat(srcs, "  ·  "), 13, { TextColor3 = K.C.khaki })
	local tw = 0
	for _, rr in Data.RELIC_RARITY do
		tw += rr.w
	end
	local rar = {}
	for _, rr in Data.RELIC_RARITY do
		table.insert(rar, string.format('<font color="%s">%s</font> %s (repetida: 🧩 %d)', rr.color, rr.name, pct(rr.w / tw), rr.dup))
	end
	K.label(odds, "Raridade da relíquia encontrada: " .. table.concat(rar, "  ·  ") .. ". Restaurar custa 🧩 20 × o nível atual.", 13, { TextColor3 = K.C.khaki })
end

-- ======================================================================
-- Nação: 5 cartões com bandeira, bônus e comandante de presente
-- ======================================================================
local function flagIcon(parent: Instance, na, w: number, h: number, props: { [string]: any }?)
	-- bandeira oficial exata, na proporção certa dentro de w×h
	return Flag.icon(parent, na.id, w, h, props)
end
P.flagIcon = flagIcon
-- bônus de nação: ícone e nome de cada atributo (cartões claros de vantagem e desvantagem)
local NATION_STAT: { [string]: { string } } = {
	gather = { "🚚", "Coleta" }, prod = { "🏭", "Produção" }, build = { "🏗️", "Construção" }, train = { "🎯", "Treino" },
	def = { "🛡️", "Defesa" }, march = { "🥾", "Marcha" }, atk = { "⚔️", "Ataque" }, hp = { "❤️", "Vida" },
}
local function natStats(map: { [string]: number }?): { { any } }
	local out = {}
	for k, v in map or {} do
		local st = NATION_STAT[k] or { "⭐", k }
		table.insert(out, { st[1], st[2], v })
	end
	table.sort(out, function(a, b)
		return a[3] > b[3]
	end)
	return out
end
-- cartão claro: papel verde (vantagem) ou rosado (desvantagem), seta num medalhão, ícone, atributo e valor
local function natCard(parent: Instance, good: boolean, icon: string, name: string, v: number, order: number)
	local f = K.new("Frame", { Name = good and "Vantagem" or "Desvantagem", BackgroundColor3 = WHITE, LayoutOrder = order }, parent)
	K.corner(f, 10)
	K.new("UIGradient", { Rotation = 90, Color = good and ColorSequence.new(Color3.fromHex("#f6fde9"), Color3.fromHex("#c9e6a6")) or ColorSequence.new(Color3.fromHex("#fff3ee"), Color3.fromHex("#f0bcae")) }, f)
	K.new("UIStroke", { Color = Color3.fromHex(good and "#4f8f2e" or "#b8322a"), Thickness = 1.5, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	K.medal(f, good and "▲" or "▼", 28, good and "#2f8a3a" or "#b8322a", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0) })
	K.new("TextLabel", { Position = UDim2.fromOffset(38, 4), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Text = icon, TextSize = 14 }, f)
	local nl = K.new("TextLabel", { Position = UDim2.fromOffset(62, 4), Size = UDim2.new(1, -66, 0, 20), BackgroundTransparency = 1, Text = name, Font = K.BOLD, TextSize = 13, TextScaled = true,
		TextColor3 = Color3.fromHex(good and "#24401a" or "#5a1a10"), TextXAlignment = Enum.TextXAlignment.Left }, f)
	K.new("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 8 }, nl)
	K.new("TextLabel", { Position = UDim2.fromOffset(38, 22), Size = UDim2.new(1, -44, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromHex(good and "#2a7a1a" or "#b0281c"), Text = (good and "+" or "−") .. U.fmt(math.floor(v * 1000 + 0.5) / 10) .. "%" }, f)
	return f
end
function P.nationPanel(c, s, st)
	st = st or {}
	local first = not s.nation
	if first then
		K.label(c, "Escolha a nação que você vai representar. Cada uma tem uma vantagem e uma desvantagem permanentes, pinta as bandeiras da sua base e dá um comandante de presente (ou " .. Data.NATION_GIFT_MEDALS .. " insígnias dele, se você já o tiver). Dá para trocar depois por " .. U.fmt(Data.NATION_CHANGE_GEMS) .. " 💎.", 13, { TextColor3 = K.C.khaki })
	else
		local cur = Data.NATION_BY_ID[s.nation]
		K.label(c, "Você representa <b>" .. (cur and cur.name or "?") .. "</b>. Trocar de nação custa " .. U.fmt(Data.NATION_CHANGE_GEMS) .. " 💎 (o presente é só na primeira escolha).", 13, { TextColor3 = K.C.khaki })
	end
	-- a lista entra em cascata só na primeira vez que a janela abre (o painel redesenha a cada atualização)
	local enter = not st.entered
	st.entered = true
	st.sel = st.sel and Data.NATION_BY_ID[st.sel] and st.sel or (s.nation or Data.NATIONS[1].id)
	local changed = st.shown ~= st.sel
	st.shown = st.sel
	local navy = Color3.fromHex("#0e182b")
	local function choose(na, card: GuiObject?)
		if s.nation == na.id then
			return
		end
		if card then
			K.pop(card, 1.06, 0.3)
		end
		local ok = act("nationSet", { id = na.id })
		if ok and first then
			P.close()
		end
	end
	local LW = 232
	local wrap = K.frame(c, { Name = "Nacoes", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	-- coluna da esquerda: as cinco nações (toque para ver; o botão pequeno escolhe)
	local col = K.new("Frame", { Name = "Lista", Size = UDim2.new(0, LW, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, wrap)
	K.list(col, 6)
	for i, na in Data.NATIONS do
		local mine = s.nation == na.id
		local on = st.sel == na.id
		local c1 = Color3.fromHex(na.c1)
		local row = K.new("TextButton", { Name = "Nacao", Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = WHITE, Text = "", AutoButtonColor = false, LayoutOrder = i, ClipsDescendants = true }, col)
		K.corner(row, 10)
		K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(c1:Lerp(navy, on and 0.15 or 0.45), navy:Lerp(BLACK, 0.2)) }, row)
		K.new("UIStroke", { Name = "Borda", Color = on and Color3.fromHex("#ffd76a") or Color3.fromHex("#c8922e"), Thickness = on and 2.5 or 1.2, Transparency = on and 0 or 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, row)
		local fl = flagIcon(row, na, 46, 30, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), ZIndex = 3 })
		local pano = fl:FindFirstChild("Pano") :: Frame?
		if pano then
			pano.ZIndex = 3
			local ps = pano.Size
			local rim = K.new("Frame", { Name = "Moldura", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(ps.X.Offset + 6, ps.Y.Offset + 6), ZIndex = 2 }, fl)
			K.gold(rim, 135)
			K.corner(rim, 3)
		end
		K.new("TextLabel", { Position = UDim2.fromOffset(62, 4), Size = UDim2.new(1, -86, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextScaled = true, TextColor3 = Color3.fromHex("#fff4d6"),
			TextXAlignment = Enum.TextXAlignment.Left, TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.3, Text = na.name, ZIndex = 3 }, row)
		local b = K.button(row, mine and "✔ Sua nação" or (first and "Escolher" or ("💎 " .. U.fmt(Data.NATION_CHANGE_GEMS))), mine and "green" or "gold", function()
			choose(na, row)
		end, { Position = UDim2.fromOffset(62, 30), Size = UDim2.fromOffset(0, 22), TextSize = 12, ZIndex = 4 })
		K.pad(b, 8, 0)
		if mine then
			b.AutoButtonColor = false
		end
		K.tag("btn:nation-" .. na.id, b)
		if on then
			K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(16, 24), BackgroundTransparency = 1, Text = "▶", Font = K.BOLD, TextSize = 16, TextColor3 = K.C.gold, ZIndex = 3 }, row)
		end
		if mine then
			K.sash(row, "ATUAL", "#2f8a3a", 9)
		end
		row.Activated:Connect(function()
			if st.sel ~= na.id then
				st.sel = na.id
				P.refresh()
			end
		end)
		if enter then
			Fx.cascade(row, i, 0.06, 0.6)
		end
	end
	-- vitrine da nação escolhida: bandeira grande no mastro entre raios, comandante no pedestal e a ficha
	local na = Data.NATION_BY_ID[st.sel]
	local mine = s.nation == na.id
	local c1, c2 = Color3.fromHex(na.c1), Color3.fromHex(na.c2)
	local show = K.new("Frame", { Name = "Vitrine", Position = UDim2.fromOffset(LW + 10, 0), Size = UDim2.new(1, -(LW + 10), 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE }, wrap)
	K.corner(show, 14)
	K.new("UIGradient", { Rotation = 25, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, c1:Lerp(navy, 0.1)), ColorSequenceKeypoint.new(0.4, c1:Lerp(navy, 0.65)), ColorSequenceKeypoint.new(1, navy:Lerp(BLACK, 0.3)),
	}) }, show)
	K.ornate(show, 14, 12)
	K.new("UISizeConstraint", { MinSize = Vector2.new(0, 314) }, show)
	local SW = 164
	local stage = K.new("Frame", { Name = "Palco", Size = UDim2.new(0, SW, 0, 314), BackgroundTransparency = 1, ClipsDescendants = true }, show)
	local rays = Fx.rays(stage, { n = 12, color = Color3.fromHex("#ffe9a8"):Lerp(c2, 0.3), len = 420, width = 50, z = 1, alpha = 0.7, period = 30 })
	rays.Position = UDim2.fromOffset(SW / 2, 120)
	local glow = Fx.glow(stage, 200, c2:Lerp(WHITE, 0.55), 1, 0.8)
	glow.Position = UDim2.fromOffset(SW / 2, 120)
	-- colinas ao fundo
	for _, h in { { -30, 236, 150, "#0a1424" }, { 60, 246, 170, "#0c182b" } } do
		local hill = K.new("Frame", { Position = UDim2.fromOffset(h[1], h[2]), Size = UDim2.fromOffset(h[3], 120), BackgroundColor3 = Color3.fromHex(h[4]), BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 2 }, stage)
		K.round(hill)
	end
	-- mastro de madeira com ponta dourada e a bandeira presa no alto
	local pole = K.new("Frame", { Position = UDim2.fromOffset(16, 14), Size = UDim2.fromOffset(6, 236), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, stage)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#c99a5a"), Color3.fromHex("#5a3a16")) }, pole)
	K.corner(pole, 3)
	local tip = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(19, 12), Size = UDim2.fromOffset(14, 14), ZIndex = 4 }, stage)
	K.gold(tip, 135)
	K.round(tip)
	local flag = flagIcon(stage, na, 128, 82, { Position = UDim2.fromOffset(22, 18), ZIndex = 4 })
	local pano = flag:FindFirstChild("Pano") :: Frame?
	if pano then
		pano.ZIndex = 4
		pano.AnchorPoint = Vector2.new(0, 0)
		pano.Position = UDim2.fromOffset(0, 0)
		K.new("UIStroke", { Color = Color3.fromHex("#2a1804"), Thickness = 1.5, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pano)
		Fx.sweep(pano, 9, 2.6)
	end
	-- balanço suave do pano
	flag.Rotation = -1.5
	Fx.loop(flag, 1.6, { Rotation = 1.5 }, true, Enum.EasingStyle.Sine)
	if changed or enter then
		K.pop(flag, 0.5, 0.45)
	end
	-- comandante de presente: estátua 3D girando devagar no pedestal (sem 3D: retrato no pedestal)
	local hd = Data.heroById(na.hero)
	local vpf = heroPreview(stage, na.hero)
	if vpf then
		vpf.Position = UDim2.fromOffset(4, 84)
		vpf.Size = UDim2.fromOffset(SW - 4, 196)
		vpf.BackgroundTransparency = 1
		vpf.ZIndex = 5
	else
		local floor = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(SW / 2 + 8, 236), Size = UDim2.fromOffset(120, 26), BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, ZIndex = 5 }, stage)
		K.round(floor)
		local ring = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(SW / 2 + 8, 226), Size = UDim2.fromOffset(92, 92), ZIndex = 6 }, stage)
		local pic = Fx.rarityFrame(ring, hd and hd.rarity or 1, 14, nil, 4)
		Portrait.make(pic, na.hero)
	end
	K.ribbon(stage, na.name, { Position = UDim2.new(0.5, 4, 0, 276), Size = UDim2.fromOffset(0, 28), TextSize = 18, ZIndex = 8 }, "#c8382e", "#0e182b")
	-- ficha: título, vantagens e desvantagem em cartões claros, presente, história e o botão
	local info = K.new("Frame", { Name = "Ficha", Position = UDim2.fromOffset(SW + 8, 12), Size = UDim2.new(1, -(SW + 22), 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 3 }, show)
	K.list(info, 6)
	K.new("UIPadding", { PaddingBottom = UDim.new(0, 12) }, info)
	local nm = K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Text = na.name, Font = K.HEAD, TextScaled = true, TextColor3 = Color3.fromHex("#fff6dc"), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1 }, info)
	K.new("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 16 }, nm)
	K.new("UIStroke", { Color = Color3.fromHex("#1a0f04"), Thickness = 2, Transparency = 0.1 }, nm)
	local rule = K.new("Frame", { Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = WHITE, BorderSizePixel = 0, LayoutOrder = 2 }, info)
	K.new("UIGradient", { Color = K.GOLD, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 1) }) }, rule)
	local good, bad = natStats(na.bonus), natStats(na.malus)
	K.label(info, "Vantagens", 12, { Font = K.BOLD, TextColor3 = Color3.fromHex("#b9e89a"), LayoutOrder = 3 })
	local gg = K.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 4 }, info)
	K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 50), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder }, gg)
	for i, e in good do
		natCard(gg, true, e[1], e[2], e[3], i)
	end
	K.label(info, "Desvantagem", 12, { Font = K.BOLD, TextColor3 = Color3.fromHex("#ffb0a0"), LayoutOrder = 5 })
	local bg = K.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 6 }, info)
	K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 50), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder }, bg)
	for i, e in bad do
		natCard(bg, false, e[1], e[2], e[3], i)
	end
	-- motivo da desvantagem ao lado do cartão (célula vizinha da grade)
	local why = K.new("TextLabel", { BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextColor3 = Color3.fromHex("#e6cfc6"), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, Text = na.why or "", LayoutOrder = 99 }, bg)
	K.new("UITextSizeConstraint", { MaxTextSize = 12, MinTextSize = 9 }, why)
	why.TextScaled = true
	-- presente: retrato pequeno, nome e habilidade
	local gift = K.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromHex("#070c16"), BackgroundTransparency = 0.3, LayoutOrder = 7 }, info)
	K.corner(gift, 10)
	K.stroke(gift, K.C.gold, 1, 0.5)
	K.new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, gift)
	K.list(gift, 2)
	K.label(gift, "🎁 Comandante", 11, { TextColor3 = K.C.khaki })
	K.label(gift, "<b>" .. (hd and hd.name or na.hero) .. "</b>" .. (hd and ('  <font color="#f2c418">⚡ ' .. hd.skill.name .. "</font>") or ""), 14)
	if hd then
		K.label(gift, bonusText(hd.bonus), 11, { TextColor3 = Color3.fromHex("#e6d7a8") })
	end
	K.label(info, na.lore or "", 11, { TextColor3 = K.C.dim, LayoutOrder = 8 })
	local brow = K.new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, LayoutOrder = 9 }, info)
	local go = K.button(brow, mine and "✔ Sua nação" or (first and ("Escolher " .. na.name) or ("💎 " .. U.fmt(Data.NATION_CHANGE_GEMS))), mine and "green" or "gold", function()
		choose(na, show)
	end, { Size = UDim2.fromOffset(0, 38), TextSize = 17 })
	K.tag("btn:nationGo", go)
	if mine then
		go.AutoButtonColor = false
		-- nação atual: aura dourada pulsando na vitrine
		local aura = K.new("Frame", { Name = "Aura", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8, Active = false }, show)
		K.corner(aura, 14)
		local ast = K.new("UIStroke", { Color = Color3.fromHex("#fff0b0"), Thickness = 3, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, aura)
		Fx.loop(ast, 0.8, { Transparency = 0.8 }, true, Enum.EasingStyle.Sine)
	else
		K.shine(go, 3)
	end
end

-- ======================================================================
-- Perfil, história, território
-- ======================================================================
function P.storyPanel(c, s, st, n: number)
	local ch = Data.STORY[n]
	P.retitle(ch.title)
	K.label(c, Data.ERAS[ch.era], 14, { TextColor3 = K.C.gold })
	for _, para in ch.text do
		K.label(c, para, 17)
	end
	K.tag("btn:story", K.button(c, "Continuar", "gold", function()
		Net.act("storySeen", { n = n })
		P.close()
	end))
end


-- ======================================================================
-- Decorações da base: prévia 3D girando, os 8 espaços e o catálogo
-- ======================================================================
local function decorPrice(d): string
	return d.gems and ("💎 " .. U.fmt(d.gems)) or ("🪙 " .. U.fmt(d.cost.gold))
end
function P.decorPanel(c, s, st, spot: number?)
	local dec = s.decor or { own = {}, spots = {} }
	st.spot = st.spot or spot or 1
	if not st.sel then
		st.sel = dec.spots[tostring(st.spot)] or Data.DECOR[1].id
	end
	local d = Data.DECOR_BY_ID[st.sel]
	-- onde está cada decoração
	local where = {}
	for k, id in dec.spots do
		where[id] = tonumber(k)
	end
	local top = K.frame(c, { Size = UDim2.new(1, 0, 0, 210), BackgroundTransparency = 1 })
	local pv = K.frame(top, { Size = UDim2.fromOffset(300, 210), BackgroundTransparency = 1 })
	local vp = viewport3D(pv, "decor:" .. d.id, function(m)
		Decor.build(m, d.id, 0, 0)
		local ground = Instance.new("Part")
		ground.Anchored = true
		ground.Size = Vector3.new(16, 0.4, 16)
		ground.CFrame = CFrame.new(0, -0.2, 0)
		ground.Color = Color3.fromHex("#b9a77a")
		ground.Material = Enum.Material.Sand
		ground.Parent = m
	end, Vector3.new(0, 3.2, 0), 15, false, { "#cfe3f2", "#8a9a6a" })
	if vp then
		vp.Size = UDim2.fromScale(1, 1)
	end
	local info = K.frame(top, { Position = UDim2.fromOffset(316, 0), Size = UDim2.new(1, -316, 1, 0), BackgroundTransparency = 1 })
	K.list(info, 6)
	K.label(info, d.icon .. " <b>" .. d.name .. "</b>", 22, { Font = K.HEAD, TextColor3 = K.C.gold })
	K.label(info, d.desc, 14, { TextColor3 = K.C.paper })
	K.label(info, "+" .. U.fmt(d.power) .. " de poder enquanto estiver na base", 13, { TextColor3 = K.C.khaki })
	local owned = dec.own[d.id] == true
	if not owned then
		local can = d.gems and s.gems >= d.gems or (not d.gems and G.canAfford(s, d.cost))
		local b = K.tag("btn:decor-buy", K.button(info, "Comprar · " .. decorPrice(d), d.gems and "gem" or "gold", function()
			act("decorBuy", { id = d.id })
		end, { Size = UDim2.fromOffset(240, 44), TextSize = 17 }))
		if not can then
			K.disable(b, (d.gems and "💎" or "🪙") .. " insuficientes · " .. decorPrice(d))
		else
			K.glow(b)
		end
	else
		local here = where[d.id]
		K.label(info, here and ("✔ Sua · no espaço " .. here) or "✔ Sua · guardada", 14, { TextColor3 = Color3.fromHex("#9be07a") })
		local row = K.row(info, 8)
		if here ~= st.spot then
			K.tag("btn:decor-place", K.button(row, "Colocar no espaço " .. st.spot, "green", function()
				act("decorPlace", { spot = st.spot, id = d.id })
			end))
		end
		if here then
			K.tag("btn:decor-store", K.button(row, "Guardar", "ghost", function()
				act("decorPlace", { spot = here })
			end))
		end
	end
	-- espaços
	K.h(c, "Espaços na base", 16)
	local sg = gridOf(c, 8, 58, 6)
	for i = 1, #Data.DECOR_SPOTS do
		local id = dec.spots[tostring(i)]
		local dd = id and Data.DECOR_BY_ID[id]
		local sel = st.spot == i
		local b = K.new("TextButton", { LayoutOrder = i, BackgroundColor3 = sel and K.C.olive3 or K.C.olive2, Text = "", AutoButtonColor = true }, sg)
		K.corner(b, 10)
		K.stroke(b, sel and K.C.gold or Color3.new(0, 0, 0), sel and 2 or 1, sel and 0 or 0.6)
		K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 2), BackgroundTransparency = 1, Text = dd and dd.icon or "＋", TextSize = 24, TextColor3 = K.C.dim }, b)
		K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -20), BackgroundTransparency = 1, Text = "Espaço " .. i, Font = K.BOLD, TextSize = 11, TextColor3 = sel and K.C.gold or K.C.khaki }, b)
		K.tag("btn:decor-spot" .. i, b)
		b.Activated:Connect(function()
			st.spot = i
			st.sel = id or st.sel
			P.refresh()
		end)
	end
	-- catálogo
	K.h(c, "Catálogo", 16)
	local cg = gridOf(c, 4, 96, 8)
	for i, dd in Data.DECOR do
		local sel = st.sel == dd.id
		local own = dec.own[dd.id] == true
		local card = K.new("TextButton", { LayoutOrder = i, BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = true }, cg)
		K.corner(card, 10)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(dd.gems and Color3.fromHex("#2f4a5e") or Color3.fromHex("#4a4a30"), Color3.fromHex("#1c2015")) }, card)
		K.stroke(card, sel and K.C.gold or (dd.gems and K.C.gem or K.C.khaki), sel and 2.5 or 1, sel and 0 or 0.6)
		K.icon(card, dd.icon, 36, dd.gems and "gem" or "economy", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4) })
		local nm = K.new("TextLabel", { Position = UDim2.fromOffset(6, 42), Size = UDim2.new(1, -12, 0, 26), BackgroundTransparency = 1, Text = dd.name, Font = K.BOLD, TextScaled = true, TextColor3 = K.C.paper }, card)
		K.new("UITextSizeConstraint", { MaxTextSize = 13 }, nm)
		local tag = own and (where[dd.id] and ("✔ Espaço " .. where[dd.id]) or "✔ Guardada") or decorPrice(dd)
		K.new("TextLabel", { Position = UDim2.new(0, 0, 1, -24), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = tag, Font = K.BOLD, TextSize = 13, TextColor3 = own and Color3.fromHex("#9be07a") or (dd.gems and K.C.gem or K.C.gold) }, card)
		K.tag("btn:decor-" .. dd.id, card)
		card.Activated:Connect(function()
			st.sel = dd.id
			P.refresh()
		end)
	end
end

function P.profilePanel(c, s)
	-- cabeçalho: estátua do melhor comandante, nome, poder e VIP
	local best, bestScore = nil, -1
	for _, h in s.heroes do
		local d = Data.heroById(h.id)
		local sc = d.rarity * 1000 + (h.stars or 0) * 100 + (h.lvl or 1)
		if sc > bestScore then
			best, bestScore = h, sc
		end
	end
	local head = K.frame(c, { Size = UDim2.new(1, 0, 0, 156), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(head, 12)
	K.new("UIGradient", { Color = ColorSequence.new(Color3.fromHex("#4a3a22"), Color3.fromHex("#1f2a1c")) }, head)
	K.stroke(head, K.C.gold, 1.5, 0.4)
	local pic = K.new("Frame", { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(112, 136), BackgroundTransparency = 1 }, head)
	if best then
		-- retrato 2D do melhor comandante (o mesmo da tela de comandantes), com moldura da raridade
		Portrait.make(pic, best.id, Data.equippedSkins[best.id])
		K.corner(pic, 10)
		K.stroke(pic, K.hex(Data.RARITY[Data.heroById(best.id).rarity].color), 2, 0.2)
	end
	local info = K.frame(head, { BackgroundTransparency = 1, Position = UDim2.fromOffset(140, 12), Size = UDim2.new(1, -152, 1, -24) })
	K.list(info, 6)
	K.label(info, s.name, 28, { Font = K.HEAD, TextColor3 = K.C.paper })
	do
		local na = s.nation and Data.NATION_BY_ID[s.nation]
		local nr = K.frame(info, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26) })
		K.list(nr, 8, true)
		if na then
			flagIcon(nr, na, 36, 24)
			K.label(nr, "<b>" .. na.name .. "</b> · " .. na.text .. ' · <font color="#ff8a7a">' .. (na.bad or "") .. "</font>", 14, { Size = UDim2.new(0, 0, 0, 24), AutomaticSize = Enum.AutomaticSize.X, TextYAlignment = Enum.TextYAlignment.Center })
		end
		K.tag("btn:nation", K.button(nr, na and "Trocar nação" or "🏳️ Escolher nação", na and "ghost" or "gold", function()
			P.open("nation", "Nação", P.nationPanel)
		end, { Size = UDim2.new(0, 0, 0, 24), TextSize = 12 }))
		local nMus = 0
		for _, lv in (s.museum and s.museum.own or {}) do
			if lv > 0 then
				nMus += 1
			end
		end
		K.tag("btn:museum", K.button(nr, "🏛️ Museu " .. nMus .. "/" .. #Data.RELICS, "ghost", function()
			P.open("museum", "Museu de Guerra", P.museumPanel)
		end, { Size = UDim2.new(0, 0, 0, 24), TextSize = 12 }))
		if P.hooks.codesButton then
			P.hooks.codesButton(nr)
		end
		if P.hooks.inviteButton then
			P.hooks.inviteButton(nr)
		end
	end
	local pills = K.frame(info, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30) })
	K.list(pills, 8, true)
	local function pill(text: string, bg: Color3, fg: Color3)
		local l = K.new("TextLabel", { Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = bg, Font = K.BOLD, TextSize = 14, TextColor3 = fg, Text = text, LayoutOrder = 0 }, pills)
		K.round(l)
		K.pad(l, 12, 0)
		return l
	end
	pill("⚔ Poder " .. U.fmt(G.power(s)), Color3.fromHex("#20261a"), K.C.gold)
	pill("👑 VIP " .. G.vipLevel(s), K.C.gold, K.C.ink)
	pill("🏛 QG Nv " .. G.castle(s), Color3.fromHex("#20261a"), K.C.paper)
	if (s.stats.salutes or 0) > 0 then
		pill("🫡 " .. U.fmt(s.stats.salutes) .. " continências", Color3.fromHex("#24303a"), K.C.paper)
	end
	if best then
		local d = Data.heroById(best.id)
		K.label(info, "Comandante principal: <b>" .. d.name .. "</b> · Nv " .. (best.lvl or 1) .. " " .. string.rep("★", best.stars or 0), 14, { TextColor3 = K.C.khaki })
	end
	if s.alliance then
		K.label(info, "Aliança de oficiais: [" .. s.alliance .. "]", 13, { TextColor3 = K.C.dim })
	end
	-- estatísticas em ladrilhos
	local st = s.stats
	K.h(c, "Folha de serviço", 18)
	local sg = gridOf(c, 6, 82, 8)
	for i, x in { { "⚔️", st.kills, "Vitórias no mapa" }, { "🦾", st.bossKills, "Colossos" }, { "🏚️", st.pvpWins, "Saques" }, { "🏰", st.forts, "Fortes" }, { "🗺️", st.camp, "Campanha" }, { "🪖", st.trained, "Treinados" } } do
		local tile = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = K.C.olive2 }, sg)
		K.corner(tile, 10)
		K.stroke(tile, Color3.fromHex("#4a5238"), 1, 0)
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Text = x[1], TextSize = 22 }, tile)
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 22, TextColor3 = K.C.gold, Text = U.fmt(x[2] or 0) }, tile)
		K.new("TextLabel", { Position = UDim2.fromOffset(4, 58), Size = UDim2.new(1, -8, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.khaki, TextTruncate = Enum.TextTruncate.AtEnd, Text = x[3] }, tile)
	end
	if P.hooks.badgesRow then
		P.hooks.badgesRow(c, s)
	end
	-- território
	K.h(c, "Território", 18)
	local tg = gridOf(c, 5, 96, 8)
	for i, fo in Data.FORTS do
		local u = (s.territory[fo.id] or 0) - G.now()
		local on = u > 0
		local tile = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = on and Color3.fromHex("#4a4022") or K.C.olive2 }, tg)
		K.corner(tile, 10)
		K.stroke(tile, on and K.C.gold or Color3.fromHex("#4a5238"), on and 2 or 1, 0)
		K.new("TextLabel", { Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 16, TextColor3 = on and K.C.gold or K.C.paper, TextTruncate = Enum.TextTruncate.AtEnd,
			Text = (fo.capital and "👑 " or "🏰 ") .. fo.name }, tile)
		K.new("TextLabel", { Position = UDim2.fromOffset(6, 28), Size = UDim2.new(1, -12, 0, 40), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = K.C.khaki, Text = fo.buffText }, tile)
		K.new("TextLabel", { Position = UDim2.new(0, 6, 1, -22), Size = UDim2.new(1, -12, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = on and Color3.fromHex("#7fd17a") or K.C.dim,
			Text = on and ("✔ ativo · " .. U.fmtTime(u)) or "em disputa" }, tile)
	end
	-- história
	K.h(c, "História", 18)
	local hg = gridOf(c, 2, 44, 8)
	local unlocked = G.storyUnlocked(s)
	for i, ch in Data.STORY do
		if i <= unlocked then
			K.button(hg, "📖 " .. ch.title, "ghost", function()
				P.open("story", ch.title, P.storyPanel, i)
			end, { LayoutOrder = i, AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
		else
			local l = K.new("TextLabel", { LayoutOrder = i, BackgroundColor3 = Color3.fromHex("#20261a"), Font = K.BOLD, TextSize = 14, TextColor3 = K.C.dim, Text = "🔒 " .. ch.title, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, hg)
			K.corner(l, 8)
			K.pad(l, 12, 0)
		end
	end
	-- idioma: português ou inglês (os nomes dos idiomas ficam sempre no original)
	local lh = K.h(c, "🌐 Idioma · Language", 18)
	Lang.keep(lh)
	local lr = K.row(c, 10)
	for _, lg in { { "pt", "🇧🇷  Português" }, { "en", "🇺🇸  English" }, { "es", "🇪🇸  Español" } } do
		local cur = (s.settings.lang or Lang.lang) == lg[1]
		local b = K.button(lr, (cur and "✔  " or "") .. lg[2], cur and "gold" or "ghost", function()
			if cur then
				return
			end
			Lang.set(lg[1])
			act("setting", { key = "lang", value = lg[1] })
		end, { TextSize = 16, Size = UDim2.fromOffset(190, 42), AutomaticSize = Enum.AutomaticSize.None })
		Lang.keep(b)
		K.tag("btn:lang-" .. lg[1], b)
	end
	-- configurações com interruptores
	K.h(c, "Configurações", 18)
	local cg = gridOf(c, 2, 48, 8)
	for i, opt in { { "sound", "🔊 Efeitos sonoros" }, { "music", "🎵 Música" }, { "tutorial", "👉 Seta do tutorial" }, { "daynight", "🌗 Ciclo de dia e noite" }, { "weather", "🌧️ Clima (chuva e neve)" }, { "intro", "🎬 Abertura ao entrar" }, { "fx", "✨ Sombras (celular lento: desligue)" } } do
		local on = s.settings[opt[1]] ~= false
		local row = K.new("TextButton", { LayoutOrder = i, BackgroundColor3 = K.C.olive2, Text = "", AutoButtonColor = true }, cg)
		K.corner(row, 10)
		K.stroke(row, Color3.fromHex("#4a5238"), 1, 0)
		K.new("TextLabel", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -90, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = opt[2] }, row)
		local sw = K.new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(54, 28), BackgroundColor3 = on and K.C.green or Color3.fromHex("#1b2015") }, row)
		K.round(sw)
		K.stroke(sw, Color3.new(0, 0, 0), 1, 0.6)
		local knob = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(on and 1 or 0, on and -14 or 14, 0.5, 0), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = K.C.paper }, sw)
		K.round(knob)
		K.tag("btn:setting-" .. opt[1], row)
		K.squish(row)
		row.Activated:Connect(function()
			K.tween(knob, 0.15, { Position = UDim2.new(on and 0 or 1, on and 14 or -14, 0.5, 0) })
			K.tween(sw, 0.15, { BackgroundColor3 = on and Color3.fromHex("#1b2015") or K.C.green })
			if K.onPress then
				K.onPress(row)
			end
			act("setting", { key = opt[1], value = not on })
		end)
	end
	-- modo foto: esconde a interface para tirar prints da base
	local pb = K.button(c, "📷  Modo foto (esconde a interface)", "ghost", function()
		P.close()
		if P.hooks.photo then
			P.hooks.photo()
		end
	end)
	K.tag("btn:photoMode", pb)
	-- Painel do Dono: só aparece para o criador do jogo (ou no Studio); o servidor confere de novo
	if P.isOwner() then
		K.h(c, "🛠️ Painel do Dono (testes)", 18)
		K.label(c, "Só você vê isto. Serve para testar o jogo rápido; outros jogadores não têm acesso.", 13, { TextColor3 = K.C.dim })
		local dg = gridOf(c, 3, 44, 8)
		for i, op in G.DEV_OPS do
			local b = K.button(dg, op.ic .. " " .. op.text, op.id == "raid" and "red" or "ghost", function()
				local ok = act("dev", { op = op.id })
				if ok and op.id == "raid" then
					P.close()
				end
			end, { LayoutOrder = i, AutomaticSize = Enum.AutomaticSize.None, TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd })
			K.tag("btn:dev-" .. op.id, b)
		end
	end
	if not s.saving then
		K.label(c, "⚠ Progresso não está sendo salvo (DataStore desligado neste servidor de teste).", 13, { TextColor3 = Color3.fromHex("#ff8a7a") })
	end
end

return P
