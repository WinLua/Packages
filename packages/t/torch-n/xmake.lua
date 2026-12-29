package("torch-n")
    set_kind("binary")
    set_homepage("https://github.com/WinLua/Torch-N")
    set_description("Torch-N CPU runtime with an embedded Lua interpreter")
    add_urls("https://github.com/WinLua/Torch-N/archive/refs/tags/v$(version).tar.gz")
    add_versions("0.4.0", "d99bdd440ee4a1fe344b1f34c8f2ab76ab47edfe62c19f7af6976a8cd132d389")
    add_configs("runtime", {description = "Embedded Lua ABI", type = "string", default = "lua55", values = {"lua55", "luajit"}})

    on_load(function (package)
        package:addenv("PATH", "bin")
        package:addenv("TORCH_N_ROOT", package:installdir("share", "torch-n"))
    end)

    on_install("macosx", function (package)
        assert(package:is_arch("arm64") and not package:is_cross(), "Torch-N currently uses the native Apple Silicon release build")
        local runtime = package:config("runtime")
        os.mkdir(".local")
        os.vrunv(os.programfile(), {"prototype", "--runtime=" .. runtime, "--target=mac", "--blas=accelerate"})
        local stage = path.join("dist", "mac-" .. runtime .. "-accelerate")
        local root = package:installdir("share", "torch-n")
        assert(os.isfile(path.join(stage, "thlua")), "Missing staged Torch-N runtime")
        os.mkdir(root)
        os.cp(path.join(stage, "*"), root)
        local bin = package:installdir("bin")
        os.mkdir(bin)
        local launcher = path.join(bin, "torch-n")
        io.writefile(launcher, [=[#!/bin/sh
root=$(CDPATH= cd -- "$(dirname -- "$0")/../share/torch-n" && pwd) || exit 1
case ${1-} in
    ""|--help) printf '%s\n' "Usage: torch-n SCRIPT [ARG ...]" "       torch-n --version"; exit 0 ;;
    -*|/*) ;;
    *) script=$PWD/$1; shift; set -- "$script" "$@" ;;
esac
cd "$root" || exit 1
exec ./thlua "$@"
]=])
        os.vrunv("chmod", {"+x", launcher})
    end)

    on_test(function (package)
        local root = package:installdir("share", "torch-n")
        os.vrunv(path.join(root, "thlua"), {"runtime.lua", package:config("runtime")}, {curdir = root})
        os.vrunv(path.join(root, "thlua"), {"tensors.lua"}, {curdir = root})
    end)
package_end()
