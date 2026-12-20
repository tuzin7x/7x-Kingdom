-- 7x Kingdom — painel das Bandeiras na Colina: painel de madeira 7×6 sobre a colina (toque numa coluna para soltar a
-- sua bandeira, que cai com animação; a do rival cai logo depois), cartão do oficial rival com o jeito de jogar,
-- escada dos 3 oficiais com prêmios, resultado com a linha vencedora brilhando, dica e troféus. A jogada do rival
-- e a conferência de 4 em linha ficam no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local CS, GAP = 38, 4 -- casa e espaço
local MINE, FOE = "#e8524a", "#3d8ee0" -- bandeira sua (vermelha) e do rival (azul)

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function drop(st, c: number)
	local ok, res = SP.claim("hillDrop", { c = c })
	if not ok or type(res) ~= "table" then
		return
	end
	st.anim = { c = res.c, r = res.r, fc = res.foe, fr = res.foeR, t = os.clock() }
	if res.done then
		st.final = { board = res.board, line = res.line, result = res.result, fast = res.fast == true }
		if res.champ then
			SP.reveal(M.rootFn and M.rootFn(), "🚩 Campeão da Colina!", "🏆", "Você venceu os 3 oficiais!", "#ffd75a")
			sound("fanfare")
		elseif res.result == "win" then
			SP.reveal(M.rootFn and M.rootFn(), "🚩 4 em linha!", "🏁", if res.fast then "Vitória relâmpago!" else "Vitória na Colina!", "#ffb38a")
			sound("fanfare")
		elseif res.result == "draw" then
			sound("tab")
		else
			sound("bad")
		end
	end
	Panels.refresh()
end

-- bandeirinha redonda (disco com mastro e pano)
local function flagDisc(parent: Instance, x: number, y: number, col: string, glow: boolean): Frame
	local d = K.new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CS, CS), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 3 }, parent)
	K.corner(d, CS // 2)
	local c1 = Color3.fromHex(col)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(c1:Lerp(Color3.new(1, 1, 1), 0.35), c1:Lerp(Color3.new(0, 0, 0), 0.25)) }, d)
	K.stroke(d, if glow then Color3.fromHex("#fff3a0") else c1:Lerp(Color3.new(0, 0, 0), 0.45), if glow then 3 else 1.5, 0)
	K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = if col == MINE then "🚩" else "🏳️", TextSize = 20, ZIndex = 4 }, d)
	return d
end

function M.panel(c, s, st)
	local HL = G.Hill
	local d = G.hillState(s)
	st = st or {}
	if G.castle(s) < HL.HQ then
		SP.banner(c, "🚩", "Bandeiras na Colina", "", "#c0563a", "#2a120a")
		K.label(c, "🔒 As Bandeiras na Colina liberam no QG " .. HL.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local gm = d.game
	if gm then
		st.final = nil
	end
	local fin = st.final
	local board = if gm then gm.board elseif fin then fin.board else nil
	local H = 340
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, H), BackgroundTransparency = 1 })
	local BW = HL.COLS * (CS + GAP) - GAP + 20
	-- colina e painel de madeira
	local hill = K.frame(row, { Size = UDim2.fromOffset(BW + 16, H), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(hill, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#8fd0ff")), ColorSequenceKeypoint.new(0.32, Color3.fromHex("#cfeaff")), ColorSequenceKeypoint.new(0.33, Color3.fromHex("#6fbf4a")), ColorSequenceKeypoint.new(1, Color3.fromHex("#3a7a2a")) }) }, hill)
	K.stroke(hill, Color3.fromHex("#6a4a1a"), 3, 0)
	local top = 30
	local frameH = HL.ROWS * (CS + GAP) - GAP + 16
	local wood = K.frame(hill, { Position = UDim2.fromOffset(8, top), Size = UDim2.fromOffset(BW, frameH), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(wood, 10)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#b07a42"), Color3.fromHex("#6e4422")) }, wood)
	K.stroke(wood, Color3.fromHex("#e2b33a"), 2, 0)
	wood.ClipsDescendants = true
	local lineSet: { [number]: boolean } = {}
	if fin and fin.line then
		for _, i in fin.line do
			lineSet[i] = true
		end
	end
	-- a queda das bandeiras anima uma vez só (o próximo redesenho já mostra tudo no lugar)
	local anim = st.anim
	if anim and (anim.shown or os.clock() - anim.t > 2) then
		anim = nil
	end
	if st.anim then
		st.anim.shown = true
	end
	local function cellPos(r: number, cc: number): (number, number)
		return 10 + (cc - 1) * (CS + GAP), 8 + (HL.ROWS - r) * (CS + GAP)
	end
	for r = 1, HL.ROWS do
		for cc = 1, HL.COLS do
			local x, y = cellPos(r, cc)
			local hole = K.new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CS, CS), BackgroundColor3 = Color3.fromHex("#3a2410"), BackgroundTransparency = 0.15, ZIndex = 2 }, wood)
			K.corner(hole, CS // 2)
			local v = if board then board[HL.idx(r, cc)] else 0
			if v ~= 0 then
				local disc = flagDisc(wood, x, y, if v == 1 then MINE else FOE, lineSet[HL.idx(r, cc)] == true)
				-- bandeira recém-solta cai do alto
				if anim and ((v == 1 and anim.c == cc and anim.r == r) or (v == 2 and anim.fc == cc and anim.fr == r)) then
					disc.Position = UDim2.fromOffset(x, -CS)
					local delay = if v == 2 then 0.45 else 0
					if v == 2 then
						disc.Visible = false
					end
					task.delay(delay, function()
						if disc.Parent then
							disc.Visible = true
							K.tween(disc, 0.38, { Position = UDim2.fromOffset(x, y) }, Enum.EasingStyle.Bounce)
						end
					end)
				end
			end
		end
	end
	-- botões das colunas (setas em cima e a coluna inteira tocável)
	if gm then
		for cc = 1, HL.COLS do
			local x = 10 + (cc - 1) * (CS + GAP)
			local full = HL.dropRow(gm.board, cc) == nil
			local arrow = K.new("TextButton", { Position = UDim2.fromOffset(8 + x, 2), Size = UDim2.fromOffset(CS, 24), BackgroundColor3 = Color3.fromHex(if full then "#6a5a4a" else "#ffcf5a"), Text = if full then "✖" else "▼", Font = K.BOLD, TextSize = 16, TextColor3 = Color3.fromHex("#3a2406"), AutoButtonColor = not full }, hill)
			K.corner(arrow, 8)
			K.stroke(arrow, Color3.fromHex("#8a5410"), 1.5, 0)
			local col = K.new("TextButton", { Position = UDim2.fromOffset(x - 2, 4), Size = UDim2.fromOffset(CS + 4, frameH - 8), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5 }, wood)
			if not full then
				local function go()
					drop(st, cc)
				end
				arrow.Activated:Connect(go)
				col.Activated:Connect(go)
				K.tag("btn:hill-" .. cc, col)
			end
		end
	else
		K.new("TextLabel", { Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 17, TextColor3 = Color3.fromHex("#2a3a5a"),
			Text = if fin then (if fin.result == "win" then "🏁 Você fez 4 em linha!" elseif fin.result == "draw" then "🤝 Empate: painel cheio" else "🏳️ O rival fez 4 em linha") else "🚩 Faça 4 em linha!" }, hill)
	end
	-- legenda das cores embaixo do painel
	K.new("TextLabel", { Position = UDim2.fromOffset(8, top + frameH + 4), Size = UDim2.new(1, -16, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#fff3c4"), TextStrokeTransparency = 0.5, Text = "🔴 Você  ·  🔵 Rival  ·  você começa" }, hill)
	-- coluna da direita
	local x2 = BW + 28
	local right = K.frame(row, { Position = UDim2.fromOffset(x2, 0), Size = UDim2.new(1, -x2, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 6)
	local rv = HL.RIVALS[if gm then gm.rival else math.clamp(d.step, 1, #HL.RIVALS)]
	local rc = K.frame(right, { Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(rc, 10)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#2a4a8a"), Color3.fromHex("#14204a")) }, rc)
	K.stroke(rc, K.C.gold, 1.5, 0.2)
	K.new("TextLabel", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, TextSize = 34, Text = rv.ic }, rc)
	K.new("TextLabel", { Position = UDim2.fromOffset(56, 6), Size = UDim2.new(1, -62, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 17, TextScaled = true, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = rv.name }, rc)
	K.new("TextLabel", { Position = UDim2.fromOffset(56, 30), Size = UDim2.new(1, -62, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#9fd0ff"), TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("Oficial %d de %d", if gm then gm.rival else d.step, #HL.RIVALS) }, rc)
	K.label(right, rv.text, 12, { TextColor3 = K.C.khaki })
	if gm then
		local la = st.anim
		K.label(right, if la and la.fc then string.format("O rival soltou na coluna %d. Sua vez!", la.fc) else "Sua vez: toque numa coluna.", 14, { TextColor3 = Color3.fromHex("#fff3c4") })
		K.label(right, string.format("🚩 Bandeiras suas: <b>%d</b> · vitória em até %d vale +💎 %d", gm.mine, HL.FAST, HL.FAST_GEMS), 12, { TextColor3 = K.C.paper })
		K.label(right, "<b>Prêmio se vencer</b>", 12, { TextColor3 = K.C.khaki })
		K.label(right, K.rewardText(HL.winReward(gm.rival, G.castle(s), false)), 13, { TextColor3 = K.C.gold })
		local q = K.button(right, "🏳️ Desistir da partida", "red", function()
			Panels.act("hillQuit")
		end, { Size = UDim2.new(1, 0, 0, 28), TextSize = 12 })
		K.tag("btn:hill-quit", q)
	else
		if fin then
			K.label(right, if fin.result == "win" then (if fin.fast then "<b>🏆 Vitória relâmpago!</b>" else "<b>🏆 Vitória!</b>") elseif fin.result == "draw" then "<b>🤝 Empate.</b> Você ganhou comida." else "<b>Derrota.</b> A linha do rival está brilhando no painel.", 15, { TextColor3 = if fin.result == "win" then Color3.fromHex("#b8f0a0") elseif fin.result == "draw" then K.C.paper else Color3.fromHex("#ff8a7a") })
		end
		K.label(right, string.format("<b>🏆 Vitórias: %d</b> · empates: %d · campeão %d vez(es)", d.wins, d.draws, d.champs), 13, { TextColor3 = K.C.gold })
		-- escada dos oficiais
		local lad = K.frame(right, { Size = UDim2.new(1, 0, 0, 3 * 40 + 8), BackgroundTransparency = 1 })
		K.list(lad, 4)
		for i, r in HL.RIVALS do
			local cur = i == d.step
			local card = K.frame(lad, { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromHex(if cur then "#4a5f9a" else "#1e2a44"), BackgroundTransparency = if cur then 0 else 0.25 })
			K.corner(card, 8)
			if cur then
				K.stroke(card, Color3.fromHex("#ffd75a"), 2, 0)
			end
			K.new("TextLabel", { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, TextSize = 22, Text = r.ic }, card)
			K.new("TextLabel", { Position = UDim2.fromOffset(38, 2), Size = UDim2.new(1, -42, 0, 17), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("%d. %s", i, r.name) }, card)
			K.new("TextLabel", { Position = UDim2.fromOffset(38, 19), Size = UDim2.new(1, -42, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, RichText = true, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, Text = K.rewardText(HL.winReward(i, G.castle(s), false)) }, card)
		end
		local free = G.hillFree(s)
		if free > 0 then
			local nb = K.button(right, string.format("🚩 Nova partida (%d grátis)", free), "gold", function()
				st.final, st.anim = nil, nil
				Panels.act("hillStart")
			end, { Size = UDim2.new(1, 0, 0, 38) })
			K.tag("btn:hill-start", nb)
			K.glow(nb)
		elseif d.paid < HL.MAX_EXTRA then
			local nb = K.button(right, string.format("💎 %d · Partida extra (%d/%d)", HL.EXTRA_GEMS, d.paid, HL.MAX_EXTRA), "gem", function()
				st.final, st.anim = nil, nil
				Panels.act("hillStart", { paid = true })
			end, { Size = UDim2.new(1, 0, 0, 38), TextSize = 13 })
			K.tag("btn:hill-start", nb)
		else
			K.label(right, "Volte amanhã para mais partidas.", 13, { TextColor3 = K.C.khaki })
		end
		K.label(right, string.format("Empate: %s · Derrota: %s · Campeão (3º oficial): %s", K.rewardText({ food = HL.DRAW_FOOD * math.max(1, G.castle(s)) }), K.rewardText({ food = HL.LOSE_FOOD * math.max(1, G.castle(s)) }), K.rewardText(HL.CHAMP)), 11, { TextColor3 = K.C.paper })
	end
	K.label(right, string.format("Partidas grátis hoje: %d/%d · extras: %d/%d (💎 %d cada)", G.hillFree(s), HL.FREE_DAY, d.paid, HL.MAX_EXTRA, HL.EXTRA_GEMS), 11, { TextColor3 = K.C.dim })
	K.label(c, "💡 " .. HL.TIPS[(d.games % #HL.TIPS) + 1], 13, { TextColor3 = K.C.khaki })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in HL.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.wins >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #HL.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#5a3a2a", "#2a1a10"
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
				SP.claim("hillTrophy", { i = i })
			end)
			K.tag("btn:hill-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.wins / t.n, Color3.fromHex("#ffb38a"), 10)
		end
	end
end

function M.open()
	Panels.open("hill", "Bandeiras na Colina", M.panel)
end

return M
