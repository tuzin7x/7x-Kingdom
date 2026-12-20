-- Exporta a interface (ScreenGuis) em JSON para o visualizador de telas (tests/view/ui.html)
-- Cada tela vira uma linha "@@UI@@nome@@{json}".
local RunService = game:GetService("RunService")
local VW, VH = tonumber(UI_W) or 844, tonumber(UI_H) or 390
workspace.CurrentCamera.ViewportSize = Vector2.new(VW, VH)

-- prévia da arte pintada (ARTE=pasta no ui.sh): cada PNG da pasta vira um "ID" arte:<nome>, desenhado pelo ui.html
if ARTE_NAMES then
	local ids = require(scripts["Shared/ImageIds"])
	for _, n in ARTE_NAMES do
		ids[n] = "arte:" .. n
	end
end
local ok, e = pcall(loaders["Client/Main"])
if not ok then
	report("Main: " .. tostring(e))
end
local Hud = require(scripts["Client/UI/Hud"])
local Panels = require(scripts["Client/UI/Panels"])

local function frames(n)
	for _ = 1, n do
		RunService.RenderStepped:Fire(1 / 60)
		RunService.Heartbeat:Fire(0.3)
		stepSleeping()
	end
end


local function esc(str: string): string
	return (str:gsub('[%c"\\]', function(c)
		if c == "\n" then
			return "\\n"
		elseif c == '"' then
			return '\\"'
		elseif c == "\\" then
			return "\\\\"
		elseif c == "\t" then
			return " "
		end
		return ""
	end))
end
local function num(x: number): string
	if x ~= x or x == math.huge or x == -math.huge then
		return "0"
	end
	if x == math.floor(x) then
		return tostring(math.floor(x))
	end
	return string.format("%.4f", x)
end
local val
local function seq(t)
	local out = {}
	for i = 1, #t do
		table.insert(out, val(t[i]))
	end
	return "[" .. table.concat(out, ",") .. "]"
end
function val(v): string?
	local ty = type(v)
	if ty == "number" then
		return num(v)
	elseif ty == "string" then
		return '"' .. esc(v) .. '"'
	elseif ty == "boolean" then
		return v and "true" or "false"
	elseif ty == "table" then
		local mt = getmetatable(v)
		if mt == Inst then
			return nil
		end
		if v.__enum then
			return '"' .. v.Name .. '"'
		end
		if v.X ~= nil and type(v.X) == "table" and v.X.Scale ~= nil then
			return "[" .. num(v.X.Scale) .. "," .. num(v.X.Offset) .. "," .. num(v.Y.Scale) .. "," .. num(v.Y.Offset) .. "]"
		end
		if v.Scale ~= nil and v.Offset ~= nil then
			return "[" .. num(v.Scale) .. "," .. num(v.Offset) .. "]"
		end
		if v.ToHex then
			return '"#' .. v:ToHex() .. '"'
		end
		if v.R ~= nil and v.G ~= nil and v.B ~= nil then
			return '"#' .. Color3.new(v.R, v.G, v.B):ToHex() .. '"'
		end
		if v.X ~= nil and type(v.X) == "number" and v.Z == nil then
			return "[" .. num(v.X) .. "," .. num(v.Y) .. "]"
		end
		if v.__type then
			return '{"t":"' .. v.__type .. '","a":' .. seq(v) .. "}"
		end
		if #v > 0 then
			return seq(v)
		end
		return nil
	end
	return nil
end

local SKIP = { Parent = true, Name = true }
local function node(o): string?
	local cl = rawget(o, "_c")
	if cl == "LocalScript" or cl == "ModuleScript" or cl == "Sound" or cl == "SoundGroup" or cl == "Folder" and false then
		return nil
	end
	local props = {}
	for k, v in rawget(o, "_p") do
		if not SKIP[k] then
			local sv = val(v)
			if sv then
				table.insert(props, '"' .. k .. '":' .. sv)
			end
		end
	end
	-- janela 3D: exporta as peças e a câmera para o three.js desenhar (ui.mjs)
	local vp = ""
	if cl == "ViewportFrame" then
		local parts = {}
		local function walk(x)
			for _, d in rawget(x, "_kids") do
				local dc = rawget(d, "_c")
				local pp = rawget(d, "_p")
				if (dc == "Part" or dc == "WedgePart") and pp.CFrame and pp.Size then
					local x0, y0, z0, r00, r01, r02, r10, r11, r12, r20, r21, r22 = pp.CFrame:GetComponents()
					local c = pp.Color or Color3.new(0.64, 0.64, 0.64)
					local shape = dc == "WedgePart" and "Wedge" or (pp.Shape and pp.Shape.Name or "Block")
					local cs = {}
					for _, v in { x0, y0, z0, r00, r01, r02, r10, r11, r12, r20, r21, r22 } do
						table.insert(cs, num(v))
					end
					table.insert(parts, string.format('{"s":[%s,%s,%s],"c":[%s],"col":"%s","m":"%s","sh":"%s","t":%s,"n":%s}', num(pp.Size.X), num(pp.Size.Y), num(pp.Size.Z), table.concat(cs, ","),
						c:ToHex(), pp.Material and pp.Material.Name or "Plastic", shape, num(pp.Transparency or 0), (pp.Material and pp.Material.Name == "Neon") and "1" or "0"))
				end
				walk(d)
			end
		end
		walk(o)
		local cam = rawget(o, "_p").CurrentCamera
		if cam and cam.CFrame and #parts > 0 then
			local cs = {}
			for _, v in { cam.CFrame:GetComponents() } do
				table.insert(cs, num(v))
			end
			vp = ',"vp":{"parts":[' .. table.concat(parts, ",") .. '],"terrain":[],"tcol":{},"cam":{"c":[' .. table.concat(cs, ",") .. '],"fov":' .. num(cam.FieldOfView or 70) .. "}}"
		end
	end
	local kids = {}
	for _, c in rawget(o, "_kids") do
		local sn = node(c)
		if sn then
			table.insert(kids, sn)
		end
	end
	return '{"c":"' .. cl .. '","n":"' .. esc(tostring(rawget(o, "_p").Name or "")) .. '","p":{' .. table.concat(props, ",") .. "}" .. vp .. ',"k":[' .. table.concat(kids, ",") .. "]}"
end

local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local function dump(name: string)
	frames(2)
	local list = {}
	for _, sg in gui:GetChildren() do
		if rawget(sg, "_c") == "ScreenGui" and sg.Enabled ~= false and (name == "hud_base" or sg.Name ~= "Guia7x") and ((name == "carregando") == (sg.Name == "Carregando")) then
			table.insert(list, node(sg))
		end
	end
	print("@@UI@@" .. name .. '@@{"w":' .. VW .. ',"h":' .. VH .. ',"guis":[' .. table.concat(list, ",") .. "]}")
end

dump("carregando")
-- conta intermediária, para as telas terem conteúdo
local level = tonumber(SCENE_LEVEL) or 9
for _, sl in Data.SLOTS do
	if (sl.hq or 1) <= level + 2 then
		s.b[sl.id] = s.b[sl.id] or { lvl = 0, acc = 0, at = G.now() }
		s.b[sl.id].lvl = math.max(s.b[sl.id].lvl or 0, math.min(level, 25))
	end
end
s.troops.inf1, s.troops.tnk1, s.troops.art1 = 3000, 800, 600
s.gems = 2480
G.act(s, "build", { slot = "farm2" })
push()
frames(6)
local H = Hud.handlers
-- tela limpa: sem história, avisos nem faixas
local function clean(banners: boolean)
	Panels.close()
	for _, d in Hud.root:GetDescendants() do
		if d.Name == "Intro" or d.Name == "LangPicker" or (banners and d.Name == "Banner") or (rawget(d, "_c") == "TextLabel" and d.ZIndex == 51) then
			d:Destroy()
		end
	end
end
s.storySeen = 99
push()
frames(2)
clean(false)
dump("faixa") -- a faixa do VIP do primeiro login
clean(true)
dump("hud_base")
do
	-- atalhos recolhidos: a base fica livre
	local K = require(scripts["Client/UI/Kit"])
	local tog = K.tags["btn:sideToggle"]
	if tog then
		tog.Activated:Fire()
		frames(2)
		dump("hud_recolhido")
		tog.Activated:Fire()
		frames(2)
	end
end
-- aliança: busca o estado no servidor de teste antes de abrir (a janela guarda o último estado por 15 s)
local function allyOpen()
	require(scripts["Client/UI/Ally"]).fetch()
	H.alliance()
end
local function allyMake()
	local Net = require(scripts["Client/Net"])
	if not G.realAlly(s) then
		Net.ally("create", { tag = "ACO", name = "Brigada de Aço" })
	end
end
local function scrollTo(y: number)
	for _, d in Hud.root:GetDescendants() do
		if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
			d.CanvasPosition = Vector2.new(0, y)
		end
	end
end
local screens = {
	{ "filas", function()
		local G = require(scripts["Shared/Game"])
		G.give(s, { food = 1000000, steel = 1000000, oil = 1000000, gold = 100000 })
		G.act(s, "build", { slot = "farm1" })
		G.act(s, "train", { key = "inf1", n = 50 })
		s.nation = s.nation or "br"
		push()
		frames(3)
		Panels.close()
	end },
	{ "loja", function() H.shop() end },
	{ "vip", function() H.shop("vip") end },
	{ "ofertas", function() H.shop("hq") end },
	{ "vip_ofertas", function()
		H.shop("vip")
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 250)
			end
		end
	end },
	-- loja: segunda fileira dos pacotes de Diamantes (baú e joias da coroa)
	{ "loja_diamantes_fim", function()
		H.shop()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 210)
			end
		end
	end },
	-- Central de Atividades rolada até o fim dos cartões grandes
	{ "atividades_fim", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, 6)
		push()
		Panels.open("hub", "Atividades", Panels.hubPanel)
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 260)
			end
		end
	end },
	{ "lawrence", function() H.shop("lawrence") end },
	{ "comandantes", function() H.heroes() end },
	{ "heroi", function()
		local h = Data.heroById(s.heroes[1].id)
		Panels.open("hero", h.name, Panels.heroPanel, h.id)
	end },
	-- tela do comandante: rolada até os cartões de treino/estrelas e talentos; comandante bloqueado; lendário; inglês
	{ "heroi_baixo", function()
		local h = Data.heroById(s.heroes[1].id)
		Panels.open("hero", h.name, Panels.heroPanel, h.id)
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 400)
			end
		end
	end },
	{ "heroi_talentos", function()
		local h = Data.heroById(s.heroes[1].id)
		Panels.open("hero", h.name, Panels.heroPanel, h.id)
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 700)
			end
		end
	end },
	{ "heroi_bloqueado", function()
		Panels.open("hero", "Joseph Stalin", Panels.heroPanel, "stalin")
	end },
	-- estátua com a bandeira de cada país (na janela 3D a bandeira vira peças)
	{ "heroi_br", function() Panels.open("hero", "Mascarenhas de Moraes", Panels.heroPanel, "mascarenhas") end },
	{ "heroi_us", function() Panels.open("hero", "George S. Patton", Panels.heroPanel, "patton") end },
	{ "heroi_su", function() Panels.open("hero", "Georgy Zhukov", Panels.heroPanel, "zhukov") end },
	{ "heroi_fr", function() Panels.open("hero", "Ferdinand Foch", Panels.heroPanel, "foch") end },
	{ "heroi_tr", function() Panels.open("hero", "Mustafa Kemal Atatürk", Panels.heroPanel, "ataturk") end },
	{ "heroi_vn", function() Panels.open("hero", "Võ Nguyên Giáp", Panels.heroPanel, "giap") end },
	{ "heroi_ru", function() Panels.open("hero", "Aleksei Brusilov", Panels.heroPanel, "brusilov") end },
	{ "heroi_lendario", function()
		local G = require(scripts["Shared/Game"])
		if not G.heroData(s, "churchill") then
			local hd = G.newHero("churchill")
			hd.lvl, hd.xp, hd.stars, hd.medals, hd.talents.atk, hd.talents.def = 12, 300, 3, 25, 2, 1
			table.insert(s.heroes, hd)
		end
		push()
		Panels.open("hero", "Winston Churchill", Panels.heroPanel, "churchill")
	end },
	{ "en_heroi", function()
		require(scripts["Client/Lang"]).set("en")
		local h = Data.heroById(s.heroes[1].id)
		Panels.open("hero", h.name, Panels.heroPanel, h.id)
	end },
	{ "nacao", function()
		s.nation = false
		push()
		Panels.open("nation", "Escolha sua nação", Panels.nationPanel)
	end },
	{ "nacao_escolhida", function()
		s.nation = "su"
		push()
		Panels.open("nation", "Nação", Panels.nationPanel)
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 62)
			end
		end
	end },
	{ "perfil_nacao", function()
		s.nation = "br"
		push()
		Panels.open("profile", "Perfil", Panels.profilePanel)
	end },
	{ "jornal", function()
		s.news = { day = -1, streak = 4 }
		push()
		Panels.open("quests", "Missões", require(scripts["Client/UI/Missions"]).questsPanel, "news")
	end },
	{ "jogador_visitar", function()
		local other = G.newState("Coronel Andrade", 99)
		other.b.hq.lvl = 12
		local card = G.card(other)
		card.x, card.y, card.seen = s.world.home.x + 5, s.world.home.y + 3, G.now()
		G.setRivals(s, { card })
		push()
		for _, o in s.world.objs do
			if o.k == "pl" then
				Panels.open("obj", "Mapa", Panels.objPanel, o.id)
			end
		end
	end },
	{ "acampamento_aereo", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
		local mon
		for _, o in s.world.objs do
			if o.k == "mon" and not mon then
				mon = o
			end
		end
		G.act(s, "airStrike", { target = mon.id })
		push()
		Panels.open("obj", "Mapa", Panels.objPanel, mon.id)
	end },
	{ "atividades", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, 6)
		push()
		Panels.open("hub", "Atividades", Panels.hubPanel)
	end },
	{ "oficina", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, 12)
		s.res.gold = 10 ^ 7
		G.act(s, "wsCollect", {})
		G.wsState(s).parts = 40
		G.act(s, "wsUp", { id = "willys" })
		G.act(s, "wsUp", { id = "t34" })
		G.act(s, "wsUp", { id = "t34" })
		G.act(s, "wsUp", { id = "t34" })
		push()
		local ov = Hud.root:FindFirstChild("Oficina")
		if ov then
			ov:Destroy()
		end
		clean(false)
		local W = require(scripts["Client/UI/Workshop"])
		W.open("t34")
	end },
	{ "oficina_montado", function()
		local W = require(scripts["Client/UI/Workshop"])
		local ov = Hud.root:FindFirstChild("Oficina")
		if ov then
			ov:Destroy()
		end
		W.rollout(Hud.root, "m48", 10, true)
	end },
	{ "caca_painel", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, 8)
		push()
		clean(false)
		require(scripts["Client/UI/SeaHunt"]).open()
	end },
	{ "caca_jogo", function()
		Panels.close()
		local SH = require(scripts["Client/UI/SeaHunt"])
		local bar = SH.overlay(function() end)
		local g = string.rep(".", 64)
		g = "##" .. string.sub(g, 3, 20) .. "ooxo" .. string.sub(g, 25)
		bar.update(g, 9, 1)
	end },
	-- idioma: tela da primeira entrada e o jogo em inglês
	{ "idioma", function()
		Hud.langPicker("pt", function() end)
	end },
	{ "en_hud", function()
		require(scripts["Client/Lang"]).set("en")
		clean(true)
	end },
	{ "en_loja", function()
		require(scripts["Client/Lang"]).set("en")
		H.shop()
	end },
	{ "en_oficina", function()
		require(scripts["Client/Lang"]).set("en")
		require(scripts["Client/UI/Workshop"]).open()
	end },
	{ "en_atividades", function()
		require(scripts["Client/Lang"]).set("en")
		Panels.open("hub", "Atividades", Panels.hubPanel)
	end },
	{ "en_comandantes", function()
		require(scripts["Client/Lang"]).set("en")
		H.heroes()
	end },
	{ "dono", function()
		H.profile()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 1300)
			end
		end
	end },
	{ "en_perfil", function()
		require(scripts["Client/Lang"]).set("en")
		H.profile()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 1000)
			end
		end
	end },
	{ "es_hud", function()
		require(scripts["Client/Lang"]).set("es")
		clean(true)
	end },
	{ "es_loja", function()
		require(scripts["Client/Lang"]).set("es")
		H.shop()
	end },
	{ "es_atividades", function()
		require(scripts["Client/Lang"]).set("es")
		Panels.open("hub", "Atividades", Panels.hubPanel)
	end },
	{ "es_comandantes", function()
		require(scripts["Client/Lang"]).set("es")
		H.heroes()
	end },
	{ "es_perfil", function()
		require(scripts["Client/Lang"]).set("es")
		H.profile()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 1000)
			end
		end
	end },
	{ "en_volta_pt", function()
		require(scripts["Client/Lang"]).set("pt")
		H.shop()
	end },
	{ "atividades_inicio", function()
		s.b.hq.lvl = 3
		push()
		Panels.open("hub", "Atividades", Panels.hubPanel)
	end },
	{ "operacoes", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, 6)
		local offers = G.opsOffers(s)
		for _, id in { "patton", "zhukov", "rommel" } do
			if not G.heroData(s, id) and G.Data.heroById(id) then
				local h = table.clone(s.heroes[1])
				h.id, h.lvl, h.stars = id, 30, 3
				table.insert(s.heroes, h)
			end
		end
		s.ops.day = G.dayNum()
		s.ops.used = { [offers[2].id] = true }
		s.ops.run = {
			{ id = offers[2].id, hero = s.heroes[1].id, start = G.now() - 4000, done = G.now() + 6800, chance = 0.62 },
		}
		push()
		Panels.open("ops", "Operações Especiais", Panels.opsPanel)
	end },
	{ "mascotes", function()
		s.masc = { own = { stubby = 6, smoky = 2, wojtek = 4 }, active = "wojtek", day = 0 }
		push()
		Panels.open("mascots", "Mascotes de Guerra", Panels.mascotPanel)
		Panels.cur.st.sel = "wojtek"
		Panels.refresh()
	end },
	{ "mascotes_canil", function()
		Panels.open("mascots", "Mascotes de Guerra", Panels.mascotPanel)
		Panels.cur.st.sel = "reckless"
		Panels.refresh()
		for _, d in game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):GetDescendants() do
			if d:IsA("ScrollingFrame") and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 220)
			end
		end
	end },
	{ "museu", function()
		s.museum = { own = { adrian = 3, mascara = 2, telegrafo = 1, cherami = 2, marki = 1, m1 = 1, cobra = 4, enigma = 1, muro = 2, sputnik = 1 }, frag = 46 }
		push()
		Panels.open("museum", "Museu de Guerra", Panels.museumPanel)
		Panels.cur.st.sel = "cobra"
		Panels.refresh()
	end },
	{ "museu_vitrines", function()
		Panels.open("museum", "Museu de Guerra", Panels.museumPanel)
		for _, d in game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):GetDescendants() do
			if d:IsA("ScrollingFrame") and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 300)
			end
		end
	end },
	{ "trem_painel", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, Data.BOSS_HQ)
		G.bossEnsure(s)
		s.boss = { day = G.dayNum(), dmg = 42350, hits = 5, got = { ["1"] = true, ["2"] = true }, gk = false }
		s.bsRank = { d = G.dayNum(), me = 4, total = 1183400, list = {
			{ uid = 11, name = "Marechal Ferraz", pts = 214900 }, { uid = 12, name = "Tenente Rocha", pts = 188200 },
			{ uid = 13, name = "Coronel Lima", pts = 97300 }, { uid = s.uid or 1, name = s.name, pts = 42350 },
			{ uid = 15, name = "Capitã Duarte", pts = 31800 },
		} }
		push()
		local bid
		for _, o in s.world.objs do
			if o.k == "boss" then
				bid = o.id
			end
		end
		Panels.open("obj", "Trem", Panels.objPanel, bid)
	end },
	{ "trem_ranking", function()
		local bid
		for _, o in s.world.objs do
			if o.k == "boss" then
				bid = o.id
			end
		end
		Panels.open("obj", "Trem", Panels.objPanel, bid)
		for _, d in game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):GetDescendants() do
			if d:IsA("ScrollingFrame") and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 330)
			end
		end
	end },
	{ "marcha_vice", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, Data.VICE_HQ)
		for _, id in { "patton", "konev" } do
			if not G.heroData(s, id) then
				table.insert(s.heroes, G.newHero(id))
			end
		end
		s.troops.inf1 = math.max(s.troops.inf1 or 0, 900)
		s.troops.tnk1 = math.max(s.troops.tnk1 or 0, 300)
		push()
		local mon
		for _, o in s.world.objs do
			if o.k == "mon" then
				mon = o
				break
			end
		end
		Panels.open("march", "Marcha de ataque", Panels.marchPanel, mon.id, "attack")
	end },
	{ "marcha_formacao", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, 8)
		s.troops.inf1, s.troops.art1, s.troops.tnk1 = 900, 400, 300
		s.formDef = "pinca"
		push()
		local mon
		for _, o in s.world.objs do
			if o.k == "mon" then
				mon = o
				break
			end
		end
		Panels.open("march", "Marcha de ataque", Panels.marchPanel, mon.id, "attack")
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 210)
			end
		end
	end },
	{ "uniformes", function()
		local hd = s.heroes[1]
		hd.skins = { selva = true, gala = true }
		hd.skin = "gala"
		s.gems = 2480
		push()
		local h = Data.heroById(hd.id)
		Panels.open("hero", h.name, Panels.heroPanel, h.id)
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 560)
			end
		end
	end },
	{ "equipamento", function()
		local hd = s.heroes[1]
		s.gear["trench:head"], s.gear["trench:body"], s.gear["armor:feet"] = 1, 1, 1
		hd.gear = { head = "trench", body = "trench", feet = "armor" }
		hd.gearLv = { head = 3, body = 1, badge = 5 }
		s.res.steel, s.res.gold = 50000, 5000
		push()
		local h = Data.heroById(hd.id)
		Panels.open("hero", h.name, Panels.heroPanel, h.id)
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 620)
			end
		end
	end },
	{ "exercito", function() H.army() end },
	{ "treinar", function()
		s.b.tankfactory = s.b.tankfactory or { lvl = 0, acc = 0, at = G.now() }
		s.b.tankfactory.lvl = math.max(s.b.tankfactory.lvl, 5)
		Panels.open("train", "Treinar", Panels.trainPanel, "tnk")
	end },
	{ "mover_tropas", function()
		local h = s.world.home
		s.troops.inf1, s.troops.tnk1 = math.max(s.troops.inf1 or 0, 900), math.max(s.troops.tnk1 or 0, 300)
		local x, y
		for d = 6, 30 do
			if not x and G.walkable(s.world.seed, h.x + d, h.y + 3) then
				x, y = h.x + d, h.y + 3
			end
		end
		s.marches = {
			{ id = 9001, hero = s.heroes[1].id, troops = { inf1 = 200 }, type = "move", target = 0, tx = x - 4, ty = y + 2, phase = "camp", start = G.now() - 60, arrive = G.now() - 30, travel = 12, load = {}, wounded = {} },
		}
		push()
		Panels.open("move", "Mover tropas", Panels.movePanel, x, y)
	end },
	{ "ordens_exercito", function()
		local h = s.world.home
		s.marches = {
			{ id = 9002, hero = s.heroes[1].id, troops = { inf1 = 300, tnk1 = 80 }, type = "move", target = 0, tx = h.x + 9, ty = h.y + 4, phase = "camp", start = G.now() - 60, arrive = G.now() - 30, travel = 12, load = {}, wounded = {} },
		}
		push()
		Panels.open("orders", "Exército", Panels.armyOrders, 9002)
	end },
	{ "coleta_campo", function()
		local h = s.world.home
		s.troops.inf1 = math.max(s.troops.inf1 or 0, 900)
		s.marches = {
			{ id = 9003, hero = s.heroes[1].id, troops = { inf1 = 250 }, type = "move", target = 0, tx = h.x + 9, ty = h.y + 4, phase = "camp", start = G.now() - 60, arrive = G.now() - 30, travel = 12, load = {}, wounded = {} },
		}
		push()
		local node
		for _, o in s.world.objs do
			if o.k == "node" and not node then
				node = o
			end
		end
		Panels.open("march", "Marcha de coleta", Panels.marchPanel, node.id, "gather")
	end },
	{ "mapa_vazio", function()
		local h = s.world.home
		s.marches = {}
		push()
		local x, y
		for d = 6, 30 do
			if not x and G.walkable(s.world.seed, h.x + d, h.y - 2) then
				x, y = h.x + d, h.y - 2
			end
		end
		Panels.open("tile", "Mapa-múndi", Panels.tilePanel, x, y)
	end },
	{ "treinar_art", function()
		s.b.artillery = s.b.artillery or { lvl = 0, acc = 0, at = G.now() }
		s.b.artillery.lvl = math.max(s.b.artillery.lvl, 10)
		Panels.open("train", "Treinar", Panels.trainPanel, "art")
	end },
	{ "arena", function()
		s.gems = 400
		G.arenaCheck(s)
		s.arena.pts, s.arena.best, s.arena.wins, s.arena.losses, s.arena.tickets = 1312, 1340, 6, 2, 3
		s.arena.pending = 2
		push()
		Panels.open("arena", "Arena de Guerra", Panels.arenaPanel)
	end },
	{ "arena_lutas", function()
		G.arenaCheck(s)
		local o = G.arenaOpps(s)[2]
		o.real, o.name, o.tag = true, "Bia_Fortaleza", "ACO"
		s.arRank = { wk = s.arena.week, me = 4, list = { { uid = 1, name = "Kaiser77", pts = 2140 }, { uid = 2, name = "Marechal_Lu", pts = 1890 }, { uid = 3, name = "TanqueDePapel", pts = 1505 }, { uid = s.uid, name = s.name, pts = 1312 }, { uid = 5, name = "Bia_Fortaleza", pts = 1290 } } }
		push()
		Panels.open("arena", "Arena de Guerra", Panels.arenaPanel)
		Panels.cur.st.result = { win = true, foe = "Major Trovão", rounds = 9, delta = 34, rewards = { gold = 2750 }, xp = 4000 }
		Panels.refresh()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 330)
			end
		end
	end },
	{ "arena_ranking", function()
		push()
		Panels.open("arena", "Arena de Guerra", Panels.arenaPanel)
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 1000)
			end
		end
	end },
	{ "mercador", function()
		s.res.gold = 6000
		s.gems = 400
		push()
		Panels.open("items", "Itens", Panels.itemsPanel)
		Panels.cur.st.tab = "merchant"
		Panels.refresh()
	end },
	{ "decorar", function()
		s.res.gold = 20000
		s.decor = { own = { flags = true, fountain = true }, spots = { ["1"] = "flags", ["3"] = "fountain" } }
		push()
		Panels.open("decor", "Decorações da base", Panels.decorPanel, 2)
		Panels.cur.st.sel = "tankmon"
		Panels.refresh()
	end },
	{ "promover", function()
		s.b.tankfactory = s.b.tankfactory or { lvl = 0, acc = 0, at = G.now() }
		s.b.tankfactory.lvl = math.max(s.b.tankfactory.lvl, 10)
		s.troops.tnk1 = 800
		s.troops.tnk2 = 120
		push()
		Panels.open("train", "Treinar", Panels.trainPanel, "tnk")
		Panels.cur.st.tier = 3
		Panels.refresh()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 300)
			end
		end
	end },
	{ "alianca", function() allyOpen() end },
	{ "alianca_amigo", function()
		s.friend = { uid = 99, name = "Rafa", tag = "LOBO", t = G.now() }
		push()
		allyOpen()
	end },
	{ "alianca_presentes", function()
		local Net = require(scripts["Client/Net"])
		if not G.realAlly(s) then
			Net.ally("create", { tag = "ACO", name = "Brigada de Aço" })
		end
		local now = G.now()
		s.agift = { seq = 5, n = 0, list = {
			{ id = 1, tier = 1, exp = now + 3600 * 20 }, { id = 2, tier = 2, exp = now + 3600 * 15 },
			{ id = 3, tier = 1, exp = now + 3600 * 9 }, { id = 4, tier = 3, exp = now + 3600 * 23 }, { id = 5, tier = 1, exp = now + 1800 },
		} }
		push()
		allyOpen()
		Panels.refresh()
	end },
	{ "alianca_tech", function()
		local Net = require(scripts["Client/Net"])
		if not G.realAlly(s) then
			Net.ally("create", { tag = "ACO", name = "Brigada de Aço" })
		end
		s.res.food, s.res.steel = 500000, 500000
		for i = 1, 6 do
			Net.ally("donate", { tech = i <= 4 and "build" or "atk" })
		end
		s.honor = 140
		push()
		allyOpen()
		Panels.cur.st.tab = "tech"
		Panels.cur.st.donRes = { pts = 500, honor = 50, mult = 5, lvl = 1, up = true }
		Panels.refresh()
	end },
	{ "alianca_intendencia", function()
		local Net = require(scripts["Client/Net"])
		if not G.realAlly(s) then
			Net.ally("create", { tag = "ACO", name = "Brigada de Aço" })
		end
		s.b.hq.lvl = math.max(s.b.hq.lvl, 6)
		s.res.food, s.res.steel, s.res.oil, s.res.gold = 260000, 180000, 60000, 20000
		Net.ally("assist", { to = 56, res = "food", amt = 30000 })
		G.applyInbox(s, { kind = "allyRes", tag = "ACO", from = 55, fromName = "Oficial", res = "steel", amt = 25500 })
		push()
		allyOpen()
		Panels.cur.st.tab = "membros"
		Panels.cur.st.assistTo = 55
		Panels.cur.st.aRes = "steel"
		Panels.refresh()
	end },
	{ "alianca_reforcos", function()
		local Net = require(scripts["Client/Net"])
		if not G.realAlly(s) then
			Net.ally("create", { tag = "ACO", name = "Brigada de Aço" })
		end
		s.b.hq.lvl = math.max(s.b.hq.lvl, 6)
		s.b.embassy = { lvl = 4, acc = 0 }
		s.troops.inf2, s.troops.art2, s.troops.tnk2 = 4200, 1800, 900
		G.applyInbox(s, { kind = "reinf", from = 55, fromName = "Oficial", troops = { inf2 = 2500, tnk2 = 600 } })
		s.reinfOut = { ["56"] = { uid = 56, name = "Recruta", troops = { art2 = 800 }, at = G.now() } }
		push()
		allyOpen()
		Panels.cur.st.tab = "membros"
		Panels.cur.st.reinfTo = 55
		Panels.cur.st.rTroops = { inf2 = 2100, tnk2 = 450 }
		Panels.refresh()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 170)
			end
		end
	end },
	{ "alianca_npc", function()
		if G.realAlly(s) then
			require(scripts["Client/Net"]).ally("leave", {})
		end
		allyOpen()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 330)
			end
		end
	end },
		-- aliança refeita: abas geral (topo e rolada), membros, ajuda, chat, ataque em grupo e inglês
	{ "alianca_geral", function()
		allyMake()
		s.giftReady = true
		push()
		allyOpen()
		Panels.cur.st.tab = "geral"
		Panels.refresh()
	end },
	{ "alianca_geral_baixo", function()
		allyMake()
		allyOpen()
		Panels.cur.st.tab = "geral"
		Panels.refresh()
		scrollTo(300)
	end },
	{ "alianca_membros", function()
		allyMake()
		allyOpen()
		Panels.cur.st.tab = "membros"
		Panels.refresh()
		scrollTo(200)
	end },
	{ "alianca_ajuda", function()
		allyMake()
		allyOpen()
		Panels.cur.st.tab = "ajuda"
		Panels.refresh()
	end },
	{ "alianca_chat", function()
		allyMake()
		allyOpen()
		Panels.cur.st.tab = "chat"
		Panels.refresh()
	end },
	{ "alianca_ataque", function()
		allyMake()
		allyOpen()
		Panels.cur.st.tab = "rally"
		Panels.refresh()
	end },
	{ "alianca_oficiais", function()
		if G.realAlly(s) then
			require(scripts["Client/Net"]).ally("leave", {})
		end
		G.act(s, "joinAlliance", { tag = Data.ALLIANCES[1].tag })
		push()
		allyOpen()
		frames(2)
		scrollTo(420)
	end },
	{ "en_alianca", function()
		if s.alliance and not G.realAlly(s) then
			G.act(s, "leaveAlliance")
		end
		allyMake()
		require(scripts["Client/Lang"]).set("en")
		allyOpen()
		Panels.cur.st.tab = "geral"
		Panels.refresh()
	end, function()
		require(scripts["Client/Lang"]).set("pt")
	end },
{ "relatorios", function()
		local r1 = G.battle({ troops = { inf1 = 2000, tnk1 = 500 }, hero = s.heroes[1], mods = {} }, { troops = G.monsterTroops(6), mods = {} })
		s.reports = {
			{ title = "Vitória · Comboio de Suprimentos Nv 6", win = true, t = G.now() - 180, lines = { "Suas perdas: 120 feridos, 14 mortos", "Inimigo destruído: 1.850 tropas" }, loot = { food = 12000, steel = 9000, items = { sp15 = 1 } }, tl = r1.tl, me = s.heroes[1].id, foe = "Comboio Nv 6" },
			{ title = "Derrota · Base de Kowalski", win = false, t = G.now() - 3900, lines = { "Suas perdas: 900 feridos, 210 mortos", "Defensor: Kowalski · muralha Nv 12" }, tl = r1.tl, me = s.heroes[1].id, foe = "Kowalski" },
			{ title = "Vitória · Coleta de Petróleo Nv 4", win = true, t = G.now() - 7400, lines = { "Marcha voltou com a carga cheia" }, loot = { oil = 8000 } },
		}
		push()
		Panels.open("reports", "Relatórios", Panels.reportsPanel)
	end },
	{ "correio", function()
		s.mail = {
			{ id = 901, title = "Prêmio do evento semanal", text = "Você ficou em 12º lugar na Caçada no Front. Parabéns, comandante!", t = G.now() - 600, rew = { gems = 300, items = { token = 2 } } },
			{ id = 902, title = "Suprimentos da aliança", text = "O Pacto dos Sete enviou suprimentos para a sua base.", t = G.now() - 5400, read = true, rew = { food = 5000, steel = 5000 }, claimed = true },
			{ id = 903, title = "Bem-vindo ao 7x Kingdom", text = "Construa, treine e conquiste os Fortes.", t = G.now() - 86000, read = true },
		}
		push()
		Panels.open("mail", "Correio", require(scripts["Client/UI/Missions"]).mailPanel)
	end },
	-- relatórios e correio refeitos: rolados, carta aberta e inglês; nação rolada e em espanhol
	{ "relatorios_baixo", function()
		local r1 = G.battle({ troops = { inf1 = 2000, tnk1 = 500 }, hero = s.heroes[1], mods = {} }, { troops = G.monsterTroops(6), mods = {} })
		s.reports = {
			{ title = "Vitória · Comboio de Suprimentos Nv 6", win = true, t = G.now() - 180, lines = { "Suas perdas: 120 feridos, 14 mortos", "Inimigo destruído: 1.850 tropas" }, loot = { food = 12000, steel = 9000, items = { sp15 = 1 } }, tl = r1.tl, me = s.heroes[1].id, foe = "Comboio Nv 6" },
			{ title = "Derrota · Base de Kowalski", win = false, t = G.now() - 3900, lines = { "Suas perdas: 900 feridos, 210 mortos", "Defensor: Kowalski · muralha Nv 12" }, tl = r1.tl, me = s.heroes[1].id, foe = "Kowalski" },
			{ title = "Vitória · Coleta de Petróleo Nv 4", win = true, t = G.now() - 7400, lines = { "Marcha voltou com a carga cheia" }, loot = { oil = 8000 } },
			{ title = "Espionagem · Base de Ivanova", t = G.now() - 9000, lines = { "Tropas vistas: 3.200", "Recursos à mostra: 40K" } },
		}
		push()
		Panels.open("reports", "Relatórios", Panels.reportsPanel)
		scrollTo(260)
	end },
	{ "correio_aberto", function()
		s.mail = {
			{ id = 901, title = "Prêmio do evento semanal", text = "Você ficou em 12º lugar na Caçada no Front. Parabéns, comandante!", t = G.now() - 600, rew = { gems = 300, items = { token = 2 } } },
			{ id = 902, title = "Suprimentos da aliança", text = "O Pacto dos Sete enviou suprimentos para a sua base.", t = G.now() - 5400, read = true, rew = { food = 5000, steel = 5000 }, claimed = true },
			{ id = 903, title = "Bem-vindo ao 7x Kingdom", text = "Construa, treine e conquiste os Fortes.", t = G.now() - 86000, read = true },
		}
		push()
		Panels.open("mail", "Correio", require(scripts["Client/UI/Missions"]).mailPanel)
		Panels.cur.st.open = 902
		Panels.refresh()
	end },
	{ "en_relatorios", function()
		require(scripts["Client/Lang"]).set("en")
		Panels.open("reports", "Relatórios", Panels.reportsPanel)
	end, function()
		require(scripts["Client/Lang"]).set("pt")
	end },
	{ "nacao_baixo", function()
		s.nation = "br"
		push()
		Panels.open("nation", "Nação", Panels.nationPanel)
		frames(2)
		scrollTo(180)
	end },
	{ "es_nacao", function()
		require(scripts["Client/Lang"]).set("es")
		s.nation = false
		push()
		Panels.open("nation", "Escolha sua nação", Panels.nationPanel)
	end, function()
		require(scripts["Client/Lang"]).set("pt")
	end },
	{ "ranking", function()
		local names = { "Kowalski", "Marechal_BR", "Ivanova", "Teste", "Dubois", "Schmidt", "Tanaka", "Rossi" }
		local list = {}
		for i, n in names do
			table.insert(list, { uid = i == 4 and s.uid or 1000 + i, name = n, tag = i % 3 == 0 and "BRA" or (i % 3 == 1 and "FRN" or ""), power = math.floor(2.4e6 / i) })
		end
		s.rank = { list = list, me = 4 }
		push()
		Panels.open("rank", "Ranking", require(scripts["Client/UI/Missions"]).rankPanel)
	end },
	{ "ranking_aliancas", function()
		local names = { "Kowalski", "Marechal_BR", "Ivanova", "Teste", "Dubois", "Schmidt", "Tanaka", "Rossi", "Silva", "Novak" }
		local tags = { "FRN", "BRA", "URS", "ACO", "FRN", "BRA", "PAC", "", "BRA", "URS" }
		local list = {}
		for i, n in names do
			table.insert(list, { uid = i == 4 and s.uid or 1000 + i, name = n, tag = tags[i], power = math.floor(2.4e6 / i) })
		end
		s.rank = { list = list, me = 4 }
		s.alliance = "ACO"
		push()
		Panels.open("rank", "Ranking", require(scripts["Client/UI/Missions"]).rankPanel)
		Panels.cur.st.tab = "ally"
		Panels.refresh()
	end },
	{ "roleta", function() H.wheel() end },
	{ "recompensas", function()
		Hud.rewards({ gems = 300, food = 20000, steel = 20000, items = { token = 2, sp480 = 1, xp5 = 3 } })
	end },
	-- comemorações no centro da tela (vitória, nível do QG, derrota)
	{ "vitoria", function()
		Hud.celebrate("win", "Vitória contra Colosso Blindado Nv 12!")
	end },
	{ "nivel", function()
		Hud.celebrate("level", "QG Nv 10: novos terrenos e uma nova oferta especial!")
	end },
	{ "derrota", function()
		Hud.celebrate("lose", "Seu ataque contra Forte do Norte falhou.")
	end },
	{ "abertura", function()
		Hud.introTitle("Ferro", 3.6)
	end },
	{ "passe", function()
		G.passReset(s)
		s.pass.xp = Data.PASS_XP * 7 + 40
		s.pass.free = { ["1"] = true, ["2"] = true, ["3"] = true }
		push()
		H.shop("pass")
	end },
	{ "passe_premium", function()
		G.passReset(s)
		s.pass.xp = Data.PASS_XP * 12 + 70
		s.pass.prem = true
		s.pass.free = { ["1"] = true, ["2"] = true, ["3"] = true, ["4"] = true }
		s.pass.paid = { ["1"] = true, ["2"] = true }
		s.card = { last = G.dayNum() + 17, got = -1 }
		push()
		H.shop("pass")
		Panels.cur.st.passX = 300
		Panels.refresh()
		for _, d in game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):GetDescendants() do
			if d:IsA("ScrollingFrame") and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 400)
			end
		end
	end },
	{ "roleta_premio", function()
		Panels.open("wheel", "Roleta de Suprimentos", require(scripts["Client/UI/Missions"]).wheelPanel)
		Panels.cur.st.result = 5
		Panels.cur.st.rot = -4 * 45
		Panels.refresh()
	end },
	{ "evento", function() H.event() end },
	{ "campanha", function() H.campaign() end },
	{ "campanha_relatorio", function()
		s.camp.prog.p1 = 8
		s.camp.prog.p2 = 5
		push()
		H.campaign()
		Panels.cur.st.pick = { pi = 2, si = 6 }
		Panels.refresh()
		for _, d in game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):GetDescendants() do
			if d:IsA("ScrollingFrame") and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 330)
			end
		end
	end },
	{ "missoes", function() H.missions() end },
	{ "conquistas", function()
		Panels.open("quests", "Missões", require(scripts["Client/UI/Missions"]).questsPanel, "ach")
	end },
	{ "missoes_tarefas", function()
		s.daily = { day = G.dayNum(), prog = { collect = 5, build = 1, quiz = 1 }, done = { quiz = true }, chests = {} }
		push()
		H.missions()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 330)
			end
		end
	end },
	{ "academia", function()
		Panels.open("quests", "Missões", require(scripts["Client/UI/Missions"]).questsPanel, "quiz")
	end },
	{ "perfil", function() H.profile() end },
	{ "perfil_fim", function()
		H.profile()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 1000)
			end
		end
	end },
	{ "pesquisa", function() H.research() end },
	-- pesquisa com uma completa e outra em andamento; treino com promoção (T2 escolhido)
	{ "pesquisa_andamento", function()
		local G = require(scripts["Shared/Game"])
		s._rs, s._rq = s.research, s.researchQ
		s.research = { agri = 10, metal = 3, refine = 1 }
		s.researchQ = { id = "metal", to = 4, start = G.now() - 30, ["end"] = G.now() + 90, helps = 0, ask = false, label = "Metalurgia Nv 4" }
		push()
		H.research()
	end, function()
		s.research, s.researchQ = s._rs, s._rq
		s._rs, s._rq = nil, nil
		push()
	end },
	{ "treinar_promover", function()
		s.b.tankfactory = s.b.tankfactory or { lvl = 0, acc = 0 }
		s.b.tankfactory.lvl = math.max(s.b.tankfactory.lvl, 5)
		Panels.open("train", "Treinar", Panels.trainPanel, "tnk")
		Panels.cur.st.tier = 2
		Panels.refresh()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 230)
			end
		end
	end },
	{ "es_treinar", function()
		require(scripts["Client/Lang"]).set("es")
		Panels.open("train", "Treinar", Panels.trainPanel, "inf")
	end, function()
		require(scripts["Client/Lang"]).set("pt")
	end },
	{ "itens", function() Panels.open("items", "Itens", Panels.itemsPanel) end },
	{ "batalha", function()
		local r = G.battle({ troops = { inf1 = 2000, tnk1 = 500 }, hero = s.heroes[1], mods = {} }, { troops = G.monsterTroops(9), mods = {} })
		Panels.replay({ tl = r.tl, mix = r.mix, win = r.win, me = s.heroes[1].id, foe = "Comboio de Suprimentos Nv 9" })
		frames(7)
	end },
	{ "habilidade", function()
		local foe = { id = "konev", lvl = 20, stars = 2, talents = {}, gear = {} }
		local r = G.battle({ troops = { inf1 = 2000, tnk1 = 500 }, hero = s.heroes[1], mods = {} }, { troops = { inf1 = 1800, art1 = 600 }, hero = foe, mods = {} })
		Panels.replay({ tl = r.tl, mix = r.mix, win = r.win, me = s.heroes[1].id, foe = "Ivan Konev", foeHero = "konev" })
		frames(4)
		-- a animação de entrada não roda no renderizador: põe o cut-in na posição final
		for _, d in game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):GetDescendants() do
			if d.Name == "CutIn" then
				d.Position = UDim2.new(d.AnchorPoint.X, 0, d.Position.Y.Scale, 0)
			end
		end
	end },
	{ "predio_qg", function() Panels.open("slot", "QG", Panels.slotPanel, "hq") end },
	{ "predio_fazenda", function() Panels.open("slot", "Fazenda", Panels.slotPanel, "farm1") end },
	-- telas dos prédios: cartão de melhoria (rolado), terreno vazio, nível máximo, quartel, hospital e inglês/espanhol
	{ "predio_qg_baixo", function()
		Panels.open("slot", "QG", Panels.slotPanel, "hq")
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 330)
			end
		end
	end },
	{ "predio_fazenda_baixo", function()
		Panels.open("slot", "Fazenda", Panels.slotPanel, "farm1")
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 330)
			end
		end
	end },
	{ "predio_vazio", function()
		s.b.embassy = { lvl = 0, acc = 0 }
		push()
		Panels.open("slot", "Embaixada", Panels.slotPanel, "embassy")
	end },
	{ "predio_max", function()
		s._farm2 = s.b.farm2
		s.b.farm2 = { lvl = 25, acc = 1200, at = s.b.farm1.at }
		push()
		Panels.open("slot", "Fazenda", Panels.slotPanel, "farm2")
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 200)
			end
		end
	end, function()
		s.b.farm2 = s._farm2
		s._farm2 = nil
		push()
	end },
	{ "predio_quartel", function() Panels.open("slot", "Quartel", Panels.slotPanel, "barracks") end },
	{ "predio_hospital", function()
		s.b.hospital = s.b.hospital or { lvl = 0, acc = 0 }
		s.b.hospital.lvl = math.max(s.b.hospital.lvl, 4)
		push()
		Panels.open("slot", "Hospital", Panels.slotPanel, "hospital")
	end },
	{ "en_predio", function()
		require(scripts["Client/Lang"]).set("en")
		Panels.open("slot", "Fazenda", Panels.slotPanel, "farm1")
	end, function()
		require(scripts["Client/Lang"]).set("pt")
	end },
	{ "es_predio_baixo", function()
		require(scripts["Client/Lang"]).set("es")
		Panels.open("slot", "QG", Panels.slotPanel, "hq")
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 330)
			end
		end
	end, function()
		require(scripts["Client/Lang"]).set("pt")
	end },
	{ "linha_tempo", function()
		Panels.open("timeline", "Linha do Tempo", Panels.timelinePanel)
		Panels.cur.st.era = 2
		Panels.cur.st.open = { [2] = true }
		Panels.refresh()
	end },
	{ "territorio", function()
		local Net = require(scripts["Client/Net"])
		if not G.realAlly(s) then
			Net.ally("create", { tag = "ACO", name = "Brigada de Aço" })
		end
		local h, now = s.world.home, G.now()
		s.b.hq.lvl = math.max(s.b.hq.lvl, Data.FLAG_HQ)
		G.setFlags(s, {
			{ id = "ACO:1", tag = "ACO", x = h.x + 2, y = h.y + 1, at = now - 86400, exp = now + 5 * 86400, by = "Oficial" },
			{ id = "BRA:1", tag = "BRA", x = h.x + 16, y = h.y - 3, at = now - 3600, exp = now + 6 * 86400, by = "Marechal_BR" },
		})
		push()
		Panels.open("tile", "Mapa-múndi", Panels.tilePanel, h.x + 2, h.y + 1)
	end },
	{ "territorio_livre", function()
		local Net = require(scripts["Client/Net"])
		if not G.realAlly(s) then
			Net.ally("create", { tag = "ACO", name = "Brigada de Aço" })
		end
		local h, now = s.world.home, G.now()
		s.b.hq.lvl = math.max(s.b.hq.lvl, Data.FLAG_HQ)
		s.res.steel, s.res.oil = math.max(s.res.steel, 60000), math.max(s.res.oil, 30000)
		G.setFlags(s, {
			{ id = "BRA:1", tag = "BRA", x = h.x + 30, y = h.y - 3, at = now - 3600, exp = now + 6 * 86400, by = "Marechal_BR" },
		})
		push()
		for d = 8, 30 do
			if G.walkable(s.world.seed, h.x + d, h.y + 2) and G.flagCheck(G.flagList(s), "ACO", h.x + d, h.y + 2, 10, s.world.seed, now) == nil then
				Panels.open("tile", "Mapa-múndi", Panels.tilePanel, h.x + d, h.y + 2)
				break
			end
		end
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 160)
			end
		end
	end },
	{ "territorio_quadro", function()
		local Net = require(scripts["Client/Net"])
		if not G.realAlly(s) then
			Net.ally("create", { tag = "ACO", name = "Brigada de Aço" })
		end
		local h, now = s.world.home, G.now()
		G.setFlags(s, {
			{ id = "ACO:1", tag = "ACO", x = h.x + 2, y = h.y + 1, at = now - 86400, exp = now + 5 * 86400, by = "Oficial" },
			{ id = "ACO:2", tag = "ACO", x = h.x + 14, y = h.y + 6, at = now - 3600, exp = now + 6 * 86400 + 7200, by = s.name },
			{ id = "BRA:1", tag = "BRA", x = h.x + 40, y = h.y - 3, at = now - 3600, exp = now + 6 * 86400, by = "Marechal_BR" },
		})
		push()
		require(scripts["Client/UI/Flags"]).open()
	end },
	{ "tesouro", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, Data.DIG_HQ)
		local d = G.digState(s)
		d.maps, d.site = 3, nil
		G.act(s, "digOpen")
		d.site.tier = 2
		d.site.start = G.now() - 20
		d.site.arrive = G.now() - 5
		d.site.done = G.now() + 30
		d.last = { tier = 1, label = "8.000 Comida", ic = "🌾", rew = { food = 8000 }, at = G.now() - 3600 }
		push()
		require(scripts["Client/UI/Treasure"]).open()
	end },
	{ "tesouro_baú", function()
		require(scripts["Client/UI/Treasure"]).reveal(Hud.root, 3, "💎", "400 Diamantes")
	end },
	{ "guerra_nacoes", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, Data.NW_HQ)
		s.nation = "br"
		local d = G.nwState(s)
		d.pts = 3480
		d.chests = { ["1"] = true }
		d.last = { week = G.weekNum() - 1, pts = 2150, nation = "br" }
		d.claimed = -1
		push()
		require(scripts["Client/UI/NationWar"]).open()
	end },
	{ "guerra_nacoes_baus", function()
		s.nation = "br"
		s.b.hq.lvl = math.max(s.b.hq.lvl, Data.NW_HQ)
		local d = G.nwState(s)
		d.pts, d.chests = 3480, { ["1"] = true }
		push()
		require(scripts["Client/UI/NationWar"]).open()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 250)
			end
		end
	end },
	{ "forja", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, Data.FORGE_HQ)
		s.gear["trench:head"], s.gear["trench:body"], s.gear["armor:feet"], s.gear["artillery:badge"], s.gear["logistics:head"] = 3, 1, 2, 1, 1
		s.scrap = 46
		s.res.steel, s.res.gold = math.max(s.res.steel, 20000), math.max(s.res.gold, 3000)
		push()
		require(scripts["Client/UI/Forge"]).open()
		Panels.cur.st.pick = "armor:feet"
		Panels.refresh()
	end },
	{ "forja_bigorna", function()
		require(scripts["Client/UI/Forge"]).anvil(Hud.root, "armor", "feet")
	end },
	{ "monumento", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, Data.MONU_HQ)
		s.res.food, s.res.steel = math.max(s.res.food, 100000), math.max(s.res.steel, 100000)
		local d = G.monuState(s)
		d.n, d.today, d.got = 4, 2, { ["1"] = true }
		s._monu = { week = G.weekNum(), n = 1870 }
		push()
		require(scripts["Client/UI/Monument"]).open()
	end },
	{ "monumento_completo", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, Data.MONU_HQ)
		local d = G.monuState(s)
		d.n, d.today = 6, 5
		s._monu = { week = G.weekNum(), n = 6420 }
		push()
		require(scripts["Client/UI/Monument"]).open()
	end },
	{ "monumento_etapa", function()
		require(scripts["Client/UI/Monument"]).unveil(Hud.root, 3)
	end },
	{ "bonus_guerra", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, 9)
		s.bought.fund_war = 1
		s.fund = { ["1"] = true }
		push()
		Panels.open("shop", "Loja", require(scripts["Client/UI/Shop"]).shopPanel, "pass")
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 100)
			end
		end
	end },
	{ "antiaerea", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, Data.FLAK_HQ)
		local d = G.flakState(s)
		d.n, d.best = 1, 8
		s.stats.flak = 23
		push()
		require(scripts["Client/UI/Antiair"]).open()
	end },
	{ "natal", function()
		Panels.open("xmas", "Trégua de Natal", Panels.xmasPanel)
	end },
	{ "natal_treno", function()
		local G = require(scripts["Shared/Game"])
		local keep = G.now
		G.now = function()
			return 1797768000 + 30
		end
		Panels.open("xmas", "Trégua de Natal", Panels.xmasPanel)
		G.now = keep
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 250)
			end
		end
	end },
	{ "circuito_dia", function()
		local G = require(scripts["Shared/Game"])
		s.b.hq.lvl = 12
		s.circuit = nil
		local d = G.circuitState(s)
		G[d.picks[1] .. "State"](s).used = 1
		d.streak, d.lastDay, d.total = 5, G.dayNum() - 1, 9
		push()
		require(scripts["Client/UI/Circuit"]).open()
	end },
	{ "circuito_pronto", function()
		local G = require(scripts["Shared/Game"])
		s.b.hq.lvl = 12
		local d = G.circuitState(s)
		for _, id in d.picks do
			G[id .. "State"](s).used = 1
		end
		push()
		require(scripts["Client/UI/Circuit"]).open()
		for _, x in Hud.root:GetDescendants() do
			if rawget(x, "_c") == "ScrollingFrame" and x.Parent and x.Parent.Name == "Sheet" then
				x.CanvasPosition = Vector2.new(0, 200)
			end
		end
	end },
	{ "advento", function()
		local G = require(scripts["Shared/Game"])
		local keep = G.now
		G.now = function()
			return 1797768000 + 30
		end
		local d = G.adventState(s)
		for _, n in { 1, 2, 3, 4, 6, 7, 8, 10, 11, 12, 13, 15, 16, 17, 18, 19 } do
			d.open[tostring(n)] = true
		end
		push()
		require(scripts["Client/UI/Advent"]).open()
		G.now = keep
	end },
	{ "advento_baixo", function()
		local G = require(scripts["Shared/Game"])
		local keep = G.now
		G.now = function()
			return 1797768000 + 30
		end
		push()
		require(scripts["Client/UI/Advent"]).open()
		G.now = keep
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 300)
			end
		end
	end },
	{ "neve_guerra", function()
		local G = require(scripts["Shared/Game"])
		local keep = G.now
		G.now = function()
			return 1797768000 + 30
		end
		s.b.hq.lvl = 12
		local d = G.snowballState(s)
		d.wins, d.games = 3, 4
		d.med["1"] = true
		d.match = { rival = 2, me = 2, foe = 1, rounds = { {}, {}, {} } }
		push()
		require(scripts["Client/UI/Snowball"]).open()
		G.now = keep
	end },
	{ "neve_inicio", function()
		local G = require(scripts["Shared/Game"])
		local keep = G.now
		G.now = function()
			return 1797768000 + 30
		end
		s.b.hq.lvl = 12
		local d = G.snowballState(s)
		d.wins, d.games = 6, 7
		d.med["1"], d.med["2"] = true, true
		d.match = nil
		d.last = { rival = 2, me = 3, foe = 1, win = true }
		push()
		require(scripts["Client/UI/Snowball"]).open()
		G.now = keep
	end },
	{ "neve_boneco", function()
		local G = require(scripts["Shared/Game"])
		local keep = G.now
		G.now = function()
			return 1797768000 + 30
		end
		s.b.hq.lvl = 12
		local d = G.snowState(s)
		d.stage, d.prog, d.used = 5, 2, 1
		local CI = G.Circuit
		for k = 1, 3 do
			local g = CI.GAMES[k]
			G[g.id .. "State"](s).used = 1
		end
		push()
		require(scripts["Client/UI/Snow"]).open()
		G.now = keep
	end },
	{ "neve_lista", function()
		local G = require(scripts["Shared/Game"])
		local keep = G.now
		G.now = function()
			return 1797768000 + 30
		end
		require(scripts["Client/UI/Snow"]).open()
		G.now = keep
		for _, x in Hud.root:GetDescendants() do
			if rawget(x, "_c") == "ScrollingFrame" and x.Parent and x.Parent.Name == "Sheet" then
				x.CanvasPosition = Vector2.new(0, 300)
			end
		end
	end },
	{ "transferencia", function()
		s.items.tpr = 2
		push()
		local h = s.world.home
		local G = require(scripts["Shared/Game"])
		for d = 5, 30 do
			if G.relocateCheck(s, h.x + d, h.y) == nil then
				Panels.open("tile", "Mapa-múndi", Panels.tilePanel, h.x + d, h.y)
				for _, x in Hud.root:GetDescendants() do
					if rawget(x, "_c") == "ScrollingFrame" and x.Parent and x.Parent.Name == "Sheet" then
						x.CanvasPosition = Vector2.new(0, 330)
					end
				end
				return
			end
		end
	end },
	{ "espacial", function()
		s.b.hq.lvl = 12
		s.space.stage = 2
		s.res.steel, s.res.oil, s.res.gold = 90000, 30000, 9000
		push()
		Panels.open("space", "Corrida Espacial", Panels.spacePanel)
	end },
	{ "ponte_aerea", function()
		s.b.hq.lvl = 9
		s.airdrop.list = { { id = 4, spot = 2, at = 0 }, { id = 5, spot = 6, at = 0 } }
		s.airdrop.n = 12
		push()
		Panels.open("airdrop", "Ponte Aérea", Panels.airdropPanel, 4)
	end },
	{ "codigo", function()
		s.b.hq.lvl = 6
		Panels.open("quests", "Missões", require(scripts["Client/UI/Missions"]).questsPanel, "cipher")
		Panels.cur.st.rot = 4
		Panels.refresh()
	end },
	{ "codigo_certo", function()
		s.b.hq.lvl = 6
		local G = require(scripts["Shared/Game"])
		local _, sh = G.cipherOf(G.dayNum())
		Panels.open("quests", "Missões", require(scripts["Client/UI/Missions"]).questsPanel, "cipher")
		Panels.cur.st.rot = (26 - sh) % 26
		Panels.refresh()
	end },
	{ "porto", function()
		s.b.hq.lvl = 8
		local G = require(scripts["Shared/Game"])
		s.convoy.ships[2] = { route = "murmansk", start = G.now(), done = G.now() + 7200, esc = true }
		s.convoy.ships[3] = { route = "recife", start = G.now() - 9e4, done = G.now() - 10, esc = false }
		push()
		Panels.open("convoy", "Porto dos Comboios", Panels.convoyPanel)
	end },
	{ "vilarejos", function()
		s.b.hq.lvl = 8
		local G = require(scripts["Shared/Game"])
		local list = G.villageList(s)
		s.vil.freed[tostring(list[1].id)] = true
		s.vil.freed[tostring(list[3].id)] = true
		s.vil.trip = { id = list[2].id, x = list[2].x, y = list[2].y, start = G.now() - 30, arrive = G.now() + 45, back = G.now() + 120 }
		push()
		Panels.open("villages", "Vilarejos", Panels.villageList)
	end },
	{ "vilarejo", function()
		s.b.hq.lvl = 8
		s.res.oil = 50000
		local G = require(scripts["Shared/Game"])
		local list = G.villageList(s)
		local v
		for _, x in list do
			if x.name == "Montese" then
				v = x
			end
		end
		push()
		Panels.open("village", "Vilarejo", Panels.villagePanel, (v or list[1]).id)
	end },
	{ "tiro", function()
		s.b.hq.lvl = 6
		local G = require(scripts["Shared/Game"])
		local d1 = G.rangeTarget(s, 1)
		s.range = { day = G.dayNum(), shots = { { angle = 45, power = 33, x = d1 - 6.4, dist = d1, miss = 6.4, pts = 2 } } }
		push()
		Panels.open("quests", "Missões", require(scripts["Client/UI/Missions"]).questsPanel, "range")
	end },
	{ "bem_vindo", function()
		s.b.hq.lvl = 7
		local G = require(scripts["Shared/Game"])
		s.away = { sec = 5 * 3600 + 12 * 60, at = G.now() }
		s.airdrop.list = { { id = 1, spot = 1, at = 0 }, { id = 2, spot = 3, at = 0 } }
		s.unread = 3
		push()
		Panels.open("welcome", "Bem-vindo de volta", Panels.welcomePanel)
	end },
	{ "morse", function()
		s.b.hq.lvl = 6
		local G = require(scripts["Shared/Game"])
		local w = G.morseWord().w
		Panels.open("quests", "Missões", require(scripts["Client/UI/Missions"]).questsPanel, "morse")
		-- duas letras já digitadas e a terceira pela metade
		local Mi = require(scripts["Client/UI/Missions"])
		if Mi._tele then
			Mi._tele(w)
		end
		Panels.refresh()
	end },
	{ "minas", function()
		s.b.hq.lvl = 6
		local G = require(scripts["Shared/Game"])
		local U = require(scripts["Shared/Util"])
		G.act(s, "minesNew")
		s._mines = G.minesLay(2 * 9 + 4, U.rng(11))
		G.act(s, "minesOpen", { i = 2 * 9 + 4 })
		-- abre mais algumas casas seguras
		local opened = 0
		for i = 1, 54 do
			if opened < 3 and string.sub(s._mines, i, i) == "0" and string.sub(s.mines.grid, i, i) == "." then
				G.act(s, "minesOpen", { i = i })
				opened += 1
			end
		end
		local Mi = require(scripts["Client/UI/Missions"])
		push()
		Panels.open("quests", "Missões", Mi.questsPanel, "mines")
		if Mi._flagMines then
			local n = 0
			for i = 54, 1, -1 do
				if n < 2 and string.sub(s._mines, i, i) == "1" then
					Mi._flagMines(i)
					n += 1
				end
			end
		end
		Panels.refresh()
	end },
	{ "minas_boom", function()
		s.b.hq.lvl = 6
		local G = require(scripts["Shared/Game"])
		local U = require(scripts["Shared/Util"])
		s.mines = { day = 0, n = 0, state = "idle", grid = "", won = 3 }
		G.act(s, "minesNew")
		s._mines = G.minesLay(1, U.rng(5))
		G.act(s, "minesOpen", { i = 1 })
		for i = 1, 54 do
			if string.sub(s._mines, i, i) == "1" then
				G.act(s, "minesOpen", { i = i })
				break
			end
		end
		push()
		Panels.open("quests", "Missões", require(scripts["Client/UI/Missions"]).questsPanel, "mines")
	end },
	{ "chat_reino", function()
		s.b.hq.lvl = 6
		push()
		local Chat = require(scripts["Client/UI/Chat"])
		Chat.fetch()
		Panels.open("kchat", "Chat do Reino", Chat.panel)
	end },
	{ "muralha", function()
		s.b.hq.lvl = 8
		s.atw = { top = 13, day = 0, lost = 0 }
		local G = require(scripts["Shared/Game"])
		s.atw.day = G.dayNum()
		s.atw.lost = 2
		push()
		Panels.open("atw", "Muralha do Atlântico", require(scripts["Client/UI/Atw"]).panel)
	end },
	{ "predio_defesa", function() Panels.open("slot", "Fortificações", Panels.slotPanel, "defense") end },
	{ "guarnicao", function()
		local G = require(scripts["Shared/Game"])
		for i, id in { "zhukov", "patton", "montgomery", "degaulle", "konev" } do
			if Data.heroById(id) and not G.heroData(s, id) then
				local h = G.newHero(id)
				h.lvl = 30 - i * 4
				h.stars = i % 3
				table.insert(s.heroes, h)
			end
		end
		s.guard = "patton"
		table.insert(s.marches, { id = 991, hero = "zhukov", troops = { inf1 = 10 }, type = "gather", tx = 1, ty = 1, phase = "out", start = G.now() - 5, arrive = G.now() + 500, travel = 505, load = {}, wounded = {} })
		push()
		Panels.open("guard", "Comandante da Guarnição", require(scripts["Client/UI/Guard"]).panel)
	end },
	{ "selos", function()
		-- os selos de nível ficam em BillboardGuis no 3D; aqui são copiados para a tela só para conferir o visual
		local box = Instance.new("Frame")
		box.Name = "Selos"
		box.Position = UDim2.fromOffset(300, 120)
		box.Size = UDim2.fromOffset(260, 120)
		box.BackgroundColor3 = Color3.fromHex("#7fa84a")
		box.Parent = Hud.root
		local n = 0
		local all = {}
		for _, d in game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):GetDescendants() do
			table.insert(all, d)
		end
		for _, d in all do
			if d:IsA("BillboardGui") and string.sub(d.Name, 1, 3) == "Lv_" and n < 6 then
				local f
				for _, c in d:GetChildren() do
					if c:IsA("Frame") then
						f = c
					end
				end
				if f then
					local holder = Instance.new("Frame")
					holder.BackgroundTransparency = 1
					holder.Size = d.Size
					holder.Position = UDim2.fromOffset(10 + (n % 3) * 80, 14 + math.floor(n / 3) * 50)
					holder.Parent = box
					f.Parent = holder
					n += 1
				end
			end
		end
		if n == 0 then
			local bb = 0
			for _, d in all do
				if d:IsA("BillboardGui") then
					bb += 1
				end
			end
			print("SELOS: nenhum selo; descendentes", #all, "billboards", bb)
		end
	end },
	{ "bandeiras", function()
		local Flag = require(scripts["Client/Flag"])
		push()
		Panels.open("bandeiras", "Bandeiras", function(c)
			local row = Instance.new("Frame")
			row.BackgroundTransparency = 1
			row.Size = UDim2.new(1, 0, 0, 110)
			row.Parent = c
			local lay = Instance.new("UIListLayout")
			lay.FillDirection = Enum.FillDirection.Horizontal
			lay.Padding = UDim.new(0, 10)
			lay.Parent = row
			for _, nid in { "br", "us", "su", "uk", "fr" } do
				Flag.icon(row, nid, 150, 100)
			end
			local row2 = Instance.new("Frame")
			row2.BackgroundTransparency = 1
			row2.Size = UDim2.new(1, 0, 0, 40)
			row2.Parent = c
			local lay2 = Instance.new("UIListLayout")
			lay2.FillDirection = Enum.FillDirection.Horizontal
			lay2.Padding = UDim.new(0, 10)
			lay2.Parent = row2
			for _, nid in { "br", "us", "su", "uk", "fr" } do
				Flag.icon(row2, nid, 52, 34)
			end
		end)
		frames(2)
	end },
	{ "reino", function()
		H.toggleView()
		frames(2)
		for _, o in s.world.objs do
			if o.k == "fort" and o.fid == "fortL" then
				o.owner = "you"
			end
		end
		require(scripts["Client/UI/Overview"]).open(Hud.root, s, function() end)
		frames(3)
		H.toggleView()
	end },
	{ "titulos", function()
		local G = require(scripts["Shared/Game"])
		s.b.hq.lvl = 10
		s.res.gold = 26000
		local now = G.now()
		s.bonds = { seq = 3, earned = 4200, list = {
			{ id = 2, kind = "b7", amt = 8000, rate = 0.5, start = now - 3 * 86400, done = now + 4 * 86400 },
			{ id = 3, kind = "b1", amt = 2000, rate = 0.05, start = now - 86400 - 60, done = now - 60 },
		} }
		push()
		Panels.open("bonds", "Títulos de Guerra", require(scripts["Client/UI/Bonds"]).panel)
	end },
	{ "titulos_lista", function()
		local G = require(scripts["Shared/Game"])
		s.b.hq.lvl = 10
		s.res.gold = 26000
		local now = G.now()
		s.bonds = { seq = 3, earned = 4200, list = {
			{ id = 2, kind = "b7", amt = 8000, rate = 0.5, start = now - 3 * 86400, done = now + 4 * 86400 },
			{ id = 3, kind = "b1", amt = 2000, rate = 0.05, start = now - 86400 - 60, done = now - 60 },
		} }
		push()
		Panels.open("bonds", "Títulos de Guerra", require(scripts["Client/UI/Bonds"]).panel)
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 230)
			end
		end
	end },
	{ "cronica", function()
		local G = require(scripts["Shared/Game"])
		local now = G.now()
		s.b.hq.lvl = 10
		local g = G.chronNew(now - 7 * 86400)
		g.prog = 100000
		G.chronAdvance(g, now - 6 * 86400)
		G.chronAdvance(g, now - 6 * 86400 + 3 * 86400)
		g.prog = 377
		g.start = now - 30 * 3600
		s._chron = g
		s.chronMy = { key = G.chronKey(g), n = 42 }
		push()
		Panels.open("chron", "Crônica da Guerra", require(scripts["Client/UI/Chron"]).panel)
	end },
	{ "cronica_premios", function()
		local G = require(scripts["Shared/Game"])
		local now = G.now()
		s.b.hq.lvl = 10
		local g = G.chronNew(now - 7 * 86400)
		g.prog = 100000
		G.chronAdvance(g, now - 6 * 86400)
		G.chronAdvance(g, now - 6 * 86400 + 3 * 86400)
		g.prog = 377
		g.start = now - 30 * 3600
		s._chron = g
		s.chronMy = { key = G.chronKey(g), n = 42 }
		push()
		Panels.open("chron", "Crônica da Guerra", require(scripts["Client/UI/Chron"]).panel)
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 260)
			end
		end
	end },
	{ "convocacao", function()
		s.gems = 2480
		push()
		Panels.open("recruit", "Recrutar comandantes", Panels.recruitPanel)
	end },
	{ "convocacao_10", function()
		local G = require(scripts["Shared/Game"])
		s.gems = 4000
		push()
		Panels.open("recruit", "Recrutar comandantes", Panels.recruitPanel)
		local list = {}
		for i, id in { G.featHero(), "konev", "patton", "haig", "foch", "joffre", "bradley", "pershing", "brusilov", "montgomery" } do
			table.insert(list, { hero = id, dup = i % 3 == 0, medals = 20, feat = i == 1 })
		end
		Panels.cur.st.featLast = list
		Panels.refresh()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 200)
			end
		end
	end },
	{ "gabinete", function()
		local names = { "Kowalski", "Marechal_BR", "Ivanova", "Dubois", "Schmidt", "Tanaka", "Rossi" }
		local list = {}
		for i, n in names do
			table.insert(list, { uid = 1000 + i, name = n, tag = i % 3 == 0 and "BRA" or (i % 3 == 1 and "FRN" or ""), power = math.floor(2.4e6 / i) })
		end
		table.insert(list, 3, { uid = s.uid, name = s.name, tag = "ACO", power = 1.1e6 })
		s.rank = { list = list, me = 3 }
		local now = os.time()
		s._titles = { marshal = { uid = s.uid, name = s.name, tag = "ACO" }, list = {
			guerra = { uid = 1001, name = "Kowalski", exp = now + 20 * 3600, at = now - 4 * 3600 },
			industria = { uid = 1003, name = "Ivanova", exp = now + 3 * 3600, at = now - 600 },
		} }
		push()
		Panels.open("titles", "Gabinete do Marechal", require(scripts["Client/UI/Titles"]).panel)
		Panels.cur.st.pick = "defesa"
		Panels.refresh()
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 300)
			end
		end
	end },
	{ "gabinete_ministro", function()
		s.uid = 4242
		local now = os.time()
		s._titles = { marshal = { uid = 1002, name = "Marechal_BR", tag = "BRA" }, list = {
			guerra = { uid = 1001, name = "Kowalski", exp = now + 20 * 3600, at = now - 4 * 3600 },
			transportes = { uid = s.uid, name = s.name, exp = now + 15 * 3600, at = now - 9 * 3600 },
		} }
		push()
		Panels.open("titles", "Gabinete do Marechal", require(scripts["Client/UI/Titles"]).panel)
	end },
	{ "nomeacao", function()
		require(scripts["Client/UI/Titles"]).ceremony(Hud.root, "guerra", "Marechal_BR")
	end },
	{ "codigos", function()
		local G = require(scripts["Shared/Game"])
		local bk = G.codeBook(s)
		bk.used.BEMVINDO7X = G.now() - 86400 * 3
		bk.used.TRINCHEIRA = G.now() - 3600
		push()
		Panels.open("codes", "Códigos de Resgate", require(scripts["Client/UI/Codes"]).panel)
		Panels.cur.st.code = "dia-d 1944"
		Panels.refresh()
	end },
	{ "perfil_codigos", function()
		push()
		Panels.open("profile", "Perfil", Panels.profilePanel)
	end },
	{ "perfil_emblemas", function()
		s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
		s.stats.forts, s.stats.bossKills = 2, 1
		push()
		Panels.open("profile", "Perfil", Panels.profilePanel)
		for _, d in Hud.root:GetDescendants() do
			if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
				d.CanvasPosition = Vector2.new(0, 290)
			end
		end
	end },
	{ "novos_recursos", function()
		s.b.hq.lvl = 2
		push()
		Panels.open("unlocks", "Novos recursos", Panels.unlockPanel, 2)
	end },
	{ "novos_recursos_5", function()
		s.b.hq.lvl = 5
		push()
		Panels.open("unlocks", "Novos recursos", Panels.unlockPanel, 5)
	end },
	{ "data_historica", function()
		local G = require(scripts["Shared/Game"])
		local t = os.time({ year = 2027, month = 2, day = 21, hour = 12 })
		G.now = function()
			return t
		end
		Panels.open("hist", "Data Histórica", Panels.histPanel)
	end },
	{ "desfile", function()
		Panels.open("parade", "Desfile Militar", Panels.paradePanel)
	end },
	{ "reliquia_nova", function()
		Panels.relicReveal("cherami")
	end },
	{ "revelacao", function()
		for _, h in Data.HEROES do
			if h.rarity == 3 and not h.vipOnly then
				local d = task.delay
				task.delay = function(_, f, ...)
					return task.spawn(f, ...)
				end
				Panels.reveal(h.id, false)
				task.delay = d
				break
			end
		end
	end },
}
-- eventos especiais: sábado 18:35 (UTC), quando a chuva, o dirigível e o festival estão abertos juntos
do
	local G = require(scripts["Shared/Game"])
	local E = require(scripts["Shared/EvData"])
	local Specials = require(scripts["Client/UI/Specials"])
	local keepNow = G.now
	local function evTime()
		local _, _, fs = E.festWin(keepNow() + 7 * 86400)
		local t = fs + 86400 + 18 * 3600 + 35 * 60
		G.now = function()
			return t
		end
		s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
		s.nation = s.nation or "br"
		return t
	end
	local Lang = require(scripts["Client/Lang"])
	local function restore()
		Lang.set("pt")
		G.now = keepNow
		push()
		frames(2)
	end
	local function rainSetup(t)
		G.tick(s)
		local d = G.rainState(s)
		for i, c in d.list do
			c.at = t - 60
			c.tier = i == 1 and 3 or (i <= 3 and 2 or 1)
		end
		if d.list[2] then
			d.list[2].go = { start = t - 10, arrive = t + 25 }
		end
		d.n, d.total = 5, 31
		d.last = { tier = 2, ic = "🥈", label = "+25 Diamantes" }
	end
	local function festSetup()
		local f = G.festState(s)
		f.pts, f.dayPts = 1980, 1180
		f.got = { t1 = true }
		f.used = 6
		f.free = -1
		f.day = G.dayNum()
	end
	local function zepSetup(t)
		local z = G.zepState(s)
		z.dmg, z.shots = 7400, 4
		z.last = t - 20
		G.setZep(s, { w = z.w, total = 41250, hp = 66000, down = false, pl = 6, me = 2, top = {
			{ n = "Capitã Rocha", d = 9100 }, { n = s.name or "Você", d = 7400 }, { n = "Sargento Lima", d = 6800 },
			{ n = "Major Teixeira", d = 6200 }, { n = "Tenente Alves", d = 5900 }, { n = "Cabo Nunes", d = 5850 } } })
	end
	for _, sc in {
		{ "eventos_hud", function()
			local t = evTime()
			rainSetup(t)
			festSetup()
			zepSetup(t)
			push()
			frames(2)
			clean(true)
		end },
		{ "chuva_painel", function()
			rainSetup(evTime())
			push()
			Hud.handlers.srain()
		end },
		{ "festival_painel", function()
			evTime()
			festSetup()
			push()
			Hud.handlers.fest()
		end },
		{ "dirigivel_painel", function()
			zepSetup(evTime())
			push()
			Hud.handlers.zep()
		end },
		{ "dirigivel_ranking", function()
			zepSetup(evTime())
			push()
			Hud.handlers.zep()
			for _, d in Hud.root:GetDescendants() do
				if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
					d.CanvasPosition = Vector2.new(0, 330)
				end
			end
		end },
		{ "en_chuva", function()
			rainSetup(evTime())
			push()
			Lang.set("en")
			Hud.handlers.srain()
		end },
		{ "en_festival", function()
			evTime()
			festSetup()
			push()
			Lang.set("en")
			Hud.handlers.fest()
		end },
		{ "es_dirigivel", function()
			zepSetup(evTime())
			push()
			Lang.set("es")
			Hud.handlers.zep()
		end },
		{ "pombo_painel", function()
			local _, _, ps = G.pigeonWin(keepNow() + G.Pigeon.EVERY)
			G.now = function()
				return ps + 30
			end
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			push()
			Hud.handlers.pigeon()
		end },
		{ "pombo_carta", function()
			local _, _, ps = G.pigeonWin(keepNow() + G.Pigeon.EVERY)
			G.now = function()
				return ps + 30
			end
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			G.act(s, "pigeonCatch", {})
			push()
			Hud.handlers.pigeon()
		end },
		{ "labirinto", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.mazeState(s)
			d.f, d.sta, d.doors = 7, 62, { "fight", "chest", "shrine" }
			d.buf = { atk = 0.12, def = 0.06, hp = 0 }
			push()
			Hud.handlers.maze()
		end },
		{ "labirinto_chefe", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.mazeState(s)
			d.f, d.sta, d.doors = 10, 28, { "boss" }
			push()
			Hud.handlers.maze()
		end },
		{ "reveillon", function()
			G.now = function()
				return 1798718400
			end
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			G.nyState(s).n = 5
			G.nyState(s).total = 23
			G.nyState(s).got["1"] = true
			push()
			Hud.handlers.newyear()
		end },
		{ "album", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.albumState(s)
			d.have = { t1 = 2, t2 = 1, t3 = 1, t5 = 1, t6 = 3, t8 = 1, a1 = 1, n3 = 1, l5 = 1 }
			d.pts = 34
			push()
			Hud.handlers.album()
		end },
		{ "album_pacote", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.albumState(s)
			d.next = 0
			push()
			Hud.handlers.album()
			-- abre o pacote grátis (sorteio no servidor do teste)
			math.randomseed(7)
			for _, d2 in Hud.root:GetDescendants() do
				if d2:IsA("TextButton") and string.find(d2.Text, "Pacote grátis", 1, true) then
					d2.Activated:Fire()
				end
			end
		end },
		{ "futebol", function()
			G.now = function()
				return 1797768000
			end
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.truceState(s)
			d.n, d.goals, d.wins = 1, 11, 1
			d.got["1"] = true
			d.last = { you = 3, foe = 2, out = "win" }
			push()
			Hud.handlers.truce()
		end },
		{ "futebol_chute", function()
			G.now = function()
				return 1797768000
			end
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.truceState(s)
			d.n = 1
			d.m = { r = 3, ph = "shoot", you = 1, foe = 1, saves = 1, hist = { 1, 1, 0 }, tell = 1,
				log = { { k = "s", d = 1, o = 2, g = true }, { k = "d", d = 3, o = 3, g = false }, { k = "s", d = 2, o = 2, g = false }, { k = "d", d = 1, o = 2, g = true } } }
			push()
			require(scripts["Client/UI/Truce"]).match()
		end },
		{ "futebol_defesa", function()
			G.now = function()
				return 1797768000
			end
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.truceState(s)
			d.n = 1
			d.m = { r = 2, ph = "save", you = 1, foe = 0, saves = 1, hist = { 1, 0, 0 }, tell = 3,
				log = { { k = "s", d = 1, o = 2, g = true }, { k = "d", d = 3, o = 3, g = false }, { k = "s", d = 1, o = 3, g = true } } }
			push()
			require(scripts["Client/UI/Truce"]).match()
		end },
		{ "futebol_final", function()
			G.now = function()
				return 1797768000
			end
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.truceState(s)
			d.n = 1
			d.m = { r = 5, ph = "save", you = 4, foe = 2, saves = 3, hist = { 2, 1, 1 }, tell = 2, log = {} }
			push()
			local TU = require(scripts["Client/UI/Truce"])
			TU.match()
			-- último lance: o servidor do teste resolve e a tela mostra o placar final
			math.randomseed(3)
			local keepDelay = task.delay
			task.delay = function(_, f, ...)
				return task.spawn(f, ...)
			end
			for _, b in Hud.root:GetDescendants() do
				if b:IsA("TextButton") and b.Name == "Canto2" then
					b.MouseButton1Click:Fire()
					break
				end
			end
			task.delay = keepDelay
		end },
		{ "pescaria", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 7)
			local d = G.fishState(s)
			d.bait, d.total = 4, 23
			d.caught = { sardinha = 6, camarao = 4, caranguejo = 3, bota = 2, baiacu = 2, lula = 1, polvo = 1, garrafa = 1 }
			d.best = { sardinha = 0.21, camarao = 0.08, caranguejo = 1.1, bota = 1.2, baiacu = 1.3, lula = 2.4, polvo = 6.5, garrafa = 0.6 }
			d.got["1"] = true
			push()
			Hud.handlers.fishing()
		end },
		{ "pescaria_peixe", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 7)
			push()
			local keepDelay = task.delay
			task.delay = function(t, f, ...)
				-- só os atrasos da animação (o de fechar sozinho fica de fora)
				if t < 3 then
					return task.spawn(f, ...)
				end
				return nil
			end
			require(scripts["Client/UI/Fishing"]).catchReveal({ id = "polvo", kg = 7.35, rew = { gems = 15 }, new = true })
			task.delay = keepDelay
		end },
		{ "rali", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 7)
			local d = G.rallyState(s)
			d.st, d.t, d.used = 3, 131.4, 1
			d.log = { { p = 2, h = 24, inc = 0 }, { p = 1, h = 75.2, inc = 2 }, { p = 3, h = 24, inc = 0 } }
			d.car = { eng = 2, tire = 1, body = 0 }
			d.runs, d.best, d.bestMedal = 1, 372.5, 2
			d.got["1"] = true
			push()
			Hud.handlers.rally()
		end },
		{ "rali_etapa", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 7)
			push()
			local keepDelay = task.delay
			task.delay = function(t, f, ...)
				if t < 3 then
					return task.spawn(f, ...)
				end
				return nil
			end
			require(scripts["Client/UI/Rally"]).stageReveal({ i = 2, pace = 3, hrs = 78.5, inc = 2, risk = 0.85, rew = { gold = 840, food = 1400 }, total = 102.5 })
			task.delay = keepDelay
		end },
		{ "rali_baixo", function()
			local ov = Hud.root:FindFirstChild("Rali")
			if ov then
				ov:Destroy()
			end
			Hud.handlers.rally()
			for _, d in Hud.root:GetDescendants() do
				if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
					d.CanvasPosition = Vector2.new(0, 330)
				end
			end
		end },
		{ "rali_garagem", function()
			local ov = Hud.root:FindFirstChild("Rali")
			if ov then
				ov:Destroy()
			end
			Hud.handlers.rally()
			for _, d in Hud.root:GetDescendants() do
				if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
					d.CanvasPosition = Vector2.new(0, 700)
				end
			end
		end },
		{ "rali_paris", function()
			local ov = Hud.root:FindFirstChild("Rali")
			if ov then
				ov:Destroy()
			end
			s.b.hq.lvl = math.max(s.b.hq.lvl, 7)
			local d = G.rallyState(s)
			d.st, d.t = 10, 318.6
			d.log = {}
			for i = 1, 10 do
				d.log[i] = { p = 3, h = 30, inc = (i == 2 or i == 5) and 1 or 0 }
			end
			d.runs, d.best, d.bestMedal = 2, 318.6, 3
			d.got = { ["1"] = true }
			push()
			Hud.handlers.rally()
		end },
		{ "horta", function()
			local ov = Hud.root:FindFirstChild("Rali")
			if ov then
				ov:Destroy()
			end
			s.b.hq.lvl = math.max(s.b.hq.lvl, 7)
			local d = G.gardenState(s)
			local now = G.now()
			local function put(i, id, f, w)
				local len = G.Garden.BY_ID[id].t
				d.plots[tostring(i)] = { id = id, t0 = now - math.floor(len * f), t1 = now - math.floor(len * f) + len, w = w }
			end
			put(1, "tomate", 1.2, true)
			put(2, "cenoura", 0.55, true)
			put(3, "batata", 0.2, false)
			put(4, "alface", 1.1, false)
			d.total, d.gold = 23, 2
			d.kinds = { alface = 9, cenoura = 8, batata = 4, tomate = 2 }
			push()
			Hud.handlers.garden()
		end },
		{ "horta_semente", function()
			local d = G.gardenState(s)
			d.plots["5"] = nil
			push()
			Hud.handlers.garden()
			local b = require(scripts["Client/UI/Kit"]).tags["btn:garden-plant-5"]
			if b then
				b.Activated:Fire()
			end
		end },
		{ "horta_baixo", function()
			Hud.handlers.garden()
			for _, d in Hud.root:GetDescendants() do
				if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
					d.CanvasPosition = Vector2.new(0, 250)
				end
			end
		end },
		{ "horta_ouro", function()
			local keepDelay = task.delay
			task.delay = function(t, f, ...)
				if t < 3 then
					return task.spawn(f, ...)
				end
				return nil
			end
			local SP = require(scripts["Client/UI/Specials"])
			SP.reveal(Hud.root, "✨ Tomate de ouro!", "🍅", "+5.040 Comida · +720 Ouro · +12 💎", "#ffd75a")
			task.delay = keepDelay
		end },
		{ "memoria", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 7)
			G.act(s, "memoNew")
			local deck = s._memo
			local done, pairs_ = {}, 0
			for i = 1, 16 do
				if not done[i] and pairs_ < 3 then
					for j = i + 1, 16 do
						if deck[j] == deck[i] then
							G.act(s, "memoFlip", { i = i })
							G.act(s, "memoFlip", { i = j })
							done[i], done[j] = true, true
							pairs_ += 1
							break
						end
					end
				end
			end
			for i = 16, 1, -1 do
				if not done[i] then
					G.act(s, "memoFlip", { i = i })
					break
				end
			end
			s.memo.miss = 2
			push()
			Hud.handlers.memo()
		end },
		{ "memoria_erro", function()
			Hud.handlers.memo()
			local deck, f = s._memo, s.memo.first
			for i = 1, 16 do
				if not s.memo.m[tostring(i)] and i ~= f.i and deck[i] ~= f.id then
					local b = require(scripts["Client/UI/Kit"]).tags["btn:memo-" .. i]
					if b then
						b.Activated:Fire()
					end
					break
				end
			end
		end },
		{ "memoria_fim", function()
			local deck = s._memo
			local open = {}
			for k in s.memo.m do
				open[tonumber(k)] = true
			end
			local todo = {}
			for i = 1, 16 do
				if not open[i] then
					for j = i + 1, 16 do
						if not open[j] and deck[j] == deck[i] then
							table.insert(todo, { i, j })
							open[i], open[j] = true, true
							break
						end
					end
				end
			end
			for k = 1, #todo - 1 do
				G.act(s, "memoFlip", { i = todo[k][1] })
				G.act(s, "memoFlip", { i = todo[k][2] })
			end
			push()
			Hud.handlers.memo()
			local K = require(scripts["Client/UI/Kit"])
			local last = todo[#todo]
			K.tags["btn:memo-" .. last[1]].Activated:Fire()
			K.tags["btn:memo-" .. last[2]].Activated:Fire()
			for _, d in Hud.root:GetChildren() do
				if d.Name ~= "Rali" and d.Name ~= "PremioEvento" and rawget(d, "_c") ~= nil and d:FindFirstChild("Sheet", true) == nil and d.Name:find("Premio") then
					d:Destroy()
				end
			end
		end },
		{ "memoria_baixo", function()
			Hud.handlers.memo()
			for _, d in Hud.root:GetDescendants() do
				if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
					d.CanvasPosition = Vector2.new(0, 420)
				end
			end
		end },
		{ "espiao", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 7)
			G.act(s, "spyNew")
			G.act(s, "spyClue")
			local spy = s._spy.spy
			G.act(s, "spyAccuse", { i = spy % 9 + 1 })
			push()
			Hud.handlers.spy()
			local b = require(scripts["Client/UI/Kit"]).tags["btn:spy-mark-" .. ((spy + 3) % 9 + 1)]
			if b and (spy + 3) % 9 + 1 ~= spy % 9 + 1 then
				b.Activated:Fire()
			end
		end },
		{ "espiao_fim", function()
			Hud.handlers.spy()
			local K = require(scripts["Client/UI/Kit"])
			local b = K.tags["btn:spy-accuse-" .. s._spy.spy]
			if b then
				b.Activated:Fire()
			end
			for _, d in Hud.root:GetChildren() do
				if d.Name == "PremioEvento" then
					d:Destroy()
				end
			end
		end },
		{ "voos", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 11)
			local d = G.liftState(s)
			local now = G.now()
			d.need = { carvao = 3, farinha = 2, leite = 1, doces = 1 }
			d.got = { carvao = 2, farinha = 2 }
			d.done = false
			d.planes = { ["1"] = { c = "carvao", t1 = now + 420 }, ["2"] = { c = "doces", t1 = now - 5 } }
			d.total, d.fog, d.candy, d.days = 37, 4, 6, 5
			d.letters = { asas = true, lencos = true, galinhas = true, tegel = true }
			push()
			Hud.handlers.lift()
		end },
		{ "voos_baixo", function()
			Hud.handlers.lift()
			for _, d in Hud.root:GetDescendants() do
				if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
					d.CanvasPosition = Vector2.new(0, 330)
				end
			end
		end },
		{ "voos_cartas", function()
			Hud.handlers.lift()
			for _, d in Hud.root:GetDescendants() do
				if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
					d.CanvasPosition = Vector2.new(0, 560)
				end
			end
		end },
		{ "laboratorio", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 11)
			local d = G.labState(s)
			d.has = { vapor = true, motor = true, telegrafo = true, ondas = true, aviao = true, radio = true, trem = true }
			d.fails, d.hints = 3, 0
			push()
			Hud.handlers.lab()
			local KT = require(scripts["Client/UI/Kit"]).tags
			KT["btn:lab-item-aviao"].Activated:Fire()
			KT["btn:lab-item-fogo"].Activated:Fire()
			KT["btn:lab-mix"].Activated:Fire()
			local ov = Hud.root:FindFirstChild("Recompensas")
			if ov then
				ov:Destroy()
			end
			for _, o in Hud.root:GetDescendants() do
				if o.Name == "PremioEvento" then
					o:Destroy()
				end
			end
			KT = require(scripts["Client/UI/Kit"]).tags
			KT["btn:lab-item-motor"].Activated:Fire()
			KT = require(scripts["Client/UI/Kit"]).tags
			KT["btn:lab-item-agua"].Activated:Fire()
		end },
		{ "laboratorio_baixo", function()
			Hud.handlers.lab()
			for _, d in Hud.root:GetDescendants() do
				if rawget(d, "_c") == "ScrollingFrame" and d.Parent and d.Parent.Name == "Sheet" then
					d.CanvasPosition = Vector2.new(0, 420)
				end
			end
		end },
		{ "montagem", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 8)
			local d = G.mergeState(s)
			d.play, d.score, d.moves, d.new = true, 1840, 96, 3
			d.grid = { 7, 5, 1, 0, 6, 4, 2, 1, 3, 3, 1, 0, 1, 2, 0, 0 }
			d.top, d.hi = 7, 2410
			for k = 1, 7 do
				d.seen[tostring(k)] = true
			end
			push()
			Hud.handlers.merge()
		end },
		{ "montagem_fim", function()
			local d = G.mergeState(s)
			d.play = false
			d.top = 10
			d.last = { best = 9, score = 3120, stars = 2, rew = G.mergeReward(s, 9), why = "stop" }
			for k = 1, 10 do
				d.seen[tostring(k)] = true
			end
			push()
			Hud.handlers.merge()
		end },
		{ "bingo", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 8)
			local d = G.bingoState(s)
			d.card = { 3, 22, 41, 50, 66, 7, 18, 35, 58, 71, 12, 27, 0, 49, 62, 1, 16, 33, 55, 75, 9, 30, 44, 52, 68 }
			d.drawn, d.order, d.lines = {}, {}, {}
			for _, n in { 3, 7, 12, 1, 9, 27, 41, 58, 66, 16, 72, 5, 49 } do
				d.drawn[tostring(n)] = true
				table.insert(d.order, n)
			end
			d.lines["6"] = true
			d.used = 4
			push()
			Hud.handlers.bingo()
		end },
		{ "bingo_baixo", function()
			local d = G.bingoState(s)
			d.cards = 1
			push()
			Hud.handlers.bingo()
			for _, o in Hud.root:GetDescendants() do
				if rawget(o, "_c") == "ScrollingFrame" and o.Parent and o.Parent.Name == "Sheet" then
					o.CanvasPosition = Vector2.new(0, 300)
				end
			end
		end },
		{ "cofre", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 8)
			local d = G.safeState(s)
			d.play = true
			s._safe = { code = { "r", "g", "b", "y" } }
			d.guesses = {
				{ g = { "r", "y", "g", "b" }, ex = 1, near = 3 },
				{ g = { "r", "g", "p", "o" }, ex = 2, near = 0 },
				{ g = { "r", "g", "y", "b" }, ex = 2, near = 2 },
			}
			d.hint = nil
			push()
			Hud.handlers.safe()
			local KT = require(scripts["Client/UI/Kit"]).tags
			KT["btn:safe-color-r"].Activated:Fire()
			KT = require(scripts["Client/UI/Kit"]).tags
			KT["btn:safe-color-g"].Activated:Fire()
			KT = require(scripts["Client/UI/Kit"]).tags
			KT["btn:safe-color-b"].Activated:Fire()
		end },
		{ "cofre_fim", function()
			local d = G.safeState(s)
			d.play = false
			s._safe = nil
			d.opened, d.best = 4, 3
			d.last = { win = true, tries = 4, code = { "r", "g", "b", "y" }, rew = G.safeReward(s, 4), stars = 2, fact = 2 }
			push()
			Hud.handlers.safe()
		end },
		{ "aeromodelos", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 8)
			local d = G.glideState(s)
			d.wind, d.rec, d.best, d.used = 2, 47, 44, 2
			d.got = { ["1"] = true, ["2"] = true }
			push()
			Hud.handlers.glide()
			local KT = require(scripts["Client/UI/Kit"]).tags
			KT["btn:glide-angle-high"].Activated:Fire()
		end },
		{ "aeromodelos_baixo", function()
			Hud.handlers.glide()
			for _, o in Hud.root:GetDescendants() do
				if rawget(o, "_c") == "ScrollingFrame" and o.Parent and o.Parent.Name == "Sheet" then
					o.CanvasPosition = Vector2.new(0, 300)
				end
			end
		end },
		{ "hipodromo", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 8)
			local d = G.derbyState(s)
			d.wins, d.total, d.long, d.used = 3, 7, 14, 1
			d.last = { h = { 1, 4, 7, 2, 10 }, ch = { 24, 32, 10, 20, 14 }, pick = 3, order = { 3, 2, 1, 5, 4 }, place = 1, call = G.Derby.CALLS[3] }
			push()
			Hud.handlers.derby()
			local KT = require(scripts["Client/UI/Kit"]).tags
			KT["btn:derby-lane-4"].Activated:Fire()
		end },
		{ "hipodromo_baixo", function()
			Hud.handlers.derby()
			for _, o in Hud.root:GetDescendants() do
				if rawget(o, "_c") == "ScrollingFrame" and o.Parent and o.Parent.Name == "Sheet" then
					o.CanvasPosition = Vector2.new(0, 300)
				end
			end
		end },
		{ "duelo", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 8)
			local d = G.duelState(s)
			d.step, d.wins, d.champs, d.used = 2, 4, 0, 1
			d.match = { rival = 2, me = 1, foe = 1, rounds = { { m = "inf", f = "cav", r = 1 }, { m = "cav", f = "inf", r = -1 } } }
			push()
			Hud.handlers.duel()
		end },
		{ "duelo_fim", function()
			local d = G.duelState(s)
			d.match = nil
			d.step = 3
			d.last = { rival = 2, me = 3, foe = 1, win = true, rounds = {} }
			push()
			Hud.handlers.duel()
		end },
		{ "quebra_cabeca", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 8)
			local d = G.puzzleState(s)
			d.board = { 1, 2, 3, 7, 4, 6, 0, 5, 8 }
			d.moves, d.pic, d.solved, d.best, d.used = 14, 3, 4, 19, 1
			push()
			Hud.handlers.puzzle()
		end },
		{ "quebra_cabeca_fim", function()
			local d = G.puzzleState(s)
			d.board = nil
			d.last = { pic = 1, moves = 22, stars = 3, win = true }
			push()
			Hud.handlers.puzzle()
		end },
		{ "naval_inicio", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 9)
			local d = G.navyState(s)
			d.game = nil
			d.step, d.wins, d.champs, d.used = 2, 4, 0, 1
			d.last = { win = true, rival = 1 }
			push()
			Hud.handlers.navy()
		end },
		{ "naval_batalha", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 9)
			local d = G.navyState(s)
			d.game = nil
			d.used = 0
			G.act(s, "navyStart")
			local gm = d.game
			local foe = s._navy.foe
			-- alguns tiros: acerta e afunda o que estiver nas primeiras casas de navio, erra outros
			local n = 0
			for i = 1, 36 do
				if foe[i] == 4 or foe[i] == 2 then
					gm.shots[i] = 2
				elseif n < 7 and i % 5 == 0 then
					gm.shots[i] = 1
					n += 1
				end
			end
			for _, k in { 4, 2 } do
				if G.Navy.isSunk(foe, gm.shots, k) then
					for _, i in G.Navy.cellsOf(foe, k) do
						gm.shots[i] = 3
					end
					table.insert(gm.sunk, k)
				end
			end
			for i = 1, 36 do
				if gm.mine[i] == 1 and gm.hitMe[i] == 0 and n < 9 then
					gm.hitMe[i] = 2
					n += 1
					break
				end
			end
			gm.hitMe[8], gm.hitMe[30], gm.hitMe[33] = (if gm.mine[8] ~= 0 then 2 else 1), (if gm.mine[30] ~= 0 then 2 else 1), (if gm.mine[33] ~= 0 then 2 else 1)
			gm.fired = 9
			gm.scan = { i = 29, n = G.Navy.scan(foe, gm.shots, 29) }
			push()
			Hud.handlers.navy()
		end },
		{ "naval_tiro", function()
			local KT = require(scripts["Client/UI/Kit"]).tags
			Hud.handlers.navy()
			local d = G.navyState(s)
			local foe = s._navy and s._navy.foe
			if d.game and foe then
				for i = 1, 36 do
					if d.game.shots[i] == 0 and foe[i] == 0 and KT["btn:navy-" .. i] then
						KT["btn:navy-" .. i].Activated:Fire()
						break
					end
				end
			end
		end },
		{ "colina_inicio", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.hillState(s)
			d.game = nil
			d.step, d.wins, d.draws, d.used = 2, 5, 1, 1
			push()
			Hud.handlers.hill()
		end },
		{ "colina_partida", function()
			local KT = require(scripts["Client/UI/Kit"]).tags
			local d = G.hillState(s)
			d.game = nil
			d.used = 0
			G.act(s, "hillStart")
			push()
			Hud.handlers.hill()
			for _, cc in { 4, 3, 5 } do
				if d.game and KT["btn:hill-" .. cc] then
					KT["btn:hill-" .. cc].Activated:Fire()
					frames(2)
				end
			end
			frames(60)
		end },
		{ "colina_vitoria", function()
			local KT = require(scripts["Client/UI/Kit"]).tags
			local d = G.hillState(s)
			d.game = nil
			d.used = 0
			G.act(s, "hillStart")
			local HL = G.Hill
			local b = d.game.board
			b[HL.idx(1, 2)], b[HL.idx(1, 3)], b[HL.idx(1, 4)] = 1, 1, 1
			b[HL.idx(2, 3)], b[HL.idx(2, 4)], b[HL.idx(1, 6)] = 2, 2, 2
			d.game.mine = 3
			push()
			Hud.handlers.hill()
			KT["btn:hill-5"].Activated:Fire()
			frames(60)
		end },
		{ "brasoes_inicio", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.sudokuState(s)
			d.game = nil
			d.solved, d.perfect, d.used = 4, 2, 1
			d.last = { size = 4, win = true, stars = 3 }
			push()
			Hud.handlers.sudoku()
		end },
		{ "brasoes_6x6", function()
			local KT = require(scripts["Client/UI/Kit"]).tags
			local d = G.sudokuState(s)
			d.game = nil
			d.used = 0
			G.act(s, "sudoNew", { size = 6 })
			local sol = s._sudo.sol
			local n = 0
			for i, v in d.game.grid do
				if v == 0 and n < 8 then
					d.game.grid[i] = sol[i]
					n += 1
				end
			end
			d.game.hearts = 2
			push()
			Hud.handlers.sudoku()
			for i, v in d.game.grid do
				if v == 0 then
					KT["btn:sudo-" .. i].Activated:Fire()
					break
				end
			end
		end },
		{ "oleoduto_inicio", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.pipeState(s)
			d.board = nil
			d.solved, d.best, d.used = 4, 2, 1
			push()
			Hud.handlers.pipe()
		end },
		{ "oleoduto_partida", function()
			local KT = require(scripts["Client/UI/Kit"]).tags
			local PI = G.Pipe
			local d = G.pipeState(s)
			d.board = nil
			d.used = 0
			G.act(s, "pipeNew")
			-- deixa quase tudo ligado: refaz a rede e embaralha só alguns canos
			local sol = PI.network(math.random)
			local b = table.clone(sol)
			local n = 0
			for i = 25, 1, -1 do
				if n < 5 and sol[i] ~= 5 and sol[i] ~= 10 and sol[i] ~= 15 then
					b[i] = PI.rot(sol[i])
					n += 1
				end
			end
			d.board, d.min, d.moves = b, n * 3, 7
			push()
			Hud.handlers.pipe()
			for i = 25, 1, -1 do
				if b[i] ~= sol[i] then
					KT["btn:pipe-" .. i].Activated:Fire()
					break
				end
			end
		end },
		{ "deposito_inicio", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.cratesState(s)
			d.game = nil
			d.solved, d.top, d.used = 5, 3, 1
			d.best = { ["1"] = 7, ["2"] = 19 }
			push()
			Hud.handlers.crates()
		end },
		{ "deposito_partida", function()
			local KT = require(scripts["Client/UI/Kit"]).tags
			local d = G.cratesState(s)
			d.game = nil
			d.used = 0
			G.act(s, "cratesNew", { lvl = 3 })
			for _, mv in { { 1, 3 }, { 1, 2 }, { 3, 2 }, { 1, 3 }, { 2, 1 }, { 2, 3 } } do
				G.act(s, "cratesMove", { from = mv[1], to = mv[2] })
			end
			push()
			Hud.handlers.crates()
			KT["btn:crates-p1"].Activated:Fire()
		end },
		{ "luzes_inicio", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.lightsState(s)
			d.game = nil
			d.solved, d.hung, d.used = 6, 16, 1
			push()
			Hud.handlers.lights()
		end },
		{ "luzes_partida", function()
			local KT = require(scripts["Client/UI/Kit"]).tags
			local LT = G.Lights
			local d = G.lightsState(s)
			d.game = nil
			d.used = 0
			G.act(s, "lightsNew", { lvl = 2 })
			local b = table.create(LT.N, true)
			for _, i in { 4, 9, 15, 21 } do
				LT.tap(b, i)
			end
			d.game.b, d.game.min, d.game.taps = b, LT.minTaps(b), 3
			push()
			Hud.handlers.lights()
			KT["btn:lights-9"].Activated:Fire()
		end },
		{ "cerco_inicio", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.reversiState(s)
			d.game = nil
			d.step, d.wins, d.used = 2, 4, 1
			push()
			Hud.handlers.reversi()
		end },
		{ "cerco_partida", function()
			local KT = require(scripts["Client/UI/Kit"]).tags
			local RV = G.Reversi
			local d = G.reversiState(s)
			d.game = nil
			d.used = 0
			G.act(s, "reversiStart")
			for _ = 1, 6 do
				local mv = RV.moves(d.game.board, 1)
				G.act(s, "reversiPlay", { i = mv[#mv] })
			end
			push()
			Hud.handlers.reversi()
			local mv = RV.moves(d.game.board, 1)
			KT["btn:reversi-" .. mv[1]].Activated:Fire()
		end },
		{ "mosaico_inicio", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local MO = G.Mosaic
			local d = G.mosaicState(s)
			d.game = nil
			d.used, d.solved = 1, 5
			for k, p in MO.PICS do
				if k % 2 == 1 or k == 8 then
					d.album[p.id] = true
				end
			end
			d.last = { win = true, pic = "ship", stars = 3, sol = MO.grid(MO.pic("ship"), 0, false), size = 8 }
			push()
			Hud.handlers.mosaic()
		end },
		{ "mosaico_partida", function()
			local KT = require(scripts["Client/UI/Kit"]).tags
			local d = G.mosaicState(s)
			d.game = nil
			d.used = 0
			G.act(s, "mosaicNew", { size = 8 })
			local sol = s._mosaic.sol
			local wrongDone = false
			for i = 1, 64 do
				if i <= 30 or (i % 3 == 0 and i < 50) then
					G.act(s, "mosaicMark", { i = i, fill = sol[i] == 1 })
				elseif not wrongDone and i > 50 then
					G.act(s, "mosaicMark", { i = i, fill = sol[i] ~= 1 })
					wrongDone = true
				end
			end
			push()
			Hud.handlers.mosaic()
			for i = 31, 64 do
				if sol[i] == 1 and d.game.grid[i] == 0 then
					KT["btn:mosaic-" .. i].Activated:Fire()
					break
				end
			end
		end },
		{ "mosaico_5x5", function()
			local d = G.mosaicState(s)
			d.game = nil
			d.used = 0
			G.act(s, "mosaicNew", { size = 5 })
			local sol = s._mosaic.sol
			for i = 1, 12 do
				G.act(s, "mosaicMark", { i = i, fill = sol[i] == 1 })
			end
			push()
			Hud.handlers.mosaic()
			local KT = require(scripts["Client/UI/Kit"]).tags
			KT["btn:mosaic-x"].Activated:Fire()
		end },
		{ "patio_inicio", function()
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			local d = G.jamState(s)
			d.game = nil
			d.used = 1
			for i = 1, 6 do
				d.stars[tostring(i)] = if i % 3 == 0 then 2 else 3
			end
			push()
			Hud.handlers.jam()
		end },
		{ "patio_partida", function()
			local KT = require(scripts["Client/UI/Kit"]).tags
			local d = G.jamState(s)
			d.game = nil
			d.used = 0
			G.act(s, "jamNew", { lvl = 7 })
			push()
			Hud.handlers.jam()
			KT["btn:jam-v-A"].Activated:Fire()
			for ch in G.Jam.parse(d.game.board) do
				if #G.Jam.reach(d.game.board, ch) >= 2 and ch ~= "A" then
					KT["btn:jam-v-" .. ch].Activated:Fire()
					break
				end
			end
		end },
		{ "damas_partida", function()
			local KT = require(scripts["Client/UI/Kit"]).tags
			local DM = G.Damas
			local d = G.damasState(s)
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			d.game = nil
			d.used = 0
			d.step = 2
			G.act(s, "damasStart")
			for _ = 1, 5 do
				if d.game then
					local mv = DM.moves(d.game.board, 1)
					G.act(s, "damasPlay", { from = mv[#mv].from, to = mv[#mv].to })
				end
			end
			push()
			Hud.handlers.damas()
			if d.game then
				local mv = DM.moves(d.game.board, 1)
				KT["btn:damas-p-" .. mv[1].from].Activated:Fire()
			end
		end },
		{ "atividades_minijogos", function()
			Hud.handlers.hub()
			local KT = require(scripts["Client/UI/Kit"]).tags
			KT["btn:hubtab-games"].Activated:Fire()
		end },
		{ "hud_pombo_reveillon", function()
			local t = math.floor(1798718400 / G.Pigeon.EVERY) * G.Pigeon.EVERY + 30
			G.now = function()
				return t
			end
			s.b.hq.lvl = math.max(s.b.hq.lvl, 10)
			push()
			frames(2)
			clean(true)
		end },
		{ "festival_grande_final", function()
			evTime()
			local last = E.FEST_ROCKETS[#E.FEST_ROCKETS]
			Specials.reveal(Hud.root, "GRANDE FINAL!", last.ic, last.label, last.col)
		end },
	} do
		table.insert(screens, { sc[1], sc[2], restore })
	end
end
local only = SCREENS and string.split(SCREENS, ",") or nil
local function want(n)
	if not only then
		return true
	end
	return table.find(only, n) ~= nil
end
for _, sc in screens do
	if want(sc[1]) then
		clean(true)
		for _, nm in { "Revelacao", "Replay", "Intro", "LangPicker", "Overview", "Selos", "Recompensas" } do
			local old = Hud.root:FindFirstChild(nm)
			if old then
				old:Destroy()
			end
		end
		local okk, err = pcall(sc[2])
		if not okk then
			report(sc[1] .. ": " .. tostring(err))
			print("ERRO TELA " .. sc[1] .. ": " .. tostring(err))
		end
		for _, e in errors do
			print("ERRO " .. sc[1] .. ": " .. e)
		end
		table.clear(errors)
		dump(sc[1])
		if sc[3] then
			sc[3]()
		end
		local pr = Hud.root:FindFirstChild("PremioEvento")
		if pr then
			pr:Destroy()
		end
	end
end
local ovOld = Hud.root:FindFirstChild("Overview")
if ovOld then
	ovOld:Destroy()
end
H.toggleView()
frames(4)
dump("hud_mapa")
