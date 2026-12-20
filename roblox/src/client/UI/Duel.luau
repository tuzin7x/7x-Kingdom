-- 7x Kingdom — painel do Duelo Tático: cartão do rival com a preferência dele em porcentagem, placar da partida,
-- choque da última rodada, três botões de tropa (com quem cada uma vence e a chance de vencer a rodada), escada dos
-- 5 generais com os prêmios, dica e troféus. A tropa do rival é sorteada no servidor; aqui só se mostra.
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

local function play(st, u: string)
	local ok, res = SP.claim("duelPlay", { u = u })
	if not ok or type(res) ~= "table" then
		return
	end
	st.round = res
	if res.done then
		if res.champ then
			SP.reveal(M.rootFn and M.rootFn(), "⚔️ Campeão do Duelo Tático!", "🏆", "Você venceu os 5 generais!", "#ffd75a")
			sound("fanfare")
		elseif res.win then
			sound("fanfare")
		else
			sound("bad")
		end
	else
		sound(if res.r > 0 then "good" elseif res.r < 0 then "bad" else "tab")
	end
	Panels.refresh()
end

-- barra de preferência do rival
local function prefBar(parent: Instance, DU, pref: { number })
	local f = K.frame(parent, { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1 })
	K.list(f, 4, true)
	for i, u in DU.UNITS do
		local cell = K.new("Frame", { LayoutOrder = i, Size = UDim2.new(1 / #DU.UNITS, -4, 1, 0), BackgroundColor3 = Color3.fromHex("#0f1a10"), BackgroundTransparency = 0.3 }, f)
		K.corner(cell, 6)
		local fill = K.new("Frame", { Size = UDim2.new(pref[i] / 100, 0, 1, 0), BackgroundColor3 = Color3.fromHex("#d8a93a"), BorderSizePixel = 0 }, cell)
		K.corner(fill, 6)
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5, Text = string.format("%s %d%%", u.ic, pref[i]) }, cell)
	end
end

function M.panel(c, s, st)
	local DU = G.Duel
	local d = G.duelState(s)
	if G.castle(s) < DU.HQ then
		SP.banner(c, "⚔️", "Duelo Tático", "", "#a83a3a", "#2a0a0a")
		K.label(c, "🔒 O Duelo Tático libera no QG " .. DU.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local mt = d.match
	local rIdx = if mt then mt.rival else d.step
	local rv = DU.RIVALS[rIdx]
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, 276), BackgroundTransparency = 1 })
	-- campo de batalha
	local field = K.frame(row, { Size = UDim2.new(0, 500, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(field, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#6a4a2a"), Color3.fromHex("#2a1a0e")) }, field)
	K.stroke(field, Color3.fromHex("#fff3c4"), 2, 0.1)
	K.pad(field, 10, 8)
	K.list(field, 6)
	-- rival e preferência
	local head = K.frame(field, { Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1 })
	local badge = K.new("TextLabel", { Size = UDim2.fromOffset(48, 48), BackgroundColor3 = Color3.fromHex(rv.col), Text = rv.ic, TextSize = 28 }, head)
	K.corner(badge, 24)
	K.stroke(badge, Color3.fromHex("#ffd75a"), 2, 0)
	K.new("TextLabel", { Position = UDim2.fromOffset(58, 2), Size = UDim2.new(1, -60, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 22, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = rv.name }, head)
	K.new("TextLabel", { Position = UDim2.fromOffset(58, 27), Size = UDim2.new(1, -60, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format("Rival %d de %d · 🎲 preferência (chance de cada tropa):", rIdx, #DU.RIVALS) }, head)
	prefBar(field, DU, rv.pref)
	if mt then
		-- placar e último choque
		K.label(field, string.format("<b>Você %d × %d %s</b> · quem fizer %d primeiro vence", mt.me, mt.foe, rv.name, DU.TARGET), 16, { TextColor3 = K.C.gold })
		local rr = st.round
		if rr and not rr.done and #mt.rounds > 0 then
			local um, uf = DU.U_BY_ID[rr.me], DU.U_BY_ID[rr.foe]
			local txt = if rr.r > 0 then "✅ Você venceu a rodada!" elseif rr.r < 0 then "❌ O rival venceu a rodada" else "➖ Empate"
			local clash = K.label(field, string.format("%s %s  ⚔️  %s %s · %s", um.ic, um.name, uf.ic, uf.name, txt), 14, { TextColor3 = if rr.r > 0 then Color3.fromHex("#b8f0a0") elseif rr.r < 0 then Color3.fromHex("#ffb0a0") else K.C.paper })
			K.pop(clash, 0.6, 0.25)
		else
			K.label(field, "Escolha sua tropa para a rodada:", 14, { TextColor3 = K.C.paper })
		end
		-- botões de tropa
		local brow = K.frame(field, { Size = UDim2.new(1, 0, 0, 96), BackgroundTransparency = 1 })
		K.list(brow, 8, true)
		for k, u in DU.UNITS do
			local beats = DU.U_BY_ID[u.beats]
			local b = K.new("TextButton", { LayoutOrder = k, Size = UDim2.new(1 / #DU.UNITS, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), Text = "" }, brow)
			K.corner(b, 12)
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#f6efdc"), Color3.fromHex("#c8b890")) }, b)
			K.stroke(b, Color3.fromHex("#7a5a2a"), 2, 0)
			K.new("TextLabel", { Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Text = u.ic, TextSize = 28 }, b)
			K.new("TextLabel", { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = Color3.fromHex("#2a1a0e"), Text = u.name }, b)
			K.new("TextLabel", { Position = UDim2.fromOffset(0, 55), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextColor3 = Color3.fromHex("#4a3a1a"), Text = "vence " .. beats.name }, b)
			K.new("TextLabel", { Position = UDim2.fromOffset(0, 72), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#2a6a2a"),
				Text = string.format("🎲 %d%% de vencer", DU.winChance(rv.pref, u.id)) }, b)
			b.Activated:Connect(function()
				play(st, u.id)
			end)
			K.tag("btn:duel-u-" .. u.id, b)
		end
	else
		local last = d.last
		if last then
			local lr = DU.RIVALS[last.rival]
			K.label(field, if last.win then string.format("<b>🏆 Vitória sobre %s: %d × %d</b>", lr.name, last.me, last.foe) else string.format("<b>Derrota para %s: %d × %d</b>", lr.name, last.me, last.foe), 16, { TextColor3 = if last.win then K.C.gold else Color3.fromHex("#ffb0a0") })
		else
			K.label(field, "<b>⚔️ Leia a preferência do rival e escolha a tropa certa!</b>", 15, { TextColor3 = K.C.gold })
		end
		K.label(field, "🐎 Cavalaria vence 💣 Artilharia · 💣 Artilharia vence 🪖 Infantaria · 🪖 Infantaria vence 🐎 Cavalaria · iguais empatam", 12, { TextColor3 = K.C.paper })
		local free = G.duelFree(s)
		if free > 0 then
			local b = K.button(field, string.format("⚔️ Desafiar %s (%d grátis)", rv.name, free), "gold", function()
				st.round = nil
				Panels.act("duelStart")
			end, { Size = UDim2.new(1, 0, 0, 42) })
			K.tag("btn:duel-start", b)
			K.glow(b)
		elseif d.paid < DU.MAX_EXTRA then
			local b = K.button(field, string.format("💎 %d · Partida extra (%d/%d)", DU.EXTRA_GEMS, d.paid, DU.MAX_EXTRA), "gem", function()
				st.round = nil
				Panels.act("duelStart", { paid = true })
			end, { Size = UDim2.new(1, 0, 0, 42), TextSize = 13 })
			K.tag("btn:duel-start", b)
		else
			K.label(field, "Volte amanhã para mais partidas.", 13, { TextColor3 = K.C.khaki })
		end
	end
	-- escada dos generais
	local right = K.frame(row, { Position = UDim2.new(0, 512, 0, 0), Size = UDim2.new(1, -512, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 4)
	K.label(right, "<b>🪜 Escada dos generais</b>", 15, { TextColor3 = K.C.khaki })
	for i = #DU.RIVALS, 1, -1 do
		local r = DU.RIVALS[i]
		local cur = i == rIdx
		local done = i < rIdx
		local box = K.frame(right, { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromHex(if cur then "#7a5a10" elseif done then "#1d3a1a" else "#1a1e2a"), BackgroundTransparency = 0.1 })
		K.corner(box, 8)
		K.stroke(box, if cur then Color3.fromHex("#ffe08a") else K.C.gold, if cur then 2.5 else 1, 0.3)
		K.new("TextLabel", { Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(30, 38), BackgroundTransparency = 1, Text = if done then "✔️" else r.ic, TextSize = 20 }, box)
		K.new("TextLabel", { Position = UDim2.fromOffset(40, 2), Size = UDim2.new(1, -44, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("%d. %s", i, r.name) }, box)
		K.new("TextLabel", { Position = UDim2.fromOffset(40, 19), Size = UDim2.new(1, -44, 0, 16), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left, Text = K.rewardText(G.duelWinReward(s, i)) }, box)
	end
	K.label(right, "👑 Campeão (vencer o 5º): " .. K.rewardText(DU.CHAMP), 11, { TextColor3 = K.C.gold })
	K.label(right, string.format("Vitórias: %d · títulos: %d · derrota: %s", d.wins, d.champs, K.rewardText(G.duelLoseReward(s))), 11, { TextColor3 = K.C.dim })
	K.label(c, "Dica: " .. DU.TIPS[(d.wins + d.champs) % #DU.TIPS + 1], 13, { TextColor3 = K.C.khaki })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in DU.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.champs >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #DU.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#3a2a1a", "#1a120a"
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
			Text = string.format("Títulos: %d/%d", math.min(d.champs, t.n), t.n) }, tc)
		local inner = K.frame(tc, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("duelTrophy", { i = i })
			end)
			K.tag("btn:duel-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.champs / t.n, Color3.fromHex("#ffd75a"), 10)
		end
	end
end

function M.open()
	Panels.open("duel", "Duelo Tático", M.panel)
end

return M
