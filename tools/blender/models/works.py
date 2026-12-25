"""The great works, built in three stages and seen from afar: a carousel on a music box and an observatory in an
old school globe. What turns is a node of its own (turn1..turn3), so the game can move it and seat riders."""
from hc.kit import *
import numpy as np
from hc.registry import model
from .homes import greens
from .civic import disc, book, flag, umbrella
from .feasts import star, bulbs

TAU = 2 * math.pi
RIDE = 1.16                            # radius on which the riders sit; the game uses the same number


def pie(prof, n, colors, seg=3, puff=0.0, smooth=42):
    """A round body made of n coloured wedges."""
    arc = 360.0 / n
    w = (lambda a, y: 1 - puff + puff * math.sin(math.pi * min(max(a / math.radians(arc), 0), 1))) if puff else None
    return join([lathe(prof, seg, P(colors[i % len(colors)]), arc=arc, smooth=smooth, wob=w).ry(i * arc) for i in range(n)])


def around(n, r, fn, y=0.0, turn=0.0):
    """Copies of fn(i) on a circle, each facing outwards."""
    return join([fn(i).move(0, y, r).ry(turn + 360.0 * i / n) for i in range(n)])


def straw(h, r=.036, a='white', b='red', n=9):
    """A twisted paper straw."""
    return join([cyl(r, h / n * 1.001, P(a if k % 2 else b), 7, b=0).move(0, h * k / n, 0) for k in range(n)])


# --- mounts of the carousel; every one faces +Z and has its seat at x=z=0 -------------------------------------

def knight(coat, mane, saddle):
    """A lost chess knight."""
    def f(p):
        d = sd_cap(p, (0, .30, -.10), (0, .66, .00), .150, .105)
        d = smin(d, sd_cap(p, (0, .70, .02), (0, .60, .27), .098, .062), .07)
        d = smin(d, sd_ell(p, (0, .20, -.02), (.19, .13, .24)), .10)
        for s in (-1, 1):
            d = smin(d, sd_cap(p, (s * .050, .76, -.03), (s * .062, .87, -.045), .030, .012), .02)
        return d
    g = sdf(f, (-.26, .04, -.34), (.26, .94, .42), .052, P(coat)).gloss(.85)
    g += join([ball(.052, P(mane), 6, 4, sx=.55).move(0, .80 - k * .095, -.115 - .028 * k) for k in range(5)]).gloss(.4)
    g += join([ball(.018, P('ink' if coat != 'char' else 'white'), 5, 3).move(s * .072, .685, .115) for s in (-1, 1)])
    g += lathe([(.27, 0), (.28, .04), (.22, .08), (.24, .12), (.17, .16)], 14, P(coat), smooth=45).gloss(.85)
    g += box(.36, .035, .22, P(saddle), b=.01).move(0, .315, -.03) + tube([(-.055, .60, .21), (0, .575, .30), (.055, .60, .21)], .011, 4, P(saddle), round_caps=False)
    return g


def duck():
    g = ball(.26, P('mustard'), 14, 9, sy=.72, sz=1.20).move(0, .21, 0) + ball(.155, P('mustard'), 12, 8).move(0, .50, .19)
    g += lathe([(.10, 0), (.045, .10), (0, .13)], 7, P('mustard'), smooth=50).rx(-52).move(0, .28, -.27)
    g = g.gloss(.7)
    g += ball(.062, P('orange'), 8, 5, sy=.42, sz=1.25).move(0, .475, .335) + join([ball(.022, P('ink'), 6, 4).move(s * .072, .545, .305) for s in (-1, 1)])
    g += join([leaf(.26, .15, P('gold'), .3, .5, 4).ry(172 + s * 12).move(s * .20, .30, .10) for s in (-1, 1)])
    return g


def walnut():
    """Half a walnut shell with a cushion: the coach for those who do not ride."""
    prof = [(0, 0), (.14, .012), (.25, .07), (.31, .17), (.325, .26), (.295, .27), (.25, .16), (0, .12)]
    g = lathe(prof, 22, P('wood'), cols=[P('wood_d'), P('wood_d'), P('wood'), P('wood'), P('wood_l'), P('wood_l'), P('straw')], smooth=60, wob=lambda a, y: 1 + .035 * math.sin(a * 9) + .02 * math.sin(a * 5 + 1)).scale(.92, 1, 1.12)
    g += ball(.20, P('rose'), 10, 5, sy=.30).move(0, .17, 0) + tube([(0, .02, -.32), (0, .30, -.36), (0, .46, -.28)], .020, 5, P('gold')).gloss(.9) + ball(.045, P('gold'), 7, 5).gloss(1).move(0, .48, -.27)
    return g


def crane():
    """A paper crane."""
    c, d = P('white'), dark(P('white'), .10)
    V = [(0, .12, .20), (0, .12, -.22), (.13, .24, 0), (-.13, .24, 0), (0, .36, .02), (0, .05, 0)]
    F = [(0, 2, 4), (4, 3, 0), (2, 1, 4), (4, 1, 3), (0, 5, 2), (5, 0, 3), (5, 1, 2), (1, 5, 3)]
    g = quads(V, F, c, smooth=5)
    for s in (-1, 1):
        w = [(s * .10, .24, .10), (s * .10, .24, -.12), (s * .52, .40, -.02), (s * .11, .27, -.01)]
        g += quads(w, [(0, 2, 3), (3, 2, 1)] if s > 0 else [(3, 2, 0), (1, 2, 3)], P('cream'), smooth=5) + quads(w, [(3, 2, 0), (1, 2, 3)] if s > 0 else [(0, 2, 3), (3, 2, 1)], d, smooth=5)
    neck = [(-.045, .14, .17), (.045, .14, .17), (0, .62, .30), (0, .10, .24), (0, .52, .44), (0, .60, .27)]
    g += quads(neck, [(0, 3, 2), (3, 1, 2), (1, 0, 5), (2, 4, 5), (4, 2, 3)], c, smooth=5) + quads(neck, [(2, 3, 0), (2, 1, 3), (5, 0, 1), (5, 4, 2), (3, 2, 4)], d, smooth=5)
    tail = [(-.04, .14, -.16), (.04, .14, -.16), (0, .52, -.42)]
    g += quads(tail, [(0, 2, 1), (1, 2, 0)], P('sky'), smooth=5)
    g += tube([(-.10, .355, .02), (.10, .355, .02)], .040, 6, P('red'))
    return g.move(0, -.02, 0)


def crayon():
    """A wax crayon turned rocket."""
    g = cyl(.125, .62, P('blue'), 12, b=.01) + lathe([(.112, 0), (.060, .15), (.035, .19), (0, .20)], 12, light(P('blue'), .10), smooth=40).move(0, .62, 0)
    g += cyl(.130, .30, P('cream'), 12, b=0).move(0, .16, 0) + cyl(.132, .035, P('ink'), 12, b=0).move(0, .19, 0) + cyl(.132, .035, P('ink'), 12, b=0).move(0, .40, 0)
    g = g.rx(90).move(0, .24, -.36)
    fin = extrude([(0, 0), (.20, -.06), (.20, .08), (0, .24)], .03, P('red'), b=.006)
    for a in (90, 210, 330):
        g += fin.c().rz(0).move(.11, 0, 0).rx(90).rz(a).move(0, .24, -.33)
    return g + box(.24, .05, .22, P('mustard'), b=.015).move(0, .355, -.02)


MOUNTS = (lambda: knight('cream', 'mustard', 'red'), duck, walnut, lambda: knight('char', 'red', 'teal'), crane, crayon)


def ballerina():
    """The figure on top of every music box, only rounder."""
    c = P('gold')
    g = ball(.17, c, 12, 9, sy=1.12).move(0, .40, 0) + ball(.135, c, 12, 9).move(0, .66, 0)
    for s in (-1, 1):
        g += ball(.050, c, 8, 5, sz=.6).move(s * .095, .775, 0) + tube(spline([(s * .12, .50, 0), (s * .27, .66, .02), (s * .24, .86, .03), (s * .06, .99, .03)], 3), .026, 6, c)
    g += tube([(0, .02, 0), (0, .28, 0)], .034, 7, c) + tube([(.02, .27, .02), (.17, .21, .06), (.035, .13, .04)], .030, 6, c)
    g = g.gloss(1)
    g += lathe([(.30, 0), (.305, .012), (.12, .06), (.11, .05)], 24, P('pink'), smooth=60, wob=lambda a, y: 1 + .09 * math.sin(a * 8)).move(0, .32, 0)
    return g + ball(.022, P('ink'), 5, 3).move(-.05, .68, .12) + ball(.022, P('ink'), 5, 3).move(.05, .68, .12)


@model('carousel', 'works')
def carousel():
    D = {}
    top = .47                                  # height of the turning platform
    for t in (1, 2, 3):
        g = cyl(1.93, .07, P('stone'), 30, b=.025)
        g += cyl(1.70, .32, P('wood'), 36, b=.02).move(0, .08, 0)
        g += pie([(1.708, 0), (1.708, .17)], 36, ('cream', 'red', 'cream', 'teal'), 1).move(0, .155, 0)
        g += torus(1.71, .035, P('brass'), 40, 5).rx(90).move(0, .39, 0).gloss(1) + torus(1.71, .030, P('wood_d'), 40, 5).rx(90).move(0, .105, 0)
        g += around(8, 1.70, lambda i: ball(.10, P('brass'), 8, 5).gloss(1), .05, 22.5)
        # dominoes lead up to the platform
        for k, z in enumerate((1.98, 1.80)):
            dm = box(.66, .12 + k * .12, .22, P('white'), b=.02)
            dm += join([ball(.022, P('ink'), 5, 2).move(x, .118 + k * .12, q) for x, q in ((-.22, .05), (-.12, -.05), (.12, 0), (.22, .05), (.22, -.05))])
            g += dm.move(0, .0, z)
        # the works of the music box: a pinned brass cylinder plucks a steel comb
        m = box(.84, .20, .52, P('wood_d'), b=.03) + box(.76, .02, .44, P('ink'), b=0).move(0, .195, 0)
        dr = cyl(.135, .60, P('brass'), 14, b=.01).move(0, -.30, 0).rz(90)
        rnd = random.Random(5)
        for k in range(24):
            dr += box(.018, .030, .018, P('gold'), b=0).move(rnd.uniform(-.27, .27), .125, 0).rx(rnd.uniform(0, 360))
        m += dr.gloss(1).anim(SPIN_X, (0, 0, 0), .9).move(0, .285, -.05)
        m += join([box(.045, .014, .18, P('tin'), b=0).move(-.27 + .067 * k, .305, .14) for k in range(9)]).gloss(1) + box(.66, .05, .06, P('iron'), b=.01).move(0, .27, .215)
        ck = cyl(.022, .16, P('iron'), 6, b=0).rz(-90) + box(.028, .22, .030, P('iron'), b=0, base=False).move(.16, .10, 0) + cyl(.036, .15, P('red'), 8, b=.01).rz(-90).move(.16, .20, 0)
        m += ck.gloss(.8).move(.32, .285, -.05).anim(SPIN_X, (.32, .285, -.05), .9)
        g += m.move(-1.52, .02, 1.66)
        g += greens(61, [(1.82, -1.2, 'f'), (-1.75, -1.35, 'b'), (1.45, -1.72, 't')])
        if t >= 2:
            # a matchbox sells the tickets
            bx = box(.46, .84, .34, P('mustard'), b=.02) + box(.48, .30, .30, P('cream'), b=.01).move(0, .02, 0) + box(.30, .26, .02, P('ink'), b=0).move(0, .44, .17) + box(.40, .045, .14, P('wood_l'), b=.01).move(0, .42, .22)
            bx += awning(.56, .22, .10, ('red', 'cream'), 5).move(0, .82, .17) + star(.11, .03, 'red').move(0, .97, .12)
            g += bx.ry(45).move(1.50, .02, 1.50)
        if t >= 3:
            for a in (135, 225):
                q = math.radians(a)
                x, z = 1.86 * math.sin(q), 1.86 * math.cos(q)
                g += matchstick(1.5, .036).move(x, .02, z) + lantern(.22).move(x, 1.52, z)
        D['t%d' % t] = g
    for t in (1, 2, 3):
        g = pie([(1.60, 0), (1.62, .02), (1.62, .055), (1.58, .07), (.0, .07)], 12, ('cream', 'rose'), 3).move(0, top - .07, 0)
        g += torus(1.60, .024, P('gold'), 40, 5).rx(90).move(0, top + .005, 0).gloss(1)
        if t == 1:
            g += spool(.30, .56, 'teal', .75).move(0, top, 0) + ball(.10, P('gold'), 9, 6).gloss(1).move(0, top + .62, 0)
            g += around(6, RIDE, lambda i: button(.25, .09, ('red', 'mustard', 'teal', 'orange', 'blue', 'plum')[i], 4), top)
        else:
            hi = 2.50
            for k, c in enumerate(('teal', 'mustard', 'red')):
                g += spool(.30, .66, c, .75).move(0, top + .66 * k, 0)
            g += around(6, .30, lambda i: disc(.10, .012, 'tin', 10, 0).gloss(1), top + .99, 30)
            for i, mk in enumerate(MOUNTS):
                pole = straw(hi - top - .02, .034) if t == 3 or i % 2 == 0 else straw(hi - top - .02, .034, 'cream', 'teal')
                g += (pole.move(0, top, -.20 if i in (2,) else -.02) + mk().move(0, top + .18, 0).anim(BOB, amp=.085, phase=(i * .37) % 1)).ry(90).move(0, 0, RIDE).ry(60 * i)
            g += torus(RIDE, .040, P('wood_l'), 30, 6).rx(90).move(0, hi, 0) + join([box(RIDE, .05, .06, P('wood_l'), b=0).move(RIDE / 2, hi - .02, 0).ry(60 * i + 30) for i in range(6)])
            g += cyl(.12, .30, P('wood_d'), 10, b=.01).move(0, top + 1.92, 0)
        if t == 3:
            R, y = 1.74, 2.56
            prof = [(R, 0), (R * .86, .13), (R * .62, .34), (R * .37, .64), (R * .17, .98), (R * .06, 1.16), (0, 1.18)]
            g += pie(prof, 12, ('red', 'cream'), 3, .035, 50).move(0, y, 0)
            g += lathe([(0, .40), (R * .62, .30), (R * .97, -.01)][::-1], 24, dark(P('cream'), .12), smooth=60).scale(1, 1, 1).move(0, y - .02, 0)
            g += lathe([(R * .955, -.24), (R * .965, 0)], 36, P('teal'), smooth=60).move(0, y + .02, 0) + torus(R * .965, .026, P('gold'), 36, 5).rx(90).move(0, y - .22, 0).gloss(1)
            g += around(12, R * .972, lambda i: disc(.088, .02, 'gold' if i % 2 else 'cream', 12, 0).gloss(.8), y - .10, 15)
            sc = [(math.cos(a) * .235, -math.sin(a) * .15) for a in np.linspace(0, math.pi, 8)]
            g += around(24, R * .985, lambda i: extrude(sc, .022, P('mustard' if i % 2 else 'red'), b=0), y + .015, 7.5)
            g += around(12, R * 1.0, lambda i: ball(.046, P('warm'), 7, 5).glow(.05 + i * .07), y + .045)
            g += lathe([(.13, 0), (.16, .05), (.08, .12), (.10, .16)], 12, P('gold'), smooth=40).gloss(1).move(0, y + 1.12, 0)
            g += ballerina().scale(1.15).move(0, y + 1.22, 0).anim(SPIN_Y, (0, y + 1.24, 0), -2.2)
        D['turn%d' % t] = g
    return D


# --- the observatory ------------------------------------------------------------------------------------------

GLOBE = 2.22                           # height of the middle of the globe
GR = 1.18


def continents(p, n, q):
    """An old school map cut from paper: pale sea, honey-coloured land with green lowlands and white poles."""
    p = np.repeat(p.reshape(-1, 3, 3).mean(1), 3, axis=0)
    u = p / np.linalg.norm(p, axis=1, keepdims=True)
    h = vnoise(u * 1.55 + 3.1, 4) * .62 + vnoise(u * 3.4 + 1.7, 9) * .30 + vnoise(u * 7.0, 2) * .10
    sea, shore, land, low = hx('#6fb7c0'), hx('#a9d6cf'), hx('#efc873'), hx('#a9bf62')
    c = np.where(h[:, None] > .50, sea * 0 + shore, sea)
    c = np.where(h[:, None] > .525, land, c)
    c = np.where(h[:, None] > .60, low, c)
    return np.where(np.abs(u[:, 1:2]) > .95, hx('#f7f1e2'), c)


def arc_tube(r, a0, a1, rad, color, n=14):
    """A tube along a meridian in the YZ plane; angles are heights above the horizon towards +Z."""
    return tube([(0, r * math.sin(a), r * math.cos(a)) for a in np.radians(np.linspace(a0, a1, n))], rad, 6, P(color))


def patch(r, a0, a1, half, color, n=8):
    """A strip of a sphere around the +Z meridian, half its width in degrees at the equator."""
    V, F = [], []
    w = r * math.sin(math.radians(half))
    for k in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * k / n)
        d = math.sqrt(max(r * r - w * w, 0))
        V += [(-w, d * math.sin(a), d * math.cos(a)), (0, r * math.sin(a), r * math.cos(a)), (w, d * math.sin(a), d * math.cos(a))]
    for k in range(n):
        o = k * 3
        F += [(o, o + 1, o + 4, o + 3), (o + 1, o + 2, o + 5, o + 4)]
    return quads(V, F, P(color), smooth=70)


def scope(big=True):
    """A brass spyglass along +Z, its eyepiece at the origin."""
    if big:
        g = cyl(.150, .50, P('brass'), 14, b=.02) + cyl(.205, .62, P('berry'), 16, b=.02).move(0, .44, 0) + cyl(.265, .60, P('brass'), 18, b=.03).move(0, 1.00, 0)
        g += torus(.205, .030, P('gold'), 18, 5).rx(90).move(0, .48, 0) + torus(.268, .034, P('gold'), 20, 5).rx(90).move(0, 1.04, 0) + torus(.262, .044, P('gold'), 20, 6).rx(90).move(0, 1.58, 0)
        g = g.gloss(1) + ball(.235, P('sky'), 16, 6, sy=.28).gloss(1).glow(.03).move(0, 1.58, 0)
    else:
        g = cyl(.055, .22, P('brass'), 10, b=.01) + cyl(.075, .24, P('ink'), 10, b=.01).move(0, .18, 0) + cyl(.095, .10, P('brass'), 10, b=.01).move(0, .40, 0)
        g = g.gloss(1) + ball(.08, P('sky'), 9, 4, sy=.3).gloss(1).move(0, .50, 0)
    return g.rx(90)


@model('observatory', 'works')
def observatory():
    D = {}
    for t in (1, 2, 3):
        g = cyl(1.92, .07, P('stone'), 28, b=.025)
        g += book(2.75, .36, 2.35, 'leaf_d').ry(5).move(0, .05, -.10) + book(2.35, .32, 2.05, 'berry').ry(-7).move(.03, .41, -.12)
        for k, z in enumerate((1.74, 1.52, 1.30)):
            dm = box(.62, .19 * (k + 1), .24, P('ink'), b=.02) + join([ball(.022, P('white'), 5, 2).move(x, .19 * (k + 1) - .002, q) for x, q in ((-.20, .05), (-.10, -.05), (.10, .05), (.20, -.05), (.10, -.05))])
            g += dm.move(.02, .05, z)
        # opera glasses on three matches and an easel with a map of the sky
        if t < 3:
            og = join([scope(False).move(x, 0, 0) for x in (-.105, .105)]) + box(.16, .05, .10, P('gold'), b=.01).move(0, -.03, .22).gloss(1)
            tri = join([matchstick(.66, .024).rx(20).ry(a).move(0, 0, 0) for a in (0, 120, 240)])
            g += (tri + og.rx(-32).move(0, .70, -.14)).ry(20).move(-.62, .74 if t == 1 else .06, .30 if t == 1 else 1.50)
        ea = join([matchstick(.86, .020).rz(s * 9).move(s * .16, 0, 0) for s in (-1, 1)]) + matchstick(.80, .020).rx(-22).move(0, 0, -.24)
        ea += box(.62, .46, .03, P('navy'), b=.008).rx(-9).move(0, .34, .03) + join([ball(.018, P('gold'), 5, 3).move(x, y, .062 - (y - .34) * .15) for x, y in ((-.20, .44), (-.08, .56), (.05, .50), (.19, .62), (.12, .68), (-.18, .66))])
        g += ea.ry(62).move(.92, .74, .34) if t == 1 else ea.ry(38).move(1.42, .06, 1.22)
        g += greens(67, [(1.72, -1.15, 'b'), (-1.72, .95, 'f'), (-1.55, -1.4, 't'), (1.30, -1.62, 'f')])
        if t == 1:
            g += lantern(.26).move(.30, .74, .62) + box(.44, .10, .34, P('mustard'), b=.03).move(-.30, .74, -.45) + ball(.13, P('blue'), 9, 6, sy=.6, sz=1.5).move(.42, .82, -.50) + flag(1.05, 'mustard', .42).move(1.02, .72, -.92)
        if t >= 2:
            # the old stand carries a round balcony where the horizon ring used to be
            g += lathe([(.62, 0), (.66, .05), (.52, .11), (.30, .20), (.24, .32), (.34, .42), (.46, .46), (.40, .52)], 20, P('wood'), smooth=45).move(0, .72, -.05)
            yb = GLOBE - .42
            g += lathe([(1.16, .06), (1.16, -.02), (1.24, -.05), (1.60, -.05), (1.64, 0), (1.62, .05), (1.16, .06)], 40, P('wood_l'), cols=[P('wood_d'), P('wood_d'), P('wood_d'), P('gold'), P('wood_l'), P('wood_l')], smooth=40).move(0, yb, -.05)
            g += join([box(.012, .008, .40, P('wood_d'), b=0).move(0, yb + .055, 1.40).ry(15 * i).move(0, 0, -.05) for i in range(24)])
            rail = [(1.58 * math.sin(a), yb + .30, 1.58 * math.cos(a) - .05) for a in np.linspace(.42, TAU - .42, 30)]
            g += tube(rail, .022, 5, P('gold')).gloss(1) + join([matchstick(.30, .018, head='gold').move(*(p[0], yb + .03, p[2])) for p in rail[::3] + [rail[-1]]])
            for a in (45, 135, 225, 315):
                q = math.radians(a)
                g += tube(spline([(math.sin(q) * .52, .80, math.cos(q) * .52 - .05), (math.sin(q) * 1.02, 1.05, math.cos(q) * 1.02 - .05), (math.sin(q) * 1.36, yb - .04, math.cos(q) * 1.36 - .05)], 4), .070, 7, P('wood'))
            g += ladder(1.24, .34, 'wood_l', .155).rx(-17).move(0, .72, 1.68)
        if t >= 3:
            # a little solar system of beads on a pencil
            g += pencil(2.55, .075, 'red', False).move(1.48, 0, -1.36)
            for r, y, c, s, sp, ph in ((.34, 2.62, 'orange', .075, 1.5, .1), (.56, 2.50, 'sky', .095, .85, .5), (.80, 2.38, 'berry', .120, -.5, .8)):
                arm = tube([(0, 0, 0), (r, 0, 0)], .014, 4, P('brass'), round_caps=False).gloss(1) + ball(s, P(c), 10, 7).gloss(.7).move(r, .03, 0)
                if s > .11:
                    arm += torus(.19, .016, P('gold'), 16, 4).rx(72).gloss(1).move(r, .03, 0)
                g += arm.move(1.48, y, -1.36).anim(SPIN_Y, (1.48, y, -1.36), sp, ph)
            g += ball(.15, P('gold'), 12, 8).gloss(1).glow(.02).move(1.48, 2.80, -1.36)
            g += bulbs((1.48, 2.22, -1.36), (1.72, 1.10, .62), .30, ('warm', 'sky', 'pink'), 8) + matchstick(1.10, .036).move(1.72, .04, .62)
            g += bulbs((1.48, 2.22, -1.36), (-1.42, 1.35, -1.42), .42, ('warm', 'pink', 'sky'), 9) + matchstick(1.40, .036).move(-1.42, .04, -1.42)
            g += (box(.30, .52, .30, P('navy'), b=.02) + star(.12, .02, 'gold').move(0, .32, .155)).ry(30).move(-1.30, .06, 1.42) + lantern(.24).move(-1.30, .60, 1.42)
        D['t%d' % t] = g
    for t in (2, 3):
        g = ball(GR, P('sky'), 34, 22).subdiv(.13).paint(continents).gloss(.55)
        g += patch(GR * 1.012, 12, 98, 13, 'navy') + join([arc_tube(GR * 1.02, 10, 100, .026, 'gold').ry(s * 13.5) for s in (-1, 1)]).gloss(1)
        g += join([ball(.014, P('warm'), 4, 3).glow(.1 + k * .11).move(0, GR * 1.014 * math.sin(a), GR * 1.014 * math.cos(a)).ry(o) for k, (a, o) in enumerate(((1.55, 5), (1.38, -6), (1.62, -4), (1.20, 7), (.30, -5), (.42, 6)))])
        g += torus(GR * 1.012, .012, P('gold'), 40, 4).rx(90).gloss(1)
        g += cyl(.10, .10, P('brass'), 10, b=.02).move(0, GR - .01, 0).gloss(1) + ball(.07, P('gold'), 8, 6).gloss(1).move(0, GR + .13, 0)
        if t == 2:
            g += scope(False).scale(1.5).rx(-38).move(0, GR * .56, GR * .72)
        else:
            g += scope(True).rx(-40).move(0, GR * .46, GR * .52)
            g += tube([(0, GR * .78, GR * .60), (0, GR * 1.02, GR * .95)], .030, 5, P('iron')) + around(3, .0, lambda i: box(.05, .12, .05, P('iron'), b=0), 0)
            g += flag(.62, 'red', .34).move(0, GR + .12, -.02)
        D['turn%d' % t] = g.move(0, GLOBE, -.05)
    return D


# --- the clockwork railway ------------------------------------------------------------------------------------

RAILS = .46                            # distance of the rails


def wheel_(r, x, z, color='red', w=.05, sp=6.0):
    g = disc(r, w, color, 14, .008) + disc(r * .55, .012, 'cream', 10, 0).move(0, 0, w) + disc(r * .22, .02, 'gold', 8, 0).move(0, 0, w + .01)
    g += join([ball(.018, P('ink'), 4, 2).move(math.cos(a) * r * .38, math.sin(a) * r * .38, w + .012) for a in np.linspace(0, TAU, 5)[:-1]])
    return g.ry(90 if x > 0 else -90).move(x, r, z).anim(SPIN_X, (x, r, z), sp * .16 / r)


def axles(zs, r=.13, color='ink'):
    return join([wheel_(r, s * (RAILS / 2 + .015), z, color) for s in (-1, 1) for z in zs])


def key(s=1.0):
    k = tube([(0, 0, 0), (.20, 0, 0)], .030, 6, P('brass')) + torus(.095, .030, P('brass'), 12, 5).move(.28, .105, 0) + torus(.095, .030, P('brass'), 12, 5).move(.28, -.105, 0)
    return k.scale(s).gloss(1)


def hook(z):
    return tube([(0, .17, z), (0, .17, z + (.12 if z > 0 else -.12))], .022, 5, P('iron'))


@model('train', 'works', ground=False, maxlen=.9)
def train():
    """Everything that rolls looks along +Z and stands on the rails at y=0."""
    D = {}
    tr = box(.90, .045, .15, P('wood'), b=0) + join([box(.045, .06, .52, P('tin'), b=0).move(s * RAILS / 2, .045, 0).gloss(1) for s in (-1, 1)]) + join([box(.07, .09, .52, P('wood_d'), b=0).move(s * .30, -.09, 0) for s in (-1, 1)])
    D['track'] = tr.move(0, -.105, 0)
    leg = lambda s, c: (cyl(.075, 7.0, P(c), 6, b=0) + cyl(.080, .16, P('gold'), 6, b=0).move(0, 6.70, 0)).move(0, -7.0, 0).rz(s * 4.0).move(s * .24, -.20, 0)
    pr = leg(1, 'mustard') + leg(-1, 'red') + box(1.0, .09, .15, P('wood_l'), b=0).move(0, -.21, 0)
    pr += join([box(.045, 1.02 + .13 * k, .04, P('wood_l'), b=0, base=False).rz(90 - 38 * (1 if k % 2 else -1)).move(0, -.95 - 1.05 * k, .08 * (1 if k % 2 else -1)) for k in range(3)])
    D['pier'] = pr
    # hand car: two pumpers face each other
    pc = box(.66, .06, 1.10, P('wood_l'), b=.015).move(0, .22, 0) + join([box(.64, .012, .02, P('wood_d'), b=0).move(0, .28, z) for z in (-.36, -.18, 0, .18, .36)]) + axles((-.34, .34), .125, 'teal')
    pc += box(.12, .46, .20, P('red'), b=.02).move(0, .28, 0) + ball(.05, P('gold'), 7, 5).gloss(1).move(0, .76, 0)
    lv = box(.05, .045, 1.02, P('iron'), b=0, base=False) + join([tube([(-.20, 0, z), (.20, 0, z)], .024, 6, P('mustard')) for z in (-.50, .50)])
    D['pump'] = pc + lv.move(0, .74, 0).anim(ROCK_X, (0, .74, 0), .30) + lantern(.16).move(.24, .28, .44) + hook(-.52)
    # the locomotive that came by post: printed tin, a brass bell and a key that never stops
    lc = box(.62, .07, 1.62, P('ink'), b=.015).move(0, .20, 0)
    lc += cyl(.255, .92, P('leaf_d'), 20, b=.02).rx(90).move(0, .54, -.20) + join([torus(.258, .018, P('gold'), 20, 4).move(0, .54, z) for z in (-.02, .30, .60)]).gloss(1)
    lc += disc(.235, .03, 'ink', 18, .01).move(0, .54, .72) + disc(.09, .02, 'gold', 12, 0).move(0, .54, .75).gloss(1)
    lc += box(.62, .30, .52, P('red'), b=.03).move(0, .26, -.52) + box(.58, .42, .46, P('red'), b=.02).move(0, .54, -.54) + box(.74, .06, .66, P('ink'), b=.025).move(0, .96, -.52)
    lc += join([window(.095, 'gold', .4, False).ry(s * 90).move(s * .295, .74, -.54) for s in (-1, 1)]) + join([window(.075, 'gold', .5, False).move(x, .80, -.31) for x in (-.16, .16)])
    lc += lathe([(.075, 0), (.075, .22), (.135, .33), (.145, .38), (.115, .385), (.10, .32), (0, .30)], 14, P('ink'), cols=[P('ink'), P('red'), P('gold'), P('gold'), P('ink'), P('ink')], smooth=40).move(0, .76, .52)
    lc += lathe([(.10, 0), (.105, .08), (.06, .16), (0, .18)], 12, P('gold'), smooth=60).gloss(1).move(0, .78, .16) + ball(.06, P('gold'), 8, 5).gloss(1).move(0, .80, -.12)
    lc += (lathe([(.085, -.05), (.10, .05), (.07, .055), (0, .04)], 12, P('gold'), smooth=40).rx(90).gloss(1) + disc(.075, .012, 'warm', 12, 0).glow(.04).move(0, 0, .045)).move(0, .88, .70)
    cow = join([box(.030, .30, .025, P('gold' if abs(k) % 2 else 'red'), b=0).rx(-34).ry(k * 13).move(k * .078, .045, 1.03 - .030 * abs(k)) for k in range(-3, 4)])
    lc += cow.gloss(.6) + tube([(-.27, .055, .92), (0, .055, 1.05), (.27, .055, .92)], .026, 5, P('ink')) + tube([(-.27, .30, .78), (0, .30, .84), (.27, .30, .78)], .026, 5, P('ink'))
    lc += join([wheel_(.185, s * (RAILS / 2 + .02), z, 'red') for s in (-1, 1) for z in (-.52, -.10, .28)]) + join([wheel_(.11, s * (RAILS / 2 + .02), .64, 'red') for s in (-1, 1)])
    lc += join([box(.022, .045, .84, P('iron'), b=0, base=False).move(s * .335, .185, -.12) for s in (-1, 1)])
    lc += key(1.0).move(.26, .56, -.12).anim(SPIN_X, (.26, .56, -.12), 2.6)
    lc += puffs(0, 1.16, .52, 4, .15, '#fffaf0', .9) + hook(-.80)
    D['loco'] = lc
    # tender: a nut tin
    td = box(.60, .07, .86, P('ink'), b=.015).move(0, .20, 0) + box(.58, .34, .82, P('leaf_d'), b=.03).move(0, .26, 0) + box(.60, .05, .84, P('gold'), b=.01).move(0, .50, 0).gloss(.8) + box(.50, .03, .72, P('ink'), b=0).move(0, .55, 0)
    rnd = random.Random(8)
    td += join([ball(.075, P(rnd.choice(('wood', 'copper', 'wood_d'))), 7, 5, sy=1.2).rz(rnd.uniform(0, 90)).move(rnd.uniform(-.17, .17), .60 + rnd.uniform(0, .08), rnd.uniform(-.27, .27)) for _ in range(15)]) + star(.12, .015, 'gold').ry(90).move(.292, .42, 0) + star(.12, .015, 'gold').ry(-90).move(-.292, .42, 0)
    D['tender'] = td + axles((-.25, .25), .12, 'red') + hook(.42) + hook(-.42)
    bed = lambda c, L=1.30: box(.64, .07, L, P('ink'), b=.015).move(0, .20, 0) + axles((-.40, .40), .125, c) + hook(L / 2 - .02) + hook(-L / 2 + .02)
    # goods: a cigar box full of crates
    cg = bed('mustard') + box(.66, .05, 1.28, P('wood'), b=.01).move(0, .26, 0) + join([box(.045, .20, 1.28, P('wood_l'), b=.008).move(s * .315, .28, 0) for s in (-1, 1)]) + join([box(.60, .20, .045, P('wood_l'), b=.008).move(0, .28, z) for z in (-.62, .62)])
    cg += crate(.30, .20, 'berry', seed=3).move(-.13, .31, .38) + sack(.16, 'paper', 'mustard', 2).move(.15, .31, .42) + crate(.34, .22, 'orange', seed=5).move(.08, .31, -.02) + barrel(.13, .28, 'teal').move(-.19, .31, .02) + sack(.15, 'straw', None, 4).move(-.12, .31, -.38) + crate(.28, .20, 'mustard', seed=9).move(.16, .31, -.40)
    D['goods'] = cg
    # passengers sit in a sardine tin with a striped sunshade; the seats stay free for the game
    cp = bed('sky') + box(.68, .30, 1.30, P('sky'), b=.07).move(0, .26, 0).gloss(.6) + box(.56, .03, 1.18, P('cream'), b=.03).move(0, .555, 0)
    cp += torus(1, .024, P('gold'), 28, 5).rx(90).scale(.33, 1, .64).move(0, .56, 0).gloss(1) + join([disc(.075, .012, c, 10, 0).ry(s * 90).move(s * .342, .41, z) for s in (-1, 1) for z, c in ((-.38, 'cream'), (0, 'mustard'), (.38, 'cream'))])
    cp += join([matchstick(.98, .022, head='gold').move(s * .27, .56, z) for s in (-1, 1) for z in (-.56, .56)])
    for k in range(7):
        x0, x1 = -.40 + .8 * k / 7, -.40 + .8 * (k + 1) / 7
        y0, y1 = 1.58 - .75 * x0 * x0, 1.58 - .75 * x1 * x1
        c = P('red') if k % 2 else P('cream')
        cp += quads([(x0, y0, -.70), (x1, y1, -.70), (x1, y1, .70), (x0, y0, .70)], [(0, 3, 2, 1)], c, smooth=60) + quads([(x0, y0 - .02, -.70), (x1, y1 - .02, -.70), (x1, y1 - .02, .70), (x0, y0 - .02, .70)], [(0, 1, 2, 3)], dark(c, .2), smooth=60)
    D['people'] = cp
    # post: a letter box on wheels
    cm = bed('red') + box(.62, .62, 1.20, P('red'), b=.05).move(0, .26, 0) + cyl(.31, 1.20, P('red'), 18, b=.02).rx(90).scale(1, .55, 1).move(0, .86, -.60) + box(.65, .045, 1.23, P('cream'), b=.01).move(0, .82, 0)
    for s in (-1, 1):
        cm += (box(.46, .30, .02, P('cream'), b=.004) + box(.40, .035, .012, P('ink'), b=0).move(0, .20, .012) + quads([(-.12, .15, .013), (.12, .15, .013), (0, .06, .013)], [(0, 2, 1)], P('red'))).ry(s * 90).move(s * .315, .44, 0)
    D['mail'] = cm + lantern(.15).move(0, 1.02, -.48) + box(.26, .02, .18, P('white'), b=0).ry(24).move(.05, 1.045, .10) + box(.24, .02, .17, P('sky'), b=0).ry(-14).move(-.04, 1.06, .30)
    # a stop: popsicle sticks over the edge, a playing card for a roof
    ht = join([popsicle(1.30, .25, .05, 'wood_l' if k % 2 else 'wood').ry(90).move(-.95 + .27 * k, -.02, 0) for k in range(8)]) + join([matchstick(1.7, .045).rz(180).move(x, -.02, z) for x in (-.9, .9) for z in (-.5, .45)])
    ht += join([matchstick(1.05, .030).move(x, .03, z) for x in (-.62, .62) for z in (-.38, .10)])
    card = box(1.62, .025, .96, P('white'), b=0) + join([box(.09, .006, .09, P('red'), b=0).ry(45).move(x, .026, z) for x, z in ((-.55, -.26), (0, 0), (.55, .26), (-.55, .26), (.55, -.26))])
    ht += card.rx(9).move(0, 1.10, -.14) + (box(.90, .05, .24, P('teal'), b=.01).move(0, .22, 0) + join([box(.05, .22, .20, P('wood_d'), b=0).move(x, 0, 0) for x in (-.36, .36)])).move(0, .03, -.32)
    ht += matchstick(1.35, .026).move(.98, .03, .40) + disc(.17, .03, 'cream', 16, .005).move(.98, 1.36, .40) + torus(.17, .022, P('red'), 16, 4).move(.98, 1.36, .43) + lantern(.18).move(-.92, .03, .38)
    D['halt'] = ht
    # end of the line: a cork on two matches
    bf = join([matchstick(.62, .045).rx(s * 0).move(x, -.10, 0) for s, x in ((1, -.30), (1, .30))]) + box(.90, .14, .08, P('red'), b=.015).move(0, .28, 0) + join([box(.12, .145, .084, P('cream'), b=0).rz(0).move(x, .278, 0) for x in (-.28, 0, .28)])
    bf += cyl(.10, .16, P('cork') if 'cork' in PAL else P('straw'), 10, b=.02).rx(90).move(0, .35, .04) + tube([(-.30, .05, -.40), (-.30, .34, 0)], .03, 5, P('wood_d')) + tube([(.30, .05, -.40), (.30, .34, 0)], .03, 5, P('wood_d')) + lantern(.16).move(0, .42, -.02)
    D['buffer'] = bf
    return D


@model('railway', 'works', ground=False)
def railway():
    """The main station hangs over the edge of the garden; +Z looks at the rails, the land lies at -Z."""
    out = []
    for t in (1, 2, 3):
        W = 4.0 if t > 1 else 2.6
        n = int(W / .28)
        g = join([popsicle(2.35 + .05 * (k % 3), .27, .05, 'wood_l' if k % 2 else 'wood').ry(90).move(-W / 2 + .14 + .28 * k, 0, .03) for k in range(n)])
        g += join([box(W, .08, .10, P('wood_d'), b=0).move(0, -.10, z) for z in (-.95, 1.0)]) + join([pencil(4.6, .085, ('mustard', 'red', 'teal')[k % 3], False).rz(180).move(x, -.08, z) for k, (x, z) in enumerate([(x, z) for x in ((-W / 2 + .2, W / 2 - .2) if t == 1 else (-1.8, 0, 1.8)) for z in (-.9, .95)])])
        g += join([popsicle(1.35, .24, .045, 'wood' if k % 2 else 'wood_l').move(0, .02 + .012 * k, -1.18 - .20 * k) for k in range(5)]) + join([matchstick(.62, .032).move(x, .02, z) for x in (-.62, .62) for z in (-1.25, -1.95)]) + join([tube(sag_pts((x, .56, -1.25), (x, .56, -1.95), .06, 5), .014, 4, P('red'), round_caps=False) for x in (-.62, .62)])
        # the clock everybody looks at: a lost wrist watch on a match
        ck = matchstick(1.50, .040).move(0, 0, 0) + disc(.26, .07, 'gold', 20, .01).gloss(1).move(0, 1.66, -.035) + disc(.215, .012, 'white', 18, 0).glow(.05).move(0, 1.66, .036)
        ck += join([box(.018, .05, .008, P('ink'), b=0, base=False).move(0, .17, 0).rz(30 * k).move(0, 1.66, .052) for k in range(12)])
        ck += box(.028, .13, .010, P('ink'), b=0).move(0, 1.66, .056).anim(CLOCK_H, (0, 1.66, .056)) + box(.020, .18, .010, P('red'), b=0).move(0, 1.66, .066).anim(CLOCK_M, (0, 1.66, .066))
        ck += join([box(.17, .20, .05, P('berry'), b=.015, base=False).move(0, 1.66 + s * .34, 0) for s in (-1, 1)])
        g += ck.move(W / 2 - .30, .03, .78)
        sg = tube([(-.16, 0, 0), (-.16, .92, 0)], .030, 5, P('wood_d')) + (box(.52, .12, .035, P('red'), b=.01).move(.08, 0, 0) + ball(.05, P('gold'), 6, 4).move(-.16, .06, .01)).move(0, .84, 0).anim(ROCK_Z, (-.16, .90, 0), .10) + ball(.05, P('warm'), 6, 4).glow(.06).move(-.16, 1.02, .02)
        g += sg.move(-W / 2 + .42, .03, .84)
        if t == 1:
            g += crate(.36, .24, 'mustard', seed=2).move(-.35, .03, -.35) + join([popsicle(1.0, .14, .04, 'wood_l').ry(20).move(.40, .03 + .045 * k, -.40) for k in range(4)]) + spool(.17, .24, 'red').move(-.80, .03, -.30)
        else:
            # a lunch box with windows is the station house
            L = 1.95
            hs = box(L, 1.02, .98, P('teal'), b=.06).gloss(.5) + box(L + .05, .07, 1.03, P('gold'), b=.015).move(0, .92, 0).gloss(1) + box(L + .06, .20, 1.04, P('mint'), b=.05).move(0, .99, 0).gloss(.5) + tube([(-.34, 1.18, 0), (-.30, 1.36, 0), (.30, 1.36, 0), (.34, 1.18, 0)], .040, 6, P('red'), round_caps=False).gloss(.8)
            hs += door(.40, .74, 'red', step=False).move(0, .02, .495) + arch_window(.32, .44, glow=.4).move(-.62, .52, .495) + arch_window(.32, .44, glow=.6).move(.62, .52, .495) + window(.13, glow=.3).ry(90).move(L / 2 + .005, .56, 0) + window(.13, glow=.7).ry(-90).move(-L / 2 - .005, .56, 0)
            hs += awning(1.9, .40, .14, ('cream', 'red'), 9).move(0, .92, .50)
            g += hs.move(-.35, .03, -.50)
            g += (box(.74, .05, .22, P('mustard'), b=.01).move(0, .20, 0) + join([box(.045, .20, .18, P('wood_d'), b=0).move(x, 0, 0) for x in (-.28, .28)])).move(1.25, .03, -.10)
            g += sack(.16, 'paper', 'blue', 8).move(1.58, .03, -.52) + crate(.32, .22, 'berry', seed=7).move(1.22, .03, -.62) + lantern(.20).move(-1.72, .03, -.40)
        if t >= 3:
            # half a bottle keeps the rain off the platform
            for k in range(9):
                a0, a1 = math.radians(16 + 148 * k / 9), math.radians(16 + 148 * (k + 1) / 9)
                V = [(x, .55 + 1.62 * math.sin(a), .10 + 1.28 * math.cos(a)) for x in (-1.98, 1.98) for a in (a0, a1)]
                if k in (1, 3, 5, 7):
                    g += tube([V[0], V[2]], .020, 4, P('gold'), round_caps=False).gloss(1)
            for x in (-1.98, -.66, .66, 1.98):
                g += tube([(x, .55 + 1.62 * math.sin(a), .10 + 1.28 * math.cos(a)) for a in np.radians(np.linspace(-20, 164, 17))], .040, 6, P('leaf_d'), round_caps=False).gloss(.6)
            g += tube([(-1.98, 2.17, .10), (1.98, 2.17, .10)], .045, 6, P('gold')).gloss(1) + star(.30, .06, 'gold').gloss(1).move(0, 2.50, .10)
            g += flag(.62, 'red').move(-1.98, 2.16, .10) + flag(.62, 'mustard').move(1.98, 2.16, .10) + bulbs((-1.98, 1.35, 1.28), (1.98, 1.35, 1.28), .16, ('warm', 'pink', 'sky'), 13, .046, 'ink')
        out.append(g)
    return out


# --- the balloon ------------------------------------------------------------------------------------------------

def gores(prof, n, colors, wob=.035, smooth=70):
    """Envelope sewn from n strips with a seam that is pulled in a little."""
    g = lathe(prof, n * 4, P(colors[0]), smooth=smooth, wob=lambda a, y: 1 - wob * (1 - abs(math.sin(a * n / 2))) ** 2)
    pal = np.array([hx(P(c)) for c in colors])

    def stripes(p, nn, q):
        m = np.repeat(p.reshape(-1, 3, 3).mean(1), 3, axis=0)
        return pal[np.floor(np.arctan2(m[:, 0], m[:, 2]) / TAU * n + 1000).astype(int) % len(colors)]
    return g.paint(stripes)


def wicker(prof, color='straw', seg=18):
    return lathe(prof, seg, P(color), smooth=35).subdiv(.10).paint(weave)


def weave(p, n, q):
    m = np.repeat(p.reshape(-1, 3, 3).mean(1), 3, axis=0)
    return q * (.80 + .26 * ((np.floor(m[:, 1:2] / .075) + np.floor(np.arctan2(m[:, 0:1], m[:, 2:3]) / TAU * 26)) % 2))


def shrouds(r0, y0, r1, y1, n=8, w=.014, a0=.2):
    return join([tube([(math.cos(a) * r0, y0, math.sin(a) * r0), (math.cos(a) * r1, y1, math.sin(a) * r1)], w, 4, P('wood_d'), round_caps=False) for a in np.linspace(0, TAU, n + 1)[:-1] + a0])


@model('balloon', 'works')
def balloon():
    """Launch pads t1..t3 stay in the town, fly1..fly3 rise above it. Basket floor at y=0 of the flying part."""
    D = {}
    LIFT = .10
    for t in (1, 2, 3):
        R = 1.05 + .17 * t
        g = cyl(R, .05, P('sand'), 26, b=.02) + join([popsicle(2 * math.sqrt(max(R * R - z * z, .1)) - .12, .26, .045, 'wood_l' if k % 2 else 'wood').move(0, .04, z) for k, z in enumerate(np.arange(-R + .18, R - .1, .28))])
        g += around(4, R - .08, lambda k: cyl(.05, .22, P('wood_d'), 8, b=.01).rx(-12) + torus(.055, .016, P('iron'), 8, 4).rx(90).move(0, .16, .02), .03, .4)
        g += spool(.20, .34, 'red').move(-R + .12, .04, .55) + sack(.16, 'paper', None, 2).move(-R + .42, .04, .95)
        g += matchstick(1.55, .04).move(R - .05, 0, -.62) + lathe([(.17, 0), (.13, .22), (.09, .46), (0, .46)], 10, P('red'), smooth=60, cols=[P('red'), P('cream'), P('red'), P('red')]).rz(-90).move(R + .02, 1.46, -.62).anim(ROCK_Z, (R - .05, 1.46, -.62), .12)
        if t >= 2:
            g += crate(.38, .24, 'orange', seed=3).move(R - .22, .05, .72) + lantern(.20).move(-R + .16, .05, -.62)
            g += banner((-R + .16, .60, -.62), (R - .05, 1.35, -.62), .18, 9)
        if t >= 3:
            g += lantern(.24).move(-.72, .05, 1.10) + lantern(.24).move(.72, .05, 1.10) + flag(1.5, 'mustard').move(-R + .16, 0, -.80) + sack(.18, 'berry', 'gold', 7).move(R - .46, .05, .98)
        D['t%d' % t] = g
    # 1: half a walnut under three party balloons
    sh = lathe([(.05, .02), (.26, .06), (.40, .20), (.44, .36), (.40, .36), (.36, .22), (0, .12)], 16, P('wood_d'), smooth=60, wob=lambda a, y: 1 + .05 * math.sin(a * 9 + y * 20)).grad(P('copper'), P('wood_l'), 0, .36) + torus(.42, .025, P('wood_l'), 16, 4).rx(90).move(0, .36, 0)
    f = sh.scale(1.12, 1.05, 1.12)
    for k, (x, y, z, c, s) in enumerate(((-.36, 1.72, .10, 'red', .40), (.34, 1.86, .16, 'mustard', .43), (.02, 2.28, -.16, 'sky', .47), (-.06, 1.50, -.34, 'mint', .33))):
        b = ball(s, P(c), 16, 11, sy=1.18).gloss(1) + lathe([(.05, -.05), (.02, 0), (0, .02)], 6, P(c), smooth=60).move(0, -s * 1.18, 0)
        f += b.move(x, y, z) + tube([(x, y - s * 1.2, z), (x * .35, .85, z * .4), (math.copysign(.40, x) * (.9 if k < 2 else .1), .38, z * 1.4)], .010, 4, P('white'), round_caps=False)
    D['fly1'] = (f + sack(.10, 'paper', None, 1).move(.46, .16, .14) + sack(.10, 'paper', None, 4).move(-.44, .14, -.18)).move(0, LIFT, 0)
    # 2: sewn from scarves
    ba = wicker([(.36, 0), (.40, .05), (.44, .40), (.47, .45), (.41, .45), (.39, .10), (0, .09)])
    prof = [(.26, 0), (.55, .26), (.92, .80), (1.06, 1.34), (.96, 1.84), (.62, 2.22), (.22, 2.38), (0, 2.40)]
    cs = ('red', 'cream', 'teal', 'mustard', 'pink', 'blue', 'mint', 'orange')
    en = lathe(prof, 40, P('cream'), smooth=70, wob=lambda a, y: 1 - .03 * (1 - abs(math.sin(a * 5))) ** 2)
    pal = np.array([hx(P(c)) for c in cs])

    def quilt(p, n, q):
        m = np.repeat(p.reshape(-1, 3, 3).mean(1), 3, axis=0)
        u = np.floor(np.arctan2(m[:, 0], m[:, 2]) / TAU * 10 + 100).astype(int)
        v = np.floor(m[:, 1] / .40 + 9).astype(int)
        col = pal[(u * 3 + v * 5 + (u * v) % 3) % len(cs)]
        st = np.floor(m[:, 1] / .10).astype(int) % 2
        return np.where(((u + v) % 3 == 0)[:, None], col * (1 - .16 * st[:, None]), col)
    en = en.subdiv(.17).paint(quilt)
    tas = join([tube([(math.sin(a) * .56, -.02, math.cos(a) * .56), (math.sin(a) * .58, -.20, math.cos(a) * .58)], .020, 4, P(cs[k % 8])) for k, a in enumerate(np.linspace(0, TAU, 13)[:-1])]).move(0, .30, 0)
    f = ba + shrouds(.44, .44, .52, 1.36, 8) + (en + tas).move(0, 1.12, 0) + flame(.26, .07, 'orange', .3, (0, .98, 0)) + cyl(.09, .10, P('iron'), 8, b=.01).move(0, .88, 0) + join([tube([(math.cos(a) * .46, .92, math.sin(a) * .46), (0, .90, 0)], .012, 4, P('iron')) for a in (0.2, 1.77, 3.34, 4.91)])
    f += join([sack(.11, 'paper', None, k).move(math.cos(a) * .52, .20, math.sin(a) * .52) for k, a in enumerate((.7, 2.3, 3.9, 5.4))])
    D['fly2'] = f.move(0, LIFT, 0)
    # 3: the pride of the town: striped, lit from inside, with sails and a row of lanterns
    ba = wicker([(.44, 0), (.49, .06), (.54, .48), (.58, .54), (.50, .54), (.47, .12), (0, .11)]) + torus(.56, .035, P('red'), 20, 5).rx(90).move(0, .53, 0)
    prof = [(.30, 0), (.62, .26), (1.12, .84), (1.40, 1.56), (1.34, 2.20), (.98, 2.72), (.50, 3.02), (.20, 3.10), (0, 3.11)]
    en = gores(prof, 16, ('red', 'cream', 'mustard', 'cream'))
    ring_ = lathe([(1.415, 1.42), (1.425, 1.72)], 40, P('teal'), smooth=60) + around(12, 1.435, lambda k: star(.11, .015, 'gold'), 1.52)
    crown = lathe([(.24, 0), (.28, .05), (.20, .12), (.08, .15), (.06, .26), (0, .28)], 14, P('gold'), smooth=50).gloss(1).move(0, 3.08, 0) + flag(.55, 'red').move(0, 3.30, 0)
    sk = around(16, .62, lambda k: quads([(-.12, 0, 0), (.12, 0, 0), (.09, -.15, .02), (0, -.20, .03), (-.09, -.15, .02)], [(0, 4, 3, 2), (0, 2, 1)], P('red' if k % 2 else 'gold'), smooth=5), .28)
    lamps = around(8, .92, lambda k: tube([(0, 0, 0), (0, -.20, 0)], .008, 3, P('ink')) + ball(.075, P(('warm', 'pink', 'sky', 'mint')[k % 4]), 8, 6).glow(.03).move(0, -.26, 0), .60)
    f = ba + shrouds(.53, .52, .60, 1.52, 10, .016) + (en + ring_ + crown + sk + lamps).move(0, 1.28, 0) + flame(.34, .09, 'orange', .2, (0, 1.06, 0)) + cyl(.11, .12, P('brass'), 10, b=.01).gloss(1).move(0, .94, 0) + join([tube([(math.cos(a) * .55, .98, math.sin(a) * .55), (0, .96, 0)], .014, 4, P('iron')) for a in (0.2, 1.77, 3.34, 4.91)])
    f += join([sack(.12, 'paper', None, k).move(math.cos(a) * .62, .24, math.sin(a) * .62) for k, a in enumerate((.7, 2.3, 3.9, 5.4))]) + banner((-.54, .52, .22), (.54, .52, .22), .12, 6) + lantern(.18).move(0, .54, .55)
    for s in (-1, 1):
        f += quads([(s * .56, .36, -.06), (s * 1.30, .30, -.16), (s * 1.12, .92, -.12), (s * .60, .62, -.06)], [(0, 1, 2, 3), (3, 2, 1, 0)], P('cream' if s > 0 else 'mustard'), smooth=5).anim(FLAP, (s * .56, .4, 0), .22 * s) + tube([(s * .52, .36, 0), (s * 1.32, .29, -.16)], .016, 4, P('wood'))
    D['fly3'] = f.move(0, LIFT, 0)
    return D
