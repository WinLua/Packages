local source_sha256 = "153ca94c2e25d674e3167cc1f0ac19489dac38761fd597717becd2f926f596e8"

package("winlua.infra")
    set_homepage("https://github.com/WinLua/Infra")
    set_description("Lua infrastructure controller for WinLua")
    add_urls("https://github.com/WinLua/Infra/releases/download/v$(version)/winlua-infra-$(version).tar.gz")
    add_versions("0.1.0", source_sha256)
    add_deps("winlua.core 5.5.1")

    on_load(function (package)
        package:addenv("PATH", "bin")
    end)

    on_install(function (package)
        assert(not package:is_cross(), "winlua.infra requires a native Lua runtime")
        local src = "winlua-infra-" .. package:version_str()
        -- Xrepo normally enters the archive's single top-level directory.
        if not os.isfile("infra.lua") then
            assert(os.isfile(path.join(src, "infra.lua")), "Invalid WinLua Infra archive")
            os.cd(src)
        end
        for _, name in ipairs({"infra.lua", "xmake.lua", "lib", "bootstrap", "stacks"}) do
            assert(os.exists(name), "Missing Infra release input: " .. name)
        end
        local root = package:installdir("share", "winlua-infra")
        os.mkdir(root)
        for _, name in ipairs({"infra.lua", "xmake.lua", "lib", "bootstrap", "stacks"}) do
            os.cp(name, root)
        end
        local lua = package:dep("winlua.core"):installdir("bin", is_host("windows") and "lua.exe" or "lua")
        assert(os.isfile(lua), "Missing winlua.core interpreter")
        local bin = package:installdir("bin")
        os.mkdir(bin)
        local entry = path.join(root, "infra.lua")
        if is_host("windows") then
            local wrapper = path.join(bin, "infra.cmd")
            io.writefile(wrapper, '@echo off\r\n"' .. lua .. '" -E "' .. entry .. '" %*\r\nexit /b %errorlevel%\r\n')
        else
            local function quote(value)
                return "'" .. value:gsub("'", "'\\''") .. "'"
            end
            local wrapper = path.join(bin, "infra")
            io.writefile(wrapper, "#!/bin/sh\nexec " .. quote(lua) .. " -E " .. quote(entry) .. ' "$@"\n')
            os.vrunv("chmod", {"+x", wrapper})
        end
    end)

    on_test(function (package)
        local lua = package:dep("winlua.core"):installdir("bin", is_host("windows") and "lua.exe" or "lua")
        local entry = path.join(package:installdir("share", "winlua-infra"), "infra.lua")
        assert(os.isfile(entry))
        os.vrunv(lua, {"-E", entry, "--help"})
    end)
package_end()
