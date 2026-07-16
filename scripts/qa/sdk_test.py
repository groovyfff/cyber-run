#!/usr/bin/env python3
"""Mock CrazyGames SDK lifecycle tests for aetherline bridge expectations."""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RESULTS = []

def record(name: str, passed: bool, detail: str = "") -> None:
    RESULTS.append({"test": name, "passed": passed, "detail": detail})


def main() -> int:
    html = ROOT / "build" / "web" / "index.html"
    record("index_html_exists", html.exists())
    text = html.read_text(encoding="utf-8") if html.exists() else ""
    record("sdk_script_https", "https://sdk.crazygames.com/crazygames-sdk-v3.js" in text)
    record("sdk_async_init", "CrazyGames.SDK.init" in text)
    record("no_http_urls", "http://" not in text.replace("https://", ""))

    bridge = (ROOT / "scripts/platform/crazygames_bridge.gd").read_text(encoding="utf-8")
    record("bridge_gameplay_start", "gameplayStart" in bridge)
    record("bridge_gameplay_stop", "gameplayStop" in bridge)
    record("bridge_loading_events", "loadingStart" in bridge and "loadingStop" in bridge)
    record("bridge_mute_listener", "muteAudio" in bridge or "check_mute_audio" in bridge)

    ad = (ROOT / "scripts/platform/ad_service.gd").read_text(encoding="utf-8")
    record("ad_duplicate_guard", "_reward_processed" in ad)
    record("ad_mute_on_start", "mute_all" in ad)
    record("ad_restore_on_finish", "_restore_game_state" in ad)

    passed = sum(1 for r in RESULTS if r["passed"])
    report = ROOT / "SDK_TEST_REPORT.md"
    report.write_text(
        "# SDK Test Report\n\n"
        f"Automated checks: {passed}/{len(RESULTS)} passed\n\n"
        + "\n".join(
            f"- [{'x' if r['passed'] else ' '}] {r['test']}"
            + (f": {r['detail']}" if r["detail"] else "")
            for r in RESULTS
        )
        + "\n",
        encoding="utf-8",
    )
    print(json.dumps({"passed": passed, "total": len(RESULTS)}, indent=2))
    return 0 if passed == len(RESULTS) else 1


if __name__ == "__main__":
    sys.exit(main())
