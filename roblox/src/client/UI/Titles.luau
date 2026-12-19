-- 7x Kingdom — Títulos do Reino: o Gabinete do Marechal. Mostra quem domina a Capital, os quatro
-- ministérios e quem ocupa cada um. O Marechal escolhe um comandante do ranking para cada cargo;
-- quem confere e grava a nomeação é o servidor (server/Titles.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))

local M = {}

local NAVY = Color3.fromHex("#1d2733")
local BRASS = Color3.fromHex("#c9a24a")

local function view(s)
	local v = s._titles
	if type(v) ~= "table" then
		return { list = {} }
	end
	v.list = v.list or {}
	return v
end

-- quem ocupa o cargo agora (nil se vago ou vencido)
local function holder(v, id: string)
	local h = v.list[id]
	if h and (h.uid or 0) ~= 0 and (h.exp or 0) > G.now() then
		return h
	end
	return nil
end

-- tempo até poder trocar este cargo de novo
local function cdLeft(v, id: string): number
	local h = v.list[id]
	return h and math.max(0, (h.at or 0) + Data.TITLE_CD - G.now()) or 0
end

local function appoint(st, title: string, uid: number)
	local ok = Net.ally("titleSet", { title = title, uid = uid })
	if ok then
		st.pick = nil
	end
	Panels.refresh()
end

local function marshalCard(c, s, v)
	local mar = v.marshal
	local card = K.frame(c, { Size = UDim2.new(1, 0, 0, 92), BackgroundColor3 = NAVY })
	K.corner(card, 10)
	K.stroke(card, BRASS, 2, 0.1)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#2c3a4c"), Color3.fromHex("#141b24")) }, card)
	local medal = K.new("TextLabel", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(68, 68), BackgroundColor3 = Color3.fromHex("#3a2f17"), Font = K.HEAD, TextSize = 38, Text = "👑" }, card)
	K.round(medal)
	K.stroke(medal, BRASS, 2.5, 0)
	K.new("TextLabel", { Position = UDim2.fromOffset(94, 10), Size = UDim2.new(1, -106, 0, 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = BRASS, TextXAlignment = Enum.TextXAlignment.Left, Text = "MARECHAL DO REINO" }, card)
	local name, sub
	if mar and mar.uid then
		name = (mar.name or "?") .. ((mar.tag and mar.tag ~= "") and ("  [" .. mar.tag .. "]") or "")
		sub = mar.uid == s.uid and "Você comanda a Capital Central: nomeie os ministros abaixo." or "Líder da aliança que domina a Capital Central."
	else
		name = "Capital sem dono"
		sub = "A aliança que tomar a Capital Central escolhe o Marechal: o líder dela nomeia os ministros."
	end
	K.new("TextLabel", { Position = UDim2.fromOffset(94, 30), Size = UDim2.new(1, -106, 0, 28), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 24, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = name }, card)
	K.new("TextLabel", { Position = UDim2.fromOffset(94, 58), Size = UDim2.new(1, -106, 0, 28), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextWrapped = true, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, Text = sub }, card)
end

local function titleCard(parent, s, v, t, isMarshal: boolean, st)
	local h = holder(v, t.id)
	local mine = h and h.uid == s.uid
	local card = K.frame(parent, { BackgroundColor3 = mine and Color3.fromHex("#3a3220") or Color3.fromHex("#232a20") })
	K.corner(card, 10)
	K.stroke(card, mine and K.C.gold or (h and BRASS or Color3.fromHex("#4a5240")), mine and 2 or 1.2, 0.15)
	local ic = K.new("TextLabel", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = Color3.fromHex("#151a12"), Font = K.HEAD, TextSize = 28, Text = t.ic }, card)
	K.round(ic)
	K.stroke(ic, h and BRASS or Color3.fromHex("#55604a"), 1.5, 0)
	K.new("TextLabel", { Position = UDim2.fromOffset(66, 8), Size = UDim2.new(1, -74, 0, 22), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = t.name }, card)
	K.new("TextLabel", { Position = UDim2.fromOffset(66, 30), Size = UDim2.new(1, -74, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Text = t.text }, card)
	local who = h and ((mine and "Você" or h.name) .. " · " .. U.fmtTime(h.exp - G.now())) or "Vago"
	K.new("TextLabel", { Position = UDim2.fromOffset(12, 66), Size = UDim2.new(1, -24, 0, 20), BackgroundTransparency = 1, Font = K.BODY, TextSize = 14, TextColor3 = h and K.C.paper or K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true,
		Text = h and ("🎖️ <b>" .. who .. "</b>") or "— cargo vago —" }, card)
	if isMarshal then
		local cd = cdLeft(v, t.id)
		local b = K.tag("btn:title-" .. t.id, K.button(card, st.pick == t.id and "Fechar lista" or (h and "Trocar" or "Nomear"), st.pick == t.id and "ghost" or "gold", function()
			st.pick = st.pick ~= t.id and t.id or nil
			Panels.refresh()
		end, { Position = UDim2.new(0, 12, 1, -38), Size = UDim2.new(1, -24, 0, 30), TextSize = 13 }))
		if cd > 0 then
			K.disable(b, "Troca em " .. U.fmtTime(cd))
		end
	end
	return card
end

-- lista de comandantes do reino (ranking) para nomear
local function picker(c, s, v, st)
	local t = Data.TITLE_BY_ID[st.pick]
	if not t then
		st.pick = nil
		return
	end
	local box = K.card(c, Color3.fromHex("#1b2230"))
	K.label(box, t.ic .. " <b>Nomear " .. t.name .. "</b> · " .. t.text .. " por " .. Data.TITLE_HOURS .. " h. Cada comandante pode ter um cargo só.", 14, { TextColor3 = K.C.paper })
	local busy = {}
	for id in v.list do
		local h = holder(v, id)
		if h and id ~= t.id then
			busy[h.uid] = id
		end
	end
	local cur = holder(v, t.id)
	if cur then
		K.tag("btn:title-clear", K.button(box, "Deixar o cargo vago", "ghost", function()
			appoint(st, t.id, 0)
		end, { Size = UDim2.new(1, 0, 0, 28), TextSize = 13 }))
	end
	local r = s.rank
	local n = 0
	for i, e in (r and r.list) or {} do
		if e.uid ~= s.uid and n < 30 then
			n += 1
			local row = K.frame(box, { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromHex("#252e3d") })
			K.corner(row, 8)
			K.new("TextLabel", { Position = UDim2.fromOffset(8, 0), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 15, TextColor3 = K.C.khaki, Text = "#" .. i }, row)
			K.new("TextLabel", { Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -190, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true,
				Text = e.name .. ((e.tag and e.tag ~= "") and (' <font color="#d8c99b">[' .. e.tag .. "]</font>") or "") .. '  <font color="#e9b949">⚔ ' .. U.fmt(e.power or 0) .. "</font>" }, row)
			local b = K.tag("btn:appoint-" .. e.uid, K.button(row, "Nomear", "blue", function()
				appoint(st, t.id, e.uid)
			end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(120, 30), TextSize = 13 }))
			if cur and cur.uid == e.uid then
				K.disable(b, "Já é o ministro")
			elseif busy[e.uid] then
				K.disable(b, "Já tem cargo")
			end
		end
	end
	if n == 0 then
		K.label(box, "Nenhum outro comandante no ranking ainda (ele atualiza a cada minuto).", 13, { TextColor3 = K.C.khaki })
	end
end

function M.panel(c, s, st)
	local v = view(s)
	local isMarshal = v.marshal ~= nil and v.marshal.uid == s.uid
	marshalCard(c, s, v)
	local my = G.myTitle(s)
	if my then
		local t = Data.TITLE_BY_ID[my]
		local h = v.list[my]
		K.label(c, "🎖️ Você é <b>" .. t.name .. "</b>: " .. t.text .. " por mais " .. U.fmtTime((h.exp or 0) - G.now()) .. ".", 15, { TextColor3 = K.C.gold })
	end
	local grid = K.frame(c, { Size = UDim2.new(1, 0, 0, isMarshal and 254 or 206), BackgroundTransparency = 1 })
	K.grid(grid, 0, isMarshal and 124 or 100, 8)
	local gl = grid:FindFirstChildOfClass("UIGridLayout")
	if gl then
		gl.CellSize = UDim2.new(0.5, -4, 0, isMarshal and 124 or 100)
	end
	for _, t in Data.TITLES do
		titleCard(grid, s, v, t, isMarshal, st)
	end
	if isMarshal and st.pick then
		picker(c, s, v, st)
	end
	K.label(c, "Os bônus valem para o ministro em todos os servidores do reino por " .. Data.TITLE_HOURS .. " h. Trocar um cargo exige esperar " .. math.floor(Data.TITLE_CD / 60) .. " min.", 13, { TextColor3 = K.C.khaki })
end

function M.open()
	Panels.open("titles", "Gabinete do Marechal", M.panel)
end

-- botão na janela da Capital no mapa
Panels.hooks.titlesButton = function(c)
	K.tag("btn:titles", K.button(c, "👑 Gabinete do Marechal", "gold", M.open))
end

return M
