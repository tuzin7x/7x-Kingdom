-- 7x Kingdom — painel da Linha de Montagem: quadro 4×4 com os veículos, setas (e deslizar o dedo ou as setas do
-- teclado), pontos, a linha dos 12 veículos, as chances da peça nova, o resultado, as estrelas e os troféus.
-- Cada movimento vai para o servidor, que desliza o quadro e sorteia a peça nova.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?
local board: Instance? = nil
local busy = false

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function doMove(dir: string)
	if busy or not board or not board:IsDescendantOf(game) then
		return
	end
	busy = true
	local ok, res = SP.claim("mergeMove", { dir = dir })
	busy = false
	if not ok or type(res) ~= "table" then
		return
	end
	if res.done then
		sound("fanfare")
	elseif res.fresh then
		local lv = G.Merge.LINE[res.fresh]
		SP.reveal(M.rootFn and M.rootFn(), "🔧 Veículo novo na linha!", lv.ic, lv.name, lv.col)
		sound("good")
	elseif res.pts and res.pts > 0 then
		sound("build")
	end
end

-- deslizar o dedo e setas do teclado (liga uma vez; só age com o quadro aberto)
local hooked = false
local function hook()
	if hooked then
		return
	end
	hooked = true
	pcall(function()
		UserInputService.TouchSwipe:Connect(function(dirEnum: Enum.SwipeDirection, _n: number, _gp: boolean)
			local map = { [Enum.SwipeDirection.Up] = "up", [Enum.SwipeDirection.Down] = "down", [Enum.SwipeDirection.Left] = "left", [Enum.SwipeDirection.Right] = "right" }
			local d = map[dirEnum]
			if d then
				doMove(d)
			end
		end)
		UserInputService.InputBegan:Connect(function(io: InputObject, gp: boolean)
			if gp then
				return
			end
			local map = { [Enum.KeyCode.Up] = "up", [Enum.KeyCode.Down] = "down", [Enum.KeyCode.Left] = "left", [Enum.KeyCode.Right] = "right", [Enum.KeyCode.W] = "up", [Enum.KeyCode.S] = "down", [Enum.KeyCode.A] = "left", [Enum.KeyCode.D] = "right" }
			local d = map[io.KeyCode]
			if d then
				doMove(d)
			end
		end)
	end)
end

local function tile(parent: Instance, v: number, isNew: boolean, order: number)
	local MG = G.Merge
	local cell = K.new("Frame", { LayoutOrder = order, BackgroundColor3 = Color3.fromHex(v > 0 and MG.LINE[v].col or "#2a2f3a") }, parent)
	K.corner(cell, 12)
	if v <= 0 then
		K.stroke(cell, Color3.fromHex("#4a5060"), 1, 0.4)
		return
	end
	local lv = MG.LINE[v]
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("#b8b0a0")) }, cell)
	K.stroke(cell, v >= 9 and Color3.fromHex("#fff3c4") or Color3.fromHex("#3a2a1a"), v >= 9 and 3 or 1.5, 0.1)
	K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 6), Size = UDim2.new(1, 0, 0.6, -6), BackgroundTransparency = 1, Text = lv.ic, TextSize = 30 }, cell)
	K.new("TextLabel", { Position = UDim2.new(0, 2, 0.64, 0), Size = UDim2.new(1, -4, 0.3, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 9, TextColor3 = Color3.fromHex("#2a1a0a"), Text = lv.name }, cell)
	K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 1), Size = UDim2.fromOffset(20, 14), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 10, TextColor3 = Color3.fromHex("#3a2a1a"), Text = tostring(v) }, cell)
	if isNew then
		K.pop(cell, 0.6, 0.25)
	end
end

local function arrow(parent: Instance, txt: string, dir: string, order: number)
	local b = K.button(parent, txt, "blue", function()
		doMove(dir)
	end, { LayoutOrder = order, TextSize = 26 })
	K.tag("btn:merge-" .. dir, b)
	return b
end

function M.panel(c, s, st)
	hook()
	local MG = G.Merge
	local d = G.mergeState(s)
	local topLv = d.top > 0 and MG.LINE[d.top]
	if G.castle(s) < MG.HQ then
		board = nil
		SP.banner(c, "🔧", "Linha de Montagem", "", "#b8782a", "#4a2a0a")
		K.label(c, "🔒 A Linha de Montagem libera no QG " .. MG.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local best = d.play and MG.best(d.grid) or 0
	-- a linha dos veículos
	local function strip()
		local row = K.frame(c, { Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1 })
		K.list(row, 4, true, Enum.HorizontalAlignment.Center)
		for k, lv in MG.LINE do
			local seen = d.seen[tostring(k)] == true or k <= 2
			local cell = K.frame(row, { LayoutOrder = k, Size = UDim2.new(1 / #MG.LINE, -4, 1, 0), BackgroundColor3 = Color3.fromHex(k == best and "#4a3a10" or "#1e2433") })
			K.corner(cell, 8)
			K.stroke(cell, k == best and Color3.fromHex("#ffd75a") or K.C.gold, k == best and 2 or 1, k == best and 0 or 0.6)
			K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 2), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Text = seen and lv.ic or "❓", TextSize = 22, TextTransparency = seen and 0 or 0.5 }, cell)
			K.new("TextLabel", { Position = UDim2.new(0, 1, 0, 31), Size = UDim2.new(1, -2, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 9, TextColor3 = K.C.paper, Text = seen and lv.name or "?" }, cell)
		end
	end
	if d.play then
		local S = 272
		local row = K.frame(c, { Size = UDim2.new(1, 0, 0, S), BackgroundTransparency = 1 })
		-- quadro 4×4
		local bd = K.frame(row, { Size = UDim2.fromOffset(S, S), BackgroundColor3 = Color3.fromHex("#141a26") })
		K.corner(bd, 14)
		K.stroke(bd, K.C.gold, 2, 0.1)
		K.pad(bd, 6, 6)
		local cs = math.floor((S - 12 - (MG.N - 1) * 6) / MG.N)
		K.new("UIGridLayout", { CellSize = UDim2.fromOffset(cs, cs), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, bd)
		for i = 1, MG.N * MG.N do
			tile(bd, d.grid[i] or 0, i == d.new, i)
		end
		board = bd
		-- coluna da direita: pontos, setas, chances e entregar
		local side = K.frame(row, { Position = UDim2.new(0, S + 14, 0, 0), Size = UDim2.new(1, -S - 14, 1, 0), BackgroundTransparency = 1 })
		K.list(side, 6)
		K.label(side, string.format("<b>🏁 %s pontos</b> · %d movimento(s)", U.fmt(d.score), d.moves), 18, { TextColor3 = K.C.gold })
		local bl = MG.LINE[best]
		local stars = MG.stars(best)
		K.label(side, string.format("Melhor agora: %s %s · %s", bl.ic, bl.name, stars > 0 and string.rep("⭐", stars) or "sem estrela ainda"), 14, { TextColor3 = K.C.paper })
		local pad = K.frame(side, { Size = UDim2.new(0, 210, 0, 104), BackgroundTransparency = 1 })
		K.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 0.5, -6), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, pad)
		K.new("Frame", { LayoutOrder = 1, BackgroundTransparency = 1 }, pad)
		arrow(pad, "⬆", "up", 2)
		K.new("Frame", { LayoutOrder = 3, BackgroundTransparency = 1 }, pad)
		arrow(pad, "⬅", "left", 4)
		arrow(pad, "⬇", "down", 5)
		arrow(pad, "➡", "right", 6)
		K.label(side, "Dica: deslize o dedo no quadro ou use as setas do teclado.", 11, { TextColor3 = K.C.dim })
		K.label(side, string.format("<b>🎲 Peça nova:</b> %s %s %s · %s %s %s (sorteio no servidor)", MG.LINE[1].ic, MG.LINE[1].name, SP.pct(1 - MG.SPAWN2), MG.LINE[2].ic, MG.LINE[2].name, SP.pct(MG.SPAWN2)), 12, { TextColor3 = Color3.fromHex("#ffe9a8") })
		local sb = K.button(side, "🏁 Entregar e pegar o prêmio · " .. K.rewardText(G.mergeReward(s, best)), "ghost", function()
			local ok = SP.claim("mergeStop")
			if ok then
				sound("fanfare")
			end
		end, { Size = UDim2.new(1, 0, 0, 34), TextSize = 12 })
		K.tag("btn:merge-stop", sb)
		strip()
		K.label(c, string.format("🏁 Recorde: <b>%s</b> pontos · Melhor veículo: %s", U.fmt(d.hi), topLv and (topLv.ic .. " " .. topLv.name) or "—"), 13, { TextColor3 = K.C.khaki })
		return
	end
	SP.banner(c, "🔧", "Linha de Montagem", string.format("🏁 Recorde: <b>%s</b> pontos · Melhor veículo: %s", U.fmt(d.hi), topLv and (topLv.ic .. " " .. topLv.name) or "—"), "#b8782a", "#4a2a0a")
	strip()
	board = nil
	-- resultado da última partida
	if d.last then
		local lv = MG.LINE[d.last.best]
		local box = K.card(c, Color3.fromHex("#2a2010"))
		K.stroke(box, Color3.fromHex("#ffd75a"), 1.5, 0.2)
		K.label(box, string.format("<b>%s Última partida: %s %s</b> · %s pontos", d.last.stars > 0 and string.rep("⭐", d.last.stars) or "", lv.ic, lv.name, U.fmt(d.last.score)), 18, { TextColor3 = Color3.fromHex("#ffe9a8") })
		K.label(box, "Prêmio: " .. K.rewardText(d.last.rew or {}), 14, { TextColor3 = K.C.paper })
	end
	K.label(c, "Deslize as peças para um lado: dois veículos iguais que se encontram viram o próximo da linha. A cada movimento chega uma peça nova. Quando o quadro enche e não dá mais para mexer, a partida acaba e o prêmio vem pelo melhor veículo montado.", 14, { TextColor3 = K.C.khaki })
	-- estrelas
	local tbl = K.frame(c, { Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1 })
	K.list(tbl, 8, true, Enum.HorizontalAlignment.Center)
	for k, lvl in MG.STARS do
		local cell = K.frame(tbl, { LayoutOrder = k, Size = UDim2.new(1 / #MG.STARS, -8, 1, 0), BackgroundColor3 = Color3.fromHex("#1e1830") })
		K.corner(cell, 10)
		K.stroke(cell, K.C.gold, 1.2, 0.4)
		local inner = K.frame(cell, { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 1, -12), BackgroundTransparency = 1 })
		K.list(inner, 2)
		local lv = MG.LINE[lvl]
		K.label(inner, string.format("%s %s %s", string.rep("⭐", k), lv.ic, lv.name), 15, { TextColor3 = K.C.gold })
		K.label(inner, K.rewardText(G.mergeReward(s, lvl)), 13, { TextColor3 = K.C.paper })
	end
	if G.mergeFree(s) > 0 then
		local nb = K.button(c, string.format("🔧 Nova partida (%d grátis)", G.mergeFree(s)), "gold", function()
			Panels.act("mergeNew")
		end, { Size = UDim2.new(0, 300, 0, 44) })
		K.tag("btn:merge-new", nb)
		K.glow(nb)
	elseif d.paid < MG.MAX_EXTRA then
		local nb = K.button(c, string.format("💎 %d · Partida extra (%d/%d)", MG.EXTRA_GEMS, d.paid, MG.MAX_EXTRA), "gem", function()
			Panels.act("mergeNew", { paid = true })
		end, { Size = UDim2.new(0, 320, 0, 44) })
		K.tag("btn:merge-new", nb)
	else
		K.label(c, "Volte amanhã para novas partidas.", 15, { TextColor3 = K.C.khaki })
	end
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in MG.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.top >= t.n
		local card = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #MG.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(card, 12)
		local c1, c2 = "#1f3550", "#0f1a2e"
		if ready then
			c1, c2 = "#e0a526", "#7a4a08"
		elseif got then
			c1, c2 = "#3f6a3a", "#1d3a1a"
		end
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, card)
		K.stroke(card, ready and Color3.fromHex("#ffe08a") or K.C.gold, ready and 3 or 1.5, 0.1)
		K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 6), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = t.ic, TextSize = 32 }, card)
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 8), Size = UDim2.new(1, -62, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextScaled = true, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = t.name }, card)
		local lv = MG.LINE[t.n]
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 30), Size = UDim2.new(1, -62, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
			Text = string.format("Monte: %s %s", lv.ic, lv.name) }, card)
		local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("mergeTrophy", { i = i })
			end)
			K.tag("btn:merge-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.top / t.n, Color3.fromHex("#ffd75a"), 10)
		end
	end
	local _ = st
end

function M.open()
	Panels.open("merge", "Linha de Montagem", M.panel)
end

return M
