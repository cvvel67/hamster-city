"""Guests: eight travellers who hear the clock and come to see the town.

Each one is a body, a pair of eyes (their own node, so they can blink), two arms or wings that turn around
the shoulder, and a camp that is unpacked next to the plaza. Where the loose parts sit is written into
data/guests.json by hand: eyes at (0, y, 0), arms at the shoulder.
"""
from hc.kit import *
from hc.registry import model

INK = '#231a20'


def surf(f, x, y, z=1.2):
    """Front surface of a distance field at (x, y)."""
    for _ in range(60):
        z -= float(f(np.array([[x, y, z]]))[0]) * 0.8
    return z


def eyes(f, x, y, r=.06, lift=0.0, sy=1.16, turn=20):
    """Both eyes with their lights; origin at eye height."""
    g = None
    for s in (-1, 1):
        z = surf(f, s * x, y + lift)
        e = ball(r, INK, 12, 8, sy=sy, sz=.55).ry(s * turn).move(s * x, lift, z - r * .06).gloss(1)
        for q, dx, dy in ((.34, .28, .44), (.17, -.26, -.38)):
            e += ball(r * q, '#ffffff', 7, 5, sz=.5).move(s * x + r * dx, lift + r * dy, surf(f, s * x + r * dx * .6, y + lift + r * dy) + r * .44)
        g = e if g is None else g + e
    return g


def smile(f, y, w=.05, r=.0075, color='#5b3b36'):
    m = [(-w, y + w * .22), (-w * .58, y - w * .12), (-w * .16, y), (0, y + w * .30), (w * .16, y), (w * .58, y - w * .12), (w, y + w * .22)]
    return tube([(a, b, surf(f, a, b) + r * .4) for a, b in m], r, 4, color, round_caps=False)


def near(p, c, r):
    """1 inside a soft ellipsoid, 0 outside."""
    d = np.linalg.norm((p - np.asarray(c)) / np.asarray(r), axis=1)
    return np.clip((1.12 - d) / .24, 0, 1)[:, None]


def coat(base, belly, spots=(), blush=None, grain=.05):
    """Colour function: base, soft patches of other colours, a little fur noise, blush on the cheeks."""
    def f(p):
        c = np.repeat(hx(base)[None], len(p), 0)
        for col, at, r in list(belly) + list(spots):
            k = near(p, at, r)
            c = c * (1 - k) + hx(col) * k
        c = c * (1 + (vnoise(p * 19.0) - .5)[:, None] * grain * 2)
        if blush:
            for s in (-1, 1):
                k = near(p, (blush[0] * s, blush[1], blush[2]), (blush[3], blush[3] * .75, .12)) * .62
                c = c * (1 - k) + hx('#f08a78') * k
        return np.clip(c, 0, 1)
    return f


def march(f, o, d):
    """Where a ray meets the surface, and the normal there."""
    o, d = np.array(o, float), np.array(d, float)
    d /= np.linalg.norm(d)
    t = 0.0
    for _ in range(90):
        v = float(f((o + d * t)[None])[0])
        if v < 4e-4:
            break
        t += v * .8
    p = o + d * t
    n = np.array([float(f((p + h)[None])[0] - f((p - h)[None])[0]) for h in np.eye(3) * .004])
    return p, n / (np.linalg.norm(n) + 1e-12)


def aim(g, p, n, lift=0.0):
    """Turn +Z of a prop towards the normal and stick it on at p."""
    n = np.asarray(n, float)
    x = np.cross([0, 1, 0], n)
    x = np.array([1.0, 0, 0]) if np.linalg.norm(x) < 1e-3 else x / np.linalg.norm(x)
    q = np.asarray(p, float) + n * lift
    return g.mat(np.stack([x, np.cross(n, x), n], 1)).move(*q)


def blot(f, cfn, x, y, r, col, amt=.6, sy=.72, seg=14, rings=3):
    """A soft round patch that follows the surface: blush, spots of fur, paint."""
    p0, n = march(f, (x, y, 1.6), (0, 0, -1))
    tx = np.cross([0, 1, 0], n)
    tx /= np.linalg.norm(tx)
    ty = np.cross(n, tx)
    V, N, K = [p0], [n], [1.0]
    for k in range(1, rings + 1):
        for j in range(seg):
            a = 2 * math.pi * j / seg
            q, m = march(f, p0 + (tx * math.cos(a) + ty * math.sin(a) * sy) * r * k / rings + n * .12, -n)
            V.append(q)
            N.append(m)
            t = k / rings
            K.append((1 - t * t * (3 - 2 * t)))
    V, N, K = np.array(V), np.array(N), np.array(K)[:, None] * amt
    F = [(0, 1 + j, 1 + (j + 1) % seg) for j in range(seg)]
    for k in range(1, rings):
        o, u = 1 + (k - 1) * seg, 1 + k * seg
        F += [(o + j, u + j, u + (j + 1) % seg, o + (j + 1) % seg) for j in range(seg)]
    return quads(V + N * .004, F, '#ffffff', normals=N, vcol=cfn(V) * (1 - K) + hx(col) * K)


def dots(f, spots, r, color, flat=.35):
    """Round dots stuck on a surface; spots are ray directions from a centre: (centre, [(yaw, pitch, size)])."""
    c, L = spots
    g = None
    for yaw, pit, k in L:
        a, b = math.radians(yaw), math.radians(pit)
        d = np.array([math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)])
        p, n = march(f, np.array(c) + d * 1.4, -d)
        e = aim(ball(r * k, color, 9, 5, sz=flat), p, n)
        g = e if g is None else g + e
    return g


def wear(f, region, out, lo, hi, res, color, cfn=None):
    """Clothing: the body blown up a little and cut to a region (region < 0 is kept)."""
    return sdf(lambda p: smax(f(p) - out, region(p), .012), lo, hi, res, color, cfn)


def arm(s, pts, r, color, hand, hr=.055, cuff=None):
    """Hangs from the shoulder at the origin. s = -1 left on the picture, 1 right."""
    p = [(s * x, y, z) for x, y, z in pts]
    g = tube(p, r, 8, P(color))
    g += ball(hr, P(hand), 9, 6, sy=.9, sz=1.08).move(p[-1][0], p[-1][1] - .015, p[-1][2] + .02)
    if cuff:
        a, b = np.array(p[-2]), np.array(p[-1])
        g += tube([a + (b - a) * .62, a + (b - a) * .86], (r[-1] if hasattr(r, '__len__') else r) * 1.22, 8, P(cuff), round_caps=False)
    return g


def feet(x, z, r, color, sz=1.4, y=.045):
    return join([ball(r, P(color), 9, 6, sy=.5, sz=sz).move(s * x, y, z) for s in (-1, 1)])


def gear(r=.1, t=.03, teeth=8, color='brass', hole=.32):
    a = []
    for i in range(teeth * 4):
        q = 2 * math.pi * (i + .5) / (teeth * 4)
        k = r if (i // 2) % 2 == 0 else r * .78
        a.append((math.cos(q) * k, math.sin(q) * k))
    g = extrude(a, t, P(color), b=0).gloss(.6)
    return g + cyl(r * hole, t * 1.5, dark(P(color), .3), 8, b=0).rx(90).move(0, 0, -t * .75)


def ring(R, r, color, seg=18, n=6):
    return torus(R, r, P(color), seg, n).gloss(.8)


# --- jeż Ignacy, zegarmistrz ---------------------------------------------------------------------------

def jez():
    def f(p):
        d = sd_ell(p, (0, .46, 0), (.355, .43, .33))
        d = smin(d, sd_ell(p, (0, .93, .05), (.285, .25, .265)), .12)
        return smin(d, sd_cap(p, (0, .885, .22), (0, .868, .425), .115, .05), .07)

    fur = coat('#7d5638', [('#f4dcb4', (0, .42, .30), (.31, .42, .26)), ('#f4dcb4', (0, .89, .26), (.24, .20, .25))])
    body = sdf(f, (-.45, 0, -.42), (.45, 1.28, .56), .070, cfn=fur) + blot(f, fur, -.170, .872, .085, '#f0806e') + blot(f, fur, .170, .872, .085, '#f0806e')
    # spikes over the back and the crown, cream at the tips
    spikes = []
    n = 210
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        a = i * 2.39996
        d = np.array([math.cos(a) * math.sqrt(1 - y * y), y, math.sin(a) * math.sqrt(1 - y * y)])
        for c, r, lo in (((0, .46, 0), (.355, .43, .33), .10), ((0, .93, .05), (.285, .25, .265), .02)):
            q = np.array(c) + d * np.array(r)
            if q[2] > lo - max(0, (q[1] - 1.05)) * -.55 or q[1] < .16 or float(f(q[None])[0]) < -.02:
                continue
            m = d / np.array(r)
            m /= np.linalg.norm(m)
            m = m + np.array([0, .28, -.18])
            m /= np.linalg.norm(m)
            L = .165 + .05 * hash3(q[None])[0]
            k = lathe([(.036, -.02), (.026, L * .55), (0, L)], 4, '#5c3d2a', ['#6b4830', '#efdcb6'], smooth=75)
            spikes.append(aim(k.rx(90), q, m))
    g = body + join(spikes)
    g += ball(.043, INK, 9, 6).move(0, .872, .478).gloss(1) + smile(f, .800, .046)
    for s in (-1, 1):
        g += ball(.075, '#7d5638', 9, 6, sz=.5).move(s * .205, 1.115, .125) + ball(.048, '#f0b49a', 8, 5, sz=.5).move(s * .203, 1.112, .150)
    # leather apron with a pocket of tools
    def bib(p):
        top = p[:, 1] - np.where(np.abs(p[:, 0]) < .19, .70, .50)
        return np.maximum(np.maximum(top, .10 - p[:, 1]), .30 * np.abs(p[:, 0]) - p[:, 2] + .04)
    g += wear(f, bib, .022, (-.48, .02, -.10), (.48, .80, .50), .040, '#a8643a')
    for s in (-1, 1):
        g += tube([march(f, (s * x, y, 1.2), (0, 0, -1))[0] + np.array([0, 0, .012]) for x, y in ((.175, .68), (.150, .735), (.105, .775))], .016, 5, '#8a4f2c')
    g += box(.26, .15, .035, '#8f532f', b=.012).rx(-4).move(0, .27, .352) + pencil(.24, .018, 'mustard').rz(8).move(-.06, .34, .372)
    g += tube([(.05, .34, .375), (.055, .46, .380)], .011, 5, P('tin')) + cyl(.022, .08, P('red'), 7, b=0).move(.055, .44, .380)
    # brass monocle on a chain, small things caught between the spikes
    ex, ey = .118, .985
    z = surf(f, ex, ey)
    g += ring(.078, .011, 'brass').ry(16).move(ex, ey, z + .032) + tube(spline([(ex + .075, ey - .02, z + .02), (.225, .84, .24), (.17, .66, .30), (.06, .60, .345)], 5), .0055, 4, P('brass'))
    g += gear(.085, .025, 8, 'brass').rx(-35).ry(150).move(.16, 1.22, -.16) + gear(.060, .022, 7, 'tin').rx(-20).ry(230).move(-.30, 1.02, -.16) + button(.065, .02, 'red', 2).rx(70).ry(200).move(-.12, .70, -.42)
    g += leaf(.24, .13, P('leaf'), n=4).rx(-30).ry(130).move(-.05, 1.27, -.02)
    g += feet(.155, .09, .095, '#c98f6a')
    # bow tie
    g += ball(.03, P('teal'), 7, 5).move(0, .735, .285) + join([ball(.055, P('teal'), 8, 5, sy=.75, sz=.45).move(s * .062, .737, .278) for s in (-1, 1)])
    A = [(0, 0, 0), (.07, -.10, .05), (.05, -.20, .15)]
    left = arm(-1, A, [.062, .055, .045], '#8c6241', '#f0c8a0')
    right = arm(1, A, [.062, .055, .045], '#8c6241', '#f0c8a0')
    # pocket watch dangling from one paw
    left += tube([(-.05, -.22, .18), (-.05, -.33, .20)], .006, 4, P('brass')) + cyl(.062, .026, P('brass'), 14, b=.006).rx(90).move(-.05, -.40, .19).gloss(.8) + cyl(.050, .006, '#fff7e2', 12, b=0).rx(90).move(-.05, -.40, .217) + box(.007, .034, .004, INK, b=0).move(-.05, -.40, .224)
    # the bench: a match box with a clock in pieces
    camp = box(1.10, .06, .56, P('wood_l'), b=.015).move(0, .46, 0) + join([box(.07, .46, .07, P('wood'), b=.01).move(x, 0, z) for x in (-.48, .48) for z in (-.21, .21)]) + box(.94, .16, .03, P('teal'), b=.008).move(0, .30, .27)
    camp += cyl(.23, .035, P('brass'), 20, b=.01).gloss(.7).move(-.24, .52, .02) + cyl(.205, .012, '#fff7e2', 20, b=0).move(-.24, .553, .02) + join([box(.012, .006, .035, INK, b=0).move(0, .567, .175).ry(a * 30).move(-.24, 0, .02) for a in range(12)])
    camp += box(.014, .006, .13, INK, b=0).move(0, .570, .06).ry(40).move(-.24, 0, .02) + box(.018, .006, .09, P('red'), b=0).move(0, .572, .04).ry(-75).move(-.24, 0, .02)
    camp += gear(.12, .03, 10, 'brass').rx(-90).move(.12, .54, .08) + gear(.08, .03, 8, 'tin').rx(-90).move(.27, .54, -.06) + gear(.055, .025, 7, 'copper' if 'copper' in PAL else 'orange').rx(-90).move(.20, .535, .18) + gear(.05, .02, 7, 'brass').rx(-90).move(.40, .53, .12)
    camp += tube(spline([(.42, .53, -.17), (.44, .74, -.17), (.36, .86, -.13), (.26, .86, -.08)], 5), .014, 5, P('iron')) + lathe([(.085, 0), (.045, .09), (.0, .10)], 10, P('mustard')).rx(20).move(.24, .76, -.05) + ball(.034, P('glow') if 'glow' in PAL else '#ffe6a0', 8, 5).glow(.95).move(.245, .775, -.045)
    camp += spool(.13, .24, 'teal').move(.02, 0, .52) + crate(.24, .18, 'brass', 'balls', 3).ry(14).move(-.52, 0, .46)
    return dict(jez=g, jez_e=eyes(f, .118, .985, .056), jez_l=left, jez_r=right, jez_camp=camp)


# --- ślimaczyca Walentyna, podróżniczka ----------------------------------------------------------------

def slimaczyca():
    def f(p):
        d = sd_cap(p, (0, .085, -.78), (0, .13, -.25), .035, .125)
        d = smin(d, sd_ell(p, (0, .135, .02), (.215, .135, .40)), .08)
        d = smin(d, sd_cap(p, (0, .24, .24), (0, .66, .40), .165, .135), .10)
        d = smin(d, sd_ell(p, (0, .86, .42), (.225, .205, .205)), .07)
        for s in (-1, 1):
            d = smin(d, sd_ell(p, (s * .105, .800, .50), (.105, .085, .10)), .05)
        return smax(d, -p[:, 1] + .005, .02)

    skin = coat('#eebf95', [('#fbe3c6', (0, .40, .52), (.15, .40, .20)), ('#fbe3c6', (0, .82, .55), (.17, .11, .14))], grain=.03)
    g = sdf(f, (-.36, -.02, -.90), (.36, 1.12, .72), .066, cfn=skin) + blot(f, skin, -.152, .812, .070, '#f0806e') + blot(f, skin, .152, .812, .070, '#f0806e')
    g = g.gloss(.12)
    g += ball(.024, '#d98072', 7, 5, sy=.75, sz=.7).move(0, .845, surf(f, 0, .845) + .004).gloss(.6) + smile(f, .800, .042)
    for s in (-1, 1):
        g += tube(spline([(s * .085, 1.02, .42), (s * .115, 1.17, .45), (s * .165, 1.27, .50)], 4), [.034, .031, .028, .026, .024, .022, .021, .020, .020], 7, '#eebf95').anim(SWAY, (s * .085, 1.0, .42), .55, .1 + .3 * (s > 0)) + ball(.042, '#f7d3ab', 9, 6).move(s * .168, 1.295, .505).anim(SWAY, (s * .085, 1.0, .42), .55, .1 + .3 * (s > 0))
    # headscarf with dots, knotted under the chin
    def scarf(p):
        d = sd_ell(p, (0, .875, .395), (.262, .243, .238))
        return smax(d, -(sd_ell(p, (0, .855, .60), (.198, .190, .25))), .03)
    g += sdf(scarf, (-.32, .60, .10), (.32, 1.16, .70), .050, '#d9483b')
    g += dots(scarf, ((0, .875, .395), [(0, 74, 1), (-42, 52, 1), (42, 52, 1), (-78, 20, 1), (78, 20, 1), (-95, 55, 1), (95, 55, 1), (180, 62, 1), (-140, 30, 1), (140, 30, 1), (180, 12, 1), (-110, -8, 1), (110, -8, 1), (-150, -18, 1), (150, -18, 1)]), .026, '#ffe9cf')
    g += ball(.034, '#c23a30', 7, 5).move(0, .665, .565) + join([ball(.062, '#d9483b', 8, 5, sx=.45, sz=.5).rz(s * 34).move(s * .048, .612, .565) for s in (-1, 1)])
    # the house on her back: a coiled shell, the round window sits in the middle of the coil
    cy, cz = .545, -.36
    def turn(p):
        """Where a point lies across the band of the coil: 0 and 1 are the seams."""
        y, z = p[:, 1] - cy, p[:, 2] - cz
        r = np.hypot(y, z) + 1e-5
        w = np.log(r / .47) / math.log(.55) - (np.arctan2(y, z) + .75) / (2 * math.pi)
        return w - np.floor(w), r
    def shell(p):
        u, r = turn(p)
        seam = np.exp(-(np.minimum(u, 1 - u) / .11) ** 2) * np.clip((r - .10) / .10, 0, 1)
        return sd_ell(p, (0, cy, cz), (.315, .435, .425)) + .034 * seam - .012
    def bands(p):
        u, r = turn(p)
        k = np.clip(np.minimum(u, 1 - u) / .20, 0, 1)[:, None]
        c = hx('#f0c28c') * (1 - np.clip(r / .42, 0, 1)[:, None]) + hx('#bd774c') * np.clip(r / .42, 0, 1)[:, None]
        return np.clip((hx('#874c33') * (1 - k) + c * k) * (1 + .05 * np.sin(np.arctan2(p[:, 1] - cy, p[:, 2] - cz) * 26))[:, None], 0, 1)
    g += sdf(shell, (-.42, .02, -.90), (.42, 1.08, .16), .052, cfn=bands).gloss(.35)
    for s in (-1, 1):
        g += window(.118, 'cream', .85).ry(s * 90).move(s * .318, cy, cz) + flowerbox(.26, 'wood', 3 + s, ('red', 'mustard', 'pink')).scale(.72).ry(s * 90).move(s * .315, cy - .235, cz)
    tiles = lathe([(.275, .0), (.285, .035), (.215, .10), (.225, .115), (.140, .185), (.150, .20), (.03, .29), (0, .30)], 16, P('red'), [P('red'), light(P('red'), .15), dark(P('red'), .12), P('red'), dark(P('red'), .12), P('red'), P('red')], smooth=30)
    g += tiles.move(0, .915, -.37) + ball(.030, P('mustard'), 7, 5).move(0, 1.225, -.37)
    g += cyl(.045, .19, '#b5533c', 8, b=.008).move(.15, .99, -.44) + cyl(.058, .03, '#8f3f2d', 8, b=0).move(.15, 1.17, -.44) + puffs(.15, 1.22, -.44, 3, .06)
    g += door(.24, .36, 'teal', 'cream', step=False).ry(180).move(0, .345, -.765) + box(.30, .05, .14, P('stone'), b=.01).move(0, .30, -.80) + box(.24, .05, .12, P('stone_d'), b=.01).move(0, .245, -.86)
    # camp: tea table, cups, suitcases
    camp = spool(.30, .34, 'cream', .9, 'wood').move(0, 0, 0) + cyl(.42, .035, P('cream'), 22, b=.01).move(0, .34, 0) + join([ball(.035, P('white'), 6, 4, sy=.3).move(math.cos(a) * .41, .372, math.sin(a) * .41) for a in np.linspace(0, 6.283, 17)[:-1]])
    pot = lathe([(.055, 0), (.115, .03), (.130, .10), (.095, .17), (.05, .19)], 14, P('sky')) + ball(.022, P('mustard'), 7, 5).move(0, .205, 0) + tube(spline([(.11, .07, 0), (.19, .10, 0), (.215, .18, 0)], 4), [.030, .026, .023, .020, .018, .017, .016, .015, .015], 6, P('sky')) + torus(.058, .013, P('sky'), 12, 5).move(-.135, .105, 0)
    camp += pot.move(-.10, .375, -.04) + puffs(.115, .60, -.04, 2, .05)
    for x, z, col in ((.18, .10, 'pink'), (.02, .24, 'mustard')):
        camp += cyl(.075, .012, P('white'), 12, b=0).move(x, .376, z) + lathe([(.026, 0), (.048, .02), (.055, .07)], 10, P(col)).move(x, .388, z) + cyl(.046, .004, '#a5612f', 10, b=0).move(x, .444, z)
    for i, (w, h, d, col, r) in enumerate(((.46, .20, .30, 'wood', 8), (.38, .17, .26, 'teal', -10), (.28, .13, .20, 'red', 16))):
        y = (0, .205, .38)[i]
        camp += (box(w, h, d, P(col), b=.025) + box(w * 1.01, h * 1.02, .035, dark(P(col), .25), b=0).move(0, 0, d * .27) + box(w * 1.01, h * 1.02, .035, dark(P(col), .25), b=0).move(0, 0, -d * .27) + box(.10, .022, .03, P('brass'), b=0).move(0, h * .55, d * .5)).ry(r).move(-.66, y, .02)
    return dict(slimaczyca=g, slimaczyca_e=eyes(f, .108, .912, .052), slimaczyca_camp=camp)


# --- kret Bonifacy, inżynier ----------------------------------------------------------------------------

def kret():
    def f(p):
        d = sd_ell(p, (0, .47, 0), (.40, .47, .36))
        d = smin(d, sd_ell(p, (0, .86, .06), (.305, .255, .275)), .14)
        return smin(d, sd_cap(p, (0, .80, .25), (0, .775, .47), .115, .058), .08)

    fur = coat('#6a5f7d', [('#9a8fb0', (0, .40, .34), (.29, .40, .24))], grain=.05)
    g = sdf(f, (-.48, 0, -.44), (.48, 1.18, .60), .070, cfn=fur) + blot(f, fur, -.215, .765, .085, '#e58a9c', .55) + blot(f, fur, .215, .765, .085, '#e58a9c', .55)
    g += ball(.062, '#f29a96', 10, 7, sy=.86).move(0, .785, .530).gloss(.7) + smile(f, .672, .060, .0085, '#3d3244')
    # whiskers
    for s in (-1, 1):
        for k, a in enumerate((.10, -.10)):
            g += tube([(s * .075, .775 - .02 * k, .44), (s * .23, .785 + a, .47)], .0045, 3, '#e6dff0', round_caps=False)
    # round spectacles
    for s in (-1, 1):
        z = surf(f, s * .118, .915)
        g += ring(.088, .012, 'brass', 18, 6).ry(s * 16).move(s * .122, .915, z + .040)
    g += tube([(-.036, .925, .335), (0, .938, .342), (.036, .925, .335)], .010, 5, P('brass'))
    # helmet with a lamp
    hel = lathe([(.332, 0), (.336, .025), (.302, .04), (.290, .12), (.215, .21), (.10, .255), (0, .265)], 20, '#f2b632', smooth=45).gloss(.35)
    hel += tube([(0, .05, .300), (0, .15, .262), (0, .225, .165), (0, .262, 0), (0, .225, -.165), (0, .15, -.262), (0, .05, -.300)], .026, 5, '#d99a1e')
    hel += cyl(.072, .06, P('iron'), 12, b=.01).rx(90).move(0, .115, .275) + ball(.056, '#fff0b8', 10, 6, sz=.5).glow(.95).move(0, .115, .335)
    g += hel.rx(-7).move(0, 1.005, .035)
    # belt with tools, rolled plans on the back
    g += torus(.396, .030, '#8a4f2c', 22, 6).rx(90).scale(1, 1.5, .92).move(0, .335, 0) + box(.10, .085, .03, P('brass'), b=.01).move(0, .295, .352).gloss(.7)
    g += box(.14, .13, .07, '#a8643a', b=.015).ry(38).move(.255, .235, .262) + tube([(.27, .33, .27), (.285, .47, .285)], .014, 5, P('wood_l')) + box(.10, .045, .045, P('tin'), b=.008).ry(38).move(.288, .455, .288)
    g += join([cyl(.050, .60, c, 10, b=.008).rz(28).move(x, .42, -.40) + cyl(.036, .008, '#cfe0ee', 8, b=0).move(0, .60, 0).rz(28).move(x, .42, -.40) for x, c in ((.12, '#f3ead2'), (-.02, '#7fb4d6'))])
    g += feet(.17, .11, .105, '#f0a6a0')
    # digging hands
    def paw(s):
        a = tube([(0, 0, 0), (s * .10, -.10, .06), (s * .12, -.20, .17)], [.080, .072, .060], 8, '#6a5f7d')
        h = ball(.105, '#f2a9a2', 11, 7, sx=1.05, sy=.62, sz=1.05)
        for k in range(4):
            q = math.radians(-36 + k * 24)
            h += tube([(math.sin(q) * .08, 0, math.cos(q) * .08), (math.sin(q) * .16, .012, math.cos(q) * .16)], [.025, .010], 5, '#fff3e4')
        return a + h.rx(28).move(s * .125, -.245, .235)
    # camp: a fresh mound with a ladder, a plan on a board, a shovel
    def mound(p):
        d = sd_ell(p, (0, -.06, 0), (.60, .42, .52))
        d = smin(d, sd_ell(p, (.40, -.03, .24), (.26, .17, .22)), .10) + (vnoise(p * 7) - .5) * .05
        d = smax(d, -sd_cap(p, (0, .15, .06), (0, .8, .06), .235), .05)
        return smax(d, -p[:, 1] + .0, .01)
    camp = sdf(mound, (-.75, -.06, -.65), (.75, .52, .65), .085, cfn=lambda p: np.clip(mix('#8a5a3a', '#a87148', .5) * (.80 + .45 * vnoise(p * 9)[:, None]), 0, 1))
    camp += cyl(.215, .01, '#2a1a16', 16, b=0).move(0, .13, .06).noao() + ladder(.62, .20).rx(-13).move(0, .10, .19)
    board = box(.62, .46, .03, P('wood_l'), b=.01) + box(.54, .38, .012, '#4f93c4', b=0).move(0, .04, .020)
    board += join([box(w, .010, .006, '#e7f3fb', b=0).move(x, y, .030) for x, y, w in ((-.08, .32, .26), (-.08, .20, .26), (.12, .14, .16), (.02, .10, .34))] + [box(.010, h, .006, '#e7f3fb', b=0).move(x, y, .030) for x, y, h in ((-.21, .20, .12), (.05, .20, .12), (.20, .14, .20))]) + ring(.05, .006, 'white', 12, 4).move(.13, .30, .030)
    camp += (board.rx(-14).move(0, .34, 0) + box(.04, .86, .04, P('wood'), b=0).rx(-14).move(-.25, 0, -.02) + box(.04, .86, .04, P('wood'), b=0).rx(-14).move(.25, 0, -.02) + box(.04, .66, .04, P('wood'), b=0).rx(20).move(0, 0, -.30)).ry(-24).move(.86, 0, -.18)
    camp += tube([(0, 0, 0), (.06, .74, 0)], .020, 6, P('wood_l')).move(-.62, .12, .28) + extrude([(-.08, 0), (0, -.20), (.08, 0)], .025, P('tin'), b=.005).gloss(.5).move(-.62, .14, .28)
    camp += lantern(.26, 'mustard').move(.50, .14, .40)
    return dict(kret=g, kret_e=eyes(f, .118, .915, .040), kret_l=paw(-1), kret_r=paw(1), kret_camp=camp)


# --- żaba Estera, śpiewaczka ----------------------------------------------------------------------------

def zaba():
    def f(p):
        d = sd_ell(p, (0, .34, -.02), (.36, .33, .31))
        d = smin(d, sd_ell(p, (0, .72, .05), (.385, .215, .285)), .11)
        for s in (-1, 1):
            d = smin(d, sd_ell(p, (s * .215, .905, .06), (.135, .13, .13)), .05)
            d = smin(d, sd_ell(p, (s * .33, .17, .02), (.135, .17, .23)), .05)
        return d

    skin = coat('#7cc04b', [('#f3f2c0', (0, .33, .28), (.25, .31, .16)), ('#dcecA0'.lower(), (0, .635, .30), (.30, .10, .12))], [('#5fa338', (.18, .60, -.28), (.10, .08, .1)), ('#5fa338', (-.20, .44, -.26), (.09, .11, .1)), ('#5fa338', (-.08, .84, -.16), (.09, .07, .1))], grain=.03)
    g = sdf(f, (-.54, -.02, -.42), (.54, 1.10, .44), .068, cfn=skin).gloss(.28) + blot(f, skin, -.262, .735, .080, '#f0907a', .75) + blot(f, skin, .262, .735, .080, '#f0907a', .75)
    # wide smile
    w = [(-.215, .700), (-.15, .668), (-.07, .652), (0, .648), (.07, .652), (.15, .668), (.215, .700)]
    g += tube([(x, y, surf(f, x, y) + .003) for x, y in w], .0085, 5, '#3f6b2a') + join([ball(.010, '#4f7f34', 5, 3).move(s * .035, .742, surf(f, s * .035, .742)) for s in (-1, 1)])
    # pearls, a bow with a flower, a shawl
    for a in np.linspace(-1.25, 1.25, 15):
        x, z = math.sin(a) * .315, math.cos(a) * .270
        g += ball(.026, '#fff8ee', 8, 6).gloss(1).move(x, .528 - .055 * math.cos(a), z + .015)
    bow = join([ball(.095, P('red'), 10, 7, sx=1.0, sy=.72, sz=.42).rz(s * 22).move(s * .092, 0, 0) for s in (-1, 1)]) + ball(.042, dark(P('red'), .15), 8, 5).move(0, 0, .02)
    g += bow.ry(-10).rz(-14).move(.10, 1.045, .06)
    def cape(p):
        edge = .30 + .10 * np.clip((p[:, 2] + .30) / .5, 0, 1) - np.abs(p[:, 0]) * .10
        return np.maximum(np.maximum(p[:, 1] - .585 - .03 * np.cos(p[:, 0] * 6), edge - p[:, 1]), p[:, 2] - .11 + np.abs(p[:, 0]) * .12)
    g += wear(f, cape, .030, (-.56, .14, -.46), (.56, .72, .30), .058, '#b493d6', lambda p: np.clip(hx('#b493d6') * (1 - .16 * (np.abs(p[:, 1:2] - .36) < .03)), 0, 1))
    for s in (-1, 1):   # long folded feet
        g += join([ball(.060, '#6fb240', 8, 5, sy=.45, sz=2.2).ry(s * 14 + k * 17).move(s * .325 + k * .055, .030, .185) for k in (-1, 0, 1)]).gloss(.28)
    def hand(s):
        a = tube([(0, 0, 0), (s * .075, -.13, .05), (s * .045, -.27, .13)], [.056, .048, .038], 8, '#7cc04b').gloss(.28)
        for k in (-1, 0, 1):
            a += tube([(s * .045, -.275, .135), (s * .045 + k * .046, -.315, .195)], .017, 5, '#7cc04b') + ball(.027, '#a8dc78', 7, 5).move(s * .045 + k * .049, -.318, .204)
        return a
    # camp: tin stage, bellflower microphone, flower gramophone, foot lights
    camp = lathe([(.62, 0), (.64, .02), (.61, .045), (.61, .15), (.64, .175), (.62, .19), (0, .19)], 28, P('tin'), [P('tin'), P('tin'), '#d9483b', P('tin'), P('tin'), '#e8e4da'], smooth=40).gloss(.35)
    for a in (-52, -18, 18, 52):
        q = math.radians(a)
        camp += cyl(.045, .05, P('iron'), 8, b=.005).move(math.sin(q) * .56, .19, math.cos(q) * .56) + ball(.036, '#ffeaa8', 8, 5).glow(.95).move(math.sin(q) * .56, .25, math.cos(q) * .56)
    mic = tube(spline([(0, 0, 0), (.02, .36, 0), (.0, .70, .02), (-.06, .80, .07)], 5), .015, 6, P('leaf_d') if 'leaf_d' in PAL else '#4f8a3a')
    bell = lathe([(.0, 0), (.045, .015), (.068, .06), (.082, .12), (.115, .165)], 10, '#8f7fe0', smooth=60) + ball(.022, P('mustard'), 6, 4).move(0, .15, 0)
    mic += bell.rx(125).move(-.06, .79, .075) + leaf(.20, .09, P('leaf'), n=4).ry(70).move(.012, .22, 0) + leaf(.17, .08, P('leaf'), n=4).ry(-110).move(.012, .34, 0)
    camp += mic.move(0, .19, .30)
    horn = lathe([(.02, 0), (.030, .10), (.060, .20), (.135, .29), (.225, .33)], 12, '#f0a03c', wob=lambda a, y: 1 + .10 * math.sin(a * 6) * min(max(y - .1, 0) * 5, 1), smooth=60)
    camp += box(.36, .18, .32, P('wood'), b=.02).move(-.86, 0, .02) + cyl(.13, .015, INK, 16, b=0).move(-.86, .18, .02) + cyl(.045, .018, P('red'), 10, b=0).move(-.86, .182, .02) + tube(spline([(-.98, .18, -.10), (-1.0, .34, -.12), (-.94, .42, -.06)], 4), .018, 6, P('brass')) + horn.rx(52).ry(28).move(-.94, .41, -.06)
    return dict(zaba=g, zaba_e=eyes(f, .218, .925, .082, turn=8), zaba_l=hand(-1), zaba_r=hand(1), zaba_camp=camp)


# --- wróbel Tymek, posłaniec ----------------------------------------------------------------------------

def wrobel():
    def f(p):
        d = sd_ell(p, (0, .52, -.02), (.315, .33, .35))
        d = smin(d, sd_ell(p, (0, .885, .075), (.255, .235, .245)), .12)
        return smin(d, sd_cap(p, (0, .46, -.30), (0, .56, -.50), .12, .05), .10)

    plume = coat('#9a6640', [('#efe4cc', (0, .42, .26), (.27, .32, .26)), ('#efe4cc', (.20, .84, .24), (.12, .11, .16)), ('#efe4cc', (-.20, .84, .24), (.12, .11, .16)), ('#7d6a5c', (0, 1.08, .02), (.17, .12, .22))], grain=.09)
    g = sdf(f, (-.42, .12, -.62), (.42, 1.18, .42), .068, cfn=plume)
    g += blot(f, plume, 0, .735, .115, '#3b2f33', .95, 1.0) + blot(f, plume, -.205, .815, .060, '#f0907a', .7) + blot(f, plume, .205, .815, .060, '#f0907a', .7)
    # beak, a little open: he is always talking
    z = surf(f, 0, .855)
    g += lathe([(.078, 0), (.052, .07), (0, .155)], 8, '#e8a53a', smooth=60).rx(96).scale(1, .62, 1).move(0, .862, z - .012) + lathe([(.056, 0), (.036, .045), (0, .100)], 8, '#c9832a', smooth=60).rx(112).scale(1, .55, 1).move(0, .826, z - .010)
    # tail feathers and legs
    for k, c in ((-1, '#7a4c30'), (1, '#7a4c30'), (0, '#8d5a39')):
        g += box(.085, .022, .34, c, b=.008, base=False).move(0, 0, -.17).ry(k * 13).rx(24).move(0, .55, -.46)
    for s in (-1, 1):
        g += tube([(s * .115, .24, .03), (s * .125, .12, .01), (s * .125, .02, .03)], .017, 5, '#c98236', round_caps=False)
        g += join([tube([(s * .125, .018, .03), (s * .125 + math.sin(a) * .10, .012, .03 + math.cos(a) * .10)], [.016, .010], 4, '#c98236') for a in (-.55, 0, .55, math.pi)])
    # postman's cap and the letter bag
    cap = lathe([(.215, 0), (.222, .07), (.262, .115), (.250, .145), (.10, .165), (0, .168)], 18, '#2f6d8f', ['#24506b', '#2f6d8f', '#3a7fa4', '#2f6d8f', '#2f6d8f'], smooth=40)
    cap += cyl(.036, .02, P('brass'), 10, b=.004).rx(90).move(0, .055, .215).gloss(.8) + dome(.20, .035, '#1f3f55', 14, 3).scale(1, 1, .78).rx(12).move(0, .012, .150)
    g += cap.rx(-9).rz(5).move(0, 1.055, .055)
    def strap(p):
        q = np.abs(p[:, 0] * .80 + (p[:, 1] - .56) * 1.0 - .02) - .035
        return np.maximum(q, .30 - p[:, 1])
    g += wear(f, strap, .016, (-.44, .20, -.42), (.44, .88, .42), .050, '#8a4f2c')
    bag = box(.30, .22, .12, '#b8703f', b=.03) + box(.31, .12, .13, '#9a5a30', b=.03).move(0, .105, .008) + cyl(.024, .012, P('brass'), 8, b=0).rx(90).move(0, .115, .074)
    bag += join([box(.20, .13, .008, c, b=0).rz(r).move(x, .17, zz) + extrude([(-.10, 0), (0, -.075), (.10, 0)], .004, dark(P('cream'), .12), b=0).rz(r).move(x, .30, zz + .006) for x, r, c, zz in ((-.03, 7, P('white'), -.012), (.04, -9, P('cream'), -.036))])
    g += bag.ry(62).rz(-4).move(.335, .30, .10)
    def wing(s):
        c0, c1 = '#8d5a39', '#5f3c29'
        w = ball(.15, c0, 11, 8, sx=.34, sy=1.35, sz=.86).move(s * .02, -.15, 0)
        w += join([ball(.055, c, 8, 5, sx=.36, sy=2.6, sz=.9).rx(-18 - k * 13).move(s * (.028 + .006 * k), -.24 + k * .028, -.045 - k * .055) for k, c in enumerate((c1, '#74492f', c1))])
        w += ball(.10, '#f3ead6', 8, 5, sx=.40, sy=.22, sz=1.05).move(s * .045, -.135, .0)
        return w
    # camp: parcels, a letter box on a post, a signpost
    def parcel(w, h, d, c, rib):
        return box(w, h, d, P(c), b=.012) + box(w * 1.02, h * 1.02, .022, P(rib), b=0) + box(.022, h * 1.02, d * 1.02, P(rib), b=0) + box(.07, .004, .055, P('white'), b=0).move(w * .28, h * 1.0, d * .27)
    camp = parcel(.46, .30, .38, 'sand', 'red').ry(12) + parcel(.32, .24, .30, 'paper', 'teal').ry(-16).move(.03, .30, 0) + parcel(.20, .16, .20, '#cda277', 'mustard').ry(24).move(-.01, .54, .01) + parcel(.30, .20, .26, 'paper', 'blue').ry(-28).move(.44, 0, .20)
    post = cyl(.035, .52, P('wood'), 8, b=0) + box(.30, .24, .24, P('red'), b=.03).move(0, .50, 0) + dome(.15, .10, P('red'), 14, 4).scale(1, 1, .80).move(0, .735, 0) + box(.18, .022, .02, INK, b=0).move(0, .645, .12) + box(.012, .20, .10, P('mustard'), b=0).move(.165, .62, .02)
    camp += post.ry(-10).move(-.55, 0, .02)
    sign = tube([(0, 0, 0), (.01, 1.20, 0)], .030, 7, P('wood'))
    for y, r, c, s in ((1.02, 14, 'teal', 1), (.82, -22, 'mustard', -1), (.62, 4, 'red', 1)):
        b = extrude([(-.06, 0), (.30, 0), (.38, .065), (.30, .13), (-.06, .13)], .028, P(c), b=.004) + box(.20, .018, .004, P('white'), b=0).move(.13, .055, .017)
        sign += (b if s > 0 else b.ry(180)).ry(r).move(0, y, .03)
    camp += sign.move(.72, 0, -.24)
    return dict(wrobel=g, wrobel_e=eyes(f, .112, .925, .052), wrobel_l=wing(-1), wrobel_r=wing(1), wrobel_camp=camp)


# --- mysz Rozalia, malarka ------------------------------------------------------------------------------

def mysz():
    def f(p):
        d = sd_ell(p, (0, .31, 0), (.225, .30, .205))
        d = smin(d, sd_ell(p, (0, .70, .035), (.222, .195, .200)), .09)
        return smin(d, sd_cap(p, (0, .665, .16), (0, .650, .315), .088, .036), .06)

    fur = coat('#93a7bd', [('#eef0f2', (0, .30, .20), (.16, .28, .16)), ('#eef0f2', (0, .635, .24), (.13, .075, .16))], grain=.05)
    g = sdf(f, (-.30, 0, -.26), (.30, .94, .40), .056, cfn=fur) + blot(f, fur, -.130, .652, .058, '#f0808a', .65) + blot(f, fur, .130, .652, .058, '#f0808a', .65)
    g += ball(.030, '#e8788a', 9, 6).move(0, .660, .352).gloss(.6) + smile(f, .605, .036, .0065)
    for s in (-1, 1):
        g += ball(.150, '#93a7bd', 14, 8, sz=.30).ry(s * 14).rz(-s * 10).move(s * .205, .905, -.03) + ball(.112, '#f6b8bd', 12, 7, sz=.30).ry(s * 14).rz(-s * 10).move(s * .207, .902, .002)
        for k in (0, 1):
            g += tube([(s * .045, .655 - .012 * k, .315), (s * .165, .672 - .055 * k, .320)], .0035, 3, '#f7f7fb', round_caps=False)
    g += tube(spline([(0, .09, -.17), (.10, .06, -.34), (.30, .08, -.42), (.42, .24, -.38), (.40, .44, -.34), (.47, .56, -.34)], 5), np.linspace(.030, .011, 26), 6, '#eea3a8')
    # painter's smock with stains, scarf, beret
    def smock(p):
        return np.maximum(p[:, 1] - .545, .12 + .02 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7) - p[:, 1])
    big = lambda p: f(p) - .026
    g += wear(f, smock, .030, (-.32, .04, -.30), (.32, .62, .32), .052, '#fbf1da')
    for x, y, r, c in ((-.10, .30, .040, 'red'), (.075, .235, .048, 'sky'), (.02, .40, .028, 'mustard'), (-.045, .195, .030, 'teal'), (.135, .37, .026, 'lav')):
        q, n = march(big, (x, y, 1.2), (0, 0, -1))
        g += aim(ball(r, P(c), 8, 4, sz=.22, sy=.85), q, n, .002)
    g += torus(.150, .038, P('berry'), 16, 6).rx(90).scale(1, .9, .98).move(0, .545, .012) + ball(.045, P('berry'), 7, 5, sx=.6, sz=.5).rz(20).move(.055, .475, .165) + ball(.030, dark(P('berry'), .1), 6, 4).move(.03, .525, .165)
    ber = ball(.205, P('berry'), 18, 8, sy=.36).move(0, .035, 0) + torus(.148, .022, dark(P('berry'), .22), 18, 6).rx(90) + tube([(0, .10, 0), (.012, .148, 0)], .012, 5, dark(P('berry'), .22))
    g += ber.rz(-15).rx(-10).move(.045, .885, .005)
    g += feet(.095, .075, .066, '#f0adb2', 1.6, .032)
    def limb(s):
        a = tube([(0, 0, 0), (s * .075, -.075, .05), (s * .060, -.135, .135)], [.042, .038, .030], 7, '#fbf1da') + ball(.037, '#f0b6bb', 8, 5).move(s * .058, -.148, .160)
        return a
    pal = [(.0, -.02), (.10, -.05), (.19, .0), (.20, .11), (.12, .185), (.0, .19), (-.09, .13), (-.075, .06), (-.03, .045)]
    plate = extrude(pal, .018, P('wood_l'), b=.004) + join([ball(r, P(c), 7, 4, sz=.5).move(x, y, .012) for x, y, r, c in ((.02, .145, .026, 'red'), (.095, .145, .025, 'mustard'), (.150, .09, .026, 'leaf'), (.140, .02, .024, 'sky'), (.070, .0, .022, 'lav'))])
    left = limb(-1) + plate.rx(-58).ry(-8).move(-.12, -.145, .205)
    brush = tube([(0, -.10, 0), (0, .17, 0)], [.011, .014], 6, P('mustard')) + cyl(.018, .05, P('tin'), 7, b=0).move(0, .17, 0) + lathe([(.017, 0), (.024, .03), (.013, .07), (0, .095)], 7, P('red'), smooth=60).move(0, .22, 0)
    right = limb(1) + brush.rx(28).rz(-12).move(.058, -.135, .175)
    # camp: easel with a picture of the town, jars, a stool
    cv = box(.66, .50, .035, '#fffaf0', b=.004) + box(.60, .20, .006, '#a9cd5f', b=0).move(0, .03, .018) + box(.60, .25, .006, '#a9d8ec', b=0).move(0, .225, .018)
    cv += cyl(.045, .008, P('mustard'), 12, b=0).rx(90).move(.20, .385, .020) + join([cyl(r, .010, c, 12, b=0).rx(90).move(x, y, .021) for x, y, r, c in ((-.20, .205, .075, '#7fb24a'), (-.10, .195, .06, '#93c25a'), (.25, .195, .055, '#7fb24a'))])
    cv += cyl(.072, .012, P('mustard'), 14, b=0).rx(90).move(.03, .22, .026) + cyl(.055, .006, '#fff8e8', 14, b=0).rx(90).move(.03, .22, .037) + box(.006, .034, .003, INK, b=0).move(.03, .22, .043)
    cv += join([box(.10, .075, .010, P(c), b=0).move(x, .095, .026) + extrude([(-.062, 0), (.062, 0), (0, .055)], .010, P(k), b=0).move(x, .17, .030) for x, c, k in ((-.17, 'cream', 'red'), (.17, 'sky', 'terra'))])
    legs = join([tube([(s * .25, 0, .10), (s * .05, 1.14, -.05)], .020, 6, P('wood')) for s in (-1, 1)]) + tube([(0, 0, -.38), (0, 1.02, -.04)], .020, 6, P('wood')) + box(.60, .035, .09, P('wood_l'), b=.006).move(0, .34, .075)
    camp = (legs + cv.rx(-8).move(0, .375, .085)).ry(-16)
    camp += (cyl(.15, .05, P('teal'), 14, b=.015).move(0, .26, 0) + join([tube([(math.cos(a) * .10, .26, math.sin(a) * .10), (math.cos(a) * .15, 0, math.sin(a) * .15)], .018, 5, P('wood_l')) for a in (.5, 2.6, 4.7)])).move(-.62, 0, .16)
    for x, z, c in ((.50, .28, 'red'), (.66, .16, 'sky'), (.60, .42, 'mustard')):
        camp += lathe([(.062, 0), (.068, .02), (.068, .10), (.058, .115), (.058, .13)], 10, '#dfeef0', smooth=40).move(x, 0, z).gloss(.5) + cyl(.056, .012, P(c), 10, b=0).move(x, .125, z)
    camp += tube([(.655, .12, .16), (.70, .38, .12)], .011, 5, P('mustard')) + ball(.022, P('teal'), 6, 4, sy=1.8).move(.704, .405, .116)
    return dict(mysz=g, mysz_e=eyes(f, .090, .742, .046), mysz_l=left, mysz_r=right, mysz_camp=camp)


# --- biedronka Kropka, mała zguba -----------------------------------------------------------------------

def biedronka():
    def f(p):
        d = sd_ell(p, (0, .215, .0), (.165, .195, .150))
        return smin(d, sd_ell(p, (0, .525, .025), (.215, .195, .190)), .05)

    face = coat('#33283a', [('#ffdcb8', (0, .500, .195), (.170, .140, .13))], grain=.02)
    g = sdf(f, (-.26, 0, -.22), (.26, .76, .26), .048, cfn=face).gloss(.2)
    g += blot(f, face, -.120, .462, .050, '#f0806e', .75) + blot(f, face, .120, .462, .050, '#f0806e', .75) + ball(.016, '#e8937d', 6, 4).move(0, .497, surf(f, 0, .497) + .004) + smile(f, .448, .030, .006)
    # red wing cases with dots, a seam down the middle
    back = lambda p: smax(sd_ell(p, (0, .245, -.045), (.262, .270, .225)), p[:, 2] - .035 - np.abs(p[:, 0]) * .18, .03)
    g += sdf(back, (-.32, -.06, -.32), (.32, .56, .12), .046, '#e0433a').gloss(.75)
    g += dots(back, ((0, .245, -.045), [(180, 46, .9), (152, 22, 1.15), (208, 22, 1.15), (118, 38, .9), (242, 38, .9), (112, -6, 1.0), (248, -6, 1.0), (156, -26, 1.05), (204, -26, 1.05)]), .042, '#33283a', .25)
    g += tube([march(back, (0, .245 + math.sin(a) * 1.2, -.045 - math.cos(a) * 1.2), (0, -math.sin(a), math.cos(a)))[0] for a in np.linspace(-.9, 1.25, 10)], .010, 5, '#33283a')
    for s in (-1, 1):
        ph = .1 + .35 * (s > 0)
        g += tube(spline([(s * .075, .690, .05), (s * .115, .800, .07), (s * .175, .850, .10)], 4), .011, 5, '#33283a').anim(SWAY, (s * .07, .69, .05), .7, ph) + ball(.034, '#e0433a', 8, 6).move(s * .182, .862, .105).anim(SWAY, (s * .07, .69, .05), .7, ph).gloss(.6)
        g += ball(.056, '#33283a', 8, 5, sy=.62, sz=1.35).move(s * .080, .034, .045)
    # a little yellow scarf
    g += torus(.150, .034, P('mustard'), 16, 6).rx(90).scale(1, .9, .95).move(0, .365, .012) + box(.062, .13, .022, P('mustard'), b=.006).rz(-10).move(.075, .235, .150)
    def limb(s):
        return tube([(0, 0, 0), (s * .060, -.055, .035), (s * .058, -.110, .085)], [.030, .028, .024], 6, '#33283a') + ball(.033, '#ffdcb8', 8, 5).move(s * .057, -.122, .100)
    # her umbrella is a leaf
    um = tube([(0, -.16, 0), (0, .48, 0)], .011, 5, P('leaf_d'))
    lf = lathe([(.30, -.09), (.245, -.015), (.14, .035), (0, .055)], 14, '#84b648', [light('#84b648', .1), '#84b648', dark('#84b648', .08)], wob=lambda a, y: 1 + .10 * math.cos(a * 5), smooth=60)
    lf2 = lathe([(0, .040), (.13, .022), (.235, -.028), (.29, -.10)], 14, '#6a9a3c', wob=lambda a, y: 1 + .10 * math.cos(a * 5), smooth=60)
    um += (lf + lf2).rz(-9).move(0, .47, 0)
    right = limb(1) + um.move(.058, -.105, .105)
    # camp: a tent of two leaves, a bundle on a stick, a wooden snail on wheels
    camp = None
    for s in (-1, 1):
        q = leaf(.98, .84, P('leaf') if s > 0 else '#94c255', .10, .10, 6, .9, .014).rx(0).move(0, 0, -.49)
        q = q.rz(-s * 56).move(s * .235, .37, -.02)
        camp = q if camp is None else camp + q
    camp += tube([(0, .72, -.52), (0, .73, .50)], .018, 6, P('wood')) + join([tube([(s * .30, 0, z), (0, .74, z * .96)], .016, 5, P('wood')) for s in (-1, 1) for z in (-.44, .44)])
    camp += box(.34, .05, .62, P('cream'), b=.02).move(0, 0, .0) + box(.32, .035, .40, P('sky'), b=.015).move(0, .05, .10) + ball(.075, P('white'), 8, 5, sy=.5, sx=1.5).move(0, .085, -.21)
    camp += tube([(.44, .02, .30), (.60, .52, .05)], .015, 5, P('wood_d')) + ball(.115, P('red'), 11, 8, sy=.92).move(.60, .43, .10) + join([aim(ball(.018, P('white'), 6, 4, sz=.4), (.60 + .115 * math.sin(a) * math.cos(b), .43 + .106 * math.sin(b), .10 + .115 * math.cos(a) * math.cos(b)), (math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b))) for a, b in ((0, 0), (1.1, .4), (-1.1, .4), (.5, -.7), (-.6, -.6), (2.0, -.2), (-2.0, -.1), (0, .9), (3.1, .2))]) + ball(.040, P('red'), 7, 5, sy=.7).move(.60, .535, .08)
    toy = box(.20, .035, .10, P('wood_l'), b=.01).move(0, .035, 0) + join([cyl(.035, .022, P('red'), 10, b=0).rx(90).move(x, .035, z) for x in (-.06, .06) for z in (-.065, .043)]) + ball(.062, P('teal'), 11, 7, sz=.6).move(-.02, .115, 0) + torus(.034, .008, P('mustard'), 12, 4).move(-.02, .115, .034) + tube([(.04, .07, 0), (.09, .095, 0), (.10, .150, 0)], .020, 6, P('cream')) + tube([(.105, .05, 0), (.22, .012, .03), (.34, .012, -.01)], .005, 4, P('red'))
    camp += toy.ry(-24).move(-.50, 0, .42)
    return dict(biedronka=g, biedronka_e=eyes(f, .078, .545, .050), biedronka_l=limb(-1), biedronka_r=right, biedronka_camp=camp)


# --- wiewiórka Ruda, kupcowa ----------------------------------------------------------------------------

def wiewiorka():
    def f(p):
        d = sd_ell(p, (0, .40, 0), (.275, .39, .255))
        d = smin(d, sd_ell(p, (0, .885, .06), (.245, .215, .220)), .11)
        d = smin(d, sd_cap(p, (0, .845, .20), (0, .832, .325), .100, .050), .06)
        for s in (-1, 1):
            d = smin(d, sd_ell(p, (s * .175, .17, .07), (.125, .17, .175)), .05)
        return d

    fur = coat('#cf6a30', [('#fbe6c8', (0, .38, .26), (.19, .36, .20)), ('#fbe6c8', (0, .805, .26), (.155, .095, .17))], grain=.07)
    g = sdf(f, (-.38, 0, -.32), (.38, 1.16, .42), .064, cfn=fur) + blot(f, fur, -.150, .838, .066, '#ee7a68', .7) + blot(f, fur, .150, .838, .066, '#ee7a68', .7)
    g += ball(.031, '#5a3230', 9, 6, sy=.8).move(0, .862, .362).gloss(.8) + smile(f, .782, .042)
    for s in (-1, 1):
        ear = lathe([(.070, 0), (.078, .06), (.058, .15), (.018, .24)], 9, '#cf6a30', smooth=70).scale(1, 1, .55) + lathe([(.046, .02), (.050, .06), (.034, .14), (.0, .19)], 8, '#f6c9a8', smooth=70).scale(1, 1, .40).move(0, 0, .022)
        ear += join([tube([(0, .20, 0), (x, .33 + .02 * k, -.01)], [.020, .002], 4, '#a94e22', round_caps=False) for k, x in enumerate((-.030, .0, .030))])
        g += ear.rz(-s * 17).rx(-8).move(s * .150, 1.035, .02)
    # the tail: taller than she is
    P0 = spline([(0, .13, -.22), (0, .20, -.50), (0, .55, -.66), (0, .98, -.60), (0, 1.28, -.44), (0, 1.36, -.66), (0, 1.22, -.80)], 3)
    R0 = np.interp(np.linspace(0, 1, len(P0)), [0, .18, .45, .70, .88, 1], [.09, .17, .235, .225, .155, .07])
    def tail(p):
        d = np.full(len(p), 9.0)
        for i in range(len(P0) - 1):
            d = np.minimum(d, sd_cap(p * np.array([1, 1, 1.0]), P0[i], P0[i + 1], R0[i], R0[i + 1])) if i == 0 else smin(d, sd_cap(p, P0[i], P0[i + 1], R0[i], R0[i + 1]), .03)
        return d + (vnoise(p * 9) - .5) * .035
    def furry(p):
        t = np.argmin(np.linalg.norm(p[:, None] - P0[None], axis=2), 1) / (len(P0) - 1)
        k = np.clip((t - .58) / .34, 0, 1)[:, None]
        side = np.clip((np.abs(p[:, 0:1]) - .06) / .16, 0, 1)
        c = hx('#c4602a') * (1 - k) + hx('#f3b06a') * k
        return np.clip(c * (.88 + .16 * side) * (1 + (vnoise(p * 21) - .5)[:, None] * .16), 0, 1)
    g += sdf(tail, (-.32, -.02, -1.08), (.32, 1.62, -.10), .082, cfn=furry)
    # green vest, buttons, a coin purse, a pencil behind the ear
    def vest(p):
        open_ = .055 + np.clip(p[:, 1] - .38, 0, 1) * .34
        return np.maximum(np.maximum(p[:, 1] - .660, .235 - p[:, 1]), np.where(p[:, 2] > 0, open_ - np.abs(p[:, 0]), -.1))
    g += wear(f, vest, .024, (-.42, .14, -.36), (.42, .76, .40), .054, '#4f8f5a')
    big = lambda p: f(p) - .024
    for y in (.30, .39, .48):
        q, n = march(big, (.115 + (y - .30) * .22, y, 1.2), (0, 0, -1))
        g += aim(cyl(.020, .014, P('brass'), 8, b=.004).rx(90), q, n, -.002).gloss(.8)
    g += torus(.272, .020, '#8a4f2c', 20, 5).rx(90).scale(1, 1.4, .98).move(0, .250, .012)
    purse = ball(.078, '#a8643a', 10, 7, sy=.95, sz=.75).move(0, -.06, 0) + torus(.040, .012, P('brass'), 10, 4).rx(90).move(0, .012, 0) + join([cyl(.030, .010, P('gold'), 9, b=0).rx(70).rz(r).move(x, .030, .012) for x, r in ((-.018, 10), (.020, -14))])
    g += purse.move(-.205, .215, .205)
    g += pencil(.26, .015, 'mustard', False).rx(74).rz(6).move(.215, 1.005, -.09)
    g += feet(.150, .165, .085, '#a94e22', 1.9, .038)
    A = [(0, 0, 0), (.070, -.095, .045), (.040, -.165, .150)]
    left = arm(-1, A, [.052, .048, .038], '#cf6a30', '#f2c39c', .045)
    nut = ball(.082, '#b9793f', 12, 9, sy=1.08) + ball(.050, '#e2bf8c', 9, 4, sy=.45).move(0, .070, 0)
    left += nut.gloss(.5).rx(20).move(-.030, -.150, .245)
    right = arm(1, A, [.052, .048, .038], '#cf6a30', '#f2c39c', .045)
    # camp: a match box turned into a stall, scales, nuts, an awning on two pencils
    camp = box(1.14, .40, .44, P('sky'), b=.015).move(0, 0, 0) + box(1.06, .06, .46, P('wood_l'), b=.012).move(0, .40, .0) + box(1.145, .30, .012, '#d9483b', b=0).move(0, .05, .222) + star5(.095).move(0, .20, .236) + box(.10, .30, .446, '#7a4d35', b=0).move(-.525, .05, 0) + box(.10, .30, .446, '#7a4d35', b=0).move(.525, .05, 0)
    camp += join([pencil(1.42, .032, c).move(x, .0, -.26) for x, c in ((-.60, 'mustard'), (.60, 'teal'))]) + awning(1.36, .62, .20, ('leaf', 'cream'), 8).move(0, 1.12, -.26)
    camp += join([crate(.26, .13, c, k, sd).move(x, .46, z) for x, z, c, k, sd in ((-.36, .02, '#b9793f', 'balls', 1), (-.07, .06, 'orange', 'balls', 5))])
    sc = cyl(.075, .025, P('brass'), 12, b=.005) + tube([(0, .02, 0), (0, .30, 0)], .012, 6, P('brass')) + tube([(-.15, .285, 0), (0, .30, 0), (.15, .315, 0)], .010, 5, P('brass'))
    for x, y in ((-.15, .285), (.15, .315)):
        sc += join([tube([(x, y, 0), (x + dx, y - .15, dz)], .0035, 3, P('brass'), round_caps=False) for dx, dz in ((-.055, 0), (.055, 0), (0, .055))]) + lathe([(0, 0), (.045, .004), (.072, .026)], 12, P('brass')).move(x, y - .165, 0) + lathe([(.072, .026), (.045, .010), (0, .006)], 12, dark(P('brass'), .15)).move(x, y - .165, 0)
    sc += ball(.030, '#b9793f', 7, 5).move(-.16, .145, 0) + ball(.030, '#b9793f', 7, 5).move(-.13, .145, .025) + cyl(.028, .02, P('gold'), 9, b=0).move(.15, .170, 0)
    camp += sc.gloss(.6).move(.31, .46, .0) + sack(.17, 'paper', '#b9793f', 4, False).move(.80, 0, .18) + acorn_cap(.10, .07, '#8d6238', 3, 9, 2).move(.98, .0, .34)
    return dict(wiewiorka=g, wiewiorka_e=eyes(f, .102, .930, .054), wiewiorka_l=left, wiewiorka_r=right, wiewiorka_camp=camp)


def star5(r):
    pts = [(math.sin(i * math.pi / 5) * (r if i % 2 == 0 else r * .46), math.cos(i * math.pi / 5) * (r if i % 2 == 0 else r * .46)) for i in range(10)]
    return extrude(pts[::-1], .012, P('cream'), b=0)


@model('guests', 'guests', ground=False, dist=.7, paint=False, maxlen=0, floor=.30)
def guests():
    D = {}
    for fn in (jez, slimaczyca, kret, zaba, wrobel, mysz, biedronka, wiewiorka):
        D.update(fn())
    return D
