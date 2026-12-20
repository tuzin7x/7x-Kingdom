-- 7x Kingdom — fogos do Réveillon sobre a base: durante o evento, rojões coloridos sobem de tempos em
-- tempos atrás das muralhas; quando você solta um foguete pelo painel, sai uma salva grande na cor do
-- prêmio sobre o QG. Só visual: o prêmio já veio do servidor.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local F = require(script.Parent:WaitForChild("Fireworks"))

local Sky = {}
local folder: Folder? = nil
local running = false
local center = Vector3.zero

local function ensure(parent: Instance): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "FogosReveillon"
	f.Parent = parent
	folder = f
	return f
end

-- um rojão num ponto aleatório em volta da base
local function ambient(parent: Instance)
	local a = math.random() * math.pi * 2
	local r = 30 + math.random() * 50
	local from = center + Vector3.new(math.cos(a) * r, 2, math.sin(a) * r)
	local to = from + Vector3.new((math.random() - 0.5) * 16, 50 + math.random() * 30, (math.random() - 0.5) * 16)
	F.rocket(parent, from, to, nil, 12 + math.random() * 8)
end

-- liga/desliga conforme a data (chamado a cada estado)
function Sky.update(parent: Instance?, hq: Vector3?)
	local want = parent ~= nil and hq ~= nil and G.nyOn()
	if hq then
		center = hq
	end
	if want and not running then
		running = true
		local f = ensure(parent :: Instance)
		task.spawn(function()
			while running and f.Parent do
				ambient(f)
				task.wait(2.5 + math.random() * 2.5)
			end
		end)
	elseif not want and running then
		running = false
	end
end

-- salva do foguete que você soltou: um grande na cor do prêmio e quatro menores em volta
function Sky.volley(parent: Instance?, hq: Vector3?, col: string?)
	if not parent or not hq then
		return
	end
	local f = ensure(parent)
	F.rocket(f, hq + Vector3.new(0, 4, 0), hq + Vector3.new(0, 70, 0), col, 24)
	for i = 1, 4 do
		local a = i / 4 * math.pi * 2
		local off = Vector3.new(math.cos(a) * 14, 58 + (i % 2) * 8, math.sin(a) * 14)
		F.rocket(f, hq + Vector3.new(0, 4, 0), hq + off, nil, 14, 0.35 + i * 0.18)
	end
end

function Sky.folder(): Folder?
	return folder
end

return Sky
