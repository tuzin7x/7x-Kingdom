-- 7x Kingdom — Crônica da Guerra: linha do tempo das 8 etapas, etapa atual com o progresso de todos
-- os servidores, sua contribuição e os prêmios para resgatar (o registro vem do servidor em s._chron).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))

local M = {}
local PAPER = Color3.fromHex("#efe5c8")
local INK = Color3.fromHex("#2a2418")
local RED = Color3.fromHex("#8a1f1f")

local function medal(parent: Instance, order: number, st, state: string)
	local col = ({ ok = Color3.fromHex("#5f8f3e"), fail = Color3.fromHex("#5a5a52"), cur = K.C.gold, next = Color3.fromHex("#3a4030") })[state]
	local cell = K.new("Frame", { LayoutOrder = order, Size = UDim2.new(1 / #Data.CHRON, 0, 0, 104), BackgroundTransparency = 1 }, parent)
	local ball = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(state == "cur" and 60 or 50, state == "cur" and 60 or 50), BackgroundColor3 = col, Text = st.icon, TextSize = state == "cur" and 30 or 24, Font = K.BOLD, ZIndex = 3 }, cell)
	K.round(ball)
	K.stroke(ball, state == "cur" and Color3.fromHex("#fff3c4") or Color3.fromHex("#1e2218"), state == "cur" and 3 or 2, 0)
	if state == "cur" then
		K.pulse(ball)
	elseif state == "ok" or state == "fail" then
		local mark = K.new("TextLabel", { Position = UDim2.new(0.5, 10, 0, 0), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = state == "ok" and Color3.fromHex("#2f6f2a") or Color3.fromHex("#6a2a2a"), Text = state == "ok" and "✓" or "✕", TextSize = 14, Font = K.BOLD, TextColor3 = Color3.new(1, 1, 1), ZIndex = 4 }, cell)
		K.round(mark)
	else
		ball.TextTransparency = 0.45
	end
	K.new("TextLabel", { Position = UDim2.fromOffset(2, 68), Size = UDim2.new(1, -4, 0, 34), BackgroundTransparency = 1, Text = st.name, TextWrapped = true, Font = K.BOLD, TextSize = 11, TextColor3 = state == "next" and K.C.dim or K.C.paper }, cell)
end

function M.panel(c, s)
	if G.castle(s) < Data.CHRON_HQ then
		K.label(c, "<b>📖 Crônica da Guerra</b>", 20, { Font = K.HEAD, TextColor3 = K.C.gold })
		K.label(c, "🔒 Abre no QG nível " .. Data.CHRON_HQ .. ".", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		return
	end
	local g = s._chron
	if not g then
		K.label(c, "Conectando ao Estado-Maior…", 16, { TextColor3 = K.C.khaki })
		return
	end
	-- cabeçalho de jornal
	local head = K.new("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = PAPER }, c)
	K.corner(head, 8)
	K.new("TextLabel", { Position = UDim2.fromOffset(14, 4), Size = UDim2.new(0.6, 0, 0, 34), BackgroundTransparency = 1, Text = "CRÔNICA DA GUERRA", Font = K.HEAD, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = RED }, head)
	K.new("TextLabel", { Position = UDim2.fromOffset(14, 36), Size = UDim2.new(0.7, 0, 0, 16), BackgroundTransparency = 1, Text = "Metas de todos os jogadores de todos os servidores, juntos", Font = Enum.Font.Merriweather, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = INK }, head)
	K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(170, 36), BackgroundTransparency = 1, Text = "Temporada " .. g.season, Font = K.HEAD, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = INK }, head)
	-- linha do tempo
	local result = {}
	for _, e in g.done do
		if e.season == g.season then
			result[e.id] = e.ok and "ok" or "fail"
		end
	end
	local tl = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 104) })
	K.new("Frame", { Position = UDim2.new(0, 48, 0, 31), Size = UDim2.new(1, -96, 0, 4), BackgroundColor3 = Color3.fromHex("#5a5a3e"), BorderSizePixel = 0 }, tl)
	local row = K.frame(tl, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	K.list(row, 0, true, Enum.HorizontalAlignment.Center)
	for i, st in Data.CHRON do
		local state = i == g.stage and "cur" or (result[st.id] or "next")
		medal(row, i, st, state)
	end
	-- etapa atual
	local st = Data.CHRON[g.stage]
	local target = Data.chronTarget(g.stage, g.season)
	local left = G.chronDeadline(g) - G.now()
	local card = K.card(c, Color3.fromHex("#33391f"))
	K.stroke(card, K.C.gold, 2, 0)
	local top = K.row(card, 10)
	K.label(top, string.format("<b>%s Etapa %d: %s</b>", st.icon, g.stage, st.name), 20, { Font = K.HEAD, TextColor3 = K.C.gold, Size = UDim2.new(1, -220, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.label(top, "⏳ " .. (left > 0 and U.fmtTime(left) or "fechando…"), 16, { Size = UDim2.fromOffset(200, 30), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Right })
	K.label(card, st.text, 14, { TextColor3 = K.C.khaki })
	local frac = math.min(1, g.prog / target)
	K.bar(card, frac, K.C.gold, 18)
	K.label(card, string.format("<b>%s</b> / %s %s  ·  %d%%", U.fmt(g.prog), U.fmt(target), st.verb, math.floor(frac * 100)), 15)
	local mine = (s.chronMy and s.chronMy.key == G.chronKey(g)) and s.chronMy.n or 0
	K.label(card, "Sua contribuição: <b>" .. U.fmt(mine) .. "</b> " .. st.verb, 14, { TextColor3 = mine > 0 and Color3.fromHex("#b8f0a0") or K.C.dim })
	K.label(card, "Prêmio para todos se a meta for batida:", 14, { TextColor3 = K.C.khaki })
	K.rewardTiles(card, st.rew)
	-- prêmios liberados
	local claim = G.chronClaimable(s)
	if #claim > 0 then
		local cc = K.card(c, Color3.fromHex("#2e3a22"))
		local hr = K.row(cc, 8)
		K.h(hr, "🎁 Etapas vencidas · prêmio liberado", 17)
		if #claim > 1 then
			K.tag("btn:chronAll", K.button(hr, "Resgatar todos", "gold", function()
				Panels.act("chronClaim", { key = "all" })
			end))
		end
		for _, e in claim do
			local cs = Data.CHRON_BY_ID[e.id]
			local r = K.row(cc, 8)
			K.label(r, string.format("%s <b>%s</b> · temporada %d · %s %s", cs.icon, cs.name, e.season, U.fmt(e.prog), cs.verb), 14, { Size = UDim2.new(1, -150, 0, 36), AutomaticSize = Enum.AutomaticSize.None })
			K.tag("btn:chron-" .. e.key, K.button(r, "Resgatar", "gold", function()
				Panels.act("chronClaim", { key = e.key })
			end, { Size = UDim2.fromOffset(130, 36), AutomaticSize = Enum.AutomaticSize.None }))
		end
	end
	K.label(c, string.format("Cada etapa dura até %d dias e fecha assim que a meta é batida. Etapa que não bate a meta no prazo não dá prêmio. Depois da 8ª etapa começa uma temporada nova, com metas maiores.", Data.CHRON_DAYS), 12, { TextColor3 = K.C.dim })
end

return M
