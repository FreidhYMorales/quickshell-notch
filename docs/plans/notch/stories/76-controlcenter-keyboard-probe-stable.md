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
