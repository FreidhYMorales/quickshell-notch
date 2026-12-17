# Story 59: QML probes never touch the user's real shell state

## Story

59. As the maintainer, I want every QML probe to run with temporary runtime and state directories so that `make check` never reads or overwrites my real notification history, Do Not Disturb or caffeine. Requires: #56, #57, #58

## Acceptance criteria

- [ ] Given my real shell state (notification history, Do Not Disturb, caffeine, and the idle, theme, wallpaper and security choices), when `make check` runs, then none of those files is created, changed or deleted by the run.
- [ ] Given my real state is unusual (caffeine on, Do Not Disturb on, a saved history), when `make check` runs, then every probe gives the same result as with no state: no probe starts from my choices.
- [ ] Given a probe that starts the shell on the session's real runtime or state directory, when `make check` runs, then it fails and names that probe, so a new probe cannot reintroduce the leak.

## Plan

- One shared way for probes to build the shell's environment: a temporary runtime directory and a temporary state directory per probe run, removed afterwards.
- The sockets probes really need from the session (Wayland, Hyprland, PipeWire) stay reachable from the temporary runtime directory, by absolute path or a link; the session bus is already addressed by an absolute path.
- Every probe entry point that starts `qs` (smoke or not) uses that environment; probes that call `qs ipc` share the same temporary runtime directory with the shell they talk to.
- A guard test runs every probe entry point against a stand-in `qs` that fails when it sees the real runtime or state directory, like the existing crash-handler guard does.

## Out of scope

- The keyboard probes that fail intermittently (e.g. `launcher-typing`) and the hard-coded `/tmp/opencode` in `tests/sddmUpdate.test.mjs`: separate follow-ups.
- Changing what any probe asserts, or the shell's own code.
- Pure `.mjs` unit tests (`tests/*.test.mjs`), which never start the shell.

## Suggestions (your call)

- `tests/qml/run-notifs.mjs` (#56-#58) and the fixed `tests/qml/caffeine-ipc.mjs` already do this for 14 probes; `tests/qml/other-runners-safety.mjs` already runs every entry point against a fake `qs` to check `QS_DISABLE_CRASH_HANDLER`, so the guard can be one more check there.

## Size

normal
Risk: item 5 (the test harness every `make check` runs: moving the runtime directory can cut probes off Wayland, Hyprland or PipeWire and make them fail or pass for the wrong reason)

## Log

- L1 request: "/flow:story 59" (story added after #58: "si, agregalo", following the finding that 71 non-smoke probes run on the real XDG_RUNTIME_DIR / XDG_STATE_HOME).
- Assumption: "every QML probe" covers smoke probes too (smoke skips notifications, DND and caffeine, but other services still resolve the state directory), and the real state covered is everything under the shell's runtime and state directories.
- Evidence behind the story: during #58 the existing `caffeine-ipc` probe started from the user's real caffeine choice and its toggles wrote it; a later full run left caffeine and DND untouched, so no other writer was seen, but 71 non-smoke probes still read the real directories.
- Decision (user, at /flow:pair): isolate once at `make` level instead of editing the ~310 test files that launch `qs`. A wrapper runs the probe targets with a temporary runtime directory (linking the session's sockets except the shell's own `quickshell` and `quickshell-notch` entries) and a temporary state directory, plus a `qs` stand-in on PATH that refuses to start on the real directories and names the probe. Accepted trade-off: a probe run by hand with `node --test <file>` outside `make` is not isolated.
- Regression round: `make check` on 77ea32a failed `tests/qml/controlcenter-ipc.mjs` and `tests/qml/expanded-ipc.mjs` (`hyprctl monitors -j` exited 4: "Couldn't connect to /tmp/notch-probes-…/runtime/hypr/<sig>/.socket.sock"). Cause: the isolated Hyprland socket path (~112 bytes) exceeded the 108-byte Unix socket limit. Fix: `fix(tests): keep isolated socket paths under the Unix limit` (base `/tmp/np-XXXXXX`, dirs `r` and `s`); both probe files green inside the wrapper (3 of 3).
- Test list approved by the user (tests 1-4 automated, 5 gate evidence).
- Red → green pairs: 7094131 → f2281d6 (fresh runtime and state dirs, removed after), 4fbb1fa → fbe7b11 (session sockets linked, the shell's own entries left out), b5494c4 → 299f8ae (qs stand-in refuses the real dirs and names the probe; exit code propagates; cleanup does not follow links), 458ea69 → 77ea32a (`make qml-test` and `make smoke` run through the wrapper; old recipes are now `qml-probes` and `smoke-run`).
- Test command: `make check` passed on 96f4a19 (exit 0, "smoke: config loaded"). Earlier full runs stopped on: the pre-existing `/tmp/opencode` hardcode in the SDDM tests (dir recreated after a reboot cleared /tmp; out of scope), a timing flake in `recording-countdown-control.mjs` (passes 3/3 alone, wrapped and plain), and the socket-length regression fixed in 16c9c6c.
- Gate evidence (test 5): real caffeine on, DND on and one saved history entry. sha256 + mtime of every file under /run/user/1000/quickshell-notch and ~/.local/state/quickshell-notch before and after the green run: only notifs.json changed, and every added entry is a real `kitty | Claude Code` notification the live shell received during the run. ~/.local/state/quickshell absent before and after.
- Verifier (flow:verifier, read-only; refs and HEAD unchanged after the run): Verdict PASS, with 9 mutants all caught. Non-blocking: the guard compares paths as strings (a trailing slash or another spelling of the real dir would pass); XDG_CONFIG_HOME and Quickshell's cache path are not isolated (outside this story's state list); the hidden-entry link pattern and cleanup on INT/TERM have no test. The verifier did not rerun the full gate.
- Risk: item 5 (the test harness every `make check` runs: moving the runtime directory can cut probes off Wayland, Hyprland or PipeWire and make them fail or pass for the wrong reason)
