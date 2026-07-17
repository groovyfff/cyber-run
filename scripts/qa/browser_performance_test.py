#!/usr/bin/env python3
"""60-second exported-browser performance run entered through visible UI."""
from __future__ import annotations
import json, os, subprocess, time
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT=Path(__file__).resolve().parents[2];URL="http://127.0.0.1:8765/index.html"
DURATION=int(os.environ.get("NEON_DURATION","65"))
OUTPUT=ROOT/("qa/endurance_browser.json" if DURATION>100 else "qa/performance_browser.json")
SHOT=ROOT/("qa/screenshots/neon_velocity_final/14-endurance-5min.png" if DURATION>100 else "qa/screenshots/neon_velocity_final/13-performance-60s.png")

def data(page):return page.evaluate("()=>window.__neonTelemetry||{}")
def logical_click(page,x,y):
    r=page.eval_on_selector("canvas","c=>{const r=c.getBoundingClientRect();return {x:r.x,y:r.y,w:r.width,h:r.height}}")
    page.mouse.click(r["x"]+x/1280*r["w"],r["y"]+y/720*r["h"])

def press(page,key):
    page.locator("canvas").focus();page.keyboard.down(key);time.sleep(.05);page.keyboard.up(key)

def main():
    messages=[];page_errors=[];snapshot={}
    with sync_playwright() as p:
        ctx=p.chromium.launch_persistent_context(f"/tmp/neon_perf_profile_{os.getpid()}",headless=False,viewport={"width":1280,"height":720})
        page=ctx.pages[0]
        def console(m):
            nonlocal snapshot
            messages.append((m.type,m.text))
            if "PERFORMANCE_SNAPSHOT " in m.text:
                snapshot=json.loads(m.text.split("PERFORMANCE_SNAPSHOT ",1)[1])
        page.on("console",console);page.on("pageerror",lambda e:page_errors.append(str(e)))
        page.goto(URL,wait_until="load",timeout=120000);page.wait_for_selector("canvas");time.sleep(14);logical_click(page,640,400)
        deadline=time.monotonic()+35
        while time.monotonic()<deadline and data(page).get("state")!="RUNNING":time.sleep(.1)
        started=time.monotonic();samples=[];actions=[];last_action=0.0;last_close_hazard=0.0
        while time.monotonic()-started<DURATION and (DURATION>100 or not snapshot):
            d=data(page);samples.append({"t":round(time.monotonic()-started,1),"state":d.get("state"),"score":d.get("score"),"segments":d.get("segments"),"speed":d.get("speed"),"lane":d.get("lane"),"target":d.get("target_lane"),"queue":d.get("lane_queue"),"y":d.get("y"),"sliding":d.get("sliding"),"near":(d.get("approaching") or [])[:3]})
            if d.get("state")!="RUNNING":break
            upcoming=d.get("approaching") or []
            now=time.monotonic();current=int(d.get("target_lane",1));y=float(d.get("y",.4))
            action_distance=max(11.0,float(d.get("speed",14.0))*.58)
            jump={"cross_lane_laser","low_energy_beam","pulse_mine","gravity_strip","alternating_barrier"}
            full={"energy_wall","data_pylon","moving_lane_block","compression_wall","digital_debris","pulse_mine","GapDeath"}
            slide={"high_sweeping_beam","rotating_gate","overhead_frame"}
            near=[o for o in upcoming if float(o.get("distance",99))<42]
            if any(float(o.get("distance",99))<5 for o in near):
                last_close_hazard=now
            direct=next((o for o in near if o.get("kind")=="cross_lane_laser" or int(o.get("lane",-1))==current),None)
            full_near=[o for o in near if o.get("kind") in full]
            lane_hazards=[o for o in near if o.get("kind") != "cross_lane_laser"]
            clearance={lane:min([float(o["distance"]) for o in lane_hazards if int(o["lane"])==lane] or [99.0]) for lane in range(3)}
            solid_clearance={lane:min([float(o["distance"]) for o in full_near if int(o["lane"])==lane] or [99.0]) for lane in range(3)}
            cross=next((o for o in near if o.get("kind") in {"cross_lane_laser","moving_lane_block"} and 4<float(o.get("distance",99))<action_distance),None)
            wide_slide=next((o for o in near if o.get("kind") in {"rotating_gate","high_sweeping_beam"} and int(o.get("lane",-1))==current and 4<float(o.get("distance",99))<action_distance),None)
            sweeping=next((o for o in near if o.get("kind")=="alternating_barrier" and 4<float(o.get("distance",99))<action_distance),None)
            launch_gap=next((o for o in near if o.get("kind")=="GapDeath" and 0<float(o.get("distance",99))<30 and len([x for x in near if x.get("kind") in {"energy_wall","compression_wall"} and abs(float(x.get("distance",99))-float(o.get("distance",99)))<4])>=2),None)
            settled=int(d.get("lane",current))==current and int(d.get("lane_queue",0))==0
            if launch_gap and settled:
                # The center lane is intentionally missing in this authored
                # template: its visible ramp launches the runner across it.
                # Stay aligned with the ramp instead of treating the gap as a
                # lane to evade.
                ramp_lane=int(launch_gap["lane"])
                ramp_lane_still_blocked=any(o.get("kind") in full and int(o.get("lane",-1))==ramp_lane and float(o.get("distance",99))<8 for o in near)
                if now-last_action>.28 and now-last_close_hazard>.30 and current!=ramp_lane and not ramp_lane_still_blocked:
                    press(page,"d" if ramp_lane>current else "a");last_action=now
            elif wide_slide and now-last_action>.12:
                press(page,"s");last_action=now
            elif sweeping and y<.7 and now-last_action>.12:
                press(page,"Space");last_action=now
            elif cross and y<.7 and now-last_action>.12:
                press(page,"Space");last_action=now
            elif solid_clearance[current]<30 and settled and now-last_close_hazard>.30 and (not bool(d.get("sliding",False)) or solid_clearance[current]<action_distance+2.0) and now-last_action>.20:
                reachable=[lane for lane in range(3) if abs(lane-current)<=1]
                # Prefer a lane without a solid blocker. Jump/slide hazards are
                # handled after the lane settles and must not lure the runner
                # toward a later pylon merely because they are closer.
                global_target=max(range(3),key=lambda lane:solid_clearance[lane]-abs(lane-current)*.25)
                if abs(global_target-current)==2 and solid_clearance[(global_target+current)//2]>8:
                    target=global_target
                else:
                    target=max(reachable,key=lambda lane:solid_clearance[lane]-abs(lane-current)*.25)
                if target!=current:
                    key="d" if target>current else "a"
                    press(page,key)
                    if abs(target-current)==2:
                        time.sleep(.08);press(page,key)
                    last_action=now
                elif direct and 6<float(direct.get("distance",99))<22 and y<.7:
                    kind=str(direct.get("kind"))
                    if kind in slide|{"low_energy_beam","pulse_mine","GapDeath"}:
                        press(page,"s" if kind in slide else "Space");last_action=now
            elif direct and now-last_action>.22:
                kind=direct.get("kind");dist=float(direct.get("distance",99))
                if kind in full:
                    if y<.7 and all(clearance[lane]<20 for lane in range(3)):
                        press(page,"s" if kind in slide else "Space");last_action=now
                elif kind in jump and 4<dist<action_distance and y<.7:press(page,"Space");last_action=now
                elif kind in slide and 4<dist<action_distance and y<.7:press(page,"s");last_action=now
            time.sleep(.08)
        subprocess.run(["grim",str(SHOT)],check=True)
        cdp=ctx.new_cdp_session(page);metrics={m["name"]:m["value"] for m in cdp.send("Performance.getMetrics")["metrics"]}
        final=data(page);ctx.close()
    result={"url":URL,"entry":"visible START RUN","qa_bridge_used":False,"snapshot":snapshot,"final_telemetry":final,"sample_count":len(samples),"sample_tail":samples[-45:],"segment_min":min((x["segments"] for x in samples if isinstance(x["segments"],int)),default=None),"segment_max":max((x["segments"] for x in samples if isinstance(x["segments"],int)),default=None),"js_heap_used_mb":round(metrics.get("JSHeapUsedSize",0)/1048576,2),"page_errors":page_errors,"console_errors":[t for kind,t in messages if kind=="error"],"screenshot":str(SHOT.relative_to(ROOT))}
    OUTPUT.write_text(json.dumps(result,indent=2)+"\n");print(json.dumps(result,indent=2))
    required=300 if DURATION>100 else 60
    return 0 if snapshot and final.get("score",0)>=required and not page_errors else 1
if __name__=="__main__":raise SystemExit(main())
