-- 7x Kingdom — peças 3D reutilizáveis (caixas, cilindros, telhados, tanques, soldados, bandeiras)
local B = {}

function B.part(parent: Instance, size: Vector3, cf: CFrame, color: Color3 | string, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	-- sombra só nas peças grandes: as pequenas custam caro no celular e quase não aparecem
	p.CastShadow = size.Magnitude > 5
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = if typeof(color) == "string" then Color3.fromHex(color) else color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end
-- caixa apoiada no chão em (x, y, z) — y é a base
function B.box(m: Instance, sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?, rotY: number?): Part
	return B.part(m, Vector3.new(sx, sy, sz), CFrame.new(x, y + sy / 2, z) * CFrame.Angles(0, rotY or 0, 0), color, mat)
end
-- cilindro em pé (diâmetro d, altura h)
function B.cyl(m: Instance, d: number, h: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, Vector3.new(h, d, d), CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, 0, math.pi / 2), color, mat, Enum.PartType.Cylinder)
end
-- cilindro deitado ao longo do eixo (rotação Y)
function B.cylH(m: Instance, d: number, len: number, cf: CFrame, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, Vector3.new(len, d, d), cf, color, mat, Enum.PartType.Cylinder)
end
function B.ball(m: Instance, d: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?): Part
	return B.part(m, Vector3.new(d, d, d), CFrame.new(x, y, z), color, mat, Enum.PartType.Ball)
end
-- telhado de duas águas sobre um retângulo (sx ao longo de X)
function B.gable(m: Instance, sx: number, sz: number, x: number, y: number, z: number, color: Color3 | string, mat: Enum.Material?, rotY: number?)
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, rotY or 0, 0)
	local half = sz / 2
	local ang = math.rad(32)
	local len = half / math.cos(ang) + 0.6
	local rise = half * math.tan(ang)
	for _, sgn in { -1, 1 } do
		local cf = base * CFrame.new(0, rise / 2, sgn * half / 2) * CFrame.Angles(sgn * ang, 0, 0)
		B.part(m, Vector3.new(sx + 0.8, 0.5, len), cf, color, mat or Enum.Material.Slate)
	end
	return rise
end
function B.flag(m: Instance, x: number, y: number, z: number, h: number, color: Color3 | string)
	B.cyl(m, 0.35, h, x, y, z, "#d0d0d0", Enum.Material.Metal)
	B.part(m, Vector3.new(0.15, 2.2, 3.4), CFrame.new(x, y + h - 1.3, z + 1.8), color, Enum.Material.Fabric)
end
function B.windows(m: Instance, n: number, w: number, y: number, x: number, z: number, faceZ: number, rotY: number?)
	for i = 1, n do
		local ox = -w / 2 + (i - 0.5) * w / n
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rotY or 0, 0) * CFrame.new(ox, y, faceZ)
		B.part(m, Vector3.new(1.4, 1.8, 0.2), cf, "#20262e", Enum.Material.Glass)
	end
end
function B.sandbags(m: Instance, len: number, x: number, y: number, z: number, rotY: number)
	B.part(m, Vector3.new(len, 1.6, 1.6), CFrame.new(x, y + 0.8, z) * CFrame.Angles(0, rotY, 0), "#b9a77a", Enum.Material.Fabric)
end
function B.tank(m: Instance, cf: CFrame, color: Color3 | string, s: number?)
	local k = s or 1
	local col = if typeof(color) == "string" then Color3.fromHex(color) else color
	B.part(m, Vector3.new(4.6, 1.2, 2.8) * k, cf * CFrame.new(0, 0.9 * k, 0), col, Enum.Material.Metal)
	for _, sgn in { -1, 1 } do
		B.part(m, Vector3.new(5, 1, 0.8) * k, cf * CFrame.new(0, 0.5 * k, sgn * 1.5 * k), "#2a2a2a", Enum.Material.Metal)
	end
	B.part(m, Vector3.new(2.2, 0.9, 1.9) * k, cf * CFrame.new(-0.3 * k, 1.95 * k, 0), col:Lerp(Color3.new(0, 0, 0), 0.15), Enum.Material.Metal)
	B.cylH(m, 0.4 * k, 3 * k, cf * CFrame.new(1.9 * k, 2 * k, 0), col:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.Metal)
end
function B.soldier(m: Instance, cf: CFrame, uniform: Color3 | string): Model
	local s = Instance.new("Model")
	s.Name = "Soldier"
	B.part(s, Vector3.new(0.9, 1.6, 0.6), cf * CFrame.new(0, 0.8, 0), uniform, Enum.Material.Fabric)
	B.part(s, Vector3.new(0.7, 0.7, 0.7), cf * CFrame.new(0, 2, 0), "#e3b58e", Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	B.part(s, Vector3.new(0.9, 0.35, 0.9), cf * CFrame.new(0, 2.35, 0), "#4f5a3a", Enum.Material.Metal)
	s.Parent = m
	return s
end
function B.tree(m: Instance, x: number, z: number, h: number, pine: boolean?)
	B.cyl(m, 0.8, h * 0.4, x, 0, z, "#6b4a2a", Enum.Material.Wood)
	if pine then
		for i = 0, 2 do
			local d = h * (0.9 - i * 0.25)
			B.part(m, Vector3.new(h * 0.25, d, d), CFrame.new(x, h * (0.45 + i * 0.22), z) * CFrame.Angles(0, 0, math.pi / 2), "#2f5d34", Enum.Material.Grass, Enum.PartType.Cylinder)
		end
	else
		B.ball(m, h * 0.75, x, h * 0.65, z, "#4f7d3a", Enum.Material.Grass)
	end
end

return B
