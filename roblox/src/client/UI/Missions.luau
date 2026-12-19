-- 7x Kingdom — missões (principal, diárias, conquistas), correio e ranking
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))

local M = {}
local act = Panels.act

local function tabs(c, st, list)
	local row = K.row(c, 8)
	for _, t in list do
		local label = t[2]
		if t[3] and t[3] > 0 then
			label ..= ' <font color="#ff7a6a">●' .. t[3] .. "</font>"
		end
		K.button(row, label, st.tab == t[1] and "gold" or "ghost", function()
			st.tab = t[1]
			Panels.refresh()
		end)
	end
end

-- trilha de baús igualmente espaçados; o escolhido mostra os prêmios embaixo
local function chestTrack(c, st, key: string, tiers, pts: number, isGot: (number) -> boolean, claim: (number) -> (), tagName: string?)
	local nT = #tiers
	local track = K.frame(c, { Size = UDim2.new(1, 0, 0, 118), BackgroundColor3 = Color3.fromHex("#1e2618") })
	K.corner(track, 12)
	K.stroke(track, Color3.fromHex("#4a5238"), 1, 0)
	-- fração preenchida: cada trecho vale um baú
	local frac = 0
	local prev = 0
	for _, tier in tiers do
		if pts >= tier.pts then
			frac += 1
			prev = tier.pts
		else
			frac += math.clamp((pts - prev) / (tier.pts - prev), 0, 1)
			break
		end
	end
	local x0, x1 = 0.08, 0.92
	local lineBg = K.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(x0, 0, 0, 46), Size = UDim2.new(x1 - x0, 0, 0, 10), BackgroundColor3 = Color3.fromHex("#0f140c") }, track)
	K.corner(lineBg, 5)
	local fill = K.new("Frame", { Size = UDim2.fromScale(frac / nT, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, lineBg)
	K.corner(fill, 5)
	K.new("UIGradient", { Color = ColorSequence.new(Color3.fromHex("#b8862e"), K.C.gold) }, fill)
	local you = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(x0 + (x1 - x0) * frac / nT, 0, 0, 34), Size = UDim2.fromOffset(84, 20), BackgroundColor3 = K.C.gold, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.ink, Text = "★ " .. U.fmt(pts), ZIndex = 3 }, track)
	K.corner(you, 10)
	local sk = "sel_" .. key
	if st[sk] == nil or tiers[st[sk]] == nil then
		for i in tiers do
			if not isGot(i) then
				st[sk] = i
				break
			end
		end
		st[sk] = st[sk] or nT
	end
	for i, tier in tiers do
		local got = isGot(i)
		local ready = not got and pts >= tier.pts
		local cx = x0 + (x1 - x0) * i / nT
		local sz = 44 + i * 3
		local node = K.new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(cx, 0, 0, 46), Size = UDim2.fromOffset(sz, sz), AutoButtonColor = true, ZIndex = 2,
			BackgroundColor3 = got and Color3.fromHex("#3a4a2c") or (ready and K.C.green or Color3.fromHex("#2c3424")),
			Text = got and "✔" or (i >= nT - 1 and "💰" or "🎁"), TextSize = got and 22 or 24, Font = K.BOLD, TextColor3 = got and K.C.gold or K.C.paper }, track)
		K.round(node)
		local sel = st[sk] == i
		K.stroke(node, sel and K.C.paper or (ready and Color3.fromHex("#ffd76a") or K.C.gold), sel and 3 or 2, (got or ready or sel) and 0 or 0.5)
		if ready then
			K.glow(node)
		end
		K.squish(node)
		node.Activated:Connect(function()
			st[sk] = i
			Panels.refresh()
		end)
		K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(cx, 0, 0, 78), Size = UDim2.fromOffset(110, 32), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, RichText = true,
			TextColor3 = (got or ready) and K.C.gold or K.C.khaki, Text = "Baú " .. i .. '\n<font size="12">' .. U.fmt(tier.pts) .. " pts</font>" }, track)
	end
	local i = st[sk]
	local tier = tiers[i]
	local got = isGot(i)
	local ready = not got and pts >= tier.pts
	local det = K.card(c, Color3.fromHex("#2c3424"))
	K.label(det, string.format("<b>Baú %d</b> · %s", i, got and '<font color="#7fd17a">✔ já resgatado</font>' or (ready and '<font color="#ffd76a">pronto para abrir!</font>' or ("faltam " .. U.fmt(tier.pts - pts) .. " pontos"))), 17)
	K.rewardTiles(det, tier.rew, 58)
	if ready then
		local b = K.button(det, "🎁 Resgatar baú " .. i, "green", function()
			claim(i)
			st[sk] = nil
		end)
		if tagName then
			K.tag(tagName, b)
		end
	end
end

-- cartão compacto de tarefa (grade de 2 colunas); state: 1 pronta, 2 em andamento, 3 concluída
local function taskGrid(c)
	local grid = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 84), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	return grid
end
local function taskCard(grid, k: number, iconText: string, title: string, sub: string?, cur: number, need: number, reward: string, state: number, onClaim: () -> (), badge: string?)
	local done, ready = state == 3, state == 1
	local card = K.new("Frame", { LayoutOrder = k, BackgroundColor3 = done and Color3.fromHex("#2c3424") or K.C.olive2 }, grid)
	K.corner(card, 10)
	K.stroke(card, ready and Color3.fromHex("#7fd17a") or Color3.fromHex("#4a5238"), ready and 2 or 1, 0)
	local icon = K.new("TextLabel", { Position = UDim2.fromOffset(10, badge and 6 or 12), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Color3.fromHex("#20261a"), Text = iconText, TextSize = 28 }, card)
	K.corner(icon, 10)
	K.stroke(icon, K.C.gold, 1, 0.5)
	if badge then
		K.new("TextLabel", { Position = UDim2.fromOffset(4, 60), Size = UDim2.fromOffset(64, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextColor3 = K.C.gold, Text = badge }, card)
	end
	local right = (ready or done) and 120 or 16
	K.new("TextLabel", { Position = UDim2.fromOffset(72, 6), Size = UDim2.new(1, -72 - right, 0, 42), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 14, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = done and K.C.dim or K.C.paper, Text = title .. (sub and ('\n<font size="12" color="#d8c99b">' .. sub .. "</font>") or "") }, card)
	local barBg = K.new("Frame", { Position = UDim2.fromOffset(72, 50), Size = UDim2.new(1, -72 - right, 0, 8), BackgroundColor3 = Color3.fromHex("#1b2015") }, card)
	K.corner(barBg, 4)
	local f = K.new("Frame", { Size = UDim2.fromScale(math.clamp(cur / math.max(1, need), 0, 1), 1), BackgroundColor3 = (ready or done) and K.C.green or K.C.gold }, barBg)
	K.corner(f, 4)
	K.new("TextLabel", { Position = UDim2.fromOffset(72, 60), Size = UDim2.new(1, -72 - right, 0, 18), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, RichText = true,
		TextColor3 = K.C.khaki, Text = U.fmt(math.min(cur, need)) .. " / " .. U.fmt(need) .. '   <font color="#e9b949">' .. reward .. "</font>" }, card)
	if ready then
		K.button(card, "Resgatar", "green", onClaim, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(102, 38), AutomaticSize = Enum.AutomaticSize.None })
	elseif done then
		K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(102, 38), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 18, TextColor3 = K.C.green, Text = "✔ Feita" }, card)
	end
	return card
end

local DAILY_ICON = { collect = "🧺", build = "🏗️", train = "🪖", research = "🔬", recruit = "🎖️", kill = "⚔️", gather = "⛏️", camp = "🗺️", speed = "⏱️", help = "🤝", scout = "🔍", quiz = "🎓" }
local function dailyTab(c, s, st)
	local pts = G.dailyPts(s)
	local head = K.card(c, K.C.olive3)
	K.label(head, "<b>Atividade de hoje: " .. pts .. " pontos</b> · renova em " .. U.fmtTime((G.dayNum() + 1) * 86400 - G.now()), 16)
	chestTrack(c, st, "daily", Data.DAILY_CHESTS, pts, function(i)
		return s.daily.chests["c" .. i] == true
	end, function(i)
		act("claimDailyChest", { i = i })
	end, "btn:daily-chest")
	-- tarefas em grade: prontas primeiro, concluídas por último
	local list = {}
	for i, d in Data.DAILY do
		local cur = s.daily.prog[d.id] or 0
		local state = s.daily.done[d.id] and 3 or (cur >= d.n and 1 or 2)
		table.insert(list, { d = d, cur = cur, state = state, i = i })
	end
	table.sort(list, function(a, b)
		if a.state ~= b.state then
			return a.state < b.state
		end
		return a.i < b.i
	end)
	local grid = taskGrid(c)
	for k, x in list do
		local d = x.d
		taskCard(grid, k, DAILY_ICON[d.id] or "📋", d.text, nil, x.cur, d.n, "+" .. d.pts .. " pts", x.state, function()
			act("claimDaily", { id = d.id })
		end)
	end
end

local ACH_ICON = { hq = "🏛️", power = "💪", built = "🏗️", trained = "🪖", kills = "⚔️", gathers = "🚚", camp = "🗺️", forts = "🏰", heroes = "🎖️", research = "🔬" }
local function achTab(c, s)
	K.label(c, "Conquistas valem para sempre. Cada degrau dá Diamantes.", 14, { TextColor3 = K.C.khaki })
	local list = table.clone(Data.ACHIEVEMENTS)
	-- prontas primeiro, completas por último
	local function rank(a)
		local i = G.achNext(s, a.id)
		if not i then
			return 3
		end
		return G.achValue(s, a.id) >= a.tiers[i] and 1 or 2
	end
	table.sort(list, function(a, b)
		local ra, rb = rank(a), rank(b)
		if ra ~= rb then
			return ra < rb
		end
		return a.id < b.id
	end)
	local grid = taskGrid(c)
	for k, a in list do
		local i = G.achNext(s, a.id)
		local val = G.achValue(s, a.id)
		local stars = string.rep("★", s.ach[a.id] or 0) .. string.rep("☆", #a.tiers - (s.ach[a.id] or 0))
		local title = a.name
		if i then
			local need = a.tiers[i]
			local txt = (need == 1 and a.one) or string.format(a.text, if string.find(a.text, "%%s") then U.fmt(need) else need)
			taskCard(grid, k, ACH_ICON[a.id] or "🏅", title, txt, val, need, "💎 " .. a.gems[i], val >= need and 1 or 2, function()
				act("claimAch", { id = a.id })
			end, stars)
		else
			taskCard(grid, k, ACH_ICON[a.id] or "🏅", title, "Todos os degraus concluídos", 1, 1, "completa", 3, function() end, stars)
		end
	end
end

-- Academia Militar: quiz histórico diário
local function quizTab(c, s)
	local q = G.quizState(s)
	local per = Data.QUIZ_PER_DAY
	local head = K.card(c, K.C.olive3)
	K.label(head, "<b>🎓 Academia Militar</b> · " .. per .. " perguntas por dia sobre a 1ª Guerra, a 2ª Guerra e a Guerra Fria", 15)
	K.label(head, string.format("Cada acerto: 🪙 %s · Acertar todas: %s", U.fmt(Data.QUIZ_GOLD * G.castle(s)), K.rewardText(Data.QUIZ_BONUS)), 13, { TextColor3 = K.C.khaki })
	local dots = {}
	for k = 1, per do
		dots[k] = k <= q.i and "●" or "○"
	end
	K.label(head, string.format('<font color="#e9b949">%s</font>  ·  %d acerto(s)', table.concat(dots, " "), q.right), 16)
	-- resposta anterior
	local last = q.last
	if last and Data.QUIZ[last.q] then
		local Q = Data.QUIZ[last.q]
		local fb = K.card(c, last.ok and Color3.fromHex("#2c4a2a") or Color3.fromHex("#4a2a26"))
		K.label(fb, last.ok and "<b>✔ Resposta certa!</b>" or ("<b>✘ Não foi dessa vez.</b> Resposta: <b>" .. Q.a[Q.ok] .. "</b>"), 15, { TextColor3 = last.ok and Color3.fromHex("#b8f0a0") or Color3.fromHex("#ffb0a6") })
		K.label(fb, Q.note, 14, { TextColor3 = K.C.paper })
	end
	if q.i >= per then
		local done = K.card(c)
		K.label(done, string.format("<b>Quiz de hoje concluído: %d de %d.</b>", q.right, per), 16)
		K.label(done, "Novas perguntas em " .. U.fmtTime((G.dayNum() + 1) * 86400 - G.now()), 14, { TextColor3 = K.C.khaki })
		return
	end
	local Q = Data.QUIZ[G.quizToday()[q.i + 1]]
	local card = K.card(c)
	K.label(card, "Pergunta " .. (q.i + 1) .. " de " .. per, 13, { TextColor3 = K.C.khaki })
	K.label(card, Q.q, 19, { Font = K.HEAD })
	local grid = K.frame(card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 44), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for k, ans in Q.a do
		local b = K.button(grid, string.char(64 + k) .. ")  " .. ans, "ghost", function()
			act("quiz", { pick = k })
		end, { LayoutOrder = k, AutomaticSize = Enum.AutomaticSize.None, TextWrapped = true })
		K.tag("btn:quiz" .. k, b)
	end
end

function M.questsPanel(c, s, st, tab: string?)
	st.tab = st.tab or tab or "main"
	tabs(c, st, { { "main", "Principal" }, { "daily", "Diárias", G.dailyReady(s) }, { "ach", "Conquistas", G.achReady(s) }, { "quiz", "🎓 Academia", G.quizReady(s) } })
	if st.tab == "daily" then
		dailyTab(c, s, st)
	elseif st.tab == "ach" then
		achTab(c, s)
	elseif st.tab == "quiz" then
		quizTab(c, s)
	else
		Panels.questsPanel(c, s)
	end
end

-- ---------- correio ----------
function M.mailPanel(c, s, st)
	local top = K.row(c, 8)
	K.button(top, "Resgatar tudo", "green", function()
		act("claimAllMail")
	end)
	if #s.mail == 0 then
		K.label(c, "Nenhuma carta.", 15)
	end
	for _, m in s.mail do
		local pending = m.rew and not m.claimed
		local open = st.open == m.id
		local fresh = not m.read or pending
		local card = K.frame(c, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = fresh and Color3.fromHex("#4a4630") or K.C.olive2 })
		K.corner(card, 10)
		K.stroke(card, fresh and K.C.gold or Color3.fromHex("#4a5238"), fresh and 1.5 or 1, fresh and 0.3 or 0)
		K.new("UISizeConstraint", { MinSize = Vector2.new(0, 76) }, card)
		K.new("UIPadding", { PaddingLeft = UDim.new(0, 80), PaddingRight = UDim.new(0, 236), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, card)
		K.list(card, 4)
		local overlay = K.frame(card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = -1 })
		local icon = K.new("TextLabel", { Position = UDim2.fromOffset(-70, 0), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = Color3.fromHex("#20261a"), Text = pending and "🎁" or (m.read and "📨" or "📩"), TextSize = 30 }, overlay)
		K.corner(icon, 10)
		K.stroke(icon, K.C.gold, 1, 0.5)
		if not m.read then
			local dot = K.new("Frame", { Position = UDim2.fromOffset(-24, -4), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = K.C.red }, overlay)
			K.round(dot)
		end
		local btns = K.frame(overlay, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 226, 0, 4), Size = UDim2.fromOffset(216, 38) })
		K.list(btns, 8, true, Enum.HorizontalAlignment.Right)
		K.button(btns, open and "Fechar" or "Ler", "ghost", function()
			st.open = (not open) and m.id or nil
			if not m.read then
				act("readMail", { id = m.id })
			else
				Panels.refresh()
			end
		end)
		if pending then
			K.button(btns, "Resgatar", "green", function()
				act("claimMail", { id = m.id })
			end)
		else
			K.button(btns, "Apagar", "red", function()
				act("delMail", { id = m.id })
			end)
		end
		K.label(card, m.title, 17, { Font = K.HEAD, TextColor3 = fresh and K.C.gold or K.C.paper })
		K.label(card, "🕑 há " .. U.fmtTime(G.now() - m.t) .. (m.rew and (m.claimed and " · recompensa recebida ✔" or " · contém recompensa") or ""), 12, { TextColor3 = K.C.dim })
		if open then
			K.label(card, m.text, 14)
		end
		if m.rew and (open or pending) then
			K.rewardTiles(card, m.rew, 50)
		end
	end
end

-- ---------- ranking ----------
local MEDAL = { "🥇", "🥈", "🥉" }
local PODIUM = { { h = 150, col = "#8a6a22" }, { h = 124, col = "#6b6f72" }, { h = 108, col = "#7a4a2a" } }
-- pódio dos 3 primeiros: 2º à esquerda, 1º no meio, 3º à direita
local function podium(c, list, valueOf: (any) -> string, meUid: number?)
	if #list == 0 then
		return
	end
	local box = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 160) })
	for slot, i in { 2, 1, 3 } do
		local e = list[i]
		if e then
			local pd = PODIUM[i]
			local col = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new((slot - 0.5) / 3, 0, 1, 0), Size = UDim2.new(1 / 3, -14, 0, pd.h), BackgroundColor3 = Color3.new(1, 1, 1) }, box)
			K.corner(col, 12)
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(pd.col), Color3.fromHex("#1f2418")) }, col)
			K.stroke(col, e.uid == meUid and K.C.paper or Color3.fromHex(pd.col):Lerp(Color3.new(1, 1, 1), 0.3), e.uid == meUid and 2.5 or 1.5, 0)
			K.new("TextLabel", { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Text = MEDAL[i], TextSize = 34 }, col)
			K.new("TextLabel", { Position = UDim2.fromOffset(8, 48), Size = UDim2.new(1, -16, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 19, TextColor3 = K.C.paper, TextTruncate = Enum.TextTruncate.AtEnd,
				Text = e.name .. ((e.tag and e.tag ~= "") and (" [" .. e.tag .. "]") or "") }, col)
			K.new("TextLabel", { Position = UDim2.fromOffset(8, 74), Size = UDim2.new(1, -16, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.gold, Text = valueOf(e) }, col)
		end
	end
end
local function rankRow(c, i: number, e, value: string, mine: boolean)
	local card = K.frame(c, { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = mine and K.C.olive3 or K.C.olive2 })
	K.corner(card, 8)
	if mine then
		K.stroke(card, K.C.gold, 1.5, 0.2)
	end
	local num = K.new("TextLabel", { Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(44, 28), BackgroundColor3 = Color3.fromHex("#20261a"), Font = K.HEAD, TextSize = 16, TextColor3 = K.C.khaki, Text = "#" .. i }, card)
	K.corner(num, 6)
	K.new("TextLabel", { Position = UDim2.fromOffset(60, 0), Size = UDim2.new(0.62, -60, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, RichText = true,
		Text = e.name .. ((e.tag and e.tag ~= "") and (' <font color="#d8c99b">[' .. e.tag .. "]</font>") or "") }, card)
	K.new("TextLabel", { Position = UDim2.fromScale(0.62, 0), Size = UDim2.new(0.38, -12, 1, 0), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.gold, TextXAlignment = Enum.TextXAlignment.Right, Text = value }, card)
end
function M.rankPanel(c, s, st)
	local r = s.rank
	K.label(c, "Os comandantes mais poderosos de todos os servidores. Atualiza a cada minuto.", 14, { TextColor3 = K.C.khaki })
	local me = K.card(c, K.C.olive3)
	K.label(me, string.format("<b>Você</b> · Poder %s · %s", U.fmt(G.power(s)), (r and r.me) and ("#" .. r.me) or "fora do top 100"), 16)
	if not r or not r.list or #r.list == 0 then
		K.label(c, "Carregando o ranking… (no Studio sem acesso à API, o ranking fica vazio)", 15)
		return
	end
	podium(c, r.list, function(x)
		return "⚔ " .. U.fmt(x.power)
	end, s.uid)
	for i, e in r.list do
		if i > 3 then
			rankRow(c, i, e, "⚔ " .. U.fmt(e.power), e.uid == s.uid)
		end
	end
end

-- ---------- evento semanal ----------
local function rankRows(c, list, valueOf: (any) -> string, meUid: number?)
	podium(c, list, valueOf, meUid)
	for i, e in list do
		if i > 3 then
			rankRow(c, i, e, valueOf(e), e.uid == meUid)
		end
	end
end

function M.eventPanel(c, s, st, tab: string?)
	st.tab = st.tab or tab or "event"
	local ev = G.event(s)
	local e = s.event
	tabs(c, st, { { "event", ev.icon .. " Evento", G.eventReady(s) }, { "rank", "🏆 Ranking do evento" }, { "prizes", "🎁 Prêmios" } })
	local head = K.card(c, Color3.fromHex("#22344a"))
	K.label(head, "<b>" .. ev.icon .. " " .. ev.name .. "</b>", 22, { Font = K.HEAD, TextColor3 = K.C.gold })
	K.label(head, ev.desc, 14)
	K.label(head, "Termina em <b>" .. U.fmtTime(G.eventEnds() - G.now()) .. "</b> · seus pontos: <b>" .. U.fmt(e.pts) .. "</b>", 15)
	if st.tab == "rank" then
		local r = s.evRank
		K.label(c, "Os 100 melhores do reino nesta semana ganham Diamantes e Ordens de Convocação pelo correio.", 14, { TextColor3 = K.C.khaki })
		local me = K.card(c, K.C.olive3)
		K.label(me, string.format("<b>Você</b> · %s pontos · %s", U.fmt(e.pts), (r and r.me) and ("#" .. r.me) or "fora do top 100"), 16)
		if not r or not r.list or #r.list == 0 then
			K.label(c, "Ninguém pontuou ainda nesta semana. Seja o primeiro!", 15)
			return
		end
		rankRows(c, r.list, function(x)
			return "★ " .. U.fmt(x.pts)
		end, s.uid)
		return
	elseif st.tab == "prizes" then
		K.h(c, "Prêmios do ranking semanal", 18)
		local from = 1
		for _, r in Data.EVENT_RANK_REW do
			local card = K.card(c)
			K.label(card, "<b>" .. (from == r.upTo and (from .. "º lugar") or (from .. "º a " .. r.upTo .. "º")) .. "</b> · " .. K.rewardText(r.rew), 15)
			from = r.upTo + 1
		end
		if e.last then
			local lev = G.eventOf(e.last.wk)
			K.label(c, "Semana passada (" .. lev.name .. "): " .. U.fmt(e.last.pts) .. " pontos." .. (e.last.paid and " Resultado entregue." or " O prêmio chega pelo correio pouco depois da virada."), 14, { TextColor3 = K.C.khaki })
		end
		local nxt = G.eventOf(G.weekNum() + 1)
		K.label(c, "Próxima semana: " .. nxt.icon .. " <b>" .. nxt.name .. "</b> — " .. nxt.desc, 14, { TextColor3 = K.C.khaki })
		return
	end
	chestTrack(c, st, "ev", Data.EVENT_TIERS, e.pts, function(i)
		return e.got["t" .. i] == true
	end, function(i)
		act("claimEvent", { i = i })
	end, "btn:event-claim")
	K.h(c, "Como pontuar", 18)
	for _, h in ev.how do
		K.label(c, "• " .. h, 14)
	end
end

return M
