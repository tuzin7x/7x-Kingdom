-- 7x Kingdom — painel da Batalha Naval do Almirantado: o mar do rival (6×6, toque para atirar ou usar o radar), o
-- seu mar com a sua frota e os tiros recebidos, cartão do almirante rival com a pontaria em %, navios que faltam,
-- escada dos 3 almirantes com prêmios, dica e troféus. Cada tiro e a frota inimiga ficam no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local BIG, BG = 40, 3 -- casa do mar inimigo e espaço
local SMALL, SG = 27, 2 -- casa do seu mar

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function copy(t: { number }): { number }
	local o = {}
	for i, v in t do
		o[i] = v
	end
	return o
end

-- guarda o tabuleiro como estava, para mostrar o fim da batalha depois que o servidor apaga a partida
local function snapshot(gm)
	return { rival = gm.rival, mine = copy(gm.mine), hitMe = copy(gm.hitMe), shots = copy(gm.shots), scan = gm.scan, foe = nil :: { number }? }
end

local function fire(st, gm, i: number)
	local NV = G.Navy
	local snap = snapshot(gm)
	local ok, res = SP.claim("navyFire", { i = i })
	if not ok or type(res) ~= "table" then
		return
	end
	st.last = { mine = res.i, foe = {} }
	local foeHits = 0
	for _, sh in res.foeShots or {} do
		table.insert(st.last.foe, sh.i)
		if sh.hit then
			foeHits += 1
		end
		snap.hitMe[sh.i] = if sh.hit then 2 else 1
	end
	if res.hit then
		snap.shots[res.i] = 2
		if res.sunk then
			local sh = NV.FLEET[res.sunk]
			st.msg = string.format("🔥 Você afundou o %s %s inimigo!", sh.ic, sh.name)
		else
			st.msg = "💥 Acertou! Atire de novo."
		end
		sound("good")
	else
		snap.shots[res.i] = 1
		local n = #(res.foeShots or {})
		if foeHits > 0 then
			st.msg = string.format("💦 Água. O rival atirou %d vez(es) e acertou %d.", n, foeHits)
			sound("bad")
		else
			st.msg = "💦 Água. O rival atirou e também errou."
		end
	end
	if res.done then
		snap.foe = res.foe
		st.final = snap
		st.final.win = res.win == true
		st.final.perfect = res.perfect == true
		st.msg = nil
		if res.champ then
			SP.reveal(M.rootFn and M.rootFn(), "⚓ Campeão dos mares!", "🏆", "Você venceu os 3 almirantes!", "#ffd75a")
			sound("fanfare")
		elseif res.win then
			SP.reveal(M.rootFn and M.rootFn(), "⚓ Frota inimiga afundada!", "🚢", if res.perfect then "Vitória perfeita: nenhum navio perdido!" else "Vitória no mar!", "#7fd0ff")
			sound("fanfare")
		else
			sound("bad")
		end
	end
	Panels.refresh()
end

local function scan(st, i: number)
	local ok, res = SP.claim("navyScan", { i = i })
	st.scanMode = false
	if ok and type(res) == "table" then
		st.msg = string.format("📡 O radar achou %d parte(s) de navio nesta área.", res.n)
		sound("tab")
	end
	Panels.refresh()
end

-- água com degradê
local function water(f: GuiObject, dark: boolean)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(if dark then "#1e5578" else "#4aa8e0"), Color3.fromHex(if dark then "#123a56" else "#1f6aa3")) }, f)
end

-- quadro de mar 6×6
local function sea(parent: Instance, x: number, y: number, cs: number, gap: number, cellFn: (number, TextButton) -> ())
	local NV = G.Navy
	local N = NV.N
	local side = N * cs + (N - 1) * gap
	local f = K.frame(parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(side + 8, side + 8), BackgroundColor3 = Color3.fromHex("#0d2a40") })
	K.corner(f, 8)
	K.stroke(f, Color3.fromHex("#c9a24a"), 2, 0)
	for i = 1, N * N do
		local r, c2 = NV.rc(i)
		local b = K.new("TextButton", { Position = UDim2.fromOffset(4 + c2 * (cs + gap), 4 + r * (cs + gap)), Size = UDim2.fromOffset(cs, cs), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = false, Font = K.BOLD, TextSize = math.floor(cs * 0.55) }, f)
		K.corner(b, math.max(4, math.floor(cs / 6)))
		cellFn(i, b)
	end
	-- letras e números nas bordas
	for k = 1, N do
		K.new("TextLabel", { Position = UDim2.fromOffset(x + 4 + (k - 1) * (cs + gap), y - 14), Size = UDim2.fromOffset(cs, 13), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.khaki, Text = string.sub("ABCDEF", k, k) }, parent)
		K.new("TextLabel", { Position = UDim2.fromOffset(x - 13, y + 4 + (k - 1) * (cs + gap)), Size = UDim2.fromOffset(12, cs), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.khaki, Text = tostring(k) }, parent)
	end
	return f
end

-- desenha uma casa conforme o estado (0 nada, 1 água, 2 acerto, 3 afundado) e se há navio à mostra
local function paint(b: TextButton, state: number, shipIc: string?, cs: number)
	local lbl = b :: any
	if state == 3 then
		b.BackgroundColor3 = Color3.fromHex("#3a1208")
		lbl.Text = "🔥"
	elseif state == 2 then
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#ff9a3a"), Color3.fromHex("#c0392b")) }, b)
		lbl.Text = "💥"
	elseif state == 1 then
		water(b, true)
		lbl.Text = "💦"
		lbl.TextTransparency = 0.25
		lbl.TextSize = math.floor(cs * 0.42)
	elseif shipIc then
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#c3ccd6"), Color3.fromHex("#6f7c8a")) }, b)
		lbl.Text = shipIc
	else
		water(b, false)
	end
end

local function fleetRow(parent: Instance, NV, sunkFn: (number) -> boolean, size: number, col: Color3)
	local f = K.frame(parent, { Size = UDim2.new(1, 0, 0, size + 6), BackgroundTransparency = 1 })
	K.list(f, 4, true)
	for k, sh in NV.FLEET do
		local dead = sunkFn(k)
		local chip = K.new("TextLabel", { LayoutOrder = k, Size = UDim2.fromOffset(0, size + 4), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = if dead then Color3.fromHex("#3a1208") else Color3.fromHex("#16384f"), BackgroundTransparency = 0.1, Font = K.BOLD, TextSize = size - 3,
			TextColor3 = if dead then Color3.fromHex("#ff8a7a") else col, RichText = true, Text = " " .. sh.ic .. string.rep("▮", sh.len) .. (if dead then " ✖ " else " ") }, f)
		K.corner(chip, 6)
	end
	return f
end

function M.panel(c, s, st)
	local NV = G.Navy
	local d = G.navyState(s)
	st = st or {}
	if G.castle(s) < NV.HQ then
		SP.banner(c, "⚓", "Batalha Naval do Almirantado", "", "#2a6a9a", "#0a1a2a")
		K.label(c, "🔒 A Batalha Naval do Almirantado libera no QG " .. NV.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local gm = d.game
	if gm then
		st.final = nil
	end
	local view = gm or st.final
	local H = 300
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, H), BackgroundTransparency = 1 })
	local bigSide = NV.N * BIG + (NV.N - 1) * BG + 8
	local smallSide = NV.N * SMALL + (NV.N - 1) * SG + 8
	-- coluna 1: mar do rival
	local col1 = K.frame(row, { Size = UDim2.fromOffset(bigSide + 16, H), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(col1, 12)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#1d3d58"), Color3.fromHex("#0c1e2e")) }, col1)
	K.stroke(col1, Color3.fromHex("#c9a24a"), 2, 0.2)
	local rv = view and NV.RIVALS[view.rival] or NV.RIVALS[math.clamp(d.step, 1, #NV.RIVALS)]
	K.new("TextLabel", { Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 20), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 16, TextColor3 = K.C.gold, TextXAlignment = Enum.TextXAlignment.Left,
		Text = if st.scanMode then "📡 Toque onde usar o radar" else "🎯 Mar do rival" }, col1)
	if view then
		local foe = (view :: any).foe
		local sc = view.scan
		local scanSet: { [number]: boolean } = {}
		if sc then
			for _, a in NV.area(sc.i) do
				scanSet[a] = true
			end
		end
		sea(col1, 12, 38, BIG, BG, function(i, b)
			local state = view.shots[i]
			local ic = nil
			if foe and foe[i] ~= 0 and state == 0 then
				ic = NV.FLEET[foe[i]].ic
			end
			paint(b, state, ic, BIG)
			if scanSet[i] then
				K.stroke(b, Color3.fromHex("#ffe066"), 2, 0)
				if i == sc.i then
					local t = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -1, 0, 1), Size = UDim2.fromOffset(22, 14), BackgroundColor3 = Color3.fromHex("#2a2a0a"), BackgroundTransparency = 0.2, Font = K.BOLD, TextSize = 11, TextColor3 = Color3.fromHex("#ffe066"), Text = "📡" .. sc.n, ZIndex = 3 }, b)
					K.corner(t, 4)
				end
			end
			if st.last and st.last.mine == i and gm then
				K.stroke(b, Color3.new(1, 1, 1), 2, 0)
			end
			if gm and state == 0 then
				b.AutoButtonColor = true
				b.Activated:Connect(function()
					if st.scanMode then
						scan(st, i)
					else
						fire(st, gm, i)
					end
				end)
				K.tag("btn:navy-" .. i, b)
			end
		end)
	else
		local intro = K.frame(col1, { Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 1, -40), BackgroundTransparency = 1 })
		K.list(intro, 8, false, Enum.HorizontalAlignment.Center)
		K.label(intro, "<b>⚓ Frota inimiga escondida</b>", 18, { TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Center })
		K.label(intro, "Toque no mar do rival para atirar. Acertou, atira de novo; errou, é a vez dele. Afunde os 4 navios primeiro!", 13, { TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Center })
		K.label(intro, "🚢▮▮▮  🛳️▮▮  ⛴️▮▮  🚤▮", 18, { TextColor3 = Color3.fromHex("#bfe4ff"), TextXAlignment = Enum.TextXAlignment.Center })
	end
	-- coluna 2: o seu mar
	local x2 = bigSide + 26
	local col2 = K.frame(row, { Position = UDim2.fromOffset(x2, 0), Size = UDim2.fromOffset(smallSide + 24, H), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(col2, 12)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#22445a"), Color3.fromHex("#0f2232")) }, col2)
	K.stroke(col2, Color3.fromHex("#6fa8d0"), 1.5, 0.3)
	K.new("TextLabel", { Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 20), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 15, TextColor3 = Color3.fromHex("#bfe4ff"), TextXAlignment = Enum.TextXAlignment.Left, Text = if view then "🛡️ Sua frota" else "🏅 Escada dos almirantes" }, col2)
	if view then
		local lastFoe: { [number]: boolean } = {}
		if st.last and gm then
			for _, j in st.last.foe do
				lastFoe[j] = true
			end
		end
		sea(col2, 18, 38, SMALL, SG, function(i, b)
			local k = view.mine[i]
			paint(b, view.hitMe[i], if k ~= 0 then NV.FLEET[k].ic else nil, SMALL)
			if lastFoe[i] then
				K.stroke(b, Color3.new(1, 1, 1), 2, 0)
			end
		end)
		local info = K.frame(col2, { Position = UDim2.fromOffset(8, 38 + smallSide + 8), Size = UDim2.new(1, -16, 0, 80), BackgroundTransparency = 1 })
		K.list(info, 4)
		fleetRow(info, NV, function(k)
			return NV.isSunk(view.mine, view.hitMe, k)
		end, 14, Color3.fromHex("#bfe4ff"))
		if gm and gm.fired == 0 then
			local sb = K.button(info, "🔀 Reposicionar frota", "blue", function()
				Panels.act("navyShuffle")
			end, { Size = UDim2.new(1, 0, 0, 28), TextSize = 12 })
			K.tag("btn:navy-shuffle", sb)
		end
	else
		local lad = K.frame(col2, { Position = UDim2.fromOffset(8, 30), Size = UDim2.new(1, -16, 1, -36), BackgroundTransparency = 1 })
		K.list(lad, 6)
		for i, r in NV.RIVALS do
			local cur = i == d.step
			local card = K.frame(lad, { LayoutOrder = 10 + i, Size = UDim2.new(1, 0, 0, 72), BackgroundColor3 = Color3.fromHex(if cur then "#2f5f86" else "#16303f"), BackgroundTransparency = if cur then 0 else 0.2 })
			K.corner(card, 8)
			if cur then
				K.stroke(card, Color3.fromHex("#ffd75a"), 2, 0)
			end
			K.new("TextLabel", { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, TextSize = 22, Text = r.ic }, card)
			K.new("TextLabel", { Position = UDim2.fromOffset(36, 3), Size = UDim2.new(1, -40, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextScaled = true, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("%d. %s", i, r.name) }, card)
			K.new("TextLabel", { Position = UDim2.fromOffset(36, 20), Size = UDim2.new(1, -40, 0, 14), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = Color3.fromHex("#ffb38a"), TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("🎯 Pontaria: %d%%", r.smart) }, card)
			local rew = NV.winReward(i, G.castle(s), false)
			K.new("TextLabel", { Position = UDim2.fromOffset(6, 36), Size = UDim2.new(1, -10, 0, 32), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextWrapped = true, RichText = true, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = K.rewardText(rew) }, card)
		end
	end
	-- coluna 3: rival, situação e botões
	local x3 = x2 + smallSide + 34
	local right = K.frame(row, { Position = UDim2.fromOffset(x3, 0), Size = UDim2.new(1, -x3, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 6)
	local rc = K.frame(right, { Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(rc, 10)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#2a4a6a"), Color3.fromHex("#14263a")) }, rc)
	K.stroke(rc, K.C.gold, 1.5, 0.2)
	K.new("TextLabel", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, TextSize = 34, Text = rv.ic }, rc)
	K.new("TextLabel", { Position = UDim2.fromOffset(56, 6), Size = UDim2.new(1, -62, 0, 20), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 16, TextScaled = true, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = rv.name }, rc)
	K.new("TextLabel", { Position = UDim2.fromOffset(56, 30), Size = UDim2.new(1, -62, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#ffb38a"), TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format("🎯 Pontaria: %d%%", rv.smart) }, rc)
	K.label(right, string.format("Caça o navio que acertou em %d%% das vezes. %s", rv.smart, rv.text), 12, { TextColor3 = K.C.khaki })
	if gm then
		K.label(right, "<b>Navios do rival</b>", 13, { TextColor3 = K.C.khaki })
		local sunk: { [number]: boolean } = {}
		for _, k in gm.sunk or {} do
			sunk[k] = true
		end
		fleetRow(right, NV, function(k)
			return sunk[k] == true
		end, 16, K.C.paper)
		if st.msg then
			local m = K.label(right, st.msg, 14, { TextColor3 = Color3.fromHex("#fff3c4") })
			K.pop(m)
		else
			K.label(right, "Sua vez: toque numa casa do mar do rival.", 13, { TextColor3 = Color3.fromHex("#fff3c4") })
		end
		if not gm.scan then
			local rb = K.button(right, if st.scanMode then "📡 Radar ligado: toque no mar" else "📡 Radar 3×3 (1 por batalha)", if st.scanMode then "gold" else "blue", function()
				st.scanMode = not st.scanMode
				Panels.refresh()
			end, { Size = UDim2.new(1, 0, 0, 32), TextSize = 13 })
			K.tag("btn:navy-radar", rb)
			if st.scanMode then
				K.glow(rb)
			end
		end
		local q = K.button(right, "🏳️ Desistir da batalha", "red", function()
			Panels.act("navyQuit")
		end, { Size = UDim2.new(1, 0, 0, 28), TextSize = 12 })
		K.tag("btn:navy-quit", q)
	else
		local fin = st.final
		if fin then
			K.label(right, if fin.win then (if fin.perfect then "<b>🏆 Vitória perfeita!</b>" else "<b>🏆 Vitória no mar!</b>") else "<b>💥 Sua frota afundou.</b> No mar do rival, veja onde os navios estavam.", 15, { TextColor3 = if fin.win then Color3.fromHex("#b8f0a0") else Color3.fromHex("#ff8a7a") })
		elseif d.last then
			local lr = NV.RIVALS[d.last.rival] or NV.RIVALS[1]
			K.label(right, if d.last.win then string.format("Última batalha: vitória contra %s", lr.name) else string.format("Última batalha: derrota contra %s", lr.name), 13, { TextColor3 = K.C.khaki })
		end
		K.label(right, string.format("<b>🏆 Vitórias: %d</b> · campeão %d vez(es)", d.wins, d.champs), 14, { TextColor3 = K.C.gold })
		local free = G.navyFree(s)
		if free > 0 then
			local nb = K.button(right, string.format("⚓ Nova batalha (%d grátis)", free), "gold", function()
				st.final, st.msg, st.last, st.scanMode = nil, nil, nil, false
				Panels.act("navyStart")
			end, { Size = UDim2.new(1, 0, 0, 40) })
			K.tag("btn:navy-start", nb)
			K.glow(nb)
		elseif d.paid < NV.MAX_EXTRA then
			local nb = K.button(right, string.format("💎 %d · Batalha extra (%d/%d)", NV.EXTRA_GEMS, d.paid, NV.MAX_EXTRA), "gem", function()
				st.final, st.msg, st.last, st.scanMode = nil, nil, nil, false
				Panels.act("navyStart", { paid = true })
			end, { Size = UDim2.new(1, 0, 0, 40), TextSize = 13 })
			K.tag("btn:navy-start", nb)
		else
			K.label(right, "Volte amanhã para mais batalhas.", 13, { TextColor3 = K.C.khaki })
		end
		K.label(right, string.format("Vitória perfeita (sem perder navio): +💎 %d · Derrota: %s · Campeão (3º almirante): %s", NV.PERFECT_GEMS, K.rewardText({ food = NV.LOSE_FOOD * math.max(1, G.castle(s)) }), K.rewardText(NV.CHAMP)), 11, { TextColor3 = K.C.paper })
	end
	K.label(right, string.format("Batalhas grátis hoje: %d/%d · extras: %d/%d (💎 %d cada)", G.navyFree(s), NV.FREE_DAY, d.paid, NV.MAX_EXTRA, NV.EXTRA_GEMS), 11, { TextColor3 = K.C.dim })
	K.label(c, "💡 " .. NV.TIPS[(d.games % #NV.TIPS) + 1], 13, { TextColor3 = K.C.khaki })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in NV.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.wins >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #NV.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#1f3a52", "#0c1a28"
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
				SP.claim("navyTrophy", { i = i })
			end)
			K.tag("btn:navy-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.wins / t.n, Color3.fromHex("#7fd0ff"), 10)
		end
	end
end

function M.open()
	Panels.open("navy", "Batalha Naval do Almirantado", M.panel)
end

return M
