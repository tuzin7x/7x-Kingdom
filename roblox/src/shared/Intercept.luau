-- 7x Kingdom — Interceptação em campo aberto: uma ofensiva inimiga que vem para a sua base pode ser
-- parada no caminho. Você manda um exército (da base ou um que já está no campo) para cruzar com ela;
-- se chegar antes de ela alcançar a base, as duas lutam ali mesmo.
-- • Vitória: a ofensiva se desfaz e o que sobrou dela recua (a base nem é atacada).
-- • Derrota: a ofensiva segue para a base com as tropas que sobraram (a defesa enfrenta menos gente).
-- Feridos primeiro (Hospital), como em todo combate no campo. Tudo calculado aqui, no servidor:
-- ponto e hora do encontro, tropas, batalha e prêmio. Só vale para ofensivas do mapa (não de jogadores).
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	local I = {}
	I.STEP = 0.25 -- passo da busca do ponto de encontro (s)
	I.MARGIN = 1 -- o encontro precisa acontecer pelo menos 1 s antes de a ofensiva chegar
	I.LOOT = 0.6 -- recursos de prêmio por tropa inimiga derrotada (cada tipo)
	G.Intercept = I

	local function isInt(v, lo: number, hi: number)
		return type(v) == "number" and v == v and v >= lo and v <= hi and math.floor(v) == v
	end
	local function isStr(v)
		return type(v) == "string" and #v <= 40
	end
	local function dist(ax: number, ay: number, bx: number, by: number): number
		return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
	end
	local function sum(t): number
		local n = 0
		for _, v in t or {} do
			if type(v) == "number" then
				n += v
			end
		end
		return n
	end
	local function findInc(s, id)
		for _, inc in s.incoming or {} do
			if inc.id == id then
				return inc
			end
		end
		return nil
	end
	local function findMarch(s, mid)
		for _, m in s.marches or {} do
			if m.id == mid then
				return m
			end
		end
		return nil
	end

	-- posição da ofensiva no instante t (vai em linha reta de onde partiu até a sua base)
	function G.incPos(s, inc, t: number): (number, number)
		local h = s.world.home
		local f = math.clamp((t - inc.start) / math.max(0.01, inc.arrive - inc.start), 0, 1)
		return inc.x + (h.x - inc.x) * f, inc.y + (h.y - inc.y) * f
	end

	-- ponto de encontro: primeiro instante em que um exército saindo de (fx, fy) alcança a ofensiva.
	-- Devolve tx, ty (quadrado inteiro, terra firme), a hora da chegada e o tempo de viagem; ou nil.
	function G.interceptPlan(s, inc, fx: number, fy: number, troops, hd)
		local t0 = G.now()
		local last = inc.arrive - I.MARGIN
		local tau = 0
		while t0 + tau <= last do
			local ex, ey = G.incPos(s, inc, t0 + tau)
			local tx, ty = math.floor(ex + 0.5), math.floor(ey + 0.5)
			if G.walkable(s.world.seed, tx, ty) then
				local travel = G.travelTime(s, dist(fx, fy, tx, ty), troops, hd)
				if travel <= tau and t0 + travel <= last then
					return { x = tx, y = ty, at = t0 + travel, travel = travel }
				end
			end
			tau += I.STEP
		end
		return nil
	end

	local function incCheck(s, incId): (any, string?)
		local inc = findInc(s, incId)
		if not inc then
			return nil, "Essa ofensiva já chegou ou recuou"
		end
		if inc.pl then
			return nil, "Só dá para interceptar ofensivas do mapa"
		end
		if G.shielded(s) then
			return nil, "Seu Cessar-Fogo já protege a base"
		end
		return inc, nil
	end

	-- marcha sua que já vai interceptar esta ofensiva (para o alerta da tela)
	function G.interceptFor(s, incId)
		for _, m in s.marches or {} do
			if m.type == "icpt" and m.phase == "out" and m.icpt == incId then
				return m
			end
		end
		return nil
	end

	-- prévia para a interface: dá para alcançar? em quantos segundos?
	function G.interceptInfo(s, incId, troops, heroId)
		local inc, e = incCheck(s, incId)
		if not inc then
			return { ok = false, text = e }
		end
		local hd = G.heroData(s, heroId)
		local h = s.world.home
		local p = G.interceptPlan(s, inc, h.x, h.y, troops or {}, hd)
		if not p then
			return { ok = false, text = "Não dá mais tempo: a ofensiva está perto demais" }
		end
		return { ok = true, at = p.at, secs = math.ceil(p.at - G.now()), x = p.x, y = p.y, text = "Encontro em " .. math.ceil(p.at - G.now()) .. " s, no caminho da ofensiva" }
	end

	-- manda um exército novo da base para interceptar
	function G.intercept(s, incId, heroId: string, troops, hero2: string?): string?
		local inc, e = incCheck(s, incId)
		if not inc then
			return e
		end
		local h = s.world.home
		local p = G.interceptPlan(s, inc, h.x, h.y, troops, G.heroData(s, heroId))
		if not p then
			return "Não dá mais tempo: a ofensiva está perto demais"
		end
		local before = #s.marches
		local err = G.sendMove(s, p.x, p.y, heroId, troops, hero2)
		if err then
			return err
		end
		local m = s.marches[#s.marches]
		if #s.marches == before or not m then
			return "Não foi possível enviar"
		end
		m.type, m.icpt = "icpt", inc.id
		return nil
	end

	-- desvia um exército que já está no campo (a caminho de um ponto livre ou acampado)
	function G.interceptWith(s, incId, mid: number): string?
		local inc, e = incCheck(s, incId)
		if not inc then
			return e
		end
		local m = findMarch(s, mid)
		if not m then
			return "Marcha não encontrada"
		end
		if not G.inField(m) then
			return "Só exércitos parados ou andando livres no campo podem interceptar"
		end
		local t = G.now()
		local px, py = G.marchPos(s, m, t)
		local p = G.interceptPlan(s, inc, px, py, m.troops, G.heroData(s, m.hero))
		if not p then
			return "Este exército não chega a tempo"
		end
		m.ox, m.oy, m.bx, m.by, m.campAt = px, py, nil, nil, nil
		m.type, m.target, m.tx, m.ty, m.icpt = "icpt", 0, p.x, p.y, inc.id
		m.phase, m.start, m.arrive = "out", t, p.at
		return nil
	end

	local function report(s, r)
		r.t = G.now()
		r.id = s.seq
		s.seq += 1
		table.insert(s.reports, 1, r)
		while #s.reports > 30 do
			table.remove(s.reports)
		end
		s.unread = (s.unread or 0) + 1
	end
	local function goBack(s, m, t: number)
		local h = s.world.home
		m.phase, m.bx, m.by, m.ox, m.oy = "back", m.tx, m.ty, nil, nil
		m.backStart, m.backEnd, m.retFrom = t, t + G.travelTime(s, dist(m.tx, m.ty, h.x, h.y), m.troops, G.heroData(s, m.hero)), 1
		m.icpt = nil
	end

	-- a luta no ponto de encontro
	local function clash(s, m, t: number)
		local inc = findInc(s, m.icpt)
		if not inc or inc.arrive <= t then
			-- a ofensiva já não está lá: o exército acampa onde chegou
			m.phase, m.ox, m.oy, m.campAt, m.type, m.icpt = "camp", nil, nil, m.arrive, "move", nil
			emit(s, "A ofensiva não estava mais lá. Exército acampado.")
			return
		end
		local hd = G.heroData(s, m.hero)
		local hd2 = m.hero2 and G.heroData(s, m.hero2) or nil
		local foeHero = inc.hero or { id = Data.HEROES[1 + (inc.id % #Data.HEROES)].id, lvl = 10, stars = 0, talents = {}, gear = {} }
		inc.hero = foeHero
		local r = G.battle({ troops = m.troops, hero = hd, hero2 = hd2, mods = G.marchMods(s, m) }, { troops = inc.troops, hero = foeHero, mods = {} })
		local dead, wounded = G.fieldLoss(s, r.att.lost)
		m.troops = r.att.left
		m.wounded = m.wounded or {}
		for k, n in wounded do
			m.wounded[k] = (m.wounded[k] or 0) + n
		end
		m.rage = math.clamp((r.rage and r.rage[1] or 0) / 1000, 0, 1)
		local foeLost = sum(r.def.lost)
		local lines = {
			"Comandante: " .. (Data.heroById(m.hero) and Data.heroById(m.hero).name or m.hero),
			"Interceptação no campo aberto, antes da ofensiva chegar à base",
			"Suas perdas: " .. G.lossT(dead) .. " mortos, " .. G.lossT(wounded) .. " feridos",
			"Perdas do inimigo: " .. G.fmtTroops(r.def.lost),
			"Rodadas: " .. r.rounds,
		}
		for _, l in r.log do
			table.insert(lines, l)
		end
		m.load = {}
		if r.win then
			for i, x in s.incoming do
				if x == inc then
					table.remove(s.incoming, i)
					break
				end
			end
			local amt = math.floor(foeLost * I.LOOT + 0.5)
			if amt > 0 then
				m.load = { food = amt, steel = amt, oil = math.floor(amt * 0.5) }
			end
			local xp = math.floor(60 + foeLost * 0.5)
			G.addXp(s, hd, xp)
			if hd2 then
				G.addXp(s, hd2, math.floor(xp * Data.VICE_SHARE))
			end
			table.insert(lines, "A ofensiva de " .. inc.name .. " recuou: sua base não será atacada")
			table.insert(lines, "XP do comandante: +" .. xp)
			s.stats.kills += 1
			G.track(s, "kill")
			emit(s, "Ofensiva de " .. inc.name .. " interceptada e desfeita!", "good", "win")
		else
			inc.troops = r.def.left
			table.insert(lines, "A ofensiva segue para a base com " .. G.fmtTroops(r.def.left))
			emit(s, "A interceptação falhou: " .. inc.name .. " segue para a base, mais fraco.", "bad", "lose")
		end
		report(s, {
			title = (r.win and "Vitória" or "Derrota") .. " · Interceptação de " .. inc.name, win = r.win, lines = lines,
			loot = m.load, tl = r.tl, ev = r.ev, mix = r.mix, me = m.hero, me2 = m.hero2, foe = inc.name,
		})
		goBack(s, m, t)
	end

	local baseTick = G.tick
	function G.tick(s, ...)
		local t = G.now()
		for _, m in table.clone(s.marches or {}) do
			if m.type == "icpt" and m.phase == "out" and m.arrive <= t then
				clash(s, m, m.arrive)
			end
		end
		return baseTick(s, ...)
	end

	-- quadro da marcha no mapa: "Interceptando"
	local baseStatus = G.marchStatus
	if baseStatus then
		G.marchStatus = function(s, m)
			local st = baseStatus(s, m)
			if st and type(m) == "table" and m.type == "icpt" and m.phase == "out" then
				st.key, st.state = "icpt", "Interceptando"
			end
			return st
		end
	end

	-- ações do cliente (tudo validado aqui)
	A.intercept = function(s, a)
		if not isInt(a.inc, 0, 1e9) then
			return "Inválido"
		end
		if a.id ~= nil then
			if not isInt(a.id, 0, 1e9) then
				return "Inválido"
			end
			return G.interceptWith(s, a.inc, a.id)
		end
		local troops = G.cleanTroops(a.troops)
		if not isStr(a.hero) or not troops then
			return "Inválido"
		end
		if a.hero2 ~= nil and not isStr(a.hero2) then
			return "Inválido"
		end
		return G.intercept(s, a.inc, a.hero, troops, a.hero2)
	end
end
