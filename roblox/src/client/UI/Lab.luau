-- 7x Kingdom — painel do Laboratório de Inventos: bancada com dois frascos (toque nos itens para colocar),
-- botão de combinar, dica do dia, prateleira com os elementos e invenções que você já tem, o livro das 17
-- invenções (com ano e curiosidade) e os troféus. A combinação é conferida no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local PURPLE = Color3.fromHex("#3a2a5a")
local GLOW = Color3.fromHex("#c8a8ff")

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function mix(st)
	local a, b = st.a, st.b
	if not a or not b then
		return
	end
	local ok, res = SP.claim("labMix", { a = a, b = b })
	st.a, st.b = nil, nil
	if not ok or type(res) ~= "table" then
		return
	end
	local LB = G.Lab
	if res.new then
		local v = LB.BY_ID[res.id]
		st.msg = { ok = true, text = string.format("✨ Você inventou %s %s!", v.ic, v.name) }
		st.fact = res.id
		SP.reveal(M.rootFn and M.rootFn(), "✨ Invenção nova!", v.ic, v.name .. " (" .. v.y .. ") · " .. v.fact, "#c8a8ff")
		sound("fanfare")
	elseif res.id then
		local v = LB.BY_ID[res.id]
		st.msg = { ok = true, text = string.format("Você já inventou %s %s com essa receita.", v.ic, v.name) }
	elseif res.known then
		st.msg = { ok = false, text = "Essa combinação você já testou: não dá em nada." }
	else
		st.msg = { ok = false, text = "💨 Puf! Nada aconteceu. Tente outra combinação." }
	end
	Panels.refresh()
end

-- frasco da bancada
local function flask(parent: Instance, st, key: string, order: number)
	local LB = G.Lab
	local id = st[key]
	local it = id and LB.BY_ID[id]
	local f = K.new("TextButton", { LayoutOrder = order, Size = UDim2.fromOffset(120, 120), BackgroundColor3 = Color3.fromHex(it and "#2a1f44" or "#1a1430"), Text = "", AutoButtonColor = it ~= nil }, parent)
	K.corner(f, 60)
	K.stroke(f, it and GLOW or K.C.gold, it and 2.5 or 1.2, it and 0 or 0.5)
	local ic = K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 14), Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1, Text = it and it.ic or "⚗️", TextSize = it and 50 or 40, TextTransparency = it and 0 or 0.6 }, f)
	if it then
		K.pop(ic, 0.5, 0.25)
	end
	K.new("TextLabel", { Position = UDim2.new(0, 6, 1, -40), Size = UDim2.new(1, -12, 0, 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextScaled = true, TextColor3 = it and K.C.paper or K.C.dim, Text = it and it.name or "vazio" }, f)
	if it then
		f.Activated:Connect(function()
			sound("tab")
			st[key] = nil
			Panels.refresh()
		end)
	end
	return f
end

local function sign(parent: Instance, txt: string, order: number)
	K.new("TextLabel", { LayoutOrder = order, Size = UDim2.fromOffset(40, 120), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 40, TextColor3 = K.C.gold, Text = txt }, parent)
end

function M.panel(c, s, st)
	local LB = G.Lab
	local d = G.labState(s)
	local have = G.labCount(s)
	SP.banner(c, "⚗️", "Laboratório de Inventos", string.format("💡 <b>%d/%d</b> invenções · 🧪 <b>%d</b> experimento(s) hoje", have, #LB.INV, G.labTries(s)), "#6a3ab8", "#24124a")
	if G.castle(s) < LB.HQ then
		K.label(c, "🔒 O Laboratório de Inventos libera no QG " .. LB.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	K.label(c, "Toque em dois itens da prateleira para colocar nos frascos e aperte Combinar. Cada invenção nova dá um prêmio! Combinações que não dão em nada gastam um experimento do dia.", 14, { TextColor3 = K.C.khaki })
	-- bancada
	local bench = K.card(c, PURPLE)
	K.stroke(bench, GLOW, 1.5, 0.3)
	local row = K.frame(bench, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(row, 14, true, Enum.HorizontalAlignment.Center)
	flask(row, st, "a", 1)
	sign(row, "+", 2)
	flask(row, st, "b", 3)
	sign(row, "=", 4)
	-- resultado: a última invenção, ou interrogação
	local last = st.msg and st.msg.ok and st.fact and LB.BY_ID[st.fact]
	local res = K.frame(row, { LayoutOrder = 5, Size = UDim2.fromOffset(120, 120), BackgroundColor3 = Color3.fromHex(last and "#4a3a10" or "#1a1430") })
	K.corner(res, 16)
	K.stroke(res, last and Color3.fromHex("#ffd75a") or K.C.gold, last and 2.5 or 1.2, last and 0 or 0.5)
	K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 14), Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1, Text = last and last.ic or "❓", TextSize = 48, TextTransparency = last and 0 or 0.5 }, res)
	K.new("TextLabel", { Position = UDim2.new(0, 6, 1, -40), Size = UDim2.new(1, -12, 0, 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextScaled = true, TextColor3 = last and Color3.fromHex("#ffe9a8") or K.C.dim, Text = last and last.name or "?" }, res)
	local btns = K.frame(row, { LayoutOrder = 6, Size = UDim2.fromOffset(220, 120), BackgroundTransparency = 1 })
	K.list(btns, 8)
	local both = st.a ~= nil and st.b ~= nil
	local mb = K.button(btns, "⚗️ Combinar", "gold", function()
		mix(st)
	end, { Size = UDim2.new(1, 0, 0, 48), TextSize = 20 })
	K.tag("btn:lab-mix", mb)
	if both and G.labTries(s) > 0 then
		K.glow(mb)
	elseif not both then
		K.disable(mb, "⚗️ Escolha 2 itens")
	end
	if G.labTries(s) <= 0 and d.paid < LB.MAX_EXTRA then
		local xb = K.button(btns, string.format("🧪 +%d experimentos (%d 💎)", LB.EXTRA_N, LB.EXTRA_GEMS), "gem", function()
			Panels.act("labExtra")
		end, { Size = UDim2.new(1, 0, 0, 36), TextSize = 13 })
		K.tag("btn:lab-extra", xb)
	else
		K.label(btns, string.format("🧪 %d experimento(s) hoje", G.labTries(s)), 14, { TextColor3 = K.C.paper })
	end
	if st.msg then
		K.label(bench, st.msg.text, 15, { TextColor3 = st.msg.ok and Color3.fromHex("#e8ffb0") or Color3.fromHex("#ffd0c8") })
	end
	-- dica do dia
	local hint = if d.hint and not d.has[d.hint.id] then d.hint else nil
	if hint then
		local w = LB.BY_ID[hint.with]
		K.label(bench, string.format("💡 Dica: %s %s faz uma invenção nova com algum item que você já tem.", w.ic, w.name), 14, { TextColor3 = Color3.fromHex("#ffe9a8") })
	elseif #G.labReachable(s) > 0 then
		local free = d.hints < LB.HINTS
		local hb = K.button(bench, free and "💡 Pedir dica (grátis hoje)" or string.format("💡 Pedir dica (%d 💎)", LB.HINT_GEMS), free and "blue" or "gem", function()
			Panels.act("labHint", { paid = not free or nil })
		end, { Size = UDim2.new(0, 280, 0, 34), TextSize = 14 })
		K.tag("btn:lab-hint", hb)
	end
	-- prateleira: elementos e invenções que você tem
	K.label(c, "<b>🧪 Prateleira</b> · toque para colocar no frasco", 17, { TextColor3 = K.C.gold })
	local shelf = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 8, -8, 0, 72), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, shelf)
	local items = {}
	for _, e in LB.BASE do
		table.insert(items, e)
	end
	for _, v in LB.INV do
		if d.has[v.id] then
			table.insert(items, v)
		end
	end
	for k, it in items do
		local sel = st.a == it.id or st.b == it.id
		local hinted = hint and hint.with == it.id
		local cell = K.new("TextButton", { LayoutOrder = k, BackgroundColor3 = Color3.fromHex(sel and "#4a3a7a" or (it.a and "#2a2244" or "#22283a")), Text = "", AutoButtonColor = true }, shelf)
		K.corner(cell, 10)
		K.stroke(cell, (sel or hinted) and GLOW or K.C.gold, (sel or hinted) and 2.5 or 1, (sel or hinted) and 0 or 0.5)
		K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 4), Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Text = it.ic, TextSize = 30 }, cell)
		K.new("TextLabel", { Position = UDim2.new(0, 4, 0, 44), Size = UDim2.new(1, -8, 0, 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextScaled = true, TextColor3 = K.C.paper, Text = it.name }, cell)
		if hinted then
			K.glow(cell)
		end
		K.tag("btn:lab-item-" .. it.id, cell)
		cell.Activated:Connect(function()
			sound("tab")
			if not st.a then
				st.a = it.id
			elseif not st.b then
				st.b = it.id
			else
				st.b = it.id
			end
			Panels.refresh()
		end)
	end
	-- livro das invenções
	K.label(c, string.format("<b>📖 Livro das Invenções</b> · %d/%d", have, #LB.INV), 17, { TextColor3 = K.C.gold })
	local book = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 6, -8, 0, 70), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, book)
	for k, v in LB.INV do
		local got = d.has[v.id] == true
		local cell = K.new("TextButton", { LayoutOrder = k, BackgroundColor3 = Color3.fromHex(got and "#f2e6c8" or "#1e2433"), Text = "", AutoButtonColor = got }, book)
		K.corner(cell, 10)
		K.stroke(cell, got and Color3.fromHex("#c89a4a") or K.C.gold, 1.2, got and 0.1 or 0.6)
		K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 6), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Text = got and v.ic or "❓", TextSize = 28, TextTransparency = got and 0 or 0.5 }, cell)
		K.new("TextLabel", { Position = UDim2.new(0, 50, 0, 8), Size = UDim2.new(1, -56, 0, 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromHex(got and "#3a2a1a" or "#8a93a6"), Text = got and v.name or "???" }, cell)
		K.new("TextLabel", { Position = UDim2.new(0, 50, 0, 32), Size = UDim2.new(1, -56, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromHex(got and "#6a4a2a" or "#6a7386"), Text = got and v.y or (v.tier <= 3 and string.rep("⭐", v.tier) or ("⭐×" .. v.tier)) }, cell)
		if got then
			cell.Activated:Connect(function()
				sound("tab")
				st.fact = (st.fact ~= v.id) and v.id or nil
				st.msg = nil
				Panels.refresh()
			end)
		end
	end
	local fv = st.fact and LB.BY_ID[st.fact]
	if fv and d.has[fv.id] then
		local pc = K.card(c, Color3.fromHex("#f2e6c8"))
		K.stroke(pc, Color3.fromHex("#c89a4a"), 1.5, 0)
		local ia, ib = LB.BY_ID[fv.a], LB.BY_ID[fv.b]
		K.label(pc, string.format("<b>%s %s</b> · %s · receita: %s %s + %s %s", fv.ic, fv.name, fv.y, ia.ic, ia.name, ib.ic, ib.name), 16, { TextColor3 = Color3.fromHex("#5a2a1a") })
		K.label(pc, fv.fact, 15, { TextColor3 = Color3.fromHex("#3a2a1a") })
	elseif have > 0 then
		K.label(c, "Toque numa invenção do livro para ler a curiosidade.", 12, { TextColor3 = K.C.dim })
	end
	-- prêmios por estrela (degrau da árvore)
	local tiers = {}
	for k = 1, #LB.REW do
		table.insert(tiers, (k <= 3 and string.rep("⭐", k) or ("⭐×" .. k)) .. " " .. K.rewardText(G.labReward(s, k)))
	end
	K.label(c, "<b>🎁 Prêmio da invenção nova</b> (uma vez cada): " .. table.concat(tiers, "  ·  "), 13, { TextColor3 = K.C.khaki })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in LB.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and have >= t.n
		local card = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #LB.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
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
			Text = string.format("%d invenções", t.n) }, card)
		local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("labTrophy", { i = i })
			end)
			K.tag("btn:lab-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, have / t.n, GLOW, 10)
		end
	end
end

function M.open()
	Panels.open("lab", "Laboratório de Inventos", M.panel)
end

return M
