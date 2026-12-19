-- 7x Kingdom — Defesa Antiaérea na interface: o painel (ondas de hoje, recorde, regras e prêmios), a
-- faixa do jogo em tela cheia (onda, tempo, munição, aviões derrubados e o botão de sair) e o
-- resultado que o servidor confirmou. A cena 3D e os tiros ficam em client/Flak.luau.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))
local Flak = require(script.Parent.Parent:WaitForChild("Flak"))

local M = {}
local last: any = nil -- resultado da última onda (para mostrar no painel)

function M.panel(c, s)
	local d = G.flakState(s)
	local left = G.flakLeft(s)
	-- cartaz: céu ao entardecer, bombardeiros e as nuvens pretas da artilharia
	local art = K.frame(c, { Size = UDim2.new(1, 0, 0, 150), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true })
	K.corner(art, 12)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#3a4f6e"), Color3.fromHex("#d9905a")) }, art)
	for i, p in { { 0.36, 0.45 }, { 0.55, 0.26 }, { 0.72, 0.48 }, { 0.86, 0.22 } } do
		local pl = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Text = "✈️", TextSize = 30, Rotation = 0 }, art)
		K.tween(pl, 6 + i, { Position = UDim2.fromScale(p[1] + 0.08, p[2]) })
	end
	for _, p in { { 0.45, 0.4 }, { 0.62, 0.22 }, { 0.8, 0.42 } } do
		local b = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = Color3.fromHex("#22201e"), BackgroundTransparency = 0.25 }, art)
		K.round(b)
	end
	K.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromHex("#3d4a2c"), BorderSizePixel = 0 }, art)
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.fromOffset(60, 50), BackgroundTransparency = 1, Text = "💥", TextSize = 40 }, art)
	K.new("TextLabel", { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 30), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 26, TextColor3 = Color3.fromHex("#fff3c4"), TextXAlignment = Enum.TextXAlignment.Left, Text = "DEFESA ANTIAÉREA" }, art)
	-- resultado da última onda
	if last then
		local r = K.card(c, Color3.fromHex(last.kills >= Data.FLAK_PLANES and "#4a3c18" or "#26301e"))
		K.stroke(r, K.C.gold, 1.5, 0.2)
		K.label(r, string.format("<b>✈️ Onda %d: %d de %d bombardeiros derrubados</b> com %d tiros", last.w or 1, last.kills, Data.FLAK_PLANES, last.shots or 0), 16, { TextColor3 = K.C.gold })
		local parts = {}
		if last.rew and last.rew.gold then
			table.insert(parts, "+" .. U.fmt(last.rew.gold) .. " 🪙")
		end
		if last.rew and last.rew.gems then
			table.insert(parts, "+" .. last.rew.gems .. " 💎 (todos derrubados!)")
		end
		K.label(r, #parts > 0 and table.concat(parts, "  ·  ") or "Nenhum avião derrubado. Mire um pouco à frente deles!", 14, { TextColor3 = K.C.paper })
	end
	local info = K.card(c, Color3.fromHex("#1d2117"))
	K.label(info, string.format("<b>Ondas hoje:</b> %d de %d  ·  <b>Recorde:</b> %d/%d  ·  total derrubado: %s", left, Data.FLAK_WAVES, d.best or 0, Data.FLAK_PLANES, U.fmt(s.stats.flak or 0)), 15)
	K.label(info, string.format("Em cada onda, %d bombardeiros cruzam o céu em %d segundos. Toque no céu para atirar: a granada leva %s s para chegar e explode num raio de %d m, então mire <b>um pouco à frente</b> do avião. Você tem %d tiros, um a cada %s s.", Data.FLAK_PLANES, Data.FLAK_DUR, (string.gsub(tostring(Data.FLAK_FLIGHT), "%.", ",")), Data.FLAK_R, Data.FLAK_AMMO, (string.gsub(tostring(Data.FLAK_GAP), "%.", ","))), 13, { TextColor3 = K.C.dim })
	K.label(info, string.format("<b>Prêmios:</b> %s 🪙 por avião derrubado (cresce com o QG) e +%d 💎 se derrubar todos os %d.", U.fmt(Data.FLAK_GOLD * G.castle(s)), Data.FLAK_ALL_GEMS, Data.FLAK_PLANES), 13, { TextColor3 = K.C.khaki })
	local b = K.button(c, left > 0 and ("✈️  Começar a onda " .. (Data.FLAK_WAVES - left + 1)) or "Volte amanhã para novas ondas", left > 0 and "gold" or "ghost", function()
		M.start()
	end)
	K.tag("btn:flak-start", b)
	if left <= 0 or G.castle(s) < Data.FLAK_HQ then
		K.disable(b)
	else
		K.glow(b)
	end
end

function M.open()
	Panels.open("flak", "Defesa Antiaérea", M.panel)
end

-- faixa do jogo em tela cheia
local function overlay(onQuit: () -> ()): (ScreenGui, () -> ())
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local g = K.new("ScreenGui", { Name = "Antiaerea", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 7 }, gui) :: ScreenGui
	local bar = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(560, 64), BackgroundColor3 = Color3.fromHex("#1d2117"), BackgroundTransparency = 0.15 }, g)
	K.corner(bar, 12)
	K.stroke(bar, K.C.gold, 1.5, 0.3)
	local title = K.new("TextLabel", { Position = UDim2.fromOffset(14, 4), Size = UDim2.new(1, -28, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 20, TextColor3 = K.C.gold, TextXAlignment = Enum.TextXAlignment.Left, RichText = true, Text = "" }, bar)
	local track = K.new("Frame", { Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 10), BackgroundColor3 = Color3.fromHex("#0e1216") }, bar)
	K.corner(track, 5)
	local fill = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = K.C.gold }, track)
	K.corner(fill, 5)
	local stats = K.new("TextLabel", { Position = UDim2.fromOffset(14, 46), Size = UDim2.new(1, -28, 0, 16), BackgroundTransparency = 1, Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, bar)
	local hint = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(620, 36), BackgroundColor3 = Color3.fromHex("#1d2117"), BackgroundTransparency = 0.25, Font = K.BOLD, TextSize = 16, TextColor3 = Color3.fromHex("#fff3c4"), Text = "Toque no céu um pouco À FRENTE dos aviões!" }, g)
	K.corner(hint, 10)
	local quit = K.button(g, "✕ Sair", "ghost", onQuit, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(96, 40), BackgroundTransparency = 0.3 })
	K.tag("btn:flak-quit", quit)
	local conn = RunService.Heartbeat:Connect(function()
		local st = Flak.state
		local left = math.max(0, Data.FLAK_DUR - st.el)
		title.Text = string.format("✈️ Onda %d/%d  ·  %d s", st.w, Data.FLAK_WAVES, math.ceil(left))
		fill.Size = UDim2.fromScale(left / Data.FLAK_DUR, 1)
		stats.Text = string.format("🔸 Munição %d/%d     💥 Derrubados %d/%d", st.ammo, Data.FLAK_AMMO, st.kills, Data.FLAK_PLANES)
		if st.el > 6 and hint.Visible then
			hint.Visible = false
		end
	end)
	return g, function()
		conn:Disconnect()
		g:Destroy()
	end
end

local busy = false
function M.start()
	if busy then
		return
	end
	busy = true
	Panels.close()
	local ok, res = Net.act("flakStart", {})
	if not ok or type(res) ~= "table" then
		busy = false
		return
	end
	Hud.focus(true)
	local close: (() -> ())? = nil
	local _, cl = overlay(function()
		if Flak.stop then
			Flak.stop()
		end
	end)
	close = cl
	Flak.play(res, function(shots)
		if close then
			close()
		end
		task.spawn(function()
			local ok2, r = Net.act("flakEnd", { shots = shots })
			task.wait(1.3)
			Hud.focus(false)
			busy = false
			if ok2 and type(r) == "table" then
				last = { kills = r.kills, rew = r.rew, shots = r.shots, w = res.w }
			end
			M.open()
		end)
	end)
end

return M
