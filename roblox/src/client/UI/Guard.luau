-- 7x Kingdom — Comandante da Guarnição: cartão nas Fortificações, botão na tela do comandante e
-- a escolha de quem defende a base (o servidor guarda a escolha e usa nas defesas).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))

local M = {}

local function power(s, h): number
	return G.leadership(s, h)
end

-- lista para escolher o defensor (o mais forte primeiro); toque escolhe
function M.panel(c, s)
	local cur = G.guardHero(s)
	local head = K.card(c, Color3.fromHex("#2c3424"))
	local hr = K.row(head, 10)
	local pic = K.frame(hr, { Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1 })
	if cur then
		Portrait.make(pic, cur.id, Data.equippedSkins[cur.id])
	end
	local txt = cur and string.format("<b>%s</b> defende a base agora%s\nNv %d · liderança %s", Data.heroById(cur.id).name, s.guard and "" or " (automático)", cur.lvl, U.fmt(power(s, cur))) or "Nenhum comandante disponível"
	K.label(hr, txt, 15, { Size = UDim2.new(1, -80, 0, 64), AutomaticSize = Enum.AutomaticSize.None })
	K.label(c, string.format("O defensor comanda as tropas da base contra as nações rivais e contra ataques de outros jogadores, com os bônus e a habilidade dele. A cada ataque repelido ganha <b>%s de XP</b>. Se ele estiver fora numa marcha, defende o comandante livre mais forte.", U.fmt(Data.GUARD_XP * G.castle(s))), 13, { TextColor3 = K.C.khaki })
	if G.guardAway(s) then
		K.label(c, "⚠ " .. Data.heroById(s.guard).name .. " está fora numa marcha: o substituto está defendendo.", 13, { TextColor3 = K.C.gold })
	end
	local auto = K.button(c, s.guard and "Voltar ao automático" or "✓ Automático (o mais forte livre)", "ghost", function()
		Panels.act("setGuard", { hero = false })
	end)
	K.tag("btn:guardAuto", auto)
	if not s.guard then
		K.disable(auto)
	end
	local list = table.clone(s.heroes)
	table.sort(list, function(a, b)
		return power(s, a) > power(s, b)
	end)
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.grid(grid, 118, 150, 8)
	for i, h in list do
		local info = Data.heroById(h.id)
		local chosen = s.guard == h.id
		local busy = G.heroBusy(s, h.id)
		local b = K.new("TextButton", { LayoutOrder = i, BackgroundColor3 = chosen and Color3.fromHex("#4a5a2e") or K.C.olive2, Text = "", AutoButtonColor = true }, grid)
		K.corner(b, 10)
		K.stroke(b, chosen and K.C.gold or K.hex(Data.RARITY[info.rarity].color), chosen and 3 or 2, 0)
		local p = K.new("Frame", { Position = UDim2.fromOffset(19, 6), Size = UDim2.fromOffset(80, 80), BackgroundTransparency = 1 }, b)
		Portrait.make(p, h.id, Data.equippedSkins[h.id])
		if chosen then
			K.new("TextLabel", { Position = UDim2.fromOffset(84, 2), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, Text = "🛡️", TextSize = 22, ZIndex = 10 }, b)
		end
		K.new("TextLabel", { Position = UDim2.fromOffset(4, 88), Size = UDim2.new(1, -8, 0, 32), BackgroundTransparency = 1, Text = info.name, TextWrapped = true, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.paper }, b)
		K.new("TextLabel", { Position = UDim2.fromOffset(4, 120), Size = UDim2.new(1, -8, 0, 24), BackgroundTransparency = 1, RichText = true,
			Text = busy and "🚩 em marcha" or ("Nv " .. h.lvl .. (h.stars > 0 and (" · " .. string.rep("★", h.stars)) or "")),
			Font = K.BODY, TextSize = 12, TextColor3 = busy and K.C.dim or K.C.gold }, b)
		b.Activated:Connect(function()
			if not chosen then
				Panels.act("setGuard", { hero = h.id })
			end
		end)
		K.tag("btn:guard-" .. h.id, b)
	end
end

local function open()
	Panels.open("guard", "Comandante da Guarnição", M.panel)
end
M.open = open

-- cartão nas Fortificações: quem defende e botão para trocar
Panels.hooks.guardCard = function(parent, s)
	local cur = G.guardHero(s)
	local card = K.card(parent, Color3.fromHex("#2c3424"))
	local r = K.row(card, 10)
	local pic = K.frame(r, { Size = UDim2.fromOffset(52, 52), BackgroundTransparency = 1 })
	if cur then
		Portrait.make(pic, cur.id, Data.equippedSkins[cur.id])
	end
	K.label(r, "🛡️ <b>Comandante da Guarnição</b>\n" .. (cur and (Data.heroById(cur.id).name .. (s.guard and "" or " (automático)")) or "ninguém"), 14, { Size = UDim2.new(1, -170, 0, 52), AutomaticSize = Enum.AutomaticSize.None })
	K.tag("btn:guard-open", K.button(r, "Trocar", "gold", open, { Size = UDim2.fromOffset(92, 40), AutomaticSize = Enum.AutomaticSize.None }))
end

-- na tela do comandante: "Defender a base"
Panels.hooks.guardButton = function(parent, s, id: string)
	if s.guard == id then
		K.label(parent, "🛡️ <b>Defensor da base</b> · comanda a guarnição contra ataques", 14, { TextColor3 = K.C.gold })
		return
	end
	K.tag("btn:guard-set", K.button(parent, "🛡️ Defender a base", "ghost", function()
		Panels.act("setGuard", { hero = id })
	end))
end

return M
