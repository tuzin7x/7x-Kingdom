-- 7x Kingdom — painel das Torres do Depósito: pátio com 3 plataformas de madeira e pilhas de caixas de munição de
-- tamanhos diferentes. Toque numa plataforma para levantar a caixa de cima (ela sobe e brilha) e toque em outra para
-- largá-la lá (ela cai com um quique). Movimentos, mínimo possível, estrelas, níveis que vão liberando, dica e
-- troféus. Cada movimento é conferido no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local W, H = 420, 266 -- pátio
local BOXH = 26
local COLS = { "#e8524a", "#f2a33a", "#f2d04c", "#5ab84a", "#3d8ee0", "#8a5ad0" }

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function move(st, from: number, to: number)
	local ok, res = SP.claim("cratesMove", { from = from, to = to })
	st.sel = nil
	if not ok or type(res) ~= "table" then
		sound("bad")
		Panels.refresh()
		return
	end
	st.drop = { to = to, box = res.box }
	if res.done then
		st.drop = nil
		if res.win then
			SP.reveal(M.rootFn and M.rootFn(), "📦 Pilha entregue!", "🏗️", string.rep("⭐", res.stars or 1), "#f2a33a")
			sound("fanfare")
		else
			sound("bad")
		end
	end
	Panels.refresh()
end

-- uma caixa de munição: madeira colorida, tiras escuras e o número do tamanho
local function crate(parent: Instance, k: number, n: number, x: number, y: number, maxW: number): Frame
	local w = math.floor(34 + (k - 1) * (maxW - 34) / math.max(1, n - 1))
	local f = K.new("Frame", { Position = UDim2.fromOffset(x - w // 2, y), Size = UDim2.fromOffset(w, BOXH - 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, parent) :: Frame
	K.corner(f, 5)
	local col = Color3.fromHex(COLS[((k - 1) % #COLS) + 1])
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(col:Lerp(Color3.new(1, 1, 1), 0.25), col:Lerp(Color3.new(0, 0, 0), 0.3)) }, f)
	K.stroke(f, Color3.fromHex("#3a2410"), 2, 0)
	for _, sx in { 0.12, 0.88 } do
		K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(sx, 0, 0, 2), Size = UDim2.new(0, 4, 1, -4), BackgroundColor3 = Color3.fromHex("#3a2410"), BackgroundTransparency = 0.35, BorderSizePixel = 0 }, f)
	end
	K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 15, TextColor3 = Color3.fromHex("#fff8e6"), TextStrokeTransparency = 0.4, Text = if w > 70 then "★ " .. k .. " ★" else tostring(k) }, f)
	return f
end

function M.panel(c, s, st)
	local DP = G.Crates
	local d = G.cratesState(s)
	st = st or {}
	if G.castle(s) < DP.HQ then
		SP.banner(c, "📦", "Torres do Depósito", "", "#8a5a2a", "#2a1a0a")
		K.label(c, "🔒 As Torres do Depósito liberam no QG " .. DP.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local gm = d.game
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, H), BackgroundTransparency = 1 })
	-- pátio: céu de fim de tarde, chão de terra e cerca
	local yard = K.frame(row, { Size = UDim2.fromOffset(W, H), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true })
	K.corner(yard, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#8ec8f0")), ColorSequenceKeypoint.new(0.62, Color3.fromHex("#f6e2b0")), ColorSequenceKeypoint.new(0.63, Color3.fromHex("#b08a56")), ColorSequenceKeypoint.new(1, Color3.fromHex("#7a5a34")) }) }, yard)
	K.stroke(yard, Color3.fromHex("#4a3018"), 3, 0)
	local groundY = H - 34
	local n = if gm then DP.LEVELS[gm.lvl].n else 3
	local pegs = if gm then gm.pegs else DP.start(3)
	local colW = W // 3
	local maxW = colW - 16
	for p = 1, 3 do
		local cx = (p - 1) * colW + colW // 2
		-- poste e plataforma
		local pole = K.new("Frame", { Position = UDim2.fromOffset(cx - 4, groundY - (n + 1) * BOXH - 6), Size = UDim2.fromOffset(8, (n + 1) * BOXH + 6), BackgroundColor3 = Color3.fromHex("#6a4a2a"), BorderSizePixel = 0 }, yard)
		K.corner(pole, 4)
		local plat = K.new("Frame", { Position = UDim2.fromOffset(cx - colW // 2 + 6, groundY), Size = UDim2.fromOffset(colW - 12, 14), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, yard)
		K.corner(plat, 4)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#c08a4a"), Color3.fromHex("#6a4220")) }, plat)
		K.stroke(plat, Color3.fromHex(if st.sel == p then "#ffe08a" else "#3a2410"), if st.sel == p then 3 else 1.5, 0)
		K.new("TextLabel", { Position = UDim2.fromOffset(cx - 40, groundY + 14), Size = UDim2.fromOffset(80, 18), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 14, TextColor3 = Color3.fromHex("#fff3c4"), Text = if p == 3 then "🚩 Destino" else ({ "A", "B" })[p] }, yard)
		local stack = pegs[p]
		for h, k in stack do
			local y = groundY - h * BOXH
			local lifted = st.sel == p and h == #stack
			if lifted then
				y = groundY - (n + 1) * BOXH - 10
			end
			local f = crate(yard, k, n, cx, y, maxW)
			if lifted then
				K.stroke(f, Color3.fromHex("#ffe08a"), 3, 0)
			end
			if st.drop and st.drop.to == p and h == #stack then
				local goal = f.Position
				f.Position = goal - UDim2.fromOffset(0, 80)
				K.tween(f, 0.32, { Position = goal }, Enum.EasingStyle.Bounce)
			end
		end
		if gm then
			local hit = K.new("TextButton", { Position = UDim2.fromOffset((p - 1) * colW, 0), Size = UDim2.fromOffset(colW, H), BackgroundTransparency = 1, Text = "" }, yard)
			hit.Activated:Connect(function()
				if st.sel == nil then
					if #pegs[p] > 0 then
						st.sel = p
						sound("tab")
						Panels.refresh()
					end
				elseif st.sel == p then
					st.sel = nil
					Panels.refresh()
				else
					move(st, st.sel, p)
				end
			end)
			K.tag("btn:crates-p" .. p, hit)
		end
	end
	st.drop = nil
	if not gm then
		local tip = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.new(1, -30, 0, 44), BackgroundColor3 = Color3.fromHex("#2a1a0a"), BackgroundTransparency = 0.25, Font = K.BOLD, TextSize = 13, TextWrapped = true, TextColor3 = Color3.fromHex("#fff3c4"),
			Text = "Leve a pilha toda para o 🚩 Destino, uma caixa por vez, sem pôr caixa grande sobre caixa pequena." }, yard)
		K.corner(tip, 8)
	end
	-- coluna da direita
	local x2 = W + 12
	local right = K.frame(row, { Position = UDim2.fromOffset(x2, 0), Size = UDim2.new(1, -x2, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 5)
	if gm then
		local L = DP.LEVELS[gm.lvl]
		local mn = DP.min(L.n)
		K.label(right, string.format("<b>%s · %d caixas</b>", L.name, L.n), 17, { TextColor3 = K.C.gold })
		K.label(right, string.format("📦 Movimentos: %d  ·  mínimo: %d", gm.moves, mn), 15, { TextColor3 = K.C.paper })
		K.label(right, string.format("Valendo agora: %s", string.rep("⭐", DP.stars(gm.moves + 1, L.n))), 14, { TextColor3 = Color3.fromHex("#fff3c4") })
		K.label(right, if st.sel then "Agora toque na plataforma onde a caixa vai." else "Toque numa plataforma para levantar a caixa de cima.", 13, { TextColor3 = Color3.fromHex("#fff3c4") })
		K.label(right, "<b>⭐ Estrelas pelos movimentos</b>", 12, { TextColor3 = K.C.khaki })
		local lim = math.floor(mn * (1 + DP.SLACK2))
		local tiers = { { 3, string.format("%d (o mínimo)", mn) }, { 2, string.format("até %d", lim) }, { 1, string.format("até %d", DP.maxMoves(L.n)) } }
		for _, t in tiers do
			K.label(right, string.format("%s %s · %s", string.rep("⭐", t[1]), t[2], K.rewardText(DP.reward(gm.lvl, t[1], G.castle(s)))), 12, { TextColor3 = K.C.paper })
		end
		local q = K.button(right, "🏳️ Desistir desta pilha", "red", function()
			st.sel = nil
			Panels.act("cratesQuit")
		end, { Size = UDim2.new(1, 0, 0, 28), TextSize = 12 })
		K.tag("btn:crates-quit", q)
	else
		K.label(right, string.format("<b>🏆 Pilhas levadas: %d</b>", d.solved), 15, { TextColor3 = K.C.gold })
		local free = G.cratesFree(s)
		local paid = free <= 0
		local canPlay = not paid or d.paid < DP.MAX_EXTRA
		for li, L in DP.LEVELS do
			local open = li <= d.top
			local card = K.frame(right, { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Color3.new(1, 1, 1) })
			K.corner(card, 9)
			K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex(if open then "#7a5228" else "#3a3a3a"), Color3.fromHex(if open then "#3a240e" else "#1e1e1e")) }, card)
			K.stroke(card, K.C.gold, 1.2, if open then 0.2 else 0.7)
			local best = d.best[tostring(li)]
			K.new("TextLabel", { Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -130, 0, 20), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 15, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("%s · %d caixas", L.name, L.n) }, card)
			K.new("TextLabel", { Position = UDim2.fromOffset(10, 23), Size = UDim2.new(1, -130, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, RichText = true, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left,
				Text = if not open then "🔒 Vença o nível anterior" elseif best then string.format("Recorde: %d · mínimo %d", best, DP.min(L.n)) else string.format("⭐⭐⭐ %s", K.rewardText(DP.reward(li, 3, G.castle(s)))) }, card)
			if open and canPlay then
				local bt = K.button(card, if paid then string.format("💎 %d", DP.EXTRA_GEMS) else "Jogar", if paid then "gem" else "gold", function()
					st.sel = nil
					Panels.act("cratesNew", { lvl = li, paid = paid })
				end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(100, 32), TextSize = 13 })
				K.tag("btn:crates-new" .. li, bt)
				if not paid and li == d.top then
					K.glow(bt)
				end
			end
		end
		if not canPlay then
			K.label(right, "Volte amanhã para mais pilhas.", 13, { TextColor3 = K.C.khaki })
		end
	end
	K.label(right, string.format("Pilhas grátis hoje: %d/%d · extras: %d/%d (💎 %d cada)", G.cratesFree(s), DP.FREE_DAY, d.paid, DP.MAX_EXTRA, DP.EXTRA_GEMS), 11, { TextColor3 = K.C.dim })
	K.label(c, "💡 " .. DP.TIPS[(d.solved % #DP.TIPS) + 1], 13, { TextColor3 = K.C.khaki })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in DP.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.solved >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #DP.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#5a3a1a", "#26160a"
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
			Text = string.format("Pilhas: %d/%d", math.min(d.solved, t.n), t.n) }, tc)
		local inner = K.frame(tc, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("cratesTrophy", { i = i })
			end)
			K.tag("btn:crates-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.solved / t.n, Color3.fromHex("#f2a33a"), 10)
		end
	end
end

function M.open()
	Panels.open("crates", "Torres do Depósito", M.panel)
end

return M
