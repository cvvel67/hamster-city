"""The wind-up toys: six tin helpers with a brass key. Each has a body, up to two parts that the game turns around
their joints (_a, _b) and data/toys.json says where those joints are. Keys and wheels turn in the shader; they are
wound the other way round, because a toy that runs is drawn with fx.z = 2 (backwards and without snow)."""
from hc.kit import *
import numpy as np
from hc.registry import model
from .civic import disc
from .works import key, star
from .feasts import bloom

TAU = 2 * math.pi


def eye(r=.07, look=0.0):
    """A painted tin eye: a white plate, a big pupil, one spark."""
    return ball(r, P('white'), 12, 8, sz=.42).gloss(.9) + ball(r * .66, P('ink'), 10, 6, sz=.5).move(look, -r * .04, r * .26).gloss(1) + ball(r * .20, '#ffffff', 6, 4, sz=.5).move(look + r * .22, r * .24, r * .56)


def eyes(x, y, z, r=.07, turn=22, look=0.0):
    return join([eye(r, -s * look).ry(s * turn).move(s * x, y, z) for s in (-1, 1)])


def wheel(r, w, x, z, color='red', hub='gold'):
    g = disc(r, w, color, 16, .01) + disc(r * .52, .012, 'cream', 12, 0).move(0, 0, w) + disc(r * .24, .016, hub, 8, 0).move(0, 0, w + .01)
    return g.ry(90 if x > 0 else -90).move(x, r, z).anim(SPIN_X, (x, r, z), -.9 / r * .22)


def seam(prof, color, y=0.0, z=0.0, grow=1.02, t=.022):
    """The folded edge where the two halves of the tin meet; prof is a (radius, length) outline along Z."""
    top = [(b, a * grow) for a, b in prof]
    pts = [(b, -a) for b, a in top] + [(b, a) for b, a in reversed(top)]
    out = []
    for p in pts:
        if not out or abs(p[0] - out[-1][0]) + abs(p[1] - out[-1][1]) > 1e-5:
            out.append(p)
    if abs(out[0][0] - out[-1][0]) + abs(out[0][1] - out[-1][1]) < 1e-5:
        out.pop()
    a = sum(out[i][0] * out[(i + 1) % len(out)][1] - out[(i + 1) % len(out)][0] * out[i][1] for i in range(len(out)))
    if a < 0:
        out.reverse()
    return extrude(out, t, P(color), b=0).ry(-90).move(0, y, z).gloss(.8)


def coil(p, q, r, turns, w=.018, color='tin', seg=10):
    """A spring from p to q."""
    p, q = np.array(p, float), np.array(q, float)
    d = q - p
    L = np.linalg.norm(d)
    d = d / L
    u = np.cross(d, [0, 0, 1.0]) if abs(d[2]) < .9 else np.cross(d, [0, 1.0, 0])
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    n = int(turns * seg)
    pts = [p + d * L * i / n + (u * math.cos(TAU * i / seg) + v * math.sin(TAU * i / seg)) * r for i in range(n + 1)]
    return tube([tuple(x) for x in pts], w, 5, P(color), round_caps=False).gloss(1)


def smile(w, y, z, drop=.03, r=.010, color='ink'):
    return tube([(-w, y, z - w * .30), (-w * .5, y - drop * .8, z - w * .06), (0, y - drop, z), (w * .5, y - drop * .8, z - w * .06), (w, y, z - w * .30)], r, 5, P(color))


def dots(pts, r, color, sz=.35):
    return join([ball(r, P(color), 8, 5, sz=sz).move(*p).gloss(.8) for p in pts])


@model('toys', 'toys', maxlen=.35, dist=.9)
def toys():
    D = {}
    # the mouse that finds what others have lost
    pr = [(0, -.46), (.12, -.445), (.215, -.37), (.275, -.22), (.285, -.05), (.25, .14), (.175, .32), (.085, .46), (0, .515)]
    m = lathe(pr, 22, P('lav'), smooth=80).rx(90).scale(1, .96, 1).move(0, .34, 0).gloss(.9)
    m += seam(pr, 'plum', .34, 0, 1.03)
    m += ball(.052, P('rose'), 10, 7).move(0, .345, .53).gloss(1) + eyes(.125, .43, .325, .062, 34)
    m += join([(disc(.165, .035, 'lav', 18, .012) + disc(.118, .012, 'pink', 16, 0).move(0, 0, .035)).rx(-14).ry(s * 20).move(s * .205, .60, .06).gloss(.8) for s in (-1, 1)])
    m += join([tube([(s * .05, .345 + k * .018, .47), (s * .16, .345 + k * .055, .50), (s * .27, .33 + k * .085, .46)], .0065, 4, P('ink'), round_caps=False) for s in (-1, 1) for k in (-1, 0, 1)])
    m += join([bloom(.070, 'mustard', 'red').rx(90).ry(s * 90).move(s * .272, .37, -.06) for s in (-1, 1)]) + dots([(s * .27, .42, -.21) for s in (-1, 1)] + [(s * .265, .29, .11) for s in (-1, 1)], .017, 'cream', 1)
    m += wheel(.125, .05, .225, -.16, 'plum') + wheel(.125, .05, -.225, -.16, 'plum') + wheel(.075, .05, .095, .27, 'plum') + wheel(.075, .05, -.095, .27, 'plum')
    # a basket for the finds
    m += lathe([(.115, 0), (.135, .02), (.155, .12), (.165, .125), (.165, .150), (.145, .150), (.13, .05), (0, .045)], 14, P('straw'), cols=[P('wood_l'), P('straw'), P('wood_l'), P('wood_l'), P('wood_l'), P('bark'), P('bark')], smooth=30).move(0, .585, -.15)
    m += tube([(-.155, .72, -.15), (-.11, .87, -.15), (0, .925, -.15), (.11, .87, -.15), (.155, .72, -.15)], .013, 5, P('wood'))
    m += key(.95).ry(90).move(0, .44, -.40).anim(SPIN_Z, (0, .44, -.40), -3.0)
    D['mouse'] = m
    D['mouse_a'] = coil((0, 0, 0), (0, .03, -.26), .038, 6, .010, 'brass', 8) + tube(spline([(0, .03, -.26), (.02, .05, -.36), (.09, .11, -.43), (.15, .21, -.40), (.12, .30, -.34), (.06, .31, -.36)], 4), .016, 6, P('rose'))
    # the frog that cuts ribbons, on a spring
    f = lathe([(.0, 0), (.27, 0), (.285, .02), (.27, .055), (.10, .075), (0, .075)], 20, P('red'), cols=[P('red'), P('red'), P('gold'), P('red'), P('red')], smooth=30).gloss(.9)
    f += coil((0, .06, 0), (0, .28, 0), .150, 3.0, .024, 'tin', 12)
    D['frog_base'] = f
    # (the whole frog sits .15 higher than drawn here, on top of the spring)
    b = ball(.33, P('leaf'), 22, 14, sy=.80, sz=.98).move(0, .27, 0).gloss(.9) + ball(.285, P('cream'), 20, 12, sy=.72, sz=.82).move(0, .215, .085).gloss(.8)
    b += join([ball(.115, P('leaf'), 14, 9).move(s * .165, .525, .115).gloss(.9) + eye(.088).ry(s * 12).rx(-6).move(s * .170, .540, .185) for s in (-1, 1)])
    b += smile(.17, .325, .345, .045, .012) + dots([(s * .215, .345, .235) for s in (-1, 1)], .030, 'pink', .5)
    b += dots([(-.10, .515, -.13), (.06, .50, -.20), (.17, .44, -.17), (-.21, .42, -.13)], .036, 'leaf_d', 1)
    b += join([(ball(.125, P('leaf'), 12, 8, sy=.75, sz=1.25).move(s * .285, .145, -.03) + ball(.10, P('mustard'), 10, 6, sy=.28, sz=1.35).move(s * .335, .045, .13)).gloss(.9) for s in (-1, 1)])
    b += join([tube([(s * .25, .24, .20), (s * .20, .18, .33), (s * .085, .20, .425)], [.045, .038, .034], 7, P('leaf')).gloss(.9) + ball(.045, P('mustard'), 8, 6).move(s * .075, .205, .435) for s in (-1, 1)])
    b += key(1.0).ry(90).move(0, .33, -.29).anim(SPIN_Z, (0, .33, -.29), -3.0)
    D['frog'] = b.move(0, .15, 0)
    for n, s in (('frog_a', 1), ('frog_b', -1)):
        bl = extrude([(-.024, -.02), (.030, 0), (.012, .33), (0, .36), (-.020, .30)], .016, P('tin'), b=.004).gloss(1)
        D[n] = (bl + torus(.058, .017, P('red'), 14, 6).move(-.040, -.115, 0).gloss(1) + tube([(0, 0, 0), (-.018, -.06, 0)], .017, 5, P('red'))).move(0, 0, s * .010) + (disc(.017, .02, 'gold', 8, 0).move(0, 0, .02) if s > 0 else tube([(0, 0, -.02), (0, 0, -.01)], .012, 5, P('gold')))
        if s < 0:
            D[n] = D[n].flipx()
    # the duck that takes the letters
    d = ball(.335, P('cream'), 22, 14, sy=.80, sz=1.16).move(0, .385, -.03).gloss(.9)
    d += lathe([(.15, 0), (.115, .10), (.065, .20), (0, .30)], 14, P('cream'), cols=[P('cream'), P('mustard'), P('blue')], smooth=60).scale(1, 1, .50).rx(-38).move(0, .52, -.30).gloss(.9)
    d += ball(.215, P('cream'), 20, 13).move(0, .815, .175).gloss(.9) + lathe([(.185, 0), (.150, .09), (.155, .20)], 16, P('cream'), smooth=60).move(0, .555, .145).gloss(.8)
    d += lathe([(.205, 0), (.215, .022), (.205, .048)], 18, P('blue'), smooth=40).rx(8).move(0, .585, .145).gloss(.9)
    d += (ball(.115, P('orange'), 14, 8, sy=.26, sz=1.25).move(0, .795, .405) + ball(.095, P('orange'), 12, 7, sy=.22, sz=1.1).move(0, .752, .385)).gloss(.9) + eyes(.118, .865, .315, .056, 30)
    d += lathe([(.185, 0), (.190, .03), (.180, .075), (.215, .125), (.19, .165), (0, .175)], 18, P('blue'), cols=[P('navy'), P('navy'), P('blue'), P('blue'), P('blue')], smooth=40).rx(-7).move(0, .930, .150).gloss(.7)
    d += ball(.15, P('navy'), 12, 6, sy=.10, sz=.75).rx(10).move(0, .945, .315).gloss(1) + star(.045, .012, 'gold').move(0, 1.015, .345).gloss(1)
    d += tube([(-.19, .60, .20), (.02, .50, .33), (.24, .38, .20), (.335, .34, -.02)], .018, 5, P('bark'), round_caps=False) + (box(.075, .20, .27, P('wood_d'), b=.02) + box(.02, .10, .275, P('bark'), b=.008).move(.036, .10, 0) + ball(.018, P('gold'), 6, 4).move(.05, .105, 0) + box(.012, .10, .17, P('white'), b=0).ry(4).move(-.005, .13, -.01)).move(.365, .20, -.05)
    d += join([(ball(.095, P('orange'), 12, 6, sy=.25, sz=1.35).move(s * .145, .028, .075) + tube([(s * .14, .05, .02), (s * .14, .17, 0)], .026, 6, P('orange'))).gloss(.9) for s in (-1, 1)])
    d += key(1.05).rz(90).move(0, .640, -.16).anim(SPIN_Y, (0, .640, -.16), -3.0)
    D['duck'] = d
    for n, s in (('duck_a', 1), ('duck_b', -1)):
        w = ball(.20, P('cream'), 14, 8, sx=.24, sy=.62, sz=1.10).move(s * .02, -.05, -.10) + join([ball(.085, P(c), 10, 6, sx=.30, sy=.55, sz=1.15).move(s * .028, -.075 - .032 * k, -.215 - .030 * k) for k, c in enumerate(('blue', 'mustard'))])
        D[n] = w.gloss(.9)
    env = box(.27, .165, .014, P('white'), b=.004, base=False) + tube([(-.125, .070, .010), (0, -.012, .012), (.125, .070, .010)], .0055, 4, P('stone_d'), round_caps=False) + disc(.026, .012, 'red', 10, 0).move(0, -.012, .007)
    D['duck_x'] = env.gloss(.2)
    # the crab that loads the boat, always sideways
    c = ball(.40, P('red'), 24, 14, sy=.56, sz=.80).move(0, .335, 0).gloss(.95) + ball(.36, P('cream'), 20, 10, sy=.44, sz=.80).move(0, .265, .035).gloss(.8)
    c += seam([(0, -.41), (.10, -.395), (.17, -.33), (.215, -.18), (.225, 0), (.215, .18), (.17, .33), (.10, .395), (0, .41)], 'berry', .335, 0, 1.02).ry(90)
    c += dots([(-.17, .525, -.05), (.05, .555, -.10), (.20, .505, -.02), (-.04, .55, .07)], .036, 'orange', .9) + smile(.13, .325, .335, .04, .011)
    c += join([tube([(s * .125, .48, .20), (s * .135, .60, .235)], .024, 6, P('red')) + ball(.072, P('red'), 12, 8).move(s * .137, .655, .235).gloss(.9) + eye(.064).ry(s * 8).move(s * .137, .665, .285) for s in (-1, 1)])
    for s in (-1, 1):
        for k, z in enumerate((-.20, -.02, .16)):
            q = tube([(s * .30, .28, z), (s * .47, .33 - k * .01, z * 1.25), (s * .55, .03, z * 1.55)], [.034, .030, .016], 6, P('red')).gloss(.9)
            c += q.anim(ROCK_Z, (s * .30, .28, z), .16 * s, (.0, .33, .66)[k])
    c += (lathe([(.075, 0), (.080, .03), (.095, .045), (.078, .07), (0, .078)], 14, P('white'), cols=[P('blue'), P('white'), P('white'), P('white')], smooth=40) + ball(.016, P('red'), 6, 4).move(0, .085, 0)).rz(-14).move(.155, .715, .225)
    c += key(1.0).ry(90).move(0, .40, -.30).anim(SPIN_Z, (0, .40, -.30), -3.0)
    D['crab'] = c
    for n, s in (('crab_a', 1), ('crab_b', -1)):
        a = tube([(0, 0, 0), (.11, .03, .06), (.14, .10, .13)], [.050, .042, .040], 7, P('red'))
        jaw = lambda k: extrude([(0, 0), (.06, -.02), (.125, .05), (.13, .15), (.085, .235), (.080, .13), (.045, .075), (0, .07)], .075, P('red'), b=.018, seg=2).rz(k)
        a += (jaw(16) + jaw(16).flipx().scale(.82, .92, 1) + ball(.030, P('gold'), 8, 5).move(0, .03, .045)).ry(-18).move(.145, .13, .15)
        D[n] = (a if s > 0 else a.flipx()).gloss(.95)
    # the elephant with a watering can for a trunk
    e = ball(.34, P('sky'), 24, 15, sy=.92, sz=1.14).move(0, .500, -.06).gloss(.9) + ball(.250, P('sky'), 20, 13, sz=.95).move(0, .715, .320).gloss(.9)
    e += join([(ball(.20, P('sky'), 16, 10, sx=.98, sy=1.05, sz=.20) + ball(.148, P('pink'), 14, 8, sx=.98, sy=1.05, sz=.20).move(0, -.006, .026)).ry(s * -26).move(s * .315, .755, .235).anim(ROCK_Z, (s * .20, .755, .235), .10 * s, .1).gloss(.8) for s in (-1, 1)])
    e += eyes(.125, .800, .525, .052, 24) + join([tube([(s * .115, .600, .505), (s * .135, .545, .585), (s * .130, .560, .640)], [.025, .021, .010], 6, P('white')).gloss(1) for s in (-1, 1)])
    e += join([cyl(.090, .20, P('sky'), 12, b=.02).move(s * .175, .10, z).gloss(.8) + wheel(.092, .055, s * .175, z, 'red') for s in (-1, 1) for z in (-.27, .16)])
    # the blanket: a bent strip with a golden hem
    bl = []
    for r, col, z0, z1 in ((.350, 'gold', -.285, .115), (.358, 'red', -.255, .085)):
        a = np.linspace(-1.18, 1.18, 15)
        V = [(math.sin(q) * r * 1.0, .500 + math.cos(q) * r * .93, z) for q in a for z in (z0, z1)]
        F = [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(14)]
        bl.append(quads(V, F, P(col), smooth=70))
    e += join(bl).gloss(.5) + join([star(.080, .012, 'gold').ry(s * 90).rz(s * 40).move(s * .281, .721, -.085) for s in (-1, 1)]).gloss(1)
    e += tube([(0, .60, -.43), (.015, .50, -.485), (.03, .40, -.475)], [.018, .015, .013], 5, P('sky')) + ball(.030, P('ink'), 7, 5).move(.032, .385, -.475)
    e += lathe([(.085, 0), (.095, .02), (.080, .055), (.10, .07), (.06, .115), (0, .125)], 14, P('mustard'), cols=[P('gold'), P('red'), P('gold'), P('mustard'), P('mustard')], smooth=40).rx(-6).move(0, .945, .295).gloss(.9) + ball(.020, P('red'), 7, 5).move(0, 1.075, .283)
    e += key(1.05).move(.335, .470, -.09).anim(SPIN_X, (.335, .470, -.09), -3.0)
    D['elephant'] = e
    tr = tube([(0, 0, 0), (0, -.03, .10), (0, -.10, .18), (0, -.11, .27), (0, -.03, .335), (0, .075, .355)], [.082, .072, .062, .054, .048, .046], 10, P('sky')).gloss(.9)
    tr += join([torus(r, .009, P('teal'), 12, 4).rx(q).move(0, y, z) for r, q, y, z in ((.076, 12, -.022, .085), (.064, 40, -.088, .165), (.055, 0, -.113, .25))])
    tr += lathe([(.045, 0), (.050, .04), (.100, .105), (.103, .125), (0, .150)], 14, P('brass'), cols=[P('brass'), P('brass'), P('gold'), P('gold')], smooth=40).move(0, .075, .355).gloss(1)
    tr += join([ball(.010, P('ink'), 4, 2).move(math.cos(q) * r, .075 + .146 - r * .16, .355 + math.sin(q) * r) for r, k in ((.030, 4), (.068, 8)) for q in np.linspace(0, TAU, k + 1)[:-1]])
    D['elephant_a'] = tr
    # the bear that knows one rhythm, but the whole of it
    w = join([(ball(.125, P('wood_d'), 12, 7, sy=.62, sz=1.28).move(s * .135, .075, .055) + cyl(.105, .15, P('navy'), 12, b=.02).move(s * .130, .10, 0)).gloss(.7) for s in (-1, 1)])
    w += lathe([(.215, .19), (.262, .23), (.275, .36), (.250, .52), (.185, .64), (.12, .675)], 20, P('red'), smooth=60).gloss(.85) + lathe([(.268, .232), (.280, .245), (.282, .285), (.272, .30)], 20, P('ink'), smooth=30).gloss(.8) + box(.075, .060, .02, P('gold'), b=.006).move(0, .235, .275).gloss(1)
    w += join([ball(.024, P('gold'), 8, 5).move(s * .062, y, math.sqrt(max(.27 ** 2 - .062 ** 2, 0)) - (y - .36) * .17).gloss(1) for s in (-1, 1) for y in (.50, .585)])
    w += ball(.255, P('wood'), 22, 14, sy=.94).move(0, .845, .015).gloss(.8) + join([ball(.088, P('wood'), 12, 8, sz=.6).move(s * .195, 1.015, -.01).gloss(.8) + ball(.055, P('pink'), 10, 6, sz=.5).move(s * .197, 1.017, .035) for s in (-1, 1)])
    w += ball(.118, P('cream'), 14, 9, sy=.80, sz=.80).move(0, .785, .205).gloss(.7) + ball(.040, P('ink'), 9, 6, sy=.75).move(0, .825, .292).gloss(1) + smile(.055, .765, .298, .022, .008) + eyes(.105, .895, .240, .052, 22)
    w += (lathe([(.135, 0), (.142, .02), (.125, .035), (.118, .15), (.128, .165), (0, .172)], 16, P('red'), cols=[P('gold'), P('gold'), P('red'), P('gold'), P('red')], smooth=30).gloss(.9) + leaf(.20, .07, P('white'), bend=.3).rx(-80).move(0, .14, .10)).rx(-6).move(0, 1.055, .02)
    # the drum hangs from a strap; its skin looks up and to the front
    dr = cyl(.205, .20, P('teal'), 20, b=.01) + torus(.208, .020, P('gold'), 20, 6).rx(90).move(0, .195, 0) + torus(.208, .020, P('gold'), 20, 6).rx(90).move(0, .012, 0) + cyl(.186, .012, P('cream'), 20, b=.004).move(0, .200, 0)
    dr += join([tube([(math.sin(q) * .213, .185, math.cos(q) * .213), (math.sin(q + .26) * .213, .02, math.cos(q + .26) * .213)], .008, 4, P('cream'), round_caps=False) for q in np.linspace(0, TAU, 11)[:-1]])
    w += dr.rx(26).move(0, .285, .335).gloss(.8) + tube([(-.17, .62, .12), (-.20, .50, .27), (-.19, .44, .34)], .014, 5, P('white')) + tube([(.17, .62, .12), (.20, .50, .27), (.19, .44, .34)], .014, 5, P('white'))
    w += key(1.15).ry(90).move(0, .46, -.265).anim(SPIN_Z, (0, .46, -.265), -3.0)
    D['bear'] = w
    for n, s in (('bear_a', 1), ('bear_b', -1)):
        a = tube([(0, 0, 0), (s * .055, -.05, .085), (s * .010, -.055, .185)], [.068, .060, .050], 8, P('red')) + ball(.056, P('wood'), 10, 7).move(s * .002, -.052, .215) + torus(.052, .012, P('gold'), 12, 5).move(s * .008, -.055, .178)
        a += tube([(s * .030, -.085, .185), (s * -.062, .025, .365)], .013, 5, P('wood_l')) + ball(.028, P('cream'), 8, 6).move(s * -.066, .030, .373)
        D[n] = a.gloss(.8)
    return D
