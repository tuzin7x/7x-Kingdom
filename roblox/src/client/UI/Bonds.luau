-- 7x Kingdom — Títulos de Guerra: cofre 3D do Banco Nacional, cartaz de época, os três títulos
-- e os títulos rendendo (compra e resgate são resolvidos no servidor).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local B = require(script.Parent.Parent:WaitForChild("Build3D"))

local M = {}
local GOLD = "#e2b33c"
local MET = Enum.Material.Metal

-- cofre: porta redonda aberta, pilhas de barras de ouro, moedas e a mesa com os títulos
local function vault(m: Model, full: number)
	B.box(m, 26, 0.4, 18, 0, -0.2, 0, "#5b5a55", Enum.Material.Slate)
	B.box(m, 26, 12, 0.6, 0, 0, -8.6, "#6e6d66", Enum.Material.Concrete)
	B.box(m, 0.6, 12, 18, -12.7, 0, 0, "#76756e", Enum.Material.Concrete)
	-- porta do cofre (aberta, virada para a câmera) com o volante de travas
	local door = CFrame.new(-8.5, 5, -4.5) * CFrame.Angles(0, math.rad(55), 0)
	B.part(m, Vector3.new(1.2, 9, 9), door * CFrame.Angles(0, 0, 0), "#8d9196", MET, Enum.PartType.Cylinder).CFrame = door * CFrame.Angles(0, math.pi / 2, 0)
	B.part(m, Vector3.new(1.4, 6.6, 6.6), door * CFrame.new(0, 0, 0.3) * CFrame.Angles(0, math.pi / 2, 0), "#6f7378", MET, Enum.PartType.Cylinder)
	for i = 0, 2 do
		B.part(m, Vector3.new(4.6, 0.3, 0.3), door * CFrame.new(0, 0, 1.1) * CFrame.Angles(0, 0, i * math.pi / 3), "#c9b26a", MET)
	end
	B.ball(m, 0.9, door.X, door.Y, door.Z, "#c9b26a", MET).CFrame = door * CFrame.new(0, 0, 1.2)
	-- moldura redonda na parede
	B.part(m, Vector3.new(0.8, 10, 10), CFrame.new(-4, 5, -8.2) * CFrame.Angles(0, math.pi / 2, 0), "#4e4f52", MET, Enum.PartType.Cylinder)
	B.part(m, Vector3.new(0.9, 8.4, 8.4), CFrame.new(-4, 5, -8.1) * CFrame.Angles(0, math.pi / 2, 0), "#2a2a2a", Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	-- pilhas de barras de ouro (mais barras com mais Ouro aplicado)
	local n = 0
	for layer = 0, 3 do
		for row = 0, 3 - layer do
			for col = 0, 1 do
				n += 1
				if n <= full then
					local x = 2 + row * 1.9 + layer * 0.95
					local z = -3.5 + col * 1.1
					B.box(m, 1.7, 0.6, 0.9, x, layer * 0.62, z, GOLD, MET)
				end
			end
		end
	end
	-- moedas espalhadas
	for i = 0, 7 do
		local a = i * 0.9
		B.cyl(m, 0.8, 0.16 + (i % 3) * 0.16, 3 + math.cos(a) * 2.6, 0, 1.4 + math.sin(a) * 1.3, "#f0c64a", MET)
	end
	-- mesa com os títulos carimbados
	B.box(m, 6, 2.6, 3.2, 7.5, 0, 3.6, "#6b4a2a", Enum.Material.Wood)
	for i = 0, 2 do
		local paper = B.box(m, 1.8, 0.06, 2.4, 5.8 + i * 1.7, 2.6 + i * 0.03, 3.5, "#efe5c8", Enum.Material.SmoothPlastic, (i - 1) * 0.12)
		paper.CastShadow = false
		B.box(m, 0.7, 0.07, 0.7, 5.8 + i * 1.7, 2.63 + i * 0.03, 3.1, i == 1 and "#3d5a80" or "#8a1f1f", Enum.Material.SmoothPlastic)
	end
	B.lamp(m, 11, -6)
end

local function fmtLeft(sec: number): string
	if sec <= 0 then
		return "vencido"
	end
	return U.fmtTime(sec)
end

function M.panel(c, s, st)
	if G.castle(s) < Data.BOND_HQ then
		K.label(c, "<b>📜 Títulos de Guerra</b>", 20, { Font = K.HEAD, TextColor3 = K.C.gold })
		K.label(c, "🔒 Abre no QG nível " .. Data.BOND_HQ .. ", junto com o Banco Nacional.", 17, { Font = K.BOLD, TextColor3 = K.C.gold })
		return
	end
	local bk = G.bondBook(s)
	local cap = Data.bondCap(G.castle(s))
	local inv = G.bondInvested(s)
	local room = G.bondRoom(s)
	local gold = s.res.gold or 0
	local maxAmt = math.max(0, math.min(room, gold))
	st.amt = st.amt or math.min(math.max(Data.BOND_MIN, math.floor(maxAmt / 2 / 100) * 100), math.max(Data.BOND_MIN, maxAmt))
	if st.amt > maxAmt and maxAmt >= Data.BOND_MIN then
		st.amt = maxAmt
	end
	local body = K.row(c, 12)
	-- cofre 3D
	local pv = K.frame(body, { Size = UDim2.fromOffset(300, 200), BackgroundTransparency = 1 })
	local full = math.clamp(math.ceil(inv / math.max(1, cap) * 20), inv > 0 and 2 or 0, 20)
	local vp = Panels.viewport3D(pv, "bonds:" .. full, function(m)
		vault(m, full)
	end, Vector3.new(2, 2.2, 0), 21, true, { "#3a3a36", "#6a645a" })
	if vp then
		vp.Size = UDim2.fromScale(1, 1)
	end
	-- cartaz de época (faixas, título grande, carimbo)
	local side = K.auto(body, 6, { Size = UDim2.new(1, -316, 0, 0) })
	local poster = K.new("Frame", { Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = Color3.fromHex("#efe5c8") }, side)
	K.corner(poster, 8)
	K.stroke(poster, Color3.fromHex("#8a1f1f"), 3, 0)
	for i, col in { "#8a1f1f", "#efe5c8", "#3d5a80" } do
		K.new("Frame", { Position = UDim2.new(0, 0, 0, 6 + (i - 1) * 6), Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0, BackgroundColor3 = Color3.fromHex(col) }, poster)
	end
	K.new("TextLabel", { Position = UDim2.fromOffset(12, 22), Size = UDim2.new(1, -110, 0, 40), BackgroundTransparency = 1, Text = "COMPRE TÍTULOS DE GUERRA", Font = K.HEAD, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromHex("#8a1f1f") }, poster)
	K.new("TextLabel", { Position = UDim2.fromOffset(12, 62), Size = UDim2.new(1, -110, 0, 28), BackgroundTransparency = 1, RichText = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Merriweather, TextSize = 13, TextColor3 = Color3.fromHex("#2a2418"),
		Text = "Aplique Ouro no Banco Nacional e resgate com juros." }, poster)
	local stamp = K.new("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.58, 0), Size = UDim2.fromOffset(84, 60), BackgroundTransparency = 1, Rotation = -12, Text = "📜\nVITÓRIA", Font = K.BOLD, TextSize = 14, TextColor3 = Color3.fromHex("#3d5a80") }, poster)
	K.stroke(stamp, Color3.fromHex("#3d5a80"), 2, 0.2)
	K.label(side, string.format("Aplicado: <b>%s</b> / %s 🪙 · Títulos: <b>%d/%d</b> · Já rendeu: <b>%s</b> 🪙", U.fmt(inv), U.fmt(cap), #bk.list, Data.BOND_SLOTS, U.fmt(bk.earned)), 14)
	local vip = G.vipLevel(s)
	if vip > 0 then
		K.label(side, string.format("👑 VIP %d: <b>+%d%%</b> nos juros", vip, math.floor(Data.BOND_VIP * vip * 100 + 0.5)), 13, { TextColor3 = K.C.gold })
	end
	K.bar(side, inv / math.max(1, cap), K.hex(GOLD), 10)
	-- valor a aplicar
	local ar = K.row(c, 8)
	K.label(ar, "Valor: <b>" .. U.fmt(st.amt) .. "</b> 🪙", 16, { Size = UDim2.fromOffset(150, 36), AutomaticSize = Enum.AutomaticSize.None })
	for _, ch in { { "−", -1000 }, { "+", 1000 } } do
		K.tag("btn:bondAmt" .. (ch[2] > 0 and "Up" or "Down"), K.button(ar, ch[1], "ghost", function()
			st.amt = math.clamp(st.amt + ch[2], Data.BOND_MIN, math.max(Data.BOND_MIN, maxAmt))
			Panels.refresh()
		end, { Size = UDim2.fromOffset(44, 36), AutomaticSize = Enum.AutomaticSize.None }))
	end
	for _, q in { { "Mín", Data.BOND_MIN }, { "Metade", math.floor(maxAmt / 2) }, { "Máx", maxAmt } } do
		K.button(ar, q[1], "ghost", function()
			st.amt = math.max(Data.BOND_MIN, q[2])
			Panels.refresh()
		end, { Size = UDim2.fromOffset(104, 36), AutomaticSize = Enum.AutomaticSize.None })
	end
	-- os três títulos
	local cards = K.row(c, 10)
	local full3 = #bk.list >= Data.BOND_SLOTS
	for i, b in Data.BONDS do
		local rate = G.bondRate(s, b.id)
		local cd = K.new("Frame", { LayoutOrder = i, Size = UDim2.new(1 / 3, -7, 0, 120), BackgroundColor3 = K.hex(b.color) }, cards)
		K.corner(cd, 10)
		K.stroke(cd, K.C.gold, i == 3 and 3 or 1, i == 3 and 0 or 0.5)
		K.pad(cd, 8)
		K.list(cd, 3)
		K.label(cd, "<b>" .. b.name .. "</b>", 15, { TextColor3 = K.C.paper })
		K.label(cd, string.format("Juros: <b>+%s%%</b> em %d dia(s)", (string.format("%.1f", rate * 100):gsub("%.0$", "")), b.days), 14, { TextColor3 = Color3.fromHex("#ffe9a0") })
		K.label(cd, "Resgata: <b>" .. U.fmt(st.amt + math.floor(st.amt * rate)) .. "</b> 🪙", 14, { TextColor3 = K.C.paper })
		local btn = K.button(cd, "Comprar", i == 3 and "gold" or "ghost", function()
			Panels.act("bondBuy", { kind = b.id, amt = st.amt })
		end, { Size = UDim2.new(1, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.None })
		K.tag("btn:bond-" .. b.id, btn)
		if full3 then
			K.disable(btn, Data.BOND_SLOTS .. " títulos ativos")
		elseif gold < math.max(Data.BOND_MIN, st.amt) then
			K.disable(btn, "Ouro insuficiente")
		elseif room < math.max(Data.BOND_MIN, st.amt) then
			K.disable(btn, "Limite do Banco")
		end
	end
	-- títulos rendendo
	if #bk.list > 0 then
		local now = G.now()
		local lc = K.card(c)
		local hr = K.row(lc, 8)
		K.h(hr, "Seus títulos", 17)
		if G.bondsReady(s) > 1 then
			K.button(hr, "Resgatar todos", "gold", function()
				Panels.act("bondCash", { id = 0 })
			end)
		end
		for _, x in bk.list do
			local b = Data.BOND_BY_ID[x.kind]
			local r = K.row(lc, 8)
			local left = x.done - now
			local frac = math.clamp((now - x.start) / math.max(1, x.done - x.start), 0, 1)
			local info = K.auto(r, 2, { Size = UDim2.new(1, -140, 0, 0) })
			K.label(info, string.format("📜 <b>%s</b> · %s → <b>%s</b> 🪙 · %s", b and b.name or x.kind, U.fmt(x.amt), U.fmt(G.bondPayout(x)), left > 0 and ("vence em " .. fmtLeft(left)) or "<font color=\"#b8f0a0\">vencido</font>"), 14)
			K.bar(info, frac, left > 0 and K.hex(GOLD) or Color3.fromHex("#7fc96a"), 8)
			local cb = K.button(r, left > 0 and "Rendendo" or "Resgatar", left > 0 and "ghost" or "gold", function()
				Panels.act("bondCash", { id = x.id })
			end, { Size = UDim2.fromOffset(124, 36), AutomaticSize = Enum.AutomaticSize.None })
			K.tag("btn:bondCash-" .. x.id, cb)
			if left > 0 then
				K.disable(cb)
			end
		end
	end
	local fact = Data.BOND_FACTS[G.dayNum() % #Data.BOND_FACTS + 1]
	K.label(c, "📰 " .. fact, 13, { TextColor3 = K.C.khaki, Font = Enum.Font.Merriweather })
	K.label(c, "Sem risco: o valor aplicado e os juros voltam inteiros no vencimento. Não dá para resgatar antes.", 12, { TextColor3 = K.C.dim })
end

return M
