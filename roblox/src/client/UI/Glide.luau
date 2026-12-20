-- 7x Kingdom — painel do Concurso de Aeromodelos: céu com o vento do próximo lançamento, escolha do modelo e do
-- ângulo (com a faixa de distância prevista), botão de lançar, pista com as metas do dia, melhor do dia e recorde,
-- e troféus. Vento e sopro são sorteados no servidor; aqui só se mostra.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local FIELD_MAX = 65

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function throw(st)
	local GL = G.Glide
	local ok, res = SP.claim("glideThrow", { m = st.m, a = st.a })
	if not ok or type(res) ~= "table" then
		return
	end
	st.lastRes = res
	if res.rec then
		SP.reveal(M.rootFn and M.rootFn(), "✈️ Recorde novo!", GL.M_BY_ID[st.m].ic, string.format("%d m", res.dist), "#8ae0ff")
		sound("fanfare")
	elseif #res.hits > 0 then
		sound("fanfare")
	else
		sound("good")
	end
	Panels.refresh()
end

function M.panel(c, s, st)
	local GL = G.Glide
	local d = G.glideState(s)
	if G.castle(s) < GL.HQ then
		SP.banner(c, "✈️", "Concurso de Aeromodelos", "", "#3a8ad8", "#0a2a4a")
		K.label(c, "🔒 O Concurso de Aeromodelos libera no QG " .. GL.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	if not st.m or not G.glideHas(s, st.m) then
		st.m = "paper"
		for _, m in GL.MODELS do
			if G.glideHas(s, m.id) then
				st.m = m.id
			end
		end
	end
	st.a = st.a or "mid"
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, 276), BackgroundTransparency = 1 })
	-- coluna do céu
	local sky = K.frame(row, { Size = UDim2.new(0, 340, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(sky, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#6ab8f0"), Color3.fromHex("#2a6aa8")) }, sky)
	K.stroke(sky, Color3.fromHex("#fff3c4"), 2, 0.1)
	K.pad(sky, 10, 8)
	K.list(sky, 6)
	local w = d.wind
	local arrow = if w > 0 then "➡️" elseif w < 0 then "⬅️" else "⏺️"
	K.label(sky, string.format("<b>%s Vento %s</b> %s", arrow, GL.windText(w), string.rep("🎏", math.abs(w))), 18, { TextColor3 = Color3.new(1, 1, 1) })
	K.label(sky, "🎲 Vento sorteado de −3 a +3 (1 em 7 cada) · sopro de −3 a +3 m", 11, { TextColor3 = Color3.fromHex("#e8f4ff") })
	-- modelos
	local mrow = K.frame(sky, { Size = UDim2.new(1, 0, 0, 62), BackgroundTransparency = 1 })
	K.list(mrow, 6, true)
	for k, m in GL.MODELS do
		local has = G.glideHas(s, m.id)
		local sel = st.m == m.id
		local b = K.new("TextButton", { LayoutOrder = k, Size = UDim2.new(1 / #GL.MODELS, -6, 1, 0), BackgroundColor3 = Color3.fromHex(sel and "#fff3c4" or (has and "#e8f0f8" or "#8a98a8")), Text = "", AutoButtonColor = has }, mrow)
		K.corner(b, 10)
		K.stroke(b, sel and Color3.fromHex("#e9b949") or Color3.fromHex("#3a5a7a"), sel and 3 or 1, 0)
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = has and m.ic or "🔒", TextSize = 24 }, b)
		K.new("TextLabel", { Position = UDim2.new(0, 2, 0, 32), Size = UDim2.new(1, -4, 0, 26), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 10, TextWrapped = true, TextColor3 = Color3.fromHex("#1a2a3a"),
			Text = has and m.name or string.format("Faça %d m", m.need) }, b)
		b.Activated:Connect(function()
			if has then
				st.m = m.id
				Panels.refresh()
			end
		end)
		K.tag("btn:glide-model-" .. m.id, b)
	end
	-- ângulos com a faixa prevista
	local arow = K.frame(sky, { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1 })
	K.list(arow, 6, true)
	for k, a in GL.ANGLES do
		local sel = st.a == a.id
		local mid = GL.dist(st.m, a.id, w)
		local b = K.new("TextButton", { LayoutOrder = k, Size = UDim2.new(1 / #GL.ANGLES, -6, 1, 0), BackgroundColor3 = Color3.fromHex(sel and "#fff3c4" or "#e8f0f8"), Text = "" }, arow)
		K.corner(b, 10)
		K.stroke(b, sel and Color3.fromHex("#e9b949") or Color3.fromHex("#3a5a7a"), sel and 3 or 1, 0)
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = Color3.fromHex("#1a2a3a"), Text = a.ic .. " " .. a.name }, b)
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#2a6aa8"),
			Text = string.format("≈ %d–%d m", math.max(1, mid - GL.JITTER), mid + GL.JITTER) }, b)
		b.Activated:Connect(function()
			st.a = a.id
			Panels.refresh()
		end)
		K.tag("btn:glide-angle-" .. a.id, b)
	end
	local n = G.glideThrows(s)
	if n > 0 then
		local tb = K.button(sky, string.format("✈️ Lançar (%d)", n), "gold", function()
			throw(st)
		end, { Size = UDim2.new(1, 0, 0, 40) })
		K.tag("btn:glide-throw", tb)
		K.glow(tb)
	elseif d.packs < GL.MAX_PACKS then
		local bb = K.button(sky, string.format("💎 %d · +%d lançamentos (%d/%d)", GL.PACK_GEMS, GL.PACK, d.packs, GL.MAX_PACKS), "gem", function()
			Panels.act("glideBuy")
		end, { Size = UDim2.new(1, 0, 0, 40), TextSize = 13 })
		K.tag("btn:glide-buy", bb)
	else
		K.label(sky, "Volte amanhã para mais lançamentos.", 13, { TextColor3 = Color3.new(1, 1, 1) })
	end
	-- coluna da pista
	local right = K.frame(row, { Position = UDim2.new(0, 352, 0, 0), Size = UDim2.new(1, -352, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 6)
	local lr = st.lastRes
	if lr then
		K.label(right, string.format("<b>✈️ Último lançamento: %d m</b> · vento %s%s", lr.dist, GL.windText(lr.wind), lr.rec and " · 🏆 recorde!" or ""), 15, { TextColor3 = Color3.fromHex("#8ae0ff") })
	else
		K.label(right, string.format("<b>⭐ Melhor de hoje: %d m</b> · 🏆 Recorde: %d m", d.best, d.rec), 15, { TextColor3 = K.C.gold })
	end
	-- pista com metas e marcas
	local strip = K.frame(right, { Size = UDim2.new(1, 0, 0, 70), BackgroundColor3 = Color3.fromHex("#5a9a3a") })
	K.corner(strip, 10)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#8ac85a"), Color3.fromHex("#4a7a2a")) }, strip)
	K.stroke(strip, Color3.fromHex("#2a4a1a"), 1.5, 0)
	for mm = 10, 60, 10 do
		K.new("Frame", { Position = UDim2.new(mm / FIELD_MAX, 0, 0, 40), Size = UDim2.fromOffset(2, 26), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.4 }, strip)
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(mm / FIELD_MAX, 0, 1, -14), Size = UDim2.fromOffset(30, 12), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 10, TextColor3 = Color3.new(1, 1, 1), Text = mm .. "m" }, strip)
	end
	for i, t in GL.TARGETS do
		local got = d.got[tostring(i)] == true
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(t.m / FIELD_MAX, 0, 0, 2), Size = UDim2.fromOffset(28, 26), BackgroundTransparency = 1, Text = got and "✅" or "🚩", TextSize = 20 }, strip)
	end
	local function mark(v: number, ic: string, y: number)
		if v > 0 then
			K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(math.min(v, FIELD_MAX) / FIELD_MAX, 0, 0, y), Size = UDim2.fromOffset(24, 22), BackgroundTransparency = 1, Text = ic, TextSize = 17 }, strip)
		end
	end
	mark(d.rec, "🏆", 28)
	mark(d.best, "⭐", 28)
	if lr then
		mark(lr.dist, GL.M_BY_ID[st.m].ic, 26)
	end
	K.label(right, "<b>🎯 Metas de hoje</b> (cada uma paga uma vez por dia)", 13, { TextColor3 = K.C.khaki })
	for i, t in GL.TARGETS do
		local got = d.got[tostring(i)] == true
		K.label(right, string.format("%s %d m: %s", got and "✅" or "🚩", t.m, K.rewardText(G.glideTargetReward(s, i))), 12, { TextColor3 = got and Color3.fromHex("#b8f0a0") or K.C.paper })
	end
	K.label(right, string.format("Lançamentos grátis: %d/%d · extras: %d · melhor de hoje: %d m · recorde: %d m", G.glideFree(s), GL.FREE_DAY, d.extra, d.best, d.rec), 11, { TextColor3 = K.C.dim })
	if n > 0 and d.packs < GL.MAX_PACKS then
		local bb = K.button(right, string.format("💎 %d · +%d lançamentos (%d/%d)", GL.PACK_GEMS, GL.PACK, d.packs, GL.MAX_PACKS), "gem", function()
			Panels.act("glideBuy")
		end, { Size = UDim2.new(1, 0, 0, 30), TextSize = 12 })
		K.tag("btn:glide-buy", bb)
	end
	K.label(c, "Dica: com vento contra, o ângulo baixo perde menos; com vento a favor, o ângulo alto voa mais longe. Bata recordes para liberar o planador (30 m) e o biplano (42 m).", 13, { TextColor3 = K.C.khaki })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in GL.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.rec >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #GL.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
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
			Text = string.format("Recorde: %d/%d m", math.min(d.rec, t.n), t.n) }, tc)
		local inner = K.frame(tc, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("glideTrophy", { i = i })
			end)
			K.tag("btn:glide-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.rec / t.n, Color3.fromHex("#ffd75a"), 10)
		end
	end
end

function M.open()
	Panels.open("glide", "Concurso de Aeromodelos", M.panel)
end

return M
