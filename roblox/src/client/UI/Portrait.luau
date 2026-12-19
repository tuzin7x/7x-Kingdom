-- 7x Kingdom — retratos estilizados dos comandantes, feitos só com Frames
-- (sem imagens enviadas: chapéu, bigode, óculos, charuto, medalhas a partir de "look")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))

local P = {}

local function f(parent: Instance, x: number, y: number, w: number, h: number, color: string, r: number?, z: number?): Frame
	local o = Instance.new("Frame")
	o.BorderSizePixel = 0
	o.Position = UDim2.fromScale(x, y)
	o.Size = UDim2.fromScale(w, h)
	o.BackgroundColor3 = Color3.fromHex(color)
	o.ZIndex = z or 1
	if r then
		local c = Instance.new("UICorner")
		c.CornerRadius = r >= 1 and UDim.new(1, 0) or UDim.new(r, 0)
		c.Parent = o
	end
	o.Parent = parent
	return o
end

-- cria um retrato quadrado dentro de parent (tamanho pelo pai)
function P.make(parent: Instance, heroId: string, skinId: string?): Frame
	local h = Data.heroById(heroId)
	local L = Data.lookFor(heroId, skinId)
	local box = Instance.new("Frame")
	box.Name = "Retrato"
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundColor3 = Color3.fromHex(Data.ERA_COLOR[h.era])
	box.BorderSizePixel = 0
	box.ClipsDescendants = true
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0.12, 0)
	cr.Parent = box
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(120, 120, 120))
	grad.Rotation = 90
	grad.Parent = box
	-- ombros / uniforme
	local body = f(box, 0.1, 0.72, 0.8, 0.5, L.uniform, 0.35, 2)
	if L.suit then
		f(body, 0.4, 0, 0.2, 0.5, "#f2f2f2", nil, 3)
		f(body, 0.46, 0, 0.08, 0.45, L.tie or "#7a1f1f", nil, 4)
	else
		f(body, 0.38, 0, 0.24, 0.16, "#2a2a2a", nil, 3) -- gola
	end
	if L.medals then
		for i = 0, 2 do
			f(body, 0.18 + i * 0.07, 0.18, 0.05, 0.1, ({ "#e9b949", "#c8322b", "#3f8fd8" })[i + 1], nil, 4)
		end
	end
	if h.rarity >= 2 then
		f(body, 0.05, 0.02, 0.16, 0.06, "#e9b949", nil, 3) -- dragona
		f(body, 0.79, 0.02, 0.16, 0.06, "#e9b949", nil, 3)
	end
	-- pescoço e cabeça
	f(box, 0.42, 0.6, 0.16, 0.16, L.skin, nil, 2)
	local headW = L.round and 0.46 or 0.4
	local head = f(box, 0.5 - headW / 2, 0.24, headW, 0.44, L.skin, 1, 3)
	-- cabelo
	if not L.bald and L.hat == "none" then
		f(box, 0.5 - headW / 2 - 0.01, L.volume and 0.18 or 0.22, headW + 0.02, L.volume and 0.17 or 0.12, L.hair, 0.5, 4)
	elseif L.bald then
		f(box, 0.5 - headW / 2 - 0.02, 0.36, 0.06, 0.1, L.hair, 0.5, 4)
		f(box, 0.5 + headW / 2 - 0.04, 0.36, 0.06, 0.1, L.hair, 0.5, 4)
	end
	-- olhos
	f(head, 0.24, 0.42, 0.12, 0.08, "#1e1e1e", 1, 5)
	f(head, 0.64, 0.42, 0.12, 0.08, "#1e1e1e", 1, 5)
	if L.glasses or L.shades then
		for _, x in { 0.14, 0.54 } do
			local g = f(head, x, 0.36, 0.32, 0.2, L.shades and "#111111" or "#ffffff", 1, 6)
			g.BackgroundTransparency = L.shades and 0 or 0.8
			local st = Instance.new("UIStroke")
			st.Thickness = 1.5
			st.Color = Color3.fromHex("#1e1e1e")
			st.Parent = g
		end
	end
	-- bigode
	if L.must then
		local w = ({ small = 0.22, full = 0.4, big = 0.52 })[L.must] or 0.3
		f(head, 0.5 - w / 2, 0.64, w, L.must == "big" and 0.12 or 0.08, L.hair, 0.4, 6)
	end
	-- boca
	f(head, 0.4, 0.78, 0.2, 0.04, "#8a4a3a", nil, 5)
	-- charuto / cachimbo / piteira
	if L.cigar then
		f(box, 0.56, 0.57, 0.22, 0.04, "#6b3e1f", nil, 7)
		f(box, 0.77, 0.57, 0.03, 0.04, "#ff7a2a", nil, 7)
	elseif L.pipe then
		f(box, 0.55, 0.57, 0.14, 0.035, "#3a2a1e", nil, 7)
		f(box, 0.67, 0.52, 0.06, 0.08, "#3a2a1e", 0.3, 7)
	elseif L.holder then
		f(box, 0.56, 0.56, 0.26, 0.025, "#1e1e1e", nil, 7)
	end
	-- chapéus
	local hc = L.hatColor or "#444444"
	local hat = L.hat
	if hat == "peaked" then
		f(box, 0.26, 0.17, 0.48, 0.13, hc, 0.3, 6)
		f(box, 0.3, 0.27, 0.4, 0.04, L.band or "#2a2a2a", nil, 7)
		f(box, 0.3, 0.3, 0.44, 0.035, "#1e1e1e", 0.5, 7)
		f(box, 0.47, 0.19, 0.06, 0.06, "#e9b949", 1, 8)
	elseif hat == "beret" then
		f(box, 0.24, 0.18, 0.46, 0.12, hc, 1, 6)
		f(box, 0.36, 0.2, 0.06, 0.06, "#c8322b", 1, 7)
	elseif hat == "helmet" then
		f(box, 0.25, 0.14, 0.5, 0.2, hc, 0.6, 6)
		f(box, 0.22, 0.28, 0.56, 0.04, hc, nil, 6)
		for i = 0, 3 do
			f(box, 0.4 + i * 0.05, 0.18, 0.035, 0.035, "#e9e9e9", 1, 7)
		end
	elseif hat == "kepi" then
		f(box, 0.31, 0.1, 0.38, 0.2, hc, 0.15, 6)
		f(box, 0.31, 0.26, 0.38, 0.03, "#e9b949", nil, 7)
		f(box, 0.3, 0.29, 0.42, 0.03, "#1e1e1e", nil, 7)
	elseif hat == "garrison" then
		f(box, 0.3, 0.19, 0.4, 0.08, hc, 0.3, 6)
	elseif hat == "bowler" then
		f(box, 0.33, 0.1, 0.34, 0.17, hc, 0.5, 6)
		f(box, 0.24, 0.24, 0.52, 0.05, hc, 0.5, 6)
	elseif hat == "kalpak" then
		f(box, 0.3, 0.08, 0.4, 0.22, hc, 0.15, 6)
	elseif hat == "pith" then
		f(box, 0.29, 0.1, 0.42, 0.2, hc, 0.9, 6)
		f(box, 0.22, 0.25, 0.56, 0.05, hc, 0.5, 6)
	elseif hat == "keffiyeh" then
		f(box, 0.2, 0.14, 0.6, 0.5, hc, 0.25, 2) -- pano caindo pelos lados
		f(box, 0.26, 0.16, 0.48, 0.12, hc, 0.4, 6)
		f(box, 0.25, 0.24, 0.5, 0.035, L.band or "#2a2a2a", nil, 7)
		f(box, 0.25, 0.27, 0.5, 0.035, L.band or "#2a2a2a", nil, 7)
	end
	-- moldura por raridade
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = Color3.fromHex(Data.RARITY[h.rarity].color)
	st.Parent = box
	box.Parent = parent
	return box
end

return P
