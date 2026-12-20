-- Exporta a cena 3D (peças, terreno e câmera) em JSON para o visualizador (tests/view/render.mjs)
local RunService = game:GetService("RunService")
-- MODELOS3D (render.sh): modelos do Blender como o Roblox importa (uma MeshPart por cor, caixa sem giro)
if type(PREVIA_MODELOS) == "table" then
	local pasta = Instance.new("Folder")
	pasta.Name = "Modelos3D"
	for nome, pecas in PREVIA_MODELOS do
		local m = Instance.new("Model")
		m.Name = nome
		for _, p in pecas do
			local q = Instance.new("MeshPart")
			q.Name = p[1]
			q.CFrame = CFrame.new(p[2], p[3], p[4])
			q.Size = Vector3.new(p[5], p[6], p[7])
			q.Color = Color3.fromHex(p[8])
			q.Material = if p[9] >= 0.5 then Enum.Material.Metal else Enum.Material.SmoothPlastic
			q.MeshId = "previa:" .. nome .. "/" .. p[1]
			q.Parent = m
		end
		m.Parent = pasta
	end
	pasta.Parent = game:GetService("ReplicatedStorage")
end
local ok, e = pcall(loaders["Client/Main"])
if not ok then
	report("Main: " .. tostring(e))
end
local Hud = require(scripts["Client/UI/Hud"])
local Cam = require(scripts["Client/Cam"])

local function frames(n)
	for _ = 1, n do
		RunService.RenderStepped:Fire(1 / 60)
		RunService.Heartbeat:Fire(0.3)
		stepSleeping()
	end
end

-- luz fixa de dia nas fotos (o ciclo de dia e noite é testado à parte, no fim)
s.settings.daynight = false
-- base desenvolvida para a foto
local level = tonumber(SCENE_LEVEL) or 12
for _, sl in Data.SLOTS do
	if (sl.hq or 1) <= level + 2 then
		s.b[sl.id] = s.b[sl.id] or { lvl = 0, acc = 0, at = G.now() }
		s.b[sl.id].lvl = math.max(s.b[sl.id].lvl or 0, math.min(level, 25))
	end
end
s.troops.inf1, s.troops.tnk1, s.troops.art1 = 3000, 800, 600
G.act(s, "build", { slot = "farm2" })
push()
frames(10)

local function num(x)
	if x ~= x or x == math.huge or x == -math.huge then
		return "0"
	end
	return string.format("%.3f", x)
end
local function col(c)
	return '"' .. c:ToHex() .. '"'
end
local out = {}
local function emit(str)
	table.insert(out, str)
end
local WORLD_CULL: (() -> ())? = nil
-- VIEWS_WANT (posto pelo render.sh): só exporta as vistas pedidas
local WANT: { [string]: boolean }? = nil
if type(VIEWS_WANT) == "string" then
	local w = {}
	for v in string.gmatch(VIEWS_WANT, "[^,]+") do
		w[v] = true
	end
	WANT = w
end
local function dump(view)
	if WANT and not WANT[view] then
		return
	end
	if WORLD_CULL then
		WORLD_CULL() -- o mapa monta só o que está perto da câmera
	end
	local parts = {}
	for _, d in workspace:GetDescendants() do
		local p = rawget(d, "_p")
		local cl = rawget(d, "_c")
		if (cl == "Part" or cl == "WedgePart" or cl == "CornerWedgePart" or cl == "TrussPart" or cl == "MeshPart") and p.CFrame and p.Size then
			local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = p.CFrame:GetComponents()
			local c = p.Color or Color3.new(0.64, 0.64, 0.64)
			local mat = p.Material and p.Material.Name or "Plastic"
			local shape = cl == "WedgePart" and "Wedge" or cl == "CornerWedgePart" and "CornerWedge" or (p.Shape and p.Shape.Name or "Block")
			local lt = ""
			for _, k in rawget(d, "_kids") or {} do
				local kc = rawget(k, "_c")
				if kc == "PointLight" or kc == "SpotLight" or kc == "SurfaceLight" then
					local kp = rawget(k, "_p")
					lt = string.format(',"l":[%s,%s,%s]', num(kp.Range or 8), num(kp.Brightness or 1), col(kp.Color or Color3.new(1, 1, 1)))
				end
			end
			if cl == "MeshPart" and p.MeshId then
				lt ..= ',"mesh":"' .. p.MeshId .. '"'
			end
			local fa = rawget(d, "_attrs") and rawget(d, "_attrs").Bandeira
			if fa then
				lt ..= ',"fl":"' .. fa .. '"'
			end
			table.insert(parts, string.format('{"s":[%s,%s,%s],"c":[%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s],"col":%s,"m":"%s","sh":"%s","t":%s,"n":%s' .. lt .. '}',
				num(p.Size.X), num(p.Size.Y), num(p.Size.Z), num(x), num(y), num(z), num(r00), num(r01), num(r02), num(r10), num(r11), num(r12), num(r20), num(r21), num(r22),
				col(c), mat, shape, num(p.Transparency or 0), (p.Material and p.Material.Name == "Neon") and "1" or "0"))
		end
	end
	local terr = {}
	for _, op in TERRAIN_OPS do
		if op.cf then
			local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = op.cf:GetComponents()
			table.insert(terr, string.format('{"k":"' .. op.k .. '","s":[%s,%s,%s],"c":[%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s],"m":"%s"}', num(op.size.X), num(op.size.Y), num(op.size.Z), num(x), num(y), num(z), num(r00), num(r01), num(r02), num(r10), num(r11), num(r12), num(r20), num(r21), num(r22), op.m))
		else
			table.insert(terr, string.format('{"k":"ball","p":[%s,%s,%s],"r":%s,"m":"%s"}', num(op.p.X), num(op.p.Y), num(op.p.Z), num(op.r), op.m))
		end
	end
	local tc = {}
	for k, c in TERRAIN_COLORS do
		table.insert(tc, '"' .. k .. '":' .. col(c))
	end
	local camCF = workspace.CurrentCamera.CFrame
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = camCF:GetComponents()
	local L = game:GetService("Lighting")
	local light = string.format('{"clock":%s,"amb":%s,"oamb":%s,"bright":%s}', num(L.ClockTime or 14), col(L.Ambient or Color3.new(0.5, 0.5, 0.5)), col(L.OutdoorAmbient or Color3.new(0.5, 0.5, 0.5)), num(L.Brightness or 2))
	emit(string.format('"%s":{"parts":[%s],"terrain":[%s],"tcol":{%s},"cam":{"c":[%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s],"fov":%s},"light":%s}', view, table.concat(parts, ","), table.concat(terr, ","), table.concat(tc, ","),
		num(x), num(y), num(z), num(r00), num(r01), num(r02), num(r10), num(r11), num(r12), num(r20), num(r21), num(r22), num(workspace.CurrentCamera.FieldOfView or 70), light))
end
dump("city")
do
	-- como a câmera do jogo mostra a base num celular deitado (844 de largura)
	local camKeep = workspace.CurrentCamera.CFrame
	local fovKeep = workspace.CurrentCamera.FieldOfView
	local yaw, pitch, dist = math.rad(45), math.rad(50), 160 * 900 / 844
	local focus = Vector3.new(88, 0, 92)
	local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
	workspace.CurrentCamera.FieldOfView = 40
	workspace.CurrentCamera.CFrame = CFrame.lookAt(focus + dir * dist, focus)
	dump("jogo")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(focus + dir * 95 + Vector3.new(-10, 0, -10), focus + Vector3.new(-10, 0, -10))
	dump("jogo_perto")
	workspace.CurrentCamera.CFrame = camKeep
	workspace.CurrentCamera.FieldOfView = fovKeep
end
do
	local camKeep = workspace.CurrentCamera.CFrame
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(196, 17, 54), Vector3.new(180, 12.5, 64))
	dump("portao")
	workspace.CurrentCamera.CFrame = camKeep
end
-- castelo do QG em cada estágio (1, 3 e 5), canto da muralha com torre e o portão visto de fora
do
	local City = require(scripts["Client/City"])
	local camKeep = workspace.CurrentCamera.CFrame
	local keepLvl = s.b.hq.lvl
	local hq = Vector3.new(84, 4, 84)
	for _, v in { { "qg_n1", 2 }, { "qg_n2", 6 }, { "qg_n3", 12 }, { "qg_n4", 16 }, { "qg_n5", 22 } } do
		s.b.hq.lvl = v[2]
		push()
		City.update(s)
		frames(3)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(hq + Vector3.new(30, 26, 36), hq + Vector3.new(0, 7, 0))
		dump(v[1])
		if v[1] == "qg_n5" then
			-- a base com o QG no estágio 5, na câmera do jogo
			local fovK = workspace.CurrentCamera.FieldOfView
			local yaw, pitch = math.rad(45), math.rad(50)
			local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
			local focus = Vector3.new(88, 0, 92)
			workspace.CurrentCamera.FieldOfView = 40
			workspace.CurrentCamera.CFrame = CFrame.lookAt(focus + dir * (160 * 900 / 844), focus)
			dump("jogo_qg5")
			workspace.CurrentCamera.FieldOfView = fovK
		end
	end
	s.b.hq.lvl = keepLvl
	push()
	City.update(s)
	frames(3)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(214, 30, 214), Vector3.new(176, 6, 170))
	dump("muralha_canto")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(232, 30, 90), Vector3.new(180, 8, 64))
	dump("portao_fora")
	workspace.CurrentCamera.CFrame = camKeep
end
-- Posto de Intendência: remessa saindo e remessa chegando pelo portão
do
	local City = require(scripts["Client/City"])
	local camKeep = workspace.CurrentCamera.CFrame
	City.supplyTruck("in", "food")
	frames(26)
	City.supplyTruck("out", "steel")
	frames(50)
	-- task.delay não roda no Roblox falso: abre a cancela direto
	require(scripts["Client/CityScene"]).setGateBar(1)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(156, 20, 92), Vector3.new(182, 3, 64))
	dump("remessa")
	require(scripts["Client/CityScene"]).setGateBar(0)
	workspace.CurrentCamera.CFrame = camKeep
end
local cc = Vector3.new(69.8, 0, 69.8)
local camSave = workspace.CurrentCamera.CFrame
workspace.CurrentCamera.CFrame = CFrame.lookAt(cc + Vector3.new(-22, 16, -22), cc + Vector3.new(4, 4, 4))
dump("praca")
-- cidade viva (CityLife): moradores nas calçadas, fumaça das chaminés, pássaros no castelo, obra e holofotes
do
	local camKeep = workspace.CurrentCamera.CFrame
	local fovKeep = workspace.CurrentCamera.FieldOfView
	frames(12)
	workspace.CurrentCamera.FieldOfView = 40
	local function look(f: Vector3, yaw: number, pitch: number, dist: number)
		local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
		workspace.CurrentCamera.CFrame = CFrame.lookAt(f + dir * dist, f)
	end
	look(Vector3.new(84, 0, 74), math.rad(45), math.rad(44), 120)
	dump("cidade_viva")
	-- crianças acenando na escadaria do castelo (câmera em cima da avenida norte-sul)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(99, 12, 119), Vector3.new(86, 2, 97))
	dump("cidade_viva_perto")
	-- calçada da avenida leste-oeste com moradores, bancos e postes
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(150, 11, 82), Vector3.new(136, 1, 64))
	dump("cidade_viva_rua")
	-- a fazenda 2 em obra (andaimes, guindaste, operários martelando)
	local City = require(scripts["Client/City"])
	local keepB = s.builders[1]
	local t0 = G.now()
	s.builders[1] = { slot = "farm2", to = (s.b.farm2 and s.b.farm2.lvl or 0) + 1, start = t0, ["end"] = t0 + 900, helps = 0, ask = false, label = "Fazenda" }
	City.update(s)
	frames(20)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(62, 17, 158), Vector3.new(42, 3, 139))
	dump("cidade_viva_obra")
	s.builders[1] = keepB
	City.update(s)
	look(Vector3.new(130, 6, 40), math.rad(45), math.rad(32), 70)
	dump("cidade_viva_fabrica")
	look(Vector3.new(84, 22, 84), math.rad(45), math.rad(24), 110)
	dump("cidade_viva_ceu")
	local L = game:GetService("Lighting")
	local h, st = require(scripts["Client/Sky"]).at(0.86)
	local keep = { L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness }
	L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness = h, st.amb, st.out, st.bright
	require(scripts["Client/Build3D"]).setNight(true)
	frames(3)
	look(Vector3.new(88, 10, 88), math.rad(45), math.rad(30), 230)
	dump("cidade_viva_noite")
	L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness = keep[1], keep[2], keep[3], keep[4]
	require(scripts["Client/Build3D"]).setNight(false)
	workspace.CurrentCamera.CFrame = camKeep
	workspace.CurrentCamera.FieldOfView = fovKeep
end
-- entrada do Labirinto das Trincheiras (noroeste, fora da muralha)
do
	local mz = require(scripts["Client/CityScene"]).MAZE
	workspace.CurrentCamera.CFrame = CFrame.lookAt(mz + Vector3.new(22, 26, 46), mz + Vector3.new(0, 1, 0))
	dump("labirinto_entrada")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(mz + Vector3.new(6, 7, 30), mz + Vector3.new(0, 6, 14))
	dump("labirinto_portao")
end
-- Campo da Trégua (só no Natal): futebol na neve fora da muralha
do
	local TP = require(scripts["Client/TrucePitch"])
	local keep = G.now
	G.now = function()
		return 1797768000
	end
	TP.update(workspace)
	G.now = keep
	local p = TP.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(-6, 24, 40), p + Vector3.new(0, 0, -2))
	dump("tregua_campo")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(-22, 5, 12), p + Vector3.new(-14, 1.5, 0))
	dump("tregua_gol")
end
-- Cais da Pescaria na margem sul do lago do porto
do
	local FP = require(scripts["Client/FishPier"])
	FP.update(workspace)
	local p = FP.SHORE
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(14, 14, 22), p + Vector3.new(-6, 0, -8))
	dump("pescaria")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(-2, 4, -2), p + Vector3.new(-8, 1, -12))
	dump("pescaria_perto")
end
-- Autódromo do Rali a leste do estádio: pista oval, pórtico de chegada, arquibancada e carros de 1907
do
	local RT = require(scripts["Client/RallyTrack"])
	RT.update(workspace)
	local p = RT.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(-58, 52, 70), p + Vector3.new(4, 0, -4))
	dump("rali")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(10, 6, 14), p + Vector3.new(24, 2, -2))
	dump("rali_perto")
end
-- Horta da Vitória fora da muralha oeste: canteiros em fases diferentes, espantalho, galpão e galinheiro
do
	local GD = require(scripts["Client/Garden3D"])
	local d = G.gardenState(s)
	local now = G.now()
	local function put(i, id, f, w)
		local len = G.Garden.BY_ID[id].t
		d.plots[tostring(i)] = { id = id, t0 = now - math.floor(len * f), t1 = now - math.floor(len * f) + len, w = w }
	end
	put(1, "tomate", 1.2, true)
	put(2, "milho", 1.1, false)
	put(3, "abobora", 1.5, false)
	put(4, "cenoura", 0.6, true)
	put(5, "alface", 0.2, false)
	push()
	frames(2)
	GD.tick()
	local p = GD.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(34, 30, 30), p + Vector3.new(0, 0, 2))
	dump("horta")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(16, 7, -6), p + Vector3.new(-2, 1, -6))
	dump("horta_perto")
end
-- Tenda dos Oficiais (Memória do Quartel), ao lado da horta
do
	local MT = require(scripts["Client/MemoTent"])
	MT.update(workspace, 10)
	local p = MT.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(24, 11, 16), p + Vector3.new(0, 2, 0))
	dump("memoria_tenda")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(10, 4.6, 8), p + Vector3.new(0, 2.6, 0))
	dump("memoria_tenda_perto")
end
-- Banca da Estação (Caça ao Espião), ao lado da estação de trem
do
	local SK = require(scripts["Client/SpyKiosk"])
	SK.update(workspace, 10)
	local p = SK.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(14, 12, 22), p + Vector3.new(0, 2, 0))
	dump("espiao_banca")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(3, 4.5, 11), p + Vector3.new(-2, 2.8, 1))
	dump("espiao_banca_perto")
end
-- Voos para Berlim: aviões de carga dando voltas sobre a base e paraquedinhas de doces
do
	local LP = require(scripts["Client/LiftPlanes"])
	local sv = G.newState("Voos")
	sv.b.hq.lvl = 11
	local dv = G.liftState(sv)
	dv.planes = { ["1"] = { c = "doces", t1 = G.now() + 600 }, ["2"] = { c = "carvao", t1 = G.now() + 300 } }
	LP.update(workspace, sv)
	local m = workspace:FindFirstChild("VoosParaBerlim")
	local pl = m and m:FindFirstChild("AviaoDeCarga")
	if pl then
		-- coloca o primeiro avião perto da câmera para a vista de perto
		pl:PivotTo(CFrame.new(150, 72, 40) * CFrame.Angles(0, math.rad(-60), 0))
	end
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(170, 80, 62), Vector3.new(150, 72, 40))
	dump("voos_aviao")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(88, 120, 300), Vector3.new(88, 30, 88))
	dump("voos_ceu")
	LP.update(nil, nil)
end
-- Laboratório de Inventos, ao sul dos trilhos
do
	local LH = require(scripts["Client/LabHouse"])
	LH.update(workspace, 10)
	local p = LH.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(18, 16, -26), p + Vector3.new(0, 3, 0))
	dump("laboratorio_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(8, 6, -14), p + Vector3.new(0, 3, -2))
	dump("laboratorio_3d_perto")
end
-- Fábrica da Linha de Montagem, ao sul dos trilhos
do
	local MF = require(scripts["Client/MergeFactory"])
	MF.update(workspace, 10)
	frames(3)
	local p = MF.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(-16, 18, -30), p + Vector3.new(2, 3, 0))
	dump("montagem_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(6, 6, -16), p + Vector3.new(2, 2.5, -3))
	dump("montagem_3d_perto")
end
-- Salão do Bingo, ao sul dos trilhos
do
	local BT = require(scripts["Client/BingoTent"])
	BT.update(workspace, 10)
	frames(3)
	local p = BT.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(14, 17, -28), p + Vector3.new(0, 3, 0))
	dump("bingo_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(-1, 5, -17), p + Vector3.new(-2, 2.5, -6))
	dump("bingo_3d_perto")
end
-- Banco do Reino (Cofre do General), ao sul dos trilhos
do
	local VB = require(scripts["Client/VaultBank"])
	VB.update(workspace, 10)
	frames(3)
	local p = VB.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(14, 17, -30), p + Vector3.new(0, 3, 0))
	dump("cofre_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(12, 6, -14), p + Vector3.new(8, 3.5, 0))
	dump("cofre_3d_perto")
end
-- Campo de Aeromodelos, a oeste da muralha
do
	local GF = require(scripts["Client/GlideField"])
	GF.update(workspace, 10)
	frames(40)
	local p = GF.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(34, 24, 30), p + Vector3.new(0, 3, 2))
	dump("aeromodelos_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(14, 9, 28), p + Vector3.new(-2, 4, 12))
	dump("aeromodelos_3d_perto")
end
-- Hipódromo, a oeste da muralha
do
	local DT = require(scripts["Client/DerbyTrack"])
	DT.update(workspace, 10)
	frames(30)
	local p = DT.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(30, 30, 42), p + Vector3.new(0, 1, 2))
	dump("hipodromo_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(10, 6, 30), p + Vector3.new(-4, 3, 10))
	dump("hipodromo_3d_perto")
end
-- Torre do Cartógrafo e Mesa de Guerra
do
	local WR = require(scripts["Client/WarRoom"])
	WR.update(workspace, 10)
	frames(20)
	local p = WR.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(30, 26, 26), p + Vector3.new(0, 4, 0))
	dump("estrategia_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(5, 3.2, 19), p + Vector3.new(0, 1.8, 9))
	dump("estrategia_3d_perto")
end
-- Tanque do Almirantado (Batalha Naval)
do
	local NP = require(scripts["Client/NavyPond"])
	NP.update(workspace, 10)
	frames(20)
	local p = NP.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(26, 26, 34), p + Vector3.new(0, 2, -3))
	dump("naval_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(8, 7, 20), p + Vector3.new(-2, 1, 0))
	dump("naval_3d_perto")
end
-- Colina das Bandeiras (quatro em linha)
do
	local HB = require(scripts["Client/HillBoard"])
	HB.update(workspace, 10)
	frames(20)
	local p = HB.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(30, 24, 28), p + Vector3.new(0, 3, 0))
	dump("colina_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(18, 7, 8), p + Vector3.new(-1, 6, -1))
	dump("colina_3d_perto")
end
-- Salão dos Brasões (Enigma dos Brasões)
do
	local HH = require(scripts["Client/HeraldHall"])
	HH.update(workspace, 10)
	frames(20)
	local p = HH.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(24, 20, 30), p + Vector3.new(0, 4, 0))
	dump("brasoes_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(4, 5, 16), p + Vector3.new(0, 4, -4))
	dump("brasoes_3d_perto")
end
do
	local PW = require(scripts["Client/PipeWorks"])
	PW.update(workspace, 10)
	frames(20)
	local p = PW.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(26, 22, 34), p + Vector3.new(0, 4, 0))
	dump("oleoduto_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(6, 7, 20), p + Vector3.new(-2, 3, 0))
	dump("oleoduto_3d_perto")
end
do
	local CY = require(scripts["Client/CrateYard"])
	CY.update(workspace, 10)
	frames(20)
	local p = CY.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(30, 20, 26), p + Vector3.new(0, 3, 0))
	dump("deposito_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(18, 6, 8), p + Vector3.new(0, 4, -2))
	dump("deposito_3d_perto")
end
do
	local XT = require(scripts["Client/XmasTree"])
	local keep = G.now
	G.now = function()
		return 1797768000
	end
	XT.update(workspace, 10, 16, true)
	G.now = keep
	frames(20)
	local p = XT.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(26, 20, 30), p + Vector3.new(0, 7, 0))
	dump("arvore_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(10, 6, 16), p + Vector3.new(0, 7, 0))
	dump("arvore_3d_perto")
end
do
	local RH = require(scripts["Client/ReversiHall"])
	RH.update(workspace, 10)
	frames(20)
	local p = RH.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(20, 22, 30), p + Vector3.new(0, 2, 0))
	dump("cerco_3d")
end
do
	local MT = require(scripts["Client/MosaicTower"])
	MT.update(workspace, 10)
	frames(20)
	local p = MT.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(16, 20, 34), p + Vector3.new(0, 4, 0))
	dump("mosaico_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(-4, 7, 12), p + Vector3.new(-2, 6, -4))
	dump("mosaico_3d_perto")
end
do
	local JY = require(scripts["Client/JamYard"])
	JY.update(workspace, 10)
	frames(20)
	local p = JY.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(14, 22, 30), p + Vector3.new(0, 1, 0))
	dump("patio_3d")
end
do
	local DC = require(scripts["Client/DamasCourt"])
	DC.update(workspace, 10)
	frames(20)
	local p = DC.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(14, 20, 30), p + Vector3.new(0, 2, 0))
	dump("damas_3d")
end
do
	local CA = require(scripts["Client/CircuitArena"])
	CA.update(workspace, 10)
	frames(24)
	local p = CA.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(10, 16, 30), p + Vector3.new(0, 4, 0))
	dump("circuito_3d")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(4, 7, 15), p + Vector3.new(0, 4, 0))
	dump("circuito_3d_perto")
end
do
	local SG = require(scripts["Client/SnowmanGiant"])
	local keep = G.now
	G.now = function()
		return 1797768000 + 30
	end
	SG.update(workspace, 10, 6)
	frames(10)
	local p = SG.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(10, 16, 38), p + Vector3.new(0, 8, 0))
	dump("boneco_neve")
	SG.update(workspace, 10, 10)
	frames(12)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(10, 16, 38), p + Vector3.new(0, 9, 0))
	dump("boneco_neve_pronto")
-- Salão dos Heróis: 4 comandantes nos pedestais (um vago)
do
	local HH = require(scripts["Client/HeroHall"])
	local fake = { heroes = {
		{ id = "pershing", stars = 3, lvl = 20 },
		{ id = "haig", stars = 2, lvl = 12 },
		{ id = "montgomery", stars = 4, lvl = 30 },
	} }
	local D = require(scripts["Shared/Data"])
	for _, h in D.HEROES do
		if h.rarity >= 2 and #fake.heroes < 4 then
			table.insert(fake.heroes, { id = h.id, stars = 5, lvl = 40 })
		end
	end
	HH.update(workspace, fake)
	frames(10)
	local p = HH.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(6, 16, 44), p + Vector3.new(0, 5, -2))
	dump("salao_herois")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(3, 6, 14), p + Vector3.new(0, 5, -3))
	dump("salao_herois_perto")
end
-- Guerra de Bolas de Neve: campo com os dois lados e bolas voando
do
	local G = require(scripts["Shared/Game"])
	local SF = require(scripts["Client/SnowFort"])
	local keep = G.now
	G.now = function()
		return 1797768000 + 30
	end
	SF.update(workspace, 10, 4)
	frames(14)
	local p = SF.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(4, 14, 30), p + Vector3.new(0, 2, 0))
	dump("guerra_neve")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(-16, 4.5, 5), p + Vector3.new(4, 1.5, -1))
	dump("guerra_neve_perto")
	G.now = keep
end
-- Casa do Advento: 16 janelas acesas, a do dia 20 com laço dourado
do
	local G = require(scripts["Shared/Game"])
	local AH = require(scripts["Client/AdventHouse"])
	local keep = G.now
	G.now = function()
		return 1797768000 + 30
	end
	local d = { open = {} }
	for _, n in { 1, 2, 3, 4, 6, 7, 8, 10, 11, 12, 13, 15, 16, 17, 18, 19 } do
		d.open[tostring(n)] = true
	end
	AH.update(workspace, 10, d, 20)
	frames(10)
	local p = AH.POS
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(8, 12, 34), p + Vector3.new(0, 7, 0))
	dump("casa_advento")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(30, 34, 70), p + Vector3.new(0, 4, 0))
	dump("casa_advento_longe")
	G.now = keep
end
	G.now = keep
end
do
	local SF = require(scripts["Client/SleighFly"])
	local keep = G.now
	G.now = function()
		return 1797768000 + 30
	end
	SF.update(workspace, nil)
	frames(5)
	local c = SF.CENTER + Vector3.new(math.cos(math.pi * 4 / 3) * 120, 46, math.sin(math.pi * 4 / 3) * 90)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(c + Vector3.new(16, 5, 14), c + Vector3.new(0, 0, 0))
	dump("treno_natal")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(c + Vector3.new(40, 30, 90), c + Vector3.new(0, -10, 0))
	dump("treno_natal_longe")
	G.now = keep
	SF.update(nil, nil)
end
-- visão de cima da cidade inteira (para achar lugar livre)
workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(88, 420, 100), Vector3.new(88, 0, 99))
dump("cidade_topo")
-- decoração de Natal da base: luzinhas nas muralhas, guirlandas nas torres e bonecos de neve
do
	local XD = require(scripts["Client/XmasDecor"])
	local keep = G.now
	G.now = function()
		return 1797768000
	end
	XD.update(workspace)
	G.now = keep
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(40, 30, 60), Vector3.new(20, 4, 10))
	dump("natal_muralha")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(24, 7, 34), Vector3.new(12, 3, 24))
	dump("natal_boneco")
	-- trenó voando sobre a base (começa no ponto leste da volta)
	local tp = Vector3.new(60, 40, 120)
	local tr = XD.sleigh(workspace)
	tr:PivotTo(CFrame.lookAt(tp, tp + Vector3.new(1, 0, -0.4)))
	workspace.CurrentCamera.CFrame = CFrame.lookAt(tp + Vector3.new(-6, 7, 16), tp + Vector3.new(0, 1, -2))
	dump("natal_treno")
end
-- helicóptero das Operações Especiais pousado no heliponto
do
	local Heli = require(scripts["Client/Heli"])
	frames(3)
	local hp = Heli.PAD
	workspace.CurrentCamera.CFrame = CFrame.lookAt(hp + Vector3.new(-14, 9, -12), hp + Vector3.new(0, 2, 0))
	dump("heliponto")
end
-- Mascotes de Guerra: o mascote em campanha passeando pela praça e a fila com todos
do
	local Pets = require(scripts["Client/Pets"])
	s.masc.own.wojtek, s.masc.active = 3, "wojtek"
	push()
	frames(20)
	local pp = Pets.pos() or cc
	workspace.CurrentCamera.CFrame = CFrame.lookAt(pp + Vector3.new(-9, 6, -9), pp + Vector3.new(0, 1, 0))
	dump("mascote_praca")
	local lineup = Instance.new("Model")
	lineup.Parent = workspace
	local O = Vector3.new(-600, 0, -600)
	local gp = Instance.new("Part")
	gp.Anchored, gp.Size, gp.CFrame, gp.Color, gp.Material = true, Vector3.new(60, 0.4, 30), CFrame.new(O + Vector3.new(0, -0.2, 0)), Color3.fromHex("#7a9a4a"), Enum.Material.Grass
	gp.Parent = lineup
	local xs = { stubby = -9, chips = -6, smoky = -3.6, simon = -1.6, laika = 1, reckless = 5, wojtek = 10 }
	for _, m in G.Data.MASCOTS do
		local rig = Pets.build(lineup, m.id)
		if rig then
			local base = CFrame.new(O + Vector3.new(xs[m.id] or 0, 0, 0)) * CFrame.Angles(0, math.rad(200), 0)
			rig.model.PrimaryPart.CFrame = base
			Pets.pose(rig, base, 0.4, 0.6, 0.2, 0)
		end
	end
	workspace.CurrentCamera.CFrame = CFrame.lookAt(O + Vector3.new(0.5, 6, 17), O + Vector3.new(0.5, 1.2, 0))
	dump("mascotes")
	-- mascotes de perto (cães e gato; cavalo e urso; um rosto bem de perto)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(O + Vector3.new(-4.2, 2.6, 7.5), O + Vector3.new(-4.2, 0.7, 0))
	dump("mascotes_perto_a")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(O + Vector3.new(7.5, 3.6, 10), O + Vector3.new(7.5, 1.4, 0))
	dump("mascotes_perto_b")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(O + Vector3.new(-8.2, 1.5, 3.2), O + Vector3.new(-8.9, 0.9, 0))
	dump("mascote_rosto")
	-- cada mascote de perto (mascote_<id>)
	local SZ = { smoky = 0.7, simon = 0.75, reckless = 2.4, wojtek = 1.9 }
	for _, mk in G.Data.MASCOTS do
		local k = SZ[mk.id] or 1
		local x = xs[mk.id] or 0
		workspace.CurrentCamera.CFrame = CFrame.lookAt(O + Vector3.new(x + 1.1 * k, 0.9 * k + 0.5, 3.3 * k), O + Vector3.new(x, 0.75 * k, 0))
		dump("mascote_" .. mk.id)
	end
	lineup:Destroy()
	workspace.CurrentCamera.CFrame = camSave
end
-- aviões de patrulha sobre a base
do
	local plane = nil
	for _, d in workspace:GetDescendants() do
		if d.Name == "Aviao" then
			plane = d
			break
		end
	end
	if plane then
		local pp = plane:GetPivot().Position
		workspace.CurrentCamera.CFrame = CFrame.lookAt(pp + Vector3.new(-26, 10, 22), pp + Vector3.new(4, -4, 0))
		dump("avioes")
	end
end
-- trem a vapor passando ao sul da base
do
	local loco
	for _, d in workspace:GetDescendants() do
		if d.Name == "Locomotiva" then
			loco = d
			break
		end
	end
	if loco then
		-- avança o trem até a frente da base
		local p = loco:GetPivot().Position
		frames(0)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(-12, 9, 22), p + Vector3.new(-14, 1, 0))
		dump("trem")
	end
end
-- decorações nos 8 espaços
do
	s.decor = { own = {}, spots = {} }
	for i, d in Data.DECOR do
		s.decor.own[d.id] = true
		s.decor.spots[tostring(i)] = d.id
	end
	push()
	frames(3)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(40, 46, 30), Vector3.new(92, 0, 92))
	dump("decor_a")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(170, 40, 168), Vector3.new(100, 0, 100))
	dump("decor_b")
	local cs = { { 88, 55 }, { 82, 136 } }
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(cs[1][1] - 14, 10, cs[1][2] - 14), Vector3.new(cs[1][1], 3, cs[1][2]))
	dump("decor_c")
end
-- Marco da Nação: os cinco monumentos lado a lado, fora da muralha
do
	local Decor = require(scripts["Client/Decor"])
	local f = Instance.new("Folder")
	f.Parent = workspace
	local chao = Instance.new("Part")
	chao.Size = Vector3.new(90, 1, 50)
	chao.CFrame = CFrame.new(622, -0.5, 600)
	chao.Color = Color3.fromHex("#7fa84a")
	chao.Material = Enum.Material.Grass
	chao.Parent = f
	for i, n in { "br", "us", "su", "uk", "fr" } do
		Decor.build(f, "landmark", 600 + (i - 1) * 11, 600, n)
	end
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(622, 16, 640), Vector3.new(622, 8, 600))
	dump("marcos")
	f:Destroy()
end
-- cenários da cidade (visual novo): as 8 decorações compráveis lado a lado, uma rua com poste e banco, e a estação
do
	local Decor = require(scripts["Client/Decor"])
	local f = Instance.new("Folder")
	f.Parent = workspace
	local chao = Instance.new("Part")
	chao.Size = Vector3.new(130, 1, 60)
	chao.CFrame = CFrame.new(636, -0.5, 704)
	chao.Color = Color3.fromHex("#7fa84a")
	chao.Material = Enum.Material.Grass
	chao.Parent = f
	for i, id in { "flags", "garden", "fountain", "obelisk", "search", "tankmon", "planemon", "arch" } do
		Decor.build(f, id, 600 + (i - 1) * 10, 700, nil)
	end
	frames(2)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(635, 24, 754), Vector3.new(635, 3, 702))
	dump("decor_fila")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(617, 12, 722), Vector3.new(617, 3, 700))
	dump("decor_perto")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(657, 12, 722), Vector3.new(657, 3, 700))
	dump("decor_perto_b")
	f:Destroy()
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(30, 9, 76), Vector3.new(50, 2, 62))
	dump("rua")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(84, 17, 238), Vector3.new(112, 3, 204))
	dump("estacao")
end
-- bandeiras nas cores da nação (portão e torres)
s.nation = "br"
push()
frames(2)
workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(215, 26, 40), Vector3.new(180, 10, 64))
dump("bandeiras")
-- troca de nação: os panos mudam de desenho e de proporção
s.nation = "us"
push()
frames(2)
workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(205, 18, 48), Vector3.new(185, 12, 60))
dump("bandeiras_us")
-- estádio da Arena (fora da muralha, a leste)
workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(246, 70, 40), Vector3.new(246, 0, 128))
dump("estadio")
workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(268, 34, 92), Vector3.new(244, 6, 24))
dump("museu")
-- árvore de Natal na praça do QG (evento de fim de ano)
workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(222, 12, 64), Vector3.new(236, 5, 42))
dump("natal")
-- tribuna de honra do desfile, vista da avenida
workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(214, 16, 82), Vector3.new(198, 5, 52))
dump("tribuna")
workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(300, 34, 90), Vector3.new(246, 4, 128))
dump("estadio_perto")
-- cerco no portão: coluna inimiga trocando tiros com a muralha
do
	local City = require(scripts["Client/City"])
	City.siege(false, 3)
	frames(95)
	-- (alto o bastante para passar por cima do telhado da arena, que fica logo atrás)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(222, 40, 96), Vector3.new(196, 3, 62))
	dump("cerco")
	frames(120)
	-- incêndio na base depois da defesa perdida
	s.burnUntil = G.now() + 600
	push()
	frames(6)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(150, 60, 150), Vector3.new(95, 0, 70))
	dump("incendio")
	s.burnUntil = 0
	push()
end
-- batalha do cerco (módulo Siege), vista pela câmera do próprio cerco em vários momentos
do
	local City = require(scripts["Client/City"])
	local Siege = require(scripts["Client/Siege"])
	local camKeep = workspace.CurrentCamera.CFrame
	local fovKeep = workspace.CurrentCamera.FieldOfView
	local function at(tt: number)
		while Siege.time() >= 0 and Siege.time() < tt - 0.01 do
			frames(1)
		end
	end
	local function shot(name: string, win: boolean)
		workspace.CurrentCamera.FieldOfView = 40
		workspace.CurrentCamera.CFrame = Siege.camAt(Siege.time(), win)
		dump(name)
	end
	-- derrota: a onda chega, sobe as escadas, arromba o portão e invade
	City.siege(false, 3)
	at(2.5)
	shot("cerco_marcha", false)
	at(7.4)
	shot("cerco_carga", false)
	at(11.6)
	shot("cerco_escadas", false)
	at(13.9)
	shot("cerco_portao", false)
	at(17)
	shot("cerco_invasao", false)
	while Siege.time() >= 0 do
		frames(5)
	end
	-- vitória: barragem da muralha, escadas derrubadas e retirada
	City.siege(true, 2)
	at(15.2)
	shot("cerco_vitoria", true)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(262, 70, 120), Vector3.new(222, 0, 66))
	dump("cerco_vitoria_alto")
	while Siege.time() >= 0 do
		frames(5)
	end
	workspace.CurrentCamera.CFrame = camKeep
	workspace.CurrentCamera.FieldOfView = fovKeep
end
-- Porto dos Comboios: um navio carregado, um vazio e um zarpando
do
	local Scene = require(scripts["Client/CityScene"])
	s.b.hq.lvl = math.max(s.b.hq.lvl, 6)
	s.convoy.ships[3] = { route = "halifax", start = G.now() - 4000, done = G.now() - 10, esc = false }
	push()
	frames(1)
	s.convoy.ships[1] = { route = "halifax", start = G.now(), done = G.now() + 3600, esc = false }
	push()
	frames(40)
	local h = Scene.HARBOR
	workspace.CurrentCamera.CFrame = CFrame.lookAt(h + Vector3.new(-20, 34, 48), h + Vector3.new(30, 0, -4))
	dump("porto")
end
-- Ponte Aérea: caixas no chão e uma caindo de paraquedas
do
	local Scene = require(scripts["Client/CityScene"])
	s.airdrop.list = { { id = 1, spot = 2, at = 0 } }
	push()
	frames(1)
	table.insert(s.airdrop.list, { id = 2, spot = 1, at = 0 })
	push()
	frames(100)
	local p = Scene.DROPS[1]
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(26, 16, 40), p + Vector3.new(0, 12, 0))
	dump("ponte_aerea")
	frames(40)
	local p2 = Scene.DROPS[2]
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p2 + Vector3.new(10, 7, 14), p2 + Vector3.new(0, 1.5, 0))
	dump("caixa")
end
-- Centro Espacial ao norte da muralha: plataforma, torre, tanques e o foguete da próxima etapa
do
	local Scene = require(scripts["Client/CityScene"])
	local c = Scene.SPACE
	workspace.CurrentCamera.CFrame = CFrame.lookAt(c + Vector3.new(-30, 26, 52), c + Vector3.new(-4, 12, 0))
	dump("plataforma")
	-- todos os foguetes lado a lado (R-7, Jupiter-C, Vostok, Atlas, Voskhod, Saturn V, Soyuz)
	local City = require(scripts["Client/City"])
	local gal = Instance.new("Model")
	gal.Parent = workspace
	for i = 1, #Data.SPACE do
		local h = Instance.new("Model")
		City.rocketModel(h, i)
		h.WorldPivot = CFrame.new()
		h:PivotTo(CFrame.new(c.X - 60 + i * 10, 400, c.Z))
		h.Parent = gal
	end
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(c.X - 20, 418, c.Z + 62), Vector3.new(c.X - 20, 414, c.Z))
	dump("foguetes")
	gal:Destroy()
	-- decolagem
	City.launch(6)
	frames(40)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(c + Vector3.new(-60, 30, 120), c + Vector3.new(0, 30, 0))
	dump("decolagem")
end
-- tropas recém-treinadas saindo dos prédios pelas avenidas
do
	local City = require(scripts["Client/City"])
	City.troopsOut("inf", 2, 120)
	City.troopsOut("tnk", 3, 120)
	City.troopsOut("art", 1, 120)
	frames(32)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(146, 30, 40), Vector3.new(112, 0, 84))
	dump("saida")
end
-- blindado da Oficina desfilando pela avenida da base
do
	local City = require(scripts["Client/City"])
	s.b.hq.lvl = math.max(s.b.hq.lvl, 12)
	s.ws = { t = G.now(), parts = 0, lv = { t34 = 10 }, show = "t34", day = G.dayNum(), bought = 0 }
	push()
	frames(3)
	local m = City.showcase()
	if m then
		local p = m:GetPivot().Position
		workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(-14, 16, 4), p + Vector3.new(0, 1, 0))
		dump("oficina_desfile")
	end
end
-- Desfile Militar passando diante da tribuna, com público e esquadrilha
do
	local City = require(scripts["Client/City"])
	City.parade({ inf = 2, art = 2, tnk = 3 })
	frames(370)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(246, 20, 88), Vector3.new(198, 3, 60))
	dump("desfile")
end
-- a base trabalhando: ambulância e padioleiros, bobina de Tesla, pelotão correndo e tanque na pista
do
	local City = require(scripts["Client/City"])
	local t0 = G.now()
	for _, id in { "hospital", "lab", "tankfactory", "barracks" } do
		s.b[id] = s.b[id] or { lvl = 0, acc = 0 }
		s.b[id].lvl = math.max(s.b[id].lvl, 8)
	end
	local keep = { s.healQ, s.researchQ, s.training.inf, s.training.tnk }
	s.healQ = s.healQ or { start = t0, ["end"] = t0 + 600, label = "Tratando feridos", troops = { inf1 = 10 } }
	s.researchQ = s.researchQ or { start = t0, ["end"] = t0 + 600, label = "Pesquisa", id = "x" }
	s.training.inf = s.training.inf or { start = t0, ["end"] = t0 + 600, label = "Treino", n = 10, tier = 1 }
	s.training.tnk = s.training.tnk or { start = t0, ["end"] = t0 + 600, label = "Treino", n = 10, tier = 1 }
	s.b.embassy = s.b.embassy or { lvl = 0, acc = 0 }
	s.b.embassy.lvl = math.max(s.b.embassy.lvl, 4)
	s.reinfIn = { ["55"] = { uid = 55, name = "Oficial", troops = { inf2 = 2000 }, at = t0 } }
	push()
	City.update(s)
	frames(60)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(140, 34, 168), Vector3.new(100, 2, 112))
	dump("base_trabalhando")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(134, 16, 104), Vector3.new(116, 5, 82))
	dump("bobina_tesla")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(160, 22, 172), Vector3.new(132, 2, 138))
	dump("reforcos_acampamento")
	s.reinfIn = nil
	s.healQ, s.researchQ, s.training.inf, s.training.tnk = keep[1], keep[2], keep[3], keep[4]
	push()
	City.update(s)
end
-- alerta de ataque: sirenes nas torres e soldados na muralha
do
	local City = require(scripts["Client/City"])
	local t0 = G.now()
	table.insert(s.incoming, { id = 99001, pl = true, uid = 77, name = "Kowalski", tag = "FRN", troops = { inf2 = 4000 }, start = t0, arrive = t0 + 60, x = s.world.home.x + 9, y = s.world.home.y - 7 })
	push()
	City.update(s)
	frames(4)
	local gz = require(scripts["Client/CityScene"]).AVE_Z
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(212, 20, gz + 58), Vector3.new(178, 8, gz + 14))
	dump("alerta_base")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(236, 34, 214), Vector3.new(170, 6, 140))
	local L = game:GetService("Lighting")
	local h, st = require(scripts["Client/Sky"]).at(0.86)
	local keep = { L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness }
	L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness = h, st.amb, st.out, st.bright
	require(scripts["Client/Build3D"]).setNight(true)
	dump("alerta_noite")
	L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness = keep[1], keep[2], keep[3], keep[4]
	require(scripts["Client/Build3D"]).setNight(false)
	table.remove(s.incoming)
	push()
	City.update(s)
end
workspace.CurrentCamera.CFrame = camSave
-- a base de noite e no pôr do sol (ciclo de dia e noite)
local Sky = require(scripts["Client/Sky"])
for _, v in { { "noite", 0.86 }, { "entardecer", 0.72 } } do
	local h, st = Sky.at(v[2])
	local L = game:GetService("Lighting")
	L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness = h, st.amb, st.out, st.bright
	require(scripts["Client/Build3D"]).setNight(h >= 18.6 or h < 5.6)
	dump(v[1])
end
do
	local L = game:GetService("Lighting")
	local h, st = Sky.at(0.3)
	L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness = 14.6, st.amb, st.out, 2.6
	require(scripts["Client/Build3D"]).setNight(false)
end
-- neve acumulada (chão e telhados brancos)
do
	local Weather = require(scripts["Client/Weather"])
	Weather.force("snow", 1)
	dump("base_neve")
	Weather.force("clear", 0)
end
-- visita à base de outro jogador (base menor, outra nação, cavalo como mascote)
do
	local Panels = require(scripts["Client/UI/Panels"])
	local other = G.newState("Coronel Andrade", 99)
	for _, sl in G.Data.SLOTS do
		if (sl.unlock or 0) <= 6 then
			other.b[sl.id] = { lvl = 6, acc = 0, at = G.now() }
		end
	end
	other.nation = G.Data.NATIONS[3].id
	other.masc.own.reckless, other.masc.active = 4, "reckless"
	other.decor.spots["1"] = G.Data.DECOR[2].id
	other.decor.spots["3"] = G.Data.DECOR[4].id
	local card = G.card(other)
	Panels.hooks.visit({ name = card.name, uid = 99, lvl = card.hq, base = card.base, hero = card.hero })
	frames(12)
	local camKeep = workspace.CurrentCamera.CFrame
	workspace.CurrentCamera.CFrame = camSave
	dump("visita")
	workspace.CurrentCamera.CFrame = camKeep
	Hud.visit(nil)
end
local World = require(scripts["Client/World"])
WORLD_CULL = function()
	if World.state then
		World.update(World.state)
	end
	World.flushTerrain() -- no jogo o terreno monta aos poucos; na foto, tudo de uma vez
end
Hud.handlers.toggleView()
frames(10)
dump("world")
-- visão geral do continente e um Forte de perto (câmera fixa)
local mc = World.O + Vector3.new(Data.MAP * 5, 0, Data.MAP * 5)
workspace.CurrentCamera.CFrame = CFrame.lookAt(mc + Vector3.new(0, 430, 330), mc)
dump("overview")
-- uma nuvem fofa de perto (vista de cima, como ao afastar o zoom)
do
	local cp: BasePart? = nil
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Movel") and d.Size.X == d.Size.Y and d.Size.X > 10 then
			cp = d
			break
		end
	end
	if cp then
		local c = cp.Position
		workspace.CurrentCamera.CFrame = CFrame.lookAt(c + Vector3.new(0, 80, 120), c)
		dump("nuvens")
	end
end
-- o mapa inteiro de cima (tamanho do continente)
workspace.CurrentCamera.CFrame = CFrame.lookAt(mc + Vector3.new(0, 1750, 1050), mc + Vector3.new(0, 0, 60))
dump("mapa_inteiro")
-- uma serra de perto (picos de rocha com neve)
do
	local g = G.terrain(s.world.seed)
	local best, bx, by = 0, 0, 0
	for y = 4, Data.MAP - 5 do
		for x = 4, Data.MAP - 5 do
			local n = 0
			for dy = -2, 2 do
				for dx = -2, 2 do
					if g[y + dy][x + dx].t == 4 then
						n += 1
					end
				end
			end
			if n > best then
				best, bx, by = n, x, y
			end
		end
	end
	local sp = World.tilePos(bx, by)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(sp + Vector3.new(60, 95, 140), sp)
	dump("serra")
end
-- veleiro de pesca num lago
do
	local boat = World.findDecor("Veleiro")
	if boat then
		local bp = (boat :: Model):GetPivot().Position
		workspace.CurrentCamera.CFrame = CFrame.lookAt(bp + Vector3.new(22, 16, 30), bp)
		dump("veleiro")
	end
end
-- chão vivo das planícies (WorldGround): pasto com rebanho, saída de vilarejo com estradinha,
-- placa e carroça, e a margem de um lago com juncos
do
	-- só enfeites à vista (os que estão numa clareira de ponto de coleta ficam escondidos)
	local function visible(f: Instance): boolean
		for _, q in f:GetDescendants() do
			if q:IsA("BasePart") and q.Transparency > 0.5 then
				return false
			end
		end
		return not (f:IsA("BasePart") and f.Transparency > 0.5)
	end
	local function look(name: string, off: Vector3, view: string, up: number?)
		local d = World.findDecor(name, visible)
		if d then
			local p = if d:IsA("Model") then (d :: Model):GetPivot().Position else (d :: BasePart).Position
			p = Vector3.new(p.X, up or 0, p.Z)
			workspace.CurrentCamera.CFrame = CFrame.lookAt(p + off, p)
			dump(view)
		end
	end
	look("Rebanho", Vector3.new(10, 14, 22), "mapa_pasto")
	look("Rebanho", Vector3.new(0, 95, 85), "mapa_planicie")
	-- vilarejo mais perto da Capital e um trecho de planície (câmeras fixas: servem para comparar antes e depois)
	local vs = G.villages(s.world.seed)
	local half = Data.MAP / 2
	local best = vs[1]
	for _, v in vs do
		if (v.x - half) ^ 2 + (v.y - half) ^ 2 < (best.x - half) ^ 2 + (best.y - half) ^ 2 then
			best = v
		end
	end
	local vp = World.tilePos(best.x, best.y)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(vp + Vector3.new(0, 120, 105), vp)
	dump("mapa_estradinha_alto")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(vp + Vector3.new(30, 34, 52), vp + Vector3.new(0, 0, 10))
	dump("mapa_estradinha")
	-- a planície mais aberta perto do centro (janela de 13x13 quadrados com mais campo limpo)
	local g = G.terrain(s.world.seed)
	local bx, by, bn = half, half, -1
	for y = half - 40, half + 40, 4 do
		for x = half - 40, half + 40, 4 do
			local n = 0
			for dy = -6, 6 do
				for dx = -6, 6 do
					if g[y + dy][x + dx].t == 0 then
						n += 1
					end
				end
			end
			if n > bn and math.abs(x - half) + math.abs(y - half) > 14 then
				bx, by, bn = x, y, n
			end
		end
	end
	local pp = World.tilePos(bx, by)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(pp + Vector3.new(0, 95, 85), pp)
	dump("mapa_campo")
	look("Junco", Vector3.new(-14, 30, 22), "mapa_lago")
end
-- patrulha costeira e farol, na borda do continente
do
	local W0 = World.O
	local sz = Data.MAP * 10
	workspace.CurrentCamera.CFrame = CFrame.lookAt(W0 + Vector3.new(sz * 0.28, 45, -120), W0 + Vector3.new(sz * 0.12, 0, -40))
	dump("costa")
end
-- mapa de perto: beira de lago com espuma, borda de colina com pedras e uma cachoeira (câmeras fixas)
do
	local g = G.terrain(s.world.seed)
	local half = Data.MAP / 2
	local function tt(x, y)
		local row = g[y]
		local c = row and row[x]
		return c and c.t or 3
	end
	local function nearest(ok: (number, number) -> boolean): (number?, number?)
		for r = 6, 90 do
			for y = half - r, half + r do
				for x = half - r, half + r do
					if math.max(math.abs(x - half), math.abs(y - half)) == r and ok(x, y) then
						return x, y
					end
				end
			end
		end
		return nil, nil
	end
	-- água com terra só ao norte (margem reta, boa para ver a espuma)
	local wx, wy = nearest(function(x, y)
		return tt(x, y) == 3 and tt(x, y + 1) == 3 and tt(x, y - 1) == 0 and tt(x - 1, y - 1) == 0 and tt(x + 1, y - 1) == 0 and tt(x - 1, y) == 3 and tt(x + 1, y) == 3
	end)
	if wx and wy then
		local p = World.tilePos(wx, wy)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(10, 34, 40), p + Vector3.new(0, 0, -6))
		dump("mapa_praia")
	end
	local hx, hy = nearest(function(x, y)
		return tt(x, y) == 2 and tt(x, y + 1) == 0 and tt(x - 1, y + 1) == 0 and tt(x + 1, y + 1) == 0
	end)
	if hx and hy then
		local p = World.tilePos(hx, hy)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(p + Vector3.new(0, 40, 60), p)
		dump("mapa_colina")
	end
	local pier = World.findDecor("Trapiche")
	if pier then
		local p = (pier :: BasePart).Position
		local lv = (pier :: BasePart).CFrame.LookVector
		workspace.CurrentCamera.CFrame = CFrame.lookAt(p + lv * 16 + lv:Cross(Vector3.yAxis) * 14 + Vector3.new(0, 16, 0), p)
		dump("mapa_trapiche")
	end
	local fall = World.findDecor("Cachoeira")
	if fall then
		local p = (fall :: BasePart).Position
		local lv = (fall :: BasePart).CFrame.LookVector
		workspace.CurrentCamera.CFrame = CFrame.lookAt(p + lv * 34 + Vector3.new(8, 14, 0), p)
		dump("mapa_cachoeira")
	end
end
local fp = World.tilePos(Data.MAP / 2, Data.MAP / 2 - 45)
workspace.CurrentCamera.CFrame = CFrame.lookAt(fp + Vector3.new(30, 80, 95), fp + Vector3.new(0, 0, 20))
dump("fort")
-- a Capital com Marechal do Reino: estandartes, tapete com guarda de honra, coroa e holofotes
do
	local cap
	for _, o in s.world.objs do
		if o.k == "fort" and o.capital then
			cap = o
		end
	end
	s._titles = { marshal = { uid = 1001, name = "Kowalski", tag = "FRN" }, list = {} }
	s.rank = { list = { { uid = 1001, name = "Kowalski", tag = "FRN", power = 3.1e6 }, { uid = 1002, name = "Marechal_BR", tag = "BRA", power = 2.6e6 }, { uid = 1003, name = "Ivanova", tag = "", power = 2.2e6 } }, me = 9 }
	s._nwar = { week = G.weekNum(), t = { br = 182400, us = 154900, su = 171300 }, prev = { week = G.weekNum() - 1, t = {} } }
	push()
	frames(6)
	local cp = World.tilePos(cap.x, cap.y)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(cp + Vector3.new(34, 34, 78), cp + Vector3.new(0, 14, 4))
	dump("capital_marechal")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(cp + Vector3.new(0, 30, 72), cp + Vector3.new(0, 6, 22))
	dump("capital_podio")
	-- Monumento da Vitória: em obra na etapa 2 e completo com a chama eterna
	s._monu = { week = G.weekNum(), n = 1870 }
	push()
	frames(4)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(cp + Vector3.new(40, 22, 62), cp + Vector3.new(18, 8, 24))
	dump("monumento_obra")
	s._monu = { week = G.weekNum(), n = 6420 }
	push()
	frames(4)
	local t0 = os.clock()
	while os.clock() - t0 < 0.4 do
	end
	frames(2)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(cp + Vector3.new(36, 20, 58), cp + Vector3.new(18, 9, 24))
	dump("monumento_completo")
	s._monu = nil
	push()
	frames(2)
	local L = game:GetService("Lighting")
	local h, st = Sky.at(0.86)
	local keep = { L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness }
	L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness = h, st.amb, st.out, st.bright
	require(scripts["Client/Build3D"]).setNight(true)
	frames(4)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(cp + Vector3.new(60, 40, 120), cp + Vector3.new(0, 26, 0))
	dump("capital_noite")
	L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness = keep[1], keep[2], keep[3], keep[4]
	require(scripts["Client/Build3D"]).setNight(false)
	s._titles = nil
	push()
	frames(2)
end
-- bases no mapa em cada estágio do QG (paliçada, muralha, fortaleza, cidadela)
do
	local h = s.world.home
	local added = {}
	-- uma fileira de terra firme e vazia perto da base
	local x0, y0 = h.x, h.y + 8
	for yy = h.y - 20, h.y + 20 do
		for xx = h.x - 20, h.x + 4 do
			local okRow = true
			for dx = -2, 18 do
				for dy = -2, 2 do
					if not G.walkable(s.world.seed, xx + dx, yy + dy) then
						okRow = false
					end
				end
			end
			if okRow and math.abs(yy - h.y) > 4 then
				x0, y0 = xx, yy
				break
			end
		end
		if x0 ~= h.x then
			break
		end
	end
	for _, o in s.world.objs do
		if o.y >= y0 - 2 and o.y <= y0 + 2 and o.x >= x0 - 2 and o.x <= x0 + 18 then
			o.y += 9
		end
	end
	for i, lvl in { 3, 7, 13, 21 } do
		local o = { id = 990000 + i, k = "pl", x = x0 + (i - 1) * 5, y = y0, lvl = lvl, tag = i == 2 and "ACO" or "BRA", name = "Base QG " .. lvl, uid = 5000 + i, shield = 0 }
		table.insert(s.world.objs, o)
		table.insert(added, o)
	end
	push()
	frames(4)
	local a, b = World.tilePos(x0, y0), World.tilePos(x0 + 15, y0)
	local mid = (a + b) / 2
	workspace.CurrentCamera.CFrame = CFrame.lookAt(mid + Vector3.new(0, 70, 105), mid + Vector3.new(0, 4, 0))
	dump("bases_niveis")
	for _, o in added do
		table.remove(s.world.objs, table.find(s.world.objs, o))
	end
	push()
	frames(2)
end
-- [Mapa] vitrine do mapa-múndi de perto: bases com escudo e nação rival, recursos e inimigos
do
	local h = s.world.home
	local used = {}
	local fallback = 5
	local function freeRow(w: number): (number, number)
		for r = 5, 34 do
			for _, yy in { h.y + r, h.y - r } do
				if not used[yy] then
					for xx = h.x - 26, h.x + 8 do
						local okRow = true
						for dx = -1, w + 1 do
							for dy = -1, 7 do -- a câmera fica do lado +Z: sem morro no caminho
								if okRow and not G.walkable(s.world.seed, xx + dx, yy + dy) then
									okRow = false
								end
							end
						end
						if okRow then
							for k = yy - 4, yy + 4 do
								used[k] = true
							end
							return xx, yy
						end
					end
				end
			end
		end
		fallback += 7
		return h.x - 10, h.y + fallback
	end
	local added, moved = {}, {}
	local function place(x0: number, y0: number, w: number, list: { any })
		for _, o in s.world.objs do
			if o.y >= y0 - 2 and o.y <= y0 + 2 and o.x >= x0 - 2 and o.x <= x0 + w + 2 and not table.find(added, o) then
				table.insert(moved, { o, o.y })
				o.y += 40
			end
		end
		for _, o in list do
			table.insert(s.world.objs, o)
			table.insert(added, o)
		end
	end
	local now = G.now()
	local ax, ay = freeRow(18)
	print("vitrine escudos", ax - h.x, ay - h.y)
	place(ax, ay, 18, {
		{ id = 991001, k = "pl", x = ax, y = ay, lvl = 6, tag = "BRA", name = "Escudo QG 6", uid = 6001, shield = now + 3600 },
		{ id = 991002, k = "pl", x = ax + 5, y = ay, lvl = 13, tag = "ACO", name = "Escudo QG 13", uid = 6002, shield = now + 3600 },
		{ id = 991003, k = "pl", x = ax + 10, y = ay, lvl = 22, tag = "BRA", name = "Escudo QG 22", uid = 6003, shield = now + 3600 },
		{ id = 991004, k = "ai", x = ax + 15, y = ay, lvl = 7, name = "Império de Corvália", color = "#d35400" },
	})
	local rx, ry = freeRow(14)
	place(rx, ry, 14, {
		{ id = 991011, k = "node", res = "food", lvl = 3, x = rx, y = ry, amt = 9000, busy = 0 },
		{ id = 991012, k = "node", res = "steel", lvl = 3, x = rx + 3, y = ry, amt = 9000, busy = 0 },
		{ id = 991013, k = "node", res = "oil", lvl = 3, x = rx + 6, y = ry, amt = 9000, busy = 0 },
		{ id = 991014, k = "node", res = "gold", lvl = 3, x = rx + 9, y = ry, amt = 9000, busy = 0 },
		{ id = 991015, k = "node", res = "gems", lvl = 3, x = rx + 12, y = ry, amt = 150, busy = 0 },
	})
	local mx, my = freeRow(11)
	place(mx, my, 11, {
		{ id = 991021, k = "mon", lvl = 2, x = mx, y = my },
		{ id = 991022, k = "mon", lvl = 5, x = mx + 3, y = my },
		{ id = 991023, k = "mon", lvl = 8, x = mx + 6, y = my },
		{ id = 991024, k = "mon", lvl = 11, x = mx + 9, y = my },
	})
	push()
	frames(4)
	local function row(x0: number, y0: number, w: number): Vector3
		return (World.tilePos(x0, y0) + World.tilePos(x0 + w, y0)) / 2
	end
	local c1 = row(ax, ay, 15)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(c1 + Vector3.new(0, 58, 88), c1 + Vector3.new(0, 4, 0))
	dump("mapa_escudos")
	local b1 = World.tilePos(ax + 5, ay)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(b1 + Vector3.new(14, 30, 44), b1 + Vector3.new(0, 4, 0))
	dump("mapa_base_perto")
	local c2 = row(rx, ry, 12)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(c2 + Vector3.new(0, 40, 62), c2 + Vector3.new(0, 2, 0))
	dump("mapa_recursos")
	local c3 = row(mx, my, 9)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(c3 + Vector3.new(0, 36, 56), c3 + Vector3.new(0, 2, 0))
	dump("mapa_inimigos")
	-- pontos de coleta e acampamentos inimigos de perto (dois ou três por foto)
	local function near(x0: number, y0: number, w: number, back: number, up: number)
		local c = row(x0, y0, w)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(c + Vector3.new(0, up, back), c + Vector3.new(0, 2, 0))
	end
	near(rx, ry, 3, 34, 22)
	dump("pontos_a")
	near(rx + 6, ry, 6, 46, 28)
	dump("pontos_b")
	near(mx, my, 3, 36, 22)
	dump("inimigos_a")
	near(mx + 6, my, 3, 40, 25)
	dump("inimigos_b")
	local hp0 = World.tilePos(h.x, h.y)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(hp0 + Vector3.new(16, 34, 50), hp0 + Vector3.new(0, 4, 0))
	dump("mapa_casa")
	for _, o in added do
		table.remove(s.world.objs, table.find(s.world.objs, o))
	end
	for _, e in moved do
		e[1].y = e[2]
	end
	push()
	frames(2)
end
-- Território da Aliança: bandeiras fincadas, anéis do território e estandartes ao vento
do
	local keepTag = s.alliance
	s.alliance = "ACO"
	local h, now = s.world.home, G.now()
	local function spot(x0, y0)
		for r = 0, 8 do
			for dx = -r, r do
				for dy = -r, r do
					if G.walkable(s.world.seed, x0 + dx, y0 + dy) then
						return x0 + dx, y0 + dy
					end
				end
			end
		end
		return x0, y0
	end
	local ax, ay = spot(h.x + 3, h.y + 2)
	local bx, by = spot(h.x + 17, h.y - 4)
	G.setFlags(s, {
		{ id = "ACO:1", tag = "ACO", x = ax, y = ay, at = now, exp = now + 5 * 86400, by = "Oficial" },
		{ id = "BRA:1", tag = "BRA", x = bx, y = by, at = now, exp = now + 6 * 86400, by = "Marechal_BR" },
	})
	push()
	frames(6)
	local a3, b3 = World.tilePos(ax, ay), World.tilePos(bx, by)
	local mid = (a3 + b3) / 2
	workspace.CurrentCamera.CFrame = CFrame.lookAt(mid + Vector3.new(0, 170, 190), mid)
	dump("territorio")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(a3 + Vector3.new(26, 20, 40), a3 + Vector3.new(0, 10, 0))
	dump("territorio_bandeira")
	G.setFlags(s, {})
	s.alliance = keepTag
	push()
	frames(2)
end
-- Caça ao Tesouro: o X com o facho de luz, o jipe a caminho, a equipe cavando e o baú aberto
do
	s.b.hq.lvl = math.max(s.b.hq.lvl, G.Data.DIG_HQ)
	local d = G.digState(s)
	d.maps, d.site = 2, nil
	G.act(s, "digOpen")
	d.site.tier = 3
	push()
	frames(4)
	local sp = World.tilePos(d.site.x, d.site.y)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(sp + Vector3.new(18, 16, 30), sp + Vector3.new(0, 5, 0))
	dump("tesouro_x")
	d.site.start, d.site.arrive, d.site.done = G.now() - 60, G.now() - 1, G.now() + 40
	push()
	frames(20)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(sp + Vector3.new(14, 12, 22), sp + Vector3.new(0, 2, 0))
	dump("tesouro_cavando")
	local tx, ty = d.site.x, d.site.y
	d.site = nil
	push()
	frames(2)
	World.digReveal(tx, ty, 3)
	frames(2)
	-- as animações usam o relógio real: espera a tampa abrir e as moedas voarem
	local t0 = os.clock()
	while os.clock() - t0 < 1.1 do
	end
	frames(2)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(sp + Vector3.new(10, 10, 18), sp + Vector3.new(0, 3, 0))
	dump("tesouro_bau")
end
-- Trem Blindado (chefão do dia) de perto
do
	s.b.hq.lvl = math.max(s.b.hq.lvl, G.Data.BOSS_HQ)
	G.bossEnsure(s)
	push()
	frames(3)
	for _, o in s.world.objs do
		if o.k == "boss" then
			local bp = World.tilePos(o.x, o.y)
			workspace.CurrentCamera.CFrame = CFrame.lookAt(bp + Vector3.new(-30, 44, 70), bp + Vector3.new(3, 3, 0))
			dump("trem_blindado")
		end
	end
end
-- colunas em marcha (composição das tropas) e uma ofensiva inimiga
local hx, hy = s.world.home.x, s.world.home.y
local t0 = G.now()
table.insert(s.marches, { id = 9001, troops = { inf1 = 2000, art1 = 300, tnk1 = 200 }, type = "attack", tx = hx + 6, ty = hy + 1, phase = "out", start = t0 - 5, arrive = t0 + 5, travel = 10, load = {}, wounded = {} })
table.insert(s.marches, { id = 9002, troops = { tnk2 = 900, art2 = 600, inf2 = 100 }, type = "attack", tx = hx + 2, ty = hy + 6, phase = "out", start = t0 - 5, arrive = t0 + 5, travel = 10, load = {}, wounded = {} })
table.insert(s.incoming, { id = 9003, troops = { inf1 = 500, art1 = 400, tnk1 = 300 }, start = t0 - 15, arrive = t0 + 15, x = hx - 6, y = hy - 3 })
push()
frames(3)
local hp = World.tilePos(hx, hy)
workspace.CurrentCamera.CFrame = CFrame.lookAt(hp + Vector3.new(10, 55, 60), hp + Vector3.new(4, 0, 6))
dump("march")
-- exército acampado no campo (movimento livre) e outro escolhido para receber ordem
do
	local cx, cy = hx - 7, hy + 6
	for r = 0, 8 do
		for dy = -r, r do
			for dx = -r, r do
				local tt = G.terrain(s.world.seed)[hy + 6 + dy] and G.terrain(s.world.seed)[hy + 6 + dy][hx - 7 + dx]
				if cx == hx - 7 and tt and tt.t == 0 and not (dx == 0 and dy == 0) then
					cx, cy = hx - 7 + dx, hy + 6 + dy
				end
			end
		end
	end
	table.insert(s.marches, { id = 9010, hero = s.heroes[1].id, troops = { inf1 = 800, tnk1 = 150 }, type = "move", target = 0, tx = cx, ty = cy, phase = "camp", start = t0 - 40, arrive = t0 - 20, travel = 10, load = {}, wounded = {} })
	World.selected = 9010
	push()
	frames(3)
	local cp = World.tilePos(cx, cy)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(cp + Vector3.new(-10, 13, 19), cp + Vector3.new(0, 1, 2))
	dump("acampamento")
	World.selected = nil
end
-- jazida de Diamantes de perto
do
	local gx, gy = hx + 9, hy - 7
	table.insert(s.world.objs, { id = 9100, k = "node", res = "gems", lvl = 3, x = gx, y = gy, amt = 150, busy = 0 })
	s.worldVer = (s.worldVer or 0) + 1
	push()
	frames(3)
	local gp = World.tilePos(gx, gy)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(gp + Vector3.new(-16, 22, 30), gp + Vector3.new(0, 2, 0))
	dump("jazida")
end
-- Apoio Aéreo: acampamento bombardeado, com a esquadrilha passando por cima
do
	s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
	local best, bd
	for _, o in s.world.objs do
		if o.k == "mon" then
			local d = (o.x - hx) ^ 2 + (o.y - hy) ^ 2
			if not best or d < bd then
				best, bd = o, d
			end
		end
	end
	G.act(s, "airStrike", { target = best.id })
	push()
	frames(3)
	-- no Roblox falso a animação (tween) pula direto para o fim do primeiro trecho: aviões sobre o alvo
	World.airStrike(best.x, best.y, World.tilePos(hx, hy))
	local bp = World.tilePos(best.x, best.y)
	-- o Roblox falso não dispara o Changed do CFrameValue: põe os aviões sobre o alvo à mão
	local i = 0
	for _, m in World.root.Marchas:GetChildren() do
		if m.Name == "Aviao" then
			local cf = m:GetPivot()
			local off = Vector3.new(({ 0, -7, 7 })[i % 3 + 1], 0, ({ 0, 6, 6 })[i % 3 + 1])
			m:PivotTo(cf.Rotation + bp + Vector3.new(0, 30, 0) + off)
			i += 1
		end
	end
	workspace.CurrentCamera.CFrame = CFrame.lookAt(bp + Vector3.new(-22, 50, 58), bp + Vector3.new(2, 10, 0))
	dump("bombardeio")
end
-- o mascote trotando ao lado da coluna
do
	local mx, my = G.marchPos(s, s.marches[#s.marches - 1], G.now())
	local mp = World.tilePos(mx, my)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(mp + Vector3.new(6, 9, 16), mp + Vector3.new(-2, 1, 0))
	dump("marcha_mascote")
end
-- formações: Cunha, Ouriço e Pinça lado a lado
do
	local t1 = G.now()
	local n0 = #s.marches
	for i, f in { "cunha", "ourico", "pinca" } do
		table.insert(s.marches, { id = 9200 + i, troops = { inf2 = 30000, art2 = 20000, tnk2 = 25000 }, type = "attack", form = f, tx = hx + 22, ty = hy - 10 + i * 5, phase = "out", start = t1 - 5, arrive = t1 + 5, travel = 10, load = {}, wounded = {} })
	end
	push()
	frames(3)
	local fx, fy = G.marchPos(s, s.marches[n0 + 2], G.now())
	local fp = World.tilePos(fx, fy)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(fp + Vector3.new(-30, 62, 36), fp + Vector3.new(0, 0, 0))
	dump("formacoes")
	for _ = 1, 3 do
		table.remove(s.marches)
	end
	push()
	frames(2)
end
-- vilarejos: um libertado (bandeira) e o avião de reconhecimento a caminho de outro
do
	s.b.hq.lvl = math.max(s.b.hq.lvl, G.Data.VIL_HQ)
	local list = G.villageList(s)
	local va, vb = list[1], list[2]
	s.vil.freed[tostring(va.id)] = true
	local tn = G.now()
	s.vil.trip = { id = vb.id, x = vb.x, y = vb.y, start = tn - 20, arrive = tn + 20, back = tn + 60 }
	push()
	frames(3)
	local vp = World.tilePos(va.x, va.y)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(vp + Vector3.new(-26, 30, 44), vp + Vector3.new(2, 2, -2))
	dump("vilarejo")
	local wp = World.tilePos(vb.x, vb.y)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(wp + Vector3.new(-22, 26, 40), wp + Vector3.new(0, 2, -2))
	dump("vilarejo_ocupado")
	local mid = hp:Lerp(wp, 0.5) + Vector3.new(0, 22, 0)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(mid + Vector3.new(-16, -8, 22), mid + Vector3.new(0, 2, 0))
	dump("reconhecimento")
end
-- Campo de Tiro de Artilharia: a pista, o projétil no ar e a queda perto do alvo
do
	local Range = require(scripts["Client/Range"])
	local dist, wind = 140, 0.6
	local ang, pw = 45, 36
	local x, T = G.rangeImpact(ang, pw, wind)
	Range.setTarget(dist, wind)
	local RO = Range.O
	workspace.CurrentCamera.CFrame = CFrame.lookAt(RO + Vector3.new(-16, 9, 14), RO + Vector3.new(50, 2, -2))
	dump("campo_tiro")
	local _, camFn = Range.fire({ angle = ang, power = pw, wind = wind, x = x, dist = dist, T = T, pts = 2, label = "Muito perto", msg = "Curto 4,6 m" })
	frames(11 + math.floor(T / math.max(1, T / 4) * 5))
	workspace.CurrentCamera.CFrame = camFn(1.1 + T / math.max(1, T / 4) * 0.5)
	dump("tiro_voo")
	frames(60)
	workspace.CurrentCamera.CFrame = camFn(99)
	dump("tiro_queda")
end
-- Defesa Antiaérea: o canhão, os bombardeiros, as explosões no céu e um avião caindo
do
	local Flak = require(scripts["Client/Flak"])
	local seed = 424242
	local planes = G.flakPlanes(seed)
	Flak.play({ seed = seed, w = 1, el = 9 }, function() end)
	frames(2)
	workspace.CurrentCamera.CFrame = Flak.CAM
	workspace.CurrentCamera.FieldOfView = Flak.FOV
	dump("antiaerea")
	-- acerta o primeiro avião que estiver no céu e erra outro (fumaça preta)
	local t = Flak.state.el
	local tb = t + Data.FLAK_FLIGHT
	local hit, other
	for i, p in planes do
		if G.flakX(p, tb) then
			if not hit then
				hit = i
			elseif not other then
				other = i
			end
		end
	end
	if hit and Flak.fireAt then
		local p = planes[hit]
		Flak.fireAt(Vector3.new(Flak.O.X + G.flakX(p, tb), p.y, Flak.Z0))
	end
	frames(4)
	if other and Flak.fireAt then
		local p = planes[other]
		local x = G.flakX(p, Flak.state.el + Data.FLAK_FLIGHT) or 0
		Flak.fireAt(Vector3.new(Flak.O.X + x - p.dir * 14, p.y + 3, Flak.Z0))
	end
	frames(6)
	workspace.CurrentCamera.CFrame = Flak.CAM
	workspace.CurrentCamera.FieldOfView = Flak.FOV
	dump("antiaerea_tiros")
	workspace.CurrentCamera.FieldOfView = 40
	if Flak.stop then
		Flak.stop()
	end
end
-- Caça aos Submarinos: mar com o quadriculado, tiros na água, acertos, um navio afundado e um que escapou
do
	local Sea = require(scripts["Client/Sea"])
	local hidden = G.seaLay(G.U.rng(7))
	local grid = table.create(#hidden, ".")
	for i = 1, #hidden do
		local c = string.sub(hidden, i, i)
		if c == "1" then
			grid[i] = "#"
		elseif c == "2" then
			grid[i] = "s"
		elseif c == "3" and i % 2 == 0 then
			grid[i] = "x"
		elseif c == "0" and i % 5 == 0 then
			grid[i] = "o"
		end
	end
	Sea.render(table.concat(grid))
	local target
	for i = 1, #hidden do
		if grid[i] == "." and not target then
			target = i
		end
	end
	Sea.fire(target, { hit = false })
	frames(2)
	workspace.CurrentCamera.CFrame = Sea.CAM
	workspace.CurrentCamera.FieldOfView = Sea.FOV
	dump("caca_submarinos")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Sea.O + Vector3.new(-26, 14, 18), Sea.O + Vector3.new(4, 3, -6))
	workspace.CurrentCamera.FieldOfView = 50
	dump("caca_destroier")
	workspace.CurrentCamera.FieldOfView = 40
end
-- Eventos especiais: caixas da Chuva de Suprimentos (caindo, no chão e com o jipe), o Dirigível Colosso e o
-- Festival da Vitória sobre a base
do
	local E = G.EvData
	local World = require(scripts["Client/World"])
	local City = require(scripts["Client/City"])
	local Fireworks = require(scripts["Client/Fireworks"])
	local keepNow = G.now
	local realNow = G.now()
	s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
	local h = s.world.home
	-- acha casas livres em volta da base para as caixas
	local spots = {}
	for _, off in { { 4, 3 }, { -4, 4 }, { 5, -3 }, { -3, -4 }, { 1, 6 }, { 6, 1 }, { -6, 0 }, { 0, -6 }, { 7, 4 }, { -5, 7 }, { 4, -7 }, { -7, -3 } } do
		local x, y = h.x + off[1], h.y + off[2]
		local nearVil = false
		for _, v in G.villages(s.world.seed) do
			if math.abs(v.x - x) <= 2 and math.abs(v.y - y) <= 2 then
				nearVil = true
			end
		end
		if G.walkable(s.world.seed, x, y) and G.terrain(s.world.seed)[y][x].t ~= 1 and not nearVil then
			table.insert(spots, { x, y })
		end
	end
	local _, _, rs = E.rainWin(realNow + E.RAIN_EVERY)
	local tnow = rs + 120
	G.now = function()
		return tnow
	end
	local d = G.rainState(s)
	d.w = E.rainWin(tnow)
	d.list = {}
	local kinds = { { 3, -60 }, { 1, -3 }, { 2, -60, true }, { 1, -1.5 }, { 2, -4.5 }, { 1, -60 } }
	for i, k in kinds do
		local sp = spots[i]
		if sp then
			table.insert(d.list, { id = 900 + i, x = sp[1], y = sp[2], tier = k[1], at = tnow + k[2], go = k[3] and { start = tnow - 6, arrive = tnow + 8 } or nil })
		end
	end
	push()
	frames(3)
	local hp = World.tilePos(h.x, h.y)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(hp + Vector3.new(-14, 62, 96), hp + Vector3.new(0, 10, 0))
	dump("chuva_suprimentos")
	if spots[1] then
		local cp = World.tilePos(spots[1][1], spots[1][2])
		workspace.CurrentCamera.CFrame = CFrame.lookAt(cp + Vector3.new(12, 14, 16), cp + Vector3.new(0, 2.5, 0))
		dump("chuva_caixa_ouro")
	end
	if spots[2] then
		local cp = World.tilePos(spots[2][1], spots[2][2])
		workspace.CurrentCamera.CFrame = CFrame.lookAt(cp + Vector3.new(20, 20, 30), cp + Vector3.new(0, 18, 0))
		dump("chuva_paraquedas")
	end
	d.list = {}
	-- Dirigível Colosso no céu, rodeando entre a base e a Capital
	local _, _, zs = E.zepWin(realNow + E.ZEP_EVERY)
	tnow = zs + 30
	local z = G.zepState(s)
	z.dmg, z.shots = 6200, 3
	G.setZep(s, { w = z.w, total = 30000, hp = 66000, down = false, top = {}, me = 1, pl = 6 })
	push()
	frames(3)
	local zm = World.events and World.events.zepModel()
	if zm then
		local zp = zm:GetPivot()
		workspace.CurrentCamera.CFrame = CFrame.lookAt(zp.Position + zp.RightVector * 60 + Vector3.new(0, 12, 0) + zp.LookVector * 22, zp.Position)
		dump("dirigivel")
		workspace.CurrentCamera.CFrame = CFrame.lookAt(zp.Position + zp.RightVector * 120 + Vector3.new(0, 30, 0) - zp.LookVector * 40, zp.Position - Vector3.new(0, 40, 0))
		dump("dirigivel_mapa")
	end
	-- Festival da Vitória: sábado ao meio-dia, balões sobre o QG e fogos estourando
	local _, _, fs = E.festWin(realNow + 7 * 86400)
	tnow = fs + 86400 + 43200
	Hud.handlers.toggleView() -- volta para a cidade
	push()
	frames(6)
	local hqc = City.slotPos("hq") or Vector3.new(88, 0, 92)
	local fold = City.root:FindFirstChild("Festival")
	if fold then
		local c = hqc
		local cols = { "#ffd84a", "#d9343a", "#3d8ad9", "#c94cd9", "#5ad96a" }
		for i = 1, 5 do
			local a = i / 5 * math.pi * 2
			Fireworks.burst(fold, c + Vector3.new(math.cos(a) * 46, 52 + (i % 3) * 9, math.sin(a) * 46), cols[i], 15, 18)
		end
		-- o Tween falso já terminou: devolve as faíscas ao meio do estouro para a foto
		for _, x in fold:GetDescendants() do
			if x:IsA("BasePart") and x.Material.Name == "Neon" and x.Size.X < 1 then
				x.Transparency = 0
				x.Size = Vector3.new(1.6, 1.6, 1.6)
			end
		end
	end
	local yaw, pitch, dist = math.rad(45), math.rad(22), 140
	local focus = hqc + Vector3.new(0, 30, 0)
	local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
	workspace.CurrentCamera.CFrame = CFrame.lookAt(focus + dir * dist, focus)
	dump("festival")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(hqc + Vector3.new(34, 22, 46), hqc + Vector3.new(0, 8, 0))
	dump("festival_baloes")
	-- Pombo-Correio rodeando o QG com a carta (envelope dourado em cima)
	do
		local PigeonC = require(scripts["Client/Pigeon"])
		local _, _, ps = G.pigeonWin(tnow + G.Pigeon.EVERY)
		tnow = ps + 40
		push()
		frames(3)
		local pm = PigeonC.model()
		if pm then
			local pp = pm:GetPivot().Position
			workspace.CurrentCamera.CFrame = CFrame.lookAt(pp + Vector3.new(9, 3, 10), pp)
			dump("pombo")
			workspace.CurrentCamera.CFrame = CFrame.lookAt(hqc + Vector3.new(60, 50, 70), hqc + Vector3.new(0, 20, 0))
			dump("pombo_longe")
		end
	end
	G.now = keepNow
	Hud.handlers.toggleView() -- de volta ao mapa para as vistas seguintes
	push()
	frames(4)
end
-- estátuas de todos os comandantes (galeria longe do mapa)
local Figure = require(scripts["Client/Figure"])
local gal = Instance.new("Folder")
gal.Parent = workspace
local G0 = Vector3.new(5000, 0, 5000)
local per = math.ceil(#Data.HEROES / 3)
for i, h in Data.HEROES do
	local row = (i - 1) // per
	local col = (i - 1) % per
	local fig = Figure.build(gal, h.id)
	fig:PivotTo(CFrame.new(G0 + Vector3.new((col - (per - 1) / 2) * 4.2, 0, row * 9)))
end
workspace.CurrentCamera.CFrame = CFrame.lookAt(G0 + Vector3.new(0, 16, 50), G0 + Vector3.new(0, 2.5, 9))
dump("herois")
-- estatuetas de perto (fileira da frente: lendários e o exclusivo VIP)
workspace.CurrentCamera.FieldOfView = 30
workspace.CurrentCamera.CFrame = CFrame.lookAt(G0 + Vector3.new(6, 7.5, 40), G0 + Vector3.new(6, 3.4, 18))
dump("herois_perto")
workspace.CurrentCamera.CFrame = CFrame.lookAt(G0 + Vector3.new(-8, 7.5, 40), G0 + Vector3.new(-8, 3.4, 18))
dump("herois_perto_b")
workspace.CurrentCamera.FieldOfView = 40
-- comandantes: uniformes das 3 épocas com o gesto no meio (continência, dedo apontando, aceno) e as raridades
do
	local E0 = Vector3.new(5000, 0, 5300)
	Figure.forceGesture = 1
	for i, id in { "pershing", "joffre", "montgomery", "patton", "macarthur", "ridgway", "churchill" } do
		local f = Figure.build(gal, id)
		f:PivotTo(CFrame.new(E0 + Vector3.new((i - 4) * 4.4, 0, 0)))
	end
	Figure.forceGesture = nil
	workspace.CurrentCamera.FieldOfView = 30
	workspace.CurrentCamera.CFrame = CFrame.lookAt(E0 + Vector3.new(-6.6, 6.5, 22), E0 + Vector3.new(-6.6, 3.4, 0))
	dump("herois_epocas")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(E0 + Vector3.new(6.6, 6.5, 22), E0 + Vector3.new(6.6, 3.4, 0))
	dump("herois_epocas_b")
	local R0 = E0 + Vector3.new(0, 0, 40)
	for i, id in { "haig", "foch", "zhukov", "stalin" } do
		local f = Figure.build(gal, id)
		f:PivotTo(CFrame.new(R0 + Vector3.new((i - 2.5) * 4.4, 0, 0)) * CFrame.Angles(0, math.rad(-25), 0))
	end
	workspace.CurrentCamera.CFrame = CFrame.lookAt(R0 + Vector3.new(4, 7, 24), R0 + Vector3.new(0, 3.2, 0))
	dump("herois_raridade")
	workspace.CurrentCamera.FieldOfView = 40
end

-- blindados da Oficina (garagem longe do mapa)
local Vehicles = require(scripts["Client/Vehicles"])
local AR = require(scripts["Shared/Armory"])
local gar = Instance.new("Folder")
gar.Parent = workspace
local V0 = Vector3.new(6000, 0, 6000)
local ground = Instance.new("Part")
ground.Anchored = true
ground.Size = Vector3.new(60, 0.4, 30)
ground.CFrame = CFrame.new(V0 + Vector3.new(0, -0.2, 0))
ground.Color = Color3.fromHex("#8a8f7a")
ground.Material = Enum.Material.Concrete
ground.Parent = gar
for i, v in AR.VEHICLES do
	local mdl = Vehicles.build(gar, v.id, 1, i == 4 and AR.WS_MAX or 3)
	mdl:PivotTo(CFrame.new(V0 + Vector3.new((i - 2.5) * 9, 0, 0)) * CFrame.Angles(0, math.rad(-140), 0))
end
workspace.CurrentCamera.CFrame = CFrame.lookAt(V0 + Vector3.new(0, 11, 26), V0 + Vector3.new(0, 1.5, 0))
dump("blindados")
local only = Vehicles.build(gar, "t34", 1, 1)
only:PivotTo(CFrame.new(V0 + Vector3.new(0, 0, 14)) * CFrame.Angles(0, math.rad(-120), 0))
workspace.CurrentCamera.CFrame = CFrame.lookAt(V0 + Vector3.new(-6, 5, 22), V0 + Vector3.new(0, 1.5, 14))
dump("blindado_t34")
-- blindados de perto: nível 3 na frente e nível máximo (dourado) atrás, um de cada vez
do
	local B0 = V0 + Vector3.new(0, 0, -40)
	local g2 = ground:Clone()
	g2.CFrame = CFrame.new(B0 + Vector3.new(0, -0.2, 0))
	g2.Parent = gar
	for _, v in AR.VEHICLES do
		local a = Vehicles.build(gar, v.id, 1, 3)
		a:PivotTo(CFrame.new(B0 + Vector3.new(-4.5, 0, 2)) * CFrame.Angles(0, math.rad(-135), 0))
		local b = Vehicles.build(gar, v.id, 1, AR.WS_MAX)
		b:PivotTo(CFrame.new(B0 + Vector3.new(5.5, 0, -2)) * CFrame.Angles(0, math.rad(-135), 0))
		local L = Vehicles.len(v.id)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(B0 + Vector3.new(-2 - L * 0.6, 3 + L * 0.55, 8 + L * 1.25), B0 + Vector3.new(0.5, 1.2, 0))
		dump("blindado_perto_" .. v.id)
		a:Destroy()
		b:Destroy()
	end
end
workspace.CurrentCamera.CFrame = CFrame.lookAt(G0 + Vector3.new(-14.7 + 4, 5, 9 + 7), G0 + Vector3.new(-14.7, 4, 9))
dump("heroi")
-- galeria das tropas (3 tipos × 3 níveis)
local Units = require(scripts["Client/Units"])
local T0 = Vector3.new(-5000, 0, 5000)
for r, ty in { "inf", "art", "tnk" } do
	for t = 1, 3 do
		Units.build(gal, ty, t):PivotTo(CFrame.new(T0 + Vector3.new((t - 2) * 9, 0, (r - 2) * 7)))
	end
end
workspace.CurrentCamera.CFrame = CFrame.lookAt(T0 + Vector3.new(6, 16, 30), T0 + Vector3.new(0, 1, 0))
dump("tropas")
-- campo de batalha 3D do replay de combate (Battlefield), montado longe do resto: visão do replay e de perto
do
	local Battlefield = require(scripts["Client/Battlefield"])
	local O = Vector3.new(-12000, 0, -6000) -- longe do resto (o Flak usa -3000, 0, -3000)
	local f = Battlefield.build(workspace, { me = s.heroes[1].id, foe = "konev", origin = O,
		mixes = { { inf = 500, tnk = 100, art = 200, t = 2 }, { inf = 400, art = 300, tnk = 80, t = 3 } } })
	frames(3)
	local camKeep, fovKeep = workspace.CurrentCamera.CFrame, workspace.CurrentCamera.FieldOfView
	workspace.CurrentCamera.FieldOfView = 34
	workspace.CurrentCamera.CFrame = f.cam(8)
	dump("batalha_campo")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(O + Vector3.new(-4, 6.5, 17), O + Vector3.new(-12, 2, 0))
	dump("batalha_perto")
	-- tropas vermelhas de frente (silhuetas, capacetes, tanques) e a contagem de peças do campo (celular)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(O + Vector3.new(6.5, 6.5, 13), O + Vector3.new(16, 1.8, -0.5))
	dump("batalha_tropas")
	local nPecas = 0
	for _, d in f.model:GetDescendants() do
		if d:IsA("BasePart") then
			nPecas += 1
		end
	end
	print("campo de batalha: peças", nPecas)
	-- baixas e vitória (bandeira subindo, confete, pulos), depois os efeitos de tiro rodam sem erro
	f.setAlive(2, 0.4)
	f.finish(true)
	frames(3)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(O + Vector3.new(-3, 9, 27), O + Vector3.new(-11, 3, -1))
	dump("batalha_fim")
	f.volley(true, true)
	f.hit(1)
	f.hit(2)
	frames(2)
	workspace.CurrentCamera.CFrame, workspace.CurrentCamera.FieldOfView = camKeep, fovKeep
	f.model:Destroy()
end
-- galeria dos prédios da cidade no nível 20 (grade 5 × 3) e o QG nos níveis 1, 10 e 20, longe do mapa
do
	local CB = require(scripts["Client/CityBuild"])
	local pg = Instance.new("Folder")
	pg.Parent = workspace
	local P0 = Vector3.new(-7000, 0, 7000)
	local tipos = { "defense", "farm", "steelmill", "oilwell", "mint", "barracks", "artillery", "tankfactory", "hospital", "lab", "command", "depot", "embassy", "hq" }
	local tam = { hq = { 24, 24 }, defense = { 9.6, 19.2 }, lab = { 14.4, 16 } }
	for i, ty in tipos do
		local sz = tam[ty] or { 16, 16 }
		local c, r = (i - 1) % 5, (i - 1) // 5
		local m = Instance.new("Model")
		m.Parent = pg
		CB[ty](m, P0.X + (c - 2) * 26 + (ty == "hq" and 6 or 0), P0.Z + (r - 1) * 26 + (ty == "hq" and 3 or 0), sz[1], sz[2], 20)
	end
	local Q0 = P0 + Vector3.new(0, 0, 200)
	for j, lv in { 1, 10, 20 } do
		local m = Instance.new("Model")
		m.Parent = pg
		local p = Q0 + Vector3.new(1, 0, -1).Unit * ((j - 2) * 32)
		CB.hq(m, p.X, p.Z, 24, 24, lv)
	end
	local yaw, pitch = math.rad(45), math.rad(50)
	local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
	workspace.CurrentCamera.FieldOfView = 40
	workspace.CurrentCamera.CFrame = CFrame.lookAt(P0 + Vector3.new(0, 4, 0) + dir * 175, P0 + Vector3.new(0, 4, 0))
	dump("predios")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Q0 + Vector3.new(0, 6, 0) + dir * 120, Q0 + Vector3.new(0, 6, 0))
	dump("predios_qg")
end
-- QG nos 5 estágios lado a lado (qg_estagios) e a cidadela do estágio 5 bem de perto (qg_perto, qg_perto_frente)
do
	local CB = require(scripts["Client/CityBuild"])
	local pg = Instance.new("Folder")
	pg.Parent = workspace
	local Q0 = Vector3.new(-7000, 0, 7600)
	local dg = Vector3.new(1, 0, -1).Unit
	for j, lv in { 1, 5, 10, 15, 20 } do
		local m = Instance.new("Model")
		m.Parent = pg
		local p = Q0 + dg * ((j - 3) * 36)
		CB.hq(m, p.X, p.Z, 24, 24, lv)
	end
	frames(2)
	local yaw, pitch = math.rad(45), math.rad(50)
	local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
	local camKeep, fovKeep = workspace.CurrentCamera.CFrame, workspace.CurrentCamera.FieldOfView
	workspace.CurrentCamera.FieldOfView = 40
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Q0 + Vector3.new(0, 8, 0) + dir * 148, Q0 + Vector3.new(0, 8, 0))
	dump("qg_estagios")
	local p5 = Q0 + dg * 72 + Vector3.new(0, 14, 0)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p5 + dir * 58, p5)
	dump("qg_perto")
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p5 + Vector3.new(14, -2, 30), p5 + Vector3.new(0, -3, 0))
	dump("qg_perto_frente")
	-- de noite: janelas acesas, lanterna da cúpula e fachos dos holofotes
	local L = game:GetService("Lighting")
	local h, st = require(scripts["Client/Sky"]).at(0.86)
	local keep = { L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness }
	L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness = h, st.amb, st.out, st.bright
	require(scripts["Client/Build3D"]).setNight(true)
	frames(2)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(p5 + dir * 80, p5)
	dump("qg_noite")
	L.ClockTime, L.Ambient, L.OutdoorAmbient, L.Brightness = keep[1], keep[2], keep[3], keep[4]
	require(scripts["Client/Build3D"]).setNight(false)
	pg:Destroy()
	workspace.CurrentCamera.CFrame, workspace.CurrentCamera.FieldOfView = camKeep, fovKeep
end
-- galeria dos prédios da cidade por estágio (12 tipos, sem QG e fortificação): predios_t1 … predios_t5
do
	local CB = require(scripts["Client/CityBuild"])
	local tipos = { "farm", "steelmill", "oilwell", "mint", "barracks", "artillery", "tankfactory", "command", "hospital", "lab", "depot", "embassy" }
	local yaw, pitch = math.rad(45), math.rad(50)
	local dir = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
	for t, lv in { 1, 5, 10, 15, 20 } do
		local pg = Instance.new("Folder")
		pg.Parent = workspace
		local P0 = Vector3.new(-9000 - t * 400, 0, 9000)
		for i, ty in tipos do
			local c, r = (i - 1) % 4, (i - 1) // 4
			local m = Instance.new("Model")
			m.Parent = pg
			CB[ty](m, P0.X + (c - 1.5) * 21, P0.Z + (r - 1) * 21, ty == "lab" and 14.4 or 16, 16, lv)
		end
		workspace.CurrentCamera.FieldOfView = 40
		workspace.CurrentCamera.CFrame = CFrame.lookAt(P0 + Vector3.new(0, 3, 0) + dir * 132, P0 + Vector3.new(0, 3, 0))
		dump("predios_t" .. t)
		local Q = P0 + Vector3.new(-10.5, 3, 0)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(Q + dir * 62, Q)
		dump("predios_t" .. t .. "_perto")
	end
end
print("@@JSON@@{" .. table.concat(out, ",") .. "}")
