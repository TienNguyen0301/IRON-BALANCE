"""Cat hinh dot v06 (nen vung, mat san, di vat, hang cho) vao assets: python tools/cut_v06.py"""
import os
import numpy as np
from PIL import Image
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC, UI, LAND = (os.path.join(ROOT, *p) for p in (("concepts", "v06"), ("assets", "ui"), ("assets", "textures", "land")))
os.makedirs(LAND, exist_ok=True)
os.makedirs(os.path.join(UI, "relic"), exist_ok=True)
for n in ("bg_region_ice", "bg_region_crystal", "bg_region_lava", "bg_world_map", "bg_market"):
    Image.open(os.path.join(SRC, n + ".png")).convert("RGB").save(os.path.join(UI, n + ".jpg"), quality=88)
for n in ("floor_bridge", "floor_ice", "floor_mine", "floor_factory", "floor_basalt"):
    Image.open(os.path.join(SRC, n + ".png")).convert("RGB").resize((768, 768), Image.LANCZOS).save(os.path.join(LAND, n + ".jpg"), quality=88)


def cut(sheet, names):
    """Nen den tuyen -> trong suot; chi xoa phan den noi lien voi mep de khong thung vien den cua hinh."""
    from collections import deque
    im = np.asarray(Image.open(os.path.join(SRC, sheet)).convert("RGB")).astype(float)
    H, W = im.shape[:2]
    for i, name in enumerate(names):
        r, c = divmod(i, 4)
        a = im[H * r // 3:H * (r + 1) // 3, W * c // 4:W * (c + 1) // 4]
        top = a.max(axis=2)
        h, w = top.shape
        out = np.zeros((h, w), bool)
        q = deque([(y, x) for y in range(h) for x in (0, w - 1)] + [(y, x) for x in range(w) for y in (0, h - 1)])
        while q:
            y, x = q.popleft()
            if 0 <= y < h and 0 <= x < w and not out[y, x] and top[y, x] < 14:
                out[y, x] = True
                q.extend(((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)))
        alpha = np.where(out, 0.0, 255.0)
        edge = ~out & (np.roll(out, 1, 0) | np.roll(out, -1, 0) | np.roll(out, 1, 1) | np.roll(out, -1, 1))
        alpha[edge] = np.clip(top[edge] * 6, 90, 255)
        ys, xs = np.where(~out)
        img = Image.fromarray(np.dstack([a, alpha]).astype("uint8"), "RGBA").crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
        s = max(img.size)
        sq = Image.new("RGBA", (s, s))
        sq.paste(img, ((s - img.width) // 2, (s - img.height) // 2))
        sq.resize((224, 224), Image.LANCZOS).save(os.path.join(UI, "relic", name + ".png"))


cut("icons_relics.png", ["boots", "stone", "magnet", "flint", "feather", "fang", "spring", "cold", "dust", "oil", "lava", "badge"])
cut("icons_market.png", ["gem", "chest", "chest_gold", "quest", "trophy", "potion", "keg", "iron", "trail_fire", "trail_frost", "trail_storm", "trail_gold"])
