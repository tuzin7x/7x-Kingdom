-- 7x Kingdom — Hipódromo (3D): a oeste da muralha, entre a horta e o campo de aeromodelos. Pista oval de terra com
-- cercas brancas, 5 cavalos com jóqueis coloridos galopando em volta (pernas e cabeça mexendo, uns ultrapassando os
-- outros), gramado central com lago e placar de números, portão de largada, poste de chegada com torre de foto,
-- arquibancada coberta com torcida pulando e bandeiras. Tocar abre o Grande Prêmio da Cavalaria. Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(-55, 0, 106)
P.HQ = 6
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local L = 16 -- reta
local R_IN, R_OUT = 10, 15 -- raios da pista
local SILKS = { "#d8483a", "#3a6ad8", "#e8a830", "#3aa85a", "#8a5ad8" }
local COATS = { "#6a3a1a", "#2a1a10", "#a86a3a", "#d8d0c0", "#4a2a18" }
local CROWD = { "#d8483a", "#3a8ad8", "#e8a830", "#3aa85a", "#8a5ad8", "#e86aa0", "#f4f2ea", "#2a2a32" }

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

-- ponto da pista oval (reta + meia-volta) no raio r, a distância d do início; devolve posição e direção
local function oval(c: Vector3, r: number, d: number): (Vector3, Vector3)
	local per = 2 * L + 2 * math.pi * r
	d = d % per
	local h = L / 2
	if d < L then
		return c + Vector3.new(-h + d, 0, r), Vector3.new(1, 0, 0)
	end
	d -= L
	local arc = math.pi * r
	if d < arc then
		local a = d / r -- de baixo (z+) para cima (z−) pela direita
		return c + Vector3.new(h + math.sin(a) * r, 0, math.cos(a) * r), Vector3.new(math.cos(a), 0, -math.sin(a))
	end
	d -= arc
	if d < L then
		return c + Vector3.new(h - d, 0, -r), Vector3.new(-1, 0, 0)
	end
	d -= L
	local a = d / r
	return c + Vector3.new(-h - math.sin(a) * r, 0, -math.cos(a) * r), Vector3.new(-math.cos(a), 0, math.sin(a))
end

-- cavalo com jóquei (frente para −Z), animado ao longo da pista
local function horse(m: Instance, c: Vector3, i: number)
	local r = R_IN + 0.9 + (i - 1) * 0.85
	local speed = 9.5 + ((i * 7) % 5) * 0.35
	local start = i * 3.1
	local wob = i * 1.7
	local function frame(t: number): CFrame
		local d = start + t * speed + math.sin(t * 0.4 + wob) * 3
		local pos, dir = oval(c, r, d)
		local cf = CFrame.lookAt(pos, pos + dir)
		return cf + Vector3.new(0, 0.3 + math.abs(math.sin(t * 7 + i)) * 0.18, 0)
	end
	local coat, silk = COATS[i], SILKS[i]
	local function add(size: Vector3, off: CFrame, col: string, mat: Enum.Material?, extra: ((number) -> CFrame)?, shape: Enum.PartType?)
		local p = noShadow(B.part(m, size, off, col, mat or M.SmoothPlastic, shape))
		Anim.add(p, function(t: number)
			return frame(t) * (if extra then off * extra(t) else off)
		end)
	end
	-- corpo, pescoço, cabeça, crina e cauda
	add(Vector3.new(1.0, 1.0, 2.4), CFrame.new(0, 1.7, 0), coat)
	add(Vector3.new(0.6, 1.3, 0.7), CFrame.new(0, 2.4, -1.25) * CFrame.Angles(-0.6, 0, 0), coat, nil, function(t)
		return CFrame.Angles(math.sin(t * 7 + i) * 0.12, 0, 0)
	end)
	add(Vector3.new(0.55, 0.55, 1.0), CFrame.new(0, 2.95, -1.85), coat, nil, function(t)
		return CFrame.new(0, math.sin(t * 7 + i) * 0.1, 0)
	end)
	add(Vector3.new(0.15, 0.7, 0.9), CFrame.new(0, 2.6, -1.1) * CFrame.Angles(-0.6, 0, 0), "#1a1410")
	add(Vector3.new(0.2, 0.9, 0.2), CFrame.new(0, 1.7, 1.35) * CFrame.Angles(0.7, 0, 0), "#1a1410", nil, function(t)
		return CFrame.Angles(math.sin(t * 9 + i) * 0.3, 0, 0)
	end)
	-- pernas em galope (giram no quadril)
	for _, lp in { { -0.32, -0.85, 0 }, { 0.32, -0.85, 1.2 }, { -0.32, 0.85, 2.4 }, { 0.32, 0.85, 3.6 } } do
		local hip = CFrame.new(lp[1], 1.3, lp[2])
		local ph = lp[3]
		add(Vector3.new(0.22, 1.1, 0.22), hip * CFrame.new(0, -0.55, 0), coat, nil, function(t)
			local a = math.sin(t * 14 + ph) * 0.6
			return CFrame.new(0, 0.55, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, -0.55, 0)
		end)
	end
	-- jóquei abaixado em proporção de adulto: camisa, cabeça com rosto e boné com as cores da raia
	add(Vector3.new(0.6, 0.8, 0.5), CFrame.new(0, 2.55, -0.3) * CFrame.Angles(-0.5, 0, 0), silk, M.Fabric)
	local hc = CFrame.new(0, 3.05, -0.62)
	add(Vector3.new(0.32, 0.32, 0.32), hc, "#f1c9a5", M.SmoothPlastic, nil, Enum.PartType.Ball)
	for _, sx in { -1, 1 } do
		add(Vector3.new(0.045, 0.045, 0.045), hc * CFrame.new(sx * 0.06, 0.01, -0.145), "#231f1c", M.SmoothPlastic, nil, Enum.PartType.Ball)
	end
	add(Vector3.new(0.05, 0.075, 0.06), hc * CFrame.new(0, -0.04, -0.16), "#f1c9a5")
	add(Vector3.new(0.34, 0.12, 0.36), hc * CFrame.new(0, 0.1, 0.01), silk, M.Fabric)
	add(Vector3.new(0.24, 0.03, 0.12), hc * CFrame.new(0, 0.06, -0.2), silk, M.Fabric)
	add(Vector3.new(0.2, 0.55, 0.22), CFrame.new(-0.36, 2.25, -0.2), "#f4f2ea", M.Fabric)
	add(Vector3.new(0.2, 0.55, 0.22), CFrame.new(0.36, 2.25, -0.2), "#f4f2ea", M.Fabric)
	add(Vector3.new(0.04, 0.5, 0.5), CFrame.new(0.52, 1.75, 0), "#f4f2ea", M.Fabric) -- número na manta
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Hipodromo"
	m:SetAttribute("Tap", "derby")
	local c = P.POS
	-- terreno: grama em volta
	B.box(m, 54, 0.3, 44, c.X, 0.02, c.Z + 1, "#5f9a3e", M.Grass)
	-- pista de terra: anel feito de faixas retas e fatias nas curvas
	local mid, w = (R_IN + R_OUT) / 2, R_OUT - R_IN
	for _, sz in { -1, 1 } do
		B.box(m, L + 0.4, 0.1, w, c.X, 0.32, c.Z + sz * mid, "#b8875a", M.Sand)
	end
	local N = 14
	for _, sx in { -1, 1 } do
		for k = 0, N - 1 do
			local a = (k + 0.5) / N * math.pi
			local x = c.X + sx * (L / 2 + math.sin(a) * mid)
			local z = c.Z + math.cos(a) * mid
			local rot = if sx > 0 then a - math.pi / 2 else -a - math.pi / 2
			B.part(m, Vector3.new(w, 0.1, mid * math.pi / N + 0.5), CFrame.new(x, 0.37, z) * CFrame.Angles(0, rot, 0), "#b8875a", M.Sand)
		end
	end
	-- gramado central e lago
	B.box(m, L, 0.12, 2 * R_IN, c.X, 0.32, c.Z, "#78b450", M.Grass)
	for _, sx in { -1, 1 } do
		noShadow(B.cyl(m, 2 * R_IN, 0.12, c.X + sx * L / 2, 0.32, c.Z, "#78b450", M.Grass))
	end
	local pond = noShadow(B.cyl(m, 6, 0.1, c.X - 6, 0.45, c.Z - 2, "#4a8ac0", M.Glass))
	pond.Transparency = 0.1
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		noShadow(B.ball(m, 0.7, c.X - 6 + math.cos(a) * 3.3, 0.5, c.Z - 2 + math.sin(a) * 3.3, if k % 2 == 0 then "#e86aa0" else "#ffd75a", M.SmoothPlastic))
	end
	-- cercas brancas (postes e corrimão) nas bordas interna e externa
	for _, rr in { R_IN - 0.2, R_OUT + 0.2 } do
		local per = 2 * L + 2 * math.pi * rr
		local n = math.floor(per / 2.6)
		for k = 0, n - 1 do
			local pos, dir = oval(c, rr, k / n * per)
			noShadow(B.box(m, 0.18, 1.0, 0.18, pos.X, 0.32, pos.Z, "#f6f6ee", M.Wood))
			noShadow(B.part(m, Vector3.new(0.12, 0.14, per / n + 0.1), CFrame.lookAt(pos + Vector3.new(0, 1.25, 0), pos + Vector3.new(0, 1.25, 0) + dir) * CFrame.new(0, 0, -per / n / 2), "#f6f6ee", M.Wood))
		end
	end
	-- placar de números no gramado
	local bx, bz = c.X + 5, c.Z - 3
	for _, dx in { -2.4, 2.4 } do
		B.box(m, 0.4, 4, 0.4, bx + dx, 0.3, bz, "#2a2a32", M.Metal)
	end
	B.box(m, 5.6, 2.6, 0.5, bx, 3.4, bz, "#1d2a1a", M.Metal)
	noShadow(B.box(m, 5.8, 0.25, 0.6, bx, 6.0, bz, "#c8a030", M.Metal))
	for k = 1, 5 do
		local lt = noShadow(B.box(m, 0.75, 0.75, 0.1, bx - 2.4 + (k - 1) * 1.2, 4.6, bz + 0.27, SILKS[k], M.Neon))
		local y = lt.Position.Y
		local x = lt.Position.X
		Anim.add(lt, function(t: number)
			local rank = (math.floor(t / 2) + k) % 5
			return CFrame.new(x, if rank == 0 then y + 0.2 else y, bz + 0.27)
		end)
		noShadow(B.box(m, 0.75, 0.6, 0.1, bx - 2.4 + (k - 1) * 1.2, 3.55, bz + 0.27, "#f6f0d0", M.Neon))
	end
	-- portão de largada na reta de trás
	local gz = c.Z - mid
	for k = 0, 5 do
		noShadow(B.box(m, 0.2, 2.6, w, c.X - 3 + k * 1.0, 0.35, gz, "#3a8a4a", M.Metal))
	end
	B.box(m, 5.6, 0.4, w + 0.4, c.X - 0.5, 2.95, gz, "#2f6a3a", M.Metal)
	-- poste de chegada e torre da foto na reta da frente
	local fx = c.X + 4
	B.cyl(m, 0.3, 4.2, fx, 0.3, c.Z + R_IN - 0.4, "#f6f6ee", M.Metal)
	noShadow(B.cyl(m, 1.2, 0.2, fx, 4.5, c.Z + R_IN - 0.4, "#d8483a", M.SmoothPlastic))
	B.box(m, 2.2, 5, 2.2, fx, 0.3, c.Z + R_OUT + 1.8, "#f4f2ea", M.Concrete)
	B.box(m, 2.6, 0.3, 2.6, fx, 5.3, c.Z + R_OUT + 1.8, "#2f6a3a", M.Metal)
	noShadow(B.box(m, 1.6, 0.8, 0.1, fx, 4.0, c.Z + R_OUT + 0.68, "#1d2a36", M.Glass))
	-- arquibancada coberta ao sul, com torcida pulando
	local sz0 = c.Z + R_OUT + 3.2
	local sx0 = c.X - 7
	local SW = 18
	for row = 0, 3 do
		B.box(m, SW, 0.6 + row * 0.7, 1.4, sx0, 0.3, sz0 + row * 1.4, "#c8c0b0", M.Concrete)
	end
	for _, dx in { -SW / 2 + 0.3, 0, SW / 2 - 0.3 } do
		B.box(m, 0.35, 6.2, 0.35, sx0 + dx, 0.3, sz0 + 5.0, "#2f6a3a", M.Metal)
	end
	local roof = B.part(m, Vector3.new(SW + 1, 0.3, 7.2), CFrame.new(sx0, 6.7, sz0 + 2.4) * CFrame.Angles(-0.12, 0, 0), "#2f6a3a", M.Metal)
	roof.Name = "Cobertura"
	for k = 0, 8 do
		noShadow(B.part(m, Vector3.new(SW / 9, 0.5, 0.08), CFrame.new(sx0 - SW / 2 + (k + 0.5) * SW / 9, 6.2, sz0 - 1.15), if k % 2 == 0 then "#f6f0e0" else "#d8483a", M.Fabric))
	end
	for k = 0, 3 do
		local fpx = sx0 - SW / 2 + 1 + k * (SW - 2) / 3
		B.cyl(m, 0.12, 2.0, fpx, 6.9, sz0 + 2.0, "#d8d8d8", M.Metal)
		local flag = noShadow(B.part(m, Vector3.new(1.2, 0.7, 0.06), CFrame.new(fpx + 0.6, 8.5, sz0 + 2.0), CROWD[k + 1], M.Fabric))
		Anim.sway(flag, CFrame.new(fpx, 8.5, sz0 + 2.0), 0.4, 2.0, k)
	end
	local HAIR = { "#2a1e16", "#5a3a22", "#c9a25a", "#1a1a1a", "#7a4a2a" }
	local n = 0
	for row = 0, 3 do
		for k = 0, 11 do
			if (k + row) % 3 ~= 1 then
				n += 1
				local x = sx0 - SW / 2 + 1 + k * (SW - 2) / 11
				local y = 0.9 + row * 0.7 + 0.3
				local z = sz0 + row * 1.4
				local col = CROWD[(n * 3) % #CROWD + 1]
				-- torcedor em proporção de adulto: tronco, cabeça com olhos, nariz e cabelo
				local skin = if n % 3 == 0 then "#8a5a3a" else "#f1c9a5"
				local ps: { BasePart } = {
					noShadow(B.box(m, 0.6, 0.95, 0.42, x, y, z, col, M.Fabric)),
					noShadow(B.ball(m, 0.34, x, y + 1.15, z, skin, M.SmoothPlastic)),
					noShadow(B.part(m, Vector3.new(0.37, 0.18, 0.37), CFrame.new(x, y + 1.25, z + 0.02), HAIR[n % #HAIR + 1], M.SmoothPlastic, Enum.PartType.Ball)),
					noShadow(B.part(m, Vector3.new(0.055, 0.075, 0.06), CFrame.new(x, y + 1.11, z - 0.17), skin, M.SmoothPlastic)),
				}
				for _, ex in { -0.06, 0.06 } do
					table.insert(ps, noShadow(B.ball(m, 0.045, x + ex, y + 1.165, z - 0.153, "#231f1c", M.SmoothPlastic)))
				end
				local amp, fq = 0.2 + (n % 3) * 0.06, 5 + (n % 4)
				for _, pt in ps do
					Anim.bob(pt, amp, fq, n)
				end
			end
		end
	end
	-- cavalos correndo
	for i = 1, 5 do
		horse(m, c, i)
	end
	-- botão flutuante
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(sx0, 10.5, sz0 + 2), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "DerbySign"
	bb.Size = UDim2.fromOffset(150, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#2f6a3a")
	btn.Text = "🏇 Hipódromo"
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
	btn.Activated:Connect(function()
		if P.onTap then
			P.onTap()
		end
	end)
	bb.Parent = anchor
	m.Parent = parent
	return m
end

-- monta na sua base quando o QG chega ao nível do Grande Prêmio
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
