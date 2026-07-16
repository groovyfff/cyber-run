# Aetherline: Skyline Rift

Third-person 3D lane-based action runner for **CrazyGames**, built with **Godot 4.7** (GL Compatibility / WebGL 2).

## Engine

- Godot 4.7.stable
- GDScript
- Renderer: `gl_compatibility`

## Build

```bash
# Export Web release (requires Godot 4.7+ with export templates)
godot --headless --path . --export-release "Web" build/web/index.html

# Validate and package release ZIP
python3 scripts/qa/validate_release.py
```

Output ZIP: `release/aetherline-skyline-rift-crazygames.zip`

## Local testing

```bash
cd build/web
python3 -m http.server 8080
# Open http://localhost:8080/index.html
```

Use Chrome or Edge for best results. Firefox is supported; Safari compatibility is attempted.

## Controls

| Action | Keyboard | Mouse | Touch |
|--------|----------|-------|-------|
| Move left/right | A / D or arrows | — | Swipe |
| Jump | W / Up / Space | — | Swipe up |
| Slide | S / Down | — | Swipe down |
| Attack | J | Left click | Tap |
| Filament | K | Right click | Hold button |
| Dodge / Ability | Shift | — | Ability button |
| Pause | Escape | — | Pause HUD |

## SDK integration

- HTML shell loads `https://sdk.crazygames.com/crazygames-sdk-v3.js` before the Godot engine.
- `scripts/platform/crazygames_bridge.gd` (autoload `PlatformBridge`) calls:
  - `SDK.init()` via JS bridge
  - `gameplayStart()` / `gameplayStop()`
  - `sdkGameLoadingStart()` / `sdkGameLoadingStop()`
  - Midgame and rewarded ads
  - Platform `muteAudio` override
- `scripts/platform/ad_service.gd` pauses gameplay/audio during ads.
- `scripts/save/safe_save_service.gd` uses CrazyGames Data when available, guarded
  localStorage otherwise, and an in-memory fallback when persistent storage fails.

## Performance settings

Quality tiers in `PerformanceManager`: low / medium / high — adjusts particles, shadows, enemy cap, and environment density.

## Content

- 15 missions (1 tutorial + 11 campaign + 3 boss)
- 6 playable characters
- 3 districts, 30 route segment templates
- 8 enemy archetypes, 3 bosses
- Endless mode

## QA and reports

```bash
python3 scripts/qa/sdk_test.py
godot --headless --path . -s res://scripts/qa/route_stress_test.gd
python3 scripts/qa/validate_release.py
# Optional browser capture (venv + Playwright):
python3 -m venv .venv-qa && .venv-qa/bin/pip install playwright
.venv-qa/bin/playwright install chromium
.venv-qa/bin/python scripts/qa/browser_audit.py
```

Reports: `QA_REPORT.md`, `NORMAL_USER_FLOW_REPORT.md`, `VISUAL_QA_REPORT.md`,
`GAMEPLAY_FEEL_REPORT.md`, `MOBILE_QA_REPORT.md`, `TOUCH_ACTION_TEST_REPORT.md`,
`BOSS_FAIRNESS_REPORT.md`, `ANIMATION_VISUAL_AUDIT.md`, `PERFORMANCE_REPORT.md`,
`SDK_TEST_REPORT.md`, `BUILD_SIZE_REPORT.md`, and `ORIGINAL_IP_REPORT.md`.

**Production status (2026-07-16):** Exportable and playable with the CrazyGames SDK
wired, but **not certified production-ready**. All six characters have distinct
original code-generated skeletal meshes; they are not authored GLB assets, several
visual and combat systems remain below the requested production bar, and multiple
absolute QA gates are incomplete. See `QA_REPORT.md` and `VISUAL_QA_REPORT.md`.

## License

See `LICENSES.md`.
