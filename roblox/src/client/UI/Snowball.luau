-- 7x Kingdom — painel da Guerra de Bolas de Neve: campo de neve com os 3 montes do rival em cima (com a chance de ele
-- estar atrás de cada um) e os seus 3 montes embaixo. Você toca onde mirar e onde se esconder e lança. Placar com
-- bolinhas, o que aconteceu na última rodada, medalhas da temporada. O sorteio do rival é feito no servidor.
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

local ICE, DEEP, GOLDC = "#bfe3ff", "#1d3f66", "#e9b949"

local function throw(st)
	local ok, res = SP.claim("snowballThrow", { aim = st.aim or 1, hide = st.hide or 2 })
	if not ok or type(res) ~= "table" then
		return
	end
	st.round = res
	if res.done then
		if res.win then
			SP.reveal(M.rootFn and M.rootFn(), "❄️ Vitória na neve!", "🏆", string.format("Você venceu por %d × %d!", res.score[1], res.score[2]), GOLDC)
			sound("fanfare")
		else
			sound("bad")
		end
	else
		sound(if res.hit and not res.hurt then "good" elseif res.hurt and not res.hit then "bad" else "tab")
	end
	Panels.refresh()
end

-- bolinhas do placar (acertos de um lado)
local function pips(parent: Instance, n: number, col: string)
	local f = K.frame(parent, { Size = UDim2.fromOffset(110, 26), BackgroundTransparency = 1 })
	K.list(f, 4, true)
	for i = 1, math.max(3, n) do
		local p = K.new("TextLabel", { LayoutOrder = i, Size = UDim2.fromOffset(22, 22), BackgroundColor3 = K.hex(if i <= n then col else "#3a4a5a"), Text = if i <= n then "❄" else "", TextSize = 13,
			TextColor3 = Color3.new(1, 1, 1), Font = K.BOLD }, f)
		K.corner(p, 11)
		K.stroke(p, K.hex("#ffffff"), 1.5, if i <= n then 0.1 else 0.6)
	end
	return f
end

-- um monte de neve (botão): rival em cima, você embaixo
local function fort(row: Instance, i: number, sel: boolean, top: string, bottom: string, extra: string?, onClick: () -> ())
	local SB = G.Snowball
	local f = SB.FORTS[i]
	local b = K.new("TextButton", { LayoutOrder = i, Size = UDim2.new(1 / 3, -8, 1, 0), Text = "", AutoButtonColor = true, BackgroundColor3 = K.hex(if sel then "#fff6d8" else "#eaf6ff") }, row)
	K.corner(b, 14)
	K.shade(b, K.hex(if sel then "#fff6d8" else "#eaf6ff"), 0.05, 0.22, 90)
	K.stroke(b, if sel then K.C.gold else K.hex("#7fb2d9"), if sel then 3 else 1.5, 0)
	K.new("TextLabel", { Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = f.ic .. (extra or ""), TextSize = 24 }, b)
	K.new("TextLabel", { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = K.hex(DEEP), Text = top }, b)
	K.new("TextLabel", { Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = K.hex(if sel then "#8a5a00" else "#3a6a8a"), Text = bottom }, b)
	if sel then
		K.glow(b)
	end
	b.Activated:Connect(onClick)
	return b
end

function M.panel(c, s, st)
	st = st or {}
	local SB = G.Snowball
	local d = G.snowballState(s)
	if not G.snowballOn() then
		SP.banner(c, "❄️", "Guerra de Bolas de Neve", "", "#3a7ab8", "#0e2238")
		K.label(c, "A Guerra de Bolas de Neve acontece no Natal, de 15/12 a 6/1.", 15, { TextColor3 = K.C.khaki })
		return
	end
	if G.castle(s) < SB.HQ then
		SP.banner(c, "❄️", "Guerra de Bolas de Neve", "", "#3a7ab8", "#0e2238")
		K.label(c, "🔒 A Guerra de Bolas de Neve libera no QG " .. SB.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local mt = d.match
	local rIdx = if mt then mt.rival else G.snowballRival(s)
	local rv = SB.RIVALS[rIdx]
	SP.banner(c, "❄️", "Guerra de Bolas de Neve", string.format("%d vitória(s) na temporada", d.wins), "#3a7ab8", "#0e2238")
	-- mira padrão: o monte onde o rival mais se esconde
	if not st.aim then
		local best = 1
		for i, p in rv.hide do
			if p > rv.hide[best] then
				best = i
			end
		end
		st.aim = best
	end
	st.hide = st.hide or 2
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, if mt then 400 else 330), BackgroundTransparency = 1 })
	-- campo de neve
	local field = K.frame(row, { Size = UDim2.new(0, 520, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(field, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(K.hex("#2a5a8a"), K.hex("#a9d4f2")) }, field)
	K.stroke(field, K.hex(ICE), 2, 0.1)
	K.pad(field, 10, 8)
	K.list(field, 6)
	-- rival
	local head = K.frame(field, { Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1 })
	K.icon(head, rv.ic, 46, rv.col)
	K.new("TextLabel", { Position = UDim2.fromOffset(56, 0), Size = UDim2.new(1, -170, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 20, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, Text = rv.name }, head)
	K.new("TextLabel", { Position = UDim2.fromOffset(56, 26), Size = UDim2.new(1, -170, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = K.hex("#e8f4ff"), TextXAlignment = Enum.TextXAlignment.Left,
		Text = if mt then string.format("Você %d × %d · %d acertos vencem", mt.me, mt.foe, SB.TARGET) else "Pelotão rival da próxima guerra" }, head)
	if mt then
		local sc = pips(head, mt.foe, "#c0392b")
		sc.Position = UDim2.new(1, -110, 0, 12)
	end
	local rr = st.round
	if mt then
		-- montes do rival: tocar escolhe onde mirar (com a chance de acertar)
		K.label(field, "🎯 <b>Mirar em:</b> (🎲 chance de o rival estar atrás)", 13, { TextColor3 = K.C.paper })
		local top = K.frame(field, { Size = UDim2.new(1, 0, 0, 68), BackgroundTransparency = 1 })
		K.list(top, 8, true)
		for i = 1, #SB.FORTS do
			local mark = if rr and not rr.done and rr.foeHide == i then " " .. rv.ic else nil
			local b = fort(top, i, st.aim == i, SB.FORTS[i].name, string.format("🎲 %d%% de acertar", rv.hide[i]), mark, function()
				st.aim = i
				Panels.refresh()
			end)
			K.tag("btn:snowball-aim-" .. i, b)
		end
		-- o que aconteceu na rodada anterior
		if rr and not rr.done then
			local a = if rr.hit then "✅ Sua bola acertou!" else "💨 Sua bola errou"
			local h = if rr.hurt then "❄️ Você levou uma bola" else "🛡️ Você escapou"
			local l = K.label(field, string.format("%s · %s (o rival mirou no %s)", a, h, SB.FORTS[rr.foeAim].name), 13,
				{ TextColor3 = if rr.hit and not rr.hurt then K.hex("#d8ffcc") elseif rr.hurt and not rr.hit then K.hex("#ffd0c8") else K.C.paper })
			K.pop(l, 0.6, 0.25)
		end
		-- seus montes: tocar escolhe onde se esconder
		K.label(field, "🛡️ <b>Esconder atrás de:</b> (o rival mira ao acaso: 1 em 3)", 13, { TextColor3 = K.hex(DEEP) })
		local bot = K.frame(field, { Size = UDim2.new(1, 0, 0, 68), BackgroundTransparency = 1 })
		K.list(bot, 8, true)
		for i = 1, #SB.FORTS do
			local b = fort(bot, i, st.hide == i, SB.FORTS[i].name, "🎲 33% de levar bola", if st.hide == i then " 🪖" else nil, function()
				st.hide = i
				Panels.refresh()
			end)
			K.tag("btn:snowball-hide-" .. i, b)
		end
		local mine = K.frame(field, { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 })
		local me = pips(mine, mt.me, "#2e86de")
		me.Position = UDim2.fromOffset(0, 8)
		local b = K.button(mine, "❄️ Lançar!", "gold", function()
			throw(st)
		end, { Position = UDim2.new(0, 120, 0, 0), Size = UDim2.new(1, -120, 0, 40) })
		K.tag("btn:snowball-throw", b)
		K.glow(b)
	else
		local last = d.last
		if last then
			local lr = SB.RIVALS[last.rival]
			K.label(field, if last.win then string.format("<b>🏆 Vitória sobre %s: %d × %d</b>", lr.name, last.me, last.foe) else string.format("<b>Derrota para %s: %d × %d</b>", lr.name, last.me, last.foe), 16,
				{ TextColor3 = if last.win then K.C.gold else K.hex("#ffd0c8") })
			if st.round and st.round.rew then
				K.label(field, "Prêmio: " .. K.rewardText(st.round.rew), 13, { TextColor3 = K.C.paper, RichText = true })
			end
		else
			K.label(field, "<b>❄️ Mire, esconda-se e vença o pelotão rival!</b>", 16, { TextColor3 = K.C.gold })
		end
		K.label(field, string.format("Em cada rodada você escolhe onde mirar e onde se esconder. O rival se esconde com as chances mostradas e mira ao acaso. Quem acertar %d bolas primeiro vence!", SB.TARGET), 13, { TextColor3 = K.C.paper })
		-- preferências do rival
		local pref = K.frame(field, { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1 })
		K.list(pref, 6, true)
		for i, f in SB.FORTS do
			local cell = K.new("TextLabel", { LayoutOrder = i, Size = UDim2.new(1 / 3, -6, 1, 0), BackgroundColor3 = K.hex("#0e2238"), BackgroundTransparency = 0.25, Font = K.BOLD, TextSize = 12,
				TextColor3 = Color3.new(1, 1, 1), Text = string.format("%s 🎲 %d%%", f.ic, rv.hide[i]) }, pref)
			K.corner(cell, 8)
		end
		K.label(field, string.format("Vitória: %s · derrota: %s", K.rewardText(G.snowballWinReward(s)), K.rewardText(G.snowballLoseReward(s))), 12, { TextColor3 = K.hex("#0e2238"), RichText = true })
		local free = G.snowballFree(s)
		if free > 0 then
			local b = K.button(field, string.format("❄️ Desafiar %s (%d grátis)", rv.name, free), "gold", function()
				st.round, st.aim = nil, nil
				Panels.act("snowballStart")
			end, { Size = UDim2.new(1, 0, 0, 42), TextSize = 14 })
			K.tag("btn:snowball-start", b)
			K.glow(b)
		elseif d.paid < SB.MAX_EXTRA then
			local b = K.button(field, string.format("💎 %d · Guerra extra (%d/%d)", SB.EXTRA, d.paid, SB.MAX_EXTRA), "gem", function()
				st.round, st.aim = nil, nil
				Panels.act("snowballStart", { paid = true })
			end, { Size = UDim2.new(1, 0, 0, 42), TextSize = 13 })
			K.tag("btn:snowball-start", b)
		else
			K.label(field, "Volte amanhã para mais guerras de neve.", 13, { TextColor3 = K.hex("#0e2238") })
		end
	end
	-- medalhas da temporada
	local right = K.frame(row, { Position = UDim2.new(0, 532, 0, 0), Size = UDim2.new(1, -532, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 4)
	K.label(right, "<b>🏅 Medalhas da temporada</b>", 15, { TextColor3 = K.C.khaki })
	for i, m in SB.MEDALS do
		local got = d.med[tostring(i)] == true
		local ready = not got and d.wins >= m.n
		local box = K.frame(right, { Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = K.hex(if ready then "#7a5a10" elseif got then "#1d3a1a" else "#1a2434"), BackgroundTransparency = 0.05 })
		K.corner(box, 10)
		K.stroke(box, if ready then K.hex("#ffe08a") else K.hex(ICE), if ready then 2.5 else 1, 0.3)
		K.new("TextLabel", { Position = UDim2.fromOffset(4, 0), Size = UDim2.fromOffset(36, 54), BackgroundTransparency = 1, Text = m.ic, TextSize = 24 }, box)
		K.new("TextLabel", { Position = UDim2.fromOffset(42, 3), Size = UDim2.new(1, -120, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, Text = m.name }, box)
		K.new("TextLabel", { Position = UDim2.fromOffset(42, 22), Size = UDim2.new(1, -120, 0, 28), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextWrapped = true, RichText = true, TextColor3 = K.hex("#e8f4ff"),
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = K.rewardText(m.rew) }, box)
		if got then
			K.new("TextLabel", { Position = UDim2.new(1, -74, 0, 14), Size = UDim2.fromOffset(68, 26), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.hex("#b8f0a0"), Text = "✔ Pego" }, box)
		elseif ready then
			local tb = K.button(box, "Pegar", "green", function()
				SP.claim("snowballMedal", { i = i })
				sound("coin")
				Panels.refresh()
			end, { Position = UDim2.new(1, -74, 0, 12), Size = UDim2.fromOffset(68, 30), TextSize = 13 })
			K.tag("btn:snowball-medal-" .. i, tb)
			K.glow(tb)
		else
			K.new("TextLabel", { Position = UDim2.new(1, -74, 0, 6), Size = UDim2.fromOffset(68, 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.hex(ICE), Text = string.format("%d/%d", d.wins, m.n) }, box)
			local bar = K.frame(box, { Position = UDim2.new(1, -72, 0, 32), Size = UDim2.fromOffset(62, 8), BackgroundColor3 = K.hex("#0e1a2a") })
			K.corner(bar, 4)
			local fill = K.frame(bar, { Size = UDim2.fromScale(math.clamp(d.wins / m.n, 0, 1), 1), BackgroundColor3 = K.hex("#5dade2") })
			K.corner(fill, 4)
		end
	end
	K.label(c, "Dica: " .. SB.TIPS[(d.wins + d.games) % #SB.TIPS + 1], 13, { TextColor3 = K.C.khaki })
end

function M.open()
	Panels.open("snowball", "Guerra de Bolas de Neve", M.panel)
end

return M
