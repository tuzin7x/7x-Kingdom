-- 7x Kingdom — Jazidas de Diamantes (lógica pura): recursos raros no mapa-múndi a partir do QG 4.
-- Coletadas como os outros recursos (marcha de coleta), mas trazem Diamantes direto para o jogador.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	function G.gemNodes(s): number
		local n = 0
		for _, o in s.world.objs do
			if o.k == "node" and o.res == "gems" then
				n += 1
			end
		end
		return n
	end
	-- coloca uma jazida nova (mais perto da Capital = mais rica)
	function G.spawnGemNode(s): boolean
		local K = Data.MAP_K
		local p = G.randSpot(s, 7 * K, 30 * K)
		if not p then
			return false
		end
		local c = Data.MAP / 2
		local d = math.sqrt((p.x - c) ^ 2 + (p.y - c) ^ 2)
		local lvl = d < 14 * K and 3 or (d < 22 * K and 2 or 1)
		table.insert(s.world.objs, { id = s.seq, k = "node", res = "gems", lvl = lvl, x = p.x, y = p.y, amt = Data.gemNodeAmt(lvl), busy = 0 })
		s.seq += 1
		s.worldVer = (s.worldVer or 0) + 1
		return true
	end
	local baseTick = G.tick
	G.tick = function(s, ...)
		local r = baseTick(s, ...)
		if s.world and s.world.objs and G.castle(s) >= Data.GEM_NODE_HQ and G.gemNodes(s) < Data.GEM_NODES then
			local now = G.now()
			if (s.gemNext or 0) <= now then
				G.spawnGemNode(s)
				s.gemNext = now + Data.GEM_NODE_EVERY
			end
		end
		return r
	end
end
