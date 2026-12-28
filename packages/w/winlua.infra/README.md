# winlua.infra

Install the Lua infrastructure controller from the WinLua Xrepo registry.

```sh
xrepo add-repo winlua https://github.com/WinLua/Packages.git
xrepo install -y winlua.infra
xrepo env -b "winlua.infra 0.1.0" infra --help
```

The package depends on winlua.core 5.5.1 and places the controller under
the package's share directory. The launcher preserves the caller's working
directory. OpenSSH is needed for remote operations. OpenTofu is needed for
cloud plans and validation. See [Infra](https://github.com/WinLua/Infra)
for usage and platform requirements.

The published archive is pinned by SHA-256 in the recipe. Native package
installation is required. Linux x64, Linux ARM64 and Apple Silicon are the
initial targets. Windows support requires separate validation.
