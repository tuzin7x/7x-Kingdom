-- 7x Kingdom — Forja de Campanha na interface: a grade dos 4 conjuntos × 4 encaixes com quantas peças
-- você tem (e quantas sobram), a peça escolhida com os bônus do conjunto, e os botões de desmontar e
-- forjar. A bigorna com marteladas e faíscas aparece quando o servidor confirma a peça forjada.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))

local M = {}
local SLOT_IC = { head = "⛑️", body = "🧥", feet = "🥾", badge = "🎖️" }

local function costText(): string
	local c = Data.FORGE_COST
	return string.format("%d 🔧 + %s 🔩 + %s 🪙", c.scrap, U.fmt(c.steel), U.fmt(c.gold))
end

function M.panel(c, s, st)
	st.pick = st.pick or "trench:head"
	local setId, slotId = string.match(st.pick, "^(%w+):(%w+)$")
	-- cabeçalho
	local head = K.card(c, Color3.fromHex("#2a2420"))
	K.stroke(head, Color3.fromHex("#c9782a"), 1.5, 0.3)
	K.label(head, string.format("<b>🔧 Sucata: %s</b>  ·  forjar uma peça: %s  ·  desmontar dá +%d 🔧", U.fmt(G.scrap(s)), costText(), Data.FORGE_SALVAGE), 15, { TextColor3 = Color3.fromHex("#ffcf8a") })
	K.label(head, string.format("Só dá para desmontar peças sobrando (que nenhum comandante está usando). Inimigos derrotados no mapa deixam Sucata (%d%% de chance, %d a %d).", math.floor(Data.FORGE_KILL_CHANCE * 100 + 0.5), Data.FORGE_KILL[1], Data.FORGE_KILL[2]), 13, { TextColor3 = K.C.dim })
	-- grade
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 4 * 40 + 30) })
	K.new("TextLabel", { Size = UDim2.fromOffset(120, 26), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.dim, Text = "Encaixe" }, grid)
	for ci, sid in Data.SET_ORDER do
		local set = Data.SETS[sid]
		K.new("TextLabel", { Position = UDim2.new((ci - 1) / 4, 120 - 120 * (ci - 1) / 4, 0, 0), Size = UDim2.new(0.25, -30, 0, 26), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = Color3.fromHex(set.color):Lerp(Color3.new(1, 1, 1), 0.45), Text = set.name }, grid)
	end
	for ri, sl in Data.GEAR_SLOTS do
		local y = 30 + (ri - 1) * 40
		K.new("TextLabel", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(120, 36), BackgroundTransparency = 1, Font = K.BODY, TextSize = 14, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = SLOT_IC[sl.id] .. " " .. sl.name }, grid)
		for ci, sid in Data.SET_ORDER do
			local set = Data.SETS[sid]
			local key = sid .. ":" .. sl.id
			local have = s.gear[key] or 0
			local free = math.max(0, G.gearFree(s, sid, sl.id))
			local picked = st.pick == key
			local cell = K.new("TextButton", { Position = UDim2.new((ci - 1) / 4, 120 - 120 * (ci - 1) / 4 + 4, 0, y), Size = UDim2.new(0.25, -38, 0, 36), BackgroundColor3 = Color3.fromHex(set.color):Lerp(Color3.fromHex("#14180f"), have > 0 and 0.35 or 0.75), AutoButtonColor = true, Font = K.BOLD, TextSize = 15, RichText = true,
				TextColor3 = have > 0 and K.C.paper or K.C.dim, Text = have > 0 and string.format('%d <font size="12" color="#cfc8a8">(%d sobrando)</font>', have, free) or "—" }, grid)
			K.corner(cell, 8)
			K.stroke(cell, picked and K.C.gold or Color3.fromHex(set.color), picked and 2.5 or 1, picked and 0 or 0.4)
			K.tag("btn:forge-" .. key, cell)
			cell.MouseButton1Click:Connect(function()
				st.pick = key
				Panels.refresh()
			end)
		end
	end
	-- peça escolhida
	if setId and slotId and Data.SETS[setId] then
		local set = Data.SETS[setId]
		local box = K.card(c, Color3.fromHex("#1d2117"))
		K.stroke(box, Color3.fromHex(set.color), 2, 0.2)
		K.label(box, "<b>" .. (SLOT_IC[slotId] or "") .. " " .. Data.gearName(setId, slotId) .. "</b>  ·  peça: " .. Panels.bonusText(set.piece), 16)
		K.label(box, "Conjunto " .. set.name .. ": 2 peças " .. set.text2 .. " · 4 peças " .. set.text4, 13, { TextColor3 = K.C.khaki })
		local row = K.row(box, 8, 44)
		local err = G.forgeCan(s)
		local mk = K.tag("btn:forge-make", K.button(row, "⚒️  Forjar · " .. costText(), "gold", function()
			Panels.act("forgeMake", { set = setId, slot = slotId })
		end))
		if err then
			K.disable(mk, err)
		end
		local free = G.gearFree(s, setId, slotId)
		local sv = K.tag("btn:forge-salvage", K.button(row, "🔧  Desmontar 1 · +" .. Data.FORGE_SALVAGE, "ghost", function()
			Panels.act("forgeSalvage", { set = setId, slot = slotId, n = 1 })
		end))
		if free <= 0 or G.castle(s) < Data.FORGE_HQ then
			K.disable(sv, free <= 0 and "Nada sobrando" or ("QG " .. Data.FORGE_HQ))
		end
	end
end

function M.open()
	Panels.open("forge", "Forja de Campanha", M.panel)
end

-- bigorna com marteladas e faíscas
function M.anvil(root: Instance?, setId: string?, slotId: string?)
	if not root or root:FindFirstChild("Forja") then
		return
	end
	local TweenService = game:GetService("TweenService")
	local set = setId and Data.SETS[setId]
	local col = set and Color3.fromHex(set.color):Lerp(Color3.new(1, 1, 1), 0.3) or K.C.gold
	local ov = K.new("TextButton", { Name = "Forja", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#07090c"), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 80 }, root)
	K.tween(ov, 0.25, { BackgroundTransparency = 0.25 })
	local glow = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 300), BackgroundColor3 = Color3.fromHex("#ff8a2a"), BackgroundTransparency = 0.6, ZIndex = 81 }, ov)
	K.round(glow)
	K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }) }, glow)
	local anvil = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromOffset(150, 120), BackgroundTransparency = 1, Text = "🪨", TextSize = 96, ZIndex = 82 }, ov)
	local piece = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromOffset(90, 90), BackgroundTransparency = 1, Text = slotId and SLOT_IC[slotId] or "⚙️", TextSize = 64, ZIndex = 84 }, ov)
	local hammer = K.new("TextLabel", { AnchorPoint = Vector2.new(0.2, 0.8), Position = UDim2.new(0.5, 70, 0.4, -30), Size = UDim2.fromOffset(90, 90), BackgroundTransparency = 1, Text = "🔨", TextSize = 70, Rotation = -40, ZIndex = 85 }, ov)
	TweenService:Create(hammer, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 5, true), { Rotation = 20 }):Play()
	TweenService:Create(anvil, TweenInfo.new(0.22, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out, 5, true), { Position = UDim2.new(0.5, 0, 0.56, 4) }):Play()
	-- faíscas
	for i = 1, 18 do
		local sp = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = i % 3 == 0 and Color3.fromHex("#fff3b0") or Color3.fromHex("#ffb030"), ZIndex = 83 }, ov)
		K.round(sp)
		local a = i / 18 * math.pi * 2
		local r = 90 + (i % 4) * 30
		task.delay((i % 6) * 0.12, function()
			K.tween(sp, 0.6, { Position = UDim2.new(0.5, math.cos(a) * r, 0.46, math.sin(a) * r * 0.7 - 30), BackgroundTransparency = 1, Size = UDim2.fromOffset(3, 3) }, Enum.EasingStyle.Quad)
		end)
	end
	K.pop(piece, 0.9, 0.4)
	local name = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.fromOffset(560, 52), BackgroundColor3 = Color3.fromHex("#1d2117"), BackgroundTransparency = 0.1, Font = K.HEAD, TextSize = 28, TextColor3 = K.C.paper, Text = "⚒️  " .. (setId and slotId and Data.gearName(setId, slotId) or "Peça forjada"), ZIndex = 84 }, ov)
	K.corner(name, 10)
	K.stroke(name, col, 2.5, 0)
	K.pop(name, 1.1, 0.35)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 30, TextColor3 = Color3.fromHex("#ffcf8a"), Text = "FORJA DE CAMPANHA", ZIndex = 84 }, ov)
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
