# 7x Kingdom — prédios militares por faixa de nível: o jogo procura predio_<tipo>_<faixa> (1 a 5) e cai no
# predio_<tipo> genérico (militar.py) se não achar. As faixas vão do acampamento de madeira e lona (1) ao tijolo
# (3) e à pedra com remates dourados (5); todas no lote de 14 × 14 studs, frente em -Y (ver _estilo.py).
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
sys.path.insert(0, AQUI)
import militar  # noqa: E402

MODELOS = {}
for _tipo in ("barracks", "artillery", "tankfactory", "command"):
    for _t in range(1, 6):
        MODELOS["predio_%s_%d" % (_tipo, _t)] = (lambda f, t: (lambda: f(t)))(getattr(militar, _tipo), _t)
