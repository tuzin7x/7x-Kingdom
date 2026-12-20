-- 7x Kingdom — retratos dos comandantes na interface.
-- Com o retrato do Blender enviado (Shared/ImageIds: retrato_<id>) mostra a imagem; sem ela, ou com um uniforme
-- vestido, desenha o retrato com Frames a partir do "look" (chapéu, bigode, óculos, charuto, medalhas).
-- Fundo em degradê da cor da nação (ou da era), auréola atrás da cabeça e moldura dourada.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local Flag = require(script.Parent.Parent:WaitForChild("Flag"))

local okIds, ImageIds = pcall(function()
	return require(Shared:WaitForChild("ImageIds"))
end)
if not okIds or type(ImageIds) ~= "table" then
	ImageIds = {}
end

local P = {}
local GOLD = "#e9b949"

local function f(parent: Instance, x: number, y: number, w: number, h: number, color: string | Color3, r: number?, z: number?): Frame
	local o = Instance.new("Frame")
	o.BorderSizePixel = 0
	o.Position = UDim2.fromScale(x, y)
	o.Size = UDim2.fromScale(w, h)
	o.BackgroundColor3 = if typeof(color) == "string" then Color3.fromHex(color) else color
	o.ZIndex = z or 1
	if r then
		local c = Instance.new("UICorner")
		c.CornerRadius = r >= 1 and UDim.new(1, 0) or UDim.new(r, 0)
		c.Parent = o
	end
	o.Parent = parent
	return o
end
-- barra girada (sobrancelha, talabarte, lapela)
local function rot(o: Frame, deg: number): Frame
	o.Rotation = deg
	return o
end
-- sombreado de cima para baixo (claro → escuro)
local function shade(o: Instance, top: number, bottom: number, angle: number?)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.new(top, top, top), Color3.new(bottom, bottom, bottom))
	g.Rotation = angle or 90
	g.Parent = o
end

-- cor do fundo: nação jogável do comandante, senão a cor da era
local function bgColor(h: any): Color3
	local nid = Flag.fromCountry(h.from)
	local n = nid and Data.NATION_BY_ID[nid]
	local era = Color3.fromHex(Data.ERA_COLOR[h.era] or "#56603e")
	return n and Color3.fromHex(n.c1):Lerp(era, 0.35) or era
end

local function background(box: Frame, h: any)
	local base = bgColor(h)
	box.BackgroundColor3 = base
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, base:Lerp(Color3.new(1, 1, 1), 0.3)),
		ColorSequenceKeypoint.new(0.55, base),
		ColorSequenceKeypoint.new(1, base:Lerp(Color3.new(0, 0, 0), 0.55)),
	})
	g.Rotation = 90
	g.Parent = box
	-- auréola clara atrás da cabeça
	local halo = f(box, 0.1, 0.06, 0.8, 0.8, "#fff4d6", 1, 1)
	halo.BackgroundTransparency = 0.8
	local h2 = f(box, 0.22, 0.16, 0.56, 0.56, "#fff4d6", 1, 1)
	h2.BackgroundTransparency = 0.82
end

local function frameRing(box: Frame, h: any)
	-- moldura dourada por dentro e cor da raridade por fora
	local ring = f(box, 0.035, 0.035, 0.93, 0.93, GOLD, 0.1, 20)
	ring.BackgroundTransparency = 1
	local s1 = Instance.new("UIStroke")
	s1.Thickness = 1.5
	s1.Color = Color3.fromHex(GOLD)
	s1.Transparency = 0.15
	s1.Parent = ring
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = Color3.fromHex(Data.RARITY[h.rarity].color)
	st.Parent = box
end

local function body(box: Frame, h: any, L: any)
	local uni = Color3.fromHex(L.uniform)
	local band = (L.suit and L.tie) or L.band or (L.suit and "#7a1f1f" or "#3a3626")
	-- ombros largos
	local b = f(box, 0.04, 0.73, 0.92, 0.5, uni, 0.4, 2)
	shade(b, 1, 0.72)
	if L.suit then
		f(b, 0.38, 0, 0.24, 0.6, "#f4f1ea", nil, 3) -- camisa
		for _, sx in { -1, 1 } do
			rot(f(b, 0.5 + sx * 0.13 - 0.05, -0.04, 0.1, 0.5, uni:Lerp(Color3.new(0, 0, 0), 0.3), 0.3, 4), -sx * 22) -- lapelas
		end
		if L.cigar then
			f(b, 0.42, 0.02, 0.07, 0.1, band, 0.4, 5)
			f(b, 0.51, 0.02, 0.07, 0.1, band, 0.4, 5)
			f(b, 0.48, 0.035, 0.04, 0.07, band, 1, 6)
		else
			f(b, 0.465, 0.02, 0.07, 0.07, band, 0.3, 5)
			f(b, 0.47, 0.06, 0.06, 0.45, band, 0.3, 5)
		end
		f(b, 0.7, 0.16, 0.08, 0.04, "#f4f1ea", 0.3, 4) -- lenço
	else
		f(b, 0.37, -0.03, 0.26, 0.16, uni:Lerp(Color3.new(0, 0, 0), 0.2), 0.3, 3) -- gola
		f(b, 0.38, 0.03, 0.06, 0.08, band, 0.2, 4)
		f(b, 0.56, 0.03, 0.06, 0.08, band, 0.2, 4)
		rot(f(b, 0.22, 0.02, 0.05, 0.7, "#2a221d", 0.3, 4), -38) -- talabarte
		for i = 0, 1 do
			f(b, 0.485, 0.2 + i * 0.18, 0.04, 0.06, GOLD, 1, 5)
		end
	end
	if L.medals or h.rarity >= 1 then
		local cols = { band, "#c8322b", "#3f8fd8", GOLD }
		for i = 0, 2 do
			f(b, 0.62 + i * 0.065, 0.16, 0.055, 0.06, cols[i + 1], nil, 5)
		end
	end
	if L.medals then
		for i = 0, 1 do
			f(b, 0.64 + i * 0.09, 0.25, 0.06, 0.09, GOLD, 1, 5)
		end
	end
	if not L.suit then
		for _, x in { 0.02, 0.8 } do
			if h.rarity >= 2 then
				f(b, x, 0.01, 0.18, 0.07, GOLD, 0.5, 4) -- dragona
				f(b, x + (x < 0.5 and -0.01 or 0.13), 0.04, 0.06, 0.08, GOLD, 1, 4)
			else
				f(b, x, 0.01, 0.18, 0.05, band, 0.5, 4)
			end
		end
	end
end

local function face(box: Frame, h: any, L: any): (Frame, number)
	local skin = Color3.fromHex(L.skin)
	local hair = L.hair or "#5a4a3a"
	f(box, 0.42, 0.6, 0.16, 0.17, skin:Lerp(Color3.new(0, 0, 0), 0.12), nil, 2) -- pescoço
	local headW = L.round and 0.44 or 0.38
	local x0 = 0.5 - headW / 2
	-- orelhas
	for _, ex in { x0 - 0.03, x0 + headW - 0.04 } do
		f(box, ex, 0.4, 0.07, 0.11, skin:Lerp(Color3.new(0, 0, 0), 0.08), 1, 2)
	end
	-- queixo e mandíbula (atrás da cabeça)
	local jaw = f(box, 0.5 - headW * 0.36, 0.47, headW * 0.72, 0.21, skin, 0.45, 2)
	shade(jaw, 1, 0.86)
	local head = f(box, x0, 0.22, headW, 0.44, skin, 0.46, 3)
	shade(head, 1, 0.86, 70)
	local dark = Color3.new(0, 0, 0)
	-- sombra das maçãs do rosto e das têmporas (rosto adulto, sem bochecha rosada)
	for _, cx in { 0.02, 0.8 } do
		local c = f(head, cx, 0.5, 0.18, 0.3, skin:Lerp(dark, 0.35), 0.5, 4)
		c.BackgroundTransparency = 0.78
	end
	-- arco das sobrancelhas (sombra sobre os olhos)
	local ridge = f(head, 0.14, 0.4, 0.72, 0.07, skin:Lerp(dark, 0.3), 0.5, 4)
	ridge.BackgroundTransparency = 0.75
	-- olhos amendoados: branco, íris, pupila, brilho pequeno e pálpebra de cima
	local iris = L.eyes or "#3a2a1e"
	for i, ex in { 0.2, 0.6 } do
		f(head, ex, 0.45, 0.2, 0.075, "#f3eee6", 1, 5)
		f(head, ex + 0.065, 0.443, 0.075, 0.085, iris, 1, 6)
		f(head, ex + 0.088, 0.462, 0.03, 0.045, "#111111", 1, 7)
		f(head, ex + 0.1, 0.452, 0.015, 0.02, "#ffffff", 1, 8)
		f(head, ex - 0.01, 0.438, 0.22, 0.022, skin:Lerp(dark, 0.55), 0.5, 8) -- pálpebra
		local under = f(head, ex + 0.02, 0.53, 0.16, 0.02, skin:Lerp(dark, 0.3), 0.5, 5)
		under.BackgroundTransparency = 0.6
		rot(f(head, ex - 0.02, 0.37, 0.24, 0.035, hair, 0.5, 6), i == 1 and 6 or -6) -- sobrancelha
	end
	-- nariz: ponte sombreada, ponta e narinas
	local bridge = f(head, 0.47, 0.47, 0.05, 0.16, skin:Lerp(dark, 0.25), 0.5, 5)
	bridge.BackgroundTransparency = 0.55
	f(head, 0.43, 0.6, 0.14, 0.075, skin:Lerp(dark, 0.08), 1, 5)
	for _, nx in { 0.445, 0.525 } do
		f(head, nx, 0.645, 0.03, 0.02, skin:Lerp(dark, 0.45), 1, 6)
	end
	-- boca neutra: lábio de cima fino e lábio de baixo um pouco mais claro
	f(head, 0.39, 0.735, 0.22, 0.025, "#7a3f36", 0.5, 5)
	f(head, 0.42, 0.758, 0.16, 0.03, skin:Lerp(Color3.fromHex("#b05a4a"), 0.35), 0.5, 5)
	-- covinha do queixo
	local chin = f(head, 0.45, 0.86, 0.1, 0.04, skin:Lerp(dark, 0.25), 0.5, 5)
	chin.BackgroundTransparency = 0.6
	-- bigode
	if L.must then
		local w = ({ small = 0.22, full = 0.4, big = 0.52 })[L.must] or 0.3
		f(head, 0.5 - w / 2, 0.63, w, L.must == "big" and 0.12 or 0.08, hair, 0.4, 7)
	end
	-- óculos
	if L.glasses or L.shades then
		for _, gx in { 0.14, 0.54 } do
			local g = f(head, gx, 0.38, 0.32, 0.2, L.shades and "#111111" or "#ffffff", 1, 7)
			g.BackgroundTransparency = L.shades and 0 or 0.8
			local st = Instance.new("UIStroke")
			st.Thickness = 1.5
			st.Color = Color3.fromHex(L.shades and GOLD or "#1e1e1e")
			st.Parent = g
		end
	end
	-- charuto / cachimbo / piteira
	if L.cigar then
		f(box, 0.56, 0.57, 0.22, 0.04, "#6b3e1f", 0.4, 8)
		f(box, 0.77, 0.57, 0.03, 0.04, "#ff7a2a", nil, 8)
	elseif L.pipe then
		f(box, 0.55, 0.58, 0.14, 0.035, "#3a2a1e", nil, 8)
		f(box, 0.67, 0.52, 0.07, 0.09, "#e8dcb0", 0.3, 8)
	elseif L.holder then
		rot(f(box, 0.55, 0.55, 0.26, 0.025, "#1e1e1e", nil, 8), -20)
	end
	return head, headW
end

local function hairAndHat(box: Frame, L: any, headW: number)
	local hair = L.hair or "#5a4a3a"
	local hat = L.hat or "none"
	local x0 = 0.5 - headW / 2
	if hat == "none" and not L.bald then
		f(box, x0 - 0.01, L.volume and 0.17 or 0.21, headW + 0.02, L.volume and 0.18 or 0.13, hair, 0.5, 4)
		rot(f(box, x0 + 0.02, L.volume and 0.2 or 0.23, headW * 0.6, 0.08, hair, 0.5, 4), -12) -- topete
	elseif L.bald then
		f(box, x0 - 0.02, 0.36, 0.06, 0.1, hair, 0.5, 4)
		f(box, x0 + headW - 0.04, 0.36, 0.06, 0.1, hair, 0.5, 4)
	elseif hat ~= "keffiyeh" then
		f(box, x0 - 0.015, 0.32, 0.05, 0.1, hair, 0.5, 4)
		f(box, x0 + headW - 0.035, 0.32, 0.05, 0.1, hair, 0.5, 4)
	end
	local hc = L.hatColor or "#444444"
	local band = L.band or "#2a2a2a"
	if hat == "peaked" then
		local c = f(box, 0.24, 0.15, 0.52, 0.14, hc, 0.35, 6)
		shade(c, 1, 0.74)
		f(box, 0.3, 0.27, 0.4, 0.045, band, nil, 7)
		f(box, 0.29, 0.305, 0.42, 0.04, "#1a1a1a", 0.5, 7)
		f(box, 0.46, 0.17, 0.08, 0.08, GOLD, 1, 8)
		f(box, 0.31, 0.292, 0.38, 0.014, GOLD, nil, 8)
	elseif hat == "beret" then
		local c = rot(f(box, 0.24, 0.16, 0.5, 0.13, hc, 1, 6), 8)
		shade(c, 1, 0.71)
		f(box, 0.34, 0.2, 0.06, 0.07, GOLD, 1, 7)
	elseif hat == "helmet" then
		local c = f(box, 0.25, 0.12, 0.5, 0.22, hc, 0.6, 6)
		shade(c, 1, 0.64)
		f(box, 0.21, 0.28, 0.58, 0.045, hc, 0.5, 6)
		for i = 0, 2 do
			f(box, 0.43 + i * 0.05, 0.18, 0.035, 0.035, "#f4f1ea", 1, 7)
		end
	elseif hat == "kepi" then
		local c = f(box, 0.31, 0.09, 0.38, 0.21, hc, 0.15, 6)
		shade(c, 1, 0.74)
		f(box, 0.31, 0.25, 0.38, 0.035, GOLD, nil, 7)
		f(box, 0.31, 0.17, 0.38, 0.015, GOLD, nil, 7)
		f(box, 0.3, 0.285, 0.42, 0.035, "#1a1a1a", 0.5, 7)
	elseif hat == "garrison" then
		local c = rot(f(box, 0.3, 0.18, 0.42, 0.09, hc, 0.4, 6), -6)
		shade(c, 1, 0.71)
	elseif hat == "bowler" then
		local c = f(box, 0.33, 0.09, 0.34, 0.18, hc, 0.5, 6)
		shade(c, 1, 0.57)
		f(box, 0.23, 0.24, 0.54, 0.05, hc, 0.5, 6)
	elseif hat == "kalpak" then
		local c = f(box, 0.29, 0.06, 0.42, 0.24, hc, 0.2, 6)
		shade(c, 1, 0.64)
	elseif hat == "pith" then
		local c = f(box, 0.29, 0.09, 0.42, 0.21, hc, 0.9, 6)
		shade(c, 1, 0.64)
		f(box, 0.19, 0.25, 0.62, 0.05, hc, 0.5, 6)
		f(box, 0.29, 0.24, 0.42, 0.03, band, nil, 7)
	elseif hat == "keffiyeh" then
		f(box, 0.2, 0.15, 0.6, 0.52, hc, 0.25, 2) -- pano caindo pelos lados
		local c = f(box, 0.26, 0.15, 0.48, 0.13, hc, 0.4, 6)
		shade(c, 1, 0.82)
		f(box, 0.25, 0.235, 0.5, 0.035, band, 0.3, 7)
		f(box, 0.25, 0.275, 0.5, 0.035, band, 0.3, 7)
	end
end

-- cria um retrato quadrado dentro de parent (tamanho pelo pai)
function P.make(parent: Instance, heroId: string, skinId: string?): Frame
	local h = Data.heroById(heroId)
	local L = Data.lookFor(heroId, skinId)
	local box = Instance.new("Frame")
	box.Name = "Retrato"
	box.Size = UDim2.fromScale(1, 1)
	box.BorderSizePixel = 0
	box.ClipsDescendants = true
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0.12, 0)
	cr.Parent = box
	background(box, h)
	-- imagem do Blender só sem uniforme vestido (o uniforme muda as cores do desenho)
	local sk = skinId or Data.equippedSkins[heroId]
	local skinned = sk ~= nil and sk ~= "" and Data.SKIN_BY_ID[sk] ~= nil and not h.look.suit
	-- retrato do Blender: "retrato_<id>" no Roblox; na versão web a mesma imagem vem como "<id>" (arte/<id>.png)
	local img = ImageIds["retrato_" .. heroId] or ImageIds[heroId]
	if img and not skinned then
		local il = Instance.new("ImageLabel")
		il.Name = "Imagem"
		il.BackgroundTransparency = 1
		il.Size = UDim2.fromScale(1, 1)
		il.ScaleType = Enum.ScaleType.Fit
		il.Image = if type(img) == "string" and string.find(img, ":") then img else "rbxassetid://" .. tostring(img)
		il.ZIndex = 3
		il.Parent = box
	else
		body(box, h, L)
		local _, headW = face(box, h, L)
		hairAndHat(box, L, headW)
	end
	frameRing(box, h)
	box.Parent = parent
	return box
end

return P
