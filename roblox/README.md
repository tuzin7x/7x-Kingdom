# 7x Kingdom — versão Roblox

Jogo de estratégia no estilo dos jogos de reino para celular, feito em Luau para o Roblox. Você constrói a base, coleta recursos, treina tropas, recruta comandantes e conquista o mapa. Os comandantes são líderes da 1ª Guerra Mundial, da 2ª Guerra Mundial e da Guerra Fria. Nome, história, mapa e arte são originais.

A versão para navegador, na raiz do repositório, continua servindo de protótipo e referência de balanceamento.

## Abrir no Roblox Studio

**Jeito rápido:** abra o arquivo `7xKingdom.rbxlx` no Roblox Studio (Arquivo → Abrir) e aperte **Play**.

**Para editar o código com o Rojo:**

```bash
# instale o Rojo 7.4 (https://rojo.space) e o plugin do Rojo no Studio
cd roblox
rojo serve            # depois clique em "Connect" no plugin dentro do Studio
# ou gere o arquivo de novo:
rojo build default.project.json -o 7xKingdom.rbxlx
```

O jogo abre sempre **com a tela deitada (paisagem)**: `StarterGui.ScreenOrientation = LandscapeSensor`.

### Salvar o progresso no Studio

O progresso fica no DataStore `7xKingdom_v1`. Para testar o salvamento no Studio:

1. Publique o lugar (Arquivo → Publicar no Roblox).
2. Ative **Configurações do jogo → Segurança → Enable Studio Access to API Services**.

Sem isso o jogo funciona normalmente, mas mostra o aviso "o progresso não está sendo salvo".

## Compras com Robux (Developer Products)

Todas as compras passam pelo servidor (`ProcessReceipt`). Cada recibo é entregue **uma única vez**, e o progresso é salvo antes de o Roblox ser avisado de que a compra foi entregue.

### Jeito automático (recomendado): cria os 55 produtos de uma vez

O script `tools/criar_produtos.py` usa a API oficial do Roblox (Open Cloud). Ele cria todos os produtos com o preço certo e cola os IDs em `src/shared/Products.luau` sozinho. Só precisa do Python 3, sem instalar mais nada.

1. Publique o jogo no Studio (Arquivo → Publicar no Roblox).
2. Em https://create.roblox.com/dashboard/credentials clique em **Create API Key**. Em **Access Permissions**, adicione **developer-product** (read e write) e escolha o seu jogo. Copie a chave.
3. Pegue o **Place ID**: é o número no endereço da página do jogo (`roblox.com/games/NÚMERO/...`).
4. Na pasta `roblox`, rode `python3 tools/criar_produtos.py --lugar NÚMERO`. A chave é pedida na tela e não aparece enquanto você digita.
   - Para só ver o que seria feito, sem criar nada, acrescente `--teste`.
   - Rodar de novo é seguro: produtos com o mesmo nome são reaproveitados.
   - **Emblemas do Perfil:** acrescente `--emblemas` (a chave também precisa de **legacy-universe.badge**). O Roblox
     dá alguns emblemas grátis por dia; o script cria só os grátis e para quando a cota acaba (rode de novo no dia
     seguinte). Para pagar os que passarem da cota (100 Robux cada), use `--pagar-emblemas`.
5. Abra o jogo de novo no Studio (ou `rojo build`) para ele pegar os IDs. Uma cópia dos IDs fica em `tools/ids_produtos.json`.

### Jeito manual

1. No **Creator Hub** → seu jogo → **Monetização → Developer Products**, crie um produto para cada item da tabela abaixo, com o mesmo preço.
2. Abra `src/shared/Products.luau` e cole os IDs em `PRODUCT_IDS`, por exemplo `gems_100 = 1234567890,`.

Enquanto um ID estiver em `0`, aquela compra só funciona no **Studio, em MODO DE TESTE**: nada é cobrado e aparece um aviso. Em servidores publicados, a compra fica bloqueada até você colocar o ID.

### Emblemas (Badges) do Roblox

Crie no Creator Hub (**Engajamento → Emblemas**) um emblema para cada chave abaixo e cole os IDs em `BADGE_IDS`, também em `src/shared/Products.luau` (ex.: `hq5 = 1234567890,`). O servidor confere as metas a cada 30 s e entrega pelo `BadgeService`. Emblema sem ID não é entregue, mas o progresso conta: quem já cumpriu a meta recebe quando o ID for colado.

`start` (QG 2) · `hq5` · `hq10` · `hq15` · `hq20` · `hq25` · `legend` (comandante lendário) · `ally` (aliança de jogadores) · `fort` (tomar um Forte) · `boss` (derrotar um chefão) · `arena` (10 vitórias na Arena) · `camp` (16 fases da Campanha)

| Chave | Robux | O que é |
|---|---|---|
| `gems_100` … `gems_13000` | 80, 400, 800, 1.700, 4.500, 10.000 | Pacotes de Diamantes (a primeira compra de cada um vem em dobro) |
| `hq_2` … `hq_25` | 80 a 10.000 | Oferta de cada nível do QG: aparece quando você sobe o QG e fica 48 h à venda, uma compra cada |
| `vip_1` … `vip_15` | 80 a 10.000 | Oferta de cada nível VIP (precisa ter o VIP correspondente) |
| `card_month` | 400 | **Cartão Mensal de Suprimentos**: 300 💎 na hora e, por 30 dias, 100 💎 + 1 aceleração de 15 min por dia (3.300 💎 no total). Renova quando faltam 3 dias ou menos, somando os dias |
| `pass_war` | 800 | **Passe de Guerra · Premium**: libera a trilha premium da temporada (2.600 💎, 13 Ordens de Convocação, Diários de Campanha, acelerações de 8 h) |
| `fund_war` | 800 | **Bônus de Guerra** (fundo de crescimento): compra única, 15.000 💎 liberados em 11 marcos do QG (QG 5 ao 25); quem compra tarde resgata os marcos que já passou |
| `law_1` … `law_7` | 80, 400, 800, 1.700, 2.000, 3.200, 4.000 | "Campanha do Deserto": libera e evolui o comandante exclusivo **T. E. Lawrence** |

As faixas de preço seguem as dos jogos do gênero: US$ 0,99 ≈ 80 Robux, 4,99 ≈ 400, 9,99 ≈ 800, 19,99 ≈ 1.700, 49,99 ≈ 4.500 e 99,99 ≈ 10.000. Todo pagamento é em Robux, a moeda do Roblox; na loja os preços aparecem como "800 Robux" (nunca "R$", para não confundir com reais).

**Comandante exclusivo:** as 7 partes da Campanha do Deserto custam 12.180 Robux no total (≈ US$ 150). Cada parte exige o nível VIP correspondente (VIP 1 a VIP 7) e a parte anterior. Juntas, as partes dão Lawrence e as insígnias para levá-lo a ★5. Ele não sai no recrutamento.

**VIP (0 a 15):**
- Pontos VIP vêm de três fontes: o login diário (200 no primeiro dia, +50 por dia seguido, até 800), o baú VIP diário e as compras (1,25 ponto por Robux).
- Cada nível dá mais velocidade de construção, pesquisa, treino, produção e coleta, e mais liderança.
- O VIP 6 e o VIP 12 dão +1 marcha cada.
- Também aumentam o tempo de "terminar grátis" e o número de ajudas da aliança.

**Proteções:**
- Se uma oferta não puder mais ser entregue (por exemplo, o tempo acabou enquanto o pagamento era processado), o jogador recebe o valor em Diamantes e não perde a compra.
- As **chances do recrutamento** (Lendário 2%, Épico 10%, Raro 28%, Comum 60%) aparecem antes de o jogador gastar Diamantes, como pedem as regras do Roblox para itens aleatórios pagos.

## Painel do Dono (para testar rápido)

No **Perfil**, lá embaixo, aparece o **🛠️ Painel do Dono** só para você: no Studio ou, no jogo publicado, para o criador (conta ou dono do grupo). Ele tem botões para dar recursos e Diamantes, terminar todos os tempos, subir o QG, deixar os prédios no nível do QG, subir o VIP, dar tropas e itens, tirar escudo/incêndio e **simular um ataque à base** (o inimigo chega em 6 s e roda a batalha na muralha).

O servidor confere quem pediu antes de aplicar qualquer atalho. Outros jogadores não veem o painel e, se tentarem chamar a ação, recebem "Só o dono do jogo pode usar isso". Atenção: no jogo publicado os atalhos mexem no **seu save de verdade**.

## Modelos 3D no Blender (grátis)

O jogo monta tudo com peças por código e já fica completo assim. Para deixar alguns modelos mais
caprichados, há scripts do **Blender** (programa 3D grátis e de código aberto) que criam os modelos
sozinhos, sem precisar abrir a interface:

1. Instale o Blender como módulo do Python: `pip install bpy` (a versão do bpy precisa combinar com a
   do Python; por exemplo, bpy 5.3 para Python 3.13).
2. Gere os modelos: `python tools/blender/modelos.py tools/blender/saida`.
   Cada modelo vira um `.fbx`, que vai para o Roblox, e uma prévia `.png`.
3. Envie para o Roblox: `python3 tools/enviar_modelos.py --usuario SEU_ID tools/blender/saida`.
   A chave de API precisa de "Assets" com read e write. Os IDs vão sozinhos para
   `src/shared/ModelIds.luau`.
4. No jogo, o servidor carrega esses modelos em `ReplicatedStorage.Modelos3D` (`src/server/Models3D.luau`)
   e o cliente pega cópias com `Models3D.get(nome, tamanho)`. Se um modelo não foi enviado, o jogo continua
   com as peças por código.
5. Confira um herói no Salão dos Heróis: ele deve ficar de frente para o tapete vermelho. Se todos os modelos
   aparecerem de costas, troque `M.GIRO = 0` por `M.GIRO = math.pi` em `src/client/Models3D.luau` e todos
   viram juntos.

**Prédios da cidade.** Os modelos `predio_<tipo>` ficam em `tools/blender/predios/` (QG, fazenda, siderúrgica,
quartel, hospital...). Assim que forem enviados, a cidade troca sozinha as peças por código pelo modelo do
Blender, no tamanho do terreno. Também dá para enviar uma versão por faixa de nível, com o nome
`predio_<tipo>_<faixa>`: a faixa vai de 1 a 5 e muda nos níveis 5, 10, 15 e 20. O QG já tem as 5 faixas (`predios/qg_niveis.py`).
As regras de modelagem estão no topo de `tools/blender/base.py`: frente virada para -Y, uma peça por cor
e 1 unidade = 1 stud.

**Mapa-múndi.** Os modelos `mapa_*` ficam em `tools/blender/mapa/`: os 5 pontos de coleta (`mapa_node_food`,
`_steel`, `_oil`, `_gold`, `_gems`), o Forte (`mapa_fort`), a Capital (`mapa_capital`), a base das nações rivais
(`mapa_ai`), os acampamentos inimigos (`mapa_mon_militia`, `_convoy`, `_bunker`, `_colossus`), o Trem Blindado
(`mapa_boss`), o vilarejo (`mapa_village`) e as bases dos jogadores em 4 tamanhos (`mapa_base_1` a `mapa_base_4`,
que mudam nos QG 5, 10 e 17; os telhados de material `telhado` ganham a cor do dono). O mapa troca as peças por código pelo modelo assim que ele chega,
pinta os telhados dos fortes na cor do dono e põe as bandeiras por cima. Peças de material que brilha no
Blender (lanternas, cristais, fogo) viram Neon no jogo. Para ver tudo junto:
`python tools/blender/mapa_previa.py <pasta_dos_fbx> mapa.png` (`--cam X Y ZOOM` aproxima a câmera).
Ao tocar num objeto do mapa, o painel mostra o modelo dele girando em 3D.

**Tropas e decorações.** `tools/blender/mapa/tropas.py` faz as tropas em miniatura estilizada (`tropa_inf_1..3`,
`tropa_art_1..3`, `tropa_tnk_1..3`), usadas nas marchas, no desfile e na cidade. `tools/blender/mapa/marcos.py` faz
o **Marco da Nação** de cada país (`decor_landmark_br`, `_us`, `_su`, `_uk`, `_fr`: Cristo no morro, estátua da tocha,
torre do Kremlin, torre do relógio e torre de ferro). Qualquer decoração da cidade usa `decor_<id>` quando enviada.

Também há uma vitrine animada: `python tools/blender/vila.py pasta br` monta o **Centro da Vila** de uma
nação (`br`, `us`, `su`, `uk` ou `fr`), com bandeiras ao vento, moinho, relógio, soldados de patrulha, tanque e
fumaça, e renderiza um vídeo MP4 (precisa do ffmpeg). Com `--quadro`, sai só uma imagem. O arquivo `.blend`
gravado junto abre no Blender para ajustar à mão.

## Bandeiras oficiais

As bandeiras das 5 nações seguem o desenho oficial, a partir de SVGs em domínio público guardados em
`assets/bandeiras/svg/`. `node tools/bandeiras_png.js 1024` gera os PNGs em `assets/bandeiras/`, usando o
Chromium do Playwright.

- **No jogo:** `src/client/Flag.luau` desenha cada bandeira por código, na proporção certa. Isso vale nos
  ícones da interface e nos panos 3D, que mostram os dois lados, com o verso espelhado como no tecido real.
- **Com as imagens exatas:** `python3 tools/enviar_modelos.py --usuario SEU_ID --bandeiras` envia os PNGs como
  imagens. Os IDs vão para `src/shared/ImageIds.luau` e, a partir daí, o jogo usa as imagens no lugar do desenho.

## Antes de publicar

- **Confira as regras do Roblox sobre figuras históricas reais.** Leia os Community Standards e responda ao **questionário de maturidade** (Experience Guidelines) no Creator Hub. A experiência usa líderes políticos e militares reais e temas da 2ª Guerra e da Guerra Fria. As descrições são neutras e factuais. As bandeiras são as oficiais de cada país, e a da União Soviética leva a foice e o martelo. Mesmo assim, verifique se a classificação e o conteúdo estão de acordo antes de lançar.
- Preencha os IDs dos Developer Products, como explicado acima.
- Ícone, miniaturas e descrição da página do jogo: já estão prontos em `docs/loja/` (ícone 512×512, 5 miniaturas 1920×1080 e o texto em português e inglês em `docs/loja/descricao.md`).
- Teste com 2 ou 3 jogadores no Studio (Test → Clients and Servers) para ver o salvamento e a troca de servidor.

## O que já existe

| Sistema | Detalhes |
|---|---|
| Base 3D | Muralha de concreto com torres e portão, avenidas, praça do QG com a estátua do seu melhor comandante, depósito de combustível, heliporto, campo de treino, lago e campos. 14 tipos de edifício com 5 estágios visuais. Peças animadas: relógio e holofotes do QG, moinho, cavalos de petróleo, radar, canhões, guindaste nas obras, soldados marchando, jipe e caminhão circulando e uma dupla de aviões de patrulha sobrevoando |
| Luz | Sol dourado com sombras suaves, cores vivas, brilho suave nas luzes e foco de miniatura que segue o zoom da câmera (tudo desliga no modo leve) |
| Dia e noite | Ciclo de 16 min no relógio do servidor (todos veem a mesma hora): dia longo, pôr do sol dourado, noite curta e azulada com os postes e as janelas acesos, amanhecer. Nuvens e névoa mudam de cor com a hora. Pode ser desligado no perfil |
| Efeitos | Anel de luz e faíscas ao subir de nível, texto "+quantidade" ao coletar, ícones que voam até o contador de recursos, explosão quando uma marcha chega à batalha |
| Interface animada | Tela de carregamento com dicas, janelas com degradê que abrem com salto, botões afundam ao toque, números dos recursos contam e piscam, avisos deslizam, faixas grandes de Vitória, Derrota, QG, VIP e Forte. Os atalhos da direita recolhem numa aba (◀/▶, com bolinha se houver aviso) para ver a base inteira no celular |
| Tropas em 3D | 9 modelos (3 tipos × 3 níveis) em miniatura estilizada (cabeça grande, capacete com aba, mochila, medalhas douradas, tanques de torre redonda com o comandante na escotilha e estrela branca): soldados com fuzil, fuzileiros e forças especiais de boina com porta-estandarte; canhão de campanha, obuseiro e caminhão lança-foguetes; tanque leve rebitado, médio e pesado de cano longo. Aparecem no Exército e no Treino |
| Recrutamento | Revelação animada do comandante (raios na cor da raridade, estrelas, "NOVO!"), com as chances de cada raridade visíveis na tela |
| Replay de batalha | Toda batalha (mapa, PvP, Fortes, defesa da base e Campanha) pode ser assistida rodada a rodada num campo de batalha 3D (terra de ninguém com arame e crateras, sacos de areia, bosque, colinas, vilarejo em ruínas e fumaça ao fundo): os comandantes frente a frente e os exércitos de verdade (proporção de infantaria, artilharia e blindados e o nível das tropas de cada lado) que somem com as baixas, clarões, explosões, habilidade do comandante e o derrotado caindo no fim |
| Prévia 3D dos edifícios | Ao tocar num edifício, o modelo 3D gira na janela, com o estágio visual atual (1 a 5) |
| Ofertas | Cartões com os itens em ícones, selo "% de valor" e botão de preço brilhando; pacotes de Diamantes com fita de DOBRO; a próxima oferta do QG aparece como cartão bloqueado |
| Telas | Aliança com brasões (escudo colorido pela sigla, prévia ao digitar), Evento e Diárias com trilha de baús, tarefas e conquistas em cartões com ícone, Perfil com a estátua do comandante principal, folha de serviço, interruptores e o Modo foto (esconde a interface e faz um giro de câmera pela base), Relatórios com selo de vitória ou derrota, Correio com envelopes e rankings com pódio |
| Mapa por setores | 216×216 casas (3x o mapa antigo) com a **Capital** no centro, **4 Fortes** a 45 casas dela e anéis de bases e recursos. Continente com costa recortada, lagos de margem redonda com praia de areia, matas fechadas e serras com picos de rocha em cristas de terreno e pontas nevadas, pedregulhos redondos no capim. O terreno monta aos poucos (alguns milissegundos por quadro) e só os pedaços do cenário, pontos de coleta e acampamentos perto da câmera ficam montados, para o celular aguentar o mapa grande. Estradas de terra, trincheiras, crateras, vilarejos, postes de telégrafo e nuvens que passam fazendo sombra. As matas abrem clareira em volta dos pontos de coleta e acampamentos. Marchas curtas (5 a 30 s), com linha até o destino e poeira atrás da coluna; a coluna mostra a mistura real de tropas (soldados, canhões rebocados e tanques). Minimapa no canto com o terreno, a sua base, Fortes, vilarejos, o chefão e outras nações; um toque leva a câmera até lá |
| Patrulha costeira | No mar em volta do continente, contratorpedeiros cinza (canhões, chaminés fumegando, bandeira na popa) escoltam cargueiros de comboio com caixotes no convés, com esteira de espuma; dois faróis listrados em ilhotas de pedra giram o facho à noite |
| Mapa-múndi vivo | Bosques com árvores de vários tons, plantações de trigo e feno com fardos e cercas vivas em volta dos vilarejos, sítios isolados com casa e celeiro, moinhos de vento com as pás girando, carcaças de tanques queimados (algumas ainda fumegando), casas em ruínas, arame farpado diante dos Fortes e três aviões de patrulha dando voltas sobre o continente |
| Bases que crescem no mapa | A sua base e as dos outros jogadores no mapa-múndi mudam com o QG, em quatro estágios: paliçada de madeira com barracas e fogueira (QG 1–4), muralha de pedra com torres e quartel (5–9), fortaleza com ameias, portão em arco, fábrica com chaminé e tanque no pátio (10–16) e cidadela com muralha dupla, palácio de colunas com cúpula dourada, torres com cúpulas e holofotes à noite (17+). As nuvens passam acima da câmera no zoom normal (só a sombra corre pelo chão) e aparecem ao afastar o zoom |
| Comandante da Guarnição | Nas Fortificações (ou na tela de qualquer comandante, botão "🛡️ Defender a base") você escolhe quem defende a base contra as nações rivais e contra ataques de outros jogadores. O escolhido usa os bônus e a habilidade dele e ganha XP a cada ataque repelido (60 × nível do QG); se estiver fora numa marcha, defende o comandante livre mais forte. Sem escolha, fica no automático. O defensor aparece em 3D sobre o portão da muralha, entre sacos de areia e uma flâmula (toque nele para trocar) |
| Títulos de Guerra | No Banco Nacional (QG 5+) ou na Central de Atividades: aplique Ouro em títulos de 1 dia (+5%), 3 dias (+18%) ou 7 dias (+50%), com +3% nos juros por nível VIP. Até 3 títulos ao mesmo tempo e limite de 2.000 × nível do QG aplicados. Cofre 3D com as barras de ouro crescendo, cartaz de época e um fato histórico real sobre os títulos de guerra (EUA, Brasil, Reino Unido, Canadá) |
| Crônica da Guerra | Metas coletivas de **todos os jogadores de todos os servidores** (como o Monumento do Rise of Kingdoms), na Central de Atividades a partir do QG 2: 8 etapas por temporada (Mobilização Geral, Esforço de Guerra, Limpeza do Front, Ofensiva de Verão, Torneio das Nações, Assalto aos Fortes, Produção Total, Rumo à Vitória), cada uma com até 3 dias. O progresso soma tropas treinadas, edifícios melhorados, inimigos derrotados, fases da Campanha, vitórias na Arena ou Fortes capturados, conforme a etapa. Meta batida = prêmio para todos; a tela mostra a linha do tempo, o progresso global, a sua contribuição e os prêmios liberados. A cada temporada as metas crescem 50%. O registro global fica num DataStore e cada servidor grava a soma dos seus jogadores a cada minuto (UpdateAsync, sem perder o que os outros gravaram) |
| Guerra das Nações | Disputa semanal entre Brasil, Estados Unidos, União Soviética, Reino Unido e França (QG 3, com nação escolhida). Cada atividade soma pontos de guerra para a sua nação: ataque em grupo 80, vitória contra comandante 60, inimigo derrotado 30, Campanha/Arena 20, obras e pesquisas 15, treinos, coletas e convocações 10, e assim por diante. O placar soma todos os servidores (DataStore com uma chave por semana, gravado a cada minuto com UpdateAsync) e aparece em barras nas cores de cada nação. Quatro baús pessoais na semana (300 a 7.000 pontos) e, na semana seguinte, quem fez 300+ pontos recebe o prêmio da colocação da nação (de 500 💎 + 3 Ordens de Convocação no 1º a 100 💎 no 5º). O placar vem só do servidor e não é salvo |
| Monumento da Vitória | A partir do QG 6: meta da semana de todos os servidores juntos. Cada doação de recursos (até 5 por dia, +10 💎 cada) assenta um bloco; em 300, 1.200, 3.000 e 6.000 blocos o monumento sobe de etapa (Alicerce, Pedestal, Estátua de Bronze, Chama Eterna) e cresce em 3D na praça da Capital, com andaime e guindaste na etapa em obra. Quem doou 3+ vezes na semana abre o baú de cada etapa, e cada etapa nova tem inauguração com fogos na tela |
| Pódio da Fama | Na praça da Capital, os 3 comandantes mais fortes do ranking viram estátuas de ouro, prata e bronze batendo continência, em pedestais de mármore com o nome por cima. Do outro lado, um mastro alto hasteia a bandeira da nação que lidera a Guerra das Nações na semana. Tudo se refaz sozinho quando o ranking ou a liderança mudam |
| Convocação Especial | No topo da tela de recrutamento: a cada semana um comandante lendário fica em destaque (Stalin, Churchill, Kennedy e Khrushchev em rodízio), em 3D sobre um pedestal dourado com raios. Chances mostradas no painel: Lendário 3% (o destaque é metade disso, 1,5%), Épico 12%, Raro 30%, Comum 55%; o destaque sai **garantido** no 30º recrutamento sem ele (a garantia zera na troca de semana). 1× por 150 💎 ou 10× por 1.350 💎 (10 pelo preço de 9), com a grade de resultados e a revelação animada do melhor comandante. Sorteio no servidor |
| Jazidas de Diamantes | A partir do QG 4 surgem no mapa-múndi até 3 jazidas (uma nova a cada 10 min): rocha de basalto com cristais azuis brilhando, lampião aceso e acampamento de garimpo. Coleta como qualquer recurso (taxa menor); a carga volta como 💎 Diamantes. Nível 3 perto da base rende mais. Surgimento e coleta no servidor |
| Códigos de Resgate | Botão **🎟️ Códigos** no Perfil abre um bilhete da Intendência para digitar o código (espaços, traços e acentos não importam). Cada código vale uma vez por conta; alguns pedem nível do QG e os de datas históricas só valem no mês da data (Vitória na Europa, Dia D, Pouso na Lua, Armistício, Queda do Muro, Trégua de Natal), voltando todo ano. Cinco erros seguidos pedem 1 minuto de espera. Lista dos resgatados com a história de cada código. Conferido no servidor |
| Posto de Intendência | Na aba Membros da aliança (QG 5+): **📦 Enviar recursos** a outro membro — escolha Comida, Aço, Petróleo ou Ouro e a quantidade (10%, 25%, 50% ou o máximo); 15% ficam no transporte. Limite diário de 40.000 × nível do QG (Petróleo pesa 2,5× e Ouro 8×). Quem recebe é avisado mesmo offline, e as últimas remessas aparecem no topo da aba. O servidor confere que os dois são da mesma aliança, cobra e entrega pela caixa de eventos; se a entrega falhar, devolve tudo. Na base, dois caminhões carregados com caixotes da cor do recurso saem pelo portão (ou entram com a bandeira da aliança, ao receber) e a cancela sobe para eles passarem |
| Roblox social | Placar na lista de jogadores do Roblox (**Poder** e **QG**, atualizado a cada 30 s), 12 **Emblemas do Roblox** entregues pelo servidor (seção no Perfil com os cumpridos acesos) e botão **👥 Convidar** no Perfil, que abre a janela oficial de convite do Roblox (sem prêmio pelo convite) |
| Apoio Aéreo | Na janela de um acampamento inimigo (QG 6+): **✈️ Bombardear** manda uma esquadrilha (Hurricane, Il-2, P-47, Stuka, B-25) que abate 10% a 25% das tropas do acampamento (sobe com o QG) antes do seu ataque. Vale por 15 min ou até a próxima batalha ali; uma missão a cada 30 min. No mapa, três aviões em V saem da sua base, soltam bombas com explosões e o alvo fica com crateras em chamas e o selo "💥 -X%". Atalho na Central de Atividades leva ao acampamento mais perto. Calculado no servidor |
| Formações de combate | Na marcha de ataque: ➖ **Linha** (equilibrada), 🔺 **Cunha** (QG 4: +8% ataque, −5% defesa), 🦔 **Ouriço** (QG 4: +8% defesa, −5% ataque) e 🦀 **Pinça** (QG 8: +5% ataque e +5% vida, só com os três tipos de tropa, 15% de cada). Cada uma com a história real da tática; a última escolhida vira o padrão. No mapa-múndi, a coluna se arruma no formato escolhido (ponta de lança, blocos em pares ou duas pontas). Aplicada na batalha pelo servidor |
| Títulos do Reino | O líder da aliança que domina a **Capital Central** vira 👑 **Marechal do Reino** e, no Gabinete do Marechal, entrega os quatro ministérios a comandantes do ranking por 24 h, com cerimônia de medalha para quem assume: ⚔️ Guerra (+5% ataque), 🛡️ Defesa (+5% defesa), 🏭 Indústria (+10% produção) e 🚚 Transportes (+10% coleta, +5% marcha). Um cargo por comandante, sem autonomeação. Na Capital do mapa-múndi aparecem estandartes da aliança, tapete vermelho com guarda de honra, coroa dourada girando e holofotes à noite, troca do mesmo cargo a cada 1 h. O registro fica num DataStore global e vale em todos os servidores (aviso pelo MessagingService); quem confere e grava é o servidor |
| Radar de Alerta | Quando outro comandante marcha contra a sua base, o radar avisa antes da chegada: sirene, contagem no topo da tela e a coluna vermelha saindo da base dele no mapa. Na base 3D, sirenes giratórias vermelhas acendem nas quatro torres e soldados sobem na muralha. Um Cessar-Fogo ativado a tempo é avisado na hora ao atacante, que encontra a base protegida e volta; se ele recua, o alerta some. Tudo passa pelo servidor |
| A base trabalhando | Cenas 3D que só aparecem enquanto a tarefa corre: com o Hospital tratando feridos, a ambulância vai e volta do portão com a sirene acesa e padioleiros levam a maca até a porta; com pesquisa em andamento, uma bobina de Tesla solta faíscas ao lado do Centro de Pesquisa e um cientista de jaleco circula; no treino de infantaria, um pelotão corre em volta do pátio do quartel; no treino de blindados, um tanque faz o teste de pista diante da fábrica |
| Reforços da Aliança | Na lista de membros, 🪖 **Reforçar a base** manda tropas para guarnecer a base de um aliado (vagas pela Embaixada: 3.000 + 1.500 por nível; até 3 bases ao mesmo tempo). Os reforços entram na defesa contra ataques de outros comandantes e dividem as baixas na proporção de cada um; quem mandou é avisado das perdas. Quem mandou chama de volta a qualquer hora e quem recebeu pode dispensar; o que não couber volta na hora. Na base 3D aparece um acampamento com barracas, bandeira azul da aliança e o pelotão em forma ao lado da Embaixada. O servidor confere a aliança no envio |
| Território da Aliança | Oficiais e o líder fincam 🚩 bandeiras no mapa-múndi (QG 6, 30.000 aço + 15.000 petróleo de quem finca). Cada bandeira cobre um raio de 6 quadrados por 7 dias; bases da aliança dentro do território ganham +10% de coleta e +3% de defesa. O número de bandeiras cresce com os membros (1 a cada 5, até 6), bandeiras da mesma aliança precisam se espalhar e territórios de alianças diferentes não se encostam. No mapa 3D cada bandeira tem mastro com estandarte ao vento, sacos de areia, barraca e fogueira, e um anel brilhante no chão (azul para a sua aliança, outras cores para as rivais); o radar do painel do lugar tinge os quadrados do território. O registro é global (DataStore + aviso entre servidores) e o servidor confere cargo, lugar e custo |
| Caça ao Tesouro | Mapas do Esconderijo (1 grátis por dia e 20% de chance a cada marcha de coleta, até 3 por dia) revelam um X no mapa-múndi a 6–16 quadrados da base. A qualidade é sorteada (📦 Caixote do Exército 70% · 🧰 Cofre de Campanha 25% · 👑 Baú do Estado-Maior 5%) e cada uma tem sua tabela de prêmios, com todas as chances no painel. Um jipe com sapadores sai da base, a equipe cava com pás (torrões voando, lampião, caixotes) e, no fim, o baú se abre no 3D com moedas, gema e clarão na cor da qualidade, junto com uma abertura animada na tela. Dá para terminar na hora com 20 💎. Sorteios e entrega no servidor |
| Espionagem | Batedores (jipe com antena) revelam tropas, comandante e recursos de um alvo por 15 min. Custa ouro, no máximo 2 ao mesmo tempo; o jogador espionado recebe aviso. Sem espionar, o alvo mostra "?" |
| Território | Capturar um Forte ou a Capital dá um bônus de território por 2 h, além de Diamantes e uma peça de equipamento |
| Transferência de Base | Toque num lugar vazio do mapa-múndi: abre um radar 15 × 15 com o terreno e tudo o que há por perto (Fortes, nações rivais, jogadores, inimigos, recursos) e mostra o espaço que a base ocupa. Dá para levar a base inteira para lá: a primeira vez é grátis com QG abaixo de 6, depois usa o item Transferência de Base (loja) ou 1.000 diamantes. Precisa de terreno firme 5 × 5 livre e de todas as marchas em casa; o servidor confere tudo |
| Multiplayer | Bases de jogadores reais no mapa (de todos os servidores), ataque PvP com escudo de proteção, ranking de poder do reino, com aba de **Ranking de Alianças** (poder somado dos membros no top 100, pódio com os brasões) |
| Alianças reais | Criar (300 💎) ou entrar, cargos (líder, oficial, membro), chat filtrado pelo TextService, pedidos de ajuda nas filas, presentes, ataque em grupo contra Fortes e a Capital, bônus de Forte para todos os membros |
| Tecnologia da Aliança | Aba 🔬 no painel da aliança: 7 tecnologias (produção, construção, treino, ataque, defesa, coleta, marcha) com 10 níveis que valem para todos os membros. Cada membro faz até 20 doações por dia (recursos conforme o QG), com crítico mostrado no painel (2% ×5, 10% ×2); ranking de doadores, aviso no chat quando uma tecnologia sobe e **Loja de Honra** (a Honra vem das doações) |
| Eventos semanais | 5 eventos em rodízio (Esforço de Guerra, Mobilização Geral, Caçada no Front, Corrida Logística, Semana dos Comandantes). Troca toda segunda 00:00 UTC. Pontos por atividade, 5 baús por faixa e prêmios por posição no ranking do reino, entregues pelo correio |
| Campanha | 4 caminhos (Trincheiras, Blindado, Artilharia, Logística) com 8 fases cada; energia de 60; o primeiro clear de cada fase dá uma peça do conjunto do caminho. Tocar numa fase abre o Relatório de Inteligência com a história real dela (data, lugar e o que aconteceu, das trincheiras do Somme à queda do Muro de Berlim), o tamanho do inimigo e a liderança do seu comandante, antes de atacar |
| Comandantes | 25 líderes históricos + Lawrence (novos: Joffre, Brusilov, Bradley, Rokossovsky, Slim, Ridgway e Marshall) (exclusivo VIP), cada um com retrato e estátua 3D (quepe, bigode, óculos, medalhas, uniforme da época) que gira na ficha e na revelação, com XP, estrelas, 3 árvores de talento (Ataque, Defesa, Logística) e 4 espaços de equipamento com bônus de conjunto (2 e 4 peças). Cada ficha traz 3 fatos históricos com data, escritos de forma neutra |
| Combate | Simulação por rodadas no servidor, com vantagem de tipo, bônus do comandante, habilidade a cada 3 rodadas e recuo abaixo de 30% |
| Nações rivais | 6 IAs que crescem e atacam a partir do QG 4, com aviso de 30 s |
| Academia Militar | Quiz histórico diário: 5 perguntas por dia (as mesmas para todos) entre 48 sobre a 1ª Guerra, a 2ª Guerra e a Guerra Fria, com explicação depois de cada resposta. Ouro por acerto e bônus por acertar todas; conta como missão diária |
| Sala de Criptografia | Aba 🔐 Código nas Missões: uma mensagem real da época por dia (Tora Tora Tora, o verso da BBC antes do Dia D, "A cobra vai fumar" da FEB, Churchill, Kennedy, Reagan, Apollo 11...) chega cifrada. Gire o rotor até a fita mostrar palavras de verdade, a tabela de letras muda ao vivo e o servidor confere a posição. Prêmio diário em diamantes e ouro, conquista Criptoanalista e a história da Enigma e de Bletchley Park |
| Roleta de Suprimentos | Roda animada com 8 prêmios (recursos, acelerações, manual, Diamantes e Ordem de Convocação): 1 giro grátis por dia e até 10 giros extras por 40 💎. As chances de cada prêmio aparecem na tela e o sorteio roda no servidor |
| Passe de Guerra | Temporada de 28 dias com nome da época (Trincheiras, Blitzkrieg, Ponte Aérea…), 30 níveis. O XP vem dos pontos das missões diárias; nível extra por 100 💎. Trilha grátis para todos e trilha premium (compra por temporada), botão "Resgatar tudo" e aviso no botão lateral 🎖️ |
| Promoção de tropas | Na tela de treino: tropas T1/T2 sobem para T2/T3 pagando só a diferença de custo e de tempo (usa a fila do prédio; as tropas saem do exército enquanto são promovidas) |
| Janela de recompensas | Todo resgate (baús, passe, correio, login, VIP, conquistas, cartão) abre uma janela com raios girando e os prêmios entrando um a um; ao fechar, os recursos voam para o topo |
| Nações | Brasil, Estados Unidos, União Soviética, Reino Unido ou França (como as civilizações do gênero): bônus permanente, bandeiras da base (torres, portão e QG) nas cores da nação, bandeirinha no perfil e um comandante de presente na primeira escolha (Mascarenhas, Patton, Konev, Montgomery ou Foch; insígnias se já tiver). A tela abre sozinha depois do QG 2; trocar custa 1.000 💎 |
| Uniformes | Cada comandante pode vestir Camuflado de Selva, Deserto, Inverno, Gala ou Desfile Dourado (500 a 1.500 💎): muda o retrato, a figura 3D e a estátua na base, e dá +1,5% a +3% de ataque e defesa às tropas que ele lidera. Quem usa terno não troca de roupa |
| Jornal do Front | Aba "📰 Jornal" nas Missões: um jornal de época com o fato histórico do dia (63 datas reais da 1ª Guerra, da 2ª Guerra e da Guerra Fria; sem data exata, mostra o fato mais próximo) e as próximas edições. Ler dá ouro e 💎 todo dia; 7 dias seguidos dão bônus de leitor fiel |
| Vice-comandante | A partir do QG 5, cada marcha leva um comandante principal e um vice (como as duplas do gênero): o vice soma metade dos bônus de combate e coleta, dispara a própria habilidade a cada 4 rodadas, ganha metade do XP e aparece ao lado do principal no replay 3D |
| Trem Blindado (chefão do dia) | A partir do QG 3, um trem blindado 3D (locomotiva, vagão de artilharia com canhão girando e vagão antiaéreo) para todo dia num ponto do mapa perto da Capital. Todo o reino ataca o mesmo trem: 8 assaltos de 6 rodadas por dia (90% das baixas vão para o hospital), 5 metas de dano com baús, ranking diário entre servidores e uma barra de blindagem que soma o dano de todos. Quando o reino derruba o trem, quem atacou ganha um prêmio. Atalho 🚂 no menu lateral |
| Cut-in de habilidade | No replay das batalhas, quando um comandante usa a habilidade, o retrato dele entra deslizando numa faixa azul (você) ou vermelha (inimigo) com o nome do golpe |
| Museu de Guerra | Prédio neoclássico 3D na base (pórtico com colunas, tanque da Grande Guerra, caça num mastro, pedaços do Muro de Berlim e canhão no jardim) com 15 relíquias reais, 5 por era (Capacete Adrian, Cher Ami, Mark I, Enigma, distintivo da FEB, Sputnik, Linha Direta Washington–Moscou…), cada uma com a história contada. Elas caem do Trem Blindado, dos Fortes, da Campanha, da Arena e dos inimigos do mapa (chances mostradas); repetidas viram fragmentos para restaurar até o nível 5. Cada peça dá um bônus permanente, e a coleção completa de uma era dá um bônus extra. Peça nova abre uma vitrine animada: facho de luz na cor da raridade, a relíquia girando para dentro do vidro e a ficha do museu com a história. Botão 📜 Linha do Tempo: os 63 fatos do Jornal do Front em ordem de 1914 a 1991, separados por ano, com filtro por era; toque num fato para ler a história |
| Defesa da Base 3D | Quando a ofensiva de uma nação rival chega, a coluna inimiga (tanques, infantaria e lança-foguetes tingidos de cinza, com flâmulas vermelhas) avança pela avenida até o portão e troca tiros com as torres da muralha, com traçantes e explosões. Se a defesa vence, a muralha destrói a coluna; se perde, os sobreviventes invadem pelo portão e a base pega fogo: chamas e fumaça preta nos telhados, -20% de produção até tocar em "🚒 Apagar fogo" (ou 20 min passarem). O resultado só aparece no fim da animação |
| Desfile Militar | Tribuna de Honra 3D na saída do portão (toldo listrado, autoridades, púlpito, bandeiras). Uma vez por dia (QG 4+, 100 tropas), porta-bandeiras, banda com tambores, as melhores tropas de cada tipo e uma esquadrilha em formação desfilam pela avenida, com público de bandeirinha nas calçadas e confete. Dá moral alto por 2 h (+5% ataque, +10% treino) e ouro; cada dia é inspirado num desfile real com data (Paris 1919, Londres 1919, Libertação de Paris 1944, volta da FEB 1945, Moscou 1945, Berlim 1945, Nova York 1946, Londres 1946, Apollo 11 em 1969). Conquista "Mestre de Cerimônias" |
| Comboios do Atlântico | Porto 3D na margem do lago (cais sobre estacas, guindaste de pórtico, armazém de tijolos, farol listrado) com três navios Liberty. A partir do QG 5, cada navio zarpa por uma rota (Atlântico Norte 1 h, Comboio do Ártico 4 h, Atlântico Sul Recife → Gibraltar 8 h), sai navegando pelo lago e volta carregado de caixas. O risco de ataque de U-boat (perde metade da carga) aparece em cada rota e é sorteado no servidor; a escolta naval paga em petróleo corta o risco pela metade. História da Batalha do Atlântico e da entrada do Brasil na guerra |
| Central de Atividades | Botão 🧭 no HUD que junta, numa grade com ícones, os sistemas da base: Trem Blindado, Ponte Aérea, Mascotes, Vilarejos, Desfile, Operações Especiais, Comboios, Corrida Espacial, Museu e Decorações. Cada cartão mostra o status (ataques que faltam, caixas na base, equipes de volta, navios no porto…), uma bolinha vermelha quando há algo para fazer e o cadeado com o nível do QG que libera. Com isso os atalhos laterais ficam em duas linhas |
| Visitar bases | No mapa-múndi, toque na base de outro jogador real e em "👁 Visitar a base": a sua base 3D dá lugar à dele, montada com o resumo que vai no cartão público (nível de cada prédio, nação e bandeiras, decorações, estátua do melhor comandante com o uniforme, mascote passeando e foguetes da Corrida Espacial). O HUD some e fica só a faixa "Visitando a base de…" com o botão de voltar; toques não abrem nada enquanto você visita. Na faixa há "🫡 Prestar continência": até 5 jogadores diferentes por dia, dá ouro a quem visita e o dono recebe o aviso (contado no perfil e na conquista "Respeitado") |
| Operações Especiais | Na Central de Atividades (QG 4+): três missões históricas por dia, uma de cada dificuldade (★ 1 h, ★★ 3 h, ★★★ 8 h), sorteadas de 13 operações reais — Dínamo, Mincemeat, patrulhas da FEB, Batalhão Suez, Ponte Pegasus, Jaywick, Cabanatuan, Túnel de Berlim, Ivy Bells, Gunnerside, Frankton, Pointe du Hoc e Chariot. Mande um comandante parado (ele fica ocupado e não marcha); a chance de sucesso aparece antes de enviar (dificuldade + raridade + estrelas + nível, de 30% a 95%) e é a mesma usada no sorteio da volta. Sucesso dá ouro e Diamantes (e 25% de chance de relíquia nas ★★★); na falha, a equipe volta com um quarto do ouro. Um helicóptero 3D fica no heliponto da base: quando a equipe parte, o rotor acelera, ele decola com a câmera acompanhando e some no horizonte; quando a missão termina, volta e pousa |
| Mascotes de Guerra | Na Central de Atividades (QG 3+): 7 animais de verdade das guerras, montados em 3D com pernas que andam, rabo que abana e cabeça que olha em volta — Sargento Stubby (cão da 1ª Guerra, com a capinha de medalhas), Chips, a yorkshire Smoky, o gato Simon do HMS Amethyst, a égua Sargento Reckless da Coreia com as caixas de munição, o urso Wojtek de Monte Cassino e Laika, da Sputnik 2. Cada um dá um bônus (vida, defesa, construção, produção, coleta, ataque, treino) de +0,5% por nível até o 10, subindo com ração (comida). Stubby, Chips e Reckless saem pelo nível do QG, Smoky, Simon e Wojtek por Diamantes e Laika depois do primeiro lançamento da Corrida Espacial. O mascote em campanha vai trotando ao lado das suas colunas no mapa-múndi, passeia pela praça do QG, para nos cantos e pula com corações quando é adotado, alimentado ou tocado; brincar com ele uma vez por dia dá ouro e Diamantes |
| Vilarejos do mapa-múndi | 12 vilarejos reais das duas guerras (Sainte-Mère-Église, Bastogne, Passchendaele, Vimy, Prokhorovka, Montese da FEB e outros) em lugares fixos do mapa, calculados igual no cliente e no servidor. Cada um tem casinhas, igreja com torre, poço e plantação. A partir do QG 4, um avião de reconhecimento (pago em petróleo) voa até o vilarejo, dá uma volta por cima e o liberta: a bandeira sobe com fogos, a patrulha traz suprimentos (chances mostradas, sorteio no servidor) e o vilarejo passa a mandar tributo diário de ouro e comida. Um fato histórico de cada vilarejo no painel |
| Caça aos Submarinos | Na Central de Atividades (QG 6+): 2 caçadas por dia num quadriculado 8×8 de mar em 3D. A frota inimiga (cruzador auxiliar, 2 contratorpedeiros e 2 submarinos, sem encostar um no outro) fica escondida no servidor; você toca numa casa e o destróier gira as torres e atira: o projétil voa em arco e cai com coluna de água (boia branca) ou acerta com fogo e fumaça. Navio com todas as casas atingidas aparece tombando e afundando; no fim, os que escaparam aparecem como sombras. 32 tiros, ouro por acerto, +3 💎 por navio e +25 💎 pela frota inteira |
| Idioma: Português / English / Español | Na primeira entrada aparece a escolha de idioma (já marcada pelo idioma da conta Roblox) e dá para trocar a qualquer hora em Perfil → Configurações. A escolha fica salva no servidor. A tradução é feita no cliente, na hora de mostrar: todo texto da interface, os avisos que vêm do servidor e as placas 3D passam pelo dicionário; em inglês os números viram 3,000 / 42.5K e ordinais 1st, 2nd (o espanhol escreve números como o português). Mensagens digitadas por jogadores, nomes de comandantes, códigos de resgate e as palavras dos quebra-cabeças (Morse e Cifra) nunca são traduzidos. Dica: deixe a tradução automática do Roblox desligada para inglês e espanhol, porque o jogo já traz a sua |
| Oficina de Blindados | Na Central de Atividades (QG 7+): quatro veículos históricos em 3D — Jipe Willys MB (QG 7, +1% de marcha por nível), Tanque Mark V (QG 9, +0,6% de defesa), T-34 (QG 12, +0,6% de ataque) e M48 Patton (QG 15, +0,6% de vida), até o nível 10. A linha de montagem fabrica 1 Peça por hora (guarda até 12), inimigos derrotados deixam Peças (25% de chance, 1 a 2) e dá para comprar até 10 por dia (20 💎 cada). A vitrine gira o veículo, a melhoria mostra o blindado entrando em cena e o escolhido desfila pelas avenidas da base (com flâmula dourada no nível 10). Tudo conferido no servidor |
| Defesa Antiaérea | Na Central de Atividades (QG 4+): 3 ondas por dia de 10 bombardeiros bimotores cruzando o céu de uma cidade com balões de barragem. Você toca no céu para atirar com um canhão antiaéreo de dois canos que gira e mira; o traçador sobe, a granada explode com clarão e fumaça preta 0,4 s depois (é preciso mirar à frente), e o avião atingido cai em parafuso soltando fumaça. O servidor sorteia os aviões e confere cada tiro (tempo, recarga de 0,35 s, 30 tiros, raio de 6 m): ouro por avião e 💎 se derrubar todos |
| Campo de Tiro de Artilharia | Minijogo diário (aba 🎯 Tiro das Missões, a partir do QG 2): 3 tiros por dia contra alvos a 60–200 m, com vento a favor ou contra. O jogador acerta o ângulo e a carga do obuseiro; o servidor calcula o arco (física de projétil com vento), a distância do erro e os pontos (até 3 m: 3 pts, até 8 m: 2, até 16 m: 1). Corte de câmera para uma pista 3D própria: clarão no cano, projétil com rastro de fumaça, explosão, cratera e o relatório do observador ("curto 4,6 m"). Ouro por ponto e diamantes por um dia perfeito; todo alvo tem um tiro na mosca possível (testado) |
| Telégrafo Morse | Minijogo diário (aba 📡 Morse das Missões, a partir do QG 2): uma palavra histórica por dia (SOS, RADAR, ENIGMA, FEB, OVERLORD, SPUTNIK, NAVAJO...) para transmitir tocando ponto e traço, letra por letra, com a tabela do código na tela. O servidor confere a transmissão e diz qual letra chegou errada; ao acertar, diamantes, ouro e o porquê da palavra |
| Bem-vindo de volta | Quem volta depois de 20 min ou mais fora recebe o "Relatório do Estado-Maior": quanto tempo ficou fora e tudo que ficou pronto (construtores livres, recursos nos prédios, caixas da Ponte Aérea, navios no porto, tributo dos vilarejos, missões, tiros, código, roleta, correio, relatórios, Trem Blindado, datas especiais), cada item com um botão "Ir" |
| Sapadores | Campo minado diário (aba 💣 Minas das Missões, a partir do QG 3): 9×6 casas com 9 minas, 2 campos por dia. As minas são sorteadas no servidor no primeiro passo (que nunca cai numa mina) e ficam escondidas do cliente; cada passo é conferido no servidor. Cada casa limpa vale ouro, o campo todo dá diamantes, dá para recuar com o ouro garantido, e uma mina pisada leva metade. Bandeiras para marcar as suspeitas |
| Muralha do Atlântico | Torre de desafio na Central de Atividades (QG 5+): 40 casamatas da costa da Normandia (setores Utah, Omaha, Gold, Juno, Sword, Pointe du Hoc…), cada uma mais forte, com defensor fixo. Casamata de concreto 3D na areia com canhão na seteira, ouriços tchecos e arame farpado (bandeira branca quando cai). Luta resolvida no servidor com replay; vitória não gasta tentativa, derrota gasta 1 das 5 do dia; prêmio maior a cada 5 casamatas; romper as 40 vira aviso no Chat do Reino |
| Presentes da Aliança | Quando alguém da aliança compra qualquer pacote, **todos os membros** (em qualquer servidor ou offline, pela caixa de eventos) ganham uma caixa, sem mostrar quem comprou: 📦 Suprimentos, 🎁 Munição ou 🧰 Baú do Estado-Maior conforme o preço. Prêmios fixos mostrados no painel, 24 h para abrir, até 30 guardadas, bolinha no botão Aliança. Recibo repetido não gera caixa de novo |
| Chat do Reino | Faixa 💬 no canto da base com a última mensagem; toque abre o chat de todos os servidores (MemoryStore com 2 dias de histórico + MessagingService). Texto filtrado pelo TextService para todos, respeita quem tem o chat desligado na conta Roblox (essa pessoa só vê os avisos), escrever abre no QG 3, intervalo de 5 s entre mensagens. O **Estado-Maior** anuncia sozinho os grandes feitos: Forte ou Capital tomados, comandante lendário recrutado, QG nos níveis 10/15/20/25 e a Corrida Espacial completa |
| Novos recursos | Quando o QG sobe de nível, abre um aviso com os recursos que acabaram de liberar (Campo de Tiro, Telégrafo e Criptografia no QG 2; Ponte Aérea, Arena e Trem Blindado no 3; Vilarejos e Desfile no 4; Comboios no 5; PvP no 6; Corrida Espacial no 8), cada um com botão "Ir" |
| Ponte Aérea | A cada 2 horas (a partir do QG 3) um avião de carga cruza a base e solta uma caixa de suprimentos de paraquedas, que desce balançando até pousar num dos 10 lugares livres dentro da muralha. Até 3 caixas esperam no chão; toque no 📦 para abrir uma ou todas. Conteúdo sorteado no servidor, com as chances mostradas (comida, aço e petróleo que crescem com o QG, aceleração, diamantes e o raro Chocolate do Halvorsen). Painel com a história real da Ponte Aérea de Berlim (1948–49) e conquista própria |
| Chuva de Suprimentos | A cada 3 horas, por 40 min (a partir do QG 2), 6 caixas descem de paraquedas em volta da sua base no mapa-múndi, em campo aberto (Madeira 70%, Prata 25%, Ouro 5%; a de Ouro tem facho de luz). Toque em Buscar e um jipe da patrulha sai da base até a caixa (até 2 patrulhas ao mesmo tempo e 24 caixas por dia). O tipo, o lugar e o conteúdo são sorteados no servidor, com as chances de cada caixa no painel. Pílula 🪂 no HUD e cartão na Central de Atividades |
| Festival da Vitória | De sexta a domingo (a partir do QG 2): atividades do jogo (coletar, construir, treinar, pesquisar, marchar, vencer…) dão Confetes, até 2.400 por dia. A cada 200 Confetes você ganha um Rojão (e 1 grátis por dia); cada rojão estoura sobre a base com fogos na cor do prêmio, sorteado no servidor com as chances mostradas (1% de Grande Final com 200 💎). Trilha de 5 baús; baús esquecidos chegam pelo correio quando o festival acaba. Balões coloridos e fogos no céu da base durante a festa |
| Dirigível Colosso | A cada 4 horas, por 45 min (a partir do QG 3), um zepelim 3D (casco em gota com faixas e emblema dourado, gôndola iluminada, luzes de navegação e hélices girando) contorna o mapa entre a sua base e a Capital. Cada jogador tem 6 disparos de canhão (um a cada 15 s); o dano é calculado no servidor e somado por todos do servidor, e a blindagem cresce com quem está jogando (até 8). Metas pessoais com baús, ranking de dano do servidor com prêmios por faixa pelo correio e, se o servidor derrubar o dirigível, o Baú do Colosso (chances no painel) para quem acertou |
| Pombo-Correio | A cada 20 min (a partir do QG 2) um pombo 3D com envelope dourado rodeia o seu QG por 6 min. Toque nele para pegar a carta: prêmio aleatório calculado no servidor (chances no painel) e uma curiosidade histórica. Até 12 cartas por dia |
| Labirinto das Trincheiras | Expedição semanal (QG 6) por 30 andares; a entrada é um portão 3D de troncos com capacete gigante, trincheiras de sacos de areia e um baú dourado, fora da muralha (toque para abrir). Em cada andar o servidor sorteia 3 portas: Combate (ouro), Elite (diamantes), Baú (chances no painel), Enfermaria (+35 de fôlego) ou Estandarte (+6% de ataque, defesa ou vida até o fim). A cada 5 andares um chefe. As lutas rodam no servidor contra um inimigo que cresce com o seu exército; derrotas cansam a tropa e, sem fôlego, dá para recomeçar uma vez por semana |
| Réveillon do Reino | De 30 de dezembro a 3 de janeiro, fogos 3D estouram sobre a base. Solte até 8 foguetes por dia: cada um sorteia um prêmio no servidor (chances no painel) e solta uma salva na cor do prêmio sobre o QG. Foguetes acumulados abrem os 3 baús da virada (8, 20 e 35) |
| Álbum de Figurinhas | 32 figurinhas da guerra em 4 páginas (tanques, aviões, navios e lugares), cada uma com uma curiosidade. Pacote de 3 grátis a cada 8 horas ou por 80 💎; a raridade é sorteada no servidor (Comum 70%, Rara 25%, Lendária 5%; mesma chance entre as da mesma raridade). Repetidas viram pontos de troca para escolher as que faltam; página e álbum completos dão prêmios |
| Futebol da Trégua | Durante a Trégua de Natal (15/12 a 6/1), até 2 disputas de pênaltis por dia na terra de ninguém, como em 1914. Você chuta e defende em 5 rodadas: o goleiro rival pula mais no canto onde você já chutou (chance de gol de cada canto na tela) e o batedor rival chuta 5 em 9 vezes no canto para onde olha. Sorteio no servidor. Gols da temporada abrem 3 prêmios (8, 20 e 40). Campo 3D na neve fora da muralha, com trave de madeira, casacos e capacetes como trave e torcida dos dois lados |
| Pescaria do Porto | Na Central de Atividades (QG 3+): cais 3D no lago com um pescador de folga, barquinho e cabana. 3 pontos de pesca (Cais do Porto, Barco de Pesca no QG 6, Alto-Mar no QG 10) e 15 espécies, da bota velha ao esturjão lendário, cada uma com peso sorteado e uma curiosidade. Uma isca grátis a cada 30 min (o balde guarda 6) e até 10 iscas extras por dia (20 Diamantes); paga ou grátis, o sorteio no servidor é o mesmo e as chances de cada ponto ficam na tela. Coleção com recordes de peso, 3 troféus (5, 10 e 15 espécies) e a conquista "Pescador" |
| Rali Pequim–Paris | Na Central de Atividades (QG 4+): refaça a corrida de 1907 de Pequim a Paris em 10 etapas reais (Passo de Nankou, Gobi, Urga, Baikal, Sibéria, Urais, Volga, Moscou, Berlim e Paris), cada uma com uma curiosidade. Em cada etapa você escolhe o ritmo: cauteloso, normal ou acelerado. Quanto mais rápido, maior a chance de imprevisto (pneu furado, atolado, motor quebrado), que custa horas; tempo e risco de cada ritmo e as chances de cada imprevisto ficam na tela, com sorteio no servidor. 3 etapas grátis por dia e até 5 galões extras (20 Diamantes). Garagem com motor, pneus e chassi (5 níveis, limitados pelo QG). No fim, o tempo total vale medalha de ouro, prata ou bronze, além de 3 troféus e a conquista "Piloto de Rali". Autódromo 3D a leste do estádio: pista oval de terra com zebras, pórtico quadriculado, arquibancada com torcida, boxe e dois carros de 1907 dando voltas |
| Horta da Vitória | Na Central de Atividades (QG 2+): 6 canteiros (abrem no QG 2, 2, 4, 6, 8 e 10) para plantar alface, cenoura, batata, tomate, milho e abóbora, de 20 minutos a 10 horas, cada um com uma curiosidade das Hortas da Vitória da 2ª Guerra. Regar uma vez corta 30% do tempo que falta. Colha um canteiro ou todos de uma vez: comida e ouro conforme o nível do QG. Em cada colheita há 5% de chance de legume de ouro (sorteio no servidor, chance mostrada na tela), que dá comida em dobro e Diamantes. 3 troféus e a conquista "Horta da Vitória". Horta 3D fora da muralha oeste: canteiros que mudam conforme a planta cresce, espantalho, galpão, galinheiro com galinhas, girassóis e o hortelão com o regador |
| Memória do Quartel | Na Central de Atividades (QG 3+): jogo da memória com 16 cartas (8 pares sorteados entre 12 objetos históricos, como o pombo Cher Ami, o Sputnik e o rádio de campanha). O servidor embaralha e revela cada carta, uma de cada vez; o cliente nunca sabe onde estão as outras. Par errado aparece por um instante e volta; par certo fica aberto com a curiosidade do objeto. Até 4 erros: 3 estrelas, até 8: 2, mais: 1, com prêmio maior por estrela (3 estrelas também dão Diamantes). 3 partidas grátis por dia e até 3 extras (15 Diamantes). Coleção de 12 cartas, recorde, 3 troféus e a conquista "Memória do Quartel" |
| Caça ao Espião | Na Central de Atividades (QG 5+): na estação de Berlim, 9 suspeitos com chapéu, casaco, óculos, bigode e objeto na mão diferentes. O servidor sorteia os suspeitos, o espião e as pistas (toda pista é verdade sobre o espião, e a primeira nunca resolve sozinha); o cliente nunca sabe quem é. Peça mais pistas, marque inocentes com ✖ tocando no retrato e acuse. Até 2 pistas sem erro: 3 estrelas; até 3 pistas e 1 erro: 2; senão 1. 3 acusações erradas encerram o caso com prêmio de consolação. 2 casos grátis por dia e até 2 extras (20 Diamantes). 3 troféus e a conquista "Caça ao Espião" |
| Voos para Berlim | Na Central de Atividades (QG 4+): a cidade cercada de 1948–49 faz um pedido por dia (carvão, farinha, leite e doces). Você manda os aviões do hangar (2 no QG 4, até 4), cada um com uma carga; o voo leva 15 min (ou pouse já por 5 Diamantes). No pouso, o servidor sorteia a neblina (12%: volta sem entregar) e, nos doces, a chance de carta (25%). Pedido completo abre o baú do dia com uma carta nova. Coleção de 12 cartas das crianças com fatos da Ponte Aérea, 3 troféus e a conquista "Voos para Berlim". Os aviões no ar aparecem dando voltas sobre a base e os doces descem de paraquedinha |
| Laboratório de Inventos | Na Central de Atividades (QG 6+): você começa com 5 elementos (metal, fogo, água, eletricidade e ar) e combina dois de cada vez nos frascos para descobrir 17 invenções do século XX, do vapor e do motor ao rádio, radar, foguete, satélite, computador e internet. O servidor confere cada receita; invenção nova dá prêmio uma vez só (maior nos degraus altos da árvore) e abre a curiosidade no Livro das Invenções. Combinações vazias gastam um dos 8 experimentos do dia (mais 4 por 10 Diamantes), repetir não gasta. Uma dica grátis por dia mostra um ingrediente. 3 troféus e a conquista "Laboratório de Inventos" |
| Linha de Montagem | Na Central de Atividades (QG 3+): quebra-cabeça de deslizar num quadro 4×4. Dois veículos iguais que se encontram viram o próximo da linha de 12: bicicleta, motoneta, moto, jipe, caminhão, blindado, locomotiva, navio, avião, helicóptero, foguete e satélite. Setas na tela, deslizar o dedo ou teclado. O servidor desliza o quadro e sorteia cada peça nova (bicicleta 90%, motoneta 10%, chances na tela). A partida acaba quando trava ou quando você entrega; o prêmio vem pelo melhor veículo (estrelas no blindado, navio e helicóptero, Diamantes do avião em diante). 3 partidas grátis por dia, até 3 extras por 10 Diamantes, 3 troféus e a conquista "Linha de Montagem" |
| Bingo do Quartel | Na Central de Atividades (QG 4+): cartela 5×5 (B I N G O, centro livre) com números de 1 a 75. O servidor sorteia cada bola entre as que ainda não saíram e carimba sozinho; a tela mostra a chance da próxima bola cair na sua cartela. Cada linha (fileira, coluna ou diagonal) paga na hora, os quatro cantos dão bônus e a cartela cheia dá o prêmio grande e uma cartela nova. 10 bolas grátis por dia e até 3 pacotes de 5 bolas por 10 Diamantes. 3 troféus por cartelas cheias e a conquista "Bingo do Quartel" |
| Cofre do General | Na Central de Atividades (QG 5+): descubra a senha de 4 luzes coloridas (6 cores, sem repetir) em até 8 tentativas. A senha é sorteada e guardada só no servidor; a cada tentativa ele responde quantas cores estão no lugar certo (●) e quantas estão em outro lugar (◐). Quanto menos tentativas, maior o prêmio (3 faixas com estrelas); errar tudo dá uma consolação. Dica do espião por 8 Diamantes (uma por cofre). Cada cofre aberto mostra uma curiosidade sobre códigos secretos da história. 2 cofres grátis por dia, até 3 extras por 10 Diamantes, 3 troféus e a conquista "Cofre do General" |
| Concurso de Aeromodelos | Na Central de Atividades (QG 2+): escolha o modelo (avião de papel, planador de balsa, biplano de elástico) e o ângulo (baixo, médio, alto) e lance. O vento do próximo lançamento é sorteado no servidor e mostrado antes (−3 contra a +3 a favor, 1 em 7 cada); a distância vem do modelo, do ângulo e do vento, mais um sopro sorteado de −3 a +3 m, e cada ângulo mostra a faixa prevista. Metas do dia (30, 42 e 55 m) pagam uma vez por dia; recordes liberam o planador (30 m) e o biplano (42 m). 5 lançamentos grátis por dia, até 3 pacotes de 3 por 5 Diamantes, 3 troféus e a conquista "Concurso de Aeromodelos" |
| Grande Prêmio da Cavalaria | Na Central de Atividades (QG 6+): a cada páreo correm 5 cavalos, cada um com a sua chance de vencer à mostra (32%, 24%, 20%, 14% e 10%, embaralhadas). Escolha um e dê a largada: o vencedor e a ordem de chegada são sorteados no servidor com essas chances, e a corrida é animada no painel. O prêmio é proporcional a 100 ÷ chance (a média é igual em qualquer cavalo); zebras de 14% ou menos pagam Diamantes e o 2º lugar ganha comida. 3 páreos grátis por dia e até 3 extras por 10 Diamantes, 3 troféus e a conquista "Grande Prêmio da Cavalaria" |
| Duelo Tático | Na Central de Atividades (QG 7+): suba a escada de 5 generais rivais. Em cada rodada você escolhe infantaria, cavalaria ou artilharia (cavalaria vence artilharia, artilharia vence infantaria, infantaria vence cavalaria). Cada rival tem a sua preferência mostrada em porcentagem, e a tropa dele é sorteada no servidor com essas chances; cada botão mostra a sua chance de vencer a rodada. Quem fizer 3 pontos primeiro vence; vencer sobe um degrau com prêmio maior, e vencer o 5º dá o título de Campeão. 3 partidas grátis por dia e até 3 extras por 10 Diamantes, 3 troféus e a conquista "Duelo Tático" |
| Quebra-Cabeça do Cartógrafo | Na Central de Atividades (QG 8+): um mapa rasgado em 3×3 peças com uma casa vazia; toque numa peça vizinha da casa vazia para deslizá-la e monte a figura (5 figuras: vale do castelo, porto, campo de batalha, floresta e ilha do tesouro). O embaralhamento é feito no servidor andando a casa vazia ao acaso a partir da figura pronta (sempre tem solução) e cada movimento é conferido lá. Até 30 movimentos vale 3 estrelas, até 50 vale 2, depois 1. 2 mapas grátis por dia e até 3 extras por 10 Diamantes, 3 troféus e a conquista "Quebra-Cabeça do Cartógrafo" |
| Batalha Naval do Almirantado | Na Central de Atividades ou no Tanque do Almirantado, a noroeste da muralha (QG 9+): duas frotas de 4 navios (3, 2, 2 e 1 casas, sem encostar) num mar 6×6. Você atira no mar do rival; acertou, atira de novo; errou, o almirante rival atira no seu mar até errar. A frota inimiga fica só no servidor e cada tiro do rival é sorteado lá, com a pontaria de cada almirante à mostra (35%, 70% e 100% de chance de caçar o navio que acertou). Radar 3×3 uma vez por batalha, frota reposicionável antes do primeiro tiro, escada de 3 almirantes com prêmio maior a cada degrau, bônus de vitória perfeita, 3 batalhas grátis por dia e até 3 extras por 10 Diamantes, 3 troféus e a conquista "Batalha Naval do Almirantado" |
| Bandeiras na Colina | Na Central de Atividades ou na Colina das Bandeiras, ao lado da Tenda dos Oficiais (QG 10+): painel de 7 colunas e 6 fileiras; você e o oficial rival soltam bandeiras pelo alto e quem fizer 4 em linha (de pé, deitado ou na diagonal) primeiro vence. Você sempre começa. A jogada do rival é calculada no servidor e o jeito de cada oficial aparece no painel: o Recruta vê a vitória em 50% das vezes e no resto joga ao acaso, o Sargento sempre ganha quando pode e sempre bloqueia, o Coronel pensa 4 jogadas à frente. Escada de 3 oficiais com prêmio maior a cada degrau, bônus de vitória relâmpago (até 10 bandeiras), prêmio de empate, 3 partidas grátis por dia e até 3 extras por 10 Diamantes, 3 troféus e a conquista "Bandeiras na Colina" |
| Enigma dos Brasões | Na Central de Atividades ou no Salão dos Brasões, ao sul dos trilhos (QG 5+): um quadro de brasões em que cada fileira, coluna e bloco tem todos os brasões uma vez só, em 4×4 (Recruta) ou 6×6 (Veterano). O quadro é gerado no servidor a partir de um padrão embaralhado e esvaziado casa por casa, sempre com uma única solução; a solução nunca vai ao cliente e cada brasão é conferido lá. 3 corações: cada erro custa um, e as estrelas saem dos corações que sobrarem. Paleta mostra quantos de cada brasão faltam; se os corações acabarem, o quadro mostra a solução. 3 enigmas grátis por dia e até 3 extras por 10 Diamantes, 3 troféus e a conquista "Enigma dos Brasões" |
| Oleoduto do Reino | Na Central de Atividades ou na Refinaria do Oleoduto, ao sul dos trilhos (QG 6+): quadro 5×5 de canos girados; o poço fica na borda esquerda e cada toque gira um cano. O petróleo dourado enche os canos ligados ao poço e você vence quando todos estiverem cheios. O quadro é gerado no servidor a partir de uma rede de canos que passa por todas as casas (sempre tem solução) e depois embaralhado; cada giro é conferido lá. O painel mostra os giros feitos e o mínimo possível, e as estrelas saem dos giros a mais (até +4: 3 estrelas, até +14: 2, mais: 1; limite de 150 giros). 3 oleodutos grátis por dia e até 3 extras por 10 Diamantes, recorde pessoal, 3 troféus e a conquista "Oleoduto do Reino" |
| Torres do Depósito | Na Central de Atividades ou no Pátio do Depósito, na faixa oeste ao lado do Campo de Aeromodelos (QG 4+): três plataformas e uma pilha de caixas de munição de tamanhos diferentes; leve a pilha inteira para a plataforma 🚩 Destino movendo uma caixa por vez, sem nunca pôr caixa grande sobre caixa pequena (como a Torre de Hanói). Cada movimento é conferido no servidor. 4 níveis (3, 4, 5 e 6 caixas) que liberam um depois do outro, mínimo possível de 2ⁿ−1 movimentos e estrelas pelo total (mínimo exato: 3 estrelas, até 50% a mais: 2, depois: 1), recorde por nível, limite de movimentos, 3 pilhas grátis por dia e até 3 extras por 10 Diamantes, 3 troféus e a conquista "Torres do Depósito" |
| Luzes da Árvore (Natal) | Só no Natal (15/12 a 6/1), na Central de Atividades ou na Árvore de Natal da cidade, ao sul dos trilhos entre o Laboratório e a estação (QG 3+): uma árvore de 24 lâmpadas; tocar numa lâmpada troca ela e as vizinhas (cima, baixo e lados) e a árvore fica pronta quando todas acendem. O quadro sai da árvore acesa com toques ao acaso (sempre tem solução) e o mínimo de toques é calculado no servidor por eliminação de Gauss em GF(2); cada toque é conferido lá. 3 níveis (Pisca-Pisca, Cordão Dourado, Grande Iluminação), estrelas pelos toques (mínimo: 3, até +4: 2, mais: 1). Cada árvore acesa pendura uma bola na Árvore de Natal 3D da cidade; com 24 na temporada, a estrela do topo acende e dá 200 Diamantes, 2 Ordens de Convocação e 3 acelerações. 3 árvores grátis por dia e até 3 extras por 10 Diamantes, 3 troféus e a conquista "Luzes da Árvore" |
| Cerco das Fichas | Na Central de Atividades ou no Clube do Cerco, no fim da fileira ao sul dos trilhos (QG 8+): tabuleiro 8×8 no estilo Reversi; cada ficha sua precisa cercar fichas do rival em linha reta, e as cercadas viram para a sua cor. Quem não tem jogada passa; quando ninguém joga, vence quem tiver mais fichas. As jogadas do rival são calculadas no servidor e o jeito de cada oficial aparece no painel: o Cadete pega a jogada que vira mais fichas em metade das vezes, o Major valoriza os cantos e foge das casas vizinhas a eles, o General pensa 3 jogadas à frente. Escada de 3 oficiais com prêmio maior a cada degrau, bônus por vencer com 40 fichas ou mais, prêmio de empate, 3 partidas grátis por dia e até 3 extras por 10 Diamantes, 3 troféus e a conquista "Cerco das Fichas" |
| Mosaico Secreto | Na Central de Atividades ou no Posto de Reconhecimento, depois do Clube do Cerco ao sul dos trilhos (QG 7+): nonograma de fotos aéreas secretas. Os números de cada fileira e coluna dizem os grupos de casas pintadas; escolha Pintar ou Marcar vazia e toque nas casas. A foto é sorteada e girada no servidor, a resposta fica só lá e cada casa é conferida na hora: errar custa um dos 3 corações e revela a casa. Quadros 5×5 (Recruta) e 8×8 (Veterano), estrelas pelos corações que sobraram, álbum de 12 fotos com prêmio ao completar (as fotos que faltam saem primeiro), 3 mosaicos grátis por dia e até 3 extras por 10 Diamantes, 3 troféus e a conquista "Mosaico Secreto". Toda foto do jogo tem solução única só por lógica (conferido nos testes) |
| Pátio Travado | Na Central de Atividades ou no Pátio de Manobras, depois do Posto de Reconhecimento ao sul dos trilhos (QG 5+): o jipe do comandante ficou preso num pátio 6×6 cheio de jipes e caminhões. Cada veículo só anda no sentido em que está e não atravessa os outros; deslize-os (cada deslize é 1 manobra) até tirar o jipe pela saída. 12 pátios em 3 níveis (Fácil, Médio, Difícil), cada um liberado ao resolver o anterior, com o mínimo de manobras conferido por um resolvedor nos testes; estrelas pelo número de manobras (a melhor fica guardada), botão de arrumar de novo, 3 pátios grátis por dia e até 3 extras por 10 Diamantes, 3 troféus por estrelas somadas e a conquista "Pátio Travado". Cada manobra é conferida no servidor |
| Damas do Quartel | Na Central de Atividades ou na Praça das Damas, depois do Pátio de Manobras ao sul dos trilhos (QG 6+): damas 8×8 contra 3 oficiais. As peças andam uma casa na diagonal para a frente; comer é obrigatório e continua em cadeia com a mesma peça; quem chega ao fim vira General (👑) e anda e come para os dois lados; quem fica sem jogada perde, e 50 jogadas sem comer nem fazer General dão empate. As jogadas do rival são calculadas no servidor e o jeito de cada oficial aparece no painel: o Soldado joga ao acaso, o Tenente olha a sua resposta, o Marechal pensa 4 jogadas à frente. Escada de 3 oficiais com prêmio maior a cada degrau, bônus por vencer com 8 peças ou mais, prêmio de empate, 3 partidas grátis por dia e até 3 extras por 10 Diamantes, 3 troféus e a conquista "Damas do Quartel" |
| Trenó de Natal | Durante a Trégua de Natal (15/12 a 6/1): a cada 10 minutos um trenó puxado por 4 renas, com saco de presentes e rastro de estrelinhas, dá duas voltas sobre a cidade em 90 segundos. Tocar nele dá um presente sorteado, uma vez por passagem e até 3 por dia; as chances aparecem no painel da Trégua de Natal. A janela de cada passagem é calculada pelo relógio do servidor |
| Circuito do Dia | Na Central de Atividades (QG 4+), primeiro cartão da lista, ou na Arena do Circuito depois da Praça das Damas (palco com 3 pódios de prêmios girando, alvo gigante com anel de lâmpadas e o baú que abre soltando moedas): todo dia o servidor sorteia 3 minijogos entre os que você já liberou (Memória, Linha de Montagem, Torres do Depósito, Rali, Pátio Travado, Cofre, Caça ao Espião, Enigma dos Brasões, Damas, Grande Prêmio, Oleoduto, Duelo, Mosaico, Quebra-Cabeça, Cerco das Fichas, Batalha Naval e Bandeiras na Colina). Jogue uma partida de cada (grátis ou extra) e abra o Baú do Circuito: 25 Diamantes, 1 Aceleração 15 min e 1.500 de ouro × QG, mais um bônus sorteado com as chances no painel (2 Acelerações 15 min 45%, Aceleração 1 h 30%, Ordem de Convocação 18%, 100 Diamantes 7%). Dias seguidos aumentam a sequência e a cada 7 dias vem +100 Diamantes. O servidor confere as partidas pelos contadores de cada minijogo |
| Boneco de Neve Gigante | Durante a Trégua de Natal (15/12 a 6/1, QG 2+): monte um boneco de neve enorme ao sul da Árvore de Natal em 10 etapas (base, barriga, cabeça, olhos, nariz de cenoura, cachecol, braços, botões, chapéu de general e luzinhas). Cada etapa pede bolas de neve e dá um prêmio fixo mostrado no painel. Bolas de neve do dia: 1 grátis e mais 1 por minijogo diferente jogado hoje (até 5), contadas pelo servidor. O boneco 3D cresce na cidade a cada etapa, acena e pisca quando fica pronto, e recomeça a cada Natal |
| Calendário do Advento | Em dezembro (QG 1+): 24 janelinhas, uma por dia de 1 a 24, de graça, cada uma com um prêmio fixo (sem sorteio) mostrado no painel. Dias perdidos podem ser abertos por 20 diamantes até 31/12. Quem abre as 24 ganha a Estrela do Advento (150 diamantes e um Diário de Campanha). O servidor confere o dia e entrega os prêmios; o calendário recomeça a cada dezembro |
| Guerra de Bolas de Neve | No Natal (15/12 a 6/1, QG 2+): 3 guerras grátis por dia (mais 3 por 10 diamantes) contra 5 pelotões rivais que se revezam. Em cada rodada você escolhe onde mirar e atrás de qual dos 3 montes se esconder; o rival se esconde com chances mostradas no painel e mira ao acaso (1 em 3). Quem acertar 3 bolas primeiro vence (empate em 3 segue). Vitória e derrota dão prêmios fixos; 5 medalhas da temporada (1, 3, 6, 10 e 15 vitórias). O servidor sorteia as jogadas do rival. Na cidade, um campo de neve 3D ao sul da Estação mostra a guerra com bolas voando |
| Salão dos Heróis | Praça de mármore 3D ao sul da cidade com colunata, estandartes, tapete vermelho e braseiros. Os seus 5 comandantes mais fortes (raridade, estrelas e nível) viram estátuas em pedestais em arco, com a bandeira do país, anel de luz da raridade e placa de nome; o 1º colocado fica no centro com uma coroa de louros. Pedestais vagos ficam cobertos por um pano. Tocar abre o painel de Comandantes |
| Corrida Espacial | Centro Espacial 3D ao norte da muralha: plataforma de concreto, torre de serviço treliçada, tanques esféricos e bunker de controle. Sete marcos reais de 1957 a 1975 (Sputnik 1, Explorer 1, Vostok 1, Friendship 7, Voskhod 2, Apollo 11, Apollo–Soyuz), cada um com o foguete da época modelado (família R-7, Jupiter-C, Atlas, Saturn V, Soyuz). O lançamento mostra a decolagem com chama, fumaça e inclinação, e dá um bônus permanente e diamantes |
| Datas Históricas | Oito datas marcantes por ano (Monte Castelo 21/2, Gagarin 12/4, Vitória na Europa 8/5, Dia D 6/6, Pouso na Lua 20/7, Fim da Guerra no Pacífico 15/8, Queda do Muro 9/11, Armistício 11/11): no dia aparece um botão no HUD com o cartaz e a história, um bônus de 24 h para todos e um presente grátis. Calendário do ano no painel |
| Trégua de Natal | Evento de fim de ano (15/12 a 6/1): árvore de Natal 3D com bolas, luzinhas, estrela e presentes na praça do Museu, guirlanda no portão, muito mais neve no clima e botão 🎄 no HUD. Caixa de Natal diária com as chances mostradas, a história real da Trégua de Natal de 1914 e, de 24 a 26/12, trégua de verdade: as nações rivais não atacam a base. Nas noites de 31/12 e 1/1, fogos de artifício coloridos estouram sobre a base |
| Aprimorar equipamento | Na tela do comandante, cada encaixe (Capacete, Uniforme, Botas, Insígnia) sobe de +1 a +5 com Aço e Ouro; cada nível aumenta em 20% o bônus da peça que estiver nele, mesmo trocando de peça. Vale também na defesa da Arena e nas bases vistas por outros jogadores |
| Forja de Campanha | A partir do QG 5: peças repetidas que nenhum comandante usa viram Sucata (+10 cada) e inimigos derrotados no mapa deixam Sucata (30% de chance, 1 a 3). Com 40 de Sucata, Aço e Ouro você forja a peça exata que falta no conjunto, com animação na bigorna |
| Arena de Guerra | Botão 🏟️ no HUD (QG 3+): 3 adversários por rodada (Fácil, Médio, Difícil) com comandante, nível e tropas parecidos com os seus; 5 lutas grátis por dia (+5 compráveis por 50 💎), trocar adversários por 20 💎; pontos sobem e descem pela dificuldade, 6 ligas (Bronze → Lendária) e prêmio da melhor liga toda segunda-feira, com os pontos voltando pela metade. Os adversários incluem **jogadores reais** de todos os servidores (selo 👤, a defesa é o comandante de maior liderança dele, que recebe um relatório), e há um **ranking semanal** global da Arena. A luta mostra o replay 3D |
| Estádio da Arena | Fora da muralha, a leste: arquibancadas ovais com torcida colorida, pista e gramado com dois blindados em exibição, portal de entrada iluminado, placar, tribuna de honra e 4 torres de holofote (fachos à noite). Tocar no estádio ou na placa 🏟️ abre a Arena |
| Abertura | Ao entrar, a câmera desce girando sobre a base enquanto aparecem faixas de cinema e o título "7x KINGDOM · 1914–1991"; um toque pula. Dá para desligar nas configurações |
| Mercador Itinerante | Aba em Itens: 6 ofertas por dia com 10% a 50% de desconto, em Ouro ou Diamantes (itens raros só por Diamantes), cada uma comprada uma vez; até 3 renovações por 50 💎. As ofertas são sorteadas de forma determinística (iguais no servidor e no cliente) |
| Decorações da base | 8 espaços fixos na base e 9 decorações 3D (Fileira de Bandeiras, Jardim de Rosas, Chafariz da Vitória, Obelisco com chama eterna, Holofotes que varrem o céu à noite, Monumento do Tanque, Caça em Pedestal, Arco da Vitória e o **Marco da Nação**, que vira o monumento do seu país: Cristo no morro, estátua da tocha acesa, torre do Kremlin com a joia girando, torre do relógio com ponteiros andando ou torre de ferro com farol varrendo o céu à noite), compradas com Ouro ou Diamantes. Cada uma dá um pouco de poder enquanto está na base; toque no espaço para trocar ou guardar |
| Clima | Céu limpo, nublado, chuva com relâmpagos ou neve, igual para todos e trocando a cada 20 min (chances 55/20/17/8%). Partículas presas à câmera, nuvens do Roblox e correção de cor com transição suave. Com neve, o chão, os campos e os telhados da base e do mapa vão ficando brancos aos poucos (cerca de 2 min) e derretem depois que a neve para; pode ser desligado no Perfil |
| Ferrovia | Via dupla ao sul da muralha com um trem a vapor (locomotiva com fumaça e farol, tênder, vagões de carga e um tanque sobre prancha) indo e voltando |
| Tropas em marcha na base | Quando um treino termina, uma coluna com os modelos 3D da tropa (soldados, canhões ou tanques do nível treinado) sai do prédio, segue pelas avenidas e entra na pista de treino |
| Economia | Construção, treino, hospital, pesquisa, acelerações, ajuda de aliança, itens, missões diárias, conquistas, login diário, correio e capítulos de história |
| Sons | Efeitos embutidos do Roblox para cada ação, alarme de ataque e música configurável (veja abaixo). Opções de som e música no perfil |
| Tutorial | Seta que mostra onde tocar nas 14 primeiras missões |

## Sons e música

Os efeitos usam arquivos que já vêm com o Roblox (`rbxasset://sounds/...`). Eles funcionam sem nenhuma configuração.

A música fica vazia de propósito: use faixas que você tem o direito de usar. Para isso:

1. No Creator Hub, procure faixas na biblioteca de áudio do Roblox (as faixas de uso livre da própria Roblox servem) ou envie as suas.
2. Copie o ID de cada faixa.
3. Em `src/client/Sfx.luau`, preencha `Sfx.MUSIC`:

```lua
Sfx.MUSIC = { city = "rbxassetid://123", world = "rbxassetid://456", battle = "" }
```

A música troca com um fade quando o jogador vai da base para o mapa.

## Estrutura do código

```
default.project.json         projeto do Rojo (com iluminação, atmosfera, bloom e raios de sol)
src/shared/Data.luau          dados: edifícios, tropas, comandantes, pesquisas, itens, campanha, fortes, missões, eventos, história
src/shared/Game.luau          regras puras (sem API do Roblox): estado, economia, combate, marchas, IA, eventos, compras
src/shared/MapGen.luau        gerador do terreno do mapa-múndi (igual no servidor e no cliente pela semente)
src/shared/Mascots.luau       regras dos Mascotes de Guerra (num arquivo próprio: o verificador de tipos tem limite por módulo)
src/shared/Ops.luau           regras das Operações Especiais
src/shared/Hub.luau           lista da Central de Atividades (status e bolinha de cada sistema)
src/shared/Atw.luau           Muralha do Atlântico (torre de 40 casamatas)
src/shared/Guard.luau         Comandante da Guarnição (quem defende a base)
src/shared/Bonds.luau         Títulos de Guerra (Ouro aplicado com juros)
src/shared/Chron.luau         Crônica da Guerra (regras das metas de todos os servidores)
src/shared/Featured.luau      Convocação Especial (lendário da semana, chances e garantia)
src/shared/GemMine.luau       Jazidas de Diamantes no mapa-múndi
src/shared/Codes.luau         Códigos de Resgate (validade, datas e limite de tentativas)
src/shared/Assist.luau        Posto de Intendência (remessas entre membros da aliança)
src/shared/Badges.luau        metas dos Emblemas do Roblox
src/shared/Air.luau           Apoio Aéreo (bombardeio antes do ataque)
src/shared/Forms.luau         Formações de combate das marchas
src/shared/Titles.luau        Títulos do Reino: leitura do cargo, bônus e regras da nomeação
src/shared/Radar.luau         Radar de Alerta: aviso de ataques de jogadores reais, escudo a tempo e recuo
src/shared/Reinf.luau         Reforços da Aliança: guarnição em bases de aliados, baixas divididas, volta e dispensa
src/shared/Flags.luau         Território da Aliança: bandeiras no mapa, raio, limites e bônus de quem está dentro
src/shared/Treasure.luau      Caça ao Tesouro: mapas, sorteio do esconderijo, expedição dos sapadores e prêmios
src/shared/NationWar.luau     Guerra das Nações: pontos de guerra, baús da semana e prêmio pela colocação
src/shared/Forge.luau         Forja de Campanha: Sucata, desmontar peças sobrando e forjar a peça escolhida
src/shared/Monument.luau      Monumento da Vitória: doações, etapas da semana e baús das etapas
src/shared/Fund.luau          Bônus de Guerra: marcos do QG e resgate dos Diamantes do fundo
src/shared/Ranks.luau         Ranking de Alianças: poder somado dos membros no ranking de comandantes
src/shared/Flak.luau          Defesa Antiaérea: ondas de bombardeiros sorteadas e tiros conferidos no servidor
src/shared/Workshop.luau      Oficina de Blindados: linha de montagem, Peças, níveis e bônus somados ao exército
src/shared/Armory.luau        dados da Oficina (veículos, custos, ritmo da linha)
src/shared/Sea.luau           Caça aos Submarinos: frota escondida (s._sea, só no servidor) e cada tiro conferido
src/shared/SeaData.luau       dados da Caça aos Submarinos (quadriculado, frota, tiros, prêmios)
src/shared/EvData.luau        dados e calendário dos eventos especiais (Chuva de Suprimentos, Festival da Vitória, Dirigível Colosso)
src/shared/Rain.luau          Chuva de Suprimentos: caixas sorteadas no servidor, patrulhas e limite do dia
src/shared/Festival.luau      Festival da Vitória: Confetes por atividade, teto diário, rojões e baús
src/shared/Zeppelin.luau      Dirigível Colosso: disparos com dano calculado no servidor, metas e Baú do Colosso
src/shared/Pigeon.luau        Pombo-Correio: janela de 20 min, limite diário e prêmio da carta no servidor
src/shared/Maze.luau          Labirinto das Trincheiras: portas sorteadas, lutas, fôlego e bônus no servidor
src/shared/NewYear.luau       Réveillon do Reino: datas, foguetes do dia, sorteio e baús da virada no servidor
src/shared/Album.luau         Álbum de Figurinhas: pacotes, sorteio, trocas e prêmios de página no servidor
src/shared/Systems.luau       carregador dos sistemas mais novos (fora do Game.luau pelo limite do verificador)
src/shared/AllyGift.luau      Presentes da Aliança (compra de um membro → caixa para todos)
src/shared/Herald.luau        avisos do Estado-Maior para o Chat do Reino (lendário, QG 10/15/20/25, Corrida Espacial, Forte tomado)
src/shared/Mines.luau         Sapadores: campo minado conferido no servidor (as minas ficam em s._mines, fora do que vai ao cliente)
src/shared/Visit.luau         resumo da base no cartão público e o estado usado para visitar outra base
src/shared/Products.luau      catálogo de Developer Products e conteúdo de cada oferta
src/shared/Util.luau          formatação e números aleatórios com semente
src/server/Main.server.luau   sessões, ações (validadas e com limite de frequência), ProcessReceipt, laço de 1 s
src/server/Store.luau         DataStore com trava de sessão e novas tentativas
src/server/Kingdom.luau       reino compartilhado: cartões dos jogadores, ranking, PvP, ranking do evento
src/server/Alliance.luau      alianças: membros, chat, ajuda, ataque em grupo, Fortes
src/server/Chronicle.luau     Crônica da Guerra: registro global no DataStore, somado por todos os servidores
src/server/Titles.luau        Títulos do Reino: registro global no DataStore, só o Marechal nomeia
src/server/Flags.luau         Território da Aliança: registro global das bandeiras, só oficiais fincam e recolhem
src/server/NationWar.luau     Guerra das Nações: placar global da semana somado de todos os servidores
src/server/Monument.luau      Monumento da Vitória: total de blocos da semana somado de todos os servidores
src/server/Badges.luau        entrega dos Emblemas (BadgeService) e placar (leaderstats)
src/server/Zeppelin.luau      Dirigível Colosso: soma o dano do servidor, blindagem por jogadores e prêmios do ranking
src/client/Main.client.luau   liga tudo no cliente
src/client/Lang.luau          idioma Português/English/Español: traduz na hora todo texto da tela (e das placas 3D)
src/client/Locale/EN*.luau    dicionário português → inglês (≈3.900 textos, com modelos "{}" para partes variáveis)
src/client/Locale/ES*.luau    dicionário português → espanhol (mesmos textos)
src/client/Net.luau           recebe o estado e pede ações ao servidor
src/client/Cam.luau           câmera de estratégia (arrastar, pinça, roda, toque)
src/client/Anim.luau          animações das peças 3D (um único laço por quadro)
src/client/Build3D.luau       peças prontas: soldados, caminhões, bandeiras, postes, tendas, fogueiras...
src/client/CityScene.luau     cenário fixo da base (muralha, avenidas, campos, vida)
src/client/CityBuild.luau     modelos de cada edifício por estágio
src/client/City.luau          base 3D: terrenos, obras, bolhas e efeitos
src/client/World.luau         mapa-múndi 3D, marchas, batalhas e explosões
src/client/WorldDecor.luau    cenário vivo do mapa: bosques, plantações, moinhos, carcaças e aviões
src/client/WorldDig.luau      Caça ao Tesouro no mapa: X com facho de luz, jipe dos sapadores, escavação e baú que se abre
src/client/Heli.luau          helicóptero do heliponto (decola e pousa com as Operações Especiais)
src/client/Siren.luau         sirenes nas torres e soldados na muralha durante um alerta de ataque
src/client/Activity.luau      a base trabalhando: ambulância, bobina de Tesla, pelotão e tanque de teste durante as tarefas
src/client/Pets.luau          mascotes 3D (cão, gato, cavalo, urso) com pernas, rabo e cabeça animados
src/client/Range.luau         Campo de Tiro de Artilharia (pista, obuseiro, alvo e trajetória)
src/client/Flak.luau          Defesa Antiaérea em 3D (canhão, bombardeiros, explosões no céu e aviões caindo)
src/client/Vehicles.luau      blindados da Oficina em 3D (Willys MB, Mark V, T-34, M48 Patton)
src/client/Sea.luau           Caça aos Submarinos em 3D (mar, destróier, tiros em arco, splash e navios afundando)
src/client/WorldEvents.luau   eventos no mapa em 3D: caixas de paraquedas com jipe da patrulha e o Dirigível Colosso
src/client/Pigeon.luau        pombo 3D voando em volta do QG (asas batendo, envelope girando)
src/client/UI/PigeonMail.luau  painel do Pombo-Correio (pegar a carta, última curiosidade, chances)
src/client/UI/Maze.luau       painel do Labirinto (portas grandes, fôlego, trilha dos 30 andares, chances)
src/client/UI/NewYear.luau    painel do Réveillon (soltar foguete, baús da virada, chances)
src/client/UI/Album.luau      painel do Álbum (páginas, figurinhas, trocas, abertura do pacote animada)
src/client/NewYearSky.luau    fogos do Réveillon sobre a base e salva do foguete que você soltou
src/client/CityFest.luau      Festival da Vitória na base: balões e fogos no céu
src/client/Fireworks.luau     fogos de artifício leves (rastro, estouro em anel e clarão)
src/client/Sfx.luau           sons e música
src/client/UI/*.luau          HUD, janelas, loja/VIP, aliança, missões/evento, retratos e tutorial
tests/run.luau                testes da lógica (rode: luau tests/run.luau)
tests/smoke/                  teste de fumaça do cliente e do servidor (alianças, Chat do Reino, presentes) num Roblox simulado
tests/view/                   prints aproximados da base, do mapa e das telas, sem abrir o Roblox
```

**Segurança:** o cliente só desenha e pede ações. Tudo roda no servidor, que valida cada argumento: combate, drops de equipamento, captura de Fortes, recursos, timers e compras. O jogador não consegue mudar o próprio estado pelo cliente.

## Testes

Com o [Luau](https://github.com/luau-lang/luau/releases) instalado:

```bash
cd roblox
luau tests/run.luau          # 1373 testes da lógica do jogo
tests/smoke/run.sh           # interface: abre todos os painéis e clica em todos os botões num Roblox simulado
```

O teste de fumaça (`tests/smoke`) roda o cliente inteiro fora do Studio, com um Roblox falso mínimo. Ele monta a base e o mapa, toca em cada prédio e alvo, abre todos os painéis e clica em cada botão com um estado novo e com um estado avançado. As ações passam pelas mesmas regras do servidor. O teste acusa erros de execução, argumentos recusados e tabelas que o Roblox não conseguiria enviar pela rede. Ele não substitui um teste no Studio, porque não desenha nada nem simula a física.

### Prints sem abrir o Roblox

`tests/view` gera imagens aproximadas para revisar o visual pelo computador ou pelo celular:

```bash
cd roblox/tests/view
npm install three playwright        # uma vez
THREE_DIR=node_modules/three VIEW_W=844 VIEW_H=390 VIEW_SCALE=2 bash render.sh /tmp/7x   # base, mapa, visão geral, Forte e marchas em 3D (three.js); VIEWS=city,world escolhe
THREE_DIR=node_modules/three BG_CITY=/tmp/7x/city.png BG_WORLD=/tmp/7x/world.png bash ui.sh /tmp/7x   # telas com a interface por cima (com THREE_DIR, as janelas 3D também aparecem)
```

O resultado fica perto do Studio, mas não é igual: o terreno sai em blocos e as fontes são outras. Exemplos em `docs/`.
