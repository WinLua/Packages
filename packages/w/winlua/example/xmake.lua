set_project("winlua-sdk-example")

target("hello")
    set_kind("shared")
    set_prefixname("")
    add_files("hello.c")
    on_load(function (target)
        local sdk = assert(os.getenv("WINLUA_LUA_ROOT"), "Activate the WinLua SDK environment")
        target:add("includedirs", path.join(sdk, "include", "lua"))
        target:add("linkdirs", path.join(sdk, "lib"))
    end)
    set_targetdir("out")
    if is_plat("windows", "mingw") then
        add_defines("LUA_BUILD_AS_DLL")
        add_links("lua55")
        set_extension(".dll")
    elseif is_plat("macosx") then
        add_shflags("-undefined", "dynamic_lookup", {force = true})
        set_extension(".so")
    else
        set_extension(".so")
    end
target_end()
