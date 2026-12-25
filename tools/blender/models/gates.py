"""Gates of the districts. Each one is a lost thing big enough to walk under: scissors, a pea pod, an awning on
button stacks, two sugar canes and a quilt between clothes pegs. Three stages: bare, with bunting, with lights."""
from hc.kit import *
import numpy as np
from hc.registry import model
from .civic import disc, gear, flag
from .feasts import star, bulbs, bloom
from .homes import greens

TAU = 2 * math.pi


# --- emblems ------------------------------------------------------------------------------------------------------

def moon(r, t, color):
    a = [math.radians(d) for d in range(50, 311, 20)]
    out = [(math.cos(q) * r, math.sin(q) * r) for q in a]
    c, k = (.42 * r, 0), .80 * r
    q0 = math.atan2(out[-1][1] - c[1], out[-1][0] - c[0])
    q1 = math.atan2(out[0][1] - c[1], out[0][0] - c[0])
    q0 = q0 + TAU if q0 < q1 else q0
    inner = [(c[0] + math.cos(q) * k, c[1] + math.sin(q) * k) for q in np.linspace(q0, q1, 11)[1:-1]]
    tri = []
    n = len(inner)
    pts = out + inner
    V = [(x, y, t) for x, y in pts] + [(x, y, 0) for x, y in pts]
    m = len(out)
    F = []
    for i in range(m - 1):
        j0 = m + n - 1 - round(i * (n - 1) / (m - 1))
        j1 = m + n - 1 - round((i + 1) * (n - 1) / (m - 1))
        F.append((i, i + 1, j1))
        if j0 != j1:
            F.append((i, j1, j0))
    k = len(pts)
    side = [(i, i + k, (i + 1) % k) for i in range(k)] + [((i + 1) % k, i + k, (i + 1) % k + k) for i in range(k)]
    return quads(V, F, light(P(color), .1), smooth=20) + quads(V, side, dark(P(color), .12), smooth=20)


def seed(h, t):
    """A sunflower seed, the money of the town."""
    q = np.linspace(0, TAU, 21)[:-1] + math.pi / 2
    w = lambda y: .345 * h * (1 - max(y / h + .06, 0) * 1.55) if y > -.06 * h else .345 * h
    rim = [(math.cos(k) * w(math.sin(k) * h * .5), math.sin(k) * h * .5) for k in q]
    g = extrude(rim, t, P('ink'), b=.012)
    for x, lo, hi in ((-.17, -.30, .10), (0, -.38, .30), (.17, -.30, .10)):
        g += extrude([((x - .042) * h, lo * h), ((x + .042) * h, lo * h), (x * h * .55 + .010, hi * h), (x * h * .55 - .010, hi * h)], .014, P('cream'), b=0).move(0, 0, t * .5)
    return g


def sprout(s, t):
    lf = [(0, 0), (.30, .06), (.62, .30), (.74, .64), (.40, .62), (.10, .36)]
    a = extrude([(x * s, y * s) for x, y in lf], t, P('leaf'), b=.01)
    b = extrude([(-x * s * .86, y * s * .86) for x, y in reversed(lf)], t, P('leaf_l'), b=.01)
    return (a + b + box(.07 * s, .60 * s, t, P('leaf_d'), b=0).move(0, -.56 * s, 0)).move(0, -.06 * s, 0)


def tools_():
    h = box(.055, .46, .05, P('wood_l'), b=.012).move(0, -.24, 0) + box(.24, .11, .075, P('red'), b=.02).move(0, .17, 0)
    return gear(.21, 9, .05, 'brass', 'iron').move(0, 0, .02) + h.rz(-38).move(0, 0, .065)


def badge(kind, r=.37):
    """A cork coaster with a painted picture on both sides."""
    ring, field = {'craft': ('red', 'cream'), 'garden': ('leaf_d', 'cream'), 'trade': ('orange', 'warm'), 'play': ('blue', 'sky'), 'quiet': ('plum', 'navy')}[kind]
    rim = cyl(r, .10, P('#d3a372'), 22, b=.02).rx(90).move(0, 0, -.05) + torus(r * .97, .042, P(ring), 22, 6)
    face = disc(r * .86, .02, field, 20, b=0)
    pic = {'craft': tools_, 'garden': lambda: sprout(.36, .05), 'trade': lambda: seed(.46, .05), 'play': lambda: star(.27, .05, 'mustard', b=.014),
           'quiet': lambda: moon(.23, .05, 'cream').move(.02, 0, 0) + star(.075, .03, 'mustard', b=0).move(.13, .10, .01)}[kind]
    side = face.move(0, 0, .045) + pic().move(0, 0, .085)
    return rim + side + side.c().ry(180)


def hung(g, y, top, dx=.20, cord='wood_d'):
    """An emblem on two cords; it sways a little."""
    b = g.move(0, y, 0) + join([tube([(s * dx, top, 0), (s * dx * .9, y + .28, 0)], .014, 4, P(cord), round_caps=False) for s in (-1, 1)])
    return b.anim(SWAY, (0, top, 0), .35, .2)


# --- what every gate gets as the district grows ----------------------------------------------------------------------

def bunting(y, colors, x=.90, z=.92):
    """Pennants from the posts to four pegs in the ground."""
    out = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            out.append(banner((sx * x, y, 0), (sx * .97, .50, sz * z), .10, 4, colors, .15))
            out.append(cyl(.030, .54, P('wood_l'), 6, b=.01).move(sx * .97, 0, sz * z) + ball(.045, P(colors[0]), 6, 4).move(sx * .97, .55, sz * z))
    return join(out)


def crown(y, x, colors):
    """Flags on both posts."""
    return join([flag(.52, colors[i % 2], .30).move(s * x, y, 0) for i, s in enumerate((-1, 1))])


SPAN = 1.19                            # the posts end up one tile from the middle, so the middle tile stays free


def big(out):
    return {k: g.scale(SPAN) for k, g in out.items()}


def staged(base, y, colors, lights, top, x=.84):
    a = base()
    b = a.c() + bunting(y, colors)
    c = b.c() + lights + crown(top, x, colors)
    return dict(t1=a, t2=b, t3=c)


# --- the five gates -----------------------------------------------------------------------------------------------------

def blade():
    """Half of a pair of scissors along +Y with its tip at the origin."""
    L = 1.74
    b = extrude([(-.012, 0), (.03, .02), (.115, L * .55), (.125, L * .96), (.05, L + .16), (-.05, L + .16), (-.075, L * .92), (-.055, L * .4)], .05, P('tin'), b=.012, hl=.3).gloss(1)
    edge = extrude([(-.012, .02), (.0, .02), (-.022, L * .5), (-.045, L * .88), (-.075, L * .90), (-.055, L * .4)], .056, P('white'), b=0).gloss(1)
    neck = tube([(0, L + .10, 0), (.02, L + .34, 0), (.07, L + .50, 0)], [.060, .055, .062], 7, P('red'), round_caps=True)
    grip = torus(.21, .062, P('red'), 18, 7).scale(1, 1.22, 1).move(.05, L + .74, 0)
    return b + edge + neck + grip.gloss(.5)


@model('gate_craft', 'gates', dist=1.4)
def craft():
    """Open scissors, the points stuck into two spools of thread."""
    def base():
        g = []
        for s, th in ((-1, 'red'), (1, 'teal')):
            g.append(spool(.25, .42, th, .9).move(s * .84, 0, 0))
        a = blade().rz(-28.5).move(-.84, .22, .03)
        b = blade().flipx().rz(28.5).move(.84, .22, -.03)
        g += [a, b, badge('craft').move(0, 1.77, 0)]
        g.append(gear(.20, 9, .08, 'copper', 'iron').rx(-78).move(-.62, .10, .52) + thimble(.13, .19).move(.58, 0, .50))
        return join(g)
    lights = bulbs((-.84, .62, .10), (0, 1.36, .10), .06, ('mustard', 'red', 'cream'), 5) + bulbs((0, 1.36, .10), (.84, .62, .10), .06, ('teal', 'cream', 'mustard'), 5)
    out = staged(base, .46, ('red', 'cream', 'teal'), lights, 0, 0)
    out['t3'] = out['t2'].c() + lights + join([flag(.44, c, .28).move(s * .51, 2.58, 0) for c, s in (('red', 1), ('teal', -1))])
    return big(out)


def carrot(h=1.22, r=.235, seed=0):
    prof = [(r * .52, 0), (r * .70, h * .16), (r * .88, h * .45), (r * 1.0, h * .74), (r * .94, h * .90), (r * .55, h * .985), (0, h)]
    g = lathe(prof, 14, P('orange'), smooth=60, wob=lambda a, y: 1 + .02 * math.sin(3 * a + y * 9))
    at = lambda y: float(np.interp(y, [q for _, q in prof], [q for q, _ in prof]))
    for k in range(8):
        y, a0, w = h * (.10 + .095 * k), k * 2.2 + seed, math.radians(70 + 34 * (k % 3))
        g += tube([(math.sin(a0 + w * t) * at(y) * .992, y, math.cos(a0 + w * t) * at(y) * .992) for t in np.linspace(0, 1, 7)], [.004, .013, .016, .016, .016, .013, .004], 4, dark(P('orange'), .20), round_caps=False)
    for i in range(7):
        a = i * 2.4 + seed
        g += tube(spline([(0, h - .02, 0), (math.sin(a) * .09, h + .22, math.cos(a) * .09), (math.sin(a) * (.20 + .04 * (i % 3)), h + .44 + .05 * (i % 2), math.cos(a) * .20)], 3), [.030, .028, .026, .026, .03, .034, .02], 5, P(('leaf', 'leaf_d', 'leaf_l')[i % 3]))
    return g + cyl(.33, .07, P('soil'), 12, b=.03)


@model('gate_garden', 'gates', dist=1.4)
def garden():
    """A pea pod across two carrots."""
    def base():
        g = [carrot(1.24, .22, 0).move(-.84, 0, 0), carrot(1.18, .235, 2).move(.84, 0, 0)]
        arc = lambda t: np.array([math.sin(t) * 1.16, 1.02 + math.cos(t) * .92, 0])
        ts = np.linspace(-1.02, 1.02, 15)
        rr = [.03] + [.105 + .085 * math.sin(math.pi * i / 14) for i in range(1, 14)] + [.03]
        g.append(tube([arc(t) + np.array([0, .03, 0]) for t in ts], rr, 9, P('leaf'), flat=1.0))
        for i, t in enumerate(np.linspace(-.72, .72, 7)):
            p = arc(t)
            r = .155 - .020 * abs(i - 3)
            g.append(ball(r, P('leaf_l'), 11, 8).move(p[0], p[1] - .055 * math.cos(t), p[2] + .115).gloss(.35))
            g.append(ball(r, P('leaf_l'), 11, 8).move(p[0], p[1] - .055 * math.cos(t), p[2] - .115).gloss(.35))
        p = arc(1.02)
        g.append(tube(spline([p, p + np.array([.14, -.02, .02]), p + np.array([.20, .13, .04]), p + np.array([.10, .20, .03]), p + np.array([.07, .09, .0])], 4), .020, 5, P('leaf_d')))
        p = arc(-1.02)
        for k, a in enumerate((-30, 25, 80)):
            g.append(leaf(.34, .17, P('leaf_d'), n=4).rz(a + 60).move(*p))
        g.append(hung(badge('garden'), 1.30, 1.84))
        g.append(greens(5, [(-.60, .55, 'f'), (.62, .60, 't'), (-.55, -.62, 't'), (.55, -.58, 'f')]))
        return join(g)
    lights = bulbs((-.80, 1.44, .16), (0, 1.80, .24), .02, ('mustard', 'pink', 'cream'), 4) + bulbs((0, 1.80, .24), (.80, 1.44, .16), .02, ('mustard', 'pink', 'cream'), 4)
    lights += join([bloom(.13, c, 'mustard', 6).rx(28).move(x, y, z) for c, x, y, z in (('pink', -.36, 1.98, .12), ('white', .10, 2.10, .10), ('lav', .52, 1.88, .12))])
    return big(staged(base, 1.10, ('leaf_l', 'cream', 'pink'), lights, 1.40, .84))


@model('gate_trade', 'gates', dist=1.4)
def trade():
    """An awning on two stacks of buttons."""
    def base():
        rnd = random.Random(4)
        g = []
        cols = ('red', 'cream', 'teal', 'mustard', 'plum', 'mint', 'orange', 'blue', 'cream')
        for s in (-1, 1):
            y = 0.0
            for i in range(9):
                t = .150
                r, c = .27 - .012 * (i % 3), P(cols[(i * 2 + (3 if s > 0 else 0)) % 9])
                b = lathe([(r * .88, 0), (r, t * .30), (r, t * .74), (r * .88, t), (r * .60, t), (0, t * .92)], 16, c, cols=[dark(c, .10), c, light(c, .08), light(c, .12), dark(c, .05)], smooth=50).gloss(.6).ry(rnd.uniform(0, 90))
                g.append(b.move(s * .84 + rnd.uniform(-.030, .030), y, rnd.uniform(-.030, .030)))
                y += t * .93
        rod = tube([(-1.05, 1.32, 0), (1.05, 1.32, 0)], .040, 7, P('wood_l'))
        a = awning(2.16, .44, .22, ('orange', 'cream'), 8)
        g += [rod, a.c().move(0, 1.62, 0), a.ry(180).move(0, 1.62, 0), tube([(-1.08, 1.62, 0), (1.08, 1.62, 0)], .035, 6, P('wood_d'))]
        g += [cyl(.030, .34, P('wood_d'), 6, b=0).move(s * .84, 1.30, 0) for s in (-1, 1)]
        for i in range(7):
            x = -.48 + i * .16
            g.append(ball(.062, P(('red', 'mustard', 'teal')[i % 3]), 8, 6, sy=.8).move(x, 1.32, 0).gloss(.6))
        g.append(badge('trade', .39).move(0, 2.02, 0))
        g += [cyl(.030, .012, P('ink'), 6, b=0).move(s * .84 + x, 1.332, z) for s in (-1, 1) for x, z in ((-.07, -.07), (.07, -.07), (-.07, .07), (.07, .07))]
        g.append(crate(.34, .22, 'red', seed=2).move(-.60, 0, .62).ry(0) + sack(.15, 'paper', 'mustard', 3).move(.62, 0, .60))
        return join(g)
    lights = bulbs((-1.06, 1.36, .47), (0, 1.30, .47), .05, ('cream', 'mustard', 'red'), 5) + bulbs((0, 1.30, .47), (1.06, 1.36, .47), .05, ('cream', 'mustard', 'red'), 5)
    return big(staged(base, 1.28, ('orange', 'cream', 'teal'), lights, 1.64, .98))


def cane(sx, colors=('red', 'white')):
    """Half of the arch: a sugar cane bent towards the middle."""
    pts = spline([(sx * .84, 0, 0), (sx * .84, .70, 0), (sx * .84, 1.30, 0), (sx * .62, 1.86, 0), (sx * .24, 2.10, 0), (0, 2.06, 0)], 6)
    g = []
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        g.append(tube([a - (b - a) * .02, b + (b - a) * .02], .125, 10, P(colors[(i // 2) % 2]), round_caps=False).gloss(.6))
    return join(g)


def pinwheel(r=.27, colors=('red', 'mustard', 'teal', 'white'), ph=0.0):
    g = []
    for i in range(4):
        q = quads([(0, 0, .02), (r, 0, .0), (r * .72, r * .72, .0), (r * .30, r * .30, .07)], [(0, 1, 2), (0, 2, 3)], P(colors[i]), smooth=10)
        b = quads([(0, 0, .015), (r, 0, -.005), (r * .72, r * .72, -.005), (r * .30, r * .30, .06)], [(0, 2, 1), (0, 3, 2)], dark(P(colors[i]), .12), smooth=10)
        g.append((q + b).rz(90 * i))
    return (join(g) + ball(.035, P('gold'), 7, 5).move(0, 0, .05)).anim(SPIN_Z, (0, 0, 0), .9, ph)


@model('gate_play', 'gates', dist=1.4)
def play():
    """Two sugar canes tied together with a bow."""
    def base():
        g = [cane(-1), cane(1, ('white', 'red'))]
        for s in (-1, 1):
            g.append(cyl(.27, .12, P('mint'), 14, b=.04).move(s * .84, 0, 0) + ball(.15, P('blue'), 10, 7).move(s * .62, .14, .50 * s))
            loop = tube(spline([(0, 0, 0), (s * .20, .17, .02), (s * .40, .10, .03), (s * .34, -.08, .03), (0, 0, 0)], 4), .052, 6, P('blue'), flat=.45)
            tail = tube(spline([(0, 0, 0), (s * .13, -.18, .05), (s * .18, -.36, .03)], 3), .045, 5, P('blue'), flat=.4)
            g.append((loop + tail).move(0, 2.10, .13))
        g.append(ball(.085, P('sky'), 9, 7).move(0, 2.10, .16))
        g.append(hung(badge('play'), 1.42, 2.00, .18, 'blue'))
        return join(g)
    wheels = join([(cyl(.018, .56, P('wood_l'), 6, b=0) + pinwheel(.25, ph=.3 * s).move(0, .56, .05) + pinwheel(.25, ph=.5).ry(180).move(0, .56, -.05)).move(s * .84, 1.62, 0) for s in (-1, 1)])
    lights = bulbs((-.84, 1.50, .15), (0, 1.90, .15), .10, ('mustard', 'sky', 'pink'), 5) + bulbs((0, 1.90, .15), (.84, 1.50, .15), .10, ('mustard', 'sky', 'pink'), 5)
    a = base()
    b = a.c() + bunting(1.20, ('blue', 'mustard', 'pink')) + wheels
    balloon = lambda c, x, y, z: ball(.17, P(c), 12, 9, sy=1.18).move(x, y, z).gloss(.8) + tube([(x, y - .19, z), (0, 0, 0)], .008, 3, P('white'), round_caps=False)
    bunch = join([balloon('red', -.10, .62, .05), balloon('mustard', .16, .72, 0), balloon('teal', .02, .92, -.06)]).anim(SWAY, (0, 0, 0), .8, .4)
    return big(dict(t1=a, t2=b, t3=b.c() + lights + bunch.move(0, 2.16, 0)))


def peg(h=1.86):
    """A clothes peg standing on its legs."""
    half = [(0, 0), (.13, .02), (.17, .30), (.17, h * .62), (.13, h * .70), (.17, h * .78), (.10, h), (.02, h), (.02, .42)]
    a = extrude(half, .26, P('wood_l'), b=.022)
    b = extrude([(-x, y) for x, y in reversed(half)], .26, P('wood'), b=.022)
    ring = tube([(.20 * math.cos(q), h * .66 + .035 * math.sin(q * 2), .17 * math.sin(q)) for q in np.linspace(0, TAU, 17)[:-1]], .022, 5, P('tin'), closed=True).gloss(1)
    return a + b + ring


@model('gate_quiet', 'gates', dist=1.4)
def quiet():
    """A quilt on a line between two clothes pegs."""
    def base():
        g = [peg().ry(90).move(-.86, 0, 0), peg().ry(90).move(.86, 0, 0)]
        n, m = 6, 3
        cols = ('lav', 'cream', 'sky', 'pink', 'mint', 'white')
        sag = lambda x: 1.62 - .13 * (1 - (x / .78) ** 2)
        for i in range(n):
            for j in range(m):
                x0, x1 = -.74 + 1.48 * i / n, -.74 + 1.48 * (i + 1) / n
                z = lambda x, y: .035 * math.sin(x * 9) * (1 + j * .5)
                V = [(x0, sag(x0) - .15 * j, z(x0, j)), (x1, sag(x1) - .15 * j, z(x1, j)), (x1, sag(x1) - .15 * (j + 1), z(x1, j) * 1.25), (x0, sag(x0) - .15 * (j + 1), z(x0, j) * 1.25)]
                c = P(cols[(i * 2 + j * 3) % 6])
                g.append(quads(V, [(0, 3, 2, 1)], c, smooth=20) + quads([(a, b, d - .02) for a, b, d in V], [(0, 1, 2, 3)], dark(c, .07), smooth=20))
        q = join(g[2:]).anim(SWAY, (0, 1.62, 0), .30, .1)
        line = tube([(-.90, 1.66, 0)] + [(x, sag(x) + .01, 0) for x in np.linspace(-.76, .76, 9)] + [(.90, 1.66, 0)], .022, 5, P('white'), round_caps=False)
        wool = join([ball(r, P(c), 10, 7, sy=.9).move(x, r * .8, z) for r, c, x, z in ((.19, 'white', -.62, .52), (.13, 'cream', -.40, .66), (.15, 'white', .60, -.55), (.17, 'lav', .62, .56))])
        return join([g[0], g[1], q, line, wool, badge('quiet').move(0, 1.98, 0), tube([(0, 1.50, 0), (0, 1.72, 0)], .03, 5, P('wood_d'))])
    lamps = join([(tube([(0, 0, 0), (0, -.10, 0)], .010, 4, P('iron')) + lantern(.24, 'mustard', .9).move(0, -.34, 0)).move(s * .62, 1.26, .16) for s in (-1, 1)])
    lights = bulbs((-.84, 1.80, .10), (0, 1.58, .14), .06, ('mustard', 'cream', 'lav'), 5) + bulbs((0, 1.58, .14), (.84, 1.80, .10), .06, ('mustard', 'cream', 'lav'), 5)
    a = base()
    b = a.c() + bunting(1.30, ('plum', 'cream', 'lav'))
    stars = join([tube([(x, 1.52, 0), (x, y, 0)], .006, 3, P('white'), round_caps=False) + star(.085, .03, 'mustard', b=0).move(x, y - .06, 0) for x, y in ((-.44, 1.00), (.44, 1.04))])
    return big(dict(t1=a, t2=b, t3=b.c() + lights + stars.anim(SWAY, (0, 1.5, 0), .5, .3) + join([flag(.44, c, .28).move(s * .86, 1.84, 0) for c, s in (('plum', -1), ('lav', 1))])))


@model('emblems', 'gates', ground=False)
def emblems():
    return {k: badge(k) for k in ('craft', 'garden', 'trade', 'play', 'quiet')}
