-- 7x Kingdom — missões (principal, diárias, conquistas), correio e ranking
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))
local Sfx = require(script.Parent.Parent:WaitForChild("Sfx"))
local RunService = game:GetService("RunService")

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

M.chestTrack = chestTrack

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
	-- insígnia: dourada e brilhando quando dá para resgatar, azul em andamento, aço quando concluída
	K.icon(card, iconText, 52, ready and "gold" or (done and "steel" or "blue"), { Position = UDim2.fromOffset(10, badge and 5 or 12) }, { shape = "tile", ready = ready })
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

local DAILY_ICON = { collect = "🧺", build = "🏗️", train = "🪖", research = "🔬", recruit = "🎖️", kill = "⚔️", gather = "⛏️", camp = "🗺️", speed = "⏱️", help = "🤝", scout = "🔍", quiz = "🎓", mini = "🎯" }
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

local ACH_ICON = { hq = "🏛️", power = "💪", built = "🏗️", trained = "🪖", kills = "⚔️", gathers = "🚚", camp = "🗺️", forts = "🏰", heroes = "🎖️", research = "🔬", bossDmg = "🚂", parades = "🎺", arenaWins = "🏟️", league = "🏆", bossKills = "🛡️", pvpWins = "🏴", bonds = "📜", chron = "📖", guard = "🛡️", mines = "💣", atw = "🏰", morse = "📡", ciphers = "🔐", airdrops = "📦", space = "🚀", ops = "🚁", air = "✈️", assist = "📦", codes = "🎟️", reinf = "🪖", radar = "📡", flags = "🚩", digs = "🗺️", nwar = "🌍", forged = "⚒️", monu = "🗽", flak = "✈️", ws = "🛠️", seaSunk = "🌊" }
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
			local txt = (a.stat == "league" and string.format(a.text, Data.LEAGUES[need] and Data.LEAGUES[need].name or tostring(need)))
				or (need == 1 and a.one) or string.format(a.text, if string.find(a.text, "%%s") then U.fmt(need) else need)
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

-- Sala de Criptografia: girar o rotor até a mensagem do dia fazer sentido
local MONO = Enum.Font.RobotoMono
local function cipherTab(c, s, st)
	local d = G.dayNum()
	local cm, shift = G.cipherOf(d)
	local solved = s.cipher and s.cipher.day == d
	st.rot = st.rot or 0
	local head = K.card(c, Color3.fromHex("#1e2a22"))
	K.stroke(head, Color3.fromHex("#6fbf7a"), 1.5, 0.3)
	K.label(head, "<b>🔐 Sala de Criptografia</b>  ·  uma mensagem cifrada por dia", 16, { TextColor3 = Color3.fromHex("#b8f0c0") })
	K.label(head, string.format("Prêmio: %d 💎 e %s 🪙  ·  %d mensagens decifradas", Data.CIPHER_GEMS, U.fmt(Data.CIPHER_GOLD * G.castle(s)), s.cipher and s.cipher.n or 0), 13, { TextColor3 = K.C.gold })
	-- fita do telégrafo: texto cifrado e o que o rotor mostra
	local enc = G.caesar(cm.msg, shift)
	local shown = solved and cm.msg or G.caesar(enc, st.rot)
	local right = solved or (st.rot + shift) % 26 == 0
	local tape = K.card(c, Color3.fromHex("#efe5c8"))
	K.stroke(tape, right and Color3.fromHex("#2e7d32") or Color3.fromHex("#8a7a5a"), right and 3 or 1.5, 0)
	K.label(tape, "MENSAGEM INTERCEPTADA", 12, { Font = K.BOLD, TextColor3 = Color3.fromHex("#8a1f1f") })
	K.label(tape, enc, 22, { Font = MONO, TextColor3 = Color3.fromHex("#5a4e38") })
	K.label(tape, "DECIFRADA PELO ROTOR", 12, { Font = K.BOLD, TextColor3 = right and Color3.fromHex("#2e7d32") or Color3.fromHex("#3d5a80") })
	K.label(tape, shown, 26, { Font = MONO, TextColor3 = right and Color3.fromHex("#1b5e20") or Color3.fromHex("#2a2418") })
	if solved then
		local done = K.card(c, Color3.fromHex("#2c4a2a"))
		K.label(done, "<b>✔ Mensagem decifrada!</b>  " .. cm.y .. " · " .. cm.src, 15, { TextColor3 = Color3.fromHex("#b8f0a0") })
		K.label(done, "Nova mensagem em " .. U.fmtTime((d + 1) * 86400 - G.now()), 13, { TextColor3 = K.C.khaki })
		K.label(c, Data.CIPHER_TEXT, 13, { TextColor3 = K.C.dim })
		return
	end
	-- rotor e tabela de troca das letras
	local box = K.card(c, K.C.olive3)
	local row = K.row(box, 10)
	local function turn(dk: number)
		st.rot = (st.rot + dk) % 26
		Sfx.play("tab")
		Panels.refresh()
	end
	local bl = K.button(row, "◀◀", "ghost", function()
		turn(-5)
	end)
	K.tag("btn:rotorBack5", bl)
	local b1 = K.button(row, "◀", "ghost", function()
		turn(-1)
	end)
	K.tag("btn:rotorBack", b1)
	local wheel = K.frame(row, { Size = UDim2.fromOffset(96, 44), BackgroundColor3 = Color3.fromHex("#2a2a26") })
	K.corner(wheel, 10)
	K.stroke(wheel, K.C.gold, 2, 0)
	K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = MONO, TextSize = 24, TextColor3 = K.C.gold, Text = string.format("%02d", st.rot) }, wheel)
	local b2 = K.button(row, "▶", "ghost", function()
		turn(1)
	end)
	K.tag("btn:rotorFwd", b2)
	local b3 = K.button(row, "▶▶", "ghost", function()
		turn(5)
	end)
	K.tag("btn:rotorFwd5", b3)
	local alpha = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	K.label(box, alpha, 15, { Font = MONO, TextColor3 = K.C.khaki })
	K.label(box, G.caesar(alpha, st.rot), 15, { Font = MONO, TextColor3 = K.C.paper })
	K.label(box, "Cada letra da linha de cima vira a de baixo. Quando a fita mostrar palavras de verdade, envie.", 12, { TextColor3 = K.C.dim })
	local send = K.button(box, "📨  Enviar decodificação", right and "green" or "gold", function()
		act("cipherSolve", { shift = st.rot })
	end)
	K.tag("btn:cipherSend", send)
	K.label(c, Data.CIPHER_TEXT, 13, { TextColor3 = K.C.dim })
end

-- Campo de Tiro de Artilharia: ângulo e carga contra o vento (a mira fica guardada entre aberturas)
local aim = { ang = 45, pow = 35 }
local function dec(v: number): string
	return (string.gsub(string.format("%.1f", v), "%.", ","))
end
local function rangeTab(c, s)
	local head = K.card(c, Color3.fromHex("#2a2620"))
	K.stroke(head, Color3.fromHex("#e0a04a"), 1.5, 0.3)
	K.label(head, "<b>🎯 Campo de Tiro de Artilharia</b>  ·  " .. Data.RANGE_SHOTS .. " tiros por dia", 16, { TextColor3 = Color3.fromHex("#ffd9a0") })
	K.label(head, string.format("Cada ponto vale %s 🪙  ·  %d tiros na mosca no mesmo dia: +%d 💎  ·  %d na mosca no total", U.fmt(Data.RANGE_GOLD * G.castle(s)), Data.RANGE_SHOTS, Data.RANGE_PERFECT_GEMS, s.stats.bullseyes or 0), 13, { TextColor3 = K.C.gold })
	if G.castle(s) < Data.RANGE_HQ then
		K.label(c, "🔒 O Campo de Tiro abre no QG " .. Data.RANGE_HQ .. ".", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		return
	end
	local left = G.rangeLeft(s)
	local today = (s.range and s.range.day == G.dayNum()) and s.range.shots or {}
	if left > 0 then
		local i = #today + 1
		local dist, wind = G.rangeTarget(s, i)
		local box = K.card(c, K.C.olive3)
		local wtxt = wind == 0 and "sem vento" or string.format("%s %s m/s² (%s)", wind > 0 and "➡" or "⬅", dec(math.abs(wind)), wind > 0 and "a favor" or "contra")
		K.label(box, string.format("<b>Tiro %d de %d</b>  ·  🎯 alvo a <b>%d m</b>  ·  🌬️ vento %s", i, Data.RANGE_SHOTS, dist, wtxt), 16)
		local function ctl(name: string, key: string, unit: string, lo: number, hi: number)
			local row = K.row(box, 8)
			K.label(row, name, 15, { Font = K.BOLD, TextColor3 = K.C.khaki, Size = UDim2.fromOffset(70, 40), AutomaticSize = Enum.AutomaticSize.None })
			for _, dk in { -5, -1 } do
				local b = K.button(row, (dk == -5 and "−5" or "−1"), "ghost", function()
					aim[key] = math.clamp(aim[key] + dk, lo, hi)
					Sfx.play("tab")
					Panels.refresh()
				end)
				K.tag("btn:range_" .. key .. dk, b)
			end
			local wheel = K.frame(row, { Size = UDim2.fromOffset(96, 44), BackgroundColor3 = Color3.fromHex("#2a2a26") })
			K.corner(wheel, 10)
			K.stroke(wheel, K.C.gold, 2, 0)
			K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = MONO, TextSize = 24, TextColor3 = K.C.gold, Text = aim[key] .. unit }, wheel)
			for _, dk in { 1, 5 } do
				local b = K.button(row, "+" .. dk, "ghost", function()
					aim[key] = math.clamp(aim[key] + dk, lo, hi)
					Sfx.play("tab")
					Panels.refresh()
				end)
				K.tag("btn:range_" .. key .. "+" .. dk, b)
			end
		end
		ctl("Ângulo", "ang", "°", Data.RANGE_ANGLE[1], Data.RANGE_ANGLE[2])
		ctl("Carga", "pow", "", Data.RANGE_POWER[1], Data.RANGE_POWER[2])
		local fireB = K.button(box, "💥  FOGO!", "red", function()
			act("rangeFire", { angle = aim.ang, power = aim.pow })
		end)
		K.tag("btn:rangeFire", fireB)
		K.label(box, "Dica: 45° vai mais longe. Caiu curto? Aumente a carga. Caiu longo? Diminua, ou levante o cano.", 12, { TextColor3 = K.C.dim })
	else
		local done = K.card(c, Color3.fromHex("#2c3a2a"))
		K.label(done, "<b>✔ Munição de hoje usada.</b>  Novos alvos em " .. U.fmtTime((G.dayNum() + 1) * 86400 - G.now()), 15, { TextColor3 = Color3.fromHex("#b8f0a0") })
	end
	-- relatório do observador
	if #today > 0 then
		K.label(c, "<b>Relatório do observador</b>", 16, { Font = K.HEAD, TextColor3 = K.C.khaki })
		for i, sh in today do
			local side = sh.miss < 0.05 and "em cheio" or ((sh.x < sh.dist and "curto " or "longo ") .. dec(sh.miss) .. " m")
			local _, label = G.rangeScore(sh.miss)
			K.label(c, string.format("Tiro %d: %d° · carga %d → caiu a %s m (alvo %d m) · %s · <b>%s%s</b>", i, sh.angle, sh.power, dec(sh.x), sh.dist, side, label, sh.pts > 0 and (" +" .. sh.pts) or ""), 14, { TextColor3 = sh.pts >= 3 and K.C.gold or K.C.paper })
		end
	end
	local parts = {}
	for _, sc in Data.RANGE_SCORE do
		table.insert(parts, string.format("até %d m: %d pt%s", sc.m, sc.pts, sc.pts > 1 and "s" or ""))
	end
	K.label(c, "Pontuação: " .. table.concat(parts, "  ·  "), 13, { TextColor3 = K.C.khaki })
	K.label(c, Data.RANGE_TEXT, 13, { TextColor3 = K.C.dim })
end

-- Sapadores: campo minado do dia. As bandeiras ficam só no cliente; cada passo vai ao servidor.
local sap = { key = "", flags = {} :: { [number]: boolean }, flag = false }
local NUM_COLOR = { "#2f6fd6", "#2e8a3a", "#c8372d", "#283f8f", "#8a2a2a", "#2a8a8a", "#222222", "#555555" }
local function minesTab(c, s)
	local m = s.mines
	local W, H = Data.MINES_W, Data.MINES_H
	if G.castle(s) < Data.MINES_HQ then
		K.label(c, "<b>💣 Sapadores</b>", 18, { TextColor3 = Color3.fromHex("#ffe2a0") })
		K.label(c, "🔒 Os Sapadores abrem no QG " .. Data.MINES_HQ .. ".", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		K.label(c, Data.MINES_TEXT, 13, { TextColor3 = K.C.dim })
		return
	end
	local key = m.day .. ":" .. m.n
	if sap.key ~= key then
		sap.key, sap.flags = key, {}
	end
	local playing = m.state == "play"
	local grid = m.grid
	local body = K.row(c, 14)
	-- o campo
	local CELL, GAP, PAD = 33, 3, 6
	local FW = W * CELL + (W - 1) * GAP + PAD * 2
	local field = K.frame(body, { Size = UDim2.fromOffset(FW, H * CELL + (H - 1) * GAP + PAD * 2), BackgroundColor3 = Color3.fromHex("#3b2f1e") })
	K.corner(field, 12)
	K.stroke(field, Color3.fromHex("#1c160c"), 2, 0)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#8a6a40"), Color3.fromHex("#5a4428")) }, field)
	local flags = 0
	for i = 1, W * H do
		local ch = #grid == W * H and string.sub(grid, i, i) or "."
		local x, y = (i - 1) % W, (i - 1) // W
		local closed = ch == "."
		local flagged = closed and sap.flags[i] == true
		if flagged then
			flags += 1
		end
		local bg = closed and Color3.fromHex("#6f8f44") or (ch == "X" and Color3.fromHex("#b8362a") or (ch == "*" and Color3.fromHex("#6e5a40") or Color3.fromHex("#d9c497")))
		local cell = K.new(closed and playing and "TextButton" or "TextLabel", {
			Position = UDim2.fromOffset(PAD + x * (CELL + GAP), PAD + y * (CELL + GAP)), Size = UDim2.fromOffset(CELL, CELL),
			BackgroundColor3 = bg, BorderSizePixel = 0, Font = K.BOLD, TextSize = 19, RichText = true, Text = "",
			TextColor3 = K.C.ink,
		}, field)
		K.corner(cell, 6)
		if closed then
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#a6c56e"), Color3.fromHex("#5b7a34")) }, cell)
			K.stroke(cell, Color3.fromHex("#33461c"), 1.5, 0.1)
			cell.Text = flagged and "🚩" or ""
		elseif ch == "X" then
			cell.Text = "💥"
		elseif ch == "*" then
			cell.Text = sap.flags[i] and "🚩" or "💣"
		elseif ch ~= "0" then
			cell.Text = ch
			cell.TextColor3 = Color3.fromHex(NUM_COLOR[tonumber(ch) or 1] or "#222222")
			K.stroke(cell, Color3.fromHex("#a8935f"), 1, 0.3)
		else
			K.stroke(cell, Color3.fromHex("#a8935f"), 1, 0.5)
		end
		if closed and playing then
			K.tag("btn:mine" .. i, cell)
			;(cell :: TextButton).Activated:Connect(function()
				if sap.flag then
					sap.flags[i] = not sap.flags[i] or nil
					Sfx.play("tab")
					Panels.refresh()
				elseif not sap.flags[i] then
					act("minesOpen", { i = i })
				end
			end)
		end
	end
	-- painel lateral
	local side = K.auto(body, 5, { Size = UDim2.new(1, -(FW + 16), 0, 0) })
	local cleared = G.minesCleared(s)
	K.label(side, "<b>💣 Sapadores</b>  ·  " .. Data.MINES_N .. " minas escondidas", 17, { TextColor3 = Color3.fromHex("#ffe2a0") })
	K.label(side, string.format("Casa limpa: %s 🪙  ·  campo todo: +%d 💎  ·  %d por dia  ·  %d limpos", U.fmt(Data.MINES_GOLD * math.max(1, G.castle(s))), Data.MINES_WIN_GEMS, Data.MINES_DAY, m.won or 0), 12, { TextColor3 = K.C.gold })
	if playing then
		K.label(side, string.format("<b>Limpas:</b> %d de %d   ·   <b>🚩</b> %d de %d", cleared, W * H - Data.MINES_N, flags, Data.MINES_N), 14)
		local mode = K.row(side, 6)
		local dig = K.button(mode, "⛏ Cavar", sap.flag and "ghost" or "gold", function()
			sap.flag = false
			Panels.refresh()
		end)
		K.tag("btn:mineDig", dig)
		local fl = K.button(mode, "🚩 Marcar", sap.flag and "gold" or "ghost", function()
			sap.flag = true
			Panels.refresh()
		end)
		K.tag("btn:mineFlag", fl)
		K.label(side, sap.flag and "Toque numa casa para pôr ou tirar a bandeira." or "Toque para cavar. O número diz quantas minas há em volta.", 12, { TextColor3 = K.C.dim })
		if cleared > 0 then
			local stop = K.button(side, "🏳 Recuar com " .. U.fmt(G.minesGold(s, cleared)) .. " 🪙", "ghost", function()
				act("minesStop")
			end)
			K.tag("btn:minesStop", stop)
			K.label(side, "Se pisar numa mina, leva só metade.", 12, { TextColor3 = K.C.dim })
		end
	else
		if m.state == "win" then
			K.label(side, "<b>🎖️ Campo limpo!</b>\nCaminho aberto para os tanques.", 16, { TextColor3 = Color3.fromHex("#b8f0a0") })
		elseif m.state == "boom" then
			K.label(side, "<b>💥 Uma mina explodiu.</b>\nOs sapadores recuaram com metade do ouro.", 16, { TextColor3 = Color3.fromHex("#ffb0a0") })
		elseif m.state == "stop" then
			K.label(side, "<b>🏳 Os sapadores recuaram</b> com o ouro das casas limpas.", 16, { TextColor3 = K.C.khaki })
		else
			K.label(side, "<b>Um campo minado novo espera os seus sapadores.</b>", 16, { TextColor3 = K.C.khaki })
		end
		local left = G.minesLeft(s)
		if left > 0 then
			local nb = K.button(side, "⛏ Abrir campo novo (" .. left .. " hoje)", "green", function()
				sap.flag = false
				act("minesNew")
			end)
			K.glow(nb)
			K.tag("btn:minesNew", nb)
			K.label(side, "O primeiro passo nunca cai numa mina.", 12, { TextColor3 = K.C.dim })
		else
			K.label(side, "✔ Campos de hoje feitos. Novos em " .. U.fmtTime((G.dayNum() + 1) * 86400 - G.now()), 14, { TextColor3 = K.C.khaki })
		end
	end
	K.label(c, Data.MINES_TEXT, 13, { TextColor3 = K.C.dim })
end

-- para as telas de teste: marca uma casa com bandeira
function M._flagMines(i: number)
	sap.flags[i] = true
end

-- Telégrafo Morse: o jogador monta a palavra do dia com pontos e traços
local tele = { day = -1, letters = { "" } }
local function morseTab(c, s)
	local d = G.dayNum()
	local wd = G.morseWord(d)
	local word = wd.w
	if tele.day ~= d then
		tele.day, tele.letters = d, { "" }
	end
	local head = K.card(c, Color3.fromHex("#1e2430"))
	K.stroke(head, Color3.fromHex("#7fb0e0"), 1.5, 0.3)
	K.label(head, "<b>📡 Telégrafo</b>  ·  transmita a palavra do dia em código Morse", 16, { TextColor3 = Color3.fromHex("#cfe4ff") })
	K.label(head, string.format("Prêmio: %d 💎 e %s 🪙  ·  %d mensagens transmitidas", Data.MORSE_GEMS, U.fmt(Data.MORSE_GOLD * G.castle(s)), s.morse and s.morse.n or 0), 13, { TextColor3 = K.C.gold })
	if G.castle(s) < Data.MORSE_HQ then
		K.label(c, "🔒 O telégrafo abre no QG " .. Data.MORSE_HQ .. ".", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		return
	end
	local done = s.morse and s.morse.day == d
	-- fita: cada letra com os sinais digitados embaixo
	local tape = K.card(c, Color3.fromHex("#efe5c8"))
	K.label(tape, "MENSAGEM PARA TRANSMITIR", 12, { Font = K.BOLD, TextColor3 = Color3.fromHex("#8a1f1f") })
	local row = K.row(tape, 6)
	local cur = #tele.letters
	for i = 1, #word do
		local ch = string.sub(word, i, i)
		local typed = done and Data.MORSE[ch] or (tele.letters[i] or "")
		local okL = typed == Data.MORSE[ch]
		local active = not done and i == cur
		local cell = K.frame(row, { Size = UDim2.fromOffset(78, 66), BackgroundColor3 = active and Color3.fromHex("#fff6d8") or Color3.fromHex("#e4d8b4") })
		K.corner(cell, 8)
		K.stroke(cell, active and Color3.fromHex("#c8322b") or (okL and typed ~= "" and Color3.fromHex("#2e7d32") or Color3.fromHex("#8a7a5a")), active and 2.5 or 1.5, 0)
		K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Font = MONO, TextSize = 28, TextColor3 = Color3.fromHex("#2a2418"), Text = ch }, cell)
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Font = MONO, TextSize = 20, TextColor3 = okL and Color3.fromHex("#1b5e20") or Color3.fromHex("#3d5a80"), Text = (string.gsub(string.gsub(typed, "%.", "•"), "%-", "–")) }, cell)
	end
	if done then
		local ok = K.card(c, Color3.fromHex("#2c4a2a"))
		K.label(ok, "<b>✔ Mensagem transmitida!</b>  " .. word .. ": " .. wd.why .. ".", 15, { TextColor3 = Color3.fromHex("#b8f0a0") })
		K.label(ok, "Nova palavra em " .. U.fmtTime((d + 1) * 86400 - G.now()), 13, { TextColor3 = K.C.khaki })
		K.label(c, Data.MORSE_TEXT, 13, { TextColor3 = K.C.dim })
		return
	end
	-- manipulador do telégrafo
	local box = K.card(c, K.C.olive3)
	local keys = K.row(box, 10)
	local function key(label: string, tagName: string, style: string, fn: () -> ())
		local b = K.button(keys, label, style, function()
			fn()
			Sfx.play("tab")
			Panels.refresh()
		end, { TextSize = 26, Size = UDim2.fromOffset(84, 52), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Center })
		K.tag(tagName, b)
		return b
	end
	key("•", "btn:morseDot", "gold", function()
		if #tele.letters[cur] < 6 then
			tele.letters[cur] ..= "."
		end
	end)
	key("–", "btn:morseDash", "gold", function()
		if #tele.letters[cur] < 6 then
			tele.letters[cur] ..= "-"
		end
	end)
	key("⌫", "btn:morseBack", "ghost", function()
		if tele.letters[cur] ~= "" then
			tele.letters[cur] = string.sub(tele.letters[cur], 1, -2)
		elseif cur > 1 then
			table.remove(tele.letters)
		end
	end)
	local nb = key("▶", "btn:morseNext", "ghost", function()
		if cur < #word and tele.letters[cur] ~= "" then
			table.insert(tele.letters, "")
		end
	end)
	if cur >= #word then
		K.disable(nb, "Última letra")
	end
	K.label(box, "• = ponto (sinal curto), – = traço (sinal longo). Termine uma letra e toque ▶ para a próxima. Repare: a luz vermelha do mastro de rádio da base pisca a palavra de hoje.", 12, { TextColor3 = K.C.dim })
	local send = K.button(box, "📨  Transmitir", "green", function()
		act("morseSend", { code = table.concat(tele.letters, "/") })
	end)
	K.tag("btn:morseSend", send)
	-- tabela do código
	local chart = K.card(c, Color3.fromHex("#22261e"))
	K.label(chart, "<b>Tabela do código Morse</b>", 14, { TextColor3 = K.C.khaki })
	local alpha = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	local lines = {}
	for i = 1, 26, 7 do
		local parts = {}
		for j = i, math.min(26, i + 6) do
			local ch = string.sub(alpha, j, j)
			table.insert(parts, ch .. " " .. (string.gsub(string.gsub(Data.MORSE[ch], "%.", "•"), "%-", "–")))
		end
		table.insert(lines, table.concat(parts, "   "))
	end
	K.label(chart, table.concat(lines, "\n"), 15, { Font = MONO, TextColor3 = K.C.paper })
	K.label(c, Data.MORSE_TEXT, 13, { TextColor3 = K.C.dim })
end

-- Jornal do Front: "neste dia na história"
local MONTHS = { "janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro", "novembro", "dezembro" }
local WEEKDAYS = { "Domingo", "Segunda-feira", "Terça-feira", "Quarta-feira", "Quinta-feira", "Sexta-feira", "Sábado" }
local INK = Color3.fromHex("#2a2418")
local INK2 = Color3.fromHex("#5a4e38")
local PAPER = Color3.fromHex("#efe5c8")
local SERIF = Enum.Font.Merriweather
local function rule(parent, thick: number?)
	K.frame(parent, { Size = UDim2.new(1, 0, 0, thick or 1), BackgroundColor3 = INK, BackgroundTransparency = 0.15 })
end
local function newsTab(c, s)
	local day = G.dayNum()
	local m, d, y = G.dateOf(day)
	local wday = (day + 4) % 7 + 1 -- 1/1/1970 foi quinta-feira
	local ids, exact = G.newsFor(day)
	local paper = K.card(c, PAPER)
	K.stroke(paper, INK2, 2, 0.2)
	-- cabeçalho do jornal
	K.label(paper, "O FRONT", 46, { Font = Enum.Font.GrenzeGotisch, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Center })
	rule(paper, 3)
	K.label(paper, string.format("GAZETA DO COMANDANTE  ·  Edição nº %s  ·  %s, %d de %s de %d  ·  Preço: grátis", U.fmt(day - 20000), WEEKDAYS[wday], d, MONTHS[m], y), 12, { Font = SERIF, TextColor3 = INK2, TextXAlignment = Enum.TextXAlignment.Center })
	rule(paper, 1)
	for k, idx in ids do
		if k > 2 then
			break
		end
		local h = Data.HISTORY[idx]
		local kick = (exact and "HOJE NA HISTÓRIA" or "NESTA ÉPOCA DO ANO") .. string.format("  ·  %d de %s de %d  ·  %s", h.d, MONTHS[h.m], h.y, string.upper(Data.NEWS_ERA[h.era]))
		K.label(paper, kick, 12, { Font = Enum.Font.SpecialElite, TextColor3 = Color3.fromHex("#8a2a1c") })
		local body = K.frame(paper, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, body)
		-- "foto" da matéria
		local photo = K.frame(body, { Size = UDim2.fromOffset(118, 108), BackgroundColor3 = Color3.fromHex("#c9b98f") })
		K.stroke(photo, INK, 2, 0.1)
		K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#ffffff"), Color3.fromHex("#a89a74")) }, photo)
		K.label(photo, h.ic, 54, { Size = UDim2.fromScale(1, 1), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center })
		local col = K.frame(body, { BackgroundTransparency = 1, Size = UDim2.new(1, -130, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		K.list(col, 4)
		K.label(col, h.t, k == 1 and 27 or 21, { Font = SERIF, TextColor3 = INK, RichText = false })
		K.label(col, h.x, 15, { Font = SERIF, TextColor3 = INK2, RichText = false })
		rule(paper, 1)
	end
	-- próximas datas, em três colunas
	K.label(paper, "PRÓXIMAS EDIÇÕES", 12, { Font = Enum.Font.SpecialElite, TextColor3 = INK2 })
	local nx = K.frame(paper, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, nx)
	for _, idx in G.newsNext(3, day) do
		local h = Data.HISTORY[idx]
		local cell = K.frame(nx, { BackgroundTransparency = 1, Size = UDim2.new(1 / 3, -7, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		K.list(cell, 2)
		K.label(cell, string.format("%s %d de %s · %d", h.ic, h.d, MONTHS[h.m], h.y), 12, { Font = SERIF, TextColor3 = Color3.fromHex("#8a2a1c") })
		K.label(cell, h.t, 14, { Font = SERIF, TextColor3 = INK, RichText = false })
	end
	-- leitura do dia
	local n = s.news
	local claim = K.card(c, K.C.olive3)
	local dots = {}
	local streak = n.streak or 0
	for k = 1, Data.NEWS_STREAK do
		dots[k] = k <= streak and "●" or "○"
	end
	K.label(claim, string.format('<b>📰 Leitor fiel</b>  <font color="#e9b949">%s</font>  ·  %d edições seguidas ganham %s', table.concat(dots, " "), Data.NEWS_STREAK, K.rewardText(Data.NEWS_STREAK_REW)), 14)
	if G.newsReady(s) > 0 then
		local rew = U.copy(Data.NEWS_BONUS)
		rew.gold = Data.NEWS_GOLD * G.castle(s)
		local b = K.button(claim, "📰 Ler a edição de hoje  ·  " .. K.rewardText(rew), "green", function()
			act("newsRead")
		end)
		K.glow(b)
		K.tag("btn:newsRead", b)
	else
		K.label(claim, "✔ Edição de hoje lida. A próxima sai em " .. U.fmtTime((day + 1) * 86400 - G.now()), 14, { TextColor3 = K.C.khaki })
	end
end

function M.questsPanel(c, s, st, tab: string?)
	st.tab = st.tab or tab or "main"
	tabs(c, st, { { "main", "Principal" }, { "daily", "Diárias", G.dailyReady(s) }, { "ach", "Conquistas", G.achReady(s) }, { "quiz", "🎓 Academia", G.quizReady(s) }, { "cipher", "🔐 Código", G.cipherReady(s) }, { "range", "🎯 Tiro", G.rangeReady(s) }, { "morse", "📡 Morse", G.morseReady(s) }, { "mines", "💣 Minas", G.minesReady(s) }, { "news", "📰 Jornal", G.newsReady(s) } })
	if st.tab == "daily" then
		dailyTab(c, s, st)
	elseif st.tab == "ach" then
		achTab(c, s)
	elseif st.tab == "quiz" then
		quizTab(c, s)
	elseif st.tab == "news" then
		newsTab(c, s)
	elseif st.tab == "cipher" then
		cipherTab(c, s, st)
	elseif st.tab == "range" then
		rangeTab(c, s)
	elseif st.tab == "morse" then
		morseTab(c, s)
	elseif st.tab == "mines" then
		minesTab(c, s)
	else
		Panels.questsPanel(c, s)
	end
end

-- ---------- correio ----------
-- cartas com medalhão (lacre vermelho = nova, presente = prêmio para pegar), carta aberta em pergaminho
function M.mailPanel(c, s, st)
	local unread, pend = 0, 0
	for _, m in s.mail do
		if not m.read then
			unread += 1
		end
		if m.rew and not m.claimed then
			pend += 1
		end
	end
	local top = K.frame(c, { Name = "Topo", Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Color3.new(1, 1, 1) })
	K.corner(top, 12)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#14223c"), Color3.fromHex("#050a14")) }, top)
	K.stroke(top, Color3.fromHex("#e9b949"), 1.2, 0.5)
	local pills = K.frame(top, { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -190, 1, 0) })
	K.list(pills, 6, true)
	K.pill(pills, string.format("Cartas: %d", #s.mail), "#25406a", "📨")
	if unread > 0 then
		K.pill(pills, string.format("Novas: %d", unread), "#8a2a1e", "✉️")
	end
	if pend > 0 then
		K.pill(pills, string.format("Com prêmio: %d", pend), "#7a5a14", "🎁")
	end
	local all = K.button(top, "Resgatar tudo", "green", function()
		act("claimAllMail")
	end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(0, 34) })
	if pend > 0 then
		K.glow(all)
	end
	if #s.mail == 0 then
		local e = K.card(c, Color3.fromHex("#1e3152"))
		K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Text = "📭", TextSize = 44, LayoutOrder = 1 }, e)
		K.label(e, "Nenhuma carta.", 15, { TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 2 })
	end
	for _, m in s.mail do
		local pending = m.rew and not m.claimed
		local open = st.open == m.id
		local fresh = not m.read or pending
		local card = K.frame(c, { Name = "Carta", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.new(1, 1, 1) })
		K.corner(card, 12)
		K.new("UIGradient", { Rotation = 90, Color = fresh and ColorSequence.new(Color3.fromHex("#4a3d1c"), Color3.fromHex("#1c1a1e")) or ColorSequence.new(Color3.fromHex("#22385e"), Color3.fromHex("#101a2e")) }, card)
		K.new("UIStroke", { Name = "Borda", Color = fresh and K.C.gold or Color3.fromHex("#d9a843"), Thickness = fresh and 1.6 or 1.1, Transparency = fresh and 0.15 or 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		K.new("UISizeConstraint", { MinSize = Vector2.new(0, 76) }, card)
		K.new("UIPadding", { PaddingLeft = UDim.new(0, 80), PaddingRight = UDim.new(0, 236), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, card)
		K.list(card, 4)
		local overlay = K.frame(card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = -1 })
		-- medalhão: presente (prêmio), envelope com lacre (nova) ou envelope aberto (lida)
		local medCol = pending and "#c8922e" or (m.read and "#3d5a80" or "#b8322a")
		local rim, core = K.medallion(overlay, 58, medCol, { Position = UDim2.fromOffset(-72, -2) })
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = pending and "🎁" or (m.read and "📨" or "✉️"), TextSize = 24, ZIndex = 3 }, core)
		if not m.read then
			K.alertDot(rim, 16, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 2, 0, -2), Visible = true })
		end
		if pending then
			K.beat(core, 0.06)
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
			K.glow(K.button(btns, "Resgatar", "green", function()
				act("claimMail", { id = m.id })
			end))
		else
			K.button(btns, "Apagar", "red", function()
				act("delMail", { id = m.id })
			end)
		end
		K.label(card, m.title, 18, { Font = K.HEAD, TextColor3 = fresh and K.C.gold or K.C.paper, TextStrokeColor3 = Color3.fromHex("#0a0f1a"), TextStrokeTransparency = 0.5 })
		local meta = K.row(card, 6)
		K.pill(meta, "há " .. U.fmtTime(G.now() - m.t), "#0e1729", "🕑")
		if m.rew then
			K.pill(meta, m.claimed and "recompensa recebida ✔" or "contém recompensa", m.claimed and "#2a5a32" or "#7a5a14", if m.claimed then nil else "🎁")
		end
		if open then
			-- carta aberta: papel claro com tinta escura
			local paper = K.frame(card, { Name = "Papel", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.new(1, 1, 1) })
			K.corner(paper, 8)
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("#e9d6a6")), ColorSequenceKeypoint.new(0.12, Color3.fromHex("#fbf1d6")), ColorSequenceKeypoint.new(1, Color3.fromHex("#e8d6a8")),
			}) }, paper)
			K.new("UIStroke", { Color = Color3.fromHex("#b08a4a"), Thickness = 1, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, paper)
			K.pad(paper, 12, 8)
			K.list(paper, 6)
			K.label(paper, m.text, 15, { TextColor3 = K.C.parchInk })
		end
		if m.rew and (open or pending) then
			K.rewardTiles(card, m.rew, 52)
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
-- alianças: o poder somado dos membros que estão no ranking de comandantes
local ALLY_PODIUM = { { h = 150, col = "#8a6a22" }, { h = 124, col = "#6b6f72" }, { h = 108, col = "#7a4a2a" } }
local function allyRankPanel(c, s, r)
	K.label(c, "Poder somado dos membros de cada aliança que estão no ranking de comandantes (top 100 de todos os servidores).", 14, { TextColor3 = K.C.khaki })
	local list = G.allyRank(r and r.list)
	local mineTag = s.alliance or ""
	if #list == 0 then
		K.label(c, "Nenhuma aliança no ranking ainda. Entre numa aliança e fique forte para aparecer aqui!", 15)
		return
	end
	-- pódio com os brasões
	local box = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 200) })
	for slot, i in { 2, 1, 3 } do
		local a = list[i]
		if a then
			local pd = ALLY_PODIUM[i]
			local col = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new((slot - 0.5) / 3, 0, 1, 0), Size = UDim2.new(1 / 3, -14, 0, pd.h), BackgroundColor3 = Color3.new(1, 1, 1) }, box)
			K.corner(col, 12)
			K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(pd.col), Color3.fromHex("#1f2418")) }, col)
			K.stroke(col, a.tag == mineTag and K.C.paper or Color3.fromHex(pd.col):Lerp(Color3.new(1, 1, 1), 0.3), a.tag == mineTag and 2.5 or 1.5, 0)
			local em = K.emblem(col, a.tag, 46, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0) })
			em.ZIndex = 3
			K.new("TextLabel", { Position = UDim2.fromOffset(8, 34), Size = UDim2.new(1, -16, 0, 26), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 20, TextColor3 = K.C.paper, Text = MEDAL[i] .. " [" .. a.tag .. "]" }, col)
			K.new("TextLabel", { Position = UDim2.fromOffset(8, 62), Size = UDim2.new(1, -16, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 15, TextColor3 = K.C.gold, Text = "⚔ " .. U.fmt(a.power) }, col)
			K.new("TextLabel", { Position = UDim2.fromOffset(8, 84), Size = UDim2.new(1, -16, 0, 18), BackgroundTransparency = 1, Font = K.BODY, TextSize = 12, TextColor3 = K.C.khaki, TextTruncate = Enum.TextTruncate.AtEnd, Text = a.n .. " no ranking · " .. a.best }, col)
		end
	end
	for i, a in list do
		if i > 3 then
			rankRow(c, i, { name = "[" .. a.tag .. "] · " .. a.n .. " no ranking", tag = "" }, "⚔ " .. U.fmt(a.power), a.tag == mineTag)
		end
	end
	if mineTag ~= "" then
		local found = false
		for _, a in list do
			if a.tag == mineTag then
				found = true
			end
		end
		if not found then
			K.label(c, "Sua aliança [" .. mineTag .. "] ainda não tem membros no top 100.", 13, { TextColor3 = K.C.dim })
		end
	end
end

function M.rankPanel(c, s, st)
	local r = s.rank
	st.tab = st.tab or "cmd"
	tabs(c, st, { { "cmd", "🎖️ Comandantes" }, { "ally", "🛡️ Alianças" } })
	if st.tab == "ally" then
		allyRankPanel(c, s, r)
		return
	end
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

-- ---------- Roleta de Suprimentos ----------
-- o giro anda pelo relógio (st.spin), então o painel pode ser reconstruído no meio sem perder a animação
local SPIN_T = 4.2
local SLICE = 360 / #Data.WHEEL
local wheelView: { disc: Frame?, st: any } = { disc = nil, st = nil }

local function sliceInfo(w): (string, string)
	for _, r in { "gems", "food", "steel", "oil", "gold" } do
		if w.rew[r] then
			return Data.RES_ICON[r], U.fmt(w.rew[r])
		end
	end
	for k, n in w.rew.items or {} do
		local it = Data.ITEMS[k]
		return K.itemIcon(it), (n > 1 and ("×" .. n .. " ") or "") .. K.shortItem(it)
	end
	return "🎁", w.label
end

RunService.RenderStepped:Connect(function()
	local disc, st = wheelView.disc, wheelView.st
	if not disc or not disc.Parent or not st or not st.spin then
		return
	end
	local sp = st.spin
	local k = math.clamp((os.clock() - sp.t0) / SPIN_T, 0, 1)
	local rot = sp.from + (sp.to - sp.from) * (1 - (1 - k) ^ 4)
	disc.Rotation = rot
	local tick = math.floor((rot + SLICE / 2) / SLICE)
	if tick ~= sp.tick then
		sp.tick = tick
		Sfx.play("tab")
	end
	if k >= 1 then
		st.rot = sp.to % 360
		st.result = sp.i
		st.spin = nil
		Sfx.play("fanfare")
		Panels.refresh()
	end
end)

function M.wheelPanel(c, s, st)
	wheelView.st = st
	local w = G.wheelState(s)
	local odds = G.wheelOdds()
	local spinning = st.spin ~= nil
	local row = K.frame(c, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 300) })
	-- roda: aro dourado, disco que gira com 8 pratos de prêmio, cubo fixo e ponteiro no alto
	local holder = K.new("Frame", { Position = UDim2.fromOffset(6, 8), Size = UDim2.fromOffset(286, 286), BackgroundTransparency = 1 }, row)
	local rim = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, holder)
	K.round(rim)
	K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromHex("#ffe08a"), Color3.fromHex("#8a6a22")) }, rim)
	K.stroke(rim, K.C.ink, 2, 0.2)
	for k = 0, 15 do
		local a = math.rad(k * 22.5)
		local bulb = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.sin(a) * 134, 0.5, -math.cos(a) * 134), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = k % 2 == 0 and Color3.fromHex("#fff6c8") or Color3.fromHex("#ffb347"), ZIndex = 2 }, holder)
		K.round(bulb)
	end
	local disc = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(256, 256), BackgroundColor3 = Color3.new(1, 1, 1), Rotation = st.rot or 0, ZIndex = 2 }, holder)
	K.round(disc)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#3a4630"), Color3.fromHex("#1b2015")) }, disc)
	wheelView.disc = disc
	for i, wd in Data.WHEEL do
		local div = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = (i - 1) * SLICE + SLICE / 2, ZIndex = 2 }, disc)
		K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.new(0, 2, 0.5, -4), BackgroundColor3 = K.C.gold, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 2 }, div)
		local arm = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = (i - 1) * SLICE, ZIndex = 3 }, disc)
		local rare = odds[i] <= 5
		local plate = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -92), Size = UDim2.fromOffset(62, 62), BackgroundColor3 = rare and Color3.fromHex("#b8862e") or (i % 2 == 0 and Color3.fromHex("#3d5a80") or Color3.fromHex("#8a2a24")), ZIndex = 3 }, arm)
		K.round(plate)
		K.stroke(plate, rare and Color3.fromHex("#fff0b0") or K.C.gold, rare and 2.5 or 1.5, 0.1)
		local ic, val = sliceInfo(wd)
		K.new("TextLabel", { Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = ic, TextSize = 24, ZIndex = 4 }, plate)
		K.new("TextLabel", { Position = UDim2.fromOffset(6, 34), Size = UDim2.new(1, -12, 0, 20), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 11, TextColor3 = K.C.paper, TextScaled = true, Text = val, ZIndex = 4 }, plate)
		if st.result == i and not spinning then
			K.glow(plate)
		end
	end
	local hub = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(62, 62), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 5 }, holder)
	K.round(hub)
	K.new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromHex("#ffe08a"), Color3.fromHex("#8a6a22")) }, hub)
	K.stroke(hub, K.C.ink, 2, 0.3)
	K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "★", Font = K.BOLD, TextSize = 30, TextColor3 = K.C.ink, ZIndex = 6 }, hub)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -16), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = "▼", Font = K.BOLD, TextSize = 40, TextColor3 = K.C.red, TextStrokeColor3 = Color3.fromHex("#ffe08a"), TextStrokeTransparency = 0, ZIndex = 7 }, holder)

	-- coluna da direita: estado, prêmio, botões e chances
	local col = K.frame(row, { BackgroundTransparency = 1, Position = UDim2.fromOffset(312, 0), Size = UDim2.new(1, -312, 1, 0) })
	K.list(col, 6)
	K.label(col, "Roleta de Suprimentos", 24, { Font = K.HEAD, TextColor3 = K.C.gold })
	if spinning then
		K.label(col, "Girando…", 16, { TextColor3 = K.C.khaki })
	elseif st.result then
		local wd = Data.WHEEL[st.result]
		local card = K.card(col, Color3.fromHex("#4a4022"))
		K.stroke(card, K.C.gold, 1.5, 0.2)
		K.label(card, "🎉 Você ganhou: <b>" .. wd.label .. "</b>", 16)
		K.rewardTiles(card, wd.rew, 54)
	else
		K.label(col, w.free and ("O giro grátis volta em " .. U.fmtTime((G.dayNum() + 1) * 86400 - G.now()) .. ".") or "Você tem <b>1 giro grátis</b> hoje!", 15, { TextColor3 = w.free and K.C.khaki or Color3.fromHex("#7fd17a") })
	end
	local btns = K.row(col, 8)
	local function spin(paid: boolean)
		if st.spin then
			return
		end
		local ok, res = Net.act("wheel", { paid = paid })
		if ok and type(res) == "table" and Data.WHEEL[res.i] then
			local from = st.rot or 0
			local target = -(res.i - 1) * SLICE + (math.random() - 0.5) * SLICE * 0.5
			st.spin = { i = res.i, from = from, to = from + 360 * 5 + ((target - from) % 360), t0 = os.clock(), tick = 0 }
			st.result = nil
		end
		Panels.refresh()
	end
	local fb = K.tag("btn:wheel-free", K.button(btns, "🎡 Girar grátis", "green", function()
		spin(false)
	end))
	if w.free or spinning then
		K.disable(fb, spinning and "Girando…" or "Grátis amanhã")
	else
		K.glow(fb)
	end
	local pb = K.button(btns, "Girar · 💎 " .. Data.WHEEL_COST .. "  (" .. w.paid .. "/" .. Data.WHEEL_PAID_MAX .. ")", "gem", function()
		spin(true)
	end)
	if spinning or w.paid >= Data.WHEEL_PAID_MAX or s.gems < Data.WHEEL_COST then
		K.disable(pb, spinning and "Girando…" or (w.paid >= Data.WHEEL_PAID_MAX and "Limite de hoje" or "Faltam 💎"))
	end
	K.label(col, "<b>Chances de cada prêmio</b>", 13, { TextColor3 = K.C.khaki })
	local og = K.frame(col, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 24), CellPadding = UDim2.fromOffset(8, 4), SortOrder = Enum.SortOrder.LayoutOrder }, og)
	for i, wd in Data.WHEEL do
		local ic, val = sliceInfo(wd)
		local chip = K.new("TextLabel", { LayoutOrder = i, BackgroundColor3 = Color3.fromHex("#20261a"), Font = K.BODY, TextSize = 13, TextColor3 = K.C.paper, RichText = true, TextXAlignment = Enum.TextXAlignment.Left,
			Text = ic .. " " .. val .. '  <font color="#e9b949"><b>' .. string.format("%g", math.floor(odds[i] * 10 + 0.5) / 10) .. "%</b></font>" }, og)
		K.corner(chip, 6)
		K.pad(chip, 8, 0)
	end
end

-- usado só nas fotos de teste: preenche parte da fita do telégrafo
function M._tele(word: string)
	tele.day = G.dayNum()
	tele.letters = {}
	for i = 1, math.min(2, #word) do
		table.insert(tele.letters, Data.MORSE[string.sub(word, i, i)])
	end
	if #word > 2 then
		table.insert(tele.letters, string.sub(Data.MORSE[string.sub(word, 3, 3)], 1, 1))
	end
end

return M
