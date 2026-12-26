# Backlog: notch

## Context

- What: Quickshell notch shell replacing the old bar on Arch + Hyprland, for daily use by the maintainer. Plan: docs/plans/notch/plan.md (phases 1-3 done, archived under openspec/changes/archive/).
- Stack: QML + Quickshell 0.3 (Qt 6.12), pure JS ES modules in shell/logic, matugen.
- Expensive decisions: none
- Test command: make check
- Single test: node --test <test file>

## Backlog

01. [x] 538e39f As a user, I want incoming notifications to show as a compact toast in the centre notch that expands on hover with its actions so that I see them without leaving my work.
02. [x] eb640ed As a user, I want do-not-disturb and an unread dot (blinking while the launcher is open) so that notifications never interrupt me but I still know they arrived. Requires: #01
03. [x] 638524d As a user, I want critical notifications, including the 10% battery warning even at shell start, to bypass do-not-disturb and stay as a ! until I dismiss them so that I never miss urgent ones. Requires: #01
04. [-] split → #16, #17, #18, #19
05. [-] split → #20, #21
06. [-] split → #22, #23
07. [x] dfaac92 As a user, I want to start and stop screen recording from the control center and see the red dot on the notch while recording so that I know I am recording. Requires: #16
08. [x] 6584f09 As a user, I want an app launcher that morphs out of the centre notch so that I can find and open apps from the keyboard.
09. [-] split → #26, #27, #28, #29
10. [x] 44a7656 As a user, I want a power menu (Ctrl+Alt+Del, hold to confirm) so that I can lock, suspend, log out, reboot and shut down safely.
11. [x] c2461fb As a user, I want polkit password prompts in the centre notch so that apps can ask for admin rights.
12. [x] 00e135c As a user, I want the notch shell to render my wallpaper (including video) and keep caffeine working so that it can replace the old shell.
13. [-] split → #30, #31, #32
14. [x] faf97ed As a user, I want Hyprland to start the notch shell with my keybinds remapped and a rollback so that it becomes my daily shell. Requires: #08, #10, #12, #13
15. [-] split → #44, #45, #46, #47, #48
16. [x] f3fb555 As a user, I want a hover control center in the top-right with my profile (avatar, name, uptime) so that I have a home for system controls in the notch. Requires: #02
17. [x] c683110 As a user, I want toggle tiles for WiFi, Bluetooth and DND in the control center so that I switch them without leaving my work. Requires: #16
18. [x] 71f319f As a user, I want a power row in the control center (lock, suspend, logout, reboot, shutdown) so that I reach session actions from the notch. Requires: #16, #10
19. [x] e570044 As a user, I want power profile and caffeine tiles in the control center so that I control performance and idle from the notch. Requires: #16, #12
20. [x] 553a526 As a user, I want my latest notifications in the control center (up to 3, count, clear all) so that I can review what I missed. Requires: #01, #16
21. [x] 876dedd As a user, I want a notifications subpage in the control center (full list, per-item dismiss, DND, back) that clears the unread dot so that I can manage my whole history. Requires: #20, #17
22. [x] ad0a64e As a user, I want the tray icons in the workspaces notch to open on hover so that I can see and restore apps minimised to the tray.
23. [x] 8fe1e16 As a user, I want a tray icon's own menu on right click so that I can use its actions without restoring its window. Requires: #22
24. [-] dropped (edge case too unlikely to occur) As a user, I want tray icons with failures hidden by Quickshell to show a recognizable fallback instead of its placeholder so that I can identify those apps. Requires: #22
25. [-] dropped (blocked by Quickshell submenu loading) As a user, I want to navigate a tray app's submenus inside the notch and return to the parent menu so that I can use nested actions without floating windows. Requires: #23
26. [x] 64af4aa As a user, I want to browse and search launcher commands with a description pane so that I can understand the available setup actions. Requires: #08
27. [x] IMPLEMENTED AND LOCALLY VERIFIED (wallpaper command view present in main; earlier PR #26 status not independently verified) As a user, I want the wallpaper command view so that I can change my wallpaper from the launcher. Requires: #26
28. [x] 116b9a6 As a user, I want the theme command view so that I can change my theme from the launcher. Requires: #26
29. [x] d02cfed As a user, I want the keybinds command view so that I can access my keybinds from the launcher. Requires: #26
30. [x] 5b49c55 As a user, I want to lock my session from the notch shell and unlock it with my password so that my session stays protected.
31. [x] 11498fb As a user, I want an idle chain (screensaver and lock together, then suspend) with my old timeouts so that an unattended session locks and sleeps on its own. Requires: #30, #12
32. [x] 6e7946a As a user, I want every suspend to lock the notch session first so that my session is already protected when it resumes. Requires: #30
33. [x] 2094096 As a user, I want a lock screen redesigned in the notch style so that my lock matches my shell and no longer depends on the SDDM theme. Requires: #30
34. [x] 1c7a44e (PR #27, squash-merged into main; CI green as reported by maintainer) As a user, I want a fullscreen Quick Wallpaper picker expanding from the centre notch, with a bottom portrait coverflow (at most one third of screen height), clock/date and live preview, opened by keybind. Requires: #27
35. [-] split → #50, #51
36. [x] d6ef4b1 As a user, I want the security command view in the launcher so that I can enable fingerprint unlock and manage my registered fingers. Requires: #26, #30
37. [x] 0b75aa7 As a user, I want the webapp command view in the launcher so that I can install a website as a desktop web app. Requires: #26
38. [x] 4bd5aad As a user, I want a month view in the expanded notch calendar with week/month scrolling and a jump back to today so that I can look beyond the current week. Requires: —
39. [-] dropped (glow direction abandoned) As a user, I want a glow pulse when a notification arrives so that I notice it without being interrupted. Requires: #01
40. [x] 1a84fdb As a user, I want a Light/Dark switch in the theme view that re-themes my apps without changing the notch so that I get the old view's light mode while the notch keeps its black look. Requires: #28
41. [x] 37d5540 As a user, I want the theme view's colour swatches to be there the moment I open it so that browsing schemes feels instant instead of filling in over a second. Requires: #28
42. [-] closed without a full audit (multi-monitor works in the maintainer's daily use) As a user who works with external monitors, I want every notch surface and session behaviour checked on more than one screen so that multi-monitor use is verified once, as a whole, instead of finding defects one at a time. Requires: #30, #33
43. [-] split → #54, #55
44. [-] dropped (glow direction abandoned; WIP kept in stash only) As a user, I want an exterior battery-coloured glow around the notch while power is connected so that I can see charging and charge level at a glance.
45. [-] dropped (glow direction abandoned) As a user, I want an intermittent low-battery glow pulse so that I notice the battery is low without a permanent glow.
46. [-] split → #52, #53 As a user, I want an app icon to fly between workspace slots when I move its window so that I can follow the move.
47. [x] 21fb951 As a user, I want a cross-fade between idle and expanded notch content so that opening and closing the expanded view feels smooth.
48. [x] 4e08213 As a user, I want the idle content to shift by one pixel every few minutes so that the screen is less prone to OLED burn-in.
49. [-] dropped (glow direction abandoned) As a user, I want a permanent, subtle luminous outline along the notch's lower edge so that its geometry is distinct while its background remains black.
50. [x] 4dfc7a3 As a user, I want the screensaver phase so that my session locks at my screensaver time showing only my wallpaper and the screen goes dark before suspending. Requires: #30, #31
51. [x] 613faa0 As a user, I want the screensaver command view in the launcher so that I can tune the screensaver, lock and suspend times and pick the screensaver wallpaper from the notch. Requires: #26, #50
52. [x] 01fa32f As a user, I want the active workspace slot to show its app icon tinted with the palette so that I can tell where I am at a glance.
53. [x] 408e888 As a user, I want an app icon to fly between workspace slots when I move its window so that I can follow the move. Requires: #52
54. [x] 4ed9f77 As a user, I want the SDDM greeter to compress into the central notch when I log in, and to expand back with clear feedback when the login fails or stalls, so that logging in feels like one continuous motion. Requires: #33
55. [x] e46f14f As a user, I want the gap between the SDDM greeter and the notch shell to show my current wallpaper so that the login handoff does not flash the stale default image. Requires: #54
56. [x] c05d78c As a user, I want my notification history to survive a shell restart or crash so that I do not lose notifications I have not read yet. Requires: #21
57. [x] fa9d495 As a user, I want Do Not Disturb to stay on across shell restarts and reboots so that I am not interrupted after I chose silence. Requires: #17
58. [x] f7229e4 As a user, I want caffeine to stay on when the shell restarts or crashes, and to reset only when the machine reboots, so that my screen does not lock in the middle of what I am watching. Requires: #19
59. [x] 16c9c6c As the maintainer, I want every QML probe to run with temporary runtime and state directories so that `make check` never reads or overwrites my real notification history, Do Not Disturb or caffeine. Requires: #56, #57, #58
60. [x] 7b2b6fe As the maintainer, I want every test to use its own temporary directory instead of the hard-coded `/tmp/opencode` so that `make check` passes after a reboot without creating that folder by hand.
61. [x] 5b16f91 As the maintainer, I want the timing probes (`recording-countdown-control`, `launcher-typing`, `controlcenter-resource-focus`, `workspaces-fly`, `lock-black-entry`) to give the same result under the load of the full suite so that `make check` fails only on real regressions.
62. [x] bdb3c3a As the maintainer, I want the probe guard to recognise the real runtime and state directories however a probe spells them (trailing slash, `..`, a link) so that no probe can slip past it. Requires: #59
63. [x] 7027f74 As the maintainer, I want the probes to run with temporary config and cache directories as well so that `make check` never reads or writes my matugen palette or Quickshell's cache. Requires: #59
64. [x] 4cfbe3f As a user, I want the recording countdown to last its full five seconds even when the machine is busy so that capture never starts before the countdown I see ends (found in #61: under load the first tick fired after 655 ms and 807 ms). Requires: none
65. [x] d3e34f4 As the maintainer, I want every QtTest probe to fail when QtTest aborts its test (for example a key or click sent before the window has the keyboard, "window not shown") so that no probe can pass without having run its checks (found in #61: `controlcenter-resource-focus` exited 0 that way; probes judged by exit code alone, such as `controlcenter-resource-pointer` and the control-center runners without a success line, may share it). Requires: none
66. [x] 2bbfafe As a user, I want an assistant mode in the launcher, opened with `launcher assistant`, that streams a short Spanish answer from the npu-assistant service and shows its starting and error states so that I can ask quick questions from the notch (cross-repo: npu-assistant story 01, protocol v1). Requires: none
67. [x] 1912581 As a user, I want the assistant mode to show my last conversation after a restart and start a new one with Ctrl+N or "/new" so that I can pick up where I left off (cross-repo: npu-assistant story 22, protocol v2). Requires: #66
68. [x] 08eb78e As a user, I want a conversation list in the assistant mode, opened with Tab, filtered by typing and resumed with Enter so that I can find and continue an earlier conversation (cross-repo: npu-assistant story 23, protocol v3). Requires: #67
69. [x] 77fcb13 As a user, I want to delete a conversation with Del and clear everything with "/clear", each after a confirmation, so that I control what the assistant keeps (cross-repo: npu-assistant story 24, protocol v4). Requires: #68
76. [x] 9f03689 As a developer, I want the control center keyboard probe (tests/qml/controlcenter-keyboard.mjs) to pass again so that `make check` is green; it fails on main (22d4149) since at least 2026-12-19, expecting "Tab focus, Space activation and Escape close".
77. [x] 2a4ab98 As a developer, I want the control center NPU summary probe (tests/qml/controlcenter-npu-summary.mjs) to pass again so that `make check` is green; it fails every run on main (dd95a99) with "NPU detail leaked into summary: 45%", hidden until #76 since `make check` stopped earlier.
78. [x] c83c23f As the owner, I want /code and /npu to switch the assistant's mode, and to see the mode, the qwen3.6 loading notice, a refusal's reason and the eviction question, so that coding mode is usable from the notch (cross-repo: npu-assistant story 34, protocol v8; story file in the npu-assistant plan, docs/plans/assistant-v2/stories/34-notch-coding-mode.md). Requires: #69

## Wallpaper work status

- #27: wallpaper command view implemented and locally verified; functionality is present in `main`. The historical status of PR #26 has not been independently verified here.
- #34: fullscreen Quick Wallpaper picker implemented and merged into `main` via PR #27 (squash commit `1c7a44e`). The maintainer confirmed that both CI jobs passed and that local image/video preview, transitions and persistence worked.
- #34 validation limitations: multi-monitor behavior was not tested because a second monitor was unavailable. Other unconfirmed manual edge cases (Escape/persistence, lock/session interactions, focus and click-through restoration, missing files and decoder failures) are not marked as passed; issues discovered later can be handled in follow-up stories.
- The unreliable nested Hyprland compositor CI probe was removed. Functional validation was performed on the maintainer's own environment, not through that hosted compositor probe.
- No open stories remain (2026-11-19): #24 and #25 were dropped (#24 too unlikely to occur, #25 blocked by Quickshell submenu loading) and #42 was closed without a full audit because multi-monitor works in daily use. #35 was split into #50 (screensaver phase) and #51 (screensaver command view), both done.
- The glow stories (#39, #44, #45, #49) were dropped: the glow did not read well on screen. New visual-feedback ideas go through `/flow:idea` as fresh stories.
- #35-#39 cover plan SHOULD items that had no backlog entry: the screensaver, security and webapp command views (plan line 335), the calendar month view (line 337) and the notification glow pulse (line 338).
- #41 comes from a question after #28 shipped: on the host one dry-run takes ~130 ms, the nine in series ~1.1 s and unbounded ~0.18 s at ~5.7 cores, so a disk cache plus a prefetch when the launcher opens (and three dry-runs at a time) removes most of the wait.
79. [x] 212657a As the owner, I want the notch to show the game and battery questions, with Enter to go on and Esc to drop the question, so that both work from the notch (cross-repo: npu-assistant story 39, protocol v9; story file in the npu-assistant plan, docs/plans/assistant-v2/stories/39-notch-game-and-battery-questions.md). Requires: #78
80. [ ] As a developer, I want the tray short-menu probe (tests/qml/tray-menu-size.mjs, "a short menu grows the notch below half the screen") to pass again so that `make check` is green; on 2026-12-21 it failed 3 of 4 isolated runs on main (8c539be).
81. [x] 68ce1dd As the owner, I want the notch to speak the current protocol, tell the service when I am away (locked and idle 5 min) and back, and show an "answering without memory" row, so that the assistant works from the notch again and consolidates while I am away (cross-repo: npu-assistant story 57, protocol v14; story file in the npu-assistant plan, docs/plans/assistant-v2/stories/57-notch-presence-and-protocol.md). Requires: #79
82. [x] 1c8ae35 As the owner, I want a `/consolidate` command in assistant mode that runs consolidation now, with its battery and eviction questions, Esc to cancel and the result (promoted and discarded, nothing to consolidate, memory unavailable, cancelled), so that I can consolidate from the notch (cross-repo: npu-assistant story 58, protocol v14; story file in the npu-assistant plan, docs/plans/assistant-v2/stories/58-notch-consolidate-now.md). Requires: #81
83. [x] 09a0cdf As the owner, I want a `/digest` command in assistant mode that shows every consolidation run (day and time, outcome, promoted memory titles, discarded count) and whether a run is going or the last one aborted, with Esc to close it, so that I can see what the assistant remembers from the notch (cross-repo: npu-assistant story 59, protocol v14; story file in the npu-assistant plan, docs/plans/assistant-v2/stories/59-notch-digest.md). Requires: #82
