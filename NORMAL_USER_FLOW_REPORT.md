# Normal User Flow Report

Tested against the exported WebGL build served from
`http://127.0.0.1:8765/index.html`. The export excludes `scripts/qa` and `qa`;
QABridge and direct scene commands were not available.

## Missions defect

Root cause: the mission screen created full-rect `Control` nodes and applied anchor
presets before those nodes were parented. In Web export their reference rectangle
was zero-sized, leaving the `ScrollContainer`/card list clipped to zero. The data
still existed, which is why direct QA scene transitions had hidden the defect.

Fix: `scripts/ui/mission_select.gd` now parents layout nodes before applying
`set_anchors_and_offsets_preset`, gives the scroll/list explicit expanding size
flags, rebuilds canonical data through `MissionManager` when needed, always renders
locked missions, and shows a visible error panel plus `push_error` if data is empty.
The same parent-first layout correction was applied to menu controls.

- Canonical mission data: **15**
- Constructed mission cards: **15**
- Cards represented in the scroll list: **15**
- Simultaneously visible at 1280x720: **4 complete cards plus part of the fifth**
- Tutorial unlocked on a fresh save: **yes**
- Mouse-wheel scrolling: **verified**

## Flow results

Through visible buttons and ordinary keyboard/mouse/touch input, the following were
observed: load/menu; Missions; tutorial start and completion; result/reward/menu;
character unlock/select and persistence after refresh; campaign progression through
`m02`-`m12`; one successful run each of `b01`, `b02`, `b03`; Endless start, failure,
restart/result/menu; pause/resume; save persistence after refresh. Testing was
spread across several browser sessions using the same normal persistent profile,
not captured as one uninterrupted video.

Known gameplay limitation: enemy-defeat/finisher objectives were inconsistent in
normal running combat even though the distance-based missions could complete. This
prevents a full normal-flow completion claim.

Browser-chrome evidence:

- `qa/screenshots/final_release/chrome-main-menu-localhost.png`
- `qa/screenshots/final_release/chrome-mission-list-localhost-fullscreen.png`
- Additional results and gameplay evidence: `qa/screenshots/final_release/`
