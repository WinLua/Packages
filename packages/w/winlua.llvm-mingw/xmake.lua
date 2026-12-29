package("winlua.llvm-mingw")
    set_kind("toolchain")
    set_homepage("https://github.com/mstorsjo/llvm-mingw")
    set_description("Pinned upstream LLVM-MinGW UCRT toolchain for WinLua")

    local archive, digest
    if is_host("windows") and os.arch() == "arm64" then
        archive = "aarch64.zip"
        digest = "229e7ee3a76c1a8a1814691508bbd1671976262f7b63b9c260aeac3bad047bc6"
    elseif is_host("windows") and (os.arch() == "x64" or os.arch() == "x86_64") then
        archive = "x86_64.zip"
        digest = "3a8a99a53ba23f48e8f9c41214e3170a97aeb1b0b7d9dd2eb4e2c514669a2797"
    elseif is_host("macosx") then
        archive = "macos-universal.tar.xz"
        digest = "b4351e7d29b9b0a706802a29e9006b0c617e06608d8d781d521d463c783bf46c"
    elseif is_host("linux") and os.arch() == "x86_64" then
        archive = "ubuntu-22.04-x86_64.tar.xz"
        digest = "7f4e94c4c3a22644d55d161c15c3c0cb4aae2373a83af7e460bb8c0af7058be"
    elseif is_host("linux") and os.arch() == "arm64" then
        archive = "ubuntu-22.04-aarch64.tar.xz"
        digest = "8285046ceb5fb848bcdb8db2bdaef075725453b128ab339f8d4498140dd62eb5"
    end
    if archive then
        add_urls("https://github.com/mstorsjo/llvm-mingw/releases/download/$(version)/llvm-mingw-$(version)-ucrt-" .. archive)
        add_versions("20261215", digest)
    end

    on_load(function (package)
        package:addenv("PATH", "bin")
        package:addenv("WINLUA_LLVM_MINGW", package:installdir())
    end)

    on_install("@windows|x64,arm64", "@macosx", "@linux|x86_64,arm64", function (package)
        os.cp("*", package:installdir(), {symlink = true})
    end)

    on_test(function (package)
        local suffix = is_host("windows") and ".exe" or ""
        for _, arch in ipairs({"x86_64", "aarch64"}) do
            os.vrunv(package:installdir("bin", arch .. "-w64-mingw32-clang" .. suffix), {"--version"})
        end
    end)
package_end()
