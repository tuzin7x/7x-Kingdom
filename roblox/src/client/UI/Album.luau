-- 7x Kingdom — painel do Álbum de Figurinhas da Guerra: abas das 4 páginas, figurinhas com moldura da
-- raridade (as que faltam aparecem como silhueta com o botão de troca), pacote grátis/pago, pontos de
-- troca, prêmios de página e as chances do pacote. Ao abrir um pacote, as 3 figurinhas viram na tela.
-- Sorteio, troca e prêmios ficam no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
-- o Main liga aqui a raiz da interface (para a abertura do pacote em tela cheia)
M.rootFn = nil :: (() -> Instance?)?

-- uma figurinha (frente) dentro de um quadro
local function face(parent: Instance, c: any, big: boolean)
	local AL = G.Album
	local rar = AL.RAR[c.r]
	local fr = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, parent)
	K.corner(fr, 10)
	local top = c.r == 3 and "#fff1b8" or (c.r == 2 and "#efe0ff" or "#f4efe0")
	local bot = c.r == 3 and "#e0a526" or (c.r == 2 and "#8a5ac0" or "#9aa9bf")
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(top), Color3.fromHex(bot)) }, fr)
	K.stroke(fr, Color3.fromHex(rar.col), big and 4 or 2.5, 0)
	-- círculo claro atrás do desenho (efeito de figurinha brilhante)
	local disc = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.34, 0), Size = UDim2.fromOffset(big and 120 or 76, big and 120 or 76), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.45 }, fr)
	K.corner(disc, 60)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.34, 0), Size = UDim2.fromOffset(big and 110 or 70, big and 110 or 70), BackgroundTransparency = 1, Text = c.ic, TextSize = big and 78 or 48 }, fr)
	local nm = K.new("TextLabel", { Position = UDim2.new(0, 4, 0.62, 0), Size = UDim2.new(1, -8, 0.2, 0), BackgroundTransparency = 1, Font = K.HEAD, TextScaled = true, TextColor3 = Color3.fromHex("#2a2216"), Text = c.name }, fr)
	K.new("UITextSizeConstraint", { MaxTextSize = big and 24 or 15, MinTextSize = 8 }, nm)
	local rl = K.new("TextLabel", { Position = UDim2.new(0, 4, 0.82, 0), Size = UDim2.new(1, -8, 0.14, 0), BackgroundTransparency = 1, Font = K.BOLD, TextScaled = true, TextColor3 = Color3.fromHex(c.r == 1 and "#3a4a62" or "#ffffff"),
		Text = string.rep("★", c.r) .. " " .. rar.name, TextStrokeTransparency = c.r == 1 and 1 or 0.5 }, fr)
	K.new("UITextSizeConstraint", { MaxTextSize = big and 18 or 12, MinTextSize = 7 }, rl)
	return fr
end

-- abertura do pacote: as 3 figurinhas aparecem uma a uma, com o verso (curiosidade) da melhor
local function packReveal(cards: { any })
	local root = M.rootFn and M.rootFn()
	if not root then
		return
	end
	local AL = G.Album
	local ov = K.new("TextButton", { Name = "PacoteFigurinhas", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#07090c"), BackgroundTransparency = 0.2, Text = "", AutoButtonColor = false, ZIndex = 80 }, root)
	local title = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 32, TextColor3 = K.C.gold, Text = "📒  PACOTE DE FIGURINHAS", ZIndex = 84 }, ov)
	K.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.3 }, title)
	local best = cards[1]
	for i, x in cards do
		local c = AL.BY_ID[x.id]
		if c and c.r > AL.BY_ID[best.id].r then
			best = x
		end
		local slot = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (i - 2) * 190, 0.46, 0), Size = UDim2.fromOffset(160, 220), BackgroundTransparency = 1, ZIndex = 85 }, ov)
		if c then
			local fr = face(slot, c, true)
			fr.ZIndex = 85
			for _, d in fr:GetDescendants() do
				if d:IsA("GuiObject") then
					d.ZIndex = 86
				end
			end
			K.pop(slot, 0.25 + i * 0.35, 0.45)
			local tag = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.fromOffset(150, 24), BackgroundColor3 = Color3.fromHex(x.dup and "#4a5568" or "#3f9a4f"), Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper,
				Text = x.dup and string.format("Repetida · +%d pts", AL.RAR[c.r].pts) or "✨ NOVA!", ZIndex = 86 }, slot)
			K.corner(tag, 8)
		end
	end
	local bc = AL.BY_ID[best.id]
	if bc then
		local fact = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.new(0.8, 0, 0, 44), BackgroundColor3 = Color3.fromHex("#efe6cc"), Font = Enum.Font.Merriweather, TextSize = 15, TextWrapped = true, TextColor3 = Color3.fromHex("#3a3020"),
			Text = "“" .. bc.fact .. "”", ZIndex = 84 }, ov)
		K.corner(fact, 8)
		K.pop(fact, 1.4, 0.4)
	end
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = K.BODY, TextSize = 14, TextColor3 = K.C.khaki, Text = "Toque para colar no álbum", ZIndex = 84 }, ov)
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
	task.delay(8, close)
end

local function openPack(paid: boolean)
	local ok, res = Panels.act("albumPack", paid and { paid = true } or nil)
	if ok and type(res) == "table" and type(res.cards) == "table" then
		packReveal(res.cards)
	end
end

function M.panel(c, s, st)
	local AL = G.Album
	local d = G.albumState(s)
	local owned = G.albumOwned(s)
	SP.banner(c, "📒", "Álbum de Figurinhas", string.format("<b>%d/%d</b> figurinhas · %d pontos de troca", owned, #AL.CARDS, d.pts or 0), "#2f6fb0", "#163a5e")
	if G.castle(s) < AL.HQ then
		K.label(c, "🔒 O Álbum de Figurinhas libera no QG " .. AL.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	-- pacotes
	local row = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46) })
	K.list(row, 10, true)
	local free = G.albumFreeIn(s)
	local fb = K.button(row, "🎁 Pacote grátis", "gold", function()
		openPack(false)
	end, { TextSize = 16 })
	K.tag("btn:album-free", fb)
	if free > 0 then
		K.disable(fb, "Grátis em " .. U.fmtTime(free))
	else
		K.glow(fb)
	end
	local pb = K.button(row, string.format("📦 Pacote · %d 💎", AL.PACK_GEMS), "gem", function()
		openPack(true)
	end, { TextSize = 16 })
	K.tag("btn:album-paid", pb)
	if s.gems < AL.PACK_GEMS then
		K.disable(pb, string.format("📦 %d 💎", AL.PACK_GEMS))
	end
	-- abas das páginas
	st.page = st.page or 1
	local tabs = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40) })
	K.list(tabs, 8, true)
	for p, pg in AL.PAGES do
		local n = 0
		for _, x in AL.CARDS do
			if x.p == p and (d.have[x.id] or 0) > 0 then
				n += 1
			end
		end
		local tb = K.button(tabs, string.format("%s %s %d/8", pg.ic, pg.name, n), p == st.page and "gold" or "ghost", function()
			st.page = p
			Panels.refresh()
		end, { TextSize = 14 })
		K.tag("btn:album-page-" .. p, tb)
		if not d.pages[tostring(p)] and G.albumPageDone(s, p) then
			K.glow(tb)
		end
	end
	-- figurinhas da página
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.fromOffset(150, 196), CellPadding = UDim2.fromOffset(14, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, grid)
	local i = 0
	for _, x in AL.CARDS do
		if x.p == st.page then
			i += 1
			local cell = K.frame(grid, { LayoutOrder = i, BackgroundTransparency = 1 })
			local n = d.have[x.id] or 0
			if n > 0 then
				face(cell, x, false)
				if n > 1 then
					local b = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(34, 20), BackgroundColor3 = Color3.fromHex("#c0392b"), Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, Text = "×" .. n, ZIndex = 3 }, cell)
					K.corner(b, 10)
				end
			else
				local sil = K.frame(cell, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#1c2333") })
				K.corner(sil, 10)
				K.stroke(sil, Color3.fromHex(AL.RAR[x.r].col), 1.5, 0.5)
				K.new("TextLabel", { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 64, TextColor3 = Color3.fromHex("#3a4560"), Text = "?" }, sil)
				K.new("TextLabel", { Position = UDim2.new(0, 4, 0, 96), Size = UDim2.new(1, -8, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#8a96b0"), Text = string.rep("★", x.r) .. " " .. AL.RAR[x.r].name }, sil)
				local cost = AL.RAR[x.r].cost
				local tb = K.button(sil, string.format("Trocar · %d pts", cost), "blue", function()
					Panels.act("albumTrade", { id = x.id })
				end, { TextSize = 12, Position = UDim2.new(0.5, 0, 1, -8), AnchorPoint = Vector2.new(0.5, 1) })
				K.tag("btn:album-trade-" .. x.id, tb)
				if (d.pts or 0) < cost then
					K.disable(tb, string.format("%d pts", cost))
				end
			end
		end
	end
	-- prêmio da página e do álbum
	local pg = AL.PAGES[st.page]
	local pr = K.row(c, 10)
	local pdone = d.pages[tostring(st.page)] == true
	local cb = K.button(pr, "🏅 Prêmio da página: " .. K.rewardText(pg.rew), "green", function()
		SP.claim("albumClaim", { p = st.page })
	end, { TextSize = 14 })
	K.tag("btn:album-claim", cb)
	if pdone then
		K.disable(cb, "✔ Prêmio da página resgatado")
	elseif not G.albumPageDone(s, st.page) then
		K.disable(cb, "🏅 Complete a página: " .. K.rewardText(pg.rew))
	else
		K.glow(cb)
	end
	if owned >= #AL.CARDS and not d.all then
		local ab = K.button(pr, "📒 Álbum completo: " .. K.rewardText(AL.ALL_REW), "gold", function()
			SP.claim("albumClaim", { p = 0 })
		end, { TextSize = 14 })
		K.glow(ab)
	end
	-- chances
	local rar = {}
	for _, r in AL.RAR do
		table.insert(rar, { w = r.w, ic = string.rep("★", r.k), label = string.format("%s (repetida = %d pts)", r.name, r.pts), col = r.col })
	end
	SP.oddsGrid(c, s, rar, "Chances de cada figurinha do pacote")
	K.label(c, string.format("Como funciona: cada pacote tem %d figurinhas. Um pacote grátis a cada 8 horas ou compre com diamantes. Repetidas viram pontos de troca para escolher as que faltam. Dentro de cada raridade, todas as figurinhas têm a mesma chance. Complete páginas e o álbum para ganhar prêmios.", AL.PACK), 13, { TextColor3 = K.C.dim })
end

function M.open()
	Panels.open("album", "Álbum de Figurinhas", M.panel)
end

return M
