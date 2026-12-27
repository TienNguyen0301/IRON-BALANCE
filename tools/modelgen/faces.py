"""Buoc 2b (Python he thong): ve net mat, long may, mieng va hoa van tren ao thanh anh vector sac net, dat dung cho theo khoi da nan.
Hinh ve theo hinh mau nhung la net moi, khong cat dan tu anh concept.

python tools/modelgen/faces.py THU_MUC_STAGE ten ...     ra <ten>_art.json + <ten>_art_*.png cho forge.py
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

S = 1024                                  # canh anh; ve o co gap doi roi thu nho cho muot
K = 2
INK = (52, 28, 24)
# kieu mat: mau trong, co mat (ngang, cao), long may (day, xeo, mau), mieng
FACES = {
    "an": dict(iris=(112, 60, 32), eye=(.88, .90), brow=(1.14, .22, (62, 38, 32)), mouth="smile", girl=False, blush=.35),
    "an_dongson": dict(iris=(112, 60, 32), eye=(.88, .88), brow=(1.14, .30, (62, 38, 32)), mouth="smile", girl=False, blush=.35),
    "linh": dict(iris=(118, 66, 36), eye=(.94, .93), brow=(.80, .16, (70, 44, 36)), mouth="soft", girl=True, blush=.55, freckles=True),
    "linh_aodai": dict(iris=(118, 70, 38), eye=(.95, .95), brow=(.74, .06, (72, 46, 38)), mouth="soft", girl=True, blush=.60),
    "loi": dict(iris=(46, 118, 214), eye=(.92, .86), brow=(1.1, .62, (56, 42, 44)), mouth="grin", girl=False, blush=.30),
    "da": dict(iris=(140, 84, 200), eye=(.94, .92), brow=(.68, .20, (46, 38, 50)), mouth="small", girl=True, blush=.42),
    "thiet": dict(iris=(96, 58, 40), eye=(.84, .84), brow=None, mouth="wide", girl=False, blush=.50),
}


def smooth(P, closed=False, n=14):
    P = np.array(P, float); k = len(P); out = []
    for i in range(k if closed else k - 1):
        g = lambda j: P[j % k] if closed else P[min(max(j, 0), k - 1)]
        a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2)
        for t in np.arange(n) / n:
            out.append((2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) / 2)
    if not closed:
        out.append(P[-1])
    return np.array(out)


class Art:
    """Khung ve: toa do don vi tuy y, goc o giua anh, truc y huong len."""
    def __init__(s, span):
        s.k = S * K / span; s.im = Image.new("RGBA", (S * K, S * K), (0, 0, 0, 0))

    def px(s, P):
        P = np.atleast_2d(np.array(P, float)); return [(S * K / 2 + x * s.k, S * K / 2 - y * s.k) for x, y in P]

    def lay(s, draw, col, a=1.0, blur=0.0, clip=None):
        m = Image.new("L", s.im.size, 0); draw(ImageDraw.Draw(m))
        if blur:
            m = m.filter(ImageFilter.GaussianBlur(blur * s.k))
        if clip is not None:
            m = ImageChops.multiply(m, clip)
        if a < 1:
            m = m.point(lambda v: int(v * a))
        top = Image.new("RGBA", s.im.size, (*[int(c) for c in col], 0)); top.putalpha(m); s.im = Image.alpha_composite(s.im, top)

    def poly(s, P, col, a=1.0, blur=0.0, clip=None, closed=True, sm=True):
        Q = s.px(smooth(P, closed) if sm else P); s.lay(lambda d: d.polygon(Q, fill=255), col, a, blur, clip)

    def mask(s, P):
        m = Image.new("L", s.im.size, 0); ImageDraw.Draw(m).polygon(s.px(smooth(P, True)), fill=255); return m

    def dot(s, c, r, col, a=1.0, blur=0.0, clip=None):
        r = r if isinstance(r, tuple) else (r, r); (x, y), = s.px([c])
        s.lay(lambda d: d.ellipse((x - r[0] * s.k, y - r[1] * s.k, x + r[0] * s.k, y + r[1] * s.k), fill=255), col, a, blur, clip)

    def line(s, P, w, col, a=1.0, blur=0.0, clip=None, sm=True, n=14):
        """Net co do day thay doi: w = so hoac danh sach rai deu."""
        Q = smooth(P, n=n) if sm else np.array(P, float); W = np.interp(np.linspace(0, 1, len(Q)), np.linspace(0, 1, len(w)), w) if isinstance(w, (list, tuple)) else np.full(len(Q), w)
        T = np.gradient(Q, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9; N = np.stack([-T[:, 1], T[:, 0]], 1) * W[:, None] / 2
        A = s.px(np.concatenate([Q + N, (Q - N)[::-1]])); E = [(s.px([Q[i]])[0], W[i] / 2 * s.k) for i in (0, -1)]

        def go(d):
            d.polygon(A, fill=255)
            for (x, y), q in E:
                d.ellipse((x - q, y - q, x + q, y + q), fill=255)
        s.lay(go, col, a, blur, clip)

    def out(s, bleed=(0, 0, 0)):
        im = s.im.resize((S, S), Image.LANCZOS); a = np.asarray(im).copy()
        solid = a[..., 3] > 8                           # to mau ra ngoai vien de khong co vien den
        if solid.any():
            from scipy import ndimage as nd
            ix = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True); a[..., :3] = a[ix[0], ix[1], :3]
        return Image.fromarray(a)


def draw_face(o, skin):
    """Don vi e; goc = giua hai mat."""
    a = Art(6.4); girl = o["girl"]; ew, eh = o["eye"]; sk = np.array(skin, float); dark = sk * (.72, .52, .46)
    for s in (1, -1):
        a.dot((s * 1.45, -1.0), (.52, .36), sk * (1.02, .62, .56), o["blush"], .20)
        a.dot((s * 1.0, .16), (.86 * ew, .62 * eh), dark, .22, .16)
        if o["brow"]:
            a.dot((s * .95, .55), (.70, .20), dark, .25, .12)
        m = lambda P: [(s * (1.0 + (x - 1.0) * ew), y * eh) for x, y in P]
        up = [(.34, -.10), (.50, .22), (.82, .47), (1.18, .48), (1.50, .28), (1.70, -.02)]; lo = [(1.52, -.32), (1.20, -.48), (.80, -.47), (.50, -.32)]
        if girl:
            up = [(.36, -.12), (.50, .24), (.80, .50), (1.18, .52), (1.52, .33), (1.74, .10)]
        white = m(up + lo); clip = a.mask(white)
        a.poly(white, (250, 244, 238)); a.line(m([(x, y - .02) for x, y in up]), .30 * eh, (150, 128, 134), .55, .05, clip)
        r = .43 * eh; c = (s * (1.0 + .02) + (0 if True else 0), .01 * eh); ir = np.array(o["iris"], float)
        a.dot(c, r, ir * .42, 1, 0, clip); a.dot(c, r * .90, ir * .85, 1, .01, clip); a.dot((c[0], c[1] - r * .34), (r * .68, r * .50), np.minimum(ir * 1.55 + 24, 255), .85, .05, clip)
        a.dot((c[0], c[1] + r * .52), (r * .9, r * .5), ir * .30, .65, .06, clip); a.dot(c, r * .47, (22, 13, 14), 1, 0, clip)
        a.dot((c[0] - r * .34, c[1] + r * .40), r * .27, (255, 255, 255), 1, 0, clip); a.dot((c[0] + r * .36, c[1] - r * .42), r * .13, (255, 255, 255), .85, 0, clip)
        lid = m([(x, y + .015) for x, y in up])
        if girl:
            a.line(lid, [.07, .13, .17, .19, .17, .10], INK); a.line(m([(1.46, .34), (1.72, .20), (1.98, .34)]), [.15, .12, .01], INK); a.line(m([(1.30, .46), (1.62, .46), (1.84, .60)]), [.10, .08, .01], INK)
        else:
            a.line(lid, [.05, .11, .15, .15, .12, .06], INK)
        a.line(m([(1.62, -.16), (1.40, -.42), (1.05, -.51), (.70, -.46)]), [.02, .055, .05, .01], dark * .75, .75)
        a.line(m([(.42, .38), (.80, .70), (1.22, .72), (1.62, .50)]), [.01, .05, .05, .01], dark * .8, .55)
        if o["brow"]:
            t, sl, col = o["brow"]; y0 = .86 if girl else .82
            b = lambda P: [(s * x, y0 + y * t - sl * (1.0 - x) * .75) for x, y in P]
            shape = b([(.30, -.20), (.34, .18), (.70, .30), (1.25, .34), (1.72, .16), (1.98, -.16), (1.55, .0), (1.10, -.04), (.66, -.12)])
            a.poly(shape, col); q = a.mask(shape)
            for i in range(9):                           # soi long may
                x = .42 + i * .16; a.line(b([(x, -.16), (x + .16, .30)]), [.045, .01], np.array(col) * 1.55, .45, 0, q)
    if o["mouth"]:
        y = -1.72 if not girl else -1.70; red = sk * (.56, .30, .27)
        if o["mouth"] == "smile":
            a.dot((0, y - .30), (.42, .10), dark, .30, .07); a.line([(-1.0, y + .20), (-.55, y - .02), (0, y - .08), (.55, y - .02), (1.0, y + .20)], [.03, .085, .10, .085, .03], red * .8)
            for s in (1, -1):
                a.line([(s * .97, y + .30), (s * 1.09, y + .20), (s * 1.05, y + .08)], [.01, .05, .01], red, .75)
        elif o["mouth"] == "wide":                           # cuoi sau hang ria
            a.poly([(-1.25, y + .08), (-.6, y - .10), (0, y - .15), (.6, y - .10), (1.25, y + .08), (.7, y - .34), (0, y - .44), (-.7, y - .34)], sk * (.94, .74, .68)); a.line([(-1.35, y + .16), (-.7, y - .06), (0, y - .12), (.7, y - .06), (1.35, y + .16)], [.03, .10, .12, .10, .03], red * .72)
        elif o["mouth"] == "grin":
            P = [(-.98, y + .30), (-.50, y + .10), (0, y + .05), (.50, y + .12), (1.02, y + .38), (.80, y - .10), (.40, y - .34), (-.05, y - .38), (-.52, y - .26), (-.84, y + .02)]
            a.poly(P, (74, 26, 28)); q = a.mask([(x * .95, y + .02 + (v - y - .02) * .88) for x, v in P]); a.poly([(-1.2, y + .6), (1.2, y + .7), (1.2, y - .5), (-1.2, y - .5)], (252, 248, 244), 1, 0, q, sm=False)
            for x in (-.60, -.36, -.12, .12, .36, .60):
                a.line([(x, y + .4), (x * .96, y - .5)], .022, (196, 178, 176), .8, 0, q)
            a.line([(-1.04, y + .34), (-.50, y + .10), (0, y + .05), (.50, y + .12), (1.08, y + .42)], [.03, .08, .08, .08, .03], red * .62); a.line([(-.4, y - .52), (0, y - .58), (.36, y - .52)], [.01, .06, .01], dark, .6, .02)
        else:
            w = .60 if o["mouth"] == "soft" else .44; lip = sk * (.90, .52, .50); lf = .12 if o["mouth"] == "soft" else .05
            a.poly([(-w, y + lf), (-w * .45, y + .10), (-.08, y + .13), (0, y + .10), (.08, y + .13), (w * .45, y + .10), (w, y + lf), (w * .4, y - .02), (0, y - .04), (-w * .4, y - .02)], lip * .92, .95)
            a.poly([(-w * .82, y + .03), (0, y - .03), (w * .82, y + .03), (w * .45, y - .17), (0, y - .22), (-w * .45, y - .17)], lip, .95); a.dot((0, y - .12), (w * .30, .035), (255, 226, 216), .55, .03)
            a.line([(-w * 1.05, y + lf + .03), (-w * .5, y), (0, y - .02), (w * .5, y), (w * 1.05, y + lf + .03)], [.02, .055, .06, .055, .02], red * .72); a.dot((0, y - .34), (w * .5, .06), dark, .30, .05)
    n = -.98 if not girl else -.92
    a.dot((0, n - .26), (.30 if not girl else .20, .07), dark, .45, .05)
    for s in (1, -1):
        a.dot((s * (.17 if not girl else .10), n - .17), (.075, .04), dark * .55, .8, .015)
    if o.get("freckles"):
        for x, y in ((1.25, -.78), (1.48, -.70), (1.40, -.94), (1.66, -.84), (1.10, -.96)):
            for s in (1, -1):
                a.dot((s * x, y), .035, sk * (.72, .48, .38), .7, .008)
    return a.out()


# ------------------------------------------------------------ hoa van (don vi: khung -1..1)
def lotus(a, c, k, col, line=.035, fill=None):
    x0, y0 = c; q = lambda P: [(x0 + x * k, y0 + y * k) for x, y in P]
    for sx, tilt, L, W in ((0, 0, 1.0, .30), (1, 28, .92, .28), (-1, 28, .92, .28), (1, 56, .86, .24), (-1, 56, .86, .24), (1, 82, .74, .17), (-1, 82, .74, .17))[::-1]:
        t = math.radians(tilt) * (sx or 1); r = lambda u, v: (u * math.cos(t) + v * math.sin(t), -u * math.sin(t) + v * math.cos(t))
        P = q([r(*p) for p in ((0, 0), (W, L * .42), (W * .62, L * .78), (0, L), (-W * .62, L * .78), (-W, L * .42))])
        if fill:
            a.poly(P, fill)
        a.line(P + [P[0]], line * k, col)
    a.line(q([(-.62, -.10), (0, -.22), (.62, -.10)]), [.01, line * k * 1.6, .01], col)


def curl(a, P, w, col):
    a.line(P, [w * .35, w, w, w * .7, w * .3], col)


def spiral(c, r, turns, a0, n=60, d=1, inner=.12):
    t = np.linspace(0, 1, n); q = a0 + d * t * turns * 2 * np.pi; R = r * (1 - t * (1 - inner))
    return [(c[0] + x * math.cos(y), c[1] + x * math.sin(y)) for x, y in zip(R, q)]


def art(name):
    a = Art(2.0)
    if name == "moon":                                   # trang khuyet va may tren vat ao Da
        col = (206, 184, 232); t = np.linspace(-2.0, 2.3, 40); o = [(.18 + .50 * math.cos(q + 2.6), .34 + .50 * math.sin(q + 2.6)) for q in t]; i = [(.36 + .40 * math.cos(q + 2.6), .44 + .40 * math.sin(q + 2.6)) for q in t[::-1]]
        a.poly(o + i, col, sm=False); a.line(spiral((-.34, -.36), .24, 1.35, -.6), [.09, .07, .05], col, sm=False); a.line(spiral((.02, -.44), .17, 1.1, .2), [.07, .05, .04], col, sm=False)
        a.line([(-.86, -.50), (-.58, -.62), (-.24, -.66), (.12, -.62), (.40, -.50), (.62, -.56), (.86, -.42)], [.01, .07, .08, .08, .07, .05, .01], col); a.line([(-.80, -.30), (-.62, -.22), (-.55, -.36)], [.01, .05, .02], col)
    elif name == "swirl":                                # xoay gio tren trong cua Loi
        c = (70, 140, 214); t = np.linspace(0, 1, 90); q = 2.5 + t * 2 * np.pi * 1.62; R = .80 * (1 - t) ** .9 + .05; P = [(r * math.cos(b), r * math.sin(b)) for r, b in zip(R, q)]
        a.line(P, [.02, .20, .30, .30, .25, .18, .10], c, sm=False); a.line([(-.78, -.52), (-.30, -.66), (.18, -.62), (.52, -.40)], [.01, .12, .14, .02], c); a.line([(-.40, .72), (.05, .84), (.42, .74)], [.01, .10, .01], c)
        for x, y, w in ((.66, .42, .05), (.74, .20, .04)):
            a.line([(x, y), (x + .06, y - .20), (x - .02, y - .42)], [.01, w, .01], c)
    elif name == "spiral":
        a.line(spiral((0, 0), .66, 1.5, 2.2), [.05, .26, .22, .12], (232, 204, 120), sm=False)
    elif name == "sun":                                  # sao tam canh va vanh chuyen dong
        gold, deep = (252, 212, 112), (120, 78, 34)
        for r0, w in ((.94, .035), (.80, .03), (.60, .03)):
            t = np.linspace(0, 2 * np.pi, 90); a.line([(r0 * math.cos(q), r0 * math.sin(q)) for q in t], w, deep, .85, sm=False)
        for i in range(30):
            q = 2 * math.pi * i / 30; a.line([(.83 * math.cos(q), .83 * math.sin(q)), (.91 * math.cos(q + .09), .91 * math.sin(q + .09))], .035, deep, .85, sm=False)
        for i in range(20):
            q = 2 * math.pi * i / 20; a.dot((.70 * math.cos(q), .70 * math.sin(q)), .030, deep, .8)
        st = [((.56 if i % 2 == 0 else .18) * math.sin(math.pi * i / 8), (.56 if i % 2 == 0 else .18) * math.cos(math.pi * i / 8)) for i in range(16)]
        a.poly([(x * 1.12, y * 1.12) for x, y in st], deep, sm=False); a.poly(st, gold, sm=False)
        for i in range(0, 16, 2):
            a.poly([(0, 0), st[i], st[(i + 1) % 16]], (196, 140, 52), .75, sm=False)
    elif name == "star":                                 # sao dong tren khan che
        c = (150, 104, 52); st = [((.50 if i % 2 == 0 else .17) * math.sin(math.pi * i / 8), .16 + (.50 if i % 2 == 0 else .17) * math.cos(math.pi * i / 8)) for i in range(16)]; a.poly(st, c, sm=False)
        for i in range(0, 16, 2):
            a.poly([(0, .16), st[i], st[(i + 1) % 16]], (112, 74, 36), .8, sm=False)
        for i in range(5):
            x = -.52 + .26 * i; a.poly([(x - .12, -.86), (x, -.62), (x + .12, -.86)], c, sm=False)
    elif name == "bird":                                 # chim lac dap noi
        c, d = (250, 206, 104), (112, 72, 32)
        for k, col in ((.075, d), (0, c)):
            a.poly([(-.62 - k, .10), (-.30, .30 + k), (.10, .26 + k), (.34, .52 + k), (.62 + k, .50), (.90 + k, .38), (.60, .32 - k), (.44, .10 - k), (.20, -.22 - k), (-.20, -.24 - k), (-.46, -.08 - k)], col)
        a.dot((.52, .43), .045, d); a.line([(-.40, .08), (-.05, .12), (.20, -.02)], [.02, .07, .02], d, .8)
        for x in (-.02, .16):
            a.line([(x, -.22), (x + .02, -.52), (x + .12, -.58)], .055, c)
        for y in (-.84, .84):
            a.line([(-.9, y), (.9, y)], .07, d, .8, sm=False)
    elif name == "lotus":
        g = (226, 168, 62); lotus(a, (0, -.22), .74, g, .055, (250, 214, 128))
    elif name == "hem":                                  # hoa sen va day leo o gau ao
        g = (226, 168, 62); lotus(a, (0, -.30), .50, g, .05, (250, 214, 128))
        for s in (1, -1):
            curl(a, [(s * .10, -.46), (s * .40, -.58), (s * .72, -.44), (s * .82, -.14), (s * .62, -.02), (s * .54, -.18)], .045, g); curl(a, [(s * .74, -.34), (s * .92, -.18), (s * .86, .14), (s * .72, .16)], .035, g); curl(a, [(s * .30, -.54), (s * .46, -.34), (s * .36, -.24)], .03, g)
            for x, y in ((.60, .16), (.90, .34), (.44, -.72)):
                a.dot((s * x, y), .035, g)
    elif name == "breast":                               # hoa sen nguc ao
        g = (226, 168, 62); lotus(a, (0, -.10), .52, g, .06, (250, 214, 128))
        for s in (1, -1):
            curl(a, [(s * .16, -.28), (s * .48, -.40), (s * .80, -.18), (s * .72, .08), (s * .54, .0)], .06, g)
    elif name == "fox":                                  # net tren mat na cao
        v, k = (150, 96, 196), (58, 44, 66)
        for s in (1, -1):
            a.line([(s * .20, .02), (s * .42, -.02), (s * .66, .14)], [.02, .10, .02], k); a.line([(s * .24, -.12), (s * .46, -.12), (s * .62, -.02)], [.01, .045, .01], v); a.poly([(s * .14, .36), (s * .26, .56), (s * .36, .34)], v)
            a.line([(s * .44, -.34), (s * .60, -.28), (s * .74, -.30)], [.01, .05, .01], v)
        a.poly([(-.10, -.52), (.10, -.52), (0, -.64)], k); a.poly([(0, .60), (.07, .44), (0, .30), (-.07, .44)], v); a.line([(-.16, -.74), (0, -.68), (.16, -.74)], [.01, .04, .01], k)
    return a.out()


def run(st, n):
    d, f = np.load(os.path.join(st, n + ".npz")), np.load(os.path.join(st, n + "_fit.npz")); meta = json.loads(str(d["meta"])); V, pid = f["v"], d["pid"]
    T = meta.get("tags", {}); out = dict(drop=T.get("drop", []) + T.get("eyeL", []) + T.get("eyeR", []), art=[])
    bb = lambda k: (lambda P: (P.min(0), P.max(0)))(V[np.isin(pid, k)])
    import palette
    if "eyeL" in T and n in FACES:
        L, R = bb(T["eyeL"]), bb(T["eyeR"]); a, b = (L[0] + L[1]) / 2, (R[0] + R[1]) / 2; e = (a[0] - b[0]) / 2; c = (a + b) / 2
        draw_face(FACES[n], palette.colors(n)[palette.TILES.index("skin")] * 255).save(os.path.join(st, n + "_art_0.png"))
        out["art"].append(dict(png=n + "_art_0.png", side="front", c=[float(c[0]), float(c[1])], w=float(6.4 * e), turn=0, on=T["skull"] + T["nose"]))
        out["face"] = T["skull"]
    for i, q in enumerate(meta.get("decals", [])):
        lo, hi = bb(q["on"]); sg = {"front": (0, 1), "back": (0, -1), "left": (2, -1), "right": (2, 1), "top": (0, 1)}[q["side"]]; ax = sg[0]; w = hi[ax] - lo[ax]; up = 2 if q["side"] == "top" else 1
        u = q["at"][0] if sg[1] > 0 else 1 - q["at"][0]; p = "%s_art_%d.png" % (n, i + 1); art(q["art"]).save(os.path.join(st, p))
        out["art"].append(dict(png=p, side=q["side"], c=[float(lo[ax] + u * w), float(lo[up] + q["at"][1] * (hi[up] - lo[up]))], w=float(q["w"] * w), turn=q["turn"], on=q["on"]))
    json.dump(out, open(os.path.join(st, n + "_art.json"), "w")); print("ART", n, len(out["art"]), flush=True)


if __name__ == "__main__":
    for n in sys.argv[2:]:
        run(sys.argv[1], n)
