-- 7x Kingdom — painel do Bingo do Quartel: globo com a última bola e o locutor, botão de sortear, pacote extra,
-- chances da próxima bola, cartela 5×5 com carimbos e linhas douradas, prêmios, últimas bolas e troféus.
-- O sorteio roda no servidor; aqui só se mostra.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?


local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

-- bola colorida pela coluna (letra em cima, número embaixo)
local function ball(parent: Instance, n: number, size: number, order: number?)
	local BG = G.Bingo
	local col = BG.COLS[BG.colOf(n)]
	local b = K.new("Frame", { LayoutOrder = order or 0, Size = UDim2.fromOffset(size, size), BackgroundColor3 = Color3.fromHex(col.col) }, parent)
	K.corner(b, size)
	K.new("UIGradient", { Rotation = 60, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("#9a9a9a")) }, b)
	K.stroke(b, Color3.fromHex("#fff3c4"), size > 50 and 3 or 1.5, 0.1)
	local face = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.64, 0.64), BackgroundColor3 = Color3.fromHex("#fbf6ea") }, b)
	K.corner(face, size)
	K.new("TextLabel", { Position = UDim2.fromScale(0, 0.04), Size = UDim2.fromScale(1, 0.36), BackgroundTransparency = 1, Font = K.BOLD, TextSize = math.max(8, math.floor(size * 0.16)), TextColor3 = Color3.fromHex(col.col), Text = col.l }, face)
	K.new("TextLabel", { Position = UDim2.fromScale(0, 0.34), Size = UDim2.fromScale(1, 0.6), BackgroundTransparency = 1, Font = K.HEAD, TextSize = math.max(10, math.floor(size * 0.3)), TextColor3 = Color3.fromHex("#2a1a0a"), Text = tostring(n) }, face)
	return b
end

local function draw(st)
	local ok, res = SP.claim("bingoDraw")
	if not ok or type(res) ~= "table" then
		return
	end
	st.last = res
	if res.full then
		local BG = G.Bingo
		SP.reveal(M.rootFn and M.rootFn(), "🎱 BINGO! Cartela cheia!", "🎉", "Prêmio: " .. K.rewardText(BG.FULL_REW), "#ffd75a")
		sound("fanfare")
	elseif #res.lines > 0 or res.corners then
		sound("fanfare")
	elseif res.hit then
		sound("good")
	end
	Panels.refresh()
end

function M.panel(c, s, st)
	local BG = G.Bingo
	local d = G.bingoState(s)
	if G.castle(s) < BG.HQ then
		SP.banner(c, "🎱", "Bingo do Quartel", "", "#2a7a4a", "#0a2a1a")
		K.label(c, "🔒 O Bingo do Quartel libera no QG " .. BG.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, 276), BackgroundTransparency = 1 })
	-- coluna do globo
	local left = K.frame(row, { Size = UDim2.new(0, 226, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(left, 14)
	K.stroke(left, K.C.gold, 2, 0.1)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#2a6a44"), Color3.fromHex("#0e2a1a")) }, left)
	K.pad(left, 8, 8)
	K.list(left, 6, false, Enum.HorizontalAlignment.Center)
	local globe = K.frame(left, { Size = UDim2.fromOffset(104, 104), BackgroundColor3 = Color3.fromHex("#cfe8ff"), BackgroundTransparency = 0.55 })
	K.corner(globe, 60)
	K.stroke(globe, Color3.fromHex("#e9b949"), 3, 0)
	local lastBall = st.last and st.last.ball or d.order[#d.order]
	if lastBall then
		local b = ball(globe, lastBall, 84)
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromScale(0.5, 0.5)
		if st.last then
			K.pop(b, 0.4, 0.3)
		end
	else
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "🎱", TextSize = 50 }, globe)
	end
	local msg
	if st.last then
		local r = st.last
		msg = string.format("<b>%s</b> %s · %s", BG.label(r.ball), r.call or "", r.hit and "✔ Na sua cartela!" or "Não está na cartela")
	else
		msg = "Toque em sortear para tirar a próxima bola."
	end
	K.label(left, msg, 12, { TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Center })
	local balls = G.bingoBalls(s)
	if balls > 0 then
		local db = K.button(left, string.format("🎱 Sortear bola (%d)", balls), "gold", function()
			draw(st)
		end, { Size = UDim2.new(1, 0, 0, 38) })
		K.tag("btn:bingo-draw", db)
		K.glow(db)
	elseif d.packs < BG.MAX_PACKS then
		local bb = K.button(left, string.format("💎 %d · +%d bolas (%d/%d)", BG.PACK_GEMS, BG.PACK, d.packs, BG.MAX_PACKS), "gem", function()
			Panels.act("bingoBuy")
		end, { Size = UDim2.new(1, 0, 0, 38), TextSize = 13 })
		K.tag("btn:bingo-buy", bb)
	else
		K.label(left, "Volte amanhã para mais bolas.", 13, { TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Center })
	end
	local onCard, leftBalls = G.bingoOdds(s)
	K.label(left, string.format("<b>🎲 Próxima bola:</b> 1 em %d · chance de cair na sua cartela: %s", leftBalls, SP.pct(leftBalls > 0 and onCard / leftBalls or 0)), 11, { TextColor3 = Color3.fromHex("#ffe9a8"), TextXAlignment = Enum.TextXAlignment.Center })
	-- cartela
	local CS = 40
	local cardW = CS * 5 + 4 * 4 + 16
	local card = K.frame(row, { Position = UDim2.new(0, 236, 0, 0), Size = UDim2.new(0, cardW, 1, 0), BackgroundColor3 = Color3.fromHex("#f6efdc") })
	K.corner(card, 14)
	K.stroke(card, Color3.fromHex("#8a5a2a"), 2.5, 0)
	K.pad(card, 8, 6)
	local grid = K.frame(card, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	K.new("UIGridLayout", { CellSize = UDim2.fromOffset(CS, CS), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder, StartCorner = Enum.StartCorner.TopLeft }, grid)
	-- cabeçalho B I N G O
	for k, cc in BG.COLS do
		local h = K.new("Frame", { LayoutOrder = k, BackgroundColor3 = Color3.fromHex(cc.col) }, grid)
		K.corner(h, 10)
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 28, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5, Text = cc.l }, h)
	end
	-- casas que estão em linha completa
	local inLine = {}
	for li, cells in BG.LINES do
		if d.lines[tostring(li)] then
			for _, i in cells do
				inLine[i] = true
			end
		end
	end
	for i = 1, 25 do
		local v = d.card[i]
		local mk = BG.marked(d.card, d.drawn, i)
		local cell = K.new("Frame", { LayoutOrder = 5 + i, BackgroundColor3 = Color3.fromHex(inLine[i] and "#ffe08a" or "#ffffff") }, grid)
		K.corner(cell, 8)
		K.stroke(cell, inLine[i] and Color3.fromHex("#c88a10") or Color3.fromHex("#c8b898"), inLine[i] and 2 or 1, 0)
		if v == 0 then
			K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "⭐", TextSize = 26 }, cell)
		else
			K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 22, TextColor3 = Color3.fromHex("#2a1a0a"), Text = tostring(v) }, cell)
			if mk then
				local stamp = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.82), BackgroundColor3 = Color3.fromHex("#d8283a"), BackgroundTransparency = 0.45 }, cell)
				K.corner(stamp, 40)
				K.stroke(stamp, Color3.fromHex("#a8101a"), 2, 0.2)
				if st.last and st.last.ball == v then
					K.pop(stamp, 1.6, 0.3)
				end
			end
		end
	end
	-- coluna da direita: prêmios e últimas bolas
	local right = K.frame(row, { Position = UDim2.new(0, 246 + cardW, 0, 0), Size = UDim2.new(1, -(246 + cardW), 1, 0), BackgroundTransparency = 1 })
	K.list(right, 6)
	local nLines = 0
	for _ in d.lines do
		nLines += 1
	end
	K.label(right, string.format("<b>🏆 Prêmios desta cartela</b> · %d/12 linhas", nLines), 15, { TextColor3 = K.C.gold })
	K.label(right, "➖ Cada linha (fileira, coluna ou diagonal): " .. K.rewardText(G.bingoLineReward(s)), 12, { TextColor3 = K.C.paper })
	K.label(right, string.format("%s Quatro cantos: %s", d.corners and "✔" or "◻", K.rewardText(BG.CORNER_REW)), 12, { TextColor3 = d.corners and Color3.fromHex("#b8f0a0") or K.C.paper })
	K.label(right, "🎉 Cartela cheia: " .. K.rewardText(BG.FULL_REW) .. " e cartela nova", 12, { TextColor3 = Color3.fromHex("#ffe9a8") })
	K.label(right, string.format("<b>Últimas bolas</b> · %d de %d já saíram", #d.order, BG.MAXN), 13, { TextColor3 = K.C.khaki })
	local hist = K.frame(right, { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 })
	K.list(hist, 4, true)
	local from = math.max(1, #d.order - 5)
	for k = #d.order, from, -1 do
		ball(hist, d.order[k], 38, #d.order - k)
	end
	if #d.order == 0 then
		K.label(hist, "Nenhuma bola ainda.", 12, { TextColor3 = K.C.dim })
	end
	K.label(right, string.format("Bolas grátis hoje: %d/%d · extras: %d · cartelas cheias: %d", G.bingoFree(s), BG.FREE_DAY, d.extra, d.cards), 11, { TextColor3 = K.C.dim })
	if balls > 0 and d.packs < BG.MAX_PACKS then
		local bb = K.button(right, string.format("💎 %d · +%d bolas (%d/%d)", BG.PACK_GEMS, BG.PACK, d.packs, BG.MAX_PACKS), "gem", function()
			Panels.act("bingoBuy")
		end, { Size = UDim2.new(1, 0, 0, 32), TextSize = 12 })
		K.tag("btn:bingo-buy", bb)
	end
	K.label(c, "Cada número só sai uma vez por cartela. Todo número da sua cartela que sair é carimbado sozinho; linhas, quatro cantos e cartela cheia pagam na hora.", 13, { TextColor3 = K.C.khaki })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in BG.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.cards >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #BG.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#1f3550", "#0f1a2e"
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
			Text = string.format("Cartelas cheias: %d/%d", math.min(d.cards, t.n), t.n) }, tc)
		local inner = K.frame(tc, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("bingoTrophy", { i = i })
			end)
			K.tag("btn:bingo-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.cards / t.n, Color3.fromHex("#ffd75a"), 10)
		end
	end
end

function M.open()
	Panels.open("bingo", "Bingo do Quartel", M.panel)
end

return M
