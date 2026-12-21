# Junta toda a arte em 2 folhas (para subir só 2 imagens no Roblox) e gera o mapa em Luau.
# Uso: python3 idle/art/atlas.py   (gera idle/assets/sprites.png, idle/assets/backgrounds.png e src/client/Atlas.luau)
import os, sys, subprocess, tempfile
from PIL import Image

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.join(here, '..')
tmp = tempfile.mkdtemp()
subprocess.run([sys.executable, os.path.join(here, 'build.py'), tmp], check=True, stdout=subprocess.DEVNULL)
names = sorted(n[:-4] for n in os.listdir(tmp) if n.endswith('.png'))
ims = {n: Image.open(os.path.join(tmp, n + '.png')).convert('RGBA') for n in names}

out = {}
# fundos: 256x144 cada, 4 por linha
bgs = [n for n in names if n.startswith('bg_')]
bg = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))
for i, n in enumerate(bgs):
    x, y = (i % 4) * 256, (i // 4) * 144
    bg.paste(ims[n], (x, y))
    out[n] = ('B', x, y, 256, 144)
assert (len(bgs) + 3) // 4 * 144 <= 1024

# sprites: prateleiras por altura, com 1 px de folga
sp = [n for n in names if not n.startswith('bg_')]
sp.sort(key=lambda n: (-ims[n].height, n))
sheet = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))
x = y = shelf = 0
for n in sp:
    w, h = ims[n].size
    if x + w > 1024:
        x, y, shelf = 0, y + shelf + 1, 0
    sheet.paste(ims[n], (x, y))
    out[n] = ('S', x, y, w, h)
    x += w + 1
    shelf = max(shelf, h)
used = y + shelf
assert used <= 1024, 'folha de sprites cheia'
sheet = sheet.crop((0, 0, 1024, used))

ad = os.path.join(root, 'assets')
os.makedirs(ad, exist_ok=True)
sheet.save(os.path.join(ad, 'sprites.png'))
bg.save(os.path.join(ad, 'backgrounds.png'))
lines = ['-- Gerado por idle/art/atlas.py: onde cada desenho está nas folhas sprites.png (S) e backgrounds.png (B).',
         '-- Não edite à mão. { folha, x, y, largura, altura }', 'return {']
for n in sorted(out):
    s, x, y, w, h = out[n]
    lines.append(f'\t{n} = {{ "{s}", {x}, {y}, {w}, {h} }},')
lines.append('}')
cd = os.path.join(root, 'src', 'client')
os.makedirs(cd, exist_ok=True)
open(os.path.join(cd, 'Atlas.luau'), 'w').write('\n'.join(lines) + '\n')
print('ok', len(out), 'desenhos; folha de sprites com', used, 'px de altura')
