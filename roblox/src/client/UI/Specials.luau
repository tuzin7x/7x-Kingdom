-- 7x Kingdom — eventos especiais na interface: as pílulas no canto da tela quando um evento está no ar
-- (com contagem e bolinha), a agenda dos três eventos, a janela de prêmio e a ligação com o HUD, o mapa
-- e a base. Os painéis de cada evento ficam em SupplyRain, Fest e Airship.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local E = G.EvData

local M = {}

-- porcentagem curta: 70%, 2,5%
function M.pct(p: number): string
	local v = p * 100
	return (v >= 10 or v == math.floor(v)) and string.format("%d%%", math.floor(v + 0.5)) or string.format("%.1f%%", v)
end
-- texto de um prêmio da tabela (os recursos crescem com o QG)
function M.lootText(s, g): string
	if g.res then
		return U.fmt(g.perHq * math.max(1, G.castle(s))) .. " " .. g.ic .. " " .. g.label
	elseif g.item then
		return tostring(g.n or 1) .. "× " .. g.ic .. " " .. g.label
	end
	return g.ic .. " " .. g.label
end
-- lista de chances em grade (sorteio no servidor)
function M.oddsGrid(parent: Instance, s, list, title: string)
	local box = K.card(parent, Color3.fromHex("#2e3326"))
	K.stroke(box, K.C.gold, 1.2, 0.4)
	K.label(box, "<b>🎲 " .. title .. "</b>  ·  sorteio no servidor", 15)
	local odds = G.digOdds(list)
	local grid = K.frame(box, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 26), CellPadding = UDim2.fromOffset(8, 4), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, g in list do
		local chip = K.new("TextLabel", { LayoutOrder = i, BackgroundColor3 = Color3.fromHex("#20261a"), Font = K.BODY, TextSize = 13, TextColor3 = K.C.paper, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			Text = '<font color="#e9b949"><b>' .. M.pct(odds[i]) .. "</b></font>  " .. M.lootText(s, g) }, grid)
		K.corner(chip, 6)
		K.pad(chip, 8, 0)
		if g.col then
			K.stroke(chip, Color3.fromHex(g.col), 1.2, 0.3)
		end
	end
	return box
end
-- cabeçalho colorido de evento (faixa com degradê, ícone grande, nome e estado)
function M.banner(parent: Instance, ic: string, name: string, status: string, c1: string, c2: string)
	local head = K.frame(parent, { Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(head, 12)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, head)
	K.stroke(head, K.C.gold, 2, 0.1)
	-- reflexo diagonal na faixa e insígnia grande na cor do evento
	local sheen = K.new("Frame", { Name = "Reflexo", Size = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = false }, head)
	K.corner(sheen, 12)
	K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.82, 1) }, sheen)
	local icon = K.icon(head, ic, 64, c1, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, -1), ZIndex = 2 }, { z = 2 })
	K.pop(icon, 0.4, 0.4)
	K.new("TextLabel", { Position = UDim2.fromOffset(82, 8), Size = UDim2.new(1, -90, 0, 32), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 28, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = name,
		TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.4 }, head)
	K.new("TextLabel", { Position = UDim2.fromOffset(82, 40), Size = UDim2.new(1, -90, 0, 26), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left, RichText = true, Text = status,
		TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.6 }, head)
	return head
end

-- agenda dos eventos especiais (quando abre e quando fecha cada um)
function M.agenda(c, s)
	local box = K.card(c, Color3.fromHex("#26301f"))
	K.stroke(box, K.C.khaki, 1, 0.5)
	K.label(box, "<b>🗓️ Agenda dos eventos especiais</b>  ·  horários iguais para todos", 15, { TextColor3 = K.C.gold })
	local now = G.now()
	for _, a in E.agenda(now) do
		local when
		if a.on then
			when = '<font color="#7fd17a"><b>no ar agora</b></font> · termina em ' .. U.fmtTime(math.max(0, a.stop - now))
		else
			when = "começa em <b>" .. U.fmtTime(math.max(0, a.start - now)) .. "</b>"
		end
		local lock = G.castle(s) < a.hq and ('  <font color="#9a9a86">🔒 QG ' .. a.hq .. "</font>") or ""
		K.label(box, string.format("%s <b>%s</b> · %s · %s%s", a.ic, a.name, when, a.every, lock), 14)
	end
	return box
end

-- ---------- pílulas no canto da tela ----------
local pills: Frame? = nil
local deps: any = nil -- ligações com o resto do cliente (preenchidas por M.wire)
local pillBtns: { [string]: { b: TextButton, t: TextLabel, dot: Frame, ic: TextLabel } } = {}
local handlers: { [string]: () -> () } = {}
local COLORS = { srain = { "#2f6f9f", "#1d4566" }, fest = { "#9a3fa8", "#5a2266" }, zep = { "#a8452f", "#66261a" }, pigeon = { "#4f8fbf", "#2a4f6e" }, newyear = { "#5a3ab0", "#1e1250" } }
local PILLS = { "srain", "fest", "zep", "pigeon", "newyear" }

function M.initHud(root: Instance, hand: { [string]: () -> () })
	handlers = hand
	local f = K.new("Frame", { Name = "EventosEspeciais", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 240), Size = UDim2.fromOffset(#PILLS * 178, 32), BackgroundTransparency = 1 }, root)
	K.list(f, 6, true, Enum.HorizontalAlignment.Right)
	pills = f
	for i, id in PILLS do
		local col = COLORS[id]
		local b = K.new("TextButton", { Name = id, LayoutOrder = i, Size = UDim2.fromOffset(172, 30), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = true, Visible = false }, f)
		K.round(b)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(col[1]), Color3.fromHex(col[2])) }, b)
		K.stroke(b, K.C.gold, 1.6, 0.1)
		local t = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, RichText = true, Text = "",
			TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.5, TextScaled = true }, b)
		K.new("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 9 }, t)
		K.new("UIPadding", { PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, t)
		-- insígnia do evento saltando à esquerda da pílula
		local _, ic = K.icon(b, id == "pigeon" and "🕊️" or (id == "newyear" and "🎆" or ""), 34, col[1], { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -8, 0.5, 0), ZIndex = 2 }, { z = 2 })
		local dot = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 3), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = K.C.red, Visible = false, ZIndex = 3 }, b)
		K.round(dot)
		K.stroke(dot, K.C.paper, 1.5, 0)
		K.squish(b)
		K.tag("pill:" .. id, b)
		b.Activated:Connect(function()
			local h = handlers[id] or (deps and deps.Hud.handlers[id])
			if h then
				h()
			end
		end)
		pillBtns[id] = { b = b, t = t, dot = dot, ic = ic }
	end
end

function M.updateHud(s)
	if not pills then
		return
	end
	local now = G.now()
	local hq = G.castle(s)
	for _, a in E.agenda(now) do
		local p = pillBtns[a.id]
		if p then
			local show = a.on and hq >= a.hq
			p.b.Visible = show
			if show then
				local left = U.fmtTime(math.max(0, a.stop - now))
				local short = a.id == "srain" and "Chuva" or (a.id == "fest" and "Festival" or "Dirigível")
				p.ic.Text = a.ic
				p.t.Text = short .. ' · <font color="#ffe9a6">' .. left .. "</font>"
				local ready = (a.id == "srain" and G.rainReady(s) > 0) or (a.id == "fest" and G.festReady(s) > 0) or (a.id == "zep" and G.zepReady(s) > 0)
				p.dot.Visible = ready
			end
		end
	end
	-- Pombo-Correio (só enquanto a carta espera) e Réveillon (durante o evento)
	local pg = pillBtns.pigeon
	if pg then
		local on = G.pigeonReady(s)
		pg.b.Visible = on
		if on then
			local _, _, _, stop = G.pigeonWin(now)
			pg.t.Text = 'Pombo · <font color="#ffe9a6">' .. U.fmtTime(math.max(0, stop - now)) .. "</font>"
			pg.dot.Visible = true
		end
	end
	local ny = pillBtns.newyear
	if ny then
		local on = G.nyOn() and hq >= G.NewYear.HQ
		ny.b.Visible = on
		if on then
			ny.t.Text = "Réveillon " .. G.nyYear()
			ny.dot.Visible = G.nyLeft(s) > 0 or G.nyChests(s) > 0
		end
	end
end

-- ---------- janela do prêmio sorteado ----------
function M.reveal(root: Instance?, head: string, ic: string?, label: string?, col: string?)
	if not root or root:FindFirstChild("PremioEvento") then
		return
	end
	local TweenService = game:GetService("TweenService")
	local color = Color3.fromHex(col or "#e9b949")
	local ov = K.new("TextButton", { Name = "PremioEvento", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#07090c"), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 80 }, root)
	K.tween(ov, 0.3, { BackgroundTransparency = 0.25 })
	local rays = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(340, 340), BackgroundTransparency = 1, ZIndex = 81 }, ov)
	for i = 0, 11 do
		local r = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 26, 1, 0), Rotation = i * 15, BackgroundColor3 = color, BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 81 }, rays)
		K.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 1) }) }, r)
	end
	K.pop(rays, 0.2, 0.6)
	TweenService:Create(rays, TweenInfo.new(12, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	local big = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(140, 140), BackgroundTransparency = 1, Text = ic or "🎁", TextSize = 100, ZIndex = 84 }, ov)
	K.pop(big, 0.3, 0.5)
	local prize = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.67), Size = UDim2.fromOffset(500, 54), BackgroundColor3 = Color3.fromHex("#1d2117"), BackgroundTransparency = 0.1, Font = K.HEAD, TextSize = 28, TextColor3 = K.C.paper, Text = label or "", ZIndex = 84, TextScaled = true }, ov)
	K.new("UITextSizeConstraint", { MaxTextSize = 28, MinTextSize = 12 }, prize)
	K.corner(prize, 10)
	K.stroke(prize, color, 2.5, 0)
	K.pop(prize, 0.6, 0.4)
	local title = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 30, TextColor3 = color, Text = head, ZIndex = 84 }, ov)
	K.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.3 }, title)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = K.BODY, TextSize = 14, TextColor3 = K.C.khaki, Text = "Toque para guardar", ZIndex = 84 }, ov)
	-- confete caindo
	for i = 1, 18 do
		local cf = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.42, 0), Size = UDim2.fromOffset(8, 12), BackgroundColor3 = Color3.fromHex(({ "#ffd84a", "#d9343a", "#3d8ad9", "#5ad96a", "#c94cd9" })[i % 5 + 1]), BorderSizePixel = 0, ZIndex = 83 }, ov)
		local a = i / 18 * math.pi * 2
		K.tween(cf, 1 + (i % 3) * 0.25, { Position = UDim2.new(0.5, math.cos(a) * (170 + (i % 4) * 40), 0.42, math.sin(a) * 110 + 80), Rotation = (i % 2 == 0 and 1 or -1) * 300 }, Enum.EasingStyle.Quad)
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
	task.delay(5, close)
	return ov
end

-- ação com janela de recompensas (baús)
function M.claim(name: string, args: any?)
	local ok, res = Panels.act(name, args)
	if ok and type(res) == "table" and type(res.rew) == "table" and Panels.hooks.rewards then
		Panels.hooks.rewards(res.rew)
	end
	return ok, res
end

-- ---------- ligação com o resto do cliente (chamada pelo Main) ----------
-- deps: Hud, Panels, World, City, CityFest, Cam, Sfx, rain/fest/zep (painéis), setView(v), view(), state()
function M.wire(d: any)
	deps = d
	local Hud = d.Hud
	local function goWorld()
		if d.view() ~= "world" then
			d.setView("world")
		end
	end
	local hand = {
		srain = function()
			d.rain.open()
		end,
		fest = function()
			d.fest.open()
		end,
		zep = function()
			d.zep.open()
		end,
		-- vai ao mapa e centraliza no dirigível
		zepMap = function()
			local st = d.state()
			local ev = d.World.events
			local p = st and ev and ev.zepPos(st)
			if p then
				d.Panels.close()
				goWorld()
				d.Cam.focus(Vector3.new(p.X, 0, p.Z))
			else
				Hud.toast("O dirigível não está no céu agora.", "info")
			end
		end,
	}
	for k, fn in hand do
		Hud.handlers[k] = fn
	end
	M.initHud(Hud.root, hand)
end

-- a cada estado novo: pílulas, enfeites do festival e efeitos dos prêmios
function M.onState(s, events)
	if not deps then
		return
	end
	M.updateHud(s)
	if deps.CityFest then
		deps.CityFest.update(s, deps.City and deps.City.slotPos and deps.City.slotPos("hq") or nil)
	end
	for _, e in events or {} do
		local fx = e.fx
		if type(fx) ~= "table" then
			continue
		end
		if fx.t == "rain" then
			deps.Sfx.play("fanfare")
			local ev = deps.World.events
			if ev and deps.view() == "world" then
				ev.crateFx(fx.x, fx.y, fx.tier)
			end
			local t = E.RAIN_TIERS[fx.tier] or E.RAIN_TIERS[1]
			M.reveal(deps.Hud.root, "🪂  " .. string.upper(t.name), fx.ic, fx.label, t.col)
		elseif fx.t == "fest" then
			-- fecha o painel e mostra a salva de fogos sobre a base
			deps.Sfx.play("fanfare")
			if fx.i and fx.i > 0 then
				deps.Panels.close()
				if deps.view() ~= "city" then
					deps.setView("city")
				end
			end
			deps.CityFest.show(fx.col, fx.big == true)
			if fx.big then
				task.delay(1.6, function()
					local g = E.FEST_ROCKETS[fx.i]
					M.reveal(deps.Hud.root, "🎆  GRANDE FINAL!", g and g.ic or "🎆", g and g.label or "", "#ffd84a")
				end)
			end
		elseif fx.t == "zep" then
			deps.Sfx.play(fx.crit and "boom" or "cannon")
			local ev = deps.World.events
			if ev then
				ev.zepHit(fx.crit == true)
			end
		elseif fx.t == "zepBox" then
			deps.Sfx.play("fanfare")
			M.reveal(deps.Hud.root, "🏅  BAÚ DO COLOSSO", fx.ic, fx.label, "#ffd84a")
		end
	end
end

return M
