package("torch-n.training")
    set_kind("binary")
    set_homepage("https://github.com/WinLua/Torch-N")
    set_description("MNIST training, evaluation, and benchmarks for Torch-N")
    add_urls("https://github.com/WinLua/Torch-N/archive/refs/tags/v$(version).tar.gz")
    add_versions("0.4.0", "d99bdd440ee4a1fe344b1f34c8f2ab76ab47edfe62c19f7af6976a8cd132d389")
    add_configs("runtime", {description = "Embedded Lua ABI", type = "string", default = "lua55", values = {"lua55", "luajit"}})

    on_load(function (package)
        package:add("deps", "torch-n " .. package:version_str(), {configs = {runtime = package:config("runtime")}})
        package:addenv("PATH", "bin")
    end)

    on_install("macosx", function (package)
        local root = package:installdir("share", "torch-n-training")
        os.mkdir(root)
        for _, input in ipairs({"mnist.lua", "mnist_cnn.lua", "bench.py", "MNIST.md", "RELEASE-0.4.0.md", "LICENSE"}) do
            os.cp(input, root)
        end
        local bin = package:installdir("bin")
        os.mkdir(bin)
        local launcher = path.join(bin, "torch-n-training")
        local runtime = package:dep("torch-n"):installdir("share", "torch-n")
        local relative = path.relative(runtime, bin):gsub("'", "'\\''")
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
