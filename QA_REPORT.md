# QA Report

Test target: exported WebGL build at `http://127.0.0.1:8765/index.html`, 17 July 2026.

Verified facts:

- Production flow contains one mode: Endless Run.
- Visible `START RUN` path reaches a real 3–2–1 countdown, gameplay, collision death, results, one-click restart, and main menu.
- Score timing browser test passed: countdown 0; active values 0, 1, 2, 3; a 2.2-second pause left score unchanged at 3.
- Best score survived a full browser refresh (6 before and after refresh in the final normal-flow run).
- Exact touch assertions passed at 821x462 for left, right, jump, slide, pause, and resume. Portrait prompt passed at 450x800.
- Player asset inspection: one skinned MeshInstance3D, 18-bone Skeleton3D, 19 animation clips.
- Content inspection: 15 obstacle types; every type instantiated a final mesh and at least one matching collision shape/physics node.
- Route metadata stress test: 50,000 transitions, 35 templates, zero reported metadata failures, deterministic seed 7049.
- SDK static suite: 11/11. Browser SDK probe: ready on both localhost hostnames, zero page or console errors.
- A 306-second headed WebGL run completed through visible UI at the 28 m/s cap; active segments stayed between 16 and 18, with zero page or console errors.

Limits still stated explicitly:

- The 50,000-transition test validates template metadata and safe-lane solutions; it is not 50,000 live physics simulations.
- Browser memory instrumentation returned no usable WebAssembly memory value, so memory stability is not certified from that counter.
- The full requested resolution matrix, all obstacle screenshots, and visual review of every one of the 19 clips from all three camera angles are not complete.

Raw results are under `qa/*.json`; browser evidence is under `qa/screenshots/neon_velocity_final/`.
