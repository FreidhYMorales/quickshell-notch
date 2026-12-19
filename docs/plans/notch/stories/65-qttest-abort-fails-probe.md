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
- L3 2026-12-19: test list approved: (1) ProbeTestCase turns an abort into a failure (integration), (2) a static guard lists every QtTest probe without ProbeTestCase (unit), green by converting family by family (the large mechanical commits approved with the list), (3) make check green with all converted. Design approved: a shared ProbeTestCase whose cleanupTestCase exits 1 when qtest_results.failCount > 0 (internal QtTest property; test 1 catches a change).
- L4 test 1: red 2cd7fe8 ("ProbeTestCase is not a type"), green e66041e (2 pass, twice).
- L5 test 2: red cf1d821 (181 probes use a plain TestCase). Conversions: 9f66179 control center, 4813fe7 polkit, f05062d recording, 6f07c27 tray, 6daffc4 theme, 205e994 launcher, d3e34f4 the rest (including controlcenter-resource-bounds/escape, whose first conversion a diagnostic checkout had undone). Guard green at d3e34f4.
- L6 false greens revealed and fixed as probe faults: 69fcaf6 controlcenter-resource-bounds (relative config import never resolved, its safe-height check never ran; 3/3), 6971b28 controlcenter-resource-escape (Escape sent before keyboard focus, always aborted; now waits, 8/8), 4717da4 polkit-layout (relative import, and it mapped against the surface's child list, so its last three checks never ran; measured against center-notch-shape, 3/3, a forced top-padding mutant fails with its message).
- L7 make check at d3e34f4: exit 0, "smoke: config loaded".
- L8 pre-existing probe checks changed (Plan bullet 4, approved in L2; recorded here per change, owner to confirm):
  - controlcenter-resource-escape: before, keyClick(Escape) right after forceActiveFocus, then tryVerify(view === "root", 1000); after, tryVerify(back.Window.active && back.activeFocus, 5000) first, then the same check with 3000 ms. The old run always aborted at keyClick.
  - controlcenter-resource-bounds: before, `screen.height - Layout.ccPad` through `import "../../shell/config"` (ReferenceError, check never ran); after, the same Layout.ccPad read through NOTCH_CC_URL + "/../../config".
  - polkit-layout: before, Fonts.idleClock through the relative import (ReferenceError), and mapToItem(root.surface.content, ...) / surface.content.height (content is the child list: TypeError, last three checks never ran); after, Fonts.idleClock through NOTCH_CENTER_URL + "/../../config", and the same checks measured against center-notch-shape (missing shape fails by name).
- L9 verifier: PASS (C1, C2 from the d3e34f4 log, C3; its own mutants: a ProbeTestCase without cleanup fails test 1, a new plain-TestCase probe is named by the guard). Refs and HEAD unchanged across the run. Risk: item 5 (the test harness every make check runs).
- L10 2026-12-19: owner confirmed the three pre-existing probe check changes (L8) and asked to merge and push.
