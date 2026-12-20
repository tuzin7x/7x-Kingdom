# junta o mock, os módulos compartilhados e os módulos do servidor (Kingdom, Alliance) com o teste do servidor
import os, sys, re
here = os.path.dirname(os.path.abspath(__file__))
src = os.path.join(here, '..', '..', 'src')
# mesma ordem de módulos compartilhados do bundle do cliente
shared = re.findall(r"'(Shared/[A-Za-z]+)': '(shared/[A-Za-z]+\.luau)'", open(os.path.join(here, 'bundle.py')).read())
mods = dict(shared)
mods['Server/Retry'] = 'server/Retry.luau'
mods['Server/Kingdom'] = 'server/Kingdom.luau'
mods['Server/Alliance'] = 'server/Alliance.luau'
mods['Server/Chronicle'] = 'server/Chronicle.luau'
mods['Server/Badges'] = 'server/Badges.luau'
mods['Server/Titles'] = 'server/Titles.luau'
mods['Server/Flags'] = 'server/Flags.luau'
mods['Server/NationWar'] = 'server/NationWar.luau'
mods['Server/Monument'] = 'server/Monument.luau'
mods['Server/Zeppelin'] = 'server/Zeppelin.luau'
mods['Server/Models3D'] = 'server/Models3D.luau'
out = [open(os.path.join(here, 'mock.luau')).read()]
out.append('''
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local roots = { Shared = RS:WaitForChild("Shared"), Server = SSS:WaitForChild("Server") }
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
''')
for k in mods: out.append(f'scripts["{k}"] = mkScript("{k}")\n')
for k, f in mods.items():
    body = open(os.path.join(src, f)).read()
    out.append(f'loaders["{k}"] = function()\nlocal script = scripts["{k}"]\n{body}\nend\n')
out.append(open(os.path.join(here, 'server_test.luau')).read())
open(sys.argv[1], 'w').write(''.join(out))
