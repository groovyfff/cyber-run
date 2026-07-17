# Visual QA Report

The rebuild uses one original cyber runner and one coherent neon environment kit.

- Player: `assets/models/player/neon_runner.glb`, generated from editable `assets/source/player/neon_runner.blend`.
- Structure: one weighted mesh, one 18-bone humanoid skeleton, one AnimationPlayer with 19 clips.
- Appearance: graphite athletic suit, cyan/teal emissive panel seams, narrow visor, aerodynamic helmet, shaped gloves and boots, asymmetric shoulder/back modules, and twin trail emitters.
- Environment kit: `assets/models/environment/neon_kit.glb`, from `assets/source/environment/neon_kit.blend`.
- Atlases: `assets/textures/neon_runner_atlas.png`, `neon_environment_trim.png`, and `neon_obstacle_atlas.png`, all 1024x1024 RGBA.
- Four seamless runtime phases: open grid city, data tunnel, reactor corridor, and null void.

The inspected player is not a BoneAttachment primitive assembly: Godot reports one MeshInstance3D and an 18-bone Skeleton3D. The authored source was built with Blender automation and should not be represented as hand-sculpted production art.

Browser screenshots are stored under `qa/screenshots/neon_velocity_final/`. They cover menu, countdown, run, lane change, jump, slide, collision/death, results, restart, refresh persistence, portrait prompt, and performance/endurance captures.

Incomplete visual evidence: separate browser screenshots for all 15 obstacle types, every environment phase, settings/credits, and every animation clip from front/side/rear.
