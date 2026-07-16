# QA Report

Release candidate tested 2026-07-16 from the exported browser build.

## Verified

- Web export opens at localhost and reaches the main menu.
- Mission screen constructs 15/15 canonical cards; tutorial is available and
  locked missions remain visible in a working scroll list.
- Visible UI progression was exercised through tutorial, campaigns `m02`-`m12`,
  bosses `b01`-`b03`, and Endless. Pause/resume, results, restart/menu paths, one
  alternate character selection, upgrades, daily screen, settings and credits open.
- Progress and Ember Relay selection survived browser refresh.
- Exported browser console: 0 page errors and 0 console errors in the final
  headed 60-second run. The SDK can emit a non-fatal WebAudio autoplay warning
  before the first gesture in some fresh runs.
- Route stress: 10,000 transitions, 0 failures; canonical templates 30/30.
- SDK static/regression suite: 11/11.
- Release validator: PASS; ZIP root contains `index.html`.
- Original-IP/insecure-URL scan: PASS.

## Not verified / failed completion gates

- Boss fairness is 3/15 required real runs (one per boss).
- Full animation-state visual audit and dedicated animation QA scene are absent.
- Enemy defeat and finisher objectives are not consistently achievable during
  ordinary forward-running combat.
- Full storage failure matrix, real ad success/error callback matrix, full touch
  size/multitouch matrix, five-minute memory test, restart memory-growth test, and
  low/medium/high performance matrix were not completed.
- Art remains code-generated low-poly geometry, not the requested authored GLB/
  Blender asset set. Some foreground and enemy/boss components remain visibly boxy.

This build is playable and substantially repaired, but it does not pass every
absolute completion gate and is not certified production-ready for CrazyGames.

See `NORMAL_USER_FLOW_REPORT.md`, `TOUCH_ACTION_TEST_REPORT.md`,
`BOSS_FAIRNESS_REPORT.md`, `ANIMATION_VISUAL_AUDIT.md`, and `PERFORMANCE_REPORT.md`.
