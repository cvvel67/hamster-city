"""Compares the pictures of the two renderers: python tools/python/same.py mobile.png browser.png cols name name ...
The town never stands still, so only the colours of larger patches count."""
import sys
import numpy as np
from PIL import Image

a, b, cols, names = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4:]
A, B = (np.asarray(Image.open(x).convert('RGB'), float) for x in (a, b))
bad = 0
if A.shape != B.shape:
    print('FAIL the pictures differ in size', A.shape, B.shape)
    sys.exit(1)
rows = -(-len(names) // cols)
h, w = A.shape[0] // rows, A.shape[1] // cols
for i, n in enumerate(names):
    y, x = i // cols * h, i % cols * w
    p, q = (m[y:y + h // 16 * 16, x:x + w // 8 * 8].reshape(16, h // 16, 8, w // 8, 3).mean((1, 3)) for m in (A, B))
    d = np.abs(p - q).mean(2)
    ok = d.mean() < 8 and np.sort(d.ravel())[-4] < 45
    bad += not ok
    print(f"{'same' if ok else 'FAIL the browser paints another picture:'} {n}: mean {d.mean():.1f}, worst patch {d.max():.0f}")
print(f'SAME {len(names)} pictures, {bad} differ')
