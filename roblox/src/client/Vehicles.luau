-- 7x Kingdom — blindados da Oficina em 3D (Jipe Willys MB, Mark V, T-34, M48 Patton).
-- V.build(parent, id, k?, lv?) devolve um Model com frente para -Z e pivô no chão; k = escala.
-- Com nível 10 o veículo ganha detalhes dourados (faixas e estrela de honra).
local B = require(script.Parent:WaitForChild("Build3D"))
local AR = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Armory"))

local V = {}
local M = Enum.Material
local DARK = "#262624"
local STEEL = "#4a4d4f"

type Kit = any -- caixa, rampa, roda, cano, cilindro e disco já na escala do veículo

local function kit(m: Model, k: number): Kit
	local o = {} :: any
	-- caixa apoiada em y (base), com giro opcional no eixo X (rx, em graus) para placas inclinadas
	function o.box(sx: number, sy: number, sz: number, x: number, y: number, z: number, col: Color3 | string, mat: Enum.Material?, rx: number?)
		local cf = CFrame.new(x * k, (y + sy / 2) * k, z * k)
		if rx then
			cf *= CFrame.Angles(math.rad(rx), 0, 0)
		end
		return B.part(m, Vector3.new(sx, sy, sz) * k, cf, col, mat or M.Metal)
	end
	-- rampa: aresta alta atrás; rot = 180 vira a rampa para trás
	function o.wedge(sx: number, sy: number, sz: number, x: number, y: number, z: number, col: Color3 | string, rot: number?)
		local cf = CFrame.new(x * k, (y + sy / 2) * k, z * k) * CFrame.Angles(0, math.rad(rot or 0), 0)
		return B.part(m, Vector3.new(sx, sy, sz) * k, cf, col, M.Metal, Enum.PartType.Wedge)
	end
	-- roda com eixo ao longo de X (centro em y)
	function o.wheel(d: number, w: number, x: number, y: number, z: number, col: (Color3 | string)?)
		return B.cylH(m, d * k, w * k, CFrame.new(x * k, y * k, z * k), col or DARK, M.Metal)
	end
	-- cano ao longo de -Z começando em z (centro em y)
	function o.barrel(d: number, len: number, x: number, y: number, z: number, col: Color3 | string)
		return B.cylH(m, d * k, len * k, CFrame.new(x * k, y * k, (z - len / 2) * k) * CFrame.Angles(0, math.pi / 2, 0), col, M.Metal)
	end
	function o.cyl(d: number, h: number, x: number, y: number, z: number, col: Color3 | string, mat: Enum.Material?)
		return B.cyl(m, d * k, h * k, x * k, y * k, z * k, col, mat or M.Metal)
	end
	-- disco de frente para -Z (faróis, estepe), centro em y
	function o.disc(d: number, th: number, x: number, y: number, z: number, col: Color3 | string, mat: Enum.Material?)
		return B.cylH(m, d * k, th * k, CFrame.new(x * k, y * k, z * k) * CFrame.Angles(0, math.pi / 2, 0), col, mat or M.Metal)
	end
	return o
end

-- esteira de um lado: faixa de cima, faixa de baixo, rodas e paralamas
local function track(o: Kit, x: number, len: number, wheels: number, d: number, col: string, z0: number?)
	local zc = z0 or 0
	o.box(0.9, 0.35, len, x, 0, zc, DARK)
	o.box(0.9, 0.3, len - 0.6, x, d + 0.05, zc, DARK)
	local step = (len - d) / math.max(1, wheels - 1)
	for i = 0, wheels - 1 do
		o.wheel(d, 0.7, x, d / 2 + 0.08, zc - (len - d) / 2 + i * step, col)
		o.wheel(d * 0.45, 0.74, x, d / 2 + 0.08, zc - (len - d) / 2 + i * step, "#3a3a36")
	end
	o.wheel(d * 0.8, 0.8, x, d * 0.55, zc - len / 2 + 0.15, DARK)
	o.wheel(d * 0.8, 0.8, x, d * 0.55, zc + len / 2 - 0.15, DARK)
end

local function gold(o: Kit, y: number, w: number, z: number)
	o.box(w + 0.04, 0.12, 0.3, 0, y, z, "#e9b949", M.Neon)
end

local BUILD: { [string]: (Model, Kit, string, number) -> () } = {}

-- Jipe Willys MB: capô baixo, para-brisa rebatível, estepe atrás, antena
BUILD.willys = function(_m: Model, o: Kit, col: any, lv: number)
	o.box(2.3, 0.7, 4.2, 0, 0.75, 0, col)
	o.box(2.1, 0.55, 1.6, 0, 1.45, -1.2, col)
	o.box(1.5, 0.5, 0.12, 0, 1.15, -2.12, "#2f3428")
	for i = -3, 3 do
		o.box(0.07, 0.42, 0.06, i * 0.18, 1.2, -2.2, "#1f221c")
	end
	o.disc(0.32, 0.08, -0.62, 1.65, -2.2, "#f4f0d8", M.Neon)
	o.disc(0.32, 0.08, 0.62, 1.65, -2.2, "#f4f0d8", M.Neon)
	-- para-lamas
	for _, sx in { -1, 1 } do
		o.box(0.55, 0.12, 1.3, sx * 1.05, 1.55, -1.3, col)
		o.box(0.55, 0.12, 1.1, sx * 1.05, 1.55, 1.4, col)
	end
	-- estrela branca de identificação no capô
	o.box(0.5, 0.03, 0.5, 0, 2.0, -1.2, "#f2f2ea", M.SmoothPlastic)
	-- para-brisa
	o.box(2.1, 0.9, 0.08, 0, 2.0, -0.35, "#3a3f32")
	o.box(1.8, 0.7, 0.04, 0, 2.08, -0.36, "#9fb6c4", M.Glass)
	-- bancos e volante
	o.box(0.8, 0.5, 0.7, -0.5, 1.45, 0.4, "#3b3326", M.Fabric)
	o.box(0.8, 0.5, 0.7, 0.5, 1.45, 0.4, "#3b3326", M.Fabric)
	o.box(0.8, 0.8, 0.15, -0.5, 1.45, 0.8, "#3b3326", M.Fabric)
	o.box(0.8, 0.8, 0.15, 0.5, 1.45, 0.8, "#3b3326", M.Fabric)
	o.disc(0.5, 0.06, -0.5, 2.15, -0.1, "#1e1e1e")
	o.box(2.0, 0.5, 1.0, 0, 1.45, 1.5, "#4a4a3a", M.Fabric)
	-- estepe e galão atrás
	o.disc(1.05, 0.35, 0, 1.4, 2.28, DARK)
	o.disc(0.5, 0.38, 0, 1.4, 2.28, "#5a5e48")
	o.box(0.45, 0.6, 0.3, 0.8, 1.0, 2.2, "#3f4a2e")
	o.box(0.45, 0.6, 0.3, -0.8, 1.0, 2.2, "#3f4a2e")
	-- rodas
	for _, w in { { 1.15, -1.35 }, { -1.15, -1.35 }, { 1.15, 1.4 }, { -1.15, 1.4 } } do
		o.wheel(1.1, 0.45, w[1], 0.55, w[2])
		o.wheel(0.5, 0.48, w[1], 0.55, w[2], "#5a5e48")
	end
	-- antena
	o.cyl(0.05, 2.6, -1.0, 1.4, 1.9, "#2a2a2a")
	if lv >= AR.WS_MAX then
		gold(o, 1.42, 2.3, 0)
	end
end

-- Mark V: casco losango com a esteira contornando tudo, canhões nas laterais e cabine no alto
BUILD.markv = function(_m: Model, o: Kit, col: any, lv: number)
	for _, sx in { -1.45, 1.45 } do
		-- lateral losango: corpo, rampa da frente subindo e traseira
		o.box(0.8, 2.6, 5.4, sx, 0.2, 0.2, col)
		o.wedge(0.8, 1.6, 2.2, sx, 1.2, -3.5, col)
		o.wedge(0.8, 1.4, 1.2, sx, 0.2, -3.1, col, 180)
		o.box(0.82, 0.25, 7.6, sx, 2.8, -0.8, DARK)
		o.box(0.82, 0.25, 6.4, sx, 0.0, 0.0, DARK)
		for i = 0, 15 do
			o.box(0.86, 0.12, 0.1, sx, 2.94, -4.4 + i * 0.47, "#3a3a36")
		end
		for i = 0, 5 do
			o.wheel(0.3, 0.84, sx, 1.3, -2.2 + i * 0.9, "#7a6a4a")
		end
		-- casamata lateral com canhão de 6 libras
		local side = sx > 0 and 1 or -1
		o.box(0.8, 1.2, 1.6, sx + side * 0.75, 1.1, -0.4, col)
		o.wedge(0.8, 0.45, 1.6, sx + side * 0.75, 2.3, -0.4, col, side * 90)
		o.wheel(0.22, 1.4, sx + side * 1.75, 1.7, -0.4, STEEL)
	end
	-- casco entre as esteiras
	o.box(2.1, 2.0, 5.2, 0, 0.6, 0.3, col)
	-- cabine do condutor na frente e torre de observação
	o.box(1.9, 0.9, 1.3, 0, 2.6, -1.9, col)
	for i = -1, 1 do
		o.box(0.3, 0.12, 0.05, i * 0.5, 3.1, -2.56, "#14140f")
	end
	o.box(1.4, 0.7, 1.2, 0, 2.6, 1.5, col)
	-- trilhos e viga de desatolar no teto
	o.box(0.15, 0.25, 6.2, -0.9, 2.6, -0.2, "#3a3a36")
	o.box(0.15, 0.25, 6.2, 0.9, 2.6, -0.2, "#3a3a36")
	o.wheel(0.45, 2.8, 0, 3.1, 2.6, "#6a4a2a")
	-- escapamento
	o.cyl(0.25, 0.9, 0.6, 2.6, 2.3, "#3a332c")
	if lv >= AR.WS_MAX then
		gold(o, 2.62, 2.05, 0.4)
	end
end

-- T-34: placa frontal inclinada, torre baixa, cinco rodas grandes, tambores de combustível
BUILD.t34 = function(_m: Model, o: Kit, col: any, lv: number)
	track(o, -1.45, 6.8, 5, 1.25, "#45503a")
	track(o, 1.45, 6.8, 5, 1.25, "#45503a")
	o.box(2.0, 1.0, 6.0, 0, 0.5, 0.2, col)
	o.box(3.6, 0.7, 4.4, 0, 1.45, 0.7, col)
	o.wedge(3.6, 0.7, 1.9, 0, 1.45, -2.45, col)
	o.wedge(3.6, 0.6, 1.1, 0, 1.45, 3.45, col, 180)
	o.box(3.6, 0.2, 7.4, 0, 1.35, 0, col)
	-- escotilha do motorista e metralhadora frontal
	o.box(0.7, 0.12, 0.5, -0.8, 1.7, -2.3, STEEL, nil, -18)
	o.barrel(0.12, 0.5, 0.8, 1.75, -2.6, DARK)
	-- torre
	o.box(2.5, 0.85, 2.6, 0, 2.15, -0.1, col)
	o.wedge(2.5, 0.85, 0.9, 0, 2.15, -1.85, col)
	o.box(2.1, 0.25, 2.2, 0, 3.0, 0.05, col)
	o.box(0.9, 0.6, 0.5, 0, 2.3, -2.3, col)
	o.barrel(0.28, 4.2, 0, 2.6, -2.5, STEEL)
	o.barrel(0.36, 0.5, 0, 2.6, -2.5, STEEL)
	-- escotilhas e alças
	o.cyl(0.9, 0.15, -0.4, 3.25, 0.3, STEEL)
	o.cyl(0.9, 0.15, 0.5, 3.25, 0.3, STEEL)
	for _, sx in { -1.27, 1.27 } do
		o.box(0.06, 0.06, 1.4, sx, 2.7, -0.1, "#2f2f2f")
	end
	-- tambores de combustível laterais e caixa de ferramentas
	for _, sx in { -1.55, 1.55 } do
		o.barrel(0.6, 1.2, sx, 1.95, 3.0, "#3e4a32")
	end
	o.box(1.0, 0.4, 0.5, -1.2, 1.55, -1.0, "#3d4630")
	-- número branco na torre
	o.box(0.04, 0.42, 0.7, 1.27, 2.35, 0.3, "#f2f2ea", M.SmoothPlastic)
	o.box(0.04, 0.42, 0.7, -1.27, 2.35, 0.3, "#f2f2ea", M.SmoothPlastic)
	if lv >= AR.WS_MAX then
		gold(o, 2.95, 2.55, -0.1)
	end
end

-- M48 Patton: casco largo, torre arredondada, cano com evacuador, holofote e cúpula do comandante
BUILD.m48 = function(_m: Model, o: Kit, col: any, lv: number)
	track(o, -1.6, 7.0, 6, 1.0, "#4f5640")
	track(o, 1.6, 7.0, 6, 1.0, "#4f5640")
	for _, sx in { -1.6, 1.6 } do
		for i = 0, 2 do
			o.wheel(0.32, 0.5, sx, 1.08, -1.8 + i * 1.8, DARK)
		end
		-- para-lamas com caixas de equipamento
		o.box(1.1, 0.1, 7.4, sx * 1.05, 1.3, 0, col)
		o.box(0.8, 0.5, 1.4, sx * 1.15, 1.4, 1.6, "#4a5236")
	end
	o.box(2.4, 1.0, 6.2, 0, 0.45, 0, col)
	o.box(3.4, 0.6, 4.6, 0, 1.4, 0.5, col)
	o.wedge(3.4, 0.6, 1.7, 0, 1.4, -2.65, col)
	o.box(3.4, 0.5, 1.2, 0, 1.4, 3.3, col)
	-- grade do motor
	for i = 0, 6 do
		o.box(2.6, 0.06, 0.12, 0, 2.0, 1.5 + i * 0.3, "#2c2f26")
	end
	-- torre arredondada (cilindros empilhados) e frente em bico
	o.cyl(3.0, 0.75, 0, 2.0, 0.0, col)
	o.cyl(2.5, 0.35, 0, 2.75, 0.0, col)
	o.wedge(2.2, 0.75, 1.2, 0, 2.0, -1.75, col)
	o.box(2.0, 0.6, 0.7, 0, 2.0, 1.6, col)
	-- mantelete, cano e evacuador de fumaça
	o.box(1.1, 0.7, 0.4, 0, 2.05, -2.45, STEEL)
	o.barrel(0.26, 4.6, 0, 2.4, -2.6, STEEL)
	o.barrel(0.42, 0.7, 0, 2.4, -4.3, STEEL)
	o.barrel(0.34, 0.35, 0, 2.4, -7.1, STEEL)
	-- holofote acima do canhão
	o.box(0.8, 0.7, 0.6, 0, 2.95, -2.2, "#3a3f32")
	o.disc(0.55, 0.05, 0, 3.3, -2.52, "#f4f0d8", M.Neon)
	-- cúpula do comandante com metralhadora
	o.cyl(0.9, 0.45, 0.55, 3.1, 0.4, col)
	o.barrel(0.1, 0.9, 0.55, 3.35, -0.05, DARK)
	o.cyl(0.7, 0.15, -0.6, 3.1, 0.5, STEEL)
	o.cyl(0.05, 2.2, -0.9, 3.1, 1.1, "#2a2a2a")
	if lv >= AR.WS_MAX then
		gold(o, 2.76, 2.55, 0)
	end
end

function V.build(parent: Instance, id: string, k: number?, lv: number?): Model
	local m = Instance.new("Model")
	m.Name = "Blindado_" .. id
	B.root(m)
	local v = AR.VEHICLE_BY_ID[id]
	local col = Color3.fromHex(v and v.color or "#56603e")
	local fn = BUILD[id]
	if fn then
		fn(m, kit(m, k or 1), col :: any, lv or 1)
	end
	m.Parent = parent
	return m
end

-- tamanho aproximado (comprimento) para enquadrar a câmera
function V.len(id: string): number
	return ({ willys = 4.6, markv = 8.4, t34 = 7.6, m48 = 9.5 })[id] or 7
end

return V
