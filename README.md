<div align="center">
  <h1>🚀 Cyber Run: Neon Velocity</h1>
  <p><strong>Third-person endless cyber runner built for Godot 4.7, WebGL 2, and CrazyGames.</strong></p>
</div>

---

## 🎮 Play Flow
Experience a seamless transition into action:
**Loading** ➔ **Main Menu** ➔ **3–2–1 Countdown** ➔ **Endless Run** ➔ **Collision/Gap Death** ➔ **Results**
*Hit restart to dive right back into a new countdown instantly!*

## 🕹️ Controls

| Action | Keyboard | Touch / Mobile |
| :--- | :--- | :--- |
| **Lane Left / Right** | `A` / `D` or `Arrow Keys` | Swipe Left / Right |
| **Jump** | `W`, `Up Arrow`, or `Space` | Swipe Up |
| **Slide** | `S` or `Down Arrow` | Swipe Down |
| **Pause** | `Escape` | `PAUSE` Button |

## 🛠️ Build & Local Testing

To build the WebGL version and run a local server:

```bash
cd /home/fsociety2/game2
godot --headless --path . --export-release "Web" build/web/index.html
cd build/web
python3 -m http.server 8765 --bind 127.0.0.1
```
Open [http://127.0.0.1:8765/index.html](http://127.0.0.1:8765/index.html) in your browser.

### Package Validation:

```bash
python3 scripts/qa/validate_release.py
```
**Output:** `release/neon-velocity-null-run-crazygames.zip`

## 📁 Assets & Resources

Editable original assets included in the repository:
- **Player:** `assets/source/player/neon_runner.blend` ➔ `assets/models/player/neon_runner.glb`
- **Environment:** `assets/source/environment/neon_kit.blend` ➔ `assets/models/environment/neon_kit.glb`
- **Atlas Textures:** `assets/textures/`
- **Audio (Music & SFX):** `assets/audio/`

*Note: Blender sources, QA scenes, old campaign content, and test artifacts are excluded from the Web export.*

> Please refer to `LICENSES.md` for proper attribution and provenance.
