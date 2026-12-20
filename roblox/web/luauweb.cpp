// Ponte mínima entre o navegador e a VM do Luau (compilada para WebAssembly com o Emscripten).
// lw_init(fonte): compila e roda o pacote do jogo; lw_call(nome, texto): chama uma função global
// do Luau com um texto e devolve o texto que ela retornar (ou "!erro: ..." se der erro).
#include "lua.h"
#include "lualib.h"
#include "luacode.h"
#include <string>
#include <cstdlib>
#include <cstring>
#include <emscripten/emscripten.h>

static lua_State* L = nullptr;
static std::string out;

static int traceback(lua_State* L) {
    const char* m = lua_tostring(L, 1);
    luaL_traceback(L, L, m ? m : "erro", 1);
    return 1;
}

extern "C" {
static const char* run(const char* bc, size_t len) {
    if (!L) {
        L = luaL_newstate();
        luaL_openlibs(L);
    }
    int top = lua_gettop(L);
    lua_pushcfunction(L, traceback, "traceback");
    if (luau_load(L, "=jogo", bc, len, 0) != 0) {
        out = std::string("!erro: ") + lua_tostring(L, -1);
        lua_settop(L, top);
        return out.c_str();
    }
    if (lua_pcall(L, 0, 0, -2) != 0) {
        out = std::string("!erro: ") + (lua_tostring(L, -1) ? lua_tostring(L, -1) : "?");
        lua_settop(L, top);
        return out.c_str();
    }
    lua_settop(L, top);
    out = "ok";
    return out.c_str();
}
static char* compile(const char* src, size_t* len) {
    lua_CompileOptions opts = {};
    opts.optimizationLevel = 1;
    opts.debugLevel = 1;
    return luau_compile(src, strlen(src), &opts, len);
}
// fonte: compila e roda
EMSCRIPTEN_KEEPALIVE const char* lw_init(const char* src) {
    size_t len = 0;
    char* bc = compile(src, &len);
    const char* r = run(bc, len);
    free(bc);
    return r;
}
// bytecode já compilado (gerado na montagem com lw_compile): roda direto, sem compilar no aparelho
EMSCRIPTEN_KEEPALIVE const char* lw_load(const char* bc, int len) {
    return run(bc, (size_t)len);
}
// compila e devolve o bytecode (o tamanho vai em *outLen); quem chama libera com free
EMSCRIPTEN_KEEPALIVE char* lw_compile(const char* src, int* outLen) {
    size_t len = 0;
    char* bc = compile(src, &len);
    *outLen = (int)len;
    return bc;
}
EMSCRIPTEN_KEEPALIVE const char* lw_call(const char* fn, const char* arg) {
    int top = lua_gettop(L);
    lua_pushcfunction(L, traceback, "traceback");
    lua_getglobal(L, fn);
    if (!lua_isfunction(L, -1)) {
        lua_settop(L, top);
        out = std::string("!erro: sem função ") + fn;
        return out.c_str();
    }
    lua_pushstring(L, arg);
    if (lua_pcall(L, 1, 1, -3) != 0) {
        out = std::string("!erro: ") + (lua_tostring(L, -1) ? lua_tostring(L, -1) : "?");
        lua_settop(L, top);
        return out.c_str();
    }
    size_t n = 0;
    const char* r = lua_tolstring(L, -1, &n);
    out = r ? std::string(r, n) : std::string();
    lua_settop(L, top);
    return out.c_str();
}
// o lado do navegador lê as CFrames de cada quadro direto da memória (buffer global WEBBUF do Luau),
// sem passar por texto
EMSCRIPTEN_KEEPALIVE void* lw_buf() {
    lua_getglobal(L, "WEBBUF");
    size_t len = 0;
    void* p = lua_isbuffer(L, -1) ? lua_tobuffer(L, -1, &len) : nullptr;
    lua_pop(L, 1);
    return p;
}
}
