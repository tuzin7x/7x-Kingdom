-- 7x Kingdom — Trenó de Natal (3D, só na Trégua de Natal): a cada 10 minutos um trenó vermelho com frisos dourados,
-- saco de presentes e o Papai Noel acenando, puxado por 4 renas com sininhos, dá duas voltas sobre a cidade em 90
-- segundos, subindo e descendo e deixando um rastro de estrelinhas. Enquanto dá para pegar o presente, ele mostra
-- uma placa "🎁 Toque no trenó!"; tocar chama o servidor (sleighCatch). Fora da passagem ele some lá no alto.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.CENTER = Vector3.new(88, 0, 99)
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil
local caught = { pass = -1, n = 0 }

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

-- posição do trenó na passagem (u de 0 a 1 = duas voltas numa elipse em volta da cidade)
local function pathAt(u: number): CFrame
	local a = u * math.pi * 4
	local function pos(x: number): Vector3
		return P.CENTER + Vector3.new(math.cos(x) * 120, 46 + math.sin(x * 3) * 6, math.sin(x) * 90)
	end
	local p0, p1 = pos(a), pos(a + 0.02)
	return CFrame.lookAt(p0, p1) * CFrame.Angles(0, 0, -0.18)
end

local HIDDEN = CFrame.new(0, -400, 0)

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "TrenoDeNatal"
	-- tudo montado em volta da origem (frente para -Z) e depois levado pelo caminho
	local parts: { { p: BasePart, off: CFrame, kind: string?, k: number? } } = {}
	local function add(p: BasePart, kind: string?, k: number?)
		noShadow(p)
		table.insert(parts, { p = p, off = p.CFrame, kind = kind, k = k })
		return p
	end
	-- trenó
	add(B.part(m, Vector3.new(3.2, 1.4, 4.4), CFrame.new(0, 0, 1), "#c8202a", M.SmoothPlastic))
	add(B.part(m, Vector3.new(3.2, 1.6, 0.6), CFrame.new(0, 0.8, 3), "#c8202a", M.SmoothPlastic))
	add(B.wedge(m, Vector3.new(3.2, 1.4, 1.4), CFrame.new(0, 0, -1.9) * CFrame.Angles(0, math.pi, 0), "#c8202a", M.SmoothPlastic))
	for _, x in { -1.62, 1.62 } do
		add(B.part(m, Vector3.new(0.08, 0.3, 4.6), CFrame.new(x, 0.55, 1), "#ffd75a", M.Metal))
		add(B.part(m, Vector3.new(0.2, 0.2, 5.6), CFrame.new(x * 0.9, -1.05, 0.6), "#ffd75a", M.Metal))
		add(B.part(m, Vector3.new(0.2, 1, 0.2), CFrame.new(x * 0.9, -0.6, 2), "#ffd75a", M.Metal))
		add(B.part(m, Vector3.new(0.2, 1, 0.2), CFrame.new(x * 0.9, -0.6, -0.6), "#ffd75a", M.Metal))
	end
	-- saco de presentes e caixinhas
	add(B.part(m, Vector3.new(2.2, 2.2, 2.2), CFrame.new(0, 1.4, 2.1), "#8a5a2a", M.Fabric, Enum.PartType.Ball))
	for k, c in { "#2a8ad8", "#3aa84a", "#e2b33a" } do
		add(B.part(m, Vector3.new(0.7, 0.7, 0.7), CFrame.new(-1 + k * 0.5, 2.5 + k * 0.1, 1.6 + k * 0.3) * CFrame.Angles(0, k, 0.3), c, M.SmoothPlastic))
	end
	-- Papai Noel: casaco vermelho, barba branca, gorro com pompom, braço acenando
	add(B.part(m, Vector3.new(1.4, 1.4, 1), CFrame.new(0, 1.3, 0.2), "#d8202a", M.Fabric))
	add(B.part(m, Vector3.new(1.45, 0.2, 1.05), CFrame.new(0, 0.9, 0.2), "#1a1a1a", M.SmoothPlastic))
	add(B.part(m, Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 2.4, 0.2), "#f2c8a0", M.SmoothPlastic, Enum.PartType.Ball))
	add(B.part(m, Vector3.new(0.85, 0.6, 0.5), CFrame.new(0, 2.1, -0.15), "#f8f8f8", M.SmoothPlastic, Enum.PartType.Ball))
	add(B.part(m, Vector3.new(0.85, 0.5, 0.85), CFrame.new(0, 2.85, 0.2), "#d8202a", M.Fabric))
	add(B.part(m, Vector3.new(0.95, 0.2, 0.95), CFrame.new(0, 2.65, 0.2), "#f8f8f8", M.Fabric))
	add(B.part(m, Vector3.new(0.35, 0.35, 0.35), CFrame.new(0.3, 3.25, 0.4), "#f8f8f8", M.Fabric, Enum.PartType.Ball))
	add(B.part(m, Vector3.new(0.35, 1.1, 0.35), CFrame.new(0.9, 2.1, 0.2), "#d8202a", M.Fabric), "wave")
	-- arreio dourado e 4 renas em 2 pares
	add(B.part(m, Vector3.new(0.1, 0.1, 8), CFrame.new(-0.6, 0.2, -5.5), "#ffd75a", M.Metal))
	add(B.part(m, Vector3.new(0.1, 0.1, 8), CFrame.new(0.6, 0.2, -5.5), "#ffd75a", M.Metal))
	local idx = 0
	for row = 0, 1 do
		for _, x in { -1, 1 } do
			idx += 1
			local z = -4.5 - row * 3.6
			add(B.part(m, Vector3.new(1, 1.1, 2.4), CFrame.new(x, 0.3, z), "#8a5a32", M.SmoothPlastic))
			add(B.part(m, Vector3.new(0.5, 1.1, 0.5), CFrame.new(x, 1.1, z - 1.1) * CFrame.Angles(0.5, 0, 0), "#8a5a32", M.SmoothPlastic))
			add(B.part(m, Vector3.new(0.7, 0.6, 0.9), CFrame.new(x, 1.7, z - 1.5), "#9a6a3a", M.SmoothPlastic))
			add(B.part(m, Vector3.new(0.22, 0.22, 0.22), CFrame.new(x, 1.6, z - 2), "#2a1a10", M.SmoothPlastic, Enum.PartType.Ball))
			for _, s in { -1, 1 } do
				add(B.part(m, Vector3.new(0.1, 0.8, 0.1), CFrame.new(x + s * 0.25, 2.3, z - 1.4) * CFrame.Angles(0, 0, s * 0.4), "#d8c8a0", M.SmoothPlastic))
				add(B.part(m, Vector3.new(0.4, 0.1, 0.1), CFrame.new(x + s * 0.45, 2.55, z - 1.4), "#d8c8a0", M.SmoothPlastic))
			end
			add(B.part(m, Vector3.new(0.3, 0.3, 0.3), CFrame.new(x, 0.9, z - 0.9), "#ffd75a", M.Metal, Enum.PartType.Ball))
			-- pernas galopando
			for _, lz in { -0.9, 0.9 } do
				add(B.part(m, Vector3.new(0.25, 1.1, 0.25), CFrame.new(x, -0.6, z + lz), "#6a4022", M.SmoothPlastic), "leg", idx + (if lz > 0 then 0.5 else 0))
			end
		end
	end
	-- rastro de estrelinhas
	for k = 1, 10 do
		local st = B.part(m, Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0, 0), if k % 2 == 0 then "#ffe08a" else "#ffffff", M.Neon, Enum.PartType.Ball)
		add(st, "trail", k)
	end
	-- placa de toque
	local anchor = add(B.part(m, Vector3.new(1, 1, 1), CFrame.new(0, 5, 0), "#000000"))
	anchor.Transparency = 1
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 40)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 600
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#c8202a")
	btn.Text = "🎁 Toque no trenó!"
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 22
	btn.TextColor3 = Color3.fromHex("#fff6d8")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 10)
	cr.Parent = btn
	local sk = Instance.new("UIStroke")
	sk.Color = Color3.fromHex("#ffd75a")
	sk.Thickness = 2
	sk.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	sk.Parent = btn
	btn.Parent = bb
	btn.Activated:Connect(function()
		if P.onTap then
			P.onTap()
		end
	end)
	bb.Parent = anchor
	local SL = G.Sleigh
	for _, e in parts do
		local off = e.off
		if e.kind == "trail" then
			local k = e.k :: number
			Anim.add(e.p, function(_t)
				local u = SL.progress(G.now())
				if not u then
					return HIDDEN
				end
				local back = u - k * 0.0025
				return pathAt(back) * CFrame.new(math.sin(k * 2.3) * 0.8, math.cos(k * 1.7) * 0.6 - 0.5, 3 + k * 0.4)
			end)
		elseif e.kind == "leg" then
			local ph = e.k :: number
			Anim.add(e.p, function(t)
				local u = SL.progress(G.now())
				if not u then
					return HIDDEN
				end
				local hip = off * CFrame.new(0, 0.55, 0)
				return pathAt(u) * hip * CFrame.Angles(math.sin(t * 9 + ph * 3) * 0.6, 0, 0) * CFrame.new(0, -0.55, 0)
			end)
		elseif e.kind == "wave" then
			Anim.add(e.p, function(t)
				local u = SL.progress(G.now())
				if not u then
					return HIDDEN
				end
				local shoulder = CFrame.new(0.75, 2.5, 0.2)
				return pathAt(u) * shoulder * CFrame.Angles(0, 0, 2.4 + math.sin(t * 6) * 0.4) * shoulder:ToObjectSpace(off)
			end)
		else
			local isAnchor = e.p == anchor
			Anim.add(e.p, function(_t)
				local now = G.now()
				local u = SL.progress(now)
				if isAnchor then
					local k = SL.window(now)
					btn.Visible = k ~= nil and caught.pass ~= k and caught.n < SL.MAX_DAY
				end
				if not u then
					return HIDDEN
				end
				return pathAt(u) * off
			end)
		end
	end
	m.Parent = parent
	return m
end

-- s = estado do jogador (para saber se já pegou o presente desta passagem)
function P.update(parent: Instance?, s: any?)
	local want = parent ~= nil and G.xmasOn()
	if s and G.sleighState then
		local d = G.sleighState(s)
		caught.pass, caught.n = d.pass, d.n
	end
	if want and not model then
		model = build(parent :: Instance)
	elseif not want and model then
		model:Destroy()
		model = nil
	end
end

return P
