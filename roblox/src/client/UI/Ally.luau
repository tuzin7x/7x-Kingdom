-- 7x Kingdom — painel da aliança de jogadores: geral, membros, ajuda, chat e ataque em grupo
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local Lang = require(script.Parent.Parent:WaitForChild("Lang"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))

local A = {}
local cache: any = nil -- último estado vindo do servidor
local loading = false
local lastFetch = 0

local function fetch()
	if loading then
		return
	end
	loading = true
	local ok, data = Net.ally("state", {})
	loading = false
	lastFetch = os.clock()
	if ok and data then
		cache = data
	end
	if Panels.isOpen("alliance") then
		Panels.refresh()
	end
end
A.fetch = fetch

-- algo mudou na aliança (chat, ajuda, ataque): recarrega se o painel estiver aberto
Net.onAlly = function(kind: string)
	if Panels.isOpen("alliance") then
		task.spawn(fetch)
	end
	if A.onEvent then
		A.onEvent(kind)
	end
end
A.onEvent = nil :: ((string) -> ())?

local function op(name: string, args: { [string]: any }?)
	local ok = Net.ally(name, args)
	task.spawn(fetch)
	return ok
end

local function textBox(parent, placeholder: string, max: number, h: number?)
	local box = K.new("TextBox", {
		Size = UDim2.new(1, 0, 0, h or 40), BackgroundColor3 = Color3.fromHex("#1b2015"), TextColor3 = K.C.paper,
		PlaceholderText = placeholder, PlaceholderColor3 = K.C.khaki, Text = "", Font = K.BODY, TextSize = 16,
		ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, LayoutOrder = 0,
	}, parent)
	K.corner(box, 8)
	K.pad(box, 10, 4)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if #box.Text > max then
			box.Text = string.sub(box.Text, 1, max)
		end
	end)
	return box
end

local function roleName(r: number): string
	return r >= 5 and "Líder" or (r >= 4 and "Oficial" or "Membro")
end

-- ---------- sem aliança de jogadores ----------
local function noneView(c, s, st)
	-- faixa de fundação: brasão ao vivo + formulário
	local hero = K.frame(c, { Size = UDim2.new(1, 0, 0, 176), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(hero, 12)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#4a3a22"), Color3.fromHex("#273020")) }, hero)
	K.stroke(hero, K.C.gold, 1.5, 0.4)
	local em = K.emblem(hero, st.tag and #st.tag > 0 and st.tag or "?", 110, { Position = UDim2.fromOffset(16, 16), LayoutOrder = 0 })
	local right = K.frame(hero, { BackgroundTransparency = 1, Position = UDim2.fromOffset(146, 10), Size = UDim2.new(1, -160, 1, -20) })
	K.list(right, 6)
	K.label(right, "Fundar uma aliança", 22, { Font = K.HEAD, TextColor3 = K.C.gold })
	K.label(right, "Ajudem nas filas uns dos outros, conversem e tomem Fortes e a Capital em ataques em grupo.", 13, { TextColor3 = K.C.khaki })
	local boxes = K.frame(right, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38) })
	local tagBox = textBox(boxes, "Sigla (ex.: BRA)", 4, 38)
	tagBox.Size = UDim2.new(0, 150, 1, 0)
	local nameBox = textBox(boxes, "Nome da aliança", 24, 38)
	nameBox.Size = UDim2.new(1, -160, 1, 0)
	nameBox.Position = UDim2.fromOffset(160, 0)
	if st.tag then
		tagBox.Text = st.tag
	end
	if st.name then
		nameBox.Text = st.name
	end
	local emTag = em:FindFirstChild("Tag") :: TextLabel
	tagBox:GetPropertyChangedSignal("Text"):Connect(function()
		emTag.Text = #tagBox.Text > 0 and string.upper(tagBox.Text) or "?"
	end)
	tagBox.FocusLost:Connect(function()
		st.tag = string.upper(tagBox.Text)
		tagBox.Text = st.tag
	end)
	nameBox.FocusLost:Connect(function()
		st.name = nameBox.Text
	end)
	local b = K.button(c, "Fundar aliança · 💎 " .. Data.ALLY_CREATE_GEMS, "gold", function()
		st.tag, st.name = string.upper(tagBox.Text), nameBox.Text
		if op("create", { tag = st.tag, name = st.name }) then
			st.tag, st.name = nil, nil
		end
	end, { Position = UDim2.new(1, -14, 1, -12), AnchorPoint = Vector2.new(1, 1), Parent = hero })
	if s.gems < Data.ALLY_CREATE_GEMS then
		K.disable(b, "Faltam diamantes (💎 " .. Data.ALLY_CREATE_GEMS .. ")")
	end

	K.h(c, "Alianças abertas", 18)
	local list = cache and cache.list or {}
	if not cache then
		K.label(c, "Carregando…", 15)
	elseif #list == 0 then
		K.label(c, "Nenhuma aliança ainda. Funde a primeira!", 15)
	end
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 104), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, a in list do
		local n = a.n or 0
		local full = a.open == false or n >= Data.ALLY_MAX
		local card = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = K.C.olive2 }, grid)
		K.corner(card, 10)
		K.stroke(card, Color3.fromHex("#4a5238"), 1, 0)
		K.emblem(card, a.tag, 62, { Position = UDim2.fromOffset(10, 13) })
		K.new("TextLabel", { Position = UDim2.fromOffset(84, 8), Size = UDim2.new(1, -94, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true,
			Text = "[" .. a.tag .. "] " .. a.name }, card)
		K.new("TextLabel", { Position = UDim2.fromOffset(84, 32), Size = UDim2.new(1, -94, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left,
			Text = "⚔ poder " .. U.fmt(a.power or 0) .. (a.open == false and " · 🔒 fechada" or " · 🔓 aberta") }, card)
		local barBg = K.new("Frame", { Position = UDim2.fromOffset(84, 56), Size = UDim2.new(1, -210, 0, 10), BackgroundColor3 = Color3.fromHex("#1b2015") }, card)
		K.corner(barBg, 5)
		local fill = K.new("Frame", { Size = UDim2.fromScale(math.clamp(n / Data.ALLY_MAX, 0, 1), 1), BackgroundColor3 = full and K.C.red or K.C.green }, barBg)
		K.corner(fill, 5)
		K.new("TextLabel", { Position = UDim2.fromOffset(84, 70), Size = UDim2.new(1, -210, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.dim, TextXAlignment = Enum.TextXAlignment.Left,
			Text = "👥 " .. n .. " / " .. Data.ALLY_MAX .. " membros" }, card)
		local jb = K.button(card, "Entrar", "green", function()
			op("join", { tag = a.tag })
		end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -12), Size = UDim2.fromOffset(108, 36), AutomaticSize = Enum.AutomaticSize.None })
		if full then
			K.disable(jb, n >= Data.ALLY_MAX and "Cheia" or "Fechada")
		end
	end
	K.h(c, "Aliança de oficiais (NPC)", 18)
	Panels.alliancePanel(c, s)
end

-- ---------- abas ----------
local function generalTab(c, s, d)
	local n = 0
	local power = 0
	for _, m in d.members do
		n += 1
		power += m.power or 0
	end
	local head = K.frame(c, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(head, 12)
	K.new("UIGradient", { Color = ColorSequence.new(Color3.fromHex("#4a3a22"), Color3.fromHex("#273020")) }, head)
	K.stroke(head, K.C.gold, 1.5, 0.4)
	K.new("UISizeConstraint", { MinSize = Vector2.new(0, 112) }, head)
	K.emblem(head, d.tag, 80, { Position = UDim2.fromOffset(14, 10) })
	local info = K.frame(head, { BackgroundTransparency = 1, Position = UDim2.fromOffset(110, 0), Size = UDim2.new(1, -122, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.pad(info, 0, 10)
	K.list(info, 4)
	K.label(info, "[" .. d.tag .. "] " .. d.name, 24, { Font = K.HEAD, TextColor3 = K.C.gold })
	K.label(info, string.format("👥 <b>%d/%d</b> membros  ·  ⚔ poder total <b>%s</b>  ·  %s", n, Data.ALLY_MAX, U.fmt(power), d.open and "🔓 aberta" or "🔒 fechada"), 14, { TextColor3 = K.C.khaki })
	K.label(info, "📣 " .. (d.notice ~= "" and d.notice or "Sem aviso no momento."), 15)
	-- presentes de compra dos membros
	local now = G.now()
	local gifts = {}
	for _, g in s.agift and s.agift.list or {} do
		if g.exp > now then
			table.insert(gifts, g)
		end
	end
	local gc = K.card(c, Color3.fromHex("#2c2418"))
	K.stroke(gc, Color3.fromHex("#c9a24a"), 1.2, 0.35)
	K.label(gc, "<b>🎁 Presentes da aliança</b>" .. (#gifts > 0 and ("  ·  " .. #gifts .. " para abrir") or ""), 16, { TextColor3 = Color3.fromHex("#ffe2a0") })
	if #gifts > 0 then
		local strip = K.row(gc, 6)
		for i, g in gifts do
			if i > 12 then
				break
			end
			local t = Data.AGIFT_TIERS[g.tier]
			local cell = K.frame(strip, { Size = UDim2.fromOffset(62, 66), BackgroundColor3 = Color3.fromHex(g.tier == 3 and "#5a4420" or (g.tier == 2 and "#3e4a2a" or "#33362a")) })
			K.corner(cell, 8)
			K.stroke(cell, Color3.fromHex(g.tier == 3 and "#f0c050" or "#8a8a62"), 1, 0.2)
			K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, Text = t.ic, TextSize = 28 }, cell)
			K.new("TextLabel", { Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextColor3 = K.C.khaki, Text = U.fmtTime(g.exp - now) }, cell)
		end
		local ob = K.button(gc, "🎁 Abrir todas", "green", function()
			Panels.act("agiftOpen", { id = 0 })
		end)
		K.glow(ob)
		K.tag("btn:agiftOpen", ob)
	end
	local parts = {}
	for _, t in Data.AGIFT_TIERS do
		table.insert(parts, t.ic .. " " .. t.name .. ": " .. K.rewardText(t.rew))
	end
	K.label(gc, "Quando alguém da aliança compra um pacote, todos ganham uma caixa (quem comprou não aparece). Ela some em " .. Data.AGIFT_HOURS .. " h.", 12, { TextColor3 = K.C.dim })
	K.label(gc, table.concat(parts, "\n"), 12, { TextColor3 = K.C.khaki })
	-- Fortes dominados
	local fl = {}
	for _, fid in cache.forts or {} do
		local fo = U.find(Data.FORTS, function(f)
			return f.id == fid
		end)
		if fo then
			table.insert(fl, "★ " .. fo.name .. ": " .. fo.buffText)
		end
	end
	K.label(c, #fl > 0 and ("<b>Territórios da aliança</b>\n" .. table.concat(fl, "\n")) or "A aliança ainda não domina nenhum Forte. Organize um ataque em grupo!", 14, { TextColor3 = #fl > 0 and K.C.gold or K.C.khaki })
	K.label(c, "Ajudas por tarefa: <b>" .. G.maxHelps(s) .. "</b> · cada ajuda corta 1% do tempo (mínimo 1 min)", 14)
	local row = K.row(c, 8)
	if s.giftReady then
		K.button(row, "🎁 Suprimentos", "green", function()
			Panels.act("claimGift")
		end)
	end
	K.button(row, "Pedir ajuda em todas as filas", "blue", function()
		for _, q in G.queues(s) do
			if q.q and not q.q.ask then
				Net.act("askHelp", { kind = q.kind, i = q.i })
			end
		end
		task.spawn(fetch)
	end)
	local me = d.members[tostring(cache.me)]
	if me and me.role >= 4 then
		local form = K.card(c)
		K.label(form, "<b>Administração</b>", 15)
		local nb = textBox(form, "Novo aviso para a aliança", 200, 56)
		local r2 = K.row(form, 8)
		K.button(r2, "Salvar aviso", "gold", function()
			op("settings", { notice = nb.Text })
		end)
		K.button(r2, d.open and "Fechar entradas" or "Abrir entradas", "ghost", function()
			op("settings", { open = not d.open })
		end)
	end
	K.button(c, "Sair da aliança", "red", function()
		op("leave")
	end)
end

-- Posto de Intendência: escolher recurso e quantidade para um membro
local function assistForm(card, s, st, e)
	local box = K.card(card, Color3.fromHex("#2a2f20"))
	K.stroke(box, K.C.gold, 1, 0.5)
	st.aRes = st.aRes or "food"
	local rr = K.row(box, 6)
	for _, r in Data.ASSIST_RES do
		K.tag("btn:assist-" .. r, K.button(rr, Data.RES_ICON[r] .. " " .. Data.RES_NAME[r], st.aRes == r and "gold" or "ghost", function()
			st.aRes, st.aAmt = r, nil
			Panels.refresh()
		end, { TextSize = 13 }))
	end
	local mx = G.assistMax(s, st.aRes)
	local amt = math.min(st.aAmt or math.min(mx, 10000), mx)
	local ar = K.row(box, 6)
	for _, f in { { "10%", 0.1 }, { "25%", 0.25 }, { "50%", 0.5 }, { "Máximo", 1 } } do
		local v = math.floor(mx * f[2])
		local b = K.button(ar, f[1] .. " · " .. U.fmt(v), amt == v and "blue" or "ghost", function()
			st.aAmt = v
			Panels.refresh()
		end, { TextSize = 12 })
		if v < Data.ASSIST_MIN then
			K.disable(b, "Pouco")
		end
	end
	K.label(box, string.format("Enviar <b>%s %s</b> · chegam <b>%s</b> (%d%% ficam no transporte)", Data.RES_ICON[st.aRes], U.fmt(amt), U.fmt(G.assistGot(amt)), math.floor(Data.ASSIST_TAX * 100 + 0.5)), 14)
	K.label(box, "Limite de hoje: " .. U.fmt(G.assistLeft(s)) .. " de " .. U.fmt(Data.assistCap(G.castle(s))) .. " (Petróleo pesa 2,5× e Ouro 8×)", 12, { TextColor3 = K.C.dim })
	local row = K.row(box, 8)
	local go = K.tag("btn:assist-send", K.button(row, "📦 Enviar para " .. e.m.name, "green", function()
		local ok = Net.ally("assist", { to = e.uid, res = st.aRes, amt = amt })
		if ok then
			st.assistTo, st.aAmt = nil, nil
		end
		Panels.refresh()
	end))
	if amt < Data.ASSIST_MIN then
		K.disable(go, "Mínimo " .. U.fmt(Data.ASSIST_MIN))
	end
	K.button(row, "Cancelar", "ghost", function()
		st.assistTo = nil
		Panels.refresh()
	end)
end

local function membersTab(c, s, d, st)
	local myRole = (d.members[tostring(cache.me)] or {}).role or 0
	if Panels.hooks.reinfBoard then
		Panels.hooks.reinfBoard(c, s)
	end
	-- últimas remessas do Posto de Intendência
	local lg = s.assist and s.assist.log or {}
	if #lg > 0 then
		local box = K.card(c, Color3.fromHex("#33301f"))
		K.label(box, "📦 <b>Posto de Intendência</b> · últimas remessas", 15, { TextColor3 = K.C.gold })
		for i = 1, math.min(4, #lg) do
			local x = lg[i]
			local ago = math.max(0, G.now() - x.t)
			local when = ago < 60 and "instantes" or (ago < 3600 and (math.floor(ago / 60) .. " min") or (math.floor(ago / 3600) .. " h"))
			K.label(box, string.format("%s %s %s de %s %s <font color=\"#9a9a86\">· há %s</font>", x.dir == "in" and "⬇️ Recebeu" or "⬆️ Mandou", Data.RES_ICON[x.res] or "", U.fmt(x.amt), Data.RES_NAME[x.res] or "?", x.dir == "in" and ("de <b>" .. x.name .. "</b>") or ("para <b>" .. x.name .. "</b>"), when), 13)
		end
	end
	local list = {}
	for k, m in d.members do
		table.insert(list, { uid = tonumber(k), m = m })
	end
	table.sort(list, function(a, b)
		if a.m.role ~= b.m.role then
			return a.m.role > b.m.role
		end
		return (a.m.power or 0) > (b.m.power or 0)
	end)
	for _, e in list do
		local card = K.card(c, e.uid == cache.me and K.C.olive3 or nil)
		K.label(card, string.format("<b>%s</b> · %s · poder %s", e.m.name, roleName(e.m.role), U.fmt(e.m.power or 0)), 15)
		if e.uid ~= cache.me then
			if st.assistTo == e.uid then
				assistForm(card, s, st, e)
			else
				local b = K.tag("btn:assist", K.button(card, "📦 Enviar recursos", "ghost", function()
					st.assistTo = e.uid
					Panels.refresh()
				end, { TextSize = 13 }))
				if G.castle(s) < Data.ASSIST_HQ then
					K.disable(b, "Posto de Intendência no QG " .. Data.ASSIST_HQ)
				end
			end
			if Panels.hooks.reinfButton and st.assistTo ~= e.uid then
				Panels.hooks.reinfButton(card, s, st, e)
			end
		end
		if e.uid ~= cache.me and myRole >= 4 then
			local r = K.row(card, 8)
			if d.leader == cache.me then
				K.button(r, e.m.role >= 4 and "Rebaixar" or "Promover a oficial", "ghost", function()
					op("promote", { uid = e.uid })
				end)
			end
			if e.m.role < myRole then
				K.button(r, "Expulsar", "red", function()
					op("kick", { uid = e.uid })
				end)
			end
		end
	end
end

local function helpTab(c, s)
	local helps = cache.helps or {}
	local others = 0
	for _, h in helps do
		if not h.mine and not h.helped then
			others += 1
		end
	end
	local b = K.button(c, "🤝 Ajudar todos (" .. others .. ")", "green", function()
		op("helpAll")
	end)
	if others == 0 then
		K.disable(b, "Nenhum pedido aberto")
	end
	if #helps == 0 then
		K.label(c, "Nenhum pedido de ajuda agora. Peça ajuda nas suas filas para acelerar.", 15)
	end
	for _, h in helps do
		local card = K.card(c, h.mine and K.C.olive3 or nil)
		local n = h.helpers and #h.helpers or 0
		K.label(card, "<b>" .. h.name .. "</b> · " .. tostring(h.label), 15)
		K.bar(card, n / math.max(1, h.max or 1), K.C.blue)
		K.label(card, n .. "/" .. (h.max or 0) .. " ajudas", 13, { TextColor3 = K.C.khaki })
		if not h.mine and not h.helped and n < (h.max or 0) then
			K.button(card, "Ajudar", "green", function()
				op("help", { id = h.id })
			end)
		end
	end
end

local function chatTab(c, s, st)
	local box = K.card(c, Color3.fromHex("#1b2015"))
	local msgs = cache.chat or {}
	if #msgs == 0 then
		K.label(box, "Nenhuma mensagem ainda. Diga olá!", 14, { TextColor3 = K.C.khaki })
	end
	for _, m in msgs do
		local mine = m.uid == cache.me
		if m.sys then
			K.label(box, string.format('<font color="#9be07a"><i>%s · %s</i></font>', m.text, os.date("%H:%M", m.t or 0)), 14)
		else
			Lang.keep(K.label(box, string.format('<font color="%s"><b>%s</b></font> <font color="#8f9a7a">%s</font>\n%s', mine and "#e9b949" or "#9cc8ff", m.name, os.date("%H:%M", m.t or 0), m.text), 15))
		end
	end
	if cache.chatOk == false then
		K.label(c, "O chat está desligado nas configurações da sua conta Roblox.", 14, { TextColor3 = K.C.khaki })
		return
	end
	local input = textBox(c, "Escreva para a aliança…", 200)
	input.Text = st.draft or ""
	input.FocusLost:Connect(function(enter)
		st.draft = input.Text
		if enter and #input.Text > 0 then
			local text = input.Text
			st.draft = ""
			op("chat", { text = text })
		end
	end)
	K.button(c, "Enviar", "gold", function()
		local text = input.Text
		if #text > 0 then
			st.draft = ""
			op("chat", { text = text })
		end
	end)
end

-- escolhe comandante livre e completa a tropa até a liderança
local function picker(c, s, st, onSend: (string, any) -> ())
	local idle = {}
	for _, h in s.heroes do
		if not G.heroBusy(s, h.id) then
			table.insert(idle, h)
		end
	end
	if #idle == 0 then
		K.label(c, "Todos os comandantes estão ocupados.", 14)
		return
	end
	st.hero = st.hero and not G.heroBusy(s, st.hero) and st.hero or idle[1].id
	local row = K.row(c, 6)
	for _, h in idle do
		local b = K.new("TextButton", { Size = UDim2.fromOffset(58, 58), BackgroundColor3 = h.id == st.hero and K.C.gold or K.C.olive2, Text = "", LayoutOrder = #row:GetChildren() }, row)
		K.corner(b, 8)
		local inner = K.new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1 }, b)
		Portrait.make(inner, h.id)
		b.Activated:Connect(function()
			st.hero = h.id
			Panels.refresh()
		end)
	end
	local hd = G.heroData(s, st.hero)
	local lead = G.leadership(s, hd)
	local troops, left = {}, lead
	local keys = table.clone(Data.TROOP_KEYS)
	table.sort(keys, function(a, b)
		return Data.troopTier(a) > Data.troopTier(b)
	end)
	for _, k in keys do
		local n = math.min(s.troops[k] or 0, left)
		if n > 0 then
			troops[k] = n
			left -= n
		end
	end
	K.label(c, Data.heroById(st.hero).name .. " · liderança " .. U.fmt(lead) .. " · tropas: " .. G.fmtTroops(troops), 14)
	local sb = K.button(c, "Enviar para o ataque em grupo", "red", function()
		onSend(st.hero, troops)
	end)
	if G.sumTroops(troops) == 0 then
		K.disable(sb, "Sem tropas na base")
	end
end

-- tecnologia da aliança: doações, níveis, maiores doadores e Loja de Honra
local function techTab(c, s, st, d)
	local tech = d.tech or {}
	local left = G.donateLeft(s)
	local cost = Data.allyDonateCost(G.castle(s))
	local head = K.card(c, Color3.fromHex("#2a3a4a"))
	K.label(head, string.format("🔬 Cada doação soma <b>%d pontos</b> na tecnologia escolhida e dá <b>%d de Honra</b> para você. Doações hoje: <b>%d/%d</b>   ·   🎖️ Honra: <b>%s</b>",
		Data.ALLY_DON_PTS, Data.ALLY_DON_PTS / 10, Data.ALLY_DON_MAX - left, Data.ALLY_DON_MAX, U.fmt(s.honor or 0)), 15)
	local crit = {}
	for _, cr in Data.ALLY_DON_CRIT do
		table.insert(crit, string.format("%d%% de chance de ×%d", math.floor(cr.chance * 100 + 0.5), cr.mult))
	end
	K.label(head, "Custo por doação: " .. K.rewardText(cost) .. "   ·   Crítico: " .. table.concat(crit, ", "), 13, { TextColor3 = K.C.khaki })
	if st.donRes then
		local r = st.donRes
		K.label(head, string.format("%s +%d pontos · +%d Honra%s", r.mult > 1 and ("💥 CRÍTICO ×" .. r.mult .. "!") or "✔", r.pts, r.honor, r.up and ("  ·  ⬆️ nível " .. r.lvl .. "!") or ""), 15, { TextColor3 = r.mult > 1 and K.C.gold or Color3.fromHex("#9be07a") })
	end
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 118), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, t in Data.ALLY_TECH do
		local e = tech[t.id] or { lvl = 0, pts = 0 }
		local maxed = (e.lvl or 0) >= t.max
		local need = Data.allyTechNeed(e.lvl or 0)
		local card = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = K.C.olive2 }, grid)
		K.corner(card, 10)
		K.stroke(card, maxed and K.C.gold or Color3.new(0, 0, 0), maxed and 2 or 1, maxed and 0 or 0.6)
		local ic = K.new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Color3.fromHex("#3d5a80") }, card)
		K.round(ic)
		K.stroke(ic, K.C.gold, 1.5, 0.3)
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = t.icon, TextSize = 28 }, ic)
		K.new("TextLabel", { Position = UDim2.fromOffset(72, 8), Size = UDim2.new(1, -80, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.C.paper, TextScaled = true,
			Text = t.name .. "  Nv " .. (e.lvl or 0) .. "/" .. t.max }, card)
		local now = (e.lvl or 0) * t.per * 100
		K.new("TextLabel", { Position = UDim2.fromOffset(72, 30), Size = UDim2.new(1, -80, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.C.khaki, RichText = true, TextScaled = true,
			Text = string.format("+%s%% %s%s", U.fmt(now), t.desc, maxed and "" or string.format(" → <font color='#9be07a'>+%s%%</font>", U.fmt(now + t.per * 100))) }, card)
		local bg = K.new("Frame", { Position = UDim2.fromOffset(72, 52), Size = UDim2.new(1, -82, 0, 10), BackgroundColor3 = Color3.fromHex("#1b2015") }, card)
		K.corner(bg, 5)
		local fill = K.new("Frame", { Size = UDim2.fromScale(maxed and 1 or math.clamp((e.pts or 0) / need, 0, 1), 1), BackgroundColor3 = maxed and K.C.gold or Color3.fromHex("#5aa0d8") }, bg)
		K.corner(fill, 5)
		K.new("TextLabel", { Position = UDim2.fromOffset(72, 62), Size = UDim2.new(1, -82, 0, 14), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = K.C.dim,
			Text = maxed and "MÁXIMO" or (U.fmt(e.pts or 0) .. " / " .. U.fmt(need)) }, card)
		local b = K.new("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -8), Size = UDim2.fromOffset(120, 32), BackgroundColor3 = (maxed or left <= 0) and Color3.fromHex("#3a3a32") or K.C.blue,
			Font = K.BOLD, TextSize = 15, TextColor3 = K.C.paper, Text = maxed and "Completa" or (left <= 0 and "Volte amanhã" or "🤝 Doar"), AutoButtonColor = not maxed and left > 0 }, card)
		K.corner(b, 8)
		K.tag("btn:donate-" .. t.id, b)
		K.squish(b)
		b.Activated:Connect(function()
			if maxed or left <= 0 then
				return
			end
			local ok, res = Net.ally("donate", { tech = t.id })
			if ok and type(res) == "table" then
				st.donRes = res
			end
			task.spawn(fetch)
			Panels.refresh()
		end)
	end
	-- maiores doadores
	local list = {}
	for k, m in d.members do
		if (m.don or 0) > 0 then
			table.insert(list, { name = m.name or k, don = m.don })
		end
	end
	table.sort(list, function(a, b)
		return a.don > b.don
	end)
	if #list > 0 then
		K.h(c, "Maiores doadores", 17)
		for i = 1, math.min(5, #list) do
			K.label(c, string.format("%s <b>%s</b> · %s pontos", ({ "🥇", "🥈", "🥉" })[i] or ("#" .. i), list[i].name, U.fmt(list[i].don)), 14)
		end
	end
	-- Loja de Honra
	K.h(c, "🎖️ Loja de Honra", 17)
	local shop = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.fromOffset(118, 132), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, shop)
	for i, e in Data.HONOR_SHOP do
		local it = Data.ITEMS[e.k]
		local cell = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = K.C.olive2 }, shop)
		K.corner(cell, 10)
		K.stroke(cell, Color3.new(0, 0, 0), 1, 0.6)
		local tiles = K.rewardTiles(cell, { items = { [e.k] = e.n } }, 64)
		tiles.Position = UDim2.fromOffset(27, 6)
		tiles.Size = UDim2.fromOffset(64, 64)
		K.new("TextLabel", { Position = UDim2.fromOffset(4, 72), Size = UDim2.new(1, -8, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextColor3 = K.C.khaki, TextScaled = true, Text = it and it.name or e.k }, cell)
		local can = (s.honor or 0) >= e.cost
		local b = K.new("TextButton", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -12, 0, 30), BackgroundColor3 = can and K.C.gold or Color3.fromHex("#3a3a32"),
			Font = K.BOLD, TextSize = 14, TextColor3 = can and K.C.ink or K.C.dim, Text = "🎖️ " .. U.fmt(e.cost), AutoButtonColor = can }, cell)
		K.corner(b, 8)
		K.tag("btn:honor-" .. i, b)
		K.squish(b)
		b.Activated:Connect(function()
			if can then
				Panels.act("honorBuy", { i = i })
			end
		end)
	end
end

local function rallyTab(c, s, st)
	K.label(c, "Ataque em grupo: um membro escolhe um Forte ou a Capital, e todos têm " .. Data.RALLY_WAIT .. " s para mandar tropas. As tropas lutam juntas e o Forte vira da aliança.", 14, { TextColor3 = K.C.khaki })
	local rallies = cache.rallies or {}
	for _, r in rallies do
		local card = K.card(c, K.C.olive3)
		local n, tot = 0, 0
		for uid, p in r.parts do
			n += 1
			tot += G.sumTroops(p.troops)
		end
		local left = math.max(0, (r.launch or 0) - G.now())
		K.label(card, "<b>⚔ " .. tostring(r.target) .. "</b> · líder " .. tostring(r.leaderName), 16)
		K.label(card, string.format("%d participante(s) · %s tropas · parte em %s", n, U.fmt(tot), U.fmtTime(left)), 14)
		if not s.rallies[r.rid] and left > 2 then
			if st.join == r.rid then
				picker(card, s, st, function(hero, troops)
					if op("rallyJoin", { rid = r.rid, hero = hero, troops = troops }) then
						st.join = nil
					end
				end)
			else
				K.button(card, "Participar", "red", function()
					st.join = r.rid
					Panels.refresh()
				end)
			end
		elseif s.rallies[r.rid] then
			K.label(card, "✔ Suas tropas estão neste ataque", 14, { TextColor3 = K.C.green })
		end
	end
	K.h(c, "Novo ataque em grupo", 18)
	local mine = {}
	for _, fid in cache.forts or {} do
		mine[fid] = true
	end
	for _, fo in Data.FORTS do
		local card = K.card(c)
		K.label(card, "<b>" .. fo.name .. "</b> · Nv " .. fo.lvl .. " · " .. fo.buffText, 15)
		if mine[fo.id] then
			K.label(card, "★ Já é da sua aliança", 14, { TextColor3 = K.C.gold })
		elseif st.start == fo.id then
			picker(card, s, st, function(hero, troops)
				if op("rallyStart", { fid = fo.id, hero = hero, troops = troops }) then
					st.start = nil
				end
			end)
		else
			K.button(card, "Organizar ataque", "gold", function()
				st.start = fo.id
				Panels.refresh()
			end)
		end
	end
end

function A.panel(c, s, st)
	if not cache or os.clock() - lastFetch > 15 then
		task.spawn(fetch)
	end
	if not G.realAlly(s) then
		noneView(c, s, st)
		return
	end
	if not cache or not cache.doc then
		K.label(c, "Carregando a aliança…", 15)
		return
	end
	local d = cache.doc
	st.tab = st.tab or "geral"
	local helps = 0
	for _, h in cache.helps or {} do
		if not h.mine and not h.helped then
			helps += 1
		end
	end
	local row = K.row(c, 6)
	for _, t in { { "geral", "Geral" }, { "membros", "Membros" }, { "ajuda", "Ajuda" .. (helps > 0 and (" (" .. helps .. ")") or "") }, { "chat", "Chat" }, { "tech", "🔬 Tecnologia" }, { "rally", "⚔ Ataque em grupo" .. (#(cache.rallies or {}) > 0 and (" (" .. #cache.rallies .. ")") or "") } } do
		K.button(row, t[2], st.tab == t[1] and "gold" or "ghost", function()
			st.tab = t[1]
			Panels.refresh()
		end)
	end
	if st.tab == "membros" then
		membersTab(c, s, d, st)
	elseif st.tab == "ajuda" then
		helpTab(c, s)
	elseif st.tab == "chat" then
		chatTab(c, s, st)
	elseif st.tab == "rally" then
		rallyTab(c, s, st)
	elseif st.tab == "tech" then
		techTab(c, s, st, d)
	else
		generalTab(c, s, d)
	end
end

return A
