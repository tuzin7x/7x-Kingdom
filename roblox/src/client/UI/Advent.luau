-- 7x Kingdom — painel do Calendário do Advento: 24 janelinhas (8 × 3) como num calendário de Natal de papelão.
-- A janela do dia brilha e abre de graça; as dos dias que passaram abrem por diamantes; as do futuro ficam trancadas;
-- as abertas mostram o prêmio. Embaixo, a barra das 24 janelas e o bônus da Estrela do Advento. Quem confere o dia e
-- entrega os prêmios é o servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end

local RED, GREEN, GOLDC = "#a8282c", "#2e6b3a", "#e9b949"

local function door(grid: Instance, s: any, n: number, st: any)
	local AD = G.Advent
	local state = G.adventDoor(s, n)
	local info = AD.DOORS[n]
	local big = n % 6 == 0
	local base = if state == "open" then "#24352a" elseif state == "today" then RED elseif state == "late" then "#5a2a2c" else "#262a33"
	local cell = K.new("TextButton", { LayoutOrder = n, Text = "", AutoButtonColor = state == "today" or state == "late", BackgroundColor3 = K.hex(base) }, grid)
	K.corner(cell, 10)
	K.shade(cell, K.hex(base), 0.12, 0.18, 90)
	K.stroke(cell, if state == "today" then K.C.gold elseif big then K.hex(GOLDC) else K.hex("#0e1116"), if state == "today" then 3 else 1.5, if state == "locked" then 0.4 else 0.05)
	K.tag("btn:advent-" .. n, cell)
	-- número da janela no canto
	K.new("TextLabel", { Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(34, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = if big then 20 else 18, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = if state == "locked" then K.C.dim else K.hex("#ffe9b0"), TextStrokeTransparency = 0.5, Text = tostring(n) }, cell)
	if state == "open" then
		K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 16), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Text = info.ic, TextSize = 28 }, cell)
		K.new("TextLabel", { Position = UDim2.new(1, -24, 0, 2), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.hex("#8ee07a"), Text = "✔" }, cell)
		K.new("TextLabel", { Position = UDim2.new(0, 4, 1, -24), Size = UDim2.new(1, -8, 0, 20), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, RichText = true, TextScaled = false,
			TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = K.hex("#d8f0d0"), Text = K.rewardText(info.rew) }, cell)
	elseif state == "today" then
		K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 14), Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Text = "🎁", TextSize = 32 }, cell)
		K.new("TextLabel", { Position = UDim2.new(0, 0, 1, -24), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.hex("#ffe08a"), Text = "Abrir!" }, cell)
		K.glow(cell)
	elseif state == "late" then
		K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 16), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "🎁", TextSize = 26, TextTransparency = 0.35 }, cell)
		K.new("TextLabel", { Position = UDim2.new(0, 0, 1, -24), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = K.hex("#9ad8ff"), Text = "💎 " .. AD.LATE }, cell)
	else
		K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 18), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "🔒", TextSize = 22, TextTransparency = 0.3 }, cell)
		K.new("TextLabel", { Position = UDim2.new(0, 0, 1, -24), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextColor3 = K.C.dim, Text = string.format("%d/12", n) }, cell)
	end
	if st.pop == n then
		K.pop(cell, 0.6, 0.35)
	end
	if state == "today" or state == "late" then
		cell.MouseButton1Click:Connect(function()
			local ok, res = SP.claim("adventOpen", { n = n })
			if ok and type(res) == "table" then
				st.pop = n
				SP.reveal(M.rootFn and M.rootFn(), string.format("🎄 Janela %d", n), info.ic, info.name, GOLDC)
				sound(if res.star then "fanfare" else "coin")
			end
			Panels.refresh()
		end)
	end
end

function M.panel(c, s, st)
	st = st or {}
	local AD = G.Advent
	if not G.adventOn() then
		SP.banner(c, "🎄", "Calendário do Advento", "", RED, "#2a1012")
		K.label(c, "O Calendário do Advento aparece de 1 a 31 de dezembro.", 15, { TextColor3 = K.C.khaki })
		return
	end
	if G.castle(s) < AD.HQ then
		SP.banner(c, "🎄", "Calendário do Advento", "", RED, "#2a1012")
		K.label(c, "🔒 O Calendário do Advento libera no QG " .. AD.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	local count = G.adventCount(s)
	local d = G.adventState(s)
	local _, day = AD.today(G.now())
	local status = if G.adventReady(s) > 0 then string.format("🎁 Janela %d pronta!", day) else string.format("%d/%d abertas", count, AD.LAST)
	SP.banner(c, "🎄", "Calendário do Advento", status, RED, "#2a1012")
	K.label(c, string.format("Uma janelinha por dia de 1 a 24 de dezembro, de graça. Perdeu um dia? Abra por 💎 %d até 31/12. Cada janela tem um prêmio fixo, sem sorteio.", AD.LATE), 13, { TextColor3 = K.C.paper })
	-- calendário: moldura de papelão vermelho com faixa verde
	local box = K.frame(c, { Size = UDim2.new(1, 0, 0, 3 * 92 + 26), BackgroundColor3 = K.hex(GREEN) })
	K.corner(box, 14)
	K.shade(box, K.hex(GREEN), 0.1, 0.25, 90)
	K.stroke(box, K.hex(GOLDC), 2, 0.1)
	local grid = K.frame(box, { Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 1, -20), BackgroundTransparency = 1 })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 8, -7, 0, 86), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for n = 1, AD.LAST do
		door(grid, s, n, st)
	end
	st.pop = nil
	-- progresso das 24 janelas e a estrela
	K.bar(c, count / AD.LAST, K.hex(GOLDC), 14)
	if d.star then
		K.label(c, "⭐ Estrela do Advento conquistada! Feliz Natal!", 15, { TextColor3 = K.hex("#ffe08a") })
	else
		K.label(c, string.format("⭐ Abra as %d janelas e ganhe a Estrela do Advento: %s", AD.LAST, K.rewardText(AD.STAR)), 13, { TextColor3 = K.C.khaki, RichText = true })
	end
end

function M.open()
	Panels.open("advent", "Calendário do Advento", M.panel)
end

return M
