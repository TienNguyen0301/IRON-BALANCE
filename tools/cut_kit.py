"""Cat UI kit v0.4 thanh tung mon: python tools/cut_kit.py -> assets/ui/kit/. Khong ve them gi, chi cat va bo nen."""
import os
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as nd
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC, OUT = os.path.join(ROOT, "concepts", "v04", "ui"), os.path.join(ROOT, "assets", "ui", "kit")
os.makedirs(OUT, exist_ok=True)
# ten tung mon theo thu tu hang tren xuong, trai sang phai
SHEETS = {
    "battle_buttons": [["btn_idle", "btn_amber", "btn_charge"], ["btn_teal", "btn_red", "btn_off"]],
    "battle_icons": [["trap_hammer", "trap_spikes", "trap_bridge", "trap_ballista"], ["lock_closed", "lock_open", "repair", "swap"]],
    "tabs_and_panels": [["tab", "tab_on", "tab_ready", "tab_alarm"], ["speech", "hint"], ["pill", "switch_on", "switch_off", "pip_on", "pip_off"]],
    "bars_and_gauges": [["bar_gate"], ["bar_boss"], ["bar_balance"], ["bar_chain"], ["fill_amber", "fill_teal", "fill_red"], ["needle", "mark_star", "mark_arrow"]],
    "map_parts": [["node_next", "node_done", "node_locked", "node_boss", "node_boss_locked"], ["sign", "sign_locked"]],
    "popup_window": [["window"], ["plate_win"], ["plate_lose"]],
    "console_and_rows": [["console"], ["row"], ["topbar", "slot"]],
}
SYMBOLS = ["pause", "play", "back", "close", "restart", "home", "gear", "map", "tools", "book", "sound", "music", "vibrate", "lock", "forward"]
HOLES = {"battle_icons": 100, "map_parts": 40, "bars_and_gauges": 100}     # lo trong mat xich: cung la nen
MAX = {"battle_icons": 260}


def alpha(a, holes):
    """Nen xam: muc nen lay theo trung vi cuc bo quanh vien anh, vung gan nen va noi voi vien la nen."""
    bg = np.median(np.concatenate([a[:6].reshape(-1, 3), a[-6:].reshape(-1, 3), a[:, :6].reshape(-1, 3), a[:, -6:].reshape(-1, 3)]), 0)
    near = np.abs(nd.gaussian_filter(a, (.6, .6, 0)) - bg).max(2) < 13
    lab, n = nd.label(near)
    edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]])); out = np.isin(lab, edge[edge > 0])
    if holes:
        # kim loai sang mau nga nau (do cao hon xanh), con nen that thi lech deu ca ba kenh
        ids = range(1, n + 1); size = nd.sum(near, lab, ids); warm = nd.mean(a[..., 0] - a[..., 2], lab, ids) - (bg[0] - bg[2])
        out |= np.isin(lab, [i + 1 for i in range(n) if size[i] > holes and abs(warm[i]) < 5])
    keep = nd.binary_opening(~out, iterations=2)
    return keep


# long thanh do: khoet rong de ruot chay phia sau khung, banh rang van de len tren
CHANNELS = {"bar_gate": [(400, 110)], "bar_boss": [(400, 115)], "bar_balance": [(300, 72), (1000, 72)], "bar_chain": [(600, 40)]}


# khung chi de trang tri: vien xanh tat den (mau xanh ngoc danh rieng cho "san sang"), kim loai toi va it tuong phan hon
CALM = {"console": .62, "topbar": .55, "bar_gate": .68, "bar_boss": .72, "bar_balance": .72, "bar_chain": .68, "btn_idle": .74, "btn_off": .8, "btn_charge": .8, "btn_amber": 1., "btn_red": 1., "slot": .85, "pip_off": .8}


def calm(a, k):
    c = a[..., :3].astype(float); teal = np.clip((np.minimum(c[..., 1], c[..., 2]) - c[..., 0] - 18) / 40, 0, 1); teal = nd.gaussian_filter(teal, 1.2)[..., None]
    grey = c.mean(2, keepdims=True); c = c * (1 - teal) + (grey * .30 + np.array([30., 34, 38])) * teal
    base = np.array([44., 40, 43]); c = base + (c - base) * k            # keo ve mau sat nen
    a[..., :3] = np.clip(c, 0, 255).astype("uint8"); return a


def finish(name, r):
    a = np.asarray(r).copy()
    if name in CALM:
        a = calm(a, CALM[name])
    if name in CHANNELS:
        c = a[..., :3].astype(int); dark = (c.max(2) < 66) & (c.max(2) - c.min(2) < 26) & (a[..., 3] > 200)
        lab, _ = nd.label(nd.binary_opening(dark, iterations=2)); hole = np.isin(lab, [lab[y, x] for x, y in CHANNELS[name] if lab[y, x]])
        hole = nd.binary_erosion(nd.binary_fill_holes(hole), iterations=2); assert hole.sum() > 9000, name
        a[..., 3] = np.minimum(a[..., 3], 255 - nd.gaussian_filter(hole * 255., 1).astype("uint8"))
    elif name.startswith("fill_"):                 # chi lay ruot mau, bo khung
        a = a[19:66, 34:-34]; h, w = a.shape[:2]; y, x = np.mgrid[0:h, 0:w]; q = h / 2
        d = np.hypot(np.maximum(np.maximum(q - x, x - (w - 1 - q)), 0), y - (h - 1) / 2); a[..., 3] = np.clip((q - d) * 255, 0, 255)
    elif name == "speech":                         # bo duoi nhon: nguoi noi dung phia tren khung
        a[286:322, 100:220] = a[286:322, 600:720]; a = a[:322]
    return Image.fromarray(a)


def foes():
    """Chan dung dich lay tu o nhin thang cua sheet nhan vat."""
    from cut_ui import cut
    C = os.path.join(ROOT, "concepts")
    for ver, group, ids in (("v01", "enemies", ("foot_soldier", "runner", "armored_guard", "support_soldier", "chain_breaker", "siege_beast")),
                            ("v01", "bosses", ("bronze_armor", "chainbreaker", "fortress_beast")), ("v02", "bosses", ("gate_captain", "chain_warden", "furnace_overseer"))):
        for i in ids:
            im = Image.open(os.path.join(C, ver, "models", group, i + "_turnaround.png")).convert("RGB")
            im = cut(im.crop((6, 6, 500, 500)), 24)
            al = np.asarray(im)[..., 3] > 60; lab, n = nd.label(al); size = nd.sum(al, lab, range(1, n + 1))
            q = np.asarray(im).copy(); q[lab != int(np.argmax(size)) + 1] = 0; im = Image.fromarray(q); im = im.crop(im.getbbox())
            if "beast" not in i:                   # dau va vai: o vuong quanh dau
                half = int(im.height * .27); top = np.asarray(im)[int(im.height * .07):int(im.height * .16), :, 3] > 60; cx = int(np.median(np.nonzero(top)[1]))
                im = im.crop((cx - half, 0, cx + half, 2 * half))
            im.thumbnail((190, 190), Image.LANCZOS); im.save(os.path.join(OUT, "foe_" + i + ".png"))


def main():
    boxes = {}
    for sheet, rows in SHEETS.items():
        im = Image.open(os.path.join(SRC, sheet + ".png")).convert("RGB"); a = np.asarray(im).astype(float)
        keep = alpha(a, HOLES.get(sheet, 0)); lab, n = nd.label(nd.binary_dilation(keep, iterations=10 if sheet == "battle_icons" else 4))
        parts = [(s, i + 1) for i, s in enumerate(nd.find_objects(lab)) if (keep & (lab == i + 1)).sum() > 900]
        want = sum(rows, [])
        assert len(parts) == len(want), (sheet, len(parts), [(p[0][1].start, p[0][0].start, p[0][1].stop, p[0][0].stop) for p in parts])
        parts.sort(key=lambda p: p[0][0].start + p[0][0].stop); at = 0
        for names in rows:
            for name, (s, i) in zip(names, sorted(parts[at:at + len(names)], key=lambda p: p[0][1].start)):
                k = nd.binary_erosion(keep & (lab == i), iterations=1)
                al = Image.fromarray((k * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(.7))
                r = im.convert("RGBA"); r.putalpha(al); r = r.crop(al.point(lambda v: 255 if v > 24 else 0).getbbox())
                m = MAX.get(sheet)
                if m and max(r.size) > m:
                    r.thumbnail((m, m), Image.LANCZOS)
                r = finish(name, r); r.save(os.path.join(OUT, name + ".png")); boxes[name] = r.size
            at += len(names)
    im = Image.open(os.path.join(SRC, "menu_symbols.png")).convert("L"); w, h = im.width / 5, im.height / 3
    a = np.asarray(im) > 90; lab, n = nd.label(nd.binary_dilation(a, iterations=14)); cells = {}
    for i, s in enumerate(nd.find_objects(lab)):
        c = int((s[1].start + s[1].stop) / 2 / w) + 5 * int((s[0].start + s[0].stop) / 2 / h); cells.setdefault(c, []).append(s)
    for i, name in enumerate(SYMBOLS):
        x0 = min(s[1].start for s in cells[i]); x1 = max(s[1].stop for s in cells[i]); y0 = min(s[0].start for s in cells[i]); y1 = max(s[0].stop for s in cells[i])
        m = im.crop((x0, y0, x1, y1)); q = max(m.size); sq = Image.new("L", (q, q)); sq.paste(m, ((q - m.width) // 2, (q - m.height) // 2)); sq = sq.resize((128, 128), Image.LANCZOS)
        r = Image.new("RGBA", (128, 128), (255, 255, 255, 0)); r.putalpha(sq); r.save(os.path.join(OUT, "sym_" + name + ".png")); boxes["sym_" + name] = r.size
    return boxes


if __name__ == "__main__":
    for k, v in main().items():
        print(k, *v)
    foes()
