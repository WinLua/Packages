package("winlua.build")
    set_kind("binary")
    set_homepage("https://github.com/WinLua/Build")
    set_description("WinLua XMake build and test tools with artifact receipts")
    add_urls("https://github.com/WinLua/Build/releases/download/v0.1.0/winlua-build-$(version).tar.gz")
    add_versions("0.1.0", "4a4625d77bd34b290b27bc9840d9d5626d0b37bf15f6744f2e1dcc1cb356c786")

    on_load(function (package)
        package:addenv("PATH", "bin")
        package:addenv("WINLUA_BUILD_ROOT", package:installdir("share", "winlua-build"))
    end)

    on_install(function (package)
        local root = package:installdir("share", "winlua-build")
        os.mkdir(root)
        for _, input in ipairs({"check.lua", "modules"}) do
            os.cp(input, root)
        end
        local bin = package:installdir("bin")
        os.mkdir(bin)
        if is_host("windows") then
            io.writefile(path.join(bin, "winlua-build.cmd"), [=[@echo off
xmake lua "%~dp0..\share\winlua-build\check.lua" %*
exit /b %errorlevel%
]=])
        else
            local launcher = path.join(bin, "winlua-build")
            io.writefile(launcher, [=[#!/bin/sh
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
exec xmake lua "$root/share/winlua-build/check.lua" "$@"
]=])
            os.vrunv("chmod", {"+x", launcher})
        end
    end)

    on_test(function (package)
        os.vrunv(os.programfile(), {"lua", package:installdir("share", "winlua-build", "check.lua"), "--help"})
    end)
package_end()
