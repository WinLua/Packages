package("winlua.core")
    set_homepage("https://www.lua.org/")
    set_description("Lua runtime and C development library for WinLua")
    set_license("MIT")
    add_urls("https://www.lua.org/ftp/lua-$(version).tar.gz")
    add_versions("5.5.1", "1c4b4068d67061f2a2231ad2b5422e77acea1487ea9890f6320af614f4373dce")

    add_configs("compiler", {description = "Compiler for the Lua runtime", type = "string", default = "system",
                             values = {"system", "llvm-mingw"}})
    add_includedirs("include/lua")
    if is_plat("linux") then
        add_syslinks("m", "dl")
    elseif is_plat("macosx") then
        add_syslinks("m")
    end

    on_load(function (package)
        package:addenv("PATH", "bin")
        if package:config("compiler") == "llvm-mingw" then
            assert(package:is_plat("windows", "mingw"), "LLVM-MinGW requires a Windows target")
            package:add("deps", "winlua.llvm-mingw 20261215", {host = true})
        end
    end)

    on_install(function (package)
        local use_mingw = package:config("compiler") == "llvm-mingw"
        assert(not package:is_cross() or use_mingw, "Select the LLVM-MinGW compiler for a Windows cross-build")
        local kind = package:config("shared") and "shared" or "static"
        local basename = (package:config("shared") and package:is_plat("windows", "mingw")) and "lua55" or "lua"
        local src = os.isdir("src") and "src/" or ""
        io.writefile("xmake.lua", ([=[
add_rules("mode.release", "mode.debug")
local src = "%s"
local kind = "%s"
local basename = "%s"

rule("lua.platform")
    on_load(function (target)
        if target:is_plat("linux") then
            target:add("defines", "LUA_USE_LINUX")
            target:add("syslinks", "m", "dl", {public = true})
        elseif target:is_plat("macosx") then
            target:add("defines", "LUA_USE_MACOSX")
            target:add("syslinks", "m", {public = true})
        end
    end)
rule_end()

target("winlua_lua")
    set_kind(kind)
    set_basename(basename)
    add_rules("lua.platform")
    add_files(src .. "*.c|lua.c|luac.c|onelua.c")
    add_headerfiles(src .. "*.h", {prefixdir = "lua"})
    add_headerfiles(src .. "lua.hpp", {prefixdir = "lua"})
    add_includedirs(src, {public = true})
    if kind == "shared" and is_plat("windows", "mingw") then
        add_defines("LUA_BUILD_AS_DLL", {public = true})
    end
target_end()

target("lua")
    set_kind("binary")
    add_files(src .. "lua.c")
    add_deps("winlua_lua")
    if kind == "shared" then
        if is_plat("macosx") then
            add_rpathdirs("@loader_path/../lib")
        elseif is_plat("linux") then
            add_rpathdirs("$ORIGIN/../lib")
        end
    end
target_end()

target("luac")
    set_kind("binary")
    add_rules("lua.platform")
    add_files(src .. "*.c|lua.c|onelua.c")
target_end()
]=]):format(src, kind, basename))
        if use_mingw then
            local arch = package:is_arch("x64", "x86_64") and "x86_64" or "arm64"
            assert(package:is_arch("x64", "x86_64", "arm64"), "Unsupported Windows SDK architecture")
            local sdk = package:dep("winlua.llvm-mingw"):installdir()
            local xm = os.programfile()
            os.vrunv(xm, {"f", "-cy", "-p", "mingw", "-a", arch, "--toolchain=mingw[clang]", "--sdk=" .. sdk,
                          "--mode=" .. (package:is_debug() and "debug" or "release")})
            os.vrunv(xm, {"build"})
            os.vrunv(xm, {"install", "-y", "--packages=n", "-o", package:installdir()})
        else
            import("package.tools.xmake").install(package, {kind = kind})
        end
        if os.isfile("README") then
            os.cp("README", path.join(package:installdir(), "README.lua"))
        end
        if os.isfile("doc/readme.html") then
            os.mkdir(path.join(package:installdir(), "share/licenses/lua"))
            os.cp("doc/readme.html", path.join(package:installdir(), "share/licenses/lua/readme.html"))
        end
    end)

    on_test(function (package)
        if not package:is_cross() and not (package:is_plat("mingw") and not is_host("windows")) then
            local lua = path.join(package:installdir("bin"), is_host("windows") and "lua.exe" or "lua")
            os.vrunv(lua, {"-e", "assert(_VERSION == 'Lua 5.5')"})
        end
    end)
package_end()
