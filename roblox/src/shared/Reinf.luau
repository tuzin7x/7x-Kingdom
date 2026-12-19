-- 7x Kingdom — Reforços da Aliança (lógica pura): um membro manda tropas para guarnecer a base de
-- outro. Os reforços entram na defesa contra ataques de outros comandantes (a cópia pública da
-- base soma as tropas deles) e dividem as baixas na proporção de cada um. Quem mandou pode chamar
-- de volta a qualquer hora; quem recebeu pode dispensar. A Embaixada define quantos cabem.
-- O servidor confere a aliança no envio (server/Alliance.luau, OPS.reinforce); o resto anda pela
-- caixa de eventos entre jogadores (s._out → inbox).
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local A = G.actions

	local function sum(t): number
		local n = 0
		for _, v in t or {} do
			n += v
		end
		return n
	end
	local function clean(t): { [string]: number }
		local out = {}
		for k, v in type(t) == "table" and t or {} do
			if type(k) == "string" and Data.TROOP_BY_KEY[k] and type(v) == "number" and v == v then
				local n = math.floor(v)
				if n > 0 then
					out[k] = n
				end
			end
		end
		return out
	end
	G.reinfClean = clean
	local function out(s, ev)
		s._out = s._out or {}
		table.insert(s._out, ev)
	end

	function G.reinfIn(s)
		s.reinfIn = s.reinfIn or {}
		return s.reinfIn
	end
	function G.reinfOut(s)
		s.reinfOut = s.reinfOut or {}
		return s.reinfOut
	end
	-- vagas para reforços na sua base (pela Embaixada)
	function G.reinfCap(s): number
		return Data.reinfCap(G.lvl(s, "embassy"))
	end
	function G.reinfHere(s): number
		local n = 0
		for _, e in G.reinfIn(s) do
			n += sum(e.troops)
		end
		return n
	end
	function G.reinfAway(s): number
		local n = 0
		for _, e in G.reinfOut(s) do
			n += sum(e.troops)
		end
		return n
	end
	-- tropas dos reforços somadas por tipo
	function G.reinfTroops(s): { [string]: number }
		local t = {}
		for _, e in G.reinfIn(s) do
			for k, v in e.troops do
				t[k] = (t[k] or 0) + v
			end
		end
		return t
	end

	-- quem manda: confere e tira as tropas (o servidor chama depois de conferir a aliança)
	function G.reinfSend(s, toUid: number, toName: string, troops): (string?, any)
		local t = clean(troops)
		if sum(t) <= 0 then
			return "Escolha as tropas"
		end
		if toUid == s.uid then
			return "Inválido"
		end
		local key = tostring(toUid)
		local ro = G.reinfOut(s)
		local n = 0
		for _ in ro do
			n += 1
		end
		if not ro[key] and n >= Data.REINF_MAX_OUT then
			return "Você já reforça " .. Data.REINF_MAX_OUT .. " bases. Chame alguma tropa de volta primeiro."
		end
		for k, v in t do
			if (s.troops[k] or 0) < v then
				return "Tropas insuficientes"
			end
		end
		for k, v in t do
			s.troops[k] -= v
		end
		local e = ro[key] or { uid = toUid, name = toName, troops = {}, at = G.now() }
		for k, v in t do
			e.troops[k] = (e.troops[k] or 0) + v
		end
		e.name = toName
		ro[key] = e
		s.stats.reinfSent = (s.stats.reinfSent or 0) + sum(t)
		return nil, { troops = t, n = sum(t) }
	end
	-- a entrega falhou: as tropas voltam
	function G.reinfUndo(s, toUid: number, troops)
		local key = tostring(toUid)
		local e = G.reinfOut(s)[key]
		for k, v in troops do
			s.troops[k] = (s.troops[k] or 0) + v
			if e and e.troops[k] then
				e.troops[k] = math.max(0, e.troops[k] - v)
				if e.troops[k] == 0 then
					e.troops[k] = nil
				end
			end
		end
		if e and sum(e.troops) <= 0 then
			G.reinfOut(s)[key] = nil
		end
	end

	-- quem recebeu: chegam os reforços (o que passar da vaga volta na hora)
	G.inboxHandlers.reinf = function(s, ev)
		if type(ev.from) ~= "number" or ev.from == s.uid then
			return
		end
		local t = clean(ev.troops)
		local room = math.max(0, G.reinfCap(s) - G.reinfHere(s))
		local keep, back = {}, {}
		local left = room
		for _, k in Data.TROOP_KEYS do
			local v = t[k]
			if v then
				local x = math.min(v, left)
				left -= x
				if x > 0 then
					keep[k] = x
				end
				if v - x > 0 then
					back[k] = v - x
				end
			end
		end
		local name = tostring(ev.fromName or "?")
		if sum(keep) > 0 then
			local key = tostring(ev.from)
			local e = G.reinfIn(s)[key] or { uid = ev.from, name = name, tag = tostring(ev.tag or ""), troops = {}, at = G.now() }
			for k, v in keep do
				e.troops[k] = (e.troops[k] or 0) + v
			end
			e.name = name
			G.reinfIn(s)[key] = e
			G.emit(s, "🪖 " .. name .. " mandou " .. U.fmt(sum(keep)) .. " soldados para defender sua base!", "good", nil, { t = "reinf" })
		end
		if sum(back) > 0 then
			out(s, { kind = "reinfHome", to = ev.from, from = s.uid, fromName = s.name, troops = back, why = "full" })
		end
	end
	-- quem mandou: tropas de volta (dispensadas, sem vaga ou sobreviventes)
	G.inboxHandlers.reinfHome = function(s, ev)
		if type(ev.from) ~= "number" then
			return
		end
		local t = clean(ev.troops)
		local key = tostring(ev.from)
		local e = G.reinfOut(s)[key]
		local got = {}
		for k, v in t do
			-- só volta o que estava mesmo lá (nunca mais do que foi)
			local x = e and math.min(v, e.troops[k] or 0) or 0
			if x > 0 then
				e.troops[k] -= x
				if e.troops[k] == 0 then
					e.troops[k] = nil
				end
				s.troops[k] = (s.troops[k] or 0) + x
				got[k] = x
			end
		end
		if e and sum(e.troops) <= 0 then
			G.reinfOut(s)[key] = nil
		end
		if sum(got) > 0 then
			local name = tostring(ev.fromName or "?")
			G.emit(s, "🪖 " .. U.fmt(sum(got)) .. " soldados voltaram da base de " .. name .. (ev.why == "full" and " (não havia vaga na Embaixada)." or "."), "info")
		end
	end
	-- quem mandou: baixas dos seus reforços numa defesa
	G.inboxHandlers.reinfLost = function(s, ev)
		if type(ev.from) ~= "number" then
			return
		end
		local t = clean(ev.lost)
		local key = tostring(ev.from)
		local e = G.reinfOut(s)[key]
		local dead = 0
		for k, v in t do
			if e and (e.troops[k] or 0) > 0 then
				local x = math.min(v, e.troops[k])
				e.troops[k] -= x
				if e.troops[k] == 0 then
					e.troops[k] = nil
				end
				dead += x
			else
				-- as tropas já tinham voltado: a baixa sai do quartel
				local x = math.min(v, s.troops[k] or 0)
				s.troops[k] = (s.troops[k] or 0) - x
				dead += x
			end
		end
		if e and sum(e.troops) <= 0 then
			G.reinfOut(s)[key] = nil
		end
		if dead > 0 then
			G.emit(s, "🪖 Seus reforços na base de " .. tostring(ev.fromName or "?") .. " seguraram um ataque de " .. tostring(ev.by or "?") .. " e perderam " .. U.fmt(dead) .. " soldados.", "bad")
		end
	end
	-- quem recebeu: quem mandou chamou as tropas de volta
	G.inboxHandlers.reinfGone = function(s, ev)
		local key = tostring(ev.from)
		local e = G.reinfIn(s)[key]
		if e then
			G.reinfIn(s)[key] = nil
			G.emit(s, "🪖 " .. e.name .. " chamou os reforços de volta.", "info")
		end
	end

	-- quem mandou: chamar de volta (as tropas voltam na hora)
	A.reinfRecall = function(s, a)
		local key = type(a) == "table" and tostring(a.uid) or ""
		local e = G.reinfOut(s)[key]
		if not e then
			return "Nenhum reforço seu nessa base"
		end
		for k, v in e.troops do
			s.troops[k] = (s.troops[k] or 0) + v
		end
		G.reinfOut(s)[key] = nil
		out(s, { kind = "reinfGone", to = e.uid, from = s.uid })
		G.emit(s, "🪖 " .. U.fmt(sum(e.troops)) .. " soldados voltaram da base de " .. e.name .. ".", "good")
		return nil, { n = sum(e.troops) }
	end
	-- quem recebeu: dispensar (as tropas voltam para quem mandou)
	A.reinfDismiss = function(s, a)
		local key = type(a) == "table" and tostring(a.uid) or ""
		local e = G.reinfIn(s)[key]
		if not e then
			return "Esses reforços não estão aqui"
		end
		G.reinfIn(s)[key] = nil
		out(s, { kind = "reinfHome", to = e.uid, from = s.uid, fromName = s.name, troops = e.troops })
		return nil, { n = sum(e.troops) }
	end

	-- os reforços aparecem na defesa que os outros veem
	local baseCard = G.card
	G.card = function(s)
		local c = baseCard(s)
		for k, v in G.reinfTroops(s) do
			c.troops[k] = (c.troops[k] or 0) + v
		end
		return c
	end

	-- ataque sofrido: divide as baixas entre suas tropas e as de cada reforço
	local baseInbox = G.applyInbox
	G.applyInbox = function(s, ev)
		if type(ev) == "table" and ev.kind == "attacked" and type(ev.lost) == "table" and next(G.reinfIn(s)) then
			local mine = {}
			local per: { [string]: { [string]: number } } = {}
			for k, n in ev.lost do
				local lost = math.max(0, math.floor(tonumber(n) or 0))
				local own = s.troops[k] or 0
				local total = own
				for _, e in G.reinfIn(s) do
					total += e.troops[k] or 0
				end
				if lost > 0 and total > 0 then
					local left = math.min(lost, total)
					for key, e in G.reinfIn(s) do
						local have = e.troops[k] or 0
						local x = math.min(have, math.floor(left * have / total + 0.5))
						if x > 0 then
							e.troops[k] = have - x
							if e.troops[k] == 0 then
								e.troops[k] = nil
							end
							per[key] = per[key] or {}
							per[key][k] = x
							lost -= x
						end
					end
				end
				mine[k] = math.max(0, lost)
			end
			for key, l in per do
				local e = G.reinfIn(s)[key]
				out(s, { kind = "reinfLost", to = e.uid, from = s.uid, fromName = s.name, by = tostring(ev.fromName or "?"), lost = l })
				if sum(e.troops) <= 0 then
					G.reinfIn(s)[key] = nil
					G.emit(s, "🪖 Os reforços de " .. e.name .. " caíram defendendo sua base.", "bad")
				end
			end
			local ev2 = table.clone(ev)
			ev2.lost = mine
			return baseInbox(s, ev2)
		end
		return baseInbox(s, ev)
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.lvl(s, "embassy") > 0
		local here, away = G.reinfHere(s), G.reinfAway(s)
		table.insert(list, { id = "reinf", ic = "🪖", name = "Reforços da Aliança", hq = Data.REINF_HQ, open = open, ready = false,
			text = (here > 0 and (U.fmt(here) .. " aliados defendem sua base") or "Nenhum reforço na sua base") .. (away > 0 and (" · " .. U.fmt(away) .. " seus fora") or "") })
		return list
	end
end
