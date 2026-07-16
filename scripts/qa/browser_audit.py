#!/usr/bin/env python3
"""Browser QA capture for Aetherline Web build."""
from __future__ import annotations

import json
import sys
import time
from pathlib import Path

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "qa" / "screenshots"
URL = "http://localhost:8765/index.html"

VIEWPORTS = [
    ("desktop_1920", 1920, 1080),
    ("desktop_1280", 1280, 720),
    ("mobile_821", 821, 462),
    ("mobile_800", 800, 450),
]


def capture_canvas(page, name: str) -> dict:
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"{name}.png"
    data = page.evaluate(
        """() => {
        const c = document.querySelector('canvas');
        if (!c) return null;
        return c.toDataURL('image/png');
    }"""
    )
    if not data:
        return {"name": name, "ok": False, "error": "no canvas"}
    import base64

    raw = base64.b64decode(data.split(",", 1)[1])
    path.write_bytes(raw)
    return {"name": name, "ok": True, "path": str(path), "bytes": len(raw)}


def main() -> int:
    logs: list[str] = []
    shots: list[dict] = []
    errors: list[str] = []

    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        context = browser.new_context()
        page = context.new_page()
        page.on("console", lambda m: logs.append(f"{m.type}: {m.text}"))
        page.on("pageerror", lambda e: errors.append(str(e)))

        page.goto(URL, wait_until="load", timeout=120000)
        page.wait_for_selector("canvas", timeout=120000)
        time.sleep(10)

        for vp_name, w, h in VIEWPORTS:
            page.set_viewport_size({"width": w, "height": h})
            time.sleep(2)
            shots.append(capture_canvas(page, f"01_loading_or_menu_{vp_name}"))

        # Main menu should be visible — click center play area via keyboard
        page.keyboard.press("Tab")
        time.sleep(0.5)
        page.set_viewport_size({"width": 1280, "height": 720})
        time.sleep(2)
        shots.append(capture_canvas(page, "02_main_menu"))

        # Click PLAY (center column, first button)
        page.mouse.click(640, 400)
        time.sleep(10)
        shots.append(capture_canvas(page, "03_tutorial_gameplay"))

        page.keyboard.press("Escape")
        time.sleep(1.5)
        shots.append(capture_canvas(page, "04_pause"))

        page.keyboard.press("Escape")
        time.sleep(1)
        page.mouse.click(200, 40)
        time.sleep(1)
        shots.append(capture_canvas(page, "05_missions"))

        page.mouse.click(120, 40)
        time.sleep(1)
        page.mouse.click(640, 480)
        time.sleep(1)
        shots.append(capture_canvas(page, "06_characters"))

        page.mouse.click(120, 40)
        time.sleep(1)
        page.mouse.click(640, 560)
        time.sleep(1)
        shots.append(capture_canvas(page, "07_settings"))

        sdk = page.evaluate(
            """() => ({
            crazygames: typeof window.CrazyGames !== 'undefined',
            sdk: typeof window.CrazyGames !== 'undefined' && !!window.CrazyGames.SDK,
        })"""
        )

        browser.close()

    report = {
        "url": URL,
        "screenshots": shots,
        "console_logs": logs[-50:],
        "page_errors": errors,
        "sdk": sdk,
        "js_error_count": len([l for l in logs if l.startswith("error:")]) + len(errors),
    }
    out_json = ROOT / "qa" / "browser_audit.json"
    out_json.write_text(json.dumps(report, indent=2))
    print(json.dumps(report, indent=2))
    return 0 if not errors else 1


if __name__ == "__main__":
    sys.exit(main())
