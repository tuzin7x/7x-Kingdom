-- 7x Kingdom — Território da Aliança na interface: o cartão "🚩 Território" no painel de cada lugar
-- do mapa (fincar ou recolher a bandeira) e o quadro das bandeiras da aliança. Quem confere o cargo,
-- cobra o material e guarda o registro de todos os servidores é o servidor (server/Flags.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))

local M = {}
local BLUE = Color3.fromHex("#3f7fd8")

local function costText(): string
	local parts = {}
	for _, r in { "steel", "oil" } do
		local v = Data.FLAG_COST[r]
		if v then
			table.insert(parts, U.fmt(v) .. " " .. Data.RES_ICON[r])
		end
	end
	return table.concat(parts, " + ")
end
local function buffText(): string
	return string.format("+%d%% coleta e +%d%% defesa", math.floor(Data.FLAG_BUFF.gather * 100 + 0.5), math.floor(Data.FLAG_BUFF.def * 100 + 0.5))
end
local function mineCount(s): number
	local n = 0
	for _, f in G.flagList(s) do
		if f.tag == s.alliance then
			n += 1
		end
	end
	return n
end
-- o limite pelo número de membros é conferido no servidor (o cliente não sabe quantos são)
local function members(_s): number
	return 999
end

local function removeBtn(parent, f, props)
	return K.tag("btn:flag-remove", K.button(parent, "Recolher", "ghost", function()
		if Net.ally("flagRemove", { id = f.id }) then
			Panels.refresh()
		end
	end, props))
end

-- cartão no painel de um lugar do mapa
Panels.hooks.tileFlag = function(c, s, x: number, y: number)
	local f = G.flagAt(s, x, y)
	local box = K.card(c, Color3.fromHex("#1f2a33"))
	K.stroke(box, f and f.tag ~= s.alliance and Color3.fromHex("#c0392b") or BLUE, 1.5, 0.3)
	K.label(box, "<b>🚩 Território da Aliança</b>", 17)
	local now = G.now()
	if f then
		local mine = f.tag == s.alliance
		K.label(box, string.format("%s de <b>[%s]</b> · bandeira em X %d · Y %d por %s · vence em %s", mine and "Território da sua aliança" or "Território", tostring(f.tag), f.x, f.y, tostring(f.by or "?"), U.fmtTime(math.max(0, (f.exp or now) - now))), 14,
			{ TextColor3 = mine and Color3.fromHex("#8fc0ff") or Color3.fromHex("#ff9c8a") })
		if mine then
			K.label(box, "Bases da aliança aqui dentro ganham " .. buffText() .. ".", 13, { TextColor3 = K.C.khaki })
			if f.x == x and f.y == y then
				removeBtn(box, f)
			end
		else
			K.label(box, "Ninguém de outra aliança pode fincar bandeira encostada neste território.", 13, { TextColor3 = K.C.khaki })
		end
		return
	end
	K.label(box, "Oficiais e o líder fincam bandeiras pelo mapa: cada uma cobre um raio de " .. Data.FLAG_R .. " quadrados por " .. Data.FLAG_DAYS .. " dias. Bases da aliança dentro do território ganham " .. buffText() .. ".", 13, { TextColor3 = K.C.khaki })
	local err: string? = nil
	if not G.realAlly(s) then
		err = "Entre numa aliança de jogadores"
	elseif G.castle(s) < Data.FLAG_HQ then
		err = "🔒 Precisa do QG " .. Data.FLAG_HQ
	else
		err = G.flagCheck(G.flagList(s), s.alliance, x, y, members(s), s.world.seed, now)
	end
	K.label(box, string.format("Custo: %s  ·  bandeiras da aliança: %d (1 a cada 5 membros, até %d)", costText(), mineCount(s), Data.flagMax(999)), 14)
	if err then
		K.label(box, "⚠️ " .. err, 13, { TextColor3 = Color3.fromHex("#ff8a7a") })
	end
	local b = K.tag("btn:flag-place", K.button(box, "🚩  Fincar bandeira aqui", "blue", function()
		if Net.ally("flagPlace", { x = x, y = y }) then
			Panels.refresh()
		end
	end))
	if err then
		K.disable(b)
	else
		for r, v in Data.FLAG_COST do
			if (s.res[r] or 0) < v then
				K.disable(b, "Faltam recursos")
				break
			end
		end
	end
end

-- quadro das bandeiras
function M.panel(c, s)
	local head = K.card(c, Color3.fromHex("#1f2a33"))
	K.stroke(head, BLUE, 1.5, 0.3)
	local inside = G.inTerritory(s)
	K.label(head, inside and "<b>🛡️ Sua base está no território da aliança</b>" or "<b>🚩 Território da Aliança</b>", 19, { TextColor3 = inside and Color3.fromHex("#9be37a") or K.C.gold })
	K.label(head, "Bônus para quem tem a base dentro do território: <b>" .. buffText() .. "</b>. Cada bandeira cobre " .. Data.FLAG_R .. " quadrados em volta e dura " .. Data.FLAG_DAYS .. " dias; para renovar, finque de novo. Mais membros liberam mais bandeiras (até " .. Data.flagMax(999) .. ").", 14, { TextColor3 = K.C.khaki })
	K.label(head, "Como fincar: abra o mapa-múndi, toque num lugar livre e use o cartão 🚩. Só oficiais e o líder fincam; o material sai de quem finca (" .. costText() .. ").", 13, { TextColor3 = K.C.dim })
	local list = G.flagList(s)
	table.sort(list, function(a, b)
		return (a.exp or 0) > (b.exp or 0)
	end)
	local now = G.now()
	local any, others = false, 0
	for _, f in list do
		if f.tag == s.alliance and G.realAlly(s) then
			any = true
			local r = K.frame(c, { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Color3.fromHex("#1b2430") })
			K.corner(r, 8)
			K.stroke(r, BLUE, 1, 0.5)
			K.new("TextLabel", { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -260, 1, 0), BackgroundTransparency = 1, Font = K.BODY, TextSize = 14, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, RichText = true, TextTruncate = Enum.TextTruncate.AtEnd,
				Text = string.format("🚩 <b>X %d · Y %d</b> · por %s · vence em %s", f.x, f.y, tostring(f.by or "?"), U.fmtTime(math.max(0, (f.exp or now) - now))) }, r)
			K.tag("btn:flag-see", K.button(r, "🗺️ Ver", "blue", function()
				if Panels.hooks.focusTile then
					Panels.hooks.focusTile(f.x, f.y)
				end
			end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -124, 0.5, 0), Size = UDim2.fromOffset(110, 32), TextSize = 13 }))
			removeBtn(r, f, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(110, 32), TextSize = 13 })
		else
			others += 1
		end
	end
	if not any then
		K.label(c, G.realAlly(s) and "Sua aliança ainda não fincou bandeiras." or "Entre numa aliança de jogadores para ter território.", 14, { TextColor3 = K.C.khaki })
	end
	if others > 0 then
		K.label(c, "🏳️ Bandeiras de outras alianças no reino: " .. others .. ". Elas aparecem em vermelho no mapa.", 13, { TextColor3 = K.C.dim })
	end
end
function M.open()
	Panels.open("flags", "Território da Aliança", M.panel)
end

return M
