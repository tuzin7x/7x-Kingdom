-- 7x Kingdom — blindados da Oficina em 3D (Jipe Willys MB, Mark V, T-34, M48 Patton) no estilo
-- desenho animado: lagartas com pontas redondas e rodas com cubo, quinas arredondadas, torres fundidas,
-- para-lamas, faróis acesos e um tripulante na escotilha. Do nível 5 em diante os cubos ficam dourados;
-- no nível 10 o veículo ganha faixas douradas, estrela de honra e ponta do canhão dourada.
-- V.build(parent, id, k?, lv?) devolve um Model com frente para -Z e pivô no chão; k = escala.
-- Com um modelo do Blender enviado (veiculo_<id>), ele é usado no lugar das peças.
local B = require(script.Parent:WaitForChild("Build3D"))
local Models3D = require(script.Parent:WaitForChild("Models3D"))
local AR = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Armory"))

local V = {}
local M = Enum.Material
local SM = M.SmoothPlastic
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local DARK = "#262624"
local STEEL = "#4a4d4f"
local TRK = "#2d2c29"
local CLEAT = "#55524a"
local GOLD = "#f2c14e"
local GLOW = "#ffe9a8"
local SKIN = "#f0c29c"
local INK = "#1c1a22"
local HELM = "#4f5a32"

type Kit = any -- caixa, rampa, roda, cano, cilindro, bola e disco já na escala do veículo

local function kit(m: Model, k: number): Kit
	local o = {} :: any
	o.k = k
	-- caixa apoiada em y (base), com giro opcional no eixo X (rx, em graus) para placas inclinadas
	function o.box(sx: number, sy: number, sz: number, x: number, y: number, z: number, col: Color3 | string, mat: Enum.Material?, rx: number?)
		local cf = CFrame.new(x * k, (y + sy / 2) * k, z * k)
		if rx then
			cf *= CFrame.Angles(math.rad(rx), 0, 0)
		end
		return B.part(m, Vector3.new(sx, sy, sz) * k, cf, col, mat or M.Metal)
	end
	-- rampa: aresta alta atrás; rot = 180 vira a rampa para trás; flip = de cabeça para baixo
	function o.wedge(sx: number, sy: number, sz: number, x: number, y: number, z: number, col: Color3 | string, rot: number?, flip: boolean?)
		local cf = CFrame.new(x * k, (y + sy / 2) * k, z * k) * CFrame.Angles(0, math.rad(rot or 0), if flip then math.pi else 0)
		return B.wedge(m, Vector3.new(sx, sy, sz) * k, cf, col, M.Metal)
	end
	-- roda com eixo ao longo de X (centro em y)
	function o.wheel(d: number, w: number, x: number, y: number, z: number, col: (Color3 | string)?, mat: Enum.Material?)
		return B.cylH(m, d * k, w * k, CFrame.new(x * k, y * k, z * k), col or DARK, mat or M.Metal)
	end
	-- cano ao longo de -Z começando em z (centro em y)
	function o.barrel(d: number, len: number, x: number, y: number, z: number, col: Color3 | string, mat: Enum.Material?)
		return B.cylH(m, d * k, len * k, CFrame.new(x * k, y * k, (z - len / 2) * k) * CFrame.Angles(0, math.pi / 2, 0), col, mat or M.Metal)
	end
	-- cilindro deitado ao longo de Z com centro em (x, y, z): quinas arredondadas
	function o.rod(d: number, len: number, x: number, y: number, z: number, col: Color3 | string, mat: Enum.Material?)
		return B.cylH(m, d * k, len * k, CFrame.new(x * k, y * k, z * k) * CFrame.Angles(0, math.pi / 2, 0), col, mat or M.Metal)
	end
	function o.cyl(d: number, h: number, x: number, y: number, z: number, col: Color3 | string, mat: Enum.Material?)
		return B.cyl(m, d * k, h * k, x * k, y * k, z * k, col, mat or M.Metal)
	end
	function o.ball(d: number, x: number, y: number, z: number, col: Color3 | string, mat: Enum.Material?)
		return B.part(m, Vector3.new(d, d, d) * k, CFrame.new(x * k, y * k, z * k), col, mat or M.Metal, BALL)
	end
	-- disco de frente para -Z (faróis, estepe), centro em y
	function o.disc(d: number, th: number, x: number, y: number, z: number, col: Color3 | string, mat: Enum.Material?)
		return B.cylH(m, d * k, th * k, CFrame.new(x * k, y * k, z * k) * CFrame.Angles(0, math.pi / 2, 0), col, mat or M.Metal)
	end
	-- disco virado para o lado (emblemas na lateral), centro em y
	function o.side(d: number, th: number, x: number, y: number, z: number, col: Color3 | string, mat: Enum.Material?)
		return B.cylH(m, d * k, th * k, CFrame.new(x * k, y * k, z * k), col, mat or SM)
	end
	-- viga reta no plano YZ de (y1, z1) até (y2, z2), na lateral x (esteira do Mark V)
	function o.link(x: number, y1: number, z1: number, y2: number, z2: number, w: number, th: number, col: Color3 | string, mat: Enum.Material?)
		local a, b = Vector3.new(x, y1, z1) * k, Vector3.new(x, y2, z2) * k
		return B.part(m, Vector3.new(w * k, th * k, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), col, mat or SM)
	end
	-- peça solta: posição de cf multiplicada pela escala
	function o.part(sx: number, sy: number, sz: number, cf: CFrame, col: Color3 | string, mat: Enum.Material?, shape: Enum.PartType?)
		return B.part(m, Vector3.new(sx, sy, sz) * k, cf.Rotation + cf.Position * k, col, mat or M.Metal, shape)
	end
	return o
end

-- ---------- peças comuns ----------
-- esteira de um lado com pontas redondas: cinta, garras em cima, rodas com cubo, roda motriz e para-lama
local function track(o: Kit, x: number, len: number, wheels: number, d: number, col: Color3 | string, lv: number, fender: (Color3 | string)?)
	local H = d + 0.32
	local w = 0.92
	local side = if x > 0 then 1 else -1
	local zs = (len - H) / 2
	o.box(w, H, len - H, x, 0, 0, TRK, SM)
	o.wheel(H, w, x, H / 2, -zs, TRK, SM)
	o.wheel(H, w, x, H / 2, zs, TRK, SM)
	local n = math.max(4, math.floor(len / 0.62))
	for i = 0, n - 1 do
		o.box(w + 0.04, 0.07, 0.16, x, H - 0.03, -zs + i * (2 * zs) / (n - 1), CLEAT, SM)
	end
	-- rodas de apoio aparecendo por fora, com cubo (dourado do nível 5)
	local hub = if lv >= 5 then GOLD else "#8c8a7c"
	local xo = x + side * (w / 2 + 0.04)
	local step = (2 * zs - d * 0.3) / math.max(1, wheels - 1)
	for i = 0, wheels - 1 do
		local z = -zs + d * 0.15 + i * step
		o.wheel(d * 0.84, 0.12, xo, H / 2, z, col)
		o.wheel(d * 0.36, 0.16, xo + side * 0.03, H / 2, z, hub, if lv >= 5 then M.Metal else SM)
	end
	-- roda motriz dentada na frente e roda-guia atrás
	for _, z in { -zs, zs } do
		o.wheel(H * 0.7, 0.14, xo, H / 2, z, DARK)
		o.wheel(H * 0.3, 0.18, xo + side * 0.03, H / 2, z, hub, if lv >= 5 then M.Metal else SM)
	end
	-- para-lama com as pontas caídas
	if fender then
		o.box(w + 0.16, 0.1, len - H * 0.7, x, H + 0.04, 0, fender)
		o.box(w + 0.16, 0.1, H * 0.5, x, H - 0.18, -zs - H * 0.22, fender, nil, 35)
		o.box(w + 0.16, 0.1, H * 0.5, x, H - 0.18, zs + H * 0.22, fender, nil, -35)
	end
	return H
end

-- tripulante saindo da escotilha (cabeça grande, capacete, olhinhos) com a tampa aberta atrás
local function crew(o: Kit, x: number, y: number, z: number, lid: Color3 | string)
	o.cyl(0.84, 0.14, x, y, z, "#2c2e28")
	o.cyl(0.52, 0.46, x, y + 0.06, z, "#5b6638", M.Fabric)
	o.ball(0.52, x, y + 0.76, z, SKIN, SM)
	o.ball(0.56, x, y + 0.9, z + 0.03, HELM, SM)
	o.cyl(0.72, 0.05, x, y + 0.86, z + 0.03, HELM, SM)
	for _, sx in { -1, 1 } do
		o.ball(0.09, x + sx * 0.1, y + 0.76, z - 0.23, INK, SM)
		o.ball(0.035, x + sx * 0.1 + 0.02, y + 0.785, z - 0.27, "#ffffff", M.Neon)
		o.ball(0.08, x + sx * 0.17, y + 0.69, z - 0.19, "#f4a0a0", SM)
	end
	o.part(0.07, 0.74, 0.74, CFrame.new(x, y + 0.42, z + 0.5) * CFrame.Angles(0.45, math.pi / 2, 0), lid, M.Metal, CYL)
end

-- farol com aro e luz acesa
local function lamp(o: Kit, x: number, y: number, z: number, d: number)
	o.disc(d * 1.3, d * 0.5, x, y, z, "#2c2e28")
	o.ball(d, x, y, z - d * 0.22, GLOW, M.Neon)
end

-- estrela de honra / emblema na lateral (dourado no nível máximo)
local function emblem(o: Kit, x: number, y: number, z: number, d: number, top: boolean)
	local side = if x > 0 then 1 else -1
	if top then
		o.side(d * 1.15, 0.05, x, y, z, "#7a5a1a", M.Metal)
		o.side(d, 0.08, x + side * 0.02, y, z, GOLD, M.Metal)
		o.side(d * 0.45, 0.1, x + side * 0.04, y, z, GLOW, M.Neon)
	else
		o.side(d, 0.06, x, y, z, "#f2f2ea")
		o.side(d * 0.5, 0.08, x + side * 0.02, y, z, "#4a5a7a")
	end
end

local BUILD: { [string]: (Model, Kit, Color3, number) -> () } = {}

-- Jipe Willys MB: capô arredondado, para-lamas em arco, faróis, para-brisa, motorista, estepe e antena
BUILD.willys = function(_m: Model, o: Kit, col: Color3, lv: number)
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.25)
	local top = lv >= AR.WS_MAX
	local hubC = if lv >= 5 then GOLD else "#9a9480"
	-- chassi e caçamba com quinas redondas
	o.box(2.0, 0.35, 4.3, 0, 0.6, 0, DARK)
	o.box(2.2, 0.75, 2.6, 0, 0.85, 0.75, col)
	for _, sx in { -1, 1 } do
		o.rod(0.4, 2.6, sx * 0.9, 1.6, 0.75, col)
	end
	o.box(1.8, 0.4, 2.6, 0, 1.4, 0.75, col)
	-- capô com tampa arredondada e grade
	o.box(1.7, 0.7, 1.7, 0, 0.85, -1.25, col)
	o.rod(0.5, 1.7, -0.6, 1.55, -1.25, col)
	o.rod(0.5, 1.7, 0.6, 1.55, -1.25, col)
	o.box(1.2, 0.5, 1.7, 0, 1.3, -1.25, col)
	o.cyl(0.56, 0.04, 0, 1.8, -1.2, "#f2f2ea", SM)
	o.box(1.7, 0.95, 0.12, 0, 0.75, -2.14, dark)
	for i = -3, 3 do
		o.box(0.08, 0.7, 0.06, i * 0.2, 0.85, -2.21, "#1f221c")
	end
	lamp(o, -0.62, 1.42, -2.2, 0.3)
	lamp(o, 0.62, 1.42, -2.2, 0.3)
	-- para-choque redondo
	B.cylH(_m, 0.24 * o.k, 2.3 * o.k, CFrame.new(0, 0.62 * o.k, -2.3 * o.k), DARK, M.Metal)
	-- rodas com cubo e para-lamas em arco (três placas em volta da roda)
	for _, w in { { 1.12, -1.35 }, { -1.12, -1.35 }, { 1.12, 1.45 }, { -1.12, 1.45 } } do
		o.wheel(1.16, 0.5, w[1], 0.58, w[2], "#1e1e1e", SM)
		o.wheel(0.62, 0.54, w[1], 0.58, w[2], col)
		o.wheel(0.26, 0.58, w[1], 0.58, w[2], hubC)
		-- para-lama reto com a ponta da frente caída e borda redonda
		local sx = if w[1] > 0 then 1 else -1
		o.box(0.62, 0.1, 1.2, w[1] + sx * 0.02, 1.3, w[2], col)
		o.rod(0.16, 1.2, w[1] + sx * 0.32, 1.35, w[2], col)
		local fz = if w[2] < 0 then -1 else 1
		o.box(0.62, 0.1, 0.5, w[1] + sx * 0.02, 1.12, w[2] + fz * 0.78, col, nil, -fz * 40)
	end
	-- para-brisa com moldura e vidro
	o.box(1.9, 0.08, 0.1, 0, 2.62, -0.35, dark)
	o.box(0.1, 0.9, 0.1, -0.9, 1.72, -0.35, dark)
	o.box(0.1, 0.9, 0.1, 0.9, 1.72, -0.35, dark)
	o.box(1.7, 0.8, 0.04, 0, 1.8, -0.35, "#9fc6dc", M.Glass)
	-- bancos, volante e o motorista
	o.box(0.75, 0.3, 0.7, 0.5, 1.8, 0.45, "#5a4630", M.Fabric)
	o.box(0.75, 0.75, 0.16, 0.5, 1.8, 0.85, "#5a4630", M.Fabric)
	o.box(0.75, 0.3, 0.7, -0.5, 1.8, 0.45, "#5a4630", M.Fabric)
	o.box(0.75, 0.75, 0.16, -0.5, 1.8, 0.85, "#5a4630", M.Fabric)
	o.disc(0.46, 0.06, -0.5, 2.25, -0.05, "#1e1e1e")
	o.cyl(0.5, 0.5, -0.5, 1.9, 0.45, "#5b6638", M.Fabric)
	o.ball(0.5, -0.5, 2.62, 0.45, SKIN, SM)
	o.ball(0.54, -0.5, 2.76, 0.48, HELM, SM)
	o.cyl(0.7, 0.05, -0.5, 2.72, 0.48, HELM, SM)
	for _, sx in { -1, 1 } do
		o.ball(0.09, -0.5 + sx * 0.1, 2.62, 0.22, INK, SM)
		o.ball(0.035, -0.48 + sx * 0.1, 2.645, 0.18, "#ffffff", M.Neon)
	end
	-- estepe e galões atrás
	o.disc(1.05, 0.36, 0, 1.5, 2.25, "#1e1e1e", SM)
	o.disc(0.56, 0.4, 0, 1.5, 2.25, col)
	o.disc(0.22, 0.44, 0, 1.5, 2.25, hubC)
	for _, sx in { -1, 1 } do
		o.box(0.42, 0.62, 0.3, sx * 0.78, 1.0, 2.2, "#3f4a2e")
		o.cyl(0.14, 0.1, sx * 0.78, 1.62, 2.2, "#3f4a2e")
	end
	-- antena com bandeirinha
	o.cyl(0.05, 2.6, -0.95, 1.6, 1.9, "#2a2a2a")
	o.box(0.03, 0.34, 0.5, -0.95, 3.8, 2.15, if top then GOLD else "#c8322b", M.Fabric)
	if top then
		o.box(2.24, 0.12, 2.64, 0, 1.25, 0.75, GOLD)
		emblem(o, 1.11, 1.25, 0.9, 0.55, true)
		emblem(o, -1.11, 1.25, 0.9, 0.55, true)
	end
end

-- Mark V: casco losango com a esteira contornando tudo, casamatas redondas com canhões e cabine no alto
BUILD.markv = function(_m: Model, o: Kit, col: Color3, lv: number)
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.25)
	local top = lv >= AR.WS_MAX
	local rivet = if lv >= 5 then GOLD else dark
	-- contorno da esteira (z, y) e o miolo do losango
	local loop = { { 2.8, 0.3 }, { -2.4, 0.3 }, { -4.1, 2.3 }, { -3.5, 3.05 }, { 2.9, 3.05 }, { 3.45, 1.6 } }
	for _, sx in { -1.45, 1.45 } do
		o.box(0.8, 2.75, 5.2, sx, 0.3, 0.2, col)
		o.wedge(0.8, 2.75, 1.7, sx, 0.3, -3.25, col, 0, true)
		o.box(0.8, 1.6, 0.7, sx, 0.9, 3.0, col)
		for i, p in loop do
			local q = loop[i % #loop + 1]
			o.link(sx, p[2], p[1], q[2], q[1], 0.88, 0.36, TRK)
			o.wheel(0.5, 0.88, sx, p[2], p[1], TRK, SM)
		end
		-- garras na corrida de cima e rodinhas embaixo
		for i = 0, 11 do
			o.box(0.92, 0.07, 0.14, sx, 3.2, -3.0 + i * 0.52, CLEAT, SM)
		end
		local side = if sx > 0 then 1 else -1
		for i = 0, 6 do
			o.wheel(0.42, 0.1, sx + side * 0.42, 0.75, -2.1 + i * 0.78, dark)
			o.wheel(0.16, 0.14, sx + side * 0.44, 0.75, -2.1 + i * 0.78, rivet, M.Metal)
		end
		-- fileira de rebites
		for i = 0, 8 do
			o.ball(0.09, sx + side * 0.41, 2.6, -2.2 + i * 0.6, rivet)
		end
		-- casamata lateral redonda com canhão de 6 libras
		o.box(0.7, 1.2, 1.3, sx + side * 0.7, 1.15, -0.2, col)
		o.cyl(1.2, 1.2, sx + side * 0.7, 1.15, -0.85, col)
		o.wheel(0.36, 0.9, sx + side * 0.75, 2.35, -0.5, col)
		o.barrel(0.24, 1.3, sx + side * 0.95, 1.75, -1.4, STEEL)
		o.barrel(0.34, 0.22, sx + side * 0.95, 1.75, -1.35, if top then GOLD else dark)
	end
	-- casco entre as esteiras
	o.box(2.1, 2.2, 5.4, 0, 0.6, 0.3, col)
	-- cabine do condutor com teto arredondado e frestas de visão
	o.box(1.9, 0.75, 1.3, 0, 2.6, -1.9, col)
	o.wheel(1.3, 1.9, 0, 3.35, -1.9, col)
	for i = -1, 1 do
		o.box(0.3, 0.1, 0.05, i * 0.5, 3.05, -2.56, "#14140f")
	end
	o.box(1.4, 0.7, 1.2, 0, 2.6, 1.5, col)
	o.wheel(1.2, 1.4, 0, 3.3, 1.5, col)
	crew(o, 0, 3.75, -1.75, col)
	-- trilhos e viga de desatolar no teto
	o.box(0.15, 0.2, 6.2, -0.9, 3.05, -0.2, "#3a3a36")
	o.box(0.15, 0.2, 6.2, 0.9, 3.05, -0.2, "#3a3a36")
	o.wheel(0.45, 2.8, 0, 3.55, 2.6, "#7a5232", M.Wood)
	-- escapamento
	o.cyl(0.25, 0.9, 0.6, 2.8, 0.3, "#3a332c")
	if top then
		o.box(2.12, 0.14, 5.42, 0, 2.6, 0.3, GOLD)
		emblem(o, 2.25, 1.75, 0.6, 0.62, true)
		emblem(o, -2.25, 1.75, 0.6, 0.62, true)
	end
end

-- T-34: placa frontal inclinada, quinas redondas, torre fundida com cúpula, cinco rodas grandes
BUILD.t34 = function(_m: Model, o: Kit, col: Color3, lv: number)
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.22)
	local top = lv >= AR.WS_MAX
	track(o, -1.45, 6.8, 5, 1.2, dark, lv, col)
	track(o, 1.45, 6.8, 5, 1.2, dark, lv, col)
	o.box(2.0, 1.1, 6.0, 0, 0.45, 0.2, dark)
	o.box(3.5, 0.72, 4.3, 0, 1.45, 0.75, col)
	o.wedge(3.5, 0.72, 1.9, 0, 1.45, -2.35, col)
	o.wedge(3.5, 0.6, 1.0, 0, 1.45, 3.4, col, 180)
	for _, sx in { -1.62, 1.62 } do
		o.rod(0.42, 4.3, sx, 1.95, 0.75, col)
	end
	-- escotilha do motorista, metralhadora frontal e farol
	o.box(0.7, 0.12, 0.5, -0.8, 1.72, -2.2, dark, nil, -20)
	o.ball(0.3, 0.85, 1.75, -2.45, dark)
	o.barrel(0.1, 0.5, 0.85, 1.75, -2.55, DARK)
	lamp(o, -1.35, 1.75, -2.6, 0.32)
	-- torre fundida: cilindro com domo, mantelete redondo e canhão com freio de boca
	o.cyl(2.6, 0.75, 0, 2.17, -0.1, col)
	o.ball(2.6, 0, 2.12, -0.1, col)
	o.box(1.6, 0.6, 0.9, 0, 2.2, 1.2, col)
	o.rod(0.6, 0.9, 0, 2.5, 1.2, col)
	o.wheel(0.95, 1.1, 0, 2.55, -1.3, dark)
	o.barrel(0.28, 3.6, 0, 2.55, -1.5, STEEL)
	o.barrel(0.42, 0.42, 0, 2.55, -4.9, if top then GOLD else STEEL)
	-- cúpula com o comandante, escotilha e alças
	crew(o, 0.45, 3.15, 0.25, col)
	o.cyl(0.7, 0.14, -0.55, 3.2, 0.35, dark)
	for _, sx in { -1.3, 1.3 } do
		o.rod(0.07, 1.2, sx, 2.75, -0.1, "#2f2f2f")
	end
	-- tambores de combustível na traseira e caixa de ferramentas
	for _, sx in { -1.1, 1.1 } do
		o.barrel(0.62, 1.1, sx, 2.0, 3.45, "#3e4a32")
		o.barrel(0.66, 0.08, sx, 2.0, 3.0, dark)
	end
	o.box(1.0, 0.4, 0.5, 1.15, 2.17, -1.0, "#3d4630")
	-- emblema e número branco na torre
	emblem(o, 1.31, 2.6, 0.3, 0.6, top)
	emblem(o, -1.31, 2.6, 0.3, 0.6, top)
	if top then
		o.cyl(2.68, 0.14, 0, 2.5, -0.1, GOLD)
		o.box(3.54, 0.1, 4.32, 0, 2.06, 0.75, GOLD)
	end
end

-- M48 Patton: casco largo de proa redonda, torre grande arredondada, cano com evacuador,
-- holofote e cúpula do comandante
BUILD.m48 = function(_m: Model, o: Kit, col: Color3, lv: number)
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.22)
	local top = lv >= AR.WS_MAX
	track(o, -1.62, 7.0, 6, 1.0, dark, lv, col)
	track(o, 1.62, 7.0, 6, 1.0, dark, lv, col)
	for _, sx in { -1.62, 1.62 } do
		for i = 0, 2 do
			o.wheel(0.3, 0.5, sx, 1.42, -1.8 + i * 1.8, DARK)
		end
		-- caixas de equipamento sobre o para-lama
		o.box(0.75, 0.48, 1.4, sx * 1.12, 1.38, 1.6, "#4a5236")
		o.rod(0.3, 1.4, sx * 1.12, 1.86, 1.6, "#4a5236")
	end
	o.box(2.4, 1.0, 6.2, 0, 0.45, 0, dark)
	-- casco com proa redonda e quinas arredondadas
	o.box(3.4, 0.62, 4.8, 0, 1.38, 0.6, col)
	o.wheel(0.9, 3.4, 0, 1.55, -2.0, col)
	o.wedge(3.4, 0.42, 1.0, 0, 1.58, -2.3, col)
	for _, sx in { -1.55, 1.55 } do
		o.rod(0.4, 4.8, sx, 1.8, 0.6, col)
	end
	lamp(o, -1.3, 1.7, -2.5, 0.3)
	lamp(o, 1.3, 1.7, -2.5, 0.3)
	-- grade do motor
	for i = 0, 6 do
		o.box(2.4, 0.06, 0.12, 0, 2.0, 1.4 + i * 0.3, "#2c2f26")
	end
	-- torre grande arredondada com cesto atrás
	o.cyl(3.0, 0.6, 0, 2.0, 0.0, col)
	o.ball(3.0, 0, 1.95, 0.0, col)
	o.box(2.0, 0.6, 0.9, 0, 2.15, 1.55, col)
	o.rod(0.6, 0.9, 0, 2.45, 1.55, col)
	-- mantelete, cano, evacuador de fumaça e freio de boca
	o.wheel(1.0, 1.3, 0, 2.5, -1.45, dark)
	o.barrel(0.26, 4.6, 0, 2.5, -1.6, STEEL)
	o.barrel(0.42, 0.7, 0, 2.5, -3.6, STEEL)
	o.barrel(0.36, 0.4, 0, 2.5, -6.1, if top then GOLD else STEEL)
	-- holofote acima do canhão
	o.box(0.8, 0.12, 0.3, 0, 2.95, -1.3, "#3a3f32")
	o.disc(0.7, 0.5, 0, 3.4, -1.45, "#3a3f32")
	o.ball(0.52, 0, 3.4, -1.66, GLOW, M.Neon)
	-- cúpula do comandante com metralhadora e o comandante na outra escotilha
	o.cyl(0.95, 0.4, 0.62, 3.05, 0.45, col)
	o.ball(0.95, 0.62, 3.35, 0.45, dark)
	o.barrel(0.1, 0.9, 0.62, 3.55, 0.05, DARK)
	crew(o, -0.62, 3.1, 0.55, col)
	o.cyl(0.05, 2.2, -1.0, 3.0, 1.3, "#2a2a2a")
	emblem(o, 1.52, 2.4, 0.2, 0.62, top)
	emblem(o, -1.52, 2.4, 0.2, 0.62, top)
	if top then
		o.cyl(3.08, 0.14, 0, 2.5, 0.0, GOLD)
		o.box(3.44, 0.1, 4.82, 0, 1.98, 0.6, GOLD)
	end
end

-- comprimento total de cada veículo (com o canhão), para o modelo do Blender sair do mesmo tamanho
local LONG = { willys = 4.9, markv = 8.0, t34 = 9.2, m48 = 10.0 }

function V.build(parent: Instance, id: string, k: number?, lv: number?): Model
	local m = Instance.new("Model")
	m.Name = "Blindado_" .. id
	B.root(m)
	local v = AR.VEHICLE_BY_ID[id]
	local col = Color3.fromHex(v and v.color or "#56603e")
	local s = k or 1
	local l = lv or 1
	-- modelo do Blender (veiculo_<id>, dourado no nível máximo), quando enviado; senão as peças
	-- (no Blender a frente fica em -Y, que vira +Z aqui: gira meia volta para olhar para -Z)
	local name = "veiculo_" .. id .. (if l >= AR.WS_MAX then "_ouro" else "")
	local mesh = Models3D.place(name, CFrame.new(0, B.lift, 0) * CFrame.Angles(0, math.pi, 0), (LONG[id] or 8) * s)
	if mesh then
		for _, d in mesh:GetChildren() do
			d.Parent = m
		end
		mesh:Destroy()
	else
		local fn = BUILD[id]
		if fn then
			fn(m, kit(m, s), col, l)
		end
	end
	m.Parent = parent
	return m
end

-- tamanho aproximado (comprimento) para enquadrar a câmera
function V.len(id: string): number
	return ({ willys = 4.6, markv = 8.4, t34 = 7.6, m48 = 9.5 })[id] or 7
end

return V
