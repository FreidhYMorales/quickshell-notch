# Story 76: The control center keyboard probe is stable

## Story

76. As a developer, I want the control center keyboard probe (tests/qml/controlcenter-keyboard.mjs) to pass again so that `make check` is green; it fails on main (22d4149) since at least 2026-12-19, expecting "Tab focus, Space activation and Escape close".

## Acceptance criteria

- [ ] Given the current control center, when the keyboard probe runs many times in a row, alone and under the CPU load of `scripts/stress-probe.sh`, then it passes every time.
- [ ] Given the behaviour it guards is broken (Tab or Shift+Tab not moving focus, Space not toggling a tile, Escape not going back or not closing), when the probe runs, then it still fails.
- [ ] Given the probe fails, when its output is read, then it states which check failed.

## Plan

- Find why some runs end with the probe's shell exiting with status 0 and no output at all: neither the success line nor a failed check.
- Make the probe wait for each event it checks instead of racing it, and make every failing path print its reason.
- Show stability with repeated runs alone and under the stress script, and guarding power by breaking each behaviour on purpose.

## Out of scope

- Control center code changes, unless the probe exposes a real keyboard bug, which becomes its own story.
- Other probes; new flaky ones go to a new story.

## Suggestions (your call)

- Evidence: 10 runs alone on main, 6 passed and 4 failed. Every failure had status 0 and only the launch lines, no "FAIL!" line; failing runs took about 2.3 s against about 1.2 s for passing ones. One guess, to be checked first: the probe's shell quits on its own once its only window closes (the last Escape closes the control center) before the success line is printed, or a QtTest failure is not printed under `qs`.

## Size

normal
Risk: item 5 (the test harness every `make check` runs: loosening a check can hide the regression it guards)

## Log

- L1 request: /flow:story 76
- L2 2026-12-19: owner approved the story as written, assumptions included.
- L3 2026-12-19: /flow:pair 76: owner approved the test list (1 stable in repeated runs, red with `scripts/stress-probe.sh` as in story 61; 2 mutants of Tab, Shift+Tab, Space, Escape back and Escape close, not committed; 3 every failure names its check), including the change to the existing probe.
- L4 2026-12-19: test 1 red on main's probe: `stress-probe.sh 15` → "6 of 15 runs failed" (and 4 of 10 alone before). Traced with a throwaway instrumented copy: failing runs ended inside a `tryVerify` right after a Tab or Shift+Tab and exited 0 with no output. Same cause as story 61's controlcenter-resource-focus: a `keyClick` sent before the compositor gives the surface the keyboard makes QtTest abort the test function and quickshell exit 0. Fix 8ae2de9: wait (5 s) for the window to be active with Lock focused before the first key, wait up to 3 s for each change, a QtTest abort becomes a named failure and exit 1, every failing exit names its check. Green: 0 of 15 under load, 0 of 20 alone.
- L5 2026-12-19: test 2, mutants (each restored): Tab (power buttons out of the Tab order) → "Tab did not move the focus from Lock to Suspend"; Space (the tile ignores Space) → "Space on the caffeine tile did not turn caffeine on"; Escape back (subpage Escape does nothing) → "Escape in a subpage did not go back to the root view"; Escape close (root Escape does nothing) → "Escape in the root view did not close the control center". The Shift+Tab mutant (power buttons swallow Shift+Tab) survived: the panel's own focusTimer refocuses Lock, the control Shift+Tab returned to. 9f03689: Tab on to Log out, then Shift+Tab must land on Suspend; the mutant now fails with "Shift+Tab did not bring the focus back to Suspend". All five mutants fail on 9f03689; stability unchanged (0 of 15 under load, 0 of 20 alone).
- L6 2026-12-19: test 3, no code needed beyond 8ae2de9: a component URL that does not exist → exit 2, "component status 3, screens 1, file:///nonexistent/ControlCenterSurface.qml: No such file or directory"; a forced `verify(false)` → "QtTest aborted: Error: QtQuickTest::fail" and a failing runner, while main's probe with the same forced failure exits 0 with no output.
- L7 2026-12-19: evidence. Notch `make check` at fbd33ea: controlcenter-keyboard passed; make then stopped at tests/qml/controlcenter-npu-summary.mjs ("NPU detail leaked into summary: 45%"), which fails every run on main too (dd95a99) and never ran before because make stopped at the keyboard probe. Every later probe line and `make smoke` were run separately and passed. Owner accepted closing 76 with that failure and added it as story 77 (59d7209).
- L8 2026-12-19: verifier (flow:verifier, read-only; refs and HEAD unchanged): PASS. It reran 0 of 15 under load and 0 of 11 alone, all five mutants with their messages, and found main's probe let the Shift+Tab mutant pass 1 of 3. Process note: the Shift+Tab target change in 9f03689 (Lock → Suspend, stronger) was made inside the approved probe change and reported to the owner after the step, not approved on its own beforehand.
- L9 2026-12-19: suggestions: QtTest's `keyClick(Qt.Key_Tab, Qt.ShiftModifier)` sends Tab with Shift, not the Backtab a real keyboard sends; a mutant swallowing only Key_Backtab passes, so real Shift+Tab is not covered (a possible story).
- Risk: item 5 (the test harness every make check runs; every check of main's probe kept or made stronger, checked by mutants).
