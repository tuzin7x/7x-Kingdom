-- 7x Kingdom — Boneco de Neve Gigante (lógica pura, roda no servidor): evento da Trégua de Natal (15/12 a 6/1). A
-- cidade monta um boneco de neve enorme em 10 etapas (base, barriga, cabeça, olhos, nariz de cenoura, cachecol,
-- braços, botões, chapéu e luzinhas). Cada etapa pede bolas de neve e dá um prêmio fixo. Bolas de neve do dia: 1 grátis
-- e mais 1 por minijogo diferente jogado hoje (até 5). Quem conta as partidas é o servidor, pelos contadores de cada
-- minijogo. O boneco recomeça a cada temporada de Natal.
local SN = {}
SN.HQ = 2
SN.FREE = 1
SN.MAX_GAMES = 5
SN.STAGES = {
	{ ic = "⚪", name = "Base de neve", cost = 1, rew = { food = 3000 } },
	{ ic = "⚪", name = "Barriga", cost = 2, rew = { gems = 15 } },
	{ ic = "⛄", name = "Cabeça", cost = 2, rew = { items = { sp15 = 1 } } },
	{ ic = "👀", name = "Olhos de carvão", cost = 3, rew = { gold = 8000 } },
	{ ic = "🥕", name = "Nariz de cenoura", cost = 3, rew = { gems = 25 } },
	{ ic = "🧣", name = "Cachecol listrado", cost = 4, rew = { items = { sp60 = 1 } } },
	{ ic = "🌿", name = "Braços de galho", cost = 4, rew = { gems = 40 } },
	{ ic = "🔘", name = "Botões", cost = 5, rew = { items = { token = 1 } } },
	{ ic = "🎩", name = "Chapéu de general", cost = 5, rew = { gems = 60, items = { sp60 = 1 } } },
	{ ic = "✨", name = "Luzinhas de Natal", cost = 6, rew = { gems = 150, items = { sp480 = 1 } } },
}

-- temporada de Natal: dezembro conta para o ano dele, janeiro para o ano anterior
function SN.season(t: number): number
	local d = os.date("!*t", math.floor(t)) :: any
	return if d.month == 1 then d.year - 1 else d.year
end

function SN.totalCost(): number
	local n = 0
	for _, st in SN.STAGES do
		n += st.cost
	end
	return n
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	G.Snowman = SN
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "snow" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = SN.HQ, ic = "⛄", name = "Boneco de Neve Gigante", text = "No Natal, junte bolas de neve nos minijogos e monte um boneco de neve gigante na cidade!", go = "snow" })
	end

	local function st(s)
		local d = s.snowman
		if type(d) ~= "table" then
			d = { season = 0, stage = 0, prog = 0, day = 0, used = 0, total = 0 }
			s.snowman = d
		end
		local season = SN.season(G.now())
		if d.season ~= season then
			d.season, d.stage, d.prog = season, 0, 0
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used = day, 0
		end
		return d
	end
	G.snowState = st

	-- minijogos diferentes jogados hoje (os mesmos do Circuito do Dia)
	function G.snowGames(s): number
		local CI = G.Circuit
		if type(CI) ~= "table" then
			return 0
		end
		local n = 0
		for _, g in CI.GAMES do
			local fn = G[g.id .. "State"]
			if type(fn) == "function" then
				local d = fn(s)
				if ((d.used or 0) + (d.paid or 0)) > 0 then
					n += 1
				end
			end
		end
		return n
	end
	-- bolas de neve ganhas hoje e quantas ainda dá para usar
	function G.snowEarned(s): number
		return SN.FREE + math.min(SN.MAX_GAMES, G.snowGames(s))
	end
	function G.snowLeft(s): number
		local d = st(s)
		return math.max(0, G.snowEarned(s) - d.used)
	end
	function G.snowReady(s): number
		if not G.xmasOn() or G.castle(s) < SN.HQ then
			return 0
		end
		local d = st(s)
		return (d.stage < #SN.STAGES and G.snowLeft(s) > 0) and 1 or 0
	end

	A.snowAdd = function(s)
		if not G.xmasOn() then
			return "O Boneco de Neve só aparece no Natal"
		end
		if G.castle(s) < SN.HQ then
			return "O Boneco de Neve libera no QG " .. SN.HQ
		end
		local d = st(s)
		if d.stage >= #SN.STAGES then
			return "O boneco de neve já está pronto!"
		end
		if G.snowLeft(s) <= 0 then
			return "Sem bolas de neve agora: jogue minijogos para ganhar mais"
		end
		d.used += 1
		d.total += 1
		d.prog += 1
		local stage = SN.STAGES[d.stage + 1]
		local res: any = { stage = d.stage, prog = d.prog, done = false }
		if d.prog >= stage.cost then
			d.stage += 1
			d.prog = 0
			G.give(s, stage.rew)
			res.done, res.stage, res.prog, res.rew = true, d.stage, 0, stage.rew
			if d.stage == #SN.STAGES then
				emit(s, "⛄ O Boneco de Neve Gigante ficou pronto!", "good", true)
			end
		end
		return nil, res
	end

	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		if G.xmasOn() then
			local open = G.castle(s) >= SN.HQ
			local text
			if not open then
				text = "Libera no QG " .. SN.HQ
			else
				local d = st(s)
				if d.stage >= #SN.STAGES then
					text = "✔ Boneco de neve pronto!"
				else
					text = string.format("⛄ Etapa %d/%d · ❄️ %d bola(s) de neve", d.stage, #SN.STAGES, G.snowLeft(s))
				end
			end
			table.insert(list, { id = "snow", ic = "⛄", name = "Boneco de Neve Gigante", hq = SN.HQ, open = open, ready = open and G.snowReady(s) > 0, text = text })
		end
		return list
	end
end
