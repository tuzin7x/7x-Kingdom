do
-- ======================================================================
-- Ponte entre o jogo e o navegador (versão web).
-- O navegador chama: boot(texto), frame(texto) a cada quadro, save() de tempos em tempos.
-- frame devolve em JSON só o que mudou na tela (instâncias novas, propriedades, removidas).
-- ======================================================================
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")
UIS.TouchEnabled = true
UIS.MouseEnabled = false
UIS.KeyboardEnabled = false
Methods.IsStudio = function()
	return false
end

-- ---------- JSON (estado salvo e textos) ----------
local function jesc(str: string): string
	return (string.gsub(str, '[%c"\\]', function(c)
		if c == "\n" then
			return "\\n"
		elseif c == '"' then
			return '\\"'
		elseif c == "\\" then
			return "\\\\"
		elseif c == "\t" then
			return "\\t"
		elseif c == "\r" then
			return ""
		end
		return string.format("\\u%04x", string.byte(c))
	end))
end
local function jnum(x: number): string
	if x ~= x or x == math.huge or x == -math.huge then
		return "0"
	end
	if x == math.floor(x) and math.abs(x) < 1e15 then
		return string.format("%d", x)
	end
	return string.format("%.6g", x)
end
local function encode(v, out)
	local t = type(v)
	if t == "table" then
		local n = #v
		local isArr = n > 0 or next(v) == nil
		if isArr then
			table.insert(out, "[")
			for i = 1, n do
				if i > 1 then
					table.insert(out, ",")
				end
				encode(v[i], out)
			end
			table.insert(out, "]")
		else
			table.insert(out, "{")
			local first = true
			for k, x in v do
				local tx = type(x)
				if tx ~= "function" and tx ~= "userdata" and tx ~= "thread" then
					if not first then
						table.insert(out, ",")
					end
					first = false
					table.insert(out, '"' .. jesc(tostring(k)) .. '":')
					encode(x, out)
				end
			end
			table.insert(out, "}")
		end
	elseif t == "string" then
		table.insert(out, '"' .. jesc(v) .. '"')
	elseif t == "number" then
		table.insert(out, jnum(v))
	elseif t == "boolean" then
		table.insert(out, v and "true" or "false")
	else
		table.insert(out, "null")
	end
end
local function jsonEncode(v): string
	local out = {}
	encode(v, out)
	return table.concat(out)
end
local function jsonDecode(str: string)
	local i = 1
	local function ws()
		i = string.find(str, "[^ \t\r\n]", i) or #str + 1
	end
	local val
	local function strv()
		local out = {}
		i += 1
		while true do
			local a, b = string.find(str, '["\\]', i)
			if not a then
				error("JSON: texto sem fim")
			end
			table.insert(out, string.sub(str, i, a - 1))
			if string.sub(str, a, a) == '"' then
				i = a + 1
				break
			end
			local e = string.sub(str, a + 1, a + 1)
			if e == "u" then
				local code = tonumber(string.sub(str, a + 2, a + 5), 16) or 63
				-- par substituto (emoji)
				if code >= 0xD800 and code <= 0xDBFF and string.sub(str, a + 6, a + 7) == "\\u" then
					local lo = tonumber(string.sub(str, a + 8, a + 11), 16) or 0
					code = 0x10000 + (code - 0xD800) * 0x400 + (lo - 0xDC00)
					i = a + 12
				else
					i = a + 6
				end
				table.insert(out, utf8.char(code))
			else
				local map = { n = "\n", t = "\t", r = "\r", b = "\b", f = "\f" }
				table.insert(out, map[e] or e)
				i = a + 2
			end
		end
		return table.concat(out)
	end
	function val()
		ws()
		local c = string.sub(str, i, i)
		if c == "{" then
			local t = {}
			i += 1
			ws()
			if string.sub(str, i, i) == "}" then
				i += 1
				return t
			end
			while true do
				ws()
				local k = strv()
				ws()
				i += 1 -- :
				t[k] = val()
				ws()
				local d = string.sub(str, i, i)
				i += 1
				if d == "}" then
					return t
				end
			end
		elseif c == "[" then
			local t = {}
			i += 1
			ws()
			if string.sub(str, i, i) == "]" then
				i += 1
				return t
			end
			while true do
				table.insert(t, val())
				ws()
				local d = string.sub(str, i, i)
				i += 1
				if d == "]" then
					return t
				end
			end
		elseif c == '"' then
			return strv()
		elseif string.sub(str, i, i + 3) == "true" then
			i += 4
			return true
		elseif string.sub(str, i, i + 4) == "false" then
			i += 5
			return false
		elseif string.sub(str, i, i + 3) == "null" then
			i += 4
			return nil
		else
			local a, b = string.find(str, "^-?[%d%.eE+-]+", i)
			if not a then
				error("JSON inválido perto de " .. i)
			end
			i = b + 1
			return tonumber(string.sub(str, a, b))
		end
	end
	return val()
end
Methods.JSONEncode = function(_, v)
	return jsonEncode(v)
end
Methods.JSONDecode = function(_, v)
	return jsonDecode(v)
end
Methods.GenerateGUID = function(_, braces)
	local g = string.gsub("xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx", "[xy]", function(c)
		local v = c == "x" and math.random(0, 15) or math.random(8, 11)
		return string.format("%x", v)
	end)
	return braces and "{" .. g .. "}" or g
end
Methods.GetGuiInset = function()
	return Vector2.zero, Vector2.zero
end
local pointerDown = {}
Methods.IsMouseButtonPressed = function()
	return next(pointerDown) ~= nil
end
Methods.GetMouseLocation = function()
	local _, p = next(pointerDown)
	return p or Vector2.zero
end

-- ---------- animações só perto da câmera (as de longe ficam paradas até a câmera chegar) ----------
function WEB_NEAR(o): boolean
	local cf = rawget(o, "_p").CFrame
	if not cf then
		for _, k in rawget(o, "_kids") do
			cf = rawget(k, "_p").CFrame
			if cf then
				break
			end
		end
	end
	if not cf then
		return true
	end
	local cam = workspace.CurrentCamera
	local v, onScreen = cam:WorldToViewportPoint(cf.Position)
	if v.Z > 1100 then
		return false
	end
	local vs = cam.ViewportSize
	return v.Z > -20 and v.X > -vs.X * 0.35 and v.X < vs.X * 1.35 and v.Y > -vs.Y * 0.5 and v.Y < vs.Y * 1.5
end
-- ---------- compras com Robux: só no Roblox ----------
rawset(remotes:WaitForChild("Buy"), "_invoke", function(key)
	return "Compras com Robux só no jogo do Roblox. Aqui é a versão de demonstração."
end)
-- ---------- servidor: o relógio do jogo (como o Main.server, a cada segundo) ----------
local function serverLoop()
	while true do
		task.wait(1)
		local ok, err = pcall(G.tick, s)
		if not ok then
			report("tick: " .. tostring(err))
		end
		local ok2, err2 = pcall(push)
		if not ok2 then
			report("push: " .. tostring(err2))
		end
	end
end

-- ---------- registro do que já foi mandado ao navegador ----------
local SENT = setmetatable({}, { __mode = "k" })
local ROOTS = {}
local SKIPCLS = { LocalScript = true, ModuleScript = true, Script = true, RemoteEvent = true, RemoteFunction = true, BindableEvent = true, BindableFunction = true, Sound = true, SoundGroup = true, Player = true, Camera = true }
local SKIPPROP = { Parent = true, Changed = true, AbsoluteSize = true, AbsolutePosition = true, TextBounds = true, AbsoluteWindowSize = true, AbsoluteCanvasSize = true, Position3 = true }
WANTABS = setmetatable({}, { __mode = "k" })
local oldIndex = Inst.__index
Inst.__index = function(o, k)
	if k == "AbsoluteSize" or k == "AbsolutePosition" or k == "TextBounds" or k == "AbsoluteWindowSize" then
		WANTABS[o] = true
		local v = rawget(o, "_p")[k]
		if v ~= nil then
			return v
		end
		if k == "AbsoluteWindowSize" then
			return rawget(o, "_p").AbsoluteSize or Vector2.zero
		end
		return Vector2.zero
	end
	return oldIndex(o, k)
end
local function rendered(o): boolean
	local x = o
	for _ = 1, 64 do
		if ROOTS[x] then
			return true
		end
		if rawget(x, "_dead") then
			return false
		end
		x = rawget(x, "_p").Parent
		if not x then
			return false
		end
	end
	return false
end

local fmt = string.format
local function n4(x: number): string
	if x ~= x or x == math.huge or x == -math.huge then
		return "0"
	end
	if x == math.floor(x) and math.abs(x) < 1e12 then
		return fmt("%d", x)
	end
	return fmt("%.4f", x)
end
local val
local function seqv(t)
	local out = {}
	for i = 1, #t do
		local s1 = val(t[i])
		table.insert(out, s1 or "null")
	end
	return "[" .. table.concat(out, ",") .. "]"
end
function val(v): string?
	local ty = type(v)
	if ty == "number" then
		return n4(v)
	elseif ty == "string" then
		return '"' .. jesc(v) .. '"'
	elseif ty == "boolean" then
		return v and "true" or "false"
	elseif ty == "table" then
		local mt = getmetatable(v)
		if mt == Inst then
			if SENT[v] then
				return '{"r":' .. rawget(v, "_id") .. "}"
			end
			return nil
		end
		if mt == CF then
			local R, p = rawget(v, "_R"), rawget(v, "_p")
			return fmt("[%.3f,%.3f,%.3f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f]", p.X, p.Y, p.Z, R[1], R[2], R[3], R[4], R[5], R[6], R[7], R[8], R[9])
		end
		if mt == V3 then
			return fmt("[%.3f,%.3f,%.3f]", v.X, v.Y, v.Z)
		end
		if mt == V2 then
			return "[" .. n4(v.X) .. "," .. n4(v.Y) .. "]"
		end
		if mt == C3 then
			return '"#' .. v:ToHex() .. '"'
		end
		if v.__enum then
			return '"' .. v.Name .. '"'
		end
		if v.Fire then
			return nil
		end
		if v.X ~= nil and type(v.X) == "table" and v.X.Scale ~= nil then
			return "[" .. n4(v.X.Scale) .. "," .. n4(v.X.Offset) .. "," .. n4(v.Y.Scale) .. "," .. n4(v.Y.Offset) .. "]"
		end
		if v.Scale ~= nil and v.Offset ~= nil then
			return "[" .. n4(v.Scale) .. "," .. n4(v.Offset) .. "]"
		end
		if v.R ~= nil and v.G ~= nil and v.B ~= nil then
			return '"#' .. Color3.new(v.R, v.G, v.B):ToHex() .. '"'
		end
		if v.__type then
			return '{"t":"' .. v.__type .. '","a":' .. seqv(v) .. "}"
		end
		if #v > 0 then
			return seqv(v)
		end
		return nil
	end
	return nil
end

local outN, outU, outD, outC = {}, {}, {}, {}
local function propsJson(o, keys): string
	local pp = rawget(o, "_p")
	local parts = {}
	if keys then
		for k in keys do
			if not SKIPPROP[k] then
				local v = pp[k]
				if v == nil then
					table.insert(parts, '"' .. k .. '":null')
				else
					local sv = val(v)
					if sv then
						table.insert(parts, '"' .. k .. '":' .. sv)
					end
				end
			end
		end
	else
		for k, v in pp do
			if not SKIPPROP[k] then
				local sv = val(v)
				if sv then
					table.insert(parts, '"' .. k .. '":' .. sv)
				end
			end
		end
	end
	local at = rawget(o, "_attrs")
	if at and at.Bandeira and (not keys or keys.__attr) then
		table.insert(parts, '"_fl":"' .. jesc(tostring(at.Bandeira)) .. '"')
	end
	return "{" .. table.concat(parts, ",") .. "}"
end
local function sendFull(o)
	if SENT[o] then
		return
	end
	local cl = rawget(o, "_c")
	if SKIPCLS[cl] then
		return
	end
	local par = rawget(o, "_p").Parent
	SENT[o] = true
	table.insert(outN, "[" .. rawget(o, "_id") .. ',"' .. cl .. '",' .. (par and rawget(par, "_id") or 0) .. "," .. propsJson(o, nil) .. "]")
	for _, k in rawget(o, "_kids") do
		sendFull(k)
	end
end
local function unsend(o)
	if not SENT[o] then
		return
	end
	SENT[o] = nil
	for _, k in rawget(o, "_kids") do
		unsend(k)
	end
end
WEBBUF = buffer.create(52 * 4096)
WEBBUF_N = 0
local function flush()
	WEBBUF_N = 0
	local chg = CHG
	CHG = {}
	-- primeiro o que saiu da tela; depois o que entrou (pais antes dos filhos) e o que mudou
	local newcomers = {}
	for o, keys in chg do
		if SKIPCLS[rawget(o, "_c")] then
			continue
		end
		if ROOTS[o] then
			keys.Parent = nil
			table.insert(outU, "[" .. rawget(o, "_id") .. ",-1," .. propsJson(o, keys) .. "]")
			continue
		end
		-- caminho rápido: peça já na tela que só mudou de CFrame (a maioria das animações): vai em binário
		if SENT[o] and keys.CFrame and not keys.Parent and not rawget(o, "_dead") and next(keys, next(keys)) == nil then
			local v = rawget(o, "_p").CFrame
			local R, p = rawget(v, "_R"), rawget(v, "_p")
			local at = WEBBUF_N * 52
			if at + 52 > buffer.len(WEBBUF) then
				local nb = buffer.create(buffer.len(WEBBUF) * 2)
				buffer.copy(nb, 0, WEBBUF, 0, at)
				WEBBUF = nb
			end
			local B = WEBBUF
			local wf = buffer.writef32
			wf(B, at, rawget(o, "_id"))
			wf(B, at + 4, p.X)
			wf(B, at + 8, p.Y)
			wf(B, at + 12, p.Z)
			wf(B, at + 16, R[1])
			wf(B, at + 20, R[2])
			wf(B, at + 24, R[3])
			wf(B, at + 28, R[4])
			wf(B, at + 32, R[5])
			wf(B, at + 36, R[6])
			wf(B, at + 40, R[7])
			wf(B, at + 44, R[8])
			wf(B, at + 48, R[9])
			WEBBUF_N += 1
			continue
		end
		local vis
		if SENT[o] and not keys.Parent then
			vis = not rawget(o, "_dead")
		else
			vis = not rawget(o, "_dead") and rendered(o)
		end
		if not vis then
			if SENT[o] then
				table.insert(outD, tostring(rawget(o, "_id")))
				unsend(o)
			end
		elseif not SENT[o] then
			table.insert(newcomers, o)
		else
			local pk = ""
			if keys.Parent then
				local par = rawget(o, "_p").Parent
				if par and not SENT[par] and not ROOTS[par] then
					-- pai ainda não mandado: vai junto com ele
					table.insert(outD, tostring(rawget(o, "_id")))
					unsend(o)
					table.insert(newcomers, o)
					continue
				end
				pk = tostring(par and rawget(par, "_id") or 0)
			end
			table.insert(outU, "[" .. rawget(o, "_id") .. "," .. (pk == "" and "-1" or pk) .. "," .. propsJson(o, keys) .. "]")
		end
	end
	for _, o in newcomers do
		if not SENT[o] then
			-- sobe até o primeiro ancestral já mandado; manda a partir do filho dele
			local top = o
			while true do
				local par = rawget(top, "_p").Parent
				if not par or ROOTS[par] or SENT[par] then
					break
				end
				top = par
			end
			sendFull(top)
		end
	end
end

-- ---------- entradas do navegador ----------
local function mkInput(kind, x, y, z, state)
	return {
		UserInputType = Enum.UserInputType[kind],
		UserInputState = Enum.UserInputState[state],
		Position = Vector3.new(x, y, z or 0),
		Delta = Vector3.zero,
		KeyCode = Enum.KeyCode.Unknown,
	}
end
local touches = {}
local byId = ALLINST
local function fireBtn(o, name, ...)
	local sg = rawget(rawget(o, "_p"), name)
	if sg and type(sg) == "table" and sg.Fire then
		sg:Fire(...)
	end
end
local termsUsed = 0
local function applyInput(line: string)
	local op, rest = string.match(line, "^(%a+) ?(.*)$")
	if not op then
		return
	end
	if op == "b" or op == "m" or op == "e" then
		local id, x, y, gp = string.match(rest, "^(%S+) (%S+) (%S+) ?(%S*)")
		x, y = tonumber(x) or 0, tonumber(y) or 0
		local gpb = gp == "1"
		if op == "b" then
			local io = mkInput("Touch", x, y, 0, "Begin")
			touches[id] = io
			pointerDown[id] = Vector2.new(x, y)
			UIS.InputBegan:Fire(io, gpb)
			UIS.TouchStarted:Fire(io, gpb)
		else
			local io = touches[id]
			if not io then
				return
			end
			local old = io.Position
			io.Position = Vector3.new(x, y, 0)
			io.Delta = io.Position - old
			if op == "m" then
				io.UserInputState = Enum.UserInputState.Change
				pointerDown[id] = Vector2.new(x, y)
				UIS.InputChanged:Fire(io, gpb)
				UIS.TouchMoved:Fire(io, gpb)
			else
				io.UserInputState = Enum.UserInputState.End
				touches[id] = nil
				pointerDown[id] = nil
				UIS.InputEnded:Fire(io, gpb)
				UIS.TouchEnded:Fire(io, gpb)
			end
		end
	elseif op == "w" then
		local dz, x, y = string.match(rest, "^(%S+) (%S+) (%S+)")
		UIS.InputChanged:Fire(mkInput("MouseWheel", tonumber(x) or 0, tonumber(y) or 0, tonumber(dz) or 0, "Change"), false)
	elseif op == "p" then
		-- pinça: estado (Begin/Change/End) e escala
		local st, sc, x, y = string.match(rest, "^(%a+) (%S+) ?(%S*) ?(%S*)")
		local list = { Vector2.new(tonumber(x) or 0, tonumber(y) or 0) }
		UIS.TouchPinch:Fire(list, tonumber(sc) or 1, 0, Enum.UserInputState[st], false)
	elseif op == "c" then
		local o = byId[tonumber(rest) or -1]
		if o and not rawget(o, "_dead") then
			if rawget(o, "_p").Active ~= false or true then
				fireBtn(o, "MouseButton1Down", 0, 0)
				fireBtn(o, "MouseButton1Up", 0, 0)
				fireBtn(o, "MouseButton1Click")
				local io = mkInput("Touch", 0, 0, 0, "End")
				fireBtn(o, "Activated", io, 1)
			end
		end
	elseif op == "gd" or op == "gu" then
		-- toque começou/terminou em cima de um elemento (InputBegan/InputEnded do próprio GuiObject)
		local id, x, y = string.match(rest, "^(%S+) (%S+) (%S+)")
		local o = byId[tonumber(id) or -1]
		if o and not rawget(o, "_dead") then
			local io = mkInput("Touch", tonumber(x) or 0, tonumber(y) or 0, 0, op == "gd" and "Begin" or "End")
			if op == "gd" then
				fireBtn(o, "MouseButton1Down", tonumber(x) or 0, tonumber(y) or 0)
				fireBtn(o, "InputBegan", io)
			else
				fireBtn(o, "MouseButton1Up", tonumber(x) or 0, tonumber(y) or 0)
				fireBtn(o, "InputEnded", io)
			end
		end
	elseif op == "s" then
		local id, x, y = string.match(rest, "^(%S+) (%S+) (%S+)")
		local o = byId[tonumber(id) or -1]
		if o then
			local v = Vector2.new(tonumber(x) or 0, tonumber(y) or 0)
			local pp = rawget(o, "_p")
			local old = pp.CanvasPosition
			if not old or (old - v).Magnitude > 0.5 then
				o.CanvasPosition = v
				-- o navegador já está nessa rolagem: não precisa voltar
				if CHG[o] then
					CHG[o].CanvasPosition = nil
					if next(CHG[o]) == nil then
						CHG[o] = nil
					end
				end
			end
		end
	elseif op == "t" then
		local id, txt = string.match(rest, "^(%S+) ?(.*)$")
		local o = byId[tonumber(id) or -1]
		if o then
			o.Text = (string.gsub(txt or "", "\\n", "\n"))
		end
	elseif op == "f" then
		local id, enter = string.match(rest, "^(%S+) (%S+)")
		local o = byId[tonumber(id) or -1]
		if o then
			fireBtn(o, "FocusLost", enter == "1", nil)
		end
	elseif op == "fo" then
		local o = byId[tonumber(rest) or -1]
		if o then
			fireBtn(o, "Focused")
		end
	elseif op == "a" then
		-- medidas reais do elemento na tela (AbsoluteSize/AbsolutePosition/TextBounds)
		local id, ax, ay, sx, sy, tx, ty = string.match(rest, "^(%S+) (%S+) (%S+) (%S+) (%S+) ?(%S*) ?(%S*)")
		local o = byId[tonumber(id) or -1]
		if o then
			local pp = rawget(o, "_p")
			local pos = Vector2.new(tonumber(ax) or 0, tonumber(ay) or 0)
			local size = Vector2.new(tonumber(sx) or 0, tonumber(sy) or 0)
			local function setq(k, v)
				local old = pp[k]
				if old ~= nil and getmetatable(old) == V2 and (old - v).Magnitude < 0.5 then
					return
				end
				pp[k] = v
				local sigs = rawget(o, "_psig")
				if sigs[k] then
					sigs[k]:Fire()
				end
			end
			setq("AbsolutePosition", pos)
			setq("AbsoluteSize", size)
			if tx and tx ~= "" then
				setq("TextBounds", Vector2.new(tonumber(tx) or 0, tonumber(ty) or 0))
			end
		end
	elseif op == "v" then
		local w, h = string.match(rest, "^(%S+) (%S+)")
		local vs = Vector2.new(tonumber(w) or 844, tonumber(h) or 390)
		workspace.CurrentCamera.ViewportSize = vs
		for _, sg in Players.LocalPlayer.PlayerGui:GetChildren() do
			rawget(sg, "_p").AbsoluteSize = vs
		end
	end
end

-- ---------- quadro ----------
local lastTerr = 0
local lastCam = ""
local frameNo = 0
local function camJson(): string
	local c = workspace.CurrentCamera
	local cfv = val(c.CFrame or CFrame.new()) or "[]"
	return '"cam":{"c":' .. cfv .. ',"fov":' .. n4(c.FieldOfView or 70) .. "}"
end
local function lightJson(): string
	local pp = rawget(Lighting, "_p")
	return '"light":{"clock":' .. n4(pp.ClockTime or 14) .. ',"bright":' .. n4(pp.Brightness or 2.6) .. ',"amb":' .. (val(pp.Ambient) or "null") .. ',"oamb":' .. (val(pp.OutdoorAmbient) or "null") .. ',"exp":' .. n4(pp.ExposureCompensation or 0) .. "}"
end
local function terrJson(): string?
	if #TERRAIN_OPS == lastTerr then
		return nil
	end
	local terr = {}
	for idx = lastTerr + 1, #TERRAIN_OPS do
		local op = TERRAIN_OPS[idx]
		if op.cf then
			table.insert(terr, '{"k":"' .. op.k .. '","s":' .. val(op.size) .. ',"c":' .. val(op.cf) .. ',"m":"' .. tostring(op.m) .. '"}')
		else
			table.insert(terr, '{"k":"ball","p":' .. val(op.p) .. ',"r":' .. n4(op.r) .. ',"m":"' .. tostring(op.m) .. '"}')
		end
	end
	local first = lastTerr == 0
	lastTerr = #TERRAIN_OPS
	local tc = {}
	for k, c in TERRAIN_COLORS do
		table.insert(tc, '"' .. tostring(k) .. '":"' .. c:ToHex() .. '"')
	end
	return '"terr":{"add":[' .. table.concat(terr, ",") .. '],"reset":' .. (first and "true" or "false") .. ',"col":{' .. table.concat(tc, ",") .. "}}"
end
local function absList(): string
	local ids = {}
	for o in WANTABS do
		if SENT[o] then
			table.insert(ids, tostring(rawget(o, "_id")))
		end
	end
	return '"abs":[' .. table.concat(ids, ",") .. "]"
end

local function result(): string
	flush()
	local parts = {
		'"cn":' .. WEBBUF_N, -- primeiro: quem lê o binário acha sem ler o resto
		'"t":' .. n4(CLOCK),
		'"n":[' .. table.concat(outN, ",") .. "]",
		'"u":[' .. table.concat(outU, ",") .. "]",
		'"d":[' .. table.concat(outD, ",") .. "]",
		camJson(),
		absList(),
	}
	if frameNo % 15 == 0 then
		table.insert(parts, lightJson())
	end
	local tj = terrJson()
	if tj then
		table.insert(parts, tj)
	end
	if #errors > 0 then
		local es = {}
		for _, e in errors do
			table.insert(es, '"' .. jesc(e) .. '"')
		end
		table.insert(parts, '"err":[' .. table.concat(es, ",") .. "]")
		table.clear(errors)
	end
	table.clear(outN)
	table.clear(outU)
	table.clear(outD)
	table.clear(outC)
	return "{" .. table.concat(parts, ",") .. "}"
end

local booted = false
-- boot("largura altura\nnome1,nome2,...(arte)\n{save json}")
function boot(arg: string): string
	local w, h, rest = string.match(arg, "^(%S+) (%S+)\n(.*)$")
	local arteLine, saveJson = string.match(rest or "", "^([^\n]*)\n?(.*)$")
	local vs = Vector2.new(tonumber(w) or 844, tonumber(h) or 390)
	workspace.CurrentCamera.ViewportSize = vs
	local ids = require(scripts["Shared/ImageIds"])
	for n in string.gmatch(arteLine or "", "[^,]+") do
		ids[n] = "arte:" .. n
	end
	-- jogo salvo no navegador
	if saveJson and #saveJson > 2 then
		local ok, data = pcall(jsonDecode, saveJson)
		if ok and type(data) == "table" and data.world then
			local ok2, st = pcall(G.migrate, data)
			if ok2 and st then
				for k in s do
					s[k] = nil
				end
				for k, v in st do
					s[k] = v
				end
			else
				report("save: " .. tostring(st))
			end
		elseif not ok then
			report("save ilegível: " .. tostring(data))
		end
	else
		-- conta nova: começa do zero, como no Roblox
		local fresh = G.newState("Comandante", 1)
		for k in s do
			s[k] = nil
		end
		for k, v in fresh do
			s[k] = v
		end
	end
	s.uid = 1
	s._titles = nil
	s.settings = s.settings or {}
	if s.settings.fx == nil then
		s.settings.fx = false
	end
	pcall(G.tick, s)
	ROOTS[workspace] = true
	ROOTS[Players.LocalPlayer.PlayerGui] = true
	ROOTS[Lighting] = true
	for r in ROOTS do
		SENT[r] = true
	end
	local ok, e = pcall(loaders["Client/Main"])
	if not ok then
		report("Main: " .. tostring(e))
	end
	push()
	task.spawn(serverLoop)
	booted = true
	return '{"ws":' .. rawget(workspace, "_id") .. ',"gui":' .. rawget(Players.LocalPlayer.PlayerGui, "_id") .. ',"light":' .. rawget(Lighting, "_id") .. "}"
end

local stepped = RunService.Stepped
function frame(arg: string): string
	frameNo += 1
	local nl = string.find(arg, "\n", 1, true)
	local dt = tonumber(nl and string.sub(arg, 1, nl - 1) or arg) or (1 / 60)
	dt = math.clamp(dt, 0, 0.25)
	if nl then
		for line in string.gmatch(string.sub(arg, nl + 1), "[^\n]+") do
			local ok, e = pcall(applyInput, line)
			if not ok then
				report("entrada: " .. tostring(e))
			end
		end
	end
	runDeferred()
	CLOCK += dt
	local t0 = realos.clock()
	stepTimers()
	stepTweens()
	stepped:Fire(CLOCK, dt)
	RunService.RenderStepped:Fire(dt)
	RunService.Heartbeat:Fire(dt)
	runDeferred()
	local t1 = realos.clock()
	local r = result()
	PROF_GAME = (PROF_GAME or 0) + t1 - t0
	PROF_BRIDGE = (PROF_BRIDGE or 0) + realos.clock() - t1
	return r
end

function save(_: string): string
	local snap = {}
	for k, v in s do
		if type(k) == "string" and string.sub(k, 1, 1) ~= "_" and k ~= "receipts" then
			snap[k] = v
		end
	end
	snap.receipts = s.receipts
	local ok, out = pcall(jsonEncode, snap)
	if not ok then
		report("save: " .. tostring(out))
		return ""
	end
	return out
end

-- recomeçar do zero (botão no menu do navegador)
function reset(_: string): string
	return "ok"
end

end
