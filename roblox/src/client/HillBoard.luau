-- 7x Kingdom — Colina das Bandeiras (3D): a oeste da muralha, ao lado da Tenda dos Oficiais, uma colina de grama com
-- escadinha de madeira e, no alto, um painel gigante de madeira de 7 colunas e 6 fileiras com bandeirinhas vermelhas
-- e azuis. Uma bandeira cai sem parar pela coluna do meio, uma criança e um oficial torcem dos dois lados, mastros com
-- flâmulas e bandeirolas coloridas. Tocar abre as Bandeiras na Colina (QG 10). Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(-64, 0, 14)
P.HQ = 10
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local RED, BLUE, GOLD, WOOD, WOOD2 = "#e8524a", "#3d8ee0", "#e2b33a", "#a8743e", "#6e4422"
local COLS, ROWS, CELL = 7, 6, 1.25
local TOP = 3.1 -- altura do alto da colina
-- painel vermelho (1) e azul (2), fileira 1 = de baixo
local PATTERN = {
	{ 0, 2, 1, 1, 2, 0, 0 },
	{ 0, 0, 2, 1, 1, 0, 0 },
	{ 0, 0, 1, 2, 0, 0, 0 },
	{ 0, 0, 0, 1, 0, 0, 0 },
}

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

local function sign(m: Model, pos: Vector3, text: string, bg: string, cb: () -> ())
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(pos), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(190, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex(bg)
	btn.Text = text
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 20
	btn.TextColor3 = Color3.fromHex("#f3ecd6")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#ffd75a")
	st.Thickness = 1.5
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = btn
	btn.Parent = bb
	btn.Activated:Connect(cb)
	bb.Parent = anchor
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "ColinaBandeiras"
	m:SetAttribute("Tap", "hill")
	local c = P.POS
	-- gramado e colina (bola achatada meio enterrada) com topo plano
	B.box(m, 24, 0.3, 44, c.X, 0.02, c.Z, "#5f9a3e", M.Grass)
	-- colina em degraus redondos (3 camadas de grama, cada uma menor)
	local layers = { { 22, "#5f9e3c" }, { 18, "#67a842" }, { 14, "#6fae46" } }
	for k, ly in layers do
		local h = TOP / #layers
		local cyl = B.part(m, Vector3.new(h, ly[1], ly[1]), CFrame.new(c.X, (k - 0.5) * h, c.Z) * CFrame.Angles(0, 0, math.pi / 2), ly[2], M.Grass, Enum.PartType.Cylinder)
		cyl.CastShadow = k == #layers
	end
	-- flores na encosta
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		local col = ({ "#e8524a", "#f2c94c", "#f4f1e8", "#d86fb0" })[(k % 4) + 1]
		noShadow(B.ball(m, 0.6, c.X + math.cos(a) * 9.8, 1.2, c.Z + math.sin(a) * 9.8, col, M.SmoothPlastic))
	end
	-- escadinha de madeira subindo pelo leste
	for k = 0, 4 do
		B.box(m, 1.6, 0.4, 3, c.X + 11.6 - k * 1.2, k * 0.62, c.Z + 4, if k % 2 == 0 then WOOD else "#93693e", M.WoodPlanks)
	end
	-- painel gigante virado para o leste (para a muralha), um pouco girado para o sul
	local base = CFrame.new(c.X, TOP, c.Z) * CFrame.Angles(0, math.rad(-115), 0) -- -Z do quadro aponta para o leste, um pouco para o sul
	local W = COLS * CELL + 1.2
	local Hh = ROWS * CELL + 1.2
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	-- pés e moldura dourada
	for _, sx in { -1, 1 } do
		B.part(m, Vector3.new(0.7, Hh + 1.4, 0.9), at(sx * (W / 2 + 0.2), (Hh + 1.4) / 2, 0), WOOD2, M.Wood)
		B.part(m, Vector3.new(1.4, 0.5, 2.6), at(sx * (W / 2 + 0.2), 0.25, 0), WOOD2, M.Wood)
		noShadow(B.part(m, Vector3.new(0.9, 0.9, 0.9), at(sx * (W / 2 + 0.2), Hh + 1.6, 0), GOLD, M.Metal, Enum.PartType.Ball))
	end
	B.part(m, Vector3.new(W, Hh, 0.5), at(0, 1.1 + Hh / 2, 0), WOOD, M.Wood)
	noShadow(B.part(m, Vector3.new(W + 0.3, 0.3, 0.6), at(0, 1.1 + Hh, 0), GOLD, M.Metal))
	noShadow(B.part(m, Vector3.new(W + 0.3, 0.3, 0.6), at(0, 1.1, 0), GOLD, M.Metal))
	-- buracos e bandeiras
	local function cellCF(r: number, col: number, dz: number): CFrame
		local x = -W / 2 + 0.6 + (col - 0.5) * CELL
		local y = 1.1 + 0.6 + (r - 0.5) * CELL
		return at(x, y, dz) * CFrame.Angles(0, math.pi / 2, 0)
	end
	for r = 1, ROWS do
		for col = 1, COLS do
			noShadow(B.part(m, Vector3.new(0.1, 1, 1), cellCF(r, col, -0.27), "#3a2410", M.SmoothPlastic, Enum.PartType.Cylinder))
			local v = PATTERN[r] and PATTERN[r][col] or 0
			if v ~= 0 then
				noShadow(B.part(m, Vector3.new(0.3, 0.95, 0.95), cellCF(r, col, -0.3), if v == 1 then RED else BLUE, M.SmoothPlastic, Enum.PartType.Cylinder))
				noShadow(B.part(m, Vector3.new(0.1, 0.45, 0.45), cellCF(r, col, -0.46), "#ffffff", M.SmoothPlastic, Enum.PartType.Cylinder))
			end
		end
	end
	-- bandeira vermelha caindo sem parar pela coluna 4 até a fileira 5
	local fall = noShadow(B.part(m, Vector3.new(0.3, 0.95, 0.95), cellCF(ROWS + 1, 4, -0.3), RED, M.SmoothPlastic, Enum.PartType.Cylinder))
	local yTop, yEnd = ROWS + 1.4, 5
	Anim.add(fall, function(t)
		local k = (t * 0.45) % 1
		local rr
		if k < 0.4 then
			local q = k / 0.4
			rr = yTop - (yTop - yEnd) * q * q
		else
			rr = yEnd
		end
		return cellCF(rr, 4, -0.3)
	end)
	-- setas douradas em cima de cada coluna
	for col = 1, COLS do
		local x = -W / 2 + 0.6 + (col - 0.5) * CELL
		noShadow(B.wedge(m, Vector3.new(0.6, 0.5, 0.3), at(x, Hh + 1.75, -0.1) * CFrame.Angles(math.pi, 0, 0), "#ffcf5a", M.SmoothPlastic))
	end
	-- torcida: criança de vermelho com bandeira e oficial de azul, dos dois lados do painel
	local kidCF = at(-W / 2 - 0.9, 0.15, -1.2)
	B.soldier(m, kidCF, RED)
	local offCF = at(W / 2 + 0.9, 0.15, -1.2)
	B.soldier(m, offCF, "#24456e")
	for i, cf in { kidCF, offCF } do
		local pole = noShadow(B.part(m, Vector3.new(0.12, 2.6, 0.12), cf * CFrame.new(0.9, 3, 0), "#5a3a1e", M.Wood))
		local flag = noShadow(B.part(m, Vector3.new(0.06, 0.8, 1.2), cf * CFrame.new(0.9, 4, -0.6), if i == 1 then RED else BLUE, M.Fabric))
		local pv = cf * CFrame.new(0.9, 2.2, 0)
		Anim.rock(pole, pv, 0.35, 3 + i, i)
		Anim.rock(flag, pv, 0.35, 3 + i, i)
	end
	-- mastros com flâmulas nos cantos da colina
	local poles = { { -8, -13, RED }, { 8, -13, BLUE }, { -8, 13, BLUE }, { 8, 13, RED } }
	for _, pl in poles do
		B.flag(m, c.X + pl[1], 0.3, c.Z + pl[2], 7, pl[3])
	end
	-- bandeirolas entre os mastros do norte e do sul
	local SIG = { RED, "#f2c94c", BLUE, "#f4f1e8", "#2fae5a" }
	for _, side in { -13, 13 } do
		local a, b = Vector3.new(c.X - 8, 7, c.Z + side), Vector3.new(c.X + 8, 7, c.Z + side)
		for i = 1, 9 do
			local p = a:Lerp(b, i / 10) - Vector3.new(0, math.sin(i / 10 * math.pi) * 1.2, 0)
			local f = B.wedge(m, Vector3.new(0.05, 0.7, 0.55), CFrame.new(p) * CFrame.Angles(math.pi, 0, 0), SIG[(i % #SIG) + 1], M.Fabric)
			f.CastShadow = false
		end
	end
	-- placar de madeira ao pé da colina
	local sx, sz = c.X + 7, c.Z - 9
	B.box(m, 0.3, 2.4, 0.3, sx - 1.6, 0.3, sz, WOOD2, M.Wood)
	B.box(m, 0.3, 2.4, 0.3, sx + 1.6, 0.3, sz, WOOD2, M.Wood)
	B.box(m, 4, 1.6, 0.3, sx, 2.2, sz, "#2a3a2a", M.Slate)
	noShadow(B.box(m, 1, 0.8, 0.1, sx - 0.9, 2.6, sz + 0.2, RED, M.SmoothPlastic))
	noShadow(B.box(m, 1, 0.8, 0.1, sx + 0.9, 2.6, sz + 0.2, BLUE, M.SmoothPlastic))
	-- placa
	sign(m, Vector3.new(c.X, TOP + Hh + 5, c.Z), "🚩 Bandeiras na Colina", "#8a3a2a", function()
		if P.onTap then
			P.onTap()
		end
	end)
	m.Parent = parent
	return m
end

function P.update(parent: Instance?, hq: number?)
	local show = parent ~= nil and (hq or 0) >= P.HQ
	if show and not model then
		model = build(parent :: Instance)
	elseif not show and model then
		model:Destroy()
		model = nil
	end
end

return P
