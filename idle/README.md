# Hamster Herói (idle RPG)

RPG idle para Roblox, com uma versão web para testar no celular. Veja `docs/GDD.md`.

## Sistemas
- **Batalha automática** por fases (5 ondas + Chefe a cada 10 fases, 5 regiões) e ganhos offline por até 8 h.
- **Baú** com 6 raridades (chances sempre à mostra), 8 espaços de equipamento e melhoria do Baú com tempo.
- **Treino** de Ataque, Vida e Defesa com Ouro; **classe** (Guerreiro, Arqueiro, Mago) no nível 10.
- **Poderes**: invocação com Gemas (×1 ou ×10, chances à mostra) de 6 Habilidades e 6 Mascotes; cópias sobem o nível.
  Até 3 habilidades equipadas disparam sozinhas (dano, cura, pressa, escudo); o mascote dá bônus e ataca junto.
- **Masmorras diárias** (aba Jornada): Mina de Ouro, Toca das Sementes e Cofre de Cristal. Chaves grátis por dia,
  perder não gasta chave, Varrer repete o melhor nível. A luta inteira é calculada no servidor.

## Pastas
- `src/shared/` — lógica do jogo em Luau puro (`Data`, `Idle`). Roda no servidor do Roblox e na versão web.
- `src/server/` — servidor: salva no DataStore, roda a batalha 4×/s e recebe as ações do cliente.
- `src/client/` — tela: cena da batalha em pixel art (`Battle`), interface (`Main`, `Ui`), mapa das folhas de arte (`Atlas`).
- `art/` — gerador da pixel art (Python + Pillow).
- `assets/` — as 2 folhas de arte para subir no Roblox (`sprites.png` e `backgrounds.png`).
- `web/` — versão web (usa o Luau em WebAssembly de `roblox/web`).
- `tests/` — testes da lógica (`run.luau`) e o teste de fumaça do servidor + cliente (`smoke/`).
- `tools/sim.luau` — simula 48 h de jogo para conferir o ritmo de progresso.

## Comandos
- Testes: `luau tests/run.luau` e `bash tests/smoke/run.sh` (ou tudo junto: `bash tools/verify.sh`).
- Arte: `python3 art/atlas.py` refaz as folhas e o `src/client/Atlas.luau`.
- Web: `python3 web/build.py pasta_saida`.
- Roblox: `rojo build default.project.json -o HamsterHeroi.rbxlx`.

## Colocar no Roblox
1. Gere o arquivo com o Rojo (comando acima) e abra no Roblox Studio.
2. Suba `assets/sprites.png` e `assets/backgrounds.png` pelo Gerenciador de Ativos (Asset Manager → Import).
3. Copie os dois IDs para `src/client/Assets.luau` (campos `S` e `B`) e gere de novo. Sem os IDs, o jogo mostra blocos coloridos no lugar dos desenhos.
4. Em Configurações do jogo → Segurança, ative "Enable Studio Access to API Services" para salvar o progresso no Studio.
