-- 7x Kingdom — combate no estilo dos jogos de estratégia de mapa aberto (lógica pura, roda no servidor):
--   • Fúria: cada lado ganha fúria por rodada (e mais quando perde tropas); em 1000 o comandante principal
--     solta a habilidade (dano extra na rodada). O vice tem uma barra própria, mais lenta.
--   • Nível da habilidade (1 a 5) e Despertar (Premium.luau) aumentam a força da habilidade.
--   • Cerco: 2+ marchas suas no mesmo alvo em pouco tempo (ou um ataque em grupo) ganham ataque extra.
--   • Campo aberto: contra inimigos do mapa, quem cai vai ferido para o Hospital; só morre se não couber.
--   • Consultas para a interface: vantagem de tropa (G.counterInfo) e barras da marcha (G.marchStatus).
-- O relatório da batalha leva r.ev (eventos por rodada) e r.tl[i] = { vivos A, vivos D, habilidade, fúria A, fúria D }.
local Data = if script then require(script.Parent.Data) else require("./Data")

local C = {}
C.RAGE_MAX = 1000
C.RAGE_ROUND = 340 -- fúria por rodada (com comandante): sem apanhar, a habilidade sai a cada 3 rodadas
C.RAGE_HIT = 2000 -- fúria extra × fração do exército perdida na rodada
C.RAGE_HIT_CAP = 200 -- teto da fúria extra por rodada
C.VICE_RAGE = 0.75 -- a barra do vice enche a 75% da velocidade
C.SKILL_MAX = 5
C.SKILL_POW = { 1, 1.1, 1.2, 1.3, 1.4 } -- força da habilidade por nível (o nível 1 é a força de sempre)
C.AWAKE_POW = 0.25 -- comandante desperto: +25% na força da habilidade
C.EV_MAX = 16 -- eventos guardados por batalha (o relatório fica pequeno)
C.SIEGE_WINDOW = 90 -- segundos: marchas suas no mesmo alvo dentro desta janela contam como cerco
C.SIEGE_PER = 0.05 -- +5% de ataque por marcha extra
C.SIEGE_MAX = 0.15
C.FIELD_DEAD = 0 -- campo aberto: parte que morre na hora (o resto vai ferido, se couber no Hospital)
C.COUNTER_UP = 1.3 -- dano de quem tem a vantagem (mesmo valor da batalha)
C.COUNTER_DOWN = 0.8
C.STATE = { out = "Marchando", attack = "Atacando", gather = "Coletando", camp = "Acampado", back = "Voltando" }

-- nomes com artigo para o texto da vantagem
local MINE = { inf = "Sua Infantaria", art = "Sua Artilharia", tnk = "Seus Blindados" }
local MINE_L = { inf = "a sua Infantaria", art = "a sua Artilharia", tnk = "os seus Blindados" }
local THEIRS = { inf = "a Infantaria deles", art = "a Artilharia deles", tnk = "os Blindados deles" }
local THEIRS_C = { inf = "A Infantaria deles", art = "A Artilharia deles", tnk = "Os Blindados deles" }
local PLURAL = { inf = false, art = false, tnk = true }

return function(G: any)
	G.Combat = C

	local function sum(t): number
		local n = 0
		for _, v in t or {} do
			if type(v) == "number" then
				n += v
			end
		end
		return n
	end

	-- ---------- força da habilidade ----------
	function G.skillLevel(hd): number
		if type(hd) ~= "table" then
			return 1
		end
		local lv = tonumber(hd.skLv) or 1
		return math.clamp(math.floor(lv), 1, C.SKILL_MAX)
	end
	-- multiplicador de dano da habilidade (1 + excesso × força do nível, +25% desperto)
	function G.skillMult(hd): number
		local h = type(hd) == "table" and Data.heroById(hd.id)
		if not h then
			return 1
		end
		local pow = C.SKILL_POW[G.skillLevel(hd)] + ((hd.awake == true) and C.AWAKE_POW or 0)
		return 1 + (h.skill.mult - 1) * pow
	end

	-- ---------- batalha com fúria ----------
	local heroB = G.heroB
	local curMarch: any = nil -- marcha que vai lutar agora (G.marchMods marca; a fúria final volta para ela)
	function G.battle(Aside, Dside)
		local sides = {}
		for si, sd in { Aside, Dside } do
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
			local heroDef = sd.hero and Data.heroById(sd.hero.id) or nil
			local viceDef = sd.hero2 and Data.heroById(sd.hero2.id) or nil
			sides[si] = {
				sd = sd, stacks = stacks, total0 = tot, heroDef = heroDef, viceDef = viceDef,
				mult = heroDef and G.skillMult(sd.hero) or 1, vmult = viceDef and G.skillMult(sd.hero2) or 1,
				rage = heroDef and math.clamp(tonumber(m.rage0) or 0, 0, C.RAGE_MAX - 1) or 0, vrage = 0,
			}
		end
		local function alive(side): number
			local n = 0
			for _, x in side.stacks do
				n += x.n
			end
			return n
		end
		local round, log, ev = 0, {}, {}
		local K = 0.11
		local function addEv(e)
			if #ev < C.EV_MAX then
				table.insert(ev, e)
			end
		end
		local siege = tonumber((Aside.mods or {}).siege) or 0
		if siege > 0 then
			local pct = math.floor(siege * 100 + 0.5)
			table.insert(log, "Cerco: +" .. pct .. "% de ataque (" .. (tonumber(Aside.mods.siegeN) or 2) .. " marchas no mesmo alvo)")
			addEv({ round = 0, side = 1, kind = "siege", pct = pct })
		end
		local function rageOf(side): number
			return math.floor(side.rage + 0.5)
		end
		-- linha do tempo para o replay: { vivos A, vivos D, habilidade (1 você, 2 inimigo, 3 ambos), fúria A, fúria D }
		local tl = { { math.floor(alive(sides[1]) + 0.5), math.floor(alive(sides[2]) + 0.5), 0, rageOf(sides[1]), rageOf(sides[2]) } }
		while round < (Aside.maxRounds or 40) do
			round += 1
			local kills = { {}, {} }
			local dealt = { 0, 0 }
			local skillFlag = 0
			local casts = { {}, {} }
			for si = 1, 2 do
				local me, foe = sides[si], sides[3 - si]
				local foeN = alive(foe)
				if foeN > 0 then
					local mult = 1
					if me.heroDef then
						me.rage += C.RAGE_ROUND
						if me.rage >= C.RAGE_MAX then
							me.rage = 0
							mult *= me.mult
							skillFlag += si
							table.insert(casts[si], { def = me.heroDef, mult = me.mult, vice = false })
							if round <= 9 then
								table.insert(log, (si == 1 and "Você" or "Inimigo") .. ": " .. me.heroDef.skill.name .. " (rodada " .. round .. ")")
							end
						end
					end
					-- vice-comandante: a própria habilidade, numa barra mais lenta
					if me.viceDef then
						me.vrage += C.RAGE_ROUND * C.VICE_RAGE
						if me.vrage >= C.RAGE_MAX then
							me.vrage = 0
							mult *= me.vmult
							if skillFlag < si then
								skillFlag += si
							end
							table.insert(casts[si], { def = me.viceDef, mult = me.vmult, vice = true })
							if round <= 12 then
								table.insert(log, (si == 1 and "Você" or "Inimigo") .. " (vice): " .. me.viceDef.skill.name .. " (rodada " .. round .. ")")
							end
						end
					end
					for _, a in me.stacks do
						if a.n > 0 then
							for bi, b in foe.stacks do
								if b.n > 0 then
									local share = b.n / foeN
									local ctr = (Data.COUNTER[a.ty] == b.ty and C.COUNTER_UP) or (Data.COUNTER[b.ty] == a.ty and C.COUNTER_DOWN) or 1
									local dmg = a.n * a.atk * share * ctr * mult * (a.atk / (a.atk + b.def)) * K
									local k = dmg / b.hp
									kills[3 - si][bi] = (kills[3 - si][bi] or 0) + k
									dealt[si] += k
								end
							end
						end
					end
					-- dano extra da habilidade: a parte das baixas que veio do multiplicador
					if mult > 1 then
						local extra = dealt[si] * (1 - 1 / mult)
						local logSum = 0
						for _, c in casts[si] do
							logSum += math.log(c.mult)
						end
						for _, c in casts[si] do
							local part = logSum > 0 and math.log(c.mult) / logSum or 1
							addEv({ round = round, side = si, kind = "skill", hero = c.def.id, name = c.def.skill.name, dmg = math.floor(extra * part + 0.5), vice = c.vice or nil })
						end
					end
				end
			end
			for si = 1, 2 do
				local taken = 0
				for bi, k in kills[si] do
					local b = sides[si].stacks[bi]
					local before = b.n
					b.n = math.max(0, b.n - k)
					taken += before - b.n
				end
				-- fúria por apanhar: proporcional ao que perdeu nesta rodada
				local side = sides[si]
				if side.total0 > 0 and taken > 0 then
					local hit = math.min(C.RAGE_HIT_CAP, C.RAGE_HIT * taken / side.total0)
					if side.heroDef then
						side.rage = math.min(C.RAGE_MAX, side.rage + hit)
					end
					if side.viceDef then
						side.vrage = math.min(C.RAGE_MAX, side.vrage + hit * C.VICE_RAGE)
					end
				end
			end
			table.insert(tl, { math.floor(alive(sides[1]) + 0.5), math.floor(alive(sides[2]) + 0.5), skillFlag, rageOf(sides[1]), rageOf(sides[2]) })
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
		local rage = { rageOf(sides[1]), rageOf(sides[2]) }
		if curMarch then
			curMarch.rage = rage[1] / C.RAGE_MAX
			curMarch = nil
		end
		return { win = win, rounds = round, att = res[1], def = res[2], log = log, tl = tl, ev = ev, rage = rage, mix = { G.armyMix(Aside.troops), G.armyMix(Dside.troops) } }
	end

	-- ---------- cerco: várias marchas suas no mesmo alvo ----------
	local function siegeState(s)
		if type(s.siege) ~= "table" then
			s.siege = {}
		end
		return s.siege
	end
	-- quantas OUTRAS marchas suas atingiram este alvo dentro da janela (e anota esta)
	function G.siegeHit(s, target: number, mid: number, t: number): number
		local sg = siegeState(s)
		local key = tostring(target)
		local list = type(sg[key]) == "table" and sg[key] or {}
		local keep, n, seen = {}, 0, false
		for _, h in list do
			if type(h) == "table" and type(h.t) == "number" and math.abs(t - h.t) <= C.SIEGE_WINDOW then
				table.insert(keep, h)
				if h.id == mid then
					seen = true
				else
					n += 1
				end
			end
		end
		if not seen then
			table.insert(keep, { t = t, id = mid })
		end
		sg[key] = keep
		-- limpeza: alvos sem golpe recente saem
		for k, l in sg do
			local fresh = false
			for _, h in (type(l) == "table" and l or {}) do
				if type(h) == "table" and type(h.t) == "number" and t - h.t <= C.SIEGE_WINDOW * 2 then
					fresh = true
				end
			end
			if not fresh then
				sg[k] = nil
			end
		end
		return n
	end
	function G.siegeBonus(n: number): number
		return math.min(C.SIEGE_MAX, C.SIEGE_PER * math.max(0, n))
	end
	local function copy(t)
		local o = {}
		for k, v in t do
			o[k] = v
		end
		return o
	end
	local baseMods = G.marchMods
	G.marchMods = function(s, m)
		local mods = baseMods(s, m)
		-- só na chegada de uma marcha de ataque de verdade (as prévias da interface não contam)
		if type(m) == "table" and type(m.id) == "number" and m.type == "attack" and m.phase == "out" and type(m.target) == "number" and m.target ~= 0 then
			mods = copy(mods)
			local n = G.siegeHit(s, m.target, m.id, tonumber(m.arrive) or G.now())
			local b = G.siegeBonus(n)
			if b > 0 then
				mods.atk = (mods.atk or 0) + b
				mods.siege = b
				mods.siegeN = n + 1
			end
			mods.rage0 = math.clamp(tonumber(m.rage) or 0, 0, 1) * C.RAGE_MAX
			curMarch = m
		end
		return mods
	end
	-- ataque em grupo (rally): cada participante extra conta como uma marcha no cerco
	local baseRally = G.rallyResolve
	G.rallyResolve = function(parts, defTroops, defMods, leaderHero, attMods)
		local n = type(parts) == "table" and #parts or 0
		local b = G.siegeBonus(n - 1)
		if b > 0 then
			attMods = copy(attMods or {})
			attMods.atk = (attMods.atk or 0) + b
			attMods.siege = b
			attMods.siegeN = n
		end
		return baseRally(parts, defTroops, defMods, leaderHero, attMods)
	end

	-- ---------- campo aberto: feridos primeiro ----------
	-- vagas do Hospital contando quem já está ferido, em cura e voltando ferido nas marchas
	function G.hospitalRoom(s): number
		local used = sum(s.wounded) + (s.healQ and sum(s.healQ.troops) or 0)
		for _, m in s.marches or {} do
			used += sum(m.wounded)
		end
		return math.max(0, G.hospitalCapS(s) - used)
	end
	G.fieldLoss = function(s, lost)
		local room = G.hospitalRoom(s)
		local dead, wounded = {}, {}
		for _, k in Data.TROOP_KEYS do
			local n = lost[k]
			if type(n) == "number" and n > 0 then
				local d = math.floor(n * C.FIELD_DEAD + 0.5)
				local w = math.min(n - d, room)
				room -= w
				wounded[k] = w
				dead[k] = n - w
			end
		end
		return dead, wounded
	end

	-- ---------- vantagem de tropa (para a tela de marcha) ----------
	-- tipo principal de um exército (mais tropas; empate na ordem infantaria, artilharia, blindados)
	function G.mainType(troops): string?
		local by = { inf = 0, art = 0, tnk = 0 }
		for k, n in troops or {} do
			if type(k) == "string" and type(n) == "number" and n > 0 and Data.TROOP_BY_KEY[k] then
				local ty = Data.troopType(k)
				by[ty] += n
			end
		end
		local best, bn = nil, 0
		for _, ty in Data.TROOP_TYPES do
			if by[ty] > bn then
				best, bn = ty, by[ty]
			end
		end
		return best
	end
	-- tropas do alvo que você conhece (inimigos do mapa sempre; bases e Fortes só com espionagem recente)
	function G.foeTroops(s, o): (any, boolean)
		if type(o) ~= "table" then
			return nil, false
		end
		if o.k == "mon" then
			return G.monFoe(s, o, o.lvl), true
		elseif o.k == "boss" then
			return Data.BOSS_TROOPS, true
		elseif o.k == "pl" or o.k == "ai" or o.k == "fort" then
			if o.k == "fort" and (o.owner == "you" or (o.ally and o.ally == s.alliance)) then
				return nil, true
			end
			if G.intel(s, o.id) then
				return o.troops, true
			end
			return nil, false
		end
		return nil, true
	end
	function G.counterInfo(s, troops, o)
		local mine = G.mainType(troops)
		local foeT, known = G.foeTroops(s, o)
		if not known then
			return { adv = "unknown", text = "Espione o alvo para ver o tipo de tropa" }
		end
		local theirs = foeT and G.mainType(foeT)
		if not mine or not theirs then
			return { adv = "even", text = "Sem tropas inimigas para comparar" }
		end
		local up = math.floor((C.COUNTER_UP - 1) * 100 + 0.5)
		local down = math.floor((1 - C.COUNTER_DOWN) * 100 + 0.5)
		if Data.COUNTER[mine] == theirs then
			return { adv = "good", mine = mine, theirs = theirs, pct = up, text = MINE[mine] .. (PLURAL[mine] and " vencem " or " vence ") .. THEIRS[theirs] .. " (+" .. up .. "%)" }
		elseif Data.COUNTER[theirs] == mine then
			return { adv = "bad", mine = mine, theirs = theirs, pct = -down, text = THEIRS_C[theirs] .. (PLURAL[theirs] and " vencem " or " vence ") .. MINE_L[mine] .. " (−" .. down .. "%)" }
		end
		return { adv = "even", mine = mine, theirs = theirs, pct = 0, text = "Mesmo tipo de tropa: sem vantagem" }
	end

	-- ---------- barras da marcha no mapa ----------
	local function stamp(s)
		local m = s.marches[#s.marches]
		if m and m.n0 == nil then
			m.n0 = sum(m.troops)
		end
	end
	local baseSend = G.sendMarch
	G.sendMarch = function(s, ...)
		local before = #s.marches
		local err = baseSend(s, ...)
		if not err and #s.marches > before then
			stamp(s)
		end
		return err
	end
	local baseMove = G.sendMove
	if baseMove then
		G.sendMove = function(s, ...)
			local before = #s.marches
			local err = baseMove(s, ...)
			if not err and #s.marches > before then
				stamp(s)
			end
			return err
		end
	end
	function G.marchStatus(s, m)
		if type(m) ~= "table" then
			return nil
		end
		local t = G.now()
		local key
		if m.phase == "camp" then
			key = "camp"
		elseif m.phase == "gather" then
			key = "gather"
		elseif m.phase == "back" then
			key = "back"
		elseif m.type == "attack" and (tonumber(m.arrive) or t) - t <= 2 then
			key = "attack"
		else
			key = "out"
		end
		local alive = sum(m.troops)
		local n0 = tonumber(m.n0) or (alive + sum(m.wounded))
		return {
			key = key, state = C.STATE[key],
			hp = n0 > 0 and math.clamp(alive / n0, 0, 1) or 0,
			rage = math.clamp(tonumber(m.rage) or 0, 0, 1),
		}
	end

	-- a marcha marcada por G.marchMods só vale até o fim do tick (alvo com escudo não chega a lutar)
	local baseTick = G.tick
	G.tick = function(s, ...)
		local r = baseTick(s, ...)
		curMarch = nil
		return r
	end
end
