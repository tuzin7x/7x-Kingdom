# Gera toda a arte em PNG:  python3 idle/art/build.py pasta_saida
# Saída: hero_<classe>_<quadro>.png, mob_<região>_<i>.png, bg_<região>_<camada>.png, icon_*.png, chest_*.png
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hero import hero, CLASSES, FRAMES
from monsters import make, MOBS
from scenes import region_layers, icon, chest, REGIONS
from powers import skill_icon, pet, SKILL_ICONS, PETS

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
n = 0
for c in CLASSES:
    for f in FRAMES:
        hero(c, f).image().save(os.path.join(out, f'hero_{c}_{f}.png'))
        n += 1
for r in range(len(MOBS)):
    for i in range(4):
        make(r, i).image().save(os.path.join(out, f'mob_{r + 1}_{i + 1}.png'))
        n += 1
for r in range(len(REGIONS)):
    for k, im in region_layers(r).items():
        im.save(os.path.join(out, f'bg_{r + 1}_{k}.png'))
        n += 1
RAMP = ['grey', 'green', 'blue', 'purple', 'gold', 'red']  # cor da peça por raridade
for kind in ('weapon', 'helm', 'armor', 'gloves', 'boots', 'neck', 'ring', 'belt'):
    for ri, ramp in enumerate(RAMP):
        icon(kind, ramp).image().save(os.path.join(out, f'icon_{kind}_{ri + 1}.png'))
        n += 1
for kind in ('gold', 'seed', 'gem', 'xp', 'power', 'arrow', 'orb'):
    icon(kind).image().save(os.path.join(out, f'icon_{kind}.png'))
    n += 1
for lvl in (1, 4, 8):
    chest(lvl).image().save(os.path.join(out, f'chest_{lvl}.png'))
    chest(lvl, True).image().save(os.path.join(out, f'chest_{lvl}_open.png'))
    n += 2
for k in SKILL_ICONS:
    skill_icon(k).image().save(os.path.join(out, f'skill_{k}.png'))
    n += 1
for k in PETS:
    pet(k).image().save(os.path.join(out, f'pet_{k}.png'))
    n += 1
print('ok', n, 'imagens')
