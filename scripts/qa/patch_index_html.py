#!/usr/bin/env python3
"""Validate the CrazyGames SDK v3 block in the exported index.html."""
from pathlib import Path

INDEX = Path(__file__).resolve().parents[2] / "build" / "web" / "index.html"

SDK_URL = "https://sdk.crazygames.com/crazygames-sdk-v3.js"

def main() -> None:
    text = INDEX.read_text(encoding="utf-8")
    if SDK_URL not in text:
        raise RuntimeError("CrazyGames SDK v3 URL missing from exported HTML")
    if "CrazyGames.SDK.init" not in text:
        raise RuntimeError("CrazyGames SDK init call missing from exported HTML")
    if "DOMContentLoaded" not in text:
        raise RuntimeError("CrazyGames SDK must load after DOMContentLoaded")
    print("Verified", INDEX)


if __name__ == "__main__":
    main()
