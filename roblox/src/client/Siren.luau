-- 7x Kingdom — alerta na base: quando o radar vê uma ofensiva a caminho (IA ou outro comandante),
-- sirenes giratórias vermelhas acendem no alto das quatro torres e soldados sobem na muralha,
-- olhando para fora. Some quando não há mais ataque a caminho.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local Siren = {}
local M = Enum.Material
local LO, HI = -4, 180 -- muralha (igual ao CityScene)
local TOP = 12.2 -- topo das torres
local WALL = 6.1 -- topo da muralha
local model: Model? = nil
local on = false

local function build(gateZ: number): Model
	local m = Instance.new("Model")
	m.Name = "AlertaDeAtaque"
	for i, c in { { LO, LO }, { HI, LO }, { LO, HI }, { HI, HI } } do
		local x, z = c[1] + (c[1] == LO and 2.6 or -2.6), c[2] + (c[2] == LO and 2.6 or -2.6)
		B.cyl(m, 0.5, 2.6, x, TOP, z, "#3a3d40", M.Metal)
		B.box(m, 1.6, 0.4, 1.6, x, TOP + 2.6, z, "#2a2c2e", M.Metal)
		local lamp = B.ball(m, 1.3, x, TOP + 3.5, z, "#ff2a1a", M.Neon)
		lamp.CastShadow = false
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex("#ff3a2a")
		light.Range = 26
		light.Brightness = 3
		light.Parent = lamp
		-- facho giratório (dois lados) e a corneta da sirene
		local pivot = CFrame.new(x, TOP + 3.5, z)
		for side = 0, 1 do
			local beam = B.part(m, Vector3.new(16, 1.6, 1.6), pivot * CFrame.Angles(0, side * math.pi, 0) * CFrame.new(8.4, 0, 0), "#ff4a3a", M.Neon, Enum.PartType.Cylinder)
			beam.Transparency = 0.62
			beam.CastShadow = false
			local off = pivot:ToObjectSpace(beam.CFrame)
			Anim.add(beam, function(t: number)
				return pivot * CFrame.Angles(0, t * 3.2 + i, 0) * off
			end)
		end
		B.cylH(m, 0.9, 1.4, CFrame.new(x, TOP + 2.1, z + 0.9) * CFrame.Angles(0, math.pi / 2, 0), "#9a9c9e", M.Metal)
	end
	-- soldados na muralha leste (a do portão) e na norte, olhando para fora
	for _, dz in { -40, -32, -24, -16, 16, 24, 32, 40 } do
		local p = Vector3.new(HI - 0.4, WALL, gateZ + dz)
		B.soldier(m, CFrame.lookAt(p, p + Vector3.new(1, 0, 0)), "#4a5a32")
	end
	for _, x in { 30, 60, 90, 120, 150 } do
		local p = Vector3.new(x, WALL, LO + 0.4)
		B.soldier(m, CFrame.lookAt(p, p + Vector3.new(0, 0, -1)), "#4a5a32")
	end
	return m
end

function Siren.active(s): boolean
	return s ~= nil and type(s.incoming) == "table" and #s.incoming > 0
end

function Siren.update(root: Instance, s, gateZ: number)
	local want = Siren.active(s)
	if want and not model then
		model = build(gateZ)
	end
	if model and want ~= on then
		model.Parent = want and root or nil
	end
	on = want
end

function Siren.isOn(): boolean
	return on
end

return Siren
