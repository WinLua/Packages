package("winlua.sbom")
    set_kind("binary")
    set_homepage("https://github.com/WinLua/Build")
    set_description("Standalone WinLua SBOM tools")
    add_urls("https://github.com/WinLua/Build/releases/download/v0.1.0/winlua-sbom-$(version).tar.gz")
    add_versions("0.2.1", "0c9f5a4401fbdf63ad09d741eeaeeba9c71d0f18a72a2a787da64e1204536f55")

    on_load(function (package)
        package:addenv("PATH", "bin")
    end)

    on_install(function (package)
        local src = "sbom"
        assert(os.isfile(path.join(src, "main.lua")), "Invalid winlua-sbom archive layout")
        local dest = package:installdir("share", "winlua-sbom", "sbom")
        os.mkdir(dest)
        os.cp(path.join(src, "*"), dest)
        local bin = package:installdir("bin")
        os.mkdir(bin)
        if is_host("windows") then
            io.writefile(path.join(bin, "winlua-sbom.cmd"),
                '@echo off\r\nxmake lua "%~dp0..\\share\\winlua-sbom\\sbom\\main.lua" %*\r\nexit /b %errorlevel%\r\n')
        else
            local launcher = path.join(bin, "winlua-sbom")
            io.writefile(launcher, [=[#!/bin/sh
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
exec xmake lua "$root/share/winlua-sbom/sbom/main.lua" "$@"
]=])
            os.vrunv("chmod", {"+x", launcher})
        end
    end)

    on_test(function (package)
        local launcher = package:installdir("bin", is_host("windows") and "winlua-sbom.cmd" or "winlua-sbom")
        assert(os.isfile(launcher))
        os.vrunv(os.programfile(), {"lua", package:installdir("share", "winlua-sbom", "sbom", "main.lua"), "help"})
    end)
package_end()
