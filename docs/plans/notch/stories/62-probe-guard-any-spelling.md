# Story 62: The probe guard recognises the real directories however they are spelled

## Story

62. As the maintainer, I want the probe guard to recognise the real runtime and state directories however a probe spells them (trailing slash, `..`, a link) so that no probe can slip past it.

## Acceptance criteria

- [ ] Given a probe that points `XDG_RUNTIME_DIR` or `XDG_STATE_HOME` at the real directory under another spelling (a trailing slash, a `.` or `..` step, or a symbolic link to it), when it starts the shell under the probe wrapper, then the start is refused with exit 97 and a message naming the probe, as for the plain spelling.
- [ ] Given the real runtime directory holds hidden entries (including names that start with two dots, such as `..x`), when the wrapper builds the fresh runtime directory, then every entry is linked there except the shell's own directories.
- [ ] Given the wrapper is interrupted (SIGINT or SIGTERM) while its command runs, when it stops, then its temporary directories are gone and it does not report success.

## Plan

- The guard compares directories by what they resolve to, not by how they are written, for both the runtime and the state directory, including a state directory that does not exist yet.
- The link step covers every hidden name, not only those matched by the current pattern.
- Each behaviour is pinned by the wrapper's hermetic test file, with a fake `qs` and fake real directories, like the existing guard tests.

## Out of scope

- Isolating the config and cache directories (story 63).
- Silent QtTest aborts (story 65).
- Any probe or shell code.

## Suggestions (your call)

- `realpath -m` (GNU coreutils, already present) resolves links and `.`/`..` steps and accepts paths that do not exist yet.

## Size

normal
Risk: item 5 (the probe wrapper every `make check` runs: a mistake could let a probe touch the user's real shell state, or refuse every probe)

## Log

- L1 request: "agrega la sugerencia de QtTest al backlog y sigamos"
- Context: story 59's verifier (non-blocking): the guard compares paths as strings; the hidden-entry link pattern and cleanup on INT/TERM have no test.
- Test 1: 7f13699 (red: `XDG_RUNTIME_DIR=<real>/` passed with exit 0) → caba813 (the shim compares `realpath -m` of both sides, for runtime and state); 6/6 wrapper tests pass, tamper 0, shellcheck clean.
- Test 2 (characterization: already green after caba813, which covers it): a missing real state directory, spelled with a trailing slash, is refused with 97 and is not created. It fails (exit 0) on 7f13699's wrapper and on a mutant comparing the state as plain text; a `realpath -e` mutant does not discriminate (both sides resolve to empty).
- Test 3: ee0cf9f (red: "..x=missing ...y=missing", the `.[!.]*` pattern skipped names starting with two dots) → bdb3c3a (adds `..?*`); 8/8 wrapper tests pass, tamper 0, shellcheck clean. An extra dangling-link check was dropped before commit as unrequested.
- Test 4 (characterization: already green, the existing `trap ... EXIT INT TERM` covers it): the wrapper in its own process group gets SIGINT, then SIGTERM, while its command runs; it ends non-zero (or by the signal) and its temporary base is gone. A no-trap mutant fails both cases (its two leftover /tmp/np-* dirs removed). A trap-on-EXIT-only mutant does not fail here: /bin/sh is bash, which runs the EXIT trap on those signals too.
- Gate: `make check` on a90afac exit 0, "smoke: config loaded"; no /tmp/np-* left.
- Verifier (flow:verifier, read-only; refs and HEAD unchanged): Verdict PASS. It reran the full `make check` (exit 0, "smoke: config loaded"), 10/10 wrapper tests and shellcheck. Mutants caught: main's wrapper, state or runtime compared as text, no `..?*`, no trap. Checked: the fresh /tmp/np-* dirs are not refused (trailing slash and spaces too); unset or empty XDG_RUNTIME_DIR unchanged from main; unset XDG_STATE_HOME falls back and is refused. Non-blocking: paths baked into the heredoc shim would break on `"`, `$` or a backtick (unchanged from main; passing them as environment variables would avoid it). Its own mutant leftovers (19 /tmp/np-* dirs) were removed by timestamp.
- Commits: 7f13699 → caba813, 9826185 (characterization), ee0cf9f → bdb3c3a, a90afac (characterization).
- Risk: item 5 (the probe wrapper every `make check` runs: a mistake could let a probe touch the user's real shell state, or refuse every probe)
