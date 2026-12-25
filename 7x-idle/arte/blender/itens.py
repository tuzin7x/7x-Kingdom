# 7x Idle — ícones das peças dos 6 conjuntos (256×256, fundo transparente), com a MESMA geometria do herói:
#   icon_{helm|chest|legs|boots|acc}_{set}.png e icon_weapon_{dps|tank|gun}_{set}.png
# A armadura sai na cor do conjunto; frisos continuam dourados.
# Uso: python3 itens.py <pasta_saida> [set ...] [--pecas helm,chest] [--amostras 32]
import math
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402,F401
from mathutils import Matrix, Vector  # noqa: E402

import _kit as K  # noqa: E402
from _kit import V, cordao, quadro, trs  # noqa: E402
import heroi as HR  # noqa: E402

TAM = 256
SETS = {
    "aco": "#9aa3ad",
    "aguia": "#d9a93c",
    "lobo": "#7fb4d8",
    "escorpiao": "#c98a4a",
    "brasa": "#b8322c",
    "sombra": "#5b3b8c",
}
PECAS = ["helm", "chest", "legs", "boots", "acc", "weapon_dps", "weapon_tank", "weapon_gun"]


def mats_set(sid):
    cor = SETS[sid]
    mt = HR.materiais(cor_arm=cor)
    if sid == "brasa":
        # laca carmim: menos metal, verniz brilhante
        m = mt["arm"]
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Metallic"].default_value = 0.35
        b.inputs["Coat Weight"].default_value = 1.0
        b.inputs["Coat Roughness"].default_value = 0.08
    # metal da arma na cor do conjunto (um pouco mais claro e polido)
    mt["arma_set"] = K.mat("arma_set", cor, 0.2, 1.0, ruido=0.05)
    r, g, bb = (int(cor[i:i + 2], 16) for i in (1, 3, 5))
    escura = "#%02x%02x%02x" % (int(r * 0.7), int(g * 0.7), int(bb * 0.7))
    mt["fita"] = K.mat("fita", escura, 0.65, 0.0, sheen=0.15, coat=0.2)
    return mt


def _apagar(prefixos=(), manter=None):
    for o in list(bpy.context.scene.objects):
        if o.type not in ("MESH", "CURVE"):
            continue
        n = o.name.split(".")[0]
        fora = any(n.startswith(p) for p in prefixos)
        if manter is not None:
            fora = fora or not any(n.startswith(p) for p in manter)
        if fora:
            bpy.data.objects.remove(o, do_unlink=True)


def _heroi(mt, cls="dps"):
    h = HR.Heroi(cls, mt, HR.POSES[cls]["idle"])
    h.giro_braco = {}
    h.capsulas = []
    return h


def peca_helm(mt):
    h = _heroi(mt, "dps")
    h.elmo()
    return dict(yaw=-38, pitch=10)


def peca_chest(mt):
    h = _heroi(mt, "dps")
    h.Mt = Matrix.Identity(4)
    h.tronco()
    for s in (-1, 1):
        h.ombreira(s)
    _apagar(prefixos=("casaco", "pescoco"))
    for o in list(bpy.context.scene.objects):
        if o.name.split(".")[0] == "ombro":
            bpy.data.objects.remove(o, do_unlink=True)
    return dict(yaw=-32, pitch=8)


def _pernas_retas(h):
    h.cls = "dps"
    h.Mb = Matrix.Identity(4)
    HR.PES["_icone"] = [(-0.13, -0.02, -6), (0.13, 0.02, 6)]
    cls = h.cls
    h.cls = "_icone"
    h.pernas()
    h.cls = cls


def peca_legs(mt):
    h = _heroi(mt, "dps")
    _pernas_retas(h)
    with quadro(Matrix.Identity(4)):
        h.cintura()
    _apagar(prefixos=("greva", "bota", "sola", "escarpe", "aba_", "bolsa", "bainha", "joelheira_lame"))
    # corta o que sobrou abaixo do joelho
    return dict(yaw=-30, pitch=8)


def peca_boots(mt):
    h = _heroi(mt, "dps")
    _pernas_retas(h)
    _apagar(prefixos=("bota_cano",), manter=("greva", "bota", "sola", "escarpe"))
    return dict(yaw=-42, pitch=10)


def peca_acc(mt):
    """comenda: estrela de 8 pontas na cor do conjunto, aro e medalhão dourados, fita (frente = -Y)"""
    mo, ms, mf = mt["ouro"], mt["arm"], mt["fita"]
    fr = (math.pi / 2, 0, 0)  # discos e aros virados para a frente
    for k, (r, rr, esp, m, y) in enumerate(((0.11, 0.05, 0.014, ms, 0.0), (0.088, 0.042, 0.012, mo, -0.009))):
        cont = []
        for i in range(16):
            a = i / 16 * math.tau + (math.pi / 8 if k else 0)
            ra = r if i % 2 == 0 else rr
            cont.append((math.cos(a) * ra, math.sin(a) * ra))
        with quadro(trs((0, y, 0))):
            K.chapa("comenda", cont, esp, m, bevel=0.003)
    for i in range(8):
        a = i / 8 * math.tau
        K.esfera("comenda_bola", (math.cos(a) * 0.113, 0, math.sin(a) * 0.113), (0.009, 0.009, 0.009), mo, 12, 8)
    K.cilindro("medalhao", (0, -0.018, 0), 0.047, 0.014, ms, lados=40, rot=fr, bevel=0.003)
    K.toro("medalhao_aro", (0, -0.025, 0), 0.047, 0.0058, mo, rot=fr, seg=40, seg2=8)
    K.toro("medalhao_aro2", (0, -0.026, 0), 0.031, 0.0032, mo, rot=fr, seg=40, seg2=6)
    cont = []
    for i in range(10):
        a = i / 10 * math.tau + math.pi / 2
        ra = 0.026 if i % 2 == 0 else 0.011
        cont.append((math.cos(a) * ra, math.sin(a) * ra))
    with quadro(trs((0, -0.028, 0))):
        K.chapa("medalhao_estrela", cont, 0.006, mo, bevel=0.0015)
    K.esfera("medalhao_joia", (0, -0.033, 0), (0.008, 0.005, 0.008), mt["lente"], 12, 8)
    # argola e fita (em cima)
    K.toro("argola", (0, 0, 0.128), 0.017, 0.0045, mo, rot=(0, math.pi / 2, 0), seg=20, seg2=6)
    K.chapa("fita", [(-0.052, 0.142), (0.052, 0.142), (0.075, 0.26), (-0.075, 0.26)], 0.006, mf, bevel=0.002)
    for x in (-0.03, 0.03):
        with quadro(trs((0, -0.001, 0))):
            K.chapa("fita_listra", [(x - 0.006, 0.143), (x + 0.006, 0.143), (x * 1.42 + 0.006, 0.259), (x * 1.42 - 0.006, 0.259)],
                    0.0072, mo, bevel=0.001)
    K.caixa("fita_barra", (0, 0, 0.263), (0.165, 0.014, 0.014), mo, 0.003)
    return dict(yaw=-24, pitch=6)


def _arma(mt, cls):
    h = _heroi(mt, cls)
    m = trs(rot=(0, 0, math.radians(-18))) @ trs(rot=(0, math.radians(45), 0)) @ trs(rot=(0, 0, math.radians(90)))
    with quadro(m):
        if cls == "dps":
            h.espada(m_lamina=mt["arma_set"])
        elif cls == "tank":
            h.martelo(m_cabeca=mt["arma_set"])
        else:
            h.fuzil(m_metal=mt["arma_set"])
    if cls == "gun":
        _apagar(prefixos=("alca_fuzil",))
    return dict(yaw=0, pitch=4)


PECA_FN = {
    "helm": peca_helm, "chest": peca_chest, "legs": peca_legs, "boots": peca_boots, "acc": peca_acc,
    "weapon_dps": lambda mt: _arma(mt, "dps"), "weapon_tank": lambda mt: _arma(mt, "tank"),
    "weapon_gun": lambda mt: _arma(mt, "gun"),
}


def icone(peca, sid, saida, amostras):
    K.reiniciar()
    mt = mats_set(sid)
    cfg = PECA_FN[peca](mt)
    lo, hi = K.caixa_cena()
    c = (lo + hi) / 2
    K.estudio(TAM * 2, TAM * 2, amostras, max(0.35, (hi - lo).length * 0.6), alvo=c)
    cam = K.camera_orto(c, 1.0, yaw=cfg["yaw"], pitch=cfg["pitch"])
    K.enquadrar(cam, 0.8)
    # ajusta as luzes para o centro da peça (a câmera já está centrada)
    arq = os.path.join(saida, "icon_%s_%s.png" % (peca, sid))
    K.render(arq)
    K.encaixar(arq, TAM, cfg.get("ocupa", 0.82))
    K.nitidez(arq, 1.0, 40)
    K.contorno(arq, raio=2, forca=0.7)
    return arq


def main():
    a = K.args()
    amostras = 32
    pecas = PECAS
    if "--amostras" in a:
        i = a.index("--amostras")
        amostras = int(a[i + 1])
        del a[i:i + 2]
    if "--pecas" in a:
        i = a.index("--pecas")
        pecas = a[i + 1].split(",")
        del a[i:i + 2]
    a = [x for x in a if not x.startswith("--")]
    saida = os.path.abspath(a[0] if a else os.path.join(K.AQUI, "..", "png"))
    os.makedirs(saida, exist_ok=True)
    sets = a[1:] or list(SETS)
    for sid in sets:
        for p in pecas:
            t0 = time.time()
            icone(p, sid, saida, amostras)
            print("ok", p, sid, "%.0fs" % (time.time() - t0), flush=True)


if __name__ == "__main__":
    main()
