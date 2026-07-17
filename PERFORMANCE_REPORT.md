# Performance Report

Measured 17 July 2026 in the exported WebGL build at `http://127.0.0.1:8765/index.html`. Entry used the visible `START RUN` button; no QA bridge or state injection was present.

## Browser measurements

- Five-minute run: **PASS**, 306 active seconds, final state `RUNNING`, capped speed 28 m/s.
- Generated segments during the run: **633**.
- Active segment window: **16–18**; no route-node accumulation was observed.
- Average FPS: **59.9**.
- Minimum one-second FPS: **55.6**.
- Median / p95 / p99 frame time: **16.67 / 16.67 / 16.67 ms**.
- Maximum frame time: **78.93 ms**.
- Frames above 33.3 ms / 50 ms: **1 / 1**.
- Draw calls at the 60-second snapshot: **242**.
- Performance-sampler object count: **342**.
- Page errors / console errors: **0 / 0**.

Raw result: `qa/endurance_browser.json`. Screenshot: `qa/screenshots/neon_velocity_final/14-endurance-5min.png`.

## Limitations

Godot's Web memory monitor and Chromium's exposed heap metric both returned `0.0`, which is not a usable memory measurement. The bounded 16–18 segment window proves route cleanup, but does not certify total browser-memory stability. A five-restart memory comparison and the full low/medium/high graphics matrix remain unverified.
