"""Prop kit: the found objects and small craft details every building is assembled from.
All wall-mounted parts face +Z with the wall plane at z=0."""
import math
import random

import numpy as np

from .geo import *  # noqa: F401,F403

PAL = dict(
    cream='#fdeccb', paper='#f3dcb2', white='#fbf3e4', ink='#3d2b2e',
    wood='#cf965a', wood_d='#a06a40', wood_l='#e8bd84', bark='#85583a', char='#4a3632',
    soil='#8a5d40', soil_d='#69442f', sand='#e3c08c', straw='#efc862',
    leaf='#84b648', leaf_d='#5b9241', leaf_l='#abd163', moss='#7d9c40', sage='#9db88a',
    mustard='#f2b238', orange='#ec8336', red='#d5463f', berry='#c5324f', pink='#f3a5a2', rose='#e67f87',
    teal='#3f9d93', mint='#9fd3bd', blue='#4e90bd', sky='#9ccbe0', navy='#38577f', plum='#7b4a78', lav='#a58fcc',
    tin='#c0c9ca', tin_d='#8f9b9e', brass='#e3b04c', gold='#f5c451', copper='#cf7f4f', iron='#5b5962',
    stone='#b9b1a4', stone_d='#938b81', terra='#d8784c', terra_d='#b55b39', glass='#c4e6df', pane='#5f8492', warm='#ffd27a',
)


def P(n):
    return PAL.get(n, n) if isinstance(n, str) else n


# --- openings ----------------------------------------------------------------
def door(w=0.5, h=0.82, color='red', frame='wood_l', step=True, light_win=True, glow=0.35):
    c = P(color)
    parts = [extrude(arch_poly(w, h, 6), 0.07, c, b=0, hl=0.18)]
    for x in (-w * 0.17, w * 0.17):
        parts.append(box(0.012, h * 0.9, 0.012, dark(c, 0.28), b=0, base=True).move(x, 0.02, 0.036))
    r = w / 2
    path = [(-r, 0.0, 0.02), (-r, (h - r) * 0.5, 0.02)] + [(r * math.cos(a), h - r + r * math.sin(a), 0.02)
                                                          for a in np.linspace(math.pi, 0, 9)] + [(r, (h - r) * 0.5, 0.02), (r, 0.0, 0.02)]
    parts.append(tube(path, 0.045, 5, P(frame), round_caps=False))
    if light_win:
        parts.append(extrude(circle_poly(w * 0.17, 10), 0.03, P('pane'), b=0).move(0, h * 0.68, 0.035).glow(glow).gloss(0.8))
        parts.append(torus(w * 0.17, 0.018, P('brass'), 10, 4).move(0, h * 0.68, 0.05).gloss(0.6))
    parts.append(ball(0.032, P('brass'), 6, 4).move(w * 0.3, h * 0.42, 0.06).gloss(1))
    if step:
        parts.append(box(w + 0.26, 0.075, 0.26, P('stone'), b=0.025).move(0, 0, 0.13))
    return join(parts)


def window(r=0.17, frame='wood_l', glow=0.5, cross=True, sill=False):
    parts = [extrude(circle_poly(r, 14), 0.04, P('pane'), b=0).glow(glow).gloss(0.9),
             torus(r, 0.036, P(frame), 14, 5).move(0, 0, 0.02)]
    if cross:
        parts += [box(r * 2, 0.026, 0.03, P(frame), b=0.006, base=False).move(0, 0, 0.03),
                  box(0.026, r * 2, 0.03, P(frame), b=0.006, base=False).move(0, 0, 0.03)]
    if sill:
        parts.append(box(r * 2.5, 0.05, 0.12, P(frame), b=0.015).move(0, -r - 0.07, 0.05))
    return join(parts)


def arch_window(w=0.3, h=0.42, frame='wood_l', glow=0.5, sill=True, bars=True):
    poly = [(x, y - h / 2) for x, y in arch_poly(w, h, 6)]
    r = w / 2
    path = [(-r, -h / 2, 0.02)] + [(r * math.cos(a), h / 2 - r + r * math.sin(a), 0.02) for a in np.linspace(math.pi, 0, 7)] + [(r, -h / 2, 0.02)]
    parts = [extrude(poly, 0.04, P('pane'), b=0).glow(glow).gloss(0.9), tube(path, 0.03, 6, P(frame), round_caps=False)]
    if bars:
        parts += [box(w, 0.022, 0.03, P(frame), b=0, base=False).move(0, -h * 0.04, 0.03),
                  box(0.022, h * 0.94, 0.03, P(frame), b=0, base=False).move(0, 0, 0.03)]
    if sill:
        parts.append(box(w + 0.12, 0.05, 0.12, P(frame), b=0.015).move(0, -h / 2 - 0.05, 0.04))
    return join(parts)


def shutters(w=0.3, h=0.42, color='teal'):
    a = box(w * 0.5, h, 0.03, P(color), b=0.01, base=False).move(-w * 0.78, 0, 0.02)
    b = box(w * 0.5, h, 0.03, P(color), b=0.01, base=False).move(w * 0.78, 0, 0.02)
    return a + b


# --- plants & soft details ---------------------------------------------------
def flower(h=0.35, color='mustard', center='wood_d', petals=6, r=0.09, seed=0):
    rnd = random.Random(seed)
    lean = rnd.uniform(-0.05, 0.05)
    parts = [tube([(0, 0, 0), (lean * 0.4, h * 0.5, 0), (lean, h, 0)], 0.012, 4, P('leaf_d'), round_caps=False)]
    head = [ball(r * 0.42, P(center), 6, 4, sy=0.6)]
    for i in range(petals):
        head.append(lathe([(r * .5, 0), (r * .42, r * .13), (0, r * .17)], 6, P(color), cols=[dark(P(color), .06), light(P(color), .08)], smooth=80).scale(1, 1, 1.25).move(0, -r * .04, r * 0.78).ry(360 / petals * i))
    hd = join(head).rx(rnd.uniform(10, 40)).ry(rnd.uniform(0, 360)).move(lean, h, 0)
    parts.append(hd)
    if h > 0.2:
        parts.append(leaf(h * 0.5, 0.07, P('leaf'), n=3).rx(-25).ry(rnd.uniform(0, 360)).move(lean * 0.3, h * 0.3, 0))
    return join(parts).sway(0, max(h, 0.2), 0.5)


def tuft(h=0.3, n=5, color='leaf', spread=0.1, seed=0, w=0.05):
    """Cluster of tapered blades."""
    rnd = random.Random(seed)
    parts = []
    for i in range(n):
        a = rnd.uniform(0, 2 * math.pi)
        d = rnd.uniform(0, spread)
        hh = h * rnd.uniform(0.65, 1.1)
        b = leaf(hh, w * rnd.uniform(0.8, 1.3), mix(P(color), P('leaf_l'), rnd.random() * 0.5), n=3, bend=rnd.uniform(0.2, 0.9), tip=0.45, vein=0.05)
        b.rx(-rnd.uniform(62, 86)).ry(math.degrees(a)).move(math.sin(a) * d, 0, math.cos(a) * d)
        parts.append(b)
    g = join(parts)
    c0, c1 = dark(P(color), 0.18), None
    g.paint(lambda p, nn, c: c * (0.72 + 0.34 * np.clip(p[:, 1:2] / h, 0, 1)))
    return g.sway(0, h, 1.0)


def bush(r=0.4, color='leaf', seed=0, blobs=5, res=0.13, flowers=None, h=0.9):
    rnd = random.Random(seed)
    cs = [(0, r * 0.62 * h, 0, r * 0.72)]
    for i in range(blobs):
        a = 2 * math.pi * (i + rnd.random() * 0.6) / blobs
        cs.append((math.sin(a) * r * 0.55, r * rnd.uniform(0.35, 0.7) * h, math.cos(a) * r * 0.55, r * rnd.uniform(0.42, 0.58)))

    def f(p):
        d = None
        for x, y, z, rr in cs:
            e = np.linalg.norm(p - np.array([x, y, z]), axis=1) - rr
            d = e if d is None else smin(d, e, r * 0.16)
        d = d + 0.05 * r * np.sin(p[:, 0] * 11 / r * 0.6 + seed) * np.sin(p[:, 1] * 10 / r * 0.6) * np.sin(p[:, 2] * 11 / r * 0.6)
        return smax(d, -p[:, 1] + 0.0, 0.03)

    base = P(color)
    g = sdf(f, (-r * 1.4, -0.06, -r * 1.4), (r * 1.4, r * 1.7, r * 1.4), res * r / 0.4,
            cfn=lambda v: np.clip(mix(dark(base, 0.2), light(base, 0.16), 0)[None] * 0 + dark(base, 0.22) * (1 - np.clip(v[:, 1:2] / (r * 1.25), 0, 1)) + light(base, 0.14) * np.clip(v[:, 1:2] / (r * 1.25), 0, 1), 0, 1))
    g.sway(0, r * 1.4, 0.25)
    parts = [g]
    LP, LC, LN = [], [], []
    pick = rnd.sample(range(len(g)), min(len(g), int(46 * (r / 0.6) + 14)))
    for q in pick:
        o, d = g.P[q].mean(0), g.N[q].mean(0)
        if d[1] < -0.2:
            continue
        up = np.array([rnd.uniform(-.6, .6), 1.0, rnd.uniform(-.6, .6)])
        t = up - d * (up @ d)
        t /= np.linalg.norm(t)
        sd = np.cross(d, t)
        L = r * rnd.uniform(.26, .40)
        a0 = o - d * r * .02
        tip = o + t * L * .75 + d * L * .62
        m1, m2 = o + t * L * .32 + sd * L * .34 + d * L * .22, o + t * L * .32 - sd * L * .34 + d * L * .22
        c = np.clip(mix(base, P('leaf_l'), rnd.uniform(0, .45)) * (.86 + .28 * np.clip(o[1] / (r * 1.2), 0, 1)), 0, 1)
        LP += [(a0, m1, tip), (a0, tip, m2), (a0, tip, m1), (a0, m2, tip)]
        LC += [c, light(c, .08), dark(c, .12), dark(c, .12)]
        LN += [d, d, d, d]
    lv = Geo(np.array(LP), np.repeat(np.array(LN)[:, None, :], 3, 1), np.array(LC))
    parts.append(lv.sway(0, r * 1.4, 0.4))
    if flowers:
        for i in range(9):
            a, e = rnd.uniform(0, 2 * math.pi), rnd.uniform(0.25, 1.25)
            d = np.array([math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)])
            pos = np.array([0, r * 0.5, 0]) + d * r * 0.95
            parts.append(ball(r * 0.12, P(flowers), 6, 4).move(*pos).sway(0, r * 1.4, 0.25))
    return join(parts)


def mushroom(h=0.8, r=0.4, color='red', spots=True, seed=0):
    rnd = random.Random(seed)
    stem = lathe([(r * 0.34, 0), (r * 0.3, h * 0.2), (r * 0.22, h * 0.55), (r * 0.24, h * 0.72)], 12, P('cream'), smooth=70)
    ring = lathe([(r * 0.24, h * 0.52), (r * 0.4, h * 0.46), (r * 0.36, h * 0.5), (r * 0.23, h * 0.58)], 12, P('white'), smooth=60)
    top = h
    cap = lathe([(r * 0.2, h * 0.68), (r * 0.72, h * 0.66), (r * 0.97, h * 0.64), (r, h * 0.69), (r * 0.9, h * 0.82), (r * 0.66, h * 0.94), (r * 0.34, h * 1.0), (0, h * 1.02)],
                18, P(color), cols=[P('paper'), P('paper'), dark(P(color), 0.1), P(color), P(color), light(P(color), 0.06), light(P(color), 0.1)], smooth=62)
    parts = [stem, ring, cap.gloss(0.35)]
    if spots:
        for i in range(8):
            a = 2 * math.pi * (i + rnd.random() * 0.5) / 8
            q = 0.78 if i % 2 else 0.42
            y = h * (0.88 if i % 2 else 0.99)
            parts.append(ball(r * rnd.uniform(0.09, 0.14), P('white'), 6, 3, sy=0.45).rz(-q * 48).move(r * q, y, 0).ry(math.degrees(a)))
    g = join(parts)
    lean = rnd.uniform(-7, 7)
    return g.rz(lean).ry(rnd.uniform(0, 360))


def pebble(r=0.2, color='stone', seed=0, res=None, flat=0.7):
    rnd = random.Random(seed)
    ax = (r * rnd.uniform(0.8, 1.15), r * flat * rnd.uniform(0.85, 1.1), r * rnd.uniform(0.8, 1.1))

    def f(p):
        n = vnoise(p / r * 1.1 + seed * 3.7, seed)
        return sd_ell(p, (0, ax[1] * 0.75, 0), ax) + (n - 0.5) * r * 0.32
    c = P(color)
    g = sdf(f, (-r * 1.5, -r * 0.5, -r * 1.5), (r * 1.5, r * 2.0, r * 1.5), res or r * (0.55 if r < .16 else 0.42),
            cfn=lambda v: (dark(c, 0.14) + (light(c, 0.18) - dark(c, 0.14)) * np.clip(v[:, 1:2] / (r * 1.5), 0, 1)) * (0.94 + 0.12 * vnoise(v * 6 / r * 0.3, 5)[:, None]))
    return g.ry(rnd.uniform(0, 360))


def flowerbox(w=0.5, color='wood', seed=0, blooms=('red', 'mustard', 'pink')):
    rnd = random.Random(seed)
    parts = [box(w, 0.12, 0.14, P(color), b=0.02).move(0, -0.12, 0.08)]
    n = max(3, int(w / 0.1))
    for i in range(n):
        x = -w / 2 + w * (i + 0.5) / n
        parts.append(ball(0.075, P('leaf_d') if i % 2 else P('leaf'), 6, 4, sy=0.8).move(x, 0.02, 0.09))
        parts.append(ball(0.045, P(blooms[i % len(blooms)]), 5, 3, sy=0.8).move(x + rnd.uniform(-0.03, 0.03), 0.075 + rnd.uniform(0, 0.03), 0.12))
    return join(parts)


# --- found objects -----------------------------------------------------------
def matchstick(L=1.0, r=0.03, burnt=False, head='red'):
    """Along +Y."""
    parts = [box(r * 2, L, r * 2, P('wood_l'), b=0),
             ball(r * 1.55, P('char') if burnt else P(head), 6, 4, sy=1.4).move(0, L, 0)]
    return join(parts)


def popsicle(L=1.0, w=0.14, t=0.03, color='wood_l'):
    """Ice-cream stick lying along X on y=0."""
    r = w / 2
    pts = [(L / 2 - r + r * math.cos(a), r * math.sin(a)) for a in np.linspace(-math.pi / 2, math.pi / 2, 6)]
    pts += [(-L / 2 + r + r * math.cos(a), r * math.sin(a)) for a in np.linspace(math.pi / 2, 3 * math.pi / 2, 6)]
    return extrude(pts, t, P(color), b=0.008).rx(-90).move(0, t / 2, 0)


def button(r=0.3, t=0.07, color='teal', holes=4):
    """Sewing button lying flat, thread hole dimples on top."""
    c = P(color)
    g = lathe([(0, 0), (r * 0.9, 0), (r, t * 0.4), (r, t * 0.8), (r * 0.92, t), (r * 0.76, t), (r * 0.7, t * 0.72), (0, t * 0.68)], 20, c,
              cols=[dark(c, 0.1), c, c, light(c, 0.15), light(c, 0.12), dark(c, 0.06), c], smooth=50).gloss(0.6)
    parts = [g]
    for i in range(holes):
        a = math.pi / 4 + i * 2 * math.pi / holes
        parts.append(cyl(r * 0.11, 0.012, dark(c, 0.55), 8, b=0).move(math.cos(a) * r * 0.27, t * 0.68, math.sin(a) * r * 0.27))
    return join(parts)


def spool(r=0.35, h=0.7, thread='red', wound=0.8, wood='wood_l'):
    c, w = P(thread), P(wood)
    t = h * 0.13
    p = [(0, 0), (r, 0), (r, t), (r * 0.62, t * 1.5)]
    cols = [w, w, light(w, 0.1)]
    y0, y1 = t * 1.5, h - t * 1.5
    n = max(5, min(9, int((y1 - y0) / 0.055)))
    rr = r * (0.62 + 0.3 * wound)
    for i in range(n):
        y = y0 + (y1 - y0) * (i + 0.5) / n
        d = (y1 - y0) / n / 2
        p += [(rr * 0.965, y - d), (rr, y)]
        cols += [dark(c, 0.16), light(c, 0.05) if i % 2 else c]
    p += [(rr * 0.965, y1), (r * 0.62, y1), (r, h - t), (r, h), (r * 0.25, h), (r * 0.22, h - 0.03), (0, h - 0.03)]
    cols += [c, w, w, w, light(w, 0.12), dark(w, 0.3), dark(w, 0.4)]
    return lathe(p, 18, w, cols, smooth=38)


def pencil(L=1.4, r=0.09, color='mustard', eraser=True):
    """Along +Y, tip up."""
    c = P(color)
    body = lathe([(r, 0), (r, L)], 6, c, smooth=10)
    tip = lathe([(r, L), (r * 0.36, L + r * 2.3)], 6, P('wood_l'), smooth=30)
    lead = lathe([(r * 0.36, L + r * 2.3), (0, L + r * 3.2)], 6, P('ink'), smooth=40)
    parts = [body, tip, lead]
    if eraser:
        parts += [cyl(r * 1.08, r * 1.3, P('tin'), 10, b=0.008).move(0, -r * 1.2, 0).gloss(0.9), cyl(r, r * 1.2, P('rose'), 10, b=0.03).move(0, -r * 2.2, 0)]
    return join(parts)


def thimble(r=0.3, h=0.42, color='tin'):
    c = P(color)
    g = lathe([(r * 1.08, 0), (r * 1.1, 0.03), (r, 0.06), (r * 0.94, h * 0.5), (r * 0.86, h * 0.85), (r * 0.7, h * 0.97), (0, h)], 18, c,
              cols=[c, light(c, 0.2), c, dark(c, 0.06), c, light(c, 0.1)], smooth=50).gloss(0.95)
    parts = [g]
    for k in range(3):
        for i in range(10):
            a = 2 * math.pi * (i + 0.5 * (k % 2)) / 10
            y = h * (0.45 + 0.16 * k)
            rr = r * (0.95 - 0.045 * k)
            parts.append(ball(0.018, dark(c, 0.35), 4, 2).move(math.sin(a) * rr, y, math.cos(a) * rr))
    return join(parts)


def cork(r=0.16, h=0.3):
    c = hx('#d3a372')
    g = cyl(r, h, c, 12, b=0.02, r2=r * 0.92)
    return g.paint(lambda p, n, q: q * (0.86 + 0.24 * vnoise(p * 22, 2)[:, None]))


def cap_bottle(r=0.3, h=0.12, color='red'):
    c = P(color)
    g = lathe([(r, 0), (r * 0.97, h * 0.5), (r * 0.84, h * 0.92), (0, h)], 28, c, smooth=45,
              wob=lambda a, y: 1.0 + (0.045 if int(round(a / (2 * math.pi) * 28)) % 2 else -0.02) * max(0.0, 1 - y / h * 1.3))
    return g.gloss(0.8)


def crate(s=0.32, h=0.24, fill='mustard', kind='balls', seed=0):
    """Open slatted crate with goods."""
    rnd = random.Random(seed)
    w = P('wood')
    parts = [box(s, 0.03, s, dark(w, 0.1), b=0.005)]
    for y in (0.05, 0.05 + (h - 0.08) * 0.62):
        for z in (-1, 1):
            parts.append(box(s, h * 0.32, 0.025, w, b=0.006).move(0, y, z * s / 2))
            parts.append(box(0.025, h * 0.32, s, light(w, 0.06), b=0.006).move(z * s / 2, y, 0))
    if fill:
        for i in range(6):
            a = i * 2.4
            q = 0 if i == 0 else s * 0.27
            parts.append(ball(s * 0.21, mix(P(fill), P('cream'), rnd.random() * 0.15), 6, 4).move(math.cos(a) * q, h * 0.92 + rnd.uniform(-.02, .03), math.sin(a) * q))
    return join(parts)


def sack(r=0.18, color='paper', fill=None, seed=0, tied=True):
    rnd = random.Random(seed)
    c = P(color)
    g = lathe([(r * 0.8, 0), (r * 1.02, r * 0.35), (r * 1.05, r * 0.95), (r * 0.8, r * 1.55), (r * 0.34, r * 1.8), (r * 0.5, r * 2.15), (0, r * 2.02 if tied else r * 1.8)], 12, c, smooth=70,
              wob=lambda a, y: 1 + 0.05 * math.sin(a * 5 + seed))
    parts = [g, torus(r * 0.36, r * 0.07, P('wood_d'), 10, 5).rx(90).move(0, r * 1.8, 0)]
    if fill:
        parts.append(ball(r * 0.26, P(fill), 8, 5, sz=0.4).move(0, r * 0.85, r * 1.0))
    return join(parts).ry(rnd.uniform(-30, 30))


def barrel(r=0.2, h=0.42, color='wood', band='iron'):
    c = P(color)
    g = lathe([(r * 0.82, 0), (r, h * 0.5), (r * 0.82, h), (r * 0.74, h), (r * 0.74, h * 0.94), (0, h * 0.94)], 14, c, cols=[c, light(c, .06), light(c, 0.15), dark(c, .1), dark(c, 0.05)], smooth=40)
    b = P(band)
    parts = [g] + [torus(r * q, 0.018, b, 14, 5).rx(90).move(0, h * y, 0).gloss(0.6) for y, q in ((0.2, 0.93), (0.8, 0.93))]
    return join(parts)


def lantern(h=0.24, color='mustard', glow=0.9, frame='iron'):
    r = h * 0.32
    parts = [cyl(r * 1.15, h * 0.12, P(frame), 8, b=0), ball(r, P('warm'), 8, 5, sy=1.25).move(0, h * 0.5, 0).glow(glow),
             lathe([(r * 1.2, h * 0.86), (r * 0.5, h * 1.05), (0, h * 1.14)], 8, P(color), smooth=50), torus(r * 0.3, 0.012, P(frame), 6, 3).move(0, h * 1.2, 0)]
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        parts.append(tube([(math.cos(a) * r * 1.05, h * 0.08, math.sin(a) * r * 1.05), (math.cos(a) * r * 1.12, h * 0.5, math.sin(a) * r * 1.12), (math.cos(a) * r * 1.02, h * 0.88, math.sin(a) * r * 1.02)], 0.012, 4, P(frame), round_caps=False))
    return join(parts)


def ladder(h=1.2, w=0.26, color='wood_l', step=0.16):
    parts = [box(0.04, h, 0.04, P(color), b=0.01).move(s * w / 2, 0, 0) for s in (-1, 1)]
    n = int(h / step)
    for i in range(1, n + 1):
        parts.append(box(w, 0.03, 0.035, light(P(color), 0.1), b=0.008).move(0, i * step - 0.04, 0))
    return join(parts)


def fence(L=1.0, h=0.32, n=None, color='wood_l', seed=0):
    """Matchstick fence along X."""
    rnd = random.Random(seed)
    n = n or max(2, int(L / 0.2))
    parts = [box(L, 0.035, 0.03, P(color), b=0.008).move(0, h * y, 0.0) for y in (0.35, 0.72)]
    for i in range(n):
        x = -L / 2 + L * (i + 0.5) / n
        parts.append(matchstick(h * rnd.uniform(0.92, 1.08), 0.024, burnt=rnd.random() < 0.25).rz(rnd.uniform(-4, 4)).move(x, 0, 0.03))
    return join(parts)


def sag_pts(a, b, sag, n=10):
    a, b = np.array(a, float), np.array(b, float)
    return [a + (b - a) * t + np.array([0, -sag * 4 * t * (1 - t), 0]) for t in np.linspace(0, 1, n + 1)]


def banner(a, b, sag=0.18, n=7, colors=('red', 'mustard', 'teal', 'cream'), size=0.13):
    pts = sag_pts(a, b, sag, n * 2)
    parts = [tube(pts, 0.01, 4, P('wood_d'), round_caps=False)]
    d = np.array(b, float) - np.array(a, float)
    yaw = math.degrees(math.atan2(-d[2], d[0]))
    for i in range(n):
        p = pts[2 * i + 1]
        t = extrude([(-size / 2, 0), (0, -size * 1.15), (size / 2, 0)], 0.012, P(colors[i % len(colors)]), b=0).ry(yaw).move(*p)
        t.anim(SWAY, p, 0.5, phase=(i * 0.37) % 1)
        parts.append(t)
    return join(parts)


def laundry(a, b, items=('cream', 'red', 'blue', 'mustard'), sag=0.12, size=0.2):
    n = len(items)
    pts = sag_pts(a, b, sag, n * 2)
    parts = [tube(pts, 0.01, 4, P('white'), round_caps=False)]
    d = np.array(b, float) - np.array(a, float)
    yaw = math.degrees(math.atan2(-d[2], d[0]))
    for i, c in enumerate(items):
        p = pts[2 * i + 1]
        s = size * (0.85 + 0.3 * (i % 2))
        if i % 3 == 2:   # little sweater
            poly = [(-s * .3, -s * 1.1), (s * .3, -s * 1.1), (s * .3, -s * .35), (s * .55, -s * .55), (s * .62, -s * .3), (s * .3, 0), (-s * .3, 0), (-s * .62, -s * .3), (-s * .55, -s * .55), (-s * .3, -s * .35)]
        else:
            poly = [(-s * .42, -s * 1.15), (s * .42, -s * 1.1), (s * .4, 0), (-s * .4, 0)]
        t = extrude(poly, 0.016, P(c), b=0).ry(yaw).move(*p)
        t.anim(SWAY, p, 0.8, phase=(i * 0.29) % 1)
        parts.append(t)
    return join(parts)


def awning(w=1.0, d=0.4, h=0.18, colors=('red', 'cream'), n=6):
    """Striped cloth awning attached at the wall top edge (y=0), sloping to +Z."""
    parts = []
    for i in range(n):
        x0 = -w / 2 + w * i / n
        x1 = x0 + w / n
        xm, c = (x0 + x1) / 2, P(colors[i % 2])
        rad = (x1 - x0) / 2
        V = [(x0, 0, 0), (x1, 0, 0), (x1, -h, d), (x0, -h, d)]
        scal = [(xm - rad * math.cos(t), -h - rad * 1.0 * math.sin(t), d + 0.005) for t in np.linspace(0, math.pi, 6)]
        top = quads(V, [(0, 3, 2, 1)], c)
        under = quads([(x, y - 0.02, z) for x, y, z in V], [(0, 1, 2, 3)], dark(c, 0.2))
        sc = quads([(xm, -h, d + 0.005)] + scal, [(0, k + 1, k + 2) for k in range(5)], light(c, 0.05))
        sb = quads([(xm, -h, d - 0.01)] + [(x, y, d - 0.01) for x, y, _ in scal], [(0, k + 2, k + 1) for k in range(5)], dark(c, 0.15))
        parts += [top, under, sc, sb]
    return join(parts)


def hang_sign(w=0.36, h=0.26, board='wood_l', icon=None, arm=0.3):
    """Bracket sticking out along +X from a wall at x=0 with a swinging board."""
    rod = tube([(0, 0, 0), (arm + w / 2, 0.02, 0)], 0.014, 5, P('iron'))
    piv = (arm, 0.0, 0)
    b = extrude(round_rect(w, h, 0.05), 0.045, P(board), b=0.012).move(arm, -h / 2 - 0.07, 0)
    parts = [b, tube([(arm - w * .3, 0, 0), (arm - w * .3, -.08, 0)], .007, 4, P('iron')), tube([(arm + w * .3, 0, 0), (arm + w * .3, -.08, 0)], .007, 4, P('iron'))]
    if icon is not None:
        parts.append(icon.c().move(arm, -h / 2 - 0.07, 0.03))
        parts.append(icon.c().ry(180).move(arm, -h / 2 - 0.07, -0.03))
    return rod + join(parts).anim(SWAY, piv, 0.7, 0.2)


def puffs(x, y, z, n=4, size=0.16, color='#fff8ec', speed=1.0):
    """Looping cartoon smoke; the shader lifts and scales each ball around its chimney."""
    return join([ball(size, P(color), 7, 5).move(x, y, z).anim(SMOKE, (x, y, z), size * 6 * speed, i / n).noao() for i in range(n)])


def stairs(n=3, w=0.6, rise=0.12, run=0.18, color='stone'):
    """Steps descending towards +Z, top edge at z=0 / y=n*rise."""
    return join([box(w + 0.05 * i, rise * (n - i), run * 1.05, P(color), b=0.02).move(0, 0, run * (i + 0.5)) for i in range(n)])


def acorn_cap(r=1.0, h=0.7, color='#8d6238', rows=5, per=15, seed=0):
    """Scaled acorn cap dome sitting on y=0."""
    rnd = random.Random(seed)
    c = hx(color)
    parts = [dome(r * 0.985, h * 0.96, dark(c, 0.18), 20, 6, rim=r * 0.2)]
    rim = torus(r * 0.97, r * 0.085, light(c, 0.04), 20, 6).rx(90).move(0, r * 0.03, 0)
    parts.append(rim)
    for i in range(rows):
        t = (i + 0.55) / (rows + 0.2)
        e = t * math.pi / 2
        rr, y = r * math.cos(e), h * math.sin(e)
        n = max(5, int(per * (0.35 + 0.65 * math.cos(e))))
        s = 2 * math.pi * rr / n
        slope = math.degrees(math.atan2(h * math.cos(e), r * math.sin(e) + 1e-6))
        for j in range(n):
            q = mix(c, light(c, 0.3), rnd.random() * 0.5)
            sc = quads([(0, s * .17, 0)] + [(math.sin(k * math.pi / 3) * s * .60, 0, math.cos(k * math.pi / 3) * s * .63) for k in range(6)], [(0, 1 + k, 1 + (k + 1) % 6) for k in range(6)], q, smooth=80)
            sc.paint(lambda p, n, cc: np.where(p[:, 1:2] > s * .1, light(q, .10), dark(q, .10)))
            sc.rx(slope).move(0, y + 0.005, rr).ry(360 * (j + 0.5 * (i % 2)) / n)
            parts.append(sc)
    return join(parts)


def bee(s=0.07, seed=0):
    b = ball(s, P('mustard'), 8, 5, sz=1.35)
    b.paint(lambda p, n, c: np.where((np.sin(p[:, 2:3] / s * 4.2) > 0.25), hx('#4a3330'), c))
    w = ball(s * 0.62, '#eef6f4', 6, 4, sy=0.18, sz=0.7)
    return b + w.c().rz(24).move(s * 0.7, s * 0.95, 0) + w.rz(-24).move(-s * 0.7, s * 0.95, 0)


def kite(L=.2, W=.16, color='leaf', bend=.3):
    """Cheapest leaf: a folded kite lying along +Z, visible from both sides."""
    c = P(color)
    V = [(0, 0, 0), (W / 2, L * .10, L * .55), (0, L * bend * .55, L), (-W / 2, L * .10, L * .55), (0, L * .02, L * .5)]
    F = [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)]
    a = quads(V, F, c, smooth=20)
    if a.N[:, :, 1].mean() < 0:
        a = quads(V, [tuple(reversed(f)) for f in F], c, smooth=20)
    b = Geo(a.P[:, ::-1] - np.array([0, .004, 0]), -a.N[:, ::-1], a.C[:, ::-1] * .82)
    return a + b


def flame(h=.3, r=.08, color='orange', ph=0.0, at=(0, 0, 0), amp=1.2):
    """Teardrop flame that flickers and glows at night."""
    c = P(color)
    g = lathe([(r * .45, 0), (r, h * .26), (r * .72, h * .55), (r * .22, h * .84), (0, h)], 7, c, cols=[light(c, .3), light(c, .15), c, dark(c, .05)], smooth=80)
    return g.move(*at).glow(.03).anim(FLAME, at, amp, ph)
