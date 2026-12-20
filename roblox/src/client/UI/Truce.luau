-- 7x Kingdom — Futebol da Trégua: painel (história de 1914, disputas do dia, taças de gols e chances) e a
-- tela da disputa de pênaltis por cima de tudo: trave de madeira na neve, goleiro, bola, placar com as 5
-- rodadas e 3 cantos com a chance de cada um. O canto vai para o servidor (truceKick); o sorteio do goleiro
-- e do batedor rival acontece lá. A tela só anima o resultado que voltou.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))

-- sorteio fixo (sempre a mesma arrumação)
local seed = 1914
local function rnd(a: number?, b: number?): number
	seed = (seed * 16807) % 2147483647
	local u = seed / 2147483647
	return (a or 0) + u * ((b or 1) - (a or 0))
end

local M = {}
-- o Main liga aqui a raiz da interface (a tela da disputa fica por cima dos painéis)
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local STORY = "No Natal de 1914, em alguns trechos da frente ocidental, soldados dos dois lados saíram das trincheiras e jogaram futebol na terra de ninguém, com bolas de couro, latas e até capacetes como trave. Ninguém lembra direito do placar: o que ficou foi o dia sem tiros."
local DIR_TXT = { "à esquerda", "no meio", "à direita" }
local ZX = { 1 / 6, 0.5, 5 / 6 } -- centro de cada canto, em fração da largura do gol
-- gol na tela (frações da tela): centro X, base, largura e altura
local GX, GB, GW, GH = 0.5, 0.8, 0.6, 0.5
local BALL_Y = 0.85 -- marca do pênalti
local YOU_C = "#6b7a3a" -- camisa do seu time (cáqui)
local FOE_C = "#5a6f8c" -- camisa dos vizinhos (cinza-azulado)

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end
local function pct(p: number): string
	return tostring(math.floor(p * 100 + 0.5)) .. "%"
end

-- boneco simples: corpo, cabeça, luvas (goleiro)
local function keeper(parent: Instance, col: string, z: number): Frame
	local k = K.new("Frame", { Name = "Goleiro", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(64, 104), BackgroundTransparency = 1, ZIndex = z }, parent)
	-- pernas
	for i, x in { 0.36, 0.64 } do
		local leg = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(x, 0, 1, 0), Size = UDim2.fromOffset(13, 36), BackgroundColor3 = K.hex("#2a2a2a"), ZIndex = z, Rotation = i == 1 and 8 or -8 }, k)
		K.corner(leg, 5)
	end
	local body = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(40, 46), BackgroundColor3 = K.hex(col), ZIndex = z + 1 }, k)
	K.corner(body, 10)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)) }, body)
	K.stroke(body, Color3.new(0, 0, 0), 1.5, 0.4)
	-- cachecol de lã (inverno)
	local sc = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(42, 8), BackgroundColor3 = K.hex("#c8322b"), ZIndex = z + 2 }, body)
	K.corner(sc, 4)
	-- braços abertos com luvas
	for i, side in { -1, 1 } do
		local arm = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, side * 26, 1, -60), Size = UDim2.fromOffset(11, 36), BackgroundColor3 = K.hex(col), ZIndex = z, Rotation = side * 35 }, k)
		K.corner(arm, 5)
		local glove = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(15, 15), BackgroundColor3 = K.hex("#e8dcc0"), ZIndex = z + 1 }, arm)
		K.round(glove)
		local _ = i
	end
	local head = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -74), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = K.hex("#e9c49a"), ZIndex = z + 2 }, k)
	K.round(head)
	K.stroke(head, Color3.new(0, 0, 0), 1, 0.5)
	-- gorro de lã
	local cap = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(26, 12), BackgroundColor3 = K.hex(col), ZIndex = z + 3 }, head)
	K.corner(cap, 6)
	local pom = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(9, 9), BackgroundColor3 = K.hex("#f2efe6"), ZIndex = z + 3 }, cap)
	K.round(pom)
	return k
end

-- trave de madeira com rede, fixada no campo
local function goal(parent: Instance, z: number): Frame
	local g = K.new("Frame", { Name = "Gol", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(GX, GB), Size = UDim2.fromScale(GW, GH), BackgroundColor3 = K.hex("#0e1a12"), BackgroundTransparency = 0.55, ZIndex = z }, parent)
	-- rede
	for i = 1, 13 do
		K.new("Frame", { Position = UDim2.new(i / 14, 0, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = z }, g)
	end
	for i = 1, 5 do
		K.new("Frame", { Position = UDim2.new(0, 0, i / 6, 0), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = z }, g)
	end
	-- traves e travessão de madeira
	local wood = { Color3.fromHex("#b58a52"), Color3.fromHex("#6e4a24") }
	for _, p in { { UDim2.new(0, -9, 0, -9), UDim2.new(0, 12, 1, 9) }, { UDim2.new(1, -3, 0, -9), UDim2.new(0, 12, 1, 9) }, { UDim2.new(0, -9, 0, -9), UDim2.new(1, 21, 0, 12) } } do
		local post = K.new("Frame", { Position = p[1], Size = p[2], BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z + 4 }, g)
		K.corner(post, 4)
		K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(wood[1], wood[2]) }, post)
		K.stroke(post, Color3.fromHex("#3a2610"), 1.5, 0.2)
	end
	-- neve em cima do travessão
	local snow = K.new("Frame", { Position = UDim2.new(0, -10, 0, -14), Size = UDim2.new(1, 22, 0, 7), BackgroundColor3 = Color3.fromHex("#f7fbff"), BorderSizePixel = 0, ZIndex = z + 5 }, g)
	K.corner(snow, 4)
	return g
end

-- campo nevado com linhas, arame farpado ao fundo e flocos caindo
local function pitch(ov: Instance, z: number): Frame
	local f = K.new("Frame", { Name = "Campo", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z }, ov)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#1b2740")),
		ColorSequenceKeypoint.new(0.29, Color3.fromHex("#4a5a78")),
		ColorSequenceKeypoint.new(0.3, Color3.fromHex("#cfd9e2")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#7f9a6c")),
	}) }, f)
	-- trincheiras e arame ao fundo (linha do horizonte)
	for i = 0, 9 do
		local post = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.05 + i * 0.1, 0, 0.3, 2), Size = UDim2.fromOffset(4, 18), BackgroundColor3 = Color3.fromHex("#3a2c1c"), BorderSizePixel = 0, ZIndex = z + 1, Rotation = (i % 3 - 1) * 6 }, f)
		local _ = post
	end
	for k = 0, 1 do
		K.new("Frame", { Position = UDim2.new(0, 0, 0.3, -12 + k * 7), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromHex("#2a2a2a"), BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = z + 1 }, f)
	end
	-- área e marca do pênalti
	local box = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, GB), Size = UDim2.new(0.84, 0, 0.3, 0), BackgroundTransparency = 1, ZIndex = z + 1 }, f)
	K.stroke(box, Color3.fromHex("#ffffff"), 3, 0.25)
	local spot = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, BALL_Y, 12), Size = UDim2.fromOffset(14, 8), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15, ZIndex = z + 1 }, f)
	K.round(spot)
	-- flocos
	for _ = 1, 40 do
		local sz = math.floor(rnd(3, 8))
		local fl = K.new("Frame", { Position = UDim2.new(rnd(), 0, rnd() * 0.95, 0), Size = UDim2.fromOffset(sz, sz), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = rnd(0.1, 0.5), BorderSizePixel = 0, ZIndex = z + 9 }, f)
		K.round(fl)
	end
	return f
end

-- placar de madeira: VOCÊ x VIZINHOS e as 5 rodadas de cada lado
local function board(ov: Instance, m, z: number)
	local b = K.new("Frame", { Name = "Placar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(440, 66), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z }, ov)
	K.corner(b, 12)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#6e4a24"), Color3.fromHex("#3a2610")) }, b)
	K.stroke(b, Color3.fromHex("#e0b46a"), 2.5, 0.1)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 32, TextColor3 = K.C.paper, ZIndex = z + 1,
		Text = string.format("%d  ×  %d", m.you, m.foe), TextStrokeTransparency = 0.5 }, b)
	K.new("TextLabel", { Position = UDim2.new(0, 12, 0, 4), Size = UDim2.new(0.34, 0, 0, 26), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextColor3 = K.hex("#d8e6a0"), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 1, Text = "VOCÊ" }, b)
	K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 4), Size = UDim2.new(0.34, 0, 0, 26), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextColor3 = K.hex("#bcd2f0"), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = z + 1, Text = "VIZINHOS" }, b)
	-- bolinhas das rodadas: verde = gol, vermelho = perdeu, vazio = falta
	local mine, theirs = {}, {}
	for _, e in m.log do
		table.insert(e.k == "s" and mine or theirs, e.g)
	end
	local TR = G.Truce
	for side, list in { mine, theirs } do
		local row = K.new("Frame", { AnchorPoint = Vector2.new(side == 1 and 0 or 1, 1), Position = UDim2.new(side == 1 and 0 or 1, side == 1 and 12 or -12, 1, -8), Size = UDim2.fromOffset(TR.KICKS * 20, 15), BackgroundTransparency = 1, ZIndex = z + 1 }, b)
		K.list(row, 5, true, side == 1 and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right)
		for i = 1, TR.KICKS do
			local v = list[i]
			local dot = K.new("Frame", { LayoutOrder = i, Size = UDim2.fromOffset(15, 15), BackgroundColor3 = v == nil and Color3.fromHex("#2a1a0a") or (v and Color3.fromHex("#5ad96a") or Color3.fromHex("#e0392b")), ZIndex = z + 2 }, row)
			K.round(dot)
			K.stroke(dot, Color3.fromHex("#e0b46a"), 1.2, 0.3)
		end
	end
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.fromOffset(160, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.khaki, ZIndex = z + 1,
		Text = string.format("Rodada %d de %d", math.min(m.r, TR.KICKS), TR.KICKS) }, b)
end

local cur: Frame? = nil

local function close()
	local ov = cur
	cur = nil
	if ov then
		K.tween(ov, 0.2, { BackgroundTransparency = 1 })
		task.delay(0.2, function()
			ov:Destroy()
		end)
	end
end

local draw: (ov: Frame) -> ()

-- resultado final da disputa por cima do campo
local function final(ov: Frame, res)
	local z = 120
	local word = res.out == "win" and "VITÓRIA!" or (res.out == "draw" and "EMPATE" or "DERROTA")
	local col = res.out == "win" and "#ffd84a" or (res.out == "draw" and "#cfe0ff" or "#ffb0a0")
	local card = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromOffset(420, 220), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z }, ov)
	K.corner(card, 16)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#22344f"), Color3.fromHex("#0f1a2e")) }, card)
	K.stroke(card, K.C.gold, 3, 0.05)
	K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 12), Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 46, TextColor3 = K.hex(col), Text = "⚽ " .. word, ZIndex = z + 1, TextStrokeTransparency = 0.4 }, card)
	K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 64), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 26, TextColor3 = K.C.paper, Text = string.format("Você %d × %d Vizinhos", res.m.you, res.m.foe), ZIndex = z + 1 }, card)
	K.new("TextLabel", { Position = UDim2.new(0, 16, 0, 96), Size = UDim2.new(1, -32, 0, 56), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 16, TextWrapped = true, TextColor3 = K.C.gold, Text = K.rewardText(res.rew or {}), ZIndex = z + 1 }, card)
	local b = K.button(card, "Fechar", "gold", close, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(170, 42), ZIndex = z + 2 })
	b.ZIndex = z + 2
	for _, d in b:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = z + 3
		end
	end
	K.pop(card, 0.6, 0.4)
	sound(res.out == "loss" and "bad" or "fanfare")
end

-- anima o lance que voltou do servidor e redesenha
local function play(ov: Frame, res)
	local g = ov:FindFirstChild("Gol", true) :: Frame?
	local ball = ov:FindFirstChild("Bola", true) :: TextLabel?
	local kp = g and g:FindFirstChild("Goleiro") :: Frame?
	if not g or not ball or not kp then
		draw(ov)
		return
	end
	local target = res.kind == "shoot" and res.d or res.shot -- para onde a bola vai
	local dive = res.kind == "shoot" and res.dive or res.d -- para onde o goleiro pula
	local scored = if res.kind == "shoot" then res.goal else not res.saved
	-- bola: da marca até o canto (no gol), girando e diminuindo (posições em fração da tela)
	local fx = GX + (ZX[target] - 0.5) * GW
	local fy = GB - GH * (target == 2 and 0.58 or 0.68)
	if not scored and dive == target then
		fy += GH * 0.12 -- espalmada: para nas luvas
	end
	K.tween(ball, 0.45, { Position = UDim2.fromScale(fx, fy), Size = UDim2.fromOffset(26, 26), TextSize = 22, Rotation = 540 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	-- goleiro: pula para o canto escolhido (deitando o corpo)
	local rot = dive == 1 and -70 or (dive == 3 and 70 or 0)
	local up = dive == 2 and -26 or -10
	K.tween(kp, 0.38, { Position = UDim2.new(ZX[dive], 0, 1, up), Rotation = rot }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	sound("tab")
	task.delay(0.55, function()
		if not ov.Parent then
			return
		end
		local mine = res.kind == "shoot"
		local good = (mine and scored) or (not mine and not scored)
		local txt
		if mine then
			txt = scored and "GOOOL!" or "DEFENDEU O GOLEIRO!"
		else
			txt = scored and "GOL DOS VIZINHOS" or "QUE DEFESA!"
		end
		local big = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(600, 70), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 56,
			TextColor3 = good and Color3.fromHex("#ffe066") or Color3.fromHex("#ffb0a0"), Text = txt, ZIndex = 140 }, ov)
		K.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 3, Transparency = 0.1 }, big)
		K.pop(big, 0.5, 0.3)
		sound(good and "good" or "bad")
		task.delay(1.0, function()
			if not ov.Parent then
				return
			end
			if res.done then
				draw(ov)
				final(ov, res)
			else
				draw(ov)
			end
		end)
	end)
end

local busy = false
local function kick(ov: Frame, d: number)
	if busy then
		return
	end
	busy = true
	local ok, res = Panels.act("truceKick", { d = d })
	if ok and type(res) == "table" and res.kind then
		play(ov, res)
		task.delay(1.6, function()
			busy = false
		end)
	else
		busy = false
		draw(ov)
	end
end

-- (re)desenha a disputa com o estado atual; última disputa terminada fica só com o placar
draw = function(ov: Frame)
	for _, ch in ov:GetChildren() do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
	local s = Net.s
	if not s then
		return
	end
	local d = G.truceState(s)
	local m = d.m
	local z = 90
	pitch(ov, z)
	local g = goal(ov, z + 10)
	if not m then
		-- disputa acabou: placar final congelado
		local last = d.last or { you = 0, foe = 0 }
		board(ov, { you = last.you, foe = last.foe, log = last.log or {}, r = G.Truce.KICKS }, z + 20)
		keeper(g, FOE_C, z + 12)
		return
	end
	board(ov, m, z + 20)
	local shooting = m.ph == "shoot"
	keeper(g, shooting and FOE_C or YOU_C, z + 12)
	-- bola na marca do pênalti
	K.new("TextLabel", { Name = "Bola", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, BALL_Y), Size = UDim2.fromOffset(36, 36), BackgroundTransparency = 1, Text = "⚽", TextSize = 32, ZIndex = z + 30 }, ov)
	-- batedor (só na sua vez de defender aparece o rival; na sua vez de chutar, a dica fica no rodapé)
	local odds = G.truceOdds(s) or { 0, 0, 0 }
	for i = 1, 3 do
		local hot = not shooting and i == m.tell
		local zb = K.new("TextButton", { Name = "Canto" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(ZX[i], 0, 0.5, 0), Size = UDim2.new(1 / 3, -14, 1, -16), BackgroundColor3 = shooting and Color3.fromHex("#ffd84a") or Color3.fromHex("#7fd6ff"),
			BackgroundTransparency = hot and 0.55 or 0.8, Text = "", AutoButtonColor = true, ZIndex = z + 20 }, g)
		K.corner(zb, 10)
		K.stroke(zb, Color3.new(1, 1, 1), hot and 3 or 1.5, hot and 0 or 0.4)
		local tag = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(104, 44), BackgroundColor3 = Color3.fromHex("#0c1220"), BackgroundTransparency = 0.25, Font = K.HEAD, TextSize = 24, TextYAlignment = Enum.TextYAlignment.Top,
			TextColor3 = shooting and Color3.fromHex("#ffe066") or Color3.fromHex("#bfe8ff"), Text = pct(odds[i]), ZIndex = z + 21 }, zb)
		K.corner(tag, 8)
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, Text = shooting and "chance de gol" or "chance do chute", ZIndex = z + 22 }, tag)
		K.new("UIPadding", { PaddingTop = UDim.new(0, 2) }, tag)
		K.tag("btn:truce-" .. i, zb)
		zb.MouseButton1Click:Connect(function()
			kick(ov, i)
		end)
	end
	-- rodapé com a instrução
	local tip
	if shooting then
		tip = "⚽ Sua vez de chutar! O goleiro rival lembra dos seus chutes."
	else
		tip = "🧤 Sua vez de defender! O batedor olha " .. DIR_TXT[m.tell] .. "."
	end
	local bar = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.fromOffset(640, 30), BackgroundColor3 = Color3.fromHex("#0c1220"), BackgroundTransparency = 0.2, Font = K.BOLD, TextSize = 16, TextColor3 = K.C.paper, Text = tip, ZIndex = z + 30 }, ov)
	K.corner(bar, 10)
	-- botão de sair (a disputa fica salva no servidor)
	local x = K.button(ov, "✕", "ghost", close, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(42, 42), ZIndex = z + 40 })
	x.ZIndex = z + 40
end

-- abre (ou volta para) a tela da disputa
function M.match()
	local root = M.rootFn and M.rootFn()
	if not root then
		return
	end
	if cur then
		cur:Destroy()
	end
	local ov = K.new("Frame", { Name = "FutebolTregua", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#07090c"), BackgroundTransparency = 0.1, ZIndex = 88, ClipsDescendants = true }, root)
	cur = ov
	busy = false
	draw(ov)
end

local function start()
	local ok = Panels.act("truceStart")
	if ok then
		sound("march")
		M.match()
	end
end

function M.panel(c, s)
	local TR = G.Truce
	local on = G.xmasOn()
	SP.banner(c, "⚽", "Futebol da Trégua", on and "Pênaltis na terra de ninguém até 6 de janeiro" or "Volta na Trégua de Natal (15/12 a 6/1)", "#2f6a34", "#123018")
	if G.castle(s) < TR.HQ then
		K.label(c, "🔒 O Futebol da Trégua libera no QG " .. TR.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local story = K.card(c, K.C.parch)
	K.label(story, STORY, 14, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#3a3020") })
	local d = G.truceState(s)
	local row = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50) })
	K.list(row, 10, true)
	local b
	if d.m then
		b = K.button(row, string.format("▶ Continuar disputa  (%d × %d)", d.m.you, d.m.foe), "green", function()
			M.match()
		end, { TextSize = 18 })
		K.glow(b)
	else
		b = K.button(row, string.format("⚽ Jogar disputa  (%d/%d hoje)", d.n, TR.DAY_MAX), "gold", start, { TextSize = 18 })
		if not on then
			K.disable(b, "Fora da época")
		elseif G.truceLeft(s) <= 0 then
			K.disable(b, "Disputas de hoje jogadas · volte amanhã")
		else
			K.glow(b)
		end
	end
	K.tag("btn:truce-play", b)
	local info = string.format("⚽ Gols no evento: <b>%d</b> · 🏆 Vitórias: <b>%d</b>", d.goals, d.wins)
	if d.last then
		info ..= string.format("\nÚltima disputa: %d × %d", d.last.you, d.last.foe)
	end
	K.label(row, info, 15, { Size = UDim2.fromOffset(300, 46), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center })
	-- taças de gols da temporada
	local cups = K.frame(c, { Size = UDim2.new(1, 0, 0, 150), BackgroundTransparency = 1 })
	K.list(cups, 10, true, Enum.HorizontalAlignment.Center)
	for i, cup in TR.CUPS do
		local got = d.got[tostring(i)] == true
		local ready = not got and d.goals >= cup.n
		local card = K.frame(cups, { LayoutOrder = i, Size = UDim2.new(1 / #TR.CUPS, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(card, 12)
		local c1, c2 = "#24452a", "#102414"
		if ready then
			c1, c2 = "#e0a526", "#7a4a08"
		elseif got then
			c1, c2 = "#3f6a3a", "#1d3a1a"
		end
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, card)
		K.stroke(card, ready and Color3.fromHex("#ffe08a") or K.C.gold, ready and 3 or 1.5, 0.1)
		local ic = K.new("TextLabel", { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1, Text = cup.ic, TextSize = 36 }, card)
		if ready then
			K.pop(ic, 0.3, 0.4)
		end
		K.new("TextLabel", { Position = UDim2.new(0, 62, 0, 8), Size = UDim2.new(1, -68, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = cup.name,
			TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.4 }, card)
		K.new("TextLabel", { Position = UDim2.new(0, 62, 0, 32), Size = UDim2.new(1, -68, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
			Text = string.format("%d gols", cup.n) }, card)
		local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 60), Size = UDim2.new(1, -20, 1, -66), BackgroundTransparency = 1 })
		K.list(inner, 6)
		K.label(inner, K.rewardText(cup.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local ob = K.button(inner, "Pegar", "green", function()
				SP.claim("truceCup", { i = i })
			end)
			K.tag("btn:truce-cup-" .. i, ob)
			K.glow(ob)
		else
			K.bar(inner, d.goals / cup.n, Color3.fromHex("#5ad96a"), 10)
			K.label(inner, string.format("%d/%d", math.min(d.goals, cup.n), cup.n), 12, { TextColor3 = K.C.dim })
		end
	end
	-- chances (sempre à mostra)
	local kb = TR.odds(TR.KEEPER_BASE)
	local sw = TR.odds(TR.shooterW(1))
	local odds = K.card(c, K.C.olive2)
	K.label(odds, "<b>Chances</b>", 17, { TextColor3 = K.C.gold })
	K.label(odds, string.format("Seu chute: no começo, o goleiro rival pula %s para a esquerda, %s no meio e %s para a direita. Cada chute seu num canto deixa ele mais atento ali na próxima rodada: a chance de gol de cada canto aparece na hora.",
		pct(kb[1]), pct(kb[2]), pct(kb[3])), 14)
	K.label(odds, string.format("Sua defesa: o batedor rival chuta %s das vezes no canto para onde olha e %s em cada um dos outros. Ele olha para cada canto com a mesma chance.", pct(sw[1]), pct(sw[2])), 14)
	K.label(odds, string.format("Prêmios: %s de ouro por gol e %s de comida por defesa (× nível do QG), mais %d 💎 por vitória, %d 💎 por empate e %d 💎 por derrota.", tostring(TR.GOAL_GOLD), tostring(TR.SAVE_FOOD), TR.RESULT.win.gems, TR.RESULT.draw.gems, TR.RESULT.loss.gems), 13, { TextColor3 = K.C.dim })
end

function M.open()
	Panels.open("truce", "Futebol da Trégua", M.panel)
end

return M
