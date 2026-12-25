"""Raw material sites: field, twig hut, pebble quarry, fluff farm, strawberry patch, clay pit, glass dig, apiary, cocoa grove."""
from hc.kit import *
import numpy as np
from hc.registry import model
from .homes import chimney, greens
from .civic import umbrella, gear, flag


def soil_bed(w, d, h=.10, color='soil'):
    g = extrude(round_rect(w, d, .12), h, P(color), b=.03).rx(-90).move(0, h / 2, 0)
    return g.paint(lambda p, n, q: q * (.86 + .24 * vnoise(p * 7, 3)[:, None]))


def frame(w, d, h=.12, color='wood_l'):
    return join([box(w, h, .06, P(color), b=0).move(0, 0, s * d / 2) for s in (-1, 1)] + [box(.06, h, d, light(P(color), .06), b=0).move(s * w / 2, 0, 0) for s in (-1, 1)])


def wheat(h=.62, seed=0):
    rnd = random.Random(seed)
    parts = []
    for i in range(4):
        a, d = rnd.uniform(0, 6.28), rnd.uniform(.02, .07)
        lx, lz = math.sin(a) * .12, math.cos(a) * .12
        hh = h * rnd.uniform(.85, 1.1)
        x, z = math.sin(a) * d, math.cos(a) * d
        parts.append(quads([(x - .012, 0, z), (x + .012, 0, z), (x + lx * .6, hh * .72, z + lz * .6)], [(0, 1, 2), (2, 1, 0)], P('mustard')))
        parts.append(ball(.05, mix(P('straw'), P('mustard'), rnd.random()), 5, 4, sy=2.5).rx(lz * 90).rz(-lx * 90).move(x + lx, hh * .88, z + lz))
    return join(parts).sway(0, h, 1.3)


@model('field', 'raw')
def field():
    out = []
    for t in (1, 2, 3):
        parts = []
        n = (3, 4, 4)[t - 1]
        for r in range(n):
            x = -1.0 + r * 2.0 / (n - 1) * (.78 if t < 2 else .86) + (0.0 if t < 2 else -.02)
            parts.append(soil_bed(.44, 2.3, .11).move(x, 0, -.10))
            for k in range(6):
                parts.append(wheat(.60 + .06 * t, r * 10 + k).move(x, .08, -1.05 + k * .38))
        parts += [fence(1.1, .30, 5, seed=1).move(-.78, 0, 1.26), sack(.18, 'paper', 'mustard', 1).move(1.12, 0, 1.12), crate(.3, .19, 'mustard', seed=2).move(.72, 0, 1.22), greens(51, [(-1.3, 1.1, 'f'), (1.32, .5, 't')])]
        if t < 3:
            sc = tube([(0, 0, 0), (0, .95, 0)], .035, 5, P('wood')) + tube([(-.32, .66, 0), (.32, .66, 0)], .03, 5, P('wood')) + ball(.14, P('straw'), 8, 6).move(0, 1.0, 0) + lathe([(.24, 0), (.15, .03), (.10, .16), (0, .19)], 10, P('red'), smooth=40).move(0, 1.08, 0) + box(.34, .30, .10, P('blue'), b=.03).move(0, .44, 0)
            parts.append(sc.ry(20).move(1.18, 0, -.95))
        if t >= 2:
            sp = matchstick(.72, .03, head='teal') + torus(.13, .02, P('copper'), 10, 4).rx(90).move(0, .74, 0) + join([ball(.022, P('sky'), 5, 3).move(.18, .80, 0).anim(ORBIT, (0, .80, 0), .24, q) for q in (.1, .35, .6, .85)])
            parts += [sp.move(-1.30, 0, -.2), fence(1.1, .30, 5, seed=2).move(.40, 0, 1.26)]
        if t >= 3:
            brn = lathe([(.42, 0), (.52, .06), (.56, .36), (.54, .66)], 16, '#e2b06e', smooth=60).gloss(.2) + acorn_cap(.64, .46, '#8b5f3a', 3, 12, 7).move(0, .62, 0) + door(.32, .52, 'red', step=False).move(0, .02, .54) + window(.09, glow=.4, cross=False).move(0, .66, .52)
            parts += [brn.ry(-28).move(1.02, 0, -1.0), banner((-1.3, .74, -.2), (.6, .92, -1.0), .16, 7)]
        out.append(join(parts))
    return out


def log(L=.8, r=.05, seed=0):
    rnd = random.Random(seed)
    c = mix(P('bark'), P('wood'), rnd.random() * .5)
    g = tube([(-L / 2, 0, 0), (0, rnd.uniform(-.02, .02), rnd.uniform(-.02, .02)), (L / 2, 0, 0)], r, 6, c, round_caps=False)
    for s in (-1, 1):
        g += extrude(circle_poly(r * .92, 6), .012, P('wood_l'), b=0).ry(90).move(s * L / 2, 0, 0)
    return g


def log_pile(rows=3, L=.8, r=.06):
    parts = []
    for j in range(rows):
        for i in range(rows - j):
            parts.append(log(L, r, j * 7 + i).move(0, r + j * r * 1.75, (i - (rows - j - 1) / 2) * r * 2.05))
    return join(parts)


@model('twig_hut', 'raw')
def twig_hut():
    out = []
    for t in (1, 2, 3):
        parts = []
        for s in (-1, 1):
            for i in range(6):
                z = -.52 + i * .22
                parts.append(tube([(s * .62, 0, z), (s * .30, .62, z), (s * -.06, 1.22, z + .02)], .055, 5, mix(P('bark'), P('wood'), (i % 3) * .3), round_caps=False))
        for s in (-1, 1):
            for j, (y, x) in enumerate(((.42, .44), (.72, .28), (1.0, .12))):
                parts.append(leaf(1.30, .62, P(('leaf', 'moss', 'leaf_d')[j]), fold=.12, bend=.25, n=5).rx(0).rz(s * -62).move(s * x * 1.06, y + .05, -.70))
        parts += [tube([(0, 1.24, -.70), (0, 1.26, .78)], .06, 6, P('bark')), extrude([(-.40, 0), (.40, 0), (.02, .82), (-.02, .82)], .05, P('wood_d'), b=0).move(0, .02, -.46)]
        parts += [door(.34, .58, 'moss', 'wood_d', step=False).move(0, .02, .52), log_pile(3, .72, .075).ry(90).move(.80, 0, .10)]
        sh = join([tube([(s * .16, 0, z), (s * -.12, .34, z)], .028, 5, P('wood'), round_caps=False) for s in (-1, 1) for z in (-.16, .16)]) + tube([(0, .24, -.18), (0, .24, .18)], .02, 4, P('wood')) + log(.72, .06, 5).ry(90).rz(0).move(0, .32, 0)
        parts += [sh.ry(70).move(-.66, 0, .62), greens(53, [(.62, .78, 'm'), (-.85, -.3, 't'), (.3, .85, 't')])]
        if t >= 2:
            rk = join([matchstick(.78, .03, burnt=True).move(x, 0, 0) for x in (-.42, .42)]) + box(.9, .035, .22, P('wood_l'), b=0).move(0, .34, 0) + join([log(.8, .045, k).move(0, .41 + .08 * (k // 2), -.05 + .10 * (k % 2)) for k in range(4)]) + join([log(.8, .05, k + 9).move(0, .06 + .09 * (k // 2), -.06 + .12 * (k % 2)) for k in range(4)])
            parts += [rk.ry(90).move(-.82, 0, -.34), lantern(.18).move(.20, .70, .60), mushroom(.34, .20, 'orange', False, 3).move(.84, 0, -.62)]
        if t >= 3:
            pl = join([popsicle(.98, .20, .04, 'wood_l').ry(90).move(-.4 + i * .2, 0, 0) for i in range(5)])
            tw = join([matchstick(1.62, .035, head='red').move(x, 0, z) for x in (-.42, .42) for z in (-.40, .40)])
            parts += [pl.move(0, 1.42, -.12), (tw.move(0, 0, -.12)), fence(.9, .24, 4).move(0, 1.46, .30), umbrella(.70, 1.72, ('leaf', 'moss', 'leaf_l'), 8, pole=False).move(0, .14, -.12), log_pile(2, .6, .06).move(.05, 1.48, -.30), ladder(1.42, .22).rx(-8).move(.52, .02, .62)]
        out.append(join(parts))
    return out


def stone_pile(r, n, seed, colors=('stone', 'stone_d', 'tin')):
    rnd = random.Random(seed)
    parts = []
    for i in range(n):
        a = i * 2.4
        d = r * math.sqrt(i / n)
        s = r * .36 * rnd.uniform(.75, 1.15)
        parts.append(pebble(s, colors[i % len(colors)], seed + i, res=s * .62).move(math.cos(a) * d, max(0, (1 - d / r)) * r * .75, math.sin(a) * d))
    return join(parts)


def crane(h=1.5, arm=1.0, load=None, color='mustard'):
    """Pencil mast with a ruler jib and a hoisted load along +Z."""
    g = pencil(h, .075, color, False) + box(.10, .06, arm * 1.35, P('wood_l'), b=0).move(0, h * .92, arm * .42) + tube([(0, h * 1.12, 0), (0, h * .98, arm * .95)], .010, 3, P('cream')) + spool(.12, .16, 'red').rz(90).move(.08, h * .45, 0)
    y = h * .92
    if load is not None:
        g += (tube([(0, y, arm), (0, y - .46, arm)], .010, 3, P('cream')) + torus(.055, .015, P('iron'), 8, 4).move(0, y - .48, arm) + load.move(0, y - .84, arm)).anim(BOB, amp=.20)
    return g


@model('quarry', 'raw')
def quarry():
    out = []
    for t in (1, 2, 3):
        parts = [cyl(1.36, .04, P('sand'), 18, b=.01), stone_pile(.82, 9, 3).move(-.42, .02, -.52), stone_pile(.42, 5, 13).move(.92, .02, .72)]
        bk = thimble(.17, .24, 'tin').rx(180).move(0, .30, 0) + pebble(.10, 'stone', 5).move(0, .22, 0)
        parts += [crane(1.55, .92, bk).ry(28).move(.50, .02, -.72), crate(.36, .22, 'stone', seed=1).move(-.72, .02, .88), greens(57, [(1.25, -.3, 't'), (-1.3, .3, 'f')])]
        pk = tube([(0, 0, 0), (0, .5, 0)], .022, 5, P('wood')) + tube([(-.17, .44, 0), (0, .52, 0), (.17, .44, 0)], .024, 4, P('iron'))
        parts.append(pk.rz(18).move(-.18, .02, .36))
        if t >= 2:
            for s in (-1, 1):
                parts.append(tube([(-.95 + 0, .06, .30 + s * .13), (.75, .06, .30 + s * .13)], .018, 4, P('tin_d'), round_caps=False))
            for i in range(7):
                parts.append(matchstick(.36, .024, burnt=i % 3 == 0).rx(90).move(-.9 + i * .27, .035, .12))
            ct = box(.46, .22, .32, P('blue'), b=.02).move(0, .12, 0) + box(.38, .02, .25, P('char'), b=0).move(0, .33, 0) + stone_pile(.15, 4, 23).move(0, .30, 0) + join([button(.075, .03, 'red', 2).rx(90).move(x, .10, z) for x in (-.14, .14) for z in (-.18, .15)])
            parts += [ct.move(.30, .04, .30), box(.62, .56, .5, P('wood_l'), b=.02).move(-1.02, .02, -.0).move(.02, 0, .0) + lathe([(.52, 0), (.46, .05), (.10, .26), (0, .28)], 4, P('teal'), smooth=10).ry(45).move(-1.0, .57, 0) + window(.09, glow=.4).move(-1.0, .34, .255), lantern(.18).move(-.68, .40, .24)]
        if t >= 3:
            b2 = thimble(.15, .22, 'brass').rx(180).move(0, .28, 0) + pebble(.09, 'stone', 8).move(0, .20, 0)
            parts += [crane(1.95, 1.05, b2, 'red').ry(-62).move(.92, .02, -.92), gear(.26, 10, .07, 'brass').move(.92, .92, -.80).anim(SPIN_Z, (.92, .92, -.80), 1.8), gear(.18, 8, .07, 'copper').move(.60, 1.06, -.80).anim(SPIN_Z, (.60, 1.06, -.80), -2.6)]
            parts.append(flag(.5, 'red').move(.92, 1.95, -.92))
        out.append(join(parts))
    return out


def fluff_head(r=.34, seed=0, n=40):
    """Dandelion clock: star-shaped parachutes around a seed ball."""
    sh = [ball(r * .23, P('wood'), 7, 5)]
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        q = math.sqrt(1 - y * y)
        t = i * 2.39996 + seed
        d = np.array([math.cos(t) * q, y, math.sin(t) * q])
        c = d * r
        if i % 2:
            sh.append(tube([d * r * .2, c], r * .013, 3, P('cream'), round_caps=False))
        u = np.cross(d, (0.3, 1, 0.2)); u /= np.linalg.norm(u)
        w = np.cross(d, u)
        V = [c] + [c + (u * math.cos(b) + w * math.sin(b)) * r * (.36 if j % 2 == 0 else .10) + d * r * (.16 if j % 2 == 0 else 0) for j, b in enumerate(np.linspace(0, 2 * math.pi, 11)[:-1])]
        f = quads(V, [(0, 1 + j, 1 + (j + 1) % 10) for j in range(10)], '#fffaf0' if i % 3 else '#f1e6d2')
        f.N[:] = d
        sh.append(f)
    return join(sh).noao()


@model('fluff_farm', 'raw')
def fluff_farm():
    out = []
    for t in (1, 2, 3):
        parts = [soil_bed(2.6, 1.9, .07).move(0, 0, -.32)]
        spots = [(-.82, -.60, 1.30, .40), (.10, -.86, 1.55, .44), (.92, -.42, 1.20, .38)] + ([(-.30, .12, .98, .34)] if t >= 2 else []) + ([(.60, .22, 1.05, .34)] if t >= 3 else [])
        for i, (x, z, h, r) in enumerate(spots):
            st = tube([(0, 0, 0), (.03, h * .5, 0), (0, h, 0)], .045, 6, P('leaf_l'), round_caps=False) + fluff_head(r, i, 34).move(0, h, 0)
            for k in range(5):
                st += leaf(.46, .16, P('leaf'), fold=.2, bend=.5, n=3).rx(-14).ry(k * 72 + i * 20)
            parts.append(st.sway(0, 1.7, .6).move(x, .05, z))
        for i in range(6):
            parts.append(quads([(0, -.05, 0), (.05, .03, 0), (-.05, .03, .02), (0, .03, -.05)], [(0, 1, 2), (0, 2, 3), (0, 3, 1), (1, 3, 2)], P('white')).move(0, 1.35, -.5).anim(ORBIT, (0, 1.35, -.5), 1.0 + .1 * i, i / 6))
        bas = lathe([(.17, 0), (.23, .10), (.25, .22)], 12, P('straw'), smooth=40) + torus(.25, .022, P('wood'), 12, 4).rx(90).move(0, .22, 0) + join([ball(.10, P('white'), 6, 4).move(math.cos(a) * .10, .25, math.sin(a) * .10) for a in (0, 2.1, 4.2)])
        parts += [bas.move(-.92, 0, .98), bas.c().scale(.85).move(-.42, 0, 1.12), ladder(1.0, .22).rx(-14).move(.10, .02, -.42), greens(59, [(1.25, .92, 'f'), (-1.32, .4, 't')])]
        net = tube([(0, 0, 0), (0, .72, 0)], .022, 5, P('wood')) + torus(.16, .02, P('wood_l'), 12, 4).move(0, .88, 0) + lathe([(.15, 0), (.09, .14), (0, .20)], 8, P('white'), smooth=60).rx(-90).move(0, .88, 0)
        parts.append(net.rz(-16).move(.95, 0, .92))
        if t >= 2:
            parts += [spool(.22, .40, 'white', .9).move(.42, 0, 1.12), umbrella(.62, 1.02, ('sky', 'white'), 8).move(-1.02, 0, .30) if t < 3 else umbrella(.62, 1.02, ('sky', 'white'), 8).move(-1.12, 0, .36), lantern(.18).move(1.18, .02, .55)]
        if t >= 3:
            pw = matchstick(1.75, .04, head='red') + join([(quads([(0, 0, 0), (.30, .06, .02), (.36, .30, 0), (.05, .26, .05)], [(0, 1, 2, 3), (3, 2, 1, 0)], P(('red', 'mustard', 'teal', 'sky')[k]))).rz(k * 90).move(0, 1.72, .08) for k in range(4)]).anim(SPIN_Z, (0, 1.72, .08), 3.0) + ball(.05, P('gold'), 6, 4).move(0, 1.72, .12)
            parts += [pw.move(-1.18, 0, -.86), box(.62, .52, .56, P('sky'), b=.03).move(1.10, 0, -1.05) + lathe([(.50, 0), (.44, .05), (.08, .30), (0, .31)], 4, P('white'), smooth=10).ry(45).move(1.10, .50, -1.05) + door(.24, .38, 'white', step=False).move(1.10, 0, -.76)]
        out.append(join(parts))
    return out


def strawberry(s=.16):
    big = s > .2
    b = lathe([(0, -1.05 * s), (.45 * s, -.70 * s), (.86 * s, 0), (.80 * s, .34 * s), (.35 * s, .58 * s), (0, .56 * s)], 14 if big else 7, P('red'), smooth=70).gloss(.6)
    if big:
        b += join([ball(s * .06, P('straw'), 5, 3).move(math.sin(k * 2.4) * s * q, y * s, math.cos(k * 2.4) * s * q) for k, (q, y) in enumerate([(.62, -.42), (.90, .0), (.74, -.25)] * 6)])
    b += join([kite(s * .8, s * .5, 'leaf_d', .5).ry(k * 72).move(0, s * .56, 0) for k in range(5)])
    return b


def berry_plant(seed=0, n=3):
    rnd = random.Random(seed)
    parts = []
    for k in range(6):
        a = k * 60 + rnd.uniform(-12, 12)
        for q in (-40, 0, 40):
            parts.append(kite(.24, .20, 'leaf' if (k + q) % 3 else 'leaf_d', .5).rx(-6).ry(q).move(0, .30 + .05 * (k % 2), .13).ry(a))
        parts.append(quads([(-.012, 0, .02), (.012, 0, .02), (0, .30, .14)], [(0, 1, 2), (2, 1, 0)], P('leaf_d')).ry(a))
    g = join(parts).sway(0, .4, .5)
    for k in range(n):
        a = rnd.uniform(0, 6.28) + k * 2.1
        g += strawberry(.115).move(math.sin(a) * .26, .125, math.cos(a) * .26)
    return g


@model('berry_patch', 'raw')
def berry_patch():
    out = []
    for t in (1, 2, 3):
        parts = []
        for r, x in enumerate((-.86, .02, .90)):
            parts += [soil_bed(.66, 2.05, .16).move(x, 0, -.28), frame(.70, 2.10, .17).move(x, 0, -.28)]
            for k in range(3):
                parts.append(berry_plant(r * 7 + k, 2 if t < 2 else 3).move(x, .14, -.95 + k * .66))
        can = lathe([(.16, 0), (.17, .06), (.15, .26), (.10, .30)], 12, P('teal'), smooth=50).gloss(.6) + tube([(.14, .08, 0), (.30, .22, 0), (.34, .30, 0)], [.035, .025, .04], 6, P('teal'), round_caps=False) + torus(.11, .018, P('teal'), 10, 4).move(-.15, .20, 0)
        parts += [can.ry(-30).move(.50, 0, 1.06), crate(.34, .21, 'red', seed=3).move(-.42, 0, 1.12), greens(61, [(-1.25, 1.05, 'f'), (1.28, 1.1, 't')])]
        if t >= 2:
            ar = [tube([(s * .52, 0, 0), (s * .50, .82, 0), (s * .30, 1.12, 0), (0, 1.22, 0)], .032, 5, P('white')) for s in (-1, 1)] + [tube([(s * .52, 0, .30), (s * .50, .82, .30), (s * .30, 1.12, .30), (0, 1.22, .30)], .032, 5, P('white')) for s in (-1, 1)]
            for y, x in ((.35, .51), (.75, .50), (1.10, .32)):
                ar += [tube([(s * x, y, 0), (s * x, y, .30)], .02, 4, P('white'), round_caps=False) for s in (-1, 1)]
            for k in range(9):
                a = math.pi * k / 8
                ar.append(kite(.24, .20, 'leaf', .4).rx(-20).ry(k * 70).move(math.cos(a) * .53, .25 + math.sin(a) * .98, .16))
                if k % 2:
                    ar.append(strawberry(.10).move(math.cos(a) * .56, .14 + math.sin(a) * .98, .30))
            parts += [join(ar).move(.02, 0, .86), lantern(.18).move(-.82, 0, .98)]
        if t >= 3:
            egg = box(.78, .10, .52, '#b9b2a6', b=.02) + join([lathe([(.11, 0), (.13, .10), (.10, .10), (0, .06)], 8, '#cfc8ba', cols=['#cfc8ba', '#ded7c8', P('soil')], smooth=30).move(x, .08, z) + kite(.16, .11, 'leaf_l', .6).rx(-50).ry(x * 300).move(x, .14, z) for x in (-.24, 0, .24) for z in (-.12, .12)])
            stand = join([matchstick(.42, .025, burnt=True).move(x, 0, z) for x in (-.32, .32) for z in (-.18, .18)])
            hs = strawberry(.62).move(0, .66, 0) + door(.26, .42, 'cream', step=False).move(0, .05, .50) + window(.08, glow=.5, cross=False).move(0, .76, .545) + cyl(.42, .06, P('stone'), 12, b=.01)
            parts += [(stand + egg.move(0, .42, 0)).ry(12).move(1.10, 0, 1.02), hs.ry(-20).move(-1.02, 0, -1.02), umbrella(.6, 1.15, ('red', 'cream'), 8).move(1.22, 0, -1.10)]
        out.append(join(parts))
    return out


@model('clay_pit', 'raw')
def clay_pit():
    out = []
    clay = '#c06f4c'
    for t in (1, 2, 3):
        pit = lathe([(1.10, .0), (1.05, .13), (.92, .16), (.74, .05), (.50, .03), (0, .03)], 22, clay, cols=[P('soil'), light(P('soil'), .1), clay, dark(clay, .1), dark(clay, .16)], smooth=40, wob=lambda a, y: 1 + .06 * math.sin(a * 3 + 1) + .03 * math.sin(a * 7)).scale(1.08, 1, .92)
        parts = [pit.move(-.10, 0, -.36), lathe([(.52, 0), (.44, .03), (0, .035)], 16, '#8fb6b8', smooth=60, wob=lambda a, y: 1 + .12 * math.sin(a * 3)).gloss(1).move(-.34, .05, -.30)]

        def heap(p):
            n = vnoise(p * 2.6, 2)
            return smax(smin(sd_ell(p, (0, .05, 0), (.62, .72, .55)), sd_ell(p, (.42, .0, .2), (.42, .40, .40)), .15) + (n - .5) * .14, -p[:, 1], .02)
        parts.append(sdf(heap, (-.9, -.05, -.8), (1.1, 1.0, .9), .14, clay).paint(lambda p, n, q: q * (.84 + .3 * np.clip(p[:, 1:2], 0, 1))).move(.42, .03, -.80))
        spn = tube([(0, 0, -.62), (0, .06, .1), (0, 0, .62)], .045, 6, P('tin'), flat=.5) + ball(.19, P('tin'), 12, 5, sy=.35, sz=1.3).move(0, -.02, .80) + ball(.13, clay, 8, 5, sy=.6).move(0, .06, .80)
        parts += [join([matchstick(1.05, .04).rz(s * 10).move(s * .20, 0, .0) for s in (-1, 1)]).move(-.72, 0, .42), spn.gloss(.8).move(-.72, .98, .42).ry(0).anim(ROCK_X, (-.72, .98, .42), .28)]
        br = join([box(.24, .13, .15, mix(clay, P('terra'), (k % 3) * .3), b=.015).move(x, y, z) for k, (x, y, z) in enumerate(((-.13, 0, 0), (.13, 0, 0), (-.13, 0, .17), (.13, 0, .17), (0, .13, .08), (.02, .26, .08)))])
        parts += [br.ry(20).move(.92, 0, .82), sack(.17, 'paper', None, 2).move(.38, 0, 1.12), greens(67, [(-1.28, -.3, 't'), (1.3, .1, 'f')])]
        if t >= 2:
            belt = box(1.25, .05, .30, P('char'), b=0) + join([spool(.10, .34, 'mustard').rx(90).move(x, -.05, -.17) for x in (-.55, 0, .55)]) + join([ball(.10, clay, 7, 4, sy=.7).move(x, .10, 0) for x in (-.4, .05, .42)])
            parts += [belt.rz(-10).move(.50, .34, .30), matchstick(.42, .03).move(-.02, 0, .30), lantern(.18).move(-1.12, 0, .92), barrel(.16, .32, 'teal').move(-.30, 0, 1.12)]
        if t >= 3:
            hut = lathe([(.40, 0), (.44, .10), (.48, .62), (.50, .70), (.44, .70)], 14, P('terra'), smooth=40) + lathe([(.58, 0), (.46, .10), (.14, .34), (0, .37)], 12, P('straw'), smooth=30).move(0, .68, 0) + door(.28, .46, 'teal', step=False).move(0, .02, .46) + window(.09, glow=.6, cross=False).move(0, .44, .47).ry(60)
            parts += [hut.ry(-20).move(-1.0, 0, -1.02), crane(1.45, .85, box(.26, .16, .18, clay, b=.02), 'teal').ry(200).move(1.12, 0, .22)]
        out.append(join(parts))
    return out


def shard(h=.6, r=.18, color='mint', n=5, seed=0):
    rnd = random.Random(seed)
    c = P(color)
    pts = [(math.cos(2 * math.pi * i / n) * r * rnd.uniform(.7, 1.15), math.sin(2 * math.pi * i / n) * r * rnd.uniform(.7, 1.15)) for i in range(n)]
    V = [(x, 0, z) for x, z in pts] + [(x * .82 + .02, h * rnd.uniform(.55, .82), z * .82) for x, z in pts] + [(r * .15, h, 0)]
    F = [((i + 1) % n, i, n + i, n + (i + 1) % n) for i in range(n)] + [(n + (i + 1) % n, n + i, 2 * n) for i in range(n)]
    g = quads(V, F, c, smooth=5).gloss(1)
    return g.paint(lambda p, nn, q: np.clip(q * (.78 + .5 * np.clip(p[:, 1:2] / h, 0, 1)) + .10 * np.clip(nn[:, 1:2], 0, 1), 0, 1))


@model('glass_dig', 'raw')
def glass_dig():
    out = []
    for t in (1, 2, 3):
        parts = [cyl(1.36, .04, P('sand'), 18, b=.01)]
        for i, (x, z, h, r, c) in enumerate(((-.52, -.78, 1.20, .30, 'mint'), (-.10, -.92, .82, .24, 'sky'), (-.90, -.48, .70, .22, 'mustard'), (.36, -.72, .52, .18, 'rose'), (-.60, -.30, .40, .15, 'lav'))):
            parts.append(shard(h, r, c, 5, i).rz(((i * 37) % 30) - 14).rx(((i * 23) % 20) - 8).move(x, 0, z))
        tn = [quads([(s * .62, 0, -.42), (s * .62, 0, .42), (0, .74, .46), (0, .74, -.46)], [(0, 3, 2, 1) if s > 0 else (0, 1, 2, 3), (1, 2, 3, 0) if s > 0 else (3, 2, 1, 0)], P('red' if s > 0 else 'cream')) for s in (-1, 1)]
        tent = join(tn) + tube([(0, 0, .44), (0, .84, .44)], .024, 5, P('wood')) + tube([(0, 0, -.44), (0, .84, -.44)], .024, 5, P('wood')) + tube([(0, .74, -.46), (0, .74, .46)], .02, 4, P('wood')) + extrude([(-.50, 0), (.50, 0), (0, .62)], .02, P('char'), b=0).move(0, .01, -.30)
        parts += [tent.ry(-18).move(.86, 0, .22), crate(.36, .22, 'mint', seed=2).move(-.30, 0, .72), greens(71, [(-1.28, .4, 't'), (1.2, -.8, 'f')])]
        pk = tube([(0, 0, 0), (0, .52, 0)], .022, 5, P('wood')) + tube([(-.18, .46, 0), (0, .54, 0), (.18, .46, 0)], .024, 4, P('iron'))
        parts += [pk.rz(-20).move(-.08, 0, -.18), pebble(.18, 'stone', 4).move(-1.05, 0, .15), sack(.15, 'straw', 'sky', 4).move(.28, 0, 1.12)]
        if t >= 2:
            tb = box(.92, .05, .46, P('wood_l'), b=.01).move(0, .40, 0) + join([matchstick(.40, .025, burnt=True).move(x, 0, z) for x in (-.4, .4) for z in (-.17, .17)]) + join([shard(.14, .07, c, 4, k).move(-.3 + k * .15, .45, .05) for k, c in enumerate(('rose', 'mint', 'mustard', 'sky'))])
            mg = torus(.15, .025, P('brass'), 14, 5).gloss(1) + extrude(circle_poly(.14, 12), .015, P('glass'), b=0).gloss(1) + tube([(0, -.16, 0), (0, -.38, 0)], .025, 5, P('wood_d'))
            parts += [(tb + mg.rx(-30).move(.32, .84, 0)).ry(12).move(-.82, 0, 1.02).move(0, 0, .02), lantern(.2).move(.36, 0, .62), shard(.95, .22, 'teal', 5, 9).rz(-8).move(.10, 0, -1.12)]
        if t >= 3:
            fr = join([tube([(s * .42, 0, 0), (0, 1.62, 0)], .045, 5, P('wood'), round_caps=False) for s in (-1, 1)] + [tube([(s * .42, 0, .5), (0, 1.62, .5)], .045, 5, P('wood'), round_caps=False) for s in (-1, 1)]) + tube([(0, 1.60, -.06), (0, 1.60, .56)], .04, 5, P('wood_d'))
            wl = torus(.24, .035, P('red'), 16, 5) + join([box(.03, .46, .03, P('cream'), b=0, base=False).rz(k * 45) for k in range(4)])
            bk = thimble(.14, .2, 'brass').rx(180).move(0, .26, 0) + shard(.18, .06, 'mint', 4, 2).move(0, .16, 0)
            parts += [(fr + wl.move(0, 1.60, .25).anim(SPIN_Z, (0, 1.60, .25), 1.6) + (tube([(.22, 1.55, .25), (.22, .72, .25)], .010, 3, P('cream')) + bk.move(.22, .46, .25)).anim(BOB, amp=.18)).ry(24).move(.72, 0, -1.05)]
            parts.append(banner((.0, 1.0, .9), (.95, 1.35, -.72), .18, 6))
        out.append(join(parts))
    return out


def skep(r=.34, seed=0):
    prof, cols = [], []
    n = 6
    for i in range(n + 1):
        a = i / n * math.pi / 2
        rr, y = r * math.cos(a) ** .75, r * 1.35 * math.sin(a)
        prof += [(rr * .96, max(0, y - .02)), (rr, y + r * .09)] if i < n else [(0, r * 1.42)]
    c = P('straw')
    g = lathe(prof, 16, c, cols=[light(c, .05) if i % 2 == 0 else dark(c, .16) for i in range(len(prof) - 1)], smooth=30)
    return g + extrude(circle_poly(r * .20, 10), .03, P('ink'), b=0).move(0, r * .30, r * .97) + torus(r * .2, .018, P('wood'), 10, 4).move(0, r * .30, r * .985)


@model('apiary', 'raw')
def apiary():
    out = []
    for t in (1, 2, 3):
        parts = []
        spots = [(-.78, -.62, .36, 20), (.18, -.82, .42, -5), (.98, -.40, .34, -30)]
        for i, (x, z, r, yw) in enumerate(spots):
            st = join([matchstick(.30, .03, burnt=True).move(a, 0, b) for a in (-.24, .24) for b in (-.20, .20)]) + box(.72, .05, .62, P('wood_l'), b=.01).move(0, .29, 0)
            parts.append((st + skep(r, i).move(0, .34, 0)).ry(yw).move(x, 0, z))
        for i in range(5 if t < 2 else 8):
            c = spots[i % 3]
            p = (c[0], .92, c[1] + .25)
            parts.append(bee(.042, i).move(*p).anim(ORBIT, p, .55 + .12 * (i % 4), (i * .37) % 1))
        for i in range(9):
            a = i * 2.4
            parts.append(flower(.26 + .05 * (i % 3), ('lav', 'pink', 'white', 'mustard')[i % 4], seed=i).move(-.35 + math.cos(a) * .75, 0, .72 + math.sin(a) * .34))
        jar = lathe([(.13, 0), (.15, .03), (.15, .22), (.12, .26)], 12, P('mustard'), smooth=50).gloss(1) + cyl(.13, .05, P('red'), 12, b=.01).move(0, .26, 0)
        parts += [jar.move(.80, 0, .86), jar.c().move(1.06, 0, .74), jar.c().scale(.85).move(.94, 0, 1.06), greens(73, [(1.3, .3, 't'), (-1.3, .2, 't')])]
        if t >= 2:
            dip = tube([(0, 0, 0), (0, .62, 0)], .03, 6, P('wood')) + lathe([(.04, 0), (.11, .02), (.06, .05), (.12, .08), (.06, .11), (.12, .14), (.06, .17), (.10, .20), (0, .24)], 10, P('wood_l'), smooth=20).move(0, .58, 0)
            big = lathe([(.30, 0), (.36, .06), (.38, .30), (.36, .56), (.28, .66), (.30, .72), (.24, .72)], 18, P('mustard'), smooth=55).gloss(1) + lathe([(.40, 0), (.36, .10), (0, .16)], 16, P('red'), smooth=40).move(0, .70, 0)
            parts += [big.move(-1.05, 0, .42), dip.rz(-24).move(-.72, 0, .50), lantern(.18).move(.52, 0, 1.12)]
        if t >= 3:
            tr = tube([(0, 0, 0), (.02, 1.1, 0), (-.05, 1.62, 0)], [.10, .08, .06], 7, P('bark')) + tube([(0, 1.35, 0), (.42, 1.56, .10), (.60, 1.50, .14)], .045, 5, P('bark')) + bush(.46, 'leaf', 5, 5, flowers='pink').move(-.08, 1.42, 0) + bush(.34, 'leaf_l', 6, 4, flowers='pink').move(.42, 1.44, .05)
            hv = skep(.26, 3).move(0, -.40, 0) + tube([(0, .02, 0), (0, .22, 0)], .012, 3, P('cream'))
            parts += [tr.move(-.32, 0, -1.12), hv.move(.30, 1.32, -.98).anim(ROCK_Z, (.30, 1.55, -.98), .05), banner((-1.05, .82, .42), (.28, 1.45, -.9), .15, 6, ('mustard', 'white', 'orange'))]
        out.append(join(parts))
    return out


def cocoa_tree(h=1.5, seed=0):
    rnd = random.Random(seed)
    tr = tube([(0, 0, 0), (.05, h * .5, .02), (-.02, h, 0)], [.10, .075, .05], 7, '#8a6248')
    for k in range(9):
        a = k * 40 + rnd.uniform(-12, 12)
        L = rnd.uniform(.56, .80)
        tr += leaf(L, .30, mix(P('leaf_d'), '#2f8a5a', rnd.random()), fold=.25, bend=.75, n=4).rx(-rnd.uniform(4, 34)).ry(a).move(0, h * (.94 + .02 * (k % 4)), 0)
    g = tr.sway(0, h * 1.3, .5)
    for k in range(4):
        a = k * 1.7 + seed
        y = h * (.42 + .13 * k)
        g += ball(.085, P(('orange', 'berry', 'mustard')[k % 3]), 8, 6, sy=1.75).gloss(.5).move(math.sin(a) * .15, y, math.cos(a) * .15)
    return g


@model('cocoa_grove', 'raw')
def cocoa_grove():
    out = []
    for t in (1, 2, 3):
        parts = [soil_bed(2.6, 1.8, .06, 'soil_d').move(0, 0, -.40)]
        sp = [(-.80, -.62, 1.35), (.12, -.92, 1.62), (.95, -.55, 1.30)] + ([(-.22, .02, 1.05)] if t >= 2 else []) + ([(.62, .12, 1.10)] if t >= 3 else [])
        for i, (x, z, h) in enumerate(sp):
            parts.append(cocoa_tree(h, i).move(x, .04, z))
        tray = box(.86, .05, .60, P('wood_l'), b=.01) + frame(.86, .60, .10).move(0, .03, 0) + join([ball(.055, '#6b4030', 5, 3, sy=.7).move(-.34 + (k % 6) * .135, .08, -.2 + (k // 6) * .13) for k in range(24)])
        parts += [(join([matchstick(.24, .025, burnt=True).move(x, 0, z) for x in (-.36, .36) for z in (-.24, .24)]) + tray.move(0, .24, 0)).move(-.72, 0, .98), sack(.18, 'paper', '#6b4030', 3).move(.12, 0, 1.10), greens(79, [(1.3, .5, 't'), (-1.3, .3, 't')])]
        halved = ball(.14, P('orange'), 10, 6, sy=1.5).gloss(.4)
        parts.append(halved.rz(80).move(.52, .12, 1.12))
        if t >= 2:
            parts += [crate(.32, .20, '#6b4030', seed=4).move(1.02, 0, .98), ladder(1.1, .22).rx(-12).move(.12, .02, -.52), lantern(.2, 'teal').move(-1.22, 0, .72)]
        if t >= 3:
            hut = box(.86, .62, .74, P('teal'), b=.03) + door(.30, .48, 'mustard', step=False).move(-.12, .02, .38) + window(.09, glow=.5).ry(90).move(.435, .36, 0)
            for k in range(7):
                hut += leaf(.82, .34, P('leaf_d') if k % 2 else '#2f8a5a', fold=.15, bend=.5, n=3).rx(14).ry(k * 51.4).move(0, .84, 0)
            parts += [hut.ry(18).move(-1.05, .04, -1.12), shard(.42, .12, 'lav', 5, 3).move(1.28, 0, -1.1), banner((-.72, 1.0, -.7), (.95, 1.0, -.2), .16, 7)]
        out.append(join(parts))
    return out
