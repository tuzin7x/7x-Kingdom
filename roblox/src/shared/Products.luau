-- 7x Kingdom — catálogo de compras com Robux (Developer Products)
--
-- COMO CONFIGURAR (veja o README):
--   1. No Creator Hub, crie um Developer Product para cada item abaixo,
--      com o MESMO preço em Robux.
--   2. Cole o ID de cada produto em PRODUCT_IDS (chave = id do item).
--   3. Enquanto o ID for 0, a compra só funciona no Roblox Studio, em
--      MODO DE TESTE (nada é cobrado). Em servidores reais ela fica bloqueada.
--
-- Preços seguem as faixas que jogos do gênero usam (US$ 0,99 ≈ 80 Robux,
-- 4,99 ≈ 400 Robux, 9,99 ≈ 800 Robux, 19,99 ≈ 1.700 Robux, 49,99 ≈ 4.500 Robux, 99,99 ≈ 10.000 Robux).
local P = {}

P.PRODUCT_IDS = {
	-- gems_100 = 123456789,
}

-- Emblemas (Badges) do Roblox: crie cada emblema no Creator Hub e cole o ID aqui (chave = id do
-- emblema em Data.BADGES). Enquanto o ID for 0, o emblema não é entregue (o jogo continua contando:
-- quando o ID for colado, quem já cumpriu a meta recebe na próxima visita).
P.BADGE_IDS = {
	-- hq5 = 123456789,
}

-- Pontos VIP por compra: 1,25 por Robux (≈ 100 pontos por US$ 1)
P.VIP_PER_ROBUX = 1.25
function P.vipPoints(robux: number)
	return math.floor(robux * P.VIP_PER_ROBUX)
end

P.list = {} -- todos os produtos, em ordem
P.byKey = {}
local function add(p)
	table.insert(P.list, p)
	P.byKey[p.key] = p
	return p
end

-- ---------- Diamantes ----------
-- A primeira compra de cada pacote vale em dobro.
P.GEMS = {
	{ key = "gems_100", robux = 80, gems = 100, name = "Saquinho de Diamantes" },
	{ key = "gems_550", robux = 400, gems = 550, name = "Estojo de Diamantes" },
	{ key = "gems_1150", robux = 800, gems = 1150, name = "Porta-Joias" },
	{ key = "gems_2400", robux = 1700, gems = 2550, name = "Cofre de Diamantes" },
	{ key = "gems_6250", robux = 4500, gems = 7200, name = "Tesouro Imperial" },
	{ key = "gems_13000", robux = 10000, gems = 17000, name = "Joias da Coroa" },
}
for _, g in P.GEMS do
	add({ key = g.key, kind = "gems", robux = g.robux, name = g.name, gems = g.gems })
end

-- ---------- Ofertas por nível do Quartel-General (QG 2 a 25) ----------
-- Cada uma aparece quando o QG chega ao nível e fica 48 h à venda. Compra única.
P.HQ_OFFER_HOURS = 48
local HQ_PRICE = { [2] = 80, [3] = 80, [4] = 160, [5] = 400, [6] = 400, [7] = 800, [8] = 800, [9] = 800, [10] = 1700, [11] = 1700, [12] = 1700, [13] = 1700, [14] = 2000, [15] = 2000, [16] = 2000, [17] = 3200, [18] = 3200, [19] = 3200, [20] = 4500, [21] = 4500, [22] = 4500, [23] = 4500, [24] = 4500, [25] = 10000 }
local HQ_NAME = { [2] = "Kit do Recruta", [3] = "Caixa de Suprimentos", [4] = "Reforço de Trincheira", [5] = "Plano de Guerra", [6] = "Comboio Aliado", [7] = "Ponte Aérea", [8] = "Arsenal Blindado", [9] = "Ofensiva de Primavera", [10] = "Estado-Maior", [11] = "Linha de Frente", [12] = "Divisão Blindada de Elite", [13] = "Operação Tempestade", [14] = "Grande Ofensiva", [15] = "Armistício Dourado", [16] = "Plano Marshall", [17] = "Cortina de Ferro", [18] = "Corrida Espacial", [19] = "Guerra Secreta", [20] = "Superpotência", [21] = "Doutrina Nuclear", [22] = "Bloco Aliado", [23] = "Ponte de Berlim", [24] = "Detente", [25] = "Fim da Guerra Fria" }
local function r10(x)
	return math.floor(x / 10 + 0.5) * 10
end
function P.hqOfferContents(lvl: number, robux: number)
	local res = r10(2500 * lvl ^ 1.35)
	local items = { sp15 = 2 + math.floor(lvl / 3), sp60 = math.max(1, math.ceil(robux / 400)) }
	if robux >= 800 then
		items.token = 1 + math.floor(robux / 1700)
		items.xp5 = math.floor(robux / 800)
	end
	if lvl >= 8 then
		items.shield8 = 1
	end
	local out = { gems = r10(robux * 1.6), food = res, steel = res, oil = r10(res * 0.5), items = items }
	if lvl >= 4 then
		out.gold = r10(res * 0.2)
	end
	return out
end
for lvl = 2, 25 do
	local robux = HQ_PRICE[lvl]
	add({ key = "hq_" .. lvl, kind = "hq", lvl = lvl, robux = robux, name = "QG " .. lvl .. " · " .. HQ_NAME[lvl], give = P.hqOfferContents(lvl, robux) })
end

-- ---------- Ofertas VIP (uma por nível VIP, compra única) ----------
local VIP_PRICE = { 80, 80, 160, 400, 400, 800, 800, 1700, 1700, 2000, 3200, 4500, 4500, 4500, 10000 }
function P.vipOfferContents(v: number, robux: number)
	local items = { sp60 = math.max(1, math.ceil(robux / 300)), sp15 = 3 + v, xp5 = math.max(1, math.floor(robux / 600)) }
	if v >= 3 then
		items.token = 1 + math.floor(v / 3)
	end
	if v >= 6 then
		items.shield8 = 1 + math.floor(v / 6)
	end
	if v >= 10 then
		items.sp480 = math.floor(v / 5)
	end
	local res = r10(3000 * (v + 1) ^ 1.4)
	return { gems = r10(robux * 1.8), food = res, steel = res, oil = r10(res * 0.5), gold = r10(res * 0.2), items = items }
end
for v = 1, 15 do
	local robux = VIP_PRICE[v]
	add({ key = "vip_" .. v, kind = "vip", vip = v, robux = robux, name = "Oferta VIP " .. v, give = P.vipOfferContents(v, robux) })
end

-- ---------- Campanha do Deserto: comandante exclusivo T. E. Lawrence ----------
-- 7 pacotes em sequência (cada um exige o anterior e um nível VIP).
-- Total: 12.180 Robux (≈ US$ 150). O 1º libera o comandante; os seguintes dão
-- insígnias dele até ★5 (máximo) e livros de XP.
P.LAWRENCE = {
	{ robux = 80, vip = 1, unlock = true, medals = 0, give = { gems = 100, items = { sp15 = 2, xp1 = 3 } } },
	{ robux = 400, vip = 2, medals = 10, give = { gems = 300, items = { xp5 = 2, sp60 = 1 } } },
	{ robux = 800, vip = 3, medals = 20, give = { gems = 600, items = { xp5 = 4, sp60 = 2 } } },
	{ robux = 1700, vip = 4, medals = 40, give = { gems = 1200, items = { xp5 = 8, sp60 = 4, token = 2 } } },
	{ robux = 2000, vip = 5, medals = 80, give = { gems = 1500, items = { xp5 = 10, sp60 = 5, token = 2 } } },
	{ robux = 3200, vip = 6, medals = 80, give = { gems = 2400, items = { xp5 = 16, sp60 = 8, token = 3 } } },
	{ robux = 4000, vip = 7, medals = 80, give = { gems = 3000, items = { xp5 = 20, sp60 = 10, token = 4 } } },
}
for i, pk in P.LAWRENCE do
	add({ key = "law_" .. i, kind = "lawrence", step = i, vip = pk.vip, robux = pk.robux, name = "Campanha do Deserto " .. i .. "/7", unlock = pk.unlock, medals = pk.medals, give = pk.give })
end

-- ---------- Comandantes exclusivos (Premium.luau) ----------
-- Fora do recrutamento. O pacote libera o comandante (se você já tem, vira 50 insígnias dele); as
-- insígnias dele (até 8 compras) servem para estrelas e para o nível da habilidade.
P.EXCL = {
	{ hero = "chuikov", name = "Vasily Chuikov" },
	{ hero = "nimitz", name = "Chester W. Nimitz" },
	{ hero = "leclerc", name = "Philippe Leclerc" },
	{ hero = "mannerheim", name = "Carl Gustaf Mannerheim" },
}
P.EXCL_ROBUX = 1700
P.EXCL_MEDAL_ROBUX = 800
P.EXCL_MEDAL_TOTAL = 8
for _, x in P.EXCL do
	add({ key = "ex_" .. x.hero, kind = "excl", hero = x.hero, robux = P.EXCL_ROBUX, name = "Comandante Exclusivo · " .. x.name, give = { gems = 1500, items = { xp5 = 6, merit = 2, sp60 = 4 } } })
	add({ key = "exm_" .. x.hero, kind = "exmed", hero = x.hero, robux = P.EXCL_MEDAL_ROBUX, total = P.EXCL_MEDAL_TOTAL, medals = 40, name = "Insígnias de " .. x.name, give = { gems = 400, items = { xp5 = 2 } } })
end

-- ---------- Pacotes com limite diário (acelerações, materiais, mudança, escudo, ordens) ----------
-- daily = compras por dia · need = recurso do QG exigido (Gates.luau) · chest = baú do Arsenal sorteado no
-- servidor: n materiais (tipo com chance igual, grau pelos pesos em %) + jw insígnias Nv 1 (chances à mostra)
P.PACKS = {
	{ key = "spd_build", tag = "speed", robux = 400, daily = 3, name = "Pacote de Engenharia (construção)", give = { items = { sp480 = 1, sp60 = 4, sp15 = 4 } } },
	{ key = "spd_research", tag = "speed", robux = 400, daily = 3, name = "Pacote de Laboratório (pesquisa)", give = { items = { sp480 = 1, sp60 = 4, sp15 = 4 } } },
	{ key = "spd_heal", tag = "speed", robux = 400, daily = 3, name = "Pacote Médico (cura)", give = { items = { sp60 = 6, sp15 = 6 } } },
	{ key = "spd_train", tag = "speed", robux = 400, daily = 3, name = "Pacote de Treinamento (tropas)", give = { items = { sp480 = 1, sp60 = 3, sp15 = 6 } } },
	{ key = "spd_forge", tag = "speed", robux = 400, daily = 3, name = "Pacote da Forja (Arsenal)", give = { items = { sp60 = 5, sp15 = 8 } } },
	{ key = "mat_small", tag = "arsenal", robux = 160, daily = 5, need = "arsenal", name = "Baú de Materiais", give = { gems = 50 }, chest = { n = 10, grades = { 70, 25, 5, 0 }, jw = 1 } },
	{ key = "mat_big", tag = "arsenal", robux = 800, daily = 3, need = "arsenal", name = "Baú de Materiais do Estado-Maior", give = { gems = 200 }, chest = { n = 40, grades = { 40, 40, 17, 3 }, jw = 4 } },
	{ key = "reloc_r", tag = "move", robux = 160, daily = 2, name = "Pacote Mudança Aleatória", give = { items = { tpr = 1, sp15 = 2 } } },
	{ key = "reloc_t", tag = "move", robux = 400, daily = 2, name = "Pacote Mudança Estratégica", give = { items = { tp = 1, shield8 = 1 } } },
	{ key = "shield_p", tag = "shield", robux = 400, daily = 2, name = "Pacote Cessar-Fogo", give = { items = { shield8 = 2, shield = 2 } } },
	{ key = "boost_atk", tag = "boost", robux = 400, daily = 2, name = "Pacote Ofensiva", give = { items = { boostA = 2, sp60 = 2 } } },
	{ key = "boost_war", tag = "boost", robux = 800, daily = 2, name = "Pacote Ordens de Guerra", give = { items = { boostA = 2, boostD = 2, sp60 = 4 } } },
	{ key = "merit_10", tag = "hero", robux = 800, daily = 3, name = "Caixa de Medalhas de Mérito", give = { items = { merit = 10, xp5 = 2 } } },
}
for _, pk in P.PACKS do
	add({ key = pk.key, kind = "pack", tag = pk.tag, robux = pk.robux, daily = pk.daily, need = pk.need, name = pk.name, give = pk.give, chest = pk.chest })
end

-- ---------- Cartão Mensal e Passe de Guerra ----------
add({ key = "card_month", kind = "card", robux = 400, name = "Cartão Mensal de Suprimentos" })
-- Bônus de Guerra: compra única; os Diamantes saem nos marcos do QG (Data.FUND_STEPS, ação fundClaim)
add({ key = "fund_war", kind = "fund", robux = 800, name = "Bônus de Guerra", give = {} })
add({ key = "pass_war", kind = "pass", robux = 800, name = "Passe de Guerra · Premium" })

function P.idFor(key: string): number
	return P.PRODUCT_IDS[key] or 0
end
function P.keyForId(id: number): string?
	for k, v in P.PRODUCT_IDS do
		if v == id then
			return k
		end
	end
	return nil
end

return P
