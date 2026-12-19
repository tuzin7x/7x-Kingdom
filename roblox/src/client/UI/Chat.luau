-- 7x Kingdom — Chat do Reino: mensagens de todos os servidores e avisos do Estado-Maior.
-- O texto chega filtrado pelo servidor; quem não pode usar o chat só recebe os avisos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared:WaitForChild("Game"))
local K = require(script.Parent:WaitForChild("Kit"))
local Panels = require(script.Parent:WaitForChild("Panels"))
local Net = require(script.Parent.Parent:WaitForChild("Net"))
local Lang = require(script.Parent.Parent:WaitForChild("Lang"))

local C = {}
C.msgs = {} :: { any }
C.ok = true
C.me = 0
C.hq = 3
C.loaded = false
C.unread = 0
C.onNew = nil :: ((any) -> ())?
C.onAlly = nil :: (() -> ())? -- abre o chat da aliança
local MAX = 60
local seen: { [string]: boolean } = {}

local function add(m)
	if type(m) ~= "table" or type(m.text) ~= "string" then
		return false
	end
	if m.id then
		if seen[m.id] then
			return false
		end
		seen[m.id] = true
	end
	table.insert(C.msgs, m)
	while #C.msgs > MAX do
		table.remove(C.msgs, 1)
	end
	return true
end
C.add = add

function C.fetch()
	local ok, data = Net.ally("kstate", {})
	if ok and type(data) == "table" then
		C.ok = data.chatOk ~= false
		C.me = data.me or 0
		C.hq = data.hq or C.hq
		for _, m in data.chat or {} do
			add(m)
		end
		C.loaded = true
		local last = C.msgs[#C.msgs]
		if last and C.onNew then
			C.onNew(last)
		end
	end
	if Panels.isOpen("kchat") then
		Panels.refresh()
	end
end

Net.onKChat = function(m)
	if not add(m) then
		return
	end
	if Panels.isOpen("kchat") then
		Panels.refresh()
		Panels.scrollEnd()
	elseif not m.sys then
		C.unread += 1
	end
	if C.onNew then
		C.onNew(m)
	end
end

-- uma linha curta para a faixa do HUD
function C.line(m): string
	if m.sys then
		return '<font color="#ffd76a"><b>📣 Estado-Maior:</b></font> ' .. m.text
	end
	local tag = m.tag and ("[" .. m.tag .. "] ") or ""
	return '<font color="#9cc8ff"><b>' .. tag .. m.name .. ":</b></font> " .. m.text
end

local function bubble(c, m)
	local mine = m.uid == C.me and not m.sys
	if m.sys then
		local b = K.frame(c, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromHex("#3a3220") })
		K.corner(b, 8)
		K.pad(b, 10, 5)
		K.stroke(b, Color3.fromHex("#c9a24a"), 1, 0.4)
		K.list(b, 2)
		K.label(b, string.format('<font color="#ffd76a"><b>📣 Estado-Maior</b></font>  <font color="#a89a72">%s</font>', os.date("%H:%M", m.t or 0)), 12)
		K.label(b, m.text, 14, { TextColor3 = Color3.fromHex("#ffe9b8") })
		return
	end
	local row = K.frame(c, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
	local lay = K.list(row, 0, true)
	lay.HorizontalAlignment = mine and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left
	local b = K.frame(row, {
		Size = UDim2.new(0.78, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = mine and Color3.fromHex("#4a5a2e") or Color3.fromHex("#26301e"),
	})
	K.corner(b, 10)
	K.pad(b, 10, 5)
	K.list(b, 1)
	local tag = m.tag and ('<font color="#c9a24a">[' .. m.tag .. "]</font> ") or ""
	K.label(b, string.format('%s<font color="%s"><b>%s</b></font>  <font color="#8f9a7a">%s</font>', tag, mine and "#e9b949" or "#9cc8ff", m.name or "?", os.date("%H:%M", m.t or 0)), 12)
	-- o que o jogador escreveu nunca é traduzido
	Lang.keep(K.label(b, m.text, 15, { RichText = false }))
end

function C.panel(c, s, st)
	C.unread = 0
	if not C.loaded and not st.asked then
		st.asked = true
		task.spawn(C.fetch)
	end
	local tabs = K.row(c, 8)
	K.button(tabs, "🌍 Reino", "gold")
	K.tag("btn:chatAlly", K.button(tabs, "🚩 Aliança", "ghost", function()
		if C.onAlly then
			C.onAlly()
		end
	end))
	K.label(tabs, "Comandantes de todos os servidores do reino", 13, { TextColor3 = K.C.khaki, Size = UDim2.fromOffset(330, 36), AutomaticSize = Enum.AutomaticSize.None, TextYAlignment = Enum.TextYAlignment.Center })
	local box = K.card(c, Color3.fromHex("#161b12"))
	if #C.msgs == 0 then
		K.label(box, C.loaded and "Nenhuma mensagem ainda. Seja o primeiro a falar!" or "Carregando…", 14, { TextColor3 = K.C.khaki })
	end
	for _, m in C.msgs do
		bubble(box, m)
	end
	if not C.ok then
		K.label(c, "O chat está desligado nas configurações da sua conta Roblox. Você continua vendo os avisos do Estado-Maior.", 13, { TextColor3 = K.C.khaki })
		return
	end
	if G.castle(s) < C.hq then
		K.label(c, "🔒 Para escrever no Chat do Reino, chegue ao QG nível " .. C.hq .. ". Você já pode ler as mensagens.", 13, { TextColor3 = K.C.khaki })
		return
	end
	local row = K.row(c, 8)
	local input = K.new("TextBox", {
		Size = UDim2.new(1, -110, 0, 40), BackgroundColor3 = Color3.fromHex("#1b2015"), TextColor3 = K.C.paper,
		PlaceholderText = "Escreva para o reino…", PlaceholderColor3 = K.C.khaki, Text = st.draft or "", Font = K.BODY, TextSize = 16,
		ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1,
	}, row)
	K.corner(input, 8)
	K.pad(input, 10, 4)
	K.tag("box:kchat", input)
	input:GetPropertyChangedSignal("Text"):Connect(function()
		if #input.Text > 150 then
			input.Text = string.sub(input.Text, 1, 150)
		end
	end)
	local function send()
		local text = input.Text
		if #text > 0 then
			st.draft = ""
			input.Text = ""
			task.spawn(function()
				Net.ally("ksay", { text = text })
			end)
		end
	end
	input.FocusLost:Connect(function(enter)
		st.draft = input.Text
		if enter then
			send()
		end
	end)
	local sb = K.button(row, "Enviar", "gold", send, { LayoutOrder = 2 })
	K.tag("btn:kchatSend", sb)
	if not st.scrolled then
		st.scrolled = true
		Panels.scrollEnd()
	end
end

return C
