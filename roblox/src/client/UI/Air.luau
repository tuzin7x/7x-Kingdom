-- 7x Kingdom — Apoio Aéreo: botão de bombardeio na janela do acampamento inimigo e o atalho da
-- Central de Atividades (vai ao acampamento mais perto da base).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))

local M = {}

Panels.hooks.airButton = function(c, s, o)
	local pct = math.floor(Data.airPct(G.castle(s)) * 100 + 0.5)
	local card = K.card(c, Color3.fromHex("#26303a"))
	K.label(card, "✈️ <b>Apoio Aéreo</b> · uma esquadrilha bombardeia o acampamento e abate <b>" .. pct .. "%</b> das tropas antes do seu ataque (vale por " .. math.floor(Data.AIR_LAST / 60) .. " min). Uma vez a cada " .. math.floor(Data.AIR_CD / 60) .. " min.", 13, { TextColor3 = K.C.paper })
	local b = K.tag("btn:air", K.button(card, "✈️ Bombardear (-" .. pct .. "%)", "blue", function()
		Panels.act("airStrike", { target = o.id })
	end))
	if G.castle(s) < Data.AIR_HQ then
		K.disable(b, "Abre no QG " .. Data.AIR_HQ)
	elseif G.airOn(o) > 0 then
		K.disable(b, "Alvo já bombardeado")
	elseif G.airLeft(s) > 0 then
		K.disable(b, "Reabastecendo · " .. U.fmtTime(G.airLeft(s)))
	end
end

-- acampamento inimigo mais perto da base (para o atalho)
function M.nearest(s)
	local h = s.world.home
	local best, bd = nil, math.huge
	for _, o in s.world.objs or {} do
		if o.k == "mon" and G.airOn(o) <= 0 then
			local d = (o.x - h.x) ^ 2 + (o.y - h.y) ^ 2
			if d < bd then
				best, bd = o, d
			end
		end
	end
	return best
end

return M
