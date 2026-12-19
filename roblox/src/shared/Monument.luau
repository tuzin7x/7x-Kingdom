-- 7x Kingdom — Monumento da Vitória (lógica pura): meta da semana de todos os servidores juntos.
-- Cada doação de recursos assenta um bloco no monumento da Capital; o total global vem do servidor
-- (server/Monument.luau) e fica em s._monu, que não é salvo nem vem do cliente. A cada etapa
-- alcançada, quem fez o mínimo de doações na semana abre o baú daquela etapa.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	-- estado pessoal da semana (doações, doações do dia, blocos ainda não somados, baús abertos)
	local function st(s)
		local w, day = G.weekNum(), G.dayNum()
		local d = s.mo
		if type(d) ~= "table" then
			d = { week = w, n = 0, day = day, today = 0, pend = 0, got = {} }
			s.mo = d
		end
		if d.week ~= w then
			d.week, d.n, d.pend, d.got = w, 0, 0, {}
		end
		if d.day ~= day then
			d.day, d.today = day, 0
		end
		return d
	end
	G.monuState = st

	-- blocos assentados nesta semana (o global do servidor, ou só o seu se ainda não chegou)
	function G.monuTotal(s): number
		local v = s._monu
		local d = st(s)
		if type(v) == "table" and v.week == d.week then
			return math.max(tonumber(v.n) or 0, d.n)
		end
		return d.n
	end
	-- etapa alcançada (0 a 4) para um total de blocos
	function G.monuStage(n: number): number
		local k = 0
		for i, sg in Data.MONU_STAGES do
			if n >= sg.n then
				k = i
			end
		end
		return k
	end
	function G.monuGift(s, id: string): number
		for _, g in Data.MONU_GIFT do
			if g.id == id then
				return g.perHq * math.max(1, G.castle(s))
			end
		end
		return 0
	end

	-- o servidor coloca o total global: { week, n }. Avisa quando o monumento sobe de etapa
	function G.setMonument(s, v)
		local old = s._monu
		s._monu = type(v) == "table" and v or nil
		if s._monu and type(old) == "table" and old.week == s._monu.week then
			local a, b = G.monuStage(tonumber(old.n) or 0), G.monuStage(tonumber(s._monu.n) or 0)
			if b > a and G.castle(s) >= Data.MONU_HQ then
				local sg = Data.MONU_STAGES[b]
				emit(s, string.format("%s O Monumento da Vitória chegou à etapa %d: %s!", sg.ic, b, sg.name), "good", nil, { t = "monu", stage = b })
			end
		end
	end

	A.monuGive = function(s, a)
		if G.castle(s) < Data.MONU_HQ then
			return "Liberado no QG " .. Data.MONU_HQ
		end
		local id = tostring(a.r)
		local amt = G.monuGift(s, id)
		if amt <= 0 then
			return "Inválido"
		end
		local d = st(s)
		if d.today >= Data.MONU_DAY then
			return "Você já doou " .. Data.MONU_DAY .. " vezes hoje"
		end
		if (s.res[id] or 0) < amt then
			return "Recursos insuficientes"
		end
		s.res[id] -= amt
		d.today += 1
		d.n += 1
		d.pend = (d.pend or 0) + 1
		s.stats.monu = (s.stats.monu or 0) + 1
		G.give(s, Data.MONU_GIFT_REW)
		emit(s, "🧱 Bloco assentado no Monumento da Vitória! +" .. Data.MONU_GIFT_REW.gems .. " 💎", "good")
		return nil, { n = d.n }
	end

	-- o servidor recolhe os blocos ainda não somados no total global
	function G.monuTake(s): (number, number)
		local d = st(s)
		local n = d.pend or 0
		d.pend = 0
		return n, d.week
	end

	A.monuClaim = function(s, a)
		local i = tonumber(a.i)
		local sg = i and Data.MONU_STAGES[i]
		if not sg or i ~= math.floor(i) then
			return "Inválido"
		end
		local d = st(s)
		local key = tostring(i) -- chave em texto: lista esparsa não grava no DataStore
		if d.got[key] then
			return "Baú já aberto"
		end
		if G.monuTotal(s) < sg.n then
			return "O monumento ainda não chegou nessa etapa"
		end
		if d.n < Data.MONU_MIN then
			return "Doe pelo menos " .. Data.MONU_MIN .. " vezes nesta semana"
		end
		d.got[key] = true
		G.give(s, sg.rew)
		emit(s, sg.ic .. " Baú da etapa " .. sg.name .. " aberto!", "good")
		return nil, { rew = sg.rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= Data.MONU_HQ
		local d = st(s)
		local total = G.monuTotal(s)
		local ready = false
		if open then
			if d.today < Data.MONU_DAY then
				ready = true
			end
			if d.n >= Data.MONU_MIN then
				for i, sg in Data.MONU_STAGES do
					if total >= sg.n and not d.got[tostring(i)] then
						ready = true
					end
				end
			end
		end
		local k = G.monuStage(total)
		local nxt = Data.MONU_STAGES[k + 1]
		local text = nxt and string.format("Etapa %d/%d · %d de %d blocos", k, #Data.MONU_STAGES, total, nxt.n) or "Monumento completo nesta semana!"
		table.insert(list, { id = "monu", ic = "🗽", name = "Monumento da Vitória", hq = Data.MONU_HQ, open = open, ready = ready, text = text })
		return list
	end
end
