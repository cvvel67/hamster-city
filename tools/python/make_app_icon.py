"""Composes launcher icons from build/app_fg.png: python tools/python/make_app_icon.py"""
import math, os
from PIL import Image, ImageDraw, ImageFilter
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
S = 1024
fg = Image.open(f'{R}/build/app_fg.png').convert('RGBA')
box = fg.getbbox()
art = fg.crop(box)


def sunny(n):
    k = 2
    im = Image.new('RGB', (n * k, n * k), '#f6c453')
    d = ImageDraw.Draw(im)
    c = (n * k * .52, n * k * .56)
    for i in range(12):                       # broad paper rays
        a = math.radians(i * 30 + 6)
        b = math.radians(i * 30 + 21)
        r = n * k * 1.2
        d.polygon([c, (c[0] + r * math.cos(a), c[1] + r * math.sin(a)), (c[0] + r * math.cos(b), c[1] + r * math.sin(b))], fill='#f9d272')
    for i, (x, w, col) in enumerate([(.12, .34, '#8fc061'), (.88, .36, '#8fc061'), (.5, .52, '#7bb052')]):
        d.ellipse([n * k * (x - w), n * k * (.86 - .04 * (i == 2)), n * k * (x + w), n * k * (.86 + w * 1.6)], fill=col)
    return im.resize((n, n), Image.LANCZOS)


def put(bg, scale, dy=0.0):
    n = bg.width
    k = n * scale / max(art.size)
    a = art.resize((int(art.width * k), int(art.height * k)), Image.LANCZOS)
    x, y = (n - a.width) // 2, int((n - a.height) // 2 + n * dy)
    sh = Image.new('RGBA', bg.size)
    sh.paste((70, 45, 20, 90), (x, y + int(n * .012)), a.split()[3])
    out = bg.convert('RGBA')
    if bg.mode == 'RGB':
        out = Image.alpha_composite(out, sh.filter(ImageFilter.GaussianBlur(n * .012)))
    lay = Image.new('RGBA', bg.size)
    lay.paste(a, (x, y), a)
    return Image.alpha_composite(out, lay)


full = Image.alpha_composite(sunny(S).convert('RGBA'), fg.resize((S, S), Image.LANCZOS))
m = Image.new('L', (S * 2, S * 2))
ImageDraw.Draw(m).rounded_rectangle([0, 0, S * 2 - 1, S * 2 - 1], S * .44, fill=255)
rounded = full.copy()
rounded.putalpha(m.resize((S, S), Image.LANCZOS))
os.makedirs(f'{R}/assets/icon', exist_ok=True)
rounded.resize((512, 512), Image.LANCZOS).save(f'{R}/assets/icon/icon.png')
rounded.resize((192, 192), Image.LANCZOS).save(f'{R}/assets/icon/launcher_192.png')
sunny(432).save(f'{R}/assets/icon/adaptive_bg_432.png')
inner = Image.new('RGBA', (432, 432))
k = 330                                   # the outer ring of an adaptive icon is cut off by the launcher
inner.paste(fg.resize((k, k), Image.LANCZOS), ((432 - k) // 2, 432 - k), None)
inner.save(f'{R}/assets/icon/adaptive_fg_432.png')
rounded.resize((256, 256), Image.LANCZOS).save(f'{R}/assets/icon/hamster_city.ico', sizes=[(256, 256), (128, 128), (64, 64), (48, 48), (32, 32), (16, 16)])
full.convert('RGB').resize((512, 512), Image.LANCZOS).save(f'{R}/build/store_icon_512.png')
print('icons', box)
