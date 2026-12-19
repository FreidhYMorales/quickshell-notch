#!/bin/sh
# Runs a command (the QML probe targets) away from the user's real shell
# state: on fresh runtime, state, config and cache directories, all removed
# when the command ends. Its exit code is the command's.
set -u

# Short paths on purpose: the linked Hyprland socket sits at
# <runtime>/hypr/<61-character signature>/.socket.sock, and a Unix socket path
# must stay under 108 bytes (a long $TMPDIR would break it).
base=$(mktemp -d /tmp/np-XXXXXX) || exit 1
trap 'rm -rf "$base"' EXIT INT TERM
mkdir -m 700 "$base/r" "$base/s" "$base/c" "$base/k"

# The session's sockets (Wayland, Hyprland, PipeWire, the bus, ...) stay
# reachable through links; the shell's own entries (its instances and its
# saved state) are left behind.
real=${XDG_RUNTIME_DIR:-}
if [ -n "$real" ] && [ -d "$real" ]; then
    # `.[!.]*` and `..?*` together match every hidden name but `.` and `..`.
    for entry in "$real"/* "$real"/.[!.]* "$real"/..?*; do
        [ -e "$entry" ] || continue
        case ${entry##*/} in
            quickshell | quickshell-notch) continue ;;
        esac
        ln -s "$entry" "$base/r/"
    done
fi

# A `qs` stand-in first on PATH: it refuses to start the shell on the real
# runtime, state, config or cache directory (also when a probe unsets them, since qs then
# falls back to the real ones) and names the probe; otherwise it runs the
# real qs. Directories are compared by what they resolve to (`realpath -m`
# follows links and `.`/`..` steps, and accepts a path that does not exist
# yet), so another spelling of a real directory is refused too.
resolve() { if [ -n "$1" ]; then realpath -m -- "$1"; fi; }
real_runtime=$(resolve "$real")
real_state=$(resolve "${XDG_STATE_HOME:-$HOME/.local/state}")
real_config=$(resolve "${XDG_CONFIG_HOME:-$HOME/.config}")
real_cache=$(resolve "${XDG_CACHE_HOME:-$HOME/.cache}")
real_qs=$(command -v qs || true)
mkdir "$base/bin"
cat >"$base/bin/qs" <<SHIM
#!/bin/sh
resolve() { if [ -n "\$1" ]; then realpath -m -- "\$1"; fi; }
if [ "\$(resolve "\${XDG_RUNTIME_DIR:-$real}")" = "$real_runtime" ]; then
    echo "isolate-probes: qs started on the real runtime directory: \$*" >&2
    exit 97
fi
if [ "\$(resolve "\${XDG_STATE_HOME:-\$HOME/.local/state}")" = "$real_state" ]; then
    echo "isolate-probes: qs started on the real state directory: \$*" >&2
    exit 97
fi
if [ "\$(resolve "\${XDG_CONFIG_HOME:-\$HOME/.config}")" = "$real_config" ]; then
    echo "isolate-probes: qs started on the real config directory: \$*" >&2
    exit 97
fi
if [ "\$(resolve "\${XDG_CACHE_HOME:-\$HOME/.cache}")" = "$real_cache" ]; then
    echo "isolate-probes: qs started on the real cache directory: \$*" >&2
    exit 97
fi
exec "$real_qs" "\$@"
SHIM
chmod 755 "$base/bin/qs"

PATH="$base/bin:$PATH" XDG_RUNTIME_DIR="$base/r" XDG_STATE_HOME="$base/s" \
    XDG_CONFIG_HOME="$base/c" XDG_CACHE_HOME="$base/k" "$@"
