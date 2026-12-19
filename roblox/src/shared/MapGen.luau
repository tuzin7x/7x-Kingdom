-- 7x Kingdom — gerador do terreno do mapa-múndi (determinístico pela semente: igual no servidor e no cliente)
-- 0 planície · 1 floresta · 2 colina · 3 lago · 4 montanha
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

local terrainCache = {}
local function sm(t: number): number
	return t * t * (3 - 2 * t)
end
-- ruído de valor suave: g células no mapa inteiro, k camadas independentes
local function valueNoise(r: () -> number, N: number, g: number, k: number): (number, number, number) -> number
	local pts = {}
	for i = 0, g + 1 do
		pts[i] = {}
		for j = 0, g + 1 do
			local cell = {}
			for c = 1, k do
				cell[c] = r()
			end
			pts[i][j] = cell
		end
	end
	return function(x: number, y: number, c: number): number
		local fx, fy = x / N * g, y / N * g
		local ix, iy = math.floor(fx), math.floor(fy)
		local tx, ty = sm(fx - ix), sm(fy - iy)
		local function v(a: number, b: number): number
			return pts[math.min(a, g)][math.min(b, g)][c]
		end
		return (v(ix, iy) * (1 - tx) + v(ix + 1, iy) * tx) * (1 - ty) + (v(ix, iy + 1) * (1 - tx) + v(ix + 1, iy + 1) * tx) * ty
	end
end

local function terrain(seed: number)
	if terrainCache[seed] then
		return terrainCache[seed]
	end
	local N, r = Data.MAP, U.rng(seed)
	-- duas escalas: formas grandes (lagos, matas, serras) e detalhe nas bordas (sem casas soltas pingadas)
	local big = valueNoise(r, N, 15, 2)
	local fine = valueNoise(r, N, 48, 2)
	local c = N / 2
	local grid = {}
	for y = 0, N - 1 do
		local row = {}
		for x = 0, N - 1 do
			local h = big(x, y, 1) * 0.8 + fine(x, y, 1) * 0.2
			local f = big(x, y, 2) * 0.8 + fine(x, y, 2) * 0.2
			-- costa recortada: perto da borda o continente afunda no mar (baías e cabos)
			local e = math.min(x, y, N - 1 - x, N - 1 - y)
			if e < 10 then
				h -= (10 - e) / 10 * (0.25 + fine(x, y, 2) * 0.5)
			end
			local t = 0
			if h < 0.24 then
				t = 3
			elseif h > 0.75 then
				t = 4
			elseif h > 0.64 then
				t = 2
			elseif f > 0.56 then
				t = 1
			end
			row[x] = { t = t, v = r() }
		end
		grid[y] = row
	end
	-- limpeza: lago de um quadrado só vira campo, ilhota perdida no lago vira água, pico sozinho vira colina
	local function count(x: number, y: number, t: number): number
		local n = 0
		for dy = -1, 1 do
			for dx = -1, 1 do
				local row = grid[y + dy]
				local cell = row and row[x + dx]
				if (dx ~= 0 or dy ~= 0) and (if cell then cell.t else 3) == t then
					n += 1
				end
			end
		end
		return n
	end
	for _ = 1, 2 do
		local change = {}
		for y = 0, N - 1 do
			for x = 0, N - 1 do
				local t = grid[y][x].t
				local w = count(x, y, 3)
				if t == 3 and w <= 2 then
					table.insert(change, { x, y, 0 })
				elseif t ~= 3 and w >= 6 then
					table.insert(change, { x, y, 3 })
				elseif t == 4 and count(x, y, 4) <= 1 then
					table.insert(change, { x, y, 2 })
				end
			end
		end
		for _, ch in change do
			grid[ch[2]][ch[1]].t = ch[3]
		end
	end
	-- campos abertos ao redor da Capital e dos Fortes
	for _, fo in Data.FORTS do
		local rr = fo.capital and 5 or 3
		for y = c + fo.dy - rr, c + fo.dy + rr do
			for x = c + fo.dx - rr, c + fo.dx + rr do
				local row = grid[y]
				if row and row[x] then
					row[x].t = 0
				end
			end
		end
	end
	terrainCache[seed] = grid
	return grid
end
return terrain
