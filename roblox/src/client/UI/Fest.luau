-- 7x Kingdom — painel do Festival da Vitória: Confetes juntados (e o teto do dia), os rojões para soltar
-- (cada um estoura fogos sobre a base e traz um prêmio sorteado no servidor, com as chances aqui), a
-- trilha de 5 baús e a tabela de quanto vale cada atividade.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Missions = require(script.Parent:WaitForChild("Missions"))
local SP = require(script.Parent:WaitForChild("Specials"))
local E = G.EvData

local M = {}

function M.panel(c, s, st)
	local d = G.festState(s)
	local now = G.now()
	local _, on, start, stop = E.festWin(now)
	local status
	if on then
		status = "🎉 Festa na base! Termina em <b>" .. U.fmtTime(math.max(0, stop - now)) .. "</b>"
	else
		if start <= now then
			start += 604800
		end
		status = "Começa em <b>" .. U.fmtTime(math.max(0, start - now)) .. "</b> · de sexta a domingo"
	end
	SP.banner(c, "🎆", "Festival da Vitória", status, "#b04fbf", "#4a1f66")
	if G.castle(s) < E.FEST_HQ then
		K.label(c, "🔒 O Festival da Vitória libera no QG " .. E.FEST_HQ .. ".", 16, { TextColor3 = K.C.khaki })
	end
	-- Confetes e rojões
	local row = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 96) })
	local conf = K.new("Frame", { Size = UDim2.new(0.5, -5, 1, 0), BackgroundColor3 = Color3.fromHex("#3a2246") }, row)
	K.corner(conf, 12)
	K.stroke(conf, Color3.fromHex("#e07ae8"), 1.5, 0.2)
	K.new("TextLabel", { Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, Text = "🎊", TextSize = 46 }, conf)
	K.new("TextLabel", { Position = UDim2.fromOffset(74, 8), Size = UDim2.new(1, -80, 0, 34), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 30, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = U.fmt(d.pts) .. " Confetes" }, conf)
	K.new("TextLabel", { Position = UDim2.fromOffset(74, 44), Size = UDim2.new(1, -80, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextColor3 = K.C.khaki, TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format("Hoje: %s de %s (teto do dia)", U.fmt(d.dayPts), U.fmt(E.FEST_DAY_CAP)) }, conf)
	local bar = K.new("Frame", { Position = UDim2.new(0, 74, 0, 68), Size = UDim2.new(1, -86, 0, 12), BackgroundColor3 = Color3.fromHex("#1d1424") }, conf)
	K.corner(bar, 6)
	local f = K.new("Frame", { Size = UDim2.fromScale(math.clamp(d.dayPts / E.FEST_DAY_CAP, 0, 1), 1), BackgroundColor3 = Color3.fromHex("#e07ae8") }, bar)
	K.corner(f, 6)
	local rk = K.new("Frame", { Position = UDim2.new(0.5, 5, 0, 0), Size = UDim2.new(0.5, -5, 1, 0), BackgroundColor3 = Color3.fromHex("#2a2c46") }, row)
	K.corner(rk, 12)
	K.stroke(rk, K.C.gold, 1.5, 0.2)
	local rockets = G.festRockets(s)
	local ic = K.new("TextLabel", { Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, Text = "🎆", TextSize = 46 }, rk)
	if rockets > 0 then
		K.pop(ic, 0.6, 0.5)
	end
	K.new("TextLabel", { Position = UDim2.fromOffset(74, 6), Size = UDim2.new(1, -80, 0, 30), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 26, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = rockets .. (rockets == 1 and " rojão" or " rojões") }, rk)
	local brow = K.frame(rk, { Position = UDim2.fromOffset(74, 44), Size = UDim2.new(1, -80, 0, 40), BackgroundTransparency = 1 })
	K.list(brow, 6, true)
	local lb = K.button(brow, "🎆 Soltar rojão", "green", function()
		Panels.act("festLaunch")
	end)
	K.tag("btn:fest-launch", lb)
	if not on then
		K.disable(lb, "Fora do festival")
	elseif rockets <= 0 then
		K.disable(lb, "Junte Confetes")
	else
		K.glow(lb)
	end
	local nextR = E.FEST_ROCKET_PTS - d.pts % E.FEST_ROCKET_PTS
	K.label(c, string.format("Cada %d Confetes viram 1 rojão (faltam %d para o próximo) e todo dia do festival tem %d rojão grátis. Rojões soltos: %d.", E.FEST_ROCKET_PTS, nextR, E.FEST_FREE, d.n or 0), 13, { TextColor3 = K.C.khaki })
	if d.last then
		local g = E.FEST_ROCKETS[d.last.i]
		K.label(c, "Último rojão: " .. (g and g.ic or "🎆") .. " " .. tostring(d.last.label), 14, { TextColor3 = K.C.gold })
	end
	-- trilha de baús
	K.h(c, "Baús do festival", 18)
	Missions.chestTrack(c, st, "fest", E.FEST_TIERS, d.pts, function(i)
		return d.got["t" .. i] == true
	end, function(i)
		SP.claim("festClaim", { i = i })
	end, "btn:fest-claim")
	-- quanto vale cada atividade
	K.h(c, "Como juntar Confetes", 18)
	local keys = {}
	for k in E.FEST_PTS do
		table.insert(keys, k)
	end
	table.sort(keys, function(a, b)
		if E.FEST_PTS[a] ~= E.FEST_PTS[b] then
			return E.FEST_PTS[a] > E.FEST_PTS[b]
		end
		return a < b
	end)
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -6, 0, 26), CellPadding = UDim2.fromOffset(8, 4), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, k in keys do
		local chip = K.new("TextLabel", { LayoutOrder = i, BackgroundColor3 = Color3.fromHex("#2a2234"), Font = K.BODY, TextSize = 13, TextColor3 = K.C.paper, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			Text = '<font color="#e07ae8"><b>+' .. E.FEST_PTS[k] .. "</b></font>  " .. (E.FEST_PTS_NAME[k] or k) }, grid)
		K.corner(chip, 6)
		K.pad(chip, 8, 0)
	end
	SP.oddsGrid(c, s, E.FEST_ROCKETS, "Prêmio de cada rojão")
	K.label(c, "Baús que ficarem fechados quando o festival acabar chegam pelo correio.", 13, { TextColor3 = K.C.dim })
	SP.agenda(c, s)
end

function M.open()
	Panels.open("fest", "Festival da Vitória", M.panel)
end

return M
