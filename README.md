# 7x Kingdom

Jogo de estratégia 4X para navegador, no estilo dos jogos de reino para celular (construir a base, coletar recursos, treinar tropas, recrutar comandantes e conquistar o mapa). Nome, história, personagens desenhados, mapa e arte são originais.

**Ambientação:** 1ª Guerra Mundial, 2ª Guerra Mundial e Guerra Fria (1914–1991). Uma "Fenda do Tempo" juntou comandantes reais dessas três épocas em um único continente, dividido entre sete potências.

> **Versão Roblox:** o jogo principal agora é feito para o Roblox, em Luau, com servidor autoritativo, base e mapa em 3D, VIP e compras com Robux. Veja [`roblox/README.md`](roblox/README.md). Esta versão de navegador continua como protótipo.

## Como jogar

Abra `index.html` no navegador. Não precisa instalar nada; também funciona por um servidor simples:

```bash
python3 -m http.server 8000
# depois abra http://localhost:8000
```

O progresso é salvo automaticamente no navegador (localStorage), e a produção continua enquanto o jogo está fechado (até 8 h).

**Controles:** arraste para mover a câmera, use a roda do mouse ou o gesto de pinça para dar zoom e toque nos edifícios ou no mapa. No teclado, as setas movem a câmera, `+`/`-` dão zoom e `M` alterna entre a base e o mapa.

## O que já existe

| Sistema | Detalhes |
|---|---|
| Base isométrica | 14 tipos de edifício e 18 terrenos liberados pelo nível do Quartel-General, 2 construtores, bolhas de coleta de recursos |
| Recursos | Comida, Aço, Petróleo, Ouro e Medalhas de Honra (moeda premium, ganha jogando) |
| Tropas | Infantaria, Artilharia e Blindados em 3 níveis: T1 (1ª Guerra), T2 (2ª Guerra) e T3 (Guerra Fria). Blindados vencem infantaria, infantaria vence artilharia e artilharia vence blindados |
| Comandantes | 18 líderes históricos (Stalin, Churchill, Kennedy, Khrushchev, Zhukov, Patton, Eisenhower, Roosevelt, De Gaulle, Foch, Pershing, Atatürk, Giáp, MacArthur, Mascarenhas de Moraes…) com retrato desenhado, raridade, nível, estrelas, talento e habilidade |
| Recrutamento | Convocação grátis a cada 10 min, Ordens de Convocação ou Medalhas; repetidos viram insígnias para estrelas |
| Mapa-múndi | 72×72, terreno procedural, recursos para coletar, alvos PvE (Milícia, Comboio, Bunker e o chefe Colosso Blindado) e 6 nações rivais |
| Marchas | Em tempo real, com escolha de comandante e tropas, limite por liderança, recuo e retorno com saque |
| Combate | Simulação por rodadas com vantagem de tipo, bônus de comandante e pesquisa, habilidade a cada 3 rodadas e feridos indo para o hospital |
| Nações rivais (IA) | Crescem com o tempo e, a partir do QG 4, atacam sua base; Fortificações, Depósito e Cessar-Fogo protegem |
| Pesquisa | 12 tecnologias com 10 níveis cada |
| Aliança | Pedidos de ajuda que reduzem o tempo das filas, pacotes de suprimentos e rádio (chat) |
| Missões e história | 21 missões guiadas e 5 capítulos de história, um para cada era |
| Itens | Acelerações, caixas de recursos, manuais de XP, Ordens de Convocação e Cessar-Fogo, com loja |

## Estrutura do código

```
index.html      página e interface
css/style.css   visual da interface
js/data.js      dados: edifícios, tropas, comandantes, pesquisas, itens, missões, história
js/game.js      regras: estado, tempo real, economia, combate, marchas, IA, salvamento
js/render.js    desenho em canvas: base isométrica, mapa-múndi, retratos
js/ui.js        painéis, filas e ações
js/main.js      câmera, toque/mouse e laço principal
```

O balanceamento fica quase todo em `js/data.js`: custos, tempos, atributos das tropas, bônus dos comandantes e recompensas.

## Próximos passos para virar um jogo online

1. **Servidor multijogador:** levar as regras de `game.js` para um back-end (Node.js com WebSocket ou Colyseus, e Postgres) para que o mapa, as alianças e as batalhas sejam compartilhados entre jogadores de verdade. O servidor precisa ser a autoridade sobre recursos e timers, para evitar trapaça.
2. **Contas e login**, com o salvamento na nuvem.
3. **Arte profissional:** trocar os desenhos em canvas por sprites e retratos ilustrados.
4. **Aplicativo de celular:** empacotar como PWA ou com Capacitor (Android/iOS), ou portar para Godot ou Unity se precisar de mais desempenho.
5. **Conteúdo:** mais comandantes, árvore de talentos, guerras de aliança, eventos sazonais e território.
