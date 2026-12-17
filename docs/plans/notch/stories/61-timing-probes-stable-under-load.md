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
- Test 1: 5c39fe4 (red: stub harness, "Expected actual to be strictly unequal to: 0") → 5539a14 (`scripts/stress-probe.sh`: one busy loop per CPU, N runs, "stress-probe: F of N runs failed", non-zero on any failure); 2/2 pass, tamper 0, no busy loops left.
- Test 2, `controlcenter-resource-focus` red under load: 3 of 15 and 4 of 15 runs failed, all at the first Tab (`tryVerify(card.activeFocus, 500)` for the CPU card).
- Finding: the committed probe was a silent false pass. Its `keyClick` raises QtTest's "window not shown" whenever the compositor has not yet given the surface the keyboard; QtTest aborts the test function and quickshell exits 0, so the probe never reached its end (4 of 4 traced runs) and did not catch a Back that swallows Tab or cards that do not scroll into view.
- Fix: wait (5 s) until the surface window is active and Back has focus before the first Tab; wait for each focus move and for the card to scroll into view (3 s each) instead of 500 ms; a QtTest abort becomes a named failure and exit 1; every failing exit names its check; success prints "resource keyboard: Tab reached every card". Mutants: Back swallowing Tab → "Tab did not move the focus to cc-resource-card-CPU" (2/2); no scroll into view → "cc-resource-card-Free space has the focus but is scrolled out of view" (2/2). Under load, requiring the success line: 1 of 20 (reason not recorded), then 0 of 20, 0 of 30, 0 of 30 with every run's reason logged.
- Test 3, `workspaces-fly` red under load: 4 of 15 runs failed, all "mid at 44 not in 44..99; after gone" (the single sample 150 ms after the move found the icon still on its source slot). The runner already asserts the success line, so no silent pass.
- Fix: poll the flight every 10 ms for up to 3 s until the icon is between the two slots, then up to 3 s until it is gone; the missing-slot exit names itself. Under load: 0 of 30. Mutants (each 2/2 with a non-matching line, so the runner fails): icon stays at the source → "mid at 44 not in 44..99"; flight ends at once → "mid missing"; icon never goes away → "after still shown".
- Test 4, `lock-black-entry` red under load: 2 of 15 runs failed, "expected fullscreen frame and outputs off" (the fixed 980 ms check came before the late animation finished). The runner already asserts the success line.
- Fix: record the order of events instead of sampling at 280 ms and 980 ms: a `Connections` on the lock notes a part-way frame with the outputs on, and judges when the outputs turn off (the frame must be full then); a 5 s deadline names a sequence that never ends. Under load: 0 of 30. Mutants (each 2/2, exit 1): outputs off as the frame starts → "outputs turned off before the frame was full screen; overlay=0.73"; frame jumps to full (`overlayEnter` duration 0) → "expected expansion while outputs remain on"; outputs never turn off → "expected fullscreen frame and outputs off; overlay=1, on=true".
- Test 5, `recording-countdown-control` red under load: 1 of 15, then 2 of 25 runs failed, all on the runner's bound "capture started before five seconds" with measured click-to-capture deltas of 4806 ms and 4967 ms; the in-probe digit checks (5, 4, 1, capture) never failed in 40 runs. Cause: `Recorder.qml`'s countdown is a repeating 1000 ms QML `Timer`, which is a Qt coarse timer (Qt documents it as kept within 5% of its interval), so each of the 5 ticks may fire up to 50 ms early: down to 4750 ms in total. Stop (rule 1): whether to accept Qt's coarse-timer tolerance in the bound (4750 ms) or treat the early start as a shell bug (its own story) is a design decision for the user.
- Test 5, correction to the entry above: the user approved lowering the bound to 4750 ms on the coarse-timer explanation, but with 4750 ms 2 of 40 runs still failed (4723 ms, 4721 ms). Instrumented `Recorder.qml` (temporary, reverted) logging each countdown tick under load, 25 runs: ticks 2-5 are always 991-1010 ms apart, but in 2 runs the FIRST tick fired early, 655 ms and 807 ms after the countdown began (click to capture 4734 ms and 4869 ms). So the coarse-timer explanation was wrong: the shell's first countdown second is sometimes cut short under load, the "5" showing for as little as 0.65 s. That is a shell bug, out of scope here; the 4750 ms change was reverted uncommitted, the bound stays 5000 ms. Stop (rule 1): the user decides how to handle the shell bug.
- User decision on test 5: keep the 5000 ms bound and track the shell bug as story 64 (b2731d9), to be done before closing this story; `recording-countdown-control` itself is unchanged.
- Test 6, `launcher-typing`: not reproduced under load (0 of 20, 0 of 40); fixed anyway as a characterization change, since it failed in a full `make check` before. The fixed 500 ms (focus) and 300 ms (store) timers become one 20 ms poll with deadlines (5 s for a focused field, then 3 s for the store query to match the field). Under load: 0 of 30. Mutants (each 2/2, exit 1): `onTextChanged` never dispatches → "store query is \"\""; field never focusable (`focus: false`, no `forceActiveFocus`) → "no focused field". A first focus mutant (dropping only `forceActiveFocus`) was not a break: `focus: root.visible` still focuses the field.
- Story 64 merged to main (09d0681) and main merged here (31b4764; backlog conflict resolved to main's closed #64 line). Test 5, `recording-countdown-control`, on this branch under load: 0 of 25 (no probe change needed; its 5000 ms bound stays).
- Gate: `make check` on 3eb2cd3 exit 0, "smoke: config loaded" (`/tmp/opencode` created for the run until story 60 merges, removed after).
- Verifier 1 (flow:verifier, read-only; refs and HEAD unchanged): Verdict FAIL on C3: the setup exit (`Qt.exit(2)` when the component is not Ready or there is no screen) printed no reason in controlcenter-resource-focus, workspaces-fly and launcher-typing. C1 and C2 passed (it reproduced 3 mutants matching this Log). Non-blocking notes: deadlines loosen the time bounds (the flight must end within about 6 s, was 850 ms; outputs off within 5 s, was 980 ms; no criterion names a duration); `stress-probe.sh`'s INT/TERM trap kills the load but lets the remaining runs continue.
- Correction batch, one fix per probe: 221bc1b, 26a4020, 5b16f91. Red (with a component URL that does not exist, same check on main): each exits 2 with no reason. Green: "resource keyboard: setup failed: file:///nonexistent/ControlCenterSurface.qml: No such file or directory", same for "workspaces fly" (WorkspacesSurface.qml) and "launcher typing" (CenterSurface.qml). Process note: the three commits were made before the green output was read (a colour code hid the reason from the first pattern); the green check above was run on the committed code right after. Normal runs pass: workspaces-fly, launcher-typing, controlcenter-resource-focus.
- Gate: `make check` on a862dfe exit 0, "smoke: config loaded" (`/tmp/opencode` created for the run, removed after).
- Verifier 2 (recheck; refs and HEAD unchanged): Verdict PASS. C3 fixed (every non-zero exit in the five probes has a reason; the three corrections change only the setup messages); C1 holds (stress 0 of 10 for workspaces-fly and controlcenter-resource-focus); C2 holds (4 mutants fail with named reasons). Verifier 1's non-blocking notes stand: deadlines loosen the time bounds (no criterion names a duration); `stress-probe.sh` keeps running after INT/TERM without load.
- Commits: 5c39fe4 → 5539a14 (stress harness), e9f546f (resource focus), d1345c5 (workspaces fly), 96e431a (lock black entry), 0875eaa (launcher typing, characterization), 221bc1b, 26a4020, 5b16f91 (setup exit reasons); countdown via story 64 (09d0681).
- Suggestion: other QtTest probes run by exit code alone may share the silent pass found in e9f546f (a QtTest abort exits 0), e.g. `controlcenter-resource-pointer`.
- Risk: item 5 (the test harness every `make check` runs: loosening a timing check can hide the regression it guards)
