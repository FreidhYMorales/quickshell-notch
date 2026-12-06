# Story 58: Caffeine survives a shell restart

## Story

58. As a user, I want caffeine to stay on when the shell restarts or crashes, and to reset only when the machine reboots, so that my screen does not lock in the middle of what I am watching. Requires: #19

## Acceptance criteria

- [ ] Given caffeine is on, when the shell restarts or crashes and comes back, then caffeine is still on: the tile shows it on and the screen does not dim, lock or suspend while idle.
- [ ] Given caffeine was turned on or off from the tile or the keybind, when the shell comes back, then it shows the last choice; after a reboot it starts off.
- [ ] Given the saved choice is missing or unreadable, when the shell starts, then caffeine starts off and toggling it works as before.

## Plan

- The caffeine service reads the saved choice at startup and writes it each time it changes.
- The choice lives in the user's runtime directory (cleared on reboot), next to the notification history (#56); it holds only on/off.
- The idle inhibitor already follows the caffeine flag, so a restored "on" keeps the screen awake with no other change.
- Smoke runs neither read nor write it; the probe runner already points the runtime directory at a temporary one.
- Pure logic turns the saved text into on/off, treating anything unexpected as off; QML probes pin the restore and the save.

## Out of scope

- Keeping caffeine across reboots (the backlog line asks for a reset on reboot).
- Timed caffeine (on for N minutes) or changing the idle chain and its timeouts.
- Do Not Disturb (#57, done) and the notification history (#56, done).

## Suggestions (your call)

- #57 added `parseDnd` for the same `{"key": true|false}` shape; a shared reader is possible, but only if it stays as small as two separate ones.

## Size

small
Risk: none

## Log

- L1 request: "si, vamos con la 58"
- Decision (from the persistence research agreed before #56): caffeine uses the runtime directory, so it resets on reboot.
- Assumption: "the last choice" covers every entry point (tile and the `caffeine toggle|on|off` IPC keybind).
- Stop (rule 3), `make check` on 555ba2c: exit 2. `tests/qml/caffeine-ipc.mjs` (existing) failed with states `['caffeine: true', ...]` instead of starting `false`: it runs the shell without smoke mode on the session's real `XDG_RUNTIME_DIR`, so it now reads the user's real caffeine choice (on at the time) and its two toggles write that file. Fixing it means changing an existing test (give it a temporary runtime directory, shared with its `qs ipc call`); waiting for the user's approval.
- Regression round: f7229e4 `fix(caffeine): give the IPC probe its own runtime directory` (user-approved test change; assertion unchanged) turns `tests/qml/caffeine-ipc.mjs` green with the user's real caffeine on, and the real caffeine file's mtime stayed the same across the run.
- Test list approved by the user (tests 1-5 automated, 6 manual).
- Red → green pairs: e4d1bfb → 12fffbf (parseCaffeine), c7b2f91 → b832442 (start with the saved choice; first attempt broke the services module by missing `import QtQuick`, caught by caffeine-ipc), 0320f09 → e3ee212 (save on change, both ways), e782658 → 8a35067 (smoke guards: red with no guards showed `true`; with only the read guard it still wrote `{"caffeine":true}`; green with both).
- Characterization: 555ba2c (missing or garbage choice starts off, toggling saves `{"caffeine":true}`) passed on the existing code; no red evidence claimed.
- Test command: `make check` passed on f7229e4 (exit 0, "smoke: config loaded"). A second run on the same HEAD failed only `tests/qml/launcher-typing.mjs` (exclusive-keyboard probe, pre-existing flake); rerun alone it passed 3 of 3.
- Real state check across that second run: caffeine.json and dnd.json unchanged; notifs.json grew from real kitty notifications received by the live shell (12 kitty entries, none matching any test fixture; the only posting probe runs in a private runtime directory).
- Finding (out of scope, suggested follow-up): 71 non-smoke probes still run on the session's real XDG_RUNTIME_DIR / XDG_STATE_HOME; since #56-#58 any of them that creates Notifs or Caffeine reads the real files at start. None was seen writing them.
- Manual (test 6): the user restarted the live shell with caffeine on; the tile stayed on and the screen did not lock while idle. Confirmed by the user.
- Risk: none
