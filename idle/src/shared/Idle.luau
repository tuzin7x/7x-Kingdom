-- 7x Kingdom: Linha de Frente — lógica do jogo (Luau puro). Roda no servidor; o cliente só mostra o estado.
-- Batalha automática por fases, Baú de equipamentos com chances à mostra, nível, classe e ganhos offline.
-- A batalha usa valores esperados (sem sorte por golpe): o mesmo estado sempre dá o mesmo resultado.
local Data = if script then require(script.Parent.Data) else require("./Data")

local G = {}
G.Data = Data
G.now = function(): number
	return os.time()
end
G.STEP = 0.25 -- passo da simulação da batalha (s)
G.MAX_DT = 5 -- um tick nunca simula mais que isto (o resto vira ganho offline)

-- ---------- utilidades ----------
-- sorteio próprio guardado no estado (Park-Miller): o servidor e os testes reproduzem o mesmo resultado
local function rnd(s): number
	s.seed = (s.seed * 16807) % 2147483647
	return s.seed / 2147483647
end
G.rnd = rnd
local function emit(s, text: string, kind: string?)
	s.ev = s.ev or {}
	table.insert(s.ev, { text = text, kind = kind or "info" })
	while #s.ev > 20 do
		table.remove(s.ev, 1)
	end
end
G.emit = emit
local function round(x: number, p: number?): number
	local m = 10 ^ (p or 0)
	return math.floor(x * m + 0.5) / m
end

-- ---------- estado ----------
function G.newState(name: string, seed: number?)
	local s = {
		v = 1, name = name, lvl = 1, xp = 0, gold = 0, seeds = 10, gems = Data.START_GEMS,
		skills = { owned = {}, eq = {}, cd = {} } :: any, pets = { owned = {}, eq = nil :: string? } :: any, casts = {}, castN = 0, lastSummon = nil :: any,
		stage = 1, best = 0, wave = 1, blocked = false, class = nil :: string?,
		eq = {} :: { [string]: any }, pending = nil :: any,
		chest = { lvl = 1, upEnd = nil :: number? },
		fight = {} :: any, seedFrac = 0, seq = 1,
		seed = math.clamp(math.floor(tonumber(seed) or 12345), 1, 2147483646),
		stats = { kills = 0, opened = 0, bosses = 0, trains = 0, summons = 0, dungeons = 0 },
		offline = nil :: any, ev = {}, train = { atk = 0, hp = 0, def = 0 },
		lastTick = G.now(), lastSeen = G.now(),
	}
	G.startStage(s)
	return s
end

-- saves de antes das Habilidades e Mascotes ganham os campos novos
function G.ensure(s)
	s.skills = s.skills or { owned = {}, eq = {}, cd = {} }
	s.skills.owned = s.skills.owned or {}
	s.skills.eq = s.skills.eq or {}
	s.skills.cd = s.skills.cd or {}
	s.pets = s.pets or { owned = {} }
	s.pets.owned = s.pets.owned or {}
	s.casts = s.casts or {}
	s.castN = s.castN or 0
	s.gems = s.gems or 0
	s.train = s.train or { atk = 0, hp = 0, def = 0 }
	s.cmdrs = s.cmdrs or { owned = {} }
	s.cmdrs.owned = s.cmdrs.owned or {}
	s.stats.trains = s.stats.trains or 0
	s.stats.summons = s.stats.summons or 0
	s.stats.dungeons = s.stats.dungeons or 0
	s.daily = s.daily or { day = -1, base = {}, got = {}, bonus = false }
	s.ach = s.ach or {}
	s.dungeons = s.dungeons or {}
	for _, d in Data.DUNGEONS do
		s.dungeons[d.id] = s.dungeons[d.id] or { best = 0, used = 0, day = 0 }
	end
end

-- ---------- atributos ----------
function G.isBoss(stage: number): boolean
	return stage % Data.BOSS_EVERY == 0
end
function G.region(stage: number)
	local i = math.floor((stage - 1) / Data.BOSS_EVERY) % #Data.REGIONS + 1
	return Data.REGIONS[i]
end
-- bônus do comandante ativo (raridade, nível e especialidade) + bônus de coleção
function G.cmdrBonus(s)
	local box = s.cmdrs
	local out = { atk = 0, hp = 0, coll = 0, spec = 1 }
	if not box then
		return out
	end
	local n = 0
	for _ in box.owned do
		n += 1
	end
	out.coll = Data.CMDR_COLLECTION * n
	local def = box.eq and Data.CMDR_BY_ID[box.eq]
	local o = box.eq and box.owned[box.eq]
	if def and o then
		local cl = s.class and Data.CLASS_BY_ID[s.class]
		local m = 1
		if cl and cl.name == def.spec then
			m = Data.CMDR_SPEC_MATCH
		elseif def.spec == "Todas as tropas" or def.spec == "Logística" then
			m = Data.CMDR_SPEC_ANY
		end
		local b = Data.CMDR_BONUS[def.r] * (1 + Data.CMDR_LVL * (o.lvl - 1)) * m
		out.atk, out.hp, out.spec = b, b, m
	end
	return out
end
function G.stats(s)
	local L = s.lvl
	local st = {
		atk = Data.HERO.atk + Data.HERO_GROWTH.atk * (L - 1),
		hp = Data.HERO.hp + Data.HERO_GROWTH.hp * (L - 1),
		def = Data.HERO.def + Data.HERO_GROWTH.def * (L - 1),
		crit = 0.05, critDmg = Data.HERO.critMul - 1, aspd = 0, steal = 0, dodge = 0, block = 0,
	}
	for _, it in s.eq do
		st[it.main.k] += it.main.v
		for _, sb in it.subs do
			st[sb.k] += sb.v
		end
	end
	local tr = s.train or {}
	for _, t in Data.TRAIN do
		st[t.id] *= (1 + t.pct) ^ (tr[t.id] or 0)
	end
	local pet = G.pet(s)
	if pet then
		local m = 1 + Data.PET_LVL * (pet.lvl - 1)
		st.atk *= 1 + (pet.def.bonus.atkPct or 0) * m
		st.hp *= 1 + (pet.def.bonus.hpPct or 0) * m
		st.def *= 1 + (pet.def.bonus.defPct or 0) * m
	end
	local cb = G.cmdrBonus(s)
	st.atk *= (1 + cb.atk) * (1 + cb.coll)
	st.hp *= 1 + cb.hp
	local c = s.class and Data.CLASS_BY_ID[s.class]
	if c then
		local b = c.bonus
		st.hp *= 1 + (b.hpPct or 0)
		st.def *= 1 + (b.defPct or 0)
		st.atk *= 1 + (b.atkPct or 0)
		st.aspd += b.aspd or 0
		st.crit += b.crit or 0
	end
	st.crit = math.min(st.crit, 1)
	st.dodge = math.min(st.dodge, 0.5)
	st.block = math.min(st.block, 0.5)
	return st
end
function G.heroDps(st, haste: number?): number
	return st.atk * Data.HERO.aspd * (1 + st.aspd + (haste or 0)) * (1 + st.crit * st.critDmg)
end
-- mascote equipado: { def, lvl } ou nil
function G.pet(s)
	local id = s.pets and s.pets.eq
	local o = id and s.pets.owned[id]
	if not o then
		return nil
	end
	return { def = Data.PET_BY_ID[id], lvl = o.lvl }
end
function G.petDps(s, st): number
	local p = G.pet(s)
	if not p then
		return 0
	end
	return p.def.dps * (1 + Data.PET_LVL * (p.lvl - 1)) * st.atk
end
function G.skillMult(lvl: number): number
	return 1 + Data.SKILL_LVL * (lvl - 1)
end
-- dano médio por segundo das habilidades de dano equipadas (para Poder e ganhos offline)
function G.skillDps(s, st): number
	local total = 0
	for _, id in s.skills and s.skills.eq or {} do
		local sk = Data.SKILL_BY_ID[id]
		local o = s.skills.owned[id]
		if sk and o and sk.kind == "dmg" then
			total += sk.value * G.skillMult(o.lvl) * st.atk / sk.cd
		end
	end
	return total
end
function G.totalDps(s, st): number
	return G.heroDps(st) + G.petDps(s, st) + G.skillDps(s, st)
end
function G.enemyDps(st, stage: number, boss: boolean): number
	local a = Data.enemyAtk(stage) * (boss and Data.BOSS_ATK or 1)
	return a * 100 / (100 + st.def) * (1 - st.dodge) * (1 - st.block * 0.5)
end
function G.power(s): number
	local st = G.stats(s)
	return math.floor(G.totalDps(s, st) * 4 + st.hp * 0.4 + st.def * 3 + 0.5)
end

-- ---------- batalha ----------
local function enemyMax(stage: number): number
	return Data.enemyHp(stage) * (G.isBoss(stage) and Data.BOSS_HP or 1)
end
function G.startStage(s)
	local st = G.stats(s)
	s.wave = 1
	s.fight = { hp = enemyMax(s.stage), max = enemyMax(s.stage), heroHp = st.hp, t = 0, walk = Data.WALK }
end
local function addXp(s, xp: number)
	s.xp += xp
	while s.xp >= Data.xpNeed(s.lvl) do
		s.xp -= Data.xpNeed(s.lvl)
		s.lvl += 1
		emit(s, "Nível " .. s.lvl .. "!", "good")
		if s.lvl == Data.CLASS_LVL then
			emit(s, "Escolha a especialidade do seu comandante!", "good")
		end
	end
end
local function reward(s, stage: number, mult: number)
	s.gold += Data.killGold(stage) * mult
	addXp(s, Data.killXp(stage) * mult)
	s.seedFrac += Data.KILL_SEEDS * mult
	local whole = math.floor(s.seedFrac)
	if whole > 0 then
		s.seeds += whole
		s.seedFrac -= whole
	end
end
local function kill(s)
	local boss = G.isBoss(s.stage)
	s.stats.kills += 1
	reward(s, s.stage, boss and 10 or 1)
	if boss or s.wave >= Data.WAVES then
		if s.stage > s.best then
			s.best = s.stage
			s.gems += boss and Data.GEMS_BOSS or Data.GEMS_RECORD
			if boss then
				s.stats.bosses += 1
				emit(s, "Chefe derrotado: " .. G.region(s.stage).boss .. "!", "good")
			end
		end
		if not s.blocked then
			s.stage += 1
		end
		G.startStage(s)
		return
	end
	s.wave += 1
	s.fight.hp = enemyMax(s.stage)
	s.fight.max = s.fight.hp
	s.fight.walk = Data.WALK
end
local function lose(s)
	local boss = G.isBoss(s.stage)
	emit(s, boss and "O Chefe venceu. Fique mais forte e desafie de novo!" or "Seu comandante recuou. Voltando para a fase anterior.", "bad")
	if s.stage > 1 then
		s.stage -= 1
	end
	s.blocked = true
	G.startStage(s)
end
-- um passo de luta (fase normal ou masmorra): habilidades, mascote, golpes, dano recebido e roubo de vida.
-- f: { hp, heroHp, clock, haste, hasteEnd, shieldEnd }; cds: recarga de cada espaço de habilidade.
local function fightStep(s, st, f, cds, h: number, enemyDps: number, onCast: (string, number) -> ())
	f.clock = (f.clock or 0) + h
	-- habilidades: cada uma dispara quando a recarga acaba
	for i, id in s.skills.eq do
		local sk = Data.SKILL_BY_ID[id]
		local o = s.skills.owned[id]
		if sk and o then
			cds[i] = (cds[i] or sk.cd * 0.5) - h
			if cds[i] <= 0 then
				cds[i] = sk.cd
				local m = G.skillMult(o.lvl)
				if sk.kind == "dmg" then
					f.hp -= sk.value * m * st.atk
				elseif sk.kind == "heal" then
					f.heroHp = math.min(st.hp, f.heroHp + sk.value * m * st.hp)
				elseif sk.kind == "haste" then
					f.haste, f.hasteEnd = sk.value * m, f.clock + sk.dur
				elseif sk.kind == "shield" then
					f.shieldEnd = f.clock + sk.dur * (1 + 0.05 * (o.lvl - 1))
				end
				onCast(id, sk.kind == "dmg" and sk.value * m * st.atk or 0)
			end
		end
	end
	local haste = (f.hasteEnd or 0) > f.clock and (f.haste or 0) or 0
	local shielded = (f.shieldEnd or 0) > f.clock
	local dps = G.heroDps(st, haste) + G.petDps(s, st)
	f.hp -= dps * h
	local taken = shielded and 0 or enemyDps * h
	f.heroHp = math.min(st.hp, f.heroHp - taken + dps * st.steal * h)
end
local function step(s, st, h: number)
	local f = s.fight
	if f.walk > 0 then
		f.walk -= h
		return
	end
	local boss = G.isBoss(s.stage)
	fightStep(s, st, f, s.skills.cd, h, G.enemyDps(st, s.stage, boss), function(id, v)
		s.castN += 1
		table.insert(s.casts, { id = id, n = s.castN, v = v })
		while #s.casts > 6 do
			table.remove(s.casts, 1)
		end
	end)
	if boss then
		f.t += h
	end
	if f.hp <= 0 then
		kill(s)
	elseif f.heroHp <= 0 or (boss and f.t > Data.BOSS_TIME) then
		lose(s)
	end
end

-- ---------- relógio ----------
function G.tick(s)
	G.ensure(s)
	local t = G.now()
	local dt = math.clamp(t - (s.lastTick or t), 0, G.MAX_DT)
	s.lastTick = t
	s.lastSeen = t
	if s.chest.upEnd and t >= s.chest.upEnd then
		s.chest.lvl += 1
		s.chest.upEnd = nil
		emit(s, "Caixa de Suprimentos subiu para o nível " .. s.chest.lvl .. "!", "good")
	end
	local st = G.stats(s)
	local n = math.floor(dt / G.STEP + 0.5)
	for _ = 1, n do
		step(s, st, G.STEP)
	end
end

-- ganhos offline: o herói segue derrotando monstros na fase em que estava (até 8 h)
function G.offlineCalc(s, secs: number)
	local away = math.clamp(secs, 0, Data.OFFLINE_MAX)
	local st = G.stats(s)
	local stage = s.stage
	if G.isBoss(stage) and stage > 1 then
		stage -= 1 -- o Chefe não é enfrentado longe da tela: a fase de antes rende
	end
	local tpk = Data.enemyHp(stage) / math.max(0.01, G.totalDps(s, st)) + Data.WALK
	local kills = math.floor(away / tpk * Data.OFFLINE_RATE)
	return { secs = away, kills = kills, gold = math.floor(kills * Data.killGold(stage)), xp = math.floor(kills * Data.killXp(stage)), seeds = math.floor(kills * Data.KILL_SEEDS) }
end
-- chamado quando o jogador entra: guarda o que ele ganhou enquanto esteve fora (para coletar)
function G.login(s)
	local t = G.now()
	local away = t - (s.lastSeen or t)
	s.lastTick, s.lastSeen = t, t
	if away >= 60 then
		local o = G.offlineCalc(s, away)
		if o.kills > 0 then
			s.offline = o
		end
	end
	return s.offline
end

-- ---------- Baú e equipamento ----------
function G.chestOdds(lvl: number): { number }
	return Data.CHEST[math.clamp(lvl, 1, #Data.CHEST)]
end
local function rollRarity(s): number
	local odds = G.chestOdds(s.chest.lvl)
	local x = rnd(s) * 100
	local acc = 0
	for r, p in odds do
		acc += p
		if x < acc then
			return r
		end
	end
	return 1
end
function G.makeItem(s, slotId: string, r: number, ilvl: number)
	local slot = Data.SLOT_BY_ID[slotId]
	local rar = Data.RARITY[r]
	local k = slot.main
	local item = {
		id = s.seq, slot = slotId, r = r, ilvl = ilvl,
		main = { k = k, v = round(Data.MAIN_BASE[k] * Data.ILVL_GROWTH ^ (ilvl - 1) * rar.mult) },
		subs = {} :: { any },
	}
	s.seq += 1
	local pool = table.clone(Data.SUBS)
	for _ = 1, rar.subs do
		local i = math.floor(rnd(s) * #pool) + 1
		local sb = table.remove(pool, i)
		local v = (sb.min + (sb.max - sb.min) * rnd(s)) * (1 + 0.15 * (r - 1))
		table.insert(item.subs, { k = sb.id, v = round(v, 3) })
	end
	return item
end
function G.sellValue(it): number
	return math.floor(10 * Data.RARITY[it.r].sell * (1 + 0.1 * (it.ilvl - 1)))
end
-- quanto o Poder muda se a peça pendente for equipada (positivo = melhor)
function G.compare(s): number
	local it = s.pending
	if not it then
		return 0
	end
	local before = G.power(s)
	local old = s.eq[it.slot]
	s.eq[it.slot] = it
	local after = G.power(s)
	s.eq[it.slot] = old
	return after - before
end

-- ---------- ações (tudo validado aqui) ----------
local A = {}
G.actions = A
A.open = function(s, _a)
	if s.pending then
		return "Equipe ou venda a peça anterior primeiro"
	end
	if s.seeds < 1 then
		return "Requisições insuficientes"
	end
	s.seeds -= 1
	local slot = Data.SLOTS[math.floor(rnd(s) * #Data.SLOTS) + 1]
	s.pending = G.makeItem(s, slot.id, rollRarity(s), math.max(1, s.best))
	s.stats.opened += 1
	return nil
end
A.equip = function(s, _a)
	local it = s.pending
	if not it then
		return "Nenhuma peça para equipar"
	end
	local old = s.eq[it.slot]
	s.eq[it.slot] = it
	s.pending = nil
	if old then
		s.gold += G.sellValue(old)
	end
	return nil
end
A.sell = function(s, _a)
	local it = s.pending
	if not it then
		return "Nenhuma peça para vender"
	end
	s.gold += G.sellValue(it)
	s.pending = nil
	return nil
end
A.chestUp = function(s, _a)
	if s.chest.upEnd then
		return "A Caixa já está sendo melhorada"
	end
	if s.chest.lvl >= #Data.CHEST then
		return "A Caixa já está no nível máximo"
	end
	local cost = Data.chestUpCost(s.chest.lvl)
	if s.gold < cost then
		return "Ouro insuficiente"
	end
	s.gold -= cost
	s.chest.upEnd = G.now() + Data.chestUpTime(s.chest.lvl)
	return nil
end
A.class = function(s, a)
	if s.lvl < Data.CLASS_LVL then
		return "Classes liberam no nível " .. Data.CLASS_LVL
	end
	if s.class then
		return "Você já escolheu uma classe"
	end
	if type(a.id) ~= "string" or not Data.CLASS_BY_ID[a.id] then
		return "Inválido"
	end
	s.class = a.id
	emit(s, "Agora você é " .. Data.CLASS_BY_ID[a.id].name .. "!", "good")
	return nil
end
A.train = function(s, a)
	local t = type(a.id) == "string" and Data.TRAIN_BY_ID[a.id]
	if not t then
		return "Inválido"
	end
	s.train = s.train or { atk = 0, hp = 0, def = 0 }
	local lvl = s.train[t.id] or 0
	local cost = Data.trainCost(t, lvl)
	if s.gold < cost then
		return "Ouro insuficiente"
	end
	s.gold -= cost
	s.train[t.id] = lvl + 1
	s.stats.trains = (s.stats.trains or 0) + 1
	return nil
end
-- ---------- Habilidades e Mascotes ----------
local function rollSummon(s, odds): number
	local x = rnd(s) * 100
	local acc = 0
	for r, p in odds do
		acc += p
		if x < acc then
			return r
		end
	end
	return 1
end
local function listFor(kind: string): { any }
	if kind == "cmdr" then
		return Data.COMMANDERS
	end
	return kind == "skill" and Data.SKILLS or Data.PETS
end
A.summon = function(s, a)
	G.ensure(s)
	local kind = a.kind
	if kind ~= "skill" and kind ~= "pet" and kind ~= "cmdr" then
		return "Inválido"
	end
	if kind == "cmdr" and next(s.cmdrs.owned) == nil then
		return "Escolha seu primeiro comandante"
	end
	local n = a.n == 10 and 10 or 1
	local cost = Data.SUMMON_COST[kind] * n
	if s.gems < cost then
		return "Diamantes insuficientes"
	end
	s.gems -= cost
	local box = (kind == "skill" and s.skills) or (kind == "cmdr" and s.cmdrs) or s.pets
	local odds = kind == "cmdr" and Data.CMDR_ODDS or Data.SUMMON_ODDS
	local got = {}
	for _ = 1, n do
		local r = rollSummon(s, odds)
		local pool = {}
		for _, x in listFor(kind) do
			if x.r == r then
				table.insert(pool, x)
			end
		end
		local def = pool[math.floor(rnd(s) * #pool) + 1] or listFor(kind)[1]
		local o = box.owned[def.id]
		local new = o == nil
		if new then
			box.owned[def.id] = { lvl = 1, copies = 0 }
		else
			o.copies += 1
		end
		table.insert(got, { id = def.id, new = new })
	end
	s.lastSummon = { kind = kind, got = got }
	s.stats.summons = (s.stats.summons or 0) + 1
	-- primeira habilidade / mascote: já equipa
	if kind == "skill" and #s.skills.eq == 0 then
		table.insert(s.skills.eq, got[1].id)
	elseif kind == "pet" and not s.pets.eq then
		s.pets.eq = got[1].id
	end
	return nil
end
A.equipSkill = function(s, a)
	G.ensure(s)
	local id, slot = a.id, a.slot
	if type(id) ~= "string" or not s.skills.owned[id] then
		return "Você não tem essa Ordem"
	end
	if type(slot) ~= "number" or slot ~= math.floor(slot) or slot < 1 or slot > Data.SKILL_SLOTS then
		return "Inválido"
	end
	local eq = s.skills.eq
	slot = math.min(slot, #eq + 1)
	local cur = table.find(eq, id)
	if cur then
		eq[cur], eq[slot] = eq[slot], eq[cur]
	else
		eq[slot] = id
	end
	s.skills.cd = {}
	return nil
end
A.unequipSkill = function(s, a)
	G.ensure(s)
	local i = type(a.id) == "string" and table.find(s.skills.eq, a.id)
	if not i then
		return "Essa Ordem não está equipada"
	end
	table.remove(s.skills.eq, i)
	s.skills.cd = {}
	return nil
end
A.equipPet = function(s, a)
	G.ensure(s)
	if type(a.id) ~= "string" or not s.pets.owned[a.id] then
		return "Você não tem esse veículo"
	end
	s.pets.eq = a.id
	return nil
end
local function levelUp(box, id: any): string?
	local o = type(id) == "string" and box.owned[id]
	if not o then
		return "Inválido"
	end
	local need = Data.copiesFor(o.lvl)
	if o.copies < need then
		return "Cópias insuficientes"
	end
	o.copies -= need
	o.lvl += 1
	return nil
end
A.upSkill = function(s, a)
	G.ensure(s)
	return levelUp(s.skills, a.id)
end
A.upPet = function(s, a)
	G.ensure(s)
	return levelUp(s.pets, a.id)
end
-- ---------- Comandantes ----------
A.starter = function(s, a)
	G.ensure(s)
	if next(s.cmdrs.owned) ~= nil then
		return "Você já tem um comandante"
	end
	if type(a.id) ~= "string" or not table.find(Data.STARTERS, a.id) then
		return "Inválido"
	end
	s.cmdrs.owned[a.id] = { lvl = 1, copies = 0 }
	s.cmdrs.eq = a.id
	return nil
end
A.equipCmdr = function(s, a)
	G.ensure(s)
	if type(a.id) ~= "string" or not s.cmdrs.owned[a.id] then
		return "Você não tem esse comandante"
	end
	s.cmdrs.eq = a.id
	return nil
end
A.upCmdr = function(s, a)
	G.ensure(s)
	return levelUp(s.cmdrs, a.id)
end

-- ---------- Masmorras ----------
local function today(): number
	return math.floor(G.now() / 86400)
end
-- chaves que sobram hoje (renovam à meia-noite UTC)
function G.dungeonKeys(s, id: string): number
	local d = Data.DUNGEON_BY_ID[id]
	local box = s.dungeons[id]
	if not d or not box then
		return 0
	end
	if box.day ~= today() then
		return d.keys
	end
	return math.max(0, d.keys - box.used)
end
-- luta completa contra o Chefe da masmorra de nível L, passo a passo (mesmas regras da batalha normal)
function G.dungeonFight(s, L: number)
	local st = G.stats(s)
	local stage = 5 * L
	local max = Data.enemyHp(stage) * Data.BOSS_HP * Data.DUNGEON_HP
	local f = { hp = max, heroHp = st.hp, clock = 0 }
	local edps = G.enemyDps(st, stage, true)
	local cds = {}
	local mob, hero, casts = { 1 }, { 1 }, {}
	local n = 0
	while f.clock < Data.DUNGEON_TIME - 1e-6 and f.hp > 0 and f.heroHp > 0 do
		fightStep(s, st, f, cds, G.STEP, edps, function(id, v)
			table.insert(casts, { t = f.clock, id = id, v = math.floor(v) })
		end)
		n += 1
		if n % 2 == 0 or f.hp <= 0 or f.heroHp <= 0 then
			table.insert(mob, math.max(0, f.hp / max))
			table.insert(hero, math.max(0, f.heroHp / st.hp))
		end
	end
	return { win = f.hp <= 0 and f.heroHp > 0, t = f.clock, mob = mob, hero = hero, casts = casts, max = math.floor(max) }
end
local function useKey(s, id: string)
	local box = s.dungeons[id]
	if box.day ~= today() then
		box.day, box.used = today(), 0
	end
	box.used += 1
end
local function giveDungeon(s, id: string, L: number)
	local r = Data.dungeonReward(id, L)
	s.gold += r.gold
	s.seeds += r.seeds
	s.gems += r.gems
	return r
end
local function dungeonCheck(s, a): (any, string?)
	G.ensure(s)
	local d = type(a.id) == "string" and Data.DUNGEON_BY_ID[a.id]
	if not d then
		return nil, "Inválido"
	end
	if s.best < d.unlock then
		return nil, "Libera ao chegar na fase " .. d.unlock
	end
	if G.dungeonKeys(s, d.id) < 1 then
		return nil, "Sem chaves hoje: volte amanhã"
	end
	return d, nil
end
-- desafia o próximo nível: vencer gasta 1 chave, dá o prêmio e sobe o nível; perder não gasta chave
A.dungeon = function(s, a)
	local d, err = dungeonCheck(s, a)
	if not d then
		return err
	end
	local box = s.dungeons[d.id]
	local L = box.best + 1
	local res = G.dungeonFight(s, L)
	res.id, res.lvl, res.sweep = d.id, L, false
	if res.win then
		useKey(s, d.id)
		box.best = L
		res.reward = giveDungeon(s, d.id, L)
		s.stats.dungeons += 1
	end
	s.lastDungeon = res
	return nil
end
-- varrer: repete na hora o melhor nível já vencido (gasta 1 chave, prêmio garantido)
A.sweep = function(s, a)
	local d, err = dungeonCheck(s, a)
	if not d then
		return err
	end
	local box = s.dungeons[d.id]
	if box.best < 1 then
		return "Vença o nível 1 primeiro"
	end
	useKey(s, d.id)
	s.stats.dungeons += 1
	s.lastDungeon = { id = d.id, lvl = box.best, win = true, sweep = true, reward = giveDungeon(s, d.id, box.best) }
	return nil
end
-- ---------- Missões diárias e conquistas ----------
-- vira o dia: a contagem de cada missão recomeça do valor atual do contador
local function dailyRoll(s)
	G.ensure(s)
	local dd = s.daily
	if dd.day ~= today() then
		dd.day, dd.got, dd.bonus = today(), {}, false
		dd.base = {}
		for _, m in Data.DAILY do
			dd.base[m.stat] = s.stats[m.stat] or 0
		end
	end
	return dd
end
local function dailyProg(s, m): number
	local dd = s.daily
	return math.clamp((s.stats[m.stat] or 0) - (dd.base[m.stat] or 0), 0, m.goal)
end
local function achValue(s, stat: string): number
	if stat == "best" then
		return s.best
	elseif stat == "lvl" then
		return s.lvl
	elseif stat == "cmdrs" then
		local n = 0
		for _ in s.cmdrs.owned do
			n += 1
		end
		return n
	end
	return s.stats[stat] or 0
end
A.claimDaily = function(s, a)
	local dd = dailyRoll(s)
	local m = nil
	for _, x in Data.DAILY do
		if x.id == a.id then
			m = x
		end
	end
	if not m then
		return "Inválido"
	end
	if dd.got[m.id] then
		return "Já coletado hoje"
	end
	if dailyProg(s, m) < m.goal then
		return "Missão ainda não completa"
	end
	dd.got[m.id] = true
	s.gems += m.gems
	emit(s, "+" .. m.gems .. " Diamantes", "good")
	return nil
end
A.claimDailyBonus = function(s, _a)
	local dd = dailyRoll(s)
	if dd.bonus then
		return "Já coletado hoje"
	end
	for _, m in Data.DAILY do
		if not dd.got[m.id] then
			return "Complete e colete todas as missões do dia"
		end
	end
	dd.bonus = true
	s.gems += Data.DAILY_BONUS
	emit(s, "Missões do dia completas! +" .. Data.DAILY_BONUS .. " Diamantes", "good")
	return nil
end
A.claimAch = function(s, a)
	G.ensure(s)
	local c = nil
	for _, x in Data.ACHIEVEMENTS do
		if x.id == a.id then
			c = x
		end
	end
	if not c then
		return "Inválido"
	end
	local tier = (s.ach[c.id] or 0) + 1
	local goal = c.goals[tier]
	if not goal then
		return "Conquista já completa"
	end
	if achValue(s, c.stat) < goal then
		return "Conquista ainda não alcançada"
	end
	s.ach[c.id] = tier
	s.gems += c.gems[tier]
	emit(s, "Conquista: " .. c.name .. " " .. goal .. "! +" .. c.gems[tier] .. " Diamantes", "good")
	return nil
end
function G.missionsView(s)
	local dd = dailyRoll(s)
	local daily, ready, all = {}, false, true
	for _, m in Data.DAILY do
		local p = dailyProg(s, m)
		local got = dd.got[m.id] == true
		table.insert(daily, { id = m.id, name = m.name, prog = p, goal = m.goal, gems = m.gems, got = got })
		if p >= m.goal and not got then
			ready = true
		end
		if not got then
			all = false
		end
	end
	local ach = {}
	for _, c in Data.ACHIEVEMENTS do
		local done = s.ach[c.id] or 0
		local goal = c.goals[done + 1]
		local val = achValue(s, c.stat)
		table.insert(ach, {
			id = c.id, name = c.name, tier = done, tiers = #c.goals, prog = math.min(val, goal or val),
			goal = goal or c.goals[#c.goals], gems = goal and c.gems[done + 1] or 0, done = goal == nil,
		})
		if goal and val >= goal then
			ready = true
		end
	end
	if all and not dd.bonus then
		ready = true
	end
	return {
		daily = daily, ach = ach, bonus = Data.DAILY_BONUS, bonusReady = all and not dd.bonus, bonusGot = dd.bonus,
		ready = ready, reset = (today() + 1) * 86400 - G.now(),
	}
end

A.challenge = function(s, _a)
	if not s.blocked then
		return "Você já está avançando"
	end
	s.blocked = false
	s.stage = s.best + 1
	G.startStage(s)
	return nil
end
A.claimOffline = function(s, _a)
	local o = s.offline
	if not o then
		return "Nada para coletar"
	end
	s.gold += o.gold
	s.seeds += o.seeds
	addXp(s, o.xp)
	s.offline = nil
	return nil
end

-- o que o cliente precisa para desenhar a tela (o servidor manda isto; nada aqui muda o jogo, só limpa os avisos)
function G.view(s)
	local D = Data
	local NOW = G.now()
	G.ensure(s)
	local st = G.stats(s)
	local function entries(defs, box, eqOf)
		local out = {}
		for _, d in defs do
			local o = box.owned[d.id]
			table.insert(out, {
				id = d.id, name = d.name, r = d.r, text = d.text, kind = d.kind or "", cd = d.cd or 0, dps = d.dps or 0,
				owned = o ~= nil, lvl = o and o.lvl or 0, copies = o and o.copies or 0, need = o and D.copiesFor(o.lvl) or 1, eq = eqOf(d.id),
			})
		end
		return out
	end
	local skills = entries(D.SKILLS, s.skills, function(id)
		return table.find(s.skills.eq, id) or 0
	end)
	local pets = entries(D.PETS, s.pets, function(id)
		return s.pets.eq == id and 1 or 0
	end)
	local cmdrs = {}
	for _, d in D.COMMANDERS do
		local o = s.cmdrs.owned[d.id]
		table.insert(cmdrs, {
			id = d.id, name = d.name, r = d.r, era = d.era, spec = d.spec,
			owned = o ~= nil, lvl = o and o.lvl or 0, copies = o and o.copies or 0, need = o and D.copiesFor(o.lvl) or 1,
			eq = s.cmdrs.eq == d.id and 1 or 0,
			bonus = D.CMDR_BONUS[d.r] * (1 + D.CMDR_LVL * ((o and o.lvl or 1) - 1)),
		})
	end
	local skillCd = {}
	for i, id in s.skills.eq do
		local sk = D.SKILL_BY_ID[id]
		table.insert(skillCd, { id = id, left = math.max(0, s.skills.cd[i] or (sk and sk.cd * 0.5) or 0), max = sk and sk.cd or 1 })
	end
	local dungeons = {}
	for _, d in D.DUNGEONS do
		local box = s.dungeons[d.id]
		table.insert(dungeons, {
			id = d.id, name = d.name, text = d.text, mob = d.mob, unlock = d.unlock, open = s.best >= d.unlock,
			best = box.best, keys = G.dungeonKeys(s, d.id), maxKeys = d.keys,
			reward = D.dungeonReward(d.id, box.best + 1), sweepReward = D.dungeonReward(d.id, math.max(1, box.best)),
		})
	end
	local boss = G.isBoss(s.stage)
	local reg = G.region(s.stage)
	local ri = math.floor((s.stage - 1) / D.BOSS_EVERY) % #D.REGIONS + 1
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
		skills = skills, skillEq = s.skills.eq, skillCd = skillCd, pets = pets, petEq = s.pets.eq or "",
		summonOdds = D.SUMMON_ODDS, summonCost = D.SUMMON_COST, lastSummon = s.lastSummon, casts = s.casts,
		haste = (s.fight.hasteEnd or 0) > (s.fight.clock or 0), shield = (s.fight.shieldEnd or 0) > (s.fight.clock or 0),
		petDps = G.petDps(s, st), skillDps = G.skillDps(s, st),
		dungeons = dungeons, lastDungeon = s.lastDungeon,
		cmdrs = cmdrs, cmdrEq = s.cmdrs.eq or "", cmdrOdds = D.CMDR_ODDS, cmdrBonus = G.cmdrBonus(s),
		starters = D.STARTERS, needStarter = next(s.cmdrs.owned) == nil,
		offline = s.offline, ev = s.ev, now = NOW,
		classLvl = D.CLASS_LVL, missions = G.missionsView(s),
	}
	s.ev = {}
	s.lastSummon = nil
	s.lastDungeon = nil
	return v
end

function G.act(s, name: string, args: any): string?
	local f = type(name) == "string" and A[name]
	if not f then
		return "Ação desconhecida"
	end
	return f(s, type(args) == "table" and args or {})
end

return G
