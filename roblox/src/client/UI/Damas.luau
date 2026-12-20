-- 7x Kingdom — painel das Damas do Quartel: tabuleiro de madeira clara e escura com moldura dourada, peças azuis (você)
-- e vermelhas (rival) com relevo, General com coroa 👑. Toque numa peça que pode jogar (anel claro) e depois num dos
-- pontos para onde ela vai; se for comer, o ponto mostra quantas peças. A última jogada do rival fica marcada com um
-- anel dourado na saída e na chegada e as peças que mexeram pulam. Placar, cartão do rival, escada de oficiais, dica e
-- troféus. Cada jogada é conferida no servidor e a do rival é calculada lá.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local CELL = 34
local BOARD = CELL * 8
local BLUE, BLUE2 = Color3.fromHex("#5ab0ff"), Color3.fromHex("#1a4a9a")
local RED, RED2 = Color3.fromHex("#ff7a6a"), Color3.fromHex("#9a1a1a")
local GOLD = Color3.fromHex("#ffd75a")

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function play(st, from: number, to: number)
	local ok, res = SP.claim("damasPlay", { from = from, to = to })
	st.sel = nil
	if not ok or type(res) ~= "table" then
		Panels.refresh()
		return
	end
	local pop: { [number]: boolean } = {}
	if res.you then
		pop[res.you.to] = true
	end
	if res.foe then
		pop[res.foe.to] = true
	end
	st.pop = pop
	if res.you and #res.you.caps > 0 then
		sound("cannon")
	end
	if res.done then
		st.final = { board = res.board, result = res.result }
		if res.result == "win" then
			SP.reveal(M.rootFn and M.rootFn(), "♟️ Vitória nas Damas!", if res.champ then "🏆" else "🎉", "", "#5ab0ff")
			sound("fanfare")
		else
			sound(if res.result == "draw" then "tab" else "bad")
		end
	end
	Panels.refresh()
end

local function piece(parent: Instance, x: number, y: number, v: number, pop: boolean, ring: boolean)
	local f = K.new("Frame", { Position = UDim2.fromOffset(x + 4, y + 4), Size = UDim2.fromOffset(CELL - 8, CELL - 8), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, parent)
	K.corner(f, CELL)
	local mine = v > 0
	K.new("UIGradient", { Rotation = 60, Color = ColorSequence.new(if mine then BLUE else RED, if mine then BLUE2 else RED2) }, f)
	K.stroke(f, if ring then GOLD else Color3.fromHex("#101010"), if ring then 3 else 1.5, if ring then 0 else 0.3)
	-- aro interno (relevo de peça de damas)
	local inner = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), BackgroundColor3 = if mine then BLUE2 else RED2, BackgroundTransparency = 0.55, BorderSizePixel = 0 }, f)
	K.corner(inner, CELL)
	if math.abs(v) == 2 then
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "👑", TextSize = 17, Font = K.HEAD }, f)
	else
		local shine = K.new("Frame", { Position = UDim2.fromScale(0.2, 0.14), Size = UDim2.fromScale(0.32, 0.22), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.5, BorderSizePixel = 0 }, f)
		K.corner(shine, 6)
	end
	if pop then
		K.pop(f, 0.4, 0.35)
	end
	return f
end

function M.panel(c, s, st)
	local DM = G.Damas
	local d = G.damasState(s)
	st = st or {}
	if G.castle(s) < DM.HQ then
		SP.banner(c, "♟️", "Damas do Quartel", "", "#6a4a2a", "#1e140a")
		K.label(c, "🔒 As Damas do Quartel liberam no QG " .. DM.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local gm = d.game
	if gm then
		st.final = nil
	end
	local board = if gm then gm.board elseif st.final then st.final.board elseif d.last then d.last.board else DM.start()
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, BOARD + 20), BackgroundTransparency = 1 })
	local frame = K.frame(row, { Size = UDim2.fromOffset(BOARD + 20, BOARD + 20), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(frame, 12)
	K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromHex("#8a5a2a"), Color3.fromHex("#4a2a10")) }, frame)
	K.stroke(frame, Color3.fromHex("#e2b33a"), 2, 0.2)
	local wood = K.new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(BOARD, BOARD), BackgroundColor3 = Color3.fromHex("#e8cf9a"), BorderSizePixel = 0 }, frame)
	-- jogadas possíveis
	local moves = if gm then DM.moves(board, 1) else {}
	local movable: { [number]: boolean } = {}
	local mustCap = false
	for _, mv in moves do
		movable[mv.from] = true
		if #mv.caps > 0 then
			mustCap = true
		end
	end
	local last = if gm then gm.last else nil
	local mark: { [number]: boolean } = {}
	if last then
		mark[last.from] = true
		mark[last.to] = true
	end
	local pop = st.pop or {}
	local sel = if gm then st.sel else nil
	for i = 1, 64 do
		local r, cc = DM.rc(i)
		local x, y = cc * CELL, r * CELL
		local dark = (r + cc) % 2 == 1
		if dark then
			local sq = K.new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CELL, CELL), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, wood)
			K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromHex("#8a5a32"), Color3.fromHex("#6a3e1e")) }, sq)
			if mark[i] then
				local ring = K.new("Frame", { Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(CELL - 4, CELL - 4), BackgroundTransparency = 1 }, sq)
				K.corner(ring, 4)
				K.stroke(ring, GOLD, 2, 0.15)
			end
		end
		local v = board[i]
		if v ~= 0 then
			piece(wood, x, y, v, pop[i] == true, sel == i)
			if gm and movable[i] and v > 0 then
				if sel ~= i then
					local halo = K.new("Frame", { Position = UDim2.fromOffset(x + 1, y + 1), Size = UDim2.fromOffset(CELL - 2, CELL - 2), BackgroundTransparency = 1 }, wood)
					K.corner(halo, CELL)
					K.stroke(halo, if mustCap then Color3.fromHex("#ff9a4a") else Color3.fromHex("#e8f4ff"), 2, 0.2)
				end
				local hit = K.new("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CELL, CELL), BackgroundTransparency = 1, Text = "" }, wood)
				hit.Activated:Connect(function()
					st.sel = if st.sel == i then nil else i
					sound("tab")
					Panels.refresh()
				end)
				K.tag("btn:damas-p-" .. i, hit)
			end
		end
	end
	st.pop = nil
	-- destinos da peça escolhida
	if sel then
		for _, mv in moves do
			if mv.from == sel then
				local r, cc = DM.rc(mv.to)
				local x, y = cc * CELL, r * CELL
				local b = K.new("TextButton", { Position = UDim2.fromOffset(x + 6, y + 6), Size = UDim2.fromOffset(CELL - 12, CELL - 12), BackgroundColor3 = if #mv.caps > 0 then Color3.fromHex("#ff9a4a") else GOLD, BackgroundTransparency = 0.25, BorderSizePixel = 0,
					Text = if #mv.caps > 0 then "×" .. #mv.caps else "", Font = K.HEAD, TextSize = 14, TextColor3 = Color3.fromHex("#3a1a06") }, wood)
				K.corner(b, CELL)
				K.pop(b, 0.5, 0.2)
				local from, to = mv.from, mv.to
				b.Activated:Connect(function()
					play(st, from, to)
				end)
				K.tag("btn:damas-to-" .. mv.to, b)
			end
		end
	end
	-- coluna da direita
	local x2 = BOARD + 32
	local right = K.frame(row, { Position = UDim2.fromOffset(x2, 0), Size = UDim2.new(1, -x2, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 5)
	local a, z = DM.count(board)
	local rv = DM.RIVALS[if gm then gm.rival else math.clamp(d.step, 1, #DM.RIVALS)]
	local score = K.frame(right, { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromHex("#1e1610") })
	K.corner(score, 10)
	K.stroke(score, K.C.gold, 1.2, 0.3)
	K.new("TextLabel", { Size = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 22, TextColor3 = BLUE, Text = string.format("🔵 Você: %d", a) }, score)
	K.new("TextLabel", { Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 22, TextColor3 = RED, Text = string.format("🔴 Rival: %d", z) }, score)
	local card = K.frame(right, { Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(card, 10)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#6a2a2a"), Color3.fromHex("#2a0e0e")) }, card)
	K.new("TextLabel", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1, Text = rv.ic, TextSize = 34 }, card)
	K.new("TextLabel", { Position = UDim2.fromOffset(58, 4), Size = UDim2.new(1, -64, 0, 20), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 16, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = rv.name }, card)
	K.new("TextLabel", { Position = UDim2.fromOffset(58, 24), Size = UDim2.new(1, -64, 0, 34), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextWrapped = true, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = rv.text }, card)
	if gm then
		local hint = if sel then "Toque num ponto para mover a peça." elseif mustCap then "Comer é obrigatório: toque numa peça com anel laranja." else "Toque numa peça com anel claro para ver as jogadas."
		K.label(right, hint, 13, { TextColor3 = if mustCap then Color3.fromHex("#ffd08a") else Color3.fromHex("#fff3c4") })
		K.label(right, string.format("Vitória: %s", K.rewardText(DM.winReward(d.step, G.castle(s), false))), 12, { TextColor3 = K.C.paper })
		K.label(right, string.format("Com %d peças ou mais: +%d 💎", DM.BIG, DM.BIG_GEMS), 12, { TextColor3 = K.C.paper })
		K.label(right, string.format("Sem comer nem fazer General por %d jogadas: empate.", DM.QUIET), 11, { TextColor3 = K.C.dim })
		local q = K.button(right, "🏳️ Desistir desta partida", "red", function()
			st.sel = nil
			Panels.act("damasQuit")
		end, { Size = UDim2.new(1, 0, 0, 28), TextSize = 12 })
		K.tag("btn:damas-quit", q)
	else
		if st.final then
			local t = if st.final.result == "win" then "🎉 Vitória!" elseif st.final.result == "draw" then "🤝 Empate!" else "😓 Derrota. Tente de novo!"
			K.label(right, string.format("<b>%s</b> %d × %d", t, a, z), 15, { TextColor3 = K.C.gold })
		end
		K.label(right, string.format("<b>🏆 Vitórias: %d</b> · campeão: %d vez(es)", d.wins, d.champs), 13, { TextColor3 = K.C.gold })
		for k, r in DM.RIVALS do
			local here = k == d.step
			K.label(right, string.format("%s %s %s · %s", if k < d.step then "✔" elseif here then "▶" else "·", r.ic, r.name, K.rewardText(DM.winReward(k, G.castle(s), false))), 12, { TextColor3 = if here then Color3.fromHex("#ffe08a") else K.C.paper })
		end
		local free = G.damasFree(s)
		local paid = free <= 0
		if not paid or d.paid < DM.MAX_EXTRA then
			local bt = K.button(right, if paid then string.format("💎 %d · Jogar contra %s", DM.EXTRA_GEMS, rv.name) else string.format("♟️ Jogar contra %s", rv.name), if paid then "gem" else "gold", function()
				st.final, st.sel = nil, nil
				Panels.act("damasStart", { paid = paid })
			end, { Size = UDim2.new(1, 0, 0, 36), TextSize = 14 })
			K.tag("btn:damas-start", bt)
			if not paid then
				K.glow(bt)
			end
		else
			K.label(right, "Volte amanhã para mais partidas.", 13, { TextColor3 = K.C.khaki })
		end
	end
	K.label(right, string.format("Partidas grátis hoje: %d/%d · extras: %d/%d (💎 %d cada)", G.damasFree(s), DM.FREE_DAY, d.paid, DM.MAX_EXTRA, DM.EXTRA_GEMS), 11, { TextColor3 = K.C.dim })
	K.label(c, "💡 " .. DM.TIPS[(d.games % #DM.TIPS) + 1], 13, { TextColor3 = K.C.khaki })
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in DM.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.wins >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #DM.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#5a3a1a", "#1e120a"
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
				SP.claim("damasTrophy", { i = i })
			end)
			K.tag("btn:damas-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.wins / t.n, BLUE, 10)
		end
	end
end

function M.open()
	Panels.open("damas", "Damas do Quartel", M.panel)
end

return M
