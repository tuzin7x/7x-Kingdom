-- 7x Kingdom — Códigos de Resgate: um bilhete de racionamento para digitar o código e a lista dos já
-- resgatados. Quem confere o código e entrega a recompensa é o servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))

local M = {}

local INK = Color3.fromHex("#3a2a1a")
local PAPER = Color3.fromHex("#efe2bf")

function M.panel(c, s, st)
	local bk = G.codeBook(s)
	-- o bilhete: papel envelhecido, picote dos lados, carimbo vermelho
	local tk = K.frame(c, { Size = UDim2.new(1, 0, 0, 188), BackgroundColor3 = PAPER })
	K.corner(tk, 6)
	K.stroke(tk, Color3.fromHex("#8a6a3a"), 2, 0)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#fff6dc"), Color3.fromHex("#d9c493")) }, tk)
	for side = 0, 1 do
		for i = 0, 8 do
			local d = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(side, 0, 0, 14 + i * 20), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = K.C.olive }, tk)
			K.round(d)
		end
	end
	local band = K.new("Frame", { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 30), BackgroundColor3 = Color3.fromHex("#5a2a1e") }, tk)
	K.corner(band, 4)
	K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 20, TextColor3 = PAPER, Text = "🎟️  BILHETE DE RESGATE · INTENDÊNCIA" }, band)
	K.new("TextLabel", { Position = UDim2.fromOffset(20, 46), Size = UDim2.new(1, -170, 0, 36), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = INK,
		Text = "Digite um código para receber suprimentos. Códigos novos saem nos avisos do jogo e perto das datas históricas. Cada código vale uma vez." }, tk)
	local stamp = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -78, 0, 66), Size = UDim2.fromOffset(118, 40), Rotation = -12, BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextColor3 = Color3.fromHex("#b3261e"), Text = "VÁLIDO 1×" }, tk)
	K.stroke(stamp, Color3.fromHex("#b3261e"), 2.5, 0.1)
	K.corner(stamp, 6)
	local box = K.new("TextBox", {
		Position = UDim2.fromOffset(20, 92), Size = UDim2.new(1, -210, 0, 44), BackgroundColor3 = Color3.fromHex("#fffaf0"), TextColor3 = INK,
		PlaceholderText = "EX.: BEMVINDO7X", PlaceholderColor3 = Color3.fromHex("#a8977a"), Text = st.code or "", Font = K.HEAD, TextSize = 22,
		ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
	}, tk)
	K.corner(box, 6)
	K.stroke(box, Color3.fromHex("#8a6a3a"), 1.5, 0)
	K.pad(box, 12, 0)
	K.tag("box:code", box)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if #box.Text > 24 then
			box.Text = string.sub(box.Text, 1, 24)
		end
		st.code = box.Text
	end)
	local function send()
		local ok = Panels.act("redeemCode", { code = box.Text })
		if ok then
			st.code = nil
			Panels.refresh()
		end
	end
	box.FocusLost:Connect(function(enter)
		if enter then
			send()
		end
	end)
	local go = K.button(tk, "Resgatar", "red", send, { Position = UDim2.new(1, -182, 0, 92), Size = UDim2.fromOffset(162, 44), TextSize = 19 })
	K.tag("btn:redeem", go)
	if (bk.wait or 0) > G.now() then
		K.disable(go, "Espere " .. math.ceil(bk.wait - G.now()) .. " s")
	end
	K.new("TextLabel", { Position = UDim2.fromOffset(20, 146), Size = UDim2.new(1, -40, 0, 30), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromHex("#6b5434"),
		Text = "SÉRIE 1914–1991  ·  Espaços, traços e acentos não importam" }, tk)

	-- já resgatados, do mais novo ao mais antigo
	local list = {}
	for code, t in bk.used do
		table.insert(list, { code = code, t = t, c = Data.CODE_BY[code] })
	end
	table.sort(list, function(a, b)
		return a.t > b.t
	end)
	K.h(c, "Resgatados (" .. #list .. ")", 18)
	if #list == 0 then
		K.label(c, "Nenhum código resgatado ainda. Que tal começar pelo de boas-vindas: <b>BEMVINDO7X</b>?", 14, { TextColor3 = K.C.khaki })
	end
	for _, x in list do
		local card = K.card(c, K.C.olive2)
		local d = os.date("!*t", math.floor(x.t)) :: any
		K.label(card, string.format("🎟️ <b>%s</b>  <font color=\"#9a9a86\">%02d/%02d/%d</font>", x.code, d.day, d.month, d.year), 16, { TextColor3 = K.C.gold })
		if x.c then
			K.label(card, x.c.note, 13, { TextColor3 = K.C.khaki })
			K.rewardTiles(card, x.c.rew)
		end
	end
end

function M.open()
	Panels.open("codes", "Códigos de Resgate", M.panel)
end

-- botão no Perfil (ao lado do Museu)
Panels.hooks.codesButton = function(parent)
	K.tag("btn:codes", K.button(parent, "🎟️ Códigos", "ghost", M.open, { Size = UDim2.new(0, 0, 0, 24), TextSize = 12 }))
end

return M
