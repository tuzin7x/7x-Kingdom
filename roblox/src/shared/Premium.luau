-- 7x Kingdom — camada premium (lógica pura, roda no servidor):
--   • Comandantes exclusivos (fora do recrutamento): pacote com Robux, fragmentos na trilha premium do
--     Passe (um exclusivo por temporada) e marcos VIP altos. 50 fragmentos liberam; depois cada
--     fragmento vira 1 insígnia do comandante.
--   • Nível da habilidade (1 a 5, com insígnias do comandante) e Despertar (★5, habilidade 5, Nv 30 e
--     Medalhas de Mérito): habilidade mais forte (Combat.luau) e +10% nos bônus do comandante.
--   • Pacotes com limite diário (acelerações, baús do Arsenal com chances à mostra, mudança de base,
--     escudo e Ordens de Ataque/Defesa) entregues pelo G.grantProduct (idempotente pelo recibo).
--   • Grátis pelo progresso: 1 Transferência de Base no QG 5 (quando a aliança libera).
local Data = if script then require(script.Parent.Data) else require("./Data")
local Products = if script then require(script.Parent.Products) else require("./Products")

local PR = {}
PR.EXCL = {} -- ids dos exclusivos, na ordem do catálogo
for _, x in Products.EXCL do
	table.insert(PR.EXCL, x.hero)
end
PR.FRAG_NEED = 50 -- fragmentos para liberar um exclusivo
PR.EXCL_DUP_MEDALS = 50 -- pacote de um exclusivo que você já tem: vira insígnias dele
-- trilha premium do Passe: fragmentos do exclusivo da temporada (total 50 = libera no nível 30)
PR.PASS_FRAG = { [5] = 5, [10] = 5, [15] = 5, [20] = 10, [25] = 10, [30] = 15 }
-- marcos VIP: fragmentos de um exclusivo (uma vez por marco)
PR.VIP_HEROES = {
	{ vip = 8, hero = "mannerheim", frag = 50 },
	{ vip = 11, hero = "mannerheim", frag = 60 },
	{ vip = 14, hero = "mannerheim", frag = 100 },
}
-- nível da habilidade: insígnias do comandante e estrelas pedidas para cada nível
PR.SKILL_COST = { [2] = 15, [3] = 30, [4] = 60, [5] = 120 }
PR.SKILL_STARS = { [2] = 1, [3] = 2, [4] = 3, [5] = 4 }
-- Despertar
PR.AWAKE_STARS = 5
PR.AWAKE_LVL = 30
PR.AWAKE_MERIT = 10 -- Medalhas de Mérito
PR.AWAKE_BONUS = 0.1 -- +10% em todos os bônus do comandante
PR.BOOST_PCT = 0.2 -- Ordens de Ataque/Defesa: +20%
PR.BOOST_MAX = 7 * 86400 -- acumula até 7 dias
PR.FREE_TP_HQ = 5 -- QG em que chega a Transferência de Base grátis
PR.KINDS = { excl = true, exmed = true, pack = true }

return function(G: any)
	local A = G.actions
	local emit = G.emit
	G.Premium = PR

	local function isStr(v): boolean
		return type(v) == "string" and #v > 0 and #v <= 40
	end
	local function isInt(v, lo: number, hi: number): boolean
		return type(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
	end
	local function heroName(id: string): string
		local h = Data.heroById(id)
		return h and h.name or id
	end
	local function isExcl(id: any): boolean
		local h = type(id) == "string" and Data.heroById(id)
		return h ~= nil and h ~= false and h.exclusive == true
	end

	-- estado (saves antigos: tudo começa vazio)
	local function st(s)
		local e = s.excl
		if type(e) ~= "table" then
			e = {}
			s.excl = e
		end
		if type(e.frag) ~= "table" then
			e.frag = {}
		end
		if type(e.vip) ~= "table" then
			e.vip = {}
		end
		if type(e.n) ~= "table" then
			e.n = {}
		end
		e.d = tonumber(e.d) or 0
		if e.d ~= G.dayNum() then
			e.d = G.dayNum()
			e.n = {}
		end
		return e
	end
	G.premiumState = st

	-- ---------- fragmentos e liberação ----------
	function G.exclFrag(s, id: string): number
		return tonumber(st(s).frag[id]) or 0
	end
	-- soma fragmentos; libera em PR.FRAG_NEED; quem já tem o comandante ganha insígnias. Devolve o texto.
	function G.addFrag(s, id: string, n: number): string
		if not isExcl(id) or type(n) ~= "number" or n <= 0 then
			return ""
		end
		n = math.floor(n)
		local hd = G.heroData(s, id)
		if hd then
			hd.medals = (hd.medals or 0) + n
			return "+" .. n .. " insígnias de " .. heroName(id)
		end
		local e = st(s)
		local have = (tonumber(e.frag[id]) or 0) + n
		if have >= PR.FRAG_NEED then
			e.frag[id] = nil
			local h = G.newHero(id)
			h.medals = have - PR.FRAG_NEED
			table.insert(s.heroes, h)
			emit(s, "🎖️ " .. heroName(id) .. " (exclusivo) se juntou ao seu exército!", "good", "level")
			return heroName(id) .. " liberado!"
		end
		e.frag[id] = have
		return "+" .. n .. " fragmentos de " .. heroName(id) .. " (" .. have .. "/" .. PR.FRAG_NEED .. ")"
	end
	local function unlock(s, id: string): string
		if G.heroData(s, id) then
			return G.addFrag(s, id, PR.EXCL_DUP_MEDALS)
		end
		local e = st(s)
		local h = G.newHero(id)
		-- fragmentos já juntados viram insígnias
		h.medals = tonumber(e.frag[id]) or 0
		e.frag[id] = nil
		table.insert(s.heroes, h)
		emit(s, "🎖️ " .. heroName(id) .. " (exclusivo) se juntou ao seu exército!", "good", "level")
		return heroName(id) .. " se juntou ao seu exército!"
	end

	-- recompensa com fragmentos: { frag = n, fragHero = id } (trilha premium do Passe)
	local baseGive = G.give
	G.give = function(s, rew)
		baseGive(s, rew)
		if type(rew) == "table" and type(rew.fragHero) == "string" and type(rew.frag) == "number" and rew.frag > 0 then
			G.addFrag(s, rew.fragHero, rew.frag)
		end
	end
	-- exclusivo da temporada do Passe (gira entre os exclusivos)
	function G.passHero(season: number?): string
		local se = season or G.passSeason()
		return PR.EXCL[se % #PR.EXCL + 1]
	end
	local basePass = Data.passReward
	Data.passReward = function(lv: number, paid: boolean)
		local r = basePass(lv, paid)
		local f = paid and PR.PASS_FRAG[lv]
		if f then
			r.frag = f
			r.fragHero = G.passHero()
		end
		return r
	end

	-- ---------- nível da habilidade e Despertar ----------
	function G.skillUpCheck(s, hd): (string?, number)
		if type(hd) ~= "table" then
			return "Comandante não encontrado", 0
		end
		local lv = G.skillLevel(hd)
		if lv >= G.Combat.SKILL_MAX then
			return "Habilidade no nível máximo", 0
		end
		local need = PR.SKILL_STARS[lv + 1]
		if (hd.stars or 0) < need then
			return "Precisa de ★" .. need, 0
		end
		local cost = PR.SKILL_COST[lv + 1]
		if (hd.medals or 0) < cost then
			return "Insígnias insuficientes (" .. cost .. ")", cost
		end
		return nil, cost
	end
	function G.awakenCheck(s, hd): string?
		if type(hd) ~= "table" then
			return "Comandante não encontrado"
		end
		if hd.awake == true then
			return "Comandante já desperto"
		end
		if (hd.stars or 0) < PR.AWAKE_STARS then
			return "Precisa de ★" .. PR.AWAKE_STARS
		end
		if G.skillLevel(hd) < G.Combat.SKILL_MAX then
			return "Habilidade precisa do nível " .. G.Combat.SKILL_MAX
		end
		if (hd.lvl or 1) < PR.AWAKE_LVL then
			return "Comandante precisa do nível " .. PR.AWAKE_LVL
		end
		if (s.items.merit or 0) < PR.AWAKE_MERIT then
			return "Medalhas de Mérito insuficientes (" .. PR.AWAKE_MERIT .. ")"
		end
		return nil
	end
	-- ficha da habilidade para a interface
	function G.skillInfo(s, hd)
		if type(hd) ~= "table" then
			return nil
		end
		local h = Data.heroById(hd.id)
		local lv = G.skillLevel(hd)
		local upErr, cost = G.skillUpCheck(s, hd)
		local nextMult = nil
		if lv < G.Combat.SKILL_MAX then
			nextMult = G.skillMult({ id = hd.id, skLv = lv + 1, awake = hd.awake })
		end
		return {
			name = h and h.skill.name or "", lv = lv, max = G.Combat.SKILL_MAX, mult = G.skillMult(hd), nextMult = nextMult,
			cost = cost > 0 and cost or PR.SKILL_COST[lv + 1], stars = PR.SKILL_STARS[lv + 1], upErr = upErr,
			awake = hd.awake == true, awakeErr = G.awakenCheck(s, hd), awakeMerit = PR.AWAKE_MERIT, awakeBonus = PR.AWAKE_BONUS,
		}
	end
	A.skillUp = function(s, a)
		if type(a) ~= "table" or not isStr(a.hero) then
			return "Inválido"
		end
		local hd = G.heroData(s, a.hero)
		local err, cost = G.skillUpCheck(s, hd)
		if err then
			return err
		end
		hd.medals -= cost
		hd.skLv = G.skillLevel(hd) + 1
		emit(s, "⚡ " .. heroName(hd.id) .. ": habilidade no nível " .. hd.skLv .. "!", "good")
		return nil, { lv = hd.skLv, mult = G.skillMult(hd) }
	end
	A.awaken = function(s, a)
		if type(a) ~= "table" or not isStr(a.hero) then
			return "Inválido"
		end
		local hd = G.heroData(s, a.hero)
		local err = G.awakenCheck(s, hd)
		if err then
			return err
		end
		s.items.merit -= PR.AWAKE_MERIT
		hd.awake = true
		emit(s, "🌟 " .. heroName(hd.id) .. " despertou: habilidade mais forte e +10% nos bônus!", "good", "level")
		return nil, { mult = G.skillMult(hd) }
	end
	local baseBonus = G.heroBonus
	G.heroBonus = function(hd, key: string): number
		local v = baseBonus(hd, key)
		if type(hd) == "table" and hd.awake == true then
			v *= 1 + PR.AWAKE_BONUS
		end
		return v
	end

	-- ---------- Ordens de Ataque/Defesa ----------
	function G.boostLeft(s, stat: string): number
		local b = s.boost
		if type(b) ~= "table" then
			return 0
		end
		return math.max(0, (tonumber(b[stat]) or 0) - G.now())
	end
	local baseTerr = G.terr
	G.terr = function(s, key: string): number
		local v = baseTerr(s, key)
		if (key == "atk" or key == "def") and G.boostLeft(s, key) > 0 then
			v += PR.BOOST_PCT
		end
		return v
	end
	local baseUse = A.useItem
	A.useItem = function(s, a)
		local it = type(a) == "table" and type(a.item) == "string" and Data.ITEMS[a.item]
		if it and (it.kind == "boost" or it.kind == "merit") then
			local n = a.n or 1
			if not isInt(n, 1, 50) then
				return "Inválido"
			end
			if (s.items[a.item] or 0) < n then
				return "Item insuficiente"
			end
			if it.kind == "merit" then
				return "Use as Medalhas de Mérito para despertar um comandante (ficha do comandante)"
			end
			if type(s.boost) ~= "table" then
				s.boost = {}
			end
			local now = G.now()
			local cur = math.max(now, tonumber(s.boost[it.stat]) or 0)
			if cur - now + it.sec * n > PR.BOOST_MAX then
				return "Ordem já ativa por muito tempo (máximo 7 dias)"
			end
			s.items[a.item] -= n
			s.boost[it.stat] = cur + it.sec * n
			emit(s, "📯 " .. it.name .. " ativa!", "good")
			return nil, { stat = it.stat, left = s.boost[it.stat] - now }
		end
		return baseUse(s, a)
	end

	-- ---------- compras ----------
	function G.packLeft(s, key: string): number
		local p = Products.byKey[key]
		if not p or not p.daily then
			return 0
		end
		return math.max(0, p.daily - (tonumber(st(s).n[key]) or 0))
	end
	-- chances de um baú do Arsenal (para mostrar antes da compra)
	function G.packOdds(key: string)
		local p = Products.byKey[key]
		local c = p and p.chest
		if not c then
			return nil
		end
		local E = G.EquipData
		local tot = 0
		for _, w in c.grades do
			tot += w
		end
		local grades = {}
		for g, w in c.grades do
			table.insert(grades, { grade = g, name = E and E.RARITY[g] and E.RARITY[g].name or tostring(g), pct = tot > 0 and math.floor(w / tot * 1000 + 0.5) / 10 or 0 })
		end
		local nm = E and #E.MATS or 6
		return { n = c.n, grades = grades, matPct = math.floor(1000 / nm + 0.5) / 10, jewels = c.jw, jewelPct = E and math.floor(1000 / #E.JEWELS + 0.5) / 10 or 0 }
	end
	local function weighted(w): number
		local tot = 0
		for _, x in w do
			tot += x
		end
		local r = math.random() * tot
		for i, x in w do
			r -= x
			if r < 0 then
				return i
			end
		end
		return #w
	end
	-- sorteia o baú no servidor e guarda no Arsenal
	function G.rollChest(s, chest)
		local E = G.EquipData
		local e = G.equipState(s)
		local drop = { mats = {}, jw = {} }
		for _ = 1, chest.n do
			local key = E.MATS[math.random(1, #E.MATS)].id .. ":" .. weighted(chest.grades)
			drop.mats[key] = (drop.mats[key] or 0) + 1
			e.mat[key] = (tonumber(e.mat[key]) or 0) + 1
		end
		for _ = 1, chest.jw or 0 do
			local key = E.JEWELS[math.random(1, #E.JEWELS)].id .. ":1"
			drop.jw[key] = (drop.jw[key] or 0) + 1
			e.jw[key] = (tonumber(e.jw[key]) or 0) + 1
		end
		return drop
	end

	local baseCanBuy = G.canBuy
	G.canBuy = function(s, key: string): string?
		local p = Products.byKey[key]
		if not p or not PR.KINDS[p.kind] then
			return baseCanBuy(s, key)
		end
		if p.kind == "excl" then
			if (s.bought[key] or 0) > 0 then
				return "Já comprado"
			end
		elseif p.kind == "exmed" then
			if not G.heroData(s, p.hero) then
				return "Libere " .. heroName(p.hero) .. " primeiro"
			end
			if (s.bought[key] or 0) >= p.total then
				return "Limite de compras atingido"
			end
		elseif p.kind == "pack" then
			if p.need and G.featureErr then
				local e = G.featureErr(s, p.need)
				if e then
					return e
				end
			end
			if G.packLeft(s, key) <= 0 then
				return "Limite de hoje atingido (volta amanhã)"
			end
		end
		return nil
	end
	local baseGrant = G.grantProduct
	G.grantProduct = function(s, key: string, receiptId: string?)
		local p = Products.byKey[key]
		if not p or not PR.KINDS[p.kind] then
			return baseGrant(s, key, receiptId)
		end
		if receiptId then
			for _, r in s.receipts do
				if r == receiptId then
					return true, "já entregue"
				end
			end
		end
		-- conferido antes: se não puder entregar, o G.grantProduct de base converte em Diamantes
		local err = G.canBuy(s, key)
		local ok, summary = baseGrant(s, key, receiptId)
		if not ok or err then
			return ok, summary
		end
		local extra
		if p.kind == "excl" then
			extra = unlock(s, p.hero)
		elseif p.kind == "exmed" then
			local hd = G.heroData(s, p.hero)
			if hd then
				hd.medals = (hd.medals or 0) + p.medals
				extra = "+" .. p.medals .. " insígnias de " .. heroName(p.hero)
			end
		elseif p.kind == "pack" then
			local e = st(s)
			e.n[key] = (tonumber(e.n[key]) or 0) + 1
			if p.chest then
				local drop = G.rollChest(s, p.chest)
				extra = G.equipDropText(drop)
			end
		end
		if extra and extra ~= "" then
			emit(s, extra, "good")
			summary = tostring(summary) .. " · " .. extra
		end
		return ok, summary
	end

	-- ---------- vitrine para a interface ----------
	function G.exclusives(s)
		local out = {}
		local ph = G.passHero()
		for _, x in Products.EXCL do
			local vip = {}
			for _, v in PR.VIP_HEROES do
				if v.hero == x.hero then
					table.insert(vip, { vip = v.vip, frag = v.frag, got = st(s).vip[tostring(v.vip)] == true })
				end
			end
			table.insert(out, {
				hero = x.hero, name = x.name, owned = G.heroData(s, x.hero) ~= nil, frag = G.exclFrag(s, x.hero), need = PR.FRAG_NEED,
				buy = "ex_" .. x.hero, medals = "exm_" .. x.hero, robux = Products.EXCL_ROBUX, medalRobux = Products.EXCL_MEDAL_ROBUX,
				pass = ph == x.hero, vip = vip,
			})
		end
		return out
	end
	function G.packList(s)
		local out = {}
		for _, pk in Products.PACKS do
			table.insert(out, { key = pk.key, tag = pk.tag, name = pk.name, robux = pk.robux, give = pk.give, left = G.packLeft(s, pk.key), daily = pk.daily, odds = G.packOdds(pk.key), err = G.canBuy(s, pk.key) })
		end
		return out
	end

	-- ---------- presentes do progresso (conferidos a cada tick) ----------
	local baseTick = G.tick
	G.tick = function(s, ...)
		local r = baseTick(s, ...)
		local e = st(s)
		if not e.tp5 and G.castle(s) >= PR.FREE_TP_HQ then
			e.tp5 = true
			s.items.tp = (s.items.tp or 0) + 1
			emit(s, "📍 Presente: 1 Transferência de Base grátis para você se mudar para perto da sua aliança.", "good")
		end
		if not G.featureOn or G.featureOn(s, "vip") then
			local v = G.vipLevel(s)
			for _, m in PR.VIP_HEROES do
				local k = tostring(m.vip)
				if v >= m.vip and not e.vip[k] then
					e.vip[k] = true
					local txt = G.addFrag(s, m.hero, m.frag)
					emit(s, "👑 Marco VIP " .. m.vip .. ": " .. txt, "good")
				end
			end
		end
		return r
	end
end
