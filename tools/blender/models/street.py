"""Props of the little street scenes: football nut, campfire, snowman, kites, rubber duck, yarn, picnic, ants, cat."""
from hc.kit import *
import numpy as np
from hc.registry import model
from .deco import star, bloom
from .craft import bread, jam_jar
from .civic import umbrella


def kite_toy(c1, c2, tails):
    g = extrude([(0, -.42), (.30, .05), (0, .36), (-.30, .05)], .016, P(c1), b=0) + extrude([(0, -.42), (.30, .05), (0, .05)], .020, P(c2), b=0) + extrude([(0, .36), (-.30, .05), (0, .05)], .020, P(c2), b=0)
    g += ball(.035, P('ink'), 6, 4, sz=.4).move(-.09, .10, .016) + ball(.035, P('ink'), 6, 4, sz=.4).move(.09, .10, .016) + tube(spline([(-.07, .0, .016), (0, -.04, .018), (.07, .0, .016)], 3), .010, 4, P('ink'))
    y = -.42
    for k, c in enumerate(tails):
        g += tube([(0, y, 0), (.03 * (-1) ** k, y - .16, 0)], .006, 3, P('white')) + extrude([(-.09, .035), (0, 0), (-.09, -.035)], .012, P(c), b=0).move(.03 * (-1) ** k, y - .16, 0) + extrude([(.09, .035), (0, 0), (.09, -.035)], .012, P(c), b=0).move(.03 * (-1) ** k, y - .16, 0)
        y -= .16
    return g


def ant(load):
    c = '#8a4a34'
    g = ball(.075, c, 8, 6, sz=1.35, sy=.95).gloss(.5).move(0, .13, -.17) + ball(.050, c, 7, 5, sz=1.2).move(0, .13, -.02) + ball(.066, c, 8, 6).move(0, .16, .11).gloss(.5)
    g += join([ball(.013, P('white'), 5, 3).move(s * .034, .185, .160) + ball(.008, P('ink'), 4, 3).move(s * .036, .186, .172) for s in (-1, 1)])
    g += join([tube([(s * .02, .20, .13), (s * .05, .27, .19), (s * .07, .27, .24)], .007, 3, dark(c, .2)) for s in (-1, 1)])
    for i, z in enumerate((-.07, -.01, .05)):
        for s in (-1, 1):
            g += tube([(s * .03, .12, z), (s * .10, .16, z * 1.6), (s * .135, .0, z * 2.1)], .010, 4, dark(c, .15), round_caps=False).anim(FLAP, (s * .03, .12, z), .16 * s * (-1) ** i)
    if load == 'crumb':
        g += pebble(.13, '#e8b777', 3, res=.05).move(0, .24, -.02)
    elif load == 'leaf':
        g += kite(.62, .40, 'leaf', .3).rx(-62).ry(90).move(.0, .24, -.02)
    elif load == 'berry':
        g += ball(.12, P('berry'), 9, 7).gloss(.9).move(0, .33, -.02) + kite(.10, .06, 'leaf', .3).rx(-60).move(0, .43, -.02)
    elif load == 'flag':
        g += tube([(0, .18, 0), (0, .62, 0)], .009, 4, P('wood_l')) + extrude([(0, 0), (.24, .07), (0, .14)], .012, P('red'), b=0).move(0, .46, 0).anim(SWAY, (0, .6, 0), .5)
    return g


@model('street', 'deco')
def street():
    D = {}
    # hazelnut football with a painted belt
    D['ball'] = ball(.15, '#b9793f', 12, 9, sy=1.06).paint(lambda p, n, q: np.where(np.abs(p[:, 1:2]) < .035, hx(P('cream')), q)).gloss(.5) + ball(.07, '#e2bf8c', 8, 4, sy=.5).move(0, .135, 0)
    a = np.linspace(0, 6.283, 9)[:-1]
    D['campfire'] = join([pebble(.10 + .02 * (k % 3), 'stone' if k % 2 else 'stone_d', k, res=.06).move(math.cos(t) * .34, 0, math.sin(t) * .34) for k, t in enumerate(a)]) + cyl(.28, .03, P('char'), 12, b=0) + join([matchstick(.62, .032, burnt=True).rz(38).ry(k * 90 + 20).move(-math.cos(math.radians(k * 90 + 20)) * -.20, .02, math.sin(math.radians(k * 90 + 20)) * -.20) for k in range(4)]) + flame(.58, .15, 'red', .1, (-.03, .05, -.03)) + flame(.50, .14, 'orange', .3, (.05, .05, .02)) + flame(.36, .10, 'orange', .7, (-.10, .05, .06)) + flame(.30, .085, 'mustard', .4, (.02, .05, .11)) + join([puffs(0, .55, 0, 3, .10, '#e9e2da', .6)])
    # snowman in three stages
    s1 = ball(.40, P('white'), 16, 11, sy=.92).move(0, .33, 0)
    s2 = s1.c() + ball(.29, P('white'), 14, 10).move(0, .86, 0)
    face = ball(.21, P('white'), 14, 10).move(0, 1.27, 0) + lathe([(.035, 0), (0, .20)], 6, P('orange'), smooth=30).rx(90).move(0, 1.26, .19) + join([ball(.028, P('ink'), 6, 4).move(s * .075, 1.33, .185) for s in (-1, 1)]) + join([ball(.014, P('ink'), 5, 3).move(math.cos(q) * .10, 1.24 + math.sin(q) * .075, .185) for q in np.linspace(-2.6, -.54, 5)])
    face += acorn_cap(.24, .15, '#8d6238', 3, 10, 2).move(0, 1.40, -.01) + tube([(0, 1.53, 0), (.02, 1.62, 0)], .022, 5, P('wood_d'))
    face += torus(.215, .055, P('red'), 16, 6).rx(90).scale(1, .9, 1).move(0, 1.10, 0) + box(.11, .26, .035, P('red'), b=.01).rx(-10).move(.10, .84, .27) + join([button(.045, .02, c, 2).rx(90).move(0, y, .30 + d) for c, y, d in (('ink', .98, -.03), ('teal', .84, -.02), ('ink', .52, .08))])
    face += tube([(.26, .92, 0), (.52, 1.10, .06), (.60, 1.24, .06)], .02, 5, P('wood_d')) + tube([(.50, 1.09, .06), (.62, 1.10, .08)], .014, 4, P('wood_d')) + tube([(-.26, .92, 0), (-.50, .84, .14), (-.62, .92, .18)], .02, 5, P('wood_d'))
    D['snow1'], D['snow2'], D['snow3'] = s1, s2, s2.c() + face
    D['kite_a'] = kite_toy('red', 'mustard', ('teal', 'mustard', 'sky', 'red'))
    D['kite_b'] = kite_toy('sky', 'white', ('orange', 'lav', 'mustard', 'teal'))
    # the giant rubber duck: about the size of a cart for a hamster
    dk = P('mustard')
    duck = ball(.62, dk, 20, 13, sy=.70, sz=1.18).move(0, .16, 0) + ball(.36, dk, 18, 12).move(0, .80, .42) + ball(.22, dk, 12, 8, sy=.7, sz=1.2).rx(38).move(0, .44, -.70)
    duck += ball(.17, P('orange'), 12, 7, sy=.42, sz=1.1, sx=1.2).move(0, .74, .78) + ball(.13, dark(P('orange'), .12), 10, 5, sy=.3, sz=1.0, sx=1.15).move(0, .69, .75)
    duck += join([ball(.055, P('ink'), 9, 6).gloss(1).move(s * .155, .90, .715) + ball(.018, P('white'), 5, 3).move(s * .150, .925, .765) + ball(.30, light(dk, .10), 12, 8, sx=.30, sy=.62, sz=1.0).rx(-12).move(s * .55, .26, -.10) for s in (-1, 1)])
    D['duck'] = duck.gloss(.75)
    # ball of yarn
    yr = ball(.50, P('rose'), 18, 12)
    for k in range(17):
        ax = np.array([math.sin(k * 1.9), math.cos(k * 1.3) * .8, math.sin(k * .7 + 1)])
        yr += torus(.487 + .012 * (k % 3), .030, (P('rose'), light(P('rose'), .14), dark(P('rose'), .10))[k % 3], 22, 4).rx(ax[0] * 90).ry(ax[2] * 180).rz(ax[1] * 90)
    D['yarn'] = yr.move(0, .50, 0) + tube(spline([(.36, .14, .30), (.52, .03, .42), (.80, .03, .32), (.98, .03, .56), (1.26, .03, .48)], 4), .030, 5, light(P('rose'), .1))
    # picnic cloth
    bl = quads([(-.95, .02, -.72), (.95, .02, -.72), (.95, .02, .72), (-.95, .02, .72)], [(3, 2, 1, 0)], P('white')).subdiv(.16)
    bl.N[:] = (0, 1, 0)
    bl.paint(lambda p, n, q: np.where(((np.floor(p[:, 0:1] / .24 + 100) + np.floor(p[:, 2:3] / .24 + 100)) % 2) > .5, hx(P('red')), hx(P('white'))))
    D['blanket'] = bl + join([box(1.92, .022, .03, P('cream'), b=0).move(0, .006, z) for z in (-.72, .72)]) + (lathe([(.17, 0), (.22, .13), (.23, .16), (.20, .16), (0, .10)], 12, P('straw'), smooth=35) + tube(spline([(-.21, .15, 0), (-.14, .36, 0), (.14, .36, 0), (.21, .15, 0)], 4), .016, 4, P('wood_d')) + bread(.26, .06).ry(30).move(.02, .17, .02)).move(.05, .02, -.12) + jam_jar(.085, .16, 'berry', 'mustard').move(-.32, .02, .10) + (cyl(.15, .02, P('white'), 12, b=0) + ball(.07, P('red'), 8, 6).gloss(.7).move(-.03, .07, 0) + ball(.06, P('mustard'), 8, 6).move(.06, .06, .03)).move(.38, .02, .22)
    # matchbox turned over: the smallest stage in the world
    D['stage'] = box(1.7, .24, .86, P('mustard'), b=.02) + box(1.72, .13, .012, '#6b4a3a', b=0, base=False).move(0, .12, .434) + box(1.5, .012, .66, P('cream'), b=0).move(0, .24, 0) + star(.17, .012, 'red', b=0).rx(-90).move(0, .256, 0) + join([matchstick(1.25, .035, head='red').move(x, .02, -.40) for x in (-.82, .82)]) + banner((-.82, 1.22, -.40), (.82, 1.22, -.40), .16, 8)
    D['ant_a'], D['ant_b'], D['ant_c'], D['ant_d'] = ant('crumb'), ant('leaf'), ant('berry'), ant('flag')
    hat = lathe([(.30, .015), (.29, .0), (.17, .012), (.155, .05), (.135, .12), (0, .14)], 18, P('straw'), smooth=40, wob=lambda a, y: 1 + .03 * math.sin(a * 5) * (y < .02)) + lathe([(.166, .02), (.155, .062)], 18, P('red'), smooth=60)
    hat += kite(.26, .07, 'red', .4).ry(150).move(0, .03, -.15) + kite(.24, .07, 'red', .5).ry(185).move(0, .03, -.15)
    D['hat'] = hat + quads([(-.29, .002, -.29), (.29, .002, -.29), (.29, .002, .29), (-.29, .002, .29)], [(0, 1, 2, 3)], dark(P('straw'), .2)).scale(.7, 1, .7)
    # telescope: a pen cap on match legs
    D['telescope'] = join([tube([(0, .74, 0), (math.cos(t) * .30, 0, math.sin(t) * .30)], .022, 4, P('wood_l'), round_caps=False) + ball(.032, P('red'), 6, 4).move(math.cos(t) * .30, .0, math.sin(t) * .30) for t in (.5, 2.6, 4.7)]) + (cyl(.095, .62, P('navy'), 12, b=.015).gloss(.8) + torus(.10, .018, P('brass'), 14, 4).rx(90).move(0, .60, 0) + cyl(.055, .20, P('brass'), 10, b=.01).gloss(.8).move(0, -.18, 0) + cyl(.085, .012, P('glass'), 12, b=0).gloss(1).move(0, .62, 0)).rx(-128).rx(180).move(0, .80, .16)
    # raked leaves, waiting for a jump
    rng = np.random.default_rng(4)
    lv = ball(.55, '#c9782f', 16, 8, sy=.55).move(0, .05, 0)
    for k in range(64):
        t, r = rng.uniform(0, 6.283), math.sqrt(rng.uniform(0, 1)) * .66
        y = .05 + .30 * math.sqrt(max(0, 1 - (r / .62) ** 2))
        lv += kite(.24, .17, ('#e8963a', '#d8602f', '#efc04a', '#b9502c', '#c9a23c')[k % 5], .3).rx(-rng.uniform(5, 50)).ry(rng.uniform(0, 360)).move(math.cos(t) * r, y, math.sin(t) * r)
    D['leafpile'] = lv
    D['plane'] = (quads([(0, 0, .42), (-.24, .05, -.28), (-.03, .01, -.26)], [(0, 1, 2), (2, 1, 0)], P('white')) + quads([(0, 0, .42), (.24, .05, -.28), (.03, .01, -.26)], [(0, 1, 2), (2, 1, 0)], P('paper')) + quads([(0, 0, .42), (-.03, .01, -.26), (0, -.13, -.24)], [(0, 1, 2), (2, 1, 0)], dark(P('paper'), .1)) + quads([(0, 0, .42), (.03, .01, -.26), (0, -.13, -.24)], [(0, 1, 2), (2, 1, 0)], dark(P('paper'), .16)) + star(.05, .01, 'red', b=0).rx(-84).move(.10, .042, -.12)).move(0, .13, 0)
    # deck chair of ice-cream sticks with a paper parasol
    D['lounger'] = join([popsicle(.86, .11, .026, c).ry(90).move(x, .20, .10) for c, x in (('wood_l', -.15), ('sky', -.05), ('wood_l', .05), ('sky', .15))]) + join([popsicle(.52, .11, .026, c).ry(90).rx(-62).move(x, .42, -.42) for c, x in (('wood_l', -.15), ('sky', -.05), ('wood_l', .05), ('sky', .15))]) + join([matchstick(.22, .028, burnt=True).move(x, 0, z) for x in (-.17, .17) for z in (-.24, .42)]) + umbrella(.62, 1.25, ('red', 'cream'), 8).move(.42, 0, -.30)
    D['shroom'] = mushroom(.42, .24, 'orange', False, 3) + mushroom(.26, .15, 'orange', False, 5).move(.24, 0, .10) + mushroom(.18, .11, 'orange', False, 8).move(-.18, 0, .16)
    D['fallen'] = star(.30, .10, 'warm', b=.03).glow(.03) + star(.20, .13, 'white', b=.02).glow(.03)
    D['puddleboat'] = quads([(0, .02, .26), (.12, .13, .0), (0, .02, -.26), (-.12, .13, .0)], [(0, 1, 2), (2, 1, 0), (0, 2, 3), (3, 2, 0)], P('white')) + quads([(0, .03, .16), (0, .26, 0), (0, .03, -.16)], [(0, 1, 2), (2, 1, 0)], P('paper'))
    D['note'] = (ball(.075, P('white'), 9, 6, sx=1.25, sy=.85, sz=.6).rz(20) + tube([(.075, .02, 0), (.075, .30, 0)], .016, 5, P('white')) + extrude([(.075, .30), (.20, .20), (.19, .13), (.075, .21)][::-1], .03, P('white'), b=0)).move(-.04, -.12, 0)
    return D


@model('cat', 'deco', ground=False, maxlen=0)
def cat():
    """Only ever seen as a shadow: flat pieces lying in the XZ plane, head towards +X, back towards -Z."""
    flat_ = lambda g: g.scale(1, .06, 1)
    D = {}
    D['body'] = flat_(ball(1.75, P('ink'), 26, 10, sx=2.15, sz=.86) + ball(1.45, P('ink'), 20, 8, sx=1.1).move(-2.4, 0, .05) + ball(1.40, P('ink'), 20, 8).move(2.3, 0, -.15) + tube([(2.2, 0, -.5), (3.5, 0, -1.3)], [1.15, .95], 12, P('ink')))
    D['head'] = flat_(ball(1.22, P('ink'), 24, 10, sx=1.06) + ball(.55, P('ink'), 14, 8).move(1.0, 0, .32) + extrude([(-.42, 0), (.42, 0), (.10, 1.05)], .4, P('ink'), b=0).rx(-90).ry(14).move(-.62, 0, -.80) + extrude([(-.40, 0), (.40, 0), (.14, 1.0)], .4, P('ink'), b=0).rx(-90).ry(-8).move(.34, 0, -.90) + join([tube([(1.2, 0, .35), (2.3, 0, .35 + k * .28)], .035, 4, P('ink')) for k in (-1, 0, 1)]))
    D['tail'] = flat_(tube(spline([(0, 0, 0), (-1.2, 0, -.3), (-2.0, 0, -1.4), (-2.1, 0, -2.8), (-1.5, 0, -3.7)], 6), [.42] * 12 + [.40, .39, .38, .37, .36, .35, .34, .33, .32, .31, .30, .30, .30], 10, P('ink')))
    D['leg'] = flat_(tube([(0, 0, 0), (.05, 0, 1.3), (-.05, 0, 2.5)], [.72, .50, .36], 12, P('ink')) + ball(.42, P('ink'), 12, 8, sx=1.35, sz=.8).move(.16, 0, 2.62))
    return D


@model('skies', 'deco', ground=False)
def skies():
    """Little pictures of the weather for the interface."""
    cloud = lambda c, y=.62: join([ball(r, c, 14, 9, sz=.7).move(x, y + h, 0) for x, h, r in ((-.30, -.02, .19), (-.06, .08, .26), (.22, .03, .21), (.40, -.05, .14), (.05, -.06, .20))])
    drop = lambda c, h=.17: lathe([(0, 0), (.055, .05), (.045, .10), (0, h)], 9, c, smooth=60).gloss(.8)
    D = {}
    D['w_rain'] = cloud('#b9cbd8') + join([drop(P('blue')).rz(-14).move(x, y, .05) for x, y in ((-.30, .20), (-.05, .08), (.20, .22), (.02, .30), (.38, .10))])
    D['w_rainbow'] = join([torus(.52 - k * .075, .040, c, 30, 6, arc=180).scale(1, 1, 1.4) for k, c in enumerate(('#e0524a', '#ef9a3e', '#f4cf4c', '#7fbf5a', '#4f9fd0'))]).move(0, .22, 0) + cloud('#ffffff').scale(.52).move(-.42, -.06, .10) + cloud('#ffffff').scale(.52).move(.38, -.06, .10)
    gust = lambda y, L, r, x0: tube(spline([(x0, y, 0), (x0 + L * .5, y + .03, 0), (x0 + L, y, 0), (x0 + L + r * .9, y + r * .7, 0), (x0 + L + r * .3, y + r * 1.7, 0), (x0 + L - r * .5, y + r * 1.1, 0)], 5), .042, 7, P('sky')).gloss(.4)
    D['w_breeze'] = gust(.52, .52, .20, -.48) + gust(.30, .74, -.15, -.52) + gust(.40, .30, .10, -.62) + kite(.30, .20, 'leaf', .3).rx(-70).rz(30).move(.02, .10, .08) + kite(.24, .16, 'leaf_l', .3).rx(-70).rz(-40).move(.42, .52, .08)
    D['w_fog'] = cloud('#d9dfe2', .66) + join([tube([(x0, y, .10), (x1, y, .10)], .055, 8, c) for x0, x1, y, c in ((-.50, .20, .36, '#c3ccd1'), (.34, .50, .36, '#c3ccd1'), (-.30, .52, .20, '#d9dfe2'), (-.52, .02, .04, '#c3ccd1'), (.18, .40, .04, '#c3ccd1'))])
    D['w_heat'] = ball(.27, P('mustard'), 18, 11, sz=.6).gloss(.5).move(0, .5, 0) + join([lathe([(.085, 0), (0, .24)], 5, P('orange' if k % 2 else 'red'), smooth=20).move(0, .33, 0).rz(k * 36).move(0, .5, 0) for k in range(10)])
    sn = lambda r: join([box(.045, r * 2, .045, P('white'), b=0, base=False).rz(k * 60) for k in range(3)])
    D['w_snowfall'] = cloud('#c6d8e6') + join([sn(q).move(x, y, .10) for x, y, q in ((-.28, .22, .10), (.02, .10, .12), (.32, .22, .10), (-.12, .34, .07), (.22, .02, .07))]).paint(lambda p, n, q: q * 0 + hx('#8fc3e6') * (n[:, 1:2] < 9))
    hill = lambda x, r, c, z: extrude([(x + r * math.cos(q), .20 + r * .55 * math.sin(q)) for q in np.linspace(0, math.pi, 12)], .012, P(c), b=0).move(0, 0, z)
    D['i_photo'] = (box(.86, 1.02, .04, P('white'), b=.03, base=False).move(0, .51, 0) + box(.72, .70, .01, P('sky'), b=0, base=False).move(0, .60, .024) + ball(.09, P('mustard'), 10, 7, sz=.3).move(.20, .78, .03) + hill(-.13, .23, 'leaf_d', .030) + hill(.15, .21, 'leaf', .040) + box(.72, .055, .02, P('leaf'), b=0, base=False).move(0, .235, .034) + (ball(.085, P('orange'), 10, 7, sz=.35) + ball(.030, P('orange'), 6, 4, sz=.4).move(-.06, .075, 0) + ball(.030, P('orange'), 6, 4, sz=.4).move(.06, .075, 0) + ball(.013, P('ink'), 5, 3).move(-.03, .02, .03) + ball(.013, P('ink'), 5, 3).move(.03, .02, .03)).move(-.05, .33, .055) + tube(spline([(.24, .93, .03), (.24, 1.10, .03), (.32, 1.10, .03), (.32, .88, .03)], 4), .020, 6, P('red'))).rz(7)
    D['w_stars'] = star(.30, .14, 'gold', .04, .5).gloss(1).move(.20, .72, 0) + join([tube([(.10 - k * .05, .58 - k * .10 + o, -.02), (-.46 + o, .02 + k * .10, -.02)], [.045, .008], 6, c) for k, (c, o) in enumerate(((P('mustard'), .0), (P('sky'), -.02), (P('cream'), .10)))]) + star(.09, .05, 'cream', .01, .5).move(-.32, .74, 0) + star(.07, .05, 'cream', .01, .5).move(.40, .22, 0)
    return D
