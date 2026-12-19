-- 7x Kingdom — Crônica da Guerra (lógica pura): metas de todos os servidores juntos.
-- O registro global (g) fica no DataStore e é atualizado pelo servidor; aqui ficam as regras
-- (avançar etapa, somar progresso) e o resgate do prêmio de cada jogador.
-- g = { season, stage, prog, start, done = { { key, id, season, ok, at, prog, target } } }
-- O servidor põe a visão atual em s._chron (não é salva) e soma a contribuição em s.chronMy.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local DAY = 86400

	function G.chronNew(now: number)
		return { season = 1, stage = 1, prog = 0, start = now, done = {} }
	end
	function G.chronKey(g): string
		return g.season .. ":" .. Data.CHRON[g.stage].id
	end
	function G.chronDeadline(g): number
		return g.start + Data.CHRON_DAYS * DAY
	end
	-- fecha a etapa se a meta foi batida (vitória) ou o prazo passou (não concluída)
	function G.chronAdvance(g, now: number): boolean
		local changed = false
		for _ = 1, 64 do
			local st = Data.CHRON[g.stage]
			local target = Data.chronTarget(g.stage, g.season)
			local deadline = G.chronDeadline(g)
			local win = g.prog >= target
			if not win and now < deadline then
				break
			end
			table.insert(g.done, { key = G.chronKey(g), id = st.id, season = g.season, ok = win, at = win and math.min(now, deadline) or deadline, prog = g.prog, target = target })
			g.start = win and math.min(now, deadline) or deadline
			g.prog = 0
			g.stage += 1
			if g.stage > #Data.CHRON then
				g.stage = 1
				g.season += 1
			end
			-- guarda só as duas últimas temporadas
			for i = #g.done, 1, -1 do
				if g.done[i].season < g.season - 1 then
					table.remove(g.done, i)
				end
			end
			changed = true
		end
		return changed
	end
	function G.chronAdd(g, metric: string, n: number, now: number)
		G.chronAdvance(g, now)
		if n > 0 and Data.CHRON[g.stage].metric == metric then
			g.prog += n
		end
		G.chronAdvance(g, now)
	end
	-- quanto cada contador subiu desde a última olhada (base guarda os valores vistos)
	function G.chronDelta(s, base: { [string]: number }): { [string]: number }
		local out = {}
		for _, m in Data.CHRON_METRICS do
			local v = s.stats[m] or 0
			local d = v - (base[m] or v)
			if d > 0 then
				out[m] = d
			end
			base[m] = v
		end
		return out
	end
	-- contribuição pessoal na etapa atual
	function G.chronMine(s, g, metric: string, n: number)
		if not g or Data.CHRON[g.stage].metric ~= metric then
			return
		end
		local key = G.chronKey(g)
		if not s.chronMy or s.chronMy.key ~= key then
			s.chronMy = { key = key, n = 0 }
		end
		s.chronMy.n += n
	end
	function G.chronClaimable(s): { any }
		local g = s._chron
		local out = {}
		if not g or G.castle(s) < Data.CHRON_HQ then
			return out
		end
		local got = s.chronGot or {}
		for _, e in g.done do
			if e.ok and not got[e.key] then
				table.insert(out, e)
			end
		end
		return out
	end

	A.chronClaim = function(s, a)
		if G.castle(s) < Data.CHRON_HQ then
			return "A Crônica da Guerra abre no QG nível " .. Data.CHRON_HQ
		end
		local key = a and a.key
		local list = G.chronClaimable(s)
		local rew = {}
		local n = 0
		s.chronGot = s.chronGot or {}
		for _, e in list do
			if key == "all" or e.key == key then
				local st = Data.CHRON_BY_ID[e.id]
				if st then
					G.give(s, st.rew)
					for k, v in st.rew do
						if k == "items" then
							rew.items = rew.items or {}
							for it, q in v do
								rew.items[it] = (rew.items[it] or 0) + q
							end
						else
							rew[k] = (rew[k] or 0) + v
						end
					end
					s.chronGot[e.key] = true
					s.stats.chronClaims = (s.stats.chronClaims or 0) + 1
					n += 1
				end
			end
		end
		if n == 0 then
			return "Nada para resgatar"
		end
		-- esquece resgates de temporadas que já saíram do registro
		local keep = {}
		for _, e in s._chron.done do
			keep[e.key] = true
		end
		for k in s.chronGot do
			if not keep[k] then
				s.chronGot[k] = nil
			end
		end
		emit(s, "📖 Prêmio da Crônica da Guerra resgatado!", "good")
		return nil, { rew = rew }
	end

	-- avisos de "bem-vindo de volta" e a Central de Atividades
	local baseAway = G.awayList
	G.awayList = function(s)
		local out = baseAway(s)
		local n = #G.chronClaimable(s)
		if n > 0 then
			table.insert(out, { ic = "📖", text = n .. " etapa(s) da Crônica da Guerra concluída(s): prêmio liberado", go = "chron" })
		end
		return out
	end
	local baseAct = G.activities
	G.activities = function(s)
		local out = baseAct(s)
		local hq = G.castle(s)
		local g = s._chron
		local text = "Metas de todos os servidores"
		local ready = false
		if g then
			local st = Data.CHRON[g.stage]
			local target = Data.chronTarget(g.stage, g.season)
			text = st.name .. " · " .. math.floor(math.min(1, g.prog / target) * 100) .. "%"
			ready = #G.chronClaimable(s) > 0
		end
		table.insert(out, 1, { id = "chron", ic = "📖", name = "Crônica da Guerra", hq = Data.CHRON_HQ, open = hq >= Data.CHRON_HQ, ready = hq >= Data.CHRON_HQ and ready, text = text })
		return out
	end
end
