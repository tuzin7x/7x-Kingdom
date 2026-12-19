-- 7x Kingdom — Território da Aliança (lógica pura): oficiais fincam bandeiras no mapa-múndi; cada
-- bandeira cobre um raio de quadrados. Quem tem a base dentro do território da própria aliança
-- ganha bônus de coleta e de defesa. Bandeiras de alianças diferentes não se sobrepõem, cada uma
-- dura alguns dias (renove fincando de novo) e o número delas cresce com os membros.
-- Quem guarda o registro global e confere o cargo é o servidor (server/Flags.luau).
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

return function(G: any)
	local function dist2(ax, ay, bx, by): number
		return (ax - bx) ^ 2 + (ay - by) ^ 2
	end
	local function live(f, now: number): boolean
		return type(f) == "table" and (f.exp or 0) > now
	end

	-- o servidor coloca no estado a lista pública de bandeiras (não é salva)
	function G.setFlags(s, list)
		s._flags = type(list) == "table" and list or {}
	end
	function G.flagList(s)
		local out = {}
		local now = G.now()
		for _, f in s._flags or {} do
			if live(f, now) then
				table.insert(out, f)
			end
		end
		return out
	end
	-- bandeira cujo território cobre o quadrado (a mais próxima)
	function G.flagAt(s, x: number, y: number)
		local best, bd = nil, math.huge
		for _, f in G.flagList(s) do
			local d = dist2(x, y, f.x, f.y)
			if d <= Data.FLAG_R * Data.FLAG_R and d < bd then
				best, bd = f, d
			end
		end
		return best
	end
	-- a base está no território da própria aliança?
	function G.inTerritory(s): boolean
		local tag = s.alliance
		if not tag or tag == "" or not G.realAlly(s) then
			return false
		end
		local f = G.flagAt(s, s.world.home.x, s.world.home.y)
		return f ~= nil and f.tag == tag
	end
	local baseTerr = G.terr
	G.terr = function(s, key: string): number
		local v = baseTerr(s, key)
		if Data.FLAG_BUFF[key] and G.inTerritory(s) then
			v += Data.FLAG_BUFF[key]
		end
		return v
	end

	-- confere uma bandeira nova contra o registro (list = bandeiras de todo o reino)
	function G.flagCheck(list, tag: string, x: number, y: number, members: number, seed: number, now: number): string?
		if type(x) ~= "number" or type(y) ~= "number" or x ~= math.floor(x) or y ~= math.floor(y) then
			return "Lugar inválido"
		end
		if x < 1 or y < 1 or x > Data.MAP or y > Data.MAP or not G.walkable(seed, x, y) then
			return "Não dá para fincar a bandeira aqui (água, montanha ou fora do mapa)"
		end
		local mine = 0
		for _, f in list do
			if live(f, now) then
				local d = dist2(x, y, f.x, f.y)
				if f.tag == tag then
					mine += 1
					if d < Data.FLAG_R * Data.FLAG_R then
						return "Muito perto de outra bandeira sua: espalhe o território"
					end
				elseif d <= (2 * Data.FLAG_R) ^ 2 then
					return "Este lugar encosta no território de [" .. tostring(f.tag) .. "]"
				end
			end
		end
		if mine >= Data.flagMax(members) then
			return "Sua aliança já tem " .. mine .. " bandeiras (mais membros liberam mais)"
		end
		return nil
	end
	-- registro novo: sem as vencidas, com a bandeira nova
	function G.flagAdd(list, f, now: number)
		local out = {}
		for _, x in list do
			if live(x, now) then
				table.insert(out, x)
			end
		end
		table.insert(out, f)
		return out
	end
	function G.flagRemove(list, id: string, tag: string, now: number): (string?, any)
		local out, found = {}, false
		for _, x in list do
			if x.id == id then
				if x.tag ~= tag then
					return "Esta bandeira é de outra aliança"
				end
				found = true
			elseif live(x, now) then
				table.insert(out, x)
			end
		end
		if not found then
			return "Bandeira não encontrada"
		end
		return nil, out
	end

	-- quem finca paga o material
	function G.flagPay(s): string?
		if G.castle(s) < Data.FLAG_HQ then
			return "Bandeiras de território liberam no QG " .. Data.FLAG_HQ
		end
		for r, v in Data.FLAG_COST do
			if (s.res[r] or 0) < v then
				return "Faltam recursos: " .. U.fmt(v) .. " de " .. Data.RES_NAME[r]
			end
		end
		for r, v in Data.FLAG_COST do
			s.res[r] -= v
		end
		return nil
	end
	function G.flagRefund(s)
		for r, v in Data.FLAG_COST do
			s.res[r] = (s.res[r] or 0) + v
		end
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local inside = G.inTerritory(s)
		local mine = 0
		for _, f in G.flagList(s) do
			if f.tag == s.alliance then
				mine += 1
			end
		end
		local text = inside and string.format("Sua base está no território da aliança: +%d%% coleta, +%d%% defesa", math.floor(Data.FLAG_BUFF.gather * 100 + 0.5), math.floor(Data.FLAG_BUFF.def * 100 + 0.5))
			or (mine > 0 and ("Sua aliança tem " .. mine .. " bandeira(s); a sua base está fora do território") or "Oficiais fincam bandeiras pelo mapa-múndi (toque num lugar vazio)")
		table.insert(list, { id = "flags", ic = "🚩", name = "Território da Aliança", hq = Data.FLAG_HQ, open = G.castle(s) >= Data.FLAG_HQ, ready = false, text = text })
		return list
	end
end
