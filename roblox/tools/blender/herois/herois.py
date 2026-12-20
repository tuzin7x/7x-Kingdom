# 7x Kingdom — estatuetas dos comandantes: um modelo "heroi_<id>" por comandante de src/shared/Data.luau.
# O visual (pele, cabelo, uniforme, chapéu, bigode, óculos, charuto...) vem do mesmo "look" dos retratos do jogo.
# Uso:  python modelos.py <pasta_saida> heroi_patton heroi_churchill ...   (ou sem nomes para gerar tudo)
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import juntar, mat  # noqa: E402
from _boneco import Boneco  # noqa: E402
from _dados import herois  # noqa: E402
from _heroico import heroico  # noqa: E402


def _fazer(h):
    def f():
        b = Boneco(h)
        b.montar()
        heroico((mat("capa", "#8e1d24", 0.55), b.m_ouro) if h["rarity"] >= 2 and not b.terno and not b.arabe else None)
        return juntar("heroi_" + h["id"])
    return f


MODELOS = {"heroi_" + h["id"]: _fazer(h) for h in herois()}
