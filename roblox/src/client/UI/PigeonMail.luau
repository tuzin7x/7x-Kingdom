-- 7x Kingdom — painel do Pombo-Correio: se o pombo está rodeando a base agora, o botão de pegar a carta,
-- quantas cartas você já pegou hoje, a última curiosidade que veio escrita e as chances de cada prêmio.
-- A ação pigeonCatch só pede a carta; janela, limite e sorteio ficam no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}

function M.panel(c, s)
	local P = G.Pigeon
	local d = G.pigeonState(s)
	local now = G.now()
	local _, on, _, stop = G.pigeonWin(now)
	local status
	if G.pigeonReady(s) then
		status = "🕊️ O pombo está rodeando o QG agora · vai embora em <b>" .. U.fmtTime(math.max(0, stop - now)) .. "</b>"
	else
		status = "Próximo pombo em <b>" .. U.fmtTime(G.pigeonNext()) .. "</b> · um a cada 20 min, fica 6 min"
	end
	SP.banner(c, "🕊️", "Pombo-Correio", status, "#4f8fbf", "#2a4f6e")
	if G.castle(s) < P.HQ then
		K.label(c, "🔒 O Pombo-Correio libera no QG " .. P.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	K.label(c, string.format("📜 Cartas de hoje: <b>%d/%d</b>   ·   total: %s", d.n, P.DAY_MAX, U.fmt(d.total or 0)), 15)
	local row = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46) })
	K.list(row, 8, true)
	local b = K.button(row, "🕊️ Pegar a carta", "gold", function()
		Panels.act("pigeonCatch")
	end, { TextSize = 16 })
	K.tag("btn:pigeon-catch", b)
	if G.pigeonReady(s) then
		K.glow(b)
	elseif d.n >= P.DAY_MAX then
		K.disable(b, "Limite de hoje")
	elseif on then
		K.disable(b, "Já pegou esta")
	else
		K.disable(b, "Sem pombo agora")
	end
	if d.last then
		local card = K.card(c, Color3.fromHex("#efe6cc"))
		K.stroke(card, Color3.fromHex("#8a6a3a"), 2, 0)
		K.label(card, "✉️  <b>ÚLTIMA CARTA</b>", 14, { TextColor3 = Color3.fromHex("#5a4a2a") })
		K.label(card, string.format("Prêmio: %s %s", d.last.ic or "", d.last.label or ""), 15, { TextColor3 = Color3.fromHex("#2a2e36") })
		if d.last.fact then
			K.label(card, "“" .. d.last.fact .. "”", 15, { Font = Enum.Font.Merriweather, TextColor3 = Color3.fromHex("#3a3020") })
		end
	end
	SP.oddsGrid(c, s, P.LOOT, "Chances da carta")
	K.label(c, string.format("Como funciona: a cada 20 minutos um pombo-correio chega e fica 6 minutos voando em volta do seu QG. Toque nele (ou aqui) para pegar a carta: ela traz um prêmio e uma curiosidade da história. Até %d cartas por dia.", P.DAY_MAX), 13, { TextColor3 = K.C.dim })
end

function M.open()
	Panels.open("pigeon", "Pombo-Correio", M.panel)
end

return M
