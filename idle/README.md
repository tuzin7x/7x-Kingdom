# 7x Kingdom: Linha de Frente (idle RPG)

RPG idle para Roblox com os comandantes, tropas e tanques do 7x Kingdom, e uma versão web para testar no celular.
Veja `docs/GDD.md`.

## Sistemas
- **Batalha automática** por fases (5 ondas + Chefe a cada 10 fases, 5 regiões) e ganhos offline por até 8 h.
- **Comandantes**: 30 líderes da Primeira Guerra, da Segunda Guerra e da Guerra Fria. O primeiro é grátis
  (Pershing, Haig ou Bradley); os outros vêm da Convocação com Diamantes (chances à mostra). O que lidera dá
  bônus de ataque e vida (×1,5 se a especialidade for a da sua tropa) e cada um da coleção soma +1% de ataque.
- **Caixa de Suprimentos** com 6 raridades (chances sempre à mostra), 8 peças de arsenal e melhoria da Caixa com tempo.
- **Treino** de Ataque, Vida e Defesa com Ouro; **especialidade da tropa** (Infantaria, Artilharia, Blindados) no nível 10.
- **Convocação**: Comandantes, 6 Ordens (Rajada, Granada, Kit Médico, Avançar!, Trincheira, Apoio Aéreo) e 6 Veículos; cópias sobem o nível.
- **Operações especiais diárias**: Comboio do Tesouro, Depósito de Suprimentos e Cofre de Diamantes. Perder não gasta ordem; Varrer repete o melhor nível.
  A luta inteira é calculada no servidor.

## Pastas
- `src/shared/` — lógica do jogo em Luau puro (`Data`, `Idle`). Roda no servidor do Roblox e na versão web.
- `src/server/` — servidor: salva no DataStore, roda a batalha 4×/s e recebe as ações do cliente.
- `src/client/` — tela: batalha (`Battle`), interface com menu de ícones (`Main`, `Ui`), mapa das folhas de arte (`Atlas`).
- `art3d/` — arte: cenários e ícones de Ordens renderizados no Blender (`cenario.py`, `ordens.py`, saída em `png/`),
  montagem com os desenhos 3D do 7x Kingdom (`montar.py`) e as folhas do Roblox (`atlas.py`).
- `assets/` — as 4 folhas de arte para subir no Roblox (`S1.png`, `S2.png`, `B1.png`, `B2.png`).
- `web/` — versão web (usa o Luau em WebAssembly de `roblox/web`).
- `tests/` — testes da lógica (`run.luau`) e o teste de fumaça do servidor + cliente (`smoke/`).
- `tools/sim.luau` — simula 48 h de jogo para conferir o ritmo de progresso.

## Comandos
- Testes: `luau tests/run.luau` e `bash tests/smoke/run.sh` (ou tudo junto: `bash tools/verify.sh`).
- Arte: `python3 art3d/atlas.py` (chama o `montar.py`) refaz as folhas e o `src/client/Atlas.luau`.
- Cenários (Blender, opcional): `python3 art3d/cenario.py art3d/png all 24`.
- Web: `python3 web/build.py pasta_saida`.
- Roblox: `rojo build default.project.json -o LinhaDeFrente.rbxlx`.

## Colocar no Roblox
1. Gere o arquivo com o Rojo (comando acima) e abra no Roblox Studio.
2. Suba `assets/S1.png`, `S2.png`, `B1.png` e `B2.png` pelo Gerenciador de Ativos (Asset Manager → Import).
3. Copie os quatro IDs para `src/client/Assets.luau` e gere de novo. Sem os IDs, o jogo mostra blocos coloridos no lugar dos desenhos.
4. Em Configurações do jogo → Segurança, ative "Enable Studio Access to API Services" para salvar o progresso no Studio.
