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
			row[x] = { t = t, v = r(), h = h }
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
	-- rios: dos lagos grandes do interior descem pelo terreno mais baixo até o mar ou outro lago
	local function nearFort(x: number, y: number): boolean
		for _, fo in Data.FORTS do
			local rr = (fo.capital and 5 or 3) + 3
			if math.abs(x - (c + fo.dx)) <= rr and math.abs(y - (c + fo.dy)) <= rr then
				return true
			end
		end
		return false
	end
	local lakeId: { [number]: number } = {}
	local lakes = {}
	for y = 0, N - 1 do
		for x = 0, N - 1 do
			if grid[y][x].t == 3 and not lakeId[y * N + x] then
				-- inunda o lago inteiro para saber o tamanho e se encosta na borda (mar)
				local id = #lakes + 1
				local stack, cells, sea = { { x, y } }, {}, false
				lakeId[y * N + x] = id
				while #stack > 0 do
					local q = table.remove(stack)
					table.insert(cells, q)
					if q[1] <= 1 or q[2] <= 1 or q[1] >= N - 2 or q[2] >= N - 2 then
						sea = true
					end
					for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
						local nx, ny = q[1] + d[1], q[2] + d[2]
						local row = grid[ny]
						if row and row[nx] and row[nx].t == 3 and not lakeId[ny * N + nx] then
							lakeId[ny * N + nx] = id
							table.insert(stack, { nx, ny })
						end
					end
				end
				table.insert(lakes, { id = id, cells = cells, sea = sea })
			end
		end
	end
	table.sort(lakes, function(a, b)
		return #a.cells > #b.cells
	end)
	local rivers = 0
	for _, lk in lakes do
		if rivers >= 6 or #lk.cells < 30 then
			break
		end
		if not lk.sea then
			-- sai pela beira do lago mais perto da borda do mapa
			local best, bd = lk.cells[1], math.huge
			for _, q in lk.cells do
				local e = math.min(q[1], q[2], N - 1 - q[1], N - 1 - q[2])
				if e < bd then
					best, bd = q, e
				end
			end
			local x, y = best[1], best[2]
			local tx = if math.min(x, N - 1 - x) < math.min(y, N - 1 - y) then (if x < N / 2 then -1 else 1) else 0
			local ty = if tx == 0 then (if y < N / 2 then -1 else 1) else 0
			local path = {}
			local ok = false
			for _ = 1, N do
				-- passo para a frente ou para o lado, pelo chão mais baixo (com um pouco de sorte: o rio serpenteia)
				local cand = { { x + tx, y + ty, 0 }, { x + ty, y + tx, 0.06 }, { x - ty, y - tx, 0.06 } }
				local pick, ps = nil, math.huge
				for _, cd in cand do
					local row = grid[cd[2]]
					local cell = row and row[cd[1]]
					if cell and not nearFort(cd[1], cd[2]) and cell.t ~= 4 then
						local sc = cell.h + cd[3] + r() * 0.12
						if sc < ps then
							pick, ps = cd, sc
						end
					end
				end
				if not pick then
					break
				end
				x, y = pick[1], pick[2]
				local cell = grid[y][x]
				if cell.t == 3 and lakeId[y * N + x] ~= lk.id then
					ok = true
					break
				end
				if cell.t ~= 3 then
					table.insert(path, cell)
				end
				if x <= 0 or y <= 0 or x >= N - 1 or y >= N - 1 then
					ok = true
					break
				end
			end
			if ok and #path >= 6 then
				for _, cell in path do
					cell.t = 3
				end
				rivers += 1
			end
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
