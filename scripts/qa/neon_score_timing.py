#!/usr/bin/env python3
import json, shutil, time
from pathlib import Path
from playwright.sync_api import sync_playwright
ROOT=Path(__file__).resolve().parents[2];URL="http://127.0.0.1:8765/index.html"
def d(page):return page.evaluate("()=>window.__neonTelemetry||{}")
def main():
    profile=Path("/tmp/neon_score_profile")
    if profile.exists():shutil.rmtree(profile)
    with sync_playwright() as p:
        ctx=p.chromium.launch_persistent_context(str(profile),headless=False,viewport={"width":1280,"height":720});page=ctx.pages[0]
        page.goto(URL,wait_until="load",timeout=120000);page.wait_for_selector("canvas");time.sleep(10);page.bring_to_front()
        r=page.eval_on_selector("canvas","c=>{const r=c.getBoundingClientRect();return {x:r.x,y:r.y,w:r.width,h:r.height}}")
        page.mouse.click(r["x"]+.5*r["w"],r["y"]+400/720*r["h"])
        end=time.monotonic()+30
        while time.monotonic()<end and d(page).get("state")!="RUNNING":time.sleep(.05)
        if d(page).get("state")!="RUNNING":raise AssertionError(f"run did not start: {d(page)}")
        started=time.monotonic();events=[];last=-1
        while time.monotonic()-started<3.5:
            score=int(d(page).get("score",0))
            if score!=last:events.append([round(time.monotonic()-started,3),score]);last=score
            time.sleep(.025)
        page.locator("canvas").focus();page.keyboard.down("Escape");time.sleep(.07);page.keyboard.up("Escape")
        end=time.monotonic()+5
        while time.monotonic()<end and d(page).get("state")!="PAUSED":time.sleep(.05)
        before=int(d(page).get("score",-1));time.sleep(2.2);after=int(d(page).get("score",-1));ctx.close()
    values=[x[1] for x in events];intervals=[round(events[i][0]-events[i-1][0],3) for i in range(1,len(events))]
    result={"events":events,"values":values,"intervals_s":intervals,"pause_before":before,"pause_after_2_2s":after,"pass":values[:4]==[0,1,2,3] and all(.75<=x<=1.25 for x in intervals[:3]) and before==after}
    (ROOT/"qa/neon_score_timing.json").write_text(json.dumps(result,indent=2)+"\n");print(json.dumps(result,indent=2));return 0 if result["pass"] else 1
if __name__=="__main__":raise SystemExit(main())
