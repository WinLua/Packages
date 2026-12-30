package("torch-n.training")
    set_kind("binary")
    set_homepage("https://github.com/WinLua/Torch-N")
    set_description("MNIST training, evaluation, and benchmarks for Torch-N")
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

    on_load(function (package)
        package:add("deps", "torch-n " .. package:version_str(), {configs = {runtime = package:config("runtime")}})
        package:addenv("PATH", "bin")
    end)

    on_install("macosx|arm64", "linux|x86_64", function (package)
        assert(not package:is_cross(), "Torch-N training requires a native build")
        local legacy = package:version_str() == "0.4.0"
        assert(not legacy or package:is_plat("macosx"), "Torch-N training 0.4.0 requires Apple Silicon")
        local root = package:installdir("share", "torch-n-training")
        os.mkdir(root)
        for _, input in ipairs({"mnist.lua", "mnist_cnn.lua", "bench.py", "MNIST.md", "RELEASE-0.4.0.md", "LICENSE"}) do
            os.cp(input, root)
        end
        local bin = package:installdir("bin")
        os.mkdir(bin)
        local launcher = path.join(bin, "torch-n-training")
        local dependency = package:dep("torch-n")
        local function shell_relative(destination, origin)
            return (path.relative(destination, origin):gsub("'", "'\\''"))
        end
        local runtime = dependency:installdir("share", "torch-n")
        if not legacy then
            for _, input in ipairs({"bench.lua", "digits.lua", "models/mnist.f64"}) do
                os.cp(input, root)
            end
            local runner = shell_relative(dependency:installdir("bin", "thlua"), root)
            local modules = shell_relative(runtime, root)
            local wrapper = [=[#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
TORCH_N_MODULES=$(CDPATH= cd -- "$root"/'@MODULES@' && pwd)
export TORCH_N_MODULES
exec "$root"/'@RUNNER@' "$@"
]=]
            wrapper = wrapper:gsub("@MODULES@", function () return modules end)
                             :gsub("@RUNNER@", function () return runner end)
            local interpreter = path.join(root, "thlua")
            io.writefile(interpreter, wrapper)
            os.vrunv("chmod", {"+x", interpreter})
            runtime = root
        end
        local relative = shell_relative(runtime, bin)
        local script = [=[#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../share/torch-n-training" && pwd)
runtime=$(CDPATH= cd -- "$(dirname -- "$0")"/'@RUNTIME@' && pwd)
case ${1-} in
    --version) cd "$runtime"; exec ./thlua --version ;;
    ""|--help)
        printf '%s\n' "Usage: torch-n-training mnist DATA_DIR [train|resume|eval] [EPOCHS]" \
            "       torch-n-training cnn DATA_DIR [train|augment|eval|profile] [COUNT]" \
            "       torch-n-training benchmark DATA_DIR [BENCHMARK_OPTIONS]"
        exit 0 ;;
    mnist) script=mnist.lua ;;
    cnn) script=mnist_cnn.lua ;;
    benchmark) script=bench.py ;;
    *) echo "Unknown training command: $1" >&2; exit 2 ;;
esac
shift
if [ "$#" -lt 1 ]; then
    echo "An IDX dataset directory is required." >&2
    exit 2
fi
data=$(CDPATH= cd -- "$1" && pwd)
shift
if [ "$script" = bench.py ]; then
    backend=$(cd "$runtime" && ./thlua --blas)
    exec "${TORCH_PYTHON:-python3}" "$root/bench.py" --data "$data" \
        --runtime "$backend-torch-n=$runtime/thlua" --reference-stage "$runtime" \
        --output "$PWD/benchmark-results.json" "$@"
fi
cd "$runtime"
exec ./thlua "$root/$script" "$data" "$@"
]=]
        io.writefile(launcher, (script:gsub("@RUNTIME@", function () return relative end)))
        os.vrunv("chmod", {"+x", launcher})
    end)

    on_test(function (package)
        os.vrunv(package:installdir("bin", "torch-n-training"), {"--version"})
    end)
package_end()
