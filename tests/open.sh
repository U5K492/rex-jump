#!/bin/sh
set -eu
case "$1" in
    all) sh "$0" basic; sh "$0" paths; sh "$0" editors; exit ;;
    basic|paths|editors) ;;
    *) exit 1 ;;
esac
cd "$(dirname "$0")/.."
dir=$(mktemp -d)
dir=$(cd "$dir" && pwd -P)
suite=$1
session=
cleanup() {
    if [ -n "$session" ]; then rex session kill "$session"; fi
    rm -f "$dir/main.go" "$dir/position"
    if [ "$suite" = paths ]; then
        rm -f "$dir/relative.txt" "$dir/absolute.txt" "$dir/src/main.go" "$dir/docs/design.md"
        rmdir "$dir/src" "$dir/docs"
    fi
    if [ "$suite" = editors ]; then
        rm -f "$dir/nvim" "$dir/vim" "$dir/code" "$dir/fzf" "$dir/args" "$dir/init.lua" "$dir/$file"
    fi
    rmdir "$dir"
}
trap cleanup EXIT
seq 60 > "$dir/main.go"

start() {
    created=$(rex new "rex-jump-test-$$" -c "$dir" --shell=none --json -- sh -c 'echo "$1"; exec sleep 180' sh "$1")
    session=$(echo "$created" | jq -er .session_id)
    origin=$(echo "$created" | jq -er '.initial_windows[0].block_ids[0]')
    until_ready conversation "$1"
}

until_ready() {
    for attempt in $(seq 1 50); do
        if "$@"; then return; fi
        sleep 0.1
    done
    echo "時間切れ $*" >&2
    rex session inspect "$session" --json >&2
    exit 1
}

conversation() {
    [ "$(rex capture -s "$session" -b "$origin" --trim --unwrap)" = "$1" ]
}

launch() {
    rex do -s "$session" -b "$origin" tests/init.lua --action rex_jump
}

window() {
    rex session inspect "$session" --json | jq -er --arg origin "$origin" ".windows[0] | $1"
}

unchanged() {
    window '(.layers | length) == 1 and (.layers[0].blocks | length) == 1 and .focused_block_id == $origin' >/dev/null && conversation "$1"
}

picker_ready() {
    popup=$(window 'select((.layers | length) == 2) | .focused_block_id') &&
        [ "$popup" != "$origin" ] &&
        rex capture -s "$session" -b "$popup" --trim | grep -q 'main.go:42'
}

editor_ready() {
    editor=$(window 'select((.layers | length) == 1) | .layers[0].layout.split | select(.direction == "horizontal" and .before.block_id == $origin) | .after.block_id')
}

select_file() {
    until_ready picker_ready
    rex send -s "$session" -b "$popup" "$1"
    rex send-key -s "$session" -b "$popup" enter
}

check_selection() {
    if [ "$suite" = editors ]; then configured vim; else launch; fi
    select_file "$1"
    until_ready editor_ready
    rex send -s "$session" -b "$editor" ':call writefile([expand("%:p"),string(line(".")),string(col("."))],"position")'
    rex send-key -s "$session" -b "$editor" enter
    until_ready test -s "$dir/position"
    printf '%s\n' "$2" "$3" "$4" | diff - "$dir/position"
    rm "$dir/position"
    rex block close -s "$session" "$editor"
    until_ready unchanged "$text"
}

paths() {
    mkdir "$dir/src" "$dir/docs"
    awk 'BEGIN {for(i=1;i<=60;i++) print "source line",i}' > "$dir/src/main.go"
    seq 20 > "$dir/docs/design.md"
    padding=$(printf '%0256d' 0 | tr 0 "/")
    touch "$dir/relative.txt" "$dir/absolute.txt"
    text="relative.txt $dir/absolute.txt
src/main.go:42:4
docs${padding}design.md:8 src/main.go:9
src/main.go:042:010: error missing.go:5 https://example.org/main.go:42"
    start "$text"
    rex do -s "$session" -b "$origin" tests/paths.lua
    check_selection design "$dir/docs/design.md" 8 1
    check_selection relative "$dir/relative.txt" 1 1
    check_selection absolute "$dir/absolute.txt" 1 1
    check_selection main "$dir/src/main.go" 42 10
    launch
    until_ready picker_ready
    rm "$dir/src/main.go"
    rex send-key -s "$session" -b "$popup" enter
    until_ready unchanged "$text"
    seq 60 > "$dir/src/main.go"
    rex split -s "$session" -b "$origin" --split=right --shell=none -- sleep 60
    launch
    until_ready picker_ready
    rex block close -s "$session" "$origin"
    rex send-key -s "$session" -b "$popup" enter
    until_ready only_sibling
}

only_sibling() {
    window '(.layers | length) == 1 and (.layers[0].blocks | length) == 1 and .focused_block_id != $origin' >/dev/null
}

configured() {
    cat > "$dir/init.lua" <<EOF
package.path = [[$PWD/?.lua;]] .. package.path
require("rex-jump").setup({ key = "ctrl+q>g", editor = "$1", search_path = ${search_path:-nil} })
EOF
    PATH="${test_path:-$dir}" "$rex_bin" do -s "$session" -b "$origin" "$dir/init.lua" --action rex_jump
}

check_editor() {
    name=$1
    query=$2
    shift 2
    configured "$name"
    select_file "$query"
    until_ready test -s "$dir/args"
    printf '%s\n' "$name" "$@" | diff - "$dir/args"
    if [ "$name" != code ]; then
        until_ready editor_ready
        rex block close -s "$session" "$editor"
    fi
    until_ready unchanged "$text"
    rm "$dir/args"
}

reject() {
    if message=$(configured "$1" 2>&1); then exit 1; fi
    echo "$message" | grep -F "$2"
    unchanged "$text"
    test ! -e "$dir/args"
}

editors() {
    rex_bin=$(command -v rex)
    file='-a b;$(echo hi) &.txt'
    touch "$dir/$file"
    text="main.go:42:2 \"$file\""
    start "$text"
    for name in vim code nvim; do
        cat > "$dir/$name" <<'EOF'
#!/bin/sh
printf '%s\n' "${0##*/}" "$@" > "${0%/*}/args"
if [ "${0##*/}" != code ]; then exec /bin/sleep 60; fi
EOF
        chmod +x "$dir/$name"
    done
    ln -s "$(command -v fzf)" "$dir/fzf"
    search_path="[[${dir}]]" test_path=/usr/bin:/bin check_editor nvim main '+call cursor(42,2)' -- "$dir/main.go"
    check_editor vim main '+call cursor(42,2)' -- "$dir/main.go"
    check_editor code main --goto "$dir/main.go:42:2"
    check_editor nvim txt -- "$dir/$file"
    check_editor code txt "$dir/$file"
    rm "$dir/vim"
    ln -s "$(command -v vim)" "$dir/vim"
    check_selection main "$dir/main.go" 42 2
    reject invalid editor
    rm "$dir/code"
    reject code code
    rm "$dir/fzf"
    reject vim fzf
}

if [ "$suite" = editors ]; then
    editors
    exit
fi

if [ "$suite" = paths ]; then
    paths
    exit
fi

start main.go:42
launch
until_ready picker_ready
rex send-key -s "$session" -b "$popup" escape
until_ready unchanged main.go:42
launch
until_ready picker_ready
sleep 31
rex send-key -s "$session" -b "$popup" enter
until_ready editor_ready
rex send -s "$session" -b "$editor" ':call writefile([expand("%:p"),string(line(".")),string(has("nvim"))],"position")'
rex send-key -s "$session" -b "$editor" enter
until_ready test -s "$dir/position"
printf '%s\n42\n1\n' "$dir/main.go" | diff - "$dir/position"
rex session kill "$session"
session=
start empty
launch
until_ready unchanged empty
