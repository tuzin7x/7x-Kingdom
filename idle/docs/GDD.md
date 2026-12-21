# Hamster Herói (nome provisório) — documento do jogo

RPG idle para Roblox, pensado para celular deitado. Usa as mecânicas do gênero (batalha automática,
equipamento aleatório, ganhos offline), com personagens, nomes e arte próprios.

## Ciclo principal (core loop)
1. O herói (um hamster cavaleiro) luta sozinho contra ondas de monstros, fase após fase.
2. Cada monstro derrotado dá **Ouro**, **XP** e **Sementes**.
3. Com Sementes você abre o **Baú**, que solta uma peça de equipamento aleatória. As chances de cada
   raridade aparecem sempre na tela.
4. A peça nova aparece ao lado da equipada, para comparar. Equipe se for melhor; senão, venda por Ouro.
5. Mais forte, o herói passa de fase. A cada 10 fases há um **Chefe** com tempo limite.
6. Fechou o jogo? O herói continua lutando. Ao voltar, você recebe os **ganhos offline** (até 8 h).

## Sistemas
- **Equipamento:** 8 espaços (arma, elmo, armadura, luvas, botas, colar, anel, cinto) e 6 raridades
  (Comum, Incomum, Raro, Épico, Lendário, Mítico). Cada peça tem um atributo principal e de 0 a 4
  atributos extras: crítico, dano crítico, velocidade de ataque, roubo de vida, esquiva e bloqueio.
- **Nível do Baú:** com Ouro e tempo, o Baú sobe de nível e melhora as chances de raridade.
- **Classes:** no nível 10 o hamster escolhe Guerreiro, Arqueiro ou Mago, cada uma com um bônus e uma
  habilidade própria. Mais adiante vêm as promoções.
- **Habilidades e Mascotes** (próximas etapas): invocação com as chances à mostra, para equipar em espaços.
- **Masmorras diárias** (próximas etapas): Ouro, Sementes e pedras de melhoria.
- **Social** (próximas etapas): arena assíncrona e guilda.

## Monetização (Robux)
Passe de batalha, VIP com ganhos offline maiores, pacotes de Sementes e de pedras, e Baú automático.
Todo prêmio aleatório mostra as chances. Os preços aparecem como "N Robux".

## Regras técnicas
- Toda a lógica fica em `src/shared/` (Luau puro) e roda no servidor; o cliente só mostra.
- Batalha, drops, Baú e ganhos offline são calculados no servidor.
- Testes: `luau idle/tests/run.luau`.
