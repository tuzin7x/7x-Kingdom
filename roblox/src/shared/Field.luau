-- 7x Kingdom — Movimento livre de tropas (no estilo dos jogos de estratégia de mapa aberto):
-- • toque e segure em qualquer quadrado de terra para mandar um exército até lá;
-- • ao chegar, o exército fica acampado no campo até receber outra ordem;
-- • um exército a caminho ou acampado pode mudar de destino (outro quadrado, um alvo para atacar
--   ou um recurso para coletar) a partir de onde está, e pode ser chamado de volta de qualquer ponto.
-- Tudo é calculado aqui, no servidor: posição atual, tempo de viagem, alvo válido e tropas.
-- Campos extras da marcha: ox/oy (de onde partiu quando não foi da base), bx/by (de onde volta quando
-- foi chamada do campo). Fase nova: "camp" (parada no campo, em tx/ty).
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions

	local function isInt(v, lo: number, hi: number)
		return type(v) == "number" and v == v and v >= lo and v <= hi and math.floor(v) == v
	end
	local function isStr(v)
		return type(v) == "string" and #v <= 40
	end
	local function findMarch(s, mid)
		for _, m in s.marches do
			if m.id == mid then
				return m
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
	local function dist(ax: number, ay: number, bx: number, by: number): number
		return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
	end
	-- tempo de viagem entre dois pontos para esta marcha (mesma fórmula das marchas normais)
	local function travelFor(s, m, d: number): number
		return G.travelTime(s, d, m.troops, G.heroData(s, m.hero))
	end

	-- posição no mapa (quadrados, com fração) -------------------------------------------------
	local baseMarchPos = G.marchPos
	function G.marchPos(s, m, t: number)
		if m.phase == "camp" then
			return m.tx, m.ty
		end
		if m.phase == "out" and type(m.ox) == "number" and type(m.oy) == "number" then
			local f = math.clamp((t - m.start) / math.max(0.01, m.arrive - m.start), 0, 1)
			return m.ox + (m.tx - m.ox) * f, m.oy + (m.ty - m.oy) * f
		end
		if m.phase == "back" and type(m.bx) == "number" and type(m.by) == "number" then
			local h = s.world.home
			local f = math.clamp((t - m.backStart) / math.max(0.01, m.backEnd - m.backStart), 0, 1)
			return m.bx + (h.x - m.bx) * f, m.by + (h.y - m.by) * f
		end
		return baseMarchPos(s, m, t)
	end

	-- exército no campo: a caminho de um ponto livre ou acampado
	function G.inField(m): boolean
		return m.phase == "camp" or (m.phase == "out" and (m.type == "move" or type(m.ox) == "number"))
	end

	-- chegada a um ponto livre: acampa (antes do tick normal, que procuraria um alvo)
	local baseTick = G.tick
	function G.tick(s, ...)
		local t = G.now()
		for _, m in s.marches or {} do
			if m.type == "move" and m.phase == "out" and m.arrive <= t then
				m.phase, m.ox, m.oy, m.campAt = "camp", nil, nil, m.arrive
			end
		end
		return baseTick(s, ...)
	end

	-- chamar de volta: do campo (acampado ou desviado) volta em linha reta de onde está
	local baseRecall = G.recall
	function G.recall(s, mid: number): string?
		local m = findMarch(s, mid)
		if m and (m.phase == "camp" or (m.phase == "out" and (m.type == "move" or type(m.ox) == "number"))) then
			local t = G.now()
			local x, y = G.marchPos(s, m, t)
			local h = s.world.home
			m.phase, m.bx, m.by, m.ox, m.oy = "back", x, y, nil, nil
			m.backStart, m.backEnd, m.retFrom = t, t + travelFor(s, m, dist(x, y, h.x, h.y)), 1
			return nil
		end
		return baseRecall(s, mid)
	end

	-- quadrado de destino livre (terra firme dentro do mapa)
	function G.moveCheck(s, x: number, y: number): string?
		if not isInt(x, 0, Data.MAP - 1) or not isInt(y, 0, Data.MAP - 1) then
			return "Fora do mapa"
		end
		if not G.walkable(s.world.seed, x, y) then
			return "As tropas não atravessam água nem montanha"
		end
		return nil
	end

	-- mesmas regras de alvo das marchas normais
	local function targetCheck(s, target, mtype: string): string?
		if not target then
			return "Alvo não encontrado"
		end
		if mtype == "gather" and target.k ~= "node" then
			return "Só dá para coletar em pontos de recurso"
		end
		if mtype == "attack" and target.k == "node" then
			return "Use coleta em pontos de recurso"
		end
		if target.k == "boss" then
			if target.day ~= G.dayNum() then
				return "Este trem já partiu"
			end
			if G.bossHitsLeft(s) <= 0 then
				return "Você já usou os " .. Data.BOSS_HITS .. " ataques de hoje"
			end
		end
		if target.k == "fort" and (s.territory[target.fid] or 0) > G.now() then
			return "Esta posição já é sua"
		end
		if target.k == "fort" and target.ally and target.ally == s.alliance then
			return "Este Forte já é da sua aliança"
		end
		if target.k == "pl" then
			if G.castle(s) < Data.PVP_MIN_HQ then
				return "Ataques a outros comandantes liberam no QG " .. Data.PVP_MIN_HQ
			end
			if (target.shield or 0) > G.now() then
				return "Esta base está protegida por escudo"
			end
			if s.alliance and target.tag ~= "" and target.tag == s.alliance then
				return "Não dá para atacar alguém da sua aliança"
			end
		end
		return nil
	end

	-- manda um exército novo da base até um quadrado livre
	function G.sendMove(s, x: number, y: number, heroId: string, troops, hero2: string?): string?
		local e = G.moveCheck(s, x, y)
		if e then
			return e
		end
		local h = s.world.home
		if h.x == x and h.y == y then
			return "Escolha um lugar fora da sua base"
		end
		if #s.marches >= G.maxMarches(s) then
			return "Limite de marchas atingido (" .. G.maxMarches(s) .. ")"
		end
		local hd = G.heroData(s, heroId)
		if not hd then
			return "Escolha um comandante"
		end
		if G.heroBusy(s, heroId) then
			return "Comandante já está em marcha"
		end
		if hero2 ~= nil then
			if G.castle(s) < Data.VICE_HQ then
				return "Vice-comandante libera no QG " .. Data.VICE_HQ
			end
			if hero2 == heroId or not G.heroData(s, hero2) then
				return "Escolha outro vice-comandante"
			end
			if G.heroBusy(s, hero2) then
				return "O vice-comandante já está em marcha"
			end
		end
		local n = G.sumTroops(troops)
		if n <= 0 then
			return "Escolha tropas"
		end
		if n > G.leadership(s, hd) then
			return "Acima da liderança do comandante"
		end
		for k, v in troops do
			if (s.troops[k] or 0) < v then
				return "Tropas insuficientes"
			end
		end
		for k, v in troops do
			s.troops[k] -= v
		end
		local travel = G.travelTime(s, dist(x, y, h.x, h.y), troops, hd)
		local now = G.now()
		local copy = {}
		for k, v in troops do
			copy[k] = v
		end
		table.insert(s.marches, {
			id = s.seq, hero = heroId, hero2 = hero2, troops = copy, type = "move", target = 0, tx = x, ty = y,
			phase = "out", start = now, arrive = now + travel, travel = travel, load = {}, wounded = {},
		})
		s.seq += 1
		return nil
	end

	-- muda o destino de um exército a caminho ou acampado. dest = { x, y } (ponto livre)
	-- ou { target = id, type = "attack" | "gather" }
	function G.redirect(s, mid: number, dest): string?
		local m = findMarch(s, mid)
		if not m then
			return "Marcha não encontrada"
		end
		if m.phase ~= "out" and m.phase ~= "camp" then
			return m.phase == "gather" and "Chame a coleta de volta antes de mudar o destino" or "Esta marcha já está voltando"
		end
		local t = G.now()
		local px, py = G.marchPos(s, m, t)
		local h = s.world.home
		local ntype, ntarget, nx, ny
		if dest.target ~= nil then
			local o = G.objAt(s, dest.target)
			local e = targetCheck(s, o, dest.type)
			if e then
				return e
			end
			if m.phase == "out" and m.target == o.id and m.type == dest.type then
				return "O exército já está indo para lá"
			end
			ntype, ntarget, nx, ny = dest.type, o.id, o.x, o.y
		else
			local e = G.moveCheck(s, dest.x, dest.y)
			if e then
				return e
			end
			if dist(px, py, dest.x, dest.y) < 0.5 then
				return "O exército já está aqui"
			end
			ntype, ntarget, nx, ny = "move", 0, dest.x, dest.y
		end
		-- o alerta de radar do alvo antigo some; o novo alvo (jogador real) recebe o seu
		local oldRadar = m.phase == "out" and m.radar or nil
		local leg = travelFor(s, m, dist(px, py, nx, ny))
		m.ox, m.oy, m.bx, m.by, m.campAt = px, py, nil, nil, nil
		m.type, m.target, m.tx, m.ty = ntype, ntarget, nx, ny
		m.phase, m.start, m.arrive = "out", t, t + leg
		-- a volta para a base (depois do ataque ou da coleta) sai do alvo
		m.travel = travelFor(s, m, dist(nx, ny, h.x, h.y))
		m.radar = nil
		s._out = s._out or {}
		if oldRadar then
			table.insert(s._out, { kind = "plCancel", to = oldRadar, from = s.uid, mid = m.id })
		end
		local o = ntarget ~= 0 and G.objAt(s, ntarget) or nil
		if o and ntype == "attack" and o.k == "pl" and type(o.uid) == "number" then
			m.radar = o.uid
			table.insert(s._out, {
				kind = "plIncoming", to = o.uid, from = s.uid, fromName = s.name, fromTag = s.alliance or "",
				mid = m.id, start = m.start, arrive = m.arrive, n = total(m.troops), troops = m.troops,
			})
		end
		if ntype == "gather" then
			s.stats.gathers += 1
			G.track(s, "gather")
		end
		return nil
	end

	-- ações do cliente (tudo validado aqui) -----------------------------------------------------
	A.move = function(s, a)
		local troops = G.cleanTroops(a.troops)
		if not isInt(a.x, 0, Data.MAP - 1) or not isInt(a.y, 0, Data.MAP - 1) or not isStr(a.hero) or not troops then
			return "Inválido"
		end
		if a.hero2 ~= nil and not isStr(a.hero2) then
			return "Inválido"
		end
		return G.sendMove(s, a.x, a.y, a.hero, troops, a.hero2)
	end
	A.redirect = function(s, a)
		if not isInt(a.id, 1, 1e9) then
			return "Inválido"
		end
		if a.target ~= nil then
			if not isInt(a.target, 1, 1e9) or not (a.type == "attack" or a.type == "gather") then
				return "Inválido"
			end
			return G.redirect(s, a.id, { target = a.target, type = a.type })
		end
		if not isInt(a.x, 0, Data.MAP - 1) or not isInt(a.y, 0, Data.MAP - 1) then
			return "Inválido"
		end
		return G.redirect(s, a.id, { x = a.x, y = a.y })
	end
end
