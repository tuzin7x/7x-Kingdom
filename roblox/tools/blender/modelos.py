# 7x Kingdom — modelos 3D feitos no Blender por script (sem interface), para virar MeshPart no Roblox.
# Uso:  python modelos.py <pasta_saida> [nome ...] [--sem-previa]
#   - precisa do módulo bpy (pip install bpy; a versão segue o Python, ex.: bpy 5.3 para Python 3.13)
#   - para cada modelo grava <nome>.fbx (para enviar ao Roblox com tools/enviar_modelos.py) e <nome>.png (prévia)
#   - veículos e peças ficam aqui; os prédios da cidade ficam em predios/*.py (um arquivo por grupo)
#   - convenções (frente em -Y, uma peça por material, 1 unidade = 1 stud): veja base.py
import glob
import importlib.util
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import bloco, caixa, cilindro, juntar, mat, rodar  # noqa: E402

# ---------------------------------------------------------------- modelos
def tanque():
    verde, escuro, metal = mat("verde", "#5d6b3a"), mat("escuro", "#2f3322", 0.8), mat("metal", "#4a4a44", 0.4, 0.6)
    estrela = mat("estrela", "#e8d27a", 0.5)
    caixa("casco", (0, 0, 0.75), (4.2, 2.4, 0.9), verde, 0.12)
    caixa("frente", (2.15, 0, 0.62), (0.6, 2.3, 0.6), verde, 0.1, rot=(0, math.radians(35), 0))
    for lado in (-1, 1):
        caixa("esteira", (0, lado * 1.35, 0.45), (4.6, 0.6, 0.9), escuro, 0.25)
        for i in range(5):
            cilindro("roda", (-1.7 + i * 0.85, lado * 1.66, 0.42), 0.34, 0.12, metal, 14, rot=(math.radians(90), 0, 0))
        caixa("paralama", (0, lado * 1.35, 0.95), (4.4, 0.7, 0.1), verde, 0.04)
    cilindro("torre", (-0.25, 0, 1.55), 1.0, 0.7, verde, 10, bevel=0.1, raio2=0.82)
    caixa("mantelete", (0.75, 0, 1.55), (0.4, 0.7, 0.5), verde, 0.08)
    cilindro("cano", (2.1, 0, 1.6), 0.11, 2.6, metal, 10, rot=(0, math.radians(90), 0))
    cilindro("freio", (3.35, 0, 1.6), 0.17, 0.3, metal, 10, rot=(0, math.radians(90), 0))
    cilindro("escotilha", (-0.45, 0.25, 1.95), 0.28, 0.1, escuro, 10)
    cilindro("estrela", (-0.25, 0.86, 1.55), 0.22, 0.03, estrela, 5, rot=(math.radians(90), 0, 0), bevel=0)
    return juntar("Tanque")

def torre_castelo():
    pedra, pedra2, telhado = mat("pedra", "#cfc4a8", 0.9), mat("pedra2", "#a89c80", 0.9), mat("telhado", "#c23a2e", 0.7)
    madeira, ouro = mat("madeira", "#6b4a2a", 0.8), mat("ouro", "#e0b84a", 0.35, 0.8)
    cilindro("base", (0, 0, 0.5), 2.3, 1.0, pedra2, 16, bevel=0.08)
    cilindro("corpo", (0, 0, 3.5), 2.0, 5.0, pedra, 16, bevel=0.05)
    cilindro("cinta", (0, 0, 6.15), 2.35, 0.35, pedra2, 16, bevel=0.06)
    for i in range(10):
        a = i / 10 * math.tau
        caixa("ameia", (math.cos(a) * 2.15, math.sin(a) * 2.15, 6.6), (0.6, 0.6, 0.6), pedra, 0.06, rot=(0, 0, a))
    cilindro("telhado", (0, 0, 8.4), 2.5, 3.6, telhado, 16, bevel=0.04, raio2=0.0)
    cilindro("mastro", (0, 0, 10.8), 0.06, 1.4, madeira, 6, bevel=0)
    cilindro("ponta", (0, 0, 10.25), 0.22, 0.3, ouro, 8, bevel=0.02)
    for i in range(3):
        a = i / 3 * math.tau + 0.4
        caixa("janela", (math.cos(a) * 2.0, math.sin(a) * 2.0, 3.0 + i * 1.1), (0.25, 0.5, 0.8), madeira, 0.05, rot=(0, 0, a))
    caixa("porta", (2.05, 0, 1.6), (0.3, 1.0, 1.8), madeira, 0.08)
    return juntar("TorreCastelo")

def canhao():
    madeira, metal = mat("madeira", "#7a5230", 0.8), mat("metal", "#3a3a38", 0.4, 0.7)
    caixa("carreta", (0, 0, 0.55), (2.2, 1.0, 0.5), madeira, 0.08)
    caixa("rabo", (-1.5, 0, 0.3), (1.4, 0.5, 0.25), madeira, 0.06, rot=(0, math.radians(-12), 0))
    for lado in (-1, 1):
        cilindro("roda", (0.3, lado * 0.7, 0.6), 0.6, 0.15, madeira, 12, rot=(math.radians(90), 0, 0))
        cilindro("cubo", (0.3, lado * 0.8, 0.6), 0.14, 0.12, metal, 8, rot=(math.radians(90), 0, 0))
    cilindro("cano", (0.7, 0, 1.0), 0.24, 2.6, metal, 12, rot=(0, math.radians(80), 0), raio2=0.17)
    cilindro("boca", (1.95, 0, 1.22), 0.22, 0.2, metal, 12, rot=(0, math.radians(80), 0))
    return juntar("Canhao")

MODELOS = {"tanque": tanque, "torre_castelo": torre_castelo, "canhao": canhao}

# prédios da cidade: cada predios/<grupo>.py tem um dicionário MODELOS com nomes "predio_<tipo>"
# objetos do mapa-múndi: cada mapa/<grupo>.py tem um MODELOS com nomes "mapa_<tipo>"
# estatuetas dos comandantes: herois/herois.py tem um MODELOS com nomes "heroi_<id>"
AQUI = os.path.dirname(os.path.abspath(__file__))
for arq in sorted(glob.glob(os.path.join(AQUI, "predios", "*.py")) + glob.glob(os.path.join(AQUI, "mapa", "*.py"))
                  + glob.glob(os.path.join(AQUI, "herois", "*.py"))):
    nome = os.path.splitext(os.path.basename(arq))[0]
    if nome.startswith("_"):
        continue
    spec = importlib.util.spec_from_file_location(os.path.basename(os.path.dirname(arq)) + "_" + nome, arq)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    MODELOS.update(mod.MODELOS)

if __name__ == "__main__":
    rodar(MODELOS)
