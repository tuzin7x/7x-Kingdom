#!/usr/bin/env python3
"""
7x Kingdom — cria de uma vez todos os Developer Products (compras com Robux) do jogo
e cola os IDs em src/shared/Products.luau.

Usa a API oficial do Roblox (Open Cloud). Só precisa do Python 3 (nada para instalar).

PASSO A PASSO (no computador):
  1. Publique o jogo no Roblox Studio (Arquivo → Publicar no Roblox).
  2. Crie uma chave de API em https://create.roblox.com/dashboard/credentials
     → "Create API Key" → em "Access Permissions" adicione "developer-product"
     (marque read e write) e escolha o seu jogo. Copie a chave.
  3. Descubra o ID do lugar (Place ID): no Creator Hub abra o jogo; o número
     aparece no endereço da página do jogo (roblox.com/games/NÚMERO/...).
  4. Rode, dentro da pasta roblox:
        python3 tools/criar_produtos.py --lugar NÚMERO_DO_LUGAR
     A chave é pedida na tela (não aparece enquanto você digita).
     Para só ver o que seria feito, sem criar nada: acrescente --teste
  5. Abra o Studio de novo (ou rode "rojo build") para o jogo pegar os IDs.

Rodar de novo é seguro: produtos que já existem (mesmo nome) são reaproveitados,
nada é criado em dobro.

EMBLEMAS (Badges) do Perfil: acrescente --emblemas. A chave também precisa de
"legacy-universe.badge" (manage-and-spend-robux). O Roblox dá alguns emblemas grátis por dia
para cada jogo: o script cria só os grátis e para quando a cota acaba (rode de novo no dia
seguinte). Para pagar os que passarem da cota (100 Robux cada) use --pagar-emblemas; jogo de
grupo: --grupo (o pagamento sai dos fundos do grupo). Os IDs vão para P.BADGE_IDS.
"""
import argparse
import getpass
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
import uuid

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
PRODUTOS_JSON = os.path.join(AQUI, "produtos.json")
PRODUCTS_LUAU = os.path.join(RAIZ, "src", "shared", "Products.luau")
DATA_LUAU = os.path.join(RAIZ, "src", "shared", "Data.luau")
IDS_EMBLEMAS = os.path.join(AQUI, "ids_emblemas.json")
BADGES_API = "https://badges.roblox.com"
API = "https://apis.roblox.com"


def pedir(metodo, url, chave=None, corpo=None, tipo=None):
    cab = {"Accept": "application/json", "User-Agent": "7xKingdom-setup"}
    if chave:
        cab["x-api-key"] = chave
    if tipo:
        cab["Content-Type"] = tipo
    req = urllib.request.Request(url, data=corpo, headers=cab, method=metodo)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.loads(r.read().decode("utf-8") or "{}")
    except urllib.error.HTTPError as e:
        texto = e.read().decode("utf-8", "replace")
        if e.code == 401:
            raise SystemExit("Erro 401: a chave de API não vale (copiou inteira? ela expirou?).\n" + texto)
        if e.code == 403:
            raise SystemExit("Erro 403: a chave não tem permissão. Na chave, adicione 'developer-product' com read e write e escolha este jogo.\n" + texto)
        if e.code == 429:
            time.sleep(3)
            return pedir(metodo, url, chave, corpo, tipo)
        raise SystemExit(f"Erro {e.code} em {url}:\n{texto}")


def multipart(campos):
    limite = "----7x" + uuid.uuid4().hex
    partes = []
    for nome, valor in campos.items():
        partes.append(f"--{limite}\r\nContent-Disposition: form-data; name=\"{nome}\"\r\nContent-Type: text/plain; charset=utf-8\r\n\r\n{valor}\r\n")
    partes.append(f"--{limite}--\r\n")
    return "".join(partes).encode("utf-8"), "multipart/form-data; boundary=" + limite


def universo_do_lugar(lugar):
    d = pedir("GET", f"{API}/universes/v1/places/{lugar}/universe")
    uid = d.get("universeId")
    if not uid:
        raise SystemExit("Não achei o jogo desse Place ID. Confira o número.")
    return int(uid)


def existentes(universo, chave):
    por_nome, token = {}, ""
    while True:
        url = f"{API}/developer-products/v2/universes/{universo}/developer-products/creator?pageSize=50"
        if token:
            url += "&pageToken=" + urllib.request.quote(token)
        d = pedir("GET", url, chave)
        for p in d.get("developerProducts", []):
            por_nome[p.get("name", "")] = int(p["productId"])
        token = d.get("nextPageToken") or ""
        if not token:
            return por_nome


def gravar_ids(ids):
    with open(PRODUCTS_LUAU, encoding="utf-8") as f:
        s = f.read()
    corpo = "".join(f"\t{k} = {v},\n" for k, v in ids.items())
    novo, n = re.subn(r"P\.PRODUCT_IDS = \{\n.*?\n\}", "P.PRODUCT_IDS = {\n" + corpo.rstrip("\n") + "\n}", s, count=1, flags=re.S)
    if n != 1:
        raise SystemExit("Não achei o bloco P.PRODUCT_IDS em Products.luau.")
    with open(PRODUCTS_LUAU, "w", encoding="utf-8") as f:
        f.write(novo)


def emblemas_do_jogo():
    """Lê D.BADGES do Data.luau: { key = "...", ic = "...", name = "...", desc = "..." }."""
    with open(DATA_LUAU, encoding="utf-8") as f:
        s = f.read()
    m = re.search(r"D\.BADGES = \{(.*?)\n\}", s, re.S)
    if not m:
        raise SystemExit("Não achei D.BADGES em Data.luau.")
    out = []
    for linha in m.group(1).splitlines():
        k = re.search(r'key = "([^"]+)"', linha)
        n = re.search(r'name = "([^"]+)"', linha)
        d = re.search(r'desc = "([^"]+)"', linha)
        if k and n:
            out.append({"key": k.group(1), "name": n.group(1), "desc": d.group(1) if d else n.group(1)})
    return out


def gravar_emblemas(ids):
    with open(PRODUCTS_LUAU, encoding="utf-8") as f:
        s = f.read()
    corpo = "".join(f"\t{k} = {v},\n" for k, v in ids.items())
    novo, n = re.subn(r"P\.BADGE_IDS = \{\n.*?\n\}", "P.BADGE_IDS = {\n" + corpo.rstrip("\n") + "\n}", s, count=1, flags=re.S)
    if n != 1:
        raise SystemExit("Não achei o bloco P.BADGE_IDS em Products.luau.")
    with open(PRODUCTS_LUAU, "w", encoding="utf-8") as f:
        f.write(novo)
    with open(IDS_EMBLEMAS, "w", encoding="utf-8") as f:
        json.dump(ids, f, indent=1, ensure_ascii=False)


def criar_emblemas(universo, chave, teste, pagar, grupo):
    ids = {}
    if os.path.exists(IDS_EMBLEMAS):
        with open(IDS_EMBLEMAS, encoding="utf-8") as f:
            ids = json.load(f)
    try:
        cota = int(pedir("GET", f"{BADGES_API}/v1/universes/{universo}/free-badges-quota"))
        print(f"Emblemas grátis hoje: {cota}")
    except (SystemExit, OSError, ValueError, TypeError):
        cota = None  # sem como saber: o custo esperado 0 faz o Roblox recusar em vez de cobrar
    criados = 0
    for b in emblemas_do_jogo():
        if b["key"] in ids:
            continue
        gratis = cota is None or cota > 0
        if not gratis and not pagar:
            print("A cota grátis de hoje acabou: rode de novo amanhã (ou use --pagar-emblemas).")
            break
        if teste:
            print(f"  criaria    emblema {b['key']:<8} {b['name']}" + ("" if gratis else "  (100 Robux)"))
            continue
        corpo, tipo = multipart({
            "name": b["name"],
            "description": b["desc"],
            "paymentSourceType": "2" if grupo else "1",
            "expectedCost": "0" if gratis else "100",
            "isActive": "true",
            "idempotencyKey": f"7xk-{universo}-{b['key']}",
        })
        try:
            d = pedir("POST", f"{API}/legacy-badges/v1/universes/{universo}/badges", chave, corpo, tipo)
        except SystemExit as e:
            print(f"  NÃO criou  emblema {b['key']}: {e}")
            break
        ids[b["key"]] = int(d["id"])
        criados += 1
        if cota is not None:
            cota -= 1
        print(f"  criado     emblema {b['key']:<8} → {d['id']}")
        time.sleep(0.5)
    if not teste:
        gravar_emblemas(ids)
        print(f"Emblemas: {criados} criados agora, {len(ids)} com ID em P.BADGE_IDS.")


def main():
    ap = argparse.ArgumentParser(description="Cria os Developer Products do 7x Kingdom e grava os IDs.")
    ap.add_argument("--lugar", type=int, help="Place ID do jogo publicado")
    ap.add_argument("--universo", type=int, help="Universe ID (se você já souber; senão use --lugar)")
    ap.add_argument("--teste", action="store_true", help="só mostra o que seria feito")
    ap.add_argument("--emblemas", action="store_true", help="também cria os emblemas (Badges)")
    ap.add_argument("--pagar-emblemas", action="store_true", help="aceita pagar 100 Robux por emblema além da cota grátis")
    ap.add_argument("--grupo", action="store_true", help="jogo de grupo: emblemas pagos saem dos fundos do grupo")
    a = ap.parse_args()
    with open(PRODUTOS_JSON, encoding="utf-8") as f:
        lista = json.load(f)
    if a.teste and not (a.lugar or a.universo):
        print(f"{len(lista)} produtos no catálogo:")
        for p in lista:
            print(f"  {p['key']:<12} {p['robux']:>6} Robux  {p['name']}")
        return
    if not (a.lugar or a.universo):
        ap.error("informe --lugar (Place ID) ou --universo")
    universo = a.universo or universo_do_lugar(a.lugar)
    chave = os.environ.get("ROBLOX_API_KEY") or getpass.getpass("Cole a chave de API (não aparece na tela): ").strip()
    print(f"Jogo (universe) {universo}. Lendo produtos que já existem...")
    ja = existentes(universo, chave)
    ids, criados = {}, 0
    for p in lista:
        if p["name"] in ja:
            ids[p["key"]] = ja[p["name"]]
            print(f"  já existe  {p['key']:<12} → {ids[p['key']]}")
            continue
        if a.teste:
            print(f"  criaria    {p['key']:<12} {p['robux']} Robux  {p['name']}")
            continue
        corpo, tipo = multipart({
            "name": p["name"],
            "description": "7x Kingdom · " + p["name"],
            "isForSale": "true",
            "price": str(p["robux"]),
            "isManagedPricingEnabled": "false",
        })
        d = pedir("POST", f"{API}/developer-products/v2/universes/{universo}/developer-products", chave, corpo, tipo)
        ids[p["key"]] = int(d["productId"])
        criados += 1
        print(f"  criado     {p['key']:<12} → {ids[p['key']]}  ({p['robux']} Robux)")
        time.sleep(0.4)  # limite da API: 3 por segundo
    if a.emblemas:
        criar_emblemas(universo, chave, a.teste, a.pagar_emblemas, a.grupo)
    if a.teste:
        print("Modo teste: nada foi criado nem gravado.")
        return
    gravar_ids(ids)
    with open(os.path.join(AQUI, "ids_produtos.json"), "w", encoding="utf-8") as f:
        json.dump(ids, f, indent=1, ensure_ascii=False)
    print(f"\nPronto: {criados} criados, {len(ids) - criados} reaproveitados. IDs gravados em src/shared/Products.luau")
    print("Cópia de segurança dos IDs: tools/ids_produtos.json")


if __name__ == "__main__":
    main()
