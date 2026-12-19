-- 7x Kingdom — Guerra das Nações na interface: o placar global da semana (barras nas cores de cada
-- nação), a sua contribuição com os baús da semana, o prêmio da semana passada e a tabela de pontos.
-- Pontos, placar e prêmios são do servidor (server/NationWar.luau e as ações nwChest/nwClaim).
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))

local M = {}
local MEDAL = { "🥇", "🥈", "🥉", "4º", "5º" }

local function rewText(rew): string
	local parts = {}
	for _, r in { "gems", "gold", "food", "steel", "oil" } do
		if rew[r] then
			table.insert(parts, U.fmt(rew[r]) .. " " .. (r == "gems" and "💎" or Data.RES_ICON[r]))
		end
	end
	for it, n in rew.items or {} do
		local def = Data.ITEMS[it]
		table.insert(parts, tostring(n) .. "× " .. (def and def.name or it))
	end
	return table.concat(parts, " · ")
end
local function weekLeft(): number
	return (G.weekNum() + 1) * 604800 - 3 * 86400 - G.now()
end

-- placar: uma faixa por nação, com a bandeira em duas cores e a barra crescendo
local function board(c, s)
	local v = s._nwar
	local card = K.card(c, Color3.fromHex("#1d232b"))
	K.stroke(card, K.C.gold, 1.5, 0.3)
	K.label(card, string.format("<b>🌍 Placar da semana</b>  ·  todos os servidores  ·  termina em %s", U.fmtTime(math.max(0, weekLeft()))), 16, { TextColor3 = K.C.gold })
	local rank = G.nwRank(v and v.t or {})
	local top = math.max(1, rank[1].pts)
	for i, e in rank do
		local na = Data.NATION_BY_ID[e.id]
		local mine = s.nation == e.id
		local row = K.frame(card, { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Color3.fromHex(mine and "#26364a" or "#161b21") })
		K.corner(row, 8)
		if mine then
			K.stroke(row, Color3.fromHex("#8fc0ff"), 1.5, 0.1)
		end
		K.new("TextLabel", { Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, Font = K.HEAD, TextSize = i <= 3 and 22 or 16, TextColor3 = K.C.paper, Text = MEDAL[i] }, row)
		-- bandeira
		local flag = K.new("Frame", { Position = UDim2.fromOffset(44, 7), Size = UDim2.fromOffset(30, 20), BackgroundColor3 = Color3.fromHex(na.c1), BorderSizePixel = 0 }, row)
		K.corner(flag, 3)
		K.new("Frame", { Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = Color3.fromHex(na.c2), BorderSizePixel = 0 }, flag)
		K.new("TextLabel", { Position = UDim2.fromOffset(82, 0), Size = UDim2.fromOffset(150, 34), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = na.name .. (mine and " (sua)" or "") }, row)
		local track = K.new("Frame", { Position = UDim2.fromOffset(236, 9), Size = UDim2.new(1, -350, 0, 16), BackgroundColor3 = Color3.fromHex("#0e1216") }, row)
		K.corner(track, 8)
		local fill = K.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, track)
		K.corner(fill, 8)
		K.new("UIGradient", { Color = ColorSequence.new(Color3.fromHex(na.c1), Color3.fromHex(na.c2)) }, fill)
		TweenService:Create(fill, TweenInfo.new(0.7 + i * 0.08, Enum.EasingStyle.Quart), { Size = UDim2.fromScale(math.max(0.02, e.pts / top), 1) }):Play()
		K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.fromOffset(104, 34), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.gold, TextXAlignment = Enum.TextXAlignment.Right, Text = U.fmt(e.pts) }, row)
	end
	if not v then
		K.label(card, "O placar chega do servidor em alguns segundos.", 13, { TextColor3 = K.C.dim })
	end
end

-- sua contribuição: trilha com os quatro baús
local function chests(c, s, d)
	local card = K.card(c, Color3.fromHex("#2e3326"))
	K.stroke(card, K.C.gold, 1.2, 0.4)
	K.label(card, string.format("<b>🎖️ Seus pontos de guerra:</b> %s  ·  baús da semana", U.fmt(d.pts)), 16)
	-- baús espaçados por igual; a barra anda por trechos entre um baú e o seguinte
	local NC = #Data.NW_CHESTS
	local function xAt(i: number): number
		return (i - 0.5) / NC
	end
	local prog = 0
	local prevPts, prevX = 0, 0
	for i, ch in Data.NW_CHESTS do
		if d.pts >= ch.pts then
			prog = xAt(i)
		else
			prog = prevX + (xAt(i) - prevX) * math.clamp((d.pts - prevPts) / (ch.pts - prevPts), 0, 1)
			break
		end
		prevPts, prevX = ch.pts, xAt(i)
	end
	if d.pts >= Data.NW_CHESTS[NC].pts then
		prog = 1
	end
	local lane = K.frame(card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 96) })
	local track = K.new("Frame", { Position = UDim2.new(0, 0, 0, 16), Size = UDim2.new(1, 0, 0, 10), BackgroundColor3 = Color3.fromHex("#14180f") }, lane)
	K.corner(track, 5)
	local fill = K.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = K.C.gold }, track)
	K.corner(fill, 5)
	TweenService:Create(fill, TweenInfo.new(0.8, Enum.EasingStyle.Quart), { Size = UDim2.fromScale(prog, 1) }):Play()
	for i, ch in Data.NW_CHESTS do
		local f = xAt(i)
		local got = d.chests[tostring(i)]
		local can = not got and d.pts >= ch.pts
		local holder = K.frame(lane, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(f, 0, 0, 0), Size = UDim2.new(1 / NC, -10, 0, 96), BackgroundTransparency = 1 })
		local ic = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.fromHex(got and "#3a4a2a" or (can and "#e9b949" or "#3a3f33")), Font = K.HEAD, TextSize = 24, Text = got and "✔" or "🎁" }, holder)
		K.round(ic)
		K.stroke(ic, K.C.gold, 1.5, can and 0 or 0.6)
		if can then
			K.pop(ic, 0.1, 0.4)
		end
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.khaki, Text = U.fmt(ch.pts) .. " pts" }, holder)
		if can then
			K.tag("btn:nw-chest-" .. i, K.button(holder, "Abrir", "gold", function()
				Panels.act("nwChest", { i = i })
			end, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(84, 28), TextSize = 12 }))
		else
			K.new("TextLabel", { Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Font = K.BODY, TextSize = 11, TextWrapped = true, TextColor3 = K.C.dim, Text = rewText(ch.rew) }, holder)
		end
	end
end

function M.panel(c, s)
	local d = G.nwState(s)
	if not s.nation then
		local card = K.card(c, Color3.fromHex("#3a2a20"))
		K.label(card, "<b>Você ainda não tem nação.</b> Escolha uma para que os seus pontos de guerra contem para ela.", 15)
		K.button(card, "🏳️  Escolher nação", "gold", function()
			Panels.open("nation", "Nação", Panels.nationPanel)
		end)
	end
	board(c, s)
	chests(c, s, d)
	-- semana passada
	local place, why = G.nwClaimable(s)
	if place or why or (d.last and d.claimed == d.last.week) then
		local card = K.card(c, Color3.fromHex("#2a2418"))
		K.stroke(card, K.C.gold, 1.2, 0.3)
		local na = d.last and Data.NATION_BY_ID[d.last.nation]
		if place then
			local rew = Data.NW_RANK_REW[place]
			K.label(card, string.format("<b>🏅 Semana passada:</b> %s ficou em %dº lugar %s · você fez %s pontos", na and na.name or "?", place, place <= 3 and MEDAL[place] or "", U.fmt(d.last.pts)), 15)
			K.label(card, "Prêmio: " .. rewText(rew), 14, { TextColor3 = K.C.khaki })
			K.tag("btn:nw-claim", K.button(card, "🏅  Receber o prêmio", "gold", function()
				Panels.act("nwClaim")
			end))
		elseif why then
			K.label(card, "<b>🏅 Semana passada:</b> " .. why .. ". Faça pelo menos " .. Data.NW_MIN .. " pontos nesta semana para ganhar o prêmio da colocação.", 14, { TextColor3 = K.C.khaki })
		else
			K.label(card, "<b>🏅 Semana passada:</b> prêmio recebido.", 14, { TextColor3 = Color3.fromHex("#9be37a") })
		end
	end
	-- prêmios e pontos
	local info = K.card(c, Color3.fromHex("#1d2117"))
	K.label(info, "<b>Prêmios pela colocação da sua nação</b> (na semana seguinte, para quem fez " .. Data.NW_MIN .. "+ pontos):", 14)
	for i, rew in Data.NW_RANK_REW do
		K.label(info, MEDAL[i] .. "  " .. rewText(rew), 13, { TextColor3 = K.C.khaki })
	end
	K.label(info, "<b>Pontos por atividade</b>", 14)
	local keys = {}
	for k in Data.NW_PTS do
		table.insert(keys, k)
	end
	table.sort(keys, function(a, b)
		return Data.NW_PTS[a] > Data.NW_PTS[b]
	end)
	local parts = {}
	for _, k in keys do
		table.insert(parts, (Data.NW_PTS_NAME[k] or k) .. " <b>" .. Data.NW_PTS[k] .. "</b>")
	end
	K.label(info, table.concat(parts, "  ·  "), 13, { TextColor3 = K.C.dim })
end

function M.open()
	Panels.open("nwar", "Guerra das Nações", M.panel)
end

return M
