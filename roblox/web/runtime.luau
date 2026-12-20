-- 7x Kingdom na web: um "Roblox" mínimo, ao vivo, para rodar o código de verdade do jogo no navegador.
-- Nasceu do mock dos testes (tests/smoke/mock.luau) e ganhou relógio, agenda de tarefas, animações (Tween),
-- toques, raios da câmera e o registro do que mudou em cada quadro (o navegador desenha a partir disso).
local errors = {}
local task
local function report(e)
	table.insert(errors, tostring(e))
	if #errors > 60 then
		table.remove(errors, 1)
	end
end
CLOCK = 0 -- segundos desde o início (o navegador avança a cada quadro)
local realos = os
local os = setmetatable({ clock = function() return CLOCK end }, { __index = realos })
local function tick() return realos.time() + (CLOCK % 1) end
local function time() return CLOCK end
local function elapsedTime() return CLOCK end

local runHandler
local function signal()
	local s = { fns = {}, waiting = {} }
	function s:Connect(f)
		local c = { Connected = true }
		local entry = { f = f }
		function c.Disconnect()
			c.Connected = false
			entry.dead = true
		end
		table.insert(self.fns, entry)
		return c
	end
	function s:Once(f)
		local c
		c = self:Connect(function(...)
			c.Disconnect()
			f(...)
		end)
		return c
	end
	function s:Wait()
		local co = coroutine.running()
		if coroutine.isyieldable() then
			table.insert(self.waiting, co)
			return coroutine.yield()
		end
		return nil
	end
	function s:Fire(...)
		local list = self.fns
		local dead = false
		for i = 1, #list do
			local e = list[i]
			if e and not e.dead then
				runHandler(e.f, ...)
			elseif e then
				dead = true
			end
		end
		if dead then
			local keep = {}
			for _, e in self.fns do
				if not e.dead then
					table.insert(keep, e)
				end
			end
			self.fns = keep
		end
		if #self.waiting > 0 then
			local w = self.waiting
			self.waiting = {}
			for _, co in w do
				local ok, err = coroutine.resume(co, ...)
				if not ok then
					report(debug.traceback(co, tostring(err)))
				end
			end
		end
	end
	return s
end

-- tipos de dados
local Vector2 = {}
local V2 = {}
V2.__index = function(v, k)
	if k == "Magnitude" then
		local x, y = rawget(v, "X"), rawget(v, "Y")
		return math.sqrt(x * x + y * y)
	elseif k == "Unit" then
		local x, y = rawget(v, "X"), rawget(v, "Y")
		local m = math.sqrt(x * x + y * y)
		return m > 0 and Vector2.new(x / m, y / m) or Vector2.new(0, 0)
	end
	return V2[k]
end
V2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
V2.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
V2.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
V2.__mul = function(a, b) if type(b) == "number" then return Vector2.new(a.X * b, a.Y * b) end return Vector2.new(a.X * b.X, a.Y * b.Y) end
V2.__div = function(a, b) return Vector2.new(a.X / b, a.Y / b) end
function Vector2.new(x, y)
	return setmetatable({ X = x or 0, Y = y or 0 }, V2)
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
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3)
end
Vector3.zero = Vector3.new()
V3.__unm = function(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
V3.__div = function(a, b) if type(b) == "number" then return Vector3.new(a.X / b, a.Y / b, a.Z / b) end return Vector3.new(a.X / b.X, a.Y / b.Y, a.Z / b.Z) end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
function V3:Lerp(b, t) return self + (b - self) * t end
function V3:Dot(b) return self.X * b.X + self.Y * b.Y + self.Z * b.Z end
function V3:Cross(b) return Vector3.new(self.Y * b.Z - self.Z * b.Y, self.Z * b.X - self.X * b.Z, self.X * b.Y - self.Y * b.X) end
V3.__index = function(v, k)
	if k == "Magnitude" then
		local x, y, z = rawget(v, "X"), rawget(v, "Y"), rawget(v, "Z")
		return math.sqrt(x * x + y * y + z * z)
	elseif k == "Unit" then
		local x, y, z = rawget(v, "X"), rawget(v, "Y"), rawget(v, "Z")
		local m = math.sqrt(x * x + y * y + z * z)
		return m > 0 and Vector3.new(x / m, y / m, z / m) or Vector3.new()
	end
	return V3[k]
end
Vector3.one = Vector3.new(1, 1, 1)
Vector3.xAxis = Vector3.new(1, 0, 0)
Vector3.yAxis = Vector3.new(0, 1, 0)
Vector3.zAxis = Vector3.new(0, 0, 1)
function V2:Lerp(b, t) return self + (b - self) * t end


local function checkNum(a, b, c)
	if (a ~= nil and type(a) ~= "number") or (b ~= nil and type(b) ~= "number") or (c ~= nil and type(c) ~= "number") then
		error("argumento não numérico", 3)
	end
	if a ~= a or b ~= b or c ~= c then
		error("NaN em dado do Roblox", 3)
	end
end
-- CFrame completo: matriz de rotação 3x3 (por linhas) + posição
local CFrame = {}
local CF = {}
local function cfm(p, R)
	local x, y, z = p.X, p.Y, p.Z
	if x ~= x or y ~= y or z ~= z or x == nil then
		error("NaN em CFrame", 3)
	end
	return setmetatable({ _p = p, _R = R }, CF)
end
local I3 = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function cf(p)
	return cfm(p, I3)
end
local function mulR(a, b)
	local a1, a2, a3, a4, a5, a6, a7, a8, a9 = a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9]
	local b1, b2, b3, b4, b5, b6, b7, b8, b9 = b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9]
	return {
		a1 * b1 + a2 * b4 + a3 * b7, a1 * b2 + a2 * b5 + a3 * b8, a1 * b3 + a2 * b6 + a3 * b9,
		a4 * b1 + a5 * b4 + a6 * b7, a4 * b2 + a5 * b5 + a6 * b8, a4 * b3 + a5 * b6 + a6 * b9,
		a7 * b1 + a8 * b4 + a9 * b7, a7 * b2 + a8 * b5 + a9 * b8, a7 * b3 + a8 * b6 + a9 * b9,
	}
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
	local Ra, pa = rawget(a, "_R"), rawget(a, "_p")
	local mb = getmetatable(b)
	if mb == CF then
		local Rb, pb = rawget(b, "_R"), rawget(b, "_p")
		local x, y, z = pb.X, pb.Y, pb.Z
		local pos
		if Ra == I3 then
			pos = Vector3.new(pa.X + x, pa.Y + y, pa.Z + z)
			return setmetatable({ _p = pos, _R = Rb }, CF)
		end
		pos = Vector3.new(pa.X + Ra[1] * x + Ra[2] * y + Ra[3] * z, pa.Y + Ra[4] * x + Ra[5] * y + Ra[6] * z, pa.Z + Ra[7] * x + Ra[8] * y + Ra[9] * z)
		return setmetatable({ _p = pos, _R = Rb == I3 and Ra or mulR(Ra, Rb) }, CF)
	end
	assert(mb == V3, "CFrame * precisa de CFrame ou Vector3")
	local x, y, z = b.X, b.Y, b.Z
	return Vector3.new(pa.X + Ra[1] * x + Ra[2] * y + Ra[3] * z, pa.Y + Ra[4] * x + Ra[5] * y + Ra[6] * z, pa.Z + Ra[7] * x + Ra[8] * y + Ra[9] * z)
end
CF.__add = function(a, b)
	local p = rawget(a, "_p")
	return setmetatable({ _p = Vector3.new(p.X + b.X, p.Y + b.Y, p.Z + b.Z), _R = rawget(a, "_R") }, CF)
end
CF.__sub = function(a, b)
	local p = rawget(a, "_p")
	return setmetatable({ _p = Vector3.new(p.X - b.X, p.Y - b.Y, p.Z - b.Z), _R = rawget(a, "_R") }, CF)
end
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
local ZERO3 = Vector3.new(0, 0, 0)
function CFrame.Angles(a, b, c)
	checkNum(a, b, c)
	a, b, c = a or 0, b or 0, c or 0
	local ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
	return setmetatable({ _p = ZERO3, _R = {
		cb * cc, -cb * sc, sb,
		sa * sb * cc + ca * sc, -sa * sb * sc + ca * cc, -sa * cb,
		-ca * sb * cc + sa * sc, ca * sb * sc + sa * cc, ca * cb,
	} }, CF)
end
CFrame.fromEulerAnglesXYZ = CFrame.Angles
function CFrame.fromOrientation(a, b, c)
	checkNum(a, b, c)
	a, b, c = a or 0, b or 0, c or 0
	local ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
	return setmetatable({ _p = ZERO3, _R = {
		cb * cc + sb * sa * sc, -cb * sc + sb * sa * cc, sb * ca,
		ca * sc, ca * cc, -sa,
		-sb * cc + cb * sa * sc, sb * sc + cb * sa * cc, cb * ca,
	} }, CF)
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

local ENUM_VALUE = { Begin = 0, Change = 1, End = 2, Cancel = 4 }
local Enum = setmetatable({}, {
	__index = function(self, a)
		local group = setmetatable({}, {
			__index = function(g, b)
				local item = { Name = b, EnumType = a, __enum = a .. "." .. b, Value = ENUM_VALUE[b] or 0 }
				rawset(g, b, item)
				return item
			end,
		})
		function group.GetEnumItems()
			local out = {}
			for _, v in group do
				if type(v) == "table" then
					table.insert(out, v)
				end
			end
			return out
		end
		rawset(self, a, group)
		return group
	end,
})

-- instâncias
local GUI = { Frame = true, TextLabel = true, TextButton = true, ImageLabel = true, ImageButton = true, ScrollingFrame = true, TextBox = true, CanvasGroup = true, ViewportFrame = true }
local BUTTON = { TextButton = true, ImageButton = true }
local SIGNALS = { Activated = true, MouseButton1Click = true, Changed = true, OnClientEvent = true, OnServerEvent = true, Event = true, FocusLost = true, InputBegan = true, InputEnded = true, InputChanged = true, MouseEnter = true, MouseLeave = true, Completed = true, RenderStepped = true, Heartbeat = true, Stepped = true, TouchPinch = true, TouchStarted = true, DescendantAdded = true, PlayerAdded = true, PlayerRemoving = true, TextBoxFocusReleased = true, TouchMoved = true, TouchEnded = true, MouseButton1Down = true, MouseButton1Up = true, Focused = true, TouchTap = true, TouchLongPress = true, ChildAdded = true, ChildRemoved = true, AncestryChanged = true, Destroying = true, DescendantRemoving = true, Touched = true }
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
	local pp = rawget(o, "_p")
	local p = pp[k]
	if p ~= nil then
		return p
	end
	if k == "Position" then
		local c = pp.CFrame
		if c and getmetatable(c) == CF then
			return rawget(c, "_p")
		end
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
	local pp = rawget(o, "_p")
	if k == "Position" and getmetatable(v) == V3 and rawget(o, "_c") ~= "Camera" then
		local old = pp.CFrame
		pp.CFrame = old and cfm(v, rawget(old, "_R")) or CFrame.new(v)
		local d = CHG[o]
		if d then
			d.CFrame = true
		else
			CHG[o] = { CFrame = true }
		end
		local sigs = rawget(o, "_psig")
		if sigs.Position then
			sigs.Position:Fire()
		end
		if sigs.CFrame then
			sigs.CFrame:Fire()
		end
		return
	elseif k == "CFrame" and getmetatable(v) == CF then
		pp.Position = nil
	end
	if pp[k] == v and k ~= "Parent" and type(v) ~= "table" then
		return
	end
	pp[k] = v
	local d = CHG[o]
	if d then
		d[k] = true
	else
		CHG[o] = { [k] = true }
	end
	local sigs = rawget(o, "_psig")
	if sigs[k] then
		sigs[k]:Fire()
	end
	local ch = rawget(pp, "Changed")
	if ch and type(ch) == "table" and ch.Fire then
		-- no Roblox, os *Value (NumberValue, IntValue…) disparam Changed com o valor novo
		if k == "Value" and VALUEBASE[rawget(o, "_c")] then
			ch:Fire(v)
		elseif not VALUEBASE[rawget(o, "_c")] then
			ch:Fire(k)
		end
	end
end
Inst.__tostring = function(o)
	return rawget(o, "_c") .. ":" .. tostring(rawget(o, "_p").Name)
end
NEXTID = 0
ALLINST = setmetatable({}, { __mode = "v" })
VALUEBASE = { NumberValue = true, IntValue = true, StringValue = true, BoolValue = true, ObjectValue = true, Vector3Value = true, CFrameValue = true, Color3Value = true }
CHG = {} -- instância → { propriedade = true } mudadas desde o último quadro enviado
local function newInst(class, name)
	NEXTID += 1
	local o = setmetatable({ _c = class, _p = { Name = name or class }, _kids = {}, _attrs = {}, _psig = {}, _id = NEXTID }, Inst)
	ALLINST[NEXTID] = o
	CHG[o] = { Name = true }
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
function Methods:FindFirstChild(n, rec)
	for _, c in rawget(self, "_kids") do
		if rawget(c, "_p").Name == n then
			return c
		end
	end
	if rec then
		for _, c in rawget(self, "_kids") do
			local f = c:FindFirstChild(n, true)
			if f then
				return f
			end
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
	if rawget(self, "_dead") then
		return
	end
	self.Parent = nil
	rawset(self, "_dead", true)
	CHG[self] = CHG[self] or {}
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
function Methods:SetAttribute(k, v)
	rawget(self, "_attrs")[k] = v
	local sg = rawget(self, "_asig")
	if sg and sg[k] then
		sg[k]:Fire()
	end
end
function Methods:GetAttributeChangedSignal(k)
	local sg = rawget(self, "_asig")
	if not sg then
		sg = {}
		rawset(self, "_asig", sg)
	end
	sg[k] = sg[k] or signal()
	return sg[k]
end
function Methods:GetAttributes() return table.clone(rawget(self, "_attrs")) end
function Methods:FindFirstAncestor(n)
	local p = self.Parent
	while p do
		if p.Name == n then
			return p
		end
		p = p.Parent
	end
	return nil
end
function Methods:FindFirstAncestorOfClass(cl)
	local p = self.Parent
	while p do
		if rawget(p, "_c") == cl then
			return p
		end
		p = p.Parent
	end
	return nil
end
function Methods:FindFirstAncestorWhichIsA(cl)
	local p = self.Parent
	while p do
		if p:IsA(cl) then
			return p
		end
		p = p.Parent
	end
	return nil
end
function Methods:FindFirstChildWhichIsA(cl)
	for _, c in rawget(self, "_kids") do
		if c:IsA(cl) then
			return c
		end
	end
	return nil
end
function Methods:GetFullName() return tostring(self.Name) end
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
TWEENS = {}
local function lerpVal(a, b, k)
	local ta = type(a)
	if ta == "number" then
		return a + (b - a) * k
	elseif ta == "boolean" or ta == "string" then
		return k >= 1 and b or a
	elseif ta == "table" then
		local mt = getmetatable(a)
		if mt == V3 or mt == V2 or mt == CF or mt == C3 then
			return a:Lerp(b, k)
		end
		if a.X ~= nil and type(a.X) == "table" and a.X.Scale ~= nil then
			return UDim2.new(a.X.Scale + (b.X.Scale - a.X.Scale) * k, a.X.Offset + (b.X.Offset - a.X.Offset) * k, a.Y.Scale + (b.Y.Scale - a.Y.Scale) * k, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * k)
		end
		if a.Scale ~= nil and a.Offset ~= nil then
			return UDim.new(a.Scale + (b.Scale - a.Scale) * k, a.Offset + (b.Offset - a.Offset) * k)
		end
	end
	return k >= 1 and b or a
end
local function ease(style, dir, x)
	local function f(u)
		if style == "Linear" then
			return u
		elseif style == "Sine" then
			return 1 - math.cos(u * math.pi / 2)
		elseif style == "Back" then
			local s = 1.70158
			return u * u * ((s + 1) * u - s)
		elseif style == "Cubic" then
			return u ^ 3
		elseif style == "Quart" then
			return u ^ 4
		elseif style == "Quint" then
			return u ^ 5
		elseif style == "Exponential" then
			return u == 0 and 0 or 2 ^ (10 * (u - 1))
		elseif style == "Circular" then
			return 1 - math.sqrt(1 - u * u)
		elseif style == "Elastic" then
			if u == 0 or u == 1 then
				return u
			end
			return -(2 ^ (10 * (u - 1))) * math.sin((u - 1.075) * (2 * math.pi) / 0.3)
		elseif style == "Bounce" then
			local v = 1 - u
			local r
			if v < 1 / 2.75 then
				r = 7.5625 * v * v
			elseif v < 2 / 2.75 then
				v -= 1.5 / 2.75
				r = 7.5625 * v * v + 0.75
			elseif v < 2.5 / 2.75 then
				v -= 2.25 / 2.75
				r = 7.5625 * v * v + 0.9375
			else
				v -= 2.625 / 2.75
				r = 7.5625 * v * v + 0.984375
			end
			return 1 - r
		end
		return u * u -- Quad
	end
	if dir == "In" then
		return f(x)
	elseif dir == "InOut" then
		return x < 0.5 and f(x * 2) / 2 or 1 - f((1 - x) * 2) / 2
	end
	return 1 - f(1 - x) -- Out (padrão)
end
function Methods:Create(obj, info, goal)
	assert(type(obj) == "table" and getmetatable(obj) == Inst, "TweenService:Create precisa de instância")
	local dur = (info and info[1]) or 1
	local style = info and info[2] and info[2].Name or "Quad"
	local dir = info and info[3] and info[3].Name or "Out"
	local rep = info and info[4] or 0
	local rev = info and info[5] or false
	local delay = info and info[6] or 0
	local tw = { Completed = signal(), PlaybackState = Enum.PlaybackState.Begin }
	local function finish()
		TWEENS[tw] = nil
		tw.PlaybackState = Enum.PlaybackState.Completed
		tw.Completed:Fire(Enum.PlaybackState.Completed)
	end
	function tw.Play()
		if rawget(obj, "_dead") then
			return
		end
		local from = {}
		for k in goal do
			from[k] = obj[k]
		end
		tw.from, tw.t0, tw.n = from, CLOCK + delay, 0
		tw.PlaybackState = Enum.PlaybackState.Playing
		if dur <= 0 and delay <= 0 then
			for k, v in goal do
				obj[k] = v
			end
			finish()
			return
		end
		TWEENS[tw] = true
	end
	function tw.Cancel()
		TWEENS[tw] = nil
		tw.PlaybackState = Enum.PlaybackState.Cancelled
	end
	tw.Pause = tw.Cancel
	function tw.Destroy()
		TWEENS[tw] = nil
	end
	function tw.step()
		if rawget(obj, "_dead") then
			TWEENS[tw] = nil
			return
		end
		local e = CLOCK - tw.t0
		if e < 0 then
			return
		end
		local cycle = rev and dur * 2 or dur
		local done = false
		if rep >= 0 and e >= cycle * (rep + 1) then
			done = true
			e = cycle
		else
			e = e % math.max(cycle, 1e-6)
		end
		local x = rev and (e <= dur and e / dur or 2 - e / dur) or math.min(1, e / math.max(dur, 1e-6))
		if done then
			x = rev and 0 or 1
		end
		local k = ease(style, dir, math.clamp(x, 0, 1))
		for key, v in goal do
			local a = tw.from[key]
			if a ~= nil then
				local ok, val = pcall(lerpVal, a, v, k)
				if ok then
					obj[key] = val
				end
			else
				obj[key] = v
			end
		end
		if done then
			finish()
		end
	end
	return tw
end
local function stepTweens()
	for tw in table.clone(TWEENS) do
		local ok, e = pcall(tw.step)
		if not ok then
			TWEENS[tw] = nil
			report("tween: " .. tostring(e))
		end
	end
end
function Methods:GetMouseLocation() return Vector2.zero end
function Methods:GetFocusedTextBox() return nil end
function Methods:IsKeyDown() return false end
-- câmera: raios a partir de um ponto da tela e o caminho inverso (mundo → tela)
local function camBasis(c)
	local cf = rawget(c, "_p").CFrame or CFrame.new()
	local fov = math.rad(rawget(c, "_p").FieldOfView or 70)
	local vs = rawget(c, "_p").ViewportSize or Vector2.new(1280, 720)
	return cf, math.tan(fov / 2), vs.X / math.max(1, vs.Y), vs
end
function Methods:ScreenPointToRay(x, y, depth)
	local cf, tn, asp, vs = camBasis(self)
	local nx, ny = 2 * x / vs.X - 1, 1 - 2 * y / vs.Y
	local R = rawget(cf, "_R")
	local lx, ly, lz = nx * tn * asp, ny * tn, -1
	local d = Vector3.new(R[1] * lx + R[2] * ly + R[3] * lz, R[4] * lx + R[5] * ly + R[6] * lz, R[7] * lx + R[8] * ly + R[9] * lz).Unit
	local o = cf.Position + d * (depth or 0)
	return { Origin = o, Direction = d, Unit = { Origin = o, Direction = d } }
end
Methods.ViewportPointToRay = Methods.ScreenPointToRay
function Methods:WorldToViewportPoint(p)
	local cf, tn, asp, vs = camBasis(self)
	local R = rawget(cf, "_R")
	local v = p - cf.Position
	local lx = R[1] * v.X + R[4] * v.Y + R[7] * v.Z
	local ly = R[2] * v.X + R[5] * v.Y + R[8] * v.Z
	local lz = R[3] * v.X + R[6] * v.Y + R[9] * v.Z
	local depth = -lz
	if depth <= 1e-4 then
		return Vector3.new(-1e4, -1e4, depth), false
	end
	local sx, sy = lx / depth / (tn * asp), ly / depth / tn
	local x, y = (sx + 1) / 2 * vs.X, (1 - sy) / 2 * vs.Y
	return Vector3.new(x, y, depth), x >= 0 and y >= 0 and x <= vs.X and y <= vs.Y
end
Methods.WorldToScreenPoint = Methods.WorldToViewportPoint
-- raio contra as peças (caixas orientadas) e o terreno
local PARTCLS = { Part = true, WedgePart = true, MeshPart = true, CornerWedgePart = true, TrussPart = true, UnionOperation = true, Seat = true, SpawnLocation = true }
local function rayBox(o, d, cf, size)
	local R = rawget(cf, "_R")
	local p = cf.Position
	local v = o - p
	local ox = R[1] * v.X + R[4] * v.Y + R[7] * v.Z
	local oy = R[2] * v.X + R[5] * v.Y + R[8] * v.Z
	local oz = R[3] * v.X + R[6] * v.Y + R[9] * v.Z
	local dx = R[1] * d.X + R[4] * d.Y + R[7] * d.Z
	local dy = R[2] * d.X + R[5] * d.Y + R[8] * d.Z
	local dz = R[3] * d.X + R[6] * d.Y + R[9] * d.Z
	local tmin, tmax = 0, math.huge
	local nAxis, nSign = 0, 1
	local lo = { ox, oy, oz }
	local ld = { dx, dy, dz }
	local hs = { size.X / 2, size.Y / 2, size.Z / 2 }
	for a = 1, 3 do
		if math.abs(ld[a]) < 1e-9 then
			if lo[a] < -hs[a] or lo[a] > hs[a] then
				return nil
			end
		else
			local t1 = (-hs[a] - lo[a]) / ld[a]
			local t2 = (hs[a] - lo[a]) / ld[a]
			local sgn = -1
			if t1 > t2 then
				t1, t2 = t2, t1
				sgn = 1
			end
			if t1 > tmin then
				tmin, nAxis, nSign = t1, a, sgn
			end
			tmax = math.min(tmax, t2)
			if tmin > tmax then
				return nil
			end
		end
	end
	local n = Vector3.new(nAxis == 1 and nSign or 0, nAxis == 2 and nSign or 0, nAxis == 3 and nSign or 0)
	return tmin, Vector3.new(R[1] * n.X + R[2] * n.Y + R[3] * n.Z, R[4] * n.X + R[5] * n.Y + R[6] * n.Z, R[7] * n.X + R[8] * n.Y + R[9] * n.Z)
end
function Methods:Raycast(origin, dir, params)
	local len = dir.Magnitude
	if len <= 0 then
		return nil
	end
	local d = dir / len
	local ws = self
	local include = params and params.FilterType and params.FilterType.Name == "Include"
	local list = params and params.FilterDescendantsInstances or {}
	local roots = include and list or { ws }
	local excluded = {}
	if not include then
		for _, x in list do
			excluded[x] = true
		end
	end
	local terrain = ws:FindFirstChild("Terrain")
	local useTerrain = false
	local best, bestInst, bestN = len, nil, nil
	local function test(x)
		if excluded[x] then
			return
		end
		local cl = rawget(x, "_c")
		if cl == "Terrain" then
			useTerrain = true
			return
		end
		local pp = rawget(x, "_p")
		if PARTCLS[cl] and pp.CFrame and pp.Size and pp.CanQuery ~= false then
			local tt, n = rayBox(origin, d, pp.CFrame, pp.Size)
			if tt and tt < best then
				best, bestInst, bestN = tt, x, n
			end
		end
		for _, k in rawget(x, "_kids") do
			test(k)
		end
	end
	for _, r in roots do
		if r == terrain then
			useTerrain = true
		elseif type(r) == "table" and getmetatable(r) == Inst and (r == ws or r:IsDescendantOf(ws)) then
			test(r)
		end
	end
	if useTerrain or not include then
		for _, op in TERRAIN_OPS do
			if op.m ~= "Air" and op.m ~= "Water" then
				local tt, n
				if op.k == "ball" then
					tt, n = rayBox(origin, d, CFrame.new(op.p), Vector3.new(op.r * 2, op.r * 2, op.r * 2))
				else
					tt, n = rayBox(origin, d, op.cf, op.size)
				end
				if tt and tt < best then
					best, bestInst, bestN = tt, terrain, n
				end
			end
		end
	end
	if not bestInst then
		return nil
	end
	return { Instance = bestInst, Position = origin + d * best, Normal = bestN, Distance = best, Material = bestInst.Material or Enum.Material.Grass }
end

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
local timers = {}
local function resumeCo(co, ...)
	local ok, e = coroutine.resume(co, ...)
	if not ok then
		report(debug.traceback(co, tostring(e)))
	end
end
function task.spawn(f, ...)
	if type(f) == "thread" then
		resumeCo(f, ...)
		return f
	end
	local co = coroutine.create(f)
	resumeCo(co, ...)
	return co
end
runHandler = function(f, ...)
	resumeCo(coroutine.create(f), ...)
end
-- como no Roblox: o adiado roda no fim do ciclo atual (não no próximo quadro)
local DEFERQ = {}
function task.defer(f, ...)
	local tk = { t = CLOCK, f = f, args = table.pack(...) }
	table.insert(DEFERQ, tk)
	return tk
end
function runDeferred()
	for _ = 1, 8 do
		if #DEFERQ == 0 then
			return
		end
		local q = DEFERQ
		DEFERQ = {}
		for _, tk in q do
			if tk.cancel then
				continue
			end
			if type(tk.f) == "thread" then
				if coroutine.status(tk.f) == "suspended" then
					resumeCo(tk.f, table.unpack(tk.args, 1, tk.args.n))
				end
			else
				task.spawn(tk.f, table.unpack(tk.args, 1, tk.args.n))
			end
		end
	end
	-- sobrou (adiado que adia de novo sem parar): fica para o próximo quadro
end
function task.delay(n, f, ...)
	local tk = { t = CLOCK + (tonumber(n) or 0), f = f, args = table.pack(...) }
	table.insert(timers, tk)
	return tk
end
function task.wait(n)
	local co = coroutine.running()
	if coroutine.isyieldable() then
		local t0 = CLOCK
		table.insert(timers, { t = CLOCK + (tonumber(n) or 0), co = co })
		coroutine.yield()
		return CLOCK - t0
	end
	return 0
end
function task.cancel(tk)
	if type(tk) == "table" then
		tk.cancel = true
	elseif type(tk) == "thread" then
		for _, x in timers do
			if x.co == tk then
				x.cancel = true
			end
		end
		pcall(coroutine.close, tk)
	end
end
function task.synchronize() end
function task.desynchronize() end
local function stepTimers()
	local due, keep = {}, {}
	for _, tk in timers do
		if tk.cancel then
			continue
		end
		if tk.t <= CLOCK then
			table.insert(due, tk)
		else
			table.insert(keep, tk)
		end
	end
	timers = keep
	for _, tk in due do
		if tk.co then
			if coroutine.status(tk.co) == "suspended" then
				resumeCo(tk.co)
			end
		elseif type(tk.f) == "thread" then
			if coroutine.status(tk.f) == "suspended" then
				resumeCo(tk.f, table.unpack(tk.args, 1, tk.args.n))
			end
		else
			task.spawn(tk.f, table.unpack(tk.args, 1, tk.args.n))
		end
	end
end
local function stepSleeping()
	stepTimers()
end
local function wait(n)
	return task.wait(n), CLOCK
end
local function delay(n, f)
	task.delay(n, f)
end
local function spawn(f)
	task.defer(f)
end
local function warn(...)
	local parts = {}
	for i = 1, select("#", ...) do
		table.insert(parts, tostring(select(i, ...)))
	end
	print("[aviso] " .. table.concat(parts, " "))
end
