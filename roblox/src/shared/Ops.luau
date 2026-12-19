-- 7x Kingdom — Operações Especiais (lógica pura, chamada pelo Game: registra as funções e as ações)
-- Três missões históricas por dia; um comandante parado vai e volta depois do tempo.
-- A chance de sucesso é calculada ao enviar (é a que aparece na tela) e sorteada só na volta.
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	local function today(s)
		local d = G.dayNum()
		if s.ops.day ~= d then
			s.ops.day = d
			s.ops.used = {}
		end
	end
	-- as 3 operações do dia: uma de cada dificuldade (iguais no cliente e no servidor)
	function G.opsOffers(s, day: number?)
		local d = day or G.dayNum()
		local r = U.rng(d * 6151 + ((s.uid or 0) % 99991) * 17 + 3)
		local out = {}
		for diff = 1, 3 do
			local pool = {}
			for _, o in Data.OPS do
				if o.d == diff then
					table.insert(pool, o)
				end
			end
			table.insert(out, pool[math.floor(r() * #pool) + 1])
		end
		return out
	end
	function G.opsChance(s, heroId: string, op): number
		local hd = G.heroData(s, heroId)
		local h = Data.heroById(heroId)
		if not hd or not h then
			return 0
		end
		local c = Data.OPS_BASE[op.d] + Data.OPS_RAR * (h.rarity or 0) + Data.OPS_STAR * (hd.stars or 0) + Data.OPS_LVL * (hd.lvl or 1)
		return math.clamp(c, Data.OPS_MIN, Data.OPS_MAX)
	end
	function G.opsRew(s, op, ok: boolean)
		local gold = Data.OPS_GOLD * op.d * op.d * math.max(1, G.castle(s))
		if not ok then
			return { gold = math.floor(gold / 4) }
		end
		return { gold = gold, gems = Data.OPS_GEMS[op.d] }
	end
	function G.opsBusy(s, heroId: string): boolean
		for _, r in (s.ops and s.ops.run or {}) do
			if r.hero == heroId then
				return true
			end
		end
		return false
	end
	function G.opsRun(s, id: string)
		for i, r in s.ops.run do
			if r.id == id then
				return r, i
			end
		end
		return nil, nil
	end
	function G.opsUsed(s, id: string): boolean
		return s.ops.day == G.dayNum() and s.ops.used[id] == true
	end
	-- missões que voltaram (para resgatar)
	function G.opsDone(s): number
		local n, t = 0, G.now()
		for _, r in s.ops.run do
			if t >= r.done then
				n += 1
			end
		end
		return n
	end
	-- bolinha no botão: missões de volta ou missões do dia ainda não feitas
	function G.opsReady(s): number
		if G.castle(s) < Data.OPS_HQ then
			return 0
		end
		local n = G.opsDone(s)
		for _, o in G.opsOffers(s) do
			if not G.opsUsed(s, o.id) and not G.opsRun(s, o.id) then
				n += 1
			end
		end
		return n
	end

	A.opStart = function(s, a)
		if G.castle(s) < Data.OPS_HQ then
			return "As Operações Especiais abrem no QG nível " .. Data.OPS_HQ
		end
		today(s)
		local op = Data.OP_BY_ID[a and a.id]
		local offered = false
		for _, o in G.opsOffers(s) do
			if op and o.id == op.id then
				offered = true
			end
		end
		if not op or not offered then
			return "Essa operação não está disponível hoje"
		end
		if s.ops.used[op.id] or G.opsRun(s, op.id) then
			return "Essa operação já foi feita hoje"
		end
		local hero = a.hero
		if type(hero) ~= "string" or not G.heroData(s, hero) then
			return "Escolha um comandante"
		end
		if G.heroBusy(s, hero) then
			return "Esse comandante está ocupado"
		end
		local now = G.now()
		local chance = G.opsChance(s, hero, op)
		s.ops.used[op.id] = true
		table.insert(s.ops.run, { id = op.id, hero = hero, start = now, done = now + Data.OPS_HOURS[op.d] * 3600, chance = chance })
		local h = Data.heroById(hero)
		emit(s, "🚁 " .. (h and h.name or "O comandante") .. " partiu para a " .. op.name .. " (" .. Data.OPS_HOURS[op.d] .. " h)", "info", nil, { t = "op", go = "out" })
		return nil, { chance = chance }
	end
	A.opClaim = function(s, a)
		local r, i = G.opsRun(s, a and a.id)
		if not r or not i then
			return "Operação não encontrada"
		end
		if G.now() < r.done then
			return "A equipe ainda não voltou"
		end
		local op = Data.OP_BY_ID[r.id]
		table.remove(s.ops.run, i)
		if not op then
			return nil, { ok = false, rew = {} }
		end
		local ok = math.random() < (tonumber(r.chance) or 0)
		local rew = G.opsRew(s, op, ok)
		G.give(s, rew)
		local rel = nil
		if ok then
			s.ops.n += 1
			s.stats.ops = (s.stats.ops or 0) + 1
			emit(s, "🎖️ " .. op.name .. ": missão cumprida!", "good", nil, { t = "op", go = "back" })
			if op.d == 3 then
				rel = G.relicRoll(s, "ops")
				if rel then
					G.relicNote(s, rel)
				end
			end
		else
			emit(s, "📻 " .. op.name .. ": a missão falhou, mas a equipe voltou em segurança", "info", nil, { t = "op", go = "back" })
		end
		return nil, { ok = ok, rew = rew, rel = rel }
	end

	-- relatório de volta ao jogo: operações que voltaram
	local baseAway = G.awayList
	G.awayList = function(s)
		local out = baseAway(s)
		local n = G.opsDone(s)
		if n > 0 then
			table.insert(out, { ic = "🚁", text = n .. " Operação(ões) Especial(is) de volta", go = "ops" })
		end
		if G.mascotReady and G.castle(s) >= Data.MASCOT_HQ and s.masc.active ~= "" and s.masc.day ~= G.dayNum() then
			table.insert(out, { ic = "🦴", text = "Seu mascote quer brincar", go = "mascots" })
		end
		return out
	end
end
