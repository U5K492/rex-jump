local editors = require("editors")
local paths = require("paths")
local origin = rex.args

local function execute(command, options)
    local result, err = rex.exec(command, options or {})
    return assert(result, err)
end

local function run(command, options)
    local result = execute(command, options)
    assert(result.ok, result.stderr)
    return result.stdout
end

local function is_file(path)
    return execute({ "/bin/test", "-f", path }).ok
end

local function existing_files(paths)
    local indices = run({ "/bin/bash", "-p", "-c", [[
        i=0
        while IFS= read -r -d '' path; do
            ((i++))
            if [ -f "$path" ]; then echo "$i"; fi
        done
    ]] }, { stdin = table.concat(paths, "\0") .. "\0" })
    local files = {}
    for index in indices:gmatch("%d+") do
        files[paths[tonumber(index)]] = true
    end
    return files
end

local function choose(output)
    local targets = paths.collect(output, origin.cwd, existing_files)
    local rows = {}
    for id, target in ipairs(targets) do
        rows[id] = id .. "\t" .. target.label
    end
    if #targets == 0 then return end

    local selected = execute({
        "/usr/bin/env", "-u", "FZF_DEFAULT_OPTS", "-u", "FZF_DEFAULT_OPTS_FILE",
        origin.fzf, "--tiebreak=index", "--delimiter=\t", "--with-nth=2..",
    }, {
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
    run(editors.command(origin, target))
end

local output = run({ "rex", "capture", "-s", origin.session, "-b", origin.block, "--trim", "--unwrap" })
local target = choose(output)
if target then open(target) end
