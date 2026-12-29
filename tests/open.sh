#!/bin/sh
set -eu
[ "$1" = basic ]
cd "$(dirname "$0")/.."
dir=$(mktemp -d)
dir=$(cd "$dir" && pwd -P)
session=
cleanup() {
    if [ -n "$session" ]; then rex session kill "$session"; fi
    rm -f "$dir/main.go" "$dir/position"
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
    [ "$(rex capture -s "$session" -b "$origin" --trim)" = "$1" ]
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
