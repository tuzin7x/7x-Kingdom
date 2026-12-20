-- 7x Kingdom — Cofre do General (lógica pura, roda no servidor): adivinhe a senha de 4 luzes coloridas (6 cores,
-- sem repetir) em até 8 tentativas. A senha é sorteada AQUI e fica em s._safe (o cliente não recebe); a cada
-- tentativa o servidor responde quantas cores estão no lugar certo e quantas existem mas em outro lugar.
-- Menos tentativas = prêmio maior. Ao abrir, aparece uma curiosidade sobre códigos secretos da história.
local U = if script then require(script.Parent.Util) else require("./Util")

local SF = {}
SF.HQ = 5
SF.LEN = 4
SF.TRIES = 8
SF.FREE_DAY = 2
SF.EXTRA_GEMS, SF.MAX_EXTRA = 10, 3
SF.HINT_GEMS = 8 -- dica do espião: mostra uma luz certa no lugar certo (uma por cofre)
SF.COLORS = {
	{ id = "r", ic = "🔴", name = "Vermelho", col = "#e0483a" },
	{ id = "y", ic = "🟡", name = "Amarelo", col = "#f2c230" },
	{ id = "g", ic = "🟢", name = "Verde", col = "#3ab85a" },
	{ id = "b", ic = "🔵", name = "Azul", col = "#3a8ae0" },
	{ id = "p", ic = "🟣", name = "Roxo", col = "#9a5ad8" },
	{ id = "o", ic = "🟠", name = "Laranja", col = "#f08a2a" },
}
SF.BY_ID = {}
for _, c in SF.COLORS do
	SF.BY_ID[c.id] = c
end
SF.COMBOS = 360 -- 6 × 5 × 4 × 3
-- prêmio por tentativas usadas (ouro e comida × nível do QG)
SF.TIERS = {
	{ max = 3, name = "Arrombador Lendário", stars = 3, gold = 900, food = 900, gems = 25 },
	{ max = 5, name = "Espião Habilidoso", stars = 2, gold = 600, food = 600, gems = 10 },
	{ max = 8, name = "Cofre Aberto", stars = 1, gold = 350, food = 350, gems = 0 },
}
SF.LOSE = { gold = 100, food = 100 } -- consolação × QG
SF.TROPHIES = {
	{ n = 3, ic = "🥉", name = "Mão Leve", rew = { gems = 40, items = { sp15 = 2 } } },
	{ n = 15, ic = "🥈", name = "Decifrador", rew = { gems = 120, items = { token = 1 } } },
	{ n = 50, ic = "🥇", name = "Mestre dos Cofres", rew = { gems = 300, items = { token = 2, sp60 = 2 } } },
}
SF.FACTS = {
	"Na Segunda Guerra, matemáticos quebraram mensagens secretas usando algumas das primeiras máquinas de calcular.",
	"Soldados que falavam línguas indígenas raras mandavam recados por rádio que o inimigo não conseguia entender.",
	"Uma máquina de cifra famosa tinha rotores que mudavam o código a cada letra digitada.",
	"Pombos-correio levavam mensagens em tubinhos presos à pata, voando por cima das trincheiras.",
	"Tinta invisível feita de suco de limão só aparecia quando o papel era aquecido.",
	"Na Guerra Fria, espiões escondiam microfilmes dentro de moedas ocas.",
	"Uma linha direta de telefone foi criada entre duas grandes potências para evitar mal-entendidos.",
	"O código Morse usa só pontos e traços: SOS é ··· – – – ···.",
}

-- resposta para uma tentativa: luzes no lugar certo e cores certas em outro lugar
function SF.score(code: { string }, guess: { string }): (number, number)
	local exact, near = 0, 0
	for i = 1, SF.LEN do
		if guess[i] == code[i] then
			exact += 1
		elseif table.find(code, guess[i]) then
			near += 1
		end
	end
	return exact, near
end

function SF.makeCode(rnd: ((number, number) -> number)?): { string }
	local r = rnd or math.random
	local pool = {}
	for _, c in SF.COLORS do
		table.insert(pool, c.id)
	end
	local code = {}
	for _ = 1, SF.LEN do
		local k = r(1, #pool)
		table.insert(code, pool[k])
		table.remove(pool, k)
	end
	return code
end

-- tentativa válida: 4 cores conhecidas, sem repetir
function SF.valid(g: any): boolean
	if type(g) ~= "table" or #g ~= SF.LEN then
		return false
	end
	local seen = {}
	for i = 1, SF.LEN do
		local v = g[i]
		if type(v) ~= "string" or not SF.BY_ID[v] or seen[v] then
			return false
		end
		seen[v] = true
	end
	return true
end

function SF.tier(tries: number)
	for _, t in SF.TIERS do
		if tries <= t.max then
			return t
		end
	end
	return SF.TIERS[#SF.TIERS]
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	local ach = { id = "safe", name = "Cofre do General", text = "Cofres abertos: %s", stat = "safeOpened", tiers = { 3, 10, 30, 100 }, gems = { 10, 40, 100, 250 } }
	if not G.Data.ACH_BY_ID[ach.id] then
		table.insert(G.Data.ACHIEVEMENTS, ach)
		G.Data.ACH_BY_ID[ach.id] = ach
	end
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "safe" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = SF.HQ, ic = "🔐", name = "Cofre do General", text = "Descubra a senha de luzes coloridas com as pistas do servidor!", go = "safe" })
	end
	G.Safe = SF

	-- estado visível: play, guesses ({g, ex, near}), hint ({i, c}), opened, best, last (fim), tro
	local function st(s)
		local d = s.safe
		if type(d) ~= "table" then
			d = { day = 0, used = 0, paid = 0, play = false, guesses = {}, hint = nil, opened = 0, best = 0, tro = {}, last = nil, fact = 0 }
			s.safe = d
		end
		local day = G.dayNum()
		if d.day ~= day then
			d.day, d.used, d.paid = day, 0, 0
		end
		return d
	end
	G.safeState = st
	function G.safeFree(s): number
		return math.max(0, SF.FREE_DAY - st(s).used)
	end
	function G.safeLeft(s): number
		return SF.TRIES - #st(s).guesses
	end
	function G.safeReward(s, tries: number)
		local hq = math.max(1, G.castle(s))
		local t = SF.tier(tries)
		local r: any = { gold = t.gold * hq, food = t.food * hq }
		if t.gems > 0 then
			r.gems = t.gems
		end
		return r
	end
	function G.safeTrophies(s): number
		local d = st(s)
		local n = 0
		for i, t in SF.TROPHIES do
			if d.opened >= t.n and not d.tro[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.safeReady(s): number
		if G.castle(s) < SF.HQ then
			return 0
		end
		local d = st(s)
		return (d.play and 1 or G.safeFree(s)) + G.safeTrophies(s)
	end

	A.safeNew = function(s, a)
		if G.castle(s) < SF.HQ then
			return "O Cofre do General libera no QG " .. SF.HQ
		end
		local d = st(s)
		if d.play then
			return "Termine o cofre atual primeiro"
		end
		local paid = false
		if G.safeFree(s) <= 0 then
			if not (a and a.paid) then
				return "Sem cofres grátis hoje"
			end
			if d.paid >= SF.MAX_EXTRA then
				return string.format("Você já abriu os %d cofres extras de hoje", SF.MAX_EXTRA)
			end
			if (s.gems or 0) < SF.EXTRA_GEMS then
				return "Diamantes insuficientes"
			end
			s.gems -= SF.EXTRA_GEMS
			d.paid += 1
			paid = true
		else
			d.used += 1
		end
		s._safe = { code = SF.makeCode() }
		d.play, d.guesses, d.hint, d.last = true, {}, nil, nil
		return nil, { paid = paid }
	end

	local function finish(s, d, win: boolean)
		local h = s._safe
		local code = h and h.code or {}
		local tries = #d.guesses
		local rew
		if win then
			rew = G.safeReward(s, tries)
			d.opened += 1
			s.stats.safeOpened = d.opened
			d.best = if d.best == 0 then tries else math.min(d.best, tries)
			d.fact = d.fact % #SF.FACTS + 1
		else
			local hq = math.max(1, G.castle(s))
			rew = { gold = SF.LOSE.gold * hq, food = SF.LOSE.food * hq }
		end
		G.give(s, rew)
		local t = SF.tier(tries)
		d.play = false
		d.last = { win = win, tries = tries, code = code, rew = rew, stars = win and t.stars or 0, fact = win and d.fact or nil }
		s._safe = nil
		if win then
			emit(s, string.format("🔐 Cofre aberto em %d tentativa(s)!", tries), "good", t.stars >= 3)
		end
		return { done = true, win = win, tries = tries, code = code, rew = rew, stars = d.last.stars, fact = d.last.fact }
	end

	A.safeGuess = function(s, a)
		if G.castle(s) < SF.HQ then
			return "O Cofre do General libera no QG " .. SF.HQ
		end
		local d = st(s)
		local h = s._safe
		if not d.play or not h then
			return "Comece um cofre"
		end
		local g = a and a.g
		if not SF.valid(g) then
			return "Escolha 4 cores diferentes"
		end
		local guess = { g[1], g[2], g[3], g[4] }
		local ex, near = SF.score(h.code, guess)
		table.insert(d.guesses, { g = guess, ex = ex, near = near })
		local r: any = { ex = ex, near = near }
		if ex == SF.LEN then
			for k, v in finish(s, d, true) do
				r[k] = v
			end
		elseif #d.guesses >= SF.TRIES then
			for k, v in finish(s, d, false) do
				r[k] = v
			end
		end
		return nil, r
	end

	A.safeHint = function(s)
		local d = st(s)
		local h = s._safe
		if not d.play or not h then
			return "Comece um cofre"
		end
		if d.hint then
			return "Você já usou a dica deste cofre"
		end
		if (s.gems or 0) < SF.HINT_GEMS then
			return "Diamantes insuficientes"
		end
		-- revela uma posição que você ainda não acertou na última tentativa
		local last = d.guesses[#d.guesses]
		local opts = {}
		for i = 1, SF.LEN do
			if not (last and last.g[i] == h.code[i]) then
				table.insert(opts, i)
			end
		end
		if #opts == 0 then
			return "Você já sabe a senha!"
		end
		s.gems -= SF.HINT_GEMS
		local i = opts[math.random(1, #opts)]
		d.hint = { i = i, c = h.code[i] }
		return nil, { hint = d.hint }
	end

	A.safeTrophy = function(s, a)
		local i = a and a.i
		local t = type(i) == "number" and SF.TROPHIES[i]
		if not t then
			return "Troféu inválido"
		end
		local d = st(s)
		local key = tostring(i)
		if d.tro[key] then
			return "Você já pegou este troféu"
		end
		if d.opened < t.n then
			return string.format("Abra %d cofres", t.n)
		end
		d.tro[key] = true
		local rew = U.copy(t.rew)
		G.give(s, rew)
		emit(s, "🔐 Troféu " .. t.name .. "!", "good", true)
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open = G.castle(s) >= SF.HQ
		local d = st(s)
		local text
		if not open then
			text = "Libera no QG " .. SF.HQ
		elseif G.safeTrophies(s) > 0 then
			text = "🏆 Troféu do cofre pronto!"
		elseif d.play then
			text = string.format("🔐 Cofre em andamento · %d tentativa(s) restante(s)", G.safeLeft(s))
		elseif G.safeFree(s) > 0 then
			text = string.format("🔐 %d cofre(s) grátis hoje", G.safeFree(s))
		else
			text = "Volte amanhã para novos cofres"
		end
		table.insert(list, { id = "safe", ic = "🔐", name = "Cofre do General", hq = SF.HQ, open = open, ready = open and G.safeReady(s) > 0, text = text })
		return list
	end
end
