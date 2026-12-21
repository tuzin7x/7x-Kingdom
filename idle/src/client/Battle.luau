-- Cena da batalha (arte 3D do 7x Kingdom): cenário em 2 camadas com paralaxe, comandante, tropa e veículo
-- contra o esquadrão rival. Só desenha: os números vêm do servidor (estado V). Tiros, artilharia em arco,
-- explosões, fumaça e tremor seguem o ritmo das suas tropas.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local U = require(script.Parent.Ui)

local B = {}
local SKY = {
	{ "#4f9fe0", "#d2ecf8" }, { "#7f9cbc", "#eef2f6" }, { "#e09a52", "#fae4b4" }, { "#5f6f80", "#d4d6d0" }, { "#3a2030", "#e08a52" },
}
local UNIT_KIND = { novice = "inf", warrior = "inf", archer = "art", mage = "tnk" }
local MOB_KIND = { "inf", "art", "tnk", "boss" }

local root: Frame
local skyGrad: UIGradient
local scene: Frame -- tudo o que treme
local layers: { any } = {}
local clouds: { any } = {}
local fxLayer: Frame
local opts: any
local cmdr: ImageLabel
local unit: ImageLabel
local pet: ImageLabel
local mobs: { ImageLabel } = {}
local heroBar: Frame
local mobBar: Frame
local shield: Frame
local VX, VY, S = 0, 0, 1
local region = 0
local cam, clock = 0, 0
local nextAtk, mobAtkT, nextMobAtk, petT = 0.6, -1, 1, 0
local enterT, dmgAcc, heroDmgAcc, mobFlash, heroFlash = 1, 0, 0, 0, 0
local showHp, showHeroHp = 1, 1
local recoil, petRecoil, shakeT, shakeA = 0, 0, 0, 0
local lastCast, castSum = -1, 0
local P = {
	hx = 0, hy = 0, mx = 0, my = 0, mobTop = 0, cmx = 0, cmy = 0, ecx = 0,
	muzzle = Vector2.zero, emuzzle = Vector2.zero, pmuzzle = Vector2.zero,
	mw = 0, mh = 0,
}
local parts: { any } = {}
local shells: { any } = {}
local planes: { any } = {}

local function bar(color: Color3): Frame
	local f = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(10, 12, 16), BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 7 }, scene)
	U.new("Frame", { Name = "Fill", BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromOffset(2, 2), ZIndex = 8 }, f)
	return f
end
local function setBar(f: Frame, x: number, y: number, w: number, h: number, frac: number)
	f.Position = UDim2.fromOffset(x - 2, y - 2)
	f.Size = UDim2.fromOffset(w + 4, h + 4)
	local fill = f:FindFirstChild("Fill") :: Frame
	fill.Size = UDim2.fromOffset(math.max(0, w * math.clamp(frac, 0, 1)), h)
end

-- desenho apoiado no chão (foot) e centrado em cx, cabendo em maxW x maxH
local function place(img: ImageLabel, name: string, cx: number, foot: number, maxW: number, maxH: number): (number, number, number, number)
	if img:GetAttribute("n") ~= name then
		U.setSprite(img, name)
		img:SetAttribute("n", name)
	end
	local s = U.fitSize(name, maxW, maxH)
	img.Size = UDim2.fromOffset(s.X, s.Y)
	img.Position = UDim2.fromOffset(cx - s.X / 2, foot - s.Y)
	return cx - s.X / 2, foot - s.Y, s.X, s.Y
end

local function bgScale(): number
	return VY / 250
end
local function nearH(): number
	local a = U.fitSize("bg_1_near", 512, 1000)
	return a.Y * bgScale()
end
local function groundY(): number
	return VY - nearH() * 0.47
end

local function layout()
	local cam0 = workspace.CurrentCamera
	local vp = cam0 and cam0.ViewportSize or Vector2.new(800, 400)
	if vp.X == VX and vp.Y == VY then
		return
	end
	VX, VY = vp.X, vp.Y
	S = math.min(VY / 390, VX / 720)
	local bs = bgScale()
	for _, L in layers do
		local need = math.ceil(VX / (512 * bs)) + 2
		while #L.tiles < need do
			table.insert(L.tiles, U.sprite(L.frame, "bg_1_" .. L.name, nil, { ZIndex = L.z, ScaleType = Enum.ScaleType.Stretch }))
		end
		for _, t in L.tiles do
			U.setSprite(t, "bg_" .. math.max(1, region) .. "_" .. L.name)
		end
	end
end

function B.init(gui: Instance, o: any)
	opts = o
	root = U.new("Frame", { Name = "Battle", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 0, ClipsDescendants = true }, gui)
	skyGrad = U.new("UIGradient", { Rotation = 90 }, root)
	for i = 1, 6 do
		local c = U.new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 1 }, root)
		U.corner(c, 999)
		table.insert(clouds, { f = c, x = math.random(), y = 0.05 + math.random() * 0.22, s = 0.6 + math.random() * 0.8, v = 0.003 + math.random() * 0.005 })
	end
	scene = U.new("Frame", { Name = "Scene", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, root)
	for i, n in { "far", "near" } do
		local f = U.new("Frame", { Name = n, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 + i }, scene)
		table.insert(layers, { name = n, par = i == 1 and 0.3 or 1, frame = f, tiles = {}, z = 1 + i })
	end
	pet = U.sprite(scene, "pet_ladybug", nil, { ZIndex = 4, Visible = false })
	cmdr = U.sprite(scene, "cmdr_pershing", nil, { ZIndex = 5 })
	unit = U.sprite(scene, "unit_novice", nil, { ZIndex = 6 })
	for i = 1, 3 do
		table.insert(mobs, U.sprite(scene, "mob_1_1", nil, { ZIndex = i == 1 and 6 or 5 }))
	end
	shield = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(140, 220, 255), BackgroundTransparency = 0.75, ZIndex = 7, Visible = false }, scene)
	U.corner(shield, 999)
	U.stroke(shield, Color3.fromRGB(200, 240, 255), 2)
	heroBar = bar(U.GOOD)
	mobBar = bar(U.GOLD)
	fxLayer = U.new("Frame", { Name = "Fx", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 9 }, scene)
	layout()
end

-- ---------- efeitos (círculos, rastros e projéteis atualizados a cada quadro)
local function circle(x: number, y: number, r0: number, r1: number, color: Color3, life: number, a0: number, o: any?)
	if #parts > 140 then
		return
	end
	local f = U.new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 10, BackgroundTransparency = a0 }, fxLayer)
	U.corner(f, 999)
	local p = { f = f, x = x, y = y, r0 = r0, r1 = r1, life = life, t = 0, a0 = a0, vx = 0, vy = 0, g = 0 }
	if o then
		for k, v in o do
			p[k] = v
		end
	end
	table.insert(parts, p)
end
local function tracer(x1: number, y1: number, x2: number, y2: number, w: number, color: Color3, delay: number?)
	local dx, dy = x2 - x1, y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	local f = U.new("Frame", {
		BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 10, Visible = false,
		Size = UDim2.fromOffset(len * 0.6, w * S), Rotation = math.deg(math.atan2(dy, dx)),
	}, fxLayer)
	table.insert(parts, { f = f, tracer = true, x1 = x1, y1 = y1, x2 = x2, y2 = y2, t = -(delay or 0), life = 0.12 })
end
local function muzzle(x: number, y: number, s: number)
	circle(x, y, 6 * S * s, 18 * S * s, Color3.fromRGB(255, 220, 110), 0.08, 0)
end
local function puff(x: number, y: number, n: number, size: number)
	for _ = 1, n do
		circle(x + math.random(-10, 10) * S, y + math.random(-5, 5) * S, 8 * S * size, 26 * S * size, Color3.fromRGB(150, 146, 140), 1 + math.random() * 0.5, 0.45, { vy = -20 * S, vx = math.random(-5, 10) * S })
	end
end
local function sparks(x: number, y: number, n: number, colors: { Color3 }, sp: number)
	for i = 1, n do
		local a = math.random() * 6.28
		local v = (40 + math.random() * 110) * S * sp
		circle(x, y, 3 * S, 2 * S, colors[(i - 1) % #colors + 1], 0.45 + math.random() * 0.35, 0, { vx = math.cos(a) * v, vy = math.sin(a) * v - 60 * S, g = 260 * S })
	end
end
local function boom(x: number, y: number, r: number, shake: number)
	circle(x, y, r * 0.4 * S, r * 1.2 * S, Color3.fromRGB(255, 120, 40), 0.38, 0.1)
	circle(x, y, r * 0.25 * S, r * 0.8 * S, Color3.fromRGB(255, 230, 140), 0.25, 0)
	puff(x, y, math.floor(r / 12) + 2, r / 30)
	sparks(x, y, math.floor(r / 3), { Color3.fromRGB(255, 240, 160), Color3.fromRGB(255, 170, 60), Color3.fromRGB(90, 74, 58) }, r / 30)
	if shake > 0 then
		shakeT, shakeA = 0.3, math.max(shakeA, shake)
	end
end
local function shell(x0: number, y0: number, x1: number, y1: number, dur: number, h: number, onHit: (() -> ())?, icon: string?)
	local f: GuiObject
	if icon then
		f = U.sprite(fxLayer, icon, nil, { Size = UDim2.fromOffset(38 * S, 38 * S), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 11 })
	else
		f = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(42, 36, 28), BorderSizePixel = 0, Size = UDim2.fromOffset(9 * S, 7 * S), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 11 }, fxLayer)
		U.corner(f, 999)
	end
	f.Position = UDim2.fromOffset(x0, y0)
	table.insert(shells, { f = f, x0 = x0, y0 = y0, x1 = x1, y1 = y1, dur = dur, h = h * S, t = 0, hit = onHit })
end

local function num(text: string, x: number, y: number, color: Color3, big: boolean?)
	local t = U.text(fxLayer, text, math.floor((big and 26 or 19) * math.max(0.85, S)), {
		Size = UDim2.fromOffset(220, 32), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), TextColor3 = color, ZIndex = 12,
	})
	TweenService:Create(t, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(x, y - 55), TextTransparency = 1, TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(t, 0.95)
end

local function coins(x: number, y: number, n: number)
	local target = opts.goldIcon :: GuiObject
	if not target then
		return
	end
	local tp = target.AbsolutePosition + target.AbsoluteSize / 2
	for i = 1, n do
		local c = U.sprite(root, "icon_gold", nil, { Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 30 })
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

local function sound(k: string)
	if opts.sound then
		opts.sound(k)
	end
end

local function hitMob()
	mobFlash = 0.12
	sparks(P.mx - 6 * S, P.my, 5, { Color3.new(1, 1, 1), Color3.fromRGB(255, 224, 138) }, 0.6)
	if dmgAcc >= 1 then
		num(U.fmt(dmgAcc), P.mx + math.random(-15, 15) * S, P.mobTop - 4 * S, Color3.new(1, 1, 1))
	end
	dmgAcc = 0
	sound("hit")
end

local function heroFire(V: any)
	local kind = UNIT_KIND[V.class ~= "" and V.class or "novice"] or "inf"
	local m = P.muzzle
	recoil = 1
	if kind == "art" then
		muzzle(m.X, m.Y, 1.4)
		puff(m.X, m.Y, 2, 0.6)
		shell(m.X, m.Y, P.mx, P.my + 10 * S, 0.55, 90, function()
			boom(P.mx, P.my + 10 * S, 26, 3)
			hitMob()
		end)
	elseif kind == "tnk" then
		muzzle(m.X, m.Y, 1.8)
		puff(m.X, m.Y, 2, 0.8)
		tracer(m.X, m.Y, P.mx, P.my, 4, Color3.fromRGB(255, 208, 96))
		boom(P.mx, P.my, 22, 2)
		hitMob()
	else
		for i = 0, 2 do
			tracer(m.X, m.Y, P.mx - 10 * S, P.my + math.random(-7, 7) * S, 1.6, Color3.fromRGB(255, 240, 160), i * 0.07)
		end
		muzzle(m.X, m.Y, 1)
		hitMob()
	end
end

-- Ordens usadas (vêm do servidor em V.casts)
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
	num(sk.name .. "!", P.hx, P.hy - 80 * S, Color3.fromRGB(154, 216, 255))
	sound("cast")
	local function big()
		mobFlash = 0.15
		if c.v and c.v >= 1 then
			num(U.fmt(c.v), P.mx, P.mobTop - 10 * S, Color3.fromRGB(255, 160, 64), true)
		end
	end
	if c.id == "spin" then
		for i = 0, 8 do
			tracer(P.muzzle.X, P.muzzle.Y, P.mx, P.my + math.random(-15, 15) * S, 2, Color3.fromRGB(255, 242, 160), i * 0.06)
			task.delay(i * 0.06, function()
				muzzle(P.muzzle.X, P.muzzle.Y, 1.1)
				sound("hit")
			end)
		end
		task.delay(0.52, big)
	elseif c.id == "acorn" then
		shell(P.hx, P.hy - 20 * S, P.mx, P.my + 10 * S, 0.6, 120, function()
			boom(P.mx, P.my + 6 * S, 60, 6)
			big()
		end, "skill_acorn")
	elseif c.id == "stars" then
		local img = U.sprite(fxLayer, "skill_stars", nil, { Size = UDim2.fromOffset(100 * S, 68 * S), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 11 })
		local xs = { P.mx - 60 * S, P.mx - 10 * S, P.mx + 40 * S }
		table.insert(planes, { f = img, t = 0, bombs = xs, done = {} , big = big })
	elseif sk.kind == "dmg" then
		shell(P.hx, P.hy, P.mx, P.my, 0.5, 100, function()
			boom(P.mx, P.my, 40, 3)
			big()
		end, "skill_" .. c.id)
	else
		local icon = sk.kind == "heal" and "skill_heal" or sk.kind == "haste" and "skill_fury" or "skill_shell"
		local p = U.sprite(fxLayer, icon, nil, { Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(P.cmx, P.cmy - 40 * S), ZIndex = 12 })
		TweenService:Create(p, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(64 * S, 64 * S) }):Play()
		TweenService:Create(p, TweenInfo.new(1.1), { Position = UDim2.fromOffset(P.cmx, P.cmy - 75 * S), ImageTransparency = 1 }):Play()
		Debris:AddItem(p, 1.2)
		local col = sk.kind == "heal" and Color3.fromRGB(138, 240, 106) or sk.kind == "haste" and Color3.fromRGB(255, 138, 58) or Color3.fromRGB(154, 240, 255)
		sparks(P.hx, P.hy, 16, { col, Color3.new(1, 1, 1) }, 1)
		if sk.kind == "heal" then
			num("Cura!", P.hx, P.hy - 60 * S, col, true)
		end
	end
end

function B.diff(prev: any, V: any)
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
	if V.kills > prev.kills then
		dmgAcc += math.max(0, prev.fight.hp - castSum)
		if dmgAcc >= 1 then
			num(U.fmt(dmgAcc), P.mx, P.mobTop - 4 * S, Color3.new(1, 1, 1))
		end
		dmgAcc = 0
		-- o rival some numa explosão
		local main = mobs[1]
		local ghost = main:Clone()
		ghost.Parent = fxLayer
		ghost.ZIndex = 9
		TweenService:Create(ghost, TweenInfo.new(0.6), {
			ImageTransparency = 1, BackgroundTransparency = 1, ImageColor3 = Color3.fromRGB(90, 60, 50),
			Position = UDim2.fromOffset(ghost.Position.X.Offset, ghost.Position.Y.Offset + 18 * S),
		}):Play()
		Debris:AddItem(ghost, 0.7)
		local bossK = prev.boss
		local mk = MOB_KIND[prev.mob] or "inf"
		boom(P.mx, P.my, bossK and 90 or mk == "inf" and 30 or 46, bossK and 9 or 2)
		if bossK then
			task.delay(0.15, function()
				boom(P.mx - 50 * S, P.my + 10 * S, 60, 6)
			end)
			task.delay(0.3, function()
				boom(P.mx + 50 * S, P.my - 10 * S, 60, 6)
			end)
		end
		local gain = V.gold - prev.gold
		if gain > 0 then
			coins(P.mx, P.my, bossK and 10 or 3)
			num("+" .. U.fmt(gain), P.mx, P.mobTop - 30 * S, U.GOLD, true)
		end
		if V.seeds > prev.seeds then
			local d = V.seeds - prev.seeds
			num("+" .. d .. (d > 1 and " Requisições" or " Requisição"), P.mx, P.mobTop - 56 * S, Color3.fromRGB(200, 248, 138))
		end
		enterT, nextAtk, nextMobAtk, mobAtkT, heroDmgAcc, showHp = 0, 0.3, 0.9, -1, 0, 1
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
	for _ = 1, 10 do
		circle(P.cmx + math.random(-30, 30) * S, P.cmy + math.random(-30, 40) * S, 4 * S, 1, Color3.fromRGB(255, 240, 138), 0.7, 0, { vy = -50 * S })
	end
end

local function updateFx(dt: number)
	local keep = {}
	for _, p in parts do
		p.t += dt
		if p.t >= p.life then
			p.f:Destroy()
		elseif p.tracer then
			if p.t >= 0 then
				local k = p.t / p.life
				local a = math.min(1, k * 1.6)
				local b = math.max(0, k * 1.6 - 0.5)
				local hx, hy = p.x1 + (p.x2 - p.x1) * a, p.y1 + (p.y2 - p.y1) * a
				local tx, ty = p.x1 + (p.x2 - p.x1) * b, p.y1 + (p.y2 - p.y1) * b
				p.f.Visible = true
				p.f.Position = UDim2.fromOffset((hx + tx) / 2, (hy + ty) / 2)
				p.f.Size = UDim2.fromOffset(math.sqrt((hx - tx) ^ 2 + (hy - ty) ^ 2), p.f.Size.Y.Offset)
				p.f.BackgroundTransparency = k * 0.6
			end
			table.insert(keep, p)
		else
			local k = p.t / p.life
			p.vy += p.g * dt
			p.x += p.vx * dt
			p.y += p.vy * dt
			local r = p.r0 + (p.r1 - p.r0) * k
			p.f.Size = UDim2.fromOffset(r * 2, r * 2)
			p.f.Position = UDim2.fromOffset(p.x, p.y)
			p.f.BackgroundTransparency = p.a0 + (1 - p.a0) * k
			table.insert(keep, p)
		end
	end
	parts = keep
	local ks = {}
	for _, s in shells do
		s.t += dt
		local k = math.min(1, s.t / s.dur)
		s.f.Position = UDim2.fromOffset(s.x0 + (s.x1 - s.x0) * k, s.y0 + (s.y1 - s.y0) * k - math.sin(k * math.pi) * s.h)
		if s.f:IsA("ImageLabel") then
			s.f.Rotation = s.t * 500
		end
		if k >= 1 then
			s.f:Destroy()
			if s.hit then
				s.hit()
			end
		else
			table.insert(ks, s)
		end
	end
	shells = ks
	local kp = {}
	for _, p in planes do
		p.t += dt
		local k = p.t / 1.6
		local x = -120 * S + (VX + 240 * S) * k
		local y = VY * 0.18
		p.f.Position = UDim2.fromOffset(x, y)
		for i, bx in p.bombs do
			if not p.done[i] and x >= bx - 120 * S then
				p.done[i] = true
				shell(x, y + 10 * S, bx, P.my + 14 * S, 0.42, -10, function()
					boom(bx, P.my + 14 * S, 46, 5)
					sound("hit")
					if i == 3 then
						p.big()
					end
				end)
			end
		end
		if k >= 1 then
			p.f:Destroy()
		else
			table.insert(kp, p)
		end
	end
	planes = kp
end

function B.update(dt: number, V: any)
	if not V or not root then
		return
	end
	layout()
	clock += dt
	local f = V.fight
	local bw = VX - (opts.sideWidth and opts.sideWidth() or 0)
	local gy = groundY()
	local cls = V.class ~= "" and V.class or "novice"
	local ukind = UNIT_KIND[cls] or "inf"
	local boss = V.boss
	local mkind = MOB_KIND[V.mob] or "inf"
	-- céu, nuvens e cenário da região
	if V.region ~= region then
		region = V.region
		local sk = SKY[region] or SKY[1]
		skyGrad.Color = ColorSequence.new(U.hex(sk[1]), U.hex(sk[2]))
		for _, L in layers do
			for _, t in L.tiles do
				U.setSprite(t, "bg_" .. region .. "_" .. L.name)
			end
		end
		for _, c in clouds do
			c.f.BackgroundColor3 = region == 5 and Color3.fromRGB(110, 70, 72) or Color3.new(1, 1, 1)
		end
	end
	enterT += dt
	local enter = math.min(1, enterT / 0.7)
	local walking = enter < 1
	if walking then
		cam += dt * 160 * S
	end
	local fighting = not walking and f.walk <= 0 and f.hp > 0
	for _, c in clouds do
		local x = ((c.x - clock * c.v - cam * 0.00012) % 1.5) * VX - 0.2 * VX
		c.f.Size = UDim2.fromOffset(110 * c.s * S, 34 * c.s * S)
		c.f.Position = UDim2.fromOffset(x, c.y * VY)
	end
	local bs = bgScale()
	local nh = nearH()
	local nearTop = VY - nh
	for _, L in layers do
		local a = U.fitSize("bg_" .. math.max(1, region) .. "_" .. L.name, 512, 1000)
		local w, h = 512 * bs, a.Y * bs
		local top = L.name == "near" and nearTop or nearTop - h * 0.487
		local off = (cam * L.par) % w
		for i, t in L.tiles do
			t.Size = UDim2.fromOffset(w + 1, h)
			t.Position = UDim2.fromOffset((i - 1) * w - off, top)
		end
	end
	-- ataques
	if fighting then
		nextAtk -= dt
		if nextAtk <= 0 then
			nextAtk = 1 / math.max(0.2, V.aspd)
			heroFire(V)
		end
		nextMobAtk -= dt
		if nextMobAtk <= 0 and mobAtkT < 0 then
			mobAtkT = 0
			nextMobAtk = boss and 0.9 or 1.3
		end
	end
	recoil = math.max(0, recoil - dt * 8)
	petRecoil = math.max(0, petRecoil - dt * 6)
	local lunge = 0
	if mobAtkT >= 0 then
		local b = mobAtkT
		mobAtkT += dt
		lunge = math.sin(math.min(1, mobAtkT / 0.3) * math.pi) * 6 * S
		if b < 0.15 and mobAtkT >= 0.15 then
			local e = P.emuzzle
			muzzle(e.X, e.Y, mkind == "inf" and 1 or 1.6)
			if mkind == "art" or mkind == "boss" then
				shell(e.X, e.Y, P.hx, P.hy, 0.45, 70, function()
					boom(P.hx, P.hy + 8 * S, 18, 1.5)
				end)
			else
				tracer(e.X, e.Y, P.hx + 10 * S, P.hy, mkind == "tnk" and 3.5 or 1.6, Color3.fromRGB(255, 176, 160))
			end
			if heroDmgAcc >= 1 then
				num("-" .. U.fmt(heroDmgAcc), P.hx, P.hy - 50 * S, Color3.fromRGB(255, 122, 106))
				heroFlash = 0.14
				sound("hurt")
			end
			heroDmgAcc = 0
		end
		if mobAtkT > 0.3 then
			mobAtkT = -1
		end
	end
	mobFlash = math.max(0, mobFlash - dt)
	heroFlash = math.max(0, heroFlash - dt)
	shakeT = math.max(0, shakeT - dt)
	if shakeT <= 0 then
		shakeA = 0
	end
	scene.Position = shakeT > 0 and UDim2.fromOffset((math.random() - 0.5) * shakeA * 2 * S, (math.random() - 0.5) * shakeA * 2 * S) or UDim2.new()
	local function bob(k: number, a: number): number
		return math.sin(clock * k) * a * S
	end
	local march = walking and math.abs(math.sin(clock * 11)) * 3 * S or 0
	-- veículo
	local pe = V.petEq or ""
	pet.Visible = pe ~= ""
	if pe ~= "" then
		petT += dt
		local x, y, w, h = place(pet, "pet_" .. pe, bw * 0.07 + 10 * S - petRecoil * 5 * S, gy - 22 * S - march * 0.5 + bob(9, 0.4), 150 * S, 104 * S)
		P.pmuzzle = Vector2.new(x + w * 0.96, y + h * 0.34)
		if fighting and petT > 1.1 then
			petT, petRecoil = 0, 1
			muzzle(P.pmuzzle.X, P.pmuzzle.Y, 1.2)
			tracer(P.pmuzzle.X, P.pmuzzle.Y, P.mx, P.my - 6 * S, 2.5, Color3.fromRGB(255, 210, 122))
		end
	end
	-- comandante e tropa
	local tint = heroFlash > 0.06 and Color3.fromRGB(255, 170, 160) or Color3.new(1, 1, 1)
	local cx, cy, cw, ch = place(cmdr, V.cmdrEq ~= "" and "cmdr_" .. V.cmdrEq or "cmdr_pershing", bw * 0.19, gy - 6 * S - march, 112 * S, 158 * S)
	cmdr.Visible = V.cmdrEq ~= ""
	cmdr.ImageColor3 = tint
	P.cmx, P.cmy = cx + cw / 2, cy + ch * 0.4
	local uw, uh = (ukind == "inf" and 120 or 180) * S, (ukind == "inf" and 130 or 112) * S
	local ux, uy, uw2, uh2 = place(unit, "unit_" .. cls, bw * 0.335 - recoil * 6 * S, gy + 2 * S - march + (ukind == "tnk" and bob(30, 0.4) or bob(2.2, 0.8)), uw, uh)
	unit.ImageColor3 = V.haste and Color3.fromRGB(255, 226, 190) or tint
	P.hx, P.hy = ux + uw2 / 2, uy + uh2 * 0.5
	P.muzzle = ukind == "inf" and Vector2.new(ux + uw2 * 0.86, uy + uh2 * 0.4) or Vector2.new(ux + uw2 * 0.98, uy + uh2 * 0.37)
	shield.Visible = V.shield == true
	if V.shield then
		local sx = (P.cmx + P.hx) / 2
		local rx = (P.hx - P.cmx) / 2 + 70 * S
		shield.Size = UDim2.fromOffset(rx * 2, 170 * S)
		shield.Position = UDim2.fromOffset(sx - rx, gy - 160 * S)
		shield.BackgroundTransparency = 0.78 + math.sin(clock * 6) * 0.05
	end
	-- esquadrão rival (o da frente leva os tiros) ou o Chefe
	local mn = "mob_" .. V.region .. "_" .. V.mob
	local mw, mh = (boss and 320 or mkind == "inf" and 120 or 180) * S, (boss and 200 or mkind == "inf" and 130 or 116) * S
	local enterX = (1 - enter) ^ 2 * 260 * S
	local ecx = bw * (boss and 0.74 or 0.7) + enterX - lunge
	local alive = f.hp > 0
	local back = boss and {} or mkind == "inf" and { { 72, -22, 0.8 }, { 130, -8, 0.74 } } or { { 100, -24, 0.78 } }
	for i = 2, 3 do
		local m = mobs[i]
		local b = back[i - 1]
		m.Visible = alive and b ~= nil
		if b then
			place(m, mn, ecx + b[1] * S, gy + b[2] * S + bob(2.4 + b[3], 0.8), mw * b[3], mh * b[3])
		end
	end
	local main = mobs[1]
	main.Visible = alive
	local ex, ey, ew, eh = place(main, mn, ecx + (mobFlash > 0 and 3 * S or 0), gy + (boss and 6 or 2) * S + ((mkind == "tnk" or boss) and bob(28, 0.4) or bob(2.6, 0.8)), mw, mh)
	main.ImageColor3 = mobFlash > 0.04 and Color3.fromRGB(255, 200, 190) or Color3.new(1, 1, 1)
	P.mx, P.my, P.mobTop, P.ecx = ex + ew * (boss and 0.42 or 0.4), ey + eh * 0.52, ey, ecx
	P.emuzzle = Vector2.new(ex + ew * 0.06, ey + eh * (mkind == "inf" and 0.42 or 0.36))
	-- barras de vida
	showHp += ((f.max > 0 and f.hp / f.max or 0) - showHp) * math.min(1, dt * 10)
	showHeroHp += ((f.heroMax > 0 and f.heroHp / f.heroMax or 0) - showHeroHp) * math.min(1, dt * 10)
	mobBar.Visible = not walking and alive
	local bwid = (boss and 170 or 86) * S
	setBar(mobBar, ex + ew / 2 - bwid / 2, ey - 10 * S, bwid, (boss and 8 or 5) * S, showHp)
	;(mobBar:FindFirstChild("Fill") :: Frame).BackgroundColor3 = boss and Color3.fromRGB(255, 74, 58) or Color3.fromRGB(240, 176, 48)
	setBar(heroBar, P.hx - 36 * S, math.min(uy, cy + 10 * S) - 12 * S, 72 * S, 5 * S, showHeroHp)
	updateFx(dt)
end

return B
