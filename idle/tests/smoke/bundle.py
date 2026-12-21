# Junta o Roblox falso (mock do 7x Kingdom), os módulos do Hamster Herói e o teste num único arquivo Luau.
# Uso: python3 bundle.py saida.luau
import os, sys
here = os.path.dirname(os.path.abspath(__file__))
src = os.path.join(here, '..', '..', 'src')
mock = open(os.path.join(here, '..', '..', '..', 'roblox', 'tests', 'smoke', 'mock.luau')).read()
# sinais e métodos que o 7x não usava
mock = mock.replace('TextBoxFocusReleased = true }', 'TextBoxFocusReleased = true, Ended = true, MouseButton1Down = true, MouseButton1Up = true }')
assert 'Ended = true' in mock
mods = {
    'Shared/Data': 'shared/Data.luau', 'Shared/Idle': 'shared/Idle.luau',
    'Client/Atlas': 'client/Atlas.luau', 'Client/Assets': 'client/Assets.luau', 'Client/Ui': 'client/Ui.luau',
    'Client/Battle': 'client/Battle.luau', 'Client/Main': 'client/Main.client.luau', 'Server/Main': 'server/Main.server.luau',
}
out = [mock, '''
function Methods:FireClient(p, ...) self.OnClientEvent:Fire(...) end
function Methods:AddItem() end
function Methods:GetPlayers() local t = {} for _, c in rawget(self, "_kids") do table.insert(t, c) end return t end
function Methods:BindToClose(f) BIND_CLOSE = f end
function Methods:Kick(msg) report("Kick: " .. tostring(msg)) end
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local SSS = game:GetService("ServerScriptService")
local roots = { Shared = RS:WaitForChild("Shared"), Client = SPS:WaitForChild("Client"), Server = SSS:WaitForChild("Server") }
local loaders, cache = {}, {}
local function mkScript(path)
	local parts = string.split(path, "/")
	local m = Instance.new("ModuleScript")
	m.Name = parts[#parts]
	m.Parent = roots[parts[1]]
	m:SetAttribute("__mod", path)
	return m
end
local function require(m)
	local key = m:GetAttribute("__mod")
	assert(key, "require de algo que não é módulo: " .. tostring(m))
	if cache[key] == nil then cache[key] = loaders[key]() end
	return cache[key]
end
local scripts = {}
-- relógio que o teste controla (os é só leitura no Luau)
OS_FAKE = setmetatable({}, { __index = os })
''']
for k in mods:
    out.append(f'scripts["{k}"] = mkScript("{k}")\n')
for k, f in mods.items():
    body = open(os.path.join(src, f)).read()
    out.append(f'loaders["{k}"] = function()\nlocal script = scripts["{k}"]\nlocal os = OS_FAKE\n{body}\nend\n')
out.append(open(os.path.join(here, 'smoke.luau')).read())
open(sys.argv[1], 'w').write(''.join(out))
