package("torch-n")
    set_kind("binary")
    set_homepage("https://github.com/WinLua/Torch-N")
    set_description("Torch-N runtime with an embedded Lua interpreter")
    set_license("BSD-3-Clause")
    add_urls("https://github.com/WinLua/Torch-N/archive/refs/tags/v$(version).tar.gz", {alias = "tag"})
    add_urls("https://github.com/WinLua/Torch-N/releases/download/v$(version)/torch-n-$(version).tar.gz", {alias = "release"})
    add_versions("tag:0.4.0", "d99bdd440ee4a1fe344b1f34c8f2ab76ab47edfe62c19f7af6976a8cd132d389")
    add_versions("release:0.6.0", "4b4f472117b9984baa61eb217b007cb681087fc8521e64302e8fa40b44dfed5d")
    add_versions("release:0.7.0", "6109d3c94ded53d26a25c0217d30edfde47ae923ded094a0f3e550c8a2131e40")
    add_versions("release:0.8.0", "11b0d88bb76964153bc21af69d9102f27cbc8d11f688e1896e505214941848f4")
    -- Expose prereleases only for explicit opt-in.
    if os.getenv("WINLUA_TORCH_N_RC") == "1" then
        add_versions("release:0.8.0-rc.1", "4cb5f3670a83ed9f1c23fceec7be5828bab7120a7a173a77f551f702f29a8d43")
        add_versions("release:0.8.0-rc.2", "ea1a9b0dc8f8dedbf053f90d1bda8184e234862d56a9c492c42e52d69af9e897")
        add_versions("release:0.8.0-rc.3", "a6f87dacf4ec6f61d850be82ce53edb350069fe0ba3fefa7aa01966ccb36f7cd")
    end
    add_configs("runtime", {description = "Embedded Lua ABI", type = "string", default = "lua55", values = {"lua55", "luajit"}})

    add_configs("cuda", {description = "Absolute CUDA toolkit directory", type = "string", default = ""})
    add_configs("cudnn", {description = "Absolute cuDNN 9 SDK directory", type = "string", default = ""})
    add_configs("resnet18", {description = "Build the dedicated cuDNN ResNet-18 provider", default = false, type = "boolean"})

    on_load(function (package)
        package:addenv("PATH", "bin")
        local root = package:installdir("share", "torch-n")
        package:addenv("TORCH_N_ROOT", root)
        if package:version_str() ~= "0.4.0" then
            package:addenv("TORCH_N_MODULES", root)
            if package:config("resnet18") then
                package:addenv("TORCH_N_RESNET18", package:installdir("lib", "torch-n", "libtorch-n-resnet18.so"))
            end
        end
    end)

    on_install("macosx|arm64", "linux|x86_64", function (package)
        assert(not package:is_cross(), "Torch-N requires a native build")
        local runtime = package:config("runtime")
        local cuda, cudnn = package:config("cuda"), package:config("cudnn")
        local resnet18 = package:config("resnet18")
        if package:version_str() ~= "0.4.0" then
            assert((cuda == "") == (cudnn == ""), "Provide both cuda and cudnn for Sol-N CUDA")
            assert(cuda == "" or package:is_plat("linux"), "CUDA requires Linux x86-64")
            assert(not resnet18 or cuda ~= "", "The ResNet-18 provider requires CUDA and cuDNN")
            local arguments = {"package-runtime", "-P", os.curdir(),
                "--prefix=" .. package:installdir(), "--runtime=" .. runtime}
            if package:version_str() == "0.8.0" or package:version_str():startswith("0.8.0-rc.") then
                table.insert(arguments, "--host-cxx=cxx23")
            end
            if cuda ~= "" then table.join2(arguments, {"--sol-cuda=" .. cuda, "--sol-cudnn=" .. cudnn}) end
            if resnet18 then table.insert(arguments, "--resnet18") end
            os.vrunv(os.programfile(), arguments)
            return
        end
        assert(package:is_plat("macosx"), "Torch-N 0.4.0 requires Apple Silicon")
        assert(cuda == "" and cudnn == "" and not resnet18, "Torch-N 0.4.0 is CPU-only")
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
        if package:version_str() == "0.4.0" then
            os.vrunv(path.join(root, "thlua"), {"runtime.lua", package:config("runtime")}, {curdir = root})
            os.vrunv(path.join(root, "thlua"), {"tensors.lua"}, {curdir = root})
            return
        end
        local launcher = package:installdir("bin", "torch-n")
        local scratch = os.tmpfile()
        os.mkdir(scratch)
        local options = {curdir = scratch}
        local backend = package:is_plat("linux") and "openblas" or "accelerate"
        local training = path.join(root, "package_runtime.lua")
        local licenses = package:installdir("share", "licenses", "torch-n")
        assert(os.isfile(path.join(licenses, "Torch-N.txt")), "Missing Torch-N license")
        local lua_license = package:config("runtime") == "lua55" and "Lua.html" or "LuaJIT.txt"
        assert(os.isfile(path.join(licenses, lua_license)), "Missing Lua runtime license")
        if package:is_plat("linux") then
            assert(os.isfile(path.join(licenses, "OpenBLAS.txt")), "Missing OpenBLAS license")
        end
        try {
            function ()
                os.vrunv(launcher, {path.join(root, "runtime.lua"), package:config("runtime")}, options)
                assert(os.iorunv(launcher, {"--blas"}, options):trim() == backend, "Wrong installed BLAS backend")
                os.vrunv(launcher, {training, "train", "check.weights"}, options)
                os.vrunv(launcher, {training, "infer", "check.weights"}, options)
            end,
            finally {function (ok, failure)
                os.tryrm(scratch)
                assert(ok, failure)
            end}
        }
        if package:config("cuda") ~= "" then
            assert(os.isfile(path.join(root, "cuda_conv.lua")), "Missing CUDA regression script")
        end
        if package:config("resnet18") then
            assert(os.isfile(package:installdir("lib", "torch-n", "libtorch-n-resnet18.so")),
                "Missing ResNet-18 provider")
        end
    end)
package_end()
