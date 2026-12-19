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
	return "R$ " .. U.fmt(p.robux)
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

-- valor do pacote comparado a comprar Diamantes avulsos (100 💎 por R$ 80)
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
	for _, t in { { "gems", "💎 Diamantes" }, { "hq", "Ofertas do QG" }, { "vip", "VIP" }, { "lawrence", "Lawrence" } } do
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
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#2f4a5e"), Color3.fromHex("#1c2620")) }, card)
			K.stroke(card, K.C.gem, 1.5, 0.55)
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
			K.button(card, price(p), "gem", function()
				Net.buy(p.key)
				task.wait(0.3)
				Panels.refresh()
			end)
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
	end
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
	K.label(c, string.format("7 pacotes em sequência · total R$ %s · cada um exige o anterior e um nível VIP. Com os 7, Lawrence chega a ★5 (máximo).%s",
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
