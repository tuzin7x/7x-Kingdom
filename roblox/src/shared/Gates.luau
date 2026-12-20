-- 7x Kingdom — portões por nível do QG (onboarding) e bandeiras do MVP (lógica pura, roda no servidor).
--   • QG 1–4: base, 4 recursos, prédios essenciais, 1 marcha, comandante inicial, missões e loja.
--   • QG 5–8: Centro de Pesquisa, Arsenal, Forja, aliança básica e inimigos fortes do mapa (Nv 4+).
--   • QG 9+: Fortes e Capital, Guerra das Nações, VIP completo, Passe, eventos sazonais, quiz e mascotes.
--   • Desligados por bandeira (corte do MVP, o código fica): minijogos casuais soltos do 4X.
-- O servidor recusa as ações de um recurso trancado ("… libera no QG 5"); nada do save é apagado e
-- quem já usava um recurso antes desta regra (laboratório construído, aliança, mascote) continua usando.
-- Carregado por último no Systems.luau: embrulha as ações que os outros módulos já registraram.
local Data = if script then require(script.Parent.Data) else require("./Data")

local GT = {}

-- id = recurso · hq = nível do QG · name = nome mostrado · hub = id na Central de Atividades / painel do
-- cliente · acts = ações recusadas enquanto trancado · ready = funções de aviso (bolinha) que zeram
-- enquanto trancado · off = desligado por bandeira (minijogo cortado do MVP)
GT.FEATURES = {
	-- QG 1–4: sempre ligados
	{ id = "base", hq = 1, name = "Base", hub = "base" },
	{ id = "food", hq = 1, name = "Comida", hub = "base" },
	{ id = "steel", hq = 1, name = "Aço", hub = "base" },
	{ id = "oil", hq = 1, name = "Petróleo", hub = "base" },
	{ id = "gold", hq = 1, name = "Ouro", hub = "base" },
	{ id = "build", hq = 1, name = "Prédios essenciais", hub = "base" },
	{ id = "march", hq = 1, name = "Marcha", hub = "map" },
	{ id = "heroes", hq = 1, name = "Comandante inicial", hub = "heroes" },
	{ id = "army", hq = 1, name = "Exército", hub = "army" },
	{ id = "quests", hq = 1, name = "Missões", hub = "quests" },
	{ id = "missions", hq = 1, name = "Missões diárias", hub = "missions" },
	{ id = "shop", hq = 1, name = "Loja", hub = "shop" },
	{ id = "mail", hq = 1, name = "Correio", hub = "mail" },
	{ id = "campaign", hq = 1, name = "Campanha", hub = "campaign" },
	-- QG 5–8
	{ id = "research", hq = 5, name = "Centro de Pesquisa", hub = "research", acts = { "research" } },
	{ id = "arsenal", hq = 5, name = "Arsenal", hub = "arsenal" },
	{ id = "forge", hq = 5, name = "Forja de Campanha", hub = "forge" },
	{ id = "alliance", hq = 5, name = "Aliança", hub = "alliance", acts = { "joinAlliance" } },
	{ id = "militia", hq = 5, name = "Inimigos fortes do mapa (Nv 4+)" },
	-- QG 9+
	{ id = "forts", hq = 9, name = "Fortes e Capital" },
	{ id = "nwar", hq = 9, name = "Guerra das Nações", hub = "nwar", acts = { "nwChest", "nwClaim" } },
	{ id = "vip", hq = 9, name = "VIP completo", hub = "vip", acts = { "claimVipChest" } },
	{ id = "pass", hq = 9, name = "Passe de Guerra", hub = "pass", acts = { "passClaim", "passBuyLevel" }, ready = { "passReady" } },
	{ id = "quiz", hq = 9, name = "Quiz da Academia Militar", hub = "quiz", acts = { "quiz" }, ready = { "quizReady" } },
	{ id = "mascots", hq = 9, name = "Mascotes de Guerra", hub = "mascots", acts = { "mascotAdopt", "mascotFeed", "mascotPlay", "mascotSet" }, ready = { "mascotReady" } },
	{ id = "xmas", hq = 9, name = "Natal", hub = "xmas", ev = true, acts = { "xmasGift" }, ready = { "xmasReady" } },
	{ id = "advent", hq = 9, name = "Calendário do Advento", hub = "advent", ev = true, acts = { "adventOpen" }, ready = { "adventReady" } },
	{ id = "snow", hq = 9, name = "Boneco de Neve Gigante", hub = "snow", ev = true, acts = { "snowAdd" }, ready = { "snowReady" } },
	{ id = "sleigh", hq = 9, name = "Trenó de Natal", hub = "sleigh", ev = true, acts = { "sleighCatch" }, ready = { "sleighReady" } },
	{ id = "newyear", hq = 9, name = "Réveillon do Reino", hub = "newyear", ev = true, acts = { "nyChest", "nyLaunch" } },
	{ id = "fest", hq = 9, name = "Festival da Vitória", hub = "fest", ev = true, acts = { "festClaim", "festLaunch" }, ready = { "festReady" } },
	{ id = "srain", hq = 9, name = "Chuva de Suprimentos", hub = "srain", ev = true, acts = { "rainSend" }, ready = { "rainReady" } },
	{ id = "zep", hq = 9, name = "Dirigível Colosso", hub = "zep", ev = true, acts = { "zepBox", "zepClaim", "zepFire" }, ready = { "zepReady" } },
	{ id = "hist", hq = 9, name = "Datas Históricas", hub = "hist", ev = true, acts = { "histGift" }, ready = { "histReady" } },
	-- desligados por bandeira: minijogos casuais soltos do 4X (o código continua no projeto)
	{ id = "fishing", off = true, hq = 1, name = "Pescaria do Porto", hub = "fishing", acts = { "fishCast", "fishTrophy" }, ready = { "fishReady" } },
	{ id = "garden", off = true, hq = 1, name = "Horta da Vitória", hub = "garden", acts = { "gardenHarvest", "gardenHarvestAll", "gardenPlant", "gardenTrophy", "gardenWater" }, ready = { "gardenReady" } },
	{ id = "damas", off = true, hq = 1, name = "Damas do Quartel", hub = "damas", acts = { "damasPlay", "damasQuit", "damasStart", "damasTrophy" }, ready = { "damasReady" } },
	{ id = "reversi", off = true, hq = 1, name = "Cerco das Fichas", hub = "reversi", acts = { "reversiPlay", "reversiQuit", "reversiStart", "reversiTrophy" }, ready = { "reversiReady" } },
	{ id = "sudoku", off = true, hq = 1, name = "Enigma dos Brasões", hub = "sudoku", acts = { "sudoNew", "sudoPlace", "sudoQuit", "sudoTrophy" }, ready = { "sudokuReady" } },
	{ id = "navy", off = true, hq = 1, name = "Batalha Naval do Almirantado", hub = "navy", acts = { "navyFire", "navyQuit", "navyScan", "navyShuffle", "navyStart", "navyTrophy" }, ready = { "navyReady" } },
	{ id = "memo", off = true, hq = 1, name = "Memória do Quartel", hub = "memo", acts = { "memoFlip", "memoNew", "memoTrophy" }, ready = { "memoReady" } },
	{ id = "puzzle", off = true, hq = 1, name = "Quebra-Cabeça do Cartógrafo", hub = "puzzle", acts = { "puzzleMove", "puzzleNew", "puzzleQuit", "puzzleTrophy" }, ready = { "puzzleReady" } },
	{ id = "pipe", off = true, hq = 1, name = "Oleoduto do Reino", hub = "pipe", acts = { "pipeNew", "pipeQuit", "pipeTrophy", "pipeTurn" }, ready = { "pipeReady" } },
	{ id = "lights", off = true, hq = 1, name = "Luzes da Árvore", hub = "lights", acts = { "lightsNew", "lightsQuit", "lightsStar", "lightsTap", "lightsTrophy" }, ready = { "lightsReady" } },
	{ id = "mosaic", off = true, hq = 1, name = "Mosaico Secreto", hub = "mosaic", acts = { "mosaicAlbum", "mosaicMark", "mosaicNew", "mosaicQuit", "mosaicTrophy" }, ready = { "mosaicReady" } },
	{ id = "jam", off = true, hq = 1, name = "Pátio Travado", hub = "jam", acts = { "jamMove", "jamNew", "jamQuit", "jamReset", "jamTrophy" }, ready = { "jamReady" } },
	{ id = "crates", off = true, hq = 1, name = "Torres do Depósito", hub = "crates", acts = { "cratesMove", "cratesNew", "cratesQuit", "cratesTrophy" }, ready = { "cratesReady" } },
	{ id = "bingo", off = true, hq = 1, name = "Bingo do Quartel", hub = "bingo", acts = { "bingoBuy", "bingoDraw", "bingoTrophy" }, ready = { "bingoReady" } },
	{ id = "safe", off = true, hq = 1, name = "Cofre do General", hub = "safe", acts = { "safeGuess", "safeHint", "safeNew", "safeTrophy" }, ready = { "safeReady" } },
	{ id = "glide", off = true, hq = 1, name = "Concurso de Aeromodelos", hub = "glide", acts = { "glideBuy", "glideThrow", "glideTrophy" }, ready = { "glideReady" } },
	{ id = "derby", off = true, hq = 1, name = "Grande Prêmio da Cavalaria", hub = "derby", acts = { "derbyBet", "derbyTrophy" }, ready = { "derbyReady" } },
	{ id = "hill", off = true, hq = 1, name = "Bandeiras na Colina", hub = "hill", acts = { "hillDrop", "hillQuit", "hillStart", "hillTrophy" }, ready = { "hillReady" } },
	{ id = "duel", off = true, hq = 1, name = "Duelo Tático", hub = "duel", acts = { "duelPlay", "duelStart", "duelTrophy" }, ready = { "duelReady" } },
	{ id = "maze", off = true, hq = 1, name = "Labirinto das Trincheiras", hub = "maze", acts = { "mazeDoor", "mazeRestart" }, ready = { "mazeReady" } },
	{ id = "snowball", off = true, hq = 1, name = "Guerra de Bolas de Neve", hub = "snowball", acts = { "snowballMedal", "snowballStart", "snowballThrow" }, ready = { "snowballReady" } },
	{ id = "merge", off = true, hq = 1, name = "Linha de Montagem", hub = "merge", acts = { "mergeMove", "mergeNew", "mergeStop", "mergeTrophy" }, ready = { "mergeReady" } },
	{ id = "inventos", off = true, hq = 1, name = "Laboratório de Inventos", hub = "lab", acts = { "labExtra", "labHint", "labMix", "labTrophy" }, ready = { "labReady" } },
	{ id = "spy", off = true, hq = 1, name = "Caça ao Espião", hub = "spy", acts = { "spyAccuse", "spyClue", "spyNew", "spyTrophy" }, ready = { "spyReady" } },
	{ id = "lift", off = true, hq = 1, name = "Voos para Berlim", hub = "lift", acts = { "liftClaim", "liftLand", "liftSend", "liftTrophy" }, ready = { "liftReady" } },
	{ id = "rally", off = true, hq = 1, name = "Rali Pequim–Paris", hub = "rally", acts = { "rallyNew", "rallyStage", "rallyTrophy", "rallyUp" }, ready = { "rallyReady" } },
	{ id = "truce", off = true, hq = 1, name = "Futebol da Trégua", hub = "truce", acts = { "truceCup", "truceKick", "truceStart" }, ready = { "truceReady" } },
	{ id = "circuit", off = true, hq = 1, name = "Circuito do Dia", hub = "circuit", acts = { "circuitClaim" }, ready = { "circuitReady" } },
	{ id = "flak", off = true, hq = 1, name = "Defesa Antiaérea", hub = "flak", acts = { "flakEnd", "flakStart" }, ready = { "flakReady" } },
	{ id = "sea", off = true, hq = 1, name = "Caça aos Submarinos", hub = "sea", acts = { "seaFire", "seaNew" }, ready = { "seaReady" } },
}
GT.BY_ID = {}
GT.BY_HUB = {} -- id da Central de Atividades / "go" dos avisos de desbloqueio → recurso
GT.BY_ACT = {} -- ação → recurso
for _, f in GT.FEATURES do
	GT.BY_ID[f.id] = f
	-- só recursos com portão entram (os do QG 1 estão sempre ligados)
	if f.hub and (f.hq > 1 or f.off) then
		GT.BY_HUB[f.hub] = f
	end
	for _, a in f.acts or {} do
		GT.BY_ACT[a] = f.id
	end
end
-- botões laterais do HUD que não têm o mesmo nome do recurso
GT.SIDE = { pass = "pass", vip = "vip", xmas = "xmas", hist = "hist", nwar = "nwar", mascots = "mascots", research = "research", alliance = "alliance", arsenal = "arsenal" }
-- quem já usava o recurso antes desta regra continua usando (save antigo abaixo do nível)
GT.GRAND = {
	research = function(s): boolean
		return type(s.b) == "table" and type(s.b.lab) == "table" and (tonumber(s.b.lab.lvl) or 0) >= 1
	end,
	alliance = function(s): boolean
		return type(s.alliance) == "string"
	end,
	mascots = function(s): boolean
		return type(s.masc) == "table" and type(s.masc.active) == "string" and s.masc.active ~= ""
	end,
}
GT.MILITIA_LVL = 4 -- inimigos do mapa a partir deste nível pedem o recurso "militia"
-- avisos de desbloqueio novos (os dos recursos trancados mudam de nível; os desligados somem)
GT.UNLOCKS = {
	{ hq = 5, ic = "🪖", name = "Arsenal", text = "Construa o Arsenal e forje equipamentos para todo o exército: 8 espaços, raridades, insígnias e conjuntos rápidos.", go = "arsenal" },
	{ hq = 5, ic = "🔬", name = "Centro de Pesquisa", text = "Construa o Centro de Pesquisa e desenvolva tecnologias para a economia e o exército.", go = "research" },
	{ hq = 5, ic = "🤝", name = "Aliança", text = "Entre em uma aliança: ajuda nas filas, chat e tecnologia da aliança.", go = "alliance" },
	{ hq = 5, ic = "⚔️", name = "Inimigos fortes", text = "Comboios de Saqueadores, Bunkers e Colossos (Nv 4+) aceitam o seu ataque.", go = "none" },
	{ hq = 9, ic = "🏰", name = "Fortes e Capital", text = "Conquiste Fortes e a Capital: bônus de território para você e a sua aliança.", go = "none" },
	{ hq = 9, ic = "👑", name = "VIP completo", text = "Baú VIP diário e ofertas VIP.", go = "shop" },
	{ hq = 9, ic = "🎖️", name = "Passe de Guerra", text = "Temporada com prêmios grátis e Premium.", go = "shop" },
}

-- ordem nova das missões 12 a 17 (antes: lab, pesquisa, aliança, 300 tropas, 5 vitórias, QG 5).
-- Pesquisa e aliança só abrem no QG 5, então elas vêm depois da missão do QG 5.
GT.QUEST_V = 2
GT.QUEST_OLD_AT = { [12] = 15, [13] = 16, [14] = 17, [15] = 12, [16] = 13, [17] = 14 } -- posição nova → posição antiga

return function(G: any)
	local A = G.actions
	G.Gates = GT

	function G.featureHq(id: string): number
		local f = GT.BY_ID[id]
		return f and f.hq or 1
	end
	function G.featureOff(id: string): boolean
		local f = GT.BY_ID[id]
		return f ~= nil and f.off == true
	end
	-- recurso ligado para este jogador? (id desconhecido = ligado)
	function G.featureOn(s, id: string): boolean
		local f = GT.BY_ID[id]
		if not f then
			return true
		end
		if G.allFeatures == true or (type(s) == "table" and s.devAll == true) then
			return true
		end
		if f.off then
			return false
		end
		if G.castle(s) >= f.hq then
			return true
		end
		local gf = GT.GRAND[id]
		return gf ~= nil and gf(s)
	end
	-- texto do cadeado ("Centro de Pesquisa libera no QG 5") ou nil quando ligado
	function G.featureErr(s, id: string): string?
		if G.featureOn(s, id) then
			return nil
		end
		local f = GT.BY_ID[id]
		if f.off then
			return f.name .. " está desativado nesta versão"
		end
		return f.name .. " libera no QG " .. f.hq
	end
	function G.featureLockText(id: string): string
		local f = GT.BY_ID[id]
		if not f then
			return ""
		end
		return f.off and "Desativado nesta versão" or ("Libera no QG " .. f.hq)
	end
	-- lista para o cliente: { id, name, hq, on, off, hub }
	function G.featureList(s)
		local out = {}
		for _, f in GT.FEATURES do
			table.insert(out, { id = f.id, name = f.name, hq = f.hq, on = G.featureOn(s, f.id), off = f.off == true, hub = f.hub })
		end
		return out
	end
	-- recurso de um id de painel/Central de Atividades (nil = sem portão)
	function G.featureOfHub(hub: string): string?
		local f = GT.BY_HUB[hub]
		return f and f.id or nil
	end
	-- bolinha vermelha de um atalho/aba: nunca em recurso trancado ou desligado
	function G.sideDotAllowed(s, id: string): boolean
		local fid = GT.SIDE[id] or (GT.BY_ID[id] and id) or G.featureOfHub(id)
		if not fid then
			return true
		end
		return G.featureOn(s, fid)
	end
	-- o alvo de uma marcha de ataque está liberado? (Fortes no QG 9, inimigos Nv 4+ no QG 5)
	function G.gateTarget(s, o, mtype: any): string?
		if type(o) ~= "table" or mtype == "gather" then
			return nil
		end
		if o.k == "fort" then
			return G.featureErr(s, "forts")
		elseif o.k == "mon" and (tonumber(o.lvl) or 0) >= GT.MILITIA_LVL then
			return G.featureErr(s, "militia")
		end
		return nil
	end
	-- operações da aliança de jogadores (servidor): criar/entrar no QG 5, reunião contra Forte no QG 9
	function G.allyOpGate(s, op: any): string?
		if op == "create" or op == "join" then
			return G.featureErr(s, "alliance")
		elseif op == "rallyStart" or op == "rallyJoin" then
			return G.featureErr(s, "forts")
		end
		return nil
	end

	-- ---------- recusa no servidor: embrulha as ações dos recursos ----------
	for name, fid in GT.BY_ACT do
		local f = A[name]
		if f then
			A[name] = function(s, a)
				local e = G.featureErr(s, fid)
				if e then
					return e
				end
				return f(s, a)
			end
		end
	end
	-- o Centro de Pesquisa só pode ser construído com a pesquisa liberada
	local baseBuild = A.build
	A.build = function(s, a)
		local sl = type(a) == "table" and type(a.slot) == "string" and Data.SLOT_BY_ID[a.slot]
		if sl and sl.type == "lab" then
			local e = G.featureErr(s, "research")
			if e then
				return e
			end
		end
		return baseBuild(s, a)
	end
	local baseMarch = A.march
	A.march = function(s, a)
		if type(a) == "table" and type(a.target) == "number" then
			local e = G.gateTarget(s, G.objAt(s, a.target), a.type)
			if e then
				return e
			end
		end
		return baseMarch(s, a)
	end
	local baseRedirect = A.redirect
	if baseRedirect then
		A.redirect = function(s, a)
			if type(a) == "table" and type(a.target) == "number" then
				local e = G.gateTarget(s, G.objAt(s, a.target), a.type)
				if e then
					return e
				end
			end
			return baseRedirect(s, a)
		end
	end
	-- compras com Robux de recursos trancados não abrem a janela (se um recibo chegar mesmo assim,
	-- G.grantProduct converte em Diamantes: ninguém perde a compra)
	local baseCanBuy = G.canBuy
	G.canBuy = function(s, key: string): string?
		local p = G.Products and G.Products.byKey[key]
		if p and p.kind == "pass" then
			local e = G.featureErr(s, "pass")
			if e then
				return e
			end
		elseif p and p.kind == "vip" then
			local e = G.featureErr(s, "vip")
			if e then
				return e
			end
		end
		return baseCanBuy(s, key)
	end

	-- ---------- avisos (bolinhas) zerados enquanto trancado ----------
	for _, f in GT.FEATURES do
		for _, fn in f.ready or {} do
			local base = G[fn]
			if type(base) == "function" then
				G[fn] = function(s, ...)
					local r = base(s, ...)
					if G.featureOn(s, f.id) then
						return r
					end
					return if type(r) == "boolean" then false else 0
				end
			end
		end
	end

	-- ---------- Central de Atividades: nível certo, desligados somem ----------
	local baseAct = G.activities
	G.activities = function(s)
		local out = {}
		for _, a in baseAct(s) do
			local f = GT.BY_HUB[a.id]
			if not f then
				table.insert(out, a)
			elseif not f.off or G.featureOn(s, f.id) then
				local on = G.featureOn(s, f.id)
				a.hq = math.max(tonumber(a.hq) or 1, f.hq)
				a.open = on and a.open ~= false
				a.ready = a.open and a.ready
				table.insert(out, a)
			end
		end
		return out
	end

	-- ---------- avisos de desbloqueio por nível do QG ----------
	do
		local list = Data.UNLOCKS
		for i = #list, 1, -1 do
			local u = list[i]
			local f = u.go and GT.BY_HUB[u.go]
			if f and f.off then
				table.remove(list, i)
			elseif f then
				u.hq = math.max(u.hq, f.hq)
			end
		end
		for _, u in GT.UNLOCKS do
			table.insert(list, u)
		end
		table.sort(list, function(x, y)
			return x.hq < y.hq
		end)
	end

	-- ---------- missões: nova ordem (pesquisa e aliança depois do QG 5) ----------
	local function skipDone(s)
		local sk = s.qskip
		if type(sk) ~= "table" then
			return
		end
		local guard = 0
		while table.find(sk, s.quest) and guard < 50 do
			s.quest += 1
			guard += 1
		end
		local keep = {}
		for _, n in sk do
			if type(n) == "number" and n > s.quest then
				table.insert(keep, n)
			end
		end
		s.qskip = #keep > 0 and keep or nil
	end
	local baseMigrate = G.migrate
	G.migrate = function(s)
		baseMigrate(s)
		if s.qv ~= GT.QUEST_V then
			local p = tonumber(s.quest) or 1
			if p >= 12 and p <= 17 then
				-- missões antigas já resgatadas: as de posição antiga menor que o ponteiro
				local skip, first = {}, nil
				for pos = 12, 17 do
					local done = GT.QUEST_OLD_AT[pos] < p
					if not done and not first then
						first = pos
					elseif done and first then
						table.insert(skip, pos)
					end
				end
				s.quest = first or 18
				s.qskip = #skip > 0 and skip or nil
			end
			s.qv = GT.QUEST_V
		end
		skipDone(s)
		return s
	end
	local baseClaim = A.claimQuest
	A.claimQuest = function(s, a)
		local err, res = baseClaim(s, a)
		if not err then
			skipDone(s)
		end
		return err, res
	end

	-- ---------- Painel do Dono: liberar tudo para testar ----------
	if G.DEV_OPS and G.devApply then
		table.insert(G.DEV_OPS, { id = "features", ic = "🔓", text = "Liberar/trancar todos os recursos" })
		local baseDev = G.devApply
		G.devApply = function(s, op: any): string?
			if op == "features" then
				s.devAll = not (s.devAll == true) or nil
				G.emit(s, s.devAll and "Painel do Dono: todos os recursos liberados." or "Painel do Dono: portões por QG ativos de novo.", "good")
				return nil
			end
			return baseDev(s, op)
		end
	end
end
