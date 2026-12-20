-- 7x Kingdom — peças de tela do movimento livre de tropas:
-- • anel que enche enquanto o dedo segura no mapa (toque longo);
-- • faixa "escolha o novo destino" com botão Cancelar, enquanto um exército espera a ordem;
-- • selo de vantagem de tropa (G.counterInfo) e a legenda do triângulo Blindados > Infantaria > Artilharia.
local K = require(script.Parent:WaitForChild("Kit"))

local O = {}

local ring: Frame? = nil
local ringFill: UIStroke? = nil
-- k de 0 a 1; pos = posição do dedo na tela (nil esconde)
function O.holdRing(root: Instance?, k: number, pos: Vector2?)
	if not root then
		return
	end
	if not pos or k <= 0 then
		if ring then
			ring.Visible = false
		end
		return
	end
	if not ring then
		local r = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromHex("#0e1729"), BackgroundTransparency = 0.6, ZIndex = 80 }, root)
		K.corner(r, 999)
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromHex("#ffd76a")
		st.Thickness = 4
		st.Parent = r
		ringFill = st
		local ic = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "🚩", TextScaled = true, ZIndex = 81 }, r)
		K.new("UISizeConstraint", { MaxSize = Vector2.new(40, 40) }, ic)
		ring = r
	end
	local r = ring :: Frame
	r.Visible = true
	local inset = game:GetService("GuiService"):GetGuiInset()
	r.Position = UDim2.fromOffset(pos.X, pos.Y - inset.Y - 70)
	local size = 34 + 30 * k
	r.Size = UDim2.fromOffset(size, size)
	local st = ringFill
	if st then
		st.Transparency = 0.6 - 0.6 * k
	end
end

local banner: Frame? = nil
function O.banner(root: Instance?, text: string?, onCancel: (() -> ())?)
	if banner then
		banner:Destroy()
		banner = nil
	end
	if not root or not text then
		return
	end
	local b = K.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -112), Size = UDim2.fromOffset(0, 54), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Color3.fromHex("#1c2a17"), ZIndex = 70,
	}, root)
	K.corner(b, 12)
	K.stroke(b, Color3.fromHex("#ffd76a"), 2, 0.1)
	K.pad(b, 16, 6)
	local row = K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, b)
	row.Name = "Fila"
	K.new("TextLabel", {
		Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = text, Font = K.BOLD, TextSize = 17,
		TextColor3 = K.C.paper, ZIndex = 71, LayoutOrder = 1,
	}, b)
	local cancel = K.button(b, "Cancelar", "ghost", function()
		if onCancel then
			onCancel()
		end
	end, { Size = UDim2.new(0, 0, 0, 40), LayoutOrder = 2, ZIndex = 72 })
	K.tag("btn:pick-cancel", cancel)
	K.pop(b, 0.8, 0.3)
	banner = b
end

-- ---------- vantagem de tropa ----------
O.TYPE_ICON = { inf = "🪖", art = "💥", tnk = "🛡️" }
O.TYPE_NAME = { inf = "Infantaria", art = "Artilharia", tnk = "Blindados" }
-- verde = vantagem, vermelho = desvantagem, cinza = sem vantagem, azul = desconhecido (precisa espionar)
local ADV = {
	good = { col = "#2f8a3a", edge = "#9fe08a", icon = "▲", tag = "VANTAGEM" },
	bad = { col = "#a8322a", edge = "#ff9a8a", icon = "▼", tag = "DESVANTAGEM" },
	even = { col = "#4a5262", edge = "#b9c3d2", icon = "=", tag = "EQUILÍBRIO" },
	unknown = { col = "#2a4a78", edge = "#8fc0ff", icon = "?", tag = "DESCONHECIDO" },
}
O.ADV = ADV

-- legenda do triângulo: Blindados > Infantaria > Artilharia > Blindados (o tipo destacado fica em ouro)
function O.counterLegend(parent: Instance?, mine: string?, theirs: string?): Frame
	local row = K.frame(parent, { Name = "Triangulo", Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1 })
	local l = K.list(row, 4, true)
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	local order = { "tnk", "inf", "art", "tnk" }
	local n = 0
	local function piece(text: string, hi: boolean, small: boolean?)
		n += 1
		local t = K.new("TextLabel", { Size = UDim2.fromOffset(0, small and 20 or 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromHex(hi and "#6a4c12" or "#0b1426"), BackgroundTransparency = small and 1 or 0.15,
			Text = text, Font = K.BOLD, TextSize = small and 14 or 12, TextColor3 = hi and K.C.gold or K.C.paper, LayoutOrder = n }, row)
		if not small then
			K.corner(t, 7)
			K.pad(t, 6, 0)
			K.stroke(t, hi and K.C.gold or Color3.fromHex("#e9b949"), 1, hi and 0.1 or 0.6)
		end
	end
	for i, ty in order do
		piece(O.TYPE_ICON[ty] .. " " .. O.TYPE_NAME[ty], ty == mine or ty == theirs)
		if i < #order then
			piece("›", false, true)
		end
	end
	return row
end

-- selo colorido com o texto da vantagem (info = G.counterInfo)
function O.counterBadge(parent: Instance?, info: any): Frame?
	if type(info) ~= "table" then
		return nil
	end
	local a = ADV[info.adv] or ADV.even
	local box = K.frame(parent, { Name = "Vantagem", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(box, 10)
	local base = Color3.fromHex(a.col)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(base:Lerp(Color3.new(1, 1, 1), 0.08), base:Lerp(Color3.fromHex("#0b1426"), 0.6)) }, box)
	K.stroke(box, Color3.fromHex(a.edge), 1.4, 0.2)
	K.pad(box, 8, 5)
	local l = K.list(box, 8, true)
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	local med = K.new("TextLabel", { Size = UDim2.fromOffset(30, 30), BackgroundColor3 = base:Lerp(Color3.new(0, 0, 0), 0.25), Text = a.icon, Font = K.HEAD, TextSize = 17, TextColor3 = Color3.fromHex(a.edge), LayoutOrder = 1 }, box)
	K.round(med)
	K.stroke(med, Color3.fromHex(a.edge), 1.5, 0)
	local mid = K.new("Frame", { Size = UDim2.new(1, -150, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2 }, box)
	K.list(mid, 1)
	K.label(mid, "<b>" .. a.tag .. "</b>" .. ((type(info.pct) == "number" and info.pct ~= 0) and ("  " .. (info.pct > 0 and "+" or "−") .. math.abs(info.pct) .. "% de dano") or ""), 12, { TextColor3 = Color3.fromHex(a.edge) })
	K.label(mid, tostring(info.text or ""), 14, { TextColor3 = K.C.paper })
	-- os dois tipos frente a frente
	local vs = K.new("TextLabel", { Size = UDim2.fromOffset(104, 30), BackgroundColor3 = Color3.fromHex("#050a14"), BackgroundTransparency = 0.35, LayoutOrder = 3, Font = K.BOLD, TextSize = 16, TextColor3 = K.C.paper,
		Text = (info.mine and O.TYPE_ICON[info.mine] or "❔") .. "  vs  " .. (info.theirs and O.TYPE_ICON[info.theirs] or "❔") }, box)
	K.corner(vs, 8)
	return box
end

return O
