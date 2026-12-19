-- 7x Kingdom — Comandante da Guarnição (lógica pura): o jogador escolhe quem defende a base
-- contra as nações rivais e contra ataques de outros jogadores. Sem escolha (ou com o escolhido
-- fora numa marcha), defende o comandante livre mais forte.
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	local function strength(h): number
		return h.lvl * (h.stars + 1)
	end
	function G.guardHero(s)
		local g = s.guard
		if type(g) == "string" then
			local hd = G.heroData(s, g)
			if hd and not G.heroBusy(s, g) then
				return hd
			end
		end
		local best = nil
		for _, h in s.heroes do
			if not G.heroBusy(s, h.id) and (not best or strength(h) > strength(best)) then
				best = h
			end
		end
		return best
	end
	-- o escolhido está fora (marcha/guarnição de Forte)? a base fica com o substituto
	function G.guardAway(s): boolean
		local g = s.guard
		return type(g) == "string" and G.heroData(s, g) ~= nil and G.heroBusy(s, g)
	end

	A.setGuard = function(s, a)
		local id = a and a.hero
		if id == nil or id == false or id == "" then
			s.guard = nil
			emit(s, "Defesa da base no automático: defende o comandante livre mais forte.")
			return
		end
		if type(id) ~= "string" or not G.heroData(s, id) then
			return "Você não tem este comandante"
		end
		if s.guard == id then
			return Data.heroById(id).name .. " já defende a sua base"
		end
		s.guard = id
		emit(s, "🛡️ " .. Data.heroById(id).name .. " agora comanda a guarnição da base.", "good")
		return nil, { hero = id }
	end
end
