# Junta a arte 3D (art3d/montar.py) em folhas de 1024x1024 para o Roblox e gera o mapa em Luau.
#   S1, S2, ... = desenhos (comandantes, tropas, veículos, ícones);  B1, B2 = cenários.
# Uso: python3 idle/art3d/atlas.py   (gera idle/assets/*.png e idle/src/client/Atlas.luau)
import os
import subprocess
import sys
import tempfile

from PIL import Image

aqui = os.path.dirname(os.path.abspath(__file__))
raiz = os.path.join(aqui, '..')
tmp = tempfile.mkdtemp()
subprocess.run([sys.executable, os.path.join(aqui, 'montar.py'), tmp], check=True, stdout=subprocess.DEVNULL)
nomes = sorted(n[:-4] for n in os.listdir(tmp) if n.endswith('.png'))
ims = {n: Image.open(os.path.join(tmp, n + '.png')).convert('RGBA') for n in nomes}

# tamanho máximo de cada tipo no Roblox (o jogo desenha em até ~2x isso em telas grandes)
CAIXA = [('cmdr_', 96, 136), ('unit_', 150, 116), ('pet_', 120, 84), ('boss_', 110, 80), ('icon_gold', 48, 48),
         ('icon_gem', 48, 48), ('icon_seed', 48, 48), ('icon_xp', 48, 48), ('icon_power', 48, 48), ('icon_speed', 48, 48),
         ('icon_', 56, 56), ('skill_', 72, 72), ('chest_', 96, 96), ('dock_', 64, 64)]
FORA = ('ui_',)


def caixa(n):
    if n.startswith('mob_'):
        return (220, 140) if n.endswith('_4') else (130, 112)
    for p, w, h in CAIXA:
        if n.startswith(p):
            return w, h
    return 96, 96


out = {}
# cenários: 512 px de largura, longe + perto de cada região um sobre o outro, 2 colunas por folha
bgs = sorted({n.rsplit('_', 1)[0] for n in nomes if n.startswith('bg_')})
folhas_b = []
for i, reg in enumerate(bgs):
    k, col = divmod(i, 4)
    if col == 0:
        folhas_b.append(Image.new('RGBA', (1024, 1024), (0, 0, 0, 0)))
    x, y = (col % 2) * 512, (col // 2) * 512
    for parte in ('far', 'near'):
        im = ims[f'{reg}_{parte}']
        im = im.resize((512, round(im.height * 512 / im.width)), Image.LANCZOS)
        folhas_b[k].paste(im, (x, y))
        out[f'{reg}_{parte}'] = (f'B{k + 1}', x, y, im.width, im.height)
        y += im.height
    assert y <= (col // 2 + 1) * 512 + 1, 'cenário não cabe'

# desenhos: prateleiras por altura em várias folhas
sp = []
for n in nomes:
    if n.startswith('bg_') or n.startswith(FORA):
        continue
    im = ims[n]
    w, h = caixa(n)
    k = min(1.0, w / im.width, h / im.height)
    if k < 1:
        im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    sp.append((n, im))
sp.sort(key=lambda t: (-t[1].height, t[0]))
folhas_s = [Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))]
x = y = prat = 0
for n, im in sp:
    w, h = im.size
    if x + w > 1024:
        x, y, prat = 0, y + prat + 2, 0
    if y + h > 1024:
        folhas_s.append(Image.new('RGBA', (1024, 1024), (0, 0, 0, 0)))
        x = y = prat = 0
    folhas_s[-1].paste(im, (x, y))
    out[n] = (f'S{len(folhas_s)}', x, y, w, h)
    x += w + 2
    prat = max(prat, h)

ad = os.path.join(raiz, 'assets')
os.makedirs(ad, exist_ok=True)
for f in os.listdir(ad):
    if f.endswith('.png'):
        os.remove(os.path.join(ad, f))
for i, f in enumerate(folhas_s):
    f.save(os.path.join(ad, f'S{i + 1}.png'), optimize=True)
for i, f in enumerate(folhas_b):
    f.save(os.path.join(ad, f'B{i + 1}.png'), optimize=True)
linhas = ['-- Gerado por idle/art3d/atlas.py: onde cada desenho está nas folhas de idle/assets (S1.png, B1.png...).',
          '-- Não edite à mão. { folha, x, y, largura, altura }', 'return {']
for n in sorted(out):
    s, x, y, w, h = out[n]
    linhas.append(f'\t{n} = {{ "{s}", {x}, {y}, {w}, {h} }},')
linhas.append('}')
open(os.path.join(raiz, 'src', 'client', 'Atlas.luau'), 'w').write('\n'.join(linhas) + '\n')
print('ok', len(out), 'desenhos em', len(folhas_s), 'folhas de desenhos e', len(folhas_b), 'de cenários')
