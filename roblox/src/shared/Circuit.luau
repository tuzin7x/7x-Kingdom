-- 7x Kingdom — Circuito do Dia (lógica pura, roda no servidor): todo dia o servidor sorteia 3 minijogos entre os que
-- você já liberou. Jogue uma partida de cada (vale começar uma partida grátis ou extra) e abra o Baú do Circuito: um
-- prêmio fixo e um bônus sorteado, com as chances mostradas no painel. Completar dias seguidos aumenta a sequência e
-- a cada 7 dias seguidos vem um bônus de Diamantes. Quem confere se você jogou é o servidor, pelo contador de
-- partidas do dia de cada minijogo.
local U = if script then require(script.Parent.Util) else require("./Util")

local CI = {}
CI.HQ = 4
CI.PICKS = 3
-- minijogos que entram no sorteio: id, módulo (para o QG) e função de estado (contadores used/paid do dia)
CI.GAMES = {
	{ id = "memo", mod = "Memo", ic = "🃏", name = "Memória do Quartel" },
	{ id = "merge", mod = "Merge", ic = "🔧", name = "Linha de Montagem" },
	{ id = "crates", mod = "Crates", ic = "📦", name = "Torres do Depósito" },
	{ id = "rally", mod = "Rally", ic = "🏁", name = "Rali Pequim–Paris" },
	{ id = "jam", mod = "Jam", ic = "🚙", name = "Pátio Travado" },
	{ id = "safe", mod = "Safe", ic = "🔐", name = "Cofre do General" },
	{ id = "spy", mod = "Spy", ic = "🕵️", name = "Caça ao Espião" },
	{ id = "sudoku", mod = "Sudoku", ic = "🛡️", name = "Enigma dos Brasões" },
	{ id = "damas", mod = "Damas", ic = "♟️", name = "Damas do Quartel" },
	{ id = "derby", mod = "Derby", ic = "🏇", name = "Grande Prêmio da Cavalaria" },
	{ id = "pipe", mod = "Pipe", ic = "🛢️", name = "Oleoduto do Reino" },
	{ id = "duel", mod = "Duel", ic = "⚔️", name = "Duelo Tático" },
	{ id = "mosaic", mod = "Mosaic", ic = "🖼️", name = "Mosaico Secreto" },
	{ id = "puzzle", mod = "Puzzle", ic = "🧩", name = "Quebra-Cabeça do Cartógrafo" },
	{ id = "reversi", mod = "Reversi", ic = "⚫", name = "Cerco das Fichas" },
	{ id = "navy", mod = "Navy", ic = "⚓", name = "Batalha Naval do Almirantado" },
	{ id = "hill", mod = "Hill", ic = "🚩", name = "Bandeiras na Colina" },
}
CI.BASE = { gems = 25, items = { sp15 = 1 } } -- mais 1.500 de ouro × QG
CI.GOLD = 1500
CI.BONUS = {
	{ w = 45, label = "2 Acelerações 15 min", rew = { items = { sp15 = 2 } } },
	{ w = 30, label = "Aceleração 1 h", rew = { items = { sp60 = 1 } } },
	{ w = 18, label = "Ordem de Convocação", rew = { items = { token = 1 } } },
	{ w = 7, label = "100 💎 Diamantes", rew = { gems = 100 } },
}
CI.STREAK_EVERY, CI.STREAK_GEMS = 7, 100

function CI.game(id: string)
	for _, g in CI.GAMES do
		if g.id == id then
			return g
		end
	end
	return nil
end

function CI.chances(): { number }
	local total = 0
	for _, b in CI.BONUS do
		total += b.w
	end
	local out = {}
	for i, b in CI.BONUS do
		out[i] = b.w / total
	end
	return out
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	G.Circuit = CI
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "circuit" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = CI.HQ, ic = "🎯", name = "Circuito do Dia", text = "Jogue os 3 minijogos sorteados do dia e abra o Baú do Circuito!", go = "circuit" })
	end

	local function gameHQ(g): number
		local mod = G[g.mod]
		return if type(mod) == "table" and type(mod.HQ) == "number" then mod.HQ else 99
	end
	-- partidas começadas hoje naquele minijogo (contadores do próprio jogo)
	local function playedToday(s, g): boolean
		local fn = G[g.id .. "State"]
		if type(fn) ~= "function" then
			return false
		end
		local d = fn(s)
		return ((d.used or 0) + (d.paid or 0)) > 0
	end

	local function st(s)
		local d = s.circuit
		if type(d) ~= "table" then
			d = { day = 0, picks = {}, claimed = false, streak = 0, lastDay = 0, total = 0 }
			s.circuit = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.claimed = day, false
			local pool = {}
			for _, g in CI.GAMES do
				if G.castle(s) >= gameHQ(g) then
					table.insert(pool, g.id)
				end
			end
			local picks = {}
			for _ = 1, math.min(CI.PICKS, #pool) do
				local k = math.random(1, #pool)
				table.insert(picks, table.remove(pool, k))
			end
			d.picks = picks
		end
		return d
	end
	G.circuitState = st
	-- quais dos sorteados já foram jogados hoje
	function G.circuitDone(s): ({ boolean }, number)
		local d = st(s)
		local out, n = {}, 0
		for i, id in d.picks do
			local g = CI.game(id)
			out[i] = g ~= nil and playedToday(s, g)
			if out[i] then
				n += 1
			end
		end
		return out, n
	end
	function G.circuitReady(s): number
		if G.castle(s) < CI.HQ then
			return 0
		end
		local d = st(s)
		local _, n = G.circuitDone(s)
		return (not d.claimed and #d.picks > 0 and n >= #d.picks) and 1 or 0
	end

	A.circuitClaim = function(s)
		if G.castle(s) < CI.HQ then
			return "O Circuito do Dia libera no QG " .. CI.HQ
		end
		local d = st(s)
		if d.claimed then
			return "Você já abriu o baú de hoje"
		end
		local _, n = G.circuitDone(s)
		if #d.picks == 0 or n < #d.picks then
			return string.format("Jogue os %d minijogos do dia primeiro", #d.picks)
		end
		local rew: any = U.copy(CI.BASE)
		rew.gold = CI.GOLD * math.max(1, G.castle(s))
		local total = 0
		for _, b in CI.BONUS do
			total += b.w
		end
		local x, pick = math.random() * total, #CI.BONUS
		for i, b in CI.BONUS do
			x -= b.w
			if x < 0 then
				pick = i
				break
			end
		end
		local bonus = CI.BONUS[pick].rew
		if bonus.gems then
			rew.gems = (rew.gems or 0) + bonus.gems
		end
		for k, v in bonus.items or {} do
			rew.items[k] = (rew.items[k] or 0) + v
		end
		local today = G.dayNum()
		d.streak = if d.lastDay == today - 1 then d.streak + 1 else 1
		d.lastDay = today
		local streakBonus = d.streak % CI.STREAK_EVERY == 0
		if streakBonus then
			rew.gems += CI.STREAK_GEMS
			emit(s, string.format("🎯 %d dias seguidos no Circuito do Dia!", d.streak), "good", true)
		end
		G.give(s, rew)
		d.claimed = true
		d.total += 1
		return nil, { rew = rew, bonus = pick, streak = d.streak, streakBonus = streakBonus }
	end

	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= CI.HQ
		local text
		if not open then
			text = "Libera no QG " .. CI.HQ
		else
			local d = st(s)
			local _, n = G.circuitDone(s)
			if d.claimed then
				text = "✔ Baú aberto hoje · volte amanhã"
			elseif n >= #d.picks then
				text = "🎁 Baú do Circuito pronto!"
			else
				text = string.format("🎯 Minijogos do dia: %d/%d", n, #d.picks)
			end
		end
		table.insert(list, 1, { id = "circuit", ic = "🎯", name = "Circuito do Dia", hq = CI.HQ, open = open, ready = open and G.circuitReady(s) > 0, text = text })
		return list
	end
end
