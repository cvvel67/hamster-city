"""Turns raw icon renders into stickers (cream rim, soft shadow) and packs them into five atlases.
usage: python tools/python/make_atlas.py   ->  assets/icons/{items,buildings,wear,feasts,works}.png + data/icons.json"""
import json, os, glob
import numpy as np
from PIL import Image, ImageFilter, ImageChops

RAW = 'build/icons_raw'


def sticker(path, size, rim, shadow=True):
    a = np.asarray(Image.open(path).convert('RGBA')).astype(np.float32) / 255
    al = a[..., 3:4]; rgb = np.where(al > 0, a[..., :3] / np.maximum(al, 1e-4), 0).clip(0, 1)
    im = Image.fromarray((np.concatenate([rgb, al], -1) * 255 + .5).astype(np.uint8))
    box = im.getchannel('A').point(lambda v: 255 if v > 8 else 0).getbbox(); im = im.crop(box)
    S = 3; inner = size - 2 * rim - 4; k = inner * S / max(im.size)
    w, h = max(round(im.width * k), 1), max(round(im.height * k), 1)
    # premultiplied resize keeps the rim clean
    p = np.asarray(im).astype(np.float32) / 255; p[..., :3] *= p[..., 3:4]
    ch = [Image.fromarray(p[..., i]).resize((w, h), Image.LANCZOS) for i in range(4)]
    p = np.stack([np.asarray(c) for c in ch], -1).clip(0, 1)
    N = size * S; canvas = np.zeros((N, N, 4), np.float32); x0 = (N - w) // 2; y0 = (N - h) // 2 - (S if shadow else 0)
    canvas[y0:y0 + h, x0:x0 + w] = p
    m = Image.fromarray((canvas[..., 3] * 255).astype(np.uint8)).point(lambda v: 255 if v > 110 else 0)
    r = rim * S
    grow = m.filter(ImageFilter.GaussianBlur(r * .62)).point(lambda v: min(255, max(0, int((v - 26) * 14))))
    # fill pinholes inside the outline so thin parts read as one sticker
    grow = grow.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
    g = np.asarray(grow).astype(np.float32)[..., None] / 255
    cream = np.array([1.0, .975, .905], np.float32)
    out = np.concatenate([cream * g, g], -1); out = canvas + out * (1 - canvas[..., 3:4])
    if shadow:
        sh = ImageChops.offset(grow, 0, 2 * S).filter(ImageFilter.GaussianBlur(1.6 * S))
        s = np.asarray(sh).astype(np.float32)[..., None] / 255 * .30
        out = out + np.concatenate([np.array([.30, .18, .10], np.float32) * s, s], -1) * (1 - out[..., 3:4])
    ch = [Image.fromarray(out[..., i]).resize((size, size), Image.LANCZOS) for i in range(4)]
    o = np.stack([np.asarray(c) for c in ch], -1).clip(0, 1); a = o[..., 3:4]
    o[..., :3] = np.where(a > 0, o[..., :3] / np.maximum(a, 1e-4), 1)
    return Image.fromarray((o.clip(0, 1) * 255 + .5).astype(np.uint8))


def pack(names, size, rim, cols, out, tex, index):
    rows = -(-len(names) // cols); A = Image.new('RGBA', (cols * size, rows * size), (255, 249, 231, 0))
    for i, n in enumerate(names):
        x, y = i % cols * size, i // cols * size
        A.paste(sticker(f'{RAW}/{n}.png', size, rim), (x, y)); index[n] = [tex, x, y, size]
    A.save(out); print(out, A.size, len(names))


if __name__ == '__main__':
    al = sorted(os.path.basename(p)[:-4] for p in glob.glob(RAW + '/*.png')); idx = {}
    big = ('b_', 'guest_'); great = ('b_carousel', 'b_observatory', 'b_railway', 'b_balloon', 'gate_', 'sign_', 'tin_')
    g = [n for n in al if n.startswith(great)]
    b = [n for n in al if n.startswith(big) and n not in g]; w = [n for n in al if n.startswith('wear_')]
    f = [n for n in al if n.startswith('feast_')]
    it = [n for n in al if n not in b + g + w + f]
    os.makedirs('assets/icons', exist_ok=True)
    pack(it, 144, 5, 14, 'assets/icons/items.png', 0, idx)
    pack(b, 186, 5, 11, 'assets/icons/buildings.png', 1, idx)
    pack(w, 128, 4, 8, 'assets/icons/wear.png', 2, idx)
    pack(f, 256, 6, 4, 'assets/icons/feasts.png', 3, idx)
    pack(g, 256, 6, 4, 'assets/icons/works.png', 4, idx)
    json.dump(idx, open('data/icons.json', 'w'), separators=(',', ':'))
