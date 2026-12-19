-- 7x Kingdom — visitas a bases de outros jogadores (lógica pura, chamada pelo Game).
-- O cartão público de cada jogador leva um resumo da base (níveis dos prédios, nação, decorações
-- e mascote); quem visita monta um estado de mentira com isso e a base 3D é desenhada igual à dele.
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	-- resumo da base que vai no cartão público
	function G.baseLayout(s)
		local b = {}
		for _, sl in Data.SLOTS do
			local lv = G.lvl(s, sl.id)
			if lv > 0 then
				b[sl.id] = lv
			end
		end
		local mid = s.masc and s.masc.active or ""
		return {
			b = b,
			nat = s.nation or "",
			decor = U.copy(s.decor and s.decor.spots or {}),
			masc = mid,
			mlv = mid ~= "" and G.mascotLvl(s, mid) or 0,
			space = s.space and s.space.stage or 0,
		}
	end
	-- estado só para desenhar a base visitada (nunca é salvo nem mandado ao servidor)
	function G.visitState(o)
		local base = type(o.base) == "table" and o.base or { b = {} }
		local fs = G.newState(o.name, o.uid)
		local now = G.now()
		fs.b = {}
		for _, sl in Data.SLOTS do
			local lv = tonumber(base.b and base.b[sl.id]) or 0
			if lv > 0 then
				fs.b[sl.id] = { lvl = math.clamp(math.floor(lv), 1, 25), acc = 0, at = now }
			end
		end
		if type(base.nat) == "string" and Data.NATION_BY_ID[base.nat] then
			fs.nation = base.nat
		end
		if type(o.hero) == "table" and type(o.hero.id) == "string" and Data.heroById(o.hero.id) then
			fs.heroes = { { id = o.hero.id, lvl = o.hero.lvl or 1, stars = o.hero.stars or 0, skin = o.hero.skin or false, talents = {}, gear = {}, gearLv = {} } }
		end
		G.migrate(fs)
		if type(base.decor) == "table" then
			for k, id in base.decor do
				if type(k) == "string" and type(id) == "string" and Data.DECOR_BY_ID and Data.DECOR_BY_ID[id] then
					fs.decor.spots[k] = id
				end
			end
		end
		if type(base.masc) == "string" and Data.MASCOT_BY_ID[base.masc] then
			fs.masc.own[base.masc] = math.clamp(tonumber(base.mlv) or 1, 1, Data.MASCOT_MAX)
			fs.masc.active = base.masc
		end
		fs.space.stage = math.clamp(tonumber(base.space) or 0, 0, #Data.SPACE)
		fs.visit = true
		return fs
	end

	-- ---------- continência ----------
	local A = G.actions
	local emit = G.emit
	local function saluteDay(s)
		s.salute = s.salute or { day = 0, to = {} }
		if s.salute.day ~= G.dayNum() then
			s.salute.day = G.dayNum()
			s.salute.to = {}
		end
	end
	function G.saluteLeft(s): number
		saluteDay(s)
		local n = 0
		for _ in s.salute.to do
			n += 1
		end
		return math.max(0, Data.SALUTE_DAY - n)
	end
	function G.saluted(s, uid: number): boolean
		saluteDay(s)
		return s.salute.to[tostring(uid)] == true
	end
	A.salute = function(s, a)
		local uid = a and a.uid
		if type(uid) ~= "number" or uid == s.uid then
			return "Comandante inválido"
		end
		local target = nil
		for _, o in s.world.objs do
			if o.k == "pl" and o.uid == uid then
				target = o
			end
		end
		if not target then
			return "Essa base não está no seu mapa"
		end
		if G.saluted(s, uid) then
			return "Você já prestou continência a " .. target.name .. " hoje"
		end
		if G.saluteLeft(s) <= 0 then
			return "Já foram " .. Data.SALUTE_DAY .. " continências hoje"
		end
		s.salute.to[tostring(uid)] = true
		local rew = { gold = Data.SALUTE_GOLD * math.max(1, G.castle(s)) }
		G.give(s, rew)
		s._out = s._out or {}
		table.insert(s._out, { kind = "salute", to = uid, from = s.uid, fromName = s.name, at = G.now() })
		emit(s, "🫡 Continência a " .. target.name .. "!", "good")
		return nil, { rew = rew }
	end
	local baseInbox = G.applyInbox
	G.applyInbox = function(s, ev)
		if type(ev) == "table" and ev.kind == "salute" then
			s.stats.salutes = (s.stats.salutes or 0) + 1
			emit(s, "🫡 " .. tostring(ev.fromName or "Um comandante") .. " visitou sua base e prestou continência!", "good")
			return
		end
		return baseInbox(s, ev)
	end
end
