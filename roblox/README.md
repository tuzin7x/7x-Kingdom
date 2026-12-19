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

### Como ativar

1. No **Creator Hub** → seu jogo → **Monetização → Developer Products**, crie um produto para cada item da tabela abaixo, com o mesmo preço.
2. Abra `src/shared/Products.luau` e cole os IDs em `PRODUCT_IDS`, por exemplo `gems_100 = 1234567890,`.

Enquanto um ID estiver em `0`, aquela compra só funciona no **Studio, em MODO DE TESTE**: nada é cobrado e aparece um aviso. Em servidores publicados, a compra fica bloqueada até você colocar o ID.

| Chave | Robux | O que é |
|---|---|---|
| `gems_100` … `gems_13000` | 80, 400, 800, 1.700, 4.500, 10.000 | Pacotes de Diamantes (a primeira compra de cada um vem em dobro) |
| `hq_2` … `hq_25` | 80 a 10.000 | Oferta de cada nível do QG: aparece quando você sobe o QG e fica 48 h à venda, uma compra cada |
| `vip_1` … `vip_15` | 80 a 10.000 | Oferta de cada nível VIP (precisa ter o VIP correspondente) |
| `law_1` … `law_7` | 80, 400, 800, 1.700, 2.000, 3.200, 4.000 | "Campanha do Deserto": libera e evolui o comandante exclusivo **T. E. Lawrence** |

As faixas de preço seguem as dos jogos do gênero: US$ 0,99 ≈ 80 R$, 4,99 ≈ 400, 9,99 ≈ 800, 19,99 ≈ 1.700, 49,99 ≈ 4.500 e 99,99 ≈ 10.000.

**Comandante exclusivo:** as 7 partes da Campanha do Deserto custam 12.180 R$ no total (≈ US$ 150). Cada parte exige o nível VIP correspondente (VIP 1 a VIP 7) e a parte anterior. Juntas, as partes dão Lawrence e as insígnias para levá-lo a ★5. Ele não sai no recrutamento.

**VIP (0 a 15):**
- Pontos VIP vêm de três fontes: o login diário (200 no primeiro dia, +50 por dia seguido, até 800), o baú VIP diário e as compras (1,25 ponto por Robux).
- Cada nível dá mais velocidade de construção, pesquisa, treino, produção e coleta, e mais liderança.
- O VIP 6 e o VIP 12 dão +1 marcha cada.
- Também aumentam o tempo de "terminar grátis" e o número de ajudas da aliança.

**Proteções:**
- Se uma oferta não puder mais ser entregue (por exemplo, o tempo acabou enquanto o pagamento era processado), o jogador recebe o valor em Diamantes e não perde a compra.
- As **chances do recrutamento** (Lendário 2%, Épico 10%, Raro 28%, Comum 60%) aparecem antes de o jogador gastar Diamantes, como pedem as regras do Roblox para itens aleatórios pagos.

## Antes de publicar

- **Confira as regras do Roblox sobre figuras históricas reais.** Leia os Community Standards e responda ao **questionário de maturidade** (Experience Guidelines) no Creator Hub. A experiência usa líderes políticos e militares reais e temas da 2ª Guerra e da Guerra Fria. As descrições são neutras e factuais e não há símbolos de regimes. Mesmo assim, verifique se a classificação e o conteúdo estão de acordo antes de lançar.
- Preencha os IDs dos Developer Products, como explicado acima.
- Ícone, miniaturas e descrição da página do jogo.
- Teste com 2 ou 3 jogadores no Studio (Test → Clients and Servers) para ver o salvamento e a troca de servidor.

## O que já existe

| Sistema | Detalhes |
|---|---|
| Base 3D | 14 tipos de edifício que crescem com o nível, andaimes durante a obra, bolhas de coleta, muros de sacos de areia, torres e um jipe em patrulha |
| Mapa por setores | 72×72 com a **Capital** no centro, **4 Fortes** e anéis de bases e recursos. Marchas curtas (5 a 30 s), com linha até o destino |
| Território | Capturar um Forte ou a Capital dá um bônus de território por 2 h, além de Diamantes e uma peça de equipamento |
| Campanha | 4 caminhos (Trincheiras, Blindado, Artilharia, Logística) com 8 fases cada; energia de 60; o primeiro clear de cada fase dá uma peça do conjunto do caminho |
| Comandantes | 18 líderes históricos + Lawrence (exclusivo VIP), com XP, estrelas, 3 árvores de talento (Ataque, Defesa, Logística) e 4 espaços de equipamento com bônus de conjunto (2 e 4 peças) |
| Combate | Simulação por rodadas no servidor, com vantagem de tipo, bônus do comandante, habilidade a cada 3 rodadas e recuo abaixo de 30% |
| Nações rivais | 6 IAs que crescem e atacam a partir do QG 4, com aviso de 30 s |
| Economia | Construção, treino, hospital, pesquisa, acelerações, ajuda de aliança, itens, missões, login diário e capítulos de história |
| Tutorial | Seta que mostra onde tocar nas 14 primeiras missões |

## Estrutura do código

```
default.project.json         projeto do Rojo
src/shared/Data.luau          dados: edifícios, tropas, comandantes, pesquisas, itens, campanha, fortes, missões, história
src/shared/Game.luau          regras puras (sem API do Roblox): estado, economia, combate, marchas, IA, compras
src/shared/Products.luau      catálogo de Developer Products e conteúdo de cada oferta
src/shared/Util.luau          formatação e números aleatórios com semente
src/server/Main.server.luau   sessões, ações (validadas e com limite de frequência), ProcessReceipt, laço de 1 s
src/server/Store.luau         DataStore com trava de sessão e novas tentativas
src/client/Main.client.luau   liga tudo no cliente
src/client/Net.luau           recebe o estado e pede ações ao servidor
src/client/Cam.luau           câmera de estratégia (arrastar, pinça, roda, toque)
src/client/City.luau          base 3D
src/client/World.luau         mapa-múndi 3D, marchas e ataques
src/client/UI/*.luau          HUD, painéis, loja/VIP, retratos e tutorial
tests/run.luau                119 testes da lógica (rode: luau tests/run.luau)
tests/smoke/                  teste de fumaça do cliente num Roblox simulado
```

**Segurança:** o cliente só desenha e pede ações. Tudo roda no servidor, que valida cada argumento: combate, drops de equipamento, captura de Fortes, recursos, timers e compras. O jogador não consegue mudar o próprio estado pelo cliente.

## Testes

Com o [Luau](https://github.com/luau-lang/luau/releases) instalado:

```bash
cd roblox
luau tests/run.luau          # 119 testes da lógica do jogo
tests/smoke/run.sh           # interface: abre todos os painéis e clica em todos os botões num Roblox simulado
```

O teste de fumaça (`tests/smoke`) roda o cliente inteiro fora do Studio, com um Roblox falso mínimo. Ele monta a base e o mapa, toca em cada prédio e alvo, abre todos os painéis e clica em cada botão com um estado novo e com um estado avançado. As ações passam pelas mesmas regras do servidor. O teste acusa erros de execução, argumentos recusados e tabelas que o Roblox não conseguiria enviar pela rede. Ele não substitui um teste no Studio, porque não desenha nada nem simula a física.
