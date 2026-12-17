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

XDG_RUNTIME_DIR="$base/runtime" XDG_STATE_HOME="$base/state" "$@"
