"""Decorations, critters, vehicles and the great-project props."""
from hc.kit import *
import numpy as np
from hc.registry import model
from .homes import chimney, greens, mug
from .civic import umbrella, gear, flag, disc, paper_boat
from .raw import strawberry
from .craft import bread, toy_block, jam_jar
from .keepsakes import keepsakes
from .feasts import seasonal


def star(r, t, color, b=.01, inner=.44):
    return extrude([(math.cos(math.radians(90 + 36 * i)) * (r if i % 2 == 0 else r * inner), math.sin(math.radians(90 + 36 * i)) * (r if i % 2 == 0 else r * inner)) for i in range(10)], t, P(color), b=b)


def bloom(r=.12, color='rose', center='mustard', n=5):
    return lathe([(r, 0), (r * .7, r * .16), (0, r * .24)], n * 3, P(color), smooth=70, wob=lambda q, y: .66 + .34 * abs(math.cos(q * n / 2))) + ball(r * .28, P(center), 6, 4, sy=.6).move(0, r * .22, 0)


@model('decor', 'deco')
def deco():
    D = {}
    D['lamp'] = cyl(.20, .06, P('stone'), 10, b=.015) + tube(spline([(0, .04, 0), (.02, .7, 0), (.0, 1.18, 0), (.14, 1.40, 0), (.30, 1.34, 0)], 4), .035, 6, P('leaf_d')) + kite(.26, .13, 'leaf', .4).ry(200).move(0, .38, 0) + kite(.26, .13, 'leaf', .4).ry(40).move(0, .62, 0) + (lathe([(.13, 0), (.15, .06), (.10, .20), (.03, .26)], 10, P('warm'), smooth=60).glow(.03) + lathe([(.17, .10), (.10, .24), (.03, .30)], 10, P('lav'), smooth=40)).move(.30, 1.02, 0).anim(SWAY, (.30, 1.32, 0), .6)
    D['bench'] = join([popsicle(.82, .13, .035, c).move(0, .24, z) for c, z in (('wood_l', .06), ('wood', -.09))]) + popsicle(.82, .13, .035, 'wood_l').rx(74).move(0, .42, -.20) + join([matchstick(.24, .03, burnt=True).move(x, 0, z) for x in (-.28, .28) for z in (-.10, .10)]) + matchstick(.50, .025, burnt=True).move(-.28, 0, -.20) + matchstick(.50, .025, burnt=True).move(.28, 0, -.20)
    D['flowerbed'] = button(.42, .12, 'teal', 0) + cyl(.31, .11, P('soil'), 14, b=0) + join([flower(.24 + .07 * (k % 3), ('rose', 'mustard', 'white', 'lav', 'red')[k % 5], seed=k, r=.075).move(math.cos(k * 2.4) * .22 * math.sqrt(k / 8), .10, math.sin(k * 2.4) * .22 * math.sqrt(k / 8)) for k in range(9)])
    D['fence'] = fence(1.02, .36, 5, seed=4)
    ft = thimble(.42, .30, 'tin').move(0, .0, 0)
    bas = lathe([(.86, 0), (.90, .06), (.90, .24), (.84, .28), (.76, .28), (.74, .14), (0, .12)], 24, P('sky'), cols=[P('cream'), P('sky'), P('cream'), P('cream'), dark(P('sky'), .1), '#7fc4d2'], smooth=40).gloss(.6)
    D['fountain'] = bas + cyl(.14, .66, P('tin'), 10, b=.01).gloss(.8) + lathe([(.12, 0), (.40, .10), (.44, .14), (.38, .12), (0, .08)], 18, P('tin'), cols=[P('tin'), light(P('tin'), .3), P('tin'), '#7fc4d2'], smooth=50).gloss(.9).move(0, .62, 0) + thimble(.12, .18, 'brass').move(0, .72, 0) + join([tube(spline([(0, .92, 0), (math.cos(a) * .12, 1.10, math.sin(a) * .12), (math.cos(a) * .30, .98, math.sin(a) * .30), (math.cos(a) * .36, .74, math.sin(a) * .36)], 3), .018, 4, '#bfe8ec').gloss(1) for a in np.linspace(0, 6.283, 7)[:-1]]) + join([ball(.03, '#dff6f6', 5, 3).move(math.cos(k * 1.05) * .40, .18, math.sin(k * 1.05) * .40).anim(BUBBLE, (math.cos(k * 1.05) * .40, .18, math.sin(k * 1.05) * .40), .22, k / 6) for k in range(6)])
    D['pinwheel'] = matchstick(1.30, .035, head='red') + join([quads([(0, 0, 0), (.36, .05, .02), (.40, .34, 0), (.05, .30, .06)], [(0, 1, 2, 3), (3, 2, 1, 0)], P(('red', 'mustard', 'teal', 'sky')[k])).rz(k * 90).move(0, 1.22, .08) for k in range(4)]).anim(SPIN_Z, (0, 1.22, .08), 2.4) + ball(.045, P('gold'), 6, 4).move(0, 1.22, .13)
    kn = extrude([(-.20, .30), (.20, .30), (.17, .48), (.24, .78), (.20, 1.02), (.10, 1.14), (.02, 1.22), (-.02, 1.12), (-.26, .94), (-.36, .80), (-.30, .70), (-.16, .74), (-.06, .70), (-.18, .50)], .24, P('ink'), b=.045, seg=2).gloss(.7)
    D['knight'] = lathe([(.34, 0), (.36, .05), (.30, .12), (.26, .16), (.28, .22), (.22, .30), (0, .30)], 18, P('ink'), smooth=45).gloss(.7) + kn + ball(.03, P('white'), 6, 4).move(-.12, .96, .13) + ball(.03, P('white'), 6, 4).move(-.12, .96, -.13)
    D['stringlights'] = join([matchstick(1.35, .03, head='teal').move(x, 0, 0) for x in (-.44, .44)]) + tube(sag_pts((-.44, 1.33, 0), (.44, 1.33, 0), .16, 8), .009, 3, P('ink'), round_caps=False) + join([ball(.055, P(c), 7, 5, sy=1.25).glow(.05 + k * .18).move(-.44 + .88 * q, 1.33 - .16 * 4 * q * (1 - q) - .07, 0) for k, (c, q) in enumerate((('red', .12), ('mustard', .31), ('teal', .5), ('orange', .69), ('rose', .88)))])
    D['table'] = mushroom(.46, .36, 'red', True, 2) + join([mushroom(.22, .13, 'orange', False, k).move(math.cos(a) * .42, 0, math.sin(a) * .42) for k, a in enumerate((.3, 2.4, 4.5))]) + (lathe([(.03, 0), (.05, .05), (.055, .07)], 8, P('white'), smooth=50)).move(.06, .47, .05)

    def topi(p):
        d = smin(sd_ell(p, (0, .44, 0), (.30, .30, .28)), sd_ell(p, (0, .84, .02), (.25, .21, .23)), .08)
        for s in (-1, 1):
            d = np.minimum(d, sd_ell(p, (s * .19, 1.02, -.01), (.09, .09, .05)))
            d = smin(d, sd_ell(p, (s * .20, .46, .20), (.08, .08, .10)), .04)
            d = smin(d, sd_ell(p, (s * .14, .18, .16), (.10, .08, .14)), .04)
        return d + .012 * np.sin(p[:, 0] * 46) * np.sin(p[:, 1] * 43) * np.sin(p[:, 2] * 45)
    tp = sdf(topi, (-.45, .05, -.42), (.45, 1.2, .45), .072, P('leaf_d')).paint(lambda p, n, q: q * (.80 + .36 * np.clip(p[:, 1:2], 0, 1)) + .05 * np.clip(n[:, 1:2], 0, 1)).sway(0, 1.2, .15)
    D['topiary'] = lathe([(.26, 0), (.32, .16), (.35, .16), (.35, .22), (.28, .22), (0, .18)], 14, P('terra'), smooth=35) + tp + ball(.035, P('red'), 6, 4).move(0, .84, .25) + ball(.03, P('ink'), 6, 4).move(-.10, .90, .215) + ball(.03, P('ink'), 6, 4).move(.10, .90, .215)
    D['pondlet'] = lathe([(.80, 0), (.92, .10), (.96, .16), (.88, .15), (.70, .06), (0, .05)], 26, P('white'), cols=[P('white'), P('blue'), P('white'), P('white'), '#7fc4d2'], smooth=50).gloss(.8) + (lathe([(.14, 0), (.15, .012), (0, .015)], 10, P('leaf'), smooth=60) + bloom(.09, 'pink', 'mustard', 6).move(.02, .02, 0)).move(.24, .075, .12) + (ball(.12, P('mustard'), 9, 6, sy=.75, sz=1.25) + ball(.075, P('mustard'), 8, 6).move(0, .13, .11) + ball(.03, P('orange'), 5, 3, sz=1.5, sy=.5).move(0, .12, .19) + ball(.012, P('ink'), 4, 3).move(-.03, .155, .175) + ball(.012, P('ink'), 4, 3).move(.03, .155, .175)).move(-.28, .12, -.10).anim(BOB, amp=.012)
    cp = lathe([(.84, 0), (.88, .05), (.88, .14), (.80, .18), (.78, .13), (0, .13)], 28, P('brass'), cols=[P('brass'), P('brass'), light(P('brass'), .2), P('brass'), P('cream')], smooth=40).gloss(.9)
    cp += join([box(.03, .012, .12 if k % 2 else .20, P('ink'), b=0).move(0, .13, .62).ry(k * 45) for k in range(8)])
    cp += (quads([(-.09, .20, 0), (0, .20, .56), (.09, .20, 0)], [(0, 1, 2)], P('red')) + quads([(-.09, .20, 0), (0, .20, -.56), (.09, .20, 0)], [(2, 1, 0)], P('white'))).anim(ROCK_Z, (0, .2, 0), .0) + cyl(.06, .10, P('brass'), 8, b=.01).gloss(1).move(0, .13, 0)
    D['compass'] = cp
    shell = join([torus(.20 - .045 * k, .115 - .022 * k, mix(P('copper'), P('straw'), k * .28), 14, 7).move(.0, .02 * k, 0) for k in range(4)])
    sn = tube(spline([(0, .05, -.42), (0, .06, 0), (0, .07, .30), (0, .22, .42), (0, .34, .44)], 3), [.02, .05, .075, .085, .09, .09, .09, .09, .085, .075, .075, .07, .07], 7, '#d9c3a0') + ball(.085, '#d9c3a0', 9, 6).move(0, .36, .45) + join([tube([(s * .03, .40, .46), (s * .08, .54, .50)], .014, 4, '#d9c3a0') + ball(.028, P('ink'), 6, 4).move(s * .08, .555, .50) for s in (-1, 1)])
    D['snail'] = sn + shell.ry(90).move(0, .32, -.04)
    D['balloons'] = cyl(.10, .10, P('red'), 8, b=.01) + join([(ball(.17, P(c), 10, 7, sy=1.18).gloss(.7).move(x, y, z) + tube([(x, y - .19, z), (0, .10, 0)], .006, 3, P('white'))).anim(BOB, amp=.05, phase=ph) for c, x, y, z, ph in (('red', -.16, 1.10, .02, 0), ('mustard', .16, 1.22, -.04, .3), ('sky', .0, 1.42, .06, .6))])
    tl = lathe([(.0, 0), (.13, .05), (.17, .18), (.15, .30), (.12, .36)], 9, P('rose'), smooth=70)
    D['tulips'] = join([(tube([(0, 0, 0), (lx, h, 0)], .022, 5, P('leaf_d')) + lathe([(0, 0), (.10, .05), (.125, .16), (.09, .28)], 9, P(c), smooth=40, wob=lambda a, y: 1 + .10 * math.cos(a * 3)).move(lx, h - .02, 0) + kite(h * .7, .16, 'leaf', .5).rx(-52).ry(k * 100)).ry(k * 70).move(math.cos(k * 2.1) * .20, 0, math.sin(k * 2.1) * .20) for k, (c, h, lx) in enumerate((('red', .74, .04), ('mustard', .62, -.03), ('rose', .84, .02), ('white', .54, .05), ('orange', .68, -.04)))]).sway(0, 1, .6)
    st = lathe([(.90, 0), (.92, .05), (.88, .11), (.72, .12), (.73, .20), (.69, .24), (.52, .26), (.47, .34), (.45, .74), (.50, .82), (.60, .85), (.60, .93), (.55, .96), (0, .96)], 24, P('stone'), cols=[P('stone_d'), P('stone_d'), P('stone'), P('stone'), P('stone')] + [mix(P('stone'), P('white'), .35)] * 5 + [P('stone')] * 4, smooth=30)
    st += torus(.585, .022, P('gold'), 24, 5).rx(90).move(0, .89, 0).gloss(.9)
    st += (extrude(round_rect(.60, .30, .05), .04, P('gold'), b=.008).gloss(.9) + extrude(round_rect(.50, .21, .03), .046, mix(P('gold'), P('wood_d'), .55), b=0) + join([box(w, .016, .052, P('cream'), b=0).move(0, y, 0) for w, y in ((.30, .045), (.40, -.005), (.24, -.052))])).rx(-6).move(0, .55, .475)
    st += join([bloom(.085, ('rose', 'white', 'mustard', 'pink')[k % 4]).rx(-18).ry(a).move(math.sin(math.radians(a)) * .80, .13, math.cos(math.radians(a)) * .80) for k, a in enumerate((38, 62, 88, 118, 150, 182, 214, 246, 272, 298, 322))])
    st += join([kite(.20, .10, ('leaf', 'leaf_d', 'leaf_l')[k % 3], .4).rx(-40).ry(k * 47 + 20).move(math.sin(math.radians(k * 47 + 20)) * .74, .10, math.cos(math.radians(k * 47 + 20)) * .74) for k in range(8) if abs(((k * 47 + 20) + 180) % 360 - 180) > 30])
    D['statue'] = st
    D['swing'] = join([tube([(s * .52, 0, .30), (s * .44, 1.32, 0), (s * .52, 0, -.30)], .04, 5, P('wood_l'), round_caps=False) for s in (-1, 1)]) + tube([(-.52, 1.32, 0), (.52, 1.32, 0)], .04, 6, P('wood_d')) + (join([tube([(s * .26, 1.32, 0), (s * .26, .40, 0)], .012, 3, P('cream')) for s in (-1, 1)]) + popsicle(.72, .24, .04, 'red').move(0, .36, 0)).anim(ROCK_X, (0, 1.32, 0), .30) + umbrella(.62, 1.40, ('mustard', 'cream'), 8, pole=False)
    ar = [tube([(s * .62, 0, z), (s * .60, .9, z), (s * .36, 1.36, z), (0, 1.50, z)], .04, 5, P('white')) for s in (-1, 1) for z in (-.16, .16)]
    for k in range(15):
        a = math.pi * k / 14
        q = (math.cos(a) * .62, .12 + math.sin(a) * 1.34, .0)
        ar.append(kite(.26, .20, ('leaf', 'leaf_d', 'leaf_l')[k % 3], .4).rx(-24).ry(k * 77).move(*q))
        ar.append(bloom(.085, ('rose', 'white', 'pink')[k % 3]).rx(70 if k % 2 else 110).move(q[0] * 1.02, q[1], .20 if k % 2 else -.20))
    D['arch'] = join(ar)
    D['cactus'] = lathe([(.20, 0), (.26, .20), (.29, .20), (.29, .26), (0, .24)], 12, P('mustard'), smooth=35) + lathe([(.15, .20), (.20, .40), (.20, .72), (.14, .90), (0, .96)], 16, '#5f9a57', smooth=60, wob=lambda a, y: 1 + .06 * math.cos(a * 8)) + tube([(.18, .52, 0), (.34, .56, 0), (.36, .76, 0)], .075, 7, '#6fae62') + tube([(-.18, .60, 0), (-.32, .64, 0), (-.33, .80, 0)], .065, 7, '#6fae62') + bloom(.09, 'pink').move(0, .95, 0) + bloom(.06, 'rose').move(.36, .82, 0)
    D['signpost'] = matchstick(1.05, .04, head='red') + extrude([(-.36, -.09), (.26, -.09), (.38, 0), (.26, .09), (-.36, .09)], .05, P('wood_l'), b=.01).ry(10).move(.08, .84, .03) + extrude([(.32, -.08), (-.22, -.08), (-.34, 0), (-.22, .08), (.32, .08)], .05, P('mustard'), b=.01).ry(-14).move(-.06, .60, .03) + greens(3, [(.18, .10, 't')])
    D['gumball'] = lathe([(.24, 0), (.26, .05), (.18, .14), (.22, .34), (.24, .40)], 14, P('red'), smooth=35).gloss(.7) + ball(.30, '#e8f4f0', 14, 9).gloss(1).move(0, .64, 0) + join([ball(.07, P(('red', 'mustard', 'teal', 'sky', 'rose', 'orange')[k % 6]), 6, 4).move(math.cos(k * 2.4) * .235, .58 + .07 * (k % 4) - .05, math.sin(k * 2.4) * .235) for k in range(14)]) + lathe([(.22, 0), (.18, .06), (0, .12)], 14, P('red'), smooth=40).gloss(.7).move(0, .90, 0) + box(.12, .10, .05, P('tin'), b=.01).move(0, .18, .20)
    pn = lathe([(.30, 0), (.27, .03), (0, .05)], 3, P('white'), smooth=10)
    D['kite'] = matchstick(.30, .03) + tube(spline([(0, .28, 0), (.10, .8, .1), (-.05, 1.3, .05), (.12, 1.78, .1)], 3), .007, 3, P('white')) + (extrude([(0, -.34), (.24, .04), (0, .30), (-.24, .04)], .015, P('red'), b=0) + extrude([(0, -.34), (.24, .04), (0, .04)], .018, P('mustard'), b=0) + join([extrude([(-.05, 0), (.05, 0), (0, -.08)], .012, P(('teal', 'mustard', 'sky')[k]), b=0).move(.02 * (-1) ** k, -.40 - k * .12, 0) for k in range(3)])).rz(-18).move(.12, 2.04, .1).anim(ROCK_Z, (.12, 1.5, .1), .16)
    D['mailbox'] = matchstick(.62, .04) + (box(.30, .22, .40, P('red'), b=.04) + dome(.15, .10, P('red'), 10, 3).scale(1, 1, 1.25).move(0, .20, 0) + quads([(0, 0, 0), (0, .16, 0), (0, .16, .14), (0, .08, .14)], [(0, 1, 2, 3), (3, 2, 1, 0)], P('mustard')).move(.16, .12, -.05)).gloss(.4).move(0, .58, 0) + greens(9, [(.12, .06, 'f')])
    D.update(keepsakes())
    D.update(seasonal())
    return D


def wing(L, W, color):
    c = P(color)
    V = [(0, 0, 0), (W * .5, 0, L * .30), (W * .55, 0, L * .75), (W * .10, 0, L), (-W * .35, 0, L * .7), (-W * .25, 0, L * .2)]
    a = quads(V, [(0, 1, 2, 3, 4, 5)], c, smooth=80)
    a.N[:] = (0, 1, 0)
    b = Geo(a.P[:, ::-1] - np.array([0, .004, 0]), -a.N[:, ::-1], a.C[:, ::-1])
    return a + b


@model('critters', 'deco', ground=False)
def critters():
    D = {}
    for nm, c1, c2 in (('butter_a', 'orange', 'mustard'), ('butter_b', 'sky', 'white'), ('butter_c', 'rose', 'pink')):
        g = ball(.022, P('ink'), 6, 4, sz=3.2)
        for s in (-1, 1):
            w = (wing(.20, .20, c1).ry(s * 62) + wing(.14, .15, c2).ry(s * 118)).move(0, .01, 0)
            g += w.anim(FLAP, (0, .01, 0), .95 * s)
        D[nm] = g
    lb = ball(.09, P('red'), 10, 6, sy=.75).gloss(.8) + ball(.05, P('ink'), 7, 5, sy=.8).move(0, .0, .085) + join([ball(.018, P('ink'), 5, 3).move(x, y, z) for x, y, z in ((-.045, .055, .02), (.045, .055, .02), (-.05, .045, -.035), (.05, .045, -.035))]) + box(.006, .02, .15, P('ink'), b=0).move(0, .052, -.01)
    D['ladybug'] = lb.move(0, .06, 0)
    D['bee'] = bee(.05)
    bd = ball(.16, P('sky'), 12, 8, sz=1.3) + ball(.115, P('sky'), 10, 7).move(0, .13, .15) + ball(.10, P('cream'), 8, 6, sz=1.1).move(0, -.04, .07) + lathe([(.032, 0), (0, .09)], 6, P('orange'), smooth=30).rx(90).move(0, .13, .25) + ball(.017, P('ink'), 5, 3).move(-.07, .16, .22) + ball(.017, P('ink'), 5, 3).move(.07, .16, .22) + kite(.24, .13, 'blue', .2).ry(180).move(0, .04, -.16)
    for s in (-1, 1):
        bd += wing(.34, .22, 'blue').ry(s * 96).move(s * .10, .06, .03).anim(FLAP, (s * .10, .06, 0), .8 * s)
    D['bird'] = bd
    D['firefly'] = ball(.035, P('warm'), 6, 4).glow(.03)
    lf = kite(.5, .34, 'mustard', .3)
    D['leaf'] = lf.move(0, 0, -.25)
    D['snowflake'] = ball(.03, P('white'), 5, 3)
    D['petal'] = kite(.12, .10, 'pink', .4).move(0, 0, -.06)
    return D


@model('vehicles', 'deco')
def vehicles():
    D = {}
    shell = join([torus(.26 - .058 * k, .15 - .028 * k, mix(P('copper'), P('straw'), k * .28), 14, 7).move(.0, .025 * k, 0) for k in range(4)])
    body = tube(spline([(0, .05, -.55), (0, .07, 0), (0, .09, .38), (0, .28, .54), (0, .44, .56)], 3), [.02, .06, .095, .11, .115, .115, .115, .115, .11, .10, .10, .09, .09], 8, '#d9c3a0') + ball(.11, '#d9c3a0', 10, 7).move(0, .47, .57) + join([tube([(s * .04, .52, .58), (s * .10, .70, .63)], .018, 4, '#d9c3a0') + ball(.036, P('ink'), 7, 5).move(s * .10, .72, .63) for s in (-1, 1)]) + ball(.02, P('ink'), 4, 3).move(-.05, .49, .665) + ball(.02, P('ink'), 4, 3).move(.05, .49, .665)
    snail = body + shell.ry(90).move(0, .42, -.05) + torus(.13, .022, P('red'), 12, 4).move(0, .34, .54).rx(0)
    cart = box(.62, .08, .72, P('wood'), b=.015).move(0, .22, 0) + join([box(.62, .16, .04, P('wood_l'), b=0).move(0, .30, z) for z in (-.34, .34)]) + join([box(.04, .16, .72, P('wood_l'), b=0).move(x, .30, 0) for x in (-.29, .29)]) + join([(button(.19, .05, 'mustard', 4).rz(90).move(x, .19, z)).anim(SPIN_X, (x, .19, z), -1.0) for x in (-.40, .36) for z in (-.20, .20)]) + tube([(0, .24, .36), (0, .30, .78)], .025, 5, P('wood_d'))
    load = sack(.15, 'paper', 'mustard', 2).move(-.13, .30, .12) + crate(.26, .18, 'berry', seed=5).move(.12, .30, -.14) + sack(.13, 'straw', None, 4).move(.14, .30, .18)
    D['snail_cart'] = snail.move(0, 0, .95) + (cart + load).move(0, 0, -.25)
    car = box(.52, .20, .92, P('red'), b=.05).gloss(.8).move(0, .14, 0) + box(.44, .24, .42, P('cream'), b=.05).gloss(.6).move(0, .32, -.12) + box(.46, .14, .28, P('pane'), b=0).gloss(1).move(0, .36, -.12) + box(.40, .14, .44, P('pane'), b=0).gloss(1).move(0, .36, -.12) + join([button(.13, .05, 'ink', 0).rz(90).move(x, .13, z) for x in (-.29, .24) for z in (-.28, .28)]) + join([ball(.05, P('warm'), 7, 5).glow(.03).move(x, .24, .46) for x in (-.16, .16)]) + box(.46, .05, .06, P('tin'), b=.01).gloss(1).move(0, .14, .46)
    ky = tube([(0, 0, 0), (0, .16, 0)], .022, 5, P('brass')) + torus(.075, .022, P('brass'), 10, 4).move(-.075, .22, 0) + torus(.075, .022, P('brass'), 10, 4).move(.075, .22, 0)
    D['tincar'] = car + ky.gloss(1).move(0, .54, -.12).anim(SPIN_Y, (0, 0, -.12), 4.0)
    D['caravan'] = box(.70, .56, 1.05, P('teal'), b=.06).move(0, .24, 0) + dome(.44, .26, P('mustard'), 14, 4).scale(.95, 1, 1.35).move(0, .78, 0) + door(.24, .42, 'red', step=False).rx(0).move(0, .26, .54) + window(.11, glow=.4).ry(90).move(.36, .56, 0) + join([button(.20, .05, 'red', 4).rz(90).move(x, .20, z) for x in (-.42, .37) for z in (-.30, .30)]) + chimney(.18, .96, -.2, .22, .05, 'copper', True, .08) + lantern(.16).move(.22, .66, .60)
    return D


def log_like():
    return join([popsicle(1.0, .16, .04, 'wood_l').ry(k * 8 - 8).move(0, .04 * k, 0) for k in range(4)])


@model('scaffold', 'deco')
def scaffold():
    """Building site dressing for a 1x1x1 footprint, scaled per building."""
    D = {}
    for n in (2, 3, 4):
        w = n - .25
        h = 1.7 + .25 * n
        parts = []
        for x in (-w / 2, w / 2):
            for z in (-w / 2, w / 2):
                parts.append(matchstick(h, .045, burnt=((x > 0) == (z > 0)), head='red').move(x, 0, z))
        for y in (h * .42, h * .82):
            for s in (-1, 1):
                parts += [tube([(-w / 2 - .08, y, s * w / 2), (w / 2 + .08, y, s * w / 2)], .028, 4, P('wood_l'), round_caps=False), tube([(s * w / 2, y + .05, -w / 2 - .08), (s * w / 2, y + .05, w / 2 + .08)], .028, 4, P('wood_l'), round_caps=False)]
        for k in range(int(w / .5)):
            parts.append(popsicle(.62, .24, .035, 'wood_l' if k % 2 else 'wood').ry(90).move(-w / 2 + .3 + k * .5, h * .42 + .06, -w / 2 + .1))
        parts += [ladder(h * .5, .26).rx(-10).move(w * .22, 0, w / 2 + .14), log_like().scale(.8).move(-w * .22, 0, w * .22), crate(.34, .2, None).move(w * .24, 0, .1), sack(.16, 'paper', None, 3).move(-w * .05, 0, -.2)]
        parts += [tube([(w / 2, h * .42, w / 2), (-w / 2, h * .82, w / 2)], .022, 4, P('wood'), round_caps=False), tube([(w / 2, h * .42, -w / 2), (w / 2, h * .82, w / 2)], .022, 4, P('wood'), round_caps=False)]
        D[f's{n}'] = join(parts)
        # a plot marked out for later: four pegs and a red thread
        c = [(-w / 2, -w / 2), (w / 2, -w / 2), (w / 2, w / 2), (-w / 2, w / 2)]
        plot = [matchstick(.44, .038, burnt=k == 1).rx(5 * (-1) ** k).rz(4 * (-1) ** (k // 2)).move(x, 0, z) for k, (x, z) in enumerate(c)]
        for k in range(4):
            a, b = c[k], c[(k + 1) % 4]
            plot.append(tube(sag_pts((a[0], .36, a[1]), (b[0], .36, b[1]), .07, 6), .016, 4, P('red'), round_caps=False))
        D[f'plan{n}'] = join(plot)
    # the drawing of the house to come, white pencil on blue paper
    white = hx('#f7f3e6')
    sheet = box(.92, .70, .02, P('blue'), b=.004) + box(.92, .06, .022, dark(P('blue'), .12), b=0).move(0, 0, .001)
    lines = [((-.24, .14), (.24, .14)), ((.24, .14), (.24, .38)), ((-.24, .38), (-.24, .14)), ((-.32, .35), (0, .60)), ((0, .60), (.32, .35)), ((-.32, .35), (.32, .35)), ((-.06, .14), (-.06, .28)), ((.06, .28), (.06, .14)), ((-.06, .28), (.06, .28))]
    drawn = join([tube([(a[0], a[1], .014), (b[0], b[1], .014)], .011, 4, white, round_caps=False) for a, b in lines])
    legs = join([matchstick(.92, .035, burnt=x > 0).move(x, -.24, -.05) for x in (-.38, .38)])
    D['drawing'] = (sheet + drawn + legs).rx(-14).move(0, .26, 0) + pebble(.10, 1).move(-.40, 0, .10) + tuft(.16, 3).move(.44, 0, .06)
    D['ribbon'] = tube([(-.9, .78, 0), (.9, .78, 0)], .03, 5, P('red')) + join([matchstick(.82, .04, head='mustard').move(x, 0, 0) for x in (-.9, .9)]) + ball(.10, P('red'), 8, 5, sz=.5, sx=1.5).rz(20).move(-.13, .84, .03) + ball(.10, P('red'), 8, 5, sz=.5, sx=1.5).rz(-20).move(.13, .84, .03) + ball(.055, P('berry'), 6, 4).move(0, .80, .05) + kite(.26, .09, 'red', -.5).rx(60).ry(20).move(0, .78, .03) + kite(.26, .09, 'red', -.5).rx(60).ry(-20).move(0, .78, .03)
    return D
