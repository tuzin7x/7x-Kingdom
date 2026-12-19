-- 7x Kingdom — clima (só visual, no cliente): céu limpo, nublado, chuva com relâmpagos ou neve.
-- O clima muda a cada 20 minutos do relógio do servidor e é o mesmo para todos.
-- As partículas caem de uma placa invisível que acompanha a câmera, então pesam pouco no celular.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Weather = {}
Weather.PERIOD = 20 * 60
Weather.enabled = true
Weather.KINDS = {
	clear = { name = "Céu limpo", icon = "☀️", cover = 0.45, density = 0.45, rain = 0, snow = 0, bright = 0, sat = 0, tint = Color3.new(1, 1, 1) },
	cloudy = { name = "Nublado", icon = "⛅", cover = 0.78, density = 0.62, rain = 0, snow = 0, bright = -0.03, sat = -0.08, tint = Color3.new(1, 1, 1) },
	rain = { name = "Chuva", icon = "🌧️", cover = 0.92, density = 0.85, rain = 1, snow = 0, bright = -0.07, sat = -0.18, tint = Color3.fromRGB(225, 232, 245) },
	snow = { name = "Neve", icon = "❄️", cover = 0.85, density = 0.7, rain = 0, snow = 1, bright = 0.03, sat = -0.12, tint = Color3.fromRGB(232, 240, 255) },
}
-- chances (%): limpo 55, nublado 20, chuva 17, neve 8
local TABLE = { { "clear", 55 }, { "cloudy", 20 }, { "rain", 17 }, { "snow", 8 } }
-- no fim de ano (15/12 a 6/1) neva bem mais: limpo 35, nublado 20, chuva 5, neve 40
local XMAS_TABLE = { { "clear", 35 }, { "cloudy", 20 }, { "rain", 5 }, { "snow", 40 } }
local function isXmas(t: number): boolean
	local d = os.date("!*t", math.floor(t)) :: any
	return (d.month == 12 and d.day >= 15) or (d.month == 1 and d.day <= 6)
end

-- clima de um período (determinístico: mesmo resultado em qualquer cliente)
function Weather.kindAt(period: number): string
	local x = bit32.band(math.floor(period) * 2654435761, 0xFFFFFFFF)
	x = bit32.bxor(x, bit32.rshift(x, 16))
	x = bit32.band(x * 73244475, 0xFFFFFFFF)
	x = bit32.bxor(x, bit32.rshift(x, 16))
	local roll = x % 100
	for _, e in (isXmas(period * Weather.PERIOD) and XMAS_TABLE or TABLE) do
		if roll < e[2] then
			return e[1]
		end
		roll -= e[2]
	end
	return "clear"
end
function Weather.now(): string
	return Weather.kindAt(workspace:GetServerTimeNow() / Weather.PERIOD)
end

-- ---------- peças ----------
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "Clima"
cc.Parent = Lighting
local flash = Instance.new("ColorCorrectionEffect")
flash.Name = "Relampago"
flash.Parent = Lighting

local sky = Instance.new("Part")
sky.Name = "Clima"
sky.Anchored = true
sky.CanCollide = false
sky.CanQuery = false
sky.CanTouch = false
sky.CastShadow = false
sky.Transparency = 1
sky.Size = Vector3.new(170, 1, 170)
sky.Parent = workspace

local DROP = "rbxasset://textures/particles/sparkles_main.dds"
local rain = Instance.new("ParticleEmitter")
rain.Name = "Chuva"
rain.Texture = DROP
rain.Color = ColorSequence.new(Color3.fromRGB(190, 210, 235))
rain.LightEmission = 0.2
rain.Transparency = NumberSequence.new(0.35)
rain.Size = NumberSequence.new(0.22)
rain.Squash = NumberSequence.new(2.6)
rain.Orientation = Enum.ParticleOrientation.VelocityParallel
rain.EmissionDirection = Enum.NormalId.Bottom
rain.Speed = NumberRange.new(85, 100)
rain.Lifetime = NumberRange.new(0.9, 1.1)
rain.SpreadAngle = Vector2.new(4, 4)
rain.Rate = 0
rain.Parent = sky

local snow = Instance.new("ParticleEmitter")
snow.Name = "Neve"
snow.Texture = DROP
snow.Color = ColorSequence.new(Color3.new(1, 1, 1))
snow.LightEmission = 0.4
snow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(0.9, 0.1), NumberSequenceKeypoint.new(1, 1) })
snow.Size = NumberSequence.new(0.35)
snow.EmissionDirection = Enum.NormalId.Bottom
snow.Speed = NumberRange.new(6, 10)
snow.Lifetime = NumberRange.new(8, 10)
snow.SpreadAngle = Vector2.new(30, 30)
snow.RotSpeed = NumberRange.new(-60, 60)
snow.Acceleration = Vector3.new(1.5, -1, 0.8)
snow.Rate = 0
snow.Parent = sky

local clouds: Clouds? = nil
pcall(function()
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	clouds = terrain and terrain:FindFirstChildOfClass("Clouds")
end)

-- ---------- transição suave ----------
local cur = { cover = 0.58, density = 0.55, rain = 0, snow = 0, bright = 0, sat = 0, tint = Color3.new(1, 1, 1) }
local kind = "clear"
Weather.onChange = nil :: ((string) -> ())?

local function stepTo(target, k: number)
	cur.cover += (target.cover - cur.cover) * k
	cur.density += (target.density - cur.density) * k
	cur.rain += (target.rain - cur.rain) * k
	cur.snow += (target.snow - cur.snow) * k
	cur.bright += (target.bright - cur.bright) * k
	cur.sat += (target.sat - cur.sat) * k
	cur.tint = cur.tint:Lerp(target.tint, k)
	rain.Rate = math.floor(cur.rain * 950)
	snow.Rate = math.floor(cur.snow * 260)
	cc.Brightness = cur.bright
	cc.Saturation = cur.sat
	cc.TintColor = cur.tint
	if clouds then
		clouds.Cover = cur.cover
		clouds.Density = cur.density
	end
end

local function lightning()
	flash.Brightness = 0.35
	flash.Contrast = 0.1
	TweenService:Create(flash, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0, Contrast = 0 }):Play()
end

function Weather.setEnabled(on: boolean)
	Weather.enabled = on
	if not on then
		stepTo(Weather.KINDS.clear, 1)
	end
end

local acc = 0
local nextBolt = os.clock() + 20
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.2 then
		return
	end
	local step = acc
	acc = 0
	-- placa das partículas acompanha a câmera, 55 studs acima do ponto olhado
	local cam = workspace.CurrentCamera
	if cam then
		local p = cam.CFrame.Position + cam.CFrame.LookVector * 40
		sky.CFrame = CFrame.new(p.X, math.max(p.Y, 0) + 55, p.Z)
	end
	if not Weather.enabled then
		return
	end
	local k = Weather.now()
	if k ~= kind then
		kind = k
		if Weather.onChange then
			Weather.onChange(k)
		end
	end
	-- ~8 s para trocar de um clima para outro
	stepTo(Weather.KINDS[kind], math.min(1, step / 2.5))
	if kind == "rain" and os.clock() > nextBolt then
		nextBolt = os.clock() + 18 + math.random() * 40
		lightning()
	end
end)

-- força um clima agora, sem transição (usado nas fotos de teste)
function Weather.force(k: string)
	kind = k
	stepTo(Weather.KINDS[k], 1)
	Weather.now = function()
		return k
	end
end

return Weather
