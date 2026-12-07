# Valheim AFK Leveling Tool — Design

## Goal
Standalone AHK v2 tray tool that automates skill leveling in Valheim (run, jump), optional auto-eat, and an AFK timer that logs out before a raid can hurt the base. No global hotkeys; activated only via its own tray icon.

## Files (chezmoi source `dot_Autohotkey/`)
- `executable_valheim_afk.ahk` — standalone script, `#SingleInstance Force`, launched manually (not in `main.ahk`).
- `Lib/tray_tool.ahk` — shared helper for future tray tools: custom icon + tooltip, left-click opens GUI, right-click menu (Open, Stop all, Exit).
- `tests/executable_valheim_afk_test.ahk` — unit tests for pure logic (same pattern as `capture_test.ahk`).
- Settings persisted to `valheim_afk.ini` next to the script (not tracked in git).

## GUI (opened by tray left-click)
Sections: Run, Jump, Auto-eat, Leave. Live-editable timing fields, Start/Stop per macro, status line with current phase and countdown. Run and Jump are mutually exclusive (same position, conflicting keys).

## Macros (defaults are starting guesses, all editable)
- **Run:** hold Shift 6 s, rest 10 s, repeat. Auto-run assumed on. Wiki regen ≈ 6–12 stamina/s after ~1 s delay. Vanilla run drain unconfirmed.
- **Jump:** 6 jumps, 700 ms spacing, rest 8 s. Vanilla jump cost unconfirmed.
- **Auto-eat:** optional checkbox. Hotbar key `8` (configurable), eat at start then every 18 min (onion soup: 60 stamina, 20 min). Eating occurs between bursts, never mid-burst.
- **Safety:** keys sent only while `valheim.exe` is the active window; otherwise macro pauses and status says so.

## AFK timer and leave
- Default limit 60 min from Start (configurable), countdown in GUI. On expiry or manual "Leave now": stop macros, Esc, click Log Out, confirm.
- Optional checkbox: after reaching main menu, click Quit to desktop.
- Click targets stored as percentages of window size, each with a "Pick" button (3 s countdown, hover target, records position).
- Rationale: wiki says 20% raid roll every 46 real minutes, only near a base; 60 min ≈ one roll of risk. Screen-based raid detection deferred.

## Testing
Unit tests: phase scheduler, ini round-trip, percent-to-pixel conversion. Game behaviour not testable here; user tunes timings in play.

## Out of scope
Raid detection, auto-craft/other skills, startup registration.
