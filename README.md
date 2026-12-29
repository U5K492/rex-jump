# rex-jump

[日本語](README.ja.md) · [Security](SECURITY.md) · [MIT license](LICENSE)

<img src="assets/rex-jump.svg" width="72" height="72" alt="A jump arrow between lines of code">

Jump from a file reference in [Rex](https://www.superlogical.com/rex) to the exact line in your editor. Press **Ctrl+Q**, then **g** to search the current pane’s scrollback with [fzf](https://github.com/junegunn/fzf). Press **Enter** to open the selected file or **Esc** to cancel. Even a single match waits for confirmation.

![Example showing src/main.go:42 in fzf and the corresponding line in Neovim](media/preview.svg)

## Set up on macOS

Use a local Rex session with fzf and one of the editors below. Rex runs the Lua code. File checks use the Bash that ships with macOS.

1. Download the repository as a ZIP and extract it to a stable location. Keep the four Lua files together. Review them before loading them into Rex.
2. Add the following to `~/.config/rex/init.lua`. Replace `/absolute/path/to/rex-jump` with the directory containing `rex-jump.lua`. Change the key sequence if it conflicts with an existing binding.

```lua
package.path = [[/absolute/path/to/rex-jump/?.lua;]] .. package.path
require("rex-jump").setup({
  key = "ctrl+q>g",
  editor = "nvim",
})
```

3. Run `rex config check && rex config reload`.
4. In a Rex pane, change to the extracted directory and run `echo README.md:3:2`. Press **Ctrl+Q**, release both keys, then press **g**. Select `README.md:3:2` and press **Enter** to jump to line 3, column 2.

## Choose an editor

| `editor` | Where the file opens |
| --- | --- |
| `nvim` (default) | Neovim in a new pane on the right |
| `vim` | Vim in a new pane on the right |
| `code` | VS Code via its CLI, without adding a Rex pane |

The Rex server looks up executables independently of your interactive shell. Use `nvim` even if you alias `vim` to Neovim. If Rex cannot find fzf or the editor, add `search_path = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin",` inside `setup` and repeat step 3. This overrides PATH only for those two lookups. To check the binding, run `rex keymap | grep rex_jump`.

## What appears in the picker

- Existing files such as `README.md`, `src/main.go:42`, `src/main.go:42:3` and `"docs/my guide.md":8`. Quote paths containing spaces. Lines and columns start at 1. Vim and Neovim count columns in bytes.
- Absolute paths and paths relative to the pane’s working directory when you invoke the shortcut. Old output may refer to a different directory. Check the selected path before opening it.
- The most recent occurrence of each location, newest first before filtering. Different lines in the same file remain separate.

The picker ignores `FZF_DEFAULT_OPTS` and `FZF_DEFAULT_OPTS_FILE` so personal settings cannot auto-select an entry. The plugin reads pane output on demand and checks paths locally, including paths outside the project. See the [threat model](docs/THREAT_MODEL.md) for details.

## Update or remove

To update, review the new source, replace the four Lua files together and repeat step 3. To remove, delete the configuration block, check and reload the config, then remove the extracted copy.

## Development

Run `luajit tests/paths.lua` from the repository root for the parser tests. On macOS, run `sh tests/open.sh all` with Rex, fzf, jq, Neovim and Vim installed. The suite creates temporary Rex sessions and tests VS Code arguments with a stand-in CLI. See the [release checklist](docs/RELEASING.md) for the manual checks.
