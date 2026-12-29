package("winlua")
    set_kind("binary")
    set_homepage("https://github.com/WinLua/WinLua4")
    set_description("WinLua SDK with Lua, LuaRocks, and scoped compiler defaults")
    add_configs("compiler", {description = "SDK compiler", type = "string",
                             default = is_host("windows") and "llvm-mingw" or "system", values = {"system", "llvm-mingw"}})

    on_load(function (package)
        local compiler = package:config("compiler")
        package:add("deps", "winlua.core 5.5.1", {configs = {compiler = compiler, shared = true}})
        package:add("deps", "winlua.luarocks 3.13.0", {configs = {compiler = compiler}})
        if compiler == "llvm-mingw" then
            package:add("deps", "winlua.llvm-mingw 20261215", {host = true})
        end
        package:addenv("PATH", "bin")
    end)

    on_install(function (package)
        assert(not package:is_cross(), "Install winlua for the host and select winlua.core for a cross-build")
        local core = package:dep("winlua.core"):installdir()
        local rocks = package:dep("winlua.luarocks"):installdir()
        local root = package:installdir("share", "winlua")
        local bin = package:installdir("bin")
        os.mkdir(root)
        os.mkdir(bin)
        os.cp(path.join(package:scriptdir(), "example"), root)

        package:addenv("PATH", path.join(core, "bin"))
        package:addenv("PATH", path.join(rocks, "bin"))
        package:addenv("WINLUA_LUA_ROOT", core)
        package:addenv("WINLUA_EXAMPLES", path.join(root, "example"))

        if is_host("windows") then
            io.writefile(path.join(bin, "winlua.cmd"), '@echo off\r\n"%COMSPEC%" /d /k\r\n')
            if package:config("compiler") == "llvm-mingw" then
                local llvm = package:dep("winlua.llvm-mingw"):installdir()
                package:addenv("PATH", path.join(llvm, "bin"))
                package:addenv("WINLUA_LLVM_MINGW", llvm)
                package:addenv("WINLUA_MINGW_ARCH", package:is_arch("arm64") and "arm64" or "x86_64")
                os.cp(path.join(package:scriptdir(), "driver.lua"), root)
                local xm = os.programfile():gsub("%%", "%%%%")
                for _, command in ipairs({"xmake", "xrepo"}) do
                    io.writefile(path.join(bin, command .. ".cmd"),
                        ('@echo off\r\n"%s" lua "%%~dp0..\\share\\winlua\\driver.lua" %s %%*\r\nexit /b %%errorlevel%%\r\n'):format(xm, command))
                end
            end
        else
            local launcher = path.join(bin, "winlua")
            io.writefile(launcher, [=[#!/bin/sh
exec "${SHELL:-/bin/sh}" "$@"
]=])
            os.vrunv("chmod", {"+x", launcher})
        end
    end)

    on_test(function (package)
        local lua = package:dep("winlua.core"):installdir("bin", is_host("windows") and "lua.exe" or "lua")
        local cli = package:dep("winlua.luarocks"):installdir("share", "winlua-luarocks", "run.lua")
        os.vrunv(lua, {"-E", cli, "--version"})
    end)
package_end()
