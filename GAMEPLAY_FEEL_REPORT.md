# Gameplay Feel Report

**Date verified:** 2026-07-16  
**Method:** Code audit + partial browser load test (full run automation did not enter gameplay scene)

## Changes implemented this pass

### Player controller (`player_controller.gd`)

| System | Change |
|--------|--------|
| Lane movement | Exponential lerp (`1 - exp(-speed * delta)`) for refresh-rate independence |
| Lane animation | Directional `lane_l` / `lane_r` states from `_lane_dir` |
| Filament | Pull → swing chain (`FILAMENT_PULL` → `FILAMENT_SWING`) |
| Wall jump / vault / finisher | Dedicated processors + animator states |
| Hit-stop | 40 ms on attack overlay |
| Landing / dodge VFX | `VFXManager` dust + audio hooks |
| Coyote time | Via `InputManager` (0.12 s) — **present in code** |

### Animation (`character_animator.gd`)

- 30+ procedural poses with blend easing and upper-body attack overlays.
- Added `vault` and `finisher` poses.
- Scarf secondary motion on dedicated bone (`scarf_secondary_motion.gd`).

### Camera (`camera_controller.gd`)

- Lane anticipation offset from horizontal velocity (unchanged, verified present).
- Flow-tier FOV widening (unchanged, verified present).

## Not verified at runtime this pass

| Item | Reason |
|------|--------|
| 30 / 60 / 120 / 144 FPS parity | No in-browser performance capture completed |
| Perfect-dodge timing feel | Requires live enemy encounter |
| Boss phase fairness | Requires manual boss missions |
| Wall-run exit validation | Requires segment with wall-run zones |
| Input buffering under latency | Code present; not play-tested |

## Code-level assessment

Movement logic uses `delta` in physics processors and exponential easing — **should** be frame-rate independent. Physics tick rate locked to 60 Hz in `project.godot` with `max_physics_steps_per_frame=4`.

## Remaining feel gaps

- No automated confirmation of gameplay-start SDK event during run (menu did not hand off in headless script).
- Finisher state exists but trigger path from combat not fully traced in audit.
- Magnetic pull / boss lane hazards not wired to player controller in verified play session.
