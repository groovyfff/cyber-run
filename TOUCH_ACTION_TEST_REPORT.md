# Touch Action Test Report

Real CDP touch events were dispatched to the exported canvas at 821x462, with a
450x800 portrait test. Each action used the visible player flow and touch HUD.

| Assertion | Result | Evidence |
|---|---|---|
| Swipe left moves to the left lane | PASS | `touch-swipe-left-821x462.png` |
| Swipe right moves to the right lane | PASS | `touch-swipe-right-821x462.png` |
| Swipe up enters the jump pose/state | PASS | `touch-swipe-up-jump-821x462.png` |
| Swipe down enters slide | PASS | `touch-swipe-down-slide-821x462.png` |
| Attack button triggers attack | PASS | `touch-attack-821x462.png` |
| Filament button produces the cyan energy ribbon/action | PASS | `touch-filament-821x462.png` |
| Ability button activates selected Ember Relay's Ignition Pulse | PASS | `touch-ember-ability-final-821x462.png` |
| Pause button opens Pause; Resume returns control | PASS | `touch-pause-821x462.png` |
| Portrait layout shows rotation prompt | PASS | `touch-portrait-rotation-prompt-450x800.png` |

All paths above are relative to `qa/screenshots/final_release/`. The touch action is
mapped separately from dodge/keyboard Shift, and UI touches are accepted by HUD
controls rather than the gameplay gesture region.

Not fully verified: exact action assertions were not repeated at every requested
size (800x450, 907x510, 1077x606, 1280x720), and multi-touch/focus-loss recovery was
not exhaustively instrumented. The complete touch matrix therefore remains open.
