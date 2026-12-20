-- 7x Kingdom — bandeiras nacionais desenhadas com a geometria oficial de cada país.
-- Fontes: os SVGs de domínio público em assets/bandeiras/svg (proporções e cores oficiais).
--   Flag.icon(parent, nid, w, h, props)  → bandeira na interface (mantém a proporção certa dentro de w×h)
--   Flag.cloth(part, nid, x0, x1)        → bandeira no pano 3D (SurfaceGui dos dois lados; x0..x1 = pedaço da
--                                            bandeira que fica nesta peça, para os panos divididos em dois)
-- Se a imagem oficial já foi enviada ao Roblox (Shared/ImageIds: bandeira_<nação>), usa a imagem idêntica.
-- Sem ela, desenha com quadros: losango, círculo, faixa e estrelas do Brasil; listras e 50 estrelas dos EUA;
-- foice, martelo e estrela da URSS; cruzes do Reino Unido; faixas da França; cruz nórdica da Finlândia.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Flag = {}

local ok, ImageIds = pcall(function()
	return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ImageIds"))
end)
if not ok or type(ImageIds) ~= "table" then
	ImageIds = {}
end

-- largura × altura oficiais (em unidades do desenho) e tamanho da imagem PNG gerada (1024 de largura)
local SPEC = {
	br = { w = 20, h = 14, px = Vector2.new(1024, 718), main = "#009b3a" },
	us = { w = 7410, h = 3900, px = Vector2.new(1024, 539), main = "#b22234" },
	su = { w = 1200, h = 600, px = Vector2.new(1024, 512), main = "#cc0000" },
	uk = { w = 60, h = 30, px = Vector2.new(1024, 512), main = "#012169" },
	fr = { w = 3, h = 2, px = Vector2.new(1024, 683), main = "#002395" },
	-- países de comandantes que não são nações jogáveis
	ru = { w = 3, h = 2, px = Vector2.new(1024, 683), main = "#0039a6" },
	tr = { w = 1200, h = 800, px = Vector2.new(1024, 683), main = "#e30a17" },
	vn = { w = 900, h = 600, px = Vector2.new(1024, 683), main = "#da251d" },
	fi = { w = 18, h = 11, px = Vector2.new(1024, 626), main = "#ffffff" },
}
Flag.SPEC = SPEC

function Flag.ratio(nid: string): number
	local sp = SPEC[nid]
	return sp and sp.w / sp.h or 1.5
end
-- país do campo "from" de um comandante ("Brasil · 1883–1968") → bandeira (as 5 nações jogáveis e os demais países)
local COUNTRY = { ["Brasil"] = "br", ["Estados Unidos"] = "us", ["União Soviética"] = "su", ["Reino Unido"] = "uk", ["França"] = "fr", ["Rússia"] = "ru", ["Turquia"] = "tr", ["Vietnã"] = "vn", ["Finlândia"] = "fi" }
function Flag.fromCountry(from: string?): string?
	if type(from) ~= "string" then
		return nil
	end
	local country = string.match(from, "^(.-)%s*·") or from
	return COUNTRY[country]
end

function Flag.main(nid: string): Color3
	local sp = SPEC[nid]
	return Color3.fromHex(sp and sp.main or "#8b3a2b")
end

local function hex(c: string): Color3
	return Color3.fromHex(c)
end

-- ---------------------------------------------------------------- desenho
-- D: contexto de um desenho. Coordenadas em unidades do desenho (x para a direita, y para baixo).
-- A = proporção em pixels do quadro (largura/altura); as medidas ficam isotrópicas pela altura.
type Ctx = { root: GuiObject, sp: any, A: number, mirror: boolean, lite: boolean, z: number }

local function nx(D: Ctx, x: number): number
	if D.mirror then
		x = D.sp.w - x
	end
	return x / D.sp.w
end

local function newFrame(D: Ctx, parent: Instance?, color: Color3): Frame
	D.z += 1
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.ZIndex = D.z
	f.Parent = parent or D.root
	return f
end

-- retângulo alinhado aos eixos
local function rect(D: Ctx, x: number, y: number, w: number, h: number, color: string, parent: Instance?)
	local f = newFrame(D, parent, hex(color))
	local x0 = D.mirror and (x + w) or x
	f.Position = UDim2.fromScale(nx(D, x0), y / D.sp.h)
	f.Size = UDim2.fromScale(w / D.sp.w, h / D.sp.h)
	return f
end

-- faixa girada entre dois pontos, com espessura t (unidades do desenho)
local function band(D: Ctx, x0: number, y0: number, x1: number, y1: number, t: number, color: string, parent: Instance?)
	local H = D.sp.h
	-- pontos normalizados pela altura (isotrópico): X = fração da largura × A
	local ax, ay = nx(D, x0) * D.A, y0 / H
	local bx, by = nx(D, x1) * D.A, y1 / H
	local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
	local f = newFrame(D, parent, hex(color))
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale((ax + bx) / 2 / D.A, (ay + by) / 2)
	f.Size = UDim2.fromScale(len / D.A, t / H)
	f.Rotation = math.deg(math.atan2(by - ay, bx - ax))
	return f
end

-- círculo (r em unidades do desenho), opcionalmente como grupo que recorta o que vai dentro
local function disc(D: Ctx, cx: number, cy: number, r: number, color: string, clip: boolean?, parent: Instance?)
	local H = D.sp.h
	local f: GuiObject
	if clip then
		D.z += 1
		local g = Instance.new("CanvasGroup")
		g.BorderSizePixel = 0
		g.BackgroundColor3 = hex(color)
		g.ZIndex = D.z
		g.ClipsDescendants = true
		g.Parent = parent or D.root
		f = g
	else
		f = newFrame(D, parent, hex(color))
	end
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(nx(D, cx), cy / H)
	f.Size = UDim2.fromScale(2 * r / H / D.A, 2 * r / H)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	return f
end

-- triângulo retângulo com os catetos nos eixos: q é o canto do ângulo reto, p0 e p1 as pontas da hipotenusa.
-- Feito com um quadrado girado dentro de um quadro que recorta (forma exata, sem degraus).
local function tri(D: Ctx, p0: Vector2, p1: Vector2, q: Vector2, color: string)
	local H = D.sp.h
	-- pontos normalizados pela altura (contas só com números)
	local ax, ay = nx(D, p0.X) * D.A, p0.Y / H
	local bx, by = nx(D, p1.X) * D.A, p1.Y / H
	local cx, cy = nx(D, q.X) * D.A, q.Y / H
	local minX, maxX = math.min(ax, bx, cx), math.max(ax, bx, cx)
	local minY, maxY = math.min(ay, by, cy), math.max(ay, by, cy)
	local bw, bh = maxX - minX, maxY - minY
	local clipF = newFrame(D, nil, Color3.new())
	clipF.BackgroundTransparency = 1
	clipF.ClipsDescendants = true
	clipF.Position = UDim2.fromScale(minX / D.A, minY)
	clipF.Size = UDim2.fromScale(bw / D.A, bh)
	-- quadrado grande com um lado sobre a hipotenusa, do lado do ângulo reto
	local L = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
	local dx, dy = (bx - ax) / L, (by - ay) / L
	local nX, nY = -dy, dx
	if (cx - ax) * nX + (cy - ay) * nY < 0 then
		nX, nY = -nX, -nY
	end
	local S = (bw + bh) * 2
	local mx, my = (ax + bx) / 2 + nX * S / 2, (ay + by) / 2 + nY * S / 2
	local sq = newFrame(D, clipF, hex(color))
	sq.AnchorPoint = Vector2.new(0.5, 0.5)
	sq.Position = UDim2.fromScale((mx - minX) / bw, (my - minY) / bh)
	sq.Size = UDim2.fromScale(S / bw, S / bh)
	sq.Rotation = math.deg(math.atan2(dy, dx))
	return clipF
end

-- texto (estrelas e letras): tamanho s = altura da caixa em unidades do desenho
local function glyph(D: Ctx, ch: string, cx: number, cy: number, s: number, color: string, rot: number?, font: Enum.Font?, parent: Instance?)
	local H = D.sp.h
	D.z += 1
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.ZIndex = D.z
	t.Text = ch
	t.TextScaled = true
	t.Font = font or Enum.Font.GothamBold
	t.TextColor3 = hex(color)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(nx(D, cx), cy / H)
	t.Size = UDim2.fromScale(s / H / D.A, s / H)
	t.Rotation = (D.mirror and -1 or 1) * (rot or 0)
	t.Parent = parent or D.root
	return t
end

-- ---------------------------------------------------------------- as bandeiras
local DRAW = {}

-- França (3:2): azul, branco e vermelho em faixas verticais iguais
DRAW.fr = function(D: Ctx)
	rect(D, 0, 0, 1, 2, "#002395")
	rect(D, 1, 0, 1, 2, "#ffffff")
	rect(D, 2, 0, 1, 2, "#ed2939")
end

-- Reino Unido (2:1, desenho 60×30): fundo azul, aspas brancas (6), aspas vermelhas contratrocadas (2),
-- cruz branca (10) e cruz vermelha (6)
DRAW.uk = function(D: Ctx)
	rect(D, 0, 0, 60, 30, "#012169")
	band(D, 0, 0, 60, 30, 6, "#ffffff")
	band(D, 60, 0, 0, 30, 6, "#ffffff")
	-- vermelho de largura 2 encostado na linha central, de um lado em cada quarto (como o recorte do SVG oficial)
	local function redHalf(cx: number, cy: number, ex: number, ey: number, sx: number, sy: number)
		local dx, dy = ex - cx, ey - cy
		local L = math.sqrt(dx * dx + dy * dy)
		local px, py = -dy / L, dx / L
		if px * sx + py * sy < 0 then
			px, py = -px, -py
		end
		band(D, cx + px * 1, cy + py * 1, ex + px * 1, ey + py * 1, 2, "#C8102E")
	end
	-- (a ponta do quarto, e um ponto do lado onde fica o vermelho)
	redHalf(30, 15, 0, 0, -1, 1) -- quarto de cima, junto ao mastro: vermelho abaixo da diagonal
	redHalf(30, 15, 60, 0, -1, -1) -- quarto de cima, na ponta: vermelho acima/à esquerda
	redHalf(30, 15, 60, 30, 1, -1) -- quarto de baixo, na ponta: vermelho acima
	redHalf(30, 15, 0, 30, 1, 1) -- quarto de baixo, junto ao mastro: vermelho abaixo/à direita
	rect(D, 25, 0, 10, 30, "#ffffff")
	rect(D, 0, 10, 60, 10, "#ffffff")
	rect(D, 27, 0, 6, 30, "#C8102E")
	rect(D, 0, 12, 60, 6, "#C8102E")
end

-- Estados Unidos (19:10, desenho 7410×3900): 13 listras, cantão azul e 50 estrelas (9 fileiras de 6 e 5)
DRAW.us = function(D: Ctx)
	rect(D, 0, 0, 7410, 3900, "#b22234")
	for i = 1, 12, 2 do
		rect(D, 0, i * 300, 7410, 300, "#ffffff")
	end
	rect(D, 0, 0, 2964, 2100, "#3c3b6e")
	for row = 0, 8 do
		local y = 210 + row * 210
		local n, x0 = 6, 247
		if row % 2 == 1 then
			n, x0 = 5, 494
		end
		if D.lite then
			-- versão leve (3D): uma linha de texto por fileira
			local x1 = x0 + (n - 1) * 494
			local stars = table.create(n, "★")
			local s = table.concat(stars, " ")
			glyph(D, s, (x0 + x1) / 2, y, 150, "#ffffff", 0, Enum.Font.Arial)
		else
			for k = 0, n - 1 do
				glyph(D, "★", x0 + k * 494, y, 300, "#ffffff", 0, Enum.Font.Arial)
			end
		end
	end
end

-- União Soviética (2:1, desenho 1200×600): fundo vermelho, estrela de contorno dourado, foice e martelo
DRAW.su = function(D: Ctx)
	rect(D, 0, 0, 1200, 600, "#cc0000")
	-- estrela de 5 pontas só com o contorno dourado: 10 traços entre as pontas e os cantos internos
	local cx, cy, R, r = 201, 74, 34, 13
	local pts = {}
	for i = 0, 9 do
		local a = math.rad(-90 + i * 36)
		local rr = (i % 2 == 0) and R or r
		pts[i + 1] = { cx + math.cos(a) * rr, cy + math.sin(a) * rr }
	end
	for i = 1, 10 do
		local p, q = pts[i], pts[i % 10 + 1]
		-- cada traço sobra um pouco nas pontas para fechar os cantos
		local dx, dy = q[1] - p[1], q[2] - p[2]
		local L = math.sqrt(dx * dx + dy * dy)
		local ex, ey = dx / L * 2, dy / L * 2
		band(D, p[1] - ex, p[2] - ey, q[1] + ex, q[2] + ey, 4.5, "#ffd700")
	end
	-- lâmina da foice: meia-lua (disco dourado menos disco vermelho deslocado para cima e para a esquerda)
	disc(D, 205, 180, 60, "#ffd700")
	disc(D, 192, 166, 52, "#cc0000")
	-- cabo da foice, descendo para a esquerda, com a ponta arredondada
	band(D, 166, 224, 130, 252, 14, "#ffd700")
	disc(D, 127, 254, 9, "#ffd700")
	-- martelo: cabo na diagonal (por cima da foice) e cabeça
	band(D, 172, 172, 270, 254, 16, "#ffd700")
	band(D, 140, 182, 192, 134, 27, "#ffd700")
end

-- Rússia (3:2): faixas horizontais branca, azul e vermelha (a bandeira da época de Brusilov)
DRAW.ru = function(D: Ctx)
	rect(D, 0, 0, 3, 2 / 3, "#ffffff")
	rect(D, 0, 2 / 3, 3, 2 / 3, "#0039a6")
	rect(D, 0, 4 / 3, 3, 2 / 3, "#d52b1e")
end

-- Turquia (3:2, desenho 1200×800): crescente (círculos de raio 200 e 160 com centros em 425 e 475) e estrela de
-- raio 100 com centro em 683 e uma ponta virada para o mastro
DRAW.tr = function(D: Ctx)
	rect(D, 0, 0, 1200, 800, "#e30a17")
	disc(D, 425, 400, 200, "#ffffff")
	disc(D, 475, 400, 160, "#e30a17")
	glyph(D, "★", 683.3, 404, 260, "#ffffff", -90, Enum.Font.Arial)
end

-- Vietnã (3:2, desenho 900×600): fundo vermelho e estrela amarela no centro (raio 0,3 da altura)
DRAW.vn = function(D: Ctx)
	rect(D, 0, 0, 900, 600, "#da251d")
	glyph(D, "★", 450, 312, 470, "#ffff00", 0, Enum.Font.Arial)
end

-- Finlândia (18:11, desenho 18×11): fundo branco e cruz nórdica azul de 3 de largura, deslocada para o mastro
-- (5 + 3 + 10 na horizontal, 4 + 3 + 4 na vertical)
DRAW.fi = function(D: Ctx)
	rect(D, 0, 0, 18, 11, "#ffffff")
	rect(D, 5, 0, 3, 11, "#002f6c")
	rect(D, 0, 4, 18, 3, "#002f6c")
end

-- Brasil (10:7, desenho 20×14 módulos, Lei 5.700): losango, círculo, faixa, lema e 27 estrelas
local BR_STARS = { -- x, y relativos ao centro em unidades de 1/210 do módulo; tamanho 1 (maior) a 5 (menor)
	{ -600, -132, 1 }, { -535, 177, 1 }, { -625, 243, 2 }, { -463, 132, 4 }, { -382, 250, 2 }, { -404, 323, 3 },
	{ 228, -228, 1 }, { 515, 258, 1 }, { 617, 265, 3 }, { 545, 323, 2 }, { 368, 477, 2 }, { 367, 551, 3 },
	{ 441, 419, 3 }, { 500, 382, 2 }, { 365, 405, 3 }, { -280, 30, 2 }, { 200, -37, 3 }, { 0, 330, 1 },
	{ 85, 184, 2 }, { 0, 118, 2 }, { -74, 184, 3 }, { -37, 235, 4 }, { 220, 495, 2 }, { 283, 430, 3 },
	{ 162, 412, 3 }, { -295, 390, 1 }, { 0, 575, 5 },
}
local BR_R = { 0.3, 0.25, 0.2, 0.14, 0.1 } -- raio de cada tamanho, em módulos
DRAW.br = function(D: Ctx)
	rect(D, 0, 0, 20, 14, "#009b3a")
	-- losango amarelo: 4 triângulos exatos (vértices a 1,7 módulo das bordas)
	local L, T, R, B, C = Vector2.new(1.7, 7), Vector2.new(10, 1.7), Vector2.new(18.3, 7), Vector2.new(10, 12.3), Vector2.new(10, 7)
	tri(D, L, T, C, "#fedf00")
	tri(D, T, R, C, "#fedf00")
	tri(D, R, B, C, "#fedf00")
	tri(D, B, L, C, "#fedf00")
	-- círculo azul (raio 3,5) com a faixa branca: arcos de raio 8 e 8,5 com centro 2 módulos à esquerda do
	-- centro, na borda de baixo (recortados pelo círculo)
	local g = disc(D, 10, 7, 3.5, "#002776", true)
	local sub: Ctx = { root = g, sp = { w = 7, h = 7 }, A = 1, mirror = D.mirror, lite = D.lite, z = D.z }
	local ox, oy = 8 - 6.5, 14 - 3.5 -- centro dos arcos no sistema do círculo (canto de cima à esquerda = 6,5; 3,5)
	disc(sub, ox, oy, 8.5, "#ffffff")
	disc(sub, ox, oy, 8.0, "#002776")
	if not D.lite then
		-- lema "ORDEM E PROGRESSO" seguindo o arco (raio 8,08 módulos), letra por letra como no desenho oficial
		local letters = { "O", "R", "D", "E", "M", "E", "P", "R", "O", "G", "R", "E", "S", "S", "O" }
		local angs = { -7, -4, -1, 2, 5, 9.75, 14.5, 17.5, 20.5, 23.5, 26.5, 29.5, 32.5, 35.5, 38.5 }
		for i, ch in letters do
			local a = math.rad(angs[i])
			local r = 1697.5 / 210 + 0.12
			local x, y = ox + math.sin(a) * r, oy - math.cos(a) * r
			glyph(sub, ch, x, y, 0.42, "#009b3a", angs[i], Enum.Font.GothamBlack)
		end
		-- estrelas (constelações do céu do Rio em 15/11/1889)
		for _, st in BR_STARS do
			local x, y = 3.5 + st[1] / 210, 3.5 + st[2] / 210
			glyph(sub, "★", x, y, BR_R[st[3]] * 2.6, "#ffffff", 0, Enum.Font.Arial)
		end
	end
	D.z = sub.z
end

-- ---------------------------------------------------------------- montagem
-- desenha a bandeira dentro de "holder" (que precisa recortar). x0..x1: pedaço horizontal mostrado.
local function render(holder: GuiObject, nid: string, A: number, x0: number, x1: number, mirror: boolean, lite: boolean)
	local sp = SPEC[nid]
	if not sp then
		return
	end
	local span = x1 - x0
	local id = ImageIds["bandeira_" .. nid]
	if id and id > 0 then
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1
		im.Size = UDim2.fromScale(1, 1)
		im.Image = "rbxassetid://" .. id
		local W, Hh = sp.px.X, sp.px.Y
		if mirror then
			im.ImageRectOffset = Vector2.new(x1 * W, 0)
			im.ImageRectSize = Vector2.new(-span * W, Hh)
		else
			im.ImageRectOffset = Vector2.new(x0 * W, 0)
			im.ImageRectSize = Vector2.new(span * W, Hh)
		end
		im.Parent = holder
		return
	end
	local canvas = Instance.new("Frame")
	canvas.Name = "Desenho"
	canvas.BackgroundTransparency = 1
	canvas.BorderSizePixel = 0
	canvas.Size = UDim2.fromScale(1 / span, 1)
	canvas.Position = UDim2.fromScale(-(mirror and (1 - x1) or x0) / span, 0)
	canvas.Parent = holder
	local D: Ctx = { root = canvas, sp = sp, A = A, mirror = mirror, lite = lite, z = 1 }
	DRAW[nid](D)
end

-- bandeira na interface: cabe dentro de w×h mantendo a proporção oficial
function Flag.icon(parent: Instance, nid: string, w: number, h: number, props: { [string]: any }?): Frame
	local box = Instance.new("Frame")
	box.Name = "Bandeira"
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromOffset(w, h)
	for k, v in props or {} do
		(box :: any)[k] = v
	end
	local ratio = Flag.ratio(nid)
	local inner = Instance.new("Frame")
	inner.Name = "Pano"
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	-- tamanho exato em pixels (cabe em w×h); a restrição de proporção fica de reserva para tamanhos em escala
	local fw, fh = w, w / ratio
	if fh > h then
		fw, fh = h * ratio, h
	end
	inner.Size = UDim2.fromOffset(math.floor(fw + 0.5), math.floor(fh + 0.5))
	inner.BackgroundColor3 = Flag.main(nid)
	inner.BorderSizePixel = 0
	inner.ClipsDescendants = true
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = ratio
	ar.Parent = inner
	local st = Instance.new("UIStroke")
	st.Color = Color3.new(0, 0, 0)
	st.Transparency = 0.55
	st.Thickness = 1
	st.Parent = inner
	inner.Parent = box
	render(inner, nid, ratio, 0, 1, false, false)
	box.Parent = parent
	return box
end

-- bandeira no pano 3D (peça fina): desenha nas duas faces largas; o verso aparece espelhado, como no tecido real.
-- x0..x1: pedaço da bandeira nesta peça (0..1 = inteira). A largura da peça vai no eixo de "along".
function Flag.cloth(part: BasePart, nid: string, x0: number?, x1: number?, flip: boolean?)
	if not SPEC[nid] then
		return
	end
	for _, c in part:GetChildren() do
		if c.Name == "BandeiraGui" then
			c:Destroy()
		end
	end
	local a, b = x0 or 0, x1 or 1
	local sz = part.Size
	-- faces largas: a menor dimensão é a espessura
	local faces, wide
	if sz.X <= sz.Y and sz.X <= sz.Z then
		faces, wide = { Enum.NormalId.Left, Enum.NormalId.Right }, sz.Z
	else
		faces, wide = { Enum.NormalId.Front, Enum.NormalId.Back }, sz.X
	end
	local A = (wide / (b - a)) / sz.Y
	part:SetAttribute("Bandeira", string.format("%s:%.4f:%.4f:%d", nid, a, b, flip and 1 or 0))
	-- com a imagem oficial enviada e a bandeira inteira na peça: Decal (mais leve e aparece também em ViewportFrame)
	local id = ImageIds["bandeira_" .. nid]
	if id and id > 0 and a <= 0 and b >= 1 then
		for _, face in faces do
			local dc = Instance.new("Decal")
			dc.Name = "BandeiraGui"
			dc.Face = face
			dc.Texture = "rbxassetid://" .. id
			dc.Parent = part
		end
		part.Color = Flag.main(nid)
		return
	end
	for i, face in faces do
		local sg = Instance.new("SurfaceGui")
		sg.Name = "BandeiraGui"
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 36
		sg.LightInfluence = 1
		sg.ClipsDescendants = true
		local holder = Instance.new("Frame")
		holder.BackgroundColor3 = Flag.main(nid)
		holder.BorderSizePixel = 0
		holder.Size = UDim2.fromScale(1, 1)
		holder.ClipsDescendants = true
		holder.Parent = sg
		-- Left/Front mostram a bandeira com o mastro à esquerda; Right/Back, o verso (espelhado)
		-- (flip: a frente é Right/Back, para panos vistos do outro lado)
		local mir = (i == 2)
		if flip then
			mir = not mir
		end
		render(holder, nid, A, a, b, mir, true)
		sg.Parent = part
	end
	part.Color = Flag.main(nid)
end

-- ---------------------------------------------------------------- bandeira em peças (para ViewportFrame)
-- ViewportFrame não mostra SurfaceGui: sem a imagem enviada, o pano ficaria liso. Flag.solid(modelo) troca o
-- desenho de cada pano (atributo "Bandeira") por peças finas coladas nas duas faces, com o mesmo desenho oficial.
local function solidPart(holder: Instance, cls: string, size: Vector3, cf: CFrame, color: string, shape: Enum.PartType?): BasePart
	local q = Instance.new(cls) :: BasePart
	q.Anchored = true
	q.CanCollide = false
	q.CanTouch = false
	q.CanQuery = false
	q.CastShadow = false
	q.Material = Enum.Material.SmoothPlastic
	q.Size = size
	q.CFrame = cf
	q.Color = hex(color)
	if shape then
		(q :: Part).Shape = shape
	end
	q.Name = "BandeiraPeca"
	q.Parent = holder
	return q
end

type SolidCtx = { P: (number, number) -> Vector3, k: number, N: Vector3, base: CFrame, holder: Instance, layer: number }

local function sOff(S: SolidCtx): Vector3
	return S.N * (0.004 * S.layer)
end
local function sRect(S: SolidCtx, x: number, y: number, w: number, h: number, color: string)
	local a, b = S.P(x, y), S.P(x + w, y + h)
	local c = (a + b) / 2 + sOff(S)
	local U = Vector3.yAxis
	local vX = (S.P(x + 1, y) - S.P(x, y)).Unit
	solidPart(S.holder, "Part", Vector3.new(w * S.k, h * S.k, 0.01), S.base * CFrame.fromMatrix(c, vX, U), color)
end
local function sBand(S: SolidCtx, x0: number, y0: number, x1: number, y1: number, t: number, color: string)
	local a, b = S.P(x0, y0), S.P(x1, y1)
	local d = b - a
	local vX = d.Unit
	local vY = S.N:Cross(vX)
	solidPart(S.holder, "Part", Vector3.new(d.Magnitude, t * S.k, 0.01), S.base * CFrame.fromMatrix((a + b) / 2 + sOff(S), vX, vY), color)
end
local function sDisc(S: SolidCtx, cx: number, cy: number, r: number, color: string)
	local d = 2 * r * S.k
	solidPart(S.holder, "Part", Vector3.new(0.01, d, d), S.base * CFrame.fromMatrix(S.P(cx, cy) + sOff(S), S.N, Vector3.yAxis), color, Enum.PartType.Cylinder)
end
-- triângulo retângulo (q = canto reto) com uma WedgePart: Y local vai de q até pa, -Z de q até pb
local function sTri3(S: SolidCtx, q: Vector3, pa: Vector3, pb: Vector3, color: string)
	local la, lb = pa - q, pb - q
	if la.Magnitude < 1e-4 or lb.Magnitude < 1e-4 then
		return
	end
	local Y, Z = la.Unit, -lb.Unit
	local X = Y:Cross(Z)
	local c = q + la / 2 + lb / 2 + sOff(S)
	solidPart(S.holder, "WedgePart", Vector3.new(0.01, la.Magnitude, lb.Magnitude), S.base * CFrame.fromMatrix(c, X, Y), color)
end
local function sTri(S: SolidCtx, p0: Vector2, p1: Vector2, q: Vector2, color: string)
	sTri3(S, S.P(q.X, q.Y), S.P(p0.X, p0.Y), S.P(p1.X, p1.Y), color)
end
-- triângulo qualquer: dois retos a partir do pé da altura que sai de "apex"
local function sTriAny(S: SolidCtx, apex: Vector3, b0: Vector3, b1: Vector3, color: string)
	local e = b1 - b0
	local t = (apex - b0):Dot(e) / e:Dot(e)
	local foot = b0 + e * t
	sTri3(S, foot, apex, b0, color)
	sTri3(S, foot, apex, b1, color)
end
-- estrela de 5 pontas cheia (raio externo R em unidades do desenho; rot em graus, 0 = ponta para cima)
local function sStar(S: SolidCtx, cx: number, cy: number, R: number, color: string, rot: number?)
	local outer, inner = {}, {}
	local r = R * 0.382
	for i = 0, 4 do
		local a = math.rad(-90 + (rot or 0) + i * 72)
		local b = a + math.rad(36)
		outer[i + 1] = S.P(cx + math.cos(a) * R, cy + math.sin(a) * R)
		inner[i + 1] = S.P(cx + math.cos(b) * r, cy + math.sin(b) * r)
	end
	local C = S.P(cx, cy)
	for i = 1, 5 do
		local prev = inner[(i + 3) % 5 + 1]
		sTriAny(S, outer[i], prev, inner[i], color)
		sTriAny(S, C, prev, inner[i], color)
	end
end

local SOLID = {}
SOLID.fr = function(S: SolidCtx)
	-- (o pano já tem a cor principal, o azul)
	sRect(S, 1, 0, 1, 2, "#ffffff")
	sRect(S, 2, 0, 1, 2, "#ed2939")
end
SOLID.ru = function(S: SolidCtx)
	sRect(S, 0, 0, 3, 2 / 3, "#ffffff")
	sRect(S, 0, 4 / 3, 3, 2 / 3, "#d52b1e")
end
SOLID.uk = function(S: SolidCtx)
	sBand(S, 0, 0, 60, 30, 6, "#ffffff")
	sBand(S, 60, 0, 0, 30, 6, "#ffffff")
	S.layer += 1
	for _, q in { { 0, 0, -1, 1 }, { 60, 0, -1, -1 }, { 60, 30, 1, -1 }, { 0, 30, 1, 1 } } do
		local dx, dy = q[1] - 30, q[2] - 15
		local L = math.sqrt(dx * dx + dy * dy)
		local px, py = -dy / L, dx / L
		if px * q[3] + py * q[4] < 0 then
			px, py = -px, -py
		end
		sBand(S, 30 + px, 15 + py, q[1] + px, q[2] + py, 2, "#C8102E")
	end
	S.layer += 1
	sRect(S, 25, 0, 10, 30, "#ffffff")
	sRect(S, 0, 10, 60, 10, "#ffffff")
	S.layer += 1
	sRect(S, 27, 0, 6, 30, "#C8102E")
	sRect(S, 0, 12, 60, 6, "#C8102E")
end
SOLID.us = function(S: SolidCtx)
	for i = 1, 12, 2 do
		sRect(S, 0, i * 300, 7410, 300, "#ffffff")
	end
	S.layer += 1
	sRect(S, 0, 0, 2964, 2100, "#3c3b6e")
	S.layer += 1
	for row = 0, 8 do
		local n, x0 = 6, 247
		if row % 2 == 1 then
			n, x0 = 5, 494
		end
		for c = 0, n - 1 do
			sDisc(S, x0 + c * 494, 210 + row * 210, 70, "#ffffff")
		end
	end
end
SOLID.su = function(S: SolidCtx)
	sStar(S, 201, 74, 34, "#ffd700")
	sDisc(S, 205, 180, 60, "#ffd700")
	S.layer += 1
	sDisc(S, 192, 166, 52, "#cc0000")
	S.layer += 1
	sBand(S, 166, 224, 130, 252, 14, "#ffd700")
	sDisc(S, 127, 254, 9, "#ffd700")
	sBand(S, 172, 172, 270, 254, 16, "#ffd700")
	sBand(S, 140, 182, 192, 134, 27, "#ffd700")
end
SOLID.tr = function(S: SolidCtx)
	sDisc(S, 425, 400, 200, "#ffffff")
	S.layer += 1
	sDisc(S, 475, 400, 160, "#e30a17")
	sStar(S, 683.3, 400, 100, "#ffffff", -90)
end
SOLID.fi = function(S: SolidCtx)
	-- (o pano já tem a cor principal, o branco)
	sRect(S, 5, 0, 3, 11, "#002f6c")
	sRect(S, 0, 4, 18, 3, "#002f6c")
end
SOLID.vn = function(S: SolidCtx)
	sStar(S, 450, 300, 180, "#ffff00")
end
SOLID.br = function(S: SolidCtx)
	local L, T, R, B, C = Vector2.new(1.7, 7), Vector2.new(10, 1.7), Vector2.new(18.3, 7), Vector2.new(10, 12.3), Vector2.new(10, 7)
	sTri(S, L, T, C, "#fedf00")
	sTri(S, T, R, C, "#fedf00")
	sTri(S, R, B, C, "#fedf00")
	sTri(S, B, L, C, "#fedf00")
	S.layer += 1
	sDisc(S, 10, 7, 3.5, "#002776")
	S.layer += 1
	-- faixa branca (arco de raio ~8,25 com centro em 8;14), em dois trechos retos dentro do círculo
	sBand(S, 6.75, 5.85, 10, 6.0, 0.5, "#ffffff")
	sBand(S, 10, 6.0, 13.35, 7.72, 0.5, "#ffffff")
	for _, st in { { 8.6, 7.4 }, { 11.2, 8.1 }, { 10, 8.6 }, { 9.2, 9.2 }, { 12.1, 9.0 }, { 10.9, 6.6 } } do
		sDisc(S, st[1], st[2], 0.13, "#ffffff")
	end
end

-- troca o desenho (SurfaceGui) de cada pano do modelo por peças: use dentro de ViewportFrame
function Flag.solid(root: Instance)
	for _, part in root:GetDescendants() do
		local attr = part:IsA("BasePart") and part:GetAttribute("Bandeira")
		if type(attr) == "string" and not part:FindFirstChildOfClass("Decal") then
			local nid, sa, sb, sf = string.match(attr, "^(%a+):([%d%.%-]+):([%d%.%-]+):(%d)$")
			local sp = nid and SPEC[nid]
			local draw = nid and SOLID[nid]
			local a, b = tonumber(sa) or 0, tonumber(sb) or 1
			if sp and draw and a <= 0 and b >= 1 then
				local bp = part :: BasePart
				for _, c in bp:GetChildren() do
					if c.Name == "BandeiraGui" then
						c:Destroy()
					end
				end
				local flip = sf == "1"
				local sz = bp.Size
				-- (faces largas; "left" = lado esquerdo de quem olha a face; as faces 1 mostram o mastro à esquerda)
				local list
				if sz.X <= sz.Y and sz.X <= sz.Z then
					list = { { N = -Vector3.xAxis, left = -Vector3.zAxis, wide = sz.Z, thick = sz.X }, { N = Vector3.xAxis, left = Vector3.zAxis, wide = sz.Z, thick = sz.X } }
				else
					list = { { N = -Vector3.zAxis, left = Vector3.xAxis, wide = sz.X, thick = sz.Z }, { N = Vector3.zAxis, left = -Vector3.xAxis, wide = sz.X, thick = sz.Z } }
				end
				for i, f in list do
					local mir = (i == 2)
					if flip then
						mir = not mir
					end
					-- direção do +x do desenho: para a direita de quem olha (ou espelhado no verso)
					local Rv = mir and f.left or -f.left
					local wide, Nn, th = f.wide, f.N, f.thick
					local S: SolidCtx = {
						P = function(x: number, y: number): Vector3
							return Rv * ((x / sp.w - 0.5) * wide) + Vector3.yAxis * ((0.5 - y / sp.h) * sz.Y) + Nn * (th / 2 + 0.006)
						end,
						k = sz.Y / sp.h,
						N = Nn,
						base = bp.CFrame,
						holder = bp.Parent or root,
						layer = 0,
					}
					draw(S)
				end
			end
		end
	end
end

return Flag
