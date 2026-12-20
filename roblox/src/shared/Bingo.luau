-- 7x Kingdom — Bingo do Quartel (lógica pura, roda no servidor): cartela 5×5 (B I N G O, centro livre) com números
-- de 1 a 75 sorteados AQUI. Cada bola sorteada sai das que ainda não saíram para a cartela; se o número estiver nela,
-- é marcado. Linha completa (5 fileiras, 5 colunas e 2 diagonais) paga na hora, os quatro cantos dão bônus e a
-- cartela cheia dá o prêmio grande e uma cartela nova. Bolas grátis por dia e pacotes extras com Diamantes.
local U = if script then require(script.Parent.Util) else require("./Util")

local BG = {}
BG.HQ = 4
BG.FREE_DAY = 10 -- bolas grátis por dia
BG.PACK, BG.PACK_GEMS, BG.MAX_PACKS = 5, 10, 3 -- pacote extra: 5 bolas por 10 Diamantes, até 3 por dia
BG.MAXN = 75
BG.COLS = {
	{ l = "B", col = "#3a8ad8" },
	{ l = "I", col = "#d8483a" },
	{ l = "N", col = "#e8a830" },
	{ l = "G", col = "#3aa85a" },
	{ l = "O", col = "#8a5ad8" },
}
BG.LINE_REW = { gold = 400, food = 400, gems = 5 } -- ouro e comida × nível do QG
BG.CORNER_REW = { gems = 10 }
BG.FULL_REW = { gems = 80, items = { token = 1, sp60 = 1 } }
BG.TROPHIES = {
	{ n = 1, ic = "🥉", name = "Primeira Cartela", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 5, ic = "🥈", name = "Rei do Bingo", rew = { gems = 120, items = { token = 1 } } },
	{ n = 15, ic = "🥇", name = "Lenda do Salão", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
-- frases do locutor (só enfeite)
BG.CALLS = { "Bola da vez!", "Olha ela aí!", "Confira sua cartela!", "Quentinha do globo!", "Atenção, salão!", "Saiu agora!" }

-- coluna de um número (1 a 5)
function BG.colOf(n: number): number
	return math.clamp(math.floor((n - 1) / 15) + 1, 1, 5)
end
function BG.label(n: number): string
	return BG.COLS[BG.colOf(n)].l .. "-" .. n
end

-- as 12 linhas da cartela (índices 1..25, linha por linha)
BG.LINES = {}
for r = 1, 5 do
	local t = {}
	for c = 1, 5 do
		table.insert(t, (r - 1) * 5 + c)
	end
	table.insert(BG.LINES, t)
end
for c = 1, 5 do
	local t = {}
	for r = 1, 5 do
		table.insert(t, (r - 1) * 5 + c)
	end
	table.insert(BG.LINES, t)
end
table.insert(BG.LINES, { 1, 7, 13, 19, 25 })
table.insert(BG.LINES, { 5, 9, 13, 17, 21 })
BG.CORNERS = { 1, 5, 21, 25 }
BG.FREE_CELL = 13

-- cartela nova: 5 números diferentes por coluna, dentro da faixa dela; centro livre (0)
function BG.makeCard(rnd: ((number, number) -> number)?): { number }
	local r = rnd or math.random
	local card = table.create(25, 0)
	for c = 1, 5 do
		local pool = {}
		for n = (c - 1) * 15 + 1, c * 15 do
			table.insert(pool, n)
		end
		for row = 1, 5 do
			local k = r(1, #pool)
			card[(row - 1) * 5 + c] = pool[k]
			table.remove(pool, k)
		end
	end
	card[BG.FREE_CELL] = 0
	return card
end

-- casa marcada? (centro sempre)
function BG.marked(card: { number }, drawn: { [string]: boolean }, i: number): boolean
	local v = card[i]
	return v == 0 or drawn[tostring(v)] == true
end

function BG.lineDone(card: { number }, drawn: { [string]: boolean }, li: number): boolean
	for _, i in BG.LINES[li] do
		if not BG.marked(card, drawn, i) then
			return false
		end
	end
	return true
end

-- soma prêmios (itens incluídos)
local function addRew(into: any, r: any)
	for k, v in r do
		if k == "items" then
			into.items = into.items or {}
			for ik, iv in v do
				into.items[ik] = (into.items[ik] or 0) + iv
			end
		else
			into[k] = (into[k] or 0) + v
		end
	end
end
BG.addRew = addRew

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "bingo", name = "Bingo do Quartel", text = "Linhas completas no bingo: %s", stat = "bingoLines", tiers = { 5, 20, 60, 150 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "bingo" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = BG.HQ, ic = "🎱", name = "Bingo do Quartel", text = "Bolas sorteadas todo dia: complete linhas e a cartela cheia!", go = "bingo" })
	end
	G.Bingo = BG

	-- estado: card (25), drawn (número → true), order (bolas na ordem), lines (linha → true), corners, extra (bolas pagas)
	local function st(s)
		local d = s.bingo
		if type(d) ~= "table" then
			d = { day = 0, used = 0, packs = 0, extra = 0, card = BG.makeCard(), drawn = {}, order = {}, lines = {}, corners = false, cards = 0, tro = {}, total = 0 }
			s.bingo = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.packs = day, 0, 0
		end
		return d
	end
	G.bingoState = st
	function G.bingoFree(s): number
		return math.max(0, BG.FREE_DAY - st(s).used)
	end
	function G.bingoBalls(s): number
		return G.bingoFree(s) + st(s).extra
	end
	-- números da cartela que ainda não saíram e bolas que ainda podem sair
	function G.bingoOdds(s): (number, number)
		local d = st(s)
		local left = 0
		for _, v in d.card do
			if v > 0 and not d.drawn[tostring(v)] then
				left += 1
			end
		end
		return left, BG.MAXN - #d.order
	end
	function G.bingoLineReward(s)
		local hq = math.max(1, G.castle(s))
		return { gold = BG.LINE_REW.gold * hq, food = BG.LINE_REW.food * hq, gems = BG.LINE_REW.gems }
	end
	function G.bingoTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in BG.TROPHIES do
			if d.cards >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.bingoReady(s): number
		if G.castle(s) < BG.HQ then
			return 0
		end
		return G.bingoBalls(s) + G.bingoTrophies(s)
	end

	A.bingoDraw = function(s)
		if G.castle(s) < BG.HQ then
			return "O Bingo do Quartel libera no QG " .. BG.HQ
		end
		local d = st(s)
		local fromFree = G.bingoFree(s) > 0
		if not fromFree and d.extra <= 0 then
			return "Sem bolas agora: volte amanhã ou compre mais"
		end
		local pool = {}
		for n = 1, BG.MAXN do
			if not d.drawn[tostring(n)] then
				table.insert(pool, n)
			end
		end
		if #pool == 0 then
			return "Todas as bolas já saíram"
		end
		if fromFree then
			d.used += 1
		else
			d.extra -= 1
		end
		local ball = pool[math.random(1, #pool)]
		d.drawn[tostring(ball)] = true
		table.insert(d.order, ball)
		d.total += 1
		local hit = table.find(d.card, ball)
		local rew: any = {}
		local newLines = {}
		if hit then
			for li in BG.LINES do
				if not d.lines[tostring(li)] and BG.lineDone(d.card, d.drawn, li) then
					d.lines[tostring(li)] = true
					table.insert(newLines, li)
					addRew(rew, G.bingoLineReward(s))
					s.stats.bingoLines = (s.stats.bingoLines or 0) + 1
				end
			end
		end
		local corners = false
		if hit and not d.corners then
			local all = true
			for _, i in BG.CORNERS do
				if not BG.marked(d.card, d.drawn, i) then
					all = false
				end
			end
			if all then
				d.corners = true
				corners = true
				addRew(rew, BG.CORNER_REW)
			end
		end
		local full = false
		if hit then
			full = true
			for i = 1, 25 do
				if not BG.marked(d.card, d.drawn, i) then
					full = false
					break
				end
			end
		end
		if full then
			addRew(rew, BG.FULL_REW)
			d.cards += 1
			s.stats.bingoCards = d.cards
		end
		local res: any = { ball = ball, hit = hit, lines = newLines, corners = corners, full = full, call = BG.CALLS[math.random(1, #BG.CALLS)] }
		if next(rew) then
			G.give(s, rew)
			res.rew = rew
		end
		if #newLines > 0 then
			emit(s, string.format("🎱 Bingo: %d linha(s) completa(s)!", #newLines), "good", false)
		end
		if full then
			emit(s, "🎱 BINGO! Cartela cheia!", "good", true)
			-- cartela nova para a próxima bola
			d.last = { card = d.card, order = d.order }
			d.card = BG.makeCard()
			d.drawn, d.order, d.lines, d.corners = {}, {}, {}, false
		end
		return nil, res
	end

	A.bingoBuy = function(s)
		if G.castle(s) < BG.HQ then
			return "O Bingo do Quartel libera no QG " .. BG.HQ
		end
		local d = st(s)
		if d.packs >= BG.MAX_PACKS then
			return string.format("Você já comprou os %d pacotes de hoje", BG.MAX_PACKS)
		end
		if (s.gems or 0) < BG.PACK_GEMS then
			return "Diamantes insuficientes"
		end
		s.gems -= BG.PACK_GEMS
		d.packs += 1
		d.extra += BG.PACK
		return nil, { extra = d.extra }
	end

	A.bingoTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and BG.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.cards < t.n then
			return string.format("Complete %d cartela(s)", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🎱 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= BG.HQ
		local text
		if not open then
			text = "Libera no QG " .. BG.HQ
		elseif G.bingoTrophies(s) > 0 then
			text = "🏆 Troféu do bingo pronto!"
		elseif G.bingoBalls(s) > 0 then
			text = string.format("🎱 %d bola(s) para sortear", G.bingoBalls(s))
		else
			text = "Volte amanhã para mais bolas"
		end
		table.insert(list, { id = "bingo", ic = "🎱", name = "Bingo do Quartel", hq = BG.HQ, open = open, ready = open and G.bingoReady(s) > 0, text = text })
		return list
	end
end
