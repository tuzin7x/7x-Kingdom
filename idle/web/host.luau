-- Ponte entre o navegador e a lógica Luau (G). O navegador chama as funções globais com texto JSON.
-- (Este arquivo é colado depois de Data e Idle pelo web/build.py; G já existe.)
local D = G.Data
local NOW = 0
G.now = function()
	return NOW
end

-- ---------- JSON mínimo ----------
local enc
local function encStr(s: string): string
	s = string.gsub(s, '[%c"\\]', function(c)
		if c == '"' then
			return '\\"'
		elseif c == "\\" then
			return "\\\\"
		elseif c == "\n" then
			return "\\n"
		end
		return string.format("\\u%04x", string.byte(c))
	end)
	return '"' .. s .. '"'
end
enc = function(v): string
	local t = type(v)
	if t == "nil" then
		return "null"
	elseif t == "boolean" then
		return v and "true" or "false"
	elseif t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			return "0"
		end
		if v == math.floor(v) and math.abs(v) < 1e15 then
			return string.format("%d", v)
		end
		return string.format("%.14g", v)
	elseif t == "string" then
		return encStr(v)
	elseif t == "table" then
		local n = #v
		if n > 0 or next(v) == nil then
			local out = table.create(n)
			for i = 1, n do
				out[i] = enc(v[i])
			end
			return "[" .. table.concat(out, ",") .. "]"
		end
		local out = {}
		for k, x in v do
			table.insert(out, encStr(tostring(k)) .. ":" .. enc(x))
		end
		return "{" .. table.concat(out, ",") .. "}"
	end
	return "null"
end

local function dec(str: string)
	local i = 1
	local function ws()
		i = string.find(str, "[^ \t\r\n]", i) or #str + 1
	end
	local val
	local function str_()
		local out = {}
		i += 1
		while true do
			local c = string.sub(str, i, i)
			if c == '"' then
				i += 1
				break
			elseif c == "\\" then
				local e = string.sub(str, i + 1, i + 1)
				if e == "u" then
					table.insert(out, utf8.char(tonumber(string.sub(str, i + 2, i + 5), 16) or 63))
					i += 6
				else
					table.insert(out, ({ n = "\n", t = "\t", r = "\r", b = "\b", f = "\f" })[e] or e)
					i += 2
				end
			elseif c == "" then
				break
			else
				local j = string.find(str, '["\\]', i) or #str + 1
				table.insert(out, string.sub(str, i, j - 1))
				i = j
			end
		end
		return table.concat(out)
	end
	val = function()
		ws()
		local c = string.sub(str, i, i)
		if c == "{" then
			local t = {}
			i += 1
			ws()
			if string.sub(str, i, i) == "}" then
				i += 1
				return t
			end
			while true do
				ws()
				local k = str_()
				ws()
				i += 1 -- :
				t[k] = val()
				ws()
				local d = string.sub(str, i, i)
				i += 1
				if d ~= "," then
					break
				end
			end
			return t
		elseif c == "[" then
			local t = {}
			i += 1
			ws()
			if string.sub(str, i, i) == "]" then
				i += 1
				return t
			end
			while true do
				table.insert(t, val())
				ws()
				local d = string.sub(str, i, i)
				i += 1
				if d ~= "," then
					break
				end
			end
			return t
		elseif c == '"' then
			return str_()
		elseif string.sub(str, i, i + 3) == "true" then
			i += 4
			return true
		elseif string.sub(str, i, i + 4) == "false" then
			i += 5
			return false
		elseif string.sub(str, i, i + 3) == "null" then
			i += 4
			return nil
		end
		local j = string.find(str, "[^%d%.eE%+%-]", i) or #str + 1
		local n = tonumber(string.sub(str, i, j - 1))
		i = j
		return n or 0
	end
	return val()
end

-- ---------- estado ----------
local S: any = nil

-- chaves numéricas do save (eq é por nome; o resto são listas)
local function regionIndex(stage: number): number
	return math.floor((stage - 1) / D.BOSS_EVERY) % #D.REGIONS + 1
end

local function view()
	local s = S
	local st = G.stats(s)
	local boss = G.isBoss(s.stage)
	local reg = G.region(s.stage)
	local ri = regionIndex(s.stage)
	local mob = boss and 4 or ((s.stage + s.wave) % 3) + 1
	local cycle = math.floor((s.stage - 1) / (D.BOSS_EVERY * #D.REGIONS)) + 1
	local ROMAN = { "", " II", " III", " IV", " V", " VI", " VII", " VIII", " IX", " X" }
	local train = {}
	local tr = s.train or {}
	for _, t in D.TRAIN do
		local l = tr[t.id] or 0
		table.insert(train, { id = t.id, name = t.name, icon = t.icon, pct = t.pct, lvl = l, cost = D.trainCost(t, l), mult = (1 + t.pct) ^ l })
	end
	local v = {
		name = s.name, lvl = s.lvl, xp = s.xp, xpNeed = D.xpNeed(s.lvl),
		gold = math.floor(s.gold), seeds = s.seeds, gems = s.gems,
		stage = s.stage, best = s.best, wave = s.wave, waves = D.WAVES, blocked = s.blocked,
		class = s.class or "", power = G.power(s), boss = boss,
		region = ri, regionName = reg.name .. (ROMAN[cycle] or (" " .. cycle)), mob = mob, train = train,
		mobName = boss and reg.boss or reg.mobs[mob],
		zone = string.format("%d-%d", math.floor((s.stage - 1) / D.BOSS_EVERY) + 1, (s.stage - 1) % D.BOSS_EVERY + 1),
		fight = {
			hp = math.max(0, s.fight.hp), max = s.fight.max, heroHp = math.max(0, s.fight.heroHp), heroMax = st.hp,
			walk = s.fight.walk, t = s.fight.t or 0, bossTime = D.BOSS_TIME,
		},
		heroDps = G.heroDps(st), enemyDps = G.enemyDps(st, s.stage, boss), aspd = D.HERO.aspd * (1 + st.aspd),
		st = st, eq = s.eq, pending = s.pending, compare = G.compare(s),
		pendingSell = s.pending and G.sellValue(s.pending) or 0,
		chest = {
			lvl = s.chest.lvl, upEnd = s.chest.upEnd or 0, max = #D.CHEST,
			odds = G.chestOdds(s.chest.lvl), next = G.chestOdds(s.chest.lvl + 1),
			cost = D.chestUpCost(s.chest.lvl), time = D.chestUpTime(s.chest.lvl),
		},
		kills = s.stats.kills, bosses = s.stats.bosses, opened = s.stats.opened,
		offline = s.offline, ev = s.ev, now = NOW,
		classLvl = D.CLASS_LVL,
	}
	s.ev = {}
	return v
end

local function setNow(t)
	local n = tonumber(t)
	if n and n > 0 then
		NOW = n
	end
end

-- dados fixos (raridades, espaços, classes, regiões) para a interface
function static(_arg: string): string
	return enc({ rarity = D.RARITY, slots = D.SLOTS, classes = D.CLASSES, regions = D.REGIONS, statName = D.STAT_NAME, subs = D.SUBS, offlineMax = D.OFFLINE_MAX })
end

-- arg: {now, save?}  — começa um jogo novo ou carrega o salvo e calcula os ganhos offline
function start(arg: string): string
	local a = dec(arg) or {}
	setNow(a.now)
	local loaded = nil
	if type(a.save) == "string" and #a.save > 2 then
		local ok, t = pcall(dec, a.save)
		if ok and type(t) == "table" and t.v == 1 and type(t.eq) == "table" then
			loaded = t
		end
	end
	if loaded then
		S = loaded
		S.ev = {}
		G.login(S)
	else
		S = G.newState("Herói", math.floor(NOW * 1000) % 2147483646 + 1)
	end
	return enc(view())
end

function tick(arg: string): string
	setNow(arg)
	G.tick(S)
	return enc(view())
end

-- arg: {now, name, args}
function act(arg: string): string
	local a = dec(arg) or {}
	setNow(a.now)
	G.tick(S)
	local err = G.act(S, a.name, a.args)
	return enc({ err = err or "", v = view() })
end

function save(_arg: string): string
	local ev = S.ev
	S.ev = {}
	local out = enc(S)
	S.ev = ev
	return out
end
