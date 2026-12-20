# 7x Kingdom — conceito do jogo e como foi feito

Documento para outra IA (ou pessoa) analisar o projeto. Repositório: `tuzin7x/7x-kingdom`, branch `claude/beautiful-cori-pke1s2`.

---

## 1. Conceito

**Gênero:** estratégia de reino para celular (4X leve), no estilo de *Lords Mobile* na jogabilidade e com visual inspirado em *Rise of Kingdoms*. Nome, história, mapa e arte são originais. Não é cópia de nenhum jogo.

**Plataforma:** Roblox (Luau). Só tela deitada (paisagem), pensado para celular. Existe também uma versão que roda no navegador, usada para testar e mostrar o jogo (detalhes na seção 4).

**Tema:** guerras do século XX. Os comandantes são líderes reais da 1ª Guerra Mundial, da 2ª Guerra e da Guerra Fria, por exemplo Pershing, Foch, Patton, Zhukov, Montgomery, Mascarenhas de Moraes, Giap e Kennedy. São 28 no total, todos apresentados de forma neutra e histórica: biografia curta, sem glorificar ninguém.

**Idiomas:** português, inglês e espanhol.

**Moeda paga:** Robux, sempre escrito como "80 Robux" (nunca "R$"). Todo prêmio aleatório mostra as chances.

### Ciclo principal (core loop)

1. **Base:** construir e melhorar prédios.
   - Prédios: Quartel-General, Fortificações, Fazenda, Siderúrgica, Poço de Petróleo, Banco Nacional, Quartel, Base de Artilharia, Fábrica de Blindados, Hospital de Campanha, Centro de Pesquisa, Gabinete de Guerra, Depósito Blindado e Embaixada.
   - O nível do QG libera novos terrenos.
2. **Recursos:**
   - A comida, o aço, o petróleo e o ouro são produzidos pelos prédios e coletados tocando nas bolhas.
   - Também dá para coletar no mapa, nos pontos de recurso de nível 1 a 5. Quanto mais perto do centro do mapa, maior o nível.
3. **Tropas:** três tipos e três níveis (tier) cada:
   - Infantaria
   - Artilharia
   - Blindados
4. **Comandantes:**
   - São recrutados no Gabinete de Guerra, com raridades e chances visíveis.
   - Sobem de nível, ganham estrelas, talentos e equipamento.
   - Cada um tem especialidade (infantaria, artilharia ou blindados).
5. **Mapa-múndi:** um mapa grande e compartilhado. Nele ficam:
   - a Capital Central e 4 Fortes;
   - milícias e chefes (PvE);
   - pontos de recurso e vilarejos;
   - bases de outros jogadores (PvP).
6. **Marchas:**
   - Exércitos saem do castelo para atacar, coletar, reforçar ou só se mover.
   - Para mover, segura-se o dedo em qualquer ponto do mapa ("Mover tropas"), como no *Rise of Kingdoms*.
   - O exército acampa no campo e recebe novas ordens tocando nele.
7. **Alianças:**
   - Dá para criar uma aliança ou entrar em uma.
   - A aliança tem chat filtrado, ajuda entre membros, tecnologia de aliança (doações) e ataque em grupo.
   - Juntas, as alianças disputam os Fortes.
   - Dá para entrar na mesma guilda de um amigo.
8. **Nações:**
   - O jogador escolhe uma nação: Brasil, EUA, União Soviética, Reino Unido, França etc.
   - Cada nação tem um bônus e uma desvantagem históricos. Exemplo: Brasil, +10% de coleta.
9. **Realocadores:** itens para mudar a base de lugar no mapa.
   - O aleatório custa 250.
   - O que deixa você escolher o lugar custa 500.
   - Não dá para cair em cima de água nem de construções.
10. **Retenção:**
    - missões diárias e conquistas;
    - login diário, VIP e Passe de Batalha;
    - campanha PvE e arena;
    - roleta, ranking e correio;
    - eventos semanais e sazonais (Natal, Ano-Novo);
    - quiz histórico diário;
    - mascotes e vários minijogos (pesca, jardim, damas, reversi, sudoku, batalha naval etc.).

### Monetização

- *Developer Products* do Roblox, como diamantes (100 por 80 Robux), ofertas por nível de base, VIP e passe.
- O servidor processa cada compra uma única vez (`ProcessReceipt`) e salva antes de confirmar.
- Os IDs dos produtos são criados por um script com a API Open Cloud do Roblox: `roblox/tools/criar_produtos.py`.

---

## 2. Regras técnicas (decisões de arquitetura)

- **O servidor tem a autoridade.** Combate, drops, captura de Forte, compras e progresso são calculados no servidor (Luau). O cliente só mostra o resultado e envia intenções ("quero atacar o alvo X").
- **Lógica pura e compartilhada.**
  - Fica em `roblox/src/shared/Game.luau` (`G.*`), escrita como funções puras sobre um "estado" (save) em tabela.
  - O servidor roda essa lógica. O cliente usa a mesma lógica só para prever e mostrar (tempo de marcha, posição da marcha etc.).
- **Sistemas modulares.** `Game.luau` chegou no limite do verificador de tipos do Luau. Por isso cada sistema novo vive em um módulo próprio em `src/shared/`, por exemplo:
  - `Field.luau` (movimento livre de tropas)
  - `Relocate.luau` (realocador)
  - `Nation.luau`
  - `Radar.luau`

  Esses módulos são carregados por `Systems.luau`. Hoje são 85 módulos em `shared/` (cerca de 24 mil linhas).
- **Gerador do mapa determinístico.** `MapGen.luau` gera o terreno (planície, floresta, colina, lago, montanha) a partir de uma semente, com ruído suave. Por isso servidor e cliente geram o mesmo mapa sem precisar transmiti-lo.
- **Salvamento.** O progresso fica no DataStore (`7xKingdom_v1`) e há migração de saves antigos.

### Estrutura de pastas

```
roblox/
  default.project.json   projeto Rojo
  src/shared/            lógica do jogo (Data.luau = tabelas; Game.luau + módulos = regras)
  src/server/            Main.server.luau (Remotes, DataStore, compras), Alliance, Kingdom, NationWar...
  src/client/            3D e interface (~150 arquivos, ~57 mil linhas)
    City*.luau           base 3D (prédios, moradores, obras)
    World*.luau          mapa-múndi 3D (terreno, objetos, marchas)
    Units.luau           modelos 3D das tropas
    Anim.luau            laço único de animações decorativas
    UI/                  HUD, painéis, loja, tutorial (Guide.luau), etc.
    Locale/              dicionários PT/EN/ES
  tests/run.luau         ~2.558 testes da lógica
  tests/smoke/           smoke test: sobe o servidor e o cliente simulados e procura erros
  web/                   versão para navegador (ver seção 4)
```

---

## 3. Gráficos 3D (como o visual foi feito)

- Quase tudo é **montado por código** a partir de peças do Roblox (blocos, bolas, cilindros), com materiais, cores e luz, sem modelos de loja.
  - Exemplos: prédios por nível, muralha, soldados, tanques, árvores, bandeiras.
  - `Build3D.luau` tem as funções de montagem.
  - `Models3D.luau` permite trocar uma peça por um modelo feito no Blender quando ele existir.
- As bandeiras das nações foram desenhadas por código e conferidas contra as bandeiras reais.
- **Animação:**
  - Um laço único (`Anim.luau`) move bandeiras, radares, guindastes, soldados e veículos.
  - Ele só anima o que está no campo de visão da câmera e limpa a lista de tempos em tempos.
  - Moradores andam pela cidade em `CityLife.luau`.
- **Marcha (última melhoria):**
  - As unidades saem do castelo pelo portão uma a uma, com nuvem de poeira.
  - Enquanto andam, os soldados balançam o passo, os canhões chacoalham e os tanques vibram.
  - O estandarte tremula e fica poeira atrás da coluna.
  - A rota é uma linha fina com pontinhos correndo até o destino.
  - Na volta, as tropas entram no castelo do mesmo jeito.
- **Interface:**
  - Estilo dos jogos de estratégia mobile: medalhões, faixas de pergaminho, metal azul com friso dourado.
  - Os atalhos laterais começam recolhidos, para a tela ficar limpa.
  - O tutorial tem uma seta que mostra onde tocar.

---

## 4. Versão web (como ela roda no navegador)

Para poder jogar e testar pelo celular sem publicar no Roblox, foi feito um "Roblox de mentira" que roda o **mesmo código Luau** no navegador:

1. **Luau em WebAssembly:**
   - O compilador e a máquina virtual oficiais do Luau (código aberto) foram compilados com o Emscripten.
   - Arquivos: `web/luauweb.cpp` e `web/wasm.sh`.
   - O build usa `-fwasm-exceptions`, para que um erro de Luau não derrube tudo.
2. **Runtime que imita a API do Roblox:**
   - Fica em `web/runtime.luau` + `web/host.luau`.
   - Imita Instance, Part, Model, CFrame, Vector3, TweenService, RunService, GUI, sinais, `task.*` etc.
   - A cada quadro gera um **diff** (o que mudou). As posições das peças vão num buffer binário Float32, com 13 números por peça.
3. **Motor separado (Web Worker):**
   - Fica em `web/motor.js`.
   - O Luau roda numa thread separada, então a tela não congela enquanto o jogo calcula.
4. **Renderização com three.js:**
   - Fica em `web/app.js`.
   - Usa malhas instanciadas por forma e material, sombras e LOD (menos triângulos de longe).
   - No celular a qualidade é reduzida e a qualidade se ajusta sozinha quando os quadros por segundo caem.
   - A interface do Roblox (ScreenGui, Frames, TextLabels) é convertida em HTML/CSS.
5. **Build:**
   - O comando é `python3 roblox/web/build.py`.
   - Ele junta todos os módulos em `jogo.txt` (~4,6 MB) com pequenos ajustes só da versão web.
   - O servidor simulado do smoke test faz o papel do servidor do Roblox, então na web servidor e cliente rodam no mesmo navegador.

---

## 5. Processo de desenvolvimento

- Feito com o Claude Code (IA), trabalhando sozinho por longos períodos, com o dono acompanhando pelo celular.
- **Antes de cada commit rodam:**
  - os testes da lógica (`luau roblox/tests/run.luau`);
  - o smoke test do servidor e do cliente;
  - o verificador de tipos `luau-lsp` (inclusive uma passada em modo estrito);
  - o `rojo build`.
- **Testes visuais:**
  - O Playwright (navegador automático) abre a versão web como um iPhone deitado, toca nos botões e tira fotos.
  - Assim dá para conferir tutorial, painéis, marcha e desempenho.
- **Desempenho medido:**
  - O perfil do Luau mostrou que o laço de animações decorativas consumia cerca de 80% do tempo de cada quadro. Foi aí que entrou o recorte pela câmera.
  - Na versão web, os triângulos caíram de ~960 mil para ~300–400 mil.
- Mais de 440 commits até agora.

---

## 6. O que ainda falta / pontos para analisar

- **Publicar no Roblox.** Precisa do Place ID e de uma chave da API, para criar os produtos de Robux e os emblemas.
- **Gráficos.**
  - O visual é feito de peças simples. Para chegar perto do *Rise of Kingdoms* faltam modelos 3D mais detalhados (Blender ou malhas) e texturas.
  - O pipeline para trocar peças por modelos já existe (`Models3D.luau`).
- **Mapa.** Faltam variação de terreno e fronteiras de regiões.
- **Desempenho no celular.** Precisa ser medido em aparelhos reais. Nos testes automáticos, sem placa de vídeo, a versão web fica em ~15 quadros por segundo.
- **Equilíbrio do jogo.** Valores de custo, tempo e poder estão em `Data.luau` e ainda não foram testados com jogadores reais.
- **Pontos de atenção para análise:**
  - volume de sistemas e minijogos: há risco de excesso e de dispersar o foco;
  - clareza da tela inicial para quem está começando;
  - curva de progressão e de monetização, comparadas a *Lords Mobile* e *Rise of Kingdoms*.

### Perguntas sugeridas para a análise

1. O ciclo principal (base → recursos → tropas → mapa → aliança) está claro e viciante o bastante para um jogo de Roblox?
2. Quais sistemas deveriam ser cortados ou escondidos no começo, para não sobrecarregar o jogador novo?
3. A monetização (diamantes, VIP, passe, ofertas por nível) é justa e eficiente para o público do Roblox?
4. O que priorizar no visual para chegar mais perto de *Rise of Kingdoms* dentro dos limites do Roblox?
5. A arquitetura (lógica pura compartilhada + servidor com autoridade + módulos) é escalável para muitos jogadores por servidor?

## 7. O que foi feito a partir da análise do Gemini

A "Diretriz de Refatoração Completa" foi executada em três ondas, com quatro agentes em paralelo (núcleo, interface, arte 3D e QA). Os testes e a checagem de tipos passaram em cada junção.

1. **Desbloqueio por nível do QG** (`shared/Gates.luau`).
   - QG 1–4: só o essencial.
   - QG 5–8: Pesquisa, Arsenal e Aliança.
   - QG 9 ou mais: Fortes, Guerra das Nações, VIP, Passe, eventos, quiz e mascotes.
   - Os minijogos casuais ficam desligados e as cenas deles nem são montadas, o que deixa a base com 35% menos peças.
   - O HUD mostra cadeado com o nível do QG que libera cada recurso.
2. **Interface no estilo RoK/LM.**
   - Paleta azul-petróleo e dourado.
   - Tela de comandante com retrato 2D em pedestal, lista por raridade à esquerda e Talentos/Habilidades à direita.
   - Correções: Mascarenhas invisível, ordem das bolhas, contraste das placas do mapa e aviso para fechar a janela.
   - Cartões de tropa compactos.
3. **Arsenal** (`shared/Equipment.luau`, `client/UI/Forge.luau`).
   - 8 espaços, 5 raridades e 3 encaixes de joia por peça.
   - Forja com fila, fusão 4→1, desmonte, refino e predefinições.
   - Bônus de conjunto e painel com 5 abas.
4. **Combate** (`shared/Combat.luau`, `shared/Intercept.luau`).
   - Fúria e habilidade ativa, com comandante líder e vice.
   - Vantagem de tropa visível antes de mandar a marcha.
   - Cerco: +5% por marcha extra no mesmo alvo, até 15%.
   - Feridos vão primeiro para o Hospital nas lutas em campo aberto.
   - Barras de vida e de fúria sobre as marchas no mapa.
   - **Interceptação:** dá para cruzar com uma ofensiva inimiga no caminho e lutar antes de ela chegar à base.
   - O relatório e o replay mostram fúria, habilidades, cerco, feridos e mortos.
5. **Monetização no estilo RoK.**
   - 4 comandantes exclusivos, que vêm por Robux ou por 50 fragmentos do Passe e do VIP.
   - Nível de habilidade e Despertar.
   - Pacotes diários com as chances sempre à mostra.
   - Ordens de Ataque e de Defesa (bônus por tempo, com selo no HUD).
   - Realocadores, um deles grátis no QG 5.
   - Todos os preços aparecem em Robux.
6. **Servidor.**
   - DataStore com novas tentativas e espera crescente (`server/Retry.luau`).
   - A cada segundo o servidor manda ao cliente só as partes do estado que mudaram (`shared/StateSync.luau`). O estado inteiro vai a cada 8 s, para ressincronizar.

Tudo o que decide resultado (batalha, encontro da interceptação, drops, forja, compras) roda no servidor. O cliente só mostra.
