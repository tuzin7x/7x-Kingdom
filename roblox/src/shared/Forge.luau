-- 7x Kingdom — Forja de Campanha (lógica pura): peças de equipamento sobrando (que nenhum comandante
-- está usando) são desmontadas em Sucata; com Sucata, Aço e Ouro, a forja faz a peça exata que
-- faltar para fechar um conjunto. Inimigos derrotados no mapa às vezes deixam Sucata.
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local A = G.actions
	local emit = G.emit

	local function validPiece(setId, slotId): boolean
		if type(setId) ~= "string" or type(slotId) ~= "string" or not Data.SETS[setId] then
			return false
		end
		for _, sl in Data.GEAR_SLOTS do
			if sl.id == slotId then
				return true
			end
		end
		return false
	end
	function G.scrap(s): number
		return tonumber(s.scrap) or 0
	end
	-- peças sobrando no total (para o aviso da Central de Atividades)
	function G.forgeSpare(s): number
		local n = 0
		for _, setId in Data.SET_ORDER do
			for _, sl in Data.GEAR_SLOTS do
				n += math.max(0, G.gearFree(s, setId, sl.id))
			end
		end
		return n
	end
	function G.forgeCan(s): string?
		if G.castle(s) < Data.FORGE_HQ then
			return "A Forja de Campanha libera no QG " .. Data.FORGE_HQ
		end
		local c = Data.FORGE_COST
		if G.scrap(s) < c.scrap then
			return "Faltam " .. (c.scrap - G.scrap(s)) .. " de Sucata"
		end
		if (s.res.steel or 0) < c.steel then
			return "Falta Aço"
		end
		if (s.res.gold or 0) < c.gold then
			return "Falta Ouro"
		end
		return nil
	end

	-- desmonta peças sobrando (n de uma vez)
	A.forgeSalvage = function(s, a)
		if G.castle(s) < Data.FORGE_HQ then
			return "A Forja de Campanha libera no QG " .. Data.FORGE_HQ
		end
		if not validPiece(a.set, a.slot) then
			return "Inválido"
		end
		local n = math.floor(tonumber(a.n) or 1)
		if n < 1 or n > 99 then
			return "Inválido"
		end
		local free = G.gearFree(s, a.set, a.slot)
		if free < n then
			return free > 0 and ("Só " .. free .. " peça(s) sobrando") or "Esta peça está em uso ou você não tem"
		end
		local key = a.set .. ":" .. a.slot
		s.gear[key] -= n
		if s.gear[key] <= 0 then
			s.gear[key] = nil
		end
		local got = n * Data.FORGE_SALVAGE
		s.scrap = G.scrap(s) + got
		emit(s, "🔧 " .. n .. "× " .. Data.gearName(a.set, a.slot) .. " desmontada: +" .. got .. " de Sucata", "good")
		return nil, { scrap = got }
	end
	-- forja a peça escolhida
	A.forgeMake = function(s, a)
		if not validPiece(a.set, a.slot) then
			return "Inválido"
		end
		local err = G.forgeCan(s)
		if err then
			return err
		end
		local c = Data.FORGE_COST
		s.scrap = G.scrap(s) - c.scrap
		s.res.steel -= c.steel
		s.res.gold -= c.gold
		local key = a.set .. ":" .. a.slot
		s.gear[key] = (s.gear[key] or 0) + 1
		s.stats.forged = (s.stats.forged or 0) + 1
		emit(s, "⚒️ Forjado: " .. Data.gearName(a.set, a.slot) .. "!", "good", nil, { t = "forge", set = a.set, slot = a.slot })
		return nil, { key = key }
	end

	-- inimigos derrotados deixam Sucata às vezes
	local baseTrack = G.track
	G.track = function(s, key: string, n: number?)
		baseTrack(s, key, n)
		if key == "kill" and G.castle(s) >= Data.FORGE_HQ and math.random() < Data.FORGE_KILL_CHANCE then
			local got = math.random(Data.FORGE_KILL[1], Data.FORGE_KILL[2])
			s.scrap = G.scrap(s) + got
			emit(s, "🔧 Os sapadores recolheram " .. got .. " de Sucata do campo de batalha.", "info")
		end
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= Data.FORGE_HQ
		local spare = G.forgeSpare(s)
		local can = G.forgeCan(s) == nil
		local text = string.format("Sucata: %s · peças sobrando: %d", U.fmt(G.scrap(s)), spare)
		if can then
			text ..= " · dá para forjar!"
		end
		table.insert(list, { id = "forge", ic = "⚒️", name = "Forja de Campanha", hq = Data.FORGE_HQ, open = open, ready = open and can, text = text })
		return list
	end
end
