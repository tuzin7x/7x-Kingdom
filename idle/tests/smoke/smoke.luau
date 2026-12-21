
-- Teste de fumaça: roda o servidor e o cliente juntos num Roblox falso, avança o relógio,
-- abre todas as abas e janelas e aperta todos os botões. Qualquer erro aparece no fim.
local RunService = game:GetService("RunService")
local T = 1700000000
-- o limite de ações do servidor usa os.clock: no teste ele anda junto com o relógio falso
OS_FAKE.clock = function()
	return T
end
-- servidor
local ok, e = pcall(loaders["Server/Main"])
if not ok then
	report("Servidor: " .. tostring(e))
end
local G = require(scripts["Shared/Idle"])
G.now = function()
	return T
end
-- o cliente chama o servidor direto (o RemoteFunction falso)
local remotes = RS:WaitForChild("Remotes")
local actFn = remotes:WaitForChild("Act")
rawset(actFn, "_invoke", function(...)
	return actFn.OnServerInvoke(lp, ...)
end)
-- cliente
ok, e = pcall(loaders["Client/Main"])
if not ok then
	report("Cliente: " .. tostring(e))
end
local gui = lp:WaitForChild("PlayerGui"):WaitForChild("LinhaDeFrente")

local function frames(n: number, dt: number?)
	for _ = 1, n do
		T += dt or 0.25
		RunService.Heartbeat:Fire(0.26)
		RunService.RenderStepped:Fire(1 / 30)
		stepSleeping()
	end
end
local function buttons()
	local out = {}
	for _, d in gui:GetDescendants() do
		if (d.ClassName == "TextButton" or d.ClassName == "ImageButton") and d.Visible ~= false then
			table.insert(out, d)
		end
	end
	return out
end
local function press(b)
	b.Activated:Fire()
	b.MouseButton1Down:Fire()
	b.MouseButton1Up:Fire()
	stepSleeping()
end
local function textOf(b)
	return tostring(b.Text or "")
end

frames(40)
print("1ª fase ok; botões:", #buttons())
-- a escolha do primeiro comandante aparece sozinha
do
	local picked = false
	for _, b in buttons() do
		if textOf(b) == "Escolher" then
			press(b)
			picked = true
			break
		end
	end
	frames(2)
	local _, sv0 = actFn.OnServerInvoke(lp, "nada")
	if not picked or not sv0 or sv0.cmdrEq == "" then
		report("não deu para escolher o primeiro comandante")
	end
end
-- abre o Baú algumas vezes, equipa e vende
for i = 1, 6 do
	for _, b in buttons() do
		if b.ClassName == "ImageButton" then
			press(b)
		end
	end
	frames(2)
	for _, b in buttons() do
		local t = textOf(b)
		if (i % 2 == 0 and t == "Equipar") or (i % 2 == 1 and string.find(t, "^Vender")) then
			press(b)
		end
	end
	frames(2)
end
-- todas as abas
local TABN = { Treino = true, Convocar = true, Caixa = true, ["Operações"] = true, Comandante = true, ["Missões"] = true }
for _, name in { "Treino", "Convocar", "Caixa", "Operações", "Missões", "Comandante" } do
	for _, b in buttons() do
		if string.find(textOf(b), "^" .. name) then
			press(b)
		end
	end
	frames(2)
	-- aperta tudo que aparecer na aba
	for _, b in buttons() do
		local t = textOf(b)
		-- (sem convocar aqui: os Diamantes iniciais ficam para o teste de baixo)
		if not TABN[t] and not string.find(t, "^Convocar ×") and not string.find(t, "^De novo") then
			press(b)
			frames(1)
		end
	end
	-- fecha janelas abertas
	for _, b in buttons() do
		if textOf(b) == "✕" then
			press(b)
		end
	end
end
-- Poderes: invoca uma habilidade e um mascote (com as gemas iniciais), abre cada um e equipa
local function pressText(pat: string): boolean
	for _, b in buttons() do
		if string.find(textOf(b), pat) then
			press(b)
			frames(1)
			return true
		end
	end
	return false
end
pressText("^Convocar$")
for _, seg in { "^Veículos$", "^Ordens$" } do
	pressText(seg)
	if not pressText("^Convocar ×1") and seg == "^Veículos$" then
		report("botão de invocar não apareceu")
	end
	pressText("^OK$")
	pressText("chances")
	pressText("^✕$")
end
local sv = (function()
	local _, v = actFn.OnServerInvoke(lp, "nada")
	return v
end)()
if not sv or #sv.skillEq < 1 or sv.petEq == "" then
	report("invocação não equipou habilidade e mascote")
end
-- abre a habilidade pela barra de recarga e aperta tudo na janela
for _, b in buttons() do
	if b.Name == "Skill1" then
		press(b)
		frames(1)
		break
	end
end
for _, b in buttons() do
	local t = textOf(b)
	if string.find(t, "nível") or string.find(t, "espaço") or string.find(t, "batalha") then
		press(b)
		frames(1)
	end
end
pressText("^✕$")
-- muito tempo jogando: sobe de nível, aparece a escolha de classe
frames(3000, 0.5)
for _, b in buttons() do
	if textOf(b) == "Escolher" then
		press(b)
		break
	end
end
frames(20)
-- liga o Auto e deixa rodar
for _, b in buttons() do
	if string.find(textOf(b), "^Auto") then
		press(b)
	end
end
frames(200)
-- convoca um comandante com os Diamantes ganhos e põe para liderar
pressText("^Convocar$")
pressText("^Comandantes$")
if not pressText("^Convocar ×1") then
	report("botão de convocar comandante não apareceu")
end
pressText("^OK$")
do
	local _, cv = actFn.OnServerInvoke(lp, "nada")
	local n = 0
	for _, c in cv.cmdrs do
		if c.owned then
			n += 1
		end
	end
	print("comandantes:", n, "diamantes:", cv.gems)
end
-- Operações especiais (liberam na fase 5): luta, assiste um pouco, pula, varre
pressText("^Operações")
frames(2)
if not pressText("Lutar") then
	report("masmorra não apareceu depois da fase 5")
end
frames(30, 0.05)
pressText("^Pular$")
pressText("^OK$")
frames(2)
pressText("Lutar")
frames(200, 0.05)
pressText("^OK$")
pressText("Varrer")
pressText("^OK$")
do
	local _, dv = actFn.OnServerInvoke(lp, "nada")
	print("masmorras:", dv.dungeons[1].best, dv.dungeons[1].keys, dv.dungeons[2].best, dv.dungeons[2].keys)
end
-- missões e conquistas: coleta o que estiver pronto nas duas listas
pressText("^Missões$")
frames(2)
local gemsBefore = (function()
	local _, q = actFn.OnServerInvoke(lp, "nada")
	return q.gems
end)()
for _, seg in { "^Diárias$", "^Conquistas$" } do
	pressText(seg)
	frames(1)
	for _, b in buttons() do
		if textOf(b) == "Coletar" then
			press(b)
			frames(1)
		end
	end
end
do
	local _, q = actFn.OnServerInvoke(lp, "nada")
	local claimed = 0
	for _, m in q.missions.daily do
		claimed += m.got and 1 or 0
	end
	for _, c in q.missions.ach do
		claimed += c.tier
	end
	print("missões: diamantes", gemsBefore, "->", q.gems, "coletadas", claimed)
	if claimed < 1 then
		report("nenhuma missão ou conquista foi coletada")
	end
end
-- desafiar chefe e opções
for _, b in buttons() do
	local t = textOf(b)
	if string.find(t, "Chefe") or t == "⚙️" then
		press(b)
		frames(2)
	end
end
-- confere o estado pelo servidor
frames(8)
local _, v = actFn.OnServerInvoke(lp, "nada")
assert(v, "o servidor não respondeu")
print(string.format("fase %d, nível %d, classe %s, baús %d, poder %d", v.stage, v.lvl, v.class, v.opened, v.power))
print(string.format("gemas %d, habilidades equipadas %d, mascote %s, usos de habilidade %d", v.gems, #v.skillEq, v.petEq, #v.casts))
if v.stage < 10 or v.lvl < 10 or v.class == "" or v.opened < 3 or #v.casts < 1 then
	report("progresso abaixo do esperado no smoke")
end
-- jogador sai e o servidor fecha
Players.PlayerRemoving:Fire(lp)
if BIND_CLOSE then
	BIND_CLOSE()
end
local s = 0
for _ in gui:GetDescendants() do
	s += 1
end
print("objetos na tela:", s)
if #errors > 0 then
	for i = 1, math.min(15, #errors) do
		print("ERRO: " .. errors[i])
	end
	print(#errors .. " erros (idle smoke)")
	error("smoke falhou")
end
print("0 erros (idle smoke) — SMOKE OK")
