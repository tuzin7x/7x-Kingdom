-- 7x Kingdom — painel da Ponte Aérea de Berlim: o pedido do dia da cidade, o hangar (aviões parados, voando e
-- pousando), o baú do pedido completo, as cartas das crianças e os troféus. Mandar, pousar e abrir o baú vão para
-- o servidor; a neblina e as cartas são sorteadas lá.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local U = require(Shared:WaitForChild("Util"))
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

-- carta nova: tela com raios
local function letterReveal(id: any)
	local l = type(id) == "string" and G.Lift.LETTER_BY_ID[id]
	if not l then
		return
	end
	SP.reveal(M.rootFn and M.rootFn(), "💌 Carta de " .. l.from, l.ic, l.text, "#ffd0e0")
	sound("fanfare")
end

local function land(i: number, boost: boolean)
	local ok, res = SP.claim("liftLand", { slot = i, boost = boost or nil })
	if ok and type(res) == "table" and res.letter then
		letterReveal(res.letter)
	end
end

-- quadro do pedido da cidade: uma coluna por carga
local function orderBoard(c, s)
	local LI = G.Lift
	local d = G.liftState(s)
	local box = K.card(c, Color3.fromHex("#1c2433"))
	K.stroke(box, K.C.gold, 1.5, 0.2)
	K.label(box, "<b>📋 Pedido de hoje da cidade</b>", 18, { TextColor3 = K.C.gold })
	local row = K.frame(box, { Size = UDim2.new(1, 0, 0, 100), BackgroundTransparency = 1 })
	K.list(row, 8, true, Enum.HorizontalAlignment.Center)
	for k, cg in LI.CARGO do
		local need = d.need[cg.id] or 0
		local got = math.min(need, d.got[cg.id] or 0)
		local fly = G.liftFlying(d, cg.id)
		local full = got >= need
		local cell = K.frame(row, { LayoutOrder = k, Size = UDim2.new(1 / #LI.CARGO, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(cell, 12)
		local c1, c2 = "#2a3a5a", "#141c2e"
		if full then
			c1, c2 = "#3f7a3a", "#1d3a1a"
		end
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, cell)
		K.stroke(cell, full and Color3.fromHex("#b8f0a0") or K.C.gold, 1.4, 0.25)
		local ic = K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 6), Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, Text = cg.ic, TextSize = 36 }, cell)
		if full then
			K.pop(ic, 0.6, 0.3)
		end
		K.new("TextLabel", { Position = UDim2.new(0, 58, 0, 8), Size = UDim2.new(1, -64, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 20, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = cg.name }, cell)
		K.new("TextLabel", { Position = UDim2.new(0, 58, 0, 30), Size = UDim2.new(1, -64, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = full and Color3.fromHex("#e8ffb0") or Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
			Text = full and string.format("✔ %d/%d", got, need) or string.format("%d/%d", got, need) }, cell)
		local inner = K.frame(cell, { Position = UDim2.new(0, 10, 0, 58), Size = UDim2.new(1, -20, 1, -62), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.bar(inner, need > 0 and got / need or 1, full and Color3.fromHex("#8fd45a") or Color3.fromHex("#ffd75a"), 10)
		K.label(inner, fly > 0 and string.format("✈️ %d a caminho", fly) or K.rewardText(G.liftReward(s, cg.id)), 12, { TextColor3 = K.C.khaki })
	end
	-- chances sempre à mostra
	K.label(box, string.format("<b>🎲 Neblina no pouso: %s</b> (o avião volta sem entregar) · <b>💌 Carta ao entregar doces: %s</b> · sorteios no servidor", SP.pct(LI.FOG), SP.pct(LI.LETTER)), 13, { TextColor3 = Color3.fromHex("#ffe9a8") })
	if d.done then
		K.label(box, "✔ Pedido de hoje entregue. A cidade agradece! Volte amanhã para um pedido novo.", 15, { TextColor3 = Color3.fromHex("#b8f0a0") })
	elseif G.liftComplete(s) then
		local b = K.button(box, "🎁 Abrir o baú do pedido · " .. K.rewardText(G.liftDayReward(s)) .. " + 💌", "green", function()
			local ok, res = SP.claim("liftClaim")
			if ok and type(res) == "table" and res.letter then
				letterReveal(res.letter)
			end
		end, { Size = UDim2.new(1, 0, 0, 44) })
		K.tag("btn:lift-claim", b)
		K.glow(b)
	else
		K.label(box, "Pedido completo dá o baú: " .. K.rewardText(G.liftDayReward(s)) .. " e uma carta nova 💌", 13, { TextColor3 = K.C.khaki })
	end
end

-- cartão de um avião do hangar
local function planeCard(parent: Instance, s, i: number)
	local LI = G.Lift
	local d = G.liftState(s)
	local hq = G.castle(s)
	local open = hq >= LI.PLANES[i]
	local p = d.planes[tostring(i)]
	local now = G.now()
	local landed = p and now >= p.t1
	local card = K.frame(parent, { LayoutOrder = i, BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(card, 12)
	local c1, c2 = "#3a5a8a", "#1a2a48"
	if not open then
		c1, c2 = "#4a4f58", "#22262c"
	elseif landed then
		c1, c2 = "#7a9a3a", "#3a5a1a"
	elseif p then
		c1, c2 = "#4a7ab8", "#1e3a68"
	end
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, card)
	K.stroke(card, landed and Color3.fromHex("#ffe08a") or K.C.gold, landed and 2.5 or 1.5, 0.15)
	K.new("TextLabel", { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left, Text = "Avião " .. i }, card)
	local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 26), Size = UDim2.new(1, -20, 1, -32), BackgroundTransparency = 1 })
	K.list(inner, 5)
	if not open then
		K.label(inner, "🔒 Chega no QG " .. LI.PLANES[i], 15, { TextColor3 = K.C.khaki })
		return
	end
	if not p then
		K.label(inner, "🛩️ Escolha a carga:", 13, { TextColor3 = K.C.paper })
		local grid = K.frame(inner, { Size = UDim2.new(1, 0, 0, 76), BackgroundTransparency = 1 })
		K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 34), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		for k, cg in LI.CARGO do
			local left = G.liftLeft(s, cg.id)
			local can = left > 0 and not d.done
			local b = K.button(grid, cg.ic .. " " .. cg.name, can and "gold" or "ghost", function()
				Panels.act("liftSend", { slot = i, cargo = cg.id })
			end, { LayoutOrder = k, TextSize = 13 })
			K.tag("btn:lift-send-" .. i .. "-" .. cg.id, b)
			if not can then
				K.disable(b, cg.ic .. " ✔")
			end
		end
		return
	end
	local cg = LI.BY_ID[p.c]
	local row = K.frame(inner, { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1 })
	local icon = K.new("TextLabel", { Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = landed and "🛬" or "✈️", TextSize = 32 }, row)
	if landed then
		K.pop(icon, 0.7, 0.4)
	end
	K.new("TextLabel", { Position = UDim2.new(0, 50, 0, 2), Size = UDim2.new(1, -50, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left,
		Text = landed and "Chegou à cidade!" or "Voando", TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.4 }, row)
	K.new("TextLabel", { Position = UDim2.new(0, 50, 0, 24), Size = UDim2.new(1, -50, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
		Text = "Carga: " .. cg.ic .. " " .. cg.name }, row)
	if landed then
		local b = K.button(inner, "🛬 Entregar", "green", function()
			land(i, false)
		end, { Size = UDim2.new(1, 0, 0, 38) })
		K.tag("btn:lift-land-" .. i, b)
		K.glow(b)
	else
		local left = math.max(0, p.t1 - now)
		K.bar(inner, math.clamp(1 - left / LI.FLY, 0, 1), Color3.fromHex("#9ad0ff"), 10)
		K.label(inner, "⏱ Pousa em " .. U.fmtTime(left), 13, { TextColor3 = K.C.paper })
		local b = K.button(inner, string.format("⚡ Pousar já (%d 💎)", LI.BOOST_GEMS), "gem", function()
			land(i, true)
		end, { Size = UDim2.new(1, 0, 0, 32), TextSize = 13 })
		K.tag("btn:lift-boost-" .. i, b)
	end
end

function M.panel(c, s, st)
	local LI = G.Lift
	local d = G.liftState(s)
	local nLetters = 0
	for _ in d.letters do
		nLetters += 1
	end
	SP.banner(c, "✈️", "Voos para Berlim", string.format("🛬 <b>%d</b> pousando · 📦 %d entregas · 💌 %d/%d cartas", G.liftLanded(s), d.total, nLetters, #LI.LETTERS), "#3a6ab8", "#16285a")
	if G.castle(s) < LI.HQ then
		K.label(c, "🔒 Os Voos para Berlim liberam no QG " .. LI.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	K.label(c, "Em 1948 e 1949, Berlim Ocidental ficou cercada por terra e recebeu tudo pelo ar: carvão, farinha, leite e até doces para as crianças. Mande seus aviões com o que a cidade pediu hoje; cada voo leva " .. U.fmtTime(LI.FLY) .. ".", 14, { TextColor3 = K.C.khaki })
	orderBoard(c, s)
	K.label(c, "<b>🛩️ Hangar</b>", 18, { TextColor3 = K.C.gold })
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / #LI.PLANES, -8, 0, 168), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i = 1, #LI.PLANES do
		planeCard(grid, s, i)
	end
	-- cartas das crianças
	K.label(c, string.format("<b>💌 Cartas das crianças</b> · %d/%d", nLetters, #LI.LETTERS), 18, { TextColor3 = K.C.gold })
	local lg = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 6, -8, 0, 64), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, lg)
	for k, l in LI.LETTERS do
		local have = d.letters[l.id] == true
		local cell = K.new("TextButton", { LayoutOrder = k, BackgroundColor3 = Color3.fromHex(have and "#f2e6c8" or "#1e2433"), Text = "", AutoButtonColor = have }, lg)
		K.corner(cell, 10)
		K.stroke(cell, have and Color3.fromHex("#c89a4a") or K.C.gold, 1.2, have and 0.1 or 0.6)
		K.new("TextLabel", { Position = UDim2.new(0, 6, 0, 4), Size = UDim2.new(1, -12, 0, 32), BackgroundTransparency = 1, Text = have and l.ic or "✉️", TextSize = 26, TextTransparency = have and 0 or 0.55 }, cell)
		K.new("TextLabel", { Position = UDim2.new(0, 4, 0, 38), Size = UDim2.new(1, -8, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextScaled = true, TextColor3 = Color3.fromHex(have and "#5a3a1a" or "#8a93a6"), Text = have and l.from or "?" }, cell)
		if have then
			cell.Activated:Connect(function()
				sound("tab")
				st.letter = (st.letter ~= l.id) and l.id or nil
				Panels.refresh()
			end)
		end
	end
	local open = st.letter and LI.LETTER_BY_ID[st.letter]
	if open and d.letters[open.id] then
		local pc = K.card(c, Color3.fromHex("#f2e6c8"))
		K.stroke(pc, Color3.fromHex("#c89a4a"), 1.5, 0)
		K.label(pc, string.format("<b>%s Carta de %s</b>", open.ic, open.from), 17, { TextColor3 = Color3.fromHex("#5a2a1a") })
		K.label(pc, open.text, 15, { TextColor3 = Color3.fromHex("#3a2a1a") })
	elseif nLetters > 0 then
		K.label(c, "Toque numa carta para ler.", 12, { TextColor3 = K.C.dim })
	end
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in LI.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.total >= t.n
		local card = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #LI.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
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
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 30), Size = UDim2.new(1, -62, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
			Text = string.format("%d entregas", t.n) }, card)
		local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("liftTrophy", { i = i })
			end)
			K.tag("btn:lift-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.total / t.n, Color3.fromHex("#9ad0ff"), 10)
		end
	end
	K.label(c, string.format("🌫️ Voos que voltaram pela neblina: %d · 🍬 Entregas de doces: %d · 📦 Pedidos completos: %d", d.fog, d.candy, d.days), 13, { TextColor3 = K.C.dim })
end

function M.open()
	Panels.open("lift", "Voos para Berlim", M.panel)
end

return M
