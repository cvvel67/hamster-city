"""Shop signs of workshop specialisations. s_<id> stands on the plot, i_<id> is the emblem alone (interface icon)."""
from hc.kit import *
import numpy as np
from hc.registry import model
from .civic import disc, gear

TONES = dict(volume='orange', thrift='leaf_d', quality='plum', near='blue', garden='rose', crowd='teal', cozy='red', attic='navy',
             bulk='wood_d', deli='mustard', shelves='teal', depot='blue', reading='navy', school='leaf_d', fame='plum', tips='orange')


def poly(pts, color, t=.05, b=0):
    return extrude(pts, t, P(color), b=b).move(0, 0, t / 2)


def star(r=.2, k=.46, color='gold', n=5):
    return poly([((r if i % 2 == 0 else r * k) * math.sin(i * math.pi / n), (r if i % 2 == 0 else r * k) * math.cos(i * math.pi / n)) for i in range(n * 2)], color).gloss(1)


def heart(r=.19, color='cream'):
    pts = []
    for i in range(22):
        a = 2 * math.pi * i / 22
        pts.append((r * math.sin(a) ** 3, r * (.8125 * math.cos(a) - .3125 * math.cos(2 * a) - .125 * math.cos(3 * a) - .0625 * math.cos(4 * a)) + .02))
    return poly(pts[::-1], color)


def face(color='#f0b46c', r=.10):
    g = disc(r, .05, color, 14, 0) + join([disc(r * .42, .04, color, 8, 0).move(s * r * .72, r * .82, 0) for s in (-1, 1)])
    return g + join([disc(r * .14, .02, 'ink', 6, 0).move(s * r * .38, r * .12, .05) for s in (-1, 1)]) + disc(r * .5, .012, 'cream', 10, 0).move(0, -r * .34, .05)


def book(color='red'):
    g = None
    for s in (-1, 1):
        half = box(.20, .28, .03, P(color), b=0, base=False).move(s * .105, 0, 0) + box(.17, .24, .03, P('white'), b=0, base=False).move(s * .095, 0, .022)
        half += join([box(.11, .014, .01, P('stone_d'), b=0, base=False).move(s * .10, .06 - i * .05, .042) for i in range(3)])
        half = half.ry(-s * 14)
        g = half if g is None else g + half
    return g.move(0, 0, .04)


def emblem(k):
    if k == 'volume':
        return gear(.21, 9, .06).move(0, 0, .03)
    if k == 'thrift':
        return leaf(.44, .30, P('leaf_l'), fold=.12, bend=.1, n=5).rx(-90).move(0, -.22, .05).rz(-32) + tube([(-.12, -.20, .05), (-.17, -.25, .05)], .018, 5, P('leaf_l'))
    if k == 'quality':
        return star(.23) + join([poly([(-.05, 0), (.05, 0), (.05, -.16), (0, -.11), (-.05, -.16)], 'red', .03).move(s * .07, -.15, -.0).rz(s * 12) for s in (-1, 1)])
    if k == 'near':
        return poly([(-.20, -.07), (.02, -.07), (.02, -.17), (.22, 0), (.02, .17), (.02, .07), (-.20, .07)], 'cream')
    if k == 'garden':
        return join([disc(.082, .04, 'cream', 10, 0).move(.125 * math.cos(a), .125 * math.sin(a), 0) for a in np.linspace(0, 2 * math.pi, 7)[:-1]]) + disc(.075, .07, 'mustard', 12, 0)
    if k == 'crowd':
        return face('#e59a4e', .10).move(-.12, -.05, 0) + face('#d9d2c6', .10).move(.12, -.05, 0) + face('#a9713f', .10).move(0, .10, -.01)
    if k == 'cozy':
        return heart(.23, 'cream')
    if k == 'attic':
        return poly([(-.09, -.10), (.09, -.10), (.09, -.02), (.16, .08), (.15, .18), (.08, .25), (-.08, .25), (-.15, .18), (-.16, .08), (-.09, -.02)], 'warm') + box(.14, .09, .07, P('tin'), b=0).move(0, -.21, .035)
    if k == 'bulk':
        return box(.34, .30, .06, P('wood_l'), b=.0, base=False).move(0, 0, .03) + join([box(.36, .05, .08, P('wood'), b=0, base=False).move(0, y, .035) for y in (-.13, .13)]) + box(.40, .045, .075, P('wood'), b=0, base=False).rz(41).move(0, 0, .035)
    if k == 'deli':
        return poly([(.21 * math.cos(a), .17 * math.sin(a) - .04) for a in np.linspace(0, math.pi, 12)] + [(-.19, -.11), (.19, -.11)], '#c9803a', .09) + join([box(.028, .13, .03, P('cream'), b=0, base=False).rz(-24).move(x, .03, .10) for x in (-.09, .01, .10)])
    if k == 'shelves':
        return join([box(.15, .13, .07, P(c), b=0, base=False).move(x, y, .035) for x, y, c in ((-.09, -.10, 'cream'), (.09, -.10, 'mustard'), (0, .05, 'red'))]) + box(.42, .03, .08, P('wood_l'), b=0, base=False).move(0, -.185, .04)
    if k == 'depot':
        return torus(.18, .032, P('cream'), 18, 5).move(0, 0, .03) + join([box(.026, .34, .03, P('cream'), b=0, base=False).rz(a).move(0, 0, .03) for a in (0, 60, 120)]) + disc(.05, .07, 'brass', 10, 0).gloss(1)
    if k == 'reading':
        return book('red')
    if k == 'school':
        return lathe([(.19, -.12), (.175, -.08), (.12, .02), (.09, .12), (.03, .17), (0, .175)], 14, P('gold'), smooth=60).gloss(1).scale(1, 1, .45).move(0, 0, .05) + ball(.04, P('iron'), 6, 4).move(0, -.15, .06) + torus(.035, .012, P('gold'), 8, 4).move(0, .20, .05)
    if k == 'fame':
        n = join([disc(.066, .05, 'cream', 12, 0).scale(1.15, .85, 1).move(x, y, 0) for x, y in ((-.11, -.13), (.11, -.09))])
        return n + box(.028, .28, .05, P('cream'), b=0).move(-.053, -.13, .025) + box(.028, .28, .05, P('cream'), b=0).move(.170, -.09, .025) + box(.25, .06, .05, P('cream'), b=0, base=False).rz(10).move(.058, .17, .025)
    if k == 'tips':
        s = poly([(0, .23), (.08, .10), (.12, -.04), (.09, -.16), (0, -.21), (-.09, -.16), (-.12, -.04), (-.08, .10)], 'cream', .07)
        return (s + join([box(.022, h, .02, P('ink'), b=0, base=False).move(x, -.03, .075) for x, h in ((-.055, .16), (0, .26), (.055, .16))])).rz(-14)


def prop(k):
    """A small honest hint of the choice at the foot of the post."""
    if k in ('volume', 'bulk'):
        return sack(.13, 'paper', None, 2).move(.24, 0, .05) + sack(.11, 'straw', None, 4).move(.06, 0, .20)
    if k in ('thrift', 'deli', 'tips'):
        return barrel(.13, .26, 'wood').move(.24, 0, .08)
    if k in ('quality', 'garden', 'cozy'):
        return flowerbox(.42, 'wood_l', len(k), ('red', 'mustard', 'cream')).move(.12, .09, .16)
    if k in ('near', 'depot', 'shelves'):
        return crate(.24, .18, 'mustard', seed=3).move(.23, 0, .10)
    return lantern(.2).move(.22, .10, .08) + pebble(.07, 'stone', 2).move(.05, 0, .18)


@model('specs', 'specs')
def specs():
    out = {}
    for k, tone in TONES.items():
        plate = disc(.34, .06, tone, 22, .012).move(0, 0, -.03) + torus(.335, .032, P('wood_l'), 22, 6)
        em = emblem(k)
        sign = plate + em.c().move(0, 0, .03) + em.c().ry(180).move(0, 0, -.03)
        board = sign.move(0, 1.00, .0)
        post = lathe([(.06, 0), (.045, .06), (.038, .70), (.05, .72)], 8, P('wood_d'), smooth=50) + pebble(.10, 'stone', 1).move(-.08, 0, .04) + pebble(.075, 'stone_d', 3).move(.07, 0, -.05)
        cap = extrude([(-.30, 0), (0, .15), (.30, 0), (.26, -.035), (0, .10), (-.26, -.035)], .16, P('wood_d'), b=0).move(0, 1.34, 0)
        out['s_' + k] = post + board + cap + prop(k)
        out['i_' + k] = disc(.34, .06, tone, 26, .012).move(0, 0, -.03) + torus(.335, .032, P('wood_l'), 26, 6) + em.c().move(0, 0, .03)
    return out
