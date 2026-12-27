"""Ve them vai hinh hieu ung tu tinh toan: python tools/make_vfx.py  -> assets/textures/vfx/{lightning,ring,flare,focus}.png
lightning: tia set dung; ring: vong song mong; flare: quang sang; focus: vach toc do quanh khung hinh luc ha guc."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "vfx")
rng = np.random.default_rng(12)


def save(name, rgb, a):
    a = np.clip(a, 0, 1); rgb = np.clip(rgb, 0, 1)
    Image.fromarray((np.dstack([rgb, a]) * 255).astype("uint8"), "RGBA").save(os.path.join(OUT, name + ".png"), optimize=True)


def polar(n):
    y, x = np.mgrid[0:n, 0:n]; x = (x + .5) / n * 2 - 1; y = (y + .5) / n * 2 - 1
    return np.hypot(x, y), np.arctan2(y, x)


def zigzag(x0, x1, y0, y1, jag, steps):
    p = [(x0, y0)]
    for i in range(1, steps):
        k = i / steps; p.append((x0 + (x1 - x0) * k + rng.uniform(-jag, jag), y0 + (y1 - y0) * k + rng.uniform(-6, 6)))
    return p + [(x1, y1)]


# tia set: mot nhanh chinh tu tren xuong, bon nhanh phu; loi trang, vien xanh, quang mo
W, H = 192, 448
layers = [Image.new("L", (W, H), 0) for _ in range(2)]
main = zigzag(W * .55, W * .5, 6, H - 14, 26, 9)
for im, wide in zip(layers, (15, 6)):
    d = ImageDraw.Draw(im); d.line(main, fill=255, width=wide, joint="curve")
for i in (2, 4, 5, 7):
    x, y = main[i]; side = -1 if i % 2 else 1
    arm = zigzag(x, np.clip(x + side * rng.uniform(38, 70), 12, W - 12), y, y + rng.uniform(50, 95), 9, 4)
    for im, wide in zip(layers, (8, 3)):
        ImageDraw.Draw(im).line(arm, fill=230, width=wide, joint="curve")
body = np.asarray(layers[0].filter(ImageFilter.GaussianBlur(1.5)), float) / 255
core = np.asarray(layers[1].filter(ImageFilter.GaussianBlur(1.0)), float) / 255
halo = np.asarray(layers[0].filter(ImageFilter.GaussianBlur(13)), float) / 255
foot = np.exp(-(((np.mgrid[0:H, 0:W][1] - W * .5) / 46) ** 2 + ((np.mgrid[0:H, 0:W][0] - (H - 22)) / 16) ** 2))
a = np.clip(body + halo * 1.1 + foot * .9, 0, 1)
white = np.clip(core * 1.2 + foot ** 2, 0, 1)[..., None]
save("lightning", np.array([.42, .72, 1.0]) * (1 - white) + white, a * np.clip(np.minimum(np.mgrid[0:H, 0:W][1], W - 1 - np.mgrid[0:H, 0:W][1]) / 14, 0, 1))

# vong song mong: vien sac o ngoai, tan dan vao trong, hoi go ghe cho do cung
r, th = polar(256)
edge = .90 + .012 * np.sin(th * 9 + 1) + .008 * np.sin(th * 23)
line = np.exp(-((r - edge) / .022) ** 2)
inner = np.where(r < edge, np.exp(-(edge - r) / .13), 0) * .55
save("ring", np.dstack([np.ones_like(r)] * 3), np.where(r > .985, 0, np.maximum(line, inner)))

# quang sang mem co bon canh
r, th = polar(256)
glow = np.exp(-(r / .30) ** 2) + .35 * np.exp(-(r / .62) ** 2)
star = np.exp(-np.abs(np.sin(th * 2)) * 9) * np.exp(-r * 3.2) * .9
save("flare", np.dstack([np.ones_like(r)] * 3), (glow + star) * np.clip((1 - r) / .25, 0, 1))

# vach toc do: nhung nem nhon tu mep chi vao giua
r, th = polar(512); a = np.zeros_like(r)
for _ in range(64):
    c = rng.uniform(-np.pi, np.pi); half = rng.uniform(.006, .022); start = rng.uniform(.52, .86)
    d = np.abs(np.angle(np.exp(1j * (th - c)))); grow = np.clip((r - start) / (1.35 - start), 0, 1)
    a = np.maximum(a, np.clip((half * grow - d) / .004 + .5, 0, 1) * np.clip(grow * 5, 0, 1) * rng.uniform(.55, 1))
save("focus", np.dstack([np.ones_like(r)] * 3), a)
print("xong")


def pick_iron():
    """Sat roi trong tran: lam sang va them quang vang de noi khoi san toi va giap linh."""
    from PIL import ImageEnhance, ImageFilter
    src = Image.open("assets/ui/icon_iron.png").convert("RGBA")
    src.thumbnail((92, 92), Image.LANCZOS)
    n = 128
    pad = Image.new("RGBA", (n, n))
    pad.paste(src, ((n - src.width) // 2, (n - src.height) // 2))
    a = pad.getchannel("A")
    halo = a.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(6)).point(lambda v: int(v * 0.75))
    rim = a.filter(ImageFilter.MaxFilter(5))
    out = Image.new("RGBA", (n, n), (255, 190, 80, 0))
    out.putalpha(halo)
    edge = Image.new("RGBA", (n, n), (255, 226, 150, 255))
    edge.putalpha(rim)
    out = Image.alpha_composite(out, edge)
    rgb = ImageEnhance.Contrast(ImageEnhance.Brightness(pad.convert("RGB")).enhance(1.75)).enhance(1.1)
    rgb.putalpha(a)
    Image.alpha_composite(out, rgb).save("assets/textures/vfx/pick_iron.png")


pick_iron()
