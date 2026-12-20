-- 7x Kingdom — estátua 3D de um comandante (a partir do mesmo "look" dos retratos)
-- Modelo em pé sobre um pedestal de pedra clara com frisos dourados e placa com o nome, olhando para +Z; base do
-- pedestal em y = 0, pés em y = 1 (topo do pedestal). Com o modelo do Blender enviado (Models3D "heroi_<id>") usa
-- ele, repintado com o uniforme vestido; sem ele, monta a estatueta por peças:
--   • uniforme da época: 1ª Guerra = capote longo trespassado e botas de montaria; 2ª Guerra = túnica de 4 bolsos,
--     cinto cruzado e quepe de copa alta; Guerra Fria = farda de lapela com gravata, calça reta e muitas fitas;
--   • acessório de assinatura (mapa, bastão de marechal, chibata, bengala, sabre, binóculo, cachimbo...);
--   • raridade: comum simples, raro com dourados, épico com capa e dragonas, lendário com capa longa, faixa,
--     pedestal ornamentado e brilho suave;
--   • animação barata (Anim): cabeça respirando e olhando ao redor, continência / aceno / dedo apontando de vez
--     em quando e capa balançando. Tudo relativo ao pedestal, então PivotTo do modelo continua valendo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Data"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Flag = require(script.Parent:WaitForChild("Flag"))
local Models3D = require(script.Parent:WaitForChild("Models3D"))

local Figure = {}
-- só para as fotos de teste: força o gesto da mão direita (0 = descanso, 1 = gesto completo)
Figure.forceGesture = nil :: number?
local M = Enum.Material
local V = Vector3.new

local PED_D = 3.64 -- diâmetro do pedestal (o mesmo do modelo do Blender)
local PT = 1.0 -- topo do pedestal
local GOLD = "#f0c04a"
local BRASS = "#b08d4a" -- botões dos comuns (latão fosco)
local MARBLE = "#ece6da"
local STONE = "#efe4cc" -- pedra clara do tambor
local STONE_LT = "#f7f0e0"
local STONE_DK = "#cdb991"
local DARK = "#221c18"
local BOOT = "#1c1613"
local LEATHER = "#5a3720"
local WHITE = "#f4f1ea"
local CRIMSON = "#a51d2d"

-- proporções realistas: pernas mais longas (o corpo acima do quadril sobe LEG_DL) e cabeça menor (HEAD_K, em volta
-- do pescoço). As peças são desenhadas nas medidas antigas e deformadas na hora de criar (warpCF).
local LEG_DL = 0.8
local LEG_HX = 0.86 -- corpo mais esguio (largura e profundidade)
local HEAD_K = 0.66
local LEG_Y0, LEG_HIP = PT + 0.25, PT + 1.86
local LEG_S = (LEG_HIP - LEG_Y0 + LEG_DL) / (LEG_HIP - LEG_Y0)
local NECK_Y = 4.42 -- base do pescoço nas medidas antigas
local function fy(y: number): number
	if y <= LEG_Y0 then
		return y
	elseif y <= LEG_HIP then
		return LEG_Y0 + (y - LEG_Y0) * LEG_S
	end
	return y + LEG_DL
end
-- deforma a peça: vertical seguindo fy (pernas longas) e horizontal × LEG_HX (corpo mais esguio). Bolas só mudam de
-- lugar e de tamanho; cilindros mantêm o corte redondo; caixas e cunhas são reortogonalizadas a partir do eixo mais
-- vertical.
local function warpCF(size: Vector3, cf: CFrame, shape: Enum.PartType?): (Vector3, CFrame)
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
	local H = LEG_HX
	local hy = 0.5 * (math.abs(r10) * size.X + math.abs(r11) * size.Y + math.abs(r12) * size.Z)
	if shape == Enum.PartType.Ball then
		return size * H, CFrame.new(x * H, fy(y), z * H, r00, r01, r02, r10, r11, r12, r20, r21, r22)
	end
	local k, ny = 1, fy(y)
	if hy > 1e-4 then
		local yb, yt = fy(y - hy), fy(y + hy)
		ny = (yb + yt) / 2
		k = (yt - yb) / (2 * hy)
	end
	local axes = { Vector3.new(r00, r10, r20), Vector3.new(r01, r11, r21), Vector3.new(r02, r12, r22) }
	local L = { size.X, size.Y, size.Z }
	local function deform(v: Vector3): Vector3
		return Vector3.new(v.X * H, v.Y * k, v.Z * H)
	end
	local i = 1
	if shape ~= Enum.PartType.Cylinder then
		for j = 2, 3 do
			if math.abs(axes[j].Y) > math.abs(axes[i].Y) then
				i = j
			end
		end
	end
	local newL = { L[1], L[2], L[3] }
	local dirs = {}
	for j = 1, 3 do
		local v = deform(axes[j])
		local len = v.Magnitude
		dirs[j] = v / len
		newL[j] = L[j] * len
	end
	if shape == Enum.PartType.Cylinder then
		-- corte redondo: o mesmo diâmetro nos dois eixos do corte
		local d = math.min(newL[2], newL[3])
		newL[2], newL[3] = d, d
	end
	local j1, j2 = (i % 3) + 1, ((i + 1) % 3) + 1
	local a2 = dirs[i]
	local b = (dirs[j1] - a2 * dirs[j1]:Dot(a2)).Unit
	local c = (dirs[j2] - a2 * dirs[j2]:Dot(a2) - b * dirs[j2]:Dot(b)).Unit
	local out = {}
	out[i], out[j1], out[j2] = a2, b, c
	local X, Y, Z = out[1], out[2], out[3]
	return Vector3.new(newL[1], newL[2], newL[3]), CFrame.new(x * H, ny, z * H, X.X, Y.X, Z.X, X.Y, Y.Y, Z.Y, X.Z, Y.Z, Z.Z)
end

local function darker(hex: string, k: number): Color3
	return Color3.fromHex(hex):Lerp(Color3.new(0, 0, 0), k)
end
local function lighter(hex: string, k: number): Color3
	return Color3.fromHex(hex):Lerp(Color3.new(1, 1, 1), k)
end
local function at(m: Instance, sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?, shape: Enum.PartType?): Part
	return B.part(m, V(sx, sy, sz), CFrame.new(x, y, z), color, mat, shape)
end
local function ball(m: Instance, d: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, V(d, d, d), CFrame.new(x, y, z), color, mat, Enum.PartType.Ball)
end
local function ballAt(m: Instance, d: number, p: Vector3, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, V(d, d, d), CFrame.new(p), color, mat, Enum.PartType.Ball)
end
-- cilindro em pé centrado em y
local function cylC(m: Instance, d: number, h: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, V(h, d, d), CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2), color, mat, Enum.PartType.Cylinder)
end
-- caixa de cantos arredondados (vista de cima): dois blocos cruzados e um cilindro em cada canto
local function rbox(m: Instance, w: number, h: number, d: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?, r: number): Part
	local core = at(m, w - 2 * r, h, d, x, y, z, color, mat)
	at(m, w, h, d - 2 * r, x, y, z, color, mat)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			cylC(m, 2 * r, h, x + sx * (w / 2 - r), y, z + sz * (d / 2 - r), color, mat)
		end
	end
	return core
end
-- disco virado para a frente (+Z): medalhas, lentes
local function disc(m: Instance, d: number, t: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, V(t, d, d), CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0), color, mat, Enum.PartType.Cylinder)
end
-- cilindro de a até b (braços, charuto, mapa)
local function limbCF(a: Vector3, b: Vector3): CFrame
	return CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
end
local function limb(m: Instance, a: Vector3, b: Vector3, d: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, V((b - a).Magnitude, d, d), limbCF(a, b), color, mat, Enum.PartType.Cylinder)
end
-- faixa chata de a até b, de frente para +Z (talabarte, lapelas, gravata)
local function bar(m: Instance, a: Vector3, b: Vector3, w: number, t: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, V(w, t, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b, V(0, 0, 1)), color, mat)
end
-- placa de a até b com a face virada para "n" (painéis da capa)
local function slab(m: Instance, a: Vector3, b: Vector3, w: number, t: number, n: Vector3, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, V(w, t, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b, n), color, mat)
end
-- prisma triangular com ângulo reto em a (b e c nas pontas dos catetos), espessura d
local function tri(m: Instance, a: Vector3, b: Vector3, c: Vector3, d: number, color: Color3 | string, mat: Enum.Material?): WedgePart
	local vz = (a - b).Unit
	local vy = (c - a).Unit
	local vx = vy:Cross(vz)
	local p = a + (b - a) / 2 + (c - a) / 2
	local cf = CFrame.new(p.X, p.Y, p.Z, vx.X, vy.X, vz.X, vx.Y, vy.Y, vz.Y, vx.Z, vy.Z, vz.Z)
	return B.wedge(m, V(d, (c - a).Magnitude, (b - a).Magnitude), cf, color, mat)
end
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- ---------------------------------------------------------------- assinatura de cada comandante
-- left = o que a mão esquerda segura; binoc = binóculo no peito; pistols = coldres; tunic = túnica simples de gola
-- alta; ike = jaqueta curta; open = gola aberta sem gravata; harness = suspensório com bolsas; cape = cor da capa;
-- gesture = gesto da mão direita ("point", "salute", "wave", "v"). Tudo neutro: nada de símbolos políticos.
local SIG: { [string]: { [string]: any } } = {
	pershing = { left = "crop" },
	haig = { left = "crop" },
	montgomery = { binoc = true },
	konev = { binoc = true },
	joffre = { left = "map" },
	brusilov = { left = "sabre" },
	bradley = { binoc = true },
	mascarenhas = { left = "map" },
	patton = { pistols = true },
	degaulle = { left = "gloves" },
	foch = { left = "baton" },
	rokossovsky = { left = "sabre" },
	slim = { left = "map" },
	zhukov = { binoc = true, left = "baton" },
	eisenhower = { ike = true, left = "map" },
	roosevelt = { cape = "#1f2740" },
	ataturk = { binoc = true },
	macarthur = { open = true },
	giap = { tunic = true, left = "map" },
	ridgway = { harness = true },
	marshall = { left = "map" },
	stalin = { tunic = true, pipe = true },
	churchill = { left = "cane", gesture = "v" },
	lawrence = { cape = "#3b2a1e" },
}
-- nome curto na placa do pedestal
local PLATE: { [string]: string } = { degaulle = "De Gaulle", mascarenhas = "Mascarenhas" }

type Ctx = {
	h: any,
	L: any,
	sig: { [string]: any },
	style: string, -- "ww1" | "ww2" | "cold" | "suit" | "robe"
	rar: number,
	gesture: string,
	seed: number,
	band: string,
	anchor: BasePart,
	K: CFrame, -- pedestal → espaço da figura (com o B.lift do momento da montagem)
	fig0: CFrame,
}

-- ---------------------------------------------------------------- animação relativa ao pedestal
local function animGroup(c: Ctx, parts: { Instance }, pivot: CFrame, rot: (number) -> CFrame)
	local anchor, K = c.anchor, c.K
	local pinv = pivot:Inverse() * c.fig0:Inverse()
	for _, p in parts do
		if p:IsA("BasePart") then
			local off = pinv * p.CFrame
			local base = K * pivot
			Anim.add(p, function(t: number)
				return anchor.CFrame * base * rot(t) * off
			end)
		end
	end
end

-- ---------------------------------------------------------------- modelo do Blender
local PAINT = { "pele", "cabelo", "uniforme", "chapeu", "faixa", "ouro", "escuro", "marmore" }
local function paintModel(mdl: Model, L: any)
	local faixa = (L.suit and L.tie) or L.band or (L.suit and "#7a1f1f" or "#3a3626")
	local cores: { [string]: { any } } = {
		pele = { L.skin or "#f0c9a8", M.SmoothPlastic },
		cabelo = { L.hair or "#5a4a3a", M.SmoothPlastic },
		uniforme = { L.uniform or "#56603e", M.Fabric },
		chapeu = { L.hatColor or "#444444", M.Fabric },
		faixa = { faixa, M.Fabric },
		ouro = { GOLD, M.Metal },
		escuro = { DARK, M.SmoothPlastic },
		marmore = { MARBLE, M.Marble },
	}
	for _, d in mdl:GetDescendants() do
		if d:IsA("BasePart") then
			for _, key in PAINT do
				if string.sub(d.Name, -#key - 1) == "_" .. key then
					local c = cores[key]
					d.Color = Color3.fromHex(c[1])
					d.Material = c[2]
					break
				end
			end
		end
	end
end

-- ---------------------------------------------------------------- pedestal
local function plateName(h: any): string
	return PLATE[h.id] or string.match(h.name, "(%S+)$") or h.name
end

local function pedestal(m: Instance, h: any): Part
	local rar = h.rarity
	local rc = Data.RARITY[rar].color
	local trim = rar >= 1 and GOLD or STONE_DK
	local trimMat = rar >= 1 and M.Metal or M.Marble
	local base = cylC(m, PED_D, 0.24, 0, 0.12, 0, STONE_DK, M.Marble) -- degrau de baixo
	cylC(m, 3.46, 0.06, 0, 0.27, 0, trim, trimMat) -- friso de baixo
	cylC(m, 3.06, 0.52, 0, 0.56, 0, STONE, M.Marble) -- tambor
	-- pilastras em volta do tambor (douradas a partir de épico); a da frente dá lugar à placa
	for i = 1, 7 do
		local a = i / 8 * math.pi * 2
		B.part(m, V(0.18, 0.5, 0.1), CFrame.new(math.sin(a) * 1.53, 0.56, math.cos(a) * 1.53) * CFrame.Angles(0, a, 0), rar >= 2 and GOLD or STONE_LT, rar >= 2 and M.Metal or M.Marble)
	end
	cylC(m, 3.38, 0.06, 0, 0.85, 0, trim, trimMat) -- friso de cima
	cylC(m, 3.46, 0.14, 0, 0.95, 0, STONE_LT, M.Marble) -- tampo
	-- placa com moldura e o nome
	at(m, 1.16, 0.36, 0.06, 0, 0.56, 1.545, rar >= 1 and GOLD or "#9c7a4a", M.Metal)
	local plate = at(m, 1.0, 0.24, 0.04, 0, 0.56, 1.58, "#3a2c1e", M.SmoothPlastic)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Placa"
	sg.Face = Enum.NormalId.Back -- +Z
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 120
	sg.LightInfluence = 1
	local tl = Instance.new("TextLabel")
	tl.BackgroundTransparency = 1
	tl.Size = UDim2.fromScale(1, 1)
	tl.Text = string.upper(plateName(h))
	tl.TextScaled = true
	tl.Font = Enum.Font.Garamond
	tl.TextColor3 = Color3.fromHex(rar >= 1 and GOLD or "#e8d9b5")
	tl.Parent = sg
	sg.Parent = plate
	-- pedrinha na cor da raridade em cima da placa
	ball(m, 0.17, 0, 0.78, 1.55, rc, M.Neon).CastShadow = false
	if rar >= 3 then
		-- ramos de louro dourados dos dois lados da placa
		for _, sx in { -1, 1 } do
			for i = 0, 2 do
				local p = B.part(m, V(0.2, 0.08, 0.05), CFrame.new(sx * (0.66 + i * 0.1), 0.46 + i * 0.1, 1.53 - i * 0.02) * CFrame.Angles(0, 0, sx * (0.9 - i * 0.25)), GOLD, M.Metal)
				p.CastShadow = false
			end
		end
	end
	if rar >= 2 then
		-- quatro pináculos dourados no degrau, nas diagonais
		for i = 0, 3 do
			local a = math.pi / 4 + i * math.pi / 2
			local x, z = math.sin(a) * 1.62, math.cos(a) * 1.62
			cylC(m, 0.2, 0.3, x, 0.39, z, GOLD, M.Metal)
			ball(m, 0.2, x, 0.6, z, GOLD, M.Metal)
		end
		-- brilho suave sob os pés
		local aura = cylC(m, 2.7, 0.02, 0, 1.025, 0, rc, M.Neon)
		aura.Transparency = 0.6
		aura.CastShadow = false
	end
	if rar >= 3 then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex(rc)
		light.Range = 7
		light.Brightness = 0.9
		light.Shadows = false
		light.Parent = plate
	end
	return base
end

-- ---------------------------------------------------------------- pernas
local function legs(m: Instance, c: Ctx)
	local L, st = c.L, c.style
	local uni = L.uniform
	if st == "robe" then
		cylC(m, 1.34, 1.8, 0, PT + 0.9, 0, uni, M.Fabric) -- túnica longa
		cylC(m, 1.42, 0.12, 0, PT + 0.08, 0, GOLD, M.Metal)
		bar(m, V(0, PT + 1.78, 0.68), V(0, PT + 0.14, 0.7), 0.07, 0.04, GOLD, M.Metal)
		for _, sx in { -0.28, 0.28 } do
			ball(m, 0.26, sx, PT + 0.08, 0.62, DARK)
		end
		return
	end
	-- calça reta (terno, Guerra Fria e jaqueta curta) ou culote com bota de montaria
	local straight = st == "suit" or st == "cold" or c.sig.ike == true
	for _, sx in { -1, 1 } do
		local x = sx * 0.3
		local fz = sx < 0 and 0.07 or 0 -- pé direito um pouco à frente
		if straight then
			cylC(m, 0.46, 1.7, x, PT + 1.0, fz * 0.5, uni, M.Fabric)
			if st == "cold" and c.rar >= 2 then
				-- listra dourada na lateral da calça
				at(m, 0.04, 1.4, 0.07, x + sx * 0.23, PT + 1.05, fz * 0.5, GOLD, M.Metal)
			end
			limb(m, V(x, PT + 0.13, fz - 0.12), V(x, PT + 0.13, fz + 0.22), 0.26, BOOT)
			ball(m, 0.27, x, PT + 0.135, fz + 0.24, BOOT)
		else
			cylC(m, 0.48, 0.85, x, PT + 1.43, fz * 0.4, uni, M.Fabric)
			ball(m, 0.64, x + sx * 0.04, PT + 1.4, fz * 0.4, uni, M.Fabric)
			cylC(m, 0.41, 0.9, x, PT + 0.6, fz, BOOT, M.SmoothPlastic)
			cylC(m, 0.47, 0.12, x, PT + 1.04, fz, BOOT, M.SmoothPlastic) -- boca da bota
			limb(m, V(x, PT + 0.14, fz - 0.16), V(x, PT + 0.14, fz + 0.24), 0.28, BOOT)
			ball(m, 0.31, x, PT + 0.15, fz + 0.25, BOOT)
			-- brilho de couro engraxado na canela
			local hl = at(m, 0.07, 0.5, 0.04, x - 0.07, PT + 0.68, fz + 0.2, "#4a4038", M.SmoothPlastic)
			hl.CastShadow = false
			if c.rar >= 1 then
				-- espora dourada
				ball(m, 0.1, x, PT + 0.18, fz - 0.2, GOLD, M.Metal).CastShadow = false
			end
		end
	end
end

-- ---------------------------------------------------------------- tronco
local RIB = { "#c8322b", "#3f8fd8", GOLD, "#2f7d4a", WHITE, "#7a3fa0" }

local function ribbons(m: Instance, c: Ctx, x0: number)
	local L, st = c.L, c.style
	local rows = 0
	if st == "ww1" then
		rows = c.rar >= 1 and 1 or 0
	elseif st == "ww2" then
		rows = c.rar >= 2 and 2 or (c.rar >= 1 and 1 or 0)
	elseif st == "cold" then
		rows = c.rar >= 2 and 3 or 2
	end
	if L.medals then
		rows = math.max(1, math.min(rows + 1, 3))
	end
	for j = 0, rows - 1 do
		for i = 0, 2 do
			local col = (i + j) % 3 == 0 and c.band or RIB[(i + j * 2) % #RIB + 1]
			local p = at(m, 0.1, 0.065, 0.04, x0 + i * 0.1 + j * 0.03, 3.98 + j * 0.075, 0.465, col, M.Fabric)
			p.CastShadow = false
		end
	end
end

local function hangingMedals(m: Instance, c: Ctx, suit: boolean)
	if not c.L.medals then
		return
	end
	local y = suit and 3.9 or 3.5
	for i = 0, suit and 1 or 2 do
		local x = (suit and 0.3 or 0.2) + i * 0.14
		at(m, 0.08, 0.12, 0.03, x, y + 0.11, 0.47, RIB[i + 1], M.Fabric).CastShadow = false
		disc(m, 0.15, 0.04, x, y, 0.48, GOLD, M.Metal).CastShadow = false
	end
end

-- lapelas abertas com camisa e gravata (terno e farda da Guerra Fria)
local function lapels(m: Instance, uni: string, shirt: string | Color3, tie: string?)
	for _, sx in { -1, 1 } do
		tri(m, V(0, 4.25, 0.46), V(sx * 0.27, 4.25, 0.46), V(0, 3.45, 0.46), 0.03, shirt)
		bar(m, V(sx * 0.36, 4.22, 0.475), V(sx * 0.1, 3.4, 0.475), 0.14, 0.04, darker(uni, 0.25), M.Fabric)
	end
	if tie then
		at(m, 0.12, 0.1, 0.07, 0, 4.2, 0.48, tie, M.Fabric)
		bar(m, V(0, 4.16, 0.475), V(0, 3.58, 0.475), 0.12, 0.04, tie, M.Fabric)
	end
end

local function torso(m: Instance, c: Ctx)
	local L, st = c.L, c.style
	local uni = L.uniform
	local suit = st == "suit"
	local robe = st == "robe"
	local band = c.band
	local rar = c.rar
	local btn = rar >= 1 and GOLD or BRASS
	local cw = suit and 1.44 or 1.56 -- largura do peito
	local ww = suit and 1.14 or 1.12 -- largura da cintura
	-- aba: capote longo (1ª Guerra), jaqueta curta (Eisenhower) ou aba normal da túnica / paletó
	if st == "ww1" then
		rbox(m, 1.3, 0.8, 0.94, 0, 2.5, 0, uni, M.Fabric, 0.3)
		rbox(m, 1.44, 0.34, 1.04, 0, 2.0, 0, uni, M.Fabric, 0.36) -- barra rodada do capote
		at(m, 0.04, 0.9, 0.05, 0, 2.22, 0.51, darker(uni, 0.35), M.Fabric) -- abertura da frente
		for _, sx in { -1, 1 } do
			at(m, 0.36, 0.08, 0.06, sx * 0.4, 2.62, 0.48, darker(uni, 0.12), M.Fabric) -- bolsos de lado
		end
	elseif c.sig.ike then
		rbox(m, 1.16, 0.18, 0.82, 0, 2.86, 0, darker(uni, 0.08), M.Fabric, 0.26) -- cós da jaqueta curta
		at(m, 0.2, 0.14, 0.06, 0, 2.86, 0.42, btn, M.Metal)
	elseif not robe then
		rbox(m, suit and 1.2 or 1.24, 0.55, suit and 0.82 or 0.88, 0, suit and 2.67 or 2.575, 0, uni, M.Fabric, 0.24)
		if st == "ww2" or st == "cold" then
			-- bolsos de baixo com aba e botão (túnica de 4 bolsos)
			for _, sx in { -1, 1 } do
				at(m, 0.36, 0.3, 0.05, sx * 0.37, 2.5, 0.445, uni, M.Fabric)
				at(m, 0.39, 0.1, 0.07, sx * 0.37, 2.65, 0.455, darker(uni, 0.1), M.Fabric)
				ball(m, 0.07, sx * 0.37, 2.63, 0.49, btn, M.Metal).CastShadow = false
			end
		end
	end
	rbox(m, ww, 0.45, 0.76, 0, 3.175, 0, uni, M.Fabric, 0.22)
	local chest = rbox(m, cw, 0.9, 0.9, 0, 3.8, 0, uni, M.Fabric, 0.26)
	chest.CastShadow = true
	-- afinando do peito para a cintura (lados, frente e costas) e caimento dos ombros
	for _, sx in { -1, 1 } do
		tri(m, V(sx * ww / 2, 3.36, 0), V(sx * cw / 2, 3.36, 0), V(sx * ww / 2, 2.98, 0), 0.76, uni, M.Fabric)
		tri(m, V(sx * 0.3, 4.24, 0), V(sx * (cw / 2 - 0.05), 4.24, 0), V(sx * 0.3, 4.42, 0), 0.7, uni, M.Fabric)
	end
	for _, sz in { -1, 1 } do
		tri(m, V(0, 3.36, sz * 0.38), V(0, 3.36, sz * 0.45), V(0, 3.0, sz * 0.38), ww, uni, M.Fabric)
	end
	for _, sx in { -1, 1 } do
		ball(m, suit and 0.56 or 0.66, sx * (cw / 2 - 0.02), 4.05, 0, uni, M.Fabric)
	end
	-- gola
	local lapel = suit or (st == "cold" and not c.sig.tunic)
	cylC(m, 0.64, st == "ww1" and 0.28 or 0.22, 0, 4.36, 0, lapel and WHITE or uni, M.Fabric)
	if suit then
		-- camisa branca em V, lapelas, gravata (ou gravata-borboleta com o charuto), botões e lenço
		if L.cigar then
			lapels(m, uni, WHITE, nil)
			for _, sx in { -1, 1 } do
				B.part(m, V(0.16, 0.12, 0.06), CFrame.new(sx * 0.08, 4.28, 0.49) * CFrame.Angles(0, 0, sx * 0.35), band, M.Fabric)
			end
			ball(m, 0.08, 0, 4.28, 0.51, band, M.Fabric)
		else
			lapels(m, uni, WHITE, band)
		end
		for _, y in { 3.12, 3.32 } do
			ball(m, 0.08, 0.04, y, 0.39, DARK)
		end
		B.part(m, V(0.16, 0.07, 0.04), CFrame.new(0.42, 3.9, 0.46) * CFrame.Angles(0, 0, 0.3), WHITE)
		hangingMedals(m, c, true)
		return
	end
	if robe then
		cylC(m, 1.36, 0.2, 0, PT + 1.85, 0, GOLD, M.Metal) -- cinto dourado
		bar(m, V(0.02, 4.22, 0.46), V(0.02, PT + 1.95, 0.39), 0.07, 0.04, GOLD, M.Metal)
		bar(m, V(0.52, 4.2, 0.47), V(-0.42, PT + 2.02, 0.4), 0.11, 0.04, band, M.Fabric)
		-- adaga curva no cinto
		limb(m, V(0.05, PT + 1.86, 0.72), V(0.14, PT + 1.58, 0.74), 0.11, GOLD, M.Metal)
		limb(m, V(0.14, PT + 1.58, 0.74), V(0.3, PT + 1.4, 0.72), 0.08, GOLD, M.Metal)
		ball(m, 0.15, 0.03, PT + 2.0, 0.72, GOLD, M.Metal)
		return
	end
	if st == "cold" then
		-- farda moderna: lapela com camisa e gravata (ou gola aberta), dois botões na cintura
		local shirt = lighter(uni, 0.55)
		lapels(m, uni, shirt, (not c.sig.open) and "#2a2620" or nil)
		for _, y in { 3.1, 3.32 } do
			ball(m, 0.09, 0.04, y, 0.4, btn, M.Metal).CastShadow = false
		end
		at(m, 1.14, 0.05, 0.8, 0, 2.86, 0, darker(uni, 0.15), M.Fabric) -- costura da cintura
	else
		-- cinto com fivela
		rbox(m, st == "ww1" and 1.36 or 1.24, 0.2, st == "ww1" and 0.98 or 0.9, 0, 2.85, 0, DARK, M.Leather, 0.25)
		at(m, 0.26, 0.18, 0.06, 0, 2.85, st == "ww1" and 0.49 or 0.45, btn, M.Metal)
		at(m, 0.12, 0.08, 0.06, 0, 2.85, st == "ww1" and 0.51 or 0.47, DARK)
		-- cinto cruzado (talabarte), menos na túnica simples
		if not c.sig.tunic and not c.sig.harness then
			bar(m, V(-0.55, 4.2, 0.465), V(0.46, 2.95, 0.42), 0.09, 0.04, DARK, M.Leather)
		end
		if st == "ww1" then
			-- capote trespassado: duas fileiras de botões e gola larga dobrada
			for _, sx in { -1, 1 } do
				for i, y in { 3.12, 3.5, 3.84, 4.12 } do
					ball(m, 0.1, sx * 0.2, y, i == 1 and 0.385 or 0.455, btn, M.Metal).CastShadow = false
				end
				tri(m, V(sx * 0.12, 4.3, 0.47), V(sx * 0.62, 4.3, 0.46), V(sx * 0.12, 3.86, 0.47), 0.04, darker(uni, 0.18), M.Fabric)
			end
		else
			for i, y in { 3.12, 3.52, 3.84, 4.12 } do
				ball(m, 0.1, 0.04, y, i == 1 and 0.385 or 0.455, btn, M.Metal).CastShadow = false
			end
			-- insígnias coloridas na gola
			for _, sx in { -1, 1 } do
				B.part(m, V(0.14, 0.12, 0.05), CFrame.new(sx * 0.18, 4.36, 0.31) * CFrame.Angles(0, sx * 0.5, 0), band, M.Fabric)
			end
		end
	end
	-- bolsos do peito com aba
	if st ~= "ww1" then
		for _, sx in { -1, 1 } do
			at(m, 0.32, 0.32, 0.06, sx * 0.36, 3.68, 0.46, uni, M.Fabric)
			at(m, 0.35, 0.1, 0.08, sx * 0.36, 3.84, 0.47, darker(uni, 0.08), M.Fabric)
			ball(m, 0.07, sx * 0.36, 3.82, 0.51, btn, M.Metal).CastShadow = false
		end
	end
	-- ombros: dragonas douradas a partir de épico; platinas de pano (com friso dourado no raro); Guerra Fria: passadeiras
	for _, sx in { -1, 1 } do
		if rar >= 2 then
			B.part(m, V(0.46, 0.08, 0.34), CFrame.new(sx * 0.72, 4.33, 0) * CFrame.Angles(0, 0, -sx * 0.3), GOLD, M.Metal)
			ball(m, 0.28, sx * 0.96, 4.22, 0, GOLD, M.Metal)
			-- franja da dragona
			B.part(m, V(0.06, 0.14, 0.32), CFrame.new(sx * 1.08, 4.1, 0) * CFrame.Angles(0, 0, -sx * 0.3), GOLD, M.Metal).CastShadow = false
		elseif st == "cold" then
			B.part(m, V(0.44, 0.07, 0.22), CFrame.new(sx * 0.7, 4.33, 0) * CFrame.Angles(0, 0, -sx * 0.3), rar >= 1 and GOLD or darker(uni, 0.3), rar >= 1 and M.Metal or M.Fabric)
		else
			B.part(m, V(0.42, 0.07, 0.22), CFrame.new(sx * 0.7, 4.33, 0) * CFrame.Angles(0, 0, -sx * 0.3), band, M.Fabric)
			ball(m, 0.08, sx * 0.55, 4.39, 0, btn, M.Metal).CastShadow = false
		end
	end
	ribbons(m, c, st == "ww1" and 0.3 or 0.22)
	hangingMedals(m, c, false)
	if rar >= 3 then
		-- grande medalha redonda do lado direito do peito
		disc(m, 0.24, 0.04, -0.36, 3.98, 0.47, GOLD, M.Metal)
		disc(m, 0.13, 0.05, -0.36, 3.98, 0.48, band, M.Fabric)
		-- faixa de honra atravessada no peito, presa por uma roseta dourada
		bar(m, V(0.62, 4.24, 0.46), V(-0.5, 2.98, 0.44), 0.22, 0.04, CRIMSON, M.Fabric)
		ball(m, 0.2, -0.46, 3.02, 0.47, GOLD, M.Metal)
	end
	if rar >= 2 then
		-- cordão dourado (alamar) do ombro direito ao peito
		local a, cpt = V(-0.64, 4.16, 0.38), V(-0.1, 4.02, 0.48)
		for _, mid in { V(-0.42, 3.6, 0.49), V(-0.5, 3.44, 0.48) } do
			limb(m, a, mid, 0.05, GOLD, M.Metal)
			limb(m, mid, cpt, 0.05, GOLD, M.Metal)
		end
	end
end

-- acessórios no corpo: binóculo, coldres, suspensório
local function gear(m: Instance, c: Ctx)
	local sig = c.sig
	if sig.binoc then
		for _, sx in { -1, 1 } do
			cylC(m, 0.17, 0.3, sx * 0.1, 3.36, 0.53, DARK)
			cylC(m, 0.19, 0.05, sx * 0.1, 3.2, 0.53, "#6a6a6a", M.Metal)
			bar(m, V(sx * 0.12, 3.52, 0.53), V(sx * 0.3, 4.3, 0.36), 0.05, 0.03, LEATHER, M.Leather)
		end
		at(m, 0.12, 0.08, 0.1, 0, 3.42, 0.53, DARK)
	end
	if sig.pistols then
		-- coldres de couro com cabo claro nos dois quadris
		for _, sx in { -1, 1 } do
			B.part(m, V(0.18, 0.38, 0.22), CFrame.new(sx * 0.66, 2.62, 0.16) * CFrame.Angles(0, 0, sx * 0.12), LEATHER, M.Leather)
			B.part(m, V(0.1, 0.18, 0.13), CFrame.new(sx * 0.69, 2.86, 0.2) * CFrame.Angles(0, 0, sx * 0.35), "#efe6cf", M.SmoothPlastic)
		end
	end
	if sig.harness then
		-- suspensório de lona com bolsas no cinto
		for _, sx in { -1, 1 } do
			bar(m, V(sx * 0.34, 4.28, 0.44), V(sx * 0.3, 2.95, 0.42), 0.1, 0.04, "#4a4630", M.Fabric)
		end
		for _, x in { -0.42, 0.42, 0.14 } do
			at(m, 0.22, 0.22, 0.12, x, 2.72, 0.48, "#55513a", M.Fabric)
		end
	end
end

-- ---------------------------------------------------------------- braços
local function armStatic(m: Instance, c: Ctx, s: Vector3, e: Vector3, w: Vector3)
	local uni = c.L.uniform
	local cuff = (c.rar >= 2 and c.style ~= "suit" and c.style ~= "robe") and GOLD or darker(uni, 0.1)
	local cuffMat = cuff == GOLD and M.Metal or M.Fabric
	local wristD = c.style == "robe" and 0.46 or 0.36
	limb(m, s, e, 0.42, uni, M.Fabric)
	ball(m, 0.39, e.X, e.Y, e.Z, uni, M.Fabric)
	limb(m, e, w, 0.36, uni, M.Fabric)
	limb(m, w + (e - w).Unit * 0.14, w, wristD + 0.04, cuff, cuffMat)
end

-- braço esquerdo (+X): parado, com o objeto de assinatura
local function leftArm(m: Instance, c: Ctx)
	local skin = c.L.skin
	local item = c.sig.left
	if item == "map" or item == "baton" or item == "crop" or item == "gloves" then
		armStatic(m, c, V(0.8, 4.1, -0.02), V(1.06, 3.36, -0.06), V(0.97, PT + 1.74, 0.12))
		local hp = V(0.95, PT + 1.63, 0.17)
		ballAt(m, 0.32, hp, skin)
		if item == "map" then
			-- mapa enrolado com pontas douradas
			local a, b = V(0.92, PT + 1.42, 0.72), V(0.99, PT + 1.78, -0.28)
			limb(m, a, b, 0.17, "#f1ead8")
			for _, p in { a, b } do
				limb(m, p + (b - a).Unit * -0.03, p + (b - a).Unit * 0.03, 0.19, GOLD, M.Metal)
			end
		elseif item == "baton" then
			-- bastão de marechal: azul com pontas douradas, para a frente
			local a, b = hp + V(0.02, -0.1, -0.16), hp + V(0.04, 0.22, 0.56)
			limb(m, a, b, 0.14, "#24336e", M.Fabric)
			for _, p in { a, b } do
				limb(m, p + (b - a).Unit * -0.04, p + (b - a).Unit * 0.04, 0.16, GOLD, M.Metal)
			end
			for k = 1, 2 do
				ballAt(m, 0.05, a:Lerp(b, 0.35 + k * 0.18) + V(0, 0.05, 0.03), GOLD, M.Metal).CastShadow = false
			end
		elseif item == "crop" then
			-- chibata de montaria
			limb(m, hp + V(0, 0.1, 0.12), hp + V(0.1, -0.8, -0.5), 0.06, LEATHER, M.Leather)
			ballAt(m, 0.09, hp + V(0, 0.12, 0.14), GOLD, M.Metal)
		else
			-- luvas brancas na mão
			B.part(m, V(0.12, 0.36, 0.2), CFrame.new(hp + V(0.03, -0.22, 0.06)) * CFrame.Angles(0.25, 0, 0.1), WHITE, M.Fabric)
		end
	elseif item == "cane" then
		-- mão apoiada na bengala
		armStatic(m, c, V(0.8, 4.1, -0.02), V(1.2, 3.42, 0.02), V(1.2, PT + 1.98, 0.42))
		local hp = V(1.22, PT + 1.9, 0.48)
		limb(m, hp + V(0.01, -0.04, 0.02), V(1.36, PT + 0.03, 0.7), 0.09, "#3a2414", M.Wood)
		limb(m, hp + V(-0.14, 0.08, -0.02), hp + V(0.08, 0.08, 0.02), 0.1, "#3a2414", M.Wood)
		cylC(m, 0.12, 0.06, 1.25, PT + 1.72, 0.52, GOLD, M.Metal)
		ballAt(m, 0.32, hp, skin)
	elseif item == "sabre" then
		-- mão no punho do sabre, bainha pendurada no quadril esquerdo
		armStatic(m, c, V(0.8, 4.1, -0.02), V(1.22, 3.42, -0.12), V(0.88, PT + 2.04, 0.24))
		limb(m, V(0.8, PT + 1.86, 0.2), V(0.94, PT + 0.36, -0.52), 0.12, "#3b3b40", M.Metal)
		ballAt(m, 0.13, V(0.94, PT + 0.36, -0.52), GOLD, M.Metal)
		limb(m, V(0.78, PT + 1.88, 0.22), V(0.84, PT + 2.14, 0.36), 0.08, GOLD, M.Metal)
		B.part(m, V(0.05, 0.28, 0.2), CFrame.new(0.78, PT + 2.02, 0.42) * CFrame.Angles(0.4, 0, 0), GOLD, M.Metal)
		ball(m, 0.32, 0.82, PT + 2.0, 0.3, skin)
	else
		-- mão no cinto
		armStatic(m, c, V(0.8, 4.1, -0.02), V(1.22, 3.42, -0.14), V(0.8, PT + 2.0, 0.02))
		ball(m, 0.32, 0.71, PT + 1.93, 0.05, skin)
	end
end

-- 2 ossos: ombro S, mão alvo W, comprimentos l1/l2, cotovelo puxado para "pole"
local function ik(S: Vector3, W: Vector3, l1: number, l2: number, pole: Vector3): (Vector3, Vector3)
	local d = W - S
	local dist = math.clamp(d.Magnitude, math.abs(l1 - l2) + 0.01, l1 + l2 - 0.01)
	local dir = d.Unit
	local a = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
	local hh = math.sqrt(math.max(l1 * l1 - a * a, 0))
	local pp = pole - dir * pole:Dot(dir)
	if pp.Magnitude < 1e-3 then
		pp = V(-1, 0, 0)
	end
	return S + dir * a + pp.Unit * hh, S + dir * dist
end

-- braço direito (-X): gesto animado (continência, aceno, sinal de V ou dedo apontando)
local function gestureArm(m: Instance, c: Ctx)
	local uni, skin = c.L.uniform, c.L.skin
	local kind = c.gesture
	local S = V(-0.8 * LEG_HX, 4.1 + LEG_DL, -0.02)
	local l1, l2 = 0.8, 0.72
	local up = V(0, LEG_DL, 0)
	local function sl(v: Vector3): Vector3
		return V(v.X * LEG_HX, v.Y, v.Z * LEG_HX)
	end
	local cuff = (c.rar >= 2 and c.style ~= "suit" and c.style ~= "robe") and GOLD or darker(uni, 0.1)
	local wristD = c.style == "robe" and 0.46 or 0.36
	local restW, restPole, upW, upPole
	if kind == "point" then
		-- aponta para a frente e de lado; no gesto, estica o braço mais para a frente
		restW, restPole = sl(V(-1.42, 4.28, 0.84)) + up, V(-0.6, -0.6, -0.4)
		upW, upPole = sl(V(-1.2, 4.42, 1.22)) + up, V(-1, -0.4, -0.2)
	elseif kind == "salute" then
		-- a mão vai até a aba do quepe (a cabeça agora é menor)
		restW, restPole = sl(V(-0.98, 2.76, 0.14)) + up, V(-0.3, 0, -1)
		upW, upPole = V(-0.42, NECK_Y + (5.4 - NECK_Y) * HEAD_K, 0.4) + up, V(-1, 0.1, 0.2)
	else -- aceno / V
		restW, restPole = sl(V(-0.98, 2.76, 0.14)) + up, V(-0.3, 0, -1)
		upW, upPole = sl(V(-1.28, 5.0, 0.42)) + up, V(-1, -0.6, 0)
	end
	local P = (kind == "point" and 6 or 9) + c.seed % 4
	local ph = (c.seed * 1.7) % P
	-- 0 = descanso, 1 = gesto completo (sobe, segura, desce)
	local function k(t: number): number
		local u = (t + ph) % P
		if u < 0.6 then
			return smooth(u / 0.6)
		elseif u < 2.4 then
			return 1
		elseif u < 3.0 then
			return 1 - smooth((u - 2.4) / 0.6)
		end
		return 0
	end
	local mk = Instance.new("Model")
	mk.Name = "Braco"
	mk.Parent = m
	local upper = B.part(mk, V(l1, 0.42, 0.42), CFrame.new(), uni, M.Fabric, Enum.PartType.Cylinder)
	local elbow = B.part(mk, V(0.39, 0.39, 0.39), CFrame.new(), uni, M.Fabric, Enum.PartType.Ball)
	local fore = B.part(mk, V(l2, 0.36, 0.36), CFrame.new(), uni, M.Fabric, Enum.PartType.Cylinder)
	local cf = B.part(mk, V(0.14, wristD + 0.04, wristD + 0.04), CFrame.new(), cuff, cuff == GOLD and M.Metal or M.Fabric, Enum.PartType.Cylinder)
	local hand = B.part(mk, V(0.3, 0.3, 0.3), CFrame.new(), skin, M.SmoothPlastic, Enum.PartType.Ball)
	-- o comprimento dos ossos é o do cálculo do braço (a deformação esguia só afina a grossura)
	upper.Size = V(l1, upper.Size.Y, upper.Size.Z)
	fore.Size = V(l2, fore.Size.Y, fore.Size.Z)
	local fingers: { Part } = {}
	if kind == "point" then
		table.insert(fingers, B.part(mk, V(0.26, 0.09, 0.09), CFrame.new(), skin, M.SmoothPlastic, Enum.PartType.Cylinder))
	elseif kind == "v" then
		for _ = 1, 2 do
			table.insert(fingers, B.part(mk, V(0.24, 0.08, 0.08), CFrame.new(), skin, M.SmoothPlastic, Enum.PartType.Cylinder))
		end
	end
	-- pose no espaço da figura; guarda o último tempo para calcular uma vez por quadro
	local lastT = -math.huge
	local pose: { [BasePart]: CFrame } = {}
	local function solve(t: number)
		if t == lastT then
			return
		end
		lastT = t
		local kk = Figure.forceGesture or (t < 0 and 0 or k(t))
		local W = restW:Lerp(upW, kk)
		if kind == "wave" and kk > 0.5 then
			W += V(math.sin(t * 9) * 0.13 * kk, 0, 0)
		end
		local E, Wr = ik(S, W, l1, l2, restPole:Lerp(upPole, kk))
		local dir = (Wr - E).Unit
		pose[upper] = limbCF(S, E)
		pose[elbow] = CFrame.new(E)
		pose[fore] = limbCF(E, Wr)
		pose[cf] = limbCF(Wr - dir * 0.14, Wr)
		local hp = Wr + dir * 0.1
		pose[hand] = CFrame.new(hp)
		if kind == "point" then
			pose[fingers[1]] = limbCF(hp, hp + dir * 0.3)
		elseif kind == "v" then
			local side = dir:Cross(V(0, 0, 1))
			side = side.Magnitude > 1e-3 and side.Unit or V(1, 0, 0)
			for i, f in fingers do
				local sg = i == 1 and -1 or 1
				pose[f] = limbCF(hp, hp + dir * 0.26 + side * sg * 0.08)
			end
		end
	end
	solve(-1)
	local fig0 = c.fig0
	for p, pcf in pose do
		p.CFrame = fig0 * pcf
	end
	local anchor, K = c.anchor, c.K
	for p, _ in pose do
		Anim.add(p, function(t: number)
			solve(t)
			return anchor.CFrame * K * pose[p]
		end)
	end
end

-- ---------------------------------------------------------------- capa (épico e lendário)
local function cape(m: Instance, c: Ctx)
	local st, rar = c.style, c.rar
	local long = rar >= 3 or st == "robe"
	local col = c.sig.cape or (st == "suit" and "#5c1a24") or (rar >= 3 and CRIMSON or "#5a2d8c")
	local trim = rar >= 3 or st == "robe"
	local top = 4.26
	local bot = long and PT + 0.32 or PT + 1.35
	local back = st == "ww1" and -0.56 or -0.5
	local flare = long and 0.42 or 0.26
	local mc = Instance.new("Model")
	mc.Name = "Capa"
	mc.Parent = m
	-- três painéis: costas e dois laterais que abraçam os ombros
	local panels = {
		{ a = V(0, top, back), b = V(0, bot, back - flare), w = 1.24, n = V(0, 0, -1) },
	}
	for _, sx in { -1, 1 } do
		table.insert(panels, {
			a = V(sx * 0.85, top - 0.04, back + 0.12),
			b = V(sx * 1.0, bot, back - flare + 0.08),
			w = 0.6,
			n = V(sx * 0.5, 0, -0.87).Unit,
		})
	end
	for i, pn in panels do
		local parts: { Instance } = {}
		local p = slab(mc, pn.a, pn.b, pn.w, 0.08, pn.n, col, M.Fabric)
		p.CastShadow = true
		table.insert(parts, p)
		local dirv = (pn.b - pn.a).Unit
		local wv = dirv:Cross(pn.n).Unit
		if trim then
			-- barra dourada embaixo e nas bordas da frente
			table.insert(parts, slab(mc, pn.b - dirv * 0.09 + pn.n * 0.02, pn.b + pn.n * 0.02, pn.w + 0.02, 0.09, pn.n, GOLD, M.Metal))
			if i > 1 then
				local edge = wv * (pn.w / 2) * (wv.Z > 0 and 1 or -1)
				table.insert(parts, slab(mc, pn.a + edge, pn.b + edge, 0.08, 0.1, pn.n, GOLD, M.Metal))
			end
		end
		local pivot = CFrame.lookAt(pn.a, pn.b, pn.n)
		local ph = c.seed * 0.37 + i * 0.6
		local amp = long and 0.05 or 0.035
		animGroup(c, parts, pivot, function(t: number)
			return CFrame.Angles(math.sin(t * 1.4 + ph) * amp - amp * 0.5, 0, 0)
		end)
	end
	-- fechos dourados nos ombros e gola alta atrás do pescoço (lendário de farda)
	for _, sx in { -1, 1 } do
		ball(m, 0.16, sx * 0.5, 4.32, 0.3, GOLD, M.Metal).CastShadow = false
	end
	if rar >= 3 and st ~= "robe" and st ~= "suit" then
		B.part(m, V(1.0, 0.42, 0.07), CFrame.new(0, 4.56, -0.36) * CFrame.Angles(0.35, 0, 0), col, M.Fabric)
		B.part(m, V(1.02, 0.06, 0.09), CFrame.new(0, 4.76, -0.44) * CFrame.Angles(0.35, 0, 0), GOLD, M.Metal).CastShadow = false
	end
end

-- ---------------------------------------------------------------- cabeça
local function head(m: Instance, c: Ctx)
	local L, h = c.L, c.h
	local skin, hair = L.skin, L.hair
	local rnd = L.round == true
	cylC(m, 0.42, 0.6, 0, 4.6, 0.02, skin)
	local hd = rnd and 1.2 or 1.14
	local hy = 5.3
	at(m, hd, hd, hd, 0, hy, 0, skin, M.SmoothPlastic, Enum.PartType.Ball)
	ball(m, rnd and 1.0 or 0.9, 0, 5.0, 0.02, skin) -- queixo e bochechas
	local skinC = Color3.fromHex(skin)
	local shade = skinC:Lerp(Color3.new(0, 0, 0), 0.18)
	local lipC = skinC:Lerp(Color3.fromHex("#9a4a40"), 0.55)
	for _, sx in { -1, 1 } do
		-- orelhas com a dobra interna
		ball(m, 0.26, sx * hd * 0.49, 5.24, -0.04, skin)
		ball(m, 0.13, sx * hd * 0.5, 5.24, 0.02, shade).CastShadow = false
		-- maçãs do rosto
		ball(m, 0.22, sx * 0.25, 5.13, 0.33, skin).CastShadow = false
	end
	-- testa e arco das sobrancelhas (sombra leve sobre os olhos)
	B.part(m, V(0.66, 0.1, 0.16), CFrame.new(0, 5.37, 0.47) * CFrame.Angles(-0.15, 0, 0), shade, M.SmoothPlastic).CastShadow = false
	-- nariz: ponte, ponta e narinas
	B.part(m, V(0.12, 0.3, 0.14), CFrame.new(0, 5.2, 0.55) * CFrame.Angles(0.32, 0, 0), skin, M.SmoothPlastic).CastShadow = false
	ball(m, 0.17, 0, 5.07, 0.6, skin).CastShadow = false
	for _, sx in { -1, 1 } do
		ball(m, 0.08, sx * 0.06, 5.03, 0.6, shade).CastShadow = false
	end
	-- olhos de proporção real: branco em amêndoa, íris escura e pálpebra de cima; sobrancelha fina
	local iris = L.eyes or "#3a2a1e"
	for _, sx in { -1, 1 } do
		B.part(m, V(0.2, 0.1, 0.08), CFrame.new(sx * 0.19, 5.26, 0.5), "#efe9e0", M.SmoothPlastic, Enum.PartType.Ball).CastShadow = false
		ball(m, 0.085, sx * 0.19, 5.26, 0.535, iris).CastShadow = false
		ball(m, 0.04, sx * 0.19, 5.26, 0.57, "#0e0e0e").CastShadow = false
		B.part(m, V(0.23, 0.045, 0.07), CFrame.new(sx * 0.19, 5.31, 0.51) * CFrame.Angles(0, 0, -sx * 0.06), shade).CastShadow = false
		B.part(m, V(0.27, 0.05, 0.07), CFrame.new(sx * 0.2, 5.41, 0.52) * CFrame.Angles(0, 0, sx * 0.12), hair).CastShadow = false
	end
	-- boca neutra e séria: lábio de cima fino, lábio de baixo um pouco mais cheio
	at(m, 0.22, 0.03, 0.05, 0, 4.94, 0.47, lipC:Lerp(Color3.new(0, 0, 0), 0.25))
	at(m, 0.18, 0.05, 0.05, 0, 4.905, 0.46, lipC)
	-- covinha do queixo
	ball(m, 0.07, 0, 4.82, 0.45, shade).CastShadow = false
	-- bigode
	if L.must == "small" then
		at(m, 0.2, 0.08, 0.08, 0, 5.0, 0.49, hair)
	elseif L.must then
		local big = L.must == "big"
		for _, sx in { -1, 1 } do
			B.part(m, V(big and 0.3 or 0.2, big and 0.14 or 0.1, 0.1), CFrame.new(sx * (big and 0.14 or 0.1), 4.99, 0.48) * CFrame.Angles(0, 0, -sx * (big and 0.35 or 0.25)), hair)
		end
	end
	-- óculos
	if L.glasses or L.shades then
		for _, sx in { -1, 1 } do
			local g = disc(m, 0.28, 0.03, sx * 0.2, 5.27, 0.61, L.shades and "#111111" or "#1b1b1b", L.shades and M.SmoothPlastic or M.Glass)
			g.Transparency = L.shades and 0 or 0.5
			bar(m, V(sx * 0.33, 5.3, 0.52), V(sx * 0.55, 5.3, 0.02), 0.03, 0.03, L.shades and GOLD or "#1b1b1b", L.shades and M.Metal or nil)
		end
		at(m, 0.12, 0.03, 0.03, 0, 5.3, 0.62, L.shades and GOLD or "#1b1b1b", L.shades and M.Metal or nil)
	end
	-- charuto / cachimbo / piteira, de lado para aparecer de frente
	if L.cigar then
		limb(m, V(0.1, 4.93, 0.45), V(0.46, 4.86, 0.66), 0.11, "#6b3e1f")
		local e = ball(m, 0.09, 0.47, 4.86, 0.67, "#ff7a2a", M.Neon)
		e.CastShadow = false
	elseif L.pipe then
		-- cachimbo de sabugo
		limb(m, V(0.1, 4.92, 0.45), V(0.42, 4.76, 0.62), 0.06, "#3a2a1e")
		cylC(m, 0.18, 0.26, 0.46, 4.84, 0.64, "#e8dcb0", M.Wood)
	elseif c.sig.pipe then
		-- cachimbo curvo de madeira escura
		limb(m, V(0.1, 4.92, 0.45), V(0.36, 4.8, 0.6), 0.06, "#2a1c14")
		cylC(m, 0.16, 0.2, 0.4, 4.86, 0.62, "#5a3520", M.Wood)
	elseif L.holder then
		limb(m, V(0.1, 4.93, 0.45), V(0.5, 5.13, 0.66), 0.05, "#1b1b1b")
		limb(m, V(0.5, 5.13, 0.66), V(0.6, 5.2, 0.71), 0.07, WHITE)
	end
	-- cabelo
	local hat = L.hat or "none"
	if hat == "keffiyeh" then
		-- nada: o pano cobre
	elseif L.bald then
		for _, sx in { -1, 1 } do
			ball(m, 0.26, sx * 0.52, 5.32, -0.12, hair)
		end
		ball(m, 0.8, 0, 5.25, -0.22, hair)
	elseif hat == "none" then
		ball(m, L.volume and 1.24 or 1.2, 0, 5.42, -0.1, hair)
		-- topete penteado de lado (rolo de cabelo na testa)
		local d = L.volume and 0.4 or 0.32
		B.part(m, V(0.78, d, d), CFrame.new(-0.06, 5.74, 0.24) * CFrame.Angles(0, 0.15, 0.12), hair, M.SmoothPlastic, Enum.PartType.Cylinder)
	else
		for _, sx in { -1, 1 } do
			ball(m, 0.22, sx * 0.52, 5.38, -0.08, hair)
		end
		ball(m, 0.85, 0, 5.4, -0.2, hair)
	end
	-- chapéus
	local hc = L.hatColor or "#444444"
	local band = L.band or "#2a2a2a"
	local rar = c.rar
	local cord = rar >= 1 and GOLD or DARK
	local cordMat = rar >= 1 and M.Metal or M.Leather
	if hat == "peaked" then
		local era = h.era
		cylC(m, 1.2, 0.2, 0, 5.7, 0, band, M.Fabric)
		if era == "ww1" then
			-- quepe macio e baixo da Grande Guerra
			cylC(m, 1.46, 0.18, 0, 5.87, -0.02, hc, M.Fabric)
			B.part(m, V(0.92, 0.06, 0.38), CFrame.new(0, 5.62, 0.66) * CFrame.Angles(0.35, 0, 0), "#161616")
			ball(m, 0.16, 0, 5.84, 0.72, cord == GOLD and GOLD or BRASS, M.Metal)
		else
			-- copa alta levantada na frente; na Guerra Fria, copa grande e pala bordada
			local big = era == "cold"
			cylC(m, 1.38, 0.12, 0, 5.84, -0.02, hc, M.Fabric)
			cylC(m, big and 1.8 or 1.6, 0.18, 0, 5.97, -0.06, hc, M.Fabric)
			B.part(m, V(big and 1.3 or 1.1, 0.34, 0.2), CFrame.new(0, 6.02, big and 0.66 or 0.58) * CFrame.Angles(-0.35, 0, 0), hc, M.Fabric)
			B.part(m, V(big and 1.05 or 0.95, 0.06, 0.46), CFrame.new(0, 5.62, 0.7) * CFrame.Angles(0.3, 0, 0), "#161616")
			ball(m, 0.2, 0, 5.98, big and 0.82 or 0.74, GOLD, M.Metal)
			if big and rar >= 1 then
				-- folhas douradas bordadas na pala
				for _, sx in { -1, 1 } do
					B.part(m, V(0.36, 0.03, 0.08), CFrame.new(sx * 0.24, 5.66, 0.82) * CFrame.Angles(0.3, 0, -sx * 0.12), GOLD, M.Metal).CastShadow = false
				end
			end
		end
		B.part(m, V(1.0, 0.05, 0.05), CFrame.new(0, 5.67, 0.6), cord, cordMat, Enum.PartType.Cylinder).CastShadow = false
	elseif hat == "kepi" then
		cylC(m, 1.14, 0.62, 0, 5.89, 0.02, hc, M.Fabric)
		cylC(m, 1.19, 0.12, 0, 5.64, 0.02, GOLD, M.Metal)
		-- galões dourados: mais voltas quanto maior a raridade
		for i = 1, math.clamp(rar + 1, 1, 3) do
			cylC(m, 1.16, 0.04, 0, 5.74 + i * 0.09, 0.02, GOLD, M.Metal)
		end
		B.part(m, V(0.85, 0.05, 0.38), CFrame.new(0, 5.6, 0.66) * CFrame.Angles(0.45, 0, 0), "#161616")
		ball(m, 0.12, 0, 6.2, 0.02, GOLD, M.Metal)
	elseif hat == "beret" then
		B.part(m, V(0.24, 1.46, 1.46), CFrame.new(0.15, 5.86, -0.02) * CFrame.Angles(0, 0, math.pi / 2 - 0.3), hc, M.Fabric, Enum.PartType.Cylinder)
		cylC(m, 1.18, 0.12, 0, 5.7, 0, hc, M.Fabric)
		ball(m, 0.15, -0.28, 5.78, 0.5, GOLD, M.Metal)
		ball(m, 0.12, -0.06, 5.8, 0.55, "#c9c9c9", M.Metal) -- segundo distintivo
	elseif hat == "helmet" then
		ball(m, 1.3, 0, 5.72, 0, hc, M.Metal)
		cylC(m, 1.52, 0.07, 0, 5.58, 0, hc, M.Metal)
		for i = -1, 1 do
			ball(m, 0.09, i * 0.16, 6.0, 0.57, WHITE).CastShadow = false
		end
		-- jugular de couro
		for _, sx in { -1, 1 } do
			bar(m, V(sx * 0.6, 5.56, 0.05), V(sx * 0.42, 4.86, 0.3), 0.05, 0.03, LEATHER, M.Leather).CastShadow = false
		end
	elseif hat == "garrison" then
		B.part(m, V(0.5, 0.32, 1.24), CFrame.new(0.08, 5.92, 0) * CFrame.Angles(0, 0, -0.2), hc, M.Fabric)
		B.part(m, V(0.05, 0.05, 1.24), CFrame.new(0.11, 6.08, 0) * CFrame.Angles(0, 0, -0.2), cord, cordMat)
	elseif hat == "bowler" then
		cylC(m, 1.18, 0.14, 0, 5.67, 0, DARK)
		ball(m, 1.18, 0, 5.86, 0, hc)
		cylC(m, 1.64, 0.07, 0, 5.6, 0, hc)
	elseif hat == "kalpak" then
		cylC(m, 1.24, 0.78, 0, 5.97, 0, hc, M.Fabric)
		cylC(m, 1.1, 0.06, 0, 6.38, 0, darker(hc, 0.15), M.Fabric)
	elseif hat == "pith" then
		ball(m, 1.32, 0, 5.76, 0, hc, M.Fabric)
		cylC(m, 2.0, 0.07, 0, 5.55, 0, hc, M.Fabric)
		cylC(m, 1.32, 0.12, 0, 5.64, 0, band, M.Fabric)
		ball(m, 0.16, 0, 5.82, 0.66, GOLD, M.Metal)
	elseif hat == "keffiyeh" then
		ball(m, 1.3, 0, 5.45, -0.15, hc, M.Fabric)
		for _, sx in { -1, 1 } do
			B.part(m, V(0.16, 1.1, 0.7), CFrame.new(sx * 0.62, 5.0, -0.1) * CFrame.Angles(0, 0, sx * 0.1), hc, M.Fabric)
		end
		B.part(m, V(1.2, 1.2, 0.18), CFrame.new(0, 4.95, -0.5) * CFrame.Angles(-0.12, 0, 0), hc, M.Fabric)
		for i = 0, 1 do
			cylC(m, 1.28, 0.07, 0, 5.72 + i * 0.1, -0.15, band, M.Fabric)
		end
	end
end

-- mastro atrás: bandeira oficial das 5 nações jogáveis; dos demais, o estandarte da era
local function banner(m: Instance, h: any)
	local era = Data.ERA_COLOR[h.era] or "#56603e"
	local px, pz = -1.2, -1.1
	local top = 7.0 + LEG_DL * 0.4
	B.cyl(m, 0.12, top, px, PT, pz, "#c9c9c9", M.Metal)
	B.ball(m, 0.3, px, PT + top + 0.1, pz, GOLD, M.Metal)
	local nid = Flag.fromCountry(h.from)
	if nid then
		local fh = 2.3 / Flag.ratio(nid)
		local fl = B.part(m, V(2.3, fh, 0.08), CFrame.new(px + 1.2, PT + top - 0.15 - fh / 2, pz), Flag.main(nid), M.Fabric)
		fl.CastShadow = false
		Flag.cloth(fl, nid, 0, 1, true)
	else
		local fl = B.part(m, V(2.2, 1.5, 0.08), CFrame.new(px + 1.15, PT + top - 0.9, pz), era, M.Fabric)
		fl.CastShadow = false
		B.part(m, V(0.5, 0.5, 0.1), CFrame.new(px + 1.15, PT + top - 0.9, pz + 0.05) * CFrame.Angles(0, 0, math.pi / 4), GOLD, M.Metal)
	end
end

local function styleOf(h: any, L: any, sig: { [string]: any }): string
	if L.hat == "keffiyeh" then
		return "robe"
	elseif L.suit then
		return "suit"
	elseif sig.tunic then
		return "ww2"
	elseif h.era == "ww1" or h.era == "cold" then
		return h.era
	end
	return "ww2"
end

local function gestureOf(h: any, L: any, sig: { [string]: any }): string
	if sig.gesture then
		return sig.gesture
	elseif L.suit then
		return "wave"
	end
	local role = h.role or ""
	if string.find(role, "Ataque", 1, true) or string.find(role, "Emboscada", 1, true) then
		return "point"
	end
	return "salute"
end

function Figure.build(parent: Instance, heroId: string, skinId: string?): Model
	local h = Data.heroById(heroId)
	local L = Data.lookFor(heroId, skinId)
	local m = Instance.new("Model")
	m.Name = "Comandante"
	local rar = Data.RARITY[h.rarity].color
	local mdl = Models3D.place("heroi_" .. heroId, CFrame.new(), PED_D)
	if mdl then
		paintModel(mdl, L)
		mdl.Parent = m
	else
		local anchor = pedestal(m, h)
		local sig = SIG[heroId] or {}
		local seed = 0
		for i = 1, #heroId do
			seed += string.byte(heroId, i)
		end
		local fig0 = CFrame.new(0, B.lift, 0)
		local c: Ctx = {
			h = h,
			L = L,
			sig = sig,
			style = styleOf(h, L, sig),
			rar = h.rarity,
			gesture = gestureOf(h, L, sig),
			seed = seed,
			band = (L.suit and L.tie) or L.band or (L.suit and "#7a1f1f" or "#3a3626"),
			anchor = anchor,
			K = anchor.CFrame:Inverse() * fig0,
			fig0 = fig0,
		}
		-- corpo montado nas medidas antigas e deformado na criação de cada peça (pernas longas)
		local part0, wedge0 = B.part, B.wedge
		B.part = function(parent: Instance, size: Vector3, cf: CFrame, color: Color3 | string, material: Enum.Material?, shape: Enum.PartType?): Part
			local s2, c2 = warpCF(size, cf, shape)
			return part0(parent, s2, c2, color, material, shape)
		end
		B.wedge = function(parent: Instance, size: Vector3, cf: CFrame, color: Color3 | string, mat: Enum.Material?): WedgePart
			local s2, c2 = warpCF(size, cf, nil)
			return wedge0(parent, s2, c2, color, mat)
		end
		local okBuild, err = pcall(function()
			legs(m, c)
			torso(m, c)
			gear(m, c)
			leftArm(m, c)
			gestureArm(m, c)
			if h.rarity >= 2 or sig.cape then
				cape(m, c)
			end
		end)
		B.part, B.wedge = part0, wedge0
		if not okBuild then
			error(err)
		end
		-- cabeça num modelo próprio (tamanho realista, em volta do pescoço): respira e olha devagar para os lados
		local hm = Instance.new("Model")
		hm.Name = "Cabeca"
		hm.Parent = m
		head(hm, c)
		local neck = fig0 * CFrame.new(0, NECK_Y, 0.02)
		for _, p in hm:GetChildren() do
			if p:IsA("BasePart") then
				local rel = neck:ToObjectSpace(p.CFrame)
				p.Size = p.Size * HEAD_K
				p.CFrame = neck * CFrame.new(0, LEG_DL, 0) * CFrame.new(rel.Position * HEAD_K) * (CFrame.new(-rel.Position) * rel)
			end
		end
		local ph = seed * 0.53
		animGroup(c, hm:GetChildren(), CFrame.new(0, NECK_Y + LEG_DL + 0.1, 0), function(t: number)
			return CFrame.new(0, math.sin(t * 1.6 + ph) * 0.025, 0) * CFrame.Angles(math.sin(t * 0.7 + ph) * 0.03, math.sin(t * 0.37 + ph) * 0.16, 0)
		end)
	end
	-- anel na cor da raridade em volta da base
	local ring = cylC(m, PED_D + 0.1, 0.07, 0, 0.05, 0, rar, M.Neon)
	ring.CastShadow = false
	banner(m, h)
	m.WorldPivot = CFrame.new()
	m.Parent = parent
	return m
end

return Figure
