-- 7x Kingdom — Campo da Guerra de Bolas de Neve (3D, só no Natal): ao sul da Estação, um campo coberto de neve com
-- duas trincheiras de neve frente a frente. Cada lado tem os 3 montes do jogo (boneco de neve, pinheiro e muralha de
-- gelo), soldados de casaco de inverno com gorro e cachecol, e bolas de neve voando em arco de um lado para o outro,
-- estourando em pó ao cair. Uma placa mostra as vitórias da temporada; tocar abre o painel. Só visual.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(112, 0, 252)
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil
local shownKey = ""

local SNOW, ICE = "#eef4fb", "#bfe3ff"

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

local function sign(m: Model, pos: Vector3, text: string, cb: () -> ())
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(pos), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(260, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#1d4f80")
	btn.Text = text
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 20
	btn.TextColor3 = Color3.fromHex("#f3f8ff")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex(ICE)
	st.Thickness = 1.5
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = btn
	btn.Parent = bb
	btn.Activated:Connect(cb)
	bb.Parent = anchor
end

-- soldado de inverno: casaco, cachecol listrado e gorro com pompom; braço erguido para lançar
local function kid(m: Model, cf: CFrame, coat: string, scarf: string, throwPhase: number)
	local s = B.soldier(m, cf, coat, true)
	-- troca o quepe por gorro de lã com pompom
	-- tira o quepe e o braço direito parado (o braço de arremesso entra no lugar)
	for _, p in s:GetChildren() do
		if p:IsA("BasePart") then
			local l = cf:PointToObjectSpace(p.Position)
			if (l.Y > 2.2 and p.Size.X < 0.5) or (l.X > 0.35 and l.X < 0.55 and l.Y > 0.9 and l.Y < 1.5) then
				p:Destroy()
			end
		end
	end
	noShadow(B.part(s, Vector3.new(0.48, 0.24, 0.48), cf * CFrame.new(0, 2.3, 0.01), scarf, M.Fabric, Enum.PartType.Ball))
	noShadow(B.part(s, Vector3.new(0.2, 0.2, 0.2), cf * CFrame.new(0, 2.46, 0.01), SNOW, M.Fabric, Enum.PartType.Ball))
	noShadow(B.part(s, Vector3.new(0.5, 0.14, 0.46), cf * CFrame.new(0, 1.82, 0), scarf, M.Fabric))
	noShadow(B.part(s, Vector3.new(0.12, 0.4, 0.06), cf * CFrame.new(0.14, 1.62, -0.22), scarf, M.Fabric))
	-- braço de arremesso que gira no ombro
	local sho = cf * CFrame.new(0.46, 1.72, 0)
	local arm = B.part(s, Vector3.new(0.18, 0.7, 0.2), sho * CFrame.new(0, -0.3, 0), coat, M.Fabric)
	local ball = noShadow(B.part(s, Vector3.new(0.26, 0.26, 0.26), sho * CFrame.new(0, -0.68, 0), SNOW, M.Snow, Enum.PartType.Ball))
	Anim.add(arm, function(t)
		local f = (t * 0.55 + throwPhase) % 1
		local a = if f < 0.7 then -f / 0.7 * 2.6 else -2.6 + (f - 0.7) / 0.3 * 2.6
		return sho * CFrame.Angles(a, 0, 0) * CFrame.new(0, -0.3, 0)
	end)
	Anim.add(ball, function(t)
		local f = (t * 0.55 + throwPhase) % 1
		local a = if f < 0.7 then -f / 0.7 * 2.6 else -2.6 + (f - 0.7) / 0.3 * 2.6
		local cfB = sho * CFrame.Angles(a, 0, 0) * CFrame.new(0, -0.68, 0)
		return if f < 0.68 then cfB else cfB + Vector3.new(0, -50, 0)
	end)
	return s
end

-- os três montes de um lado: boneco de neve, pinheiro nevado, muralha de gelo
local function forts(m: Model, x: number, z: number, face: number)
	-- boneco
	local bx, bz = x, z - 6
	noShadow(B.ball(m, 2.4, bx, 1.1, bz, SNOW, M.Snow))
	noShadow(B.ball(m, 1.7, bx, 2.8, bz, SNOW, M.Snow))
	noShadow(B.ball(m, 1.2, bx, 4.0, bz, SNOW, M.Snow))
	noShadow(B.part(m, Vector3.new(0.6, 0.14, 0.14), CFrame.new(bx + face * 0.75, 4.0, bz) * CFrame.Angles(0, 0, 0), "#e8731e", M.SmoothPlastic))
	for _, sz in { -0.22, 0.22 } do
		noShadow(B.ball(m, 0.14, bx + face * 0.52, 4.18, bz + sz, "#1d1d1d", M.SmoothPlastic))
	end
	noShadow(B.cyl(m, 0.9, 0.7, bx, 4.5, bz, "#1d1d1d", M.SmoothPlastic))
	noShadow(B.box(m, 0.2, 0.16, 1.5, bx, 3.35, bz, "#c0392b", M.Fabric))
	-- pinheiro nevado: discos cada vez menores formam o cone, com neve nas beiradas
	local px, pz = x, z
	B.cyl(m, 0.45, 1.0, px, 0, pz, "#5a3a22", M.Wood)
	for k = 0, 6 do
		local w = 3.3 - k * 0.42
		local y = 1.0 + k * 0.62
		noShadow(B.part(m, Vector3.new(0.55, w, w), CFrame.new(px, y, pz) * CFrame.Angles(0, 0, math.pi / 2), if k % 2 == 0 then "#2b5536" else "#346640", M.Grass, Enum.PartType.Cylinder))
		if k % 2 == 1 then
			noShadow(B.part(m, Vector3.new(0.14, w * 0.92, w * 0.92), CFrame.new(px, y + 0.3, pz) * CFrame.Angles(0, 0, math.pi / 2), SNOW, M.Snow, Enum.PartType.Cylinder))
		end
	end
	noShadow(B.ball(m, 0.45, px, 5.5, pz, "#ffd24a", M.Neon))
	-- muralha de gelo: blocos desencontrados com neve por cima
	local wx, wz = x, z + 6
	for row = 0, 1 do
		for k = 0, 2 - row do
			local blk = noShadow(B.box(m, 1.0, 0.95, 1.3, wx, 0.3 + row * 0.95, wz - 1.4 + k * 1.4 + row * 0.7, ICE, M.Ice))
			blk.Transparency = 0.12
		end
	end
	noShadow(B.box(m, 1.1, 0.22, 2.9, wx, 2.2, wz, SNOW, M.Snow))
end

-- bola de neve voando em arco de a até b e estourando em pó ao cair
local function volley(m: Model, a: Vector3, b: Vector3, period: number, phase: number)
	local ball = noShadow(B.ball(m, 0.42, a.X, a.Y, a.Z, "#ffffff", M.Snow))
	ball.CanQuery = false
	local puff = noShadow(B.ball(m, 1.4, b.X, b.Y, b.Z, "#ffffff", M.Snow))
	puff.Transparency = 0.45
	puff.CanQuery = false
	local hidden = CFrame.new(b.X, -40, b.Z)
	Anim.add(ball, function(t)
		local f = ((t + phase) / period) % 1
		if f > 0.82 then
			return hidden
		end
		local u = f / 0.82
		local p = a:Lerp(b, u) + Vector3.new(0, math.sin(u * math.pi) * 5, 0)
		return CFrame.new(p) * CFrame.Angles(u * 9, u * 5, 0)
	end)
	Anim.add(puff, function(t)
		local f = ((t + phase) / period) % 1
		if f < 0.82 then
			return hidden
		end
		local u = (f - 0.82) / 0.18
		return CFrame.new(b + Vector3.new(0, u * 0.8, 0)) * CFrame.Angles(0, u * 2, 0)
	end)
end

local function build(parent: Instance, wins: number): Model
	local m = Instance.new("Model")
	m.Name = "GuerraDeNeve"
	m:SetAttribute("Tap", "snowball")
	local c = P.POS
	local L, Wd = 30, 20
	-- campo de neve com montinhos e cerca de estacas
	B.box(m, L, 0.3, Wd, c.X, 0.02, c.Z, SNOW, M.Snow)
	for k = 0, 9 do
		local a = k * 2.399
		local r = 4 + (k * 37 % 9)
		noShadow(B.ball(m, 1.2 + (k % 3) * 0.5, c.X + math.cos(a) * r, 0.2, c.Z + math.sin(a) * r * 0.6, SNOW, M.Snow))
	end
	for i = 0, 15 do
		local t = i / 15
		for _, sz in { -1, 1 } do
			noShadow(B.box(m, 0.22, 1.3, 0.22, c.X - L / 2 + t * L, 0.3, c.Z + sz * Wd / 2, "#6a4a2e", M.Wood))
		end
	end
	for _, sz in { -1, 1 } do
		noShadow(B.box(m, L, 0.14, 0.12, c.X, 1.2, c.Z + sz * Wd / 2, "#c0392b", M.Fabric))
	end
	-- linha do meio (fita vermelha e branca)
	for k = 0, 9 do
		noShadow(B.box(m, 0.4, 0.06, Wd / 10, c.X, 0.32, c.Z - Wd / 2 + (k + 0.5) * Wd / 10, if k % 2 == 0 then "#c0392b" else "#ffffff", M.SmoothPlastic))
	end
	-- os dois lados: montes, soldados e bandeirinha
	local sides = {
		{ x = c.X - 9, face = 1, coat = "#3d5a3a", scarf = "#c0392b", flag = "#c0392b" },
		{ x = c.X + 9, face = -1, coat = "#3a4a6a", scarf = "#2e86de", flag = "#2e86de" },
	}
	for si, sd in sides do
		forts(m, sd.x, c.Z, sd.face)
		B.flag(m, sd.x - sd.face * 3.2, 0.3, c.Z - 9, 5, sd.flag)
		for k = 0, 2 do
			local zz = c.Z - 6 + k * 6 + 2.4
			local x = sd.x + sd.face * 1.8
			local rot = if sd.face > 0 then -math.pi / 2 else math.pi / 2
			kid(m, CFrame.new(x, 0.3, zz) * CFrame.Angles(0, rot, 0), sd.coat, sd.scarf, (k * 0.33 + si * 0.17) % 1)
		end
	end
	-- bolas cruzando o campo nos dois sentidos
	for k = 0, 5 do
		local za = c.Z - 6 + (k % 3) * 6 + 2.4
		local zb = c.Z - 6 + ((k + 1) % 3) * 6 + 1.6
		if k % 2 == 0 then
			volley(m, Vector3.new(c.X - 7, 2.4, za), Vector3.new(c.X + 8.5, 1.2, zb), 2.2, k * 0.37)
		else
			volley(m, Vector3.new(c.X + 7, 2.4, za), Vector3.new(c.X - 8.5, 1.2, zb), 2.2, k * 0.37)
		end
	end
	-- pilha de munição de neve
	for k = 0, 5 do
		noShadow(B.ball(m, 0.5, c.X + (k % 3 - 1) * 0.55, 0.55 + math.floor(k / 3) * 0.42, c.Z + Wd / 2 - 2, SNOW, M.Snow))
	end
	B.lamp(m, c.X - L / 2 + 1.5, c.Z + Wd / 2 - 1.5)
	B.lamp(m, c.X + L / 2 - 1.5, c.Z + Wd / 2 - 1.5)
	sign(m, Vector3.new(c.X, 9, c.Z), string.format("❄️ Guerra de Bolas de Neve · %d vitória(s)", wins), function()
		if P.onTap then
			P.onTap()
		end
	end)
	m.Parent = parent
	return m
end

-- wins = vitórias da temporada (G.snowballState(s).wins)
function P.update(parent: Instance?, hq: number?, wins: number?)
	local show = parent ~= nil and (hq or 0) >= 2 and G.xmasOn()
	local key = if show then tostring(wins or 0) else ""
	if show and model and key ~= shownKey then
		model:Destroy()
		model = nil
	end
	if show and not model then
		model = build(parent :: Instance, wins or 0)
		shownKey = key
	elseif not show and model then
		model:Destroy()
		model = nil
		shownKey = ""
	end
end

return P
