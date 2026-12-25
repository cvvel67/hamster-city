"""The railway runs around the whole garden on a trestle: follows the outline of all regions at a small distance,
cuts across the bays, swings out in front of the main station and climbs with the terraces.
usage: python tools/python/make_railway.py  ->  data/railway.json (and shots/railway.png to look at)"""
import base64, json, math, os
import numpy as np

AWAY = 1.45                    # tiles between the edge of the garden and the middle of the track
ROUND = 9.0                    # bays narrower than this are bridged
STEP = 0.5                     # spacing of the stored points
STATION = (52.0, 78.0)         # middle of the plot of the main station, its platform looks to +Z
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')

m = json.load(open(os.path.join(HERE, 'data/map.json'), encoding='utf8'))
n = m['size']
R = np.frombuffer(base64.b64decode(m['region']), np.uint8).reshape(n, n)
L = np.frombuffer(base64.b64decode(m['level']), np.uint8).reshape(n, n)
ids = [r['id'] for r in m['regions']]
PAD, Q = 18, 3
S = (n + 2 * PAD) * Q
ax = (np.arange(S) + .5) / Q - PAD
land = np.zeros((S, S), bool)
land[PAD * Q:(PAD + n) * Q, PAD * Q:(PAD + n) * Q] = np.repeat(np.repeat(R != 255, Q, 0), Q, 1)


def edge(mask):
    e = mask & ~(np.roll(mask, 1, 0) & np.roll(mask, -1, 0) & np.roll(mask, 1, 1) & np.roll(mask, -1, 1))
    z, x = np.nonzero(e)
    return np.stack([ax[x], ax[z]], 1).astype(np.float32)


def dist(mask):
    """Distance of every cell to the nearest cell of the mask."""
    e = edge(mask)
    out = np.empty((S, S), np.float32)
    X = ax.astype(np.float32)
    for i in range(S):
        out[i] = np.sqrt(np.min((X[:, None] - e[:, 0]) ** 2 + (X[i] - e[:, 1]) ** 2, 1))
    out[mask] = 0
    return out


far = dist(land)
back = dist(far > ROUND)       # distance to the outside of the swollen garden
F = (ROUND - AWAY) - back      # > 0 outside the line, < 0 inside
for _ in range(10):            # soften the last corners
    F = (F + np.roll(F, 1, 0) + np.roll(F, -1, 0) + np.roll(F, 1, 1) + np.roll(F, -1, 1)) / 5
ZZ, XX = np.meshgrid(ax, ax, indexing='ij')


def at(p):
    x, z = (p[0] + PAD) * Q - .5, (p[1] + PAD) * Q - .5
    i, j = int(z), int(x)
    a, b = z - i, x - j
    return (F[i, j] * (1 - a) + F[i + 1, j] * a) * (1 - b) + (F[i, j + 1] * (1 - a) + F[i + 1, j + 1] * a) * b


def grad(p, e=.35):
    return np.array([at((p[0] + e, p[1])) - at((p[0] - e, p[1])), at((p[0], p[1] + e)) - at((p[0], p[1] - e))]) / (2 * e)


p = np.array([STATION[0] + 4, STATION[1]])
for _ in range(60):
    g = grad(p)
    p = p - g * at(p) / max(g @ g, 1e-3) * .7
line = [p.copy()]
for _ in range(4000):
    g = grad(p)
    t = np.array([g[1], -g[0]]) / np.linalg.norm(g)      # from the station towards the pond
    p = p + t * .2
    for _ in range(3):
        g = grad(p)
        p = p - g * at(p) / max(g @ g, 1e-3) * .8
    line.append(p.copy())
    if len(line) > 200 and np.linalg.norm(p - line[0]) < .15:
        break
line = np.array(line[:-1])


def smooth(line, times):
    for _ in range(times):
        line = (np.roll(line, 1, 0) + line * 2 + np.roll(line, -1, 0)) / 4
    return line


def clear(line, least):
    """Pushes points away that have come too close to the garden."""
    z, x = np.nonzero(edge_cells)
    e = np.stack([ax[x], ax[z]], 1)
    for i, q in enumerate(line):
        d = q - e
        l = np.linalg.norm(d, axis=1)
        k = np.argmin(l)
        if l[k] < least:
            line[i] = q + d[k] / l[k] * (least - l[k])
    return line


edge_cells = land & ~(np.roll(land, 1, 0) & np.roll(land, -1, 0) & np.roll(land, 1, 1) & np.roll(land, -1, 1))
for _ in range(14):            # long soft bends that still keep their distance
    line = clear(smooth(line, 60), AWAY - .15)
for _ in range(60):            # straight along the platform, soft everywhere else; little room on the left
    side = line[:, 0] - STATION[0]
    k = np.clip((np.abs(side) - np.where(side < 0, 1.2, 2.4)) / np.where(side < 0, .5, 5.0), 0, 1)
    k = np.where((line[:, 1] > 70) & (line[:, 1] < 82), 1 - k * k * (3 - 2 * k), 0)
    line[:, 1] = line[:, 1] * (1 - k) + (STATION[1] + 1.75) * k
    line = clear(smooth(line, 45), AWAY - .30)
line = clear(smooth(line, 140), .62)
line = smooth(line, 30)


def even(line, step):
    c = np.vstack([line, line[:1]])
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))])
    k = int(round(d[-1] / step))
    q = np.linspace(0, d[-1], k + 1)[:-1]
    return np.stack([np.interp(q, d, c[:, 0]), np.interp(q, d, c[:, 1])], 1), d[-1]


line, length = even(line, STEP)
z, x = np.nonzero(R != 255)
tiles = np.stack([x + .5, z + .5], 1)
near = np.array([np.argmin(((tiles - q) ** 2).sum(1)) for q in line])
reg = R[z[near], x[near]].astype(int)
h = L[z[near], x[near]] * m['step']
k = int(9 / STEP)
w = np.exp(-(np.arange(-k, k + 1) * STEP / 3.6) ** 2)
h = np.array([np.sum(w * h[(np.arange(-k, k + 1) + i) % len(h)]) for i in range(len(h))]) / w.sum()
# runs of regions along the line, a few stray points between two of them are ignored
K = len(line)
for _ in range(12):
    for i in range(K):
        win = reg[(np.arange(-6, 7) + i) % K]
        reg[i] = np.bincount(win).argmax()
runs, i0 = [], next(i for i in range(K) if reg[i] != reg[i - 1])
i = i0
while True:
    j = i
    while reg[j % K] == reg[i % K]:
        j += 1
    runs.append([ids[reg[i % K]], i % K, j - i])
    i = j
    if i % K == i0:
        break
print('length %.1f tiles, %d points' % (length, K), runs)
# every other region gets a stop where the way inland is short and level, away from the borders
stops = {}
tan = np.roll(line, -1, 0) - np.roll(line, 1, 0)
tan /= np.linalg.norm(tan, axis=1, keepdims=True)
ta, tb = np.roll(tan, 6, 0), np.roll(tan, -6, 0)
turn = np.abs(ta[:, 0] * tb[:, 1] - ta[:, 1] * tb[:, 0])
slope = np.abs(np.roll(h, -5) - np.roll(h, 5))
gap = np.linalg.norm(tiles[near] - line, axis=1)
C = {r['id']: (r['cx'], r['cz']) for r in m['regions']}
for rid, a, cnt in runs:
    if rid == 'polana':
        stops[rid] = int(np.argmin(np.linalg.norm(line - np.array([STATION[0], STATION[1] + 1.75]), axis=1)))
        continue
    best, top = None, 1e9
    for o in range(int(cnt * .22), int(cnt * .78)):
        q = (a + o) % K
        inland = np.linalg.norm(line[q] - np.array(C[rid]))
        s = turn[q] * 6 + slope[q] * 8 + abs(gap[q] - gap.min()) * 2 + inland * .10
        if s < top:
            best, top = q, s
    stops[rid] = int(best)
print(stops, {k: [round(float(v), 1) for v in line[i]] + [round(float(h[i]), 2)] for k, i in stops.items()})
bend = np.linalg.norm(np.roll(tan, -1, 0) - tan, axis=1) / STEP
print('radius of the tightest bend: %.1f at' % (1 / bend.max()), line[bend.argmax()].round(1), 'closest to the edge: %.2f' % (gap.min() - .5))
json.dump({'step': length / K, 'points': [[round(float(a), 3), round(float(b), 3), round(float(c), 3)] for (a, c), b in zip(line, h)], 'runs': runs, 'stops': stops},
          open(os.path.join(HERE, 'data/railway.json'), 'w', encoding='utf8', newline='\n'), separators=(',', ':'))
try:
    from PIL import Image, ImageDraw
    Z = 8
    im = Image.new('RGB', ((n + 16) * Z, (n + 16) * Z), (24, 28, 36)); d = ImageDraw.Draw(im)
    pal = [(120, 190, 90), (190, 150, 80), (90, 150, 210), (170, 170, 180), (230, 180, 90), (200, 120, 200)]
    for a, b in zip(z, x):
        d.rectangle([(b + 8) * Z, (a + 8) * Z, (b + 9) * Z - 1, (a + 9) * Z - 1], fill=tuple(int(v * (.55 + .12 * L[a, b])) for v in pal[R[a, b]]))
    d.line([((q[0] + 8) * Z, (q[1] + 8) * Z) for q in np.vstack([line, line[:1]])], fill=(255, 240, 200), width=4)
    for rid, i in stops.items():
        q = line[i]
        d.ellipse([(q[0] + 8) * Z - 9, (q[1] + 8) * Z - 9, (q[0] + 8) * Z + 9, (q[1] + 8) * Z + 9], fill=(230, 60, 60))
    im.save(os.path.join(HERE, 'shots/railway.png'))
except ImportError:
    pass
