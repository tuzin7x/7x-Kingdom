-- 7x Kingdom — painel do Labirinto das Trincheiras: o andar atual com as 3 portas (cartões grandes com
-- ícone e cor por tipo), fôlego da tropa, bônus dos estandartes, trilha dos 30 andares, comandante e as
-- chances das portas e do baú. A escolha vai para o servidor (mazeDoor); luta e sorteio acontecem lá.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local SP = require(script.Parent:WaitForChild("Specials"))

local M = {}
-- o Main liga aqui o "prêmio na tela" (precisa da raiz da interface)
M.revealHook = nil :: ((string, string?, string?, string?) -> ())?
local function reveal(head: string, ic: string?, label: string?, col: string?)
	if M.revealHook then
		M.revealHook(head, ic, label, col)
	end
end
-- cor de cada porta (topo e base do degradê)
local COL = {
	fight = { "#c8553d", "#6e2418" },
	elite = { "#7a4bb0", "#331a55" },
	boss = { "#e0a526", "#7a4a08" },
	chest = { "#3f9a4f", "#1d4f25" },
	rest = { "#3d8ee0", "#163f6e" },
	shrine = { "#d0702a", "#6a3010" },
}

local function afterFight(res, st)
	local f = res.floor
	local done = function()
		if res.win and Panels.hooks.rewards and res.rewards and next(res.rewards) then
			Panels.hooks.rewards(res.rewards, string.format("Andar %d vencido!", f))
		end
	end
	Panels.replay({ tl = res.tl, ev = res.ev, mix = res.mix, win = res.win, me = st.hero, foe = "Trincheira " .. f, foeHero = res.foeHero, after = done })
end

local function choose(st, i: number)
	local ok, res = Panels.act("mazeDoor", { i = i, hero = st.hero })
	if not ok or type(res) ~= "table" then
		Panels.refresh()
		return
	end
	if res.tl then
		afterFight(res, st)
	elseif res.kind == "chest" then
		reveal("🎁  BAÚ DA TRINCHEIRA", res.ic, res.label, "#9be07a")
	elseif res.kind == "rest" then
		reveal("⛑️  ENFERMARIA", "⛑️", string.format("+%d de fôlego", res.heal or 0), "#9cc8ff")
	elseif res.kind == "shrine" then
		reveal("🚩  ESTANDARTE", "🚩", "+6% de " .. (G.Maze.STATS[res.buff] or "?"), "#ffc27a")
	end
	Panels.refresh()
end

local function doorCard(parent: Instance, i: number, kind: string, n: number, st, f: number, s)
	local g = G.mazeDoor(kind)
	local cols = COL[kind] or COL.fight
	local w = n == 1 and 1 or (1 / n)
	local card = K.new("TextButton", { LayoutOrder = i, Size = UDim2.new(w, n == 1 and 0 or -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = true }, parent)
	K.corner(card, 14)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(cols[1]), Color3.fromHex(cols[2])) }, card)
	K.stroke(card, kind == "boss" and Color3.fromHex("#ffe08a") or K.C.gold, kind == "boss" and 3 or 2, 0.1)
	-- arco da porta (moldura de madeira com sacos de areia em volta)
	local arch = K.frame(card, { Position = UDim2.new(0.5, -34, 0, 8), Size = UDim2.fromOffset(68, 70), BackgroundColor3 = Color3.fromHex("#3a2a1a") })
	K.corner(arch, 30)
	K.stroke(arch, Color3.fromHex("#8a6a3a"), 3, 0)
	local icon = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = g and g.ic or "?", TextSize = 40 }, arch)
	K.pop(icon, 0.3 + i * 0.08, 0.35)
	K.new("TextLabel", { Position = UDim2.new(0, 6, 0, 82), Size = UDim2.new(1, -12, 0, 26), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 22, TextColor3 = K.C.paper, Text = g and g.name or kind,
		TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.4 }, card)
	local sub = g and g.text or ""
	if kind == "fight" or kind == "elite" or kind == "boss" then
		local rew = G.Maze.fightRew(f, kind, math.max(1, G.castle(s)))
		sub = sub .. "\n<b>" .. K.rewardText(rew) .. "</b>"
	end
	K.new("TextLabel", { Position = UDim2.new(0, 8, 0, 108), Size = UDim2.new(1, -16, 1, -112), BackgroundTransparency = 1, Font = K.BODY, TextSize = 13, TextColor3 = Color3.fromHex("#fff3c4"), TextWrapped = true, RichText = true,
		TextYAlignment = Enum.TextYAlignment.Top, Text = sub, TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.7 }, card)
	card.Activated:Connect(function()
		choose(st, i)
	end)
	K.tag("btn:mazeDoor-" .. i, card)
	return card
end

function M.panel(c, s, st)
	local Z = G.Maze
	local d = G.mazeState(s)
	local status
	if G.castle(s) < Z.HQ then
		status = "🔒 Abre no QG " .. Z.HQ
	elseif d.f > Z.FLOORS then
		status = "🏆 Você atravessou as " .. Z.FLOORS .. " trincheiras desta semana!"
	else
		status = string.format("Andar <b>%d/%d</b> · expedição %d/%d · reinicia toda semana", d.f, Z.FLOORS, d.runs or 1, Z.RUNS)
	end
	SP.banner(c, "🪖", "Labirinto das Trincheiras", status, "#7a6a3a", "#3a3220")
	if G.castle(s) < Z.HQ then
		K.label(c, "🔒 O Labirinto das Trincheiras abre no QG " .. Z.HQ .. ".", 16, { TextColor3 = K.C.khaki })
		return
	end
	-- fôlego e bônus
	local top = K.row(c, 10)
	local sb = K.auto(top, 4, { Size = UDim2.new(0.5, -6, 0, 0) })
	K.label(sb, string.format("💪 Fôlego da tropa: <b>%d/%d</b>", d.sta, Z.STAMINA), 15)
	local frac = d.sta / Z.STAMINA
	K.bar(sb, frac, Color3.fromHex(frac > 0.5 and "#6fd35a" or (frac > 0.25 and "#ffcf5a" or "#e44c3e")), 12)
	local bb = K.auto(top, 4, { Size = UDim2.new(0.5, -6, 0, 0) })
	local parts = {}
	for _, k in { "atk", "def", "hp" } do
		local v = d.buf[k] or 0
		table.insert(parts, string.format('%s <font color="%s"><b>+%d%%</b></font>', Z.STATS[k], v > 0 and "#ffd76a" or "#9aa3b5", math.floor(v * 100 + 0.5)))
	end
	K.label(bb, "🚩 Bônus dos estandartes", 15)
	K.label(bb, table.concat(parts, "  ·  "), 14)
	-- as portas do andar
	if d.f <= Z.FLOORS then
		local f = d.f
		K.label(c, f % 5 == 0 and string.format("<b>👑 Andar %d: o chefe guarda a passagem!</b>", f) or string.format("<b>🚪 Andar %d: escolha uma porta</b>", f), 17, { TextColor3 = K.C.gold })
		local doors = K.frame(c, { Size = UDim2.new(1, 0, 0, 176), BackgroundTransparency = 1 })
		K.list(doors, 12, true, Enum.HorizontalAlignment.Center)
		local n = #d.doors
		for i, kind in d.doors do
			local card = doorCard(doors, i, kind, n, st, f, s)
			if n == 1 then
				card.Size = UDim2.new(0.5, 0, 1, 0)
			end
			if d.sta <= 0 then
				card.Active = false
				card.AutoButtonColor = false
				card.BackgroundTransparency = 0.5
			end
		end
		-- comandante (para as portas de luta)
		local idle = {}
		for _, h in s.heroes do
			table.insert(idle, h)
		end
		table.sort(idle, function(a, b)
			return G.leadership(s, a) > G.leadership(s, b)
		end)
		if not st.hero or not G.heroData(s, st.hero) then
			st.hero = idle[1] and idle[1].id
		end
		local hr = K.row(c, 6)
		K.label(hr, "Comandante:", 14, { Size = UDim2.fromOffset(100, 44), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center })
		for i, h in idle do
			if i > 8 then
				break
			end
			local b = K.new("TextButton", { Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = "", LayoutOrder = i + 1 }, hr)
			local p = K.frame(b, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
			Portrait.make(p, h.id, Data.equippedSkins[h.id])
			if h.id == st.hero then
				K.stroke(b, K.C.gold, 3, 0)
			end
			b.Activated:Connect(function()
				st.hero = h.id
				Panels.refresh()
			end)
			K.tag("btn:mazeHero-" .. h.id, b)
		end
		local hd = st.hero and G.heroData(s, st.hero)
		if hd then
			local foe = G.mazeFoe(f)
			local eh = Data.heroById(foe.id)
			K.label(c, string.format("%s · liderança %s  ·  defensor da trincheira: %s Nv %d (tropas simuladas, ninguém morre)", Data.heroById(hd.id).name, U.fmt(G.leadership(s, hd)), eh and eh.name or "?", foe.lvl), 12, { TextColor3 = K.C.khaki })
		end
	end
	if d.sta <= 0 or d.f > Z.FLOORS then
		local rr = K.row(c, 8)
		local rb = K.button(rr, "🔄 Nova expedição (andar 1)", "gold", function()
			Panels.act("mazeRestart", {})
			Panels.refresh()
		end)
		K.tag("btn:mazeRestart", rb)
		if (d.runs or 1) >= Z.RUNS then
			K.disable(rb, "Próxima expedição na semana que vem")
		else
			K.glow(rb)
		end
	end
	-- trilha dos 30 andares
	local track = K.frame(c, { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromHex("#1d2016") })
	K.corner(track, 10)
	for i = 1, Z.FLOORS do
		local cleared, cur, boss = i < d.f, i == d.f, i % 5 == 0
		local cell = K.new("TextLabel", {
			Position = UDim2.new((i - 1) / Z.FLOORS, 2, 0, 5), Size = UDim2.new(1 / Z.FLOORS, -4, 0, 30),
			BackgroundColor3 = Color3.fromHex(cleared and "#4f7a34" or (cur and "#c9a24a" or "#2c3024")),
			Font = K.BOLD, TextSize = 11, TextColor3 = cur and K.C.ink or K.C.paper,
			Text = cleared and "✔" or (cur and "🪖" or (boss and "👑" or tostring(i))),
		}, track)
		K.corner(cell, 5)
		if boss then
			K.stroke(cell, Color3.fromHex("#ffd76a"), 1.2, 0.2)
		end
	end
	-- chances
	local door = {}
	for _, g in Z.DOORS do
		table.insert(door, { w = g.w, ic = g.ic, label = g.name })
	end
	SP.oddsGrid(c, s, door, "Chance de cada porta aparecer")
	SP.oddsGrid(c, s, Z.CHEST, "Chances do baú")
	K.label(c, string.format("Como funciona: a cada andar o servidor sorteia 3 portas. Lutas cansam a tropa (derrota tira %d de fôlego), a enfermaria recupera %d e o estandarte dá +6%% até o fim da expedição. A cada 5 andares, um chefe. O inimigo cresce junto com o seu exército. Sem fôlego, recomece (%d expedições por semana).", Z.LOSE, Z.REST, Z.RUNS), 13, { TextColor3 = K.C.dim })
end

function M.open()
	Panels.open("maze", "Labirinto das Trincheiras", M.panel)
end

return M
