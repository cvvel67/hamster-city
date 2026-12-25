"""Plants and ground cover at hamster scale: dandelions are trees, clover is a bush."""
from hc.kit import *
from hc.registry import model


def blade_tuft(n, h, w, color, spread, seed, droop=0.35):
    """Featherweight grass: 3 triangles per blade, drawn two-sided."""
    rnd = random.Random(seed)
    P3, C3 = [], []
    c = P(color)
    for i in range(n):
        a = 2 * math.pi * (i + rnd.uniform(-.3, .3)) / n
        d = spread * rnd.uniform(0.2, 1)
        hh = h * rnd.uniform(0.6, 1.12)
        base = np.array([math.sin(a) * d, 0, math.cos(a) * d])
        out = np.array([math.sin(a), 0, math.cos(a)])
        side = np.array([math.cos(a + .5), 0, -math.sin(a + .5)]) * w * 0.5
        mid = base + out * hh * droop * 0.35 + np.array([0, hh * 0.58, 0])
        tip = base + out * hh * droop * 1.1 + np.array([0, hh, 0])
        a0, b0, a1, b1 = base - side, base + side, mid - side * 0.8, mid + side * 0.8
        cc = mix(c, P('leaf_l'), rnd.random() * 0.45)
        lo, md, hi_ = dark(cc, 0.30), cc, light(cc, 0.22)
        P3 += [(a0, b0, b1), (a0, b1, a1), (a1, b1, tip)]
        C3 += [(lo, lo, md), (lo, md, md), (md, md, hi_)]
    P3, C3 = np.array(P3), np.array(C3)
    N = np.zeros_like(P3)
    N[..., 1] = 1.0
    N[..., 0], N[..., 2] = P3[..., 0] * 0.9 / max(spread, .05) * 0.35, P3[..., 2] * 0.9 / max(spread, .05) * 0.35
    N /= np.linalg.norm(N, axis=2, keepdims=True)
    return Geo(P3, N, C3).sway(0, h, 1.0)


@model('cover', 'nature', ground=False, dist=0.3, paint=False, maxlen=0)
def cover():
    """One-tile patches of ground cover; every tuft carries its own pivot so the shader can hide it under paths."""
    out = {}
    def scatter(seed, items):
        rnd = random.Random(seed)
        ps = []
        n = sum(k for k, _ in items)
        i = 0
        for k, fn in items:
            for _ in range(k):
                a, d = i * 2.39996 + rnd.uniform(-.4, .4), .74 * math.sqrt((i + .6) / n)
                g = fn(rnd)
                g.K[:] = WIND
                g.V[:] = 0
                ps.append(g.ry(rnd.uniform(0, 360)).move(math.sin(a) * d, 0, math.cos(a) * d))
                i += 1
        return join(ps)
    t1 = lambda r: blade_tuft(4, r.uniform(.20, .32), .078, 'leaf', .09, r.randint(0, 999))
    t2 = lambda r: blade_tuft(5, r.uniform(.34, .48), .085, 'leaf', .11, r.randint(0, 999))
    cl = lambda r: clover_leaf(r.uniform(.10, .15), mix(P('leaf_d'), P('leaf'), r.random()), r.uniform(.07, .16)).sway(0, .2, .25)
    fl = lambda pet, cen, n, rr, h: (lambda r: small_bloom(r.uniform(.8, 1.15) * h, pet, cen, n, rr, r.randint(0, 999)))
    st = lambda r: pebble(r.uniform(.05, .10), 'stone', r.randint(0, 99), .07).sway(5, 6, 0)
    lf = lambda c: (lambda r: quads([(0, .03, .14), (.07, .05, 0), (0, .03, -.13), (-.07, .06, 0)], [(0, 1, 2, 3)], mix(c, P('mustard'), r.random() * .4)).sway(5, 6, 0))
    out['grass'] = scatter(1, [(4, t1), (3, t2)])
    out['grass2'] = scatter(2, [(6, t1), (1, t2)])
    out['polana'] = scatter(3, [(5, cl), (2, fl('white', 'mustard', 7, .10, .26)), (1, fl('pink', 'mustard', 6, .085, .22))])
    out['grzadka'] = scatter(4, [(2, cl), (2, fl('red', 'ink', 5, .115, .32)), (2, st), (2, lf(P('straw')))])
    out['staw'] = scatter(5, [(3, cl), (3, fl('blue', 'cream', 5, .085, .22)), (2, st)])
    out['skalniak'] = scatter(6, [(5, st), (1, fl('lav', 'mustard', 5, .09, .2)), (1, cl)])
    out['sad'] = scatter(7, [(6, lf('#c9702f')), (1, lambda r: mushroom(.22, .12, 'orange', False, r.randint(0, 99)).sway(5, 6, 0)), (1, t1)])
    out['klosz'] = scatter(8, [(3, cl), (3, fl('rose', 'cream', 6, .11, .28)), (1, t2)])
    return out


def small_bloom(h, petal, center, n, r, seed):
    rnd = random.Random(seed)
    V = [(0, 0.0, 0)]
    for i in range(n * 2):
        a = math.pi * i / n
        q = r if i % 2 == 0 else r * 0.62
        V.append((math.sin(a) * q, 0.02, math.cos(a) * q))
    hd = quads(V, [(0, 1 + i, 1 + (i + 1) % (n * 2)) for i in range(n * 2)], P(petal))
    hd.N[:] = (0, 1, 0)
    c = quads([(0, .035, 0)] + [(math.sin(k * 1.2566) * r * .34, .024, math.cos(k * 1.2566) * r * .34) for k in range(5)], [(0, 1 + k, 1 + (k + 1) % 5) for k in range(5)], P(center))
    c.N[:] = (0, 1, 0)
    stem = quads([(-.011, 0, 0), (.011, 0, 0), (.011, h, 0), (-.011, h, 0)], [(0, 1, 2, 3)], P('leaf_d'))
    return ((hd + c).rx(rnd.uniform(6, 26)).ry(rnd.uniform(0, 360)).move(0, h, 0) + stem).sway(0, .3, .45)


@model('tallgrass', 'nature', ground=False, dist=0.4, paint=False, maxlen=0)
def tallgrass():
    g = blade_tuft(11, 1.15, .13, 'leaf_d', .28, 4, .5)
    return g + g.c().scale(.7).ry(70).move(.3, 0, .1)


def clover_leaf(r, c, y=0.0):
    parts = []
    for i in range(3):
        pts = [(0, 0), (r * .52, r * .38), (r * .50, r * .86), (r * .2, r * 1.0), (0, r * .84), (-r * .2, r * 1.0), (-r * .50, r * .86), (-r * .52, r * .38)]
        V = [(x, 0.10 * abs(x), z) for x, z in pts]
        g = quads(V, [(0, k + 1, k) for k in range(1, 7)], c)
        g.N[:] = (0, 1, 0)
        mk = quads([(-r * .30, 0.012 + 0.03 * r, r * .5), (0, 0.012, r * .72), (r * .30, 0.012 + 0.03 * r, r * .5), (0, 0.012, r * .52)], [(0, 1, 3), (1, 2, 3)], light(c, 0.42))
        mk.N[:] = (0, 1, 0)
        parts.append((g + mk).rx(-12).ry(120 * i))
    return join(parts).move(0, y, 0)


@model('dandelion', 'nature')
def dandelion():
    def leaves(n, L, seed):
        rnd = random.Random(seed)
        return [leaf(L * rnd.uniform(.8, 1.15), 0.30, mix(P('leaf_d'), P('leaf'), rnd.random()), n=5, bend=1.0, fold=0.35).rx(-26).ry(360 / n * i + rnd.uniform(-15, 15)) for i in range(n)]
    st = [(0, 0, 0), (0.05, 1.0, 0.02), (0.0, 2.0, 0.05), (-0.06, 2.75, 0.02)]
    stem = tube(spline(st, 4), [0.085] * 13, 7, mix(P('leaf'), P('straw'), .25), round_caps=False)
    # flower: layered petals
    fl = [ball(0.24, P('mustard'), 10, 6, sy=0.6)]
    for ring, (n, r, tilt) in enumerate(((13, .50, 6), (11, .40, 28), (8, .27, 52))):
        for i in range(n):
            fl.append(leaf(r, 0.15, mix(P('mustard'), P('orange'), 0.10 * ring), n=2, bend=0.2, tip=1.1, vein=0.2).rx(-tilt).ry(360 / n * i + ring * 9))
    head = join(fl).rx(14).move(-0.06, 2.78, 0.02)
    cup = lathe([(0.08, 0), (0.17, 0.12), (0.12, 0.2)], 8, P('leaf_d')).move(-0.06, 2.6, 0.02)
    a = join(leaves(7, 1.05, 1) + [stem, cup, head]).sway(0.2, 2.9, 0.55)
    # clock: core + feathery shell
    core = ball(0.13, P('wood'), 8, 5)
    sh = [core]
    k = 52
    for i in range(k):
        y = 1 - 2 * (i + .5) / k
        r = math.sqrt(1 - y * y)
        t = i * 2.39996
        d = np.array([math.cos(t) * r, y, math.sin(t) * r])
        q = d * 0.56
        sh.append(tube([d * 0.12, q], 0.007, 3, P('cream'), round_caps=False)) if i % 2 else None
        u = np.cross(d, (0.3, 1, 0.2)); u /= np.linalg.norm(u)
        w = np.cross(d, u)
        V = [q] + [q + (u * math.cos(b) + w * math.sin(b)) * (0.185 if j % 2 == 0 else 0.05) + d * (0.09 if j % 2 == 0 else 0.0) for j, b in enumerate(np.linspace(0, 2 * math.pi, 11)[:-1])]
        f = quads(V, [(0, 1 + j, 1 + (j + 1) % 10) for j in range(10)], '#fffaf0' if i % 3 else '#f1e6d2')
        f.N[:] = d
        sh.append(f)
    clock = join(sh).noao().move(-0.06, 3.0, 0.02)
    b = join(leaves(6, 0.95, 2) + [stem.c(), clock]).sway(0.2, 3.0, 0.6)
    return {'flower': a, 'puff': b, 'sprout': join(leaves(6, 0.62, 3)).sway(0, 0.7, 0.3)}


@model('fern', 'nature')
def fern():
    rnd = random.Random(8)
    out = {}
    for name, n, L, seed in (('a', 7, 1.9, 1), ('b', 5, 1.25, 2)):
        parts = []
        for i in range(n):
            a = 360 / n * i + rnd.uniform(-14, 14)
            c = mix(P('leaf_d'), P('leaf'), rnd.random())
            pts = [np.array([0, math.sin(t * 1.9) * L * 0.62, t * L * 0.72]) for t in np.linspace(0, 1, 9)]
            fr = [tube(pts, np.linspace(0.035, 0.008, 9), 4, dark(c, 0.1), round_caps=False)]
            for j in range(1, 9):
                t = j / 8
                w = L * 0.24 * math.sin(math.pi * (0.16 + t * 0.80)) ** 0.8
                for s in (-1, 1):
                    fr.append(leaf(w, 0.13 * L / 1.9 + .02, light(c, 0.1 * t), n=2, bend=0.5, tip=0.9, vein=0.08).ry(s * 74).move(*pts[j]))
            parts.append(join(fr).ry(a))
        out[name] = join(parts).sway(0.1, L * 0.7, 0.5)
    return out


@model('shrooms', 'nature')
def shrooms():
    fly = mushroom(1.7, 0.95, 'red', True, 1)
    bol = mushroom(1.15, 0.85, '#a9673c', False, 2)
    trio = join([mushroom(0.62, 0.34, 'orange', False, 3), mushroom(0.44, 0.27, 'orange', False, 4).move(0.38, 0, 0.18), mushroom(0.34, 0.22, 'mustard', False, 5).move(-0.2, 0, 0.34)])
    blue = join([mushroom(0.95, 0.40, 'lav', True, 6), mushroom(0.6, 0.3, 'lav', False, 7).move(0.42, 0, 0.25)])
    return {'fly': fly + tuft(0.3, 5, 'leaf', 0.2, 1).move(0.5, 0, 0.3), 'bolete': bol, 'trio': trio, 'blue': blue}


@model('bushes', 'nature')
def bushes():
    return {'round': bush(0.85, 'leaf', 1, 6), 'berry': bush(0.75, 'leaf_d', 2, 5, flowers='berry'), 'bloom': bush(0.7, '#74a94e', 4, 5, flowers='pink'),
            'autumn': bush(0.85, '#e0913f', 5, 6), 'small': bush(0.42, 'leaf', 6, 4)}


@model('rocks', 'nature')
def rocks():
    a = pebble(0.95, 'stone', 2, 0.24, 0.85)
    b = join([pebble(0.62, 'stone', 3, 0.19, 0.95), pebble(0.36, 'stone_d', 4, 0.14).move(0.72, 0, 0.3), pebble(0.22, 'stone', 5, 0.1).move(0.3, 0, 0.74)])
    m = a.c()
    m.paint(lambda p, n, c: np.where((n[:, 1:2] > 0.55 + 0.25 * vnoise(p * 3, 4)[:, None]), hx(P('moss')) * (0.85 + .3 * vnoise(p * 7, 3)[:, None]), c))
    cr = []
    for i, (x, z, h, r, t) in enumerate(((0, 0, 1.15, .24, 4), (.3, .14, .75, .17, 22), (-.28, .1, .62, .15, -20), (.02, .32, .5, .13, 6))):
        g = lathe([(r * .8, 0), (r, h * .66), (0, h)], 5, '#9ed3d8', smooth=8).gloss(1.0)
        g.paint(lambda p, n, c: c * (0.78 + 0.34 * np.clip(p[:, 1:2] / 1.1, 0, 1)))
        cr.append(g.rz(-t).ry(i * 50).move(x, 0, z))
    return {'boulder': a, 'group': b, 'mossy': m, 'crystal': join(cr) + pebble(0.3, 'stone_d', 9, .13).move(-.3, 0, .32), 'small': pebble(0.24, 'stone', 6, 0.12)}


@model('sunflower', 'nature')
def sunflower():
    st = tube(spline([(0, 0, 0), (0.06, 1.6, 0), (-0.02, 3.2, 0.05), (0.1, 4.2, 0.22)], 4), [0.13] * 5 + [0.11] * 4 + [0.09] * 4, 8, P('leaf_d'), round_caps=False)
    parts = [st]
    for i, (y, a) in enumerate(((0.9, 20), (1.5, 170), (2.2, 290), (2.9, 80))):
        parts.append(leaf(1.15 - i * .12, 0.72, mix(P('leaf_d'), P('leaf'), .4), n=5, bend=0.9, tip=0.6).rx(-18).ry(a).move(0.03, y, 0))
    hd = [lathe([(0, -0.16), (0.55, -0.1), (0.62, 0.02), (0.5, 0.1), (0.3, 0.07), (0, 0.05)], 16, '#6b4a2f', cols=[P('leaf_d'), P('leaf_d'), '#7a5433', '#5c3f29', '#8a6238'])]
    for ring, (n, r, t) in enumerate(((16, 0.66, 4), (14, 0.56, 16))):
        for i in range(n):
            hd.append(leaf(r, 0.24, mix(P('mustard'), P('orange'), .22 * ring), n=3, bend=0.25, tip=0.9, vein=0.14).rx(-t).move(0, 0.0, 0.48).ry(360 / n * (i + .5 * ring)))
    parts.append(join(hd).rx(62).move(0.12, 4.32, 0.34))
    return join(parts).sway(0.4, 4.3, 0.45)


@model('lavender', 'nature')
def lavender():
    rnd = random.Random(2)
    parts = []
    for i in range(11):
        a, d = rnd.uniform(0, 6.28), rnd.uniform(0.02, 0.34)
        h = rnd.uniform(0.9, 1.5)
        tilt = d * 34
        g = [tube([(0, 0, 0), (0, h * .62, 0)], 0.018, 3, P('sage'), round_caps=False)]
        for k in range(4):
            g.append(ball(0.085 - k * 0.012, mix('#8a6fc0', '#b79be0', k / 4), 5, 3, sy=0.85).move(0, h * .6 + k * 0.12, 0))
        parts.append(join(g).rx(tilt).ry(math.degrees(a)).move(math.sin(a) * d, 0, math.cos(a) * d))
    return join(parts + [tuft(0.5, 9, 'sage', 0.3, 5)]).sway(0, 1.5, 0.8)


@model('succulents', 'nature')
def succulents():
    def rosette(r, c, layers=4, per=9):
        ps = []
        for k in range(layers):
            n = per - k
            for i in range(n):
                ps.append(ball(r * .28, mix(c, '#f0b8a0', 0.12 + .10 * k), 6, 4, sy=.42, sz=1.75).move(0, 0, r * (.72 - k * .15)).rx(-(8 + k * 19)).ry(360 / n * (i + .5 * k)).move(0, r * .12 * k + r * .1, 0))
        return join(ps)
    cac = lathe([(.28, 0), (.42, .2), (.46, .6), (.38, .98), (.14, 1.15), (0, 1.17)], 20, '#6fa36a', smooth=70, wob=lambda a, y: 1 + .07 * math.cos(a * 10))
    arm = lathe([(.0, 0), (.16, .06), (.19, .28), (.12, .46), (0, .5)], 12, '#7cb075', smooth=70, wob=lambda a, y: 1 + .07 * math.cos(a * 6))
    return {'rosette': rosette(.62, '#8fbf9a'), 'pink': rosette(.44, '#c99ab0', 3, 8), 'cactus': cac + arm.c().rz(-28).move(.36, .55, 0) + flower(.01, 'pink', 'mustard', 6, .16).move(0, 1.14, 0)}


@model('reeds', 'nature')
def reeds():
    rnd = random.Random(4)
    parts = []
    for i in range(7):
        a, d = rnd.uniform(0, 6.28), rnd.uniform(.05, .42)
        h = rnd.uniform(1.9, 3.0)
        g = [tube([(0, 0, 0), (0, h, 0)], .028, 4, P('leaf_d'), round_caps=False)]
        if i < 4:
            g += [cyl(.085, .5, '#7a4f33', 8, .03).move(0, h * .84, 0), tube([(0, h * .84 + .5, 0), (0, h * .84 + .72, 0)], .012, 3, P('straw'), round_caps=False)]
        parts.append(join(g).rx(d * 16).ry(math.degrees(a)).move(math.sin(a) * d, 0, math.cos(a) * d))
    for i in range(9):
        parts.append(leaf(rnd.uniform(1.3, 2.2), .11, mix(P('leaf_d'), P('leaf'), rnd.random()), n=4, bend=1.2, tip=.4).rx(-72).ry(rnd.uniform(0, 360)).move(rnd.uniform(-.3, .3), 0, rnd.uniform(-.3, .3)))
    return join(parts).sway(0, 3, 0.8)


@model('lilypads', 'nature', ground=False)
def lilypads():
    def pad(r, c, seed):
        n = 18
        V = [(0, 0.02, 0)]
        for i in range(n + 1):
            a = math.radians(16) + math.radians(328) * i / n
            V.append((math.sin(a) * r, 0.05 + 0.02 * math.sin(a * 5), math.cos(a) * r))
        g = quads(V, [(0, i + 1, i + 2) for i in range(n)], c)
        g.paint(lambda p, nn, cc: cc * (.86 + .22 * (np.linalg.norm(p[:, [0, 2]], axis=1) / r)[:, None]))
        rim = tube([V[i] for i in range(1, n + 2)], .022, 4, light(c, .2), round_caps=False)
        return (g + rim).ry(seed * 77)
    fl = []
    for ring, (n, r, t) in enumerate(((9, .34, 24), (7, .27, 48), (5, .18, 68))):
        for i in range(n):
            fl.append(leaf(r, .13, mix('#f7b5c4', '#fff3f0', ring * .3), n=2, bend=-.3, tip=.9, fold=.6).rx(-t).ry(360 / n * (i + .5 * ring)))
    lot = join(fl) + ball(.08, P('mustard'), 7, 5).move(0, .08, 0)
    a = pad(.85, P('leaf'), 1) + pad(.5, P('leaf_d'), 2).move(1.05, 0, .5) + lot.move(-.1, .06, .1)
    b = pad(.65, P('leaf_d'), 3) + pad(.42, P('leaf'), 4).move(-.75, 0, .45)
    return {'bloom': a.anim(BOB, amp=.018), 'pad': b.anim(BOB, amp=.018, phase=.4)}


@model('exotics', 'nature')
def exotics():
    rnd = random.Random(5)
    # monstera: big notched leaves on arching stems
    m = []
    for i in range(6):
        h = rnd.uniform(1.0, 2.0)
        c = mix('#2f8a57', '#58b36a', rnd.random())
        pts = []
        for k in range(17):
            a = math.pi * 2 * k / 16
            r = .62 * (1 + .18 * math.cos(a)) * (1.0 if k % 2 == 0 or abs(math.sin(a)) < .3 else .66)
            pts.append((math.sin(a) * r * .92, 0.05 * abs(math.sin(a)), math.cos(a) * r + .5))
        lf = quads([(0, 0, .45)] + pts[:-1], [(0, 1 + k, 1 + (k + 1) % 16) for k in range(16)], c)
        und = lf.c().move(0, -.02, 0)
        und.P, und.N = und.P[:, ::-1], -und.N[:, ::-1]
        lf = (lf + und.col(dark(c, .2))).rx(28)
        top = np.array([0, h, .45])
        m.append(join([tube(spline([(0, 0, 0), (0, h * .6, .1), top], 4), .035, 5, dark(c, .1), round_caps=False), lf.move(*top)]).ry(60 * i + rnd.uniform(-18, 18)))
    # orchid
    o = [tube(spline([(0, 0, 0), (.05, 1.0, .1), (.25, 1.8, .35), (.7, 2.05, .6)], 5), .03, 5, '#6b8f4a', round_caps=False)]
    for i, (x, y, z) in enumerate(((.22, 1.72, .32), (.45, 1.93, .46), (.70, 2.0, .60), (.10, 1.36, .18))):
        f = [ball(.13, '#e58ad0', 7, 4, sz=.35, sx=1.3).move(s * .14, .03, 0) for s in (-1, 1)] + [ball(.1, '#f3b9e6', 6, 4, sz=.3, sy=1.5).rz(q).move(math.sin(math.radians(-q)) * .13, math.cos(math.radians(q)) * .13, -.02) for q in (0, 125, -125)]
        f += [ball(.055, P('mustard'), 6, 4).move(0, -.02, .06), ball(.07, '#b9468f', 6, 4, sy=.7).move(0, -.09, .05)]
        o.append(join(f).ry(35).move(x, y - .1, z))
    for i in range(5):
        o.append(leaf(.95, .34, '#4f9a55', n=5, bend=.8, tip=.6).rx(-22).ry(72 * i))
    return {'monstera': join(m).sway(.2, 2, .35), 'orchid': join(o).sway(.2, 2, .4)}


@model('crops', 'nature')
def crops():
    # giant vegetables of the kitchen garden
    cab = [ball(.42, '#a7cf72', 12, 8).move(0, .42, 0)]
    for k, (n, r, t) in enumerate(((7, 1.0, 12), (6, .8, 40), (5, .62, 62))):
        for i in range(n):
            cab.append(leaf(r, .85 - k * .12, mix('#5f9a4c', '#a9cf6e', k * .4), n=5, bend=-.35, tip=.75, fold=.35).rx(-t).ry(360 / n * (i + .4 * k)).move(0, .04, 0))
    pum = lathe([(0, .05), (.4, .02), (.78, .22), (.88, .55), (.72, .88), (.34, 1.02), (.12, .94), (0, .92)], 32, P('orange'), smooth=70, wob=lambda a, y: 1 - .10 * abs(math.sin(a * 4)) ** .6).gloss(.25)
    pum += tube(spline([(0, .92, 0), (.03, 1.12, 0), (.2, 1.26, .04)], 4), [.11, .09, .08, .07, .07, .07, .07, .08, .1], 6, P('leaf_d'))
    pum += leaf(.8, .8, P('leaf'), n=5, bend=.7, tip=.6).rx(-20).ry(120).move(0, .92, 0)
    car = [lathe([(0, -.3), (.3, 0), (.36, .3), (.26, .52), (0, .56)], 14, P('orange'), smooth=70)]
    for i in range(9):
        car.append(leaf(1.5, .2, mix(P('leaf_d'), P('leaf_l'), (i % 4) / 4), n=4, bend=.8, tip=.6).rx(-70 + (i % 3) * 12).ry(40 * i).move(0, .5, 0))
    straw = []
    for i in range(6):
        straw.append(leaf(.62, .5, mix(P('leaf_d'), P('leaf'), (i % 3) / 3), n=4, bend=.9, tip=.7).rx(-34).ry(60 * i))
    for a, r, y in ((25, .5, .16), (140, .46, .15), (260, .52, .17)):
        b = lathe([(0, 0), (.09, .06), (.165, .2), (.15, .32), (0, .37)], 10, P('berry'), smooth=70).gloss(.4)
        b += join([leaf(.13, .07, P('leaf_l'), n=2, bend=.5).rx(8).ry(72 * q) for q in range(5)]).move(0, .36, 0)
        straw.append(b.rx(150).move(0, .36, r).ry(a))
    return {'cabbage': join(cab), 'pumpkin': pum, 'carrot': join(car).sway(.5, 2.0, .4), 'strawberry': join(straw)}


@model('litter', 'nature')
def litter():
    oak = [(0, 0), (.10, .12), (.30, .16), (.20, .34), (.42, .46), (.26, .60), (.40, .82), (.18, .88), (0, 1.12)]
    poly = oak + [(-x, y) for x, y in reversed(oak[1:-1])]
    def lf(c, s):
        g = extrude([(x * s, y * s) for x, y in poly], .02, c, b=0).rx(-90)
        g.warp(lambda p: p + np.stack([0 * p[:, 0], .22 * s * np.abs(p[:, 0] / s) ** 1.5 + .10 * s * np.sin(p[:, 2] / s * 3), 0 * p[:, 0]], 1))
        return g + tube([(0, .01, .18 * s), (0, .02, -s * .9)], .012, 3, dark(c, .25), round_caps=False)
    pile = join([lf(c, s).ry(a).rx(t).move(x, y, z) for c, s, a, t, x, y, z in (
        ('#c9702f', .8, 10, 6, 0, .03, 0), ('#d99a35', .72, 130, -5, .3, .06, .1), ('#b5502c', .66, 250, 8, -.2, .1, .12), ('#e0b04a', .5, 60, -12, .05, .16, -.1))])
    acorn = lathe([(0, 0), (.12, .05), (.2, .2), (.2, .34)], 12, '#c98d4e', smooth=70).gloss(.4) + acorn_cap(.235, .17, '#8b5f3a', 2, 9, 3).move(0, .33, 0)
    twig = tube(spline([(-.9, .07, 0), (-.2, .1, .08), (.5, .07, -.06), (1.0, .1, .1)], 4), [.075] * 5 + [.065] * 4 + [.05] * 4, 6, P('bark')) + tube([(.2, .08, 0), (.5, .3, .25)], [.04, .025], 5, P('bark'))
    n = 34
    rr = [.30 * math.exp(-.085 * i) for i in range(n)]
    shell = [(rr[i] * math.cos(i * .42) * 1.0, .33 + rr[i] * math.sin(i * .42), .006 * i) for i in range(n)]
    sh = tube(shell, [q * .62 + .012 for q in rr], 9, '#d9a877', cols=[mix('#c98f5f', '#f3dcb4', .5 + .5 * math.sin(i * 1.4)) for i in range(n)])
    return {'leaves': pile, 'leaf': lf('#d08235', .75).move(0, .02, 0), 'acorn': acorn.rz(70).move(0, .18, 0), 'twig': twig, 'shell': sh.move(0, .05, 0)}
