-- 7x Kingdom — painel do Rali Pequim–Paris: mapa da rota com as 10 etapas e o carro na etapa atual, os três
-- ritmos com tempo e risco, o diário de bordo da corrida, a garagem (motor, pneus, chassi), medalhas, troféus
-- e as chances dos imprevistos. A etapa é corrida no servidor (rallyStage); aqui só tem a animação do carro.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
M.rootFn = nil :: (() -> Instance?)?
M.soundHook = nil :: ((string) -> ())?

-- cores do chão de cada etapa (estrada da animação)
local GROUND = { "#7a8f5a", "#d8b46a", "#9fb06a", "#8fb8c8", "#6e5a3a", "#8a9a7a", "#7aa0b8", "#a8a090", "#8f9a80", "#b0a890" }
local PACE_COL = { { "#3f7a4a", "#1d3a22" }, { "#3d6ea8", "#163256" }, { "#c0542a", "#5a1e0a" } }

local function sound(n: string)
	if M.soundHook then
		M.soundHook(n)
	end
end
local function pctTxt(x: number): string
	return math.floor(x * 100 + 0.5) .. "%"
end

-- animação da etapa: o carro atravessa a estrada; com imprevisto ele para no meio
local function stageReveal(res)
	local root = M.rootFn and M.rootFn()
	local RA = G.Rally
	local stage = RA.STAGES[res.i]
	if not root or not stage then
		return
	end
	local pace = RA.PACES[res.pace] or RA.PACES[2]
	local inc = res.inc and res.inc > 0 and RA.INC[res.inc] or nil
	local ov = K.new("TextButton", { Name = "Rali", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#0b1018"), BackgroundTransparency = 0.12, Text = "", AutoButtonColor = false, ZIndex = 80 }, root)
	-- céu, chão e estrada
	local scene = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromScale(0.9, 0.42), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, ZIndex = 81 }, ov)
	K.corner(scene, 14)
	K.stroke(scene, K.C.gold, 2, 0)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#8fc4ec")), ColorSequenceKeypoint.new(0.55, Color3.fromHex("#d8ecf8")), ColorSequenceKeypoint.new(0.56, Color3.fromHex(GROUND[res.i] or "#8a9a70")), ColorSequenceKeypoint.new(1, Color3.fromHex(GROUND[res.i] or "#8a9a70")) }) }, scene)
	-- paisagem ao fundo (ícone da etapa repetido) e nuvens
	for k = 0, 4 do
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.1 + k * 0.2, 0.58), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, Text = stage.ic, TextSize = 44, TextTransparency = 0.15, ZIndex = 82 }, scene)
	end
	for k = 0, 2 do
		local cl = K.new("TextLabel", { Position = UDim2.fromScale(0.15 + k * 0.32, 0.06 + (k % 2) * 0.08), Size = UDim2.fromOffset(60, 30), BackgroundTransparency = 1, Text = "☁️", TextSize = 30, ZIndex = 82 }, scene)
		K.tween(cl, 6, { Position = UDim2.fromScale(0.05 + k * 0.32, 0.06 + (k % 2) * 0.08) }, Enum.EasingStyle.Linear)
	end
	local road = K.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.8), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Color3.fromHex("#6a5a44"), BorderSizePixel = 0, ZIndex = 83 }, scene)
	for k = 0, 9 do
		K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.05 + k * 0.1, 0.5), Size = UDim2.fromOffset(22, 3), BackgroundColor3 = Color3.fromHex("#e8dcc0"), BorderSizePixel = 0, ZIndex = 84 }, road)
	end
	-- o carro do emoji olha para a esquerda: ele entra pela direita e a chegada (bandeira) fica à esquerda
	K.new("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 0.8, -8), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Text = "🏁", TextSize = 34, ZIndex = 84 }, scene)
	local car = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(1, 30, 0.8, 6), Size = UDim2.fromOffset(64, 50), BackgroundTransparency = 1, Text = "🚗", TextSize = 46, ZIndex = 86 }, scene)
	local dust = K.new("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(1, 54, 0.8, 0), Size = UDim2.fromOffset(40, 30), BackgroundTransparency = 1, Text = "💨", TextSize = 24, ZIndex = 85 }, scene)
	local function follow(x: number, t: number)
		K.tween(car, t, { Position = UDim2.new(x, 0, 0.8, 6) }, Enum.EasingStyle.Sine)
		K.tween(dust, t, { Position = UDim2.new(x, 24, 0.8, 0) }, Enum.EasingStyle.Sine)
	end
	local speed = 1.6 / pace.speed
	if inc then
		follow(0.55, speed * 0.5)
		task.delay(speed * 0.5, function()
			if not car.Parent then
				return
			end
			dust.Visible = false
			local ic = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.55, 0, 0.8, -46), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, Text = inc.ic, TextSize = 44, ZIndex = 87 }, scene)
			K.pop(ic, 0.6, 0.3)
			sound("bad")
			task.delay(1, function()
				if car.Parent then
					ic.Visible = false
					dust.Visible = true
					follow(0.06, speed * 0.5)
				end
			end)
		end)
	else
		follow(0.06, speed)
	end
	-- cartão do resultado
	local card = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(500, 150), BackgroundColor3 = Color3.fromHex("#0f1a2e"), BackgroundTransparency = 0.04, ZIndex = 88 }, ov)
	K.corner(card, 12)
	local medal = res.medal and RA.MEDALS[res.medal] or nil
	K.stroke(card, medal and Color3.fromHex("#ffd75a") or K.C.gold, medal and 3 or 2, 0)
	local head = medal and string.format("%s Chegada em Paris! Medalha de %s", medal.ic, medal.name) or string.format("Etapa %d/%d · %s %s", res.i, #RA.STAGES, stage.ic, stage.name)
	K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 6), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 26, TextColor3 = medal and Color3.fromHex("#ffd75a") or K.C.paper, Text = head, ZIndex = 89 }, card)
	local line = inc and string.format('%s %s · ⏱ %s <font color="#ff8a7a">(%s %s)</font>', pace.ic, pace.name, RA.fmtH(res.hrs), inc.ic, inc.name)
		or string.format("%s %s · ⏱ %s · ✨ Sem imprevistos", pace.ic, pace.name, RA.fmtH(res.hrs))
	if medal then
		line = string.format("⏱ Tempo total: <b>%s</b>", RA.fmtH(res.total))
	end
	K.new("TextLabel", { Position = UDim2.new(0, 12, 0, 38), Size = UDim2.new(1, -24, 0, 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 16, RichText = true, TextColor3 = K.C.paper, Text = line, ZIndex = 89 }, card)
	K.new("TextLabel", { Position = UDim2.new(0, 12, 0, 62), Size = UDim2.new(1, -24, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.gold, Text = K.rewardText(res.rew or {}), ZIndex = 89 }, card)
	K.new("TextLabel", { Position = UDim2.new(0, 12, 0, 86), Size = UDim2.new(1, -24, 0, 56), BackgroundTransparency = 1, Font = Enum.Font.Merriweather, TextSize = 13, TextWrapped = true, TextColor3 = K.C.khaki, Text = stage.fact, ZIndex = 89 }, card)
	card.Visible = false
	task.delay(inc and (speed + 1.1) or speed, function()
		if card.Parent then
			card.Visible = true
			K.pop(card, 0.7, 0.3)
			sound(medal and "fanfare" or (inc and "tab" or "good"))
		end
	end)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextColor3 = K.C.paper, Text = "Toque para continuar", ZIndex = 89 }, ov)
	local closing = false
	local function close()
		if closing then
			return
		end
		closing = true
		K.tween(ov, 0.2, { BackgroundTransparency = 1 })
		task.delay(0.2, function()
			ov:Destroy()
		end)
	end
	ov.MouseButton1Click:Connect(close)
	task.delay(9, close)
end
M.stageReveal = stageReveal

local function race(pace: number, paid: boolean)
	sound("tab")
	local ok, res = Panels.act("rallyStage", { pace = pace, paid = paid })
	if ok and type(res) == "table" and res.i then
		stageReveal(res)
	end
end

-- mapa da rota: linha com as 10 paradas, feitas, atual e futuras, e o carro em cima da atual
local function routeMap(c, d)
	local RA = G.Rally
	local box = K.frame(c, { Size = UDim2.new(1, 0, 0, 104), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(box, 12)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#5a4a2a")), ColorSequenceKeypoint.new(0.3, Color3.fromHex("#8a6a3a")), ColorSequenceKeypoint.new(0.6, Color3.fromHex("#3f5a3a")), ColorSequenceKeypoint.new(1, Color3.fromHex("#2f4a5a")) }) }, box)
	K.stroke(box, K.C.gold, 1.5, 0.2)
	local n = #RA.STAGES
	local function x(i: number): number
		return 0.05 + (i - 1) / (n - 1) * 0.9
	end
	K.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.05, 0.46), Size = UDim2.new(0.9, 0, 0, 4), BackgroundColor3 = Color3.fromHex("#f3ecd6"), BackgroundTransparency = 0.5, BorderSizePixel = 0 }, box)
	if d.st > 0 then
		K.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.05, 0.46), Size = UDim2.new(x(d.st) - 0.05, 0, 0, 4), BackgroundColor3 = Color3.fromHex("#ffd75a"), BorderSizePixel = 0 }, box)
	end
	K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 2), Size = UDim2.fromOffset(120, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left, Text = "Pequim 1907" }, box)
	for i, stg in RA.STAGES do
		local done = i <= d.st
		local cur = i == d.st + 1
		local dot = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x(i), 0.46), Size = UDim2.fromOffset(cur and 38 or 30, cur and 38 or 30), BackgroundColor3 = Color3.fromHex(done and "#e9b949" or (cur and "#f3ecd6" or "#2a313c")) }, box)
		K.round(dot)
		K.stroke(dot, Color3.fromHex(cur and "#ffd75a" or "#0f1a2e"), cur and 3 or 1.5, 0)
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = stg.ic, TextSize = cur and 22 or 17, TextTransparency = (done or cur) and 0 or 0.45 }, dot)
		local log = d.log[i]
		if log and log.inc and log.inc > 0 then
			K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 10, 0, 2), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Text = RA.INC[log.inc].ic, TextSize = 13 }, dot)
		end
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x(i), 0, 0.46, 22), Size = UDim2.fromOffset(78, 26), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextWrapped = true, TextColor3 = (done or cur) and K.C.paper or Color3.fromHex("#b8c0c8"), Text = stg.name,
			TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.5 }, box)
	end
	-- carro em cima da parada atual (ou em Paris)
	local at = math.min(d.st + 1, n)
	local car = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(x(at), 0, 0.46, -18), Size = UDim2.fromOffset(40, 30), BackgroundTransparency = 1, Text = d.st >= n and "🏆" or "🚗", TextSize = 26 }, box)
	K.pop(car, 0.8, 0.4)
end

local function paceCard(parent: Instance, s, d, i: number, pv)
	local RA = G.Rally
	local p = RA.PACES[i]
	local card = K.frame(parent, { LayoutOrder = i, Size = UDim2.new(1 / 3, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(card, 12)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(PACE_COL[i][1]), Color3.fromHex(PACE_COL[i][2])) }, card)
	K.stroke(card, K.C.gold, 1.5, 0.15)
	K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 4), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = p.ic, TextSize = 32 }, card)
	K.new("TextLabel", { Position = UDim2.new(0, 54, 0, 6), Size = UDim2.new(1, -60, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 20, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = p.name,
		TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.4 }, card)
	K.new("TextLabel", { Position = UDim2.new(0, 54, 0, 28), Size = UDim2.new(1, -60, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, RichText = true, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format("⏱ %s · ⚠️ <b>%s</b>", RA.fmtH(pv.hrs), pctTxt(pv.risk)) }, card)
	local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
	K.list(inner, 4)
	local free = G.rallyFuel(s) > 0
	local label = free and "🏁 Correr" or string.format("⛽ %d 💎 · Correr", RA.FUEL_GEMS)
	local b = K.button(inner, label, free and "gold" or "gem", function()
		race(i, not free)
	end, { Size = UDim2.new(1, 0, 0, 38) })
	K.tag("btn:rally-" .. i, b)
	if not free then
		if d.paid >= RA.PAID_DAY then
			K.disable(b, "Volte amanhã")
		elseif s.gems < RA.FUEL_GEMS then
			K.disable(b, string.format("⛽ %d 💎", RA.FUEL_GEMS))
		end
	elseif i == 2 then
		K.glow(b)
	end
end

function M.panel(c, s)
	local RA = G.Rally
	local d = G.rallyState(s)
	local n = #RA.STAGES
	local status = string.format("⛽ <b>%d/%d</b> galões hoje", G.rallyFuel(s), RA.FREE_DAY) .. (d.st > 0 and string.format(" · ⏱ %s na estrada", RA.fmtH(d.t)) or "")
	SP.banner(c, "🏁", "Rali Pequim–Paris", status, "#b8442a", "#4a1a0a")
	if G.castle(s) < RA.HQ then
		K.label(c, "🔒 O Rali Pequim–Paris libera no QG " .. RA.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	K.label(c, "Em 1907, cinco carros saíram de Pequim para cruzar a Ásia e a Europa até Paris, quase sem estradas. Refaça a rota em 10 etapas: escolha o ritmo de cada uma. Rápido demais, o carro quebra.", 14, { TextColor3 = K.C.khaki })
	routeMap(c, d)
	if d.st >= n then
		-- chegada
		local mi = RA.medal(d.t)
		local m = RA.MEDALS[mi]
		local box = K.card(c, Color3.fromHex("#3a2a0a"))
		K.stroke(box, Color3.fromHex("#ffd75a"), 2, 0.1)
		K.label(box, string.format("<b>%s Chegada em Paris!</b>  Tempo total: <b>%s</b> · medalha de %s", m.ic, RA.fmtH(d.t), m.name), 18, { TextColor3 = Color3.fromHex("#ffe9a8") })
		local nb = K.button(box, "🚗 Nova corrida", "green", function()
			sound("tab")
			Panels.act("rallyNew", {})
		end, { Size = UDim2.new(0, 220, 0, 40) })
		K.tag("btn:rally-new", nb)
		K.glow(nb)
	else
		local stg = RA.STAGES[d.st + 1]
		local box = K.card(c, Color3.fromHex("#1c2a3a"))
		K.stroke(box, K.C.gold, 1.2, 0.3)
		local stars = string.rep("★", math.clamp(math.ceil(stg.d / 0.1), 0, 3)) .. string.rep("☆", 3 - math.clamp(math.ceil(stg.d / 0.1), 0, 3))
		K.label(box, string.format("<b>Etapa %d/%d · %s %s</b>  ·  terreno %s  ·  %s no ritmo normal", d.st + 1, n, stg.ic, stg.name, stars, RA.fmtH(stg.h)), 17, { TextColor3 = K.C.gold })
		K.label(box, stg.fact, 13, { TextColor3 = K.C.khaki, Font = Enum.Font.Merriweather })
		local row = K.frame(box, { Size = UDim2.new(1, 0, 0, 104), BackgroundTransparency = 1 })
		K.list(row, 10, true, Enum.HorizontalAlignment.Center)
		local pv = G.rallyPreview(s)
		for i = 1, #RA.PACES do
			paceCard(row, s, d, i, pv[i])
		end
		K.label(box, string.format("⚠️ = chance de imprevisto nesta etapa. Grátis: %d etapas por dia; galões extras: até %d por dia. Pago ou grátis, o sorteio é o mesmo.", RA.FREE_DAY, RA.PAID_DAY), 12, { TextColor3 = K.C.dim })
	end
	-- chances dos imprevistos (sempre à mostra)
	local ob = K.card(c, Color3.fromHex("#1c2a3a"))
	K.stroke(ob, K.C.gold, 1.2, 0.4)
	K.label(ob, "<b>🎲 Se houver imprevisto</b>  ·  sorteio no servidor", 15)
	local og = K.frame(ob, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 0, 28), CellPadding = UDim2.fromOffset(8, 4), SortOrder = Enum.SortOrder.LayoutOrder }, og)
	local odds = G.rallyIncOdds()
	for k, inc in RA.INC do
		local chip = K.new("TextLabel", { LayoutOrder = k, BackgroundColor3 = Color3.fromHex("#141e2a"), Font = K.BODY, TextSize = 13, TextColor3 = K.C.paper, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			Text = string.format('<font color="#e9b949"><b>%s</b></font>  %s %s · +%s', SP.pct(odds[k]), inc.ic, inc.name, pctTxt(inc.pen)) }, og)
		K.corner(chip, 6)
		K.pad(chip, 8, 0)
	end
	K.label(ob, "O imprevisto soma horas: +25% quer dizer um quarto a mais do tempo da etapa. O chassi corta essas horas.", 12, { TextColor3 = K.C.dim })
	-- garagem
	K.label(c, "<b>🔧 Garagem</b> · o nível máximo das peças sobe com o QG (QG 2 = nível 1)", 17, { TextColor3 = K.C.gold })
	local gar = K.frame(c, { Size = UDim2.new(1, 0, 0, 148), BackgroundTransparency = 1 })
	K.list(gar, 10, true, Enum.HorizontalAlignment.Center)
	local cap = RA.maxLvl(G.castle(s))
	for k, part in RA.PARTS do
		local lvl = d.car[part.id] or 0
		local card = K.frame(gar, { LayoutOrder = k, Size = UDim2.new(1 / 3, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(card, 12)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#4a4f58"), Color3.fromHex("#1e2228")) }, card)
		K.stroke(card, K.C.gold, 1.5, 0.2)
		K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 6), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Text = part.ic, TextSize = 28 }, card)
		K.new("TextLabel", { Position = UDim2.new(0, 52, 0, 6), Size = UDim2.new(1, -58, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left,
			Text = string.format("%s · Nv %d/%d", part.name, lvl, RA.MAX_LVL) }, card)
		K.new("TextLabel", { Position = UDim2.new(0, 52, 0, 28), Size = UDim2.new(1, -58, 0, 30), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextWrapped = true, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = part.text }, card)
		local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 62), Size = UDim2.new(1, -20, 1, -68), BackgroundTransparency = 1 })
		K.list(inner, 4)
		local pips = K.frame(inner, { Size = UDim2.new(1, 0, 0, 10), BackgroundTransparency = 1 })
		K.list(pips, 4, true)
		for q = 1, RA.MAX_LVL do
			local pip = K.new("Frame", { LayoutOrder = q, Size = UDim2.new(1 / RA.MAX_LVL, -4, 1, 0), BackgroundColor3 = Color3.fromHex(q <= lvl and "#e9b949" or "#2a313c") }, pips)
			K.corner(pip, 3)
		end
		if lvl >= RA.MAX_LVL then
			K.label(inner, "✔ Nível máximo", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		else
			local cost = RA.cost(lvl + 1)
			K.label(inner, K.rewardText(cost), 12, { TextColor3 = K.C.paper })
			local ub = K.button(inner, "Melhorar", "blue", function()
				sound("tab")
				Panels.act("rallyUp", { part = k })
			end, { Size = UDim2.new(1, 0, 0, 30), TextSize = 14 })
			K.tag("btn:rally-up-" .. k, ub)
			local short = false
			for r, v in cost do
				if (s.res[r] or 0) < v then
					short = true
				end
			end
			if lvl + 1 > cap then
				K.disable(ub, "🔒 QG " .. (lvl + 1) * 2)
			elseif short then
				K.disable(ub, "Faltam recursos")
			end
		end
	end
	-- medalhas e troféus
	local mt = {}
	for _, m in RA.MEDALS do
		table.insert(mt, m.max < math.huge and string.format("%s até %s", m.ic, RA.fmtH(m.max)) or string.format("%s qualquer tempo", m.ic))
	end
	K.label(c, string.format("<b>🏅 Medalhas pelo tempo total</b> · %s", table.concat(mt, " · ")), 15, { TextColor3 = K.C.gold })
	if d.runs > 0 then
		K.label(c, string.format("Corridas terminadas: %d · melhor tempo: %s", d.runs, RA.fmtH(d.best)), 14, { TextColor3 = K.C.paper })
	end
	local tro = K.frame(c, { Size = UDim2.new(1, 0, 0, 124), BackgroundTransparency = 1 })
	K.list(tro, 10, true, Enum.HorizontalAlignment.Center)
	for i, t in RA.TROPHIES do
		local got = d.got[tostring(i)] == true
		local ready = not got and (d.bestMedal or 0) >= t.rank
		local card = K.frame(tro, { LayoutOrder = i, Size = UDim2.new(1 / #RA.TROPHIES, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(card, 12)
		local c1, c2 = "#1f3550", "#0f1a2e"
		if ready then
			c1, c2 = "#e0a526", "#7a4a08"
		elseif got then
			c1, c2 = "#3f6a3a", "#1d3a1a"
		end
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2)) }, card)
		K.stroke(card, ready and Color3.fromHex("#ffe08a") or K.C.gold, ready and 3 or 1.5, 0.1)
		K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 6), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = t.ic, TextSize = 32 }, card)
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 8), Size = UDim2.new(1, -62, 0, 22), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = t.name }, card)
		K.new("TextLabel", { Position = UDim2.new(0, 56, 0, 30), Size = UDim2.new(1, -62, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left, Text = t.text }, card)
		local inner = K.frame(card, { Position = UDim2.new(0, 10, 0, 54), Size = UDim2.new(1, -20, 1, -60), BackgroundTransparency = 1 })
		K.list(inner, 4)
		K.label(inner, K.rewardText(t.rew), 13, { TextColor3 = ready and K.C.paper or K.C.gold })
		if got then
			K.label(inner, "✔ Pego", 14, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif ready then
			local tb = K.button(inner, "Pegar", "green", function()
				SP.claim("rallyTrophy", { i = i })
			end)
			K.tag("btn:rally-trophy-" .. i, tb)
			K.glow(tb)
		end
	end
end

function M.open()
	Panels.open("rally", "Rali Pequim–Paris", M.panel)
end

return M
