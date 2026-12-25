"""Composes and renders every sound of the game (no samples, no downloads).
usage: python tools/python/make_audio.py [name ...]   ->  assets/audio/{sfx,music}/*.ogg"""
import os, subprocess, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
import synth as S
from synth import *

OUT = 'assets/audio'
SFX, MUSIC, BEDS = {}, {}, {}
def sfx(f): SFX[f.__name__.rstrip('_')] = f; return f
def music(f): MUSIC[f.__name__] = f; return f
def bed(f): BEDS['bed_' + f.__name__] = f; return f


def mix(d, *parts):
    """parts: (start, sound, gain) on a mono strip of d seconds."""
    y = np.zeros(int(d * SR))
    for at, x, g in parts: i = int(at * SR); x = x[:max(len(y) - i, 0)]; y[i:i + len(x)] += x * g
    return y
def sweep(f0, f1, d, curve=1.0): t = np.linspace(0, 1, int(d * SR)) ** curve; f = f0 * (f1 / f0) ** t; return np.sin(2 * np.pi * np.cumsum(f) / SR)
def sweep_noise(f0, f1, d, q=1.6):
    n = noise(d); k = 8; L = len(n); y = np.zeros(L); w = np.linspace(0, k - 1, L)
    for i in range(k): f = f0 * (f1 / f0) ** (i / (k - 1)); y += bp(n, f, q) * np.clip(1 - np.abs(w - i), 0, 1)
    return y


# === interface ============================================================================================
@sfx
def tap(): return mix(.14, (0, wood(640, .8), .8), (0, lp(noise(.03), 900) * env(int(.03 * SR), .001, .008), .5))
@sfx
def tab(): return mix(.18, (0, fade(bp(noise(.07), 2600, 1.2), .01, .04), .28), (.02, wood(980, .6), .6))
@sfx
def open_(): return mix(.42, (0, fade(sweep_noise(700, 3600, .20), .05, .08), .30), (.06, kalimba(hz('E5'), .6), .5), (.13, kalimba(hz('B5'), .5), .36))
@sfx
def close(): return mix(.34, (0, fade(sweep_noise(3000, 600, .16), .02, .08), .28), (.04, kalimba(hz('C5'), .5), .42))
@sfx
def error(): return mix(.42, (0, marimba(hz('E3'), .8), .9), (.11, marimba(hz('D#3'), .8), .9))
@sfx
def tick(): return ticktock(True, .8)
@sfx
def turn(): return mix(.30, (0, ticktock(False, .9), 1), (.05, ticktock(True, .7), 1), (.10, ticktock(False, .9), 1), (.12, wood(420, .6), .8))
@sfx
def lift(): return mix(.24, (0, sweep(260, 720, .11) * env(int(.11 * SR), .01, .06), .55), (0, fade(bp(noise(.16), 1800, .8), .03, .1), .22))
@sfx
def place(): return mix(.50, (0, boom(1), 1), (.004, wood(330, 1), .8), (.05, wood(520, .7), .4), (.01, lp(noise(.22), 1500) * env(int(.22 * SR), .004, .05), .5))
@sfx
def pave(): return mix(.22, (0, bar(1650, .15, [(1, 1, .02), (1.63, .7, .014), (2.71, .4, .008)], .8, .5), .7), (.035, bar(1250, .15, [(1, 1, .025), (1.7, .6, .012)], .7, .4), .6), (0, bp(noise(.12), 2400, .8) * env(int(.12 * SR), .002, .03), .25))
@sfx
def coin(): return mix(.60, (0, toypiano(hz('B5'), .7), .6), (.055, musicbox(hz('E6'), .8), .7), (0, shaker(.8, .06), .5))
@sfx
def coinlet(): return mix(.35, (0, toypiano(hz('F#6'), .5), .5), (.03, shaker(.5), .4))
@sfx
def goal(): return chime(['C5', 'E5', 'G5', 'C6'], .075, kalimba, 1.5, spark=True)
@sfx
def built(): return mix(1.3, (0, wood(420, 1), .9), (.11, wood(520, 1), .9), *[(.24 + .07 * i, marimba(hz(n), .9), .75) for i, n in enumerate(['G4', 'C5', 'E5', 'G5'])], (.45, celesta(hz('C6'), .8), .4), (.42, squeak_(3100, 3900, .09), .16))
@sfx
def upgrade(): return mix(1.5, *[(i * .045, ticktock(i % 2 == 0, .8), .8) for i in range(6)], *[(.20 + .07 * i, celesta(hz(n), .9), .55) for i, n in enumerate(['D5', 'G5', 'B5', 'D6', 'G6'])], (.20, pizz(hz('G3')), .8), (.48, bells(.9), .9))
@sfx
def remove(): return mix(.80, *[(t, wood(f, 1), .8) for t, f in [(0, 620), (.09, 480), (.16, 390), (.25, 300)]], (.05, lp(noise(.5), 1800) * env(int(.5 * SR), .05, .12), .40))
@sfx
def ribbon():
    snip = lambda f: fade(bp(noise(.05), f, 1.4), .002, .03)
    return mix(1.5, (0, snip(5200), .7), (.09, snip(6400), .8), *[(.20 + .08 * i, kalimba(hz(n), 1), .7) for i, n in enumerate(['G5', 'C6', 'E6'])], (.36, bells(.9), .8), (.40, squeak_(2800, 3600, .10), .15))
@sfx
def level():
    return room(mix(2.6, *[(.10 * i, marimba(hz(n), 1), .7) for i, n in enumerate(['C5', 'E5', 'G5', 'C6'])], *[(.44, musicbox(hz(n), 1), .5) for n in ['C5', 'E5', 'G5', 'C6', 'E6']], (.44, pizz(hz('C3')), 1), (.44, bells(1), 1.0), (.62, musicbox(hz('G6'), .8), .35), (.78, musicbox(hz('C7'), .7), .28), (.60, squeak_(2900, 3900, .1), .14), (.74, squeak_(3300, 4100, .08), .12)), .22)
@sfx
def paper(): return mix(.34, *[(rng.uniform(0, .22), fade(hp(noise(.05), rng.uniform(1800, 4200)), .004, .03), rng.uniform(.15, .45)) for _ in range(9)])
@sfx
def boat(): return room(mix(1.3, (0, reed(hz('E4'), .22), .8), (0, reed(hz('G4'), .22), .6), (.36, reed(hz('E4'), .50), .9), (.36, reed(hz('G4'), .50), .7), (0, fade(bp(noise(.8), 900, .8), .1, .5), .08)), .25)
def ring(f): return bar(f, 1.4, [(1, .8, .5), (2.0, .5, .3), (2.41, .4, .22), (3.02, .25, .16), (4.55, .2, .08)], .8, .1)
@sfx
def bell(): return room(mix(1.8, (0, ring(1318), .6), (.24, ring(1318), .5), (.42, ring(1568), .5)), .2)
def pipe(f, d, v=1.0):
    t = t_(d); vib = 1 + .004 * np.sin(2 * np.pi * 6.5 * t); ph = 2 * np.pi * np.cumsum(f * vib * (1 - .05 * np.exp(-t / .025))) / SR
    return (np.sin(ph) + .25 * np.sin(2 * ph) + .08 * np.sin(3 * ph) + bp(noise(d), f * 1.4, 1.0)[:len(t)] * .16) * np.minimum(np.clip(t / .03, 0, 1), np.clip((d - t) / .09, 0, 1)) * v
@sfx
def whistle():
    # a tin engine no bigger than a boot: two short calls and a long one
    call = lambda d: sum(pipe(hz(n), d, .5) for n in ('E5', 'G#5', 'B5'))
    return room(mix(1.7, (0, call(.16), .8), (.24, call(.62), 1), (0, fade(sweep_noise(2600, 1500, .9), .02, .5), .10)), .26)
@sfx
def clack(): return mix(.34, (0, hit(1500, 300), .8), (.085, hit(1350, 270), .65), (.0, lp(noise(.2), 500) * env(int(.2 * SR), .004, .06), .5), (.17, ticktock(False, .5), .35))
@sfx
def wish(): return room(mix(1.3, (0, celesta(hz('A5'), .8), .6), (.13, celesta(hz('E6'), .8), .6), (.15, bells(.5), .5)), .25)
@sfx
def find(): return room(mix(1.4, (0, rustle(), .8), (.13, sweep(420, 980, .07) * env(int(.07 * SR), .004, .04), .5), *[(.20 + .07 * i, celesta(hz(n), .8), .5) for i, n in enumerate(['G5', 'B5', 'E6'])]), .2)
@sfx
def treasure(): return room(mix(2.8, *[(.11 * i, musicbox(hz(n), .9), .6) for i, n in enumerate(['C5', 'G5', 'B5', 'E6', 'F#6', 'B6'])], (.66, pad([hz(n) for n in ['C4', 'E4', 'G4', 'B4']], .8).mean(-1), 1.0), (.62, bells(1), .8)), .32)
@sfx
def wheel():
    d = 1.5; n = int(d * SR); p = [(1.1 * (i / 22) ** .62, ticktock(i % 2 == 0, .5 + .5 * i / 22), .8) for i in range(22)]
    return mix(d, *p, (0, fade(sweep_noise(300, 2600, 1.2, 1.1), .5, .35), .32), (.3, sweep(220, 660, .9) * np.hanning(int(.9 * SR)), .16), (1.12, celesta(hz('A5'), .9), .5), (1.18, celesta(hz('E6'), .9), .45))
@sfx
def research(): return room(mix(1.7, (0, paper(), .7), (.16, celesta(hz('G5'), .9), .6), (.27, celesta(hz('D6'), .9), .6), (.38, musicbox(hz('G6'), .8), .4)), .22)
@sfx
def wind(): return mix(2.0, *[(.085 * i, ratchet(1 + i * .035), .8) for i in range(12)], (1.10, ring(1760), .5), (1.10, ring(2217), .3), (1.12, kalimba(hz('A4'), 1), .5))
def ratchet(k): return mix(.07, (0, ticktock(True, 1), .8), (.018, ticktock(False, .8), .6), (0, wood(300 * k, .7), .5))
@sfx
def region():
    d = 4.2; p = pad([hz(n) for n in ['C3', 'G3', 'D4', 'E4', 'B4']], 2.4, 1.0, 1400).mean(-1)
    return room(mix(d, (0, fade(sweep_noise(260, 1500, 2.2, .8), 1.0, 1.0), .30), (.3, p, 2.0), *[(.9 + .13 * i, kalimba(hz(n), .9), .6) for i, n in enumerate(['C5', 'E5', 'G5', 'B5', 'D6', 'E6'])], (1.75, bells(1), .8)), .34)
def chime(ns, step, inst, d, spark=False): return room(mix(d, *[(step * i, inst(hz(n), .95), .7) for i, n in enumerate(ns)], *([(step * len(ns), bells(.8), .7)] if spark else [])), .18)
def room(x, wet): return reverb(np.concatenate([x, np.zeros(int(.5 * SR))]), wet, .8)


# === voices and work =========================================================================================
def squeak_(f0, f1, d, wob=0.0, soft=.35):
    t = np.linspace(0, 1, int(d * SR)); f = f0 * (f1 / f0) ** np.sin(t * np.pi * .62) * (1 + wob * np.sin(2 * np.pi * 28 * t * d)); ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) + soft * np.sin(2 * ph) * .4 + .10 * np.sin(.5 * ph); return y * np.sin(np.pi * t ** .8) ** 1.2
@sfx
def squeak1(): return squeak_(2300, 3300, .09)
@sfx
def squeak2(): return mix(.24, (0, squeak_(2500, 3100, .06), .8), (.10, squeak_(2700, 3700, .09), 1))
@sfx
def squeak3(): return squeak_(3300, 2500, .13, .02)
@sfx
def squeak4(): return mix(.30, (0, squeak_(2900, 3500, .05), .8), (.075, squeak_(2900, 3500, .05), .9), (.15, squeak_(3000, 3900, .07), 1))
@sfx
def squeak5(): return squeak_(2100, 2900, .16, .05)
@sfx
def squeak6(): return mix(.26, (0, squeak_(3400, 2700, .07), .9), (.12, squeak_(2600, 3000, .08), .8))
def hit(f, w): return mix(.20, (0, bar(f, .12, [(1, 1, .014), (2.76, .5, .008), (5.4, .3, .004)], 1, .5), .5), (0, wood(w, 1), .9))
@sfx
def drum(): return mix(.40, (0, sweep(235, 128, .18) * env(int(.18 * SR), .001, .055), .9), (0, bp(noise(.14), 1900, .7) * env(int(.14 * SR), .001, .030), .55), (0, wood(310, .7), .35))
@sfx
def snip(): return mix(.34, (0, fade(sweep_noise(2300, 5200, .08), .01, .03), .35), (.075, bar(3350, .22, [(1, 1, .030), (2.41, .5, .018), (3.9, .25, .01)], .8, .5), .6), (.080, wood(900, .5), .4))
@sfx
def trumpet(): return room(mix(.95, (0, reed(hz('D4'), .12), .7), (.13, reed(hz('A4'), .17), .8), (.31, reed(hz('G4'), .34), .8), (.31, reed(hz('G4') * 1.012, .34), .5)), .15)
@sfx
def hammer1(): return hit(1900, 430)
@sfx
def hammer2(): return hit(2150, 480)
@sfx
def hammer3(): return mix(.36, (0, hit(1800, 400), .9), (.14, hit(2000, 440), .8))
@sfx
def grind(): n = noise(.9); t = t_(.9); return fade(lp(n, 700) * (.6 + .4 * np.sin(2 * np.pi * 5.2 * t)) + bp(n, 2300, 1.5) * .25 * (.5 + .5 * np.sin(2 * np.pi * 10.4 * t)), .12, .3)
@sfx
def saw(): return mix(.80, (0, fade(sweep_noise(1500, 2600, .26), .05, .08) * (1 + .5 * np.sign(np.sin(2 * np.pi * 95 * t_(.26)))), .6), (.36, fade(sweep_noise(2500, 1300, .30), .05, .10) * (1 + .5 * np.sign(np.sin(2 * np.pi * 85 * t_(.30)))), .6))
@sfx
def pop(): t = t_(.35); return mix(.42, (0, ticktock(False, 1), 1), (.02, np.sin(2 * np.pi * 190 * t + 5 * np.exp(-t / .06) * np.sin(2 * np.pi * 34 * t)) * env(len(t), .003, .08), .7), (.03, sweep(500, 1100, .05) * env(int(.05 * SR), .003, .02), .3))
@sfx
def stitch(): return mix(.75, *[(.066 * i, mix(.05, (0, ticktock(i % 2 == 0, .7), .8), (0, lp(noise(.02), 1500), .3)), .8) for i in range(10)])
@sfx
def pick(): return mix(.35, (0, bar(2750, .3, [(1, .8, .05), (1.52, .6, .035), (2.31, .4, .02)], .8, .6), .6), (0, wood(260, 1), .7), (.05, bp(noise(.12), 3000, .8) * env(int(.12 * SR), .01, .03), .2))
@sfx
def chop(): return mix(.28, (0, wood(380, 1), 1), (0, hp(noise(.05), 1800) * env(int(.05 * SR), .001, .009), .5), (.06, wood(640, .5), .4))
@sfx
def crackle(): return mix(1.0, (0, fade(lp(noise(1.0), 420), .2, .4), .5), *[(rng.uniform(0, .9), fade(hp(noise(.012), 1500), .0005, .008), rng.uniform(.2, .8)) for _ in range(16)])
@sfx
def clink(): return mix(.70, (0, bar(3136, .6, [(1, .8, .14), (2.32, .4, .06), (4.25, .2, .03)], .7), .5), (.07, bar(3951, .6, [(1, .8, .12), (2.32, .4, .05)], .6), .4))
@sfx
def bubble(): return mix(.80, *[(rng.uniform(0, .6), sweep(f, f * 2.1, .06) * np.hanning(int(.06 * SR)), .5) for f in rng.uniform(230, 520, 9)])
@sfx
def musicbox_(): return room(mix(1.4, *[(.14 * i, musicbox(hz(n), .7), .5) for i, n in enumerate(['E6', 'G6', 'D6', 'C6'])]), .2)
@sfx
def rustle(): return mix(.50, *[(rng.uniform(0, .3), fade(bp(noise(.12), rng.uniform(2800, 6500), .9), .03, .07), rng.uniform(.2, .5)) for _ in range(8)])
@sfx
def buzzing():
    t = t_(1.0); f = 205 + 18 * np.sin(2 * np.pi * 1.7 * t) + 7 * np.sin(2 * np.pi * 5.1 * t); ph = 2 * np.pi * np.cumsum(f) / SR
    return fade(lp(sum(np.sin(k * ph) / k for k in range(1, 9)), 1500) * (.6 + .4 * np.sin(2 * np.pi * 2.3 * t)), .25, .35) * .5
@sfx
def squish(): return mix(.42, (0, sweep(330, 120, .22) * np.hanning(int(.22 * SR)), .5), (0, bp(noise(.3), 700, 1.5) * np.hanning(int(.3 * SR)) * (1 + np.sin(2 * np.pi * 31 * t_(.3))), .5), (.24, sweep(180, 420, .07) * np.hanning(int(.07 * SR)), .4))
@sfx
def cheer(): return room(mix(1.3, *[(rng.uniform(0, .75), squeak_(rng.uniform(2100, 3000), rng.uniform(2900, 4200), rng.uniform(.06, .15)), rng.uniform(.12, .4)) for _ in range(26)]), .25)
@sfx
def munch(): return mix(.70, *[(.13 * i, fade(bp(noise(.05), 1900 + 500 * (i % 2), 1.1), .004, .03), .5) for i in range(5)])
@sfx
def splash(): return mix(.60, (0, fade(bp(noise(.4), 1700, .7), .01, .35), .5), *[(.06 + .05 * i, sweep(500 + 130 * i, 1200, .05) * np.hanning(int(.05 * SR)), .4) for i in range(4)])
@sfx
def quack(): t = t_(.18); ph = 2 * np.pi * np.cumsum(420 - 700 * t) / SR; return fade(bp(sum(np.sin(k * ph) / k ** .5 for k in range(1, 14)), 1300, 1.8), .01, .05) * .6
@sfx
def purr(): t = t_(3.0); return fade(lp(noise(3.0), 240) * (.25 + .75 * np.clip(np.sin(2 * np.pi * 23 * t), 0, 1) ** 2) * (.6 + .4 * np.sin(2 * np.pi * .75 * t - 1.2)), .4, .9)
@sfx
def meow():
    t = t_(.95); f = 430 + 330 * np.sin(np.pi * np.clip(t / .95, 0, 1) ** .7) - 90 * t; ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(k * ph) / k ** .8 for k in range(1, 11)); g = np.clip(t / .35, 0, 1); y = bp(x, 850, 1.2) * (1 - g * .6) + bp(x, 1700, 1.4) * g * .8
    return room(fade(y, .09, .45), .5)
@sfx
def shutter(): return mix(.30, (0, hp(noise(.010), 2600) * env(int(.010 * SR), .001, .004), .7), (.002, wood(900, .7), .6), (.085, hp(noise(.014), 2000) * env(int(.014 * SR), .001, .005), .6), (.087, wood(700, .7), .6), (.10, fade(bp(noise(.16), 3200, 2.0), .02, .08), .10))
@sfx
def snore(): t = t_(1.3); return fade(bp(noise(1.3), 420, 1.4) * np.sin(np.pi * t / 1.3) ** 2 * (.6 + .4 * np.sin(2 * np.pi * 26 * t)), .1, .3) * .8



# === the travelling guests: everybody mumbles in their own way ===============================================
def syl(f0, f1, d, form, wob=0.0, hiss=.0):
    """One syllable: a buzzing throat behind two resonances (f, width, loudness)."""
    t = np.linspace(0, 1, int(d * SR)); f = f0 * (f1 / f0) ** t * (1 + wob * np.sin(2 * np.pi * 5.6 * t * d)); ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(k * ph) / k for k in range(1, max(int(5200 / max(f0, f1)), 3))) + hiss * noise(d)[:len(t)]
    return sum(bp(x, a, q) * g for a, q, g in form) * np.sin(np.pi * t ** .6) ** .8
def talk(d, *parts): return room(mix(d, *parts), .10)
def chirp(f0, f1, d): t = np.linspace(0, 1, int(d * SR)); ph = 2 * np.pi * np.cumsum(f0 + (f1 - f0) * np.sin(np.pi * t) ** 1.4) / SR; return (np.sin(ph) + .18 * np.sin(2 * ph)) * np.sin(np.pi * t) ** .9
@sfx
def v_wrobel(): return talk(.85, (0, chirp(2700, 4300, .075), .8), (.11, chirp(3000, 4700, .07), .9), (.26, chirp(2500, 3900, .09), .7), *[(.42 + .042 * i, chirp(3300 - 90 * i, 4300 - 120 * i, .034), .7 - .05 * i) for i in range(6)])
@sfx
def v_jez():
    f = [(480, 1.6, 1), (1150, 2.2, .5)]; sniff = lambda c: fade(bp(noise(.09), c, 1.4), .02, .05)
    return talk(1.15, (0, sniff(1500), .55), (.12, sniff(1900), .6), (.24, sniff(1700), .4), (.40, syl(205, 170, .17, f), 1), (.60, syl(185, 215, .13, f), .9), (.77, syl(210, 150, .22, f, .01), 1))
@sfx
def v_mysz():
    f = [(1250, 1.4, 1), (2700, 2.0, .5)]
    return talk(.95, (0, syl(560, 640, .11, f), .8), (.14, syl(620, 520, .10, f), .8), (.29, syl(540, 700, .16, f, .01), .9), (.52, squeak_(2300, 3000, .07), .35), (.62, squeak_(2500, 3300, .08), .3))
@sfx
def v_slimaczyca():
    f = [(520, 1.3, 1), (980, 1.6, .7)]
    return talk(1.5, (0, syl(262, 220, .40, f, .012), .9), (.46, syl(233, 311, .34, f, .014), .9), (.84, syl(294, 233, .46, f, .018), .8))
@sfx
def v_biedronka():
    f = [(1500, 1.3, 1), (3100, 2.0, .6)]
    return talk(.95, *[(.095 * i, syl(q, q * r, .085, f), .85) for i, (q, r) in enumerate([(690, 1.1), (760, .95), (720, 1.2), (880, 1.0), (980, 1.25)])], (.52, bp(noise(.28), 900, 2.2) * (1 + np.sin(2 * np.pi * 58 * t_(.28))) * np.hanning(int(.28 * SR)), .5))
@sfx
def v_kret():
    f = [(310, 1.5, 1), (820, 2.2, .55)]
    return talk(1.2, (0, syl(128, 112, .17, f, 0, .12), 1), (.21, syl(118, 140, .13, f, 0, .12), .95), (.38, syl(146, 104, .28, f, 0, .12), 1), (.74, bar(2350, .35, [(1, .8, .09), (2.7, .4, .04)], .8, .2), .20), (.86, bar(2350, .3, [(1, .8, .07), (2.7, .4, .03)], .7, .2), .13))
@sfx
def v_zaba():
    f = [(700, 1.4, 1), (1250, 1.8, .8)]; c = lambda d: syl(150, 128, d, [(600, 1.6, 1), (1500, 2.0, .6)]) * (.45 + .55 * np.sign(np.sin(2 * np.pi * 47 * t_(d)))[:int(d * SR)])
    return room(mix(1.7, (0, c(.16), .7), (.20, c(.20), .8), (.48, syl(hz('G4'), hz('G4'), .30, f, .006), .8), (.78, syl(hz('C5'), hz('C5') * 1.01, .70, f, .016), .9)), .22)
@sfx
def v_wiewiorka():
    f = [(1000, 1.4, 1), (2200, 2.0, .6)]; tk = lambda q: mix(.04, (0, wood(q, .8), .8), (0, hp(noise(.012), 2400), .2))
    return talk(1.0, (0, tk(900), .7), (.06, tk(1000), .7), (.12, tk(940), .7), *[(.22 + .088 * i, syl(q, q * r, .08, f), .85) for i, (q, r) in enumerate([(430, 1.1), (480, .9), (440, 1.2), (560, .95), (500, 1.3)])], (.72, tk(1050), .6), (.78, tk(1150), .6))


# === endless layers ============================================================================================
@bed
def birds():
    d = 26; y = np.zeros((int(d * SR), 2)); at = 0.4
    def tweet(k):
        if k == 0: return mix(.7, *[(.11 * i, squeak_(3600 + 200 * (i % 2), 4700, .06, 0, .1), .6) for i in range(5)])
        if k == 1: return mix(.9, (0, squeak_(3100, 2500, .22, 0, .08), .6), (.30, squeak_(2500, 2900, .26, 0, .08), .6))
        if k == 2: return mix(.8, *[(.045 * i, squeak_(5200 - 90 * i, 4500 - 90 * i, .035, 0, .05), .45) for i in range(14)])
        return mix(.6, (0, squeak_(2700, 3900, .12, .01, .08), .6), (.17, squeak_(3900, 3000, .14, 0, .08), .6))
    while at < d: add(y, tweet(int(rng.integers(0, 4))), at, rng.uniform(.12, .5), rng.uniform(-.9, .9)); at += rng.uniform(.5, 1.9)
    return reverb(y, .55, 1.6, 5200)
@bed
def night():
    d = 20; t = t_(d); y = np.zeros((len(t), 2))
    for f, rate, burst, pan, g in [(4310, 26, 1.25, -.7, .16), (4720, 31, 1.0, .6, .13), (3890, 22, 2.0, .1, .10)]:
        # whole numbers of pulses per loop keep the seam silent
        r = round(rate * d) / d; b = round(d / burst) / d; a = np.clip(np.sin(2 * np.pi * r * t), 0, 1) ** 2 * np.clip(np.sin(2 * np.pi * b * t) * 3, 0, 1); add(y, np.sin(2 * np.pi * round(f * d) / d * t) * a, 0, g, pan)
    for at in (5.2, 13.8):
        for k, (o, l) in enumerate([(0, .28), (.42, .18), (.66, .5)]): u = t_(l); add(y, np.sin(2 * np.pi * 392 * u * (1 - .03 * u)) * np.sin(np.pi * u / l) ** 1.3, at + o, .10, -.4 if at < 9 else .5)
    return reverb(y, .4, 1.8, 3500)
def looped(n, d, x): k = int(x * SR); w = np.linspace(0, 1, k)[:, None]; y = n[:int(d * SR)].copy(); y[:k] = y[:k] * np.sqrt(w) + n[int(d * SR):int(d * SR) + k] * np.sqrt(1 - w); return y
@bed
def wind_():
    d = 20; x = 2.0; n = rng.standard_normal((int((d + x) * SR), 2)); t = np.arange(len(n)) / SR; m = .55 + .3 * np.sin(2 * np.pi * 2 / d * t) + .15 * np.sin(2 * np.pi * 5 / d * t + 1)
    return looped(lp(n, 380, 1) * m[:, None] + bp(n, 950, 1.6) * (m ** 3)[:, None] * .35, d, x)
@bed
def water():
    d = 14; x = 1.5; n = rng.standard_normal((int((d + x) * SR), 2)); y = looped(bp(n, 1100, .6) * .16 + bp(n, 3300, .9) * .05, d, x)
    for _ in range(330):
        f = rng.uniform(380, 1500); l = rng.uniform(.03, .09); add(y, sweep(f, f * rng.uniform(1.25, 1.9), l) * np.hanning(int(l * SR)), rng.uniform(0, d), rng.uniform(.04, .30), rng.uniform(-.8, .8))
    return reverb(y, .18, .7)
@bed
def murmur():
    """Chatter of small cheeks: syllables of pulses through two moving formants."""
    d = 18; y = np.zeros((int(d * SR), 2))
    for v in range(9):
        at = rng.uniform(0, 1.5); base = rng.uniform(420, 760); pan = rng.uniform(-.8, .8)
        while at < d - .3:
            for _ in range(int(rng.integers(3, 8))):
                l = rng.uniform(.06, .15); t = t_(l); f = base * rng.uniform(.85, 1.25) * (1 + .12 * np.sin(np.pi * t / l)); ph = 2 * np.pi * np.cumsum(f) / SR; s = sum(np.sin(k * ph) / k for k in range(1, 7)); s = bp(s, rng.uniform(900, 2300), 1.5) * np.hanning(len(t)); add(y, s, at % d, rng.uniform(.2, .5), pan); at += l * rng.uniform(.9, 1.3)
            at += rng.uniform(.5, 2.2)
    return reverb(lp(y, 3600, 1), .4, 1.0, 3000)
@bed
def rain():
    d = 14; x = 1.5; n = rng.standard_normal((int((d + x) * SR), 2)); y = looped(bp(n, 5200, .5) * .10 + lp(n, 600, 1) * .10, d, x)
    for _ in range(900): f = rng.uniform(1500, 5200); add(y, bar(f, .03, [(1, 1, .004)], 1, .3), rng.uniform(0, d), rng.uniform(.02, .16), rng.uniform(-1, 1))
    return reverb(y, .15, .6)


# === music ========================================================================================================
class Song:
    def __init__(s, bpm, meter, bars, swing=0.0, tail=4.0): s.b = 60 / bpm; s.m = meter; s.sw = swing; s.tracks = {}; s.len = bars * meter * s.b + tail
    def time(s, bar, beat):
        w = beat % 1; beat = beat - w + (w + s.sw * (.5 - abs(w - .5)) * 1.0 if s.sw else w); return (bar * s.m + beat) * s.b
    def buf(s, n): return s.tracks.setdefault(n, np.zeros((int(s.len * SR), 2)))
    def hit(s, tr, x, bar, beat, g=1.0, pan=0.0, loose=.006): t = max(s.time(bar, beat) + rng.normal(0, loose), 0); add(s.buf(tr), x, t, g * rng.uniform(.9, 1.06), pan)
    def line(s, tr, inst, bar, text, g=1.0, pan=0.0, oct_=0, held=False, vel=(.75, 1.0)):
        """'E5:1.5 -:.5 | G5 A5' — note:beats, '-' rests, bars are only for the eye."""
        beat = 0.0
        for w in text.replace('|', ' ').split():
            n, _, l = w.partition(':'); l = float(l or 1)
            if n != '-':
                f = hz(n) * 2 ** oct_; strong = (beat % s.m) in (0, s.m / 2); v = vel[1] if strong else rng.uniform(*vel); s.hit(tr, inst(f, l * s.b * .94, v) if held else inst(f, v), bar + int(beat // s.m), beat % s.m, g, pan)
            beat += l
    def out(s, levels, wet, size=1.3, dark=4200):
        y = sum(b * levels.get(n, 1.0) for n, b in s.tracks.items()); y = hp(reverb(y, wet, size, dark), 45, 1); k = int(1.5 * SR); y[-k:] *= np.linspace(1, 0, k)[:, None] ** 1.5; return y

CH = {'C': 'C3 G3 C4 E4 G4', 'Am7': 'A2 E3 G3 C4 E4', 'F': 'F2 C3 A3 C4 F4', 'Fmaj7': 'F2 C3 A3 C4 E4', 'G': 'G2 D3 B3 D4 G4', 'Dm7': 'D3 A3 C4 F4 A4', 'C/E': 'E2 C3 G3 C4 E4', 'D7': 'D3 A3 C4 F#4 A4', 'Em': 'E2 B2 G3 B3 E4', 'D': 'D3 A3 D4 F#4 A4', 'Am': 'A2 E3 A3 C4 E4', 'G/B': 'B2 D3 G3 B3 D4', 'A7': 'A2 E3 G3 C#4 E4', 'Bb': 'A#2 F3 A#3 D4 F4', 'Bbmaj7': 'A#2 F3 A3 D4 F4', 'F/A': 'A2 F3 A3 C4 F4', 'Gm7': 'G2 D3 F3 A#3 D4', 'G7': 'G2 D3 F3 B3 D4', 'Dm': 'D3 A3 D4 F4 A4', 'Bm': 'B2 F#3 B3 D4 F#4', 'B7': 'B2 F#3 A3 D#4 F#4', 'E7': 'E2 B2 G#3 D4 E4', 'A': 'A2 E3 A3 C#4 E4', 'Gmaj7': 'G2 D3 F#3 B3 D4', 'Cmaj7': 'C3 G3 B3 E4 G4'}
def ch(n): return [hz(x) for x in CH[n].split()]
def bars_of(text): return [b.split() for b in text.split('|')]


@music
def morning():
    s = Song(92, 4, 44, tail=5); A = bars_of('C|Am7|Fmaj7|G|C|Am7|Dm7 G|C'); B = bars_of('F|C/E|Dm7|C|F|C/E|D7|G')
    m1 = 'G4:.5 C5:.5 E5 D5:.5 E5:.5 G5 | E5:1.5 D5:.5 C5 A4 | A4:.5 C5:.5 F5 E5:.5 D5:.5 C5 | D5:2.5 -:.5 G4:.5 B4:.5 | G4:.5 C5:.5 E5 D5:.5 E5:.5 G5 | A5:1.5 G5:.5 E5 C5 | D5:.5 F5:.5 A5:.5 G5:.5 F5:.5 E5:.5 D5:.5 B4:.5 | C5:3 -'
    m2 = 'A5 G5:.5 F5:.5 C5 F5 | G5 F5:.5 E5:.5 C5:2 | F5 E5:.5 D5:.5 A4 D5 | E5:3 - | A5:.5 A5:.5 G5:.5 F5:.5 C5 A5 | G5:.5 G5:.5 F5:.5 E5:.5 C5 G5 | F#5 E5:.5 D5:.5 A4 F#5 | G5:2 D5 B4'
    low = 'E4:4 | C4:4 | A4:2 C5:2 | B4:4 | E4:2 G4:2 | C5:4 | D5:2 B4:2 | E4:3 -'
    form = [('i', A[:4], 0), ('A', A, 4), ('A2', A, 12), ('B', B, 20), ('A3', A, 28), ('o', A[4:], 36)]
    for tag, prog, at in form:
        for i, chords in enumerate(prog):
            bar_ = at + i
            for q in range(4):
                c = ch(chords[0] if len(chords) == 1 or q < 2 else chords[1])
                s.hit('tick', ticktock(q % 2 == 0, .5 if q else .7), bar_, q, .22, .25, .001)
                if tag != 'i' and q in (0, 2): s.hit('bass', pizz(c[0] if q == 0 else c[1] / (2 if c[1] > 200 else 1), .9), bar_, q, .9)
                for h in (0, .5):
                    k = [0, 2, 3, 4, 3, 2, 4, 3][int(q * 2 + h * 2)]; s.hit('arp', uke(c[k], .55 + .2 * (h == 0)), bar_, q + h, .42, -.35)
                    if tag not in ('i', 'o'): s.hit('shake', shaker(.9 if h else .55), bar_, q + h, .20, .45)
            if tag in ('B', 'A3'): s.hit('pad', pad(ch(chords[0])[1:], 4 * s.b), bar_, 0, .55)
    s.line('mel', kalimba, 4, m1); s.line('mel', kalimba, 12, m1); s.line('low', lambda f, d, v: flute(f, d, v), 12, low, .32, .2, 0, True); s.line('flute', lambda f, d, v: flute(f, d, v), 20, m2, .55, .15, 0, True)
    s.line('mel', kalimba, 28, m1); s.line('oct', musicbox, 28, m1, .22, .2, 1); s.line('mel', kalimba, 36, 'G4:.5 C5:.5 E5 D5:.5 E5:.5 G5 | A5:1.5 G5:.5 E5 C5 | D5 F5 A5 B5 | C6:4', .9)
    for i, n in enumerate(['C5', 'E5', 'G5', 'C6', 'E6']): s.hit('oct', musicbox(hz(n), .8), 40, i * .5, .4, -.2 + .1 * i)
    s.hit('bass', pizz(hz('C3')), 40, 0, .9); return s.out({'mel': .85, 'arp': .8, 'bass': .55}, .30)


@music
def market():
    s = Song(112, 4, 52, .30, 4); A = bars_of('G|Em|C|D|G|Em|Am D|G'); B = bars_of('C|G/B|Am|D|C|G/B|A7|D')
    m1 = 'G4:.5 B4:.5 D5:.5 B4:.5 G5 D5 | E5:.5 D5:.5 B4 G4 - | C5:.5 E5:.5 G5:.5 E5:.5 C5 E5 | D5:.5 E5:.5 D5:.5 C5:.5 A4 - | G4:.5 B4:.5 D5:.5 B4:.5 G5 D5 | E5:.5 G5:.5 B5 A5:.5 G5:.5 E5 | C5:.5 E5:.5 A5:.5 G5:.5 F#5:.5 E5:.5 D5:.5 F#5:.5 | G5 D5:.5 B4:.5 G4 -'
    m2 = 'E5 E5:.5 F#5:.5 G5 E5 | D5 D5:.5 E5:.5 B4:2 | C5 C5:.5 D5:.5 E5 C5 | A4 B4:.5 C5:.5 D5:2 | E5 E5:.5 F#5:.5 G5 C6 | B5 A5:.5 G5:.5 D5:2 | C#5:.5 E5:.5 G5:.5 E5:.5 A5 G5 | F#5 E5:.5 F#5:.5 D5:2'
    for tag, prog, at in [('i', A[:2], 0), ('A', A, 2), ('A2', A, 10), ('B', B, 18), ('A3', A, 26), ('B2', B, 34), ('A4', A, 42)]:
        for i, chords in enumerate(prog):
            b = at + i
            for q in range(4):
                c = ch(chords[0] if len(chords) == 1 or q < 2 else chords[1])
                if q % 2 == 0: s.hit('bass', pizz(c[0] if q == 0 else c[1] / (2 if c[1] > 180 else 1), 1), b, q, .9)
                else:
                    for k, f in enumerate(c[2:]): s.hit('chop', uke(f, .7), b, q + k * .02, .34, -.4)
                    if tag not in ('i', 'A'): s.hit('acc', sum(reed(f, .16, .7) for f in c[2:]), b, q, .20, .35)
                    s.hit('perc', brush(.8), b, q, .5, .1)
                s.hit('perc', wood(1050 if q % 2 else 820, .5), b, q + .5, .20, .5)
                if tag in ('A3', 'A4', 'B2'): s.hit('perc', shaker(.7), b, q, .22, -.5); s.hit('perc', shaker(1), b, q + .5, .28, -.5)
    s.line('mel', toypiano, 2, m1, .8); s.line('mel', marimba, 10, m1, 1.0); s.line('acc', lambda f, d, v: reed(f, d, v), 18, m2, .62, .2, 0, True); s.line('mel', marimba, 26, m1, .9); s.line('top', toypiano, 26, m1, .4, .3, 1)
    s.line('fl', lambda f, d, v: flute(f, d, v), 34, m2, .5, -.1, 0, True); s.line('acc', lambda f, d, v: reed(f, d, v), 34, m2, .30, .3, -1, True); s.line('mel', marimba, 42, m1, 1.0); s.line('top', musicbox, 42, m1, .35, .3, 1)
    for f in ch('G'): s.hit('chop', uke(f, .9), 50, 0, .6)
    s.hit('bass', pizz(hz('G2')), 50, 0, 1); s.hit('mel', marimba(hz('G5')), 50, 0, .8); s.hit('mel', marimba(hz('D5')), 50, 1, .6); s.hit('mel', marimba(hz('G4')), 50, 2, .8); s.hit('bass', pizz(hz('G2')), 50, 2, 1); return s.out({'bass': .55, 'mel': .8}, .20, .9)


@music
def night():
    s = Song(76, 3, 44, tail=6); A = bars_of('Fmaj7|Dm7|Bbmaj7|C|Fmaj7|Dm7|Gm7 C|F'); B = bars_of('Bb|F/A|Gm7|F|Bb|F/A|G7|C')
    m1 = 'A5:2 G5 | F5:2 C5 | D5 F5 A5 | G5:3 | A5:2 C6 | D6:2 A5 | A#5 A5 G5 | F5:3'; m2 = 'D5 F5 A#5 | A5:2 F5 | G5 F5 D5 | C5:3 | D5 F5 D6 | C6:2 A5 | B4 D5 G5 | G5:2 E5'
    for tag, prog, at in [('i', A[:4], 0), ('A', A, 4), ('A2', A, 12), ('B', B, 20), ('A3', A, 28), ('o', A[4:], 36)]:
        for i, chords in enumerate(prog):
            b = at + i; c0 = ch(chords[0]); s.hit('pad', pad(c0[1:], 3 * s.b, 1, 700), b, 0, .75); s.hit('bass', pizz(c0[0], .8), b, 0, .6)
            for q in range(3):
                c = ch(chords[0] if len(chords) == 1 or q < 2 else chords[1])
                for h in (0, .5): s.hit('arp', kalimba(c[[1, 2, 3, 4, 3, 2][int(q * 2 + h * 2)]], .5), b, q + h, .34, -.3 + .1 * q, .012)
            if tag in ('A2', 'A3', 'B'): s.hit('tick', ticktock(True, .5), b, 0, .10, .4); s.hit('tick', ticktock(False, .4), b, 2, .07, .4)
    s.line('mel', musicbox, 4, m1, .8); s.line('mel', musicbox, 12, m1, .8); s.line('low', lambda f, d, v: flute(f, d, v), 12, 'C5:3 | A4:3 | F4:3 | E4:3 | C5:3 | A4:3 | A#4:2 G4 | A4:3', .20, .2, 0, True)
    s.line('mel', celesta, 20, m2, .8, .05); s.line('mel', musicbox, 28, m1, .8); s.line('low', lambda f, d, v: flute(f, d, v), 28, 'F4:3 | F4:3 | D5:3 | C5:3 | F4:3 | F4:3 | D5:2 E5 | F5:3', .20, -.2, 0, True); s.line('mel', musicbox, 36, 'A5:2 C6 | D6:2 A5 | A#5 A5 G5 | F5:3', .6)
    for i, n in enumerate(['F4', 'A4', 'C5', 'F5', 'A5']): s.hit('mel', musicbox(hz(n), .7), 40, i * .6, .45, -.2 + .1 * i)
    s.hit('pad', pad(ch('F')[1:], 3 * s.b, 1, 700), 40, 0, .75); return s.out({'arp': .8, 'bass': .5}, .42, 1.9, 3000)


@music
def winter():
    s = Song(112, 3, 60, tail=5); A = bars_of('Em|C|G|D|Em|C|D|G'); B = bars_of('C|D|Bm|Em|Am|D|G|B7')
    m1 = 'E5 G5 B5 | A5:2 G5 | D5 G5 B5 | A5:3 | E5 G5 B5 | C6:2 B5 | A5 G5 F#5 | G5:3'; m2 = 'C6:2 B5 | A5:2 F#5 | B5:2 F#5 | G5:2 E5 | A5 C6 E6 | D6 C6 A5 | B5:3 | D#5 F#5 B5'
    for tag, prog, at in [('i', A[:4], 0), ('A', A, 4), ('A2', A, 12), ('B', B, 20), ('A3', A, 28), ('B2', B, 36), ('A4', A, 44), ('o', A[4:], 52)]:
        for i, chords in enumerate(prog):
            c = ch(chords[0]); b = at + i; s.hit('bass', pizz(c[0] if i % 2 == 0 or tag == 'i' else c[1] / (2 if c[1] > 180 else 1), 1), b, 0, .8)
            for q in (1, 2):
                for f in c[2:]: s.hit('chop', uke(f, .55), b, q, .26, -.3)
            if tag != 'i':
                for q in range(3): s.hit('bells', bells(.9 if q == 0 else .5), b, q, .38 if tag not in ('A', 'o') else .22, .4)
            if tag in ('B', 'A3', 'B2', 'A4'): s.hit('pad', pad(c[1:], 3 * s.b, 1, 900), b, 0, .55)
    s.line('mel', celesta, 4, m1); s.line('mel', musicbox, 12, m1, .9); s.line('mel', celesta, 20, m2); s.line('mel', musicbox, 28, m1, .9); s.line('low', marimba, 28, m1, .5, -.2, -1); s.line('fl', lambda f, d, v: flute(f, d, v), 36, m2, .45, .1, 0, True); s.line('mel', musicbox, 36, m2, .35, .2)
    s.line('mel', celesta, 44, m1); s.line('top', musicbox, 44, m1, .3, .2, 1); s.line('mel', celesta, 52, 'E5 G5 B5 | C6:2 B5 | A5 G5 F#5 | G5:3', .8)
    for i, n in enumerate(['G4', 'B4', 'D5', 'G5', 'B5', 'D6']): s.hit('mel', musicbox(hz(n), .8), 56, i * .5, .5)
    s.hit('bass', pizz(hz('G2')), 56, 0, .8); return s.out({'bass': .5, 'mel': .9}, .34, 1.6)


@music
def festyn():
    """A polka for the town festival."""
    s = Song(124, 4, 42, tail=4); A = bars_of('D|D|G|D|A7|A7|D A7|D'); B = bars_of('G|D|A7|D|G|D|A7|D')
    m1 = 'F#5:.5 A5:.5 D6:.5 A5:.5 F#5 A5 | F#5:.5 G5:.5 A5:.5 F#5:.5 D5 - | B5:.5 A5:.5 G5:.5 A5:.5 B5 D6 | A5:.5 B5:.5 A5:.5 G5:.5 F#5 - | E5:.5 G5:.5 C#6:.5 A5:.5 G5 E5 | E5:.5 F#5:.5 G5:.5 E5:.5 C#5 A4 | D5:.5 F#5:.5 A5:.5 F#5:.5 E5:.5 G5:.5 C#5:.5 E5:.5 | D5 F#5:.5 A5:.5 D5 -'
    m2 = 'D6 B5:.5 D6:.5 G5 B5 | A5 F#5:.5 A5:.5 D5 F#5 | E5:.5 F#5:.5 G5:.5 A5:.5 B5 C#6 | D6:.5 C#6:.5 B5:.5 A5:.5 F#5 - | D6 B5:.5 D6:.5 G5 B5 | A5 F#5:.5 A5:.5 D5 F#5 | E5:.5 G5:.5 C#6:.5 B5:.5 A5 C#5 | D5 A5 D6 -'
    for tag, prog, at in [('A', A, 0), ('A2', A, 8), ('B', B, 16), ('B2', B, 24), ('A3', A, 32)]:
        for i, chords in enumerate(prog):
            for q in range(4):
                c = ch(chords[0] if len(chords) == 1 or q < 2 else chords[1]); b = at + i
                if q % 2 == 0: s.hit('bass', pizz(c[0] if q == 0 else c[1] / (2 if c[1] > 180 else 1), 1), b, q, 1); s.hit('perc', boom(.8), b, q, .5)
                else: s.hit('acc', sum(reed(f, .13, .8) for f in c[2:]), b, q, .30, .3); s.hit('perc', brush(1), b, q, .6)
                s.hit('perc', shaker(.8), b, q + .5, .35, -.4); s.hit('perc', wood(1100, .5), b, q + .5, .16, .5)
    R = lambda f, d, v: reed(f, d, v)
    s.line('lead', R, 0, m1, .75, -.1, 0, True); s.line('lead', R, 8, m1, .7, -.1, 0, True); s.line('mel', marimba, 8, m1, .7, .2); s.line('fl', lambda f, d, v: flute(f, d, v), 16, m2, .5, .1, 0, True); s.line('mel', marimba, 16, m2, .5, .2, -1); s.line('lead', R, 24, m2, .7, -.1, 0, True); s.line('mel', toypiano, 24, m2, .4, .3)
    s.line('lead', R, 32, m1, .7, -.1, 0, True); s.line('mel', marimba, 32, m1, .7, .2); s.line('fl', lambda f, d, v: flute(f, d, v), 32, m1, .3, .1, 0, True)
    for q in (0, 1): s.hit('acc', sum(reed(f, .2, 1) for f in ch('D')[1:]), 40, q * 1.0, .4); s.hit('bass', pizz(hz('D3')), 40, q, 1); s.hit('perc', boom(1), 40, q, .8)
    return s.out({'bass': .6}, .18, .9)


@music
def carousel():
    """Waltz of the music-box carousel: comb and barrel organ."""
    s = Song(172, 3, 50, tail=4); A = bars_of('C|C|F|G|G7|G7|G7|C|C|C|Am|F|F|C|G7|C'); B = bars_of('Am|Am|G|G|F|F|C|G7|Am|Am|G|G|F|G7|C|C')
    m1 = 'G5 E5 G5 | C6:2 B5 | A5 F5 A5 | B5:3 | F5 D5 F5 | B5:2 A5 | G5 F5 D5 | E5:3 | G5 E5 G5 | C6:2 D6 | E6 C6 A5 | F5:3 | A5 C6 A5 | G5 E5 C5 | D5 G4 B4 | C5:3'
    m2 = 'E6:2 D6 | C6 B5 A5 | D6:2 C6 | B5 A5 G5 | C6:2 B5 | A5 G5 F5 | E5 G5 C6 | B5:3 | E6:2 D6 | C6 B5 A5 | D6:2 C6 | B5 A5 G5 | A5 C6 F6 | E6 D6 B5 | C6 G5 E5 | C5:3'
    low = 'E4:3 | G4:3 | F4:3 | D4:3 | D4:3 | F4:3 | B3:3 | C4:3 | E4:3 | G4:3 | C5:3 | A4:3 | F4:3 | E4:3 | F4:3 | E4:3'
    for prog, at in ((A, 1), (B, 17), (A, 33)):
        for i, chords in enumerate(prog):
            c = ch(chords[0]); b = at + i
            s.hit('bass', pizz(c[0] if i % 2 == 0 else c[1] / (2 if c[1] > 180 else 1), 1), b, 0, .9)
            for q in (1, 2): s.hit('acc', sum(reed(f, .16, .7) for f in c[2:]), b, q, .22, .25); s.hit('perc', shaker(.6), b, q, .22, -.4)
            if i % 4 == 3: s.hit('perc', bells(.6), b, 0, .5, .4)
    for q in range(3): s.hit('mel', ticktock(q == 0, .7), 0, q, .5)
    R = lambda f, d, v: reed(f, d, v)
    s.line('mel', musicbox, 1, m1, .72, -.12); s.line('low', celesta, 1, low, .28, .3)
    s.line('mel', musicbox, 17, m2, .70, -.12); s.line('lead', R, 17, m2, .30, .2, -1, True)
    s.line('mel', musicbox, 33, m1, .72, -.12); s.line('mel', toypiano, 33, m1, .30, .3, 1); s.line('lead', R, 33, m1, .36, .15, 0, True)
    for f in ch('C')[1:]: s.hit('mel', musicbox(f * 2, .9), 49, 0, .5)
    return s.out({'bass': .55}, .24, .9)


# === output ==========================================================================================================
# loudest moment (60 ms) of every sound, in A-weighted dB; music and beds by their average
LOUD = {'tap': -23, 'tab': -24, 'open': -22, 'close': -23, 'tick': -26, 'turn': -22, 'lift': -22, 'pave': -21, 'error': -20, 'coinlet': -22, 'paper': -21, 'level': -13, 'treasure': -14, 'region': -14, 'cheer': -18, 'boat': -17, 'bell': -17, 'whistle': -18, 'clack': -24, 'snore': -24, 'purr': -20, 'meow': -22, 'shutter': -20, **{'v_' + k: -20 for k in 'wrobel jez mysz slimaczyca biedronka kret zaba wiewiorka'.split()},
        'morning': -21, 'market': -21, 'night': -25, 'winter': -22, 'festyn': -19, 'carousel': -20, 'bed_birds': -27, 'bed_night': -27, 'bed_wind_': -28, 'bed_water': -26, 'bed_murmur': -26, 'bed_rain': -26}
def a_weight(x):
    def g(f): f2 = f * f; return 1.2589 * 12194 ** 2 * f2 * f2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2))
    return shape(x if x.ndim == 1 else x.mean(-1), g)
def level_to(y, db, peak_window=None):
    p = a_weight(y) ** 2
    if peak_window: k = int(peak_window * SR); c = np.concatenate([[0], np.cumsum(np.concatenate([p, np.zeros(k)]))]); r = ((c[k:] - c[:-k]) / k).max()
    else: r = p.mean()
    y = y * 10 ** ((db - 10 * np.log10(r + 1e-12)) / 20); top = np.abs(y).max()
    return np.where(np.abs(y) > .7, np.sign(y) * (.7 + .24 * np.tanh((np.abs(y) - .7) / .24)), y) if top > .7 else y      # soft knee, never clips
def render(job):
    kind, name = job; S.rng = globals()['rng'] = np.random.default_rng(abs(hash_(name)) % 2 ** 32)
    table = {'sfx': SFX, 'music': MUSIC, 'bed': BEDS}[kind]; y = table[name]()
    if kind == 'sfx':
        if y.ndim > 1: y = y.mean(-1)
        y = fade(np.asarray(y), .0008, .02); y = level_to(y / np.abs(y).max(), LOUD.get(name, -22 if name.startswith('squeak') else -18), .06)
        k = np.nonzero(np.abs(y) > .0015)[0][-1] + 1; y = fade(y[:k], .0005, .01)
    else: y = level_to(y / np.abs(y).max(), LOUD[name])
    if kind == 'music': y = fade(y[:np.nonzero(np.abs(y).max(-1) > .002)[0][-1] + 1], .001, .4)
    name = 'bed_' + name[4:].rstrip('_') if kind == 'bed' else name; folder = f'{OUT}/{"music" if kind == "music" else "sfx"}'; os.makedirs(folder, exist_ok=True)
    p = subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', str(1 if y.ndim == 1 else 2), '-i', '-', '-map_metadata', '-1', '-fflags', '+bitexact', '-c:a', 'libvorbis', '-q:a', {'sfx': '4', 'music': '3', 'bed': '1'}[kind], f'{folder}/{name}.ogg'], input=y.astype(np.float32).tobytes())
    return f'{name} {len(y) / SR:.2f}s peak {np.abs(y).max():.2f}' + (' FAILED' if p.returncode else '')
def hash_(n): return int.from_bytes(n.encode(), 'little') % 1000003


if __name__ == '__main__':
    jobs = [('music', n) for n in MUSIC] + [('bed', n) for n in BEDS] + [('sfx', n) for n in SFX]; want = sys.argv[1:]
    if want: jobs = [j for j in jobs if j[1] in want or j[1].rstrip('_') in want or j[1][4:].rstrip('_') in want]
    with ProcessPoolExecutor(6) as ex:
        for line in ex.map(render, jobs): print(line)
