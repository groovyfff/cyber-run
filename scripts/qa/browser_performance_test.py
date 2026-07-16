#!/usr/bin/env python3
"""Measure a real exported run entered through the visible Endless button."""
from __future__ import annotations

import json
import time
from pathlib import Path

from playwright.sync_api import sync_playwright


ROOT = Path(__file__).resolve().parents[2]
URL = "http://127.0.0.1:8765/index.html"
OUTPUT = ROOT / "qa" / "performance_browser.json"
SCREENSHOT = ROOT / "qa" / "screenshots" / "final_release" / "performance-endless-60s-browser.png"


def main() -> int:
    console: list[str] = []
    errors: list[str] = []
    snapshot: dict = {}
    started = time.monotonic()

    with sync_playwright() as playwright:
        # Headed mode keeps the WebGL canvas foregrounded and uses the same
        # compositor path as the browser-chrome acceptance captures.
        browser = playwright.chromium.launch(headless=False)
        page = browser.new_page(viewport={"width": 1280, "height": 720})
        page.on("pageerror", lambda error: errors.append(str(error)))

        def record(message) -> None:
            nonlocal snapshot
            text = message.text
            console.append(f"{message.type}: {text}")
            for marker in ("PERFORMANCE_SNAPSHOT ", "RUN_PERFORMANCE "):
                if marker in text:
                    snapshot = json.loads(text.split(marker, 1)[1])

        page.on("console", record)
        page.goto(URL, wait_until="load", timeout=120_000)
        page.wait_for_selector("canvas", timeout=120_000)
        time.sleep(14)

        # Logical 1280x720 coordinate of the visible ENDLESS menu button.
        page.mouse.click(640, 418)
        time.sleep(10)

        actions = ["ArrowLeft", "Space", "KeyJ", "ArrowRight", "KeyK", "ShiftLeft"]
        deadline = time.monotonic() + 240
        index = 0
        while not snapshot and time.monotonic() < deadline:
            key = actions[index % len(actions)]
            page.keyboard.press(key)
            index += 1
            time.sleep(0.75)

        SCREENSHOT.parent.mkdir(parents=True, exist_ok=True)
        page.screenshot(path=str(SCREENSHOT))
        renderer = page.evaluate(
            """() => {
              const canvas = document.querySelector('canvas');
              const gl = canvas && (canvas.getContext('webgl2') || canvas.getContext('webgl'));
              if (!gl) return 'unavailable';
              const ext = gl.getExtension('WEBGL_debug_renderer_info');
              return ext ? gl.getParameter(ext.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER);
            }"""
        )
        browser.close()

    result = {
        "url": URL,
        "entry": "visible ENDLESS button at logical coordinate (640, 418)",
        "qa_bridge_used": False,
        "webgl_renderer": renderer,
        "wall_clock_s": round(time.monotonic() - started, 2),
        "snapshot": snapshot,
        "page_errors": errors,
        "console_errors": [line for line in console if line.startswith("error:")],
        "screenshot": str(SCREENSHOT.relative_to(ROOT)),
    }
    OUTPUT.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(result, indent=2))
    return 0 if snapshot and not errors else 1


if __name__ == "__main__":
    raise SystemExit(main())
