-- 7x Kingdom — Reforços da Aliança: o quadro de guarnição (quem defende sua base e onde estão as
-- suas tropas), o botão "Reforçar" em cada membro e o formulário com as tropas. Quem confere a
-- aliança e move as tropas é o servidor (OPS.reinforce e as ações reinfRecall/reinfDismiss).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))

local M = {}

local function troopText(t): string
	local parts = {}
	for _, k in Data.TROOP_KEYS do
		local v = t[k]
		if v and v > 0 then
			table.insert(parts, U.fmt(v) .. " " .. Data.troopDef(k).name)
		end
	end
	return #parts > 0 and table.concat(parts, " · ") or "—"
end
local function total(t): number
	local n = 0
	for _, v in t do
		n += v
	end
	return n
end

-- quadro: reforços na sua base e as suas tropas fora
function M.board(c, s)
	local here, away = G.reinfIn(s), G.reinfOut(s)
	local box = K.card(c, Color3.fromHex("#25301f"))
	K.stroke(box, Color3.fromHex("#6f8a4a"), 1.2, 0.3)
	local cap = G.reinfCap(s)
	K.label(box, string.format("🪖 <b>Reforços da Aliança</b> · na sua base: <b>%s</b> de %s vagas", U.fmt(G.reinfHere(s)), U.fmt(cap)), 15, { TextColor3 = K.C.gold })
	if cap <= 0 then
		K.label(box, "Construa a Embaixada (QG " .. Data.REINF_HQ .. ") para receber reforços dos aliados.", 13, { TextColor3 = K.C.khaki })
	end
	local any = false
	for key, e in here do
		any = true
		local r = K.frame(box, { Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Color3.fromHex("#1d2618") })
		K.corner(r, 6)
		K.new("TextLabel", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -150, 1, 0), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true,
			Text = "⬇️ <b>" .. e.name .. "</b>: " .. troopText(e.troops) }, r)
		K.tag("btn:reinf-dismiss-" .. key, K.button(r, "Dispensar", "ghost", function()
			Panels.act("reinfDismiss", { uid = e.uid })
		end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(120, 28), TextSize = 12 }))
	end
	for key, e in away do
		any = true
		local r = K.frame(box, { Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Color3.fromHex("#2a2618") })
		K.corner(r, 6)
		K.new("TextLabel", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -170, 1, 0), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true,
			Text = "⬆️ Suas tropas na base de <b>" .. e.name .. "</b>: " .. troopText(e.troops) }, r)
		K.tag("btn:reinf-recall-" .. key, K.button(r, "Chamar de volta", "gold", function()
			Panels.act("reinfRecall", { uid = e.uid })
		end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(140, 28), TextSize = 12 }))
	end
	if not any then
		K.label(box, "Mande tropas para defender a base de um aliado pelo botão 🪖 na lista de membros. Elas lutam contra ataques de outros comandantes e dividem as baixas; você pode chamá-las de volta a qualquer hora.", 13, { TextColor3 = K.C.khaki })
	end
end

-- formulário de envio para um membro
local function form(card, s, st, e)
	local box = K.card(card, Color3.fromHex("#22301f"))
	K.stroke(box, Color3.fromHex("#8fb35a"), 1, 0.4)
	st.rTroops = st.rTroops or {}
	local have = false
	for _, k in Data.TROOP_KEYS do
		local n = s.troops[k] or 0
		if n > 0 then
			have = true
			local cur = math.min(st.rTroops[k] or 0, n)
			local row = K.row(box, 6, 30)
			K.new("TextLabel", { Size = UDim2.fromOffset(200, 30), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, RichText = true,
				Text = Data.troopDef(k).name .. ' <font color="#9a9a86">(' .. U.fmt(n) .. ")</font>" }, row)
			for _, f in { { "0", 0 }, { "25%", 0.25 }, { "50%", 0.5 }, { "Tudo", 1 } } do
				local v = math.floor(n * f[2])
				K.tag("btn:reinf-" .. k .. "-" .. f[1], K.button(row, f[1], cur == v and "blue" or "ghost", function()
					st.rTroops[k] = v
					Panels.refresh()
				end, { TextSize = 12, Size = UDim2.fromOffset(70, 28) }))
			end
		end
	end
	if not have then
		K.label(box, "Você não tem tropas no quartel agora.", 13, { TextColor3 = K.C.khaki })
	end
	local send = {}
	for k, v in st.rTroops do
		if v > 0 and (s.troops[k] or 0) >= v then
			send[k] = v
		end
	end
	K.label(box, "Enviar <b>" .. U.fmt(total(send)) .. "</b> soldados. Se a Embaixada de " .. e.m.name .. " não tiver vaga, o excesso volta.", 13)
	local row = K.row(box, 8)
	local go = K.tag("btn:reinf-send", K.button(row, "🪖 Reforçar " .. e.m.name, "green", function()
		local ok = Net.ally("reinforce", { to = e.uid, troops = send })
		if ok then
			st.reinfTo, st.rTroops = nil, nil
		end
		Panels.refresh()
	end))
	if total(send) <= 0 then
		K.disable(go, "Escolha as tropas")
	end
	K.button(row, "Cancelar", "ghost", function()
		st.reinfTo, st.rTroops = nil, nil
		Panels.refresh()
	end)
end

-- no cartão de cada membro da aliança
Panels.hooks.reinfButton = function(card, s, st, e)
	if st.reinfTo == e.uid then
		form(card, s, st, e)
		return
	end
	K.tag("btn:reinf", K.button(card, "🪖 Reforçar a base", "ghost", function()
		st.reinfTo, st.rTroops = e.uid, {}
		Panels.refresh()
	end, { TextSize = 13 }))
end
Panels.hooks.reinfBoard = function(c, s)
	M.board(c, s)
end

function M.panel(c, s)
	M.board(c, s)
	K.label(c, "Os reforços defendem contra ataques de outros comandantes (não contra as ofensivas das nações da IA). As baixas são divididas na proporção das tropas de cada um.", 13, { TextColor3 = K.C.khaki })
end
function M.open()
	Panels.open("reinf", "Reforços da Aliança", M.panel)
end

return M
