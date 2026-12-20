#!/usr/bin/env python3
"""Publica o 7x Kingdom no Roblox pela API oficial (Open Cloud), sem abrir o Studio.

Uso (na pasta roblox):
    rojo build default.project.json -o build/7xKingdom.rbxlx
    python3 tools/publicar.py --lugar PLACE_ID [--arquivo build/7xKingdom.rbxlx] [--salvar]

A chave de API precisa da permissão "universe-places" (write) para o jogo. Ela é lida de
ROBLOX_API_KEY ou pedida na tela (não aparece enquanto você digita). Num ambiente em que a chave
já é posta nos pedidos para apis.roblox.com pelo proxy, qualquer valor serve.
--salvar só salva a versão (sem publicar para quem joga).
"""
import argparse
import getpass
import json
import os
import sys
import urllib.error
import urllib.request

API = "https://apis.roblox.com"


def pedir(metodo, url, chave=None, corpo=None, tipo=None):
    req = urllib.request.Request(url, data=corpo, method=metodo)
    if chave:
        req.add_header("x-api-key", chave)
    if tipo:
        req.add_header("Content-Type", tipo)
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            txt = r.read().decode("utf-8", "replace")
            return json.loads(txt) if txt.strip() else {}
    except urllib.error.HTTPError as e:
        msg = e.read().decode("utf-8", "replace")
        sys.exit(f"Erro {e.code} em {url}:\n{msg}")


def main():
    ap = argparse.ArgumentParser(description="Publica o jogo no Roblox (Open Cloud)")
    ap.add_argument("--lugar", type=int, required=True, help="Place ID (número no endereço roblox.com/games/NÚMERO)")
    ap.add_argument("--arquivo", default="build/7xKingdom.rbxlx")
    ap.add_argument("--salvar", action="store_true", help="só salvar a versão, sem publicar")
    a = ap.parse_args()
    if not os.path.exists(a.arquivo):
        sys.exit(f"Arquivo {a.arquivo} não existe: rode rojo build antes.")
    d = pedir("GET", f"{API}/universes/v1/places/{a.lugar}/universe")
    universo = d.get("universeId")
    if not universo:
        sys.exit(f"Não achei o jogo do lugar {a.lugar}: {d}")
    chave = os.environ.get("ROBLOX_API_KEY") or getpass.getpass("Chave de API do Roblox: ")
    corpo = open(a.arquivo, "rb").read()
    tipo = "application/xml" if a.arquivo.endswith(".rbxlx") else "application/octet-stream"
    modo = "Saved" if a.salvar else "Published"
    print(f"Enviando {len(corpo) / 1e6:.1f} MB para o jogo {universo}, lugar {a.lugar} ({modo})...")
    r = pedir("POST", f"{API}/universes/v1/{universo}/places/{a.lugar}/versions?versionType={modo}", chave, corpo, tipo)
    print(f"Pronto! Versão {r.get('versionNumber')}. Link: https://www.roblox.com/games/{a.lugar}")


if __name__ == "__main__":
    main()
