#!/usr/bin/env python3
"""Generate original procedural music layers and SFX, then encode Web Ogg Vorbis."""
from __future__ import annotations
from pathlib import Path
import math
import subprocess
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
MUSIC = ROOT / "assets/audio/music"
SFX = ROOT / "assets/audio/sfx"
MUSIC.mkdir(parents=True, exist_ok=True)
SFX.mkdir(parents=True, exist_ok=True)
SR = 44100
rng = np.random.default_rng(7049)


def env(n, attack=.01, release=.08):
    a = max(1, int(n * attack)); r = max(1, int(n * release))
    e = np.ones(n, dtype=np.float32)
    e[:a] = np.linspace(0, 1, a); e[-r:] = np.linspace(1, 0, r)
    return e


def osc(freq, seconds, shape="sine"):
    t = np.arange(int(SR*seconds), dtype=np.float32) / SR
    phase = 2*np.pi*freq*t
    if shape == "saw": return (2*((freq*t) % 1)-1).astype(np.float32)
    if shape == "square": return np.sign(np.sin(phase)).astype(np.float32)
    return np.sin(phase).astype(np.float32)


def add_tone(buf, start, seconds, freq, amp=.2, shape="sine", decay=False):
    n = int(SR*seconds); i = int(SR*start)
    if i+n > len(buf): n = len(buf)-i
    if n <= 0: return
    sig = osc(freq, n/SR, shape)[:n] * env(n, .03, .25)
    if decay: sig *= np.exp(-np.linspace(0, 5, n))
    buf[i:i+n] += sig*amp


def save_ogg(path: Path, data, quality=4):
    data = np.tanh(data*1.3)
    peak = max(float(np.max(np.abs(data))), .001)
    pcm = np.int16(np.clip(data/peak*.88, -1, 1)*32767)
    wav = path.with_suffix(".wav")
    with wave.open(str(wav), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",str(wav),"-c:a","libvorbis","-q:a",str(quality),str(path)],check=True)
    wav.unlink()


def music(name, intensity, key=55.0):
    seconds=32; buf=np.zeros(SR*seconds,dtype=np.float32); bpm=118+intensity*10; beat=60/bpm
    scale=[1, 6/5, 4/3, 3/2, 9/5, 2]
    for bar in range(int(seconds/(beat*4))+1):
        root=key*[1, 4/3, 3/2, 6/5][bar%4]
        for b in range(4):
            st=(bar*4+b)*beat
            add_tone(buf,st,beat*.75,root*.5,.11+.02*intensity,"saw")
            add_tone(buf,st,.12,45,.22+.03*intensity,"sine",True)
            if intensity>=1 or b%2==0:
                n=int(SR*.08); i=int(st*SR); noise=rng.normal(0,1,n).astype(np.float32)*np.exp(-np.linspace(0,8,n))
                if i+n<len(buf): buf[i:i+n]+=noise*(.045+.02*intensity)
        steps=8*(1+intensity//2)
        for s in range(steps):
            st=bar*4*beat+s*(4*beat/steps); note=root*2*scale[(s*3+bar)%len(scale)]
            add_tone(buf,st,beat*.28,note,.045+.015*intensity,"square")
    pad=osc(key/2,seconds)+.5*osc(key*3/4,seconds)
    buf+=pad*.035
    save_ogg(MUSIC/f"{name}.ogg",buf,4)


music("menu_null_pulse",0,55)
music("run_early_grid",1,55)
music("run_medium_tunnel",2,55)
music("run_high_reactor",3,58.27)


def sfx_tone(name, freqs, seconds=.35, noise=0.0, sweep=0.0):
    n=int(SR*seconds); t=np.arange(n)/SR; sig=np.zeros(n,dtype=np.float32)
    for f,a in freqs:
        phase=2*np.pi*(f*t + sweep*f*t*t/(2*seconds))
        sig+=np.sin(phase).astype(np.float32)*a
    if noise: sig+=rng.normal(0,noise,n).astype(np.float32)
    sig*=env(n,.03,.35)*np.exp(-np.linspace(0,2.2,n))
    save_ogg(SFX/f"{name}.ogg",sig,3)


specs={
"ui_hover":([(880,.25),(1320,.12)],.09,0,.1),"ui_click":([(420,.35),(840,.12)],.13,0,-.25),
"start":([(110,.3),(220,.25),(440,.2)],.65,0,.8),"countdown":([(660,.3),(990,.16)],.18,0,0),
"countdown_go":([(523,.3),(784,.25),(1046,.18)],.5,0,.5),"lane_change":([(240,.22),(480,.1)],.18,.015,.9),
"footstep":([(92,.25),(184,.08)],.10,.05,-.2),"jump":([(260,.25),(520,.15)],.32,.01,1.4),
"landing":([(75,.4),(150,.12)],.22,.06,-.4),"hard_landing":([(55,.55),(110,.18)],.38,.12,-.5),
"slide":([(130,.18),(260,.08)],.45,.10,-.6),"speed_up":([(330,.2),(660,.15),(990,.08)],.65,.01,1.2),
"warning":([(740,.27),(1110,.13)],.24,.01,.1),"moving_hazard":([(95,.2),(190,.16)],.7,.03,.2),
"rotating_gate":([(140,.22),(280,.12)],.55,.04,.5),"energy_pulse":([(70,.32),(560,.12)],.42,.04,1.0),
"near_miss":([(520,.2),(780,.13)],.28,.03,1.3),"collision":([(48,.55),(96,.25),(720,.08)],.55,.25,-.8),
"energy_failure":([(220,.18),(440,.12)],.85,.12,-1.1),"fragmentation":([(880,.09),(1320,.06)],.8,.20,-.4),
"death":([(110,.22),(82.5,.2),(55,.18)],1.3,.04,-.45),"results":([(220,.2),(330,.18),(440,.16)],.8,0,.2),
"new_record":([(523,.22),(659,.2),(784,.2),(1046,.16)],1.15,0,.15),"pause":([(300,.22),(225,.18)],.25,0,-.4),
"resume":([(225,.2),(300,.2)],.25,0,.5),
}
for name,(freqs,seconds,noise,sweep) in specs.items(): sfx_tone(name,freqs,seconds,noise,sweep)
print("NEON_AUDIO_CREATED",len(specs)+4)
