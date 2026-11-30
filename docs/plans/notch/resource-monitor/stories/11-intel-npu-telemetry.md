# Story 11: Show Intel NPU telemetry

## Story

11. As an Intel NPU user, I want available utilization, frequency, and memory readings in the detailed resource view so that I can inspect NPU activity.

## Acceptance criteria

- [ ] Given the NPU activity source is available, when the detailed resource view has two valid samples, then it shows utilization derived from those readings; before that it shows `Measuring…`, an absent source shows `Unavailable`, malformed/reset readings show `Invalid reading`, and a valid zero remains numeric.
- [ ] Given current/max frequency or memory-utilization readings are available, when I inspect the NPU details, then each available reading is clearly labeled and shown independently; an unavailable optional reading does not hide the others or utilization.
- [ ] Given NPU telemetry is available, when I inspect the compact summary, then it remains unchanged and NPU readings appear only in the detailed resource view.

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
- Fresh restart from `main` on `story/11-intel-npu-telemetry-verified`. Tests will assert rendered text and keyboard behavior, not QML child positions.
- Cycle 1 — `tests/sysStats.test.mjs` (unit): red, `TypeError: SysStats.npuPercent is not a function`; green, 19 tests passed. Triangulated non-trivial 30%, valid zero, 100%, missing/reset samples, over-interval delta, and non-positive elapsed time. Commits: `2528ff2` test, `0936877` implementation.
- Cycle 2 — `tests/qml/controlcenter-npu-details.mjs` (QML integration): red, `NPU details: visible text is missing NPU utilization`; green, visible readings/states passed for measuring, optional unavailable/invalid, valid zero, all readings available, and independently unavailable/invalid optional fields. Commits: `22397cc` test, `67b2d2c` implementation.
- Cycle 3 — `tests/qml/controlcenter-npu-sources.mjs` (QML integration): red, `NPU activity: valid zero was not rendered 0%`; green, the fixture probe rendered Measuring, Unavailable, Invalid reading, then valid zero after two samples. Commits: `a35936c` test, `da50141` implementation. NPU fixture probes are registered serially in `Makefile`.
