-- 7x Kingdom — Refinaria do Oleoduto (3D): ao sul dos trilhos, entre o Salão dos Brasões e o Salão do Bingo, um
-- pátio de areia com torre de petróleo de treliça (luz vermelha piscando no topo), um cavalo de bomba que sobe e
-- desce, dois tanques brancos com faixa laranja e uma rede de canos de vidro por onde o petróleo dourado corre do poço
-- até os tanques. Um volante de válvula gira, um operário aperta parafusos e barris ficam empilhados. Tocar abre o
-- Oleoduto do Reino (QG 6). Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(-31, 0, 216)
P.HQ = 6
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local SAND, STEEL, DARK, OIL, ORANGE, WHITE = "#e2c48a", "#9aa6b4", "#3a3f48", "#ffb52e", "#ec7a1c", "#f2f0ea"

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

-- cano reto entre dois pontos (mesma altura), com flanges nas pontas
local function pipe(m: Model, a: Vector3, b: Vector3, d: number, col: string, mat: Enum.Material?): BasePart
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt(mid, b) * CFrame.Angles(0, math.pi / 2, 0)
	local p = noShadow(B.cylH(m, d, len, cf, col, mat or M.Metal))
	for _, e in { a, b } do
		noShadow(B.part(m, Vector3.new(0.25, d + 0.3, d + 0.3), CFrame.lookAt(e, mid) * CFrame.Angles(0, math.pi / 2, 0), DARK, M.Metal, Enum.PartType.Cylinder))
	end
	return p
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "RefinariaOleoduto"
	m:SetAttribute("Tap", "pipe")
	local c = P.POS
	-- pátio de areia com borda de pedra
	B.box(m, 34, 0.3, 24, c.X, 0.02, c.Z, "#c9a870", M.Sand)
	B.box(m, 32, 0.2, 22, c.X, 0.3, c.Z, SAND, M.Sand)
	for _, z in { -11.2, 11.2 } do
		B.box(m, 34, 0.5, 0.6, c.X, 0.1, c.Z + z, "#8a7a62", M.Cobblestone)
	end

	-- torre de petróleo de treliça (fundo à esquerda)
	local tx, tz, th = c.X - 11, c.Z - 6, 15
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local bot = Vector3.new(tx + sx * 2.4, 0.5, tz + sz * 2.4)
			local top = Vector3.new(tx + sx * 0.5, 0.5 + th, tz + sz * 0.5)
			local leg = B.part(m, Vector3.new(0.35, 0.35, (top - bot).Magnitude), CFrame.lookAt((bot + top) / 2, top), "#c0392b", M.Metal)
			leg.CastShadow = false
		end
	end
	for k = 1, 5 do
		local y = 0.5 + k * th / 6
		local w = 2.4 - (2.4 - 0.5) * (k / 6)
		for _, z in { -w, w } do
			noShadow(B.part(m, Vector3.new(2 * w, 0.2, 0.2), CFrame.new(tx, y, tz + z), if k % 2 == 0 then "#c0392b" else WHITE, M.Metal))
		end
		for _, x in { -w, w } do
			noShadow(B.part(m, Vector3.new(0.2, 0.2, 2 * w), CFrame.new(tx + x, y, tz), if k % 2 == 0 then "#c0392b" else WHITE, M.Metal))
		end
	end
	B.box(m, 2, 0.4, 2, tx, 0.5 + th, tz, DARK, M.Metal)
	local beacon = noShadow(B.ball(m, 0.8, tx, 1.3 + th, tz, "#ff3a2a", M.Neon))
	local bcf = beacon.CFrame
	Anim.add(beacon, function(t)
		-- pisca: some para dentro do topo e volta
		return if math.sin(t * 4) > 0 then bcf else bcf - Vector3.new(0, 0.9, 0)
	end)
	-- casinha da torre
	B.box(m, 5, 2.6, 4, tx, 0.5, tz + 4.6, "#6a7a8a", M.DiamondPlate)
	B.box(m, 5.4, 0.3, 4.4, tx, 3.1, tz + 4.6, DARK, M.Metal)
	noShadow(B.part(m, Vector3.new(1.4, 1, 0.1), CFrame.new(tx + 1, 1.9, tz + 6.62), "#ffe9a8", M.Neon))

	-- cavalo de bomba (frente à esquerda): a viga sobe e desce, a manivela gira
	local px, pz = c.X - 7, c.Z + 5
	B.box(m, 9, 0.5, 2.4, px, 0.5, pz, DARK, M.Concrete)
	for _, z in { -0.7, 0.7 } do
		noShadow(B.part(m, Vector3.new(0.35, 4.4, 0.35), CFrame.new(px, 2.9, pz + z) * CFrame.Angles(z * 0.25, 0, 0.18), "#2c7ab8", M.Metal))
		noShadow(B.part(m, Vector3.new(0.35, 4.4, 0.35), CFrame.new(px, 2.9, pz + z) * CFrame.Angles(z * 0.25, 0, -0.18), "#2c7ab8", M.Metal))
	end
	local pivot = CFrame.new(px, 5.2, pz)
	local beam = B.part(m, Vector3.new(8, 0.6, 0.6), pivot, ORANGE, M.Metal)
	local head = B.wedge(m, Vector3.new(0.7, 1.8, 1.4), pivot * CFrame.new(-4.4, -0.3, 0) * CFrame.Angles(0, -math.pi / 2, 0), ORANGE, M.Metal)
	local head2 = noShadow(B.part(m, Vector3.new(0.7, 1.8, 0.7), pivot * CFrame.new(-3.75, -0.3, 0), ORANGE, M.Metal))
	local rod = noShadow(B.part(m, Vector3.new(0.12, 4.4, 0.12), pivot * CFrame.new(-4.6, -2.6, 0), DARK, M.Metal))
	for _, p in { beam, head, head2, rod } do
		Anim.rock(p, pivot, 0.22, 1.6, 0)
	end
	-- manivela com contrapeso girando no eixo Z
	local crank = CFrame.new(px + 3.4, 1.9, pz)
	B.box(m, 1, 1.6, 1.6, px + 3.4, 0.5, pz, DARK, M.Metal)
	for _, z in { -1.05, 1.05 } do
		local w = noShadow(B.part(m, Vector3.new(1.4, 2.6, 0.3), crank * CFrame.new(0, -0.7, z), "#2c7ab8", M.Metal))
		local off = crank:ToObjectSpace(w.CFrame)
		Anim.add(w, function(t)
			return crank * CFrame.Angles(0, 0, t * 1.6) * off
		end)
	end
	-- cabeça do poço com válvulas
	B.box(m, 1, 1, 1, px - 4.6, 0.5, pz, DARK, M.Metal)
	noShadow(B.cyl(m, 0.6, 1.2, px - 4.6, 1.5, pz, "#c0392b", M.Metal))

	-- tanques brancos com faixa laranja (fundo à direita)
	for i, x in { 4, 11 } do
		local d = if i == 1 then 6.4 else 5.4
		local h = if i == 1 then 6.4 else 5.2
		B.cyl(m, d, h, c.X + x, 0.5, c.Z - 6, WHITE, M.SmoothPlastic)
		noShadow(B.cyl(m, d + 0.08, 0.9, c.X + x, 0.5 + h * 0.55, c.Z - 6, ORANGE, M.SmoothPlastic))
		noShadow(B.cyl(m, d * 0.8, 0.45, c.X + x, 0.5 + h, c.Z - 6, "#e0ded6", M.SmoothPlastic))
		noShadow(B.cyl(m, d * 0.5, 0.35, c.X + x, 0.95 + h, c.Z - 6, "#d0cec6", M.SmoothPlastic))
		-- escadinha na lateral (dois trilhos finos)
		for _, o in { -0.25, 0.25 } do
			noShadow(B.part(m, Vector3.new(0.1, h, 0.1), CFrame.new(c.X + x + d / 2 * 0.72, 0.5 + h / 2, c.Z - 6 + d / 2 * 0.72) * CFrame.Angles(0, math.pi / 4, 0) * CFrame.new(o, 0, 0), STEEL, M.Metal))
		end
	end

	-- rede de canos: do poço até os tanques, um trecho de vidro mostra o petróleo correndo
	local y = 1.35
	local route = {
		Vector3.new(px - 4.6, y, pz),
		Vector3.new(px - 4.6, y, pz + 4.4),
		Vector3.new(c.X + 1, y, pz + 4.4),
		Vector3.new(c.X + 1, y, c.Z - 1),
		Vector3.new(c.X + 4, y, c.Z - 1),
		Vector3.new(c.X + 4, y, c.Z - 2.6),
	}
	for k = 1, #route - 1 do
		local glass = k == 2 or k == 3
		local p = pipe(m, route[k], route[k + 1], 0.9, if glass then "#bfe6ff" else STEEL, if glass then M.Glass else M.Metal)
		if glass then
			p.Transparency = 0.55
		end
	end
	-- ramal até o segundo tanque e cotovelos
	pipe(m, Vector3.new(c.X + 4, y, c.Z - 1), Vector3.new(c.X + 11, y, c.Z - 1), 0.9, STEEL)
	pipe(m, Vector3.new(c.X + 11, y, c.Z - 1), Vector3.new(c.X + 11, y, c.Z - 3.2), 0.9, STEEL)
	for _, v in route do
		noShadow(B.ball(m, 1.15, v.X, v.Y, v.Z, DARK, M.Metal))
	end
	-- suportes dos canos
	for k = 1, #route - 1 do
		local a, b = route[k], route[k + 1]
		local n = math.max(1, math.floor((b - a).Magnitude / 4))
		for j = 1, n do
			local q = a:Lerp(b, j / (n + 1))
			B.box(m, 0.3, 0.9, 0.9, q.X, 0.5, q.Z, "#7a5a3a", M.Wood)
		end
	end
	-- gotas de petróleo correndo pelo trecho de vidro (poço → tanque)
	local lens, total = {}, 0
	for k = 1, #route - 1 do
		lens[k] = (route[k + 1] - route[k]).Magnitude
		total += lens[k]
	end
	local function at(dist: number): Vector3
		dist = dist % total
		for k = 1, #route - 1 do
			if dist <= lens[k] then
				return route[k]:Lerp(route[k + 1], dist / lens[k])
			end
			dist -= lens[k]
		end
		return route[#route]
	end
	for i = 1, 9 do
		local drop = noShadow(B.ball(m, 0.55, route[1].X, y, route[1].Z, "#ff8a10", M.Neon))
		local lift = Vector3.new(0, drop.Position.Y - y, 0)
		Anim.add(drop, function(t)
			return CFrame.new(at(t * 3.2 + i * total / 9) + lift)
		end)
	end

	-- volante gigante da válvula (vermelho, girando devagar)
	local vcf = CFrame.new(c.X + 1, 3.2, pz + 4.4) * CFrame.Angles(0, math.pi / 2, 0)
	B.box(m, 0.4, 1.9, 0.4, c.X + 1, 1.35, pz + 4.4, DARK, M.Metal)
	local wheelParts = {}
	table.insert(wheelParts, noShadow(B.part(m, Vector3.new(0.3, 0.6, 0.6), vcf, "#c0392b", M.Metal, Enum.PartType.Cylinder)))
	for k = 0, 3 do
		table.insert(wheelParts, noShadow(B.part(m, Vector3.new(0.18, 2.4, 0.18), vcf * CFrame.Angles(k * math.pi / 4, 0, 0), "#c0392b", M.Metal)))
	end
	for k = 0, 7 do
		local a = k * math.pi / 4
		table.insert(wheelParts, noShadow(B.part(m, Vector3.new(0.22, 0.26, 1.0), vcf * CFrame.Angles(a, 0, 0) * CFrame.new(0, 1.2, 0), "#e8524a", M.Metal)))
	end
	for _, p in wheelParts do
		local off = vcf:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t)
			return vcf * CFrame.Angles(t * 0.9, 0, 0) * off
		end)
	end

	-- operários de macacão laranja: um aperta o volante, outro confere o manômetro
	local w1 = CFrame.new(c.X + 2.6, 0.5, pz + 4.4) * CFrame.Angles(0, math.pi / 2, 0)
	B.soldier(m, w1, ORANGE)
	local wrench = noShadow(B.part(m, Vector3.new(0.2, 1.2, 0.2), w1 * CFrame.new(0.5, 2, -0.6), STEEL, M.Metal))
	Anim.rock(wrench, w1 * CFrame.new(0.5, 1.6, -0.6), 0.5, 3, 0)
	B.soldier(m, CFrame.new(c.X + 6.5, 0.5, c.Z + 1.5) * CFrame.Angles(0, math.pi * 0.8, 0), "#2c7ab8")
	noShadow(B.part(m, Vector3.new(0.15, 1.1, 1.1), CFrame.new(c.X + 5.6, 2.2, c.Z - 0.45) * CFrame.Angles(0, math.pi / 2, 0), WHITE, M.SmoothPlastic, Enum.PartType.Cylinder))
	B.box(m, 0.2, 1.5, 0.2, c.X + 5.6, 0.5, c.Z - 0.6, DARK, M.Metal)
	local needle = noShadow(B.part(m, Vector3.new(0.06, 0.45, 0.06), CFrame.new(c.X + 5.6, 2.35, c.Z - 0.3), "#c0392b", M.SmoothPlastic))
	Anim.rock(needle, CFrame.new(c.X + 5.6, 2.2, c.Z - 0.3) * CFrame.Angles(0, math.pi / 2, 0), 0.6, 1.3, 0)

	-- barris empilhados (frente à direita)
	local cols = { "#c0392b", "#2c7ab8", "#2a2a2a", "#e0a526", "#2fae5a" }
	local k = 0
	for row = 0, 1 do
		for i = 0, 2 - row do
			k += 1
			local bx = c.X + 9 + i * 1.5 + row * 0.75
			local by = 0.5 + row * 1.9
			noShadow(B.cyl(m, 1.3, 1.8, bx, by, c.Z + 7, cols[(k % #cols) + 1], M.Metal))
			noShadow(B.cyl(m, 1.36, 0.15, bx, by + 1.2, c.Z + 7, DARK, M.Metal))
		end
	end
	noShadow(B.cyl(m, 1.3, 1.8, c.X + 14, 0.5, c.Z + 4.5, "#e0a526", M.Metal))
	B.lamp(m, c.X - 15, c.Z + 9.5)
	B.lamp(m, c.X + 15, c.Z + 9.5)
	-- placa do pátio
	B.box(m, 0.3, 2.4, 0.3, c.X - 1.6, 0.5, c.Z + 10.4, "#5a3a1e", M.Wood)
	B.box(m, 0.3, 2.4, 0.3, c.X + 1.6, 0.5, c.Z + 10.4, "#5a3a1e", M.Wood)
	B.box(m, 4.2, 1.4, 0.2, c.X, 2.2, c.Z + 10.45, "#2a1a0a", M.Wood)
	noShadow(B.part(m, Vector3.new(3.6, 0.3, 0.05), CFrame.new(c.X, 2.9, c.Z + 10.56), OIL, M.Neon))
	sign(m, Vector3.new(tx, th + 4, tz), "🛢️ Oleoduto do Reino", "#7a3a08", function()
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
