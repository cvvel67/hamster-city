"""Finds places around and inside every building where a hamster can stand, work and be seen.
Reads the exported GLB tiers, builds a top-down height map, casts rays towards the usual camera and
writes data/spots.json: building -> one list per quarter turn -> [x, z, facing] in building space."""
import json, math, struct, sys, os
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')


def load(path):
    b = open(path, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    js = json.loads(b[20:20 + n])
    bin_ = b[20 + n + 8:]
    out = {}

    def acc(i):
        a = js['accessors'][i]
        v = js['bufferViews'][a['bufferView']]
        off = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        t = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[a['componentType']]
        k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        st = v.get('byteStride')
        if st and st != k * np.dtype(t).itemsize:
            raw = np.frombuffer(bin_, np.uint8, count=st * a['count'], offset=off).reshape(a['count'], st)
            return raw[:, :k * np.dtype(t).itemsize].copy().view(t).reshape(-1, k)
        return np.frombuffer(bin_, t, count=a['count'] * k, offset=off).reshape(-1, k)
    for nd in js['nodes']:
        if 'mesh' in nd:
            P = js['meshes'][nd['mesh']]['primitives'][0]
            out[nd['name']] = acc(P['attributes']['POSITION'])[acc(P['indices']).ravel()].reshape(-1, 3, 3)
    return out


def height(tris, half, res=.08):
    n = int(2 * half / res)
    H = np.zeros((n, n))
    for t in tris:
        lo = t.min(0); hi = t.max(0)
        if hi[1] < .10 or lo[1] > .95:
            continue
        x0, x1 = int((lo[0] + half) / res), int((hi[0] + half) / res)
        z0, z1 = int((lo[2] + half) / res), int((hi[2] + half) / res)
        a, b, c = t[:, [0, 2]]
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        for z in range(max(z0, 0), min(z1 + 1, n)):
            for x in range(max(x0, 0), min(x1 + 1, n)):
                if abs(d) > 1e-6:
                    px, pz = -half + (x + .5) * res, -half + (z + .5) * res
                    u = ((b[1] - c[1]) * (px - c[0]) + (c[0] - b[0]) * (pz - c[1])) / d
                    v = ((c[1] - a[1]) * (px - c[0]) + (a[0] - c[0]) * (pz - c[1])) / d
                    if min(u, v, 1 - u - v) < -.35:
                        continue
                H[z, x] = max(H[z, x], hi[1])
    return H


PITCH = math.radians(32)          # typical camera tilt while watching somebody work
FACE = math.radians(82)           # workers never turn further away from the camera than this
MORE = {'market': [[-.30, .06, 18], [.36, .02, 24], [.60, -.92, 48], [-.62, -.94, 8]]}      # behind the counters


def hidden(tris, o, d):
    """How many of the triangles block the ray from o along d (vectorised Moeller-Trumbore)."""
    a, e1, e2 = tris[:, 0], tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]
    h = np.cross(d, e2)
    k = (e1 * h).sum(1)
    ok = np.abs(k) > 1e-9
    f = np.where(ok, 1 / np.where(ok, k, 1), 0)
    s = o - a
    u = f * (s * h).sum(1)
    q = np.cross(s, e1)
    v = f * (q * d).sum(1)
    t = f * (e2 * q).sum(1)
    return bool((ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > .05)).any())


def turn(p, r):
    """Building-local position or direction seen in the world after r quarter turns (and back with -r)."""
    c, s = math.cos(r * math.pi / 2), math.sin(r * math.pi / 2)
    return np.array([p[0] * c + p[1] * s, -p[0] * s + p[1] * c])


def wrap(a):
    return (a + math.pi) % (2 * math.pi) - math.pi


def spots(name, size, raw):
    m = load(f'{ROOT}/assets/models/{name}.glb')
    half = size / 2 + .55
    res = .08
    H = None
    for k, tr in m.items():
        h = height(tr, half, res)
        H = h if H is None else np.maximum(H, h)
    every = np.concatenate(list(m.values()))
    every = every[(every[:, :, 1].max(1) > .16)]
    n = H.shape[0]
    ys, xs = np.nonzero(H > .16)
    if len(xs) == 0:
        return []
    T = np.stack([-half + (xs + .5) * res, -half + (ys + .5) * res], 1)
    base = []
    for i in range(0, n, 2):
        for j in range(0, n, 2):
            p = np.array([-half + (j + .5) * res, -half + (i + .5) * res])
            if max(abs(p[0]), abs(p[1])) > size / 2 + .30:
                continue
            d = np.hypot(T[:, 0] - p[0], T[:, 1] - p[1])
            k = d.min()
            if k < .27 or k > .62:
                continue
            near = T[d < k + .45].mean(0) - p
            base.append((p, k, math.atan2(near[0], near[1])))
    out = []
    for r in range(4):
        eye = turn((math.sin(math.pi / 4), math.cos(math.pi / 4)), -r)          # towards the camera, building space
        cam = math.atan2(eye[0], eye[1])
        ray = np.array([eye[0] * math.cos(PITCH), math.sin(PITCH), eye[1] * math.cos(PITCH)])
        cand = []
        for p, k, yaw in base:
            side = np.array([eye[1], 0, -eye[0]]) * .24
            c = np.array([p[0], 0, p[1]])
            seen = sum(not hidden(every, c + side * k + np.array([0, y, 0]), ray) for k, y in ((-1, .30), (1, .30), (0, .12), (-.8, .62), (.8, .62), (0, .45))) / 6
            off = wrap(yaw - cam)
            face = cam + max(-FACE, min(FACE, off))
            inside = max(abs(p[0]), abs(p[1])) <= size / 2 - .1
            front = float(p @ eye) / size
            cand.append((seen * 3.2 + math.cos(face - cam) * .9 - abs(wrap(face - yaw)) * .30 + (.35 if inside else 0) - abs(k - .36) * .5 + front * (.3 if raw else 1.5), p, face))
        cand.sort(key=lambda c: -c[0])
        pick = [(np.array(q[:2]), math.radians(q[2]) + cam - math.pi / 4) for q in MORE.get(name, [])]
        for s, p, face in cand:
            if len(pick) >= 6:
                break
            if all(np.hypot(*(p - q[0])) > .85 for q in pick):
                pick.append((p, face))
        out.append([[round(float(p[0]), 2), round(float(p[1]), 2), round(math.degrees(wrap(y)))] for p, y in pick])
    return out


def job(b):
    if b['id'] == 'railway':      # stands on piles outside of the garden
        return b['id'], []
    return b['id'], spots(b['id'], b['size'], b['cat'] == 'raw')


if __name__ == '__main__':
    from multiprocessing import Pool
    B = json.load(open(f'{ROOT}/data/buildings.json', encoding='utf8'))
    with Pool(6) as pool:
        res = dict(pool.map(job, B, chunksize=2))
    for k, v in res.items():
        print(k, v[0] if v else '-')
    json.dump(res, open(f'{ROOT}/data/spots.json', 'w'), separators=(',', ':'))
