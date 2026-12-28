# WinLua Packages

Public Xrepo recipes for WinLua tools. Source archives are downloaded from upstream and verified against pinned SHA-256 hashes.

## Install

With XMake installed, register this repository and install the native runtime.

```sh
xrepo add-repo winlua https://github.com/WinLua/Packages.git
xrepo install -y winlua.core
```

Use `xrepo env -b shell` to enter an environment with installed binary packages. For local testing, XMake's `private.xrepo` task accepts `--includes=/absolute/path/to/recipe.lua` with the package file.

## Platforms

Native macOS Apple Silicon and Linux x86-64 / AArch64 are targeted. Windows x64 and ARM64 require separate native validation. The package builds Lua from the official source archive with XMake. A C compiler and platform build tools are required. The recipe does not install system software or require root.

## Maintenance

Update the version and official archive SHA-256 together. Run the runtime smoke test on each supported platform before publishing. Lua is distributed under the MIT license, included in its source archive.
