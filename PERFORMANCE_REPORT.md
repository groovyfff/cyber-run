# Performance Report

Measured 2026-07-16 in the exported build at `http://127.0.0.1:8765/index.html`.
The run was entered with the visible **ENDLESS** button; QABridge was not present
in the export and no state injection was used.

## 60-second headed-browser sample

- GPU/WebGL renderer: `ANGLE (Intel, Mesa Intel(R) UHD Graphics 630 (CFL GT2), OpenGL ES 3.2)`
- Average FPS: **58.0**
- Minimum one-second FPS: **54.6**
- Median frame time: **16.67 ms**
- 95th percentile: **18.06 ms**
- 99th percentile: **35.54 ms**
- Maximum frame time: **74.99 ms**
- Frames above 33.3 ms: **41**
- Frames above 50 ms: **21**
- Draw calls at capture: **219**
- Node count at capture: **488**
- Active enemies at capture: **6**
- Page errors: **0**
- Console errors: **0**

Raw result: `qa/performance_browser.json`  
Screenshot: `qa/screenshots/final_release/performance-endless-60s-browser.png`

## Unverified performance requirements

Godot's Web performance monitor returned `memory_mb: 0.0`; this is not a valid
memory measurement and does not prove stable memory use. The requested five-minute
endless run, five-restart memory comparison, three-district/three-boss matrix, and
low/medium/high quality matrix have not been completed. This report therefore does
not assert the overall performance completion gate.
