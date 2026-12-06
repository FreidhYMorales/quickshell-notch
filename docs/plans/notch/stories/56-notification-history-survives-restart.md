# Story 56: Notification history survives a shell restart

## Story

56. As a user, I want my notification history to survive a shell restart or crash so that I do not lose notifications I have not read yet. Requires: #21

## Acceptance criteria

- [ ] Given open notifications in the history, when the shell restarts or crashes and comes back, then the control center lists the same notifications (app, summary, body, icon) in the same order, newest first.
- [ ] Given restored notifications, when I dismiss one or clear all, or a new notification arrives, then the dismissed ones stay gone after the next restart and the new one shows alongside the restored ones without replacing any.
- [ ] Given the machine rebooted, or the saved history is missing or unreadable, when the shell starts, then the history starts empty and notifications work as before.

## Plan

- Pure logic turns the history into plain records (no live notification objects) and back, rejecting malformed entries; restored entries get shell-local ids so they never meet the ids the new notification server hands out.
- The notification service writes those records, debounced, to a file in the user's runtime directory (tmpfs, cleared on reboot, never on disk), readable only by the user.
- At startup the service reads the file before taking new notifications; a restored entry closes locally when dismissed, like shell-made notifications.
- Node tests pin the record round trip and the malformed cases; a QML probe with a fixture runtime directory pins the restore and the dismiss.

## Out of scope

- Actions on restored notifications (the sending app lost its link to the shell): they show as history only.
- Replaying toasts, the unread dot or the critical `!` for restored notifications.
- Keeping the history across reboots (option B, state directory): rejected for privacy.
- Do Not Disturb (#57) and caffeine (#58).
- Images whose temporary files vanished: the existing icon fallback applies.

## Suggestions (your call)

- `Idle.qml` already creates its directory and writes JSON through a `FileView`; the same shape fits here, with the runtime directory instead of the state one.

## Size

normal
Risk: item 2 (notification content, which can hold codes or private messages, written outside the shell)

## Log

- L1 request: "ahora bien, podrias revisar los archivos del quickshell de caelestia shell y revisa como maneja las notificaciones, que cre que guarda o tiene un log para recuperar si se reinica o se cierra inesperadamente el shell, tambien tienen un archivo de configuracion que guarda estados en un archivo en concreto, podriamos ver si podemos implementar eso, mas que todo para estados como el caffein mode, los timepos de bloqueo, del screensaver, y no se que otras cosas valdria la pena tener asi. Pero revisa e investiga primero y ve si es conveniente o es util, sino podemos pasarlo"
- Decision: history lives in the runtime directory (`$XDG_RUNTIME_DIR`), cleared on reboot, so notification content never reaches the disk (user chose option A).
- Test list approved by the user (tests 1-8 automated, 9 manual), including the decision to disable persistence in smoke mode so suite probes never touch the real runtime file.
- Red → green pairs: 518000e → b53c7cf (serialise), 962e089 → 658f7d1 (parse with local ids), fd20145 → 45b89e3 (malformed input), 4a73b1e → abdeda7 (restore at start), 72c00a6 → 41d5096 (save on change), b0fe6c9 → 24eec94 (0700 dir / 0600 file), 4ccc2cb → c05d78c (smoke runs leave the file alone). 518000e and 962e089 carried stubs so the red was an assertion failure, not a missing import.
- Characterization: 3f2c206 (missing or garbage saved history) passed on the existing restore and save code: "✔ a missing saved history starts empty and new notifications still work", "✔ a garbage saved history starts empty and new notifications still work". No paired code commit; no red evidence claimed.
- Test command: `make check` passed on c05d78c (exit 0, "smoke: config loaded"); the verifier reran it on a05e3ab: pass, all 7 notifs probes green.
- Verifier (flow:verifier, read-only; refs and HEAD unchanged after the run): Verdict PASS. Non-blocking notes: an unset XDG_RUNTIME_DIR would make the store path relative (on disk); a crash within Timings.notifSave (1 s) of the last change loses that change; "clear all" shares the dismiss path and has no test of its own.
- Manual (test 9): the user restarted the live shell with two saved notifications; both showed in the control center afterwards. Confirmed by the user.
- Risk: item 2 (notification content, which can hold codes or private messages, written outside the shell)
