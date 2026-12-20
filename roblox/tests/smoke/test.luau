
-- Teste de fumaça da interface: abre todos os painéis e clica em todos os botões
local Net = require(scripts["Client/Net"])
local Hud = require(scripts["Client/UI/Hud"])
local Panels = require(scripts["Client/UI/Panels"])
local Shop = require(scripts["Client/UI/Shop"])
local Guide = require(scripts["Client/UI/Guide"])
local K = require(scripts["Client/UI/Kit"])
local Missions = require(scripts["Client/UI/Missions"])
local Ally = require(scripts["Client/UI/Ally"])
local function allyTab(c, s, st, tab)
	st.tab = st.tab or tab
	Ally.panel(c, s, st)
end

Hud.init()
Panels.init(Hud.root)
Guide.init()
Net.onToast = function() end
Panels.hooks.openShop = function(tab)
	Panels.open("shop", "Loja", Shop.shopPanel, tab)
end
Net.on(function(snap)
	Hud.update(snap)
	if Panels.isOpen() then
		Panels.refresh()
	end
end)
push()

-- ---------- tutorial: a seta acha alvo em cada missão ----------
local view = "city"
Guide.getState = function()
	return Net.s
end
Guide.getView = function()
	return view
end
Guide.panelName = function()
	return Panels.cur and Panels.cur.name
end
Guide.panelArg = function()
	return Panels.cur and Panels.cur.args[1]
end
Guide.slotPos = function()
	return Vector3.new(1, 2, 3)
end
Guide.objPos = function()
	return Vector3.new(1, 2, 3)
end
for q = 1, 15 do
	s.quest = q
	push()
	local ok, t = pcall(Guide.target)
	if not ok then
		report("Guide quest " .. q .. ": " .. tostring(t))
	end
	view = "world"
	ok, t = pcall(Guide.target)
	if not ok then
		report("Guide(world) quest " .. q .. ": " .. tostring(t))
	end
	view = "city"
end
s.quest = 1

-- ---------- abre um painel e clica em cada botão ----------
local opened = 0
local clicks = 0
local function buttons()
	local out = {}
	for _, d in Hud.root:GetDescendants() do
		if d:IsA("GuiButton") then
			table.insert(out, d)
		end
	end
	return out
end
local function openPanel(spec)
	local ok, e = pcall(Panels.open, table.unpack(spec))
	if not ok then
		report("abrir " .. spec[1] .. ": " .. tostring(e))
	end
	opened += 1
end
local function exercise(spec, deep)
	openPanel(spec)
	if not deep then
		return
	end
	local bs = buttons()
	for i, b in bs do
		openPanel(spec)
		-- o botão pode ter sido recriado: pega o i-ésimo da lista atual
		local now = buttons()
		local bb = now[i]
		if bb then
			clicks += 1
			bb.Activated:Fire()
			bb.MouseButton1Click:Fire()
		end
	end
	Panels.close()
end

local function allPanels(deep)
	local list = {}
	for _, sl in Data.SLOTS do
		table.insert(list, { "slot", "x", Panels.slotPanel, sl.id })
	end
	for _, ty in Data.TROOP_TYPES do
		table.insert(list, { "train", "x", Panels.trainPanel, ty })
	end
	for _, q in G.queues(s) do
		if q.q then
			table.insert(list, { "speed", "x", Panels.speedPanel, q.kind, q.i })
		end
	end
	for _, n in { "armyPanel", "healPanel", "researchPanel", "heroesPanel", "recruitPanel", "itemsPanel", "reportsPanel", "questsPanel", "alliancePanel", "campaignPanel", "profilePanel" } do
		table.insert(list, { n, "x", Panels[n] })
	end
	for _, h in s.heroes do
		table.insert(list, { "hero", "x", Panels.heroPanel, h.id })
	end
	local seen = {}
	for _, o in s.world.objs do
		local key = o.k .. (o.capital and "c" or "")
		if not seen[key] then
			seen[key] = true
			table.insert(list, { "obj", "x", Panels.objPanel, o.id })
			if o.k == "node" then
				table.insert(list, { "march", "x", Panels.marchPanel, o.id, "gather" })
			else
				table.insert(list, { "march", "x", Panels.marchPanel, o.id, "attack" })
			end
		end
	end
	for i = 1, #Data.STORY do
		table.insert(list, { "story", "x", Panels.storyPanel, i })
	end
	for _, tab in { "gems", "hq", "vip", "lawrence", "excl", "packs", "pass" } do
		table.insert(list, { "shop", "Loja", Shop.shopPanel, tab })
	end
	-- Loja aberta num exclusivo (atalho da lista de Líderes)
	table.insert(list, { "shop", "Loja", Shop.shopPanel, "excl", "nimitz" })
	-- Arsenal: as 5 abas
	local Arsenal = require(scripts["Client/UI/Forge"]).Arsenal
	for _, tab in { "equip", "forge", "mats", "jewels", "sets" } do
		table.insert(list, { "arsenal", "Arsenal", Arsenal.panel, tab })
	end
	table.insert(list, { "login", "x", Shop.loginPanel })
	for _, tab in { "main", "daily", "ach" } do
		table.insert(list, { "quests", "x", Missions.questsPanel, tab })
	end
	table.insert(list, { "mail", "x", Missions.mailPanel })
	table.insert(list, { "rank", "x", Missions.rankPanel })
	for _, tab in { "event", "rank", "prizes" } do
		table.insert(list, { "event", "x", Missions.eventPanel, tab })
	end
	for _, tab in { "geral", "membros", "ajuda", "chat", "rally" } do
		table.insert(list, { "alliance", "x", allyTab, tab })
	end
	-- interceptação: a ofensiva de teste (id 9, conta avançada) e uma que já não existe
	table.insert(list, { "march", "x", Panels.marchPanel, 9, "icpt" })
	table.insert(list, { "march", "x", Panels.marchPanel, 424242, "icpt" })
	-- eventos especiais
	table.insert(list, { "srain", "x", require(scripts["Client/UI/SupplyRain"]).panel })
	table.insert(list, { "fest", "x", require(scripts["Client/UI/Fest"]).panel })
	table.insert(list, { "zep", "x", require(scripts["Client/UI/Airship"]).panel })
	for _, spec in list do
		exercise(spec, deep)
	end
	return #list
end

-- 1) conta nova
local n1 = allPanels(true)
print(string.format("conta nova: %d painéis, %d aberturas, %d cliques", n1, opened, clicks))

-- 2) conta avançada: tudo construído, VIP alto, aliança, marchas, ataques chegando
s = G.newState("Veterano")
s.gems = 500000
for _, r in Data.RES do
	s.res[r] = 5e6
end
for _, sl in Data.SLOTS do
	s.b[sl.id] = s.b[sl.id] or { lvl = 0, acc = 0, at = G.now() }
	s.b[sl.id].lvl = math.max(s.b[sl.id].lvl or 0, 15)
end
s.vip.pts = 60000
for _ = 1, 25 do
	G.act(s, "recruit", { how = "gems" })
	G.act(s, "recruit", { how = "free" })
end
G.act(s, "joinAlliance", { tag = Data.ALLIANCES[1].tag })
G.act(s, "leaveAlliance")
local okA, errA = Net.ally("create", { tag = "BRA", name = "Brasil Unido" })
if not okA then
	report("criar aliança: " .. tostring(errA))
end
Ally.fetch()
for _, ty in Data.TROOP_TYPES do
	s.troops[ty .. "1"] = 5000
	s.troops[ty .. "2"] = 2000
end
for p = 1, #Data.CAMPAIGN do
	for st = 1, 3 do
		G.act(s, "campaign", { path = p, stage = st, hero = s.heroes[1].id })
	end
end
for _, it in { "sp5", "food1", "xp5" } do
	G.act(s, "buyItem", { item = it, n = 3 })
end
G.act(s, "build", { slot = "farm2" })
G.act(s, "train", { key = "inf1", n = 50 })
G.act(s, "research", { id = Data.RESEARCH[1].id })
-- marchas
local h = s.heroes
local sent = 0
for _, o in s.world.objs do
	if sent < 3 and (o.k == "node" or o.k == "mon") then
		local hid = h[sent + 1] and h[sent + 1].id
		if hid then
			local err = G.act(s, "march", { target = o.id, hero = hid, troops = { inf1 = 100 }, type = o.k == "node" and "gather" or "attack" })
			if not err then
				sent += 1
			end
		end
	end
end
-- bases de outros jogadores: uma atacável e uma protegida
local rivalA = G.newState("Rival Forte", 777)
for _, sl in Data.SLOTS do
	rivalA.b[sl.id] = rivalA.b[sl.id] or { lvl = 0, acc = 0 }
	rivalA.b[sl.id].lvl = 8
end
rivalA.res.food = 900000
local rivalB = G.newState("Novato", 778)
G.setRivals(s, { G.card(rivalA), G.card(rivalB) })
for _, o in s.world.objs do
	if o.k == "pl" and o.name == "Rival Forte" then
		G.act(s, "march", { target = o.id, hero = s.heroes[#s.heroes].id, troops = { tnk1 = 500 }, type = "attack" })
	end
end
for i = 1, 3 do
	G.mail(s, "Carta " .. i, "Texto da carta " .. i, i == 1 and { gems = 10 } or nil)
end
s.daily.prog.collect = 9
s.daily.prog.kill = 5
G.tick(s)
for _, k in { "hq_5", "vip_1", "law_1", "gems_100" } do
	G.grantProduct(s, k, "r-" .. k)
end
s.hqAt["hq_15"] = G.now()
s.incoming = { { id = 9, name = "Teste", x = 1, y = 1, start = G.now(), arrive = G.now() + 30, troops = { inf1 = 10 } } }
-- eventos especiais com conteúdo: caixas no chão (uma com patrulha), festival com Confetes, placar do dirigível
do
	local d = G.rainState(s)
	local h = s.world.home
	d.w = G.EvData.rainWin(G.now())
	d.list = { { id = 1, x = h.x + 5, y = h.y + 2, tier = 3, at = 0 }, { id = 2, x = h.x - 4, y = h.y + 6, tier = 1, at = 0, go = { start = G.now(), arrive = G.now() + 20 } }, { id = 3, x = h.x + 1, y = h.y - 7, tier = 2, at = G.now() } }
	d.last = { tier = 2, ic = "🪙", label = "5.000 Ouro" }
	local f = G.festState(s)
	f.pts, f.last = 2600, { i = 3, label = "4.500 Ouro" }
	local z = G.zepState(s)
	z.dmg, z.shots = 9000, 3
	G.setZep(s, { w = z.w, total = 40000, hp = 88000, down = false, top = { { n = "Rival", d = 12000, u = 9 }, { n = s.name, d = 9000, u = s.uid } }, me = 2, pl = 8 })
end
push()
local before = opened
clicks = 0
local n2 = allPanels(true)
print("comandantes", #s.heroes, "aliança", s.alliance and s.alliance.tag, "VIP", G.vipLevel(s), "filas", #G.queues(s))
print(string.format("conta avançada: %d painéis, %d aberturas, %d cliques, %d marchas", n2, opened - before, clicks, #s.marches))

-- HUD: todos os botões
for _, d in Hud.root:GetDescendants() do
	if d:IsA("GuiButton") then
		d.Activated:Fire()
	end
end
pcall(Hud.tickTimers)
Hud.setView("world")
Hud.setCoords(10, 20)
Hud.toast("teste", "good")
for _, b in { "win", "lose", "level", "vip", "capture" } do
	Hud.banner(b, "teste de faixa " .. b)
end
assert(Hud.root:FindFirstChild("Banner"), "faixa não apareceu")
for _, r in Data.RES do
	Hud.flyRes(r, Vector2.new(400, 300))
end

local uniq = {}
for _, e in errors do
	uniq[e] = (uniq[e] or 0) + 1
end
local nErr = 0
for e, c in uniq do
	nErr += 1
	print("ERRO (" .. c .. "x): " .. e)
end
print(nErr == 0 and "INTERFACE OK: nenhum erro" or (nErr .. " erros distintos"))
