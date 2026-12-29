#include <lua.h>
#include <lauxlib.h>

#if defined(_WIN32)
__declspec(dllexport)
#endif
int luaopen_hello(lua_State *lua) {
    lua_pushliteral(lua, "hello from WinLua");
    return 1;
}
