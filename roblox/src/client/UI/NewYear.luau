-- 7x Kingdom — painel do Réveillon do Reino: soltar o foguete do dia (o prêmio é sorteado no servidor),
-- os 3 baús da virada com barra de progresso e as chances de cada foguete.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}

function M.panel(c, s)
	local NY = G.NewYear
	local on = G.nyOn()
	local yr = G.nyYear()
	local status = on and string.format("Feliz %d! Fogos sobre a sua base até 3 de janeiro", yr) or "Volta de 30 de dezembro a 3 de janeiro"
	SP.banner(c, "🎆", "Réveillon do Reino", status, "#3a2a8a", "#120a3a")
	if G.castle(s) < NY.HQ then
		K.label(c, "🔒 O Réveillon libera no QG " .. NY.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local d = G.nyState(s)
	local left = G.nyLeft(s)
	local row = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50) })
	K.list(row, 10, true)
	local b = K.button(row, string.format("🚀 Soltar foguete  (%d/%d hoje)", d.n, NY.DAY_MAX), "gold", function()
		Panels.act("nyLaunch")
	end, { TextSize = 18 })
	K.tag("btn:ny-launch", b)
	if not on then
		K.disable(b, "Fora da época")
	elseif left <= 0 then
		K.disable(b, "Foguetes de hoje soltos · volte amanhã")
	else
		K.glow(b)
	end
	K.label(row, string.format("🎇 Foguetes no evento: <b>%d</b>", d.total), 15, { Size = UDim2.fromOffset(240, 44), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center })
	-- baús da virada
	local chests = K.frame(c, { Size = UDim2.new(1, 0, 0, 150), BackgroundTransparency = 1 })
	K.list(chests, 10, true, Enum.HorizontalAlignment.Center)
	for i, ch in NY.CHESTS do
		local got = d.got[tostring(i)] == true
		local ready = not got and d.total >= ch.n
		local card = K.frame(chests, { LayoutOrder = i, Size = UDim2.new(1 / #NY.CHESTS, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(card, 12)
		local c1, c2 = "#2c2f5e", "#15172e"
		if ready then
			c1, c2 = "#e0a526", "#7a4a08"
		elseif got then
			c1, c2 = "#3f6a3a", "#1d3a1a"
		end
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, card)
		K.stroke(card, ready and Color3.fromHex("#ffe08a") or K.C.gold, ready and 3 or 1.5, 0.1)
		local ic = K.new("TextLabel", { Position = UDim2.new(0, 10, 0, 6), Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1, Text = ch.ic, TextSize = 36 }, card)
		if ready then
			K.pop(ic, 0.3, 0.4)
		end
		K.new("TextLabel", { Position = UDim2.new(0, 62, 0, 8), Size = UDim2.new(1, -68, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = ch.name,
			TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.4 }, card)
		K.new("TextLabel", { Position = UDim2.new(0, 62, 0, 32), Size = UDim2.new(1, -68, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
			Text = string.format("%d foguetes", ch.n) }, card)
		local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 60), Size = UDim2.new(1, -20, 1, -66), BackgroundTransparency = 1 })
		K.list(inner, 6)
		K.label(inner, K.rewardText(ch.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Aberto", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local ob = K.button(inner, "Abrir", "green", function()
				SP.claim("nyChest", { i = i })
			end)
			K.tag("btn:ny-chest-" .. i, ob)
			K.glow(ob)
		else
			K.bar(inner, d.total / ch.n, Color3.fromHex("#c94cd9"), 10)
			K.label(inner, string.format("%d/%d", math.min(d.total, ch.n), ch.n), 12, { TextColor3 = K.C.dim })
		end
	end
	SP.oddsGrid(c, s, NY.LOOT, "Chances de cada foguete")
	K.label(c, string.format("Como funciona: de 30 de dezembro a 3 de janeiro o céu da base enche de fogos. Solte até %d foguetes por dia: cada um traz um prêmio sorteado no servidor e conta para os baús da virada.", NY.DAY_MAX), 13, { TextColor3 = K.C.dim })
end

function M.open()
	Panels.open("newyear", "Réveillon do Reino", M.panel)
end

return M
