# Normal User Flow Report

The production build was rebuilt as a single endless runner. Mission selection, campaign progression, bosses, character collection/upgrades, combat, currencies, and daily challenges are excluded from the Web export.

The exported browser flow was entered only through visible controls:

1. Loading completed and the main menu appeared.
2. `START RUN` opened a 3–2–1 countdown with score 0.
3. Gameplay began with score 0.
4. Left/right lane movement, jump, slide, pause, and resume were exercised with ordinary input.
5. The runner was steered through normal inputs until a visible overhead-frame collision; the canonical death path fired once at score 6.
6. Results displayed and stored best score 6.
7. `RESTART` began another countdown with one click.
8. A page refresh loaded best score 6.

Observed browser errors: 0 page errors, 0 console errors. Raw record: `qa/neon_browser_flow.json`.

Screenshots: `qa/screenshots/neon_velocity_final/01-main-menu.png` through `11-best-after-refresh.png`.
