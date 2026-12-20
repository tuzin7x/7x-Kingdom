-- 7x Kingdom — painel da Chuva de Suprimentos: as caixas que caíram em volta da base (tipo, distância
-- e tempo do jipe), as patrulhas na rua, o limite do dia e as chances de cada caixa. A ação rainSend só
-- diz qual caixa buscar; tipo e conteúdo são sorteados no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))
local E = G.EvData

local M = {}

function M.panel(c, s)
	local d = G.rainState(s)
	local now = G.now()
	local _, on, _, stop = E.rainWin(now)
	local status
	if on then
		status = "🪂 Caixas caindo agora · a chuva passa em <b>" .. U.fmtTime(math.max(0, stop - now)) .. "</b>"
	else
		local _, _, nx = E.rainWin(now + E.RAIN_EVERY)
		status = "Próxima chuva em <b>" .. U.fmtTime(math.max(0, nx - now)) .. "</b> · a cada 3 h, por 40 min"
	end
	SP.banner(c, "🪂", "Chuva de Suprimentos", status, "#3f86bf", "#1f4a6e")
	if G.castle(s) < E.RAIN_HQ then
		K.label(c, "🔒 A Chuva de Suprimentos libera no QG " .. E.RAIN_HQ .. ".", 16, { TextColor3 = K.C.khaki })
	end
	local busy = G.rainBusy(s)
	K.label(c, string.format("🚙 Patrulhas na rua: <b>%d/%d</b>   ·   📦 Caixas buscadas hoje: <b>%d/%d</b>   ·   total: %s", busy, E.RAIN_SQUADS, d.n, E.RAIN_DAY_MAX, U.fmt(d.total or 0)), 15)
	-- as caixas
	local h = s.world.home
	local list = {}
	for _, cr in d.list do
		table.insert(list, cr)
	end
	table.sort(list, function(a, b)
		if a.tier ~= b.tier then
			return a.tier > b.tier
		end
		return a.id < b.id
	end)
	if #list == 0 then
		K.label(c, on and "Todas as caixas desta chuva já foram buscadas. Volte na próxima!" or "Nenhuma caixa no chão agora. Quando a chuva começar, elas descem de paraquedas em volta da sua base.", 15, { TextColor3 = K.C.khaki })
	end
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 92), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, cr in list do
		local tier = E.RAIN_TIERS[cr.tier] or E.RAIN_TIERS[1]
		local card = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = Color3.fromHex("#252c1e") }, grid)
		K.corner(card, 10)
		K.stroke(card, Color3.fromHex(tier.col), tier.id >= 3 and 2.5 or 1.5, 0.1)
		K.new("TextLabel", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(52, 52), BackgroundTransparency = 1, Text = tier.ic, TextSize = 40 }, card)
		K.new("TextLabel", { Position = UDim2.fromOffset(62, 6), Size = UDim2.new(1, -66, 0, 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = Color3.fromHex(tier.col), TextXAlignment = Enum.TextXAlignment.Left, Text = tier.name }, card)
		local dist = math.floor(math.sqrt((cr.x - h.x) ^ 2 + (cr.y - h.y) ^ 2) + 0.5)
		K.new("TextLabel", { Position = UDim2.fromOffset(62, 28), Size = UDim2.new(1, -66, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left,
			Text = string.format("X %d · Y %d · %d casas · 🚙 %ds", cr.x, cr.y, dist, G.rainTravel(s, cr.x, cr.y)) }, card)
		local row = K.frame(card, { Position = UDim2.fromOffset(62, 50), Size = UDim2.new(1, -66, 0, 36), BackgroundTransparency = 1 })
		K.list(row, 6, true)
		local b
		if cr.go then
			b = K.button(row, "🚙 Chega em " .. U.fmtTime(math.max(0, cr.go.arrive - now)), "ghost", nil, { TextSize = 13 })
			K.disable(b)
		elseif now < (cr.at or 0) + E.RAIN_FALL then
			b = K.button(row, "🪂 Descendo…", "ghost", nil, { TextSize = 13 })
			K.disable(b)
		else
			b = K.button(row, "🚙 Buscar", "gold", function()
				Panels.act("rainSend", { id = cr.id })
			end, { TextSize = 13 })
			K.tag("btn:rain-send", b)
			if busy >= E.RAIN_SQUADS then
				K.disable(b, "Patrulhas ocupadas")
			elseif d.n + busy >= E.RAIN_DAY_MAX then
				K.disable(b, "Limite de hoje")
			elseif not on then
				K.disable(b, "A chuva passou")
			else
				K.glow(b)
			end
		end
		K.button(row, "🗺️", "blue", function()
			if Panels.hooks.focusTile then
				Panels.hooks.focusTile(cr.x, cr.y)
			end
		end, { TextSize = 13 })
	end
	if d.last then
		local t = E.RAIN_TIERS[d.last.tier] or E.RAIN_TIERS[1]
		K.label(c, string.format("Última caixa: %s %s → %s %s", t.ic, t.name, d.last.ic or "", d.last.label or ""), 14, { TextColor3 = K.C.khaki })
	end
	-- chances: tipo de caixa e o que sai de cada uma
	local odds = K.card(c, Color3.fromHex("#2e3326"))
	K.stroke(odds, K.C.gold, 1.2, 0.4)
	K.label(odds, "<b>🎲 Chances</b> (sorteio no servidor; os recursos crescem com o QG)", 15)
	local tp = G.digOdds(E.RAIN_TIERS)
	local cols = K.frame(odds, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 150) })
	K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, cols)
	for i, t in E.RAIN_TIERS do
		local col = K.new("Frame", { Size = UDim2.new(1 / 3, -6, 1, 0), BackgroundColor3 = Color3.fromHex("#1d2117") }, cols)
		K.corner(col, 8)
		K.stroke(col, Color3.fromHex(t.col), 1.5, 0.2)
		K.new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6) }, col)
		K.list(col, 2)
		K.label(col, string.format('%s <b>%s</b> <font color="%s">%s</font>', t.ic, t.name, t.col, SP.pct(tp[i])), 13)
		local lp = G.digOdds(E.RAIN_LOOT[i])
		for j, g in E.RAIN_LOOT[i] do
			K.label(col, SP.pct(lp[j]) .. " · " .. SP.lootText(s, g), 12, { TextColor3 = K.C.khaki })
		end
	end
	K.label(c, string.format("Como funciona: toque em Buscar e um jipe sai da base até a caixa. Até %d patrulhas ao mesmo tempo e %d caixas por dia. Caixas que ninguém buscou somem quando a chuva passa; patrulha a caminho sempre volta com a caixa.", E.RAIN_SQUADS, E.RAIN_DAY_MAX), 13, { TextColor3 = K.C.dim })
	SP.agenda(c, s)
end

function M.open()
	Panels.open("srain", "Chuva de Suprimentos", M.panel)
end

return M
