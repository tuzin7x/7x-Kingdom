-- 7x Kingdom — Caça ao Tesouro na interface: o mapa velho com o X, o andamento da expedição dos
-- sapadores, as chances de cada esconderijo e a abertura do baú (cut-in) quando o tesouro chega.
-- Sorteios e entregas acontecem no servidor (ações digFree/digOpen/digSend/digRush/digDrop).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))

local M = {}
local PAPER = Color3.fromHex("#efe5c8")
local INK = Color3.fromHex("#4a3e2a")

local function pct(p: number): string
	local v = p * 100
	return (v >= 10 or v == math.floor(v)) and string.format("%d%%", math.floor(v + 0.5)) or string.format("%.1f%%", v)
end
local function lootText(s, g): string
	if g.res then
		return U.fmt(g.perHq * math.max(1, G.castle(s))) .. " " .. g.ic .. " " .. g.label
	elseif g.item then
		return tostring(g.n or 1) .. "× " .. g.ic .. " " .. g.label
	end
	return g.ic .. " " .. g.label
end

-- o mapa velho: papel, rosa dos ventos, trilha pontilhada da base até o X
local function oldMap(c, s, d)
	local card = K.card(c, PAPER)
	K.stroke(card, Color3.fromHex("#8a6a3a"), 3, 0)
	local row = K.frame(card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 150) })
	local map = K.new("Frame", { Size = UDim2.fromOffset(230, 150), BackgroundColor3 = Color3.fromHex("#e3d3a4"), ClipsDescendants = true }, row)
	K.corner(map, 6)
	K.stroke(map, Color3.fromHex("#a88a5a"), 1.5, 0.2)
	K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromHex("#f1e4bd"), Color3.fromHex("#cdb886")) }, map)
	-- manchas de terreno
	for i, b in { { 30, 30, 50, "#b9c48a" }, { 150, 100, 60, "#9fb8c8" }, { 170, 20, 34, "#c8b088" }, { 70, 110, 40, "#b9c48a" } } do
		local blob = K.new("Frame", { Position = UDim2.fromOffset(b[1], b[2]), Size = UDim2.fromOffset(b[3], b[3] * 0.7), BackgroundColor3 = Color3.fromHex(b[4]), BackgroundTransparency = 0.35, ZIndex = 2 }, map)
		K.corner(blob, 30)
		blob.Rotation = i * 23
	end
	K.new("TextLabel", { Position = UDim2.fromOffset(196, 112), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, Text = "🧭", TextSize = 24, ZIndex = 4 }, map)
	local site = d.site
	local h = s.world.home
	local bx, by = 40, 96
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(bx, by), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Text = "🏰", TextSize = 20, ZIndex = 5 }, map)
	if site then
		local dx, dy = site.x - h.x, site.y - h.y
		local len = math.max(1, math.sqrt(dx * dx + dy * dy))
		local ex, ey = 150 + dx / len * 20, 60 + dy / len * 20
		-- trilha pontilhada
		local n = 9
		for i = 1, n - 1 do
			local f = i / n
			local px, py = bx + (ex - bx) * f, by + (ey - by) * f - math.sin(f * math.pi) * 18
			K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(5, 5), BackgroundColor3 = Color3.fromHex("#8a1f1f"), ZIndex = 4 }, map).Rotation = 45
		end
		local x = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ex, ey), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Font = K.HEAD, Text = "✕", TextSize = 38, TextColor3 = Color3.fromHex("#b3261e"), ZIndex = 6 }, map)
		K.pop(x, 0.1, 0.4)
	else
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(150, 60), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Font = K.HEAD, Text = "?", TextSize = 34, TextColor3 = Color3.fromHex("#8a6a3a"), ZIndex = 6 }, map)
	end
	-- texto ao lado
	local info = K.frame(row, { BackgroundTransparency = 1, Position = UDim2.fromOffset(246, 0), Size = UDim2.new(1, -246, 1, 0) })
	K.list(info, 4)
	local ph = G.digPhase(s)
	local tier = site and (Data.DIG_TIERS[site.tier] or Data.DIG_TIERS[1])
	if tier then
		K.label(info, tier.ic .. " <b>" .. tier.name .. "</b>", 22, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#2a2418") })
		K.label(info, string.format("Esconderijo em X %d · Y %d (%d quadrados da base)", site.x, site.y, math.floor(math.sqrt((site.x - h.x) ^ 2 + (site.y - h.y) ^ 2) + 0.5)), 14, { TextColor3 = INK })
	else
		K.label(info, "<b>Mapas do Esconderijo</b>", 22, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#2a2418") })
		K.label(info, "Depósitos esquecidos na retirada das tropas, espalhados pelo mapa-múndi.", 14, { TextColor3 = INK })
	end
	K.label(info, string.format("🗺️ Mapas guardados: <b>%d</b> de %d  ·  grátis hoje: %d", d.maps or 0, Data.DIG_MAX_MAPS, G.digFreeLeft(s)), 15, { TextColor3 = INK })
	if ph == "travel" or ph == "dig" then
		local now = G.now()
		local total = math.max(1, (site.done or now) - (site.start or now))
		local f = math.clamp(1 - ((site.done or now) - now) / total, 0, 1)
		local bar = K.new("Frame", { Size = UDim2.new(1, -10, 0, 16), BackgroundColor3 = Color3.fromHex("#cdb886"), LayoutOrder = K.label(info, "", 1).LayoutOrder }, info)
		K.corner(bar, 8)
		local fill = K.new("Frame", { Size = UDim2.fromScale(f, 1), BackgroundColor3 = Color3.fromHex(ph == "dig" and "#8a6a3a" or "#5e6b45") }, bar)
		K.corner(fill, 8)
		K.label(info, (ph == "travel" and "🚙 Sapadores a caminho" or "⛏️ Sapadores cavando") .. " · falta " .. U.fmtTime(math.max(0, (site.done or now) - now)), 14, { TextColor3 = INK })
	end
end

function M.panel(c, s)
	local d = G.digState(s)
	oldMap(c, s, d)
	local ph = G.digPhase(s)
	local row = K.row(c, 8, 44)
	if ph == "none" then
		if G.digFreeLeft(s) > 0 then
			K.tag("btn:dig-free", K.button(row, "🎁  Pegar o mapa grátis", "green", function()
				Panels.act("digFree")
			end))
		end
		local b = K.tag("btn:dig-open", K.button(row, "🗺️  Abrir um mapa", "gold", function()
			Panels.act("digOpen")
		end))
		if (d.maps or 0) <= 0 then
			K.disable(b, "Sem mapas")
		end
	elseif ph == "ready" then
		K.tag("btn:dig-send", K.button(row, "🚙  Mandar os sapadores", "gold", function()
			Panels.act("digSend")
		end))
		K.tag("btn:dig-see", K.button(row, "Ver no mapa", "blue", function()
			if Panels.hooks.focusTile then
				Panels.hooks.focusTile(d.site.x, d.site.y)
			end
		end))
		K.button(row, "Desistir", "ghost", function()
			Panels.act("digDrop")
		end)
	else
		local b = K.tag("btn:dig-rush", K.button(row, "⚡  Terminar agora · " .. Data.DIG_RUSH_GEMS .. " 💎", "blue", function()
			Panels.act("digRush")
		end))
		if s.gems < Data.DIG_RUSH_GEMS then
			K.disable(b, "Diamantes insuficientes")
		end
		K.tag("btn:dig-see", K.button(row, "Ver no mapa", "ghost", function()
			if Panels.hooks.focusTile then
				Panels.hooks.focusTile(d.site.x, d.site.y)
			end
		end))
	end
	if d.last then
		local t = Data.DIG_TIERS[d.last.tier] or Data.DIG_TIERS[1]
		K.label(c, string.format("Último tesouro: %s %s → %s %s", t.ic, t.name, d.last.ic or "", d.last.label or ""), 14, { TextColor3 = K.C.khaki })
	end
	-- chances
	local odds = K.card(c, Color3.fromHex("#2e3326"))
	K.stroke(odds, K.C.gold, 1.2, 0.4)
	K.label(odds, "<b>🎲 Chances</b> (sorteio no servidor; os recursos crescem com o QG)", 16)
	local tp = G.digOdds(Data.DIG_TIERS)
	local cols = K.frame(odds, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 168) })
	K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, cols)
	for i, t in Data.DIG_TIERS do
		local col = K.new("Frame", { Size = UDim2.new(1 / 3, -6, 1, 0), BackgroundColor3 = Color3.fromHex("#1d2117") }, cols)
		K.corner(col, 8)
		K.stroke(col, Color3.fromHex(t.col), 1.5, 0.2)
		K.new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6) }, col)
		K.list(col, 2)
		K.label(col, string.format('%s <b>%s</b> <font color="%s">%s</font>', t.ic, t.name, t.col, pct(tp[i])), 13)
		local lp = G.digOdds(Data.DIG_LOOT[i])
		for j, g in Data.DIG_LOOT[i] do
			K.label(col, pct(lp[j]) .. " · " .. lootText(s, g), 12, { TextColor3 = K.C.khaki })
		end
	end
	K.label(c, string.format("De onde vêm os mapas: 1 grátis por dia e, a cada marcha de coleta, %d%% de chance de a coluna achar um pelo caminho (até %d por dia).", math.floor(Data.DIG_GATHER_CHANCE * 100 + 0.5), Data.DIG_GATHER_DAY), 13, { TextColor3 = K.C.dim })
end

function M.open()
	Panels.open("treasure", "Caça ao Tesouro", M.panel)
end

-- maiúsculas com acento (string.upper não mexe nos caracteres acentuados)
local ACC = { ["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ", ["ú"] = "Ú", ["ç"] = "Ç" }
function M.upper(str: string): string
	local out = string.upper(str)
	for a, b in ACC do
		out = string.gsub(out, a, b)
	end
	return out
end

-- abertura do baú na tela
function M.reveal(root: Instance?, tierId: number, ic: string?, label: string?)
	if not root or root:FindFirstChild("Tesouro") then
		return
	end
	local TweenService = game:GetService("TweenService")
	local t = Data.DIG_TIERS[tierId] or Data.DIG_TIERS[1]
	local col = Color3.fromHex(t.col)
	local ov = K.new("TextButton", { Name = "Tesouro", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#07090c"), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 80 }, root)
	K.tween(ov, 0.3, { BackgroundTransparency = 0.2 })
	local rays = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(360, 360), BackgroundTransparency = 1, ZIndex = 81 }, ov)
	for i = 0, 11 do
		local r = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 28, 1, 0), Rotation = i * 15, BackgroundColor3 = col, BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 81 }, rays)
		K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 1) }) }, r)
	end
	K.pop(rays, 0.2, 0.6)
	TweenService:Create(rays, TweenInfo.new(12, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	local chest = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(150, 150), BackgroundTransparency = 1, Text = t.ic, TextSize = 110, ZIndex = 84 }, ov)
	K.pop(chest, 0.3, 0.5)
	local prize = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.66), Size = UDim2.fromOffset(520, 56), BackgroundColor3 = Color3.fromHex("#1d2117"), BackgroundTransparency = 0.1, Font = K.HEAD, TextSize = 30, TextColor3 = K.C.paper, Text = (ic or "") .. "  " .. (label or ""), ZIndex = 84 }, ov)
	K.corner(prize, 10)
	K.stroke(prize, col, 2.5, 0)
	K.pop(prize, 0.6, 0.4)
	local head = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 30, TextColor3 = col, Text = "🗺️  " .. M.upper(t.name), ZIndex = 84 }, ov)
	K.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.3 }, head)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = K.BODY, TextSize = 14, TextColor3 = K.C.khaki, Text = "Toque para guardar", ZIndex = 84 }, ov)
	-- moedas caindo
	for i = 1, 16 do
		local coin = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.42, 0), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Text = i % 4 == 0 and "💎" or "🪙", TextSize = 22, ZIndex = 83 }, ov)
		local a = i / 16 * math.pi * 2
		K.tween(coin, 0.9 + (i % 3) * 0.2, { Position = UDim2.new(0.5, math.cos(a) * (180 + (i % 4) * 40), 0.42, math.sin(a) * 120 + 60), Rotation = (i % 2 == 0 and 1 or -1) * 240 }, Enum.EasingStyle.Quad)
	end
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
	task.delay(6, close)
	return ov
end

return M
