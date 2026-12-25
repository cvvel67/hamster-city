"""Procedural tileable ground texture (R fbm, G grass strokes, B cobble relief, A cobble id)."""
import sys, os
import numpy as np
from PIL import Image, ImageFilter
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
S = 512
rng = np.random.default_rng(7)


def vn(cells, seed):
    r = np.random.default_rng(seed).random((cells, cells))
    t = np.arange(S) / S * cells
    i = t.astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    a = r[np.ix_(i % cells, i % cells)]
    b = r[np.ix_((i + 1) % cells, i % cells)]
    c = r[np.ix_(i % cells, (i + 1) % cells)]
    d = r[np.ix_((i + 1) % cells, (i + 1) % cells)]
    fy, fx = f[:, None], f[None, :]
    return (a * (1 - fy) + b * fy) * (1 - fx) + (c * (1 - fy) + d * fy) * fx


fbm = sum(vn(5 * 2 ** o, 10 + o) * 0.5 ** o for o in range(5))
fbm = (fbm - fbm.min()) / (fbm.max() - fbm.min())

strokes = np.zeros((S, S))
yy, xx = np.mgrid[0:S, 0:S]
for _ in range(1500):
    x, y, l, a = rng.random() * S, rng.random() * S, rng.uniform(5, 13), rng.normal(0, 0.45)
    n = int(l * 2)
    for k in range(n):
        q = k / n
        px, py = x + np.sin(a) * l * q, y - np.cos(a) * l * q
        w = 1.5 * (1 - q)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                v = max(0, 1 - np.hypot(px % 1 - 0.5 - dx + 0, py % 1 - 0.5 - dy) / (w + 0.6))
                i, j = int(py + dy) % S, int(px + dx) % S
                strokes[i, j] = max(strokes[i, j], v)
strokes = np.array(Image.fromarray((np.tile(strokes, (3, 3)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7)))[S:2 * S, S:2 * S] / 255

C = 22                                        # cobbles per tile of texture
pts = np.stack(np.meshgrid(np.arange(C), np.arange(C), indexing='ij'), -1).reshape(-1, 2) + 0.5 + rng.uniform(-0.33, 0.33, (C * C, 2))
pid = rng.random(C * C)
gy, gx = np.mgrid[0:S, 0:S] / S * C
f1 = np.full((S, S), 9.0); f2 = np.full((S, S), 9.0); idm = np.zeros((S, S))
ci, cj = gy.astype(int), gx.astype(int)
for di in (-2, -1, 0, 1, 2):
    for dj in (-2, -1, 0, 1, 2):
        ii, jj = (ci + di) % C, (cj + dj) % C
        p = pts[ii * C + jj]
        oy, ox = p[..., 0] + (ci + di - ii), p[..., 1] + (cj + dj - jj)
        d = np.hypot(gy - oy, gx - ox)
        n = d < f1
        f2 = np.where(n, f1, np.minimum(f2, d))
        idm = np.where(n, pid[ii * C + jj], idm)
        f1 = np.where(n, d, f1)
e = f2 - f1
cob = np.clip((e - 0.07) / 0.34, 0, 1)
cob = cob * cob * (3 - 2 * cob)
img = np.stack([fbm, strokes, cob, idm], -1)
os.makedirs(os.path.join(ROOT, 'assets/textures'), exist_ok=True)
Image.fromarray((img * 255).round().astype(np.uint8), 'RGBA').save(os.path.join(ROOT, 'assets/textures/ground_noise.png'))
print('ok')
