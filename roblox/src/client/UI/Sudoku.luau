-- 7x Kingdom — painel do Enigma dos Brasões: quadro de pergaminho (4×4 ou 6×6) com linhas grossas entre os blocos;
-- toque numa casa vazia e depois no brasão da paleta. A casa escolhida brilha e as casas da mesma fileira, coluna e
-- bloco ficam marcadas. Corações, estrelas em jogo, desistir, escolha do tamanho com prêmios, dica e troféus. O
-- quadro e a solução vêm do servidor e cada brasão é conferido lá.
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

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function place(st, i: number, v: number)
	local ok, res = SP.claim("sudoPlace", { i = i, v = v })
	if not ok or type(res) ~= "table" then
		return
	end
	if res.wrong then
		sound("bad")
		st.msg = if res.done then nil else "💔 Esse brasão não vai aí. Cuidado com os corações!"
	else
		st.msg = nil
		st.sel = nil
	end
	if res.done then
		if res.win then
			SP.reveal(M.rootFn and M.rootFn(), "🛡️ Enigma resolvido!", "🏰", string.rep("⭐", res.stars or 1), "#e9c46a")
			sound("fanfare")
		else
			st.final = { sol = res.sol }
		end
	end
	Panels.refresh()
end

function M.panel(c, s, st)
	local SU = G.Sudoku
	local d = G.sudokuState(s)
	st = st or {}
	if G.castle(s) < SU.HQ then
		SP.banner(c, "🛡️", "Enigma dos Brasões", "", "#6a4a9a", "#1a0a2a")
		K.label(c, "🔒 O Enigma dos Brasões libera no QG " .. SU.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local gm = d.game
	if gm then
		st.final = nil
	end
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, BOARD + 16), BackgroundTransparency = 1 })
	-- quadro de pergaminho
	local frame = K.frame(row, { Size = UDim2.fromOffset(BOARD + 16, BOARD + 16), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(frame, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#f6ead0"), Color3.fromHex("#d6be8c")) }, frame)
	K.stroke(frame, Color3.fromHex("#5a3a8a"), 3, 0)
	local show = if gm then gm.grid elseif st.final then st.final.sol else nil
	local z = SU.size(if gm then gm.size else (d.last and d.last.size) or 4)
	if show and z then
		local n = z.n
		local GB = 4 -- espaço grosso entre blocos
		local cs = math.floor((BOARD - 8 - GB * (n // z.br - 1)) / n)
		local side = n * cs + GB * (n // z.bc - 1)
		local sideV = n * cs + GB * (n // z.br - 1)
		local ox, oy = math.floor((BOARD + 16 - side) / 2), math.floor((BOARD + 16 - sideV) / 2)
		local lines = K.new("Frame", { Position = UDim2.fromOffset(ox - 1, oy - 1), Size = UDim2.fromOffset(side, sideV), BackgroundColor3 = Color3.fromHex("#5a3a8a") }, frame)
		K.corner(lines, 6)
		local sel = gm and st.sel
		local peerSet: { [number]: boolean } = {}
		if sel then
			for _, j in SU.peers(z, sel) do
				peerSet[j] = true
			end
		end
		-- fundo dos blocos (alternando o tom) e linhas grossas
		for i = 1, n * n do
			local r, cc = (i - 1) // n, (i - 1) % n
			local blk = (r // z.br) + (cc // z.bc)
			local x = ox + cc * cs + (cc // z.bc) * GB
			local y = oy + r * cs + (r // z.br) * GB
			local v = show[i]
			local given = gm and gm.given[i] or false
			local bg = if given then (if blk % 2 == 0 then "#e6dcff" else "#d8cbf5") elseif blk % 2 == 0 then "#fff8e6" else "#efe0bc"
			if sel == i then
				bg = "#ffe48a"
			elseif peerSet[i] then
				bg = "#e8e2ff"
			end
			if gm and gm.wrong == i then
				bg = "#ffb0a0"
			end
			local b = K.new("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(cs - 2, cs - 2), BackgroundColor3 = Color3.fromHex(bg), Text = if v ~= 0 then SU.ICONS[v] else "", TextSize = math.floor(cs * 0.56), AutoButtonColor = gm ~= nil and v == 0 }, frame)
			K.corner(b, 6)
			K.stroke(b, if sel == i then Color3.fromHex("#c08a10") else Color3.fromHex("#b8a070"), if sel == i then 3 else 1, 0)
			if gm and v == 0 then
				b.Activated:Connect(function()
					st.sel = i
					st.msg = nil
					Panels.refresh()
				end)
				K.tag("btn:sudo-" .. i, b)
			end
		end
	else
		K.pad(frame, 14, 14)
		K.list(frame, 8, false, Enum.HorizontalAlignment.Center)
		K.label(frame, "<b>🛡️ Enigma dos Brasões</b>", 19, { TextColor3 = Color3.fromHex("#3a1a5a"), TextXAlignment = Enum.TextXAlignment.Center })
		K.label(frame, "Cada fileira, cada coluna e cada bloco precisa ter todos os brasões, sem repetir.", 13, { TextColor3 = Color3.fromHex("#3a2a1a"), TextXAlignment = Enum.TextXAlignment.Center })
		K.label(frame, "🦅 ⚓ ⭐ 🛡️ ⚔️ 🎖️", 26, { TextXAlignment = Enum.TextXAlignment.Center })
		if d.last then
			K.label(frame, if d.last.win then string.format("Último enigma: %s", string.rep("⭐", d.last.stars or 1)) else "Último enigma: não terminado", 14, { TextColor3 = Color3.fromHex("#5a3a8a"), TextXAlignment = Enum.TextXAlignment.Center })
		end
	end
	-- coluna da direita
	local x2 = BOARD + 28
	local right = K.frame(row, { Position = UDim2.fromOffset(x2, 0), Size = UDim2.new(1, -x2, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 6)
	if gm and z then
		K.label(right, string.format("<b>%s</b>", z.name), 17, { TextColor3 = K.C.gold })
		local hearts = string.rep("❤️", gm.hearts) .. string.rep("🖤", SU.HEARTS - gm.hearts)
		K.label(right, string.format("%s  ·  valendo %s", hearts, string.rep("⭐", SU.stars(gm.hearts))), 16, { TextColor3 = K.C.paper })
		K.label(right, if st.msg then st.msg elseif st.sel then "Agora toque no brasão que vai nessa casa:" else "Toque numa casa vazia do quadro.", 13, { TextColor3 = if st.msg then Color3.fromHex("#ff9a8a") else Color3.fromHex("#fff3c4") })
		-- paleta de brasões com quantos ainda faltam de cada
		local pal = K.frame(right, { Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1 })
		K.list(pal, 6, true)
		for v = 1, z.n do
			local have = 0
			for _, x in gm.grid do
				if x == v then
					have += 1
				end
			end
			local left = z.n - have
			local pb = K.new("TextButton", { LayoutOrder = v, Size = UDim2.fromOffset(52, 60), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = left > 0 and st.sel ~= nil }, pal)
			K.corner(pb, 10)
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(if left > 0 then "#7a5ab8" else "#4a4a4a"), Color3.fromHex(if left > 0 then "#3a2470" else "#2a2a2a")) }, pb)
			K.stroke(pb, Color3.fromHex("#ffd75a"), if st.sel and left > 0 then 2 else 1, if st.sel and left > 0 then 0 else 0.6)
			K.new("TextLabel", { Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Text = SU.ICONS[v], TextSize = 28 }, pb)
			K.new("TextLabel", { Position = UDim2.new(0, 0, 1, -20), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = Color3.fromHex("#fff3c4"), Text = if left > 0 then string.format("faltam %d", left) else "✔" }, pb)
			if left > 0 then
				pb.Activated:Connect(function()
					if st.sel then
						place(st, st.sel, v)
					end
				end)
				K.tag("btn:sudo-v" .. v, pb)
			end
		end
		K.label(right, "<b>⭐ Estrelas pelos corações que sobrarem</b>", 12, { TextColor3 = K.C.khaki })
		for stars = 3, 1, -1 do
			K.label(right, string.format("%s %s", string.rep("⭐", stars), K.rewardText(SU.reward(z, stars, G.castle(s)))), 12, { TextColor3 = K.C.paper })
		end
		local q = K.button(right, "🏳️ Desistir deste enigma", "red", function()
			st.sel, st.msg = nil, nil
			Panels.act("sudoQuit")
		end, { Size = UDim2.new(1, 0, 0, 28), TextSize = 12 })
		K.tag("btn:sudo-quit", q)
	else
		if st.final then
			K.label(right, "<b>💔 Os corações acabaram.</b> No quadro está a solução deste enigma.", 14, { TextColor3 = Color3.fromHex("#ff9a8a") })
		end
		K.label(right, string.format("<b>🏆 Enigmas resolvidos: %d</b> · sem erros: %d", d.solved, d.perfect), 14, { TextColor3 = K.C.gold })
		local free = G.sudokuFree(s)
		local paid = free <= 0
		for _, zz in SU.SIZES do
			local card = K.frame(right, { Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = Color3.new(1, 1, 1) })
			K.corner(card, 10)
			K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex(if zz.id == 4 then "#3a6a4a" else "#5a3a8a"), Color3.fromHex(if zz.id == 4 then "#1a3a22" else "#24143a")) }, card)
			K.stroke(card, K.C.gold, 1.5, 0.2)
			K.new("TextLabel", { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(0.55, -10, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 17, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = zz.name }, card)
			K.new("TextLabel", { Position = UDim2.fromOffset(10, 30), Size = UDim2.new(0.6, -10, 0, 40), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextWrapped = true, RichText = true, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
				Text = string.format("⭐⭐⭐ %s", K.rewardText(SU.reward(zz, 3, G.castle(s)))) }, card)
			local canPay = d.paid < SU.MAX_EXTRA
			if not paid or canPay then
				local bt = K.button(card, if paid then string.format("💎 %d · Jogar", SU.EXTRA_GEMS) else "Jogar", if paid then "gem" else "gold", function()
					st.final, st.sel, st.msg = nil, nil, nil
					Panels.act("sudoNew", { size = zz.id, paid = paid })
				end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(110, 38), TextSize = 14 })
				K.tag("btn:sudo-new" .. zz.id, bt)
				if not paid then
					K.glow(bt)
				end
			end
		end
		if paid and d.paid >= SU.MAX_EXTRA then
			K.label(right, "Volte amanhã para mais enigmas.", 13, { TextColor3 = K.C.khaki })
		end
	end
	K.label(right, string.format("Enigmas grátis hoje: %d/%d · extras: %d/%d (💎 %d cada)", G.sudokuFree(s), SU.FREE_DAY, d.paid, SU.MAX_EXTRA, SU.EXTRA_GEMS), 11, { TextColor3 = K.C.dim })
	K.label(c, "💡 " .. SU.TIPS[(d.solved % #SU.TIPS) + 1], 13, { TextColor3 = K.C.khaki })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in SU.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.solved >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #SU.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#3a2a5a", "#170e26"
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
			Text = string.format("Enigmas: %d/%d", math.min(d.solved, t.n), t.n) }, tc)
		local inner = K.frame(tc, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("sudoTrophy", { i = i })
			end)
			K.tag("btn:sudo-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.solved / t.n, Color3.fromHex("#c8a0ff"), 10)
		end
	end
end

function M.open()
	Panels.open("sudoku", "Enigma dos Brasões", M.panel)
end

return M
