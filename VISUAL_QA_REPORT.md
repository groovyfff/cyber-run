# Visual QA Report

**Date verified:** 2026-07-16  
**Build tested:** `build/web/index.html` via `http://localhost:8765/index.html`  
**Screenshots:** `qa/screenshots/` (10 captures + `main_menu_fixed.png`)

## Browser console (verified)

| Check | Result |
|-------|--------|
| JavaScript page errors | **0** (`page_errors: []`) |
| CrazyGames SDK loaded | **Yes** (`CrazyGames.SDK` v3.8.0, environment: local) |
| SaveService | **localStorage** active |
| WebGL | **WebGL 2.0** (Chromium headless) |
| Godot warnings | Screen-space AA unavailable on GL Compatibility (non-fatal) |
| Failed file requests | **None observed** |

## What visibly works

- Game boots to main menu with readable title, six navigation buttons, animated particle background.
- UI color language (charcoal / cyan / violet) is consistent on menu screens.
- **Kestrel-9** uses code-generated skeletal rig with procedural pose blending and scarf secondary motion.
- **8 enemy types** use distinct skeletal silhouettes with procedural idle/attack animation.
- **3 bosses** now use dedicated rig builders (`BossRigBuilder`) with phase-aware procedural animation.
- District props (solar panels, cranes, pipes, fracture chunks) render in segments.
- Enemy defeat uses stylized geometric dissolve (no gore).

## What is visibly broken / unfinished

| Area | Status |
|------|--------|
| Main menu layout (first audit) | **Fixed** — was clipped off-screen due to anchor/entrance animation; now uses `CenterContainer` column |
| Automated PLAY → gameplay capture | **Did not transition** in headless audit (screenshot bytes unchanged); manual click may be required |
| Non-Kestrel characters (5) | Still **primitive box meshes** via `CharacterModelBuilder` |
| Environment buildings | Still **low-poly boxes** with window strips — readable but not final art |
| Boss arenas | Telegraph indicators only; no unique arena geometry per boss |
| Character select 3D preview | **Text cards only** — no in-menu model viewport |
| Imported skin-weighted GLB hero | **Not present** — rigs are runtime `BoneAttachment3D` primitives |
| UI screens (settings, credits, results) | Functional but **minimal**; not fully re-audited after menu fix |

## Prototype scenes still visible

- Campaign gameplay at distance still reads as **geometric rooftops + box buildings**.
- Boss bodies are **stylized primitive rigs**, improved over raw boxes but not cinematic models.
- Other playable characters remain **capsule/box assemblies**.

## Screenshot index

| File | State captured |
|------|----------------|
| `01_loading_or_menu_desktop_1920.png` | Menu @ 1920×1080 |
| `01_loading_or_menu_desktop_1280.png` | Menu @ 1280×720 |
| `01_loading_or_menu_mobile_821.png` | Menu @ 821×462 |
| `01_loading_or_menu_mobile_800.png` | Menu @ 800×450 |
| `02_main_menu.png` | Main menu (post layout fix) |
| `03_tutorial_gameplay.png` | **Still menu** (automation did not enter run) |
| `04_pause.png` | Menu (pause not reached) |
| `05_missions.png` – `07_settings.png` | Navigation attempts |
| `main_menu_fixed.png` | Centered menu reference |

## Production readiness verdict

**NOT production-ready.** Core loop loads and menus are navigable, but visible prototype geometry remains for most characters, environments, and several UI flows. Do not ship until gameplay screenshots confirm animated Kestrel-9 in-world and boss missions are manually play-tested.
