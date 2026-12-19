-- Testes da lógica do 7x Kingdom (rodam fora do Roblox com o luau CLI):
--   luau roblox/tests/run.luau
local G = require("../src/shared/Game")
local Data = G.Data
local P = G.Products

local T = 1_000_000_000
G.now = function()
	return T
end
local function adv(sec)
	T += sec
end
local fails, passes = 0, 0
local function ok(cond, msg)
	if cond then
		passes += 1
	else
		fails += 1
		print("FALHOU: " .. msg)
	end
end
local function act(s, name, args)
	local err, res = G.act(s, name, args or {})
	return err, res
end

-- verifica se o estado pode ser salvo no DataStore (JSON: sem funções, sem tabelas mistas/esparsas)
local function jsonSafe(v, path)
	local tv = type(v)
	if tv == "function" or tv == "userdata" then
		return false, path
	end
	if tv == "number" and v ~= v then
		return false, path .. " (NaN)"
	end
	if tv ~= "table" then
		return true
	end
	local n, hasStr, maxI = 0, false, 0
	for k, x in v do
		if type(k) == "string" then
			hasStr = true
		elseif type(k) == "number" then
			n += 1
			maxI = math.max(maxI, k)
		else
			return false, path .. " (chave estranha)"
		end
		local good, p = jsonSafe(x, path .. "." .. tostring(k))
		if not good then
			return false, p
		end
	end
	if n > 0 and (hasStr or maxI ~= n) then
		return false, path .. " (tabela mista/esparsa)"
	end
	return true
end

math.randomseed(7)
local s = G.newState("Teste")
G.tick(s)
ok(#s.world.objs > 100, "mundo gerado com objetos")
local forts = 0
for _, o in s.world.objs do
	if o.k == "fort" then
		forts += 1
	end
end
ok(forts == 5, "Capital + 4 Fortes no mapa")
ok(G.walkable(s.world.seed, s.world.home.x, s.world.home.y), "base em terreno livre")
ok(s.vip.pts == 200 and G.vipLevel(s) == 1, "login do 1º dia dá VIP 1")

-- coletar e construir
local err = act(s, "collect", { slot = "farm1" })
ok(err == nil and s.stats.collected >= 400, "coleta da fazenda")
err = act(s, "build", { slot = "command" })
ok(err == nil and s.builders[1] ~= false, "construir Gabinete")
err = act(s, "build", { slot = "lab" })
ok(err ~= nil, "terreno bloqueado não constrói: " .. tostring(err))
adv(60)
G.tick(s)
ok(G.lvl(s, "command") == 1, "construção termina no tempo")

-- treinar
err = act(s, "train", { key = "inf1", n = 30 })
ok(err == nil and s.training.inf.n == 21, "treino limitado à capacidade do Quartel Nv 1 (21)")
adv(60)
G.tick(s)
ok(s.troops.inf1 == 81 and s.stats.trained == 21, "tropas prontas")

-- validação de entrada (cliente mal-intencionado)
ok(act(s, "train", { key = "inf1", n = -5 }) ~= nil, "rejeita quantidade negativa")
ok(act(s, "train", { key = "xxx9", n = 5 }) ~= nil, "rejeita tropa inexistente")
ok(act(s, "march", { target = 1, hero = "mascarenhas", troops = { inf1 = 1e9 }, type = "attack" }) ~= nil, "rejeita tropas acima do que tem")
ok(act(s, "nada", {}) ~= nil, "rejeita ação desconhecida")
ok(act(s, "buyItem", { item = "sp60", n = 1e6 }) ~= nil, "rejeita compra exagerada")

-- recrutar (grátis) e quest
err = act(s, "recruit", { how = "free" })
ok(err == nil and #s.heroes == 2 or (err == nil), "recrutamento grátis")
ok(act(s, "recruit", { how = "free" }) ~= nil, "grátis só a cada 10 min")
for _, h in s.heroes do
	ok(h.id ~= "lawrence", "Lawrence não sai no recrutamento")
end

-- marcha contra milícia
local mon
for _, o in s.world.objs do
	if o.k == "mon" and o.lvl == 1 then
		mon = o
		break
	end
end
if not mon then
	for _, o in s.world.objs do
		if o.k == "mon" and (not mon or o.lvl < mon.lvl) then
			mon = o
		end
	end
end
local kills0 = s.stats.kills
err = act(s, "march", { target = mon.id, hero = "mascarenhas", troops = { inf1 = 80, art1 = 30, tnk1 = 20 }, type = "attack" })
ok(err == nil, "marcha de ataque enviada: " .. tostring(err))
local m = s.marches[1]
ok(m.travel >= 5 and m.travel <= 30, "viagem entre 5 e 30 s (" .. string.format("%.1f", m.travel) .. ")")
adv(31)
G.tick(s)
ok(#s.reports >= 1, "relatório de batalha")
print("  batalha Nv " .. mon.lvl .. ": " .. s.reports[1].title)
adv(31)
G.tick(s)
ok(#s.marches == 0, "marcha voltou")
if mon.lvl <= 2 then
	ok(s.stats.kills == kills0 + 1, "venceu milícia nível baixo")
end

-- coleta
local node
for _, o in s.world.objs do
	if o.k == "node" and o.res == "food" then
		node = o
		break
	end
end
local food0 = s.res.food
err = act(s, "march", { target = node.id, hero = "mascarenhas", troops = { inf1 = 50 }, type = "gather" })
ok(err == nil, "marcha de coleta")
adv(31)
G.tick(s)
ok(s.marches[1] and s.marches[1].phase == "gather", "coletando")
adv(400)
G.tick(s)
adv(31)
G.tick(s)
ok(#s.marches == 0 and s.res.food > food0, "coleta trouxe comida")

-- campanha
err = select(1, act(s, "campaign", { path = 1, stage = 1, hero = "mascarenhas" }))
ok(err == nil, "campanha fase 1: " .. tostring(err))
ok((s.camp.prog.p1 or 0) == 1 and (s.gear["trench:head"] or 0) == 1, "1ª vitória da campanha dá peça de Trincheiras")
ok(act(s, "campaign", { path = 1, stage = 3, hero = "mascarenhas" }) ~= nil, "não pula fases")
ok(act(s, "campaign", { path = 2, stage = 1, hero = "mascarenhas" }) ~= nil, "caminho 2 bloqueado no começo")

-- equipamento + conjunto
err = act(s, "equip", { hero = "mascarenhas", slot = "head", set = "trench" })
ok(err == nil and s.heroes[1].gear.head == "trench", "equipar peça")
ok(act(s, "equip", { hero = s.heroes[2] and s.heroes[2].id or "x", slot = "head", set = "trench" }) ~= nil, "peça não pode estar em 2 comandantes")
local hd = s.heroes[1]
local kk = (1 + 0.03 * (hd.lvl - 1)) * (1 + 0.1 * hd.stars)
ok(math.abs(G.heroBonus(hd, "atk_inf") - (0.12 * kk + 0.03)) < 1e-6, "peça soma bônus")
s.gear["trench:body"] = 1
s.gear["trench:feet"] = 1
s.gear["trench:badge"] = 1
act(s, "equip", { hero = "mascarenhas", slot = "body", set = "trench" })
act(s, "equip", { hero = "mascarenhas", slot = "feet", set = "trench" })
act(s, "equip", { hero = "mascarenhas", slot = "badge", set = "trench" })
ok(math.abs(G.heroBonus(hd, "hp_inf") - (0.05 * kk + 0.10)) < 1e-6, "bônus de 4 peças do conjunto")

-- talentos
hd.lvl = 5
ok(G.talentPoints(hd) == 4, "4 pontos de talento no nível 5")
ok(act(s, "talent", { hero = "mascarenhas", branch = "log" }) == nil, "gasta talento")
local lead0 = G.leadership(s, hd)
act(s, "talentReset", { hero = "mascarenhas" })
ok(G.leadership(s, hd) < lead0 and G.talentPoints(hd) == 4, "redefinir talentos")

-- compras com Robux (entregues pelo servidor)
local gems0 = s.gems
G.grantProduct(s, "gems_100", "r1")
ok(s.gems == gems0 + 200, "1ª compra de diamantes em dobro")
G.grantProduct(s, "gems_100", "r1")
ok(s.gems == gems0 + 200, "mesmo recibo não entrega duas vezes")
G.grantProduct(s, "gems_100", "r2")
ok(s.gems == gems0 + 300, "2ª compra normal")
ok(s.vip.pts == 200 + 2 * 100, "VIP por Robux: 80 R$ = 100 pontos")
ok(G.canBuy(s, "hq_2") ~= nil, "oferta do QG 2 só depois de chegar ao nível")
s.res.food, s.res.steel, s.res.oil = 1e6, 1e6, 1e6
act(s, "build", { slot = "hq" })
adv(30)
G.tick(s)
ok(G.castle(s) == 2 and G.canBuy(s, "hq_2") == nil, "oferta do QG 2 liberada")
for _ = 1, 49 do
	adv(3600)
	G.tick(s)
end
ok(G.canBuy(s, "hq_2") == "Oferta expirada", "oferta do QG expira em 48 h")
ok(s.login.streak >= 2, "sequência de login continua em dias seguidos")
-- Lawrence: sequência com exigência de VIP
s.vip.pts = 0
ok(G.canBuy(s, "law_1") ~= nil, "Lawrence exige VIP 1")
s.vip.pts = 200
ok(G.canBuy(s, "law_2") ~= nil, "pacote 2 exige o 1 e VIP 2")
local total = 0
for i = 1, 7 do
	s.vip.pts = math.max(s.vip.pts, Data.VIP_PTS[i + 1])
	ok(G.canBuy(s, "law_" .. i) == nil, "pode comprar Lawrence " .. i)
	G.grantProduct(s, "law_" .. i, "law" .. i)
	total += P.byKey["law_" .. i].robux
end
local law = G.heroData(s, "lawrence")
ok(law ~= nil, "Lawrence liberado")
for _ = 1, 5 do
	G.starUp(s, law)
end
ok(law.stars == 5, "Lawrence chega a ★5 com os 7 pacotes")
print(string.format("  Lawrence completo: %d R$ (≈ US$ %.2f)", total, total / 80 * 0.99))
ok(total >= 11500 and total <= 12500, "Lawrence custa ~US$ 150")
-- oferta VIP
s.vip.pts = Data.VIP_PTS[6]
ok(G.vipLevel(s) == 5 and G.canBuy(s, "vip_5") == nil and G.canBuy(s, "vip_6") ~= nil, "ofertas VIP por nível")
s.vip.pts = Data.VIP_PTS[7]
local mm = G.maxMarches(s)
s.vip.pts = Data.VIP_PTS[6]
ok(mm == G.maxMarches(s) + 1, "VIP 6 dá marcha extra")
ok(act(s, "claimVipChest") == nil and act(s, "claimVipChest") ~= nil, "baú VIP 1x por dia")

-- capturar um Forte com um exército grande
local fort
for _, o in s.world.objs do
	if o.k == "fort" and o.fid == "fortN" then
		fort = o
	end
end
s.troops.inf3, s.troops.art3, s.troops.tnk3 = 3000, 3000, 3000
law.lvl = 30
local lead = G.leadership(s, law)
err = act(s, "march", { target = fort.id, hero = "lawrence", troops = { inf3 = math.floor(lead * 0.4), art3 = math.floor(lead * 0.3), tnk3 = math.floor(lead * 0.3) }, type = "attack" })
ok(err == nil, "marcha contra o forte: " .. tostring(err))
adv(31)
G.tick(s)
ok(fort.owner == "you" and G.terr(s, "atk") > 0, "Forte capturado dá bônus de ataque")
adv(Data.TERRITORY_HOURS * 3600 + 60)
G.tick(s)
ok(fort.owner ~= "you" and G.terr(s, "atk") == 0, "Forte volta a ficar em disputa")

-- ataques de rivais e cessar-fogo
s.b.hq.lvl = 4
s.nextRaid = T - 1
G.tick(s)
ok(#s.incoming == 1, "nação rival ataca a partir do QG 4")
adv(31)
G.tick(s)
ok(#s.incoming == 0, "ataque resolvido")

-- salvar
s._ev = nil
local good, where = jsonSafe(s, "s")
ok(good, "estado salvável no DataStore " .. tostring(where))

-- todos os produtos válidos
for _, p in P.list do
	ok(p.robux > 0 and p.name ~= nil, "produto " .. p.key)
end

print(string.format("%d ok, %d falhas", passes, fails))
if fails > 0 then
	error("testes falharam")
end
