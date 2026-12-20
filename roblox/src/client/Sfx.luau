-- 7x Kingdom — efeitos sonoros e música
-- Os efeitos usam só sons que já vêm dentro do Roblox (rbxasset://sounds/...), então funcionam sem enviar áudio.
-- A música é opcional: escolha faixas na Creator Store (Áudio → Música; as faixas licenciadas pelo próprio
-- Roblox podem ser usadas em qualquer jogo) e cole o ID abaixo, por exemplo "rbxassetid://1234567890".
-- Sem ID, o jogo fica só com os efeitos.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sfx = {}

Sfx.MUSIC = {
	city = "", -- base (tema calmo)
	world = "", -- mapa-múndi (tema de marcha)
	battle = "", -- tela de batalha/ataque em grupo (opcional)
}

-- nome → { som, volume, velocidade (tom) }
local LIB = {
	click = { "rbxasset://sounds/clickfast.wav", 0.35, 1.1 },
	tab = { "rbxasset://sounds/switch.wav", 0.3, 1.2 },
	open = { "rbxasset://sounds/switch.wav", 0.25, 0.9 },
	coin = { "rbxasset://sounds/electronicpingshort.wav", 0.35, 1.35 },
	good = { "rbxasset://sounds/electronicpingshort.wav", 0.4, 1 },
	bad = { "rbxasset://sounds/collide.wav", 0.35, 0.7 },
	build = { "rbxasset://sounds/snap.wav", 0.5, 0.8 },
	drill = { "rbxasset://sounds/action_footsteps_plastic.mp3", 0.5, 1.4 },
	march = { "rbxasset://sounds/unsheath.wav", 0.45, 0.9 },
	cannon = { "rbxasset://sounds/Rocket shot.wav", 0.45, 0.8 },
	boom = { "rbxasset://sounds/collide.wav", 0.6, 0.5 },
	fanfare = { "rbxasset://sounds/victory.wav", 0.45, 1 },
	reward = { "rbxasset://sounds/electronicpingshort.wav", 0.45, 1.6 },
	alarm = { "rbxasset://sounds/switch.wav", 0.6, 0.6 },
}

-- som que cada ação bem-sucedida faz
local ON_ACT = {
	build = "build", collect = "coin", bondBuy = "coin", bondCash = "coin", redeemCode = "coin", airStrike = "boom", collectAll = "coin", train = "drill", heal = "good", research = "good",
	march = "march", scout = "march", recruit = "fanfare", campaign = "cannon", buyItem = "coin", useItem = "good",
	claimQuest = "reward", claimDaily = "reward", claimDailyChest = "reward", claimAch = "fanfare", claimEvent = "fanfare",
	claimMail = "reward", claimAllMail = "reward", claimGift = "reward", claimLogin = "reward", claimVipChest = "reward",
	speedItem = "good", speedGems = "good", freeFinish = "good", heroXp = "good", starUp = "fanfare", talent = "good", equip = "build", recall = "march",
	askHelp = "tab", joinAlliance = "fanfare", quiz = "tab", newsRead = "coin", parade = "fanfare", xmasGift = "fanfare", spaceLaunch = "fanfare", airdropOpen = "coin", extinguish = "good", cipherSolve = "fanfare", convoySend = "march", convoyClaim = "coin", histGift = "fanfare", villageScout = "march", villageTribute = "coin", rangeFire = "tab", morseSend = "fanfare", minesNew = "march", agiftOpen = "fanfare", atwFight = "cannon", mazeDoor = "cannon", mazeRestart = "march", nyLaunch = "tab", nyChest = "fanfare", albumPack = "fanfare", albumTrade = "build", albumClaim = "fanfare", truceStart = "march", truceKick = "tab", truceCup = "fanfare", fishCast = "tab", fishTrophy = "fanfare", rallyStage = "march", rallyNew = "tab", rallyUp = "build", rallyTrophy = "fanfare", gardenPlant = "build", gardenWater = "good", gardenHarvest = "coin", gardenHarvestAll = "coin", gardenTrophy = "fanfare", memoNew = "tab", memoFlip = "tab", memoTrophy = "fanfare", spyNew = "march", spyClue = "tab", spyTrophy = "fanfare", liftSend = "march", liftLand = "coin", liftClaim = "fanfare", liftTrophy = "fanfare", labMix = "build", labHint = "tab", labExtra = "good", labTrophy = "fanfare", mergeNew = "march", mergeMove = "tab", mergeStop = "coin", mergeTrophy = "fanfare", bingoDraw = "tab", bingoBuy = "good", bingoTrophy = "fanfare", safeNew = "march", safeGuess = "tab", safeHint = "good", safeTrophy = "fanfare", glideThrow = "march", glideBuy = "good", glideTrophy = "fanfare", derbyBet = "march", derbyTrophy = "fanfare", duelStart = "march", duelPlay = "cannon", duelTrophy = "fanfare", puzzleNew = "tab", puzzleMove = "tab", puzzleQuit = "bad", puzzleTrophy = "fanfare", navyStart = "march", navyFire = "cannon", navyScan = "tab", navyShuffle = "tab", navyQuit = "bad", navyTrophy = "fanfare", hillStart = "march", hillDrop = "tab", hillQuit = "bad", hillTrophy = "fanfare", sudoNew = "tab", sudoPlace = "tab", sudoQuit = "bad", sudoTrophy = "fanfare", pipeNew = "march", pipeTurn = "tab", pipeQuit = "bad", pipeTrophy = "fanfare", cratesNew = "march", cratesMove = "build", cratesQuit = "bad", cratesTrophy = "fanfare", lightsNew = "tab", lightsTap = "tab", lightsQuit = "bad", lightsStar = "fanfare", lightsTrophy = "fanfare", reversiStart = "march", reversiPlay = "tab", reversiQuit = "bad", reversiTrophy = "fanfare", mosaicNew = "tab", mosaicMark = "tab", mosaicQuit = "bad", mosaicAlbum = "fanfare", mosaicTrophy = "fanfare", jamNew = "march", jamMove = "tab", jamReset = "tab", jamQuit = "bad", jamTrophy = "fanfare", damasStart = "march", damasPlay = "tab", damasQuit = "bad", damasTrophy = "fanfare", sleighCatch = "fanfare", circuitClaim = "fanfare", snowAdd = "build", adventOpen = "coin", snowballStart = "march", snowballThrow = "tab", snowballMedal = "fanfare", minesOpen = "drill", minesStop = "coin", mascotAdopt = "fanfare", mascotFeed = "build", mascotSet = "tab", mascotPlay = "coin", opStart = "march", opClaim = "fanfare", salute = "fanfare", relicUp = "build", bossClaim = "coin", bossGlobal = "fanfare", wheel = "coin", passClaim = "coin", promote = "good", decorBuy = "fanfare", merchantBuy = "coin", merchantRefresh = "tab", arenaBuy = "coin", nationSet = "fanfare", skinBuy = "fanfare", skinWear = "tab", gearUp = "build", honorBuy = "coin", arenaRefresh = "tab", arenaClaim = "fanfare", decorPlace = "build", passBuyLevel = "good", claimCard = "coin", digFree = "reward", digOpen = "tab", digSend = "march", digRush = "good", digDrop = "tab", nwChest = "fanfare", nwClaim = "fanfare", forgeSalvage = "build", forgeMake = "fanfare", monuGive = "build", monuClaim = "fanfare", fundClaim = "coin", fundClaimAll = "fanfare", flakStart = "march",
}

local folder = Instance.new("SoundGroup")
folder.Name = "Efeitos"
folder.Volume = 1
folder.Parent = SoundService
local musicGroup = Instance.new("SoundGroup")
musicGroup.Name = "Musica"
musicGroup.Volume = 0.5
musicGroup.Parent = SoundService

Sfx.enabled = true
Sfx.musicOn = true
local pool: { [string]: Sound } = {}
local lastAt: { [string]: number } = {}

local function get(name: string): Sound?
	local def = LIB[name]
	if not def then
		return nil
	end
	local s = pool[name]
	if not s then
		s = Instance.new("Sound")
		s.Name = name
		s.SoundId = def[1]
		s.Volume = def[2]
		s.PlaybackSpeed = def[3]
		s.SoundGroup = folder
		s.Parent = folder
		pool[name] = s
	end
	return s
end

function Sfx.play(name: string)
	if not Sfx.enabled then
		return
	end
	-- evita metralhar o mesmo som
	local t = os.clock()
	if lastAt[name] and t - lastAt[name] < 0.06 then
		return
	end
	lastAt[name] = t
	local s = get(name)
	if s then
		-- leve variação de tom para não cansar
		local def = LIB[name]
		s.PlaybackSpeed = def[3] * (0.95 + math.random() * 0.1)
		s.TimePosition = 0
		s:Play()
	end
end

function Sfx.onAct(name: string)
	local snd = ON_ACT[name]
	if snd then
		Sfx.play(snd)
	end
end

-- ---------- música ----------
local current: Sound? = nil
local currentKey = ""
function Sfx.music(key: string)
	if key == currentKey then
		return
	end
	currentKey = key
	local old = current
	if old then
		local tw = TweenService:Create(old, TweenInfo.new(1.2), { Volume = 0 })
		tw:Play()
		task.delay(1.3, function()
			old:Destroy()
		end)
	end
	current = nil
	local id = Sfx.MUSIC[key]
	if not id or id == "" or not Sfx.musicOn then
		return
	end
	local s = Instance.new("Sound")
	s.Name = "Musica_" .. key
	s.SoundId = id
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = musicGroup
	s.Parent = musicGroup
	s:Play()
	TweenService:Create(s, TweenInfo.new(2), { Volume = 0.6 }):Play()
	current = s
end

-- aplica as configurações salvas do jogador
function Sfx.apply(settings)
	if not settings then
		return
	end
	Sfx.enabled = settings.sound ~= false
	local m = settings.music ~= false
	if m ~= Sfx.musicOn then
		Sfx.musicOn = m
		local k = currentKey
		currentKey = ""
		if m then
			Sfx.music(k)
		else
			Sfx.music("")
			currentKey = k
		end
	end
end

return Sfx
