"""Ve texture atlas dung chung cho moi model Iron Balance (4x4 o, 1024px).
Chay: python tools/modelgen/make_atlas.py
"""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "textures")
N = 256
# Thu tu o phai khop voi core.TILES
TILES = ["stone", "stone_light", "iron", "wood", "gold", "teal_glow", "ember_glow", "red",
         "rust", "leather", "skin", "hair", "teal", "linen", "dark", "ivory"]
COL = dict(stone="#786660", stone_light="#a8968a", iron="#74625c", wood="#d58442", gold="#f39f3c",
           teal_glow="#35d6de", ember_glow="#ff5f12", red="#b8403a", rust="#c05a33", leather="#8f5637",
           skin="#f6b083", hair="#70452f", teal="#2f8d8a", linen="#e0cda9", dark="#54453f", ivory="#ecd9b4")


def noise(seed, fx, fy, width=0.6):
    """Nhieu lap lai (tileable), tan so trung tam fx/fy chu ky moi o."""
    rng = np.random.default_rng(seed)
    spec = np.fft.fft2(rng.standard_normal((N, N)))
    kx = np.fft.fftfreq(N, 1 / N)[None, :]
    ky = np.fft.fftfreq(N, 1 / N)[:, None]
    r = np.sqrt((kx / fx) ** 2 + (ky / fy) ** 2)
    g = np.exp(-((r - 0.7) / width) ** 2)
    g[0, 0] = 0
    n = np.real(np.fft.ifft2(spec * g))
    return n / n.std()


def tile(name, i):
    c = np.array([int(COL[name][k:k + 2], 16) for k in (1, 3, 5)], float) / 255
    lum = np.zeros((N, N))
    warm = np.zeros((N, N))
    s = 100 * i
    if name in ("stone", "stone_light", "iron"):
        lum += 0.045 * noise(s, 3, 3) + 0.03 * noise(s + 1, 9, 9) + 0.015 * noise(s + 2, 40, 40)
        warm += 0.012 * noise(s + 3, 4, 4)
        d = noise(s + 4, 3.0, 3.0)
        mask = noise(s + 5, 2, 2) > (0.75 if name != "iron" else 1.3)
        crack = np.exp(-(d / 0.035) ** 2) * mask
        lum -= 0.22 * crack
        lum += 0.16 * np.roll(crack, (2, 2), (0, 1))          # vien sang canh vet nut
    elif name == "wood":
        y = np.arange(N)[:, None] / N
        warp = 0.55 * noise(s, 1.5, 3)
        rings = np.sin(2 * np.pi * (9 * y) + warp * 1.6)
        lum += 0.05 * rings + 0.06 * noise(s + 1, 2, 22) + 0.03 * noise(s + 2, 5, 60)
        groove = np.clip(noise(s + 3, 1.2, 16) - 1.35, 0, 1)
        lum -= 0.30 * groove
        warm += 0.02 * noise(s + 4, 2, 8)
    elif name == "gold":
        lum += 0.06 * noise(s, 3, 3) + 0.035 * noise(s + 1, 10, 6)
        lum -= 0.16 * np.clip(noise(s + 2, 14, 14) - 2.0, 0, 1)
        warm += 0.035 * noise(s + 3, 3, 3)
    elif name in ("teal_glow", "ember_glow"):
        lum += 0.09 * noise(s, 3, 3)
    elif name in ("red", "rust", "teal", "linen", "dark"):
        lum += 0.05 * noise(s, 3, 4) + 0.022 * noise(s + 1, 12, 12) + 0.012 * noise(s + 2, 50, 50)
    elif name == "leather":
        lum += 0.06 * noise(s, 3, 3) + 0.035 * noise(s + 1, 16, 16)
        lum += 0.05 * np.clip(noise(s + 2, 10, 10) - 1.6, 0, 1)
    elif name == "skin":
        lum += 0.022 * noise(s, 2, 2)
        warm += 0.02 * noise(s + 1, 3, 3)
    elif name == "hair":
        lum += 0.10 * noise(s, 1.5, 14) + 0.04 * noise(s + 1, 3, 40)
    elif name == "ivory":
        lum += 0.05 * noise(s, 2, 10)
    img = c[None, None, :] * (1 + lum[..., None])
    img[..., 0] *= 1 + warm
    img[..., 2] *= 1 - warm
    return np.clip(img, 0, 1)


def main():
    os.makedirs(OUT, exist_ok=True)
    A = np.zeros((4 * N, 4 * N, 3))
    E = np.zeros_like(A)
    R = np.zeros_like(A)        # glTF: G = roughness, B = metallic
    rough = dict(gold=0.38, iron=0.55, teal_glow=0.25, ember_glow=0.4, skin=0.7, stone=0.82, stone_light=0.85, wood=0.75)
    metal = dict(gold=0.45, iron=0.25)
    for i, name in enumerate(TILES):
        y, x = (i // 4) * N, (i % 4) * N
        t = tile(name, i)
        A[y:y + N, x:x + N] = t
        if name.endswith("_glow"):
            E[y:y + N, x:x + N] = t
        R[y:y + N, x:x + N, 0] = 1
        R[y:y + N, x:x + N, 1] = rough.get(name, 0.88)
        R[y:y + N, x:x + N, 2] = metal.get(name, 0.0)
    for arr, fn, size in ((A, "ib_atlas_albedo.png", 1024), (E, "ib_atlas_emission.png", 256), (R, "ib_atlas_orm.png", 256)):
        im = Image.fromarray((arr * 255 + 0.5).astype(np.uint8))
        if size != 1024:
            im = im.resize((size, size), Image.BOX)
        im.save(os.path.join(OUT, fn), optimize=True)
        print(fn, im.size, os.path.getsize(os.path.join(OUT, fn)) // 1024, "KB")


main()
