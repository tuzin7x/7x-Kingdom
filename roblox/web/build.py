# Monta a versão web do 7x Kingdom: o código Luau de verdade do jogo + um "Roblox" mínimo (runtime.luau)
# + o servidor simulado (tests/smoke/server.luau) + a ponte com o navegador (host.luau).
# Uso: python3 web/build.py pasta_saida [pasta_com_luau.js_e_luau.wasm]
import os, sys, shutil, glob, json, importlib.util

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.join(here, '..')
src = os.path.join(root, 'src')
out_dir = sys.argv[1]
wasm_dir = sys.argv[2] if len(sys.argv) > 2 else None
os.makedirs(out_dir, exist_ok=True)

# a lista de módulos é a mesma do teste de fumaça (tests/smoke/bundle.py)
bp = os.path.join(root, 'tests', 'smoke', 'bundle.py')
code = open(bp).read()
start = code.index('mods = {')
end = code.index("out = [open(")
ns = {'os': os, 'src': src, '__file__': bp}
exec(code[start:end], ns)
mods = ns['mods']

out = [open(os.path.join(here, 'runtime.luau')).read()]
out.append('''
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local roots = { Shared = RS:WaitForChild("Shared"), Client = SPS:WaitForChild("Client") }
local loaders, cache = {}, {}
local function mkScript(path)
	local parts = string.split(path, "/")
	local parent = roots[parts[1]]
	for i = 2, #parts - 1 do parent = parent:WaitForChild(parts[i]) end
	local m = Instance.new("ModuleScript")
	m.Name = parts[#parts]
	m.Parent = parent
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
for k in mods:
    out.append(f'scripts["{k}"] = mkScript("{k}")\n')
# ajustes só da versão web (o jogo passa a 30 passos por segundo; as animações rodam em todos e
# só perto da câmera)
WEB_PATCH = {
    'Client/Anim': [('if Anim.lite and frame % 2 == 1 then', 'if false then'),
                    ('e.vis = shown(e.p, e.p.Position)', 'e.vis = shown(e.p, e.p.Position) and WEB_NEAR(e.p)'),
                    ('mv.vis = shown(mv.m, mv.m:GetPivot().Position)', 'mv.vis = shown(mv.m, mv.m:GetPivot().Position) and WEB_NEAR(mv.m)')],
    'Client/CityLife': [('if Anim.lite and frame % 2 == 1 then', 'if false then')],
}
for k, f in mods.items():
    body = open(os.path.join(src, f)).read()
    for a, b in WEB_PATCH.get(k, []):
        assert a in body, (k, a)
        body = body.replace(a, b)
    out.append(f'loaders["{k}"] = function()\nlocal script = scripts["{k}"]\n{body}\nend\n')
server = open(os.path.join(root, 'tests', 'smoke', 'server.luau')).read()
# na web não é o Studio: sem Painel do Dono nem aviso de "modo de teste"
server = server.replace('snap.studio = true', 'snap.studio = false')
server = server.replace('s = G.newState("Teste")', 's = G.newState("Comandante", 1)')
out.append(server)
out.append(open(os.path.join(here, 'host.luau')).read())
open(os.path.join(out_dir, 'jogo.txt'), 'w').write(''.join(out))

# arte pintada (PNG) e retratos dos comandantes
arte = []
for d in [os.path.join(root, 'tools', 'arte', 'png'), os.path.join(root, 'tools', 'blender', 'retratos', 'png')]:
    for f in sorted(glob.glob(os.path.join(d, '*.png'))):
        n = os.path.basename(f)[:-4]
        os.makedirs(os.path.join(out_dir, 'arte'), exist_ok=True)
        shutil.copyfile(f, os.path.join(out_dir, 'arte', n + '.png'))
        arte.append(n)
for n in ['br', 'us', 'su', 'uk', 'fr', 'ru', 'tr', 'vn', 'fi']:
    f = os.path.join(root, 'assets', 'bandeiras', n + '.png')
    if os.path.exists(f):
        os.makedirs(os.path.join(out_dir, 'bandeiras'), exist_ok=True)
        shutil.copyfile(f, os.path.join(out_dir, 'bandeiras', n + '.png'))
json.dump(sorted(set(arte)), open(os.path.join(out_dir, 'arte.json'), 'w'))
for f in ['index.html', 'app.js', 'motor.js']:
    p = os.path.join(here, f)
    if os.path.exists(p):
        shutil.copyfile(p, os.path.join(out_dir, f))
if wasm_dir:
    for f in ['luau.js', 'luau.wasm']:
        shutil.copyfile(os.path.join(wasm_dir, f), os.path.join(out_dir, f))
print('ok', len(mods), 'módulos,', len(arte), 'artes')
