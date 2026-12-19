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
