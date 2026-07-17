#!/usr/bin/env python3
"""Visible-UI browser acceptance flow for Neon Velocity: Null Run."""
from __future__ import annotations
import json
import shutil
import subprocess
import time
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/"qa/screenshots/neon_velocity_final"
PROFILE=Path("/tmp/neon_velocity_browser_profile")
URL="http://127.0.0.1:8765/index.html"


def wait_for(messages, token, timeout=90):
    deadline=time.monotonic()+timeout
    while time.monotonic()<deadline:
        if any(token in item[2] for item in messages): return
        time.sleep(.1)
    raise AssertionError(f"Timed out waiting for {token}; tail={messages[-20:]}")


def capture(name):
    subprocess.run(["grim",str(OUT/name)],check=True)


def click_logical(page,x,y):
    rect=page.eval_on_selector("canvas","c=>{const r=c.getBoundingClientRect();return {x:r.x,y:r.y,w:r.width,h:r.height}}")
    page.mouse.click(rect["x"]+x/1280*rect["w"],rect["y"]+y/720*rect["h"])


def telemetry(page):
    return page.evaluate("()=>window.__neonTelemetry||{}")

def press(page,key):
    page.locator("canvas").focus()
    page.keyboard.down(key);time.sleep(.07);page.keyboard.up(key)


def wait_state(page,state,timeout=90):
    deadline=time.monotonic()+timeout
    while time.monotonic()<deadline:
        data=telemetry(page)
        if data.get("state")==state: return data
        time.sleep(.1)
    raise AssertionError(f"Timed out waiting for telemetry state {state}; last={telemetry(page)}")


def wait_score(page,target,timeout=20):
    deadline=time.monotonic()+timeout
    events=[]; last=-1
    while time.monotonic()<deadline:
        data=telemetry(page); score=int(data.get("score",0))
        if score!=last: events.append((time.monotonic(),score)); last=score
        if score>=target:return events
        time.sleep(.08)
    raise AssertionError(f"Timed out waiting for score {target}; last={telemetry(page)}")


def main():
    OUT.mkdir(parents=True,exist_ok=True)
    if PROFILE.exists(): shutil.rmtree(PROFILE)
    messages=[]; page_errors=[]
    started=time.monotonic()
    with sync_playwright() as p:
        context=p.chromium.launch_persistent_context(str(PROFILE),headless=False,viewport={"width":1280,"height":720})
        page=context.pages[0]
        page.on("console",lambda m:messages.append((time.monotonic(),m.type,m.text)))
        page.on("pageerror",lambda e:page_errors.append(str(e)))
        page.goto(URL,wait_until="load",timeout=120000); page.wait_for_selector("canvas",timeout=120000); wait_state(page,"MENU",120)
        page.bring_to_front()
        subprocess.run(["hyprctl","dispatch","focuswindow","class:^(chromium-browser)$"],check=False,stdout=subprocess.DEVNULL)
        subprocess.run(["hyprctl","dispatch","fullscreen","1"],check=False,stdout=subprocess.DEVNULL)
        capture("01-main-menu.png")
        click_logical(page,640,400); time.sleep(.45); capture("02-countdown.png")
        countdown_data=telemetry(page)
        running_data=wait_state(page,"RUNNING",30); running_at=time.monotonic()
        capture("03-early-run.png")
        press(page,"ArrowLeft"); wait_state(page,"RUNNING",2)
        lane_deadline=time.monotonic()+2
        while time.monotonic()<lane_deadline and int(telemetry(page).get("target_lane",-1))!=0:time.sleep(.05)
        if int(telemetry(page).get("target_lane",-1))!=0:raise AssertionError(f"left input failed; {telemetry(page)}")
        capture("05-lane-change.png")
        press(page,"Space"); time.sleep(.35)
        if float(telemetry(page).get("y",0))<=.75:raise AssertionError(f"jump input failed; {telemetry(page)}")
        capture("06-jump.png")
        land_deadline=time.monotonic()+2
        while time.monotonic()<land_deadline and float(telemetry(page).get("y",9))>.5:time.sleep(.05)
        press(page,"s"); time.sleep(.12)
        if not telemetry(page).get("sliding",False):raise AssertionError(f"slide input failed; {telemetry(page)}")
        capture("07-slide.png")
        score_events=wait_score(page,2,20); press(page,"Escape"); wait_state(page,"PAUSED",5); time.sleep(.5); capture("04-pause.png")
        paused_at=int(telemetry(page)["score"])
        time.sleep(2.2)
        paused_after=int(telemetry(page)["score"])
        if paused_after!=paused_at: raise AssertionError(f"score changed during pause {paused_at}->{paused_after}")
        press(page,"Escape"); wait_state(page,"RUNNING",5)
        # After resume, enter a visible full-height obstacle lane using only
        # ordinary keyboard controls; telemetry remains read-only.
        deadline=time.monotonic()+20;chosen=None
        while time.monotonic()<deadline:
            data=telemetry(page);hazard=data.get("nearest_hazard") or {}
            if hazard and 10<=float(hazard.get("distance",999))<=45:
                target=int(hazard["lane"]);current=int(data.get("target_lane",0))
                steer_deadline=time.monotonic()+4
                while current!=target and time.monotonic()<steer_deadline:
                    press(page,"d" if current<target else "a")
                    time.sleep(.18);current=int(telemetry(page).get("target_lane",current))
                if current!=target:raise AssertionError(f"lane control after resume failed; last={telemetry(page)}")
                chosen=hazard;break
            time.sleep(.08)
        if not chosen:raise AssertionError(f"No visible collision target; last={telemetry(page)}")
        dying=wait_state(page,"DYING",20); capture("08-collision-death.png")
        result=wait_state(page,"RESULTS",15); capture("09-results-new-record.png")
        score=int(result["score"]); best=int(result["best"])
        click_logical(page,640,450); wait_state(page,"COUNTDOWN",10); time.sleep(.4); capture("10-one-click-restart.png")
        page.reload(wait_until="load",timeout=120000); time.sleep(14)
        persisted=int(telemetry(page).get("best",-1)); capture("11-best-after-refresh.png")
        context.close()
    score_event_offsets=[(round(t-running_at,3),value) for t,value in score_events]
    result={"url":URL,"visible_ui_only":True,"page_errors":page_errors,"console_errors":[x[2] for x in messages if x[1]=="error"],"countdown_score":int(countdown_data.get("score",-1)),"running_initial_score":int(running_data.get("score",-1)),"score_events":score_event_offsets,"pause_score_before":paused_at,"pause_score_after_2_2s":paused_after,"collision_target":chosen,"death_state":dying,"result_state":result,"saved_best":best,"persisted_best_after_refresh":persisted,"wall_clock_s":round(time.monotonic()-started,2),"screenshots":[str(x.relative_to(ROOT)) for x in sorted(OUT.glob("*.png"))]}
    (ROOT/"qa/neon_browser_flow.json").write_text(json.dumps(result,indent=2)+"\n")
    print(json.dumps(result,indent=2))
    return 0 if not page_errors and not result["console_errors"] and persisted==best and score==best else 1


if __name__=="__main__": raise SystemExit(main())
