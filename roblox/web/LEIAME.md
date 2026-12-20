# Versão web (demonstração)

Roda o código Luau real do jogo no navegador: Luau compilado para WebAssembly
(`luau.js` + `luau.wasm`, gerados por `wasm.sh`), um Roblox simulado
(`runtime.luau` + `host.luau`) e um renderizador three.js + DOM (`app.js`).

Gerar: `python3 roblox/web/build.py roblox/build/web` (copia arte, bandeiras e o wasm).
Compras com Robux só funcionam no jogo do Roblox; o progresso fica salvo no aparelho.
