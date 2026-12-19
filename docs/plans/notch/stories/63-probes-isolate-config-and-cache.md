# Story 63: Probes run on temporary config and cache directories

## Story

63. As the maintainer, I want the probes to run with temporary config and cache directories as well so that `make check` never reads or writes my matugen palette or Quickshell's cache. Requires: #59

## Acceptance criteria

- [ ] Given `make check` runs, when a probe starts the shell, then it reads and writes a temporary config directory and a temporary cache directory, and my matugen palette, my matugen post-hook and Quickshell's cache stay untouched.
- [ ] Given a probe that starts the shell on my real config or cache directory (or clears the variable so the shell falls back to them), when it runs under `make check`, then it is refused and named, as #59 does for the runtime and state directories.
- [ ] Given the isolation is in place, when `make check` runs, then every probe still passes.

## Plan

- Extend the probe isolation from #59 to the config and cache directories: fresh, empty ones per run, removed at the end.
- Extend #59's guard so a shell started on the real config or cache directory (any spelling, or the variable cleared) is refused and named.
- Probes that need a palette or other config get it from their own fixture, as several theme probes already do; a probe that relied on the real palette is fixed here as a probe fault.

## Out of scope

- Shell code changes: the shell already reads the config and cache locations from the standard variables.
- Isolating anything else in the home directory (wallpapers, pictures, the dotfiles).

## Suggestions (your call)

- Evidence (2026-12-19): the shell reads `$XDG_CONFIG_HOME/matugen/colors.json` (palette) and runs `$XDG_CONFIG_HOME/matugen/post-hook.sh` (theme), and writes to Quickshell's cache path (Cava config, video theme frames). #59's verifier noted config and cache were not isolated. About ten theme probes already set their own `XDG_CONFIG_HOME`.
- Assumption for approval: a fresh, empty cache also drops Quickshell's compiled-QML cache, so probes may start a little slower; if that brings timing flakes, they are fixed as probe faults here.

## Size

normal
Risk: item 5 (the probe harness every make check runs; a wrong guard can hide or invent failures)

## Log

- L1 request: "si revisa la 66 a 69 y luego vamos con la 63"
- L2 2026-12-19: owner approved the story as written, the cache assumption included.
- L3 2026-12-19: test list approved: (1) the wrapper runs the command on fresh config and cache directories it removes afterwards (unit), (2) qs refused on the real config or cache directory, any spelling or the variable cleared (unit), (3) make check green with the isolation.
- L4 test 1: red e517238 (the command saw the real matugen/colors.json, exit 1), green 7ef58bf (isolateProbes 11/11).
- L5 test 2: red 3a9f015 (qs started on the real config, exit 0 instead of 97), green 7027f74 (isolateProbes 12/12, shellcheck clean).
- L6 make check at 7027f74: exit 0, "smoke: config loaded"; no probe needed a fix and no "qs started on the real" refusal. The real ~/.config/matugen/colors.json (2026-11-23 11:08) and ~/.cache/quickshell (2026-12-19 11:24) kept their mtimes across the run (ended 17:09).
- L7 verifier: PASS (C1, C2, C3 from the 7027f74 log; its own mutants: the pre-story script fails both new tests, removing the cache guard or the XDG_CACHE_HOME override fails them). Non-blocking notes: an unused `sub` directory in the guard test, one long comment line, and the guard catches the exact real directory only (as #59). Refs and HEAD unchanged across the run. Risk: item 5 (the probe harness every make check runs).
