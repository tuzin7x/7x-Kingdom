-- Cena da batalha em pixel art: cenário em camadas (paralaxe), herói, monstro, barras de vida e efeitos.
-- Só desenha: os números vêm do servidor (estado V). Os golpes na tela seguem o ritmo do herói.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local U = require(script.Parent.Ui)

local B = {}
local SKY = { "#7ec8f0", "#5a9ad0", "#5a7a8a", "#1a1430", "#3a1418" }
local LAYERS = { { "sky", 0.02 }, { "far", 0.12 }, { "mid", 0.3 }, { "deco", 0.65 }, { "ground", 1 } }

local root: Frame
local layers: { any } = {}
local hero: ImageLabel
local mob: ImageLabel
local heroBar: Frame
local mobBar: Frame
local fxLayer: Frame
local opts: any
local SC, VX, VY = 3, 800, 400
local region = 0
local cam, frameT, atkT, nextAtk, mobAtkT, nextMobAtk = 0, 0, -1, 0.6, -1, 1
local enterT, dmgAcc, heroDmgAcc, mobFlash, heroFlash = 1, 0, 0, 0, 0
local showHp, showHeroHp = 1, 1
local heroName, mobName = "", ""
local pet: ImageLabel
local shield: Frame
local petName, petT, petHop = "", 0, 0
local lastCast, castSum = -1, 0
local posHero, posMob = 0, 0
local FLYING = { bee = true, dragon = true, ladybug = true }

local function bar(color: Color3): Frame
	local f = U.new("Frame", { BackgroundColor3 = U.INK, BorderSizePixel = 0, ZIndex = 6 }, root)
	U.new("Frame", { Name = "Fill", BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromOffset(2, 2), ZIndex = 7 }, f)
	return f
end
local function setBar(f: Frame, x: number, y: number, w: number, frac: number)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, 3 * SC + 4)
	local fill = f:FindFirstChild("Fill") :: Frame
	fill.Size = UDim2.fromOffset(math.max(0, (w - 4) * math.clamp(frac, 0, 1)), 3 * SC)
end

local function layout()
	local cam0 = workspace.CurrentCamera
	local vp = cam0 and cam0.ViewportSize or Vector2.new(800, 400)
	if vp.X == VX and vp.Y == VY and #layers > 0 and #layers[1].tiles > 0 then
		return
	end
	VX, VY = vp.X, vp.Y
	SC = math.max(1, math.floor(VY / 150 + 0.5))
	for _, L in layers do
		local need = math.ceil(VX / (256 * SC)) + 2
		while #L.tiles < need do
			table.insert(L.tiles, U.sprite(L.frame, "bg_1_" .. L.name, SC, { ZIndex = L.z }))
		end
		for _, t in L.tiles do
			U.setSprite(t, "bg_" .. math.max(1, region) .. "_" .. L.name, SC)
		end
	end
	U.setSprite(hero, heroName ~= "" and heroName or "hero_novice_idle0", SC)
end

function B.init(gui: Instance, o: any)
	opts = o
	root = U.new("Frame", { Name = "Battle", Size = UDim2.fromScale(1, 1), BackgroundColor3 = U.hex(SKY[1]), BorderSizePixel = 0, ZIndex = 0 }, gui)
	for i, l in LAYERS do
		local f = U.new("Frame", { Name = l[1], Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = i }, root)
		table.insert(layers, { name = l[1], par = l[2], frame = f, tiles = {}, z = i })
	end
	hero = U.sprite(root, "hero_novice_idle0", SC, { ZIndex = 5 })
	mob = U.sprite(root, "mob_1_1", SC, { ZIndex = 5 })
	pet = U.sprite(root, "pet_ladybug", SC, { ZIndex = 5, Visible = false })
	shield = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(120, 220, 255), BackgroundTransparency = 0.8, ZIndex = 6, Visible = false }, root)
	U.corner(shield, 999)
	U.stroke(shield, Color3.fromRGB(154, 240, 255), 2)
	heroBar = bar(U.GOOD)
	mobBar = bar(U.GOLD)
	fxLayer = U.new("Frame", { Name = "Fx", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8 }, root)
	layout()
end

local function num(text: string, x: number, y: number, color: Color3, big: boolean?)
	local t = U.text(fxLayer, text, big and 26 or 20, {
		Size = UDim2.fromOffset(160, 30), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), TextColor3 = color, ZIndex = 9,
	})
	TweenService:Create(t, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(x, y - 50), TextTransparency = 1, TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(t, 0.9)
end

local function coins(x: number, y: number, n: number)
	local target = opts.goldIcon :: GuiObject
	if not target then
		return
	end
	local tp = target.AbsolutePosition + target.AbsoluteSize / 2
	for i = 1, n do
		local c = U.sprite(fxLayer, "icon_gold", nil, { Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 10 })
		c.Position = UDim2.fromOffset(x, y)
		local mid = UDim2.fromOffset(x + math.random(-60, 60), y - math.random(40, 90))
		local a = TweenService:Create(c, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = mid })
		local b = TweenService:Create(c, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(tp.X, tp.Y) })
		task.delay((i - 1) * 0.05, function()
			a:Play()
			a.Completed:Once(function()
				b:Play()
			end)
		end)
		Debris:AddItem(c, 1.2)
	end
end

local function hitMob(mx: number, gy: number)
	mobFlash = 0.12
	if dmgAcc >= 1 then
		num(U.fmt(dmgAcc), mx + 24 * SC + math.random(-8, 8), gy - 44 * SC, Color3.new(1, 1, 1))
	end
	dmgAcc = 0
	if opts.sound then
		opts.sound("hit")
	end
end

local function projectile(kind: string, x0: number, x1: number, y: number, onHit: () -> ())
	local p = U.sprite(fxLayer, kind, SC, { Position = UDim2.fromOffset(x0, y), ZIndex = 9 })
	local tw = TweenService:Create(p, TweenInfo.new(0.18, Enum.EasingStyle.Linear), { Position = UDim2.fromOffset(x1, y) })
	tw:Play()
	tw.Completed:Once(function()
		p:Destroy()
		onHit()
	end)
end

-- posições da cena (em pixels de tela)
local function geo(V: any)
	local bw = VX - (opts.sideWidth and opts.sideWidth() or 0)
	local gy = VY - 32 * SC
	return bw, gy, math.floor(bw * 0.34) - 24 * SC, math.floor(bw * 0.6)
end

-- chamado quando chega um estado novo do servidor: transforma diferenças em efeitos
local function castFx(V: any, c: any)
	local sk = nil
	for _, x in V.skills or {} do
		if x.id == c.id then
			sk = x
		end
	end
	if not sk then
		return
	end
	local _, gy = geo(V)
	num(sk.name .. "!", posHero + 24 * SC, gy - 62 * SC, Color3.fromRGB(154, 208, 255))
	if sk.kind == "dmg" then
		local n = c.id == "stars" and 3 or 1
		for i = 1, n do
			local x1 = posMob + (8 + (i - (n + 1) / 2) * 10) * SC
			local x0 = c.id == "spin" and posHero + 24 * SC or x1
			local y0 = c.id == "spin" and gy - 30 * SC or -30 * SC
			local s = U.sprite(fxLayer, "skill_" .. c.id, SC, { Position = UDim2.fromOffset(x0, y0), ZIndex = 9 })
			local tw = TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(x1, gy - 30 * SC) })
			local last = i == n
			task.delay((i - 1) * 0.12, function()
				tw:Play()
				tw.Completed:Once(function()
					s:Destroy()
					mobFlash = 0.15
					if last and c.v >= 1 then
						num(U.fmt(c.v), posMob + 20 * SC, gy - 50 * SC, Color3.fromRGB(255, 154, 58), true)
					end
					if opts.sound then
						opts.sound("hit")
					end
				end)
			end)
			Debris:AddItem(s, 1.5)
		end
	elseif sk.kind == "heal" then
		num("Cura!", posHero + 24 * SC, gy - 48 * SC, Color3.fromRGB(138, 240, 106), true)
	end
end

function B.diff(prev: any, V: any)
	-- habilidades usadas desde o último estado
	castSum = 0
	local top = 0
	for _, c in V.casts or {} do
		top = math.max(top, c.n)
	end
	if lastCast < 0 or top < lastCast then
		lastCast = top
	end
	for _, c in V.casts or {} do
		if c.n > lastCast then
			castFx(V, c)
			castSum += c.v or 0
		end
	end
	lastCast = top
	if not prev then
		return
	end
	local _, gy, _, mobX = geo(V)
	if V.kills > prev.kills then
		dmgAcc += math.max(0, prev.fight.hp - castSum)
		if dmgAcc >= 1 then
			num(U.fmt(dmgAcc), mobX + 22 * SC, gy - 44 * SC, Color3.new(1, 1, 1))
		end
		dmgAcc = 0
		-- o monstro some num clarão
		local ghost = mob:Clone()
		ghost.Parent = fxLayer
		ghost.ZIndex = 9
		TweenService:Create(ghost, TweenInfo.new(0.35), {
			ImageTransparency = 1, BackgroundTransparency = 1, ImageColor3 = Color3.new(1, 1, 0.7),
			Position = UDim2.fromOffset(ghost.Position.X.Offset, ghost.Position.Y.Offset - 12 * SC),
		}):Play()
		Debris:AddItem(ghost, 0.4)
		local gain = V.gold - prev.gold
		if gain > 0 then
			coins(mobX + 20 * SC, gy - 20 * SC, prev.boss and 10 or 3)
			num("+" .. U.fmt(gain), mobX + 20 * SC, gy - 58 * SC, U.GOLD, true)
		end
		if V.seeds > prev.seeds then
			local d = V.seeds - prev.seeds
			num("+" .. d .. (d > 1 and " Sementes" or " Semente"), mobX + 20 * SC, gy - 70 * SC, Color3.fromRGB(200, 248, 138))
		end
		enterT, atkT, nextAtk, nextMobAtk, heroDmgAcc, showHp = 0, -1, 0.25, 0.8, 0, 1
	elseif V.stage ~= prev.stage then
		enterT, dmgAcc, heroDmgAcc, showHp = 0, 0, 0, 1
		if V.blocked and not prev.blocked then
			heroFlash = 0.5
		end
	else
		dmgAcc += math.max(0, prev.fight.hp - V.fight.hp - castSum)
		heroDmgAcc += math.max(0, prev.fight.heroHp - V.fight.heroHp)
	end
end

function B.sparkle()
	if hero then
		local s = U.text(fxLayer, "✨", 30, { Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(hero.Position.X.Offset + 24 * SC, hero.Position.Y.Offset), ZIndex = 9 })
		TweenService:Create(s, TweenInfo.new(0.6), { Position = UDim2.fromOffset(hero.Position.X.Offset + 24 * SC, hero.Position.Y.Offset - 30), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		Debris:AddItem(s, 0.7)
	end
end

function B.update(dt: number, V: any)
	if not V or not root then
		return
	end
	layout()
	local f = V.fight
	local _, gy, heroX, mobBase = geo(V)
	if V.region ~= region then
		region = V.region
		root.BackgroundColor3 = U.hex(SKY[region] or SKY[1])
		for _, L in layers do
			for _, t in L.tiles do
				U.setSprite(t, "bg_" .. region .. "_" .. L.name, SC)
			end
		end
	end
	-- cenário rolando enquanto o herói anda
	enterT += dt
	local enter = math.min(1, enterT / 0.6)
	local walking = enter < 1
	if walking then
		cam += dt * 70
	end
	local y0 = VY - 144 * SC
	for _, L in layers do
		local w = 256 * SC
		local off = (math.floor(cam * L.par) % 256) * SC
		for i, t in L.tiles do
			t.Position = UDim2.fromOffset((i - 1) * w - off, y0)
		end
	end
	local mobX = mobBase + math.floor((1 - enter) ^ 2 * 90 * SC)
	local fighting = not walking and f.walk <= 0 and f.hp > 0
	-- herói
	frameT += dt
	local cls = V.class ~= "" and V.class or "novice"
	if fighting then
		nextAtk -= dt
		if nextAtk <= 0 and atkT < 0 then
			atkT = 0
			nextAtk = 1 / math.max(0.2, V.aspd)
		end
	end
	local frame = walking and (math.floor(frameT * 8) % 2 == 1 and "walk1" or "walk0") or (math.floor(frameT * 2.5) % 2 == 1 and "idle1" or "idle0")
	if atkT >= 0 then
		local before = atkT
		atkT += dt
		frame = atkT < 0.12 and "atk0" or "atk1"
		if before < 0.12 and atkT >= 0.12 then
			if cls == "archer" or cls == "mage" then
				projectile(cls == "archer" and "icon_arrow" or "icon_orb", heroX + 40 * SC, mobX + 10 * SC, gy - 24 * SC, function()
					hitMob(mobX, gy)
				end)
			else
				hitMob(mobX, gy)
			end
		end
		if atkT > 0.3 then
			atkT = -1
		end
	end
	if heroFlash > 0 then
		heroFlash -= dt
		if heroFlash > 0.08 then
			frame = "hurt"
		end
	end
	local hn = "hero_" .. cls .. "_" .. frame
	if hn ~= heroName then
		heroName = hn
		U.setSprite(hero, hn, SC)
	end
	hero.Position = UDim2.fromOffset(heroX, gy - 41 * SC)
	hero.ImageColor3 = heroFlash > 0.08 and Color3.fromRGB(255, 150, 150) or V.haste and Color3.fromRGB(255, 214, 170) or Color3.new(1, 1, 1)
	posHero, posMob = heroX, mobX
	-- escudo
	shield.Visible = V.shield == true
	shield.Size = UDim2.fromOffset(44 * SC, 52 * SC)
	shield.Position = UDim2.fromOffset(heroX + 2 * SC, gy - 42 * SC)
	shield.BackgroundTransparency = 0.78 + math.sin(frameT * 10) * 0.06
	-- mascote: anda atrás do herói e dá pulinhos de ataque
	local pe = V.petEq or ""
	pet.Visible = pe ~= ""
	if pe ~= "" then
		if "pet_" .. pe ~= petName then
			petName = "pet_" .. pe
			U.setSprite(pet, petName, SC)
		end
		petT += dt
		if fighting and petT > 1.1 then
			petT, petHop = 0, 0.3
		end
		petHop = math.max(0, petHop - dt)
		local hop = petHop > 0 and math.sin(petHop / 0.3 * math.pi) or 0
		local fly = FLYING[pe] and (14 + math.floor(math.sin(frameT * 5) * 2 + 0.5)) or 0
		pet.Position = UDim2.fromOffset(heroX - 18 * SC + hop * 8 * SC, gy - (26 + fly + hop * 6) * SC)
	end
	-- monstro
	if fighting then
		nextMobAtk -= dt
		if nextMobAtk <= 0 and mobAtkT < 0 then
			mobAtkT = 0
			nextMobAtk = V.boss and 0.9 or 1.3
		end
	end
	local lunge = 0
	if mobAtkT >= 0 then
		local b = mobAtkT
		mobAtkT += dt
		lunge = math.sin(math.min(1, mobAtkT / 0.3) * math.pi) * 10 * SC
		if b < 0.15 and mobAtkT >= 0.15 then
			if heroDmgAcc >= 1 then
				num("-" .. U.fmt(heroDmgAcc), heroX + 24 * SC, gy - 48 * SC, Color3.fromRGB(255, 106, 106))
				heroFlash = 0.18
			end
			heroDmgAcc = 0
		end
		if mobAtkT > 0.3 then
			mobAtkT = -1
		end
	end
	mobFlash = math.max(0, mobFlash - dt)
	local mn = "mob_" .. V.region .. "_" .. V.mob
	if mn ~= mobName then
		mobName = mn
		U.setSprite(mob, mn, SC)
	end
	local mw, mh = mob.Size.X.Offset, mob.Size.Y.Offset
	local bob = math.floor(math.sin(frameT * 4) + 0.5) * SC
	mob.Visible = f.hp > 0
	mob.Position = UDim2.fromOffset(mobX - lunge + (mobFlash > 0 and 2 * SC or 0), gy - mh + 6 * SC + bob)
	mob.ImageColor3 = mobFlash > 0.04 and Color3.fromRGB(255, 160, 160) or Color3.new(1, 1, 1)
	-- barras de vida
	showHp += ((f.max > 0 and f.hp / f.max or 0) - showHp) * math.min(1, dt * 10)
	showHeroHp += ((f.heroMax > 0 and f.heroHp / f.heroMax or 0) - showHeroHp) * math.min(1, dt * 10)
	mobBar.Visible = not walking and f.hp > 0
	setBar(mobBar, mobX + mw / 2 - 16 * SC, gy - mh + 2 * SC, 32 * SC, showHp)
	;(mobBar:FindFirstChild("Fill") :: Frame).BackgroundColor3 = V.boss and U.BAD or U.GOLD
	setBar(heroBar, heroX + 10 * SC, gy - 46 * SC, 28 * SC, showHeroHp)
end

return B
