#!/bin/sh
set -eu
case "$1" in basic|paths) ;; *) exit 1 ;; esac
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
    rmdir "$dir"
}
trap cleanup EXIT
seq 60 > "$dir/main.go"

start() {
    created=$(rex new "rex-open-test-$$" -c "$dir" --shell=none --json -- sh -c 'echo "$1"; exec sleep 180' sh "$1")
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
    rex do -s "$session" -b "$origin" tests/init.lua --action rex_open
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

check_selection() {
    launch
    until_ready picker_ready
    rex send -s "$session" -b "$popup" "$1"
    rex send-key -s "$session" -b "$popup" enter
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
