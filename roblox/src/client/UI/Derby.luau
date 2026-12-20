-- 7x Kingdom — painel do Grande Prêmio da Cavalaria: pista com 5 raias (cavalo, cores do jóquei, chance de vencer e
-- prêmio de cada um), escolha do cavalo, botão de largada, corrida animada até a chegada, pódio do último páreo,
-- tabela de prêmios e troféus. Vencedor e ordem de chegada são sorteados no servidor; aqui só se mostra.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local U = require(Shared:WaitForChild("Util"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local RACE_T = 3.4 -- duração da corrida animada (s)
local MEDALS = { "🥇", "🥈", "🥉", "4º", "5º" }

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function horseName(DB, idx: number): string
	local h = DB.HORSES[idx]
	return if h then h.name else "?"
end

-- largada: manda a aposta, anima a corrida e só depois mostra o resultado e o prêmio
local function bet(st, s, paid: boolean)
	local DB = G.Derby
	local d = G.derbyState(s)
	local race = d.race
	local lane = st.pick
	local ok, res = Panels.act("derbyBet", { i = lane, paid = paid or nil })
	if not ok or type(res) ~= "table" then
		return
	end
	local stamp = os.clock()
	st.anim = { h = race.h, ch = race.ch, order = res.order, pick = lane, t = stamp, res = res }
	st.pick = nil
	sound("march")
	Panels.refresh()
	task.delay(RACE_T + 0.2, function()
		if not st.anim or st.anim.t ~= stamp then
			return
		end
		st.anim = nil
		st.lastRes = res
		if Panels.isOpen("derby") then
			Panels.refresh()
		end
		if res.win then
			SP.reveal(M.rootFn and M.rootFn(), "🏇 Vitória no Grande Prêmio!", "🏆", string.format("%s · chance de %d%%", horseName(DB, race.h[lane]), race.ch[lane]), "#ffd75a")
			sound("fanfare")
		elseif res.place == 2 then
			sound("good")
		else
			sound("bad")
		end
		if type(res.rew) == "table" and Panels.hooks.rewards then
			Panels.hooks.rewards(res.rew)
		end
	end)
end

-- uma raia: chip com número e cor do jóquei, nome, chance e prêmio; à direita, a grama com o cavalo
local function lane(parent: Instance, order0: number, DB, k: number, hIdx: number, ch: number, sel: boolean, rew: any, onTap: (() -> ())?)
	local h = DB.HORSES[hIdx]
	local b = K.new("TextButton", { LayoutOrder = order0 + k, Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = onTap ~= nil }, parent)
	K.corner(b, 8)
	local g1, g2 = if k % 2 == 0 then "#5f9a3e" else "#6aa846", if k % 2 == 0 then "#4a7a2e" else "#548a36"
	if sel then
		g1, g2 = "#c8a030", "#7a5a10"
	end
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(g1), Color3.fromHex(g2)) }, b)
	K.stroke(b, sel and Color3.fromHex("#ffe08a") or Color3.fromHex("#2a4a1a"), sel and 3 or 1, 0)
	local chip = K.new("TextLabel", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromHex(h.col), Font = K.HEAD, TextSize = 18, TextColor3 = Color3.new(1, 1, 1), Text = tostring(k) }, b)
	K.corner(chip, 14)
	K.stroke(chip, Color3.new(1, 1, 1), 1.5, 0)
	K.new("TextLabel", { Position = UDim2.fromOffset(40, 3), Size = UDim2.fromOffset(156, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Text = h.name, TextStrokeTransparency = 0.6 }, b)
	K.new("TextLabel", { Position = UDim2.fromOffset(40, 21), Size = UDim2.fromOffset(156, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
		Text = if rew.gems then string.format("🎲 %d%% · 🪙 %s · 💎%d", ch, U.fmt(rew.gold), rew.gems) else string.format("🎲 %d%% · 🪙 %s", ch, U.fmt(rew.gold)) }, b)
	-- grama da pista com cerca e linha de chegada
	local turf = K.frame(b, { Position = UDim2.fromOffset(198, 4), Size = UDim2.new(1, -204, 1, -8), BackgroundColor3 = Color3.fromHex("#8a6a3a"), BackgroundTransparency = 0.55 })
	K.corner(turf, 6)
	K.new("Frame", { Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, BorderSizePixel = 0 }, turf)
	for q = 0, 3 do
		K.new("Frame", { Position = UDim2.new(0, 4 + (q % 2) * 4, 0, q * 8), Size = UDim2.fromOffset(4, 8), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, turf)
		K.new("Frame", { Position = UDim2.new(0, 8 - (q % 2) * 4, 0, q * 8), Size = UDim2.fromOffset(4, 8), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, turf)
	end
	local horse = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.93, 0, 0.5, 0), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, Text = "🏇", TextSize = 24 }, turf)
	-- bandeirinha do jóquei acima do cavalo
	K.new("Frame", { Position = UDim2.new(0.5, -2, 0, 0), Size = UDim2.fromOffset(8, 6), BackgroundColor3 = Color3.fromHex(h.col), BorderSizePixel = 0 }, horse)
	if onTap then
		b.Activated:Connect(onTap)
	end
	return b, horse, turf
end

function M.panel(c, s, st)
	local DB = G.Derby
	local d = G.derbyState(s)
	if G.castle(s) < DB.HQ then
		SP.banner(c, "🏇", "Grande Prêmio da Cavalaria", "", "#3a8a3a", "#0a2a10")
		K.label(c, "🔒 O Grande Prêmio da Cavalaria libera no QG " .. DB.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local hq = G.castle(s)
	local an = st.anim
	if an and os.clock() - an.t > RACE_T + 1 then
		an = nil
		st.anim = nil
	end
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, 276), BackgroundTransparency = 1 })
	-- pista
	local track = K.frame(row, { Size = UDim2.new(0, 470, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(track, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#3a6a2a"), Color3.fromHex("#1d3a14")) }, track)
	K.stroke(track, Color3.fromHex("#fff3c4"), 2, 0.1)
	K.pad(track, 8, 8)
	K.list(track, 5)
	if an then
		local hdr = K.label(track, string.format("<b>🏁 Foi dada a largada!</b> Torça pelo nº %d!", an.pick), 16, { TextColor3 = Color3.fromHex("#fff3c4") })
		-- corrida: meio da prova embaralhado, chegada na ordem sorteada pelo servidor
		local placeOf = {}
		for p, ln in an.order do
			placeOf[ln] = p
		end
		local elapsed = os.clock() - an.t
		for k = 1, DB.LANES do
			local _, horse = lane(track, hdr.LayoutOrder, DB, k, an.h[k], an.ch[k], k == an.pick, DB.winReward(an.ch[k], hq), nil)
			local final = 0.07 + (placeOf[k] - 1) * 0.11
			local mid = 0.62 - ((k * 37 + an.order[1] * 11) % 23) / 100
			if elapsed < 0.05 then
				K.tween(horse, RACE_T * 0.45, { Position = UDim2.new(mid, 0, 0.5, 0) }, Enum.EasingStyle.Sine)
				task.delay(RACE_T * 0.45, function()
					if horse.Parent then
						K.tween(horse, RACE_T * 0.55, { Position = UDim2.new(final, 0, 0.5, 0) }, Enum.EasingStyle.Quad)
					end
				end)
			else
				horse.Position = UDim2.new(if elapsed > RACE_T then final else mid, 0, 0.5, 0)
			end
		end
	else
		local hdr = K.label(track, "<b>🐎 Páreo da vez</b> · toque no seu cavalo", 16, { TextColor3 = Color3.fromHex("#fff3c4") })
		for k = 1, DB.LANES do
			local lb = lane(track, hdr.LayoutOrder, DB, k, d.race.h[k], d.race.ch[k], st.pick == k, G.derbyWinReward(s, k), function()
				st.pick = k
				sound("tab")
				Panels.refresh()
			end)
			K.tag("btn:derby-lane-" .. k, lb)
		end
	end
	-- coluna da direita: largada, pódio e prêmios
	local right = K.frame(row, { Position = UDim2.new(0, 482, 0, 0), Size = UDim2.new(1, -482, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 6)
	local free = G.derbyFree(s)
	if an then
		K.label(right, "🏇 A corrida está em andamento…", 15, { TextColor3 = K.C.gold })
	elseif st.pick then
		local k = st.pick
		local ch = d.race.ch[k]
		K.label(right, string.format("<b>Seu cavalo: nº %d %s</b>", k, horseName(DB, d.race.h[k])), 15, { TextColor3 = K.C.paper })
		K.label(right, string.format("🎲 Chance de vencer: %d%% (sorteio no servidor)", ch), 12, { TextColor3 = Color3.fromHex("#8ae0ff") })
		K.label(right, "🏆 Se vencer: " .. K.rewardText(G.derbyWinReward(s, k)), 12, { TextColor3 = K.C.gold })
		if free > 0 then
			local b = K.button(right, string.format("🏁 Largada! (%d grátis)", free), "gold", function()
				bet(st, s, false)
			end, { Size = UDim2.new(1, 0, 0, 40) })
			K.tag("btn:derby-go", b)
			K.glow(b)
		elseif d.paid < DB.MAX_EXTRA then
			local b = K.button(right, string.format("💎 %d · Largada extra (%d/%d)", DB.EXTRA_GEMS, d.paid, DB.MAX_EXTRA), "gem", function()
				bet(st, s, true)
			end, { Size = UDim2.new(1, 0, 0, 40), TextSize = 13 })
			K.tag("btn:derby-go", b)
		else
			K.label(right, "Volte amanhã para mais páreos.", 13, { TextColor3 = K.C.khaki })
		end
	else
		K.label(right, if free > 0 then string.format("🏁 %d páreo(s) grátis hoje · escolha um cavalo na pista", free) elseif d.paid < DB.MAX_EXTRA then string.format("Páreos extras: 💎 %d cada (%d/%d)", DB.EXTRA_GEMS, d.paid, DB.MAX_EXTRA) else "Volte amanhã para mais páreos.", 14, { TextColor3 = K.C.gold })
	end
	-- pódio do último páreo
	local last = if an then nil else d.last
	if last then
		local box = K.frame(right, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromHex("#1d2a1a"), BackgroundTransparency = 0.15 })
		K.corner(box, 10)
		K.stroke(box, K.C.gold, 1.2, 0.3)
		K.pad(box, 8, 6)
		K.list(box, 2)
		local mine = last.place
		local head = if mine == 1 then "🏆 Você venceu!" elseif mine == 2 then "🥈 Seu cavalo chegou em 2º" else string.format("Seu cavalo chegou em %dº", mine)
		K.label(box, string.format("<b>%s</b> · <i>%s</i>", head, last.call or ""), 13, { TextColor3 = if mine == 1 then K.C.gold else K.C.paper })
		for p = 1, math.min(3, #last.order) do
			local ln = last.order[p]
			local fmt = if ln == last.pick then "%s nº %d %s (%d%%) ← você" else "%s nº %d %s (%d%%)"
			K.label(box, string.format(fmt, MEDALS[p], ln, horseName(DB, last.h[ln]), last.ch[ln]), 12, { TextColor3 = if ln == last.pick then Color3.fromHex("#fff3c4") else K.C.khaki })
		end
	end
	K.label(right, string.format("<b>Como funciona</b>: o prêmio é proporcional a 100 ÷ chance; zebras (14%% ou menos) pagam 💎 também. 2º lugar: %s.", K.rewardText(G.derbyPlaceReward(s))), 11, { TextColor3 = K.C.dim })
	K.label(right, if d.long > 0 then string.format("Vitórias: %d · páreos corridos: %d · maior zebra: %d%%", d.wins, d.total, d.long) else string.format("Vitórias: %d · páreos corridos: %d", d.wins, d.total), 11, { TextColor3 = K.C.dim })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in DB.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.wins >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #DB.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#1f3a20", "#0f1e10"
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
				SP.claim("derbyTrophy", { i = i })
			end)
			K.tag("btn:derby-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.wins / t.n, Color3.fromHex("#ffd75a"), 10)
		end
	end
end

function M.open()
	Panels.open("derby", "Grande Prêmio da Cavalaria", M.panel)
end

return M
