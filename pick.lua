local origin = rex.args

local function run(command)
    local result, err = rex.exec(command)
    assert(result, err)
    assert(result.ok, result.stderr)
    return result.stdout
end

local function choose(output)
    local targets, rows = {}, {}
    for path, line in output:gmatch("([%w_./%-]+):(%d+)") do
        local id = #targets + 1
        targets[id] = { path = path, line = line }
        rows[id] = id .. "\t" .. path .. ":" .. line
    end
    if #targets == 0 then return end

    local selected, err = rex.exec({ "fzf", "--delimiter=\t", "--with-nth=2.." }, {
        stdin = table.concat(rows, "\n") .. "\n",
        timeout = 86400,
    })
    assert(selected, err)
    if selected.code == 130 or selected.code == 1 then return end
    assert(selected.ok, selected.stderr)
    local id = tonumber(selected.stdout:match("^(%d+)\t"))
    return assert(targets[id], "fzf returned an unknown candidate")
end

local output = run({ "rex", "capture", "-s", origin.session, "-b", origin.block, "--trim" })
local target = choose(output)
if target then
    run({
        "rex", "split", "-s", origin.session, "-b", origin.block,
        "-c", origin.cwd, "--split=right", "--shell=none", "--",
        "nvim", "+" .. target.line, "--", target.path,
    })
end
