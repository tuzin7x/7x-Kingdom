-- 7x Kingdom — Presentes da Aliança (lógica pura). Uma compra vira uma caixa para cada membro.
-- O Game só avisa o servidor (s._out, kind = "allyGift"); o servidor entrega a todos pela caixa de
-- eventos (G.applyInbox, kind = "allyGift"), em qualquer servidor ou offline.
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	function G.agiftTier(robux: number): number
		local tier = 1
		for i, t in Data.AGIFT_TIERS do
			if robux >= t.robux then
				tier = i
			end
		end
		return tier
	end
	-- tira as caixas vencidas e devolve a lista
	function G.agifts(s)
		local now = G.now()
		local keep = {}
		for _, g in s.agift.list do
			if g.exp > now then
				table.insert(keep, g)
			end
		end
		s.agift.list = keep
		return keep
	end
	function G.agiftReady(s): number
		local n, now = 0, G.now()
		for _, g in s.agift.list do
			if g.exp > now then
				n += 1
			end
		end
		return n
	end

	-- compra entregue: pede ao servidor a caixa para a aliança
	local baseGrant = G.grantProduct
	G.grantProduct = function(s, key: string, receiptId: string?)
		local before = #s.receipts
		local spent = s.spent
		local ok, summary = baseGrant(s, key, receiptId)
		local fresh = ok and (s.spent > spent or #s.receipts > before)
		if fresh and G.realAlly(s) then
			s._out = s._out or {}
			table.insert(s._out, { kind = "allyGift", tag = s.alliance, tier = G.agiftTier(s.spent - spent) })
		end
		return ok, summary
	end

	G.inboxHandlers.allyGift = function(s, ev)
		local tier = tonumber(ev.tier)
		if ev.tag ~= s.alliance or not tier or not Data.AGIFT_TIERS[tier] then
			return
		end
		tier = math.floor(tier)
		G.agifts(s)
		s.agift.seq += 1
		table.insert(s.agift.list, { id = s.agift.seq, tier = tier, exp = G.now() + Data.AGIFT_HOURS * 3600 })
		while #s.agift.list > Data.AGIFT_MAX do
			table.remove(s.agift.list, 1)
		end
		local t = Data.AGIFT_TIERS[tier]
		emit(s, t.ic .. " Um membro da aliança comprou um pacote: chegou uma " .. t.name .. " para você!", "good")
	end

	-- abre uma caixa (id) ou todas (id = 0)
	A.agiftOpen = function(s, a)
		local id = a and tonumber(a.id) or 0
		local list = G.agifts(s)
		local rew = {}
		local keep = {}
		local n = 0
		for _, g in list do
			if id == 0 or g.id == id then
				G.addRew(rew, Data.AGIFT_TIERS[g.tier].rew)
				n += 1
			else
				table.insert(keep, g)
			end
		end
		if n == 0 then
			return "Nenhuma caixa para abrir"
		end
		s.agift.list = keep
		s.agift.n += n
		s.stats.agifts = (s.stats.agifts or 0) + n
		G.give(s, rew)
		return nil, { rew = U.copy(rew), n = n }
	end

	local baseAway = G.awayList
	G.awayList = function(s)
		local out = baseAway(s)
		local n = G.agiftReady(s)
		if n > 0 then
			table.insert(out, { ic = "🎁", text = n .. " presente(s) da aliança para abrir", go = "alliance" })
		end
		return out
	end
end
