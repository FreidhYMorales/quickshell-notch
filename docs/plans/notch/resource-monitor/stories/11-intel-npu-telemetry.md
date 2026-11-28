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
