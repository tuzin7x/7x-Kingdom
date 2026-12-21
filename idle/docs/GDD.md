# 7x Kingdom: Linha de Frente — documento do jogo

RPG idle para Roblox, pensado para celular deitado, no universo do 7x Kingdom: os mesmos comandantes
(líderes da Primeira Guerra, da Segunda Guerra e da Guerra Fria, apresentados de forma neutra), tropas,
tanques e arte 3D. Usa as mecânicas do gênero (batalha automática, equipamento aleatório, ganhos offline).

## Ciclo principal (core loop)
1. Você escolhe o primeiro comandante (grátis). Ele lidera suas tropas, que lutam sozinhas contra ondas de
   tropas rivais, fase após fase.
2. Cada rival derrotado dá **Ouro**, **XP** e **Requisições**.
3. Com Requisições você abre a **Caixa de Suprimentos**, que solta uma peça de arsenal aleatória. As chances
   de cada raridade aparecem sempre na tela.
4. A peça nova aparece ao lado da equipada, para comparar. Equipe se for melhor; senão, venda por Ouro.
5. Mais fortes, as tropas passam de fase. A cada 10 fases há um **Chefe** com tempo limite.
6. Fechou o jogo? As tropas continuam lutando. Ao voltar, você recebe os **ganhos offline** (até 8 h).

## Sistemas
- **Arsenal:** 8 peças e 6 raridades (Comum, Incomum, Raro, Épico, Lendário, Mítico). Cada peça tem um
  atributo principal e de 0 a 4 extras: crítico, dano crítico, velocidade de ataque, roubo de vida,
  esquiva e bloqueio.
- **Nível da Caixa:** com Ouro e tempo, a Caixa sobe de nível e melhora as chances de raridade.
- **Especialidade da tropa:** no nível 10, Infantaria, Artilharia ou Blindados, cada uma com um bônus.
- **Comandantes:** 30, de Incomum a Lendário. O que lidera dá bônus de ataque e vida, maior se a
  especialidade dele for a da sua tropa. Cada comandante da coleção soma ataque. Cópias sobem o nível.
- **Convocação** com Diamantes (×1 ou ×10, chances à mostra): Comandantes, Ordens e Veículos.
- **Ordens:** até 3 equipadas, usadas sozinhas quando a recarga termina (dano, cura, pressa, escudo).
- **Veículos:** dão bônus e atiram junto com as tropas.
- **Operações especiais diárias:** Ouro, Requisições e Diamantes; perder não gasta a ordem do dia.

## Monetização (Robux)
Passe de batalha, VIP com ganhos offline maiores, pacotes de Requisições e Diamantes, e Caixa automática.
Todo prêmio aleatório mostra as chances. Os preços aparecem como "N Robux".

## Regras técnicas
- Toda a lógica fica em `src/shared/` (Luau puro) e roda no servidor; o cliente só mostra.
- Batalha, drops, Caixa, convocação e ganhos offline são calculados no servidor.
- Testes: `bash idle/tools/verify.sh`.
