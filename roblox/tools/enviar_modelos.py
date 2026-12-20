#!/usr/bin/env python3
"""
7x Kingdom — envia os modelos 3D feitos no Blender (.fbx) para o Roblox e cola os IDs
em src/shared/ModelIds.luau. O jogo carrega esses modelos sozinho quando o ID existe
e, enquanto não existe, continua usando as peças montadas por código.

Usa a API oficial do Roblox (Open Cloud, Assets API). Só precisa do Python 3.

PASSO A PASSO (no computador):
  1. Gere os modelos:   pip install bpy   e depois
        python tools/blender/modelos.py tools/blender/saida
     (cada modelo vira um .fbx e uma prévia .png nessa pasta)
  2. Crie uma chave de API em https://create.roblox.com/dashboard/credentials
     → "Create API Key" → em "Access Permissions" adicione "Assets" com read e write.
  3. Descubra o seu ID de usuário (o número em roblox.com/users/NÚMERO/profile)
     ou o ID do grupo dono do jogo (roblox.com/groups/NÚMERO/...).
  4. Rode, dentro da pasta roblox:
        python3 tools/enviar_modelos.py --usuario SEU_ID tools/blender/saida
     (ou --grupo ID_DO_GRUPO). A chave é pedida na tela e não aparece enquanto você digita.
     Para só ver o que seria feito: acrescente --teste
  5. Rode "rojo build" (ou abra o Studio) para o jogo pegar os IDs.

Rodar de novo é seguro: modelos que já têm ID não são enviados de novo
(use --atualizar para mandar uma versão nova de todos).

BANDEIRAS OFICIAIS (imagens PNG exatas, em assets/bandeiras):
        python3 tools/enviar_modelos.py --usuario SEU_ID --bandeiras
  Envia cada PNG como imagem ("Image") e grava os IDs em src/shared/ImageIds.luau
  (bandeira_br, bandeira_us...). Com o ID, o jogo mostra a imagem oficial; sem ele,
  continua com o desenho vetorial feito por código. Imagens não podem ser atualizadas
  no Roblox: para trocar uma, apague a linha dela em tools/ids_imagens.json e rode de novo.

RETRATOS DOS COMANDANTES (PNG 256×256 renderizados no Blender):
        python3 tools/enviar_modelos.py --usuario SEU_ID --retratos tools/blender/retratos/png
  (os PNG já vêm prontos em tools/blender/retratos/png; para refazer depois de mudar o visual:
        python tools/blender/retratos/retratos.py tools/blender/retratos/png )
  Envia cada <id>.png como imagem e grava retrato_<id> em src/shared/ImageIds.luau.
  Com o ID, a interface mostra o retrato renderizado; sem ele, o retrato desenhado por código.

ARTE DA INTERFACE (botões, painéis, molduras, ícones 3D e fotos das tropas/prédios, em tools/arte/png):
        python3 tools/enviar_modelos.py --usuario SEU_ID --arte
  Envia cada <nome>.png como imagem e grava <nome> em src/shared/ImageIds.luau (ui_botao_ouro, icone_gems,
  carta_inf1, predio_hq...). Com os IDs, a interface veste a arte pintada; sem eles, segue o desenho por código.
  Para refazer a arte:  python tools/arte/montar.py  (veja tools/arte/README.md)
"""
import argparse
import getpass
import glob
import json
import os
import re
import time
import urllib.error
import urllib.request
import uuid

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
IDS_JSON = os.path.join(AQUI, "ids_modelos.json")
IDS_LUAU = os.path.join(RAIZ, "src", "shared", "ModelIds.luau")
CORES_LUAU = os.path.join(RAIZ, "src", "shared", "ModelColors.luau")
IMG_JSON = os.path.join(AQUI, "ids_imagens.json")
IMG_LUAU = os.path.join(RAIZ, "src", "shared", "ImageIds.luau")
BANDEIRAS = os.path.join(RAIZ, "assets", "bandeiras")
API = os.environ.get("ROBLOX_API", "https://apis.roblox.com")
# extensões de modelo 3D aceitas → tipo do conteúdo no envio (veja docs/ASSETS.md)
TIPOS_MODELO = {".fbx": "model/fbx", ".glb": "model/gltf-binary", ".gltf": "model/gltf+json"}


def pedir(metodo, url, chave, corpo=None, tipo=None):
    cab = {"Accept": "application/json", "User-Agent": "7xKingdom-setup", "x-api-key": chave}
    if tipo:
        cab["Content-Type"] = tipo
    req = urllib.request.Request(url, data=corpo, headers=cab, method=metodo)
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.loads(r.read().decode("utf-8") or "{}")
    except urllib.error.HTTPError as e:
        texto = e.read().decode("utf-8", "replace")
        if e.code == 401:
            raise SystemExit("Erro 401: a chave de API não vale (copiou inteira? ela expirou?).\n" + texto)
        if e.code == 403:
            raise SystemExit("Erro 403: a chave não tem permissão. Adicione 'Assets' com read e write na chave.\n" + texto)
        if e.code == 429:
            time.sleep(5)
            return pedir(metodo, url, chave, corpo, tipo)
        raise SystemExit("Erro %d em %s:\n%s" % (e.code, url, texto))


def multipart(pedido, arquivo, conteudo="model/fbx"):
    limite = "----7xKingdom" + uuid.uuid4().hex
    partes = []
    partes.append(("--%s\r\nContent-Disposition: form-data; name=\"request\"\r\nContent-Type: application/json; charset=utf-8\r\n\r\n" % limite).encode("utf-8"))
    partes.append(json.dumps(pedido, ensure_ascii=False).encode("utf-8"))
    nome = os.path.basename(arquivo)
    partes.append(("\r\n--%s\r\nContent-Disposition: form-data; name=\"fileContent\"; filename=\"%s\"\r\nContent-Type: %s\r\n\r\n" % (limite, nome, conteudo)).encode("utf-8"))
    with open(arquivo, "rb") as f:
        partes.append(f.read())
    partes.append(("\r\n--%s--\r\n" % limite).encode("utf-8"))
    return b"".join(partes), "multipart/form-data; boundary=" + limite


def esperar(operacao, chave):
    # a criação é assíncrona: consulta a operação até terminar
    caminho = operacao.get("path", "")
    for _ in range(60):
        if operacao.get("done"):
            break
        time.sleep(2)
        operacao = pedir("GET", API + "/assets/v1/" + caminho, chave)
    if not operacao.get("done"):
        raise SystemExit("O Roblox não terminou de processar " + caminho + " a tempo. Rode de novo daqui a pouco.")
    if "error" in operacao:
        raise SystemExit("O Roblox recusou o modelo: " + json.dumps(operacao["error"], ensure_ascii=False))
    resp = operacao.get("response", {})
    mod = resp.get("moderationResult", {}).get("moderationState")
    return int(resp["assetId"]), mod


def gravar(ids, imagens=False):
    with open(IMG_JSON if imagens else IDS_JSON, "w", encoding="utf-8") as f:
        json.dump(ids, f, ensure_ascii=False, indent=1, sort_keys=True)
    if imagens:
        linhas = ["-- 7x Kingdom — IDs das imagens enviadas ao Roblox (gerado por tools/enviar_modelos.py --bandeiras/--retratos; não edite à mão).",
                  "-- bandeira_<nação> → bandeira oficial; retrato_<comandante> → retrato do Blender; ui_*, icone_*, arsenal_*... → arte",
                  "-- da interface (tools/arte/png). Sem ID, o jogo desenha por código (a versão web usa os PNG direto).",
                  "return {"]
    else:
        linhas = ["-- 7x Kingdom — IDs dos modelos 3D enviados ao Roblox (gerado por tools/enviar_modelos.py; não edite à mão).",
                  "-- nome do modelo → ID do asset. Sem ID, o jogo usa as peças montadas por código.",
                  "return {"]
    for nome in sorted(ids):
        linhas.append("\t%s = %d," % (nome, ids[nome]))
    linhas.append("}")
    with open(IMG_LUAU if imagens else IDS_LUAU, "w", encoding="utf-8") as f:
        f.write("\n".join(linhas) + "\n")


def gravar_cores(ids, pasta):
    """junta os <nome>.cores.json (gravados pelo modelos.py) dos modelos com ID em src/shared/ModelColors.luau"""
    linhas = ["-- 7x Kingdom — cor e acabamento de cada peça dos modelos 3D do Blender (gerado por tools/enviar_modelos.py;",
              "-- não edite à mão). modelo → { nome da peça → { cor, metal (0 a 1), brilho } }. O cliente pinta as peças com",
              "-- isso ao clonar o modelo, para as cores ficarem certas mesmo se o Roblox não trouxer as do FBX.",
              "return {"]
    n = 0
    for nome in sorted(ids):
        arq = os.path.join(pasta, nome + ".cores.json")
        if not os.path.exists(arq):
            continue
        cores = json.load(open(arq, encoding="utf-8"))
        linhas.append('\t["%s"] = {' % nome)
        for peca in sorted(cores):
            c = cores[peca]
            linhas.append('\t\t["%s"] = { "%s", %s, %s },' % (peca, c["c"], c.get("metal", 0), "true" if c.get("brilho") else "false"))
        linhas.append("\t},")
        n += 1
    linhas.append("}")
    with open(CORES_LUAU, "w", encoding="utf-8") as f:
        f.write("\n".join(linhas) + "\n")
    return n


def main():
    ap = argparse.ArgumentParser(description="Envia os .fbx do Blender para o Roblox e grava os IDs.")
    ap.add_argument("pasta", nargs="?", help="pasta com os .fbx (ex.: tools/blender/saida)")
    dono = ap.add_mutually_exclusive_group(required=True)
    dono.add_argument("--usuario", type=int, help="seu ID de usuário no Roblox")
    dono.add_argument("--grupo", type=int, help="ID do grupo dono do jogo")
    ap.add_argument("--teste", action="store_true", help="só mostra o que seria enviado")
    ap.add_argument("--atualizar", action="store_true", help="manda versão nova até dos que já têm ID")
    ap.add_argument("--bandeiras", action="store_true", help="envia as bandeiras oficiais (PNG de assets/bandeiras) como imagens")
    ap.add_argument("--retratos", metavar="PASTA", help="envia os retratos dos comandantes (<id>.png do Blender) como imagens")
    ap.add_argument("--arte", nargs="?", const=os.path.join(AQUI, "arte", "png"), metavar="PASTA",
                    help="envia a arte da interface (tools/arte/png: botões, painéis, ícones e fotos) como imagens")
    a = ap.parse_args()

    if a.bandeiras:
        return enviar_bandeiras(a)
    if a.arte:
        return enviar_imagens(a, a.arte, "", "Arte da interface (%s) do jogo 7x Kingdom",
                              "Gere com: python tools/arte/montar.py")
    if a.retratos:
        return enviar_imagens(a, a.retratos, "retrato_", "Retrato do comandante %s do jogo 7x Kingdom",
                              "Gere com: python tools/blender/retratos/retratos.py <pasta>")
    if not a.pasta:
        ap.error("diga a pasta com os .fbx (ou use --bandeiras)")
    # .fbx (Blender, padrão do projeto); .glb/.gltf também são aceitos pela API (modelos de fora, CC0)
    # com o mesmo nome, vale o .fbx (o previa_pecas.py grava um <nome>.glb de prévia ao lado de cada .fbx)
    por_nome = {}
    for ext in TIPOS_MODELO:
        for f in glob.glob(os.path.join(a.pasta, "*" + ext)):
            por_nome.setdefault(os.path.splitext(os.path.basename(f))[0], f)
    arquivos = sorted(por_nome.values())
    if not arquivos:
        raise SystemExit("Nenhum .fbx/.glb em " + a.pasta + ". Gere com tools/blender/modelos.py primeiro.")
    ids = {}
    if os.path.exists(IDS_JSON):
        ids = json.load(open(IDS_JSON, encoding="utf-8"))
    criador = {"userId": str(a.usuario)} if a.usuario else {"groupId": str(a.grupo)}
    chave = None if a.teste else (os.environ.get("ROBLOX_API_KEY") or getpass.getpass("Chave de API (não aparece): ").strip())

    for arq in arquivos:
        nome = re.sub(r"[^a-zA-Z0-9_]", "_", os.path.splitext(os.path.basename(arq))[0])
        tam = os.path.getsize(arq)
        if tam > 20 * 1024 * 1024:
            print("PULEI", nome, "— passa de 20 MB, o limite do Roblox")
            continue
        if nome in ids and not a.atualizar:
            print("já tem", nome, ids[nome])
            continue
        if a.teste:
            print("enviaria", nome, "(%d KB)" % (tam // 1024), "atualizando" if nome in ids else "novo")
            continue
        if nome in ids:
            pedido = {"assetType": "Model", "assetId": str(ids[nome]), "creationContext": {"creator": criador}}
            corpo, tipo = multipart(pedido, arq, TIPOS_MODELO[os.path.splitext(arq)[1].lower()])
            op = pedir("PATCH", API + "/assets/v1/assets/%d" % ids[nome], chave, corpo, tipo)
        else:
            pedido = {"assetType": "Model", "displayName": "7xKingdom_" + nome, "description": "Modelo 3D do jogo 7x Kingdom (" + nome + ")",
                      "creationContext": {"creator": criador}}
            corpo, tipo = multipart(pedido, arq, TIPOS_MODELO[os.path.splitext(arq)[1].lower()])
            op = pedir("POST", API + "/assets/v1/assets", chave, corpo, tipo)
        aid, mod = esperar(op, chave)
        ids[nome] = aid
        gravar(ids)  # grava a cada um: se cair no meio, não perde o que já foi
        print("ok", nome, aid, "(moderação: %s)" % (mod or "?"))
    if not a.teste:
        gravar(ids)
        print("Pronto: %d modelos em src/shared/ModelIds.luau" % len(ids))
        print("Cores de %d modelos em src/shared/ModelColors.luau" % gravar_cores(ids, a.pasta))


def enviar_bandeiras(a):
    return enviar_imagens(a, a.pasta or BANDEIRAS, "bandeira_", "Bandeira oficial (%s) do jogo 7x Kingdom",
                          "Gere com: node tools/bandeiras_png.js 1024")


def enviar_imagens(a, pasta, prefixo, descricao, dica):
    # só os PNG com nome simples (<id>.png): as prévias "estatua_<id>.png" do Blender ficam de fora
    arquivos = sorted(f for f in glob.glob(os.path.join(pasta, "*.png")) if not os.path.basename(f).startswith("estatua_"))
    if not arquivos:
        raise SystemExit("Nenhum .png em " + pasta + ". " + dica)
    ids = {}
    if os.path.exists(IMG_JSON):
        ids = json.load(open(IMG_JSON, encoding="utf-8"))
    criador = {"userId": str(a.usuario)} if a.usuario else {"groupId": str(a.grupo)}
    chave = None if a.teste else (os.environ.get("ROBLOX_API_KEY") or getpass.getpass("Chave de API (não aparece): ").strip())
    for arq in arquivos:
        nid = re.sub(r"[^a-z0-9_]", "_", os.path.splitext(os.path.basename(arq))[0].lower())
        nome = prefixo + nid
        if nome in ids:
            print("já tem", nome, ids[nome], "(imagens não podem ser atualizadas: apague a linha em tools/ids_imagens.json para mandar de novo)")
            continue
        if a.teste:
            print("enviaria", nome, "(%d KB)" % (os.path.getsize(arq) // 1024))
            continue
        pedido = {"assetType": "Image", "displayName": "7xKingdom_" + nome, "description": descricao % nid,
                  "creationContext": {"creator": criador}}
        corpo, tipo = multipart(pedido, arq, "image/png")
        op = pedir("POST", API + "/assets/v1/assets", chave, corpo, tipo)
        aid, mod = esperar(op, chave)
        ids[nome] = aid
        gravar(ids, True)
        print("ok", nome, aid, "(moderação: %s)" % (mod or "?"))
    if not a.teste:
        gravar(ids, True)
        print("Pronto: %d imagens em src/shared/ImageIds.luau" % len(ids))


if __name__ == "__main__":
    main()
