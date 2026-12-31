local rocks = {
    {"fifo", "0.2-0", "53dea24ad658614a0254dcb10296a1a0fc5357315ada5724d6362f54c32b4c20", "0.2.zip"},
    {"lpeg_patterns", "0.5-0", "0e6d33543689e83911e2cb47965752e00412cbdfca888812ccbde9ec95259c56", "v0.5.zip"},
    {"lpeg", "1.1.0-2", "836d315b920a5cdd62e21786c6c9fad547c4faa131d5583ebca64f0b6595ee76", "lpeg-1.1.0.tar.gz"},
    {"luaossl", "20260910-0", "22ad2d0e3d12a9376c3d06a000a1af70c45ed181ae581556759e55f637ff371d", "rel-20260910.zip"},
    {"basexx", "0.4.1-1", "3f6a7134a518676d73a9ba80437487de9a7d482e54859a96c0c5d8b381b0a8c6", "v0.4.1.tar.gz"},
    {"binaryheap", "0.4-1", "ecce14dedfa7a1938aa2383c83036b98461876934f169384a2cec6bb46462d87", "version_0v4.tar.gz"}
}

package("winlua.web-rocks")
    set_homepage("https://github.com/daurnimator/lua-http")
    set_description("Pinned Lua HTTP and LuaRocks dependencies for WinLua")
    set_license("MIT")
    set_kind("library", {headeronly = true})
    add_urls("https://codeload.github.com/daurnimator/lua-http/tar.gz/5508ed16dea27a8955864fd7d5b77744b3bd6e4f#source.tar.gz")
    add_versions("0.1.0", "caf4f4ff4b5bbb9fe672ae172689f37987c7bbe393e1f4dd526e0dedfa3fd912")
    for _, rock in ipairs(rocks) do
        add_resources("0.1.0", rock[1], "https://luarocks.org/" .. rock[1] .. "-" .. rock[2] .. ".src.rock#" .. rock[1] .. ".zip", rock[3])
    end
    add_configs("compiler", {description = "WinLua compiler", type = "string", default = "system", values = {"system", "llvm-mingw"}})
    on_load(function (package)
        package:add("deps", "winlua.core 5.5.1", {configs = {shared = true, compiler = package:config("compiler")}})
        package:add("deps", "openssl3 3.5.7", {system = false, configs = {shared = true}})
        if package:config("compiler") == "llvm-mingw" then
            package:add("deps", "winlua.llvm-mingw 20261215", {host = true})
        end
        local lua = package:installdir("share", "lua", "5.5")
        package:addenv("LUA_PATH_5_5", path.join(lua, "?.lua") .. ";" .. path.join(lua, "?", "init.lua") .. ";;")
        package:addenv("LUA_CPATH_5_5", package:installdir("lib", "lua", "5.5", package:is_plat("windows", "mingw") and "?.dll" or "?.so") .. ";;")
    end)

    on_install(function (package)
        import("utils.archive")
        local lua = package:dep("winlua.core")
        local ssl = package:dep("openssl3")
        local share = package:installdir("share", "lua", "5.5")
        local native = package:installdir("lib", "lua", "5.5")
        local receipt = package:installdir("share", "winlua-web-rocks")
        os.mkdir(share)
        os.mkdir(native)
        os.mkdir(receipt)
        for _, file in ipairs(os.files("http/**.lua")) do
            local dest = path.join(share, file)
            os.mkdir(path.directory(dest))
            os.cp(file, dest)
        end
        os.cp("http-scm-0.rockspec", receipt)
        io.writefile(path.join(receipt, "http-revision"), "5508ed16dea27a8955864fd7d5b77744b3bd6e4f\n")
        io.writefile(path.join(receipt, "openssl-root"), ssl:installdir() .. "\n")
        local native_sources = {}
        for _, rock in ipairs(rocks) do
            local work = path.join(os.curdir(), "web-rock-" .. rock[1])
            os.mkdir(work)
            archive.extract(package:resourcefile(rock[1]), work)
            local spec = assert(os.files(path.join(work, "*.rockspec"))[1], "Missing rockspec")
            os.cp(spec, receipt)
            local src = path.join(work, "src")
            os.mkdir(src)
            archive.extract(path.join(work, rock[4]), src)
            local root = assert(os.dirs(path.join(src, "*"))[1], "Missing source directory")
            local function install_module(name, file)
                local dest = path.join(share, (name:gsub("%.", "/")) .. ".lua")
                os.mkdir(path.directory(dest))
                os.cp(path.join(root, file), dest)
            end
            if rock[1] == "fifo" then
                install_module("fifo", "fifo.lua")
            elseif rock[1] == "basexx" then
                install_module("basexx", "lib/basexx.lua")
            elseif rock[1] == "binaryheap" then
                install_module("binaryheap", "src/binaryheap.lua")
            elseif rock[1] == "lpeg_patterns" then
                for _, file in ipairs(os.files(path.join(root, "lpeg_patterns", "*.lua"))) do
                    install_module("lpeg_patterns." .. path.basename(file), path.join("lpeg_patterns", path.filename(file)))
                end
            elseif rock[1] == "lpeg" then
                install_module("re", "re.lua")
            elseif rock[1] == "luaossl" then
                for _, file in ipairs(os.files(path.join(root, "src", "openssl*.lua"))) do
                    install_module(path.basename(file), path.join("src", path.filename(file)))
                end
            end
            if rock[1] == "lpeg" or rock[1] == "luaossl" then
                native_sources[rock[1]] = root
            end
        end
        local windows = package:is_plat("windows", "mingw")
        local suffix = windows and ".dll" or ".so"
        local project = path.join(os.curdir(), "web-native")
        os.mkdir(project)
        local q = function (s) return string.format("%q", s) end
        local lp = native_sources.lpeg
        local ossl = native_sources.luaossl
        local script = {
            'set_project("web-native")',
            'set_languages("c99")',
            'add_includedirs(' .. q(lua:installdir("include", "lua")) .. ',' .. q(ssl:installdir("include")) .. ')',
            'add_linkdirs(' .. q(lua:installdir("lib")) .. ',' .. q(ssl:installdir("lib")) .. ')',
            'target("lpeg")',
            'set_kind("shared")',
            'set_filename("lpeg' .. suffix .. '")',
            'set_targetdir(' .. q(native) .. ')',
            'add_files(' .. q(path.join(lp, "lpcap.c")) .. ',' .. q(path.join(lp, "lpcode.c")) .. ',' .. q(path.join(lp, "lpcset.c")) .. ',' .. q(path.join(lp, "lpprint.c")) .. ',' .. q(path.join(lp, "lptree.c")) .. ',' .. q(path.join(lp, "lpvm.c")) .. ')',
            'add_links(' .. q(windows and "lua55" or "lua") .. ')',
            'target_end()',
            'target("_openssl")',
            'set_kind("shared")',
            'set_filename("_openssl' .. suffix .. '")',
            'set_targetdir(' .. q(native) .. ')',
            'add_files(' .. q(path.join(ossl, "src/openssl.c")) .. ',' .. q(path.join(ossl, "vendor/compat53/c-api/compat-5.3.c")) .. ')',
            'add_defines("_REENTRANT", "_THREAD_SAFE", "COMPAT53_PREFIX=luaossl")',
            'add_links(' .. q(windows and "lua55" or "lua") .. ',' .. q(windows and "libssl" or "ssl") .. ',' .. q(windows and "libcrypto" or "crypto") .. ')',
            'target_end()'
        }
        if not windows then
            table.insert(script, 'add_rpathdirs(' .. q(lua:installdir("lib")) .. ',' .. q(ssl:installdir("lib")) .. ')')
        end
        io.writefile(path.join(project, "xmake.lua"), table.concat(script, "\n"))
        local args = {"f", "-P", project, "-y", "-p", package:plat(), "-a", package:arch(), "--mode=release"}
        if package:config("compiler") == "llvm-mingw" then
            table.insert(args, "--toolchain=mingw[clang]")
            table.insert(args, "--sdk=" .. package:dep("winlua.llvm-mingw"):installdir())
        end
        os.vrunv(os.programfile(), args)
        os.vrunv(os.programfile(), {"build", "-P", project, "-y"})
    end)

    on_test(function (package)
        if not package:is_cross() then
            local lua = package:dep("winlua.core"):installdir("bin", is_host("windows") and "lua.exe" or "lua")
            local root = package:installdir("share", "lua", "5.5")
            local native = package:installdir("lib", "lua", "5.5", is_host("windows") and "?.dll" or "?.so")
            os.vrunv(lua, {"-e", 'assert(require("lpeg")); assert(require("openssl.ssl")); assert(require("fifo")); assert(require("lpeg_patterns.http")); assert(require("basexx")); assert(require("binaryheap")); assert(require("http.headers"))'}, {
                envs = {LUA_PATH_5_5 = path.join(root, "?.lua") .. ";" .. path.join(root, "?", "init.lua") .. ";;", LUA_CPATH_5_5 = native .. ";;"}
            })
        end
    end)
package_end()
