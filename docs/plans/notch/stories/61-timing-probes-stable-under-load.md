# Story 61: Timing probes are stable under load

## Story

61. As the maintainer, I want the timing probes (`recording-countdown-control`, `launcher-typing`, `controlcenter-resource-focus`, `workspaces-fly`, `lock-black-entry`) to give the same result under the load of the full suite so that `make check` fails only on real regressions.

## Acceptance criteria

- [ ] Given the machine under heavy CPU load, when each of the five probes runs repeatedly on the current code, then it passes every time.
- [ ] Given the behaviour each probe guards is broken (countdown too short, Tab not moving focus, icon not flying, outputs off before the black frame, typing not reaching the store), when the probe runs, then it still fails, naming what went wrong.
- [ ] Given a probe that fails, when its output is read, then it states which check failed (no silent `exit 1`).

## Plan

- Each probe stops assuming an event happened by a fixed wall-clock moment: it waits for the condition with a generous deadline, and ordering checks record the order of events instead of sampling at fixed times.
- Lower bounds that are the behaviour itself (capture must not start before five seconds) stay as bounds measured from real timestamps.
- Every failing exit prints its reason.
- Stability is shown by running each probe many times under an artificial CPU load, and the guarding power by breaking the behaviour on purpose and seeing the probe fail.

## Out of scope

- Shell code changes (the probes are flaky, not the shell), unless a probe exposes a real bug, which becomes its own story.
- Other probes not named here; new flaky ones go to a new story.
- Story 60 (paused until this one is merged) and #62, #63.

## Suggestions (your call)

- QtTest's `tryVerify(condition, timeout)` and `tryCompare` already poll until a deadline; several of these probes use plain `wait(N)` or one-shot `Timer` checks instead.

## Size

normal
Risk: item 5 (the test harness every `make check` runs: loosening a timing check can hide the regression it guards)

## Log

- L1 request: "si, vamos con la 61 primero"
- Context: story 60's gate stopped three runs in a row on a different probe of this list each time (focus Tab step, fly mid-sample "44 not in 44..99", lock black frame); each passes when run alone. Root cause seen in a bounded look: fixed `wait(N)` / one-shot `Timer` checks at fixed times.
