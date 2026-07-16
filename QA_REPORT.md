# QA Report — Aetherline: Skyline Rift

**Last verified:** 2026-07-16

## Release artifact

| Item | Value |
|------|-------|
| ZIP path | `/home/fsociety2/game2/release/aetherline-skyline-rift-crazygames.zip` |
| `index.html` at ZIP root | **Yes** |
| Compressed size | **10.05 MB** |
| Unpacked size | **38.35 MB** |
| Initial download (wasm+pck+js) | **38.31 MB** |
| File count in ZIP | **12** |
| Under 50 MB hard limit | **Yes** |
| Under 20 MB target | **No** |

## Automated tests

| Test | Result |
|------|--------|
| `validate_release.py` | **PASS** |
| `sdk_test.py` | **11/11 PASS** |
| `route_stress_test.gd` | **10,000 transitions, 0 failures** |
| IP scan (in validate_release) | **PASS** |
| Insecure URL scan | **PASS** |
| Browser audit (`browser_audit.py`) | **Load PASS**, gameplay flow **not confirmed** |

## Browser smoke flow

| Step | Verified |
|------|----------|
| Loading / WASM boot | Yes |
| Main menu | Yes (after UI layout fix) |
| Character selection | Partial (navigation script only) |
| Mission selection | Partial |
| Tutorial / campaign run | **No** (automation stuck on menu) |
| Boss mission | **No** |
| Endless | **No** |
| Pause / results | **No** |

## Known blockers to production

1. Visual prototype content (5 characters, environment boxes, non-imported rigs).
2. Initial WASM load ~38 MB.
3. CrazyGames Data storage tier **not integrated** (localStorage + memory fallback only).
4. Full boss playthrough and mobile touch not verified.
5. FPS / memory profiling not recorded.

## Detailed reports

- `VISUAL_QA_REPORT.md`
- `GAMEPLAY_FEEL_REPORT.md`
- `MOBILE_QA_REPORT.md`
- `SDK_TEST_REPORT.md`
- `BUILD_SIZE_REPORT.md`
- `ORIGINAL_IP_REPORT.md`
