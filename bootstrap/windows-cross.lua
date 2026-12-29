-- Dependency resolution can run before the requested MinGW compiler exists.
-- The winlua.core recipe binds the real compiler in its child XMake build.
toolchain("winlua-bootstrap")
    set_kind("standalone")
    on_check(function () return true end)
toolchain_end()

local arch = os.getenv("WINLUA_WINDOWS_ARCH") or "x86_64"
add_requires("winlua.core 5.5.1", {system = false, plat = "mingw", arch = arch,
                                  configs = {shared = true, compiler = "llvm-mingw", toolchains = "winlua-bootstrap"}})
