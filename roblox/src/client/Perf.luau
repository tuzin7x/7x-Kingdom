-- 7x Kingdom — medidor de desempenho: na primeira vez, mede os quadros por segundo por alguns
-- segundos. Se o aparelho estiver lento, liga o modo leve (sem sombras, animações mais econômicas)
-- e avisa. Só roda enquanto a pessoa nunca mexeu na opção "Sombras" (settings.fx == nil).
local RunService = game:GetService("RunService")

local Perf = {}
Perf.MIN_FPS = 28 -- abaixo disso, liga o modo leve
Perf.WARMUP = 8 -- segundos para a cena carregar antes de medir
Perf.SAMPLE = 12 -- segundos de medição

local started = false

-- media(lista de dt) → quadros por segundo
function Perf.fps(dts: { number }): number
	local sum = 0
	for _, d in dts do
		sum += d
	end
	if sum <= 0 then
		return 60
	end
	return #dts / sum
end

-- começa a medição uma única vez; onSlow é chamada se a média ficar abaixo de MIN_FPS
function Perf.start(fxSetting: boolean?, onSlow: (number) -> ())
	if started or fxSetting ~= nil then
		return
	end
	started = true
	task.delay(Perf.WARMUP, function()
		local dts: { number } = {}
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function(dt: number)
			table.insert(dts, math.min(dt, 0.5))
			if os.clock() - t0 >= Perf.SAMPLE then
				conn:Disconnect()
				local f = Perf.fps(dts)
				if f < Perf.MIN_FPS then
					onSlow(f)
				end
			end
		end)
	end)
end

return Perf
