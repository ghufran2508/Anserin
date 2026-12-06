#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/../../../scripts/caching.sh"

COMPOSITOR="$1"
WATCH_PID=""
cleanup() {
    trap - EXIT INT TERM HUP
    local file
    if [ -n "$WATCH_PID" ]; then
        file="$QS_RUN_DIR/kb-job-$WATCH_PID.pid"
        mo_pid_write "$file" "$WATCH_PID" && mo_stop_tree "$file"
        rm -f -- "$file" "$file.start" "$file".child-*
    fi
    exit 0
}
trap cleanup EXIT INT TERM HUP

case "$COMPOSITOR" in
    niri)
        ( niri msg -j event-stream 2>/dev/null | jq --unbuffered -c 'select(has("KeyboardLayoutSwitched"))' | head -n 1 >/dev/null ) &
        ;;
    sway)
        ( swaymsg -t subscribe -m '["input"]' 2>/dev/null | jq --unbuffered -c 'select(.change == "xkb_layout" or .change == "xkb_keymap")' | head -n 1 >/dev/null ) &
        ;;
    *)
        if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
            ( LC_ALL=C socat -U - "UNIX-CONNECT:$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock" 2>/dev/null | grep --line-buffered -m 1 "activelayout>>" >/dev/null ) &
        else
            sleep 10 &
        fi
        ;;
esac

WATCH_PID=$!
wait "$WATCH_PID" 2>/dev/null || true
sleep 0.05
