-- 7x Kingdom — eventos especiais no mapa-múndi: as caixas da Chuva de Suprimentos descendo de paraquedas
-- (balançando, com o sinalizador aceso ao pousar), o jipe da patrulha indo buscar e o Dirigível Colosso
-- rodeando entre a sua base e a Capital, com as hélices girando (Anim.path no ritmo do relógio do servidor).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local G = require(Shared:WaitForChild("Game"))
local B = require(script.Parent:WaitForChild("Build3D"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Fireworks = require(script.Parent:WaitForChild("Fireworks"))
local M = Enum.Material
local E = G.EvData

local Ev = {}
local ZEP_Y = 58 -- altura do dirigível
local ZEP_SPEED = 6 -- studs por segundo
local FALL_H = 46 -- altura de onde a caixa começa a cair

-- ---------- Dirigível Colosso (frente para -Z; pivô no centro do casco) ----------
-- props: hélices que o chamador anima
function Ev.buildZeppelin(m: Model): { BasePart }
	local root = B.root(m)
	local hull, hullDark, red, cream = "#c9c2ae", "#9d977f", "#b3261e", "#efe6cc"
	local along = CFrame.Angles(0, math.pi / 2, 0) -- cilindro deitado ao longo de Z
	-- casco em cápsula: cilindro longo com bolas nas pontas (afunila na cauda)
	B.cylH(m, 14, 34, CFrame.new(0, 0, 0) * along, hull, M.Fabric)
	B.ball(m, 14, 0, 0, -17, hull, M.Fabric)
	B.ball(m, 6, 0, 0, -21.8, red, M.SmoothPlastic)
	B.ball(m, 14, 0, 0, 17, hull, M.Fabric)
	B.ball(m, 10.5, 0, 0, 21.5, hullDark, M.Fabric)
	B.ball(m, 6.5, 0, 0, 25, hullDark, M.Fabric)
	-- faixas vermelhas e creme no casco
	for _, z in { -11, 11 } do
		B.cylH(m, 14.4, 1.6, CFrame.new(0, 0, z) * along, red, M.SmoothPlastic)
	end
	B.cylH(m, 14.3, 0.6, CFrame.new(0, 0, -12.3) * along, cream, M.SmoothPlastic)
	B.cylH(m, 14.3, 0.6, CFrame.new(0, 0, 12.3) * along, cream, M.SmoothPlastic)
	-- lemes em cruz, listrados
	B.part(m, Vector3.new(0.6, 7, 7), CFrame.new(0, 6.5, 25), red, M.SmoothPlastic)
	B.part(m, Vector3.new(0.6, 6, 7), CFrame.new(0, -6, 25), red, M.SmoothPlastic)
	B.part(m, Vector3.new(7, 0.6, 7), CFrame.new(6.5, 0, 25), red, M.SmoothPlastic)
	B.part(m, Vector3.new(7, 0.6, 7), CFrame.new(-6.5, 0, 25), red, M.SmoothPlastic)
	B.part(m, Vector3.new(0.7, 2.2, 7.2), CFrame.new(0, 8.6, 25), cream, M.SmoothPlastic)
	B.part(m, Vector3.new(2.2, 0.7, 7.2), CFrame.new(8.6, 0, 25), cream, M.SmoothPlastic)
	B.part(m, Vector3.new(2.2, 0.7, 7.2), CFrame.new(-8.6, 0, 25), cream, M.SmoothPlastic)
	-- gôndola com janelas acesas e o farol embaixo
	B.part(m, Vector3.new(4, 2.8, 12), CFrame.new(0, -8.4, -3), "#4a4636", M.Metal)
	B.part(m, Vector3.new(3.4, 0.8, 11), CFrame.new(0, -6.8, -3), "#3a3628", M.Metal)
	local win = B.part(m, Vector3.new(4.15, 0.7, 9), CFrame.new(0, -8.1, -3.4), "#ffd86a", M.Neon)
	win.CastShadow = false
	B.wedge(m, Vector3.new(4, 2.8, 2.4), CFrame.new(0, -8.4, -10.2) * CFrame.Angles(0, math.pi, 0), "#4a4636", M.Metal)
	local lamp = B.part(m, Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, -10, -7), "#fff6c8", M.Neon, Enum.PartType.Ball)
	lamp.CastShadow = false
	-- dois motores com hélice
	local props = {}
	for _, sx in { -1, 1 } do
		B.part(m, Vector3.new(0.5, 3.2, 0.5), CFrame.new(sx * 5.4, -5.6, 6) * CFrame.Angles(0, 0, sx * 0.5), "#3a3628", M.Metal)
		B.cylH(m, 2.4, 4, CFrame.new(sx * 6.6, -7, 6) * along, "#5a5444", M.Metal)
		local hub = B.part(m, Vector3.new(0.9, 0.9, 0.9), CFrame.new(sx * 6.6, -7, 8.3), "#2a2a2a", M.Metal, Enum.PartType.Ball)
		hub.CastShadow = false
		for k = 0, 1 do
			local blade = B.part(m, Vector3.new(0.4, 5.2, 0.25), CFrame.new(sx * 6.6, -7, 8.5) * CFrame.Angles(0, 0, k * math.pi / 2), "#2e2a22", M.Wood)
			blade.CastShadow = false
			table.insert(props, blade)
		end
	end
	root.CFrame = CFrame.new(0, 0, 0)
	m.PrimaryPart = root
	return props
end

-- ---------- caixa de suprimentos com paraquedas ----------
local TIER_WOOD = { "#a06a35", "#9aa3ab", "#d9a520" }
local TIER_CANOPY = { "#e8e1cf", "#cfd8e0", "#f2c94c" }
local function crateParts(m: Model, p: Vector3, tier: number): ({ BasePart }, { BasePart })
	local wood = TIER_WOOD[tier] or TIER_WOOD[1]
	local crate = {}
	local chute = {}
	table.insert(crate, B.part(m, Vector3.new(3.2, 3.2, 3.2), CFrame.new(p + Vector3.new(0, 1.6, 0)), wood, tier == 1 and M.WoodPlanks or M.Metal))
	for _, a in { 0, math.pi / 2 } do
		local strap = B.part(m, Vector3.new(3.3, 3.3, 0.5), CFrame.new(p + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, a, 0), tier == 3 and "#7a4a1a" or "#3a3428", M.Fabric)
		strap.CastShadow = false
		table.insert(crate, strap)
	end
	-- sinalizador no topo (acende na cor da caixa)
	local flare = B.part(m, Vector3.new(0.8, 0.8, 0.8), CFrame.new(p + Vector3.new(0, 3.6, 0)), E.RAIN_TIERS[tier] and E.RAIN_TIERS[tier].col or "#ffffff", M.Neon, Enum.PartType.Ball)
	flare.CastShadow = false
	table.insert(crate, flare)
	-- paraquedas: dois discos empilhados (cúpula) e quatro cordas
	local c1 = TIER_CANOPY[tier] or TIER_CANOPY[1]
	table.insert(chute, B.cylH(m, 10, 1, CFrame.new(p + Vector3.new(0, 10, 0)) * CFrame.Angles(0, 0, math.pi / 2), c1, M.Fabric))
	table.insert(chute, B.cylH(m, 6.5, 1.2, CFrame.new(p + Vector3.new(0, 11, 0)) * CFrame.Angles(0, 0, math.pi / 2), "#d9343a", M.Fabric))
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		local top = p + Vector3.new(math.cos(a) * 4.6, 9.6, math.sin(a) * 4.6)
		local bot = p + Vector3.new(math.cos(a) * 1.4, 3.2, math.sin(a) * 1.4)
		local len = (top - bot).Magnitude
		local rope = B.part(m, Vector3.new(0.12, 0.12, len), CFrame.lookAt((top + bot) / 2, top), "#5a5040", M.Fabric)
		rope.CastShadow = false
		table.insert(chute, rope)
	end
	return crate, chute
end

function Ev.init(World: any, folder: Instance)
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local crates: { [number]: { key: string, model: Model, gui: BillboardGui? } } = {}
	local zep: { key: string, model: Model, gui: BillboardGui?, center: BasePart? }? = nil
	local zepWasDown: number? = nil

	local function label(adornee: BasePart, text: string, color: string, up: number): BillboardGui
		local b = Instance.new("BillboardGui")
		b.Adornee = adornee
		b.Size = UDim2.fromOffset(200, 24)
		b.StudsOffsetWorldSpace = Vector3.new(0, up, 0)
		b.LightInfluence = 0
		b.MaxDistance = 700
		b.ResetOnSpawn = false
		local l = Instance.new("TextLabel")
		l.Name = "Texto"
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundColor3 = Color3.fromHex("#1d2117")
		l.BackgroundTransparency = 0.3
		l.Text = text
		l.TextColor3 = Color3.fromHex(color)
		l.Font = Enum.Font.BuilderSansBold
		l.TextSize = 13
		l.Parent = b
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0, 6)
		cr.Parent = l
		b.Parent = gui
		if World.trackLabel then
			World.trackLabel(b)
		end
		return b
	end
	local function drop(v)
		if v.gui then
			v.gui:Destroy()
		end
		v.model:Destroy()
	end

	-- uma caixa: cai de paraquedas (relógio do servidor), pousa, o paraquedas murcha ao lado
	local function crateView(s, c)
		local tier = E.RAIN_TIERS[c.tier] or E.RAIN_TIERS[1]
		local m = Instance.new("Model")
		m.Name = "CaixaSuprimentos"
		m:SetAttribute("Tap", "srain")
		local p = World.tilePos(c.x, c.y)
		local crate, chute = crateParts(m, p, tier.id)
		local landClock = os.clock() + ((c.at or 0) + E.RAIN_FALL - G.now())
		local ph = math.random() * 6
		local function dropY(t: number): number
			local left = landClock - t
			if left <= 0 then
				return 0
			end
			return FALL_H * math.clamp(left / E.RAIN_FALL, 0, 1)
		end
		for _, part in crate do
			local base = part.CFrame
			Anim.add(part, function(t: number)
				local y = dropY(t)
				local sway = y > 0 and math.sin(t * 1.6 + ph) * 0.12 or 0
				return CFrame.new(p + Vector3.new(0, y, 0)) * CFrame.Angles(sway, 0, sway * 0.6) * CFrame.new(-p) * base
			end)
		end
		for _, part in chute do
			local base = part.CFrame
			Anim.add(part, function(t: number)
				local y = dropY(t)
				if y > 0 then
					local sway = math.sin(t * 1.6 + ph) * 0.12
					return CFrame.new(p + Vector3.new(0, y, 0)) * CFrame.Angles(sway, 0, sway * 0.6) * CFrame.new(-p) * base
				end
				-- pousou: o paraquedas deita no chão ao lado da caixa
				local f = math.clamp((t - landClock) / 1.2, 0, 1)
				local flat = CFrame.new(p + Vector3.new(5 * f, -8.6 * f, 0)) * CFrame.Angles(0, 0, -1.2 * f) * CFrame.new(-p)
				return flat * base
			end)
		end
		-- facho de luz nas caixas de ouro
		if tier.id >= 3 then
			local beam = B.part(m, Vector3.new(60, 1.4, 1.4), CFrame.new(p + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.pi / 2), tier.col, M.Neon, Enum.PartType.Cylinder)
			beam.Transparency = 0.65
			beam.CastShadow = false
			beam.CanQuery = false
		end
		local text = tier.ic .. " " .. tier.name
		if c.go then
			-- o jipe da patrulha sai da base e chega na hora certa
			local now = G.now()
			local left = math.max(1, c.go.arrive - now)
			local total = math.max(1, c.go.arrive - c.go.start)
			local h = World.tilePos(s.world.home.x, s.world.home.y)
			local from = h:Lerp(p, math.clamp(1 - left / total, 0, 1))
			local to = p + (h - p).Unit * 4
			local j = B.truck(m, "#5e6b45")
			Anim.once(j, { Vector3.new(from.X, 0, from.Z), Vector3.new(to.X, 0, to.Z) }, math.max(0.5, (to - from).Magnitude / left), 0)
			text ..= " · 🚙 a caminho"
		end
		m.Parent = folder
		return { key = c.id .. ":" .. (c.go and "g" or "w"), model = m, gui = label(crate[1], text, tier.col, 5) }
	end

	-- caminho do dirigível: uma oval que passa pela sua base e pela Capital
	function Ev.zepPath(s): { Vector3 }
		local mid = Data.MAP / 2
		local cap = World.tilePos(mid, mid)
		local home = World.tilePos(s.world.home.x, s.world.home.y)
		local axis = Vector3.new(home.X - cap.X, 0, home.Z - cap.Z)
		local dist = axis.Magnitude
		local u = dist > 1 and axis.Unit or Vector3.new(1, 0, 0)
		local v = Vector3.new(-u.Z, 0, u.X)
		local center = (cap + home) / 2
		local a = dist / 2 + 90
		local b = math.max(90, math.min(160, a * 0.45))
		local pts = {}
		for i = 0, 15 do
			local ang = i / 16 * math.pi * 2
			local q = center + u * math.cos(ang) * a + v * math.sin(ang) * b
			table.insert(pts, Vector3.new(q.X, 0, q.Z))
		end
		return pts
	end
	local function pathLen(pts: { Vector3 }): number
		local len = 0
		for i, q in pts do
			len += (pts[i % #pts + 1] - q).Magnitude
		end
		return len
	end
	-- onde o dirigível está agora (para a câmera ir até ele)
	function Ev.zepPos(s): Vector3?
		if not G.zepOn() then
			return nil
		end
		local pts = Ev.zepPath(s)
		local _, _, start = E.zepWin(G.now())
		local d = ((G.now() - start) * ZEP_SPEED) % pathLen(pts)
		for i, q in pts do
			local nx = pts[i % #pts + 1]
			local seg = (nx - q).Magnitude
			if d <= seg then
				local p = q:Lerp(nx, d / math.max(0.1, seg))
				return Vector3.new(p.X, ZEP_Y, p.Z)
			end
			d -= seg
		end
		return Vector3.new(pts[1].X, ZEP_Y, pts[1].Z)
	end

	local function zepView(s)
		local m = Instance.new("Model")
		m.Name = "DirigivelColosso"
		m:SetAttribute("Tap", "zep")
		local props = Ev.buildZeppelin(m)
		-- hélices giram presas ao casco (o casco anda pelo Anim.path)
		for _, blade in props do
			local off = m:GetPivot():ToObjectSpace(blade.CFrame)
			local axisPt = CFrame.new(off.Position)
			local rel = axisPt:ToObjectSpace(off)
			Anim.add(blade, function(t: number)
				return m:GetPivot() * axisPt * CFrame.Angles(0, 0, t * 14) * rel
			end)
		end
		local pts = Ev.zepPath(s)
		local _, _, start = E.zepWin(G.now())
		Anim.path(m, pts, ZEP_SPEED, ZEP_Y, (G.now() - start) * ZEP_SPEED)
		local p0 = Ev.zepPos(s)
		if p0 then
			m:PivotTo(CFrame.new(p0))
		end
		m.Parent = folder
		local hp = math.max(1, G.zepHp(s))
		local left = math.max(0, 1 - G.zepTotal(s) / hp)
		local b = label(m.PrimaryPart :: BasePart, string.format("🎈 Dirigível Colosso · %d%%", math.floor(left * 100 + 0.5)), "#ff8a7a", 14)
		return { key = "", model = m, gui = b }
	end

	function Ev.update(s)
		-- caixas da chuva
		local d = type(s.rain) == "table" and s.rain or nil
		local seen = {}
		for _, c in (d and d.list or {}) do
			seen[c.id] = true
			local v = crates[c.id]
			local key = c.id .. ":" .. (c.go and "g" or "w")
			if v and v.key ~= key then
				drop(v)
				v = nil
			end
			if not v then
				crates[c.id] = crateView(s, c)
			end
		end
		for id, v in crates do
			if not seen[id] then
				drop(v)
				crates[id] = nil
			end
		end
		-- dirigível: no céu durante a passagem, até cair
		local show = G.castle(s) >= E.ZEP_HQ and G.zepOn() and not G.zepDown(s)
		local w = E.zepWin(G.now())
		if G.zepOn() and G.zepDown(s) and zep and zepWasDown ~= w then
			-- caiu agora: estouro de fogos onde ele estava
			zepWasDown = w
			local p = zep.model:GetPivot().Position
			for i = 0, 4 do
				Fireworks.rocket(folder, p + Vector3.new(0, -30, 0), p + Vector3.new((i - 2) * 12, 6 + (i % 2) * 8, 0), nil, 16, i * 0.25)
			end
		end
		if not show then
			if zep then
				drop(zep)
				zep = nil
			end
		elseif not zep then
			zep = zepView(s)
		elseif zep.gui then
			local hp = math.max(1, G.zepHp(s))
			local left = math.max(0, 1 - G.zepTotal(s) / hp)
			local l = zep.gui:FindFirstChild("Texto") :: TextLabel?
			if l then
				l.Text = string.format("🎈 Dirigível Colosso · %d%%", math.floor(left * 100 + 0.5))
			end
		end
	end

	-- a caixa abriu: estouro na cor da caixa
	function Ev.crateFx(x: number, y: number, tier: number)
		local p = World.tilePos(x, y)
		local t = E.RAIN_TIERS[tier] or E.RAIN_TIERS[1]
		Fireworks.burst(folder, p + Vector3.new(0, 6, 0), t.col, 6 + tier * 2, 12)
	end
	-- tiro no dirigível: clarão no casco
	function Ev.zepHit(crit: boolean)
		if zep then
			local p = zep.model:GetPivot().Position
			Fireworks.burst(folder, p + Vector3.new((math.random() - 0.5) * 16, -2, (math.random() - 0.5) * 20), crit and "#ffd84a" or "#ff7a3a", crit and 9 or 5, crit and 14 or 8)
		end
	end
	function Ev.zepModel(): Model?
		return zep and zep.model or nil
	end

end

return Ev
