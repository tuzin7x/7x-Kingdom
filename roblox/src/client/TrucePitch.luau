-- 7x Kingdom — Campo da Trégua (3D, só durante a Trégua de Natal): um campinho na neve fora da muralha,
-- com uma trave de madeira de um lado e casacos com capacetes fazendo de trave do outro, como em 1914.
-- Soldados dos dois uniformes correm atrás da bola de couro, a torcida assiste atrás dos sacos de areia,
-- fogueiras e uma arvorezinha com velas. Tocar no campo abre o Futebol da Trégua. Só visual.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

-- sorteio fixo (sempre a mesma arrumação)
local seed = 1914
local function rnd(a: number?, b: number?): number
	seed = (seed * 16807) % 2147483647
	local u = seed / 2147483647
	return (a or 0) + u * ((b or 1) - (a or 0))
end

local P = {}
P.POS = Vector3.new(160, 0, -46) -- fora da muralha, entre o Centro Espacial e o porto
P.onTap = nil :: (() -> ())?
local model: Model? = nil

local KHAKI = "#8a7d4e"
local GREY = "#68705f"
local M = Enum.Material

-- trave de madeira com rede (x = linha do gol, dir = para onde a rede vai)
local function woodGoal(m: Model, x: number, z: number, dir: number)
	local W, H = 7, 2.6
	for _, s in { -1, 1 } do
		B.cyl(m, 0.32, H, x, 0, z + s * W / 2, "#e8dcc0", M.Wood)
	end
	B.cylH(m, 0.32, W + 0.3, CFrame.new(x, H, z) * CFrame.Angles(0, math.pi / 2, 0), "#e8dcc0", M.Wood)
	-- neve no travessão
	B.part(m, Vector3.new(0.42, 0.14, W + 0.2), CFrame.new(x, H + 0.2, z), "#f7fbff", M.Snow)
	-- rede: cordas finas no fundo, no teto e nos lados (grade, não chapa)
	local D = 1.6 -- fundo da rede
	local function rope(size: Vector3, cf: CFrame)
		local r = B.part(m, size, cf, "#f4f1ea", M.Fabric)
		r.CastShadow = false
		r.Transparency = 0.15
	end
	for k = 0, 8 do
		local zz = z - W / 2 + k * W / 8
		rope(Vector3.new(0.05, H * 0.8, 0.05), CFrame.new(x + dir * D, H * 0.4, zz))
		-- teto: da trave até o fundo
		local a, b = Vector3.new(x, H, zz), Vector3.new(x + dir * D, H * 0.8, zz)
		rope(Vector3.new(0.05, 0.05, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b))
	end
	for k = 0, 3 do
		local y = k * H * 0.8 / 3
		rope(Vector3.new(0.05, 0.05, W), CFrame.new(x + dir * D, math.max(0.05, y), z))
	end
	for _, sd in { -1, 1 } do
		for k = 0, 3 do
			local y = math.max(0.05, k * H * 0.8 / 3)
			rope(Vector3.new(D, 0.05, 0.05), CFrame.new(x + dir * D / 2, y, z + sd * W / 2))
		end
		for k = 1, 2 do
			rope(Vector3.new(0.05, H * 0.85, 0.05), CFrame.new(x + dir * D * k / 3, H * 0.42, z + sd * W / 2))
		end
	end
end

-- "trave" de casacos dobrados com capacete em cima (o jeito de 1914)
local function coatGoal(m: Model, x: number, z: number)
	local W = 7
	for i, s in { -1, 1 } do
		local cz = z + s * W / 2
		B.box(m, 1.1, 0.35, 0.9, x, 0.05, cz, i == 1 and "#5c5442" or "#4d5446", M.Fabric, 0.2 * s)
		B.box(m, 0.9, 0.3, 0.75, x, 0.4, cz, i == 1 and "#4d5446" or "#5c5442", M.Fabric, -0.3 * s)
		if i == 1 then
			-- capacete de aço (prato)
			B.cyl(m, 1.0, 0.08, x, 0.72, cz, "#5a6048", M.Metal)
			B.ball(m, 0.66, x, 0.8, cz, "#5a6048", M.Metal)
		else
			-- capacete com ponta de lança
			B.ball(m, 0.66, x, 0.8, cz, "#3e4a3e", M.Metal)
			B.cyl(m, 0.12, 0.35, x, 1.05, cz, "#c8a24a", M.Metal)
		end
	end
end

-- cavalete de arame farpado (fundo do campo)
local function wireHorse(m: Model, x: number, z: number, len: number)
	for _, dx in { -len / 2, 0, len / 2 } do
		for _, r in { 0.6, -0.6 } do
			B.part(m, Vector3.new(0.18, 2.0, 0.18), CFrame.new(x, 0.8, z + dx) * CFrame.Angles(r, 0, 0), "#4a3520", M.Wood)
		end
	end
	for _, y in { 0.5, 1.0, 1.4 } do
		local w = B.part(m, Vector3.new(0.05, 0.05, len), CFrame.new(x, y, z), "#3a3a3a", M.Metal)
		w.CastShadow = false
	end
end

-- arvorezinha com velas (como as das trincheiras na noite de Natal)
local function candleTree(m: Model, x: number, z: number)
	B.cyl(m, 0.3, 0.6, x, 0, z, "#5a3a22", M.Wood)
	for i, d in { 2.2, 1.6, 1.0 } do
		B.part(m, Vector3.new(0.9, d, d), CFrame.new(x, 0.6 + i * 0.7, z) * CFrame.Angles(0, 0, math.pi / 2), "#2a5e30", M.Grass, Enum.PartType.Cylinder)
	end
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local r = k % 2 == 0 and 1.0 or 0.7
		local y = k % 2 == 0 and 1.55 or 2.25
		local c = B.part(m, Vector3.new(0.12, 0.3, 0.12), CFrame.new(x + math.cos(a) * r, y, z + math.sin(a) * r), "#fff3c4", M.Neon)
		c.CastShadow = false
	end
	local star = B.part(m, Vector3.new(0.5, 0.5, 0.12), CFrame.new(x, 3.2, z) * CFrame.Angles(0, 0, math.pi / 4), "#ffd84a", M.Neon)
	local l = Instance.new("PointLight")
	l.Color = Color3.fromHex("#ffd98a")
	l.Range = 9
	l.Brightness = 0.9
	l.Shadows = false
	l.Parent = star
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "CampoTregua"
	m:SetAttribute("Tap", "truce")
	local x, z = P.POS.X, P.POS.Z
	local L, Wd = 34, 20 -- comprimento (X) e largura (Z) do campo
	-- campo de neve com o centro pisoteado e marcas de chuteira
	B.box(m, L + 10, 0.14, Wd + 10, x, -0.02, z, "#e9eff4", M.Snow)
	B.box(m, L, 0.05, Wd, x, 0.1, z, "#dfe6ec", M.Snow)
	B.part(m, Vector3.new(0.06, 7, 7), CFrame.new(x, 0.16, z) * CFrame.Angles(0, 0, math.pi / 2), "#c9d2da", M.Snow, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.07, 5.6, 5.6), CFrame.new(x, 0.17, z) * CFrame.Angles(0, 0, math.pi / 2), "#dfe6ec", M.Snow, Enum.PartType.Cylinder)
	B.box(m, 0.5, 0.04, Wd, x, 0.15, z, "#c9d2da", M.Snow)
	-- áreas pisoteadas na frente dos gols
	for _, s in { -1, 1 } do
		B.box(m, 4.5, 0.04, 9, x + s * (L / 2 - 2.25), 0.15, z, "#cfd7de", M.Snow)
	end
	-- gols: madeira de um lado, casacos do outro
	woodGoal(m, x - L / 2, z, -1)
	coatGoal(m, x + L / 2, z)
	-- trincheiras dos dois lados (sacos de areia) com a torcida
	for side, sz in { -1, 1 } do
		local tz = z + sz * (Wd / 2 + 3.2)
		-- muro de sacos de areia com sacos arredondados e neve por cima
		local len = L + 2
		B.part(m, Vector3.new(len, 1.5, 1.6), CFrame.new(x, 0.75, tz), "#bba675", M.Fabric)
		local n = math.floor(len / 1.5)
		for k = 0, n do
			local px = x - len / 2 + k * len / n
			B.part(m, Vector3.new(1.4, 0.85, 1.4), CFrame.new(px, 1.6, tz), k % 2 == 0 and "#d4bd88" or "#bba675", M.Fabric, Enum.PartType.Ball)
			if k % 3 == 1 then
				local sn = B.part(m, Vector3.new(0.9, 0.9, 0.9), CFrame.new(px, 1.95, tz), "#f4f8fb", M.Snow, Enum.PartType.Ball)
				sn.CastShadow = false
			end
		end
		-- torcedores de pé atrás dos sacos, olhando para o campo
		for k = 1, 11 do
			local px = x - L / 2 + 2 + (k - 1) * ((L - 4) / 10) + rnd(-0.6, 0.6)
			local pz = tz + sz * 1.7
			local cf = CFrame.lookAt(Vector3.new(px, 0.9, pz), Vector3.new(x, 0.9, z))
			local fan = B.soldier(m, cf, rnd() < 0.5 and KHAKI or GREY)
			if k % 3 == 0 then
				-- alguns pulam de alegria
				local r = fan.PrimaryPart
				if r then
					fan:PivotTo(cf)
					for _, p in fan:GetDescendants() do
						if p:IsA("BasePart") then
							local off = cf:ToObjectSpace(p.CFrame)
							local ph = k * 0.7
							Anim.add(p, function(t)
								return cf * CFrame.new(0, math.max(0, math.sin(t * 6 + ph)) * 0.5, 0) * off
							end)
						end
					end
				end
			end
		end
		-- fogueira em cada lado
		B.campfire(m, x + sz * 12, tz + sz * 4.2)
	end
	-- montes de neve espalhados em volta
	for k = 1, 14 do
		local a = k / 14 * math.pi * 2 + rnd(-0.2, 0.2)
		local rx, rz = L / 2 + 6 + rnd(0, 3), Wd / 2 + 7 + rnd(0, 3)
		local d = rnd(1.6, 3.2)
		local mound = B.part(m, Vector3.new(d, d, d), CFrame.new(x + math.cos(a) * rx, -d * 0.2, z + math.sin(a) * rz), "#f2f6fa", M.Snow, Enum.PartType.Ball)
		mound.CastShadow = false
	end
	-- presentes trocados na linha do meio (como em 1914)
	for i, g in { { -0.9, "#c8322b", "#f2c94c" }, { 0.8, "#2f6a34", "#f2efe6" } } do
		local gx, gz = x + g[1], z + Wd / 2 - 0.9
		B.box(m, 0.8, 0.8, 0.8, gx, 0.1, gz, g[2], M.SmoothPlastic, i * 0.5)
		B.box(m, 0.84, 0.84, 0.16, gx, 0.08, gz, g[3], M.Fabric, i * 0.5)
	end
	-- arame farpado atrás dos gols
	wireHorse(m, x - L / 2 - 4.5, z, 12)
	wireHorse(m, x + L / 2 + 4.5, z, 12)
	candleTree(m, x - L / 2 - 2.5, z - Wd / 2 - 1.5)
	-- goleiros
	for _, g in { { x - L / 2 + 0.8, GREY, x }, { x + L / 2 - 0.8, KHAKI, x } } do
		local cf = CFrame.lookAt(Vector3.new(g[1], 0.9, z), Vector3.new(g[3], 0.9, z))
		local k = B.soldier(m, cf, g[2])
		for _, p in k:GetDescendants() do
			if p:IsA("BasePart") then
				local off = cf:ToObjectSpace(p.CFrame)
				local ph = g[1]
				Anim.add(p, function(t)
					return cf * CFrame.new(math.sin(t * 1.3 + ph) * 1.6, 0, 0) * off
				end)
			end
		end
	end
	-- jogadores correndo em voltas pelo campo (3 de cada uniforme)
	for i = 1, 6 do
		local col = i % 2 == 0 and KHAKI or GREY
		local cx = x + (i - 3.5) * 3.6
		local cz = z + ((i % 3) - 1) * 4
		local rx, rz = 4 + (i % 3) * 1.5, 2.5 + (i % 2) * 1.2
		local pts = {}
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2 * (i % 2 == 0 and 1 or -1)
			table.insert(pts, Vector3.new(cx + math.cos(a) * rx, 0, cz + math.sin(a) * rz))
		end
		local pl = B.soldier(m, CFrame.new(pts[1] + Vector3.new(0, 0.9, 0)), col)
		Anim.path(pl, pts, 5 + (i % 3), 0.9, i * 3)
	end
	-- bola de couro pulando de um lado para o outro do campo
	local ball = B.ball(m, 0.75, x, 0.5, z, "#8a5a2a", M.Leather)
	local seam = B.part(m, Vector3.new(0.78, 0.08, 0.08), CFrame.new(x, 0.5, z), "#3a2410", M.Leather)
	local function at(t: number): CFrame
		local u = t * 0.35
		local bx = x + math.sin(u) * (L / 2 - 4)
		local bz = z + math.sin(u * 2.3) * (Wd / 2 - 4)
		local hop = math.abs(math.sin(t * 3.2)) * 1.6
		return CFrame.new(bx, 0.55 + hop, bz) * CFrame.Angles(t * 4, 0, t * 2)
	end
	Anim.add(ball, at)
	Anim.add(seam, at)
	-- placa de madeira com o nome do jogo
	B.box(m, 0.3, 3.2, 0.3, x - 6, 0, z - Wd / 2 - 6.4, "#5a3a22", M.Wood)
	B.box(m, 0.3, 3.2, 0.3, x + 6, 0, z - Wd / 2 - 6.4, "#5a3a22", M.Wood)
	local plank = B.part(m, Vector3.new(12.6, 1.4, 0.25), CFrame.new(x, 3.4, z - Wd / 2 - 6.4), "#8a6238", M.Wood)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(720, 80)
	sg.LightInfluence = 0.6
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Oswald
	t.TextScaled = true
	t.TextColor3 = Color3.fromHex("#fff3dc")
	t.TextStrokeTransparency = 0.5
	t.Text = "⚽ FUTEBOL DA TRÉGUA · NATAL DE 1914"
	t.Parent = sg
	sg.Parent = plank
	B.part(m, Vector3.new(13, 0.2, 0.5), CFrame.new(x, 4.2, z - Wd / 2 - 6.4), "#f7fbff", M.Snow)
	-- botão flutuante (tocar abre o painel)
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(x, 8, z), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "TruceSign"
	bb.Size = UDim2.fromOffset(132, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#2f6a34")
	btn.Text = "⚽ Futebol"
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
	m.Parent = parent
	return m
end

-- liga/desliga conforme a data (chamado a cada estado)
function P.update(parent: Instance?)
	local want = parent ~= nil and G.xmasOn()
	if want and not model then
		model = build(parent :: Instance)
	elseif not want and model then
		model:Destroy()
		model = nil
	end
end

return P
