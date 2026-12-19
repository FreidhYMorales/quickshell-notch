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
