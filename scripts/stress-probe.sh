#!/bin/sh
# Usage: scripts/stress-probe.sh RUNS COMMAND [ARGS...]
# Runs COMMAND RUNS times while one busy loop per CPU keeps the machine
# loaded, like the full `make check`, and reports how many runs failed. Exits
# non-zero when any run failed. The busy loops' pids are exported in
# STRESS_PROBE_LOAD_PIDS and the loops are stopped on exit.
set -u

runs=$1
shift

pids=
trap 'kill $pids 2>/dev/null' EXIT INT TERM
for _ in $(seq "$(nproc)"); do
    sh -c 'while :; do :; done' &
    pids="$pids $!"
done
export STRESS_PROBE_LOAD_PIDS="$pids"

failed=0
for run in $(seq "$runs"); do
    if ! "$@" >/dev/null 2>&1; then
        failed=$((failed + 1))
        echo "stress-probe: run $run failed"
    fi
done

echo "stress-probe: $failed of $runs runs failed"
[ "$failed" -eq 0 ]
