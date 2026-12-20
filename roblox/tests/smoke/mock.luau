-- Roblox falso, mínimo, só para rodar a interface fora do Studio (teste de fumaça)
local errors = {}
local task
local function report(e)
	table.insert(errors, tostring(e))
end

local function signal()
	local s = { fns = {} }
	function s:Connect(f)
		table.insert(self.fns, f)
		return { Disconnect = function() end, Connected = true }
	end
	s.Once = s.Connect
	function s:Wait()
		return task.wait()
	end
	function s:Fire(...)
		for _, f in self.fns do
			local ok, e = pcall(f, ...)
			if not ok then
				report(e)
			end
		end
	end
	return s
end

-- tipos de dados
local Vector2 = {}
local V2 = {}
V2.__index = V2
V2.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
V2.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
V2.__mul = function(a, b) if type(b) == "number" then return Vector2.new(a.X * b, a.Y * b) end return Vector2.new(a.X * b.X, a.Y * b.Y) end
V2.__div = function(a, b) return Vector2.new(a.X / b, a.Y / b) end
function Vector2.new(x, y)
	local v = setmetatable({ X = x or 0, Y = y or 0 }, V2)
	v.Magnitude = math.sqrt(v.X * v.X + v.Y * v.Y)
	return v
end
Vector2.zero = Vector2.new(0, 0)
Vector2.one = Vector2.new(1, 1)

local Vector3 = {}
local V3 = {}
V3.__index = V3
V3.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__mul = function(a, b) if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end
V3.__tostring = function(a) return a.X .. "," .. a.Y .. "," .. a.Z end
function Vector3.new(x, y, z)
	local v = setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3)
	v.Magnitude = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	return v
end
Vector3.zero = Vector3.new()
V3.__unm = function(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
V3.__div = function(a, b) if type(b) == "number" then return Vector3.new(a.X / b, a.Y / b, a.Z / b) end return Vector3.new(a.X / b.X, a.Y / b.Y, a.Z / b.Z) end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
function V3:Lerp(b, t) return self + (b - self) * t end
function V3:Dot(b) return self.X * b.X + self.Y * b.Y + self.Z * b.Z end
function V3:Cross(b) return Vector3.new(self.Y * b.Z - self.Z * b.Y, self.Z * b.X - self.X * b.Z, self.X * b.Y - self.Y * b.X) end
V3.__index = function(v, k)
	if k == "Unit" then
		local m = rawget(v, "Magnitude")
		return m > 0 and Vector3.new(v.X / m, v.Y / m, v.Z / m) or Vector3.new()
	end
	return V3[k]
end
Vector3.one = Vector3.new(1, 1, 1)
Vector3.xAxis = Vector3.new(1, 0, 0)
Vector3.yAxis = Vector3.new(0, 1, 0)
Vector3.zAxis = Vector3.new(0, 0, 1)
function V2:Lerp(b, t) return self + (b - self) * t end


local function checkNum(...)
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		if v ~= nil and type(v) ~= "number" then
			error("argumento não numérico: " .. tostring(v), 3)
		end
		if v ~= v then
			error("NaN em dado do Roblox", 3)
		end
	end
end
-- CFrame completo: matriz de rotação 3x3 (por linhas) + posição
local CFrame = {}
local CF = {}
local function cfm(p, R)
	assert(getmetatable(p) == V3, "CFrame precisa de Vector3")
	if p.X ~= p.X or p.Y ~= p.Y or p.Z ~= p.Z then
		error("NaN em CFrame", 3)
	end
	return setmetatable({ _p = p, _R = R }, CF)
end
local I3 = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function cf(p)
	return cfm(p, I3)
end
local function mulR(a, b)
	local r = {}
	for i = 0, 2 do
		for j = 0, 2 do
			r[i * 3 + j + 1] = a[i * 3 + 1] * b[j + 1] + a[i * 3 + 2] * b[3 + j + 1] + a[i * 3 + 3] * b[6 + j + 1]
		end
	end
	return r
end
local function mulRV(R, v)
	return Vector3.new(R[1] * v.X + R[2] * v.Y + R[3] * v.Z, R[4] * v.X + R[5] * v.Y + R[6] * v.Z, R[7] * v.X + R[8] * v.Y + R[9] * v.Z)
end
local function transpose(R)
	return { R[1], R[4], R[7], R[2], R[5], R[8], R[3], R[6], R[9] }
end
CF.__index = function(c, k)
	local R = rawget(c, "_R")
	local p = rawget(c, "_p")
	if k == "Position" or k == "p" then
		return p
	elseif k == "X" then
		return p.X
	elseif k == "Y" then
		return p.Y
	elseif k == "Z" then
		return p.Z
	elseif k == "LookVector" then
		return Vector3.new(-R[3], -R[6], -R[9])
	elseif k == "RightVector" then
		return Vector3.new(R[1], R[4], R[7])
	elseif k == "UpVector" then
		return Vector3.new(R[2], R[5], R[8])
	elseif k == "Rotation" then
		return cfm(Vector3.new(), R)
	end
	return CF[k]
end
CF.__mul = function(a, b)
	if getmetatable(b) == CF then
		return cfm(a._p + mulRV(a._R, b._p), mulR(a._R, b._R))
	end
	assert(getmetatable(b) == V3, "CFrame * precisa de CFrame ou Vector3")
	return a._p + mulRV(a._R, b)
end
CF.__add = function(a, b) return cfm(a._p + b, a._R) end
CF.__sub = function(a, b) return cfm(a._p - b, a._R) end
function CF:Lerp(b, t)
	local R = {}
	for i = 1, 9 do
		R[i] = self._R[i] + (b._R[i] - self._R[i]) * t
	end
	return cfm(self._p:Lerp(b._p, t), R)
end
function CF:Inverse()
	local Rt = transpose(self._R)
	return cfm(-mulRV(Rt, self._p), Rt)
end
function CF:ToWorldSpace(b) return self * b end
function CF:ToObjectSpace(b) return self:Inverse() * b end
function CF:PointToWorldSpace(v) return self * v end
function CF:PointToObjectSpace(v) return self:Inverse() * v end
function CF:VectorToWorldSpace(v) return mulRV(self._R, v) end
function CF:GetComponents()
	local R, p = self._R, self._p
	return p.X, p.Y, p.Z, R[1], R[2], R[3], R[4], R[5], R[6], R[7], R[8], R[9]
end
local function rx(a) local c, s = math.cos(a), math.sin(a) return { 1, 0, 0, 0, c, -s, 0, s, c } end
local function ry(a) local c, s = math.cos(a), math.sin(a) return { c, 0, s, 0, 1, 0, -s, 0, c } end
local function rz(a) local c, s = math.cos(a), math.sin(a) return { c, -s, 0, s, c, 0, 0, 0, 1 } end
local function lookRot(at, target, up)
	local look = target - at
	if look.Magnitude < 1e-9 then
		return I3
	end
	look = look.Unit
	up = up or Vector3.new(0, 1, 0)
	local right = look:Cross(up)
	if right.Magnitude < 1e-6 then
		right = look:Cross(Vector3.new(0, 0, 1))
	end
	right = right.Unit
	local up2 = right:Cross(look)
	return { right.X, up2.X, -look.X, right.Y, up2.Y, -look.Y, right.Z, up2.Z, -look.Z }
end
function CFrame.new(x, y, z, ...)
	if x == nil then
		return cf(Vector3.new())
	end
	if type(x) == "table" then
		if y ~= nil then
			return cfm(x, lookRot(x, y))
		end
		return cf(x)
	end
	checkNum(x, y, z)
	local r = { ... }
	if #r == 9 then
		return cfm(Vector3.new(x, y, z), r)
	end
	return cf(Vector3.new(x, y, z))
end
function CFrame.Angles(a, b, c)
	checkNum(a, b, c)
	return cfm(Vector3.new(), mulR(mulR(rx(a), ry(b)), rz(c)))
end
CFrame.fromEulerAnglesXYZ = CFrame.Angles
function CFrame.fromOrientation(a, b, c)
	checkNum(a, b, c)
	return cfm(Vector3.new(), mulR(mulR(ry(b), rx(a)), rz(c)))
end
CFrame.fromEulerAnglesYXZ = CFrame.fromOrientation
function CFrame.lookAt(a, b, up)
	assert(getmetatable(a) == V3 and getmetatable(b) == V3, "lookAt precisa de Vector3")
	return cfm(a, lookRot(a, b, up))
end
function CFrame.fromAxisAngle(axis, ang)
	local u = axis.Unit
	local c, s = math.cos(ang), math.sin(ang)
	local t = 1 - c
	local x, y, z = u.X, u.Y, u.Z
	return cfm(Vector3.new(), { t * x * x + c, t * x * y - s * z, t * x * z + s * y, t * x * y + s * z, t * y * y + c, t * y * z - s * x, t * x * z - s * y, t * y * z + s * x, t * z * z + c })
end
function CFrame.fromMatrix(pos, vX, vY, vZ)
	assert(getmetatable(pos) == V3 and getmetatable(vX) == V3 and getmetatable(vY) == V3, "fromMatrix precisa de Vector3")
	local z = vZ or vX:Cross(vY).Unit
	return cfm(pos, { vX.X, vY.X, z.X, vX.Y, vY.Y, z.Y, vX.Z, vY.Z, z.Z })
end
CFrame.identity = CFrame.new()
local RaycastParams = { new = function() return {} end }

local UDim = {}
function UDim.new(s, o)
	checkNum(s, o)
	return { Scale = s or 0, Offset = o or 0 }
end
local UDim2 = {}
function UDim2.new(a, b, c, d)
	checkNum(a, b, c, d)
	return { X = UDim.new(a, b), Y = UDim.new(c, d) }
end
function UDim2.fromOffset(x, y) return UDim2.new(0, x, 0, y) end
function UDim2.fromScale(x, y) return UDim2.new(x, 0, y, 0) end

local Color3 = {}
local C3 = {}
C3.__index = C3
function C3:Lerp(o, t) return Color3.new(self.R + (o.R - self.R) * t, self.G + (o.G - self.G) * t, self.B + (o.B - self.B) * t) end
function C3:ToHex() return string.format("%02x%02x%02x", math.floor(self.R * 255 + 0.5), math.floor(self.G * 255 + 0.5), math.floor(self.B * 255 + 0.5)) end
function Color3.new(r, g, b) checkNum(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, C3) end
function Color3.fromRGB(r, g, b) checkNum(r, g, b) return Color3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end
function Color3.fromHSV(h, s, v) return Color3.new(v, v, v) end
function Color3.fromHex(h)
	assert(type(h) == "string", "fromHex precisa de texto, recebeu " .. tostring(h))
	local x = h:gsub("#", "")
	assert(#x == 6 or #x == 3, "cor inválida: " .. h)
	if #x == 3 then
		x = x:sub(1, 1):rep(2) .. x:sub(2, 2):rep(2) .. x:sub(3, 3):rep(2)
	end
	return Color3.new(tonumber(x:sub(1, 2), 16) / 255, tonumber(x:sub(3, 4), 16) / 255, tonumber(x:sub(5, 6), 16) / 255)
end
local function ctor(name)
	return { new = function(...) return { __type = name, ... } end }
end
local ColorSequence = ctor("ColorSequence")
local ColorSequenceKeypoint = ctor("ColorSequenceKeypoint")
local NumberSequence = ctor("NumberSequence")
local NumberSequenceKeypoint = ctor("NumberSequenceKeypoint")
local NumberRange = ctor("NumberRange")
local Rect = ctor("Rect")
local TweenInfo = ctor("TweenInfo")
local Font = ctor("Font")

local Enum = setmetatable({}, {
	__index = function(_, a)
		return setmetatable({}, {
			__index = function(_, b)
				return { Name = b, EnumType = a, __enum = a .. "." .. b }
			end,
		})
	end,
})

-- instâncias
local GUI = { Frame = true, TextLabel = true, TextButton = true, ImageLabel = true, ImageButton = true, ScrollingFrame = true, TextBox = true, CanvasGroup = true, ViewportFrame = true }
local BUTTON = { TextButton = true, ImageButton = true }
local SIGNALS = { Activated = true, MouseButton1Click = true, Changed = true, OnClientEvent = true, OnServerEvent = true, Event = true, FocusLost = true, InputBegan = true, InputEnded = true, InputChanged = true, MouseEnter = true, MouseLeave = true, Completed = true, RenderStepped = true, Heartbeat = true, Stepped = true, TouchPinch = true, TouchStarted = true, DescendantAdded = true, PlayerAdded = true, PlayerRemoving = true, TextBoxFocusReleased = true }
local DEFAULTS = {
	Visible = true, Enabled = true, AbsoluteSize = Vector2.new(120, 36), AbsolutePosition = Vector2.new(10, 200),
	Text = "", CanvasPosition = Vector2.zero, BackgroundTransparency = 0, TextTransparency = 0, LayoutOrder = 0,
	BackgroundColor3 = Color3.new(), TextColor3 = Color3.new(), TextSize = 14, Value = 0, Transparency = 0,
}
local Methods = {}
local Inst = {}
Inst.__index = function(o, k)
	local m = Methods[k]
	if m then
		return m
	end
	local p = rawget(o, "_p")[k]
	if p ~= nil then
		return p
	end
	if k == "Parent" then
		return nil
	end
	if k == "ClassName" then
		return rawget(o, "_c")
	end
	for _, c in rawget(o, "_kids") do
		if rawget(c, "_p").Name == k then
			return c
		end
	end
	if SIGNALS[k] then
		local sg = signal()
		rawget(o, "_p")[k] = sg
		return sg
	end
	if DEFAULTS[k] ~= nil then
		return DEFAULTS[k]
	end
	return nil
end
Inst.__newindex = function(o, k, v)
	if rawget(o, "_dead") and k == "Parent" and v ~= nil then
		error("Parent de instância destruída", 2)
	end
	if k == "Parent" then
		local old = rawget(o, "_p").Parent
		if old then
			local kids = rawget(old, "_kids")
			for i, c in kids do
				if c == o then
					table.remove(kids, i)
					break
				end
			end
		end
		if v ~= nil then
			assert(getmetatable(v) == Inst, "Parent precisa ser instância")
			table.insert(rawget(v, "_kids"), o)
		end
	end
	if k == "Parent" and v ~= nil then
		-- DescendantAdded nos ancestrais (para o próprio objeto e tudo dentro dele)
		rawget(o, "_p").Parent = v
		local anc = v
		local list = nil
		while anc do
			local sg = rawget(rawget(anc, "_p"), "DescendantAdded")
			if sg then
				if not list then
					-- laço em vez de table.unpack: o mapa passa de 8000 peças e o unpack estoura
					list = { o }
					for _, d in o:GetDescendants() do
						table.insert(list, d)
					end
				end
				for _, d in list do
					sg:Fire(d)
				end
			end
			anc = rawget(anc, "_p").Parent
		end
	end
	if type(v) == "number" and v ~= v then
		error("NaN em " .. k, 2)
	end
	-- Position e CFrame andam juntos, como no Roblox
	if k == "Position" and getmetatable(v) == V3 and rawget(o, "_c") ~= "Camera" then
		local old = rawget(o, "_p").CFrame
		rawget(o, "_p").CFrame = old and (old - old.Position + v) or CFrame.new(v)
	elseif k == "CFrame" and getmetatable(v) == CF then
		rawget(o, "_p").Position = v.Position
	end
	rawget(o, "_p")[k] = v
	local sigs = rawget(o, "_psig")
	if sigs[k] then
		sigs[k]:Fire()
	end
end
Inst.__tostring = function(o)
	return rawget(o, "_c") .. ":" .. tostring(rawget(o, "_p").Name)
end
local function newInst(class, name)
	local o = setmetatable({ _c = class, _p = { Name = name or class }, _kids = {}, _attrs = {}, _psig = {} }, Inst)
	return o
end
function Methods:WaitForChild(n)
	for _, c in rawget(self, "_kids") do
		if rawget(c, "_p").Name == n then
			return c
		end
	end
	local c = newInst("Folder", n)
	c.Parent = self
	return c
end
function Methods:FindFirstChild(n)
	for _, c in rawget(self, "_kids") do
		if rawget(c, "_p").Name == n then
			return c
		end
	end
	return nil
end
function Methods:FindFirstChildOfClass(cl)
	for _, c in rawget(self, "_kids") do
		if rawget(c, "_c") == cl then
			return c
		end
	end
	return nil
end
function Methods:GetChildren()
	return table.clone(rawget(self, "_kids"))
end
function Methods:GetDescendants()
	local out = {}
	local function walk(o)
		for _, c in rawget(o, "_kids") do
			table.insert(out, c)
			walk(c)
		end
	end
	walk(self)
	return out
end
function Methods:IsA(cl)
	local me = rawget(self, "_c")
	if cl == me or cl == "Instance" then
		return true
	end
	if cl == "GuiObject" then
		return GUI[me] == true
	end
	if cl == "GuiButton" then
		return BUTTON[me] == true
	end
	if cl == "LayerCollector" then
		return me == "ScreenGui" or me == "BillboardGui" or me == "SurfaceGui"
	end
	if cl == "GuiBase2d" then
		return GUI[me] == true or me == "ScreenGui"
	end
	if cl == "BasePart" then
		return me == "Part" or me == "WedgePart" or me == "MeshPart"
	end
	return false
end
function Methods:Destroy()
	self.Parent = nil
	rawset(self, "_dead", true)
	for _, c in self:GetChildren() do
		c:Destroy()
	end
end
function Methods:ClearAllChildren()
	for _, c in self:GetChildren() do
		c:Destroy()
	end
end
function Methods:IsDescendantOf(a)
	local p = self.Parent
	while p do
		if p == a then
			return true
		end
		p = p.Parent
	end
	return false
end
function Methods:GetPropertyChangedSignal(k)
	local sigs = rawget(self, "_psig")
	sigs[k] = sigs[k] or signal()
	return sigs[k]
end
function Methods:SetAttribute(k, v) rawget(self, "_attrs")[k] = v end
function Methods:GetAttribute(k) return rawget(self, "_attrs")[k] end
local function cloneDeep(o, map)
	local c = newInst(rawget(o, "_c"), o.Name)
	map[o] = c
	for k, v in rawget(o, "_p") do
		if k ~= "Parent" then
			rawget(c, "_p")[k] = v
		end
	end
	for k, v in rawget(o, "_attrs") do
		rawget(c, "_attrs")[k] = v
	end
	for _, kid in rawget(o, "_kids") do
		cloneDeep(kid, map).Parent = c
	end
	return c
end
function Methods:Clone()
	-- cópia funda, como no Roblox (os modelos 3D são clonados com as peças dentro); referências a peças de
	-- dentro (PrimaryPart) passam a apontar para as cópias
	local map = {}
	local c = cloneDeep(self, map)
	for _, n in map do
		local p = rawget(n, "_p")
		for k, v in p do
			if k ~= "Parent" and type(v) == "table" and map[v] then
				p[k] = map[v]
			end
		end
	end
	return c
end
TERRAIN_OPS = {} -- registro para o visualizador (tests/view)
function Methods:FillBlock(cf, size, mat)
	assert(getmetatable(cf) == CF and getmetatable(size) == V3 and type(mat) == "table", "FillBlock(CFrame, Vector3, Material)")
	table.insert(TERRAIN_OPS, { k = "block", cf = cf, size = size, m = mat.Name })
end
function Methods:FillBall(p, r, mat)
	assert(getmetatable(p) == V3 and type(r) == "number" and type(mat) == "table", "FillBall(Vector3, number, Material)")
	table.insert(TERRAIN_OPS, { k = "ball", p = p, r = r, m = mat.Name })
end
function Methods:FillWedge(cf, size, mat)
	assert(getmetatable(cf) == CF and getmetatable(size) == V3 and type(mat) == "table", "FillWedge(CFrame, Vector3, Material)")
	table.insert(TERRAIN_OPS, { k = "wedge", cf = cf, size = size, m = mat.Name })
end
function Methods:FillCylinder(cf, height, radius, mat)
	assert(getmetatable(cf) == CF and type(height) == "number" and type(radius) == "number" and type(mat) == "table", "FillCylinder(CFrame, number, number, Material)")
	table.insert(TERRAIN_OPS, { k = "cyl", cf = cf, size = Vector3.new(radius * 2, height, radius * 2), m = mat.Name })
end
TERRAIN_COLORS = {}
function Methods:SetMaterialColor(mat, c)
	assert(type(mat) == "table" and getmetatable(c) == C3, "SetMaterialColor(Material, Color3)")
	TERRAIN_COLORS[mat.Name] = c
end
local function partsOf(o)
	local out = {}
	local function walk(x)
		for _, k in rawget(x, "_kids") do
			if rawget(k, "_p").CFrame ~= nil then
				table.insert(out, k)
			end
			walk(k)
		end
	end
	walk(o)
	return out
end
function Methods:GetPivot()
	local p = rawget(self, "_p")
	if p.CFrame then
		return p.CFrame
	end
	if p.__pivot then
		return p.__pivot
	end
	if p.PrimaryPart then
		return p.PrimaryPart.CFrame
	end
	if p.WorldPivot then
		return p.WorldPivot
	end
	local parts = partsOf(self)
	if #parts == 0 then
		return CFrame.new()
	end
	local sum = Vector3.new()
	for _, q in parts do
		sum += q.CFrame.Position
	end
	return CFrame.new(sum / #parts)
end
function Methods:PivotTo(c)
	local p = rawget(self, "_p")
	if p.CFrame and rawget(self, "_c") ~= "Model" then
		self.CFrame = c
		return
	end
	local old = self:GetPivot()
	local delta = c * old:Inverse()
	for _, q in partsOf(self) do
		q.CFrame = delta * q.CFrame
	end
	p.__pivot = c
end
function Methods:GetBoundingBox()
	-- caixa alinhada aos eixos que cobre todas as peças (aproximação suficiente para o visualizador)
	local lo, hi = nil, nil
	for _, q in partsOf(self) do
		local cf, sz = q.CFrame, q.Size
		if cf and sz then
			for _, sx in { -0.5, 0.5 } do
				for _, sy in { -0.5, 0.5 } do
					for _, sz2 in { -0.5, 0.5 } do
						local w = cf * Vector3.new(sz.X * sx, sz.Y * sy, sz.Z * sz2)
						lo = lo and Vector3.new(math.min(lo.X, w.X), math.min(lo.Y, w.Y), math.min(lo.Z, w.Z)) or w
						hi = hi and Vector3.new(math.max(hi.X, w.X), math.max(hi.Y, w.Y), math.max(hi.Z, w.Z)) or w
					end
				end
			end
		end
	end
	if not lo then
		return CFrame.new(), Vector3.new(1, 1, 1)
	end
	return CFrame.new((lo + hi) / 2), hi - lo
end
function Methods:GetScale()
	return rawget(self, "_p").__scale or 1
end
function Methods:ScaleTo(sc)
	-- escala as peças em volta do pivô do modelo (posições e tamanhos)
	local k = sc / self:GetScale()
	local piv = self:GetPivot()
	for _, q in partsOf(self) do
		local rel = piv:ToObjectSpace(q.CFrame)
		q.CFrame = piv * (CFrame.new(rel.Position * k) * (rel - rel.Position))
		q.Size = q.Size * k
	end
	rawget(self, "_p").__scale = sc
end
function Methods:Play() end
function Methods:Stop() end
function Methods:Cancel() end
function Methods:InvokeServer(...)
	local f = rawget(self, "_invoke")
	if f then
		return f(...)
	end
	return nil
end
function Methods:FireServer() end
function Methods:GetService(n)
	return self:WaitForChild(n)
end
function Methods:SetCoreGuiEnabled() end
function Methods:SetCore() end
function Methods:GetServerTimeNow()
	return os.time()
end
function Methods:IsStudio()
	return true
end
function Methods:Create(obj, info, goal)
	assert(type(obj) == "table" and getmetatable(obj) == Inst, "TweenService:Create precisa de instância")
	local tw = { Cancel = function() end, Pause = function() end, Completed = signal() }
	function tw.Play()
		-- aplica o estado final na hora (testa nomes de propriedade e o Completed)
		for k, v in goal do
			obj[k] = v
		end
		tw.Completed:Fire(Enum.PlaybackState.Completed)
	end
	return tw
end
function Methods:GetMouseLocation() return Vector2.zero end
function Methods:GetFocusedTextBox() return nil end
function Methods:IsKeyDown() return false end
function Methods:Raycast() return nil end
function Methods:ScreenPointToRay() return { Origin = Vector3.new(0, 10, 0), Direction = Vector3.new(0, -1, 0) } end
function Methods:WorldToViewportPoint(p) return Vector3.new(400, 300, 10), true end

local Instance = {}
function Instance.new(cl, parent)
	local o = newInst(cl)
	if parent then
		o.Parent = parent
	end
	return o
end

local game = newInst("DataModel", "game")
local workspace = game:GetService("Workspace")
local cam = newInst("Camera", "Camera")
cam.ViewportSize = Vector2.new(1280, 720)
cam.Parent = workspace
workspace.CurrentCamera = cam
newInst("Terrain", "Terrain").Parent = workspace
local Players = game:GetService("Players")
local lp = newInst("Player", "Jogador")
lp.Parent = Players
lp.UserId = 1
lp.DisplayName = "Teste"
Players.LocalPlayer = lp
local pg = newInst("PlayerGui", "PlayerGui")
pg.Parent = lp
game:GetService("GuiService").SelectedObject = nil
game:GetService("LocalizationService").RobloxLocaleId = "pt-br"

task = {}
local sleeping = {}
function task.spawn(f, ...)
	if type(f) == "thread" then
		return f
	end
	local co = coroutine.create(f)
	local ok, e = coroutine.resume(co, ...)
	if not ok then
		report(debug.traceback(co, tostring(e)))
	end
	return co
end
task.defer = task.spawn
function task.delay(_, f, ...)
	return nil
end
function task.wait()
	if coroutine.isyieldable() then
		table.insert(sleeping, (coroutine.running()))
		coroutine.yield()
	end
	return 0
end
-- acorda as corrotinas que estavam esperando (um passo)
local function stepSleeping()
	local list = sleeping
	sleeping = {}
	for _, co in list do
		local ok, e = coroutine.resume(co)
		if not ok then
			report(tostring(e))
		end
	end
end
local function warn(...)
	report(table.concat({ ... }, " "))
end
