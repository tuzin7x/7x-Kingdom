-- 7x Kingdom — Radar de Alerta: quando outro comandante marcha contra a sua base, o radar avisa
-- antes da chegada (coluna vermelha no mapa, sirene e contagem no topo da tela). Dá tempo de ativar
-- um Cessar-Fogo: o escudo é avisado na hora ao atacante, que encontra a base protegida e volta.
-- Se o atacante chama a marcha de volta, o alerta some. Tudo passa pelo servidor (s._out → inbox).
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions

	local function findObj(s, id)
		for _, o in s.world.objs or {} do
			if o.id == id then
				return o
			end
		end
		return nil
	end
	local function plObjOf(s, uid)
		for _, o in s.world.objs or {} do
			if o.k == "pl" and o.uid == uid then
				return o
			end
		end
		return nil
	end
	local function total(troops): number
		local n = 0
		for _, v in troops or {} do
			n += v
		end
		return n
	end

	-- alertas de jogadores reais a caminho (dentro de s.incoming, marcados com pl = true)
	function G.plIncoming(s)
		local out = {}
		for _, inc in s.incoming or {} do
			if inc.pl then
				table.insert(out, inc)
			end
		end
		return out
	end

	-- atacante: marcha de ataque contra a base de um jogador real avisa o radar dele
	local baseMarch = A.march
	A.march = function(s, a)
		local err, res = baseMarch(s, a)
		if err then
			return err, res
		end
		local m = s.marches[#s.marches]
		local o = m and findObj(s, m.target)
		if m and o and o.k == "pl" and type(o.uid) == "number" and m.type == "attack" then
			m.radar = o.uid
			s._out = s._out or {}
			table.insert(s._out, {
				kind = "plIncoming", to = o.uid, from = s.uid, fromName = s.name, fromTag = s.alliance or "",
				mid = m.id, start = m.start, arrive = m.arrive, n = total(m.troops), troops = m.troops,
			})
		end
		return err, res
	end

	-- atacante: chamou a marcha de volta antes de chegar → o alerta do outro lado some
	local baseRecall = A.recall
	A.recall = function(s, a)
		local m
		for _, x in s.marches do
			if type(a) == "table" and x.id == a.id then
				m = x
			end
		end
		local uid, phase = m and m.radar, m and m.phase
		local err, res = baseRecall(s, a)
		if not err and uid and phase == "out" then
			s._out = s._out or {}
			table.insert(s._out, { kind = "plCancel", to = uid, from = s.uid, mid = m.id })
		end
		return err, res
	end

	-- defensor: Cessar-Fogo com ataques a caminho → cada atacante fica sabendo do escudo
	local baseUse = A.useItem
	A.useItem = function(s, a)
		local before = s.shieldUntil or 0
		local pending = G.plIncoming(s)
		local err, res = baseUse(s, a)
		if not err and (s.shieldUntil or 0) > before then
			local sent = {}
			for _, inc in pending do
				if inc.arrive > G.now() and not sent[inc.uid] then
					sent[inc.uid] = true
					s._out = s._out or {}
					table.insert(s._out, { kind = "plShield", to = inc.uid, from = s.uid, untilT = s.shieldUntil })
				end
			end
		end
		return err, res
	end

	-- defensor: o alerta chega
	G.inboxHandlers.plIncoming = function(s, ev)
		if type(ev.from) ~= "number" or type(ev.arrive) ~= "number" or ev.arrive <= G.now() then
			return
		end
		local o = plObjOf(s, ev.from)
		local h = s.world.home
		local x, y = o and o.x or h.x + 9, o and o.y or h.y - 7
		local list = G.plIncoming(s)
		if #list >= Data.RADAR_MAX then
			return
		end
		local name = tostring(ev.fromName or "?")
		local tag = type(ev.fromTag) == "string" and ev.fromTag or ""
		local troops = {}
		for k, v in type(ev.troops) == "table" and ev.troops or {} do
			if type(k) == "string" and type(v) == "number" then
				troops[k] = math.max(0, math.floor(v))
			end
		end
		table.insert(s.incoming, {
			id = s.seq, pl = true, uid = ev.from, mid = ev.mid, name = name, tag = tag, troops = troops,
			start = math.min(G.now(), tonumber(ev.start) or G.now()), arrive = ev.arrive, x = x, y = y,
		})
		s.seq += 1
		local left = math.max(1, math.floor(ev.arrive - G.now()))
		G.emit(s, "🚨 Radar: " .. name .. (tag ~= "" and (" [" .. tag .. "]") or "") .. " marcha contra sua base com " .. tostring(math.floor(tonumber(ev.n) or 0)) .. " soldados! Chega em " .. left .. " s. Ative um Cessar-Fogo ou reforce a defesa.", "bad", nil, { t = "radar" })
		s.stats.radar = (s.stats.radar or 0) + 1
	end
	G.inboxHandlers.plCancel = function(s, ev)
		for i = #s.incoming, 1, -1 do
			local inc = s.incoming[i]
			if inc.pl and inc.uid == ev.from and (ev.mid == nil or inc.mid == ev.mid) then
				table.remove(s.incoming, i)
				G.emit(s, "📡 Radar: " .. inc.name .. " recuou a marcha.", "good")
			end
		end
	end
	-- atacante: a base alvo ativou escudo
	G.inboxHandlers.plShield = function(s, ev)
		if type(ev.from) ~= "number" or type(ev.untilT) ~= "number" then
			return
		end
		local untilT: number = ev.untilT
		s.plShield = s.plShield or {}
		s.plShield[tostring(ev.from)] = untilT
		local o = plObjOf(s, ev.from)
		if o then
			o.shield = math.max(tonumber(o.shield) or 0, untilT)
		end
	end

	-- o ataque chegou de verdade: tira o alerta daquele atacante
	local baseInbox = G.applyInbox
	G.applyInbox = function(s, ev)
		if type(ev) == "table" and ev.kind == "attacked" then
			for i = #s.incoming, 1, -1 do
				local inc = s.incoming[i]
				if inc.pl and inc.uid == ev.from then
					table.remove(s.incoming, i)
					break
				end
			end
		end
		return baseInbox(s, ev)
	end

	-- escudos avisados valem mesmo se a cópia pública da base ainda não atualizou
	local function applyShields(s)
		if not s.plShield then
			return
		end
		local now = G.now()
		for key, t in s.plShield do
			if t <= now then
				s.plShield[key] = nil
			else
				local o = plObjOf(s, tonumber(key))
				if o then
					o.shield = math.max(o.shield or 0, t)
				end
			end
		end
	end
	-- os alertas de jogadores não são batalhas contra a IA: saem da fila antes do tick e voltam
	-- depois, até a hora da chegada (mais uma folga para o relatório do ataque chegar)
	local baseTick = G.tick
	G.tick = function(s, ...)
		applyShields(s)
		local held = {}
		for i = #s.incoming, 1, -1 do
			if s.incoming[i].pl then
				table.insert(held, 1, table.remove(s.incoming, i))
			end
		end
		local r = table.pack(baseTick(s, ...))
		local now = G.now()
		for _, inc in held do
			if inc.arrive + Data.RADAR_GRACE > now and not (G.shielded(s) and inc.arrive <= now) then
				table.insert(s.incoming, inc)
			end
		end
		applyShields(s)
		return table.unpack(r, 1, r.n)
	end
end
