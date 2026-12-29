local editors = require("editors")
local source = debug.getinfo(1, "S").source
local picker = source:gsub("^@", ""):gsub("rex%-jump%.lua$", "pick.lua")

local function open(ctx, options)
    local editor = editors.resolve(options.editor, options.search_path)
    local process = rex.block.call("com.superlogical.terminal", "process", { block_id = ctx.block_id })
    local cwd = process.foreground.cwd
    return rex.call("session.new_layer", {
        session_id = ctx.session_id,
        window_id = ctx.window_id,
        bounds = { 0.1, 0.2, 0.8, 0.6 },
        focus = true,
        layout = rex.layout.block({
            flavor = "com.superlogical.terminal.shell",
            options = {
                cwd = cwd,
                command = { "rex", "do", "-s", ctx.session_id, "-b", ctx.block_id, picker,
                    "editor=" .. editor.name, "executable=" .. editor.executable, "fzf=" .. editor.fzf,
                    "session=" .. ctx.session_id, "block=" .. ctx.block_id, "cwd=" .. cwd },
            },
        }),
    })
end

local function setup(options)
    rex.action({ name = "rex_jump", title = "Jump to file", run = function(ctx) return open(ctx, options) end })
    rex.bind(options.key, "rex_jump")
end

return { setup = setup }
