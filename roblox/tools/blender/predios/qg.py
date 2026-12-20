# 7x Kingdom — Quartel-General (QG) genérico: o castelo da faixa 3 (usado quando o modelo da faixa do QG
# ainda não foi enviado). Os cinco estágios ficam em qg_castelo.py.
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from qg_castelo import predio_hq_3  # noqa: E402


def predio_hq():
    return predio_hq_3("predio_hq")


MODELOS = {"predio_hq": predio_hq}
