-- 7x Kingdom — Torre do Cartógrafo e Tenda da Mesa de Guerra (3D): a oeste da muralha, ao lado da horta. A torre
-- redonda de pedra tem cúpula de observatório com luneta girando, mapas pendurados e um globo girando na varanda;
-- tocar nela abre o Quebra-Cabeça do Cartógrafo (QG 8). A tenda listrada tem mesa de areia com miniaturas de
-- infantaria, cavalaria e artilharia avançando e recuando, dois generais apontando e estandartes; tocar nela abre o
-- Duelo Tático (QG 7). Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(-70, 0, 58)
P.HQ_DUEL, P.HQ_PUZZLE = 7, 8
P.onDuel = nil :: (() -> ())?
P.onPuzzle = nil :: (() -> ())?
local M = Enum.Material
local duelModel: Model? = nil
local towerModel: Model? = nil
local ground: Model? = nil

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

local function sign(m: Model, pos: Vector3, text: string, bg: string, cb: () -> ())
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(pos), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(150, 34)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 260
	bb.Adornee = anchor
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.fromHex(bg)
	btn.Text = text
	btn.Font = Enum.Font.Oswald
	btn.TextSize = 20
	btn.TextColor3 = Color3.fromHex("#f3ecd6")
	btn.TextStrokeTransparency = 0.4
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = btn
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromHex("#ffd75a")
	st.Thickness = 1.5
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = btn
	btn.Parent = bb
	btn.Activated:Connect(cb)
	bb.Parent = anchor
end

-- chão comum: gramado com caminho de pedra
local function buildGround(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "PatioEstrategia"
	local c = P.POS
	B.box(m, 25, 0.3, 44, c.X, 0.02, c.Z, "#5f9a3e", M.Grass)
	for k = 0, 9 do
		noShadow(B.box(m, 2.2, 0.08, 1.6, c.X + math.sin(k * 0.7) * 1.2, 0.32, c.Z - 18 + k * 4, "#b8b0a0", M.Slate))
	end
	for _, z in { c.Z - 21, c.Z + 21 } do
		for k = 0, 5 do
			B.tree(m, c.X - 10 + k * 4, z, 3 + (k % 3), k % 2 == 0)
		end
	end
	m.Parent = parent
	return m
end

-- torre do cartógrafo (norte do pátio)
local function buildTower(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "TorreCartografo"
	m:SetAttribute("Tap", "puzzle")
	local c = P.POS
	local tx, tz = c.X, c.Z - 10
	-- base e corpo de pedra
	B.cyl(m, 10, 1.0, tx, 0.3, tz, "#8a8478", M.Slate)
	B.cyl(m, 8, 11, tx, 1.3, tz, "#c8bca0", M.Brick)
	for k = 0, 2 do
		noShadow(B.cyl(m, 8.3, 0.35, tx, 3.5 + k * 3.5, tz, "#9a8a70", M.Slate))
	end
	-- varanda com parapeito
	B.cyl(m, 10, 0.5, tx, 12.3, tz, "#9a8a70", M.Slate)
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2
		noShadow(B.box(m, 0.4, 0.9, 0.4, tx + math.cos(a) * 4.8, 12.8, tz + math.sin(a) * 4.8, "#c8bca0", M.Brick))
	end
	-- cúpula do observatório girando devagar com fenda e luneta
	local dome = B.part(m, Vector3.new(7, 7, 7), CFrame.new(tx, 13.3, tz), "#3a5a8a", M.Metal, Enum.PartType.Ball)
	dome.Name = "Cupula"
	local slot = noShadow(B.part(m, Vector3.new(1.1, 3.2, 0.3), CFrame.new(tx, 15.2, tz - 3.3) * CFrame.Angles(-0.5, 0, 0), "#1a2a3a", M.SmoothPlastic))
	local scope = noShadow(B.cylH(m, 0.7, 4.2, CFrame.new(tx, 16.0, tz - 3.6) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, 0.6), "#c8a030", M.Metal))
	for _, p in { slot, scope } do
		Anim.orbit(p, CFrame.new(tx, 13.3, tz), 0.25)
	end
	Anim.orbit(dome, CFrame.new(tx, 13.3, tz), 0.25)
	-- porta, janelas e mapas pendurados
	B.box(m, 2.2, 3.2, 0.3, tx, 1.3, tz + 4.0, "#6a4220", M.Wood)
	noShadow(B.ball(m, 0.25, tx + 0.7, 2.9, tz + 4.2, "#c8a030", M.Metal))
	for _, a in { -0.9, 0.9, math.pi - 0.6, math.pi + 0.6 } do
		local wx, wz = tx + math.sin(a) * 4.02, tz + math.cos(a) * 4.02
		local w = noShadow(B.part(m, Vector3.new(1.1, 1.8, 0.2), CFrame.new(wx, 8.2, wz) * CFrame.Angles(0, a, 0), "#ffd98a", M.Neon))
		B.lit(w)
	end
	for k, a in { -0.45, 0.45 } do
		local mx, mz = tx + math.sin(a) * 4.1, tz + math.cos(a) * 4.1
		local mp = noShadow(B.part(m, Vector3.new(1.8, 1.4, 0.08), CFrame.new(mx, 5.4, mz) * CFrame.Angles(0, a, 0), "#efe0b8", M.Fabric))
		Anim.sway(mp, CFrame.new(mx, 6.1, mz) * CFrame.Angles(0, a, 0), 0.05, 1.5, k)
		noShadow(B.part(m, Vector3.new(0.6, 0.5, 0.1), CFrame.new(mx, 5.5, mz) * CFrame.Angles(0, a, 0) * CFrame.new(-0.2, 0, -0.06), "#6aa846", M.SmoothPlastic))
	end
	-- globo terrestre girando num pedestal ao lado da porta
	B.cyl(m, 0.8, 1.6, tx + 3.4, 0.3, tz + 4.6, "#6a4220", M.Wood)
	local globe = B.ball(m, 1.6, tx + 3.4, 2.8, tz + 4.6, "#3a8ac8", M.SmoothPlastic)
	Anim.spin(globe, 0.8)
	local land = noShadow(B.part(m, Vector3.new(0.9, 0.7, 0.4), CFrame.new(tx + 3.4, 2.9, tz + 3.85), "#5aa84a", M.SmoothPlastic))
	Anim.orbit(land, CFrame.new(tx + 3.4, 2.8, tz + 4.6), 0.8)
	noShadow(B.part(m, Vector3.new(0.12, 2.1, 0.12), CFrame.new(tx + 3.4, 2.8, tz + 4.6) * CFrame.Angles(0, 0, 0.4), "#c8a030", M.Metal))
	-- bandeira no topo
	B.cyl(m, 0.15, 3, tx, 16.6, tz, "#d8d8d8", M.Metal)
	local fl = noShadow(B.part(m, Vector3.new(1.6, 0.9, 0.06), CFrame.new(tx + 0.8, 19.0, tz), "#e9b949", M.Fabric))
	Anim.sway(fl, CFrame.new(tx, 19.0, tz), 0.4, 2.0, 1)
	sign(m, Vector3.new(tx, 22, tz), "🧩 Cartógrafo", "#6a4a1a", function()
		if P.onPuzzle then
			P.onPuzzle()
		end
	end)
	m.Parent = parent
	return m
end

-- tenda da mesa de guerra (sul do pátio)
local function buildDuel(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "MesaDeGuerra"
	m:SetAttribute("Tap", "duel")
	local c = P.POS
	local x0, z0 = c.X, c.Z + 9
	local W, D, H = 12, 10, 5.2
	-- postes e lona listrada (telhado de duas águas)
	for _, dx in { -W / 2, 0, W / 2 } do
		for _, dz in { -D / 2, D / 2 } do
			B.cyl(m, 0.3, H, x0 + dx, 0.3, z0 + dz, "#6a4220", M.Wood)
		end
	end
	local n = 8
	for k = 0, n - 1 do
		local col = if k % 2 == 0 then "#a83a3a" else "#efe6cc"
		local x = x0 - W / 2 + (k + 0.5) * W / n
		for _, sd in { -1, 1 } do
			B.part(m, Vector3.new(W / n, 0.15, D / 2 + 0.9), CFrame.new(x, H + 0.3 + 1.1, z0 + sd * (D / 4 + 0.2)) * CFrame.Angles(sd * 0.42, 0, 0), col, M.Fabric)
		end
		noShadow(B.part(m, Vector3.new(W / n, 0.7, 0.06), CFrame.new(x, H - 0.05, z0 + D / 2 + 0.4), col, M.Fabric))
	end
	-- mesa de areia com relevo, rio e miniaturas
	B.box(m, 7, 1.2, 4.6, x0, 0.3, z0, "#6a4220", M.Wood)
	B.box(m, 6.6, 0.25, 4.2, x0, 1.5, z0, "#d8c08a", M.Sand)
	noShadow(B.box(m, 6.6, 0.06, 0.5, x0, 1.76, z0 + 0.2, "#4a8ac0", M.Glass))
	for k, hp in { { -2.2, -1.2, 1.2 }, { 2.0, 1.3, 1.0 }, { 0.3, -1.4, 0.8 } } do
		noShadow(B.part(m, Vector3.new(hp[3] * 1.6, hp[3] * 0.7, hp[3] * 1.4), CFrame.new(x0 + hp[1], 1.75, z0 + hp[2]), if k == 2 then "#6aa846" else "#8aa04a", M.Grass, Enum.PartType.Ball))
	end
	-- miniaturas: blocos azuis e vermelhos avançando e recuando
	for side = 0, 1 do
		local col = if side == 0 then "#3a6ad8" else "#d8483a"
		local sz = if side == 0 then -1.4 else 1.5
		for k = 0, 3 do
			local ux = x0 - 2.4 + k * 1.5
			local u = noShadow(B.box(m, 0.35, 0.3, 0.35, ux, 1.76, z0 + sz, col, M.SmoothPlastic))
			local fl = noShadow(B.part(m, Vector3.new(0.04, 0.3, 0.22), CFrame.new(ux, 2.25, z0 + sz + 0.1), col, M.Fabric))
			local ph = k * 0.9 + side * 1.7
			local dir = if side == 0 then 1 else -1
			for _, p in { u, fl } do
				local base = p.CFrame
				Anim.add(p, function(t: number)
					return base + Vector3.new(0, 0, dir * (math.sin(t * 0.7 + ph) * 0.45 + 0.35))
				end)
			end
		end
	end
	-- generais apontando para a mesa
	B.soldier(m, CFrame.new(x0 - 4.2, 0.3, z0) * CFrame.Angles(0, -math.pi / 2, 0), "#3a4a6a")
	B.soldier(m, CFrame.new(x0 + 4.2, 0.3, z0) * CFrame.Angles(0, math.pi / 2, 0), "#6a3a2a")
	-- ponteiro do general azul indo e voltando sobre a mesa
	local ptr = noShadow(B.part(m, Vector3.new(0.08, 0.08, 2.6), CFrame.new(x0 - 2.6, 2.6, z0) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0.35, 0, 0), "#c8a030", M.Wood))
	Anim.sway(ptr, CFrame.new(x0 - 3.8, 2.6, z0), 0.4, 1.3, 0)
	-- estandartes na entrada
	for k, dx in { -W / 2 - 1.2, W / 2 + 1.2 } do
		B.cyl(m, 0.2, 5, x0 + dx, 0.3, z0 + D / 2 + 0.6, "#d8d8d8", M.Metal)
		local fl = noShadow(B.part(m, Vector3.new(0.06, 2.0, 1.2), CFrame.new(x0 + dx, 4.2, z0 + D / 2 + 1.25), if k == 1 then "#3a6ad8" else "#d8483a", M.Fabric))
		Anim.sway(fl, CFrame.new(x0 + dx, 4.2, z0 + D / 2 + 0.6), 0.35, 1.8, k)
	end
	-- caixotes de munição e barril
	B.box(m, 1.2, 1.0, 1.2, x0 + W / 2 - 1, 0.3, z0 - D / 2 + 1, "#7a5a2a", M.WoodPlanks)
	B.box(m, 1.0, 0.8, 1.0, x0 + W / 2 - 1.1, 1.3, z0 - D / 2 + 1, "#8a6a3a", M.WoodPlanks)
	B.cyl(m, 1.0, 1.3, x0 - W / 2 + 1, 0.3, z0 - D / 2 + 1, "#6a4220", M.Wood)
	sign(m, Vector3.new(x0, H + 5, z0), "⚔️ Duelo Tático", "#7a2a2a", function()
		if P.onDuel then
			P.onDuel()
		end
	end)
	m.Parent = parent
	return m
end

-- monta cada parte quando o QG chega ao nível do evento
function P.update(parent: Instance?, hq: number?)
	local lv = hq or 0
	local showDuel = parent ~= nil and lv >= P.HQ_DUEL
	local showTower = parent ~= nil and lv >= P.HQ_PUZZLE
	local showGround = showDuel or showTower
	if showGround and not ground then
		ground = buildGround(parent :: Instance)
	elseif not showGround and ground then
		ground:Destroy()
		ground = nil
	end
	if showDuel and not duelModel then
		duelModel = buildDuel(parent :: Instance)
	elseif not showDuel and duelModel then
		duelModel:Destroy()
		duelModel = nil
	end
	if showTower and not towerModel then
		towerModel = buildTower(parent :: Instance)
	elseif not showTower and towerModel then
		towerModel:Destroy()
		towerModel = nil
	end
end

return P
