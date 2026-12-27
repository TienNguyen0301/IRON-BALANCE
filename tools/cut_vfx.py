"""Cat bo hieu ung v0.5 (concepts/v05/vfx) thanh tung hinh trong assets/textures/vfx.

Nen den: do sang lam do trong (tach khoi nen den de hinh van dam tren duong sang mau).
Nen hong: tach theo mau. Chay: python tools/cut_vfx.py
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "concepts/v05/vfx")
OUT = os.path.join(ROOT, "assets/textures/vfx")

# ten, do dam (cao = phan toi cung dac), canh lon nhat (px), vuong hay cat sat
IMPACTS = [("crack", 5.0, 384, True), ("shock", 3.0, 384, True), ("boom", 4.0, 320, True),
           ("hit_teal", 1.6, 256, True), ("slash", 1.8, 256, True), ("geyser", 3.0, 384, False)]
SHOTS = [("bolt", 1.8, 320, False), ("comet", 1.8, 320, False), ("gust", 1.6, 384, False),
         ("seal", 3.0, 320, True), ("beam", 1.4, 320, False), ("clash", 1.6, 256, True)]
BITS = [("puff_a", 160), ("puff_b", 128), ("puff_dark", 160), ("chip_a", 96), ("chip_b", 96), ("wood", 128)]


def cells(name, split=0.5):
    im = np.asarray(Image.open(os.path.join(SRC, name + ".png")).convert("RGB")).astype(float) / 255
    h, w = int(im.shape[0] * split), im.shape[1] // 3
    return [im[a:b, c * w:(c + 1) * w] for a, b in ((0, h), (h, im.shape[0])) for c in range(3)]


def crop(rgba, square, pad=6):
    ys, xs = np.where(rgba[..., 3] > 0.05)
    t, b, l, r = ys.min() - pad, ys.max() + pad + 1, xs.min() - pad, xs.max() + pad + 1
    if square:                          # giu tam de vong khong lech khi no ra
        half = max(b - t, r - l) // 2 + 1
        cy, cx = (t + b) // 2, (l + r) // 2
        t, b, l, r = cy - half, cy + half, cx - half, cx + half
    out = np.zeros((b - t, r - l, 4))
    H, W = rgba.shape[:2]
    a, c, d, e = max(t, 0), min(b, H), max(l, 0), min(r, W)
    out[a - t:c - t, d - l:e - l] = rgba[a:c, d:e]
    return out


def save(name, rgba, side):
    # thu nho tren mau da nhan do trong de vien khong bi ban
    pre = rgba.copy()
    pre[..., :3] *= rgba[..., 3:]
    k = side / max(pre.shape[:2])
    size = (max(1, round(pre.shape[1] * k)), max(1, round(pre.shape[0] * k)))
    ch = [np.asarray(Image.fromarray(pre[..., i].astype(np.float32)).resize(size, Image.LANCZOS)) for i in range(4)]
    small = np.clip(np.stack(ch, -1), 0, 1)
    a = small[..., 3:]
    small[..., :3] = np.where(a > 0.002, small[..., :3] / np.maximum(a, 0.002), 0).clip(0, 1)
    Image.fromarray((small * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"), optimize=True)
    print(name, size)


def on_black(im, gain):
    light = np.clip(im.max(-1) - 0.015, 0, 1)
    a = np.clip(light * gain, 0, 1)
    return np.dstack([np.where(a[..., None] > 0.004, im / np.maximum(a[..., None], 0.004), 0).clip(0, 1), a])


def on_pink(im):
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    pink = np.clip((np.minimum(r, b) - g) * 1.15, 0, 1)
    a = np.clip((1 - pink) * 1.25 - 0.18, 0, 1)
    lab, n = ndimage.label(a > 0.5)
    big = 1 + np.argmax(ndimage.sum(a > 0.5, lab, range(1, n + 1)))
    a *= ndimage.binary_dilation(lab == big, iterations=3)
    solid = a > 0.97
    near = ndimage.distance_transform_edt(~ndimage.binary_erosion(solid, iterations=2), return_distances=False, return_indices=True)
    clean = im[near[0], near[1]]         # vien lay mau tu ben trong, het am hong
    return np.dstack([np.where((a < 0.999)[..., None] | (pink > 0.02)[..., None], clean, im), a])


if __name__ == "__main__":
    for sheet, items in (("impacts", IMPACTS), ("projectiles", SHOTS)):
        for im, (name, gain, side, square) in zip(cells(sheet, 0.44 if sheet == "projectiles" else 0.5), items):
            save(name, crop(on_black(im, gain), square), side)
    for im, (name, side) in zip(cells("particles"), BITS):
        save(name, crop(on_pink(im), True, 3), side)
