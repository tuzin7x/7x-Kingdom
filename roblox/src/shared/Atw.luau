-- 7x Kingdom — Muralha do Atlântico (lógica pura): torre de 40 casamatas, resolvida no servidor.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	local function today(s)
		local d = G.dayNum()
		if s.atw.day ~= d then
			s.atw.day = d
			s.atw.lost = 0
		end
	end
	function G.atwTries(s): number
		if s.atw.day ~= G.dayNum() then
			return Data.ATW_TRIES
		end
		return math.max(0, Data.ATW_TRIES - s.atw.lost)
	end
	-- comandante inimigo de cada casamata (sempre o mesmo, sem o exclusivo VIP)
	function G.atwFoe(f: number)
		local pool = {}
		for _, h in Data.HEROES do
			if not h.vipOnly then
				table.insert(pool, h)
			end
		end
		local h = pool[(f * 7) % #pool + 1]
		return { id = h.id, lvl = math.min(60, f * 2), stars = math.min(5, f // 8), talents = {}, gear = {} }
	end
	function G.atwSector(f: number): string
		return Data.ATW_SECTORS[(f - 1) % #Data.ATW_SECTORS + 1]
	end
	function G.atwReady(s): number
		if G.castle(s) < Data.ATW_HQ or s.atw.top >= Data.ATW_FLOORS then
			return 0
		end
		return G.atwTries(s) > 0 and 1 or 0
	end

	A.atwFight = function(s, a)
		if G.castle(s) < Data.ATW_HQ then
			return "A Muralha do Atlântico abre no QG nível " .. Data.ATW_HQ
		end
		today(s)
		local f = s.atw.top + 1
		if f > Data.ATW_FLOORS then
			return "Você já rompeu a muralha inteira!"
		end
		if G.atwTries(s) <= 0 then
			return "Sem tentativas hoje: as tropas voltam a atacar amanhã"
		end
		local hero = a and a.hero
		local hd = type(hero) == "string" and G.heroData(s, hero)
		if not hd then
			return "Escolha um comandante"
		end
		local foe = G.atwFoe(f)
		local r = G.battle({ troops = G.campArmy(s, hd), hero = hd, mods = G.battleMods(s) }, { troops = Data.atwEnemy(f), hero = foe, mods = { def = f * 0.012 } })
		local out = { win = r.win, rounds = r.rounds, tl = r.tl, ev = r.ev, mix = r.mix, foeHero = foe.id, floor = f, rewards = {} }
		if r.win then
			s.atw.top = f
			s.stats.atwTop = math.max(s.stats.atwTop or 0, f)
			local rew = Data.atwRew(f)
			G.give(s, rew)
			out.rewards = rew
			G.addXp(s, hd, 60 * f)
			emit(s, "🏰 Casamata " .. f .. " (" .. G.atwSector(f) .. ") tomada!", "good")
			if f == Data.ATW_FLOORS and G.announce then
				G.announce(s, "🏖️ " .. s.name .. " rompeu as " .. Data.ATW_FLOORS .. " casamatas da Muralha do Atlântico!")
			end
		else
			s.atw.lost += 1
			G.addXp(s, hd, 15 * f)
			emit(s, "Casamata " .. f .. " resistiu. Tentativas hoje: " .. G.atwTries(s), "bad")
		end
		return nil, out
	end
end
