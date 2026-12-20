-- 7x Kingdom — Calendário do Advento (lógica pura, roda no servidor): de 1 a 24 de dezembro abre uma janelinha por dia,
-- de graça, com um prêmio fixo (sem sorteio). Janelas de dias que já passaram podem ser abertas até 31/12 pagando
-- diamantes. Quem abre as 24 ganha a Estrela do Advento. O calendário recomeça a cada dezembro.
local AD = {}
AD.HQ = 1
AD.LATE = 20 -- diamantes para abrir uma janela de um dia que já passou
AD.LAST = 24
-- prêmio fixo de cada janela (as janelas 6, 12, 18 e 24 são maiores)
AD.DOORS = {
	{ ic = "🍪", name = "Biscoitos de gengibre", rew = { food = 2000 } },
	{ ic = "🔩", name = "Caixa de aço", rew = { steel = 2000 } },
	{ ic = "⏱️", name = "Relógio de bolso", rew = { items = { sp15 = 1 } } },
	{ ic = "🛢️", name = "Barril de petróleo", rew = { oil = 1200 } },
	{ ic = "💎", name = "Saquinho de diamantes", rew = { gems = 10 } },
	{ ic = "🎖️", name = "Medalha de Natal", rew = { gems = 30, items = { sp60 = 1 } } },
	{ ic = "🪙", name = "Moedas de chocolate", rew = { gold = 600 } },
	{ ic = "📘", name = "Manual de tática", rew = { items = { xp1 = 2 } } },
	{ ic = "🍗", name = "Ceia de campanha", rew = { food = 4000 } },
	{ ic = "⏱️", name = "Relógio de parede", rew = { items = { sp60 = 1 } } },
	{ ic = "💎", name = "Meia de diamantes", rew = { gems = 15 } },
	{ ic = "📜", name = "Ordem de convocação", rew = { items = { token = 1 }, gems = 20 } },
	{ ic = "🔩", name = "Trenó de aço", rew = { steel = 4000 } },
	{ ic = "🪙", name = "Barra de ouro", rew = { items = { gold1 = 2 } } },
	{ ic = "🕯️", name = "Vela de inverno", rew = { items = { sp15 = 2 } } },
	{ ic = "💎", name = "Laço de diamantes", rew = { gems = 15 } },
	{ ic = "🛢️", name = "Tambor de combustível", rew = { oil = 2500 } },
	{ ic = "📕", name = "Diário de campanha", rew = { items = { xp5 = 1 }, gems = 30 } },
	{ ic = "🍫", name = "Chocolate quente", rew = { food = 6000 } },
	{ ic = "⏱️", name = "Cronômetro do QG", rew = { items = { sp60 = 2 } } },
	{ ic = "💎", name = "Pacote de diamantes", rew = { gems = 20 } },
	{ ic = "🛡️", name = "Cessar-fogo de Natal", rew = { items = { shield = 1 } } },
	{ ic = "🔔", name = "Sino dourado", rew = { gold = 1500, items = { sp60 = 1 } } },
	{ ic = "🎁", name = "Presente da Véspera", rew = { gems = 80, items = { sp480 = 1, token = 1 } } },
}
-- bônus por abrir as 24 janelas
AD.STAR = { gems = 150, items = { xp5 = 1 } }

-- ano do calendário e dia de dezembro (0 fora de dezembro)
function AD.today(t: number): (number, number)
	local d = os.date("!*t", math.floor(t)) :: any
	if d.month ~= 12 then
		return d.year, 0
	end
	return d.year, d.day
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	G.Advent = AD
	local listed = false
	for _, x in G.Data.UNLOCKS do
		if x.go == "advent" then
			listed = true
		end
	end
	if not listed then
		table.insert(G.Data.UNLOCKS, { hq = AD.HQ, ic = "🎄", name = "Calendário do Advento", text = "Em dezembro, abra uma janelinha por dia até a véspera de Natal e ganhe prêmios!", go = "advent" })
	end

	local function st(s)
		local d = s.advent
		if type(d) ~= "table" then
			d = { year = 0, open = {}, star = false }
			s.advent = d
		end
		local year = AD.today(G.now())
		if d.year ~= year then
			d.year, d.open, d.star = year, {}, false
		end
		if type(d.open) ~= "table" then
			d.open = {}
		end
		return d
	end
	G.adventState = st

	-- o calendário aparece de 1 a 31 de dezembro
	function G.adventOn(): boolean
		local _, day = AD.today(G.now())
		return day >= 1
	end
	-- situação de uma janela: "open" (já aberta), "today" (grátis hoje), "late" (dia que passou: paga), "locked" (futuro)
	function G.adventDoor(s, n: number): string
		local d = st(s)
		if d.open[tostring(n)] then
			return "open"
		end
		local _, day = AD.today(G.now())
		if n == day then
			return "today"
		elseif n < day then
			return "late"
		end
		return "locked"
	end
	function G.adventCount(s): number
		local d = st(s)
		local n = 0
		for i = 1, AD.LAST do
			if d.open[tostring(i)] then
				n += 1
			end
		end
		return n
	end
	function G.adventReady(s): number
		if not G.adventOn() or G.castle(s) < AD.HQ then
			return 0
		end
		local _, day = AD.today(G.now())
		if day <= AD.LAST and G.adventDoor(s, day) == "today" then
			return 1
		end
		return 0
	end

	A.adventOpen = function(s, args)
		if not G.adventOn() then
			return "O Calendário do Advento só aparece em dezembro"
		end
		if G.castle(s) < AD.HQ then
			return "O Calendário do Advento libera no QG " .. AD.HQ
		end
		local n = tonumber(args.n)
		if not n or n ~= math.floor(n) or n < 1 or n > AD.LAST then
			return "Janela inválida"
		end
		local state = G.adventDoor(s, n)
		if state == "open" then
			return "Essa janela já foi aberta"
		elseif state == "locked" then
			return "Essa janela abre no dia " .. n .. " de dezembro"
		end
		local paid = 0
		if state == "late" then
			if s.gems < AD.LATE then
				return "Diamantes insuficientes"
			end
			s.gems -= AD.LATE
			paid = AD.LATE
		end
		local d = st(s)
		d.open[tostring(n)] = true
		local door = AD.DOORS[n]
		G.give(s, door.rew)
		local res: any = { n = n, rew = door.rew, paid = paid, star = false }
		if not d.star and G.adventCount(s) >= AD.LAST then
			d.star = true
			G.give(s, AD.STAR)
			res.star = true
			emit(s, "⭐ Você abriu as 24 janelas e ganhou a Estrela do Advento!", "good", true)
		end
		return nil, res
	end

	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		if G.adventOn() then
			local open = G.castle(s) >= AD.HQ
			local text
			if not open then
				text = "Libera no QG " .. AD.HQ
			else
				local _, day = AD.today(G.now())
				if G.adventReady(s) > 0 then
					text = string.format("🎁 Janela %d pronta para abrir!", day)
				else
					text = string.format("🎄 %d/%d janelas abertas", G.adventCount(s), AD.LAST)
				end
			end
			table.insert(list, { id = "advent", ic = "🎄", name = "Calendário do Advento", hq = AD.HQ, open = open, ready = open and G.adventReady(s) > 0, text = text })
		end
		return list
	end
end
