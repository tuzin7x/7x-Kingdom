-- 7x Kingdom — Loja (Robux): Diamantes, Ofertas do QG, VIP 0–15 e Campanha do Deserto (Lawrence)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local Products = require(Shared:WaitForChild("Products"))
local K = require(script.Parent:WaitForChild("Kit"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))

local S = {}

local function pct(x: number): string
	local v = math.floor(x * 1000 + 0.5) / 10
	return (string.gsub(tostring(v), "%.", ","))
end

local function price(p): string
	return U.fmt(p.robux) .. " Robux"
end

local function testBanner(c, s)
	local unconfigured = false
	for _, p in Products.list do
		if Products.idFor(p.key) == 0 then
			unconfigured = true
			break
		end
	end
	if unconfigured and s.studio then
		K.label(c, "🧪 MODO DE TESTE (Studio): os produtos ainda não têm ID. As compras são simuladas e nada é cobrado.", 13, { TextColor3 = K.C.gold })
	end
end

-- valor do pacote comparado a comprar Diamantes avulsos (100 💎 por 80 Robux)
local GEMS_PER_ROBUX = 100 / 80
local function valuePct(p): number?
	if not p.give or p.robux <= 0 then
		return nil
	end
	local v = K.gemValue(p.give) / (p.robux * GEMS_PER_ROBUX) * 100
	if v < 150 then
		return nil
	end
	return math.floor(v / 50 + 0.5) * 50
end

local function productCard(c, s, p, extra: string?)
	local card = K.card(c, Color3.fromHex("#3a3322"))
	K.stroke(card, K.C.gold, 1.5, 0.35)
	local head = K.frame(card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26) })
	K.label(head, "<b>" .. p.name .. "</b>", 18, { Font = K.HEAD, TextColor3 = K.C.gold, Size = UDim2.new(1, -120, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Center })
	local val = valuePct(p)
	if val then
		local badge = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, Rotation = -4,
			BackgroundColor3 = K.C.red, Text = val .. "% de valor", Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper }, head)
		K.corner(badge, 6)
		K.pad(badge, 8, 0)
		K.stroke(badge, Color3.fromHex("#ffd76a"), 1.5, 0.2)
	end
	if p.give then
		K.rewardTiles(card, p.give, 62)
	end
	if extra then
		K.label(card, extra, 13, { TextColor3 = K.C.gold })
	end
	local bought = (s.bought[p.key] or 0) > 0 and p.kind ~= "gems"
	local err = G.canBuy(s, p.key)
	local row = K.frame(card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38) })
	K.label(row, "+" .. U.fmt(Products.vipPoints(p.robux)) .. " pontos VIP", 12, { TextColor3 = K.C.gem, Size = UDim2.new(0.5, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center })
	local b = K.button(row, bought and "Comprado ✔" or price(p), bought and "ghost" or "green", function()
		Net.buy(p.key)
		task.wait(0.3)
		Panels.refresh()
	end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), TextSize = 17 })
	if bought then
		K.disable(b)
	elseif err then
		K.disable(b, "🔒 " .. err)
	else
		K.glow(b)
	end
	return card
end

function S.shopPanel(c, s, st, tab: string?)
	st.tab = st.tab or tab or "gems"
	local tabs = K.row(c, 8)
	for _, t in { { "gems", "💎 Diamantes" }, { "pass", "🎖️ Passe" }, { "hq", "Ofertas do QG" }, { "vip", "VIP" }, { "lawrence", "Lawrence" } } do
		K.button(tabs, t[2], st.tab == t[1] and "gold" or "ghost", function()
			st.tab = t[1]
			Panels.refresh()
		end)
	end
	testBanner(c, s)
	if st.tab == "gems" then
		K.label(c, "Diamantes são a moeda premium do 7x Kingdom: acelerações, recrutamento e itens. A 1ª compra de cada pacote vale em DOBRO.", 14, { TextColor3 = K.C.khaki })
		local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		K.grid(grid, 186, 150, 10)
		for i, g in Products.GEMS do
			local p = Products.byKey[g.key]
			local first = (s.bought[p.key] or 0) == 0
			local cell = K.frame(grid, { LayoutOrder = i, BackgroundTransparency = 1 })
			local card = K.frame(cell, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
			K.corner(card, 10)
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#3d6c9c"), Color3.fromHex("#13203a")) }, card)
			K.stroke(card, K.C.gem, 1.5, 0.3)
			K.pad(card, 8, 8)
			K.list(card, 4, false, Enum.HorizontalAlignment.Center)
			if first then
				local rib = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 10, 0, -9), Size = UDim2.fromOffset(60, 20), Rotation = 8, BackgroundColor3 = K.C.red, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, Text = "DOBRO", ZIndex = 3 }, cell)
				K.corner(rib, 6)
				K.stroke(rib, Color3.fromHex("#ffd76a"), 1.5, 0.2)
			end
			K.label(card, string.rep("💎", math.min(i, 4)), 20, { TextXAlignment = Enum.TextXAlignment.Center })
			K.label(card, "<b>" .. U.fmt(g.gems * (first and 2 or 1)) .. "</b>" .. (first and ' <font color="#e9b949">(2×)</font>' or ""), 18, { TextXAlignment = Enum.TextXAlignment.Center })
			K.label(card, g.name, 13, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.C.khaki })
			local gb = K.button(card, price(p), "gem", function()
				Net.buy(p.key)
				task.wait(0.3)
				Panels.refresh()
			end)
			if first then
				K.shine(gb, 2.4 + i * 0.3)
			end
		end
	elseif st.tab == "hq" then
		K.label(c, "A cada nível novo do Quartel-General aparece uma oferta especial por " .. Products.HQ_OFFER_HOURS .. " h. Cada uma só pode ser comprada uma vez.", 14, { TextColor3 = K.C.khaki })
		local offers = G.activeHqOffers(s)
		if #offers == 0 then
			K.label(c, "Nenhuma oferta ativa agora. Melhore o QG para liberar a próxima (QG " .. (G.castle(s) + 1) .. ").", 15)
		end
		for _, p in offers do
			productCard(c, s, p, "⏱ termina em " .. U.fmtTime(G.hqOfferLeft(s, p.lvl)))
		end
		local nxt = Products.byKey["hq_" .. (G.castle(s) + 1)]
		if nxt then
			K.h(c, "Próxima oferta (QG " .. nxt.lvl .. ")", 16)
			local card = productCard(c, s, nxt, "🔒 Aparece quando o Quartel-General chegar ao nível " .. nxt.lvl)
			card.BackgroundTransparency = 0.35
		end
	elseif st.tab == "vip" then
		S.vipBlock(c, s)
		K.h(c, "Ofertas VIP (uma por nível, compra única)", 18)
		local v = G.vipLevel(s)
		for lvl = 1, 15 do
			local p = Products.byKey["vip_" .. lvl]
			if lvl <= v + 2 then
				productCard(c, s, p)
			end
		end
		if v + 2 < 15 then
			K.label(c, "Ofertas dos próximos níveis VIP aparecem conforme você avança.", 13, { TextColor3 = K.C.dim })
		end
	elseif st.tab == "lawrence" then
		S.lawrenceBlock(c, s)
	elseif st.tab == "pass" then
		S.cardBlock(c, s)
		S.fundBlock(c, s)
		S.passPanel(c, s, st)
	end
end

-- ---------- Cartão Mensal de Suprimentos ----------
function S.cardBlock(c, s)
	local p = Products.byKey.card_month
	local card = K.frame(c, { Size = UDim2.new(1, 0, 0, 112), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(card, 12)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#2f5a80"), Color3.fromHex("#13203a")) }, card)
	K.stroke(card, K.C.gem, 1.5, 0.4)
	-- cartão desenhado
	local art = K.new("Frame", { Position = UDim2.fromOffset(14, 16), Size = UDim2.fromOffset(120, 80), BackgroundColor3 = Color3.new(1, 1, 1), Rotation = -6 }, card)
	K.corner(art, 10)
	K.new("UIGradient", { Rotation = 35, Color = ColorSequence.new(Color3.fromHex("#9fe3ff"), Color3.fromHex("#3d6f9a")) }, art)
	K.stroke(art, Color3.fromHex("#e8fbff"), 2, 0.2)
	K.new("TextLabel", { Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 20), BackgroundTransparency = 1, Text = "SUPRIMENTOS", Font = K.HEAD, TextSize = 14, TextColor3 = K.C.ink, TextXAlignment = Enum.TextXAlignment.Left }, art)
	K.new("TextLabel", { Position = UDim2.fromOffset(8, 26), Size = UDim2.new(1, -16, 0, 30), BackgroundTransparency = 1, Text = "💎 ×30", Font = K.HEAD, TextSize = 24, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left }, art)
	K.new("Frame", { Position = UDim2.fromOffset(8, 60), Size = UDim2.fromOffset(26, 14), BackgroundColor3 = K.C.gold }, art)
	local left = G.cardDaysLeft(s)
	local info = K.frame(card, { Position = UDim2.fromOffset(150, 10), Size = UDim2.new(1, -366, 1, -20), BackgroundTransparency = 1 })
	K.list(info, 2)
	K.label(info, "<b>Cartão Mensal de Suprimentos</b>", 19, { Font = K.HEAD, TextColor3 = K.C.gem })
	K.label(info, "+" .. Data.CARD_NOW.gems .. " 💎 na hora e, por " .. Data.CARD_DAYS .. " dias, +" .. Data.CARD_DAILY.gems .. " 💎 e 1 Aceleração 15 min todo dia.", 13, { TextColor3 = K.C.paper })
	local total = Data.CARD_NOW.gems + Data.CARD_DAILY.gems * Data.CARD_DAYS
	K.label(info, left > 0 and ("✅ Ativo: <b>" .. left .. " dias</b> de resgate restantes") or ("Total: <b>" .. U.fmt(total) .. " 💎</b> · +" .. Products.vipPoints(p.robux) .. " pontos VIP"), 13, { TextColor3 = left > 0 and Color3.fromHex("#9be07a") or K.C.gold })
	local col = K.frame(card, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(186, 90), BackgroundTransparency = 1 })
	K.list(col, 6, false, Enum.HorizontalAlignment.Right)
	if left > 0 then
		local ready = G.cardReady(s)
		local cb = K.button(col, ready and ("Resgatar hoje · 💎" .. Data.CARD_DAILY.gems) or "Resgatado ✔ volte amanhã", ready and "green" or "ghost", function()
			Panels.act("claimCard", {})
		end, { Size = UDim2.fromOffset(186, 40) })
		K.tag("btn:card-claim", cb)
		if ready then
			K.glow(cb)
		else
			K.disable(cb)
		end
	end
	local err = G.canBuy(s, p.key)
	local bb = K.button(col, left > 0 and ("Renovar · " .. price(p)) or price(p), "gem", function()
		Net.buy(p.key)
		task.wait(0.3)
		Panels.refresh()
	end, { Size = UDim2.fromOffset(186, 40) })
	K.tag("btn:card-buy", bb)
	if err then
		K.disable(bb, "🔒 renova com " .. Data.CARD_RENEW_DAYS .. " dias ou menos")
	elseif left <= 0 then
		K.glow(bb)
	end
end

-- ---------- Bônus de Guerra (fundo de crescimento) ----------
function S.fundBlock(c, s)
	local p = Products.byKey[Data.FUND_KEY]
	local owned = G.fundOwned(s)
	local card = K.frame(c, { Size = UDim2.new(1, 0, 0, 196), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(card, 12)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#5a4420"), Color3.fromHex("#2a2418")) }, card)
	K.stroke(card, K.C.gold, 1.5, 0.3)
	-- o título de guerra desenhado: papel com borda verde, selo e valor
	local art = K.new("Frame", { Position = UDim2.fromOffset(14, 18), Size = UDim2.fromOffset(120, 78), BackgroundColor3 = Color3.fromHex("#efe6c8"), Rotation = 5 }, card)
	K.corner(art, 4)
	K.stroke(art, Color3.fromHex("#2f6b45"), 3, 0)
	K.new("TextLabel", { Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 16), BackgroundTransparency = 1, Text = "BÔNUS DE GUERRA", Font = K.HEAD, TextSize = 13, TextColor3 = Color3.fromHex("#2f6b45") }, art)
	K.new("TextLabel", { Position = UDim2.fromOffset(6, 22), Size = UDim2.new(1, -12, 0, 30), BackgroundTransparency = 1, Text = "💎 " .. U.fmt(G.fundTotal()), Font = K.HEAD, TextSize = 22, TextColor3 = Color3.fromHex("#3a2a10") }, art)
	local seal = K.new("TextLabel", { Position = UDim2.fromOffset(84, 48), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = Color3.fromHex("#b52a2a"), Text = "★", Font = K.HEAD, TextSize = 16, TextColor3 = Color3.fromHex("#ffe08a") }, art)
	K.round(seal)
	local info = K.frame(card, { Position = UDim2.fromOffset(150, 10), Size = UDim2.new(1, -366, 0, 92), BackgroundTransparency = 1 })
	K.list(info, 2)
	K.label(info, "<b>Bônus de Guerra</b>", 19, { Font = K.HEAD, TextColor3 = K.C.gold })
	K.label(info, string.format("Compra única: <b>%s 💎</b> no total, liberados em %d marcos do QG (do QG %d ao QG %d). Quem compra cedo resgata os marcos que já passou.", U.fmt(G.fundTotal()), #Data.FUND_STEPS, Data.FUND_STEPS[1].hq, Data.FUND_STEPS[#Data.FUND_STEPS].hq), 13, { TextColor3 = K.C.paper })
	K.label(info, owned and "✅ Comprado: resgate cada marco quando o QG chegar nele" or ("+" .. Products.vipPoints(p.robux) .. " pontos VIP"), 13, { TextColor3 = owned and Color3.fromHex("#9be07a") or K.C.gold })
	local col = K.frame(card, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 14), Size = UDim2.fromOffset(186, 90), BackgroundTransparency = 1 })
	K.list(col, 6, false, Enum.HorizontalAlignment.Right)
	if owned then
		local n = G.fundReady(s)
		local cb = K.button(col, n > 0 and ("Resgatar " .. n .. " marco(s)") or "Tudo resgatado ✔", n > 0 and "green" or "ghost", function()
			Panels.act("fundClaimAll", {})
		end, { Size = UDim2.fromOffset(186, 40) })
		K.tag("btn:fund-claim", cb)
		if n > 0 then
			K.glow(cb)
		else
			K.disable(cb)
		end
	else
		local bb = K.button(col, price(p), "gem", function()
			Net.buy(p.key)
			task.wait(0.3)
			Panels.refresh()
		end, { Size = UDim2.fromOffset(186, 40) })
		K.tag("btn:fund-buy", bb)
		K.glow(bb)
	end
	-- trilha dos marcos
	local lane = K.frame(card, { Position = UDim2.fromOffset(14, 116), Size = UDim2.new(1, -28, 0, 70), BackgroundTransparency = 1 })
	local NS = #Data.FUND_STEPS
	local hq = G.castle(s)
	local g = type(s.fund) == "table" and s.fund or {}
	local track = K.new("Frame", { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = Color3.fromHex("#14180f") }, lane)
	K.corner(track, 3)
	local reached = 0
	for i, st in Data.FUND_STEPS do
		if hq >= st.hq then
			reached = i
		end
	end
	K.new("Frame", { Size = UDim2.fromScale(reached > 0 and (reached - 0.5) / NS or 0, 1), BackgroundColor3 = K.C.gold }, track)
	for i, st in Data.FUND_STEPS do
		local x = (i - 0.5) / NS
		local done = g[tostring(i)]
		local can = owned and not done and hq >= st.hq
		local dot = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, 0, 0, 21), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = done and Color3.fromHex("#3a4a2a") or (hq >= st.hq and Color3.fromHex("#e9b949") or Color3.fromHex("#3a3f33")), Font = K.HEAD, TextSize = 13, TextColor3 = K.C.ink, Text = done and "✔" or tostring(st.hq) }, lane)
		K.round(dot)
		K.stroke(dot, K.C.gold, 1.5, can and 0 or 0.6)
		if can then
			K.pop(dot, 0.1, 0.4)
		end
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0, 40), Size = UDim2.fromOffset(70, 14), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = hq >= st.hq and K.C.gold or K.C.dim, Text = "QG " .. st.hq }, lane)
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0, 54), Size = UDim2.fromOffset(70, 14), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextColor3 = K.C.khaki, Text = U.fmt(st.gems) .. " 💎" }, lane)
	end
end

-- ---------- Passe de Guerra ----------
local COL = 100
-- recompensa como lista (ícone, texto), na ordem: Diamantes, recursos, itens
local function rewardEntries(rew)
	local out = {}
	for _, res in { "gems", "food", "steel", "oil", "gold" } do
		if rew[res] and rew[res] > 0 then
			table.insert(out, { Data.RES_ICON[res], U.fmt(rew[res]) })
		end
	end
	local keys = {}
	for k in rew.items or {} do
		table.insert(keys, k)
	end
	table.sort(keys, function(x, y)
		return (Data.ITEMS[x].order or 0) < (Data.ITEMS[y].order or 0)
	end)
	for _, k in keys do
		local it = Data.ITEMS[k]
		local n = rew.items[k]
		table.insert(out, { K.itemIcon(it), K.shortItem(it) .. (n > 1 and (" ×" .. n) or "") })
	end
	return out
end

local function passCell(parent, x: number, y: number, rew, state: string, paid: boolean, onClaim)
	-- state: "got" (resgatado), "ready" (pronto), "locked" (premium sem compra), "far" (nível não alcançado)
	local cell = K.new("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(COL - 8, 116), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = false }, parent)
	K.corner(cell, 10)
	local top = paid and Color3.fromHex("#6a5320") or Color3.fromHex("#3d4630")
	local bot = paid and Color3.fromHex("#2a2214") or Color3.fromHex("#1f2418")
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, bot) }, cell)
	K.stroke(cell, paid and K.C.gold or K.C.khaki, state == "ready" and 2 or 1, state == "ready" and 0 or 0.6)
	local list = rewardEntries(rew)
	local main = list[1]
	if main then
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = main[1], TextSize = 28 }, cell)
		K.new("TextLabel", { Position = UDim2.fromOffset(2, 38), Size = UDim2.new(1, -4, 0, 22), BackgroundTransparency = 1, Text = main[2], Font = K.HEAD, TextSize = 19, TextColor3 = paid and K.C.gold or K.C.paper, TextScaled = #main[2] > 8 }, cell)
	end
	if list[2] then
		local sub = K.new("TextLabel", { Position = UDim2.fromOffset(4, 62), Size = UDim2.new(1, -8, 0, 16), BackgroundTransparency = 1, Text = list[2][1] .. " " .. list[2][2], Font = K.BOLD, TextScaled = true, TextColor3 = K.C.khaki }, cell)
		K.new("UITextSizeConstraint", { MaxTextSize = 13 }, sub)
	end
	if #list > 2 then
		-- mais prêmios: selo "+N" no canto
		local more = K.new("TextLabel", { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(28, 18), BackgroundColor3 = K.C.red, Text = "+" .. (#list - 2), Font = K.BOLD, TextSize = 12, TextColor3 = K.C.paper, ZIndex = 3 }, cell)
		K.corner(more, 6)
	end
	if state == "got" or state == "far" or state == "locked" then
		local veil = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = K.C.ink, BackgroundTransparency = state == "far" and 0.55 or 0.3, ZIndex = 4 }, cell)
		K.corner(veil, 10)
		local mark = state == "got" and "✔" or (state == "locked" and "🔒" or "")
		if mark ~= "" then
			local m = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = state == "got" and K.C.green or K.C.ink, Text = mark, Font = K.BOLD, TextSize = 18, TextColor3 = state == "got" and K.C.paper or K.C.gold, ZIndex = 5 }, veil)
			K.round(m)
		end
	end
	if state == "ready" then
		K.glow(cell)
		local tag = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(76, 20), BackgroundColor3 = K.C.green, Text = "RESGATAR", Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, ZIndex = 5 }, cell)
		K.corner(tag, 6)
		cell.Activated:Connect(onClaim)
	end
	return cell
end

function S.passPanel(c, s, st)
	G.passReset(s)
	local ps = s.pass
	local lv = G.passLevel(s)
	local maxLv = Data.PASS_LEVELS
	local ready = G.passReady(s)
	-- cabeçalho: medalha com o nível, temporada, barra de XP e compra do premium
	local head = K.frame(c, { Size = UDim2.new(1, 0, 0, 130), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(head, 12)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#6a4c1c"), Color3.fromHex("#13203a")) }, head)
	K.stroke(head, K.C.gold, 1.5, 0.3)
	local medal = K.new("Frame", { Position = UDim2.fromOffset(16, 14), Size = UDim2.fromOffset(100, 100), BackgroundColor3 = Color3.new(1, 1, 1) }, head)
	K.round(medal)
	K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromHex("#ffe08a"), Color3.fromHex("#8a6a22")) }, medal)
	K.stroke(medal, K.C.ink, 2, 0.2)
	local inner = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(80, 80), BackgroundColor3 = Color3.fromHex("#2a3122") }, medal)
	K.round(inner)
	K.new("TextLabel", { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Text = tostring(lv), Font = K.HEAD, TextSize = 40, TextColor3 = K.C.gold }, inner)
	K.new("TextLabel", { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "NÍVEL", Font = K.BOLD, TextSize = 12, TextColor3 = K.C.khaki }, inner)
	local mid = K.frame(head, { Position = UDim2.fromOffset(132, 12), Size = UDim2.new(1, -360, 1, -24), BackgroundTransparency = 1 })
	K.list(mid, 4)
	K.label(mid, "<b>PASSE DE GUERRA</b>" .. (ps.prem and '  <font color="#ffd76a">★ PREMIUM</font>' or ""), 24, { Font = K.HEAD, TextColor3 = K.C.gold })
	K.label(mid, "Temporada <b>" .. G.passName(ps.season) .. "</b> · termina em " .. U.fmtTime(G.passLeft()), 13, { TextColor3 = K.C.paper })
	local cur = lv >= maxLv and Data.PASS_XP or ps.xp - lv * Data.PASS_XP
	K.bar(mid, cur / Data.PASS_XP, K.C.gold, 12)
	K.label(mid, lv >= maxLv and "Nível máximo alcançado!" or (cur .. " / " .. Data.PASS_XP .. " XP para o nível " .. (lv + 1) .. " · XP vem das missões diárias"), 12, { TextColor3 = K.C.khaki })
	local col = K.frame(head, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(210, 106), BackgroundTransparency = 1 })
	K.list(col, 6, false, Enum.HorizontalAlignment.Right)
	local pp = Products.byKey.pass_war
	if not ps.prem then
		local bb = K.button(col, "Liberar Premium · " .. price(pp), "gold", function()
			Net.buy(pp.key)
			task.wait(0.3)
			Panels.refresh()
		end, { Size = UDim2.fromOffset(210, 44), TextSize = 16 })
		K.tag("btn:pass-buy", bb)
		K.glow(bb)
	else
		local badge = K.new("TextLabel", { Size = UDim2.fromOffset(210, 44), BackgroundColor3 = Color3.fromHex("#3a2f16"), Text = "★ Premium ativo", Font = K.HEAD, TextSize = 18, TextColor3 = K.C.gold }, col)
		K.corner(badge, 10)
		K.stroke(badge, K.C.gold, 1.5, 0.2)
	end
	local lb = K.button(col, "+1 nível · 💎 " .. Data.PASS_LEVEL_GEMS, "ghost", function()
		Panels.act("passBuyLevel", {})
	end, { Size = UDim2.fromOffset(210, 36), TextSize = 14 })
	K.tag("btn:pass-level", lb)
	if lv >= maxLv then
		K.disable(lb)
	elseif s.gems < Data.PASS_LEVEL_GEMS then
		K.disable(lb, "💎 insuficientes")
	end
	-- resumo do premium e resgatar tudo
	local bar = K.frame(c, { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 })
	local premTotal = { gems = 0, items = {} }
	for i = 1, maxLv do
		local r = Data.passReward(i, true)
		premTotal.gems += r.gems or 0
		for k, n in r.items or {} do
			premTotal.items[k] = (premTotal.items[k] or 0) + n
		end
	end
	K.label(bar, "Trilha premium: <b>" .. U.fmt(premTotal.gems) .. " 💎</b>, " .. premTotal.items.token .. " Ordens de Convocação, " .. premTotal.items.xp5 .. " Diários de Campanha e mais", 13, { TextColor3 = K.C.khaki, Size = UDim2.new(1, -200, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = true })
	local ab = K.button(bar, ready > 0 and ("Resgatar tudo (" .. ready .. ")") or "Nada para resgatar", ready > 0 and "green" or "ghost", function()
		Panels.act("passClaim", { all = true })
	end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(190, 38) })
	K.tag("btn:pass-all", ab)
	if ready > 0 then
		K.glow(ab)
	else
		K.disable(ab)
	end
	-- trilha: grátis em cima, nível no meio, premium embaixo
	local track = K.frame(c, { Size = UDim2.new(1, 0, 0, 300), BackgroundColor3 = Color3.fromHex("#161a12"), BackgroundTransparency = 0.2 })
	K.corner(track, 12)
	local labels = K.frame(track, { Size = UDim2.new(0, 78, 1, 0), BackgroundTransparency = 1 })
	local function side(y: number, text: string, color: Color3)
		local l = K.new("TextLabel", { Position = UDim2.fromOffset(6, y), Size = UDim2.fromOffset(68, 116), BackgroundColor3 = Color3.fromHex("#20261a"), Text = text, Font = K.HEAD, TextSize = 15, TextColor3 = color, TextWrapped = true }, labels)
		K.corner(l, 10)
		K.stroke(l, color, 1, 0.5)
	end
	side(10, "GRÁTIS", K.C.khaki)
	side(174, ps.prem and "PREMIUM ★" or "PREMIUM 🔒", K.C.gold)
	local sc = K.new("ScrollingFrame", { Name = "PassTrack", Position = UDim2.fromOffset(80, 0), Size = UDim2.new(1, -84, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.fromOffset(maxLv * COL + 8, 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 6, ScrollBarImageColor3 = K.C.gold, ElasticBehavior = Enum.ElasticBehavior.Never }, track)
	-- linha do progresso
	local lineY = 150
	K.new("Frame", { Position = UDim2.fromOffset(COL / 2, lineY - 3), Size = UDim2.fromOffset((maxLv - 1) * COL, 6), BackgroundColor3 = Color3.fromHex("#3a3f30"), BorderSizePixel = 0 }, sc)
	local fillW = math.clamp((lv - 1) * COL + (lv < maxLv and lv >= 1 and (cur / Data.PASS_XP) * COL or 0), 0, (maxLv - 1) * COL)
	if lv == 0 then
		fillW = 0
	end
	K.new("Frame", { Position = UDim2.fromOffset(COL / 2, lineY - 3), Size = UDim2.fromOffset(fillW, 6), BackgroundColor3 = K.C.gold, BorderSizePixel = 0 }, sc)
	for i = 1, maxLv do
		local x = (i - 1) * COL + 4
		local key = tostring(i)
		local reached = i <= lv
		local fState = not reached and "far" or (ps.free[key] and "got" or "ready")
		local pState = not reached and "far" or (not ps.prem and "locked" or (ps.paid[key] and "got" or "ready"))
		if not reached and not ps.prem then
			pState = "locked"
		end
		local fc = passCell(sc, x, 10, Data.passReward(i, false), fState, false, function()
			Panels.act("passClaim", { lv = i })
		end)
		K.tag("btn:pass-f" .. i, fc)
		local pc = passCell(sc, x, 174, Data.passReward(i, true), pState, true, function()
			Panels.act("passClaim", { lv = i, paid = true })
		end)
		K.tag("btn:pass-p" .. i, pc)
		local big = i % 10 == 0
		local node = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + (COL - 8) / 2, lineY), Size = UDim2.fromOffset(big and 38 or 30, big and 38 or 30), BackgroundColor3 = reached and K.C.gold or Color3.fromHex("#3a3f30"),
			Text = tostring(i), Font = K.HEAD, TextSize = big and 18 or 15, TextColor3 = reached and K.C.ink or K.C.dim, ZIndex = 2 }, sc)
		K.round(node)
		K.stroke(node, reached and Color3.fromHex("#fff0b0") or K.C.ink, big and 2.5 or 1.5, 0.1)
	end
	-- começa mostrando o nível atual; depois mantém a rolagem do jogador entre atualizações
	local maxX = math.max(0, maxLv * COL + 8 - 600)
	sc.CanvasPosition = Vector2.new(st.passX or math.clamp((lv - 2) * COL, 0, maxX), 0)
	sc:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		st.passX = sc.CanvasPosition.X
	end)
end

function S.vipBlock(c, s)
	local v = G.vipLevel(s)
	local nxt = G.vipNext(s)
	local card = K.card(c, Color3.fromHex("#3b3320"))
	K.label(card, "<b>VIP " .. v .. "</b>" .. (nxt and (" · " .. U.fmt(s.vip.pts) .. " / " .. U.fmt(nxt) .. " pontos para o VIP " .. (v + 1)) or " · nível máximo!"), 20, { Font = K.HEAD, TextColor3 = K.C.gold })
	if nxt then
		local base = Data.VIP_PTS[v + 1]
		K.bar(card, (s.vip.pts - base) / (nxt - base), K.C.gold, 10)
	end
	K.label(card, string.format("Login diário: dia %d seguido · hoje +%d pontos VIP (até %d por dia mantendo a sequência). Compras: +1,25 ponto por Robux.", s.login.streak, Data.vipDailyPts(s.login.streak), Data.vipDailyPts(99)), 13, { TextColor3 = K.C.khaki })
	local pk = Data.vipPerks(v)
	K.label(card, string.format("Seus bônus: +%s%% construção · +%s%% pesquisa · +%s%% treino · +%s%% produção · +%s%% coleta · +%s%% liderança · +%d marchas · término grátis até %s · +%d ajudas",
		pct(pk.build), pct(pk.research), pct(pk.train), pct(pk.prod), pct(pk.gather), pct(pk.leader), pk.marches, U.fmtTime(pk.freeSec), pk.helps), 13)
	if v < Data.VIP_MAX then
		local pn = Data.vipPerks(v + 1)
		K.label(card, string.format("VIP %d: +%s%% construção · +%s%% produção · +%d marchas · término grátis até %s", v + 1, pct(pn.build), pct(pn.prod), pn.marches, U.fmtTime(pn.freeSec)), 12, { TextColor3 = K.C.dim })
	end
	local chestOk = v >= 1 and s.vip.chestDay ~= G.dayNum()
	local b = K.button(card, chestOk and "🎁 Abrir baú VIP diário" or (v < 1 and "Baú VIP: a partir do VIP 1" or "Baú VIP: volte amanhã"), chestOk and "green" or "ghost", function()
		Panels.act("claimVipChest")
	end)
	if not chestOk then
		K.disable(b)
	else
		K.label(card, "Baú de hoje:", 12, { TextColor3 = K.C.khaki })
		K.rewardTiles(card, Data.vipChest(v), 54)
	end
end

function S.lawrenceBlock(c, s)
	local h = Data.heroById("lawrence")
	local top = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 130) })
	local pic = K.new("Frame", { Size = UDim2.fromOffset(120, 120), BackgroundTransparency = 1 }, top)
	Portrait.make(pic, "lawrence")
	local info = K.new("Frame", { Position = UDim2.fromOffset(132, 0), Size = UDim2.new(1, -132, 1, 0), BackgroundTransparency = 1 }, top)
	K.list(info, 2)
	K.label(info, "<b>Campanha do Deserto · " .. h.name .. "</b>", 19, { Font = K.HEAD, TextColor3 = K.C.gold })
	K.label(info, "Comandante Lendário EXCLUSIVO: só sai nestes pacotes. " .. h.bio, 13, { TextColor3 = K.C.khaki })
	K.label(info, "Bônus: " .. Panels.bonusText(h.bonus) .. " · Habilidade: " .. h.skill.name .. " (×" .. h.skill.mult .. ")", 13)
	local total = 0
	for _, pk in Products.LAWRENCE do
		total += pk.robux
	end
	local hd = G.heroData(s, "lawrence")
	K.label(c, string.format("7 pacotes em sequência · total %s Robux · cada um exige o anterior e um nível VIP. Com os 7, Lawrence chega a ★5 (máximo).%s",
		U.fmt(total), hd and (" Você tem: Nv " .. hd.lvl .. " · " .. string.rep("★", hd.stars) .. " · " .. hd.medals .. " insígnias") or ""), 13)
	for i in Products.LAWRENCE do
		local p = Products.byKey["law_" .. i]
		local extra = "Requer VIP " .. p.vip .. (i > 1 and (" e o pacote " .. (i - 1)) or "")
		if p.unlock then
			extra = "LIBERA o comandante · " .. extra
		elseif p.medals > 0 then
			extra = "+" .. p.medals .. " insígnias do Lawrence · " .. extra
		end
		productCard(c, s, p, extra)
	end
end

function S.loginPanel(c, s)
	local k = math.min(7, math.max(1, s.login.streak))
	K.label(c, "<b>Dia " .. s.login.streak .. " seguido</b> · entre todo dia para ganhar pontos VIP e presentes maiores (até o 7º dia).", 16)
	local row = K.row(c, 6)
	for d = 1, 7 do
		local cell = K.frame(row, { Size = UDim2.fromOffset(74, 58), BackgroundColor3 = d <= k and K.C.olive3 or K.C.olive2 })
		K.corner(cell, 8)
		if d == k then
			K.stroke(cell, K.C.gold, 2)
		end
		K.new("TextLabel", { Size = UDim2.fromScale(1, 0.5), BackgroundTransparency = 1, Text = "Dia " .. d, Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper }, cell)
		K.new("TextLabel", { Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.5), BackgroundTransparency = 1, Text = "💎 " .. 20 * d, Font = K.BODY, TextSize = 13, TextColor3 = K.C.gem }, cell)
	end
	K.label(c, "Presente de hoje:", 14, { TextColor3 = K.C.khaki })
	K.rewardTiles(c, G.loginGift(s.login.streak), 58)
	K.label(c, "Pontos VIP de hoje: +" .. Data.vipDailyPts(s.login.streak) .. " (já somados)", 14, { TextColor3 = K.C.gem })
	local b = K.tag("btn:login", K.button(c, s.login.gift and "Resgatar presente" or "Resgatado hoje ✔", s.login.gift and "green" or "ghost", function()
		Panels.act("claimLogin")
	end))
	if not s.login.gift then
		K.disable(b)
	end
end

return S
