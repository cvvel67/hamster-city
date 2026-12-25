"""Homes: acorn cottage, boot house, mug tenement, pumpkin villa, lantern tower."""
from hc.kit import *
import numpy as np
from hc.registry import model


@model('acorn_house', 'homes')
def acorn_house():
    out = []
    for t in (1, 2, 3):
        body = lathe([(0.5, 0.0), (0.72, 0.05), (0.84, 0.28), (0.88, 0.62), (0.86, 0.98), (0.82, 1.12)], 22, '#dca765', smooth=60)
        body.paint(lambda p, n, c: c * (0.95 + 0.1 * (np.sin(np.arctan2(p[:, 0:1], p[:, 2:3]) * 11) > 0.2)))
        parts = [body.gloss(0.22), acorn_cap(1.0, 0.74, '#8b5f3a', 5, 17, t).tint(.85).move(0, 1.08, 0)]
        stem = tube([(0, 1.76, 0), (0.05, 1.95, 0.0), (0.16, 2.12, 0.02)], [0.12, 0.09, 0.1], 8, '#7a5233', round_caps=False)
        parts += [stem, torus(0.1, 0.03, '#5f3f29', 10, 5).rx(90).rz(-30).move(0.17, 2.12, 0.02)]
        parts.append(puffs(0.19, 2.2, 0.02, 4, 0.13))
        parts.append(door(0.44, 0.74, 'red' if t < 3 else 'teal').move(0, 0.03, 0.845))
        for a, y in ((58, 0.72), (-58, 0.72)):
            parts.append(window(0.15, glow=0.35 + 0.004 * a).rx(-3).move(0, y, 0.885).ry(a))
        lf = leaf(0.5, 0.42, P('leaf'), fold=0.3, bend=0.7).rx(12).move(0, 0.93, 0.8)
        parts.append(lf)
        parts += [tuft(0.22, 5, 'leaf', 0.1, 3).move(0.74, 0, 0.42), tuft(0.2, 4, 'leaf', 0.1, 4).move(-0.8, 0, 0.3), pebble(0.1, 'stone', 1).move(0.5, 0, 0.9)]
        if t >= 2:
            side = lathe([(0.26, 0), (0.36, 0.05), (0.42, 0.24), (0.41, 0.46)], 16, '#e2b06e', smooth=60).gloss(0.22) + acorn_cap(0.48, 0.34, '#9a6b42', 3, 11, 9).tint(.85).move(0, 0.44, 0)
            side += window(0.1, glow=0.7, cross=False).move(0, 0.3, 0.41)
            parts.append(side.ry(35).move(0.78, 0, -0.38))
            parts.append(flowerbox(0.4, 'wood', 2).move(0, 0.55, 0.9).ry(-58))
            parts.append(lantern(0.2).move(0.42, 0.88, 0.86))
        if t >= 3:
            up = lathe([(0.3, 0), (0.36, 0.1), (0.37, 0.34)], 16, '#e2b06e', smooth=60).gloss(0.22) + acorn_cap(0.44, 0.34, '#a87545', 3, 11, 5).tint(.85).move(0, 0.32, 0)
            up += window(0.11, glow=0.2, cross=False).move(0, 0.2, 0.36)
            parts.append(up.rz(6).ry(20).move(-0.34, 1.62, 0.18))
            parts.append(banner((-0.85, 1.12, 0.45), (0.85, 1.12, 0.45), 0.2, 7).move(0, 0, 0.42))
            parts.append(flowerbox(0.4, 'wood', 5, ('blue', 'cream', 'lav')).move(0, 0.55, 0.9).ry(58))
        out.append(join(parts))
    return out


def chimney(x, y, z, h=0.4, r=0.09, color='terra', smoke=True, size=0.12):
    g = cyl(r, h, P(color), 10, b=0.02).move(x, y, z) + cyl(r * 1.3, 0.07, dark(P(color), .12), 10, b=0.015).move(x, y + h - .02, z)
    if smoke:
        g = g + puffs(x, y + h + .1, z, 4, size)
    return g


def greens(seed, spots):
    """Little plants and pebbles hugging the walls: (x, z, kind)."""
    out = []
    for i, (x, z, k) in enumerate(spots):
        s = seed * 13 + i
        if k == 't':
            out.append(tuft(.26, 5, 'leaf', .1, s).move(x, 0, z))
        elif k == 'p':
            out.append(pebble(.1, 'stone', s).move(x, 0, z))
        elif k == 'f':
            out.append(flower(.34, ('mustard', 'pink', 'white', 'rose', 'lav')[s % 5], seed=s).move(x, 0, z))
        elif k == 'b':
            out.append(bush(.24, 'leaf', s, 4).move(x, 0, z))
        elif k == 'm':
            out.append(mushroom(.26, .13, 'red', True, s).move(x, 0, z))
    return join(out)


@model('boot_house', 'homes')
def boot_house():
    def body(p):
        shaft = sd_cap(p, (-.55, .55, 0), (-.62, 2.05, 0), .66, .62)
        foot = sd_ell(p, (.38, .46, 0), (1.02, .56, .60))
        d = smin(shaft, foot, .32)
        d = smax(d, p[:, 1] - 2.32, .05)
        fold = .018 * np.sin(p[:, 1] * 16 + p[:, 0] * 5) * np.clip(1 - np.abs(p[:, 1] - .95) / .4, 0, 1)
        return smax(d + fold, .12 - p[:, 1], .03)
    out = []
    for t in (1, 2, 3):
        c = P('#b9693d')
        b = sdf(body, (-1.5, 0, -.9), (1.6, 2.5, .9), .15, c)
        b.paint(lambda p, n, q: q * (.86 + .2 * np.clip(p[:, 1:2] / 2.2, 0, 1)) * (.95 + .1 * vnoise(p * 3, 4)[:, None])).gloss(.35).tint(.85)
        sole = extrude([(x, z) for x, z in [(1.46 * math.cos(a) - .02 if math.cos(a) > 0 else 1.28 * math.cos(a) - .02, (.72 + .06 * math.cos(a)) * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 26, endpoint=False)]], .17, P('char'), b=.03).rx(-90).move(0, .085, 0)
        welt = tube([((1.40 if math.cos(a) > 0 else 1.22) * math.cos(a) - .02, .19, (.68 + .06 * math.cos(a)) * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 26, endpoint=False)], .035, 5, P('wood_l'), closed=True)
        heel = box(.62, .16, 1.2, P('ink'), b=.04).move(-.92, 0, 0)
        cuff = torus(.64, .11, P('straw'), 20, 7).rx(90).move(-.63, 2.28, 0)
        parts = [b, sole, welt, heel, cuff]
        roof = lathe([(.86, 0), (.80, .10), (.52, .46), (.22, .86), (.05, 1.08), (0, 1.1)], 14, P('teal'), smooth=30, wob=lambda a, y: 1 + .05 * math.cos(a * 7) * (1 - y)).move(-.63, 2.32, 0)
        roof.paint(lambda p, n, q: q * (.82 + .3 * (np.floor(p[:, 1:2] * 6.5) % 2)))
        parts += [roof, ball(.09, P('mustard'), 8, 6).move(-.63, 3.44, 0), chimney(-.98, 2.55, -.18, .55, .085)]
        for i in range(4):      # laces across the instep
            y = 1.02 + i * .27
            x = .20 - i * .055 if i else .30
            for s in (-1, 1):
                parts.append(tube([(x - .02, y, -.26 * s), (x + .09, y + .07, 0), (x - .06, y + .16, .26 * s)], .026, 5, P('cream'), round_caps=False))
            parts += [ball(.04, P('brass'), 6, 4).move(x - .03, y, .27).gloss(1), ball(.04, P('brass'), 6, 4).move(x - .03, y, -.27).gloss(1)]
        for s in (-1, 1):
            parts.append(torus(.12, .025, P('cream'), 10, 5).scale(1, .7, 1).ry(60).rz(s * 25).move(.06, 2.02, .13 * s))
        parts.append(door(.46, .78, 'mustard').move(-.62, .17, .66))
        parts.append(box(.7, .16, .36, P('stone'), b=.03).move(-.62, 0, .86))
        parts += [window(.16, glow=.3).move(-.62, 1.52, .635), window(.13, glow=.62).rx(-14).move(.30, .66, .585), window(.13, glow=.81).rx(-14).ry(14).move(.80, .60, .52)]
        parts += [window(.15, glow=.22).move(0, 0, .655).ry(-90).move(-.62, 1.55, 0), greens(3, [(1.2, .75, 't'), (-1.2, .75, 'f'), (.1, .85, 'f'), (1.35, -.5, 'b')])]
        if t >= 2:
            parts += [box(.8, .06, .34, P('wood_l'), b=.015).move(-.62, 1.16, .78), fence(.8, .22, 5).move(-.62, 1.2, .92), flowerbox(.42, 'wood', 1).rx(-6).move(.30, .47, .62)]
            parts += [laundry((-.3, 1.95, -.55), (1.15, 1.35, -.62)), matchstick(1.35, .035, head='teal').move(1.15, 0, -.62)]
            parts.append(lantern(.2).move(-.22, .86, .74))
        if t >= 3:              # a baby shoe leaning on its parent
            def baby(p):
                return smax(smin(sd_cap(p, (-.2, .3, 0), (-.22, .62, 0), .27, .27), sd_ell(p, (.16, .2, 0), (.42, .26, .25)), .14), .05 - p[:, 1], .02)
            bb = sdf(baby, (-.7, 0, -.5), (.8, 1.1, .5), .085, P('rose')).gloss(.3)
            rf = lathe([(.36, 0), (.33, .05), (.12, .3), (0, .38)], 12, P('mustard'), smooth=30).move(-.22, .8, 0)
            sm = bb + rf + box(1.0, .07, .5, P('ink'), b=.03).move(.05, 0, 0) + window(.1, glow=.5, cross=False).move(-.2, .5, .285) + ball(.09, P('cream'), 8, 6).move(.36, .43, 0)
            parts.append(sm.ry(-18).move(.92, 0, .92))
            parts.append(banner((-.2, 2.3, .55), (1.25, 1.0, .5), .2, 7))
            up = cyl(.2, .3, P('straw'), 12, b=.02) + acorn_cap(.27, .2, '#9a6b42', 2, 9, 4).move(0, .28, 0) + window(.075, glow=.4, cross=False).move(0, .16, .2)
            parts.append(up.ry(20).rz(8).move(-.36, 2.78, .28))
        out.append(join(parts))
    return out


def mug(r, h, color, handle_deg, seed=0, stripe='cream'):
    c = hx(P(color))
    g = lathe([(r * .86, 0), (r * .97, .05), (r, .14), (r, h * .30), (r, h * .42), (r, h - .1), (r * 1.03, h - .04), (r * 1.0, h), (r * .92, h), (r * .9, h - .1), (0, h - .12)], 24, c,
              cols=[dark(c, .1), c, c, hx(P(stripe)), c, c, light(c, .3), light(c, .3), dark(c, .1), hx(P('soil'))], smooth=46).gloss(.75).tint(.0)
    m = (np.abs(g.C - c).sum(-1) < .02).all(1)
    g.V[:, 1] = np.where(m, 1.0, 0.0)
    hd = tube([(r * .92, h * .80, 0), (r * 1.22, h * .84, 0), (r * 1.44, h * .62, 0), (r * 1.40, h * .36, 0), (r * 1.16, h * .22, 0), (r * .94, h * .24, 0)], .085, 7, c, round_caps=False).gloss(.75)
    return (g + hd).ry(handle_deg)


@model('mug_house', 'homes')
def mug_house():
    out = []
    for t in (1, 2, 3):
        parts = [cyl(1.12, .10, P('stone'), 18, b=.03), mug(.98, 1.28, 'red', 20, 1).move(0, .08, 0)]
        parts += [mug(.80, 1.10, 'sky', 160, 2).move(.03, 1.32, 0)]
        top = 2.38
        if t >= 3:
            parts.append(mug(.63, .92, 'mustard', -70, 3).move(-.02, 2.36, .02))
            top = 3.24
        rr = .80 if t < 3 else .63
        sau = lathe([(rr * 1.28, .06), (rr * 1.22, 0), (rr * .7, .10), (rr * .66, .16), (0, .18)], 22, P('cream'), cols=[P('teal'), P('cream'), P('cream'), P('cream')], smooth=46).gloss(.7)
        parts += [sau.move(0, top, 0), dome(rr * .8, .34, P('teal'), 16, 5).gloss(.4).move(0, top + .13, 0), ball(.09, P('brass'), 8, 6).gloss(1).move(0, top + .53, 0), chimney(rr * .45, top + .18, -rr * .35, .36, .07)]
        parts.append(door(.46, .78, 'teal').move(0, .1, .985))
        parts += [arch_window(.26, .38, glow=.36).move(0, .72, .99).ry(62), arch_window(.26, .38, glow=.55).move(0, .72, .99).ry(-55), arch_window(.26, .38, glow=.71).move(0, 1.92, .81).ry(8), arch_window(.24, .36, glow=.18).move(0, 1.92, .81).ry(70)]
        parts += [greens(5, [(1.05, .72, 't'), (-.95, .85, 'f'), (.62, 1.1, 'p'), (-1.2, -.3, 'b')])]
        if t >= 2:
            parts += [flowerbox(.34, 'wood_l', 3).move(0, 1.68, .86).ry(8), flowerbox(.34, 'wood_l', 4, ('lav', 'cream', 'rose')).move(0, .48, 1.02).ry(62)]
            parts += [awning(.72, .3, .12, ('mustard', 'cream'), 5).move(0, .98, .98), ladder(1.2, .24).rx(-8).move(-.62, .1, 1.05).ry(-28)]
            parts += [laundry((.95, 1.75, .35), (1.32, 1.35, 1.2), ('cream', 'blue', 'rose')), matchstick(1.35, .035, head='mustard').move(1.32, 0, 1.2)]
        if t >= 3:
            parts += [arch_window(.22, .32, glow=.42).move(0, 2.82, .64).ry(-14), window(.09, glow=.6, cross=False).move(0, 2.86, .63).ry(60), lantern(.2).move(.46, .92, 1.02)]
            parts += [banner((-.55, 2.95, .4), (-1.28, 1.2, .95), .15, 7), matchstick(1.2, .035).move(-1.28, 0, .95)]
        out.append(join(parts))
    return out


def pumpkin(r, h, color='orange', ribs=9, seg=45):
    c = P(color)
    prof = [(r * .30, .0), (r * .72, .03 * h), (r * .95, .24 * h), (r, .46 * h), (r * .94, .70 * h), (r * .70, .92 * h), (r * .34, 1.0 * h), (0, .94 * h)]
    g = lathe(prof, seg, c, smooth=70, wob=lambda a, y: 1 - .10 * (1 - abs(math.sin(a * ribs / 2))) ** 2.2)
    return g.paint(lambda p, n, q: q * (.80 + .26 * np.abs(np.sin(np.arctan2(p[:, 0:1], p[:, 2:3]) * ribs / 2)) ** .7)).gloss(.45)


@model('pumpkin_villa', 'homes')
def pumpkin_villa():
    out = []
    for t in (1, 2, 3):
        parts = [pumpkin(1.42, 2.05).tint(.8), tube([(0, 1.9, 0), (.03, 2.25, .02), (.22, 2.52, .05), (.5, 2.56, .1)], [.24, .15, .12, .13], 8, P('moss'), round_caps=True)]
        for i, (a, L) in enumerate(((25, .95), (150, .8), (265, .9))):
            parts.append(leaf(L, L * .85, P('leaf'), fold=.25, bend=.8).rx(8).move(0, 2.02, .12).ry(a).sway(1.9, 2.6, .3))
        parts.append(tube(spline([(.1, 2.1, .1), (.5, 2.2, .5), (.85, 1.95, .72), (1.02, 1.62, .86), (.98, 1.35, 1.02), (1.10, 1.1, 1.02)], 4), .035, 5, P('leaf_d')))
        parts += [door(.62, 1.02, 'berry', glow=.4).move(0, .20, 1.36), stairs(2, .92, .10, .17).move(0, 0, 1.42), box(1.1, .2, .3, P('stone'), b=.03).move(0, 0, 1.32)]
        parts += [awning(.92, .42, .16, ('mustard', 'cream'), 6).move(0, 1.40, 1.30), lantern(.24).move(.52, .86, 1.45)]
        for a, y, gl in ((38, 1.02, .3), (-38, 1.02, .52), (76, .95, .74), (-76, .95, .14)):
            parts.append(arch_window(.36, .52, glow=gl).move(0, y, 1.375).ry(a))
            parts.append(flowerbox(.42, 'wood_l', int(a), ('cream', 'rose', 'lav')).move(0, y - .32, 1.40).ry(a))
        parts += [window(.16, glow=.61).rx(-34).move(0, 1.66, 1.13).ry(22), window(.16, glow=.33).rx(-34).move(0, 1.66, 1.13).ry(-24), chimney(-.62, 1.72, -.35, .62, .11)]
        parts += [greens(7, [(1.5, .9, 'b'), (-1.45, 1.05, 'b'), (.75, 1.72, 'f'), (-.72, 1.72, 'f'), (1.0, 1.6, 'f'), (-1.7, .2, 't')])]
        if t >= 2:
            s = pumpkin(.66, .98, '#f0a24a', 8, 40).tint(.8) + tube([(0, .9, 0), (.04, 1.14, 0), (.14, 1.22, 0)], [.1, .07, .07], 6, P('moss'))
            s += arch_window(.26, .38, glow=.47).move(0, .48, .635) + window(.12, glow=.27, cross=False).move(0, .5, .64).ry(75)
            parts.append(s.ry(25).move(1.32, 0, -.78))
            parts += [box(1.0, .07, .42, P('wood_l'), b=.015).move(0, 1.52, 1.20), fence(1.0, .24, 6).move(0, 1.57, 1.38)]
            parts += [fence(.9, .28).move(1.22, 0, 1.75), fence(.9, .28).move(-1.22, 0, 1.75)]
        if t >= 3:
            tw = pumpkin(.52, 1.55, 'cream', 8, 40).paint(lambda p, n, q: q * .98) + acorn_cap(.60, .62, '#8b5f3a', 4, 12, 3).move(0, 1.45, 0) + ball(.08, P('gold'), 8, 6).gloss(1).move(0, 2.12, 0)
            tw += window(.13, glow=.44).move(0, 1.0, .51) + arch_window(.24, .36, glow=.69).move(0, .5, .52).ry(-30)
            parts.append(tw.ry(-20).move(-1.28, .0, -.72))
            parts += [banner((-1.28, 1.9, -.5), (.2, 2.35, .4), .22, 9), banner((.3, 2.45, .3), (1.35, 1.1, -.5), .15, 7)]
            parts += [button(.34, .07, 'teal').move(1.25, .02, 1.25), mushroom(.42, .3, 'red', True, 5).move(-1.55, 0, .75)]
        out.append(join(parts))
    return out
