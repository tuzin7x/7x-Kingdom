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

local function progressCard(parent, title: string, sub: string, cur: number, need: number, reward: any, state: string, onClaim: () -> ())
	local card = K.card(parent, state == "done" and Color3.fromHex("#2c3424") or nil)
	K.label(card, "<b>" .. title .. "</b>", 16)
	if sub ~= "" then
		K.label(card, sub, 13, { TextColor3 = K.C.khaki })
	end
	K.bar(card, math.clamp(cur / math.max(1, need), 0, 1), state == "ready" and K.C.green or K.C.gold)
	if type(reward) == "table" then
		K.rewardTiles(card, reward, 54)
	end
	local row = K.row(card, 8)
	K.label(row, U.fmt(math.min(cur, need)) .. " / " .. U.fmt(need) .. (type(reward) == "string" and (" · " .. reward) or ""), 13, { Size = UDim2.new(0.62, 0, 0, 0) })
	if state == "ready" then
		K.button(row, "Resgatar", "green", onClaim)
	elseif state == "done" then
		K.label(row, "✔ Concluída", 14, { Size = UDim2.new(0.3, 0, 0, 0), TextColor3 = K.C.green })
	end
end

local function dailyTab(c, s)
	local pts = G.dailyPts(s)
	local head = K.card(c, K.C.olive3)
	K.label(head, "<b>Atividade de hoje: " .. pts .. " pontos</b> · renova em " .. U.fmtTime((G.dayNum() + 1) * 86400 - G.now()), 16)
	K.bar(head, math.clamp(pts / 100, 0, 1), K.C.gold, 12)
	local chests = K.row(head, 8)
	for i, ch in Data.DAILY_CHESTS do
		local opened = s.daily.chests["c" .. i] == true
		local ready = pts >= ch.pts and not opened
		local b = K.button(chests, (opened and "✔ " or "🎁 ") .. ch.pts, ready and "green" or "ghost", function()
			act("claimDailyChest", { i = i })
		end)
		if not ready then
			K.disable(b, opened and "Já aberto" or ("Precisa de " .. ch.pts .. " pontos"))
		end
	end
	K.label(head, "Baús: " .. K.rewardText(Data.DAILY_CHESTS[#Data.DAILY_CHESTS].rew) .. " no último.", 12, { TextColor3 = K.C.khaki })
	for _, d in Data.DAILY do
		local cur = s.daily.prog[d.id] or 0
		local state = s.daily.done[d.id] and "done" or (cur >= d.n and "ready" or "doing")
		progressCard(c, d.text, "", cur, d.n, "+" .. d.pts .. " pontos", state, function()
			act("claimDaily", { id = d.id })
		end)
	end
end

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
	for _, a in list do
		local i = G.achNext(s, a.id)
		local val = G.achValue(s, a.id)
		local stars = string.rep("★", s.ach[a.id] or 0) .. string.rep("☆", #a.tiers - (s.ach[a.id] or 0))
		if i then
			local need = a.tiers[i]
			local txt = string.format(a.text, if string.find(a.text, "%%s") then U.fmt(need) else need)
			progressCard(c, a.name .. "  " .. stars, txt, val, need, "💎 " .. a.gems[i], val >= need and "ready" or "doing", function()
				act("claimAch", { id = a.id })
			end)
		else
			progressCard(c, a.name .. "  " .. stars, "Todos os degraus concluídos", 1, 1, "completa", "done", function() end)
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
		dailyTab(c, s)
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
		local card = K.card(c, (not m.read or pending) and K.C.olive3 or nil)
		K.label(card, (m.read and "" or "● ") .. "<b>" .. m.title .. "</b> · há " .. U.fmtTime(G.now() - m.t), 16)
		local open = st.open == m.id
		if open then
			K.label(card, m.text, 14)
		end
		if m.rew then
			K.label(card, (m.claimed and "Recebido: " or "🎁 ") .. K.rewardText(m.rew), 14, { TextColor3 = m.claimed and K.C.khaki or K.C.gold })
		end
		local row = K.row(card, 8)
		K.button(row, open and "Fechar" or "Ler", "ghost", function()
			st.open = (not open) and m.id or nil
			if not m.read then
				act("readMail", { id = m.id })
			else
				Panels.refresh()
			end
		end)
		if pending then
			K.button(row, "Resgatar", "green", function()
				act("claimMail", { id = m.id })
			end)
		else
			K.button(row, "Apagar", "red", function()
				act("delMail", { id = m.id })
			end)
		end
	end
end

-- ---------- ranking ----------
function M.rankPanel(c, s, st)
	local r = s.rank
	K.label(c, "Os comandantes mais poderosos de todos os servidores. Atualiza a cada minuto.", 14, { TextColor3 = K.C.khaki })
	local me = K.card(c, K.C.olive3)
	K.label(me, string.format("<b>Você</b> · Poder %s · %s", U.fmt(G.power(s)), (r and r.me) and ("#" .. r.me) or "fora do top 100"), 16)
	if not r or not r.list or #r.list == 0 then
		K.label(c, "Carregando o ranking… (no Studio sem acesso à API, o ranking fica vazio)", 15)
		return
	end
	for i, e in r.list do
		local card = K.frame(c, { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = i <= 3 and Color3.fromHex("#4a4122") or K.C.olive2 })
		K.corner(card, 8)
		K.pad(card, 10, 0)
		local medal = i == 1 and "🥇" or i == 2 and "🥈" or i == 3 and "🥉" or ("#" .. i)
		K.label(card, medal .. "  <b>" .. e.name .. "</b>" .. (e.tag and e.tag ~= "" and (" [" .. e.tag .. "]") or ""), 15, { Size = UDim2.new(0.65, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center })
		K.label(card, "⚔ " .. U.fmt(e.power), 15, { Position = UDim2.fromScale(0.65, 0), Size = UDim2.new(0.35, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center })
	end
end

-- ---------- evento semanal ----------
local function rankRows(c, list, valueOf: (any) -> string, meUid: number?)
	for i, e in list do
		local card = K.frame(c, { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = (e.uid == meUid and K.C.olive3) or (i <= 3 and Color3.fromHex("#4a4122")) or K.C.olive2 })
		K.corner(card, 8)
		K.pad(card, 10, 0)
		local medal = i == 1 and "🥇" or i == 2 and "🥈" or i == 3 and "🥉" or ("#" .. i)
		K.label(card, medal .. "  <b>" .. e.name .. "</b>" .. (e.tag and e.tag ~= "" and (" [" .. e.tag .. "]") or ""), 15, { Size = UDim2.new(0.65, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center })
		K.label(card, valueOf(e), 15, { Position = UDim2.fromScale(0.65, 0), Size = UDim2.new(0.35, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Center })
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
	-- baús por faixa de pontos
	local last = Data.EVENT_TIERS[#Data.EVENT_TIERS].pts
	K.bar(head, math.clamp(e.pts / last, 0, 1), K.C.gold, 12)
	for i, tier in Data.EVENT_TIERS do
		local got = e.got["t" .. i] == true
		local state = got and "done" or (e.pts >= tier.pts and "ready" or "doing")
		progressCard(c, "Baú " .. i, "", e.pts, tier.pts, tier.rew, state, function()
			act("claimEvent", { i = i })
		end)
	end
	K.h(c, "Como pontuar", 18)
	for _, h in ev.how do
		K.label(c, "• " .. h, 14)
	end
end

return M
