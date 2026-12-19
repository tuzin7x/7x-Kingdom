-- 7x Kingdom — Emblemas do Roblox (lógica pura): quais metas o jogador já cumpriu. Quem entrega o
-- emblema de verdade (BadgeService) é o servidor (server/Badges.luau), só para IDs configurados.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local function hasLegend(s): boolean
		for _, h in s.heroes do
			local d = Data.heroById(h.id)
			if d and d.rarity >= 3 then
				return true
			end
		end
		return false
	end
	local CHECK = {
		start = function(s)
			return G.castle(s) >= 2
		end,
		hq5 = function(s)
			return G.castle(s) >= 5
		end,
		hq10 = function(s)
			return G.castle(s) >= 10
		end,
		hq15 = function(s)
			return G.castle(s) >= 15
		end,
		hq20 = function(s)
			return G.castle(s) >= 20
		end,
		hq25 = function(s)
			return G.castle(s) >= 25
		end,
		legend = hasLegend,
		ally = function(s)
			return G.realAlly(s)
		end,
		fort = function(s)
			return (s.stats.forts or 0) >= 1
		end,
		boss = function(s)
			return (s.stats.bossKills or 0) >= 1
		end,
		arena = function(s)
			return (s.stats.arenaWins or 0) >= 10
		end,
		camp = function(s)
			return (s.stats.camp or 0) >= 16
		end,
	}
	G.badgeCheck = CHECK

	-- a meta deste emblema está cumprida?
	function G.badgeMet(s, key: string): boolean
		local f = CHECK[key]
		return f ~= nil and f(s) == true
	end
	-- metas cumpridas cujo emblema ainda não foi entregue
	function G.badgesDue(s): { string }
		s.badges = s.badges or {}
		local out = {}
		for _, b in Data.BADGES do
			if not s.badges[b.key] and G.badgeMet(s, b.key) then
				table.insert(out, b.key)
			end
		end
		return out
	end
	-- o servidor entregou o emblema
	function G.badgeGot(s, key: string)
		s.badges = s.badges or {}
		if s.badges[key] then
			return
		end
		s.badges[key] = G.now()
		for _, b in Data.BADGES do
			if b.key == key then
				G.emit(s, "🏅 Emblema do Roblox: " .. b.ic .. " " .. b.name .. "!", "good")
			end
		end
	end
end
