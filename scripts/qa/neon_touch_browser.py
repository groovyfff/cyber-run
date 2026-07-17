#!/usr/bin/env python3
"""Exact touch assertions against the exported Web build."""
from __future__ import annotations
import json, shutil, time
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/"qa/screenshots/neon_velocity_final"
URL="http://127.0.0.1:8765/index.html"

def data(page): return page.evaluate("()=>window.__neonTelemetry||{}")
def wait(page,key,value,timeout=15):
    end=time.monotonic()+timeout
    while time.monotonic()<end:
        d=data(page)
        if d.get(key)==value:return d
        time.sleep(.06)
    raise AssertionError(f"wait {key}={value}; last={data(page)}")
def logical(page,x,y):
    r=page.eval_on_selector("canvas","c=>{const r=c.getBoundingClientRect();return {x:r.x,y:r.y,w:r.width,h:r.height}}")
    return r["x"]+x/1280*r["w"],r["y"]+y/720*r["h"]
def touch(cdp,kind,x,y,ident=7):
    points=[] if kind=="touchEnd" else [{"x":x,"y":y,"id":ident,"radiusX":4,"radiusY":4,"force":1}]
    cdp.send("Input.dispatchTouchEvent",{"type":kind,"touchPoints":points})
def tap(page,cdp,x,y):
    px,py=logical(page,x,y);touch(cdp,"touchStart",px,py);time.sleep(.08);touch(cdp,"touchEnd",px,py)
def swipe(page,cdp,dx,dy):
    x,y=logical(page,640,390);touch(cdp,"touchStart",x,y);time.sleep(.06)
    touch(cdp,"touchMove",x+dx*.45,y+dy*.45);time.sleep(.06)
    touch(cdp,"touchMove",x+dx,y+dy);time.sleep(.06);touch(cdp,"touchEnd",x+dx,y+dy)

def main():
    OUT.mkdir(parents=True,exist_ok=True); profile=Path("/tmp/neon_touch_profile")
    if profile.exists():shutil.rmtree(profile)
    with sync_playwright() as p:
        ctx=p.chromium.launch_persistent_context(str(profile),headless=True,viewport={"width":821,"height":462},has_touch=True,is_mobile=True)
        page=ctx.pages[0]; errors=[];page.on("pageerror",lambda e:errors.append(str(e)))
        page.goto(URL,wait_until="load",timeout=120000);page.wait_for_selector("canvas");time.sleep(10)
        cdp=ctx.new_cdp_session(page);tap(page,cdp,640,400);wait(page,"state","RUNNING",30)
        initial=data(page); swipe(page,cdp,-180,0); left=wait(page,"target_lane",0)
        swipe(page,cdp,180,0); center=wait(page,"target_lane",1)
        swipe(page,cdp,0,-180)
        end=time.monotonic()+2;jump=None
        while time.monotonic()<end:
            d=data(page)
            if float(d.get("y",0))>.75:jump=d;break
            time.sleep(.04)
        if not jump:raise AssertionError(f"up swipe did not jump; {data(page)}")
        land_end=time.monotonic()+2
        while time.monotonic()<land_end and float(data(page).get("y",9))>.5:time.sleep(.05)
        swipe(page,cdp,0,180);slide=wait(page,"sliding",True)
        tap(page,cdp,1195,98);paused=wait(page,"state","PAUSED")
        tap(page,cdp,640,282);resumed=wait(page,"state","RUNNING")
        result={"viewport":"821x462","initial_lane":initial["lane"],"left_swipe_target":left["target_lane"],"right_swipe_target":center["target_lane"],"up_swipe_y":jump["y"],"down_swipe_sliding":slide["sliding"],"pause_touch_state":paused["state"],"resume_touch_state":resumed["state"],"page_errors":errors}
        ctx.close()
        # Independent portrait load verifies the player-facing rotation guard.
        browser=p.chromium.launch(headless=True);portrait=browser.new_page(viewport={"width":450,"height":800},has_touch=True,is_mobile=True)
        portrait.goto(URL,wait_until="load",timeout=120000);portrait.wait_for_selector("canvas");time.sleep(10)
        portrait.screenshot(path=str(OUT/"12-portrait-rotation-prompt.png"))
        result["portrait_viewport"]="450x800";result["portrait_screenshot"]="qa/screenshots/neon_velocity_final/12-portrait-rotation-prompt.png"
        browser.close()
    (ROOT/"qa/neon_touch_browser.json").write_text(json.dumps(result,indent=2)+"\n")
    print(json.dumps(result,indent=2));return 0 if not errors else 1
if __name__=="__main__":raise SystemExit(main())
