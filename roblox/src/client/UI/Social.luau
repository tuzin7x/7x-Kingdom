-- 7x Kingdom — Roblox social: os Emblemas no Perfil e o convite para amigos jogarem junto
-- (janela oficial do Roblox; nada é dado em troca do convite).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))
local Lang = require(script.Parent.Parent:WaitForChild("Lang"))

local M = {}

function M.invite()
	task.spawn(function()
		local ok, can = pcall(function()
			return game:GetService("SocialService"):CanSendGameInviteAsync(Players.LocalPlayer)
		end)
		if ok and can then
			pcall(function()
				-- o amigo que entrar por aqui nasce ao lado do seu castelo (o servidor confere a amizade)
				local opts = Instance.new("ExperienceInviteOptions")
				opts.LaunchData = "amigo:" .. Players.LocalPlayer.UserId
				opts.PromptMessage = Lang.t("Venha jogar comigo: seu castelo nasce ao lado do meu!")
				game:GetService("SocialService"):PromptGameInvite(Players.LocalPlayer, opts)
			end)
		elseif Net.onToast then
			Net.onToast("Convites não estão disponíveis nesta conta.", "bad")
		end
	end)
end

Panels.hooks.inviteButton = function(parent)
	K.tag("btn:invite", K.button(parent, "👥 Convidar", "ghost", M.invite, { Size = UDim2.new(0, 0, 0, 24), TextSize = 12 }))
end

-- emblemas: cumpridos acesos (com o emblema entregue no perfil do Roblox), os outros apagados
Panels.hooks.badgesRow = function(c, s)
	local got = 0
	for _, b in Data.BADGES do
		if G.badgeMet(s, b.key) then
			got += 1
		end
	end
	K.h(c, "Emblemas do Roblox · " .. got .. "/" .. #Data.BADGES, 18)
	local g = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.grid(g, 150, 100, 8)
	for i, b in Data.BADGES do
		local on = G.badgeMet(s, b.key)
		local t = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = on and Color3.fromHex("#4a4022") or Color3.fromHex("#2a2f22") }, g)
		K.corner(t, 10)
		K.stroke(t, on and K.C.gold or Color3.fromHex("#4a5238"), on and 2 or 1, 0)
		K.icon(t, b.ic, 46, "gold", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4) }, { locked = not on })
		K.new("TextLabel", { Position = UDim2.fromOffset(4, 54), Size = UDim2.new(1, -8, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = on and K.C.gold or K.C.dim, TextTruncate = Enum.TextTruncate.AtEnd, Text = b.name }, t)
		K.new("TextLabel", { Position = UDim2.fromOffset(4, 72), Size = UDim2.new(1, -8, 0, 28), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextWrapped = true, TextColor3 = on and K.C.paper or K.C.dim, Text = b.desc }, t)
	end
end

return M
