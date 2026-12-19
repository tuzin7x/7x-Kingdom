-- 7x Kingdom — visitas a bases de outros jogadores (lógica pura, chamada pelo Game).
-- O cartão público de cada jogador leva um resumo da base (níveis dos prédios, nação, decorações
-- e mascote); quem visita monta um estado de mentira com isso e a base 3D é desenhada igual à dele.
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	-- resumo da base que vai no cartão público
	function G.baseLayout(s)
		local b = {}
		for _, sl in Data.SLOTS do
			local lv = G.lvl(s, sl.id)
			if lv > 0 then
				b[sl.id] = lv
			end
		end
		local mid = s.masc and s.masc.active or ""
		return {
			b = b,
			nat = s.nation or "",
			decor = U.copy(s.decor and s.decor.spots or {}),
			masc = mid,
			mlv = mid ~= "" and G.mascotLvl(s, mid) or 0,
			space = s.space and s.space.stage or 0,
		}
	end
	-- estado só para desenhar a base visitada (nunca é salvo nem mandado ao servidor)
	function G.visitState(o)
		local base = type(o.base) == "table" and o.base or { b = {} }
		local fs = G.newState(o.name, o.uid)
		local now = G.now()
		fs.b = {}
		for _, sl in Data.SLOTS do
			local lv = tonumber(base.b and base.b[sl.id]) or 0
			if lv > 0 then
				fs.b[sl.id] = { lvl = math.clamp(math.floor(lv), 1, 25), acc = 0, at = now }
			end
		end
		if type(base.nat) == "string" and Data.NATION_BY_ID[base.nat] then
			fs.nation = base.nat
		end
		if type(o.hero) == "table" and type(o.hero.id) == "string" and Data.heroById(o.hero.id) then
			fs.heroes = { { id = o.hero.id, lvl = o.hero.lvl or 1, stars = o.hero.stars or 0, skin = o.hero.skin or false, talents = {}, gear = {}, gearLv = {} } }
		end
		G.migrate(fs)
		if type(base.decor) == "table" then
			for k, id in base.decor do
				if type(k) == "string" and type(id) == "string" and Data.DECOR_BY_ID and Data.DECOR_BY_ID[id] then
					fs.decor.spots[k] = id
				end
			end
		end
		if type(base.masc) == "string" and Data.MASCOT_BY_ID[base.masc] then
			fs.masc.own[base.masc] = math.clamp(tonumber(base.mlv) or 1, 1, Data.MASCOT_MAX)
			fs.masc.active = base.masc
		end
		fs.space.stage = math.clamp(tonumber(base.space) or 0, 0, #Data.SPACE)
		fs.visit = true
		return fs
	end
end
