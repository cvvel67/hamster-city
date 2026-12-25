"""Things hamsters wear, hold and carry. Same channel layout as the hamster itself (see hamster.py)."""
from hc.kit import *
import math
import numpy as np
from hc.registry import model
from .hamster import part, BODY, HEAD, TOOL, CARRY, surf
from .homes import P as _P
from .raw import strawberry, shard, log
from .civic import umbrella
from .craft import bread

HY = .775


def cloth(g, m=1.0):
    g.T[:] = m
    return g


def tinted(g, base='#d8d8d8'):
    """Greyscale cloth: the shader multiplies COLOR.g with the wearer's cloth colour."""
    return cloth(g.col(base))


def hats():
    H = {}
    H['straw'] = lathe([(.30, .015), (.29, .0), (.17, .012), (.155, .05), (.135, .12), (0, .14)], 16, P('straw'), smooth=40, wob=lambda a, y: 1 + .03 * math.sin(a * 5) * (y < .02)) + tinted(lathe([(.166, .02), (.155, .062)], 16, '#e8e8e8', smooth=60))
    H['chef'] = cyl(.135, .09, P('white'), 12, b=.01) + join([ball(.085, P('white'), 7, 5, sy=.9).move(math.cos(a) * .085, .14, math.sin(a) * .085) for a in np.linspace(0, 6.28, 6)[:-1]]) + ball(.10, P('white'), 8, 5).move(0, .17, 0)
    H['thimble'] = lathe([(.175, 0), (.178, .02), (.155, .04), (.142, .13), (.115, .20), (0, .22)], 14, P('tin'), cols=[P('tin'), light(P('tin'), .3), P('tin'), P('tin_d'), light(P('tin'), .1)], smooth=50).gloss(1)
    H['beret'] = tinted(ball(.175, '#e0e0e0', 14, 6, sy=.36)).move(.02, .035, 0).rz(-9) + tinted(cyl(.015, .05, '#c0c0c0', 5, b=0)).move(.01, .085, 0)
    H['acorn'] = acorn_cap(.195, .13, '#8d6238', 3, 10, 2) + tube([(0, .12, 0), (.02, .19, 0)], .018, 5, P('wood_d'))
    H['post'] = lathe([(.15, 0), (.16, .02), (.165, .08), (.19, .11), (.17, .13), (0, .14)], 14, P('blue'), smooth=40) + extrude([(-.12, 0), (.12, 0), (.09, .08), (-.09, .08)], .015, P('ink'), b=0).rx(80).move(0, .02, .14) + ball(.025, P('gold'), 6, 4).move(0, .06, .165)
    H['flower'] = join([(lathe([(.045, 0), (.03, .012), (0, .016)], 10, P(c), smooth=70, wob=lambda q, y: .68 + .32 * abs(math.cos(q * 2.5))) + ball(.014, P('mustard'), 5, 3).move(0, .014, 0)).rx(62).move(0, 0, .185).ry(k * 40) for k, c in enumerate(('pink', 'white', 'lav', 'rose', 'white', 'pink', 'mustard', 'white', 'lav'))]) + torus(.175, .016, P('leaf_d'), 18, 4).rx(90).move(0, -.01, 0)
    H['winter'] = tinted(lathe([(.180, .03), (.172, .09), (.12, .17), (0, .20)], 14, '#dedede', smooth=60)) + lathe([(.185, -.01), (.198, .02), (.185, .055)], 16, P('white'), smooth=60) + ball(.055, P('white'), 8, 6).move(0, .22, 0)
    H['top'] = lathe([(.23, .012), (.225, 0), (.14, .01), (.135, .20), (.12, .215), (0, .215)], 16, P('ink'), smooth=35).gloss(.5) + tinted(lathe([(.141, .02), (.139, .06)], 16, '#e8e8e8', smooth=60))
    H['captain'] = lathe([(.15, 0), (.155, .05), (.20, .09), (.18, .12), (0, .13)], 14, P('white'), cols=[P('navy'), P('white'), P('white'), P('white')], smooth=40) + extrude([(-.12, 0), (.12, 0), (.09, .08), (-.09, .08)], .015, P('ink'), b=0).rx(80).move(0, .015, .14) + ball(.028, P('gold'), 6, 4).move(0, .055, .158).gloss(1)
    H['crown'] = extrude([(-.44, 0), (.44, 0), (.44, .08)] + [(.44 - .055 * k, .08 + (.07 if k % 2 else 0)) for k in range(1, 16)] + [(-.44, .08)], .02, P('gold'), b=0).warp(lambda p: np.stack([np.sin(p[:, 0] / .145) * (.145 + p[:, 2]), p[:, 1], np.cos(p[:, 0] / .145) * (.145 + p[:, 2])], 1)).gloss(1) + join([ball(.018, P(c), 5, 3).move(0, .035, .158).ry(k * 72) for k, c in enumerate(('red', 'sky', 'mint', 'rose', 'lav'))])
    H['walnut'] = lathe([(.188, 0), (.19, .03), (.165, .10), (.09, .165), (0, .18)], 14, '#c79560', smooth=60, wob=lambda a, y: 1 + .035 * math.sin(a * 7) * math.cos(y * 60)) + torus(.186, .014, '#e2b987', 16, 4).rx(90)
    H['bow'] = (tinted(ball(.055, '#e8e8e8', 7, 5, sy=.8, sz=.5, sx=1.25)).move(-.06, 0, 0) + tinted(ball(.055, '#e8e8e8', 7, 5, sy=.8, sz=.5, sx=1.25)).move(.06, 0, 0) + tinted(ball(.028, '#bbbbbb', 6, 4))).rz(-22).move(.13, .055, .06)
    H['bandana'] = tinted(lathe([(.20, -.02), (.19, .03), (.14, .075), (0, .095)], 14, '#dedede', smooth=60)) + tinted(ball(.03, '#c8c8c8', 6, 4)).move(0, 0, -.20) + tinted(kite(.13, .06, '#d0d0d0', -.6).ry(160).move(.02, 0, -.20)) + tinted(kite(.13, .06, '#d0d0d0', -.6).ry(200).move(-.02, 0, -.20))
    H.update(wardrobe_hats())
    return {k: part(g.move(0, HY, -.012), HEAD) for k, g in H.items()}


def star5(r, t, color):
    return extrude([(math.sin(k * math.pi / 5) * (r if k % 2 == 0 else r * .45), math.cos(k * math.pi / 5) * (r if k % 2 == 0 else r * .45)) for k in range(10)], t, P(color), b=0)


def wardrobe_hats():
    """Hats nobody needs for work."""
    H = {}
    # every little one wears a sprout
    H['sprout'] = tube([(0, .02, .01), (.008, .09, .01), (0, .135, .01)], [.016, .012, .010], 6, P('leaf_d')) + join([leaf(.155, .115, P(c), fold=.35, bend=.7, n=5).rx(-34).ry(s * 78 + 12).move(0, .13, .01) for s, c in ((1, 'leaf_l'), (-1, 'leaf'))])
    A, B, T, F, K = (-.27, .035, 0), (.27, .035, 0), (0, .285, 0), (0, -.005, .185), (0, -.005, -.185)
    sheet = quads([A, B, T, F, K], [(0, 3, 2), (3, 1, 2), (1, 4, 2), (4, 0, 2)], P('paper'), smooth=10)
    up = lambda q, h: tuple(np.array(q) * (1.055, 1, 1.055) + np.array([0, h, 0]))
    A2, B2, F2, K2 = up(A, 0), up(B, 0), up(F, 0), up(K, 0)
    At, Bt, Ft, Kt = up(A, .055), up(B, .055), up(F, .075), up(K, .075)
    band = quads([A2, F2, B2, K2, At, Ft, Bt, Kt], [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], P('white'), smooth=10)
    ink = []
    for side in (-1, 1):
        a, b, t = np.array(F), np.array(A if side < 0 else B), np.array(T)
        n = np.cross(b - a, t - a) * -side
        n = n / np.linalg.norm(n) * .004
        for k, (u, w) in enumerate(((.36, .52), (.46, .44), (.56, .30))):
            q = a + (t - a) * u + (b - a) * .07 + n
            e = q + (b - a) * w * .62
            up_ = (t - a) / np.linalg.norm(t - a) * .014
            ink.append(quads([tuple(q), tuple(e), tuple(e + up_), tuple(q + up_)], [(0, 1, 2, 3) if side > 0 else (1, 0, 3, 2)], P('stone_d'), smooth=10))
    H['paper'] = sheet + band + join(ink)
    prof = [(.190, -.015), (.186, .05), (.145, .115), (.075, .152), (0, .162)]
    H['propeller'] = join([lathe(prof, 3, P(c), smooth=60, arc=60.5).ry(k * 60) for k, c in enumerate(('red', 'mustard', 'teal', 'red', 'mustard', 'teal'))]) + extrude([(-.12, 0), (.12, 0), (.10, .085), (-.10, .085)], .014, P('blue'), b=0).rx(80).move(0, -.005, .165) + cyl(.012, .07, P('tin'), 6, b=0).move(0, .155, 0) + join([box(.15, .012, .055, P(c), b=.004).rx(s * 26).move(s * .085, .222, 0) for s, c in ((1, 'orange'), (-1, 'sky'))]) + ball(.022, P('red'), 7, 5).move(0, .228, 0)
    rings = [(.142 * (1 - k / 7.0), .30 * k / 7.0) for k in range(8)]
    H['party'] = (join([lathe([rings[k], rings[k + 1]], 14, P('sky' if k % 2 else 'pink'), smooth=60) for k in range(7)]) + torus(.142, .017, P('white'), 16, 5).rx(90) + ball(.042, P('mustard'), 8, 6).move(0, .305, 0)).rz(-9).move(.02, .035, 0)
    ear = lambda s: (ball(.052, P('white'), 9, 8, sy=2.9, sz=.55) + ball(.034, P('pink'), 8, 7, sy=3.1, sz=.45).move(0, -.002, .016)).move(0, .135, 0)
    H['ears'] = torus(.205, .014, P('white'), 20, 5, arc=180).move(0, -.03, .01) + ear(1).rz(-13).move(.085, .035, .01) + ear(-1).rz(20).move(-.085, .035, .01)
    H['frog'] = lathe([(.214, -.10), (.216, -.02), (.196, .055), (.13, .115), (0, .142)], 18, P('leaf'), smooth=60) + lathe([(.220, -.105), (.228, -.085), (.218, -.065)], 18, P('leaf_l'), smooth=60) + join([ball(.062, P('leaf'), 9, 7).move(s * .105, .125, .055) + ball(.046, P('white'), 9, 7).move(s * .108, .135, .080) + ball(.025, P('ink'), 7, 5, sz=.6).move(s * .110, .138, .117).gloss(1) for s in (-1, 1)]) + tube([(-.07, .035, .195), (0, .015, .212), (.07, .035, .195)], .007, 5, P('leaf_d'))
    H['toadstool'] = lathe([(.262, -.012), (.276, .025), (.222, .115), (.11, .175), (0, .188)], 20, P('red'), smooth=60).gloss(.5) + lathe([(0, .03), (.262, -.012)], 20, P('cream'), smooth=60) + join([ball(.042, P('white'), 8, 5, sy=.42).rz(-t * 57).move(math.sin(t) * .25, .015 + .165 * math.cos(t), 0).ry(a) for t, a in ((.02, 0), (.75, 30), (.80, 105), (.72, 170), (.80, 240), (.74, 310), (1.18, 66), (1.2, 205), (1.18, 275))])
    H['wizard'] = lathe([(.285, .012), (.28, -.004), (.15, .004), (.14, .03)], 20, P('navy'), smooth=50) + lathe([(.14, .0), (.285, -.006)], 20, dark(P('navy'), .1), smooth=50) + tube([(0, .0, 0), (0, .13, 0), (.012, .25, -.006), (.065, .345, -.02), (.135, .365, -.03)], [.150, .108, .062, .034, .010], 14, P('navy')) + torus(.146, .014, P('gold'), 18, 4).rx(90).move(0, .022, 0).gloss(.8) + join([star5(r, .012, 'gold').rx(-20).move(0, y, z).ry(a) for r, y, z, a in ((.034, .10, .124, 15), (.026, .16, .100, -50), (.030, .09, .128, 95), (.024, .20, .082, 60), (.030, .11, .121, -120), (.026, .15, .104, 170))])
    H['nightcap'] = tinted(tube([(0, .0, 0), (0, .085, 0), (.055, .165, -.01), (.165, .175, 0), (.245, .10, .02), (.262, .02, .03)], [.180, .160, .118, .078, .044, .020], 16, '#dedede')) + torus(.183, .026, P('white'), 18, 6).rx(90).move(0, .005, 0) + ball(.042, P('white'), 8, 6).move(.264, -.01, .032)
    H['antennae'] = torus(.205, .012, P('ink'), 20, 5, arc=180).move(0, -.03, .01) + join([tube([(s * .07, .035, .01), (s * .10, .13, .015), (s * .135, .20, .035)], .009, 5, P('ink')) + ball(.036, P('mustard'), 8, 6).move(s * .138, .225, .040).gloss(.4) for s in (-1, 1)])
    return H


def extras():
    X = {}
    z = surf(.128, .632) + .024
    X['glasses'] = part(join([torus(.062, .010, P('brass'), 12, 4).ry(s * 22).move(s * .125, .632, z + .002) for s in (-1, 1)]) + tube([(-.068, .645, z + .022), (0, .652, z + .030), (.068, .645, z + .022)], .008, 4, P('brass')), HEAD)
    X['scarf'] = part(tinted(torus(.205, .048, '#dcdcdc', 18, 6).rx(90).scale(1.04, .9, .98)).move(0, .435, .005) + tinted(box(.085, .17, .028, '#e4e4e4', b=.008)).rx(-14).move(.09, .24, .232) + tinted(box(.085, .022, .030, '#a8a8a8', b=0)).rx(-14).move(.09, .265, .232), BODY)
    ap = lathe([(.262, .09), (.297, .20), (.300, .29), (.262, .385)], 8, P('white'), smooth=70, arc=110.0)
    lo = ap.P.reshape(-1, 3).mean(0)
    ap.ry(-math.degrees(math.atan2(lo[0], lo[2])))
    X['apron'] = part(cloth(ap.col('#ececec'), .0) + tinted(lathe([(.268, .372), (.270, .395)], 20, '#d8d8d8', smooth=70)), BODY)
    X['bag'] = part(box(.17, .15, .08, P('wood'), b=.02).move(-.20, .20, -.12).ry(10) + box(.175, .06, .085, P('wood_d'), b=.01).move(-.20, .285, -.12).ry(10) + tube([(-.22, .33, -.10), (0, .46, -.02), (.20, .40, .10), (.27, .30, .12)], .012, 4, P('wood_d')), BODY)
    X['mustache'] = part(join([ball(.045, P('white'), 7, 5, sy=.55, sz=.6, sx=1.35).rz(s * 16).move(s * .048, .535, surf(.05, .535) + .014) for s in (-1, 1)]), HEAD)
    X['flowerear'] = part((lathe([(.055, 0), (.035, .014), (0, .02)], 10, P('red'), smooth=70, wob=lambda q, y: .68 + .32 * abs(math.cos(q * 2.5))) + ball(.018, P('mustard'), 5, 3).move(0, .018, 0)).rx(70).move(-.17, .77, .11), HEAD)
    # small things over one ear
    X['feather'] = part((leaf(.27, .085, P('teal'), fold=.12, bend=.55, n=6, tip=1.0) + leaf(.12, .05, P('red'), fold=.12, bend=.3, n=4).move(.012, .012, 0)).rx(-72).ry(-150).rz(-14).move(.155, .775, .05), HEAD)
    X['clover'] = part((join([(leaf(.078, .085, P('leaf'), fold=.18, bend=.3, n=3, tip=1.5)).ry(k * 90 + 45) for k in range(4)]) + tube([(0, 0, 0), (.01, -.015, -.06), (.03, -.03, -.10)], .007, 4, P('leaf_d')) + ball(.012, P('leaf_l'), 5, 4)).rx(66).move(-.17, .775, .115), HEAD)
    # over the eyes, on the nose, under the chin
    X['shades'] = part(join([(star5(.128, .020, 'orange') + ball(.068, P('teal'), 12, 6, sz=.34).move(0, 0, .012).gloss(1) + ball(.013, P('white'), 5, 3, sz=.5, sx=1.7).rz(35).move(-.022, .026, .034)).ry(s * 24).move(s * .134, .636, z + .020) for s in (-1, 1)]) + tube([(-.055, .640, z + .026), (0, .646, z + .034), (.055, .640, z + .026)], .010, 5, P('orange')) + join([tube([(s * .205, .645, z - .012), (s * .250, .640, z - .09), (s * .264, .635, z - .17)], .008, 4, P('orange')) for s in (-1, 1)]), HEAD)
    X['monocle'] = part(torus(.066, .011, P('gold'), 14, 5).ry(24).move(.126, .632, z + .003).gloss(1) + tube([(.180, .600, z - .01), (.232, .520, z - .03), (.215, .43, z - .02), (.135, .385, z + .035)], .0055, 4, P('gold')), HEAD)
    X['nose'] = part(ball(.052, P('red'), 10, 8).move(0, .582, surf(0, .575) + .026).gloss(1), HEAD)
    chin = [(-.215, .520, .058), (-.165, .478, .055), (-.10, .452, .060), (-.034, .436, .064), (.034, .436, .064), (.10, .452, .060), (.165, .478, .055), (.215, .520, .058), (-.066, .398, .052), (0, .388, .056), (.066, .398, .052)]
    X['beard'] = part(join([ball(r, P('white'), 7, 5, sz=.75).move(x, y, max(surf(x * .86, max(y, .47)), .13) + .008) for x, y, r in chin]) + join([ball(.042, P('white'), 7, 5, sy=.55, sz=.6, sx=1.4).rz(s * 16).move(s * .048, .533, surf(.05, .535) + .016) for s in (-1, 1)]), HEAD)
    # around the neck
    front = surf(0, .40)
    X['bowtie'] = part(join([tinted(ball(.075, '#e8e8e8', 8, 6, sy=.78, sz=.42, sx=1.2)).rz(s * 8).move(s * .078, 0, 0) for s in (-1, 1)]).move(0, .425, front + .015) + tinted(ball(.033, '#b4b4b4', 7, 5)).move(0, .425, front + .030), BODY)
    X['bell'] = part(tinted(torus(.212, .020, '#dcdcdc', 20, 6).rx(90).scale(1.04, .9, .98)).move(0, .440, .005) + (ball(.050, P('gold'), 10, 8) + torus(.050, .008, P('brass'), 12, 4).rx(90) + box(.045, .010, .012, P('ink'), b=0, base=False).move(0, -.022, .044)).move(0, .372, front + .022).gloss(1), BODY)
    X['medal'] = part(join([box(.042, .20, .010, P(c), b=0, base=False).rz(s * 24).rx(-9).move(s * .048, .385, front + .012) for s, c in ((-1, 'blue'), (1, 'red'))]) + (cyl(.066, .016, P('gold'), 16, b=.004).rx(90) + star5(.040, .012, 'cream').move(0, 0, .018)).rx(-6).move(0, .268, front + .034).gloss(.9), BODY)
    bloom = lambda c: lathe([(.046, 0), (.030, .013), (0, .017)], 10, P(c), smooth=70, wob=lambda q, y: .68 + .32 * abs(math.cos(q * 2.5))) + ball(.014, P('mustard'), 5, 3).move(0, .015, 0)
    X['lei'] = part(join([bloom(c).rx(62).move(0, .428 - .030 * max(math.cos(k * 2 * math.pi / 11), 0), .256).ry(k * 360 / 11) for k, c in enumerate(('red', 'white', 'mustard', 'pink', 'white', 'orange', 'lav', 'white', 'pink', 'mustard', 'white'))]) + torus(.236, .020, P('leaf'), 20, 5).rx(90).move(0, .420, 0), BODY)
    # on the back
    X['backpack'] = part(box(.25, .25, .13, P('mustard'), b=.035).move(0, .17, -.315) + box(.26, .10, .145, P('orange'), b=.03).move(0, .335, -.315) + box(.14, .09, .04, P('orange'), b=.015).move(0, .20, -.385) + cyl(.045, .27, P('teal'), 10, b=.01).rz(90).move(.135, .475, -.300) + join([tube([(s * .10, .42, -.27), (s * .135, .50, -.10), (s * .165, .44, .13), (s * .185, .30, .19), (s * .20, .20, .03)], .016, 5, P('wood_d')) for s in (-1, 1)]), BODY)
    side = [(.372, .055), (.350, .16), (.300, .28), (.226, .405)]
    drop = lathe(side, 14, '#dcdcdc', smooth=70, arc=212.0) + lathe([(r_ - .010, y) for r_, y in reversed(side)], 14, '#8a8a8a', smooth=70, arc=212.0)
    X['cape'] = part(tinted(drop.ry(180 - 106).scale(1, 1, 1.02)).move(0, 0, -.012) + tinted(torus(.214, .028, '#f0f0f0', 20, 6).rx(90)).move(0, .418, 0) + ball(.030, P('gold'), 8, 6, sz=.6).move(0, .415, .235).gloss(1), BODY)
    vane = lambda L, W, c: (leaf(L, W, P(c), fold=.05, bend=.12, n=6, tip=1.25, thick=.005, vein=.35)).gloss(.7)
    X['wings'] = part(join([vane(.40, .135, 'sky').rx(-26).ry(s * 104).move(s * .03, .385, -.262) + vane(.31, .115, 'mint').rx(12).ry(s * 112).move(s * .03, .335, -.270) for s in (-1, 1)]) + tube([(0, .43, -.245), (0, .28, -.285)], .018, 6, P('teal')), BODY)
    X['balloon'] = part(tube([(.13, .30, -.21), (.16, .55, -.27), (.13, .85, -.22), (.15, 1.09, -.24)], .005, 4, P('white')) + (ball(.155, P('red'), 14, 11, sy=1.18) + lathe([(.026, -.20), (.010, -.178), (.018, -.165)], 8, P('red'), smooth=40) + ball(.024, P('white'), 6, 4, sz=.5, sy=1.6).rz(28).move(-.066, .070, .128)).gloss(.9).move(.15, 1.275, -.24), BODY)
    X['parasol'] = part(umbrella(.42, 1.06, ('red', 'cream'), 8).scale(1).move(-.25, .02, .18), BODY)
    return X


HAND = np.array([-.252, .262, .187])


def held(g, deg):
    """Tool modelled along +Z from the grip; deg tilts it down from horizontal at rest."""
    return part(g.rx(deg).move(*HAND), TOOL)


def rod(a, b, r, c, seg=5):
    return tube([(0, 0, a), (0, 0, b)], r, seg, P(c), round_caps=False)


def tools():
    T = {}
    T['hammer'] = held(rod(-.05, .24, .016, 'wood_l') + box(.055, .13, .06, P('tin'), b=.01, base=False).move(0, 0, .25).gloss(.9), 50)
    T['axe'] = held(rod(-.06, .28, .016, 'wood_l') + extrude([(-.02, -.035), (.03, -.03), (.12, -.075), (.135, 0), (.12, .075), (.03, .03), (-.02, .035)], .022, P('tin'), b=0).ry(90).rz(90).move(0, -.01, .26).gloss(.9), 50)
    T['pickaxe'] = held(rod(-.08, .30, .016, 'wood_l') + tube([(0, -.15, .24), (0, -.06, .295), (0, .06, .295), (0, .15, .24)], [.008, .02, .02, .008], 5, P('iron')).gloss(.6), 50)
    T['hoe'] = held(rod(-.30, .34, .015, 'wood_l') + box(.10, .012, .09, P('tin'), b=0, base=False).rx(70).move(0, -.035, .33).gloss(.8), 112)
    T['shovel'] = held(rod(-.32, .24, .016, 'wood_l') + ball(.07, P('tin'), 9, 5, sy=.28, sz=1.4).move(0, 0, .31).gloss(.9), 118)
    T['ladle'] = held(rod(-.12, .22, .013, 'wood_l') + ball(.045, P('wood'), 7, 5, sy=.7).move(0, 0, .25), 138)
    T['broom'] = held(rod(-.34, .22, .014, 'wood_l') + lathe([(.02, 0), (.045, .05), (.075, .17), (0, .165)], 8, P('straw'), smooth=30).rx(90).move(0, 0, .20), 120)
    T['net'] = held(rod(-.08, .34, .013, 'wood_l') + torus(.10, .010, P('wood'), 12, 4).move(0, 0, .44).rx(0).ry(0) + lathe([(.098, 0), (.06, .10), (0, .15)], 8, P('white'), smooth=60).move(0, 0, .44).rx(0), 20)
    T['needle'] = held(rod(-.05, .26, .008, 'tin', 4).gloss(1) + ball(.014, P('red'), 5, 3).move(0, 0, -.05), 60)
    T['brush'] = held(rod(-.08, .18, .012, 'wood_l') + cyl(.018, .05, P('tin'), 6, b=0).rx(90).move(0, 0, .17) + lathe([(.02, 0), (.026, .03), (0, .09)], 7, P('teal'), smooth=60).rx(90).move(0, 0, .22), 40)
    T['can'] = held((cyl(.065, .10, P('teal'), 9, b=.01) + tube([(.055, .03, 0), (.13, .09, 0), (.15, .13, 0)], .014, 5, P('teal')) + torus(.045, .008, P('teal'), 8, 3).move(-.02, .12, 0)).ry(-90).move(0, -.13, 0), 0)
    T['lamp'] = held((lantern(.15).move(0, -.21, 0) + rod(-.02, .05, .01, 'wood_d')).move(0, 0, .02), 0)
    T['flag'] = held(rod(-.04, .36, .010, 'wood_l') + quads([(0, 0, .20), (0, 0, .35), (.17, .01, .275)], [(0, 1, 2), (2, 1, 0)], P('red')), 0)
    # umbrellas stand upright in a raised paw, the middle leans over the head
    pole = lambda c: tube([(0, -.10, 0), (.03, .20, -.03), (.15, .66, -.13)], .014, 5, P(c), round_caps=False)
    T['u_leaf'] = part((pole('leaf_d') + lathe([(.46, -.05), (.30, .06), (0, .10)], 18, P('leaf'), smooth=70, wob=lambda a, y: 1 + .06 * math.cos(a * 7)) .move(.15, .66, -.13) + lathe([(0, .085), (.30, .045), (.455, -.06)], 18, P('leaf_d'), smooth=70, wob=lambda a, y: 1 + .06 * math.cos(a * 7)).move(.15, .66, -.13) + join([tube([(0, .105, 0), (math.cos(a) * .24, .085, math.sin(a) * .24), (math.cos(a) * .42, -.03, math.sin(a) * .42)], .010, 3, P('leaf_l'), round_caps=False).move(.15, .66, -.13) for a in np.linspace(0, 6.283, 8)[:-1]])).move(*HAND), TOOL)
    T['u_red'] = part((pole('wood_l') + umbrella(.44, 0, ('red', 'cream'), 8, pole=False).move(.15, .60, -.13)).move(*HAND), TOOL)
    T['u_blue'] = part((pole('wood_l') + umbrella(.44, 0, ('blue', 'mustard'), 8, pole=False).move(.15, .60, -.13)).move(*HAND), TOOL)
    cap = lathe([(.42, -.02), (.43, .03), (.33, .17), (.15, .25), (0, .27)], 18, P('red'), smooth=60) + lathe([(0, .06), (.41, -.02)], 18, P('cream'), smooth=60) + join([ball(.05, P('white'), 7, 4, sy=.45).rz(-t * 34).move(math.sin(t) * .34, .06 + .20 * math.cos(t), 0).ry(a) for t, a in ((.0, 0), (.62, 20), (.66, 95), (.58, 165), (.64, 235), (.60, 305), (1.02, 60), (1.05, 200))])
    T['u_shroom'] = part((pole('cream') + cap.move(.15, .60, -.13)).move(*HAND), TOOL)
    T['wand'] = held(rod(-.06, .16, .009, 'mustard') + torus(.055, .010, P('mustard'), 12, 4).move(0, 0, .215), 20)
    T['marsh'] = held(rod(-.06, .46, .009, 'wood_l') + cyl(.035, .06, P('white'), 8, b=.01).rx(90).move(0, 0, .44).paint(lambda p, n, q: q * (1 - .18 * (n[:, 1:2] < 0))), 12)
    # street band: worn in front of the belly
    T['banjo'] = part((cyl(.125, .05, P('wood_l'), 14, b=.01).rx(90) + acorn_cap(.13, .07, '#8d6238', 2, 10, 1).rx(-90).move(0, 0, -.01) + cyl(.04, .008, P('ink'), 10, b=0).rx(90).move(0, 0, .052) + box(.34, .035, .022, P('wood_d'), b=.006, base=False).move(.27, 0, .035) + box(.08, .06, .026, P('red'), b=.008, base=False).move(.46, 0, .035) + join([box(.56, .003, .003, P('white'), b=0, base=False).move(.20, y, .056) for y in (-.010, .0, .010)])).rz(20).move(-.03, .285, .285), BODY)
    T['drum'] = part((lathe([(.145, 0), (.15, .02), (.13, .16), (.135, .18)], 14, P('tin'), smooth=50).gloss(.8) + cyl(.13, .012, P('cream'), 14, b=0).move(0, .175, 0) + torus(.135, .012, P('red'), 14, 4).rx(90).move(0, .18, 0)).move(0, .10, .36), BODY) + join([part((rod(-.03, .16, .009, 'wood_l') + ball(.022, P('red'), 6, 4).move(0, 0, .17)).rx(24).move(s * .252, .262, .187), 2 if s > 0 else 3) for s in (-1, 1)])
    T['flute'] = part(tube([(-.16, .50, .285), (.20, .46, .255)], .016, 7, P('mustard'), round_caps=False).gloss(.5) + join([ball(.008, P('ink'), 4, 3).move(.02 + k * .045, .497 - k * .005, .292 - k * .003) for k in range(4)]), HEAD)
    T['cup'] = held((lathe([(.03, 0), (.05, .06), (.052, .07), (.045, .06), (0, .05)], 9, P('cream'), smooth=50) + torus(.022, .007, P('cream'), 7, 3).move(.06, .035, 0)).move(0, -.02, .05), 0)
    return T


def carried():
    C = {}
    at = lambda g: part(g.move(0, .315, .345), CARRY)
    C['c_sack'] = at(sack(.115, 'paper', 'mustard', 1).move(0, -.02, 0))
    C['c_twigs'] = at(join([log(.52, .032, k).move(0, .03 + .055 * (k // 3), -.055 + .055 * (k % 3)) for k in range(6)]) + torus(.085, .012, P('red'), 10, 4).ry(90).move(0, .06, 0))
    C['c_stone'] = at(pebble(.13, 'stone', 5, res=.07) + pebble(.075, 'stone_d', 6, res=.05).move(.05, .13, 0))
    C['c_fluff'] = at(join([ball(.085, P('white'), 7, 5).move(x, y, z) for x, y, z in ((-.07, .06, 0), (.07, .06, .02), (0, .13, 0), (0, .05, .07))]))
    C['c_crate'] = at(crate(.26, .16, 'red', seed=1))
    C['c_bread'] = at(lathe([(.12, 0), (.16, .07), (.17, .10), (.15, .10), (0, .06)], 10, P('straw'), smooth=40) + bread(.24, .055).ry(20).move(0, .12, .02) + bread(.22, .05).ry(-30).move(0, .17, -.02))
    C['c_box'] = at(box(.24, .19, .22, P('rose'), b=.015) + box(.045, .195, .226, P('cream'), b=0) + box(.246, .195, .045, P('cream'), b=0) + ball(.035, P('mustard'), 6, 4, sy=.6).move(-.03, .205, 0) + ball(.035, P('mustard'), 6, 4, sy=.6).move(.03, .205, 0))
    C['c_jar'] = at(lathe([(.085, 0), (.10, .02), (.10, .14), (.08, .17)], 10, P('berry'), smooth=50).gloss(1) + cyl(.09, .04, P('mustard'), 10, b=.008).move(0, .165, 0))
    C['c_lamp'] = at(lathe([(.04, 0), (.10, .06), (.105, .15), (.05, .21)], 9, P('orange'), smooth=60).glow(0) + cyl(.05, .025, P('ink'), 7, b=0).move(0, .205, 0))
    C['c_cake'] = at(cyl(.15, .02, P('white'), 12, b=0) + lathe([(.12, 0), (.122, .07), (.13, .08), (.12, .125), (0, .13)], 12, '#e8b777', cols=[hx('#e8b777'), hx(P('rose')), hx(P('rose')), hx(P('rose'))], smooth=40).move(0, .02, 0) + ball(.03, P('red'), 6, 4).move(0, .165, 0))
    C['c_glass'] = at(crate(.24, .10, None) + shard(.18, .06, 'mint', 4, 1).move(-.04, .03, 0) + shard(.14, .05, 'rose', 4, 2).move(.05, .03, .02) + shard(.12, .05, 'mustard', 4, 3).move(.0, .03, -.05))
    C['c_book'] = at((box(.15, .012, .20, P('teal'), b=0).rz(14).move(-.072, 0, 0) + box(.15, .012, .20, P('teal'), b=0).rz(-14).move(.072, 0, 0) + box(.14, .02, .19, P('white'), b=0).rz(12).move(-.07, .012, 0) + box(.14, .02, .19, P('white'), b=0).rz(-12).move(.07, .012, 0)).rx(-38).move(0, .16, -.04))
    C['c_letter'] = at(extrude(round_rect(.24, .16, .02), .02, P('white'), b=0).rx(-20).move(0, .10, 0) + ball(.022, P('red'), 6, 4, sz=.5).move(0, .10, .015))
    C['c_rod'] = at(tube([(-.05, 0, -.05), (-.05, .55, .75)], [.016, .007], 5, P('wood')) + tube([(-.05, .55, .75), (-.05, -.30, .98)], .004, 3, P('white')) + ball(.028, P('red'), 6, 4).move(-.05, -.30, .98))
    return C


@model('hamster_gear', 'hamster', ground=False, dist=.2, paint=False, maxlen=0, floor=.4)
def hamster_gear():
    return {**hats(), **extras(), **tools(), **carried()}
