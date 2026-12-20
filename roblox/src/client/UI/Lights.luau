-- 7x Kingdom — painel das Luzes da Árvore (Natal): céu de noite com neve, uma árvore verde em camadas e 24
-- lâmpadas redondas. Tocar numa lâmpada troca ela e as vizinhas (elas pulam com mola); acesas brilham em cores de
-- pisca-pisca, apagadas ficam de vidro escuro. Toques, mínimo, estrelas, enfeites da árvore da cidade com a estrela
-- do topo, níveis, dica e troféus. Cada toque é conferido no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local W, H = 300, 280
local CELL = 36
local BULBS = { "#ff4a4a", "#ffd84a", "#4ad96a", "#4aa8ff", "#ff7ae0" }

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function tap(st, i: number)
	local ok, res = SP.claim("lightsTap", { i = i })
	if not ok or type(res) ~= "table" then
		return
	end
	st.pop = i
	if res.done then
		st.pop = nil
		if res.win then
			SP.reveal(M.rootFn and M.rootFn(), "🎄 Árvore acesa!", "🌟", string.rep("⭐", res.stars or 1), "#ffd84a")
			sound("fanfare")
		else
			sound("bad")
		end
	end
	Panels.refresh()
end

-- desenha a árvore com as lâmpadas; b = estado (nil = toda acesa, para a vitrine)
local function tree(parent: Instance, st, b: { boolean }?, playing: boolean)
	local LT = G.Lights
	local ox = (W - LT.W * CELL) // 2
	local oy = 40
	-- camadas verdes (uma por fileira) e tronco
	for r, span in LT.SHAPE do
		local x0, x1 = ox + span[1] * CELL - 8, ox + (span[2] + 1) * CELL + 8
		local f = K.new("Frame", { Position = UDim2.fromOffset(x0, oy + (r - 1) * CELL - 2), Size = UDim2.fromOffset(x1 - x0, CELL + 4), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 1 }, parent)
		K.corner(f, 14)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#3aa04a"), Color3.fromHex("#1a5a2a")) }, f)
	end
	local trunk = K.new("Frame", { Position = UDim2.fromOffset(W // 2 - 14, oy + #LT.SHAPE * CELL), Size = UDim2.fromOffset(28, 22), BackgroundColor3 = Color3.fromHex("#6a4220"), BorderSizePixel = 0 }, parent)
	K.corner(trunk, 4)
	local done = b == nil or LT.allOn(b)
	local star = K.new("TextLabel", { Position = UDim2.fromOffset(W // 2 - 20, oy - 40), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Text = "⭐", TextSize = 32, TextTransparency = if done then 0 else 0.55 }, parent)
	if done then
		K.pop(star, 0.6, 0.5)
	end
	local hit: { [number]: boolean } = {}
	if st.pop then
		for _, j in LT.hits(st.pop) do
			hit[j] = true
		end
	end
	for i, rc in LT.cells do
		local on = b == nil or b[i]
		local col = Color3.fromHex(BULBS[(i % #BULBS) + 1])
		local bx, by = ox + rc[2] * CELL + 4, oy + (rc[1] - 1) * CELL + 4
		if on then
			-- halo de luz atrás da lâmpada
			local halo = K.new("Frame", { Position = UDim2.fromOffset(bx - 4, by - 4), Size = UDim2.fromOffset(CELL, CELL), BackgroundColor3 = col, BackgroundTransparency = 0.6, BorderSizePixel = 0 }, parent)
			K.corner(halo, CELL // 2)
		end
		local bt = K.new("TextButton", { Position = UDim2.fromOffset(bx, by), Size = UDim2.fromOffset(CELL - 8, CELL - 8), BackgroundColor3 = if on then col else Color3.fromHex("#2a3a3a"), BackgroundTransparency = if on then 0 else 0.1, Text = "", AutoButtonColor = playing }, parent)
		K.corner(bt, (CELL - 8) // 2)
		K.stroke(bt, if on then Color3.fromHex("#fff8d0") else Color3.fromHex("#5a6a6a"), if on then 2 else 1.5, if on then 0.1 else 0.3)
		-- brilho: reflexo branco no alto da lâmpada
		local shine = K.new("Frame", { Position = UDim2.fromScale(0.22, 0.14), Size = UDim2.fromScale(0.32, 0.28), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = if on then 0.35 else 0.8, BorderSizePixel = 0 }, bt)
		K.corner(shine, 6)
		if hit[i] then
			K.pop(bt, 0.6, 0.3)
		end
		if playing then
			bt.Activated:Connect(function()
				tap(st, i)
			end)
			K.tag("btn:lights-" .. i, bt)
		end
	end
	st.pop = nil
end

function M.panel(c, s, st)
	local LT = G.Lights
	local d = G.lightsState(s)
	st = st or {}
	if G.castle(s) < LT.HQ then
		SP.banner(c, "🎄", "Luzes da Árvore", "", "#2a7a3a", "#0a2a12")
		K.label(c, "🔒 As Luzes da Árvore liberam no QG " .. LT.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	if not G.xmasOn() then
		SP.banner(c, "🎄", "Luzes da Árvore", "", "#2a7a3a", "#0a2a12")
		K.label(c, "As Luzes da Árvore voltam no Natal (15/12 a 6/1).", 16, { TextColor3 = K.C.khaki })
		return
	end
	local gm = d.game
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, H), BackgroundTransparency = 1 })
	-- céu de noite com neve
	local sky = K.frame(row, { Size = UDim2.fromOffset(W, H), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true })
	K.corner(sky, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#0e1a3a"), Color3.fromHex("#2a3a6a")) }, sky)
	K.stroke(sky, Color3.fromHex("#c8d8ff"), 2.5, 0.1)
	local seed = 7
	local function rnd(a: number, b: number): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return a + seed % (b - a + 1)
	end
	for _ = 1, 26 do
		local sz = rnd(2, 5)
		local flake = K.new("Frame", { Position = UDim2.fromOffset(rnd(4, W - 8), rnd(4, H - 8)), Size = UDim2.fromOffset(sz, sz), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, BorderSizePixel = 0 }, sky)
		K.corner(flake, sz)
	end
	local snow = K.new("Frame", { Position = UDim2.new(0, 0, 1, -16), Size = UDim2.new(1, 0, 0, 16), BackgroundColor3 = Color3.fromHex("#eef4ff"), BorderSizePixel = 0 }, sky)
	K.corner(snow, 6)
	tree(sky, st, if gm then gm.b else nil, gm ~= nil)
	-- coluna da direita
	local x2 = W + 12
	local right = K.frame(row, { Position = UDim2.fromOffset(x2, 0), Size = UDim2.new(1, -x2, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 5)
	if gm then
		local L = LT.LEVELS[gm.lvl]
		local lit = 0
		for i = 1, LT.N do
			if gm.b[i] then
				lit += 1
			end
		end
		K.label(right, string.format("<b>%s</b>", L.name), 17, { TextColor3 = K.C.gold })
		K.label(right, string.format("👆 Toques: %d  ·  mínimo: %d", gm.taps, gm.min), 15, { TextColor3 = K.C.paper })
		K.label(right, string.format("💡 Lâmpadas acesas: %d/%d", lit, LT.N), 14, { TextColor3 = K.C.paper })
		K.bar(right, lit / LT.N, Color3.fromHex("#ffd84a"), 10)
		K.label(right, string.format("Valendo agora: %s", string.rep("⭐", LT.stars(gm.taps + 1, gm.min))), 14, { TextColor3 = Color3.fromHex("#fff3c4") })
		K.label(right, "Tocar numa lâmpada troca ela e as vizinhas de cima, de baixo e dos lados.", 13, { TextColor3 = Color3.fromHex("#fff3c4") })
		K.label(right, "<b>⭐ Estrelas pelos toques</b>", 12, { TextColor3 = K.C.khaki })
		local tiers = { { 3, string.format("%d (o mínimo)", gm.min) }, { 2, string.format("até %d", gm.min + 4) }, { 1, "mais" } }
		for _, t in tiers do
			K.label(right, string.format("%s %s · %s", string.rep("⭐", t[1]), t[2], K.rewardText(LT.reward(gm.lvl, t[1], G.castle(s)))), 12, { TextColor3 = K.C.paper })
		end
		local q = K.button(right, "🏳️ Desistir desta árvore", "red", function()
			Panels.act("lightsQuit")
		end, { Size = UDim2.new(1, 0, 0, 28), TextSize = 12 })
		K.tag("btn:lights-quit", q)
	else
		-- árvore da cidade: enfeites da temporada e estrela do topo
		K.label(right, string.format("<b>🎄 Árvore de Natal da cidade: %d/%d enfeites</b>", d.hung, LT.GOAL), 15, { TextColor3 = K.C.gold })
		K.bar(right, d.hung / LT.GOAL, Color3.fromHex("#ff4a4a"), 10)
		if d.star then
			K.label(right, "🌟 Estrela do topo acesa! Feliz Natal!", 13, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif d.hung >= LT.GOAL then
			K.label(right, K.rewardText(LT.STAR_REW), 12, { TextColor3 = K.C.paper })
			local sb = K.button(right, "🌟 Acender a estrela do topo", "green", function()
				SP.claim("lightsStar")
			end, { Size = UDim2.new(1, 0, 0, 34), TextSize = 12 })
			K.tag("btn:lights-star", sb)
			K.glow(sb)
		else
			K.label(right, string.format("Cada árvore acesa pendura um enfeite. Com %d, a estrela do topo dá: %s", LT.GOAL, K.rewardText(LT.STAR_REW)), 12, { TextColor3 = K.C.paper })
		end
		local free = G.lightsFree(s)
		local paid = free <= 0
		local canPlay = not paid or d.paid < LT.MAX_EXTRA
		for li, L in LT.LEVELS do
			local card = K.frame(right, { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Color3.new(1, 1, 1) })
			K.corner(card, 9)
			K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#2a6a3a"), Color3.fromHex("#0e2a16")) }, card)
			K.stroke(card, K.C.gold, 1.2, 0.2)
			K.new("TextLabel", { Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -120, 0, 20), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 15, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = L.name }, card)
			K.new("TextLabel", { Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -120, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, RichText = true, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left,
				Text = string.format("⭐⭐⭐ %s", K.rewardText(LT.reward(li, 3, G.castle(s)))) }, card)
			if canPlay then
				local bt = K.button(card, if paid then string.format("💎 %d", LT.EXTRA_GEMS) else "Jogar", if paid then "gem" else "gold", function()
					Panels.act("lightsNew", { lvl = li, paid = paid })
				end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(96, 30), TextSize = 13 })
				K.tag("btn:lights-new" .. li, bt)
				if not paid and li == 1 then
					K.glow(bt)
				end
			end
		end
		if not canPlay then
			K.label(right, "Volte amanhã para mais árvores.", 13, { TextColor3 = K.C.khaki })
		end
	end
	K.label(right, string.format("Árvores grátis hoje: %d/%d · extras: %d/%d (💎 %d cada)", G.lightsFree(s), LT.FREE_DAY, d.paid, LT.MAX_EXTRA, LT.EXTRA_GEMS), 11, { TextColor3 = K.C.dim })
	K.label(c, "💡 " .. LT.TIPS[(d.solved % #LT.TIPS) + 1], 13, { TextColor3 = K.C.khaki })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in LT.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.solved >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #LT.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#1a4a2a", "#0a1e10"
		if ready then
			c1, c2 = "#e0a526", "#7a4a08"
		elseif got then
			c1, c2 = "#3f6a3a", "#1d3a1a"
		end
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, tc)
		K.stroke(tc, ready and Color3.fromHex("#ffe08a") or K.C.gold, ready and 3 or 1.5, 0.1)
		K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 6), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = t.ic, TextSize = 32 }, tc)
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 8), Size = UDim2.new(1, -62, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextScaled = true, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = t.name }, tc)
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 30), Size = UDim2.new(1, -62, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
			Text = string.format("Árvores: %d/%d", math.min(d.solved, t.n), t.n) }, tc)
		local inner = K.frame(tc, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("lightsTrophy", { i = i })
			end)
			K.tag("btn:lights-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.solved / t.n, Color3.fromHex("#ffd84a"), 10)
		end
	end
end

function M.open()
	Panels.open("lights", "Luzes da Árvore", M.panel)
end

return M
