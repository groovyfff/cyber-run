# Gameplay Feel Report

The production loop is a pure three-lane endless runner with automatic forward motion. Combat, attacks, enemies, finishers, Filament actions, bosses, and mission objectives were removed.

Implemented and exercised in the exported browser build: queued smooth lane changes, buffered jump, coyote time, slide collider replacement, frame-rate-independent forward speed, pause/resume, FOV scaling, lane-aware camera anticipation, trails, impact flash, hit-stop, slow-time death, geometric fragments, results, restart, and persistent best score.

Difficulty is driven by active elapsed time. Tiers begin at 0, 20, 45, 90, and 150 seconds. Forward speed interpolates from 14 m/s to a capped 28 m/s over 165 seconds. Segment eligibility and moving-hazard speed also increase by tier.

Death uses one guarded `impact()` entry point: it freezes movement and score, records the obstacle kind, plays impact/death animation and audio, breaks trails, emits fragments and a shockwave, applies reduced-flash/shake settings, then opens results.
