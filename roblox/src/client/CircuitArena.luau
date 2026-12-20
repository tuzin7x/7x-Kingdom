-- 7x Kingdom — Arena do Circuito (3D): no fim da fileira ao sul dos trilhos, depois da Praça das Damas. Um palco
-- redondo de pedra com degraus, três pódios coloridos com prêmios girando no ar (carta, dado e coroa), uma torre-placar
-- com um alvo gigante 🎯 que gira com um dardo cravado e um anel de lâmpadas que acendem em sequência, e o Baú do
-- Circuito num pedestal com a tampa abrindo e fechando e moedas pulando. Bandeirinhas nas três cores dos pódios e
-- holofotes. Tocar abre o Circuito do Dia (QG 4). Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(416, 0, 214)
P.HQ = 4
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local COLORS = { "#3a7ad8", "#a04ac8", "#e07a2a" }

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

local function sign(m: Model, pos: Vector3, text: string, bg: string, cb: () -> ())
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(pos), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 34)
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

-- gira e flutua um conjunto de peças em volta do próprio centro
local function spinFloat(parts: { BasePart }, center: Vector3, speed: number, amp: number, phase: number)
	local base = CFrame.new(center)
	for _, p in parts do
		local off = base:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t)
			return base * CFrame.new(0, math.sin(t * 1.6 + phase) * amp, 0) * CFrame.Angles(0, t * speed + phase, 0) * off
		end)
	end
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "ArenaDoCircuito"
	m:SetAttribute("Tap", "circuit")
	local c = P.POS
	B.box(m, 30, 0.3, 24, c.X, 0.02, c.Z, "#c8b890", M.Sandstone)
	-- palco redondo em dois degraus
	B.cyl(m, 20, 0.6, c.X, 0.3, c.Z, "#9a9080", M.Slate)
	B.cyl(m, 17, 0.6, c.X, 0.9, c.Z, "#d8ccb0", M.Marble)
	noShadow(B.cyl(m, 17.4, 0.14, c.X, 1.18, c.Z, "#c89a3a", M.Metal))
	local top = 1.5
	-- três pódios em triângulo (frente para o sul, onde fica a câmera)
	local spots = { Vector3.new(c.X - 5.2, 0, c.Z + 2.6), Vector3.new(c.X, 0, c.Z + 5), Vector3.new(c.X + 5.2, 0, c.Z + 2.6) }
	local heights = { 1.6, 2.4, 1.2 }
	for i, sp in spots do
		local h = heights[i]
		local col = COLORS[i]
		B.box(m, 3.2, h, 3.2, sp.X, top, sp.Z, col, M.SmoothPlastic)
		noShadow(B.box(m, 3.4, 0.2, 3.4, sp.X, top + h, sp.Z, "#f3ecd6", M.SmoothPlastic))
		noShadow(B.part(m, Vector3.new(0.1, 0.9, 0.9), CFrame.new(sp.X, top + h / 2, sp.Z + 1.62) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, 0), "#ffd75a", M.Neon, Enum.PartType.Cylinder))
		local y = top + h + 2.2
		local parts: { BasePart } = {}
		if i == 1 then
			-- carta de baralho com naipe
			table.insert(parts, B.part(m, Vector3.new(1.8, 2.5, 0.12), CFrame.new(sp.X, y, sp.Z), "#f8f4ea", M.SmoothPlastic))
			table.insert(parts, noShadow(B.part(m, Vector3.new(0.7, 0.7, 0.16), CFrame.new(sp.X, y, sp.Z) * CFrame.Angles(0, 0, math.pi / 4), "#d83a2a", M.SmoothPlastic)))
			table.insert(parts, noShadow(B.part(m, Vector3.new(1.9, 2.6, 0.08), CFrame.new(sp.X, y, sp.Z - 0.03), "#1a3a8a", M.SmoothPlastic)))
		elseif i == 2 then
			-- dado
			table.insert(parts, B.part(m, Vector3.new(1.8, 1.8, 1.8), CFrame.new(sp.X, y, sp.Z) * CFrame.Angles(0.6, 0, 0.6), "#f8f4ea", M.SmoothPlastic))
			local d = CFrame.new(sp.X, y, sp.Z) * CFrame.Angles(0.6, 0, 0.6)
			for _, o in { Vector3.new(0, 0, -0.92), Vector3.new(0.92, 0.45, 0.45), Vector3.new(0.92, -0.45, -0.45), Vector3.new(0, 0.92, 0) } do
				table.insert(parts, noShadow(B.part(m, Vector3.new(0.35, 0.35, 0.35), d * CFrame.new(o), "#1a1a1a", M.SmoothPlastic, Enum.PartType.Ball)))
			end
		else
			-- coroa dourada
			table.insert(parts, B.part(m, Vector3.new(0.6, 1.8, 1.8), CFrame.new(sp.X, y - 0.4, sp.Z) * CFrame.Angles(0, 0, math.pi / 2), "#e8b830", M.Metal, Enum.PartType.Cylinder))
			for k = 0, 4 do
				local a = k / 5 * math.pi * 2
				table.insert(parts, noShadow(B.wedge(m, Vector3.new(0.2, 0.8, 0.5), CFrame.new(sp.X + math.cos(a) * 0.78, y + 0.3, sp.Z + math.sin(a) * 0.78) * CFrame.Angles(0, -a + math.pi / 2, 0), "#e8b830", M.Metal)))
				table.insert(parts, noShadow(B.part(m, Vector3.new(0.28, 0.28, 0.28), CFrame.new(sp.X + math.cos(a) * 0.78, y + 0.8, sp.Z + math.sin(a) * 0.78), if k % 2 == 0 then "#d83a5a" else "#3ad8a0", M.Neon, Enum.PartType.Ball)))
			end
		end
		spinFloat(parts, Vector3.new(sp.X, y, sp.Z), 1.2, 0.3, i * 1.7)
	end
	-- torre-placar no fundo com o alvo
	local tx, tz = c.X, c.Z - 4.5
	B.box(m, 1.2, 9, 1.2, tx - 3.6, top, tz, "#4a4a52", M.Metal)
	B.box(m, 1.2, 9, 1.2, tx + 3.6, top, tz, "#4a4a52", M.Metal)
	B.box(m, 8.6, 7, 0.8, tx, top + 4, tz, "#1e2a3a", M.SmoothPlastic)
	noShadow(B.box(m, 9, 0.5, 1, tx, top + 11, tz, "#c89a3a", M.Metal))
	local tc = Vector3.new(tx, top + 7.5, tz + 0.5)
	local rings = { { 5.6, "#f3ecd6" }, { 4.6, "#d83a2a" }, { 3.6, "#f3ecd6" }, { 2.6, "#d83a2a" }, { 1.4, "#ffd75a" } }
	local target: { BasePart } = {}
	for k, r in rings do
		table.insert(target, noShadow(B.part(m, Vector3.new(0.2 + k * 0.04, r[1], r[1]), CFrame.new(tc + Vector3.new(0, 0, k * 0.04)) * CFrame.Angles(0, math.pi / 2, 0), r[2], if k == #rings then M.Neon else M.SmoothPlastic, Enum.PartType.Cylinder)))
	end
	-- dardo cravado
	local dart = CFrame.new(tc + Vector3.new(0.5, 0.4, 1.2)) * CFrame.Angles(0.3, -0.3, 0)
	table.insert(target, noShadow(B.part(m, Vector3.new(0.18, 0.18, 2.2), dart, "#6a4a2a", M.Wood)))
	table.insert(target, noShadow(B.wedge(m, Vector3.new(0.08, 0.6, 0.6), dart * CFrame.new(0, 0.25, 0.9), "#3a8ad8", M.SmoothPlastic)))
	table.insert(target, noShadow(B.wedge(m, Vector3.new(0.6, 0.08, 0.6), dart * CFrame.new(0.25, 0, 0.9), "#3a8ad8", M.SmoothPlastic)))
	local tb = CFrame.new(tc)
	for _, p in target do
		local off = tb:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t)
			return tb * CFrame.Angles(0, 0, t * 0.8) * off
		end)
	end
	-- anel de lâmpadas que "corre" em volta do alvo: cada lâmpada pula para a frente na sua vez
	local N = 16
	for k = 0, N - 1 do
		local a = k / N * math.pi * 2
		local pos = tc + Vector3.new(math.cos(a) * 3.6, math.sin(a) * 3.2, -0.1)
		local bulb = noShadow(B.part(m, Vector3.new(0.4, 0.4, 0.4), CFrame.new(pos), if k % 2 == 0 then "#ffd75a" else "#ff7a6a", M.Neon, Enum.PartType.Ball))
		local base = CFrame.new(pos)
		Anim.add(bulb, function(t)
			local u = (t * 6 - k) % N
			local lit = if u < 2 then 1 - u / 2 else 0
			return base * CFrame.new(0, 0, 0.25 + lit * 0.5)
		end)
	end
	-- três luzes do dia (uma por pódio) no placar, piscando em sequência
	for i = 1, 3 do
		local pos = Vector3.new(tx - 3 + (i - 1) * 3, top + 2.4, tz + 0.5)
		noShadow(B.part(m, Vector3.new(1.6, 1.2, 0.2), CFrame.new(pos), "#0e141e", M.SmoothPlastic))
		local lamp = noShadow(B.part(m, Vector3.new(0.9, 0.7, 0.1), CFrame.new(pos + Vector3.new(0, 0, 0.12)), COLORS[i], M.Neon))
		local base = CFrame.new(pos + Vector3.new(0, 0, 0.12))
		Anim.add(lamp, function(t)
			local u = (t * 0.8) % 4
			return if u >= i - 1 and u < 3.2 then base else base * CFrame.new(0, 0, -0.2)
		end)
	end
	-- Baú do Circuito num pedestal na frente
	local bx, bz = c.X, c.Z + 9.2
	B.box(m, 3, 1.4, 2.4, bx, 0.3, bz, "#8a7a62", M.Slate)
	local ctop = 1.7
	B.box(m, 2.2, 1.1, 1.5, bx, ctop, bz, "#8a4a1a", M.WoodPlanks)
	noShadow(B.box(m, 2.3, 0.18, 1.6, bx, ctop + 0.45, bz, "#e8b830", M.Metal))
	noShadow(B.box(m, 0.3, 1.12, 1.6, bx - 0.75, ctop, bz, "#e8b830", M.Metal))
	noShadow(B.box(m, 0.3, 1.12, 1.6, bx + 0.75, ctop, bz, "#e8b830", M.Metal))
	local glow = noShadow(B.box(m, 2, 0.1, 1.3, bx, ctop + 1.08, bz, "#ffe08a", M.Neon))
	local hinge = CFrame.new(bx, ctop + 1.1, bz - 0.75)
	local lid = B.part(m, Vector3.new(2.25, 0.5, 1.55), hinge * CFrame.new(0, 0.25, 0.775), "#9a5a22", M.WoodPlanks)
	local band = noShadow(B.part(m, Vector3.new(0.3, 0.55, 1.6), hinge * CFrame.new(0, 0.25, 0.775), "#e8b830", M.Metal))
	local lock = noShadow(B.part(m, Vector3.new(0.4, 0.45, 0.15), hinge * CFrame.new(0, 0, 1.58), "#ffd75a", M.Metal))
	for _, p in { lid, band, lock } do
		local off = hinge:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t)
			local u = t % 5
			local k = if u < 0.6 then u / 0.6 elseif u < 3 then 1 elseif u < 3.6 then 1 - (u - 3) / 0.6 else 0
			return hinge * CFrame.Angles(-k * 1.1, 0, 0) * off
		end)
	end
	local gb = glow.CFrame
	Anim.add(glow, function(t)
		local u = t % 5
		return if u > 0.3 and u < 3.3 then gb else gb * CFrame.new(0, -0.6, 0)
	end)
	-- moedas pulando do baú quando abre
	for k = 1, 5 do
		local coin = noShadow(B.part(m, Vector3.new(0.12, 0.55, 0.55), CFrame.new(bx, ctop + 0.6, bz), "#ffd75a", M.Neon, Enum.PartType.Cylinder))
		local a = k / 5 * math.pi * 2
		Anim.add(coin, function(t)
			local u = (t % 5) - 0.5 - k * 0.12
			if u < 0 or u > 1.4 then
				return CFrame.new(bx, ctop + 0.3, bz)
			end
			local h = 4.5 * u - 3.2 * u * u
			return CFrame.new(bx + math.cos(a) * u * 1.2, ctop + 0.9 + h, bz + math.sin(a) * u * 0.8) * CFrame.Angles(0, t * 6, 0)
		end)
	end
	-- bandeirinhas entre os mastros da torre e postes nos cantos
	local poles = { Vector3.new(c.X - 9, 0, c.Z + 7), Vector3.new(c.X - 3.6, 0, tz), Vector3.new(c.X + 3.6, 0, tz), Vector3.new(c.X + 9, 0, c.Z + 7) }
	B.box(m, 0.3, 7, 0.3, poles[1].X, 0.3, poles[1].Z, "#5a4a3a", M.Wood)
	B.box(m, 0.3, 7, 0.3, poles[4].X, 0.3, poles[4].Z, "#5a4a3a", M.Wood)
	local tops = { poles[1] + Vector3.new(0, 7.2, 0), poles[2] + Vector3.new(0, top + 9, 0), poles[3] + Vector3.new(0, top + 9, 0), poles[4] + Vector3.new(0, 7.2, 0) }
	for s = 1, 3 do
		local a, b = tops[s], tops[s + 1]
		for k = 1, 7 do
			local u = k / 8
			local p = a:Lerp(b, u) - Vector3.new(0, math.sin(u * math.pi) * 1.1, 0)
			local fl = noShadow(B.wedge(m, Vector3.new(0.06, 0.7, 0.55), CFrame.lookAt(p, p + (b - a).Unit:Cross(Vector3.yAxis)) * CFrame.Angles(math.pi, 0, 0), COLORS[(k % 3) + 1], M.Fabric))
			Anim.sway(fl, CFrame.new(p), 0.12, 2.2, k + s)
		end
	end
	-- holofotes
	for _, sx in { -12, 12 } do
		B.box(m, 0.5, 5, 0.5, c.X + sx, 0.3, c.Z - 7, "#3a3a40", M.Metal)
		local head = B.part(m, Vector3.new(1.4, 1, 1), CFrame.lookAt(Vector3.new(c.X + sx, 5.8, c.Z - 7), Vector3.new(c.X, 2, c.Z)), "#2a2a30", M.Metal)
		noShadow(B.part(m, Vector3.new(1.1, 0.8, 0.1), head.CFrame * CFrame.new(0, 0, -0.52), "#fff3c4", M.Neon))
	end
	B.lamp(m, c.X - 14, c.Z + 10)
	B.lamp(m, c.X + 14, c.Z + 10)
	sign(m, Vector3.new(c.X, 15, c.Z), "🎯 Circuito do Dia", "#2a4a8a", function()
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
