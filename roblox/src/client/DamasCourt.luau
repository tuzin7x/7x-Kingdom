-- 7x Kingdom — Praça das Damas (3D): no fim da fileira ao sul dos trilhos, depois do Pátio de Manobras. Um tabuleiro
-- gigante de madeira clara e escura no chão com peças azuis e vermelhas grossas; uma peça azul pula em arco por cima
-- de uma vermelha, que afunda e some, e depois a jogada volta (como um replay). Um coreto redondo com cúpula verde e
-- colunas brancas abriga dois oficiais jogando numa mesinha; uma estátua de peça coroada brilha num pedestal e há
-- bancos com torcedores. Tocar abre as Damas do Quartel (QG 6). Só visual.
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(374, 0, 214)
P.HQ = 6
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil

local BLUE, RED, GOLD = "#3d8ee0", "#d84a3a", "#e2b33a"
local LAYOUT = {
	".r.r.r.r",
	"r...r.r.",
	".r...R.r",
	"..r.....",
	".b.b....",
	"b...b.b.",
	".b.B.b.b",
	"b.b...b.",
}
local CYCLE = 6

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

-- peça de damas: disco grosso com aro e, se for General, coroa dourada
local function checker(m: Model, cf: CFrame, d: number, col: string, king: boolean): { BasePart }
	local dark = Color3.fromHex(col):Lerp(Color3.new(0, 0, 0), 0.3)
	local out = {}
	table.insert(out, noShadow(B.part(m, Vector3.new(0.5, d, d), cf * CFrame.new(0, 0.25, 0) * CFrame.Angles(0, 0, math.pi / 2), col, M.SmoothPlastic, Enum.PartType.Cylinder)))
	table.insert(out, noShadow(B.part(m, Vector3.new(0.06, d * 0.7, d * 0.7), cf * CFrame.new(0, 0.53, 0) * CFrame.Angles(0, 0, math.pi / 2), dark, M.SmoothPlastic, Enum.PartType.Cylinder)))
	if king then
		table.insert(out, noShadow(B.part(m, Vector3.new(0.35, d * 0.55, d * 0.55), cf * CFrame.new(0, 0.72, 0) * CFrame.Angles(0, 0, math.pi / 2), GOLD, M.Metal, Enum.PartType.Cylinder)))
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2
			table.insert(out, noShadow(B.part(m, Vector3.new(0.18, 0.4, 0.18), cf * CFrame.new(math.cos(a) * d * 0.22, 1.05, math.sin(a) * d * 0.22), GOLD, M.Metal)))
		end
	end
	return out
end

local function build(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "PracaDasDamas"
	m:SetAttribute("Tap", "damas")
	local c = P.POS
	B.box(m, 30, 0.3, 24, c.X, 0.02, c.Z, "#c8b890", M.Sandstone)
	-- tabuleiro gigante
	local cs = 1.9
	local bx, bz = c.X - 4, c.Z + 2
	B.box(m, 8 * cs + 1.2, 0.5, 8 * cs + 1.2, bx, 0.3, bz, "#5a3618", M.Wood)
	for r = 0, 7 do
		for col = 0, 7 do
			local x = bx - 4 * cs + (col + 0.5) * cs
			local z = bz - 4 * cs + (r + 0.5) * cs
			local dark = (r + col) % 2 == 1
			noShadow(B.part(m, Vector3.new(cs, 0.12, cs), CFrame.new(x, 0.86, z), if dark then "#7a4a26" else "#e8cf9a", M.WoodPlanks))
		end
	end
	local function at(r: number, col: number): CFrame
		return CFrame.new(bx - 4 * cs + (col + 0.5) * cs, 0.92, bz - 4 * cs + (r + 0.5) * cs)
	end
	for r, line in LAYOUT do
		for col = 1, 8 do
			local ch = string.sub(line, col, col)
			if ch ~= "." then
				local blue = ch == "b" or ch == "B"
				checker(m, at(r - 1, col - 1), cs * 0.78, if blue then BLUE else RED, ch == "B" or ch == "R")
			end
		end
	end
	-- jogada em replay: a azul da casa (4,5) pula a vermelha da (3,4) e cai na (2,3)
	local from, over, land = at(4, 5), at(3, 4), at(2, 3)
	local jumper = checker(m, from, cs * 0.78, BLUE, false)
	for _, p in jumper do
		local off = from:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t)
			local u = (t % CYCLE) / CYCLE
			local k = if u < 0.25 then 0 elseif u < 0.5 then (u - 0.25) / 0.25 elseif u < 0.8 then 1 else 1 - (u - 0.8) / 0.2
			local pos = from.Position:Lerp(land.Position, k)
			local h = if u >= 0.25 and u < 0.5 then math.sin(k * math.pi) * 2.6 else 0
			return CFrame.new(pos + Vector3.new(0, h, 0)) * CFrame.Angles(if u >= 0.25 and u < 0.5 then k * math.pi * 2 else 0, 0, 0) * off
		end)
	end
	local victim = checker(m, over, cs * 0.78, RED, false)
	for _, p in victim do
		local off = over:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t)
			local u = (t % CYCLE) / CYCLE
			local sink = if u < 0.45 then 0 elseif u < 0.55 then (u - 0.45) / 0.1 elseif u < 0.85 then 1 else 1 - (u - 0.85) / 0.15
			p.Transparency = sink * 0.9
			return over * CFrame.new(0, -sink * 0.6, 0) * off
		end)
	end
	-- coreto redondo com cúpula e dois oficiais jogando
	local gx, gz = c.X + 9, c.Z - 3
	B.cyl(m, 9, 0.6, gx, 0.3, gz, "#e8e0cc", M.Marble)
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		B.cyl(m, 0.45, 4.6, gx + math.cos(a) * 3.9, 0.9, gz + math.sin(a) * 3.9, "#f4f0e6", M.Marble)
	end
	B.cyl(m, 9.4, 0.5, gx, 5.5, gz, "#f4f0e6", M.Marble)
	local dome = B.part(m, Vector3.new(8.6, 5, 8.6), CFrame.new(gx, 6, gz), "#3a8a5a", M.SmoothPlastic, Enum.PartType.Ball)
	dome.CastShadow = true
	noShadow(B.part(m, Vector3.new(0.3, 1.6, 0.3), CFrame.new(gx, 9.1, gz), GOLD, M.Metal))
	noShadow(B.ball(m, 0.6, gx, 10, gz, GOLD, M.Metal))
	B.cyl(m, 2, 1, gx, 0.9, gz, "#6a4220", M.Wood)
	for r = 0, 3 do
		for col = 0, 3 do
			noShadow(B.part(m, Vector3.new(0.42, 0.04, 0.42), CFrame.new(gx - 0.63 + col * 0.42, 1.92, gz - 0.63 + r * 0.42), if (r + col) % 2 == 1 then "#7a4a26" else "#e8cf9a", M.SmoothPlastic))
		end
	end
	B.soldier(m, CFrame.new(gx, 0.9, gz + 1.8) * CFrame.Angles(0, math.pi, 0), "#2a5aa0")
	B.soldier(m, CFrame.new(gx, 0.9, gz - 1.8), "#a02a2a")
	-- estátua da peça coroada
	local sx, sz = c.X + 9, c.Z + 7.5
	B.box(m, 2.4, 1.6, 2.4, sx, 0.3, sz, "#d8d0b8", M.Marble)
	local statue = checker(m, CFrame.new(sx, 1.9, sz), 2, GOLD, true)
	for _, p in statue do
		p.Material = M.Metal
		p.Color = Color3.fromHex("#e8c04a")
	end
	for _, p in statue do
		local base = CFrame.new(sx, 1.9, sz)
		local off = base:ToObjectSpace(p.CFrame)
		Anim.add(p, function(t)
			return base * CFrame.new(0, math.sin(t * 1.2) * 0.25 + 0.3, 0) * CFrame.Angles(0, t * 0.6, 0) * off
		end)
	end
	-- bancos com torcedores
	for k, o in { { -14, -2, 1 }, { -14, 6, 1 }, { 2, 11, 0 } } do
		local rot = if o[3] == 1 then math.pi / 2 else 0
		B.box(m, 4, 0.3, 1.2, c.X + o[1] + (if o[3] == 1 then 1.4 else 0), 0.8, c.Z + o[2], "#6a4220", M.Wood, rot)
		B.soldier(m, CFrame.lookAt(Vector3.new(c.X + o[1] + (if o[3] == 1 then 1.4 else 0), 0.3, c.Z + o[2] + (if o[3] == 0 then 0.8 else 0)), Vector3.new(bx, 0.3, bz)), if k % 2 == 0 then "#2a5aa0" else "#a02a2a")
	end
	-- bandeirolas
	for k = 0, 9 do
		local fl = noShadow(B.part(m, Vector3.new(0.9, 0.9, 0.05), CFrame.new(c.X - 14 + k * 2.6, 4.2, c.Z + 11.6) * CFrame.Angles(0, 0, math.pi / 4), if k % 2 == 0 then BLUE else RED, M.Fabric))
		Anim.sway(fl, CFrame.new(c.X - 14 + k * 2.6, 4.6, c.Z + 11.6), 0.15, 2)
	end
	for _, x in { -14.5, 14.5 } do
		B.box(m, 0.3, 4.6, 0.3, c.X + x, 0.3, c.Z + 11.6, "#5a3a1e", M.Wood)
	end
	noShadow(B.part(m, Vector3.new(29, 0.06, 0.06), CFrame.new(c.X, 4.6, c.Z + 11.6), "#3a2410", M.SmoothPlastic))
	B.lamp(m, c.X - 14, c.Z - 10)
	B.lamp(m, c.X + 14, c.Z + 3)
	sign(m, Vector3.new(c.X, 13, c.Z), "♟️ Damas do Quartel", "#5a3618", function()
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
