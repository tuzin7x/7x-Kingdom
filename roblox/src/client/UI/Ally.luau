-- 7x Kingdom — painel da aliança de jogadores: geral, membros, ajuda, chat e ataque em grupo
-- Visual "cartoon sofisticado": vitrine com o brasão grande entre raios, cartões de membro com retrato
-- e cargo, barras em gomos e selos. As ações, o servidor e as tags são os mesmos de antes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Fx = require(script.Parent:WaitForChild("Fx"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local Lang = require(script.Parent.Parent:WaitForChild("Lang"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))

local A = {}
local cache: any = nil -- último estado vindo do servidor
local loading = false
local lastFetch = 0
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local NAVY = Color3.fromHex("#16223a")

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

-- campo de texto embutido: fundo escuro com fio dourado
local function textBox(parent, placeholder: string, max: number, h: number?)
	local box = K.new("TextBox", {
		Size = UDim2.new(1, 0, 0, h or 40), BackgroundColor3 = Color3.fromHex("#0a1222"), TextColor3 = K.C.paper,
		PlaceholderText = placeholder, PlaceholderColor3 = Color3.fromHex("#8f9bb3"), Text = "", Font = K.BODY, TextSize = 16,
		ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, LayoutOrder = 0,
	}, parent)
	K.corner(box, 9)
	K.pad(box, 10, 4)
	K.new("UIStroke", { Color = Color3.fromHex("#d9a843"), Thickness = 1.2, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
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
-- cor e ícone de cada cargo (selo do retrato e pílula)
local function roleLook(r: number): (string, string)
	if r >= 5 then
		return "👑", "#9a6a12"
	elseif r >= 4 then
		return "⭐", "#4a5f86"
	end
	return "🎖️", "#6a4a2c"
end

-- ---------- peças comuns ----------
-- bloco escuro com fio dourado (o degradê de relevo é o de K.card)
local function block(c, tint: string?)
	local b = K.card(c, Color3.fromHex(tint or "#1e3152"))
	local st = b:FindFirstChild("Borda")
	if st and st:IsA("UIStroke") then
		st.Transparency = 0.3
	end
	return b
end
-- cabeçalho de bloco: medalhão com ícone, título e pílulas à direita
local function blockHead(card, icon: string, title: string, color: string?, pills: { { string } }?)
	local h = K.frame(card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34) })
	K.medal(h, icon, 32, color, { Position = UDim2.fromOffset(0, 1) })
	K.new("TextLabel", {
		Position = UDim2.fromOffset(40, 0), Size = UDim2.new(pills and 0.6 or 1, -40, 1, 0), BackgroundTransparency = 1, Text = title, Font = K.HEAD, TextSize = 19,
		TextColor3 = Color3.fromHex("#ffe7a8"), TextXAlignment = Enum.TextXAlignment.Left, TextStrokeColor3 = Color3.fromHex("#1a1206"), TextStrokeTransparency = 0.4, TextTruncate = Enum.TextTruncate.AtEnd,
	}, h)
	if pills then
		local r = K.frame(h, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0.4, 0, 0, 24) })
		K.list(r, 6, true, Enum.HorizontalAlignment.Right)
		for _, p in pills do
			K.pill(r, p[1], p[2])
		end
	end
	return h
end
-- barra em gomos (n divisões)
local function segBar(parent, frac: number, n: number, color: Color3, h: number?)
	local bg, fg = K.bar(parent, frac, color, h or 12)
	for i = 1, math.min(n, 20) - 1 do
		K.new("Frame", { Position = UDim2.new(i / n, -1, 0, 1), Size = UDim2.new(0, 2, 1, -2), BackgroundColor3 = Color3.fromHex("#0a1120"), BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 3 }, bg)
	end
	return bg, fg
end
-- retrato do membro com moldura de ouro e selo do cargo no canto
local function memberPic(parent, name: string, role: number, size: number, props: { [string]: any }?)
	local ring = K.new("Frame", { Name = "Moldura", Size = UDim2.fromOffset(size, size), BorderSizePixel = 0 }, parent)
	K.gold(ring, 135)
	K.new("UICorner", { CornerRadius = UDim.new(0.22, 0) }, ring)
	K.new("UIStroke", { Color = Color3.fromHex("#2a1804"), Thickness = 1, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
	K.avatar(ring, name, role, size - 6, { Position = UDim2.fromOffset(3, 3) })
	local icon, col = roleLook(role)
	local m = K.medal(ring, icon, math.max(18, math.floor(size * 0.36)), col, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -3, 1, -3), ZIndex = 6 })
	Fx.lift(m, 6)
	K.set(ring, props)
	return ring
end
-- linha de nome + pílulas (nome nunca é traduzido)
local function nameLine(parent, name: string, size: number?)
	local r = K.row(parent, 6)
	local l = K.new("TextLabel", {
		Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = name, Font = K.HEAD, TextSize = size or 19,
		TextColor3 = Color3.fromHex("#fff4d6"), TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.3, LayoutOrder = 0,
	}, r)
	Lang.keep(l)
	return r
end
-- cartão com retrato fora do fluxo à esquerda (o conteúdo vai na lista à direita)
local function sideCard(c, left: number, right: number, minH: number, top: string, bottom: string, edge: string)
	local card = K.frame(c, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE })
	K.corner(card, 12)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(top), Color3.fromHex(bottom)) }, card)
	K.new("UIStroke", { Name = "Borda", Color = Color3.fromHex(edge), Thickness = 1.4, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	K.new("UISizeConstraint", { MinSize = Vector2.new(0, minH) }, card)
	K.new("UIPadding", { PaddingLeft = UDim.new(0, left), PaddingRight = UDim.new(0, right), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, card)
	K.list(card, 5)
	local overlay = K.frame(card, { Name = "Fora", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = -1 })
	return card, overlay
end

-- vitrine: brasão grande entre raios dourados sobre um pedestal; à direita a ficha (devolve a ficha e o brasão)
local function vitrine(c, tag: string, h: number, crestW: number)
	local col = K.emblemColor(tag)
	local top = K.frame(c, { Name = "Vitrine", Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = WHITE })
	K.corner(top, 14)
	K.new("UIGradient", { Rotation = 20, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, col:Lerp(BLACK, 0.1)), ColorSequenceKeypoint.new(0.36, col:Lerp(NAVY, 0.62)), ColorSequenceKeypoint.new(1, Color3.fromHex("#0e1729")),
	}) }, top)
	K.ornate(top, 14, 12)
	local clip = K.new("Frame", { Name = "Recorte", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true }, top)
	-- marca d'água: a sigla bem grande e apagada à direita, e faixas de luz inclinadas
	K.new("TextLabel", {
		Name = "Marca", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(300, 150), BackgroundTransparency = 1,
		Text = tag, Font = K.HEAD, TextScaled = true, TextColor3 = WHITE, TextTransparency = 0.94,
	}, clip)
	for i, x in { 0.3, 0.37 } do
		K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.5), Size = UDim2.new(0, i == 1 and 46 or 18, 2, 0), Rotation = 24, BackgroundColor3 = WHITE, BackgroundTransparency = 0.95, BorderSizePixel = 0 }, clip)
	end
	local stage = K.new("Frame", { Name = "Palco", Position = UDim2.fromOffset(8, 6), Size = UDim2.new(0, 196, 1, -12), BackgroundTransparency = 1, ZIndex = 2 }, clip)
	local warm = Color3.fromHex("#ffe9a8"):Lerp(col, 0.2)
	local rays = Fx.rays(stage, { n = 12, color = warm, len = 380, width = 52, z = 2, alpha = 0.66, period = 28 })
	rays.Position = UDim2.fromScale(0.5, 0.44)
	local glow = Fx.glow(stage, 220, Color3.fromHex("#fff0b0"):Lerp(col, 0.15), 2, 0.85)
	glow.Position = UDim2.fromScale(0.5, 0.44)
	local sp = Fx.sparkles(stage, 6, 86, Color3.fromHex("#fff4c2"), 3)
	sp.Position = UDim2.fromScale(0.5, 0.44)
	-- pedestal de pedra clara com aro dourado
	local floor = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(170, 30), BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, ZIndex = 3 }, stage)
	K.round(floor)
	local disc = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -35), Size = UDim2.fromOffset(156, 26), BackgroundColor3 = WHITE, ZIndex = 3 }, stage)
	K.round(disc)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#e9e2cf"), Color3.fromHex("#8f8670")) }, disc)
	K.new("UIStroke", { Color = Color3.fromHex("#e9b949"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, disc)
	local crest = K.crest(stage, tag, crestW, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -38), ZIndex = 4 }, { crown = true, laurel = true })
	local info = K.new("Frame", { Name = "Ficha", Position = UDim2.fromOffset(214, 12), Size = UDim2.new(1, -228, 1, -24), BackgroundTransparency = 1, ZIndex = 3 }, clip)
	return info, crest, top
end
-- título grande da ficha com filete dourado e losango
local function fichaTitle(info, text: string, keep: boolean)
	local nm = K.new("TextLabel", {
		Name = "Nome", Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Text = text, Font = K.HEAD, TextScaled = true, TextColor3 = Color3.fromHex("#fff6dc"),
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, LayoutOrder = 1,
	}, info)
	K.new("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 16 }, nm)
	K.new("UIStroke", { Color = Color3.fromHex("#1a0f04"), Thickness = 2, Transparency = 0.1 }, nm)
	if keep then
		Lang.keep(nm)
	end
	local rule = K.new("Frame", { Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3, LayoutOrder = 2 }, info)
	K.new("UIGradient", { Color = K.GOLD, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 1) }) }, rule)
	local dia = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(10, 10), Rotation = 45, ZIndex = 4 }, rule)
	K.gold(dia, 135)
	return nm
end

-- ---------- sem aliança de jogadores ----------
local function noneView(c, s, st)
	-- convite do amigo que trouxe você ao jogo (vale mesmo se a aliança dele estiver fechada)
	local fr = s.friend
	if fr and fr.tag and G.friendInvite(s, fr.tag) then
		local box = block(c, "#1f4a2a")
		blockHead(box, "🤝", "Convite de " .. fr.name, "#2a7a3a", { { "aliança do seu amigo", "#2a5a32" } })
		local row = K.frame(box, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 78) })
		K.crest(row, fr.tag, 56, { Position = UDim2.fromOffset(4, 10) }, { crown = true })
		K.new("TextLabel", { Position = UDim2.fromOffset(74, 4), Size = UDim2.new(1, -290, 1, -8), Font = K.BODY, BackgroundTransparency = 1, TextSize = 14, TextWrapped = true, RichText = true,
			TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = "<b>" .. fr.name .. "</b> está na aliança <b>[" .. fr.tag .. "]</b>. Entre para jogarem juntos: ajuda nas filas, chat e ataques em grupo." }, row)
		K.shine(K.tag("btn:friend-join", K.button(row, "Entrar em [" .. fr.tag .. "]", "green", function()
			op("join", { tag = fr.tag })
		end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(200, 44), AutomaticSize = Enum.AutomaticSize.None, TextSize = 16 })), 3)
	end
	-- vitrine de fundação: brasão ao vivo entre raios + formulário
	local info, em = vitrine(c, st.tag and #st.tag > 0 and st.tag or "?", 206, 104)
	K.list(info, 6)
	fichaTitle(info, "Fundar uma aliança", false)
	K.label(info, "Ajudem nas filas uns dos outros, conversem e tomem Fortes e a Capital em ataques em grupo.", 13, { TextColor3 = K.C.khaki, LayoutOrder = 3 })
	local boxes = K.frame(info, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38), LayoutOrder = 4 })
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
	local brow = K.frame(info, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 5 })
	local b = K.button(brow, "Fundar aliança · 💎 " .. Data.ALLY_CREATE_GEMS, "gold", function()
		st.tag, st.name = string.upper(tagBox.Text), nameBox.Text
		if op("create", { tag = st.tag, name = st.name }) then
			st.tag, st.name = nil, nil
		end
	end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2), Size = UDim2.fromOffset(0, 38), TextSize = 17 })
	if s.gems < Data.ALLY_CREATE_GEMS then
		K.disable(b, "Faltam diamantes (💎 " .. Data.ALLY_CREATE_GEMS .. ")")
	else
		K.shine(b, 3)
	end

	K.section(c, "Alianças abertas", "🏳️")
	local list = cache and cache.list or {}
	if not cache then
		K.label(c, "Carregando…", 15)
	elseif #list == 0 then
		K.label(c, "Nenhuma aliança ainda. Funde a primeira!", 15)
	end
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 108), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, a in list do
		local n = a.n or 0
		local full = a.open == false or n >= Data.ALLY_MAX
		local col = K.emblemColor(a.tag)
		local card = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = WHITE }, grid)
		K.corner(card, 12)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(col:Lerp(NAVY, 0.55), Color3.fromHex("#101a2e")) }, card)
		K.new("UIStroke", { Color = Color3.fromHex("#d9a843"), Thickness = 1.3, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		K.crest(card, a.tag, 58, { Position = UDim2.fromOffset(12, 10) }, { crown = true })
		local nm = K.new("TextLabel", { Position = UDim2.fromOffset(84, 6), Size = UDim2.new(1, -94, 0, 26), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextColor3 = Color3.fromHex("#fff4d6"), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.4, Text = "[" .. a.tag .. "] " .. a.name }, card)
		Lang.keep(nm)
		local pills = K.frame(card, { BackgroundTransparency = 1, Position = UDim2.fromOffset(84, 34), Size = UDim2.new(1, -94, 0, 22) })
		K.list(pills, 6, true)
		K.pill(pills, U.fmt(a.power or 0), "#4a2a2a", "⚔️")
		K.pill(pills, a.open == false and "fechada" or "aberta", a.open == false and "#5a2a22" or "#2a5a32", a.open == false and "🔒" or "🔓")
		local bar = segBar(card, n / Data.ALLY_MAX, 10, full and K.C.red or K.C.green, 10)
		bar.Position = UDim2.fromOffset(84, 64)
		bar.Size = UDim2.new(1, -214, 0, 10)
		K.new("TextLabel", { Position = UDim2.fromOffset(84, 78), Size = UDim2.new(1, -214, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.dim, TextXAlignment = Enum.TextXAlignment.Left,
			Text = "👥 " .. n .. " / " .. Data.ALLY_MAX .. " membros" }, card)
		local jb = K.button(card, "Entrar", "green", function()
			op("join", { tag = a.tag })
		end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -10), Size = UDim2.fromOffset(110, 36), AutomaticSize = Enum.AutomaticSize.None })
		if full then
			K.disable(jb, n >= Data.ALLY_MAX and "Cheia" or "Fechada")
		end
	end
	K.section(c, "Aliança de oficiais (NPC)", "🎖️")
	Panels.alliancePanel(c, s)
end

-- ---------- abas ----------
local function generalTab(c, s, d, st)
	local n = 0
	local power = 0
	for _, m in d.members do
		n += 1
		power += m.power or 0
	end
	local forts = cache.forts or {}
	-- vitrine: brasão, nome, selos, quadro de avisos e os botões do dia a dia
	local info = vitrine(c, d.tag, 214, 104)
	K.list(info, 6)
	fichaTitle(info, d.name, true)
	local chips = K.frame(info, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 })
	K.list(chips, 6, true).Wraps = true
	K.pill(chips, "[" .. d.tag .. "]", "#7a5a14")
	K.pill(chips, string.format("%d/%d membros", n, Data.ALLY_MAX), "#25406a", "👥")
	K.pill(chips, U.fmt(power), "#5a2a2a", "⚔️")
	K.pill(chips, d.open and "aberta" or "fechada", d.open and "#2a5a32" or "#5a2a22", d.open and "🔓" or "🔒")
	if #forts > 0 then
		K.pill(chips, string.format("%d Forte(s)", #forts), "#5a4a1a", "🏰")
	end
	-- quadro de avisos: papel claro com alfinete
	local note = K.frame(info, { Name = "Aviso", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE, LayoutOrder = 4 })
	K.corner(note, 8)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#fbf1d6"), Color3.fromHex("#e6d3a2")) }, note)
	K.new("UIStroke", { Color = Color3.fromHex("#b08a4a"), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, note)
	K.new("UIPadding", { PaddingLeft = UDim.new(0, 30), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, note)
	K.new("UISizeConstraint", { MinSize = Vector2.new(0, 30) }, note)
	K.new("TextLabel", { Position = UDim2.fromOffset(-26, -2), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, Text = "📣", TextSize = 15 }, note)
	local hasNotice = d.notice ~= nil and d.notice ~= ""
	local nl = K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = hasNotice and d.notice or "Sem aviso no momento.", Font = K.BOLD, TextSize = 13,
		TextColor3 = K.C.parchInk, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left }, note)
	if hasNotice then
		Lang.keep(nl)
	end
	local row = K.frame(info, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 5 })
	K.list(row, 8, true).Wraps = true
	if s.giftReady then
		K.glow(K.button(row, "🎁 Suprimentos", "green", function()
			Panels.act("claimGift")
		end))
	end
	K.button(row, "Pedir ajuda em todas as filas", "blue", function()
		for _, q in G.queues(s) do
			if q.q and not q.q.ask then
				Net.act("askHelp", { kind = q.kind, i = q.i })
			end
		end
		task.spawn(fetch)
	end)

	-- presentes (esquerda) e Fortes (direita)
	local duo = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	local dl = K.list(duo, 10, true)
	dl.VerticalAlignment = Enum.VerticalAlignment.Top
	local now = G.now()
	local gifts = {}
	for _, g in s.agift and s.agift.list or {} do
		if g.exp > now then
			table.insert(gifts, g)
		end
	end
	local gc = block(duo, "#3a2a16")
	gc.Size = UDim2.new(0.58, -5, 0, 0)
	blockHead(gc, "🎁", "Presentes da aliança", "#8a5a1a", #gifts > 0 and { { #gifts .. " para abrir", "#8a2a1e" } } or nil)
	if #gifts > 0 then
		local strip = K.row(gc, 6)
		for i, g in gifts do
			if i > 12 then
				break
			end
			local t = Data.AGIFT_TIERS[g.tier]
			-- baú com moldura de metal pela raridade (bronze, prata, ouro)
			local cell = K.frame(strip, { Size = UDim2.fromOffset(60, 70), BackgroundColor3 = WHITE })
			local inner = Fx.rarityFrame(cell, (g.tier or 1) - 1, 10, nil, 3)
			K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Text = t.ic, TextSize = 28, ZIndex = 3 }, inner)
			local tm = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.new(1, -6, 0, 16), BackgroundColor3 = Color3.fromHex("#0a1120"), BackgroundTransparency = 0.25,
				Font = K.BOLD, TextSize = 10, TextColor3 = K.C.khaki, Text = U.fmtTime(g.exp - now), ZIndex = 4 }, inner)
			K.corner(tm, 8)
		end
		local ob = K.button(gc, "🎁 Abrir todas", "green", function()
			Panels.act("agiftOpen", { id = 0 })
		end)
		K.glow(ob)
		K.tag("btn:agiftOpen", ob)
	else
		K.label(gc, "Nenhum presente para abrir agora.", 13, { TextColor3 = K.C.dim })
	end
	K.label(gc, "Quando alguém da aliança compra um pacote, todos ganham uma caixa (quem comprou não aparece). Ela some em " .. Data.AGIFT_HOURS .. " h.", 12, { TextColor3 = K.C.dim })
	for _, t in Data.AGIFT_TIERS do
		K.label(gc, t.ic .. " <b>" .. t.name .. "</b>: " .. K.rewardText(t.rew), 12, { TextColor3 = K.C.khaki })
	end

	local fc = block(duo, "#1e3152")
	fc.Size = UDim2.new(0.42, -5, 0, 0)
	blockHead(fc, "🏰", "Fortes da aliança", "#2f5aa8", #forts > 0 and { { tostring(#forts), "#5a4a1a" } } or nil)
	local any = false
	for _, fid in forts do
		local fo = U.find(Data.FORTS, function(f)
			return f.id == fid
		end)
		if fo then
			any = true
			local fr = K.frame(fc, { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromHex("#0c1526"), BackgroundTransparency = 0.2 })
			K.corner(fr, 8)
			K.stroke(fr, K.C.gold, 1, 0.55)
			K.medal(fr, "★", 30, "#9a6a12", { Position = UDim2.fromOffset(5, 5) })
			K.new("TextLabel", { Position = UDim2.fromOffset(42, 2), Size = UDim2.new(1, -46, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
				Text = fo.name }, fr)
			K.new("TextLabel", { Position = UDim2.fromOffset(42, 20), Size = UDim2.new(1, -46, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#9be07a"), TextXAlignment = Enum.TextXAlignment.Left,
				Text = fo.buffText }, fr)
		end
	end
	if not any then
		K.label(fc, "A aliança ainda não domina nenhum Forte. Organize um ataque em grupo!", 13, { TextColor3 = K.C.khaki })
		K.button(fc, "⚔ Organizar ataque", "red", function()
			st.tab = "rally"
			Panels.refresh()
		end, { TextSize = 13 })
	end
	K.label(fc, "Ajudas por tarefa: <b>" .. G.maxHelps(s) .. "</b> · cada ajuda corta 1% do tempo (mínimo 1 min)", 12, { TextColor3 = K.C.dim })

	local me = d.members[tostring(cache.me)]
	if me and me.role >= 4 then
		local form = block(c, "#22304e")
		blockHead(form, "🛡️", "Administração", "#4a5f86")
		local holder = K.frame(form, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56) })
		local nb = textBox(holder, "Novo aviso para a aliança", 200, 56)
		local r2 = K.row(form, 8)
		K.button(r2, "Salvar aviso", "gold", function()
			op("settings", { notice = nb.Text })
		end)
		K.button(r2, d.open and "Fechar entradas" or "Abrir entradas", "ghost", function()
			op("settings", { open = not d.open })
		end)
	end
	local lr = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38) })
	K.button(lr, "Sair da aliança", "red", function()
		op("leave")
	end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), TextSize = 14 })
end

-- Posto de Intendência: escolher recurso e quantidade para um membro
local function assistForm(card, s, st, e)
	local box = K.card(card, Color3.fromHex("#1a2a46"))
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
		local box = block(c, "#3a2a16")
		blockHead(box, "📦", "Posto de Intendência", "#8a5a1a", { { "últimas remessas", "#4a3a1a" } })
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
	K.section(c, string.format("Membros · %d/%d", #list, Data.ALLY_MAX), "👥")
	for _, e in list do
		local mine = e.uid == cache.me
		local icon, rcol = roleLook(e.m.role)
		local card, over = sideCard(c, 84, 10, 80, mine and "#4a3d1c" or "#25406a", mine and "#1a1a24" or "#111c32", mine and "#ffd76a" or "#d9a843")
		memberPic(over, e.m.name, e.m.role, 64, { Position = UDim2.fromOffset(-76, 0) })
		local nl = nameLine(card, e.m.name)
		K.pill(nl, roleName(e.m.role), rcol, icon)
		K.pill(nl, U.fmt(e.m.power or 0), "#4a2a2a", "⚔️")
		if mine then
			K.pill(nl, "Você", "#2a6a32", "✔")
		end
		local actions = K.row(card, 8)
		if e.uid ~= cache.me then
			if st.assistTo == e.uid then
				assistForm(actions, s, st, e)
			else
				local b = K.tag("btn:assist", K.button(actions, "📦 Enviar recursos", "ghost", function()
					st.assistTo = e.uid
					Panels.refresh()
				end, { TextSize = 13, Size = UDim2.fromOffset(0, 32) }))
				if G.castle(s) < Data.ASSIST_HQ then
					K.disable(b, "Posto de Intendência no QG " .. Data.ASSIST_HQ)
				end
			end
			if Panels.hooks.reinfButton and st.assistTo ~= e.uid then
				Panels.hooks.reinfButton(actions, s, st, e)
			end
		end
		if e.uid ~= cache.me and myRole >= 4 then
			if d.leader == cache.me then
				K.button(actions, e.m.role >= 4 and "Rebaixar" or "Promover a oficial", "ghost", function()
					op("promote", { uid = e.uid })
				end, { TextSize = 13, Size = UDim2.fromOffset(0, 32) })
			end
			if e.m.role < myRole then
				K.button(actions, "Expulsar", "red", function()
					op("kick", { uid = e.uid })
				end, { TextSize = 13, Size = UDim2.fromOffset(0, 32) })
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
	-- faixa de cima: explicação e o botão grande
	local top = block(c, "#1f3a2c")
	blockHead(top, "🤝", "Ajuda da aliança", "#2f7a3a")
	K.label(top, "Ajudas por tarefa: <b>" .. G.maxHelps(s) .. "</b> · cada ajuda corta 1% do tempo (mínimo 1 min)", 13, { TextColor3 = K.C.khaki })
	local b = K.button(top, "🤝 Ajudar todos (" .. others .. ")", "green", function()
		op("helpAll")
	end, { TextSize = 16 })
	if others == 0 then
		K.disable(b, "Nenhum pedido aberto")
	else
		K.glow(b)
	end
	if #helps == 0 then
		K.label(c, "Nenhum pedido de ajuda agora. Peça ajuda nas suas filas para acelerar.", 15)
	end
	for _, h in helps do
		local n = h.helpers and #h.helpers or 0
		local mx = math.max(1, h.max or 1)
		local card, over = sideCard(c, 66, 128, 66, h.mine and "#4a3d1c" or "#25406a", "#111c32", h.mine and "#ffd76a" or "#d9a843")
		memberPic(over, tostring(h.name), 1, 48, { Position = UDim2.fromOffset(-58, 0) })
		local nl = nameLine(card, tostring(h.name), 17)
		K.pill(nl, tostring(h.label), "#25406a", "🔨")
		segBar(card, n / mx, mx, Color3.fromHex("#5aa0d8"), 12)
		K.label(card, n .. "/" .. (h.max or 0) .. " ajudas", 12, { TextColor3 = K.C.khaki })
		if not h.mine and not h.helped and n < (h.max or 0) then
			K.button(over, "Ajudar", "green", function()
				op("help", { id = h.id })
			end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 120, 0, 6), Size = UDim2.fromOffset(110, 36), AutomaticSize = Enum.AutomaticSize.None })
		elseif h.mine then
			K.pill(over, "Seu pedido", "#7a5a14", "⏳", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 118, 0, 12) })
		elseif h.helped then
			K.pill(over, "Ajudado", "#2a6a32", "✔", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 118, 0, 12) })
		end
	end
end

local function chatTab(c, s, st)
	local box = K.card(c, Color3.fromHex("#0c1526"))
	K.stroke(box, Color3.fromHex("#d9a843"), 1.2, 0.5)
	local msgs = cache.chat or {}
	if #msgs == 0 then
		K.label(box, "Nenhuma mensagem ainda. Diga olá!", 14, { TextColor3 = K.C.khaki })
	end
	for _, m in msgs do
		local mine = m.uid == cache.me
		if m.sys then
			local r = K.frame(box, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24) })
			K.list(r, 0, true, Enum.HorizontalAlignment.Center)
			K.pill(r, string.format("%s · %s", m.text, os.date("%H:%M", m.t or 0)), "#2a5a32", "📣")
		else
			-- balão: os seus à direita (dourado), os dos outros à esquerda (azul) com retrato
			local r = K.frame(box, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
			local ll = K.list(r, 8, true, mine and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left)
			ll.VerticalAlignment = Enum.VerticalAlignment.Top
			local pic = memberPic(r, tostring(m.name), 1, 36)
			pic.LayoutOrder = mine and 2 or 0
			local bub = K.frame(r, { Size = UDim2.new(0.72, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE, LayoutOrder = 1 })
			K.corner(bub, 12)
			K.new("UIGradient", { Rotation = 90, Color = mine and ColorSequence.new(Color3.fromHex("#6a5320"), Color3.fromHex("#3a2c10")) or ColorSequence.new(Color3.fromHex("#2c4a78"), Color3.fromHex("#18294a")) }, bub)
			K.new("UIStroke", { Color = Color3.fromHex(mine and "#ffd76a" or "#6f93c8"), Thickness = 1, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, bub)
			K.pad(bub, 10, 6)
			K.list(bub, 2)
			Lang.keep(K.label(bub, string.format('<font color="%s"><b>%s</b></font> <font color="#9eabc0">%s</font>', mine and "#ffd76a" or "#9cc8ff", m.name, os.date("%H:%M", m.t or 0)), 13))
			Lang.keep(K.label(bub, m.text, 15))
		end
	end
	if cache.chatOk == false then
		K.label(c, "O chat está desligado nas configurações da sua conta Roblox.", 14, { TextColor3 = K.C.khaki })
		return
	end
	-- campo e botão lado a lado embaixo
	local ir = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42) })
	local input = textBox(ir, "Escreva para a aliança…", 200, 42)
	input.Size = UDim2.new(1, -124, 1, 0)
	input.Text = st.draft or ""
	input.FocusLost:Connect(function(enter)
		st.draft = input.Text
		if enter and #input.Text > 0 then
			local text = input.Text
			st.draft = ""
			op("chat", { text = text })
		end
	end)
	K.button(ir, "Enviar", "gold", function()
		local text = input.Text
		if #text > 0 then
			st.draft = ""
			op("chat", { text = text })
		end
	end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(114, 42), AutomaticSize = Enum.AutomaticSize.None, TextSize = 17 })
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
		local on = h.id == st.hero
		local b = K.new("TextButton", { Size = UDim2.fromOffset(58, 58), BackgroundColor3 = on and K.C.gold or K.C.olive2, Text = "", LayoutOrder = #row:GetChildren() }, row)
		K.corner(b, 10)
		if on then
			K.gold(b, 135)
			K.new("UIStroke", { Color = Color3.fromHex("#fff0b0"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		end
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
	local head = block(c, "#1d3654")
	blockHead(head, "🔬", "Tecnologia da Aliança", "#3d6db0", { { U.fmt(s.honor or 0), "#7a5a14" } })
	K.label(head, string.format("🔬 Cada doação soma <b>%d pontos</b> na tecnologia escolhida e dá <b>%d de Honra</b> para você. Doações hoje: <b>%d/%d</b>   ·   🎖️ Honra: <b>%s</b>",
		Data.ALLY_DON_PTS, Data.ALLY_DON_PTS / 10, Data.ALLY_DON_MAX - left, Data.ALLY_DON_MAX, U.fmt(s.honor or 0)), 14)
	local crit = {}
	for _, cr in Data.ALLY_DON_CRIT do
		table.insert(crit, string.format("%d%% de chance de ×%d", math.floor(cr.chance * 100 + 0.5), cr.mult))
	end
	K.label(head, "Custo por doação: " .. K.rewardText(cost) .. "   ·   Crítico: " .. table.concat(crit, ", "), 13, { TextColor3 = K.C.khaki })
	segBar(head, (Data.ALLY_DON_MAX - left) / Data.ALLY_DON_MAX, Data.ALLY_DON_MAX, K.C.gold, 10)
	if st.donRes then
		local r = st.donRes
		K.label(head, string.format("%s +%d pontos · +%d Honra%s", r.mult > 1 and ("💥 CRÍTICO ×" .. r.mult .. "!") or "✔", r.pts, r.honor, r.up and ("  ·  ⬆️ nível " .. r.lvl .. "!") or ""), 15, { TextColor3 = r.mult > 1 and K.C.gold or Color3.fromHex("#9be07a") })
	end
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 120), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, t in Data.ALLY_TECH do
		local e = tech[t.id] or { lvl = 0, pts = 0 }
		local maxed = (e.lvl or 0) >= t.max
		local need = Data.allyTechNeed(e.lvl or 0)
		local card = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = WHITE }, grid)
		K.corner(card, 12)
		K.new("UIGradient", { Rotation = 90, Color = maxed and ColorSequence.new(Color3.fromHex("#5a4a1e"), Color3.fromHex("#22200f")) or ColorSequence.new(Color3.fromHex("#284670"), Color3.fromHex("#111c32")) }, card)
		K.new("UIStroke", { Color = maxed and K.C.gold or Color3.fromHex("#d9a843"), Thickness = maxed and 2 or 1.2, Transparency = maxed and 0 or 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		local _, core = K.medallion(card, 56, "#3d6db0", { Position = UDim2.fromOffset(8, 8) })
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = t.icon, TextSize = 24, ZIndex = 3 }, core)
		local lv = K.pill(card, "Nv " .. (e.lvl or 0) .. "/" .. t.max, maxed and "#8a6a14" or "#1d3358", nil, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0, 36, 0, 64), ZIndex = 4 })
		Fx.lift(lv, 4)
		K.new("TextLabel", { Position = UDim2.fromOffset(72, 8), Size = UDim2.new(1, -80, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromHex("#fff4d6"), TextScaled = true,
			TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.4, Text = t.name }, card)
		local pct = (e.lvl or 0) * t.per * 100
		K.new("TextLabel", { Position = UDim2.fromOffset(72, 30), Size = UDim2.new(1, -80, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.C.khaki, RichText = true, TextScaled = true,
			Text = string.format("+%s%% %s%s", U.fmt(pct), t.desc, maxed and "" or string.format(" → <font color='#9be07a'>+%s%%</font>", U.fmt(pct + t.per * 100))) }, card)
		local bg = segBar(card, maxed and 1 or math.clamp((e.pts or 0) / need, 0, 1), 10, maxed and K.C.gold or Color3.fromHex("#5aa0d8"), 10)
		bg.Position = UDim2.fromOffset(72, 54)
		bg.Size = UDim2.new(1, -82, 0, 10)
		K.new("TextLabel", { Position = UDim2.fromOffset(72, 66), Size = UDim2.new(1, -82, 0, 14), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = K.C.dim,
			Text = maxed and "MÁXIMO" or (U.fmt(e.pts or 0) .. " / " .. U.fmt(need)) }, card)
		local b = K.button(card, maxed and "Completa" or (left <= 0 and "Volte amanhã" or "🤝 Doar"), "blue", function()
			if maxed or left <= 0 then
				return
			end
			local ok, res = Net.ally("donate", { tech = t.id })
			if ok and type(res) == "table" then
				st.donRes = res
			end
			task.spawn(fetch)
			Panels.refresh()
		end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -8), Size = UDim2.fromOffset(124, 32), AutomaticSize = Enum.AutomaticSize.None })
		if maxed or left <= 0 then
			K.disable(b)
		end
		K.tag("btn:donate-" .. t.id, b)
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
		K.section(c, "Maiores doadores", "🏅")
		for i = 1, math.min(5, #list) do
			local r = K.frame(c, { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = WHITE })
			K.corner(r, 8)
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(i == 1 and "#5a4a1e" or "#22385e"), Color3.fromHex("#111c32")) }, r)
			K.stroke(r, K.C.gold, 1, i == 1 and 0.2 or 0.6)
			K.new("TextLabel", { Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, Text = ({ "🥇", "🥈", "🥉" })[i] or ("#" .. i), Font = K.HEAD, TextSize = 20, TextColor3 = K.C.khaki }, r)
			Lang.keep(K.new("TextLabel", { Position = UDim2.fromOffset(44, 0), Size = UDim2.new(0.6, -44, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = list[i].name }, r))
			K.new("TextLabel", { Position = UDim2.fromScale(0.6, 0), Size = UDim2.new(0.4, -12, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.gold, TextXAlignment = Enum.TextXAlignment.Right, Text = U.fmt(list[i].don) .. " pontos" }, r)
		end
	end
	-- Loja de Honra
	K.section(c, "🎖️ Loja de Honra", nil)
	local shop = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.fromOffset(118, 136), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, shop)
	for i, e in Data.HONOR_SHOP do
		local it = Data.ITEMS[e.k]
		local cell = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = WHITE }, shop)
		K.corner(cell, 12)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#2c4a78"), Color3.fromHex("#111c32")) }, cell)
		K.new("UIStroke", { Color = Color3.fromHex("#d9a843"), Thickness = 1.2, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, cell)
		local tiles = K.rewardTiles(cell, { items = { [e.k] = e.n } }, 64)
		tiles.Position = UDim2.fromOffset(27, 6)
		tiles.Size = UDim2.fromOffset(64, 64)
		K.new("TextLabel", { Position = UDim2.fromOffset(4, 72), Size = UDim2.new(1, -8, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.khaki, TextScaled = true, Text = it and it.name or e.k }, cell)
		local can = (s.honor or 0) >= e.cost
		local b = K.button(cell, "🎖️ " .. U.fmt(e.cost), "gold", function()
			if can then
				Panels.act("honorBuy", { i = i })
			end
		end, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -12, 0, 32), AutomaticSize = Enum.AutomaticSize.None, TextSize = 14 })
		if not can then
			K.disable(b)
		end
		K.tag("btn:honor-" .. i, b)
	end
end

local function rallyTab(c, s, st)
	local top = block(c, "#3a1e1e")
	blockHead(top, "⚔️", "Ataque em grupo", "#a8322a")
	K.label(top, "Ataque em grupo: um membro escolhe um Forte ou a Capital, e todos têm " .. Data.RALLY_WAIT .. " s para mandar tropas. As tropas lutam juntas e o Forte vira da aliança.", 13, { TextColor3 = K.C.khaki })
	local rallies = cache.rallies or {}
	for _, r in rallies do
		local n, tot = 0, 0
		for uid, p in r.parts do
			n += 1
			tot += G.sumTroops(p.troops)
		end
		local left = math.max(0, (r.launch or 0) - G.now())
		local card, over = sideCard(c, 66, 10, 70, "#5a2420", "#1a1218", "#ff8a7a")
		K.medal(over, "⚔️", 50, "#a8322a", { Position = UDim2.fromOffset(-58, 2) })
		local nl = nameLine(card, tostring(r.target), 19)
		K.pill(nl, U.fmtTime(left), "#8a2a1e", "⏱")
		K.label(card, "líder " .. tostring(r.leaderName), 13, { TextColor3 = K.C.khaki })
		K.label(card, string.format("%d participante(s) · %s tropas · parte em %s", n, U.fmt(tot), U.fmtTime(left)), 13, { TextColor3 = K.C.dim })
		if not s.rallies[r.rid] and left > 2 then
			if st.join == r.rid then
				picker(card, s, st, function(hero, troops)
					if op("rallyJoin", { rid = r.rid, hero = hero, troops = troops }) then
						st.join = nil
					end
				end)
			else
				K.glow(K.button(card, "Participar", "red", function()
					st.join = r.rid
					Panels.refresh()
				end))
			end
		elseif s.rallies[r.rid] then
			K.label(card, "✔ Suas tropas estão neste ataque", 14, { TextColor3 = K.C.green })
		end
	end
	K.section(c, "Novo ataque em grupo", "🏰")
	local mine = {}
	for _, fid in cache.forts or {} do
		mine[fid] = true
	end
	for _, fo in Data.FORTS do
		local own = mine[fo.id]
		local card, over = sideCard(c, 62, 10, 62, own and "#4a3d1c" or "#25406a", "#111c32", own and "#ffd76a" or "#d9a843")
		K.medal(over, own and "★" or "🏰", 46, own and "#9a6a12" or "#5a4a3a", { Position = UDim2.fromOffset(-54, 0) })
		local nl = nameLine(card, fo.name, 18)
		K.pill(nl, "Nv " .. fo.lvl, "#1d3358")
		K.pill(nl, fo.buffText, "#2a5a32")
		if own then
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
			end, { TextSize = 14 })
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
	local nR = #(cache.rallies or {})
	K.tabs(c, {
		{ id = "geral", label = "🏰 Geral" },
		{ id = "membros", label = "👥 Membros" },
		{ id = "ajuda", label = "🤝 Ajuda" .. (helps > 0 and (" (" .. helps .. ")") or ""), dot = helps > 0 },
		{ id = "chat", label = "💬 Chat" },
		{ id = "tech", label = "🔬 Tecnologia" },
		{ id = "rally", label = "⚔ Ataque em grupo" .. (nR > 0 and (" (" .. nR .. ")") or ""), dot = nR > 0 },
	}, st.tab, function(id: string)
		st.tab = id
		Panels.refresh()
	end)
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
		generalTab(c, s, d, st)
	end
end

return A
