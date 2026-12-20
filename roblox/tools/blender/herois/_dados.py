# 7x Kingdom — lê os comandantes (id, raridade, era, papel e "look") direto de src/shared/Data.luau,
# para os modelos do Blender seguirem sempre os mesmos dados do jogo (sem tabela duplicada).
import os
import re

AQUI = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.normpath(os.path.join(AQUI, "..", "..", "..", "src", "shared", "Data.luau"))


def _valor(v):
    v = v.strip()
    if v.startswith('"'):
        return v.strip('"')
    if v in ("true", "false"):
        return v == "true"
    try:
        return float(v)
    except ValueError:
        return v


def _tabela(txt):
    """Converte "a = 1, b = \"x\", c = true" num dicionário (só valores simples)."""
    out = {}
    for k, v in re.findall(r'(\w+)\s*=\s*("[^"]*"|true|false|[-\d.]+)', txt):
        out[k] = _valor(v)
    return out


def herois():
    src = open(DATA, encoding="utf-8").read()
    ini = src.index("D.HEROES = {")
    fim = src.index("D.HERO_BY_ID", ini)
    bloco = src[ini:fim]
    lista = []
    # cada comandante começa em "{ id = " e o look é a última tabela simples da entrada
    for ent in re.split(r"\n\t\{ id = ", bloco)[1:]:
        ent = "id = " + ent
        cab = _tabela(ent.split("bio =")[0])
        m = re.search(r"look = \{([^}]*)\}", ent)
        look = _tabela(m.group(1)) if m else {}
        lista.append({"id": cab["id"], "name": cab.get("name", cab["id"]), "rarity": int(cab.get("rarity", 0)),
                      "era": cab.get("era", "ww2"), "spec": cab.get("spec", "all"), "role": cab.get("role", ""),
                      "look": look})
    return lista


def era_cores():
    src = open(DATA, encoding="utf-8").read()
    m = re.search(r"D\.ERA_COLOR = \{([^}]*)\}", src)
    return _tabela(m.group(1))


def raridade_cores():
    src = open(DATA, encoding="utf-8").read()
    ini = src.index("D.RARITY = {")
    bloco = src[ini:src.index("D.HEROES", ini)]
    return {int(k): c for k, c in re.findall(r'\[(\d)\] = \{[^}]*color = "([^"]+)"', bloco)}


if __name__ == "__main__":
    for h in herois():
        print(h["id"], h["rarity"], h["era"], h["look"])
    print(era_cores(), raridade_cores())
