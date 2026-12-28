package("winlua.core")
    set_homepage("https://www.lua.org/")
    set_description("Lua runtime and C development library for WinLua")
    set_license("MIT")
    add_urls("https://www.lua.org/ftp/lua-$(version).tar.gz")
    add_versions("5.5.1", "1c4b4068d67061f2a2231ad2b5422e77acea1487ea9890f6320af614f4373dce")

    add_includedirs("include/lua")
    if is_plat("linux") then
        add_syslinks("m", "dl")
    elseif is_plat("macosx") then
        add_syslinks("m")
    end

    on_load(function (package)
        package:addenv("PATH", "bin")
    end)

    on_install(function (package)
        assert(not package:is_cross(), "winlua.core currently supports native builds only")
        local src = os.isdir("src") and "src/" or ""
        io.writefile("xmake.lua", ([=[
add_rules("mode.release", "mode.debug")
local src = "%s"
target("winlua_lua")
    set_kind("static")
    set_basename("lua")
    add_files(src .. "*.c|lua.c|luac.c|onelua.c")
    add_headerfiles(src .. "*.h", {prefixdir = "lua"})
    add_headerfiles(src .. "lua.hpp", {prefixdir = "lua"})
    add_includedirs(src, {public = true})
    if is_plat("linux") then
        add_defines("LUA_USE_LINUX")
        add_syslinks("m", "dl", {public = true})
    elseif is_plat("macosx") then
        add_defines("LUA_USE_MACOSX")
        add_syslinks("m", {public = true})
    end
target("lua")
    set_kind("binary")
    add_files(src .. "lua.c")
    add_deps("winlua_lua")
]=]):format(src))
        import("package.tools.xmake").install(package, {})
        if os.isfile("README") then
            os.cp("README", path.join(package:installdir(), "README.lua"))
        end
        if os.isfile("doc/readme.html") then
            os.mkdir(path.join(package:installdir(), "share/licenses/lua"))
            os.cp("doc/readme.html", path.join(package:installdir(), "share/licenses/lua/readme.html"))
        end
    end)

    on_test(function (package)
        if not package:is_cross() then
            local lua = path.join(package:installdir("bin"), is_host("windows") and "lua.exe" or "lua")
            os.vrunv(lua, {"-e", "assert(_VERSION == 'Lua 5.5')"})
        end
    end)
package_end()
