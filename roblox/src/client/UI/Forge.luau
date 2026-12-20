-- 7x Kingdom — Forja de Campanha na interface: a grade dos 4 conjuntos × 4 encaixes com quantas peças
-- você tem (e quantas sobram), a peça escolhida com os bônus do conjunto, e os botões de desmontar e
-- forjar. A bigorna com marteladas e faíscas aparece quando o servidor confirma a peça forjada.
-- Embaixo, o Arsenal (M.Arsenal): equipamento do perfil para todo o exército (QG 5).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))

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

-- ======================================================================
-- Arsenal (estilo Lords Mobile): boneco com os 8 espaços ao redor do comandante, "Resultados" com a soma
-- dos bônus, inventário em grade com a moldura da raridade, e as abas Forja (receitas, fila e acelerar),
-- Materiais (fusão 4→1 e onde conseguir, com as chances), Joias (insígnias: fusão 3→1, encaixar e tirar)
-- e Sets (4 conjuntos rápidos). O cliente só pede: tudo é conferido no servidor (shared/Equipment.luau).
-- Fica neste arquivo (Forge.Arsenal) para entrar no pacote do teste de fumaça e da versão web.
-- ======================================================================
do
	local A = {}
	local E: any = G.EquipData

	local DARK = Color3.fromHex("#0a1520")
	local KIND_NAME: { [string]: string } = { weapon = "Arma", head = "Capacete", body = "Colete/Uniforme", feet = "Bota", offhand = "Mão Secundária", acc = "Acessório" }
	local KIND_ORDER = { "weapon", "head", "body", "feet", "offhand", "acc" }
	local KIND_ART: { [string]: string } = { weapon = "arsenal_slot_weapon", head = "arsenal_slot_head", body = "arsenal_slot_body", feet = "arsenal_slot_feet", offhand = "arsenal_slot_offhand", acc = "arsenal_slot_accessory" }
	local KIND_IC: { [string]: string } = { weapon = "🔫", head = "🪖", body = "🦺", feet = "🥾", offhand = "📻", acc = "🎖️" }
	local LEFT = { "weapon", "head", "body", "feet" }
	local RIGHT = { "offhand", "acc1", "acc2", "acc3" }

	-- ---------- utilidades ----------
	local function rarColor(r: number): Color3
		local x = E.RARITY[r]
		return Color3.fromHex(x and x.color or "#9e9e9e")
	end
	local function itemArt(tpl): string
		if tpl.kind == "acc" then
			if tpl.ic == "🧭" then
				return "arsenal_slot_accessory2"
			elseif tpl.ic == "⏱️" or tpl.ic == "⌚" then
				return "arsenal_slot_accessory3"
			end
		end
		return KIND_ART[tpl.kind] or "arsenal_slot_weapon"
	end
	local function matArt(id: string): string
		local m = E.MAT_BY_ID[id]
		return m and m.icon or ("arsenal_mat_" .. id)
	end
	local function slotOf(e, u: number): string?
		for _, sl in E.SLOTS do
			if e.on[sl.id] == u then
				return sl.id
			end
		end
		return nil
	end

	-- casa quadrada: fundo na cor da raridade escurecida, ícone pintado (~75%) e a moldura da raridade por cima
	local function tile(parent: Instance, size: number, rar: number?, art: string?, emoji: string, props: { [string]: any }?): TextButton
		local col = if rar then rarColor(rar) else Color3.fromHex("#3a5068")
		local b = K.new("TextButton", { Size = UDim2.fromOffset(size, size), BackgroundColor3 = col:Lerp(DARK, 0.66), Text = "", AutoButtonColor = true, BorderSizePixel = 0 }, parent)
		K.corner(b, math.max(4, math.floor(size * 0.14)))
		local glow = K.new("Frame", { Name = "Brilho", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78), BackgroundColor3 = col, BackgroundTransparency = 0.78, BorderSizePixel = 0, Active = false, ZIndex = 1 }, b)
		K.round(glow)
		local im = art and K.Art.image(b, art, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.74, 0.74), ZIndex = 2 })
		if not im then
			K.new("TextLabel", { Name = "Emoji", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = emoji, TextSize = math.floor(size * 0.5), ZIndex = 2 }, b)
		end
		local fr = rar and E.RARITY[rar] and K.Art.image(b, E.RARITY[rar].icon, { Name = "Moldura", ZIndex = 3 })
		if not fr then
			K.stroke(b, col, math.max(1.5, size / 28), 0)
		end
		if props then
			for k, v in props do
				(b :: any)[k] = v
			end
		end
		return b
	end
	-- selo pequeno no canto de uma casa (refino, quantidade, nível, equipada)
	local function badge(parent: Instance, text: string, corner: string, color: string?)
		local right = corner == "br" or corner == "tr"
		local bottom = corner == "br" or corner == "bl"
		local l = K.new("TextLabel", {
			AnchorPoint = Vector2.new(right and 1 or 0, bottom and 1 or 0), Position = UDim2.new(right and 1 or 0, right and -2 or 2, bottom and 1 or 0, bottom and -2 or 2),
			Size = UDim2.fromOffset(0, 15), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromHex(color or "#0a1220"), BackgroundTransparency = 0.15,
			Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, Text = text, ZIndex = 5, TextStrokeColor3 = Color3.fromHex("#000000"), TextStrokeTransparency = 0.5,
		}, parent)
		K.corner(l, 5)
		K.pad(l, 3, 0)
		return l
	end
	-- casa de uma peça (com refino, equipada e insígnias encaixadas)
	local function itemTile(parent: Instance, e, it, size: number, picked: boolean, props: { [string]: any }?): TextButton
		local tpl = E.ITEM_BY_ID[it.t]
		local b = tile(parent, size, tpl and tpl.rar or 1, tpl and itemArt(tpl), tpl and tpl.ic or "❔", props)
		if (tonumber(it.lv) or 0) > 0 then
			badge(b, "+" .. it.lv, "br", "#7a4a0a")
		end
		if slotOf(e, it.u) then
			badge(b, "✔", "tl", "#2f7a2a")
		end
		local nj = 0
		for _, k in (type(it.j) == "table" and it.j or {}) do
			if k ~= "" then
				nj += 1
			end
		end
		if nj > 0 then
			badge(b, string.rep("◆", nj), "bl", "#3a2a6a")
		end
		if picked then
			K.new("UIStroke", { Name = "Escolhida", Color = K.C.gold, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		end
		return b
	end

	local function statLines(v: { [string]: number }): { string }
		local out = {}
		for _, stt in E.STATS do
			local x = v[stt.id] or 0
			if x > 0 then
				table.insert(out, stt.ic .. " " .. stt.name .. " " .. G.equipPct(x))
			end
		end
		return out
	end
	local function matName(id: string, g: number): string
		local m = E.MAT_BY_ID[id]
		local r = E.RARITY[g]
		return (m and m.name or id) .. " (" .. (r and r.name or "?") .. ")"
	end
	local function giveText(gives): string
		local parts = {}
		for key, n in gives.mats or {} do
			local id, g = string.match(key, "^(%a+):(%d)$")
			if id then
				table.insert(parts, n .. "× " .. matName(id, tonumber(g) or 1))
			end
		end
		for key, n in gives.jewels or {} do
			local id, l = string.match(key, "^(%a+):(%d)$")
			local j = id and E.JEWEL_BY_ID[id]
			if j then
				table.insert(parts, n .. "× " .. j.name .. " Nv " .. l)
			end
		end
		table.sort(parts)
		return table.concat(parts, ", ")
	end
	local function jewelOf(key: string): (any, number)
		local id, l = string.match(key or "", "^(%a+):(%d)$")
		return id and E.JEWEL_BY_ID[id], tonumber(l) or 0
	end
	local function vlist(box: Instance, gap: number)
		local lay = K.list(box, gap)
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		return lay
	end

	-- ---------- trancado (abaixo do QG 5) ----------
	local function lockedView(c, s)
		local card = K.card(c, Color3.fromHex("#13283a"))
		K.stroke(card, K.C.gold, 1.5, 0.3)
		local top = K.frame(card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 96) })
		local ic = tile(top, 88, 5, E.ICON, "⚒️")
		ic.AutoButtonColor = false
		K.new("TextLabel", { Position = UDim2.fromOffset(104, 4), Size = UDim2.new(1, -104, 0, 34), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 26, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, Text = "🔒 " .. (G.featureErr(s, "arsenal") or "Arsenal") }, top)
		K.new("TextLabel", { Position = UDim2.fromOffset(104, 40), Size = UDim2.new(1, -104, 0, 52), BackgroundTransparency = 1, Font = K.BODY, TextSize = 15, TextWrapped = true, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
			Text = "Equipamento para todo o exército: 8 espaços (arma, capacete, colete, bota, mão secundária e 3 acessórios), 5 raridades, insígnias e conjuntos rápidos." }, top)
		local row = K.row(card, 8)
		for i, r in E.RARITY do
			local p = K.pill(row, r.name .. " · QG " .. r.hq, nil, nil)
			p.LayoutOrder = i
			K.stroke(p, rarColor(i), 1.5, 0)
		end
		K.label(card, "Suba o Quartel-General para liberar. Os bônus valem em batalha, marcha, coleta e caça.", 14, { TextColor3 = K.C.dim })
	end

	-- ---------- aba Equipamentos ----------
	local function sideBox(parent: Instance, edge: Color3): ScrollingFrame
		local box = K.new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#0c1c2a"), BackgroundTransparency = 0.12, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = K.C.gold }, parent)
		K.corner(box, 10)
		K.stroke(box, edge, 1.4, 0.3)
		K.pad(box, 8, 6)
		return box
	end
	local function resultsCol(parent: Instance, s)
		local box = sideBox(parent, K.C.gold)
		vlist(box, 4)
		K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextColor3 = K.C.khaki, Text = "Resultados", LayoutOrder = 0 }, box)
		for i, r in G.equipResults(s) do
			local row = K.new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromHex(i % 2 == 0 and "#12283a" or "#0f2232"), BorderSizePixel = 0, LayoutOrder = i }, box)
			K.corner(row, 6)
			K.new("TextLabel", { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -70, 1, 0), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextWrapped = true, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = r.ic .. " " .. r.name }, row)
			K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.new(0, 60, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = r.val > 0 and K.C.gold or K.C.dim, TextXAlignment = Enum.TextXAlignment.Right, Text = r.text }, row)
		end
		K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextWrapped = true, TextColor3 = K.C.dim, Text = "Vale para todo o exército: batalha, marcha, coleta e caça.", LayoutOrder = 20 }, box)
	end

	local function detailCol(parent: Instance, s, st, e, it)
		local tpl = E.ITEM_BY_ID[it.t]
		local box = sideBox(parent, rarColor(tpl.rar))
		vlist(box, 5)
		local n = 0
		local function nx(): number
			n += 1
			return n
		end
		-- cabeçalho: casa + nome + raridade
		local head = K.new("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1, LayoutOrder = nx() }, box)
		itemTile(head, e, it, 56, false).AutoButtonColor = false
		local nm = K.new("TextLabel", { Position = UDim2.fromOffset(62, 0), Size = UDim2.new(1, -96, 0, 34), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextScaled = true, TextWrapped = true, TextColor3 = rarColor(tpl.rar):Lerp(Color3.new(1, 1, 1), 0.35), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = tpl.name }, head)
		-- nomes longos ("Fuzil Semiautomático") encolhem em vez de cortar
		K.new("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 10 }, nm)
		K.new("TextLabel", { Position = UDim2.fromOffset(62, 36), Size = UDim2.new(1, -62, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextColor3 = K.C.dim, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = E.RARITY[tpl.rar].name .. " · +" .. (tonumber(it.lv) or 0) .. "/" .. E.REFINE_MAX }, head)
		local x = K.button(head, "✕", "ghost", function()
			st.sel = nil
			st.confirm = nil
			Panels.refresh()
		end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(24, 24), AutomaticSize = Enum.AutomaticSize.None, TextSize = 13 })
		K.tag("btn:eq-detailclose", x)
		local xp = x:FindFirstChildOfClass("UIPadding")
		if xp then
			xp:Destroy()
		end
		-- atributos
		for _, line in statLines(G.equipStats(it)) do
			K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextWrapped = true, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = line, LayoutOrder = nx() }, box)
		end
		-- insígnias encaixadas (toque leva à aba Joias)
		local sockets = K.new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = nx() }, box)
		K.list(sockets, 6, true)
		for k = 1, E.SOCKETS do
			local key = type(it.j) == "table" and it.j[k] or ""
			local j, l = jewelOf(key)
			local t = tile(sockets, 32, if j then math.min(l, 5) else nil, j and j.icon, j and j.ic or "◇")
			t.LayoutOrder = k
			if j then
				badge(t, tostring(l), "br")
			end
			K.tag("btn:eq-sock-" .. k, t)
			t.Activated:Connect(function()
				st.tab = "jewels"
				Panels.refresh()
			end)
		end
		-- equipar / tirar
		local on = slotOf(e, it.u)
		local eb = K.tag("btn:eq-equip", K.button(box, on and "Tirar" or "Equipar", on and "ghost" or "green", function()
			if on then
				Panels.act("eqUnequip", { slot = on })
			else
				local pick = st.slotPick
				local sl = pick and E.SLOT_BY_ID[pick]
				Panels.act("eqEquip", { u = it.u, slot = if sl and sl.kind == tpl.kind then pick else nil })
			end
		end, { Size = UDim2.new(1, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.None }))
		eb.LayoutOrder = nx()
		-- refino
		local rc = G.equipRefineCost(it)
		if rc then
			local have = G.equipMat(s, rc.id, rc.g)
			local okR = have >= rc.n and (s.res.gold or 0) >= rc.gold
			K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = okR and K.C.khaki or Color3.fromHex("#ff9a8a"), Text = "Refino +" .. ((tonumber(it.lv) or 0) + 1) .. ": " .. rc.n .. "× " .. matName(rc.id, rc.g) .. " (você tem " .. have .. ") + " .. U.fmt(rc.gold) .. " 🪙", LayoutOrder = nx() }, box)
			local rb = K.tag("btn:eq-refine", K.button(box, "✨ Refinar", "gold", function()
				Panels.act("eqRefine", { u = it.u })
			end, { Size = UDim2.new(1, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.None }))
			rb.LayoutOrder = nx()
			if not okR then
				K.disable(rb, have < rc.n and "Falta material" or "Falta Ouro")
			end
		else
			K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.gold, Text = "👑 Refino máximo", LayoutOrder = nx() }, box)
		end
		-- desmontar (pede confirmação)
		K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = K.C.dim,
			Text = "Desmontar devolve: " .. giveText(G.equipDismantleGives(it)), LayoutOrder = nx() }, box)
		local confirming = st.confirm == it.u
		local db = K.tag("btn:eq-dismantle", K.button(box, confirming and "Confirmar: desmontar" or "🔧 Desmontar", confirming and "red" or "ghost", function()
			if st.confirm == it.u then
				st.confirm = nil
				local ok = Panels.act("eqDismantle", { u = it.u })
				if ok then
					st.sel = nil
					Panels.refresh()
				end
			else
				st.confirm = it.u
				Panels.refresh()
			end
		end, { Size = UDim2.new(1, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.None }))
		db.LayoutOrder = nx()
		if on then
			K.disable(db, "Tire do corpo para desmontar")
		end
	end

	local function doll(parent: Instance, s, st, e)
		local SL, GAP = 58, 6
		local f = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true }, parent)
		K.corner(f, 12)
		K.stroke(f, K.C.gold, 1.4, 0.35)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#2a5d7a"), Color3.fromHex("#081622")) }, f)
		-- palco: luz atrás do comandante e pedestal dourado
		local light = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.48, 0), Size = UDim2.fromOffset(190, 190), BackgroundColor3 = Color3.fromHex("#ffd76a"), BackgroundTransparency = 0.7, BorderSizePixel = 0, Active = false }, f)
		K.round(light)
		K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }) }, light)
		local ped = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(150, 24), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = false }, f)
		K.round(ped)
		K.gold(ped, 90)
		K.stroke(ped, Color3.fromHex("#3a2406"), 1.5, 0)
		local hero = s.heroes and s.heroes[1]
		local holder = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -32), Size = UDim2.fromOffset(150, 150), BackgroundTransparency = 1 }, f)
		local okP = hero ~= nil and pcall(Portrait.make, holder, hero.id, hero.skin)
		if not okP then
			K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "💂", TextSize = 96 }, holder)
		end
		-- quantas peças estão no corpo
		local tot = 0
		for _, sl in E.SLOTS do
			if (e.on[sl.id] or 0) > 0 then
				tot += 1
			end
		end
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(150, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.khaki, Text = "Equipadas: " .. tot .. "/8", TextStrokeColor3 = Color3.fromHex("#000000"), TextStrokeTransparency = 0.5 }, f)
		local function slotCell(id: string, x: UDim, y: number, right: boolean)
			local sl = E.SLOT_BY_ID[id]
			local u = e.on[id] or 0
			local it = if u > 0 then G.equipItem(s, u) else nil
			local picked = st.slotPick == id
			local b: TextButton
			if it then
				b = itemTile(f, e, it, SL, picked or st.sel == u)
			else
				b = K.new("TextButton", { Size = UDim2.fromOffset(SL, SL), BackgroundColor3 = Color3.fromHex("#08131d"), BackgroundTransparency = 0.1, Text = "", AutoButtonColor = true, BorderSizePixel = 0 }, f)
				K.corner(b, 8)
				K.stroke(b, picked and K.C.gold or Color3.fromHex("#6a8aa8"), picked and 3 or 1.2, picked and 0 or 0.35)
				local im = K.Art.image(b, sl.icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -5), Size = UDim2.fromScale(0.6, 0.6), ImageTransparency = 0.55, ImageColor3 = Color3.fromHex("#9fb4c8") })
				if not im then
					K.new("TextLabel", { Size = UDim2.new(1, 0, 1, -12), BackgroundTransparency = 1, Text = sl.ic, TextSize = 24, TextTransparency = 0.45 }, b)
				end
				K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -1), Size = UDim2.new(1, -4, 0, 13), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 10, TextColor3 = K.C.dim, TextTruncate = Enum.TextTruncate.AtEnd, Text = sl.name, ZIndex = 4 }, b)
			end
			b.AnchorPoint = Vector2.new(right and 1 or 0, 0)
			b.Position = UDim2.new(x.Scale, x.Offset, 0, y)
			K.tag("btn:eqslot-" .. id, b)
			b.Activated:Connect(function()
				st.confirm = nil
				if it then
					st.sel = u
					st.slotPick = id
				elseif st.slotPick == id then
					st.slotPick = nil
				else
					st.slotPick = id
					st.sel = nil
				end
				Panels.refresh()
			end)
		end
		local y0 = 6
		for i, id in LEFT do
			slotCell(id, UDim.new(0, 6), y0 + (i - 1) * (SL + GAP), false)
		end
		for i, id in RIGHT do
			slotCell(id, UDim.new(1, -6), y0 + (i - 1) * (SL + GAP), true)
		end
	end

	local function inventory(parent: Instance, s, st, e)
		local f = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#0c1c2a"), BackgroundTransparency = 0.12, BorderSizePixel = 0 }, parent)
		K.corner(f, 10)
		K.stroke(f, K.C.gold, 1.4, 0.3)
		local pick = st.slotPick and E.SLOT_BY_ID[st.slotPick]
		local kind = pick and pick.kind
		local title = if kind then KIND_IC[kind] .. " " .. (KIND_NAME[kind] or "") else "Peças"
		K.new("TextLabel", { Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -86, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 17, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = title }, f)
		K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(70, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.dim, TextXAlignment = Enum.TextXAlignment.Right, Text = G.equipBagUsed(s) .. "/" .. E.BAG_MAX }, f)
		local list = {}
		for _, it in e.items do
			local tpl = E.ITEM_BY_ID[it.t]
			if tpl and (not kind or tpl.kind == kind) then
				table.insert(list, it)
			end
		end
		table.sort(list, function(a, b)
			local ta, tb = E.ITEM_BY_ID[a.t], E.ITEM_BY_ID[b.t]
			if ta.rar ~= tb.rar then
				return ta.rar > tb.rar
			end
			if (a.lv or 0) ~= (b.lv or 0) then
				return (a.lv or 0) > (b.lv or 0)
			end
			return a.u < b.u
		end)
		local sc = K.new("ScrollingFrame", { Position = UDim2.fromOffset(6, 28), Size = UDim2.new(1, -8, 1, -32), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = K.C.gold }, f)
		if #list == 0 then
			K.new("TextLabel", { Size = UDim2.new(1, -6, 0, 60), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextWrapped = true, TextColor3 = K.C.dim,
				Text = if kind then "Nenhuma peça deste tipo. Forje uma na aba Forja." else "Nenhuma peça ainda. Forje a primeira na aba Forja." }, sc)
			K.tag("btn:eq-toforge", K.button(sc, "⚒️ Ir para a Forja", "gold", function()
				st.tab = "forge"
				st.filter = kind
				Panels.refresh()
			end, { Position = UDim2.fromOffset(0, 64) }))
			return
		end
		local g = K.new("UIGridLayout", { CellSize = UDim2.fromOffset(52, 52), CellPadding = UDim2.fromOffset(5, 5), SortOrder = Enum.SortOrder.LayoutOrder }, sc)
		g.FillDirectionMaxCells = 4
		K.pad(sc, 2, 2)
		for i, it in list do
			local b = itemTile(sc, e, it, 52, st.sel == it.u)
			b.LayoutOrder = i
			K.tag("btn:eqitem-" .. i, b)
			b.Activated:Connect(function()
				st.confirm = nil
				st.sel = if st.sel == it.u then nil else it.u
				Panels.refresh()
			end)
		end
	end

	local function quickSets(c, s, st, e)
		local r = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38) })
		local lay = K.list(r, 6, true)
		lay.VerticalAlignment = Enum.VerticalAlignment.Center
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		K.new("TextLabel", { Size = UDim2.fromOffset(52, 34), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 16, TextColor3 = K.C.khaki, Text = "Sets:", LayoutOrder = 0 }, r)
		for i, p in e.pre do
			local n = 0
			for _ in p.set do
				n += 1
			end
			local b = K.button(r, p.name, "blue", function()
				Panels.act("eqPresetEquip", { i = i })
			end, { Size = UDim2.fromOffset(0, 34), TextSize = 13 })
			b.LayoutOrder = i
			K.tag("btn:eq-quickset-" .. i, b)
			if n == 0 then
				K.disable(b)
			end
		end
		local cb = K.button(r, "Limpar Tudo", "red", function()
			Panels.act("eqClear", {})
		end, { Size = UDim2.fromOffset(0, 34), TextSize = 13 })
		cb.LayoutOrder = 10
		K.tag("btn:eq-clear", cb)
	end

	local function equipTab(c, s, st, e)
		local main = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 266) })
		local INV_W, RES_W = 246, 214
		local inv = K.new("Frame", { Size = UDim2.new(0, INV_W, 1, 0), BackgroundTransparency = 1 }, main)
		inventory(inv, s, st, e)
		local mid = K.new("Frame", { Position = UDim2.fromOffset(INV_W + 8, 0), Size = UDim2.new(1, -(INV_W + RES_W + 16), 1, 0), BackgroundTransparency = 1 }, main)
		doll(mid, s, st, e)
		local right = K.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, RES_W, 1, 0), BackgroundTransparency = 1 }, main)
		local it = if st.sel then G.equipItem(s, st.sel) else nil
		if it then
			detailCol(right, s, st, e, it)
		else
			st.sel = nil
			resultsCol(right, s)
		end
		quickSets(c, s, st, e)
	end

	-- ---------- aba Forja ----------
	local function shortErr(err: string, tpl): string
		if string.find(err, "^Faltam") then
			return "Faltam materiais"
		elseif string.find(err, "^Peças") then
			return "🔒 QG " .. E.RARITY[tpl.rar].hq
		elseif err == "Falta Ouro" then
			return "Falta Ouro"
		end
		return "Indisponível"
	end
	local function forgeCard(grid: Instance, s, tpl, order: number, global: string?)
		local col = rarColor(tpl.rar)
		local card = K.new("Frame", { BackgroundColor3 = col:Lerp(Color3.fromHex("#0c1a26"), 0.82), BorderSizePixel = 0, LayoutOrder = order }, grid)
		K.corner(card, 10)
		K.stroke(card, col, 1.4, 0.25)
		local t = tile(card, 54, tpl.rar, itemArt(tpl), tpl.ic, { Position = UDim2.fromOffset(6, 6) })
		t.AutoButtonColor = false
		K.new("TextLabel", { Position = UDim2.fromOffset(66, 4), Size = UDim2.new(1, -70, 0, 32), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextWrapped = true, TextColor3 = col:Lerp(Color3.new(1, 1, 1), 0.4), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = tpl.name }, card)
		local stats = statLines(G.equipStats({ t = tpl.id, lv = 0, j = {} }))
		K.new("TextLabel", { Position = UDim2.fromOffset(66, 36), Size = UDim2.new(1, -70, 0, 26), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextWrapped = true, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = table.concat(stats, " · ") }, card)
		-- receita: materiais (tem/precisa) e Ouro
		local rc = G.equipRecipe(tpl.id)
		local mats = K.new("Frame", { Position = UDim2.fromOffset(6, 64), Size = UDim2.new(1, -12, 0, 24), BackgroundTransparency = 1 }, card)
		local lay = K.list(mats, 4, true)
		lay.VerticalAlignment = Enum.VerticalAlignment.Center
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		for mi, m in rc.mats do
			local have = G.equipMat(s, m.id, m.g)
			local mt = tile(mats, 24, m.g, matArt(m.id), E.MAT_BY_ID[m.id].ic)
			mt.LayoutOrder = mi * 2 - 1
			mt.AutoButtonColor = false
			K.new("TextLabel", { Size = UDim2.fromOffset(42, 24), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = have >= m.n and Color3.fromHex("#9fe08a") or Color3.fromHex("#ff8a7a"), Text = have .. "/" .. m.n, LayoutOrder = mi * 2, TextXAlignment = Enum.TextXAlignment.Left }, mats)
		end
		K.new("TextLabel", { Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = (s.res.gold or 0) >= rc.gold and K.C.khaki or Color3.fromHex("#ff8a7a"), Text = U.fmt(rc.gold) .. " 🪙", LayoutOrder = 9 }, mats)
		local err = G.equipCan(s, tpl.id)
		local b = K.button(card, "⚒️ Forjar · " .. U.fmtTime(G.equipForgeSec(s, tpl.id)), "gold", function()
			Panels.act("eqForge", { id = tpl.id })
		end, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(1, -12, 0, 32), AutomaticSize = Enum.AutomaticSize.None, TextSize = 14 })
		K.tag("btn:eqforge-" .. tpl.id, b)
		if err then
			K.disable(b, if global then "Indisponível" else shortErr(err, tpl))
		else
			K.glow(b)
		end
	end
	local function forgeTab(c, s, st, e)
		-- fila: o mesmo bloco das outras filas (acelerar, pedir ajuda)
		if e.q then
			Panels.queueBlock(c, s, "eqforge", 0, e.q)
		end
		-- avisos gerais (prédio, fila ocupada, Arsenal cheio)
		local blvl = G.equipBuildingLvl(s)
		local global: string? = nil
		if blvl < 1 then
			global = "Construa o prédio do Arsenal na base para forjar"
		elseif e.q then
			global = "O Arsenal já está forjando uma peça"
		elseif G.equipBagUsed(s) >= E.BAG_MAX then
			global = "Arsenal cheio (" .. E.BAG_MAX .. " peças): desmonte alguma"
		end
		local info = K.frame(c, { BackgroundColor3 = Color3.fromHex("#13283a"), BackgroundTransparency = 0.1, Size = UDim2.new(1, 0, 0, 46) })
		K.corner(info, 10)
		K.stroke(info, if global then Color3.fromHex("#ff9a6a") else K.C.gold, 1.2, 0.35)
		local ic = tile(info, 38, nil, E.ICON, "⚒️", { Position = UDim2.fromOffset(4, 4) })
		ic.AutoButtonColor = false
		K.new("TextLabel", { Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -236, 1, 0), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextWrapped = true, TextColor3 = if global then Color3.fromHex("#ffb38a") else K.C.paper, TextXAlignment = Enum.TextXAlignment.Left,
			Text = global or ("Prédio do Arsenal Nv " .. blvl .. ": forja " .. math.floor(E.LEVEL_SPEED * 100 * math.max(0, blvl - 1) + 0.5) .. "% mais rápida") }, info)
		local gb = K.button(info, if blvl < 1 then "Construir o prédio" else "Melhorar o prédio", "ghost", function()
			Panels.open("slot", "Arsenal", Panels.slotPanel, E.BUILDING)
		end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(176, 34), AutomaticSize = Enum.AutomaticSize.None, TextSize = 13 })
		K.tag("btn:eq-building", gb)
		-- filtro por tipo
		local cur = st.filter or "all"
		local chips = { { id = "all", label = "Todas", tag = "btn:eqf-all" } }
		for _, k in KIND_ORDER do
			table.insert(chips, { id = k, label = KIND_IC[k] .. " " .. KIND_NAME[k], tag = "btn:eqf-" .. k })
		end
		K.tabs(c, chips, cur, function(id)
			st.filter = if id == "all" then nil else id
			Panels.refresh()
		end)
		local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		K.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 0, 132), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		local n = 0
		for _, kind in KIND_ORDER do
			if cur == "all" or cur == kind then
				for _, tpl in E.ITEMS do
					if tpl.kind == kind then
						n += 1
						forgeCard(grid, s, tpl, n, global)
					end
				end
			end
		end
	end

	-- ---------- aba Materiais ----------
	local function oddsCard(c)
		K.section(c, "Onde conseguir", "🎯")
		local card = K.card(c, Color3.fromHex("#13283a"))
		K.label(card, "Inimigos do mapa e o Trem Blindado deixam materiais e insígnias. Chances em cada vitória:", 13, { TextColor3 = K.C.dim })
		local function line(title: string, o)
			local parts = {}
			for g, w in o.grades do
				if w > 0 then
					table.insert(parts, E.RARITY[g].name .. " " .. w .. "%")
				end
			end
			K.label(card, title .. ": " .. math.floor(o.chance * 100 + 0.5) .. "% de chance · " .. o.n[1] .. " a " .. o.n[2] .. " materiais · insígnia Nv 1: " .. math.floor(o.jewel * 100 + 0.5) .. "%", 13, { Font = K.BOLD })
			K.label(card, "Grau do material: " .. table.concat(parts, " · "), 12, { TextColor3 = K.C.khaki })
		end
		local lo = 1
		for _, b in E.DROP.mon.bands do
			local o = G.equipDropOdds("mon", b.max)
			if o then
				line(if b.max >= 99 then "Inimigos Nv " .. lo .. "+" else "Inimigos Nv " .. lo .. "–" .. b.max, o)
			end
			lo = b.max + 1
		end
		local ob = G.equipDropOdds("boss", 1)
		if ob then
			line("Trem Blindado", ob)
		end
	end
	local function gridCol(i: number, cols: number, lead: number): (UDim, UDim)
		-- coluna i de cols depois de uma coluna fixa de lead pixels
		return UDim.new((i - 1) / cols, lead - lead * (i - 1) / cols), UDim.new(1 / cols, -lead / cols - 4)
	end
	local function matsTab(c, s, st, e)
		K.label(c, "Funda " .. E.FUSE_N .. " materiais iguais em 1 do grau seguinte (Comum → Incomum → Raro → Épico).", 13, { TextColor3 = K.C.dim })
		local LEAD = 170
		local head = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20) })
		for g = 1, E.GRADES do
			local px, sx = gridCol(g, E.GRADES, LEAD)
			K.new("TextLabel", { Position = UDim2.new(px.Scale, px.Offset, 0, 0), Size = UDim2.new(sx.Scale, sx.Offset, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = rarColor(g):Lerp(Color3.new(1, 1, 1), 0.3), Text = E.RARITY[g].name }, head)
		end
		for _, m in E.MATS do
			local row = K.frame(c, { BackgroundColor3 = Color3.fromHex("#10263a"), BackgroundTransparency = 0.2, Size = UDim2.new(1, 0, 0, 56) })
			K.corner(row, 8)
			local t = tile(row, 46, nil, m.icon, m.ic, { Position = UDim2.fromOffset(5, 5) })
			t.AutoButtonColor = false
			K.new("TextLabel", { Position = UDim2.fromOffset(56, 0), Size = UDim2.fromOffset(110, 56), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextWrapped = true, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = m.name }, row)
			for g = 1, E.GRADES do
				local have = G.equipMat(s, m.id, g)
				local px, sx = gridCol(g, E.GRADES, LEAD)
				local cell = K.new("Frame", { Position = UDim2.new(px.Scale, px.Offset, 0, 5), Size = UDim2.new(sx.Scale, sx.Offset, 0, 46), BackgroundTransparency = 1 }, row)
				local mt = tile(cell, 46, g, m.icon, m.ic)
				mt.AutoButtonColor = false
				badge(mt, U.fmt(have), "br", if have > 0 then "#0a1220" else "#3a1a1a")
				if g < E.GRADES then
					local n = math.min(100, math.floor(have / E.FUSE_N))
					local gold = E.FUSE_GOLD[g]
					local b = K.button(cell, "⚗️ " .. E.FUSE_N .. "→1", "blue", function()
						Panels.act("eqFuse", { mat = m.id, g = g, n = 1 })
					end, { Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -50, 0, 22), AutomaticSize = Enum.AutomaticSize.None, TextSize = 12 })
					K.tag("btn:eqfuse-" .. m.id .. g, b)
					local all = K.button(cell, "Tudo ×" .. math.max(1, n), "ghost", function()
						Panels.act("eqFuse", { mat = m.id, g = g, n = math.max(1, n) })
					end, { Position = UDim2.fromOffset(50, 24), Size = UDim2.new(1, -50, 0, 22), AutomaticSize = Enum.AutomaticSize.None, TextSize = 11 })
					K.tag("btn:eqfuseall-" .. m.id .. g, all)
					if n < 1 then
						K.disable(b, have .. "/" .. E.FUSE_N)
						K.disable(all, U.fmt(gold) .. " 🪙")
					elseif (s.res.gold or 0) < gold then
						K.disable(b, "Falta Ouro")
						K.disable(all, U.fmt(gold) .. " 🪙")
					elseif n < 2 then
						K.disable(all, U.fmt(gold) .. " 🪙")
					end
				end
			end
		end
		oddsCard(c)
	end

	-- ---------- aba Joias (insígnias) ----------
	local function jewelsTab(c, s, st, e)
		local it = if st.sel then G.equipItem(s, st.sel) else nil
		-- peça escolhida e os 3 encaixes
		local top = K.card(c, Color3.fromHex("#13283a"))
		if it then
			local tpl = E.ITEM_BY_ID[it.t]
			local r = K.frame(top, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60) })
			local t = itemTile(r, e, it, 58, true)
			t.AutoButtonColor = false
			K.new("TextLabel", { Position = UDim2.fromOffset(66, 0), Size = UDim2.fromOffset(190, 58), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextWrapped = true, TextColor3 = rarColor(tpl.rar):Lerp(Color3.new(1, 1, 1), 0.35), TextXAlignment = Enum.TextXAlignment.Left, Text = tpl.name }, r)
			for k = 1, E.SOCKETS do
				local key = type(it.j) == "table" and it.j[k] or ""
				local j, l = jewelOf(key)
				local x = 264 + (k - 1) * 160
				local sk = tile(r, 46, if j then math.min(l, 5) else nil, j and j.icon, j and j.ic or "◇", { Position = UDim2.fromOffset(x, 6) })
				sk.AutoButtonColor = false
				if j then
					badge(sk, "Nv " .. l, "br")
					local cost = G.equipUnsocketCost(it, k) or 0
					local b = K.button(r, "Tirar · 💎 " .. cost, "gem", function()
						Panels.act("eqUnsocket", { u = it.u, k = k })
					end, { Position = UDim2.fromOffset(x + 50, 14), Size = UDim2.fromOffset(102, 30), AutomaticSize = Enum.AutomaticSize.None, TextSize = 12 })
					K.tag("btn:equnsock-" .. k, b)
					if (s.gems or 0) < cost then
						K.disable(b, "💎 " .. cost)
					end
				else
					K.new("TextLabel", { Position = UDim2.fromOffset(x + 50, 6), Size = UDim2.fromOffset(102, 46), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextWrapped = true, TextColor3 = K.C.dim, TextXAlignment = Enum.TextXAlignment.Left, Text = "Vazio: toque numa insígnia abaixo" }, r)
				end
			end
		else
			K.label(top, "Escolha uma peça para encaixar insígnias (cada peça tem " .. E.SOCKETS .. " encaixes):", 13, { TextColor3 = K.C.khaki })
		end
		-- trocar a peça escolhida
		if #e.items > 0 then
			local sc = K.frame(top, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48) })
			local inner = K.new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 3, ScrollBarImageColor3 = K.C.gold }, sc)
			local lay = K.list(inner, 4, true)
			lay.SortOrder = Enum.SortOrder.LayoutOrder
			for i, x in e.items do
				local b = itemTile(inner, e, x, 44, st.sel == x.u)
				b.LayoutOrder = i
				K.tag("btn:eqjpick-" .. i, b)
				b.Activated:Connect(function()
					st.sel = x.u
					Panels.refresh()
				end)
			end
		else
			K.label(top, "Você ainda não tem peças: forje uma na aba Forja.", 13, { TextColor3 = K.C.dim })
		end
		-- estoque de insígnias: 6 tipos × 5 níveis, com fusão 3→1
		K.label(c, "Funda " .. E.JEWEL_FUSE_N .. " insígnias iguais em 1 do nível seguinte. Tirar uma insígnia custa Diamantes e ela volta inteira.", 13, { TextColor3 = K.C.dim })
		local free = 0
		if it then
			for k = 1, E.SOCKETS do
				if (type(it.j) == "table" and it.j[k] or "") == "" then
					free = k
					break
				end
			end
		end
		local LEAD = 178
		for _, j in E.JEWELS do
			local row = K.frame(c, { BackgroundColor3 = Color3.fromHex("#10263a"), BackgroundTransparency = 0.2, Size = UDim2.new(1, 0, 0, 54) })
			K.corner(row, 8)
			local t = tile(row, 44, nil, j.icon, j.ic, { Position = UDim2.fromOffset(5, 5) })
			t.AutoButtonColor = false
			K.new("TextLabel", { Position = UDim2.fromOffset(54, 2), Size = UDim2.fromOffset(120, 30), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextWrapped = true, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = j.name }, row)
			K.new("TextLabel", { Position = UDim2.fromOffset(54, 32), Size = UDim2.fromOffset(120, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, Text = G.equipPct(j.per[1]) .. " → " .. G.equipPct(j.per[E.JEWEL_MAX]) }, row)
			for lv = 1, E.JEWEL_MAX do
				local have = G.equipJewel(s, j.id, lv)
				local px, sx = gridCol(lv, E.JEWEL_MAX, LEAD)
				local cell = K.new("Frame", { Position = UDim2.new(px.Scale, px.Offset, 0, 5), Size = UDim2.new(sx.Scale, sx.Offset, 0, 44), BackgroundTransparency = 1 }, row)
				local jt = tile(cell, 44, math.min(lv, 5), j.icon, j.ic)
				badge(jt, "Nv " .. lv, "tl")
				badge(jt, tostring(have), "br", if have > 0 then "#0a1220" else "#3a1a1a")
				K.tag("btn:eqjewel-" .. j.id .. lv, jt)
				jt.Activated:Connect(function()
					if it and free > 0 and have > 0 then
						Panels.act("eqSocket", { u = it.u, k = free, j = j.id, lv = lv })
					end
				end)
				if lv < E.JEWEL_MAX then
					local b = K.button(cell, "⚗️ " .. E.JEWEL_FUSE_N .. "→1", "blue", function()
						Panels.act("eqJewelFuse", { j = j.id, lv = lv, n = 1 })
					end, { Position = UDim2.fromOffset(48, 10), Size = UDim2.new(1, -48, 0, 24), AutomaticSize = Enum.AutomaticSize.None, TextSize = 11 })
					K.tag("btn:eqjfuse-" .. j.id .. lv, b)
					if have < E.JEWEL_FUSE_N then
						K.disable(b, have .. "/" .. E.JEWEL_FUSE_N)
					end
				end
			end
		end
	end

	-- ---------- aba Sets (4 conjuntos rápidos) ----------
	local function setsTab(c, s, st, e)
		local top = K.row(c, 8)
		K.label(top, "Salve o que está equipado num conjunto e troque tudo de uma vez (guerra, coleta, caça, construção).", 13, { TextColor3 = K.C.dim, Size = UDim2.new(1, -150, 0, 0) })
		K.tag("btn:eq-clear2", K.button(top, "Limpar Tudo", "red", function()
			Panels.act("eqClear", {})
		end, { Size = UDim2.fromOffset(140, 34), AutomaticSize = Enum.AutomaticSize.None }))
		local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 132), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
		for i, p in e.pre do
			local same, n = true, 0
			for _, sl in E.SLOTS do
				local u = p.set[sl.id]
				if u then
					n += 1
				end
				if (u or 0) ~= (e.on[sl.id] or 0) then
					same = false
				end
			end
			local inUse = same and n > 0
			local card = K.new("Frame", { BackgroundColor3 = Color3.fromHex(if inUse then "#1d3a2a" else "#12283a"), BorderSizePixel = 0, LayoutOrder = i }, grid)
			K.corner(card, 10)
			K.stroke(card, if inUse then K.C.gold else Color3.fromHex("#6a8aa8"), if inUse then 2 else 1.2, if inUse then 0 else 0.4)
			K.new("TextLabel", { Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -140, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = i .. ". " .. p.name }, card)
			K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.fromOffset(120, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = if inUse then K.C.gold else K.C.dim, TextXAlignment = Enum.TextXAlignment.Right, Text = if inUse then "✔ Em uso" else n .. "/8 peças" }, card)
			local strip = K.new("Frame", { Position = UDim2.fromOffset(8, 32), Size = UDim2.new(1, -16, 0, 42), BackgroundTransparency = 1 }, card)
			local lay = K.list(strip, 3, true)
			lay.SortOrder = Enum.SortOrder.LayoutOrder
			for si, sl in E.SLOTS do
				local u = p.set[sl.id]
				local it = if u then G.equipItem(s, u) else nil
				local t: TextButton
				if it then
					t = itemTile(strip, e, it, 42, false)
				else
					t = tile(strip, 42, nil, nil, sl.ic)
					local em = t:FindFirstChild("Emoji")
					if em and em:IsA("TextLabel") then
						em.TextTransparency = 0.6
					end
				end
				t.AutoButtonColor = false
				t.LayoutOrder = si
			end
			local bs = K.new("Frame", { Position = UDim2.new(0, 8, 1, -44), Size = UDim2.new(1, -16, 0, 38), BackgroundTransparency = 1 }, card)
			local sv = K.button(bs, "💾 Salvar Set", "ghost", function()
				Panels.act("eqPresetSave", { i = i })
			end, { Size = UDim2.new(0.5, -4, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextSize = 14 })
			K.tag("btn:eq-save-" .. i, sv)
			local eqb = K.button(bs, "Equipar Set", "green", function()
				Panels.act("eqPresetEquip", { i = i })
			end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0.5, -4, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextSize = 14 })
			K.tag("btn:eq-equipset-" .. i, eqb)
			if n == 0 then
				K.disable(eqb, "Vazio")
			elseif inUse then
				K.disable(eqb, "Em uso")
			end
		end
	end

	-- ---------- janela ----------
	local TABS = {
		{ id = "equip", label = "🪖 Equipamentos" },
		{ id = "forge", label = "⚒️ Forja" },
		{ id = "mats", label = "🔩 Materiais" },
		{ id = "jewels", label = "💠 Joias" },
		{ id = "sets", label = "🗂️ Sets" },
	}

	-- dá para forjar alguma peça agora? (bolinha na aba Forja e no atalho do HUD)
	function A.canForge(s): boolean
		if not E or not G.featureOn(s, "arsenal") or G.equipBuildingLvl(s) < 1 then
			return false
		end
		local e = s.eq
		if type(e) ~= "table" or e.q then
			return false
		end
		for _, tpl in E.ITEMS do
			if G.equipCan(s, tpl.id) == nil then
				return true
			end
		end
		return false
	end

	function A.panel(c, s, st, tab: string?)
		if not E then
			return
		end
		if not G.featureOn(s, "arsenal") then
			lockedView(c, s)
			return
		end
		local e = G.equipState(s)
		st.tab = st.tab or tab or "equip"
		local list = {}
		for _, t in TABS do
			table.insert(list, { id = t.id, label = t.label, tag = "btn:eqtab-" .. t.id, dot = t.id == "forge" and A.canForge(s) })
		end
		K.tabs(c, list, st.tab, function(id)
			st.tab = id
			st.confirm = nil
			Panels.refresh()
		end)
		if st.tab == "forge" then
			forgeTab(c, s, st, e)
		elseif st.tab == "mats" then
			matsTab(c, s, st, e)
		elseif st.tab == "jewels" then
			jewelsTab(c, s, st, e)
		elseif st.tab == "sets" then
			setsTab(c, s, st, e)
		else
			equipTab(c, s, st, e)
		end
	end

	function A.open(tab: string?)
		Panels.open("arsenal", "Arsenal", A.panel, tab)
	end

	-- peça pronta na forja: ícone, nome e cor da raridade para a faixa de prêmio
	function A.revealInfo(fx): (string?, string?, string?)
		local tpl = type(fx) == "table" and E and E.ITEM_BY_ID[fx.id]
		if not tpl then
			return nil, nil, nil
		end
		return tpl.ic, tpl.name .. " · " .. E.RARITY[tpl.rar].name, E.RARITY[tpl.rar].color
	end
	M.Arsenal = A
end

return M
