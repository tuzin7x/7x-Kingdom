-- 7x Kingdom — painel da Memória do Quartel: tabuleiro de 16 cartas (2 × 8, cabe na tela deitada), carta
-- virando, par errado aparece por um instante e volta, par certo fica aberto com a curiosidade do objeto.
-- Quem embaralha e revela cada carta é o servidor (o cliente nunca sabe onde estão as outras).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?
M.PEEK = 1.1 -- segundos que o par errado fica à mostra

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function flip(st, i: number)
	if st.peek then
		st.peek = nil
	end
	st.pop = i
	local ok, res = SP.claim("memoFlip", { i = i })
	if not ok or type(res) ~= "table" then
		return
	end
	if res.match == false then
		sound("bad")
		local pk = { [res.i] = res.id, [res.j] = res.jd }
		st.peek = pk
		Panels.refresh()
		task.delay(M.PEEK, function()
			if st.peek == pk then
				st.peek = nil
				Panels.refresh()
			end
		end)
	elseif res.match == true then
		sound("good")
		st.fact = res.id
		if res.done then
			st.done = { stars = res.stars, miss = res.miss, rew = res.rew }
			sound("fanfare")
		end
		Panels.refresh()
	end
end

-- uma carta: virada para baixo (botão), aberta (primeira escolhida), par errado ou par achado
local function card(parent: Instance, st, i: number, face: string?, kind: string)
	local MO = G.Memo
	local b = K.new("TextButton", { LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1) }, parent)
	K.corner(b, 12)
	if not face then
		K.new("UIGradient", { Rotation = 135, Color = ColorSequence.new(Color3.fromHex("#2a4a86"), Color3.fromHex("#101e3a")) }, b)
		K.stroke(b, K.C.gold, 2, 0.1)
		-- verso: moldura dourada, estrela e monograma
		local inner = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -14, 1, -14), BackgroundTransparency = 1 }, b)
		K.corner(inner, 8)
		K.stroke(inner, Color3.fromHex("#e9c46a"), 1.2, 0.45)
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(50, 40), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 30, TextColor3 = Color3.fromHex("#e9c46a"), Text = "★" }, b)
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromOffset(50, 16), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 13, TextColor3 = Color3.fromHex("#c9b27a"), Text = "7x" }, b)
		K.tag("btn:memo-" .. i, b)
		b.Activated:Connect(function()
			K.tween(b, 0.1, { Size = UDim2.new(0, 0, 1, 0) })
			flip(st, i)
		end)
		return b
	end
	local c = MO.BY_ID[face]
	local c1, c2, line = "#f6ecd2", "#d8c49a", K.C.gold
	if kind == "match" then
		c1, c2, line = "#d8f0c0", "#9cc87a", Color3.fromHex("#5aa040")
	elseif kind == "miss" then
		c1, c2, line = "#f8d8d0", "#e0a090", Color3.fromHex("#d04a3a")
	elseif kind == "first" then
		line = Color3.fromHex("#ffd75a")
	end
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, b)
	K.stroke(b, line, kind == "match" and 2 or 3, 0)
	local ic = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(50, 44), BackgroundTransparency = 1, Text = c and c.ic or "?", TextSize = 34 }, b)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -8, 0, 28), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextWrapped = true, TextColor3 = Color3.fromHex("#2a2014"), Text = c and c.name or "" }, b)
	if kind == "match" then
		K.new("TextLabel", { Position = UDim2.new(1, -24, 0, 4), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Text = "✔", Font = K.BOLD, TextSize = 16, TextColor3 = Color3.fromHex("#2f7a2a") }, b)
	end
	if st.pop == i then
		st.pop = nil
		K.pop(b, 0.2, 0.25)
		K.pop(ic, 0.5, 0.35)
	end
	return b
end

local function board(c, s, st)
	local MO = G.Memo
	local d = G.memoState(s)
	local pairs_ = 0
	for _ in d.m do
		pairs_ += 1
	end
	pairs_ //= 2
	K.label(c, string.format("<b>Pares: %d/%d</b>  ·  Erros: <b>%d</b>  ·  agora vale %s", pairs_, MO.PAIRS, d.miss, string.rep("⭐", MO.stars(d.miss))), 17, { TextColor3 = K.C.paper })
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 8, -8, 0, 96), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	local first = d.first
	for i = 1, MO.PAIRS * 2 do
		local k = tostring(i)
		if d.m[k] then
			card(grid, st, i, d.m[k], "match")
		elseif st.peek and st.peek[i] then
			card(grid, st, i, st.peek[i], "miss")
		elseif first and first.i == i then
			card(grid, st, i, first.id, "first")
		else
			card(grid, st, i, nil, "back")
		end
	end
	if st.fact then
		local cd = MO.BY_ID[st.fact]
		if cd then
			local box = K.card(c, Color3.fromHex("#1c2e1a"))
			K.stroke(box, Color3.fromHex("#8fd45a"), 1.2, 0.3)
			K.label(box, string.format("<b>%s %s</b> — %s", cd.ic, cd.name, cd.fact), 14, { TextColor3 = Color3.fromHex("#e8ffd0") })
		end
	end
end

function M.panel(c, s, st)
	local MO = G.Memo
	local d = G.memoState(s)
	SP.banner(c, "🃏", "Memória do Quartel", string.format("🃏 <b>%d</b> grátis hoje · ⭐ <b>%d</b> estrelas · %d partidas", G.memoFree(s), d.stars, d.games), "#3a5aa8", "#16244a")
	if G.castle(s) < MO.HQ then
		K.label(c, "🔒 A Memória do Quartel libera no QG " .. MO.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	if d.play then
		st.done = nil
		board(c, s, st)
	else
		st.peek = nil
		if st.done then
			local box = K.card(c, Color3.fromHex("#3a2e0a"))
			K.stroke(box, Color3.fromHex("#ffd75a"), 2, 0.1)
			local h = K.label(box, string.format("<b>%s Memória completa!</b>  %d erro(s)", string.rep("⭐", st.done.stars), st.done.miss), 22, { TextColor3 = Color3.fromHex("#ffe9a8"), Font = K.HEAD })
			K.pop(h, 0.6, 0.4)
			K.label(box, K.rewardText(st.done.rew or {}), 15, { TextColor3 = K.C.paper })
		end
		K.label(c, "Vire duas cartas por vez e ache os 8 pares de objetos históricos. Cada par novo entra na sua coleção com uma curiosidade. Quanto menos erros, mais estrelas.", 14, { TextColor3 = K.C.khaki })
		-- tabela de estrelas e prêmios
		local row = K.frame(c, { Size = UDim2.new(1, 0, 0, 74), BackgroundTransparency = 1 })
		K.list(row, 10, true, Enum.HorizontalAlignment.Center)
		for k, txt in { string.format("até %d erros", MO.STARS[1]), string.format("até %d erros", MO.STARS[2]), "mais erros" } do
			local stars = 4 - k
			local cell = K.frame(row, { LayoutOrder = k, Size = UDim2.new(1 / 3, -8, 1, 0), BackgroundColor3 = Color3.fromHex("#16233c") })
			K.corner(cell, 10)
			K.stroke(cell, K.C.gold, 1.2, 0.4)
			local inner = K.frame(cell, { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 1, -12), BackgroundTransparency = 1 })
			K.list(inner, 2)
			K.label(inner, string.format("<b>%s</b>  %s", string.rep("⭐", stars), txt), 15, { TextColor3 = K.C.paper })
			K.label(inner, K.rewardText(G.memoReward(s, stars)), 13, { TextColor3 = K.C.gold })
		end
		local free = G.memoFree(s)
		local b
		if free > 0 then
			b = K.button(c, string.format("🃏 Nova partida (%d grátis)", free), "green", function()
				st.fact = nil
				Panels.act("memoNew")
			end, { Size = UDim2.new(0, 300, 0, 44) })
			K.glow(b)
		else
			b = K.button(c, string.format("💎 %d · Partida extra (%d/%d)", MO.EXTRA_GEMS, d.paid, MO.MAX_EXTRA), "gold", function()
				st.fact = nil
				Panels.act("memoNew", { paid = true })
			end, { Size = UDim2.new(0, 320, 0, 44) })
			if d.paid >= MO.MAX_EXTRA then
				K.disable(b, "Volte amanhã")
			end
		end
		K.tag("btn:memo-new", b)
		if d.best then
			K.label(c, string.format("🏅 Seu recorde: %d erro(s)", d.best), 14, { TextColor3 = K.C.khaki })
		end
	end
	-- coleção
	local seen = 0
	for _ in d.seen do
		seen += 1
	end
	K.label(c, string.format("<b>📒 Coleção: %d/%d</b>", seen, #MO.CARDS), 17, { TextColor3 = K.C.gold })
	local col = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 12, -6, 0, 70), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, col)
	for k, cd in MO.CARDS do
		local got = d.seen[cd.id] == true
		local f = K.new("Frame", { LayoutOrder = k, BackgroundColor3 = Color3.fromHex(got and "#f2e6c8" or "#1a2236") }, col)
		K.corner(f, 8)
		K.stroke(f, K.C.gold, 1, got and 0.2 or 0.6)
		K.new("TextLabel", { Size = UDim2.new(1, 0, 1, -16), BackgroundTransparency = 1, Text = got and cd.ic or "❔", TextSize = 30, TextTransparency = got and 0 or 0.4 }, f)
		K.new("TextLabel", { Position = UDim2.new(0, 2, 1, -18), Size = UDim2.new(1, -4, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 10, TextScaled = true, TextColor3 = got and Color3.fromHex("#2a2014") or K.C.dim, Text = got and cd.name or "???" }, f)
	end
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in MO.TROPHIES do
		local got = d.got[tostring(i)] == true
		local ready = not got and d.stars >= t.n
		local cardF = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #MO.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(cardF, 12)
		local c1, c2 = "#1f3550", "#0f1a2e"
		if ready then
			c1, c2 = "#e0a526", "#7a4a08"
		elseif got then
			c1, c2 = "#3f6a3a", "#1d3a1a"
		end
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, cardF)
		K.stroke(cardF, ready and Color3.fromHex("#ffe08a") or K.C.gold, ready and 3 or 1.5, 0.1)
		K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 6), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = t.ic, TextSize = 32 }, cardF)
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 8), Size = UDim2.new(1, -62, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = t.name }, cardF)
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 30), Size = UDim2.new(1, -62, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("%d estrelas", t.n) }, cardF)
		local inner = K.frame(cardF, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("memoTrophy", { i = i })
			end)
			K.tag("btn:memo-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.stars / t.n, Color3.fromHex("#ffd75a"), 10)
		end
	end
	-- curiosidades da coleção
	for _, cd in MO.CARDS do
		if d.seen[cd.id] then
			K.label(c, cd.ic .. " " .. cd.fact, 13, { TextColor3 = K.C.dim })
		end
	end
end

function M.open()
	Panels.open("memo", "Memória do Quartel", M.panel)
end

return M
