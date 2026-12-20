# 7x Kingdom — prédios de serviço por faixa de nível: o jogo procura predio_<tipo>_<faixa> (1 a 5) e cai no
# predio_<tipo> genérico (servicos.py) se não achar. As faixas vão da madeira (1) ao tijolo (3) e à pedra com
# remates dourados (5), frente em -Y (ver _estilo.py).
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
sys.path.insert(0, AQUI)
import servicos  # noqa: E402

MODELOS = {}
for _tipo in ("hospital", "lab", "depot", "embassy"):
    for _t in range(1, 6):
        MODELOS["predio_%s_%d" % (_tipo, _t)] = (lambda f, t: (lambda: f(t)))(getattr(servicos, _tipo), _t)
