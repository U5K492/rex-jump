local paths = require("paths")
local origin = rex.args

local function execute(command, options)
    local result, err = rex.exec(command, options or {})
    return assert(result, err)
end

local function run(command)
    local result = execute(command)
    assert(result.ok, result.stderr)
    return result.stdout
end

local function is_file(path)
    return execute({ "/bin/test", "-f", path }).ok
end

local function choose(output)
    local targets = paths.collect(output, origin.cwd, is_file)
    local rows = {}
    for id, target in ipairs(targets) do
        rows[id] = id .. "\t" .. target.label
    end
    if #targets == 0 then return end

    local selected = execute({ "fzf", "--tiebreak=index", "--delimiter=\t", "--with-nth=2.." }, {
        stdin = table.concat(rows, "\n") .. "\n",
        timeout = 86400,
    })
    if selected.code == 130 or selected.code == 1 then return end
    assert(selected.ok, selected.stderr)
    local id = tonumber(selected.stdout:match("^(%d+)\t"))
    return assert(targets[id], "fzf returned an unknown candidate")
end

local function open(target)
    local block = execute({ "rex", "block", "inspect", "-s", origin.session, origin.block })
    if not block.ok or not is_file(target.path) then return end
    local command = {
        "rex", "split", "-s", origin.session, "-b", origin.block,
        "-c", origin.cwd, "--split=right", "--shell=none", "--",
        "nvim",
    }
    if target.line then
        command[#command + 1] = "+call cursor(" .. target.line .. "," .. target.column .. ")"
    end
    command[#command + 1] = "--"
    command[#command + 1] = target.path
    run(command)
end

local output = run({ "rex", "capture", "-s", origin.session, "-b", origin.block, "--trim", "--unwrap" })
local target = choose(output)
if target then open(target) end
