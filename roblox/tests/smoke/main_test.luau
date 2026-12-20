
-- Teste de fumaça do cliente inteiro (Main): base 3D, mapa, toques, troca de vista e laços por quadro
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

-- música com IDs de teste (no jogo real ficam vazios até o dono escolher as faixas)
local Sfx = require(scripts["Client/Sfx"])
Sfx.MUSIC.city, Sfx.MUSIC.world = "rbxassetid://1", "rbxassetid://2"
-- roda o LocalScript principal
local ok, e = pcall(loaders["Client/Main"])
if not ok then
	report("Main: " .. tostring(e))
end
local Net = require(scripts["Client/Net"])
local Cam = require(scripts["Client/Cam"])
local City = require(scripts["Client/City"])
local World = require(scripts["Client/World"])
local Hud = require(scripts["Client/UI/Hud"])
local Panels = require(scripts["Client/UI/Panels"])

-- liga e desliga som e música
for _, v in { false, true } do
	Net.act("setting", { key = "music", value = v })
	Net.act("setting", { key = "sound", value = v })
end
Sfx.play("boom")

local function frames(n)
	for _ = 1, n do
		RunService.RenderStepped:Fire(1 / 60)
		RunService.Heartbeat:Fire(0.3)
		stepSleeping()
	end
end

push() -- primeiro estado: monta base e mapa
frames(5)
print("base montada:", #City.root:GetChildren(), "objetos; mapa:", #World.root:GetDescendants(), "peças")

-- toques nos modelos com atributo Tap
local taps = 0
local function tapAll(root)
	for _, d in root:GetDescendants() do
		local t = d:GetAttribute("Tap")
		if t then
			Panels.close()
			local part = Instance.new("Part")
			part.Parent = d
			Cam.onTap(part, Vector3.new())
			taps += 1
			if t ~= "home" and not Panels.isOpen() then
				report("toque em " .. t .. " não abriu painel")
			end
			part:Destroy()
		end
	end
	Panels.close()
end
tapAll(City.root)

-- bolhas e placas da base (BillboardGui com botão)
for _, d in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
	if d:IsA("GuiButton") and d:IsDescendantOf(game:GetService("Players").LocalPlayer.PlayerGui) then
		local bb = d.Parent
		if bb and bb.ClassName == "BillboardGui" then
			d.Activated:Fire()
			Panels.close()
		end
	end
end

-- troca para o mapa pelo HUD e toca em tudo
Hud.handlers.toggleView()
frames(5)
tapAll(World.root)
Hud.handlers.focusHome()

-- chão vivo do mapa (WorldGround): rebanhos, placas e flores montados; e a estradinha de um vilarejo
-- num mapa de teste contorna o lago e a serra até chegar na estrada
do
	for _, nome in { "Rebanho", "Placa", "Flores", "Carroca" } do
		if not World.findDecor(nome) then
			report("mapa sem " .. nome)
		end
	end
	local WG = require(scripts["Client/WorldGround"])
	local N, WT, O = 30, 10, Vector3.new(0, 0, 0)
	local grid = {}
	for y = 0, N - 1 do
		grid[y] = {}
		for x = 0, N - 1 do
			-- parede de lago em x = 15 (com uma passagem só em y = 25) e serra em y = 8..10
			local t = 0
			if x == 15 and y ~= 25 then
				t = 3
			elseif y >= 8 and y <= 10 and x < 12 then
				t = 4
			end
			grid[y][x] = { t = t, v = 0.5, h = 0.4 }
		end
	end
	local busy = {}
	local c = { N = N, O = O, WT = WT, grid = grid, busy = busy, cap = Vector3.new(255, 0, 55),
		roads = { { Vector3.new(255, 0, 15), Vector3.new(255, 0, 285) } }, villages = { { x = 5, y = 4, id = 1 } } }
	local net = WG.plan(c)
	if #net.lines ~= 1 then
		report("estradinha de teste não achou a estrada")
	else
		for k in net.path do
			local t = grid[k // N][k % N].t
			if t == 3 or t == 4 then
				report("estradinha passou por água ou serra")
			end
		end
		if not net.path[25 * N + 15] then
			report("estradinha não usou a passagem do lago")
		end
	end
end

-- avança o jogo: constrói, treina, marcha, ataque da IA
local G = require(scripts["Shared/Game"])
local Data = require(scripts["Shared/Data"])
for _, r in Data.RES do
	s.res[r] = 5e6
end
s.gems = 1e5
for _, sl in Data.SLOTS do
	s.b[sl.id] = s.b[sl.id] or { lvl = 0, acc = 0, at = G.now() }
	s.b[sl.id].lvl = math.max(s.b[sl.id].lvl or 0, 9)
end
G.act(s, "build", { slot = "hq" })
G.act(s, "train", { key = "inf1", n = 100 })
s.troops.inf1 = 2000
local sent = 0
for _, o in s.world.objs do
	if sent < 2 and (o.k == "node" or o.k == "mon") then
		if not G.act(s, "march", { target = o.id, hero = s.heroes[1].id, troops = { inf1 = 200 }, type = o.k == "node" and "gather" or "attack" }) then
			sent += 1
		end
	end
end
s.incoming = { { id = 7, name = "Teste", x = 2, y = 2, start = G.now() - 5, arrive = G.now() + 25, troops = { inf1 = 10 } } }
s.worldVer = (s.worldVer or 0) + 1
push()
frames(20)
Hud.handlers.toggleView()
frames(5)
push()
frames(5)
print("marchas:", #s.marches, "toques:", taps)

-- entrada: arrastar, roda do mouse e pinça
local function input(kind, pos)
	return { UserInputType = kind, Position = Vector3.new(pos.X, pos.Y, 0), Delta = Vector3.new(3, 2, 0), KeyCode = Enum.KeyCode.Unknown, UserInputState = Enum.UserInputState.Begin }
end
local mb = Enum.UserInputType.MouseButton1
local i1 = input(mb, Vector2.new(400, 300))
UIS.InputBegan:Fire(i1, false)
UIS.InputChanged:Fire(input(Enum.UserInputType.MouseMovement, Vector2.new(430, 320)), false)
UIS.InputEnded:Fire(i1, false)
UIS.InputChanged:Fire(input(Enum.UserInputType.MouseWheel, Vector2.new(400, 300)), false)
UIS.TouchPinch:Fire({}, 1.3, 0, Enum.UserInputState.Begin, false)
UIS.TouchPinch:Fire({}, 1.3, 0, Enum.UserInputState.Change, false)
UIS.TouchPinch:Fire({}, 1.3, 0, Enum.UserInputState.End, false)
frames(3)

local uniq = {}
for _, er in errors do
	uniq[er] = (uniq[er] or 0) + 1
end
local n = 0
for er, c in uniq do
	n += 1
	print("ERRO (" .. c .. "x): " .. er)
end
print(n == 0 and "CLIENTE OK: nenhum erro" or (n .. " erros distintos"))
