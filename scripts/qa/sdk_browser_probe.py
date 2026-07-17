#!/usr/bin/env python3
"""Probe SDK boot on both supported local hostnames in the real export."""
from __future__ import annotations

import json
import time

from playwright.sync_api import sync_playwright


def main() -> int:
    results = []
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(headless=True)
        for url in (
            "http://127.0.0.1:8765/index.html",
            "http://localhost:8765/index.html",
        ):
            page = browser.new_page(viewport={"width": 1280, "height": 720})
            page_errors: list[str] = []
            console_errors: list[str] = []
            page.on("pageerror", lambda error: page_errors.append(str(error)))
            page.on(
                "console",
                lambda message: console_errors.append(message.text)
                if message.type == "error"
                else None,
            )
            page.goto(url, wait_until="load", timeout=120_000)
            page.wait_for_selector("canvas", timeout=120_000)
            time.sleep(14)
            results.append(
                {
                    "url": url,
                    "sdk_state": page.evaluate("() => window.__neonVelocitySdkState"),
                    "sdk_error": page.evaluate("() => window.__neonVelocitySdkError || null"),
                    "page_errors": page_errors,
                    "console_errors": console_errors,
                }
            )
            page.close()
        browser.close()
    print(json.dumps(results, indent=2))
    return 0 if all(not item["page_errors"] and not item["console_errors"] for item in results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
