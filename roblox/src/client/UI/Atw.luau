-- 7x Kingdom — Muralha do Atlântico: painel da torre de 40 casamatas (a luta é resolvida no servidor)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))
local B = require(script.Parent.Parent:WaitForChild("Build3D"))

local M = {}
local CONC = Enum.Material.Concrete

-- casamata de concreto na areia: canhão na seteira, ouriços tchecos e arame farpado na praia
local function bunker(m: Model, f: number, taken: boolean)
	local sand = B.box(m, 34, 0.4, 26, 0, -0.2, 2, "#d9c48e", Enum.Material.Sand)
	sand.CanCollide = false
	local sea = B.box(m, 34, 0.3, 10, 0, -0.25, -15, "#3f7fa6", Enum.Material.Glass)
	sea.Transparency = 0.15
	B.box(m, 34, 0.32, 1.2, 0, -0.18, -10, "#f2efe4", Enum.Material.SmoothPlastic) -- espuma
	-- duna atrás
	local dune = B.box(m, 34, 3, 8, 0, 0.6, 12, "#c9b47c", Enum.Material.Sand)
	dune.CFrame = dune.CFrame * CFrame.Angles(math.rad(-12), 0, 0)
	local big = f % 5 == 0
	local w = big and 12 or 10
	local col = taken and "#6f6d66" or "#a19f94"
	B.box(m, w, 4.2, 8, 0, 2.1, 1, col, CONC)
	B.box(m, w + 1.4, 1, 9.4, 0, 4.6, 0.6, taken and "#5f5d57" or "#8f8d83", CONC) -- laje
	-- faixas de camuflagem
	for i, c in { "#7d7a5a", "#8a7d5c", "#6b7350" } do
		B.box(m, 2.2, 0.05, 8.2, -w / 2 + i * w / 4, 4.12 + 1, 1, c, Enum.Material.SmoothPlastic).Transparency = taken and 0.6 or 0
	end
	B.box(m, w * 0.55, 0.9, 0.4, 0, 2.9, -3.05, "#141414", Enum.Material.SmoothPlastic) -- seteira
	if not taken then
		B.cylH(m, 0.5, 4.5, CFrame.new(0, 2.9, -4.8) * CFrame.Angles(0, math.rad(90), 0), "#2b2d2a", Enum.Material.Metal)
		B.cylH(m, 0.8, 0.6, CFrame.new(0, 2.9, -3.4) * CFrame.Angles(0, math.rad(90), 0), "#3a3c38", Enum.Material.Metal)
	else
		-- marcas de explosão e bandeira branca
		B.box(m, 3, 2, 0.3, -2, 3, -3.1, "#2a2826", CONC)
		B.cyl(m, 0.15, 5, w / 2 - 1, 7.1, 2, "#d0d0d0", Enum.Material.Metal)
		B.box(m, 1.8, 1.1, 0.06, w / 2 - 1 + 0.95, 9, 2, "#f4f4f0", Enum.Material.Fabric)
	end
	if big then
		-- segundo canhão e periscópio nas casamatas maiores
		B.cyl(m, 0.3, 1.6, -3, 5.9, 2.5, "#2b2d2a", Enum.Material.Metal)
		B.box(m, 1.6, 1.2, 1.6, 3.5, 5.7, 2, col, CONC)
	end
	B.sandbags(m, 5, -w / 2 - 2.5, 0.3, -1, math.rad(90))
	B.sandbags(m, 5, w / 2 + 2.5, 0.3, -1, math.rad(90))
	-- ouriços tchecos
	for i = -2, 2 do
		local x, z = i * 5 + (i % 2) * 1.5, -7.5 - (i % 2) * 1.6
		for k = 0, 2 do
			local p = B.box(m, 0.35, 0.35, 3, x, 1, z, "#3d3a34", Enum.Material.Metal)
			p.CFrame = CFrame.new(x, 1, z) * CFrame.Angles(math.rad(k * 60), math.rad(k * 60 + 30), math.rad(45))
		end
	end
	-- arame farpado
	for i = -3, 3 do
		B.cyl(m, 0.15, 1.4, i * 4, 0.7, -5.2, "#5a4a36", Enum.Material.Wood)
	end
	local wire = B.box(m, 26, 0.08, 0.08, 0, 1.1, -5.2, "#6a6a6a", Enum.Material.Metal)
	wire.Transparency = 0.2
	local wire2 = B.box(m, 26, 0.08, 0.08, 0, 0.6, -5.2, "#6a6a6a", Enum.Material.Metal)
	wire2.Transparency = 0.2
end

local function fight(st, f: number)
	local ok, res = Net.act("atwFight", { hero = st.hero })
	if ok and res then
		st.last = res
		if res.tl then
			Panels.replay({ tl = res.tl, ev = res.ev, mix = res.mix, win = res.win, me = st.hero, foe = "Casamata " .. f, foeHero = res.foeHero, after = res.win and function()
				if Panels.hooks.rewards and res.rewards then
					Panels.hooks.rewards(res.rewards, "Casamata " .. f .. " tomada!")
				end
			end or nil })
		end
	end
	Panels.refresh()
end

function M.panel(c, s, st)
	local top = s.atw.top
	local f = math.min(top + 1, Data.ATW_FLOORS)
	local done = top >= Data.ATW_FLOORS
	if G.castle(s) < Data.ATW_HQ then
		K.label(c, "<b>🏰 Muralha do Atlântico</b>", 20, { Font = K.HEAD, TextColor3 = K.C.gold })
		K.label(c, "🔒 Abre no QG nível " .. Data.ATW_HQ .. ".", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		K.label(c, Data.ATW_TEXT, 13, { TextColor3 = K.C.dim })
		return
	end
	local body = K.row(c, 12)
	-- casamata em 3D
	local pv = K.frame(body, { Size = UDim2.fromOffset(330, 214), BackgroundTransparency = 1 })
	local vp = Panels.viewport3D(pv, "atw:" .. f .. ":" .. tostring(done), function(m)
		bunker(m, f, done)
		-- a câmera da prévia fica do lado +Z: vira a praia para ela
		local turn = CFrame.Angles(0, math.pi, 0)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.CFrame = turn * p.CFrame
			end
		end
	end, Vector3.new(0, 1.5, 1), 24, true, { "#bcd6e8", "#e8dcb4" })
	if vp then
		vp.Size = UDim2.fromScale(1, 1)
	end
	local tagL = K.new("TextLabel", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = K.C.ink, BackgroundTransparency = 0.25, Font = K.BOLD, TextSize = 14, TextColor3 = K.C.paper, ZIndex = 3,
		Text = done and "  ✔ Muralha rompida!  " or string.format("  Casamata %d/%d · %s  ", f, Data.ATW_FLOORS, G.atwSector(f)) }, pv)
	K.corner(tagL, 8)
	-- inimigo, prêmio e ataque
	local side = K.auto(body, 6, { Size = UDim2.new(1, -346, 0, 0) })
	if done then
		K.label(side, "<b>🏖️ Você rompeu as " .. Data.ATW_FLOORS .. " casamatas!</b>", 18, { TextColor3 = Color3.fromHex("#b8f0a0") })
		K.label(side, "Toda a Muralha do Atlântico caiu diante do seu exército.", 14, { TextColor3 = K.C.khaki })
	else
		local foe = G.atwFoe(f)
		local enemy = Data.atwEnemy(f)
		local n = 0
		for _, v in enemy do
			n += v
		end
		local er = K.row(side, 8)
		local pic = K.frame(er, { Size = UDim2.fromOffset(50, 50), BackgroundTransparency = 1 })
		Portrait.make(pic, foe.id)
		local eh = Data.heroById(foe.id)
		K.label(er, string.format("<b>Defensor: %s</b>  Nv %d\n⚔ %s tropas na casamata%s", eh and eh.name or "?", foe.lvl, U.fmt(n), f % 5 == 0 and "  ·  <font color=\"#ffd76a\">⭐ casamata forte</font>" or ""), 14, { Size = UDim2.new(1, -60, 0, 50), AutomaticSize = Enum.AutomaticSize.None })
		K.label(side, "<b>Prêmio:</b> " .. K.rewardText(Data.atwRew(f)), 13, { TextColor3 = K.C.gold })
		-- comandante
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
		local hr = K.row(side, 5)
		for i, h in idle do
			if i > 7 then
				break
			end
			local b = K.new("TextButton", { Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = "", LayoutOrder = i }, hr)
			local p = K.frame(b, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
			Portrait.make(p, h.id, Data.equippedSkins[h.id])
			if h.id == st.hero then
				K.stroke(b, K.C.gold, 3, 0)
			end
			b.Activated:Connect(function()
				st.hero = h.id
				Panels.refresh()
			end)
			K.tag("btn:atwHero-" .. h.id, b)
		end
		local hd = st.hero and G.heroData(s, st.hero)
		if hd then
			K.label(side, string.format("%s · liderança %s (tropas simuladas, ninguém morre)", Data.heroById(hd.id).name, U.fmt(G.leadership(s, hd))), 12, { TextColor3 = K.C.khaki })
		end
		local tries = G.atwTries(s)
		local dots = {}
		for i = 1, Data.ATW_TRIES do
			dots[i] = i <= tries and "●" or "○"
		end
		local ar = K.row(side, 8)
		local ab = K.button(ar, "⚔ Atacar a casamata " .. f, "red", function()
			fight(st, f)
		end)
		K.tag("btn:atwFight", ab)
		if tries <= 0 then
			K.disable(ab, "Sem tentativas hoje")
		elseif G.atwReady(s) > 0 then
			K.glow(ab)
		end
		K.label(ar, '<font color="#ffb0a0">' .. table.concat(dots, " ") .. "</font>  tentativas hoje", 13, { Size = UDim2.fromOffset(190, 36), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center })
	end
	-- trilha das 40 casamatas
	local track = K.frame(c, { Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = Color3.fromHex("#1d2016") })
	K.corner(track, 10)
	local per = 20
	for i = 1, Data.ATW_FLOORS do
		local x, y = (i - 1) % per, (i - 1) // per
		local cleared, cur, star = i <= top, i == top + 1, i % 5 == 0
		local cell = K.new("TextLabel", {
			Position = UDim2.new(x / per, 3, 0, 5 + y * 34), Size = UDim2.new(1 / per, -6, 0, 30),
			BackgroundColor3 = Color3.fromHex(cleared and "#4f7a34" or (cur and "#c9a24a" or "#2c3024")),
			Font = K.BOLD, TextSize = 12, TextColor3 = cur and K.C.ink or K.C.paper,
			Text = cleared and "✔" or (cur and "⚔" or (star and "⭐" or tostring(i))),
		}, track)
		K.corner(cell, 6)
		if star then
			K.stroke(cell, Color3.fromHex("#ffd76a"), 1.2, 0.2)
		end
	end
	K.label(c, Data.ATW_TEXT, 12, { TextColor3 = K.C.dim })
end

return M
