"""Cat hinh dot v08 (don no, dau truong, hang, logo) vao assets: python tools/cut_v08.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC, UI = os.path.join(ROOT, "concepts", "v08"), os.path.join(ROOT, "assets", "ui")
os.makedirs(os.path.join(UI, "arena"), exist_ok=True)
Image.open(os.path.join(SRC, "bg_arena.png")).convert("RGB").save(os.path.join(UI, "bg_arena.jpg"), quality=88)


def cut(im, mask):
    """Vat dac thi giu nguyen, quang sang quanh no thi trong dan theo do sang."""
    top = im.max(axis=2).astype(float)
    solid = ndimage.binary_fill_holes(ndimage.binary_closing((top >= 46) & mask, iterations=2))
    solid = ndimage.binary_opening(solid, iterations=1)
    glow = np.clip((top - 10) / 150, 0, 1) * mask
    alpha = np.maximum(ndimage.gaussian_filter(solid.astype(float), .8), glow)
    rgb = im.astype(float)
    k = np.where(solid, 1, 1 / np.clip(top / 200, .08, 1))
    rgb = np.clip(rgb * k[..., None], 0, 255)
    img = np.dstack([rgb, alpha * 255]).astype("uint8")
    ys, xs = np.where(alpha > .08)
    return Image.fromarray(img, "RGBA").crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


im = np.asarray(Image.open(os.path.join(SRC, "icons_arena.png")).convert("RGB"))
H, W = im.shape[:2]
top = im.max(axis=2)
lab, n = ndimage.label(ndimage.binary_dilation(top >= 14, iterations=2))
mid = ndimage.center_of_mass(top >= 14, lab, range(1, n + 1))
cell = np.zeros(n + 1, int) - 1
for i, (y, x) in enumerate(mid):
    cell[i + 1] = min(3, int(y * 4 / H)) * 4 + min(3, int(x * 4 / W))
own = cell[lab]
for i, name in enumerate(["fury_an", "fury_linh", "fury_thiet", "fury_loi", "fury_da", "duel", "podium", "beacon",
                          "rank_0", "rank_1", "rank_2", "rank_3", "rank_4", "rank_5", "first_gift", "gate_open"]):
    img = cut(im, own == i)
    s = max(img.size)
    sq = Image.new("RGBA", (s, s))
    sq.paste(img, ((s - img.width) // 2, (s - img.height) // 2))
    sq.resize((256, 256), Image.LANCZOS).save(os.path.join(UI, "arena", name + ".png"))
logo = np.asarray(Image.open(os.path.join(SRC, "logo.png")).convert("RGB"))
img = cut(logo, np.ones(logo.shape[:2], bool))
img.thumbnail((1024, 1024), Image.LANCZOS)
img.save(os.path.join(UI, "logo.png"))
print(img.size)
