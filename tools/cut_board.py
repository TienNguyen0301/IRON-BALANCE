"""Cat buc nhat nhi ba va ba khung chan dung cho Bang xep hang: python tools/cut_board.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "assets", "ui", "arena")
im = Image.open(os.path.join(ROOT, "concepts", "v09", "stand.png")).convert("RGB")
c = np.asarray(im).astype(float)
pink = np.minimum(c[..., 0], c[..., 2]) - c[..., 1]
alpha = np.clip(1 - (pink - 60) / 150, 0, 1)
edge = ndimage.binary_dilation(alpha < .98, iterations=2)
for k in (0, 2):
    c[..., k] = np.where(edge & (pink > 25), np.minimum(c[..., k], c[..., 1] + 45), c[..., k])
lab, n = ndimage.label(alpha > .5)
size = ndimage.sum(alpha > .5, lab, range(1, n + 1))
parts = sorted(np.argsort(size)[-4:] + 1, key=lambda i: ndimage.center_of_mass(lab == i)[0])
stand, rings = parts[0], sorted(parts[1:], key=lambda i: ndimage.center_of_mass(lab == i)[1])
for name, part in [("stand", stand)] + [("ring_%d" % (i + 1), p) for i, p in enumerate(rings)]:
    mask = ndimage.binary_dilation(lab == part, iterations=2)
    ys, xs = np.where(mask)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    rgba = np.dstack([c, alpha * 255 * mask]).astype("uint8")
    pic = Image.fromarray(rgba, "RGBA").crop((x0, y0, x1, y1))
    if name == "stand":
        pic = pic.resize((1100, round(pic.height * 1100 / pic.width)), Image.LANCZOS)
        print(name, pic.size)
    else:
        s = max(pic.size)
        sq = Image.new("RGBA", (s, s))
        at = ((s - pic.width) // 2, (s - pic.height) // 2)
        sq.paste(pic, at)
        hole = ndimage.binary_fill_holes(lab == part) & (lab != part)      # long khung: chan dung nam vua o day
        hl, hn = ndimage.label(hole)
        big = np.argmax(ndimage.sum(hole, hl, range(1, hn + 1))) + 1
        hy, hx = np.where(hl == big)
        print(name, "tam %.3f %.3f rong %.3f" % (((hx.min() + hx.max()) / 2 - x0 + at[0]) / s, ((hy.min() + hy.max()) / 2 - y0 + at[1]) / s, (hx.max() - hx.min()) / s))
        pic = sq.resize((320, 320), Image.LANCZOS)
    pic.save(os.path.join(OUT, name + ".png"), optimize=True)
