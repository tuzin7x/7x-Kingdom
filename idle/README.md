# Hamster Herói (idle RPG)

RPG idle para Roblox, com uma versão web para testar no celular. Veja `docs/GDD.md`.

- `src/shared/` — lógica do jogo em Luau puro (roda no servidor do Roblox e na versão web).
- `art/` — gerador da pixel art (Python + Pillow): `python3 idle/art/build.py pasta`.
- `web/` — versão web: `python3 idle/web/build.py pasta` (usa o Luau em WebAssembly de `roblox/web`).
- `tests/run.luau` — testes: `luau idle/tests/run.luau`.
- `tools/sim.luau` — simula 48 h de jogo para conferir o ritmo de progresso.
