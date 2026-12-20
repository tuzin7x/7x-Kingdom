-- 7x Kingdom — Horta da Vitória (3D): fora da muralha oeste, um quintal cercado com 6 canteiros de madeira.
-- Cada canteiro mostra o que o servidor diz: terra arada, brotinho, planta crescendo ou legume maduro (alface,
-- cenoura, batata, tomate no tutor, milho alto, abóbora gigante), com terra mais escura quando foi regado e um
-- brilho por cima quando dá para colher. Em volta: espantalho balançando, galpão de ferramentas, galinheiro com
-- galinhas ciscando, girassóis na cerca, hortelão andando com o regador e a placa do portão. Tocar abre a Horta.
-- Só visual: os tempos e o sorteio do legume de ouro ficam no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local G = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(-40, 0, 58) -- centro do quintal (no lugar de uma faixa de plantação)
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil
local beds: Model? = nil
local sign: TextButton? = nil
local lastS: any = nil
local lastKey = ""

-- centro de cada canteiro: ímpares na coluna leste (perto do portão), pares na oeste
function P.bedPos(i: number): Vector3
	local col = (i % 2 == 1) and 6 or -6
	local row = math.floor((i - 1) / 2)
	return P.POS + Vector3.new(col, 0, -8 + row * 11)
end

local SOIL, WET = "#6b4a2e", "#46301c"
local LEAF, LEAF2 = "#5aa040", "#3f7f2c"

-- 9 covas por canteiro (3 × 3)
local function spots(c: Vector3, f: (Vector3, number) -> ())
	local k = 0
	for a = -1, 1 do
		for b = -1, 1 do
			k += 1
			f(c + Vector3.new(a * 2.3, 0, b * 2.3), k)
		end
	end
end

local function sprout(m: Instance, p: Vector3, y: number)
	B.cyl(m, 0.14, 0.5, p.X, y, p.Z, LEAF2, M.Grass)
	B.part(m, Vector3.new(0.6, 0.1, 0.3), CFrame.new(p.X - 0.2, y + 0.5, p.Z) * CFrame.Angles(0, 0, 0.5), LEAF, M.Grass)
	B.part(m, Vector3.new(0.6, 0.1, 0.3), CFrame.new(p.X + 0.2, y + 0.5, p.Z) * CFrame.Angles(0, 0, -0.5), LEAF, M.Grass)
end

-- legume maduro de cada tipo
local RIPE: { [string]: (Instance, Vector3, number, number) -> () } = {
	alface = function(m, p, y)
		B.part(m, Vector3.new(1.9, 1.1, 1.9), CFrame.new(p.X, y + 0.45, p.Z), "#8fca4e", M.Grass, Enum.PartType.Ball)
		B.part(m, Vector3.new(1.2, 0.9, 1.2), CFrame.new(p.X, y + 0.75, p.Z), "#c6e887", M.Grass, Enum.PartType.Ball)
	end,
	cenoura = function(m, p, y)
		B.cyl(m, 0.7, 0.45, p.X, y - 0.1, p.Z, "#e8772a", M.SmoothPlastic)
		for k = 0, 2 do
			local a = k * 2.1
			B.part(m, Vector3.new(0.18, 1.3, 0.5), CFrame.new(p.X, y + 0.9, p.Z) * CFrame.Angles(0, a, 0) * CFrame.Angles(0.35, 0, 0), LEAF, M.Grass)
		end
	end,
	batata = function(m, p, y, k)
		B.part(m, Vector3.new(1.7, 1.2, 1.7), CFrame.new(p.X, y + 0.55, p.Z), LEAF2, M.Grass, Enum.PartType.Ball)
		if k % 2 == 1 then
			B.ball(m, 0.6, p.X + 0.8, y + 0.1, p.Z + 0.6, "#b88a55", M.Sand)
			B.ball(m, 0.5, p.X - 0.7, y + 0.08, p.Z + 0.7, "#a87a48", M.Sand)
		end
	end,
	tomate = function(m, p, y, k)
		B.cyl(m, 0.16, 3, p.X + 0.5, y, p.Z, "#9a7a4a", M.Wood)
		B.part(m, Vector3.new(1.4, 1.9, 1.4), CFrame.new(p.X, y + 1.5, p.Z), LEAF, M.Grass, Enum.PartType.Ball)
		for j = 0, 2 do
			local a = j * 2.1 + k
			B.ball(m, 0.5, p.X + math.cos(a) * 0.62, y + 1.1 + j * 0.45, p.Z + math.sin(a) * 0.62, "#e0342a", M.SmoothPlastic)
		end
	end,
	milho = function(m, p, y, k)
		B.cyl(m, 0.3, 4.6, p.X, y, p.Z, "#6c9a3a", M.Grass)
		for j = 0, 1 do
			local a = j * math.pi + k
			B.part(m, Vector3.new(0.12, 0.35, 2), CFrame.new(p.X, y + 2 + j * 0.9, p.Z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -0.9) * CFrame.Angles(-0.5, 0, 0), LEAF, M.Grass)
		end
		B.part(m, Vector3.new(0.5, 1.2, 0.5), CFrame.new(p.X + 0.3, y + 2.9, p.Z) * CFrame.Angles(0, 0, -0.35), "#f2c83a", M.SmoothPlastic)
		B.part(m, Vector3.new(0.6, 0.7, 0.6), CFrame.new(p.X, y + 4.9, p.Z), "#d8b860", M.Grass, Enum.PartType.Ball)
	end,
	abobora = function(m, p, y, k)
		if k % 2 == 0 then
			-- folhas de rama entre as abóboras
			B.part(m, Vector3.new(1.4, 0.2, 1.4), CFrame.new(p.X, y + 0.15, p.Z) * CFrame.Angles(0, k, 0), LEAF2, M.Grass)
			return
		end
		B.part(m, Vector3.new(2.3, 1.7, 2.3), CFrame.new(p.X, y + 0.75, p.Z), "#e8812a", M.SmoothPlastic, Enum.PartType.Ball)
		B.part(m, Vector3.new(2.5, 1.3, 1.1), CFrame.new(p.X, y + 0.75, p.Z), "#d8701e", M.SmoothPlastic, Enum.PartType.Ball)
		B.cyl(m, 0.25, 0.5, p.X, y + 1.5, p.Z, "#5a6a2a", M.Wood)
	end,
}

local function growing(m: Instance, id: string, p: Vector3, y: number, k: number)
	if id == "milho" then
		B.cyl(m, 0.24, 2.4, p.X, y, p.Z, "#7aa844", M.Grass)
		B.part(m, Vector3.new(0.12, 0.3, 1.4), CFrame.new(p.X, y + 1.4, p.Z) * CFrame.Angles(0, k, 0) * CFrame.new(0, 0, -0.6) * CFrame.Angles(-0.5, 0, 0), LEAF, M.Grass)
	elseif id == "tomate" then
		B.cyl(m, 0.16, 3, p.X + 0.5, y, p.Z, "#9a7a4a", M.Wood)
		B.part(m, Vector3.new(1, 1.3, 1), CFrame.new(p.X, y + 0.8, p.Z), LEAF, M.Grass, Enum.PartType.Ball)
	elseif id == "abobora" then
		B.part(m, Vector3.new(1.3, 0.2, 1.3), CFrame.new(p.X, y + 0.15, p.Z) * CFrame.Angles(0, k, 0), LEAF2, M.Grass)
		if k % 3 == 1 then
			B.ball(m, 0.8, p.X + 0.3, y + 0.35, p.Z, "#9ab84a", M.SmoothPlastic)
		end
	else
		B.part(m, Vector3.new(1.1, 0.8, 1.1), CFrame.new(p.X, y + 0.35, p.Z), LEAF, M.Grass, Enum.PartType.Ball)
	end
end

-- um canteiro: moldura de tábuas, terra e o que estiver plantado
local function bed(m: Instance, i: number, s: any, open: boolean)
	local c = P.bedPos(i)
	local W = 8
	for _, d in { -1, 1 } do
		B.box(m, W + 0.6, 0.9, 0.5, c.X, 0, c.Z + d * W / 2, "#8a6238", M.WoodPlanks)
		B.box(m, 0.5, 0.9, W, c.X + d * W / 2, 0, c.Z, "#7a5430", M.WoodPlanks)
	end
	for _, d in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		B.box(m, 0.7, 1.15, 0.7, c.X + d[1] * W / 2, 0, c.Z + d[2] * W / 2, "#5a3c20", M.Wood)
	end
	local y = 0.8
	if not open then
		-- canteiro fechado: mato e uma plaquinha
		B.box(m, W - 0.4, 0.75, W - 0.4, c.X, 0.05, c.Z, "#6f9040", M.Grass)
		local r = 0
		spots(c, function(p, k)
			r = (r * 7 + k * 13) % 17
			B.part(m, Vector3.new(0.5, 0.6 + (r % 4) * 0.2, 0.2), CFrame.new(p.X + (r % 3 - 1) * 0.5, y + 0.3, p.Z) * CFrame.Angles(0, r, 0.2), "#8aa84a", M.Grass)
		end)
		B.cyl(m, 0.25, 2.2, c.X, y, c.Z, "#6a4a28", M.Wood)
		B.box(m, 2, 1.1, 0.2, c.X, y + 1.5, c.Z, "#a04a32", M.WoodPlanks)
		return
	end
	local pl = G.gardenPlot(s, i)
	local stage = G.gardenStage(s, i)
	B.box(m, W - 0.4, 0.75, W - 0.4, c.X, 0.05, c.Z, (pl and pl.w) and WET or SOIL, M.Ground)
	-- sulcos
	for k = -1, 1 do
		B.box(m, W - 1.2, 0.12, 0.7, c.X, y, c.Z + k * 2.3, (pl and pl.w) and "#3a2614" or "#5a3c22", M.Ground)
	end
	if not pl then
		return
	end
	spots(c, function(p, k)
		if stage <= 1 then
			sprout(m, p, y)
		elseif stage == 2 then
			growing(m, pl.id, p, y, k)
		else
			local f = RIPE[pl.id]
			if f then
				f(m, p, y, k)
			end
		end
	end)
	if pl.w then
		-- poças brilhando onde foi regado
		local pd = B.part(m, Vector3.new(0.05, 2.2, 2.2), CFrame.new(c.X + 2.6, y + 0.1, c.Z - 2.6) * CFrame.Angles(0, 0, math.pi / 2), "#7fb0d8", M.Glass, Enum.PartType.Cylinder)
		pd.Transparency = 0.35
	end
	if stage == 3 then
		-- brilho de "pode colher"
		local sp = B.ball(m, 1, c.X, y + 6.2, c.Z, "#ffe066", M.Neon)
		sp.Transparency = 0.15
		Anim.bob(sp, 0.6, 2.2)
		local ring = B.part(m, Vector3.new(0.2, W + 1.4, W + 1.4), CFrame.new(c.X, 0.06, c.Z) * CFrame.Angles(0, 0, math.pi / 2), "#ffe066", M.Neon, Enum.PartType.Cylinder)
		ring.Transparency = 0.55
		ring.CastShadow = false
	end
end

local function chicken(parent: Instance, col: string): Model
	local m = Instance.new("Model")
	m.Name = "Galinha"
	B.root(m)
	B.part(m, Vector3.new(0.9, 0.8, 1.2), CFrame.new(0, 0.7, 0.1), col, M.SmoothPlastic, Enum.PartType.Ball)
	B.ball(m, 0.55, 0, 1.25, -0.45, col, M.SmoothPlastic)
	B.part(m, Vector3.new(0.18, 0.28, 0.3), CFrame.new(0, 1.58, -0.45), "#d22a22", M.SmoothPlastic)
	B.part(m, Vector3.new(0.14, 0.12, 0.3), CFrame.new(0, 1.22, -0.78), "#f0a020", M.SmoothPlastic)
	B.part(m, Vector3.new(0.5, 0.5, 0.2), CFrame.new(0, 1, 0.65) * CFrame.Angles(-0.4, 0, 0), col, M.SmoothPlastic)
	for _, x in { -0.2, 0.2 } do
		B.part(m, Vector3.new(0.08, 0.4, 0.08), CFrame.new(x, 0.2, 0.1), "#f0a020", M.SmoothPlastic)
	end
	m.Parent = parent
	return m
end

-- hortelão de chapéu de palha com regador (frente para -Z)
local function gardener(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Hortelao"
	B.root(m)
	for _, x in { -0.3, 0.3 } do
		B.box(m, 0.45, 1.3, 0.45, x, 0, 0, "#3a4a6a", M.Fabric)
	end
	B.box(m, 1.0, 1.4, 0.6, 0, 1.3, 0, "#b84a3a", M.Fabric)
	B.box(m, 1.05, 0.8, 0.65, 0, 1.5, 0, "#3a4a6a", M.Fabric) -- macacão
	-- cabeça em proporção de adulto, com rosto (olhos, nariz, queixo) e chapéu de palha
	local skin = "#e0b48a"
	B.box(m, 0.2, 0.14, 0.2, 0, 2.68, 0, skin, M.SmoothPlastic) -- pescoço
	B.ball(m, 0.56, 0, 3.08, 0, skin, M.SmoothPlastic)
	for _, sx in { -1, 1 } do
		B.ball(m, 0.075, sx * 0.1, 3.11, -0.25, "#231f1c", M.SmoothPlastic)
	end
	B.part(m, Vector3.new(0.09, 0.13, 0.1), CFrame.new(0, 3.01, -0.28), skin, M.SmoothPlastic) -- nariz
	B.part(m, Vector3.new(0.36, 0.23, 0.33), CFrame.new(0, 2.91, -0.09), skin, M.SmoothPlastic) -- queixo
	B.cyl(m, 1.05, 0.06, 0, 3.22, 0, "#e8cf7a", M.Fabric)
	B.cyl(m, 0.56, 0.3, 0, 3.22, 0, "#e8cf7a", M.Fabric)
	B.box(m, 0.3, 1.2, 0.32, -0.66, 1.5, 0, "#b84a3a", M.Fabric)
	B.box(m, 0.3, 1.1, 0.32, 0.66, 1.6, -0.2, "#b84a3a", M.Fabric, 0.3)
	-- regador
	B.cyl(m, 0.7, 0.8, 1, 1.1, -0.5, "#6f8fa8", M.Metal)
	B.part(m, Vector3.new(1, 0.15, 0.15), CFrame.new(1, 1.6, -1.1) * CFrame.Angles(0, math.pi / 2, -0.6), "#6f8fa8", M.Metal)
	m.Parent = parent
	return m
end

local function signButton(anchor: BasePart): TextButton
	local bb = Instance.new("BillboardGui")
	bb.Name = "GardenSign"
	bb.Size = UDim2.fromOffset(124, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#4f7f2a")
	btn.Text = "🥕 Horta"
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 20
	btn.TextColor3 = Color3.fromHex("#f3ecd6")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#f2efe6")
	st.Thickness = 1.5
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = btn
	btn.Parent = bb
	btn.Activated:Connect(function()
		if P.onTap then
			P.onTap()
		end
	end)
	bb.Parent = anchor
	return btn
end

-- parte fixa: chão, cerca, galpão, galinheiro, espantalho, girassóis, bichos
local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "HortaDaVitoria"
	m:SetAttribute("Tap", "garden")
	local c = P.POS
	local X0, X1, Z0, Z1 = c.X - 12, c.X + 12, c.Z - 22, c.Z + 22
	B.part(m, Vector3.new(26.4, 0.32, 46.4), CFrame.new(c.X, 0.17, c.Z), "#7a9a44", M.Grass)
	-- caminho de terra batida em cruz
	B.part(m, Vector3.new(3, 0.36, 40), CFrame.new(c.X, 0.2, c.Z + 2), "#b89a6a", M.Ground)
	B.part(m, Vector3.new(12, 0.36, 3), CFrame.new(c.X + 6, 0.2, c.Z + 0.5), "#b89a6a", M.Ground)
	-- cerca de estacas com portão no lado leste (virado para a muralha)
	local function fence(a: Vector3, b: Vector3)
		local d = b - a
		local n = math.max(1, math.floor(d.Magnitude / 2))
		for k = 0, n do
			local p = a + d * (k / n)
			B.box(m, 0.35, 1.8, 0.35, p.X, 0, p.Z, "#e8dcc0", M.Wood)
		end
		local mid = (a + b) / 2
		for _, h in { 0.6, 1.3 } do
			B.part(m, Vector3.new(0.15, 0.25, d.Magnitude), CFrame.lookAt(mid + Vector3.new(0, h, 0), b + Vector3.new(0, h, 0)), "#e8dcc0", M.Wood)
		end
	end
	local gz = c.Z + 0.5
	fence(Vector3.new(X0, 0, Z0), Vector3.new(X1, 0, Z0))
	fence(Vector3.new(X0, 0, Z1), Vector3.new(X1, 0, Z1))
	fence(Vector3.new(X0, 0, Z0), Vector3.new(X0, 0, Z1))
	fence(Vector3.new(X1, 0, Z0), Vector3.new(X1, 0, gz - 2))
	fence(Vector3.new(X1, 0, gz + 2), Vector3.new(X1, 0, Z1))
	-- arco do portão com placa
	for _, dz in { -2.1, 2.1 } do
		B.box(m, 0.5, 4.2, 0.5, X1, 0, gz + dz, "#7a5430", M.Wood)
	end
	B.box(m, 0.4, 0.4, 5, X1, 4.1, gz, "#7a5430", M.Wood)
	B.box(m, 0.25, 1.3, 3.8, X1 + 0.3, 2.6, gz, "#e8cf7a", M.WoodPlanks)
	B.ball(m, 0.9, X1 + 0.4, 4.6, gz, "#e8772a", M.SmoothPlastic)
	-- galpão de ferramentas (canto sudoeste)
	local sx, sz = c.X - 6, Z0 + 4.2
	B.box(m, 7, 4, 5.4, sx, 0.3, sz, "#a8623a", M.WoodPlanks)
	B.roof(m, 7.4, 6, sx, 4.3, sz, 2, "#a8623a", "#5a6a7a", math.pi / 2, M.Slate)
	B.box(m, 1.6, 2.8, 0.2, sx + 1.4, 0.3, sz + 2.75, "#6a3a20", M.WoodPlanks)
	B.box(m, 1.4, 1, 0.2, sx - 1.6, 1.8, sz + 2.75, "#cfe6f0", M.Glass)
	-- ferramentas encostadas: pá, enxada e carrinho de mão
	B.part(m, Vector3.new(0.15, 3, 0.15), CFrame.new(sx + 3.7, 1.6, sz + 1.5) * CFrame.Angles(0, 0, 0.18), "#8a6238", M.Wood)
	B.part(m, Vector3.new(0.6, 0.8, 0.1), CFrame.new(sx + 3.45, 0.4, sz + 1.5), "#8a96a0", M.Metal)
	B.part(m, Vector3.new(0.15, 3, 0.15), CFrame.new(sx + 3.7, 1.6, sz + 0.7) * CFrame.Angles(0, 0, 0.12), "#8a6238", M.Wood)
	B.part(m, Vector3.new(0.7, 0.15, 0.4), CFrame.new(sx + 3.9, 3.1, sz + 0.7), "#8a96a0", M.Metal)
	local wb = Vector3.new(c.X - 2, 0, Z0 + 3)
	B.part(m, Vector3.new(1.8, 0.8, 2.4), CFrame.new(wb.X, 1, wb.Z) * CFrame.Angles(0.1, 0, 0), "#3f6a8a", M.Metal)
	B.part(m, Vector3.new(1.4, 0.4, 1.8), CFrame.new(wb.X, 1.4, wb.Z), "#c86a2a", M.SmoothPlastic, Enum.PartType.Ball)
	B.cylH(m, 0.9, 0.3, CFrame.new(wb.X, 0.45, wb.Z - 1.4), "#2a2a2a")
	for _, dx in { -0.6, 0.6 } do
		B.part(m, Vector3.new(0.12, 0.12, 2.2), CFrame.new(wb.X + dx, 1.1, wb.Z + 1.9) * CFrame.Angles(0.25, 0, 0), "#8a6238", M.Wood)
	end
	-- galinheiro (canto sudeste) com galinhas
	local hx, hz = c.X + 7, Z0 + 4
	B.box(m, 4.4, 2.4, 3.4, hx, 1.2, hz, "#c94a3a", M.WoodPlanks)
	for _, d in { { -1.9, -1.4 }, { 1.9, -1.4 }, { -1.9, 1.4 }, { 1.9, 1.4 } } do
		B.box(m, 0.3, 1.3, 0.3, hx + d[1], 0, hz + d[2], "#6a3a20", M.Wood)
	end
	B.roof(m, 5, 4, hx, 3.6, hz, 1.4, "#c94a3a", "#7a5430", 0, M.WoodPlanks)
	B.box(m, 0.9, 1, 0.2, hx, 1.4, hz + 1.75, "#3a2214", M.Wood)
	B.part(m, Vector3.new(0.9, 0.12, 2), CFrame.new(hx, 0.8, hz + 2.6) * CFrame.Angles(0.55, 0, 0), "#8a6238", M.WoodPlanks)
	local loop = { Vector3.new(hx - 3, 0, hz + 3.5), Vector3.new(hx + 3, 0, hz + 4.5), Vector3.new(hx + 2, 0, hz + 7), Vector3.new(hx - 2.5, 0, hz + 6) }
	for k, col in { "#f4efe4", "#c8783a", "#f4efe4" } do
		Anim.path(chicken(m, col), loop, 1.6 + k * 0.2, 0.3, k * 4)
	end
	-- espantalho no meio do caminho
	local sc = Vector3.new(c.X, 0, c.Z + 6)
	B.cyl(m, 0.3, 5.6, sc.X, 0.3, sc.Z, "#7a5430", M.Wood)
	local arms = B.part(m, Vector3.new(4.6, 0.3, 0.3), CFrame.new(sc.X, 4, sc.Z), "#7a5430", M.Wood)
	local shirt = B.box(m, 1.6, 1.8, 0.8, sc.X, 2.9, sc.Z, "#3a6a9a", M.Fabric)
	local sleeve = B.part(m, Vector3.new(3.8, 0.6, 0.65), CFrame.new(sc.X, 4, sc.Z), "#3a6a9a", M.Fabric)
	local head = B.ball(m, 1.3, sc.X, 5.4, sc.Z, "#e8cf7a", M.Fabric)
	local hat = B.cyl(m, 2.2, 0.15, sc.X, 5.9, sc.Z, "#7a5a2a", M.Fabric)
	local crown = B.cyl(m, 1.1, 0.8, sc.X, 5.95, sc.Z, "#7a5a2a", M.Fabric)
	for _, pt in { arms, shirt, sleeve, head, hat, crown } do
		Anim.rock(pt, CFrame.new(sc.X, 0.3, sc.Z), 0.05, 1.3)
	end
	-- corvo pousado
	B.ball(m, 0.6, sc.X + 2, 4.45, sc.Z, "#1e1e24", M.SmoothPlastic)
	-- girassóis na cerca norte
	for k = 0, 6 do
		local x = X0 + 2 + k * 3.3
		local h = 4.5 + (k % 3) * 0.8
		B.cyl(m, 0.25, h, x, 0, Z1 - 1.2, "#5a8a2a", M.Grass)
		B.part(m, Vector3.new(0.9, 0.12, 0.5), CFrame.new(x + 0.4, h * 0.5, Z1 - 1.2) * CFrame.Angles(0, 0, -0.4), LEAF, M.Grass)
		local fp = Vector3.new(x, h + 0.4, Z1 - 1.4)
		-- disco virado para dentro da horta e um pouco para cima (eixo do cilindro = X local)
		local face = CFrame.lookAt(fp, fp + Vector3.new(0.35, 0.45, -1)) * CFrame.Angles(0, math.pi / 2, 0)
		local petal = B.part(m, Vector3.new(0.2, 2, 2), face, "#f6c21a", M.SmoothPlastic, Enum.PartType.Cylinder)
		local disc = B.part(m, Vector3.new(0.3, 1.05, 1.05), face * CFrame.new(0.08, 0, 0), "#5a3a1a", M.SmoothPlastic, Enum.PartType.Cylinder)
		for _, pt in { petal, disc } do
			Anim.sway(pt, CFrame.new(x, 0, Z1 - 1.2), 0.06, 0.9, k)
		end
	end
	-- barril de água da chuva e regador de reserva no portão
	B.cyl(m, 1.6, 2, X1 - 2, 0.3, gz + 4, "#7a5430", M.WoodPlanks)
	B.cyl(m, 1.4, 0.1, X1 - 2, 2.3, gz + 4, "#4a7aa0", M.Glass)
	B.cyl(m, 0.8, 0.9, X1 - 2, 0.3, gz - 3.8, "#6f8fa8", M.Metal)
	-- hortelão indo e voltando pelo caminho
	local gx = c.X + 2.3
	Anim.path(gardener(m), { Vector3.new(gx, 0, c.Z - 14), Vector3.new(gx, 0, c.Z + 17), Vector3.new(gx + 0.1, 0, c.Z + 17), Vector3.new(gx + 0.1, 0, c.Z - 14) }, 3, 0.3, 6)
	-- placa flutuante
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(c.X, 12, c.Z), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	sign = signButton(anchor)
	m.Parent = parent
	return m
end

local function keyOf(s: any): string
	local hq = G.castle(s)
	local t = { tostring(G.gardenRipe(s)) }
	for i = 1, #G.Garden.PLOTS do
		if hq < G.Garden.PLOTS[i] then
			table.insert(t, "L")
		else
			local pl = G.gardenPlot(s, i)
			table.insert(t, pl and (pl.id .. G.gardenStage(s, i) .. (pl.w and "w" or "")) or "-")
		end
	end
	return table.concat(t, "|")
end

local function refresh(s: any)
	if not model or not s then
		return
	end
	local key = keyOf(s)
	if key == lastKey and beds then
		return
	end
	lastKey = key
	if beds then
		beds:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "Canteiros"
	m:SetAttribute("Tap", "garden")
	local hq = G.castle(s)
	for i = 1, #G.Garden.PLOTS do
		bed(m, i, s, hq >= G.Garden.PLOTS[i])
	end
	m.Parent = model
	beds = m
	if sign then
		local ripe = G.gardenRipe(s)
		sign.Text = if ripe > 0 then string.format("🥕 Horta · 🧺 %d", ripe) else "🥕 Horta"
		local bb = sign.Parent
		if bb and bb:IsA("BillboardGui") then
			bb.Size = UDim2.fromOffset(if ripe > 0 then 160 else 124, 34)
		end
		sign.BackgroundColor3 = Color3.fromHex(if ripe > 0 then "#d08a1a" else "#4f7f2a")
	end
end

-- monta na base (só a sua, a partir do QG da horta); s = estado atual
function P.update(parent: Instance?, s: any?)
	local show = parent ~= nil and s ~= nil and G.castle(s) >= G.Garden.HQ
	if show and not model then
		model = build(parent :: Instance)
		lastKey = ""
		beds = nil
	elseif not show and model then
		model:Destroy()
		model = nil
		beds = nil
		sign = nil
	end
	lastS = if show then s else nil
	refresh(lastS)
end

-- chamado pelo relógio do cliente: troca o visual quando a planta cresce sem precisar de estado novo
function P.tick()
	refresh(lastS)
end

return P
