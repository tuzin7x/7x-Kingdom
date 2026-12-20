-- 7x Kingdom — Labirinto das Trincheiras (lógica pura, roda no servidor). Uma expedição por semana:
-- 30 andares de trincheiras; em cada andar aparecem 3 portas sorteadas pelo servidor (combate, elite,
-- baú, enfermaria ou estandarte de bônus) e a cada 5 andares um chefe guarda a passagem. A tropa tem
-- fôlego: cada luta cansa, derrota cansa muito, a enfermaria recupera. Sem fôlego, a expedição acaba
-- (dá para recomeçar do andar 1 uma vez por semana). O inimigo cresce com o seu próprio exército, então
-- o desafio vale para todo mundo. O cliente só escolhe a porta e o comandante.
local Data = if script then require(script.Parent.Data) else require("./Data")
local U = if script then require(script.Parent.Util) else require("./Util")

local Z = {}
Z.HQ = 6 -- libera no QG 6
Z.FLOORS = 30
Z.STAMINA = 100
Z.LOSE = 40 -- fôlego perdido numa derrota
Z.WIN = 8 -- fôlego gasto mesmo vencendo (+ até 20 conforme as baixas)
Z.REST = 35 -- a enfermaria recupera
Z.BUFF = 0.06 -- cada estandarte dá +6% num atributo até o fim da expedição
Z.RUNS = 2 -- expedições por semana
-- portas comuns (w = peso do sorteio de cada porta; o chefe aparece sozinho a cada 5 andares)
Z.DOORS = {
	{ k = "fight", w = 46, ic = "⚔️", name = "Combate", text = "Uma patrulha inimiga. Prêmio em ouro." },
	{ k = "elite", w = 14, ic = "💀", name = "Elite", text = "Tropa de elite mais forte. Paga diamantes." },
	{ k = "chest", w = 20, ic = "🎁", name = "Baú", text = "Suprimentos esquecidos (chances abaixo)." },
	{ k = "rest", w = 10, ic = "⛑️", name = "Enfermaria", text = "+35 de fôlego para a tropa." },
	{ k = "shrine", w = 10, ic = "🚩", name = "Estandarte", text = "+6% de ataque, defesa ou vida até o fim." },
}
Z.BOSS = { k = "boss", ic = "👑", name = "Chefe", text = "O comandante da trincheira. Prêmio grande." }
-- baú do labirinto (w = peso; chance = w / soma, mostrada no painel)
Z.CHEST = {
	{ w = 30, label = "Ouro", ic = "🪙", res = "gold", perHq = 500 },
	{ w = 22, label = "Aço", ic = "🔩", res = "steel", perHq = 400 },
	{ w = 18, label = "Aceleração 15 min", ic = "⏩", item = "sp15", n = 1 },
	{ w = 14, label = "Manual de Tática", ic = "📘", item = "xp1", n = 2 },
	{ w = 10, label = "20 Diamantes", ic = "💎", gems = 20 },
	{ w = 6, label = "Ordem de Convocação", ic = "📜", item = "token", n = 1 },
}
Z.STATS = { atk = "ataque", def = "defesa", hp = "vida" }

-- força do inimigo em relação ao seu exército simulado (andar 1 = 55%, andar 30 = 125%)
function Z.scale(f: number, kind: string): number
	local base = 0.55 + (f - 1) * (0.7 / (Z.FLOORS - 1))
	if kind == "elite" then
		return base * 1.25
	elseif kind == "boss" then
		return base * 1.4
	end
	return base
end
-- prêmio de cada luta
function Z.fightRew(f: number, kind: string, hq: number)
	if kind == "boss" then
		local rew: any = { gems = 40 + f * 6, gold = 900 * hq, items = { sp60 = math.max(1, f // 10) } }
		if f == Z.FLOORS then
			rew.items.token = 3
		end
		return rew
	elseif kind == "elite" then
		return { gems = 8 + f, gold = 300 * hq }
	end
	return { gold = 250 * hq + 40 * f * hq }
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	G.Maze = Z

	local function roll(f: number)
		if f % 5 == 0 then
			return { "boss" }
		end
		local out = {}
		local used = {}
		while #out < 3 do
			local g = G.digPick(Z.DOORS)
			-- no máximo uma porta de cada tipo que não é luta
			if g.k == "fight" or not used[g.k] then
				used[g.k] = true
				table.insert(out, g.k)
			end
		end
		return out
	end
	local function fresh(d, keepRuns: boolean?)
		d.f = 1
		d.sta = Z.STAMINA
		d.buf = { atk = 0, def = 0, hp = 0 }
		d.doors = roll(1)
		if not keepRuns then
			d.runs = 1
			d.got = {}
			d.best = 0
		end
	end
	local function st(s)
		local d = s.maze
		if type(d) ~= "table" then
			d = { wk = -1 }
			s.maze = d
		end
		local wk = G.weekNum()
		if d.wk ~= wk then
			d.wk = wk
			fresh(d)
		end
		return d
	end
	G.mazeState = st
	function G.mazeDoor(k: string)
		if k == "boss" then
			return Z.BOSS
		end
		for _, g in Z.DOORS do
			if g.k == k then
				return g
			end
		end
		return nil
	end
	function G.mazeOdds(): { number }
		return G.digOdds(Z.CHEST)
	end
	function G.mazeDoorOdds(): { number }
		return G.digOdds(Z.DOORS)
	end
	-- tropas inimigas do andar: a mesma mistura do seu exército simulado, na escala do andar
	function G.mazeEnemy(s, hd, f: number, kind: string)
		local mine = G.campArmy(s, hd)
		local k = Z.scale(f, kind)
		local out = {}
		-- o inimigo puxa a mistura para o tipo que vence o seu tipo mais forte (andares pares invertem)
		local shift = { inf = 1, art = 1, tnk = 1 }
		local order = { "inf", "art", "tnk" }
		shift[order[f % 3 + 1]] = 1.25
		for key, n in mine do
			local ty = Data.troopType(key)
			out[key] = math.max(1, math.floor(n * k * (shift[ty] or 1) / 1.083 + 0.5))
		end
		return out
	end
	function G.mazeFoe(f: number)
		local pool = {}
		for _, h in Data.HEROES do
			if not h.vipOnly then
				table.insert(pool, h)
			end
		end
		local h = pool[(f * 11 + 3) % #pool + 1]
		return { id = h.id, lvl = math.min(60, 4 + f * 2), stars = math.min(5, f // 6), talents = {}, gear = {} }
	end
	function G.mazeReady(s): boolean
		if G.castle(s) < Z.HQ then
			return false
		end
		local d = st(s)
		return d.f <= Z.FLOORS and d.sta > 0
	end

	-- escolher uma porta do andar atual (luta exige comandante)
	A.mazeDoor = function(s, a)
		if G.castle(s) < Z.HQ then
			return "O Labirinto das Trincheiras abre no QG nível " .. Z.HQ
		end
		local d = st(s)
		if d.f > Z.FLOORS then
			return "Você já atravessou o labirinto desta semana!"
		end
		if d.sta <= 0 then
			return "A tropa está sem fôlego. Recomece a expedição ou espere a próxima semana"
		end
		local i = a and a.i
		if type(i) ~= "number" or i % 1 ~= 0 or i < 1 or i > #d.doors then
			return "Porta inválida"
		end
		local f = d.f
		local kind = d.doors[i]
		local out: any = { kind = kind, floor = f, rewards = {} }
		local advance = false
		if kind == "fight" or kind == "elite" or kind == "boss" then
			local hero = a.hero
			local hd = type(hero) == "string" and G.heroData(s, hero)
			if not hd then
				return "Escolha um comandante"
			end
			local mods = U.copy(G.battleMods(s))
			for k, v in d.buf do
				mods[k] = (mods[k] or 0) + v
			end
			local mine = G.campArmy(s, hd)
			local foe = G.mazeFoe(f)
			local r = G.battle({ troops = mine, hero = hd, mods = mods }, { troops = G.mazeEnemy(s, hd, f, kind), hero = foe, mods = {} })
			out.win, out.tl, out.mix, out.foeHero = r.win, r.tl, r.mix, foe.id
			if r.win then
				local n0, lost = 0, 0
				for k, n in mine do
					n0 += n
					lost += r.att.lost[k] or 0
				end
				local cost = Z.WIN + math.floor(20 * lost / math.max(1, n0) + 0.5)
				d.sta = math.max(1, d.sta - cost)
				out.cost = cost
				local rew = Z.fightRew(f, kind, math.max(1, G.castle(s)))
				G.give(s, rew)
				out.rewards = rew
				G.addXp(s, hd, 40 * f)
				advance = true
			else
				d.sta = math.max(0, d.sta - Z.LOSE)
				out.cost = Z.LOSE
				G.addXp(s, hd, 10 * f)
				emit(s, string.format("🪖 A trincheira do andar %d resistiu. Fôlego: %d", f, d.sta), "bad")
			end
		elseif kind == "chest" then
			local g = G.digPick(Z.CHEST)
			local rew = G.digRew(s, g)
			G.give(s, rew)
			out.rewards = rew
			local amount = ""
			if g.res then
				amount = U.fmt(rew[g.res]) .. " "
			elseif g.item then
				amount = tostring(g.n or 1) .. "× "
			end
			out.ic, out.label = g.ic, amount .. g.label
			advance = true
		elseif kind == "rest" then
			local before = d.sta
			d.sta = math.min(Z.STAMINA, d.sta + Z.REST)
			out.heal = d.sta - before
			advance = true
		elseif kind == "shrine" then
			local keys = { "atk", "def", "hp" }
			local k = keys[math.random(1, 3)]
			d.buf[k] = (d.buf[k] or 0) + Z.BUFF
			out.buff = k
			advance = true
		else
			return "Porta inválida"
		end
		if advance then
			d.f = f + 1
			d.best = math.max(d.best or 0, f)
			s.stats.mazeTop = math.max(s.stats.mazeTop or 0, f)
			if d.f > Z.FLOORS then
				d.doors = {}
				emit(s, "🏆 Você atravessou as " .. Z.FLOORS .. " trincheiras do labirinto!", "good", true)
				if G.announce then
					G.announce(s, "🪖 " .. s.name .. " atravessou o Labirinto das Trincheiras inteiro!")
				end
			else
				d.doors = roll(d.f)
				if kind == "boss" then
					emit(s, string.format("👑 Chefe do andar %d derrotado!", f), "good")
				end
			end
		end
		out.sta = d.sta
		return nil, out
	end

	-- recomeçar do andar 1 (uma vez por semana, quando a tropa cansou ou você quer outra rota)
	A.mazeRestart = function(s, _a)
		if G.castle(s) < Z.HQ then
			return "O Labirinto das Trincheiras abre no QG nível " .. Z.HQ
		end
		local d = st(s)
		if (d.runs or 1) >= Z.RUNS then
			return "Você já usou as " .. Z.RUNS .. " expedições desta semana"
		end
		if d.f <= 1 then
			return "A expedição ainda está no começo"
		end
		d.runs = (d.runs or 1) + 1
		fresh(d, true)
		emit(s, "🪖 Nova expedição no Labirinto das Trincheiras!", "good")
		return nil, { runs = d.runs }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open_ = G.castle(s) >= Z.HQ
		local text
		if open_ then
			local d = st(s)
			if d.f > Z.FLOORS then
				text = "✔ Labirinto completo"
			elseif d.sta <= 0 then
				text = "Sem fôlego"
			else
				text = string.format("Andar %d/%d · fôlego %d", d.f, Z.FLOORS, d.sta)
			end
		else
			text = "Abre no QG " .. Z.HQ
		end
		table.insert(list, { id = "maze", ic = "🪖", name = "Labirinto das Trincheiras", hq = Z.HQ, open = open_, ready = G.mazeReady(s), text = text })
		return list
	end
end
