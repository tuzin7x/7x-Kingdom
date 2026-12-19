-- 7x Kingdom — Monumento da Vitória na interface: o desenho do monumento subindo etapa por etapa
-- (com andaime na etapa em obra), a barra dos blocos da semana de todos os servidores, os botões de
-- doação e os baús das etapas. O total e os prêmios são do servidor (server/Monument.luau e as ações
-- monuGive/monuClaim). Quando o monumento sobe de etapa, aparece a inauguração na tela inteira.
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))

local M = {}
local BRONZE = Color3.fromHex("#b07a3a")
local MARBLE = Color3.fromHex("#e6dfcc")

local function rewText(rew): string
	local parts = {}
	for _, r in { "gems", "gold", "food", "steel", "oil" } do
		if rew[r] then
			table.insert(parts, U.fmt(rew[r]) .. " " .. (r == "gems" and "💎" or Data.RES_ICON[r]))
		end
	end
	for it, n in rew.items or {} do
		local def = Data.ITEMS[it]
		table.insert(parts, tostring(n) .. "× " .. (def and def.name or it))
	end
	return table.concat(parts, " · ")
end
local function weekLeft(): number
	return (G.weekNum() + 1) * 604800 - 3 * 86400 - G.now()
end

-- desenho do monumento: base em degraus, pedestal com placa, estátua do soldado com a bandeira e a
-- chama eterna. O que ainda não foi construído aparece só em contorno
local function drawing(parent: Instance, stage: number)
	local box = K.new("Frame", { Size = UDim2.new(0, 230, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true }, parent)
	K.corner(box, 10)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#4f6f93"), Color3.fromHex("#d9a066")) }, box)
	K.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = Color3.fromHex("#5d6b3a"), BorderSizePixel = 0 }, box)
	local function piece(x: number, y: number, w: number, h: number, col: Color3, built: boolean, round: boolean?)
		local f = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, x, 1, -y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col, BackgroundTransparency = built and 0 or 0.85, BorderSizePixel = 0 }, box)
		if round then
			K.round(f)
		else
			K.corner(f, 2)
		end
		if not built then
			K.stroke(f, Color3.new(1, 1, 1), 1, 0.45)
		end
		return f
	end
	local function soon(i: number): boolean
		return stage >= i
	end
	-- 1. alicerce em três degraus
	piece(0, 22, 190, 12, MARBLE:Lerp(Color3.new(0, 0, 0), 0.12), soon(1))
	piece(0, 34, 160, 12, MARBLE:Lerp(Color3.new(0, 0, 0), 0.06), soon(1))
	piece(0, 46, 130, 12, MARBLE, soon(1))
	-- 2. pedestal com placa de bronze
	piece(0, 58, 74, 62, MARBLE, soon(2))
	piece(0, 120, 86, 8, MARBLE:Lerp(Color3.new(0, 0, 0), 0.1), soon(2))
	piece(0, 74, 44, 22, BRONZE, soon(2))
	-- 3. estátua: soldado com o braço erguido segurando a bandeira
	piece(-7, 128, 10, 30, BRONZE, soon(3))
	piece(7, 128, 10, 30, BRONZE, soon(3))
	piece(0, 156, 28, 32, BRONZE, soon(3))
	piece(0, 188, 16, 16, BRONZE, soon(3), true)
	piece(0, 201, 22, 6, BRONZE:Lerp(Color3.new(0, 0, 0), 0.2), soon(3))
	piece(-19, 160, 7, 26, BRONZE, soon(3))
	piece(20, 170, 7, 30, BRONZE, soon(3))
	piece(23, 196, 3, 40, Color3.fromHex("#8a8f96"), soon(3))
	local flag = piece(39, 218, 30, 18, Color3.fromHex("#b52a2a"), soon(3))
	if soon(3) then
		TweenService:Create(flag, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromOffset(26, 18), Rotation = -4 }):Play()
	end
	-- 4. chama eterna nas duas tochas aos pés do monumento
	for _, sx in { -82, 82 } do
		piece(sx, 58, 12, 30, Color3.fromHex("#55595f"), soon(4))
		local fire = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, sx, 1, -86), Size = UDim2.fromOffset(28, 30), BackgroundTransparency = 1, Text = "🔥", TextSize = 24, TextTransparency = soon(4) and 0 or 0.75 }, box)
		if soon(4) then
			TweenService:Create(fire, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { TextSize = 28 }):Play()
		end
	end
	-- a etapa em obra ganha um andaime e um guindaste
	if stage < #Data.MONU_STAGES then
		local ys = { 22, 58, 128, 58 }
		local hs = { 36, 70, 110, 40 }
		local y, h = ys[stage + 1], hs[stage + 1]
		for _, sx in { -58, 58 } do
			K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, sx, 1, -y), Size = UDim2.fromOffset(3, h), BackgroundColor3 = Color3.fromHex("#c9a25a"), BorderSizePixel = 0 }, box)
		end
		for j = 0, 2 do
			K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -(y + h * j / 2)), Size = UDim2.fromOffset(119, 3), BackgroundColor3 = Color3.fromHex("#c9a25a"), BorderSizePixel = 0 }, box)
		end
		local crane = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 76, 1, -math.min(y + h, 196)), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Text = "🏗️", TextSize = 30 }, box)
		TweenService:Create(crane, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 6 }):Play()
	else
		local star = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -1), Size = UDim2.fromOffset(200, 20), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextColor3 = Color3.fromHex("#fff3c4"), Text = "★ COMPLETO ★" }, box)
		K.pop(star, 0.2, 0.4)
	end
	return box
end

-- barra dos blocos, com as etapas espaçadas por igual e a barra andando por trechos
local function progress(parent: Instance, total: number)
	local NS = #Data.MONU_STAGES
	local function xAt(i: number): number
		return i / NS
	end
	local prog, prevN, prevX = 0, 0, 0
	for i, sg in Data.MONU_STAGES do
		if total >= sg.n then
			prog = xAt(i)
		else
			prog = prevX + (xAt(i) - prevX) * math.clamp((total - prevN) / (sg.n - prevN), 0, 1)
			break
		end
		prevN, prevX = sg.n, xAt(i)
	end
	local lane = K.frame(parent, { BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 50) })
	local track = K.new("Frame", { Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.fromHex("#14180f") }, lane)
	K.corner(track, 6)
	local fill = K.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, track)
	K.corner(fill, 6)
	K.new("UIGradient", { Color = ColorSequence.new(Color3.fromHex("#c98b3a"), Color3.fromHex("#ffe08a")) }, fill)
	TweenService:Create(fill, TweenInfo.new(0.9, Enum.EasingStyle.Quart), { Size = UDim2.fromScale(prog, 1) }):Play()
	for i, sg in Data.MONU_STAGES do
		local done = total >= sg.n
		local dot = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(xAt(i), i == NS and -14 or 0, 0, 16), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = done and Color3.fromHex("#e9b949") or Color3.fromHex("#3a3f33"), Text = sg.ic, TextSize = 16, ZIndex = 3 }, lane)
		K.round(dot)
		K.stroke(dot, K.C.gold, 1.5, done and 0 or 0.6)
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(xAt(i), i == NS and -14 or 0, 0, 32), Size = UDim2.fromOffset(80, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = done and K.C.gold or K.C.dim, Text = U.fmt(sg.n) }, lane)
	end
end

function M.panel(c, s)
	local d = G.monuState(s)
	local total = G.monuTotal(s)
	local stage = G.monuStage(total)
	local nxt = Data.MONU_STAGES[stage + 1]
	local top = K.card(c, Color3.fromHex("#22262c"))
	K.stroke(top, K.C.gold, 1.5, 0.3)
	local row = K.frame(top, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 250) })
	drawing(row, stage)
	local right = K.frame(row, { Position = UDim2.fromOffset(244, 0), Size = UDim2.new(1, -244, 1, 0), BackgroundTransparency = 1 })
	K.list(right, 6)
	local title = stage > 0 and (Data.MONU_STAGES[stage].ic .. " Etapa " .. stage .. ": " .. Data.MONU_STAGES[stage].name) or "🏗️ Obra começando"
	K.label(right, string.format("<b>%s</b>  ·  todos os servidores  ·  recomeça em %s", title, U.fmtTime(math.max(0, weekLeft()))), 16, { TextColor3 = K.C.gold })
	K.label(right, nxt and string.format("<b>%s</b> blocos assentados · faltam <b>%s</b> para %s %s", U.fmt(total), U.fmt(nxt.n - total), nxt.ic, nxt.name) or string.format("<b>%s</b> blocos · o monumento está completo nesta semana!", U.fmt(total)), 14)
	progress(right, total)
	K.label(right, string.format("<b>Suas doações:</b> %d na semana (mínimo %d para os baús)  ·  hoje %d/%d  ·  cada uma dá +%d 💎", d.n, Data.MONU_MIN, d.today, Data.MONU_DAY, Data.MONU_GIFT_REW.gems), 13, { TextColor3 = d.n >= Data.MONU_MIN and Color3.fromHex("#9be37a") or K.C.khaki })
	local gifts = K.frame(right, { BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 44) })
	local NG = #Data.MONU_GIFT
	for i, g in Data.MONU_GIFT do
		local amt = G.monuGift(s, g.id)
		local can = d.today < Data.MONU_DAY and (s.res[g.id] or 0) >= amt and G.castle(s) >= Data.MONU_HQ
		local b = K.button(gifts, string.format("%s %s", Data.RES_ICON[g.id], U.fmt(amt)), can and "blue" or "ghost", function()
			Panels.act("monuGive", { r = g.id })
		end, { Position = UDim2.new((i - 1) / NG, 3, 0, 0), Size = UDim2.new(1 / NG, -6, 0, 40), TextSize = 14 })
		K.tag("btn:monu-give-" .. g.id, b)
		if not can then
			K.disable(b)
		end
	end
	-- baús das etapas
	local list = K.card(c, Color3.fromHex("#2e3326"))
	K.stroke(list, K.C.gold, 1.2, 0.4)
	K.label(list, "<b>🎁 Baús das etapas</b>  ·  abrem quando o monumento chega na etapa, para quem doou " .. Data.MONU_MIN .. "+ vezes na semana", 15)
	for i, sg in Data.MONU_STAGES do
		local got = d.got[tostring(i)]
		local reached = total >= sg.n
		local can = reached and not got and d.n >= Data.MONU_MIN
		local r = K.frame(list, { Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = Color3.fromHex(reached and "#3a3524" or "#1d2117") })
		K.corner(r, 8)
		K.new("TextLabel", { Position = UDim2.fromOffset(8, 0), Size = UDim2.fromOffset(34, 42), BackgroundTransparency = 1, Text = sg.ic, TextSize = 24 }, r)
		K.new("TextLabel", { Position = UDim2.fromOffset(48, 3), Size = UDim2.new(1, -170, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = reached and K.C.gold or K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("Etapa %d · %s · %s blocos", i, sg.name, U.fmt(sg.n)) }, r)
		K.new("TextLabel", { Position = UDim2.fromOffset(48, 21), Size = UDim2.new(1, -170, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextColor3 = K.C.dim, TextXAlignment = Enum.TextXAlignment.Left, Text = rewText(sg.rew) }, r)
		if can then
			local b = K.button(r, "Abrir", "gold", function()
				Panels.act("monuClaim", { i = i })
			end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(100, 30), TextSize = 13 })
			K.tag("btn:monu-claim-" .. i, b)
			K.pop(b, 0.1, 0.4)
		else
			K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(110, 30), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = got and Color3.fromHex("#9be37a") or K.C.dim, Text = got and "✔ aberto" or (reached and "doe " .. Data.MONU_MIN .. "×" or "🔒") }, r)
		end
	end
	K.label(c, "Doações e blocos contam para todos os servidores. O monumento aparece na praça da Capital, no mapa-múndi, e cresce a cada etapa.", 13, { TextColor3 = K.C.dim })
end

function M.open()
	Panels.open("monu", "Monumento da Vitória", M.panel)
end

-- inauguração da etapa: o ícone sobe com fogos e a faixa com o nome da etapa
function M.unveil(root: Instance?, stage: number?)
	local sg = stage and Data.MONU_STAGES[stage]
	if not root or not sg or root:FindFirstChild("Monumento") then
		return
	end
	local ov = K.new("TextButton", { Name = "Monumento", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#07090c"), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 80 }, root)
	K.tween(ov, 0.3, { BackgroundTransparency = 0.3 })
	local glow = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(320, 320), BackgroundColor3 = Color3.fromHex("#ffd86b"), BackgroundTransparency = 0.6, ZIndex = 81 }, ov)
	K.round(glow)
	K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }) }, glow)
	local ic = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(140, 140), BackgroundTransparency = 1, Text = sg.ic, TextSize = 110, TextTransparency = 1, ZIndex = 83 }, ov)
	TweenService:Create(ic, TweenInfo.new(0.7, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.46), TextTransparency = 0 }):Play()
	-- fogos de artifício
	local cols = { "#ffd86b", "#ff6b6b", "#8fc0ff", "#9be37a", "#ffffff" }
	for burst = 0, 2 do
		local cx, cy = 0.3 + burst * 0.2, 0.25 + (burst % 2) * 0.1
		for i = 1, 14 do
			local sp = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cx, cy), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = Color3.fromHex(cols[(i + burst) % #cols + 1]), BackgroundTransparency = 1, ZIndex = 82 }, ov)
			K.round(sp)
			local a = i / 14 * math.pi * 2
			task.delay(0.3 + burst * 0.45, function()
				sp.BackgroundTransparency = 0
				K.tween(sp, 0.9, { Position = UDim2.new(cx, math.cos(a) * 110, cy, math.sin(a) * 110 + 30), BackgroundTransparency = 1, Size = UDim2.fromOffset(3, 3) }, Enum.EasingStyle.Quad)
			end)
		end
	end
	local name = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromOffset(620, 56), BackgroundColor3 = Color3.fromHex("#1d2117"), BackgroundTransparency = 0.1, Font = K.HEAD, TextSize = 28, TextColor3 = K.C.paper, Text = string.format("Etapa %d · %s", stage, sg.name), ZIndex = 84 }, ov)
	K.corner(name, 10)
	K.stroke(name, K.C.gold, 2.5, 0)
	K.pop(name, 0.9, 0.35)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 30, TextColor3 = Color3.fromHex("#ffe08a"), Text = "MONUMENTO DA VITÓRIA", ZIndex = 84 }, ov)
	local closing = false
	local function close()
		if closing then
			return
		end
		closing = true
		K.tween(ov, 0.25, { BackgroundTransparency = 1 })
		task.delay(0.25, function()
			ov:Destroy()
		end)
	end
	ov.MouseButton1Click:Connect(close)
	task.delay(4.5, close)
	return ov
end

return M
