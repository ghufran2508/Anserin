#!/usr/bin/env bash
# Starts the Agents panel's Antigravity session (the agy CLI) inside the panel's terminal.
#   launch.sh [--conversation <id>] [other agy args...]
# ANSERIN_AGY_RUN tells the panel's agy hook (hook.sh) that this session reports to the panel: events.jsonl here.
set -u
RUN="${ANSERIN_AGY_RUN:-${XDG_RUNTIME_DIR:-/run/user/$UID}/anserin/antigravity}"
mkdir -p "$RUN"
chmod 700 "$RUN"
: > "$RUN/events.jsonl"
echo $$ > "$RUN/agy.pid"                   # terminal.py's, which passes a stop on to agy
export ANSERIN_AGY_RUN="$RUN"
AGY="$(command -v agy || echo "$HOME/.local/bin/agy")"
# through terminal.py, which leaves out the codes the panel's terminal would print as text
command -v python3 >/dev/null && exec python3 -I -S "$(dirname "$(realpath "$0")")/terminal.py" "$AGY" "$@"
exec "$AGY" "$@"
