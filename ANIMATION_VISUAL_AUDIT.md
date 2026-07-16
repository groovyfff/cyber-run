# Animation Visual Audit

The production player path uses a shared 21-bone `Skeleton3D` created by
`scripts/characters/modular_hero_builder.gd`, weighted `ArrayMesh` surfaces from
`scripts/characters/humanoid_skin_mesh.gd`, blended procedural poses from
`scripts/characters/character_animator.gd`, and bounded scarf secondary motion.

Implemented pose states are: idle, intro, run, fast run, lane left/right (shared
run pose), jump anticipation, jump rise, fall, soft landing, hard landing, slide,
vault, wall run left/right, wall jump, dodge left/right, perfect dodge, quick
attack, heavy attack, air attack, filament launch/pull/swing, finisher, hit,
stumble, victory, and defeat. Upper-body quick/air attack overlays are supported.

Visual browser evidence exists for running, jumping, sliding, attacks, filament,
wall running, boss encounters, victory, and defeat/results. A dedicated exported
animation QA scene cycling every state was not created, and every state has not
received a frame-by-frame visual deformation/foot-slide audit. Animation clips are
procedural poses, not imported authored clips. The requested animation completion
gate is therefore not met.
