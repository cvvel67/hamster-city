"""Giant human leftovers that give every land its identity, plus stairs, bridges and signposts."""
from hc.kit import *
from hc.registry import model


@model('stairs', 'landmarks')
def stairs_domino():
    """Domino staircase climbing 1.15 over 2.2 towards -Z; origin at the lower front edge."""
    parts = []
    n = 5
    dots = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, -1), (-1, 1), (1, 1)], 5: [(-1, -1), (1, -1), (-1, 1), (1, 1), (0, 0)], 6: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1)]}
    for i in range(n):
        h = 1.15 * (i + 1) / n
        z = -2.1 * (i + .5) / n
        c = P('white') if i % 2 == 0 else '#efe0c4'
        parts.append(box(1.5, h, 2.1 / n + .04, c, b=.035).move(0, 0, z).gloss(.35))
        parts.append(box(.03, .012, 2.1 / n * .8, P('ink'), b=0).move(0, h, z))
        for side, k in ((-1, 1 + (i * 2) % 6), (1, 1 + (i * 5 + 2) % 6)):
            for dx, dz in dots[k]:
                parts.append(cyl(.042, .012, P('ink'), 8, b=0).move(side * .38 + dx * .17, h, z + dz * .11))
    for s in (-1, 1):
        parts.append(tube(spline([(s * .86, .55, -.05), (s * .86, 1.05, -1.0), (s * .86, 1.72, -2.05)], 4), .035, 6, P('wood_d')))
        for t in (0, .5, 1):
            parts.append(matchstick(.55 + .02, .035).move(s * .86, 1.15 * t * .98 + .02, -.05 - 2.0 * t))
    return join(parts)


@model('bridge', 'landmarks', ground=-0.8)
def bridge_ruler():
    """Wooden ruler bridge along Z, length 5.0, centred."""
    L = 5.2
    b = box(1.15, .12, L, P('straw'), b=.03, base=False)
    b.subdiv(.5)
    f = lambda z: .42 * (1 - (z / (L / 2)) ** 2)
    parts = [b, box(.07, .05, L, P('tin'), b=.01, base=False).move(.55, .07, 0).gloss(.9)]
    for i in range(51):
        z = -L / 2 + .08 + (L - .16) * i / 50
        w = .34 if i % 10 == 0 else (.24 if i % 5 == 0 else .15)
        parts.append(box(w, .012, .02, P('ink'), b=0).move(.5 - w / 2, .06, z))
    g = join(parts).warp(lambda p: p + np.stack([0 * p[:, 0], f(p[:, 2]), 0 * p[:, 0]], 1))
    post = []
    for s in (-1, 1):
        rope = []
        for t in np.linspace(-1, 1, 5):
            z = t * L * .46
            post.append(matchstick(.52, .036, head='red' if s > 0 else 'teal').move(s * .56, f(z), z))
            rope.append((s * .56, f(z) + .46, z))
        for a, b_ in zip(rope[:-1], rope[1:]):
            post.append(tube(sag_pts(a, b_, .07, 6), .014, 4, P('paper'), round_caps=False))
    return g + join(post)


@model('signpost', 'landmarks')
def signpost():
    parts = [popsicle(1.7, .2, .05, 'wood_l').rz(90).move(0, .8, 0)]
    b = extrude([(-.62, -.22), (.42, -.22), (.68, 0), (.42, .22), (-.62, .22)], .07, P('wood_l'), b=.02).move(.12, 1.25, .06)
    parts += [b, ball(.04, P('tin'), 6, 4).move(-.05, 1.25, .11), ball(.04, P('tin'), 6, 4).move(.1, 1.25, .11), pebble(.16, 'stone', 3).move(.18, 0, .1), tuft(.3, 5, 'leaf', .12, 7).move(-.15, 0, .1)]
    q = extrude(circle_poly(.13, 12), .02, P('red'), b=0).move(.35, 1.25, .105)
    return join(parts + [q])


@model('stump', 'landmarks', maxlen=1.2, dist=2.5)
def stump():
    """Old apple stump, hollow with a door between the roots."""
    H, R = 4.4, 3.5
    def wob(a, y):
        k = max(0.0, 1 - y / 1.7)
        return 1 + .05 * math.sin(a * 9 + y) + .035 * math.sin(a * 17 + 2 + y * .8) + k ** 1.7 * (.24 + .30 * max(0, math.sin(a * 3 + .9)) ** 1.5)
    body = lathe([(R * 1.02, -.1), (R, .45), (R * .95, 1.1), (R * .92, 2.2), (R * .95, 3.4), (R * .99, H - .15), (R * .95, H)], 56, P('bark'), smooth=60, wob=wob)
    body.paint(lambda p, n, c: c * (.80 + .42 * vnoise(np.stack([np.arctan2(p[:, 0], p[:, 2]) * 9, p[:, 1] * .6, 0 * p[:, 0]], 1), 3)[:, None]))
    body.paint(lambda p, n, c: np.where((vnoise(p * .9, 9)[:, None] > .60) & (n[:, 2:3] < .5), mix(P('moss'), P('leaf_d'), .3) * (.85 + .3 * vnoise(p * 4, 2)[:, None]), c))
    rings, cols = [], []
    for i in range(12):
        rings.append((R * .955 * (1 - i / 11.0), H + .015 * (i % 2)))
        cols.append(mix('#e2b57a', '#c08a52', (i % 2) * .7 + .05 * (i % 3)))
    top = lathe(rings, 40, '#deb078', cols[:-1], smooth=25, wob=lambda a, y: 1 + .05 * math.sin(a * 9 + H) + .03 * math.sin(a * 17 + 2 + H * .8))
    parts = [body, top]
    for a, y, s in ((-62, 1.5, .8), (-74, 2.1, .6), (-54, 2.4, .5), (128, 1.9, .9), (140, 2.6, .6)):
        sh = lathe([(0, 0), (s * .9, .0), (s, .08), (s * .7, .2), (0, .26)], 14, P('orange'), cols=[P('cream'), P('cream'), P('orange'), light(P('orange'), .25)], smooth=60)
        parts.append(sh.scale(1, 1, .8).move(0, y, R * .93).ry(a))
    d = door(1.0, 1.7, 'teal', step=True).scale(1.0)
    parts.append(d.move(0, .05, R * 1.09).ry(38))
    parts.append(window(.3, glow=.35).move(0, 2.55, R * .97).ry(20))
    parts.append(window(.24, glow=.62).move(0, 3.0, R * .97).ry(62))
    parts.append(lantern(.5, 'red').move(.85, 1.5, R * 1.1).ry(38))
    parts.append(ladder(2.2, .5).rx(-6).move(.2, 2.35, R * 1.0).ry(-8))
    parts += [mushroom(.9, .5, 'red', True, 4).move(1.8, 0, 4.2), tuft(.8, 8, 'leaf', .4, 3).move(-2.6, 0, 3.6), pebble(.5, 'stone', 4).move(3.3, 0, 3.2)]
    return join(parts)


@model('wateringcan', 'landmarks', maxlen=1.3, dist=2.5)
def wateringcan():
    """Tipped enamel can; its rose pours into the pond (water sheet added in game)."""
    c = P('teal')
    body = lathe([(0, 0), (2.0, 0), (2.12, .12), (2.05, .5), (1.95, 2.9), (2.05, 3.05), (1.98, 3.2), (1.75, 3.2), (1.7, 2.6), (0, 2.5)], 36, c,
                 cols=[dark(c, .3), light(c, .3), c, c, P('cream'), P('cream'), light(c, .1), dark(c, .3), dark(c, .45)], smooth=45).gloss(.8)
    body.paint(lambda p, n, q: np.where((vnoise(p * 1.7, 5)[:, None] > .80), mix(P('terra_d'), P('soil'), .3), q))
    parts = [body]
    for i in range(12):
        a = 2 * math.pi * i / 12
        parts.append(ball(.17, P('cream'), 8, 5, sz=.25).move(0, 1.0 + .75 * (i % 2), 2.03).ry(math.degrees(a)).gloss(.7))
    sp = tube(spline([(0, .7, 1.8), (0, 1.5, 2.9), (0, 2.7, 3.9), (0, 3.5, 4.5)], 5), np.linspace(.46, .2, 16), 12, c, round_caps=False).gloss(.8)
    rose = lathe([(.22, 0), (.62, .5), (.66, .58), (.6, .62), (0, .7)], 18, P('brass'), smooth=45).rx(38).move(0, 3.45, 4.45).gloss(.9)
    parts += [sp, rose]
    parts.append(tube(spline([(0, 2.9, -1.9), (0, 4.4, -2.4), (0, 5.0, -.6), (0, 4.2, 1.2), (0, 3.1, 1.75)], 5), .16, 9, P('wood')))
    g = join(parts).rx(20, about=(0, 0, 2.0)).move(0, -.12, 0)
    extra = [pebble(.8, 'stone', 6, .22).move(1.9, 0, 1.9), pebble(.6, 'stone_d', 7, .2).move(-1.9, 0, 1.7), tuft(1.0, 9, 'leaf', .5, 5).move(2.4, 0, -.4), tuft(.8, 8, 'leaf', .4, 6).move(-2.3, 0, -.9)]
    return g + join(extra)


@model('hose', 'landmarks', maxlen=0, ground=False)
def hose():
    """Garden hose nozzle, the spring of the brook. Nozzle tip at origin pointing +Z."""
    c = P('leaf_d')
    pts = spline([(-2.6, -.7, -2.2), (-2.3, .1, -2.5), (-1.5, .62, -3.0), (-.2, .42, -2.9), (.45, .28, -1.9), (0, .34, -1.0), (0, .36, -.6)], 6)
    k = len(pts)
    h = tube(pts, .26, 9, c, cols=[P('mustard') if i % 5 == 0 else c for i in range(k)]).gloss(.45)
    n = lathe([(.30, 0), (.33, .06), (.33, .22), (.24, .28), (.2, .55), (.27, .62), (.27, .7), (.18, .7), (.16, .6), (0, .6)], 14, P('brass'), smooth=40,
              cols=[P('brass')] * 7 + [dark(P('brass'), .5)] * 2).rx(90).move(0, .36, -.7).gloss(1)
    return h + n + pebble(.42, 'stone', 3, .14).move(.55, 0, -.3) + pebble(.32, 'stone_d', 4, .12).move(-.5, 0, -.25)


@model('gnome', 'landmarks', maxlen=0, dist=2.2)
def gnome():
    """Moss-grown garden gnome, revered as an ancient colossus."""
    def f(p):
        d = sd_ell(p, (0, 1.6, 0), (1.55, 1.75, 1.35))
        d = smin(d, sd_ell(p, (0, 3.35, .1), (.98, .92, .95)), .25)
        for s in (-1, 1):
            d = smin(d, sd_cap(p, (s * 1.25, 2.35, .1), (s * .95, 1.55, 1.2), .48, .40), .18)
            d = smin(d, sd_ell(p, (s * .72, .35, .55), (.62, .45, .95)), .12)
        return d
    coat, trous = P('blue'), P('wood_d')
    def cf(v):
        c = np.tile(hx(coat), (len(v), 1))
        c[v[:, 1] < .95] = hx(trous)
        c[v[:, 1] < .62] = hx(P('char'))
        c[(v[:, 1] > 2.75)] = hx('#f0b993')
        c[(np.abs(v[:, 1] - 1.0) < .13)] = hx(P('ink'))
        hand = (np.abs(np.abs(v[:, 0]) - .95) < .45) & (v[:, 2] > 1.05) & (v[:, 1] > 1.1) & (v[:, 1] < 2.0)
        c[hand] = hx('#f0b993')
        m = vnoise(v * 1.6, 5)
        c = np.where((m[:, None] > .62), hx(P('moss')) * (.85 + .3 * vnoise(v * 6, 2)[:, None]), c)
        return c
    parts = [sdf(f, (-2.4, -.2, -2.0), (2.4, 4.6, 2.2), .2, cfn=cf)]
    hat = lathe([(1.12, 3.55), (1.18, 3.68), (1.02, 3.95), (.72, 4.9), (.34, 5.9), (0, 6.5)], 20, P('red'), smooth=50)
    hat.warp(lambda p: p + np.stack([.09 * np.clip(p[:, 1] - 4, 0, 9) ** 2 * .6, 0 * p[:, 0], 0 * p[:, 0]], 1))
    hat.paint(lambda p, n, c: np.where(vnoise(p * 1.4, 8)[:, None] > .68, hx(P('moss')), c))
    parts.append(hat)
    def beard(p):
        d = sd_ell(p, (0, 2.75, .72), (.82, .85, .42))
        d = smin(d, sd_ell(p, (0, 1.95, .98), (.42, .75, .3)), .3)
        return d + .035 * np.sin(p[:, 0] * 13 + p[:, 1] * 3)
    parts.append(sdf(beard, (-1.2, .9, 0), (1.2, 3.8, 1.6), .17, P('white')))
    parts.append(ball(.26, '#e89a80', 12, 8).move(0, 3.42, 1.08))
    for s in (-1, 1):
        parts.append(ball(.1, P('ink'), 8, 6, sz=.5).move(s * .36, 3.6, .93).gloss(1))
        parts.append(ball(.3, P('white'), 8, 5, sy=.32, sz=.5).rz(-s * 12).move(s * .36, 3.8, .92))
    lant = lantern(1.1, 'mustard', .3).move(1.0, .55, 1.55)
    parts += [lant, tuft(.8, 9, 'leaf', .5, 4).move(-1.6, 0, 1.0), mushroom(.7, .4, 'orange', False, 8).move(1.9, 0, .4), pebble(.6, 'stone', 3, .2).move(-1.7, 0, -.4)]
    bird = ball(.24, P('blue'), 10, 7, sz=1.3) + ball(.17, P('blue'), 9, 6).move(0, .2, .2) + lathe([(.05, 0), (0, .14)], 5, P('orange')).rx(90).move(0, .2, .35) + ball(.03, P('ink'), 5, 4).move(.1, .25, .32) + ball(.03, P('ink'), 5, 4).move(-.1, .25, .32) + ball(.19, P('cream'), 8, 5).move(0, -.05, .1)
    parts.append(bird.ry(40).move(-1.2, 3.02, .15))
    return join(parts).ry(-4).rz(3)


@model('flowerpot', 'landmarks', maxlen=1.3, dist=2.5)
def flowerpot():
    """Toppled terracotta pot spilling soil and flowers."""
    c = P('terra')
    pot = lathe([(0, 0), (1.35, 0), (1.45, .08), (1.95, 2.7), (2.2, 2.75), (2.28, 2.85), (2.32, 3.5), (2.2, 3.6), (2.0, 3.55), (1.9, 2.6), (1.5, .6), (0, .5)], 36, c,
                cols=[dark(c, .2), c, c, light(c, .1), light(c, .15), light(c, .05), light(c, .2), light(c, .1), dark(c, .25), dark(c, .4), P('soil_d')], smooth=42)
    pot.paint(lambda p, n, q: q * (.9 + .22 * vnoise(p * 1.3, 2)[:, None]))
    g = pot.rx(80).move(0, 2.0, -2.2)
    soil = sdf(lambda p: smin(sd_ell(p, (0, .1, 1.6), (1.9, .75, 1.7)), sd_ell(p, (0, .7, .2), (1.7, 1.0, 1.4)), .3) + .06 * np.sin(p[:, 0] * 5) * np.sin(p[:, 2] * 6), (-2.4, -.3, -1.6), (2.4, 2.2, 3.8), .26, P('soil'))
    ps = [g, soil]
    for i, (x, z, y, col) in enumerate(((-.9, 1.7, .6, 'red'), (.2, 2.2, .55, 'mustard'), (1.0, 1.5, .7, 'pink'), (-.2, 1.1, .9, 'lav'), (.7, .7, 1.2, 'red'), (-1.2, .9, .8, 'mustard'))):
        ps.append(flower(.95 + .1 * (i % 3), col, 'wood_d', 7, .26, i).move(x, y, z))
        ps.append(tuft(.45, 5, 'leaf', .2, i).move(x + .2, y - .1, z + .15))
    return join(ps)


@model('trowel', 'landmarks', maxlen=0, dist=2.0)
def trowel():
    """Garden trowel stuck in the soil with a glove scarecrow line-up."""
    bl = [(-.75, 0), (-.8, 1.0), (-.62, 1.9), (-.2, 2.25), (.2, 2.25), (.62, 1.9), (.8, 1.0), (.75, 0), (.35, -.9), (0, -1.3), (-.35, -.9)]
    blade = extrude([(x, y) for x, y in reversed(bl)], .10, P('tin'), b=.03).gloss(.95)
    blade.warp(lambda p: p + np.stack([0 * p[:, 0], 0 * p[:, 0], .34 * p[:, 0] ** 2], 1))
    neck = tube(spline([(0, 2.1, 0), (0, 2.6, -.28), (0, 3.1, -.25)], 4), .12, 7, P('tin')).gloss(.9)
    hd = lathe([(.14, 3.0), (.26, 3.1), (.24, 3.6), (.30, 4.2), (.27, 4.7), (.16, 4.9), (0, 4.92)], 16, P('red'), smooth=50).move(0, 0, -.25).gloss(.5)
    ring = torus(.15, .03, P('tin'), 10, 5).move(0, 5.0, -.25)
    g = join([blade, neck, hd, ring]).rx(-14).rz(9).move(0, .35, 0)
    mound = sdf(lambda p: sd_ell(p, (0, 0, 0), (1.5, .55, 1.2)) + .05 * np.sin(p[:, 0] * 7) * np.sin(p[:, 2] * 6), (-1.8, -.2, -1.6), (1.8, .8, 1.6), .22, P('soil'))
    return g + mound


@model('cloche', 'landmarks', maxlen=0, ground=False, dist=0.5)
def cloche():
    """Rim, knob and highlights of the giant glass bell; the pane itself is a separate transparent mesh."""
    R, H = 8.6, 9.5
    rim = torus(R, .30, '#e9f5f1', 64, 8).rx(90).move(0, .25, 0).gloss(1)
    knob = lathe([(.35, 0), (.3, .4), (.75, .8), (.85, 1.3), (.5, 1.75), (0, 1.85)], 20, '#dff1ec', smooth=60).move(0, H - .12, 0).gloss(1)
    a = np.linspace(0, math.pi / 2, 12)
    prof = [(R * math.cos(t) ** .72, H * math.sin(t)) for t in a]
    prof[-1] = (0, H)
    pane = lathe(prof, 40, '#cfeee6', smooth=80).gloss(1)
    return {'solid': rim + knob, 'glass': pane}


@model('scarecrow', 'landmarks')
def scarecrow():
    """Old garden glove on a pencil."""
    parts = [pencil(1.7, .09, 'mustard', False), box(1.5, .09, .09, P('wood'), b=.02).move(0, 1.15, 0)]
    c = P('orange')
    def f(p):
        d = sd_ell(p, (0, 1.75, 0), (.36, .42, .16))
        for i, (x, l) in enumerate(((-.27, .32), (-.09, .42), (.1, .40), (.28, .28))):
            d = smin(d, sd_cap(p, (x, 2.0, 0), (x * 1.5, 2.12 + l, 0), .092, .085), .05)
        d = smin(d, sd_cap(p, (.28, 1.62, 0), (.62, 1.86, .02), .10, .09), .06)
        return smin(d, sd_ell(p, (0, 1.32, 0), (.33, .16, .17)), .06)
    parts.append(sdf(f, (-.8, 1.0, -.4), (.9, 2.8, .4), .085, c, cfn=lambda v: np.where(v[:, 1:2] < 1.42, hx(P('cream')), hx(c) * (.92 + .1 * np.sin(v[:, 1:2] * 40)))))
    for s in (-1, 1):
        parts.append(button(.075, .03, 'ink', 2).rx(90).move(s * .13, 1.86, .15))
    parts.append(tube(spline([(-.13, 1.66, .16), (0, 1.60, .175), (.13, 1.66, .16)], 4), .014, 4, P('ink'), round_caps=False))
    parts += [tuft(.35, 6, 'straw', .15, 1).move(.75, 1.05, 0), tuft(.35, 6, 'straw', .15, 2).move(-.75, 1.05, 0), pebble(.2, 'stone', 1).move(.2, 0, .15)]
    return join(parts)


@model('cloud', 'landmarks', ground=False, dist=2.0, maxlen=0, floor=.5)
def cloud():
    def mk(seed):
        rnd = random.Random(seed)
        cs = [(0, 0, 0, 1.5)] + [(rnd.uniform(-1.9, 1.9), rnd.uniform(-.35, .3), rnd.uniform(-1.4, 1.4), rnd.uniform(.7, 1.15)) for _ in range(6)]
        def f(p):
            d = None
            for x, y, z, r in cs:
                e = np.linalg.norm((p - np.array([x, y, z])) / np.array([1, .82, 1]), axis=1) - r
                d = e if d is None else smin(d, e, .28)
            return d
        return sdf(f, (-3.4, -1.7, -3), (3.4, 1.9, 3), .5, '#fbfdf9').anim(BOB, amp=.16)
    return {'a': mk(1), 'b': mk(2), 'c': mk(5)}
