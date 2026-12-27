"""Cat hinh dot v09 vao assets/ui: ky nang, xuong, che do, goi hang, the trong tran, chan dung, linh: python tools/cut_v09.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC, OUT = os.path.join(ROOT, "concepts", "v09"), os.path.join(ROOT, "assets", "ui")
SHEETS = {
    "skills_a.png": ["hot_heart", "bronze_skin", "gale", "mend", "twin", "whirl", "ice_head", "shatter",
                     "thorns", "blizzard", "mist", "guard", "fist", "burst", "crackle", "giant"],
    "skills_b.png": ["revive", "arc", "swift", "beat", "storm", "fox", "long_moon", "long_chain",
                     "fire_head", "bandage", "rush", "glass", "watch", "rise", "double", "keep"],
    "icons_c.png": ["../up/power", "../up/spin", "../up/run", "../up/life", "../up/fury", "../up/cards", "../arena/endless", "../arena/daily",
                    "../arena/xp", "../shop/trip_1", "../shop/trip_2", "../shop/trip_4", "../shop/noads", "pull", "heavy", "../kit/arm_mace"],
}
## The trong tran: khung trong + hinh giua.
CARDS = {"area": "giant", "combo": "twin", "chain": "long_chain", "damage": "fire_head", "ready": "thorns", "cool": "whirl", "gate": "bandage", "repair": "../up/fury"}
FACES = {"faces_1.png": ["an", "linh"], "faces_2.png": ["commander", "keeper"], "faces_3.png": ["elder", "woman"]}
FOES = ["lancer", "slinger", "stoker", "bomber"]


def cut(im, mask):
    """Vat dac thi giu nguyen, quang sang quanh no thi trong dan theo do sang."""
    top = im.max(axis=2).astype(float)
    solid = ndimage.binary_fill_holes(ndimage.binary_closing((top >= 46) & mask, iterations=2))
    dark, n = ndimage.label(solid & (top < 12))              # long den cua vong xich, vong gio: phai nhin xuyen qua
    if n:
        big = np.r_[False, ndimage.sum(np.ones_like(top), dark, range(1, n + 1)) > 700]
        solid &= ~big[dark]
    solid = ndimage.binary_opening(solid, iterations=1)
    glow = np.clip((top - 10) / 150, 0, 1) * mask
    alpha = np.maximum(ndimage.gaussian_filter(solid.astype(float), .8), glow)
    k = np.where(solid, 1, 1 / np.clip(top / 200, .08, 1))
    rgb = np.clip(im.astype(float) * k[..., None], 0, 255)
    ys, xs = np.where(alpha > .08)
    return Image.fromarray(np.dstack([rgb, alpha * 255]).astype("uint8"), "RGBA").crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def key(im):
    """Nen hong tim: tach nen theo do tim roi go sac tim khoi vien."""
    c = im.astype(float)
    pink = np.minimum(c[..., 0], c[..., 2]) - c[..., 1]              # nen thuan 255, vat gan nhu am
    alpha = np.clip(1 - (pink - 60) / 150, 0, 1)
    lim = c[..., 1] + 45
    edge = ndimage.binary_dilation(alpha < .98, iterations=2)
    for k in (0, 2):
        c[..., k] = np.where(edge & (pink > 25), np.minimum(c[..., k], lim), c[..., k])
    lab, n = ndimage.label(alpha > .5)
    size = np.r_[0, ndimage.sum(alpha > .5, lab, range(1, n + 1))]
    alpha *= ndimage.binary_dilation(size[lab] > 60, iterations=2)
    return np.dstack([c, alpha * 255]).astype("uint8")


def trim(rgba):
    ys, xs = np.where(rgba[..., 3] > 20)
    return Image.fromarray(rgba, "RGBA").crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def put(img, name):
    path = os.path.normpath(os.path.join(OUT, name + ".png"))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)


def square(img, size, room=1.04):
    s = int(max(img.size) * room)
    sq = Image.new("RGBA", (s, s))
    sq.paste(img, ((s - img.width) // 2, (s - img.height) // 2))
    return sq.resize((size, size), Image.LANCZOS)


for sheet, names in SHEETS.items():
    im = np.asarray(Image.open(os.path.join(SRC, sheet)).convert("RGB"))
    H, W = im.shape[:2]
    top = im.max(axis=2)
    lab, n = ndimage.label(ndimage.binary_dilation(top >= 16, iterations=2))
    cell = np.full(n + 1, -1)
    for i, (y, x) in enumerate(ndimage.center_of_mass(top >= 16, lab, range(1, n + 1))):
        if y == y and x == x:
            cell[i + 1] = min(3, int(y * 4 / H)) * 4 + min(3, int(x * 4 / W))
    own = cell[lab]
    for i, name in enumerate(names):
        put(square(cut(im, own == i), 256), "skill/" + name)
    print(sheet, len(names))

frame = Image.open(os.path.join(SRC, "card.png")).convert("RGB")
a = np.asarray(frame).max(axis=2)
solid = ndimage.binary_fill_holes(ndimage.binary_closing(a > 26, iterations=3))
lab, n = ndimage.label(solid)
solid = lab == 1 + int(np.argmax(ndimage.sum(solid, lab, range(1, n + 1))))
solid = ndimage.binary_erosion(solid, iterations=1)
rgba = np.dstack([np.asarray(frame), ndimage.gaussian_filter(solid.astype(float), .8) * 255]).astype("uint8")
frame = trim(rgba)
for card, name in CARDS.items():
    one = frame.copy()
    art = Image.open(os.path.join(OUT, "skill", name + ".png"))
    w = int(frame.width * .74)
    art = art.resize((w, w), Image.LANCZOS)
    one.alpha_composite(art, ((frame.width - w) // 2, int(frame.height * .452) - w // 2))
    put(one.resize((560, 1380), Image.LANCZOS), "card_" + card)

for sheet, names in FACES.items():
    if os.path.exists(os.path.join(SRC, sheet)):
        im = key(np.asarray(Image.open(os.path.join(SRC, sheet)).convert("RGB")))
        lab, n = ndimage.label(im[..., 3] > 60)
        big = sorted(sorted(range(1, n + 1), key=lambda k: -np.sum(lab == k))[:2], key=lambda k: np.where(lab == k)[1].mean())
        for name, k in zip(names, big):
            one = im.copy()
            one[..., 3] = np.where(ndimage.binary_dilation(lab == k, iterations=2), one[..., 3], 0)
            face = trim(one)
            face.thumbnail((768, 768), Image.LANCZOS)
            put(face, "face_" + name)
            print(name, face.size)

if os.path.exists(os.path.join(SRC, "foes.png")):
    im = key(np.asarray(Image.open(os.path.join(SRC, "foes.png")).convert("RGB")))
    H, W = im.shape[:2]
    for i, name in enumerate(FOES):
        y, x = i // 2 * H // 2, i % 2 * W // 2
        bust = trim(im[y:y + H // 2, x:x + W // 2].copy())
        s = min(bust.width, bust.height)
        side = max(bust.size)
        sq = Image.new("RGBA", (side, side))
        sq.paste(bust, ((side - bust.width) // 2, side - bust.height))
        put(sq.resize((256, 256), Image.LANCZOS), "kit/foe_" + name)
