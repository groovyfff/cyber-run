# Mobile QA Report

**Date verified:** 2026-07-16  
**Method:** Playwright Chromium viewport emulation on exported Web build

## Viewports tested

| Resolution | Screenshot | Notes |
|------------|------------|-------|
| 1920×1080 | `01_loading_or_menu_desktop_1920.png` | Menu scales with expand aspect |
| 1280×720 | `02_main_menu.png` | Reference desktop layout |
| 821×462 | `01_loading_or_menu_mobile_821.png` | Menu readable after CenterContainer fix |
| 800×450 | `01_loading_or_menu_mobile_800.png` | Menu readable |

## Not tested this pass

| Requirement | Status |
|-------------|--------|
| 907×510, 1077×606, 1366×768, 1536×864 | **Not captured** |
| Real mobile device browser | **Not available** |
| Swipe left/right/up/down | **Not automated** |
| Touch attack / filament / ability buttons | **Not automated** |
| Portrait rotation prompt | **Not verified** |
| Safe-area HUD inset | **Not verified in gameplay** (gameplay not reached) |
| Touch overlap check | **Not verified in gameplay** |

## Touch system (code review)

- `InputManager` swipe detection: 50 px min, 0.4 s max (`touch_enabled` auto-detect).
- `touch_controls.gd` exists in gameplay scene (not exercised in audit).

## Mobile verdict

**Partial pass** — menu renders at small landscape sizes without black screen. Full touch gameplay verification **pending** manual or device testing.
