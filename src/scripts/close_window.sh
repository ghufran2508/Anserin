#!/usr/bin/env bash
# Quit the app whose window was just closed. Started by the window-close hook in
# config/terminal/desktop-profile.lua when the close key or a Stage Dock card closed a window
# (src/scripts/close_window.sh is only called after the window is really gone).
#
# Usage: close_window.sh PID [--verbose]
#   PID   process that owned the closed window
#
# A window close alone leaves tray/background apps (Discord, Brave with background apps) running
# with no window. This waits a moment so apps that quit by themselves (the normal case) finish
# first, then quits the app only while it is still alive and has no other window.

set -u

verbose=false
pid=""
for arg in "$@"; do
    case "$arg" in
        --verbose|-v) verbose=true ;;
        *)            [ -n "$arg" ] && pid="$arg" ;;
    esac
done

log() { [ "$verbose" = true ] && printf 'close_window: %s\n' "$*"; return 0; }
have() { command -v "$1" >/dev/null 2>&1; }

case "$pid" in ''|*[!0-9]*) log "no pid"; exit 0 ;; esac
[ "$pid" -gt 1 ] || { log "refusing pid $pid"; exit 0; }

# Never signal the compositor, the shell, its daemon or init - whatever was passed in.
pgrep -x Hyprland 2>/dev/null | grep -qx "$pid" && { log "refusing Hyprland"; exit 0; }
grep -qa 'quickshell' "/proc/$pid/cmdline" 2>/dev/null && { log "refusing quickshell"; exit 0; }
grep -qa 'anserind' "/proc/$pid/cmdline" 2>/dev/null && { log "refusing anserind"; exit 0; }

# "state" field of /proc/<pid>/stat, safe when the command name contains spaces
proc_state() { sed -e 's/^[^)]*) //' "/proc/$1/stat" 2>/dev/null | cut -d' ' -f1; }

# a pid counts as alive only while it exists and is not a zombie waiting to be reaped
alive() {
    kill -0 "$1" 2>/dev/null || return 1
    [ "$(proc_state "$1")" != "Z" ]
}

# Give apps that quit on their own with their window (the normal case) time to finish.
sleep 1.5
if ! alive "$pid"; then
    log "app exited on its own"
    exit 0
fi

have hyprctl && have jq || { log "no hyprctl/jq, cannot check other windows"; exit 0; }

# Still another window from the same app (Brave, kitty, ...): only the last one quits the app.
if hyprctl clients -j 2>/dev/null | jq -e --argjson p "$pid" 'any(.[]; (.pid // 0) == $p)' >/dev/null 2>&1; then
    log "app still has another window, keeping it"
    exit 0
fi

# Flatpak apps are quit through their sandbox scope, which stops the whole instance cleanly.
# The instance id from the cgroup keeps it exact when the same app runs twice.
app_id=""
instance=""
cgroup="$(cat "/proc/$pid/cgroup" 2>/dev/null || true)"
if [[ $cgroup =~ app-flatpak-([A-Za-z0-9._-]+)-([0-9]+)\.scope ]]; then
    app_id="${BASH_REMATCH[1]}"
    instance="${BASH_REMATCH[2]}"
fi

if [ -n "$app_id" ] && have flatpak; then
    log "flatpak kill ${instance:-$app_id}"
    if [ -n "$instance" ]; then
        flatpak kill "$instance" >/dev/null 2>&1 || flatpak kill "$app_id" >/dev/null 2>&1
    else
        flatpak kill "$app_id" >/dev/null 2>&1
    fi
else
    log "SIGTERM $pid"
    kill -TERM "$pid" 2>/dev/null
fi

# A polite signal should be enough; force it if the app ignores 3 s of it.
for _ in $(seq 1 30); do
    alive "$pid" || { log "app quit"; exit 0; }
    sleep 0.1
done
log "SIGKILL $pid"
kill -KILL "$pid" 2>/dev/null
exit 0
