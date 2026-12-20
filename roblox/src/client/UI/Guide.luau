-- 7x Kingdom — tutorial: seta que mostra onde tocar para cumprir cada missão inicial
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared:WaitForChild("Data"))
local K = require(script.Parent:WaitForChild("Kit"))

local Guide = {}
-- funções injetadas pelo Main
Guide.getState = nil :: (() -> any)?
Guide.getView = nil :: (() -> string)?
Guide.panelName = nil :: (() -> string?)?
Guide.panelArg = nil :: (() -> any)?
Guide.slotPos = nil :: ((string) -> Vector3?)?
Guide.objPos = nil :: ((any) -> Vector3)?
Guide.toScreen = nil :: ((Vector3) -> (Vector2, boolean))?
Guide.focus = nil :: ((Vector3) -> ())?

local arrow, labelL, tipL

-- janelas que o próprio guia abriu (o jogador tocou no alvo da seta). Só nelas aparece "Feche esta janela";
-- uma janela que o jogador abriu por conta própria esconde a seta (sem insistir).
local led: { [string]: boolean } = {}
local lastKey: string? = nil
local lastTarget: any = nil -- alvo do quadro anterior (gui ou lote da base)
local tapOnTarget = -10 -- hora do último toque dentro do alvo da seta
local function panelKey(pname: string?, parg: any): string?
	return pname and (pname .. ":" .. tostring(parg)) or nil
end
-- atualiza o registro quando a janela aberta muda
local function trackPanel(pname: string?, parg: any)
	local key = panelKey(pname, parg)
	if key == lastKey then
		return
	end
	lastKey = key
	if not key then
		led = {} -- tudo fechado: recomeça
		return
	end
	local t = lastTarget
	local byTap = os.clock() - tapOnTarget < 1.5
	local bySlot = t ~= nil and t.slot ~= nil and pname == "slot" and parg == t.slot
	led[key] = byTap or bySlot or led[key] == true
end
Guide.led = function(pname: string?, parg: any): boolean
	local key = panelKey(pname, parg)
	return key ~= nil and led[key] == true
end

local function shown(o: any): boolean
	if not o or not o.Parent then
		return false
	end
	local x = o
	while x and not x:IsA("PlayerGui") do
		if x:IsA("GuiObject") and not x.Visible then
			return false
		end
		if x:IsA("LayerCollector") and not x.Enabled then
			return false
		end
		x = x.Parent
	end
	return x ~= nil and o.AbsoluteSize.X > 0
end
local function gui(name: string, text: string)
	-- atalho lateral recolhido: primeiro mostra a aba que abre os atalhos
	if string.sub(name, 1, 5) == "side:" then
		local t = K.tags["btn:sideToggle"]
		if t and t:GetAttribute("Closed") == true and shown(t) then
			return { gui = t, text = "Abra os atalhos" }
		end
	end
	local o = K.tags[name]
	if shown(o) then
		return { gui = o, text = text }
	end
	return nil
end

-- objetos do mapa mais próximos da base
local function nearest(s, pred)
	local best, bd = nil, math.huge
	local h = s.world.home
	for _, o in s.world.objs or {} do
		if pred(o) then
			local d = (o.x - h.x) ^ 2 + (o.y - h.y) ^ 2
			if d < bd then
				best, bd = o, d
			end
		end
	end
	return best
end

-- passo a passo de cada missão: devolve o alvo mais avançado disponível
local function step(s, idx: number)
	local view = Guide.getView and Guide.getView() or "city"
	local pname = Guide.panelName and Guide.panelName()
	local parg = Guide.panelArg and Guide.panelArg()
	-- janela no caminho: só pede para fechar se foi o guia que levou o jogador até ela
	local function closeHint(): any
		if Guide.led(pname, parg) then
			return gui("close", "Feche esta janela")
		end
		return nil
	end
	local function slot(id: string, text: string)
		if pname and not (pname == "slot" and parg == id) then
			return closeHint()
		end
		if view ~= "city" then
			return gui("nav:world", "Volte para a base")
		end
		local p = Guide.slotPos and Guide.slotPos(id)
		return p and { world = p, text = text, slot = id } or nil
	end
	local function build(id: string)
		return gui("btn:build", "Construir / melhorar") or slot(id, "Toque no " .. Data.BUILDINGS[Data.SLOT_BY_ID[id].type].name)
	end
	local function worldObj(pred, text: string, btn: string)
		local r = gui("btn:send", "Enviar tropas") or gui(btn, "Toque aqui")
		if r then
			return r
		end
		if pname then
			return closeHint()
		end
		if view ~= "world" then
			return gui("nav:world", "Abra o mapa")
		end
		local o = nearest(s, pred)
		if o and Guide.objPos then
			return { world = Guide.objPos(o) + Vector3.new(0, 8, 0), text = text, focus = Guide.objPos(o) }
		end
		return nil
	end
	if idx == 1 then
		return slot("farm1", "Toque na bolha para coletar")
	elseif idx == 2 then
		return build("command")
	elseif idx == 3 then
		return gui("btn:recruit-free", "Recrute grátis") or gui("btn:recruit-open", "Recrutar") or slot("command", "Toque no Gabinete de Guerra")
	elseif idx == 4 then
		return gui("btn:train", "Treinar") or gui("btn:train-open", "Treinar") or slot("barracks", "Toque no Quartel")
	elseif idx == 5 then
		return build("hq")
	elseif idx == 6 then
		return worldObj(function(o)
			return o.k == "mon" and o.lvl <= 2
		end, "Ataque esta Milícia", "btn:attack")
	elseif idx == 7 then
		return worldObj(function(o)
			return o.k == "node" and (o.busy or 0) == 0
		end, "Colete este recurso", "btn:gather")
	elseif idx == 8 then
		return gui("btn:campGo", "Ataque!") or gui("btn:camp1", "Escolha a 1ª fase") or (not pname and gui("side:camp", "Abra a Campanha")) or closeHint()
	elseif idx == 9 then
		return build("oil1")
	elseif idx == 10 then
		return build("defense")
	elseif idx == 11 then
		return build("hq")
	elseif idx == 12 then
		-- ordem nova (Gates.luau): tropas e batalhas antes do QG 5; pesquisa e aliança depois dele
		return gui("btn:train", "Treinar") or gui("btn:train-open", "Treinar") or slot("barracks", "Toque no Quartel")
	elseif idx == 13 then
		return worldObj(function(o)
			return o.k == "mon" and o.lvl <= 3 -- Nv 4+ só no QG 5 (recurso "militia")
		end, "Ataque esta Milícia", "btn:attack")
	elseif idx == 14 then
		return build("hq")
	elseif idx == 15 then
		return build("lab")
	elseif idx == 16 then
		return gui("btn:research", "Pesquise") or gui("btn:research-open", "Pesquisar") or slot("lab", "Toque no Centro de Pesquisa")
	elseif idx == 17 then
		return gui("btn:join", "Entre nesta aliança") or (not pname and gui("nav:alliance", "Abra a Aliança")) or closeHint()
	end
	return nil
end

function Guide.target()
	local s = Guide.getState and Guide.getState()
	if not s or not s.settings.tutorial then
		return nil
	end
	local idx = s.quest
	local q = Data.QUESTS[idx]
	if not q or idx > 17 then
		return nil
	end
	local pname = Guide.panelName and Guide.panelName()
	trackPanel(pname, Guide.panelArg and Guide.panelArg())
	if pname == "story" then
		return gui("btn:story", "Continuar")
	end
	if q.check(s) then
		return gui("btn:claim", "Resgate a recompensa") or (pname and gui("close", "Missão cumprida! Feche")) or gui("quest", "Resgate a recompensa")
	end
	return step(s, idx)
end

local lastFocusKey = ""
function Guide.init()
	local sg = K.new("ScreenGui", { Name = "Guia7x", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 30 }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	arrow = K.new("Frame", { Size = UDim2.fromOffset(170, 70), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Visible = false }, sg)
	labelL = K.new("TextLabel", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = K.C.gold, Font = K.BOLD, TextSize = 14, TextColor3 = K.C.ink, TextWrapped = true }, arrow)
	K.corner(labelL, 8)
	K.stroke(labelL, Color3.fromHex("#5a3608"), 2)
	K.new("UIGradient", { Name = "Volume", Rotation = 90, Color = K.GLASS }, labelL)
	tipL = K.new("TextLabel", { Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Text = "▼", Font = K.BOLD, TextSize = 36, TextColor3 = K.C.gold, TextStrokeTransparency = 0, TextStrokeColor3 = K.C.ink }, arrow)
	-- toque dentro do botão apontado pela seta: a janela que abrir em seguida foi aberta pelo guia
	UIS.InputBegan:Connect(function(io: InputObject)
		local ty = io.UserInputType
		if ty ~= Enum.UserInputType.Touch and ty ~= Enum.UserInputType.MouseButton1 then
			return
		end
		local t = lastTarget
		local o = t and t.gui
		if not (o and o.Parent) then
			return
		end
		local p, sz = o.AbsolutePosition, o.AbsoluteSize
		local x, y = io.Position.X, io.Position.Y
		-- no Roblox o toque vem sem a faixa do topo (a interface ignora essa faixa): testa com e sem ela
		local okI, inset = pcall(function()
			return GuiService:GetGuiInset()
		end)
		local iy = okI and inset and tonumber((inset :: any).Y) or 0
		for _, dy in { 0, iy } do
			if x >= p.X - 6 and x <= p.X + sz.X + 6 and y + dy >= p.Y - 6 and y + dy <= p.Y + sz.Y + 6 then
				tapOnTarget = os.clock()
				return
			end
		end
	end)
	local bob = Instance.new("NumberValue")
	TweenService:Create(bob, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Value = 8 }):Play()
	RunService.RenderStepped:Connect(function()
		local ok, t = pcall(Guide.target)
		lastTarget = ok and t or nil
		if not ok or not t then
			arrow.Visible = false
			return
		end
		local x, y, up = 0, 0, false
		if t.gui then
			local o = t.gui :: GuiObject
			local p, sz = o.AbsolutePosition, o.AbsoluteSize
			x, y = p.X + sz.X / 2, p.Y
			-- com espaço embaixo, a faixa fica abaixo do botão (não cobre o texto da janela acima dele)
			local vpY = workspace.CurrentCamera.ViewportSize.Y
			if y < 90 or p.Y + sz.Y + 74 < vpY then
				up, y = true, p.Y + sz.Y
			end
		elseif t.world and Guide.toScreen then
			-- leva a câmera até o alvo uma única vez (não briga com o arrastar do jogador)
			local fk = tostring(t.focus)
			if t.focus and Guide.focus and fk ~= lastFocusKey then
				lastFocusKey = fk
				Guide.focus(t.focus)
			end
			local sp, on = Guide.toScreen(t.world)
			if not on then
				arrow.Visible = false
				return
			end
			x, y = sp.X, sp.Y
		else
			arrow.Visible = false
			return
		end
		arrow.Visible = true
		labelL.Text = t.text or "Toque aqui"
		local vp = workspace.CurrentCamera.ViewportSize
		-- a faixa de texto fica dentro da tela, mas a ponta da seta aponta para o alvo de verdade
		local cx = math.clamp(x, 90, vp.X - 90)
		local dx = math.clamp(x - cx, -80, 80)
		x = cx
		if up then
			arrow.AnchorPoint = Vector2.new(0.5, 0)
			tipL.Text = "▲"
			tipL.Position = UDim2.fromOffset(dx, -6)
			labelL.Position = UDim2.fromOffset(0, 34)
			arrow.Position = UDim2.fromOffset(x, y + bob.Value)
		else
			arrow.AnchorPoint = Vector2.new(0.5, 1)
			tipL.Text = "▼"
			tipL.Position = UDim2.fromOffset(dx, 28)
			labelL.Position = UDim2.fromOffset(0, 0)
			arrow.Position = UDim2.fromOffset(x, math.clamp(y - bob.Value, 72, vp.Y))
		end
	end)
end

return Guide
