-- Source is pinned to the release commit. A local git archive can be used
-- while the public repository is unavailable. Binary archives must be
-- accompanied by their independently supplied SHA-256.
local source_archive = os.getenv("WINLUA_CQUEUES_SOURCE_ARCHIVE")
local binary_archive = os.getenv("WINLUA_CQUEUES_BINARY_ARCHIVE")
local binary_sha256 = os.getenv("WINLUA_CQUEUES_BINARY_SHA256")
local source_sha256 = "9e6444bda5ee4900f05d762f67fff28f0cc7f1847b24c6bef33c6b3587183646"
local source_commit = "988aec63497cedae24fae07c1865cb3319092697"
local artifact = binary_archive and ("binary:" .. (binary_sha256 or "")) or
    (source_archive and ("source-tar:" .. source_sha256) or ("source-git:" .. source_commit))
local function archive_url(value)
    if value:match("^https://") then
        return value
    elseif value:match("^%a:") then
        return "file:///" .. value:gsub(string.char(92), "/")
    end
    return "file://" .. value
end
package("cqueues-n")
    set_homepage("https://github.com/WinLua/cqueues-n")
    set_description("WinLua coroutine networking engine")
    -- Lua loads the native module at runtime. Consumers do not link it.
    set_kind("library", {headeronly = true})
    if binary_archive then
        add_urls(archive_url(binary_archive))
        add_versions("0.1.0", binary_sha256 or "")
    elseif source_archive then
        add_urls(archive_url(source_archive))
        -- git archive --format=tar --prefix=cqueues-n-0.1.0/ 988aec63497cedae24fae07c1865cb3319092697
        add_versions("0.1.0", source_sha256)
    else
        add_urls("https://github.com/WinLua/cqueues-n.git")
        add_versions("0.1.0", source_commit)
    end

    -- Xrepo includes package configurations in its build hash. Distinguish
    -- source and binary payloads and every binary digest in the cache.
    add_configs("artifact", {description = "Pinned acquisition and digest", type = "string", default = artifact})
    add_deps("winlua.core 5.5.1", {configs = {shared = true}})
    add_deps("sol-n 0.1.1", {configs = {lua = "none"}})
    add_deps("openssl3 3.5.7", {system = false, configs = {shared = true}})
    on_load(function (package)
        assert(not (source_archive and binary_archive), "Choose one cqueues-n archive")
        assert(package:config("artifact") == artifact, "cqueues-n artifact configuration must match the requested archive")
        if source_archive then
            assert((source_archive:sub(1, 1) == "/" or source_archive:match("^%a:[/\\]")) and
                not source_archive:match("://"),
                "WINLUA_CQUEUES_SOURCE_ARCHIVE must be an absolute local path")
        end
        if binary_archive then
            assert(binary_archive:match("^https://") or binary_archive:sub(1, 1) == "/" or
                binary_archive:match("^%a:[/\\]"), "Use HTTPS or an absolute local path for the binary archive")
            assert(binary_sha256 and #binary_sha256 == 64 and binary_sha256:match("^%x+$"),
                "Set WINLUA_CQUEUES_BINARY_SHA256 to the archive SHA-256")
        end
        package:addenv("LUA_PATH", path.join(package:installdir("share/lua/5.5"), "?.lua") .. ";;")
        local ext = package:is_plat("windows", "mingw") and "dll" or "so"
        package:addenv("LUA_CPATH", path.join(package:installdir("lib/lua/5.5"), "?." .. ext) .. ";;")
    end)

    on_install(function (package)
        local windows = package:is_plat("windows", "mingw")
        local ext = windows and "dll" or "so"
        local native_dir = package:installdir("lib/lua/5.5")
        local lua_dir = package:installdir("share/lua/5.5")
        os.mkdir(native_dir)
        os.mkdir(lua_dir)
        if binary_archive then
            -- Archive root contains lib/, share/ and cqueues-n-target.txt.
            local target = io.readfile("cqueues-n-target.txt"):trim()
            assert(target == package:plat() .. "/" .. package:arch() .. "/5.5.1/3.5.7",
                "cqueues-n binary archive target does not match this package")
            assert(os.isfile("lib/lua/5.5/cq_native." .. ext) and os.isfile("share/lua/5.5/cqueues.lua"),
                "Invalid cqueues-n binary archive layout")
            os.cp("lib/lua/5.5/cq_native." .. ext, native_dir)
            os.cp("share/lua/5.5/cqueues.lua", lua_dir)
            os.cp("share/lua/5.5/cqueues", lua_dir)
        else
            local lua = package:dep("winlua.core"):installdir()
            local sol = package:dep("sol-n"):installdir()
            local ssl = package:dep("openssl3"):installdir()
            io.writefile("xmake.lua", ([=[
set_project("cqueues-n-package")
set_languages("c11", "cxx23")
target("cq_native")
    set_kind("shared")
    set_filename("cq_native.%s")
    add_defines('CQ_PROJECT_VERSION="0.1.0"', "CQ_ENABLE_TLS=1")
    add_includedirs("src/core", %q, %q, %q)
    add_files("src/core/*.cpp", "src/lua/bindings/*.cpp")
    add_linkdirs(%q, %q)
    add_links(%q, "ssl", "crypto")
    if is_plat("windows", "mingw") then
        add_defines("LUA_BUILD_AS_DLL", "INCL_WINSOCK_API_PROTOTYPES=1", "_WIN32_WINNT=0x0A00", "WIN32_LEAN_AND_MEAN", "NOMINMAX")
        add_includedirs("src/reactors/windows")
        add_files("src/reactors/windows/*.cpp")
        add_syslinks("ws2_32", "crypt32", "bcrypt")
    elseif is_plat("macosx") then
        add_includedirs("src/reactors/macos")
        add_files("src/reactors/macos/*.cpp")
        add_rpathdirs("@loader_path/../..", %q, %q)
    elseif is_plat("linux") then
        add_includedirs("src/reactors/linux")
        add_files("src/reactors/linux/*.cpp")
        add_syslinks("pthread", "dl")
        add_rpathdirs("$ORIGIN/../..", %q, %q)
    end
target_end()
]=]):format(ext, path.join(lua, "include/lua"), path.join(sol, "include"), path.join(ssl, "include"),
                path.join(lua, "lib"), path.join(ssl, "lib"), windows and "lua55" or "lua",
                path.join(lua, "lib"), path.join(ssl, "lib"), path.join(lua, "lib"), path.join(ssl, "lib")))
            import("package.tools.xmake").install(package, {kind = "shared"})
            local candidates = os.files(path.join(package:installdir(), "**", "cq_native." .. ext))
            assert(#candidates == 1, "Expected one installed cqueues-n native module")
            local installed = candidates[1]
            if package:is_plat("macosx") then
                -- Resolve bundled OpenSSL through the module's relative rpath.
                local deps = os.iorunv("otool", {"-L", installed})
                for name in deps:gmatch("\n%s*(%S+)") do
                    local base = path.filename(name)
                    if name:sub(1, 1) == "/" and
                       (base:match("^libssl%.") or base:match("^libcrypto%.") or base:match("^liblua%.")) then
                        os.vrunv("install_name_tool", {"-change", name, "@rpath/" .. base, installed})
                    end
                end
                os.vrunv("codesign", {"--force", "--sign", "-", installed})
            end
            os.cp(installed, native_dir)
            os.rm(installed)
            os.cp("src/lua/cqueues.lua", lua_dir)
            os.cp("src/lua/cqueues", lua_dir)
        end
        io.writefile(path.join(package:installdir(), "cqueues-n-target.txt"),
            package:plat() .. "/" .. package:arch() .. "/5.5.1/3.5.7\n")
    end)

    on_test(function (package)
        if not package:is_cross() then
            local lua = package:dep("winlua.core"):installdir("bin", is_host("windows") and "lua.exe" or "lua")
            local ext = package:is_plat("windows", "mingw") and "dll" or "so"
            os.vrunv(lua, {"-e", [[
                local cq = require("cqueues")
                assert(cq.version == "0.1.0")
                assert(require("cqueues.socket"))
                assert(require("cqueues.condition"))
            ]]}, {envs = {
                LUA_PATH = path.join(package:installdir("share/lua/5.5"), "?.lua") .. ";;",
                LUA_CPATH = path.join(package:installdir("lib/lua/5.5"), "?." .. ext) .. ";;"
            }})
        end
    end)
package_end()
