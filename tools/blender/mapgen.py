"""World map generator.
blender -b --factory-startup --python tools/blender/mapgen.py -- <project_root>

Everything is defined by smooth scalar fields in (u, v) screen space (u = right, v = down for
the default camera). Iso-lines become constraints of one planar triangulation, so regions,
terraces, shores and diorama walls always share vertices.

Outputs: assets/world/terrain.glb, map_static.png, ground_tint.png and data/map.json
"""
import base64
import json
import math
import os
import random
import struct
import sys
import zlib
from collections import defaultdict

import numpy as np
from mathutils.geometry import delaunay_2d_cdt
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from hc.geo import *  # noqa: E402,F403

ROOT = sys.argv[sys.argv.index('--') + 1]
S = 96                       # map size in tiles
CX, CZ = 48.0, 62.0          # where (u, v) = (0, 0) sits on the tile grid
STEP = 1.15                  # terrace height
WATER_Y = -0.20
DEPTH = 5.2                  # diorama wall depth
R2 = math.sqrt(0.5)

REGIONS = [
    # id, (u, v), radius, grass colour
    ('polana', (0.0, 0.0), 15.6, '#90bd4e'),
    ('grzadka', (-25.5, 0.5), 15.2, '#a3b552'),
    ('staw', (25.5, 0.0), 15.6, '#7fbd62'),
    ('skalniak', (13.2, -22.0), 15.4, '#9aae6d'),
    ('sad', (-13.0, -22.0), 15.4, '#b9b04c'),
    ('klosz', (0.3, -43.5), 15.0, '#62b06a'),
]
RI = {r[0]: i for i, r in enumerate(REGIONS)}


def uv(x, z):
    return ((x - CX) - (z - CZ)) * R2, ((x - CX) + (z - CZ)) * R2


def xz(u, v):
    return CX + (u + v) * R2, CZ + (v - u) * R2


def n2(x, z, f, seed):
    p = np.stack([np.asarray(x, float) * f, np.full(np.shape(x), 7.7), np.asarray(z, float) * f], -1).reshape(-1, 3)
    return (vnoise(p, seed).reshape(np.shape(x)) - 0.5) * 2


def smn(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


# --- scalar fields (negative = inside) ---------------------------------------
def f_island(x, z):
    u, v = uv(x, z)
    d = None
    for _, (cu, cv), r, _c in REGIONS:
        e = np.hypot(u - cu, v - cv) - r
        d = e if d is None else smn(d, e, 4.0)
    return d + n2(x, z, 0.16, 1) * 1.3 + n2(x, z, 0.45, 2) * 0.45


def region_fields(x, z):
    u, v = uv(x, z)
    w = n2(x, z, 0.15, 3) * 2.6
    w2 = n2(x, z, 0.15, 4) * 2.6
    return [np.hypot(u + w - cu, v + w2 - cv) - r for _, (cu, cv), r, _c in REGIONS]


def f_level(k):
    """Terrace k: negative where ground is at least at level k."""
    def f(x, z):
        u, v = uv(x, z)
        w = n2(x, z, 0.12, 10 + k) * 1.7 + n2(x, z, 0.33, 20 + k) * 0.55
        if k == 1:
            d = v + 9.6 + 1.9 * np.sin(u * 0.17 + 0.6) + w
            d = np.where(np.abs(u) > 13, d, d)
            return d
        if k == 2:
            back = v + 31.5 + 1.6 * np.sin(u * 0.2) + w
            rock = np.hypot((u - 18.5) / 1.25, v + 25.5) - 5.2 + w * 0.6
            stump = np.hypot(u + 17.0, v + 28.5) - 6.8 + w * 0.5
            return np.minimum(np.minimum(back, rock), stump)
        back = v + 51.5 + w
        rock = np.hypot(u - 20.5, v + 28.2) - 2.9 + w * 0.4
        return np.minimum(back, rock)
    return f


BROOK = [(3.2, -9.0), (5.0, -7.2), (7.6, -6.2), (9.6, -3.4), (10.2, 0.2), (12.6, 2.4), (16.0, 2.2), (19.0, 1.2)]


def f_water(x, z):
    u, v = uv(x, z)
    wob = n2(x, z, 0.3, 30) * 0.8
    pond = np.hypot((u - 25.8) / 1.18, v - 1.4) - 7.2 + wob
    pond = np.maximum(pond, -(np.hypot(u - 28.6, v + 0.6) - 1.9 + wob * 0.4))      # islet
    pts = spline([(a, b, 0) for a, b in BROOK], 6)[:, :2]
    d = np.full(np.shape(u), 1e9)
    for a, b in zip(pts[:-1], pts[1:]):
        ab = b - a
        t = np.clip(((u - a[0]) * ab[0] + (v - a[1]) * ab[1]) / (ab @ ab), 0, 1)
        d = np.minimum(d, np.hypot(u - a[0] - ab[0] * t, v - a[1] - ab[1] * t))
    brook = d - 0.95 + wob * 0.18
    pool = np.hypot(u - 3.4, v + 8.4) - 1.75 + wob * 0.3
    return smn(smn(pond, brook, 1.2), pool, 0.8)


def height(x, z):
    """Continuous part of the relief: river beds and shores (terraces are added per triangle)."""
    w = f_water(x, z)
    t = np.clip((1.05 - w) / 2.3, 0, 1)
    return -0.85 * t * t * (3 - 2 * t)


# --- iso-line extraction -----------------------------------------------------
RES = 4
G = np.arange(0, S * RES + 1) / RES
GX, GZ = np.meshgrid(G, G, indexing='ij')


def isolines(F, spacing=0.5, keep=None):
    s = F < 0
    c = (s[:-1, :-1].astype(int) + s[1:, :-1] + s[:-1, 1:] + s[1:, 1:])
    cells = np.argwhere((c > 0) & (c < 4))
    link = defaultdict(list)
    pos = {}

    def cross(a, b):
        k = (a, b) if a < b else (b, a)
        if k not in pos:
            fa, fb = F[k[0]], F[k[1]]
            t = fa / (fa - fb)
            pos[k] = ((k[0][0] + (k[1][0] - k[0][0]) * t) / RES, (k[0][1] + (k[1][1] - k[0][1]) * t) / RES)
        return k

    for i, j in cells:
        q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
        e = [cross(q[a], q[(a + 1) % 4]) for a in range(4) if s[q[a]] != s[q[(a + 1) % 4]]]
        for a, b in ([(e[0], e[1])] if len(e) == 2 else [(e[0], e[1]), (e[2], e[3])]):
            link[a].append(b)
            link[b].append(a)
    out, seen = [], set()
    starts = [k for k, v in link.items() if len(v) == 1] + list(link)
    for st in starts:
        if st in seen:
            continue
        line, cur, prev = [st], st, None
        seen.add(st)
        while True:
            nx = [k for k in link[cur] if k != prev and k not in seen]
            if not nx:
                break
            prev, cur = cur, nx[0]
            seen.add(cur)
            line.append(cur)
        closed = len(line) > 2 and line[0] in link[line[-1]]
        P = np.array([pos[k] for k in line])
        if len(P) < 4:
            continue
        out.append((resample(P, spacing, closed), closed))
    if keep is not None:
        out = [(p, c) for p, c in out if keep(p)]
    return out


def resample(P, d, closed):
    if closed:
        P = np.vstack([P, P[:1]])
    # light smoothing keeps organic curves free of grid noise
    for _ in range(2):
        Q = P.copy()
        Q[1:-1] = P[1:-1] * 0.5 + (P[:-2] + P[2:]) * 0.25
        if closed:
            Q[0] = Q[-1] = P[0] * 0.5 + (P[1] + P[-2]) * 0.25
        P = Q
    seg = np.linalg.norm(np.diff(P, axis=0), axis=1)
    t = np.concatenate([[0], np.cumsum(seg)])
    n = max(int(round(t[-1] / d)), 3)
    s = np.linspace(0, t[-1], n + 1)
    R = np.stack([np.interp(s, t, P[:, 0]), np.interp(s, t, P[:, 1])], 1)
    return R[:-1] if closed else R


# --- triangulation -----------------------------------------------------------
print('fields...', flush=True)
FI = f_island(GX, GZ)
FR = np.stack(region_fields(GX, GZ))
FL = {k: f_level(k)(GX, GZ) for k in (1, 2, 3)}
FW = f_water(GX, GZ)
inside_pad = lambda p: True
lines = []
lines += [('isl', p, c) for p, c in isolines(FI)]
for i in range(len(REGIONS)):
    oth = np.min(np.delete(FR, i, 0), axis=0)
    F = FR[i] - oth
    F = np.where(FI < 1.5, F, np.abs(F) + 1)      # only trace borders on land
    lines += [('reg', p, c) for p, c in isolines(F, 0.6)]
for k in (1, 2, 3):
    lines += [('lvl', p, c) for p, c in isolines(np.where(FI < 1.0, FL[k], 1.0), 0.45)]
for w in (1.0, 0.45, -0.1, -0.7):
    lines += [('wat', p, c) for p, c in isolines(np.where(FI < 0.8, FW - w, 1.0), 0.6)]

V, E, kinds = [], [], []
for kind, p, closed in lines:
    o = len(V)
    V += [Vector((float(a), float(b))) for a, b in p]
    n = len(p)
    for i in range(n if closed else n - 1):
        E.append((o + i, o + (i + 1) % n))
        kinds.append(kind)
rnd = random.Random(5)
FIg = lambda x, z: float(f_island(np.array([x]), np.array([z]))[0])
for gx in np.arange(1.0, S, 2.0):
    for gz in np.arange(1.0, S, 2.0):
        x, z = gx + rnd.uniform(-0.5, 0.5), gz + rnd.uniform(-0.5, 0.5)
        i, j = int(round(x * RES)), int(round(z * RES))
        if FI[min(i, S * RES), min(j, S * RES)] < -0.8:
            V.append(Vector((x, z)))
print('cdt', len(V), len(E), flush=True)
cv, ce, cf, _ov, oe, _of = delaunay_2d_cdt(V, E, [], 0, 1e-3, True)
cv = np.array([(p.x, p.y) for p in cv])
hard = {}
for e, src in zip(ce, oe):
    ks = {kinds[s] for s in src if s < len(kinds)}
    if ks & {'isl', 'reg', 'lvl'}:
        hard[tuple(sorted(e))] = ks
tri = np.array([f for f in cf if len(f) == 3])
cen = cv[tri].mean(1)
cr2 = lambda a, b: a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]
area = np.abs(cr2(cv[tri[:, 1]] - cv[tri[:, 0]], cv[tri[:, 2]] - cv[tri[:, 0]])) / 2
et = defaultdict(list)
for t, f in enumerate(tri):
    for a in range(3):
        et[tuple(sorted((int(f[a]), int(f[(a + 1) % 3]))))].append(t)
par = list(range(len(tri)))


def find(a):
    while par[a] != a:
        par[a] = par[par[a]]
        a = par[a]
    return a


for e, ts in et.items():
    if len(ts) == 2 and e not in hard:
        par[find(ts[0])] = find(ts[1])
root = np.array([find(t) for t in range(len(tri))])
t_in = f_island(cen[:, 0], cen[:, 1]) < 0
t_reg = np.argmin(np.stack(region_fields(cen[:, 0], cen[:, 1])), 0)
t_lvl = sum((f_level(k)(cen[:, 0], cen[:, 1]) < 0).astype(int) for k in (1, 2, 3))
for r in np.unique(root):
    m = root == r
    a = area[m]
    t_in[m] = a[t_in[m]].sum() > a.sum() / 2
    for arr in (t_reg, t_lvl):
        vals = arr[m]
        arr[m] = max(set(vals.tolist()), key=lambda q: a[vals == q].sum())
# crumbs of region / level smaller than 3 tiles join a neighbour
print('tris', len(tri), 'land', int(t_in.sum()), flush=True)

hv = height(cv[:, 0], cv[:, 1])


# --- meshes ------------------------------------------------------------------
def flat_rows(P, N, C, ao=1.0):
    g = Geo(P, N, C)
    return pack(g, g.C, np.full((len(g), 3), ao))


def top_mesh(sel, y_of):
    P = np.zeros((len(sel), 3, 3))
    for i, t in enumerate(sel):
        f = tri[t]
        q = cv[f]
        if cr2(q[1] - q[0], q[2] - q[0]) > 0:
            f = f[::-1]
            q = q[::-1]
        for k in range(3):
            P[i, k] = (q[k][0], y_of(t, f[k]), q[k][1])
    return P


def chains(edges):
    """edges: list of (a, b) directed with the solid side on the left. -> list of vertex chains"""
    nxt = defaultdict(list)
    indeg = defaultdict(int)
    for a, b in edges:
        nxt[a].append(b)
        indeg[b] += 1
    out = []
    used = set()
    starts = [a for a in nxt if indeg[a] == 0] + list(nxt)
    for st in starts:
        while any((st, b) not in used for b in nxt[st]):
            line, cur = [st], st
            while True:
                opts = [b for b in nxt[cur] if (cur, b) not in used]
                if not opts:
                    break
                b = opts[0]
                used.add((cur, b))
                line.append(b)
                cur = b
                if cur == st:
                    break
            out.append(line)
    return out


def strip(line, top_y, prof_fn, sub=2, seed=0.0, owner=None, ring=None):
    """Sweep a profile along a chain (or a closed ring of points). prof_fn(s, i) -> [(outward, dy, colour, ao), ...]."""
    closed = ring is not None or line[0] == line[-1]
    P = ring if ring is not None else cv[line[:-1] if closed else line]
    m = len(P)
    idx = []
    pts, own = [], []
    for i in range(m if closed else m - 1):
        a, b = P[i], P[(i + 1) % m]
        for k in range(sub):
            pts.append(a + (b - a) * k / sub)
            own.append(owner[i] if owner else 0)
    if not closed:
        pts.append(P[-1])
        own.append(owner[-1] if owner else 0)
    pts = np.array(pts)
    n = len(pts)
    if closed:
        tan = np.roll(pts, -2, 0) - np.roll(pts, 2, 0)
    else:
        ext = np.vstack([2 * pts[0] - pts[1], pts, 2 * pts[-1] - pts[-2]])
        tan = ext[2:] - ext[:-2]
    tan /= np.linalg.norm(tan, axis=1, keepdims=True) + 1e-9
    nor = np.stack([tan[:, 1], -tan[:, 0]], 1)      # to the right of travel = open side
    O, DY, CC, AA = prof_fn(pts)                     # (n, k), (n, k), (n, k, 3), (n, k)
    k = O.shape[1]
    V3 = np.stack([pts[:, None, 0] + nor[:, None, 0] * O, top_y + DY, pts[:, None, 1] + nor[:, None, 1] * O], -1).reshape(-1, 3)
    C, A = CC.reshape(-1, 3), AA.reshape(-1)
    F, FO = [], []
    for i in range(n if closed else n - 1):
        i2 = (i + 1) % n
        for j in range(k - 1):
            a, b, c, d = i * k + j, i2 * k + j, i2 * k + j + 1, i * k + j + 1
            F += [(a, b, c), (a, c, d)]
            FO += [own[i]] * 2
    F, FO = np.array(F), np.array(FO)
    T = V3[F]
    fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    # orient outward (towards the open side), judged on a sample of faces
    q = np.linspace(0, len(F) - 1, 240).astype(int)
    c2 = T.mean(1)[q][:, [0, 2]]
    near = np.argmin(((c2[:, None] - pts[None]) ** 2).sum(-1), 1)
    ok = fn[q, 0] * nor[near, 0] + fn[q, 2] * nor[near, 1] + fn[q, 1] * 0.2
    if (ok < 0).mean() > 0.5:
        F = F[:, ::-1]
    N = smooth_normals(V3[F], 62)
    g = Geo(V3[F], N, C[F])
    return g, A[F], FO


SOIL = np.array([hx(c) for c in ('#6f4a33', '#8d6040', '#a97849', '#c08d57', '#96684a', '#7a5142')])


def rows_of(n, rows):
    """rows: list of (outward, dy, colour, ao) with scalars or per-point arrays."""
    f = lambda a: np.broadcast_to(np.asarray(a, float), (n,))
    col = lambda c: np.broadcast_to(np.asarray(c, float), (n, 3))
    return (np.stack([f(r[0]) for r in rows], 1), np.stack([f(r[1]) for r in rows], 1), np.stack([col(r[2]) for r in rows], 1), np.stack([f(r[3]) for r in rows], 1))


def cliff_prof(level_h, grass):
    def f(P):
        x, z = P[:, 0], P[:, 1]
        a, b = n2(x, z, 1.7, 40), n2(x, z, 0.8, 41)
        lip = 0.17 + 0.05 * a
        drop = 0.17 + 0.11 * np.abs(n2(x, z, 2.6, 42))
        g0, g1 = hx(grass), dark(hx(grass), 0.12)
        r = [(-0.10, 0.012, light(g0, 0.05), 1.0), (lip * 0.8, 0.0, light(g0, 0.12), 1.0), (lip, -0.06, g0, 0.98), (lip * 0.92, -drop, g1, 0.8),
             (0.03, -drop - 0.03, SOIL[0], 0.3)]
        for q, w in ((0.45, 3), (0.8, 2)):
            y = -drop - (level_h - drop) * q
            t = (0.5 + 0.5 * b)[:, None]
            r.append((0.05 + 0.09 * q + 0.09 * n2(x, z + y * 3, 1.5, 43), y, SOIL[1] * (1 - t) + SOIL[w] * t, 0.62 + 0.2 * q))
        r.append((0.20 + 0.05 * a, -level_h - 0.02, SOIL[0], 0.45))
        return rows_of(len(P), r)
    return f


def wall_prof(depth, grass, least=-9.0):
    def f(P):
        x, z = P[:, 0], P[:, 1]
        a = n2(x, z, 1.7, 50)
        lip = 0.22 + 0.07 * a
        drop = 0.22 + 0.16 * np.abs(n2(x, z, 2.4, 51))
        g0, g1 = hx(grass), dark(hx(grass), 0.15)
        r = [(-0.12, 0.012, light(g0, 0.05), 1.0), (lip * 0.8, 0.0, light(g0, 0.12), 1.0), (lip, -0.07, g0, 0.98), (lip * 0.92, -drop, g1, 0.78),
             (0.02, -drop - 0.04, SOIL[0], 0.32)]
        for q, c in ((0.12, 0), (0.26, 1), (0.42, 3), (0.60, 2), (0.80, 5), (1.0, 5)):
            y = -drop - (depth - drop) * q
            o = 0.06 - 0.10 * q - 0.9 * q * q + 0.24 * n2(x, z + y * 1.7, 0.9, 52) + 0.10 * n2(x, z + y * 3, 2.1, 53)
            t = (0.5 + 0.5 * n2(x, z + y, 1.3, 54))[:, None]
            r.append((np.maximum(o, least), y + 0.16 * n2(x, z, 0.6, 60 + c), SOIL[c] * (1 - t) + light(SOIL[c], 0.25) * t, 0.62 + 0.3 * min(1, q * 2)))
        return rows_of(len(P), r)
    return f


print('meshes...', flush=True)
meshes = []
tops = {}
for i, (rid, _c, _r, grass) in enumerate(REGIONS):
    sel = np.where(t_in & (t_reg == i))[0]
    P3 = top_mesh(sel, lambda t, v_: t_lvl[t] * STEP + hv[v_])
    N = smooth_normals(P3, 60)
    meshes.append((f'top_{rid}', flat_rows(P3, N, hx(grass))))
    wsel = [t for t in sel if f_water(cen[t:t + 1, 0], cen[t:t + 1, 1])[0] < 0.62]
    if wsel:
        W3 = top_mesh(wsel, lambda t, v_: WATER_Y)
        meshes.append((f'water_{rid}', flat_rows(W3, np.broadcast_to([0, 1.0, 0], W3.shape), hx('#5fb3c4'))))

# directed boundary edges: solid side on the left when seen from above (x right, z down)
cliff_e = defaultdict(list)
wall_e = defaultdict(list)
owner_c = {}
for e, ts in et.items():
    sides = [t for t in ts if t_in[t]]
    if not sides:
        continue

    def directed(t):
        f = [int(q) for q in tri[t]]
        q = cv[f]
        if cr2(q[1] - q[0], q[2] - q[0]) < 0:
            f = f[::-1]
        for a in range(3):
            if {f[a], f[(a + 1) % 3]} == set(e):
                return (f[a], f[(a + 1) % 3])

    if len(sides) == 1:
        t = sides[0]
        wall_e[(t_reg[t], -1, t_lvl[t])].append(directed(t))
    else:
        a, b = sides
        if t_reg[a] != t_reg[b]:
            for p, q in ((a, b), (b, a)):
                wall_e[(t_reg[p], t_reg[q], t_lvl[p])].append(directed(p))
        if t_lvl[a] != t_lvl[b]:
            hi, lo = (a, b) if t_lvl[a] > t_lvl[b] else (b, a)
            d = directed(hi)
            cliff_e[(t_lvl[hi], t_lvl[lo])].append(d)
            owner_c[d] = t_reg[hi]

cl = defaultdict(list)
for (hi, lo), es in cliff_e.items():
    for ch in chains(es):
        own = [owner_c[(ch[i], ch[i + 1])] for i in range(len(ch) - 1)]
        own = own + own[-1:]
        g, ao, fo = strip(ch, hi * STEP, cliff_prof((hi - lo) * STEP, REGIONS[max(set(own), key=own.count)][3]), owner=own)
        for r in set(own):
            m = fo == r
            sub = g._take(m)
            cl[r].append((sub, ao[m]))
for r, lst in cl.items():
    g = join([a for a, _ in lst])
    ao = np.concatenate([b for _, b in lst])
    meshes.append((f'cliff_{REGIONS[r][0]}', pack(g, g.C, ao)))

wl = defaultdict(list)
wall_ends = defaultdict(list)
for (r, nb, lv), es in wall_e.items():
    for ch in chains(es):
        g, ao, _ = strip(ch, lv * STEP, wall_prof(DEPTH + lv * STEP, REGIONS[r][3]), sub=1)
        wl[(r, nb)].append((g, ao))
        if ch[0] != ch[-1]:
            for v_ in (ch[0], ch[-1]):
                wall_ends[int(v_)].append((lv, r, nb))
# where walls of different height meet, each bends its own way and leaves a crack: a round corner of soil closes it
corners = 0
for v_, es in wall_ends.items():
    for side in {-1 if nb < 0 else r for _, r, nb in es}:
        mine = [e for e in es if (-1 if e[2] < 0 else e[1]) == side]
        if len({e[0] for e in mine}) < 2:
            continue
        lv, r, nb = max(mine)
        a = np.linspace(0, 2 * math.pi, 15)[:-1]
        g, ao, _ = strip(None, lv * STEP - 0.004, wall_prof(DEPTH + lv * STEP, REGIONS[r][3], -0.04), sub=1, ring=cv[v_] + 0.125 * np.stack([np.cos(a), np.sin(a)], 1))
        wl[(r, nb)].append((g, ao))
        corners += 1
print('corners', corners, flush=True)
for (r, nb), lst in wl.items():
    g = join([a for a, _ in lst])
    ao = np.concatenate([b for _, b in lst])
    meshes.append((f'wall_{REGIONS[r][0]}_{"out" if nb < 0 else REGIONS[nb][0]}', pack(g, g.C, ao)))

os.makedirs(os.path.join(ROOT, 'assets/world'), exist_ok=True)
write_glb(os.path.join(ROOT, 'assets/world/terrain.glb'), meshes)
print('terrain tris', sum(len(m[1][1]) for m in meshes), 'nodes', len(meshes), flush=True)


# --- tile data ---------------------------------------------------------------
tx, tz = np.meshgrid(np.arange(S) + 0.5, np.arange(S) + 0.5, indexing='ij')
lvl_c = sum((f_level(k)(tx, tz) < 0).astype(int) for k in (1, 2, 3))
reg_c = np.argmin(np.stack(region_fields(tx, tz)), 0)
isl_c = f_island(tx, tz)
wat_c = f_water(tx, tz)
flat = np.ones((S, S), bool)
for dx in (-0.5, -0.25, 0, 0.25, 0.5):
    for dz in (-0.5, -0.25, 0, 0.25, 0.5):
        for k in (1, 2, 3):
            fk = f_level(k)(tx + dx, tz + dz)
            flat &= (fk < 0) == (lvl_c >= k)
near_cliff = np.zeros((S, S), bool)
for k in (1, 2, 3):
    fk = f_level(k)(tx, tz)
    near_cliff |= (fk > 0) & (fk < 0.85)
land = isl_c < -0.15
walk = land & flat & (isl_c < -0.45) & (wat_c > 0.75)
build = walk & (isl_c < -0.95) & (wat_c > 1.0) & flat
region = np.where(land, reg_c, 255).astype(np.uint8)
level = lvl_c.astype(np.uint8)
flags = (walk * 1 + build * 2 + ((wat_c < 0.6) & land) * 4).astype(np.uint8)


def tile_at(u, v):
    x, z = xz(u, v)
    return int(x), int(z)


def find_link(u, v, du, dv, reach=3.2):
    """Lower tile and upper tile across a terrace edge, searched along (du, dv) from (u, v)."""
    k = math.hypot(du, dv)
    du, dv = du / k, dv / k
    lo = hi = None
    for q in np.arange(-reach, reach, 0.1):
        x, z = xz(u + du * q, v + dv * q)
        i, j = int(x), int(z)
        if not walk[i, j]:
            continue
        if lo is None or level[i, j] <= level[lo]:
            if hi is None:
                lo = (i, j)
        if lo is not None and level[i, j] > level[lo] and hi is None:
            hi = (i, j)
    return lo, hi


links = []
for name, u, v in (('stairs', -4.6, -9.6), ('stairs', -10.6, -11.6), ('stairs', 8.6, -11.4), ('stairs', 20.5, -9.0), ('stairs', -21.5, -8.4),
                   ('stairs', 12.4, -22.2), ('stairs', -16.4, -20.8), ('stairs', 3.0, -52.6), ('stairs', 2.5, -31.5), ('stairs', -3.0, -32.0),
                   ('stairs', 9.0, -30.4), ('stairs', -7.8, -29.7)):      # without these two shelves could only be reached through klosz
    lo, hi = find_link(u, v, 0.0, -1.0)
    if name == 'stairs' and (lo is None or hi is None or level[hi] == level[lo]):
        lo, hi = find_link(u, v, 0.35, -1.0)
    if lo and hi and level[hi] > level[lo]:
        links.append(dict(kind='stairs', a=[int(q) for q in lo], b=[int(q) for q in hi]))
    else:
        print('no link near', u, v, lo, hi)


def find_bridge(u, v, du, dv):
    k = math.hypot(du, dv)
    du, dv = du / k, dv / k
    a = b = None
    for q in np.arange(0, 6, 0.1):
        i, j = tile_at(u - du * q, v - dv * q)
        if walk[i, j]:
            a = (i, j)
            break
    for q in np.arange(0, 6, 0.1):
        i, j = tile_at(u + du * q, v + dv * q)
        if walk[i, j]:
            b = (i, j)
            break
    return a, b


for u, v, du, dv in ((8.8, -4.9, 1.0, -0.75), (16.4, 2.2, 0.1, 1.0)):
    a, b = find_bridge(u, v, du, dv)
    if a and b:
        links.append(dict(kind='bridge', a=[int(q) for q in a], b=[int(q) for q in b]))
    else:
        print('no bridge near', u, v, a, b)
for l in links:       # keep both ends clear of buildings
    for (i, j) in (l['a'], l['b']):
        flags[i, j] = 1
    ax, az = l['a']
    bx, bz = l['b']
    for t in np.linspace(0, 1, 9):
        i, j = int(ax + 0.5 + (bx - ax) * t), int(az + 0.5 + (bz - az) * t)
        flags[i, j] &= 0xFD
print('links', len(links), 'buildable', {REGIONS[i][0]: int((build & (reg_c == i)).sum()) for i in range(6)}, flush=True)


# --- textures ----------------------------------------------------------------
def png(path, arr):
    h, w, c = arr.shape
    raw = b''.join(b'\0' + arr[y].tobytes() for y in range(h))

    def ch(t, d):
        return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, {3: 2, 4: 6, 1: 0}[c], 0, 0, 0)) + ch(b'IDAT', zlib.compress(raw, 9)) + ch(b'IEND', b''))


T = S * 4
px = (np.arange(T) + 0.5) / 4
PX, PZ = np.meshgrid(px, px, indexing='ij')
lv = sum((f_level(k)(PX, PZ) < 0).astype(float) for k in (1, 2, 3)) * STEP
isl = f_island(PX, PZ)
lv = np.where(isl < 0, lv, -3)


def blur(a, r):
    k = np.exp(-np.linspace(-2, 2, 2 * r + 1) ** 2)
    k /= k.sum()
    a = np.apply_along_axis(lambda m: np.convolve(np.pad(m, r, 'edge'), k, 'valid'), 0, a)
    return np.apply_along_axis(lambda m: np.convolve(np.pad(m, r, 'edge'), k, 'valid'), 1, a)


occ = np.zeros_like(lv)
for r, w in ((2, 0.55), (5, 0.45)):
    occ += w * np.clip(blur(np.maximum(lv, -0.2), r) - np.maximum(lv, -0.2), 0, 1.2) / 0.6
ao = np.clip(1 - occ * 0.75, 0.35, 1)
wat = f_water(PX, PZ)
shore = np.clip(0.5 - wat * 0.18, 0, 1)                 # 0.5 = brim, 1 = deep
u, v = uv(PX, PZ)
gravel = np.clip(1 - np.abs(wat - 0.75) / 0.55, 0, 1)
rocky = np.clip(1.2 - np.hypot(u - 17, v + 24) / 11 + n2(PX, PZ, 0.25, 70) * 0.8, 0, 1) * (reg_c.repeat(4, 0).repeat(4, 1) == RI['skalniak'])
gravel = np.maximum(gravel, blur(rocky.astype(float), 3) * 0.85)
edge = np.clip(-isl / 2.2, 0, 1)
stat = np.stack([ao, shore, gravel, edge], -1)
png(os.path.join(ROOT, 'assets/world/map_static.png'), (np.transpose(stat, (1, 0, 2)) * 255).round().astype(np.uint8))

FRt = np.stack(region_fields(tx, tz))
w = np.exp(-(FRt - FRt.min(0)) / 0.9)
w /= w.sum(0)
cols = np.array([hx(r[3]) for r in REGIONS])
tint = np.einsum('kij,kc->ijc', w, cols)
png(os.path.join(ROOT, 'assets/world/ground_tint.png'), (np.transpose(tint, (1, 0, 2)) * 255).round().astype(np.uint8))

b64 = lambda a: base64.b64encode(np.transpose(a).astype(np.uint8).tobytes()).decode()      # row = z
regs = []
for i, (rid, (cu, cv_), r, grass) in enumerate(REGIONS):
    x, z = xz(cu, cv_)
    nbs = sorted({REGIONS[b][0] for (a, b) in wl if a == i and b >= 0})
    regs.append(dict(id=rid, cx=round(x, 2), cz=round(z, 2), r=r, neighbours=nbs, y=float(STEP * np.median(lvl_c[(reg_c == i) & land]))))
doc = dict(size=S, step=STEP, water_y=WATER_Y, center=[CX, CZ], regions=regs, region=b64(region), level=b64(level), flags=b64(flags), links=links,
           brook=[[round(q, 2) for q in xz(a, b)] for a, b in BROOK])
with open(os.path.join(ROOT, 'data/map.json'), 'w') as f:
    json.dump(doc, f, separators=(',', ':'))
# debug overview: north-west is up, exactly like the default camera
Zm = 10
dbg = np.zeros((S, S, 3))
for i in range(6):
    dbg[(reg_c == i) & land] = cols[i]
dbg *= (0.62 + 0.19 * lvl_c)[..., None]
dbg[(wat_c < 0.45) & land] = hx('#4aa3c8')
dbg[land & ~walk & (wat_c > 0.45)] *= 0.55
dbg[land & walk & ~build] *= 0.85
for l in links:
    for e in ('a', 'b'):
        dbg[tuple(l[e])] = hx('#ff2060') if l['kind'] == 'stairs' else hx('#ff9020')
W2 = 900
uu, vv = np.meshgrid(np.linspace(-46, 46, W2), np.linspace(-62, 20, int(W2 * 82 / 92)))
xx, zz = xz(uu, vv)
ii, jj = np.clip(xx.astype(int), 0, S - 1), np.clip(zz.astype(int), 0, S - 1)
im = dbg[ii, jj]
grid = (np.abs(uu % 10) < 0.06) | (np.abs(vv % 10) < 0.06)
im = np.where(grid[..., None], im * 0.7 + 0.25, im)
im[(np.abs(uu) < 0.1) | (np.abs(vv) < 0.1)] = 1
png(os.path.join(ROOT, 'shots/map.png'), (np.clip(im, 0, 1) * 255).astype(np.uint8))
print('MAP OK', flush=True)
