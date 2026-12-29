-- Xrepo checks a toolchain when resolving packages, before installing them.
-- This toolchain is only for dependency resolution. winlua.core configures
-- its actual source build separately with the downloaded LLVM-MinGW SDK.
if is_host("windows") then
    toolchain("winlua-bootstrap")
        set_kind("standalone")
        on_check(function () return true end)
    toolchain_end()
    set_toolchains("winlua-bootstrap")
    add_requireconfs("winlua", "winlua.**", {configs = {toolchains = "winlua-bootstrap"}})
end
add_requires("winlua", {system = false})
