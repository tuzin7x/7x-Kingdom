-- 7x Kingdom — lógica do jogo (pura: sem APIs do Roblox).
-- Roda no SERVIDOR, que é a autoridade: o cliente só pede ações e desenha o estado.
-- Também roda no luau CLI para os testes (roblox/tests).
local Data = if script then require(script.Parent.Data) else require("./Data")
local Products = if script then require(script.Parent.Products) else require("./Products")
local U = if script then require(script.Parent.Util) else require("./Util")

local G = {}
G.Data, G.Products, G.U = Data, Products, U

-- relógio em segundos (o servidor troca por workspace:GetServerTimeNow())
G.now = function(): number
	return os.time()
end
local function rnd(a: number, b: number): number
	return a + math.random() * (b - a)
end
local function rint(a: number, b: number): number
	return math.floor(rnd(a, b + 1))
end
local function pick(arr)
	return arr[math.random(1, #arr)]
end
-- big: faixa grande na tela ("win", "lose", "level", "vip", "capture")
-- fx: efeito 3D opcional no cliente (ex.: { t = "trained", ty = "inf", tier = 2, n = 50 })
local function emit(s, msg: string, kind: string?, big: string?, fx: any?)
	s._ev = s._ev or {}
	table.insert(s._ev, { msg = msg, kind = kind or "info", big = big, fx = fx })
end
G.emit = emit

-- ======================================================================
-- Terreno do mapa (determinístico pela semente: igual no servidor e no cliente)
-- 0 planície · 1 floresta · 2 colina · 3 lago · 4 montanha
-- ======================================================================
local terrainCache = {}
function G.terrain(seed: number)
	if terrainCache[seed] then
		return terrainCache[seed]
	end
	local N, r = Data.MAP, U.rng(seed)
	local g = 9
	local pts = {}
	for i = 0, g + 1 do
		pts[i] = {}
		for j = 0, g + 1 do
			pts[i][j] = { r(), r() }
		end
	end
	local function sm(t)
		return t * t * (3 - 2 * t)
	end
	local function noise(x, y, k)
		local fx, fy = x / N * g, y / N * g
		local ix, iy = math.floor(fx), math.floor(fy)
		local tx, ty = sm(fx - ix), sm(fy - iy)
		local function v(a, b)
			return pts[math.min(a, g)][math.min(b, g)][k]
		end
		return (v(ix, iy) * (1 - tx) + v(ix + 1, iy) * tx) * (1 - ty) + (v(ix, iy + 1) * (1 - tx) + v(ix + 1, iy + 1) * tx) * ty
	end
	local c = N / 2
	local grid = {}
	for y = 0, N - 1 do
		local row = {}
		for x = 0, N - 1 do
			local h = noise(x, y, 1) * 0.8 + r() * 0.2
			local f = noise(x, y, 2)
			local t = 0
			if h < 0.2 then
				t = 3
			elseif h > 0.82 then
				t = 4
			elseif h > 0.68 then
				t = 2
			elseif f > 0.58 then
				t = 1
			end
			-- campos abertos ao redor da Capital e dos Fortes
			for _, fo in Data.FORTS do
				local d = math.max(math.abs(x - (c + fo.dx)), math.abs(y - (c + fo.dy)))
				if d <= (fo.capital and 4 or 2) then
					t = 0
				end
			end
			row[x] = { t = t, v = r() }
		end
		grid[y] = row
	end
	terrainCache[seed] = grid
	return grid
end
function G.walkable(seed: number, x: number, y: number): boolean
	if x < 1 or y < 1 or x >= Data.MAP - 1 or y >= Data.MAP - 1 then
		return false
	end
	local t = G.terrain(seed)[y][x].t
	return t ~= 3 and t ~= 4
end

-- vilarejos do mapa-múndi: posições fixas pela semente (cliente e servidor calculam igual)
local villageCache = {}
function G.villages(seed: number)
	if villageCache[seed] then
		return villageCache[seed]
	end
	local N = Data.MAP
	local grid = G.terrain(seed)
	local function t(x, y)
		local row = grid[y]
		local c = row and row[x]
		return c and c.t or 3
	end
	local r = U.rng(seed + 313)
	local list = {}
	for _ = 1, 600 do
		if #list >= #Data.VILLAGES then
			break
		end
		local x, y = 4 + math.floor(r() * (N - 8)), 4 + math.floor(r() * (N - 8))
		local dc = math.abs(x - N / 2) + math.abs(y - N / 2)
		local ok = dc > Data.VIL_MIN_DC and t(x, y) == 0 and t(x + 1, y) == 0 and t(x, y + 1) == 0
		if ok then
			for _, v in list do
				if math.abs(v.x - x) + math.abs(v.y - y) < 8 then
					ok = false
					break
				end
			end
		end
		if ok then
			local id = #list + 1
			table.insert(list, { id = id, x = x, y = y, name = Data.VILLAGES[id].name })
		end
	end
	villageCache[seed] = list
	return list
end

-- ======================================================================
-- Estado inicial e migração
-- ======================================================================
local function newHero(id: string)
	return { id = id, lvl = 1, xp = 0, stars = 0, medals = 0, talents = { atk = 0, def = 0, log = 0 }, gear = {}, gearLv = {}, skins = {}, skin = false }
end
G.newHero = newHero

local genWorld -- definido abaixo

function G.newState(name: string?, uid: number?)
	local t = G.now()
	local s = {
		v = 2, name = name or "Comandante", created = t, last = t,
		res = { food = 3000, steel = 3000, oil = 800, gold = 300 }, gems = 300,
		b = {}, builders = { false, false }, training = {}, researchQ = false, healQ = false, research = {},
		troops = { inf1 = 60, art1 = 30, tnk1 = 20 }, wounded = {},
		heroes = { newHero("mascarenhas") },
		marches = {}, incoming = {}, items = { sp1 = 5, sp5 = 2, food1 = 1, steel1 = 1 },
		quest = 1, alliance = false, reports = {}, unread = 0,
		stats = {}, recruitFree = t, shieldUntil = 0, nextRaid = 0, nextGift = 0, giftReady = false, helpTick = 0, seq = 1,
	}
	for _, sl in Data.SLOTS do
		if sl.start > 0 then
			s.b[sl.id] = { lvl = sl.start, acc = 0 }
		end
	end
	s.b.farm1.acc = 400
	s.b.steel1.acc = 400
	G.migrate(s)
	s.uid = uid or 0
	s.world = genWorld(s, Data.KINGDOM_SEED, uid)
	return s
end

-- Preenche campos novos em saves antigos (nunca apaga progresso)
function G.migrate(s)
	s.settings = s.settings or { sound = true, music = true, tutorial = true, daynight = true }
	s.storySeen = s.storySeen or 0
	local st = s.stats or {}
	for _, k in { "collected", "trained", "kills", "gathers", "pvpWins", "bossKills", "built", "gathered", "forts", "camp", "arena", "arenaWins", "bossDmg" } do
		st[k] = st[k] or 0
	end
	s.stats = st
	s.vip = s.vip or { pts = 0, chestDay = -1 }
	s.login = s.login or { day = -1, streak = 0, gift = false }
	s.bought = s.bought or {}
	s.receipts = s.receipts or {}
	s.spent = s.spent or 0
	s.hqAt = s.hqAt or {}
	s.camp = s.camp or { energy = Data.CAMP_ENERGY_MAX, at = G.now(), prog = {} }
	s.gear = s.gear or {}
	s.territory = s.territory or {}
	s.unread = s.unread or 0
	s.uid = s.uid or 0
	if s.world and s.world.seed ~= Data.KINGDOM_SEED then
		-- o mundo agora é compartilhado: devolve as marchas e recria o mapa no continente comum
		for _, m in s.marches or {} do
			for k, n in m.troops do
				s.troops[k] = (s.troops[k] or 0) + n
			end
		end
		s.marches, s.incoming, s.territory = {}, {}, {}
		genWorld(s, Data.KINGDOM_SEED, s.uid ~= 0 and s.uid or nil)
	end
	s.daily = s.daily or { day = -1, prog = {}, done = {}, chests = {} }
	s.ach = s.ach or {}
	s.rallies = s.rallies or {}
	s.event = s.event or { wk = -1, pts = 0, got = {}, pw = 0 }
	s.scouts = s.scouts or {}
	s.quiz = s.quiz or { day = -1, i = 0, right = 0 }
	s.news = s.news or { day = -1, streak = 0 }
	s.boss = s.boss or { day = -1, dmg = 0, hits = 0, got = {}, gk = false }
	s.museum = s.museum or { own = {}, frag = 0 }
	s.parade = s.parade or { day = -1, untilT = 0, n = 0 }
	s.xmas = s.xmas or { day = -1, n = 0 }
	s.space = s.space or { stage = 0 }
	s.cipher = s.cipher or { day = -1, n = 0 }
	s.hist = s.hist or { day = -1, n = 0 }
	s.convoy = s.convoy or { ships = { {}, {}, {} }, n = 0 }
	s.vil = s.vil or { freed = {}, trip = false, day = 0, n = 0 }
	s.range = s.range or { day = 0, shots = {} }
	s.morse = s.morse or { day = 0, n = 0 }
	s.masc = s.masc or { own = {}, active = "", day = 0 }
	s.ops = s.ops or { day = 0, used = {}, run = {}, n = 0 }
	s.mines = s.mines or { day = 0, n = 0, state = "idle", grid = "", won = 0 }
	s._mines = s._mines or ""
	s.agift = s.agift or { list = {}, seq = 0, n = 0 }
	s.atw = s.atw or { top = 0, day = 0, lost = 0 }
	s.airdrop = s.airdrop or { last = G.now(), seq = 0, n = 0, list = {} }
	s.wheel = s.wheel or { day = -1, free = false, paid = 0 }
	s.pass = s.pass or { season = -1, xp = 0, prem = false, free = {}, paid = {} }
	s.card = s.card or { last = -1, got = -1 }
	s.decor = s.decor or { own = {}, spots = {} }
	s.merchant = s.merchant or { day = -1, ref = 0, bought = {} }
	s.nation = s.nation or false
	s.allyTech = s.allyTech or {}
	s.honor = s.honor or 0
	s.allyDon = s.allyDon or { day = -1, n = 0 }
	s.arena = s.arena or { week = -1, pts = Data.ARENA_START, best = Data.ARENA_START, wins = 0, losses = 0, day = -1, tickets = Data.ARENA_TICKETS, bought = 0, seed = 0, oppSeed = -1, opp = {}, log = {} }
	s.intel = s.intel or {}
	if not s.mail then
		s.mail = {}
		G.mail(s, "Bem-vindo, Comandante!", "A Fenda do Tempo juntou líderes de três épocas em um só continente. Construa sua base, recrute comandantes e conquiste os Fortes. Aqui chegam recompensas e avisos do Estado-Maior.", { gems = 100, items = { sp15 = 2 } })
	end
	for _, h in s.heroes do
		h.talents = h.talents or { atk = 0, def = 0, log = 0 }
		h.gear = h.gear or {}
		h.gearLv = h.gearLv or {}
		h.skins = h.skins or {}
		h.skin = h.skin or false
	end
	return s
end

-- ======================================================================
-- Correio, missões diárias e conquistas
-- ======================================================================
function G.mail(s, title: string, text: string, rew)
	s.mail = s.mail or {}
	s.mailSeq = (s.mailSeq or 0) + 1
	table.insert(s.mail, 1, { id = s.mailSeq, t = G.now(), title = title, text = text, rew = rew or false, claimed = false, read = false })
	while #s.mail > Data.MAIL_MAX do
		table.remove(s.mail)
	end
end
function G.mailUnread(s): number
	local n = 0
	for _, m in s.mail or {} do
		if not m.read or (m.rew and not m.claimed) then
			n += 1
		end
	end
	return n
end

local function dailyReset(s)
	local d = G.dayNum()
	if s.daily.day ~= d then
		s.daily = { day = d, prog = {}, done = {}, chests = {} }
	end
end
-- conta progresso das missões diárias (e dos eventos)
function G.track(s, key: string, n: number?)
	n = n or 1
	dailyReset(s)
	if Data.DAILY_BY_ID[key] then
		s.daily.prog[key] = (s.daily.prog[key] or 0) + n
	end
	G.evAdd(s, key, n)
	if G.eventTrack then
		G.eventTrack(s, key, n)
	end
end

-- ---------- eventos semanais ----------
function G.weekNum(t: number?): number
	-- 01/01/1970 foi quinta; +3 dias faz a semana virar na segunda 00:00 UTC
	return math.floor(((t or G.now()) + 3 * 86400) / 604800)
end
function G.eventOf(wk: number)
	return Data.EVENTS[wk % #Data.EVENTS + 1]
end
function G.event(s)
	return G.eventOf(G.weekNum())
end
function G.eventEnds(): number
	return (G.weekNum() + 1) * 604800 - 3 * 86400
end
function G.eventReset(s)
	local wk = G.weekNum()
	local e = s.event
	if not e then
		e = { wk = -1, pts = 0, got = {}, pw = 0 }
		s.event = e
	end
	if e.wk ~= wk then
		-- baús que ficaram para trás vão pelo correio
		if e.wk >= 0 then
			local ev = G.eventOf(e.wk)
			for i, tier in Data.EVENT_TIERS do
				if e.pts >= tier.pts and not e.got["t" .. i] then
					G.mail(s, "Baú do evento " .. ev.name, "Você alcançou " .. tier.pts .. " pontos e não abriu este baú. Aqui está!", tier.rew)
				end
			end
		end
		s.event = { wk = wk, pts = 0, got = {}, pw = G.power(s), last = e.wk >= 0 and { wk = e.wk, pts = e.pts } or nil }
	end
end
function G.evAdd(s, key: string, n: number?)
	G.eventReset(s)
	local per = G.event(s).pts[key]
	if per and (n or 1) > 0 then
		s.event.pts += math.floor(per * (n or 1) + 0.5)
	end
end
-- poder ganho desde a última olhada (perdas não tiram pontos)
local function eventPower(s)
	G.eventReset(s)
	local p = G.power(s)
	local e = s.event
	if p > (e.pw or 0) then
		G.evAdd(s, "power", p - (e.pw or 0))
	end
	e.pw = p
end
G.eventPower = eventPower
function G.eventReady(s): number
	local n = 0
	for i, tier in Data.EVENT_TIERS do
		if s.event and s.event.pts >= tier.pts and not s.event.got["t" .. i] then
			n += 1
		end
	end
	return n
end
function G.eventRankRew(pos: number)
	for _, r in Data.EVENT_RANK_REW do
		if pos <= r.upTo then
			return r.rew
		end
	end
	return nil
end
function G.dailyPts(s): number
	local p = 0
	for id in s.daily.done do
		local d = Data.DAILY_BY_ID[id]
		if d then
			p += d.pts
		end
	end
	return p
end
function G.achValue(s, id: string): number
	local a = Data.ACH_BY_ID[id]
	if not a then
		return 0
	end
	local st = a.stat
	if st == "hq" then
		return G.castle(s)
	elseif st == "power" then
		return G.power(s)
	elseif st == "heroes" then
		return #s.heroes
	elseif st == "league" then
		return s.arena and math.max(s.stats.league or 1, Data.league(s.arena.best)) or 1
	elseif st == "research" then
		local n = 0
		for _, v in s.research do
			n += v
		end
		return n
	end
	return s.stats[st] or 0
end
-- próximo degrau de uma conquista (nil = completa)
function G.achNext(s, id: string): number?
	local a = Data.ACH_BY_ID[id]
	local done = s.ach[id] or 0
	if done >= #a.tiers then
		return nil
	end
	return done + 1
end
function G.achReady(s): number
	local n = 0
	for _, a in Data.ACHIEVEMENTS do
		local i = G.achNext(s, a.id)
		if i and G.achValue(s, a.id) >= a.tiers[i] then
			n += 1
		end
	end
	return n
end
function G.dailyReady(s): number
	dailyReset(s)
	local n = 0
	for _, d in Data.DAILY do
		if not s.daily.done[d.id] and (s.daily.prog[d.id] or 0) >= d.n then
			n += 1
		end
	end
	local pts = G.dailyPts(s)
	for i, c in Data.DAILY_CHESTS do
		if pts >= c.pts and not s.daily.chests["c" .. i] then
			n += 1
		end
	end
	return n
end

-- ======================================================================
-- Consultas
-- ======================================================================
function G.lvl(s, id: string): number
	local b = s.b[id]
	return (b and b.lvl) or 0
end
function G.rlv(s, id: string): number
	return s.research[id] or 0
end
function G.rbonus(s, id: string): number
	return G.rlv(s, id) * Data.RESEARCH_BY_ID[id].per
end
function G.castle(s): number
	return G.lvl(s, "hq")
end
function G.vipLevel(s): number
	local v = 0
	for i, need in Data.VIP_PTS do
		if s.vip.pts >= need then
			v = i - 1
		end
	end
	return v
end
function G.vipNext(s): number?
	local v = G.vipLevel(s)
	return Data.VIP_PTS[v + 2]
end
function G.perks(s)
	return Data.vipPerks(G.vipLevel(s))
end
-- soma dos bônus de território ativos (Fortes/Capital)
function G.npcAlly(tag): boolean
	return type(tag) == "string" and U.find(Data.ALLIANCES, function(x)
		return x.tag == tag
	end) ~= nil
end
function G.realAlly(s): boolean
	return type(s.alliance) == "string" and not G.npcAlly(s.alliance)
end
function G.terr(s, key: string): number
	local t, n = G.now(), 0
	local kf = s.kforts
	for _, fo in Data.FORTS do
		local u = s.territory[fo.id]
		if (u and u > t) or (kf and G.realAlly(s) and kf[fo.id] == s.alliance) then
			n += fo.buff[key] or 0
		end
	end
	return n + G.allyTechBonus(s, key) + G.nationBonus(s, key) + G.relicBonus(s, key) + G.mascotBonus(s, key) + G.paradeBonus(s, key) + G.spaceBonus(s, key) + G.histBonus(key) - (key == "prod" and G.burning(s) and Data.FIRE_PROD or 0)
end
-- base pegando fogo depois de uma defesa perdida
function G.burning(s): boolean
	return (s.burnUntil or 0) > G.now()
end
-- Corrida Espacial: soma dos bônus dos lançamentos feitos
function G.spaceBonus(s, key: string): number
	local n = 0
	for i = 1, (s.space and s.space.stage or 0) do
		n += Data.SPACE[i].bonus[key] or 0
	end
	return n
end
-- Desfile Militar: moral alto por algumas horas
function G.paradeBonus(s, key: string): number
	local pa = s.parade
	if pa and G.now() < (pa.untilT or 0) then
		return Data.PARADE_BONUS[key] or 0
	end
	return 0
end
-- Museu de Guerra: bônus das relíquias e das coleções completas
function G.relicBonus(s, key: string): number
	local mu = s.museum
	if not mu then
		return 0
	end
	local v = 0
	local perEra = { 0, 0, 0 }
	for id, lv in mu.own do
		local r = Data.RELIC_BY_ID[id]
		local l = math.clamp(tonumber(lv) or 0, 0, Data.RELIC_MAX)
		if r and l > 0 then
			perEra[r.era] += 1
			if r.key == key then
				v += Data.RELIC_RARITY[r.rar].per * l
			end
		end
	end
	for _, st in Data.RELIC_SETS do
		if perEra[st.era] >= 5 then
			v += st.bonus[key] or 0
		end
	end
	return v
end
-- sorteia uma relíquia (raridade pelo peso, depois uma peça dessa raridade); repetida vira fragmentos
function G.relicRoll(s, source: string): any
	local src = Data.RELIC_SOURCE_BY_ID[source]
	if not src or math.random() >= src.chance then
		return nil
	end
	local total = 0
	for _, rr in Data.RELIC_RARITY do
		total += rr.w
	end
	local x, rar = math.random() * total, 1
	for i, rr in Data.RELIC_RARITY do
		x -= rr.w
		if x < 0 then
			rar = i
			break
		end
	end
	local pool = {}
	for _, r in Data.RELICS do
		if r.rar == rar then
			table.insert(pool, r)
		end
	end
	local r = pool[math.random(1, #pool)]
	local mu = s.museum
	local res: any = { id = r.id }
	if (mu.own[r.id] or 0) > 0 then
		local f = Data.RELIC_RARITY[rar].dup
		mu.frag += f
		res.frag = f
	else
		mu.own[r.id] = 1
		res.new = true
	end
	return res
end
-- texto curto para relatórios e avisos
function G.relicText(res): string
	local r = Data.RELIC_BY_ID[res.id]
	if res.new then
		return "Relíquia para o Museu: " .. r.ic .. " " .. r.name .. "!"
	end
	return "Relíquia repetida (" .. r.name .. "): +" .. res.frag .. " fragmentos"
end
-- aviso da relíquia; peça nova abre a vitrine animada no cliente
function G.relicNote(s, res)
	emit(s, G.relicText(res), "good", nil, res.new and { t = "relic", id = res.id } or nil)
end
function G.nationBonus(s, key: string): number
	local na = s.nation and Data.NATION_BY_ID[s.nation]
	return na and (na.bonus[key] or 0) or 0
end
-- bônus da tecnologia da aliança (só em aliança de jogadores)
function G.allyTechBonus(s, key: string): number
	if not G.realAlly(s) or type(s.allyTech) ~= "table" then
		return 0
	end
	local n = 0
	for _, t in Data.ALLY_TECH do
		if t.key == key then
			n += (tonumber(s.allyTech[t.id]) or 0) * t.per
		end
	end
	return n
end
-- níveis vindos do documento da aliança: { id = { lvl, pts } } → { id = lvl }
function G.setAllyTech(s, tech)
	local out = {}
	if type(tech) == "table" then
		for _, t in Data.ALLY_TECH do
			local e = tech[t.id]
			local lv = type(e) == "table" and tonumber(e.lvl) or 0
			if lv and lv > 0 then
				out[t.id] = math.clamp(math.floor(lv), 0, t.max)
			end
		end
	end
	s.allyTech = out
end
function G.donateLeft(s): number
	local d = G.dayNum()
	if s.allyDon.day ~= d then
		s.allyDon.day, s.allyDon.n = d, 0
	end
	return Data.ALLY_DON_MAX - s.allyDon.n
end
-- cobra uma doação (o servidor depois soma os pontos no documento da aliança)
-- roll: número de 0 a 1 para o crítico (o servidor sorteia)
function G.donatePay(s, roll: number)
	if not G.realAlly(s) then
		return "Entre numa aliança de jogadores"
	end
	if G.donateLeft(s) <= 0 then
		return "Limite de doações de hoje (" .. Data.ALLY_DON_MAX .. ")"
	end
	local cost = Data.allyDonateCost(G.castle(s))
	for r, v in cost do
		if (s.res[r] or 0) < v then
			return "Recursos insuficientes"
		end
	end
	for r, v in cost do
		s.res[r] -= v
	end
	local mult, acc = 1, 0
	for _, c in Data.ALLY_DON_CRIT do
		acc += c.chance
		if roll < acc then
			mult = c.mult
			break
		end
	end
	local pts = Data.ALLY_DON_PTS * mult
	local honor = math.floor(pts / 10)
	s.allyDon.n += 1
	s.honor += honor
	return nil, { pts = pts, honor = honor, mult = mult, cost = cost }
end
-- devolve uma doação que não chegou na aliança (falha do DataStore)
function G.donateRefund(s, r)
	for k, v in r.cost do
		s.res[k] += v
	end
	s.allyDon.n = math.max(0, s.allyDon.n - 1)
	s.honor = math.max(0, s.honor - r.honor)
end
-- soma pontos numa tecnologia do documento (sobe de nível quando completa)
function G.techAdd(tech, id: string, pts: number): (number, number)
	local def = Data.ALLY_TECH_BY_ID[id]
	local e = tech[id] or { lvl = 0, pts = 0 }
	tech[id] = e
	local before = e.lvl
	if e.lvl >= def.max then
		return before, e.lvl
	end
	e.pts += pts
	while e.lvl < def.max and e.pts >= Data.allyTechNeed(e.lvl) do
		e.pts -= Data.allyTechNeed(e.lvl)
		e.lvl += 1
	end
	if e.lvl >= def.max then
		e.pts = 0
	end
	return before, e.lvl
end
function G.maxMarches(s): number
	return math.min(7, 1 + math.floor(G.castle(s) / 4) + G.perks(s).marches)
end
function G.heroMaxLvl(s): number
	return math.min(60, 5 + G.lvl(s, "command") * 3)
end
function G.hospitalCapS(s): number
	return Data.hospitalCap(G.lvl(s, "hospital"))
end
function G.sumTroops(t): number
	return U.sum(t)
end
function G.troopPower(t): number
	local p = 0
	for k, n in t or {} do
		p += n * Data.troopDef(k).power
	end
	return p
end
function G.buildSpeed(s): number
	return 1 + G.rbonus(s, "build") + G.perks(s).build + G.terr(s, "build")
end
function G.trainSpeed(s): number
	return 1 + G.rbonus(s, "drill") + G.perks(s).train + G.terr(s, "train")
end
function G.researchSpeed(s): number
	return 1 + G.perks(s).research
end
function G.slotRate(s, slotId: string): number
	local sl = Data.SLOT_BY_ID[slotId]
	local b = Data.BUILDINGS[sl.type]
	if not b.prod then
		return 0
	end
	local bonus = ({ food = "agri", steel = "metal", oil = "refine", gold = "economy" })[b.prod]
	return Data.prodRate(G.lvl(s, slotId)) * Data.PROD_MUL[b.prod] * (1 + G.rbonus(s, bonus) + G.perks(s).prod + G.terr(s, "prod"))
end
function G.totalRate(s, res: string): number
	local n = 0
	for _, sl in Data.SLOTS do
		if Data.BUILDINGS[sl.type].prod == res then
			n += G.slotRate(s, sl.id)
		end
	end
	return n
end
function G.power(s): number
	local p = 0
	for id, b in s.b do
		local sl = Data.SLOT_BY_ID[id]
		if sl then
			p += Data.BUILDINGS[sl.type].power * b.lvl * (1 + b.lvl * 0.15)
		end
	end
	p += G.troopPower(s.troops) * 4
	for _, m in s.marches do
		p += G.troopPower(m.troops) * 4
	end
	for _, v in s.research do
		p += v * 120
	end
	for _, id in (s.decor and s.decor.spots or {}) do
		local d = Data.DECOR_BY_ID[id]
		p += d and d.power or 0
	end
	for _, h in s.heroes do
		p += h.lvl * 40 + h.stars * 300
		for _ in h.gear do
			p += 150
		end
	end
	return math.floor(p)
end
function G.heroData(s, id: string)
	for _, h in s.heroes do
		if h.id == id then
			return h
		end
	end
	return nil
end
function G.heroBusy(s, id: string): boolean
	for _, m in s.marches do
		if m.hero == id or m.hero2 == id then
			return true
		end
	end
	for _, r in s.rallies or {} do
		if r.hero == id then
			return true
		end
	end
	return G.opsBusy ~= nil and G.opsBusy(s, id)
end

-- Bônus total do comandante numa chave (ex.: "atk_inf", "gather", "march", "leader"):
-- habilidade base (cresce com nível/estrelas) + peças de conjunto + bônus de conjunto.
function G.heroBonus(hd, key: string): number
	if not hd then
		return 0
	end
	local h = Data.heroById(hd.id)
	local k = (1 + 0.03 * (hd.lvl - 1)) * (1 + 0.1 * hd.stars)
	local v = (h.bonus[key] or 0) * k
	-- uniforme vestido: bônus de ataque e defesa geral
	local sk = type(hd.skin) == "string" and Data.SKIN_BY_ID[hd.skin]
	if sk and (key == "atk_all" or key == "def_all") then
		v += sk.bonus
	end
	local counts = {}
	local gl = type(hd.gearLv) == "table" and hd.gearLv or {}
	for slot, setId in hd.gear do
		local set = Data.SETS[setId]
		if set then
			local up = math.clamp(tonumber(gl[slot]) or 0, 0, Data.GEAR_UP_MAX)
			v += (set.piece[key] or 0) * (1 + Data.GEAR_UP_BONUS * up)
			counts[setId] = (counts[setId] or 0) + 1
		end
	end
	for setId, n in counts do
		local set = Data.SETS[setId]
		if n >= 2 then
			v += set.set2[key] or 0
		end
		if n >= 4 then
			v += set.set4[key] or 0
		end
	end
	return v
end
local function heroB(hd, stat: string, ty: string): number
	if not hd then
		return 0
	end
	local v = G.heroBonus(hd, stat .. "_" .. ty) + G.heroBonus(hd, stat .. "_all")
	local tl = hd.talents or {}
	if stat == "atk" then
		v += 0.01 * (tl.atk or 0)
	elseif stat == "def" then
		v += 0.01 * (tl.def or 0)
	elseif stat == "hp" then
		v += 0.005 * (tl.def or 0)
	end
	return v
end
G.heroB = heroB
function G.leadership(s, hd): number
	return math.floor((500 + hd.lvl * 120 + hd.stars * 400) * (1 + G.rbonus(s, "radio") + G.perks(s).leader + G.heroBonus(hd, "leader") + 0.015 * (hd.talents.log or 0)))
end
function G.talentPoints(hd): number
	local spent = (hd.talents.atk or 0) + (hd.talents.def or 0) + (hd.talents.log or 0)
	return (hd.lvl - 1) + hd.stars * 2 - spent
end

function G.canAfford(s, cost): boolean
	for r, v in cost do
		local have = if r == "gems" then s.gems else s.res[r]
		if (have or 0) < v then
			return false
		end
	end
	return true
end
function G.pay(s, cost)
	for r, v in cost do
		if r == "gems" then
			s.gems -= v
		else
			s.res[r] -= v
		end
	end
end
function G.give(s, rew)
	for r, v in rew do
		if r == "gems" then
			s.gems += v
		elseif r == "items" then
			for it, n in v do
				s.items[it] = (s.items[it] or 0) + n
			end
		elseif s.res[r] ~= nil then
			s.res[r] += v
		end
	end
end
-- soma uma recompensa em outra (para mostrar o total de vários resgates)
function G.addRew(into, rew)
	for r, v in rew do
		if r == "items" then
			into.items = into.items or {}
			for it, n in v do
				into.items[it] = (into.items[it] or 0) + n
			end
		elseif type(v) == "number" then
			into[r] = (into[r] or 0) + v
		end
	end
	return into
end
function G.shielded(s): boolean
	return s.shieldUntil > G.now()
end

-- ======================================================================
-- Construção
-- ======================================================================
function G.buildReq(s, slotId: string)
	local sl = Data.SLOT_BY_ID[slotId]
	local nxt = G.lvl(s, slotId) + 1
	local c = G.castle(s)
	local out = {}
	if c < sl.unlock then
		table.insert(out, { ok = false, text = "Quartel-General nível " .. sl.unlock })
	end
	if sl.type == "hq" then
		if nxt >= 3 then
			table.insert(out, { ok = G.lvl(s, "defense") >= nxt - 1, text = "Fortificações nível " .. (nxt - 1) })
		end
	else
		table.insert(out, { ok = c >= nxt, text = "Quartel-General nível " .. nxt })
	end
	if nxt > Data.BUILDINGS[sl.type].max then
		table.insert(out, { ok = false, text = "Nível máximo" })
	end
	return out
end
function G.buildingInQueue(s, slotId: string)
	for i, q in s.builders do
		if q and q.slot == slotId then
			return q, i
		end
	end
	return nil, nil
end
function G.startBuild(s, slotId: string): string?
	local sl = Data.SLOT_BY_ID[slotId]
	if not sl then
		return "Terreno inválido"
	end
	local nxt = G.lvl(s, slotId) + 1
	if G.buildingInQueue(s, slotId) then
		return "Já em construção"
	end
	local free = nil
	for i, q in s.builders do
		if not q then
			free = i
			break
		end
	end
	if not free then
		return "Todos os construtores estão ocupados"
	end
	for _, r in G.buildReq(s, slotId) do
		if not r.ok then
			return "Requisitos não atendidos: " .. r.text
		end
	end
	local cost = Data.buildCost(sl.type, nxt)
	if not G.canAfford(s, cost) then
		return "Recursos insuficientes"
	end
	G.pay(s, cost)
	local t = Data.buildTime(sl.type, nxt) / G.buildSpeed(s)
	local now = G.now()
	s.builders[free] = { slot = slotId, to = nxt, start = now, ["end"] = now + t, helps = 0, ask = false, label = Data.BUILDINGS[sl.type].name .. " Nv " .. nxt }
	return nil
end
function G.collect(s, slotId: string): number
	local sl = Data.SLOT_BY_ID[slotId]
	local b = s.b[slotId]
	if not sl or not b then
		return 0
	end
	local res = Data.BUILDINGS[sl.type].prod
	if not res or (b.acc or 0) < 1 then
		return 0
	end
	local v = math.floor(b.acc)
	s.res[res] += v
	b.acc -= v
	s.stats.collected += v
	return v
end
function G.collectAll(s)
	local out = {}
	for _, sl in Data.SLOTS do
		local res = Data.BUILDINGS[sl.type].prod
		if res then
			local v = G.collect(s, sl.id)
			if v > 0 then
				out[res] = (out[res] or 0) + v
			end
		end
	end
	return out
end

-- ======================================================================
-- Treino / cura / pesquisa
-- ======================================================================
function G.trainCost(key: string, n: number)
	local o = {}
	for r, v in Data.troopDef(key).cost do
		o[r] = v * n
	end
	return o
end
function G.trainTime(s, key: string, n: number): number
	return Data.troopDef(key).time * n / G.trainSpeed(s)
end
function G.tierUnlocked(s, ty: string, tier: number): boolean
	return G.lvl(s, Data.TRAIN_BUILDING[ty]) >= ({ 1, 5, 10 })[tier]
end
function G.trainCapS(s, ty: string): number
	return Data.trainCap(math.max(1, G.lvl(s, Data.TRAIN_BUILDING[ty])))
end
function G.startTrain(s, key: string, n: number): string?
	local ty = Data.troopType(key)
	if not Data.TRAIN_BUILDING[ty] then
		return "Tropa inválida"
	end
	if s.training[ty] then
		return "Já há tropas em treinamento aqui"
	end
	if G.lvl(s, Data.TRAIN_BUILDING[ty]) < 1 then
		return "Construa o edifício primeiro"
	end
	if not G.tierUnlocked(s, ty, Data.troopTier(key)) then
		return "Nível bloqueado"
	end
	n = math.clamp(math.floor(n), 1, G.trainCapS(s, ty))
	local cost = G.trainCost(key, n)
	if not G.canAfford(s, cost) then
		return "Recursos insuficientes"
	end
	G.pay(s, cost)
	local now = G.now()
	s.training[ty] = { key = key, n = n, start = now, ["end"] = now + G.trainTime(s, key, n), helps = 0, ask = false, label = n .. " " .. Data.troopName(key) }
	G.evAdd(s, "trainPow", n * Data.troopTier(key))
	return nil
end
-- Promoção: tropas de um nível sobem para um nível maior pagando só a diferença
-- de custo e de tempo. Usa a fila de treino do prédio; as tropas saem do exército
-- enquanto são promovidas e voltam no nível novo.
function G.promoteCost(from: string, to: string, n: number)
	local o = {}
	local a, b = Data.troopDef(from).cost, Data.troopDef(to).cost
	for r, v in b do
		local d = v - (a[r] or 0)
		if d > 0 then
			o[r] = d * n
		end
	end
	return o
end
function G.promoteTime(s, from: string, to: string, n: number): number
	return math.max(1, (Data.troopDef(to).time - Data.troopDef(from).time) * n / G.trainSpeed(s))
end
function G.startPromote(s, from: string, to: string, n: number): string?
	local ty = Data.troopType(from)
	if Data.troopType(to) ~= ty or not Data.TRAIN_BUILDING[ty] then
		return "Tropa inválida"
	end
	if Data.troopTier(to) <= Data.troopTier(from) then
		return "Escolha um nível maior"
	end
	if s.training[ty] then
		return "Já há tropas em treinamento aqui"
	end
	if not G.tierUnlocked(s, ty, Data.troopTier(to)) then
		return "Nível bloqueado"
	end
	local have = s.troops[from] or 0
	n = math.min(math.floor(n), have, G.trainCapS(s, ty))
	if n < 1 then
		return "Nenhuma tropa para promover"
	end
	local cost = G.promoteCost(from, to, n)
	if not G.canAfford(s, cost) then
		return "Recursos insuficientes"
	end
	G.pay(s, cost)
	s.troops[from] = have - n
	local now = G.now()
	s.training[ty] = { key = to, from = from, n = n, start = now, ["end"] = now + G.promoteTime(s, from, to, n), helps = 0, ask = false, label = "Promovendo " .. n .. " para T" .. Data.troopTier(to) }
	G.evAdd(s, "trainPow", n * (Data.troopTier(to) - Data.troopTier(from)))
	return nil
end
function G.healCost(w)
	local o = {}
	for k, n in w do
		for r, v in Data.troopDef(k).cost do
			o[r] = (o[r] or 0) + math.ceil(v * n * 0.3)
		end
	end
	return o
end
function G.startHeal(s): string?
	if s.healQ then
		return "Já há tropas sendo curadas"
	end
	local n = G.sumTroops(s.wounded)
	if n <= 0 then
		return "Nenhuma tropa ferida"
	end
	local cost = G.healCost(s.wounded)
	if not G.canAfford(s, cost) then
		return "Recursos insuficientes"
	end
	G.pay(s, cost)
	local t = 0
	for k, v in s.wounded do
		t += v * Data.troopDef(k).time * 0.4
	end
	t /= 1 + G.rbonus(s, "medicine")
	local now = G.now()
	s.healQ = { troops = s.wounded, start = now, ["end"] = now + t, helps = 0, ask = false, label = "Curando " .. n .. " tropas" }
	s.wounded = {}
	return nil
end
function G.startResearch(s, id: string): string?
	if s.researchQ then
		return "Já há uma pesquisa em andamento"
	end
	local r = Data.RESEARCH_BY_ID[id]
	if not r then
		return "Pesquisa inválida"
	end
	local nxt = G.rlv(s, id) + 1
	if nxt > Data.RESEARCH_MAX then
		return "Nível máximo"
	end
	if G.lvl(s, "lab") < nxt then
		return "Centro de Pesquisa nível " .. nxt .. " necessário"
	end
	local cost = Data.researchCost(r, nxt)
	if not G.canAfford(s, cost) then
		return "Recursos insuficientes"
	end
	G.pay(s, cost)
	local now = G.now()
	s.researchQ = { id = id, to = nxt, start = now, ["end"] = now + Data.researchTime(r, nxt) / G.researchSpeed(s), helps = 0, ask = false, label = r.name .. " Nv " .. nxt }
	return nil
end

-- ======================================================================
-- Filas: acelerar, terminar grátis, pedir ajuda
-- ======================================================================
function G.queues(s)
	local out = {}
	for i, q in s.builders do
		table.insert(out, { kind = "build", i = i, q = q or nil, title = "Construtor " .. i })
	end
	for _, ty in Data.TROOP_TYPES do
		if s.training[ty] then
			table.insert(out, { kind = "train", i = ty, q = s.training[ty], title = Data.TROOP_NAME[ty] })
		end
	end
	if s.researchQ then
		table.insert(out, { kind = "research", i = 0, q = s.researchQ, title = "Pesquisa" })
	end
	if s.healQ then
		table.insert(out, { kind = "heal", i = 0, q = s.healQ, title = "Hospital" })
	end
	return out
end
function G.getQueue(s, kind: string, i: any)
	if kind == "build" then
		return s.builders[tonumber(i) or 0] or nil
	elseif kind == "train" then
		return s.training[i]
	elseif kind == "research" then
		return s.researchQ or nil
	elseif kind == "heal" then
		return s.healQ or nil
	end
	return nil
end
function G.maxHelps(s): number
	if not s.alliance then
		return 0
	end
	return 3 + G.lvl(s, "embassy") * 2 + G.perks(s).helps
end
function G.gemCost(secLeft: number): number
	return math.max(1, math.ceil(secLeft / 20))
end

-- ======================================================================
-- Comandantes: recrutar, XP, estrelas, talentos, equipamento
-- ======================================================================
function G.recruit(s, how: string)
	local now = G.now()
	if how == "free" then
		if s.recruitFree > now then
			return nil, "Recrutamento grátis ainda não disponível"
		end
		s.recruitFree = now + 10 * 60
	elseif how == "token" then
		if (s.items.token or 0) < 1 then
			return nil, "Sem Ordens de Convocação"
		end
		s.items.token -= 1
	elseif how == "gems" then
		if s.gems < Data.RECRUIT_GEMS then
			return nil, "Diamantes insuficientes"
		end
		s.gems -= Data.RECRUIT_GEMS
	else
		return nil, "Opção inválida"
	end
	-- sorteio com as chances mostradas no painel
	local x, acc, rar = math.random(), 0, 0
	for _, o in Data.RECRUIT_ODDS do
		acc += o.p
		if x < acc then
			rar = o.rarity
			break
		end
	end
	local pool = U.filter(Data.HEROES, function(h)
		return h.rarity == rar and not h.vipOnly
	end)
	local hero = pick(pool)
	local have = G.heroData(s, hero.id)
	if have then
		local m = 10 * (rar + 1)
		have.medals += m
		return { hero = hero.id, dup = true, medals = m }, nil
	end
	table.insert(s.heroes, newHero(hero.id))
	return { hero = hero.id, dup = false }, nil
end
function G.addXp(s, hd, xp: number): number
	hd.xp += xp
	local up = 0
	local cap = G.heroMaxLvl(s)
	while hd.lvl < cap and hd.xp >= Data.heroXpNeed(hd.lvl) do
		hd.xp -= Data.heroXpNeed(hd.lvl)
		hd.lvl += 1
		up += 1
	end
	if hd.lvl >= cap then
		hd.xp = math.min(hd.xp, Data.heroXpNeed(hd.lvl))
	end
	return up
end
function G.starUp(s, hd): string?
	if hd.stars >= 5 then
		return "Estrelas no máximo"
	end
	local c = Data.STAR_COST[hd.stars + 1]
	if hd.medals < c then
		return "Insígnias insuficientes"
	end
	hd.medals -= c
	hd.stars += 1
	return nil
end
function G.gearFree(s, setId: string, slotId: string): number
	local key = setId .. ":" .. slotId
	local used = 0
	for _, h in s.heroes do
		if h.gear[slotId] == setId then
			used += 1
		end
	end
	return (s.gear[key] or 0) - used
end

-- ======================================================================
-- Combate (rodadas simultâneas, triângulo de tropas, habilidade a cada 3 rodadas)
-- ======================================================================
-- composição de um exército para o replay 3D: total por tipo e o maior nível presente
function G.armyMix(troops)
	local mix = { inf = 0, art = 0, tnk = 0, t = 1 }
	for k, n in troops or {} do
		local ty = Data.troopType(k)
		if type(n) == "number" and n > 0 and Data.TROOPS[ty] then
			mix[ty] += n
			mix.t = math.max(mix.t, math.clamp(Data.troopTier(k), 1, 3))
		end
	end
	return mix
end
function G.battle(A, D)
	local sides = {}
	for si, sd in { A, D } do
		local stacks = {}
		local m = sd.mods or {}
		for _, k in Data.TROOP_KEYS do
			local n = sd.troops[k] or 0
			if n > 0 then
				local d = Data.troopDef(k)
				local ty = Data.troopType(k)
				table.insert(stacks, {
					k = k, ty = ty, n = n, n0 = n,
					atk = d.atk * (1 + (m.atk or 0) + heroB(sd.hero, "atk", ty) + Data.VICE_SHARE * heroB(sd.hero2, "atk", ty)),
					def = d.def * (1 + (m.def or 0) + heroB(sd.hero, "def", ty) + Data.VICE_SHARE * heroB(sd.hero2, "def", ty)),
					hp = d.hp * (1 + (m.hp or 0) + heroB(sd.hero, "hp", ty) + Data.VICE_SHARE * heroB(sd.hero2, "hp", ty)),
				})
			end
		end
		local tot = 0
		for _, x in stacks do
			tot += x.n
		end
		sides[si] = { sd = sd, stacks = stacks, total0 = tot }
	end
	local function alive(side)
		local n = 0
		for _, x in side.stacks do
			n += x.n
		end
		return n
	end
	local round, log = 0, {}
	local K = 0.11
	-- linha do tempo para o replay: { vivos do atacante, vivos do defensor, habilidade (1 você, 2 inimigo, 3 ambos) }
	local tl = { { math.floor(alive(sides[1]) + 0.5), math.floor(alive(sides[2]) + 0.5), 0 } }
	while round < (A.maxRounds or 40) do
		round += 1
		local kills = { {}, {} }
		local skillFlag = 0
		for si = 1, 2 do
			local me, foe = sides[si], sides[3 - si]
			local foeN = alive(foe)
			if foeN > 0 then
				local heroDef = me.sd.hero and Data.heroById(me.sd.hero.id)
				local skill = (heroDef and round % 3 == 0) and heroDef.skill.mult or 1
				if skill > 1 then
					skillFlag += si
				end
				if skill > 1 and round <= 9 then
					table.insert(log, (si == 1 and "Você" or "Inimigo") .. ": " .. heroDef.skill.name .. " (rodada " .. round .. ")")
				end
				-- vice-comandante: a própria habilidade, num ritmo mais lento
				local viceDef = me.sd.hero2 and Data.heroById(me.sd.hero2.id)
				if viceDef and round % Data.VICE_SKILL_EVERY == 0 then
					skill *= viceDef.skill.mult
					if skillFlag < si then
						skillFlag += si
					end
					if round <= 12 then
						table.insert(log, (si == 1 and "Você" or "Inimigo") .. " (vice): " .. viceDef.skill.name .. " (rodada " .. round .. ")")
					end
				end
				for _, a in me.stacks do
					if a.n > 0 then
						for bi, b in foe.stacks do
							if b.n > 0 then
								local share = b.n / foeN
								local ctr = (Data.COUNTER[a.ty] == b.ty and 1.3) or (Data.COUNTER[b.ty] == a.ty and 0.8) or 1
								local dmg = a.n * a.atk * share * ctr * skill * (a.atk / (a.atk + b.def)) * K
								kills[3 - si][bi] = (kills[3 - si][bi] or 0) + dmg / b.hp
							end
						end
					end
				end
			end
		end
		for si = 1, 2 do
			for bi, k in kills[si] do
				local b = sides[si].stacks[bi]
				b.n = math.max(0, b.n - k)
			end
		end
		table.insert(tl, { math.floor(alive(sides[1]) + 0.5), math.floor(alive(sides[2]) + 0.5), skillFlag })
		local fa = alive(sides[1]) / math.max(1, sides[1].total0)
		local fd = alive(sides[2]) / math.max(1, sides[2].total0)
		if fa < 0.3 or fd < 0.3 then
			break
		end
	end
	local fa = alive(sides[1]) / math.max(1, sides[1].total0)
	local fd = alive(sides[2]) / math.max(1, sides[2].total0)
	local win
	if sides[2].total0 == 0 then
		win = true
	elseif sides[1].total0 == 0 then
		win = false
	else
		win = fa >= fd
	end
	local res = {}
	for i, side in sides do
		local left, lost = {}, {}
		for _, x in side.stacks do
			local l = math.floor(x.n + 0.5)
			left[x.k] = l
			lost[x.k] = x.n0 - l
		end
		res[i] = { left = left, lost = lost }
	end
	return { win = win, rounds = round, att = res[1], def = res[2], log = log, tl = tl, mix = { G.armyMix(A.troops), G.armyMix(D.troops) } }
end

-- ======================================================================
-- Mundo: nações rivais, recursos, inimigos, Fortes e Capital
-- ======================================================================
local function aiTroops(lvl: number, mult: number)
	local n = math.floor(80 * 1.45 ^ lvl * mult + 0.5)
	local tier = (lvl < 5 and 1) or (lvl < 9 and 2) or 3
	return { ["inf" .. tier] = math.floor(n * 0.45 + 0.5), ["art" .. tier] = math.floor(n * 0.3 + 0.5), ["tnk" .. tier] = math.floor(n * 0.25 + 0.5) }
end
G.aiTroops = aiTroops
local function aiStash(lvl: number)
	local o = {}
	for _, r in Data.RES do
		o[r] = math.floor(1500 * lvl * Data.PROD_MUL[r] * rnd(0.8, 1.4))
	end
	return o
end
-- tropas do acampamento na hora da batalha (o Apoio Aéreo troca esta função)
function G.monFoe(_s, _o, lvl: number)
	return G.monsterTroops(lvl)
end
function G.monsterTroops(lvl: number)
	local n = math.floor(28 * 1.45 ^ (lvl - 1) + 0.5)
	local tier = (lvl <= 3 and 1) or (lvl <= 8 and 2) or 3
	local kind = Data.monsterKind(lvl).kind
	local mix = ({ militia = { 0.6, 0.25, 0.15 }, convoy = { 0.3, 0.2, 0.5 }, bunker = { 0.4, 0.5, 0.1 }, colossus = { 0.2, 0.3, 0.5 } })[kind]
	local t = {}
	for i, ty in Data.TROOP_TYPES do
		t[ty .. tier] = math.max(1, math.floor(n * mix[i] + 0.5))
	end
	return t
end
function G.fortTroops(fo)
	return aiTroops(fo.lvl, fo.capital and 1.6 or 1.2)
end

local function occupied(s, x: number, y: number): boolean
	local h = s.world.home
	if math.abs(x - h.x) < 3 and math.abs(y - h.y) < 3 then
		return true
	end
	for _, v in G.villages(s.world.seed) do
		if math.abs(v.x - x) < 2 and math.abs(v.y - y) < 2 then
			return true
		end
	end
	for _, o in s.world.objs do
		local r = (o.k == "ai" and 2) or (o.k == "fort" and (o.capital and 4 or 3)) or (o.k == "boss" and 3) or 1
		if math.abs(o.x - x) < r and math.abs(o.y - y) < r then
			return true
		end
	end
	return false
end
local function freeSpot(s, x: number, y: number)
	for r = 0, 7 do
		for _ = 1, 12 do
			local px, py = x + rint(-r, r), y + rint(-r, r)
			if G.walkable(s.world.seed, px, py) and not occupied(s, px, py) then
				return { x = px, y = py }
			end
		end
	end
	return nil
end
local function randSpot(s, minD: number, maxD: number)
	local c = Data.MAP / 2
	for _ = 1, 60 do
		local a, d = rnd(0, math.pi * 2), rnd(minD, maxD)
		local x, y = math.floor(c + math.cos(a) * d + 0.5), math.floor(c + math.sin(a) * d + 0.5)
		if G.walkable(s.world.seed, x, y) and not occupied(s, x, y) then
			return { x = x, y = y }
		end
	end
	return nil
end
G.randSpot = randSpot
local function spawnNode(s)
	local p = randSpot(s, 5, 34)
	if not p then
		return
	end
	local c = Data.MAP / 2
	local d = math.sqrt((p.x - c) ^ 2 + (p.y - c) ^ 2)
	local res = pick({ "food", "food", "steel", "steel", "oil", "gold" })
	-- anel interno (perto da Capital) tem os recursos mais ricos
	local lvl = math.clamp(math.floor(7 - d / 6 + rnd(-1, 1) + 0.5), 1, 6)
	table.insert(s.world.objs, { id = s.seq, k = "node", res = res, lvl = lvl, x = p.x, y = p.y, amt = 3000 * lvl + rint(0, 1000), busy = 0 })
	s.seq += 1
end
local function spawnMonster(s)
	local p = randSpot(s, 5, 34)
	if not p then
		return
	end
	local c = Data.MAP / 2
	local d = math.sqrt((p.x - c) ^ 2 + (p.y - c) ^ 2)
	local lvl = math.clamp(math.floor(13 - d / 2.8 + rnd(-1.5, 1.5) + 0.5), 1, 12)
	table.insert(s.world.objs, { id = s.seq, k = "mon", lvl = lvl, x = p.x, y = p.y })
	s.seq += 1
end

function genWorld(s, seed: number, uid: number?)
	local c = Data.MAP / 2
	local w = { seed = seed, objs = {}, home = { x = c, y = c } }
	s.world = w
	G.terrain(seed)
	-- Capital e Fortes (posições fixas em volta do centro)
	local names = U.copy(Data.AI_NAMES)
	for _, fo in Data.FORTS do
		table.insert(w.objs, { id = s.seq, k = "fort", fid = fo.id, x = c + fo.dx, y = c + fo.dy, lvl = fo.lvl, capital = fo.capital or nil, owner = pick(names), troops = G.fortTroops(fo) })
		s.seq += 1
	end
	-- sua base: no anel externo, num setor que depende da conta (o mesmo para todos verem)
	local a0 = uid and ((uid * 2654435761) % 4294967296) / 4294967296 * math.pi * 2 or rnd(0, math.pi * 2)
	w.home = { x = -99, y = -99 }
	for i = 0, 40 do
		local a = a0 + i * 0.4
		local d = 22 + ((i + (uid or 0)) % 9)
		local x, y = math.floor(c + math.cos(a) * d + 0.5), math.floor(c + math.sin(a) * d + 0.5)
		local ok = true
		for dx = -2, 2 do
			for dy = -2, 2 do
				if not G.walkable(seed, x + dx, y + dy) then
					ok = false
				end
			end
		end
		if ok and not occupied(s, x, y) then
			w.home = { x = x, y = y }
			break
		end
	end
	if w.home.x < 0 then
		w.home = { x = math.floor(c + math.cos(a0) * 22), y = math.floor(c + math.sin(a0) * 22) }
	end
	-- nações rivais
	for i = 1, 6 do
		local ang = i / 6 * math.pi * 2 + rnd(-0.3, 0.3)
		local dist = rnd(17, 30)
		local p = freeSpot(s, math.floor(c + math.cos(ang) * dist + 0.5), math.floor(c + math.sin(ang) * dist + 0.5))
		if p then
			local lvl = rint(3, 8)
			table.insert(w.objs, { id = s.seq, k = "ai", x = p.x, y = p.y, name = Data.AI_NAMES[i], color = Data.AI_COLORS[i], lvl = lvl, troops = aiTroops(lvl, 1), stash = aiStash(lvl), grow = rnd(0.8, 1.3) })
			s.seq += 1
		end
	end
	for _ = 1, 100 do
		spawnNode(s)
	end
	for _ = 1, 46 do
		spawnMonster(s)
	end
	return w
end
G.genWorld = genWorld

function G.objAt(s, id: number)
	for i, o in s.world.objs do
		if o.id == id then
			return o, i
		end
	end
	return nil, nil
end
local function removeObj(s, o, respawn: boolean)
	for i, x in s.world.objs do
		if x == o then
			table.remove(s.world.objs, i)
			break
		end
	end
	if respawn then
		if o.k == "node" then
			spawnNode(s)
		elseif o.k == "mon" then
			spawnMonster(s)
		end
	end
	s.worldVer = (s.worldVer or 0) + 1
end

-- ======================================================================
-- Trem Blindado: chefão diário do reino
-- ======================================================================
function G.bossReset(s)
	local d = G.dayNum()
	if s.boss.day ~= d then
		s.boss = { day = d, dmg = 0, hits = 0, got = {}, gk = false }
	end
	return s.boss
end
-- ataques ainda disponíveis hoje (conta as marchas já a caminho)
function G.bossHitsLeft(s): number
	local b = G.bossReset(s)
	local going = 0
	for _, m in s.marches do
		local o = G.objAt(s, m.target)
		if m.phase == "out" and o and o.k == "boss" then
			going += 1
		end
	end
	return math.max(0, Data.BOSS_HITS - b.hits - going)
end
-- posição do trem no dia: gira em volta da Capital, entre os Fortes (a mesma para todos)
function G.bossSpot(s, day: number)
	local c = Data.MAP / 2
	local a = (day * 2.39996) % (math.pi * 2)
	-- cabe o trem com os trilhos (11 x 3 quadrados) sem encostar em Fortes, bases ou montanhas
	local function fits(px: number, py: number): boolean
		for dx = -5, 5 do
			for dy = -1, 1 do
				if not G.walkable(s.world.seed, px + dx, py + dy) then
					return false
				end
			end
		end
		local h = s.world.home
		if math.abs(h.x - px) < 8 and math.abs(h.y - py) < 4 then
			return false
		end
		for _, o in s.world.objs do
			if o.k ~= "boss" then
				local rx = (o.k == "fort" and (o.capital and 10 or 8)) or ((o.k == "ai" or o.k == "pl") and 7) or 6
				local ry = (o.k == "fort" and (o.capital and 6 or 4)) or ((o.k == "ai" or o.k == "pl") and 4) or 2
				if math.abs(o.x - px) < rx and math.abs(o.y - py) < ry then
					return false
				end
			end
		end
		return true
	end
	for d = 9, 30 do
		for k = 0, 15 do
			local aa = a + k * 0.39
			local x, y = math.floor(c + math.cos(aa) * d + 0.5), math.floor(c + math.sin(aa) * d + 0.5)
			if fits(x, y) then
				return x, y
			end
		end
	end
	return math.floor(c + math.cos(a) * 9 + 0.5), math.floor(c + math.sin(a) * 9 + 0.5)
end
-- o trem do dia no mapa (troca à meia-noite UTC)
function G.bossEnsure(s)
	if not s.world or not s.world.objs or G.castle(s) < Data.BOSS_HQ then
		return
	end
	local d = G.dayNum()
	for i = #s.world.objs, 1, -1 do
		local o = s.world.objs[i]
		if o.k == "boss" then
			if o.day == d then
				return
			end
			table.remove(s.world.objs, i)
		end
	end
	local x, y = G.bossSpot(s, d)
	table.insert(s.world.objs, { id = s.seq, k = "boss", day = d, x = x, y = y, lvl = 10 })
	s.seq += 1
	s.worldVer = (s.worldVer or 0) + 1
end
-- dano do reino (o servidor preenche s._bossTotal com a soma do ranking)
function G.bossTotal(s): number
	local b = G.bossReset(s)
	return math.max(b.dmg, tonumber(s._bossTotal) or 0)
end
-- ======================================================================
-- Marchas (tempo de viagem curto: 5 a 30 segundos)
-- ======================================================================
function G.marchSpeed(s, troops, hd): number
	local sp = 9
	for k, n in troops do
		if n > 0 then
			sp = math.min(sp, Data.troopDef(k).speed)
		end
	end
	local talent = hd and 0.01 * (hd.talents.log or 0) or 0
	return sp * (1 + G.rbonus(s, "logistics") + G.terr(s, "march") + G.heroBonus(hd, "march") + talent)
end
function G.travelTime(s, dist: number, troops, hd): number
	return math.clamp(4 + dist / (G.marchSpeed(s, troops, hd) * 1.6), 5, 30)
end
function G.sendMarch(s, targetId: number, heroId: string, troops, mtype: string, hero2: string?): string?
	if #s.marches >= G.maxMarches(s) then
		return "Limite de marchas atingido (" .. G.maxMarches(s) .. ")"
	end
	local target = G.objAt(s, targetId)
	if not target then
		return "Alvo não encontrado"
	end
	if mtype == "gather" and target.k ~= "node" then
		return "Só dá para coletar em pontos de recurso"
	end
	if mtype == "attack" and target.k == "node" then
		return "Use coleta em pontos de recurso"
	end
	if target.k == "boss" then
		if target.day ~= G.dayNum() then
			return "Este trem já partiu"
		end
		if G.bossHitsLeft(s) <= 0 then
			return "Você já usou os " .. Data.BOSS_HITS .. " ataques de hoje"
		end
	end
	if target.k == "fort" and (s.territory[target.fid] or 0) > G.now() then
		return "Esta posição já é sua"
	end
	if target.k == "fort" and target.ally and target.ally == s.alliance then
		return "Este Forte já é da sua aliança"
	end
	if target.k == "pl" then
		if G.castle(s) < Data.PVP_MIN_HQ then
			return "Ataques a outros comandantes liberam no QG " .. Data.PVP_MIN_HQ
		end
		if (target.shield or 0) > G.now() then
			return "Esta base está protegida por escudo"
		end
		if s.alliance and target.tag ~= "" and target.tag == s.alliance then
			return "Não dá para atacar alguém da sua aliança"
		end
	end
	local hd = G.heroData(s, heroId)
	if not hd then
		return "Escolha um comandante"
	end
	if G.heroBusy(s, heroId) then
		return "Comandante já está em marcha"
	end
	if hero2 ~= nil then
		if G.castle(s) < Data.VICE_HQ then
			return "Vice-comandante libera no QG " .. Data.VICE_HQ
		end
		if hero2 == heroId or not G.heroData(s, hero2) then
			return "Escolha outro vice-comandante"
		end
		if G.heroBusy(s, hero2) then
			return "O vice-comandante já está em marcha"
		end
	end
	local n = G.sumTroops(troops)
	if n <= 0 then
		return "Escolha tropas"
	end
	if n > G.leadership(s, hd) then
		return "Acima da liderança do comandante"
	end
	for k, v in troops do
		if (s.troops[k] or 0) < v then
			return "Tropas insuficientes"
		end
	end
	for k, v in troops do
		s.troops[k] -= v
	end
	local h = s.world.home
	local dist = math.sqrt((target.x - h.x) ^ 2 + (target.y - h.y) ^ 2)
	local travel = G.travelTime(s, dist, troops, hd)
	local now = G.now()
	table.insert(s.marches, { id = s.seq, hero = heroId, hero2 = hero2, troops = U.copy(troops), type = mtype, target = target.id, tx = target.x, ty = target.y, phase = "out", start = now, arrive = now + travel, travel = travel, load = {}, wounded = {} })
	s.seq += 1
	if mtype == "gather" then
		s.stats.gathers += 1
		G.track(s, "gather")
	end
	return nil
end
function G.recall(s, mid: number): string?
	local m = U.find(s.marches, function(x)
		return x.id == mid
	end)
	if not m then
		return "Marcha não encontrada"
	end
	if m.phase == "back" then
		return nil
	end
	local t = G.now()
	if m.phase == "out" then
		local done = math.clamp((t - m.start) / (m.arrive - m.start), 0, 1)
		m.phase, m.backStart, m.backEnd, m.retFrom = "back", t, t + m.travel * done, done
	elseif m.phase == "gather" then
		local o = G.objAt(s, m.target)
		if o then
			local got = math.min(math.floor((t - m.arrive) * m.rate), o.amt, m.amt or o.amt)
			m.load[o.res] = got
			o.amt -= got
			o.busy = 0
			if o.amt <= 50 then
				removeObj(s, o, true)
			end
		end
		m.phase, m.backStart, m.backEnd, m.retFrom = "back", t, t + m.travel, 1
	end
	return nil
end
function G.marchPos(s, m, t: number)
	local h = s.world.home
	local f
	if m.phase == "out" then
		f = math.min(1, (t - m.start) / math.max(0.01, m.arrive - m.start))
	elseif m.phase == "gather" then
		f = 1
	else
		f = (m.retFrom or 1) * math.max(0, 1 - (t - m.backStart) / math.max(0.01, m.backEnd - m.backStart))
	end
	return h.x + (m.tx - h.x) * f, h.y + (m.ty - h.y) * f
end

local function splitCasualties(lost, deadShare: number)
	local dead, wounded = {}, {}
	for k, n in lost do
		local w = math.floor(n * (1 - deadShare))
		wounded[k] = w
		dead[k] = n - w
	end
	return dead, wounded
end
local function toHospital(s, wounded): number
	local room = G.hospitalCapS(s) - G.sumTroops(s.wounded) - (s.healQ and G.sumTroops(s.healQ.troops) or 0)
	local extra = 0
	for k, n in wounded do
		local put = math.max(0, math.min(room, n))
		if put > 0 then
			s.wounded[k] = (s.wounded[k] or 0) + put
		end
		room -= put
		extra += n - put
	end
	return extra
end
local function report(s, r)
	r.t = G.now()
	r.id = s.seq
	s.seq += 1
	table.insert(s.reports, 1, r)
	while #s.reports > 30 do
		table.remove(s.reports)
	end
	s.unread = (s.unread or 0) + 1
end
local function fmtT(t): string
	local parts = {}
	for _, k in Data.TROOP_KEYS do
		local n = t[k] or 0
		if n > 0 then
			table.insert(parts, n .. " " .. Data.troopName(k))
		end
	end
	return #parts > 0 and table.concat(parts, ", ") or "nenhuma"
end
G.fmtTroops = fmtT
local function battleMods(s)
	return { atk = G.rbonus(s, "ballistics") + G.terr(s, "atk"), def = G.rbonus(s, "armor") + G.terr(s, "def"), hp = G.terr(s, "hp") }
end
G.battleMods = battleMods
-- bônus da batalha de uma marcha (as Formações trocam esta função)
function G.marchMods(s, _m)
	return battleMods(s)
end

local function arrive(s, m)
	local o = G.objAt(s, m.target)
	local hd = G.heroData(s, m.hero)
	local heroName = Data.heroById(m.hero).name
	-- vice-comandante (opcional): metade dos bônus, a própria habilidade e metade do XP
	local hd2 = m.hero2 and G.heroData(s, m.hero2) or nil
	if hd2 then
		heroName ..= " e " .. Data.heroById(hd2.id).name .. " (vice)"
	end
	local function xpBoth(_s, h, xp: number): number
		if hd2 then
			G.addXp(s, hd2, math.floor(xp * Data.VICE_SHARE))
		end
		return G.addXp(s, h, xp)
	end
	local function goBack()
		m.phase, m.backStart, m.backEnd, m.retFrom = "back", m.arrive, m.arrive + m.travel, 1
	end
	if not o then
		emit(s, "O alvo desapareceu. Marcha retornando.")
		goBack()
		return
	end
	if m.type == "gather" then
		if o.busy and o.busy ~= 0 and o.busy ~= m.id then
			emit(s, "O recurso já está sendo coletado. Marcha retornando.")
			goBack()
			return
		end
		local cap = 0
		for k, n in m.troops do
			cap += n * Data.troopDef(k).load
		end
		local bonus = G.rbonus(s, "gathering") + G.perks(s).gather + G.terr(s, "gather") + G.heroBonus(hd, "gather") + Data.VICE_SHARE * G.heroBonus(hd2, "gather") + 0.015 * (hd.talents.log or 0)
		m.rate = Data.NODE[o.res].rate * (1 + o.lvl * 0.2) * (1 + bonus)
		m.amt = math.floor(math.min(o.amt, cap))
		m.phase = "gather"
		m.gatherEnd = m.arrive + m.amt / m.rate
		o.busy = m.id
		return
	end
	local mods = G.marchMods(s, m)
	if o.k == "boss" then
		local b = G.bossReset(s)
		if o.day ~= b.day or b.hits >= Data.BOSS_HITS then
			emit(s, "O Trem Blindado já partiu. Marcha retornando.")
			goBack()
			return
		end
		local r = G.battle({ troops = m.troops, hero = hd, hero2 = hd2, mods = mods, maxRounds = Data.BOSS_ROUNDS }, { troops = U.copy(Data.BOSS_TROOPS), hero = nil, mods = U.copy(Data.BOSS_MODS) })
		local dead, wounded = splitCasualties(r.att.lost, Data.BOSS_DEAD)
		m.troops, m.wounded = r.att.left, wounded
		local dmg = G.sumTroops(r.def.lost) * Data.BOSS_PTS
		b.dmg += dmg
		b.hits += 1
		s.stats.bossDmg += dmg
		local lines = { "Comandante: " .. heroName, "Dano no trem: " .. U.fmt(dmg) .. " (hoje: " .. U.fmt(b.dmg) .. ")", "Suas perdas: " .. fmtT(dead) .. " mortos, " .. fmtT(wounded) .. " feridos", "Ataques restantes hoje: " .. (Data.BOSS_HITS - b.hits) }
		for _, l in r.log do
			table.insert(lines, l)
		end
		local xp = 200 + math.floor(dmg / 40)
		local up = xpBoth(s, hd, xp)
		table.insert(lines, "XP do comandante: +" .. xp .. (up > 0 and (" (subiu " .. up .. " nível!)") or ""))
		m.load = { steel = 4 * dmg, oil = 2 * dmg }
		local rel = G.relicRoll(s, "boss")
		if rel then
			table.insert(lines, G.relicText(rel))
			G.relicNote(s, rel)
		end
		G.track(s, "kill")
		emit(s, "Trem Blindado atingido: " .. U.fmt(dmg) .. " de dano!", "good", "win")
		report(s, { title = "Trem Blindado · " .. U.fmt(dmg) .. " de dano", win = true, lines = lines, loot = m.load, tl = r.tl, mix = r.mix, me = m.hero, me2 = m.hero2, foe = Data.BOSS_NAME })
	elseif o.k == "mon" then
		local lvl = o.lvl
		local kind = Data.monsterKind(lvl)
		local r = G.battle({ troops = m.troops, hero = hd, hero2 = hd2, mods = mods }, { troops = G.monFoe(s, o, lvl), hero = nil, mods = { atk = lvl * 0.03, def = lvl * 0.03, hp = kind.kind == "colossus" and 0.5 or 0 } })
		local dead, wounded = splitCasualties(r.att.lost, 0.3)
		m.troops, m.wounded = r.att.left, wounded
		local lines = { "Comandante: " .. heroName, "Suas perdas: " .. fmtT(dead) .. " mortos, " .. fmtT(wounded) .. " feridos", "Rodadas: " .. r.rounds }
		for _, l in r.log do
			table.insert(lines, l)
		end
		if r.win then
			local amt = math.floor(700 * lvl ^ 1.6 + 0.5)
			m.load = { food = amt, steel = amt, oil = math.floor(amt * 0.5), gold = math.floor(amt * 0.2) }
			if math.random() < 0.5 then
				s.gems += 5 * lvl
				table.insert(lines, "Diamantes: +" .. 5 * lvl)
			end
			if math.random() < 0.35 then
				local drop = pick({ "sp5", "sp15", "xp1", "food1", "steel1", "oil1" })
				s.items[drop] = (s.items[drop] or 0) + 1
				table.insert(lines, "Item: " .. Data.ITEMS[drop].name)
			end
			local xp = math.floor(120 * lvl ^ 1.4 + 0.5)
			local up = xpBoth(s, hd, xp)
			table.insert(lines, "XP do comandante: +" .. xp .. (up > 0 and (" (subiu " .. up .. " nível!)") or ""))
			s.stats.kills += 1
			G.track(s, "kill")
			G.evAdd(s, "killLvl", lvl)
			local rel = G.relicRoll(s, "mon")
			if rel then
				table.insert(lines, G.relicText(rel))
				G.relicNote(s, rel)
			end
			if kind.kind == "colossus" then
				s.stats.bossKills += 1
			end
			removeObj(s, o, true)
			emit(s, "Vitória contra " .. kind.name .. " Nv " .. lvl .. "!", "good", "win")
		else
			xpBoth(s, hd, 30 * lvl)
			emit(s, "Derrota contra " .. kind.name .. " Nv " .. lvl .. ".", "bad", "lose")
		end
		report(s, { title = (r.win and "Vitória" or "Derrota") .. " · " .. kind.name .. " Nv " .. lvl, win = r.win, lines = lines, loot = m.load, tl = r.tl, mix = r.mix, me = m.hero, me2 = m.hero2, foe = kind.name .. " Nv " .. lvl })
	elseif o.k == "pl" then
		-- base de outro jogador (cópia pública dele: tropas, comandante, bônus e recursos saqueáveis)
		if (o.shield or 0) > G.now() then
			emit(s, o.name .. " ativou um escudo. Marcha retornando.")
			goBack()
			return
		end
		local r = G.battle({ troops = m.troops, hero = hd, hero2 = hd2, mods = mods }, { troops = o.troops, hero = o.hero, mods = o.mods or {} })
		local dead, wounded = splitCasualties(r.att.lost, 0.4)
		m.troops, m.wounded = r.att.left, wounded
		o.troops = r.def.left
		local lines = { "Comandante: " .. heroName, "Suas perdas: " .. fmtT(dead) .. " mortos, " .. fmtT(wounded) .. " feridos", "Perdas de " .. o.name .. ": " .. fmtT(r.def.lost), "Rodadas: " .. r.rounds }
		for _, l in r.log do
			table.insert(lines, l)
		end
		local loot = {}
		if r.win then
			local cap = 0
			for k, n in m.troops do
				cap += n * Data.troopDef(k).load
			end
			local tot = 0
			for _, x in Data.RES do
				tot += o.stash[x] or 0
			end
			tot = math.max(1, tot)
			for _, x in Data.RES do
				local g = math.floor(math.min(o.stash[x] or 0, cap * (o.stash[x] or 0) / tot))
				loot[x] = g
				m.load[x] = g
				o.stash[x] = (o.stash[x] or 0) - g
			end
			s.stats.pvpWins += 1
			G.track(s, "pvp")
			xpBoth(s, hd, 300 * o.lvl)
			emit(s, "Você venceu a batalha contra " .. o.name .. "!", "good", "win")
		else
			emit(s, "Seu ataque contra " .. o.name .. " falhou.", "bad", "lose")
		end
		-- avisa o defensor (o servidor entrega na caixa de entrada dele, em qualquer servidor)
		s._out = s._out or {}
		table.insert(s._out, { kind = "attacked", to = o.uid, from = s.uid, fromName = s.name, fromTag = s.alliance or "", win = r.win, loot = loot, lost = r.def.lost, killed = r.att.lost, at = G.now() })
		report(s, { title = (r.win and "Vitória" or "Derrota") .. " · " .. o.name, win = r.win, lines = lines, loot = m.load, tl = r.tl, mix = r.mix, me = m.hero, me2 = m.hero2, foe = o.name, foeHero = o.hero and o.hero.id or nil })
		s.worldVer = (s.worldVer or 0) + 1
	elseif o.k == "ai" or o.k == "fort" then
		local isFort = o.k == "fort"
		local fo = isFort and U.find(Data.FORTS, function(f)
			return f.id == o.fid
		end) or nil
		local name = isFort and fo.name or o.name
		local enemyHero = { id = pick(Data.HEROES).id, lvl = o.lvl * 3, stars = isFort and 2 or 0, talents = {}, gear = {} }
		local r = G.battle({ troops = m.troops, hero = hd, hero2 = hd2, mods = mods }, { troops = o.troops, hero = enemyHero, mods = { def = o.lvl * 0.03 } })
		local dead, wounded = splitCasualties(r.att.lost, 0.4)
		m.troops, m.wounded = r.att.left, wounded
		o.troops = r.def.left
		local lines = { "Comandante: " .. heroName, "Suas perdas: " .. fmtT(dead) .. " mortos, " .. fmtT(wounded) .. " feridos", "Perdas inimigas: " .. fmtT(r.def.lost), "Rodadas: " .. r.rounds }
		for _, l in r.log do
			table.insert(lines, l)
		end
		if r.win and isFort and G.realAlly(s) then
			-- Forte passa a ser da aliança (para todos os servidores) até outra aliança tomar
			local garrison = G.fortTroops(fo)
			for k, n in garrison do
				garrison[k] = math.floor(n * Data.RALLY_GARRISON)
			end
			o.owner, o.ally, o.troops = "[" .. s.alliance .. "]", s.alliance, garrison
			s.kforts = s.kforts or {}
			s.kforts[o.fid] = s.alliance
			s._out = s._out or {}
			table.insert(s._out, { kind = "fortTaken", fid = o.fid, tag = s.alliance, by = s.name, garrison = garrison })
			s.stats.forts += 1
			xpBoth(s, hd, 600 * o.lvl)
			s.gems += 20 * o.lvl
			table.insert(lines, "Sua aliança domina " .. name .. ": " .. fo.buffText .. " para todos os membros")
			local rel = G.relicRoll(s, "fort")
			if rel then
				table.insert(lines, G.relicText(rel))
				G.relicNote(s, rel)
			end
			emit(s, "Sua aliança capturou " .. name .. "!", "good", "capture")
			s.worldVer = (s.worldVer or 0) + 1
		elseif r.win and isFort then
			local untilT = G.now() + Data.TERRITORY_HOURS * 3600
			s.territory[o.fid] = untilT
			o.owner = "you"
			o["until"] = untilT
			s.stats.forts += 1
			xpBoth(s, hd, 600 * o.lvl)
			-- tesouro do forte: diamantes e uma peça de conjunto
			s.gems += 20 * o.lvl
			local setId = pick(Data.SET_ORDER)
			local slot = pick(Data.GEAR_SLOTS).id
			local key = setId .. ":" .. slot
			s.gear[key] = (s.gear[key] or 0) + 1
			table.insert(lines, "Território capturado por " .. Data.TERRITORY_HOURS .. " h: " .. fo.buffText)
			table.insert(lines, "Tesouro: +" .. 20 * o.lvl .. " Diamantes e " .. Data.gearName(setId, slot))
			local rel = G.relicRoll(s, "fort")
			if rel then
				table.insert(lines, G.relicText(rel))
				G.relicNote(s, rel)
			end
			emit(s, "Você capturou " .. name .. "! Bônus: " .. fo.buffText, "good", "capture")
			s.worldVer = (s.worldVer or 0) + 1
		elseif r.win then
			local cap = 0
			for k, n in m.troops do
				cap += n * Data.troopDef(k).load
			end
			local tot = 0
			for _, x in Data.RES do
				tot += o.stash[x]
			end
			tot = math.max(1, tot)
			for _, x in Data.RES do
				local g = math.floor(math.min(o.stash[x], cap * o.stash[x] / tot))
				m.load[x] = g
				o.stash[x] -= g
			end
			s.stats.pvpWins += 1
			xpBoth(s, hd, 400 * o.lvl)
			emit(s, "Você saqueou " .. name .. "!", "good", "win")
		else
			emit(s, "Seu ataque contra " .. name .. " falhou.", "bad", "lose")
		end
		report(s, { title = (r.win and "Vitória" or "Derrota") .. " · " .. name, win = r.win, lines = lines, loot = m.load, tl = r.tl, mix = r.mix, me = m.hero, me2 = m.hero2, foe = name, foeHero = enemyHero.id })
	end
	goBack()
end
local function home(s, m)
	for k, n in m.troops do
		s.troops[k] = (s.troops[k] or 0) + n
	end
	local over = toHospital(s, m.wounded or {})
	local got = {}
	for _, r in Data.RES do
		local v = m.load[r] or 0
		if v > 0 then
			s.res[r] += v
			if m.type == "gather" then
				s.stats.gathered += v
				G.evAdd(s, "gatherAmt", v)
			end
			table.insert(got, U.fmt(v) .. " " .. Data.RES_NAME[r])
		end
	end
	local gm = m.load.gems or 0
	if gm > 0 then
		s.gems += gm
		table.insert(got, U.fmt(gm) .. " Diamantes")
	end
	local msg = "Marcha de " .. Data.heroById(m.hero).name .. " voltou"
	if #got > 0 then
		msg ..= ": " .. table.concat(got, ", ")
	end
	if over > 0 then
		msg ..= " · hospital cheio, " .. over .. " tropas morreram"
	end
	emit(s, msg, "good")
	for i, x in s.marches do
		if x == m then
			table.remove(s.marches, i)
			break
		end
	end
end

-- ======================================================================
-- Ataques das nações rivais (a partir do QG 4)
-- ======================================================================
local function scheduleRaid(s, t: number)
	s.nextRaid = t + rnd(7, 13) * 60
end
local function launchRaid(s, t: number)
	local ais = U.filter(s.world.objs, function(o)
		return o.k == "ai"
	end)
	if #ais == 0 then
		return
	end
	local ai = pick(ais)
	local myPow = G.troopPower(s.troops) + 200
	local n = math.floor(myPow * rnd(0.5, 1.0) / math.max(1, ({ 1, 3, 7 })[math.min(3, 1 + math.floor(ai.lvl / 4))]))
	local tier = math.min(3, 1 + math.floor(ai.lvl / 4))
	local troops = { ["inf" .. tier] = math.floor(n * 0.4), ["art" .. tier] = math.floor(n * 0.3), ["tnk" .. tier] = math.floor(n * 0.3) }
	table.insert(s.incoming, { id = s.seq, ai = ai.id, name = ai.name, troops = troops, start = t, arrive = t + 30, x = ai.x, y = ai.y })
	s.seq += 1
	emit(s, ai.name .. " lançou uma ofensiva contra sua base! Chega em 30 s.", "bad")
end
local function tierOf(troops): number
	local best = 1
	for k in troops do
		best = math.max(best, tonumber(string.sub(k, -1)) or 1)
	end
	return best
end
local function resolveRaid(s, inc)
	for i, x in s.incoming do
		if x == inc then
			table.remove(s.incoming, i)
			break
		end
	end
	if G.shielded(s) then
		emit(s, "Seu Cessar-Fogo bloqueou o ataque de " .. inc.name .. ".", "good")
		return
	end
	local idle = G.guardHero(s)
	local mods = battleMods(s)
	mods.def += G.lvl(s, "defense") * 0.03
	local r = G.battle({ troops = inc.troops, hero = { id = pick(Data.HEROES).id, lvl = 10, stars = 0, talents = {}, gear = {} }, mods = {} }, { troops = U.copy(s.troops), hero = idle, mods = mods })
	for k, n in r.def.lost do
		s.troops[k] -= n
	end
	local over = toHospital(s, r.def.lost)
	local lines = { "Defensor: " .. (idle and Data.heroById(idle.id).name or "sem comandante"), "Feridos enviados ao hospital: " .. fmtT(r.def.lost) .. (over > 0 and (" (" .. over .. " morreram, hospital cheio)") or ""), "Perdas inimigas: " .. fmtT(r.att.lost) }
	if r.win then
		local prot = Data.protectCap(G.lvl(s, "depot"))
		local parts = {}
		for _, x in Data.RES do
			local g = math.floor(math.max(0, s.res[x] - prot) * 0.3)
			s.res[x] -= g
			table.insert(parts, U.fmt(g) .. " " .. Data.RES_NAME[x])
		end
		table.insert(lines, "Recursos saqueados: " .. table.concat(parts, ", "))
		s.burnUntil = G.now() + Data.FIRE_MIN * 60
		table.insert(lines, "A base pegou fogo: -" .. math.floor(Data.FIRE_PROD * 100) .. "% de produção até apagar o incêndio")
		emit(s, inc.name .. " venceu e saqueou sua base! Apague o incêndio.", "bad", "lose", { t = "siege", def = false, tier = tierOf(inc.troops), foe = inc.name })
	else
		s.stats.defWins = (s.stats.defWins or 0) + 1
		if idle then
			local xp = Data.GUARD_XP * G.castle(s)
			G.addXp(s, idle, xp)
			table.insert(lines, Data.heroById(idle.id).name .. " ganhou " .. U.fmt(xp) .. " de XP defendendo a base")
		end
		emit(s, "Sua base repeliu o ataque de " .. inc.name .. "!", "good", "win", { t = "siege", def = true, tier = tierOf(inc.troops), foe = inc.name })
	end
	report(s, { title = (r.win and "Defesa falhou" or "Defesa vitoriosa") .. " · " .. inc.name, win = not r.win, lines = lines, loot = {}, tl = r.tl, mix = r.mix, swap = true, me = idle and idle.id or nil, foe = inc.name })
end

-- ======================================================================
-- Reino compartilhado: cartão público, bases rivais e caixa de entrada
-- ======================================================================
-- tempo até o fim da proteção (escudo comprado ou de iniciante)
function G.pvpShield(s): number
	if G.castle(s) < Data.PVP_MIN_HQ then
		return G.now() + 365 * 86400
	end
	return s.shieldUntil or 0
end
function G.lootable(s)
	local prot = Data.protectCap(G.lvl(s, "depot"))
	local out = {}
	for _, x in Data.RES do
		out[x] = math.floor(math.max(0, s.res[x] - prot) * Data.PVP_LOOT_SHARE)
	end
	return out
end
-- o que os outros jogadores veem de você (salvo no DataStore público a cada minuto)
function G.card(s)
	local best = G.guardHero(s)
	local mods = battleMods(s)
	mods.def += G.lvl(s, "defense") * 0.03
	return {
		uid = s.uid, name = s.name, hq = G.castle(s), power = G.power(s), tag = s.alliance or "",
		x = s.world.home.x, y = s.world.home.y, troops = U.copy(s.troops),
		hero = best and { id = best.id, lvl = best.lvl, stars = best.stars, talents = U.copy(best.talents), gear = U.copy(best.gear), gearLv = U.copy(best.gearLv or {}), skin = best.skin or false } or false,
		mods = mods, stash = G.lootable(s), shield = G.pvpShield(s), seen = G.now(),
		ev = s.event and { wk = s.event.wk, pts = s.event.pts } or false,
		ar = G.arenaCard(s),
		bs = (s.boss and s.boss.day == G.dayNum() and s.boss.dmg > 0) and { d = s.boss.day, v = s.boss.dmg } or false,
		base = G.baseLayout(s),
	}
end
-- coloca no seu mapa as bases de outros jogadores (lista de cartões)
function G.setRivals(s, cards)
	s._rid = s._rid or {}
	local keep = {}
	for i = #s.world.objs, 1, -1 do
		local o = s.world.objs[i]
		if o.k == "pl" then
			table.remove(s.world.objs, i)
		end
	end
	local n = 0
	for _, c in cards do
		if c.uid ~= s.uid and n < Data.MAX_RIVALS and G.now() - (c.seen or 0) < Data.RIVAL_DAYS * 86400 then
			local key = tostring(c.uid)
			local id = s._rid[key]
			if not id then
				id = s.seq
				s.seq += 1
				s._rid[key] = id
			end
			local p = { x = c.x, y = c.y }
			if occupied(s, p.x, p.y) or not G.walkable(s.world.seed, p.x, p.y) then
				p = freeSpot(s, c.x, c.y) or p
			end
			n += 1
			keep[key] = true
			table.insert(s.world.objs, {
				id = id, k = "pl", uid = c.uid, name = c.name, lvl = c.hq, power = c.power, tag = c.tag or "",
				troops = c.troops or {}, hero = c.hero or nil, mods = c.mods or {}, stash = c.stash or {},
				shield = c.shield or 0, x = p.x, y = p.y, base = c.base or nil,
			})
		end
	end
	s.worldVer = (s.worldVer or 0) + 1
	return n
end
-- aplica um evento vindo de outro jogador (ataque sofrido, ajuda, presente…)
function G.applyInbox(s, ev)
	if type(ev) ~= "table" then
		return
	end
	if ev.kind == "attacked" then
		local lines = { "Atacante: " .. tostring(ev.fromName) .. (ev.fromTag ~= "" and (" [" .. ev.fromTag .. "]") or "") }
		-- tropas perdidas: viram feridos (limitado ao que você tem agora)
		local lost = {}
		for k, n in ev.lost or {} do
			local have = s.troops[k] or 0
			local x = math.min(have, math.max(0, math.floor(n)))
			if x > 0 then
				s.troops[k] = have - x
				lost[k] = x
			end
		end
		local over = toHospital(s, lost)
		table.insert(lines, "Seus feridos: " .. fmtT(lost) .. (over > 0 and (" (" .. over .. " morreram, hospital cheio)") or ""))
		table.insert(lines, "Perdas do atacante: " .. fmtT(ev.killed or {}))
		if ev.win then
			local prot = Data.protectCap(G.lvl(s, "depot"))
			local parts = {}
			for _, x in Data.RES do
				local want = math.max(0, math.floor((ev.loot or {})[x] or 0))
				local g = math.min(want, math.max(0, s.res[x] - prot))
				s.res[x] -= g
				table.insert(parts, U.fmt(g) .. " " .. Data.RES_NAME[x])
			end
			table.insert(lines, "Recursos saqueados: " .. table.concat(parts, ", "))
			emit(s, tostring(ev.fromName) .. " atacou e saqueou sua base!", "bad", "lose")
		else
			emit(s, "Sua base repeliu o ataque de " .. tostring(ev.fromName) .. "!", "good", "win")
		end
		report(s, { title = (ev.win and "Defesa falhou" or "Defesa vitoriosa") .. " · " .. tostring(ev.fromName), win = not ev.win, lines = lines, loot = {} })
	elseif ev.kind == "scouted" then
		emit(s, "👁 " .. tostring(ev.fromName) .. (ev.fromTag ~= "" and (" [" .. tostring(ev.fromTag) .. "]") or "") .. " espionou sua base!", "bad")
		report(s, { title = "Sua base foi espionada", win = false, lines = { "Espião: " .. tostring(ev.fromName) .. (ev.fromTag ~= "" and (" [" .. tostring(ev.fromTag) .. "]") or ""), "Ele viu suas tropas e recursos. Um ataque pode vir em breve: reforce a defesa ou ative um escudo." }, loot = {} })
	elseif ev.kind == "arenaDef" then
		local who = tostring(ev.fromName) .. ((type(ev.fromTag) == "string" and ev.fromTag ~= "") and (" [" .. ev.fromTag .. "]") or "")
		emit(s, "🏟️ " .. who .. (ev.win and " venceu sua defesa na Arena." or " perdeu para sua defesa na Arena!"), ev.win and "bad" or "good")
		report(s, { title = "Arena · " .. (ev.win and "Defesa derrotada" or "Defesa vitoriosa"), win = not ev.win, lines = { "Desafiante: " .. who, "Sua defesa na Arena é o comandante de maior liderança, com as tropas simuladas. Ninguém perde soldados nem pontos ao defender." }, loot = {} })
	elseif ev.kind == "mail" then
		G.mail(s, tostring(ev.title or "Mensagem"), tostring(ev.text or ""), ev.rew or nil)
	elseif G.inboxHandlers and G.inboxHandlers[ev.kind] then
		G.inboxHandlers[ev.kind](s, ev)
	end
end
-- Fortes dominados por alianças (estado global vindo do servidor): fid → { tag, garrison }
function G.setForts(s, forts)
	s.kforts = {}
	local changed = false
	for _, o in s.world.objs do
		if o.k == "fort" then
			local f = forts[o.fid]
			if f and f.tag then
				s.kforts[o.fid] = f.tag
				if o.ally ~= f.tag then
					changed = true
				end
				o.ally, o.owner = f.tag, "[" .. f.tag .. "]"
				o.troops = U.copy(f.garrison or o.troops)
			elseif o.ally then
				changed = true
				o.ally = nil
				o.owner = pick(Data.AI_NAMES)
				local fo = U.find(Data.FORTS, function(x)
					return x.id == o.fid
				end)
				o.troops = G.fortTroops(fo)
			end
		end
	end
	if changed then
		s.worldVer = (s.worldVer or 0) + 1
	end
end

-- ---------- ajuda entre membros ----------
G.inboxHandlers = {}
G.inboxHandlers.help = function(s, ev)
	local q = G.getQueue(s, ev.qkind, ev.qi)
	if not q or not q.ask or (ev.qstart and math.abs((q.start or 0) - ev.qstart) > 1) then
		return
	end
	if q.helps >= G.maxHelps(s) then
		return
	end
	q.helps += 1
	local cut = math.max(60, (q["end"] - G.now()) * 0.01)
	q["end"] -= cut
	emit(s, tostring(ev.by) .. " ajudou: −" .. U.fmtTime(cut) .. " em " .. tostring(q.label), "good")
end

-- ---------- ataque em grupo (rally) ----------
-- reserva tropas e comandante para um ataque em grupo
function G.rallyJoin(s, rid: string, heroId: string, troops, untilT: number): string?
	if s.rallies[rid] then
		return "Você já está neste ataque"
	end
	local hd = G.heroData(s, heroId)
	if not hd then
		return "Escolha um comandante"
	end
	if G.heroBusy(s, heroId) then
		return "Comandante ocupado"
	end
	local n = G.sumTroops(troops)
	if n <= 0 then
		return "Escolha tropas"
	end
	if n > G.leadership(s, hd) then
		return "Acima da liderança do comandante"
	end
	for k, v in troops do
		if (s.troops[k] or 0) < v then
			return "Tropas insuficientes"
		end
	end
	for k, v in troops do
		s.troops[k] -= v
	end
	s.rallies[rid] = { troops = U.copy(troops), hero = heroId, ["until"] = untilT }
	return nil
end
-- soma os participantes, luta e divide o que sobrou de forma proporcional
function G.rallyResolve(parts, defTroops, defMods, leaderHero, attMods)
	local total = {}
	for _, p in parts do
		for k, n in p.troops do
			total[k] = (total[k] or 0) + n
		end
	end
	local r = G.battle({ troops = total, hero = leaderHero, mods = attMods or {} }, { troops = defTroops, hero = nil, mods = defMods or {} })
	local per = {}
	for _, p in parts do
		local left, wounded = {}, {}
		for k, n in p.troops do
			local share = n / math.max(1, total[k])
			left[k] = math.floor((r.att.left[k] or 0) * share)
			local lost = math.max(0, n - left[k])
			wounded[k] = math.floor(lost * 0.6)
		end
		per[tostring(p.uid)] = { left = left, wounded = wounded }
	end
	return { win = r.win, rounds = r.rounds, per = per, defLeft = r.def.left, total = total }
end
G.inboxHandlers.rallyResult = function(s, ev)
	local r = s.rallies[tostring(ev.rid)]
	if not r then
		return
	end
	s.rallies[tostring(ev.rid)] = nil
	local back, wounded = {}, {}
	for k, n in r.troops do
		local l = math.clamp(math.floor((ev.left or {})[k] or 0), 0, n)
		local w = math.clamp(math.floor((ev.wounded or {})[k] or 0), 0, n - l)
		back[k], wounded[k] = l, w
		s.troops[k] = (s.troops[k] or 0) + l
	end
	local over = toHospital(s, wounded)
	local hd = G.heroData(s, r.hero)
	if hd then
		G.addXp(s, hd, ev.win and 800 or 200)
	end
	if ev.win and (ev.gems or 0) > 0 then
		s.gems += math.min(500, ev.gems)
	end
	G.track(s, "rally")
	local lines = { "Alvo: " .. tostring(ev.target), "Voltaram: " .. fmtT(back), "Feridos: " .. fmtT(wounded) .. (over > 0 and (" (" .. over .. " morreram)") or "") }
	report(s, { title = (ev.win and "Ataque em grupo vitorioso" or "Ataque em grupo derrotado") .. " · " .. tostring(ev.target), win = ev.win == true, lines = lines, loot = {} })
	emit(s, ev.win and ("Ataque em grupo venceu: " .. tostring(ev.target) .. "!") or "O ataque em grupo foi derrotado.", ev.win and "good" or "bad", ev.win and "win" or "lose")
end
-- devolve tropas de ataques em grupo que nunca partiram (servidor do líder caiu, etc.)
function G.rallyExpire(s)
	local t = G.now()
	for rid, r in s.rallies do
		if t > r["until"] then
			for k, n in r.troops do
				s.troops[k] = (s.troops[k] or 0) + n
			end
			s.rallies[rid] = nil
			emit(s, "Ataque em grupo cancelado: tropas voltaram para a base.")
		end
	end
end
-- muda a aliança do jogador (o servidor chama depois de criar/entrar/sair)
function G.setAlliance(s, tag)
	if s.alliance ~= (tag or false) then
		s.allyTech = {}
	end
	s.alliance = tag or false
	for _, q in G.queues(s) do
		if q.q then
			q.q.ask = false
		end
	end
	if tag then
		s.nextGift = math.max(s.nextGift or 0, G.now() + 300)
	end
end

-- cópia para salvar: sem campos temporários nem bases de outros jogadores
function G.saveCopy(s)
	local out = {}
	for k, v in s do
		if k ~= "_ev" and k ~= "_out" and k ~= "_rid" and k ~= "rank" and k ~= "kforts" and k ~= "_chron" and k ~= "_titles" and k ~= "_flags" and k ~= "_nwar" and k ~= "_monu" then
			out[k] = v
		end
	end
	local objs = {}
	for _, o in s.world.objs do
		if o.k ~= "pl" then
			table.insert(objs, o)
		end
	end
	out.world = { seed = s.world.seed, home = s.world.home, objs = objs }
	return out
end

-- ======================================================================
-- Campanha por caminhos
-- ======================================================================
function G.campEnergy(s): number
	local t = G.now()
	local c = s.camp
	local gained = math.floor((t - c.at) / Data.CAMP_ENERGY_SEC)
	if gained > 0 then
		c.energy = math.min(Data.CAMP_ENERGY_MAX, c.energy + gained)
		c.at += gained * Data.CAMP_ENERGY_SEC
	end
	if c.energy >= Data.CAMP_ENERGY_MAX then
		c.at = t
	end
	return c.energy
end
-- exército simulado da campanha: o tamanho é a liderança do comandante,
-- no melhor nível de tropa liberado de cada tipo
function G.campArmy(s, hd)
	local n = G.leadership(s, hd)
	local t = {}
	local split = { inf = 0.4, art = 0.3, tnk = 0.3 }
	for _, ty in Data.TROOP_TYPES do
		local tier = 1
		for k = 3, 1, -1 do
			if G.tierUnlocked(s, ty, k) then
				tier = k
				break
			end
		end
		t[ty .. tier] = math.floor(n * split[ty])
	end
	return t
end
function G.campaignFight(s, pathIdx: number, stage: number, heroId: string)
	local path = Data.CAMPAIGN[pathIdx]
	if not path or stage < 1 or stage > #path.stages then
		return nil, "Fase inválida"
	end
	if G.castle(s) < path.hq then
		return nil, "Precisa do QG nível " .. path.hq
	end
	if pathIdx > 1 and (s.camp.prog[Data.CAMPAIGN[pathIdx - 1].id] or 0) < 4 then
		return nil, "Vença 4 fases do caminho anterior"
	end
	local prog = s.camp.prog[path.id] or 0
	if stage > prog + 1 then
		return nil, "Vença a fase anterior primeiro"
	end
	local hd = G.heroData(s, heroId)
	if not hd then
		return nil, "Escolha um comandante"
	end
	if G.campEnergy(s) < Data.CAMP_COST then
		return nil, "Energia insuficiente (recarrega 1 por minuto)"
	end
	s.camp.energy -= Data.CAMP_COST
	local enemy, g = Data.campEnemy(pathIdx, stage)
	local foeId = pick(Data.HEROES).id
	local r = G.battle({ troops = G.campArmy(s, hd), hero = hd, mods = battleMods(s) }, { troops = enemy, hero = { id = foeId, lvl = g * 2, stars = math.floor(g / 8), talents = {}, gear = {} }, mods = { def = g * 0.01 } })
	local out = { win = r.win, rounds = r.rounds, log = r.log, rewards = {}, tl = r.tl, mix = r.mix, foeHero = foeId }
	s.stats.camp += 1
	if r.win then
		local first = stage > prog
		local res = math.floor(400 * g ^ 1.3 + 0.5)
		local rew = { food = res, steel = res, oil = math.floor(res / 2) }
		if first then
			s.camp.prog[path.id] = stage
			rew.gems = 15 * g
			local slot = Data.GEAR_SLOTS[(stage - 1) % 4 + 1].id
			local key = path.set .. ":" .. slot
			s.gear[key] = (s.gear[key] or 0) + 1
			out.gear = key
		elseif math.random() < 0.25 then
			local slot = pick(Data.GEAR_SLOTS).id
			local key = path.set .. ":" .. slot
			s.gear[key] = (s.gear[key] or 0) + 1
			out.gear = key
		end
		G.give(s, rew)
		out.rewards = rew
		out.relic = G.relicRoll(s, "camp")
		out.xp = math.floor(80 * g ^ 1.3)
		G.addXp(s, hd, out.xp)
		emit(s, "Campanha: vitória em " .. path.stages[stage] .. "!", "good") -- o replay mostra o resultado
	else
		G.addXp(s, hd, 20 * g)
		emit(s, "Campanha: derrota em " .. path.stages[stage] .. ". Melhore o comandante e tente de novo.", "bad")
	end
	return out, nil
end

-- ======================================================================
-- VIP, login diário, loja de Robux
-- ======================================================================
function G.dayNum(t: number?): number
	return math.floor((t or G.now()) / 86400)
end
local function dailyLogin(s, t: number)
	local d = G.dayNum(t)
	if s.login.day == d then
		return
	end
	if s.login.day == d - 1 then
		s.login.streak += 1
	else
		s.login.streak = 1
	end
	s.login.day = d
	s.login.gift = true
	local before = G.vipLevel(s)
	local pts = Data.vipDailyPts(s.login.streak)
	s.vip.pts += pts
	emit(s, "Login diário (dia " .. s.login.streak .. " seguido): +" .. pts .. " pontos VIP", "good")
	local after = G.vipLevel(s)
	if after > before then
		emit(s, "Você subiu para VIP " .. after .. "!", "good", "vip")
	end
end
function G.loginGift(streak: number)
	local k = math.min(7, math.max(1, streak))
	local items = { sp5 = k }
	if k >= 3 then
		items.sp15 = 1
	end
	if k >= 7 then
		items.token = 1
	end
	return { food = 1500 * k, steel = 1500 * k, oil = 500 * k, gems = 20 * k, items = items }
end
function G.addVip(s, pts: number)
	local before = G.vipLevel(s)
	s.vip.pts += pts
	local after = G.vipLevel(s)
	if after > before then
		emit(s, "Você subiu para VIP " .. after .. "!", "good", "vip")
	end
end

-- Pode comprar? (validado antes de abrir a janela de compra e de novo na entrega)
function G.canBuy(s, key: string): string?
	local p = Products.byKey[key]
	if not p then
		return "Produto inválido"
	end
	if p.kind == "gems" then
		return nil
	elseif p.kind == "card" then
		local left = G.cardDaysLeft(s)
		if left > Data.CARD_RENEW_DAYS then
			return "Cartão ativo por mais " .. left .. " dias"
		end
		return nil
	elseif p.kind == "pass" then
		G.passReset(s)
		if s.pass.prem then
			return "Premium já ativo nesta temporada"
		end
		return nil
	end
	if (s.bought[key] or 0) > 0 then
		return "Já comprado"
	end
	if p.kind == "hq" then
		if G.castle(s) < p.lvl then
			return "Libera no QG nível " .. p.lvl
		end
		local at = s.hqAt["hq_" .. p.lvl]
		if not at or G.now() > at + Products.HQ_OFFER_HOURS * 3600 then
			return "Oferta expirada"
		end
	elseif p.kind == "vip" then
		if G.vipLevel(s) < p.vip then
			return "Precisa de VIP " .. p.vip
		end
	elseif p.kind == "lawrence" then
		if G.vipLevel(s) < p.vip then
			return "Precisa de VIP " .. p.vip
		end
		if p.step > 1 and (s.bought["law_" .. (p.step - 1)] or 0) == 0 then
			return "Compre o pacote anterior primeiro"
		end
	end
	return nil
end
function G.hqOfferLeft(s, lvl: number): number
	local at = s.hqAt["hq_" .. lvl]
	if not at then
		return 0
	end
	return math.max(0, at + Products.HQ_OFFER_HOURS * 3600 - G.now())
end
-- Ofertas de QG que estão à venda agora
function G.activeHqOffers(s)
	local out = {}
	for lvl = 2, 25 do
		local key = "hq_" .. lvl
		if (s.bought[key] or 0) == 0 and G.hqOfferLeft(s, lvl) > 0 then
			table.insert(out, Products.byKey[key])
		end
	end
	return out
end

-- ---------- Cartão Mensal ----------
-- dias de resgate que ainda restam, contando hoje
function G.cardDaysLeft(s): number
	return math.max(0, (s.card and s.card.last or -1) - G.dayNum() + 1)
end
function G.cardReady(s): boolean
	return G.cardDaysLeft(s) > 0 and s.card.got ~= G.dayNum()
end

-- ---------- Passe de Guerra ----------
function G.passSeason(t: number?): number
	return math.floor(G.dayNum(t) / Data.PASS_DAYS)
end
function G.passName(season: number): string
	return Data.PASS_NAMES[season % #Data.PASS_NAMES + 1]
end
function G.passReset(s)
	local se = G.passSeason()
	if s.pass.season ~= se then
		s.pass = { season = se, xp = 0, prem = false, free = {}, paid = {} }
	end
end
function G.passLeft(): number
	return (G.passSeason() + 1) * Data.PASS_DAYS * 86400 - G.now()
end
function G.passLevel(s): number
	G.passReset(s)
	return math.min(Data.PASS_LEVELS, math.floor(s.pass.xp / Data.PASS_XP))
end
function G.passXp(s, n: number)
	G.passReset(s)
	local before = G.passLevel(s)
	s.pass.xp = math.min(Data.PASS_LEVELS * Data.PASS_XP, s.pass.xp + n)
	local after = G.passLevel(s)
	if after > before then
		emit(s, "Passe de Guerra: nível " .. after .. "!", "good")
	end
end
-- recompensas prontas para resgatar (grátis + premium, se ativo)
function G.passReady(s): number
	local lv = G.passLevel(s)
	local n = 0
	for i = 1, lv do
		if not s.pass.free[tostring(i)] then
			n += 1
		end
		if s.pass.prem and not s.pass.paid[tostring(i)] then
			n += 1
		end
	end
	return n
end

-- Entrega uma compra (chamado pelo servidor depois do ProcessReceipt).
-- Idempotente pelo receiptId. Se a oferta não puder mais ser entregue,
-- o jogador recebe o valor em Diamantes (nunca perde a compra).
function G.grantProduct(s, key: string, receiptId: string?)
	if receiptId then
		for _, r in s.receipts do
			if r == receiptId then
				return true, "já entregue"
			end
		end
	end
	local p = Products.byKey[key]
	if not p then
		return false, "produto desconhecido"
	end
	local err = G.canBuy(s, key)
	local summary
	if err and p.kind ~= "gems" then
		local g = math.floor(p.robux * 1.6)
		s.gems += g
		summary = p.name .. ": oferta indisponível (" .. err .. "), convertida em " .. g .. " Diamantes"
	elseif p.kind == "gems" then
		local first = (s.bought[key] or 0) == 0
		local g = p.gems * (first and 2 or 1)
		s.gems += g
		summary = p.name .. ": +" .. U.fmt(g) .. " Diamantes" .. (first and " (1ª compra em dobro!)" or "")
	elseif p.kind == "card" then
		local today = G.dayNum()
		s.card.last = math.max(s.card.last, today - 1) + Data.CARD_DAYS
		G.give(s, Data.CARD_NOW)
		summary = p.name .. " ativo por " .. G.cardDaysLeft(s) .. " dias: +" .. Data.CARD_NOW.gems .. " Diamantes agora"
	elseif p.kind == "pass" then
		G.passReset(s)
		s.pass.prem = true
		summary = "Passe de Guerra Premium liberado nesta temporada!"
	else
		G.give(s, p.give)
		summary = p.name .. " entregue!"
		if p.kind == "lawrence" then
			local hd = G.heroData(s, "lawrence")
			if not hd then
				hd = newHero("lawrence")
				table.insert(s.heroes, hd)
				summary = "T. E. Lawrence se juntou ao seu exército!"
			end
			if p.medals > 0 then
				hd.medals += p.medals
				summary ..= " +" .. p.medals .. " insígnias do Lawrence"
			end
		end
	end
	s.bought[key] = (s.bought[key] or 0) + 1
	s.spent += p.robux
	G.addVip(s, Products.vipPoints(p.robux))
	if receiptId then
		table.insert(s.receipts, receiptId)
		while #s.receipts > 200 do
			table.remove(s.receipts, 1)
		end
	end
	emit(s, summary .. " (+" .. Products.vipPoints(p.robux) .. " pontos VIP)", "good")
	return true, summary
end

-- ======================================================================
-- Laço de tempo
-- ======================================================================
-- ---------- espionagem ----------
local SCOUTABLE = { pl = true, ai = true, fort = true }
function G.scoutCost(s): number
	return Data.SCOUT_GOLD * G.castle(s)
end
function G.scoutTime(s, o): number
	local h = s.world.home
	local dist = math.sqrt((o.x - h.x) ^ 2 + (o.y - h.y) ^ 2)
	return math.clamp(2 + dist / 14, 3, 12)
end
-- informação fresca sobre o alvo (ou nil)
function G.intel(s, id: number)
	local it = s.intel[tostring(id)]
	if it and G.now() - it.t <= Data.INTEL_TTL then
		return it
	end
	return nil
end
function G.sendScout(s, targetId: number): string?
	local o = G.objAt(s, targetId)
	if not o or not SCOUTABLE[o.k] then
		return "Só dá para espionar bases, nações rivais e Fortes"
	end
	if #s.scouts >= Data.SCOUT_MAX then
		return "Seus " .. Data.SCOUT_MAX .. " batedores já estão em missão"
	end
	for _, sc in s.scouts do
		if sc.target == targetId and sc.phase == "out" then
			return "Já há um batedor indo para lá"
		end
	end
	if o.k == "fort" and o.owner == "you" then
		return "Esta posição já é sua"
	end
	if o.k == "pl" and s.alliance and o.tag ~= "" and o.tag == s.alliance then
		return "É da sua aliança"
	end
	local cost = G.scoutCost(s)
	if s.res.gold < cost then
		return "Ouro insuficiente (" .. U.fmt(cost) .. ")"
	end
	s.res.gold -= cost
	local now = G.now()
	local travel = G.scoutTime(s, o)
	table.insert(s.scouts, { id = s.seq, target = targetId, tx = o.x, ty = o.y, phase = "out", start = now, arrive = now + travel, travel = travel })
	s.seq += 1
	G.track(s, "scout")
	return nil
end
local function scoutArrive(s, sc)
	local o = G.objAt(s, sc.target)
	sc.phase, sc.backEnd = "back", sc.arrive + sc.travel
	if not o then
		emit(s, "O batedor não encontrou o alvo.")
		return
	end
	local name = o.name
	if o.k == "fort" then
		local fo = U.find(Data.FORTS, function(f)
			return f.id == o.fid
		end)
		name = fo and fo.name or "Forte"
	end
	if o.k == "pl" and (o.shield or 0) > G.now() then
		report(s, { title = "Espionagem falhou · " .. tostring(name), win = false, lines = { "A base está protegida por escudo. O batedor voltou sem informações." }, loot = {}, scout = true })
		emit(s, "Espionagem bloqueada pelo escudo de " .. tostring(name) .. ".", "bad")
		return
	end
	local troops = U.copy(o.troops or {})
	local it = { t = G.now(), troops = troops, stash = U.copy(o.stash or {}), lvl = o.lvl, name = name }
	local lines = { "Tropas: " .. fmtT(troops) .. " (total " .. U.fmt(G.sumTroops(troops)) .. ")" }
	if o.k == "pl" and o.hero then
		it.hero = { id = o.hero.id, lvl = o.hero.lvl, stars = o.hero.stars or 0 }
		table.insert(lines, "Defensor: " .. Data.heroById(o.hero.id).name .. " Nv " .. o.hero.lvl)
	elseif o.k == "ai" or o.k == "fort" then
		table.insert(lines, "Comandante inimigo de nível " .. o.lvl * 3)
	end
	if o.k ~= "fort" then
		local parts = {}
		for _, x in Data.RES do
			table.insert(parts, U.fmt(math.floor((o.stash or {})[x] or 0)) .. " " .. Data.RES_NAME[x])
		end
		table.insert(lines, "Recursos à vista: " .. table.concat(parts, ", "))
	end
	-- comparação com o seu exército disponível
	local mine, theirs = G.troopPower(s.troops), G.troopPower(troops)
	local ratio = theirs > 0 and mine / theirs or 99
	local verdict = ratio >= 1.6 and "Vantagem clara para você" or ratio >= 1 and "Luta equilibrada, leve seus melhores comandantes" or ratio >= 0.6 and "Arriscado: treine mais tropas antes" or "Muito perigoso: eles são bem mais fortes"
	table.insert(lines, "Avaliação: " .. verdict)
	it.verdict = verdict
	s.intel[tostring(sc.target)] = it
	report(s, { title = "Espionagem · " .. tostring(name), win = true, lines = lines, loot = {}, scout = true })
	emit(s, "Relatório de espionagem de " .. tostring(name) .. " pronto.", "good")
	if o.k == "pl" and type(o.uid) == "number" then
		s._out = s._out or {}
		table.insert(s._out, { kind = "scouted", to = o.uid, from = s.uid, fromName = s.name, fromTag = s.alliance or "", at = G.now() })
	end
end
local function scoutTick(s, t: number)
	for i = #s.scouts, 1, -1 do
		local sc = s.scouts[i]
		if sc.phase == "out" and sc.arrive <= t then
			scoutArrive(s, sc)
		end
		if sc.phase == "back" and sc.backEnd <= t then
			table.remove(s.scouts, i)
		end
	end
	for k, it in s.intel do
		if t - it.t > Data.INTEL_TTL then
			s.intel[k] = nil
		end
	end
end

function G.tick(s)
	local t = G.now()
	local dt = math.clamp(t - s.last, 0, 8 * 3600)
	if t - s.last >= Data.AWAY_MIN then
		s.away = { sec = t - s.last, at = t }
	end
	s.last = t
	dailyLogin(s, t)
	dailyReset(s)
	G.bossEnsure(s)
	G.rallyExpire(s)
	G.airdropTick(s)
	G.villageTick(s)
	eventPower(s)
	-- produção (guarda até 30 min no edifício)
	for _, sl in Data.SLOTS do
		local b = s.b[sl.id]
		if b and Data.BUILDINGS[sl.type].prod and not G.buildingInQueue(s, sl.id) then
			local rate = G.slotRate(s, sl.id)
			b.acc = math.min(rate * 30, (b.acc or 0) + rate / 60 * dt)
		end
	end
	-- ajuda da aliança (oficiais NPC)
	if s.alliance and not G.realAlly(s) and t - s.helpTick > 3 then
		s.helpTick = t
		for _, q in G.queues(s) do
			if q.q and q.q.ask and q.q.helps < G.maxHelps(s) then
				q.q.helps += 1
				q.q["end"] -= math.max(10, (q.q["end"] - t) * 0.03)
			end
		end
	end
	for i, q in s.builders do
		if q and q["end"] <= t then
			local sl = Data.SLOT_BY_ID[q.slot]
			s.b[q.slot] = s.b[q.slot] or { lvl = 0, acc = 0 }
			s.b[q.slot].lvl = q.to
			s.builders[i] = false
			s.stats.built += 1
			emit(s, Data.BUILDINGS[sl.type].name .. " alcançou o nível " .. q.to .. "!", "good")
			if sl.type == "hq" then
				s.hqAt["hq_" .. q.to] = t
				emit(s, "QG Nv " .. q.to .. ": novos terrenos e uma nova oferta especial!", "good", "level")
			end
		end
	end
	for _, ty in Data.TROOP_TYPES do
		local q = s.training[ty]
		if q and q["end"] <= t then
			s.troops[q.key] = (s.troops[q.key] or 0) + q.n
			s.stats.trained += q.n
			s.training[ty] = nil
			emit(s, q.n .. " " .. Data.troopName(q.key) .. (q.from and " promovidos!" or " prontos!"), "good", nil, { t = "trained", ty = ty, tier = Data.troopTier(q.key), n = q.n })
		end
	end
	if s.researchQ and s.researchQ["end"] <= t then
		s.research[s.researchQ.id] = s.researchQ.to
		emit(s, "Pesquisa concluída: " .. s.researchQ.label, "good")
		s.researchQ = false
	end
	if s.healQ and s.healQ["end"] <= t then
		for k, n in s.healQ.troops do
			s.troops[k] = (s.troops[k] or 0) + n
		end
		emit(s, "Tropas curadas voltaram ao serviço.", "good")
		s.healQ = false
	end
	scoutTick(s, t)
	-- marchas
	for _, m in table.clone(s.marches) do
		if m.phase == "out" and m.arrive <= t then
			arrive(s, m)
		end
		if m.phase == "gather" and m.gatherEnd <= t then
			local o = G.objAt(s, m.target)
			if o then
				local g = math.min(m.amt, o.amt)
				m.load[o.res] = g
				o.amt -= g
				o.busy = 0
				if o.amt <= 50 then
					removeObj(s, o, true)
				end
			end
			m.phase, m.backStart, m.backEnd, m.retFrom = "back", m.gatherEnd, m.gatherEnd + m.travel, 1
		end
		if m.phase == "back" and m.backEnd <= t then
			home(s, m)
		end
	end
	-- nações rivais atacam a partir do QG 4 (menos nos dias da Trégua de Natal)
	if G.castle(s) >= 4 and not G.truceOn(t) then
		if s.nextRaid == 0 then
			scheduleRaid(s, t)
		elseif t >= s.nextRaid then
			if not G.shielded(s) then
				launchRaid(s, t)
			end
			scheduleRaid(s, t)
		end
	end
	for _, inc in table.clone(s.incoming) do
		if inc.arrive <= t then
			resolveRaid(s, inc)
		end
	end
	for _, o in s.world.objs do
		if o.k == "ai" then
			local target = aiTroops(o.lvl, 1)
			for k, v in target do
				o.troops[k] = math.min(v, (o.troops[k] or 0) + v * 0.004 * dt)
			end
			for _, r in Data.RES do
				o.stash[r] = math.min(4000 * o.lvl * Data.PROD_MUL[r], o.stash[r] + o.lvl * 2 * Data.PROD_MUL[r] * dt)
			end
			if math.random() < dt * 0.0004 * o.grow and o.lvl < 20 then
				o.lvl += 1
			end
		elseif o.k == "fort" then
			local held = (s.territory[o.fid] or 0) > t
			if o.owner == "you" and not held then
				-- fim da janela de controle: a posição volta a ficar em disputa
				o.owner = pick(Data.AI_NAMES)
				o["until"] = nil
				s.territory[o.fid] = nil
				local fo = U.find(Data.FORTS, function(f)
					return f.id == o.fid
				end)
				emit(s, fo.name .. " voltou a ficar em disputa. Recapture para renovar o bônus!", "bad")
				s.worldVer = (s.worldVer or 0) + 1
			elseif o.owner ~= "you" then
				local fo = U.find(Data.FORTS, function(f)
					return f.id == o.fid
				end)
				local target = G.fortTroops(fo)
				for k, v in target do
					o.troops[k] = math.min(v, (o.troops[k] or 0) + v * 0.002 * dt)
				end
			end
		end
	end
	-- presente da aliança
	if s.alliance and not s.giftReady and t >= s.nextGift then
		s.giftReady = true
		emit(s, "Um pacote de suprimentos da aliança chegou!", "good")
	end
end

-- ======================================================================
-- Ações pedidas pelo cliente (TUDO é validado aqui no servidor)
-- ======================================================================
local function isStr(v)
	return type(v) == "string" and #v <= 40
end
local function isInt(v, lo: number, hi: number)
	return type(v) == "number" and v == v and v >= lo and v <= hi and math.floor(v) == v
end
local function cleanTroops(t)
	if type(t) ~= "table" then
		return nil
	end
	local out = {}
	for _, k in Data.TROOP_KEYS do
		local v = t[k]
		if v ~= nil then
			if not isInt(v, 0, 1e7) then
				return nil
			end
			if v > 0 then
				out[k] = v
			end
		end
	end
	return out
end
G.cleanTroops = cleanTroops

local A = {}
G.actions = A

A.build = function(s, a)
	if not isStr(a.slot) then
		return "Inválido"
	end
	return G.startBuild(s, a.slot)
end
A.collect = function(s, a)
	if not isStr(a.slot) then
		return "Inválido"
	end
	local v = G.collect(s, a.slot)
	return nil, { got = v }
end
A.collectAll = function(s)
	return nil, { got = G.collectAll(s) }
end
A.train = function(s, a)
	if not isStr(a.key) or not isInt(a.n, 1, 1e6) or not table.find(Data.TROOP_KEYS, a.key) then
		return "Inválido"
	end
	return G.startTrain(s, a.key, a.n)
end
A.promote = function(s, a)
	if not isStr(a.from) or not isStr(a.to) or not isInt(a.n, 1, 1e6) or not table.find(Data.TROOP_KEYS, a.from) or not table.find(Data.TROOP_KEYS, a.to) then
		return "Inválido"
	end
	return G.startPromote(s, a.from, a.to, a.n)
end
A.heal = function(s)
	return G.startHeal(s)
end
A.research = function(s, a)
	if not isStr(a.id) then
		return "Inválido"
	end
	return G.startResearch(s, a.id)
end
local function queueArg(s, a)
	if not isStr(a.kind) then
		return nil
	end
	if a.kind == "build" and not isInt(a.i, 1, 2) then
		return nil
	end
	if a.kind == "train" and not (isStr(a.i) and Data.TRAIN_BUILDING[a.i]) then
		return nil
	end
	return G.getQueue(s, a.kind, a.i)
end
A.speedItem = function(s, a)
	local q = queueArg(s, a)
	local it = isStr(a.item) and Data.ITEMS[a.item]
	if not q or not it or it.kind ~= "speed" then
		return "Inválido"
	end
	local n = a.n or 1
	if not isInt(n, 1, 999) then
		return "Inválido"
	end
	if (s.items[a.item] or 0) < n then
		return "Item insuficiente"
	end
	s.items[a.item] -= n
	local cut = math.min(it.sec * n, math.max(0, q["end"] - G.now()))
	q["end"] -= it.sec * n
	G.evAdd(s, "speedMin", cut / 60)
	return nil
end
A.speedGems = function(s, a)
	local q = queueArg(s, a)
	if not q then
		return "Inválido"
	end
	local left = q["end"] - G.now()
	local c = G.gemCost(left)
	if s.gems < c then
		return "Diamantes insuficientes"
	end
	s.gems -= c
	G.evAdd(s, "speedMin", math.max(0, left) / 60)
	q["end"] = G.now()
	return nil
end
A.freeFinish = function(s, a)
	if a.kind ~= "build" then
		return "Só para construções"
	end
	local q = queueArg(s, a)
	if not q then
		return "Inválido"
	end
	if q["end"] - G.now() > G.perks(s).freeSec then
		return "Ainda falta muito tempo"
	end
	q["end"] = G.now()
	return nil
end
A.askHelp = function(s, a)
	local q = queueArg(s, a)
	if not q then
		return "Inválido"
	end
	if not s.alliance then
		return "Entre em uma aliança"
	end
	q.ask = true
	return nil
end
A.recruit = function(s, a)
	if not isStr(a.how) then
		return "Inválido"
	end
	local r, err = G.recruit(s, a.how)
	return err, r
end
A.heroXp = function(s, a)
	local hd = isStr(a.hero) and G.heroData(s, a.hero)
	local it = isStr(a.item) and Data.ITEMS[a.item]
	if not hd or not it or it.kind ~= "xp" then
		return "Inválido"
	end
	local n = a.n or 1
	if not isInt(n, 1, 999) then
		return "Inválido"
	end
	if (s.items[a.item] or 0) < n then
		return "Item insuficiente"
	end
	if hd.lvl >= G.heroMaxLvl(s) then
		return "Nível máximo (melhore o Gabinete de Guerra)"
	end
	s.items[a.item] -= n
	local up = G.addXp(s, hd, it.amt * n)
	return nil, { up = up }
end
A.starUp = function(s, a)
	local hd = isStr(a.hero) and G.heroData(s, a.hero)
	if not hd then
		return "Inválido"
	end
	return G.starUp(s, hd)
end
A.talent = function(s, a)
	local hd = isStr(a.hero) and G.heroData(s, a.hero)
	if not hd or not (a.branch == "atk" or a.branch == "def" or a.branch == "log") then
		return "Inválido"
	end
	if G.talentPoints(hd) <= 0 then
		return "Sem pontos de talento (suba de nível ou ganhe estrelas)"
	end
	if (hd.talents[a.branch] or 0) >= Data.TALENT_MAX then
		return "Ramo no máximo"
	end
	hd.talents[a.branch] = (hd.talents[a.branch] or 0) + 1
	return nil
end
A.talentReset = function(s, a)
	local hd = isStr(a.hero) and G.heroData(s, a.hero)
	if not hd then
		return "Inválido"
	end
	hd.talents = { atk = 0, def = 0, log = 0 }
	return nil
end
A.equip = function(s, a)
	local hd = isStr(a.hero) and G.heroData(s, a.hero)
	if not hd or not isStr(a.slot) then
		return "Inválido"
	end
	local okSlot = U.find(Data.GEAR_SLOTS, function(x)
		return x.id == a.slot
	end)
	if not okSlot then
		return "Inválido"
	end
	if a.set == nil or a.set == false then
		hd.gear[a.slot] = nil
		return nil
	end
	if not isStr(a.set) or not Data.SETS[a.set] then
		return "Inválido"
	end
	if hd.gear[a.slot] == a.set then
		return nil
	end
	if G.gearFree(s, a.set, a.slot) <= 0 then
		return "Você não tem essa peça livre"
	end
	hd.gear[a.slot] = a.set
	return nil
end
A.skinBuy = function(s, a)
	local hd = isStr(a.hero) and G.heroData(s, a.hero)
	local sk = isStr(a.skin) and Data.SKIN_BY_ID[a.skin]
	if not hd or not sk then
		return "Inválido"
	end
	local h = Data.heroById(hd.id)
	if h.look and h.look.suit then
		return "Este comandante usa terno: sem uniformes"
	end
	hd.skins = hd.skins or {}
	if hd.skins[sk.id] then
		return "Você já tem este uniforme"
	end
	if s.gems < sk.gems then
		return "Diamantes insuficientes"
	end
	s.gems -= sk.gems
	hd.skins[sk.id] = true
	hd.skin = sk.id
	emit(s, h.name .. " agora veste " .. sk.name .. "!", "good", sk.name)
	return nil
end
A.skinWear = function(s, a)
	local hd = isStr(a.hero) and G.heroData(s, a.hero)
	if not hd then
		return "Inválido"
	end
	if a.skin == false or a.skin == nil then
		hd.skin = false
		return nil
	end
	if not isStr(a.skin) or not Data.SKIN_BY_ID[a.skin] or not (hd.skins and hd.skins[a.skin]) then
		return "Você não tem este uniforme"
	end
	hd.skin = a.skin
	return nil
end
A.gearUp = function(s, a)
	local hd = isStr(a.hero) and G.heroData(s, a.hero)
	if not hd or not isStr(a.slot) then
		return "Inválido"
	end
	if not U.find(Data.GEAR_SLOTS, function(x)
		return x.id == a.slot
	end) then
		return "Inválido"
	end
	hd.gearLv = hd.gearLv or {}
	local lv = hd.gearLv[a.slot] or 0
	if lv >= Data.GEAR_UP_MAX then
		return "Encaixe no nível máximo"
	end
	local cost = Data.gearUpCost(lv)
	for r, v in cost do
		if (s.res[r] or 0) < v then
			return "Recursos insuficientes"
		end
	end
	for r, v in cost do
		s.res[r] -= v
	end
	hd.gearLv[a.slot] = lv + 1
	local slotName = U.find(Data.GEAR_SLOTS, function(x)
		return x.id == a.slot
	end).name
	emit(s, slotName .. " de " .. Data.heroById(hd.id).name .. " aprimorado para +" .. (lv + 1) .. "!", "good")
	return nil, { lvl = lv + 1 }
end
A.march = function(s, a)
	local troops = cleanTroops(a.troops)
	if not isInt(a.target, 1, 1e9) or not isStr(a.hero) or not troops or not (a.type == "attack" or a.type == "gather") then
		return "Inválido"
	end
	if a.hero2 ~= nil and not isStr(a.hero2) then
		return "Inválido"
	end
	return G.sendMarch(s, a.target, a.hero, troops, a.type, a.hero2)
end
A.scout = function(s, a)
	if not isInt(a.target, 1, 1e9) then
		return "Inválido"
	end
	return G.sendScout(s, a.target)
end
A.recall = function(s, a)
	if not isInt(a.id, 1, 1e9) then
		return "Inválido"
	end
	return G.recall(s, a.id)
end
A.buyItem = function(s, a)
	local it = isStr(a.item) and Data.ITEMS[a.item]
	local n = a.n or 1
	if not it or not isInt(n, 1, 100) then
		return "Inválido"
	end
	if s.gems < it.price * n then
		return "Diamantes insuficientes"
	end
	s.gems -= it.price * n
	s.items[a.item] = (s.items[a.item] or 0) + n
	return nil
end
A.useItem = function(s, a)
	local it = isStr(a.item) and Data.ITEMS[a.item]
	local n = a.n or 1
	if not isInt(n, 1, 999) then
		return "Inválido"
	end
	if not it or (s.items[a.item] or 0) < n then
		return "Item insuficiente"
	end
	if it.kind == "res" then
		s.items[a.item] -= n
		s.res[it.res] += it.amt * n
	elseif it.kind == "shield" then
		s.items[a.item] -= n
		s.shieldUntil = math.max(G.now(), s.shieldUntil) + it.sec * n
		s.incoming = {}
	elseif it.kind == "tp" then
		return "Toque num lugar livre do mapa-múndi para mudar a base"
	else
		return "Use este item no lugar certo (filas, comandantes ou recrutamento)"
	end
	return nil
end
A.claimQuest = function(s)
	local q = Data.QUESTS[s.quest]
	if not q or not q.check(s) then
		return "Missão ainda não concluída"
	end
	G.give(s, q.reward)
	s.quest += 1
	return nil, { rew = q.reward }
end
A.joinAlliance = function(s, a)
	if not isStr(a.tag) or not U.find(Data.ALLIANCES, function(x)
		return x.tag == a.tag
	end) then
		return "Inválido"
	end
	if s.alliance then
		return "Você já está em uma aliança"
	end
	s.alliance = a.tag
	s.nextGift = G.now() + 300
	return nil
end
A.leaveAlliance = function(s)
	if not s.alliance then
		return "Você não está em uma aliança"
	end
	if G.realAlly(s) then
		return "Use o painel da aliança para sair"
	end
	G.setAlliance(s, false)
	return nil
end
A.claimGift = function(s)
	if not s.giftReady then
		return "Ainda não chegou"
	end
	local k = math.max(1, G.castle(s))
	local rew = { food = 800 * k, steel = 800 * k, oil = 300 * k, gems = 10 }
	G.give(s, rew)
	s.giftReady = false
	s.nextGift = G.now() + 30 * 60
	return nil, { rew = rew }
end
A.claimLogin = function(s)
	if not s.login.gift then
		return "Já resgatado hoje"
	end
	local rew = G.loginGift(s.login.streak)
	G.give(s, rew)
	s.login.gift = false
	return nil, { rew = rew }
end
A.claimVipChest = function(s)
	local v = G.vipLevel(s)
	if v < 1 then
		return "Disponível a partir do VIP 1"
	end
	if s.vip.chestDay == G.dayNum() then
		return "Volte amanhã"
	end
	local rew = Data.vipChest(v)
	G.give(s, rew)
	s.vip.chestDay = G.dayNum()
	return nil, { rew = rew }
end
-- ======================================================================
-- Arena de Guerra: 3 adversários gerados perto dos seus pontos; temporada semanal com prêmio por liga
-- ======================================================================
function G.arenaWeek(t: number?): number
	return math.floor(((t or G.now()) - 3 * 86400) / 604800) -- semana começa na segunda 00:00 UTC
end
function G.arenaLeft(): number
	local w = G.arenaWeek()
	return (w + 1) * 604800 + 3 * 86400 - G.now()
end
-- vira o dia (lutas grátis) e a semana (prêmio da liga, pontos voltam pela metade)
function G.arenaCheck(s)
	local ar = s.arena
	local d = G.dayNum()
	if ar.day ~= d then
		ar.day = d
		ar.tickets = Data.ARENA_TICKETS
		ar.bought = 0
	end
	local w = G.arenaWeek()
	if ar.week ~= w then
		if ar.week >= 0 and (ar.wins + ar.losses) > 0 then
			ar.pending = Data.league(ar.best)
		end
		ar.week = w
		ar.pts = math.max(Data.ARENA_START, math.floor(Data.ARENA_START + (ar.pts - Data.ARENA_START) * 0.5))
		ar.best = ar.pts
		ar.wins, ar.losses = 0, 0
		ar.log = {}
	end
	return ar
end
local function bestHero(s)
	local best
	for _, hd in s.heroes do
		if not best or G.leadership(s, hd) > G.leadership(s, best) then
			best = hd
		end
	end
	return best
end
-- defesa na Arena que outros jogadores enfrentam (vai no cartão público)
function G.arenaCard(s)
	if not s.arena or G.castle(s) < 3 then
		return false
	end
	local hd = bestHero(s)
	if not hd then
		return false
	end
	return {
		wk = s.arena.week, pts = s.arena.pts, hero = hd.id, lvl = hd.lvl, stars = hd.stars,
		talents = U.copy(hd.talents), gear = U.copy(hd.gear), gearLv = U.copy(hd.gearLv or {}), skin = hd.skin or false, troops = G.campArmy(s, hd), mods = battleMods(s),
	}
end
-- troca um adversário gerado por um jogador real de força parecida (lista do servidor em s._arenaPool)
local function realOpp(s, rnd, i: number, myPow: number, used)
	local pool = s._arenaPool
	if type(pool) ~= "table" or myPow <= 0 then
		return nil
	end
	local lo, hi = ({ 0.55, 0.92, 1.08 })[i], ({ 0.95, 1.1, 1.6 })[i]
	local cands = {}
	for _, c in pool do
		local a = type(c) == "table" and c.ar
		local tr = type(a) == "table" and cleanTroops(a.troops)
		if tr and next(tr) and type(c.uid) == "number" and c.uid ~= s.uid and not used[c.uid] and type(a.hero) == "string" and Data.heroById(a.hero) then
			local r = G.arenaPower({ troops = tr, lvl = tonumber(a.lvl) or 1, stars = tonumber(a.stars) or 0 }) / myPow
			if r >= lo and r <= hi then
				table.insert(cands, c)
			end
		end
	end
	if #cands == 0 then
		return nil
	end
	local c = cands[1 + math.floor(rnd() * #cands)]
	local a = c.ar
	used[c.uid] = true
	return {
		name = tostring(c.name), tag = type(c.tag) == "string" and c.tag ~= "" and c.tag or "—", hero = a.hero,
		lvl = math.clamp(tonumber(a.lvl) or 1, 1, 99), stars = math.clamp(tonumber(a.stars) or 0, 0, 5),
		pts = a.wk == s.arena.week and math.max(0, tonumber(a.pts) or Data.ARENA_START) or Data.ARENA_START,
		diff = i, troops = cleanTroops(a.troops) or {}, real = true, uid = c.uid,
		talents = type(a.talents) == "table" and a.talents or {}, gear = type(a.gear) == "table" and a.gear or {}, gearLv = type(a.gearLv) == "table" and a.gearLv or {}, skin = type(a.skin) == "string" and a.skin or false, mods = type(a.mods) == "table" and a.mods or {},
	}
end
-- gera (e guarda) os 3 adversários da rodada atual
function G.arenaOpps(s)
	local ar = G.arenaCheck(s)
	if ar.oppSeed == ar.seed and #ar.opp == 3 then
		return ar.opp
	end
	local rnd = U.rng(ar.seed * 15485863 + (s.uid or 0) % 1000003 + ar.week * 101 + 7)
	local hd = bestHero(s)
	local base = hd and G.campArmy(s, hd) or { inf1 = 200, art1 = 150, tnk1 = 150 }
	local lvl = hd and hd.lvl or 1
	local stars = hd and hd.stars or 0
	local pool = {}
	for _, h in Data.HEROES do
		if h.id ~= "lawrence" then
			table.insert(pool, h.id)
		end
	end
	local out = {}
	local myPow = hd and G.arenaPower({ troops = base, lvl = lvl, stars = stars }) or 0
	local used = {}
	for i, df in Data.ARENA_DIFF do
		local real = realOpp(s, rnd, i, myPow, used)
		if real then
			table.insert(out, real)
			continue
		end
		local pts = math.max(0, ar.pts + math.floor((i - 2) * 60 + (rnd() - 0.5) * 80))
		local mult = df.mult * (0.96 + rnd() * 0.08)
		local troops = {}
		-- mistura diferente da sua: o adversário puxa um tipo de tropa
		local fav = Data.TROOP_TYPES[1 + math.floor(rnd() * #Data.TROOP_TYPES)]
		for k, n in base do
			local f = Data.troopType(k) == fav and 1.35 or 0.82
			troops[k] = math.max(1, math.floor(n * mult * f))
		end
		local rank = Data.ARENA_RANKS[math.clamp(Data.league(pts) + math.floor(rnd() * 2), 1, #Data.ARENA_RANKS)]
		table.insert(out, {
			name = rank .. " " .. Data.ARENA_NAMES[1 + math.floor(rnd() * #Data.ARENA_NAMES)],
			tag = Data.ARENA_TAGS[1 + math.floor(rnd() * #Data.ARENA_TAGS)],
			hero = pool[1 + math.floor(rnd() * #pool)],
			lvl = math.max(1, lvl + (i - 2) * 2 + math.floor(rnd() * 3) - 1),
			stars = math.clamp(stars + (i == 3 and 1 or 0) - (i == 1 and 1 or 0), 0, 5),
			pts = pts, diff = i, troops = troops,
		})
	end
	ar.opp = out
	ar.oppSeed = ar.seed
	return out
end
function G.arenaPower(o): number
	local p = 0
	for k, n in o.troops do
		p += n * (Data.troopDef(k).power or 1)
	end
	return math.floor(p + o.lvl * 120 + o.stars * 900)
end
A.arenaFight = function(s, a)
	if not isInt(a.i, 1, 3) or not isStr(a.hero) then
		return "Inválido"
	end
	local hd = G.heroData(s, a.hero)
	if not hd then
		return "Escolha um comandante"
	end
	local ar = G.arenaCheck(s)
	if ar.tickets <= 0 then
		return "Sem lutas hoje: compre mais ou volte amanhã"
	end
	local o = G.arenaOpps(s)[a.i]
	ar.tickets -= 1
	local foeMods = battleMods(s)
	if o.real then
		foeMods = { atk = tonumber(o.mods.atk) or 0, def = tonumber(o.mods.def) or 0, hp = tonumber(o.mods.hp) or 0 }
	end
	local r = G.battle({ troops = G.campArmy(s, hd), hero = hd, mods = battleMods(s) }, { troops = o.troops, hero = { id = o.hero, lvl = o.lvl, stars = o.stars, talents = o.talents or {}, gear = o.gear or {}, gearLv = o.gearLv or {}, skin = o.skin or false }, mods = foeMods })
	if o.real and type(o.uid) == "number" then
		s._out = s._out or {}
		table.insert(s._out, { kind = "arenaDef", to = o.uid, fromName = s.name, fromTag = s.alliance or "", win = r.win, at = G.now() })
	end
	local df = Data.ARENA_DIFF[o.diff]
	local delta
	if r.win then
		delta = df.win + math.clamp(math.floor((o.pts - ar.pts) / 20), -5, 10)
		ar.wins += 1
		s.stats.arenaWins += 1
		local rel = G.relicRoll(s, "arena")
		if rel then
			G.relicNote(s, rel)
		end
	else
		delta = -df.lose
		ar.losses += 1
	end
	local before = Data.league(ar.pts)
	ar.pts = math.max(0, ar.pts + delta)
	ar.best = math.max(ar.best, ar.pts)
	s.stats.league = math.max(s.stats.league or 1, Data.league(ar.best)) -- a conquista guarda a maior liga de sempre
	local out = { win = r.win, rounds = r.rounds, log = r.log, tl = r.tl, mix = r.mix, foeHero = o.hero, foe = o.name, delta = delta, pts = ar.pts, rewards = {} }
	if r.win then
		local rew = { gold = 250 * (G.castle(s) + 2) * o.diff }
		G.give(s, rew)
		out.rewards = rew
		out.xp = 200 * (G.castle(s) + 1) * o.diff
		G.addXp(s, hd, out.xp)
	else
		G.addXp(s, hd, 60 * (G.castle(s) + 1))
	end
	local after = Data.league(ar.pts)
	if after > before then
		out.promoted = after
		emit(s, "Arena: você subiu para a Liga " .. Data.LEAGUES[after].name .. "!", "good", "Liga " .. Data.LEAGUES[after].name)
	else
		emit(s, string.format("Arena: %s contra %s (%+d pontos)", r.win and "vitória" or "derrota", o.name, delta), r.win and "good" or "bad")
	end
	table.insert(ar.log, 1, { foe = o.name, win = r.win, d = delta, at = G.now() })
	while #ar.log > 8 do
		table.remove(ar.log)
	end
	ar.seed += 1 -- adversários novos depois de cada luta
	s.stats.arena += 1
	return nil, out
end
A.arenaRefresh = function(s, _a)
	local ar = G.arenaCheck(s)
	if s.gems < Data.ARENA_REFRESH_GEMS then
		return "Diamantes insuficientes"
	end
	s.gems -= Data.ARENA_REFRESH_GEMS
	ar.seed += 1
	return nil
end
A.arenaBuy = function(s, _a)
	local ar = G.arenaCheck(s)
	if ar.bought >= Data.ARENA_BUY_MAX then
		return "Limite de lutas extras de hoje"
	end
	if s.gems < Data.ARENA_BUY_GEMS then
		return "Diamantes insuficientes"
	end
	s.gems -= Data.ARENA_BUY_GEMS
	ar.bought += 1
	ar.tickets += 1
	return nil
end
A.arenaClaim = function(s, _a)
	local ar = G.arenaCheck(s)
	local li = ar.pending
	if not li or not Data.LEAGUES[li] then
		return "Nada para resgatar"
	end
	ar.pending = nil
	local rew = Data.LEAGUES[li].season
	G.give(s, rew)
	emit(s, "Prêmio da temporada da Arena: Liga " .. Data.LEAGUES[li].name, "good")
	return nil, { rew = rew }
end
-- escolher a nação: a primeira vez é grátis e dá o comandante da nação; trocar custa Diamantes
A.nationSet = function(s, a)
	local na = isStr(a.id) and Data.NATION_BY_ID[a.id]
	if not na then
		return "Inválido"
	end
	if s.nation == na.id then
		return "Você já é desta nação"
	end
	local first = not s.nation
	if not first then
		if s.gems < Data.NATION_CHANGE_GEMS then
			return "Diamantes insuficientes"
		end
		s.gems -= Data.NATION_CHANGE_GEMS
	end
	s.nation = na.id
	local out = { first = first }
	if first then
		local hd = G.heroData(s, na.hero)
		if hd then
			hd.medals += Data.NATION_GIFT_MEDALS
			out.medals = Data.NATION_GIFT_MEDALS
		elseif Data.heroById(na.hero) then
			table.insert(s.heroes, newHero(na.hero))
			out.hero = na.hero
		end
		emit(s, "Nação escolhida: " .. na.name .. "! " .. na.text .. ".", "good", na.name)
	else
		emit(s, "Agora você representa " .. na.name .. ". " .. na.text .. ".", "good")
	end
	return nil, out
end
A.honorBuy = function(s, a)
	if not isInt(a.i, 1, #Data.HONOR_SHOP) then
		return "Inválido"
	end
	local e = Data.HONOR_SHOP[a.i]
	if s.honor < e.cost then
		return "Honra insuficiente (doe para a aliança)"
	end
	s.honor -= e.cost
	local rew = { items = { [e.k] = e.n } }
	G.give(s, rew)
	return nil, { rew = rew }
end
A.campaign = function(s, a)
	if not isInt(a.path, 1, 10) or not isInt(a.stage, 1, 20) or not isStr(a.hero) then
		return "Inválido"
	end
	local out, err = G.campaignFight(s, a.path, a.stage, a.hero)
	return err, out
end
A.storySeen = function(s, a)
	if not isInt(a.n, 0, 20) then
		return "Inválido"
	end
	s.storySeen = math.max(s.storySeen, a.n)
	return nil
end
A.claimDaily = function(s, a)
	dailyReset(s)
	local d = isStr(a.id) and Data.DAILY_BY_ID[a.id]
	if not d then
		return "Inválido"
	end
	if s.daily.done[d.id] then
		return "Já resgatada"
	end
	if (s.daily.prog[d.id] or 0) < d.n then
		return "Missão ainda não cumprida"
	end
	s.daily.done[d.id] = true
	emit(s, "Missão diária: +" .. d.pts .. " pontos de atividade e de Passe", "good")
	G.passXp(s, d.pts)
	return nil
end
A.claimDailyChest = function(s, a)
	dailyReset(s)
	if not isInt(a.i, 1, #Data.DAILY_CHESTS) then
		return "Inválido"
	end
	local c = Data.DAILY_CHESTS[a.i]
	local key = "c" .. a.i
	if s.daily.chests[key] then
		return "Já aberto"
	end
	if G.dailyPts(s) < c.pts then
		return "Pontos de atividade insuficientes"
	end
	s.daily.chests[key] = true
	G.give(s, c.rew)
	emit(s, "Baú de atividade aberto!", "good")
	return nil, { rew = c.rew }
end
A.claimEvent = function(s, a)
	G.eventReset(s)
	if not isInt(a.i, 1, #Data.EVENT_TIERS) then
		return "Inválido"
	end
	local tier = Data.EVENT_TIERS[a.i]
	local key = "t" .. a.i
	if s.event.got[key] then
		return "Já aberto"
	end
	if s.event.pts < tier.pts then
		return "Pontos do evento insuficientes"
	end
	s.event.got[key] = true
	G.give(s, tier.rew)
	emit(s, "Baú do evento aberto!", "good")
	return nil, { rew = tier.rew }
end
A.claimAch = function(s, a)
	local ac = isStr(a.id) and Data.ACH_BY_ID[a.id]
	if not ac then
		return "Inválido"
	end
	local i = G.achNext(s, ac.id)
	if not i then
		return "Conquista completa"
	end
	if G.achValue(s, ac.id) < ac.tiers[i] then
		return "Ainda não alcançada"
	end
	s.ach[ac.id] = i
	s.gems += ac.gems[i]
	emit(s, "Conquista " .. ac.name .. " " .. i .. ": +" .. ac.gems[i] .. " Diamantes", "good")
	return nil, { rew = { gems = ac.gems[i] } }
end
local function mailById(s, id)
	for i, m in s.mail do
		if m.id == id then
			return m, i
		end
	end
	return nil, nil
end
A.readMail = function(s, a)
	if not isInt(a.id, 1, 1e9) then
		return "Inválido"
	end
	local m = mailById(s, a.id)
	if m then
		m.read = true
	end
	return nil
end
A.claimMail = function(s, a)
	if not isInt(a.id, 1, 1e9) then
		return "Inválido"
	end
	local m = mailById(s, a.id)
	if not m or not m.rew then
		return "Nada para resgatar"
	end
	if m.claimed then
		return "Já resgatado"
	end
	m.claimed, m.read = true, true
	G.give(s, m.rew)
	emit(s, "Recompensa do correio resgatada", "good")
	return nil, { rew = m.rew }
end
A.claimAllMail = function(s)
	local n = 0
	local all = {}
	for _, m in s.mail do
		m.read = true
		if m.rew and not m.claimed then
			m.claimed = true
			G.give(s, m.rew)
			G.addRew(all, m.rew)
			n += 1
		end
	end
	if n > 0 then
		emit(s, n .. " recompensa(s) do correio resgatada(s)", "good")
		return nil, { rew = all }
	end
	return nil
end
A.delMail = function(s, a)
	if not isInt(a.id, 1, 1e9) then
		return "Inválido"
	end
	local m, i = mailById(s, a.id)
	if not m then
		return nil
	end
	if m.rew and not m.claimed then
		return "Resgate a recompensa antes de apagar"
	end
	table.remove(s.mail, i)
	return nil
end
A.setting = function(s, a)
	if not (a.key == "sound" or a.key == "music" or a.key == "tutorial" or a.key == "daynight" or a.key == "weather" or a.key == "intro" or a.key == "fx") or type(a.value) ~= "boolean" then
		return "Inválido"
	end
	s.settings[a.key] = a.value
	return nil
end
-- ======================================================================
-- Academia Militar: quiz histórico diário
-- ======================================================================
-- as perguntas do dia (as mesmas para todos os jogadores)
function G.quizToday(day: number?): { number }
	local d = day or G.dayNum()
	local n = #Data.QUIZ
	local steps = { 5, 7, 11, 13, 17, 19, 23 }
	local step = steps[d % #steps + 1]
	local out = {}
	for k = 0, Data.QUIZ_PER_DAY - 1 do
		table.insert(out, (d * 11 + k * step) % n + 1)
	end
	return out
end
local function quizReset(s)
	local d = G.dayNum()
	if s.quiz.day ~= d then
		s.quiz = { day = d, i = 0, right = 0 }
	end
end
function G.quizState(s)
	quizReset(s)
	return s.quiz
end
function G.quizReady(s): number
	quizReset(s)
	return s.quiz.i < Data.QUIZ_PER_DAY and 1 or 0
end
A.quiz = function(s, a)
	quizReset(s)
	if not isInt(a.pick, 1, 4) then
		return "Inválido"
	end
	local q = s.quiz
	if q.i >= Data.QUIZ_PER_DAY then
		return "Você já respondeu o quiz de hoje"
	end
	local qi = G.quizToday()[q.i + 1]
	local Q = Data.QUIZ[qi]
	local ok = a.pick == Q.ok
	q.i += 1
	q.last = { q = qi, pick = a.pick, ok = ok }
	if ok then
		q.right += 1
		G.give(s, { gold = Data.QUIZ_GOLD * G.castle(s) })
	end
	if q.i >= Data.QUIZ_PER_DAY then
		G.track(s, "quiz")
		if q.right >= Data.QUIZ_PER_DAY then
			G.give(s, Data.QUIZ_BONUS)
			emit(s, "Academia Militar: 5 de 5! Bônus de 20 💎 e um Manual de Tática.", "good")
		else
			emit(s, "Academia Militar: " .. q.right .. " de " .. Data.QUIZ_PER_DAY .. " acertos hoje.", "info")
		end
	end
	return nil
end

-- ======================================================================
-- Jornal do Front: "neste dia na história"
-- ======================================================================
-- dia do ano (1–366) de um mês/dia, num ano bissexto fixo (fevereiro com 29)
local MONTH_START = { 0, 31, 60, 91, 121, 152, 182, 213, 244, 274, 305, 335 }
local function yday(m: number, d: number): number
	return MONTH_START[m] + d
end
-- data (UTC) do dia de jogo
function G.dateOf(day: number?): (number, number, number)
	local t = os.date("!*t", (day or G.dayNum()) * 86400) :: any
	return t.month, t.day, t.year
end
-- fatos da edição: os do mesmo dia; se não houver, o mais próximo no calendário
-- devolve a lista de índices em Data.HISTORY e se a data é exata
function G.newsFor(day: number?): ({ number }, boolean)
	local m, d = G.dateOf(day)
	local today = yday(m, d)
	local exact = {}
	local best, bestGap = 1, math.huge
	for i, h in Data.HISTORY do
		local yd = yday(h.m, h.d)
		if yd == today then
			table.insert(exact, i)
		end
		local gap = math.abs(yd - today)
		gap = math.min(gap, 366 - gap)
		-- empate: prefere o que já passou (a "semana" da edição)
		if gap < bestGap or (gap == bestGap and yd <= today) then
			best, bestGap = i, gap
		end
	end
	if #exact > 0 then
		return exact, true
	end
	return { best }, false
end
-- próximas datas marcantes depois de hoje
function G.newsNext(n: number, day: number?): { number }
	local m, d = G.dateOf(day)
	local today = yday(m, d)
	local list = {}
	for i, h in Data.HISTORY do
		local ahead = (yday(h.m, h.d) - today) % 366
		if ahead > 0 then
			table.insert(list, { i = i, a = ahead })
		end
	end
	table.sort(list, function(a, b)
		return a.a < b.a or (a.a == b.a and a.i < b.i)
	end)
	local out = {}
	for k = 1, math.min(n, #list) do
		out[k] = list[k].i
	end
	return out
end
function G.newsReady(s): number
	return s.news.day == G.dayNum() and 0 or 1
end
A.bossClaim = function(s, a)
	if not isInt(a.i, 1, #Data.BOSS_TIERS) then
		return "Inválido"
	end
	local b = G.bossReset(s)
	local tier = Data.BOSS_TIERS[a.i]
	if b.got[tostring(a.i)] then
		return "Já resgatado"
	end
	if b.dmg < tier.pts then
		return "Dano insuficiente"
	end
	b.got[tostring(a.i)] = true
	G.give(s, tier.rew)
	return nil, { rew = tier.rew }
end
A.bossGlobal = function(s)
	local b = G.bossReset(s)
	if b.gk then
		return "Já resgatado"
	end
	if b.hits <= 0 then
		return "Ataque o Trem Blindado hoje para participar"
	end
	if G.bossTotal(s) < Data.BOSS_GLOBAL_HP then
		return "O reino ainda não derrubou o trem"
	end
	b.gk = true
	G.give(s, Data.BOSS_GLOBAL_REW)
	return nil, { rew = Data.BOSS_GLOBAL_REW }
end

A.relicUp = function(s, a)
	local r = isStr(a.id) and Data.RELIC_BY_ID[a.id]
	if not r then
		return "Inválido"
	end
	local mu = s.museum
	local lv = mu.own[r.id] or 0
	if lv <= 0 then
		return "Você ainda não tem esta relíquia"
	end
	if lv >= Data.RELIC_MAX then
		return "Relíquia já está no nível máximo"
	end
	local cost = Data.relicUpCost(lv)
	if mu.frag < cost then
		return "Fragmentos insuficientes (" .. mu.frag .. "/" .. cost .. ")"
	end
	mu.frag -= cost
	mu.own[r.id] = lv + 1
	emit(s, r.name .. " restaurada para o nível " .. (lv + 1) .. "!", "good")
	return nil, { lvl = lv + 1 }
end
-- ---------- Corrida Espacial ----------
-- erro (texto) se o próximo lançamento não pode sair agora
function G.spaceCheck(s): string?
	local nx = Data.SPACE[s.space.stage + 1]
	if not nx then
		return "Programa espacial completo"
	end
	if G.castle(s) < nx.hq then
		return "Precisa do QG " .. nx.hq
	end
	for k, v in nx.cost do
		if (s.res[k] or 0) < v then
			return Data.RES_NAME[k] .. " insuficiente"
		end
	end
	return nil
end
A.spaceLaunch = function(s)
	local err = G.spaceCheck(s)
	if err then
		return err
	end
	local i = s.space.stage + 1
	local nx = Data.SPACE[i]
	for k, v in nx.cost do
		s.res[k] -= v
	end
	s.space.stage = i
	s.stats.space = i
	s.gems += nx.gems
	emit(s, "🚀 Lançamento: " .. nx.name .. " (" .. nx.y .. ")! +" .. nx.gems .. " 💎", "good", nil, { t = "launch", i = i })
	return nil, { rew = { gems = nx.gems } }
end

-- ---------- Datas Históricas ----------
function G.histToday(t: number?)
	local d = os.date("!*t", math.floor(t or G.now())) :: any
	for _, h in Data.HIST_DAYS do
		if h.m == d.month and h.d == d.day then
			return h
		end
	end
	return nil
end
local histCache = { day = -1, h = nil :: any }
function G.histBonus(key: string): number
	local d = G.dayNum()
	if histCache.day ~= d then
		histCache.day, histCache.h = d, G.histToday()
	end
	local h = histCache.h
	return h and h.bonus[key] or 0
end
-- próxima data histórica (para mostrar no painel do Jornal)
function G.histNext(t: number?)
	local base = math.floor(t or G.now())
	for k = 1, 366 do
		local h = G.histToday(base + k * 86400)
		if h then
			return h, k
		end
	end
	return nil, 0
end
function G.histReady(s): number
	return (G.histToday() and s.hist.day ~= G.dayNum()) and 1 or 0
end
A.histGift = function(s)
	local h = G.histToday()
	if not h then
		return "Hoje não é uma data histórica"
	end
	if s.hist.day == G.dayNum() then
		return "Você já pegou o presente de hoje"
	end
	s.hist.day = G.dayNum()
	s.hist.n += 1
	local rew = U.copy(h.rew)
	G.give(s, rew)
	return nil, { rew = rew }
end
-- ---------- Comboios do Atlântico ----------
function G.convoyRoute(id: string)
	for _, r in Data.CONVOY_ROUTES do
		if r.id == id then
			return r
		end
	end
	return nil
end
function G.convoyCargo(s, route): { [string]: number }
	local out = {}
	for k, v in Data.CONVOY_CARGO do
		out[k] = math.floor(v * G.castle(s) * route.mul)
	end
	return out
end
function G.convoyRisk(route, escort: boolean): number
	return escort and route.risk / 2 or route.risk
end
-- estado de um navio: "idle" (no porto), "sea" (navegando) ou "back" (voltou, carga para descarregar)
function G.convoyState(s, i: number): string
	local sh = s.convoy.ships[i]
	if not sh or not sh.route then
		return "idle"
	end
	return G.now() >= sh.done and "back" or "sea"
end
function G.convoyReady(s): number
	if G.castle(s) < Data.CONVOY_HQ then
		return 0
	end
	local n = 0
	for i = 1, Data.CONVOY_SHIPS do
		local st = G.convoyState(s, i)
		if st ~= "sea" then
			n += 1
		end
	end
	return n
end
A.convoySend = function(s, a)
	if G.castle(s) < Data.CONVOY_HQ then
		return "O porto abre no QG " .. Data.CONVOY_HQ
	end
	if not isInt(a and a.ship, 1, Data.CONVOY_SHIPS) then
		return "Navio inválido"
	end
	local route = type(a.route) == "string" and G.convoyRoute(a.route)
	if not route then
		return "Rota inválida"
	end
	if G.convoyState(s, a.ship) ~= "idle" then
		return "Este navio não está livre no porto"
	end
	local escort = a.escort == true
	if escort then
		local cost = Data.CONVOY_ESCORT_OIL * G.castle(s)
		if s.res.oil < cost then
			return "Petróleo insuficiente para a escolta"
		end
		s.res.oil -= cost
	end
	local t = G.now()
	s.convoy.ships[a.ship] = { route = route.id, start = t, done = t + route.min * 60, esc = escort }
	emit(s, "⚓ " .. Data.CONVOY_SHIP_NAMES[a.ship] .. " zarpou: " .. route.name .. " (" .. route.path .. ")", "good", nil, { t = "convoy", ship = a.ship })
	return nil
end
A.convoyClaim = function(s, a)
	if not isInt(a and a.ship, 1, Data.CONVOY_SHIPS) then
		return "Navio inválido"
	end
	if G.convoyState(s, a.ship) ~= "back" then
		return "O navio ainda não voltou"
	end
	local sh = s.convoy.ships[a.ship]
	local route = G.convoyRoute(sh.route)
	local cargo = G.convoyCargo(s, route)
	-- o ataque de U-boat é sorteado no servidor, com a chance mostrada no painel
	local hit = math.random() < G.convoyRisk(route, sh.esc == true)
	if hit then
		for k, v in cargo do
			cargo[k] = math.floor(v * (1 - Data.CONVOY_LOSS))
		end
	end
	G.give(s, cargo)
	s.convoy.ships[a.ship] = {}
	s.convoy.n += 1
	s.stats.convoys = (s.stats.convoys or 0) + 1
	if hit then
		emit(s, "💥 Um U-boat atacou o comboio! Metade da carga se perdeu.", "bad")
	else
		emit(s, "⚓ Comboio chegou inteiro ao porto!", "good")
	end
	return nil, { rew = cargo, hit = hit }
end
-- ---------- Sala de Criptografia ----------
-- mensagem e deslocamento do dia (iguais para todos os jogadores)
function G.cipherOf(day: number)
	local n = #Data.CIPHERS
	local c = Data.CIPHERS[(day * 3) % n + 1]
	local shift = 1 + (day * 7 + 3) % 25
	return c, shift
end
-- cifra de César: cada letra anda k casas no alfabeto
function G.caesar(text: string, k: number): string
	return (string.gsub(text, "%u", function(ch)
		return string.char((string.byte(ch) - 65 + k) % 26 + 65)
	end))
end
function G.cipherReady(s): number
	return (s.cipher.day ~= G.dayNum() and G.castle(s) >= 2) and 1 or 0
end
A.cipherSolve = function(s, a)
	local d = G.dayNum()
	if s.cipher.day == d then
		return "Você já decifrou a mensagem de hoje"
	end
	if not isInt(a and a.shift, 0, 25) then
		return "Posição do rotor inválida"
	end
	local _, shift = G.cipherOf(d)
	-- o jogador gira o rotor de volta: a posição certa desfaz o deslocamento
	if (a.shift + shift) % 26 ~= 0 then
		return "A mensagem ainda não faz sentido. Gire mais o rotor."
	end
	s.cipher.day = d
	s.cipher.n += 1
	s.stats.ciphers = (s.stats.ciphers or 0) + 1
	local rew = { gems = Data.CIPHER_GEMS, gold = Data.CIPHER_GOLD * G.castle(s) }
	G.give(s, rew)
	return nil, { rew = rew }
end
-- apagar o incêndio da base (grátis: basta tocar no fogo)
A.extinguish = function(s)
	if not G.burning(s) then
		return "Não há incêndio na base"
	end
	s.burnUntil = 0
	emit(s, "🚒 Incêndio apagado! A produção voltou ao normal.", "good")
	return nil
end
-- ---------- Ponte Aérea ----------
-- gera as caixas que caíram desde a última visita (no máximo AIRDROP_MAX no chão)
function G.airdropTick(s)
	local ad = s.airdrop
	if G.castle(s) < Data.AIRDROP_HQ then
		ad.last = G.now()
		return
	end
	local every = Data.AIRDROP_EVERY
	while G.now() - ad.last >= every do
		ad.last += every
		if #ad.list < Data.AIRDROP_MAX then
			-- lugar livre de pouso, escolhido pelo número da caixa
			ad.seq += 1
			local used = {}
			for _, c in ad.list do
				used[c.spot] = true
			end
			local spot = (ad.seq * 7) % Data.AIRDROP_SPOTS + 1
			for _ = 1, Data.AIRDROP_SPOTS do
				if not used[spot] then
					break
				end
				spot = spot % Data.AIRDROP_SPOTS + 1
			end
			table.insert(ad.list, { id = ad.seq, spot = spot, at = ad.last })
		end
	end
	if #ad.list >= Data.AIRDROP_MAX then
		ad.last = math.max(ad.last, G.now() - every) -- relógio não acumula com o chão cheio
	end
end
-- segundos até a próxima caixa
function G.airdropNext(s): number
	local ad = s.airdrop
	return math.max(0, ad.last + Data.AIRDROP_EVERY - G.now())
end
local function airdropRoll(s)
	local total = 0
	for _, g in Data.AIRDROP_LOOT do
		total += g.w
	end
	local x, pickI = math.random() * total, #Data.AIRDROP_LOOT
	for i, g in Data.AIRDROP_LOOT do
		x -= g.w
		if x < 0 then
			pickI = i
			break
		end
	end
	local g = Data.AIRDROP_LOOT[pickI]
	local rew: any = {}
	if g.res then
		rew[g.res] = g.perHq * G.castle(s)
	elseif g.item then
		rew.items = { [g.item] = 1 }
	elseif g.gems then
		rew.gems = g.gems
	end
	return rew, pickI
end
-- abre uma caixa (id) ou todas (id = nil)
A.airdropOpen = function(s, a)
	G.airdropTick(s)
	local ad = s.airdrop
	local id = a and a.id
	if id ~= nil and not isInt(id, 1, 1e9) then
		return "Caixa inválida"
	end
	local total: any = {}
	local picks = {}
	local keep = {}
	for _, c in ad.list do
		if id == nil or c.id == id then
			local rew, i = airdropRoll(s)
			G.give(s, rew)
			table.insert(picks, i)
			for k, v in rew do
				if k == "items" then
					total.items = total.items or {}
					for ik, iv in v do
						total.items[ik] = (total.items[ik] or 0) + iv
					end
				else
					total[k] = (total[k] or 0) + v
				end
			end
		else
			table.insert(keep, c)
		end
	end
	if #picks == 0 then
		return "Nenhuma caixa para abrir"
	end
	ad.list = keep
	ad.n += #picks
	s.stats.airdrops = (s.stats.airdrops or 0) + #picks
	return nil, { rew = total, picks = picks }
end

-- ---------- Vilarejos do mapa-múndi ----------
-- vilarejos que aparecem para este jogador (os colados na base ficam de fora)
function G.villageList(s)
	local out = {}
	local h = s.world.home
	for _, v in G.villages(s.world.seed) do
		if math.abs(v.x - h.x) + math.abs(v.y - h.y) > 4 then
			table.insert(out, v)
		end
	end
	return out
end
function G.villageById(s, id: number)
	for _, v in G.villageList(s) do
		if v.id == id then
			return v
		end
	end
	return nil
end
function G.villageFreed(s, id: number): boolean
	return s.vil.freed[tostring(id)] == true
end
function G.villageCount(s): number
	local n = 0
	for _, v in G.villageList(s) do
		if G.villageFreed(s, v.id) then
			n += 1
		end
	end
	return n
end
function G.villageTravel(s, v): number
	local h = s.world.home
	local d = math.sqrt((v.x - h.x) ^ 2 + (v.y - h.y) ^ 2)
	return math.clamp(math.floor(d * Data.VIL_SEC_PER_TILE), Data.VIL_TRAVEL_MIN, Data.VIL_TRAVEL_MAX)
end
function G.villageCost(s): number
	return Data.VIL_OIL * G.castle(s)
end
function G.villageTribute(s)
	local n, hq = G.villageCount(s), G.castle(s)
	local rew = {}
	for k, v in Data.VIL_TRIBUTE do
		rew[k] = v * hq * n
	end
	return rew, n
end
function G.villageTributeReady(s): boolean
	return G.castle(s) >= Data.VIL_HQ and s.vil.day ~= G.dayNum() and G.villageCount(s) > 0
end
local function villageRoll(s)
	local total = 0
	for _, g in Data.VIL_LOOT do
		total += g.w
	end
	local x, pickI = math.random() * total, #Data.VIL_LOOT
	for i, g in Data.VIL_LOOT do
		x -= g.w
		if x < 0 then
			pickI = i
			break
		end
	end
	local g = Data.VIL_LOOT[pickI]
	local rew: any = {}
	if g.res then
		rew[g.res] = g.perHq * G.castle(s)
	elseif g.item then
		rew.items = { [g.item] = 1 }
	elseif g.gems then
		rew.gems = g.gems
	end
	return rew, pickI
end
-- o avião chega: o vilarejo é libertado; quando volta, a viagem acaba
function G.villageTick(s)
	local tr = s.vil and s.vil.trip
	if not tr then
		return
	end
	local now = G.now()
	if not tr.done and now >= tr.arrive then
		tr.done = true
		local v = G.villageById(s, tr.id)
		if v and not G.villageFreed(s, v.id) then
			s.vil.freed[tostring(v.id)] = true
			s.vil.n += 1
			s.stats.villages = (s.stats.villages or 0) + 1
			local rew, i = villageRoll(s)
			G.give(s, rew)
			tr.pick = i
			local g = Data.VIL_LOOT[i]
			emit(s, "🏳️ " .. v.name .. " libertado! A patrulha achou: " .. g.ic .. " " .. g.label, "good", v.name .. " libertado!", { t = "village", id = v.id, x = v.x, y = v.y })
		end
	end
	if now >= tr.back then
		s.vil.trip = false
	end
end
A.villageScout = function(s, a)
	if G.castle(s) < Data.VIL_HQ then
		return "Os vilarejos abrem no QG nível " .. Data.VIL_HQ
	end
	if not isInt(a.id, 1, 99) then
		return "Vilarejo inválido"
	end
	local v = G.villageById(s, a.id)
	if not v then
		return "Vilarejo inválido"
	end
	if G.villageFreed(s, v.id) then
		return v.name .. " já foi libertado"
	end
	if s.vil.trip then
		return "O avião de reconhecimento ainda está em voo"
	end
	local cost = G.villageCost(s)
	if (s.res.oil or 0) < cost then
		return "Petróleo insuficiente (" .. U.fmt(cost) .. ")"
	end
	s.res.oil -= cost
	local now = G.now()
	local travel = G.villageTravel(s, v)
	s.vil.trip = { id = v.id, x = v.x, y = v.y, start = now, arrive = now + travel, back = now + travel * 2 }
	emit(s, "✈️ Avião de reconhecimento a caminho de " .. v.name .. " (" .. U.fmtTime(travel) .. ")", "info")
	return nil, { travel = travel }
end
A.villageTribute = function(s, _a)
	if G.castle(s) < Data.VIL_HQ then
		return "Os vilarejos abrem no QG nível " .. Data.VIL_HQ
	end
	if G.villageCount(s) == 0 then
		return "Liberte um vilarejo primeiro"
	end
	if s.vil.day == G.dayNum() then
		return "O tributo de hoje já foi coletado"
	end
	local rew, n = G.villageTribute(s)
	s.vil.day = G.dayNum()
	G.give(s, rew)
	emit(s, "🏳️ Tributo de " .. n .. " vilarejo(s) recebido", "good")
	return nil, { rew = rew }
end

-- ---------- Campo de Tiro de Artilharia ----------
local function rangeDay(s)
	if s.range.day ~= G.dayNum() then
		s.range.day = G.dayNum()
		s.range.shots = {}
	end
end
-- alvo e vento do tiro i de hoje (iguais no cliente e no servidor)
function G.rangeTarget(s, i: number, day: number?)
	local d = day or G.dayNum()
	local r = U.rng(d * 7919 + i * 104729 + ((s.uid or 0) % 100003) * 13 + 5)
	local lo, hi = Data.RANGE_DIST[1], Data.RANGE_DIST[2]
	local dist = math.floor(lo + r() * (hi - lo) + 0.5)
	local wind = math.floor((r() * 2 - 1) * Data.RANGE_WIND * 10 + 0.5) / 10
	return dist, wind
end
-- ponto de queda: sem arrasto, o vento empurra no sentido do tiro
function G.rangeImpact(angle: number, power: number, wind: number): (number, number)
	local a = math.rad(angle)
	local T = 2 * power * math.sin(a) / Data.RANGE_G
	local x = power * math.cos(a) * T + 0.5 * wind * T * T
	return math.floor(x * 10 + 0.5) / 10, T
end
function G.rangeScore(miss: number)
	for _, sc in Data.RANGE_SCORE do
		if miss <= sc.m then
			return sc.pts, sc.label
		end
	end
	return 0, "Errou"
end
function G.rangeLeft(s): number
	if s.range.day ~= G.dayNum() then
		return Data.RANGE_SHOTS
	end
	return Data.RANGE_SHOTS - #s.range.shots
end
function G.rangeReady(s): number
	return G.castle(s) >= Data.RANGE_HQ and G.rangeLeft(s) or 0
end
A.rangeFire = function(s, a)
	if G.castle(s) < Data.RANGE_HQ then
		return "O Campo de Tiro abre no QG nível " .. Data.RANGE_HQ
	end
	if not isInt(a.angle, Data.RANGE_ANGLE[1], Data.RANGE_ANGLE[2]) then
		return "Ângulo entre " .. Data.RANGE_ANGLE[1] .. "° e " .. Data.RANGE_ANGLE[2] .. "°"
	end
	if not isInt(a.power, Data.RANGE_POWER[1], Data.RANGE_POWER[2]) then
		return "Carga entre " .. Data.RANGE_POWER[1] .. " e " .. Data.RANGE_POWER[2]
	end
	rangeDay(s)
	local i = #s.range.shots + 1
	if i > Data.RANGE_SHOTS then
		return "Munição de hoje acabou. Volte amanhã!"
	end
	local dist, wind = G.rangeTarget(s, i)
	local x, T = G.rangeImpact(a.angle, a.power, wind)
	local miss = math.floor(math.abs(x - dist) * 10 + 0.5) / 10
	local pts, label = G.rangeScore(miss)
	table.insert(s.range.shots, { angle = a.angle, power = a.power, x = x, dist = dist, miss = miss, pts = pts })
	local rew: any = {}
	if pts > 0 then
		rew.gold = pts * Data.RANGE_GOLD * G.castle(s)
	end
	if pts == 3 then
		s.stats.bullseyes = (s.stats.bullseyes or 0) + 1
	end
	if i == Data.RANGE_SHOTS then
		local total = 0
		for _, sh in s.range.shots do
			total += sh.pts
		end
		if total == 3 * Data.RANGE_SHOTS then
			rew.gems = Data.RANGE_PERFECT_GEMS
		end
	end
	G.give(s, rew)
	local side = x < dist and "curto" or "longo"
	local msg = miss < 0.05 and "🎯 Em cheio!" or (string.format("%s %s m", side == "curto" and "Curto" or "Longo", (string.gsub(string.format("%.1f", miss), "%.", ","))))
	emit(s, "💥 " .. msg .. " · " .. label .. (pts > 0 and (" +" .. pts .. " pts") or ""), pts > 0 and "good" or "info", nil, { t = "range", angle = a.angle, power = a.power, wind = wind, x = x, dist = dist, T = T, pts = pts, label = label, msg = msg })
	return nil, { x = x, miss = miss, pts = pts, side = side, rew = rew }
end

-- ---------- "Bem-vindo de volta": o que ficou pronto enquanto o jogador estava fora ----------
-- devolve itens { ic, text, go, tab? } (go = atalho do HUD; tab = aba das Missões)
function G.awayList(s)
	local out = {}
	local function add(ic: string, text: string, go: string, tab: string?)
		table.insert(out, { ic = ic, text = text, go = go, tab = tab })
	end
	local free = 0
	for _, q in s.builders do
		if not q then
			free += 1
		end
	end
	if free > 0 then
		add("🔨", free == 1 and "Um construtor está livre" or (free .. " construtores estão livres"), "none")
	end
	local acc = 0
	for _, sl in Data.SLOTS do
		local b = s.b[sl.id]
		if b and Data.BUILDINGS[sl.type].prod then
			acc += math.floor(b.acc or 0)
		end
	end
	if acc > 0 then
		add("🌾", U.fmt(acc) .. " recursos esperando nos prédios: toque nos ícones sobre eles", "none")
	end
	if s.airdrop and #s.airdrop.list > 0 then
		add("📦", #s.airdrop.list .. " caixa(s) da Ponte Aérea no chão da base", "airdrop")
	end
	local back = 0
	if G.castle(s) >= Data.CONVOY_HQ then
		for i = 1, Data.CONVOY_SHIPS do
			if G.convoyState(s, i) == "back" then
				back += 1
			end
		end
	end
	if back > 0 then
		add("⚓", back .. " navio(s) voltaram ao porto com carga", "convoy")
	end
	if s.vil and G.villageTributeReady(s) then
		add("🏳️", "Tributo dos vilarejos libertados pronto", "villages")
	end
	if G.dailyReady(s) > 0 then
		add("🎯", "Missões diárias com prêmio para pegar", "missions")
	end
	if G.achReady(s) > 0 then
		add("🏆", "Conquistas com prêmio para pegar", "quests", "ach")
	end
	if s.range and G.rangeReady(s) > 0 then
		add("💥", G.rangeReady(s) .. " tiro(s) no Campo de Tiro hoje", "quests", "range")
	end
	if G.cipherReady(s) > 0 then
		add("🔐", "Mensagem cifrada nova na Sala de Criptografia", "quests", "cipher")
	end
	if s.morse and G.morseReady(s) > 0 then
		add("📡", "Mensagem nova para transmitir no Telégrafo", "quests", "morse")
	end
	if G.quizReady(s) > 0 then
		add("🎓", "Perguntas novas na Academia Militar", "quests", "quiz")
	end
	if G.wheelReady(s) > 0 then
		add("🎡", "Giro grátis na Roleta", "wheel")
	end
	if G.mailUnread(s) > 0 then
		add("✉️", G.mailUnread(s) .. " carta(s) no Correio", "mail")
	end
	if (s.unread or 0) > 0 then
		add("📜", s.unread .. " relatório(s) novo(s)", "reports")
	end
	if s.boss and G.castle(s) >= Data.BOSS_HQ and G.bossHitsLeft(s) > 0 then
		add("🚂", "Ataques disponíveis contra o Trem Blindado", "boss")
	end
	if G.xmasReady(s) > 0 then
		add("🎄", "Presente de Natal esperando", "xmas")
	end
	if G.histReady(s) > 0 then
		add("📅", "Hoje é uma data histórica: presente e bônus", "hist")
	end
	return out
end

-- ---------- Telégrafo Morse ----------
function G.morseWord(day: number?)
	local d = day or G.dayNum()
	local list = Data.MORSE_WORDS
	return list[(d * 5 + 2) % #list + 1]
end
-- palavra em Morse com "/" entre as letras
function G.morseOf(word: string): string
	local parts = {}
	for i = 1, #word do
		table.insert(parts, Data.MORSE[string.sub(word, i, i)] or "")
	end
	return table.concat(parts, "/")
end
function G.morseReady(s): number
	return (G.castle(s) >= Data.MORSE_HQ and s.morse.day ~= G.dayNum()) and 1 or 0
end
A.morseSend = function(s, a)
	if G.castle(s) < Data.MORSE_HQ then
		return "O telégrafo abre no QG nível " .. Data.MORSE_HQ
	end
	local d = G.dayNum()
	if s.morse.day == d then
		return "Você já transmitiu a mensagem de hoje"
	end
	local code = a and a.code
	if type(code) ~= "string" or #code > 120 or string.find(code, "[^%.%-/]") then
		return "Transmissão inválida"
	end
	local word = G.morseWord(d).w
	local want = G.morseOf(word)
	if code ~= want then
		-- diz qual letra está errada, para o jogador corrigir
		local got = string.split(code, "/")
		for i = 1, #word do
			if got[i] ~= Data.MORSE[string.sub(word, i, i)] then
				return "A letra " .. i .. " (" .. string.sub(word, i, i) .. ") chegou errada. Confira os sinais."
			end
		end
		return "Sinais demais no fim da mensagem"
	end
	s.morse.day = d
	s.morse.n += 1
	s.stats.morse = (s.stats.morse or 0) + 1
	local rew = { gems = Data.MORSE_GEMS, gold = Data.MORSE_GOLD * G.castle(s) }
	G.give(s, rew)
	return nil, { rew = rew }
end

-- ---------- Trégua de Natal ----------
function G.xmasOn(t: number?): boolean
	local d = os.date("!*t", math.floor(t or G.now())) :: any
	return (d.month == 12 and d.day >= 15) or (d.month == 1 and d.day <= 6)
end
-- 24 a 26 de dezembro: as nações rivais não atacam
function G.truceOn(t: number?): boolean
	local d = os.date("!*t", math.floor(t or G.now())) :: any
	return d.month == 12 and d.day >= 24 and d.day <= 26
end
function G.xmasReady(s): number
	return (G.xmasOn() and s.xmas.day ~= G.dayNum()) and 1 or 0
end
A.xmasGift = function(s)
	if not G.xmasOn() then
		return "O evento de Natal acabou"
	end
	local d = G.dayNum()
	if s.xmas.day == d then
		return "Você já abriu a caixa de hoje"
	end
	local total = 0
	for _, g in Data.XMAS_GIFTS do
		total += g.w
	end
	local x, pickI = math.random() * total, #Data.XMAS_GIFTS
	for i, g in Data.XMAS_GIFTS do
		x -= g.w
		if x < 0 then
			pickI = i
			break
		end
	end
	local rew = U.copy(Data.XMAS_GIFTS[pickI].rew)
	G.give(s, rew)
	s.xmas.day = d
	s.xmas.n = (s.xmas.n or 0) + 1
	return nil, { rew = rew, i = pickI }
end

-- ---------- Transferência de Base ----------
-- como a próxima transferência será paga: "free", "item" ou "gems"
function G.relocateCost(s): string
	if not s.tpFree and G.castle(s) < Data.TP_FREE_HQ then
		return "free"
	end
	if (s.items.tp or 0) > 0 then
		return "item"
	end
	return "gems"
end
-- erro (texto) se a base não pode ir para (x, y)
function G.relocateCheck(s, x: number, y: number): string?
	if not isInt(x, 3, Data.MAP - 4) or not isInt(y, 3, Data.MAP - 4) then
		return "Fora do mapa"
	end
	if #s.marches > 0 then
		return "Espere todas as marchas voltarem"
	end
	for dx = -2, 2 do
		for dy = -2, 2 do
			if not G.walkable(s.world.seed, x + dx, y + dy) then
				return "Terreno impróprio (água ou montanha)"
			end
		end
	end
	local h = s.world.home
	if h.x == x and h.y == y then
		return "Sua base já está aqui"
	end
	-- olha só os outros objetos: a base atual sai do lugar
	local saved = s.world.home
	s.world.home = { x = -99, y = -99 }
	local busy = occupied(s, x, y)
	s.world.home = saved
	if busy then
		return "Lugar ocupado"
	end
	return nil
end
A.relocate = function(s, a)
	local err = G.relocateCheck(s, a.x, a.y)
	if err then
		return err
	end
	local how = G.relocateCost(s)
	if how == "free" then
		s.tpFree = true
	elseif how == "item" then
		s.items.tp -= 1
	else
		if s.gems < Data.TP_GEMS then
			return "Diamantes insuficientes"
		end
		s.gems -= Data.TP_GEMS
	end
	s.world.home = { x = a.x, y = a.y }
	s.incoming = {}
	s.worldVer = (s.worldVer or 0) + 1
	emit(s, "Base transferida para X " .. a.x .. " · Y " .. a.y .. "!", "good", nil, { t = "tp", x = a.x, y = a.y })
	return nil, { how = how }
end

-- ---------- Desfile Militar ----------
function G.paradeOf(day: number)
	return Data.PARADES[day % #Data.PARADES + 1]
end
function G.paradeReady(s): number
	return (G.castle(s) >= Data.PARADE_HQ and s.parade.day ~= G.dayNum()) and 1 or 0
end
A.parade = function(s)
	if G.castle(s) < Data.PARADE_HQ then
		return "Precisa do QG " .. Data.PARADE_HQ
	end
	local d = G.dayNum()
	local pa = s.parade
	if pa.day == d then
		return "O desfile de hoje já aconteceu"
	end
	if G.sumTroops(s.troops) < Data.PARADE_MIN then
		return "Precisa de pelo menos " .. Data.PARADE_MIN .. " tropas na base"
	end
	pa.day = d
	pa.untilT = G.now() + Data.PARADE_HOURS * 3600
	pa.n = (pa.n or 0) + 1
	s.stats.parades = (s.stats.parades or 0) + 1
	local rew = { gold = Data.PARADE_GOLD * G.castle(s) }
	G.give(s, rew)
	-- o cliente monta o desfile com o melhor nível de cada tipo de tropa
	local best = {}
	for k, n in s.troops do
		if n > 0 then
			local ty, tier = string.match(k, "^(%a+)(%d)$")
			if ty and tonumber(tier) > (best[ty] or 0) then
				best[ty] = tonumber(tier)
			end
		end
	end
	local p = G.paradeOf(d)
	emit(s, "🎺 " .. p.name .. "! Moral alto por " .. Data.PARADE_HOURS .. " h: " .. Data.PARADE_TEXT, "good", nil, { t = "parade", best = best })
	return nil, { rew = rew }
end

A.newsRead = function(s)
	local d = G.dayNum()
	local n = s.news
	if n.day == d then
		return "Você já leu a edição de hoje"
	end
	n.streak = (n.day == d - 1) and math.min((n.streak or 0) + 1, Data.NEWS_STREAK) or 1
	n.day = d
	local rew: any = U.copy(Data.NEWS_BONUS)
	rew.gold = Data.NEWS_GOLD * G.castle(s)
	G.give(s, rew)
	local res: any = { rew = rew }
	if n.streak >= Data.NEWS_STREAK then
		G.give(s, Data.NEWS_STREAK_REW)
		res.streak = true
		G.addRew(rew, Data.NEWS_STREAK_REW)
		n.streak = 0
		emit(s, "Jornal do Front: 7 edições seguidas! Bônus de leitor fiel.", "good")
	end
	return nil, res
end

-- ---------- Roleta de Suprimentos ----------
local function wheelReset(s)
	local d = G.dayNum()
	if not s.wheel or s.wheel.day ~= d then
		s.wheel = { day = d, free = false, paid = 0, last = s.wheel and s.wheel.last or nil }
	end
end
function G.wheelState(s)
	wheelReset(s)
	return s.wheel
end
function G.wheelReady(s): number
	wheelReset(s)
	return s.wheel.free and 0 or 1
end
-- chance de cada fatia, em % (peso / soma dos pesos)
function G.wheelOdds(): { number }
	local total = 0
	for _, w in Data.WHEEL do
		total += w.w
	end
	local out = {}
	for i, w in Data.WHEEL do
		out[i] = w.w / total * 100
	end
	return out
end
function G.wheelPick(x: number): number
	local total = 0
	for _, w in Data.WHEEL do
		total += w.w
	end
	local acc = 0
	for i, w in Data.WHEEL do
		acc += w.w / total
		if x < acc then
			return i
		end
	end
	return #Data.WHEEL
end
A.wheel = function(s, a)
	wheelReset(s)
	local w = s.wheel
	local paid = a.paid == true
	if not paid and w.free then
		return "O giro grátis de hoje já foi usado"
	end
	if paid then
		if w.paid >= Data.WHEEL_PAID_MAX then
			return "Limite de giros extras de hoje"
		end
		if s.gems < Data.WHEEL_COST then
			return "Diamantes insuficientes"
		end
		s.gems -= Data.WHEEL_COST
		w.paid += 1
	else
		w.free = true
	end
	local i = G.wheelPick(math.random())
	w.last = i
	G.give(s, Data.WHEEL[i].rew)
	return nil, { i = i }
end

A.claimCard = function(s, _a)
	if G.cardDaysLeft(s) <= 0 then
		return "Cartão Mensal inativo"
	end
	if s.card.got == G.dayNum() then
		return "Já resgatado hoje"
	end
	s.card.got = G.dayNum()
	G.give(s, Data.CARD_DAILY)
	emit(s, "Cartão Mensal: +" .. Data.CARD_DAILY.gems .. " Diamantes (" .. G.cardDaysLeft(s) - 1 .. " dias restantes)", "good")
	return nil, { rew = Data.CARD_DAILY }
end
local function passGrab(s, lv: number, paid: boolean, out)
	local box = paid and s.pass.paid or s.pass.free
	local key = tostring(lv)
	if box[key] then
		return "Já resgatado"
	end
	box[key] = true
	local rew = Data.passReward(lv, paid)
	G.give(s, rew)
	G.addRew(out, rew)
	return nil
end
A.passClaim = function(s, a)
	G.passReset(s)
	if a.all then
		local out = {}
		local n = 0
		local lv = G.passLevel(s)
		for i = 1, lv do
			if passGrab(s, i, false, out) == nil then
				n += 1
			end
			if s.pass.prem and passGrab(s, i, true, out) == nil then
				n += 1
			end
		end
		if n == 0 then
			return "Nada para resgatar"
		end
		emit(s, "Passe de Guerra: " .. n .. " recompensas resgatadas!", "good")
		return nil, { rew = out }
	end
	if not isInt(a.lv, 1, Data.PASS_LEVELS) then
		return "Inválido"
	end
	if a.lv > G.passLevel(s) then
		return "Nível do passe ainda não alcançado"
	end
	local paid = a.paid == true
	if paid and not s.pass.prem then
		return "Precisa do Passe Premium"
	end
	local out = {}
	local err = passGrab(s, a.lv, paid, out)
	if err then
		return err
	end
	emit(s, "Passe de Guerra: recompensa do nível " .. a.lv .. " resgatada!", "good")
	return nil, { rew = out }
end
A.passBuyLevel = function(s, _a)
	G.passReset(s)
	if G.passLevel(s) >= Data.PASS_LEVELS then
		return "Passe já no nível máximo"
	end
	if s.gems < Data.PASS_LEVEL_GEMS then
		return "Diamantes insuficientes"
	end
	s.gems -= Data.PASS_LEVEL_GEMS
	G.passXp(s, Data.PASS_XP)
	return nil
end
-- ---------- Mercador Itinerante ----------
local function merchantReset(s)
	local d = G.dayNum()
	if s.merchant.day ~= d then
		s.merchant = { day = d, ref = 0, bought = {} }
	end
end
-- ofertas do dia (determinísticas: dia, renovações e jogador)
function G.merchantDeals(s)
	merchantReset(s)
	local rnd = U.rng(s.merchant.day * 7919 + s.merchant.ref * 104729 + (s.uid or 0) % 1000003 + 17)
	local total = 0
	for _, e in Data.MERCHANT_POOL do
		total += e.w
	end
	local out = {}
	local used = {}
	local guard = 0
	while #out < Data.MERCHANT_SLOTS and guard < 200 do
		guard += 1
		local x = rnd() * total
		local pick = Data.MERCHANT_POOL[#Data.MERCHANT_POOL]
		for _, e in Data.MERCHANT_POOL do
			if x < e.w then
				pick = e
				break
			end
			x -= e.w
		end
		if not used[pick.k] then
			used[pick.k] = true
			local n = pick.n[1] + math.floor(rnd() * (pick.n[2] - pick.n[1] + 1))
			local off = Data.MERCHANT_OFF[1 + math.floor(rnd() * #Data.MERCHANT_OFF)]
			local cur = (pick.gems or rnd() < 0.5) and "gems" or "gold"
			local gems = Data.ITEMS[pick.k].price * n * (100 - off) / 100
			local price = cur == "gems" and math.max(1, math.floor(gems + 0.5)) or math.floor(gems * Data.MERCHANT_GOLD_PER_GEM / 10 + 0.5) * 10
			table.insert(out, { k = pick.k, n = n, off = off, cur = cur, price = price })
		end
	end
	return out
end
function G.merchantRefreshLeft(s): number
	merchantReset(s)
	return Data.MERCHANT_REFRESH_MAX - s.merchant.ref
end
A.merchantBuy = function(s, a)
	if not isInt(a.i, 1, Data.MERCHANT_SLOTS) then
		return "Inválido"
	end
	local deal = G.merchantDeals(s)[a.i]
	if not deal then
		return "Inválido"
	end
	local key = tostring(a.i)
	if s.merchant.bought[key] then
		return "Já comprado"
	end
	if deal.cur == "gems" then
		if s.gems < deal.price then
			return "Diamantes insuficientes"
		end
		s.gems -= deal.price
	else
		if s.res.gold < deal.price then
			return "Ouro insuficiente"
		end
		s.res.gold -= deal.price
	end
	s.merchant.bought[key] = true
	s.items[deal.k] = (s.items[deal.k] or 0) + deal.n
	emit(s, "Mercador: " .. deal.n .. "× " .. Data.ITEMS[deal.k].name, "good")
	return nil, { rew = { items = { [deal.k] = deal.n } } }
end
A.merchantRefresh = function(s, _a)
	merchantReset(s)
	if s.merchant.ref >= Data.MERCHANT_REFRESH_MAX then
		return "O mercador volta com ofertas novas amanhã"
	end
	if s.gems < Data.MERCHANT_REFRESH_GEMS then
		return "Diamantes insuficientes"
	end
	s.gems -= Data.MERCHANT_REFRESH_GEMS
	s.merchant.ref += 1
	s.merchant.bought = {}
	return nil
end

-- ---------- Decorações ----------
A.decorBuy = function(s, a)
	local d = isStr(a.id) and Data.DECOR_BY_ID[a.id]
	if not d then
		return "Inválido"
	end
	if s.decor.own[d.id] then
		return "Já é sua"
	end
	if d.gems then
		if s.gems < d.gems then
			return "Diamantes insuficientes"
		end
		s.gems -= d.gems
	else
		if not G.canAfford(s, d.cost) then
			return "Recursos insuficientes"
		end
		G.pay(s, d.cost)
	end
	s.decor.own[d.id] = true
	-- coloca sozinha no primeiro espaço livre
	for i = 1, #Data.DECOR_SPOTS do
		if not s.decor.spots[tostring(i)] then
			s.decor.spots[tostring(i)] = d.id
			break
		end
	end
	emit(s, d.name .. " agora enfeita a sua base!", "good")
	return nil
end
A.decorPlace = function(s, a)
	if not isInt(a.spot, 1, #Data.DECOR_SPOTS) then
		return "Inválido"
	end
	local key = tostring(a.spot)
	if a.id == nil or a.id == false then
		s.decor.spots[key] = nil
		return nil
	end
	local d = isStr(a.id) and Data.DECOR_BY_ID[a.id]
	if not d or not s.decor.own[d.id] then
		return "Você não tem esta decoração"
	end
	-- cada decoração fica em um lugar só: sai de onde estava
	for k, v in s.decor.spots do
		if v == d.id then
			s.decor.spots[k] = nil
		end
	end
	s.decor.spots[key] = d.id
	return nil
end
A.readReports = function(s)
	s.unread = 0
	return nil
end

-- Executa uma ação. Retorna (erro, resultado).
local TRACK = { collect = "collect", collectAll = "collect", build = "build", train = "train", promote = "train", research = "research", recruit = "recruit", speedItem = "speed", speedGems = "speed", askHelp = "help", campaign = "camp", arenaFight = "camp", atwFight = "camp", heal = "heal", rangeFire = "mini", morseSend = "mini", cipherSolve = "mini", minesNew = "mini" }
function G.act(s, name: string, args)
	local f = type(name) == "string" and A[name]
	if not f then
		return "Ação desconhecida", nil
	end
	if type(args) ~= "table" then
		args = {}
	end
	G.tick(s)
	local err, res = f(s, args)
	if not err then
		local tk = TRACK[name]
		if tk then
			G.track(s, tk, name == "speedItem" and (tonumber(args.n) or 1) or 1)
		end
	end
	G.tick(s)
	return err, res
end

-- Capítulos de história liberados
function G.storyUnlocked(s): number
	local n = 0
	for i, ch in Data.STORY do
		if (ch.boss and s.stats.bossKills >= 1) or (not ch.boss and G.castle(s) >= (ch.hq or 0)) then
			n = i
		else
			break
		end
	end
	return n
end

-- sistemas em módulos separados (o verificador de tipos tem limite por arquivo)
local Mascots = if script then require(script.Parent.Mascots) else require("./Mascots")
Mascots(G)
local Ops = if script then require(script.Parent.Ops) else require("./Ops")
Ops(G)
local Visit = if script then require(script.Parent.Visit) else require("./Visit")
Visit(G)
local Hub = if script then require(script.Parent.Hub) else require("./Hub")
Hub(G)
local Mines = if script then require(script.Parent.Mines) else require("./Mines")
Mines(G)
local Herald = if script then require(script.Parent.Herald) else require("./Herald")
Herald(G)
local AllyGift = if script then require(script.Parent.AllyGift) else require("./AllyGift")
AllyGift(G)
local Atw = if script then require(script.Parent.Atw) else require("./Atw")
Atw(G)
local Guard = if script then require(script.Parent.Guard) else require("./Guard")
Guard(G)
local Bonds = if script then require(script.Parent.Bonds) else require("./Bonds")
Bonds(G)
local Chron = if script then require(script.Parent.Chron) else require("./Chron")
Chron(G)
local Featured = if script then require(script.Parent.Featured) else require("./Featured")
Featured(G)
local GemMine = if script then require(script.Parent.GemMine) else require("./GemMine")
GemMine(G)
local Codes = if script then require(script.Parent.Codes) else require("./Codes")
Codes(G)
local Assist = if script then require(script.Parent.Assist) else require("./Assist")
Assist(G)
local Badges = if script then require(script.Parent.Badges) else require("./Badges")
Badges(G)
local Air = if script then require(script.Parent.Air) else require("./Air")
Air(G)
local Forms = if script then require(script.Parent.Forms) else require("./Forms")
Forms(G)
local Titles = if script then require(script.Parent.Titles) else require("./Titles")
Titles(G)
local Radar = if script then require(script.Parent.Radar) else require("./Radar")
Radar(G)
local Reinf = if script then require(script.Parent.Reinf) else require("./Reinf")
Reinf(G)
local Flags = if script then require(script.Parent.Flags) else require("./Flags")
Flags(G)
local Treasure = if script then require(script.Parent.Treasure) else require("./Treasure")
Treasure(G)
local NationWar = if script then require(script.Parent.NationWar) else require("./NationWar")
NationWar(G)
local Forge = if script then require(script.Parent.Forge) else require("./Forge")
Forge(G)
local Monument = if script then require(script.Parent.Monument) else require("./Monument")
Monument(G)
local Fund = if script then require(script.Parent.Fund) else require("./Fund")
Fund(G)
local Ranks = if script then require(script.Parent.Ranks) else require("./Ranks")
Ranks(G)
local Flak = if script then require(script.Parent.Flak) else require("./Flak")
Flak(G)

return G
