-- 7x Kingdom — Oficina de Blindados (lógica pura): a linha de montagem fabrica Peças com o tempo,
-- inimigos derrotados às vezes deixam Peças e cada nível de veículo custa Peças e Ouro. Os níveis
-- dão bônus permanentes (marcha, defesa, ataque, vida) somados aos bônus de território (G.terr).
-- Tudo é conferido aqui, no servidor: o cliente só pede "coletar", "melhorar" e "exibir".
local U = if script then require(script.Parent.Util) else require("./Util")
local AR = if script then require(script.Parent.Armory) else require("./Armory")

return function(G: any)
	local A = G.actions
	local emit = G.emit
	G.Armory = AR

	local function st(s)
		local w = s.ws
		if type(w) ~= "table" then
			w = { t = 0, parts = 0, lv = {}, show = "", day = 0, bought = 0 }
			s.ws = w
		end
		if type(w.lv) ~= "table" then
			w.lv = {}
		end
		-- a linha de montagem começa a contar quando a oficina abre (com um presente inicial)
		if w.t == 0 and G.castle(s) >= AR.WS_HQ then
			w.t = G.now()
			w.parts = (tonumber(w.parts) or 0) + AR.WS_START
		end
		local day = G.dayNum()
		if w.day ~= day then
			w.day, w.bought = day, 0
		end
		return w
	end
	G.wsState = st

	function G.wsLevel(s, id: string): number
		return math.clamp(tonumber(st(s).lv[id]) or 0, 0, AR.WS_MAX)
	end
	function G.wsParts(s): number
		return tonumber(st(s).parts) or 0
	end
	-- Peças prontas na linha de montagem (ainda não coletadas)
	function G.wsLine(s): number
		local w = st(s)
		if w.t == 0 then
			return 0
		end
		return math.clamp(math.floor((G.now() - w.t) / AR.WS_RATE), 0, AR.WS_CAP)
	end
	-- segundos até a próxima Peça (0 quando a linha está cheia)
	function G.wsNext(s): number
		local w = st(s)
		if w.t == 0 or G.wsLine(s) >= AR.WS_CAP then
			return 0
		end
		return AR.WS_RATE - (G.now() - w.t) % AR.WS_RATE
	end
	function G.wsCost(s, id: string)
		local l = G.wsLevel(s, id)
		if l >= AR.WS_MAX then
			return nil
		end
		return { parts = AR.WS_PARTS[l + 1], gold = AR.WS_GOLD[l + 1] }
	end
	function G.wsCan(s, id: string): string?
		local v = AR.VEHICLE_BY_ID[id]
		if not v then
			return "Inválido"
		end
		if G.castle(s) < AR.WS_HQ then
			return "A Oficina de Blindados libera no QG " .. AR.WS_HQ
		end
		if G.castle(s) < v.hq then
			return v.name .. " libera no QG " .. v.hq
		end
		local c = G.wsCost(s, id)
		if not c then
			return "Nível máximo"
		end
		if G.wsParts(s) < c.parts then
			return "Faltam " .. (c.parts - G.wsParts(s)) .. " Peça(s)"
		end
		if (s.res.gold or 0) < c.gold then
			return "Falta Ouro"
		end
		return nil
	end
	function G.wsBonus(s, key: string): number
		if type(s.ws) ~= "table" or type(s.ws.lv) ~= "table" then
			return 0
		end
		local n = 0
		for _, v in AR.VEHICLES do
			if v.key == key then
				n += v.per * math.clamp(tonumber(s.ws.lv[v.id]) or 0, 0, AR.WS_MAX)
			end
		end
		return n
	end
	function G.wsTotal(s): number
		local n = 0
		for _, v in AR.VEHICLES do
			n += G.wsLevel(s, v.id)
		end
		return n
	end
	-- algum veículo dá para melhorar agora?
	function G.wsAny(s): boolean
		for _, v in AR.VEHICLES do
			if G.wsCan(s, v.id) == nil then
				return true
			end
		end
		return false
	end

	local baseTerr = G.terr
	G.terr = function(s, key: string): number
		return baseTerr(s, key) + G.wsBonus(s, key)
	end

	A.wsCollect = function(s)
		if G.castle(s) < AR.WS_HQ then
			return "A Oficina de Blindados libera no QG " .. AR.WS_HQ
		end
		local w = st(s)
		local n = G.wsLine(s)
		if n <= 0 then
			return "A próxima Peça fica pronta em " .. U.fmtTime(G.wsNext(s))
		end
		if n >= AR.WS_CAP then
			w.t = G.now()
		else
			w.t += n * AR.WS_RATE
		end
		w.parts = G.wsParts(s) + n
		emit(s, "🔩 Linha de montagem: +" .. n .. " Peça(s)", "good")
		return nil, { n = n }
	end

	A.wsBuy = function(s, a)
		if G.castle(s) < AR.WS_HQ then
			return "A Oficina de Blindados libera no QG " .. AR.WS_HQ
		end
		local n = math.floor(tonumber(a.n) or 1)
		local w = st(s)
		if n < 1 or n > AR.WS_BUY_DAY then
			return "Inválido"
		end
		if w.bought + n > AR.WS_BUY_DAY then
			return "Limite de hoje: mais " .. (AR.WS_BUY_DAY - w.bought) .. " Peça(s)"
		end
		local c = n * AR.WS_GEMS
		if (s.gems or 0) < c then
			return "Diamantes insuficientes"
		end
		s.gems -= c
		w.bought += n
		w.parts = G.wsParts(s) + n
		emit(s, "🔩 +" .. n .. " Peça(s) compradas", "good")
		return nil, { n = n }
	end

	A.wsUp = function(s, a)
		local id = a.id
		if type(id) ~= "string" then
			return "Inválido"
		end
		local err = G.wsCan(s, id)
		if err then
			return err
		end
		local w = st(s)
		local c = G.wsCost(s, id) :: any
		w.parts = G.wsParts(s) - c.parts
		s.res.gold -= c.gold
		local lv = G.wsLevel(s, id) + 1
		w.lv[id] = lv
		if w.show == "" then
			w.show = id
		end
		s.stats.ws = (s.stats.ws or 0) + 1
		local v = AR.VEHICLE_BY_ID[id]
		local first = lv == 1
		emit(s, (first and "🛠️ Montado: " or "🛠️ Melhorado: ") .. v.name .. " nível " .. lv .. "!", "good", lv == AR.WS_MAX and "level" or nil, { t = "ws", id = id, lv = lv })
		return nil, { lv = lv }
	end

	-- veículo que desfila pelas avenidas da base ("" = nenhum)
	A.wsShow = function(s, a)
		local id = a.id
		if id ~= "" and (type(id) ~= "string" or not AR.VEHICLE_BY_ID[id]) then
			return "Inválido"
		end
		if id ~= "" and G.wsLevel(s, id) < 1 then
			return "Monte este veículo primeiro"
		end
		st(s).show = id
		return nil
	end

	-- inimigos derrotados às vezes deixam Peças
	local baseTrack = G.track
	G.track = function(s, key: string, n: number?)
		baseTrack(s, key, n)
		if key == "kill" and G.castle(s) >= AR.WS_HQ and math.random() < AR.WS_KILL_CHANCE then
			local got = math.random(AR.WS_KILL[1], AR.WS_KILL[2])
			local w = st(s)
			w.parts = G.wsParts(s) + got
			emit(s, "🔩 Os mecânicos aproveitaram " .. got .. " Peça(s) dos veículos inimigos.", "info")
		end
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= AR.WS_HQ
		local line = open and G.wsLine(s) or 0
		local can = open and G.wsAny(s)
		local text
		if can then
			text = "Dá para melhorar um blindado!"
		elseif line > 0 then
			text = line .. " Peça(s) prontas na linha"
		else
			text = "Peças: " .. (open and G.wsParts(s) or 0) .. " · níveis: " .. (open and G.wsTotal(s) or 0)
		end
		table.insert(list, { id = "ws", ic = "🛠️", name = "Oficina de Blindados", hq = AR.WS_HQ, open = open, ready = open and (can or line >= AR.WS_CAP // 2), text = text })
		return list
	end
end
