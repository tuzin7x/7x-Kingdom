-- Peças da interface: criar objetos, desenhos do atlas (arte 3D do 7x Kingdom), botões e textos.
local Atlas = require(script.Parent.Atlas)
local Assets = require(script.Parent.Assets)

local U = {}

U.INK = Color3.fromRGB(26, 18, 10)
U.PANEL = Color3.fromRGB(29, 53, 80)
U.PANEL2 = Color3.fromRGB(40, 72, 102)
U.PAPER = Color3.fromRGB(255, 244, 220)
U.MUTED = Color3.fromRGB(168, 196, 220)
U.GOLD = Color3.fromRGB(255, 211, 106)
U.GOOD = Color3.fromRGB(106, 208, 74)
U.BAD = Color3.fromRGB(255, 90, 90)
U.FONT = Enum.Font.GothamBold

function U.new(class: string, props: { [string]: any }?, parent: Instance?): any
	local o: any = Instance.new(class)
	if props then
		for k, v in props do
			o[k] = v
		end
	end
	if parent then
		o.Parent = parent
	end
	return o
end

function U.corner(o: Instance, r: number?)
	U.new("UICorner", { CornerRadius = UDim.new(0, r or 10) }, o)
end

function U.stroke(o: Instance, color: Color3?, th: number?): UIStroke
	return U.new("UIStroke", { Color = color or U.INK, Thickness = th or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

-- texto com contorno escuro (fica legível sobre o cenário)
function U.text(parent: Instance, text: string, size: number, props: { [string]: any }?): TextLabel
	local t = U.new("TextLabel", {
		BackgroundTransparency = 1, Text = text, TextSize = size, Font = U.FONT, TextColor3 = U.PAPER,
		TextStrokeColor3 = U.INK, TextStrokeTransparency = 0.2, Size = UDim2.new(1, 0, 0, size + 4),
	}, parent)
	if props then
		for k, v in props do
			(t :: any)[k] = v
		end
	end
	return t
end

local function hasSheet(sheet: string): boolean
	local id = (Assets :: any)[sheet]
	return type(id) == "string" and id ~= "rbxassetid://0" and id ~= ""
end
U.hasArt = function(): boolean
	return hasSheet("S1")
end
-- tamanho do desenho cabendo em maxW x maxH (sem distorcer)
function U.fitSize(name: string, maxW: number, maxH: number): Vector2
	local a = (Atlas :: any)[name]
	if not a then
		return Vector2.new(maxW, maxH)
	end
	local k = math.min(maxW / a[4], maxH / a[5])
	return Vector2.new(a[4] * k, a[5] * k)
end

-- desenho do atlas; escala em pixels de tela por pixel da arte
function U.setSprite(img: ImageLabel, name: string, scale: number?)
	local a = (Atlas :: any)[name]
	if not a then
		return
	end
	local sheet, x, y, w, h = a[1], a[2], a[3], a[4], a[5]
	if scale then
		img.Size = UDim2.fromOffset(w * scale, h * scale)
	end
	if hasSheet(sheet) then
		img.Image = (Assets :: any)[sheet]
		img.ImageRectOffset = Vector2.new(x, y)
		img.ImageRectSize = Vector2.new(w, h)
		img.ImageTransparency = 0
		img.BackgroundTransparency = 1
	else
		-- sem a folha enviada: um bloco colorido no lugar do desenho
		img.Image = ""
		img.BackgroundTransparency = 0.35
		img.BackgroundColor3 = string.find(name, "^mob") and Color3.fromRGB(170, 60, 60) or Color3.fromRGB(110, 130, 80)
	end
end

function U.sprite(parent: Instance, name: string, scale: number?, props: { [string]: any }?): ImageLabel
	local img = U.new("ImageLabel", { BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, BorderSizePixel = 0 }, parent)
	U.setSprite(img, name, scale)
	if props then
		for k, v in props do
			(img :: any)[k] = v
		end
	end
	return img
end

local COLORS = {
	gold = { Color3.fromRGB(255, 212, 90), Color3.fromRGB(240, 160, 32) },
	green = { Color3.fromRGB(154, 240, 106), Color3.fromRGB(74, 168, 58) },
	red = { Color3.fromRGB(255, 154, 138), Color3.fromRGB(208, 72, 58) },
	blue = { Color3.fromRGB(154, 208, 255), Color3.fromRGB(74, 138, 224) },
	gray = { Color3.fromRGB(200, 200, 216), Color3.fromRGB(138, 138, 160) },
}
function U.button(parent: Instance, text: string, color: string, onClick: () -> (), props: { [string]: any }?): TextButton
	local b = U.new("TextButton", {
		Text = text, Font = U.FONT, TextSize = 16, TextColor3 = U.INK, AutoButtonColor = true,
		BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(140, 36),
	}, parent)
	U.corner(b, 10)
	U.stroke(b)
	local c = COLORS[color] or COLORS.gold
	U.new("UIGradient", { Color = ColorSequence.new(c[1], c[2]), Rotation = 90 }, b)
	b.Activated:Connect(onClick)
	if props then
		for k, v in props do
			(b :: any)[k] = v
		end
	end
	return b
end
function U.recolor(b: TextButton, color: string)
	local g = b:FindFirstChildOfClass("UIGradient")
	local c = COLORS[color] or COLORS.gold
	if g then
		g.Color = ColorSequence.new(c[1], c[2])
	end
end

function U.list(parent: Instance, pad: number?, horizontal: boolean?)
	return U.new("UIListLayout", {
		Padding = UDim.new(0, pad or 6), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		VerticalAlignment = horizontal and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top,
	}, parent)
end

-- ---------- textos ----------
function U.fmt(n: number?): string
	local x = math.floor(n or 0)
	local units = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
	for _, u in units do
		if x >= u[1] * 10 or (u[1] >= 1e6 and x >= u[1]) then
			local v = x / u[1]
			local s = v >= 100 and string.format("%d", math.floor(v)) or string.format("%.1f", v)
			return (string.gsub(s, "%.", ",")) .. u[2]
		end
	end
	local s = tostring(x)
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1.")))
	return (string.gsub(out, "^%.", ""))
end
function U.pct(x: number): string
	local v = math.floor(x * 1000 + 0.5) / 10
	local s = v == math.floor(v) and string.format("%d", v) or string.format("%.1f", v)
	return (string.gsub(s, "%.", ",")) .. "%"
end
function U.timeTxt(s: number): string
	local t = math.max(0, math.ceil(s))
	if t < 60 then
		return t .. "s"
	end
	local h, m, r = t // 3600, (t % 3600) // 60, t % 60
	if h > 0 then
		return h .. "h" .. (m > 0 and (" " .. m .. "min") or "")
	end
	return m .. "min" .. (r > 0 and (" " .. r .. "s") or "")
end

local SLOT_NOUN = {
	weapon = { "Espada", "f" }, helm = { "Elmo", "m" }, armor = { "Armadura", "f" }, gloves = { "Luvas", "fp" },
	boots = { "Botas", "fp" }, neck = { "Colar", "m" }, ring = { "Anel", "m" }, belt = { "Cinto", "m" },
}
local ADJ = {
	{ m = "Comum", f = "Comum", mp = "Comuns", fp = "Comuns" },
	{ m = "Incomum", f = "Incomum", mp = "Incomuns", fp = "Incomuns" },
	{ m = "Raro", f = "Rara", mp = "Raros", fp = "Raras" },
	{ m = "Épico", f = "Épica", mp = "Épicos", fp = "Épicas" },
	{ m = "Lendário", f = "Lendária", mp = "Lendários", fp = "Lendárias" },
	{ m = "Mítico", f = "Mítica", mp = "Míticos", fp = "Míticas" },
}
function U.itemName(it: any): string
	local n = SLOT_NOUN[it.slot] or { "Peça", "f" }
	return n[1] .. " " .. ADJ[it.r][n[2]]
end
local PCT = { crit = true, critDmg = true, aspd = true, steal = true, dodge = true, block = true }
function U.statVal(k: string, v: number): string
	return "+" .. (PCT[k] and U.pct(v) or U.fmt(v))
end
function U.hex(h: string): Color3
	return Color3.fromHex(h)
end

return U
