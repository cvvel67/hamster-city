"""Workshops: coffee-grinder mill, sharpener sawmill, spool spinnery, flowerpot kiln, toaster bakery, sewing-machine tailor,
jam jar, gramophone pottery, light-bulb lanterns, cake-stand patisserie, music-box pralines, block toy shop."""
from hc.kit import *
import numpy as np
from hc.registry import model
from .homes import chimney, greens
from .civic import umbrella, gear, flag, disc, banner, stall
from .raw import log_pile, crane, strawberry, shard


@model('mill', 'craft')
def mill():
    out = []
    for t in (1, 2, 3):
        parts = [box(1.90, .16, 1.90, P('wood_d'), b=.03), box(1.60, .92, 1.60, P('wood'), b=.05).move(0, .14, 0), box(1.80, .10, 1.80, P('wood_l'), b=.03).move(0, 1.04, 0)]
        for x in (-.4, 0, .4):
            parts.append(box(.02, .84, .02, P('wood_d'), b=0).move(x, .18, .80))
        dr = box(.62, .24, .10, P('wood_l'), b=.02) + ball(.05, P('brass'), 7, 5).gloss(1).move(0, .12, .08)
        parts += [dr.move(.34, .62, .80), door(.40, .66, 'teal').move(-.36, .10, .81), window(.14, glow=.4).ry(90).move(.81, .62, .2), window(.14, glow=.7).ry(90).move(.81, .62, -.36)]
        hop = lathe([(.42, 0), (.40, .10), (.66, .52), (.70, .58), (.62, .58), (.40, .30), (0, .26)], 22, P('brass'), cols=[P('brass'), P('copper'), light(P('brass'), .15), P('brass'), dark(P('brass'), .1), P('soil')], smooth=46).gloss(1)
        parts.append(hop.move(0, 1.14, 0))
        for i in range(7):
            a = i * 2.4
            parts.append(ball(.075, mix(P('straw'), P('mustard'), i / 7), 6, 4, sz=1.4).ry(i * 50).move(math.cos(a) * .24 * math.sqrt(i / 7) * 1.5, 1.50 + .04 * (i % 2), math.sin(a) * .24 * math.sqrt(i / 7) * 1.5))
        cr = tube([(0, 1.42, 0), (0, 1.98, 0)], .05, 6, P('iron')) + tube(spline([(0, 1.96, 0), (.32, 2.04, 0), (.70, 1.90, 0), (.84, 1.92, 0)], 3), .045, 6, P('iron')) + lathe([(.03, 0), (.10, .06), (.11, .16), (.06, .24), (0, .25)], 10, P('red'), smooth=60).gloss(.6).move(.84, 1.94, 0) + ball(.08, P('brass'), 8, 6).gloss(1).move(0, 2.0, 0)
        parts += [cr.anim(SPIN_Y, (0, 0, 0), 1.7), sack(.22, 'paper', 'mustard', 1).move(1.10, 0, .70), sack(.18, 'paper', 'mustard', 2).move(1.18, 0, .28), greens(83, [(-1.12, .85, 'f'), (-1.1, -.6, 't')])]
        if t >= 2:
            sail = join([(box(.06, .78, .03, P('wood_l'), b=0) + quads([(.03, .14, .02), (.32, .18, .05), (.30, .76, .02), (.03, .78, .02)], [(0, 1, 2, 3), (3, 2, 1, 0)], P('cream' if k % 2 else 'red'))).rz(k * 90) for k in range(4)])
            tw = lathe([(.46, 0), (.40, .9), (.33, 1.95)], 12, P('cream'), smooth=40) + lathe([(.46, 0), (.40, .06), (.10, .40), (0, .43)], 12, P('red'), smooth=40).move(0, 1.92, 0) + window(.11, glow=.5).rx(-3).move(0, 1.36, .365) + tube([(0, 1.86, .28), (0, 1.86, .54)], .04, 5, P('wood_d'))
            parts += [(tw + sail.move(0, 1.86, .52).anim(SPIN_Z, (0, 1.86, .52), 1.0) + ball(.06, P('brass'), 7, 5).gloss(1).move(0, 1.86, .56)).ry(30).move(-1.06, 0, -.92)]
            parts += [awning(.62, .28, .10, ('teal', 'cream'), 5).move(-.36, .92, .80), lantern(.18).move(-.02, .62, .90)]
        if t >= 3:
            jar = lathe([(.34, 0), (.38, .06), (.38, .86), (.30, .98), (.32, 1.04)], 16, P('straw'), cols=[P('straw'), P('straw'), P('glass'), P('glass')], smooth=50).gloss(1) + cyl(.34, .10, P('teal'), 14, b=.02).move(0, 1.02, 0)
            sh = tube([(0, 1.0, 0), (-.30, 1.28, .05), (-.62, 1.38, .1)], .07, 7, P('tin'), round_caps=False).gloss(.9)
            parts += [(jar + sh).move(1.06, 0, -.72), gear(.24, 10, .07, 'copper').move(.0, .62, .84).anim(SPIN_Z, (0, .62, .84), 1.7) if False else gear(.20, 9, .06, 'copper').ry(90).move(.80, .98, -.10), banner((-.9, 1.30, .9), (.9, 1.30, .9), .16, 7), flowerbox(.42, 'wood_l', 3).move(.34, .34, .82)]
        out.append(join(parts))
    return out


@model('sawmill', 'craft')
def sawmill():
    out = []
    for t in (1, 2, 3):
        # sharpener wedge: extruded side profile along Z
        body = extrude([(-.86, 0), (.86, 0), (.86, .98), (.52, 1.10), (-.62, .70), (-.86, .62)], 1.16, P('tin'), b=.05).gloss(1)
        parts = [box(2.6, .08, 2.0, P('sand'), b=.03), body.move(-.10, .08, -.10)]
        for z in (-.50, -.28, .10, .32):
            parts.append(box(.9, .03, .05, P('tin_d'), b=0).move(-.1, .12, z).move(0, 0, 0) if False else tube([(-.80, .12, .50), (-.80, .60, .50)], .02, 4, P('tin_d')) if z == -.5 else box(.10, .66, .02, P('tin_d'), b=0).move(-.55 + z, .16, .49))
        bl = box(.98, .04, .62, light(P('tin'), .3), b=.01).gloss(1).rz(19.3).move(-.04, 1.03, -.16)
        sc = cyl(.09, .05, P('brass'), 10, b=.01).gloss(1).rz(19).move(-.06, 1.05, -.16)
        parts += [bl, sc]
        pc = pencil(1.25, .20, 'mustard', False).rz(90)          # tip points to -X, into the sharpener
        parts.append(pc.move(2.02, .56, -.12).anim(SPIN_X, (0, .56, -.12), 2.6))
        parts += [join([matchstick(.42, .04, burnt=True).move(1.36, .06, z) for z in (-.36, .12)]), box(.12, .05, .62, P('wood'), b=0).move(1.36, .34, -.12)]
        for i in range(4):     # fan-shaped shavings
            a0 = i * 70
            V = [(0, .06, 0)] + [(math.cos(math.radians(a)) * (.24 + .02 * (k % 2)), .02 + .05 * (k % 2), math.sin(math.radians(a)) * (.24 + .02 * (k % 2))) for k, a in enumerate(range(0, 200, 25))]
            sh = quads(V, [(0, k + 1, k) if False else (0, k, k + 1)[::-1] for k in range(1, 8)], P('wood_l'), smooth=20)
            sh.paint(lambda p, n, q: np.where(np.hypot(p[:, 0:1], p[:, 2:3]) > .20, P2('mustard'), q))
            parts.append((sh + quads(V, [(0, k, k + 1) for k in range(1, 8)], P('wood'), smooth=20)).rx(-14 + i * 9).ry(a0).move(-1.02 + .1 * (i % 2), .06 + .07 * (i // 2), .55 - i * .16))
        parts += [door(.36, .58, 'red', step=False).move(.44, .10, .49), window(.12, glow=.5).move(.02, .56, .49), log_pile(3, .8, .08).move(.60, .08, .82).move(0, 0, 0), greens(89, [(-1.2, .9, 'f'), (1.25, -.85, 't')])]
        if t >= 2:
            sw = disc(.34, .03, 'tin', 24, 0).gloss(1) + join([extrude([(-.05, 0), (.05, 0), (.03, .08)], .03, P('tin'), b=0).move(0, .32, .015).rz(k * 24) for k in range(15)]) + disc(.08, .05, 'red', 10, 0)
            tb = box(1.0, .06, .52, P('wood_l'), b=.01).move(0, .36, 0) + join([matchstick(.36, .03, burnt=True).move(x, 0, z) for x in (-.42, .42) for z in (-.18, .18)])
            parts += [(tb + sw.move(0, .42, 0).anim(SPIN_Z, (0, .42, 0), 5.0) + box(.62, .07, .20, P('wood'), b=0).move(-.24, .42, -.10)).ry(8).move(-.72, .06, .92) if t < 3 else (tb + sw.move(0, .42, 0).anim(SPIN_Z, (0, .42, 0), 5.0) + box(.62, .07, .20, P('wood'), b=0).move(-.24, .42, -.10)).ry(8).move(-.72, .06, .92), chimney(.40, 1.10, -.45, .46, .09, 'copper'), lantern(.18).move(.76, .66, .58)]
        if t >= 3:
            rl = box(2.3, .05, .46, P('mustard'), b=.01) + join([box(.012, .012, .10 if k % 5 else .20, P('ink'), b=0).move(-1.1 + k * .1, .05, .16) for k in range(23)])
            parts += [rl.move(-.05, 1.62, -.78), matchstick(1.60, .045).move(-1.02, .04, -.84), matchstick(1.60, .045).move(.92, .04, -.84), box(1.1, .20, .36, P('wood_l'), b=.01).move(-.40, 1.67, -.78), gear(.26, 10, .07, 'brass').move(-.62, .52, .52).anim(SPIN_Z, (-.62, .52, .52), 2.6), gear(.17, 8, .07, 'copper').move(-.98, .78, .52).anim(SPIN_Z, (-.98, .78, .52), -3.7), flag(.55, 'red').move(.92, 1.62, -.84)]
        out.append(join(parts))
    return out


def P2(n):
    return hx(P(n))


@model('spinnery', 'craft')
def spinnery():
    out = []
    for t in (1, 2, 3):
        parts = [cyl(1.38, .07, P('stone'), 20, b=.03), spool(.66, 1.42, 'teal', .85).move(-.52, .06, -.24)]
        parts += [door(.42, .68, 'mustard').move(-.52, .18, .37), lathe([(.80, 0), (.72, .07), (.30, .42), (.10, .52), (0, .54)], 16, P('red'), smooth=30, wob=lambda a, y: 1 + .03 * math.cos(a * 8)).move(-.52, 1.46, -.24), button(.16, .05, 'mustard').move(-.52, 1.96, -.24), window(.13, glow=.4).move(-.52, .98, .36).ry(0)]
        bob = spool(.42, .92, 'rose', .95).anim(SPIN_Y, (0, 0, 0), 2.6)
        parts += [bob.move(.72, .16, .02), cyl(.52, .10, P('wood_d'), 16, b=.02).move(.72, .06, .02), tube([(.72, 1.06, .02), (.72, 1.30, .02)], .04, 6, P('iron'))]
        parts.append(tube(sag_pts((.32, .72, .10), (-.02, .95, .06), .04, 5), .014, 4, P('rose'), round_caps=False))
        yb = ball(.20, P('mustard'), 12, 8) + join([torus(.198, .022, dark(P('mustard'), .1 * (k % 2)), 14, 4).rx(k * 47).ry(k * 61) for k in range(5)])
        parts += [yb.move(.92, .22, .92), yb.c().col(P('sky')).scale(.82).move(.55, .18, 1.12), crate(.34, .2, 'white', seed=2).move(-.98, .05, .82), greens(97, [(-1.32, .2, 't'), (1.3, .5, 'f')])]
        if t >= 2:
            parts += [spool(.46, 1.02, 'mustard', .85).move(.52, .06, -.92), lathe([(.56, 0), (.50, .05), (.14, .32), (0, .35)], 14, P('teal'), smooth=30).move(.52, 1.06, -.92), window(.11, glow=.6).move(.52, .62, -.50), awning(.62, .28, .10, ('red', 'cream'), 5).move(-.52, .96, .36) if t < 9 else None]
            nd = tube([(0, 0, 0), (0, 1.9, 0)], [.02, .035], 6, P('tin')).gloss(1) + torus(.06, .018, P('tin'), 10, 4).scale(.7, 1.6, 1).move(0, 1.98, 0).gloss(1)
            parts += [nd.rz(-12).move(-1.10, .02, -.62), lantern(.18).move(-.18, .72, .50)]
            parts = [p for p in parts if p is not None]
        if t >= 3:
            parts += [laundry((.72, 1.34, .02), (1.30, 1.22, 1.02), ('rose', 'sky', 'mustard'), .10, .24), matchstick(1.24, .03).move(1.30, 0, 1.02)]
            wh = torus(.40, .04, P('wood_l'), 22, 6) + join([box(.03, .80, .03, P('wood'), b=0, base=False).rz(k * 30) for k in range(6)]) + ball(.07, P('brass'), 8, 6).gloss(1)
            st = wh.move(0, .52, 0).anim(SPIN_Z, (0, .52, 0), 2.2) + join([tube([(s * .22, 0, -.10), (0, .52, -.10)], .035, 5, P('wood_d')) for s in (-1, 1)]) + box(.62, .05, .30, P('wood'), b=.01).move(0, .04, -.05)
            parts += [st.ry(14).move(-.02, .05, 1.16), pencil(.01, .01).move(0, -5, 0) if False else button(.20, .05, 'rose').move(.12, .07, .74)]
        out.append(join(parts))
    return out


@model('kiln', 'craft')
def kiln():
    out = []
    for t in (1, 2, 3):
        pot = lathe([(.92, 0), (1.0, .04), (1.0, .26), (.90, .30), (.62, 1.36), (.58, 1.42), (.24, 1.42), (.22, 1.36), (0, 1.32)], 26, P('terra'), cols=[P('terra'), light(P('terra'), .06), dark(P('terra'), .06), P('terra'), dark(P('terra'), .04), light(P('terra'), .1), P('char'), P('char')], smooth=40)
        pot.paint(lambda p, n, q: q * (.90 + .16 * vnoise(p * 3.2, 8)[:, None]))
        parts = [cyl(1.28, .08, P('stone'), 20, b=.03), pot.move(-.14, .07, -.16)]
        mouth = extrude(arch_poly(.56, .58, 8), .10, P('char'), b=0) + tube([(-.28, 0, .06), (-.28, .30, .06)] + [(.28 * math.cos(a), .30 + .28 * math.sin(a), .06) for a in np.linspace(math.pi, 0, 8)] + [(.28, 0, .06)], .07, 6, P('stone'), round_caps=False)
        fire = join([flame(hh, .085, c, ph, (x, .01, .075)) for c, x, ph, hh in (('orange', -.12, .1, .34), ('mustard', .01, .4, .44), ('orange', .13, .8, .30))])
        parts += [(mouth + fire).rx(-6).move(-.14, .30, .76).move(0, -.18, .10), puffs(-.14, 1.62, -.16, 5, .17)]
        def bricks(n, w=4):
            return join([box(.24, .12, .15, mix(P('terra'), P('terra_d'), ((k * 7) % 5) * .2), b=0).move((k % w - (w - 1) / 2) * .26 + (.06 if (k // w) % 2 else 0), (k // w) * .125, 0) for k in range(n)])
        parts += [bricks(10).move(.72, .07, .92), bricks(6, 3).ry(60).move(1.12, .07, .20), log_pile(2, .55, .06).ry(90).move(-1.12, .07, .72), greens(101, [(-1.3, -.3, 't'), (.2, 1.28, 'f')])]
        if t >= 2:
            p2 = lathe([(.50, 0), (.54, .03), (.54, .16), (.48, .19), (.34, .80), (.32, .84), (.12, .84), (.11, .80), (0, .79)], 20, light(P('terra'), .08), smooth=40) + extrude(arch_poly(.30, .32, 6), .06, P('char'), b=0).move(0, .02, .50) + flame(.24, .07, 'orange', .6, (0, .03, .53)) + puffs(0, .96, 0, 4, .11)
            parts += [p2.ry(25).move(.92, .07, -.80), window(.12, glow=.5).rx(-15).move(-.14, 1.06, .56), lantern(.18).move(.36, .56, .72)]
        if t >= 3:
            rk = join([matchstick(1.15, .03, burnt=True).move(x, 0, z) for x in (-.36, .36) for z in (-.14, .14)]) + join([box(.82, .03, .36, P('wood_l'), b=0).move(0, y, 0) for y in (.24, .58, .92)]) + join([lathe([(.06, 0), (.09, .06), (.07, .14), (.08, .17)], 8, P(c), smooth=50).move(-.24 + (k % 3) * .24, .27 + (k // 3) * .34, 0) for k, c in enumerate(('terra', 'mustard', 'teal', 'cream', 'terra', 'sky', 'rose', 'terra', 'cream'))])
            parts += [rk.ry(80).move(-1.18, .05, -.60), chimney(-.14, 1.44, -.16, .42, .20, 'terra_d', False), banner((-.75, 1.2, .5), (1.0, .95, .1), .2, 7), umbrella(.55, 1.05, ('orange', 'cream'), 8).move(.82, .05, 1.0) if False else barrel(.17, .34, 'teal').move(-.72, .07, 1.05)]
        out.append(join(parts))
    return out


def bread(L=.5, w=.16, color='#d99a4e'):
    g = ball(w, color, 12, 6, sy=.72, sz=1.0).scale(L / (2 * w), 1, 1)
    return g + join([box(.03, .03, w * 1.2, '#f3cf95', b=0, base=False).ry(24).move(x * L * .5, w * .66, 0) for x in (-.45, 0, .45)])


def toast(w=.62, h=.66, t=.16):
    r = w * .26
    pts = [(-w / 2 + .04, 0), (w / 2 - .04, 0), (w / 2 - .02, h * .58)] + [(w / 2 - r + r * 1.12 * math.cos(a), h - r + r * math.sin(a)) for a in np.linspace(-.5, math.pi / 2, 5)] + [(-w / 2 + r - r * 1.12 * math.cos(a), h - r + r * math.sin(a)) for a in np.linspace(math.pi / 2, -.5, 5)] + [(-w / 2 + .02, h * .58)]
    g = extrude(pts, t, '#c9843f', b=.02)
    inn = extrude([(x * .84, .04 + y * .88) for x, y in pts], t + .012, '#f2cf93', b=0)
    return g + inn


@model('bakery', 'craft')
def bakery():
    out = []
    for t in (1, 2, 3):
        W, H, D = 2.10, 1.22, 1.24
        prof = [(D / 2 - .16, 0), (D / 2, .14), (D / 2, H - .26), (D / 2 - .10, H - .08), (D / 2 - .28, H), (-D / 2 + .28, H), (-D / 2 + .10, H - .08), (-D / 2, H - .26), (-D / 2, .14), (-D / 2 + .16, 0)]
        body = extrude(prof, W, P('tin'), b=.05, smooth=60).ry(90).gloss(1)
        body.paint(lambda p, n, q: np.clip(q * (.90 + .22 * np.clip(p[:, 1:2] / H, 0, 1)), 0, 1))
        parts = [box(2.5, .08, 2.1, P('stone'), b=.03), box(W + .06, .14, D + .04, P('ink'), b=.03).move(0, .06, -.14), body.move(0, .18, -.14)]
        for s in (-1, 1):
            parts.append(extrude([(z * 1.03, y * 1.02) for z, y in prof], .08, P('red'), b=.02, smooth=60).ry(90).gloss(.6).move(s * (W / 2 + .02), .17, -.14))
        for z in (-.38, .10):
            parts.append(box(1.44, .03, .24, P('ink'), b=0).move(0, H + .175, z))
            parts.append(toast(.98, .74, .15).move(0, H - .30, z).anim(POP, amp=.34, phase=.1 if z < 0 else .55))
        lv = box(.05, .56, .10, P('ink'), b=0).move(W / 2 + .07, .48, .12) + box(.16, .10, .24, P('ink'), b=.03).move(W / 2 + .16, .92, .12) + cyl(.12, .08, P('mustard'), 12, b=.01).rz(-90).move(W / 2 + .06, .42, -.40)
        parts += [lv, door(.48, .80, 'wood', 'cream').move(-.48, .08, .50), arch_window(.52, .50, glow=.32).move(.42, .70, .50), awning(1.96, .46, .17, ('red', 'cream'), 10).move(0, 1.24, .48)]
        parts += [crate(.34, .16, None).move(.42, .08, .92), bread(.30, .08).ry(20).move(.36, .24, .90), bread(.30, .08).ry(-14).move(.48, .30, .95), hang_sign(.42, .28, 'cream', bread(.30, .075).rx(0)).move(-1.08, 1.02, .62).ry(0), greens(103, [(-1.22, .82, 'f'), (1.25, .7, 't')])]
        if t >= 2:
            parts += [chimney(-.78, 1.30, -.50, .60, .12, 'terra', True, .15), flowerbox(.52, 'cream', 6).move(.42, .36, .54), lantern(.2).move(-.10, .74, .58)]
            cs = cyl(.05, .30, P('white'), 8, b=0) + lathe([(.28, 0), (.32, .03), (.30, .05), (0, .04)], 16, P('white'), smooth=50).move(0, .28, 0).gloss(.6) + bread(.24, .07).move(-.08, .36, .05) + bread(.22, .06).ry(70).move(.10, .35, -.02)
            parts += [box(.62, .36, .40, P('teal'), b=.03).move(1.02, .06, .92).move(.08, 0, 0), cs.scale(.9).move(1.10, .42, .92)]
        if t >= 3:
            pz = tube(spline([(0, .02, 0), (-.24, .20, .03), (-.30, .46, 0), (-.10, .56, 0), (.12, .34, .04), (.26, .10, .03), (.02, .06, .05), (-.26, .10, .03), (-.12, .34, .04), (.10, .56, 0), (.30, .46, 0), (.24, .20, .03), (0, .02, 0)], 4), .062, 7, '#c9843f', round_caps=False).gloss(.5)
            parts += [(pz.scale(1.35) + tube([(0, -.3, 0), (0, .1, 0)], .03, 5, P('iron'))).move(.72, 1.66, .30), banner((-1.1, 1.42, .55), (1.12, 1.42, .55), .16, 9)]
            tb = cyl(.045, .30, P('wood'), 8, b=0) + button(.24, .05, 'red').move(0, .30, 0) + bread(.20, .06).move(0, .39, 0)
            parts += [umbrella(.52, .95, ('mustard', 'cream'), 8).move(-1.12, .02, 1.12), tb.move(-1.0, .02, 1.14)]
        out.append(join(parts))
    return out


@model('tailor', 'craft')
def tailor():
    out = []
    for t in (1, 2, 3):
        c = P('teal')
        parts = [box(2.40, .50, 1.30, P('wood'), b=.05).move(0, .04, 0), box(2.50, .10, 1.40, P('wood_l'), b=.03).move(0, .52, 0), box(2.44, .10, 1.34, P('wood_d'), b=.02)]
        parts.append(box(2.16, .12, .86, c, b=.04).gloss(.8).move(0, .60, -.08))
        arm = extrude([(.98, 0), (.98, 1.16), (.88, 1.30), (.60, 1.36), (-.62, 1.30), (-.92, 1.18), (-1.0, .98), (-1.0, .62), (-.66, .62), (-.62, .84), (.36, .90), (.46, .70), (.44, 0)], .52, c, b=.07, seg=2, smooth=60).gloss(.85)
        parts.append(arm.move(0, .70, -.08))
        gold = [tube([(.62, 1.55, .20), (.30, 1.72, .20), (-.10, 1.70, .20), (-.40, 1.80, .20)], .022, 5, P('gold')), ball(.05, P('gold'), 6, 4).move(-.40, 1.80, .19), ball(.05, P('gold'), 6, 4).move(.70, 1.18, .19), torus(.12, .02, P('gold'), 12, 4).move(.70, 1.40, .19)]
        parts += [join(gold).gloss(1)]
        wheel = torus(.30, .07, P('tin'), 20, 7).ry(90).gloss(1) + cyl(.09, .16, P('brass'), 10, b=.01).rz(90).move(.08, 0, 0) + join([box(.05, .56, .05, P('tin'), b=0, base=False).rx(k * 60) for k in range(3)])
        parts.append(wheel.move(1.12, 1.58, -.08).anim(SPIN_X, (1.12, 1.58, -.08), 3.0))
        nd = tube([(-.82, .74, -.06), (-.82, 1.34, -.06)], [.012, .035], 6, P('tin')).gloss(1)
        parts += [nd.anim(NEEDLE, (0, 0, 0), .26), box(.24, .03, .16, P('tin'), b=0).move(-.82, .73, -.02).gloss(1)]
        cl = quads([(-1.20, .725, .30), (-.10, .725, .24), (-.06, .725, -.40), (-1.16, .725, -.36), (-1.24, .58, .66), (-.14, .56, .72), (-1.26, .22, .78), (-.18, .16, .80)], [(0, 1, 2, 3), (0, 4, 5, 1), (4, 6, 7, 5)], P('rose'), smooth=70)
        parts += [cl + join([lathe([(.05, 0), (0, .01)], 6, P('white'), smooth=80).rx(80).move(-1.05 + i * .24, .30 + .16 * (j % 2), .795 - .02 * (j % 2)) for i in range(4) for j in range(2)])]
        sp = spool(.13, .30, 'red', .9).move(.30, 2.05, -.08) + tube(sag_pts((.24, 2.24, -.08), (-.80, 1.86, -.06), .04, 5), .008, 3, P('red'), round_caps=False)
        parts += [sp, door(.38, .50, 'berry', step=False).move(.52, .05, .66), window(.11, glow=.3).move(.98, .30, .66), window(.11, glow=.6).ry(90).move(1.21, .32, .1), greens(107, [(1.28, .9, 'f'), (-1.35, -.4, 't')])]
        if t >= 2:
            tm = ball(.26, P('red'), 14, 8, sy=.72).gloss(.4) + leaf(.24, .12, P('leaf_d'), n=2).rx(-10).move(0, .17, 0) + leaf(.24, .12, P('leaf_d'), n=2).rx(-10).ry(120).move(0, .17, 0) + leaf(.24, .12, P('leaf_d'), n=2).rx(-10).ry(240).move(0, .17, 0) + join([(tube([(0, 0, 0), (0, .24, 0)], .008, 3, P('tin')) + ball(.028, P(k), 5, 3).move(0, .25, 0)).rz(a).move(math.sin(-a / 57) * .16, .12, .06) for k, a in (('mustard', 28), ('sky', -34), ('white', 4))])
            parts += [tm.move(.92, .20, 1.10), spool(.20, .40, 'mustard', .9).move(-.62, .02, 1.12), spool(.17, .34, 'blue', .9).move(-1.02, .02, 1.06), awning(.60, .26, .10, ('mustard', 'cream'), 5).move(.52, .62, .70) if False else lantern(.18).move(.84, .60, .74)]
        if t >= 3:
            mn = lathe([(.05, 0), (.05, .30), (.16, .34), (.22, .56), (.15, .74), (.20, .92), (.08, 1.02), (.06, 1.10), (0, 1.10)], 12, P('cream'), smooth=60) + lathe([(.24, .30), (.23, .54), (.165, .72), (.205, .90)], 14, P('plum'), smooth=60) + lathe([(.42, .16), (.24, .52)], 14, P('plum'), smooth=60) + cyl(.18, .04, P('wood_d'), 10, b=.01) + ball(.05, P('gold'), 6, 4).move(0, 1.13, 0)
            parts += [mn.move(-.05, .02, 1.18), laundry((.98, 2.0, -.35), (-1.0, 1.98, -.35), ('sky', 'mustard', 'berry', 'mint', 'cream'), .06, .26), flag(.55, 'berry').move(-.62, 2.0, -.08), button(.24, .05, 'mustard').move(.42, .02, 1.12)]
        out.append(join(parts))
    return out


def jam_jar(r, h, fill, lid, seg=24):
    c, g = P(fill), hx(P('glass'))
    b = lathe([(r * .90, 0), (r, .07), (r, h * .16), (r, h * .74), (r * .99, h * .75), (r * .97, h * .84), (r * .78, h * .95), (r * .80, h)], seg, c, cols=[light(c, .1), c, c, light(c, .12), g, g, g], smooth=55).gloss(1)
    ld = lathe([(r * .92, 0), (r * .94, .03), (r * .92, .18), (r * .80, .22), (0, .24)], seg, P(lid), smooth=40)
    cloth = lathe([(r * 1.20, -.12), (r * .95, .06), (r * .93, .20), (r * .80, .245), (0, .262)], seg, P(lid), smooth=60, wob=lambda a, y: 1 + (.045 * math.sin(a * 11) if y < 0 else 0))
    cloth.paint(lambda p, n, q: np.where(((np.floor(np.arctan2(p[:, 0:1], p[:, 2:3]) * 5.7296 / 3) + np.floor(np.hypot(p[:, 0:1], p[:, 2:3]) * 6)) % 2) > .5, q, light(q, .62)))
    return b + (ld + cloth + tube([(math.cos(a) * r * .96, .05, math.sin(a) * r * .96) for a in np.linspace(0, 2 * math.pi, 14, endpoint=False)], .025, 4, P('cream'), closed=True)).move(0, h - .02, 0)


@model('jam_kitchen', 'craft')
def jam_kitchen():
    out = []
    for t in (1, 2, 3):
        parts = [cyl(1.36, .07, P('stone'), 20, b=.03), jam_jar(.86, 1.62, 'berry', 'red').move(-.12, .06, -.14)]
        for i in range(6):
            a = -50 + i * 62
            parts.append(ball(.05 + .02 * (i % 3), light(P('berry'), .3), 6, 4).move(0, .40, .87).ry(a).move(-.12, 0, -.14).anim(BUBBLE, (-.12 + .87 * math.sin(math.radians(a)), .40, -.14 + .87 * math.cos(math.radians(a))), .75, i / 6))
        lab = box(.02, .02, .02, P('cream'), b=0)
        parts += [door(.44, .74, 'leaf_d', 'cream').move(-.12, .07, .73), join([extrude(round_rect(.62, .36, .06), .02, P('cream'), b=0), strawberry(.10).move(0, .0, .03)]).move(-.12, 1.10, .735), window(.13, glow=.45).move(0, .72, .87).ry(58).move(-.12, 0, -.14), window(.13, glow=.75).move(0, .72, .87).ry(-58).move(-.12, 0, -.14)]
        parts += [crate(.36, .22, 'red', seed=1).move(.92, .06, .62), crate(.30, .18, 'berry', seed=2).move(.72, .06, 1.02), jam_jar(.5, .9, 'red', 'mustard', 12).scale(.30).move(1.14, .06, .20), greens(109, [(-1.3, .5, 'f'), (-1.1, .95, 't')])]
        if t >= 2:
            parts += [jam_jar(.50, .98, 'mustard', 'teal', 18).move(.82, .06, -.72), window(.10, glow=.5, cross=False).move(.82, .52, -.22), lantern(.18).move(.24, .72, .82), ladder(1.5, .24).rx(-8).move(-.86, .06, .72).ry(0)]
            parts += [awning(.70, .30, .11, ('red', 'cream'), 6).move(-.12, .90, .72)]
        if t >= 3:
            po = lathe([(.24, .10), (.34, .16), (.36, .44), (.38, .48), (.33, .48), (.31, .40), (0, .38)], 18, P('copper'), cols=[P('copper')] * 5 + [P('berry')], smooth=50).gloss(1) + tube([(.36, .40, 0), (.72, .46, 0)], .035, 6, P('wood_d')) + join([ball(.05, light(P('berry'), .2), 6, 4).move(x, .40, z).anim(BUBBLE, (x, .40, z), .22, k * .3) for k, (x, z) in enumerate(((.1, .05), (-.12, .08), (.02, -.14)))])
            parts += [(po + join([flame(.20, .06, 'orange', k * .3, (x, -.04, .10)) for k, x in enumerate((-.12, .02, .14))]) + join([pebble(.07, 'stone', k, res=.05).move(math.cos(k * 1.05) * .26, 0, math.sin(k * 1.05) * .26) for k in range(6)])).move(-.92, .06, 1.08), jam_jar(.34, .62, 'orange', 'red', 16).move(-1.02, .06, -.78), banner((-.95, 1.55, .35), (.95, 1.0, -.2), .2, 8, ('red', 'cream', 'mustard')), puffs(-.92, .72, 1.08, 3, .09)]
        out.append(join(parts))
    return out


@model('pottery', 'craft')
def pottery():
    """Gramophone: the turntable is the potter's wheel."""
    out = []
    for t in (1, 2, 3):
        parts = [box(2.20, .10, 1.90, P('wood_d'), b=.03), box(1.92, .70, 1.62, P('berry'), b=.05).gloss(.5).move(0, .08, 0), box(2.06, .10, 1.76, P('wood_l'), b=.03).move(0, .76, 0)]
        for x in (-.94, .94):
            for z in (-.79, .79):
                parts.append(ball(.09, P('brass'), 8, 6).gloss(1).move(x, .84, z))
        dsk = cyl(.66, .07, P('ink'), 28, b=0).gloss(.8) + join([torus(q, .010, P('char'), 24, 3).rx(90).move(0, .072, 0) for q in (.36, .48, .58)]) + cyl(.20, .075, P('mustard'), 16, b=0)
        vs = lathe([(.17, 0), (.27, .10), (.30, .26), (.20, .44), (.15, .52), (.20, .60), (.16, .60), (.12, .50), (0, .46)], 16, '#c9775a', cols=['#c9775a', '#d98a6c', '#c9775a', '#d98a6c', '#c9775a', '#d98a6c', P('terra_d'), P('char')], smooth=50, wob=lambda a, y: 1 + .015 * math.sin(a * 2))
        parts.append((dsk + vs.move(0, .07, 0)).move(-.20, .86, .16).anim(SPIN_Y, (-.20, 0, .16), 2.0))
        horn = lathe([(.07, 0), (.10, .34), (.20, .72), (.46, 1.08), (.80, 1.28), (.86, 1.30)], 18, P('brass'), smooth=60, wob=lambda a, y: 1 + .05 * math.cos(a * 9) * min(1, y)).gloss(1)
        inn = Geo(horn.P[:, ::-1].copy(), -horn.N[:, ::-1], np.clip(horn.C[:, ::-1] * .80, 0, 1)).scale(.97, 1, .97)
        neck = tube(spline([(.70, .84, -.62), (.78, 1.16, -.74), (.62, 1.46, -.84), (.44, 1.70, -.68)], 4), .075, 8, P('brass')).gloss(1)
        parts += [neck, (horn + inn).rx(34).ry(24).move(.46, 1.66, -.66)]
        arm = tube([(.62, 1.02, -.10), (.36, 1.10, .20), (.14, 1.02, .30)], .035, 6, P('tin')).gloss(1)
        parts += [arm, door(.40, .58, 'teal', 'brass', step=False).move(-.42, .10, .82), window(.13, glow=.35).move(.30, .46, .82), window(.13, glow=.65).ry(90).move(.97, .46, .1)]
        cr = tube([(0, 0, 0), (.24, 0, 0), (.24, .26, 0), (.40, .26, 0)], .035, 6, P('iron')) + ball(.06, P('wood_d'), 7, 5).move(.42, .26, 0)
        parts.append(cr.move(.96, .44, -.44).anim(SPIN_X, (.96, .44, -.44), 1.2))
        def pots(n, sc=1.0):
            return join([lathe([(.07, 0), (.12, .07), (.11, .18), (.07, .24), (.09, .28), (0, .25)], 10, P(c), smooth=55).scale(sc * (1 + .15 * (k % 2))).move((k % 3) * .28 - .28, 0, (k // 3) * .24) for k, c in enumerate(('terra', 'cream', 'mustard', 'sky', 'terra', 'rose')[:n])])
        parts += [pots(5).move(.72, 0, 1.12), greens(113, [(-1.25, .95, 'f'), (1.3, .2, 't')])]
        if t >= 2:
            parts += [join([matchstick(.9, .03, burnt=True).move(x, 0, 0) for x in (-.40, .40)]).move(-1.22, 0, .05) if False else (join([matchstick(.86, .03, burnt=True).move(x, 0, z) for x in (-.36, .36) for z in (-.12, .12)]) + join([box(.82, .03, .32, P('wood_l'), b=0).move(0, y, 0) for y in (.20, .58)]) + pots(3).move(0, .23, 0) + pots(3).ry(180).move(0, .61, 0)).ry(90).move(-1.24, .02, .0), lantern(.18).move(-.10, .56, .92), note((1.05, 2.35, .42), 0), note((.72, 2.5, .62), .5)]
        if t >= 3:
            parts += [lathe([(.40, 0), (.42, .06), (.36, .10), (.24, .62), (.10, .64)], 14, P('terra'), smooth=40).move(1.20, .02, -.98), chimney(1.20, .60, -.98, .22, .09, 'terra_d', True, .10), awning(.60, .28, .10, ('mustard', 'cream'), 5).move(-.42, .74, .84), pots(6, 1.15).move(-.42, 0, 1.28), banner((-.94, 1.0, .82), (.94, 1.0, .82), .13, 8), note((.95, 2.6, .30), .25)]
        out.append(join(parts))
    return out


def note(p, ph):
    g = ball(.07, P('ink'), 7, 4, sy=.75) + box(.02, .26, .02, P('ink'), b=0).move(.055, .02, 0) + box(.10, .04, .02, P('ink'), b=0).rz(-20).move(.10, .25, 0)
    return g.move(*p).anim(SMOKE, p, .45, ph)


@model('lantern_shop', 'craft')
def lantern_shop():
    out = []
    for t in (1, 2, 3):
        base = lathe([(.72, 0), (.76, .05), (.76, .30), (.70, .34), (.76, .38), (.76, .62), (.70, .66), (.74, .70), (.74, .90), (.66, .98)], 24, P('brass'), smooth=30).gloss(1)
        glass = lathe([(.64, 0), (.70, .12), (.98, .62), (1.02, .96), (.90, 1.34), (.62, 1.60), (.30, 1.72), (0, 1.75)], 26, '#fbe3a6', cols=['#f3cf7c', '#f8d98f', '#fbe3a6', '#fdebbd', '#fff3d2', '#fff8e4', '#fffdf4'], smooth=62).gloss(1).glow(.07)
        parts = [cyl(1.26, .08, P('stone'), 20, b=.03), base.move(0, .07, -.10), glass.move(0, 1.03, -.10)]
        fil = tube(spline([(-.22, 1.10, 0), (-.20, 1.72, 0), (-.10, 2.0, 0), (0, 1.74, 0), (.10, 2.0, 0), (.20, 1.72, 0), (.22, 1.10, 0)], 4), .03, 5, P('orange'))
        parts += [door(.44, .72, 'berry').move(0, .07, .62), window(.13, glow=.5).move(0, .56, .755).ry(60).move(0, 0, -.10), window(.13, glow=.3).move(0, .56, .755).ry(-60).move(0, 0, -.10)]
        for i in range(3):       # painted moon and stars on the glass
            st = extrude([(math.cos(math.radians(90 + 36 * k)) * (.13 if k % 2 == 0 else .055), math.sin(math.radians(90 + 36 * k)) * (.13 if k % 2 == 0 else .055)) for k in range(10)], .03, P('orange' if i != 1 else 'red'), b=0)
            parts.append(st.rx(-6 + 0 * i).move(0, 1.92 + .16 * (i % 2), 1.0).ry(-42 + i * 42).move(0, 0, -.10))
        pole = lambda x, z, h, c: matchstick(h, .035, head=c).move(x, 0, z)
        parts += [pole(-1.12, .86, 1.10, 'red'), pole(1.12, .86, 1.10, 'red'), tube(sag_pts((-1.12, 1.08, .86), (1.12, 1.08, .86), .22, 10), .010, 3, P('ink'), round_caps=False)]
        for i in range(5):
            q = (i + .5) / 5
            x, y = -1.12 + 2.24 * q, 1.08 - .22 * 4 * q * (1 - q)
            parts.append((lathe([(.05, 0), (.10, .04), (.11, .12), (.05, .20)], 8, P(('red', 'mustard', 'teal', 'orange', 'rose')[i]), smooth=60).glow(.1 + i * .16)).move(x, y - .22, .86).anim(SWAY, (x, y, .86), .5, i * .21))
        parts += [crate(.32, .2, 'mint', seed=1).move(-.86, .06, .52), greens(127, [(1.25, -.2, 't'), (-1.25, -.3, 'f')])]
        if t >= 2:
            parts += [box(.96, .06, .40, P('wood_l'), b=.015).move(0, .98, .72), fence(.96, .22, 5).move(0, 1.03, .88), join([lathe([(.13, 0), (.20, .08), (.21, .26), (.10, .40)], 10, P(c), smooth=60).glow(.2 + .2 * k).move(0, .02, 0) + cyl(.08, .06, P('ink'), 8, b=0).move(0, .40, 0) if False else (lathe([(.13, 0), (.20, .08), (.21, .26), (.10, .40)], 10, P(c), smooth=60).glow(.2 + .2 * k) + cyl(.08, .06, P('ink'), 8, b=0).move(0, .40, 0)).move(x, .06, z) for k, (c, x, z) in enumerate((('red', 1.02, .30), ('teal', 1.12, -.12), ('mustard', .92, -.62)))])]
        if t >= 3:
            cap = lathe([(.42, 0), (.38, .06), (.12, .30), (0, .33)], 14, P('teal'), smooth=40).move(0, 2.76, -.10) + ball(.07, P('gold'), 7, 5).gloss(1).move(0, 3.12, -.10)
            parts.append(cap)
            for i in range(8):
                a = 2 * math.pi * i / 8
                parts.append(tube([(math.cos(a) * .40, 2.74, math.sin(a) * .40 - .10), (math.cos(a) * 1.0, 2.36, math.sin(a) * 1.0 - .10)], .009, 3, P('ink'), round_caps=False))
                parts.append(lathe([(.04, 0), (.085, .04), (.085, .12), (.04, .17)], 7, P(('red', 'mustard', 'rose', 'teal')[i % 4]), smooth=60).glow(.05 + i * .11).move(math.cos(a) * 1.0, 2.16, math.sin(a) * 1.0 - .10))
            b2 = lathe([(.24, 0), (.26, .04), (.26, .24), (.22, .30)], 12, P('brass'), smooth=30).gloss(1) + ball(.36, '#fbe3a6', 14, 9, sy=1.1).gloss(1).glow(.33).move(0, .62, 0)
            parts.append(b2.move(-1.02, .05, -.62))
        out.append(join(parts))
    return out


def drip_layer(r, h, cake, cream, seg=24, seed=0):
    g = lathe([(r * .96, 0), (r, .04), (r, h * .42), (r, h * .56), (r * .99, h)], seg, P(cake), cols=[dark(hx(P(cake)), .1), hx(P(cake)), hx(P('cream')), hx(P(cake))], smooth=30)
    top = lathe([(r * 1.03, h * .62), (r * 1.06, h * .86), (r * 1.0, h * 1.05), (0, h * 1.07)], seg, P(cream), smooth=60).gloss(.5)
    dr = []
    for i in range(int(r * 12)):
        a = 2 * math.pi * i / int(r * 12)
        L = h * (.18 + .30 * abs(math.sin(i * 2.3 + seed)))
        dr.append(tube([(math.sin(a) * r * 1.02, h * .84, math.cos(a) * r * 1.02), (math.sin(a) * r * 1.03, h * .66 - L, math.cos(a) * r * 1.03)], .062, 6, P(cream)).gloss(.5))
    return g + top + join(dr)


@model('patisserie', 'craft')
def patisserie():
    out = []
    for t in (1, 2, 3):
        pl = lathe([(.46, 0), (.40, .05), (.20, .14), (.18, .24), (.50, .32), (1.30, .36), (1.34, .42), (1.24, .44), (0, .42)], 30, P('white'), smooth=50, wob=lambda a, y: 1 + (.02 * math.cos(a * 15) if y > .3 else 0)).gloss(.7)
        parts = [cyl(.72, .07, P('stone'), 16, b=.03), pl.move(0, .05, -.04)]
        parts.append(drip_layer(.94, .74, '#e8b777', 'rose', 26, 1).move(0, .47, -.04))
        parts.append(drip_layer(.64, .56, '#a9714a', 'cream', 20, 4).move(0, 1.26, -.04))
        ch = ball(.17, P('red'), 12, 8).gloss(1).move(0, 2.02, -.04) + tube([(0, 2.14, -.04), (.05, 2.34, -.02), (.16, 2.44, 0)], .016, 5, P('leaf_d')) + kite(.18, .10, 'leaf', .4).ry(70).move(.12, 2.40, 0)
        parts.append(ch)
        for i in range(8):
            a = 2 * math.pi * i / 8
            parts.append(lathe([(.10, 0), (.09, .05), (.05, .11), (0, .17)], 7, P('white'), smooth=60).move(math.sin(a) * .78, 1.25, math.cos(a) * .78 - .04))
        for i in range(6):
            a = 2 * math.pi * (i + .5) / 6
            parts.append(strawberry(.08).rx(180).move(math.sin(a) * .46, 1.88, math.cos(a) * .46 - .04) if False else ball(.07, P(('berry', 'blue')[i % 2]), 7, 5).gloss(.7).move(math.sin(a) * .46, 1.90, math.cos(a) * .46 - .04))
        parts += [door(.42, .66, 'mint', 'white', step=False).move(0, .47, .89), window(.13, glow=.4).move(0, .82, .955).ry(52).move(0, 0, -.04), window(.13, glow=.7).move(0, .82, .955).ry(-52).move(0, 0, -.04), window(.11, glow=.2, cross=False).move(0, 1.52, .655).ry(20).move(0, 0, -.04)]
        parts += [box(.62, .10, .34, P('white'), b=.02).move(0, .36, 1.18) if False else stairs(4, .52, .115, .12, 'white').move(0, 0, 1.20).move(0, 0, -.06), greens(131, [(1.2, .95, 'f'), (-1.2, .9, 'f'), (1.3, -.5, 't')])]
        cp = lathe([(.08, 0), (.12, .13)], 10, P('red'), smooth=20) + lathe([(.14, .13), (.13, .19), (.08, .26), (0, .31)], 10, P('cream'), smooth=60) + ball(.03, P('red'), 5, 4).move(0, .32, 0)
        parts += [cp.move(.80, .47, .70), cp.c().move(-.82, .47, .66)]
        if t >= 2:
            tb = cyl(.045, .30, P('white'), 8, b=0) + button(.24, .05, 'rose').move(0, .30, 0) + cp.c().scale(.7).move(.02, .35, 0)
            parts += [tb.move(1.12, 0, 1.02), umbrella(.52, .95, ('rose', 'white'), 8).move(1.22, 0, .92), awning(.66, .28, .10, ('berry', 'white'), 5).move(0, 1.20, .88), lantern(.18).move(-.34, .92, 1.0)]
            cn = join([tube([(0, 0, 0), (0, .62, 0)] + [(.10 - .10 * math.cos(a), .62 + .10 * math.sin(a), 0) for a in np.linspace(.4, math.pi, 5)], .045, 6, P('white'), round_caps=True)])
            cn.paint(lambda p, n, q: np.where((np.floor((p[:, 1:2] + p[:, 0:1]) * 9) % 2) > .5, P2('red'), q))
            parts += [cn.move(-.42, .02, 1.34), cn.c().flipx().move(.42, .02, 1.34)]
        if t >= 3:
            parts.append(drip_layer(.36, .40, '#f0cfa0', 'mint', 16, 7).move(0, 1.86, -.04))
            parts = [p for p in parts if p is not ch] + [ch.move(0, .44, 0)]
            parts += [banner((-1.15, 1.30, .35), (0, 1.96, .55), .10, 6, ('rose', 'white', 'mint')), banner((0, 1.96, .55), (1.15, 1.30, .35), .10, 6, ('rose', 'white', 'mint')), (box(.52, .44, .40, P('rose'), b=.03) + awning(.56, .22, .08, ('white', 'berry'), 4).move(0, .56, .18) + cp.c().move(-.12, .44, 0) + cp.c().move(.13, .44, 0)).ry(24).move(-1.10, 0, 1.0)]
        out.append(join(parts))
    return out


@model('praline_shop', 'craft')
def praline_shop():
    """Music box with a dancing hamster figurine; chocolates rest in its drawers."""
    out = []
    for t in (1, 2, 3):
        W, D, H = 2.16, 1.56, .86
        c = 'plum'
        parts = [box(W + .24, .10, D + .24, P('gold'), b=.03).gloss(.8), box(W, H, D, P(c), b=.05).gloss(.6).move(0, .09, 0), box(W + .08, .08, D + .08, P('gold'), b=.02).gloss(.9).move(0, H + .06, 0)]
        lid = box(W, .10, D, P(c), b=.03).gloss(.6) + box(W * .84, .02, D * .80, '#dceeee', b=0).gloss(1).move(0, -.015, 0) + box(W + .06, .05, D + .06, P('gold'), b=.01).gloss(.9).move(0, .05, 0)
        parts.append(lid.move(0, 0, D / 2).rx(-78).move(0, H + .12, -D / 2 + .02))
        parts.append(box(W * .90, .03, D * .86, P('berry'), b=0).move(0, H + .10, .02))
        fg = lathe([(.40, 0), (.42, .05), (.30, .09), (.10, .13)], 18, P('gold'), smooth=50).gloss(1) + lathe([(.36, .24), (.30, .30), (.12, .46), (.15, .60), (.11, .72)], 14, P('pink'), smooth=60, wob=lambda a, y: 1 + (.10 * math.sin(a * 7) if y < .32 else 0)) + tube([(0, .1, 0), (0, .4, 0)], .035, 5, P('cream')) + ball(.17, P('wood_l'), 12, 8, sy=.92).move(0, .86, 0) + ball(.055, P('wood_l'), 6, 4).move(-.12, 1.0, 0) + ball(.055, P('wood_l'), 6, 4).move(.12, 1.0, 0) + ball(.05, P('cream'), 6, 4).move(0, .83, .15) + ball(.022, P('ink'), 5, 3).move(-.065, .89, .150) + ball(.022, P('ink'), 5, 3).move(.065, .89, .150) + tube([(-.10, .64, 0), (-.30, .82, .02), (-.18, 1.10, 0)], .035, 5, P('wood_l')) + tube([(.10, .64, 0), (.30, .82, .02), (.18, 1.10, 0)], .035, 5, P('wood_l'))
        parts.append(fg.move(-.28, H + .12, .0).anim(SPIN_Y, (-.28, 0, 0), 1.1))
        def praline(k):
            q = ('#6b4030', '#8a5538', '#e9cfa4', '#5a3428', '#b0713f')[k % 5]
            g = (ball(.105, q, 10, 6, sy=.75) if k % 3 else box(.18, .12, .18, q, b=.03)).gloss(.7)
            return g + (join([box(.17, .015, .02, P('cream' if k % 2 else 'rose'), b=0).ry(30).move(0, .078 if k % 3 else .12, z) for z in (-.05, .03)]))
        for k in range(8):
            parts.append(praline(k).move(.42 + (k % 3) * .25, H + .16, -.42 + (k // 3) * .27) if k < 9 else None)
        for k, x in enumerate((-.62, .0, .62)):
            parts.append(box(.50, .30, .05, light(hx(P(c)), .12), b=.02).move(x, .50, D / 2) + ball(.04, P('gold'), 7, 5).gloss(1).move(x, .65, D / 2 + .05))
        cr = tube([(0, 0, 0), (.22, 0, 0), (.22, .24, 0), (.38, .24, 0)], .035, 6, P('gold')).gloss(1) + ball(.06, P('red'), 7, 5).move(.40, .24, 0)
        parts += [cr.move(W / 2, .50, .10).anim(SPIN_X, (W / 2, .50, .10), 1.4), door(.36, .40, 'mustard', 'gold', step=False).move(-.62, .09, D / 2 + .03) if False else door(.38, .60, 'mustard', 'gold').move(-.62, .09, D / 2 + .035), window(.12, glow=.5, frame='gold').move(.62, .30, D / 2 + .03) if False else window(.13, glow=.5, frame='gold').ry(90).move(W / 2 + .01, .52, -.38)]
        parts += [greens(137, [(1.32, 1.0, 'f'), (-1.35, .7, 't')]), praline(4).scale(1.4).move(.35, .02, 1.12), praline(1).scale(1.4).move(.68, .02, 1.18)]
        if t >= 2:
            hb = extrude([(.36 * (math.sin(a) ** 3), .30 * math.cos(a) - .12 * math.cos(2 * a) - .05 * math.cos(3 * a)) for a in np.linspace(0, 2 * math.pi, 18, endpoint=False)][::-1], .18, P('red'), b=.02).rx(-90).gloss(.6).move(0, .09, 0)
            parts += [hb.ry(-14).move(-1.10, .02, 1.12), box(.10, .03, .60, P('gold'), b=0).move(-1.10, .19, 1.10), lantern(.18, 'gold').move(-.30, .58, D / 2 + .1), note((-.7, 2.0, .1), 0), note((-.1, 2.15, .3), .5)]
        if t >= 3:
            for s in (-1, 1):
                tw = cyl(.30, 1.15, P('rose'), 14, b=.02) + lathe([(.38, 0), (.34, .06), (.10, .42), (0, .46)], 14, P(c), smooth=40).gloss(.6).move(0, 1.12, 0) + ball(.07, P('gold'), 7, 5).gloss(1).move(0, 1.60, 0) + arch_window(.18, .30, glow=.4 + s * .2, sill=False).move(0, .70, .295) + torus(.31, .03, P('gold'), 14, 5).rx(90).gloss(1).move(0, .40, 0)
                parts.append(tw.move(s * 1.06, .04, -.86))
            parts += [banner((-1.06, 1.35, -.60), (-1.10, .9, .9), .1, 5, ('rose', 'gold', 'cream')) if False else banner((-1.06, 1.22, .82), (1.08, 1.22, .82), .18, 8, ('rose', 'gold', 'cream')), matchstick(1.25, .03, head='mustard').move(-1.06, 0, .82), matchstick(1.25, .03, head='mustard').move(1.08, 0, .82), note((.2, 2.3, .0), .25)]
        out.append(join(parts))
    return out


def toy_block(s, color, seed=0, sym=0):
    g = box(s, s, s, P('cream'), b=.05)
    c = P(color)
    for k in range(4):
        fr = box(s * .72, s * .72, .02, c, b=0, base=False).move(0, s / 2, s / 2)
        shp = [extrude(circle_poly(s * .20, 12), .02, P('cream'), b=0), extrude([(-s * .2, -s * .17), (s * .2, -s * .17), (0, s * .2)], .02, P('cream'), b=0), box(s * .32, s * .32, .02, P('cream'), b=0, base=False), extrude([(math.cos(math.radians(90 + 36 * i)) * s * (.24 if i % 2 == 0 else .1), math.sin(math.radians(90 + 36 * i)) * s * (.24 if i % 2 == 0 else .1)) for i in range(10)], .02, P('cream'), b=0)][(k + sym) % 4]
        g += (fr + shp.move(0, s / 2, s / 2 + .012)).ry(k * 90)
    return g


@model('toy_shop', 'craft')
def toy_shop():
    out = []
    for t in (1, 2, 3):
        parts = [box(2.6, .07, 2.3, P('sand'), b=.03), toy_block(.92, 'red', 1, 0).ry(4).move(-.60, .06, -.24), toy_block(.92, 'teal', 2, 2).ry(-6).move(.42, .06, -.34), toy_block(.80, 'mustard', 3, 3).ry(14).move(-.12, .98, -.28)]
        rf = extrude([(-.62, 0), (.62, 0), (0, .62)], .92, P('blue'), b=.03).ry(14).move(-.12, 1.76, -.28)
        parts += [rf, door(.40, .66, 'mustard').move(-.60, .07, .24), window(.14, glow=.4).ry(14).move(.02, 1.40, .14)]
        jb = box(.52, .46, .52, P('plum'), b=.03) + join([box(.30, .30, .02, P('mustard'), b=0, base=False).move(0, .23, .265).ry(k * 90) for k in range(4)]) + box(.52, .04, .52, P('plum'), b=0).move(0, 0, .26).rx(-115).move(0, .46, -.26)
        sp = [(math.cos(a) * .10, .46 + a * .016, math.sin(a) * .10) for a in np.linspace(0, 8 * math.pi, 34)]
        hd = ball(.17, P('wood_l'), 12, 8) + ball(.05, P('red'), 6, 4).move(0, 0, .17) + ball(.022, P('ink'), 5, 3).move(-.06, .05, .155) + ball(.022, P('ink'), 5, 3).move(.06, .05, .155) + lathe([(.17, 0), (.08, .20), (0, .30)], 10, P('red'), smooth=40).move(0, .08, 0) + ball(.045, P('mustard'), 6, 4).move(0, .40, 0)
        parts.append((jb + (tube(sp, .018, 4, P('tin'), round_caps=False) + hd.move(0, 1.0, 0)).anim(BOB, amp=.07)).ry(-20).move(.78, .06, .72))
        bl = lambda c, x, z, r, y=0: toy_block(.26, c, 0, int(x * 9) % 4).ry(r).move(x, .06 + y, z)
        parts += [bl('red', -1.05, .82, 20), bl('blue', -.72, .92, -14), bl('mustard', -.88, .86, 40, .26), greens(139, [(1.32, .2, 'f'), (-1.35, -.3, 't')])]
        if t >= 2:
            bird = ball(.18, P('sky'), 12, 8, sz=1.3) + ball(.12, P('sky'), 10, 7).move(0, .16, .16) + lathe([(.04, 0), (0, .10)], 6, P('orange'), smooth=30).rx(90).move(0, .16, .27) + ball(.02, P('ink'), 5, 3).move(-.08, .20, .24) + ball(.02, P('ink'), 5, 3).move(.08, .20, .24) + kite(.24, .14, 'blue', .3).rx(20).ry(180).move(0, .06, -.18)
            ky = tube([(0, 0, 0), (0, .16, 0)], .018, 4, P('brass')) + torus(.06, .018, P('brass'), 8, 4).move(-.06, .20, 0) + torus(.06, .018, P('brass'), 8, 4).move(.06, .20, 0)
            parts += [(bird.move(0, .24, 0) + ky.gloss(1).move(0, .40, -.06).anim(SPIN_Y, (0, 0, -.06), 2.0) + cyl(.12, .06, P('red'), 10, b=0)).ry(30).move(.06, .06, .86), toy_block(.62, 'orange', 4, 1).ry(-10).move(.86, .98, -.38), lathe([(.48, 0), (.42, .05), (.10, .38), (0, .40)], 4, P('red'), smooth=10).ry(35).move(.86, 1.60, -.38), window(.11, glow=.6).ry(-10).move(.80, 1.30, -.06), lantern(.18).move(-.26, .66, .30)]
        if t >= 3:
            tr = box(.44, .20, .24, P('red'), b=.02).move(0, .10, 0) + cyl(.10, .30, P('teal'), 10, b=.01).rz(90).move(.12, .38, 0) + box(.18, .24, .24, P('mustard'), b=.02).move(-.14, .28, 0) + cyl(.04, .14, P('ink'), 8, b=0).move(.10, .46, 0) + join([button(.08, .03, 'cream', 2).rx(90).move(x, .10, z) for x in (-.12, .12) for z in (-.14, .11)])
            wg = lambda c: box(.34, .18, .24, P(c), b=.02).move(0, .10, 0) + join([button(.08, .03, 'cream', 2).rx(90).move(x, .10, z) for x in (-.09, .09) for z in (-.14, .11)]) + join([ball(.07, P(k), 6, 4).move(-.08 + i * .08, .30, 0) for i, k in enumerate(('red', 'mustard', 'sky'))])
            parts += [tr.move(.52, .06, 1.10).move(.4, 0, .05), wg('blue').move(.52, .06, 1.15), wg('leaf_d').move(.14, .06, 1.18), banner((-1.05, 1.30, .22), (1.15, 1.62, -.02), .18, 9), flag(.6, 'mustard').move(-.12, 2.34, -.28), (ball(.15, P('red'), 10, 7, sy=1.18).gloss(.7).move(-1.1, 1.55, -.1) + tube([(-1.1, 1.37, -.1), (-1.0, .95, .0)], .007, 3, P('white'))).anim(BOB, amp=.05)]
        out.append(join(parts))
    return out
