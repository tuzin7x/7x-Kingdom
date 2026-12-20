-- 7x Kingdom — arte pintada da interface (imagens enviadas ao Roblox por tools/enviar_modelos.py --arte).
-- Tudo aqui é opcional: sem o ID da imagem em Shared/ImageIds, cada função devolve nil/false e a interface
-- continua com o desenho feito por código (degradês, contornos e emojis). Com os IDs, entram:
--   ui_*        texturas fatiadas (9-slice): botões, painel das janelas, moldura das cartas, casas de item, fita
--   icone_*     ícones 3D dos recursos e itens (diamante, ouro, comida, aço, petróleo, baú, acelerar...)
--   carta_*     foto de estúdio das tropas (carta_inf1 ... carta_tnk3)
--   predio_*    foto dos prédios da cidade; mapa_* (pontos do mapa); veiculo_*; heroi_* (corpo inteiro)
--   retrato_*   busto dos comandantes (Portrait.luau)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local okIds, ImageIds = pcall(function()
	return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ImageIds"))
end)
if not okIds or type(ImageIds) ~= "table" then
	ImageIds = {}
end

local A = {}

-- largura, altura, margens da fatia (esquerda, cima, direita, baixo) — iguais a tools/arte/fatias.json
A.SLICE = {
	ui_botao_ouro = { 96, 64, 18, 18, 18, 22 },
	ui_botao_azul = { 96, 64, 18, 18, 18, 22 },
	ui_botao_verde = { 96, 64, 18, 18, 18, 22 },
	ui_botao_vermelho = { 96, 64, 18, 18, 18, 22 },
	ui_botao_cinza = { 96, 64, 18, 18, 18, 22 },
	ui_botao_marrom = { 96, 64, 18, 18, 18, 22 },
	ui_painel = { 256, 256, 28, 28, 28, 28 },
	ui_carta = { 160, 200, 16, 16, 16, 16 },
	ui_casa = { 80, 80, 12, 12, 12, 12 },
	ui_casa_roxa = { 80, 80, 12, 12, 12, 12 },
	ui_casa_dourada = { 80, 80, 12, 12, 12, 12 },
	ui_fita = { 160, 48, 40, 0, 40, 0 },
} :: { [string]: { number } }

-- estilo dos botões (K.STYLES) → textura
A.BUTTON = { gold = "ui_botao_ouro", blue = "ui_botao_azul", gem = "ui_botao_azul", green = "ui_botao_verde", red = "ui_botao_vermelho", ghost = "ui_botao_cinza", brown = "ui_botao_marrom" }

-- emoji → ícone 3D (K.icon troca o emoji pela imagem quando ela existe)
A.EMOJI = {
	["💎"] = "icone_gems", ["🪙"] = "icone_gold", ["🌾"] = "icone_food", ["🔩"] = "icone_steel", ["🛢️"] = "icone_oil", ["🛢"] = "icone_oil",
	["🎁"] = "icone_bau", ["⏱️"] = "icone_speed", ["⏱"] = "icone_speed", ["⏳"] = "icone_speed", ["📘"] = "icone_xp", ["📜"] = "icone_token",
	["🛡️"] = "icone_shield", ["🛡"] = "icone_shield", ["📍"] = "icone_tp", ["🎲"] = "icone_tpr",
} :: { [string]: string }

-- "rbxassetid://..." da imagem, ou nil se ainda não foi enviada
function A.id(name: string?): string?
	if not name then
		return nil
	end
	local v = ImageIds[name]
	if type(v) == "number" then
		return "rbxassetid://" .. v
	elseif type(v) == "string" and v ~= "" then
		return v -- já no formato final (ou "arte:<nome>" nas prévias dos testes)
	end
	return nil
end

function A.has(name: string?): boolean
	return A.id(name) ~= nil
end

-- imagem solta (foto, ícone); props por cima do padrão (preenche o pai, sem fundo, proporção mantida)
function A.image(parent: Instance?, name: string?, props: { [string]: any }?): ImageLabel?
	local id = A.id(name)
	if not id then
		return nil
	end
	local im = Instance.new("ImageLabel")
	im.Name = "Arte"
	im.BackgroundTransparency = 1
	im.BorderSizePixel = 0
	im.Image = id
	im.ScaleType = Enum.ScaleType.Fit
	im.Size = UDim2.fromScale(1, 1)
	im.Active = false
	if props then
		for k, v in props do
			(im :: any)[k] = v
		end
	end
	im.Parent = parent
	return im
end

local TEXT_PROPS = { "Text", "TextColor3", "TextSize", "Font", "TextScaled", "TextWrapped", "RichText", "TextXAlignment", "TextYAlignment", "TextTruncate", "LineHeight" }

local function mirror(o: TextLabel)
	if o:FindFirstChild("Texto") then
		return
	end
	local t = Instance.new("TextLabel")
	t.Name = "Texto"
	t.BackgroundTransparency = 1
	t.BorderSizePixel = 0
	t.Size = UDim2.fromScale(1, 1)
	t.ZIndex = 1
	t.Active = false
	for _, k in TEXT_PROPS do
		pcall(function()
			(t :: any)[k] = (o :: any)[k]
		end)
		pcall(function()
			o:GetPropertyChangedSignal(k):Connect(function()
				(t :: any)[k] = (o :: any)[k]
			end)
		end)
	end
	-- transparências: o código pode mudar no original (sumir/aparecer); vão para a cópia e o original volta a 1
	for _, k in { "TextTransparency", "TextStrokeTransparency" } do
		(t :: any)[k] = (o :: any)[k];
		(o :: any)[k] = 1
		o:GetPropertyChangedSignal(k):Connect(function()
			local v = (o :: any)[k]
			if v ~= 1 then
				(t :: any)[k] = v;
				(o :: any)[k] = 1
			end
		end)
	end
	t.TextStrokeColor3 = o.TextStrokeColor3
	o:GetPropertyChangedSignal("TextStrokeColor3"):Connect(function()
		t.TextStrokeColor3 = o.TextStrokeColor3
	end)
	-- contorno do texto (UIStroke "Contextual") acompanha o texto
	for _, c in o:GetChildren() do
		if c:IsA("UIStroke") and c.ApplyStrokeMode.Name ~= "Border" then
			c.Parent = t
		end
	end
	t.Parent = o
	-- tamanho automático: no celular o texto invisível do original pode medir menos que o texto que aparece
	-- (fonte ainda carregando); a largura mínima passa a seguir o texto visível, com o recuo dos lados
	if o.AutomaticSize.Name == "X" or o.AutomaticSize.Name == "XY" then
		if not o:FindFirstChildOfClass("UISizeConstraint") then
			local c = Instance.new("UISizeConstraint")
			c.Name = "MedeTexto"
			c.Parent = o
			local function mede()
				local pad = o:FindFirstChildOfClass("UIPadding")
				local lados = if pad then pad.PaddingLeft.Offset + pad.PaddingRight.Offset else 0
				local ok, b = pcall(function()
					return t.TextBounds
				end)
				if ok and typeof(b) == "Vector2" then
					c.MinSize = Vector2.new(math.ceil(b.X) + lados + 6, 0)
				end
			end
			mede()
			pcall(function()
				t:GetPropertyChangedSignal("TextBounds"):Connect(mede)
			end)
			local pad = o:FindFirstChildOfClass("UIPadding")
			if pad then
				pad:GetPropertyChangedSignal("PaddingLeft"):Connect(mede)
			end
		end
	end
end

-- veste o objeto com uma textura fatiada: a imagem fica atrás de todos os filhos, o fundo do objeto some
-- e o degradê/contorno feitos por código saem (o desenho pintado substitui os dois). scale: tamanho dos cantos.
function A.skin(o: GuiObject, name: string, scale: number?, tint: Color3?): ImageLabel?
	local id = A.id(name)
	local sl = A.SLICE[name]
	if not id or not sl then
		return nil
	end
	local old = o:FindFirstChild("Pele")
	if old then
		old:Destroy()
	end
	for _, c in o:GetChildren() do
		-- só o que desenha o fundo: o contorno do texto (UIStroke "Contextual") fica
		local fundo = c:IsA("UIGradient") or (c:IsA("UIStroke") and c.ApplyStrokeMode.Name == "Border")
		if fundo and (c.Name == "Volume" or c.Name == "Borda" or c.Name == "UIGradient" or c.Name == "UIStroke") then
			c:Destroy()
		end
	end
	-- a textura é filha do objeto, e no Roblox os filhos ficam por cima do pai: um rótulo com texto teria o
	-- próprio texto coberto. Então o texto passa para um rótulo filho ("Texto") acima da textura, que copia
	-- tudo o que o código mudar depois (Text, cor, tamanho...); o texto original fica invisível, mas continua
	-- medindo o tamanho automático do botão.
	local pad = o:FindFirstChildOfClass("UIPadding")
	local pl, pt, pr, pb = 0, 0, 0, 0
	if pad then
		pl, pt, pr, pb = pad.PaddingLeft.Offset, pad.PaddingTop.Offset, pad.PaddingRight.Offset, pad.PaddingBottom.Offset
	end
	if o:IsA("TextLabel") or o:IsA("TextButton") then
		mirror(o :: any)
	end
	local im = Instance.new("ImageLabel")
	im.Name = "Pele"
	im.BackgroundTransparency = 1
	im.BorderSizePixel = 0
	im.Image = id
	im.ImageColor3 = tint or Color3.new(1, 1, 1)
	im.ScaleType = Enum.ScaleType.Slice
	im.SliceCenter = Rect.new(sl[3], sl[4], sl[1] - sl[5], sl[2] - sl[6])
	im.SliceScale = scale or 1
	-- o UIPadding do pai também recua os filhos: a textura compensa para cobrir o objeto todo (e acompanha
	-- se o código mudar o recuo depois)
	local function encaixa()
		if pad then
			pl, pt, pr, pb = pad.PaddingLeft.Offset, pad.PaddingTop.Offset, pad.PaddingRight.Offset, pad.PaddingBottom.Offset
		end
		im.Position = UDim2.fromOffset(-pl, -pt)
		im.Size = UDim2.new(1, pl + pr, 1, pt + pb)
	end
	encaixa()
	if pad then
		for _, k in { "PaddingLeft", "PaddingTop", "PaddingRight", "PaddingBottom" } do
			pad:GetPropertyChangedSignal(k):Connect(encaixa)
		end
	end
	im.ZIndex = 0
	im.Active = false
	im.Parent = o
	o.BackgroundTransparency = 1
	return im
end

return A
