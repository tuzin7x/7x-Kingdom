-- 7x Kingdom — câmera de estratégia (vista de cima): arrastar, pinça/roda para zoom, toque para selecionar
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Data = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Data"))

local Cam = {}
local camera = workspace.CurrentCamera
local MAPW = Data.MAP * 10 -- largura do mapa-múndi em studs (10 por quadrado)

Cam.CITY_ORIGIN = Vector3.new(0, 0, 0)
Cam.WORLD_ORIGIN = Vector3.new(3000, 0, 0)

-- configuração por vista
local VIEWS = {
	city = { focus = Vector3.new(88, 0, 92), dist = 165, minD = 60, maxD = 330, yaw = math.rad(45), pitch = math.rad(50), lo = Vector3.new(-40, 0, -40), hi = Vector3.new(220, 0, 220) },
	world = { focus = Vector3.new(3000 + MAPW / 2, 0, MAPW / 2), dist = 175, minD = 90, maxD = 640, yaw = math.rad(0), pitch = math.rad(62), lo = Vector3.new(3000, 0, 0), hi = Vector3.new(3000 + MAPW, 0, MAPW) },
}
Cam.view = "city"
Cam.onTap = nil :: ((BasePart?, Vector3?) -> ())?
-- toque e segure (sem arrastar): no mapa-múndi manda tropas para o lugar
Cam.onHold = nil :: ((BasePart?, Vector3?) -> ())?
-- enquanto o dedo está parado, de 0 a 1 até disparar o toque longo (para o anel de carga)
Cam.holdProgress = nil :: ((number, Vector2?) -> ())?
Cam.HOLD = 0.55
-- minijogos com toque na tela (Defesa Antiaérea): recebe cada toque e a câmera não arrasta nem sai da cena
Cam.capture = nil :: ((Vector2) -> ())?
Cam.include = {} :: { Instance } -- o que pode ser tocado

local goal: Vector3? = nil
local function V()
	return VIEWS[Cam.view]
end

function Cam.set(view: string)
	Cam.view = view
	goal = nil
end
function Cam.focus(p: Vector3, instant: boolean?)
	if instant then
		V().focus = p
		goal = nil
	else
		goal = p
	end
end
function Cam.getFocus(): Vector3
	return V().focus
end
function Cam.fit(vw: number)
	-- câmera mais perto (a base enche a tela, como nos jogos de estratégia); em telas estreitas, afasta um pouco
	VIEWS.city.dist = math.clamp(160 * 900 / math.max(500, vw), 125, 230)
end

local function clampFocus(v)
	local p = v.focus
	v.focus = Vector3.new(math.clamp(p.X, v.lo.X, v.hi.X), 0, math.clamp(p.Z, v.lo.Z, v.hi.Z))
end

-- ponto do chão (y = 0) sob um ponto da tela
local function ground(x: number, y: number): Vector3?
	local ray = camera:ScreenPointToRay(x, y)
	if math.abs(ray.Direction.Y) < 1e-4 then
		return nil
	end
	local t = -ray.Origin.Y / ray.Direction.Y
	if t < 0 then
		return nil
	end
	return ray.Origin + ray.Direction * t
end

-- tomada de cinema: por alguns segundos a câmera segue uma função (decolagem, cerco)
type Shot = { t: number, dur: number, fn: (number) -> CFrame, blend: number, cut: boolean?, fov: number? }
local shot: Shot? = nil
-- cut = corte seco (para cenas longe da base, sem atravessar o mapa voando)
function Cam.cinema(fn: (number) -> CFrame, dur: number, cut: boolean?, fov: number?)
	shot = { t = 0, dur = dur, fn = fn, blend = 0, cut = cut, fov = fov }
end
function Cam.stopCinema()
	shot = nil
end
function Cam.inCinema(): boolean
	return shot ~= nil
end
local function apply()
	local v = V()
	local dir = Vector3.new(math.sin(v.yaw) * math.cos(v.pitch), math.sin(v.pitch), math.cos(v.yaw) * math.cos(v.pitch))
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(v.focus + dir * v.dist, v.focus)
end

-- foco de miniatura: nítido no ponto olhado, fundo e frente levemente desfocados
local foco: DepthOfFieldEffect? = nil
local function updFoco(d: number)
	if not foco then
		local f = game:GetService("Lighting"):FindFirstChild("Foco")
		if f and f:IsA("DepthOfFieldEffect") then
			foco = f
		else
			return
		end
	end
	local f = foco :: DepthOfFieldEffect
	f.FocusDistance = d
	f.InFocusRadius = d * 0.5
	f.FarIntensity = math.clamp(0.32 - d / 2000, 0.08, 0.26)
end

-- ---------- entrada ----------
local touches: { [InputObject]: Vector2 } = {}
local dragStart: Vector2? = nil
local moved = 0
local lastPos: Vector2? = nil
local pinching = false
local holdT0 = 0
local holdDone = false

local function count()
	local n = 0
	for _ in touches do
		n += 1
	end
	return n
end

local intro: { t0: number, dur: number, yaw0: number, dist0: number, pitch0: number, yaw1: number, dist1: number, pitch1: number }? = nil
UserInputService.InputBegan:Connect(function(input, gp)
	if gp then
		return
	end
	local cap = Cam.capture
	if cap then
		local ty = input.UserInputType
		if ty == Enum.UserInputType.MouseButton1 or ty == Enum.UserInputType.Touch then
			cap(Vector2.new(input.Position.X, input.Position.Y))
		end
		return
	end
	if intro then
		Cam.skipIntro()
	end
	local sh = shot
	if sh and sh.t < sh.dur - 1.2 then
		sh.dur = sh.t + 1.2 -- toque encerra a tomada de cinema
	end
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
		local p = Vector2.new(input.Position.X, input.Position.Y)
		if t == Enum.UserInputType.Touch then
			touches[input] = p
		end
		if count() <= 1 then
			dragStart, lastPos, moved = p, p, 0
			goal = nil
			holdT0, holdDone = os.clock(), false
		end
	end
end)

UserInputService.InputChanged:Connect(function(input)
	local t = input.UserInputType
	if Cam.capture then
		return
	end
	if (t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch) and lastPos and not pinching then
		if t == Enum.UserInputType.Touch then
			if not touches[input] then
				return
			end
			touches[input] = Vector2.new(input.Position.X, input.Position.Y)
			if count() > 1 then
				return
			end
		elseif not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
			return
		end
		local p = Vector2.new(input.Position.X, input.Position.Y)
		local a, b = ground(lastPos.X, lastPos.Y), ground(p.X, p.Y)
		if a and b and dragStart then
			local v = V()
			v.focus -= (b - a) * Vector3.new(1, 0, 1)
			clampFocus(v)
			moved = math.max(moved, (p - dragStart).Magnitude)
			apply()
		end
		lastPos = p
	elseif t == Enum.UserInputType.MouseWheel then
		local v = V()
		v.dist = math.clamp(v.dist * (input.Position.Z > 0 and 0.88 or 1.12), v.minD, v.maxD)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
		local wasPinch = pinching or count() > 1
		touches[input] = nil
		if Cam.holdProgress then
			Cam.holdProgress(0, nil)
		end
		if dragStart and moved < 12 and not wasPinch and not Cam.capture and not holdDone then
			local p = Vector2.new(input.Position.X, input.Position.Y)
			local ray = camera:ScreenPointToRay(p.X, p.Y)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = Cam.include
			local hit = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
			if Cam.onTap then
				Cam.onTap(hit and hit.Instance or nil, hit and hit.Position or nil)
			end
		end
		if count() == 0 then
			dragStart, lastPos = nil, nil
			pinching = false
		end
	end
end)

local pinchStart = 0
UserInputService.TouchPinch:Connect(function(_, scale, _, state, gp)
	if gp then
		return
	end
	local v = V()
	if state == Enum.UserInputState.Begin then
		pinching = true
		pinchStart = v.dist
	elseif state == Enum.UserInputState.Change then
		v.dist = math.clamp(pinchStart / math.max(0.2, scale), v.minD, v.maxD)
	else
		pinching = false
	end
end)

-- abertura: a câmera desce girando sobre a base até a vista normal
function Cam.intro(dur: number?)
	local v = VIEWS.city
	intro = { t0 = os.clock(), dur = dur or 4.2, yaw0 = v.yaw + math.rad(150), dist0 = v.dist * 1.8, pitch0 = math.rad(28), yaw1 = v.yaw, dist1 = v.dist, pitch1 = v.pitch }
end
function Cam.skipIntro()
	local it = intro
	if it then
		local v = VIEWS.city
		v.yaw, v.dist, v.pitch = it.yaw1, it.dist1, it.pitch1
		intro = nil
	end
end
-- toque longo: dedo parado no mesmo lugar por Cam.HOLD segundos
local function holdTick()
	local ds = dragStart
	if not ds or holdDone or pinching or count() > 1 or moved >= 12 or Cam.capture or not Cam.onHold then
		return
	end
	local k = (os.clock() - holdT0) / Cam.HOLD
	if k < 0.2 then
		return
	end
	if Cam.holdProgress then
		Cam.holdProgress(math.min(1, k), lastPos)
	end
	if k >= 1 then
		holdDone = true
		if Cam.holdProgress then
			Cam.holdProgress(0, nil)
		end
		local p = lastPos or ds
		local ray = camera:ScreenPointToRay(p.X, p.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = Cam.include
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
		local f = Cam.onHold
		if f then
			f(hit and hit.Instance or nil, hit and hit.Position or nil)
		end
	end
end
RunService.RenderStepped:Connect(function(dt)
	holdTick()
	local v = V()
	local it = intro
	if it then
		local k = math.clamp((os.clock() - it.t0) / it.dur, 0, 1)
		local e = 1 - (1 - k) ^ 3
		local cv = VIEWS.city
		cv.yaw = it.yaw0 + (it.yaw1 - it.yaw0) * e
		cv.dist = it.dist0 + (it.dist1 - it.dist0) * e
		cv.pitch = it.pitch0 + (it.pitch1 - it.pitch0) * e
		if k >= 1 then
			intro = nil
		end
	end
	if goal then
		v.focus = v.focus:Lerp(goal, math.min(1, dt * 5))
		if (v.focus - goal).Magnitude < 0.5 then
			goal = nil
		end
		clampFocus(v)
	end
	apply()
	updFoco(if shot then 120 else v.dist)
	local sh = shot
	if sh then
		sh.t += math.min(dt, 0.1)
		-- entra e sai suavemente da vista normal
		local k = math.min(1, sh.t / 1.2, math.max(0, sh.dur - sh.t) / 1.2)
		local e = if sh.cut then 1 else k * k * (3 - 2 * k)
		local ok, cf = pcall(sh.fn, sh.t)
		if ok and typeof(cf) == "CFrame" then
			camera.CFrame = camera.CFrame:Lerp(cf, e)
		end
		if sh.fov then
			camera.FieldOfView = sh.fov
		end
		if sh.t >= sh.dur then
			shot = nil
		end
	end
end)

-- posição na tela de um ponto do mundo (para setas do tutorial)
function Cam.toScreen(p: Vector3): (Vector2, boolean)
	local sp, onScreen = camera:WorldToViewportPoint(p)
	return Vector2.new(sp.X, sp.Y), onScreen and sp.Z > 0
end

apply()
return Cam
