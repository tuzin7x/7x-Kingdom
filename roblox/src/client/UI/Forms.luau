-- 7x Kingdom — Formações de combate: escolha na marcha de ataque, com o bônus e a história de cada uma.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))

Panels.hooks.formPicker = function(c, s, st)
	if not st.form or not G.formOpen(s, st.form) then
		st.form = (s.formDef and G.formOpen(s, s.formDef)) and s.formDef or "linha"
	end
	local card = K.card(c, Color3.fromHex("#2c3424"))
	K.label(card, "<b>Formação</b>", 15, { TextColor3 = K.C.gold })
	local row = K.row(card, 6)
	for _, f in Data.FORMS do
		local open = G.formOpen(s, f.id)
		local b = K.tag("btn:form-" .. f.id, K.button(row, f.ic .. " " .. f.name, st.form == f.id and "gold" or "ghost", function()
			st.form = f.id
			Panels.refresh()
		end, { TextSize = 14 }))
		if not open then
			K.disable(b, "🔒 QG " .. f.hq)
		end
	end
	local f = Data.FORM_BY_ID[st.form]
	local valid = G.formOk(f, st.troops)
	K.label(card, string.format("%s <b>%s</b> · %s%s", f.ic, f.name, f.text, valid and "" or " <font color=\"#ff8a7a\">(faltam tipos de tropa: sem bônus)</font>"), 14)
	K.label(card, f.fact, 12, { TextColor3 = K.C.dim })
end

return {}
