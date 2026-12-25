"""Draws the game's own typeface "Pestka": rounded strokes around a skeleton, merged with a soft
union so joints look like icing, traced and written as real TrueType files.
usage: python tools/python/make_font.py   ->  assets/fonts/Pestka-{Medium,Bold}.ttf"""
import math, struct, sys, os
import numpy as np

EM = 1000; X = 520; C = 705; A = 745; D = -205
STEP = 5.0          # sampling grid of the distance field in font units


def arc(cx, cy, rx, ry, a0, a1, n=2.35):
    k = max(int(abs(a1 - a0) / 6), 3); out = []
    for i in range(k + 1):
        t = math.radians(a0 + (a1 - a0) * i / k); c, s = math.cos(t), math.sin(t)
        out.append((cx + rx * math.copysign(abs(c) ** (2 / n), c), cy + ry * math.copysign(abs(s) ** (2 / n), s)))
    return out


def quad(a, b, c, k=10):
    return [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b[0] + t * t * c[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b[1] + t * t * c[1]) for t in [i / k for i in range(k + 1)]]


class Face:
    def __init__(s, r, wide):
        s.r = r; s.k = wide; s.g = {}
        b, x, c, a, d = r, X - r, C - r, A - r, D + r
        o = 7                                     # overshoot of round shapes
        k = wide
        w = 372 * k; mid = X / 2; ry = X / 2 - r + o
        R = 118 * k
        def bowl(w=w): return arc(w / 2, mid, w / 2, ry, 0, 360)
        G = s.add
        # --- lower case ---------------------------------------------------------------
        G('a', [bowl(), [(w, x), (w, b)]], 46, 66)
        G('b', [[(0, a), (0, b)], bowl()], 66, 46)
        G('c', [arc(w * .5, mid, w * .5, ry, 48, 312)], 46, 26)
        G('d', [bowl(), [(w, a), (w, b)]], 46, 66)
        G('e', [[(12, mid + 4), (w, mid + 4)] + arc(w * .5, mid, w * .5, ry, 4, 318)], 46, 34)
        G('f', [[(236 * k, a + 2)] + arc(112 * k + 104, a - 104, 104, 106, 96, 180) + [(112 * k, b)], [(6, x - 6), (218 * k, x - 6)]], 22, 8)
        G('g', [bowl(), [(w, x)] + arc(w - R * 1.35, d + R * .95, R * 1.35, R * .95, 0, -118)], 46, 66)
        arch = lambda x0, x1: arc((x0 + x1) / 2, x - 185, (x1 - x0) / 2, 185 + o, 180, 0) + [(x1, b)]
        hw = 336 * k
        G('h', [[(0, a), (0, b)], arch(0, hw)], 66, 60)
        G('i', [[(0, x), (0, b)], ('dot', 0, X + 128, 1.24)], 66, 66)
        G('j', [[(R * .9, x)] + arc(0, d + R * .8, R * .9, R * .8, 0, -105), ('dot', R * .9, X + 128, 1.24)], 10, 66)
        G('k', [[(0, a), (0, b)], [(w * .86, x), (14, 205)], [(w * .30, 300), (w * .92, b)]], 66, 18)
        G('l', [[(0, a)] + arc(R * .95, b + R * .95, R * .95, R * .95, 180, 268)], 66, 14)
        mw = 286 * k
        G('m', [[(0, x), (0, b)], arch(0, mw), arch(mw, mw * 2)], 66, 60)
        G('n', [[(0, x), (0, b)], arch(0, hw)], 66, 60)
        G('o', [bowl()], 46, 46)
        G('p', [[(0, x), (0, d)], bowl()], 66, 46)
        G('q', [bowl(), [(w, x), (w, d)]], 46, 66)
        G('r', [[(0, x), (0, b)], arc(150 * k, x - 170, 150 * k, 170 + o, 180, 62)], 66, 8)
        def ess(w, lo, hi, m): return arc(w / 2, (hi + m) / 2, w / 2, (hi - m) / 2, 36, 270, 2.2) + arc(w / 2, (m + lo) / 2, w / 2, (m - lo) / 2, 90, -144, 2.2)[1:]
        G('s', [ess(300 * k, b - o, x + o, mid + 4)], 40, 38)
        G('t', [[(108 * k, X + 132)] + arc(108 * k + R * .92, b + R * .92, R * .92, R * .92, 180, 276), [(0, x - 6), (226 * k, x - 6)]], 18, 16)
        G('u', [[(0, x)] + arc(hw / 2, b + 185, hw / 2, 185 + o, 180, 360), [(hw, x), (hw, b)]], 62, 66)
        vw = 362 * k
        G('v', [[(0, x), (vw / 2, b), (vw, x)]], 18, 18)
        ww = 262 * k
        G('w', [[(0, x), (ww / 2 + 8, b), (ww, x - 30), (ww * 1.5 - 8, b), (ww * 2, x)]], 18, 18)
        G('x', [[(0, x), (vw * .96, b)], [(vw * .96, x), (0, b)]], 20, 20)
        G('y', [[(0, x), (vw / 2, b + 12)], [(vw, x), (vw * .5, b + 6)] + quad((vw * .5, b + 6), (vw * .30, d + 4), (12, d + 6))], 18, 18)
        G('z', [[(0, x), (vw * .88, x), (0, b), (vw * .90, b)]], 34, 32)
        # --- upper case ------------------------------------------------------------------
        cw = 430 * k; cm = C / 2
        G('A', [[(0, b), (cw * .56, c), (cw * 1.12, b)], [(cw * .20, 222), (cw * .92, 222)]], 18, 18)
        def lobe(x0, y0, y1, xr): return [(0, y1)] + arc(x0, (y0 + y1) / 2, xr - x0, (y1 - y0) / 2, 90, -90) + [(0, y0)]
        G('B', [[(0, c), (0, b)], lobe(cw * .42, cm + 14, c, cw * .84), lobe(cw * .46, b, cm + 14, cw * .94)], 70, 40)
        CR = C / 2 - r + o
        G('C', [arc(cw * .54, cm, cw * .54, CR, 46, 314)], 46, 26)
        G('D', [[(0, c), (0, b)], lobe(cw * .40, b, c, cw * 1.04)], 70, 46)
        G('E', [[(cw * .82, c), (0, c), (0, b), (cw * .82, b)], [(0, cm + 8), (cw * .72, cm + 8)]], 70, 30)
        G('F', [[(cw * .80, c), (0, c), (0, b)], [(0, cm - 4), (cw * .68, cm - 4)]], 70, 16)
        G('G', [arc(cw * .54, cm, cw * .54, CR, 48, 352) + [(cw * 1.08, cm - 14), (cw * .62, cm - 14)]], 46, 50)
        G('H', [[(0, c), (0, b)], [(cw, c), (cw, b)], [(0, cm + 6), (cw, cm + 6)]], 70, 70)
        G('I', [[(0, c), (0, b)]], 74, 74)
        G('J', [[(cw * .62, c)] + arc(cw * .31, b + 150, cw * .31, 150 + o, 0, -165)], 26, 68)
        G('K', [[(0, c), (0, b)], [(cw * .90, c), (16, 282)], [(cw * .30, 392), (cw * .96, b)]], 70, 16)
        G('L', [[(0, c), (0, b), (cw * .76, b)]], 70, 18)
        G('M', [[(0, b), (12, c), (cw * .60, 218), (cw * 1.2 - 12, c), (cw * 1.2, b)]], 62, 62)
        G('N', [[(0, b), (0, c), (cw * .98, b), (cw * .98, c)]], 70, 70)
        G('O', [arc(cw * .57, cm, cw * .57, CR, 0, 360)], 46, 46)
        G('P', [[(0, c), (0, b)], lobe(cw * .44, 288, c, cw * .90)], 70, 26)
        G('Q', [arc(cw * .57, cm, cw * .57, CR, 0, 360), [(cw * .70, 190), (cw * 1.10, b - 34)]], 46, 40)
        G('R', [[(0, c), (0, b)], lobe(cw * .44, 300, c, cw * .88), [(cw * .46, 300), (cw * .92, b)]], 70, 22)
        G('S', [ess(cw * .86, b - o, c + o, cm + 8)], 42, 40)
        G('T', [[(0, c), (cw * .98, c)], [(cw * .49, c), (cw * .49, b)]], 22, 22)
        G('U', [[(0, c)] + arc(cw * .49, b + 225, cw * .49, 225 + o, 180, 360) + [(cw * .98, c)]], 66, 66)
        G('V', [[(0, c), (cw * .54, b), (cw * 1.08, c)]], 18, 18)
        G('W', [[(0, c), (cw * .38 + 6, b), (cw * .76, c - 60), (cw * 1.14 - 6, b), (cw * 1.52, c)]], 20, 20)
        G('X', [[(0, c), (cw * .98, b)], [(cw * .98, c), (0, b)]], 22, 22)
        G('Y', [[(0, c), (cw * .50, 318), (cw, c)], [(cw * .50, 318), (cw * .50, b)]], 16, 16)
        G('Z', [[(0, c), (cw * .92, c), (0, b), (cw * .94, b)]], 34, 32)
        # --- figures: all the same width so counters do not wobble ---------------------------
        n = 352 * k; s.fig = 0
        F = lambda ch, st: G(ch, st, 0, 0, fig=True)
        F('0', [arc(n / 2, cm, n / 2, CR, 0, 360, 2.5)])
        F('1', [[(n * .16, c - 122), (n * .58, c), (n * .58, b)]])
        F('2', [arc(n * .49, c - 176, n * .47, 176 + o, 168, -28) + [(n * .02, b), (n * .98, b)]])
        F('3', [arc(n * .46, (c + cm + 12) / 2, n * .42, (c - cm - 12) / 2 + o, 148, -90), arc(n * .46, (b + cm + 12) / 2, n * .49, (cm + 12 - b) / 2 + o, 90, -150)])
        F('4', [[(n * .74, b), (n * .74, c), (0, 224), (n * 1.06, 224)]])
        F('5', [[(n * .90, c), (n * .16, c), (n * .10, cm + 30)] + arc(n * .44, b + 188, n * .52, 188 + o, 122, -146)])
        F('6', [arc(n * .5, b + 186, n * .5, 186 + o, 0, 360), [(n * .82, c)] + quad((n * .82, c), (n * .06, c - 40), (0, b + 200))])
        F('7', [[(0, c), (n * .98, c)] + quad((n * .98, c), (n * .50, cm), (n * .36, b))])
        F('8', [arc(n * .5, (c + cm + 22) / 2, n * .43, (c - cm - 22) / 2 + o, 0, 360), arc(n * .5, (b + cm + 22) / 2, n * .51, (cm + 22 - b) / 2 + o, 0, 360)])
        F('9', [arc(n * .5, c - 186, n * .5, 186 + o, 0, 360), [(n * .18, b)] + quad((n * .18, b), (n * .94, b + 40), (n, c - 200))])
        # --- punctuation -------------------------------------------------------------------
        dt = ('dot', 0, b * 1.16, 1.22)
        G('.', [dt], 46, 46); G(',', [('dot', 0, b * 1.16, 1.16), [(4, b), (-34, -96)]], 40, 46)
        G(':', [dt, ('dot', 0, x - 20, 1.22)], 52, 52); G(';', [('dot', 0, x - 20, 1.22), ('dot', 0, b * 1.16, 1.16), [(4, b), (-34, -96)]], 44, 52)
        G('!', [[(0, c), (0, 232)], ('dot', 0, b * 1.16, 1.24)], 62, 62)
        G('?', [arc(n * .45, c - 150, n * .45, 150 + o, 165, -52) + [(n * .46, 238)], ('dot', n * .46, b * 1.16, 1.24)], 34, 34)
        G('-', [[(0, 262), (190 * k, 262)]], 46, 46); G('–', [[(0, 262), (330 * k, 262)]], 46, 46); G('—', [[(0, 262), (560 * k, 262)]], 40, 40)
        G('−', [[(0, 300), (300 * k, 300)]], 56, 56); G('+', [[(0, 300), (300 * k, 300)], [(150 * k, 150), (150 * k, 450)]], 50, 50)
        G('×', [[(0, 180), (230 * k, 420)], [(230 * k, 180), (0, 420)]], 50, 50); G('=', [[(0, 385), (300 * k, 385)], [(0, 215), (300 * k, 215)]], 56, 56)
        G('/', [[(0, -40), (240 * k, c + 30)]], 24, 24); G('\\', [[(240 * k, -40), (0, c + 30)]], 24, 24); G('|', [[(0, -60), (0, c + 40)]], 70, 70)
        G('(', [quad((112, c + 50), (-46, cm), (112, -70))], 44, 16); G(')', [quad((0, c + 50), (158, cm), (0, -70))], 16, 44)
        G('[', [[(110, c + 40), (0, c + 40), (0, -60), (110, -60)]], 60, 24); G(']', [[(0, c + 40), (110, c + 40), (110, -60), (0, -60)]], 24, 60)
        G('_', [[(0, -90), (420 * k, -90)]], 20, 20)
        G("'", [[(0, c), (0, c - 130)]], 44, 44); G('"', [[(0, c), (0, c - 130)], [(150 * k, c), (150 * k, c - 130)]], 44, 44)
        tick = lambda x0, y0: [(x0 + 26, y0 + 78), (x0 - 18, y0 - 58)]
        G('’', [tick(0, c - 70)], 36, 36); G('‘', [[(-18, c - 10), (26, c - 146)]], 36, 36)
        G('”', [tick(0, c - 70), tick(142 * k, c - 70)], 36, 36); G('“', [[(-18, c - 10), (26, c - 146)], [(-18 + 142 * k, c - 10), (26 + 142 * k, c - 146)]], 36, 36)
        G('„', [tick(0, 10), tick(142 * k, 10)], 36, 36)
        dd = 172 * k
        G('…', [('dot', i * dd, b * 1.16, 1.22) for i in range(3)], 48, 48); G('•', [('dot', 0, 262, 1.9)], 60, 60); G('·', [('dot', 0, 270, 1.25)], 60, 60)
        G('%', [arc(82, c - 92, 82 * k, 98, 0, 360), arc(cw * .98, b + 92, 82 * k, 98, 0, 360), [(cw * .84, c), (cw * .28, b)]], 36, 36, thin=.80)
        G('&', [[(cw * 1.02, b), (cw * .24, c - 170)] + arc(cw * .43, c - 122, cw * .22, 122 + o, 200, -40) + quad((cw * .60, c - 235), (cw * .02, 300), (cw * .02, 178)) + arc(cw * .43, b + 160, cw * .41, 160 + o, 180, 270) + quad((cw * .43, b - o), (cw * .86, b), (cw * 1.0, 330))], 40, 20, thin=.94)
        G('#', [[(120, c), (60, b)], [(330 * k, c), (270 * k, b)], [(10, 470), (390 * k, 470)], [(0, 232), (374 * k, 232)]], 34, 34, thin=.82)
        G('*', [[(120 + 118 * math.cos(math.radians(t)), c - 130 + 118 * math.sin(math.radians(t))), (120 - 118 * math.cos(math.radians(t)), c - 130 - 118 * math.sin(math.radians(t)))] for t in (90, 30, 150)], 40, 40, thin=.85)
        G('<', [[(270 * k, 470), (0, 300), (270 * k, 130)]], 50, 50); G('>', [[(0, 470), (270 * k, 300), (0, 130)]], 50, 50)
        G('→', [[(0, 300), (430 * k, 300)], [(270 * k, 460), (430 * k, 300), (270 * k, 140)]], 50, 50); G('←', [[(0, 300), (430 * k, 300)], [(160 * k, 460), (0, 300), (160 * k, 140)]], 50, 50)
        G('↑', [[(160 * k, 90), (160 * k, 540)], [(0, 380), (160 * k, 540), (320 * k, 380)]], 50, 50); G('↓', [[(160 * k, 90), (160 * k, 540)], [(0, 250), (160 * k, 90), (320 * k, 250)]], 50, 50)
        G('✓', [[(0, 300), (150 * k, 130), (400 * k, 510)]], 40, 40); G('°', [arc(80, c - 84, 80, 84, 0, 360)], 40, 40, thin=.8)
        G('@', [arc(cw * .66, 270, cw * .66, 350, -48, 300), arc(cw * .62, 260, cw * .28, 145, 0, 360), [(cw * .91, 400), (cw * .91, 170)] + quad((cw * .91, 170), (cw * 1.16, 60), (cw * 1.30, 230))], 44, 44, thin=.74)
        G('~', [quad((0, 250), (90 * k, 390), (190 * k, 300)) + quad((190 * k, 300), (290 * k, 210), (380 * k, 350))[1:]], 44, 44)
        # --- accented letters --------------------------------------------------------------
        def acute(cx, y): return [(cx - 22, y + 82), (cx + 52, y + 168)]
        hook = lambda x0: quad((x0 - 6, b), (x0 - 108, -128), (x0 + 28, D + 62), 8)
        for base, up in (('c', 0), ('n', 0), ('o', 0), ('s', 0), ('z', 0), ('C', 1), ('N', 1), ('O', 1), ('S', 1), ('Z', 1)):
            st, l, q, t = s.src[base]; xs = [p[0] for u in st if u[0] != 'dot' for p in u]; cx = (min(xs) + max(xs)) / 2
            G({'c': 'ć', 'n': 'ń', 'o': 'ó', 's': 'ś', 'z': 'ź', 'C': 'Ć', 'N': 'Ń', 'O': 'Ó', 'S': 'Ś', 'Z': 'Ź'}[base], st + [acute(cx, C - 14 if up else X)], l, q, like=base)
            if base in 'zZ': G('ż' if base == 'z' else 'Ż', st + [('dot', cx, (C + 104) if up else X + 128, 1.2)], l, q, like=base)
        for base, new, at in (('a', 'ą', w), ('e', 'ę', w * .68), ('A', 'Ą', cw * 1.12), ('E', 'Ę', cw * .80)):
            st, l, q, t = s.src[base]; G(new, st + [hook(at)], l, q, like=base)
        st, l, q, t = s.src['l']; G('ł', st + [[(-104, 350), (112, 470)]], l, q, like='l')
        st, l, q, t = s.src['L']; G('Ł', st + [[(-100, 268), (170, 432)]], l, q, like='L')
        s.symbols()
        G(' ', [], 0, 0, adv=236 * k); G('\u00a0', [], 0, 0, adv=236 * k); G('\u202f', [], 0, 0, adv=130 * k)

    def symbols(s):
        """Interface symbols in the private use area, drawn with the same pen on an 800 unit square."""
        G = lambda code, st, thin=1.0: s.add(chr(code), st, 40, 40, thin=thin)
        ring = lambda x, y, r, a0=0, a1=360: arc(x, y, r, r, a0, a1, 2.0)
        o = -40                                    # optical baseline shift
        G(0xE000, [[(120, 120), (580, 580)], [(580, 120), (120, 580)]], 1.15)                                              # close
        G(0xE001, [ring(350, 340, 270, 60, 350), [(330, 690), (490, 585), (370, 440)]])                                    # rotate
        G(0xE002, [[(350, -10), (350, 710)], [(-10, 350), (710, 350)], [(250, 610), (350, 710), (450, 610)], [(250, 90), (350, -10), (450, 90)], [(90, 250), (-10, 350), (90, 450)], [(610, 250), (710, 350), (610, 450)]], .95)   # move
        G(0xE003, [[(60, 580), (640, 580)], [(240, 590), (270, 700), (430, 700), (460, 590)], [(130, 570), (170, 0), (530, 0), (570, 570)], [(280, 430), (290, 140)], [(420, 430), (410, 140)]], .95)                    # trash
        G(0xE004, [ring(350, 350, 210), ring(350, 350, 62)] + [[(350 + 235 * math.cos(math.radians(t)), 350 + 235 * math.sin(math.radians(t))), (350 + 330 * math.cos(math.radians(t)), 350 + 330 * math.sin(math.radians(t)))] for t in range(0, 360, 45)], 1.05)   # settings
        G(0xE005, [[(420, 640), (150, 350), (420, 60)]], 1.2); G(0xE006, [[(150, 640), (420, 350), (150, 60)]], 1.2)        # back, next
        G(0xE007, [[(60, 220), (350, 500), (640, 220)]], 1.2); G(0xE008, [[(60, 480), (350, 200), (640, 480)]], 1.2)        # up, down
        G(0xE009, [[(210, 120), (210, 580)], [(470, 120), (470, 580)]], 1.7); G(0xE00A, [[(200, 110), (200, 590), (590, 350), (200, 110)], [(290, 250), (290, 450), (430, 350), (290, 250)]], 1.3)        # pause, play
        G(0xE00B, [[(20, 60), (20, 510), (180, 510), (240, 620), (460, 620), (520, 510), (680, 510), (680, 60), (20, 60)], ring(350, 280, 130)], .95)       # camera
        G(0xE00C, [[(260, 120), (260, 620), (590, 690), (590, 190)], ring(170, 110, 88), ring(500, 180, 88)])               # music
        G(0xE00D, [[(20, 240), (20, 460), (170, 460), (350, 620), (350, 80), (170, 240), (20, 240)], ring(400, 350, 130, -50, 50), ring(400, 350, 270, -48, 48)], .95)   # sound
        G(0xE00E, [ring(350, 520, 135), arc(350, 40, 290, 280, 0, 180, 2.2) + [(60, 40)], [(60, 40), (640, 40)]])           # person
        G(0xE00F, [ring(350, 350, 320), [(350, 390), (350, 170)], ('dot', 350, 520, 1.15)])                                 # info
        G(0xE010, [[(30, 370), (30, 640), (330, 640), (330, 370), (30, 370)], [(430, 500), (430, 640), (680, 640), (680, 500), (430, 500)], [(430, 60), (430, 380), (680, 380), (680, 60), (430, 60)], [(30, 60), (30, 250), (330, 250), (330, 60), (30, 60)]], .85)      # paving
        G(0xE011, [ring(350, 460, 215, -38, 218) + [(350, -10)] + [(350 + 215 * math.cos(math.radians(-38)), 460 + 215 * math.sin(math.radians(-38)))], ring(350, 460, 70)])   # pin
        G(0xE012, [ring(350, 350, 310), [(350, 550), (350, 350), (490, 270)]])                                              # time
        G(0xE013, [[(420, 720), (130, 330), (350, 330), (270, -20), (570, 400), (340, 400), (420, 720)]])                   # boost
        G(0xE014, [[(20, 600), (20, 60)], [(20, 170), (680, 170), (680, 60)], [(680, 170), (680, 330), (240, 330), (240, 170)], ring(130, 290, 52)], .95)   # bed
        G(0xE015, [ring(350, 350, 320), arc(350, 310, 160, 150, 200, 340, 2.0), ('dot', 240, 440, 1.1), ('dot', 460, 440, 1.1)])   # mood
        G(0xE016, [[(80, 480), (620, 480)], [(490, 620), (620, 480), (490, 350)], [(620, 210), (80, 210)], [(210, 340), (80, 210), (210, 70)]])      # swap
        G(0xE017, [[(350, 0), (60, 300)] + arc(205, 450, 165, 165, 205, 35, 2.0) + [(350, 520)] + arc(495, 450, 165, 165, 145, -25, 2.0) + [(640, 300), (350, 0)]])   # heart
        G(0xE018, [[(60, 330), (350, 610), (640, 330)], [(60, 80), (350, 360), (640, 80)]], 1.2)                            # upgrade
        G(0xE019, [ring(120, 110, 90), ring(580, 590, 90), [(210, 110), (460, 110)] + quad((460, 110), (640, 130), (580, 270), 6) + [(180, 430)] + quad((180, 430), (60, 520), (200, 590), 6) + [(480, 590)]], .95)   # route
        G(0xE01A, [[(20, 40), (20, 330), (180, 480), (340, 330), (340, 40), (20, 40)], [(400, 40), (680, 40), (680, 420), (510, 580), (380, 460)]], .95)     # neighbours
        G(0xE01B, [ring(350, 350, 320), arc(350, 350, 140, 320, 0, 360, 2.0), [(40, 350), (660, 350)]], .9)                 # language
        G(0xE01C, [ring(330, 350, 300, 50, 310) + quad((523, 120), (110, 350), (523, 580), 12)])                             # moon
        G(0xE01D, [[(100, 320), (100, 40), (600, 40), (600, 320), (100, 320)], arc(350, 390, 165, 250, 0, 180, 2.0) + [(185, 330)], [(515, 330), (515, 390)], [(350, 210), (350, 150)]])   # lock
        G(0xE01E, [[(60, 640), (640, 640), (640, 440), (60, 440), (60, 640)], [(100, 440), (100, 40), (600, 40), (600, 440)], [(270, 290), (430, 290)]], .95)   # storage
        G(0xE01F, [[(110, 560), (110, 100), (590, 100), (590, 560), (110, 560)], [(230, 640), (230, 500)], [(470, 640), (470, 500)], [(110, 420), (590, 420)], ('dot', 350, 260, 1.4)], .95)   # calendar
        G(0xE020, [[(350, 690), (445, 460), (690, 440), (500, 280), (560, 40), (350, 170), (140, 40), (200, 280), (10, 440), (255, 460), (350, 690)]])         # star
        G(0xE021, [[(40, 90), (40, 610), (350, 530), (660, 610), (660, 90), (350, 10), (40, 90)], [(350, 530), (350, 10)]], .95)     # chronicle
        G(0xE022, [[(20, 350)] + quad((20, 350), (350, 720), (680, 350)) + quad((680, 350), (350, -20), (20, 350)), ring(350, 350, 95)], .95)   # view

    src = None

    def add(s, ch, strokes, l, q, fig=False, thin=1.0, like=None, adv=None):
        if s.src is None: s.src = {}
        s.src[ch] = (strokes, l, q, thin)
        r = s.r * thin; segs = []; dots = []
        for st in strokes:
            if st[0] == 'dot': dots.append((st[1], st[2], s.r * st[3])); continue
            segs.append(np.array([(a[0], a[1], b_[0], b_[1]) for a, b_ in zip(st, st[1:])], float))
        if not strokes: s.g[ch] = ([], adv); return
        contours = trace(segs, dots, r)
        xs = [p[0] for c in contours for p in c]
        x0, x1 = min(xs), max(xs)
        if like:                       # keep the rhythm of the plain letter
            shift, width = s.pos[like]
        elif fig:
            width = 560 * s.k; shift = (width - (x1 - x0)) / 2 - x0
        else:
            shift, width = l - x0, x1 - x0 + l + q
        if not hasattr(s, 'pos'): s.pos = {}
        s.pos[ch] = (shift, width)
        s.g[ch] = ([[(p[0] + shift, p[1]) for p in c] for c in contours], width)


def trace(segs, dots, r):
    """Soft union of all strokes, then marching squares on the exact distance field."""
    allp = np.concatenate([s.reshape(-1, 2) for s in segs] + [np.array([(d[0], d[1])]) for d in dots])
    pad = r * 1.5 + 14
    x0, y0 = allp.min(0) - pad; x1, y1 = allp.max(0) + pad
    gx = np.arange(x0, x1 + STEP, STEP); gy = np.arange(y0, y1 + STEP, STEP)
    PX, PY = np.meshgrid(gx, gy)
    fields = []
    for s in segs:
        best = np.full(PX.shape, 1e9)
        for a in s:
            dx, dy = a[2] - a[0], a[3] - a[1]; L = dx * dx + dy * dy
            t = np.clip(((PX - a[0]) * dx + (PY - a[1]) * dy) / L, 0, 1) if L > 0 else 0
            best = np.minimum(best, np.hypot(PX - a[0] - t * dx, PY - a[1] - t * dy))
        fields.append(best - r)
    for d in dots: fields.append(np.hypot(PX - d[0], PY - d[1]) - d[2])
    f = fields[0]
    for g in fields[1:]:
        k = 20.0; h = np.clip(.5 + .5 * (g - f) / k, 0, 1); f = g * (1 - h) + f * h - k * h * (1 - h)
    ins = f < 0
    code = ins[:-1, :-1] * 1 + ins[:-1, 1:] * 2 + ins[1:, 1:] * 4 + ins[1:, :-1] * 8
    nxt = {}
    def pt(j, i, e):
        if e == 0: a, b, p, q = f[j, i], f[j, i + 1], (i, j), (i + 1, j)
        elif e == 1: a, b, p, q = f[j, i + 1], f[j + 1, i + 1], (i + 1, j), (i + 1, j + 1)
        elif e == 2: a, b, p, q = f[j + 1, i], f[j + 1, i + 1], (i, j + 1), (i + 1, j + 1)
        else: a, b, p, q = f[j, i], f[j + 1, i], (i, j), (i, j + 1)
        t = a / (a - b)
        return (x0 + (p[0] + (q[0] - p[0]) * t) * STEP, y0 + (p[1] + (q[1] - p[1]) * t) * STEP)
    key = lambda j, i, e: (2 * j, 2 * i + 1) if e == 0 else ((2 * j + 1, 2 * i + 2) if e == 1 else ((2 * j + 2, 2 * i + 1) if e == 2 else (2 * j + 1, 2 * i)))
    # edges visited so that the inside stays on the right-hand side (clockwise outlines)
    T = {1: [(0, 3)], 2: [(1, 0)], 3: [(1, 3)], 4: [(2, 1)], 5: [(0, 3), (2, 1)], 6: [(2, 0)], 7: [(2, 3)], 8: [(3, 2)], 9: [(0, 2)], 10: [(1, 0), (3, 2)], 11: [(1, 2)], 12: [(3, 1)], 13: [(0, 1)], 14: [(3, 0)]}
    pos = {}
    for j, i in zip(*np.nonzero((code > 0) & (code < 15))):
        for a, b in T[int(code[j, i])]:
            ka, kb = key(j, i, a), key(j, i, b); pos[ka] = pt(j, i, a); pos[kb] = pt(j, i, b); nxt[kb] = ka
    out = []
    while nxt:
        k0 = next(iter(nxt)); loop = []; k = k0
        while k in nxt:
            loop.append(pos[k]); k = nxt.pop(k)
        if len(loop) > 8: out.append(simplify(loop))
    return out


def simplify(p, tol=.9):
    """Ring Douglas-Peucker, anchored at two far points."""
    a = np.array(p); i0 = int(a[:, 0].argmin()); a = np.roll(a, -i0, 0); m = int(np.hypot(*(a - a[0]).T).argmax())
    def dp(q):
        if len(q) < 3: return [q[0]]
        d = q[-1] - q[0]; L = math.hypot(*d) or 1; e = np.abs(d[0] * (q[:, 1] - q[0, 1]) - d[1] * (q[:, 0] - q[0, 0])) / L
        i = int(e.argmax())
        return [q[0]] if e[i] < tol else dp(q[:i + 1]) + dp(q[i:])
    return [tuple(v) for v in dp(a[:m + 1]) + dp(np.vstack([a[m:], a[:1]]))]


KERN = {('A', 'T'): -70, ('A', 'V'): -60, ('A', 'W'): -45, ('A', 'Y'): -75, ('A', 'v'): -28, ('A', 'w'): -22, ('A', 'y'): -28, ('T', 'A'): -70, ('V', 'A'): -60, ('W', 'A'): -45, ('Y', 'A'): -75, ('L', 'T'): -70, ('L', 'V'): -60, ('L', 'Y'): -75, ('L', 'y'): -30, ('Ł', 'T'): -70, ('Ł', 'y'): -30, ('F', 'a'): -20, ('F', 'A'): -55, ('P', 'A'): -60, ('P', 'a'): -14, ('P', '.'): -80, ('P', ','): -80, ('F', '.'): -70, ('F', ','): -70, ('T', '.'): -70, ('T', ','): -70, ('V', '.'): -60, ('Y', '.'): -70, ('r', '.'): -45, ('r', ','): -45, ('r', 'a'): -14, ('r', 'o'): -14, ('r', 'ó'): -10, ('r', 'e'): -14, ('r', 'c'): -14, ('r', 'd'): -14, ('r', 'z'): -6, ('v', '.'): -40, ('w', '.'): -34, ('y', '.'): -40, ('y', ','): -40, ('w', ','): -34, ('k', 'o'): -16, ('k', 'a'): -12, ('k', 'e'): -16, ('k', 'ó'): -14, ('K', 'o'): -24, ('K', 'a'): -16, ('K', 'ó'): -20, ('K', 'w'): -22, ('t', 'o'): -8, ('f', 'o'): -14, ('f', '.'): -30}
for u in 'TVWY':
    for l, v in (('a', -56), ('e', -56), ('o', -56), ('ó', -44), ('c', -50), ('ą', -56), ('ę', -56), ('u', -40), ('r', -40), ('w', -30), ('y', -34), ('z', -40), ('s', -46)):
        KERN[(u, l)] = int(v * {'T': 1, 'V': .6, 'W': .45, 'Y': 1.05}[u])


def ttf(face, family, style, weight, path):
    chars = sorted(face.g, key=ord); order = ['.notdef'] + chars
    nd = [[(60, 0), (60, 700), (440, 700), (440, 0)], [(110, 50), (390, 50), (390, 650), (110, 650)]]
    glyf = b''; loca = [0]; hmtx = b''; boxes = []; mp = mc = 0
    for ch in order:
        cs, adv = (nd, 500) if ch == '.notdef' else face.g[ch]
        cs = [[(round(a), round(b)) for a, b in c] for c in cs]; cs = [[p for i, p in enumerate(c) if p != c[i - 1]] for c in cs]
        if cs:
            P = [p for c in cs for p in c]; x0, y0 = min(p[0] for p in P), min(p[1] for p in P); x1, y1 = max(p[0] for p in P), max(p[1] for p in P)
            g = struct.pack('>hhhhh', len(cs), x0, y0, x1, y1); e = -1
            for c in cs: e += len(c); g += struct.pack('>H', e)
            g += struct.pack('>H', 0); fl = b''; xb = b''; yb = b''; px = py = 0
            for p in P:
                f = 1
                for v, d, sh, sm in ((p[0] - px, 'x', 2, 16), (p[1] - py, 'y', 4, 32)):
                    if v == 0: f |= sm; bt = b''
                    elif -256 < v < 256: f |= sh | (sm if v > 0 else 0); bt = bytes([abs(v)])
                    else: bt = struct.pack('>h', v)
                    if d == 'x': xb += bt
                    else: yb += bt
                px, py = p; fl += bytes([f])
            g += fl + xb + yb; g += b'\0' * (-len(g) % 4); glyf += g; boxes.append((x0, y0, x1, y1)); mp = max(mp, len(P)); mc = max(mc, len(cs))
            hmtx += struct.pack('>Hh', round(adv), x0)
        else: hmtx += struct.pack('>Hh', round(adv), 0)
        loca.append(len(glyf))
    n = len(order); gid = {c: i for i, c in enumerate(order)}
    x0 = min(b[0] for b in boxes); y0 = min(b[1] for b in boxes); x1 = max(b[2] for b in boxes); y1 = max(b[3] for b in boxes)
    segs = []
    for c in chars:
        o = ord(c)
        if segs and segs[-1][1] == o - 1 and segs[-1][2] + (o - segs[-1][0]) == gid[c]: segs[-1][1] = o
        else: segs.append([o, o, gid[c]])
    segs.append([0xFFFF, 0xFFFF, 0]); k = len(segs); sr = 2 * 2 ** int(math.log2(k))
    sub = struct.pack('>HHHHHHH', 4, 16 + 8 * k, 0, k * 2, sr, int(math.log2(sr / 2)), k * 2 - sr) + b''.join(struct.pack('>H', s[1]) for s in segs) + b'\0\0' + b''.join(struct.pack('>H', s[0]) for s in segs) + b''.join(struct.pack('>H', ((s[2] - s[0]) if s[0] != 0xFFFF else 1) & 0xFFFF) for s in segs) + b'\0\0' * k
    cmap = struct.pack('>HHHHIHHI', 0, 2, 0, 3, 20, 3, 1, 20) + sub
    names = [(0, 'Made for the game Hamster City'), (1, family if weight in (400, 700) else family + ' ' + style), (2, 'Bold' if weight == 700 else 'Regular'), (3, family + style), (4, family + ' ' + style), (5, 'Version 1.0'), (6, family + '-' + style)]
    st = b''; rec = b''
    for i, t in names: e = t.encode('utf-16-be'); rec += struct.pack('>HHHHHH', 3, 1, 0x409, i, len(e), len(st)); st += e
    kp = sorted((gid[a], gid[b], v) for (a, b), v in KERN.items() if a in gid and b in gid); q = len(kp); sr = 6 * 2 ** int(math.log2(q))
    kern = struct.pack('>HHHHH', 0, 1, 0, 14 + 6 * q, 1) + struct.pack('>HHHH', q, sr, int(math.log2(sr / 6)), 6 * q - sr) + b''.join(struct.pack('>HHh', *p) for p in kp)
    asc, desc = 930, -250
    tab = {'head': struct.pack('>IIIIHHqqhhhhHHhhh', 0x10000, 0x10000, 0, 0x5F0F3CF5, 3, EM, 3800000000, 3800000000, x0, y0, x1, y1, 1 if weight == 700 else 0, 8, 2, 1, 0),
           'hhea': struct.pack('>IhhhHhhhhhhhhhhhH', 0x10000, asc, desc, 0, 1300, x0, x0, x1, 1, 0, 0, 0, 0, 0, 0, 0, n), 'maxp': struct.pack('>IHHHHHHHHHHHHHH', 0x10000, n, mp, mc, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0),
           'OS/2': struct.pack('>HhHHHhhhhhhhhhhh10sIIII4sHHHhhhHHIIhhHHH', 4, 520, weight, 5, 0, 650, 600, 0, 75, 650, 600, 0, 350, 50, 260, 0, b'\0' * 10, 0x27, 0, 0, 0, b'HMST', 0x20 if weight == 700 else 0x40, 32, 0x2713, asc, desc, 0, asc, -desc, 3, 0, X, C, 0, 32, 2),
           'hmtx': hmtx, 'cmap': cmap, 'loca': b''.join(struct.pack('>I', v) for v in loca), 'glyf': glyf, 'name': struct.pack('>HHH', 0, len(names), 6 + 12 * len(names)) + rec + st, 'post': struct.pack('>IIhhIIIII', 0x30000, 0, -90, 60, 0, 0, 0, 0, 0), 'kern': kern}
    cs = lambda b: sum(struct.unpack('>%dI' % (len(b + b'\0' * (-len(b) % 4)) // 4), b + b'\0' * (-len(b) % 4))) & 0xFFFFFFFF
    t = sorted(tab); m = 2 ** int(math.log2(len(t))) * 16; hd = struct.pack('>IHHHH', 0x10000, len(t), m, int(math.log2(m / 16)), len(t) * 16 - m); off = 12 + 16 * len(t); body = b''; hoff = 0
    for k_ in t:
        if k_ == 'head': hoff = off + len(body)
        hd += struct.pack('>4sIII', k_.encode(), cs(tab[k_]), off + len(body), len(tab[k_])); body += tab[k_] + b'\0' * (-len(tab[k_]) % 4)
    d = bytearray(hd + body); struct.pack_into('>I', d, hoff + 8, (0xB1B0AFBA - cs(bytes(d))) & 0xFFFFFFFF)
    open(path, 'wb').write(d); print(path, len(d) // 1024, 'KB', n, 'glyphs')


if __name__ == '__main__':
    os.makedirs('assets/fonts', exist_ok=True)
    ttf(Face(48, 1.03), 'Pestka', 'Medium', 500, 'assets/fonts/Pestka-Medium.ttf')
    ttf(Face(61, 1.09), 'Pestka', 'Bold', 700, 'assets/fonts/Pestka-Bold.ttf')
