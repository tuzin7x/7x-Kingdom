-- 7x Kingdom — Convocação Especial (lógica pura): a cada semana um comandante lendário fica em
-- destaque, com chance maior que no recrutamento comum e garantia depois de alguns recrutamentos.
-- O sorteio roda no servidor; as chances aparecem no painel.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	local pool = {}
	for _, h in Data.HEROES do
		if h.rarity == 3 and not h.vipOnly then
			table.insert(pool, h.id)
		end
	end
	table.sort(pool)
	G.featPool = pool

	function G.featHero(wk: number?): string
		local w = wk or G.weekNum()
		return pool[w % #pool + 1]
	end
	local function book(s)
		local wk = G.weekNum()
		if not s.feat or s.feat.wk ~= wk then
			s.feat = { wk = wk, pity = 0, n = 0 }
		end
		return s.feat
	end
	G.featBook = book
	function G.featPityLeft(s): number
		local f = s.feat
		if not f or f.wk ~= G.weekNum() then
			return Data.FEAT_PITY
		end
		return math.max(1, Data.FEAT_PITY - f.pity)
	end

	-- um sorteio (rnd = função que devolve 0..1, para testes)
	function G.featRoll(s, rnd: (() -> number)?)
		local r = rnd or math.random
		local f = book(s)
		local feat = G.featHero()
		f.pity += 1
		f.n += 1
		local id
		if f.pity >= Data.FEAT_PITY then
			id = feat
		else
			local x, acc, rar = r(), 0, 0
			for _, o in Data.FEAT_ODDS do
				acc += o.p
				if x < acc then
					rar = o.rarity
					break
				end
			end
			if rar == 3 and r() < Data.FEAT_SHARE then
				id = feat
			else
				local list = {}
				for _, h in Data.HEROES do
					if h.rarity == rar and not h.vipOnly and not (rar == 3 and h.id == feat) then
						table.insert(list, h.id)
					end
				end
				if #list == 0 then
					id = feat
				else
					id = list[math.floor(r() * #list) + 1] or list[1]
				end
			end
		end
		if id == feat then
			f.pity = 0
		end
		local h = Data.heroById(id)
		local have = G.heroData(s, id)
		if have then
			local m = 10 * (h.rarity + 1)
			have.medals += m
			return { hero = id, dup = true, medals = m, feat = id == feat }
		end
		table.insert(s.heroes, G.newHero(id))
		if h.rarity == 3 and G.announce then
			G.announce(s, "🌟 " .. s.name .. " recrutou o comandante lendário " .. h.name .. " na Convocação Especial!")
		end
		return { hero = id, dup = false, feat = id == feat }
	end

	A.featRecruit = function(s, a)
		local n = a and a.n
		if n ~= 1 and n ~= 10 then
			return "Inválido"
		end
		local cost = n == 10 and Data.FEAT_GEMS10 or Data.FEAT_GEMS
		if s.gems < cost then
			return "Diamantes insuficientes"
		end
		s.gems -= cost
		local list = {}
		local got = false
		for _ = 1, n do
			local r = G.featRoll(s)
			got = got or r.feat
			table.insert(list, r)
		end
		s.stats.featRecruits = (s.stats.featRecruits or 0) + n
		if got then
			emit(s, "🌟 " .. Data.heroById(G.featHero()).name .. " atendeu à Convocação Especial!", "good")
		end
		return nil, { list = list }
	end
end
