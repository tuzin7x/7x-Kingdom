# 7x Kingdom — regras de trabalho

## Como trabalhar neste projeto (pedido fixo do dono)
- **Trabalhe sem parar e não faça perguntas.** Decida sozinho com bom senso, faça e siga para a próxima tarefa.
- Quando terminar o que foi pedido, procure mais coisa para melhorar (visual, animação, sistemas, polimento) e faça.
- O dono acompanha pelo celular: mande linhas curtas de status em português do Brasil, sem pedir confirmação.
- Liberdade total para pesquisar e usar ferramentas que ajudem.

## O jogo
- Estratégia no estilo Lords Mobile com gráficos inspirados em Rise of Kingdoms, feito no **Roblox** (Luau, projeto Rojo em `roblox/`).
- Comandantes são líderes da Primeira Guerra, da Segunda Guerra e da Guerra Fria, apresentados de forma neutra.
- Só tela deitada (landscape). A moeda paga é Robux ("80 Robux", nunca "R$").
- Idiomas: português, inglês e espanhol (dicionários em `roblox/src/client/Locale/`).
- Texto em português com "você" neutro. Prêmios aleatórios sempre mostram as chances.

## Regras técnicas
- Todo cálculo de combate, drop e captura roda no servidor (Luau). Nunca confie no cliente.
- `roblox/src/shared/Game.luau` está no limite do verificador de tipos. Sistemas novos vão em módulos próprios carregados por `roblox/src/shared/Systems.luau`.
- Antes de cada commit, rode os testes: `luau roblox/tests/run.luau` e o smoke em `roblox/tests/smoke/`.
- Nada de identificador de modelo de IA em commits ou código.
