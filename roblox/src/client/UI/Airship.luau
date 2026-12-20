-- 7x Kingdom — painel do Dirigível Colosso: o zepelim girando em 3D, a blindagem que todo o servidor
-- derruba junto, os seus disparos (o dano é sorteado no servidor), as metas de dano, o Baú do Colosso
-- com as chances e o ranking de dano do servidor com os prêmios por faixa.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local SP = require(script.Parent:WaitForChild("Specials"))
local WorldEvents = require(script.Parent.Parent:WaitForChild("WorldEvents"))
local E = G.EvData

local M = {}

function M.panel(c, s)
	local d = G.zepState(s)
	local now = G.now()
	local _, on, _, stop = E.zepWin(now)
	local down = G.zepDown(s)
	local status
	if on and down then
		status = "🏅 Abatido pelo servidor! Abra o Baú do Colosso"
	elseif on then
		status = "🎈 No céu agora · vai embora em <b>" .. U.fmtTime(math.max(0, stop - now)) .. "</b>"
	else
		local _, _, nx = E.zepWin(now + E.ZEP_EVERY)
		status = "Próxima passagem em <b>" .. U.fmtTime(math.max(0, nx - now)) .. "</b> · a cada 4 h, por 45 min"
	end
	SP.banner(c, "🎈", "Dirigível Colosso", status, "#c4583a", "#5a2418")
	if G.castle(s) < E.ZEP_HQ then
		K.label(c, "🔒 O Dirigível Colosso aparece a partir do QG " .. E.ZEP_HQ .. ".", 16, { TextColor3 = K.C.khaki })
	end
	-- linha de cima: o dirigível em 3D e a blindagem
	local top = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 170) })
	local vpf = Panels.viewport3D and Panels.viewport3D(top, "zeppelin", function(m: Model)
		WorldEvents.buildZeppelin(m)
	end, Vector3.new(0, -1, 0), 80, false, { "#9fc8ea", "#e9d7b0" })
	if vpf then
		vpf.Size = UDim2.fromOffset(250, 170)
		vpf.Position = UDim2.fromOffset(0, 0)
	end
	local info = K.frame(top, { BackgroundTransparency = 1, Position = UDim2.fromOffset(262, 0), Size = UDim2.new(1, -262, 1, 0) })
	K.list(info, 5)
	local hp = math.max(1, G.zepHp(s))
	local total = G.zepTotal(s)
	local left = math.max(0, hp - total)
	local v = type(s._zep) == "table" and s._zep or nil
	local players = v and tonumber(v.pl) or 1
	K.label(info, string.format(down and '<b>Blindagem:</b> %s / %s  ·  <font color="#7fd17a"><b>ABATIDO!</b></font>' or "<b>Blindagem:</b> %s / %s", U.fmt(left), U.fmt(hp)), 17)
	local bar = K.new("Frame", { Size = UDim2.new(1, -8, 0, 20), BackgroundColor3 = Color3.fromHex("#2a1410"), LayoutOrder = K.label(info, "", 1).LayoutOrder }, info)
	K.corner(bar, 10)
	K.stroke(bar, Color3.new(0, 0, 0), 1, 0.4)
	local fill = K.new("Frame", { Size = UDim2.fromScale(math.clamp(left / hp, 0, 1), 1), BackgroundColor3 = Color3.new(1, 1, 1) }, bar)
	K.corner(fill, 10)
	K.new("UIGradient", { Color = ColorSequence.new(Color3.fromHex("#ff7a5a"), Color3.fromHex("#c8322b")) }, fill)
	K.label(info, string.format("Dano somado do servidor: <b>%s</b>  ·  jogadores: %d (a blindagem cresce com quem está no servidor, até %d)", U.fmt(total), players, E.ZEP_HP_MAX_PL), 13, { TextColor3 = K.C.khaki })
	local me = v and tonumber(v.me) or 0
	K.label(info, string.format("Seu dano: <b>%s</b>  ·  disparos: <b>%d/%d</b>  ·  posição: <b>%s</b>", U.fmt(d.dmg), d.shots, E.ZEP_SHOTS, me > 0 and (me .. "º") or "—"), 15)
	local brow = K.frame(info, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40) })
	K.list(brow, 8, true)
	local reload = G.zepReload(s)
	local fb = K.button(brow, "💥 Disparar o canhão", "red", function()
		Panels.act("zepFire")
	end)
	K.tag("btn:zep-fire", fb)
	if G.castle(s) < E.ZEP_HQ then
		K.disable(fb, "QG " .. E.ZEP_HQ)
	elseif not on then
		K.disable(fb, "Fora do céu")
	elseif down then
		K.disable(fb, "Abatido!")
	elseif d.shots >= E.ZEP_SHOTS then
		K.disable(fb, "Sem disparos")
	elseif reload > 0.5 then
		K.disable(fb, "Recarregando " .. math.ceil(reload) .. "s")
	else
		K.glow(fb)
	end
	K.button(brow, "🗺️ Ver no mapa", "blue", function()
		if Panels.hooks.go then
			Panels.hooks.go("zepMap")
		end
	end)
	if down and d.dmg > 0 and not d.box then
		local bb = K.button(c, "🏅 Abrir o Baú do Colosso", "gold", function()
			Panels.act("zepBox")
		end)
		K.tag("btn:zep-box", bb)
		K.glow(bb)
	elseif d.box then
		K.label(c, "✔ Baú do Colosso desta passagem já aberto.", 14, { TextColor3 = Color3.fromHex("#7fd17a") })
	end
	-- metas pessoais de dano
	K.h(c, "Metas de dano desta passagem", 18)
	local mg = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -7, 0, 112), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder }, mg)
	for i, tier in E.ZEP_TIERS do
		local got = d.got["t" .. i] == true
		local ready = not got and d.dmg >= tier.dmg
		local card = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = ready and Color3.fromHex("#3a4a2c") or Color3.fromHex("#252c1e") }, mg)
		K.corner(card, 10)
		K.stroke(card, ready and K.C.gold or K.C.olive3, ready and 2 or 1.2, 0.1)
		K.pad(card, 8, 6)
		K.list(card, 4)
		K.label(card, string.format("<b>Meta %d</b> · %s de dano", i, U.fmt(tier.dmg)), 14)
		K.label(card, K.rewardText(tier.rew), 12, { TextColor3 = K.C.khaki })
		local b = K.button(card, got and "✔ Aberta" or (ready and "🎁 Abrir" or (U.fmt(math.min(d.dmg, tier.dmg)) .. " / " .. U.fmt(tier.dmg))), ready and "green" or "ghost", function()
			if ready then
				SP.claim("zepClaim", { i = i })
			end
		end, { TextSize = 13 })
		if ready then
			K.tag("btn:zep-claim", b)
		else
			K.disable(b)
		end
	end
	-- ranking do servidor
	K.h(c, "Ranking de dano do servidor", 18)
	local list = v and v.top or {}
	if #list == 0 then
		K.label(c, "Ninguém acertou o dirigível nesta passagem ainda. Seja o primeiro!", 14, { TextColor3 = K.C.khaki })
	end
	for i, r in list do
		local mine = r.u == s.uid
		local medal = i == 1 and "🥇" or (i == 2 and "🥈" or (i == 3 and "🥉" or (i .. "º")))
		local line = K.label(c, string.format("%s  <b>%s</b>  ·  %s de dano", medal, tostring(r.n), U.fmt(tonumber(r.d) or 0)), 15, { TextColor3 = mine and K.C.gold or K.C.paper })
		if mine then
			line.Font = K.BOLD
		end
	end
	local parts = {}
	local from = 1
	for _, r in E.ZEP_RANK_REW do
		table.insert(parts, (from == r.upTo and (from .. "º") or (from .. "º a " .. r.upTo .. "º")) .. ": " .. K.rewardText(r.rew))
		from = r.upTo + 1
	end
	K.label(c, "<b>Prêmios por faixa</b> (pelo correio quando o dirigível vai embora): " .. table.concat(parts, "  ·  "), 13, { TextColor3 = K.C.khaki })
	SP.oddsGrid(c, s, E.ZEP_LOOT, "Baú do Colosso (para quem acertou, se o servidor derrubar)")
	K.label(c, string.format("Dano de cada tiro: %s × (1 + %d%% por nível do QG acima do 1), variando de %d%% a %d%%, com %d%% de chance de tiro certeiro (dano em dobro). %d disparos por passagem, um a cada %d s. Tudo é calculado no servidor.",
		U.fmt(E.ZEP_BASE), math.floor(E.ZEP_HQ_K * 100 + 0.5), math.floor(E.ZEP_SPREAD[1] * 100 + 0.5), math.floor(E.ZEP_SPREAD[2] * 100 + 0.5), math.floor(E.ZEP_CRIT * 100 + 0.5), E.ZEP_SHOTS, E.ZEP_GAP), 13, { TextColor3 = K.C.dim })
	SP.agenda(c, s)
end

function M.open()
	Panels.open("zep", "Dirigível Colosso", M.panel)
end

return M
