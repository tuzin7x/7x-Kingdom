-- 7x Kingdom — Salão dos Brasões (3D): ao sul dos trilhos, no canto oeste, um pavilhão de pedra clara com colunas,
-- telhado roxo com remates dourados e, na parede do fundo, um quadro gigante 4×4 de escudos coloridos (o Enigma dos
-- Brasões), com um escudo que se acende e apaga onde falta peça. Um arauto toca a corneta, estandartes balançam e um
-- escudo dourado gira no alto como cata-vento. Tocar abre o Enigma dos Brasões (QG 5). Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(-64, 0, 216)
P.HQ = 5
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local STONE, STONE2, GOLD, PURPLE, PURPLE2 = "#e8dfc8", "#cbbd9c", "#e2b33a", "#6a4a9a", "#4a2f78"
local SHIELD_COLS = { "#e8524a", "#3d8ee0", "#2fae5a", "#f2c94c" }
-- quadro 4×4 da parede (índice da cor; 0 = casa vazia)
local GRID = {
	{ 1, 2, 3, 4 },
	{ 3, 0, 1, 2 },
	{ 2, 1, 0, 3 },
	{ 4, 3, 2, 1 },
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

-- escudo: corpo, ponta em cunha, borda dourada e uma faixa (frente para -Z de cf)
local function shield(m: Model, cf: CFrame, s: number, col: string, trim: string): { BasePart }
	local parts = {}
	table.insert(parts, noShadow(B.part(m, Vector3.new(1.6, 1.3, 0.2) * s, cf * CFrame.new(0, 0.3 * s, 0), col, M.SmoothPlastic)))
	local tip = B.wedge(m, Vector3.new(0.2 * s, 0.8 * s, 0.8 * s), cf * CFrame.new(-0.4 * s, -0.75 * s, 0) * CFrame.Angles(0, math.pi / 2, math.pi), col, M.SmoothPlastic)
	tip.CastShadow = false
	table.insert(parts, tip)
	local tip2 = B.wedge(m, Vector3.new(0.2 * s, 0.8 * s, 0.8 * s), cf * CFrame.new(0.4 * s, -0.75 * s, 0) * CFrame.Angles(0, -math.pi / 2, math.pi), col, M.SmoothPlastic)
	tip2.CastShadow = false
	table.insert(parts, tip2)
	table.insert(parts, noShadow(B.part(m, Vector3.new(1.75, 0.15, 0.24) * s, cf * CFrame.new(0, 0.95 * s, 0), trim, M.Metal)))
	table.insert(parts, noShadow(B.part(m, Vector3.new(0.3, 1.6, 0.24) * s, cf * CFrame.new(0, 0.1 * s, -0.02), trim, M.Metal)))
	return parts
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "SalaoBrasoes"
	m:SetAttribute("Tap", "sudoku")
	local c = P.POS
	-- gramado, escadaria e piso de pedra
	B.box(m, 24, 0.3, 22, c.X, 0.02, c.Z, "#5f9a3e", M.Grass)
	B.box(m, 18, 0.6, 14, c.X, 0.3, c.Z, STONE2, M.Limestone)
	B.box(m, 16.4, 0.4, 12.4, c.X, 0.9, c.Z, STONE, M.Marble)
	for k = 0, 1 do
		B.box(m, 8, 0.3, 1.2, c.X, 0.3 + k * 0.3, c.Z + 7.6 - k * 0.6, STONE2, M.Limestone)
	end
	-- parede do fundo com o quadro gigante de escudos virado para a entrada (+Z)
	local wz = c.Z - 5.6
	B.box(m, 15, 7.4, 0.8, c.X, 1.3, wz, STONE, M.Limestone)
	B.box(m, 15.4, 0.5, 1.1, c.X, 8.7, wz, GOLD, M.Metal)
	local board = B.part(m, Vector3.new(9.6, 6.4, 0.3), CFrame.new(c.X, 4.6, wz + 0.5), PURPLE2, M.Fabric)
	board.CastShadow = false
	noShadow(B.part(m, Vector3.new(10, 6.8, 0.2), CFrame.new(c.X, 4.6, wz + 0.42), GOLD, M.Metal))
	local face = CFrame.Angles(0, math.pi, 0) -- frente dos escudos para +Z
	for r = 1, 4 do
		for col = 1, 4 do
			local v = GRID[r][col]
			local x = c.X - 3.45 + (col - 1) * 2.3
			local y = 6.95 - (r - 1) * 1.55
			-- linhas grossas entre os blocos 2×2
			if v ~= 0 then
				shield(m, CFrame.new(x, y, wz + 0.75) * face, 0.72, SHIELD_COLS[v], GOLD)
			else
				local glow = noShadow(B.part(m, Vector3.new(1.2, 1.2, 0.12), CFrame.new(x, y, wz + 0.7), "#fff3a0", M.Neon))
				glow.Transparency = 0.3
				local base = glow.CFrame
				Anim.add(glow, function(t)
					local k = (math.sin(t * 2.4 + r) + 1) / 2
					return base * CFrame.new(0, 0, 0.05 * k)
				end)
			end
		end
	end
	noShadow(B.part(m, Vector3.new(0.18, 6.2, 0.2), CFrame.new(c.X, 4.6, wz + 0.72), GOLD, M.Metal))
	noShadow(B.part(m, Vector3.new(9.4, 0.18, 0.2), CFrame.new(c.X, 4.6, wz + 0.72), GOLD, M.Metal))
	-- colunas da frente e telhado roxo
	for _, x in { -7, -3.5, 3.5, 7 } do
		noShadow(B.cyl(m, 0.9, 7.2, c.X + x, 1.1, c.Z + 5, "#f4f1e6", M.Marble))
		B.box(m, 1.3, 0.4, 1.3, c.X + x, 8.2, c.Z + 5, GOLD, M.Metal)
		B.box(m, 1.3, 0.35, 1.3, c.X + x, 0.95, c.Z + 5, STONE2, M.Limestone)
	end
	for _, x in { -7, 7 } do
		noShadow(B.cyl(m, 0.9, 7.2, c.X + x, 1.1, c.Z - 0.5, "#f4f1e6", M.Marble))
		B.box(m, 1.3, 0.4, 1.3, c.X + x, 8.2, c.Z - 0.5, GOLD, M.Metal)
	end
	B.box(m, 16, 0.6, 12, c.X, 8.6, c.Z, STONE2, M.Limestone)
	B.roof(m, 16.4, 12.4, c.X, 9.2, c.Z, 3.6, STONE, PURPLE, 0, M.Slate, GOLD)
	-- escudo dourado girando no alto como cata-vento
	local vane = shield(m, CFrame.new(c.X, 14.6, c.Z), 0.9, GOLD, "#fff3c4")
	for _, p in vane do
		Anim.orbit(p, CFrame.new(c.X, 14.6, c.Z), 0.8)
	end
	noShadow(B.cyl(m, 0.25, 2, c.X, 12.6, c.Z, GOLD, M.Metal))
	-- estandartes roxos pendurados entre as colunas
	for _, x in { -5.25, 5.25 } do
		local ban = B.banner(m, CFrame.new(c.X + x, 7.6, c.Z + 5.1), 2.2, 3.4, PURPLE, GOLD)
		Anim.sway(ban, CFrame.new(c.X + x, 8.1, c.Z + 5.1), 0.08, 1.4)
	end
	-- arauto com corneta e dois visitantes olhando o quadro
	local hcf = CFrame.new(c.X + 4.5, 1.1, c.Z + 1) * CFrame.Angles(0, math.pi - 0.35, 0)
	local herald = B.soldier(m, hcf, PURPLE, true)
	-- corneta na boca (cabeça em proporção de adulto) segurada pelo braço direito dobrado
	for _, p in herald:GetChildren() do
		if p:IsA("BasePart") then
			local o = hcf:PointToObjectSpace(p.Position)
			if o.X > 0.3 and o.Y > 0.8 and o.Y < 1.8 then
				p:Destroy()
			end
		end
	end
	local sh, hd = hcf * Vector3.new(0.4, 1.74, 0), hcf * Vector3.new(0.1, 1.98, -0.55)
	B.part(m, Vector3.new(0.17, 0.17, (hd - sh).Magnitude + 0.08), CFrame.lookAt((sh + hd) / 2, hd), PURPLE, M.Fabric)
	noShadow(B.part(m, Vector3.new(0.15, 0.15, 0.15), CFrame.new(hd), "#f0c29c", M.SmoothPlastic, Enum.PartType.Ball))
	local horn = noShadow(B.part(m, Vector3.new(0.12, 0.12, 1.1), hcf * CFrame.new(0, 2.02, -0.77), GOLD, M.Metal))
	local bell = noShadow(B.part(m, Vector3.new(0.18, 0.42, 0.42), hcf * CFrame.new(0, 2.02, -1.35) * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Metal, Enum.PartType.Cylinder))
	local hp = hcf * CFrame.new(0, 2.02, -0.22)
	Anim.rock(horn, hp, 0.12, 2.2, 0)
	Anim.rock(bell, hp, 0.12, 2.2, 0)
	for i, x in { -2.5, -0.6 } do
		local kcf = CFrame.new(c.X + x, 1.1, c.Z - 1.5) * CFrame.Angles(0, if i == 1 then 0.2 else -0.2, 0)
		B.soldier(m, kcf, if i == 1 then "#e8524a" else "#2fae5a")
	end
	-- suportes com escudos na entrada
	for _, x in { -5.5, 5.5 } do
		B.box(m, 0.3, 1.8, 0.3, c.X + x, 0.3, c.Z + 9, "#5a3a1e", M.Wood)
		shield(m, CFrame.new(c.X + x, 2.6, c.Z + 9.2) * face, 1, if x < 0 then "#e8524a" else "#3d8ee0", GOLD)
	end
	B.lamp(m, c.X - 10, c.Z + 8)
	B.lamp(m, c.X + 10, c.Z + 8)
	sign(m, Vector3.new(c.X, 17, c.Z), "🛡️ Enigma dos Brasões", "#4a2f78", function()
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
