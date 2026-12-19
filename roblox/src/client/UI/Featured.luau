-- 7x Kingdom — Convocação Especial: faixa no topo do recrutamento com o comandante lendário da semana
-- em 3D (pedestal dourado e raios), chances, garantia e o resultado dos 10 recrutamentos.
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
local Figure = require(script.Parent.Parent:WaitForChild("Figure"))

local M = {}

local function pct(p: number): string
	local v = math.floor(p * 1000 + 0.5) / 10
	if v == math.floor(v) then
		return string.format("%d%%", math.floor(v))
	end
	return (string.gsub(string.format("%.1f%%", v), "%.", ","))
end

-- pedestal dourado com raios atrás do comandante
local function stage(m: Model, id: string)
	B.cyl(m, 5.2, 0.5, 0, 0, 0, "#8a6d1b", Enum.Material.Metal)
	B.cyl(m, 4.4, 0.4, 0, 0.5, 0, "#e9b949", Enum.Material.Metal)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local ray = B.part(m, Vector3.new(0.35, 9, 0.1), CFrame.new(0, 4.2, -2.4) * CFrame.Angles(0, 0, a) * CFrame.new(0, 4, 0), i % 2 == 0 and "#ffd76a" or "#f3b33a", Enum.Material.Neon)
		ray.Transparency = 0.35
		ray.CastShadow = false
	end
	local fig = Figure.build(m, id, Data.equippedSkins[id])
	if fig then
		fig:PivotTo(CFrame.new(0, 0.9, 0))
	end
end

local function results(c, list)
	local card = K.card(c, Color3.fromHex("#2a2418"))
	K.label(card, "<b>Resultado da convocação</b>", 15, { TextColor3 = K.C.gold })
	local grid = K.frame(card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	K.grid(grid, 86, 112, 6)
	for i, r in list do
		local h = Data.heroById(r.hero)
		local col = K.hex(Data.RARITY[h.rarity].color)
		local cell = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = K.C.olive2 }, grid)
		K.corner(cell, 8)
		K.stroke(cell, r.feat and K.C.gold or col, r.feat and 3 or 2, 0)
		local p = K.frame(cell, { Position = UDim2.fromOffset(11, 4), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1 })
		Portrait.make(p, h.id)
		K.new("TextLabel", { Position = UDim2.fromOffset(2, 70), Size = UDim2.new(1, -4, 0, 22), BackgroundTransparency = 1, Text = string.match(h.name, "(%S+)$") or h.name, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, Font = K.BOLD, TextColor3 = col }, cell)
		K.new("TextLabel", { Position = UDim2.fromOffset(2, 92), Size = UDim2.new(1, -4, 0, 16), BackgroundTransparency = 1, Text = r.dup and ("+" .. r.medals .. " 🎖") or "NOVO!", TextSize = 12, Font = K.BOLD, TextColor3 = r.dup and K.C.khaki or Color3.fromHex("#b8f0a0") }, cell)
	end
end

function M.banner(c, s, st)
	local id = G.featHero()
	local h = Data.heroById(id)
	local rar = Data.RARITY[h.rarity]
	local box = K.new("Frame", { Size = UDim2.new(1, 0, 0, 236), BackgroundColor3 = Color3.fromHex("#3a2a12") }, c)
	K.corner(box, 12)
	K.stroke(box, K.C.gold, 3, 0)
	K.new("UIGradient", { Rotation = 0, Color = ColorSequence.new(Color3.fromHex("#5a3f12"), Color3.fromHex("#1e1a12")) }, box)
	local pv = K.frame(box, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(250, 220), BackgroundTransparency = 1 })
	local vp = Panels.viewport3D(pv, "feat:" .. id .. ":" .. (Data.equippedSkins[id] or ""), function(m)
		stage(m, id)
	end, Vector3.new(0, 3.6, 0), 12.5, true, { "#7a5a1a", "#20180c" })
	if vp then
		vp.Size = UDim2.fromScale(1, 1)
	end
	local side = K.auto(box, 4, { Position = UDim2.fromOffset(272, 10), Size = UDim2.new(1, -284, 0, 0) })
	K.label(side, "🌟 CONVOCAÇÃO ESPECIAL", 14, { Font = K.BOLD, TextColor3 = K.C.gold })
	K.label(side, string.format('<font color="%s"><b>%s</b></font>', rar.color, h.name), 26, { Font = K.HEAD })
	K.label(side, string.format("%s · %s · %s", rar.name, Data.ERAS[h.era], h.role), 13, { TextColor3 = K.C.khaki })
	local wk = G.weekNum()
	local left = (wk + 1) * 604800 - 3 * 86400 - G.now()
	local pity = G.featPityLeft(s)
	local legend = Data.FEAT_ODDS[1].p
	K.label(side, string.format("Chance de lendário <b>%s</b> (este comandante: <b>%s</b>) · garantido em <b>%d</b> recrutamento(s) · troca em %s", pct(legend), pct(legend * Data.FEAT_SHARE), pity, U.fmtTime(left)), 13)
	K.bar(side, 1 - (pity - 1) / Data.FEAT_PITY, K.C.gold, 8)
	local br = K.row(side, 8)
	local function go(n: number)
		local ok, res = Net.act("featRecruit", { n = n })
		if ok and type(res) == "table" and res.list then
			st.featLast = res.list
			local best = nil
			for _, r in res.list do
				if not best or Data.heroById(r.hero).rarity > Data.heroById(best.hero).rarity or (r.feat and not best.feat) then
					best = r
				end
			end
			if best and (n == 1 or Data.heroById(best.hero).rarity >= 2) then
				Panels.reveal(best.hero, best.dup, best.medals)
			end
		end
		Panels.refresh()
	end
	local b1 = K.button(br, "1× 💎 " .. U.fmt(Data.FEAT_GEMS), "gem", function()
		go(1)
	end)
	local b10 = K.button(br, "10× 💎 " .. U.fmt(Data.FEAT_GEMS10), "gold", function()
		go(10)
	end)
	K.tag("btn:feat-1", b1)
	K.tag("btn:feat-10", b10)
	if s.gems < Data.FEAT_GEMS then
		K.disable(b1, "Diamantes insuficientes")
	end
	if s.gems < Data.FEAT_GEMS10 then
		K.disable(b10, "Diamantes insuficientes")
	end
	local odds = {}
	for _, o in Data.FEAT_ODDS do
		table.insert(odds, string.format('<font color="%s">%s %s</font>', Data.RARITY[o.rarity].color, Data.RARITY[o.rarity].name, pct(o.p)))
	end
	K.label(side, "Chances: " .. table.concat(odds, " · ") .. " · 10× sai pelo preço de 9", 12, { TextColor3 = K.C.dim })
	if st.featLast and #st.featLast > 1 then
		results(c, st.featLast)
	end
	K.label(c, "<b>Recrutamento comum</b>", 16, { TextColor3 = K.C.khaki })
end

Panels.hooks.featBanner = M.banner

return M
