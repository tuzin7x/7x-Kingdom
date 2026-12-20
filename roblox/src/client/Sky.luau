-- 7x Kingdom — ciclo de dia e noite suave (só visual, no cliente)
-- Dia longo, pôr do sol dourado, noite curta e azulada (ainda legível) com os postes acesos, amanhecer.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local B = require(script.Parent:WaitForChild("Build3D"))

local Sky = {}
Sky.PERIOD = 16 * 60 -- segundos por dia completo
Sky.enabled = true

local DAY = { amb = Color3.new(0.4, 0.39, 0.4), out = Color3.new(0.55, 0.54, 0.56), bright = 2.8, exp = 0.12, atm = Color3.new(0.76, 0.84, 0.93), cloud = Color3.new(1, 1, 1) }
local DUSK = { amb = Color3.fromRGB(110, 92, 80), out = Color3.fromRGB(150, 118, 96), bright = 2.2, exp = 0.15, atm = Color3.fromRGB(235, 176, 130), cloud = Color3.fromRGB(255, 196, 150) }
local NIGHT = { amb = Color3.fromRGB(70, 82, 112), out = Color3.fromRGB(92, 108, 150), bright = 0.9, exp = 0.35, atm = Color3.fromRGB(70, 84, 120), cloud = Color3.fromRGB(80, 92, 128) }

-- nuvens do Roblox (Terrain.Clouds): baratas e dão profundidade ao céu
local clouds: Clouds? = nil
pcall(function()
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local c = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
		c.Cover = 0.58
		c.Density = 0.55
		c.Parent = terrain
		clouds = c
	end
end)

-- etapas: { fração do ciclo onde termina, hora no fim, estilo no fim }
local STEPS = {
	{ 0.0, 8, DAY },
	{ 0.64, 16, DAY },
	{ 0.74, 17.7, DUSK }, -- sol baixo e dourado
	{ 0.8, 19.6, NIGHT },
	{ 0.83, 20.5, NIGHT },
	{ 0.9, 28.8, NIGHT }, -- madrugada passa rápido (28.8 = 4h48)
	{ 0.95, 30.4, DUSK }, -- amanhecer
	{ 1.0, 32, DAY },
}

local function lerpStyle(a, b, k)
	return {
		amb = a.amb:Lerp(b.amb, k),
		out = a.out:Lerp(b.out, k),
		bright = a.bright + (b.bright - a.bright) * k,
		exp = a.exp + (b.exp - a.exp) * k,
		atm = a.atm:Lerp(b.atm, k),
		cloud = a.cloud:Lerp(b.cloud, k),
	}
end

-- hora do dia (0 a 24) e estilo de luz para uma fração do ciclo (0 a 1)
function Sky.at(f: number): (number, any)
	f = f % 1
	for i = 2, #STEPS do
		local a, b = STEPS[i - 1], STEPS[i]
		if f <= b[1] then
			local k = (f - a[1]) / math.max(1e-6, b[1] - a[1])
			local h = a[2] + (b[2] - a[2]) * k
			return h % 24, lerpStyle(a[3], b[3], k)
		end
	end
	return 8, DAY
end

-- noite = postes e janelas acesos
function Sky.isNight(): boolean
	local h = Lighting.ClockTime
	return h >= 18.6 or h < 5.6
end

local function apply(h: number, st)
	Lighting.ClockTime = h
	Lighting.Ambient = st.amb
	Lighting.OutdoorAmbient = st.out
	Lighting.Brightness = st.bright
	Lighting.ExposureCompensation = st.exp
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm then
		atm.Color = st.atm
	end
	if clouds then
		clouds.Color = st.cloud
	end
	B.setNight(h >= 18.6 or h < 5.6)
end

function Sky.setEnabled(on: boolean)
	if on == Sky.enabled then
		return
	end
	Sky.enabled = on
	if not on then
		apply(14.6, DAY)
	end
end

-- o ciclo segue o relógio do servidor, então todos veem a mesma hora
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	if not Sky.enabled then
		return
	end
	acc += dt
	if acc < 0.2 then
		return
	end
	acc = 0
	local h, st = Sky.at(workspace:GetServerTimeNow() / Sky.PERIOD)
	apply(h, st)
end)

return Sky
