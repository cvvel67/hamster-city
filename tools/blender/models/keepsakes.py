"""What travelling guests leave behind: eight decorations that nobody can buy before hearing the story."""
from hc.kit import *
import numpy as np
from .homes import greens
from .civic import disc


def note(s=1.0, color='ink'):
    """A quaver, seen from the front."""
    c = P(color)
    return (ball(.058, c, 8, 5, sy=.75, sz=.6).rz(20) + box(.020, .27, .020, c, b=0).move(.046, .01, 0) + extrude([(0, 0), (0, -.075), (.075, -.125), (.105, -.19), (.118, -.10), (.075, -.045)], .020, c, b=0).move(.052, .28, 0)).scale(s)


def letter(w=.22, h=.15, stamp='red'):
    """An envelope with a flap and a stamp, facing +Z."""
    g = box(w, h, .018, P('white'), b=0)
    g += quads([(-w / 2, h, .011), (0, h * .42, .013), (w / 2, h, .011)], [(0, 1, 2)], dark(P('paper'), .10))
    return g + box(w * .2, h * .3, .006, P(stamp), b=0).move(w * .32, h * .08, .010)


def bird_house(color, roof, w=.30, h=.26, d=.24, mail=True):
    """Letter box for birds: a round hole, a perch and a tilted roof."""
    r = w * .27
    g = extrude([(-w / 2, 0), (w / 2, 0), (w / 2, h), (0, h + w * .42), (-w / 2, h)], d, P(color), b=.012)
    g += disc(r, .012, 'ink', 14, 0).move(0, h * .72, d / 2 + .002) + torus(r, .018, P('wood_l'), 12, 4).move(0, h * .72, d / 2 + .008)
    g += cyl(.012, .09, P('wood_l'), 5, b=0).rx(90).move(0, h * .24, d / 2)
    for s in (-1, 1):
        g += box(w * .86, .034, d * 1.36, P(roof), b=.010).rz(-s * 40).move(s * w * .315, h + w * .13, .01)
    if mail:
        g += letter(.17, .12, 'red' if color != 'red' else 'teal').rz(14).move(.01, h * .54, d / 2 + .012)
    return g


def suitcase(w, h, d, color, strap='wood_d'):
    c = P(color)
    g = box(w, h, d, c, b=.035)
    g += join([box(.035, h + .012, d + .014, P(strap), b=0).move(x, -.004, 0) for x in (-w * .28, w * .28)])
    g += tube([(-w * .12, h * .5, d / 2 + .005), (-w * .11, h * .5, d / 2 + .055), (w * .11, h * .5, d / 2 + .055), (w * .12, h * .5, d / 2 + .005)], .014, 5, P(strap))
    return g + join([box(.04, .05, .012, P('brass'), b=0).gloss(1).move(x, h * .40, d / 2 + .010) for x in (-w * .28, w * .28)])


def keepsakes():
    D = {}

    # the sparrow's post: three pigeonholes on a crooked branch
    trunk = tube(spline([(0, 0, 0), (.03, .30, .01), (-.05, .70, 0), (.02, 1.12, .01), (.05, 1.44, 0)], 4), [.075, .066, .060, .058, .055, .052, .050, .048, .046, .044, .042, .040, .036, .032, .028, .022, .018], 7, P('wood_d'))
    trunk += tube(spline([(-.04, .62, 0), (-.20, .72, .02), (-.34, .74, .02)], 3), [.036, .034, .032, .030, .028, .026, .024], 5, P('wood_d')) + tube(spline([(.0, .98, 0), (.18, 1.08, 0), (.32, 1.10, 0)], 3), [.034, .032, .030, .028, .026, .024, .022], 5, P('wood_d'))
    nest = torus(.105, .042, P('straw'), 12, 5).rx(90) + torus(.10, .034, P('wood_l'), 11, 5).rx(90).move(0, .035, 0) + cyl(.09, .02, P('soil'), 10, b=0).move(0, -.02, 0)
    nest += join([ball(.036, '#a9dbe0', 7, 5, sy=1.3).gloss(.5).move(x, .035, z) for x, z in ((-.03, .02), (.035, .0), (.0, -.045))])
    D['birdpost'] = trunk + bird_house('red', 'wood_l').move(-.29, .76, .04) + bird_house('teal', 'mustard', .28, .24, .22).move(.28, 1.11, .03) + bird_house('mustard', 'red', .26, .22, .22, False).move(.10, .34, .10).ry(8) + nest.move(.05, 1.44, 0)
    D['birdpost'] += tube([(.0, .40, 0), (.10, .36, .02)], .022, 5, P('wood_d')) + kite(.17, .10, 'leaf', .3).ry(70).move(-.34, .74, .0) + kite(.14, .09, 'leaf_l', .3).ry(-60).move(.05, .92, .02) + letter(.20, .14, 'teal').rx(-78).ry(24).move(.22, .02, .30) + greens(5, [(-.14, .10, 't'), (.12, -.10, 'f')])

    # the hedgehog's cuckoo clock on a matchstick
    face = (0, 1.02, .175)
    g = matchstick(.78, .05, burnt=True) + box(.44, .05, .30, P('wood_d'), b=.012).move(0, .74, 0)
    g += extrude([(-.21, 0), (.21, 0), (.25, .44), (0, .72), (-.25, .44)], .30, P('wood'), b=.02).move(0, .78, 0)
    g += join([(popsicle(.50, .40, .04, 'leaf_d') + join([popsicle(.13, .11, .03, 'leaf').move(-.18 + .12 * k, .035, .15 - .10 * (k % 2)) for k in range(4)])).rz(-s * 47).move(s * .165, 1.385, 0) for s in (-1, 1)])
    g += disc(.165, .03, 'cream', 18, 0).move(0, face[1], .150) + torus(.168, .024, P('brass'), 16, 5).gloss(1).move(0, face[1], .165)
    g += join([box(.014, .035, .008, P('ink'), b=0, base=False).move(0, .128, 0).rz(k * 30).move(0, face[1], .183) for k in range(12)])
    g += box(.022, .092, .008, P('ink'), b=0).move(0, face[1], .188).anim(CLOCK_H, (0, face[1], .188)) + box(.016, .134, .008, P('red'), b=0).move(0, face[1], .196).anim(CLOCK_M, (0, face[1], .196))
    g += extrude(arch_poly(.14, .15, 5), .02, P('ink'), b=0).move(0, 1.24, .150) + join([extrude(arch_poly(.075, .15, 4), .014, P('mustard'), b=0).ry(s * 62).move(s * .105, 1.24, .165) for s in (-1, 1)])
    cuckoo = ball(.052, P('sky'), 8, 6, sz=1.25) + ball(.038, P('sky'), 7, 5).move(0, .055, .045) + lathe([(.015, 0), (0, .05)], 5, P('orange'), smooth=30).rx(90).move(0, .052, .075) + ball(.008, P('ink'), 4, 3).move(-.024, .066, .068) + ball(.008, P('ink'), 4, 3).move(.024, .066, .068) + box(.02, .02, .14, P('wood_l'), b=0).move(0, -.05, -.05)
    g += cuckoo.move(0, 1.31, .21).anim(BOB, amp=.018)
    g += (tube([(0, .80, .0), (0, .50, .0)], .008, 4, P('brass')) + lathe([(0, -.05), (.05, -.02), (.055, .01), (0, .05)], 10, P('brass'), smooth=60).gloss(1).move(0, .47, 0)).move(0, 0, .13).anim(ROCK_Z, (0, .80, .13), .34)
    for s, y in ((-1, .42), (1, .56)):
        g += (tube([(s * .15, .76, .10), (s * .15, y, .10)], .006, 3, P('brass')) + ball(.036, P('mustard'), 7, 5, sy=1.35).move(s * .15, y - .05, .10) + acorn_cap(.043, .036, rows=2, per=7).move(s * .15, y - .03, .10)).anim(BOB, amp=.02, phase=.25 + .25 * s)
    D['cuckoo'] = g + greens(11, [(.13, .10, 't'), (-.14, -.06, 'f')])

    # the painter's easel with this very town on it
    legs = tube([(-.34, 0, .14), (-.06, 1.30, -.06)], .022, 5, P('wood_l')) + tube([(.34, 0, .14), (.06, 1.30, -.06)], .022, 5, P('wood_l')) + tube([(0, 0, -.42), (0, 1.24, -.08)], .022, 5, P('wood')) + box(.70, .035, .07, P('wood_l'), b=.008).move(0, .44, .08)
    pic = box(.70, .54, .03, P('cream'), b=.006)
    pic += box(.64, .48, .008, '#bfe0e6', b=0).move(0, .03, .015)
    pic += extrude([(-.32, 0), (.32, 0), (.32, .15), (.18, .21), (.02, .15), (-.14, .20), (-.32, .12)], .008, P('leaf'), b=0).move(0, .03, .021)
    pic += extrude(circle_poly(.05, 12), .008, P('mustard'), b=0).move(-.20, .40, .021)
    pic += extrude([(-.07, 0), (.07, 0), (.055, .13), (-.055, .13)], .008, P('white'), b=0).move(.10, .15, .027) + extrude([(-.13, 0), (.13, 0), (.08, .09), (-.08, .09)], .008, P('red'), b=0).move(.10, .27, .030) + join([extrude(circle_poly(.016, 6), .004, P('white'), b=0).move(.10 + x, .27 + y, .036) for x, y in ((-.06, .03), (.02, .06), (.07, .025))])
    pic += extrude(circle_poly(.085, 14), .008, P('teal'), b=0).move(-.11, .20, .028) + extrude(circle_poly(.065, 14), .006, P('white'), b=0).move(-.11, .20, .034) + box(.010, .05, .004, P('ink'), b=0).move(-.11, .20, .040) + box(.036, .010, .004, P('ink'), b=0).move(-.094, .195, .040)
    pal = extrude([(math.cos(a) * .17 * (1 - .28 * max(0, math.cos(a - 5.2)) ** 6), math.sin(a) * .125) for a in np.linspace(0, 2 * math.pi, 19)[:-1]], .02, P('wood'), b=0).rx(-90) + join([ball(.027, P(c), 6, 4, sy=.45).move(math.cos(.5 + k * .95) * .105, .014, math.sin(.5 + k * .95) * .072) for k, c in enumerate(('red', 'mustard', 'teal', 'white', 'rose'))])
    jar = lathe([(.075, 0), (.085, .02), (.08, .14), (.07, .16)], 12, '#cfe6e6', smooth=40).gloss(1) + disc(.07, .004, 'sky', 10, 0).rx(-90).move(0, .10, 0) + join([(tube([(0, .02, 0), (0, .30, 0)], .010, 4, P(('wood_l', 'red', 'wood_d')[k])) + lathe([(.012, .30), (.020, .33), (0, .38)], 5, P(('red', 'mustard', 'teal')[k]), smooth=50)).rz(-10 + 12 * k).rx(-8 + 9 * k) for k in range(3)])
    spool_t = spool(.17, .28, 'teal', .9)
    D['easel'] = legs + pic.rx(-9).move(0, .47, .07) + spool_t.move(.44, 0, .20) + pal.rx(-4).ry(20).move(.44, .285, .20) + jar.move(-.42, 0, .26) + join([disc(r, .006, c, 10, 0).rx(-90).move(x, .004, z) for r, c, x, z in ((.06, 'red', -.16, .40), (.035, 'mustard', -.03, .46), (.05, 'teal', .20, .42), (.026, 'rose', .10, .36))])

    # the snail's globe on her two suitcases
    gl = ball(.27, '#5fb0bd', 20, 13).gloss(.75)
    gl.paint(lambda p, n, q: np.where(((vnoise(p * 5.2 + 7.3, 5) + .35 * vnoise(p * 13, 8)) > .74)[:, None], P2('leaf'), np.where(((vnoise(p * 5.2 + 7.3, 5) + .35 * vnoise(p * 13, 8)) > .69)[:, None], P2('mustard'), q)))
    gl.paint(lambda p, n, q: np.where(np.abs(p[:, 1:2]) > .235, P2('white'), q))
    gl = gl.subdiv(.09)
    gl += (matchstick(.10, .010, head='red') + quads([(0, .10, 0), (.10, .075, 0), (0, .05, 0)], [(0, 1, 2), (2, 1, 0)], P('red'))).move(.06, .255, .05)
    gl = gl.anim(SPIN_Y, (0, 0, 0), .35)
    arc = tube([(math.sin(a) * .325, -math.cos(a) * .325, 0) for a in np.linspace(0, math.pi, 13)], .018, 5, P('brass')).gloss(1) + ball(.03, P('brass'), 6, 4).gloss(1).move(0, .325, 0) + ball(.03, P('brass'), 6, 4).gloss(1).move(0, -.325, 0)
    foot = lathe([(.17, 0), (.18, .025), (.06, .05), (.035, .09)], 16, P('wood_d'), smooth=45)
    cases = suitcase(.78, .24, .50, 'red') + suitcase(.60, .19, .40, 'teal', 'wood_l').ry(-9).move(-.04, .245, -.01)
    tags = join([extrude(round_rect(w, h, .012, 2), .006, P(c), b=0).rz(r).move(x, y, .254) for w, h, c, r, x, y in ((.11, .07, 'cream', 12, -.06, .06), (.08, .08, 'mustard', -8, .08, .14))]) + extrude(circle_poly(.04, 10), .006, P('white'), b=0).move(-.10, .335, .205)
    D['globe'] = cases + tags + foot.move(-.03, .435, 0) + (gl + arc).move(-.03, .86, 0)

    # the ladybird slide for the little ones
    body = lathe([(.66, 0), (.67, .10), (.60, .34), (.42, .54), (.20, .63), (0, .65)], 26, P('red'), smooth=70).gloss(.75)
    lad = body + tube([(0, .65 * max(0, 1 - (z / .67) ** 2) ** .42 + .004, z) for z in np.linspace(-.655, .60, 14)], .013, 4, P('ink'), round_caps=False)
    for x, z, r in ((-.24, .22, .085), (-.42, -.08, .075), (-.22, -.32, .085), (.18, -.44, .07), (.24, .26, .08), (-.50, .22, .05), (.36, -.24, .06)):
        n = np.array([x / .66 ** 2, 0, z / .66 ** 2])
        y = .65 * max(0.0, 1 - (x * x + z * z) / .66 ** 2) ** .42
        nv = np.array([n[0], max(y, .12) / .60 ** 2, n[2]])
        nv /= np.linalg.norm(nv)
        q = ball(r, P('ink'), 9, 6, sy=.26).gloss(.6)
        q = q.rx(math.degrees(math.atan2(nv[2], nv[1])))
        q = q.rz(-math.degrees(math.asin(max(-1, min(1, nv[0])))))
        lad += q.move(x, y - .004, z)
    head = ball(.25, P('ink'), 14, 9, sy=.86).move(0, .22, .72) + join([ball(.075, P('white'), 9, 6, sz=.55).move(s * .115, .28, .915) + ball(.036, P('ink'), 6, 4, sz=.55).move(s * .11, .28, .958) + tube(spline([(s * .08, .40, .74), (s * .13, .54, .80), (s * .20, .60, .86)], 3), .014, 4, P('ink')) + ball(.036, P('ink'), 6, 4).move(s * .20, .61, .865) for s in (-1, 1)]) + ball(.045, P('rose'), 6, 4, sz=.3).move(-.155, .17, .90) + ball(.045, P('rose'), 6, 4, sz=.3).move(.155, .17, .90)
    path = spline([(.10, .70, -.06), (.36, .66, -.06), (.62, .42, -.06), (.80, .16, -.06), (1.00, .07, -.06), (1.10, .07, -.06)], 3)
    a = np.array(path)
    w = .17
    V = [(p[0], p[1], p[2] + s * w) for p in a for s in (-1, 1)]
    F = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(a) - 1)]
    slide = quads(V, F, P('mustard'), smooth=80).gloss(.8) + quads([(x, y - .02, z) for x, y, z in V], [f[::-1] for f in F], dark(P('mustard'), .2), smooth=80)
    slide += join([tube([(p[0], p[1] + .035, p[2] + s * w) for p in a], .032, 6, P('orange')) for s in (-1, 1)])
    way = spline([(-.96, 0, 0), (-.80, .34, 0), (-.56, .62, 0), (-.28, .78, 0), (-.06, .74, 0)], 4)
    steps = join([tube([(x, y, s * .15 - .06) for x, y, _ in way], .024, 5, P('wood_l')) for s in (-1, 1)]) + join([popsicle(.33, .09, .028, 'wood').ry(90).move(way[k][0], way[k][1] - .01, -.06) for k in range(2, len(way) - 1, 2)])
    sand = lathe([(.30, 0), (.27, .035), (0, .045)], 14, P('straw'), smooth=60, wob=lambda q, y: 1 + .08 * math.sin(q * 3)).move(.98, 0, -.06)
    D['ladyslide'] = lad + head + slide + steps + sand + (lathe([(.05, 0), (.065, .10)], 9, P('teal'), smooth=30) + tube([(-.06, .10, 0), (0, .17, 0), (.06, .10, 0)], .007, 3, P('white'))).move(.80, .03, .34)

    # the mole's hill with an eye on the world
    def mound(p):
        d = sd_ell(p, (0, -.02, 0), (.52, .30, .48))
        for x, y, z, r in ((-.34, .06, .26, .13), (.34, .06, .22, .12), (.06, .05, .42, .11), (-.12, .20, -.18, .16), (.30, .06, -.28, .13), (-.38, .05, -.16, .12)):
            d = smin(d, sd_ell(p, (x, y, z), (r, r * .8, r)), .06)
        return d + .020 * np.sin(p[:, 0] * 21 + 1) * np.sin(p[:, 2] * 19) * np.sin(p[:, 1] * 23 + 2)
    hill = sdf(mound, (-.66, 0, -.64), (.66, .46, .66), .072, P('soil')).paint(lambda p, n, q: q * (.86 + .34 * np.clip(p[:, 1:2] / .34, 0, 1)) + .06 * (vnoise(p * 17, 3)[:, None] - .5))
    pipe = tube(spline([(0, .16, 0), (0, .60, 0), (0, .98, 0), (0, 1.13, .02), (0, 1.18, .12), (0, 1.18, .24)], 3), .062, 9, P('copper')).gloss(.8)
    pipe += join([lathe([(.066, 0), (.082, .01), (.082, .05), (.066, .06)], 12, P('brass'), smooth=30).gloss(1).move(0, y, 0) for y in (.42, .74)]) + lathe([(.066, 0), (.10, .03), (.115, .10), (.10, .105)], 14, P('brass'), smooth=40).gloss(1).rx(90).move(0, 1.18, .20) + ball(.092, '#bfe6ea', 12, 6, sy=.34).gloss(1).rx(90).move(0, 1.18, .285)
    pipe += tube([(-.19, .56, 0), (.19, .56, 0)], .018, 5, P('brass')) + join([lathe([(.030, 0), (.034, .05), (.028, .10)], 7, P('red'), smooth=40).rz(90 * s).move(-s * .15, .56, 0) for s in (-1, 1)])
    helmet = dome(.17, .15, P('mustard'), 14, 5).gloss(.6) + torus(.172, .020, P('mustard'), 16, 4).rx(90).move(0, .012, 0) + box(.05, .03, .30, dark(P('mustard'), .12), b=0).move(0, .13, 0).scale(1, 1, .9) + cyl(.045, .05, P('tin'), 9, b=.006).rx(90).move(0, .085, .155) + ball(.036, P('warm'), 7, 5, sz=.5).glow(.05).move(0, .085, .21)
    sign = matchstick(.50, .026, head='teal') + extrude([(-.24, -.07), (.14, -.07), (.23, 0), (.14, .07), (-.24, .07)], .035, P('wood_l'), b=.006).move(-.02, .40, .035) + join([tube([(x + dx, y, .056) for dx, y in ((-.045, .395), (-.022, .412), (0, .395), (.022, .378), (.045, .395))], .008, 3, P('blue')) for x in (-.14, -.03, .08)])
    D['periscope'] = hill + pipe.anim(SPIN_Y, (0, 0, 0), .30) + helmet.rz(-16).rx(10).ry(28).move(.36, .15, .30) + sign.ry(-22).rz(4).move(-.46, .02, .22) + join([pebble(.05, c, k).move(x, 0, z) for k, (c, x, z) in enumerate((('stone', .56, .06), ('soil', -.10, .58), ('soil', .16, .56)))])

    # the singer's stage: a bottle cap in front of half a teacup
    cup = [(.30, .10), (.34, .12), (.62, .30), (.80, .62), (.88, 1.02), (.90, 1.30), (.87, 1.32)]
    ins = [(.84, 1.30), (.82, 1.02), (.74, .64), (.56, .33), (.30, .16)]
    n = 22
    shell = lathe(cup, n, P('white'), cols=[P('white'), P('white'), P('white'), P('blue'), P('white'), P('mustard'), P('mustard')], smooth=60, arc=180).gloss(.85)
    inner = lathe([(r, y) for r, y in ins[::-1]], n, P('cream'), smooth=60, arc=180)
    for k in ('P', 'N', 'C', 'G', 'E', 'A', 'T'):
        setattr(inner, k, getattr(inner, k)[:, ::-1])
    inner.N = -inner.N
    shell += inner.gloss(.5)
    shell = shell.ry(90)                            # the lathe starts at +Z: the bowl belongs at the back
    rim = []
    for s in (-1, 1):
        o = [(s * r, y, .0) for r, y in cup]
        i2 = [(s * r, y, .0) for r, y in ins]
        rim.append(tube(o + i2[:1], .022, 5, P('white')).gloss(.8))
    handle = tube([(0, .80 + math.cos(q) * .28, -(.60 + (.50 + math.cos(q) * .28) * .36) - math.sin(q) * .24) for q in np.linspace(.0, math.pi, 10)], .055, 6, P('white')).gloss(.8)
    floor = cap_bottle(.92, .16, 'red') + disc(.76, .012, 'wood_l', 24, 0).rx(-90).move(0, .156, 0) + join([box(.012, .004, 1.44 * math.sqrt(max(0, 1 - (x / .76) ** 2)), P('wood_d'), b=0).move(x, .170, 0) for x in (-.5, -.25, 0, .25, .5)])
    mic = lathe([(.09, 0), (.10, .015), (.02, .03)], 10, P('ink'), smooth=40) + tube([(0, .02, 0), (0, .52, 0)], .012, 4, P('tin')) + ball(.052, P('tin'), 9, 6).gloss(.9).move(0, .57, .01) + lathe([(.026, .49), (.040, .55)], 8, P('ink'), smooth=40)
    lights = join([ball(.042, P(c), 7, 5).glow(.05 + .13 * k).move(math.sin(q) * .84, .17, math.cos(q) * .84) for k, (c, q) in enumerate(zip(('mustard', 'red', 'teal', 'orange', 'rose'), np.linspace(-.85, .85, 5)))])
    curt = join([lathe([(.075, 0), (.055, .30), (.065, .72), (.040, .98)], 9, P('berry'), smooth=60, wob=lambda q, y: 1 + .16 * math.cos(q * 4)).move(s * .72, .18, -.06) + torus(.062, .016, P('gold'), 9, 4).rx(90).gloss(1).move(s * .72, .52, -.06) for s in (-1, 1)])
    swag = banner((-.84, 1.30, .02), (.84, 1.30, .02), .16, 9)
    notes = note(1.0, 'ink').move(-.34, .92, -.18).anim(BOB, amp=.05) + note(.85, 'red').move(.36, 1.04, -.20).anim(BOB, amp=.05, phase=.45)
    D['bellstage'] = floor + (shell + handle).move(0, .06, -.06) + join(rim).move(0, .06, -.06) + mic.move(.0, .165, .30) + lights + curt + swag.move(0, .04, 0) + notes

    # the squirrel's best nut, found at last (or a very good copy)
    nut = lathe([(0, 0), (.05, .03), (.17, .13), (.245, .27), (.255, .40), (.235, .50)], 22, P('gold'), smooth=75).gloss(1)
    nut += lathe([(.028, -.05), (.03, .0), (.05, .035)], 7, P('brass'), smooth=40).gloss(1)
    cap = acorn_cap(.275, .20, '#a8742f', rows=4, per=14).move(0, .47, 0)
    stem = tube(spline([(0, .64, 0), (.01, .72, 0), (.05, .78, .01)], 3), [.030, .028, .026, .024, .024, .026, .030], 6, P('wood_d'))
    leaves = kite(.26, .15, 'leaf', .4).rx(-20).ry(110).move(.04, .72, .0) + kite(.22, .13, 'leaf_l', .4).rx(-14).ry(250).move(0, .71, 0)
    cushion = sdf(lambda p: np.maximum(sd_box(p, (0, .09, 0), (.37, .055, .37), .06) - .03 * np.clip(1 - (p[:, 0] ** 2 + p[:, 2] ** 2) / .12, 0, 1), -(np.linalg.norm(p - np.array([0, .30, 0]), axis=1) - .165)), (-.44, -.02, -.44), (.44, .26, .44), .052, P('berry'))
    cushion += join([ball(.034, P('gold'), 6, 4).gloss(1).move(x, .09, z) + tube([(x, .08, z), (x * 1.06, -.04, z * 1.06)], .014, 4, P('gold')) for x in (-.345, .345) for z in (-.345, .345)])
    base = lathe([(.44, 0), (.46, .05), (.40, .09), (.37, .13), (.37, .30), (.42, .34), (.43, .38), (0, .38)], 22, P('stone'), cols=[P('stone'), light(P('stone'), .2), P('stone'), P('stone'), light(P('stone'), .15), P('stone'), P('stone')], smooth=32)
    tag = extrude(round_rect(.20, .13, .03, 3), .012, P('cream'), b=0) + ball(.034, P('gold'), 7, 5, sz=.3, sy=1.2).gloss(1).move(-.035, 0, .008) + box(.035, .010, .006, P('ink'), b=0).move(.045, .01, .008) + box(.035, .010, .006, P('ink'), b=0).move(.045, -.025, .008)
    spark = join([(kite(.09, .035, 'warm', 0).rx(-90) + kite(.09, .035, 'warm', 0).rx(90) + kite(.09, .035, 'warm', 0).rx(-90).rz(90) + kite(.09, .035, 'warm', 0).rx(-90).rz(-90)).glow(.03).move(x, y, z).anim(BOB, amp=.04, phase=ph) for x, y, z, ph in ((-.30, 1.02, .22, 0), (.33, .86, .24, .35), (.18, 1.32, .16, .7))])
    D['goldnut'] = base + cushion.move(0, .37, 0) + (nut + cap + stem + leaves).rz(-7).move(0, .50, 0) + tag.rx(-12).move(.0, .22, .385) + spark
    return D


def P2(n):
    return hx(P(n))
