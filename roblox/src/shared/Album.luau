-- 7x Kingdom — Álbum de Figurinhas da Guerra (lógica pura, roda no servidor). 32 figurinhas em 4 páginas
-- (tanques, aviões, navios e lugares históricos), cada uma com uma curiosidade. Pacotes de 3: um grátis a
-- cada 8 horas ou comprado com diamantes. O servidor sorteia a raridade (chances no painel) e a figurinha;
-- repetidas viram pontos de troca para escolher as que faltam. Página completa e álbum completo dão prêmio.
local U = if script then require(script.Parent.Util) else require("./Util")

local AL = {}
AL.HQ = 3
AL.FREE_EVERY = 8 * 3600
AL.PACK = 3 -- figurinhas por pacote
AL.PACK_GEMS = 80
-- raridades: w = peso do sorteio de cada figurinha do pacote; pts = pontos de troca de uma repetida;
-- cost = pontos para trocar por uma que falta
AL.RAR = {
	{ k = 1, name = "Comum", w = 70, pts = 1, cost = 10, col = "#8fa3bf" },
	{ k = 2, name = "Rara", w = 25, pts = 3, cost = 30, col = "#b07ae0" },
	{ k = 3, name = "Lendária", w = 5, pts = 10, cost = 80, col = "#ffcf5a" },
}
AL.PAGES = {
	{ name = "Tanques", ic = "🛡️", rew = { gems = 100, items = { sp60 = 1 } } },
	{ name = "Aviões", ic = "✈️", rew = { gems = 150, items = { sp60 = 2 } } },
	{ name = "Navios", ic = "⚓", rew = { gems = 200, items = { token = 1 } } },
	{ name = "Lugares", ic = "🗺️", rew = { gems = 250, items = { token = 1, sp60 = 2 } } },
}
AL.ALL_REW = { gems = 1000, items = { token = 5 } }
-- figurinhas: p = página, r = raridade, ic = desenho, fact = curiosidade do verso
AL.CARDS = {
	{ id = "t1", p = 1, r = 1, ic = "🚜", name = "Renault FT", fact = "Primeiro tanque com a torre que gira 360 graus, em 1917." },
	{ id = "t2", p = 1, r = 1, ic = "🛡️", name = "Mark IV", fact = "Tanque losango da 1ª Guerra: as esteiras davam a volta no casco inteiro." },
	{ id = "t3", p = 1, r = 1, ic = "🪖", name = "M4 Sherman", fact = "Mais de 49 mil foram fabricados durante a 2ª Guerra." },
	{ id = "t4", p = 1, r = 1, ic = "⚙️", name = "Panzer IV", fact = "Ficou em produção durante toda a 2ª Guerra, recebendo canhões cada vez maiores." },
	{ id = "t5", p = 1, r = 2, ic = "❄️", name = "T-34", fact = "Blindagem inclinada e esteiras largas para andar na neve e na lama." },
	{ id = "t6", p = 1, r = 2, ic = "🐯", name = "Tiger I", fact = "Pesava cerca de 57 toneladas e tinha blindagem muito grossa." },
	{ id = "t7", p = 1, r = 2, ic = "🏰", name = "Centurion", fact = "Tanque britânico de 1945 que serviu em vários países por décadas." },
	{ id = "t8", p = 1, r = 3, ic = "🌟", name = "M48 Patton", fact = "Tanque da Guerra Fria com um telêmetro para medir a distância do alvo." },
	{ id = "a1", p = 2, r = 1, ic = "🛩️", name = "Sopwith Camel", fact = "Biplano da 1ª Guerra, rápido nas curvas e difícil de pilotar." },
	{ id = "a2", p = 2, r = 1, ic = "🔺", name = "Fokker Dr.I", fact = "Triplano de três asas, famoso pela pintura vermelha." },
	{ id = "a3", p = 2, r = 1, ic = "🛫", name = "Il-2 Sturmovik", fact = "Avião de ataque com a cabine protegida por uma banheira de aço." },
	{ id = "a4", p = 2, r = 1, ic = "🛬", name = "B-17", fact = "Bombardeiro de quatro motores apelidado de Fortaleza Voadora." },
	{ id = "a5", p = 2, r = 2, ic = "🦅", name = "Spitfire", fact = "Caça de asas elípticas, símbolo da Batalha da Inglaterra em 1940." },
	{ id = "a6", p = 2, r = 2, ic = "🐎", name = "P-51 Mustang", fact = "Tinha tanque de combustível para escoltar bombardeiros por longas distâncias." },
	{ id = "a7", p = 2, r = 2, ic = "🌀", name = "A6M Zero", fact = "Caça leve e ágil, com alcance muito grande para a época." },
	{ id = "a8", p = 2, r = 3, ic = "⚡", name = "MiG-15", fact = "Caça a jato com asas em flecha, estrela dos céus da Guerra Fria." },
	{ id = "n1", p = 3, r = 1, ic = "🚢", name = "Navio Liberty", fact = "Cargueiros feitos em série: um chegou a ser montado em menos de 5 dias." },
	{ id = "n2", p = 3, r = 1, ic = "🐟", name = "Submarino Tipo VII", fact = "O submarino mais fabricado da 2ª Guerra, com cerca de 700 unidades." },
	{ id = "n3", p = 3, r = 1, ic = "🇧🇷", name = "Encouraçado Minas Geraes", fact = "Quando chegou ao Brasil, em 1910, era um dos navios mais poderosos do mundo." },
	{ id = "n4", p = 3, r = 1, ic = "🧊", name = "Quebra-gelo Lenin", fact = "O primeiro navio de superfície movido a energia nuclear, de 1959." },
	{ id = "n5", p = 3, r = 2, ic = "⚓", name = "HMS Dreadnought", fact = "Revolucionou os encouraçados em 1906: todos os canhões grandes e motor a turbina." },
	{ id = "n6", p = 3, r = 2, ic = "🦈", name = "Bismarck", fact = "Encouraçado alemão de 1940, um dos maiores navios da Europa." },
	{ id = "n7", p = 3, r = 2, ic = "🛳️", name = "USS Enterprise", fact = "Porta-aviões que lutou em quase todas as grandes batalhas do Pacífico." },
	{ id = "n8", p = 3, r = 3, ic = "🗻", name = "Yamato", fact = "O encouraçado mais pesado já construído, com canhões de 46 cm." },
	{ id = "l1", p = 4, r = 1, ic = "🪵", name = "Trincheiras do Somme", fact = "Na 1ª Guerra, soldados viviam meses em trincheiras cavadas na terra." },
	{ id = "l2", p = 4, r = 1, ic = "🏖️", name = "Praias da Normandia", fact = "Em 6 de junho de 1944, o Dia D, tropas desembarcaram em cinco praias." },
	{ id = "l3", p = 4, r = 1, ic = "🌉", name = "Ponte de Remagen", fact = "Em 1945, a última ponte de pé sobre o rio Reno foi tomada intacta." },
	{ id = "l4", p = 4, r = 1, ic = "🌺", name = "Pearl Harbor", fact = "Base naval no Havaí atacada em 7 de dezembro de 1941." },
	{ id = "l5", p = 4, r = 2, ic = "⛰️", name = "Monte Castelo", fact = "A Força Expedicionária Brasileira conquistou o monte na Itália em fevereiro de 1945." },
	{ id = "l6", p = 4, r = 2, ic = "🏭", name = "Stalingrado", fact = "Uma das maiores batalhas da história, no inverno de 1942 a 1943." },
	{ id = "l7", p = 4, r = 2, ic = "🔐", name = "Bletchley Park", fact = "Casa inglesa onde especialistas decifravam códigos secretos." },
	{ id = "l8", p = 4, r = 3, ic = "🧱", name = "Muro de Berlim", fact = "Dividiu a cidade de 1961 a 1989, quando foi derrubado pelo povo." },
}
AL.BY_ID = {}
for _, c in AL.CARDS do
	AL.BY_ID[c.id] = c
end

return function(G: any)
	local A = G.actions
	local emit = G.emit
	G.Album = AL

	local function st(s)
		local d = s.album
		if type(d) ~= "table" then
			d = { have = {}, pts = 0, next = 0, pages = {}, all = false, packs = 0 }
			s.album = d
		end
		return d
	end
	G.albumState = st
	-- chance de cada raridade e de uma figurinha específica dessa raridade
	function G.albumOdds(): { number }
		return G.digOdds(AL.RAR)
	end
	function G.albumCardOdds(id: string): number
		local c = AL.BY_ID[id]
		if not c then
			return 0
		end
		local n = 0
		for _, x in AL.CARDS do
			if x.r == c.r then
				n += 1
			end
		end
		return G.albumOdds()[c.r] / n
	end
	function G.albumOwned(s): number
		local n = 0
		for _, c in AL.CARDS do
			if (st(s).have[c.id] or 0) > 0 then
				n += 1
			end
		end
		return n
	end
	function G.albumPageDone(s, p: number): boolean
		local d = st(s)
		for _, c in AL.CARDS do
			if c.p == p and (d.have[c.id] or 0) <= 0 then
				return false
			end
		end
		return true
	end
	function G.albumFreeIn(s): number
		return math.max(0, (st(s).next or 0) - G.now())
	end
	-- coisas para resgatar (pacote grátis, página ou álbum completos)
	function G.albumReady(s): number
		if G.castle(s) < AL.HQ then
			return 0
		end
		local d = st(s)
		local n = G.albumFreeIn(s) <= 0 and 1 or 0
		for p = 1, #AL.PAGES do
			if not d.pages[tostring(p)] and G.albumPageDone(s, p) then
				n += 1
			end
		end
		if not d.all and G.albumOwned(s) == #AL.CARDS then
			n += 1
		end
		return n
	end

	local function roll(s)
		local d = st(s)
		local out = {}
		for i = 1, AL.PACK do
			local r = G.digPick(AL.RAR).k
			local pool = {}
			for _, c in AL.CARDS do
				if c.r == r then
					table.insert(pool, c)
				end
			end
			local c = pool[math.random(1, #pool)]
			local had = d.have[c.id] or 0
			d.have[c.id] = had + 1
			local dup = had > 0
			if dup then
				d.pts = (d.pts or 0) + AL.RAR[r].pts
			end
			out[i] = { id = c.id, dup = dup }
		end
		d.packs = (d.packs or 0) + 1
		s.stats.albumPacks = (s.stats.albumPacks or 0) + 1
		s.stats.albumCards = G.albumOwned(s)
		return out
	end

	-- abrir pacote: grátis quando o tempo deixa, senão com diamantes (a = { paid = true })
	A.albumPack = function(s, a)
		if G.castle(s) < AL.HQ then
			return "O Álbum de Figurinhas libera no QG " .. AL.HQ
		end
		local d = st(s)
		local paid = a and a.paid == true
		if not paid then
			if G.albumFreeIn(s) > 0 then
				return "Próximo pacote grátis em " .. U.fmtTime(G.albumFreeIn(s))
			end
			d.next = G.now() + AL.FREE_EVERY
		else
			if s.gems < AL.PACK_GEMS then
				return "Diamantes insuficientes"
			end
			s.gems -= AL.PACK_GEMS
		end
		local cards = roll(s)
		local best = 1
		for _, x in cards do
			best = math.max(best, AL.BY_ID[x.id].r)
		end
		if best == 3 then
			emit(s, "🌟 Figurinha lendária no pacote!", "good")
		end
		return nil, { cards = cards, pts = d.pts }
	end

	-- trocar pontos por uma figurinha que falta
	A.albumTrade = function(s, a)
		if G.castle(s) < AL.HQ then
			return "O Álbum de Figurinhas libera no QG " .. AL.HQ
		end
		local c = a and type(a.id) == "string" and AL.BY_ID[a.id]
		if not c then
			return "Figurinha inválida"
		end
		local d = st(s)
		if (d.have[c.id] or 0) > 0 then
			return "Você já tem esta figurinha"
		end
		local cost = AL.RAR[c.r].cost
		if (d.pts or 0) < cost then
			return string.format("Faltam pontos de troca (%d/%d)", d.pts or 0, cost)
		end
		d.pts -= cost
		d.have[c.id] = 1
		s.stats.albumCards = G.albumOwned(s)
		emit(s, "📒 Figurinha colada: " .. c.name, "good")
		return nil, { id = c.id }
	end

	-- prêmio de página completa (p = 1..4) ou do álbum inteiro (p = 0)
	A.albumClaim = function(s, a)
		local p = a and a.p
		local d = st(s)
		if p == 0 then
			if d.all then
				return "Prêmio do álbum já resgatado"
			end
			if G.albumOwned(s) < #AL.CARDS then
				return "Complete o álbum inteiro primeiro"
			end
			d.all = true
			local rew = U.copy(AL.ALL_REW)
			G.give(s, rew)
			emit(s, "📒 Álbum de Figurinhas completo!", "good", true)
			if G.announce then
				G.announce(s, "📒 " .. s.name .. " completou o Álbum de Figurinhas da Guerra!")
			end
			return nil, { rew = rew }
		end
		local pg = type(p) == "number" and AL.PAGES[p]
		if not pg then
			return "Página inválida"
		end
		local key = tostring(p)
		if d.pages[key] then
			return "Prêmio desta página já resgatado"
		end
		if not G.albumPageDone(s, p) then
			return "Complete a página primeiro"
		end
		d.pages[key] = true
		local rew = U.copy(pg.rew)
		G.give(s, rew)
		emit(s, "📒 Página " .. pg.name .. " completa!", "good")
		return nil, { rew = rew }
	end

	-- Central de Atividades
	local baseAct = G.activities
	G.activities = function(s)
		local list = baseAct(s)
		local open_ = G.castle(s) >= AL.HQ
		local text
		if not open_ then
			text = "Abre no QG " .. AL.HQ
		elseif G.albumFreeIn(s) <= 0 then
			text = "🎁 Pacote grátis pronto!"
		else
			text = string.format("%d/%d figurinhas · grátis em %s", G.albumOwned(s), #AL.CARDS, U.fmtTime(G.albumFreeIn(s)))
		end
		table.insert(list, { id = "album", ic = "📒", name = "Álbum de Figurinhas", hq = AL.HQ, open = open_, ready = G.albumReady(s) > 0, text = text })
		return list
	end
end
