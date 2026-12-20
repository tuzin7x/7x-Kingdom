#!/bin/bash
# Compila o Luau (VM + compilador) para WebAssembly com o Emscripten.
# Uso: LUAU=/caminho/do/luau-fonte LUAU_BUILD=/caminho/dos/.a bash web/wasm.sh pasta_saida
# (os .a saem de: emcmake cmake -S $LUAU -B $LUAU_BUILD -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_FLAGS=-fwasm-exceptions && cmake --build $LUAU_BUILD --target Luau.VM Luau.Compiler)
set -e
L=$LUAU; B=$LUAU_BUILD; OUT=${1:-.}
here=$(dirname "$0")
em++ -O2 -std=c++17 -fwasm-exceptions -DNDEBUG -I$L/VM/include -I$L/Compiler/include -I$L/Common/include "$here/luauweb.cpp" \
  $B/libLuau.Compiler.a $B/libLuau.Ast.a $B/libLuau.VM.a $B/libLuau.Common.a $B/libLuau.Bytecode.a \
  -sMODULARIZE=1 -sEXPORT_ES6=1 -sEXPORT_NAME=LuauModule -sALLOW_MEMORY_GROWTH=1 -sINITIAL_MEMORY=134217728 -sSTACK_SIZE=8388608 \
  -sEXPORTED_FUNCTIONS=_lw_init,_lw_load,_lw_compile,_lw_call,_lw_buf,_malloc,_free \
  -sEXPORTED_RUNTIME_METHODS=UTF8ToString,stringToUTF8,lengthBytesUTF8,HEAPF32,HEAPU8,HEAP32 \
  -sENVIRONMENT=web,worker,node -o "$OUT/luau.js"
