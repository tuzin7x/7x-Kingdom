-- 7x Kingdom — peças de tela do movimento livre de tropas:
-- • anel que enche enquanto o dedo segura no mapa (toque longo);
-- • faixa "escolha o novo destino" com botão Cancelar, enquanto um exército espera a ordem.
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

return O
