-- 7x Kingdom — Dirigível Colosso (lógica pura, roda no servidor): a cada 4 h um zepelim gigante passa
-- 45 min rodeando a Capital. Cada jogador tem alguns disparos por passagem; o dano de cada tiro é
-- sorteado AQUI (o cliente só pede "atirar"). O servidor soma o dano de todos (src/server/Zeppelin.luau)
-- e devolve em s._zep { w, total, hp, down, top, me }. Metas pessoais de dano dão baús; se o servidor
-- derrubar o dirigível, quem acertou abre o Baú do Colosso (sorteado aqui, com as chances no painel).
local E = if script then require(script.Parent.EvData) else require("./EvData")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	function G.zepOn(t: number?): boolean
		local _, on = E.zepWin(t or G.now())
		return on
	end

	local function st(s)
		local d = s.zep
		local w = E.zepWin(G.now())
		if type(d) ~= "table" then
			d = { w = w, dmg = 0, shots = 0, last = 0, got = {}, fell = false, box = false, total = 0 }
			s.zep = d
		end
		if d.w ~= w then
			-- metas e baú da passagem anterior que ficaram para trás vão pelo correio
			for i, tier in E.ZEP_TIERS do
				if (d.dmg or 0) >= tier.dmg and not d.got["t" .. i] then
					G.mail(s, "Meta do Dirigível Colosso", "Você causou " .. U.fmt(tier.dmg) .. " de dano no Dirigível Colosso e não abriu este baú. Aqui está!", tier.rew)
				end
			end
			if d.fell and (d.dmg or 0) > 0 and not d.box then
				local g = G.digPick(E.ZEP_LOOT)
				G.mail(s, "Baú do Colosso", "O servidor derrubou o Dirigível Colosso e você ajudou. Seu baú: " .. g.ic .. " " .. g.label .. ".", G.digRew(s, g))
			end
			d = { w = w, dmg = 0, shots = 0, last = 0, got = {}, fell = false, box = false, total = d.total or 0 }
			s.zep = d
		end
		return d
	end
	G.zepState = st

	-- placar do servidor (preenchido pelo src/server/Zeppelin.luau); vale só para a passagem atual
	function G.setZep(s, v)
		s._zep = v
		local d = st(s)
		if type(v) == "table" and v.w == d.w and v.down == true then
			d.fell = true
		end
	end
	local function board(s)
		local v = s._zep
		local d = st(s)
		if type(v) == "table" and v.w == d.w then
			return v
		end
		return nil
	end
	-- blindagem do dirigível: cresce com os jogadores presentes no servidor (sem placar: um jogador)
	function G.zepHp(s): number
		local v = board(s)
		return v and tonumber(v.hp) or E.ZEP_HP_PER
	end
	function G.zepHpFor(players: number): number
		return E.ZEP_HP_PER * math.clamp(math.floor(players), 1, E.ZEP_HP_MAX_PL)
	end
	-- dano somado do servidor (no mínimo o seu)
	function G.zepTotal(s): number
		local v = board(s)
		local d = st(s)
		return math.max(d.dmg, v and tonumber(v.total) or 0)
	end
	function G.zepDown(s): boolean
		local d = st(s)
		return d.fell or G.zepTotal(s) >= G.zepHp(s)
	end
	function G.zepShotsLeft(s): number
		return math.max(0, E.ZEP_SHOTS - st(s).shots)
	end
	-- segundos até o canhão recarregar
	function G.zepReload(s): number
		local d = st(s)
		return math.max(0, (d.last or 0) + E.ZEP_GAP - G.now())
	end
	-- dano de um tiro (r e rc entre 0 e 1): cresce com o QG; tiro certeiro dobra
	function G.zepDmg(hq: number, r: number, rc: number): (number, boolean)
		local lo, hi = E.ZEP_SPREAD[1], E.ZEP_SPREAD[2]
		local base = E.ZEP_BASE * (1 + E.ZEP_HQ_K * (math.max(1, hq) - 1)) * (lo + (hi - lo) * math.clamp(r, 0, 1))
		local crit = rc < E.ZEP_CRIT
		return math.floor(base * (crit and 2 or 1)), crit
	end
	function G.zepRankRew(pos: number)
		for _, r in E.ZEP_RANK_REW do
			if pos <= r.upTo then
				return r.rew
			end
		end
		return nil
	end
	function G.zepTiersReady(s): number
		local d = st(s)
		local n = 0
		for i, tier in E.ZEP_TIERS do
			if d.dmg >= tier.dmg and not d.got["t" .. i] then
				n += 1
			end
		end
		return n
	end
	function G.zepReady(s): number
		if G.castle(s) < E.ZEP_HQ then
			return 0
		end
		local d = st(s)
		local n = G.zepTiersReady(s)
		if G.zepDown(s) and d.dmg > 0 and not d.box then
			n += 1
		end
		if G.zepOn() and not G.zepDown(s) and G.zepShotsLeft(s) > 0 then
			n += 1
		end
		return n
	end

	A.zepFire = function(s)
		if G.castle(s) < E.ZEP_HQ then
			return "O Dirigível Colosso aparece a partir do QG " .. E.ZEP_HQ
		end
		if not G.zepOn() then
			return "O dirigível não está no céu agora"
		end
		local d = st(s)
		if G.zepDown(s) then
			return "O Dirigível Colosso já caiu!"
		end
		if d.shots >= E.ZEP_SHOTS then
			return "Seus disparos desta passagem acabaram"
		end
		if G.zepReload(s) > 0.5 then
			return "O canhão ainda está recarregando"
		end
		local dmg, crit = G.zepDmg(G.castle(s), math.random(), math.random())
		d.dmg += dmg
		d.shots += 1
		d.last = G.now()
		d.total = (d.total or 0) + dmg
		s.stats.zepDmg = (s.stats.zepDmg or 0) + dmg
		emit(s, string.format("🎯 %s de dano no Dirigível Colosso%s", U.fmt(dmg), crit and " (tiro certeiro!)" or ""), "good", nil, { t = "zep", dmg = dmg, crit = crit })
		return nil, { dmg = dmg, crit = crit }
	end

	A.zepClaim = function(s, a)
		local i = tonumber(a.i)
		if not i or i ~= i or i % 1 ~= 0 or i < 1 or i > #E.ZEP_TIERS then
			return "Meta inválida"
		end
		local d = st(s)
		local key = "t" .. i
		if d.got[key] then
			return "Esse baú já foi aberto"
		end
		local tier = E.ZEP_TIERS[i]
		if d.dmg < tier.dmg then
			return "Dano insuficiente"
		end
		d.got[key] = true
		G.give(s, tier.rew)
		emit(s, "🎁 Baú da meta de dano aberto!", "good")
		return nil, { rew = tier.rew }
	end

	A.zepBox = function(s)
		local d = st(s)
		if d.box then
			return "Você já abriu o Baú do Colosso desta passagem"
		end
		if d.dmg <= 0 then
			return "Só quem acertou o dirigível abre o baú"
		end
		if not G.zepDown(s) then
			return "O dirigível ainda está no céu"
		end
		local g = G.digPick(E.ZEP_LOOT)
		local rew = G.digRew(s, g)
		G.give(s, rew)
		d.box = true
		local amount = ""
		if g.res then
			amount = U.fmt(rew[g.res]) .. " "
		elseif g.item then
			amount = tostring(g.n or 1) .. "× "
		end
		emit(s, string.format("🏅 Baú do Colosso: %s%s %s!", amount, g.ic, g.label), "good", "win", { t = "zepBox", ic = g.ic, label = amount .. g.label })
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= E.ZEP_HQ
		local text
		if G.zepOn() then
			text = G.zepDown(s) and "Abatido! 🏅" or (G.zepShotsLeft(s) .. " disparo(s) · no céu agora")
		else
			local _, _, start = E.zepWin(G.now() + E.ZEP_EVERY)
			text = "Próximo em " .. U.fmtTime(math.max(0, start - G.now()))
		end
		table.insert(list, { id = "zep", ic = "🎈", name = "Dirigível Colosso", hq = E.ZEP_HQ, open = open, ready = open and G.zepReady(s) > 0, text = text })
		return list
	end

	-- virada da passagem no relógio do servidor (metas esquecidas vão pelo correio)
	local baseTick = G.tick
	G.tick = function(s, ...)
		local r = baseTick(s, ...)
		if G.castle(s) >= E.ZEP_HQ then
			st(s)
		end
		return r
	end

	-- o placar do servidor não é salvo
	local baseSave = G.saveCopy
	G.saveCopy = function(s)
		local out = baseSave(s)
		out._zep = nil
		return out
	end
end
