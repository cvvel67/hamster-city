"""The four feasts of the year: a gramophone square whose record is the dance floor, the four centrepieces
that grow on it step by step, what neighbours put beside their doors, and twelve seasonal decorations."""
from hc.kit import *
import numpy as np
from mathutils import Vector
from mathutils.geometry import tessellate_polygon
from hc.registry import model
from .homes import greens
from .civic import disc, umbrella

TAU = 2 * math.pi
REC = .10                              # height of the record's surface
POSTS = ((-1.58, -1.58), (-1.58, 1.58))   # the corner next to the viewer stays open
HORN = (1.39, 2.66, -1.32)             # where the third string of lights is tied
RAINBOW = ('red', 'orange', 'mustard', 'leaf', 'teal', 'sky', 'lav', 'pink')
FOLK = ('red', 'white')
SOFT = ('pink', 'white', 'mint', 'lav')


def star(r, t, color, b=.01, inner=.44, n=5):
    return extrude([(math.cos(math.pi / 2 + math.pi / n * i) * (r if i % 2 == 0 else r * inner), math.sin(math.pi / 2 + math.pi / n * i) * (r if i % 2 == 0 else r * inner)) for i in range(n * 2)], t, P(color), b=b)


def bloom(r=.10, color='rose', center='mustard', n=5):
    return lathe([(r, 0), (r * .7, r * .16), (0, r * .24)], n * 3, P(color), smooth=70, wob=lambda q, y: .62 + .38 * abs(math.cos(q * n / 2))) + ball(r * .32, P(center), 6, 4, sy=.6).move(0, r * .22, 0)


def bulbs(a, b, sag, colors, n=7, r=.050, cord='leaf_d'):
    """A string of little lamps; they light up one after another when it gets dark."""
    pts = sag_pts(a, b, sag, 14)
    g = tube(pts, .010, 3, P(cord), round_caps=False)
    q = sag_pts(a, b, sag, n + 1)[1:-1]
    return g + join([ball(r, P(colors[k % len(colors)]), 7, 5, sy=1.25).glow(.03 + .13 * k % .9 + .02).move(p[0], p[1] - r * 1.15, p[2]) for k, p in enumerate(q)])


def strings(top, colors, r0=.06, sag=.42, n=7):
    """Strings of lights from the top of the centrepiece to the posts and the horn."""
    out = []
    for x, y, z in [(p[0], 1.86, p[1]) for p in POSTS] + [HORN]:
        a = math.atan2(x, z)
        out.append(bulbs((math.sin(a) * r0, top, math.cos(a) * r0), (x, y, z), sag, colors, n))
    return join(out)


def basket(r=.22, h=.20, color='straw', handle=True):
    g = lathe([(r * .74, 0), (r * .98, h * .55), (r, h), (r * .90, h), (r * .82, h * .5), (0, h * .42)], 16, P(color), smooth=35, wob=lambda a, y: 1 + .035 * math.sin(a * 16))
    g += torus(r * .98, r * .09, dark(P(color), .14), 16, 5).rx(90).move(0, h, 0)
    if handle:
        g += tube(spline([(-r * .95, h, 0), (-r * .62, h + r * 1.1, 0), (r * .62, h + r * 1.1, 0), (r * .95, h, 0)], 4), r * .075, 5, dark(P(color), .2), round_caps=False)
    return g


def egg(r, base, pattern, seed=0):
    """A painted egg: bands, zigzags or dots."""
    g = ball(r, P(base), 14, 11, sy=1.32).subdiv(r * .58)
    a, b = hx(P(pattern[0])), hx(P(pattern[1]))

    def f(p, n, q):
        y = p[:, 1:2] / (r * 1.32)
        t = np.arctan2(p[:, 0:1], p[:, 2:3])
        if seed % 3 == 0:
            q = np.where(np.abs(y) < .16, a, q)
            return np.where(np.abs(np.abs(y) - .42) < .06, b, q)
        if seed % 3 == 1:
            z = .17 * (np.abs(((t * 4 / math.pi) % 2) - 1) * 2 - 1)
            q = np.where(np.abs(y - z) < .10, a, q)
            return np.where(np.abs(np.abs(y) - .62) < .07, b, q)
        d = np.cos(t * 5) * np.cos(y * 7.5)
        return np.where(d > .60, a, np.where(np.abs(np.abs(y) - .74) < .05, b, q))
    return g.paint(f).gloss(.55).move(0, r * 1.25, 0)


def gift(w, h, d, paper, band, turn=0.0):
    g = box(w, h, d, P(paper), b=.012) + box(w * .20, h + .012, d + .012, P(band), b=0).move(0, -.003, 0) + box(w + .012, h + .012, d * .20, P(band), b=0).move(0, -.003, 0)
    g += join([torus(w * .15, w * .045, P(band), 9, 4).scale(1, .75, 1).rz(s * 34).move(s * w * .13, h + w * .10, 0) for s in (-1, 1)]) + ball(w * .06, P(band), 6, 4).move(0, h + w * .04, 0)
    return g.gloss(.3).ry(turn)


def cane(h=.3, r=.022):
    pts = [(0, y, 0) for y in np.linspace(0, h * .72, 8)] + [(h * .15 - math.cos(a) * h * .15, h * .72 + math.sin(a) * h * .17, 0) for a in np.linspace(.35, math.pi, 7)]
    return tube(pts, r, 6, P('white'), cols=[P('red') if k % 2 else P('white') for k in range(len(pts))]).gloss(.6)


# --- the square ---------------------------------------------------------------------------------------------

@model('square', 'feasts')
def square():
    """A record player left in the grass. The record itself is a separate piece, so that it can turn."""
    g = lathe([(1.98, 0), (1.99, .035), (1.90, .06), (0, .06)], 40, P('sand'), smooth=40)
    rnd = random.Random(3)
    n = 40
    for k in range(n):
        a = TAU * k / n
        g += pebble(.105 + rnd.random() * .02, ('stone', 'stone_d', 'cream', 'stone')[k % 4], k % 7, res=.07, flat=.55).ry(rnd.uniform(0, 360)).move(math.sin(a) * 1.93, .0, math.cos(a) * 1.93)
    # pencils hold the lights, the third string hangs on the horn
    for (x, z), c in zip(POSTS, ('sky', 'mustard')):
        g += pencil(1.62, .075, c, False).move(x, 0, z) + ball(.045, P('brass'), 6, 4).gloss(1).move(x, 1.86, z) + tuft(.22, 5, 'leaf', .10, int(x * 9 + z * 5)).move(x * 1.05, 0, z * 1.05)
    g += bloom(.07, 'white').move(1.72, .08, 1.36) + bloom(.06, 'pink').move(-1.74, .07, 1.34) + bloom(.06, 'mustard').move(1.38, .07, -1.74)
    # the player: a cigar box with a crank, a brass neck and a horn like a morning glory
    bx = box(.74, .40, .74, P('wood'), b=.03) + box(.78, .05, .78, P('wood_d'), b=.015).move(0, .39, 0) + box(.78, .05, .78, P('wood_d'), b=.015)
    bx += disc(.13, .012, 'brass', 14, 0).gloss(1).move(0, .22, .37) + disc(.075, .014, 'cream', 12, 0).move(0, .22, .372)
    bx += (cyl(.022, .20, P('brass'), 6, b=0).rz(-90) + box(.024, .20, .030, P('brass'), b=0, base=False).move(.20, -.08, 0) + cyl(.030, .12, P('red'), 7, b=.01).rz(-90).move(.20, -.17, 0)).gloss(.9).move(.37, .20, .10).anim(SPIN_X, (.37, .20, .10), 1.1)
    bx = bx.ry(-32).move(1.46, .02, -1.44)
    neck = tube(spline([(1.46, .42, -1.44), (1.54, .80, -1.54), (1.60, 1.25, -1.62), (1.55, 1.58, -1.60), (1.42, 1.74, -1.48)], 4), [.075, .072, .070, .068, .066, .066, .068, .070, .072, .076, .080, .084, .088, .092, .096, .100, .104], 9, P('brass')).gloss(1)
    pet = lambda a, y: 1 + (.075 * math.cos(a * 8)) * max(0, (y - .42) / .4)
    horn = lathe([(.10, 0), (.15, .22), (.25, .42), (.43, .60), (.68, .70), (.72, .71), (.66, .68), (.40, .56), (.22, .38), (.12, .16), (0, .10)], 32, P('red'),
                 cols=[P('brass'), P('brass'), light(P('red'), .05), P('red'), light(P('red'), .12), P('gold'), light(P('red'), .22), P('red'), dark(P('red'), .25), dark(P('red'), .5)], smooth=70, wob=pet).gloss(.75)
    horn += join([tube([(.115 * math.sin(a), .06, .115 * math.cos(a)), (.26 * math.sin(a), .43, .26 * math.cos(a)), (.68 * math.sin(a), .705, .68 * math.cos(a))], .010, 4, P('gold'), round_caps=False) for a in np.linspace(0, TAU, 9)[:-1]]).gloss(1)
    g += bx + neck + horn.rx(56).ry(-14).move(1.44, 1.72, -1.50)
    # the arm with the needle reaches over the rim of the record
    arm = tube(spline([(1.36, .50, -1.10), (1.52, .58, -.62), (1.48, .50, -.18), (1.38, .30, .04)], 4), .040, 7, P('tin')).gloss(1) + box(.11, .10, .22, P('ink'), b=.02, base=False).rx(12).move(1.36, .24, .10) + cyl(.012, .10, P('brass'), 5, b=0, r2=.02).move(1.35, .115, .16) + cyl(.07, .10, P('brass'), 10, b=.01).gloss(1).move(1.36, .42, -1.10)
    D = {'square': g, 'arm': arm.move(-1.36, 0, 1.10)}      # the arm swings around its own pivot
    # the record: grooves, a paper label with four seasons, a brass pin
    v = '#6b3a5e'
    prof, cols = [(1.80, .06), (1.82, .075), (1.81, .095)], [dark(v, .3), dark(v, .15), light(v, .14)]
    for k, r in enumerate(np.linspace(1.74, .86, 15)):
        up = .100 if k % 2 == 0 else .092
        prof.append((r, up))
        cols.append(light(v, .07) if k % 2 else dark(v, .14 if k % 6 else .30))
    prof += [(.80, .096), (.78, .10), (0, .10)]
    cols += [dark(v, .2), P('cream'), P('cream')]
    rec = lathe(prof, 48, v, cols=cols[:len(prof) - 1], smooth=40).gloss(.85)
    quarter = lambda c, a: quads([(0, .104, 0)] + [(math.sin(a + t) * .66, .104, math.cos(a + t) * .66) for t in np.linspace(.07, math.pi / 2 - .07, 8)], [(0, k, k + 1) for k in range(1, 8)], P(c))
    rec += join([quarter(c, k * math.pi / 2) for k, c in enumerate(('pink', 'mustard', 'orange', 'sky'))])
    rec += join([bloom(.10, 'white', 'mustard').move(.30, .108, .30), star(.13, .01, 'cream', 0, .62, 10).rx(-90).move(.30, .112, -.30), kite(.24, .17, 'red', .2).ry(200).move(-.30, .112, -.20), star(.13, .01, 'white', 0, .34, 6).rx(-90).move(-.30, .112, .30)])
    # a scratch and three dance steps worn into the grooves
    rec += join([tube([(math.sin(a) * 1.60, .103, math.cos(a) * 1.60), (math.sin(a + .16) * 1.12, .103, math.cos(a + .16) * 1.12)], .006, 3, light(v, .4), round_caps=False) for a in (2.2,)])
    rec += cyl(.045, .10, P('brass'), 8, b=.015).gloss(1).move(0, .10, 0)
    D['record'] = rec
    return D


# --- centrepieces, one file, parts named <season>_<step>[look] ---------------------------------------------------

def maypole():
    D = {}
    H = 3.95
    g = spool(.46, .52, 'rose', .85, 'wood_l').move(0, REC, 0)
    g += lathe([(.085, .45), (.075, 1.8), (.055, 3.3), (.045, 3.72)], 12, P('white'), smooth=60).gloss(.35).move(0, REC - .02, 0)
    g += tube([(math.sin(t * 13) * (.092 - .010 * t), .62 + t * 1.02, math.cos(t * 13) * (.092 - .010 * t)) for t in np.linspace(0, 2.9, 66)], .024, 4, P('red'), flat=.45, round_caps=False)
    g += lathe([(.045, 0), (.15, .05), (.18, .16), (.15, .27), (.05, .33), (0, .34)], 16, P('mustard'), smooth=60).gloss(.8).move(0, 3.70, 0)
    ring = torus(.40, .075, P('leaf'), 20, 6).rx(90) + join([kite(.20, .11, ('leaf', 'leaf_d', 'leaf_l')[k % 3], .4).rx(-28 + 60 * (k % 2)).ry(k * 37).move(math.sin(k * .42) * .40, .03, math.cos(k * .42) * .40) for k in range(15)])
    ring += join([bloom(.10, ('rose', 'white', 'mustard', 'pink')[k % 4], 'mustard' if k % 4 != 2 else 'orange').rx(48).ry(k * 45).move(math.sin(k * TAU / 8) * .45, .05, math.cos(k * TAU / 8) * .45) for k in range(8)])
    g += ring.move(0, 3.34, 0) + join([tube([(math.sin(a) * .39, 3.37, math.cos(a) * .39), (0, 3.72, 0)], .010, 3, P('white'), round_caps=False) for a in np.linspace(0, TAU, 5)[:-1]])
    D['spring_1'] = g

    def ribbons(pal, r, y, peg, look=''):
        out = []
        for k in range(8):
            a = TAU * (k + .5) / 8
            c = P(pal[k % len(pal)])
            sx, sz = math.sin(a), math.cos(a)
            pts = [np.array([sx * (.40 + (r - .40) * t), 3.30 + (y - 3.30) * t - .22 * 4 * t * (1 - t) * .55, sz * (.40 + (r - .40) * t)]) for t in np.linspace(0, 1, 9)]
            # a flat band that turns once on its way down
            V, F = [], []
            for i, p in enumerate(pts):
                w = a + math.pi / 2 + i * .42
                d = np.array([math.sin(w), 0, math.cos(w)]) * .058
                V += [p - d, p + d]
            for i in range(8):
                F.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
            out.append(quads(V, F, c, smooth=80) + quads([v - np.array([sx, 0, sz]) * .004 for v in V], [f[::-1] for f in F], dark(c, .14), smooth=80))
            if peg:
                out.append(matchstick(.20, .030, head=pal[(k + 1) % len(pal)]).move(sx * r, REC - .01, sz * r))
            else:
                out.append(ball(.045, c, 6, 4).move(sx * r, y, sz * r))
                out = [join(out).ry(-math.degrees(a))]
                D['rib_%s%d' % (look, k)] = out.pop()
        return join(out) if peg else None
    for s, pal in (('a', RAINBOW), ('b', FOLK), ('c', SOFT)):
        D['spring_2' + s] = ribbons(pal, 1.36, REC + .16, True)
        ribbons(pal, 1.10, .62, False, s)              # one by one, each follows its dancer
    t = strings(REC + 3.36, ('warm', 'pink', 'warm', 'mint'), .40, .30)
    b = basket(.30, .26) + join([egg(r, c, pt, k).rz(z).move(x, .12, y) for k, (r, c, pt, x, y, z) in enumerate(((.115, 'red', ('white', 'mustard'), -.10, .06, 14), (.12, 'sky', ('white', 'navy'), .11, .04, -12), (.11, 'mustard', ('red', 'white'), .0, -.12, 4)))])
    b += join([kite(.16, .10, 'leaf', .3).rx(-20).ry(k * 60).move(math.sin(k) * .24, .24, math.cos(k) * .24) for k in range(6)])
    t += b.move(1.20, .06, 1.78)
    cake = cyl(.24, .035, P('white'), 16, b=.01).gloss(.6) + lathe([(.17, 0), (.20, .12), (.18, .20), (.13, .27), (.045, .27), (.03, .20)], 18, '#d99a4e', cols=['#c98740', '#d99a4e', P('white'), P('white'), P('white')], smooth=45, wob=lambda a, y: 1 + .07 * math.cos(a * 9)).move(0, .035, 0) + join([ball(.026, P(c), 5, 3).move(math.sin(k * 1.05) * .115, .315, math.cos(k * 1.05) * .115) for k, c in enumerate(('red', 'mustard', 'leaf', 'red', 'mustard', 'leaf'))])
    t += cake.move(-1.18, .06, 1.80)
    D['spring_3'] = t
    return D


def flower_head(r, petal, core='#5c3f29', n=15):
    hd = lathe([(0, -.10), (r * .52, -.06), (r * .56, .02), (r * .42, .07), (0, .05)], 14, core, cols=[P('leaf_d'), P('leaf_d'), light(core, .1), '#8a6238'], smooth=60)
    for ring in range(2):
        for i in range(n):
            hd += kite(r * .62, r * .30, light(P(petal), .06 * ring), .22).rx(-6 - 14 * ring).move(0, .0, r * .44).ry(360 / n * (i + .5 * ring))
    return hd


def wreath(kind, r=.21, candle=True):
    col = {'a': ('white', 'mustard'), 'b': ('blue', 'navy'), 'c': ('red', 'ink')}[kind]
    g = torus(r, .052, P('leaf_d'), 14, 5).rx(90) + join([kite(.13, .08, ('leaf', 'leaf_l')[k % 2], .4).rx(-30 + 50 * (k % 2)).ry(k * 51).move(math.sin(k * .70) * r, .03, math.cos(k * .70) * r) for k in range(9)])
    g += join([bloom(.088, col[0] if k % 3 else 'pink', col[1]).rx(26).ry(k * 60 + 20).move(math.sin(k * 1.047 + .35) * r, .035, math.cos(k * 1.047 + .35) * r) for k in range(6)])
    if candle:
        g += cyl(r * .9, .02, P('leaf'), 10, b=0) + cyl(.045, .13, P('cream'), 8, b=.006).move(0, .02, 0)
    return g


def candle_light(r=.036, h=.13):
    return lathe([(r * .4, 0), (r, h * .3), (r * .65, h * .6), (0, h)], 7, P('warm'), smooth=80).glow(.03)


def wianki():
    """A saucer of water under tall sunflowers; wreaths with candles drift around it."""
    D = {}
    g = lathe([(.55, .0), (.62, .03), (1.02, .14), (1.12, .24), (1.10, .26), (1.00, .20), (.60, .08), (0, .07)], 34, P('white'),
              cols=[P('white'), P('white'), light(P('blue'), .06), P('white'), P('white'), P('white'), P('white')], smooth=60).gloss(.8)
    g += join([ball(.034, P('blue'), 6, 3, sy=.35).gloss(.6).rx(-58).ry(k * 360 / 24).move(math.sin(k * TAU / 24) * 1.075, .185, math.cos(k * TAU / 24) * 1.075) for k in range(24)])
    g += cyl(1.02, .012, '#8fcfdc', 30, b=0).gloss(1).move(0, .185, 0) + join([torus(q, .010, '#c9ecf0', 26, 3).rx(90).move(0, .198, 0) for q in (.42, .80)])
    st = lambda p, r: tube(spline(p, 4), [r] * (4 * (len(p) - 1) + 1), 7, P('leaf_d'), round_caps=False)
    heads = (((0, 0, 0), (.06, 1.3, -.04), (-.06, 2.5, -.06), (.12, 3.38, .14), 1.10, 62, 34), ((-.14, 0, .02), (-.34, .9, .02), (-.56, 1.8, .06), (-.52, 2.42, .22), .80, 58, 8), ((.14, 0, 0), (.36, .7, -.06), (.56, 1.4, -.10), (.60, 1.86, .06), .66, 56, 66))
    for k, (a, b, c, d, r, tip, turn) in enumerate(heads):
        g += st((a, b, c, d), .075 - .012 * k).move(0, .10, 0) + flower_head(r * .62, 'mustard').rx(tip).ry(turn).move(d[0], d[1] + .12, d[2])
        for j, t in enumerate((.35, .62)):
            q = np.array(b) * (1 - t) + np.array(c) * t
            g += leaf(.62 - .10 * k, .36, mix(P('leaf_d'), P('leaf'), .4), n=4, bend=.8, tip=.6).rx(-20).ry(40 + 170 * j + 95 * k).move(q[0], q[1], q[2])
    g += pebble(.18, 'stone', 4, res=.08).move(.12, .10, .10) + pebble(.15, 'stone_d', 5, res=.08).move(-.16, .10, .06) + pebble(.14, 'cream', 6, res=.08).move(.02, .10, -.16)
    D['summer_1'] = g.move(0, REC - .02, 0)
    for s, pal in (('a', ('white', 'mustard')), ('b', ('blue', 'sky')), ('c', ('red', 'pink'))):
        w = join([wreath(s, .19).rx(3 * (-1) ** k).ry(k * 50).move(math.sin(TAU * k / 5) * .70, .215 + REC - .02, math.cos(TAU * k / 5) * .70) for k in range(5)]).anim(SPIN_Y, (0, 0, 0), .16)
        # flowers wound around the rim of the saucer
        w += join([bloom(.085, pal[k % 2], 'mustard' if s != 'a' or k % 2 == 0 else 'orange').rx(38).ry(k * 20).move(math.sin(k * TAU / 18) * 1.14, .24 + REC, math.cos(k * TAU / 18) * 1.14) for k in range(18)])
        w += join([kite(.17, .10, ('leaf', 'leaf_d')[k % 2], .4).rx(-10).ry(k * 40 + 70).move(math.sin(k * TAU / 9 + .17) * 1.14, .22 + REC, math.cos(k * TAU / 9 + .17) * 1.14) for k in range(9)])
        D['summer_2' + s] = w
        D['wreath_' + s] = wreath(s, .19)
    t = join([candle_light().move(math.sin(TAU * k / 5) * .70, .365 + REC - .02, math.cos(TAU * k / 5) * .70) for k in range(5)]).anim(SPIN_Y, (0, 0, 0), .16)
    t += strings(REC + 3.30, ('warm', 'mustard', 'warm', 'leaf_l'), .10, .34)
    jug = lathe([(.15, 0), (.19, .06), (.18, .26), (.13, .36), (.145, .42), (.12, .40), (.11, .30), (0, .28)], 14, P('glass'), cols=['#f6d86a', '#f6d86a', '#f8e08a', P('glass'), P('glass'), P('glass'), '#f8e08a'], smooth=55).gloss(1)
    jug += tube(spline([(.17, .30, 0), (.28, .28, 0), (.27, .14, 0), (.18, .10, 0)], 3), .020, 5, P('glass')).gloss(1) + cyl(.10, .02, P('mustard'), 12, b=0).rx(70).move(-.03, .39, .09) + tube([(.03, .30, 0), (.09, .56, -.02)], .014, 5, P('red'))
    t += jug.move(-1.20, .06, 1.78) + (lathe([(.09, 0), (.10, .14), (.08, .13), (0, .10)], 10, P('glass'), smooth=40).gloss(1)).move(-.92, .06, 1.90)
    mel = extrude([(math.cos(a) * .30, math.sin(a) * .30) for a in np.linspace(math.pi, TAU, 13)], .12, P('leaf_d'), b=0) + extrude([(math.cos(a) * .265, math.sin(a) * .265) for a in np.linspace(math.pi, TAU, 13)], .128, P('white'), b=0) + extrude([(math.cos(a) * .245, math.sin(a) * .245) for a in np.linspace(math.pi, TAU, 13)], .134, P('red'), b=0)
    mel += join([ball(.018, P('ink'), 5, 3, sy=1.5).move(math.cos(a) * r, math.sin(a) * r, s * .066) for a, r in ((3.5, .16), (4.1, .10), (4.7, .17), (5.3, .10), (5.9, .16)) for s in (-1, 1)])
    t += (mel.rz(-24).move(0, .30, 0) + cyl(.32, .03, P('teal'), 16, b=.01).gloss(.5)).ry(28).move(1.20, .06, 1.78)
    D['summer_3'] = t
    return D


def pumpkin(R, H, color='orange', ribs=10, seed=0, stem=False, leaves=True):
    c = P(color)
    f = lambda a, y: 1 + .055 * abs(math.cos(a * ribs / 2)) - .05
    g = lathe([(R * .30, .0), (R * .74, H * .05), (R * .97, H * .28), (R, H * .50), (R * .92, H * .74), (R * .64, H * .94), (R * .28, H * .99), (0, H * .93)], ribs * 4, c, smooth=75, wob=f)
    g = g.paint(lambda p, n, q: q * (.86 + .22 * np.abs(np.cos(np.arctan2(p[:, 0:1], p[:, 2:3]) * ribs / 2)))).gloss(.35)
    if stem:
        g += tube(spline([(0, H * .90, 0), (.02, H * 1.06, .02), (R * .16, H * 1.20, .06), (R * .26, H * 1.24, .02)], 3), [R * .13, R * .115, R * .10, R * .09, R * .085, R * .08, R * .078, R * .076, R * .08, R * .085], 7, P('leaf_d'), round_caps=False)
    if stem and leaves:
        g += tube(spline([(R * .05, H * 1.0, .05), (R * .5, H * 1.06, R * .2), (R * .66, H * 1.16, R * .1), (R * .58, H * 1.24, R * .2), (R * .74, H * 1.26, R * .3)], 3), .016, 4, P('leaf'))
        g += leaf(R * .80, R * .62, P('leaf'), n=4, bend=.7, tip=.7).rx(-4).ry(200).move(0, H * .98, 0) + leaf(R * .62, R * .5, P('leaf_d'), n=4, bend=.8, tip=.7).rx(-6).ry(95).move(0, H * .98, 0)
    return g


def carve(R, H, shapes, turn=0.0, ribs=10):
    """Lays glowing cut-outs on the belly of a pumpkin: shapes are polygons in units of its radius."""
    out = []
    prof_y = np.array([0, .05, .28, .50, .74, .94, .99]) * H
    prof_r = np.array([.30, .74, .97, 1.0, .92, .64, .28]) * R
    for poly, y0, gl in shapes:
        pts = np.array(poly, float) * R
        if np.sum(pts[:, 0] * np.roll(pts[:, 1], -1) - np.roll(pts[:, 0], -1) * pts[:, 1]) < 0:
            pts = pts[::-1]
        c = pts.mean(0)
        for grow, off, col, g in ((.032 * R + .012, .008 + R * .020, dark(P('orange'), .48), None), (0.0, .014 + R * .026, P('warm'), gl)):
            d = pts - c
            q = pts + d / (np.linalg.norm(d, axis=1, keepdims=True) + 1e-6) * grow
            tris = tessellate_polygon([[Vector((x, y, 0)) for x, y in q]])
            tris = [t if np.cross(q[t[1]] - q[t[0]], q[t[2]] - q[t[0]]) > 0 else t[::-1] for t in tris]
            m = quads([(x, y, 0) for x, y in q], tris, col).subdiv(R * .20)
            x, y = m.P[..., 0], m.P[..., 1] + H * y0
            a = x / R * 1.02
            r = np.interp(y, prof_y, prof_r) * (.95 + .055 * np.abs(np.cos((a + math.radians(turn)) * ribs / 2))) + off
            m.P = np.stack([np.sin(a) * r, y, np.cos(a) * r], -1)
            m.N = np.stack([np.sin(a), (y / H - .5) * .9, np.cos(a)], -1)
            m.N /= np.linalg.norm(m.N, axis=-1, keepdims=True)
            out.append(m.glow(g) if g else m)
    return join(out).ry(turn)


def _face(look, k):
    tri = lambda x, y, s: [(x - s, y - s * .8), (x + s, y - s * .8), (x, y + s)]
    oval = lambda x, y, a, b, n=10: [(x + math.cos(t) * a, y + math.sin(t) * b) for t in np.linspace(0, TAU, n + 1)[:-1]]
    if look == 'a':                    # broad smiles
        mouth = [(-.52, .06), (-.26, -.06), (-.18, .02), (-.08, -.10), (.08, -.10), (.18, .02), (.26, -.06), (.52, .06), (.34, -.22), (.0, -.32), (-.34, -.22)]
        return [(tri(-.30, .22, .15), .54, .04), (tri(.30, .22, .15), .54, .05), (tri(0, .06, .07), .52, .06), (mouth, .50, .05)]
    if look == 'b':                    # astonished
        s = 1 + .15 * (k % 2)
        return [(oval(-.28, .20, .13 * s, .19), .54, .04), (oval(.28, .20, .13, .19 * s), .54, .05), (oval(0, -.20, .15, .19 * s, 12), .50, .06)]
    # a hamster: round eyes, a small nose, two teeth and whiskers
    w = [([(s * .34, y0), (s * .70, y1), (s * .70, y1 - .035), (s * .34, y0 - .045)][::s], .50, .06) for s in (-1, 1) for y0, y1 in ((-.02, .05), (-.10, -.10))]
    return [(oval(-.28, .20, .14, .16), .54, .04), (oval(.28, .20, .14, .16), .54, .05), ([(-.09, .06), (0, -.02), (.09, .06)], .50, .06), ([(-.24, -.10), (-.10, -.20), (0, -.12), (.10, -.20), (.24, -.10), (.12, -.30), (-.12, -.30)], .50, .05), ([(-.085, -.32), (-.012, -.32), (-.012, -.46), (-.085, -.46)][::-1], .52, .06), ([(.012, -.32), (.085, -.32), (.085, -.46), (.012, -.46)][::-1], .52, .06)] + w


TOWER = ((.98, 1.36, .10, 26), (.70, .98, 1.40, 48), (.46, .66, 2.32, 18))   # radius, height, foot, turn


def pumpkins():
    D = {}
    g = lathe([(1.28, 0), (1.20, .09), (.7, .14), (0, .16)], 24, P('straw'), smooth=60, wob=lambda a, y: 1 + .05 * math.sin(a * 7)).move(0, REC - .01, 0)
    rnd = random.Random(8)
    for k in range(34):
        a, r = rnd.uniform(0, TAU), rnd.uniform(.95, 1.30)
        g += tube([(0, 0, -.16), (0, .02, .16)], .012, 3, P(('straw', 'mustard', 'wood_l')[k % 3]), round_caps=False).rx(rnd.uniform(-16, 8)).ry(rnd.uniform(0, 360)).move(math.sin(a) * r, .17, math.cos(a) * r)
    for k, (R, H, y, turn) in enumerate(TOWER):
        g += pumpkin(R, H, ('orange', '#e8743a', 'mustard')[k], 11 - k, k, k == 2, False).move(0, y + REC, 0)
    g += join([kite(.34, .26, ('#d8602f', '#efc04a', '#b9502c')[k % 3], .25).rx(-8).ry(k * 71).move(math.sin(k * 1.3) * 1.12, .20, math.cos(k * 1.3) * 1.12) for k in range(7)])
    D['autumn_1'] = g
    for s in 'abc':
        f = join([carve(R, H, _face(s, k), turn, 11 - k).move(0, y + REC, 0) for k, (R, H, y, turn) in enumerate(TOWER)])
        if s == 'a':                   # hats of friends: a cap, a straw hat, a crown of leaves
            f += (acorn_cap(.42, .34, '#8d6238', 4, 12, 2) + tube([(0, .30, 0), (.03, .46, .01)], .035, 5, P('wood_d'))).rz(-9).move(-.02, 2.84 + REC, .0)
        elif s == 'b':                 # a paper hat
            f += lathe([(.36, 0), (.02, .70)], 14, P('plum'), smooth=40).rz(-8).move(-.02, 2.86 + REC, .02) + torus(.35, .040, P('mustard'), 16, 5).rx(90).rz(-8).move(-.02, 2.88 + REC, .02) + ball(.07, P('mustard'), 7, 5).move(.08, 3.58 + REC, .02)
        else:                          # ears for all three
            f += join([leaf(.42, .32, P(c), n=4, bend=.7, tip=.7).rx(-4).ry(a).move(0, 2.95 + REC, 0) for c, a in (('leaf', 205), ('leaf_d', 95), ('leaf', -40))])
            for k, (R, H, y, turn) in enumerate(TOWER):
                f += join([(ball(R * .27, P(('#e07030', '#e8743a', '#e9a02c')[k]), 10, 7, sz=.55) + ball(R * .17, P('pink'), 9, 6, sz=.4).move(0, -.01, R * .10)).move(m * R * .62, H * (1.0 if k == 2 else .90), R * .22) for m in (-1, 1)]).ry(turn).move(0, y + REC, 0)
        D['autumn_2' + s] = f
    t = strings(REC + 3.02, ('orange', 'warm', 'red', 'warm'), .16, .34)
    for x, z, r, a in ((1.22, 1.76, .24, 30), (-1.24, 1.76, .20, 60), (1.76, 1.16, .17, 50)):
        t += (pumpkin(r, r * 1.45, 'orange', 9, 1, True) + carve(r, r * 1.45, _face('a', 0), 0)).ry(a).move(x, .04, z)
    corn = lambda h, q: tube(spline([(0, 0, 0), (.02, h * .5, 0), (.08, h, .02)], 3), .026, 5, '#c9b05a', round_caps=False) + join([leaf(.55, .13, mix(P('straw'), P('leaf'), .25 * (k % 3)), n=4, bend=1.1, tip=.8).rx(-46).ry(q + 130 * k).move(.02, h * (.28 + .20 * k), 0) for k in range(4)]) + (ball(.07, P('mustard'), 8, 6, sy=2.0) + kite(.24, .12, 'leaf', .2).rx(-80).move(0, -.12, .04)).rz(-18).move(.09, h * .62, .06)
    t += join([corn(1.25 + .15 * (k % 2), k * 80).rz(-5 + 5 * k).move(-1.34 - .12 * k, 0, -1.62 + .22 * k) for k in range(3)])
    ap = crate(.38, .24, 'red', 'balls', 4)
    t += ap.ry(18).move(-1.52, .02, 1.02)
    D['autumn_3'] = t
    return D


TURN = 13.0                            # degrees between one skirt and the next


def _fir(h, r, tiers, seg=11):
    """Skirts of needles, each hanging over the next one."""
    g = tube([(0, 0, 0), (0, h * .9, 0)], h * .035, 7, P('bark'), round_caps=False)
    for k in range(tiers):
        u = k / tiers
        y = h * (.10 + .80 * u)
        R = r * (1 - u) ** .86 + r * .10
        d = h * .30 * (1 - .45 * u)
        c = mix('#2f7d45', '#4f9a45', u)
        w = lambda a, yy, d=d: 1 + .26 * abs(math.cos(a * seg / 2)) ** 1.6 * max(0.0, 1 - yy / (d * .8)) - .12
        g += lathe([(R * .20, d * .16), (R * .86, .0), (R, .02), (R * .80, d * .26), (R * .42, d * .66), (R * .10, d)], seg * 2, c, cols=[dark(c, .34), dark(c, .20), light(c, .12), light(c, .03), c], smooth=50, wob=w).ry(k * TURN).move(0, y, 0)
    return g


def _on_fir(h, r, tiers):
    """Places on the tips of the skirts: (x, y, z, angle, tier)."""
    out = []
    for k in range(tiers):
        u = k / tiers
        R = r * (1 - u) ** .86 + r * .10
        n = max(3, int(round(9 * (1 - u))))
        for i in range(n):
            a = TAU * (i + .5 * (k % 2)) / n + k * .3
            out.append((math.sin(a) * R * .97, h * (.10 + .80 * u) + .01, math.cos(a) * R * .97, a, k))
    return out


FIR = (4.0, 1.18, 7)


def snowflake(r, color='white'):
    return join([(box(r * .13, r, r * .10, P(color), b=0) + box(r * .10, r * .34, r * .10, P(color), b=0).rz(50).move(0, r * .62, 0) + box(r * .10, r * .34, r * .10, P(color), b=0).rz(-50).move(0, r * .62, 0)).rz(k * 60) for k in range(6)])


def ginger(s=1.0):
    """A gingerbread hamster."""
    c = '#b9743c'
    g = extrude(circle_poly(.13, 14), .035, c, b=.008) + extrude(circle_poly(.095, 12), .035, c, b=.008).move(0, .185, 0)
    g += join([extrude(circle_poly(.038, 8), .034, c, b=0).move(m * .068, .268, 0) + extrude(circle_poly(.044, 8), .034, c, b=0).move(m * .12, .04, 0) + extrude(circle_poly(.044, 8), .034, c, b=0).move(m * .07, -.125, 0) for m in (-1, 1)])
    g += join([ball(.013, P('white'), 5, 3).move(m * .036, .205, .020) for m in (-1, 1)]) + tube(spline([(-.03, .165, .02), (0, .150, .022), (.03, .165, .02)], 2), .007, 3, P('white')) + join([ball(.016, P(q), 5, 3).move(0, y, .020) for q, y in (('red', .05), ('leaf', -.02))])
    return g.scale(s)


def yule():
    D = {}
    h, r, n = FIR
    tree = lathe([(.54, 0), (.56, .05), (.50, .09), (.45, .40), (.42, .56), (.38, .56), (.36, .44), (0, .44)], 20, P('tin'), cols=[P('tin'), light(P('tin'), .2), P('tin'), dark(P('tin'), .06), light(P('tin'), .1), P('tin_d'), P('soil')], smooth=45).gloss(.95)
    tree += join([ball(.022, dark(P('tin'), .35), 4, 2).move(math.sin(k * .628 + .31 * (j % 2)) * (.485 - .012 * j), .18 + .09 * j, math.cos(k * .628 + .31 * (j % 2)) * (.485 - .012 * j)) for j in range(3) for k in range(10)])
    tree += torus(.51, .035, P('red'), 20, 5).rx(90).move(0, .10, 0) + (join([torus(.10, .028, P('red'), 10, 4).scale(1, .7, 1).rz(m * 30).move(m * .09, .02, 0) for m in (-1, 1)]) + ball(.04, P('red'), 6, 4)).move(math.sin(.7) * .54, .12, math.cos(.7) * .54).ry(0)
    tree += _fir(h, r, n).move(0, .40, 0)
    D['winter_1'] = tree.move(0, REC, 0)
    spots = _on_fir(h, r, n)
    y0 = .40 + REC
    for s in 'abc':
        g = []
        for k, (x, y, z, a, t) in enumerate(spots):
            q = math.degrees(a)
            if s == 'a':
                kind = (k * 5 + t) % 3
                if kind == 0:
                    o = ball(.105, P('red'), 9, 7).gloss(1).move(0, -.10, 0) + cyl(.028, .03, P('gold'), 6, b=0).move(0, -.01, 0)
                elif kind == 1:
                    o = (cyl(.115, .03, P('mustard'), 12, b=.008).gloss(.6) + join([cyl(.014, .008, dark(P('mustard'), .55), 5, b=0).move(x, .028, z) for x in (-.032, .032) for z in (-.032, .032)])).rx(90).move(0, -.10, .02)
                else:
                    o = ball(.075, P('gold'), 8, 6, sy=1.35).gloss(1).move(0, -.12, 0) + lathe([(.075, -.01), (.092, .0), (.080, .045), (.030, .075), (0, .075)], 9, '#8d6238', smooth=30).move(0, -.09, 0)
            elif s == 'b':
                kind = (k * 5 + t) % 3
                o = ball(.105, '#8fc4e8', 9, 7).gloss(1).move(0, -.10, 0) if kind == 0 else (snowflake(.12).move(0, -.12, .02) if kind == 1 else lathe([(0, -.26), (.035, -.10), (.026, -.02), (0, 0)], 6, P('white'), smooth=50).gloss(1))
            else:
                kind = (k * 5 + t) % 4
                o = ginger(.62).move(0, -.18, .01) if kind == 0 else (cane(.26, .020).move(-.03, -.20, .01) if kind == 1 else (ball(.09, P('pink'), 9, 6).gloss(.8).move(0, -.09, 0) if kind == 2 else (ball(.075, P('mint'), 8, 5, sy=.8) + lathe([(.03, 0), (.085, .06)], 7, P('mint'), smooth=20).rz(90).move(-.06, 0, 0) + lathe([(.03, 0), (.085, .06)], 7, P('mint'), smooth=20).rz(-90).move(.06, 0, 0)).move(0, -.09, 0)))
            g.append(o.ry(q).move(x * 1.03, y + y0 - .01, z * 1.03))
        # a chain winding down: thread and beads, silver thread or popcorn
        # it hangs in bows from every second skirt
        for k in (0, 2, 4):
            u = k / n
            R = (r * (1 - u) ** .86 + r * .10) * .93
            chain = []
            for a in np.linspace(0, TAU, 67)[:-1]:
                c = abs(math.cos(a * 5.5))         # from tip to tip of the skirt
                q = a + math.radians(k * TURN)
                rr = R * (.965 + .27 * c)
                chain.append((math.sin(q) * rr, y0 + h * (.10 + .80 * u) + .05 - .17 * (1 - c), math.cos(q) * rr))
            g.append(tube(chain, .020 if s != 'c' else .015, 4, P({'a': 'gold', 'b': 'white', 'c': 'red'}[s]), closed=True).gloss(.6))
            if s == 'c':
                g += [ball(.036, P('white'), 5, 4).move(*q) for q in chain[1::4]]
        D['winter_2' + s] = join(g)
    top = y0 + h * .98
    t = (star(.34, .10, 'gold', .02).glow(.03) + star(.20, .14, 'warm', .02).glow(.03) + ball(.05, P('gold'), 6, 4).move(0, -.24, 0)).ry(45).move(0, top + .20, 0)
    for k in range(46):
        u = (k + .5) / 46 * .92
        a = u * TAU * 5.3 + 1.2
        R = (r * (1 - u) ** .86 + r * .10) * .93
        t += ball(.042, P(('warm', 'red', 'mint', 'sky', 'mustard')[k % 5]), 6, 4, sy=1.25).glow(.04 + .17 * (k % 5)).move(math.sin(a) * R, y0 + h * (.12 + .80 * u) + .10, math.cos(a) * R)
    t += strings(top + .02, ('warm', 'red', 'mint', 'sky'), .05, .40, 8)
    for x, z, w, hh, p, b, a in ((.86, .62, .36, .28, 'teal', 'mustard', 20), (.50, .96, .28, .20, 'red', 'white', -14), (-.72, .74, .32, .34, 'mustard', 'red', 38), (.98, -.10, .24, .22, 'rose', 'white', 60), (-.20, 1.02, .22, .16, 'sky', 'navy', 10)):
        t += gift(w, hh, w, p, b, a).move(x, REC, z)
    sled = join([tube(spline([(m * .20, .05, -.40), (m * .20, .04, .20), (m * .20, .12, .44), (m * .20, .26, .42)], 4), .024, 5, P('red')) + matchstick(.14, .020, burnt=True).move(m * .20, .04, -.22) + matchstick(.14, .020, burnt=True).move(m * .20, .04, .14) for m in (-1, 1)]) + join([popsicle(.74, .12, .026, c).ry(90).move(x, .18, -.04) for c, x in (('wood_l', -.14), ('wood', 0), ('wood_l', .14))]) + gift(.28, .22, .30, 'leaf', 'red', 8).move(0, .20, -.14)
    t += sled.ry(-38).move(1.26, .05, 1.74)
    mug = lathe([(.15, 0), (.17, .04), (.17, .30), (.15, .30), (.14, .24), (0, .24)], 14, P('red'), cols=[P('red'), P('red'), P('white'), P('white'), '#6b4030'], smooth=40).gloss(.7) + torus(.09, .026, P('red'), 10, 5).move(.20, .16, 0) + join([box(.055, .04, .055, P('white'), b=.01).ry(q).move(x, .24, z) for x, z, q in ((-.04, .03, 10), (.05, -.03, 50), (.0, .07, 80))]) + puffs(0, .30, 0, 3, .05, '#fff8ec', .7)
    t += mug.move(-1.22, .05, 1.78)
    D['winter_3'] = t
    return D


def porches():
    """What neighbours put beside their doors, small enough for a whole street of them."""
    D = {}
    pot = lathe([(.10, 0), (.13, .15), (.145, .15), (.145, .19), (.11, .19), (0, .16)], 8, P('teal'), smooth=35)
    tulip = lambda c, h, lean: tube([(0, 0, 0), (lean, h, 0)], .013, 3, P('leaf_d'), round_caps=False) + lathe([(0, 0), (.045, .03), (.052, .08), (.036, .13)], 6, P(c), smooth=50).move(lean, h - .01, 0)
    D['porch_spring'] = pot + join([(tulip(c, h, .05) + kite(h * .8, .08, 'leaf', .4).rx(-58).ry(60)).ry(k * 120).move(math.sin(k * 2.1) * .045, .15, math.cos(k * 2.1) * .045) for k, (c, h) in enumerate((('red', .30), ('mustard', .24), ('pink', .27)))]) + join([(ball(r_, P(c), 8, 7, sy=1.3).paint(lambda p, n, q: np.where(np.abs(p[:, 1:2]) < .024, hx(P('white')), q)).gloss(.5)).rz(z).move(x, r_ * 1.15, y) for r_, c, z, x, y in ((.065, 'rose', 0, .20, .07), (.055, 'sky', 70, .27, -.03))])
    fl = lathe([(0, -.02), (.075, 0), (.06, .03), (0, .03)], 9, '#6b4a2f', smooth=60) + join([kite(.10, .055, 'mustard', .2).rx(-14).move(0, 0, .055).ry(k * 36) for k in range(10)])
    D['porch_summer'] = cap_bottle(.15, .10, 'teal') + tube([(0, .05, 0), (.03, .30, 0), (.0, .52, .02)], .016, 5, P('leaf_d'), round_caps=False) + fl.rx(66).ry(25).move(.0, .54, .03) + kite(.20, .14, 'leaf', .4).rx(-22).ry(80).move(.02, .24, 0) + kite(.18, .13, 'leaf_l', .4).rx(-22).ry(-90).move(.02, .34, 0) + join([bloom(.045, ('white', 'red', 'blue')[k % 3]).move(math.sin(k * 2.1) * .09, .10, math.cos(k * 2.1) * .09) for k in range(3)])
    r = .175
    D['porch_autumn'] = pumpkin(r, r * 1.45, 'orange', 7, 2) + tube([(0, r * 1.36, 0), (.03, r * 1.75, .01)], .022, 5, P('leaf_d'), round_caps=False) + carve(r, r * 1.45, _face('a', 0)[:4], 0) + kite(.17, .13, '#d8602f', .3).ry(110).move(.16, .01, .08) + kite(.14, .11, '#efc04a', .3).ry(-60).move(-.17, .01, .06)
    fir = lathe([(.10, 0), (.13, .12), (.10, .12), (0, .10)], 9, P('red'), smooth=35) + join([lathe([(.02, .03), (.16 - .042 * k, 0), (.10 - .025 * k, .06), (.02, .17)], 9, mix(P('leaf_d'), '#2f6b4c', .4 - .15 * k), smooth=50, wob=lambda a, y: 1 + .10 * math.cos(a * 4.5 * 2) * (y < .03)).move(0, .14 + .105 * k, 0) for k in range(3)])
    fir += star(.06, .02, 'gold', 0).glow(.03).move(0, .56, 0) + join([ball(.021, P(('warm', 'red', 'sky')[k % 3]), 5, 3).glow(.05 + .2 * (k % 4)).move(math.sin(k * 2.2) * (.145 - .013 * k), .17 + .045 * k, math.cos(k * 2.2) * (.145 - .013 * k)) for k in range(8)])
    D['porch_winter'] = fir
    # a painted pebble for every feast that was held
    D['stone'] = ball(.075, '#ffffff', 9, 6, sy=.62).gloss(.6).move(0, .03, 0)
    return D


@model('feasts', 'feasts', dist=1.2)
def feasts():
    D = {}
    for part in (maypole, wianki, pumpkins, yule, porches):
        D.update(part())
    return D


# --- twelve decorations, three for each season --------------------------------------------------------------------

def seasonal():
    D = {}
    # spring: painted eggs, pussy willow, chimes of teaspoons
    g = basket(.40, .34) + join([egg(r, c, pt, k).rz(z).ry(k * 70).move(x, .16, y) for k, (r, c, pt, x, y, z) in enumerate(((.15, 'red', ('white', 'mustard'), -.15, .10, 12), (.16, 'teal', ('white', 'mustard'), .15, .08, -10), (.145, 'mustard', ('red', 'white'), .0, -.17, 4), (.13, 'lav', ('white', 'rose'), .01, .18, -4)))])
    g += join([kite(.22, .13, ('leaf', 'leaf_l')[k % 2], .3).rx(-14).ry(k * 47).move(math.sin(k * .82) * .33, .33, math.cos(k * .82) * .33) for k in range(8)])
    D['eggs'] = g + egg(.115, 'pink', ('red', 'white'), 2).rz(82).ry(30).move(.42, .11, .30) + greens(4, [(-.42, .24, 'f')])
    g = lathe([(.17, 0), (.20, .04), (.20, .30), (.14, .44), (.075, .52), (.075, .60), (.095, .62), (.06, .60), (0, .4)], 16, P('glass'), smooth=55).gloss(1) + torus(.19, .022, P('rose'), 16, 4).rx(90).move(0, .30, 0)
    rnd = random.Random(5)
    for k in range(6):
        a, le = k * TAU / 6 + .3, 1.02 + .12 * (k % 3)
        tip = np.array([math.sin(a) * .40, le + .22, math.cos(a) * .40])
        pts = spline([(0, .30, 0), (math.sin(a) * .06, .66, math.cos(a) * .06), (math.sin(a) * .24, le - .08, math.cos(a) * .24), tuple(tip)], 4)
        g += tube(pts, .016, 5, P('wood_d'), round_caps=False)
        for j in range(4, len(pts)):
            q = pts[j]
            b = a + (1.4 if j % 2 else -1.4)
            g += ball(.044, '#efe9e4', 5, 4, sy=1.45).rz(-20 * math.sin(b)).move(q[0] + math.sin(b) * .035, q[1] + .04, q[2] + math.cos(b) * .035) + ball(.022, P('bark'), 4, 2).move(q[0] + math.sin(b) * .022, q[1], q[2] + math.cos(b) * .022)
    D['catkins'] = g.sway(.4, 1.3, .35) + (join([torus(.08, .022, P('rose'), 9, 4).scale(1, .7, 1).rz(m * 30).move(m * .07, 0, 0) for m in (-1, 1)]) + ball(.03, P('rose'), 5, 4)).move(0, .32, .21) + greens(6, [(.26, .14, 't')])
    g = matchstick(1.62, .045, head='red').move(-.34, 0, 0) + tube(spline([(-.34, 1.50, 0), (-.10, 1.66, 0), (.22, 1.60, 0), (.40, 1.50, 0)], 4), .030, 6, P('wood_d')) + greens(7, [(-.24, .12, 't'), (-.46, -.08, 'f')])
    for k, (x, y, l) in enumerate(((-.12, 1.63, .52), (.08, 1.63, .66), (.27, 1.57, .46), (.40, 1.49, .58))):
        sp = tube([(0, 0, 0), (0, -.16, 0)], .006, 3, P('white')) + tube([(0, -.16, 0), (0, -.16 - l * .62, 0)], .017, 5, P(('tin', 'brass')[k % 2]), flat=.55) + ball(.075, P(('tin', 'brass')[k % 2]), 10, 6, sy=1.35, sz=.35).move(0, -.20 - l * .70, 0) + ball(.024, P(('red', 'teal', 'mustard', 'rose')[k]), 5, 4).move(0, -.16, 0)
        g += sp.gloss(1).ry(-20 + 30 * k).move(x, y, 0).anim(ROCK_Z, (x, y, 0), .13 + .03 * (k % 2), .17 * k)
    D['chimes'] = g
    # summer: lemonade in half a lemon, a deck chair, a sardine tin to swim in
    c = P('mustard')
    g = lathe([(.10, .0), (.34, .06), (.50, .26), (.54, .50), (.50, .50), (.47, .47), (0, .46)], 22, c, cols=[dark(c, .08), c, light(c, .05), P('white'), '#f8e48a', '#fbeb9c'], smooth=60).gloss(.4)
    g += join([kite(.40, .17, '#f3d050', .0).move(0, .478, .05).ry(k * 45) for k in range(8)]) + ball(.05, P('white'), 7, 4, sy=.4).move(0, .48, 0)
    g += tube([(.12, .46, -.12), (.24, 1.02, -.26)], .034, 7, P('white'), cols=[P('red'), P('white')]).gloss(.5) + join([torus(.036, .010, P('red'), 8, 3).rx(90).rz(-10).move(.12 + .12 * t, .46 + .56 * t, -.12 - .14 * t) for t in (.25, .5, .75)])
    g += umbrella(.46, 1.10, ('red', 'cream'), 8, 6).move(-.20, .10, -.10) + join([(lathe([(.055, 0), (.075, .13), (.06, .13), (0, .10)], 9, P('glass'), cols=[P('glass'), P('white'), '#f8e48a'], smooth=40).gloss(1)).move(x, 0, z) for x, z in ((.44, .40), (.24, .56))])
    g += (box(.34, .20, .024, P('wood_l'), b=.006).move(0, .10, 0) + matchstick(.16, .018, burnt=True).move(0, 0, 0) + disc(.055, .008, 'mustard', 10, 0).move(-.07, .20, .012) + kite(.09, .06, 'leaf', .1).rx(-80).move(.0, .17, .018) + box(.09, .018, .006, P('ink'), b=0).move(.09, .20, .014)).ry(16).move(-.30, 0, .50)
    D['lemonade'] = g
    ln = join([popsicle(.92, .12, .028, c).ry(90).move(x, .22, .10) for c, x in (('wood_l', -.17), ('teal', -.057), ('wood_l', .057), ('teal', .17))]) + join([popsicle(.58, .12, .028, c).ry(90).rx(-60).move(x, .46, -.46) for c, x in (('wood_l', -.17), ('teal', -.057), ('wood_l', .057), ('teal', .17))]) + join([matchstick(.24, .030, burnt=True).move(x, 0, z) for x in (-.19, .19) for z in (-.26, .46)])
    ln += box(.30, .09, .18, P('white'), b=.035).rx(-58).move(0, .60, -.52) + (lathe([(.05, 0), (.065, .11), (.05, .11), (0, .08)], 9, P('glass'), cols=[P('glass'), P('white'), P('red')], smooth=40).gloss(1) + tube([(.0, .06, 0), (.05, .19, 0)], .008, 4, P('mustard'))).move(.40, .0, .26) + umbrella(.56, 1.28, ('teal', 'cream'), 8).move(.38, 0, -.34) + (box(.20, .014, .15, P('red'), b=0) + box(.18, .018, .13, P('white'), b=0).move(0, .002, 0)).ry(24).move(.0, .24, .30)
    D['lounger'] = ln
    sh = round_rect(1.72, 1.30, .34, 6)
    ring = lambda k, y, c: join([tube([(x * k, y, z * k) for x, z in sh], .042, 6, c, closed=True)])
    tin = extrude(sh, .34, P('tin'), b=.03).rx(-90).move(0, .17, 0).gloss(.95)
    tin += ring(1.0, .35, light(P('tin'), .18)).gloss(1) + ring(1.0, .06, P('tin_d')).gloss(1) + extrude([(x * .93, z * .92) for x, z in sh], .02, '#8fd3e0', b=0).rx(-90).move(0, .345, 0).gloss(1)
    tin += extrude([(x * 1.012, z * 1.012) for x, z in sh], .15, P('red'), b=0).rx(-90).move(0, .20, 0) + join([(ball(.10, P('cream'), 9, 5, sx=1.7, sz=.12) + extrude([(-.16, 0), (-.26, .07), (-.26, -.07)], .012, P('cream'), b=0) + ball(.014, P('ink'), 4, 3).move(.10, .02, .014)).move(x, .20, .668) for x in (-.42, .02, .46)])
    lid = tube([(-.86, .37, z) for z in (-.52, .52)], .10, 9, light(P('tin'), .12)).gloss(1) + torus(.075, .024, P('brass'), 10, 5).ry(90).move(-.90, .50, 0)
    sw = torus(.17, .062, P('red'), 18, 7).paint(lambda p, n, q: np.where(np.cos(np.arctan2(p[:, 1:2], p[:, 0:1]) * 4) > 0, hx(P('white')), q)).rx(90).gloss(.8).move(.34, .39, .18)
    dk = (ball(.09, P('mustard'), 9, 6, sy=.75, sz=1.25) + ball(.058, P('mustard'), 8, 6).move(0, .10, .08) + ball(.022, P('orange'), 5, 3, sz=1.5, sy=.5).move(0, .095, .145)).ry(-40).move(-.36, .40, -.22)
    ld = join([tube([(m * .10, .02, .20), (m * .10, .48, .06), (m * .10, .50, -.06)], .018, 5, P('wood_l')) for m in (-1, 1)]) + join([popsicle(.22, .05, .02, 'wood_l').move(0, y, z) for y, z in ((.14, .165), (.28, .12), (.42, .08))])
    D['tinpool'] = tin + lid + (sw + dk).anim(BOB, amp=.018) + ld.ry(90).move(.86, 0, .10) + join([torus(q, .008, '#d6f3f6', 18, 3).scale(1.25, 1, 1).rx(90).move(.02, .36, .02) for q in (.22, .42)])
    # autumn: a lantern pumpkin, a haystack, the harvest wreath
    D['jacko'] = pumpkin(.40, .60, 'orange', 10, 1, True).ry(8) + carve(.40, .60, _face('a', 0), 16) + pumpkin(.19, .28, 'mustard', 8, 2, True).ry(50).move(.44, 0, .22) + (pumpkin(.15, .22, 'white', 8, 3) + tube([(0, .20, 0), (.02, .27, 0)], .02, 5, P('leaf_d'))).move(-.42, 0, .26) + join([kite(.20, .15, ('#d8602f', '#efc04a', '#b9502c')[k], .3).ry(k * 130 + 20).move(math.sin(k * 2 + .8) * .46, .01, math.cos(k * 2 + .8) * .46) for k in range(3)])
    hs = lathe([(.44, 0), (.48, .14), (.43, .44), (.28, .76), (.10, .98), (0, 1.02)], 18, P('straw'), cols=[dark(P('straw'), .16), P('straw'), dark(P('straw'), .06), light(P('straw'), .08), P('straw')], smooth=45, wob=lambda a, y: 1 + .05 * math.sin(a * 5 + y * 9))
    rnd = random.Random(2)
    for k in range(46):
        a, t = rnd.uniform(0, TAU), rnd.random() ** 1.3
        R = np.interp(t, [0, .15, .45, .75, 1], [.47, .49, .43, .27, .06])
        hs += kite(.26, .035, ('straw', 'mustard', 'wood_l')[k % 3], .1).rx(rnd.uniform(56, 88)).ry(math.degrees(a) + rnd.uniform(-14, 14)).move(math.sin(a) * R, t * 1.0 + .10, math.cos(a) * R)
    fk = tube([(0, 0, 0), (0, .74, 0)], [.020, .030], 6, P('tin')).gloss(1) + box(.15, .10, .024, P('tin'), b=.01, base=False).move(0, -.04, 0).gloss(1) + join([box(.022, .20, .020, P('tin'), b=0, base=False).move(x, -.17, 0).gloss(1) for x in (-.06, -.02, .02, .06)])
    D['haystack'] = hs + fk.rx(28).rz(-24).move(.24, .62, .28) + tube([(0, .96, 0), (.02, 1.20, 0)], .020, 5, P('wood_d')) + (torus(.05, .014, P('red'), 8, 3) + torus(.05, .014, P('red'), 8, 3).move(.09, 0, 0)).move(-.04, 1.08, .02) + greens(8, [(.44, .26, 'f'), (-.46, .16, 't')])
    wr = torus(.34, .085, P('straw'), 22, 6)
    for k in range(26):
        a = TAU * k / 26
        wr += kite(.22, .065, ('straw', 'mustard', 'wood_l', 'leaf')[k % 4], .3).rx(-90).rz(-math.degrees(a) - 60 + 24 * (k % 3)).move(math.sin(a) * .34, math.cos(a) * .34, .06 + .02 * (k % 2))
    wr += join([ball(.048, P(c), 7, 5).gloss(.7).move(math.sin(a) * .35, math.cos(a) * .35, .10) for a, c in ((.5, 'red'), (.75, 'red'), (2.3, 'berry'), (3.6, 'red'), (3.85, 'red'), (5.2, 'berry'))]) + join([bloom(.085, c, 'mustard').rx(90).move(math.sin(a) * .35, math.cos(a) * .35, .09) for a, c in ((1.5, 'blue'), (3.0, 'red'), (4.5, 'blue'), (6.1, 'red'))])
    wr += join([torus(.10, .030, P('red'), 10, 4).scale(1, .75, 1).rz(m * 28).move(m * .10, 0, 0) for m in (-1, 1)] + [box(.05, .26, .016, P('red'), b=0, base=False).rz(m * 18).move(m * .055, -.17, 0) for m in (-1, 1)]).move(0, -.36, .10)
    D['harvest'] = join([tube([(m * .36, 0, -.02), (m * .05, 1.42, -.02)], .030, 6, P('wood_l')) for m in (-1, 1)]) + tube([(0, 0, -.42), (0, 1.36, -.06)], .028, 6, P('wood')) + popsicle(.52, .06, .03, 'wood').move(0, .34, .0) + tube([(0, 1.30, .02), (0, 1.16, .06)], .012, 4, P('red')) + wr.rx(-5).move(0, .82, .06) + crate(.30, .18, 'red', 'balls', 3).ry(20).move(.40, 0, .28) + pumpkin(.13, .19, 'orange', 7, 2, True).move(-.36, 0, .30)
    # winter: a sleigh from a matchbox, a gingerbread house, a snow globe
    g = join([tube(spline([(m * .26, .06, -.52), (m * .26, .05, .30), (m * .26, .14, .56), (m * .26, .34, .56), (m * .26, .40, .46)], 4), .030, 6, P('brass')).gloss(1) + join([matchstick(.18, .024, burnt=True).move(m * .24, .05, z) for z in (-.30, .20)]) for m in (-1, 1)])
    g += box(.54, .05, .86, P('teal'), b=.012).move(0, .22, -.04) + join([box(.04, .22, .86, P('teal'), b=.012).move(m * .25, .24, -.04) for m in (-1, 1)]) + box(.54, .40, .04, P('teal'), b=.015).rx(-10).move(0, .24, -.46) + box(.54, .20, .04, P('teal'), b=.012).move(0, .24, .37) + join([box(.012, .12, .60, '#7a5140', b=0).move(m * .272, .29, -.04) for m in (-1, 1)])
    g += gift(.30, .30, .30, 'red', 'white', 12).move(-.06, .26, -.20) + gift(.22, .20, .24, 'mustard', 'teal', -18).move(.10, .26, .12) + gift(.16, .14, .16, 'white', 'red', 30).move(-.02, .56, -.18) + cane(.40, .026).rz(-14).move(.17, .28, -.24) + star(.11, .02, 'gold', 0).gloss(1).move(0, .56, -.505).ry(180)
    D['sleigh'] = g + tube(spline([(-.26, .30, .56), (-.10, .20, .80), (.10, .05, .90), (.30, .03, .84)], 4), .014, 4, P('red'))
    br = '#c07a3e'
    g = extrude([(-.42, 0), (.42, 0), (.42, .46), (0, .92), (-.42, .46)], .66, br, b=.012).move(0, .05, 0) + lathe([(.70, 0), (.72, .03), (.66, .05), (0, .05)], 22, P('white'), smooth=50, wob=lambda a, y: 1 + .04 * math.sin(a * 6))
    for m in (-1, 1):
        roof = box(.68, .06, .86, dark(br, .10), b=.012) + box(.70, .035, .90, P('white'), b=.015).move(0, .052, 0) + join([ball(.045, P(('red', 'mint', 'mustard', 'pink')[(k + (m > 0)) % 4]), 6, 4, sy=.6).gloss(.7).move(-.20 + .20 * (k % 3), .092, -.28 + .28 * (k // 3)) for k in range(9)])
        g += roof.rz(-m * 47.5).move(m * .235, .70, 0)
        g += join([lathe([(0, -.11), (.026, 0), (0, .02)], 5, P('white'), smooth=50).move(m * .485, .455, z) for z in np.linspace(-.38, .38, 6)])
    g += (extrude(arch_poly(.20, .30, 6), .03, dark(br, .35), b=0) + tube([(x, y, .02) for x, y in arch_poly(.23, .32, 6)], .014, 4, P('white'), closed=True) + ball(.018, P('gold'), 5, 3).move(.05, .14, .03)).move(0, .05, .335) + join([(disc(.075, .02, 'warm', 12, 0).glow(.05 + .2 * (m > 0)) + torus(.080, .015, P('white'), 12, 4)).move(m * .245, .36, .335) for m in (-1, 1)]) + (disc(.07, .02, 'warm', 12, 0).glow(.35) + torus(.075, .015, P('white'), 12, 4)).move(0, .62, .335)
    g += join([cane(.34, .024).ry(0 if m > 0 else 180).move(m * .40, .04, .46) for m in (-1, 1)]) + box(.13, .30, .13, dark(br, .06), b=.01).move(.20, .70, -.18) + box(.17, .05, .17, P('white'), b=.02).move(.20, .99, -.18) + puffs(.20, 1.06, -.18, 3, .07) + join([lathe([(.10 - .02 * j, 0), (.03, .12)], 8, P('leaf'), smooth=40).move(-.50, .05 + .08 * j, .28) for j in range(3)])
    D['ginger'] = g
    base = lathe([(.74, 0), (.78, .06), (.70, .18), (.72, .24), (.66, .30), (0, .30)], 28, P('red'), cols=[P('red'), P('red'), P('gold'), P('red'), P('white')], smooth=45).gloss(.7) + join([star(.055, .012, 'gold', 0).gloss(1).move(0, .10, .755).ry(k * 45) for k in range(8)])
    snow_ = lathe([(.60, .28), (.58, .36), (.30, .44), (0, .47)], 22, P('white'), smooth=60, wob=lambda a, y: 1 + .03 * math.sin(a * 4))
    hut = lathe([(.13, 0), (.15, .08), (.145, .20)], 12, '#dca765', smooth=50) + acorn_cap(.19, .15, '#8b5f3a', 3, 10, 3).move(0, .19, 0) + (extrude(arch_poly(.07, .12, 4), .02, P('red'), b=0)).move(0, .01, .140) + (disc(.022, .012, 'warm', 8, 0).glow(.1)).move(.075, .12, .128)
    town = hut.ry(24).move(-.16, .42, .10) + hut.c().scale(.78).ry(-30).move(.20, .42, -.06) + _fir(.62, .20, 4, 7).move(.10, .40, .24) + _fir(.80, .24, 4, 7).move(-.10, .40, -.26) + _fir(.46, .16, 3, 7).move(.36, .38, .16)
    fl = join([ball(.017, P('white'), 4, 3).move(math.sin(k * 2.4) * .43 * math.sqrt((k % 9 + 1) / 9), .52 + .085 * (k % 10), math.cos(k * 2.4) * .43 * math.sqrt((k % 9 + 1) / 9)) for k in range(40)]).anim(SPIN_Y, (0, 0, 0), .55)
    # glass: only a rim, two shines and the crown of the bowl; the rest stays open to the eye
    R = .70
    cy = .86
    sh1 = tube([(math.sin(a) * R * math.cos(e), cy + R * math.sin(e), math.cos(a) * R * math.cos(e)) for a, e in zip(np.linspace(1.25, 1.75, 9), np.linspace(-.35, .75, 9))], [.012, .022, .030, .034, .036, .034, .030, .020, .010], 6, '#ffffff', flat=.35).gloss(1)
    sh2 = tube([(math.sin(a) * R * math.cos(e), cy + R * math.sin(e), math.cos(a) * R * math.cos(e)) for a, e in zip(np.linspace(1.50, 1.72, 5), np.linspace(-.52, -.32, 5))], [.010, .018, .020, .016, .008], 5, '#ffffff', flat=.35).gloss(1)
    hoop = join([tube([(math.sin(q) * R * math.cos(e), cy + R * math.sin(e), math.cos(q) * R * math.cos(e)) for e in np.linspace(-.72, math.pi + .72, 34)], .010, 4, '#dff1f5', round_caps=False).gloss(1) for q in (.785, 2.356)]) + torus(R * .99, .010, '#dff1f5', 34, 4).rx(90).move(0, cy, 0).gloss(1)
    D['snowglobe'] = base + snow_ + town + fl + hoop + sh1 + sh2 + ball(.05, P('gold'), 7, 5).gloss(1).move(0, cy + R + .02, 0)
    return D
