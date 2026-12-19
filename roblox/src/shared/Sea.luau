-- 7x Kingdom — Caça aos Submarinos (lógica pura): a frota inimiga fica escondida num quadriculado de mar
-- 8×8. O cliente só vê s.sea.grid (uma letra por casa); onde estão os navios fica em s._sea, que o
-- servidor não manda ao cliente. Cada tiro é conferido aqui, no servidor.
-- grid: "." ainda não atirou · "o" água · "x" casco atingido · "#" navio afundado · "s" navio que escapou
-- _sea: "0" mar · "1".."5" número do navio da frota (SD.SEA_FLEET)
local U = if script then require(script.Parent.Util) else require("./Util")
local SD = if script then require(script.Parent.SeaData) else require("./SeaData")

return function(G: any)
	local A = G.actions
	local emit = G.emit
	G.SeaData = SD
	local W, H = SD.SEA_W, SD.SEA_H
	local CELLS = W * H

	local function at(str: string, i: number): string
		return string.sub(str, i, i)
	end
	local function st(s)
		local d = s.sea
		if type(d) ~= "table" then
			d = { day = 0, n = 0, state = "idle", grid = "", shots = 0, sunk = 0, best = 0, hits = 0 }
			s.sea = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.n = day, 0
		end
		return d
	end
	G.seaState = st

	function G.seaLeft(s): number
		return math.max(0, SD.SEA_DAY - st(s).n)
	end
	function G.seaReady(s): number
		if G.castle(s) < SD.SEA_HQ then
			return 0
		end
		return (st(s).state == "play" or G.seaLeft(s) > 0) and 1 or 0
	end
	function G.seaShotsLeft(s): number
		return math.max(0, SD.SEA_SHOTS - (st(s).shots or 0))
	end

	-- espalha a frota sem sobrepor nem encostar (nem na diagonal); se não couber, aceita encostar
	function G.seaLay(rnd: (() -> number)?): string
		local r = rnd or math.random
		for attempt = 1, 400 do
			local loose = attempt > 300
			local cells = table.create(CELLS, 0)
			local ok = true
			for idx, ship in SD.SEA_FLEET do
				local placed = false
				for _ = 1, 200 do
					local horiz = r() < 0.5
					local x = math.floor(r() * (horiz and (W - ship.len + 1) or W))
					local y = math.floor(r() * (horiz and H or (H - ship.len + 1)))
					local free = true
					for k = 0, ship.len - 1 do
						local cx, cy = x + (horiz and k or 0), y + (horiz and 0 or k)
						for dy = (loose and 0 or -1), (loose and 0 or 1) do
							for dx = (loose and 0 or -1), (loose and 0 or 1) do
								local nx, ny = cx + dx, cy + dy
								if nx >= 0 and nx < W and ny >= 0 and ny < H and cells[ny * W + nx + 1] ~= 0 then
									free = false
								end
							end
						end
					end
					if free then
						for k = 0, ship.len - 1 do
							local cx, cy = x + (horiz and k or 0), y + (horiz and 0 or k)
							cells[cy * W + cx + 1] = idx
						end
						placed = true
						break
					end
				end
				if not placed then
					ok = false
					break
				end
			end
			if ok then
				local out = table.create(CELLS, "0")
				for i = 1, CELLS do
					out[i] = tostring(cells[i])
				end
				return table.concat(out)
			end
		end
		error("frota não coube no mar")
	end

	-- casas de um navio
	function G.seaShip(hidden: string, idx: number): { number }
		local out = {}
		local ch = tostring(idx)
		for i = 1, #hidden do
			if at(hidden, i) == ch then
				table.insert(out, i)
			end
		end
		return out
	end

	A.seaNew = function(s)
		if G.castle(s) < SD.SEA_HQ then
			return "A Caça aos Submarinos libera no QG " .. SD.SEA_HQ
		end
		local d = st(s)
		if d.state == "play" then
			return nil, { resumed = true, grid = d.grid, shots = d.shots, sunk = d.sunk }
		end
		if G.seaLeft(s) <= 0 then
			return "As caçadas de hoje acabaram. Volte amanhã!"
		end
		d.n += 1
		d.state = "play"
		d.grid = string.rep(".", CELLS)
		d.shots, d.sunk, d.hits = 0, 0, 0
		s._sea = G.seaLay()
		G.track(s, "mini")
		return nil, { resumed = false, grid = d.grid, shots = 0, sunk = 0 }
	end

	A.seaFire = function(s, a)
		local d = st(s)
		if d.state ~= "play" or type(s._sea) ~= "string" or #s._sea ~= CELLS then
			return "Nenhuma caçada em andamento"
		end
		local i = tonumber(a.i)
		if not i or i ~= math.floor(i) or i < 1 or i > CELLS then
			return "Inválido"
		end
		if at(d.grid, i) ~= "." then
			return "Você já atirou nessa casa"
		end
		local hidden: string = s._sea
		d.shots += 1
		local ship = tonumber(at(hidden, i)) or 0
		local res: any = { i = i, hit = ship > 0 }
		local rew: any = {}
		local function mark(j: number, c: string)
			d.grid = string.sub(d.grid, 1, j - 1) .. c .. string.sub(d.grid, j + 1)
		end
		if ship > 0 then
			mark(i, "x")
			d.hits += 1
			rew.gold = SD.SEA_GOLD * math.max(1, G.castle(s))
			-- afundou? todas as casas do navio atingidas
			local cells = G.seaShip(hidden, ship)
			local all = true
			for _, j in cells do
				if at(d.grid, j) == "." then
					all = false
				end
			end
			if all then
				for _, j in cells do
					mark(j, "#")
				end
				d.sunk += 1
				s.stats.seaSunk = (s.stats.seaSunk or 0) + 1
				rew.gems = SD.SEA_SINK_GEMS
				res.sunk = ship
				res.cells = cells
				res.name = SD.SEA_FLEET[ship].name
			end
		else
			mark(i, "o")
		end
		-- fim da caçada: frota afundada ou munição acabou
		if d.sunk >= #SD.SEA_FLEET then
			d.state = "won"
			rew.gems = (rew.gems or 0) + SD.SEA_WIN_GEMS
			res.over = "won"
		elseif d.shots >= SD.SEA_SHOTS then
			d.state = "lost"
			res.over = "lost"
			local left = {}
			for j = 1, CELLS do
				if at(hidden, j) ~= "0" and at(d.grid, j) == "." then
					mark(j, "s")
					table.insert(left, j)
				end
			end
			res.left = left
		end
		if res.over then
			d.best = math.max(d.best or 0, d.sunk)
			s._sea = ""
		end
		G.give(s, rew)
		res.rew = rew
		res.grid = d.grid
		if res.over == "won" then
			emit(s, string.format("🌊 Frota inimiga inteira afundada com %d tiros! +%s 🪙 +%d 💎", d.shots, U.fmt(rew.gold or 0), rew.gems or 0), "good", "win", { t = "sea", over = "won" })
		elseif res.over == "lost" then
			emit(s, string.format("🌊 A munição acabou: %d de %d navios afundados.", d.sunk, #SD.SEA_FLEET), "info", nil, { t = "sea", over = "lost" })
		elseif res.sunk then
			emit(s, "💥 " .. res.name .. " afundado! +" .. SD.SEA_SINK_GEMS .. " 💎", "good")
		end
		return nil, res
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= SD.SEA_HQ
		local d = st(s)
		local text
		if d.state == "play" then
			text = string.format("Caçada em andamento: %d/%d navios", d.sunk, #SD.SEA_FLEET)
		else
			text = G.seaLeft(s) .. " caçada(s) hoje"
		end
		table.insert(list, { id = "sea", ic = "🌊", name = "Caça aos Submarinos", hq = SD.SEA_HQ, open = open, ready = open and G.seaReady(s) > 0, text = text })
		return list
	end
end
