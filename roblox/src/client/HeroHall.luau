-- 7x Kingdom — Salão dos Heróis (3D): praça de mármore ao sul da cidade, ao lado da Fábrica, com colunata, estandartes
-- vermelhos e dourados, tapete vermelho e braseiros acesos. Em 5 pedestais em arco ficam as estátuas dos seus 5
-- comandantes mais fortes (o melhor no centro, mais alto, com coroa de louros), cada um com placa de nome e as
-- estrelas. Pedestais sem comandante ficam cobertos por um pano. Tocar abre o painel de Comandantes. Só visual.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Figure = require(script.Parent:WaitForChild("Figure"))
local Models3D = require(script.Parent:WaitForChild("Models3D"))

local P = {}
P.POS = Vector3.new(182, 0, 256)
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil
local shownKey = ""

local MARBLE, MARBLE2, GOLD, BRONZE, RED = "#e9e4d8", "#cfc8b6", "#e9b949", "#6a4a2a", "#9a1f24"
-- ordem dos pedestais: o 1º colocado no centro, depois esquerda/direita alternando
local SPOTS = {
	{ dx = 0, dz = -3, h = 1.3 },
	{ dx = -7, dz = -1.5, h = 0.8 },
	{ dx = 7, dz = -1.5, h = 0.8 },
	{ dx = -14, dz = 1, h = 0.5 },
	{ dx = 14, dz = 1, h = 0.5 },
}

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

local function billboard(m: Model, pos: Vector3, w: number, h: number, maxD: number): (BillboardGui, BasePart)
	local anchor = B.part(m, Vector3.new(0.5, 0.5, 0.5), CFrame.new(pos), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	anchor.CanCollide = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(w, h)
	bb.AlwaysOnTop = true
	bb.MaxDistance = maxD
	bb.Adornee = anchor
	bb.Parent = anchor
	return bb, anchor
end

local function sign(m: Model, pos: Vector3, text: string, cb: () -> ())
	local bb = billboard(m, pos, 220, 36, 280)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex("#5a1418")
	btn.Text = text
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 21
	btn.TextColor3 = Color3.fromHex("#ffe9b0")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex(GOLD)
	st.Thickness = 2
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = btn
	btn.Parent = bb
	btn.Activated:Connect(cb)
end

-- placa de nome flutuando na frente do pedestal (nome e estrelas)
local function plate(m: Model, pos: Vector3, name: string, stars: number, col: Color3)
	local bb = billboard(m, pos, 150, 34, 110)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.fromHex("#2a1c10")
	f.BackgroundTransparency = 0.15
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 6)
	cr.Parent = f
	local st = Instance.new("UIStroke")
	st.Color = col
	st.Thickness = 1.5
	st.Parent = f
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 0.6, 0)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = Color3.fromHex("#ffe9b0")
	t.Text = name
	t.Parent = f
	local s = Instance.new("TextLabel")
	s.Position = UDim2.fromScale(0, 0.58)
	s.Size = UDim2.new(1, 0, 0.42, 0)
	s.BackgroundTransparency = 1
	s.Font = Enum.Font.GothamBold
	s.TextScaled = true
	s.TextColor3 = Color3.fromHex(GOLD)
	s.Text = if stars > 0 then string.rep("★", math.min(stars, 6)) else "☆"
	s.Parent = f
	f.Parent = bb
end

-- braseiro de bronze com chamas que tremulam
local function brazier(m: Model, x: number, z: number)
	B.cyl(m, 0.7, 2.4, x, 0.6, z, BRONZE, M.Metal)
	B.cyl(m, 1.8, 0.6, x, 3.0, z, BRONZE, M.Metal)
	noShadow(B.cyl(m, 2.0, 0.14, x, 3.6, z, GOLD, M.Metal))
	for k = 0, 2 do
		local fl = noShadow(B.ball(m, 1.0 - k * 0.22, x, 3.9 + k * 0.45, z, if k == 0 then "#ff7a1a" elseif k == 1 then "#ffb02a" else "#ffe26a", M.Neon))
		fl.CanQuery = false
		local base = fl.CFrame
		Anim.add(fl, function(t)
			local s = math.sin(t * 7 + k * 1.7 + x)
			return base * CFrame.new(s * 0.08, (s + 1) * 0.12, math.cos(t * 5 + k) * 0.06)
		end)
	end
end

-- os 5 comandantes mais fortes (raridade, estrelas, nível)
function P.top(s: any): { any }
	local list = {}
	for _, hd in (s and s.heroes) or {} do
		local h = Data.heroById(hd.id)
		if h then
			table.insert(list, { hd = hd, h = h, sc = h.rarity * 1000 + (hd.stars or 0) * 100 + (hd.lvl or 1) })
		end
	end
	table.sort(list, function(a, b)
		if a.sc ~= b.sc then
			return a.sc > b.sc
		end
		return a.hd.id < b.hd.id
	end)
	local out = {}
	for i = 1, math.min(#SPOTS, #list) do
		out[i] = list[i]
	end
	return out
end

local function build(parent: Instance, top: { any }): Model
	local m = Instance.new("Model")
	m.Name = "SalaoDosHerois"
	m:SetAttribute("Tap", "heroes")
	local c = P.POS
	local W, D = 42, 26
	-- degraus e piso de mármore com faixa dourada
	B.box(m, W + 4, 0.3, D + 4, c.X, 0, c.Z, MARBLE2, M.Marble)
	B.box(m, W + 2, 0.3, D + 2, c.X, 0.3, c.Z, MARBLE, M.Marble)
	B.box(m, W, 0.3, D, c.X, 0.6, c.Z, "#f2eee4", M.Marble)
	local FL = 0.9
	for _, sz in { -1, 1 } do
		noShadow(B.box(m, W, 0.04, 0.3, c.X, FL, c.Z + sz * (D / 2 - 0.6), GOLD, M.Metal))
	end
	-- tapete vermelho do degrau até o pedestal central, com bordas douradas
	noShadow(B.box(m, 3.6, 0.06, D / 2 + 3, c.X, FL, c.Z + D / 4 + 0.5, RED, M.Fabric))
	for _, sx in { -1, 1 } do
		noShadow(B.box(m, 0.18, 0.08, D / 2 + 3, c.X + sx * 1.8, FL, c.Z + D / 4 + 0.5, GOLD, M.Fabric))
	end
	-- colunata no fundo: colunas com base e capitel, viga e frontão
	local bz = c.Z - D / 2 + 2
	local HC = 8.5
	for i = 0, 8 do
		local x = c.X - 18 + i * 4.5
		B.box(m, 1.9, 0.6, 1.9, x, FL, bz, MARBLE2, M.Marble)
		B.cyl(m, 1.4, HC, x, FL + 0.6, bz, MARBLE, M.Marble)
		for k = 0, 3 do
			noShadow(B.box(m, 0.14, HC - 0.4, 0.14, x + (k - 1.5) * 0.36, FL + 0.8, bz + 0.68, MARBLE2, M.Marble))
		end
		B.box(m, 2.0, 0.7, 2.0, x, FL + 0.6 + HC, bz, MARBLE2, M.Marble)
		-- estandartes entre as colunas
		if i < 8 then
			B.banner(m, CFrame.new(x + 2.25, FL + HC - 0.4, bz + 1.1), 2.2, 5.2, if i % 2 == 0 then RED else "#1f3a6a", GOLD)
		end
	end
	local topY = FL + 1.3 + HC
	B.box(m, 40, 1.4, 3.2, c.X, topY, bz, MARBLE, M.Marble)
	noShadow(B.box(m, 40.2, 0.3, 3.3, c.X, topY + 0.5, bz, GOLD, M.Metal))
	-- frontão triangular com medalhão
	for _, sx in { -1, 1 } do
		local wd = B.wedge(m, Vector3.new(3.0, 4.2, 20), CFrame.new(c.X + sx * 10, topY + 1.4 + 2.1, bz) * CFrame.Angles(0, -sx * math.pi / 2, 0), MARBLE, M.Marble)
		wd.CastShadow = true
	end
	local med = noShadow(B.part(m, Vector3.new(0.3, 2.6, 2.6), CFrame.new(c.X, topY + 2.9, bz + 1.6) * CFrame.Angles(0, math.pi / 2, 0), GOLD, M.Metal, Enum.PartType.Cylinder))
	Anim.add(med, function(t)
		return CFrame.new(c.X, topY + 2.9, bz + 1.6) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.sin(t * 0.8) * 0.15, 0, 0)
	end)
	noShadow(B.ball(m, 1.2, c.X, topY + 2.9, bz + 1.8, RED, M.SmoothPlastic))
	-- pedestais e estátuas
	for i, sp in SPOTS do
		local x, z = c.X + sp.dx, c.Z + sp.dz
		local e = top[i]
		local hgt = sp.h
		B.box(m, 4.6, 0.3, 4.6, x, FL, z, MARBLE2, M.Marble)
		B.box(m, 4.0, hgt, 4.0, x, FL + 0.3, z, MARBLE, M.Marble)
		noShadow(B.box(m, 4.08, 0.14, 4.08, x, FL + 0.3 + hgt * 0.5, z, GOLD, M.Metal))
		local topP = FL + 0.3 + hgt
		if e then
			local rar = Data.RARITY[e.h.rarity]
			local col = Color3.fromHex(rar and rar.color or GOLD)
			-- anel de luz da raridade
			local ring = noShadow(B.part(m, Vector3.new(0.08, 3.6, 3.6), CFrame.new(x, topP + 0.05, z) * CFrame.Angles(0, 0, math.pi / 2), col, M.Neon, Enum.PartType.Cylinder))
			ring.Transparency = 0.35
			ring.CanQuery = false
			local ok, fig = pcall(Figure.build, m, e.hd.id, Data.equippedSkins[e.hd.id])
			if ok and fig then
				fig:PivotTo(CFrame.new(x, topP, z)) -- de frente para a entrada (+Z), como a placa
			end
			plate(m, Vector3.new(x, FL + 0.3 + hgt * 0.5, z + 2.6), e.h.name, e.hd.stars or 0, col)
			if i == 1 then
				-- coroa de louros dourada girando acima do 1º colocado
				for k = 0, 9 do
					local a = k / 10 * math.pi * 2
					local leaf = noShadow(B.part(m, Vector3.new(0.5, 0.16, 0.26), CFrame.new(x + math.cos(a) * 0.9, topP + 7.4, z + math.sin(a) * 0.9) * CFrame.Angles(0, -a, 0.3), GOLD, M.Metal))
					local off = CFrame.new(x, topP + 7.4, z):ToObjectSpace(leaf.CFrame)
					Anim.add(leaf, function(t)
						return CFrame.new(x, topP + 7.4 + math.sin(t * 1.6) * 0.2, z) * CFrame.Angles(0, t * 0.7, 0) * off
					end)
				end
			end
		else
			-- pedestal vago: pano cinza cobrindo
			noShadow(B.box(m, 2.4, 2.6, 2.4, x, topP, z, "#8a8a92", M.Fabric))
			noShadow(B.ball(m, 2.6, x, topP + 2.5, z, "#8a8a92", M.Fabric))
			noShadow(B.box(m, 2.6, 0.2, 2.6, x, topP + 0.4, z, RED, M.Fabric))
		end
	end
	-- braseiros na frente e vasos com louros
	brazier(m, c.X - W / 2 + 2, c.Z + D / 2 - 2)
	brazier(m, c.X + W / 2 - 2, c.Z + D / 2 - 2)
	for _, sx in { -1, 1 } do
		local x = c.X + sx * 6
		B.cyl(m, 1.4, 1.2, x, FL, c.Z + D / 2 - 2.5, MARBLE2, M.Marble)
		noShadow(B.ball(m, 1.8, x, FL + 2.0, c.Z + D / 2 - 2.5, "#3f6a34", M.Grass))
	end
	B.lamp(m, c.X - W / 2 - 1, c.Z + D / 2 + 1)
	B.lamp(m, c.X + W / 2 + 1, c.Z + D / 2 + 1)
	sign(m, Vector3.new(c.X, topY + 7, bz), "🎖️ Salão dos Heróis", function()
		if P.onTap then
			P.onTap()
		end
	end)
	m.Parent = parent
	return m
end

function P.update(parent: Instance?, s: any?)
	local show = parent ~= nil and s ~= nil
	local key = ""
	local top = {}
	if show then
		top = P.top(s)
		local parts = {}
		for _, e in top do
			table.insert(parts, e.hd.id .. ":" .. (Data.equippedSkins[e.hd.id] or "") .. ":" .. tostring(e.hd.stars or 0) .. ":" .. tostring(Models3D.has("heroi_" .. e.hd.id)))
		end
		key = table.concat(parts, "|") .. "#"
	end
	if show and model and key ~= shownKey then
		model:Destroy()
		model = nil
	end
	if show and not model then
		model = build(parent :: Instance, top)
		shownKey = key
	elseif not show and model then
		model:Destroy()
		model = nil
		shownKey = ""
	end
end

return P
