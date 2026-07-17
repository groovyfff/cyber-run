# Neon Velocity: Null Run

Original third-person endless cyber runner for Godot 4.7, WebGL 2, and CrazyGames.
The production build contains one mode: **Endless Run**.

## Play flow

Loading → Main Menu → 3–2–1 → Endless Run → Collision/Gap Death → Results.
Restart begins a new countdown with one click.

## Controls

| Action | Keyboard | Touch |
|---|---|---|
| Lane left/right | A/D or arrow keys | Swipe left/right |
| Jump | W, Up, or Space | Swipe up |
| Slide | S or Down | Swipe down |
| Pause | Escape | PAUSE button |

## Build and local browser test

```bash
cd /home/fsociety2/game2
godot --headless --path . --export-release "Web" build/web/index.html
cd build/web
python3 -m http.server 8765 --bind 127.0.0.1
```

Open `http://127.0.0.1:8765/index.html`.

Package validation:

```bash
python3 scripts/qa/validate_release.py
```

Output: `release/neon-velocity-null-run-crazygames.zip`.

## Editable original assets

- Player source: `assets/source/player/neon_runner.blend`
- Player runtime model: `assets/models/player/neon_runner.glb`
- Environment source: `assets/source/environment/neon_kit.blend`
- Environment runtime kit: `assets/models/environment/neon_kit.glb`
- Atlas sources: `assets/textures/`
- Original compressed music and effects: `assets/audio/`

Blender sources, QA scenes, old campaign content, and test artifacts are excluded
from the Web export. See `LICENSES.md` for provenance.
