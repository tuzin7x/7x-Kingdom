--!strict
-- Idioma do jogo: Português (texto original do código), English ou Español.
-- A tradução acontece só no cliente, na hora de mostrar: todo TextLabel/TextButton da tela
-- (e as placas 3D com BillboardGui) passa por L.t quando o texto muda. Assim os textos que vêm
-- do servidor (avisos, erros, recompensas) também saem traduzidos, sem mexer na lógica do jogo.
-- Dicionários em Locale/EN*.luau e Locale/ES*.luau: { [português] = tradução }. "{}" marca um pedaço variável
-- (número, nome...) que é traduzido de novo por conta própria e reposto no mesmo lugar.
local L = {}

L.LANGS = { "pt", "en", "es" }
L.NAMES = { pt = "Português", en = "English", es = "Español" }
L.FLAGS = { pt = "🇧🇷", en = "🇺🇸", es = "🇪🇸" }
L.lang = "pt"
L.loaded = false -- o dicionário do idioma atual já está pronto?

type Tmpl = { pat: string, key: string, lit: string, en: { string } }

local exact: { [string]: string } = {}
local tmpls: { Tmpl } = {}
local frags: { { string } } = {}
local cache: { [string]: string } = {}
local cacheN = 0
local cacheLang = ""
-- cada idioma guarda o seu dicionário já preparado
type Pack = { exact: { [string]: string }, tmpls: { Tmpl }, frags: { { string } } }
local packs: { [string]: Pack } = {}

local function escapePat(s: string): string
	return (string.gsub(s, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

local function hasLetters(s: string): boolean
	return string.find(s, "%a%a") ~= nil or string.find(s, "[\195]") ~= nil
end

-- prepara um dicionário (exatos, modelos com {} e pedaços) para um idioma; sem idioma = o atual
function L.setDict(d: { [string]: string }, lang: string?)
	exact, tmpls, frags, cache, cacheN = {}, {}, {}, {}, 0
	for pt, en in d do
		if type(pt) ~= "string" or type(en) ~= "string" then
			continue
		end
		if string.find(pt, "{}", 1, true) then
			local lits = string.split(pt, "{}")
			local longest = ""
			local pat = {}
			for i, part in lits do
				pat[i] = escapePat(part)
				if #part > #longest then
					longest = part
				end
			end
			-- precisa de algum texto fixo de verdade, senão casaria com qualquer coisa
			if #string.gsub(longest, "%s", "") >= 2 then
				table.insert(tmpls, { pat = "^" .. table.concat(pat, "(.-)") .. "$", key = pt, lit = longest, en = string.split(en, "{}") })
			end
		else
			exact[pt] = en
			-- pedaços curtos demais ("de", " em ") só valem como texto inteiro
			local core = string.gsub(pt, "^%s+", "")
			core = string.gsub(core, "%s+$", "")
			if en ~= pt and #core >= 4 and hasLetters(pt) then
				table.insert(frags, { pt, en })
			end
		end
	end
	-- mais específico primeiro
	table.sort(tmpls, function(a: Tmpl, b: Tmpl): boolean
		if #a.lit ~= #b.lit then
			return #a.lit > #b.lit
		end
		return a.key < b.key
	end)
	table.sort(frags, function(a: { string }, b: { string }): boolean
		if #a[1] ~= #b[1] then
			return #a[1] > #b[1]
		end
		return a[1] < b[1]
	end)
	local lg = lang or (L.lang ~= "pt" and L.lang or "en")
	packs[lg] = { exact = exact, tmpls = tmpls, frags = frags }
	L.loaded = lg == L.lang
end

-- usa o dicionário do idioma atual (carrega os módulos Locale/<IDIOMA>*.luau na primeira vez)
local function usePack(lang: string)
	local pk = packs[lang]
	if pk then
		exact, tmpls, frags = pk.exact, pk.tmpls, pk.frags
		L.loaded = true
		return
	end
	L.loadLang(lang)
end

function L.load()
	if L.lang ~= "pt" then
		usePack(L.lang)
	end
end

function L.loadLang(lang: string)
	local d: { [string]: string } = {}
	local prefix = string.upper(lang)
	local folder = script.Parent:FindFirstChild("Locale")
	if folder then
		local kids = folder:GetChildren()
		table.sort(kids, function(a: Instance, b: Instance): boolean
			return a.Name < b.Name
		end)
		for _, m in kids do
			if m:IsA("ModuleScript") and string.match(m.Name, "^" .. prefix .. "%d+$") then
				local ok, part = pcall(require, m)
				if ok and type(part) == "table" then
					for k, v in part :: any do
						d[k] = v
					end
				end
			end
		end
	end
	L.setDict(d, lang)
	exact, tmpls, frags = packs[lang].exact, packs[lang].tmpls, packs[lang].frags
	L.loaded = true
end

-- é letra (ASCII ou letra acentuada em UTF-8)? usado para não trocar pedaço no meio de palavra
local function letterAt(s: string, i: number): boolean
	if i < 1 or i > #s then
		return false
	end
	local b = string.byte(s, i) or 0
	if (b >= 65 and b <= 90) or (b >= 97 and b <= 122) or (b >= 48 and b <= 57) then
		return true
	end
	if b >= 0x80 and b < 0xC0 then
		-- byte de continuação: acha o começo do caractere
		local j = i
		while j > 1 and (string.byte(s, j) or 0) >= 0x80 and (string.byte(s, j) or 0) < 0xC0 do
			j -= 1
		end
		local lead = string.byte(s, j) or 0
		return lead >= 0xC3 and lead < 0xE0
	end
	return b >= 0xC3 and b < 0xE0
end

local translate: (string, number) -> string

-- troca pedaços conhecidos dentro de um texto maior (último recurso)
local function fragReplace(text: string): string
	local hits: { { number } } = {}
	local used: { [number]: boolean } = {}
	local n = 0
	for fi, f in frags do
		local pt = f[1]
		local from = 1
		while true do
			local a0, b0 = string.find(text, pt, from, true)
			if not a0 or not b0 then
				break
			end
			local a: number, b: number = a0, b0
			from = b + 1
			local firstL = letterAt(pt, 1)
			local lastL = letterAt(pt, #pt)
			if (firstL and letterAt(text, a - 1)) or (lastL and letterAt(text, b + 1)) then
				continue
			end
			local free = true
			for k = a, b do
				if used[k] then
					free = false
					break
				end
			end
			if free then
				for k = a, b do
					used[k] = true
				end
				table.insert(hits, { a, b, fi })
				n += 1
			end
		end
		if n > 40 then
			break
		end
	end
	if n == 0 then
		return text
	end
	table.sort(hits, function(x: { number }, y: { number }): boolean
		return x[1] < y[1]
	end)
	local out = {}
	local pos = 1
	for _, h in hits do
		table.insert(out, string.sub(text, pos, h[1] - 1))
		table.insert(out, frags[h[3]][2])
		pos = h[2] + 1
	end
	table.insert(out, string.sub(text, pos))
	return table.concat(out)
end

local function splitMap(text: string, sep: string, depth: number): string?
	if not string.find(text, sep, 1, true) then
		return nil
	end
	local parts = string.split(text, sep)
	for i, p in parts do
		parts[i] = translate(p, depth + 1)
	end
	return table.concat(parts, sep)
end

translate = function(text: string, depth: number): string
	if text == "" or not hasLetters(text) then
		return text
	end
	local hit = exact[text]
	if hit then
		return hit
	end
	-- espaços nas pontas não mudam o sentido
	local pre, mid, post = string.match(text, "^(%s*)(.-)(%s*)$")
	if mid and mid ~= text and mid ~= "" then
		local h2 = exact[mid]
		if h2 then
			return (pre :: string) .. h2 .. (post :: string)
		end
	end
	if depth > 4 then
		return fragReplace(text)
	end
	-- modelos com pedaços variáveis
	for _, t in tmpls do
		if string.find(text, t.lit, 1, true) then
			local caps = { string.match(text, t.pat) }
			if #caps > 0 then
				local out = { t.en[1] }
				for i = 1, #t.en - 1 do
					local c = caps[i]
					table.insert(out, c and translate(c, depth + 1) or "")
					table.insert(out, t.en[i + 1])
				end
				return table.concat(out)
			end
		end
	end
	-- várias linhas / partes separadas por " · "
	local r = splitMap(text, "\n", depth) or splitMap(text, "  ·  ", depth) or splitMap(text, " · ", depth) or splitMap(text, " • ", depth)
	if r then
		return r
	end
	return fragReplace(text)
end

-- traduz um texto para o idioma atual (em português devolve igual)
function L.t(text: string): string
	if L.lang == "pt" or type(text) ~= "string" or text == "" then
		return text
	end
	if cacheLang ~= L.lang then
		cache, cacheN, cacheLang = {}, 0, L.lang
	end
	local c = cache[text]
	if c then
		return c
	end
	if not L.loaded then
		L.load()
	end
	local out = translate(text, 0)
	local en = L.lang == "en"
	-- números no jeito inglês: 3.000 → 3,000 e 42,5K → 42.5K (espanhol escreve igual ao português)
	if en and string.find(out, "%d[%.,]%d") then
		out = string.gsub(out, "(%d),(%d)([KM%%×x])", "%1\0%2%3")
		-- multiplicador com decimal: ×1,8 → ×1.8
		out = string.gsub(out, "(×%d+),(%d)", "%1\0%2")
		for _ = 1, 2 do
			out = string.gsub(out, "(%d)%.(%d%d%d)%f[%D]", "%1,%2")
		end
		out = string.gsub(out, "\0", ".")
	end
	-- números ordinais: "3º" vira "3rd"
	if en and string.find(out, "\194[\186\170]") then
		out = string.gsub(out, "(%d+)\194[\186\170]", function(n: string): string
			local v = tonumber(n) or 0
			local suf = "th"
			if v % 100 < 11 or v % 100 > 13 then
				suf = ({ "st", "nd", "rd" } :: { string })[v % 10] or "th"
			end
			return n .. suf
		end)
	end
	if cacheN > 6000 then
		cache, cacheN = {}, 0
	end
	cache[text] = out
	cacheN += 1
	return out
end

-- ---------- vigia da interface ----------
local src: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any -- texto original (português)
local shown: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any -- o que pusemos na tela
local srcPh: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any
local shownPh: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any
local hooked: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local all: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function skip(o: Instance): boolean
	return o:GetAttribute("NoTr") == true
end

local function applyText(o: any)
	local t = o.Text
	if shown[o] == t then
		return
	end
	src[o] = t
	if L.lang == "pt" or skip(o) then
		shown[o] = nil
		return
	end
	local out = L.t(t)
	if out ~= t then
		shown[o] = out
		o.Text = out
	else
		shown[o] = nil
	end
end

local function applyPh(o: any)
	local t = o.PlaceholderText
	if shownPh[o] == t then
		return
	end
	srcPh[o] = t
	if L.lang == "pt" then
		shownPh[o] = nil
		return
	end
	local out = L.t(t)
	if out ~= t then
		shownPh[o] = out
		o.PlaceholderText = out
	else
		shownPh[o] = nil
	end
end

function L.hook(o: Instance)
	if hooked[o] then
		return
	end
	if o:IsA("TextLabel") or o:IsA("TextButton") then
		hooked[o] = true
		all[o] = true
		o:GetPropertyChangedSignal("Text"):Connect(function()
			applyText(o)
		end)
		if L.lang ~= "pt" then
			applyText(o)
		end
	elseif o:IsA("TextBox") then
		hooked[o] = true
		all[o] = true
		o:GetPropertyChangedSignal("PlaceholderText"):Connect(function()
			applyPh(o)
		end)
		if L.lang ~= "pt" then
			applyPh(o)
		end
	end
end

-- marca um texto para nunca traduzir (nomes de jogadores, mensagens digitadas, nomes dos idiomas)
function L.keep(o: Instance)
	o:SetAttribute("NoTr", true)
	local any = o :: any
	local orig = src[o]
	if orig and shown[o] ~= nil and shown[o] == any.Text then
		shown[o] = nil
		any.Text = orig
	end
end

-- começa a vigiar uma raiz (PlayerGui, workspace): o que já existe e o que for criado depois
function L.watch(root: Instance)
	for _, d in root:GetDescendants() do
		L.hook(d)
	end
	root.DescendantAdded:Connect(function(d)
		L.hook(d)
	end)
end

-- troca o idioma e refaz os textos que já estão na tela
function L.set(lang: string)
	if not L.NAMES[lang] then
		return
	end
	if lang == L.lang then
		return
	end
	L.lang = lang
	L.loaded = false
	cache, cacheN = {}, 0
	if lang ~= "pt" then
		usePack(lang)
	end
	-- volta cada texto ao original e traduz de novo no idioma novo
	for o in all do
		local any = o :: any
		if o:IsA("TextBox") then
			local orig = srcPh[o]
			if orig and shownPh[o] ~= nil and shownPh[o] == any.PlaceholderText then
				shownPh[o] = nil
				any.PlaceholderText = orig
			end
			if lang ~= "pt" then
				applyPh(any)
			end
		else
			local orig = src[o]
			if orig and shown[o] ~= nil and shown[o] == any.Text then
				shown[o] = nil
				any.Text = orig
			end
			if lang ~= "pt" then
				applyText(any)
			end
		end
	end
	if L.onChange then
		L.onChange(lang)
	end
end
L.onChange = nil :: ((string) -> ())?

-- palpite inicial pelo idioma da conta Roblox (até o jogador escolher)
function L.guess(localeId: string?): string
	local id = string.lower(localeId or "")
	local two = string.sub(id, 1, 2)
	if two == "pt" or two == "es" then
		return two
	end
	return "en"
end

return L
