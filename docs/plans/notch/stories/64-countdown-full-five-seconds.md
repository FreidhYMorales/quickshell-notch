# Story 64: The recording countdown lasts its full five seconds

## Story

64. As a user, I want the recording countdown to last its full five seconds even when the machine is busy so that capture never starts before the countdown I see ends.

## Acceptance criteria

- [ ] Given a countdown that has just begun, when less than a full second of real time has passed (even if the shell's timer fires early), then it still shows 5.
- [ ] Given a countdown, when capture starts, then at least five seconds of real time have passed since it began, and each digit from 5 to 1 was shown in turn.
- [ ] Given the machine under heavy CPU load, when the record button is clicked repeatedly, then capture never starts before five seconds (the `recording-countdown-control` probe passes every run).

## Plan

- The digit shown is computed from the real time elapsed since the countdown began, in pure logic, instead of counting timer ticks.
- The recorder notes when the countdown began and, on each timer wake-up, asks that logic which digit to show and whether the countdown is over.
- The timer only wakes the recorder up; a wake-up that comes early changes nothing until the real second has passed.
- Cancel and the existing countdown display keep behaving as today.

## Out of scope

- The countdown length, its look, or the record button.
- The other timing probes (story 61) and the recorder's start, stop and publication flow.

## Suggestions (your call)

- Waking up more often than once a second (for example every 100 ms) keeps a late wake-up from holding a digit too long, at negligible cost while the countdown runs.

## Size

normal
Risk: item 4 (ordering in time: the countdown decides when capture starts; a mistake could start it early, twice or never)

## Log

- L1 request: "si, abre la story 64 y sigue con launcher-typing" / "si, vamos con la 64"
- Context (story 61, test 5): with `Recorder.qml` instrumented under load, ticks 2-5 were always 991-1010 ms apart, but in 2 of 25 runs the first tick fired 655 ms and 807 ms after the countdown began, so capture started 4734 ms and 4869 ms after the click.
- Test 1: 2fe99e7 (red: stub returned -1 in all 4 cases) → b1abd93 (`countdownLeft(elapsed, total, tick)` in `shell/logic/countdown.mjs`); 4/4 pass, tamper 0.
- Test 2: 30022ed (test) → ad52146 (fix). Red 1: "the recorder has no countdownTick". Red 2 (behaviour, after extracting the existing tick body unchanged into `countdownTick()`): "early wake-ups moved the countdown to 0, preparing=true". Green: `Recorder.qml` notes `countdownBegan` and each wake-up asks `countdownLeft` for the digit, changing it only when it goes down; a zero countdown ignores wake-ups (no double start, cancel stays cancelled). New probe passes 3/3 (digits 5,4,3,2,1,0, capture ≥ 5000 ms after begin); existing probes pass: recording-countdown-timer, -cancel, -display, -control, -control-cancel, recording-control, recording-toggle; v4Compat passes; tamper 0. The probe runs in `make check` through the `tests/qml/recording-*.mjs` line.
- Test 3, `recording-countdown-control` under load (with `/tmp/opencode` created for the run, since story 60 is not merged yet, and removed after): 30 of 40 runs failed, all "countdown UI: 4 missing or capture early". Cause, a regression of ad52146: the timer still wakes once a second, and Qt's timer often wakes a few ms before the second is up; the real-time check then rightly keeps the digit, but the next wake-up is a whole second later, so a digit can stay up to two seconds and the countdown can stretch towards ten. The new early probe did not catch it, because it bounds capture from below only. Stop (rule 1): how often the recorder wakes up (the story's "your call" suggestion) is the user's decision.
- User decision: wake the recorder every 100 ms during the countdown, and add an upper bound to the early probe. Approved test change to 30022ed: capture must start before 5500 ms. Making that bound meaningful under load needed two fixes to the probe's own harness: the fake recorder now writes its start time before the readiness file, and the probe waits (FileView, 5 s deadline) for that start time before exiting; before them, 6 of 8 loaded runs failed with ENOENT on `capture.log` because the probe exited and killed the fake recorder first. Red for the bound on ad52146 under load: "capture started only after 6077 ms" (1 of 8 runs) and 1 of 15 runs; idle 3/3 pass. The control probe is the stronger red: 30 of 40 (logged above).
- Green: the countdown timer wakes every `Timings.recordingCountdownPoll` (100 ms) instead of every second; the digit still comes from the real clock. Under load: early probe 0 of 15; `recording-countdown-control` 0 of 40 (was 30 of 40 on ad52146 and 3 of 40 on main before this story). Existing probes pass: recording-countdown-timer, -cancel, -display, -control-cancel, recording-control, recording-toggle; tamper 0; check-fast green.
- Gate: `make check` on 4cfbe3f exit 0, "smoke: config loaded" (`/tmp/opencode` created for the run because main's tests still need it until story 60 merges, removed after).
- Verifier (flow:verifier, read-only; refs and HEAD unchanged): Verdict PASS. C1 and C2 pass; C3 rests on the main agent's load runs (control probe 0 of 40, early probe 0 of 15 on 4cfbe3f). Verifier reran `make test` (790/790), `make lint`, and the 8 recording countdown probes isolated (8/8). Non-blocking notes: `Date.now()` is wall-clock, so a forward NTP step during the 5 s could shorten it (QML has no simple monotonic clock); an event-loop stall over 1 s can skip a digit, while capture still never starts early.
- Commits: 2fe99e7 → b1abd93, 30022ed → ad52146, b4f0f58 → 4cfbe3f.
- Risk: item 4 (ordering in time: the countdown decides when capture starts; a mistake could start it early, twice or never)
