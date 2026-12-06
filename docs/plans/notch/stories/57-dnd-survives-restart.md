# Story 57: Do Not Disturb survives restarts and reboots

## Story

57. As a user, I want Do Not Disturb to stay on across shell restarts and reboots so that I am not interrupted after I chose silence. Requires: #17

## Acceptance criteria

- [ ] Given Do Not Disturb is on, when the shell restarts, crashes or the machine reboots, then it comes back on: the tile and the subpage pill show it on and normal notifications stay silent (critical ones still show).
- [ ] Given Do Not Disturb is off, when the shell comes back, then it stays off; turning it on or off from the tile, the subpage pill or the keybind is what the next start shows.
- [ ] Given the saved choice is missing or unreadable, when the shell starts, then Do Not Disturb starts off and toggling it works as before.

## Plan

- The notification service reads the saved choice at startup, before notifications are shown, and writes it each time it changes.
- The choice lives in the shell's state directory (on disk, kept across reboots), next to the idle timeouts; it holds only on/off, no notification content.
- Smoke runs neither read nor write it, so test probes never change the real choice.
- Pure logic turns the saved text into on/off, treating anything unexpected as off; a QML probe with a fixture state directory pins the restore and the save.

## Out of scope

- Scheduled Do Not Disturb (by time of day) or per-app silence.
- Changing how critical notifications bypass Do Not Disturb.
- Caffeine (#58) and the notification history (#56, done).

## Suggestions (your call)

- `Idle.qml` already resolves the state directory (`XDG_STATE_HOME` or `~/.local/state`) and writes JSON through a `FileView`; the same shape fits here, as it did for #56 in the runtime directory.

## Size

small
Risk: none

## Log

- L1 request: "si, vamos con la 57"
- Assumption: "survives" means the last choice made, from any entry point (tile, subpage pill, IPC keybind); the state directory follows Idle's resolution.
