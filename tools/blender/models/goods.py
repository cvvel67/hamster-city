"""Goods, currencies and garden treasures: rendered to icons and used as pop-up props."""
from hc.kit import *
import numpy as np
from hc.registry import model
from .raw import strawberry, shard, log, wheat, fluff_head, skep
from .craft import bread, toy_block, jam_jar, toast
from .deco import star, bloom
from .civic import gear, disc, book, tin_can, umbrella


def pile(fn, n, r, layers=1):
    parts = []
    for i in range(n):
        d = r * math.sqrt((i + .35) / n)
        parts.append(fn(i).move(math.cos(i * 2.4) * d, 0, math.sin(i * 2.4) * d))
    return join(parts)


@model('goods', 'icons', dist=.8, maxlen=0)
def goods():
    D = {}
    ears = []
    for k in range(7):
        a = (k - 3) * 11
        e = tube([(0, 0, 0), (0, .95, 0)], .016, 4, P('mustard'), round_caps=False)
        for j in range(7):
            for s in (-1, 1):
                e += ball(.050, mix(P('straw'), P('mustard'), (j % 3) * .35), 6, 4, sy=1.7).rz(-s * 26).move(s * .048, .62 + j * .068, .0)
        e += ball(.045, P('straw'), 6, 4, sy=1.9).move(0, 1.12, 0)
        ears.append(e.rz(-a).move((k - 3) * .03, 0, .04 * ((k * 2) % 3)))
    D['grain'] = join(ears) + torus(.13, .038, P('red'), 14, 5).rx(90).move(0, .36, .03)
    D['twigs'] = join([log(1.05, .062, k).move(0, .07 + .105 * (k // 4), -.17 + .115 * (k % 4) + (.05 if k // 4 else 0)) for k in range(7)]).ry(24) + torus(.21, .026, P('red'), 14, 4).ry(90).move(0, .15, 0).ry(24)
    D['pebbles'] = pebble(.30, 'stone', 5, res=.10).move(-.20, 0, 0) + pebble(.24, 'tin', 9, res=.09).move(.26, 0, .10) + pebble(.18, 'stone_d', 7, res=.07).move(.02, 0, .34) + pebble(.20, 'stone', 3, res=.08).move(.04, .30, .0)
    D['fluff'] = join([ball(r, c, 14, 10).move(x, y, z) for x, y, z, r, c in ((-.24, .24, 0, .26, '#ffffff'), (.24, .26, .02, .28, '#fbf6ee'), (0, .50, 0, .28, '#ffffff'), (0, .22, .24, .24, '#fffdf8'))]) + join([fluff_head(.16, 1, 26).move(.34, .66, .16)])
    D['berries'] = strawberry(.30).rz(24).move(-.20, .30, 0) + strawberry(.30).rz(-30).move(.24, .28, .05) + strawberry(.26).move(.02, .28, .28) + kite(.42, .26, 'leaf', .5).ry(200).move(0, .52, -.1) + kite(.38, .24, 'leaf_d', .5).ry(130).move(.05, .52, -.1)

    def lump(p):
        return smax(smin(sd_ell(p, (0, .10, 0), (.42, .38, .36)), sd_ell(p, (.26, .06, .14), (.26, .22, .24)), .1) + (vnoise(p * 4.5, 2) - .5) * .12, -p[:, 1], .02)
    D['clay'] = sdf(lump, (-.6, -.05, -.55), (.7, .7, .6), .075, '#c06f4c').gloss(.25) + box(.34, .20, .24, '#b8623f', b=.04).ry(20).move(-.32, 0, .36)
    D['glass'] = shard(.86, .22, 'mint', 5, 1).rz(9).move(-.10, 0, -.05) + shard(.60, .17, 'sky', 5, 2).rz(-16).move(.22, 0, .02) + shard(.44, .15, 'rose', 5, 3).rz(20).move(-.36, 0, .12) + shard(.34, .13, 'mustard', 5, 4).rz(-6).move(.08, 0, .28)
    hj = lathe([(.30, 0), (.36, .05), (.38, .22), (.36, .46), (.27, .56), (.29, .60), (.24, .60)], 20, P('mustard'), cols=['#e79a20', '#f0a82a', '#f6bb3e', '#f9cc63', P('glass'), P('glass')], smooth=55).gloss(1)
    D['honey'] = hj + lathe([(.34, 0), (.30, .10), (.10, .14), (0, .14)], 18, P('cream'), smooth=40).move(0, .58, 0) + torus(.29, .025, P('red'), 18, 4).rx(90).move(0, .57, 0) + skep(.13).scale(1, 1, .3).move(0, .20, .37)
    pod = ball(.22, P('orange'), 14, 8, sy=.92, sz=2.0).gloss(.5).paint(lambda p, n, q: q * (.86 + .18 * np.abs(np.sin(np.arctan2(p[:, 0:1], p[:, 1:2]) * 4))))
    D['cocoa'] = pod.ry(60).move(0, .22, -.08) + join([ball(.09, ('#6b4030', '#83523a')[k % 2], 7, 5, sy=.7, sz=1.3).ry(k * 50).move(-.25 + (k % 4) * .17, .07, .30 + (k // 4) * .13) for k in range(7)])
    D['flour'] = sack(.33, 'white', 'mustard', 1) + lathe([(.24, 0), (.12, .08), (0, .11)], 12, '#fffdf6', smooth=70).move(.36, 0, .28)
    D['planks'] = join([box(1.0, .10, .26, mix(P('wood_l'), P('wood'), (k % 3) * .3), b=.018).ry((k % 3 - 1) * 4).move(0, .10 * (k // 2), -.15 + .30 * (k % 2)) for k in range(6)]).ry(28)
    D['thread'] = spool(.34, .74, 'rose', .95) + tube(spline([(.30, .30, .10), (.50, .12, .20), (.42, .02, .42), (.10, .02, .48), (-.10, .02, .40)], 4), .018, 4, P('rose'))
    D['bricks'] = join([box(.44, .21, .23, mix(P('terra'), P('terra_d'), (k * 3 % 5) * .2), b=.025).move(x, y, z) for k, (x, y, z) in enumerate(((-.235, 0, 0), (.235, 0, 0), (-.235, 0, .25), (.235, 0, .25), (0, .215, .02), (.03, .215, .26), (0, .43, .12)))]).ry(24)
    bun = lambda: ball(.26, '#dd9a4c', 14, 8, sy=.70).gloss(.35).paint(lambda p, n, q: np.where(p[:, 1:2] < -.02, light(q, .35), q)) + join([ball(.02, '#fdeecb', 5, 3, sz=1.5).move(math.cos(k * 2.4) * .13 * math.sqrt(k / 3), .165 - .012 * k, math.sin(k * 2.4) * .13 * math.sqrt(k / 3)) for k in range(6)])
    D['buns'] = bun().move(-.24, .18, 0) + bun().move(.26, .18, .02) + bun().move(0, .18, .32) + bun().move(.02, .46, .10)
    kn = lathe([(.30, 0), (.40, .08), (.40, .20), (.30, .28)], 20, P('berry'), smooth=70) + lathe([(.24, 0), (.33, .07), (.33, .16), (.24, .22)], 20, P('mustard'), smooth=70).move(.02, .26, 0) + lathe([(0, .02), (.24, .0)], 20, P('mustard'), smooth=80).move(.02, .47, 0)
    end = box(.24, .06, .46, P('berry'), b=.02) + join([box(.24, .062, .05, P('cream'), b=0).move(0, .001, z) for z in (-.02, .10)]) + join([box(.03, .03, .10, P('berry'), b=0).move(-.09 + k * .06, .01, .26) for k in range(4)])
    D['scarves'] = kn + end.ry(24).move(.30, 0, .34)
    D['jam'] = jam_jar(.36, .66, 'berry', 'red', 22) + extrude(round_rect(.34, .24, .05), .02, P('cream'), b=0).move(0, .30, .365) + strawberry(.075).move(0, .30, .385)
    ptt = lathe([(.18, 0), (.32, .14), (.36, .34), (.26, .56), (.20, .64), (.27, .74), (.22, .74), (.16, .64), (0, .60)], 20, '#c9775a', cols=['#c9775a', '#c9775a', P('cream'), '#c9775a', '#c9775a', '#d98a6c', '#a85a40', '#7a3d2a'], smooth=50).gloss(.4)
    D['pots'] = ptt + torus(.12, .035, '#c9775a', 10, 5).move(.34, .44, 0) + torus(.12, .035, '#c9775a', 10, 5).move(-.34, .44, 0) + join([ball(.035, P('teal'), 6, 4).move(0, .36, .355).ry(k * 40) for k in range(9)])
    ln = lathe([(.14, 0), (.32, .14), (.38, .36), (.32, .58), (.14, .70)], 18, P('orange'), smooth=65, wob=lambda a, y: 1 - .03 * abs(math.sin(a * 6))).paint(lambda p, n, q: np.clip(q * (1.12 - .30 * np.abs(p[:, 1:2] - .35)), 0, 1))
    D['lanterns'] = ln + cyl(.15, .06, P('ink'), 12, b=0).move(0, -.05, 0) + cyl(.15, .06, P('ink'), 12, b=0).move(0, .69, 0) + torus(.10, .018, P('ink'), 10, 4).move(0, .84, 0) + tube([(0, -.05, 0), (0, -.28, 0)], [.02, .045], 6, P('red')) + star(.12, .03, 'cream').move(0, .36, .385)
    D['lanterns'].move(0, .28, 0)
    ck = lathe([(.46, 0), (.47, .10), (.47, .14), (.46, .24)], 26, '#e8b777', cols=['#e8b777', P('cream'), '#e8b777'], smooth=30) + lathe([(.485, .22), (.495, .32), (.46, .38), (0, .39)], 26, P('rose'), smooth=60, wob=lambda a, y: 1 + (.03 * math.sin(a * 9) if y < .3 else 0)).gloss(.5) + join([ball(.055, P('white'), 7, 5).move(math.cos(k * .785) * .36, .42, math.sin(k * .785) * .36) for k in range(8)]) + ball(.10, P('red'), 10, 7).gloss(1).move(0, .48, 0) + tube([(0, .55, 0), (.05, .70, 0)], .012, 4, P('leaf_d'))
    D['cakes'] = lathe([(.56, 0), (.60, .03), (.56, .04), (0, .04)], 26, P('white'), smooth=50).gloss(.6) + ck.move(0, .04, 0)
    hb = extrude([(.62 * (math.sin(a) ** 3), .52 * math.cos(a) - .20 * math.cos(2 * a) - .08 * math.cos(3 * a)) for a in np.linspace(0, 2 * math.pi, 24, endpoint=False)][::-1], .16, P('berry'), b=.03).rx(-90).gloss(.5).move(0, .08, 0)
    pr = lambda k: ((ball(.105, ('#6b4030', '#8a5538', '#e9cfa4')[k % 3], 9, 6, sy=.75) if k % 2 else box(.18, .12, .18, ('#6b4030', '#8a5538', '#e9cfa4')[k % 3], b=.03, base=False)).gloss(.7) + box(.17, .015, .025, P('cream' if k % 3 != 2 else 'rose'), b=0).ry(30).move(0, .075, 0))
    D['pralines'] = hb + join([pr(k).move(x, .23, z) for k, (x, z) in enumerate(((-.30, -.16), (-.05, -.10), (.22, -.18), (.0, .16), (-.20, .08), (.22, .06)))])
    top = lathe([(0, 0), (.05, .06), (.14, .16), (.34, .34), (.36, .42), (.28, .50), (.08, .54), (.05, .76), (0, .77)], 20, P('red'), cols=[P('tin'), P('red'), P('mustard'), P('teal'), P('cream'), P('red'), P('wood_l'), P('wood_l')], smooth=50).gloss(.6)
    D['toys'] = top.rz(16).move(-.14, 0, .10) + toy_block(.40, 'teal', 1, 3).ry(24).move(.34, 0, -.16) + ball(.15, P('sky'), 12, 8).gloss(.8).move(.32, .15, .34)

    def seed(s=1.0):
        g = ball(.20, '#4a3b3f', 12, 8, sy=1.5, sz=.52, sx=.92)
        g.warp(lambda p: np.stack([p[:, 0] * (1 - .55 * np.clip(p[:, 1] / .30, 0, 1) ** 1.6), p[:, 1] * 1.12, p[:, 2]], 1))
        g.paint(lambda p, n, q: np.where(np.abs(np.sin(p[:, 0:1] * 26)) > .66, hx('#fbf1dc'), q))
        return g.gloss(.5).scale(s)
    D['seeds'] = seed(1.15).rz(-14).move(-.12, .36, .06) + seed(.95).rz(28).move(.24, .30, -.08) + seed(.80).rz(74).move(.10, .13, .26)
    ac = lathe([(0, 0), (.12, .06), (.27, .24), (.30, .44), (.28, .52)], 18, P('gold'), smooth=70).gloss(1) + lathe([(.32, 0), (.345, .06), (.28, .18), (.14, .26), (0, .28)], 18, '#c78a2c', smooth=60, wob=lambda a, y: 1 + .03 * math.sin(a * 10)).gloss(.8).move(0, .50, 0) + tube([(0, .76, 0), (.04, .90, 0)], .035, 6, '#a86f22')
    D['acorn'] = ac.rz(-12).move(0, .04, 0)
    bl = ball(.32, '#ffe08a', 18, 12, sy=1.06).gloss(1).move(0, .72, 0) + lathe([(.16, 0), (.20, .10), (.17, .14)], 14, '#ffe08a', smooth=60).move(0, .36, 0) + join([torus(.155, .032, P('tin'), 14, 5).rx(90).gloss(1).move(0, .32 - k * .075, 0) for k in range(3)]) + cyl(.10, .06, P('ink'), 10, b=.01).move(0, .08, 0) + tube([(-.09, .50, .0), (-.06, .74, .06), (0, .62, .08), (.06, .74, .06), (.09, .50, 0)], .016, 4, P('orange'))
    rays = join([box(.035, .13, .035, P('mustard'), b=0).move(0, .44, 0).rz(a).move(0, .72, 0) for a in (-100, -66, -33, 0, 33, 66, 100)])
    D['idea'] = bl + rays
    D['heart'] = extrude([(.50 * (math.sin(a) ** 3), .42 * math.cos(a) - .17 * math.cos(2 * a) - .07 * math.cos(3 * a)) for a in np.linspace(0, 2 * math.pi, 26, endpoint=False)][::-1], .22, P('red'), b=.07, seg=2).gloss(.8).move(0, .5, 0)
    D['hammer'] = (tube([(0, 0, 0), (0, .95, 0)], .055, 7, P('wood_l')) + box(.52, .24, .22, P('tin'), b=.03, base=False).gloss(1).move(0, .94, 0) + box(.10, .26, .24, P('red'), b=.01, base=False).move(0, .94, 0)).rz(-28)
    D['key'] = (tube([(0, 0, 0), (0, .52, 0)], .075, 9, P('brass')) + torus(.20, .065, P('brass'), 16, 7).move(-.20, .70, 0) + torus(.20, .065, P('brass'), 16, 7).move(.20, .70, 0) + ball(.10, P('brass'), 8, 6).move(0, .60, 0)).gloss(1)
    D['star'] = star(.52, .20, 'gold', .05, .50).gloss(1).move(0, .5, 0)
    D['clock'] = lathe([(.44, -.14), (.46, .08)], 26, P('red'), smooth=50).rx(90).gloss(.8).move(0, .46, 0) + disc(.42, .03, 'white', 26, 0).move(0, .46, .08) + torus(.44, .05, P('brass'), 26, 6).gloss(1).move(0, .46, .10) + box(.045, .24, .03, P('ink'), b=0).move(0, .46, .125) + box(.045, .30, .03, P('ink'), b=0).rz(-118).move(0, .46, .125) + join([lathe([(.17, 0), (.15, .08), (0, .15)], 12, P('brass'), smooth=60).gloss(1).rz(-s * 32).move(s * .28, .88, 0) for s in (-1, 1)]) + join([ball(.06, P('brass'), 6, 4).move(s * .30, .05, 0) for s in (-1, 1)])
    D['mail'] = (extrude(round_rect(.96, .62, .05), .07, P('white'), b=.015) + extrude([(-.47, .30), (0, -.06), (.47, .30)][::-1], .075, '#efe2c8', b=0).move(0, 0, .004) + ball(.11, P('red'), 12, 6, sz=.35).move(0, -.02, .045).gloss(.5)).rz(6).move(0, .40, 0)
    D['gift'] = box(.66, .46, .62, P('teal'), b=.03) + box(.74, .16, .70, light(P('teal'), .1), b=.03).move(0, .44, 0) + box(.14, .62, .72, P('mustard'), b=0).move(0, .0, 0) + box(.76, .62, .14, P('mustard'), b=0) + ball(.14, P('mustard'), 9, 6, sz=.6, sx=1.3).rz(24).move(-.15, .70, 0) + ball(.14, P('mustard'), 9, 6, sz=.6, sx=1.3).rz(-24).move(.15, .70, 0) + ball(.07, P('orange'), 7, 5).move(0, .66, 0)
    mp = quads([(-.56, .02, .36), (-.20, .10, .36), (.18, .02, .36), (.56, .10, .36), (-.56, .02, -.36), (-.20, .10, -.36), (.18, .02, -.36), (.56, .10, -.36)], [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6)], P('paper'), smooth=5)
    D['map'] = (mp + mp.c().move(0, -.015, 0) + lathe([(.20, 0), (0, .012)], 12, P('leaf'), smooth=60).move(-.30, .10, .05) + lathe([(.12, 0), (0, .012)], 10, P('sky'), smooth=60).move(.05, .08, -.12) + join([box(.06, .012, .03, P('red'), b=0).ry(20).move(-.05 + k * .11, .08 + .01 * (k % 2), .18 - k * .06) for k in range(4)]) + tube([(.42, .10, -.10), (.42, .44, -.10)], .018, 4, P('wood_d')) + quads([(.42, .44, -.10), (.64, .37, -.10), (.42, .29, -.10)], [(0, 1, 2), (2, 1, 0)], P('red')))
    D['gear'] = gear(.50, 10, .16, 'tin', 'mustard').move(0, .5, 0)
    D['book'] = book(.80, .24, .62, 'red').ry(24).move(0, 0, 0) + book(.72, .20, .56, 'teal').ry(4).move(0, .24, 0)
    D['trophy'] = lathe([(.24, 0), (.26, .06), (.08, .12), (.07, .28), (.20, .36), (.34, .56), (.36, .84), (.32, .84), (.28, .60), (0, .44)], 20, P('gold'), smooth=50).gloss(1) + join([tube([(s * .33, .78, 0), (s * .52, .74, 0), (s * .48, .54, 0), (s * .28, .50, 0)], .035, 6, P('gold')).gloss(1) for s in (-1, 1)]) + star(.13, .04, 'red', 0).move(0, .66, .35)
    D['ribbon'] = disc(.30, .06, 'red', 18, .01).move(0, .62, 0) + lathe([(.42, 0), (.30, .04)], 28, P('mustard'), smooth=20, wob=lambda a, y: 1 + .06 * math.cos(a * 14)).rx(90).move(0, .62, -.01) + star(.17, .04, 'cream', 0).move(0, .62, .07) + extrude([(-.05, 0), (.13, 0), (.15, -.44), (.04, -.36), (-.07, -.44)], .03, P('red'), b=0).rz(-14).move(.10, .44, -.03) + extrude([(-.13, 0), (.05, 0), (.07, -.44), (-.04, -.36), (-.15, -.44)], .03, P('red'), b=0).rz(14).move(-.10, .44, -.03)
    D['lock'] = box(.62, .50, .30, P('brass'), b=.07).gloss(1) + tube(spline([(-.19, .46, 0), (-.19, .72, 0), (0, .90, 0), (.19, .72, 0), (.19, .46, 0)], 4), .055, 7, P('tin'), round_caps=False).gloss(1) + cyl(.07, .02, P('ink'), 10, b=0).rx(90).move(0, .30, .15) + box(.05, .14, .02, P('ink'), b=0).move(0, .12, .16)
    D['tin'] = tin_can(.36, .72, 'red', 'cream', True, 22)
    D['paint'] = lathe([(.30, 0), (.32, .04), (.32, .52), (.34, .56), (.30, .56), (.29, .48), (0, .47)], 18, P('tin'), cols=[P('tin')] * 5 + [P('teal'), P('teal')], smooth=40).gloss(.6) + tube([(-.33, .50, 0), (0, .92, 0), (.33, .50, 0)], .014, 4, P('iron')) + (tube([(0, 0, 0), (0, .5, 0)], .035, 6, P('wood_l')) + box(.16, .16, .07, P('red'), b=.01).move(0, .48, 0)).rz(-32).move(.42, .02, .20)
    D['sprout'] = lathe([(.30, 0), (.38, .30), (.42, .30), (.42, .40), (.34, .40), (0, .36)], 18, P('terra'), cols=[P('terra')] * 4 + [P('soil')], smooth=40) + tube([(0, .36, 0), (.02, .70, 0)], .035, 6, P('leaf')) + leaf(.40, .28, P('leaf'), bend=.3, n=5).rx(-30).ry(80).move(.02, .68, 0) + leaf(.34, .24, P('leaf_l'), bend=.3, n=5).rx(-34).ry(-90).move(.02, .66, 0)
    n = 16
    ou = [(math.cos(t) * .46, math.sin(t) * .46) for t in np.linspace(math.radians(52), math.radians(308), n)]
    iu = [(math.cos(t) * .40 + .20, math.sin(t) * .40) for t in np.linspace(math.radians(66), math.radians(294), n)]
    V = [(x, y, z) for z in (.08, -.08) for x, y in ou + iu]
    F = []
    for i in range(n - 1):
        F += [(i, i + 1, n + i + 1, n + i), (2 * n + i + 1, 2 * n + i, 3 * n + i, 3 * n + i + 1), (i + 1, i, 2 * n + i, 2 * n + i + 1), (n + i, n + i + 1, 3 * n + i + 1, 3 * n + i)]
    D['moon'] = quads(V, F, '#ffe9a8', smooth=40).gloss(.4).rz(-18).move(0, .5, 0)
    D['sun'] = ball(.30, P('mustard'), 16, 10, sz=.6).gloss(.4).move(0, .5, 0) + join([lathe([(.09, 0), (0, .20)], 5, P('orange'), smooth=20).move(0, .34, 0).rz(k * 45).move(0, .5, 0) for k in range(8)])
    D['mapleleaf'] = extrude([(x * .52, y * .52 + .5) for x, y in ((0, -.95), (.06, -.45), (.55, -.55), (.46, -.32), (.98, .05), (.74, .14), (.84, .50), (.46, .40), (.40, .56), (.18, .30), (.26, .80), (.10, .72), (0, 1.0), (-.10, .72), (-.26, .80), (-.18, .30), (-.40, .56), (-.46, .40), (-.84, .50), (-.74, .14), (-.98, .05), (-.46, -.32), (-.55, -.55), (-.06, -.45))], .06, P('orange'), b=0)
    fl = join([(box(.07, .92, .07, P('sky'), b=.01, base=False) + join([box(.055, .22, .06, P('sky'), b=0).rz(s * 50).move(0, y * .26, 0) for s in (-1, 1) for y in (1,)]) + join([box(.055, .22, .06, P('sky'), b=0).rz(180 + s * 50).move(0, -.26, 0) for s in (-1, 1)])).rz(k * 60) for k in range(3)])
    D['flake'] = fl.move(0, .5, 0)
    D['blossom'] = (lathe([(.44, 0), (.34, .08), (0, .13)], 25, P('pink'), smooth=70, wob=lambda q, y: .62 + .38 * abs(math.cos(q * 2.5))) + ball(.13, P('mustard'), 10, 6, sy=.6).move(0, .10, 0)).rx(72).move(0, .5, 0)
    return D


def feather(c1, c2, tip=None):
    pts = [(0, 0), (.05, .16), (.16, .34), (.20, .62), (.15, .88), (.03, 1.06), (-.08, .94), (-.15, .70), (-.15, .42), (-.05, .18)]
    g = extrude(pts, .03, P(c1), b=0)
    g.paint(lambda p, n, q: np.where((np.floor((p[:, 1:2] - np.abs(p[:, 0:1])) * 9) % 2) > .5, hx(P(c2)), q) if tip is None else np.where(p[:, 1:2] > .72, hx(P(tip)), q))
    return g.subdiv(.12) + tube([(0, -.18, .02), (.02, .4, .03), (.02, .98, .02)], [.022, .016, .006], 5, P('cream'))


def key(shape, color, bits, L=.62):
    c = P(color)
    g = tube([(0, .36, 0), (0, .36 + L * .0 - L + .02, 0)], .045, 7, c)
    for k, w in enumerate(bits):
        g += box(w, .07, .05, c, b=0).move(w / 2 + .03, .36 - L + .06 + k * .12, 0)
    if shape == 'ring':
        hd = torus(.20, .055, c, 18, 6)
    elif shape == 'clover':
        hd = join([torus(.115, .045, c, 12, 6).move(math.cos(a) * .13, math.sin(a) * .13, 0) for a in (math.pi / 2, math.pi * 7 / 6, -math.pi / 6)])
    elif shape == 'heart':
        hd = tube([(.24 * (math.sin(a) ** 3), .20 * math.cos(a) - .08 * math.cos(2 * a), 0) for a in np.linspace(0, 2 * math.pi, 18, endpoint=False)], .045, 6, c, closed=True)
    elif shape == 'wing':
        hd = torus(.13, .045, c, 14, 6).move(-.13, 0, 0) + torus(.13, .045, c, 14, 6).move(.13, 0, 0)
    else:
        hd = extrude(circle_poly(.21, 6), .07, c, b=.015) + extrude(circle_poly(.07, 10), .075, P('ink'), b=0)
    return (g + hd.move(0, .54, 0)).gloss(1).move(0, .26, 0).rz(-20)


@model('treasure', 'icons', dist=.8, maxlen=0)
def treasure():
    D = {}
    up = lambda g: g.rx(64).move(0, .42, 0)
    D['button_pearl'] = up(button(.42, .12, '#f4e9ee', 4))
    D['button_anchor'] = up(button(.42, .12, 'navy', 0) + join([box(.05, .02, .40, P('gold'), b=0).move(0, .09, 0), box(.22, .02, .05, P('gold'), b=0).move(0, .09, -.10)]) + torus(.06, .02, P('gold'), 10, 4).rx(90).move(0, .10, -.24) + tube([(-.18, .10, .06), (-.10, .10, .18), (0, .10, .21), (.10, .10, .18), (.18, .10, .06)], .024, 4, P('gold')))
    hs = extrude([(.44 * (math.sin(a) ** 3), .37 * math.cos(a) - .15 * math.cos(2 * a) - .06 * math.cos(3 * a)) for a in np.linspace(0, 2 * math.pi, 24, endpoint=False)][::-1], .13, P('rose'), b=.03).gloss(.8)
    D['button_heart'] = hs.move(0, .46, 0) + join([cyl(.04, .02, P('berry'), 8, b=0).rx(90).move(x, .48, .07) for x in (-.10, .10)])
    D['button_wood'] = up(button(.42, .12, 'wood', 2))
    D['button_gold'] = up(button(.42, .12, 'gold', 4).gloss(1))
    D['key_diary'] = key('heart', 'gold', (.12, .08), .50)
    D['key_padlock'] = key('ring', 'tin', (.15, .10, .15), .58)
    D['key_chest'] = key('clover', 'copper', (.18, .18), .66)
    D['key_bird'] = key('wing', 'brass', (), .46)
    D['key_garden'] = key('hex', 'iron', (.16, .10), .70)
    D['shell_snail'] = join([torus(.26 - .055 * k, .15 - .028 * k, mix(P('copper'), P('cream'), k * .25), 16, 8).move(0, 0, .03 * k) for k in range(4)]).gloss(.5).move(0, .44, 0)
    fan = join([lathe([(.02, 0), (.10, .5), (.085, .62), (0, .66)], 6, P('pink') if k % 2 else P('cream'), smooth=70).scale(1, 1, .5).rz(-54 + k * 18) for k in range(7)])
    D['shell_fan'] = (fan + ball(.10, P('rose'), 8, 5, sz=.6)).gloss(.5).move(0, .14, 0)
    D['shell_tower'] = join([torus(.05 + .035 * k, .05 + .024 * k, mix(P('straw'), P('terra'), (k % 2) * .55), 14, 7).rx(90).move(0, .94 - k * .125 - .008 * k * k, 0) for k in range(6)]).gloss(.5).rz(18).move(.1, 0, 0)
    sf = extrude([(math.cos(math.radians(90 + 36 * i)) * (.50 if i % 2 == 0 else .20), math.sin(math.radians(90 + 36 * i)) * (.50 if i % 2 == 0 else .20)) for i in range(10)], .14, P('orange'), b=.055, seg=2)
    D['shell_star'] = sf.move(0, .48, 0) + join([ball(.025, P('cream'), 5, 3).move(math.cos(math.radians(90 + 72 * k)) * r, .48 + math.sin(math.radians(90 + 72 * k)) * r, .075) for k in range(5) for r in (.12, .24, .35)])
    lw = lathe([(0, 0), (.36, .10), (.48, .24), (.44, .24), (.32, .13), (0, .06)], 18, P('lav'), cols=[P('lav'), P('lav'), P('white'), '#f5e6f0', '#f5e6f0'], smooth=60, wob=lambda a, y: 1 + .04 * math.sin(a * 8)).gloss(.6)
    D['shell_pearl'] = lw + lw.c().rx(-100).move(0, .22, -.30) + ball(.13, '#fdf6f2', 14, 10).gloss(1).move(0, .22, .02)
    D['toy_top'] = lathe([(0, 0), (.05, .06), (.16, .18), (.42, .40), (.44, .50), (.34, .60), (.09, .64), (.055, .90), (0, .92)], 22, P('red'), cols=[P('tin'), P('red'), P('mustard'), P('teal'), P('cream'), P('red'), P('wood_l'), P('wood_l')], smooth=50).gloss(.6).rz(14)
    mb = ball(.36, '#9fd6cf', 20, 14).gloss(1)
    mb.paint(lambda p, n, q: np.where(np.sin(np.arctan2(p[:, 0:1], p[:, 2:3]) * 2 + p[:, 1:2] * 9) > .35, hx(P('orange')), np.where(np.sin(np.arctan2(p[:, 0:1], p[:, 2:3]) * 2 + p[:, 1:2] * 9) < -.5, hx(P('white')), q)))
    D['toy_marble'] = mb.move(0, .40, 0)
    pips = {0: [(0, 0)], 1: [(-.16, -.16), (.16, .16)], 2: [(-.17, -.17), (0, 0), (.17, .17)]}
    dc = box(.64, .64, .64, P('white'), b=.09)
    dc += join([cyl(.065, .012, P('red') if f == 0 else P('ink'), 10, b=0).move(x, 0, z).move(0, .64, 0) for f in (0,) for x, z in pips[f]]) + join([cyl(.055, .012, P('ink'), 10, b=0).rx(90).move(x, .32 + z, .32) for x, z in pips[1]]) + join([cyl(.055, .012, P('ink'), 10, b=0).rz(-90).move(.32, .32 + z, x) for x, z in pips[2]])
    D['toy_dice'] = dc.ry(12)
    D['toy_pawn'] = lathe([(.30, 0), (.32, .06), (.24, .14), (.13, .28), (.11, .50), (.17, .54), (.10, .58)], 18, P('teal'), smooth=50).gloss(.8) + ball(.17, P('teal'), 14, 10).gloss(.8).move(0, .72, 0)
    car = box(.52, .20, .92, P('sky'), b=.05).gloss(.8).move(0, .14, 0) + box(.44, .24, .42, P('cream'), b=.05).gloss(.6).move(0, .32, -.12) + box(.46, .14, .28, P('pane'), b=0).gloss(1).move(0, .36, -.12) + box(.40, .14, .44, P('pane'), b=0).gloss(1).move(0, .36, -.12) + join([button(.13, .05, 'ink', 0).rz(90).move(x, .13, z) for x in (-.29, .24) for z in (-.28, .28)])
    D['toy_car'] = car.ry(-30)
    for nm, c, h, r, sd in (('gem_amethyst', 'lav', .80, .26, 3), ('gem_amber', 'orange', .56, .30, 5), ('gem_quartz', '#eef6f8', .86, .22, 7), ('gem_emerald', 'teal', .66, .28, 9)):
        g = shard(h, r, c, 6, sd)
        if nm != 'gem_amber':
            g += shard(h * .6, r * .6, c, 5, sd + 1).rz(-24).move(r * .8, 0, .05) + shard(h * .45, r * .55, c, 5, sd + 2).rz(28).move(-r * .85, 0, .10)
        D[nm] = g.move(0, .06, 0)
    ag = lathe([(.44, 0), (.46, .08), (.38, .15), (.37, .16), (.26, .165), (.25, .165), (.14, .165), (.13, .165), (0, .16)], 22, P('berry'), cols=[P('stone_d'), P('stone_d'), '#fff2ec', P('orange'), '#fff2ec', P('berry'), P('rose'), '#fff2ec', '#fff2ec'], smooth=30, wob=lambda a, y: 1 + .06 * math.sin(a * 3 + 1)).gloss(.9)
    D['gem_agate'] = ag.rx(58).move(0, .34, 0)
    for nm, a, b, t in (('feather_jay', 'sky', 'navy', None), ('feather_robin', 'orange', 'terra', None), ('feather_dove', 'white', 'tin', 'tin_d')):
        D[nm] = feather(a, b, t).rz(-24).move(-.16, .14, 0)
    D['leaf_clover'] = join([(extrude([(.25 * (math.sin(a) ** 3), .22 * math.cos(a) - .09 * math.cos(2 * a) + .24) for a in np.linspace(0, 2 * math.pi, 16, endpoint=False)][::-1], .05, mix(P('leaf_d'), P('leaf'), (k % 2) * .5), b=.01)).rz(45 + k * 90) for k in range(4)]).move(0, .62, 0) + tube([(0, .60, -.01), (.06, .30, 0), (.02, .02, 0)], .025, 5, P('leaf_d'))
    gk = extrude([(0, 0), (.10, .16), (.44, .30), (.52, .48), (.36, .62), (.10, .66), (0, .50), (-.10, .66), (-.36, .62), (-.52, .48), (-.44, .30), (-.10, .16)], .05, P('mustard'), b=.01)
    D['leaf_ginkgo'] = gk.move(0, .28, 0) + tube([(0, .30, 0), (.03, .10, 0), (.10, -.06, 0)], .022, 5, P('straw'))
    return D
