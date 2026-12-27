"""Cat hinh dot v07 (goi nap, nen Kho bau) vao assets: python tools/cut_v07.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC, UI = os.path.join(ROOT, "concepts", "v07"), os.path.join(ROOT, "assets", "ui")
os.makedirs(os.path.join(UI, "shop"), exist_ok=True)
Image.open(os.path.join(SRC, "bg_treasury.png")).convert("RGB").save(os.path.join(UI, "bg_treasury.jpg"), quality=88)
im = np.asarray(Image.open(os.path.join(SRC, "icons_shop.png")).convert("RGB"))
H, W = im.shape[:2]
top = im.max(axis=2)
# moi khoi sang thuoc ve o chua tam cua no, nen hinh lan qua mep o khong bi cat
lab, n = ndimage.label(ndimage.binary_dilation(top >= 14, iterations=3))
mid = ndimage.center_of_mass(top >= 14, lab, range(1, n + 1))
cell = np.zeros(n + 1, int) - 1
for i, (y, x) in enumerate(mid):
    cell[i + 1] = min(2, int(y * 3 / H)) * 4 + min(3, int(x * 4 / W))
own = cell[lab]
for i, name in enumerate(["gem_1", "gem_2", "gem_3", "gem_4", "gem_5", "gem_6", "bundle", "card", "ticket", "tree", "hard", "core"]):
    part = (own == i) & (top >= 14)
    body = ndimage.binary_fill_holes(part)
    edge = body & ~ndimage.binary_erosion(body)
    alpha = np.where(body, 255, 0)
    alpha[edge] = np.clip(top[edge].astype(int) * 6, 90, 255)
    ys, xs = np.where(body)
    img = Image.fromarray(np.dstack([im, alpha]).astype("uint8"), "RGBA").crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    s = max(img.size)
    sq = Image.new("RGBA", (s, s))
    sq.paste(img, ((s - img.width) // 2, (s - img.height) // 2))
    sq.resize((256, 256), Image.LANCZOS).save(os.path.join(UI, "shop", name + ".png"))
