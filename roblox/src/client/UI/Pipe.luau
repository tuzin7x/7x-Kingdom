-- 7x Kingdom — painel do Oleoduto do Reino: quadro 5×5 de canos de aço sobre a areia do deserto. O poço fica à
-- esquerda; toque num cano para girá-lo (ele gira com animação) e os canos ligados ao poço se enchem de petróleo
-- dourado. Giros feitos, mínimo possível, estrelas, desistir, dica e troféus. O quadro vem do servidor e cada giro é
-- conferido lá.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local BOARD = 272 -- lado do quadro
local OIL, OIL2 = Color3.fromHex("#ffb52e"), Color3.fromHex("#b86a08")
local STEEL, STEEL2 = Color3.fromHex("#a8b4c4"), Color3.fromHex("#5a6676")

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function turn(st, i: number)
	local ok, res = SP.claim("pipeTurn", { i = i })
	if not ok or type(res) ~= "table" then
		return
	end
	st.spin = i
	if res.done then
		st.spin = nil
		if res.win then
			SP.reveal(M.rootFn and M.rootFn(), "🛢️ O petróleo chegou!", "🏭", string.rep("⭐", res.stars or 1), "#ffb52e")
			sound("fanfare")
		else
			sound("bad")
		end
	end
	Panels.refresh()
end

-- desenha um cano: miolo + braços para os lados abertos
local function pipe(parent: Instance, m: number, cs: number, lit: boolean)
	local PI = G.Pipe
	local w = math.floor(cs * 0.3)
	local c1, c2 = if lit then OIL else STEEL, if lit then OIL2 else STEEL2
	local function seg(x: number, y: number, sw: number, sh: number)
		local f = K.new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(sw, sh), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, parent)
		K.new("UIGradient", { Rotation = if sw > sh then 90 else 0, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c2), ColorSequenceKeypoint.new(0.45, c1), ColorSequenceKeypoint.new(1, c2) }) }, f)
		return f
	end
	local h = cs // 2
	local a = h - w // 2
	if bit32.band(m, PI.UP) ~= 0 then
		seg(a, 0, w, h + w // 2)
	end
	if bit32.band(m, PI.DOWN) ~= 0 then
		seg(a, a, w, cs - a)
	end
	if bit32.band(m, PI.LEFT) ~= 0 then
		seg(0, a, h + w // 2, w)
	end
	if bit32.band(m, PI.RIGHT) ~= 0 then
		seg(a, a, cs - a, w)
	end
	-- miolo (junta com rebite); ponta de cano vira uma válvula redonda
	local ends = 0
	for _, side in { 1, 2, 4, 8 } do
		if bit32.band(m, side) ~= 0 then
			ends += 1
		end
	end
	local js = if ends == 1 then math.floor(cs * 0.5) else w + 6
	local j = K.new("Frame", { Position = UDim2.fromOffset(h - js // 2, h - js // 2), Size = UDim2.fromOffset(js, js), BackgroundColor3 = if lit then Color3.fromHex("#ffd36a") else Color3.fromHex("#c6d0dc"), BorderSizePixel = 0 }, parent)
	K.corner(j, if ends == 1 then js // 2 else 4)
	K.stroke(j, c2, 2, 0)
	if ends == 1 then
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = if lit then "🛢️" else "⚙️", TextSize = math.floor(js * 0.62) }, j)
	end
end

function M.panel(c, s, st)
	local PI = G.Pipe
	local d = G.pipeState(s)
	st = st or {}
	if G.castle(s) < PI.HQ then
		SP.banner(c, "🛢️", "Oleoduto do Reino", "", "#b86a08", "#2a1404")
		K.label(c, "🔒 O Oleoduto do Reino libera no QG " .. PI.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local b = d.board
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, BOARD + 16), BackgroundTransparency = 1 })
	-- quadro de areia do deserto com moldura de ferro
	local frame = K.frame(row, { Size = UDim2.fromOffset(BOARD + 16, BOARD + 16), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(frame, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#f0d49a"), Color3.fromHex("#c89a56")) }, frame)
	K.stroke(frame, Color3.fromHex("#4a3a2a"), 3, 0)
	local show = b or (d.last and d.last.win and d.last.board)
	if show then
		local n = PI.N
		local cs = math.floor((BOARD - 18) / n)
		local ox = 8 + math.floor((BOARD + 16 - 8 - n * cs) / 2)
		local oy = math.floor((BOARD + 16 - n * cs) / 2)
		local on = PI.lit(show)
		-- o poço, na borda esquerda
		local well = K.new("TextLabel", { Position = UDim2.fromOffset(ox - 22, oy + (PI.SRC - 1) * cs + cs // 2 - 14), Size = UDim2.fromOffset(26, 28), BackgroundColor3 = Color3.fromHex("#2a1a0a"), Text = "🛢️", TextSize = 18 }, frame)
		K.corner(well, 6)
		K.stroke(well, OIL, 2, 0)
		for i = 1, n * n do
			local r, cc = PI.rc(i)
			local lit = on[i] == true
			local cell = K.new("TextButton", { Position = UDim2.fromOffset(ox + cc * cs, oy + r * cs), Size = UDim2.fromOffset(cs - 3, cs - 3), BackgroundColor3 = Color3.fromHex(if lit then "#4a2e10" else "#e8cf9a"), BackgroundTransparency = if lit then 0.15 else 0.35, Text = "", AutoButtonColor = b ~= nil }, frame)
			K.corner(cell, 8)
			K.stroke(cell, Color3.fromHex(if lit then "#ffc85a" else "#a88050"), if lit then 2 else 1, if lit then 0.2 else 0.4)
			-- o cano fica num quadro próprio que gira; o último cano tocado gira com animação
			local holder = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(cs - 3, cs - 3), BackgroundTransparency = 1, Rotation = if st.spin == i then -90 else 0 }, cell)
			pipe(holder, show[i], cs - 3, lit)
			if st.spin == i then
				K.tween(holder, 0.18, { Rotation = 0 })
			end
			if b then
				cell.Activated:Connect(function()
					turn(st, i)
				end)
				K.tag("btn:pipe-" .. i, cell)
			end
		end
		st.spin = nil
		if not b then
			local ok = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(200, 26), BackgroundColor3 = Color3.fromHex("#2a1a0a"), BackgroundTransparency = 0.15, Font = K.HEAD, TextSize = 16, TextColor3 = OIL, Text = string.format("✔ Ligado com %d giros", d.last.moves or 0) }, frame)
			K.corner(ok, 8)
		end
	else
		K.pad(frame, 14, 14)
		K.list(frame, 8, false, Enum.HorizontalAlignment.Center)
		K.label(frame, "<b>🛢️ Oleoduto do Reino</b>", 19, { TextColor3 = Color3.fromHex("#4a2a08"), TextXAlignment = Enum.TextXAlignment.Center })
		K.label(frame, "Gire os canos para o petróleo sair do poço e chegar a todos os canos do quadro.", 13, { TextColor3 = Color3.fromHex("#3a2a1a"), TextXAlignment = Enum.TextXAlignment.Center })
		-- quadrinho de exemplo, todo ligado
		local demo = { 6, 14, 12, 13, 5, 5, 1, 3, 9 }
		local dcs = 46
		local box = K.frame(frame, { Size = UDim2.fromOffset(3 * dcs + 30, 3 * dcs), BackgroundTransparency = 1 })
		local wl = K.new("TextLabel", { Position = UDim2.fromOffset(0, dcs + dcs // 2 - 13), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = Color3.fromHex("#2a1a0a"), Text = "🛢️", TextSize = 16 }, box)
		K.corner(wl, 6)
		for i, mk in demo do
			local r, cc = (i - 1) // 3, (i - 1) % 3
			local cell = K.new("Frame", { Position = UDim2.fromOffset(30 + cc * dcs, r * dcs), Size = UDim2.fromOffset(dcs - 3, dcs - 3), BackgroundColor3 = Color3.fromHex("#4a2e10"), BackgroundTransparency = 0.15 }, box)
			K.corner(cell, 6)
			pipe(cell, mk, dcs - 3, true)
		end
		if d.last and not d.last.win then
			K.label(frame, "Último oleoduto: não terminado", 14, { TextColor3 = Color3.fromHex("#8a4a08"), TextXAlignment = Enum.TextXAlignment.Center })
		end
	end
	-- coluna da direita
	local x2 = BOARD + 28
	local right = K.frame(row, { Position = UDim2.fromOffset(x2, 0), Size = UDim2.new(1, -x2, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 6)
	if b then
		local lit, total = 0, PI.N * PI.N
		for _ in PI.lit(b) do
			lit += 1
		end
		K.label(right, string.format("<b>🔄 Giros: %d</b>  ·  mínimo possível: %d", d.moves, d.min), 16, { TextColor3 = K.C.gold })
		K.label(right, string.format("🛢️ Canos com petróleo: %d/%d", lit, total), 14, { TextColor3 = K.C.paper })
		K.bar(right, lit / total, OIL, 12)
		local ti = PI.tier(d.moves + 1, d.min)
		K.label(right, string.format("Valendo agora: %s", string.rep("⭐", PI.TIERS[ti].stars)), 14, { TextColor3 = Color3.fromHex("#fff3c4") })
		K.label(right, "Toque num cano para girá-lo.", 13, { TextColor3 = Color3.fromHex("#fff3c4") })
		K.label(right, "<b>⭐ Estrelas pelos giros a mais que o mínimo</b>", 12, { TextColor3 = K.C.khaki })
		for k, t in PI.TIERS do
			local extra = if k < #PI.TIERS then string.format("até +%d", t.extra) else "mais"
			K.label(right, string.format("%s %s (%s) %s", string.rep("⭐", t.stars), t.name, extra, K.rewardText(PI.reward(k, G.castle(s)))), 12, { TextColor3 = K.C.paper })
		end
		local q = K.button(right, "🏳️ Desistir deste oleoduto", "red", function()
			Panels.act("pipeQuit")
		end, { Size = UDim2.new(1, 0, 0, 28), TextSize = 12 })
		K.tag("btn:pipe-quit", q)
	else
		K.label(right, string.format("<b>🏆 Oleodutos ligados: %d</b>", d.solved), 15, { TextColor3 = K.C.gold })
		if d.best >= 0 then
			K.label(right, if d.best == 0 then "🎯 Seu recorde: ligou no mínimo de giros!" else string.format("🎯 Seu recorde: %d giro(s) a mais que o mínimo", d.best), 13, { TextColor3 = K.C.paper })
		end
		K.label(right, "<b>⭐ Prêmios por estrelas</b>", 13, { TextColor3 = K.C.khaki })
		for k, t in PI.TIERS do
			K.label(right, string.format("%s %s", string.rep("⭐", t.stars), K.rewardText(PI.reward(k, G.castle(s)))), 12, { TextColor3 = K.C.paper })
		end
		local free = G.pipeFree(s)
		local paid = free <= 0
		if not paid or d.paid < PI.MAX_EXTRA then
			local bt = K.button(right, if paid then string.format("💎 %d · Novo oleoduto", PI.EXTRA_GEMS) else "🛢️ Novo oleoduto", if paid then "gem" else "gold", function()
				Panels.act("pipeNew", { paid = paid })
			end, { Size = UDim2.new(1, 0, 0, 40), TextSize = 15 })
			K.tag("btn:pipe-new", bt)
			if not paid then
				K.glow(bt)
			end
		else
			K.label(right, "Volte amanhã para mais oleodutos.", 13, { TextColor3 = K.C.khaki })
		end
	end
	K.label(right, string.format("Oleodutos grátis hoje: %d/%d · extras: %d/%d (💎 %d cada)", G.pipeFree(s), PI.FREE_DAY, d.paid, PI.MAX_EXTRA, PI.EXTRA_GEMS), 11, { TextColor3 = K.C.dim })
	K.label(c, "💡 " .. PI.TIPS[(d.solved % #PI.TIPS) + 1], 13, { TextColor3 = K.C.khaki })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in PI.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.solved >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #PI.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#5a3a1a", "#26160a"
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
			Text = string.format("Oleodutos: %d/%d", math.min(d.solved, t.n), t.n) }, tc)
		local inner = K.frame(tc, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("pipeTrophy", { i = i })
			end)
			K.tag("btn:pipe-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.solved / t.n, OIL, 10)
		end
	end
end

function M.open()
	Panels.open("pipe", "Oleoduto do Reino", M.panel)
end

return M
