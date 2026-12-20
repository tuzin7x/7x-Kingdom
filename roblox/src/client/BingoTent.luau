-- 7x Kingdom — Salão do Bingo (3D): ao sul dos trilhos, uma tenda redonda listrada de verde e branco com bandeirola
-- no topo, globo de bingo girando com bolas coloridas pulando dentro, manivela, locutor de gravata-borboleta, painel
-- de números piscando, varal de bandeirinhas, balões e bancos. Tocar abre o Bingo do Quartel. Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(6, 0, 214)
P.HQ = 4
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local GREEN = "#2f8a4a"
local CREAM = "#f6efdc"
local GOLD = "#e9b949"
local BALLS = { "#3a8ad8", "#d8483a", "#e8a830", "#3aa85a", "#8a5ad8" }

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

-- locutor de colete vermelho, gravata-borboleta e chapéu-palheta (frente para -Z)
local function caller(parent: Instance, cf: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "Locutor"
	B.root(m, cf)
	local function bx(sx: number, sy: number, sz: number, x: number, y: number, z: number, col: string, mat: Enum.Material?)
		return B.part(m, Vector3.new(sx, sy, sz), cf * CFrame.new(x, y + sy / 2, z), col, mat or M.SmoothPlastic)
	end
	for _, x in { -0.3, 0.3 } do
		bx(0.45, 1.3, 0.45, x, 0, 0, "#2a2a32", M.Fabric)
	end
	bx(1.15, 1.8, 0.7, 0, 1.25, 0, "#f6f6f2", M.Fabric)
	bx(0.95, 1.3, 0.1, 0, 1.6, -0.36, "#c8322b", M.Fabric)
	bx(0.42, 0.16, 0.08, 0, 2.8, -0.38, "#1e1e22")
	for _, x in { -0.69, 0.69 } do
		bx(0.3, 1.35, 0.32, x, 1.55, 0, "#f6f6f2", M.Fabric)
	end
	-- cabeça em proporção de adulto, com rosto, bigode e chapéu-palheta
	local skin = "#e8b890"
	bx(0.22, 0.14, 0.22, 0, 3.03, 0, skin) -- pescoço
	local hc = cf * CFrame.new(0, 3.42, 0)
	B.part(m, Vector3.new(0.6, 0.6, 0.6), hc, skin, M.SmoothPlastic, Enum.PartType.Ball)
	for _, sx in { -1, 1 } do
		noShadow(B.part(m, Vector3.new(0.08, 0.08, 0.08), hc * CFrame.new(sx * 0.11, 0.03, -0.27), "#231f1c", M.SmoothPlastic, Enum.PartType.Ball))
		noShadow(B.part(m, Vector3.new(0.13, 0.03, 0.04), hc * CFrame.new(sx * 0.11, 0.11, -0.27), "#4a2a1a", M.SmoothPlastic)) -- sobrancelha
	end
	noShadow(B.part(m, Vector3.new(0.1, 0.14, 0.11), hc * CFrame.new(0, -0.07, -0.3), skin, M.SmoothPlastic)) -- nariz
	B.part(m, Vector3.new(0.38, 0.25, 0.35), hc * CFrame.new(0, -0.18, -0.1), skin, M.SmoothPlastic) -- queixo
	noShadow(B.part(m, Vector3.new(0.28, 0.06, 0.06), hc * CFrame.new(0, -0.16, -0.3), "#4a2a1a", M.SmoothPlastic)) -- bigode
	B.part(m, Vector3.new(0.07, 0.95, 0.95), hc * CFrame.new(0, 0.24, 0) * CFrame.Angles(0, 0, math.pi / 2), "#e8d08a", M.Fabric, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.3, 0.62, 0.62), hc * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, math.pi / 2), "#e8d08a", M.Fabric, Enum.PartType.Cylinder)
	noShadow(B.part(m, Vector3.new(0.09, 0.64, 0.64), hc * CFrame.new(0, 0.31, 0) * CFrame.Angles(0, 0, math.pi / 2), "#c8322b", M.Fabric, Enum.PartType.Cylinder))
	-- microfone na mão
	noShadow(B.part(m, Vector3.new(0.12, 0.6, 0.12), cf * CFrame.new(-0.7, 2.3, -0.4), "#2a2a2a", M.Metal))
	noShadow(B.part(m, Vector3.new(0.3, 0.3, 0.3), cf * CFrame.new(-0.7, 2.7, -0.4), "#9aa0a8", M.Metal, Enum.PartType.Ball))
	m.Parent = parent
	return m
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "SalaoDoBingo"
	m:SetAttribute("Tap", "bingo")
	local c = P.POS
	-- gramado aparado com piso de tábuas na frente
	B.part(m, Vector3.new(28, 0.3, 22), CFrame.new(c.X, 0.15, c.Z), "#7aa84a", M.Grass)
	B.part(m, Vector3.new(14, 0.4, 7), CFrame.new(c.X, 0.25, c.Z - 7.5), "#b8864a", M.WoodPlanks)
	-- tenda redonda: paredes em gomos listrados com entrada na frente (-Z)
	local tx, tz = c.X, c.Z + 3
	local R, Hw, Hr = 7, 4.2, 5.5
	local N = 16
	for i = 0, N - 1 do
		local a = (i + 0.5) / N * math.pi * 2
		local dir = Vector3.new(math.sin(a), 0, -math.cos(a))
		local front = math.abs(math.sin(a)) < 0.3 and dir.Z < 0
		local pos = Vector3.new(tx, 0, tz) + dir * R
		local w = 2 * math.pi * R / N * 1.04
		local col = i % 2 == 0 and GREEN or CREAM
		if not front then
			B.part(m, Vector3.new(w, Hw, 0.25), CFrame.lookAt(pos + Vector3.new(0, 0.3 + Hw / 2, 0), Vector3.new(tx, 0.3 + Hw / 2, tz)), col, M.Fabric)
		else
			-- abas da porta presas para os lados
			local flap = B.part(m, Vector3.new(w * 0.45, Hw, 0.2), CFrame.lookAt(pos + Vector3.new(0, 0.3 + Hw / 2, 0), Vector3.new(tx, 0.3 + Hw / 2, tz)) * CFrame.new((math.sin(a) > 0 and -1 or 1) * w * 0.32, 0, 0), col, M.Fabric)
			flap.CastShadow = false
		end
		-- franja da borda
		noShadow(B.part(m, Vector3.new(w, 0.7, 0.3), CFrame.lookAt(pos * Vector3.new(1, 0, 1) + dir * 0.35 + Vector3.new(0, 0.3 + Hw + 0.05, 0), Vector3.new(tx, 0.3 + Hw, tz)), i % 2 == 0 and GOLD or "#c8322b", M.Fabric))
		-- gomo do telhado (cunha: lado alto no centro)
		local rr = R + 0.6
		local mid = Vector3.new(tx, 0, tz) + dir * (rr / 2)
		local wcf = CFrame.lookAt(mid + Vector3.new(0, 0.3 + Hw + Hr / 2, 0), mid + dir + Vector3.new(0, 0.3 + Hw + Hr / 2, 0))
		B.wedge(m, Vector3.new(2 * math.pi * rr / N * 1.08, Hr, rr), wcf, col, M.Fabric)
	end
	-- interior escuro visto pela porta, com mesa de cartelas
	noShadow(B.cyl(m, R * 1.9, 0.1, tx, 0.31, tz, "#3a2a1a", M.WoodPlanks))
	B.cyl(m, R * 1.75, Hw - 0.2, tx, 0.35, tz + 0.8, "#2a1e14", M.Fabric)
	for k = -1, 1 do
		local lt = noShadow(B.ball(m, 0.5, tx + k * 2.2, Hw - 0.3, tz - R + 1.6, "#ffe9a8", M.Neon))
		B.lit(lt)
	end
	-- mastro com bandeirola e bola dourada no topo
	local top = 0.3 + Hw + Hr
	B.cyl(m, 0.3, 2.6, tx, top - 0.2, tz, "#6a4a2a", M.Wood)
	B.ball(m, 0.7, tx, top + 2.5, tz, GOLD, M.Metal)
	local pen = noShadow(B.part(m, Vector3.new(1.8, 0.9, 0.08), CFrame.new(tx + 0.95, top + 1.9, tz), "#c8322b", M.Fabric))
	Anim.sway(pen, CFrame.new(tx, top + 1.9, tz), 0.35, 1.6)
	-- globo de bingo na frente: gaiola girando com bolas pulando dentro
	local gx, gz = c.X - 4.2, c.Z - 7.5
	local gy = 3.1
	B.box(m, 2.6, 0.4, 1.8, gx, 0.45, gz, "#6a3a1a", M.Wood)
	for _, sx in { -1.15, 1.15 } do
		B.box(m, 0.25, gy - 0.6, 0.25, gx + sx, 0.85, gz, GOLD, M.Metal)
	end
	local axis = CFrame.new(gx, gy, gz)
	local cage = {}
	for _, sx in { -1.0, 1.0 } do
		table.insert(cage, B.part(m, Vector3.new(0.12, 2.2, 2.2), axis * CFrame.new(sx, 0, 0), GOLD, M.Metal, Enum.PartType.Cylinder))
	end
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		table.insert(cage, noShadow(B.part(m, Vector3.new(2.0, 0.08, 0.08), axis * CFrame.Angles(a, 0, 0) * CFrame.new(0, 1.05, 0), "#d8c070", M.Metal)))
	end
	for _, p in cage do
		local off = axis:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t: number)
			return axis * CFrame.Angles(t * 2.2, 0, 0) * off
		end)
	end
	for k, col in BALLS do
		local b = noShadow(B.ball(m, 0.38, gx, gy, gz, col, M.SmoothPlastic))
		Anim.add(b, function(t: number)
			local a = t * 2.2 + k * 1.3
			local bounce = math.abs(math.sin(t * 3.1 + k)) * 0.5
			return CFrame.new(gx + math.sin(t * 1.7 + k) * 0.55, gy - 0.6 + bounce, gz + math.cos(a) * 0.45)
		end)
	end
	-- manivela
	local crank = noShadow(B.box(m, 0.15, 0.9, 0.15, gx + 1.35, gy - 0.4, gz, "#2a2a2a", M.Metal))
	local knob = noShadow(B.ball(m, 0.3, gx + 1.35, gy - 0.85, gz, "#c8322b", M.SmoothPlastic))
	for _, p in { crank, knob } do
		local off = axis:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t: number)
			return axis * CFrame.Angles(t * 2.2, 0, 0) * off
		end)
	end
	-- bandeja com bolas sorteadas
	B.box(m, 2.2, 0.25, 0.7, gx, 0.85, gz - 1.3, "#6a3a1a", M.Wood)
	for k = 1, 4 do
		noShadow(B.ball(m, 0.4, gx - 0.9 + k * 0.4, 1.3, gz - 1.3, BALLS[k], M.SmoothPlastic))
	end
	caller(m, CFrame.new(gx + 2.6, 0.45, gz + 0.3) * CFrame.Angles(0, math.rad(-20), 0))
	-- painel de números piscando
	local px, pz = c.X + 5.2, c.Z - 8.5
	for _, sx in { -2.2, 2.2 } do
		B.box(m, 0.3, 3.4, 0.3, px + sx, 0.45, pz, "#5a3a1a", M.Wood)
	end
	B.box(m, 4.8, 2.6, 0.3, px, 2.6, pz, "#1e2a24", M.Wood)
	B.box(m, 5.0, 0.3, 0.4, px, 5.2, pz, GOLD, M.Metal)
	for k, cc in BALLS do
		noShadow(B.box(m, 0.7, 0.4, 0.08, px - 2.4 + k * 0.8, 4.65, pz - 0.18, cc, M.SmoothPlastic))
	end
	for r = 0, 3 do
		for col = 0, 4 do
			local lit = noShadow(B.box(m, 0.55, 0.38, 0.06, px - 1.6 + col * 0.8, 3.9 - r * 0.45, pz - 0.18, "#ffe08a", M.Neon))
			local seed = (r * 5 + col) * 0.73
			Anim.add(lit, function(t: number)
				local on = math.sin(t * 0.9 + seed * 3.1) > 0.1
				return CFrame.new(px - 1.6 + col * 0.8, on and (3.9 - r * 0.45 + 0.19) or -50, pz - 0.18)
			end)
			noShadow(B.box(m, 0.55, 0.38, 0.04, px - 1.6 + col * 0.8, 3.9 - r * 0.45, pz - 0.16, "#3a4a42", M.SmoothPlastic))
		end
	end
	-- postes com varal de bandeirinhas até o mastro
	for _, pp in { { c.X - 12, c.Z - 9 }, { c.X + 12, c.Z - 9 } } do
		B.cyl(m, 0.3, 6.5, pp[1], 0.3, pp[2], "#6a4a2a", M.Wood)
		local from = Vector3.new(pp[1], 6.6, pp[2])
		local to = Vector3.new(tx, top - 0.2, tz)
		local prev = from
		for k = 1, 10 do
			local f = k / 10
			local pt = from:Lerp(to, f) - Vector3.new(0, math.sin(f * math.pi) * 1.2, 0)
			local len = (pt - prev).Magnitude
			noShadow(B.part(m, Vector3.new(0.06, 0.06, len), CFrame.lookAt((pt + prev) / 2, pt), "#f6efdc", M.Fabric))
			prev = pt
		end
		for k = 1, 9 do
			local f = k / 10
			local pos = from:Lerp(to, f) - Vector3.new(0, math.sin(f * math.pi) * 1.2, 0)
			local flag = noShadow(B.wedge(m, Vector3.new(0.06, 0.6, 0.5), CFrame.lookAt(pos, pos + (to - from).Unit) * CFrame.Angles(0, math.pi / 2, math.pi), BALLS[(k % #BALLS) + 1], M.Fabric))
			Anim.sway(flag, CFrame.new(pos), 0.15, 2.2, k)
		end
		-- balões presos no poste
		for k = 0, 2 do
			local bl = noShadow(B.ball(m, 1.0, pp[1] + (k - 1) * 0.7, 7.6 + k * 0.4, pp[2] - 0.3, BALLS[(k + (pp[1] > c.X and 2 or 0)) % #BALLS + 1], M.SmoothPlastic))
			bl.Size = Vector3.new(1.0, 1.25, 1.0)
			Anim.bob(bl, 0.25, 1.4, k)
		end
	end
	-- bancos de madeira
	for _, bz in { c.Z - 3.5 } do
		for _, bxp in { c.X - 10.5, c.X + 10.5 } do
			B.box(m, 1.2, 0.25, 4, bxp, 1.0, bz, "#8a5a2a", M.Wood)
			for _, dz in { -1.6, 1.6 } do
				B.box(m, 0.9, 0.7, 0.25, bxp, 0.3, bz + dz, "#5a3a1a", M.Wood)
			end
		end
	end
	-- botão flutuante
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(tx, top + 4.5, tz), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "BingoSign"
	bb.Size = UDim2.fromOffset(140, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#1e6a3a")
	btn.Text = "🎱 Bingo"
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

-- monta na sua base quando o QG chega ao nível do Bingo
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
