# Licenses

## Engine

- **Godot Engine** — MIT License — https://godotengine.org/license

## Game content

All characters, environments, UI, shaders, scripts, and procedural audio in this repository are original works created for *Aetherline: Skyline Rift*.

### Character and enemy rigs (code-generated, original IP)

| Asset | Source | License |
|-------|--------|---------|
| Kestrel-9 skeletal rig (`scripts/characters/kestrel_rig_builder.gd`) | Original, created in-project | Proprietary / project-owned |
| Kestrel-9 procedural animator (`scripts/characters/character_animator.gd`) | Original, created in-project | Proprietary / project-owned |
| Scarf secondary motion (`scripts/characters/scarf_secondary_motion.gd`) | Original, created in-project | Proprietary / project-owned |
| Enemy rigs ×8 (`scripts/characters/enemy_rig_builder.gd`, `enemy_animator.gd`) | Original, created in-project | Proprietary / project-owned |
| Boss rigs ×3 (`scripts/characters/boss_rig_builder.gd`, `boss_animator.gd`) | Original, created in-project | Proprietary / project-owned |

These rigs use Godot `Skeleton3D`, `BoneAttachment3D`, and primitive meshes at runtime. No third-party character models, textures, or animation clips are bundled.

## Third-party services

- **CrazyGames HTML5 SDK v3** — loaded from `https://sdk.crazygames.com/crazygames-sdk-v3.js` at runtime per CrazyGames platform requirements.

## Fonts

Uses Godot/engine default system fonts (no bundled commercial fonts).
