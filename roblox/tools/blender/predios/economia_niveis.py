# 7x Kingdom — prédios de economia por faixa de nível: o jogo procura predio_<tipo>_<faixa> (1 a 5) e cai no
# predio_<tipo> genérico (economia.py) se não achar. As cinco faixas vão da madeira simples (1) ao tijolo (3) e à
# pedra com ornamentos dourados (5); todas no mesmo lote de 14 × 14 studs, frente em -Y (ver _estilo.py).
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
sys.path.insert(0, AQUI)
import economia  # noqa: E402

MODELOS = {}
for _tipo in ("farm", "steelmill", "oilwell", "mint"):
    _f = getattr(economia, _tipo, None)
    if _f is None:
        continue
    for _t in range(1, 6):
        MODELOS["predio_%s_%d" % (_tipo, _t)] = (lambda f, t: (lambda: f(t)))(_f, _t)
