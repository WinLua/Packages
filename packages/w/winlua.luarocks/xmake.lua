package("winlua.luarocks")
    set_kind("binary")
    set_homepage("https://luarocks.org/")
    set_description("LuaRocks for the WinLua runtime and compiler")
    set_license("MIT")
    add_urls("https://luarocks.org/releases/luarocks-$(version).tar.gz")
    add_versions("3.13.0", "245bf6ec560c042cb8948e3d661189292587c5949104677f1eecddc54dbe7e37")
    add_configs("compiler", {description = "Compiler used by the WinLua SDK", type = "string",
                             default = is_host("windows") and "llvm-mingw" or "system", values = {"system", "llvm-mingw"}})

    on_load(function (package)
        local compiler = package:config("compiler")
        package:add("deps", "winlua.core 5.5.1", {configs = {compiler = compiler, shared = true}})
        if compiler == "llvm-mingw" then
            package:add("deps", "winlua.llvm-mingw 20261215", {host = true})
        end
        package:addenv("PATH", "bin")
    end)

    on_install(function (package)
        assert(not package:is_cross(), "LuaRocks runs with a native WinLua interpreter")
        local windows = is_host("windows")
        local compiler = package:config("compiler")
        local core = package:dep("winlua.core"):installdir()
        local lua = path.join(core, "bin", windows and "lua.exe" or "lua")
        local root = package:installdir("share", "winlua-luarocks")
        local bin = package:installdir("bin")
        local home = windows and os.getenv("LOCALAPPDATA") or os.getenv("HOME")
        local tree = os.getenv("WINLUA_ROCKS_ROOT") or path.join(assert(home, "Cannot locate the per-user data directory"),
                               windows and "WinLua/rocks" or ".local/share/winlua/rocks",
                               "5.5", package:plat() .. "-" .. package:arch() .. "-" .. compiler)
        os.mkdir(root)
        os.mkdir(bin)
        os.cp("src/luarocks", root)
        os.cp("src/bin/luarocks", path.join(root, "cli.lua"))
        os.cp("COPYING", root)

        local vars = {
            LUA = lua,
            LUA_DIR = core,
            LUA_BINDIR = path.join(core, "bin"),
            LUA_INCDIR = path.join(core, "include", "lua"),
            LUA_LIBDIR = path.join(core, "lib")
        }
        local platforms
        if windows then
            if compiler == "llvm-mingw" then
                local toolchain = package:dep("winlua.llvm-mingw"):installdir("bin")
                local triplet = package:is_arch("arm64") and "aarch64-w64-mingw32-" or "x86_64-w64-mingw32-"
                vars.CC = '"' .. path.join(toolchain, triplet .. "clang.exe") .. '"'
                vars.LD = vars.CC
                vars.AR = '"' .. path.join(toolchain, "llvm-ar.exe") .. '"'
                vars.RC = '"' .. path.join(toolchain, triplet .. "windres.exe") .. '"'
                vars.MAKE = '"' .. path.join(toolchain, "mingw32-make.exe") .. '"'
                vars.LUALIB = "liblua55.dll.a"
                vars.MSVCRT = "ucrt"
                platforms = {"windows", "win32", "mingw32", "mingw"}
            else
                vars.LUALIB = "lua55.lib"
                platforms = {"windows", "win32"}
            end
            assert(os.isfile(path.join(vars.LUA_LIBDIR, vars.LUALIB)), "Missing import library for the selected Lua SDK")
        end
        local configfile = path.join(root, "config-5.5.lua")
        local file = io.open(configfile, "w")
        file:print("rocks_trees = {{name = 'winlua', root = %q}}", tree)
        file:print("variables = {}")
        for name, value in pairs(vars) do
            file:print("variables[%q] = %q", name, value)
        end
        if platforms then
            local quoted = {}
            for _, name in ipairs(platforms) do
                table.insert(quoted, string.format("%q", name))
            end
            file:print("platforms = {%s}", table.concat(quoted, ", "))
        end
        file:close()

        io.writefile(path.join(root, "run.lua"), ([=[
local root = assert(arg[0]:match("^(.*)[/\\]"))
package.path = root .. "/?.lua;" .. root .. "/?/init.lua;" .. package.path
package.loaded["luarocks.core.hardcoded"] = {
   LUA_VERSION = "5.5",
   LUA = %q,
   LUA_BINDIR = %q,
   LUA_DIR = %q,
   LUA_INCDIR = %q,
   LUA_LIBDIR = %q,
   SYSCONFDIR = root,
   FORCE_CONFIG = true
}
return assert(loadfile(root .. "/cli.lua"))(...)
]=]):format(lua, vars.LUA_BINDIR, core, vars.LUA_INCDIR, vars.LUA_LIBDIR))
        if windows then
            io.writefile(path.join(bin, "luarocks.cmd"), ('@echo off\r\n"%s" -E "%%~dp0..\\share\\winlua-luarocks\\run.lua" %%*\r\nexit /b %%errorlevel%%\r\n'):format(lua:gsub("%%", "%%%%")))
        else
            local shell_lua = "'" .. lua:gsub("'", "'\\''") .. "'"
            local launcher = path.join(bin, "luarocks")
            io.writefile(launcher, ([=[#!/bin/sh
root=$(CDPATH= cd -- "$(dirname -- "$0")/../share/winlua-luarocks" && pwd) || exit 1
exec %s -E "$root/run.lua" "$@"
]=]):format(shell_lua))
            os.vrunv("chmod", {"+x", launcher})
        end
        local lua_path = path.join(tree, "share", "lua", "5.5")
        local native_path = path.join(tree, "lib", "lua", "5.5", windows and "?.dll" or "?.so")
        local lua_patterns = path.join(lua_path, "?.lua") .. ";" .. path.join(lua_path, "?", "init.lua")
        package:addenv("PATH", vars.LUA_BINDIR)
        package:addenv("LUA_PATH_5_5", lua_patterns .. ";;")
        package:addenv("LUA_CPATH_5_5", native_path .. ";;")
    end)

    on_test(function (package)
        local lua = package:dep("winlua.core"):installdir("bin", is_host("windows") and "lua.exe" or "lua")
        os.vrunv(lua, {"-E", package:installdir("share", "winlua-luarocks", "run.lua"), "--version"})
    end)
package_end()
