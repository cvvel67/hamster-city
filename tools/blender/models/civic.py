"""Civic buildings: alarm-clock town hall, great wheel, book library, birdhouse post, market, tins, tea house, playground, theatre, harbour, cable station."""
from hc.kit import *
import numpy as np
from hc.registry import model
from .homes import chimney, greens


def disc(r, t, color, seg=24, b=0.02):
    """Upright round plate facing +Z, back at z=0."""
    return extrude(circle_poly(r, seg), t, P(color), b=b).move(0, 0, t / 2)


def gear(r=.5, teeth=12, t=.12, color='brass', hub='iron'):
    pts = []
    for i in range(teeth):
        for k, q in ((0.0, .84), (.22, 1.0), (.5, 1.0), (.72, .84)):
            a = 2 * math.pi * (i + k) / teeth
            pts.append((r * q * math.cos(a), r * q * math.sin(a)))
    g = extrude(pts, t, P(color), b=0).gloss(.8)
    return g + cyl(r * .30, t * 1.5, P(hub), 10, b=.01).rx(90).move(0, 0, -t * .75) + join([cyl(r * .13, t * 1.04, dark(P(color), .45), 8, b=0).rx(90).move(r * .55 * math.cos(a), r * .55 * math.sin(a), -t * .52) for a in np.linspace(0, 2 * math.pi, 5)[:-1]])


def flag(h=.6, color='red', w=.34):
    f = quads([(0, 0, 0), (w * .5, -.02, .03), (w, 0, 0), (w * .82, -h * .16, 0), (w, -h * .32, 0), (w * .5, -h * .30, .03), (0, -h * .32, 0)], [(0, 6, 5, 1), (1, 5, 3, 2), (5, 4, 3)], P(color))
    f = f + quads(list((f.P.reshape(-1, 3) * [1, 1, 1] - [0, 0, .008])), [(i * 3 + 2, i * 3 + 1, i * 3) for i in range(len(f))], dark(P(color), .1))
    return tube([(0, 0, 0), (0, h, 0)], .016, 5, P('wood_d')) + ball(.03, P('gold'), 6, 4).move(0, h, 0) + f.move(.01, h - .03, 0).anim(ROCK_X, (0, h, 0), .10, .3)


@model('town_hall', 'civic')
def town_hall():
    out = []
    for t in (1, 2, 3):
        parts = [cyl(1.92, .14, P('stone'), 22, b=.04), box(3.0, .72, 2.1, P('cream'), b=.07).move(0, .12, -.12)]
        parts += [box(3.1, .10, 2.2, P('teal'), b=.03).move(0, .80, -.12), box(3.06, .12, 2.16, P('wood_d'), b=.02).move(0, .10, -.12)]
        for x in (-1.12, 1.12):
            parts.append(arch_window(.36, .44, glow=.4 + x * .1).move(x, .50, .94))
        parts += [window(.14, glow=.7).ry(90).move(1.505, .48, .2), window(.14, glow=.2).ry(90).move(1.505, .48, -.5)]
        parts += [door(.40, .62, 'red', step=False).move(-.205, .14, .96), door(.40, .62, 'red', step=False).move(.205, .14, .96), stairs(2, 1.3, .07, .17).move(0, 0, 1.18), box(1.4, .14, .34, P('stone'), b=.03).move(0, 0, 1.05)]
        cy, R = 2.20, 1.20
        drum = lathe([(R * .80, -.56), (R * .97, -.50), (R, -.38), (R, .38), (R * .97, .50), (R * .90, .54)], 32, P('red'), smooth=50).rx(90).gloss(.85)
        parts.append(drum.move(0, cy, -.10))
        parts.append(disc(R * .82, .02, 'red', 28).rx(180).move(0, cy, -.64).gloss(.6))
        parts.append(torus(R * .95, .085, P('brass'), 32, 7).move(0, cy, .44).gloss(1))
        face = disc(R * .90, .03, 'white', 30, 0).move(0, cy, .40)
        parts.append(face.glow(.05).noao())
        for i in range(12):
            a = i * math.pi / 6
            big = i % 3 == 0
            parts.append(box(.07 if big else .035, .20 if big else .11, .03, P('red' if big else 'ink'), b=0, base=False).move(0, R * .74, 0).rz(-math.degrees(a)).move(0, cy, .445))
        hh = extrude([(-.05, -.12), (.05, -.12), (.065, .40), (0, .56), (-.065, .40)], .03, P('ink'), b=0).move(0, cy, .475).anim(CLOCK_H, (0, cy, .475))
        mh = extrude([(-.035, -.14), (.035, -.14), (.04, .66), (0, .80), (-.04, .66)], .03, P('ink'), b=0).move(0, cy, .515).anim(CLOCK_M, (0, cy, .515))
        parts += [hh, mh, ball(.075, P('brass'), 8, 6, sz=.6).move(0, cy, .54).gloss(1)]
        for s in (-1, 1):
            parts.append(lathe([(.10, 0), (.13, .05), (.17, .5), (.12, .62)], 10, P('brass'), smooth=50).gloss(1).rz(s * 24).move(s * .92, .86, -.05))
            bell = lathe([(.40, 0), (.42, .04), (.36, .20), (.24, .33), (0, .38)], 16, P('brass'), smooth=60).gloss(1)
            parts.append((bell + tube([(0, -.24, 0), (0, .1, 0)], .045, 6, P('iron')) + ball(.06, P('iron'), 6, 4).move(0, .40, 0)).rz(-s * 30).move(s * .72, cy + 1.16, -.05))
        parts.append(tube([(-.30, cy + 1.38, -.05), (-.24, cy + 1.62, -.05), (0, cy + 1.72, -.05), (.24, cy + 1.62, -.05), (.30, cy + 1.38, -.05)], .045, 6, P('brass'), round_caps=False).gloss(1))
        ham = tube([(0, cy + 1.10, .02), (0, cy + 1.42, .02)], .03, 5, P('iron')) + cyl(.075, .24, P('iron'), 8, b=.02).rz(90).move(.12, cy + 1.42, .02)
        parts.append(ham.anim(ROCK_Z, (0, cy + 1.10, .02), .16))
        key = tube([(0, 0, 0), (.42, 0, 0)], .06, 7, P('brass')) + torus(.20, .06, P('brass'), 14, 6).move(.60, .22, 0) + torus(.20, .06, P('brass'), 14, 6).move(.60, -.22, 0)
        parts.append(key.gloss(1).move(R - .02, cy, -.10).anim(SPIN_X, (R, cy, -.10), .8))
        parts += [greens(11, [(1.7, 1.0, 'b'), (-1.7, 1.05, 'b'), (1.35, 1.45, 'f'), (-1.35, 1.45, 'f'), (-1.1, 1.62, 'f')])]
        if t >= 2:
            for s in (-1, 1):
                tw = thimble(.46, .66, 'tin').move(0, 1.06, 0) + cyl(.44, 1.10, P('cream'), 14, b=.03) + torus(.45, .05, P('teal'), 14, 5).rx(90).move(0, 1.04, 0)
                tw += arch_window(.24, .38, glow=.33 + s * .1).move(0, .62, .435).ry(s * 28) + flag(.62, 'mustard').move(0, 1.70, 0)
                parts.append(tw.move(s * 1.58, 0, .28))
            parts += [box(1.0, .07, .36, P('wood_l'), b=.015).move(0, .86, 1.08), fence(1.0, .22, 7).move(0, .92, 1.22)]
            parts += [lantern(.24).move(.56, .60, 1.06), lantern(.24).move(-.56, .60, 1.06), banner((-1.4, 1.65, .7), (1.4, 1.65, .7), .24, 11, size=.15)]
        if t >= 3:
            top = cyl(.24, .34, P('cream'), 10, b=.02) + arch_window(.16, .24, glow=.5, sill=False).move(0, .18, .235) + lathe([(.36, 0), (.32, .05), (.12, .34), (.03, .60), (0, .62)], 12, P('teal'), smooth=40).move(0, .32, 0) + ball(.07, P('gold'), 8, 6).gloss(1).move(0, .97, 0)
            top += extrude([(-.26, 0), (.20, -.10), (.16, 0), (.20, .10)], .03, P('gold'), b=0).move(0, 1.12, 0).anim(SPIN_Y, (0, 1.12, 0), .5) + tube([(0, .9, 0), (0, 1.14, 0)], .015, 4, P('iron'))
            parts.append(top.move(0, cy + 1.72, -.05))
            parts.append(torus(R * 1.03, .05, P('gold'), 32, 6).move(0, cy, .34).gloss(1))
            for i in range(9):
                a = math.radians(-20 + i * 27.5)
                parts.append(ball(.065, P('warm'), 6, 4).glow(.12 + i * .08).move(math.cos(a) * R * 1.12, cy + math.sin(a) * R * 1.12, .30))
            parts += [flowerbox(.6, 'teal', 4, ('white', 'red', 'mustard')).move(-1.12, .20, 1.0), flowerbox(.6, 'teal', 5, ('white', 'red', 'mustard')).move(1.12, .20, 1.0)]
        out.append(join(parts))
    return out


def ring_wheel(R, w, color, rungs, amp, y):
    parts = []
    for z in (-w / 2, w / 2):
        parts.append(torus(R, .055, P(color), 36, 6).move(0, 0, z))
    for i in range(rungs):
        a = 2 * math.pi * i / rungs
        parts.append(box(.15, .035, w, P('wood_l') if i % 2 else P('wood'), b=0, base=False).move(0, -R, 0).rz(math.degrees(a)))
    for i in range(6):
        a = 60 * i
        parts.append(box(.09, R, .035, P(color), b=0).rz(a).move(0, 0, -w / 2 - .02))
    parts.append(cyl(.16, .14, P('brass'), 12, b=.02).rx(90).move(0, 0, -w / 2 - .10).gloss(1))
    return join(parts).move(0, y, 0).anim(SPIN_Z, (0, y, 0), amp)


@model('wheel', 'civic')
def wheel():
    out = []
    for t in (1, 2, 3):
        R, y = 1.42, 1.70
        parts = [box(3.3, .12, 1.7, P('wood'), b=.03).move(0, 0, -.15)]
        for i in range(5):
            parts.append(box(3.34, .015, .02, P('wood_d'), b=0).move(0, .12, -.85 + i * .35))
        for s in (-1, 1):
            parts.append(popsicle(2.15, .26, .07, 'wood_l').rz(90 - s * -26).move(s * .50, .98, -.72))
            parts.append(ball(.05, P('brass'), 6, 4).move(s * .92, .30, -.66))
        parts += [ring_wheel(R, .78, 'teal', 28, 1.35, y), cyl(.10, .34, P('iron'), 10, b=.02).rx(90).move(0, y, -.92)]
        parts += [greens(13, [(1.75, .75, 't'), (-1.75, .8, 'f'), (-1.7, -1.2, 'b')])]
        # drive belt and light bulb
        parts += [spool(.26, .34, 'red').rx(90).move(1.42, .42, -.86).anim(SPIN_Z, (1.42, .42, -.86), 5.0), box(.42, .30, .42, P('tin'), b=.04).move(1.42, .10, -.45).gloss(.7)]
        bulb = ball(.26, P('warm'), 14, 10, sy=1.12).move(0, .56, 0).glow(.08) + lathe([(.12, 0), (.13, .10), (.12, .20), (.16, .32)], 10, P('brass'), smooth=40).gloss(1)
        parts.append(bulb.move(1.42, .40, -.45))
        if t >= 2:
            hut = box(.92, .82, .84, P('cream'), b=.05) + lathe([(.78, 0), (.70, .08), (.20, .46), (0, .52)], 4, P('red'), smooth=20).ry(45).move(0, .80, 0) + door(.34, .60, 'teal').move(0, 0, .43) + window(.12, glow=.4).ry(90).move(.465, .46, 0)
            parts.append(hut.move(-1.42, 0, .92))
            parts += [gear(.34, 11, .09, 'brass').move(1.38, 1.62, -.96).anim(SPIN_Z, (1.38, 1.62, -.96), -2.4), box(.12, 1.7, .10, P('wood_d'), b=.02).move(1.38, 0, -1.06), gear(.24, 9, .09, 'copper').move(1.02, 1.18, -.98).anim(SPIN_Z, (1.02, 1.18, -.98), 3.2)]
            parts += [banner((-1.4, 1.5, .8), (1.5, 1.2, .9), .26, 9), matchstick(1.25, .04).move(1.5, 0, .9), lantern(.22).move(-.94, .56, 1.36)]
        if t >= 3:
            parts += [ring_wheel(.52, .42, 'mustard', 14, -2.6, .72).move(1.42, .02, .62)]
            for s in (-1, 1):
                parts.append(popsicle(.9, .13, .04, 'wood_l').rz(90 - s * -24).move(1.42 + s * .2, .42, .32))
            for i in range(11):
                a = math.radians(-15 + i * 21)
                parts.append(ball(.06, P(('warm', 'mustard', 'rose')[i % 3]), 6, 4).glow(.1 + i * .07).move(math.cos(a) * (R + .20), y + math.sin(a) * (R + .20), -.60))
            parts.append(tube([(math.cos(a) * (R + .20), y + math.sin(a) * (R + .20), -.62) for a in np.radians(np.linspace(-15, 195, 15))], .02, 4, P('ink')))
            star = extrude([(math.cos(math.radians(90 + 36 * i)) * (.30 if i % 2 == 0 else .13), math.sin(math.radians(90 + 36 * i)) * (.30 if i % 2 == 0 else .13)) for i in range(10)], .08, P('gold'), b=.015).gloss(1)
            parts.append(star.move(0, y + R + .46, -.62))
        out.append(join(parts))
    return out


def book(w, h, d, color, pages='paper', spine='back'):
    """Closed book lying flat: width x, thickness h, depth z. Spine on -X."""
    c = P(color)
    t = min(.06, h * .18)
    g = box(w, t, d, c, b=.012) + box(w, t, d, c, b=.012).move(0, h - t, 0)
    pg = box(w * .93, h - 2 * t, d * .93, P(pages), b=0).move(.0, t, 0)
    pg.paint(lambda p, n, q: q * (.90 + .10 * (np.floor(p[:, 1:2] / .035) % 2)))
    sp = tube([(-w / 2, 0, -d / 2), (-w / 2, 0, d / 2)], h / 2, 8, c, round_caps=False, flat=.35).move(.02, h / 2, 0)
    bands = join([box(.03, h * 1.02, .06, P('gold'), b=0).move(-w / 2 - h * .17, 0, z).gloss(1) for z in (-d * .3, d * .3)])
    return g + pg + sp + bands


@model('library', 'civic')
def library():
    out = []
    for t in (1, 2, 3):
        parts = [cyl(1.45, .08, P('stone'), 18, b=.03).scale(1, 1, .92), book(2.2, .62, 1.66, 'navy').ry(3).move(0, .06, 0), book(2.0, .56, 1.52, 'berry').ry(-5).move(.04, .68, 0), book(1.84, .46, 1.40, 'teal').ry(4).move(-.02, 1.24, 0)]
        roof = []
        for s in (-1, 1):
            n = 7
            top = [(s * 1.18 * (i / n), .56 - .62 * (i / n) ** 1.25 + .16 * math.sin(math.pi * (i / n)), 0) for i in range(n + 1)]
            V, F = [], []
            for i, (x, y, _) in enumerate(top):
                V += [(x, y, -.92), (x, y, .92), (x, y - .09 - .07 * (1 - i / n), .92), (x, y - .09 - .07 * (1 - i / n), -.92)]
            for i in range(n):
                a, b = i * 4, i * 4 + 4
                q = [(a, a + 1, b + 1, b), (a + 1, a + 2, b + 2, b + 1), (a + 2, a + 3, b + 3, b + 2), (a + 3, a, b, b + 3)]
                F += q if s > 0 else [tuple(reversed(f)) for f in q]
            e = n * 4
            F.append((e, e + 1, e + 2, e + 3) if s > 0 else (e + 3, e + 2, e + 1, e))
            pg = quads(V, F, P('white'), smooth=30)
            pg.paint(lambda p, nn, q: np.where((np.abs(nn[:, 1:2]) > .5) & ((np.floor(p[:, 2:3] / .115) % 2) > .5) & (np.abs(p[:, 0:1]) > .16) & (np.abs(p[:, 0:1]) < 1.02) & (np.abs(p[:, 2:3]) < .8), q * .80, q))
            cv = quads([(v[0] * 1.05, v[1] - .05 - (.05 if k % 4 > 1 else 0), v[2] * 1.05) for k, v in enumerate(V)], F, P('mustard'), smooth=30)
            roof += [pg, cv.move(0, -.09, 0)]
            yf = lambda q: .56 - .62 * q ** 1.25 + .16 * math.sin(math.pi * q)
            for k in range(8):          # printed lines and a little picture
                z = -.70 + k * .19
                x0, x1 = .14, (.92 if k % 4 != 3 else .62)
                if s > 0 and k < 4:
                    x0, x1 = .62, .92
                q = [x0 + (x1 - x0) * j / 4 for j in range(5)]
                V2 = [(s * a * 1.18, yf(a) + .012, zz) for a in q for zz in (z - .022, z + .022)]
                F2 = [(j * 2, j * 2 + 1, j * 2 + 3, j * 2 + 2) if s > 0 else (j * 2 + 2, j * 2 + 3, j * 2 + 1, j * 2) for j in range(4)]
                roof.append(quads(V2, F2, '#b9a68c', smooth=30))
            if s > 0:
                for c, r, dx, dz in (('red', .13, 0, 0), ('mustard', .055, 0, 0)):
                    roof.append(lathe([(r * 1.6, 0), (0, .012)], 10 if c == 'red' else 8, P(c), smooth=60, wob=(lambda a, y: .72 + .28 * abs(math.cos(a * 2.5))) if c == 'red' else None).rz(-24).move(.44, yf(.37) + (.035 if c == 'red' else .055), -.42))
        rf = join(roof).move(0, 1.92, 0)
        gab = extrude([(-1.0, 0), (1.0, 0), (.78, .26), (0, .62), (-.78, .26)], 1.40, P('cream'), b=0).move(0, 1.70, 0)
        parts += [rf, gab, window(.17, glow=.52).move(0, 1.98, .71)]
        parts += [door(.50, .84, 'mustard', 'wood_d').move(-.12, .06, .845), arch_window(.28, .40, glow=.23).move(.62, .98, .78).ry(-2), window(.13, glow=.68).move(-.62, 1.0, .77), window(.12, glow=.38).move(.42, 1.48, .72)]
        parts += [window(.15, glow=.44).ry(94).move(1.02, .98, .1), window(.12, glow=.14).ry(88).move(.92, 1.48, -.2)]
        bm = quads([(-.09, 0, 0), (.09, 0, 0), (.09, -.62, .02), (0, -.54, .02), (-.09, -.62, .02)], [(0, 4, 3), (0, 3, 1), (1, 3, 2)], P('red')).move(.98, 2.02, .96)
        parts.append(bm.anim(SWAY, (.98, 2.02, .96), 1.0))
        gl = torus(.14, .02, P('brass'), 14, 5).move(-.17, 0, 0) + torus(.14, .02, P('brass'), 14, 5).move(.17, 0, 0) + tube([(-.05, .03, 0), (0, .06, .02), (.05, .03, 0)], .015, 4, P('brass'))
        parts += [gl.gloss(1).move(-.12, 1.10, .84), lantern(.2).move(.26, .72, .92), greens(17, [(1.15, .75, 't'), (-1.15, .8, 'f'), (1.2, -.3, 'b'), (.6, 1.15, 'p')])]
        if t >= 2:
            x = 1.02
            for i, (w, h, c) in enumerate(((.24, 1.35, 'red'), (.30, 1.60, 'mustard'), (.22, 1.22, 'plum'))):
                parts.append(book(h, w, .86, c).rz(90).move(x + w / 2 + .02, h / 2 + .06, -.55 + i * .02))
                x += w * .0 if i == 2 else 0
                x += w + .01
            parts += [ladder(1.35, .26).rx(-10).move(1.18, .06, .14), flowerbox(.42, 'wood_l', 7).move(.62, .70, .82)]
            cand = cyl(.15, .34, P('white'), 10, b=.02) + ball(.06, P('orange'), 7, 5, sy=1.7).move(0, .44, 0).glow(.05).anim(FLAME, (0, .38, 0), 1.0)
            parts.append(cand.move(-1.08, .70, .60))
        if t >= 3:
            mg = torus(.36, .05, P('brass'), 20, 6).gloss(1) + extrude(circle_poly(.34, 18), .03, P('glass'), b=0).gloss(1) + tube([(0, -.38, 0), (0, -.86, 0)], .055, 7, P('wood_d'))
            parts.append(mg.rx(-34).ry(24).move(.12, 3.18, -.30).anim(ROCK_Z, (.12, 2.5, -.1), .04))
            parts += [banner((-1.0, 2.0, .98), (1.6, 1.62, -.05), .28, 9, ('cream', 'red', 'teal')), crate(.30, .2, None).move(-1.2, 0, .3), book(.26, .10, .34, 'red').ry(20).move(-1.2, .16, .3), book(.24, .08, .32, 'blue').ry(-15).move(-1.2, .27, .3)]
        out.append(join(parts))
    return out


@model('post', 'civic')
def post():
    out = []
    for t in (1, 2, 3):
        parts = [cyl(.80, .08, P('stone'), 14, b=.03)]
        stem = lathe([(.44, 0), (.34, .12), (.30, .5), (.34, .72)], 12, P('bark'), smooth=40)
        parts += [stem.paint(lambda p, n, q: q * (.88 + .22 * (np.sin(np.arctan2(p[:, 0:1], p[:, 2:3]) * 9) > .3)))]
        house = extrude([(-.60, 0), (.60, 0), (.60, .82), (0, 1.36), (-.60, .82)], 1.06, P('sky'), b=.03).move(0, .70, 0)
        for y in (.92, 1.14, 1.36):
            house += box(1.21, .02, 1.07, dark(P('sky'), .14), b=0).move(0, y, 0)
        parts.append(house)
        for s in (-1, 1):
            parts.append(box(.98, .09, 1.34, P('red'), b=.025, base=False).rz(-s * 42).move(s * .36, 1.80, 0))
        parts.append(box(.16, .06, 1.38, P('cream'), b=.02).move(0, 2.08, 0))
        parts += [extrude(circle_poly(.21, 16), .03, P('ink'), b=0).move(0, 1.36, .535).glow(.35), torus(.22, .045, P('cream'), 16, 6).move(0, 1.36, .54), tube([(0, 1.02, .52), (0, 1.02, .78)], .035, 6, P('wood_l'))]
        env = extrude(round_rect(.46, .30, .03), .03, P('white'), b=0) + tube([(-.21, .13, .02), (0, -.02, .025), (.21, .13, .02)], .012, 4, P('tin_d'), round_caps=False) + ball(.045, P('red'), 7, 4, sz=.4).move(0, -.02, .03)
        parts.append(env.move(0, 1.80, .56))
        mb = box(.26, .30, .22, P('red'), b=.05) + dome(.13, .05, P('red'), 10, 3).move(0, .29, 0) + box(.15, .025, .02, P('ink'), b=0).move(0, .20, .115) + matchstick(.44, .03, head='red').move(0, -.44, 0)
        parts += [mb.gloss(.5).move(.66, .44, .58), stairs(3, .5, .12, .16).move(-.10, 0, .34), door(.32, .52, 'mustard', step=False).move(-.10, .34, .30).rx(0)]
        parts += [greens(19, [(.72, -.5, 'f'), (-.75, .5, 't'), (-.7, -.4, 'f')])]
        pl = extrude([(0, .16), (.12, -.12), (0, -.06), (-.12, -.12)], .012, P('white'), b=0).rx(90)
        if t >= 2:
            b2 = extrude([(-.34, 0), (.34, 0), (.34, .46), (0, .78), (-.34, .46)], .62, P('mustard'), b=.02) + extrude(circle_poly(.12, 12), .03, P('ink'), b=0).move(0, .36, .315).glow(.6) + torus(.125, .03, P('cream'), 12, 5).move(0, .36, .32)
            for s in (-1, 1):
                b2 += box(.56, .06, .80, P('teal'), b=.015, base=False).rz(-s * 42).move(s * .20, .64, 0)
            parts += [b2.ry(20).move(-.56, 1.02, -.42), matchstick(1.05, .05, head='teal').move(-.56, 0, -.42)]
            parts += [pl.c().rx(-8).move(0, 2.5, 0).anim(ORBIT, (0, 2.5, 0), .95, .2), sack(.17, 'paper', 'red', 3).move(.62, .02, .12), lantern(.2).move(.38, .92, .60)]
        if t >= 3:
            parts += [pl.c().move(0, 2.2, 0).anim(ORBIT, (0, 2.2, 0), 1.15, .62), flag(.8, 'red').move(0, 2.10, -.4), banner((-.58, 1.62, .58), (.60, 1.62, .58), .14, 6, ('red', 'white', 'blue'), .11)]
            parts += [box(.5, .06, .3, P('wood_l'), b=.012).move(.60, .92, .0).move(.12, 0, 0), sack(.12, 'paper', 'blue', 5).move(.76, .97, .0)]
        out.append(join(parts))
    return out


def umbrella(R, h, colors, seg=10, tilt=0, pole=True, stick='wood_l'):
    """Paper cocktail umbrella."""
    parts = []
    for i in range(seg):
        a0, a1 = 2 * math.pi * i / seg, 2 * math.pi * (i + 1) / seg
        am = (a0 + a1) / 2
        c = P(colors[i % len(colors)])
        m = [(R * .5 * math.sin(a) * 1.02, R * .27, R * .5 * math.cos(a) * 1.02) for a in (a0, a1)]
        e = [(R * math.sin(a), 0, R * math.cos(a)) for a in (a0, am, a1)]
        e[1] = (R * .955 * math.sin(am), .035 * R, R * .955 * math.cos(am))
        V = [(0, R * .46, 0)] + m + e
        F = [(0, 1, 2), (1, 3, 4), (1, 4, 2), (2, 4, 5)]
        parts.append(quads(V, F, c, smooth=20))
        parts.append(quads([(x * .99, y - .015, z * .99) for x, y, z in V], [tuple(reversed(f)) for f in F], dark(c, .22), smooth=20))
        parts.append(tube([(R * math.sin(a0) * .98, -.005, R * math.cos(a0) * .98), (R * .5 * math.sin(a0), R * .255, R * .5 * math.cos(a0)), (0, R * .43, 0)], .014, 3, P('wood_l'), round_caps=False))
    parts.append(ball(.05, P('gold'), 6, 4).move(0, R * .48, 0))
    g = join(parts).move(0, h, 0)
    if pole:
        g += tube([(0, 0, 0), (0, h + R * .44, 0)], .045, 6, P(stick), round_caps=False)
    return g.rz(tilt)


def stall(w, colors, goods, seed=0, wood='wood'):
    """Counter with crates of goods and a striped awning on two matchsticks."""
    parts = [box(w, .42, .42, P(wood), b=.03), box(w + .08, .05, .50, P('wood_l'), b=.015).move(0, .42, 0)]
    for i in range(int(w / .3)):
        x = -w / 2 + (i + .5) * w / int(w / .3)
        parts.append(box(.018, .40, .02, P('wood_d'), b=0).move(x, .01, .21))
    n = len(goods)
    for i, g in enumerate(goods):
        parts.append(crate(.27, .13, g, seed=seed + i).move(-w / 2 + (i + .5) * w / n, .47, .02))
    return join(parts)


@model('market', 'civic')
def market():
    out = []
    for t in (1, 2, 3):
        parts = [cyl(1.42, .05, P('sand'), 18, b=.02)]
        parts += [umbrella(1.28, 1.62, ('red', 'cream', 'mustard', 'cream')).anim(ROCK_Z, (0, 0, 0), .012), stall(1.2, None, ('orange', 'leaf', 'berry', 'mustard'), 1).move(0, .04, .55)]
        parts += [sack(.2, 'paper', 'mustard', 1).move(-.92, .04, .62), barrel(.18, .36).move(.92, .04, .50), crate(.36, .22, 'mustard', seed=3).move(-.55, .04, -.42), crate(.32, .2, 'berry', seed=5).move(.42, .04, -.52), sack(.17, 'straw', None, 2).move(.02, .04, -.62)]
        sg = hang_sign(.34, .26, 'cream', join([ball(.06, P('ink'), 7, 5, sy=1.5, sz=.5), ball(.035, P('white'), 6, 4, sy=1.8, sz=.6).move(.0, 0, .015)]))
        parts += [sg.move(.03, 1.44, .0), greens(23, [(1.25, .85, 'f'), (-1.3, -.2, 't')])]
        if t >= 2:
            s2 = stall(.95, None, ('pink', 'sky', 'cream'), 7, 'teal') + umbrella(.78, 1.28, ('teal', 'cream', 'sky', 'cream'), 8)
            parts += [s2.ry(48).move(1.0, .04, -.55), banner((-1.1, 1.52, .42), (.62, 1.35, -1.05), .2, 8), barrel(.17, .34, 'wood_l').move(-1.12, .04, .18)]
            parts += [lantern(.22).move(-.62, 1.24, .92), lantern(.22).move(.62, 1.24, .92)]
        if t >= 3:
            s3 = stall(.95, None, ('copper', 'gold', 'rose'), 9, 'berry') + umbrella(.80, 1.34, ('mustard', 'orange'), 8)
            parts += [s3.ry(-50).move(-1.02, .04, -.60)]
            sc = cyl(.05, .5, P('brass'), 8, b=.01) + box(.62, .03, .04, P('brass'), b=0).move(0, .5, 0)
            for s in (-1, 1):
                sc += lathe([(0, 0), (.11, .02), (.13, .05)], 10, P('brass'), smooth=50).move(s * .29, .24, 0) + tube([(s * .29, .5, 0), (s * .29, .28, 0)], .006, 3, P('iron'))
            parts += [sc.gloss(1).move(.36, .50, .58).anim(ROCK_Z, (.36, .9, .58), .03), flag(.5, 'berry').move(0, 2.2, 0), button(.30, .06, 'teal').move(.0, .04, 1.05), button(.22, .05, 'mustard').move(.55, .04, 1.1)]
        out.append(join(parts))
    return out


def tin_can(r, h, label, stripe='cream', ribs=True, seg=22, top=True):
    c = P(label)
    prof = [(r * .98, 0), (r * 1.03, .03), (r, .07), (r, h * .20), (r * 1.005, h * .21), (r * 1.005, h * .79), (r, h * .80), (r, h - .07), (r * 1.03, h - .03), (r * .98, h), (r * .92, h - .04), (0, h - .04)]
    tn = P('tin')
    g = lathe(prof, seg, tn, cols=[tn, light(tn, .3), tn, tn, c, c, tn, light(tn, .2), light(tn, .4), tn, dark(tn, .08)], smooth=40).gloss(.9)
    band = lathe([(r * 1.012, h * .42), (r * 1.012, h * .62)], seg, P(stripe), smooth=40)
    return g + band


@model('tin_store', 'civic')
def tin_store():
    out = []
    for t in (1, 2, 3):
        parts = [cyl(.92, .07, P('stone'), 16, b=.03), tin_can(.72, 1.42, 'red').move(0, .06, 0)]
        lid = cyl(.72, .035, P('tin'), 20, b=0).gloss(.9) + torus(.70, .025, P('tin'), 20, 4).rx(90).move(0, .03, 0).gloss(1) + torus(.10, .02, P('tin_d'), 8, 4).rx(90).move(0, .05, .4)
        parts.append(lid.rx(-38, (0, 0, -.70)).move(0, 1.50, 0))
        parts += [door(.46, .74, 'wood', 'cream').move(0, .06, .73), window(.11, glow=.4, cross=False).move(0, .82, .73).ry(52)]
        parts.append(extrude(circle_poly(.13, 12), .02, P('mustard'), b=0).move(0, 1.0, .735))
        parts += [crate(.32, .2, 'orange', seed=2).move(.66, .05, .62), sack(.15, 'paper', None, 1).move(-.62, .05, .62), greens(29, [(-.85, .1, 't')])]
        if t >= 2:
            parts += [tin_can(.46, .92, 'teal').ry(40).move(-.54, .05, -.52), ladder(1.4, .24).rx(-9).move(.40, .05, .92).ry(-52), lathe([(.52, 0), (.46, .05), (.12, .28), (0, .30)], 14, P('mustard'), smooth=40).move(-.54, .96, -.52)]
            parts += [box(.42, .05, .42, P('wood_l'), b=.01).move(0, 1.52, .1), crate(.3, .18, 'leaf', seed=5).move(0, 1.56, .1), lantern(.18).move(.30, .86, .78)]
        if t >= 3:
            jar = lathe([(.30, 0), (.34, .06), (.34, .62), (.26, .74), (.26, .80)], 16, '#e9b45c', cols=[P('orange'), P('orange'), light(P('orange'), .2), P('glass')], smooth=50).gloss(1) + cyl(.29, .10, P('red'), 14, b=.02).move(0, .78, 0)
            parts.append(jar.move(.56, .05, -.50))
            arm = box(.06, 1.05, .06, P('wood_d'), b=0).move(0, 1.46, -.35) + box(.06, .06, .92, P('wood_d'), b=0).move(0, 2.44, .0) + tube([(0, 2.44, .42), (0, 1.94, .42)], .01, 3, P('cream')) + sack(.12, 'paper', None, 4).move(0, 1.70, .42).anim(BOB, amp=.10)
            parts += [arm.move(-.28, 0, .3), flag(.55, 'teal').move(-.54, 1.22, -.52), banner((-.7, 1.42, .4), (.72, 1.42, .2), .16, 6).move(0, 0, .3)]
        out.append(join(parts))
    return out


@model('tea_house', 'civic')
def tea_house():
    out = []
    for t in (1, 2, 3):
        c = hx(P('mint'))
        pot = lathe([(.62, 0), (.90, .10), (1.10, .42), (1.12, .74), (.98, 1.08), (.70, 1.30), (.60, 1.34)], 28, c, cols=[P('cream'), c, c, c, c, P('cream')], smooth=60).gloss(.85).tint(.0)
        for i in range(7):
            a = i * 360 / 7 + 26
            fl = lathe([(.15, 0), (.11, .02), (0, .03)], 15, P('rose' if i % 2 else 'white'), smooth=70, wob=lambda q, y: .66 + .34 * abs(math.cos(q * 2.5))) + ball(.045, P('mustard'), 6, 4, sy=.5).move(0, .03, 0)
            pot += fl.rx(90).move(0, .60, 1.105).ry(a)
        spout = tube(spline([(.95, .52, 0), (1.32, .70, 0), (1.46, 1.06, 0), (1.66, 1.26, 0)], 4), [.21, .20, .18, .165, .15, .14, .13, .12, .115, .11, .11, .115, .12], 9, P('mint'), round_caps=False).gloss(.85)
        hnd = tube(spline([(-.90, 1.06, 0), (-1.30, 1.14, 0), (-1.50, .82, 0), (-1.34, .44, 0), (-1.02, .34, 0)], 3), .085, 7, P('cream')).gloss(.85)
        lid = lathe([(.66, 0), (.68, .05), (.52, .22), (.24, .34), (.10, .36)], 22, P('rose'), cols=[P('cream'), P('rose'), P('rose'), light(P('rose'), .1)], smooth=60).gloss(.85) + ball(.12, P('gold'), 10, 7).gloss(1).move(0, .44, 0)
        parts = [cyl(1.28, .08, P('stone'), 20, b=.03), pot.move(0, .08, 0), spout.move(0, .08, 0), hnd.move(0, .08, 0), lid.move(0, 1.40, 0), puffs(1.72, 1.46, 0, 4, .12)]
        parts += [door(.48, .82, 'berry').move(0, .08, 1.09), window(.16, glow=.25).rx(-3).move(0, .86, 1.115).ry(46), window(.16, glow=.65).rx(-3).move(0, .86, 1.115).ry(-46)]
        tb = cyl(.05, .26, P('wood'), 8, b=0) + button(.22, .05, 'mustard').move(0, .26, 0) + lathe([(.03, 0), (.055, .05), (.06, .08)], 8, P('white'), smooth=50).move(.05, .31, .03)
        seat = lambda c: cap_bottle(.10, .13, c)
        parts += [tb.c().move(1.10, 0, 1.0), seat('red').move(1.36, 0, 1.16), seat('teal').move(.86, 0, 1.18), greens(31, [(-1.2, .8, 'f'), (-1.0, 1.05, 't')])]
        if t >= 2:
            cup = lathe([(.30, 0), (.42, .10), (.52, .40), (.55, .58), (.50, .58), (.47, .44), (0, .42)], 20, P('white'), cols=[P('white'), P('white'), P('white'), P('gold'), P('white'), P('#a4633a')], smooth=55).gloss(.8) + torus(.17, .045, P('white'), 12, 6).move(-.62, .32, 0).gloss(.8)
            sau = lathe([(.52, .02), (.78, .10), (.80, .12), (.50, .07), (0, .06)], 22, P('rose'), smooth=50).gloss(.7)
            parts += [(sau + cup.move(0, .06, 0) + window(.10, glow=.42, cross=False).move(0, .32, .50).ry(18) + puffs(0, .62, 0, 3, .08)).move(-.92, .02, -.88)]
            parts += [umbrella(.52, .86, ('rose', 'white'), 8).move(1.10, 0, 1.0), lantern(.2).move(.40, .80, 1.10), awning(.72, .30, .12, ('rose', 'white'), 6).move(0, 1.02, 1.03)]
        if t >= 3:
            st = join([lathe([(.20, 0), (.30, .24), (.31, .26), (.27, .26), (0, .10)], 16, P(q), smooth=50).gloss(.8).rz(r).move(0, y, 0) + torus(.10, .03, P(q), 10, 5).move(.36, y + .14, 0) for q, y, r in (('sky', 0, 0), ('mustard', .20, 3), ('rose', .40, -4))])
            parts += [st.move(.88, .06, -.92), tb.c().move(-.95, 0, 1.18), seat('mustard').move(-1.2, 0, 1.1), seat('blue').move(-.76, 0, 1.32)]
            parts += [banner((-1.05, 1.12, .55), (1.32, .92, .7), .16, 9, ('rose', 'white', 'mint', 'mustard')), flowerbox(.36, 'cream', 8).move(0, .62, 1.13).ry(46), flowerbox(.36, 'cream', 9).move(0, .62, 1.13).ry(-46)]
        out.append(join(parts))
    return out


@model('playground', 'civic')
def playground():
    out = []
    for t in (1, 2, 3):
        parts = [cyl(1.40, .05, P('sand'), 20, b=.02)]
        # spoon slide
        sp = tube(spline([(0, 1.02, -.62), (0, .92, -.30), (0, .52, .12), (0, .20, .48), (0, .12, .72)], 3), .15, 6, P('tin'), flat=.28, round_caps=False).gloss(1) + ball(.27, P('tin'), 14, 6, sy=.30, sz=1.3).gloss(1).move(0, .12, .92)
        parts += [sp.move(-.62, .04, .02), box(.44, .06, .40, P('wood_l'), b=.015).move(-.62, .98, -.82), ladder(1.02, .26).rx(12).move(-.62, .02, -1.22)]
        for x, z in ((-.80, -.98), (-.44, -.98), (-.80, -.66), (-.44, -.66)):
            parts.append(matchstick(1.30, .028).move(x, .02, z))
        parts.append(lathe([(.36, 0), (.30, .06), (0, .34)], 4, P('red'), smooth=10).ry(45).move(-.62, 1.30, -.82))
        # see-saw on a cork
        parts += [cork(.13, .20).rx(90).move(.62, .16, .62), (popsicle(1.30, .20, .05, 'mustard') + ball(.05, P('red'), 6, 4).move(-.52, .10, 0) + ball(.05, P('red'), 6, 4).move(.52, .10, 0)).move(.62, .27, .52).anim(ROCK_Z, (.62, .27, .52), .16)]
        # button swing
        for x in (.18, 1.10):
            parts.append(tube([(x - .0, 0, -1.02), (x, 1.10, -.72), (x, 0, -.42)], .03, 5, P('wood_l'), round_caps=False))
        parts.append(tube([(.12, 1.10, -.72), (1.16, 1.10, -.72)], .032, 6, P('wood_d')))
        sw = tube([(.50, 1.10, -.72), (.50, .36, -.72)], .010, 3, P('cream')) + tube([(.78, 1.10, -.72), (.78, .36, -.72)], .010, 3, P('cream')) + button(.20, .05, 'teal').move(.64, .32, -.72)
        parts += [sw.anim(ROCK_X, (.64, 1.10, -.72), .42), greens(37, [(1.3, .1, 'f'), (-1.3, .2, 'f'), (-1.2, .9, 't')])]
        if t >= 2:
            cr = spool(.40, .30, 'rose', .7).move(0, 0, 0) + tube([(0, .2, 0), (0, .95, 0)], .04, 6, P('wood_d')) + umbrella(.56, .78, ('mustard', 'cream', 'teal', 'cream'), 8, pole=False)
            for i in range(4):
                a = i * math.pi / 2
                cr += (tube([(.44, .82, 0), (.44, .40, 0)], .009, 3, P('cream')) + ball(.10, P(('orange', 'teal', 'red', 'mustard')[i]), 8, 5, sy=.75).move(.44, .36, 0)).ry(math.degrees(a))
            parts.append(cr.move(.10, .04, -.02).anim(SPIN_Y, (.10, 0, -.02), .9))
            parts += [banner((-.62, 1.36, -.66), (.64, 1.14, -.72), .14, 6), lathe([(.34, 0), (.36, .08), (.31, .08), (.30, .04), (0, .05)], 16, P('red'), cols=[P('red'), P('red'), P('red'), P('sand')], smooth=40).move(-1.02, .04, .80)]
        if t >= 3:
            for c, x, y, ph in (('red', 1.12, 1.55, .1), ('mustard', 1.30, 1.72, .4), ('sky', 1.24, 1.42, .7)):
                parts.append((ball(.16, P(c), 10, 7, sy=1.18).gloss(.7).move(x, y, .02) + tube([(x, y - .18, .02), (1.22, .30, .05)], .007, 3, P('white'))).anim(BOB, amp=.05, phase=ph))
            arch = tube([(math.cos(a) * .62, math.sin(a) * .74, 0) for a in np.linspace(0, math.pi, 13)], .045, 6, P('blue'), round_caps=False).gloss(.8)
            parts += [arch.c().move(-.10, .03, 1.18), arch.c().scale(.88).col(P('rose')).move(-.10, .03, 1.18), pebble(.12, 'stone', 3).move(1.2, 0, .12), lantern(.2).move(-.62, 1.0, -.52)]
        out.append(join(parts))
    return out


@model('theatre', 'civic')
def theatre():
    out = []
    for t in (1, 2, 3):
        W, H, D = 2.3, 1.46, 1.05
        sl = P('blue')
        parts = [box(2.7, .10, 2.5, P('wood'), b=.03)]
        z0 = -.62
        shell = box(W, .06, D, sl, b=.012).move(0, H - .06, 0) + box(.06, H, D, dark(sl, .06), b=.012).move(-W / 2, 0, 0) + box(.06, H, D, dark(sl, .06), b=.012).move(W / 2, 0, 0) + box(W, H, .05, P('navy'), b=0).move(0, 0, -D / 2)
        for s in (-1, 1):
            shell += box(.012, H * .72, D * .8, P('char'), b=0).move(s * (W / 2 + .032), .2, 0)
        parts.append(shell.move(0, .34, z0))
        parts += [box(W - .06, .26, D + .62, P('wood_l'), b=.02).move(0, .10, z0 + .26), box(W - .02, .05, .05, P('red'), b=0).move(0, .34, z0 + .85)]
        for s in (-1, 1):
            n = 6
            pr = [(s * (W / 2 - .06 - .56 * i / n), .025 * (1 if i % 2 else -1)) for i in range(n + 1)]
            V = [(x, 0, z) for x, z in pr] + [(x * 1.02, H - .1, z) for x, z in pr]
            F = [(i, i + 1, i + n + 2, i + n + 1) if s < 0 else (i + 1, i, i + n + 1, i + n + 2) for i in range(n)]
            parts.append(quads(V, F, P('berry'), smooth=10).move(0, .36, z0 + D / 2 - .10).sway(1.8, .3, .3))
        val = [extrude([(math.cos(a) * .165, -math.sin(a) * .15) for a in np.linspace(0, math.pi, 7)], .05, P('red') if i % 2 else P('mustard'), b=0).move(-W / 2 + .165 + i * .328, .34 + H - .06, z0 + D / 2 + .01) for i in range(7)]
        parts += val
        moon = disc(.20, .02, 'gold', 14, 0).move(.32, 1.42, z0 - D / 2 + .05).glow(.2)
        parts += [moon, extrude([(-.5, 0), (.5, 0), (.36, .26), (.1, .16), (-.12, .36), (-.34, .2)], .03, P('leaf_d'), b=0).move(-.3, .36, z0 - D / 2 + .1), extrude([(-.5, 0), (.5, 0), (.3, .18), (0, .28), (-.3, .14)], .03, P('teal'), b=0).move(.45, .36, z0 - D / 2 + .16)]
        for i in range(5):
            parts.append(ball(.045, P('warm'), 6, 4).glow(.15 + i * .17).move(-.8 + i * .4, .40, z0 + .88))
        for j, z in enumerate((.68, 1.02)):
            parts.append((box(1.9 - .2 * (1 - j), .06, .18, P('white'), b=.015).move(0, .20, 0) + join([ball(.022, P('ink'), 4, 2).move(-.8 + k * .32, .27, .02) for k in range(6)]) + box(.05, .2, .14, P('ink'), b=0).move(-.6, 0, 0) + box(.05, .2, .14, P('ink'), b=0).move(.6, 0, 0)).move(0, .10, z))
        mask = ball(.2, P('gold'), 12, 8, sz=.35, sy=1.15).gloss(1) + ball(.035, P('ink'), 6, 4, sz=.5).move(-.07, .05, .065) + ball(.035, P('ink'), 6, 4, sz=.5).move(.07, .05, .065) + tube([(-.08, -.05, .06), (0, -.10, .062), (.08, -.05, .06)], .014, 4, P('ink'))
        parts += [mask.move(0, .34 + H + .12, z0 + D / 2), greens(41, [(1.35, 1.15, 'f'), (-1.35, 1.15, 'f'), (1.4, -.6, 't')])]
        if t >= 2:
            for s in (-1, 1):
                parts += [matchstick(1.55, .04, head='mustard').move(s * 1.26, .08, .86), (thimble(.12, .17, 'brass').rx(125) + ball(.07, P('warm'), 7, 5).glow(.05).move(0, -.04, .06)).move(s * 1.26, 1.56, .82)]
            parts += [banner((-1.26, 1.62, .86), (1.26, 1.62, .86), .30, 11, ('mustard', 'cream', 'red', 'sky'), .15), flowerbox(.5, 'red', 4).move(-.86, .30, .28)]
            parts.append(extrude([(-.8, 0), (.8, 0), (.66, .22), (.3, .32), (0, .42), (-.3, .32), (-.66, .22)], .06, P('red'), b=.015).move(0, .34 + H, z0 + D / 2 - .06))
        if t >= 3:
            for i in range(9):
                a = math.pi * i / 8
                parts.append(ball(.05, P('warm'), 6, 4).glow(.1 + i * .09).move(math.cos(a) * .86, .40 + H + math.sin(a) * .56, z0 + D / 2 + .02))
            star = extrude([(math.cos(math.radians(90 + 36 * i)) * (.22 if i % 2 == 0 else .095), math.sin(math.radians(90 + 36 * i)) * (.22 if i % 2 == 0 else .095)) for i in range(10)], .06, P('gold'), b=.01).gloss(1)
            parts += [star.move(0, .34 + H + .62, z0 + D / 2 - .02), flag(.6, 'mustard').move(-W / 2, .34 + H, z0), flag(.6, 'mustard').move(W / 2, .34 + H, z0), box(.5, .62, .5, P('red'), b=.03).move(1.02, .08, 1.0) + awning(.6, .2, .1, ('mustard', 'cream'), 4).move(1.02, .74, 1.24) + window(.10, glow=.7, cross=False).move(1.02, .46, 1.255)]
        out.append(join(parts))
    return out


def paper_boat(s=1.0, color='white', flagc='red'):
    c = P(color)
    V = [(-.62, .34, 0), (.62, .34, 0), (-.34, 0, 0), (.34, 0, 0), (0, .26, .26), (0, .26, -.26), (0, .72, 0), (-.30, .24, .0), (.30, .24, 0), (0, .02, .10), (0, .02, -.10)]
    F = [(0, 2, 9, 4), (4, 9, 3, 1), (1, 3, 10, 5), (5, 10, 2, 0), (2, 10, 3, 9), (7, 4, 6), (4, 8, 6), (8, 5, 6), (5, 7, 6), (0, 4, 7), (4, 1, 8), (0, 7, 5), (5, 8, 1)]
    g = quads(V, F, c, smooth=8)
    return (g + tube([(0, .68, 0), (0, .98, 0)], .012, 4, P('wood_d')) + quads([(0, .98, 0), (.22, .90, 0), (0, .82, 0)], [(0, 1, 2), (2, 1, 0)], P(flagc))).scale(s)


@model('harbor', 'civic')
def harbor():
    """Built at the pond shore: +Z looks at the water, planks run over it."""
    out = []
    for t in (1, 2, 3):
        parts = []
        for i in range(9):
            parts.append(popsicle(1.5 + .06 * (i % 3), .27, .05, 'wood_l' if i % 2 else 'wood').ry((i % 3 - 1) * 1.5).move(0, .26, .55 + i * .30))
        for z in (.6, 1.6, 2.6, 3.1):
            for s in (-1, 1):
                parts.append(matchstick(.98 if z > 2 else .62, .05, burnt=(z > 2.8)).move(s * .72, -.52, z))
        hut = box(1.5, 1.0, 1.15, P('cream'), b=.05) + box(1.56, .30, 1.21, P('blue'), b=.02) + door(.42, .72, 'red').move(-.32, .04, .585) + arch_window(.30, .40, glow=.4).move(.36, .56, .585) + window(.14, glow=.6).ry(90).move(.765, .60, 0)
        rf = [box(1.12, .08, 1.5, P('red'), b=.02, base=False).rz(-s * 34).move(s * .42, 1.24, 0) for s in (-1, 1)] + [extrude([(-.74, 0), (.74, 0), (0, .50)], 1.08, P('cream'), b=0).move(0, .98, 0)]
        parts += [(hut + join(rf) + torus(.17, .05, P('red'), 14, 6).move(0, 1.18, .60)).move(-.55, .02, -.50), box(1.9, .10, 1.5, P('stone'), b=.03).move(-.45, 0, -.40)]
        parts += [barrel(.17, .34).move(.62, .05, .20), crate(.32, .2, 'orange', seed=1).move(.95, .05, -.05), greens(43, [(-1.5, .2, 't'), (1.3, -.5, 'f')])]
        cr = box(.10, 1.5, .10, P('wood_d'), b=0) + box(.08, .08, 1.15, P('wood_d'), b=0).move(0, 1.42, .38) + tube([(0, 1.42, .88), (0, .92, .88)], .012, 4, P('cream')) + (torus(.07, .02, P('iron'), 10, 4).move(0, .84, .88) + crate(.26, .17, 'mustard', seed=4).move(0, .56, .88)).anim(BOB, amp=.12)
        parts.append(cr.move(.60, .28, 1.55).ry(0))
        if t >= 2:
            lh = lathe([(.42, 0), (.37, .30), (.33, .60), (.295, .90), (.265, 1.20), (.24, 1.5)], 14, P('white'), cols=[P('white'), P('red'), P('white'), P('red'), P('white')], smooth=50)
            lh += cyl(.34, .06, P('ink'), 14, b=.01).move(0, 1.50, 0) + cyl(.20, .30, P('warm'), 12, b=0).glow(.03).move(0, 1.56, 0) + lathe([(.30, 0), (.10, .20), (0, .26)], 12, P('red'), smooth=40).move(0, 1.86, 0) + door(.24, .42, 'blue', step=False).move(0, .02, .38)
            parts.append(lh.move(1.18, .02, -.72))
            parts += [banner((-1.2, 1.12, .12), (.60, 1.60, 1.5), .22, 8, ('blue', 'white', 'red')), lantern(.24).move(-.72, .40, 2.6)]
        if t >= 3:
            wh = torus(.26, .035, P('wood_d'), 16, 5) + join([box(.03, .62, .03, P('wood_l'), b=0, base=False).rz(i * 45) for i in range(4)]) + ball(.06, P('brass'), 7, 5).gloss(1)
            parts += [wh.move(-.55, 1.72, .30), flag(.8, 'blue').move(-.55, 1.72, -.6), crate(.34, .22, 'berry', seed=8).move(-.42, .31, 1.3), sack(.17, 'paper', 'blue', 8).move(-.45, .31, 1.78), barrel(.16, .32, 'teal').move(.45, .31, 2.4)]
        out.append(join(parts))
    return out


def P2(n):
    return hx(P(n))


@model('boat', 'civic', ground=False)
def boat():
    return {'white': paper_boat(1.5, 'white', 'red'), 'blue': paper_boat(1.5, 'sky', 'mustard'), 'news': paper_boat(1.7, 'paper', 'teal')}


@model('cable_tower', 'civic')
def cable_tower():
    """Spool pylon of the walnut cableway; the rope passes at y = 5.2."""
    parts = [cyl(.62, .10, P('stone'), 14, b=.03)]
    for i, (c, r) in enumerate((('red', .46), ('teal', .42), ('mustard', .38), ('blue', .34))):
        parts.append(spool(r, 1.12, c, .8).move(0, .08 + i * 1.10, 0))
    parts += [box(1.5, .10, .16, P('wood_d'), b=.02).move(0, 4.52, 0), tube([(0, 4.4, 0), (0, 5.0, 0)], .07, 6, P('wood'))]
    for s in (-1, 1):
        parts.append((torus(.24, .05, P('brass'), 16, 5) + cyl(.20, .06, P('copper'), 12, b=0).rx(90).move(0, 0, -.03)).gloss(1).move(s * .62, 5.0, 0).anim(SPIN_Z, (s * .62, 5.0, 0), 2.0) + box(.05, .5, .05, P('iron'), b=0).move(s * .62, 4.55, -.10))
    parts += [lantern(.26).move(0, 5.0, 0), flag(.7, 'red').move(0, 5.2, 0), door(.34, .60, 'cream').move(0, .10, .44), window(.09, glow=.4, cross=False).move(0, 1.75, .37), window(.09, glow=.7, cross=False).move(0, 2.85, .34), greens(47, [(.7, .4, 'f'), (-.7, .3, 't')])]
    return join(parts)


@model('gondola', 'civic', ground=False)
def gondola():
    """Walnut shell cabin, rope at the origin."""
    sh = lathe([(0, 0), (.26, .03), (.42, .16), (.48, .34)], 18, '#c79560', smooth=60, wob=lambda a, y: 1 + .05 * math.sin(a * 6) * math.sin(y * 20 + 1)).scale(1.25, 1, 1)
    inn = lathe([(0, .10), (.30, .14), (.45, .34)], 16, '#7a5233', smooth=60)
    inn = Geo(inn.P[:, ::-1], -inn.N[:, ::-1], inn.C[:, ::-1]).scale(1.25, 1, 1)
    parts = [sh.move(0, -1.30, 0), inn.move(0, -1.30, 0), torus(.47, .03, '#e2b987', 18, 5).rx(90).scale(1.25, 1, 1).move(0, -.96, 0)]
    for s in (-1, 1):
        parts.append(tube([(s * .56, -.96, 0), (s * .40, -.42, 0), (0, -.12, 0)], .022, 5, P('wood_d'), round_caps=False))
    parts += [umbrella(.62, -.46, ('red', 'cream'), 8, pole=False), tube([(0, -.22, 0), (0, .04, 0)], .03, 5, P('iron')), torus(.08, .025, P('brass'), 10, 4).move(0, .04, 0).gloss(1), crate(.24, .16, 'mustard', seed=3).move(.28, -1.14, 0)]
    return join(parts)
