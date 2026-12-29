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
| `torch-n 0.4.0` | CPU `torch-n` runner and its standard Lua modules. The recipe uses the native Apple Silicon release build and Accelerate. |
| `torch-n.training 0.4.0` | `torch-n-training` for MNIST training, resume and evaluation, CNN training and profiling, and CPU benchmarks. Depends on Torch-N with the same embedded runtime. |

On Apple Silicon, install the packages you need after registering WinLua:

```sh
xrepo install -y 'winlua.build 0.1.0' 'winlua.sbom 0.2.1'
xrepo install -y 'sol-n 0.1.1' 'torch-n.training 0.4.0'
xrepo env -b 'winlua.build 0.1.0' winlua-build TARGET
xrepo env -b 'winlua.sbom 0.2.1' winlua-sbom help
xrepo env -b 'torch-n.training 0.4.0' torch-n-training mnist /path/to/idx-data train 1
```

Run `winlua-build` from an XMake project with tests registered for the target.
The package exports `WINLUA_BUILD_ROOT` for importing the platform and receipt
modules. See the [Build release](https://github.com/WinLua/Build/releases/tag/v0.1.0)
for the archives and checksums.

Supply a writable dataset directory containing the four uncompressed MNIST
IDX files. Training writes checkpoints and evaluation outputs there.
`torch-n-training benchmark` uses `TORCH_PYTHON` or `python3`. Pass
`--no-pytorch` to benchmark the Torch-N runner alone. The initial packages
were exercised on Apple Silicon.

To choose the LuaJIT variant, install with
`xrepo install -y -f 'runtime="luajit"' 'torch-n.training 0.4.0'` and bind the
same runtime configuration in the consuming XMake project:

```lua
add_requires("torch-n.training 0.4.0", {configs = {runtime = "luajit"}})
```

Use `-f 'lua="luajit"'` or `-f 'lua="none"'` with Sol-N to choose its
runtime dependency. Its Xrepo versions identify source snapshots.
