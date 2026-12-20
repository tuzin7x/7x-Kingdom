-- 7x Kingdom — cliente: liga câmera, base 3D, mapa, HUD, painéis, loja e tutorial.
-- O cliente só desenha e pede ações; o servidor decide tudo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local G = require(Shared:WaitForChild("Game"))

-- idioma: português ou inglês. Começa pelo idioma da conta Roblox até o jogador escolher;
-- todo texto da tela (e das placas 3D) passa pelo tradutor quando muda.
local Lang = require(script.Parent:WaitForChild("Lang"))
pcall(function()
	Lang.set(Lang.guess(game:GetService("LocalizationService").RobloxLocaleId))
end)
Lang.watch(playerGui)
Lang.watch(workspace)

-- relógio do servidor (mesmo tempo para todos)
G.now = function(): number
	return workspace:GetServerTimeNow()
end

-- jogo de estratégia: sem a interface padrão do Roblox atrapalhando (o menu continua acessível)
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
end)
playerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

-- ---------- tela de carregamento (aparece antes de montar a base e o mapa) ----------
local TweenService = game:GetService("TweenService")
local loading = Instance.new("ScreenGui")
loading.Name = "Carregando"
loading.IgnoreGuiInset = true
loading.DisplayOrder = 100
loading.ResetOnSpawn = false
local function inst(class: string, props: { [string]: any }, parent: Instance): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end
local lbg = inst("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, loading) -- branco: o gradiente dá a cor
inst("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#3d4630"), Color3.fromHex("#14170f")) }, lbg)
-- faixas diagonais discretas (camuflagem)
for i = 0, 5 do
	inst("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(i / 5, 0.5), Size = UDim2.new(0, 60, 2, 0), Rotation = 25, BackgroundColor3 = Color3.fromHex("#56603e"), BackgroundTransparency = 0.88, BorderSizePixel = 0 }, lbg)
end
local emblem = inst("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(90, 90), BackgroundColor3 = Color3.fromHex("#2a3122"), Text = "★", TextSize = 54, Font = Enum.Font.Oswald, TextColor3 = Color3.fromHex("#e9b949") }, lbg)
inst("UICorner", { CornerRadius = UDim.new(0.5, 0) }, emblem)
inst("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, emblem)
local ltitle = inst("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1, Text = "7x KINGDOM", TextSize = 64, Font = Enum.Font.Oswald, TextColor3 = Color3.fromHex("#e9b949") }, lbg)
inst("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.4 }, ltitle)
inst("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 38), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = "1914  ·  1945  ·  1991", TextSize = 18, Font = Enum.Font.BuilderSansBold, TextColor3 = Color3.fromHex("#d8c99b") }, lbg)
local barBg = inst("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.72, 0), Size = UDim2.fromOffset(320, 8), BackgroundColor3 = Color3.fromHex("#0f120b"), ClipsDescendants = true, BorderSizePixel = 0 }, lbg)
inst("UICorner", { CornerRadius = UDim.new(0.5, 0) }, barBg)
local barFill = inst("Frame", { Position = UDim2.fromScale(-0.4, 0), Size = UDim2.fromScale(0.4, 1), BackgroundColor3 = Color3.fromHex("#e9b949"), BorderSizePixel = 0 }, barBg)
inst("UICorner", { CornerRadius = UDim.new(0.5, 0) }, barFill)
TweenService:Create(barFill, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Position = UDim2.fromScale(1, 0) }):Play()
TweenService:Create(emblem, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 8 }):Play()
local TIPS = {
	"Toque nas bolhas sobre os edifícios para coletar recursos.",
	"Espione antes de atacar: o relatório mostra tropas e recursos do alvo.",
	"Blindados vencem infantaria, infantaria vence artilharia e artilharia vence blindados.",
	"Entre numa aliança: os membros aceleram suas obras com ajuda.",
	"Capture Fortes para ganhar bônus de território.",
	"Toda semana há um evento diferente, com baús e ranking do reino.",
	"Recursos guardados no Depósito ficam protegidos de saques.",
	"Comandantes ganham estrelas, talentos e equipamentos de conjunto.",
}
local tip = inst("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.72, 18), Size = UDim2.new(0.8, 0, 0, 40), BackgroundTransparency = 1, TextWrapped = true, Text = "💡 " .. TIPS[math.random(1, #TIPS)], TextSize = 16, Font = Enum.Font.BuilderSans, TextColor3 = Color3.fromHex("#f3ecd6") }, lbg)
task.spawn(function()
	while loading.Parent do
		task.wait(3.5)
		tip.Text = "💡 " .. TIPS[math.random(1, #TIPS)]
	end
end)
loading.Parent = playerGui
-- some com um fade quando o primeiro estado chega
local function hideLoading()
	for _, d in loading:GetDescendants() do
		if d:IsA("TextLabel") then
			TweenService:Create(d, TweenInfo.new(0.5), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		elseif d:IsA("Frame") then
			TweenService:Create(d, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		elseif d:IsA("UIStroke") then
			TweenService:Create(d, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		end
	end
	task.delay(0.6, function()
		loading:Destroy()
	end)
end

local Net = require(script.Parent:WaitForChild("Net"))
local Cam = require(script.Parent:WaitForChild("Cam"))
local Scene = require(script.Parent:WaitForChild("CityScene"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Weather = require(script.Parent:WaitForChild("Weather"))
local Sky = require(script.Parent:WaitForChild("Sky"))
local City = require(script.Parent:WaitForChild("City"))
local World = require(script.Parent:WaitForChild("World"))
local Range = require(script.Parent:WaitForChild("Range"))
local Flak = require(script.Parent:WaitForChild("Flak"))
local Pets = require(script.Parent:WaitForChild("Pets"))
local Heli = require(script.Parent:WaitForChild("Heli"))
Weather.groundRoots = { City.root, World.root }
local UI = script.Parent:WaitForChild("UI")
local K = require(UI:WaitForChild("Kit"))
local Hud = require(UI:WaitForChild("Hud"))
-- aviso discreto quando o clima muda (não no primeiro valor, ao entrar)
local weatherSeen = false
Weather.onChange = function(k)
	local w = Weather.KINDS[k]
	if weatherSeen and w then
		Hud.toast(w.icon .. " Clima na base: " .. w.name)
	end
	weatherSeen = true
end
local Panels = require(UI:WaitForChild("Panels"))
local Shop = require(UI:WaitForChild("Shop"))
local Guide = require(UI:WaitForChild("Guide"))
local Missions = require(UI:WaitForChild("Missions"))
local Ally = require(UI:WaitForChild("Ally"))
local Chat = require(UI:WaitForChild("Chat"))
local Atw = require(UI:WaitForChild("Atw"))
local GuardUI = require(UI:WaitForChild("Guard"))
local Bonds = require(UI:WaitForChild("Bonds"))
local Chron = require(UI:WaitForChild("Chron"))
require(UI:WaitForChild("Featured"))
require(UI:WaitForChild("Codes"))
require(UI:WaitForChild("Social"))
local AirUI = require(UI:WaitForChild("Air"))
require(UI:WaitForChild("Forms"))
local TitlesUI = require(UI:WaitForChild("Titles"))
local OverviewUI = require(UI:WaitForChild("Overview"))
local Perf = require(script.Parent:WaitForChild("Perf"))
local ReinfUI = require(UI:WaitForChild("Reinf"))
local FlagsUI = require(UI:WaitForChild("Flags"))
local TreasureUI = require(UI:WaitForChild("Treasure"))
local NationWarUI = require(UI:WaitForChild("NationWar"))
local ForgeUI = require(UI:WaitForChild("Forge"))
local MonumentUI = require(UI:WaitForChild("Monument"))
local AntiairUI = require(UI:WaitForChild("Antiair"))
local WorkshopUI = require(UI:WaitForChild("Workshop"))
local SeaUI = require(UI:WaitForChild("SeaHunt"))
local Sea = require(script.Parent:WaitForChild("Sea"))
-- eventos especiais: Chuva de Suprimentos, Festival da Vitória e Dirigível Colosso
local Specials = require(UI:WaitForChild("Specials"))
local CityFest = require(script.Parent:WaitForChild("CityFest"))
CityFest.init(City.root)

-- ---------- tela de carregamento ----------

-- ---------- interface ----------
Hud.init()
Panels.init(Hud.root)
Guide.init()
Net.onToast = Hud.toast
Net.onAct = Sfx.onAct
City.onCollected = function(res: string, _amt: number, pos: Vector3)
	local sp, on = Cam.toScreen(pos)
	if on then
		Hud.flyRes(res, sp)
	end
end
Panels.hooks.onReplayHit = function()
	Sfx.play("cannon")
end
Panels.hooks.onReplayEnd = function(win: boolean)
	Sfx.play(win and "fanfare" or "boom")
end
Panels.hooks.onReveal = function(rarity: number)
	Sfx.play(rarity >= 2 and "fanfare" or "reward")
end
Hud.onBanner = function(big: string)
	Sfx.play(big == "lose" and "boom" or "fanfare")
end
World.onBoom = function()
	Sfx.play("boom")
end
City.onExtinguish = function()
	task.spawn(Net.act, "extinguish", {})
end
City.onBoom = function()
	Sfx.play("cannon")
end
Range.onBoom = function()
	Sfx.play("cannon")
end
City.onFirework = function()
	if Cam.view == "city" then
		Sfx.play("cannon")
	end
end
K.onPress = function()
	Sfx.play("click")
end

local view = "city"
local visiting: any = nil -- objeto do jogador cuja base está sendo visitada
local endVisit: () -> ()
local function setView(v: string)
	if visiting and v ~= "city" then
		endVisit()
	end
	view = v
	City.setVisible(v == "city")
	World.setVisible(v == "world")
	Cam.set(v)
	Hud.setView(v)
	Sfx.music(v)
	if v == "world" and Net.s then
		local h = Net.s.world.home
		Cam.focus(World.tilePos(h.x, h.y), true)
	end
end

local function openShop(tab: string?)
	Panels.open("shop", "Loja", Shop.shopPanel, tab or "gems")
end
Panels.hooks.openShop = openShop
Panels.hooks.rewards = function(rew)
	Hud.rewards(rew)
end
Hud.onRewards = function()
	Sfx.play("fanfare")
end
Panels.hooks.setView = setView
Panels.hooks.focusObj = function(o)
	if view ~= "world" then
		setView("world")
	end
	Cam.focus(World.objPos(o))
end

local function openSlot(id: string)
	local sl = Data.SLOT_BY_ID[id]
	if not sl then
		return
	end
	Panels.open("slot", Data.BUILDINGS[sl.type].name, Panels.slotPanel, id)
end
local function openObj(id: number)
	Panels.open("obj", "Mapa", Panels.objPanel, id)
end

-- botões do HUD
Hud.handlers.profile = function()
	Panels.open("profile", "Perfil", Panels.profilePanel)
end
Hud.handlers.shop = function(tab)
	openShop(tab)
end
Hud.handlers.arena = function()
	Panels.open("arena", "Arena de Guerra", Panels.arenaPanel)
end
Hud.handlers.museum = function()
	Panels.open("museum", "Museu de Guerra", Panels.museumPanel)
end
City.onMuseum = function()
	if not Panels.isOpen() then
		Hud.handlers.museum()
	end
end
Hud.handlers.xmas = function()
	Panels.open("xmas", "Trégua de Natal", Panels.xmasPanel)
end
City.onXmas = function()
	if not Panels.isOpen() then
		Hud.handlers.xmas()
	end
end
Hud.handlers.parade = function()
	Panels.open("parade", "Desfile Militar", Panels.paradePanel)
end
City.onParade = function()
	if not Panels.isOpen() then
		Hud.handlers.parade()
	end
end
City.onDrop = function(id: number)
	if not Panels.isOpen() then
		Panels.open("airdrop", "Ponte Aérea", Panels.airdropPanel, id)
	end
end
Hud.handlers.villages = function()
	Panels.open("villages", "Vilarejos", Panels.villageList)
end
Panels.hooks.focusVillage = function(id: number)
	Panels.close()
	if view ~= "world" then
		setView("world")
	end
	local p = World.villagePos(id)
	if p then
		Cam.focus(p)
		World.ping(p)
	end
end
Hud.handlers.mascots = function()
	Panels.open("mascots", "Mascotes de Guerra", Panels.mascotPanel)
end
Panels.hooks.focusMascot = function()
	Panels.close()
	if view ~= "city" then
		setView("city")
	end
	local p = Pets.pos()
	if p then
		Cam.focus(p)
		task.delay(0.6, function()
			Pets.cheer()
		end)
	end
end
Hud.handlers.hub = function()
	Panels.open("hub", "Atividades", Panels.hubPanel)
end
Hud.handlers.ops = function()
	Panels.open("ops", "Operações Especiais", Panels.opsPanel)
end
Hud.handlers.hist = function()
	Panels.open("hist", "Data Histórica", Panels.histPanel)
end
Hud.handlers.convoy = function()
	Panels.open("convoy", "Porto dos Comboios", Panels.convoyPanel)
end
City.onConvoy = function()
	if not Panels.isOpen() then
		Hud.handlers.convoy()
	end
end
Hud.handlers.space = function()
	Panels.open("space", "Corrida Espacial", Panels.spacePanel)
end
City.onSpace = function()
	if not Panels.isOpen() then
		Hud.handlers.space()
	end
end
Hud.handlers.campaign = function()
	Panels.open("campaign", "Campanha", Panels.campaignPanel)
end
Hud.handlers.login = function()
	Panels.open("login", "Login diário", Shop.loginPanel)
end
Hud.handlers.quests = function()
	Panels.open("quests", "Missões", Missions.questsPanel, "main")
end
Hud.handlers.missions = function()
	Panels.open("quests", "Missões", Missions.questsPanel, "daily")
end
Hud.handlers.mail = function()
	Panels.open("mail", "Correio", Missions.mailPanel)
end
Hud.handlers.event = function()
	Panels.open("event", "Evento da semana", Missions.eventPanel)
end
Hud.handlers.decor = function()
	Panels.open("decor", "Decorações da base", Panels.decorPanel)
end
Hud.handlers.wheel = function()
	Panels.open("wheel", "Roleta de Suprimentos", Missions.wheelPanel)
end
Hud.handlers.rank = function()
	Panels.open("rank", "Ranking", Missions.rankPanel)
end
Hud.handlers.toggleView = function()
	Panels.close()
	setView(view == "city" and "world" or "city")
end
Hud.handlers.heroes = function()
	Panels.open("heroes", "Comandantes", Panels.heroesPanel)
end
Hud.handlers.army = function()
	Panels.open("army", "Exército", Panels.armyPanel)
end
Hud.handlers.research = function()
	Panels.open("research", "Centro de Pesquisa", Panels.researchPanel)
end
Panels.hooks.alliance = Ally.panel
Hud.handlers.alliance = function()
	Panels.open("alliance", "Aliança", Ally.panel)
end
Hud.handlers.atw = function()
	Panels.open("atw", "Muralha do Atlântico", Atw.panel)
end
Hud.handlers.bonds = function()
	Panels.open("bonds", "Títulos de Guerra", Bonds.panel)
end
Panels.hooks.bonds = Hud.handlers.bonds
Hud.handlers.chron = function()
	Panels.open("chron", "Crônica da Guerra", Chron.panel)
end
-- Chat do Reino: faixa no HUD com a última mensagem
Hud.handlers.chat = function()
	Panels.open("kchat", "Chat do Reino", Chat.panel)
	Hud.chatLine(Chat.msgs[#Chat.msgs] and Chat.line(Chat.msgs[#Chat.msgs]) or "Chat do Reino", false)
end
Chat.onNew = function(m)
	Hud.chatLine(Chat.line(m), Chat.unread > 0)
end
Chat.onAlly = function()
	Panels.open("alliance", "Aliança", Ally.panel)
end
Hud.handlers.items = function()
	Panels.open("items", "Itens", Panels.itemsPanel)
end
Hud.handlers.reports = function()
	Panels.open("reports", "Relatórios", Panels.reportsPanel)
end
Hud.handlers.speed = function(kind, i)
	Panels.open("speed", "Acelerar", Panels.speedPanel, kind, i)
end
-- Trem Blindado: vai ao mapa, centraliza no trem e abre a janela dele
Hud.handlers.boss = function()
	local st = Net.s
	if not st then
		return
	end
	if G.castle(st) < Data.BOSS_HQ then
		Hud.toast("O Trem Blindado aparece no mapa a partir do QG " .. Data.BOSS_HQ .. ".", "info")
		return
	end
	for _, o in st.world.objs or {} do
		if o.k == "boss" then
			Panels.hooks.focusObj(o)
			openObj(o.id)
			return
		end
	end
	Hud.toast("O trem do dia ainda está chegando…", "info")
end
-- Apoio Aéreo: vai ao acampamento inimigo mais perto e abre a janela dele
Hud.handlers.air = function()
	local st = Net.s
	if not st then
		return
	end
	local o = AirUI.nearest(st)
	if o then
		Panels.hooks.focusObj(o)
		openObj(o.id)
	else
		Hud.toast("Nenhum acampamento inimigo no mapa agora.", "info")
	end
end
-- Reforços da Aliança
Hud.handlers.reinf = function()
	ReinfUI.open()
end
-- Território da Aliança: quadro das bandeiras e "ver no mapa"
Hud.handlers.flags = function()
	FlagsUI.open()
end
-- Caça ao Tesouro
Hud.handlers.treasure = function()
	TreasureUI.open()
end
-- Guerra das Nações
Hud.handlers.nwar = function()
	NationWarUI.open()
end
-- Forja de Campanha
Hud.handlers.forge = function()
	ForgeUI.open()
end
-- Monumento da Vitória
Hud.handlers.monu = function()
	MonumentUI.open()
end
-- Caça aos Submarinos
Hud.handlers.sea = function()
	SeaUI.open()
end
Sea.onShot = function()
	Sfx.play("cannon")
end
Sea.onHit = function()
	Sfx.play("boom")
end
Sea.onSink = function()
	Sfx.play("boom")
end
-- Oficina de Blindados
Hud.handlers.ws = function()
	WorkshopUI.open()
end
-- Defesa Antiaérea
Hud.handlers.flak = function()
	AntiairUI.open()
end
Flak.onShot = function()
	Sfx.play("cannon")
end
Flak.onHit = function()
	Sfx.play("boom")
end
-- Bônus de Guerra (na Loja, aba do Passe)
Hud.handlers.fund = function()
	openShop("pass")
end
Specials.wire({ Hud = Hud, Panels = Panels, World = World, City = City, CityFest = CityFest, Cam = Cam, Sfx = Sfx,
	rain = require(UI:WaitForChild("SupplyRain")), fest = require(UI:WaitForChild("Fest")), zep = require(UI:WaitForChild("Airship")),
	setView = function(v: string)
		setView(v)
	end, view = function(): string
		return view
	end, state = function()
		return Net.s
	end })
Panels.hooks.focusTile = function(x: number, y: number)
	Panels.close()
	if view ~= "world" then
		setView("world")
	end
	local p = World.tilePos(x, y)
	Cam.focus(p)
	World.ping(p)
end
-- Títulos do Reino: abre o Gabinete do Marechal
Hud.handlers.titles = function()
	TitlesUI.open()
end
-- atalhos do painel "Bem-vindo de volta"
Panels.hooks.go = function(go: string, tab: string?)
	Panels.close()
	task.defer(function()
		if go == "airdrop" then
			if view ~= "city" then
				setView("city")
			end
			Panels.open("airdrop", "Ponte Aérea", Panels.airdropPanel)
		elseif go == "quests" and tab then
			Panels.open("quests", "Missões", Missions.questsPanel, tab)
		elseif Hud.handlers[go] then
			Hud.handlers[go]()
		end
	end)
end
-- modo foto: interface escondida; "Giro" dá uma volta lenta em torno do ponto olhado
-- visita à base de outro jogador: a base 3D é montada com o resumo do cartão dele
endVisit = function()
	if not visiting then
		return
	end
	visiting = nil
	Hud.visit(nil)
	if Net.s then
		table.clear(Data.equippedSkins)
		for _, hd in Net.s.heroes do
			if type(hd.skin) == "string" then
				Data.equippedSkins[hd.id] = hd.skin
			end
		end
		City.update(Net.s)
	end
end
-- modelos do Blender chegam do servidor depois que a cidade e o mapa já foram montados: remonta os dois
pcall(function()
	ReplicatedStorage.ChildAdded:Connect(function(ch)
		if ch.Name == "Modelos3D" and Net.s then
			City.update(Net.s)
			World.reloadModels(Net.s)
		end
	end)
end)
Panels.hooks.objModel = World.modelFor
Panels.hooks.visit = function(o)
	Panels.close()
	local fs = G.visitState(o)
	if view ~= "city" then
		setView("city")
	end
	visiting = o
	if type(o.hero) == "table" and type(o.hero.id) == "string" then
		Data.equippedSkins[o.hero.id] = type(o.hero.skin) == "string" and o.hero.skin or nil
	end
	City.update(fs)
	Cam.focus(Vector3.new(84, 0, 84))
	local title = o.name .. " · QG " .. tostring(o.lvl or G.castle(fs))
	local function banner()
		local s = Net.s
		local why = nil
		if s and G.saluted(s, o.uid) then
			why = "🫡 Continência prestada"
		elseif s and G.saluteLeft(s) <= 0 then
			why = "🫡 Limite de hoje"
		end
		Hud.visit(title, endVisit, {
			text = "🫡 Prestar continência",
			why = why,
			onClick = function()
				local ok = Net.act("salute", { uid = o.uid })
				if ok and visiting == o then
					banner()
					local p = Pets.pos()
					if p then
						Pets.cheer("🫡")
					end
				end
			end,
		})
	end
	banner()
end
Panels.hooks.photo = function()
	Hud.photo(true, function()
		local f = Cam.getFocus()
		local cf = workspace.CurrentCamera.CFrame
		local off = cf.Position - f
		local r = math.max(40, Vector3.new(off.X, 0, off.Z).Magnitude)
		local h = math.max(18, off.Y)
		local a0 = math.atan2(off.X, off.Z)
		Cam.cinema(function(t: number)
			local a = a0 + t * 0.12
			return CFrame.lookAt(f + Vector3.new(math.sin(a) * r, h + math.sin(t * 0.3) * 4, math.cos(a) * r), f + Vector3.new(0, 4, 0))
		end, 60)
	end, function()
		Cam.stopCinema()
	end)
end
Hud.handlers.miniTap = function(x: number, y: number)
	local p = World.tilePos(x, y)
	Cam.focus(p)
	World.ping(p)
end
-- Visão do Reino (pergaminho com Fortes, Capital e vizinhos)
Hud.handlers.overview = function()
	if Net.s and Hud.root then
		OverviewUI.open(Hud.root, Net.s, function(x: number, y: number)
			if view ~= "world" then
				setView("world")
			end
			local p = World.tilePos(x, y)
			Cam.focus(p)
			World.ping(p)
		end)
	end
end
Hud.handlers.focusHome = function()
	if Net.s then
		local h = Net.s.world.home
		Cam.focus(World.tilePos(h.x, h.y))
	end
end

-- ---------- toques no mundo 3D ----------
local function tapOf(inst: Instance?): string?
	while inst and inst ~= workspace do
		local t = inst:GetAttribute("Tap")
		if type(t) == "string" then
			return t
		end
		inst = inst.Parent
	end
	return nil
end
Cam.include = { City.root, World.root, workspace.Terrain }
Cam.onTap = function(part, pos)
	if Panels.isOpen() or visiting then
		return
	end
	local t = tapOf(part)
	if not t then
		-- chão vazio do mapa-múndi: informações do lugar e transferência de base
		if Cam.view == "world" and pos and Net.s then
			local x = math.floor((pos.X - World.O.X) / World.WT)
			local y = math.floor((pos.Z - World.O.Z) / World.WT)
			if x >= 0 and y >= 0 and x < Data.MAP and y < Data.MAP then
				World.ping(World.tilePos(x, y))
				Panels.open("tile", "Mapa-múndi", Panels.tilePanel, x, y)
			end
		end
		return
	end
	local kind, arg = string.match(t, "^(%a+):(.+)$")
	if kind == "slot" and arg then
		openSlot(arg)
	elseif kind == "obj" and arg then
		local id = tonumber(arg)
		if id then
			openObj(id)
		end
	elseif kind == "vil" and arg then
		Panels.open("village", "Vilarejo", Panels.villagePanel, tonumber(arg))
	elseif kind == "drop" and arg then
		Panels.open("airdrop", "Ponte Aérea", Panels.airdropPanel, tonumber(arg))
	elseif kind == "decor" and arg then
		Panels.open("decor", "Decorações da base", Panels.decorPanel, tonumber(arg))
	elseif t == "guard" then
		GuardUI.open()
	elseif t == "arena" then
		Hud.handlers.arena()
	elseif t == "museum" then
		Hud.handlers.museum()
	elseif t == "ops" then
		Hud.handlers.ops()
	elseif t == "mascot" then
		Hud.handlers.mascots()
		Pets.cheer()
	elseif t == "parade" then
		Hud.handlers.parade()
	elseif t == "xmas" then
		Hud.handlers.xmas()
	elseif t == "space" then
		Hud.handlers.space()
	elseif t == "convoy" then
		Hud.handlers.convoy()
	elseif t == "ws" then
		Hud.handlers.ws()
	elseif t == "home" then
		setView("city")
	elseif Hud.handlers[t] then
		Hud.handlers[t]()
	end
end
City.onSlot = openSlot
City.onArena = function()
	if not Panels.isOpen() then
		Hud.handlers.arena()
	end
end
City.onCollect = function(id: string)
	task.spawn(Net.act, "collect", { slot = id })
end

-- ---------- tutorial ----------
Guide.getState = function()
	return Net.s
end
Guide.getView = function()
	return view
end
Guide.panelName = function()
	return Panels.cur and Panels.isOpen() and Panels.cur.name or nil
end
Guide.panelArg = function()
	return Panels.cur and Panels.cur.args and Panels.cur.args[1]
end
Guide.slotPos = City.slotPos
Guide.objPos = World.objPos
Guide.toScreen = Cam.toScreen
Guide.focus = function(p: Vector3)
	Cam.focus(p)
end

-- ---------- estado vindo do servidor ----------
local first = true
local lastCastle: number? = nil
local nationAsked = false
local storyShownFor = 0
local lastIncoming = 0
local fxOn: boolean? = nil
local langAsked = false
Net.on(function(s, events)
	if s.settings.lang and s.settings.lang ~= Lang.lang then
		Lang.set(s.settings.lang)
	end
	Sfx.apply(s.settings)
	Sky.setEnabled(s.settings.daynight ~= false)
	Weather.setEnabled(s.settings.weather ~= false)
	-- sombras e efeitos: desligados = modo leve para celulares mais fracos
	local fx = s.settings.fx ~= false
	if fx ~= fxOn then
		fxOn = fx
		local light = game:GetService("Lighting")
		light.GlobalShadows = fx
		for _, nm in { "Foco", "Raios", "Bloom" } do
			local e = light:FindFirstChild(nm)
			if e and e:IsA("PostEffect") then
				e.Enabled = fx
			end
		end
		pcall(function()
			workspace.Terrain.Decoration = fx
		end)
		Anim.lite = not fx
	end
	-- primeira vez: se o aparelho estiver lento, liga o modo leve sozinho
	Perf.start(s.settings.fx, function(f: number)
		Net.act("setting", { key = "fx", value = false })
		Hud.toast("Modo leve ligado: seu aparelho estava lento (" .. math.floor(f) .. " quadros/s). Dá para mudar no Perfil → Configurações.", "good")
	end)
	if #s.incoming > lastIncoming then
		Sfx.play("alarm")
	end
	lastIncoming = #s.incoming
	World.state = s
	-- uniformes vestidos (retratos e estátuas leem daqui)
	table.clear(Data.equippedSkins)
	for _, hd in s.heroes do
		if type(hd.skin) == "string" then
			Data.equippedSkins[hd.id] = hd.skin
		end
	end
	if not visiting then
		City.update(s)
	end
	World.update(s)
	Hud.minimap(s)
	Hud.update(s)
	Specials.onState(s, events)
	if Panels.isOpen() then
		Panels.refresh()
	end
	if events then
		local hadBig = false
		for _, e in events do
			if e.fx and e.fx.t == "trained" then
				City.troopsOut(e.fx.ty, e.fx.tier, e.fx.n)
			end
			if e.fx and e.fx.t == "assist" and not visiting then
				City.supplyTruck(e.fx.dir, e.fx.res)
			end
			if e.fx and e.fx.t == "air" and World.airStrike then
				local h = s.world.home
				World.airStrike(e.fx.x, e.fx.y, h and World.tilePos(h.x, h.y) or nil)
			end
			if e.fx and e.fx.t == "title" then
				Sfx.play("fanfare")
				TitlesUI.ceremony(Hud.root, e.fx.id, e.fx.by)
			end
			if e.fx and e.fx.t == "monu" then
				Sfx.play("fanfare")
				MonumentUI.unveil(Hud.root, e.fx.stage)
			end
			if e.fx and e.fx.t == "ws" then
				Sfx.play("build")
				WorkshopUI.rollout(Hud.root, e.fx.id, e.fx.lv)
			end
			if e.fx and e.fx.t == "forge" then
				Sfx.play("build")
				ForgeUI.anvil(Hud.root, e.fx.set, e.fx.slot)
			end
			if e.fx and e.fx.t == "treasure" then
				Sfx.play("fanfare")
				if World.digReveal then
					World.digReveal(e.fx.x, e.fx.y, e.fx.tier)
				end
				TreasureUI.reveal(Hud.root, e.fx.tier, e.fx.ic, e.fx.label)
			end
			if e.fx and e.fx.t == "relic" then
				Panels.relicReveal(e.fx.id)
			end
			if e.fx and e.fx.t == "tp" then
				local p = World.tilePos(e.fx.x, e.fx.y)
				Cam.focus(p)
				World.ping(p)
			end
			if e.fx and e.fx.t == "village" then
				-- bandeira sobe no vilarejo libertado, com fogos
				World.update(s)
				World.villageFx(e.fx.id)
				if view == "world" and not Panels.isOpen() then
					Cam.focus(World.tilePos(e.fx.x, e.fx.y))
				end
			end
			if e.fx and e.fx.t == "mine" then
				Sfx.play(e.fx.boom and "boom" or "fanfare")
			end
			if e.fx and e.fx.t == "mascot" then
				-- o mascote novo aparece na praça e pula de alegria
				City.update(s)
				task.delay(0.3, function()
					Pets.cheer()
				end)
			end
			if e.fx and e.fx.t == "op" and e.fx.go == "out" then
				-- fecha o painel e mostra o helicóptero decolando do heliponto
				Panels.close()
				if Cam.view ~= "city" then
					setView("city")
				end
				City.update(s)
				local pad = Heli.PAD
				Cam.cinema(function(tt: number)
					local p = Heli.pos()
					local eye = pad + Vector3.new(26 + tt * 2, 12 + tt * 2.4, 30 - tt)
					return CFrame.lookAt(eye, p + Vector3.new(0, 2, 0))
				end, 6.5)
			end
			if e.fx and e.fx.t == "convoy" then
				-- fecha o painel e mostra o navio saindo do porto
				Panels.close()
				if Cam.view ~= "city" then
					setView("city")
				end
				Cam.focus(Scene.HARBOR + Vector3.new(30, 0, 10))
			end
			if e.fx and e.fx.t == "launch" then
				-- fecha o painel e mostra a decolagem na plataforma
				Panels.close()
				if Cam.view ~= "city" then
					setView("city")
				end
				Cam.focus(Scene.SPACE + Vector3.new(0, 0, 20))
				local dur = City.launch(e.fx.i)
				if dur > 0 then
					-- câmera baixa ao lado da rampa, olhando o foguete subir
					local pad = Scene.SPACE
					local eye = pad + Vector3.new(-46, 8, 58)
					Cam.cinema(function(t: number)
						local p = City.launchPos() or (pad + Vector3.new(0, 20, 0))
						local back = math.min(60, t * 6)
						return CFrame.lookAt(eye + Vector3.new(-back * 0.6, back * 0.3, back), p + Vector3.new(0, 10, 0))
					end, dur)
				end
			end
			if e.fx and e.fx.t == "parade" then
				-- fecha o painel e leva a câmera até a tribuna para assistir
				Panels.close()
				if Cam.view ~= "city" then
					setView("city")
				end
				Cam.focus(Scene.TRIBUNE + Vector3.new(14, 0, 10))
				City.parade(e.fx.best or {})
			end
			if e.fx and e.fx.t == "range" then
				-- Campo de Tiro: corte seco para a pista, o projétil voa e o resultado aparece na queda
				Panels.close()
				local dur, camFn, land = Range.fire(e.fx)
				Cam.cinema(camFn, dur, true)
				local msg, kind = e.msg, e.kind
				task.delay(land, function()
					Hud.toast(msg, kind)
				end)
				task.delay(dur, function()
					if not Panels.isOpen() then
						Panels.open("quests", "Missões", Missions.questsPanel, "range")
					end
				end)
			elseif e.fx and e.fx.t == "siege" then
				-- cerco no portão; o resultado aparece no fim da animação
				if Cam.view ~= "city" then
					setView("city")
				end
				Panels.close()
				Cam.focus(Vector3.new(206, 0, Scene.AVE_Z))
				-- a própria animação do cerco (Siege) cuida da câmera de cinema
				local d = City.siege(e.fx.def, e.fx.tier or 1)
				local big, msg = e.big, e.msg
				hadBig = true
				task.delay(d, function()
					Hud.banner(big, msg)
				end)
			elseif e.big then
				hadBig = true
				Hud.banner(e.big, e.msg)
			else
				Hud.toast(e.msg, e.kind)
			end
		end
		local last = events[#events]
		if last and not hadBig then
			Sfx.play(last.kind == "bad" and "bad" or (last.kind == "good" and "good" or "tab"))
		end
	end
	-- QG subiu durante a partida: mostra os recursos novos daquele nível
	local castleNow = G.castle(s)
	if lastCastle and castleNow > lastCastle then
		for lv = lastCastle + 1, castleNow do
			local has = false
			for _, u in Data.UNLOCKS do
				if u.hq == lv then
					has = true
				end
			end
			if has then
				task.delay(3.5, function()
					if not Panels.isOpen() then
						Panels.open("unlocks", "Novos recursos", Panels.unlockPanel, lv)
					end
				end)
			end
		end
	end
	lastCastle = castleNow
	if first then
		first = false
		task.spawn(Chat.fetch)
		Cam.fit(workspace.CurrentCamera.ViewportSize.X)
		setView("city")
		hideLoading()
		if s.settings == nil or s.settings.intro ~= false then
			Cam.intro(4.2)
			local closeIntro = Hud.introTitle(s.name, 3.6)
			Sfx.play("fanfare")
			local conn: RBXScriptConnection? = nil
			conn = UserInputService.InputBegan:Connect(function()
				if closeIntro then
					closeIntro()
				end
				if conn then
					conn:Disconnect()
				end
			end)
		end
		-- voltou depois de um tempo fora: resumo do que ficou pronto
		if s.away and G.now() - s.away.at < 120 and G.castle(s) >= 2 and #G.awayList(s) > 0 then
			local wait = (s.settings == nil or s.settings.intro ~= false) and 4.6 or 1
			task.delay(wait, function()
				if not Panels.isOpen() then
					Panels.open("welcome", "Bem-vindo de volta", Panels.welcomePanel)
				end
			end)
		end
		-- primeira vez no jogo: escolher o idioma (dá para trocar depois em Configurações)
		if s.settings.lang == nil and not langAsked then
			langAsked = true
			Hud.langPicker(Lang.lang, function(lg: string)
				Lang.set(lg)
				Net.act("setting", { key = "lang", value = lg })
			end)
		end
		if s.studio and not s.saving then
			Hud.toast("Studio: ative 'Enable Studio Access to API Services' para salvar o progresso.", "bad")
		end
	end
	-- escolha da nação: abre sozinha uma vez, depois do primeiro capítulo da história e do QG 2
	if not s.nation and not nationAsked and (s.storySeen or 0) >= 1 and G.castle(s) >= 2 and not Panels.isOpen() then
		nationAsked = true
		Panels.open("nation", "Escolha sua nação", Panels.nationPanel)
	end
	-- capítulo novo da história: abre sozinho quando nenhuma janela está aberta
	local n = G.storyUnlocked(s)
	if n > (s.storySeen or 0) and not Panels.isOpen() and storyShownFor ~= n then
		storyShownFor = n
		local nxt = (s.storySeen or 0) + 1
		local ch = Data.STORY[nxt]
		if ch then
			Panels.open("story", ch.title, Panels.storyPanel, nxt)
		end
	end
end)

-- relógios do HUD e coordenadas do mapa
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.25 then
		return
	end
	acc = 0
	Hud.tickTimers()
	if view == "world" then
		local f = Cam.getFocus() - Cam.WORLD_ORIGIN
		Hud.setCoords(math.floor(f.X / 10), math.floor(f.Z / 10))
		Hud.miniFocus(f.X / 10 - 0.5, f.Z / 10 - 0.5)
	end
end)

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	Cam.fit(workspace.CurrentCamera.ViewportSize.X)
end)
