-- 7x Kingdom — Boneco de Neve Gigante (3D, só no Natal): ao sul da fileira, entre o Laboratório e a Árvore de Natal,
-- num tablado de neve. Ele cresce com as etapas do evento: base, barriga, cabeça, olhos de carvão, nariz de cenoura,
-- cachecol listrado que balança, braços de galho acenando, botões, chapéu de general com estrela e, no fim, um cordão
-- de luzinhas que pisca. Enquanto não fica pronto há uma escada encostada, um trenó com bolas de neve e duas crianças
-- jogando bolas de neve uma na outra. Tocar abre o painel do Boneco de Neve. Só visual.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local P = {}
P.POS = Vector3.new(60, 0, 246)
P.HQ = 2
P.onTap = nil :: (() -> ())?
local M = Enum.Material
local model: Model? = nil
local shown = -1

local function noShadow(p: BasePart): BasePart
	p.CastShadow = false
	return p
end

local function sign(m: Model, pos: Vector3, text: string, bg: string, cb: () -> ())
	local anchor = B.part(m, Vector3.new(1, 1, 1), CFrame.new(pos), "#000000")
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 34)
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

local function build(parent: Instance, stage: number): Model
	local m = Instance.new("Model")
	m.Name = "BonecoDeNeveGigante"
	m:SetAttribute("Tap", "snow")
	local c = P.POS
	B.box(m, 22, 0.3, 18, c.X, 0.02, c.Z, "#e8f0fa", M.Snow)
	B.cyl(m, 13, 0.5, c.X, 0.3, c.Z, "#f4f8ff", M.Snow)
	local y0 = 0.8
	-- face voltada para o sul (+Z), onde fica a câmera
	local f = Vector3.new(0, 0, 1)
	local r1, r2, r3 = 4.2, 3.2, 2.2
	local yb = y0 + r1 * 0.9
	local ym = yb + r1 * 0.75 + r2 * 0.75
	local yh = ym + r2 * 0.8 + r3 * 0.8
	if stage >= 1 then
		B.ball(m, r1 * 2, c.X, yb, c.Z, "#f6f9ff", M.Snow)
	else
		-- monte de neve esperando
		B.part(m, Vector3.new(6, 2.4, 5), CFrame.new(c.X, y0 + 0.6, c.Z), "#f6f9ff", M.Snow, Enum.PartType.Ball)
	end
	if stage >= 2 then
		B.ball(m, r2 * 2, c.X, ym, c.Z, "#f6f9ff", M.Snow)
	end
	if stage >= 3 then
		B.ball(m, r3 * 2, c.X, yh, c.Z, "#f6f9ff", M.Snow)
	end
	local face = Vector3.new(c.X, yh, c.Z) + f * (r3 * 0.92)
	if stage >= 4 then
		for _, sx in { -0.7, 0.7 } do
			noShadow(B.ball(m, 0.5, face.X + sx, face.Y + 0.45, face.Z - 0.1, "#1a1a1a", M.SmoothPlastic))
		end
		-- boca de carvão sorrindo
		for k = -2, 2 do
			noShadow(B.ball(m, 0.28, face.X + k * 0.32, face.Y - 0.55 + math.abs(k) * 0.12, face.Z - 0.12 - math.abs(k) * 0.05, "#1a1a1a", M.SmoothPlastic))
		end
	end
	if stage >= 5 then
		local nose = CFrame.lookAt(face, face + f)
		noShadow(B.part(m, Vector3.new(0.5, 0.5, 1.6), nose * CFrame.new(0, 0, -0.6), "#ff7a1a", M.SmoothPlastic))
		noShadow(B.part(m, Vector3.new(0.3, 0.3, 0.6), nose * CFrame.new(0, 0, -1.5), "#ff8a2a", M.SmoothPlastic))
	end
	if stage >= 6 then
		local ny = (ym + yh) / 2 + 0.25
		noShadow(B.part(m, Vector3.new(0.9, r3 * 2.1, r3 * 2.1), CFrame.new(c.X, ny, c.Z) * CFrame.Angles(0, 0, math.pi / 2), "#d42a2a", M.Fabric, Enum.PartType.Cylinder))
		for k = 0, 3 do
			local a = k / 4 * math.pi * 2
			noShadow(B.part(m, Vector3.new(0.92, 0.3, 0.6), CFrame.new(c.X + math.cos(a) * r3 * 1.02, ny, c.Z + math.sin(a) * r3 * 1.02) * CFrame.Angles(0, -a, 0), "#f4f0e0", M.Fabric))
		end
		local tailPivot = CFrame.new(c.X + 1.0, ny, c.Z + r3 * 0.95)
		local tail = noShadow(B.part(m, Vector3.new(0.7, 2.6, 0.2), tailPivot * CFrame.new(0, -1.3, 0.1) * CFrame.Angles(0, 0, 0.15), "#d42a2a", M.Fabric))
		Anim.sway(tail, tailPivot, 0.18, 1.4, 0)
	end
	if stage >= 7 then
		for _, sx in { -1, 1 } do
			local sh = Vector3.new(c.X + sx * r2 * 0.85, ym + 0.6, c.Z)
			local pivot = CFrame.new(sh)
			local arm = noShadow(B.part(m, Vector3.new(0.28, 0.28, 4), CFrame.lookAt(sh, sh + Vector3.new(sx * 3, 1.6, 0)) * CFrame.new(0, 0, -2), "#5a3a1a", M.Wood))
			local twig = noShadow(B.part(m, Vector3.new(0.2, 0.2, 1.2), CFrame.lookAt(sh + Vector3.new(sx * 3, 1.6, 0), sh + Vector3.new(sx * 3.4, 2.8, 0)) * CFrame.new(0, 0, -0.5), "#5a3a1a", M.Wood))
			if sx > 0 then
				-- o braço direito acena
				for _, p in { arm, twig } do
					Anim.rock(p, pivot, 0.25, 1.1, 0)
				end
			end
		end
	end
	if stage >= 8 then
		for k = 0, 2 do
			local yy = ym + 1.2 - k * 1.1
			local zz = math.sqrt(math.max(0, r2 * r2 - (yy - ym) ^ 2)) * 0.98
			noShadow(B.ball(m, 0.55, c.X, yy, c.Z + zz, "#2a2a2a", M.SmoothPlastic))
		end
	end
	if stage >= 9 then
		local hy = yh + r3 * 0.8
		noShadow(B.part(m, Vector3.new(0.3, 4.2, 4.2), CFrame.new(c.X, hy, c.Z) * CFrame.Angles(0, 0, math.pi / 2), "#1e2a1a", M.Fabric, Enum.PartType.Cylinder))
		B.part(m, Vector3.new(2.6, 2.8, 2.8), CFrame.new(c.X, hy + 1.4, c.Z) * CFrame.Angles(0, 0, math.pi / 2), "#2a3a22", M.Fabric, Enum.PartType.Cylinder)
		noShadow(B.part(m, Vector3.new(0.5, 2.86, 2.86), CFrame.new(c.X, hy + 0.5, c.Z) * CFrame.Angles(0, 0, math.pi / 2), "#b8202a", M.Fabric, Enum.PartType.Cylinder))
		local star = noShadow(B.part(m, Vector3.new(0.9, 0.9, 0.2), CFrame.new(c.X, hy + 1.4, c.Z + 1.45) * CFrame.Angles(0, 0, math.pi / 4), "#ffd75a", M.Neon))
		Anim.spin(star, 1.5)
	end
	if stage >= 10 then
		-- cordão de luzinhas em espiral, piscando
		local cols = { "#ff4a4a", "#ffd84a", "#4ad96a", "#4aa8ff", "#ff7ae0" }
		local n = 30
		for k = 0, n - 1 do
			local u = k / n
			local y = yb - r1 * 0.3 + u * (yh - yb + r1 * 0.3)
			local rr = if y < ym - r2 * 0.5 then r1 elseif y < yh - r3 * 0.6 then r2 else r3
			local ry = if rr == r1 then yb elseif rr == r2 then ym else yh
			local dy = math.clamp(y - ry, -rr * 0.95, rr * 0.95)
			local rad = math.sqrt(rr * rr - dy * dy) + 0.15
			local a = u * math.pi * 5
			local pos = Vector3.new(c.X + math.cos(a) * rad, y, c.Z + math.sin(a) * rad)
			local bulb = noShadow(B.ball(m, 0.35, pos.X, pos.Y, pos.Z, cols[(k % #cols) + 1], M.Neon))
			local base = CFrame.new(pos)
			local out = (pos - Vector3.new(c.X, y, c.Z)).Unit
			Anim.add(bulb, function(t)
				local on = math.floor(t * 3 + k) % 3 ~= 0
				return if on then base else base - out * 0.5
			end)
		end
	end
	if stage < 10 then
		-- escada de madeira encostada e trenó com bolas de neve
		local lx = c.X - 5.2
		for _, dz in { -0.6, 0.6 } do
			noShadow(B.part(m, Vector3.new(0.2, 9, 0.2), CFrame.new(lx, y0 + 4.2, c.Z + dz) * CFrame.Angles(0, 0, -0.25), "#7a5a2a", M.Wood))
		end
		for k = 1, 7 do
			local yy = y0 + k * 1.1
			noShadow(B.part(m, Vector3.new(0.15, 0.15, 1.3), CFrame.new(lx + (yy - y0 - 4.2) * 0.255, yy, c.Z), "#7a5a2a", M.Wood))
		end
		local sx, sz = c.X + 6, c.Z + 4
		B.box(m, 2.2, 0.3, 3.4, sx, 0.75, sz, "#a8402a", M.WoodPlanks)
		for _, dx in { -1, 1 } do
			noShadow(B.part(m, Vector3.new(0.15, 0.15, 3.8), CFrame.new(sx + dx * 0.9, 0.62, sz), "#c8a040", M.Metal))
		end
		for k = 0, 4 do
			noShadow(B.ball(m, 0.9, sx - 0.5 + (k % 2), 1.5 + math.floor(k / 2) * 0.6, sz - 1 + (k % 3) * 0.8, "#f6f9ff", M.Snow))
		end
	end
	-- duas crianças trocando bolas de neve
	local k1 = Vector3.new(c.X - 7, 0.8, c.Z + 6)
	local k2 = Vector3.new(c.X + 2, 0.8, c.Z + 7.5)
	B.soldier(m, CFrame.lookAt(k1, Vector3.new(k2.X, k1.Y, k2.Z)), "#3a6ab8")
	B.soldier(m, CFrame.lookAt(k2, Vector3.new(k1.X, k2.Y, k1.Z)), "#b83a5a")
	local sb = noShadow(B.ball(m, 0.5, k1.X, 2.5, k1.Z, "#ffffff", M.Snow))
	Anim.add(sb, function(t)
		local u = (t % 2.4) / 1.2
		local from, to = k1, k2
		if u > 1 then
			from, to, u = k2, k1, u - 1
		end
		local p = from:Lerp(to, u)
		return CFrame.new(p.X, 2.5 + math.sin(u * math.pi) * 2.2, p.Z)
	end)
	B.lamp(m, c.X - 10, c.Z - 7)
	B.lamp(m, c.X + 10, c.Z - 7)
	sign(m, Vector3.new(c.X, yh + 6, c.Z), string.format("⛄ Boneco de Neve %d/10", stage), "#2a5a9a", function()
		if P.onTap then
			P.onTap()
		end
	end)
	m.Parent = parent
	return m
end

function P.update(parent: Instance?, hq: number?, stage: number?)
	local show = parent ~= nil and (hq or 0) >= P.HQ and G.xmasOn()
	local k = stage or 0
	if show and model and k ~= shown then
		model:Destroy()
		model = nil
	end
	if show and not model then
		model = build(parent :: Instance, k)
		shown = k
	elseif not show and model then
		model:Destroy()
		model = nil
	end
end

return P
