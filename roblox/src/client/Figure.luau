-- 7x Kingdom — estátua 3D de um comandante (a partir do mesmo "look" dos retratos)
-- Modelo em pé sobre um pedestal, olhando para +Z, pés em y = 0.6 (topo do pedestal).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Data"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Flag = require(script.Parent:WaitForChild("Flag"))

local Figure = {}
local M = Enum.Material

local function darker(hex: string, k: number): Color3
	return Color3.fromHex(hex):Lerp(Color3.new(0, 0, 0), k)
end
local function at(m: Instance, sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?, shape: Enum.PartType?): Part
	return B.part(m, Vector3.new(sx, sy, sz), CFrame.new(x, y, z), color, mat, shape)
end
-- cilindro em pé centrado em y
local function cylC(m: Instance, d: number, h: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, Vector3.new(h, d, d), CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2), color, mat, Enum.PartType.Cylinder)
end

function Figure.build(parent: Instance, heroId: string, skinId: string?): Model
	local h = Data.heroById(heroId)
	local L = Data.lookFor(heroId, skinId)
	local m = Instance.new("Model")
	m.Name = "Comandante"
	local era = Data.ERA_COLOR[h.era] or "#56603e"
	local rar = Data.RARITY[h.rarity].color
	-- pedestal de mármore com friso na cor da raridade
	cylC(m, 3.6, 0.5, 0, 0.25, 0, "#d9d4c7", M.Marble)
	cylC(m, 3.7, 0.12, 0, 0.5, 0, rar, M.Neon).CastShadow = false
	cylC(m, 3.2, 0.12, 0, 0.62, 0, "#bdb6a6", M.Marble)
	local y0 = 0.68
	-- estandarte da era atrás
	B.cyl(m, 0.12, 7.2, -1.4, y0, -1.1, "#c9c9c9", M.Metal)
	B.ball(m, 0.3, -1.4, y0 + 7.3, -1.1, "#e9b949", M.Metal)
	-- comandantes das 5 nações jogáveis levam a bandeira oficial do país; os demais, o estandarte da era
	local nid = Flag.fromCountry(h.from)
	if nid then
		local fh = 2.3 / Flag.ratio(nid)
		local fl = B.part(m, Vector3.new(2.3, fh, 0.08), CFrame.new(-0.2, y0 + 7.05 - fh / 2, -1.1), Flag.main(nid), M.Fabric)
		fl.CastShadow = false
		Flag.cloth(fl, nid, 0, 1, true)
	else
		local fl = B.part(m, Vector3.new(2.2, 1.5, 0.08), CFrame.new(-0.25, y0 + 6.3, -1.1), era, M.Fabric)
		fl.CastShadow = false
		B.part(m, Vector3.new(0.5, 0.5, 0.1), CFrame.new(-0.25, y0 + 6.3, -1.05) * CFrame.Angles(0, 0, math.pi / 4), "#e9b949", M.Metal)
	end

	local uni = L.uniform
	local trousers = L.suit and darker(uni, 0.1) or darker(uni, 0.15)
	-- botas e pernas
	for _, sx in { -0.32, 0.32 } do
		at(m, 0.5, 0.55, 0.85, sx, y0 + 0.27, 0.08, "#1b1a18", M.SmoothPlastic)
		at(m, 0.56, 1.65, 0.6, sx, y0 + 1.35, 0, trousers, M.Fabric)
	end
	-- tronco
	local torso = at(m, 1.55, 1.85, 0.85, 0, y0 + 3.07, 0, uni, M.Fabric)
	torso.CastShadow = true
	local fz = 0.44
	if L.suit then
		at(m, 0.38, 1.1, 0.04, 0, y0 + 3.45, fz, "#f2f2f2")
		at(m, 0.14, 0.95, 0.05, 0, y0 + 3.4, fz + 0.02, L.tie or "#7a1f1f", M.Fabric)
		-- lapelas
		for _, sx in { -1, 1 } do
			B.part(m, Vector3.new(0.18, 0.9, 0.04), CFrame.new(sx * 0.26, y0 + 3.5, fz + 0.01) * CFrame.Angles(0, 0, sx * 0.35), darker(uni, 0.25), M.Fabric)
		end
	else
		at(m, 1.6, 0.2, 0.9, 0, y0 + 2.3, 0, "#4a3422", M.Leather) -- cinto
		at(m, 0.3, 0.22, 0.05, 0, y0 + 2.3, 0.46, "#c9a24a", M.Metal) -- fivela
		at(m, 0.75, 0.24, 0.9, 0, y0 + 3.95, 0, darker(uni, 0.3), M.Fabric) -- gola
		for i = 0, 2 do
			B.ball(m, 0.1, 0, y0 + 3.6 - i * 0.42, fz + 0.01, "#e9b949", M.Metal)
		end
		-- bolsos do peito
		for _, sx in { -0.42, 0.42 } do
			at(m, 0.42, 0.32, 0.04, sx, y0 + 3.45, fz, darker(uni, 0.12), M.Fabric)
		end
	end
	if L.medals then
		local cols = { "#e9b949", "#c8322b", "#3f8fd8", "#e9b949" }
		for i = 0, 3 do
			at(m, 0.12, 0.2, 0.05, -0.62 + i * 0.15, y0 + 3.2, fz + 0.03, cols[i + 1], M.Metal)
		end
	end
	if h.rarity >= 2 and not L.suit then
		for _, sx in { -0.82, 0.82 } do
			at(m, 0.55, 0.12, 0.62, sx, y0 + 3.98, 0, "#e9b949", M.Metal)
		end
	end
	-- braços (um ao lado do corpo, outro com a mão no cinto)
	at(m, 0.42, 1.75, 0.5, -0.98, y0 + 3.05, 0, uni, M.Fabric)
	B.ball(m, 0.36, -0.98, y0 + 2.1, 0, L.skin)
	B.part(m, Vector3.new(0.42, 1.0, 0.5), CFrame.new(1.05, y0 + 3.5, 0.05) * CFrame.Angles(0, 0, 0.35), uni, M.Fabric)
	B.part(m, Vector3.new(0.4, 0.95, 0.48), CFrame.new(1.0, y0 + 2.7, 0.1) * CFrame.Angles(0, 0, -0.6), uni, M.Fabric)
	B.ball(m, 0.34, 0.72, y0 + 2.35, 0.2, L.skin)
	-- pescoço e cabeça
	cylC(m, 0.5, 0.35, 0, y0 + 4.15, 0, L.skin)
	local hd = L.round and 1.25 or 1.12
	local hy = y0 + 4.78
	at(m, hd, hd * 1.02, hd, 0, hy, 0, L.skin, M.SmoothPlastic, Enum.PartType.Ball)
	local face = hd / 2 - 0.02
	-- cabelo
	local hat = L.hat or "none"
	if L.bald then
		for _, sx in { -1, 1 } do
			at(m, 0.14, 0.3, 0.5, sx * hd * 0.47, hy - 0.02, -0.1, L.hair)
		end
	elseif hat == "none" then
		at(m, hd * 0.98, L.volume and 0.45 or 0.3, hd * 0.95, 0, hy + hd * 0.43, -0.04, L.hair, M.SmoothPlastic)
		at(m, hd * 0.98, 0.65, 0.3, 0, hy + 0.12, -hd * 0.38, L.hair, M.SmoothPlastic)
	end
	-- olhos, bigode, boca
	for _, sx in { -0.21, 0.21 } do
		B.ball(m, 0.13, sx, hy + 0.08, face, "#1b1b1b")
	end
	if L.glasses or L.shades then
		for _, sx in { -0.22, 0.22 } do
			local g = at(m, 0.32, 0.22, 0.04, sx, hy + 0.08, face + 0.06, L.shades and "#111111" or "#dfeaf2", L.shades and M.SmoothPlastic or M.Glass)
			g.Transparency = L.shades and 0 or 0.45
		end
		at(m, 0.14, 0.04, 0.04, 0, hy + 0.12, face + 0.06, "#1b1b1b")
	end
	if L.must then
		local w = ({ small = 0.22, full = 0.42, big = 0.58 })[L.must] or 0.3
		at(m, w, L.must == "big" and 0.16 or 0.1, 0.1, 0, hy - 0.2, face - 0.02, L.hair)
	end
	at(m, 0.22, 0.04, 0.04, 0, hy - 0.33, face - 0.04, "#8a4a3a")
	if L.cigar then
		B.cylH(m, 0.1, 0.55, CFrame.new(0.2, hy - 0.32, face + 0.22) * CFrame.Angles(0, math.pi / 2 + 0.3, 0), "#6b3e1f")
		at(m, 0.1, 0.1, 0.06, 0.28, hy - 0.32, face + 0.48, "#ff7a2a", M.Neon).CastShadow = false
	elseif L.pipe then
		B.cylH(m, 0.07, 0.45, CFrame.new(0.14, hy - 0.34, face + 0.18) * CFrame.Angles(0, math.pi / 2 + 0.3, 0), "#3a2a1e")
		cylC(m, 0.16, 0.2, 0.22, hy - 0.26, face + 0.38, "#3a2a1e", M.Wood)
	elseif L.holder then
		B.cylH(m, 0.05, 0.7, CFrame.new(0.22, hy - 0.32, face + 0.28) * CFrame.Angles(0, math.pi / 2 + 0.45, 0), "#1b1b1b")
	end
	-- chapéus
	local hc = L.hatColor or "#444444"
	local top = hy + hd * 0.45
	if hat == "peaked" then
		cylC(m, hd * 1.18, 0.42, 0, top + 0.12, -0.04, hc, M.Fabric)
		cylC(m, hd * 1.02, 0.14, 0, top - 0.06, 0, L.band or "#2a2a2a", M.Fabric)
		B.part(m, Vector3.new(hd * 0.8, 0.06, 0.42), CFrame.new(0, top - 0.12, hd * 0.52) * CFrame.Angles(0.25, 0, 0), "#161616", M.SmoothPlastic)
		B.ball(m, 0.18, 0, top + 0.12, hd * 0.6, "#e9b949", M.Metal)
	elseif hat == "beret" then
		B.part(m, Vector3.new(0.26, hd * 1.15, hd * 1.15), CFrame.new(0.08, top + 0.05, -0.02) * CFrame.Angles(0, 0, math.pi / 2 - 0.18), hc, M.Fabric, Enum.PartType.Cylinder)
		B.ball(m, 0.14, -0.3, top + 0.05, hd * 0.5, "#c8322b", M.Metal)
	elseif hat == "helmet" then
		at(m, hd * 1.15, hd * 0.75, hd * 1.15, 0, top - 0.05, 0, hc, M.Metal, Enum.PartType.Ball)
		cylC(m, hd * 1.45, 0.06, 0, top - 0.3, 0, hc, M.Metal)
	elseif hat == "kepi" then
		cylC(m, hd * 0.92, 0.62, 0, top + 0.22, -0.03, hc, M.Fabric)
		cylC(m, hd * 0.94, 0.1, 0, top + 0.02, -0.03, "#e9b949", M.Metal)
		B.part(m, Vector3.new(hd * 0.7, 0.05, 0.36), CFrame.new(0, top - 0.08, hd * 0.5) * CFrame.Angles(0.3, 0, 0), "#161616")
	elseif hat == "garrison" then
		B.part(m, Vector3.new(hd * 0.55, 0.32, hd * 1.05), CFrame.new(0.05, top + 0.05, 0) * CFrame.Angles(0, 0, -0.12), hc, M.Fabric)
	elseif hat == "bowler" then
		at(m, hd * 0.95, hd * 0.75, hd * 0.95, 0, top + 0.12, 0, hc, M.SmoothPlastic, Enum.PartType.Ball)
		cylC(m, hd * 1.35, 0.06, 0, top - 0.12, 0, hc)
	elseif hat == "kalpak" then
		cylC(m, hd * 1.0, 0.7, 0, top + 0.18, 0, hc, M.Fabric)
	elseif hat == "pith" then
		at(m, hd * 1.15, hd * 0.85, hd * 1.15, 0, top + 0.05, 0, hc, M.Fabric, Enum.PartType.Ball)
		cylC(m, hd * 1.65, 0.06, 0, top - 0.2, 0, hc, M.Fabric)
	elseif hat == "keffiyeh" then
		at(m, hd * 1.18, hd * 1.25, hd * 0.95, 0, hy - 0.05, -0.18, hc, M.Fabric)
		cylC(m, hd * 1.12, 0.3, 0, top - 0.02, 0, hc, M.Fabric)
		for i = 0, 1 do
			cylC(m, hd * 1.08, 0.08, 0, top + 0.02 + i * 0.12, 0, L.band or "#2a2a2a", M.Fabric)
		end
	end
	m.WorldPivot = CFrame.new()
	m.Parent = parent
	return m
end

return Figure
