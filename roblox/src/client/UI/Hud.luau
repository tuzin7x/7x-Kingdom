-- 7x Kingdom — HUD: perfil, recursos, filas, missão, atalhos (Loja, Ofertas, VIP, Campanha, Login), menu e avisos
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))

local H = {}
H.handlers = {} :: { [string]: (...any) -> () } -- ações dos botões (definidas no Main)
local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")

local screen, root, scale
local profileName, profilePower, vipBadge, avatarBox
local resLabels = {}
local queuesFrame, questBox, questTitle, questText, questPulse
local offersBtn, offersTime, vipBtn, loginDot, repDot, navViewText, navViewIcon
local missionDot, mailDot
local eventIcon, eventTime, eventDot
local toastsFrame, alertFrame, alertText, worldHud, coordsLabel
local avatarId = ""

local function fire(name: string, ...)
	local f = H.handlers[name]
	if f then
		f(...)
	end
end

local function chip(parent: Instance, icon: string, w: number)
	local f = K.frame(parent, { Size = UDim2.fromOffset(w, 30), BackgroundColor3 = K.C.olive })
	f.BackgroundTransparency = 0.1
	K.corner(f, 15)
	K.stroke(f, Color3.new(0, 0, 0), 1, 0.5)
	K.new("TextLabel", { Size = UDim2.fromOffset(28, 30), BackgroundTransparency = 1, Text = icon, TextSize = 17 }, f)
	local l = K.new("TextLabel", { Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -32, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = "0" }, f)
	return f, l
end

local function navButton(parent: Instance, icon: string, text: string, onClick: () -> ())
	local b = K.new("TextButton", { Size = UDim2.fromOffset(62, 56), BackgroundColor3 = K.C.olive2, Text = "", AutoButtonColor = true, LayoutOrder = #parent:GetChildren() }, parent)
	K.corner(b, 10)
	K.stroke(b, Color3.new(0, 0, 0), 1, 0.4)
	local ic = K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = icon, TextSize = 22 }, b)
	local tl = K.new("TextLabel", { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = text, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.paper }, b)
	local dot = K.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = K.C.red, Visible = false }, b)
	K.round(dot)
	b.Activated:Connect(onClick)
	return b, ic, tl, dot
end

function H.init()
	screen = K.new("ScreenGui", { Name = "HUD7x", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5 }, gui)
	root = K.new("Frame", { Name = "Root", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, screen)
	scale = K.new("UIScale", {}, root)
	local function rescale()
		local vp = workspace.CurrentCamera.ViewportSize
		local k = math.clamp(math.min(vp.X / 880, vp.Y / 420), 0.6, 1.6)
		scale.Scale = k
		root.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()
	H.root = root
	H.screen = screen

	-- perfil
	local prof = K.new("TextButton", { Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(222, 52), BackgroundColor3 = K.C.olive, BackgroundTransparency = 0.1, Text = "", AutoButtonColor = true }, root)
	K.corner(prof, 12)
	K.stroke(prof, K.C.gold, 1.5, 0.3)
	avatarBox = K.new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1 }, prof)
	profileName = K.new("TextLabel", { Position = UDim2.fromOffset(56, 4), Size = UDim2.new(1, -110, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, prof)
	profilePower = K.new("TextLabel", { Position = UDim2.fromOffset(56, 26), Size = UDim2.new(1, -60, 0, 20), BackgroundTransparency = 1, Font = K.BODY, TextSize = 14, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left }, prof)
	vipBadge = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(52, 20), BackgroundColor3 = K.C.gold, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.ink, Text = "VIP 0" }, prof)
	K.corner(vipBadge, 6)
	prof.Activated:Connect(function()
		fire("profile")
	end)

	-- recursos
	local res = K.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1 }, root)
	K.list(res, 4, true)
	for _, r in Data.RES do
		local _, l = chip(res, Data.RES_ICON[r], 88)
		resLabels[r] = l
	end
	local gemsChip, gl = chip(res, "💎", 100)
	resLabels.gems = gl
	local plus = K.new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = K.C.green, Text = "+", Font = K.BOLD, TextSize = 18, TextColor3 = K.C.paper }, gemsChip)
	K.round(plus)
	plus.Activated:Connect(function()
		fire("shop", "gems")
	end)

	-- filas
	queuesFrame = K.new("Frame", { Position = UDim2.fromOffset(8, 64), Size = UDim2.fromOffset(212, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, root)
	K.list(queuesFrame, 4)

	-- missão
	questBox = K.new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 44), Size = UDim2.fromOffset(250, 56), BackgroundColor3 = K.C.olive2, Text = "", AutoButtonColor = true }, root)
	K.corner(questBox, 10)
	K.stroke(questBox, K.C.gold, 1.5, 0.2)
	questTitle = K.new("TextLabel", { Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -16, 0, 18), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 15, TextColor3 = K.C.gold, TextXAlignment = Enum.TextXAlignment.Left }, questBox)
	questText = K.new("TextLabel", { Position = UDim2.fromOffset(10, 21), Size = UDim2.new(1, -16, 0, 32), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, questBox)
	questBox.Activated:Connect(function()
		fire("quests")
	end)
	K.tag("quest", questBox)

	-- atalhos laterais
	-- duas fileiras de 5, alinhadas à direita (cabe em celular deitado)
	local side = K.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 106), Size = UDim2.fromOffset(5 * 62 + 4 * 5, 2 * 56 + 5), BackgroundTransparency = 1 }, root)
	local sg = K.grid(side, 62, 56, 5)
	sg.HorizontalAlignment = Enum.HorizontalAlignment.Right
	local shopB = navButton(side, "💎", "Loja", function()
		fire("shop", "gems")
	end)
	K.tag("side:shop", shopB)
	local ob, _, otl = navButton(side, "🎁", "Oferta", function()
		fire("shop", "hq")
	end)
	offersBtn, offersTime = ob, otl
	offersBtn.BackgroundColor3 = Color3.fromHex("#7a3b2e")
	local vb, _, vtl = navButton(side, "👑", "VIP", function()
		fire("shop", "vip")
	end)
	vipBtn = vtl
	vb.BackgroundColor3 = Color3.fromHex("#5a4a1e")
	local cb = navButton(side, "🗡️", "Campanha", function()
		fire("campaign")
	end)
	K.tag("side:camp", cb)
	local _, _, _, ld = navButton(side, "📅", "Login", function()
		fire("login")
	end)
	loginDot = ld
	local mb, _, _, md = navButton(side, "🎯", "Missões", function()
		fire("missions")
	end)
	missionDot = md
	K.tag("side:missions", mb)
	local _, _, _, mld = navButton(side, "✉️", "Correio", function()
		fire("mail")
	end)
	mailDot = mld
	navButton(side, "🏆", "Ranking", function()
		fire("rank")
	end)
	local eb, eic, etl, ed = navButton(side, "📈", "Evento", function()
		fire("event")
	end)
	eb.BackgroundColor3 = Color3.fromHex("#2e4a6a")
	eventIcon, eventTime, eventDot = eic, etl, ed
	K.tag("side:event", eb)

	-- menu inferior
	local nav = K.new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.fromOffset(0, 56), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1 }, root)
	K.list(nav, 5, true)
	local vbtn, vic, vtxt = navButton(nav, "🗺️", "Mapa", function()
		fire("toggleView")
	end)
	vbtn.BackgroundColor3 = K.C.red
	navViewText, navViewIcon = vtxt, vic
	K.tag("nav:world", vbtn)
	navButton(nav, "⭐", "Líderes", function()
		fire("heroes")
	end)
	navButton(nav, "⚔️", "Exército", function()
		fire("army")
	end)
	navButton(nav, "🔬", "Pesquisa", function()
		fire("research")
	end)
	local ab = navButton(nav, "🚩", "Aliança", function()
		fire("alliance")
	end)
	K.tag("nav:alliance", ab)
	navButton(nav, "🎒", "Itens", function()
		fire("items")
	end)
	local _, _, _, rd = navButton(nav, "📜", "Relatórios", function()
		fire("reports")
	end)
	repDot = rd

	-- mapa: coordenadas e voltar para a base
	worldHud = K.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Visible = false }, root)
	K.list(worldHud, 6, true)
	coordsLabel = K.label(worldHud, "", 14, { Size = UDim2.fromOffset(150, 36), AutomaticSize = Enum.AutomaticSize.None, BackgroundTransparency = 0.2, BackgroundColor3 = K.C.olive, TextXAlignment = Enum.TextXAlignment.Center })
	K.corner(coordsLabel, 8)
	K.button(worldHud, "📍 Minha base", "gold", function()
		fire("focusHome")
	end)
	K.button(worldHud, "★ Território", "ghost", function()
		fire("profile")
	end)

	-- alerta de ataque
	alertFrame = K.new("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.fromOffset(330, 34), BackgroundColor3 = K.C.red, Visible = false, Text = "", AutoButtonColor = true }, root)
	K.corner(alertFrame, 10)
	alertText = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper }, alertFrame)
	alertFrame.Activated:Connect(function()
		fire("items")
	end)
	TweenService:Create(alertFrame, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundColor3 = Color3.fromHex("#7a1f1f") }):Play()

	-- avisos
	toastsFrame = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 84), Size = UDim2.fromOffset(380, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 50 }, root)
	K.list(toastsFrame, 4, false, Enum.HorizontalAlignment.Center)
end

function H.toast(msg: string, kind: string?)
	if not toastsFrame then
		return
	end
	local col = (kind == "good" and Color3.fromHex("#33452a")) or (kind == "bad" and Color3.fromHex("#5a2420")) or K.C.olive2
	local t = K.new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = col, Text = msg, TextWrapped = true,
		Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper, ZIndex = 51, LayoutOrder = math.floor(os.clock() * 100),
	}, toastsFrame)
	K.corner(t, 8)
	K.pad(t, 10, 6)
	local kids = toastsFrame:GetChildren()
	local labels = {}
	for _, k in kids do
		if k:IsA("TextLabel") then
			table.insert(labels, k)
		end
	end
	if #labels > 4 then
		table.sort(labels, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		labels[1]:Destroy()
	end
	task.delay(3.6, function()
		if t.Parent then
			TweenService:Create(t, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			task.wait(0.45)
			t:Destroy()
		end
	end)
end

-- ---------- filas (estrutura) + timers ----------
local qKey = ""
local timers = {} :: { { label: TextLabel, fill: Frame, kind: string, i: any } }
local function rebuildQueues(s)
	for _, c in queuesFrame:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	timers = {}
	for n, q in G.queues(s) do
		local b = K.new("TextButton", { Size = UDim2.new(1, 0, 0, q.q and 44 or 28), BackgroundColor3 = K.C.olive, BackgroundTransparency = 0.12, Text = "", AutoButtonColor = true, LayoutOrder = n }, queuesFrame)
		K.corner(b, 8)
		K.stroke(b, Color3.new(0, 0, 0), 1, 0.5)
		if q.q then
			local l = K.new("TextLabel", { Position = UDim2.fromOffset(8, 3), Size = UDim2.new(1, -16, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true }, b)
			local bg = K.new("Frame", { Position = UDim2.fromOffset(8, 26), Size = UDim2.new(1, -16, 0, 9), BackgroundColor3 = Color3.fromHex("#1b2015") }, b)
			K.corner(bg, 4)
			local fill = K.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = K.C.gold }, bg)
			K.corner(fill, 4)
			table.insert(timers, { label = l, fill = fill, kind = q.kind, i = q.i })
			b.Activated:Connect(function()
				fire("speed", q.kind, q.i)
			end)
		else
			K.new("TextLabel", { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, Text = q.title .. " livre · toque num prédio" }, b)
		end
	end
end
local lastS = nil
function H.tickTimers()
	local s = lastS
	if not s then
		return
	end
	local now = G.now()
	for _, t in timers do
		local q = G.getQueue(s, t.kind, t.i)
		if q then
			local left = q["end"] - now
			local free = t.kind == "build" and left <= G.perks(s).freeSec
			t.label.Text = q.label .. " · " .. (free and '<font color="#9fd18a">GRÁTIS</font>' or U.fmtTime(left))
			t.fill.Size = UDim2.fromScale(math.clamp(1 - left / math.max(1, q["end"] - q.start), 0, 1), 1)
		end
	end
	local offers = G.activeHqOffers(s)
	offersBtn.Visible = #offers > 0
	if #offers > 0 then
		offersTime.Text = U.fmtTime(G.hqOfferLeft(s, offers[1].lvl))
	end
	if eventTime then
		eventTime.Text = U.fmtTime(G.eventEnds() - now)
	end
	alertFrame.Visible = #s.incoming > 0
	if #s.incoming > 0 then
		local inc = s.incoming[1]
		alertText.Text = "⚠ " .. inc.name .. " ataca em " .. U.fmtTime(inc.arrive - now) .. " · toque para Cessar-Fogo"
	end
end

function H.update(s)
	lastS = s
	profileName.Text = s.name
	profilePower.Text = "Poder " .. U.fmt(G.power(s))
	local v = G.vipLevel(s)
	vipBadge.Text = "VIP " .. v
	vipBtn.Text = "VIP " .. v
	if avatarId ~= s.heroes[1].id then
		avatarId = s.heroes[1].id
		for _, c in avatarBox:GetChildren() do
			c:Destroy()
		end
		Portrait.make(avatarBox, avatarId)
	end
	for _, r in Data.RES do
		resLabels[r].Text = U.fmt(s.res[r])
	end
	resLabels.gems.Text = U.fmt(s.gems)
	-- filas: reconstrói só quando muda a estrutura
	local key = ""
	for _, q in G.queues(s) do
		key ..= q.kind .. tostring(q.i) .. (q.q and q.q.label or "-") .. "|"
	end
	if key ~= qKey then
		qKey = key
		rebuildQueues(s)
	end
	-- missão
	local q = Data.QUESTS[s.quest]
	if q then
		local done = q.check(s)
		questTitle.Text = done and "✔ Missão cumprida! Toque para resgatar" or ("Missão " .. s.quest)
		questText.Text = q.text
		if done and not questPulse then
			questPulse = K.pulse(questBox)
		elseif not done and questPulse then
			questPulse:Cancel()
			questPulse = nil
			questBox.BackgroundColor3 = K.C.olive2
		end
		questBox.Visible = true
	else
		questBox.Visible = false
	end
	loginDot.Visible = s.login.gift == true
	repDot.Visible = (s.unread or 0) > 0
	missionDot.Visible = G.dailyReady(s) + G.achReady(s) > 0
	mailDot.Visible = G.mailUnread(s) > 0
	if s.event then
		eventIcon.Text = G.event(s).icon
		eventDot.Visible = G.eventReady(s) > 0
	end
	H.tickTimers()
end

function H.setView(v: string)
	navViewText.Text = v == "world" and "Base" or "Mapa"
	navViewIcon.Text = v == "world" and "🏰" or "🗺️"
	worldHud.Visible = v == "world"
end
function H.setCoords(x: number, y: number)
	if coordsLabel then
		coordsLabel.Text = string.format("📍 X %d · Y %d", x, y)
	end
end

return H
