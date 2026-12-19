# Story 77: The NPU summary probe does not depend on live readings

## Story

77. As a developer, I want the control center NPU summary probe (tests/qml/controlcenter-npu-summary.mjs) to pass again so that `make check` is green; it fails every run on main (dd95a99) with "NPU detail leaked into summary: 45%", hidden until #76 since `make check` stopped earlier.

## Acceptance criteria

- [ ] Given any live readings on the machine (the battery at 45% included), when the NPU summary probe runs on the current control center, then it passes.
- [ ] Given the compact summary shows an NPU detail (its label or one of its values), when the probe runs, then it fails, naming the detail.

## Plan

- Stop the fixture's values from colliding with real readings shown in the same panel: look for the NPU details only where they must not appear, the compact resources summary, or use fixture values no live reading shows.
- Show the fix with the battery's reading at the fixture's value (the collision forced, not waited for), and the guarding power by making the summary show an NPU detail on purpose.

## Out of scope

- Control center code changes.
- Other probes, and the other fixture values of this probe beyond what the collision needs.

## Suggestions (your call)

- Evidence: the probe searches the whole panel for the fixture value "45%" (NPU utilization). It failed on every run while the laptop's battery read 45% (shown in the same panel) and passed once the battery read 41%; with the fixture, "45%" is not found anywhere else in the panel. CPU 37% and RAM 62% in the fixture could collide the same way for the "summary missing" checks, which pass by finding them, so a live 37% could hide a missing value.

## Size

small
Risk: item 5 (the test harness every make check runs: loosening the check can hide a leak it guards)

## Log

- L1 request: /flow:story 77
- L2 2026-12-19: owner approved the story as written, assumptions included.
- L3 2026-12-19: /flow:pair 77: owner approved the test list (1 independent of live readings: red with the battery forced to the fixture's 45%, fix scoping the search to the compact summary; 2 mutants: an NPU label and an NPU value in the summary, CPU missing from it), including the change to the existing probe.
- L4 2026-12-19: test 1 red (throwaway copy of main's probe setting Battery.percentage = 45 before the check): "NPU detail leaked into summary: 45%". 00b11b7: the probe sets the battery to 45% itself, so the collision is exercised on every run, and searches the NPU details, CPU and RAM only inside `cc-resource-summary`. Green: 0 of 10 runs failed. A setup-failure message added in the same step was dropped before the commit as unrequested.
- L5 2026-12-19: test 2 mutants (each restored): the summary title reads "NPU utilization" → "NPU detail leaked into summary: NPU utilization"; an NPU row in the summary → "NPU detail leaked into summary: 45%"; the CPU row removed → "summary missing CPU".
- L6 2026-12-19: verifier: NEEDS DECISION: scoping every check to `cc-resource-summary` lost coverage story 11 pinned ("NPU readings appear only in the detailed resource view"): a "900 MHz" Text in the root view outside the card passed (mutant M5); the owner had not seen that loss when approving. Owner chose the lower-loss option. Red: M5 passes the probe at 00b11b7. 2a4ab98: the NPU labels and MHz values (no live reading shows them) are searched in the whole root view again; only the percentages (45%, 42%) and the CPU/RAM checks stay in the summary. Green: 0 of 10 runs failed; M5 → "NPU detail leaked into summary: 900 MHz"; the three L5 mutants still fail with their messages.
- L7 2026-12-19: evidence. Notch `make check` at 90bbcdd: exit 0, "smoke: config loaded" (the first fully green run since #76). Verifier recheck (refs and HEAD unchanged): PASS; it reproduced the collision with a widened percentage search (M1), M5 and M5b (an NPU label outside the card) now caught, and the three L5 mutants.
- L8 2026-12-19: known gap, part of the option the owner chose in L6: an NPU percentage (45%, 42%) shown in the root view outside the resources card is not caught, since percentages can match live readings (battery, disk).
- Risk: item 5 (the test harness every make check runs; the narrowing is limited to the values that collide with live readings, checked by mutants).
