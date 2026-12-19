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


def main():
    ap = argparse.ArgumentParser(description="Cria os Developer Products do 7x Kingdom e grava os IDs.")
    ap.add_argument("--lugar", type=int, help="Place ID do jogo publicado")
    ap.add_argument("--universo", type=int, help="Universe ID (se você já souber; senão use --lugar)")
    ap.add_argument("--teste", action="store_true", help="só mostra o que seria feito")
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
