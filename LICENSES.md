# Licenses

## Engine

- **Godot Engine** — MIT License — https://godotengine.org/license

## Game content

All characters, environments, UI, shaders, scripts, and procedural audio in this repository are original works created for *Aetherline: Skyline Rift*.

### Character and enemy rigs (code-generated, original IP)

| Asset | Source | License |
|-------|--------|---------|
| Six shared-skeleton hero variants (`modular_hero_builder.gd`, `humanoid_skin_mesh.gd`) | Original, created in-project | Proprietary / project-owned |
| Procedural hero animator (`scripts/characters/character_animator.gd`) | Original, created in-project | Proprietary / project-owned |
| Scarf secondary motion (`scripts/characters/scarf_secondary_motion.gd`) | Original, created in-project | Proprietary / project-owned |
| Enemy rigs ×8 (`scripts/characters/enemy_rig_builder.gd`) | Original, created in-project | Proprietary / project-owned |
| Boss rigs ×3 (`scripts/characters/boss_rig_builder.gd`, `boss_animator.gd`) | Original, created in-project | Proprietary / project-owned |

The hero rigs use weighted `ArrayMesh` surfaces and `Skeleton3D`; enemy and boss
rigs use designed modular mesh attachments. No third-party character models,
textures, audio, or animation clips are bundled. No Blender or GLB source asset is
claimed because none is present.

## Third-party services

- **CrazyGames HTML5 SDK v3** — loaded from `https://sdk.crazygames.com/crazygames-sdk-v3.js` at runtime per CrazyGames platform requirements.

## Fonts

Uses Godot/engine default system fonts (no bundled commercial fonts).
