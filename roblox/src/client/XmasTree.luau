-- 7x Kingdom — Árvore de Natal da cidade (3D, só no Natal, 15/12 a 6/1): ao sul dos trilhos, entre o Laboratório e
-- a estação, um pinheiro gigante de cinco camadas sobre um tablado de neve, com cordão de luzinhas que piscam, bolas
-- coloridas que aparecem conforme as Luzes da Árvore (uma por árvore acesa na temporada, até 24) e uma estrela que só
-- brilha de verdade quando a estrela do topo é pega. Crianças dançam de mãos dadas em volta, há presentes, bonecos
-- de neve e lampiões. Tocar abre as Luzes da Árvore. Só visual.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(73, 0, 216)
P.HQ = 3
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil
local shown = ""

local BULBS = { "#ff4a4a", "#ffd84a", "#4ad96a", "#4aa8ff", "#ff7ae0" }
local BALLS = { "#d42a2a", "#e8b030", "#2a6ad4", "#c0c8d8", "#a02ad4", "#2aa04a" }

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

-- boneco de neve: três bolas, nariz de cenoura, chapéu
local function snowman(m: Model, x: number, z: number, s: number)
	noShadow(B.ball(m, 2.2 * s, x, 1.3 * s, z, "#f6f8ff", M.Snow))
	noShadow(B.ball(m, 1.6 * s, x, 2.9 * s, z, "#f6f8ff", M.Snow))
	noShadow(B.ball(m, 1.1 * s, x, 4.1 * s, z, "#f6f8ff", M.Snow))
	noShadow(B.part(m, Vector3.new(0.6 * s, 0.18 * s, 0.18 * s), CFrame.new(x + 0.75 * s, 4.1 * s, z), "#ff8a1a", M.SmoothPlastic))
	noShadow(B.cyl(m, 1.2 * s, 0.15 * s, x, 4.55 * s, z, "#1a1a1a", M.SmoothPlastic))
	noShadow(B.cyl(m, 0.8 * s, 0.7 * s, x, 4.65 * s, z, "#1a1a1a", M.SmoothPlastic))
	noShadow(B.part(m, Vector3.new(1.5 * s, 0.25 * s, 1.5 * s), CFrame.new(x, 3.55 * s, z), "#d42a2a", M.Fabric))
end

local function build(parent: Instance, hung: number, star: boolean): Model
	local m = Instance.new("Model")
	m.Name = "ArvoreDeNatal"
	m:SetAttribute("Tap", "lights")
	local c = P.POS
	-- tablado de neve redondo com borda de pedra
	B.box(m, 22, 0.3, 24, c.X, 0.02, c.Z, "#dfe8f2", M.Snow)
	noShadow(B.cyl(m, 17, 0.5, c.X, 0.3, c.Z, "#b8b0a0", M.Cobblestone))
	noShadow(B.cyl(m, 16, 0.6, c.X, 0.35, c.Z, "#f2f6ff", M.Snow))
	-- tronco e camadas do pinheiro: cada camada é uma "saia" (três discos afinando) e a de cima começa no meio
	-- da de baixo, formando o recorte de pinheiro
	B.cyl(m, 2, 3, c.X, 0.9, c.Z, "#5a3a1e", M.Wood)
	local y = 2.6
	local D, h = 13.5, 3.4
	local tiers = {}
	for i = 1, 6 do
		B.cyl(m, D, h * 0.34, c.X, y, c.Z, if i % 2 == 0 then "#1f6a32" else "#1a5e2c", M.Grass)
		B.cyl(m, D * 0.74, h * 0.33, c.X, y + h * 0.34, c.Z, "#24783a", M.Grass)
		B.cyl(m, D * 0.48, h * 0.33, c.X, y + h * 0.67, c.Z, "#2a8a42", M.Grass)
		noShadow(B.cyl(m, D + 0.2, 0.22, c.X, y + h * 0.34 - 0.2, c.Z, "#f2f6ff", M.Snow))
		table.insert(tiers, { y = y, D = D, h = h })
		y += h * 0.55
		D *= 0.76
		h *= 0.9
	end
	y += 1.2
	-- cordão de luzinhas na borda de cada camada: piscam pulando para dentro e para fora
	local k = 0
	for ti, T in tiers do
		local r = T.D / 2 + 0.12
		local n = math.floor(r * 3.2)
		for j = 0, n - 1 do
			k += 1
			local a = j / n * math.pi * 2 + ti * 0.4
			local pos = Vector3.new(c.X + math.cos(a) * r, T.y + T.h * 0.34 + 0.15, c.Z + math.sin(a) * r)
			local bulb = noShadow(B.ball(m, 0.5, pos.X, pos.Y, pos.Z, BULBS[k % #BULBS + 1], M.Neon))
			local base = bulb.CFrame
			local out = Vector3.new(math.cos(a), 0, math.sin(a)) * 0.7
			local ph = k * 1.7
			Anim.add(bulb, function(t)
				return if math.sin(t * 3 + ph) > -0.2 then base else base - out
			end)
		end
	end
	-- bolas de enfeite: uma por árvore acesa na temporada, na borda do disco do meio de cada camada
	for i = 1, math.min(hung, 24) do
		local T = tiers[((i - 1) % #tiers) + 1]
		local a = i * 2.4
		local r = T.D * 0.74 / 2 + 0.3
		noShadow(B.ball(m, 0.8, c.X + math.cos(a) * r, T.y + T.h * 0.5, c.Z + math.sin(a) * r, BALLS[(i % #BALLS) + 1], M.Glass))
	end
	-- estrela do topo: gira sempre; brilha forte só com a estrela pega
	local sy = y + 1
	local starParts = {}
	for j = 0, 4 do
		local p = noShadow(B.part(m, Vector3.new(0.35, 1.5, 0.35), CFrame.new(c.X, sy, c.Z) * CFrame.Angles(0, 0, j * math.pi * 2 / 5) * CFrame.new(0, 0.65, 0), if star then "#ffe24a" else "#b89a40", if star then M.Neon else M.Metal))
		table.insert(starParts, p)
	end
	table.insert(starParts, noShadow(B.ball(m, 0.9, c.X, sy, c.Z, if star then "#fff3a0" else "#c8a850", if star then M.Neon else M.Metal)))
	for _, p in starParts do
		Anim.orbit(p, CFrame.new(c.X, sy, c.Z), 0.9)
	end
	-- presentes embaixo da árvore
	local gifts = { { -5.4, 2, "#d42a2a", "#ffd84a" }, { -3.8, 5, "#2a6ad4", "#f2f6ff" }, { 4.6, 3, "#2aa04a", "#d42a2a" }, { 5.2, -1, "#a02ad4", "#ffd84a" }, { 0.5, 6.2, "#e8b030", "#2aa04a" } }
	for _, g in gifts do
		local s = 1.2 + (#g[3] % 3) * 0.2
		local gx, gz = c.X + g[1], c.Z + g[2]
		B.box(m, s, s, s, gx, 0.95, gz, g[3], M.SmoothPlastic, 0.3)
		noShadow(B.part(m, Vector3.new(s + 0.04, s + 0.04, 0.22), CFrame.new(gx, 0.95 + s / 2, gz) * CFrame.Angles(0, 0.3, 0), g[4], M.Fabric))
		noShadow(B.part(m, Vector3.new(0.22, s + 0.04, s + 0.04), CFrame.new(gx, 0.95 + s / 2, gz) * CFrame.Angles(0, 0.3, 0), g[4], M.Fabric))
	end
	-- crianças dançando em roda (cada uma segue o círculo)
	local cols = { "#d42a2a", "#2a6ad4", "#2aa04a", "#e8b030", "#a02ad4", "#ff7ae0" }
	local ring = {}
	for j = 0, 11 do
		local a = j / 12 * math.pi * 2
		table.insert(ring, Vector3.new(c.X + math.cos(a) * 9.3, 0, c.Z + math.sin(a) * 9.3))
	end
	local per = 2 * math.pi * 9.3
	for j = 0, 5 do
		local kid = B.soldier(m, CFrame.new(ring[1]), cols[j + 1])
		Anim.path(kid, ring, 2.4, 0.32, j * per / 6)
	end
	snowman(m, c.X - 9.4, c.Z + 9.6, 0.8)
	snowman(m, c.X + 9.6, c.Z - 9.4, 0.7)
	B.lamp(m, c.X - 10, c.Z - 10)
	B.lamp(m, c.X + 10, c.Z + 10)
	sign(m, Vector3.new(c.X, sy + 4, c.Z), string.format("🎄 Luzes da Árvore %d/24", math.min(hung, 24)), "#1f6a32", function()
		if P.onTap then
			P.onTap()
		end
	end)
	m.Parent = parent
	return m
end

function P.update(parent: Instance?, hq: number?, hung: number?, star: boolean?)
	local show = parent ~= nil and (hq or 0) >= P.HQ and G.xmasOn()
	local key = string.format("%d:%s", hung or 0, tostring(star == true))
	if show and model and key ~= shown then
		model:Destroy()
		model = nil
	end
	if show and not model then
		model = build(parent :: Instance, hung or 0, star == true)
		shown = key
	elseif not show and model then
		model:Destroy()
		model = nil
	end
end

return P
