-- 7x Kingdom — painel do Pátio Travado: pátio de asfalto 6×6 com faixas pintadas, muro de sacos de areia e a
-- saída listrada à direita da 3ª fileira. O jipe do comandante é vermelho com estrela dourada; os outros são jipes
-- verdes e caminhões cáqui. Toque num veículo para escolher (ele brilha) e toque num dos pontos para deslizá-lo: ele
-- anda até lá com uma animação. Ao lado, manobras feitas, mínimo, estrelas, botões de recomeçar e desistir; sem
-- partida, a grade dos 12 pátios com as estrelas de cada um. Cada manobra é conferida no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local CELL = 44
local BOARD = CELL * 6
local COLORS = {
	{ "#7a9a4a", "#3a5a22" },
	{ "#5a7a8a", "#2a4a5a" },
	{ "#8a7a4a", "#5a4a22" },
	{ "#6a8a5a", "#2e4a26" },
	{ "#9a8a6a", "#5a4a32" },
	{ "#5a6a3a", "#2a3418" },
}

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function cellPos(i: number): (number, number)
	return ((i - 1) % 6) * CELL, ((i - 1) // 6) * CELL
end

local function slide(st, ch: string, to: number, from: number)
	local ok, res = SP.claim("jamMove", { v = ch, to = to })
	st.sel = nil
	if not ok or type(res) ~= "table" then
		Panels.refresh()
		return
	end
	st.anim = { ch = ch, from = from }
	sound("tab")
	if res.done then
		st.final = { win = res.win, stars = res.stars, lvl = res.lvl, moves = res.moves, board = res.board }
		if res.win then
			local L = G.Jam.LEVELS[res.lvl]
			SP.reveal(M.rootFn and M.rootFn(), "🚙 Pátio liberado!", "🏁", string.rep("⭐", res.stars or 1) .. " · " .. (if L then L.name else ""), "#e44c3e")
			sound("fanfare")
		end
	end
	Panels.refresh()
end

local function vehicle(parent: Instance, ch: string, v, sel: boolean, idx: number)
	local x, y = cellPos(v.a)
	local w = if v.h then v.len * CELL else CELL
	local h = if v.h then CELL else v.len * CELL
	local hero = ch == "A"
	local f = K.new(if hero or true then "TextButton" else "Frame", { Position = UDim2.fromOffset(x + 3, y + 3), Size = UDim2.fromOffset(w - 6, h - 6), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, parent) :: TextButton
	K.corner(f, 8)
	local c = if hero then { "#ff6a4a", "#a01a10" } else COLORS[(idx % #COLORS) + 1]
	K.new("UIGradient", { Rotation = if v.h then 90 else 0, Color = ColorSequence.new(Color3.fromHex(c[1]), Color3.fromHex(c[2])) }, f)
	K.stroke(f, if sel then Color3.fromHex("#ffe08a") else Color3.fromHex("#141414"), if sel then 3 else 1.5, if sel then 0 else 0.2)
	-- para-brisa na frente (direita ou baixo) e capota/caçamba
	local glass = K.new("Frame", { BackgroundColor3 = Color3.fromHex("#bfe8ff"), BackgroundTransparency = 0.15, BorderSizePixel = 0 }, f)
	K.corner(glass, 3)
	if v.h then
		glass.Position = UDim2.new(1, -16, 0.18, 0)
		glass.Size = UDim2.new(0, 7, 0.64, 0)
	else
		glass.Position = UDim2.new(0.18, 0, 1, -16)
		glass.Size = UDim2.new(0.64, 0, 0, 7)
	end
	if v.len == 3 then
		local bed = K.new("Frame", { BackgroundColor3 = Color3.fromHex("#2a2a1a"), BackgroundTransparency = 0.6, BorderSizePixel = 0 }, f)
		K.corner(bed, 4)
		if v.h then
			bed.Position = UDim2.fromOffset(6, 6)
			bed.Size = UDim2.new(1, -34, 1, -12)
		else
			bed.Position = UDim2.fromOffset(6, 6)
			bed.Size = UDim2.new(1, -12, 1, -34)
		end
		-- listras da lona
		for k = 1, 3 do
			local s = K.new("Frame", { BackgroundColor3 = Color3.fromHex("#141408"), BackgroundTransparency = 0.5, BorderSizePixel = 0 }, bed)
			if v.h then
				s.Position = UDim2.new(k / 4, 0, 0, 2)
				s.Size = UDim2.new(0, 2, 1, -4)
			else
				s.Position = UDim2.new(0, 2, k / 4, 0)
				s.Size = UDim2.new(1, -4, 0, 2)
			end
		end
	end
	K.new("TextLabel", { Size = UDim2.new(1, if v.h then -14 else 0, 1, if v.h then 0 else -14), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 20, TextColor3 = Color3.fromHex("#ffe08a"),
		TextStrokeTransparency = 0.4, Text = if hero then "★" elseif v.len == 3 then "🚚" else "🚙" }, f)
	return f
end

function M.panel(c, s, st)
	local JM = G.Jam
	local d = G.jamState(s)
	st = st or {}
	if G.castle(s) < JM.HQ then
		SP.banner(c, "🚙", "Pátio Travado", "", "#6a3a2a", "#1e100a")
		K.label(c, "🔒 O Pátio Travado libera no QG " .. JM.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local gm = d.game
	if gm then
		st.final = nil
	end
	local lvl = if gm then gm.lvl elseif st.final then st.final.lvl elseif d.last then d.last.lvl else 1
	local board = if gm then gm.board elseif st.final and st.final.board then st.final.board else JM.LEVELS[lvl].board
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, BOARD + 24), BackgroundTransparency = 1 })
	-- muro de sacos de areia e asfalto
	local frame = K.frame(row, { Size = UDim2.fromOffset(BOARD + 34, BOARD + 24), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(frame, 12)
	K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromHex("#c8b080"), Color3.fromHex("#7a6440")) }, frame)
	K.stroke(frame, Color3.fromHex("#e2b33a"), 2, 0.2)
	for k = 0, 11 do
		for _, yy in { 2, BOARD + 14 } do
			local bag = K.new("Frame", { Position = UDim2.fromOffset(6 + k * (BOARD / 12), yy), Size = UDim2.fromOffset(BOARD / 12 - 2, 8), BackgroundColor3 = Color3.fromHex("#a8905a"), BorderSizePixel = 0 }, frame)
			K.corner(bag, 4)
		end
	end
	local lot = K.new("Frame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(BOARD, BOARD), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, frame)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#4a4a48"), Color3.fromHex("#343432")) }, lot)
	for k = 1, 5 do
		K.new("Frame", { Position = UDim2.fromOffset(k * CELL, 4), Size = UDim2.fromOffset(1, BOARD - 8), BackgroundColor3 = Color3.fromHex("#e8e0c0"), BackgroundTransparency = 0.75, BorderSizePixel = 0 }, lot)
		K.new("Frame", { Position = UDim2.fromOffset(4, k * CELL), Size = UDim2.fromOffset(BOARD - 8, 1), BackgroundColor3 = Color3.fromHex("#e8e0c0"), BackgroundTransparency = 0.75, BorderSizePixel = 0 }, lot)
	end
	-- saída listrada
	local ex = K.new("Frame", { Position = UDim2.fromOffset(BOARD + 12, 12 + JM.ROW * CELL + 4), Size = UDim2.fromOffset(20, CELL - 8), BackgroundColor3 = Color3.fromHex("#ffcf3a"), BorderSizePixel = 0 }, frame)
	K.corner(ex, 4)
	for k = 0, 2 do
		K.new("Frame", { Position = UDim2.fromOffset(0, 4 + k * 11), Size = UDim2.fromOffset(20, 5), BackgroundColor3 = Color3.fromHex("#1a1a1a"), BorderSizePixel = 0 }, ex)
	end
	K.new("Frame", { Position = UDim2.fromOffset(BOARD + 10, 12 + JM.ROW * CELL), Size = UDim2.fromOffset(4, CELL), BackgroundColor3 = Color3.fromHex("#3a3a38"), BorderSizePixel = 0 }, frame)
	-- veículos
	local vs = JM.parse(board)
	local order = {}
	for ch in vs do
		table.insert(order, ch)
	end
	table.sort(order)
	local sel = if gm then st.sel else nil
	for k, ch in order do
		local v = vs[ch]
		local f = vehicle(lot, ch, v, sel == ch, k)
		if gm then
			f.Activated:Connect(function()
				st.sel = if st.sel == ch then nil else ch
				sound("tab")
				Panels.refresh()
			end)
			K.tag("btn:jam-v-" .. ch, f)
		end
		if st.anim and st.anim.ch == ch then
			local x0, y0 = cellPos(st.anim.from)
			local goal = f.Position
			f.Position = UDim2.fromOffset(x0 + 3, y0 + 3)
			K.tween(f, 0.22, { Position = goal }, Enum.EasingStyle.Quad)
		end
	end
	st.anim = nil
	-- pontos para onde o veículo escolhido pode ir
	if gm and sel and vs[sel] then
		local v = vs[sel]
		local step = if v.h then 1 else 6
		for _, to in JM.reach(board, sel) do
			local lead = if to > v.a then to + (v.len - 1) * step else to
			local x, y = cellPos(lead)
			local b = K.new("TextButton", { Position = UDim2.fromOffset(x + 4, y + 4), Size = UDim2.fromOffset(CELL - 8, CELL - 8), BackgroundColor3 = Color3.fromHex("#ffe08a"), BackgroundTransparency = 0.55, BorderSizePixel = 0, Text = if v.h then (if to > v.a then "▶" else "◀") else (if to > v.a then "▼" else "▲"), Font = K.HEAD, TextSize = 18, TextColor3 = Color3.fromHex("#3a2406") }, lot)
			K.corner(b, CELL)
			K.pop(b, 0.6, 0.2)
			local from = v.a
			b.Activated:Connect(function()
				slide(st, sel, to, from)
			end)
			K.tag("btn:jam-to-" .. to, b)
		end
	end
	-- coluna da direita
	local x2 = BOARD + 46
	local right = K.frame(row, { Position = UDim2.fromOffset(x2, 0), Size = UDim2.new(1, -x2, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 5)
	local L = JM.LEVELS[lvl]
	local head = K.frame(right, { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromHex("#2a1a14") })
	K.corner(head, 10)
	K.stroke(head, K.C.gold, 1.2, 0.3)
	K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 20, TextColor3 = K.C.paper,
		Text = string.format("🚙 %s · %s", L.name, JM.TIERS[L.tier].name) }, head)
	if gm then
		K.label(right, string.format("<b>Manobras: %d</b> · mínimo: %d", gm.moves, L.min), 16, { TextColor3 = K.C.gold })
		K.label(right, if sel then "Toque num ponto amarelo para deslizar o veículo." else "Toque num veículo e depois num ponto amarelo. Tire o jipe ★ pela saída listrada!", 13, { TextColor3 = Color3.fromHex("#fff3c4") })
		local two = L.min + math.ceil(L.min * 0.5)
		K.label(right, string.format("⭐⭐⭐ até %d manobras · %s", L.min, K.rewardText(JM.reward(lvl, 3, G.castle(s)))), 12, { TextColor3 = K.C.paper })
		K.label(right, string.format("⭐⭐ até %d manobras · %s", two, K.rewardText(JM.reward(lvl, 2, G.castle(s)))), 12, { TextColor3 = K.C.paper })
		K.label(right, string.format("⭐ mais que isso · %s", K.rewardText(JM.reward(lvl, 1, G.castle(s)))), 12, { TextColor3 = K.C.paper })
		local btns = K.frame(right, { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 })
		local r = K.button(btns, "↺ Arrumar de novo", "ghost", function()
			st.sel = nil
			Panels.act("jamReset")
		end, { Size = UDim2.new(0.5, -3, 1, 0), TextSize = 12 })
		K.tag("btn:jam-reset", r)
		local q = K.button(btns, "🏳️ Desistir", "red", function()
			st.sel = nil
			Panels.act("jamQuit")
		end, { Size = UDim2.new(0.5, -3, 1, 0), Position = UDim2.new(0.5, 3, 0, 0), TextSize = 12 })
		K.tag("btn:jam-quit", q)
		K.label(right, "Arrumar de novo volta os veículos ao começo, mas as manobras continuam contando.", 11, { TextColor3 = K.C.dim })
	else
		if st.final then
			if st.final.win then
				K.label(right, string.format("<b>🏁 Pátio liberado!</b> %s em %d manobras", string.rep("⭐", st.final.stars or 1), st.final.moves or 0), 15, { TextColor3 = K.C.gold })
			else
				K.label(right, "<b>😓 Manobras demais.</b> Tente de novo!", 14, { TextColor3 = Color3.fromHex("#ffb08a") })
			end
		end
		K.label(right, string.format("<b>⭐ Estrelas: %d/%d</b> · toque num pátio para jogar", G.jamStars(s), #JM.LEVELS * 3), 13, { TextColor3 = K.C.gold })
		local free = G.jamFree(s)
		local paid = free <= 0
		local canPlay = not paid or d.paid < JM.MAX_EXTRA
		local grid = K.frame(right, { Size = UDim2.new(1, 0, 0, 3 * 50), BackgroundTransparency = 1 })
		local gl = K.new("UIGridLayout", { CellSize = UDim2.new(0.25, -5, 0, 46), CellPadding = UDim2.fromOffset(5, 4), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		gl.Name = "Grade"
		for i, lv in JM.LEVELS do
			local open = G.jamOpen(s, i)
			local stars = d.stars[tostring(i)] or 0
			local style = if not open then "ghost" elseif lv.tier == 1 then "green" elseif lv.tier == 2 then "gold" else "red"
			local txt = if open then string.format("%d\n%s", i, if stars > 0 then string.rep("⭐", stars) else "·") else string.format("🔒 %d", i)
			local b = K.button(grid, txt, style, function()
				if open and canPlay then
					st.final = nil
					Panels.act("jamNew", { lvl = i, paid = paid })
				end
			end, { LayoutOrder = i, TextSize = 13 })
			K.tag("btn:jam-lvl-" .. i, b)
			if open and stars == 0 and canPlay then
				K.glow(b)
			end
		end
		if not canPlay then
			K.label(right, "Volte amanhã para mais pátios.", 13, { TextColor3 = K.C.khaki })
		elseif paid then
			K.label(right, string.format("Sem pátios grátis: cada um custa 💎 %d", JM.EXTRA_GEMS), 12, { TextColor3 = Color3.fromHex("#9ad8ff") })
		end
	end
	K.label(right, string.format("Pátios grátis hoje: %d/%d · extras: %d/%d (💎 %d cada)", G.jamFree(s), JM.FREE_DAY, d.paid, JM.MAX_EXTRA, JM.EXTRA_GEMS), 11, { TextColor3 = K.C.dim })
	K.label(c, "💡 " .. JM.TIPS[(d.solved % #JM.TIPS) + 1], 13, { TextColor3 = K.C.khaki })
	-- troféus
	local total = G.jamStars(s)
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in JM.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and total >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #JM.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#5a2a1a", "#1e0e0a"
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
			Text = string.format("Estrelas: %d/%d", math.min(total, t.n), t.n) }, tc)
		local inner = K.frame(tc, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("jamTrophy", { i = i })
			end)
			K.tag("btn:jam-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, total / t.n, Color3.fromHex("#e44c3e"), 10)
		end
	end
end

function M.open()
	Panels.open("jam", "Pátio Travado", M.panel)
end

return M
