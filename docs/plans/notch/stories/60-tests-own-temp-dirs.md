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
