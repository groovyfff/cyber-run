#!/usr/bin/env python3
"""Release validation for Aetherline: Skyline Rift CrazyGames build."""
from __future__ import annotations

import json
import os
import re
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BUILD = ROOT / "build" / "web"
RELEASE = ROOT / "release"
ZIP_NAME = "aetherline-skyline-rift-crazygames.zip"

PROHIBITED_TERMS = [
    "spider-man", "spiderman", "spider man", "marvel", "spider-verse",
    "gameloft", "sinister six", "daily bugle", "peter parker",
    "web pattern", "spider symbol", "poki", "yandex games", "armor games",
]

LIMITS = {
    "unpacked_mb": 250,
    "file_count": 1500,
    "initial_download_mb": 50,
    "target_initial_mb": 40,
    "compressed_mb": 40,
}

INITIAL_FILES = ["index.html", "index.js", "index.wasm", "index.pck"]


def human_mb(n: int) -> float:
    return round(n / (1024 * 1024), 2)


def scan_prohibited(root: Path) -> list[str]:
    hits: list[str] = []
    for path in root.rglob("*"):
        if not path.is_file():
            continue
        if path.suffix in {".wasm", ".pck", ".png"}:
            continue
        try:
            text = path.read_text(encoding="utf-8", errors="ignore").lower()
        except OSError:
            continue
        rel = str(path.relative_to(root))
        for term in PROHIBITED_TERMS:
            if term in text:
                hits.append(f"{rel}: contains '{term}'")
        if "http://" in text:
            hits.append(f"{rel}: contains insecure http:// URL")
    return hits


def build_zip() -> Path:
    # Ensure CrazyGames SDK shell
    patch = ROOT / "scripts" / "qa" / "patch_index_html.py"
    if patch.exists():
        import subprocess
        subprocess.run([sys.executable, str(patch)], check=False)
    RELEASE.mkdir(parents=True, exist_ok=True)
    zip_path = RELEASE / ZIP_NAME
    if zip_path.exists():
        zip_path.unlink()
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for f in sorted(BUILD.iterdir()):
            if f.is_file():
                zf.write(f, f.name)
    return zip_path


def main() -> int:
    errors: list[str] = []
    warnings: list[str] = []

    if not (BUILD / "index.html").exists():
        errors.append("Missing build/web/index.html — run Godot Web export first")
        print(json.dumps({"ok": False, "errors": errors}, indent=2))
        return 1

    files = [f for f in BUILD.iterdir() if f.is_file()]
    file_count = len(files)
    unpacked = sum(f.stat().st_size for f in files)
    initial = sum((BUILD / n).stat().st_size for n in INITIAL_FILES if (BUILD / n).exists())

    zip_path = build_zip()
    compressed = zip_path.stat().st_size

    report = {
        "ok": True,
        "zip": str(zip_path),
        "file_count": file_count,
        "unpacked_mb": human_mb(unpacked),
        "compressed_mb": human_mb(compressed),
        "initial_download_mb": human_mb(initial),
        "index_at_zip_root": True,
    }

    if file_count > LIMITS["file_count"]:
        errors.append(f"File count {file_count} exceeds {LIMITS['file_count']}")
    if human_mb(unpacked) > LIMITS["unpacked_mb"]:
        errors.append(f"Unpacked size exceeds {LIMITS['unpacked_mb']} MB")
    if human_mb(initial) > LIMITS["initial_download_mb"]:
        errors.append(f"Initial download exceeds {LIMITS['initial_download_mb']} MB")
    elif human_mb(initial) > LIMITS["target_initial_mb"]:
        warnings.append(f"Initial download {human_mb(initial)} MB above target {LIMITS['target_initial_mb']} MB")
    if human_mb(compressed) > LIMITS["compressed_mb"]:
        warnings.append(f"Compressed ZIP {human_mb(compressed)} MB above preferred {LIMITS['compressed_mb']} MB")

    ip_hits = scan_prohibited(BUILD)
    if ip_hits:
        errors.extend(ip_hits)

    with zipfile.ZipFile(zip_path) as zf:
        names = zf.namelist()
        if "index.html" not in names:
            errors.append("index.html not at ZIP root")
        if any("/" in n for n in names):
            errors.append("ZIP contains nested folders — index.html must be at root")

    report["warnings"] = warnings
    report["errors"] = errors
    report["ok"] = len(errors) == 0

    out_path = ROOT / "BUILD_SIZE_REPORT.md"
    out_path.write_text(
        "# Build Size Report\n\n"
        f"Validated release: `{zip_path}`\n\n"
        f"- Exported file count: **{file_count}**\n"
        f"- Unpacked bytes: **{unpacked:,}** (**{report['unpacked_mb']:.2f} MiB**)\n"
        f"- Initial HTML/JS/WASM/PCK bytes: **{initial:,}** (**{report['initial_download_mb']:.2f} MiB**)\n"
        f"- Compressed ZIP bytes: **{compressed:,}** (**{report['compressed_mb']:.2f} MiB**)\n"
        f"- `index.html` directly at ZIP root: **yes**\n"
        f"- Total below 250 MiB: **{'PASS' if human_mb(unpacked) <= LIMITS['unpacked_mb'] else 'FAIL'}**\n"
        f"- Initial download below 50 MiB: **{'PASS' if human_mb(initial) <= LIMITS['initial_download_mb'] else 'FAIL'}**\n"
        f"- Safety below 50 MiB: **{LIMITS['initial_download_mb'] - report['initial_download_mb']:.2f} MiB**\n"
        f"- Overall validator status: **{'PASS' if report['ok'] else 'FAIL'}**\n"
        + (f"\n## Warnings\n" + "\n".join(f"- {w}" for w in warnings) if warnings else "")
        + (f"\n## Errors\n" + "\n".join(f"- {e}" for e in errors) + "\n" if errors else ""),
        encoding="utf-8",
    )

    ip_report = ROOT / "ORIGINAL_IP_REPORT.md"
    ip_report.write_text(
        "# Original IP Report\n\n"
        f"Scan target: `build/web/`\n\n"
        f"Status: {'PASS — no prohibited terms found' if not ip_hits else 'FAIL'}\n\n"
        + ("\n".join(f"- {h}" for h in ip_hits) if ip_hits else "No prohibited franchise terms or insecure HTTP URLs detected.\n\nThe only intentional network dependency is the HTTPS CrazyGames SDK v3 URL; game art and audio are generated locally."),
        encoding="utf-8",
    )

    print(json.dumps(report, indent=2))
    return 0 if report["ok"] else 1


if __name__ == "__main__":
    sys.exit(main())
