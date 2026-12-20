-- 7x Kingdom — painel do Mosaico Secreto: uma "foto aérea" escondida num quadro de papel quadriculado. Os números
-- da esquerda e de cima dizem os grupos de casas pintadas de cada fileira e coluna (somem quando a fileira está
-- completa). Escolha Pintar ou Marcar vazia e toque nas casas: a casa pintada pula em tinta verde-oliva, a vazia
-- ganha um ✖ e a errada fica com borda vermelha e custa um coração. Quando a foto aparece, ela vira uma fotografia
-- sépia e vai para o álbum de 12 fotos. Tudo é conferido no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local PAPER, PAPER2 = Color3.fromHex("#f4e8c8"), Color3.fromHex("#e2d2a8")
local INK, INK2 = Color3.fromHex("#4a5a2a"), Color3.fromHex("#26341a")
local SEPIA, SEPIA2 = Color3.fromHex("#c9a46a"), Color3.fromHex("#6a4a22")

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function runs(list: { number }): { number }
	local out, k = {}, 0
	for _, v in list do
		if v == 1 then
			k += 1
		elseif k > 0 then
			table.insert(out, k)
			k = 0
		end
	end
	if k > 0 then
		table.insert(out, k)
	end
	if #out == 0 then
		out = { 0 }
	end
	return out
end

local function same(a: { number }, b: { number }): boolean
	if #a ~= #b then
		return false
	end
	for i = 1, #a do
		if a[i] ~= b[i] then
			return false
		end
	end
	return true
end

local function mark(st, i: number)
	local ok, res = SP.claim("mosaicMark", { i = i, fill = st.mode ~= "x" })
	if not ok or type(res) ~= "table" then
		return
	end
	st.pop = i
	if res.wrong then
		sound("bad")
	else
		sound("tab")
	end
	if res.done then
		st.final = { win = res.win, sol = res.sol, pic = res.pic, stars = res.stars, first = res.first }
		if res.win then
			local p = G.Mosaic.pic(res.pic)
			SP.reveal(M.rootFn and M.rootFn(), "🖼️ Foto revelada!", if p then p.ic else "🖼️", string.rep("⭐", res.stars or 1), "#c9a46a")
			sound("fanfare")
		end
	end
	Panels.refresh()
end

-- foto pronta em sépia (quadro miniatura)
local function photo(parent: Instance, sol: { number }, n: number, px: number, pos: UDim2)
	local side = px * n
	local f = K.new("Frame", { Position = pos, Size = UDim2.fromOffset(side + 12, side + 12), BackgroundColor3 = Color3.fromHex("#fbf6e8"), BorderSizePixel = 0 }, parent)
	K.corner(f, 4)
	K.stroke(f, Color3.fromHex("#8a6a3a"), 1, 0.3)
	local img = K.new("Frame", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(side, side), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, f)
	K.new("UIGradient", { Rotation = 35, Color = ColorSequence.new(Color3.fromHex("#e8d2a0"), Color3.fromHex("#bfa06a")) }, img)
	for i = 1, n * n do
		if sol[i] == 1 then
			local r, c = (i - 1) // n, (i - 1) % n
			local px2 = K.new("Frame", { Position = UDim2.fromOffset(c * px, r * px), Size = UDim2.fromOffset(px, px), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, img)
			K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(SEPIA2, Color3.fromHex("#3a2410")) }, px2)
		end
	end
	return f
end

function M.panel(c, s, st)
	local MO = G.Mosaic
	local d = G.mosaicState(s)
	st = st or {}
	if G.castle(s) < MO.HQ then
		SP.banner(c, "🖼️", "Mosaico Secreto", "", "#6a5a2a", "#1e1a0a")
		K.label(c, "🔒 O Mosaico Secreto libera no QG " .. MO.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local gm = d.game
	if gm then
		st.final = nil
	end
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, 318), BackgroundTransparency = 1 })
	local leftW = 0
	if gm then
		local n = gm.size
		local CELL = if n <= 5 then 40 else 28
		local CW, CH = if n <= 5 then 62 else 74, if n <= 5 then 60 else 68
		local side = CELL * n
		leftW = CW + side + 20
		-- prancheta de madeira
		local board = K.frame(row, { Size = UDim2.fromOffset(leftW, CH + side + 20), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(board, 12)
		K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromHex("#8a5a2a"), Color3.fromHex("#4a2a10")) }, board)
		K.stroke(board, Color3.fromHex("#e2b33a"), 2, 0.2)
		local paper = K.new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(CW + side, CH + side), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, board)
		K.corner(paper, 6)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(PAPER, PAPER2) }, paper)
		-- números de cima (colunas) e da esquerda (fileiras); somem quando a linha está completa
		for k = 1, n do
			local col, line = {}, {}
			for j = 1, n do
				col[j] = if gm.grid[(j - 1) * n + k] == 1 then 1 else 0
				line[j] = if gm.grid[(k - 1) * n + j] == 1 then 1 else 0
			end
			local cDone, rDone = same(runs(col), gm.cols[k]), same(runs(line), gm.rows[k])
			local ct = {}
			for _, v in gm.cols[k] do
				table.insert(ct, tostring(v))
			end
			local rt = {}
			for _, v in gm.rows[k] do
				table.insert(rt, tostring(v))
			end
			local band = K.new("Frame", { Position = UDim2.fromOffset(CW + (k - 1) * CELL, 0), Size = UDim2.fromOffset(CELL, CH - 2), BackgroundColor3 = Color3.fromHex("#d8c48e"), BackgroundTransparency = if k % 2 == 0 then 0.35 else 0.75, BorderSizePixel = 0 }, paper)
			K.new("TextLabel", { Size = UDim2.new(1, 0, 1, -2), BackgroundTransparency = 1, Font = K.HEAD, TextSize = if n <= 5 then 16 else 13, TextYAlignment = Enum.TextYAlignment.Bottom,
				TextColor3 = if cDone then Color3.fromHex("#a89a78") else Color3.fromHex("#2a2010"), Text = table.concat(ct, "\n") }, band)
			local rband = K.new("Frame", { Position = UDim2.fromOffset(0, CH + (k - 1) * CELL), Size = UDim2.fromOffset(CW - 2, CELL), BackgroundColor3 = Color3.fromHex("#d8c48e"), BackgroundTransparency = if k % 2 == 0 then 0.35 else 0.75, BorderSizePixel = 0 }, paper)
			K.new("TextLabel", { Size = UDim2.new(1, -6, 1, 0), BackgroundTransparency = 1, Font = K.HEAD, TextSize = if n <= 5 then 16 else 13, TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = if rDone then Color3.fromHex("#a89a78") else Color3.fromHex("#2a2010"), Text = table.concat(rt, "  ") }, rband)
		end
		-- casas
		local grid = K.new("Frame", { Position = UDim2.fromOffset(CW, CH), Size = UDim2.fromOffset(side, side), BackgroundColor3 = Color3.fromHex("#fffaf0"), BorderSizePixel = 0 }, paper)
		K.stroke(grid, Color3.fromHex("#2a2010"), 2, 0)
		for i = 1, n * n do
			local r, cc = (i - 1) // n, (i - 1) % n
			local x, y = cc * CELL, r * CELL
			local v = gm.grid[i]
			local bad = gm.bad ~= nil and gm.bad[tostring(i)] == true
			if v == 1 then
				local f = K.new("Frame", { Position = UDim2.fromOffset(x + 1, y + 1), Size = UDim2.fromOffset(CELL - 2, CELL - 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, grid)
				K.corner(f, 3)
				K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(INK, INK2) }, f)
				if bad then
					K.stroke(f, Color3.fromHex("#ff4a3a"), if gm.wrong == i then 3 else 2, 0)
				end
				if st.pop == i then
					K.pop(f, 0.25, 0.3)
				end
			elseif v == 2 then
				local f = K.new("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CELL, CELL), BackgroundTransparency = 1, Font = K.HEAD, TextSize = CELL * 0.6,
					TextColor3 = if bad then Color3.fromHex("#ff4a3a") else Color3.fromHex("#9a8a6a"), Text = "✖" }, grid)
				if st.pop == i then
					K.pop(f, 0.25, 0.3)
				end
			else
				local b = K.new("TextButton", { Position = UDim2.fromOffset(x + 1, y + 1), Size = UDim2.fromOffset(CELL - 2, CELL - 2), BackgroundColor3 = Color3.fromHex("#fffaf0"), BackgroundTransparency = 0.2, BorderSizePixel = 0, AutoButtonColor = true, Text = "" }, grid)
				b.Activated:Connect(function()
					mark(st, i)
				end)
				K.tag("btn:mosaic-" .. i, b)
			end
		end
		-- linhas finas e grossas a cada 5 (no 8×8 a cada 4)
		local thick = if n <= 5 then 5 else 4
		for k = 1, n - 1 do
			local w = if k % thick == 0 then 2 else 1
			local col = if k % thick == 0 then Color3.fromHex("#2a2010") else Color3.fromHex("#b8a47a")
			K.new("Frame", { Position = UDim2.fromOffset(k * CELL - w // 2, 0), Size = UDim2.fromOffset(w, side), BackgroundColor3 = col, BorderSizePixel = 0 }, grid)
			K.new("Frame", { Position = UDim2.fromOffset(0, k * CELL - w // 2), Size = UDim2.fromOffset(side, w), BackgroundColor3 = col, BorderSizePixel = 0 }, grid)
		end
	else
		-- foto pronta (última revelada) ou um exemplo
		local sol, n, pid = nil, 8, "tank"
		local fin = st.final or d.last
		if fin and fin.sol then
			sol, n, pid = fin.sol, fin.size or (if #fin.sol == 25 then 5 else 8), fin.pic or pid
		end
		if not sol then
			sol = MO.grid(MO.pic("tank"), 0, false)
		end
		local px = if n <= 5 then 44 else 28
		leftW = px * n + 32
		local fr = photo(row, sol, n, px, UDim2.fromOffset(4, 4))
		fr.Rotation = -3
		local p = MO.pic(pid)
		if fin and fin.sol and p then
			K.new("TextLabel", { Position = UDim2.fromOffset(0, px * n + 22), Size = UDim2.fromOffset(leftW, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextColor3 = K.C.gold, Text = p.ic .. " " .. p.name }, row)
		elseif not (fin and fin.sol) then
			K.new("TextLabel", { Position = UDim2.fromOffset(0, px * n + 22), Size = UDim2.fromOffset(leftW, 24), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.khaki, Text = "Exemplo: foto revelada" }, row)
		end
	end
	st.pop = nil
	-- coluna da direita
	local x2 = leftW + 12
	local right = K.frame(row, { Position = UDim2.fromOffset(x2, 0), Size = UDim2.new(1, -x2, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 5)
	if gm then
		local hearts = string.rep("❤️", math.max(0, gm.hearts)) .. string.rep("🖤", MO.HEARTS - math.max(0, gm.hearts))
		local hb = K.frame(right, { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromHex("#2a1a14") })
		K.corner(hb, 10)
		K.stroke(hb, K.C.gold, 1.2, 0.3)
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 24, TextColor3 = K.C.paper, Text = hearts }, hb)
		-- modo: pintar ou marcar vazia
		local modes = K.frame(right, { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 })
		local paint = st.mode ~= "x"
		local b1 = K.button(modes, "🖌️ Pintar", if paint then "green" else "ghost", function()
			st.mode = "paint"
			Panels.refresh()
		end, { Size = UDim2.new(0.5, -3, 1, 0), TextSize = 14 })
		K.tag("btn:mosaic-paint", b1)
		local b2 = K.button(modes, "✖ Marcar vazia", if paint then "ghost" else "red", function()
			st.mode = "x"
			Panels.refresh()
		end, { Size = UDim2.new(0.5, -3, 1, 0), Position = UDim2.new(0.5, 3, 0, 0), TextSize = 14 })
		K.tag("btn:mosaic-x", b2)
		if paint then
			K.glow(b1)
		end
		K.label(right, if paint then "Toque nas casas que fazem parte da foto." else "Toque nas casas que ficam vazias.", 13, { TextColor3 = Color3.fromHex("#fff3c4") })
		K.label(right, "Cada erro custa um coração e revela a casa. Sem corações, a foto se perde.", 12, { TextColor3 = K.C.khaki })
		local z = MO.size(gm.size)
		if z then
			for stars = 3, 1, -1 do
				K.label(right, string.format("%s %s · %s", string.rep("⭐", stars), string.rep("❤️", stars), K.rewardText(MO.reward(z, stars, G.castle(s)))), 12, { TextColor3 = K.C.paper })
			end
		end
		local q = K.button(right, "🏳️ Desistir deste mosaico", "red", function()
			Panels.act("mosaicQuit")
		end, { Size = UDim2.new(1, 0, 0, 28), TextSize = 12 })
		K.tag("btn:mosaic-quit", q)
	else
		if st.final then
			if st.final.win then
				K.label(right, string.format("<b>🎉 Foto revelada!</b> %s", string.rep("⭐", st.final.stars or 1)), 16, { TextColor3 = K.C.gold })
				if st.final.first then
					K.label(right, "📸 Foto nova no álbum!", 13, { TextColor3 = Color3.fromHex("#b8f0a0") })
				end
			else
				K.label(right, "<b>😓 Acabaram os corações.</b> A foto era esta.", 14, { TextColor3 = Color3.fromHex("#ffb08a") })
			end
		end
		K.label(right, string.format("<b>🖼️ Fotos reveladas: %d</b> · álbum: %d/%d", d.solved, G.mosaicAlbumCount(s), #MO.PICS), 13, { TextColor3 = K.C.gold })
		local free = G.mosaicFree(s)
		local paid = free <= 0
		if not paid or d.paid < MO.MAX_EXTRA then
			for _, z in MO.SIZES do
				local label = if paid then string.format("💎 %d · Começar: %s", MO.EXTRA_GEMS, z.name) else string.format("🖼️ Começar: %s", z.name)
				local bt = K.button(right, label, if paid then "gem" elseif z.n == 5 then "gold" else "green", function()
					st.final = nil
					Panels.act("mosaicNew", { size = z.n, paid = paid })
				end, { Size = UDim2.new(1, 0, 0, 34), TextSize = 14 })
				K.tag("btn:mosaic-new-" .. z.n, bt)
				if not paid and z.n == 5 then
					K.glow(bt)
				end
				K.label(right, string.format("Prêmio com 3 ⭐: %s", K.rewardText(MO.reward(z, 3, G.castle(s)))), 11, { TextColor3 = K.C.paper })
			end
		else
			K.label(right, "Volte amanhã para mais mosaicos.", 13, { TextColor3 = K.C.khaki })
		end
	end
	K.label(right, string.format("Mosaicos grátis hoje: %d/%d · extras: %d/%d (💎 %d cada)", G.mosaicFree(s), MO.FREE_DAY, d.paid, MO.MAX_EXTRA, MO.EXTRA_GEMS), 11, { TextColor3 = K.C.dim })
	K.label(c, "💡 " .. MO.TIPS[(d.solved % #MO.TIPS) + 1], 13, { TextColor3 = K.C.khaki })
	-- álbum de fotos secretas
	K.label(c, string.format("<b>📸 Álbum de fotos secretas</b> · %d/%d · prêmio: %s", G.mosaicAlbumCount(s), #MO.PICS, K.rewardText(MO.ALBUM_REW)), 14, { TextColor3 = K.C.gold })
	local alb = K.frame(c, { Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1 })
	K.list(alb, 4, true, Enum.HorizontalAlignment.Center)
	for i, p in MO.PICS do
		local got = d.album[p.id] == true
		local card = K.frame(alb, { LayoutOrder = i, Size = UDim2.new(1 / #MO.PICS, -4, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(card, 6)
		K.new("UIGradient", { Rotation = 90, Color = if got then ColorSequence.new(SEPIA, SEPIA2) else ColorSequence.new(Color3.fromHex("#3a3a3a"), Color3.fromHex("#1a1a1a")) }, card)
		K.stroke(card, if got then K.C.gold else Color3.fromHex("#555555"), 1, 0.2)
		K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, TextSize = 24, Font = K.HEAD, TextColor3 = Color3.fromHex("#888888"), Text = if got then p.ic else "?" }, card)
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 10, TextScaled = true, TextColor3 = if got then K.C.paper else Color3.fromHex("#888888"), Text = if got then p.name else (if p.n == 5 then "5×5" else "8×8") }, card)
	end
	if not d.albumDone and G.mosaicAlbumCount(s) >= #MO.PICS then
		local ab = K.button(c, "📸 Pegar o prêmio do álbum", "green", function()
			SP.claim("mosaicAlbum", {})
		end, { Size = UDim2.new(1, 0, 0, 34), TextSize = 14 })
		K.tag("btn:mosaic-album", ab)
		K.glow(ab)
	elseif d.albumDone then
		K.label(c, "✔ Prêmio do álbum pego", 13, { TextColor3 = Color3.fromHex("#b8f0a0") })
	end
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in MO.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.solved >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #MO.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#5a4a1a", "#1e180a"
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
			Text = string.format("Fotos: %d/%d", math.min(d.solved, t.n), t.n) }, tc)
		local inner = K.frame(tc, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("mosaicTrophy", { i = i })
			end)
			K.tag("btn:mosaic-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.solved / t.n, SEPIA, 10)
		end
	end
end

function M.open()
	Panels.open("mosaic", "Mosaico Secreto", M.panel)
end

return M
