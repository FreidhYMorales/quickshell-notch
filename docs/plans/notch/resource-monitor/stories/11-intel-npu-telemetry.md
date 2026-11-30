# Story 11: Show Intel NPU telemetry

## Story

11. As an Intel NPU user, I want available utilization, frequency, and memory readings in the detailed resource view so that I can inspect NPU activity.

## Acceptance criteria

- [x] Given the NPU activity source is available, when the detailed resource view has two valid samples, then it shows utilization derived from those readings; before that it shows `Measuring…`, an absent source shows `Unavailable`, malformed/reset readings show `Invalid reading`, and a valid zero remains numeric.
- [x] Given current/max frequency or memory-utilization readings are available, when I inspect the NPU details, then each available reading is clearly labeled and shown independently; an unavailable optional reading does not hide the others or utilization.
- [x] Given NPU telemetry is available, when I inspect the compact summary, then it remains unchanged and NPU readings appear only in the detailed resource view.

## Plan

- Read the optional NPU activity, current/max frequency, and memory-utilization sources while resource polling is active.
- Derive utilization from consecutive valid counter samples and keep measuring, unavailable, and invalid states explicit.
- Show NPU utilization and supplementary frequency/memory readings together in the detailed view without letting one unavailable source hide the others.
- Reuse the existing resource polling and smoke-mode lifecycle; leave the compact summary unchanged.

## Out of scope

- NPU indicators in the compact summary.
- GPU or non-Intel NPU telemetry, historical graphs, alerts, or configurable thresholds.
- Elevated privileges, a daemon, or recurring external telemetry processes.

## Suggestions (your call)

## Size

normal
Risk: item 3 (SysInfo NPU status/data contract consumed by the resource view), item 4 (shared NPU counter baseline and polling state)

## Log

- L1 request: sigamos
- Scope clarification: NPU utilization, frequency, and memory are shown only in the detailed resource view; the compact summary remains unchanged.
- Initial fresh restart from `main` on `story/11-intel-npu-telemetry-verified`. Tests assert rendered text and keyboard behavior, not QML child positions. A separate recovery worktree was cut at `3e21806` to redo the optional-source cycle cleanly after the original branch's committed test was edited to fix an expected-label typo; that original branch remains untouched.
- Cycle 1 — `tests/sysStats.test.mjs` (unit): red, `TypeError: SysStats.npuPercent is not a function`; green, 19 tests passed. Triangulated non-trivial 30%, valid zero, 100%, missing/reset samples, over-interval delta, and non-positive elapsed time. Commits: `2528ff2` test, `0936877` implementation.
- Cycle 2 — `tests/qml/controlcenter-npu-details.mjs` (QML integration): red, `NPU details: visible text is missing NPU utilization`; green, visible readings/states passed for measuring, optional unavailable/invalid, valid zero, all readings available, and independently unavailable/invalid optional fields. Commits: `22397cc` test, `67b2d2c` implementation.
- Cycle 3 — `tests/qml/controlcenter-npu-sources.mjs` (QML integration): red, `NPU activity: valid zero was not rendered 0%`; green, the fixture probe rendered Measuring, Unavailable, Invalid reading, then valid zero after two samples. Commits: `a35936c` test, `da50141` implementation. NPU fixture probes are registered serially in `Makefile`.
- Cycle 4 — `tests/qml/controlcenter-npu-current-frequency.mjs` (QML integration): red, `NPU current frequency: visible text is missing 900 MHz`; green, the fixture's 900 MHz reading was visible. Commits: `d0053ed` test, `3e21806` implementation.
- Recovery cycle 5 — `tests/qml/controlcenter-npu-optional-sources.mjs` (QML integration): red, `NPU max frequency: visible text is missing 1200 MHz`; green, the fixture's maximum frequency was visible. The expected label “NPU maximum frequency” was correct before the test commit; the cycle adds an independent max-frequency poll. Commits: `29c4345` test, `02502d9` implementation.
- Recovery cycle 6 — `tests/qml/controlcenter-npu-memory.mjs` (QML integration): red, `missing NPU memory utilization 42%`; green, fixture-backed memory utilization was visible. Commits: `ec6f0ab` test, `4573150` implementation.
- Recovery cycle 7 — `tests/qml/controlcenter-npu-memory-invalid.mjs` (QML integration): red, an empty memory fixture did not display `Invalid reading`; green after rejecting an empty numeric source instead of converting it to zero. Commits: `8417d8f` test, `1608989` fix.
- Recovery cycle 8 — `tests/qml/controlcenter-npu-empty-activity.mjs` (QML integration): red, an empty activity fixture did not display `Invalid reading`; green after the same empty-input validation for the busy-time counter. Commits: `ead0b42` test, `9a2d7f0` fix.
- Regression probes — `tests/qml/controlcenter-npu-summary.mjs` confirms the compact summary retains CPU/RAM and excludes NPU rows/readings (`cad8272`); `tests/qml/controlcenter-resource-focus.qml` checks Tab traversal remains on the 13 existing cards and does not focus the NPU detail rows (`1416fd9`). Both passed without production changes.
- Focused verification — serial NPU QML probes: 7/7 passed; `controlcenter-resource-focus.qml` passed when run alone.
- Full verification — `make check` passed: 772 unit tests, all 8 serial NPU probes, and final smoke output `smoke: config loaded`.
- High-risk verifier — PASS on `story/11-intel-npu-telemetry-recovery` at `e98bda872f59d64c6455dde5ae7d402eaf4d07a8`; all criteria, commit order, tamper checks, and assertions passed.
- Risk: item 3 (SysInfo NPU status/data contract consumed by the resource view), item 4 (shared NPU counter baseline and polling state).
