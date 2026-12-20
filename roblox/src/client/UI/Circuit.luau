-- 7x Kingdom — painel do Circuito do Dia: três cartões grandes com os minijogos sorteados hoje (✔ quando você já jogou
-- uma partida, ou o botão "Jogar" que abre o jogo), o Baú do Circuito com a barra de progresso, o prêmio fixo, as
-- chances do bônus sorteado e a sequência de dias. Quem confere as partidas e sorteia o bônus é o servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?
M.openGame = nil :: ((string) -> ())?

local TINTS = {
	{ "#2f5a8a", "#0f2240" },
	{ "#7a3a8a", "#2a1035" },
	{ "#8a4a2a", "#35160c" },
}

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

function M.panel(c, s, st)
	local CI = G.Circuit
	if G.castle(s) < CI.HQ then
		SP.banner(c, "🎯", "Circuito do Dia", "", "#3a5a8a", "#101c30")
		K.label(c, "🔒 O Circuito do Dia libera no QG " .. CI.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local d = G.circuitState(s)
	local done, n = G.circuitDone(s)
	local total = #d.picks
	local status = if d.claimed then "✔ Baú aberto hoje" elseif n >= total then "🎁 Baú pronto!" else string.format("%d/%d minijogos", n, total)
	SP.banner(c, "🎯", "Circuito do Dia", status, "#3a5a8a", "#101c30")
	K.label(c, "Todo dia o servidor sorteia 3 minijogos que você já liberou. Jogue uma partida de cada e abra o Baú do Circuito!", 13, { TextColor3 = K.C.paper })

	-- os três cartões
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, 150), BackgroundTransparency = 1 })
	K.list(row, 10, true, Enum.HorizontalAlignment.Center)
	for i, id in d.picks do
		local g = CI.game(id)
		if not g then
			continue
		end
		local ok = done[i] == true
		local card = K.frame(row, { LayoutOrder = i, Size = UDim2.new(1 / 3, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(card, 14)
		local tint = TINTS[((i - 1) % #TINTS) + 1]
		local c1, c2 = tint[1], tint[2]
		if ok then
			c1, c2 = "#3f7a3a", "#163a14"
		end
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, card)
		K.stroke(card, if ok then Color3.fromHex("#b8f0a0") else K.C.gold, if ok then 2.5 else 1.5, 0.1)
		local disc = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = K.C.paper, BackgroundTransparency = 0.82 }, card)
		K.round(disc)
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = g.ic, TextSize = 36 }, disc)
		K.new("TextLabel", { Position = UDim2.new(0, 6, 0, 66), Size = UDim2.new(1, -12, 0, 36), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextWrapped = true, TextColor3 = K.C.paper, Text = g.name, TextStrokeColor3 = Color3.fromHex("#060a12"), TextStrokeTransparency = 0.5 }, card)
		if ok then
			local tick = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 106), Size = UDim2.new(1, -20, 0, 34), BackgroundColor3 = Color3.fromHex("#1d3a1a"), BackgroundTransparency = 0.2, Font = K.BOLD, TextSize = 15, TextColor3 = Color3.fromHex("#b8f0a0"), Text = "✔ Jogado hoje" }, card)
			K.corner(tick, 9)
		else
			local holder = K.frame(card, { Position = UDim2.new(0, 0, 0, 106), Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1 })
			K.list(holder, 0, true, Enum.HorizontalAlignment.Center)
			local b = K.button(holder, "▶ Jogar", "gold", function()
				if M.openGame then
					M.openGame(id)
				end
			end)
			K.tag("btn:circuit-play-" .. i, b)
		end
	end

	-- baú com progresso
	local chest = K.frame(c, { Size = UDim2.new(1, 0, 0, 118), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(chest, 14)
	local ready = not d.claimed and total > 0 and n >= total
	local a1, a2 = "#5a3a1a", "#1e120a"
	if ready then
		a1, a2 = "#e0a526", "#7a4a08"
	elseif d.claimed then
		a1, a2 = "#3f6a3a", "#1d3a1a"
	end
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(a1), Color3.fromHex(a2)) }, chest)
	K.stroke(chest, if ready then Color3.fromHex("#ffe08a") else K.C.gold, if ready then 3 else 1.5, 0.1)
	local box = K.new("TextLabel", { Position = UDim2.new(0, 10, 0, 10), Size = UDim2.fromOffset(96, 96), BackgroundTransparency = 1, Text = if d.claimed then "📭" else "🎁", TextSize = 72 }, chest)
	if ready then
		K.pop(box, 0.6, 0.5)
	end
	local inner = K.frame(chest, { Position = UDim2.new(0, 118, 0, 10), Size = UDim2.new(1, -128, 1, -20), BackgroundTransparency = 1 })
	K.list(inner, 4)
	K.label(inner, "<b>Baú do Circuito</b>", 17, { TextColor3 = K.C.gold })
	local base = { gems = CI.BASE.gems, gold = CI.GOLD * math.max(1, G.castle(s)), items = CI.BASE.items }
	K.label(inner, "Prêmio fixo: " .. K.rewardText(base), 13, { TextColor3 = K.C.paper })
	if d.claimed then
		K.label(inner, "✔ Você já abriu o baú de hoje. Amanhã tem novo sorteio!", 13, { TextColor3 = Color3.fromHex("#b8f0a0") })
	elseif ready then
		local b = K.button(inner, "🎁 Abrir o Baú do Circuito", "green", function()
			local ok, res = SP.claim("circuitClaim")
			if ok and type(res) == "table" then
				local bn = CI.BONUS[res.bonus]
				SP.reveal(M.rootFn and M.rootFn(), "🎯 Circuito do Dia completo!", "🎁", if bn then "Bônus: " .. bn.label else "", "#ffd75a")
				sound("fanfare")
			end
			Panels.refresh()
		end)
		K.tag("btn:circuit-claim", b)
		K.glow(b)
	else
		K.bar(inner, if total > 0 then n / total else 0, Color3.fromHex("#ffd75a"), 12)
		K.label(inner, string.format("Progresso: %d/%d minijogos jogados hoje", n, total), 12, { TextColor3 = K.C.khaki })
	end

	-- chances do bônus (sempre visíveis)
	local ch = CI.chances()
	K.label(c, "🎲 Bônus sorteado no baú (chances):", 13, { Font = K.BOLD, TextColor3 = K.C.gold })
	local odds = K.frame(c, { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 })
	K.list(odds, 8, true)
	for i, bn in CI.BONUS do
		local chip = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = if i == #CI.BONUS then Color3.fromHex("#4a2a6a") else Color3.fromHex("#2a3a4a"), BackgroundTransparency = 0.1, Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X }, odds)
		K.corner(chip, 14)
		K.pad(chip, 10, 0)
		K.list(chip, 6, true)
		K.new("TextLabel", { LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, Text = bn.label }, chip)
		K.new("TextLabel", { LayoutOrder = 2, BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#ffd75a"), Text = string.format("%d%%", math.floor(ch[i] * 100 + 0.5)) }, chip)
	end
	local nextAt = CI.STREAK_EVERY - (d.streak % CI.STREAK_EVERY)
	K.label(c, string.format("🔥 Sequência: %d dia(s) seguidos · a cada %d dias seguidos: +%d 💎 (faltam %d)", d.streak, CI.STREAK_EVERY, CI.STREAK_GEMS, nextAt), 13, { TextColor3 = Color3.fromHex("#ffd08a") })
	K.label(c, string.format("Baús abertos no total: %d · vale qualquer partida do dia, grátis ou extra.", d.total), 11, { TextColor3 = K.C.dim })
end

function M.open()
	Panels.open("circuit", "Circuito do Dia", M.panel)
end

return M
