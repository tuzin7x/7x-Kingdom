-- 7x Kingdom — Guerra das Nações (lógica pura): cada semana as nações disputam quem soma mais pontos
-- de guerra, com as atividades de todos os jogadores de todos os servidores. Quem tem nação junta
-- pontos para ela (e para os seus baús da semana); na semana seguinte, quem fez o mínimo recebe o
-- prêmio da colocação da sua nação. O placar global vem do servidor (server/NationWar.luau) e fica
-- em s._nwar, que não é salvo nem vem do cliente.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	-- estado da semana (vira sozinho na segunda 00:00 UTC, guardando o resultado da semana anterior)
	local function st(s)
		local w = G.weekNum()
		local d = s.nw
		if type(d) ~= "table" then
			d = { week = w, pts = 0, pend = 0, chests = {}, last = false, claimed = -1 }
			s.nw = d
		end
		if d.week ~= w then
			if (d.pts or 0) > 0 and s.nation then
				d.last = { week = d.week, pts = d.pts, nation = s.nation }
			elseif not d.last or d.last.week ~= w - 1 then
				d.last = false
			end
			d.week, d.pts, d.pend, d.chests = w, 0, 0, {}
		end
		return d
	end
	G.nwState = st

	-- o servidor coloca o placar no estado: { week, t = { br = n, ... }, prev = { week, t } }
	function G.setNationWar(s, v)
		s._nwar = type(v) == "table" and v or nil
	end
	-- classificação: lista { id, pts } da maior para a menor (empate: ordem da lista de nações)
	function G.nwRank(t)
		local list = {}
		for i, na in Data.NATIONS do
			table.insert(list, { id = na.id, pts = (type(t) == "table" and tonumber(t[na.id])) or 0, i = i })
		end
		table.sort(list, function(a, b)
			if a.pts ~= b.pts then
				return a.pts > b.pts
			end
			return a.i < b.i
		end)
		return list
	end
	function G.nwPlace(t, id: string): number
		for i, e in G.nwRank(t) do
			if e.id == id then
				return i
			end
		end
		return #Data.NATIONS
	end

	-- toda atividade contada nas missões também soma pontos de guerra
	local baseTrack = G.track
	G.track = function(s, key: string, n: number?)
		baseTrack(s, key, n)
		local per = Data.NW_PTS[key]
		if per and s.nation and G.castle(s) >= Data.NW_HQ then
			local add = math.floor(per * (n or 1) + 0.5)
			if add > 0 then
				local d = st(s)
				d.pts += add
				d.pend = (d.pend or 0) + add
				s.stats.nwPts = (s.stats.nwPts or 0) + add
			end
		end
	end
	-- o servidor recolhe os pontos ainda não somados no placar global
	function G.nwTake(s): (string?, number, number)
		local d = st(s)
		local n = d.pend or 0
		d.pend = 0
		if n <= 0 or not s.nation then
			return nil, 0, d.week
		end
		return s.nation, n, d.week
	end

	-- baús pessoais da semana
	A.nwChest = function(s, a)
		local i = tonumber(a.i)
		local c = i and Data.NW_CHESTS[i]
		if not c or i ~= math.floor(i) then
			return "Inválido"
		end
		local d = st(s)
		local key = tostring(i) -- chave em texto: lista esparsa não grava no DataStore
		if d.chests[key] then
			return "Baú já aberto"
		end
		if d.pts < c.pts then
			return "Faltam pontos de guerra"
		end
		d.chests[key] = true
		G.give(s, c.rew)
		emit(s, "🎖️ Baú da Guerra das Nações aberto!", "good")
		return nil, { rew = c.rew }
	end

	-- prêmio da semana passada, pela colocação da sua nação
	function G.nwClaimable(s): (number?, string?)
		local d = st(s)
		local last = d.last
		local prev = s._nwar and s._nwar.prev
		if not last or not prev or prev.week ~= last.week or d.claimed == last.week then
			return nil, nil
		end
		if (last.pts or 0) < Data.NW_MIN then
			return nil, "Você fez " .. tostring(last.pts) .. " pontos (mínimo " .. Data.NW_MIN .. ")"
		end
		return G.nwPlace(prev.t, last.nation), nil
	end
	A.nwClaim = function(s)
		local place, why = G.nwClaimable(s)
		if not place then
			return why or "Nada para receber agora"
		end
		local d = st(s)
		local rew = Data.NW_RANK_REW[place] or Data.NW_RANK_REW[#Data.NW_RANK_REW]
		d.claimed = d.last.week
		G.give(s, rew)
		local na = Data.NATION_BY_ID[d.last.nation]
		emit(s, string.format("🏅 Guerra das Nações: %s ficou em %dº lugar na semana! Prêmio recebido.", na and na.name or "?", place), "good", place == 1 and "win" or nil)
		return nil, { rew = rew, place = place }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= Data.NW_HQ
		local d = st(s)
		local ready = false
		if open then
			for i, c in Data.NW_CHESTS do
				if not d.chests[tostring(i)] and d.pts >= c.pts then
					ready = true
				end
			end
			if G.nwClaimable(s) then
				ready = true
			end
		end
		local text
		if not s.nation then
			text = "Escolha uma nação para lutar por ela"
		else
			local na = Data.NATION_BY_ID[s.nation]
			local place = s._nwar and G.nwPlace(s._nwar.t, s.nation)
			text = string.format("%s%s · seus pontos: %d", na and na.name or "?", place and (" em " .. place .. "º") or "", d.pts)
		end
		table.insert(list, { id = "nwar", ic = "🌍", name = "Guerra das Nações", hq = Data.NW_HQ, open = open, ready = ready, text = text })
		return list
	end
end
