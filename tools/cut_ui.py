"""Cat tranh concept thanh hinh giao dien: python tools/cut_ui.py -> assets/ui/. Khong ve them gi, chi cat, bo nen, thu nho."""
import os
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as nd
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
C, OUT = os.path.join(ROOT, "concepts"), os.path.join(ROOT, "assets", "ui")
os.makedirs(OUT, exist_ok=True)
sheet = lambda p: Image.open(os.path.join(C, p)).convert("RGB")


def cut(im, thr=26, holes=0):
    """Bo nen noi lien voi vien anh: diem gan mau vien (noi suy theo bon goc) va cham vien."""
    a = np.asarray(im).astype(float); h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w]; y = y[..., None] / (h - 1); x = x[..., None] / (w - 1)
    c = [np.median(a[s].reshape(-1, 3), 0) for s in ((slice(0, 8), slice(0, 8)), (slice(0, 8), slice(-8, None)), (slice(-8, None), slice(0, 8)), (slice(-8, None), slice(-8, None)))]
    bg = (c[0] * (1 - x) + c[1] * x) * (1 - y) + (c[2] * (1 - x) + c[3] * x) * y
    near = np.abs(a - bg).max(2) < thr
    lab, n = nd.label(near); edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]])); edge = edge[edge > 0]
    out = np.isin(lab, edge)
    if holes:
        size = nd.sum(near, lab, range(1, n + 1)); out |= np.isin(lab, [i + 1 for i, s in enumerate(size) if s > holes])
    keep = nd.binary_opening(~out, iterations=1); lab, n = nd.label(keep)
    if n > 1:
        size = nd.sum(keep, lab, range(1, n + 1)); keep = np.isin(lab, [i + 1 for i, s in enumerate(size) if s > size.max() * .01])
    al = Image.fromarray((nd.binary_erosion(keep, iterations=1) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(.8))
    r = im.convert("RGBA"); r.putalpha(al)
    return r.crop(al.point(lambda v: 255 if v > 20 else 0).getbbox())


def save(im, name, w=None, h=None):
    k = min((w or 9999) / im.width, (h or 9999) / im.height, 1)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    im.save(os.path.join(OUT, name + (".png" if im.mode == "RGBA" else ".jpg")), quality=88)
    return im


def main():
    for f, n in (("ui/menu_background", "bg_menu"), ("ui/campaign_map", "bg_map"), ("ui/workshop_background", "bg_workshop"), ("ui/result_victory", "bg_win"), ("ui/result_defeat", "bg_lose"),
                 ("environment/chapter_1_stone_gate", "bg_chapter_1"), ("environment/chapter_2_chain_corridor", "bg_chapter_2"), ("environment/chapter_3_furnace", "bg_chapter_3")):
        save(sheet(f"v02/{f}.png"), n)
    save(cut(sheet("v02/ui/logo.png"), 22, 700), "logo", 900)
    save(sheet("v02/ui/app_icon.png"), "app_icon", 512)

    I = sheet("v02/ui/resource_icons.png"); icons = {}
    for i, n in enumerate(("iron", "blueprint", "star", "star_empty", "chain", "brake", "gear", "gate")):
        icons[n] = save(cut(I.crop((i % 4 * 384 + 2, i // 4 * 512 + 2, i % 4 * 384 + 382, i // 4 * 512 + 510)), 14), "icon_" + n, 220, 220)

    S = sheet("v02/ui/upgrade_cards.png"); k = 1536 / 1200
    boxes = [(20, 238), (258, 476), (493, 711), (726, 944), (963, 1182)]
    cards = [cut(S.crop((int(a * k) - 6, int(112 * k), int(b * k) + 6, int(664 * k))), 14) for a, b in boxes]
    for n, c in zip(("chain", "ready", "area", "combo", "repair"), cards):
        save(c, "card_" + n, 330)
    # ba the chua co tranh rieng: dung khung the + bieu tuong co san tren nen dem
    base = cards[0]; W, H = base.size; win = (int(W * .065), int(H * .222), int(W * .935), int(H * .695))
    fx = lambda n: Image.open(os.path.join(ROOT, "assets/textures/vfx", n + ".png"))
    for n, art, glow in (("damage", fx("impact"), "ring_teal"), ("gate", icons["gate"], "motes"), ("cool", icons["gear"], "motes")):
        c = base.copy(); w, h = win[2] - win[0], win[3] - win[1]
        y = np.linspace(0, 1, h)[:, None, None]; night = np.broadcast_to(np.array([16, 26, 48]) * (1 - y) + np.array([34, 44, 62]) * y, (h, w, 3)).astype("uint8")
        p = Image.fromarray(night.copy()).convert("RGBA")
        g = fx(glow).resize((w, w)); p.alpha_composite(g, (0, (h - w) // 2))
        s = int(w * .86); q = art.resize((s, round(art.height * s / art.width)), Image.LANCZOS); p.alpha_composite(q, ((w - s) // 2, (h - q.height) // 2))
        m = Image.new("L", (w, h), 255); c.paste(p, win[:2], m); save(c, "card_" + n, 330)

    K = sheet("v02/ui/interface_kit.png")
    for n, b in dict(panel=(48, 8, 702, 412), button_gold=(774, 30, 1134, 148), button_iron=(774, 162, 1134, 282), button_square=(876, 295, 1032, 448), bar=(48, 434, 620, 518), round=(105, 520, 358, 766)).items():
        save(cut(K.crop([int(v * k) for v in b]), 26), n)

    for f, n, box in (("v01/models/characters/an", "an", (0, 0, 512, 512)), ("v01/models/characters/linh", "linh", (0, 0, 512, 512)), ("v03/models/characters/keeper", "keeper", (0, 0, 505, 512)),
                      ("v03/models/characters/villager_elder", "elder", (0, 0, 505, 512)), ("v03/models/characters/villager_woman", "woman", (0, 0, 505, 512)), ("v03/models/bosses/armor_commander", "commander", (0, 0, 505, 512))):
        im = cut(sheet(f + "_turnaround.png").crop(box).crop((6, 6, box[2] - 6, 500)), 24, 250 if n in ("commander", "elder") else 0); h = im.height
        im = im.crop((0, 0, im.width, int(h * .62))); save(im, "face_" + n)
    M = sheet("v03/models/mechanisms/power_diverter_turnaround.png"); save(cut(M.crop((1030, 520, 1530, 1020)), 24), "icon_diverter", 220, 220)


if __name__ == "__main__":
    main()
