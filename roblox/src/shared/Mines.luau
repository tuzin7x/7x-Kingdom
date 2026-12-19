-- 7x Kingdom — Sapadores (lógica pura): campo minado diário.
-- O cliente só vê s.mines.grid (uma letra por casa). As minas ficam em s._mines, que o servidor
-- não manda para o cliente: cada passo é conferido aqui, no servidor.
-- grid: "." fechada · "0"–"8" aberta (minas em volta) · "*" mina (no fim) · "X" mina que explodiu
local Data = if script then require(script.Parent.Data) else require("./Data")

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local W, H, N = Data.MINES_W, Data.MINES_H, Data.MINES_N
	local CELLS = W * H

	local function today(s)
		local d = G.dayNum()
		if s.mines.day ~= d then
			s.mines.day = d
			s.mines.n = 0
		end
	end
	local function neighbors(i: number): { number }
		local x, y = (i - 1) % W, (i - 1) // W
		local out = {}
		for dy = -1, 1 do
			for dx = -1, 1 do
				local nx, ny = x + dx, y + dy
				if (dx ~= 0 or dy ~= 0) and nx >= 0 and nx < W and ny >= 0 and ny < H then
					table.insert(out, ny * W + nx + 1)
				end
			end
		end
		return out
	end
	G.minesNeighbors = neighbors
	local function at(str: string, i: number): string
		return string.sub(str, i, i)
	end
	local function set(str: string, i: number, c: string): string
		return string.sub(str, 1, i - 1) .. c .. string.sub(str, i + 1)
	end

	-- campos que ainda dá para abrir hoje
	function G.minesLeft(s): number
		if s.mines.day ~= G.dayNum() then
			return Data.MINES_DAY
		end
		return math.max(0, Data.MINES_DAY - s.mines.n)
	end
	function G.minesReady(s): number
		if G.castle(s) < Data.MINES_HQ then
			return 0
		end
		return (s.mines.state == "play" or G.minesLeft(s) > 0) and 1 or 0
	end
	function G.minesCleared(s): number
		local n = 0
		for i = 1, #s.mines.grid do
			local c = at(s.mines.grid, i)
			if c >= "0" and c <= "8" then
				n += 1
			end
		end
		return n
	end
	function G.minesGold(s, cleared: number): number
		return cleared * Data.MINES_GOLD * math.max(1, G.castle(s))
	end
	-- sorteio das minas, longe do primeiro passo (a casa e as vizinhas ficam livres)
	function G.minesLay(first: number, rnd: (() -> number)?): string
		local r = rnd or math.random
		local free = { [first] = true }
		for _, j in neighbors(first) do
			free[j] = true
		end
		local pool = {}
		for i = 1, CELLS do
			if not free[i] then
				table.insert(pool, i)
			end
		end
		local mine = {}
		for _ = 1, math.min(N, #pool) do
			local k = math.floor(r() * #pool) + 1
			mine[pool[k]] = true
			table.remove(pool, k)
		end
		local out = table.create(CELLS, "0")
		for i = 1, CELLS do
			out[i] = mine[i] and "1" or "0"
		end
		return table.concat(out)
	end
	local function count(mines: string, i: number): number
		local n = 0
		for _, j in neighbors(i) do
			if at(mines, j) == "1" then
				n += 1
			end
		end
		return n
	end
	-- mostra as minas no fim do campo
	local function reveal(s, boom: number?)
		local g = s.mines.grid
		for i = 1, CELLS do
			if at(s._mines, i) == "1" then
				g = set(g, i, i == boom and "X" or "*")
			end
		end
		s.mines.grid = g
	end
	local function finish(s, state: string, rew)
		s.mines.state = state
		s._mines = ""
		if rew.gold and rew.gold > 0 or rew.gems then
			G.give(s, rew)
		end
	end

	A.minesNew = function(s)
		if G.castle(s) < Data.MINES_HQ then
			return "Os Sapadores abrem no QG nível " .. Data.MINES_HQ
		end
		today(s)
		if s.mines.state == "play" then
			return "Termine o campo que já está aberto"
		end
		if s.mines.n >= Data.MINES_DAY then
			return "Os sapadores voltam amanhã"
		end
		s.mines.n += 1
		s.mines.state = "play"
		s.mines.grid = string.rep(".", CELLS)
		s._mines = ""
		return nil, {}
	end

	A.minesOpen = function(s, a)
		if s.mines.state ~= "play" then
			return "Nenhum campo aberto"
		end
		local i: number = tonumber(a and type(a.i) == "number" and a.i) or 0
		if i ~= math.floor(i) or i < 1 or i > CELLS then
			return "Casa inválida"
		end
		if at(s.mines.grid, i) ~= "." then
			return nil, { same = true }
		end
		if type(s._mines) ~= "string" or #s._mines ~= CELLS then
			s._mines = G.minesLay(i)
		end
		if at(s._mines, i) == "1" then
			local cleared = G.minesCleared(s)
			local rew = { gold = math.floor(G.minesGold(s, cleared) / 2) }
			reveal(s, i)
			finish(s, "boom", rew)
			emit(s, "💥 Uma mina explodiu! Os sapadores recuam com " .. cleared .. " casa(s) limpa(s)", "bad", nil, { t = "mine", boom = true })
			return nil, { boom = true, rew = rew }
		end
		-- abre a casa; se não há minas em volta, abre as vizinhas também
		local g = s.mines.grid
		local stack = { i }
		while #stack > 0 do
			local j = table.remove(stack) :: number
			if at(g, j) == "." then
				local c = count(s._mines, j)
				g = set(g, j, tostring(c))
				if c == 0 then
					for _, k in neighbors(j) do
						if at(g, k) == "." then
							table.insert(stack, k)
						end
					end
				end
			end
		end
		s.mines.grid = g
		local cleared = G.minesCleared(s)
		if cleared >= CELLS - N then
			local rew = { gold = G.minesGold(s, cleared), gems = Data.MINES_WIN_GEMS }
			reveal(s, nil)
			finish(s, "win", rew)
			s.mines.won += 1
			s.stats.minesWon = (s.stats.minesWon or 0) + 1
			emit(s, "🎖️ Campo minado limpo! Caminho aberto para os tanques", "good", "win", { t = "mine", win = true })
			return nil, { win = true, rew = rew }
		end
		return nil, {}
	end

	-- recuar com o ouro das casas limpas (sem os diamantes)
	A.minesStop = function(s)
		if s.mines.state ~= "play" then
			return "Nenhum campo aberto"
		end
		local cleared = G.minesCleared(s)
		local rew = { gold = G.minesGold(s, cleared) }
		reveal(s, nil)
		finish(s, "stop", rew)
		return nil, { rew = rew }
	end

	local baseAway = G.awayList
	G.awayList = function(s)
		local out = baseAway(s)
		if G.castle(s) >= Data.MINES_HQ and s.mines.state ~= "play" and G.minesLeft(s) > 0 then
			table.insert(out, { ic = "💣", text = "Campo minado novo para os Sapadores", go = "quests", tab = "mines" })
		end
		return out
	end
end
