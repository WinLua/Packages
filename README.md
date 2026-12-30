# WinLua Packages

Public Xrepo recipes for WinLua tools. Source archives are downloaded from upstream and verified against pinned SHA-256 hashes.

## Install

With XMake installed, register this repository and install the native runtime.

```sh
xrepo add-repo winlua https://github.com/WinLua/Packages.git
xrepo install -y winlua.core
```

Run Lua in the package environment or open a shell with it active.

```sh
xrepo env -b "winlua.core 5.5.1" lua -v
xrepo env -b "winlua.core 5.5.1" shell
```

For local testing, XMake's `private.xrepo` task accepts `--includes=/absolute/path/to/recipe.lua` with the package file.

## WinLua SDK and LuaRocks

The `winlua` SDK installs shared Lua 5.5.1, `luac`, Lua headers and link
libraries, LuaRocks 3.13.0, and a small native module example. Activate it
through Xrepo to use the matching interpreter and package paths. Native
macOS and Linux builds use the host compiler.

```sh
xrepo install -y winlua
xrepo env -b winlua shell
```

On clean Windows, download [bootstrap/winlua.lua](bootstrap/winlua.lua)
from this repository. Pass it to Xrepo so dependency resolution can run
before there is a C compiler. This installs the same SDK using the pinned
upstream LLVM-MinGW UCRT toolchain. The named shell uses the corresponding
compiler defaults for Xmake configuration, Xrepo installs, and LuaRocks.

```bat
xrepo install -y bootstrap\winlua.lua
xrepo env --add bootstrap\winlua.lua
xrepo env -b winlua shell
```

LuaRocks uses a per-user tree keyed by the Lua ABI, host architecture, and
compiler. Copy the example from `WINLUA_EXAMPLES` into a writable folder.
Run `xmake` to build the example, or run
`luarocks make winlua-hello-0.1-1.rockspec` and then
`lua -e "assert(require('hello') == 'hello from WinLua')"`.

For a Windows build from macOS or Linux, pass
[bootstrap/windows-cross.lua](bootstrap/windows-cross.lua) to
`xrepo install`. Set `WINLUA_WINDOWS_ARCH` to `arm64` for an ARM64 target.
The default is `x86_64`. Xrepo selects the LLVM-MinGW archive for the build
host. Xmake uses it to compile the Windows Lua runtime and tools.

The Lua recipes can build from source. Use Xrepo's `--build` option to
require a source build and `--force` to rebuild an existing installation.
The LLVM-MinGW bootstrap always uses a checksum-pinned upstream toolchain
archive. Separate prebuilt WinLua SDK artifacts require platform acceptance.

## LuaPersist SDK

After registering WinLua Packages, install LuaPersist 0.7.0 with its opt-in
workload tuner and query advisor.

```sh
xrepo install -y "winlua.lua-persist 0.7.0"
xrepo env -b "winlua.lua-persist 0.7.0" lua -e 'assert(require("persist.tuner").queryAdvice)'
```

The recipe pins the [v0.7.0 source commit](https://github.com/WinLua/lua-persist/releases/tag/v0.7.0). The package includes the memory
and file providers. Build the matching native LuaPersist adapter separately
to run offline in-place index maintenance.
See the [LuaPersist repository](https://github.com/WinLua/lua-persist).

## Infrastructure controller

After registering the repository, use the [Infra project guide](https://github.com/WinLua/Infra/tree/v0.1.0) to configure your hosts.

```sh
xrepo install -y winlua.infra
xrepo env -b "winlua.infra 0.1.0" infra --version
```

The controller depends on winlua.core 5.5.1. It uses OpenSSH for host operations and requires OpenTofu on PATH for stack validation and provider plans.

## Platforms

Native macOS Apple Silicon and Linux x86-64 / AArch64 are targeted. Tested on macOS Apple Silicon, Ubuntu 24.04 ARM64 (virtualized) and Ubuntu 24.04 x64 (emulated). See the [Infra bootstrap](https://github.com/WinLua/Infra) for the deployment workflow. Windows x64 and ARM64 require separate native validation. The package builds Lua from the official source archive with XMake. A C compiler and platform build tools are required. The recipe does not install system software or require root.

## Maintenance

Update the version and official archive SHA-256 together. Run the runtime smoke test on each supported platform before publishing. Lua is distributed under the MIT license, included in its source archive.

## Role in the ecosystem

[Infra](https://github.com/WinLua/Infra) downloads the verified recipe at a specific commit and uses Xrepo to build a runtime on the target. [Build](https://github.com/WinLua/Build) owns reusable XMake jobs. Each application owns its own dependencies and build definition. Registering this repository makes the recipe available in that Xrepo configuration. It is separate from the default upstream Xrepo index.

Supported target identifiers are linux-x64, linux-arm64, windows-x64, windows-arm64 and macos-arm64. Native package builds use the target host's compiler. No Intel macOS, 32-bit or cross-build packages are advertised.

## Build, inventory, and training tools

| Package | Installs |
| --- | --- |
| `winlua.build 0.1.0` | `winlua-build`, XMake target build and test support, and reusable platform and receipt modules. |
| `winlua.sbom 0.2.1` | `winlua-sbom` for CycloneDX inventories from build receipts. Syft, Grype, and the optional CycloneDX CLI validator are separate executables. |
| `sol-n 0.1.1` | C++ binding headers from the pinned Sol-N snapshot. Choose Lua 5.5.1 (default), LuaJIT, or application-provided Lua. |
| `torch-n 0.7.0` | Torch-N runtime for Apple Silicon with Accelerate and Linux x86-64 with OpenBLAS. Lua 5.5.1 is the default, with LuaJIT and Linux Sol-N CUDA options. |
| `torch-n.training 0.7.0` | `torch-n-training` for MNIST training, resume and evaluation, CNN training and profiling, and CPU benchmarks. Depends on Torch-N with the same embedded runtime. |

Install the Torch-N runtime on Apple Silicon or Linux x86-64 after registering WinLua. See the [Torch-N install guide](https://github.com/WinLua/Torch-N/blob/v0.7.0/XREPO.md) for LuaJIT and CUDA options.

```sh
xrepo install -y 'torch-n 0.7.0'
xrepo env -b 'torch-n 0.7.0' torch-n --version
```

**CPU and GPU test candidate** · [Torch-N 0.8.0-rc.2](https://github.com/WinLua/Torch-N/releases/tag/v0.8.0-rc.2)
is opt-in for both packages. Refresh the WinLua registry first. Set the flag
only on candidate commands, including any corresponding `xrepo env` calls.
RC2 adds automatic CPU prediction workspaces and threaded OpenBLAS checks. RC1 remains available by explicit version with the same flag. Ordinary installs stay on 0.7.0. On Linux x86-64 with SM 8.9, set
`CUDA_SDK` and `CUDNN_SDK` to absolute toolkit and cuDNN 9 paths.

```sh
for vm in lua55 luajit; do
    WINLUA_TORCH_N_RC=1 xrepo install -y -f "runtime='$vm',cuda='$CUDA_SDK',cudnn='$CUDNN_SDK',resnet18=true" 'torch-n 0.8.0-rc.2'
done
```

The optional CPU training launcher pulls the matching CPU runtime.

```sh
WINLUA_TORCH_N_RC=1 xrepo install -y 'torch-n.training 0.8.0-rc.2'
```

Install the training launcher and use the build and inventory tools as follows:

```sh
xrepo install -y 'winlua.build 0.1.0' 'winlua.sbom 0.2.1'
xrepo install -y 'sol-n 0.1.1' 'torch-n.training 0.7.0'
xrepo env -b 'winlua.build 0.1.0' winlua-build TARGET
xrepo env -b 'winlua.sbom 0.2.1' winlua-sbom help
xrepo env -b 'torch-n.training 0.7.0' torch-n-training mnist /path/to/idx-data train 1
```

Run `winlua-build` from an XMake project with tests registered for the target.
The package exports `WINLUA_BUILD_ROOT` for importing the platform and receipt
modules. See the [Build release](https://github.com/WinLua/Build/releases/tag/v0.1.0)
for the archives and checksums.

Supply a writable dataset directory containing the four uncompressed MNIST
IDX files. Training writes checkpoints and evaluation outputs there.
`torch-n-training benchmark` uses `TORCH_PYTHON` or `python3`. Pass
`--no-pytorch` to benchmark the Torch-N runner alone. The launcher uses the same embedded runtime as its Torch-N dependency.

To choose the LuaJIT variant, install with
`xrepo install -y -f 'runtime="luajit"' 'torch-n.training 0.7.0'` and bind the
same runtime configuration in the consuming XMake project:

```lua
add_requires("torch-n.training 0.7.0", {configs = {runtime = "luajit"}})
```

Use `-f 'lua="luajit"'` or `-f 'lua="none"'` with Sol-N to choose its
runtime dependency. Its Xrepo versions identify source snapshots.
