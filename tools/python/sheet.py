"""Puts pictures side by side: python tools/python/sheet.py out.png cols scale a.png b.png ..."""
import sys
from PIL import Image
out, cols, k = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])
ims = [Image.open(x).convert('RGB') for x in sys.argv[4:]]
ims = [m.resize((int(m.width * k), int(m.height * k)), Image.LANCZOS) for m in ims]
w, h = max(m.width for m in ims), max(m.height for m in ims)
s = Image.new('RGB', (cols * (w + 6) - 6, -(-len(ims) // cols) * (h + 6) - 6), (40, 40, 40))
for i, m in enumerate(ims):
    s.paste(m, ((i % cols) * (w + 6), (i // cols) * (h + 6)))
s.save(out)
print(out, s.size)
