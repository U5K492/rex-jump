local function executable(name, search_path)
    local command = { "/usr/bin/which", name }
    if search_path then
        command = { "/usr/bin/env", "PATH=" .. search_path, "/usr/bin/which", name }
    end
    local result, err = rex.exec(command)
    assert(result, err)
    assert(result.ok and result.stdout:sub(1, 1) == "/", name .. " が PATH に見つかりません")
    return result.stdout:gsub("\n$", "")
end

local function resolve(editor, search_path)
    if editor == nil then editor = "nvim" end
    assert(editor == "vim" or editor == "nvim" or editor == "code", "editor は nvim、vim、code から選んでください")
    return { name = editor, executable = executable(editor, search_path), fzf = executable("fzf", search_path) }
end

local function command(origin, target)
    if origin.editor == "code" then
        if not target.line then return { origin.executable, target.path } end
        return { origin.executable, "--goto", target.path .. ":" .. target.line .. ":" .. target.column }
    end
    local args = {
        "rex", "split", "-s", origin.session, "-b", origin.block,
        "-c", origin.cwd, "--split=right", "--shell=none", "--", origin.executable,
    }
    if target.line then
        args[#args + 1] = "+call cursor(" .. target.line .. "," .. target.column .. ")"
    end
    args[#args + 1] = "--"
    args[#args + 1] = target.path
    return args
end

return { resolve = resolve, command = command }
