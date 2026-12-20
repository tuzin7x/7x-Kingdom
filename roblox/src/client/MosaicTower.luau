-- 7x Kingdom — Posto de Reconhecimento (3D): no fim da fileira ao sul dos trilhos, depois do Clube do Cerco. Um
-- painel gigante de 8×8 plaquinhas que viram (verde-oliva de um lado, areia do outro) e vão montando, uma de cada vez,
-- as fotos secretas: tanque, avião, navio. Ao lado, uma torre de observação de madeira com luneta girando e farol,
-- uma barraca de revelação com luz vermelha e fotos penduradas no varal balançando, uma mesa de análise com lupa
-- gigante e um avião de reconhecimento dando voltas lá em cima. Tocar abre o Mosaico Secreto (QG 7). Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(290, 0, 214)
P.HQ = 7
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local OLIVE, SAND, GOLD, WOOD = "#4a5a2a", "#e8d6a8", "#e2b33a", "#6a4220"
-- fotos que o painel monta, uma depois da outra
local PICS = {
	{ "...##...", "..####..", "..######", ".######.", "########", "#.#..#.#", ".######.", "........" },
	{ "...##...", "...##...", "########", "########", "...##...", "...##...", "..####..", "...##..." },
	{ "...#....", "...##...", "...###..", "...#....", "########", ".######.", "..####..", "........" },
}
local PERIOD = 7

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

local function on(k: number, r: number, c: number): boolean
	local pic = PICS[(k % #PICS) + 1]
	return string.sub(pic[r], c, c) == "#"
end

-- painel de plaquinhas que viram
local function mosaicWall(m: Model, cx: number, cz: number)
	local ts = 1.15
	local w = 8 * ts
	local y0 = 3.2
	-- moldura e pés
	B.box(m, w + 1.4, 0.6, 1.2, cx, 0.3, cz, WOOD, M.Wood)
	for _, x in { -w / 2 - 0.5, w / 2 + 0.5 } do
		B.box(m, 0.5, y0 + w + 0.6, 0.5, cx + x, 0.3, cz, "#4a3018", M.Wood)
		B.box(m, 0.4, 0.4, 3, cx + x, 0.3, cz - 1, "#4a3018", M.Wood)
	end
	B.box(m, w + 1.4, 0.5, 0.6, cx, y0 + w + 0.1, cz, "#4a3018", M.Wood)
	B.box(m, w + 1.4, 0.4, 0.6, cx, y0 - 0.5, cz, "#4a3018", M.Wood)
	noShadow(B.part(m, Vector3.new(w + 0.2, w + 0.2, 0.08), CFrame.new(cx, y0 + w / 2, cz - 0.25), "#2a2010", M.SmoothPlastic))
	-- faixa vermelha "secreto" no topo
	noShadow(B.part(m, Vector3.new(5, 0.9, 0.1), CFrame.new(cx, y0 + w + 1, cz + 0.32) * CFrame.Angles(0, 0, 0.06), "#c8302a", M.SmoothPlastic))
	for r = 1, 8 do
		for c = 1, 8 do
			local base = CFrame.new(cx - w / 2 + (c - 0.5) * ts, y0 + w - (r - 0.5) * ts, cz)
			local front = noShadow(B.part(m, Vector3.new(ts - 0.1, ts - 0.1, 0.06), base * CFrame.new(0, 0, 0.04), OLIVE, M.SmoothPlastic))
			local back = noShadow(B.part(m, Vector3.new(ts - 0.1, ts - 0.1, 0.06), base * CFrame.new(0, 0, -0.04), SAND, M.SmoothPlastic))
			local delay = (r + c) * 0.08
			local function angle(t: number): number
				local tt = t - delay
				local k = math.floor(tt / PERIOD)
				local frac = tt - k * PERIOD
				local a1 = if on(k, r, c) then 0 else math.pi
				local a0 = if on(k - 1, r, c) then 0 else math.pi
				if a0 == a1 or frac > 0.6 then
					return a1
				end
				local u = frac / 0.6
				u = u * u * (3 - 2 * u)
				return a0 + (a1 - a0) * u
			end
			for _, p in { front, back } do
				local off = base:ToObjectSpace(p.CFrame)
				Anim.add(p, function(t)
					return base * CFrame.Angles(0, angle(t), 0) * off
				end)
			end
		end
	end
end

-- torre de observação de madeira com luneta e farol
local function tower(m: Model, tx: number, tz: number)
	local h = 11
	for _, o in { { -1.6, -1.6 }, { 1.6, -1.6 }, { -1.6, 1.6 }, { 1.6, 1.6 } } do
		B.box(m, 0.45, h, 0.45, tx + o[1], 0.3, tz + o[2], WOOD, M.Wood)
	end
	for k = 1, 3 do
		local y = 0.3 + k * h / 4
		for _, s in { { 0, -1.6, 3.6, 0.25 }, { 0, 1.6, 3.6, 0.25 }, { -1.6, 0, 0.25, 3.6 }, { 1.6, 0, 0.25, 3.6 } } do
			B.box(m, s[3], 0.25, s[4], tx + s[1], y, tz + s[2], "#5a3818", M.Wood)
		end
	end
	-- escada
	for k = 0, 14 do
		noShadow(B.part(m, Vector3.new(0.9, 0.12, 0.12), CFrame.new(tx, 0.6 + k * 0.72, tz + 1.95), "#5a3818", M.Wood))
	end
	local top = 0.3 + h
	B.box(m, 4.6, 0.4, 4.6, tx, top, tz, "#5a3818", M.WoodPlanks)
	for _, s in { { 0, -2.2, 4.6, 0.15 }, { 0, 2.2, 4.6, 0.15 }, { -2.2, 0, 0.15, 4.6 }, { 2.2, 0, 0.15, 4.6 } } do
		B.box(m, s[3], 1, s[4], tx + s[1], top + 0.4, tz + s[2], WOOD, M.Wood)
	end
	for _, o in { { -2.1, -2.1 }, { 2.1, -2.1 }, { -2.1, 2.1 }, { 2.1, 2.1 } } do
		B.box(m, 0.25, 2.6, 0.25, tx + o[1], top + 0.4, tz + o[2], WOOD, M.Wood)
	end
	B.roof(m, 5, 5, tx, top + 3, tz, 1.6, "#6a4a2a", OLIVE, 0, M.Fabric, GOLD)
	-- vigia com luneta girando devagar
	local pivot = CFrame.new(tx, top + 0.4, tz)
	local spotter = B.soldier(m, CFrame.new(tx, top + 0.4, tz - 0.4), "#5a6a3a")
	for _, d in spotter:GetDescendants() do
		if d:IsA("BasePart") then
			Anim.sway(d, pivot, 0.9, 0.35, 0)
		end
	end
	-- luneta na altura do olho do vigia (cabeça em proporção de adulto)
	local scope = noShadow(B.cylH(m, 0.22, 1.5, CFrame.new(tx + 0.08, top + 2.6, tz - 1.4) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, 0.15), "#2a2a28", M.Metal))
	Anim.sway(scope, pivot, 0.9, 0.35, 0)
	local lens = noShadow(B.cylH(m, 0.27, 0.08, CFrame.new(tx + 0.08, top + 2.71, tz - 2.15) * CFrame.Angles(0, math.pi / 2, 0), "#9ad8ff", M.Glass))
	Anim.sway(lens, pivot, 0.9, 0.35, 0)
	-- farol piscando na ponta do telhado
	local bulb = noShadow(B.ball(m, 0.6, tx, top + 4.9, tz, "#ffd75a", M.Neon))
	local light = Instance.new("PointLight")
	light.Range = 12
	light.Color = Color3.fromHex("#ffd75a")
	light.Parent = bulb
	local cf0 = bulb.CFrame
	Anim.add(bulb, function(t)
		local on2 = (t * 1.2) % 1 < 0.5
		bulb.Transparency = if on2 then 0 else 0.7
		light.Enabled = on2
		return cf0
	end)
end

-- barraca de revelação com luz vermelha e varal de fotos
local function darkroom(m: Model, x: number, z: number)
	for _, o in { { -2.4, -2 }, { 2.4, -2 }, { -2.4, 2 }, { 2.4, 2 } } do
		B.box(m, 0.25, 3.2, 0.25, x + o[1], 0.3, z + o[2], "#3a3a36", M.Metal)
	end
	B.roof(m, 5.4, 4.6, x, 3.5, z, 1.6, "#2a2a24", "#3a2a22", 0, M.Fabric, "#c8302a")
	B.box(m, 5, 2.6, 0.15, x, 0.3, z - 2, "#2a2a24", M.Fabric)
	B.box(m, 3, 1, 1.4, x, 0.3, z - 1, "#4a4a44", M.Metal)
	for k = 0, 2 do
		noShadow(B.box(m, 0.8, 0.1, 1, x - 1 + k, 1.3, z - 1, "#c8302a", M.SmoothPlastic))
	end
	local red = noShadow(B.ball(m, 0.45, x, 3.1, z, "#ff3a2a", M.Neon))
	local light = Instance.new("PointLight")
	light.Range = 9
	light.Color = Color3.fromHex("#ff3a2a")
	light.Parent = red
	B.soldier(m, CFrame.new(x + 0.6, 0.3, z + 0.2) * CFrame.Angles(0, math.pi, 0), "#5a6a3a")
	-- varal até o painel
	local y = 2.6
	noShadow(B.part(m, Vector3.new(8, 0.05, 0.05), CFrame.new(x - 6.4, y, z + 2.1), "#3a2410", M.SmoothPlastic))
	B.box(m, 0.2, y, 0.2, x - 10.4, 0.3, z + 2.1, WOOD, M.Wood)
	for k = 0, 4 do
		local px = x - 9.6 + k * 1.6
		local pv = CFrame.new(px, y, z + 2.1)
		local card = noShadow(B.part(m, Vector3.new(0.9, 1.1, 0.04), pv * CFrame.new(0, -0.6, 0), "#fbf6e8", M.SmoothPlastic))
		local pic = noShadow(B.part(m, Vector3.new(0.7, 0.7, 0.05), pv * CFrame.new(0, -0.55, 0), if k % 2 == 0 then "#8a6a3a" else "#6a5a3a", M.SmoothPlastic))
		local pin = noShadow(B.part(m, Vector3.new(0.12, 0.25, 0.1), pv, "#c8a46a", M.Wood))
		local ph = k * 0.9
		for _, p in { card, pic, pin } do
			local off = pv:ToObjectSpace(p.CFrame)
			Anim.add(p, function(t)
				return pv * CFrame.Angles(math.sin(t * 1.6 + ph) * 0.18, 0, 0) * off
			end)
		end
	end
end

-- avião de reconhecimento dando voltas
local function plane(m: Model, cx: number, cz: number)
	local h, rad = 24, 16
	local parts: { { p: BasePart, off: CFrame, prop: boolean? } } = {}
	local function add(size: Vector3, off: CFrame, col: string, mat: Enum.Material?, shape: Enum.PartType?, prop: boolean?)
		local p = noShadow(B.part(m, size, CFrame.new(cx, h, cz) * off, col, mat, shape))
		table.insert(parts, { p = p, off = off, prop = prop })
	end
	add(Vector3.new(0.9, 0.8, 4), CFrame.new(), "#6a7a4a", M.SmoothPlastic)
	add(Vector3.new(6, 0.12, 1.1), CFrame.new(0, 0.55, -0.6), "#7a8a5a", M.SmoothPlastic)
	add(Vector3.new(6, 0.12, 1.1), CFrame.new(0, -0.35, -0.6), "#7a8a5a", M.SmoothPlastic)
	add(Vector3.new(2.2, 0.1, 0.7), CFrame.new(0, 0.1, 1.8), "#7a8a5a", M.SmoothPlastic)
	add(Vector3.new(0.1, 0.8, 0.7), CFrame.new(0, 0.5, 1.8), "#7a8a5a", M.SmoothPlastic)
	add(Vector3.new(0.5, 0.5, 0.3), CFrame.new(0, -0.5, -0.3), "#2a2a28", M.Metal)
	add(Vector3.new(0.4, 0.4, 0.2), CFrame.new(0, -0.5, -0.5), "#9ad8ff", M.Glass)
	add(Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0, -2.1), "#2a2a28", M.Metal)
	add(Vector3.new(2.4, 0.18, 0.06), CFrame.new(0, 0, -2.3), "#3a2410", M.Wood, nil, true)
	for _, x in { -1.6, 1.6 } do
		add(Vector3.new(0.6, 0.6, 0.06), CFrame.new(x, 0.62, -0.6) * CFrame.Angles(math.pi / 2, 0, 0), "#c8302a", M.SmoothPlastic, Enum.PartType.Cylinder)
	end
	local center = CFrame.new(cx, h, cz)
	for _, e in parts do
		Anim.add(e.p, function(t)
			local a = t * 0.35
			local cf = center * CFrame.Angles(0, a, 0) * CFrame.new(rad, math.sin(t * 0.8) * 0.8, 0) * CFrame.Angles(0, 0, 0.35)
			if e.prop then
				return cf * e.off * CFrame.Angles(0, 0, t * 25)
			end
			return cf * e.off
		end)
	end
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "PostoDeReconhecimento"
	m:SetAttribute("Tap", "mosaic")
	local c = P.POS
	B.box(m, 30, 0.3, 24, c.X, 0.02, c.Z, "#c8b890", M.Sandstone)
	-- caminho de cascalho até o painel
	B.box(m, 4, 0.06, 10, c.X - 2, 0.32, c.Z + 6, "#a89a7a", M.Pebble)
	mosaicWall(m, c.X - 2, c.Z - 4)
	tower(m, c.X + 10, c.Z - 5)
	darkroom(m, c.X - 10, c.Z + 3)
	-- mesa de análise com mapa, fotos e lupa gigante
	local dx, dz = c.X + 8, c.Z + 5
	B.box(m, 3.4, 1.2, 2, dx, 0.3, dz, WOOD, M.Wood)
	noShadow(B.part(m, Vector3.new(3, 0.05, 1.7), CFrame.new(dx, 1.53, dz), "#d8c89a", M.SmoothPlastic))
	for k = 0, 3 do
		noShadow(B.part(m, Vector3.new(0.6, 0.04, 0.7), CFrame.new(dx - 1 + k * 0.65, 1.57, dz + (k % 2) * 0.3 - 0.15) * CFrame.Angles(0, k * 0.3, 0), "#8a6a3a", M.SmoothPlastic))
	end
	B.soldier(m, CFrame.new(dx, 0.3, dz + 1.8) * CFrame.Angles(0, math.pi, 0), "#5a6a3a")
	local ring = noShadow(B.part(m, Vector3.new(0.25, 2.2, 2.2), CFrame.new(dx + 2.6, 2, dz - 0.4) * CFrame.Angles(0, 0.4, 0.2), GOLD, M.Metal, Enum.PartType.Cylinder))
	local glass = noShadow(B.part(m, Vector3.new(0.1, 1.8, 1.8), ring.CFrame, "#bfe8ff", M.Glass, Enum.PartType.Cylinder))
	glass.Transparency = 0.5
	noShadow(B.part(m, Vector3.new(0.35, 1.6, 0.35), ring.CFrame * CFrame.new(0, -1.7, 0), "#6a4220", M.Wood))
	for _, p in { ring, glass } do
		Anim.bob(p, 0.12, 1.1, 0)
	end
	-- caixotes e bandeirinhas
	B.box(m, 1.2, 1.2, 1.2, c.X + 13, 0.3, c.Z + 9, "#7a5a2a", M.WoodPlanks)
	B.box(m, 1, 1, 1, c.X + 13.2, 1.5, c.Z + 9, "#7a5a2a", M.WoodPlanks, 0.4)
	for k = 0, 9 do
		local fl = noShadow(B.part(m, Vector3.new(0.9, 0.9, 0.05), CFrame.new(c.X - 14 + k * 2.6, 4.2, c.Z + 11.6) * CFrame.Angles(0, 0, math.pi / 4), if k % 2 == 0 then OLIVE else SAND, M.Fabric))
		Anim.sway(fl, CFrame.new(c.X - 14 + k * 2.6, 4.6, c.Z + 11.6), 0.15, 2)
	end
	for _, x in { -14.5, 14.5 } do
		B.box(m, 0.3, 4.6, 0.3, c.X + x, 0.3, c.Z + 11.6, "#5a3a1e", M.Wood)
	end
	noShadow(B.part(m, Vector3.new(29, 0.06, 0.06), CFrame.new(c.X, 4.6, c.Z + 11.6), "#3a2410", M.SmoothPlastic))
	plane(m, c.X, c.Z)
	B.lamp(m, c.X - 14, c.Z - 10)
	B.lamp(m, c.X + 13, c.Z + 1)
	sign(m, Vector3.new(c.X, 15, c.Z), "🖼️ Mosaico Secreto", "#5a4a1a", function()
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
