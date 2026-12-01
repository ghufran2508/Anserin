#!/usr/bin/env bash
# Manage the optional Duck space lock-screen media pack (~16 MB) stored outside the Git repo
# under ~/.local/state/anserin/lock/duckspace/.
#
# Commands:
#   status   -> prints "READY <bytes>" or "MISSING"
#   install  -> downloads (or streams local dev/releases pack for UX testing), verifies SHA-256, extracts atomically
#   remove   -> removes only the owned duckspace media directory
set -euo pipefail

PACK_VERSION="1"
PACK_NAME="duckspace-media-v1.tar.gz"
PACK_SHA256="7d22e3a173d082350e6c3d4fea3e68fb193fa540f146d575693e5a8992915835"
PACK_URL="${ANSERIN_DUCKSPACE_URL:-https://github.com/lukpednoi/Anserin/releases/download/media-duckspace-v1/${PACK_NAME}}"

SCRIPT_DIR="$(cd "$(dirname "$(realpath "${BASH_SOURCE[0]}")")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
LOCAL_PACK="$REPO_ROOT/dev/releases/${PACK_NAME}"

STATE_BASE="${QS_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/anserin}"
LOCK_STATE="${STATE_BASE}/lock"
DEST_DIR="${LOCK_STATE}/duckspace"
REQUIRED=(manifest.json intro.mp4 loop.mp4 sfx_loop.wav music_space_lofi.wav sfx_title.wav sfx_dive.wav)

check_ready() {
    [[ -d "$DEST_DIR" ]] || return 1
    for f in "${REQUIRED[@]}"; do
        [[ -s "$DEST_DIR/$f" ]] || return 1
    done
    grep -q "\"version\":${PACK_VERSION}" "$DEST_DIR/manifest.json" 2>/dev/null || return 1
    return 0
}

cmd_status() {
    if check_ready; then
        local bytes
        bytes="$(du -sb "$DEST_DIR" 2>/dev/null | awk '{print $1}')"
        printf 'READY %s\n' "${bytes:-0}"
    else
        printf 'MISSING\n'
    fi
}

cmd_remove() {
    if [[ -n "$DEST_DIR" && "$DEST_DIR" == "${LOCK_STATE}/duckspace" && "$DEST_DIR" == */lock/duckspace && -d "$DEST_DIR" ]]; then
        rm -rf "$DEST_DIR"
    fi
    printf 'REMOVED\n'
}

cmd_install() {
    mkdir -p "$LOCK_STATE"
    local tmp_dir
    tmp_dir="$(mktemp -d "${LOCK_STATE}/.duckspace-dl.XXXXXX")"
    trap 'rm -rf "${tmp_dir:-}"' EXIT INT TERM
    local archive="$tmp_dir/${PACK_NAME}"

    if [[ -f "$LOCAL_PACK" ]]; then
        # Dev/local UX simulation: stream the real built tarball at ~4.5 MB/s so the UI exercises the full download UX
        python3 -u - "$LOCAL_PACK" "$archive" <<'PY'
import os, sys, time
src, dst = sys.argv[1], sys.argv[2]
total = os.path.getsize(src)
total_mb = total / (1024 * 1024)
print(f"PHASE downloading {total_mb:.1f}", flush=True)
rate = 28.0 * 1024 * 1024  # ~3.6 s realistic download feel
chunk_sz = 524288
done = 0
t0 = time.monotonic()
with open(src, "rb") as fin, open(dst, "wb") as fout:
    while True:
        buf = fin.read(chunk_sz)
        if not buf:
            break
        fout.write(buf)
        done += len(buf)
        elapsed = max(0.001, time.monotonic() - t0)
        target = done / rate
        if target > elapsed:
            time.sleep(target - elapsed)
            elapsed = time.monotonic() - t0
        pct = min(100, int(done * 100 / max(1, total)))
        speed = (done / (1024 * 1024)) / max(0.05, elapsed)
        print(f"PROGRESS {pct} {done / (1024 * 1024):.1f} {total_mb:.1f} {speed:.1f}", flush=True)
PY
    else
        if ! command -v curl >/dev/null 2>&1; then
            printf 'ERROR curl is required to download Duck space media\n'
            exit 1
        fi
        python3 -u - "$PACK_URL" "$archive" <<'PY'
import os, subprocess, sys, time
url, dst = sys.argv[1], sys.argv[2]
# Probe content-length if available
total = 0
try:
    hdr = subprocess.check_output(["curl", "-fsSIL", "--max-time", "15", url], stderr=subprocess.DEVNULL, text=True)
    for line in hdr.splitlines():
        if line.lower().startswith("content-length:"):
            total = int(line.split(":", 1)[1].strip())
except Exception:
    total = 0
est_total = total if total > 0 else int(102.0 * 1024 * 1024)
total_mb = est_total / (1024 * 1024)
print(f"PHASE downloading {total_mb:.1f}", flush=True)
proc = subprocess.Popen(
    ["curl", "-fSL", "--connect-timeout", "15", "--retry", "2", "-o", dst, url],
    stdout=subprocess.DEVNULL,
    stderr=subprocess.PIPE,
    text=True,
)
t0 = time.monotonic()
while proc.poll() is None:
    done = os.path.getsize(dst) if os.path.exists(dst) else 0
    elapsed = max(0.05, time.monotonic() - t0)
    pct = min(99, int(done * 100 / max(1, est_total)))
    speed = (done / (1024 * 1024)) / elapsed
    print(f"PROGRESS {pct} {done / (1024 * 1024):.1f} {total_mb:.1f} {speed:.1f}", flush=True)
    time.sleep(0.12)
if proc.returncode != 0:
    err = (proc.stderr.read() or "").strip().splitlines()
    msg = err[-1] if err else f"Download failed (exit {proc.returncode})"
    print(f"ERROR {msg}", flush=True)
    sys.exit(1)
final_sz = os.path.getsize(dst) if os.path.exists(dst) else est_total
final_mb = final_sz / (1024 * 1024)
speed = final_mb / max(0.05, time.monotonic() - t0)
print(f"PROGRESS 100 {final_mb:.1f} {final_mb:.1f} {speed:.1f}", flush=True)
PY
    fi

    printf 'PHASE verifying\n'
    local got_sha
    got_sha="$(sha256sum "$archive" | awk '{print $1}')"
    if [[ "$got_sha" != "$PACK_SHA256" ]]; then
        printf 'ERROR Checksum mismatch (corrupted download)\n'
        exit 1
    fi

    printf 'PHASE extracting\n'
    local extract_dir="$tmp_dir/unpacked"
    mkdir -p "$extract_dir"
    tar -xzf "$archive" -C "$extract_dir"

    for f in "${REQUIRED[@]}"; do
        if [[ ! -s "$extract_dir/$f" ]]; then
            printf 'ERROR Incomplete media pack (missing %s)\n' "$f"
            exit 1
        fi
    done

    local backup_dir=""
    if [[ -d "$DEST_DIR" ]]; then
        backup_dir="${LOCK_STATE}/.duckspace-old.$$"
        mv "$DEST_DIR" "$backup_dir"
    fi
    if mv "$extract_dir" "$DEST_DIR"; then
        [[ -n "$backup_dir" ]] && rm -rf "$backup_dir"
    else
        [[ -n "$backup_dir" ]] && mv "$backup_dir" "$DEST_DIR" || true
        printf 'ERROR Failed to install media files\n'
        exit 1
    fi

    local bytes
    bytes="$(du -sb "$DEST_DIR" 2>/dev/null | awk '{print $1}')"
    printf 'DONE %s\n' "${bytes:-0}"
}

case "${1:-status}" in
    status)  cmd_status ;;
    install) cmd_install ;;
    remove)  cmd_remove ;;
    *)       printf 'Usage: %s status|install|remove\n' "$0" >&2; exit 2 ;;
esac
