"""Buoc 2 (Python he thong, can numpy + scipy + Pillow): nan khoi theo concept va son bang chinh anh concept.

python tools/modelgen/paint.py THU_MUC_STAGE ten ...
Vao: <ten>.npz cua stage1.py + sheet concept. Ra: <ten>_fit.npz (dinh moi, pivot, xuong), <ten>.png (RGB = son, A = phat sang).
"""
import glob
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree

from palette import PAL, RGB, TILES

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
N = 512                                 # khung lam viec
FILL = 430                              # canh dai nhat cua model tren khung
TEX = 1024
SOFT = float(os.environ.get('SOFT', .8))             # muc tin tranh khi mau khac vat lieu cua khoi
# ten: (cot, hang, yaw, pitch, do lech tim kiem yaw, pitch)
VIEWS = {"front": (0, 0, 0, 0), "side": (1, 0, 90, 0), "back": (2, 0, 180, 0), "top": (0, 1, 0, 90), "quarter": (2, 1, 35, 32)}
FLIP = {"linh": ("side",), "da": ("side",), "linh_aodai": ("side",), "armored_guard": ("back",), "fortress_beast": ("back",), "drawbridge": ("side",), "paired_balance_platform": ("back",)}      # goc nhin ve nguoc chieu trong sheet
LANES = ("stone_lane", "chain_corridor", "furnace_lane")      # kich thuoc theo luoi lan cua game: khong nan khoi, chi gian anh cho khop
NOSIDE = ("paired_balance_platform", "holding_cage")          # anh ben mau thuan voi anh tren / 3-4: giu chieu sau da dung tay
SUB = {"furnace_lane": ("front", "back")}                     # hai o nay trong sheet la anh nhin tu tren: muon anh mat ben
STIFF = ("wall_segment",)              # khoi da khop san: khong keo gian anh, giu duong thang
DROP = {"wall_segment": ("top",), "chain_corridor": ("front", "back")}      # o nay phoi canh manh, khong canh khop duoc
# vung bi xoa trong mot o (toa do trong o): den hanh lang ve khac cho anh truoc; mat rua chi lay tu anh truoc, tranh thanh bon mat
ERASE = {"chain_corridor": (("side", 60, 295, 128, 388),), "furnace_lane": (("back", 16, 224, 46, 270),),
         "fortress_beast": (("side", 58, 252, 108, 294), ("quarter", 116, 270, 170, 315))}
# bo phan khong lay mau tu mot o: anh truoc ve rong roc quay sai huong; trong anh tren / 3-4 bo phan phia tren che len de, in xuong thanh vet nau
MUTE = {n: {"front": ("Pulley",)} for n in ("counterweight_hammer", "holding_cage")}
for _n in ("drawbridge", "counterweight_hammer", "holding_cage", "paired_balance_platform", "stone_launcher", "brake_winch"):
    MUTE.setdefault(_n, {}).update(top=("Base",), quarter=("Base",))
SOLO = ("gate_captain", "chain_warden", "furnace_overseer")    # vu khi ve roi ben canh: chi lay nhan vat, bo khoi tranh
RIGHT = SOLO                           # o RIGHT SIDE nhin tu -X (nhan vat quay mat sang phai tranh); cac sheet v01 nhin tu +X
SEARCH = {"front": ([0], [0, 6, 12]), "side": ([90], [0, 6]), "back": ([180], [0, 6, 12]), "top": ([0], [55, 62, 69, 76, 83, 90]),
          "quarter": ([22, 28, 34, 40, 46, 52], [18, 25, 32, 39, 46])}


def lab(c):
    c = np.where(c > .04045, ((np.maximum(c, 0) + .055) / 1.055) ** 2.4, c / 12.92)
    m = np.array([[.4124, .3576, .1805], [.2126, .7152, .0722], [.0193, .1192, .9505]])
    x = c @ m.T / np.array([.9505, 1, 1.089])
    f = np.where(x > .008856, np.cbrt(np.maximum(x, 1e-9)), 7.787 * x + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


BASE = RGB.copy()
LAB = lab(RGB)


def basis(yaw, pitch):
    a, b = np.radians(yaw), np.radians(pitch)
    d = np.array([np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)])
    r = np.array([np.cos(a), 0, -np.sin(a)])
    return r, np.cross(d, r), d


def raster(p, z, w, h):
    """p (T,3,2) pixel, z (T,3) lon = gan camera. -> tri id, barycentric, depth."""
    lo = np.clip(np.floor(p.min(1)).astype(int), 0, [w - 1, h - 1]); hi = np.clip(np.ceil(p.max(1)).astype(int), 0, [w - 1, h - 1])
    e1, e2 = p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]
    det = e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]
    size = (hi - lo + 1); cnt = size[:, 0] * size[:, 1]; cnt[np.abs(det) < 1e-9] = 0
    ID, D, BA = np.full(w * h, -1), np.full(w * h, -1e9), np.zeros((w * h, 3), np.float32)
    idx = np.nonzero(cnt)[0]
    cs = np.cumsum(cnt[idx]); start = 0
    while start < len(idx):
        base = cs[start - 1] if start else 0
        end = max(start + 1, np.searchsorted(cs, base + 3_000_000))
        t = idx[start:end]; start = end
        rep = np.repeat(np.arange(len(t)), cnt[t]); T = t[rep]
        k = np.arange(len(rep)) - np.repeat(np.concatenate([[0], np.cumsum(cnt[t])[:-1]]), cnt[t])
        x, y = lo[T, 0] + k % size[T, 0], lo[T, 1] + k // size[T, 0]
        qx, qy = x + .5 - p[T, 0, 0], y + .5 - p[T, 0, 1]
        b = (qx * e2[T, 1] - qy * e2[T, 0]) / det[T]; c = (e1[T, 0] * qy - e1[T, 1] * qx) / det[T]
        ok = (b >= -1e-6) & (c >= -1e-6) & (b + c <= 1 + 1e-6)
        T, b, c, pix = T[ok], b[ok], c[ok], (y * w + x)[ok]
        dep = z[T, 0] * (1 - b - c) + z[T, 1] * b + z[T, 2] * c
        o = np.lexsort((dep, pix)); last = np.r_[pix[o][1:] != pix[o][:-1], True] if len(o) else np.zeros(0, bool)
        o = o[last]; q = pix[o]; win = dep[o] > D[q]; o, q = o[win], q[win]
        D[q] = dep[o]; ID[q] = T[o]; BA[q] = np.stack([1 - b[o] - c[o], b[o], c[o]], 1)
    return ID.reshape(h, w), BA.reshape(h, w, 3), D.reshape(h, w)


# ------------------------------------------------------------ doc sheet concept
def panels(path, solo=False):
    im = np.asarray(Image.open(path).convert("RGB"), float) / 255
    out = {}
    for v, (cx, cy, *_ ) in VIEWS.items():
        g = im[440:584].mean(-1)                 # duong ke ngang giua hai hang (moi sheet mot vi tri)
        line = g.mean(1) - (np.roll(g, 4, 0).mean(1) + np.roll(g, -4, 0).mean(1)) / 2
        line[:6] = line[-6:] = 0
        yc = 440 + int(np.argmin(line))
        H0, H1 = (2, yc - 3) if cy == 0 else (yc + 4, 1022)
        g = im[H0:H1].mean(-1)
        cuts = [0]
        for c in (512, 1024):
            a = c - 75; seg = g[:, a:c + 75]
            line = seg.mean(0) - (np.roll(seg, 4, 1).mean(0) + np.roll(seg, -4, 1).mean(0)) / 2
            line[:6] = line[-6:] = 0
            cuts.append(a + int(np.argmin(line)))
        cuts.append(im.shape[1])
        P = im[H0:H1, cuts[cx] + 4:cuts[cx + 1] - 3]
        bg = np.median(np.concatenate([P[:60, :25].reshape(-1, 3), P[:60, -25:].reshape(-1, 3), P[-60:, :25].reshape(-1, 3), P[-60:, -25:].reshape(-1, 3)]), 0)
        k = np.clip((P @ bg) / (bg @ bg), .78, 1.06)[..., None]
        m = np.abs(P - k * bg).max(-1) > .045
        m = nd.binary_opening(nd.binary_closing(m, iterations=1), iterations=1)
        lb, n = nd.label(m)
        ar = nd.sum(m, lb, range(1, n + 1)); big = 1 + int(np.argmax(ar)); box = nd.find_objects(lb)
        keep = [i + 1 for i in range(n) if ar[i] > 500 or (ar[i] > 40 and box[i][0].stop <= box[big - 1][0].stop)]
        # chu nhan duoi panel: thanh phan nho nam thap hon vat
        keep = [i for i in keep if not (box[i - 1][0].start > box[big - 1][0].stop - 4 and ar[i - 1] < 1500)]
        if solo:                                 # vu khi nam han ben phai than nguoi
            keep = [i for i in keep if (box[i - 1][1].start + box[i - 1][1].stop) / 2 < box[big - 1][1].stop]
        m = np.isin(lb, keep)
        fill = nd.binary_fill_holes(m); hole, hn = nd.label(fill & ~m)
        for i in range(1, hn + 1):
            if (hole == i).sum() < 60:
                m |= hole == i
        out[v] = (P, m)
    return out


def bbox(m):
    y, x = np.nonzero(m)
    return x.min(), x.max() + 1, y.min(), y.max() + 1


def samp(im, x, y, order=1):
    if im.ndim == 2:
        return nd.map_coordinates(im, [y, x], order=order, mode="nearest")
    return np.stack([nd.map_coordinates(im[..., i], [y, x], order=order, mode="nearest") for i in range(im.shape[-1])], -1)


def sdf(m):
    return nd.distance_transform_edt(m) - nd.distance_transform_edt(~m)


# ------------------------------------------------------------ camera va dang ky anh
class View:
    def __init__(s, V, tri, yaw, pitch, px):
        s.r, s.u, s.d = basis(yaw, pitch); s.yaw, s.pitch, s.px = yaw, pitch, px
        q = np.stack([V @ s.r, V @ s.u], 1)
        s.c = (q.min(0) + q.max(0)) / 2
        s.tri = tri
        s.update(V)

    def uv(s, P):
        return np.stack([((P @ s.r) - s.c[0]) * s.px + N / 2, N / 2 - ((P @ s.u) - s.c[1]) * s.px], -1)

    def update(s, V):
        s.p = s.uv(V)[s.tri]; s.z = (V @ s.d)[s.tri]

    def small(s, f=4):
        return raster(s.p / f, s.z, N // f, N // f)[0]

    def draw(s):
        s.id, s.ba, s.depth = raster(s.p, s.z, N, N)
        return s.id >= 0


def fit_box(mask, cm, mode="both"):
    """Dua concept vao khung: concept_px = o + k * khung_px."""
    a, b = bbox(mask), bbox(cm)
    kx, ky = (b[1] - b[0]) / (a[1] - a[0]), (b[3] - b[2]) / (a[3] - a[2])
    if mode == "free":
        return np.array([kx, ky]), b[0] - kx * a[0], b[2] - ky * a[2]
    k = ky if mode == "h" else np.sqrt(kx * ky)
    ox = (b[0] + b[1]) / 2 - k * (a[0] + a[1]) / 2
    oy = b[3] - k * a[3] if mode == "h" else (b[2] + b[3]) / 2 - k * (a[2] + a[3]) / 2
    return np.array([k, k]), ox, oy


GY, GX = np.mgrid[0:N, 0:N].astype(float)


def blur(g, s):
    """Gauss gan dung bang 3 lan trung binh hop: thoi gian khong phu thuoc s."""
    if s < 1.6:
        return nd.gaussian_filter(g, s, mode="nearest", truncate=3)
    w = max(3, 2 * int(round(s * .94)) + 1)
    for _ in range(3):
        g = nd.uniform_filter(g, w, mode="nearest")
    return g


def demons(A, C, wt, sig, u=None, levels=((8, 60), (4, 60), (2, 50)), cap=70):
    """Tim u: A(p) ~ C(p + u). sig = do tron cua truong (px khung)."""
    u = np.zeros((N, N, 2)) if u is None else u
    for f, it in levels:
        n = N // f
        a = A.reshape(n, f, n, f, -1).mean((1, 3)).astype(np.float32); c = C.reshape(n, f, n, f, -1).mean((1, 3)).astype(np.float32)
        ay, ax = np.gradient(a, axis=(0, 1)); wt = np.asarray(wt, np.float32)
        w = u.reshape(n, f, n, f, 2).mean((1, 3)) / f
        yy, xx = np.mgrid[0:n, 0:n].astype(float)
        s0 = max(sig / f, 1.0)
        for i in range(it):
            s = s0 * (1 + 1.5 * (1 - i / it))
            cw = samp(c, xx + w[..., 0], yy + w[..., 1])
            gy, gx = np.gradient(cw, axis=(0, 1))
            gx, gy = (gx + ax) / 2, (gy + ay) / 2
            df = (a - cw) * wt
            den = ((gx ** 2 + gy ** 2) * wt).sum(-1) + (df ** 2).sum(-1) * .25 + 1e-4
            fx, fy = (df * gx).sum(-1) / den, (df * gy).sum(-1) / den
            l = np.hypot(fx, fy) + 1e-9; k = np.minimum(1, 2 / l)
            w += np.stack([fx * k, fy * k], -1)
            w = np.stack([blur(w[..., j], s) for j in (0, 1)], -1)
        w = np.clip(w * f, -cap, cap)
        u = np.stack([nd.zoom(w[..., j], f, order=1, mode="nearest", grid_mode=True) for j in (0, 1)], -1)
    return u


WT = np.array([1.6, .35, 1.0, 1.0])


def feats(mask, img, bl=1.6):
    """Kenh so khop: khoang cach bien, sang, a, b."""
    L = lab(img); L[~mask] = 0
    s = np.clip(sdf(mask) / 24, -1, 1)
    F = np.dstack([s, L[..., 0] / 60, L[..., 1] / 35, L[..., 2] / 35])
    F[..., 1:] = nd.gaussian_filter(F[..., 1:], (bl, bl, 0))
    return F


class Paint:
    def __init__(s, stage, name):
        d = np.load(os.path.join(stage, name + ".npz")); s.d = d; s.name, s.stage = name, stage
        RGB[:] = BASE
        for i, c in PAL.get(name, {}).items():
            RGB[i] = np.array(c) / 255
        LAB[:] = lab(RGB)
        s.meta = json.loads(str(d["meta"]))
        s.V, s.tri = d["v"].copy(), d["tri"]; s.lien = "--keep" in sys.argv
        s.sheet = panels(glob.glob(os.path.join(ROOT, "concepts", "v0*", "models", "*", name + "_turnaround.png"))[0], name in SOLO)
        s.side = -90 if name in RIGHT else 90
        for v in FLIP.get(name, ()):
            s.sheet[v] = tuple(x[:, ::-1] for x in s.sheet[v])
        for v in SUB.get(name, ()):
            s.sheet[v] = s.sheet["side"]
        s.blur = {k: nd.gaussian_filter(P, (1.6, 1.6, 0)) for k, (P, _) in s.sheet.items()}
        s.face = RGB[d["mat"]] * np.clip(d["col"] / np.maximum(d["col"].max(1, keepdims=True), 1e-6), 0, 1) ** .5
        s.px = FILL / (s.V.max(0) - s.V.min(0)).max()
        s.log = {}

    def yaw(s, name):
        return s.side if name == "side" else VIEWS[name][2]

    def mine(s, v):
        m = v.draw(); img = np.ones((N, N, 3)); img[m] = s.face[v.id[m]]
        return m, img

    def target(s, name, m, mode="both", f=1):
        P, cm = s.sheet[name]; k, ox, oy = fit_box(m, cm, "free" if s.name in LANES else mode)
        x, y = ox + k[0] * GX[:N // f, :N // f], oy + k[1] * GY[:N // f, :N // f]
        if f > 1:
            P = s.blur[name]
        inside = (x >= 0) & (y >= 0) & (x < cm.shape[1] - 1) & (y < cm.shape[0] - 1)
        t = (samp(cm.astype(float), x, y) > .5) & inside
        return t, samp(P, x, y), (k, ox, oy)

    def camera(s, name):
        best = None
        ys, ps = SEARCH[name]
        if name == "side":
            ys = [s.side]
        if s.name in LANES:
            ys, ps = (range(34, 71, 6) if name == "quarter" else ys), (ps if name in ("top", "quarter") else [0])
        elif name == "top" and not s.meta["bones"]:      # bay: anh tren nhin thang xuong
            ps = [83, 90]
        for a in ys:
            for b in ps:
                v = View(s.V, s.tri, a, b, s.px); i = v.small(); m = i >= 0
                img = np.ones((*m.shape, 3)); img[m] = s.face[i[m]]
                t, ti, _ = s.target(name, m, f=4)
                both = m & t
                sc = both.sum() / (m | t).sum() - .004 * np.abs(nd.gaussian_filter(lab(img) - lab(ti), (1, 1, 0))[both]).mean()
                if best is None or sc > best[0]:
                    best = (sc, a, b)
        s.log[name] = best
        return best[1], best[2]

    def iou(s, name, a, b):
        v = View(s.V, s.tri, a, b, s.px); m = v.draw(); t, _, _ = s.target(name, m, "h")
        return (m & t).sum() / (m | t).sum()

    # --- nan khoi
    def field(s, name, sig, sym):
        v = View(s.V, s.tri, s.yaw(name), 0, s.px); m, img = s.mine(v)
        t, ti, _ = s.target(name, m, "h")
        u = demons(feats(m, img), feats(t, ti), WT, sig, None, ((8, 50), (4, 50)))
        if sym:                                  # doi xung qua truc giua than
            cx = v.uv(np.zeros((1, 3)))[0, 0]
            fl = lambda g: samp(g, 2 * cx - GX, GY)
            u = np.stack([(u[..., 0] - fl(u[..., 0])) / 2, (u[..., 1] + fl(u[..., 1])) / 2], -1)
        return v, u

    def push(s, views, axes, sig):
        """Mot luot nan theo cac anh `views`; axes = truc nao duoc doi ('xy' tu truoc/sau, 'z' tu ben)."""
        tp = s.prim[s.tri[:, 0]]; n = s.prim.max() + 1
        F, acc = [], [[] for _ in range(n)]
        for name in views:
            v, u = s.field(name, sig, name != "side"); F.append((v, u))
            for mir in ((0, 1) if name == "side" else (0,)):
                w = v
                if mir:
                    w = View(s.V * [-1, 1, 1], s.tri, s.side, 0, s.px); w.draw()
                m = w.id >= 0
                ids = tp[w.id[m]]; P = np.einsum("nk,nkj->nj", w.ba[m].astype(float), s.V[s.tri[w.id[m]]])
                d = u[m] / v.px; D = d[:, :1] * v.r - d[:, 1:] * v.u
                o = np.argsort(ids, kind="stable"); cut = np.searchsorted(ids[o], np.arange(n + 1))
                for k in np.unique(ids):
                    j = o[cut[k]:cut[k + 1]]; acc[k].append((P[j], D[j]))

        def smooth(P):
            """Truong muot tai diem bat ky: tron anh truoc/sau theo do sau."""
            out = []
            for v, u in F:
                q = v.uv(P); d = np.stack([samp(u[..., i], q[:, 0], q[:, 1]) for i in (0, 1)], -1) / v.px
                out.append(d[:, :1] * v.r - d[:, 1:] * v.u)
            if len(out) == 1:
                return out[0]
            z = P[:, 2]; t = np.clip(z / (.18 * np.ptp(s.V[:, 2]) + 1e-6) * .5 + .5, 0, 1)[:, None]
            return out[0] * t + out[1] * (1 - t)
        mask = np.array([c in axes for c in "xyz"], float)
        use = [0, 1] if "x" in axes else [2, 1]
        new = s.V + smooth(s.V) * mask
        for k in range(n):
            i = s.prim == k
            if not i.any() or s.soft[k]:
                continue
            P = s.V[i]; c = (P.min(0) + P.max(0)) / 2; h = np.maximum(np.ptp(P, 0) / 2, .02)
            got = acc[k]
            if got:
                Q = np.concatenate([g[0] for g in got]); D = np.concatenate([g[1] for g in got])
                N0 = len(Q)
                X = np.stack([np.ones(N0), (Q[:, use[0]] - c[use[0]]) / h[use[0]], (Q[:, use[1]] - c[use[1]]) / h[use[1]]], 1)
                D = D * mask
                lam = np.diag([1e-6, 40 + .06 * N0, 40 + .06 * N0])
                if s.rigid[k]:
                    lam = np.diag([1e-6, 1e9, 1e9])
                B = np.linalg.solve(X.T @ X + lam, X.T @ D)
            else:
                B = np.zeros((3, 3)); B[0] = (smooth(c[None]) * mask)[0]
            Y = np.stack([np.ones(len(P)), (P[:, use[0]] - c[use[0]]) / h[use[0]], (P[:, use[1]] - c[use[1]]) / h[use[1]]], 1)
            new[i] = P + (Y @ B) * mask
        old = s.piv.copy(); s.piv = old + smooth(old) * mask
        for i, k in s.spin.items():
            s.piv[i] = old[i] + new[s.prim == k].mean(0) - s.V[s.prim == k].mean(0)
        if len(s.bn):
            s.bn += smooth(s.bn) * mask
        s.V = new

    def fit(s, sig=16, rounds=3):
        s.log["iou0"] = {n: round(s.iou(n, s.yaw(n), 0), 3) for n in ("front", "side", "back")}
        cnt = np.cumsum([0, *s.d["counts"]]); parts = s.meta["parts"]
        s.piv = np.array([s.meta["pivots"][n] for n in parts], float)
        bk = list(s.meta["bones"]); s.bn = np.array([s.meta["bones"][k] for k in bk], float).reshape(-1, 3)
        s.prim = s.d["pid"].copy(); n = s.prim.max() + 1; rig = bool(bk)
        s.soft = np.zeros(n, bool); s.rigid = np.zeros(n, bool); s.spin = {}
        for k in range(n):
            sm = s.d["sm"][s.prim == k]
            if len(sm):
                s.soft[k] = rig and sm.max() >= 40; s.rigid[k] = not rig and sm.max() >= 80
        for i, pn in enumerate(parts):           # bo phan quay phai giu tron: ca bo phan chi tinh tien
            if any(t in pn for t in ("Pulley", "Gear", "Drum", "Winch", "Boulder", "Wheel", "Reel")) and not rig:
                k = s.prim[cnt[i]]; s.prim[cnt[i]:cnt[i + 1]] = k; s.rigid[k] = True; s.spin[i] = k
        for r in range(0 if s.name in LANES else rounds):
            g = sig * (2.2, 1.4, 1, 1)[r]
            ex = np.ptp(s.V, 0); deep = rig and ex[2] > 1.1 * ex[0]     # thu dai: anh truoc co phoi canh, chieu cao lay tu anh ben
            s.push(("front", "back"), "x" if deep else "xy", g); None if s.name in NOSIDE else s.push(("side",), "yz" if deep else "z", g)
        s.V[:, 1] -= s.V[:, 1].min() if s.d["v"][:, 1].min() < .05 else 0
        s.pivots = {n: tuple(s.piv[i]) for i, n in enumerate(parts)}
        s.bones = {k: (tuple(s.bn[2 * i]), tuple(s.bn[2 * i + 1])) for i, k in enumerate(bk)}
        s.log["iou1"] = {n: round(s.iou(n, s.yaw(n), 0), 3) for n in ("front", "side", "back")}

    def overlay(s, V=None, tag="_fit"):
        """Khoi (mau phang) canh concept, vien khoi mau xanh ve de len concept: de sua khoi bang tay."""
        V = s.V if V is None else V; cols = []
        for name in ("front", "side", "back", "quarter"):
            a, b = (s.yaw(name), 0) if name != "quarter" else (28, 22)
            v = View(V, s.tri, a, b, s.px); m, img = s.mine(v); t, ti, _ = s.target(name, m, "h" if name != "quarter" else "both")
            gn = np.cross(V[s.tri][:, 1] - V[s.tri][:, 0], V[s.tri][:, 2] - V[s.tri][:, 0]); gn /= np.linalg.norm(gn, axis=1, keepdims=True) + 1e-9
            img[m] *= (.55 + .45 * np.clip(gn[v.id[m]] @ np.array([.4, .75, .5]), 0, 1))[:, None]
            e = np.zeros((N, N), bool); q = np.where(m, s.d["mat"][v.id] + 1, 0); e[1:, :] |= q[1:] != q[:-1]; e[:, 1:] |= q[:, 1:] != q[:, :-1]
            ov = ti.copy(); ov[e] = [0, 1, 0]; ov[m ^ nd.binary_erosion(m)] = [0, .3, 1]
            cols.append(np.vstack([ov, img])[:, 30:-30])
        Image.fromarray((np.clip(np.hstack(cols), 0, 1) * 255).astype(np.uint8)).save(os.path.join(s.stage, s.name + tag + ".jpg"), quality=90)

    # --- son
    def bake(s):
        d = s.d; uv = d["uv"]; p = np.stack([uv[..., 0], 1 - uv[..., 1]], -1) * TEX
        ID, BA, _ = raster(p.astype(float), np.zeros((len(p), 3)), TEX, TEX)
        yy, xx = np.nonzero(ID >= 0); f = ID[yy, xx]; b = BA[yy, xx].astype(float)
        T3 = s.V[s.tri]; P = np.einsum("nk,nkj->nj", b, T3[f])
        gn = np.cross(T3[:, 1] - T3[:, 0], T3[:, 2] - T3[:, 0]); gn /= np.linalg.norm(gn, axis=1, keepdims=True) + 1e-12
        sn = np.einsum("nk,nkj->nj", b, d["no"][f]); NN = gn[f] + sn; NN /= np.linalg.norm(NN, axis=1, keepdims=True) + 1e-9
        free = d["fr"][s.tri[f, 0]] > 0; mat = d["mat"][f]; use = np.unique(d["mat"]); slot = np.zeros(16, int); slot[use] = np.arange(len(use))
        acc, W = np.zeros((len(f), 3)), np.zeros(len(f))
        eps = .014 * (s.V.max(0) - s.V.min(0)).max()
        pn = np.repeat(np.arange(len(s.meta["parts"])), d["counts"])[s.tri[f, 0]]
        for name, pri in (("front", 1.25), ("side", 1.0), ("back", 1.15), ("top", .65), ("quarter", .75)):
            if name in DROP.get(s.name, ()):
                s.camera(name); s.log[name] = (0, s.yaw(name), 0); continue
            if name in ("top", "quarter") and not s.meta["bones"] and s.name not in LANES:
                pri = .33                         # hai anh nay chi lap mat ma truoc / ben / sau khong thay
            if name in ("top", "quarter") and s.meta["bones"] and np.ptp(s.V[:, 2]) > 1.1 * np.ptp(s.V[:, 0]):
                pri *= .55                        # thu dai: 3-4 va tren co phoi canh manh
            mute = np.isin(pn, [i for i, q in enumerate(s.meta["parts"]) if any(x in q for x in MUTE.get(s.name, {}).get(name, ()))])
            true = s.lien and name in ("front", "side", "back")      # khoi lien da khop dung ba goc nay: chieu thang, khong keo gian anh
            a, bb = (s.yaw(name), 0) if true else s.camera(name)
            if true:
                s.log[name] = (0, a, bb)
            v = View(s.V, s.tri, a, bb, s.px); m, img = s.mine(v)
            t, ti, (k, ox, oy) = s.target(name, m, "h" if true else "both")
            if true:                             # chi sua lech vien vai pixel
                one = lambda q: np.dstack([np.clip(sdf(q) / 12, -1, 1)] * 2)
                u = demons(one(m), one(t), 1.0, 7, None, ((4, 40), (2, 30)), 10) if name != "side" else demons(feats(m, img), feats(t, ti), WT, 7, None, ((8, 40), (4, 40), (2, 30)), 30)
            else:
                u = demons(feats(m, img), feats(t, ti), WT, 10, None, ((8, 50), (4, 50)))
                u = demons(feats(m, img, .9), feats(t, ti, .9), WT, 5, u, ((2, 40),))
            u = u * (0 if s.name in STIFF else 1)
            tw = samp(t.astype(float), GX + u[..., 0], GY + u[..., 1]) > .5
            s.log[name] = (*[round(float(x), 3) for x in s.log[name]], round((m & tw).sum() / (m | tw).sum(), 3))
            src, cm = s.sheet[name]; inner = nd.distance_transform_edt(cm)
            for q, x0, y0, x1, y1 in ERASE.get(s.name, ()):
                if q == name:
                    inner[y0:y1, x0:x1] = 0
            dep = v.depth.copy()
            flips = [(1, 1, 1), (-1, 1, 1)]           # anh doi xung trai-phai; bay / moi truong them truoc-sau cho mat khong anh nao thay
            if not s.meta["bones"] and name in ("back", "side", "quarter"):
                flips += [(1, 1, -1), (-1, 1, -1)]
            for fl in flips:
                mir = fl != (1, 1, 1)
                if fl[2] < 0:
                    pr = pri * .10
                elif mir and name in ("front", "back", "top"):
                    pr = pri * .12                # chi de lap cho bi che
                else:
                    pr = pri * (.8 if mir else 1)
                Q, M = P * fl, NN * fl
                q = v.uv(Q) ; ix = np.clip(q.astype(int), 0, N - 1)
                far = nd.maximum_filter(dep, 4 if s.lien else 9)      # bo diem sat mep vat dung truoc: de lem mau
                vis = np.clip(1.5 - (far[ix[:, 1], ix[:, 0]] - Q @ v.d) / eps, 0, 1)
                q = q - .5
                du = samp(u, q[:, 0], q[:, 1]); cx, cy = ox + k[0] * (q[:, 0] + du[:, 0]), oy + k[1] * (q[:, 1] + du[:, 1])
                c = np.clip(samp(src, cx, cy, 3), 0, 1)
                L = lab(c); e = np.linalg.norm((L[:, None] - LAB[None, use]) * [.45, 1, 1], axis=2)     # xa/gan tung vat lieu co trong model
                own = e[np.arange(len(L)), slot[mat]]
                gate = np.clip((46 - own) / 14, 0, 1) * np.clip((np.where(use[e.argmin(1)] == 10, 9, 4 if name in ("top", "quarter") and not s.meta["bones"] else 24) - (own - e.min(1))) / 7, 0, 1)      # da nguoi khong duoc lem sang vai
                # be mat nhin thang vao tranh: tin tranh, ke ca khi vien vat lieu cua khoi lech vai pixel (tranh vien rang cua)
                deepin = np.clip(samp(inner, cx, cy) / 5 - .4, 0, 1); near = np.isin(mat, [5, 6, 10]) | np.isin(use[e.argmin(1)], [5, 6, 10])
                strict = gate.copy()
                gate = np.maximum(gate, np.where(near | (name in ("top", "quarter")) | (fl[2] < 0), 0, SOFT * deepin * np.clip(M @ v.d * 2.5 - 1, 0, 1)))
                gate = np.where(free, 1.0, gate)
                if name != "front":              # mat nguoi: anh truoc quyet dinh, tranh mat mui bi in hai lan
                    gate = np.where(free, gate * (1 - .93 * np.clip(NN[:, 2] * 2.2 - .35, 0, 1)), gate)
                if s.lien:                       # khoi lien da khop tung net: tin thang vao tranh; chi anh doi xung / 3-4 / tren moi phai hop vat lieu
                    if not mir and name in ("front", "back"):      # sat mep vat dung truoc hoac vien tranh thi moi xet vat lieu
                        step = nd.maximum_filter(dep, 11)[ix[:, 1], ix[:, 0]] - Q @ v.d > 2.2 * eps
                        gate = np.where(step | (samp(inner, cx, cy) < 3.5), np.maximum(strict, .02), 1.0)
                    elif name == "side":
                        gate = strict
                    elif name in ("top", "quarter"):      # chi lap cho ba goc chinh khong thay
                        gate = gate * .12
                    if name != "front":          # mat: anh truoc quyet dinh
                        gate = np.where(d["pid"][s.tri[f, 0]] == 1, gate * (1 - .97 * np.clip(NN[:, 2] * 2.4 - .6, 0, 1)), gate)
                w = np.clip(M @ v.d, 0, 1) ** (1.3 if s.lien else 3) * vis * gate * np.clip(samp(inner, cx, cy) - (1.2 if s.lien else .6), 0, 1) * pr * ~mute
                w = w ** 3
                acc += c * w[:, None]; W += w
        col = acc / np.maximum(W, 1e-9)[:, None]
        lim = 1e-6 if s.lien else 1e-5 if s.name in DROP else .002       # thieu anh truoc / sau: chap nhan mat nhin xien tu anh 3-4
        conf = np.clip(W / lim, 0, 1); good = W > lim
        s.log["phu"] = round(float(good.mean()), 3)
        # cho khong anh nao thay: lay mau tu vung cung vat lieu, cung huong gan nhat
        base = np.empty_like(col)
        for t in np.unique(mat):
            i = mat == t; g = i & good; g = np.nonzero(g)[0]
            if len(g) < 30:
                base[i] = RGB[t] * .85; continue
            g = g[::max(1, len(g) // 40000)]
            H = (s.V.max(0) - s.V.min(0)).max()
            kd = cKDTree(np.hstack([P[g] / H, NN[g] * .10])); j = np.nonzero(i & (conf < 1))[0]
            if len(j):
                dd, kk = kd.query(np.hstack([P[j] / H, NN[j] * .10]), k=8)
                ww = 1 / (dd + .01); base[j] = (col[g][kk] * ww[..., None]).sum(1) / ww.sum(1)[:, None] * .94
        q = conf < 1; col[q] = col[q] * conf[q, None] + base[q] * (1 - conf[q, None])
        im = np.zeros((TEX, TEX, 4)); im[yy, xx, :3] = col; im[yy, xx, 3] = np.isin(mat, [5, 6])
        ix = nd.distance_transform_edt(ID < 0, return_distances=False, return_indices=True)
        im = im[ix[0], ix[1]]
        rgb = im[..., :3]; bl = nd.gaussian_filter(rgb, (1.1, 1.1, 0)); im[..., :3] = np.clip(rgb + .35 * (rgb - bl), 0, 1)
        Image.fromarray((im * 255 + .5).astype(np.uint8), "RGBA").save(os.path.join(s.stage, s.name + ".png"))
        s.im = im

    def save(s):
        np.savez(os.path.join(s.stage, s.name + "_fit.npz"), v=s.V, meta=json.dumps(dict(pivots=s.pivots, bones=s.bones)))

    def preview(s):
        """Hang tren concept, hang duoi model da son (khong den)."""
        rows = []
        for name in VIEWS:
            a, b = s.log[name][1:3]; v = View(s.V, s.tri, a, b, s.px); m = v.draw(); t, ti, _ = s.target(name, m, "h" if s.lien and b == 0 else "both")
            q = np.einsum("nk,nkj->nj", v.ba[m].astype(float), s.d["uv"][v.id[m]])
            img = np.full((N, N, 3), .80); img[m] = samp(s.im[..., :3], q[:, 0] * TEX - .5, (1 - q[:, 1]) * TEX - .5)
            rows.append(np.vstack([np.where((GX >= 0)[..., None], ti, 1), img])[:, 40:-40])
        Image.fromarray((np.clip(np.hstack(rows), 0, 1) * 255).astype(np.uint8)).save(os.path.join(s.stage, s.name + "_cmp.jpg"), quality=92)


if __name__ == "__main__":
    st, names = sys.argv[1], [a for a in sys.argv[2:] if not a.startswith("--")]
    for n in names:
        p = Paint(st, n)
        if "--raw" in sys.argv:                  # chi xem khoi chua nan de len concept
            p.overlay(tag="_raw"); continue
        if "--keep" in sys.argv:                 # khoi da duoc sculpt.py keo khop: chi son
            p.pivots, p.bones = {k: tuple(v) for k, v in p.meta["pivots"].items()}, p.meta["bones"]
        else:
            p.fit(*((24, 1) if "--soft" in sys.argv else ())); p.save(); p.overlay()
        if "--fit" not in sys.argv:
            p.bake(); p.save(); p.preview()
        print("PAINT", n, json.dumps(p.log, default=float), flush=True)
