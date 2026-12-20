-- 7x Kingdom — painel do Cofre do General: porta de aço com 4 luzes, paleta de 6 cores (toque para encaixar, toque
-- na luz para tirar), botão de tentar, dica do espião, quadro das tentativas com as pistas (● lugar certo, ◐ cor certa
-- em outro lugar), resultado com a senha e uma curiosidade, tabela de prêmios e troféus. A senha fica no servidor.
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

-- luz redonda colorida (ou apagada)
local function light(parent: Instance, cid: string?, size: number, order: number?): Frame
	local SF = G.Safe
	local c = cid and SF.BY_ID[cid]
	local f = K.new("Frame", { LayoutOrder = order or 0, Size = UDim2.fromOffset(size, size), BackgroundColor3 = c and Color3.fromHex(c.col) or Color3.fromHex("#1a1e26") }, parent)
	K.corner(f, size)
	K.stroke(f, c and Color3.fromHex("#fff3c4") or Color3.fromHex("#3a404a"), size > 30 and 2.5 or 1.5, 0.1)
	if c then
		K.new("UIGradient", { Rotation = 60, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("#8a8a8a")) }, f)
		local shine = K.new("Frame", { Position = UDim2.fromScale(0.22, 0.14), Size = UDim2.fromScale(0.3, 0.22), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.45 }, f)
		K.corner(shine, size)
	end
	return f :: Frame
end

local function guess(st)
	local SF = G.Safe
	local sel = st.sel or {}
	for i = 1, SF.LEN do
		if not sel[i] then
			return
		end
	end
	local ok, res = SP.claim("safeGuess", { g = { sel[1], sel[2], sel[3], sel[4] } })
	if not ok or type(res) ~= "table" then
		return
	end
	st.sel = {}
	if res.done and res.win then
		SP.reveal(M.rootFn and M.rootFn(), "🔓 Cofre aberto!", string.rep("⭐", res.stars), SF.FACTS[res.fact or 1], "#ffd75a")
		sound("fanfare")
	elseif res.done then
		sound("bad")
	elseif res.ex > 0 then
		sound("good")
	end
	Panels.refresh()
end

function M.panel(c, s, st)
	local SF = G.Safe
	local d = G.safeState(s)
	if G.castle(s) < SF.HQ then
		SP.banner(c, "🔐", "Cofre do General", "", "#5a6470", "#1a1e26")
		K.label(c, "🔒 O Cofre do General libera no QG " .. SF.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	if d.play then
		st.sel = st.sel or {}
		if d.hint and not st.sel[d.hint.i] then
			st.sel[d.hint.i] = d.hint.c
		end
		local row = K.frame(c, { Size = UDim2.new(1, 0, 0, 276), BackgroundTransparency = 1 })
		-- porta do cofre
		local door = K.frame(row, { Size = UDim2.new(0, 330, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(door, 16)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#8a949e"), Color3.fromHex("#3a424c")) }, door)
		K.stroke(door, Color3.fromHex("#c8ccd2"), 3, 0)
		-- rebites nos cantos
		for _, p in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
			local rv = K.new("Frame", { AnchorPoint = Vector2.new(p[1], p[2]), Position = UDim2.new(p[1], p[1] == 0 and 8 or -8, p[2], p[2] == 0 and 8 or -8), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.fromHex("#c8ccd2") }, door)
			K.corner(rv, 6)
		end
		local inner = K.frame(door, { Position = UDim2.new(0, 14, 0, 10), Size = UDim2.new(1, -28, 1, -20), BackgroundTransparency = 1 })
		K.list(inner, 8, false, Enum.HorizontalAlignment.Center)
		K.label(inner, string.format("<b>🔐 Senha do cofre</b> · %d tentativa(s) restante(s)", G.safeLeft(s)), 14, { TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Center })
		-- as 4 luzes da senha
		local slots = K.frame(inner, { Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = Color3.fromHex("#1a1e26") })
		K.corner(slots, 30)
		K.stroke(slots, Color3.fromHex("#e9b949"), 2, 0.2)
		K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, slots)
		for i = 1, SF.LEN do
			local locked = d.hint and d.hint.i == i
			local b = K.new("TextButton", { LayoutOrder = i, Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, Text = "" }, slots)
			local lt = light(b, st.sel[i], 46)
			lt.Position = UDim2.fromOffset(0, 0)
			if locked then
				K.new("TextLabel", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1.1, 1.1), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Text = "🔒", TextSize = 14 }, b)
			end
			b.Activated:Connect(function()
				if not locked then
					st.sel[i] = nil
					Panels.refresh()
				end
			end)
			K.tag("btn:safe-slot-" .. i, b)
		end
		-- paleta
		local pal = K.frame(inner, { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1 })
		K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, pal)
		for k, col in SF.COLORS do
			local used = table.find(st.sel, col.id) ~= nil
			local b = K.new("TextButton", { LayoutOrder = k, Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Text = "" }, pal)
			local lt = light(b, col.id, 40)
			if used then
				lt.BackgroundTransparency = 0.7
			end
			b.Activated:Connect(function()
				if table.find(st.sel, col.id) then
					return
				end
				for i = 1, SF.LEN do
					if not st.sel[i] then
						st.sel[i] = col.id
						sound("tab")
						Panels.refresh()
						return
					end
				end
			end)
			K.tag("btn:safe-color-" .. col.id, b)
		end
		local full = true
		for i = 1, SF.LEN do
			if not st.sel[i] then
				full = false
			end
		end
		local btns = K.frame(inner, { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 })
		K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, btns)
		local gb = K.button(btns, "🔓 Tentar", "gold", function()
			guess(st)
		end, { LayoutOrder = 1, Size = UDim2.fromOffset(130, 40) })
		K.tag("btn:safe-guess", gb)
		if full then
			K.glow(gb)
		else
			K.disable(gb)
		end
		if not d.hint then
			local hb = K.button(btns, string.format("🕵️ Dica · 💎 %d", SF.HINT_GEMS), "gem", function()
				Panels.act("safeHint")
			end, { LayoutOrder = 2, Size = UDim2.fromOffset(150, 40), TextSize = 13 })
			K.tag("btn:safe-hint", hb)
		end
		K.label(inner, "Escolha 4 cores diferentes. ● = cor no lugar certo · ◐ = cor certa em outro lugar.", 11, { TextColor3 = Color3.fromHex("#e8ecf0"), TextXAlignment = Enum.TextXAlignment.Center })
		-- quadro das tentativas
		local board = K.frame(row, { Position = UDim2.new(0, 342, 0, 0), Size = UDim2.new(1, -342, 1, 0), BackgroundColor3 = Color3.fromHex("#1e2433") })
		K.corner(board, 14)
		K.stroke(board, K.C.gold, 1.5, 0.3)
		K.pad(board, 10, 8)
		K.list(board, 3)
		K.label(board, string.format("<b>📋 Tentativas</b> · %d combinações possíveis no começo", SF.COMBOS), 13, { TextColor3 = K.C.gold })
		for n = 1, SF.TRIES do
			local gr = d.guesses[n]
			local line = K.frame(board, { Size = UDim2.new(1, 0, 0, 25), BackgroundColor3 = Color3.fromHex(n % 2 == 0 and "#252c3c" or "#1a2030"), BackgroundTransparency = gr and 0 or 0.4 })
			K.corner(line, 6)
			K.new("TextLabel", { Size = UDim2.fromOffset(22, 25), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.dim, Text = tostring(n) }, line)
			local lights = K.frame(line, { Position = UDim2.fromOffset(26, 2), Size = UDim2.fromOffset(110, 21), BackgroundTransparency = 1 })
			K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, lights)
			for i = 1, SF.LEN do
				light(lights, gr and gr.g[i] or nil, 21, i)
			end
			if gr then
				local pegs = '<font color="#6ae08a">' .. string.rep("●", gr.ex) .. "</font>" .. string.rep("◐", gr.near) .. string.rep("·", SF.LEN - gr.ex - gr.near)
				K.new("TextLabel", { Position = UDim2.fromOffset(146, 0), Size = UDim2.new(0, 70, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 16, TextColor3 = Color3.fromHex("#ffe08a"), TextXAlignment = Enum.TextXAlignment.Left, RichText = true, Text = pegs }, line)
				K.new("TextLabel", { Position = UDim2.fromOffset(214, 0), Size = UDim2.new(1, -218, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left,
					Text = string.format("%d no lugar · %d em outro lugar", gr.ex, gr.near) }, line)
			end
		end
		return
	end
	-- fora de partida: resultado, prêmios, novo cofre e troféus
	SP.banner(c, "🔐", "Cofre do General", string.format("🔓 Cofres abertos: <b>%d</b> · Melhor: %s", d.opened, d.best > 0 and (d.best .. " tentativa(s)") or "—"), "#5a6470", "#1a1e26")
	if d.last then
		local box = K.card(c, Color3.fromHex(d.last.win and "#2a2010" or "#2a1418"))
		K.stroke(box, d.last.win and Color3.fromHex("#ffd75a") or Color3.fromHex("#c85a5a"), 1.5, 0.2)
		local codeRow = K.frame(box, { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 })
		K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }, codeRow)
		K.new("TextLabel", { LayoutOrder = 0, Size = UDim2.fromOffset(170, 34), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 16, TextColor3 = Color3.fromHex("#ffe9a8"), TextXAlignment = Enum.TextXAlignment.Left,
			Text = d.last.win and string.format("%s Aberto em %d!", string.rep("⭐", d.last.stars), d.last.tries) or "🔒 Não abriu desta vez" }, codeRow)
		for i, cid in d.last.code do
			light(codeRow, cid, 28, i)
		end
		if d.last.win and d.last.fact then
			K.label(box, "📜 " .. SF.FACTS[d.last.fact], 13, { TextColor3 = K.C.paper })
		end
		K.label(box, "Prêmio: " .. K.rewardText(d.last.rew or {}), 13, { TextColor3 = K.C.paper })
	end
	K.label(c, "Descubra a senha de 4 luzes (6 cores, sem repetir) em até 8 tentativas. A cada tentativa o cofre diz quantas cores estão no lugar certo e quantas estão em outro lugar. Quanto menos tentativas, maior o prêmio.", 14, { TextColor3 = K.C.khaki })
	local tbl = K.frame(c, { Size = UDim2.new(1, 0, 0, 66), BackgroundTransparency = 1 })
	K.list(tbl, 8, true, Enum.HorizontalAlignment.Center)
	for k, t in SF.TIERS do
		local lo = k == 1 and 1 or SF.TIERS[k - 1].max + 1
		local cell = K.frame(tbl, { LayoutOrder = k, Size = UDim2.new(1 / #SF.TIERS, -8, 1, 0), BackgroundColor3 = Color3.fromHex("#1e1830") })
		K.corner(cell, 10)
		K.stroke(cell, K.C.gold, 1.2, 0.4)
		local inner = K.frame(cell, { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 1, -12), BackgroundTransparency = 1 })
		K.list(inner, 2)
		K.label(inner, string.format("%s %s (%d–%d)", string.rep("⭐", t.stars), t.name, lo, t.max), 13, { TextColor3 = K.C.gold })
		K.label(inner, K.rewardText(G.safeReward(s, t.max)), 13, { TextColor3 = K.C.paper })
	end
	if G.safeFree(s) > 0 then
		local nb = K.button(c, string.format("🔐 Novo cofre (%d grátis)", G.safeFree(s)), "gold", function()
			st.sel = {}
			Panels.act("safeNew")
		end, { Size = UDim2.new(0, 300, 0, 44) })
		K.tag("btn:safe-new", nb)
		K.glow(nb)
	elseif d.paid < SF.MAX_EXTRA then
		local nb = K.button(c, string.format("💎 %d · Cofre extra (%d/%d)", SF.EXTRA_GEMS, d.paid, SF.MAX_EXTRA), "gem", function()
			st.sel = {}
			Panels.act("safeNew", { paid = true })
		end, { Size = UDim2.new(0, 320, 0, 44) })
		K.tag("btn:safe-new", nb)
	else
		K.label(c, "Volte amanhã para novos cofres.", 15, { TextColor3 = K.C.khaki })
	end
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in SF.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.opened >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #SF.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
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
			Text = string.format("Cofres abertos: %d/%d", math.min(d.opened, t.n), t.n) }, tc)
		local inner = K.frame(tc, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("safeTrophy", { i = i })
			end)
			K.tag("btn:safe-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.opened / t.n, Color3.fromHex("#ffd75a"), 10)
		end
	end
end

function M.open()
	Panels.open("safe", "Cofre do General", M.panel)
end

return M
