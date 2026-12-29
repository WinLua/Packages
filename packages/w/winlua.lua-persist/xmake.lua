local function lua_path(package)
    local root = package:installdir("share", "lua")
    return path.join(root, "?.lua") .. ";" .. path.join(root, "?", "init.lua") .. ";;"
end

package("winlua.lua-persist")
    set_homepage("https://github.com/WinLua/lua-persist")
    set_description("LuaPersist transactional storage SDK and workload tuner")
    set_license("BSD-3-Clause")
    set_kind("library", {headeronly = true})
    add_urls("https://github.com/WinLua/lua-persist.git")
    add_versions("0.6.0+0ce47de", "0ce47de3f9314b9bcf93cbd94a36f84160a1e750")
    add_deps("winlua.core 5.5.1")

    on_load(function (package)
        package:addenv("LUA_PATH", lua_path(package))
    end)

    on_install(function (package)
        assert(os.isfile("persist/tuner.lua") and os.isfile("persist/init.lua"),
            "Select a LuaPersist revision that includes persist.tuner")
        local root = package:installdir("share", "lua")
        os.mkdir(root)
        os.cp("persist", root)
        local licenses = package:installdir("share", "licenses", "lua-persist")
        os.mkdir(licenses)
        os.cp("LICENSE", licenses)
    end)

    on_test(function (package)
        local lua = package:dep("winlua.core"):installdir("bin", is_host("windows") and "lua.exe" or "lua")
        os.vrunv(lua, {"-e", [[
            local tuner = require("persist.tuner").new({minExecutions = 1})
            assert(require("persist.index").start)
            local db = require("persist").open(nil, {tuner = tuner})
            local rows = db:create("rows")
            rows:insert({id = 1, kind = "a"})
            rows:insert({id = 2, kind = "b"})
            assert(rows:where("kind", "a"):count() == 1)
            assert(tuner:recommend()[1].definition.field == "kind")
            db:close()
        ]]}, {envs = {LUA_PATH = lua_path(package)}})
    end)
package_end()
