-- 7x Kingdom — Pátio de Manobras (3D): no fim da fileira ao sul dos trilhos, depois do Posto de Reconhecimento. Um
-- pátio de asfalto 6×6 com faixas pintadas e muro de sacos de areia, lotado de jipes e caminhões travados. Num ciclo
-- de 12 segundos o caminhão que tranca a saída desce, a cancela listrada sobe e o jipe vermelho do comandante sai
-- pelo portão (depois tudo volta, como num replay). Um sargento apita em cima de um caixote, a guarita tem luz e há
-- cones e lâmpadas. Tocar abre o Pátio Travado (QG 5). Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(332, 0, 214)
P.HQ = 5
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local CS = 3 -- tamanho da casa
local LAYOUT = {
	"DD.HHH",
	"F...G.",
	"FAA.G.",
	"....GI",
	"JJ...I",
	"KKK...",
}
local CYCLE = 12

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

local function sign(m: Model, pos: Vector3, text: string, bg: string, cb: () -> ())
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(pos), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(190, 34)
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

-- jipe (frente para -Z), pivô no chão
local function jeep(parent: Instance, color: string, hero: boolean): Model
	local m = Instance.new("Model")
	m.Name = "Jipe"
	B.root(m, CFrame.new())
	local dark = Color3.fromHex(color):Lerp(Color3.new(0, 0, 0), 0.35)
	B.part(m, Vector3.new(2.3, 0.9, 4.6), CFrame.new(0, 1.05, 0), color, M.SmoothPlastic)
	B.part(m, Vector3.new(2.2, 0.35, 1.5), CFrame.new(0, 1.65, -1.4), dark, M.SmoothPlastic)
	noShadow(B.part(m, Vector3.new(2.1, 0.9, 0.1), CFrame.new(0, 2.0, -0.55) * CFrame.Angles(-0.25, 0, 0), "#bfe8ff", M.Glass))
	noShadow(B.part(m, Vector3.new(2.3, 0.12, 0.25), CFrame.new(0, 2.45, -0.45), "#2a2a28", M.Metal))
	-- bancos e estepe
	for _, x in { -0.5, 0.5 } do
		noShadow(B.part(m, Vector3.new(0.7, 0.6, 0.6), CFrame.new(x, 1.75, 0.5), "#3a2a1a", M.Fabric))
	end
	noShadow(B.part(m, Vector3.new(0.35, 1, 1), CFrame.new(0, 1.3, 2.45) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), "#1a1a1a", M.SmoothPlastic, Enum.PartType.Cylinder))
	for _, w in { { -1.15, -1.5 }, { 1.15, -1.5 }, { -1.15, 1.5 }, { 1.15, 1.5 } } do
		noShadow(B.part(m, Vector3.new(0.45, 1.1, 1.1), CFrame.new(w[1], 0.55, w[2]), "#1a1a1a", M.SmoothPlastic, Enum.PartType.Cylinder))
	end
	for _, x in { -0.75, 0.75 } do
		noShadow(B.part(m, Vector3.new(0.3, 0.3, 0.1), CFrame.new(x, 1.2, -2.32), "#ffe7a0", M.Neon))
	end
	if hero then
		-- estrela dourada no capô e bandeirinha
		noShadow(B.part(m, Vector3.new(0.9, 0.05, 0.9), CFrame.new(0, 1.84, -1.4) * CFrame.Angles(0, math.pi / 4, 0), "#ffd75a", M.Neon))
		noShadow(B.part(m, Vector3.new(0.06, 1.4, 0.06), CFrame.new(1, 2.2, -2.1), "#2a2a28", M.Metal))
		noShadow(B.part(m, Vector3.new(0.05, 0.45, 0.7), CFrame.new(1, 2.7, -1.75), "#e2b33a", M.Fabric))
	end
	m.Parent = parent
	return m
end

-- move todas as peças do modelo com uma função de tempo (pivô → CFrame)
local function animate(m: Model, base: CFrame, fn: (number) -> CFrame)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local off = base:ToObjectSpace(d.CFrame)
			Anim.add(d, function(t)
				return fn(t) * off
			end)
		end
	end
end

local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "PatioDeManobras"
	m:SetAttribute("Tap", "jam")
	local c = P.POS
	B.box(m, 30, 0.3, 24, c.X, 0.02, c.Z, "#c8b890", M.Sandstone)
	local lx, lz = c.X - 3, c.Z + 1 -- centro do pátio
	local half = 3 * CS
	B.box(m, 6 * CS, 0.12, 6 * CS, lx, 0.3, lz, "#4a4a48", M.Asphalt)
	for k = 1, 5 do
		noShadow(B.part(m, Vector3.new(0.12, 0.03, 6 * CS - 1), CFrame.new(lx - half + k * CS, 0.43, lz), "#e8e0c0", M.SmoothPlastic))
		noShadow(B.part(m, Vector3.new(6 * CS - 1, 0.03, 0.12), CFrame.new(lx, 0.43, lz - half + k * CS), "#e8e0c0", M.SmoothPlastic))
	end
	-- muro de sacos de areia (oeste, norte, sul) e o portão a leste na 3ª fileira
	B.sandbags(m, 6 * CS, lx - half - 0.8, 0.3, lz, math.pi / 2)
	B.sandbags(m, 6 * CS + 2, lx, 0.3, lz - half - 0.8, 0)
	B.sandbags(m, 6 * CS + 2, lx, 0.3, lz + half + 0.8, 0)
	local gz = lz - half + 2.5 * CS
	B.sandbags(m, 2 * CS, lx + half + 0.8, 0.3, lz - half + 1 * CS, math.pi / 2)
	B.sandbags(m, 3 * CS - 1, lx + half + 0.8, 0.3, lz + half - 1.5 * CS + 0.5, math.pi / 2)
	-- faixa listrada da saída
	for k = 0, 3 do
		noShadow(B.part(m, Vector3.new(0.6, 0.04, CS / 4), CFrame.new(lx + half - 0.3, 0.44, gz - CS / 2 + (k + 0.5) * CS / 4), if k % 2 == 0 then "#ffcf3a" else "#1a1a1a", M.SmoothPlastic))
	end
	-- cancela: postes, braço listrado que sobe quando o jipe passa
	local gx = lx + half + 1.4
	B.box(m, 0.6, 2.4, 0.6, gx, 0.3, gz - CS * 0.6, "#d8d0b8", M.Concrete)
	B.box(m, 0.4, 1.6, 0.4, gx, 0.3, gz + CS * 0.6, "#d8d0b8", M.Concrete)
	local pivot = CFrame.new(gx, 2.2, gz - CS * 0.6)
	for k = 0, 3 do
		local seg = noShadow(B.part(m, Vector3.new(0.25, 0.25, 0.9), pivot * CFrame.new(0, 0, 0.6 + k * 0.9), if k % 2 == 0 then "#e44c3e" else "#f2f0ea", M.SmoothPlastic))
		local off = pivot:ToObjectSpace(seg.CFrame)
		Anim.add(seg, function(t)
			local u = t % CYCLE
			local up = if u < 2.4 then ease((u - 1.6) / 0.8) elseif u < 5.4 then 1 elseif u < 6.2 then 1 - ease((u - 5.4) / 0.8) elseif u < 6.6 then ease((u - 6.2) / 0.4) elseif u < 8.6 then 1 else 1 - ease((u - 8.6) / 0.8)
			return pivot * CFrame.Angles(-up * 1.35, 0, 0) * off
		end)
	end
	-- guarita com luz
	local bx, bz = gx + 3, gz - 4.5
	B.box(m, 2.6, 3, 2.6, bx, 0.3, bz, "#c8bc98", M.Concrete)
	noShadow(B.part(m, Vector3.new(2.7, 1, 0.1), CFrame.new(bx, 2.4, bz + 1.31), "#bfe8ff", M.Glass))
	B.box(m, 3.2, 0.3, 3.2, bx, 3.3, bz, "#4a5a2a", M.Metal)
	local lamp = noShadow(B.ball(m, 0.5, bx, 3.9, bz, "#ffd75a", M.Neon))
	local pl = Instance.new("PointLight")
	pl.Range = 10
	pl.Color = Color3.fromHex("#ffd75a")
	pl.Parent = lamp
	B.soldier(m, CFrame.new(bx, 0.3, bz + 2), "#4b5a34")
	-- veículos travados
	local seen: { [string]: boolean } = {}
	local palette = { "#5c6b4a", "#4f5a3a", "#6a6a4a", "#56603e", "#5a6a5a" }
	local pi = 0
	for r, line in LAYOUT do
		for col = 1, 6 do
			local ch = string.sub(line, col, col)
			if ch ~= "." and not seen[ch] then
				seen[ch] = true
				local h = col < 6 and string.sub(line, col + 1, col + 1) == ch
				local len = 1
				if h then
					while col + len <= 6 and string.sub(line, col + len, col + len) == ch do
						len += 1
					end
				else
					while r + len <= 6 and string.sub(LAYOUT[r + len], col, col) == ch do
						len += 1
					end
				end
				local x0 = lx - half + (col - 1) * CS
				local z0 = lz - half + (r - 1) * CS
				local cx = if h then x0 + len * CS / 2 else x0 + CS / 2
				local cz = if h then z0 + CS / 2 else z0 + len * CS / 2
				-- horizontais olham para +X (saída), verticais para -Z
				local rot = if h then CFrame.Angles(0, -math.pi / 2, 0) else CFrame.new()
				pi += 1
				local base = CFrame.new(cx, 0.35, cz) * rot
				local v: Model
				if len == 3 then
					v = B.truck(m, palette[(pi % #palette) + 1], if pi % 2 == 0 then "tank" else nil)
					v:PivotTo(base * CFrame.new(0, 0.25, 0.4))
				else
					v = jeep(m, if ch == "A" then "#c8302a" else palette[(pi % #palette) + 1], ch == "A")
					v:PivotTo(base)
				end
				if ch == "G" then
					-- caminhão que tranca a saída: desce 2 casas e volta
					local b0 = v:GetPivot()
					animate(v, b0, function(t)
						local u = t % CYCLE
						local k = if u < 1.6 then ease(u / 1.6) elseif u < 10.4 then 1 else 1 - ease((u - 10.4) / 1.6)
						return b0 + Vector3.new(0, 0, k * 2 * CS)
					end)
				elseif ch == "A" then
					-- jipe do comandante sai pelo portão e volta de ré
					local b0 = v:GetPivot()
					animate(v, b0, function(t)
						local u = t % CYCLE
						local k = if u < 1.8 then 0 elseif u < 5 then ease((u - 1.8) / 3.2) elseif u < 7 then 1 elseif u < 10.2 then 1 - ease((u - 7) / 3.2) else 0
						return b0 * CFrame.new(0, 0, -k * 7.5 * CS / 1.5)
					end)
				end
			end
		end
	end
	-- sargento apitando em cima do caixote
	local sx, sz = lx + half + 2.5, lz + half - 1
	B.box(m, 1.4, 1, 1.4, sx, 0.3, sz, "#7a5a2a", M.WoodPlanks)
	local sarge = B.soldier(m, CFrame.lookAt(Vector3.new(sx, 1.3, sz), Vector3.new(lx, 1.3, lz)), "#6a5a2a")
	local sp = sarge:GetPivot()
	for _, d in sarge:GetDescendants() do
		if d:IsA("BasePart") then
			Anim.sway(d, sp, 0.35, 1.6, 0)
		end
	end
	-- cones e lâmpadas
	for _, o in { { 2, -9 }, { 4.5, -9 }, { 7, -9 }, { 11.5, 8 } } do
		local cone = B.part(m, Vector3.new(0.8, 1, 0.8), CFrame.new(c.X + o[1] + 3, 0.8, c.Z + o[2]), "#ff7a2a", M.SmoothPlastic)
		cone.Shape = Enum.PartType.Cylinder
		cone.Size = Vector3.new(1, 0.7, 0.7)
		cone.CFrame = CFrame.new(c.X + o[1] + 3, 0.8, c.Z + o[2]) * CFrame.Angles(0, 0, math.pi / 2)
		noShadow(cone)
		noShadow(B.part(m, Vector3.new(0.75, 0.15, 0.75), CFrame.new(c.X + o[1] + 3, 0.95, c.Z + o[2]), "#f2f0ea", M.SmoothPlastic))
	end
	B.lamp(m, c.X - 14, c.Z - 10)
	B.lamp(m, c.X + 13, c.Z + 9)
	sign(m, Vector3.new(c.X, 12, c.Z), "🚙 Pátio Travado", "#8a2a1a", function()
		if P.onTap then
			P.onTap()
		end
	end)
	m.Parent = parent
	return m
end

function P.update(parent: Instance?, hq: number?)
	local show = parent ~= nil and (hq or 0) >= P.HQ
	if show and not model then
		model = build(parent :: Instance)
	elseif not show and model then
		model:Destroy()
		model = nil
	end
end

return P
