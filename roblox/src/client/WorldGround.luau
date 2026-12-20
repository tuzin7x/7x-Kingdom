-- 7x Kingdom — chão vivo das planícies do mapa-múndi: manchas de grama em tons diferentes, clareiras
-- de terra, cascalho, prados claros e campos de flores; estradinhas de terra sinuosas ligando cada
-- vilarejo às estradas dos Fortes e da Capital (com marcos de pedra, postes e placas); rebanhos
-- pastando, espantalhos, carroças paradas e juncos, pedras e vitórias-régias nas margens dos lagos.
-- As manchas do chão e as estradinhas são feitas no terreno (não custam peça); o resto são poucas
-- peças pequenas, sem sombra e sem receber toques (o toque passa para o chão do mapa).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local U = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local M = Enum.Material
local WG = {}
-- prado de grama clara: um material do terreno que o mapa não usa, pintado de verde-claro
-- (a neve do Weather também cobre ele)
local MEADOW = M.Concrete
WG.MEADOW_COLOR = "#9cba55"
pcall(function()
	(workspace:WaitForChild("Terrain") :: Terrain):SetMaterialColor(MEADOW, Color3.fromHex(WG.MEADOW_COLOR))
end)

export type Net = {
	road: { [number]: boolean }, -- quadrados das estradas grandes
	path: { [number]: boolean }, -- quadrados das estradinhas dos vilarejos
	obj: { [number]: boolean }, -- quadrados com objetos do jogo (antes do cenário)
	lines: { { pts: { Vector3 }, vil: any } },
}

-- ---------- ruído (determinístico, só para o desenho) ----------
local function hash(x: number, y: number, s: number): number
	local n = math.sin(x * 12.9898 + y * 78.233 + s * 37.719) * 43758.5453
	return n - math.floor(n)
end
-- ruído de valor suave: manchas grandes e redondas, sem salpicar
local function noise(x: number, y: number, s: number): number
	local ix, iy = math.floor(x), math.floor(y)
	local fx, fy = x - ix, y - iy
	fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
	local a, b = hash(ix, iy, s), hash(ix + 1, iy, s)
	local c, d = hash(ix, iy + 1, s), hash(ix + 1, iy + 1, s)
	return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy
end

-- peça de enfeite: sem sombra e fora dos toques
local function nq(p: BasePart): BasePart
	p.CastShadow = false
	p.CanQuery = false
	return p
end

-- ---------- peças prontas ----------
-- espantalho no meio da roça: estaca, braços abertos, camisa, cabeça de saco e chapéu de palha
local SHIRTS = { "#b8433a", "#3f6ea8", "#6b8a3a", "#c9862e" }
function WG.scarecrow(m: Instance, x: number, z: number, rot: number, k: number): { BasePart }
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rot, 0)
	local out = {
		nq(B.cyl(m, 0.28, 3.1, x, 0, z, "#6b4a2a", M.Wood)),
		nq(B.part(m, Vector3.new(2.7, 0.22, 0.22), cf * CFrame.new(0, 2.35, 0), "#6b4a2a", M.Wood)),
		nq(B.part(m, Vector3.new(1.05, 1.1, 0.5), cf * CFrame.new(0, 2.05, 0), SHIRTS[k % #SHIRTS + 1], M.Fabric)),
		nq(B.ball(m, 0.9, x, 3.05, z, "#e0c98e", M.Fabric)),
		nq(B.cyl(m, 1.5, 0.12, x, 3.38, z, "#d9b45a", M.Fabric)),
		nq(B.cyl(m, 0.78, 0.5, x, 3.45, z, "#c99f45", M.Fabric)),
	}
	return out
end

-- carroça parada: caixa de tábuas, duas rodas, varais apoiados no chão e a carga (feno ou barris)
function WG.cart(m: Instance, x: number, z: number, rot: number, k: number): Model
	local cm = Instance.new("Model")
	cm.Name = "Carroca"
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rot, 0)
	nq(B.part(cm, Vector3.new(1.6, 0.4, 2.5), cf * CFrame.new(0, 0.95, 0.2), "#8a5a36", M.WoodPlanks))
	for _, sx in { -1, 1 } do
		nq(B.part(cm, Vector3.new(0.22, 1.35, 1.35), cf * CFrame.new(sx * 0.92, 0.68, 0.4), "#5a3d24", M.Wood, Enum.PartType.Cylinder))
		nq(B.part(cm, Vector3.new(0.14, 0.14, 2.3), cf * CFrame.new(sx * 0.5, 0.55, -1.95) * CFrame.Angles(-0.36, 0, 0), "#6b4a2a", M.Wood))
	end
	if k % 2 == 0 then
		nq(B.part(cm, Vector3.new(1.45, 0.85, 2.1), cf * CFrame.new(0, 1.55, 0.25), "#d9b85a", M.Grass))
	else
		nq(B.part(cm, Vector3.new(0.9, 0.75, 0.75), cf * CFrame.new(-0.35, 1.5, 0.8), "#7a5232", M.Wood, Enum.PartType.Cylinder))
		nq(B.part(cm, Vector3.new(0.6, 0.55, 0.85), cf * CFrame.new(0.3, 1.45, -0.3), "#4a6f8a", M.Fabric))
	end
	cm.Parent = m
	return cm
end

-- placa de madeira com duas setas (na saída de cada vilarejo e no cruzamento com a estrada)
local function signpost(m: Instance, x: number, z: number, dir: number, y0: number)
	local sm = Instance.new("Model")
	sm.Name = "Placa"
	nq(B.box(sm, 0.32, 3, 0.32, x, y0, z, "#6b4a2a", M.Wood))
	nq(B.part(sm, Vector3.new(0.12, 0.55, 2.1), CFrame.new(x, y0 + 2.55, z) * CFrame.Angles(0, dir, 0) * CFrame.new(0, 0, -0.75), "#c89a5a", M.WoodPlanks))
	nq(B.part(sm, Vector3.new(0.12, 0.5, 1.8), CFrame.new(x, y0 + 1.9, z) * CFrame.Angles(0, dir + 2.3, 0) * CFrame.new(0, 0, -0.65), "#b5864a", M.WoodPlanks))
	sm.Parent = m
end

-- marco de estrada: pedra branca com o topo vermelho (os marcos de quilômetro das estradas antigas)
local function milestone(m: Instance, x: number, z: number, rot: number, y0: number)
	local cf = CFrame.new(x, y0, z) * CFrame.Angles(0, rot, 0)
	nq(B.part(m, Vector3.new(0.85, 1.1, 0.5), cf * CFrame.new(0, 0.55, 0), "#e9e3d2", M.Rock))
	nq(B.part(m, Vector3.new(0.5, 0.85, 0.85), cf * CFrame.new(0, 1.1, 0) * CFrame.Angles(0, math.pi / 2, 0), "#c0392b", M.SmoothPlastic, Enum.PartType.Cylinder))
end

-- poste de madeira com uma tabuleta
local function post(m: Instance, x: number, z: number, rot: number, y0: number)
	nq(B.box(m, 0.3, 2.3, 0.3, x, y0, z, "#6b4a2a", M.Wood))
	nq(B.box(m, 0.9, 0.45, 0.1, x, y0 + 1.6, z, "#c89a5a", M.WoodPlanks, rot))
end

-- ovelha (bola de lã e cabeça escura) ou vaca (corpo, pernas, cabeça e malhas)
local function sheep(m: Instance, x: number, z: number, yaw: number, nod: boolean, ph: number): { BasePart }
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local body = nq(B.ball(m, 1.7, x, 0.85, z, "#f3efe4", M.Fabric))
	local head = nq(B.part(m, Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(0, 1.05, -0.95), "#3b3431", M.SmoothPlastic, Enum.PartType.Ball))
	if nod then
		-- abaixa a cabeça para pastar de vez em quando
		local h0 = head.CFrame
		Anim.add(head, function(t: number)
			local s = math.max(0, math.sin(t * 0.6 + ph))
			return h0 * CFrame.new(0, -0.55 * s, -0.12 * s)
		end)
	end
	return { body, head }
end
local COWS = { { "#f2efe8", "#2b2b2b" }, { "#8a5a3a", "" }, { "#f2efe8", "#7a4a2a" } }
local function cow(m: Instance, x: number, z: number, yaw: number, k: number, nod: boolean, ph: number): { BasePart }
	local col = COWS[k % #COWS + 1]
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local out = {
		nq(B.part(m, Vector3.new(1.3, 1.05, 2.4), cf * CFrame.new(0, 1.08, 0), col[1], M.SmoothPlastic)),
		nq(B.part(m, Vector3.new(1.1, 0.6, 0.32), cf * CFrame.new(0, 0.3, -0.8), "#3a2e26", M.SmoothPlastic)),
		nq(B.part(m, Vector3.new(1.1, 0.6, 0.32), cf * CFrame.new(0, 0.3, 0.8), "#3a2e26", M.SmoothPlastic)),
	}
	local head = nq(B.part(m, Vector3.new(0.85, 0.8, 0.9), cf * CFrame.new(0, 1.35, -1.5), col[1], M.SmoothPlastic))
	table.insert(out, head)
	if col[2] ~= "" then
		table.insert(out, nq(B.part(m, Vector3.new(1.34, 0.5, 1), cf * CFrame.new(0, 1.3, 0.35), col[2], M.SmoothPlastic)))
	end
	if nod then
		local h0 = head.CFrame
		Anim.add(head, function(t: number)
			local s = math.max(0, math.sin(t * 0.45 + ph))
			return h0 * CFrame.new(0, -0.6 * s, -0.1 * s) * CFrame.Angles(-0.5 * s, 0, 0)
		end)
	end
	return out
end

-- Chaikin: arredonda o caminho de quadrado em quadrado numa curva macia
local function chaikin(pts: { Vector3 }, it: number): { Vector3 }
	for _ = 1, it do
		local out = { pts[1] }
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			table.insert(out, a:Lerp(b, 0.25))
			table.insert(out, a:Lerp(b, 0.75))
		end
		table.insert(out, pts[#pts])
		pts = out
	end
	return pts
end

-- ---------- 1) planejamento: estradinhas dos vilarejos (antes das árvores e roças) ----------
function WG.plan(c: any): Net
	local N: number, O: Vector3, WT: number, grid = c.N, c.O, c.WT, c.grid
	local function tileT(x: number, y: number): number
		local row = grid[y]
		local cell = row and row[x]
		return cell and cell.t or 3
	end
	local obj: { [number]: boolean } = {}
	for k, v in c.busy do
		obj[k] = v
	end
	-- quadrados das estradas grandes (Capital, Fortes e o anel entre eles)
	local road: { [number]: boolean } = {}
	for _, sg in c.roads or {} do
		local a, b = sg[1], sg[2]
		local n = math.max(1, math.ceil((b - a).Magnitude / 3))
		for i = 0, n do
			local p = a:Lerp(b, i / n)
			local x, y = math.floor((p.X - O.X) / WT), math.floor((p.Z - O.Z) / WT)
			local t = tileT(x, y)
			if x >= 0 and y >= 0 and x < N and y < N and t ~= 3 and t ~= 4 then
				road[y * N + x] = true
			end
		end
	end
	local path: { [number]: boolean } = {}
	local lines = {}
	-- custo de cada quadrado: planície barata, mata e colina mais caras, longe da água e das serras,
	-- desviando dos objetos; um pouco de sorte por quadrado deixa o caminho sinuoso
	local costC: { [number]: number | false } = {}
	local function cost(x: number, y: number): number?
		if x < 1 or y < 1 or x > N - 2 or y > N - 2 then
			return nil
		end
		local k = y * N + x
		local cc = costC[k]
		if cc == nil then
			local t = tileT(x, y)
			if t == 3 or t == 4 then
				cc = false
			else
				local w = 1 + hash(x, y, 5) * 1.1
				if t == 1 then
					w += 0.7
				elseif t == 2 then
					w += 1.4
				end
				for dy = -1, 1 do
					for dx = -1, 1 do
						local u = tileT(x + dx, y + dy)
						if u == 3 then
							w += 1.2
						elseif u == 4 then
							w += 1
						end
					end
				end
				if obj[k] then
					w += 8
				end
				cc = w
			end
			costC[k] = cc
		end
		return if cc then cc else nil
	end
	-- Dijkstra até a estrada mais perto (ou uma estradinha já feita: vira uma rede)
	local function search(sx: number, sy: number): { number }?
		local dist: { [number]: number } = {}
		local prev: { [number]: number } = {}
		local hk: { number }, hd: { number } = {}, {}
		local function push(k: number, d: number)
			local i = #hk + 1
			hk[i], hd[i] = k, d
			while i > 1 do
				local pi = i // 2
				if hd[pi] <= hd[i] then
					break
				end
				hk[pi], hk[i] = hk[i], hk[pi]
				hd[pi], hd[i] = hd[i], hd[pi]
				i = pi
			end
		end
		local function pop(): (number, number)
			local k, d = hk[1], hd[1]
			local n = #hk
			hk[1], hd[1] = hk[n], hd[n]
			hk[n], hd[n] = nil :: any, nil :: any
			n -= 1
			local i = 1
			while true do
				local l, r, s = i * 2, i * 2 + 1, i
				if l <= n and hd[l] < hd[s] then
					s = l
				end
				if r <= n and hd[r] < hd[s] then
					s = r
				end
				if s == i then
					break
				end
				hk[s], hk[i] = hk[i], hk[s]
				hd[s], hd[i] = hd[i], hd[s]
				i = s
			end
			return k, d
		end
		local s0 = sy * N + sx
		dist[s0] = 0
		push(s0, 0)
		local steps = 0
		while #hk > 0 and steps < 30000 do
			local k, d = pop()
			if d <= (dist[k] or math.huge) then
				steps += 1
				local x, y = k % N, k // N
				if k ~= s0 and (road[k] or path[k]) and math.max(math.abs(x - sx), math.abs(y - sy)) >= 3 then
					local out = { k }
					while prev[k] do
						k = prev[k]
						table.insert(out, 1, k)
					end
					return out
				end
				for dy = -1, 1 do
					for dx = -1, 1 do
						if dx ~= 0 or dy ~= 0 then
							local w = cost(x + dx, y + dy)
							-- na diagonal, sem cortar a quina de um lago ou serra
							if w and dx ~= 0 and dy ~= 0 then
								w = if cost(x + dx, y) and cost(x, y + dy) then w * 1.42 else nil
							end
							if w then
								local nk, nd = (y + dy) * N + x + dx, d + w
								if nd < (dist[nk] or math.huge) then
									dist[nk], prev[nk] = nd, k
									push(nk, nd)
								end
							end
						end
					end
				end
			end
		end
		return nil
	end
	-- vilarejos mais perto da Capital primeiro: os de longe se ligam nas estradinhas deles
	local capX, capY = (c.cap.X - O.X) / WT, (c.cap.Z - O.Z) / WT
	local vs = table.clone(c.villages)
	table.sort(vs, function(a, b)
		return (a.x - capX) ^ 2 + (a.y - capY) ^ 2 < (b.x - capX) ^ 2 + (b.y - capY) ^ 2
	end)
	for vi, v in vs do
		local keys = search(v.x, v.y)
		if not keys then
			continue
		end
		local pts: { Vector3 } = {}
		for i, k in keys do
			local x, y = k % N, k // N
			if math.max(math.abs(x - v.x), math.abs(y - v.y)) >= 2 then
				if #pts == 0 then
					-- sai da beira do vilarejo, na direção do primeiro quadrado
					local cpos = O + Vector3.new((v.x + 0.5) * WT, 0, (v.y + 0.5) * WT)
					local first = O + Vector3.new((x + 0.5) * WT, 0, (y + 0.5) * WT)
					table.insert(pts, cpos + (first - cpos).Unit * 12)
				end
				-- o meio do caminho balança um pouco dentro do quadrado (curvas soltas)
				local last = i == #keys
				local jx = if last then 0 else (hash(x, y, 61 + vi) - 0.5) * 5
				local jz = if last then 0 else (hash(x, y, 83 + vi) - 0.5) * 5
				table.insert(pts, O + Vector3.new((x + 0.5) * WT + jx, 0, (y + 0.5) * WT + jz))
				path[k] = true
				c.busy[k] = true
			end
		end
		if #pts >= 3 then
			table.insert(lines, { pts = chaikin(pts, 2), vil = v })
		end
	end
	return { road = road, path = path, obj = obj, lines = lines }
end

-- ---------- 2) montagem: chão em manchas, estradinhas, prados, flores, rebanhos e margens ----------
local FLOWERS = {
	{ "#d8342c", "#e8574a" }, -- papoulas
	{ "#f4f1e6", "#f2c94c" }, -- margaridas
	{ "#9b7fd1", "#b49be0" }, -- lavanda
	{ "#e98ab0", "#f4f1e6" }, -- flores do campo
	{ "#f2c94c", "#e8913a" }, -- girassóis e calêndulas
}
function WG.build(m: Instance, c: any, net: Net): { [string]: number }
	local N: number, O: Vector3, WT: number, grid = c.N, c.O, c.WT, c.grid
	local T = c.terrain
	local K = math.max(1, N / 72)
	local rnd = U.rng(c.seed + 4242)
	local function tileT(x: number, y: number): number
		local row = grid[y]
		local cell = row and row[x]
		return cell and cell.t or 3
	end
	local function at(x: number, y: number, fx: number, fy: number): (number, number)
		return O.X + (x + fx) * WT, O.Z + (y + fy) * WT
	end
	local function tileOf(px: number, pz: number): (number, number)
		return math.floor((px - O.X) / WT), math.floor((pz - O.Z) / WT)
	end
	local function free(x: number, y: number): boolean
		return not c.busy[y * N + x]
	end
	-- vizinhança de 3x3 sem água, serra nem estrada (as margens redondas e as estradas passam do quadrado)
	local function clean(x: number, y: number): boolean
		for dy = -1, 1 do
			for dx = -1, 1 do
				local t = tileT(x + dx, y + dy)
				local k = (y + dy) * N + x + dx
				if t == 3 or t == 4 or net.road[k] or net.path[k] then
					return false
				end
			end
		end
		return true
	end
	local function nearVillage(x: number, y: number, r: number): boolean
		for _, v in c.villages do
			if math.abs(v.x - x) <= r and math.abs(v.y - y) <= r then
				return true
			end
		end
		return false
	end
	local cx0, cy0 = tileOf(c.cap.X, c.cap.Z)
	local fortT = {}
	for _, f in c.forts do
		local fx, fy = tileOf(f.pos.X, f.pos.Z)
		table.insert(fortT, { fx, fy })
	end
	local function nearFort(x: number, y: number, r: number): boolean
		if math.abs(x - cx0) <= r + 2 and math.abs(y - cy0) <= r + 2 then
			return true
		end
		for _, f in fortT do
			if math.abs(f[1] - x) <= r and math.abs(f[2] - y) <= r then
				return true
			end
		end
		return false
	end
	-- registra as peças no quadrado: o mapa as esconde se surgir um ponto de coleta ali (clareira)
	local function reg(x: number, y: number, parts: { BasePart })
		local tr = c.trees
		if tr then
			local list = tr[y * N + x] or {}
			tr[y * N + x] = list
			for _, q in parts do
				table.insert(list, q)
			end
		end
	end
	local stats = { lush = 0, dirt = 0, gravel = 0, meadows = 0, flowers = 0, herds = 0, animals = 0, carts = 0, signs = 0, marks = 0, reeds = 0, lilies = 0, paths = #net.lines, fences = 0, clumps = 0 }
	local fine: Instance? = c.fine

	-- ---------- chão em manchas (terreno): grama escura, clareiras de terra e cascalho ----------
	-- só a camada de cima do chão troca de material (bloco de -4 a 0): nada sobe nem afunda
	if T then
		local up = CFrame.new()
		for y = 1, N - 2 do
			for x = 1, N - 2 do
				if tileT(x, y) == 0 and clean(x, y) and not nearVillage(x, y, 2) and not nearFort(x, y, 1) then
					local h = grid[y][x].h or 0.4
					local a = noise(x / 6.5, y / 6.5, 11)
					local b = noise(x / 3.2, y / 3.2, 23)
					local px, pz = at(x, y, 0.35 + hash(x, y, 1) * 0.3, 0.35 + hash(x, y, 2) * 0.3)
					-- grama mais escura e viçosa em manchas largas (mais perto da água, mais delas)
					if a > 0.63 or (h < 0.33 and a > 0.48) then
						T:FillCylinder(up + Vector3.new(px, -2, pz), 4, 5.5 + hash(x, y, 3) * 1.5, M.LeafyGrass)
						stats.lush += 1
					elseif noise(x / 5, y / 5, 31) > 0.62 or (h > 0.52 and a < 0.3) then
						-- prado de grama clara e baixa (mais comum no alto, perto das colinas)
						T:FillCylinder(up + Vector3.new(px, -2, pz), 4, 5.5 + hash(x, y, 4) * 2, MEADOW)
						stats.meadows += 1
					end
					if b > 0.8 and a < 0.6 then
						-- clareira de terra batida
						T:FillCylinder(up + Vector3.new(px, -2, pz), 4, math.min(6.5, 3 + (b - 0.8) * 22), M.Ground)
						stats.dirt += 1
					elseif b < 0.14 and h > 0.48 then
						-- trecho de cascalho (mais comum perto das colinas)
						T:FillCylinder(up + Vector3.new(px, -2, pz), 4, 3 + (0.14 - b) * 20, M.Slate)
						stats.gravel += 1
					end
				end
			end
		end
	end

	-- ---------- estradinhas de terra dos vilarejos (terreno) com marcos, postes e placas ----------
	for li, ln in net.lines do
		local pts = ln.pts
		if T then
			local i = 1
			while i < #pts do
				local j = math.min(i + 2, #pts)
				local a, b = pts[i], pts[j]
				local len = (b - a).Magnitude
				if len > 0.2 then
					local mid = (a + b) / 2
					local tx, ty = tileOf(mid.X, mid.Z)
					local top = tileT(tx, ty) == 2 and 1.15 or 0.15
					T:FillBlock(CFrame.lookAt(Vector3.new(mid.X, top - 2.1, mid.Z), Vector3.new(b.X, top - 2.1, b.Z)), Vector3.new(6.5, 4.2, len + 1.4), M.Ground)
				end
				i = j
			end
		end
		-- marcos de pedra e postes de madeira de tempos em tempos, alternando os lados
		local run, side = 0, 1
		for i = 2, #pts do
			local a, b = pts[i - 1], pts[i]
			run += (b - a).Magnitude
			if run >= 36 and i < #pts - 1 then
				run = 0
				side = -side
				local d = b - a
				if d.Magnitude > 0.05 then
					local dir = Vector3.new(d.X, 0, d.Z).Unit
					local p = b + dir:Cross(Vector3.yAxis) * (3.3 * side)
					local tx, ty = tileOf(p.X, p.Z)
					local t = tileT(tx, ty)
					if (t == 0 or t == 1 or t == 2) and not net.obj[ty * N + tx] and not nearFort(tx, ty, 1) and not nearVillage(tx, ty, 1) then
						local y0 = t == 2 and 1 or 0
						if stats.marks % 2 == 0 then
							milestone(m, p.X, p.Z, math.atan2(dir.X, dir.Z), y0)
						else
							post(m, p.X, p.Z, math.atan2(dir.X, dir.Z), y0)
						end
						stats.marks += 1
					end
				end
			end
		end
		-- cerca de madeira (postes e travessa) em trechos da estradinha, do lado oposto aos marcos (de perto)
		if fine then
			local dist, lastP, lastK = 0, nil :: Vector3?, -1
			local fside = if li % 2 == 0 then 1 else -1
			for i = 2, #pts - 1 do
				local a, b = pts[i - 1], pts[i]
				local seg = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
				dist += seg.Magnitude
				local stretch = dist // 45
				if seg.Magnitude > 0.05 and stretch % 3 == 1 and dist > 20 then
					if lastP == nil or (b - (lastP :: Vector3)).Magnitude >= 5 or stretch ~= lastK then
						local dir = seg.Unit
						local p = b + dir:Cross(Vector3.yAxis) * (3.9 * fside)
						local tx, ty = tileOf(p.X, p.Z)
						local t = tileT(tx, ty)
						if (t == 0 or t == 1 or t == 2) and not net.obj[ty * N + tx] and not nearFort(tx, ty, 1) and not nearVillage(tx, ty, 1) then
							local y0 = if t == 2 then 1 else 0
							local parts = { nq(B.box(fine, 0.32, 1.5, 0.32, p.X, y0, p.Z, "#7a5532", M.Wood)) }
							local lp = lastP
							if lp and stretch == lastK and (p - lp).Magnitude < 8 then
								local mid = (p + lp) / 2
								table.insert(parts, nq(B.part(fine, Vector3.new(0.16, 0.22, (p - lp).Magnitude), CFrame.lookAt(Vector3.new(mid.X, y0 + 1.05, mid.Z), Vector3.new(p.X, y0 + 1.05, p.Z)), "#9a7046", M.Wood)))
							end
							reg(tx, ty, parts)
							stats.fences += 1
							lastP = p
						else
							lastP = nil
						end
						lastK = stretch
					end
				end
			end
		end
		-- placa na saída do vilarejo e uma carroça parada do outro lado (em metade deles)
		local p1, p2 = pts[1], pts[math.min(4, #pts)]
		local d = Vector3.new(p2.X - p1.X, 0, p2.Z - p1.Z)
		if d.Magnitude > 0.1 then
			local dir = d.Unit
			local perp = dir:Cross(Vector3.yAxis)
			local s = p1 + dir * 2 + perp * 3.4
			local sx, sy = tileOf(s.X, s.Z)
			if not net.obj[sy * N + sx] then
				signpost(m, s.X, s.Z, math.atan2(-dir.X, -dir.Z), 0)
				stats.signs += 1
			end
			local cp = p1 + dir * 5 - perp * 4.2
			local qx, qy = tileOf(cp.X, cp.Z)
			if li % 2 == 1 and not net.obj[qy * N + qx] and tileT(qx, qy) ~= 3 then
				local cm = WG.cart(m, cp.X, cp.Z, math.atan2(-dir.X, -dir.Z) + 0.5, li)
				local parts = {}
				for _, q in cm:GetChildren() do
					if q:IsA("BasePart") then
						table.insert(parts, q)
					end
				end
				reg(qx, qy, parts)
				stats.carts += 1
			end
		end
	end

	-- ---------- campos de flores ----------
	local tries = 0
	while stats.flowers < 34 * K and tries < 3000 * K do
		tries += 1
		local x, y = 3 + math.floor(rnd() * (N - 6)), 3 + math.floor(rnd() * (N - 6))
		if tileT(x, y) == 0 and free(x, y) and clean(x, y) and not nearVillage(x, y, 2) and not nearFort(x, y, 2) then
			stats.flowers += 1
			c.busy[y * N + x] = true
			local fm = Instance.new("Model")
			fm.Name = "Flores"
			local px, pz = at(x, y, 0.5, 0.5)
			local pal = FLOWERS[stats.flowers % #FLOWERS + 1]
			if T then
				T:FillCylinder(CFrame.new(px, -2, pz), 4, 7.5, MEADOW)
			end
			-- moitas de flores numa mancha alongada e torta (não um círculo certinho)
			local parts = {}
			local ang = rnd() * math.pi
			local ax, az = math.cos(ang), math.sin(ang)
			for i = 1, 11 do
				local u, v = (rnd() - 0.5) * 11, (rnd() - 0.5) * 5
				v += math.sin(u * 0.5) * 1.5
				local fx, fz = px + ax * u - az * v, pz + az * u + ax * v
				table.insert(parts, nq(B.cyl(fm, 1.1 + rnd() * 1.3, 0.22 + (i % 3) * 0.03, fx, 0, fz, pal[if i % 3 == 0 then 2 else 1], M.SmoothPlastic)))
			end
			fm.Parent = m
			reg(x, y, parts)
		end
	end

	-- ---------- touceiras de capim e florzinhas soltas pelo gramado (camada fina: só de perto) ----------
	-- (no modo leve fica de fora: são muitas peças pequenas)
	if fine and not c.lite then
		local CLUMP = { "#4f7d3a", "#5f8c3e", "#476f33", "#6a9442", "#577f39" }
		local DOTS = { "#f4f1e6", "#f2c94c", "#e8574a", "#b49be0", "#f29ac0" }
		for y = 2, N - 3 do
			for x = 2, N - 3 do
				local t = tileT(x, y)
				if (t == 0 or t == 2) and free(x, y) and hash(x, y, 120) < 0.13 and clean(x, y) and not nearVillage(x, y, 2) and not nearFort(x, y, 1) then
					local y0 = if t == 2 then 1 else 0
					local parts = {}
					local n = if hash(x, y, 121) < 0.4 then 2 else 1
					for i = 1, n do
						local px, pz = at(x, y, 0.15 + hash(x, y, 122 + i) * 0.7, 0.15 + hash(x, y, 124 + i) * 0.7)
						local d = 1.4 + hash(x, y, 126 + i) * 0.9
						-- touceira: bola meio enterrada (a bola do Roblox é sempre redonda)
						table.insert(parts, nq(B.ball(fine, d, px, y0 + d * 0.08, pz, CLUMP[(x * 3 + y + i) % #CLUMP + 1], M.Grass)))
						if hash(x, y, 130 + i) < 0.45 then
							table.insert(parts, nq(B.ball(fine, 0.6, px + d * 0.18, y0 + d * 0.5, pz - d * 0.12, DOTS[(x + y * 7 + i) % #DOTS + 1], M.SmoothPlastic)))
						end
						stats.clumps += 1
					end
					reg(x, y, parts)
				end
			end
		end
	end

	-- ---------- rebanhos pastando: ovelhas ou vacas (algumas abaixam a cabeça para comer) ----------
	tries = 0
	while stats.herds < 18 * K and tries < 3000 * K do
		tries += 1
		local x, y = 3 + math.floor(rnd() * (N - 6)), 3 + math.floor(rnd() * (N - 6))
		if tileT(x, y) == 0 and free(x, y) and clean(x, y) and not nearVillage(x, y, 2) and not nearFort(x, y, 2) then
			stats.herds += 1
			c.busy[y * N + x] = true
			local hm = Instance.new("Model")
			hm.Name = "Rebanho"
			local px, pz = at(x, y, 0.5, 0.5)
			if T then
				T:FillCylinder(CFrame.new(px, -2, pz), 4, 7, MEADOW)
			end
			local parts = {}
			local cows = stats.herds % 3 == 0
			local n = if cows then 2 + math.floor(rnd() * 2) else 4 + math.floor(rnd() * 3)
			for i = 1, n do
				local a, r = i / n * math.pi * 2 + rnd() * 0.8, 1.2 + rnd() * 2.4
				local ax, az = px + math.cos(a) * r, pz + math.sin(a) * r
				local yaw = rnd() * math.pi * 2
				local list = if cows then cow(hm, ax, az, yaw, stats.herds + i, i % 2 == 1, rnd() * 6) else sheep(hm, ax, az, yaw, i % 2 == 0, rnd() * 6)
				for _, q in list do
					table.insert(parts, q)
				end
				stats.animals += 1
			end
			if cows then
				-- cocho de madeira
				table.insert(parts, nq(B.box(hm, 2, 0.55, 0.8, px + 3.4, 0, pz - 0.6, "#7a5a36", M.WoodPlanks, rnd() * 3)))
			end
			hm.Parent = m
			reg(x, y, parts)
		end
	end

	-- ---------- margens dos lagos: juncos com taboas, pedras e vitórias-régias ----------
	local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
	-- quantas margens há: a chance de cada uma sai da cota (juncos e vitórias-régias espalhados por igual)
	local shores, inners = 0, 0
	for y = 2, N - 3 do
		for x = 2, N - 3 do
			if tileT(x, y) == 3 then
				local all = true
				for _, d in DIRS do
					local t = tileT(x + d[1], y + d[2])
					if t ~= 3 then
						all = false
						if t ~= 4 then
							shores += 1
						end
					end
				end
				if all then
					inners += 1
				end
			end
		end
	end
	local reedP = math.min(0.35, 100 * K / math.max(1, shores))
	local lilyP = math.min(0.08, 40 * K / math.max(1, inners))
	for y = 2, N - 3 do
		for x = 2, N - 3 do
			if tileT(x, y) == 3 and not nearFort(x, y, 2) then
				local inner = true
				for di, d in DIRS do
					local t = tileT(x + d[1], y + d[2])
					if t ~= 3 then
						inner = false
					end
					if t ~= 3 and t ~= 4 and hash(x, y, 40 + di) < reedP then
						local cxp, czp = at(x, y, 0.5, 0.5)
						local s = (hash(x, y, 50 + di) - 0.5) * 5
						local px = cxp + d[1] * 6.8 + d[2] * s
						local pz = czp + d[2] * 6.8 + d[1] * s
						-- moita de juncos inclinados, um com a taboa marrom na ponta
						for r = 0, 4 do
							local h = 2.6 + hash(x, y, 60 + di * 4 + r) * 1.8
							local ox, oz = (hash(x, y, 70 + r) - 0.5) * 2.4, (hash(x, y, 80 + r) - 0.5) * 2.4
							local tilt = CFrame.new(px + ox, -0.3, pz + oz) * CFrame.Angles(ox * 0.14, 0, -oz * 0.14)
							nq(B.part(m, Vector3.new(h, 0.28, 0.28), tilt * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), r % 2 == 0 and "#5f7d36" or "#6f8c3e", M.Grass, Enum.PartType.Cylinder))
							if r == 0 then
								nq(B.part(m, Vector3.new(0.9, 0.5, 0.5), tilt * CFrame.new(0, h - 0.3, 0) * CFrame.Angles(0, 0, math.pi / 2), "#6a4426", M.Fabric, Enum.PartType.Cylinder)).Name = "Junco"
							end
						end
						if hash(x, y, 90 + di) < 0.4 then
							local sx, sz = px + d[1] * 1.4 + d[2] * 2.2, pz + d[2] * 1.4 + d[1] * 2.2
							nq(B.ball(m, 1.4 + hash(x, y, 91) * 0.9, sx, -0.15, sz, "#8d8a80", M.Rock))
						end
						stats.reeds += 1
					end
				end
				if inner and hash(x, y, 33) < lilyP then
					local cxp, czp = at(x, y, 0.3 + hash(x, y, 34) * 0.4, 0.3 + hash(x, y, 35) * 0.4)
					for r = 0, 2 do
						local a = r * 2.1 + hash(x, y, 36)
						nq(B.cyl(m, 1.3 + r * 0.25, 0.08, cxp + math.cos(a) * 1.3, 0.02, czp + math.sin(a) * 1.3, r == 1 and "#5a9440" or "#4f8a3c", M.SmoothPlastic))
					end
					local fa = 2.1 + hash(x, y, 36)
					nq(B.ball(m, 0.5, cxp + math.cos(fa) * 1.3, 0.2, czp + math.sin(fa) * 1.3, "#f2a7c3", M.SmoothPlastic))
					stats.lilies += 1
				end
			end
		end
	end
	return stats
end

return WG
