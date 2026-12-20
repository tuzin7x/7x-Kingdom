-- 7x Kingdom — painel do Boneco de Neve Gigante: à esquerda, uma cena de neve com o boneco desenhado parte por parte
-- (a próxima parte aparece transparente, como um molde); à direita, a etapa atual com a barra de bolas de neve, o botão
-- de jogar uma bola, quantas bolas você tem hoje e como ganhar mais, e a lista das 10 etapas com os prêmios. Quem conta
-- as bolas e entrega os prêmios é o servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local SCENE = 300
local SNOW = Color3.fromHex("#f4f8ff")

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local function ball(parent: Instance, cx: number, cy: number, d: number, col: Color3, transp: number): Frame
	local f = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(d, d), BackgroundColor3 = col, BackgroundTransparency = transp, BorderSizePixel = 0 }, parent)
	K.round(f)
	return f
end

local function bar(parent: Instance, cx: number, cy: number, w: number, h: number, rot: number, col: Color3, transp: number): Frame
	return K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(w, h), Rotation = rot, BackgroundColor3 = col, BackgroundTransparency = transp, BorderSizePixel = 0 }, parent)
end

-- desenha o boneco até a etapa "stage"; a etapa seguinte sai como molde transparente
local function drawSnowman(scene: Frame, stage: number, pop: number?)
	local cx = SCENE / 2
	local parts: { [number]: (number) -> { GuiObject } } = {
		function(tr)
			local b = ball(scene, cx, 236, 124, SNOW, tr)
			K.new("UIGradient", { Rotation = 60, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("#b8cce8")) }, b)
			return { b }
		end,
		function(tr)
			local b = ball(scene, cx, 160, 94, SNOW, tr)
			K.new("UIGradient", { Rotation = 60, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("#b8cce8")) }, b)
			return { b }
		end,
		function(tr)
			local b = ball(scene, cx, 100, 66, SNOW, tr)
			K.new("UIGradient", { Rotation = 60, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("#b8cce8")) }, b)
			return { b }
		end,
		function(tr)
			return { ball(scene, cx - 11, 94, 9, Color3.fromHex("#1a1a1a"), tr), ball(scene, cx + 11, 94, 9, Color3.fromHex("#1a1a1a"), tr) }
		end,
		function(tr)
			return { bar(scene, cx + 12, 104, 24, 7, 8, Color3.fromHex("#ff8a2a"), tr) }
		end,
		function(tr)
			local s1 = bar(scene, cx, 128, 70, 12, 0, Color3.fromHex("#d42a2a"), tr)
			K.corner(s1, 6)
			local s2 = bar(scene, cx + 20, 146, 12, 30, -10, Color3.fromHex("#d42a2a"), tr)
			K.corner(s2, 4)
			local out: { GuiObject } = { s1, s2 }
			for k = -2, 2 do
				table.insert(out, bar(scene, cx + k * 14, 128, 4, 12, 0, Color3.fromHex("#f4f0e0"), math.max(tr, 0.2)))
			end
			return out
		end,
		function(tr)
			local a1 = bar(scene, cx - 66, 140, 56, 6, 25, Color3.fromHex("#6a4a2a"), tr)
			local a2 = bar(scene, cx + 66, 140, 56, 6, -25, Color3.fromHex("#6a4a2a"), tr)
			local f1 = bar(scene, cx - 88, 124, 16, 4, -30, Color3.fromHex("#6a4a2a"), tr)
			local f2 = bar(scene, cx + 88, 124, 16, 4, 30, Color3.fromHex("#6a4a2a"), tr)
			return { a1, a2, f1, f2 }
		end,
		function(tr)
			local out: { GuiObject } = {}
			for k = 0, 2 do
				table.insert(out, ball(scene, cx, 150 + k * 18, 10, Color3.fromHex("#2a2a2a"), tr))
			end
			return out
		end,
		function(tr)
			local brim = bar(scene, cx, 72, 74, 9, 0, Color3.fromHex("#1e2a1a"), tr)
			K.corner(brim, 4)
			local top = bar(scene, cx, 50, 48, 40, 0, Color3.fromHex("#2a3a22"), tr)
			K.corner(top, 4)
			local band = bar(scene, cx, 64, 48, 8, 0, Color3.fromHex("#b8202a"), tr)
			local star = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, 48), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1, Text = "⭐", TextSize = 22, TextTransparency = tr }, scene)
			return { brim, top, band, star }
		end,
		function(tr)
			local out: { GuiObject } = {}
			local cols = { "#ff4a4a", "#ffd84a", "#4ad96a", "#4aa8ff", "#ff7ae0" }
			for k = 0, 13 do
				local a = math.pi * 0.15 + k / 13 * math.pi * 0.7
				local x = cx + math.cos(a + math.pi / 2) * -78
				local y = 120 + math.sin(a) * 40 + k * 7
				table.insert(out, ball(scene, x + (k - 6.5) * 3, y, 10, Color3.fromHex(cols[(k % #cols) + 1]), tr))
			end
			return out
		end,
	}
	for i, fn in parts do
		if i <= stage then
			local objs = fn(0)
			if pop == i then
				for _, o in objs do
					K.pop(o, 0.4, 0.45)
				end
			end
		elseif i == stage + 1 then
			fn(0.78)
		end
	end
end

function M.panel(c, s, st)
	st = st or {}
	local SN = G.Snowman
	if not G.xmasOn() then
		SP.banner(c, "⛄", "Boneco de Neve Gigante", "", "#4a7ab8", "#14243a")
		K.label(c, "O Boneco de Neve Gigante aparece na Trégua de Natal (15/12 a 6/1).", 15, { TextColor3 = K.C.khaki })
		return
	end
	if G.castle(s) < SN.HQ then
		SP.banner(c, "⛄", "Boneco de Neve Gigante", "", "#4a7ab8", "#14243a")
		K.label(c, "🔒 O Boneco de Neve libera no QG " .. SN.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local d = G.snowState(s)
	local left = G.snowLeft(s)
	local done = d.stage >= #SN.STAGES
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, SCENE + 8), BackgroundTransparency = 1 })
	-- cena de neve
	local scene = K.frame(row, { Size = UDim2.fromOffset(SCENE, SCENE), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true })
	K.corner(scene, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#2a4a8a"), Color3.fromHex("#8ab0e0")) }, scene)
	K.stroke(scene, K.C.gold, 2, 0.1)
	local rng = 7
	for _ = 1, 34 do
		rng = (rng * 1103515245 + 12345) % 2147483648
		local x = rng % SCENE
		rng = (rng * 1103515245 + 12345) % 2147483648
		local y = rng % (SCENE - 60)
		ball(scene, x, y, 3 + (x % 4), Color3.new(1, 1, 1), 0.25)
	end
	local ground = K.new("Frame", { Position = UDim2.new(0, -20, 1, -64), Size = UDim2.new(1, 40, 0, 120), BackgroundColor3 = SNOW, BorderSizePixel = 0 }, scene)
	K.corner(ground, 60)
	K.new("TextLabel", { Position = UDim2.fromOffset(14, SCENE - 52), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Text = "🎄", TextSize = 34 }, scene)
	K.new("TextLabel", { Position = UDim2.fromOffset(SCENE - 50, SCENE - 46), Size = UDim2.fromOffset(36, 36), BackgroundTransparency = 1, Text = "🎁", TextSize = 28 }, scene)
	drawSnowman(scene, d.stage, st.pop)
	st.pop = nil
	if done then
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 24, TextColor3 = Color3.fromHex("#ffe08a"), TextStrokeTransparency = 0.3, Text = "Pronto! 🎉" }, scene)
	end
	-- lado direito
	local x2 = SCENE + 14
	local right = K.frame(row, { Position = UDim2.fromOffset(x2, 0), Size = UDim2.new(1, -x2, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 6)
	K.label(right, "<b>⛄ Boneco de Neve Gigante</b>", 20, { TextColor3 = K.C.gold })
	if done then
		K.label(right, "✔ O boneco de neve está pronto e enfeita a sua cidade até 6/1. Feliz Natal!", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
	else
		local stage = SN.STAGES[d.stage + 1]
		K.label(right, string.format("%s Etapa %d/%d: %s", stage.ic, d.stage + 1, #SN.STAGES, stage.name), 16, { TextColor3 = K.C.paper })
		K.bar(right, d.prog / stage.cost, Color3.fromHex("#9ad0ff"), 14)
		K.label(right, string.format("❄️ %d/%d bolas de neve nesta etapa · prêmio: %s", d.prog, stage.cost, K.rewardText(stage.rew)), 13, { TextColor3 = Color3.fromHex("#d8ecff") })
		local b = K.button(right, if left > 0 then string.format("❄️ Jogar bola de neve (%d)", left) else "❄️ Sem bolas de neve agora", if left > 0 then "blue" else "ghost", function()
			if left <= 0 then
				return
			end
			local ok, res = SP.claim("snowAdd")
			if ok and type(res) == "table" then
				if res.done then
					st.pop = res.stage
					local stg = SN.STAGES[res.stage]
					SP.reveal(M.rootFn and M.rootFn(), "⛄ Etapa completa!", stg and stg.ic or "⛄", stg and stg.name or "", "#9ad0ff")
					sound("fanfare")
				else
					sound("build")
				end
			end
			Panels.refresh()
		end)
		K.tag("btn:snow-add", b)
		if left > 0 then
			K.glow(b)
		end
	end
	K.label(right, string.format("Bolas de neve hoje: %d usadas de %d ganhas", d.used, G.snowEarned(s)), 13, { TextColor3 = K.C.paper })
	K.label(right, string.format("Como ganhar: %d grátis por dia + 1 por minijogo diferente jogado hoje (até %d). Minijogos de hoje: %d.", SN.FREE, SN.MAX_GAMES, G.snowGames(s)), 12, { TextColor3 = K.C.khaki })
	-- lista das etapas (largura toda, duas colunas)
	local list = K.frame(c, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 26), CellPadding = UDim2.fromOffset(8, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	for i, stg in SN.STAGES do
		local here = i == d.stage + 1
		local col = if i <= d.stage then Color3.fromHex("#b8f0a0") elseif here then Color3.fromHex("#ffe08a") else K.C.dim
		local cell = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = if here then Color3.fromHex("#2a3a5a") else Color3.fromHex("#18202e"), BackgroundTransparency = 0.2 }, list)
		K.corner(cell, 8)
		K.new("TextLabel", { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0, 48, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = col, TextXAlignment = Enum.TextXAlignment.Left,
			Text = (if i <= d.stage then "✔ " elseif here then "▶ " else "· ") .. stg.ic }, cell)
		K.new("TextLabel", { Position = UDim2.fromOffset(54, 0), Size = UDim2.new(0.5, -54, 1, 0), BackgroundTransparency = 1, Font = if here then K.BOLD else K.BODY, TextSize = 13, TextColor3 = col, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = stg.name }, cell)
		K.new("TextLabel", { Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.5, -8, 1, 0), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextColor3 = col, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true, Text = K.rewardText(stg.rew) }, cell)
	end
end

function M.open()
	Panels.open("snow", "Boneco de Neve Gigante", M.panel)
end

return M
