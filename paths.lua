local word_char = "[^%s,;()<>]"

local function tokens(output)
    for _, mark in ipairs({ "、", "。", "「", "」", "『", "』", "（", "）" }) do
        output = output:gsub(mark, " ")
    end
    local result = {}
    local offset = 1
    while true do
        local start = output:find(word_char, offset)
        if not start then return result end
        local quote = output:sub(start, start)
        local first, last, path, suffix
        if quote == '"' or quote == "'" or quote == "`" then
            first, last, path, suffix = output:find(quote .. "([^" .. quote .. "\n]+)" .. quote .. "(" .. word_char .. "*)", start)
        end
        if first == start then
            result[#result + 1] = path .. suffix
            offset = last + 1
        elseif output:find("^%a[%w+.-]*://", start) then
            offset = output:find("[%s<>]", start) or #output + 1
        else
            local _, finish, word = output:find("(" .. word_char .. "+)", start)
            result[#result + 1] = word
            offset = finish + 1
        end
    end
end

local function parse(label, cwd)
    label = label:gsub("(:%d+):$", "%1")
    local path, suffix = label:match("^([^:]+)(.*)$")
    if not path then return end
    local line, column = suffix:match("^:(%d+):(%d+)$")
    line = line or suffix:match("^:(%d+)$")
    if suffix ~= "" and not line then return end
    if line then
        line = line:gsub("^0+", "")
        column = (column or "1"):gsub("^0+", "")
        if line == "" or column == "" then return end
    end
    if path:sub(1, 1) ~= "/" then path = cwd .. "/" .. path end
    path = path:gsub("/%./", "/"):gsub("/+", "/")
    return { label = label, path = path, line = line, column = column }
end

local function collect(output, cwd, existing_files)
    local words = tokens(output)
    local candidates, seen, paths, queued = {}, {}, {}, {}
    for i = #words, 1, -1 do
        local target = parse(words[i], cwd)
        if target then
            local path = target.path
            if not queued[path] then
                paths[#paths + 1] = path
                queued[path] = true
            end
            local key = path .. ":" .. (target.line or "") .. ":" .. (target.column or "")
            if not seen[key] then
                candidates[#candidates + 1] = target
                seen[key] = true
            end
        end
    end
    if #paths == 0 then return {} end
    local files = existing_files(paths)
    local result = {}
    for _, target in ipairs(candidates) do
        if files[target.path] then result[#result + 1] = target end
    end
    return result
end

return { collect = collect }
