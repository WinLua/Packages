-- Windows SDK wrappers use the XMake that installed this package.
local function has_option(args, short, long)
    for _, value in ipairs(args) do
        if value == short or value == long or value:startswith(long .. "=") then
            return true
        end
    end
end

local function configure(args)
    if not has_option(args, "-p", "--plat") then
        table.insert(args, "--plat=mingw")
    end
    if not has_option(args, "-a", "--arch") then
        table.insert(args, "--arch=" .. assert(os.getenv("WINLUA_MINGW_ARCH")))
    end
    if not has_option(args, nil, "--toolchain") then
        table.insert(args, "--toolchain=mingw[clang]")
    end
    if not has_option(args, nil, "--sdk") then
        table.insert(args, "--sdk=" .. assert(os.getenv("WINLUA_LLVM_MINGW")))
    end
end

function main(command, ...)
    local xm = os.programfile()
    local args = {...}
    local action = args[1]
    if command == "xrepo" then
        if action == "install" and not has_option(args, "-p", "--plat")
                              and not has_option(args, nil, "--toolchain") then
            local opts = {}
            for _, value in ipairs(args) do
                table.insert(opts, value)
            end
            configure(opts)
            for index = #opts, #args + 1, -1 do
                table.insert(args, 2, opts[index])
            end
        end
        local call = {"lua", "private.xrepo"}
        table.join2(call, args)
        os.execv(xm, call)
    elseif command == "xmake" then
        if (action == "f" or action == "config") and not has_option(args, "-p", "--plat")
                                                      and not has_option(args, nil, "--toolchain") then
            configure(args)
        elseif action == nil or action == "build" or action == "b" or action == "run" or action == "test" then
            local projectdir = os.getenv("XMAKE_CONFIGDIR") or os.curdir()
            local configfile = path.join(projectdir, ".xmake", os.host(), os.arch(), "xmake.conf")
            if os.isfile(path.join(os.curdir(), "xmake.lua")) and not os.isfile(configfile) then
                local opts = {"f"}
                configure(opts)
                os.vrunv(xm, opts)
            end
        end
        os.execv(xm, args)
    end
end
