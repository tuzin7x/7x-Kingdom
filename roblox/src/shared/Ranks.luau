-- 7x Kingdom — Ranking de Alianças (lógica pura): soma o poder dos membros de cada aliança que
-- aparecem no ranking de comandantes (top 100 de todos os servidores). Quem está sem aliança não
-- conta. Desempate: mais membros no ranking, depois a sigla.
return function(G: any)
	function G.allyRank(list): { { tag: string, power: number, n: number, best: string } }
		local by: { [string]: any } = {}
		local out = {}
		if type(list) ~= "table" then
			return out
		end
		for _, e in list do
			local tag = type(e) == "table" and e.tag
			if type(tag) == "string" and tag ~= "" then
				local a = by[tag]
				if not a then
					a = { tag = tag, power = 0, n = 0, best = tostring(e.name or "?"), top = 0 }
					by[tag] = a
					table.insert(out, a)
				end
				local p = tonumber(e.power) or 0
				a.power += p
				a.n += 1
				if p > a.top then
					a.top, a.best = p, tostring(e.name or "?")
				end
			end
		end
		table.sort(out, function(x, y)
			if x.power ~= y.power then
				return x.power > y.power
			end
			if x.n ~= y.n then
				return x.n > y.n
			end
			return x.tag < y.tag
		end)
		return out
	end
end
