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
local Loading = require(script.Parent:WaitForChild("UI"):WaitForChild("Loading"))
Loading.show(playerGui)
-- completa a barra e some com um fade quando o primeiro estado chega
local function hideLoading()
	Loading.hide()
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
local ArsenalUI = ForgeUI.Arsenal
local FxUI = require(UI:WaitForChild("Fx"))
local MonumentUI = require(UI:WaitForChild("Monument"))
local AntiairUI = require(UI:WaitForChild("Antiair"))
local WorkshopUI = require(UI:WaitForChild("Workshop"))
local SeaUI = require(UI:WaitForChild("SeaHunt"))
local Sea = require(script.Parent:WaitForChild("Sea"))
-- eventos especiais: Chuva de Suprimentos, Festival da Vitória e Dirigível Colosso
local Specials = require(UI:WaitForChild("Specials"))
local CityFest = require(script.Parent:WaitForChild("CityFest"))
local Pigeon = require(script.Parent:WaitForChild("Pigeon"))
local PigeonMail = require(UI:WaitForChild("PigeonMail"))
local MazeUI = require(UI:WaitForChild("Maze"))
local NewYearUI = require(UI:WaitForChild("NewYear"))
local AlbumUI = require(UI:WaitForChild("Album"))
local TruceUI = require(UI:WaitForChild("Truce"))
local TrucePitch = require(script.Parent:WaitForChild("TrucePitch"))
local XmasDecor = require(script.Parent:WaitForChild("XmasDecor"))
local SleighFly = require(script.Parent:WaitForChild("SleighFly"))
local FishingUI = require(UI:WaitForChild("Fishing"))
local FishPier = require(script.Parent:WaitForChild("FishPier"))
local RallyUI = require(UI:WaitForChild("Rally"))
local RallyTrack = require(script.Parent:WaitForChild("RallyTrack"))
local GardenUI = require(UI:WaitForChild("Garden"))
local Garden3D = require(script.Parent:WaitForChild("Garden3D"))
local LiftPlanes = require(script.Parent:WaitForChild("LiftPlanes"))
local MemoUI = require(UI:WaitForChild("Memo"))
local MemoTent = require(script.Parent:WaitForChild("MemoTent"))
local SpyKiosk = require(script.Parent:WaitForChild("SpyKiosk"))
local LabHouse = require(script.Parent:WaitForChild("LabHouse"))
local MergeFactory = require(script.Parent:WaitForChild("MergeFactory"))
local BingoTent = require(script.Parent:WaitForChild("BingoTent"))
local VaultBank = require(script.Parent:WaitForChild("VaultBank"))
local GlideField = require(script.Parent:WaitForChild("GlideField"))
local DerbyTrack = require(script.Parent:WaitForChild("DerbyTrack"))
local WarRoom = require(script.Parent:WaitForChild("WarRoom"))
local NavyPond = require(script.Parent:WaitForChild("NavyPond"))
local HillBoard = require(script.Parent:WaitForChild("HillBoard"))
local HeraldHall = require(script.Parent:WaitForChild("HeraldHall"))
local PipeWorks = require(script.Parent:WaitForChild("PipeWorks"))
local CrateYard = require(script.Parent:WaitForChild("CrateYard"))
local XmasTree = require(script.Parent:WaitForChild("XmasTree"))
local ReversiHall = require(script.Parent:WaitForChild("ReversiHall"))
local MosaicTower = require(script.Parent:WaitForChild("MosaicTower"))
local JamYard = require(script.Parent:WaitForChild("JamYard"))
local DamasCourt = require(script.Parent:WaitForChild("DamasCourt"))
local CircuitArena = require(script.Parent:WaitForChild("CircuitArena"))
local SnowmanGiant = require(script.Parent:WaitForChild("SnowmanGiant"))
local AdventHouse = require(script.Parent:WaitForChild("AdventHouse"))
local SnowFort = require(script.Parent:WaitForChild("SnowFort"))
local HeroHall = require(script.Parent:WaitForChild("HeroHall"))
local SpyUI = require(UI:WaitForChild("Spy"))
local LiftUI = require(UI:WaitForChild("Lift"))
local LabUI = require(UI:WaitForChild("Lab"))
local MergeUI = require(UI:WaitForChild("Merge"))
local BingoUI = require(UI:WaitForChild("Bingo"))
local SafeUI = require(UI:WaitForChild("Safe"))
local GlideUI = require(UI:WaitForChild("Glide"))
local DerbyUI = require(UI:WaitForChild("Derby"))
local DuelUI = require(UI:WaitForChild("Duel"))
local PuzzleUI = require(UI:WaitForChild("Puzzle"))
local NavyUI = require(UI:WaitForChild("Navy"))
local HillUI = require(UI:WaitForChild("Hill"))
local SudokuUI = require(UI:WaitForChild("Sudoku"))
local PipeUI = require(UI:WaitForChild("Pipe"))
local CratesUI = require(UI:WaitForChild("Crates"))
local LightsUI = require(UI:WaitForChild("Lights"))
local ReversiUI = require(UI:WaitForChild("Reversi"))
local MosaicUI = require(UI:WaitForChild("Mosaic"))
local JamUI = require(UI:WaitForChild("Jam"))
local DamasUI = require(UI:WaitForChild("Damas"))
local CircuitUI = require(UI:WaitForChild("Circuit"))
local SnowUI = require(UI:WaitForChild("Snow"))
local AdventUI = require(UI:WaitForChild("Advent"))
local SnowballUI = require(UI:WaitForChild("Snowball"))
local NewYearSky = require(script.Parent:WaitForChild("NewYearSky"))
CityFest.init(City.root)

-- ---------- tela de carregamento ----------

-- ---------- interface ----------
Loading.setProgress(0.7)
Hud.init()
Panels.init(Hud.root)
Loading.setProgress(0.85)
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
local holdHints = 0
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
		-- dica do movimento livre nas primeiras vezes que abre o mapa
		holdHints += 1
		if holdHints <= 3 then
			task.delay(1.2, function()
				if view == "world" then
					Hud.toast("🚩 Dica: toque e segure num lugar do mapa para mandar tropas para lá. Toque no seu exército para mudar o destino.", "info")
				end
			end)
		end
	end
end

local function openShop(tab: string?, focus: string?)
	Panels.open("shop", "Loja", Shop.shopPanel, tab or "gems", focus)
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
	-- Arsenal construído: o toque no prédio abre a oficina direto (melhorar o prédio fica no botão da Forja)
	local st = Net.s
	if sl.type == "arsenal" and st and G.featureOn(st, "arsenal") and G.lvl(st, id) >= 1 and not G.buildingInQueue(st, id) then
		ArsenalUI.open()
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
-- Pesquisa e Aliança liberam no QG 5: a aba mostra o cadeado e o toque explica
local function gateToast(fid: string): boolean
	local st = Net.s
	local err = st and G.featureErr(st, fid)
	if err then
		Hud.toast("🔒 " .. err, "info")
		return true
	end
	return false
end
Hud.handlers.research = function()
	if gateToast("research") then
		return
	end
	Panels.open("research", "Centro de Pesquisa", Panels.researchPanel)
end
Panels.hooks.alliance = Ally.panel
Hud.handlers.alliance = function()
	if gateToast("alliance") then
		return
	end
	Panels.open("alliance", "Aliança", Ally.panel)
end
-- Arsenal: equipamento para todo o exército (QG 5)
Hud.handlers.arsenal = function()
	ArsenalUI.open()
end
Panels.hooks.arsenal = Hud.handlers.arsenal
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
Hud.handlers.intercept = function(incId)
	Panels.open("march", "Interceptar ofensiva", Panels.marchPanel, incId, "icpt")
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
Hud.handlers.pigeon = PigeonMail.open
Hud.handlers.maze = MazeUI.open
Hud.handlers.newyear = NewYearUI.open
Hud.handlers.album = AlbumUI.open
AlbumUI.rootFn = function()
	return Hud.root
end
Hud.handlers.truce = TruceUI.open
TruceUI.rootFn = function()
	return Hud.root
end
TrucePitch.onTap = TruceUI.open
Hud.handlers.fishing = FishingUI.open
FishPier.onTap = FishingUI.open
FishingUI.rootFn = function()
	return Hud.root
end
FishingUI.soundHook = function(n)
	Sfx.play(n)
end
Hud.handlers.rally = RallyUI.open
RallyTrack.onTap = RallyUI.open
RallyUI.rootFn = function()
	return Hud.root
end
RallyUI.soundHook = function(n)
	Sfx.play(n)
end
Hud.handlers.garden = GardenUI.open
Garden3D.onTap = GardenUI.open
GardenUI.rootFn = function()
	return Hud.root
end
GardenUI.soundHook = function(n)
	Sfx.play(n)
end
Hud.handlers.memo = MemoUI.open
MemoTent.onTap = MemoUI.open
SpyKiosk.onTap = SpyUI.open
Hud.handlers.spy = SpyUI.open
SpyUI.rootFn = function()
	return Hud.root
end
SpyUI.soundHook = function(n)
	Sfx.play(n)
end
Hud.handlers.lift = LiftUI.open
Hud.handlers.lab = LabUI.open
Hud.handlers.merge = MergeUI.open
MergeFactory.onTap = MergeUI.open
Hud.handlers.bingo = BingoUI.open
BingoTent.onTap = BingoUI.open
Hud.handlers.safe = SafeUI.open
VaultBank.onTap = SafeUI.open
Hud.handlers.glide = GlideUI.open
GlideField.onTap = GlideUI.open
Hud.handlers.derby = DerbyUI.open
DerbyTrack.onTap = DerbyUI.open
Hud.handlers.duel = DuelUI.open
Hud.handlers.puzzle = PuzzleUI.open
Hud.handlers.navy = NavyUI.open
NavyPond.onTap = NavyUI.open
Hud.handlers.hill = HillUI.open
HillBoard.onTap = HillUI.open
Hud.handlers.sudoku = SudokuUI.open
HeraldHall.onTap = SudokuUI.open
Hud.handlers.pipe = PipeUI.open
PipeWorks.onTap = PipeUI.open
Hud.handlers.crates = CratesUI.open
CrateYard.onTap = CratesUI.open
Hud.handlers.lights = LightsUI.open
XmasTree.onTap = LightsUI.open
Hud.handlers.reversi = ReversiUI.open
ReversiHall.onTap = ReversiUI.open
ReversiUI.rootFn = function()
	return Hud.root
end
ReversiUI.soundHook = function(n)
	Sfx.play(n)
end
Hud.handlers.mosaic = MosaicUI.open
MosaicTower.onTap = MosaicUI.open
MosaicUI.rootFn = function()
	return Hud.root
end
MosaicUI.soundHook = function(n)
	Sfx.play(n)
end
Hud.handlers.jam = JamUI.open
JamYard.onTap = JamUI.open
JamUI.rootFn = function()
	return Hud.root
end
JamUI.soundHook = function(n)
	Sfx.play(n)
end
Hud.handlers.damas = DamasUI.open
SleighFly.onTap = function()
	Panels.act("sleighCatch")
end
DamasCourt.onTap = DamasUI.open
DamasUI.rootFn = function()
	return Hud.root
end
DamasUI.soundHook = function(n)
	Sfx.play(n)
end
Hud.handlers.circuit = CircuitUI.open
CircuitArena.onTap = CircuitUI.open
Hud.handlers.snow = SnowUI.open
Hud.handlers.advent = AdventUI.open
AdventUI.rootFn = function()
	return Hud.root
end
AdventUI.soundHook = function(n)
	Sfx.play(n)
end
SnowmanGiant.onTap = SnowUI.open
AdventHouse.onTap = AdventUI.open
Hud.handlers.snowball = SnowballUI.open
SnowballUI.rootFn = function()
	return Hud.root
end
SnowballUI.soundHook = function(n)
	Sfx.play(n)
end
SnowFort.onTap = SnowballUI.open
HeroHall.onTap = function()
	Hud.handlers.heroes()
end
SnowUI.rootFn = function()
	return Hud.root
end
SnowUI.soundHook = function(n)
	Sfx.play(n)
end
CircuitUI.rootFn = function()
	return Hud.root
end
CircuitUI.soundHook = function(n)
	Sfx.play(n)
end
CircuitUI.openGame = function(id)
	local h = Hud.handlers[id]
	if h then
		h()
	end
end
LightsUI.rootFn = function()
	return Hud.root
end
LightsUI.soundHook = function(n)
	Sfx.play(n)
end
CratesUI.rootFn = function()
	return Hud.root
end
CratesUI.soundHook = function(n)
	Sfx.play(n)
end
PipeUI.rootFn = function()
	return Hud.root
end
PipeUI.soundHook = function(n)
	Sfx.play(n)
end
SudokuUI.rootFn = function()
	return Hud.root
end
SudokuUI.soundHook = function(n)
	Sfx.play(n)
end
HillUI.rootFn = function()
	return Hud.root
end
HillUI.soundHook = function(n)
	Sfx.play(n)
end
NavyUI.rootFn = function()
	return Hud.root
end
NavyUI.soundHook = function(n)
	Sfx.play(n)
end
WarRoom.onDuel = DuelUI.open
WarRoom.onPuzzle = PuzzleUI.open
PuzzleUI.rootFn = function()
	return Hud.root
end
PuzzleUI.soundHook = function(n)
	Sfx.play(n)
end
DuelUI.rootFn = function()
	return Hud.root
end
DuelUI.soundHook = function(n)
	Sfx.play(n)
end
DerbyUI.rootFn = function()
	return Hud.root
end
DerbyUI.soundHook = function(n)
	Sfx.play(n)
end
GlideUI.rootFn = function()
	return Hud.root
end
GlideUI.soundHook = function(n)
	Sfx.play(n)
end
SafeUI.rootFn = function()
	return Hud.root
end
SafeUI.soundHook = function(n)
	Sfx.play(n)
end
BingoUI.rootFn = function()
	return Hud.root
end
BingoUI.soundHook = function(n)
	Sfx.play(n)
end
MergeUI.rootFn = function()
	return Hud.root
end
MergeUI.soundHook = function(n)
	Sfx.play(n)
end
LabHouse.onTap = LabUI.open
LabUI.rootFn = function()
	return Hud.root
end
LabUI.soundHook = function(n)
	Sfx.play(n)
end
LiftUI.rootFn = function()
	return Hud.root
end
LiftUI.soundHook = function(n)
	Sfx.play(n)
end
MemoUI.rootFn = function()
	return Hud.root
end
MemoUI.soundHook = function(n)
	Sfx.play(n)
end
TruceUI.soundHook = function(n)
	Sfx.play(n)
end
MazeUI.revealHook = function(head, ic, label, col)
	Sfx.play("fanfare")
	Specials.reveal(Hud.root, head, ic, label, col)
end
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
-- ---------- movimento livre de tropas ----------
local Orders = require(UI:WaitForChild("Orders"))
local pickMid: number? = nil -- exército esperando o novo destino
local function endPick()
	pickMid = nil
	World.selected = nil
	Orders.banner(nil, nil)
end
Panels.hooks.pickDest = function(mid: number)
	if view ~= "world" then
		setView("world")
	end
	pickMid = mid
	World.selected = mid
	Orders.banner(Hud.root, "🎯 Toque no novo destino: um lugar do mapa, um inimigo ou um recurso", endPick)
end
Panels.hooks.focusTile = function(x: number, y: number)
	if view ~= "world" then
		setView("world")
	end
	local p = World.tilePos(math.floor(x + 0.5), math.floor(y + 0.5))
	Cam.focus(p)
	World.ping(p)
end
local function tileOf(pos: Vector3?): (number?, number?)
	if not pos then
		return nil, nil
	end
	local x = math.floor((pos.X - World.O.X) / World.WT)
	local y = math.floor((pos.Z - World.O.Z) / World.WT)
	if x >= 0 and y >= 0 and x < Data.MAP and y < Data.MAP then
		return x, y
	end
	return nil, nil
end
-- o exército escolhido recebe o destino tocado (o servidor confere tudo)
local function pickAt(t: string?, pos: Vector3?)
	local mid = pickMid
	if not mid or not Net.s then
		return
	end
	local kind, arg = string.match(t or "", "^(%a+):(.+)$")
	local ok = false
	if kind == "obj" and arg then
		local id = tonumber(arg)
		local o = id and G.objAt(Net.s, id)
		if o then
			ok = Net.act("redirect", { id = mid, target = o.id, type = o.k == "node" and "gather" or "attack" })
		end
	elseif kind == "march" then
		return
	else
		local x, y = tileOf(pos)
		if x and y then
			World.ping(World.tilePos(x, y))
			ok = Net.act("redirect", { id = mid, x = x, y = y })
		end
	end
	if ok then
		Sfx.play("click")
		endPick()
	end
end
-- a ordem é cancelada se o exército voltou ou se a tela saiu do mapa-múndi
RunService.Heartbeat:Connect(function()
	local mid = pickMid
	if not mid then
		return
	end
	local alive = false
	for _, m in Net.s and Net.s.marches or {} do
		if m.id == mid and (m.phase == "out" or m.phase == "camp") then
			alive = true
		end
	end
	if not alive or Cam.view ~= "world" or visiting then
		endPick()
	end
end)
Cam.holdProgress = function(k: number, p: Vector2?)
	if Cam.view ~= "world" or Panels.isOpen() or visiting then
		Orders.holdRing(Hud.root, 0, nil)
		return
	end
	Orders.holdRing(Hud.root, k, p)
end
-- toque e segure no mapa-múndi: manda tropas para o lugar (ou dá o destino ao exército escolhido)
Cam.onHold = function(part, pos)
	if Panels.isOpen() or visiting or Cam.view ~= "world" or not Net.s then
		return
	end
	local t = tapOf(part)
	if pickMid then
		pickAt(t, pos)
		return
	end
	local kind, arg = string.match(t or "", "^(%a+):(.+)$")
	if kind == "obj" and arg then
		local id = tonumber(arg)
		if id then
			openObj(id)
		end
		return
	elseif kind == "march" and arg then
		Panels.open("orders", "Exército", Panels.armyOrders, tonumber(arg))
		return
	end
	local x, y = tileOf(pos)
	if x and y then
		World.ping(World.tilePos(x, y))
		Panels.open("move", "Mover tropas", Panels.movePanel, x, y)
	end
end
Cam.onTap = function(part, pos)
	if Panels.isOpen() or visiting then
		return
	end
	local t = tapOf(part)
	if pickMid and Cam.view == "world" then
		pickAt(t, pos)
		return
	end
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
	elseif kind == "march" and arg then
		Panels.open("orders", "Exército", Panels.armyOrders, tonumber(arg))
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
local lastReportId: number? = nil
-- relatório novo de batalha com habilidade sua: aviso discreto com o nome do golpe (e o cerco, se houve)
local function reportToast(s)
	local top = s.reports and s.reports[1]
	local tid = top and tonumber(top.id) or 0
	if lastReportId == nil or visiting then
		lastReportId = tid
		return
	end
	local prev = lastReportId :: number
	if tid <= prev then
		lastReportId = tid
		return
	end
	lastReportId = tid
	for _, r in s.reports do
		if (tonumber(r.id) or 0) <= prev then
			break
		end
		local mine = r.swap and 2 or 1
		local best, dmg, siege = nil, 0, nil
		for _, e in (type(r.ev) == "table" and r.ev or {}) do
			if type(e) == "table" then
				if e.kind == "skill" and e.side == mine then
					if not best then
						best = e.name
					end
					if e.name == best then
						dmg += tonumber(e.dmg) or 0
					end
				elseif e.kind == "siege" and mine == 1 then
					siege = tonumber(e.pct)
				end
			end
		end
		if best then
			FxUI.skillToast(Hud.root, tostring(best), dmg, true, siege and ("🏰 Cerco +" .. siege .. "%") or nil)
			return
		end
	end
end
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
	reportToast(s)
	-- Pombo-Correio rodeando o QG quando há carta esperando
	Pigeon.update(if visiting then nil else s, City.root, City.slotPos("hq"))
	-- Réveillon: fogos sobre a base durante o evento
	NewYearSky.update(if visiting then nil else City.root, City.slotPos("hq"))
	-- minijogos desligados nesta versão (ou ainda trancados pelo QG) não montam nada na base: menos peças no celular
	local function sceneRoot(...: string): Instance?
		if visiting then
			return nil
		end
		for _, fid in { ... } do
			if G.featureOn(s, fid) then
				return City.root
			end
		end
		return nil
	end
	TrucePitch.update(G.featureOn(s, "truce") and City.root or nil)
	XmasDecor.update(City.root)
	SleighFly.update(sceneRoot("sleigh"), s)
	FishPier.update(sceneRoot("fishing"))
	RallyTrack.update(sceneRoot("rally"))
	Garden3D.update(sceneRoot("garden"), s)
	LiftPlanes.update(sceneRoot("lift"), s)
	MemoTent.update(sceneRoot("memo"), G.castle(s))
	SpyKiosk.update(sceneRoot("spy"), G.castle(s))
	LabHouse.update(sceneRoot("inventos"), G.castle(s))
	MergeFactory.update(sceneRoot("merge"), G.castle(s))
	BingoTent.update(sceneRoot("bingo"), G.castle(s))
	VaultBank.update(sceneRoot("safe"), G.castle(s))
	GlideField.update(sceneRoot("glide"), G.castle(s))
	DerbyTrack.update(sceneRoot("derby"), G.castle(s))
	WarRoom.update(sceneRoot("duel", "puzzle"), G.castle(s))
	NavyPond.update(sceneRoot("navy"), G.castle(s))
	HillBoard.update(sceneRoot("hill"), G.castle(s))
	HeraldHall.update(sceneRoot("sudoku"), G.castle(s))
	PipeWorks.update(sceneRoot("pipe"), G.castle(s))
	CrateYard.update(sceneRoot("crates"), G.castle(s))
	ReversiHall.update(sceneRoot("reversi"), G.castle(s))
	MosaicTower.update(sceneRoot("mosaic"), G.castle(s))
	JamYard.update(sceneRoot("jam"), G.castle(s))
	DamasCourt.update(sceneRoot("damas"), G.castle(s))
	CircuitArena.update(sceneRoot("circuit"), G.castle(s))
	-- Labirinto das Trincheiras (cenário fixo da base): sai junto com o minijogo
	if not G.featureOn(s, "maze") then
		local mz = City.root:FindFirstChild("LabirintoTrincheiras")
		if mz then
			mz:Destroy()
		end
	end
	do
		local ld = G.lightsState(s)
		XmasTree.update(sceneRoot("lights"), G.castle(s), ld.hung, ld.star)
		SnowmanGiant.update(sceneRoot("snow"), G.castle(s), G.snowState(s).stage)
		local _, adDay = G.Advent.today(G.now())
		AdventHouse.update(sceneRoot("advent"), G.castle(s), G.adventState(s), if G.adventReady(s) > 0 then adDay else 0)
		SnowFort.update(sceneRoot("snowball"), G.castle(s), G.snowballState(s).wins)
		HeroHall.update(if visiting then nil else City.root, s)
	end
	for _, e in events or {} do
		if e.fx and e.fx.t == "pigeon" then
			Sfx.play("fanfare")
			Specials.reveal(Hud.root, "🕊️  CARTA DO POMBO-CORREIO", e.fx.ic, e.fx.label, "#ffe69a")
		elseif e.fx and e.fx.t == "eqItem" then
			-- Arsenal: peça pronta na forja (faixa na cor da raridade)
			local ic, label, col = ArsenalUI.revealInfo(e.fx)
			if ic then
				Sfx.play("fanfare")
				Specials.reveal(Hud.root, "⚒️  ARSENAL: PEÇA FORJADA", ic, label, col)
			end
		elseif e.fx and e.fx.t == "ny" then
			Sfx.play("fanfare")
			NewYearSky.volley(City.root, City.slotPos("hq"), e.fx.col)
			Specials.reveal(Hud.root, "🎆  FOGUETE DO RÉVEILLON", e.fx.ic, e.fx.label, e.fx.col)
		end
	end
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
	Garden3D.tick()
	LiftPlanes.tick()
	if view == "world" then
		local f = Cam.getFocus() - Cam.WORLD_ORIGIN
		Hud.setCoords(math.floor(f.X / 10), math.floor(f.Z / 10))
		Hud.miniFocus(f.X / 10 - 0.5, f.Z / 10 - 0.5)
	end
end)

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	Cam.fit(workspace.CurrentCamera.ViewportSize.X)
end)
