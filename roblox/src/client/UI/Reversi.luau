-- 7x Kingdom — painel do Cerco das Fichas: tabuleiro 8×8 de feltro verde com moldura de madeira, fichas azuis (você)
-- e vermelhas (rival) com brilho. As casas onde você pode jogar mostram um pontinho; a última jogada do rival ganha
-- um anel dourado e as fichas que viraram pulam com mola. Placar, cartão do rival com o jeito de jogar, escada de
-- oficiais, dica e troféus. Cada jogada é conferida no servidor e a do rival é calculada lá.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local CELL = 32
local BOARD = CELL * 8
local BLUE, BLUE2 = Color3.fromHex("#5ab0ff"), Color3.fromHex("#1a4a9a")
local RED, RED2 = Color3.fromHex("#ff7a6a"), Color3.fromHex("#9a1a1a")

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function play(st, i: number)
	local ok, res = SP.claim("reversiPlay", { i = i })
	if not ok or type(res) ~= "table" then
		return
	end
	local flip: { [number]: boolean } = { [i] = true }
	for _, j in res.flipped or {} do
		flip[j] = true
	end
	for _, fm in res.foeMoves or {} do
		flip[fm.i] = true
		for _, j in fm.flipped do
			flip[j] = true
		end
	end
	st.flip = flip
	st.msg = if res.pass then "O rival não tinha jogada e passou a vez." elseif res.youPass then "Você não tinha jogada: o rival jogou de novo." else nil
	if res.done then
		st.final = { board = res.board, you = res.you, foe = res.foe, result = res.result }
		if res.result == "win" then
			SP.reveal(M.rootFn and M.rootFn(), "⚫ Vitória no Cerco!", if res.champ then "🏆" else "🎉", string.format("%d × %d", res.you, res.foe), "#5ab0ff")
			sound("fanfare")
		else
			sound(if res.result == "draw" then "tab" else "bad")
		end
	end
	Panels.refresh()
end

local function disc(parent: Instance, x: number, y: number, p: number, pop: boolean, ring: boolean)
	local f = K.new("Frame", { Position = UDim2.fromOffset(x + 3, y + 3), Size = UDim2.fromOffset(CELL - 6, CELL - 6), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, parent)
	K.corner(f, CELL)
	local c1, c2 = if p == 1 then BLUE else RED, if p == 1 then BLUE2 else RED2
	K.new("UIGradient", { Rotation = 60, Color = ColorSequence.new(c1, c2) }, f)
	if ring then
		K.stroke(f, Color3.fromHex("#ffd75a"), 3, 0)
	else
		K.stroke(f, Color3.fromHex("#101010"), 1.5, 0.3)
	end
	local shine = K.new("Frame", { Position = UDim2.fromScale(0.22, 0.16), Size = UDim2.fromScale(0.34, 0.26), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.5, BorderSizePixel = 0 }, f)
	K.corner(shine, 6)
	if pop then
		K.pop(f, 0.3, 0.35)
	end
	return f
end

function M.panel(c, s, st)
	local RV = G.Reversi
	local d = G.reversiState(s)
	st = st or {}
	if G.castle(s) < RV.HQ then
		SP.banner(c, "⚫", "Cerco das Fichas", "", "#2a6a3a", "#0a1e10")
		K.label(c, "🔒 O Cerco das Fichas libera no QG " .. RV.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local gm = d.game
	if gm then
		st.final = nil
	end
	local board = if gm then gm.board elseif st.final then st.final.board elseif d.last then d.last.board else RV.start()
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, BOARD + 20), BackgroundTransparency = 1 })
	-- moldura de madeira e feltro
	local frame = K.frame(row, { Size = UDim2.fromOffset(BOARD + 20, BOARD + 20), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(frame, 12)
	K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromHex("#8a5a2a"), Color3.fromHex("#4a2a10")) }, frame)
	K.stroke(frame, Color3.fromHex("#e2b33a"), 2, 0.2)
	local felt = K.new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(BOARD, BOARD), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, frame)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#2f8a4a"), Color3.fromHex("#1d6a36")) }, felt)
	for k = 1, 7 do
		K.new("Frame", { Position = UDim2.fromOffset(k * CELL - 1, 0), Size = UDim2.fromOffset(2, BOARD), BackgroundColor3 = Color3.fromHex("#0e3a1c"), BackgroundTransparency = 0.3, BorderSizePixel = 0 }, felt)
		K.new("Frame", { Position = UDim2.fromOffset(0, k * CELL - 1), Size = UDim2.fromOffset(BOARD, 2), BackgroundColor3 = Color3.fromHex("#0e3a1c"), BackgroundTransparency = 0.3, BorderSizePixel = 0 }, felt)
	end
	-- pontinhos das 4 casas-guia
	for _, p in { { 2, 2 }, { 2, 6 }, { 6, 2 }, { 6, 6 } } do
		local dot = K.new("Frame", { Position = UDim2.fromOffset(p[2] * CELL - 3, p[1] * CELL - 3), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = Color3.fromHex("#0e3a1c"), BorderSizePixel = 0 }, felt)
		K.corner(dot, 3)
	end
	local valid: { [number]: boolean } = {}
	if gm then
		for _, i in RV.moves(board, 1) do
			valid[i] = true
		end
	end
	local flip = st.flip or {}
	for i = 1, 64 do
		local r, cc = RV.rc(i)
		local x, y = cc * CELL, r * CELL
		local v = board[i]
		if v ~= 0 then
			disc(felt, x, y, v, flip[i] == true, gm ~= nil and gm.last == i)
		elseif valid[i] then
			local hint = K.new("TextButton", { Position = UDim2.fromOffset(x + 1, y + 1), Size = UDim2.fromOffset(CELL - 2, CELL - 2), BackgroundTransparency = 1, Text = "" }, felt)
			local dot = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = BLUE, BackgroundTransparency = 0.35, BorderSizePixel = 0 }, hint)
			K.corner(dot, 5)
			hint.Activated:Connect(function()
				play(st, i)
			end)
			K.tag("btn:reversi-" .. i, hint)
		end
	end
	st.flip = nil
	-- coluna da direita
	local x2 = BOARD + 32
	local right = K.frame(row, { Position = UDim2.fromOffset(x2, 0), Size = UDim2.new(1, -x2, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 5)
	local a, z = RV.count(board)
	local rv = RV.RIVALS[if gm then gm.rival else math.clamp(d.step, 1, #RV.RIVALS)]
	-- placar
	local score = K.frame(right, { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromHex("#14201a") })
	K.corner(score, 10)
	K.stroke(score, K.C.gold, 1.2, 0.3)
	K.new("TextLabel", { Size = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 22, TextColor3 = BLUE, Text = string.format("🔵 Você: %d", a) }, score)
	K.new("TextLabel", { Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 22, TextColor3 = RED, Text = string.format("🔴 Rival: %d", z) }, score)
	-- cartão do rival
	local card = K.frame(right, { Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(card, 10)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#6a2a2a"), Color3.fromHex("#2a0e0e")) }, card)
	K.new("TextLabel", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1, Text = rv.ic, TextSize = 34 }, card)
	K.new("TextLabel", { Position = UDim2.fromOffset(58, 4), Size = UDim2.new(1, -64, 0, 20), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 16, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = rv.name }, card)
	K.new("TextLabel", { Position = UDim2.fromOffset(58, 24), Size = UDim2.new(1, -64, 0, 34), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextWrapped = true, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = rv.text }, card)
	if gm then
		K.label(right, if st.msg then st.msg else "Toque num pontinho azul: a ficha precisa cercar fichas vermelhas.", 13, { TextColor3 = if st.msg then Color3.fromHex("#ffd08a") else Color3.fromHex("#fff3c4") })
		local step = d.step
		K.label(right, string.format("Vitória: %s", K.rewardText(RV.winReward(step, G.castle(s), false))), 12, { TextColor3 = K.C.paper })
		K.label(right, string.format("Com %d fichas ou mais: +%d 💎", RV.BIG, RV.BIG_GEMS), 12, { TextColor3 = K.C.paper })
		local q = K.button(right, "🏳️ Desistir desta partida", "red", function()
			st.msg = nil
			Panels.act("reversiQuit")
		end, { Size = UDim2.new(1, 0, 0, 28), TextSize = 12 })
		K.tag("btn:reversi-quit", q)
	else
		if st.final then
			local t = if st.final.result == "win" then "🎉 Vitória!" elseif st.final.result == "draw" then "🤝 Empate!" else "😓 Derrota. Tente de novo!"
			K.label(right, string.format("<b>%s</b> %d × %d", t, st.final.you or 0, st.final.foe or 0), 15, { TextColor3 = K.C.gold })
		end
		-- escada de oficiais
		K.label(right, string.format("<b>🏆 Vitórias: %d</b> · campeão: %d vez(es)", d.wins, d.champs), 13, { TextColor3 = K.C.gold })
		for k, r in RV.RIVALS do
			local here = k == d.step
			K.label(right, string.format("%s %s %s · %s", if k < d.step then "✔" elseif here then "▶" else "·", r.ic, r.name, K.rewardText(RV.winReward(k, G.castle(s), false))), 12, { TextColor3 = if here then Color3.fromHex("#ffe08a") else K.C.paper })
		end
		local free = G.reversiFree(s)
		local paid = free <= 0
		if not paid or d.paid < RV.MAX_EXTRA then
			local bt = K.button(right, if paid then string.format("💎 %d · Jogar contra %s", RV.EXTRA_GEMS, rv.name) else string.format("⚫ Jogar contra %s", rv.name), if paid then "gem" else "gold", function()
				st.final, st.msg = nil, nil
				Panels.act("reversiStart", { paid = paid })
			end, { Size = UDim2.new(1, 0, 0, 36), TextSize = 14 })
			K.tag("btn:reversi-start", bt)
			if not paid then
				K.glow(bt)
			end
		else
			K.label(right, "Volte amanhã para mais partidas.", 13, { TextColor3 = K.C.khaki })
		end
	end
	K.label(right, string.format("Partidas grátis hoje: %d/%d · extras: %d/%d (💎 %d cada)", G.reversiFree(s), RV.FREE_DAY, d.paid, RV.MAX_EXTRA, RV.EXTRA_GEMS), 11, { TextColor3 = K.C.dim })
	K.label(c, "💡 " .. RV.TIPS[(d.games % #RV.TIPS) + 1], 13, { TextColor3 = K.C.khaki })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in RV.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.wins >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #RV.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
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
			Text = string.format("Vitórias: %d/%d", math.min(d.wins, t.n), t.n) }, tc)
		local inner = K.frame(tc, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("reversiTrophy", { i = i })
			end)
			K.tag("btn:reversi-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.wins / t.n, BLUE, 10)
		end
	end
end

function M.open()
	Panels.open("reversi", "Cerco das Fichas", M.panel)
end

return M
