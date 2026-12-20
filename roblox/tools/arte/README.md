# Arte pintada da interface

O jogo funciona sem estas imagens: botões, janelas e ícones são desenhados por código. Depois que as imagens são
enviadas ao Roblox, a interface passa a usar a arte pintada, no estilo das interfaces de estratégia para celular:

| arquivos            | o que é                                                         | onde aparece                                   |
|---------------------|-----------------------------------------------------------------|------------------------------------------------|
| `ui_botao_*`        | botões com relevo, brilho e contorno (ouro, azul, verde...)     | todos os botões (`K.button`)                   |
| `ui_painel`         | corpo das janelas (azul com moldura de ouro)                    | todas as janelas (`Panels`)                    |
| `ui_fita`           | fita vermelha do título                                         | título das janelas (`K.ribbon`)                |
| `ui_carta`          | moldura de couro com miolo de pergaminho                        | cartas das tropas no Quartel                   |
| `ui_casa*`          | casa de item com aro dourado                                    | reservado para inventário e prêmios            |
| `icone_*`           | ícones 3D: diamante, ouro, comida, aço, petróleo, baú...        | no lugar dos emojis (`K.icon`, barra do topo)  |
| `carta_<tipo><n>`   | foto de estúdio das tropas (carta_inf1 ... carta_tnk3)          | cartas do Quartel                              |
| `predio_*`, `mapa_*`, `veiculo_*`, `heroi_*` | fotos dos prédios, pontos do mapa, veículos e comandantes | painéis (onde houver foto)            |

Os bustos dos comandantes vão para `tools/blender/retratos/png` (enviados com `--retratos`).
Para um comandante novo, sem refazer tudo: `python tools/arte/comandantes.py <id> ... --folha docs/x.png`
(estatueta do `look` → foto de corpo inteiro e busto → `heroi_<id>` aqui e `<id>` nos retratos, com folha de
contato ao lado de comandantes já prontos).

## Refazer

```
pip install bpy pillow                 # bpy = Blender como módulo do Python
python tools/blender/modelos.py tools/blender/saida            # (e os outros geradores) → .fbx
python tools/arte/montar.py            # renders que faltarem + pele + ícones + fotos → tools/arte/png
```

Peças:
- `tools/arte/pele.py` — texturas fatiadas (9-slice). As margens ficam em `fatias.json` e precisam bater com
  `Art.SLICE` em `src/client/UI/Art.luau`.
- `tools/blender/icones/icones.py` — modelos dos ícones e foto de cada um.
- `tools/blender/cartas/render.py` — estúdio de foto (luz quente de frente, contorno frio, traço escuro, fundo
  transparente). `--busto` enquadra da cintura para cima.

## Enviar ao Roblox

```
python3 tools/enviar_modelos.py --usuario SEU_ID --arte
python3 tools/enviar_modelos.py --usuario SEU_ID --retratos tools/blender/retratos/png
```

Grava os IDs em `src/shared/ImageIds.luau`. Imagem enviada não pode ser atualizada: para trocar uma, apague a
linha dela em `tools/ids_imagens.json` e rode de novo.

## Conferir sem o Roblox

```
cd tests/view
ARTE=../../tools/arte/png ARTE_RETRATOS=../../tools/blender/retratos/png SCREENS=loja,treinar bash ui.sh /tmp/telas
```
