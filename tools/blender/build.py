"""blender -b --factory-startup --python tools/blender/build.py -- <out_dir> <name|group|all> ...
Builds GLB models. tools/build_assets.py runs several of these in parallel."""
import importlib
import os
import pkgutil
import sys
import time
import traceback

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from hc import geo  # noqa: E402
from hc.registry import MODELS  # noqa: E402
import models  # noqa: E402

for m in pkgutil.iter_modules(models.__path__):
    importlib.import_module('models.' + m.name)


def build(name, out):
    d = MODELS[name]
    t0 = time.time()
    r = d['fn']()
    if isinstance(r, geo.Geo):
        r = {name: r}
    elif isinstance(r, (list, tuple)):
        r = {f't{i + 1}': g for i, g in enumerate(r)}
    meshes, info = [], []
    for node, g in r.items():
        if d['maxlen']:
            g = g.subdiv(d['maxlen'])
        rows, idx = geo.bake(g, ground=d['ground'], dist=d['dist'], paint=d['paint'], floor=d['floor'], strength=d['strength'])
        meshes.append((node, (rows, idx)))
        lo, hi = g.bounds()
        info.append(f"{node}:{len(idx)}t/{len(rows)}v h={hi[1]:.2f}")
    geo.write_glb(os.path.join(out, name + '.glb'), meshes)
    print(f"BUILT {name:18s} {time.time() - t0:5.1f}s  " + '  '.join(info), flush=True)


if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:]
    out, want = a[0], a[1:]
    if want == ['--list']:
        print('NAMES ' + ' '.join(sorted(MODELS)))
        print('GROUPS ' + ' '.join(sorted({d['group'] for d in MODELS.values()})))
        sys.exit()
    names = [n for n, d in MODELS.items() if 'all' in want or n in want or d['group'] in want]
    fails = 0
    for n in names:
        try:
            build(n, out)
        except Exception:
            fails += 1
            print('FAILED', n)
            traceback.print_exc()
    print(f'DONE {len(names) - fails}/{len(names)}')
