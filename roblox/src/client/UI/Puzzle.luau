-- 7x Kingdom — painel do Quebra-Cabeça do Cartógrafo: tabuleiro 3×3 de pergaminho com as peças do mapa (peça no
-- lugar certo fica com borda verde), figura pronta para comparar, contador de movimentos, metas de estrelas, botão de
-- desistir, resultado do último mapa e troféus. O embaralhamento e cada movimento são conferidos no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local CS = 78 -- tamanho da peça

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function move(i: number)
	local ok, res = SP.claim("puzzleMove", { i = i })
	if not ok or type(res) ~= "table" then
		return
	end
	if res.done and res.win then
		local stars = string.rep("⭐", res.stars or 1)
		SP.reveal(M.rootFn and M.rootFn(), "🧩 Mapa montado!", "🗺️", string.format("%s · %d movimentos", stars, res.moves), "#e9c46a")
		sound("fanfare")
	end
end

-- figura pequena (3×3) de um mapa
local function mini(parent: Instance, pic, size: number)
	local f = K.frame(parent, { Size = UDim2.fromOffset(size * 3 + 8, size * 3 + 8), BackgroundColor3 = Color3.fromHex("#e9dcb8") })
	K.corner(f, 8)
	K.stroke(f, Color3.fromHex("#7a5a2a"), 2, 0)
	for i = 1, 9 do
		local r, c2 = (i - 1) // 3, (i - 1) % 3
		K.new("TextLabel", { Position = UDim2.fromOffset(4 + c2 * size, 4 + r * size), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Text = pic.tiles[i], TextSize = math.floor(size * 0.7) }, f)
	end
	return f
end

function M.panel(c, s, _st)
	local PZ = G.Puzzle
	local d = G.puzzleState(s)
	if G.castle(s) < PZ.HQ then
		SP.banner(c, "🧩", "Quebra-Cabeça do Cartógrafo", "", "#b08a4a", "#2a1a0a")
		K.label(c, "🔒 O Quebra-Cabeça do Cartógrafo libera no QG " .. PZ.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local pic = PZ.PICS[d.pic] or PZ.PICS[1]
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, 276), BackgroundTransparency = 1 })
	-- tabuleiro de pergaminho
	local BS = CS * 3 + 6 * 2 + 16
	local board = K.frame(row, { Size = UDim2.fromOffset(BS, 276), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(board, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#f3e6c4"), Color3.fromHex("#c8b088")) }, board)
	K.stroke(board, Color3.fromHex("#6a4a1a"), 3, 0)
	local b = d.board
	if b then
		local e = table.find(b, 0) :: number
		local nb = PZ.neighbors(e)
		local top = math.floor((276 - (CS * 3 + 12)) / 2)
		for i = 1, 9 do
			local v = b[i]
			local r, c2 = (i - 1) // 3, (i - 1) % 3
			local x, y = 8 + c2 * (CS + 6), top + r * (CS + 6)
			if v == 0 then
				local hole = K.new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CS, CS), BackgroundColor3 = Color3.fromHex("#5a4020"), BackgroundTransparency = 0.6 }, board)
				K.corner(hole, 10)
			else
				local ok = v == i
				local canMove = table.find(nb, i) ~= nil
				local t = K.new("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CS, CS), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = canMove }, board)
				K.corner(t, 10)
				K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(if canMove then "#fff6dc" else "#f0e2bc"), Color3.fromHex(if canMove then "#e2c98e" else "#d0b888")) }, t)
				K.stroke(t, if ok then Color3.fromHex("#3aa85a") elseif canMove then Color3.fromHex("#e9b949") else Color3.fromHex("#8a6a3a"), if ok or canMove then 3 else 1.5, 0)
				K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = pic.tiles[v], TextSize = 44 }, t)
				K.new("TextLabel", { Position = UDim2.fromOffset(5, 3), Size = UDim2.fromOffset(18, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#6a4a1a"), Text = tostring(v), TextXAlignment = Enum.TextXAlignment.Left }, t)
				t.Activated:Connect(function()
					if canMove then
						move(i)
					end
				end)
				K.tag("btn:puzzle-" .. i, t)
			end
		end
	else
		K.pad(board, 12, 12)
		K.list(board, 8, false, Enum.HorizontalAlignment.Center)
		K.label(board, "<b>🗺️ Mapa rasgado</b>", 18, { TextColor3 = Color3.fromHex("#4a2a0a"), TextXAlignment = Enum.TextXAlignment.Center })
		local last = d.last
		if last then
			local lp = PZ.PICS[last.pic] or PZ.PICS[1]
			mini(board, lp, 34)
			K.label(board, if last.win then string.format("%s %s · %d movimentos", string.rep("⭐", last.stars), lp.name, last.moves) else string.format("Mapa não terminado: %s", lp.name), 13, { TextColor3 = Color3.fromHex("#4a2a0a"), TextXAlignment = Enum.TextXAlignment.Center })
		else
			K.label(board, "Deslize as peças até montar a figura. Peça no lugar certo fica com borda verde.", 13, { TextColor3 = Color3.fromHex("#4a2a0a"), TextXAlignment = Enum.TextXAlignment.Center })
		end
		local free = G.puzzleFree(s)
		if free > 0 then
			local nbt = K.button(board, string.format("🧩 Novo mapa (%d grátis)", free), "gold", function()
				Panels.act("puzzleNew")
			end, { Size = UDim2.new(1, 0, 0, 40) })
			K.tag("btn:puzzle-new", nbt)
			K.glow(nbt)
		elseif d.paid < PZ.MAX_EXTRA then
			local nbt = K.button(board, string.format("💎 %d · Mapa extra (%d/%d)", PZ.EXTRA_GEMS, d.paid, PZ.MAX_EXTRA), "gem", function()
				Panels.act("puzzleNew", { paid = true })
			end, { Size = UDim2.new(1, 0, 0, 40), TextSize = 13 })
			K.tag("btn:puzzle-new", nbt)
		else
			K.label(board, "Volte amanhã para mais mapas.", 13, { TextColor3 = Color3.fromHex("#4a2a0a") })
		end
	end
	-- coluna da direita
	local right = K.frame(row, { Position = UDim2.fromOffset(BS + 12, 0), Size = UDim2.new(1, -BS - 12, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 6)
	if b then
		local top = K.frame(right, { Size = UDim2.new(1, 0, 0, 116), BackgroundTransparency = 1 })
		local mf = mini(top, pic, 34)
		mf.Position = UDim2.fromOffset(0, 2)
		local info = K.frame(top, { Position = UDim2.fromOffset(120, 0), Size = UDim2.new(1, -120, 1, 0), BackgroundTransparency = 1 })
		K.list(info, 4)
		K.label(info, "<b>" .. pic.name .. "</b>", 17, { TextColor3 = K.C.gold })
		K.label(info, string.format("👣 Movimentos: <b>%d</b>", d.moves), 15, { TextColor3 = K.C.paper })
		K.label(info, string.format("✅ Peças no lugar: %d/8", PZ.inPlace(b)), 13, { TextColor3 = Color3.fromHex("#b8f0a0") })
		local ti = PZ.tier(d.moves)
		K.label(info, string.format("Agora valendo: %s", string.rep("⭐", PZ.TIERS[ti].stars)), 13, { TextColor3 = K.C.khaki })
	else
		K.label(right, if d.best > 0 then string.format("<b>🏆 Mapas montados: %d</b> · recorde: %d movimentos", d.solved, d.best) else string.format("<b>🏆 Mapas montados: %d</b>", d.solved), 15, { TextColor3 = K.C.gold })
	end
	K.label(right, "<b>⭐ Estrelas por movimentos</b>", 13, { TextColor3 = K.C.khaki })
	for i, t in PZ.TIERS do
		K.label(right, string.format("%s %s (até %d movimentos): %s", string.rep("⭐", t.stars), t.name, t.max, K.rewardText(G.puzzleReward(s, i))), 12, { TextColor3 = K.C.paper })
	end
	if b then
		local q = K.button(right, "🏳️ Desistir deste mapa", "red", function()
			Panels.act("puzzleQuit")
		end, { Size = UDim2.new(1, 0, 0, 30), TextSize = 12 })
		K.tag("btn:puzzle-quit", q)
	end
	K.label(right, string.format("Mapas grátis hoje: %d/%d · extras: %d/%d (💎 %d cada)", G.puzzleFree(s), PZ.FREE_DAY, d.paid, PZ.MAX_EXTRA, PZ.EXTRA_GEMS), 11, { TextColor3 = K.C.dim })
	K.label(c, "Dica: monte primeiro a fileira de cima, depois a do meio; as duas últimas peças se acertam girando em volta da casa vazia.", 13, { TextColor3 = K.C.khaki })
	-- troféus
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in PZ.TROPHIES do
		local got = d.tro[tostring(i)] == true
		local ready = not got and d.solved >= t.n
		local tc = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #PZ.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(tc, 12)
		local c1, c2 = "#4a3a1a", "#1e160a"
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
			Text = string.format("Mapas: %d/%d", math.min(d.solved, t.n), t.n) }, tc)
		local inner = K.frame(tc, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("puzzleTrophy", { i = i })
			end)
			K.tag("btn:puzzle-trophy-" .. i, tb)
			K.glow(tb)
		else
			K.bar(inner, d.solved / t.n, Color3.fromHex("#ffd75a"), 10)
		end
	end
end

function M.open()
	Panels.open("puzzle", "Quebra-Cabeça do Cartógrafo", M.panel)
end

return M
