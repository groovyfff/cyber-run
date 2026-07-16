#!/usr/bin/env python3
"""Inject CrazyGames SDK v3 into exported index.html."""
from pathlib import Path

INDEX = Path(__file__).resolve().parents[2] / "build" / "web" / "index.html"

SDK_TAG = '<script src="https://sdk.crazygames.com/crazygames-sdk-v3.js"></script>'
INIT_BLOCK = """
		(function() {
			try {
				var h = window.location.hostname;
				var p = new URLSearchParams(window.location.search);
				window.__AETHERLINE_QA_MODE__ = (h === 'localhost' || h === '127.0.0.1' || p.get('qa') === '1');
			} catch (e) {}
		})();
		(async function() {
			try {
				if (window.CrazyGames && window.CrazyGames.SDK) {
					await window.CrazyGames.SDK.init();
				}
			} catch (e) {
				console.warn('CrazyGames SDK init failed:', e);
			}
			return engine.startGame({
"""

def main() -> None:
    text = INDEX.read_text(encoding="utf-8")
    if SDK_TAG not in text:
        text = text.replace(
            '<link rel="apple-touch-icon"',
            SDK_TAG + '\n<link rel="apple-touch-icon"',
            1,
        )
    if "CrazyGames.SDK.init" not in text:
        text = text.replace(
            "\t\tsetStatusMode('progress');\n\t\tengine.startGame({",
            "\t\tsetStatusMode('progress');\n" + INIT_BLOCK,
            1,
        )
        text = text.replace(
            "\t\t}, displayFailureNotice);\n\t}",
            "\t\t}).then(() => {\n\t\t\tsetStatusMode('hidden');\n\t\t}, displayFailureNotice);\n\t\t})();\n\t}",
            1,
        )
    INDEX.write_text(text, encoding="utf-8")
    print("Patched", INDEX)


if __name__ == "__main__":
    main()
