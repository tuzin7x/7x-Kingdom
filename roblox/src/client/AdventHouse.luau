-- 7x Kingdom — Casa do Advento (3D, só em dezembro): casinha de biscoito de gengibre ao sul do Salão do Bingo, com
-- telhado vermelho, glacê branco nas beiradas, chaminé fumegando, bengalas doces na porta e um cordão de luzinhas.
-- A fachada tem as 24 janelinhas do calendário (6 × 4, lidas da esquerda para a direita, de cima para baixo):
-- fechada = embrulhada como presente (fita vermelha); aberta = luz quente acesa; a do dia = fita dourada com um laço
-- que pula. Tocar abre o painel do Calendário do Advento. Só visual.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(6, 0, 248)
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil
local shownKey = ""

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

local function sign(m: Model, pos: Vector3, text: string, bg: string, cb: () -> ())
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(pos), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(240, 34)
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

-- bengala doce: haste listrada e curva no alto
local function cane(m: Model, x: number, z: number)
	for k = 0, 5 do
		noShadow(B.part(m, Vector3.new(0.34, 0.5, 0.34), CFrame.new(x, 0.55 + k * 0.5, z), if k % 2 == 0 then "#e8e4dc" else "#c8282e", M.SmoothPlastic))
	end
	for k = 0, 3 do
		local a = k / 3 * math.pi
		noShadow(B.ball(m, 0.4, x + 0.45 - math.cos(a) * 0.45, 3.5 + math.sin(a) * 0.45, z, if k % 2 == 0 then "#c8282e" else "#e8e4dc", M.SmoothPlastic))
	end
end

local function build(parent: Instance, open: { [string]: boolean }, today: number, count: number): Model
	local m = Instance.new("Model")
	m.Name = "CasaDoAdvento"
	m:SetAttribute("Tap", "advent")
	local c = P.POS
	local W, D, H = 14, 9, 11.6
	local GINGER, ICING, ROOF = "#b8743e", "#f6f1e8", "#b8323a"
	B.box(m, 22, 0.3, 17, c.X, 0.02, c.Z, "#e8f0fa", M.Snow)
	-- corpo da casa e glacê nas quinas
	B.box(m, W, H, D, c.X, 0.3, c.Z, GINGER, M.SmoothPlastic)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			noShadow(B.box(m, 0.5, H, 0.5, c.X + sx * W / 2, 0.3, c.Z + sz * D / 2, ICING, M.SmoothPlastic))
		end
	end
	B.box(m, W + 0.6, 0.5, D + 0.6, c.X, 0.3, c.Z, "#8a5228", M.SmoothPlastic) -- rodapé
	noShadow(B.box(m, W + 0.4, 0.35, 0.4, c.X, H, c.Z + D / 2, ICING, M.SmoothPlastic)) -- glacê da beirada
	-- telhado vermelho com cumeeira de glacê
	B.roof(m, W + 0.6, D + 0.6, c.X, H + 0.3, c.Z, 4.6, GINGER, ROOF, 0, M.Slate, ICING)
	-- chaminé com fumaça
	local chx, chz = c.X + 4, c.Z - 1.5
	B.box(m, 1.6, 4.4, 1.6, chx, H + 1.2, chz, "#8a3a2a", M.Brick)
	B.box(m, 2.0, 0.4, 2.0, chx, H + 5.6, chz, ICING, M.SmoothPlastic)
	for k = 0, 3 do
		local p = noShadow(B.ball(m, 1.1 + k * 0.4, chx, H + 6.2, chz, "#d8d4ce", M.SmoothPlastic))
		p.Transparency = 0.35 + k * 0.1
		local base = CFrame.new(chx, H + 6.2, chz)
		Anim.add(p, function(t)
			local f = (t * 0.18 + k / 4) % 1
			return base + Vector3.new(f * 1.5, f * 6, 0)
		end)
	end
	-- fachada (sul, +Z): as 24 janelas embrulhadas ou acesas
	local fz = c.Z + D / 2 + 0.08
	for n = 1, 24 do
		local row, col = math.floor((n - 1) / 6), (n - 1) % 6
		local x = c.X - 5.25 + col * 2.1
		local y = 0.3 + H - 1.6 - row * 2.2
		noShadow(B.part(m, Vector3.new(1.7, 1.7, 0.16), CFrame.new(x, y, fz), ICING, M.SmoothPlastic))
		local k = tostring(n)
		if open[k] then
			local pane = noShadow(B.part(m, Vector3.new(1.3, 1.3, 0.2), CFrame.new(x, y, fz + 0.02), "#ffd27a", M.Neon))
			B.lit(pane)
			noShadow(B.part(m, Vector3.new(0.1, 1.3, 0.24), CFrame.new(x, y, fz + 0.03), ICING, M.SmoothPlastic))
			noShadow(B.part(m, Vector3.new(1.3, 0.1, 0.24), CFrame.new(x, y, fz + 0.03), ICING, M.SmoothPlastic))
		else
			local ribbon = if n == today then "#f2c24a" else "#c8282e"
			noShadow(B.part(m, Vector3.new(1.3, 1.3, 0.2), CFrame.new(x, y, fz + 0.02), if n == today then "#2e6b3a" else "#3a5a8a", M.SmoothPlastic))
			noShadow(B.part(m, Vector3.new(0.24, 1.3, 0.24), CFrame.new(x, y, fz + 0.04), ribbon, M.Fabric))
			noShadow(B.part(m, Vector3.new(1.3, 0.24, 0.24), CFrame.new(x, y, fz + 0.04), ribbon, M.Fabric))
			if n == today then
				-- laço dourado que pula: a janela do dia
				for _, sx in { -1, 1 } do
					local bow = noShadow(B.ball(m, 0.5, x + sx * 0.25, y + 0.75, fz + 0.2, "#f2c24a", M.Metal))
					Anim.bob(bow, 0.18, 2.2, 0)
				end
			end
		end
	end
	-- porta com guirlanda
	local dz = fz + 0.05
	B.box(m, 2.4, 0.3, 0.8, c.X, 0.3, dz + 0.4, "#8a5228", M.WoodPlanks) -- degrau
	noShadow(B.part(m, Vector3.new(1.9, 2.3, 0.2), CFrame.new(c.X, 1.6, dz), "#7a2a22", M.WoodPlanks))
	noShadow(B.part(m, Vector3.new(2.2, 0.2, 0.26), CFrame.new(c.X, 2.8, dz), ICING, M.SmoothPlastic))
	noShadow(B.ball(m, 0.18, c.X + 0.6, 1.5, dz + 0.14, "#e0b443", M.Metal)) -- maçaneta
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		noShadow(B.ball(m, 0.32, c.X + math.cos(a) * 0.45, 2.0 + math.sin(a) * 0.45, dz + 0.16, if k == 7 then "#c8282e" else "#2e6b3a", M.SmoothPlastic))
	end
	cane(m, c.X - 2.6, dz + 1.2)
	cane(m, c.X + 2.2, dz + 1.2)
	-- cordão de luzinhas na beirada do telhado (piscam em ondas)
	local cols = { "#ff5a5a", "#ffd24a", "#5ad06a", "#5ab0ff" }
	for k = 0, 13 do
		local x = c.X - W / 2 + 0.5 + k * (W - 1) / 13
		local sag = math.sin((k % 3) / 3 * math.pi) * 0.25
		local bulb = noShadow(B.ball(m, 0.32, x, H - 0.1 - sag, fz + 0.35, cols[k % 4 + 1], M.Neon))
		local base = bulb.CFrame
		Anim.add(bulb, function(t)
			local on = math.floor(t * 2.5 + k * 0.5) % 4 ~= 0
			return if on then base else base - Vector3.new(0, 0, 0.5)
		end)
	end
	-- estrela no alto do telhado (acende de ouro quando as 24 estão abertas)
	local star = noShadow(B.part(m, Vector3.new(0.3, 1.4, 1.4), CFrame.new(c.X - 4.6, H + 5.6, c.Z) * CFrame.Angles(0, math.pi / 2, 0), if count >= 24 then "#ffd24a" else "#c9c4b8", if count >= 24 then M.Neon else M.Metal, Enum.PartType.Cylinder))
	Anim.spin(star, 0.8)
	B.lamp(m, c.X - 9.5, c.Z + 7)
	B.lamp(m, c.X + 9.5, c.Z + 7)
	sign(m, Vector3.new(c.X, H + 7.5, c.Z), string.format("🎄 Calendário do Advento %d/24", count), "#9a2a2e", function()
		if P.onTap then
			P.onTap()
		end
	end)
	m.Parent = parent
	return m
end

-- d = estado do Advento (G.adventState); today = dia de dezembro com a janela do dia ainda fechada (0 se nenhuma)
function P.update(parent: Instance?, hq: number?, d: any?, today: number?)
	local show = parent ~= nil and (hq or 0) >= 1 and G.adventOn() and d ~= nil
	local open: { [string]: boolean } = {}
	local count = 0
	if show and type(d.open) == "table" then
		for n = 1, 24 do
			if d.open[tostring(n)] then
				open[tostring(n)] = true
				count += 1
			end
		end
	end
	local key = ""
	if show then
		local bits = table.create(24, "0")
		for n = 1, 24 do
			if open[tostring(n)] then
				bits[n] = "1"
			end
		end
		key = table.concat(bits) .. ":" .. tostring(today or 0)
	end
	if show and model and key ~= shownKey then
		model:Destroy()
		model = nil
	end
	if show and not model then
		model = build(parent :: Instance, open, today or 0, count)
		shownKey = key
	elseif not show and model then
		model:Destroy()
		model = nil
		shownKey = ""
	end
end

return P
