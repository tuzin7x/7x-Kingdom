# Monta a versão web do 7x Kingdom: Linha de Frente: a lógica Luau real (Data + Idle) + a ponte (host.luau),
# o Luau em WebAssembly (reaproveitado de roblox/web) e a arte 3D montada por idle/art3d/montar.py.
# Uso: python3 idle/web/build.py pasta_saida
import os, sys, shutil, subprocess, json

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.join(here, '..')
out = sys.argv[1]
os.makedirs(out, exist_ok=True)


def mod(name):
    src = open(os.path.join(root, 'src', 'shared', name + '.luau')).read()
    return src


data = mod('Data')
idle = mod('Idle').replace('local Data = if script then require(script.Parent.Data) else require("./Data")', 'local Data = __Data')
assert 'local Data = __Data' in idle
bundle = '\n'.join([
    'local __Data = (function()\n' + data + '\nend)()',
    'G = (function()\n' + idle + '\nend)()',
    open(os.path.join(here, 'host.luau')).read(),
])
open(os.path.join(out, 'jogo.txt'), 'w').write(bundle)

wasm = os.path.join(root, '..', 'roblox', 'web')
for f in ('luau.js', 'luau.wasm'):
    shutil.copy(os.path.join(wasm, f), os.path.join(out, f))
for f in ('index.html', 'game.js'):
    shutil.copy(os.path.join(here, f), os.path.join(out, f))

art = os.path.join(out, 'art')
if os.path.isdir(art):
    shutil.rmtree(art)
subprocess.run([sys.executable, os.path.join(root, 'art3d', 'montar.py'), art], check=True)
names = sorted(n[:-4] for n in os.listdir(art) if n.endswith('.png'))
open(os.path.join(out, 'art.json'), 'w').write(json.dumps(names))
print('ok', len(bundle), 'bytes de Luau,', len(names), 'artes')
