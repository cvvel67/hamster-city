"""Hamster City geometry kernel.

Models are triangle soups with per-corner attributes, so every generator can
paint, animate and shade its own faces without caring about topology.
Space: Y up, the front of a model looks at +Z, 1 unit = 1 map tile.

Vertex layout written to GLB (read by assets/shaders/world.gdshader):
  COLOR.rgb  painted albedo (sRGB values)      COLOR.a  baked ambient occlusion
  UV.x       gloss 0..1                        UV.y     window glow id 0..1
  UV2.x      animation amplitude / speed       UV2.y    recolour mask
  CUSTOM0    animation pivot xyz + anim code (integer part) and phase (fraction)
"""
import json
import math
import struct

import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

# --- animation codes shared with the shader ---------------------------------
SPIN_X, SPIN_Y, SPIN_Z = 1, 2, 3
SWAY, BOB, POP, SMOKE, ORBIT = 4, 5, 6, 7, 8
CLOCK_H, CLOCK_M, NEEDLE, WIND, FLAME, ROCK_Z, ROCK_X, BUBBLE, FLAP = 9, 10, 11, 12, 13, 14, 15, 16, 17


# --- colour helpers ----------------------------------------------------------
def hx(c):
    if isinstance(c, str):
        c = c.lstrip('#')
        return np.array([int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])
    return np.asarray(c, dtype=float)


def mix(a, b, t):
    return hx(a) * (1 - t) + hx(b) * t


def light(c, t=0.12):
    return mix(c, '#fff6e0', t)


def dark(c, t=0.15):
    return mix(c, '#3a2438', t)


# --- core --------------------------------------------------------------------
class Geo:
    """Triangle soup: P/N/C are (m,3,3); the other attributes are per corner or per face."""

    __slots__ = ('P', 'N', 'C', 'G', 'E', 'A', 'T', 'V', 'K', 'S')

    def __init__(self, P, N, C):
        m = len(P)
        self.P = np.asarray(P, dtype=float).reshape(m, 3, 3)
        self.N = np.asarray(N, dtype=float).reshape(m, 3, 3)
        C = np.asarray(C, dtype=float)
        if C.ndim == 1:
            C = np.broadcast_to(C, (m, 3, 3)).copy()
        elif C.ndim == 2:
            C = np.repeat(C[:, None, :], 3, axis=1)
        self.C = C
        self.G = np.zeros((m, 3))
        self.E = np.zeros((m, 3))
        self.A = np.zeros((m, 3))
        self.T = np.zeros((m, 3))
        self.V = np.zeros((m, 3))
        self.K = np.zeros(m)
        self.S = np.ones(m)  # 1 = casts / receives baked AO

    def __len__(self):
        return len(self.P)

    def c(self):
        g = Geo.__new__(Geo)
        for k in Geo.__slots__:
            setattr(g, k, getattr(self, k).copy())
        return g

    def __add__(self, o):
        if o is None or (isinstance(o, int) and o == 0):
            return self
        g = Geo.__new__(Geo)
        for k in Geo.__slots__:
            setattr(g, k, np.concatenate([getattr(self, k), getattr(o, k)]))
        return g

    __radd__ = __add__

    # transforms -------------------------------------------------------------
    def move(self, x=0.0, y=0.0, z=0.0):
        d = np.array([x, y, z], dtype=float)
        self.P += d
        self.V += d * (self.K != 0)[:, None]
        return self

    def mat(self, M, about=(0, 0, 0)):
        M = np.asarray(M, dtype=float)
        a = np.array(about, dtype=float)
        self.P = (self.P - a) @ M.T + a
        self.V = np.where((self.K != 0)[:, None], (self.V - a) @ M.T + a, self.V)
        IT = np.linalg.inv(M).T
        self.N = self.N @ IT.T
        self.N /= np.linalg.norm(self.N, axis=2, keepdims=True) + 1e-12
        if np.linalg.det(M) < 0:
            for k in ('P', 'N', 'C', 'G', 'E', 'A', 'T'):
                setattr(self, k, getattr(self, k)[:, ::-1])
        return self

    def rx(self, d, about=(0, 0, 0)):
        return self.mat(rot('x', d), about)

    def ry(self, d, about=(0, 0, 0)):
        return self.mat(rot('y', d), about)

    def rz(self, d, about=(0, 0, 0)):
        return self.mat(rot('z', d), about)

    def scale(self, x, y=None, z=None, about=(0, 0, 0)):
        y = x if y is None else y
        z = x if z is None else z
        return self.mat(np.diag([x, y, z]), about)

    def flipx(self):
        return self.mat(np.diag([-1.0, 1.0, 1.0]))

    def warp(self, fn):
        """Deform by fn(points)->points; normals follow by finite differences."""
        p = self.P.reshape(-1, 3)
        n = self.N.reshape(-1, 3)
        q = fn(p)
        t1 = np.cross(n, np.where(np.abs(n[:, 1:2]) < 0.9, [[0, 1, 0]], [[1, 0, 0]]))
        t1 /= np.linalg.norm(t1, axis=1, keepdims=True)
        t2 = np.cross(n, t1)
        e = 1e-3
        d1 = fn(p + t1 * e) - q
        d2 = fn(p + t2 * e) - q
        nn = np.cross(d1, d2)
        nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-12
        self.P = q.reshape(-1, 3, 3)
        self.N = nn.reshape(-1, 3, 3)
        return self

    # paint / tags -----------------------------------------------------------
    def col(self, c):
        self.C = np.broadcast_to(hx(c), self.C.shape).copy()
        return self

    def paint(self, fn):
        """fn(P(n,3), N(n,3), C(n,3)) -> C(n,3)"""
        s = self.C.shape
        self.C = np.asarray(fn(self.P.reshape(-1, 3), self.N.reshape(-1, 3), self.C.reshape(-1, 3))).reshape(s)
        return self

    def grad(self, c0, c1, y0, y1, axis=1):
        c0, c1 = hx(c0), hx(c1)
        t = np.clip((self.P[..., axis] - y0) / (y1 - y0 + 1e-9), 0, 1)[..., None]
        self.C = c0 * (1 - t) + c1 * t
        return self

    def tone(self, amt):
        """Uniform brighten (+) or darken (-)."""
        self.C = np.clip(self.C * (1 + amt), 0, 1)
        return self

    def gloss(self, g=1.0):
        self.G[:] = g
        return self

    def glow(self, e=1.0):
        self.E[:] = e
        return self

    def tint(self, t=1.0):
        self.T[:] = t
        return self

    def noao(self):
        self.S[:] = 0
        return self

    def anim(self, code, pivot=(0, 0, 0), amp=1.0, phase=0.0):
        self.K[:] = code + min(max(phase, 0.0), 0.98)
        self.V[:] = pivot
        self.A[:] = amp
        return self

    def sway(self, y0=0.0, y1=1.0, amp=1.0, power=1.5):
        """Wind weight that grows with height above y0."""
        self.K[:] = WIND
        self.V[:] = (0, 0, 0)
        self.A = np.clip((self.P[..., 1] - y0) / (y1 - y0 + 1e-9), 0, 1.6) ** power * amp
        return self

    # mesh ops ---------------------------------------------------------------
    def subdiv(self, maxlen):
        for _ in range(8):
            e = np.linalg.norm(self.P[:, [1, 2, 0]] - self.P[:, [0, 1, 2]], axis=2)  # edges 01,12,20
            s = e > maxlen
            cnt = s.sum(1)
            if not cnt.any():
                break
            out = [self._take(cnt == 0)]
            # rotate so patterns become canonical
            for n_split in (1, 2, 3):
                g = self._take(cnt == n_split)
                if len(g) == 0:
                    continue
                sg = s[cnt == n_split]
                if n_split == 1:
                    r = np.argmax(sg, axis=1)
                elif n_split == 2:
                    r = (np.argmin(sg, axis=1) + 1) % 3
                else:
                    r = np.zeros(len(g), dtype=int)
                g._roll(r)
                if n_split == 1:
                    out += [g._sub(((0,), (0, 1), (2,))), g._sub(((0, 1), (1,), (2,)))]
                elif n_split == 2:
                    out += [g._sub(((0, 1), (1,), (1, 2))), g._sub(((0,), (0, 1), (1, 2))), g._sub(((0,), (1, 2), (2,)))]
                else:
                    out += [g._sub(((0,), (0, 1), (2, 0))), g._sub(((0, 1), (1,), (1, 2))),
                            g._sub(((2, 0), (1, 2), (2,))), g._sub(((0, 1), (1, 2), (2, 0)))]
            m = out[0]
            for o in out[1:]:
                m = m + o
            for k in Geo.__slots__:
                setattr(self, k, getattr(m, k))
        return self

    def _take(self, mask):
        g = Geo.__new__(Geo)
        for k in Geo.__slots__:
            setattr(g, k, getattr(self, k)[mask].copy())
        return g

    def _roll(self, r):
        idx = (np.arange(3)[None, :] + r[:, None]) % 3
        row = np.arange(len(r))[:, None]
        for k in ('P', 'N', 'C', 'G', 'E', 'A', 'T'):
            a = getattr(self, k)
            setattr(self, k, a[row, idx])

    def _sub(self, spec):
        g = self.c()
        for k in ('P', 'N', 'C', 'G', 'E', 'A', 'T'):
            a = getattr(self, k)
            b = np.stack([a[:, s[0]] if len(s) == 1 else (a[:, s[0]] + a[:, s[1]]) * 0.5 for s in spec], axis=1)
            if k == 'N':
                b = b / (np.linalg.norm(b, axis=2, keepdims=True) + 1e-12)
            setattr(g, k, b)
        return g

    def bounds(self):
        p = self.P.reshape(-1, 3)
        return p.min(0), p.max(0)


def join(parts):
    parts = [p for p in parts if p is not None and len(p)]
    g = Geo.__new__(Geo)
    for k in Geo.__slots__:
        setattr(g, k, np.concatenate([getattr(p, k) for p in parts]))
    return g


def rot(axis, deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return np.array({'x': [[1, 0, 0], [0, c, -s], [0, s, c]],
                     'y': [[c, 0, s], [0, 1, 0], [-s, 0, c]],
                     'z': [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis])


# --- normals -----------------------------------------------------------------
def smooth_normals(P, angle=50.0):
    """Area weighted corner normals with an angle split, like a weighted-normal modifier."""
    m = len(P)
    fn = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
    area = np.linalg.norm(fn, axis=1, keepdims=True)
    unit = fn / (area + 1e-12)
    key = np.round(P.reshape(-1, 3) * 2e4).astype(np.int64)
    _, vid = np.unique(key, axis=0, return_inverse=True)
    vid = vid.reshape(-1)
    order = np.argsort(vid, kind='stable')
    sv = vid[order]
    start = np.searchsorted(sv, np.arange(sv[-1] + 1))
    cnt = np.diff(np.append(start, len(sv)))
    mv = cnt.max()
    slot = np.arange(len(sv)) - start[sv]
    adj = np.full((len(cnt), mv), -1, dtype=np.int64)
    adj[sv, slot] = order // 3
    a = adj[vid]                                   # (3m, mv)
    valid = a >= 0
    aa = np.where(valid, a, 0)
    dots = np.einsum('ijk,ik->ij', unit[aa], np.repeat(unit, 3, axis=0))
    w = valid & (dots > math.cos(math.radians(angle)))
    nn = np.einsum('ijk,ij->ik', fn[aa], w.astype(float))
    ln = np.linalg.norm(nn, axis=1, keepdims=True)
    nn = np.where(ln > 1e-12, nn / (ln + 1e-20), np.repeat(unit, 3, axis=0))
    return nn.reshape(m, 3, 3)


def from_bm(bm, color, smooth=50.0, hl=None, hl_amt=0.10, free=True):
    bm.normal_update()
    color = hx(color)
    hl = hl or set()
    P, C = [], []
    lc = light(color, hl_amt)
    for tri in bm.calc_loop_triangles():
        P.append([l.vert.co[:] for l in tri])
        C.append(lc if tri[0].face in hl else color)
    P = np.array(P, dtype=float)
    if free:
        bm.free()
    keep = np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), axis=1) > 1e-10
    P = P[keep]
    C = np.array(C)[keep]
    return Geo(P, smooth_normals(P, smooth), C)


def quads(V, F, color, smooth=50.0, normals=None, vcol=None):
    """Build from indexed faces (tris / quads)."""
    V = np.asarray(V, dtype=float)
    T = []
    for f in F:
        T.append((f[0], f[1], f[2]))
        if len(f) == 4:
            T.append((f[0], f[2], f[3]))
        elif len(f) > 4:
            for i in range(2, len(f) - 1):
                T.append((f[0], f[i], f[i + 1]))
    T = np.array(T, dtype=np.int64)
    P = V[T]
    keep = np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), axis=1) > 1e-10
    P, T = P[keep], T[keep]
    N = smooth_normals(P, smooth) if normals is None else np.asarray(normals)[T]
    g = Geo(P, N, hx(color))
    if vcol is not None:
        g.C = np.asarray(vcol)[T].copy()
    return g


# --- hard surface ------------------------------------------------------------
def box(sx, sy, sz, color='#c98f55', b=0.05, seg=2, hl=0.12, smooth=60, base=True):
    """Bevelled box; its base sits on y=0 unless base=False (centred)."""
    d = sorted((sx, sy, sz))
    if d[0] <= 0.055 and d[1] <= 0.13:
        b = 0                       # thin sticks never show their bevels on a phone
    elif d[0] <= 0.13:
        seg = 1
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= sx
        v.co.y *= sy
        v.co.z *= sz
    faces = set()
    b = min(b, 0.49 * min(sx, sy, sz))
    if b > 0:
        r = bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, offset_type='OFFSET', segments=seg, profile=0.5,
                            affect='EDGES', clamp_overlap=True)
        faces = set(r['faces'])
    g = from_bm(bm, color, smooth, faces, hl)
    if base:
        g.move(0, sy / 2, 0)
    return g


def extrude(poly, depth, color='#c98f55', b=0.03, seg=1, hl=0.12, smooth=50):
    """Extrude a CCW XY polygon along Z, centred on z=0, with bevelled rims."""
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, -depth / 2)) for x, y in poly]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    ex = [e for e in r['geom'] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=(0, 0, depth), verts=ex)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    faces = set()
    if b > 0:
        rim = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-6]
        r = bmesh.ops.bevel(bm, geom=rim, offset=b, offset_type='OFFSET', segments=seg, profile=0.5,
                            affect='EDGES', clamp_overlap=True)
        faces = set(r['faces'])
    return from_bm(bm, color, smooth, faces, hl)


def arch_poly(w, h, n=8):
    """Door / window outline: rectangle with a semicircular top, base on y=0."""
    r = w / 2
    pts = [(-r, 0), (r, 0)]
    for i in range(n + 1):
        a = math.pi * i / n
        pts.append((r * math.cos(a), h - r + r * math.sin(a)))
    return pts


def circle_poly(r, n=20, sx=1.0, sy=1.0):
    return [(r * sx * math.cos(2 * math.pi * i / n), r * sy * math.sin(2 * math.pi * i / n)) for i in range(n)]


def round_rect(w, h, r, n=4):
    pts = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


# --- surfaces of revolution --------------------------------------------------
def lathe(prof, seg=20, color='#d9b184', cols=None, smooth=42, wob=None, arc=360.0):
    """Revolve [(radius, y), ...] listed bottom to top. cols gives one colour per span."""
    prof = [(max(r, 0.0), y) for r, y in prof]
    n = len(prof)
    closed = arc >= 359.9
    k = seg if closed else seg + 1
    ang = np.radians(arc) * np.arange(k) / seg
    V = []
    for (r, y) in prof:
        for j, a in enumerate(ang):
            rr = r * (wob(a, y) if wob else 1.0)
            V.append((rr * math.sin(a), y, rr * math.cos(a)))
    F, FC = [], []
    base = hx(color)
    for i in range(n - 1):
        c = hx(cols[i]) if cols else base
        for j in range(seg):
            j2 = (j + 1) % k if closed else j + 1
            a, b_, c_, d = i * k + j, i * k + j2, (i + 1) * k + j2, (i + 1) * k + j
            if prof[i][0] < 1e-6:
                F.append((a, c_, d)); FC.append(c)
            elif prof[i + 1][0] < 1e-6:
                F.append((a, b_, d)); FC.append(c)
            else:
                F.append((a, b_, c_)); FC.append(c)
                F.append((a, c_, d)); FC.append(c)
    V = np.array(V)
    P = V[np.array(F)]
    FC = np.array(FC)
    keep = np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), axis=1) > 1e-10
    P, FC = P[keep], FC[keep]
    return Geo(P, smooth_normals(P, smooth), FC)


def cyl(r, h, color='#c98f55', seg=16, b=0.03, r2=None, hl=0.12, bottom=False):
    """Cylinder / cone frustum with softened rims."""
    r2 = r if r2 is None else r2
    b = min(b, r * 0.45, r2 * 0.45 if r2 > 0 else r, h * 0.45)
    c, l = hx(color), light(color, hl)
    p = [(0, 0)] if bottom else []
    cs = [c] if bottom else []
    p += [(r - b, 0), (r - b * 0.3, b * 0.3), (r, b), (r2, h - b), (r2 - b * 0.3, h - b * 0.3), (r2 - b, h), (0, h)]
    cs += [c, c, c, l, l, c]
    return lathe(p, seg, color, cs, smooth=55)


def ball(r, color='#d9b184', seg=16, rings=10, sy=1.0, sz=1.0, sx=1.0):
    a = np.linspace(-math.pi / 2, math.pi / 2, rings + 1)
    g = lathe([(math.cos(t) * r, math.sin(t) * r) for t in a], seg, color, smooth=80)
    if (sx, sy, sz) != (1.0, 1.0, 1.0):
        g.scale(sx, sy, sz)
    return g


def dome(r, h, color, seg=20, rings=6, rim=0.0):
    p = [(0, 0)] if rim == 0 else [(r - rim, 0)]
    a = np.linspace(0, math.pi / 2, rings + 1)
    p += [(math.cos(t) * r, math.sin(t) * h) for t in a]
    return lathe(p, seg, color, smooth=48)


def torus(R, r, color, seg=20, ring=8, arc=360.0):
    n = seg + (0 if arc >= 359.9 else 1)
    pts = [(R * math.cos(math.radians(arc) * i / seg), R * math.sin(math.radians(arc) * i / seg), 0) for i in range(n)]
    return tube(pts, r, ring, color, closed=arc >= 359.9)


# --- sweeps ------------------------------------------------------------------
def spline(pts, n=6, closed=False):
    """Centripetal-ish Catmull-Rom through the control points."""
    P = [np.array(p, dtype=float) for p in pts]
    m = len(P)
    if m < 3:
        return np.array([P[0] + (P[-1] - P[0]) * i / n for i in range(n + 1)])
    out = []
    rng = range(m if closed else m - 1)
    for i in rng:
        p0 = P[(i - 1) % m] if (closed or i > 0) else 2 * P[0] - P[1]
        p1 = P[i]
        p2 = P[(i + 1) % m]
        p3 = P[(i + 2) % m] if (closed or i + 2 < m) else 2 * P[-1] - P[-2]
        for j in range(n):
            t = j / n
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    if not closed:
        out.append(P[-1])
    return np.array(out)


def tube(pts, r, seg=8, color='#9a6a3f', closed=False, round_caps=True, flat=1.0, cols=None):
    """Sweep a circle along a polyline; r may be a per-point list."""
    pts = np.array(pts, dtype=float)
    n = len(pts)
    rad = np.full(n, float(r)) if np.isscalar(r) else np.array(r, dtype=float)
    if closed:
        tan = np.roll(pts, -1, 0) - np.roll(pts, 1, 0)
    else:
        tan = np.gradient(pts, axis=0)
    tan /= np.linalg.norm(tan, axis=1, keepdims=True) + 1e-12
    if round_caps and not closed:
        e0, e1 = pts[0], pts[-1]
        r0, r1 = rad[0], rad[-1]
        pre = [(e0 - tan[0] * r0 * 0.55, r0 * 0.55), (e0 - tan[0] * r0 * 0.25, r0 * 0.88)]
        post = [(e1 + tan[-1] * r1 * 0.25, r1 * 0.88), (e1 + tan[-1] * r1 * 0.55, r1 * 0.55)]
        pts = np.vstack([[p for p, _ in pre], pts, [p for p, _ in post]])
        rad = np.concatenate([[q for _, q in pre], rad, [q for _, q in post]])
        tan = np.vstack([[tan[0]] * 2, tan, [tan[-1]] * 2])
        if cols is not None:
            cols = [cols[0]] * 2 + list(cols) + [cols[-1]] * 2
        n += 4
    up = np.array([0, 1, 0.0]) if abs(tan[0][1]) < 0.9 else np.array([1.0, 0, 0])
    u = np.cross(tan[0], up)
    u /= np.linalg.norm(u)
    V, NN = [], []
    us = []
    for i in range(n):
        if i:
            u = u - tan[i] * np.dot(u, tan[i])
            u /= np.linalg.norm(u) + 1e-12
        us.append(u.copy())
    if closed:  # spread the residual twist
        t0 = us[0] - tan[-1] * np.dot(us[0], tan[-1])
        t0 /= np.linalg.norm(t0)
        w = np.cross(tan[-1], us[-1])
        tw = math.atan2(np.dot(t0, w), np.dot(t0, us[-1]))
    for i in range(n):
        u = us[i]
        v = np.cross(tan[i], u)
        off = (tw * i / n) if closed else 0.0
        for j in range(seg):
            a = 2 * math.pi * j / seg + off
            d = u * math.cos(a) + v * math.sin(a) * flat
            V.append(pts[i] + d * rad[i])
            NN.append(d / np.linalg.norm(d))
    F = []
    for i in range(n if closed else n - 1):
        i2 = (i + 1) % n
        for j in range(seg):
            j2 = (j + 1) % seg
            F.append((i * seg + j, i * seg + j2, i2 * seg + j2, i2 * seg + j))
    if not closed:
        V += [pts[0] - tan[0] * rad[0] * (0.1 if round_caps else 0), pts[-1] + tan[-1] * rad[-1] * (0.1 if round_caps else 0)]
        NN += [-tan[0], tan[-1]]
        a, b = n * seg, n * seg + 1
        for j in range(seg):
            j2 = (j + 1) % seg
            F.append((a, j2, j))
            F.append((b, (n - 1) * seg + j, (n - 1) * seg + j2))
    vc = None
    if cols is not None:
        vc = np.repeat(np.array([hx(c) for c in cols]), seg, axis=0)
        if not closed:
            vc = np.vstack([vc, hx(cols[0]), hx(cols[-1])])
    g = quads(V, F, color, vcol=vc, normals=None if not round_caps and not closed else NN)
    # make sure faces look outwards
    fn = np.cross(g.P[:, 1] - g.P[:, 0], g.P[:, 2] - g.P[:, 0])
    flip = np.einsum('ij,ij->i', fn, g.N.mean(1)) < 0
    if flip.mean() > 0.5 and round_caps:
        for k in ('P', 'N', 'C'):
            setattr(g, k, getattr(g, k)[:, ::-1])
    elif not round_caps and not closed:
        ctr = pts.mean(0)
        if np.einsum('ij,ij->i', fn, g.P.mean(1) - ctr).sum() < 0:
            g.P = g.P[:, ::-1]
            g.N = -g.N[:, ::-1]
            g.C = g.C[:, ::-1]
    return g


def leaf(L=1.0, W=0.4, color='#7fb24a', fold=0.25, bend=0.4, n=6, tip=0.75, thick=0.012, vein=0.16):
    """Leaf lying along +Z from the origin, folded at the midrib and drooping at the tip."""
    rows = []
    for i in range(n + 1):
        t = i / n
        w = W * 0.5 * (math.sin(math.pi * min(t ** tip, 1.0)) ** 0.85 if 0 < t < 1 else 0.0)
        if i == 0:
            w = W * 0.04
        a = bend * t
        y = -math.sin(a) * t * L * 0.6
        z = L * t * math.cos(a * 0.5)
        rows.append([(-w, y + fold * w, z), (0, y, z), (w, y + fold * w, z)])
    V, F, VC = [], [], []
    base = hx(color)
    for s, off in ((0, thick), (1, -thick)):
        o = len(V)
        for i, r in enumerate(rows):
            for j, (x, y, z) in enumerate(r):
                V.append((x, y + off, z))
                VC.append(light(base, vein) if j == 1 else (base if s == 0 else dark(base, 0.12)))
        for i in range(n):
            for j in range(2):
                a, b, c, d = o + i * 3 + j, o + i * 3 + j + 1, o + (i + 1) * 3 + j + 1, o + (i + 1) * 3 + j
                F.append((a, d, c, b) if s == 0 else (a, b, c, d))
    return quads(V, F, color, smooth=70, vcol=VC)


# --- signed distance modelling ----------------------------------------------
def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def sd_ell(p, c, r):
    q = (p - np.asarray(c)) / np.asarray(r)
    k0 = np.linalg.norm(q, axis=1)
    k1 = np.linalg.norm(q / np.asarray(r), axis=1)
    return np.where(k0 > 1e-6, k0 * (k0 - 1.0) / (k1 + 1e-9), -min(r))


def sd_cap(p, a, b, ra, rb=None):
    rb = ra if rb is None else rb
    a, b = np.asarray(a, float), np.asarray(b, float)
    pa, ba = p - a, b - a
    h = np.clip(pa @ ba / (ba @ ba), 0, 1)
    return np.linalg.norm(pa - h[:, None] * ba, axis=1) - (ra + (rb - ra) * h)


def sd_box(p, c, h, r=0.05):
    q = np.abs(p - np.asarray(c)) - (np.asarray(h) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r


def sdf(f, lo, hi, res, color='#c0c0c0', cfn=None, iters=4):
    """Surface nets over f(points)->distance. Normals come from the exact gradient,
    so shading stays silky even with very few triangles. cfn(points)->sRGB colours."""
    lo, hi = np.array(lo, float), np.array(hi, float)
    n = np.maximum(np.ceil((hi - lo) / res).astype(int) + 1, 3)
    ax = [lo[i] + np.arange(n[i]) * res for i in range(3)]
    G = np.stack(np.meshgrid(*ax, indexing='ij'), -1)
    D = f(G.reshape(-1, 3)).reshape(n)
    ins = D < 0
    cn = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]

    def cs(a, o):
        return a[o[0]:n[0] - 1 + o[0], o[1]:n[1] - 1 + o[1], o[2]:n[2] - 1 + o[2]]

    tot = sum(cs(ins, o).astype(int) for o in cn)
    mask = (tot > 0) & (tot < 8)
    cells = np.argwhere(mask)
    idx = np.full(mask.shape, -1, dtype=np.int64)
    idx[mask] = np.arange(len(cells))
    acc = np.zeros((len(cells), 3))
    cnt = np.zeros(len(cells))
    for a in cn:
        for b in cn:
            if sum(b[i] - a[i] for i in range(3)) == 1 and all(b[i] >= a[i] for i in range(3)):
                da = cs(D, a)[mask]
                db = cs(D, b)[mask]
                x = (da < 0) != (db < 0)
                t = np.where(x, da / np.where(x, da - db, 1), 0)
                acc += np.where(x[:, None], np.array(a) + (np.array(b) - np.array(a)) * t[:, None], 0)
                cnt += x
    V = lo + (cells + acc / cnt[:, None]) * res
    e = res * 0.05

    def grad(p):
        g = np.stack([f(p + d) - f(p - d) for d in np.eye(3) * e], 1)
        return g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-12)

    for _ in range(iters):
        V = V - grad(V) * np.clip(f(V), -res, res)[:, None] * 0.9
    N = grad(V)
    F = []
    for axis in range(3):
        o1, o2 = (axis + 1) % 3, (axis + 2) % 3
        sl_a = [slice(None)] * 3
        sl_b = [slice(None)] * 3
        sl_a[axis] = slice(0, -1)
        sl_b[axis] = slice(1, None)
        A, B = ins[tuple(sl_a)], ins[tuple(sl_b)]
        E = np.argwhere(A != B)
        E = E[(E[:, o1] > 0) & (E[:, o2] > 0) & (E[:, o1] < n[o1] - 1) & (E[:, o2] < n[o2] - 1)]
        if not len(E):
            continue
        s = A[tuple(E.T)]
        u1, u2 = np.eye(3, dtype=int)[o1], np.eye(3, dtype=int)[o2]
        q = [idx[tuple((E - u1 - u2).T)], idx[tuple((E - u2).T)], idx[tuple(E.T)], idx[tuple((E - u1).T)]]
        q = np.stack(q, 1)
        q[~s] = q[~s][:, ::-1]
        F.append(q)
    F = np.concatenate(F)
    F = F[(F >= 0).all(1)]
    T = np.concatenate([F[:, [0, 1, 2]], F[:, [0, 2, 3]]])
    g = Geo(V[T], N[T], hx(color))
    if cfn is not None:
        g.C = np.asarray(cfn(V))[T].copy()
    return g


def hash3(p, seed=0.0):
    s = np.sin(p @ np.array([127.1, 311.7, 74.7]) + seed * 17.13) * 43758.5453
    return s - np.floor(s)


def vnoise(p, seed=0.0):
    """Smooth value noise in 0..1 on (n,3) points."""
    p = np.asarray(p, dtype=float)
    i = np.floor(p)
    f = p - i
    f = f * f * (3 - 2 * f)
    r = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                r = r + w * hash3(i + np.array([dx, dy, dz]), seed)
    return r


# --- baking & export ---------------------------------------------------------
_DIRS = None


def _hemi(n=44):
    global _DIRS
    if _DIRS is None:
        i = np.arange(n) + 0.5
        phi = math.pi * (1 + 5 ** 0.5) * i
        z = np.sqrt(1 - i / n * 0.97)
        s = np.sqrt(1 - z * z)
        _DIRS = np.stack([s * np.cos(phi), s * np.sin(phi), z], 1)
    return _DIRS


def bake(g, ground=True, dist=1.6, strength=1.0, floor=0.12, paint=True):
    """Dedupe corners, bake AO by ray casting, apply hand-paint gradients."""
    P = g.P.reshape(-1, 3)
    N = g.N.reshape(-1, 3)
    m = len(g)
    occl = g.S > 0.5
    T = g.P[occl].reshape(-1, 3)
    tris = [tuple(t) for t in np.arange(len(T)).reshape(-1, 3)]
    pts = [tuple(x) for x in T]
    lo, hi = (P.min(0), P.max(0)) if m else (np.zeros(3), np.zeros(3))
    if ground:
        k = len(pts)
        R = 14.0
        pts += [(-R, ground if ground is not True else 0.0, -R), (R, ground if ground is not True else 0.0, -R),
                (R, ground if ground is not True else 0.0, R), (-R, ground if ground is not True else 0.0, R)]
        tris += [(k, k + 2, k + 1), (k, k + 3, k + 2)]
    bvh = BVHTree.FromPolygons(pts, tris, epsilon=0.0)
    key = np.round(np.concatenate([P * 2000, N * 60], 1)).astype(np.int64)
    uq, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    inv = inv.reshape(-1)
    dirs = _hemi()
    ao = np.ones(len(uq))
    bad = np.zeros(len(uq), bool)
    skip = np.repeat(~occl, 3)[first]
    for i, f in enumerate(first):
        if skip[i]:
            continue
        n = N[f]
        t = np.cross(n, (0, 1, 0) if abs(n[1]) < 0.9 else (1, 0, 0))
        t /= np.linalg.norm(t)
        b = np.cross(n, t)
        D = dirs[:, :1] * t + dirs[:, 1:2] * b + dirs[:, 2:] * n
        o = Vector(P[f] + n * 0.012)
        occ = 0.0
        back = 0
        for d in D:
            dv = Vector(d)
            hit = bvh.ray_cast(o, dv, dist)
            if hit[0] is not None:
                if hit[1].dot(dv) > 0:
                    back += 1
                occ += (1.0 - (hit[3] / dist) ** 0.7)
        bad[i] = back > len(D) * 0.35
        ao[i] = 1.0 - occ / len(D)
    aoc = ao[inv].reshape(m, 3)
    badc = bad[inv].reshape(m, 3)
    good = (~badc).sum(1)
    mean = np.where(good > 0, (aoc * ~badc).sum(1) / np.maximum(good, 1), 0.55)
    aoc = np.where(badc, np.minimum(mean[:, None], 0.62), aoc)
    aoc = np.clip(aoc, 0, 1) ** (1.15 * strength)
    aoc = floor + (1 - floor) * aoc
    C = g.C.copy()
    if paint:
        h = max(hi[1] - lo[1], 1e-3)
        t = np.clip((g.P[..., 1] - lo[1]) / h, 0, 1)[..., None]
        C = C * (0.93 + 0.09 * t)
        up = np.clip(g.N[..., 1], 0, 1)[..., None]
        C = C * (1 + 0.035 * up) + np.array([0.012, 0.008, -0.008]) * up
        nz = vnoise(g.P.reshape(-1, 3) * 2.3, 3.0).reshape(m, 3, 1)
        C = C * (0.975 + 0.05 * nz)
    C = np.clip(C, 0, 1)
    return pack(g, C, aoc)


def pack(g, C, ao):
    m = len(g)
    K = np.repeat(g.K, 3)
    V = np.repeat(g.V, 3, axis=0)
    rows = np.concatenate([
        g.P.reshape(-1, 3), g.N.reshape(-1, 3), C.reshape(-1, 3), ao.reshape(-1, 1), g.G.reshape(-1, 1), g.E.reshape(-1, 1),
        g.A.reshape(-1, 1), g.T.reshape(-1, 1), V, K[:, None]], 1).astype(np.float32)
    q = np.round(rows * np.array([5000] * 3 + [120] * 3 + [255] * 4 + [200] * 4 + [1000] * 3 + [200], dtype=np.float64)).astype(np.int64)
    _, first, inv = np.unique(q, axis=0, return_index=True, return_inverse=True)
    inv = inv.reshape(-1, 3)
    ok = (inv[:, 0] != inv[:, 1]) & (inv[:, 1] != inv[:, 2]) & (inv[:, 0] != inv[:, 2])
    return rows[first], inv[ok].astype(np.uint32)


def write_glb(path, meshes, extras=None):
    """meshes: [(node_name, (rows, idx)), ...] with the row layout of pack()."""
    blob = bytearray()
    views, accs, nodes, ms = [], [], [], []

    def add(arr, comp, typ, target, norm=False, minmax=False):
        while len(blob) % 4:
            blob.append(0)
        off = len(blob)
        blob.extend(arr.tobytes())
        views.append({'buffer': 0, 'byteOffset': off, 'byteLength': arr.nbytes, 'target': target})
        a = {'bufferView': len(views) - 1, 'componentType': comp, 'count': len(arr), 'type': typ}
        if norm:
            a['normalized'] = True
        if minmax:
            a['min'] = [float(x) for x in arr.min(0)]
            a['max'] = [float(x) for x in arr.max(0)]
        accs.append(a)
        return len(accs) - 1

    for name, (r, idx) in meshes:
        at = {
            'POSITION': add(r[:, 0:3].astype('<f4'), 5126, 'VEC3', 34962, minmax=True),
            'NORMAL': add(r[:, 3:6].astype('<f4'), 5126, 'VEC3', 34962),
            'COLOR_0': add(np.clip(np.round(r[:, 6:10] * 255), 0, 255).astype('u1'), 5121, 'VEC4', 34962, norm=True),
            'TEXCOORD_0': add(r[:, 10:12].astype('<f4'), 5126, 'VEC2', 34962),
            'TEXCOORD_1': add(r[:, 12:14].astype('<f4'), 5126, 'VEC2', 34962),
            'TEXCOORD_2': add(r[:, 14:16].astype('<f4'), 5126, 'VEC2', 34962),
            'TEXCOORD_3': add(r[:, 16:18].astype('<f4'), 5126, 'VEC2', 34962),
        }
        big = len(r) > 65535
        ii = idx.reshape(-1).astype('<u4' if big else '<u2')
        ia = add(ii, 5125 if big else 5123, 'SCALAR', 34963)
        ms.append({'name': name, 'primitives': [{'attributes': at, 'indices': ia, 'material': 0}]})
        nodes.append({'name': name, 'mesh': len(ms) - 1})
    while len(blob) % 4:
        blob.append(0)
    doc = {'asset': {'version': '2.0', 'generator': 'Hamster City asset kit'}, 'scene': 0,
           'scenes': [{'nodes': list(range(len(nodes)))}], 'nodes': nodes, 'meshes': ms,
           'materials': [{'name': 'world', 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': 1}}],
           'buffers': [{'byteLength': len(blob)}], 'bufferViews': views, 'accessors': accs}
    if extras:
        doc['asset']['extras'] = extras
    js = json.dumps(doc, separators=(',', ':')).encode()
    js += b' ' * (-len(js) % 4)
    with open(path, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, 12 + 8 + len(js) + 8 + len(blob)))
        f.write(struct.pack('<I4s', len(js), b'JSON') + js)
        f.write(struct.pack('<I4s', len(blob), b'BIN\0') + bytes(blob))
