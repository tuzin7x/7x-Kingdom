# Assets externos: modelos 3D e imagens

O jogo roda inteiro sem nenhum asset enviado: prédios, tropas e ícones têm versão feita por código. Um modelo
ou imagem enviado ao Roblox só **troca** a versão por código quando o ID existe. A versão web (navegador)
não carrega malhas: lá os prédios são sempre os de código (`src/client/CityBuild.luau`), então eles precisam
continuar bonitos por conta própria.

## 1. Prédios-âncora da base

São os cinco prédios que mais aparecem e que mais valem um modelo caprichado:

| tipo (`Data`)  | nome no jogo          | construtor por código     | cor do telhado (identidade) |
|----------------|-----------------------|---------------------------|-----------------------------|
| `hq`           | Quartel-General       | `BUILD.hq` (castelo)      | ardósia azul `#2f62b8`      |
| `defense`      | Fortificações         | `BUILD.defense`           | laje verde-oliva `#6b7a45`  |
| `command`      | Gabinete de Guerra    | `BUILD.command`           | azul `#2f5a7a`              |
| `barracks`     | Quartel               | `BUILD.barracks`          | verde `#56703e`             |
| `arsenal`      | Arsenal (equipamentos)| `BUILD.arsenal`           | cobre `#b0662e`             |

Cada prédio tem 5 estágios (`CityBuild.tier`): 1 = níveis 1–4, 2 = 5–9, 3 = 10–14, 4 = 15–19, 5 = 20+.

### Como o jogo escolhe modelo ou código

`City.luau` (base) e `UI/Panels.luau` (prévia do prédio) fazem, para qualquer tipo:

1. `Models3D.building(tipo, estágio)` procura em `ReplicatedStorage.Modelos3D` o modelo
   `predio_<tipo>_<estágio>` (ex.: `predio_arsenal_3`) e, se não houver, `predio_<tipo>`;
2. achou → `Models3D.place(nome, chão do lote, largura)` encaixa o modelo no lote (90% do lado menor);
3. não achou → `CityBuild[tipo](modelo, x, z, largura, fundo, nível)` monta as peças.

Andaimes, guindaste de obra, bolhas de coleta e rótulos continuam por cima nos dois casos.

### Arsenal ainda não existe em `Data`

`BUILD.arsenal` está pronto. Para aparecer na base basta o tipo `arsenal` em `Data.BUILDINGS` e um lote em
`Data.SLOTS` (tamanho de lote comum, 16 × 16 studs). Nada mais precisa mudar no cliente.

## 2. Modelo 3D de fora (.fbx / .glb)

### Regras do modelo

- **Unidade:** 1 unidade = 1 stud. O tamanho não precisa ser exato: o jogo escala para caber no lote
  (`Models3D.place`), mas mantenha as proporções de um lote de ~16 × 16 studs (QG: 24 × 24).
- **Pivô e chão:** o chão do modelo em altura 0, centrado no lote. O jogo apoia o fundo da caixa no platô.
- **Frente:** no Blender a frente (porta, escadaria) aponta para **-Y**; no Roblox ela vira **+Z** (a rua).
  A câmera da base olha de +X/+Z: capriche nas fachadas +Z e +X; o fundo quase não aparece.
  Se depois do envio os modelos aparecerem de costas, troque `Models3D.GIRO` para `math.pi` (ou o atributo
  `Giro` na pasta `Modelos3D`).
- **Uma peça por material:** o Roblox guarda uma cor por MeshPart. Junte a malha por material (até ~8–10
  por prédio). O nome do material vira o nome da peça; `_brilho` no nome vira Neon (janelas acesas, fogo).
- **Orçamento (celular):** até ~4.000 triângulos por prédio nos estágios 1–3 e ~8.000 nos 4–5; chanfros de
  1–2 segmentos, nada de rosto ou escultura. A cena da base inteira deve ficar abaixo de ~300–400 mil
  triângulos (a versão web usa os prédios de código, que já respeitam isso).
- **Texturas:** evite. Cor chapada por material (gravada em `ModelColors.luau` no envio) fica igual nos
  dois lados e não pesa.
- **Licença:** só modelos próprios ou CC0. Nada copiado de outros jogos.

### Gerar e enviar

```
pip install bpy                                    # Blender como módulo do Python
python tools/blender/modelos.py tools/blender/saida    # modelos por script (.fbx + prévia + cores)
# (ou exporte do Blender/outro programa um .fbx/.glb para tools/blender/saida, com o nome do modelo)
python3 tools/enviar_modelos.py --usuario SEU_ID tools/blender/saida --teste   # confere a lista
python3 tools/enviar_modelos.py --usuario SEU_ID tools/blender/saida           # envia
```

O envio aceita `.fbx`, `.glb` e `.gltf` (os formatos de modelo da Open Cloud Assets API) e grava os IDs em
`src/shared/ModelIds.luau` e as cores em `src/shared/ModelColors.luau` (só para os modelos que têm
`<nome>.cores.json`, como os gerados pelo `modelos.py`). O servidor carrega os modelos nos IDs e põe em
`ReplicatedStorage.Modelos3D`; o cliente usa sozinho.

Nomes reconhecidos (resumo): `predio_<tipo>[_<estágio>]`, `muralha_reta`, `muralha_torre`, `muralha_portao`,
`tropa_<tipo>_<nível>`, `soldado`, `heroi_<id>`, `mapa_*`, `veiculo_*`.

### Conferir sem o Roblox

```
python tools/blender/previa_pecas.py tools/blender/saida      # peças de cada modelo para a prévia
cd tests/view && MODELOS3D=../../tools/blender/saida VIEWS=predios bash render.sh /tmp/vista
```

## 3. Imagens (PNG)

Toda imagem da interface fica em `tools/arte/png/<nome>.png` (PNG com transparência, 8 bits):

- **Versão web:** `web/build.py` copia tudo para `arte/*.png` e lista os nomes em `arte.json`; o motor
  web registra cada nome como `arte:<nome>` em `ImageIds`. Funciona sem enviar nada.
- **Roblox:** `python3 tools/enviar_modelos.py --usuario SEU_ID --arte` envia cada PNG e grava
  `<nome> = <ID>` em `src/shared/ImageIds.luau`. Imagem enviada não se atualiza: para trocar, apague a
  linha dela em `tools/ids_imagens.json` e envie de novo.
- **Na interface:** `UI/Art.luau` → `Art.id(nome)` / `Art.image(pai, nome)` devolvem nil enquanto a
  imagem não tem ID; a tela deve ter um desenho por código (emoji, degradê) como reserva.

Retratos dos comandantes: `tools/blender/retratos/png/<id>.png` → `retrato_<id>` (`--retratos`).
Comandante novo (busto + corpo inteiro, no mesmo estilo dos outros, a partir do `look` de `Data.luau`):
`python tools/arte/comandantes.py <id> ... --folha docs/<nome>.png` (precisa do `bpy`; estatueta → foto de estúdio
→ `tools/arte/png/heroi_<id>.png` e `tools/blender/retratos/png/<id>.png`). Exemplo: `docs/comandantes_exclusivos.png`.
Bandeira do país do comandante (campo `from`): `assets/bandeiras/svg/<código>.svg` → PNG com
`node tools/bandeiras_png.js`, mais `SPEC`/`COUNTRY`/`DRAW`/`SOLID` em `src/client/Flag.luau` e a lista de
`web/build.py`. Países: br, us, su, uk, fr, ru, tr, vn, fi (Finlândia, 18:11, cruz 5+3+10 × 4+3+4).
Use PNG: o envio não converte formatos (WebP não passa).

### Ícones do Arsenal (`tools/arte/arsenal_icones.py`)

Gerados por código (Pillow), 128 × 128, fundo transparente, traço escuro e fio dourado (legíveis no painel
azul-petróleo). Refazer: `python3 tools/arte/arsenal_icones.py tools/arte/png --folha docs/arsenal_icones.png`.

| nome                         | o que é                                       |
|------------------------------|-----------------------------------------------|
| `arsenal_slot_weapon`        | Arma (fuzil)                                  |
| `arsenal_slot_head`          | Capacete                                      |
| `arsenal_slot_body`          | Colete/Uniforme                               |
| `arsenal_slot_feet`          | Bota                                          |
| `arsenal_slot_offhand`       | Mão secundária (binóculo)                     |
| `arsenal_slot_accessory`     | Acessório 1 (medalha)                         |
| `arsenal_slot_accessory2`    | Acessório 2 (bússola)                         |
| `arsenal_slot_accessory3`    | Acessório 3 (cronômetro)                      |
| `arsenal_raridade_comum`     | moldura cinza `#9aa3ad` (miolo transparente)  |
| `arsenal_raridade_incomum`   | moldura verde `#4caf50`                       |
| `arsenal_raridade_raro`      | moldura azul `#2f8ae0`                        |
| `arsenal_raridade_epico`     | moldura roxa `#9b59d6`                        |
| `arsenal_raridade_lendario`  | moldura dourada `#e9b949` (com coroa)         |
| `arsenal_joia_atk`           | joia de ataque (losango vermelho, espada)     |
| `arsenal_joia_def`           | joia de defesa (escudo azul)                  |
| `arsenal_joia_hp`            | joia de vida (octógono verde, cruz)           |
| `arsenal_joia_speed`         | joia de velocidade de marcha (divisa ciano)   |
| `arsenal_joia_gather`        | joia de coleta (hexágono âmbar, trigo)        |
| `arsenal_joia_hunt`          | joia de caça (estrela marrom, mira)           |
| `arsenal_mat_aco`            | Aço Temperado (lingotes)                      |
| `arsenal_mat_couro`          | Couro                                         |
| `arsenal_mat_lona`           | Lona (rolo)                                   |
| `arsenal_mat_latao`          | Latão (cartuchos)                             |
| `arsenal_mat_circuito`       | Circuitos (válvula)                           |
| `arsenal_mat_polvora`        | Pólvora (barril)                              |
| `arsenal_forja`              | ícone do prédio/aba do Arsenal (bigorna)      |

Uso sugerido no inventário: fundo da casa na cor da raridade escurecida, ícone do item a ~75% do tamanho e a
moldura da raridade por cima (veja a última linha de `docs/arsenal_icones.png`).
