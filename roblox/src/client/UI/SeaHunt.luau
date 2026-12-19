-- 7x Kingdom — Caça aos Submarinos na interface: o painel (caçadas de hoje, recorde, regras e prêmios),
-- a faixa do jogo em tela cheia (tiros, navios afundados, a frota inimiga e o botão de sair) e o fim da
-- caçada. A cena 3D fica em client/Sea.luau; cada tiro é um pedido ao servidor (seaFire).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local SD = require(Shared:WaitForChild("SeaData"))
local U = require(Shared:WaitForChild("Util"))
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))
local Sea = require(script.Parent.Parent:WaitForChild("Sea"))

local M = {}
local SHIP_IC = { cruiser = "🚢", destroyer = "⛴️", sub = "🛥️" }

local function fleetSize(): number
	return #SD.SEA_FLEET
end

function M.panel(c, s)
	local d = G.seaState(s)
	local left = G.seaLeft(s)
	-- cartaz: mar à noite, periscópio e a escolta
	local art = K.frame(c, { Size = UDim2.new(1, 0, 0, 150), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true })
	K.corner(art, 12)
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#22364c"), Color3.fromHex("#1d4f66")) }, art)
	for i = 0, 6 do
		local wv = K.new("Frame", { Position = UDim2.new(i / 7, 0, 0.62 + (i % 2) * 0.08, 0), Size = UDim2.new(0.1, 0, 0, 3), BackgroundColor3 = Color3.fromHex("#cfe6f2"), BackgroundTransparency = 0.5 }, art)
		K.corner(wv, 2)
		K.tween(wv, 3 + i % 3, { Position = UDim2.new(i / 7 + 0.04, 0, 0.62 + (i % 2) * 0.08, 0) })
	end
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.28, 0.66), Size = UDim2.fromOffset(70, 60), BackgroundTransparency = 1, Text = "🚢", TextSize = 50 }, art)
	local peri = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.74, 0.6), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Font = K.BOLD, Text = "┃", TextSize = 34, TextColor3 = Color3.fromHex("#2c3236") }, art)
	K.tween(peri, 4, { Position = UDim2.fromScale(0.68, 0.6) })
	K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.52, 0.34), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, Text = "💥", TextSize = 40 }, art)
	K.new("TextLabel", { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 30), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 26, TextColor3 = Color3.fromHex("#e6f4fb"), TextXAlignment = Enum.TextXAlignment.Left, Text = "CAÇA AOS SUBMARINOS" }, art)
	-- última caçada
	if d.state == "won" or d.state == "lost" then
		local won = d.state == "won"
		local r = K.card(c, Color3.fromHex(won and "#4a3c18" or "#1e2a30"))
		K.stroke(r, K.C.gold, 1.5, 0.2)
		K.label(r, won and string.format("<b>🌊 Última caçada: frota inteira afundada com %d tiros!</b>", d.shots) or string.format("<b>🌊 Última caçada: %d de %d navios afundados</b>", d.sunk, fleetSize()), 16, { TextColor3 = K.C.gold })
	end
	local info = K.card(c, Color3.fromHex("#1d2117"))
	K.label(info, string.format("<b>Caçadas hoje:</b> %d de %d  ·  <b>Recorde:</b> %d/%d navios  ·  total afundado: %s", left, SD.SEA_DAY, d.best or 0, fleetSize(), U.fmt(s.stats.seaSunk or 0)), 15)
	K.label(info, SD.SEA_TEXT, 13, { TextColor3 = K.C.dim })
	local names = {}
	for _, sh in SD.SEA_FLEET do
		table.insert(names, sh.name .. " (" .. sh.len .. ")")
	end
	K.label(info, string.format("Frota escondida: %s. Os navios não encostam um no outro. Você tem <b>%d tiros</b>; um tiro que acerta mostra fogo, e quando todas as casas de um navio são atingidas ele afunda.", table.concat(names, ", "), SD.SEA_SHOTS), 13, { TextColor3 = K.C.dim })
	K.label(info, string.format("<b>Prêmios:</b> %s 🪙 por acerto (cresce com o QG), +%d 💎 por navio afundado e +%d 💎 se afundar a frota inteira.", U.fmt(SD.SEA_GOLD * G.castle(s)), SD.SEA_SINK_GEMS, SD.SEA_WIN_GEMS), 13, { TextColor3 = K.C.khaki })
	local playing = d.state == "play"
	local can = playing or left > 0
	local b = K.button(c, playing and "🌊  Continuar a caçada" or (left > 0 and ("🌊  Começar a caçada " .. (SD.SEA_DAY - left + 1)) or "Volte amanhã para novas caçadas"), can and "gold" or "ghost", function()
		M.start()
	end)
	K.tag("btn:sea-start", b)
	if not can or G.castle(s) < SD.SEA_HQ then
		K.disable(b)
	else
		K.glow(b)
	end
end

function M.open()
	Panels.open("sea", "Caça aos Submarinos", M.panel)
end

-- faixa do jogo em tela cheia
type Bar = { gui: ScreenGui, update: (string, number, number) -> (), banner: (string, string) -> (), close: () -> () }
local function overlay(onQuit: () -> ()): Bar
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local g = K.new("ScreenGui", { Name = "CacaSubmarinos", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 7 }, gui) :: ScreenGui
	local bar = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(600, 84), BackgroundColor3 = Color3.fromHex("#14202a"), BackgroundTransparency = 0.15 }, g)
	K.corner(bar, 12)
	K.stroke(bar, Color3.fromHex("#8fc3dc"), 1.5, 0.3)
	local title = K.new("TextLabel", { Position = UDim2.fromOffset(14, 4), Size = UDim2.new(1, -28, 0, 24), BackgroundTransparency = 1, Font = K.HEAD, TextSize = 20, TextColor3 = Color3.fromHex("#e6f4fb"), TextXAlignment = Enum.TextXAlignment.Left, RichText = true, Text = "" }, bar)
	local track = K.new("Frame", { Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -28, 0, 8), BackgroundColor3 = Color3.fromHex("#0a1016") }, bar)
	K.corner(track, 4)
	local fill = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("#8fc3dc") }, track)
	K.corner(fill, 4)
	local fleet = K.frame(bar, { Position = UDim2.fromOffset(14, 46), Size = UDim2.new(1, -28, 0, 30), BackgroundTransparency = 1 })
	K.list(fleet, 6, true)
	local chips = {}
	for _, sh in SD.SEA_FLEET do
		local ch = K.new("TextLabel", { Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromHex("#24323c"), Font = K.BOLD, TextSize = 13, TextColor3 = K.C.paper, RichText = true,
			Text = "  " .. (SHIP_IC[sh.kind] or "🚢") .. " " .. string.rep("■", sh.len) .. "  " }, fleet)
		K.corner(ch, 8)
		table.insert(chips, { ch = ch, len = sh.len })
	end
	local hint = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(560, 36), BackgroundColor3 = Color3.fromHex("#14202a"), BackgroundTransparency = 0.25, Font = K.BOLD, TextSize = 16, TextColor3 = Color3.fromHex("#e6f4fb"), Text = "Toque numa casa do mar para o destróier atirar!" }, g)
	K.corner(hint, 10)
	local quit = K.button(g, "✕ Sair", "ghost", onQuit, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(96, 40), BackgroundTransparency = 0.3 })
	K.tag("btn:sea-quit", quit)
	local function update(grid: string, shots: number, sunk: number)
		local left = math.max(0, SD.SEA_SHOTS - shots)
		title.Text = string.format("🌊 Caça aos Submarinos  ·  💣 %d tiros  ·  ⚓ %d/%d afundados", left, sunk, #SD.SEA_FLEET)
		fill.Size = UDim2.fromScale(left / SD.SEA_SHOTS, 1)
		local sizes = Sea.sunkSizes(grid)
		for _, c in chips do
			local n = sizes[c.len] or 0
			if n > 0 then
				sizes[c.len] = n - 1
				c.ch.BackgroundColor3 = Color3.fromHex("#5a2a22")
				c.ch.TextColor3 = Color3.fromHex("#ffb0a0")
			else
				c.ch.BackgroundColor3 = Color3.fromHex("#24323c")
				c.ch.TextColor3 = K.C.paper
			end
		end
		if shots > 2 then
			hint.Visible = false
		end
	end
	local function banner(text: string, color: string)
		hint.Visible = true
		hint.Text = text
		hint.TextColor3 = Color3.fromHex(color)
		hint.Size = UDim2.fromOffset(640, 48)
		hint.TextSize = 22
		K.pop(hint, 1.15, 0.3)
	end
	return {
		gui = g,
		update = update,
		banner = banner,
		close = function()
			g:Destroy()
		end,
	}
end
M.overlay = overlay

local busy = false
function M.start()
	if busy then
		return
	end
	busy = true
	Panels.close()
	local ok, res = Net.act("seaNew", {})
	if not ok or type(res) ~= "table" then
		busy = false
		return
	end
	if type(res.grid) ~= "string" then
		busy = false
		return
	end
	if not res.resumed then
		Sea.clear()
	end
	Hud.focus(true)
	local grid, shots, sunk = res.grid, tonumber(res.shots) or 0, tonumber(res.sunk) or 0
	local firing = false
	local ended = false
	local bar: Bar
	local function leave()
		if ended then
			return
		end
		ended = true
		Sea.stop()
		bar.close()
		Hud.focus(false)
		busy = false
		M.open()
	end
	bar = overlay(leave)
	bar.update(grid, shots, sunk)
	Sea.play(grid, function(i: number)
		if firing or ended or string.sub(grid, i, i) ~= "." then
			return
		end
		firing = true
		task.spawn(function()
			local ok2, r = Net.act("seaFire", { i = i })
			if not ok2 or type(r) ~= "table" then
				firing = false
				return
			end
			Sea.fire(i, r, function()
				grid = r.grid or grid
				shots += 1
				if r.sunk then
					sunk += 1
				end
				bar.update(grid, shots, sunk)
				firing = false
				if r.over then
					if r.over == "won" then
						bar.banner("🏆 Frota inimiga inteira afundada!", "#ffd76a")
					else
						bar.banner("A munição acabou: os navios que escaparam aparecem no mar.", "#cfe6f2")
					end
					task.delay(3.2, leave)
				elseif r.sunk then
					bar.banner("💥 " .. (r.name or "Navio") .. " afundado!", "#ffb0a0")
				end
			end)
		end)
	end)
end

return M
