-- 7x Kingdom — transferência de base (lógica pura, roda no servidor).
--   • Transferência de Base (item "tp"): você escolhe o lugar no mapa-múndi.
--   • Transferência Aleatória (item "tpr"): o servidor sorteia um lugar livre longe da base atual.
-- Nos dois casos a base inteira (5 × 5) precisa ficar em terra firme (sem água nem montanha) e sem
-- encostar em outra base, Forte, vila, recurso ou inimigo.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions

	-- folga (Chebyshev) que cada coisa do mapa pede em volta do centro da sua base
	local function folga(o): number
		if o.k == "pl" or o.k == "ai" then
			return 5 -- duas bases 5 × 5 lado a lado, sem se sobrepor
		elseif o.k == "fort" then
			return o.capital and 7 or 6
		elseif o.k == "boss" then
			return 4
		end
		return 3 -- recursos, inimigos, tesouros: fora do quadrado da base
	end

	local baseCheck = G.relocateCheck
	function G.relocateCheck(s, x: number, y: number): string?
		local err = baseCheck(s, x, y)
		if err then
			return err
		end
		for _, v in G.villages(s.world.seed) do
			if math.max(math.abs(v.x - x), math.abs(v.y - y)) < 4 then
				return "Lugar ocupado (vilarejo)"
			end
		end
		for _, o in s.world.objs do
			if math.max(math.abs(o.x - x), math.abs(o.y - y)) < folga(o) then
				if o.k == "pl" or o.k == "ai" then
					return "Lugar ocupado (outra base)"
				elseif o.k == "fort" then
					return "Perto demais de um Forte"
				end
				return "Lugar ocupado"
			end
		end
		return nil
	end

	-- sorteia um lugar livre em qualquer parte do mapa, a pelo menos 25 casas da base atual
	function G.randomSpot(s, rand: (() -> number)?): { x: number, y: number }?
		local r = rand or math.random
		local c = Data.MAP / 2
		local h = s.world.home
		local r0, r1 = 10 * Data.MAP_K, c - 6
		for _ = 1, 400 do
			local a = r() * math.pi * 2
			local d = math.sqrt(r0 * r0 + r() * (r1 * r1 - r0 * r0)) -- por área: o mapa todo com a mesma chance
			local x, y = math.floor(c + math.cos(a) * d + 0.5), math.floor(c + math.sin(a) * d + 0.5)
			if math.max(math.abs(x - h.x), math.abs(y - h.y)) >= 25 and G.relocateCheck(s, x, y) == nil then
				return { x = x, y = y }
			end
		end
		return nil
	end

	A.relocateRandom = function(s)
		local item = (s.items.tpr or 0) > 0
		if not item and s.gems < Data.ITEMS.tpr.price then
			return "Diamantes insuficientes"
		end
		if #s.marches > 0 then
			return "Espere todas as marchas voltarem"
		end
		local p = G.randomSpot(s)
		if not p then
			return "Nenhum lugar livre encontrado agora; tente de novo"
		end
		if item then
			s.items.tpr -= 1
		else
			s.gems -= Data.ITEMS.tpr.price -- sem o item, paga o preço dele em diamantes
		end
		s.world.home = p
		s.incoming = {}
		s.worldVer = (s.worldVer or 0) + 1
		G.emit(s, "🎲 Transferência aleatória: sua base foi para X " .. p.x .. " · Y " .. p.y .. "!", "good", nil, { t = "tp", x = p.x, y = p.y })
		return nil, { x = p.x, y = p.y }
	end

	-- "Usar" no inventário: a aleatória já sai na hora
	local baseUse = A.useItem
	A.useItem = function(s, a)
		if type(a) == "table" and a.item == "tpr" then
			if (s.items.tpr or 0) < 1 then
				return "Item insuficiente" -- pelo inventário só gasta o item, nunca diamantes
			end
			return A.relocateRandom(s)
		end
		return baseUse(s, a)
	end
end
