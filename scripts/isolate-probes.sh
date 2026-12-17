#!/bin/sh
# Runs a command (the QML probe targets) away from the user's real shell
# state: on a fresh runtime directory and a fresh state directory, both
# removed when the command ends. Its exit code is the command's.
set -u

base=$(mktemp -d "${TMPDIR:-/tmp}/notch-probes-XXXXXX") || exit 1
trap 'rm -rf "$base"' EXIT INT TERM
mkdir -m 700 "$base/runtime" "$base/state"

# The session's sockets (Wayland, Hyprland, PipeWire, the bus, ...) stay
# reachable through links; the shell's own entries (its instances and its
# saved state) are left behind.
real=${XDG_RUNTIME_DIR:-}
if [ -n "$real" ] && [ -d "$real" ]; then
    for entry in "$real"/* "$real"/.[!.]*; do
        [ -e "$entry" ] || continue
        case ${entry##*/} in
            quickshell | quickshell-notch) continue ;;
        esac
        ln -s "$entry" "$base/runtime/"
    done
fi

# A `qs` stand-in first on PATH: it refuses to start the shell on the real
# runtime or state directory (also when a probe unsets them, since qs then
# falls back to the real ones) and names the probe; otherwise it runs the
# real qs.
real_state=${XDG_STATE_HOME:-$HOME/.local/state}
real_qs=$(command -v qs || true)
mkdir "$base/bin"
cat >"$base/bin/qs" <<SHIM
#!/bin/sh
if [ "\${XDG_RUNTIME_DIR:-$real}" = "$real" ]; then
    echo "isolate-probes: qs started on the real runtime directory: \$*" >&2
    exit 97
fi
if [ "\${XDG_STATE_HOME:-\$HOME/.local/state}" = "$real_state" ]; then
    echo "isolate-probes: qs started on the real state directory: \$*" >&2
    exit 97
fi
exec "$real_qs" "\$@"
SHIM
chmod 755 "$base/bin/qs"

PATH="$base/bin:$PATH" XDG_RUNTIME_DIR="$base/runtime" XDG_STATE_HOME="$base/state" "$@"
