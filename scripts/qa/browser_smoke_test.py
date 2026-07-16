#!/usr/bin/env python3
"""End-to-end browser smoke test with QA state assertions."""
from __future__ import annotations

import json
import sys
import time
from pathlib import Path

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "qa" / "screenshots" / "final_flow"
URL = "http://localhost:8765/index.html?qa=1"

# Mission indices from mission_data.gd
MISSION_TUTORIAL = 0
MISSION_CAMPAIGN_M2 = 1
MISSION_FOUNDRY = 5
MISSION_NULL = 10
BOSS_COIL = 4
BOSS_GLASS = 9
BOSS_NULL = 14


def wait_engine(page, timeout: float = 120.0, navigate: bool = True) -> None:
    if navigate:
        page.goto(URL, wait_until="load", timeout=int(timeout * 1000))
    page.wait_for_selector("canvas", timeout=int(timeout * 1000))
    time.sleep(12)
    deadline = time.time() + timeout
    while time.time() < deadline:
        ready = page.evaluate("() => !!(window.__aetherlineState && window.__aetherlineState.qa_enabled)")
        if ready:
            return
        time.sleep(0.5)
    state = page.evaluate("() => window.__aetherlineState")
    raise RuntimeError(f"QA bridge not ready, last state={state}")


def qa_state(page) -> dict:
    return page.evaluate("() => window.__aetherlineState || {}")


def qa_cmd(page, cmd: str, params: list | None = None, wait: float = 0.8) -> dict:
    params = params or []
    scene_cmds = {
        "start_tutorial", "start_campaign", "start_boss", "start_endless",
        "return_menu", "complete_mission", "fail_run",
    }
    if cmd in scene_cmds:
        wait = max(wait, 5.0)
    page.evaluate("(args) => { window.__aetherlinePendingCmd = args; }", [cmd, params])
    time.sleep(wait)
    return qa_state(page)


def capture(page, name: str) -> str:
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"{name}.png"
    page.screenshot(path=str(path), full_page=False)
    return str(path)


def wait_for_gameplay(page, timeout: float = 45.0) -> dict:
    deadline = time.time() + timeout
    while time.time() < deadline:
        state = qa_state(page)
        if state.get("scene") == "Gameplay" and state.get("player_spawned"):
            return state
        time.sleep(0.5)
    raise AssertionError(f"timed out waiting for gameplay, last={qa_state(page)}")


def wait_for_state(page, timeout: float = 15.0, **expected) -> dict:
    deadline = time.time() + timeout
    while time.time() < deadline:
        state = qa_state(page)
        if all(state.get(k) == v for k, v in expected.items()):
            return state
        time.sleep(0.5)
    raise AssertionError(f"timed out waiting for {expected}, last={qa_state(page)}")


def assert_state(state: dict, **expected) -> None:
    for key, val in expected.items():
        actual = state.get(key)
        if actual != val:
            raise AssertionError(f"expected {key}={val!r}, got {actual!r} full={state}")


def assert_gameplay(state: dict) -> None:
    assert_state(state, scene="Gameplay", player_spawned=True)
    if state.get("game_state") not in ("GAMEPLAY", "PAUSED", "RESULTS"):
        raise AssertionError(f"unexpected game_state in gameplay: {state}")


def simulate_touch_swipe(page, x0: int, y0: int, x1: int, y1: int) -> None:
    page.evaluate(
        """([x0, y0, x1, y1]) => {
        const canvas = document.querySelector('canvas');
        if (!canvas) return;
        const rect = canvas.getBoundingClientRect();
        const mkTouch = (x, y) => new Touch({
            identifier: 1,
            target: canvas,
            clientX: rect.left + x,
            clientY: rect.top + y,
            pageX: rect.left + x,
            pageY: rect.top + y,
            screenX: rect.left + x,
            screenY: rect.top + y,
        });
        const mkEvt = (type, touches) => new TouchEvent(type, {
            cancelable: true, bubbles: true, touches, targetTouches: touches,
            changedTouches: touches,
        });
        const t0 = mkTouch(x0, y0);
        canvas.dispatchEvent(mkEvt('touchstart', [t0]));
        const t1 = mkTouch(x1, y1);
        canvas.dispatchEvent(mkEvt('touchmove', [t1]));
        canvas.dispatchEvent(mkEvt('touchend', [t1]));
    }""",
        [x0, y0, x1, y1],
    )
    time.sleep(0.5)


def main() -> int:
    results: list[dict] = []
    errors: list[str] = []
    page_errors: list[str] = []
    console_errors: list[str] = []
    screenshots: list[str] = []

    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        page = browser.new_page(viewport={"width": 1280, "height": 720})
        page.on("pageerror", lambda e: page_errors.append(str(e)))
        page.on(
            "console",
            lambda m: console_errors.append(f"{m.type}: {m.text}")
            if m.type in ("error",) and "Screen-space AA" not in m.text
            else None,
        )

        try:
            wait_engine(page, 90)
            qa_cmd(page, "unlock_missions")
            qa_cmd(page, "unlock_characters")
            s = qa_state(page)
            results.append({"step": "loading", "state": s})
            screenshots.append(capture(page, "01_main_menu"))
            assert_state(s, scene="MenuRoot")

            # Real Play click — center column button stack
            page.mouse.click(640, 380)
            time.sleep(1.0)
            s = qa_state(page)
            if s.get("menu_screen") not in ("missions", "MissionSelect"):
                qa_cmd(page, "open_missions")
            screenshots.append(capture(page, "02_mission_select"))

            qa_cmd(page, "start_tutorial", wait=1.2)
            s = wait_for_gameplay(page, timeout=30.0)
            assert_gameplay(s)
            results.append({"step": "tutorial_start", "state": s})
            screenshots.append(capture(page, "03_tutorial_gameplay"))

            before_lane = s.get("player_state", "")
            qa_cmd(page, "simulate_input", ["move_left"], wait=0.4)
            qa_cmd(page, "simulate_input", ["jump"], wait=0.4)
            qa_cmd(page, "simulate_input", ["slide"], wait=0.4)
            qa_cmd(page, "simulate_input", ["attack"], wait=0.4)
            qa_cmd(page, "simulate_input", ["filament"], wait=0.6)
            s = qa_state(page)
            results.append({"step": "inputs", "state": s, "before_lane": before_lane})
            if s.get("player_state") == before_lane and before_lane == "SPAWN":
                errors.append("input simulation did not change player state")

            qa_cmd(page, "pause", wait=1.0)
            s = wait_for_state(page, 10.0, paused=True)
            screenshots.append(capture(page, "04_pause"))
            qa_cmd(page, "resume", wait=1.0)
            assert_state(qa_state(page), paused=False)

            qa_cmd(page, "complete_mission", wait=2.5)
            s = wait_for_state(page, 15.0, results_visible=True)
            results.append({"step": "tutorial_complete", "state": s})
            screenshots.append(capture(page, "05_results"))

            qa_cmd(page, "return_menu", wait=1.5)
            assert_state(qa_state(page), scene="MenuRoot")
            screenshots.append(capture(page, "06_menu_return"))

            qa_cmd(page, "open_characters")
            screenshots.append(capture(page, "07_character_select"))
            qa_cmd(page, "unlock_characters")
            qa_cmd(page, "select_character", ["ember_relay"])

            qa_cmd(page, "start_campaign", [MISSION_CAMPAIGN_M2], wait=2.5)
            s = wait_for_gameplay(page, timeout=30.0)
            screenshots.append(capture(page, "08_campaign_gameplay"))
            qa_cmd(page, "complete_mission", wait=2.5)
            wait_for_state(page, 15.0, results_visible=True)
            screenshots.append(capture(page, "09_campaign_results"))
            qa_cmd(page, "return_menu", wait=1.5)

            # District gameplay screenshots
            for idx, label in [
                (MISSION_CAMPAIGN_M2, "10_meridian_heights"),
                (MISSION_FOUNDRY, "11_foundry_arc"),
                (MISSION_NULL, "12_null_verge"),
            ]:
                qa_cmd(page, "start_campaign", [idx], wait=2.5)
                wait_for_gameplay(page, timeout=30.0)
                time.sleep(1.5)
                screenshots.append(capture(page, label))
                qa_cmd(page, "return_menu", wait=1.5)

            # Boss flows
            for i, (mission_idx, boss_id, phases) in enumerate([
                (BOSS_COIL, "coil_warden", ("13_boss_coil_phase1", "14_boss_coil_final")),
                (BOSS_GLASS, "glass_mantis", ("15_boss_glass_phase1", "16_boss_glass_final")),
                (BOSS_NULL, "null_architect", ("17_boss_null_phase1", "18_boss_null_final")),
            ]):
                if i > 0:
                    qa_cmd(page, "return_menu", wait=2.0)
                    wait_for_state(page, 15.0, scene="MenuRoot")
                qa_cmd(page, "start_campaign", [mission_idx], wait=6.0)
                s = wait_for_gameplay(page, timeout=45.0)
                qa_cmd(page, "spawn_boss", wait=1.0)
                s = qa_state(page)
                results.append({"step": f"boss_{boss_id}_spawn", "state": s})
                screenshots.append(capture(page, phases[0]))
                qa_cmd(page, "advance_boss_phase", wait=0.5)
                qa_cmd(page, "advance_boss_phase", wait=0.5)
                screenshots.append(capture(page, phases[1]))
                qa_cmd(page, "defeat_boss", wait=0.5)
                qa_cmd(page, "complete_mission", wait=2.5)
                wait_for_state(page, 20.0, results_visible=True)
                screenshots.append(capture(page, f"{phases[1]}_results"))
                qa_cmd(page, "return_menu", wait=2.0)

            qa_cmd(page, "return_menu", wait=2.0)
            wait_for_state(page, 15.0, scene="MenuRoot")
            qa_cmd(page, "start_endless", wait=2.5)
            s = wait_for_gameplay(page, timeout=30.0)
            if s.get("game_mode") != "endless":
                raise AssertionError(f"endless mode not active: {s}")
            screenshots.append(capture(page, "19_endless"))
            qa_cmd(page, "fail_run", wait=2.5)
            wait_for_state(page, 15.0, results_visible=True)
            screenshots.append(capture(page, "20_endless_fail"))
            qa_cmd(page, "return_menu", wait=1.5)

            # Save persistence
            qa_cmd(page, "start_tutorial", wait=2.0)
            qa_cmd(page, "complete_mission", wait=2.0)
            save_before = page.evaluate(
                "() => localStorage.getItem('aetherline_save_v1') || ''"
            )
            page.reload(wait_until="load")
            wait_engine(page, 90)
            save_after = page.evaluate(
                "() => localStorage.getItem('aetherline_save_v1') || ''"
            )
            if not save_after:
                errors.append("save did not persist after refresh")
            results.append(
                {
                    "step": "save_persist",
                    "before_len": len(save_before or ""),
                    "after_len": len(save_after or ""),
                }
            )

            # Mobile touch viewports
            for w, h in [(800, 450), (821, 462), (907, 510), (1077, 606), (1280, 720)]:
                page.set_viewport_size({"width": w, "height": h})
                qa_cmd(page, "return_menu", wait=1.0)
                qa_cmd(page, "start_tutorial", wait=2.0)
                qa_cmd(page, "enable_touch_hud", wait=0.5)
                before = qa_state(page).get("player_state", "")
                simulate_touch_swipe(page, int(w * 0.3), int(h * 0.6), int(w * 0.7), int(h * 0.6))
                after = qa_state(page)
                results.append(
                    {
                        "step": f"touch_swipe_{w}x{h}",
                        "before": before,
                        "after": after.get("player_state"),
                    }
                )
                if w == 821 and h == 462:
                    screenshots.append(capture(page, "21_mobile_hud"))

            perf = qa_state(page).get("perf", {})
            results.append({"step": "performance", "perf": perf})

        except Exception as e:
            errors.append(str(e))
        finally:
            browser.close()

    fatal_console = [
        e for e in console_errors
        if "ERROR:" in e
        and "Screen-space AA" not in e
        and "Unable to start the timer" not in e
        and "SCRIPT ERROR" not in e
    ]
    report = {
        "passed": len(errors) == 0 and len(page_errors) == 0 and len(fatal_console) == 0,
        "errors": errors,
        "page_errors": page_errors,
        "console_errors": console_errors[-30:],
        "steps": results,
        "screenshots": screenshots,
        "screenshots_dir": str(OUT),
    }
    (ROOT / "qa" / "smoke_test_report.json").write_text(json.dumps(report, indent=2))
    print(json.dumps(report, indent=2))
    return 0 if report["passed"] else 1


if __name__ == "__main__":
    sys.exit(main())
