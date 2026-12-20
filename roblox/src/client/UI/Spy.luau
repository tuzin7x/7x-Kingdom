-- 7x Kingdom — painel da Caça ao Espião: 9 suspeitos desenhados (chapéu, casaco, óculos, bigode e o que levam
-- na mão), a lista de pistas à esquerda, botão de pedir pista e acusar. Tocar no retrato marca um X (só para você
-- se organizar, fica no cliente). Quem é o espião só o servidor sabe.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local COATS = { "#c0392b", "#2e5b9e", "#3f7a3a", "#7a5430" }
local SKINS = { "#f1c9a0", "#e0b48a", "#c8946a", "#a8744e", "#f6d8b8" }
local ITEMS = { "💼", "📰", "☂️", "" }

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function fr(parent: Instance, props: { [string]: any }): Frame
	props.BorderSizePixel = 0
	return K.new("Frame", props, parent)
end

-- desenha um suspeito dentro de "box" (retrato quadrado, de baixo para cima)
function M.figure(box: Instance, p, idx: number)
	local skin = Color3.fromHex(SKINS[(idx - 1) % #SKINS + 1])
	local coat = Color3.fromHex(COATS[p.coat] or "#777777")
	-- corpo (casaco) com gola e botões
	local body = fr(box, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.62, 0.36), BackgroundColor3 = coat })
	K.corner(body, 14)
	fr(body, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.3, 0.32), BackgroundColor3 = Color3.fromHex("#f2ead6") })
	for k = 0, 1 do
		local b = fr(body, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.45 + k * 0.25), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = Color3.fromHex("#e9b949") })
		K.corner(b, 3)
	end
	-- cabeça
	local head = fr(box, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.42, 0.36), BackgroundColor3 = skin })
	K.corner(head, 100)
	-- cabelo ou chapéu
	local dark = Color3.fromHex("#22262c")
	if p.hat == 1 then -- quepe
		fr(head, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.95, 0.32), BackgroundColor3 = Color3.fromHex("#3a4a2e") })
		fr(head, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.26), Size = UDim2.fromScale(1.1, 0.1), BackgroundColor3 = dark })
		local badge = fr(head, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.12), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = Color3.fromHex("#e9b949") })
		K.corner(badge, 4)
	elseif p.hat == 2 then -- cartola
		fr(head, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.22), Size = UDim2.fromScale(0.7, 0.62), BackgroundColor3 = dark })
		fr(head, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.72, 0.1), BackgroundColor3 = Color3.fromHex("#8a2a2a") })
		fr(head, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.16), Size = UDim2.fromScale(1.15, 0.09), BackgroundColor3 = dark })
	elseif p.hat == 3 then -- boina
		local b = fr(head, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.44, 0.32), Size = UDim2.fromScale(1.05, 0.36), BackgroundColor3 = Color3.fromHex("#7a1f2e"), Rotation = -8 })
		K.corner(b, 100)
		fr(b, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromOffset(4, 6), BackgroundColor3 = Color3.fromHex("#7a1f2e") })
	else -- cabeça descoberta: cabelo
		local h = fr(head, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, -0.04), Size = UDim2.fromScale(0.92, 0.34), BackgroundColor3 = Color3.fromHex(idx % 2 == 0 and "#5a3a1a" or "#c89a4a") })
		K.corner(h, 100)
	end
	-- olhos (ou óculos)
	for _, x in { 0.32, 0.68 } do
		local e = fr(head, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.5), Size = UDim2.fromOffset(5, 6), BackgroundColor3 = dark })
		K.corner(e, 3)
		if p.glass == 1 then
			local g = fr(head, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.5), Size = UDim2.fromScale(0.3, 0.28), BackgroundTransparency = 1 })
			K.corner(g, 100)
			K.stroke(g, dark, 2, 0)
		end
	end
	if p.glass == 1 then
		fr(head, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.1, 0.04), BackgroundColor3 = dark })
	end
	-- bigode (ou sorriso)
	if p.stache == 1 then
		local st = fr(head, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromScale(0.46, 0.11), BackgroundColor3 = Color3.fromHex("#3a2414") })
		K.corner(st, 6)
	else
		local mo = fr(head, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.76), Size = UDim2.fromScale(0.24, 0.05), BackgroundColor3 = Color3.fromHex("#8a3a2a") })
		K.corner(mo, 3)
	end
	-- o que leva na mão
	local it = ITEMS[p.item] or ""
	if it ~= "" then
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.84, 1), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, Text = it, TextSize = 24 }, box)
	end
end

local function clueLine(parent: Instance, c, order: number)
	local SY = G.Spy
	local row = K.card(parent, Color3.fromHex("#1f3a4a"))
	row.LayoutOrder = order
	K.label(row, "🔎 " .. SY.clueText(c), 13, { TextColor3 = K.C.paper })
	K.pop(row, 0.8, 0.25)
end

local function suspect(parent: Instance, s, st, i: number, p)
	local d = G.spyState(s)
	local wrong = d.wrong[tostring(i)] == true
	local marked = st.marks and st.marks[i]
	local card = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = Color3.new(1, 1, 1) }, parent)
	K.corner(card, 10)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(wrong and "#6a5a5a" or "#e8dcc0"), Color3.fromHex(wrong and "#4a3a3a" or "#c8b48a")) }, card)
	K.stroke(card, K.C.gold, 1.5, 0.2)
	-- retrato (toque marca um X)
	local pic = K.new("TextButton", { Position = UDim2.new(0, 6, 0, 6), Size = UDim2.new(1, -12, 1, -50), BackgroundColor3 = Color3.fromHex("#9ab8c8"), Text = "", AutoButtonColor = false, ClipsDescendants = true }, card)
	K.corner(pic, 8)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#b8d4e0"), Color3.fromHex("#7a9aac")) }, pic)
	-- desenho quadrado no meio do retrato
	local fig = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, pic)
	K.new("UIAspectRatioConstraint", { AspectRatio = 1 }, fig)
	M.figure(fig, p, i)
	pic.Activated:Connect(function()
		st.marks = st.marks or {}
		st.marks[i] = not st.marks[i] or nil
		sound("tab")
		Panels.refresh()
	end)
	K.tag("btn:spy-mark-" .. i, pic)
	if marked or wrong then
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = wrong and 0.35 or 0.55, BackgroundColor3 = Color3.fromHex("#1a1010"), Text = "✖", Font = K.BOLD, TextSize = 56, TextColor3 = Color3.fromHex(wrong and "#ff6a5a" or "#ffd0c8"), ZIndex = 5 }, pic)
	end
	-- nome numa faixa em cima do retrato
	local tagF = K.new("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = Color3.fromHex("#141a2a"), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 4 }, pic)
	K.new("TextLabel", { Position = UDim2.new(0, 6, 0, 0), Size = UDim2.new(1, -12, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.C.paper, Text = p.name, ZIndex = 4 }, tagF)
	K.new("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 9 }, tagF:FindFirstChildOfClass("TextLabel") :: Instance)
	if wrong then
		K.new("TextLabel", { Position = UDim2.new(0, 6, 1, -40), Size = UDim2.new(1, -12, 0, 34), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = Color3.fromHex("#ffd0c8"), Text = "Inocente" }, card)
	elseif d.play then
		local b = K.button(card, "🔎 Acusar", "red", function()
			local ok, res = SP.claim("spyAccuse", { i = i })
			if ok and type(res) == "table" then
				if res.done then
					sound(res.won and "fanfare" or "bad")
					st.marks = nil
					if res.won then
						SP.reveal(M.rootFn and M.rootFn(), string.format("🕵️ Espião descoberto! %s", string.rep("⭐", res.stars)), "🕵️", d.people[res.spy] and d.people[res.spy].name or "", "#ffd75a")
					end
				else
					sound("bad")
				end
			end
		end, { Position = UDim2.new(0, 6, 1, -40), Size = UDim2.new(1, -12, 0, 34), TextSize = 14 })
		K.tag("btn:spy-accuse-" .. i, b)
	end
end

function M.panel(c, s, st)
	local SY = G.Spy
	local d = G.spyState(s)
	-- durante o caso, o tabuleiro inteiro tem que caber na tela: sem a faixa grande
	if d.play then
		K.label(c, "<b>🕵️ Quem é o espião?</b>  Leia as pistas e compare os 9 suspeitos.", 17, { TextColor3 = K.C.gold })
	else
		SP.banner(c, "🕵️", "Caça ao Espião", string.format("🕵️ <b>%d</b> caso(s) grátis hoje · ⭐ <b>%d</b> estrelas · %d espiões pegos", G.spyFree(s), d.stars, d.caught), "#4a3a6a", "#1c1430")
	end
	if G.castle(s) < SY.HQ then
		K.label(c, "🔒 A Caça ao Espião libera no QG " .. SY.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	if d.play then
		local row = K.frame(c, { Size = UDim2.new(1, 0, 0, 286), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
		-- coluna das pistas
		local left = K.frame(row, { Size = UDim2.new(0.28, -6, 0, 286), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromHex("#141a2a") })
		K.corner(left, 12)
		K.stroke(left, K.C.gold, 1.2, 0.3)
		K.pad(left, 10, 10)
		K.list(left, 6)
		K.label(left, "<b>📋 Pistas</b>", 18, { TextColor3 = K.C.gold, LayoutOrder = 0 })
		for k, cl in d.clues do
			clueLine(left, cl, k)
		end
		K.label(left, "Toque num retrato para marcar ✖", 12, { TextColor3 = K.C.dim, LayoutOrder = 52 })
		local more = G.spyMore(s)
		local wrong = SY.CHANCES - d.left
		K.label(left, string.format("❤️ Chances: <b>%d/%d</b> · agora vale %s", d.left, SY.CHANCES, string.rep("⭐", SY.stars(#d.clues, wrong))), 14, { TextColor3 = K.C.paper, LayoutOrder = 50 })
		local cb = K.button(left, if more > 0 then string.format("🔍 Mais uma pista (%d)", more) else "Sem mais pistas", "blue", function()
			Panels.act("spyClue")
		end, { Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 51, TextSize = 14 })
		K.tag("btn:spy-clue", cb)
		if more <= 0 then
			K.disable(cb, "Sem mais pistas")
		end
		-- suspeitos 5 × 2
		local grid = K.frame(row, { Position = UDim2.new(0.28, 6, 0, 0), Size = UDim2.new(0.72, -6, 0, 286), BackgroundTransparency = 1 })
		K.new("UIGridLayout", { CellSize = UDim2.new(1 / 5, -6, 1 / 2, -6), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		for i, p in d.people do
			suspect(grid, s, st, i, p)
		end
	else
		local last = d.last
		if last then
			local box = K.card(c, Color3.fromHex(last.won and "#2a2a0a" or "#2a1414"))
			K.stroke(box, Color3.fromHex(last.won and "#ffd75a" or "#d04a3a"), 2, 0.1)
			local who = d.people[last.spy]
			local inner = K.frame(box, { Size = UDim2.new(1, 0, 0, 120), BackgroundTransparency = 1 })
			if who then
				local pic = K.frame(inner, { Size = UDim2.fromOffset(110, 120), BackgroundColor3 = Color3.fromHex("#9ab8c8"), ClipsDescendants = true })
				K.corner(pic, 8)
				M.figure(pic, who, last.spy)
			end
			local txt = K.frame(inner, { Position = UDim2.new(0, 122, 0, 0), Size = UDim2.new(1, -122, 1, 0), BackgroundTransparency = 1 })
			K.list(txt, 4)
			if last.won then
				K.label(txt, string.format("<b>%s Você achou o espião: %s!</b>", string.rep("⭐", last.stars), who and who.name or "?"), 20, { TextColor3 = Color3.fromHex("#ffe9a8") })
			else
				K.label(txt, string.format("<b>O espião fugiu! Era %s.</b>", who and who.name or "?"), 20, { TextColor3 = Color3.fromHex("#ffb0a0") })
			end
			K.label(txt, K.rewardText(last.rew or {}), 15, { TextColor3 = K.C.paper })
			K.label(txt, "📜 " .. (last.fact or ""), 13, { TextColor3 = K.C.khaki })
		end
		K.label(c, "Na estação de Berlim, 9 suspeitos esperam o trem e um deles é o espião. Cada pista é verdade sobre o espião: compare chapéu, casaco, óculos, bigode e o que cada um leva na mão. Você começa com 1 pista; pedir mais deixa mais fácil, mas vale menos estrelas. Acusou errado? Perde uma chance (são 3).", 14, { TextColor3 = K.C.khaki })
		local tbl = K.frame(c, { Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1 })
		K.list(tbl, 10, true, Enum.HorizontalAlignment.Center)
		for k, txt in { "até 2 pistas e nenhum erro", "até 3 pistas e 1 erro", "pegou o espião" } do
			local stars = 4 - k
			local cell = K.frame(tbl, { LayoutOrder = k, Size = UDim2.new(1 / 3, -8, 1, 0), BackgroundColor3 = Color3.fromHex("#1e1830") })
			K.corner(cell, 10)
			K.stroke(cell, K.C.gold, 1.2, 0.4)
			local inner = K.frame(cell, { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 1, -12), BackgroundTransparency = 1 })
			K.list(inner, 2)
			K.label(inner, string.format("<b>%s</b>  %s", string.rep("⭐", stars), txt), 14, { TextColor3 = K.C.paper })
			K.label(inner, K.rewardText(G.spyReward(s, stars)), 13, { TextColor3 = K.C.gold })
		end
		local free = G.spyFree(s)
		local b
		if free > 0 then
			b = K.button(c, string.format("🕵️ Novo caso (%d grátis)", free), "green", function()
				st.marks = nil
				Panels.act("spyNew")
			end, { Size = UDim2.new(0, 300, 0, 44) })
			K.glow(b)
		else
			b = K.button(c, string.format("💎 %d · Caso extra (%d/%d)", SY.EXTRA_GEMS, d.paid, SY.MAX_EXTRA), "gold", function()
				st.marks = nil
				Panels.act("spyNew", { paid = true })
			end, { Size = UDim2.new(0, 320, 0, 44) })
			if d.paid >= SY.MAX_EXTRA then
				K.disable(b, "Volte amanhã")
			end
		end
		K.tag("btn:spy-new", b)
	end
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in SY.TROPHIES do
		local got = d.got[tostring(i)] == true
		local ready = not got and d.stars >= t.n
		local cardF = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #SY.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(cardF, 12)
		local c1, c2 = "#2a1f50", "#140f2e"
		if ready then
			c1, c2 = "#e0a526", "#7a4a08"
		elseif got then
			c1, c2 = "#3f6a3a", "#1d3a1a"
		end
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, cardF)
		K.stroke(cardF, ready and Color3.fromHex("#ffe08a") or K.C.gold, ready and 3 or 1.5, 0.1)
		K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 6), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = t.ic, TextSize = 32 }, cardF)
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 8), Size = UDim2.new(1, -62, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, Text = t.name }, cardF)
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 30), Size = UDim2.new(1, -62, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("%d estrelas", t.n) }, cardF)
		local inner = K.frame(cardF, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("spyTrophy", { i = i })
			end)
			K.tag("btn:spy-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.stars / t.n, Color3.fromHex("#ffd75a"), 10)
		end
	end
end

function M.open()
	Panels.open("spy", "Caça ao Espião", M.panel)
end

return M
