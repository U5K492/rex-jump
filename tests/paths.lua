package.path = package.path:gsub("/tests/", "/")
local paths = require("paths")

local files = {
    ["/project/src/main.go"] = true,
    ["/project/docs/design.md"] = true,
    ["/project/a b.txt"] = true,
    ["/project/-file"] = true,
    ["/other/main.go"] = true,
}

local function check(text, expected)
    local targets = paths.collect(text, "/project", function() return files end)
    local labels = {}
    for i, target in ipairs(targets) do labels[i] = target.label end
    local actual = table.concat(labels, "|")
    assert(actual == expected, text .. " => " .. actual .. " expected " .. expected)
    return targets
end

local targets = check("src/main.go:42 docs/design.md:8 src/main.go:9\n/project/src/main.go:42",
    "/project/src/main.go:42|src/main.go:9|docs/design.md:8")
assert(targets[2].path == "/project/src/main.go")
check("「src/main.go:3:1」、src/main.go:3:2。", "src/main.go:3:2|src/main.go:3:1")
check([["a b.txt":12 'a b.txt:4:5' -file]], "-file|a b.txt:4:5|a b.txt:12")
check("https://host/src/main.go:42 file:///other/main.go missing.go:5", "")
check("src/main.go:0 src/main.go:-1 src/main.go:abc src/main.go:3:0 src/main.go:3:2x", "")
check(string.rep(" ", 150) .. "src/main.go:42 /other/main.go", "/other/main.go|src/main.go:42")
check("./src/main.go:3 src/main.go:3", "src/main.go:3")
check("src/main.go:42:1 src/main.go:042", "src/main.go:042")
check("src/main.go:42 src/main.go:042:01", "src/main.go:042:01")
check("https://host/a,src/main.go https://host/b;/other/main.go", "")
check("src/main.go:42:4: error docs/design.md:8: warning", "docs/design.md:8|src/main.go:42:4")
check([["src/main.go":3x "a b.txt":2:3x]], "")

local words = { "src/main.go:1", "src/main.go:2", "docs/design.md" }
for i = 1, 2000 do words[#words + 1] = "missing" .. i end
local batches = 0
local found = paths.collect(table.concat(words, " "), "/project", function(batch)
    batches = batches + 1
    assert(#batch == 2002)
    return files
end)
assert(batches == 1 and #found == 3)
