# Story 60: Tests use their own temporary directories

## Story

60. As the maintainer, I want every test to use its own temporary directory instead of the hard-coded `/tmp/opencode` so that `make check` passes after a reboot without creating that folder by hand.

## Acceptance criteria

- [ ] Given a machine where `/tmp/opencode` does not exist (for example right after a reboot), when `make check` runs, then no test fails for lack of it and the run does not create it.
- [ ] Given the tests that used `/tmp/opencode` (the SDDM unit tests and about 95 QML probes), when they run, then each one still checks what it checked before: same assertions, only the place of its temporary files changes.
- [ ] Given a test file that hard-codes `/tmp/opencode`, when `make test` runs, then a guard test fails and names that file.

## Plan

- Each test creates its temporary directory under the system's temporary directory instead of the fixed folder; the probes that created `/tmp/opencode` themselves stop doing so.
- The change is mechanical and identical in every file, so it can be applied and reviewed as one pattern rather than file by file.
- A guard test scans the test files and fails on any hard-coded `/tmp/opencode`, naming the file.
- Directories that hold Unix sockets keep their paths short (the 108-byte limit found in #59).

## Out of scope

- The timing probes that fail under load (#61) and the probe guard and config isolation (#62, #63).
- Changing any assertion or what any test covers.
- Plan and archive documents that mention `/tmp/opencode` as history.

## Suggestions (your call)

- `tests/qml/run-notifs.mjs` already uses `mkdtempSync(join(tmpdir(), ...))`; the same call fits every file.

## Size

normal
Risk: item 5 (the test harness every `make check` runs: about 100 test files change where they write, so a mistake could make tests fail or pass for the wrong reason)

## Log

- L1 request: "agrega esas observaciones al backlog y trabajemos en ellas"
- Decision (user): widen the story from the SDDM tests to every test file that hard-codes `/tmp/opencode` (~100 files: 5 SDDM unit tests and ~95 QML probes), with a mechanical replacement and a guard test; the backlog line was reworded to match.
- Gate run on d93a343 with /tmp/opencode removed: exit 2, stopped on `tests/qml/controlcenter-resource-focus.qml` (exit 1, no message; story 60 does not touch it). Instrumented copy: it fails at the Tab step (`tryVerify(() => card.activeFocus, 500)`). Reruns: wrapped 7 of 22 failed, plain 2 of 16 failed, so it is a pre-existing flaky focus probe (from 2edf0c7); the sample cannot say whether the #59 wrapper makes it worse. Moved to #61. /tmp/opencode was not recreated by the run.
- Verifier (flow:verifier, read-only; refs and HEAD unchanged): Verdict FAIL, one minor finding: the guard's `assert.deepEqual(offenders, [])` has no non-empty companion case, and it scans only `.mjs`, `.qml` and `.sh`. Everything else passed (line-by-line audit of d93a343, order, tamper, C1-C3). Approved assertion correction (user): move the scan into `tests/fixedTempDir.mjs` (`offendersIn(dir)`), keep the guard's assertion unchanged, add a companion case on a fixture (`a.mjs` and `b.py` with the path, `c.mjs` clean → `["a.mjs", "b.py"]`), and scan every file type.
- Gate run on 7b2b6fe (no /tmp/opencode, folder not recreated): exit 2 on `tests/qml/workspaces-fly.mjs` ("mid at 44 not in 44..99": the mid-flight sample landed on the start edge under load). Its story 60 diff is only the temp-dir lines; alone and wrapped it passed 5 of 5. Timing flake, moved to #61.
- Gate run on 3bee2b5 (no /tmp/opencode, folder not recreated): exit 2 on `tests/qml/lock-black-entry.mjs` ("lock black: expected fullscreen frame and outputs off"); untouched by this story, alone and wrapped 5 of 5. Three full runs in a row each stopped on a different timing probe. Stop (rule 4): waiting for the user's call before rerunning the gate or the verifier recheck.
- Paused for stories 61 and 64 (user's call); both merged to main and main merged here (d32204c; backlog conflict resolved to this story's widened #60 line and main's closed #61). The guard stays green after the merge (no new offenders from main).
- Gate on d32204c with `/tmp/opencode` removed first: `make check` exit 0, "smoke: config loaded", `/tmp/opencode` absent after.
- Verifier 2 (recheck; refs and HEAD unchanged): Verdict PASS. The correction only touches the guard; the companion case is red on bdcdcd8 (`['a.mjs']` vs `['a.mjs','b.py']`) and green on 7b2b6fe; the guard's assertion is unchanged since eee39ed apart from the approved move into `offendersIn`; a `.txt` mutant with the path is named; no file under tests/ contains the path after the merge.
- Commits: eee39ed → d93a343 (mechanical replacement, 97 files), bdcdcd8 → 7b2b6fe (guard correction).
- Risk: item 5 (the test harness every `make check` runs: about 100 test files change where they write, so a mistake could make tests fail or pass for the wrong reason)
