-- 7x Kingdom — Oficina de Blindados na interface: a linha de montagem (Peças prontas, coletar,
-- comprar), a vitrine 3D girando com o veículo escolhido, o bônus atual e o próximo, e os quatro
-- veículos para escolher. Quando o servidor confirma a melhoria, o blindado entra em cena (M.rollout).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AR = require(Shared:WaitForChild("Armory"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Vehicles = require(script.Parent.Parent:WaitForChild("Vehicles"))

local M = {}

local function pct(x: number): string
	local v = math.floor(x * 1000 + 0.5) / 10
	return (v == math.floor(v) and tostring(math.floor(v)) or tostring(v)) .. "%"
end
local function stars(lv: number): string
	local full = math.floor(lv / 2)
	return string.rep("★", full) .. (lv % 2 == 1 and "☆" or "") .. string.rep("·", AR.WS_MAX // 2 - full - lv % 2)
end
M.stars = stars

function M.panel(c, s, st)
	if G.castle(s) < AR.WS_HQ then
		K.label(c, "<b>🛠️ Oficina de Blindados</b>", 20, { Font = K.HEAD, TextColor3 = K.C.gold })
		K.label(c, "🔒 Abre no QG nível " .. AR.WS_HQ .. ".", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		K.label(c, "Monte e melhore blindados históricos: cada nível dá bônus permanente a todo o exército.", 13, { TextColor3 = K.C.dim })
		return
	end
	local w = G.wsState(s)
	if not st.pick or not AR.VEHICLE_BY_ID[st.pick] then
		st.pick = (w.show ~= "" and w.show) or AR.VEHICLES[1].id
	end
	local v = AR.VEHICLE_BY_ID[st.pick]
	local lv = G.wsLevel(s, v.id)

	-- linha de montagem
	local head = K.card(c, Color3.fromHex("#23261f"))
	K.stroke(head, Color3.fromHex("#9aa07a"), 1.5, 0.3)
	local hr = K.row(head, 10)
	local line = G.wsLine(s)
	K.label(hr, string.format("<b>🔩 Peças: %d</b>", G.wsParts(s)), 18, { TextColor3 = K.C.gold, Size = UDim2.fromOffset(140, 0) })
	local lane = K.frame(hr, { Size = UDim2.fromOffset(250, 40), BackgroundTransparency = 1 })
	K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format("🏭 Linha: %d/%d%s", line, AR.WS_CAP, line < AR.WS_CAP and (" · próxima em " .. U.fmtTime(G.wsNext(s))) or " · cheia!") }, lane)
	local bar = K.new("Frame", { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.fromHex("#14170f") }, lane)
	K.corner(bar, 6)
	-- cada Peça pronta é um encaixe na esteira
	for i = 1, AR.WS_CAP do
		local cell = K.new("Frame", { Position = UDim2.new((i - 1) / AR.WS_CAP, 1, 0, 2), Size = UDim2.new(1 / AR.WS_CAP, -2, 1, -4), BackgroundColor3 = i <= line and K.C.gold or Color3.fromHex("#30352a") }, bar)
		K.corner(cell, 3)
	end
	local col = K.tag("btn:ws-collect", K.button(hr, line > 0 and ("📥 " .. line) or "📥 Coletar", "gold", function()
		Panels.act("wsCollect", {})
	end))
	if line <= 0 then
		K.disable(col, "Linha vazia")
	end
	local left = AR.WS_BUY_DAY - (tonumber(w.bought) or 0)
	for _, n in { 1, 5 } do
		local b = K.tag("btn:ws-buy" .. n, K.button(hr, string.format("+%d🔩 %d💎", n, n * AR.WS_GEMS), "ghost", function()
			Panels.act("wsBuy", { n = n })
		end))
		if left < n then
			K.disable(b, "Limite de hoje")
		end
	end

	local body = K.row(c, 12)
	-- vitrine 3D
	local pv = K.frame(body, { Size = UDim2.fromOffset(360, 206), BackgroundTransparency = 1 })
	local len = Vehicles.len(v.id)
	local vp = Panels.viewport3D(pv, "ws:" .. v.id .. ":" .. tostring(lv >= AR.WS_MAX) .. ":" .. tostring(lv > 0), function(m)
		local mdl = Vehicles.build(m, v.id, 1, math.max(lv, 1))
		local g = Instance.new("Part")
		g.Anchored = true
		g.Size = Vector3.new(len * 2.2, 0.3, len * 2.2)
		g.CFrame = CFrame.new(0, -0.15, 0)
		g.Color = Color3.fromHex("#8a8f7a")
		g.Material = Enum.Material.Concrete
		g.Parent = m
		-- antes de montar, o veículo aparece como silhueta
		if lv <= 0 then
			for _, p in mdl:GetDescendants() do
				if p:IsA("BasePart") then
					p.Color = Color3.fromHex("#2a2e26")
					p.Material = Enum.Material.SmoothPlastic
				end
			end
		end
	end, Vector3.new(0, 1.4, 0), len * 1.35 + 3, false, { "#c9d3c0", "#55604a" })
	if vp then
		vp.Size = UDim2.fromScale(1, 1)
	end
	local tagL = K.new("TextLabel", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = K.C.ink, BackgroundTransparency = 0.25, Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper, ZIndex = 3,
		Text = lv > 0 and string.format("  %s  Nv %d/%d  ", stars(lv), lv, AR.WS_MAX) or "  Ainda não montado  " }, pv)
	K.corner(tagL, 8)
	if w.show == v.id and lv > 0 then
		local sh = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromHex("#6b4f12"), BackgroundTransparency = 0.1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.gold, ZIndex = 3, Text = "  🎖️ Desfilando na base  " }, pv)
		K.corner(sh, 8)
	end

	-- ficha do veículo
	local side = K.auto(body, 6, { Size = UDim2.new(1, -376, 0, 0) })
	K.label(side, string.format("<b>%s %s</b>  <font color=\"#bfb58f\" size=\"13\">%s</font>", v.ic, v.name, v.era), 20, { TextColor3 = K.C.paper })
	K.label(side, v.fact, 13, { TextColor3 = K.C.dim })
	local now = v.per * lv
	local nxt = v.per * math.min(lv + 1, AR.WS_MAX)
	local kn = AR.WS_KEY_NAME[v.key] or v.key
	if lv >= AR.WS_MAX then
		K.label(side, string.format("<b>+%s de %s</b>  ·  nível máximo! ✨", pct(now), kn), 16, { TextColor3 = Color3.fromHex("#b8f0a0") })
	else
		K.label(side, string.format("Bônus de %s: <b>+%s</b>  ➜  <b><font color=\"#ffd76a\">+%s</font></b>", kn, pct(now), pct(nxt)), 16, { TextColor3 = K.C.paper })
	end
	-- trilha de níveis
	local trail = K.frame(side, { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1 })
	for i = 1, AR.WS_MAX do
		local d = K.new("Frame", { Position = UDim2.new((i - 1) / AR.WS_MAX, 2, 0, 2), Size = UDim2.new(1 / AR.WS_MAX, -4, 0, 12), BackgroundColor3 = i <= lv and K.C.gold or Color3.fromHex("#33382c") }, trail)
		K.corner(d, 4)
	end
	local cost = G.wsCost(s, v.id)
	local row = K.row(side, 8, 44)
	if cost then
		local err = G.wsCan(s, v.id)
		local label = (lv == 0 and "🛠️ Montar" or "⬆️ Melhorar") .. string.format(" · %d 🔩 + %s 🪙", cost.parts, U.fmt(cost.gold))
		local up = K.tag("btn:ws-up", K.button(row, label, "gold", function()
			Panels.act("wsUp", { id = v.id })
		end))
		if err then
			K.disable(up, err)
		end
	end
	if lv > 0 then
		local on = w.show == v.id
		K.tag("btn:ws-show", K.button(row, on and "🚫 Tirar do desfile" or "🎖️ Desfilar na base", "ghost", function()
			Panels.act("wsShow", { id = on and "" or v.id })
		end))
	end

	-- os quatro veículos
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 84) })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.25, -8, 0, 84), CellPadding = UDim2.fromOffset(10, 0), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, x in AR.VEHICLES do
		local l = G.wsLevel(s, x.id)
		local open = G.castle(s) >= x.hq
		local picked = x.id == v.id
		local cell = K.new("TextButton", { BackgroundColor3 = picked and Color3.fromHex("#3a4030") or Color3.fromHex("#23271e"), Text = "", AutoButtonColor = true, LayoutOrder = i }, grid)
		K.corner(cell, 10)
		K.stroke(cell, picked and K.C.gold or K.C.khaki, picked and 2.5 or 1, picked and 0 or 0.5)
		K.tag("btn:ws-pick-" .. x.id, cell)
		K.new("TextLabel", { Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = x.ic, TextSize = 30, TextTransparency = open and 0 or 0.5 }, cell)
		K.new("TextLabel", { Position = UDim2.fromOffset(56, 8), Size = UDim2.new(1, -62, 0, 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = open and K.C.paper or K.C.dim, Text = x.name }, cell)
		K.new("TextLabel", { Position = UDim2.fromOffset(56, 30), Size = UDim2.new(1, -62, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.C.khaki,
			Text = open and string.format("+%s de %s", pct(x.per * l), AR.WS_KEY_NAME[x.key]) or ("🔒 QG " .. x.hq) }, cell)
		local tb = K.new("Frame", { Position = UDim2.new(0, 10, 1, -26), Size = UDim2.new(1, -20, 0, 10), BackgroundColor3 = Color3.fromHex("#14170f") }, cell)
		K.corner(tb, 5)
		local fill = K.new("Frame", { Size = UDim2.new(l / AR.WS_MAX, 0, 1, 0), BackgroundColor3 = l >= AR.WS_MAX and Color3.fromHex("#b8f0a0") or K.C.gold }, tb)
		K.corner(fill, 5)
		K.new("TextLabel", { Position = UDim2.new(0, 10, 1, -16), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextColor3 = K.C.dim, Text = "Nv " .. l .. "/" .. AR.WS_MAX }, cell)
		if open and G.wsCan(s, x.id) == nil then
			local dot = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = K.C.red, ZIndex = 3 }, cell)
			K.round(dot)
			K.stroke(dot, K.C.paper, 1.5, 0)
		end
		cell.MouseButton1Click:Connect(function()
			st.pick = x.id
			Panels.refresh()
		end)
	end
	K.label(c, string.format("A linha de montagem faz 1 Peça a cada %s e guarda até %d. Inimigos derrotados no mapa deixam Peças (%d%% de chance, %d a %d). Compra: até %d Peças por dia.",
		U.fmtTime(AR.WS_RATE), AR.WS_CAP, math.floor(AR.WS_KILL_CHANCE * 100 + 0.5), AR.WS_KILL[1], AR.WS_KILL[2], AR.WS_BUY_DAY), 12, { TextColor3 = K.C.dim })
end

function M.open(id: string?)
	Panels.open("ws", "Oficina de Blindados", M.panel)
	if id and Panels.cur and Panels.cur.st then
		Panels.cur.st.pick = id
		Panels.refresh()
	end
end

-- o blindado entra em cena girando, com faixa do nível
function M.rollout(root: Instance?, id: string?, lv: number?, parked: boolean?)
	local v = id and AR.VEHICLE_BY_ID[id]
	if not root or not v or root:FindFirstChild("Oficina") then
		return
	end
	local l = lv or 1
	local ov = K.new("TextButton", { Name = "Oficina", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#07090c"), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 80 }, root)
	K.tween(ov, 0.25, { BackgroundTransparency = 0.25 })
	local vpf = K.new("ViewportFrame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromOffset(520, 300), BackgroundColor3 = Color3.new(1, 1, 1), Ambient = Color3.fromHex("#a8a8a8"), LightColor = Color3.fromHex("#fff4dc"), LightDirection = Vector3.new(-1, -1.5, -1), ZIndex = 81 }, ov) :: ViewportFrame
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#3a4130"), Color3.fromHex("#14170f")) }, vpf)
	K.corner(vpf, 14)
	K.stroke(vpf, K.C.gold, 2.5, 0)
	local wm = K.new("WorldModel", {}, vpf)
	local mdl = Vehicles.build(wm, v.id, 1, l)
	local len = Vehicles.len(v.id)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 38
	cam.Parent = vpf
	vpf.CurrentCamera = cam
	local d = len * 1.3 + 3
	cam.CFrame = CFrame.lookAt(Vector3.new(d * 0.7, d * 0.42, d * 0.7), Vector3.new(0, 1.3, 0))
	-- entra rodando pela esquerda, freia no centro e depois gira devagar (parked = já parado)
	local t0 = os.clock() - (parked and 2 or 0)
	local function place()
		local t = os.clock() - t0
		local z = math.max(0, 1 - t / 1.1)
		mdl:PivotTo(CFrame.new(-z * z * len * 2.5, 0, 0) * CFrame.Angles(0, -math.pi / 2 + math.max(0, t - 1.1) * 0.6, 0))
	end
	place()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not mdl.Parent then
			conn:Disconnect()
			return
		end
		place()
	end)
	local title = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 30, TextColor3 = Color3.fromHex("#ffd76a"), Text = l == 1 and "BLINDADO MONTADO!" or (l >= AR.WS_MAX and "NÍVEL MÁXIMO!" or "BLINDADO MELHORADO!"), ZIndex = 84 }, ov)
	K.pop(title, 1.2, 0.35)
	local name = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromOffset(560, 56), BackgroundColor3 = Color3.fromHex("#1d2117"), BackgroundTransparency = 0.1, Font = K.HEAD, TextSize = 26, TextColor3 = K.C.paper, RichText = true,
		Text = string.format("%s  %s  <font color=\"#ffd76a\">%s</font>  +%s de %s", v.ic, v.name, stars(l), pct(v.per * l), AR.WS_KEY_NAME[v.key]), ZIndex = 84 }, ov)
	K.corner(name, 10)
	K.stroke(name, K.C.gold, 2.5, 0)
	K.pop(name, 1.1, 0.35)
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
	task.delay(4.5, close)
	return ov
end

return M
