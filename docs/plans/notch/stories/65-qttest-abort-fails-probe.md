# Story 65: A QtTest abort fails the probe

## Story

65. As the maintainer, I want every QtTest probe to fail when QtTest aborts its test (for example a key or click sent before the window has the keyboard, "window not shown") so that no probe can pass without having run its checks (found in #61: `controlcenter-resource-focus` exited 0 that way; probes judged by exit code alone, such as `controlcenter-resource-pointer` and the control-center runners without a success line, may share it). Requires: none

## Acceptance criteria

- [ ] Given any QtTest probe, when QtTest aborts its test before the checks finish, then the probe fails and its output says QtTest aborted it.
- [ ] Given the current shell, when `make check` runs, then every QtTest probe still passes, having run all its checks.
- [ ] Given a QtTest probe added later that can pass without running its checks, when `make check` runs, then it is reported by name.

## Plan

- Make a probe's pass depend on having reached the end of its checks, not on the exit code alone, for every QtTest probe judged by exit code today.
- Turn a QtTest abort into a named failure, as #61 and #76 did for two probes.
- A static guard over the probe files keeps every QtTest probe covered, as the existing lint guard does for unqualified access.
- Probes that start failing once they really run their checks are fixed here when the probe is at fault (timing, as in #61 and #76); a real shell bug they reveal becomes its own story.

## Out of scope

- Shell code changes, unless a bug a probe reveals is needed to keep `make check` green; then it becomes its own story first.
- Probes without QtTest, which already end on their own success line or exit code by design.

## Suggestions (your call)

- Evidence (2026-12-19): 182 probe files import QtTest; 49 are judged by exit code alone: 30 control center, 16 polkit, 1 idle, 1 power, 1 recording (46 runners without a success-line check, plus 3 QML files run straight from the Makefile). In #61 and #76 a QtTest abort made quickshell exit 0 with no output.
- Assumption for approval: criterion 3 (a guard for later probes) follows from "every QtTest probe" in the story line; drop it if you only want today's probes fixed.
- Many files change: the pair steps can go family by family (control center, polkit, the rest) to stay small.

## Size

normal
Risk: item 5 (the test harness every make check runs; a wrong guard can hide or invent failures)

## Log

- L1 request: /flow:story 65
- L2 2026-12-19: owner approved the story as written, assumptions included (criterion 3 kept).
