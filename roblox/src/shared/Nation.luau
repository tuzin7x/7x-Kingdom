-- 7x Kingdom — Nações (lógica pura): cada nação tem uma vantagem e uma desvantagem permanentes e dá
-- um comandante de presente na primeira escolha. Fica fora do Game.luau pelo limite do verificador de tipos.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	-- soma da vantagem menos a desvantagem da nação no atributo pedido (atk, def, hp, build, train, prod, gather, march)
	function G.nationBonus(s, key: string): number
		local na = s.nation and Data.NATION_BY_ID[s.nation]
		if not na then
			return 0
		end
		return (na.bonus[key] or 0) - (na.malus[key] or 0)
	end

	-- escolher a nação: a primeira vez é grátis e dá o comandante da nação; trocar custa Diamantes
	A.nationSet = function(s, a)
		local na = type(a.id) == "string" and Data.NATION_BY_ID[a.id]
		if not na then
			return "Inválido"
		end
		if s.nation == na.id then
			return "Você já é desta nação"
		end
		local first = not s.nation
		if not first then
			if s.gems < Data.NATION_CHANGE_GEMS then
				return "Diamantes insuficientes"
			end
			s.gems -= Data.NATION_CHANGE_GEMS
		end
		s.nation = na.id
		local out = { first = first }
		if first then
			local hd = G.heroData(s, na.hero)
			if hd then
				hd.medals += Data.NATION_GIFT_MEDALS
				out.medals = Data.NATION_GIFT_MEDALS
			elseif Data.heroById(na.hero) then
				table.insert(s.heroes, G.newHero(na.hero))
				out.hero = na.hero
			end
			emit(s, "Nação escolhida: " .. na.name .. "! " .. na.text .. ", " .. na.bad .. ".", "good", na.name)
		else
			emit(s, "Agora você representa " .. na.name .. ". " .. na.text .. ", " .. na.bad .. ".", "good")
		end
		return nil, out
	end
end
