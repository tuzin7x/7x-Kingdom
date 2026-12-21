-- 7x Kingdom: Linha de Frente — cliente. Monta a tela, mostra o estado que o servidor manda e pede ações.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local UIS = game:GetService("UserInputService")

local U = require(script.Parent.Ui)
local Battle = require(script.Parent.Battle)
local Data = require(RS:WaitForChild("Shared"):WaitForChild("Data"))
local Remotes = RS:WaitForChild("Remotes")
local StateEv = Remotes:WaitForChild("State") :: RemoteEvent
local ActFn = Remotes:WaitForChild("Act") :: RemoteFunction

local player = Players.LocalPlayer
local gui = U.new("ScreenGui", { Name = "LinhaDeFrente", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))

local V: any = nil
local prev: any = nil

-- ---------- sons (do próprio Roblox, sem upload) ----------
local SOUNDS = { hit = "rbxasset://sounds/swordslash.wav", coin = "rbxasset://sounds/electronicpingshort.wav", click = "rbxasset://sounds/button.wav" }
local muted = false
local function sound(name: string)
	if muted or not SOUNDS[name] then
		return
	end
	local s = U.new("Sound", { SoundId = SOUNDS[name], Volume = name == "hit" and 0.25 or 0.4 }, SoundService)
	s.Ended:Once(function()
		s:Destroy()
	end)
	s:Play()
end

-- ---------- barra de cima ----------
local top = U.new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, -16, 0, 46), Position = UDim2.fromOffset(8, 4), ZIndex = 20 }, gui)
U.list(top, 8, true)
local function pill(w: number): Frame
	local p = U.new("Frame", { BackgroundColor3 = U.INK, BackgroundTransparency = 0.25, Size = UDim2.fromOffset(w, 34), ZIndex = 20 }, top)
	U.corner(p, 17)
	U.stroke(p)
	return p
end
local mePill = pill(170)
local face = U.sprite(mePill, "cmdr_pershing", nil, { Size = UDim2.fromOffset(44, 54), Position = UDim2.fromOffset(-4, -14), ZIndex = 21 })
local lvlL = U.text(mePill, "1", 13, { Size = UDim2.fromOffset(26, 16), Position = UDim2.fromOffset(18, 20), TextColor3 = U.GOLD, ZIndex = 22 })
local pwL = U.text(mePill, "⚡ 0", 15, { Size = UDim2.new(1, -48, 0, 18), Position = UDim2.fromOffset(44, 1), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
local xpBg = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(20, 15, 28), Size = UDim2.new(1, -56, 0, 7), Position = UDim2.fromOffset(46, 22), ZIndex = 21 }, mePill)
U.corner(xpBg, 4)
local xpFill = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(90, 170, 240), Size = UDim2.fromScale(0, 1), ZIndex = 22 }, xpBg)
U.corner(xpFill, 4)
local goldPill = pill(110)
local goldIcon = U.sprite(goldPill, "icon_gold", nil, { Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(5, 5), ZIndex = 21 })
local goldL = U.text(goldPill, "0", 15, { Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(32, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
local seedPill = pill(90)
U.sprite(seedPill, "icon_seed", nil, { Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(5, 5), ZIndex = 21 })
local seedL = U.text(seedPill, "0", 15, { Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(32, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
local gemPill = pill(90)
U.sprite(gemPill, "icon_gem", nil, { Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(5, 5), ZIndex = 21 })
local gemL = U.text(gemPill, "0", 15, { Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(32, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
local zonePill = pill(210)
local zoneL = U.text(zonePill, "…", 14, { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 1), ZIndex = 21 })
local pips = U.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 8), Position = UDim2.fromOffset(0, 21), ZIndex = 21 }, zonePill)
local pipLayout = U.list(pips, 4, true)
pipLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
local pipList: { Frame } = {}
for i = 1, Data.WAVES do
	local p = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(20, 15, 28), Size = UDim2.fromOffset(16, 6), ZIndex = 22, LayoutOrder = i }, pips)
	U.corner(p, 3)
	pipList[i] = p
end
local bossBar = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(20, 15, 28), Size = UDim2.new(1, -30, 0, 7), Position = UDim2.fromOffset(15, 22), ZIndex = 21, Visible = false }, zonePill)
U.corner(bossBar, 4)
local bossFill = U.new("Frame", { BackgroundColor3 = U.BAD, Size = UDim2.fromScale(1, 1), ZIndex = 22 }, bossBar)
U.corner(bossFill, 4)

-- ---------- janela lateral (abre pelo menu de ícones) ----------
local SIDE_W = 330
local side = U.new("Frame", { Name = "Side", BackgroundColor3 = U.PANEL, BackgroundTransparency = 0.04, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 54), Size = UDim2.new(0, SIDE_W, 1, -140), ZIndex = 20, ClipsDescendants = true, Visible = false }, gui)
U.corner(side, 12)
U.stroke(side, Color3.fromRGB(201, 154, 74), 3)
U.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(40, 70, 104), Color3.fromRGB(22, 40, 62)), Rotation = 90 }, side)
local ribbon = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(150, 36, 30), Size = UDim2.new(1, 0, 0, 32), ZIndex = 21 }, side)
U.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(190, 52, 40), Color3.fromRGB(120, 26, 22)), Rotation = 90 }, ribbon)
local winT = U.text(ribbon, "", 17, { Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(10, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.GOLD, ZIndex = 22 })
local winX = U.new("TextButton", { Name = "WinClose", Text = "✖", Font = U.FONT, TextSize = 18, BackgroundTransparency = 1, TextColor3 = U.PAPER, Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -34, 0, 0), ZIndex = 23 }, ribbon)
local pane = U.new("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 40), Size = UDim2.new(1, -16, 1, -46), ZIndex = 21, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, side)
local TABS = { { "hero", "Comandante" }, { "train", "Treino" }, { "powers", "Convocar" }, { "chest", "Caixa" }, { "info", "Operações" }, { "missions", "Missões" } }
local TAB_TITLE = { hero = "Comandante e Arsenal", train = "Treino das tropas", powers = "Convocação", chest = "Caixa de Suprimentos", info = "Operações", missions = "Missões e conquistas" }
local tab, paneKey = "hero", ""
local tabBtns: { [string]: TextButton } = {}
local tabDots: { [string]: Frame } = {}
local renderPane: () -> ()
local function openTab(t: string)
	tab = t
	paneKey = ""
	side.Visible = true
	winT.Text = TAB_TITLE[t] or ""
	renderPane()
end
winX.Activated:Connect(function()
	side.Visible = false
end)

-- menu de ícones (canto de baixo, à direita)
local dock = U.new("Frame", { Name = "Dock", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -6), Size = UDim2.fromOffset(6 * 64, 76), ZIndex = 20 }, gui)
U.list(dock, 4, true)
local DOCK_ART = { hero = "dock_hero", train = "dock_train", powers = "dock_powers", chest = "dock_chest", info = "dock_info", missions = "dock_missions" }
for i, t in TABS do
	local b = U.new("TextButton", { Name = "Dock_" .. t[1], Text = t[2], Font = U.FONT, TextSize = 11, TextYAlignment = Enum.TextYAlignment.Bottom, TextColor3 = U.PAPER, TextStrokeTransparency = 0.3, BackgroundTransparency = 1, Size = UDim2.fromOffset(60, 76), LayoutOrder = i, ZIndex = 21, AutoButtonColor = false }, dock)
	U.sprite(b, DOCK_ART[t[1]], nil, { Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(2, 2), ZIndex = 21 })
	local dot = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(230, 50, 40), Size = UDim2.fromOffset(12, 12), Position = UDim2.new(1, -14, 0, 2), ZIndex = 23, Visible = false }, b)
	U.corner(dot, 6)
	U.stroke(dot, U.PAPER, 1.5)
	tabBtns[t[1]] = b
	tabDots[t[1]] = dot
	b.Activated:Connect(function()
		sound("click")
		openTab(t[1])
	end)
end

-- ---------- avisos, faixa e janela ----------
local toasts = U.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 56), Size = UDim2.fromOffset(340, 160), ZIndex = 25 }, gui)
U.list(toasts, 4)
local function toast(text: string, kind: string?)
	local f = U.new("TextLabel", {
		Text = "  " .. text .. "  ", Font = U.FONT, TextSize = 14, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26),
		BackgroundColor3 = U.INK, BackgroundTransparency = 0.15, ZIndex = 25,
		TextColor3 = kind == "good" and Color3.fromRGB(184, 240, 138) or kind == "bad" and Color3.fromRGB(255, 154, 138) or U.PAPER,
	}, toasts)
	U.corner(f, 8)
	local kids = toasts:GetChildren()
	local labels = {}
	for _, k in kids do
		if k:IsA("TextLabel") then
			table.insert(labels, k)
		end
	end
	if #labels > 4 then
		labels[1]:Destroy()
	end
	task.delay(3.2, function()
		f:Destroy()
	end)
end
local bannerL = U.text(gui, "", 32, { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromScale(0, 0.28), TextColor3 = Color3.fromRGB(255, 224, 138), ZIndex = 30, TextTransparency = 1, TextStrokeTransparency = 1 })
local bannerSub = U.text(gui, "", 17, { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0.28, 42), ZIndex = 30, TextTransparency = 1, TextStrokeTransparency = 1 })
local bannerN = 0
local function banner(t: string, sub: string?, color: Color3?)
	bannerN += 1
	local n = bannerN
	bannerL.Text, bannerSub.Text = t, sub or ""
	bannerL.TextColor3 = color or Color3.fromRGB(255, 224, 138)
	for _, l in { bannerL, bannerSub } do
		l.TextTransparency, l.TextStrokeTransparency = 0, 0.2
	end
	task.delay(1.6, function()
		if n ~= bannerN then
			return
		end
		for _, l in { bannerL, bannerSub } do
			TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local shade = U.new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), ZIndex = 40, Visible = false }, gui)
local card = U.new("Frame", { BackgroundColor3 = U.PANEL, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(560, 300), ZIndex = 41 }, shade)
U.corner(card, 14)
U.stroke(card, Color3.fromRGB(201, 154, 74), 3)
U.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(40, 70, 104), Color3.fromRGB(22, 40, 62)), Rotation = 90 }, card)
local modalOpen = false
local function closeModal()
	shade.Visible = false
	modalOpen = false
end
shade.Activated:Connect(closeModal)
local function openModal(title: string, w: number, h: number, build: (Frame) -> ())
	for _, c in card:GetChildren() do
		if not c:IsA("UICorner") and not c:IsA("UIStroke") and not c:IsA("UIGradient") then
			c:Destroy()
		end
	end
	card.Size = UDim2.fromOffset(w, h)
	U.text(card, title, 20, { Position = UDim2.fromOffset(0, 10), TextColor3 = U.GOLD, ZIndex = 42 })
	local x = U.new("TextButton", { Text = "✕", Font = U.FONT, TextSize = 20, BackgroundTransparency = 1, TextColor3 = U.MUTED, Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -38, 0, 6), ZIndex = 43 }, card)
	x.Activated:Connect(closeModal)
	local body = U.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 40), Size = UDim2.new(1, -24, 1, -48), ZIndex = 42 }, card)
	build(body)
	shade.Visible = true
	modalOpen = true
end

-- ---------- ações ----------
local function apply(v: any)
	prev, V = V, v
	for _, e in v.ev or {} do
		toast(e.text, e.kind)
		if string.match(e.text, "^Nível %d+!$") then
			banner(e.text, "Suas tropas ficaram mais fortes")
			Battle.sparkle()
		end
	end
end
local onView: () -> ()
local function act(name: string, args: any?): string?
	local ok, err, v = pcall(function()
		return ActFn:InvokeServer(name, args or {})
	end)
	if not ok then
		toast("Sem conexão com o servidor", "bad")
		return "erro"
	end
	if v then
		apply(v)
		onView()
	end
	if err then
		toast(err, "bad")
	end
	return err
end

-- ---------- cartão de peça ----------
local function itemCard(parent: Instance, it: any?, label: string, pos: UDim2, size: UDim2)
	local c = U.new("Frame", { BackgroundColor3 = U.INK, Position = pos, Size = size, ZIndex = 43 }, parent)
	U.corner(c, 12)
	local rar = it and Data.RARITY[it.r]
	U.stroke(c, rar and U.hex(rar.color) or Color3.fromRGB(94, 94, 112), 3)
	U.text(c, label, 12, { Position = UDim2.fromOffset(64, 6), Size = UDim2.new(1, -70, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, ZIndex = 44 })
	if not it then
		U.text(c, "Espaço vazio", 15, { Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
		return
	end
	local ic = U.sprite(c, "icon_" .. it.slot .. "_" .. it.r, nil, { Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(8, 8), ZIndex = 44 })
	U.corner(ic, 8)
	U.text(c, U.itemName(it), 16, { Position = UDim2.fromOffset(64, 20), Size = UDim2.new(1, -70, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.hex(rar.color), ZIndex = 44 })
	U.text(c, "Nível " .. it.ilvl .. " · " .. rar.name, 12, { Position = UDim2.fromOffset(64, 40), Size = UDim2.new(1, -70, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, ZIndex = 44 })
	local y = 64
	U.text(c, U.statVal(it.main.k, it.main.v) .. " " .. Data.STAT_NAME[it.main.k], 15, { Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, -20, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
	for _, sb in it.subs or {} do
		y += 18
		U.text(c, "• " .. U.statVal(sb.k, sb.v) .. " " .. Data.STAT_NAME[sb.k], 13, { Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -24, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, ZIndex = 44 })
	end
end

local function showPending()
	local it = V and V.pending
	if not it then
		return
	end
	openModal("Nova peça!", 560, 300, function(body)
		itemCard(body, V.eq[it.slot], "Equipado", UDim2.fromOffset(0, 0), UDim2.new(0.5, -6, 0, 170))
		itemCard(body, it, "Nova", UDim2.new(0.5, 6, 0, 0), UDim2.new(0.5, -6, 0, 170))
		local d = V.compare
		local t = d == 0 and "Poder: sem mudança" or ("Poder " .. (d > 0 and "▲ +" or "▼ −") .. U.fmt(math.abs(d)))
		U.text(body, t, 17, { Position = UDim2.fromOffset(0, 176), TextColor3 = d > 0 and U.GOOD or d < 0 and U.BAD or U.PAPER, ZIndex = 43 })
		local row = U.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 204), Size = UDim2.new(1, 0, 0, 40), ZIndex = 43 }, body)
		local l = U.list(row, 12, true)
		l.HorizontalAlignment = Enum.HorizontalAlignment.Center
		U.button(row, "Equipar", d >= 0 and "green" or "gray", function()
			sound("click")
			act("equip")
			closeModal()
			Battle.sparkle()
		end, { ZIndex = 44, Size = UDim2.fromOffset(150, 38) })
		U.button(row, "Vender (+" .. U.fmt(V.pendingSell) .. " Ouro)", d < 0 and "green" or "gray", function()
			sound("coin")
			act("sell")
			closeModal()
		end, { ZIndex = 44, Size = UDim2.fromOffset(210, 38) })
	end)
end

local chestOpenT = 0
local function openChest()
	if not V then
		return
	end
	if V.pending then
		showPending()
		return
	end
	if V.seeds < 1 then
		toast("Sem Requisições: derrote rivais para ganhar mais", "bad")
		return
	end
	if not act("open") then
		chestOpenT = 0.5
		showPending()
	end
end

local function showClasses()
	openModal("Escolha a especialidade das suas tropas", 600, 300, function(body)
		local row = U.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 230), ZIndex = 43 }, body)
		U.list(row, 8, true)
		for i, c in Data.CLASSES do
			local f = U.new("Frame", { BackgroundColor3 = U.INK, Size = UDim2.new(1 / 3, -6, 1, 0), LayoutOrder = i, ZIndex = 43 }, row)
			U.corner(f, 12)
			U.sprite(f, "unit_" .. c.id, nil, { Size = UDim2.fromOffset(130, 92), Position = UDim2.new(0.5, -65, 0, 4), ZIndex = 44 })
			U.text(f, c.icon .. " " .. c.name, 16, { Position = UDim2.fromOffset(0, 100), ZIndex = 44 })
			U.text(f, c.text, 12, { Position = UDim2.fromOffset(6, 122), Size = UDim2.new(1, -12, 0, 32), TextWrapped = true, TextColor3 = U.MUTED, ZIndex = 44 })
			U.button(f, "Escolher", "gold", function()
				if not act("class", { id = c.id }) then
					closeModal()
					banner("Agora você é " .. c.name .. "!")
					Battle.sparkle()
				end
			end, { Position = UDim2.new(0.5, -60, 1, -46), Size = UDim2.fromOffset(120, 36), ZIndex = 44 })
		end
		U.text(body, "A escolha é definitiva.", 12, { Position = UDim2.fromOffset(0, 236), TextColor3 = U.MUTED, ZIndex = 43 })
	end)
end

local function showOffline()
	local o = V and V.offline
	if not o then
		return
	end
	openModal("Bem-vindo de volta!", 460, 210, function(body)
		U.text(body, "Enquanto você esteve fora (" .. U.timeTxt(o.secs) .. "), suas tropas derrotaram " .. U.fmt(o.kills) .. " rivais.", 13, { Size = UDim2.new(1, 0, 0, 36), TextWrapped = true, TextColor3 = U.MUTED, ZIndex = 43 })
		local row = U.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 34), ZIndex = 43 }, body)
		local l = U.list(row, 10, true)
		l.HorizontalAlignment = Enum.HorizontalAlignment.Center
		for _, r in { { "gold", o.gold }, { "xp", o.xp }, { "seed", o.seeds } } do
			local p = U.new("Frame", { BackgroundColor3 = U.INK, Size = UDim2.fromOffset(110, 34), ZIndex = 43 }, row)
			U.corner(p, 17)
			U.sprite(p, "icon_" .. r[1], nil, { Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(6, 5), ZIndex = 44 })
			U.text(p, "+" .. U.fmt(r[2]), 15, { Size = UDim2.new(1, -36, 1, 0), Position = UDim2.fromOffset(34, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
		end
		U.button(body, "Coletar", "green", function()
			act("claimOffline")
			sound("coin")
			closeModal()
		end, { Position = UDim2.new(0.5, -70, 0, 100), ZIndex = 44 })
	end)
end

-- ---------- abas do painel ----------
local function clearPane()
	for _, c in pane:GetChildren() do
		c:Destroy()
	end
end
local function statRows(parent: Instance, rows: { { string } }, order: number)
	for i, r in rows do
		local f = U.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = order + i, ZIndex = 22 }, parent)
		U.text(f, r[1], 13, { Size = UDim2.fromScale(0.6, 1), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, ZIndex = 22 })
		U.text(f, r[2], 13, { Size = UDim2.fromScale(0.4, 1), Position = UDim2.fromScale(0.6, 0), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 22 })
	end
end

local goStarter: () -> ()
local goSummonCmdr: () -> ()
local function cmdrBlock()
	local f = U.new("Frame", { BackgroundColor3 = U.INK, BackgroundTransparency = 0.25, Size = UDim2.new(1, 0, 0, 92), LayoutOrder = 0, ZIndex = 22 }, pane)
	U.corner(f, 10)
	local cm = nil
	for _, x in V.cmdrs do
		if x.id == V.cmdrEq then
			cm = x
		end
	end
	if cm then
		local rar = Data.RARITY[cm.r]
		U.stroke(f, U.hex(rar.color), 2)
		U.sprite(f, "cmdr_" .. cm.id, nil, { Size = UDim2.fromOffset(70, 86), Position = UDim2.fromOffset(4, 3), ZIndex = 23 })
		U.text(f, cm.name .. " · Nv " .. cm.lvl, 15, { Position = UDim2.fromOffset(80, 6), Size = UDim2.new(1, -86, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.hex(rar.color), ZIndex = 23 })
		U.text(f, cm.era .. " · " .. cm.spec, 11, { Position = UDim2.fromOffset(80, 25), Size = UDim2.new(1, -86, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, ZIndex = 23 })
		local cb = V.cmdrBonus
		local spec = cb.spec > 1 and (" (especialidade ×" .. (string.gsub(tostring(cb.spec), "%.", ",")) .. ")") or ""
		U.text(f, "+" .. U.pct(cb.atk) .. " de ataque e vida" .. spec .. " · coleção +" .. U.pct(cb.coll), 11, { Position = UDim2.fromOffset(80, 40), Size = UDim2.new(1, -86, 0, 26), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 })
		U.button(f, "Trocar", "blue", function()
			goSummonCmdr()
		end, { Position = UDim2.new(1, -86, 1, -28), Size = UDim2.fromOffset(80, 24), TextSize = 12, ZIndex = 23 })
	else
		U.text(f, "Nenhum comandante lidera suas tropas.", 13, { Position = UDim2.fromOffset(0, 12), ZIndex = 23 })
		U.button(f, "Escolher comandante", "green", function()
			goStarter()
		end, { Position = UDim2.new(0.5, -90, 0, 44), Size = UDim2.fromOffset(180, 34), TextSize = 14, ZIndex = 23 })
	end
end

local function heroPane()
	U.list(pane, 4)
	cmdrBlock()
	local grid = U.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 150), LayoutOrder = 1, ZIndex = 22 }, pane)
	U.new("UIGridLayout", { CellSize = UDim2.new(0.25, -6, 0, 70), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, s in Data.SLOTS do
		local it = V.eq[s.id]
		local b = U.new("TextButton", { Text = "", BackgroundColor3 = U.INK, LayoutOrder = i, ZIndex = 22, AutoButtonColor = true }, grid)
		U.corner(b, 10)
		U.stroke(b, it and U.hex(Data.RARITY[it.r].color) or Color3.fromRGB(94, 94, 112), 3)
		local ic = U.sprite(b, "icon_" .. s.id .. "_" .. (it and it.r or 1), nil, { Size = UDim2.fromOffset(48, 48), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 23 })
		if it then
			U.text(b, "Nv" .. it.ilvl, 11, { Size = UDim2.new(1, -4, 0, 12), Position = UDim2.new(0, 0, 1, -14), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 24 })
			b.Activated:Connect(function()
				openModal(s.name, 300, 240, function(body)
					itemCard(body, it, "Equipado", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 170))
				end)
			end)
		else
			ic.ImageTransparency = 0.75
			b.Activated:Connect(function()
				toast(s.name .. ": abra a Caixa para conseguir uma peça")
			end)
		end
	end
	local st = V.st
	statRows(pane, {
		{ "Poder", U.fmt(V.power) }, { "Ataque", U.fmt(st.atk) }, { "Vida", U.fmt(st.hp) }, { "Defesa", U.fmt(st.def) },
		{ "Crítico", U.pct(st.crit) }, { "Dano crítico", "+" .. U.pct(st.critDmg) }, { "Vel. de ataque", "+" .. U.pct(st.aspd) },
		{ "Roubo de vida", U.pct(st.steal) }, { "Esquiva", U.pct(st.dodge) }, { "Bloqueio", U.pct(st.block) },
	}, 10)
	local c = V.class ~= "" and Data.CLASS_BY_ID[V.class]
	if c then
		U.text(pane, "Tropa: " .. c.icon .. " " .. c.name .. " (" .. c.text .. ")", 12, { Size = UDim2.new(1, 0, 0, 32), TextWrapped = true, TextColor3 = U.MUTED, LayoutOrder = 30, ZIndex = 22 })
	elseif V.lvl >= Data.CLASS_LVL then
		U.button(pane, "Escolher especialidade", "gold", showClasses, { LayoutOrder = 30, ZIndex = 22 })
	else
		U.text(pane, "Especialidade: libera no nível " .. Data.CLASS_LVL, 12, { TextColor3 = U.MUTED, LayoutOrder = 30, ZIndex = 22 })
	end
end

local holding: string? = nil
-- o painel é redesenhado a cada compra: soltar o dedo em qualquer lugar encerra a compra contínua
UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = nil
	end
end)
local function trainPane()
	U.list(pane, 6)
	for i, t in V.train do
		local f = U.new("Frame", { BackgroundColor3 = U.INK, Size = UDim2.new(1, 0, 0, 54), LayoutOrder = i, ZIndex = 22 }, pane)
		U.corner(f, 10)
		U.text(f, t.icon, 22, { Size = UDim2.fromOffset(36, 54), ZIndex = 23 })
		U.text(f, t.name .. " · Nv " .. t.lvl, 14, { Position = UDim2.fromOffset(40, 8), Size = UDim2.new(1, -150, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23 })
		U.text(f, "+" .. U.pct(t.pct) .. " por nível · total ×" .. (string.gsub(string.format("%.2f", t.mult), "%.", ",")), 11, { Position = UDim2.fromOffset(40, 28), Size = UDim2.new(1, -150, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, ZIndex = 23 })
		local can = V.gold >= t.cost
		local b = U.button(f, "🪙 " .. U.fmt(t.cost), can and "green" or "gray", function() end, { Position = UDim2.new(1, -104, 0.5, -17), Size = UDim2.fromOffset(96, 34), ZIndex = 23 })
		-- segurar compra vários níveis
		b.MouseButton1Down:Connect(function()
			holding = t.id
			act("train", { id = t.id })
			task.spawn(function()
				task.wait(0.35)
				while holding == t.id do
					local cur = nil
					for _, x in V.train do
						if x.id == t.id then
							cur = x
						end
					end
					if not cur or V.gold < cur.cost or act("train", { id = t.id }) then
						break
					end
					task.wait(0.12)
				end
			end)
		end)
		b.MouseButton1Up:Connect(function()
			holding = nil
		end)
		b.MouseLeave:Connect(function()
			holding = nil
		end)
	end
	U.text(pane, "Segure o botão para treinar vários níveis. O Treino vale para sempre.", 12, { Size = UDim2.new(1, 0, 0, 32), TextWrapped = true, TextColor3 = U.MUTED, LayoutOrder = 10, ZIndex = 22 })
end

local function oddsRows(order: number)
	local c = V.chest
	local nextOk = c.lvl < c.max
	local function row(i: number, a: string, b: string, d: string, color: Color3?, dColor: Color3?)
		local f = U.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = order + i, ZIndex = 22 }, pane)
		U.text(f, a, 13, { Size = UDim2.fromScale(0.42, 1), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color or U.MUTED, ZIndex = 22 })
		U.text(f, b, 13, { Size = UDim2.fromScale(0.25, 1), Position = UDim2.fromScale(0.42, 0), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 22 })
		U.text(f, d, 13, { Size = UDim2.fromScale(0.33, 1), Position = UDim2.fromScale(0.67, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = dColor or U.PAPER, ZIndex = 22 })
	end
	local fmtP = function(x: number): string
		return (string.gsub(tostring(x), "%.", ",")) .. "%"
	end
	row(0, "Raridade", "Agora", nextOk and "Próximo" or "")
	for i, r in Data.RARITY do
		local up = nextOk and c.next[i] > c.odds[i]
		row(i, r.name, fmtP(c.odds[i]), nextOk and fmtP(c.next[i]) or "", U.hex(r.color), up and U.GOOD or nil)
	end
end

local function chestPane()
	U.list(pane, 4)
	local c = V.chest
	U.text(pane, "Caixa nível " .. c.lvl .. (c.lvl >= c.max and " (máximo)" or ""), 17, { LayoutOrder = 1, ZIndex = 22, TextColor3 = U.GOLD })
	U.text(pane, "Chances de cada raridade ao abrir a Caixa:", 12, { LayoutOrder = 2, ZIndex = 22, TextColor3 = U.MUTED })
	oddsRows(3)
	if c.lvl >= c.max then
		return
	end
	if c.upEnd > 0 then
		local left = c.upEnd - V.now
		U.text(pane, "Melhorando… falta " .. U.timeTxt(left), 13, { LayoutOrder = 20, ZIndex = 22 })
		local bg = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(20, 15, 28), Size = UDim2.new(1, 0, 0, 12), LayoutOrder = 21, ZIndex = 22 }, pane)
		U.corner(bg, 6)
		local fill = U.new("Frame", { BackgroundColor3 = U.GOOD, Size = UDim2.fromScale(math.clamp(1 - left / c.time, 0, 1), 1), ZIndex = 23 }, bg)
		U.corner(fill, 6)
	else
		U.button(pane, "Melhorar: " .. U.fmt(c.cost) .. " Ouro · " .. U.timeTxt(c.time), V.gold >= c.cost and "gold" or "gray", function()
			if not act("chestUp") then
				sound("coin")
				toast("Caixa melhorando!", "good")
			end
		end, { LayoutOrder = 20, Size = UDim2.new(1, 0, 0, 38), ZIndex = 22 })
	end
end

-- ---------- Masmorras diárias ----------
local function rewardPills(parent: Instance, r: any, y: number)
	local row = U.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 34), ZIndex = 43 }, parent)
	local l = U.list(row, 10, true)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	for _, x in { { "icon_gold", r.gold }, { "icon_seed", r.seeds }, { "icon_gem", r.gems } } do
		if x[2] and x[2] > 0 then
			local p = U.new("Frame", { BackgroundColor3 = U.INK, Size = UDim2.fromOffset(110, 34), ZIndex = 43 }, row)
			U.corner(p, 17)
			U.sprite(p, x[1], nil, { Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(6, 5), ZIndex = 44 })
			U.text(p, "+" .. U.fmt(x[2]), 15, { Size = UDim2.new(1, -36, 1, 0), Position = UDim2.fromOffset(34, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
		end
	end
end
local dungeonRun = 0
local function runDungeon(id: string, sweep: boolean)
	if act(sweep and "sweep" or "dungeon", { id = id }) then
		return
	end
	local res = V.lastDungeon
	if not res then
		return
	end
	local d = nil
	for _, x in V.dungeons do
		if x.id == id then
			d = x
		end
	end
	if not d then
		return
	end
	sound("click")
	if res.sweep then
		sound("coin")
		openModal(d.name .. " · Nv " .. res.lvl, 420, 170, function(body)
			U.text(body, "Varredura feita: prêmio garantido do seu melhor nível.", 13, { TextColor3 = U.MUTED, ZIndex = 43 })
			rewardPills(body, res.reward, 26)
			U.button(body, "OK", "green", closeModal, { Position = UDim2.new(0.5, -60, 0, 72), Size = UDim2.fromOffset(120, 36), ZIndex = 44 })
		end)
		return
	end
	dungeonRun += 1
	local run = dungeonRun
	openModal(d.name .. " · Nível " .. res.lvl, 470, 300, function(body)
		local arena = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(90, 154, 208), Size = UDim2.new(1, 0, 0, 140), ZIndex = 43 }, body)
		U.corner(arena, 12)
		U.stroke(arena)
		U.new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(126, 200, 240), Color3.fromRGB(58, 106, 74)), Rotation = 90 }, arena)
		local heroI = U.sprite(arena, V.cmdrEq ~= "" and ("cmdr_" .. V.cmdrEq) or ("unit_" .. (V.class ~= "" and V.class or "novice")), nil, { Size = UDim2.fromOffset(84, 110), Position = UDim2.fromOffset(20, 8), ZIndex = 44 })
		if V.petEq ~= "" then
			U.sprite(arena, "pet_" .. V.petEq, nil, { Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(4, 58), ZIndex = 45 })
		end
		local mobI = U.sprite(arena, d.mob, nil, { Size = UDim2.fromOffset(150, 110), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 6), ZIndex = 44 })
		local function hpBar(x: UDim, color: Color3): Frame
			local bg = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(20, 15, 28), Position = UDim2.new(x.Scale, x.Offset, 1, -20), Size = UDim2.new(0.4, 0, 0, 10), ZIndex = 44 }, arena)
			U.corner(bg, 5)
			local fill = U.new("Frame", { BackgroundColor3 = color, Size = UDim2.fromScale(1, 1), ZIndex = 45 }, bg)
			U.corner(fill, 5)
			return fill
		end
		local hf = hpBar(UDim.new(0, 10), U.GOOD)
		local mf = hpBar(UDim.new(0.6, -10), U.BAD)
		local clock = U.text(arena, "30s", 22, { Position = UDim2.new(0, 0, 0.5, -14), ZIndex = 45 })
		local castL = U.text(body, " ", 15, { Position = UDim2.fromOffset(0, 146), TextColor3 = Color3.fromRGB(154, 208, 255), ZIndex = 43 })
		local endF = U.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 168), Size = UDim2.new(1, 0, 0, 90), ZIndex = 43 }, body)
		local done = false
		local skip: TextButton
		local function finish()
			if done then
				return
			end
			done = true
			hf.Size = UDim2.fromScale(res.hero[#res.hero], 1)
			mf.Size = UDim2.fromScale(res.mob[#res.mob], 1)
			skip.Visible = false
			if res.win then
				U.text(endF, "Vitória em " .. math.ceil(res.t) .. "s!", 17, { TextColor3 = U.GOOD, ZIndex = 44 })
				rewardPills(endF, res.reward, 22)
				mobI.ImageTransparency = 0.7
				Battle.sparkle()
				sound("coin")
			else
				U.text(endF, res.hero[#res.hero] <= 0 and "Suas tropas recuaram." or "O tempo acabou.", 17, { TextColor3 = U.BAD, ZIndex = 44 })
				U.text(endF, "Nenhuma ordem foi gasta. Fique mais forte e tente de novo.", 12, { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 30), TextWrapped = true, TextColor3 = U.MUTED, ZIndex = 44 })
			end
			U.button(endF, "OK", "green", closeModal, { Position = UDim2.new(0.5, -60, 0, 58), Size = UDim2.fromOffset(120, 32), ZIndex = 44 })
		end
		skip = U.button(body, "Pular", "gray", finish, { Position = UDim2.new(0.5, -60, 0, 200), Size = UDim2.fromOffset(120, 34), ZIndex = 44 })
		-- a luta já foi decidida pelo servidor; aqui ela é mostrada acelerada (no máximo ~5 s)
		task.spawn(function()
			local speed = math.max(1, res.t / 5)
			local t, ci = 0, 1
			while not done and run == dungeonRun and modalOpen do
				local dt = math.min(0.1, RunService.RenderStepped:Wait())
				t += dt * speed
				local k = math.min(#res.mob - 1, t / 0.5)
				local i0 = math.floor(k)
				local fr = k - i0
				local function lerp(arr: { number }): number
					local a = arr[i0 + 1] or arr[#arr]
					local b = arr[i0 + 2] or a
					return a + (b - a) * fr
				end
				hf.Size = UDim2.fromScale(math.clamp(lerp(res.hero), 0, 1), 1)
				mf.Size = UDim2.fromScale(math.clamp(lerp(res.mob), 0, 1), 1)
				clock.Text = math.max(0, math.ceil(30 - t)) .. "s"
				local ph = math.floor(t * 3) % 2
				heroI.Position = UDim2.fromOffset(20 + ph * 6, 8)
				while ci <= #res.casts and res.casts[ci].t <= t do
					local c = res.casts[ci]
					ci += 1
					local nm = ""
					for _, x in V.skills do
						if x.id == c.id then
							nm = x.name
						end
					end
					castL.Text = nm .. (c.v > 0 and (" · " .. U.fmt(c.v)) or "")
					sound("hit")
				end
				if t >= res.t then
					finish()
				end
			end
		end)
	end)
end
local function dungeonCards(order: number)
	U.text(pane, "Operações especiais (ordens renovam todo dia):", 13, { TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, LayoutOrder = order, ZIndex = 22 })
	for i, d in V.dungeons do
		local f = U.new("Frame", { BackgroundColor3 = U.INK, Size = UDim2.new(1, 0, 0, 74), LayoutOrder = order + i, ZIndex = 22 }, pane)
		U.corner(f, 10)
		local ic = U.sprite(f, d.mob, nil, { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(4, 15), ZIndex = 23 })
		if not d.open then
			ic.ImageColor3 = Color3.fromRGB(80, 80, 90)
		end
		U.text(f, d.name .. (d.open and (" · Nv " .. (d.best + 1)) or ""), 14, { Position = UDim2.fromOffset(52, 10), Size = UDim2.new(1, -150, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 23 })
		U.text(f, d.open and (d.text .. " · 🔑 " .. d.keys .. "/" .. d.maxKeys) or ("🔒 Libera na fase " .. d.unlock), 11, { Position = UDim2.fromOffset(52, 40), Size = UDim2.new(1, -150, 0, 26), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, ZIndex = 23 })
		if d.open then
			U.button(f, "⚔ Lutar", d.keys > 0 and "red" or "gray", function()
				if d.keys > 0 then
					runDungeon(d.id, false)
				end
			end, { Position = UDim2.new(1, -92, 0, 4), Size = UDim2.fromOffset(86, 30), ZIndex = 23, TextSize = 13 })
			if d.best > 0 then
				U.button(f, "⚡ Varrer", d.keys > 0 and "blue" or "gray", function()
					if d.keys > 0 then
						runDungeon(d.id, true)
					end
				end, { Position = UDim2.new(1, -92, 0, 40), Size = UDim2.fromOffset(86, 30), ZIndex = 23, TextSize = 13 })
			end
		end
	end
end

local function infoPane()
	U.list(pane, 4)
	dungeonCards(-20)
	statRows(pane, {
		{ "Região", V.regionName }, { "Fase atual", V.zone }, { "Melhor fase", tostring(V.best) }, { "Rivais derrotados", U.fmt(V.kills) },
		{ "Chefes derrotados", U.fmt(V.bosses) }, { "Caixas abertas", U.fmt(V.opened) }, { "Dano por segundo", U.fmt(V.heroDps) }, { "Dano recebido/s", U.fmt(V.enemyDps) },
	}, 0)
	for i, r in Data.REGIONS do
		local open = V.best >= (i - 1) * 10
		U.text(pane, (open and "✅ " or "🔒 ") .. r.name .. (open and (" — Chefe: " .. r.boss) or ""), 12, { Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, LayoutOrder = 20 + i, ZIndex = 22 })
	end
	U.text(pane, "Fechou o jogo? Suas tropas continuam lutando por até 8 horas.", 12, { Size = UDim2.new(1, 0, 0, 32), TextWrapped = true, TextColor3 = U.MUTED, LayoutOrder = 40, ZIndex = 22 })
end

-- ---------- Missões diárias e conquistas (prêmios em Diamantes, conferidos no servidor) ----------
local msKind = "daily"
local function gemTag(parent: Instance, n: number, pos: UDim2)
	local f = U.new("Frame", { BackgroundTransparency = 1, Position = pos, Size = UDim2.fromOffset(50, 20), ZIndex = 23 }, parent)
	U.sprite(f, "icon_gem", nil, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(0, 1), ZIndex = 24 })
	U.text(f, "+" .. n, 12, { Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(20, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(154, 208, 255), ZIndex = 24 })
end
local function progRow(order: number, title: string, sub: string, frac: number, gems: number?, ready: boolean, done: boolean, onClaim: () -> ())
	local f = U.new("Frame", { BackgroundColor3 = U.INK, BackgroundTransparency = done and 0.6 or 0.3, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = order, ZIndex = 22 }, pane)
	U.corner(f, 10)
	U.text(f, title, 13, { Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -150, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, ZIndex = 23 })
	U.text(f, sub, 11, { Position = UDim2.fromOffset(8, 22), Size = UDim2.new(1, -150, 0, 12), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, ZIndex = 23 })
	local bg = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(10, 16, 24), Position = UDim2.fromOffset(8, 38), Size = UDim2.new(1, -150, 0, 7), ZIndex = 23 }, f)
	U.corner(bg, 4)
	local fill = U.new("Frame", { BackgroundColor3 = U.GOOD, Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1), ZIndex = 24 }, bg)
	U.corner(fill, 4)
	if gems then
		gemTag(f, gems, UDim2.new(1, -136, 0.5, -10))
	end
	U.button(f, done and "✔" or "Coletar", ready and "green" or "gray", function()
		if ready then
			onClaim()
		end
	end, { Position = UDim2.new(1, -82, 0.5, -15), Size = UDim2.fromOffset(76, 30), TextSize = 13, ZIndex = 23 })
end
local function missionsPane()
	U.list(pane, 5)
	local M = V.missions
	local seg = U.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 1, ZIndex = 22 }, pane)
	U.list(seg, 4, true)
	for i, k in { { "daily", "Diárias" }, { "ach", "Conquistas" } } do
		local b = U.new("TextButton", { Text = k[2], Font = U.FONT, TextSize = 14, Size = UDim2.new(0.5, -2, 1, 0), BackgroundColor3 = msKind == k[1] and Color3.fromRGB(200, 140, 50) or U.INK, TextColor3 = msKind == k[1] and U.PAPER or U.MUTED, LayoutOrder = i, ZIndex = 23 }, seg)
		U.corner(b, 8)
		b.Activated:Connect(function()
			sound("click")
			msKind = k[1]
			paneKey = ""
			renderPane()
		end)
	end
	local function claim(name: string, args: any?)
		if not act(name, args) then
			sound("coin")
			Battle.sparkle()
		end
	end
	if msKind == "daily" then
		local done = 0
		for _, m in M.daily do
			if m.got then
				done += 1
			end
		end
		progRow(2, "Todas as missões: " .. done .. "/" .. #M.daily, "renovam em " .. U.timeTxt(M.reset), done / #M.daily, M.bonus, M.bonusReady, M.bonusGot, function()
			claim("claimDailyBonus")
		end)
		for i, m in M.daily do
			progRow(2 + i, m.name, U.fmt(m.prog) .. "/" .. U.fmt(m.goal), m.prog / m.goal, m.gems, m.prog >= m.goal and not m.got, m.got, function()
				claim("claimDaily", { id = m.id })
			end)
		end
	else
		for i, c in M.ach do
			local stars = string.rep("★", c.tier) .. string.rep("☆", c.tiers - c.tier)
			progRow(2 + i, c.name .. " " .. U.fmt(c.goal) .. " " .. stars, c.done and "Completa!" or (U.fmt(c.prog) .. "/" .. U.fmt(c.goal)), c.prog / c.goal, (not c.done) and c.gems or nil, not c.done and c.prog >= c.goal, c.done, function()
				claim("claimAch", { id = c.id })
			end)
		end
	end
	U.text(pane, "Diamantes servem para convocar Comandantes, Ordens e Veículos.", 12, { Size = UDim2.new(1, 0, 0, 30), TextWrapped = true, TextColor3 = U.MUTED, LayoutOrder = 40, ZIndex = 22 })
end

-- ---------- Convocação: comandantes, ordens e veículos (com Diamantes) ----------
local powKind = "cmdr"
local KIND_NAME = { cmdr = { "Comandante", "Comandantes" }, skill = { "Ordem", "Ordens" }, pet = { "Veículo", "Veículos" } }
local function listOf(kind: string): { any }
	return kind == "skill" and V.skills or kind == "cmdr" and V.cmdrs or V.pets
end
local function findPow(kind: string, id: string): any
	for _, e in listOf(kind) do
		if e.id == id then
			return e
		end
	end
	return nil
end
local function powArt(kind: string, id: string): string
	return (kind == "skill" and "skill_" or kind == "cmdr" and "cmdr_" or "pet_") .. id
end
local function powTile(parent: Instance, kind: string, e: any, order: number, onClick: (() -> ())?): TextButton
	local b = U.new("TextButton", { Text = "", BackgroundColor3 = U.INK, LayoutOrder = order, ZIndex = 44, AutoButtonColor = onClick ~= nil }, parent)
	U.corner(b, 10)
	U.stroke(b, e.owned and U.hex(Data.RARITY[e.r].color) or Color3.fromRGB(58, 46, 76), 3)
	local ic = U.sprite(b, powArt(kind, e.id), nil, { Size = UDim2.fromScale(0.7, 0.7), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 45 })
	if e.owned then
		U.text(b, "Nv" .. e.lvl, 11, { Size = UDim2.fromOffset(40, 12), Position = UDim2.fromOffset(4, 2), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 46 })
		if e.eq > 0 then
			U.text(b, kind == "skill" and ("✔" .. e.eq) or "✔", 11, { Size = UDim2.fromOffset(30, 12), Position = UDim2.new(1, -34, 0, 2), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = U.GOOD, ZIndex = 46 })
		end
		local bg = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(20, 15, 28), Size = UDim2.new(1, -8, 0, 5), Position = UDim2.new(0, 4, 1, -8), ZIndex = 46 }, b)
		U.corner(bg, 3)
		local full = e.copies >= e.need
		local fill = U.new("Frame", { BackgroundColor3 = full and U.GOLD or U.GOOD, Size = UDim2.fromScale(math.clamp(e.copies / e.need, 0, 1), 1), ZIndex = 47 }, bg)
		U.corner(fill, 3)
		if full then
			U.text(b, "▲", 12, { Size = UDim2.fromOffset(16, 14), Position = UDim2.new(1, -14, 0, -4), TextColor3 = U.BAD, ZIndex = 47 })
		end
	else
		ic.ImageTransparency = 0.5
		ic.ImageColor3 = Color3.fromRGB(70, 70, 80)
	end
	if kind == "cmdr" then
		ic.Size = UDim2.fromScale(0.8, 0.78)
		ic.Position = UDim2.fromScale(0.5, 0.44)
		U.text(b, e.name, 10, { Size = UDim2.new(1, -4, 0, 12), Position = UDim2.new(0, 2, 1, -22), TextScaled = true, TextColor3 = e.owned and U.PAPER or U.MUTED, ZIndex = 46 })
	end
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

local showPower: (kind: string, id: string) -> ()
local function showStarter()
	if not V or not V.needStarter then
		return
	end
	openModal("Escolha seu primeiro comandante", 620, 310, function(body)
		local row = U.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 240), ZIndex = 43 }, body)
		U.list(row, 8, true)
		for i, id in V.starters do
			local e = findPow("cmdr", id)
			if e then
				local rar = Data.RARITY[e.r]
				local f = U.new("Frame", { BackgroundColor3 = U.INK, BackgroundTransparency = 0.2, Size = UDim2.new(1 / 3, -6, 1, 0), LayoutOrder = i, ZIndex = 43 }, row)
				U.corner(f, 12)
				U.stroke(f, U.hex(rar.color), 2)
				U.sprite(f, "cmdr_" .. id, nil, { Size = UDim2.fromOffset(110, 110), Position = UDim2.new(0.5, -55, 0, 4), ZIndex = 44 })
				U.text(f, e.name, 15, { Position = UDim2.fromOffset(0, 116), TextColor3 = U.hex(rar.color), ZIndex = 44 })
				U.text(f, e.era .. " · " .. e.spec, 11, { Position = UDim2.fromOffset(4, 136), Size = UDim2.new(1, -8, 0, 28), TextWrapped = true, TextColor3 = U.MUTED, ZIndex = 44 })
				U.text(f, "+" .. U.pct(e.bonus) .. " de ataque e vida", 12, { Position = UDim2.fromOffset(0, 164), ZIndex = 44 })
				U.button(f, "Escolher", "green", function()
					if not act("starter", { id = id }) then
						closeModal()
						banner(e.name, "lidera suas tropas na linha de frente")
						Battle.sparkle()
					end
				end, { Position = UDim2.new(0.5, -60, 1, -44), Size = UDim2.fromOffset(120, 36), ZIndex = 44 })
			end
		end
		U.text(body, "Grátis. Depois você convoca outros comandantes com Diamantes (aba Convocar).", 12, { Position = UDim2.fromOffset(0, 244), TextColor3 = U.MUTED, ZIndex = 43 })
	end)
end
local function showSummonOdds(kind: string)
	local odds = kind == "cmdr" and V.cmdrOdds or V.summonOdds
	openModal("Chances: " .. KIND_NAME[kind][2], 520, 250, function(body)
		for i, r in Data.RARITY do
			local names = {}
			for _, e in listOf(kind) do
				if e.r == i then
					table.insert(names, e.name)
				end
			end
			if #names > 5 then
				local n = #names
				names = { names[1], names[2], names[3], names[4], "+" .. (n - 4) }
			end
			local y = (i - 1) * 24
			U.text(body, r.name, 14, { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(110, 22), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.hex(r.color), ZIndex = 43 })
			U.text(body, (string.gsub(tostring(odds[i]), "%.", ",")) .. "%", 14, { Position = UDim2.fromOffset(110, y), Size = UDim2.fromOffset(70, 22), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 43 })
			U.text(body, table.concat(names, ", "), 13, { Position = UDim2.fromOffset(196, y), Size = UDim2.new(1, -196, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, ZIndex = 43 })
		end
		U.text(body, "Repetidos viram cópias para subir o nível.", 12, { Position = UDim2.fromOffset(0, 152), Size = UDim2.new(1, 0, 0, 16), TextColor3 = U.MUTED, ZIndex = 43 })
	end)
end
local function summon(kind: string, n: number)
	if act("summon", { kind = kind, n = n }) then
		return
	end
	local ls = V.lastSummon
	if not ls then
		return
	end
	sound("coin")
	openModal(n > 1 and ("Convocação ×" .. n) or "Convocação", 470, n > 1 and 260 or 200, function(body)
		local grid = U.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, n > 1 and 150 or 76), ZIndex = 43 }, body)
		local gl = U.new("UIGridLayout", { CellSize = UDim2.fromOffset(72, 72), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
		local best = nil
		for i, x in ls.got do
			local e = findPow(kind, x.id)
			if e then
				local t = powTile(grid, kind, e, i)
				if x.new then
					U.text(t, "NOVO!", 11, { Size = UDim2.new(1, 0, 0, 12), Position = UDim2.new(0, 0, 1, -22), TextColor3 = U.GOLD, ZIndex = 47 })
				end
				if not best or e.r > best.r then
					best = e
				end
			end
		end
		if best then
			U.text(body, "Melhor: " .. best.name .. " (" .. Data.RARITY[best.r].name .. ")", 15, { Position = UDim2.new(0, 0, 1, -64), Size = UDim2.new(1, 0, 0, 18), TextColor3 = U.hex(Data.RARITY[best.r].color), ZIndex = 43 })
			if best.r >= 5 then
				Battle.sparkle()
			end
		end
		local row = U.new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -40), Size = UDim2.new(1, 0, 0, 38), ZIndex = 43 }, body)
		local l = U.list(row, 12, true)
		l.HorizontalAlignment = Enum.HorizontalAlignment.Center
		U.button(row, "De novo ×" .. n, V.gems >= V.summonCost[kind] * n and "blue" or "gray", function()
			closeModal()
			summon(kind, n)
		end, { ZIndex = 44, Size = UDim2.fromOffset(150, 36) })
		U.button(row, "OK", "green", closeModal, { ZIndex = 44, Size = UDim2.fromOffset(100, 36) })
	end)
end
showPower = function(kind: string, id: string)
	local e = findPow(kind, id)
	if not e then
		return
	end
	local rar = Data.RARITY[e.r]
	openModal(e.name, 520, 250, function(body)
		local ic = U.sprite(body, powArt(kind, e.id), nil, { Size = UDim2.fromOffset(56, 56), ZIndex = 43 })
		if not e.owned then
			ic.ImageColor3 = Color3.fromRGB(80, 80, 90)
		end
		local per = kind == "skill" and Data.SKILL_LVL or kind == "cmdr" and Data.CMDR_LVL or Data.PET_LVL
		U.text(body, rar.name .. (e.owned and (" · Nível " .. e.lvl) or " · ainda não tem"), 13, { Position = UDim2.fromOffset(66, 0), Size = UDim2.new(1, -66, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.hex(rar.color), ZIndex = 43 })
		local desc = kind == "cmdr" and (e.era .. " · " .. e.spec .. " · liderando: +" .. U.pct(e.bonus) .. " de ataque e vida") or e.text
		U.text(body, desc, 15, { Position = UDim2.fromOffset(66, 18), Size = UDim2.new(1, -66, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = kind == "cmdr", ZIndex = 43 })
		local extra = kind == "skill" and ("Recarga: " .. e.cd .. " s") or kind == "cmdr" and ("Especialidade igual à tropa: ×" .. (string.gsub(tostring(Data.CMDR_SPEC_MATCH), "%.", ","))) or ("Atira junto com suas tropas (" .. U.pct(e.dps) .. " do ataque por segundo)")
		U.text(body, extra .. " · +" .. U.pct(per) .. " de efeito por nível", 12, { Position = UDim2.fromOffset(66, 38), Size = UDim2.new(1, -66, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, ZIndex = 43 })
		if e.owned then
			U.text(body, "Cópias para o próximo nível: " .. e.copies .. "/" .. e.need, 12, { Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = U.MUTED, ZIndex = 43 })
			local bg = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(20, 15, 28), Position = UDim2.fromOffset(0, 86), Size = UDim2.new(1, 0, 0, 10), ZIndex = 43 }, body)
			U.corner(bg, 5)
			local fill = U.new("Frame", { BackgroundColor3 = U.GOOD, Size = UDim2.fromScale(math.clamp(e.copies / e.need, 0, 1), 1), ZIndex = 44 }, bg)
			U.corner(fill, 5)
			local row = U.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 108), Size = UDim2.new(1, 0, 0, 84), ZIndex = 43 }, body)
			local gl = U.new("UIGridLayout", { CellSize = UDim2.fromOffset(160, 36), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, row)
			gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
			U.button(row, "Subir nível", e.copies >= e.need and "green" or "gray", function()
				if not act(kind == "skill" and "upSkill" or kind == "cmdr" and "upCmdr" or "upPet", { id = id }) then
					Battle.sparkle()
					showPower(kind, id)
				end
			end, { ZIndex = 44, TextSize = 14 })
			if kind == "skill" then
				if e.eq > 0 then
					U.button(row, "Tirar", "gray", function()
						if not act("unequipSkill", { id = id }) then
							showPower(kind, id)
						end
					end, { ZIndex = 44, TextSize = 14 })
				end
				local n = #V.skillEq
				for s = 1, math.min(Data.SKILL_SLOTS, n + (e.eq > 0 and 0 or 1)) do
					if s ~= e.eq then
						local other = V.skillEq[s]
						local o = other and findPow("skill", other)
						U.button(row, o and ("Trocar com " .. o.name) or ("Equipar no espaço " .. s), "gold", function()
							if not act("equipSkill", { id = id, slot = s }) then
								showPower(kind, id)
							end
						end, { ZIndex = 44, TextSize = 13 })
					end
				end
			elseif kind == "cmdr" then
				if e.eq == 0 then
					U.button(row, "Liderar a batalha", "gold", function()
						if not act("equipCmdr", { id = id }) then
							Battle.sparkle()
							closeModal()
							banner(e.name, "agora lidera suas tropas")
						end
					end, { ZIndex = 44, TextSize = 13 })
				end
			elseif e.eq == 0 then
				U.button(row, "Levar para a batalha", "gold", function()
					if not act("equipPet", { id = id }) then
						Battle.sparkle()
						closeModal()
					end
				end, { ZIndex = 44, TextSize = 13 })
			end
		end
	end)
end

goStarter = showStarter
goSummonCmdr = function()
	powKind = "cmdr"
	openTab("powers")
end

local function powersPane()
	U.list(pane, 6)
	local seg = U.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 1, ZIndex = 22 }, pane)
	U.list(seg, 4, true)
	for i, k in { { "cmdr", "Comandantes" }, { "skill", "Ordens" }, { "pet", "Veículos" } } do
		local b = U.new("TextButton", { Text = k[2], Font = U.FONT, TextSize = 13, Size = UDim2.new(1 / 3, -3, 1, 0), BackgroundColor3 = powKind == k[1] and U.PANEL2 or U.INK, TextColor3 = powKind == k[1] and U.GOLD or U.MUTED, LayoutOrder = i, ZIndex = 23 }, seg)
		U.corner(b, 8)
		b.Activated:Connect(function()
			sound("click")
			powKind = k[1]
			paneKey = ""
			renderPane()
		end)
	end
	local kind = powKind
	local sum = U.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 2, ZIndex = 22 }, pane)
	U.list(sum, 6, true)
	if kind == "cmdr" and V.needStarter then
		U.button(sum, "Escolher o primeiro comandante (grátis)", "green", showStarter, { Size = UDim2.fromScale(1, 1), ZIndex = 23, TextSize = 13 })
	else
		for i, n in { 1, 10 } do
			local cost = V.summonCost[kind] * n
			U.button(sum, "Convocar ×" .. n .. " · 💎" .. U.fmt(cost), V.gems >= cost and "blue" or "gray", function()
				summon(kind, n)
			end, { Size = UDim2.new(0.5, -3, 1, 0), LayoutOrder = i, ZIndex = 23, TextSize = 13 })
		end
	end
	local link = U.new("TextButton", { Text = "Ver as chances da convocação", Font = U.FONT, TextSize = 12, BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(154, 208, 255), Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 3, ZIndex = 22 }, pane)
	link.Activated:Connect(function()
		showSummonOdds(kind)
	end)
	local grid = U.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 200), LayoutOrder = 4, ZIndex = 22 }, pane)
	U.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 0, kind == "cmdr" and 110 or 94), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, e in listOf(kind) do
		local t = powTile(grid, kind, e, i, function()
			sound("click")
			showPower(kind, e.id)
		end)
		t.ZIndex = 22
	end
	local tip = kind == "skill" and ("Equipe até " .. Data.SKILL_SLOTS .. " ordens: elas são usadas sozinhas quando a recarga termina.")
		or kind == "cmdr" and ("O comandante que lidera dá bônus de ataque e vida (maior se a especialidade for a da sua tropa). Cada comandante da coleção soma +" .. U.pct(Data.CMDR_COLLECTION) .. " de ataque.")
		or "O veículo dá um bônus e atira junto com suas tropas."
	U.text(pane, tip, 12, { Size = UDim2.new(1, 0, 0, 32), TextWrapped = true, TextColor3 = U.MUTED, LayoutOrder = 5, ZIndex = 22 })
	U.text(pane, "Ganhe Diamantes vencendo Chefes (+" .. Data.GEMS_BOSS .. ") e batendo seu recorde de fase (+" .. Data.GEMS_RECORD .. ").", 12, { Size = UDim2.new(1, 0, 0, 32), TextWrapped = true, TextColor3 = U.MUTED, LayoutOrder = 6, ZIndex = 22 })
end

renderPane = function()
	if not V or not side.Visible then
		return
	end
	local key = tab
	if tab == "hero" then
		local parts = {}
		for _, s in Data.SLOTS do
			local it = V.eq[s.id]
			table.insert(parts, it and (it.id .. ":") or "-")
		end
		key ..= table.concat(parts) .. V.lvl .. V.class .. V.power .. V.cmdrEq
	elseif tab == "train" then
		for _, t in V.train do
			key ..= t.lvl .. (V.gold >= t.cost and "y" or "n")
		end
	elseif tab == "powers" then
		key ..= powKind .. V.gems
		for _, e in V.skills do
			key ..= e.lvl .. ":" .. e.copies .. ":" .. e.eq .. ","
		end
		for _, e in V.pets do
			key ..= e.lvl .. ":" .. e.copies .. ":" .. e.eq .. ","
		end
		for _, e in V.cmdrs do
			key ..= e.lvl .. ":" .. e.copies .. ":" .. e.eq .. ","
		end
	elseif tab == "missions" then
		local M = V.missions
		key ..= msKind .. tostring(M.bonusGot) .. math.floor(M.reset / 60)
		for _, m in M.daily do
			key ..= m.prog .. tostring(m.got) .. ","
		end
		for _, c in M.ach do
			key ..= c.tier .. ":" .. c.prog .. ","
		end
	elseif tab == "chest" then
		key ..= V.chest.lvl .. ":" .. V.chest.upEnd .. ":" .. tostring(V.gold >= V.chest.cost) .. ":" .. (V.chest.upEnd > 0 and math.ceil(V.chest.upEnd - V.now) or 0)
	else
		key ..= V.best .. ":" .. V.kills .. ":" .. V.opened
		for _, d in V.dungeons do
			key ..= d.id .. d.best .. ":" .. d.keys
		end
	end
	if key == paneKey then
		return
	end
	paneKey = key
	for id, b in tabBtns do
		b.TextColor3 = (side.Visible and id == tab) and U.GOLD or U.PAPER
	end
	clearPane()
	if tab == "hero" then
		heroPane()
	elseif tab == "train" then
		trainPane()
	elseif tab == "powers" then
		powersPane()
	elseif tab == "chest" then
		chestPane()
	elseif tab == "missions" then
		missionsPane()
	else
		infoPane()
	end
end

-- ---------- botões da batalha ----------
local chestBtn = U.new("ImageButton", { BackgroundTransparency = 1, Size = UDim2.fromOffset(96, 80), Position = UDim2.new(0, 14, 1, -110), ZIndex = 20, ScaleType = Enum.ScaleType.Fit }, gui)
U.setSprite(chestBtn :: any, "chest_1")
chestBtn.Size = UDim2.fromOffset(96, 80)
local chestCount = U.text(chestBtn, "📦 0", 16, { Position = UDim2.new(0, 0, 1, -2), ZIndex = 21 })
chestBtn.Activated:Connect(function()
	sound("click")
	openChest()
end)
local auto = false
local autoBtn: TextButton
autoBtn = U.button(gui, "Auto: não", "gray", function()
	auto = not auto
	autoBtn.Text = auto and "Auto: sim" or "Auto: não"
	U.recolor(autoBtn, auto and "green" or "gray")
	toast(auto and "Auto: abre a Caixa, equipa o que for melhor e vende o resto" or "Auto desligado")
end, { Position = UDim2.new(0, 124, 1, -52), Size = UDim2.fromOffset(110, 34), ZIndex = 20, TextSize = 14 })
local bossBtn = U.button(gui, "⚔ Desafiar o Chefe", "red", function()
	act("challenge")
end, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 100), Size = UDim2.fromOffset(200, 40), ZIndex = 20, Visible = false })
-- barra de ordens: recarga de cada uma (usadas sozinhas)
local skillBar = U.new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 244, 1, -58), Size = UDim2.fromOffset(160, 48), ZIndex = 20 }, gui)
U.list(skillBar, 6, true)
local skillBtns: { any } = {}
local skillKey = ""
local function renderSkillBar()
	local key = table.concat(V.skillEq, ",")
	if key ~= skillKey then
		skillKey = key
		for _, c in skillBar:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		skillBtns = {}
		for s = 1, Data.SKILL_SLOTS do
			local id = V.skillEq[s]
			local b = U.new("TextButton", { Name = "Skill" .. s, Text = id and "" or "+", Font = U.FONT, TextSize = 20, TextColor3 = U.MUTED, BackgroundColor3 = U.INK, BackgroundTransparency = id and 0 or 0.5, Size = UDim2.fromOffset(46, 46), LayoutOrder = s, ZIndex = 21, ClipsDescendants = true }, skillBar)
			U.corner(b, 10)
			local st = U.stroke(b, U.INK, 3)
			local cover, cdL = nil, nil
			if id then
				U.sprite(b, "skill_" .. id, nil, { Size = UDim2.fromScale(1, 1), ZIndex = 22 })
				cover = U.new("Frame", { BackgroundColor3 = Color3.fromRGB(10, 6, 16), BackgroundTransparency = 0.3, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 23 }, b)
				cdL = U.text(b, "", 15, { Size = UDim2.fromScale(1, 1), ZIndex = 24 })
			end
			b.Activated:Connect(function()
				sound("click")
				if id then
					showPower("skill", id)
				else
					powKind = "skill"
					openTab("powers")
				end
			end)
			skillBtns[s] = { cover = cover, label = cdL, stroke = st }
		end
	end
	for i, c in V.skillCd do
		local sb = skillBtns[i]
		if sb and sb.cover then
			sb.cover.Size = UDim2.fromScale(1, math.clamp(c.left / c.max, 0, 1))
			sb.label.Text = c.left > 0.5 and tostring(math.ceil(c.left)) or ""
			if sb.stroke then
				sb.stroke.Color = c.left <= 0.5 and U.GOLD or U.INK
			end
		end
	end
end
local gear = U.button(gui, "⚙️", "gray", function()
	openModal("Opções", 380, 170, function(body)
		local b: TextButton
		b = U.button(body, muted and "🔇 Som desligado" or "🔊 Som ligado", "blue", function()
			muted = not muted
			b.Text = muted and "🔇 Som desligado" or "🔊 Som ligado"
		end, { Position = UDim2.new(0.5, -90, 0, 10), Size = UDim2.fromOffset(180, 38), ZIndex = 44 })
		U.text(body, "7x Kingdom: Linha de Frente — seu progresso é salvo na sua conta do Roblox.", 12, { Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 32), TextWrapped = true, TextColor3 = U.MUTED, ZIndex = 43 })
	end)
end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(38, 34), ZIndex = 21 })
local _ = gear

local function chestArt(l: number): string
	return "chest_" .. (l >= 8 and 8 or l >= 4 and 4 or 1)
end

local classAsked, offShown, starterAsked = false, false, false
onView = function()
	if not V then
		return
	end
	goldL.Text = U.fmt(V.gold)
	seedL.Text = U.fmt(V.seeds)
	gemL.Text = U.fmt(V.gems)
	local keysLeft = false
	for _, d in V.dungeons do
		if d.open and d.keys > 0 then
			keysLeft = true
		end
	end
	tabDots.info.Visible = keysLeft
	local upgradable = V.needStarter
	for _, l in { V.cmdrs, V.skills, V.pets } do
		for _, e in l do
			if e.owned and e.copies >= e.need then
				upgradable = true
			end
		end
	end
	tabDots.powers.Visible = upgradable
	tabDots.hero.Visible = V.pending ~= nil
	tabDots.missions.Visible = V.missions.ready
	renderSkillBar()
	chestCount.Text = "📦 " .. U.fmt(V.seeds)
	pwL.Text = "⚡ " .. U.fmt(V.power)
	lvlL.Text = tostring(V.lvl)
	xpFill.Size = UDim2.fromScale(math.clamp(V.xp / V.xpNeed, 0, 1), 1)
	U.setSprite(face, V.cmdrEq ~= "" and ("cmdr_" .. V.cmdrEq) or ("unit_" .. (V.class ~= "" and V.class or "novice")))
	zoneL.Text = V.regionName .. " · " .. V.zone
	pips.Visible = not V.boss
	bossBar.Visible = V.boss
	if V.boss then
		bossFill.Size = UDim2.fromScale(math.clamp(1 - V.fight.t / V.fight.bossTime, 0, 1), 1)
	end
	for i, p in pipList do
		p.BackgroundColor3 = i <= V.wave and U.GOLD or Color3.fromRGB(20, 15, 28)
	end
	U.setSprite(chestBtn :: any, chestArt(V.chest.lvl) .. (chestOpenT > 0 and "_open" or ""))
	bossBtn.Visible = V.blocked
	renderPane()
	if not offShown and V.offline then
		offShown = true
		showOffline()
	end
	if prev and V.stage ~= prev.stage then
		if V.boss then
			banner("CHEFE: " .. V.mobName, "Vença antes do tempo acabar!", Color3.fromRGB(255, 138, 122))
		elseif V.stage > prev.stage then
			banner("Fase " .. V.zone, V.regionName)
		end
	end
	if V.needStarter and not starterAsked and not modalOpen then
		starterAsked = true
		showStarter()
	end
	if V.lvl >= Data.CLASS_LVL and V.class == "" and not classAsked and not modalOpen then
		classAsked = true
		showClasses()
	end
end

local autoT = 0
local function autoStep()
	if not auto or modalOpen or not V then
		return
	end
	if V.pending then
		local it, d = V.pending, V.compare
		if d > 0 then
			if not act("equip") then
				toast("Equipou " .. U.itemName(it) .. " (+" .. U.fmt(d) .. " Poder)", "good")
				Battle.sparkle()
			end
		else
			act("sell")
		end
	elseif V.seeds > 0 then
		if not act("open") then
			chestOpenT = 0.4
		end
	end
end

Battle.init(gui, {
	goldIcon = goldIcon,
	sideWidth = function(): number
		return side.Visible and side.AbsoluteSize.X + 16 or 0
	end,
	sound = sound,
})

StateEv.OnClientEvent:Connect(function(v)
	apply(v)
	Battle.diff(prev, V)
	onView()
end)

RunService.RenderStepped:Connect(function(dt)
	chestOpenT = math.max(0, chestOpenT - dt)
	Battle.update(dt, V)
	autoT += dt
	if autoT >= 1 then
		autoT = 0
		task.spawn(autoStep)
	end
end)

-- celular pequeno: painel um pouco mais estreito
local function fit()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
	SIDE_W = math.clamp(math.floor(vp.X * 0.36), 240, 330)
	side.Size = UDim2.new(0, SIDE_W, 1, -140)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end
