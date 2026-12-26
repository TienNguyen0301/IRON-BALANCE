"""Mo-dun moi truong. Moi lan di: rong 2.4 m, dai 3.6 m, mat di o y = 0.5."""
import math
from core import *

LW, LL, LH = 2.4, 3.6, 0.5


def lane_frame(m, cw=0.42, nz=3, studs=True, gold_front=True, bw=0.26, nx=3, h=LH):
    ex, ez = (LW - cw) / 2, (LL - cw) / 2
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box((cw, h + 0.03, cw), (sx * ex, (h + 0.03) / 2, sz * ez), "stone", 0.045)
            if studs:
                m.stud((sx * ex, h + 0.028, sz * ez), (0, 1, 0), 0.22, 0.06)
                if gold_front:
                    m.stud((sx * ex, h * 0.5, sz * (LL / 2 - 0.002)), (0, 0, sz), 0.2, 0.05)
    for s in (-1, 1):
        L = (LW - 2 * cw + 0.06) / nx
        for i in range(nx):
            m.box((L - 0.008, h - 0.01, bw), ((i - (nx - 1) / 2) * L, (h - 0.01) / 2, s * (LL / 2 - bw / 2 - 0.02)), "stone", 0.026, tint=1 - 0.06 * ((i + s) % 2))
        L = (LL - 2 * cw + 0.06) / nz
        for i in range(nz):
            m.box((bw, h - 0.01, L - 0.008), (s * (LW / 2 - bw / 2 - 0.02), (h - 0.01) / 2, (i - (nz - 1) / 2) * L), "stone", 0.026, tint=1 - 0.06 * ((i + s) % 2))
    return bw


def stone_lane():
    m = Model("stone_lane", ao_dist=0.4, tile_m=1.5)
    m.part("Lane")
    cw, h1, e = 0.44, 0.36, 0.055                     # tang duoi rong het lan, tang tren thut vao
    ex, ez = (LW - cw) / 2, (LL - cw) / 2
    m.box((LW - 0.2, 0.42, LL - 0.2), (0, 0.21, 0), "stone", 0.01, tint=0.6)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box((cw, h1, cw), (sx * ex, h1 / 2, sz * ez), "stone", 0.04)
            m.box((cw - 0.03, LH - h1 + 0.05, cw - 0.03), (sx * (ex - 0.035), (LH + h1 - 0.05) / 2, sz * (ez - 0.035)), "stone", 0.045)
            m.stud((sx * (ex - 0.035), LH - 0.002, sz * (ez - 0.035)), (0, 1, 0), 0.22, 0.022)
            m.stud((sx * ex, h1 * 0.52, sz * (LL / 2 - 0.004)), (0, 0, sz), 0.2, 0.04)
    for s in (-1, 1):
        for n, L, W, ax in ((3, LW - 2 * cw + 0.03, LL, 0), (3, LL - 2 * cw + 0.03, LW, 1)):
            for i in range(n):
                p, l = (i - (n - 1) / 2) * L / n, L / n - 0.003
                for y0, y1, off, bw in ((0, h1 - 0.01, 0.02, 0.26), (h1 - 0.03, LH - 0.01, 0.02 + e, 0.20)):
                    size, q = (l, y1 - y0, bw), s * (W / 2 - off - bw / 2)
                    m.box(size if not ax else size[::-1], (p, (y0 + y1) / 2, q) if not ax else (q, (y0 + y1) / 2, p), "stone", 0.022, tint=1 - 0.05 * (i % 2))
    fw, fl = LW - 0.50, LL - 0.50
    a, b, c = fw / 3, fl / 2, 0.075
    for i in range(3):
        for j in range(2):
            x, z = (i - 1) * a, (j - 0.5) * b
            u, v = a / 2 - .008, b / 2 - .008
            q = [(-u + c, -v), (u - c, -v), (u, -v + c), (u, v - c), (u - c, v), (-u + c, v), (-u, v - c), (-u, -v + c)]
            m.add(extrude(q, 0.2, 0.024), "stone_light", T(x, LH - 0.1, z) @ R("X", 90), tint=0.84 - 0.05 * ((i + j) % 2))
    for i in range(4):                              # khe sang ho phach giua cac phien
        for j in range(3):
            if i in (0, 3) and j != 1:
                continue
            m.box((0.11, 0.05, 0.11), ((i - 1.5) * a * .985, LH - 0.05, (j - 1) * b * .985), "ember_glow", 0.01, rot=R("Y", 45), tint=(1.0, 1.0, 0.8))
    return m


def lantern(m, p, r=0.12, h=0.30):
    """Den long luc giac: khung dong, kinh xanh ngoc; p = dinh treo."""
    x, y, z = p
    m.add(lathe([(0, -h * .20), (r * 1.25, -h * .20), (r * 1.28, -h * .14), (r * .55, h * .02), (r * .3, h * .08), (0, h * .10)], 6, 15, .5), "gold", T(x, y - h * .1, z))
    m.add(lathe([(0, 0), (r * .80, 0), (r * 1.0, h * .58), (0, h * .58)], 6, 15, .5), "teal_glow", T(x, y - h * .88, z))
    for i in range(6):
        t = 2 * math.pi * (i + .5) / 6
        m.beam((x + r * .82 * math.sin(t), y - h * .9, z + r * .82 * math.cos(t)), (x + r * 1.02 * math.sin(t), y - h * .28, z + r * 1.02 * math.cos(t)), .022, .022, "gold", .004)
    m.add(lathe([(0, -h * .16), (r * .2, -h * .12), (r * .92, 0), (r * .98, h * .05), (r * .8, h * .08), (0, h * .08)], 6, 15, .5), "gold", T(x, y - h * .95, z))


def chain_corridor():
    m = Model("chain_corridor", ao_dist=0.5, tile_m=1.5)
    m.part("Lane")
    cw = 0.5
    ex, ez = (LW - cw) / 2, (LL - cw) / 2
    bw = 0.34
    for s in (-1, 1):
        for i in range(4):
            L = (LL - 2 * cw + 0.06) / 4
            m.box((bw, LH + 0.08, L - 0.008), (s * (LW / 2 - bw / 2 - 0.03), (LH + 0.08) / 2, (i - 1.5) * L), "stone", 0.03, taper=(0.92, 1), tint=1 - 0.06 * (i % 2))
        for i in range(3):
            L = (LW - 2 * cw + 0.06) / 3
            m.box((L - 0.008, LH - 0.005, 0.3), ((i - 1) * L, (LH - 0.005) / 2, s * (LL / 2 - 0.17)), "stone", 0.026, tint=1 - 0.06 * (i % 2))
    fw, fl = LW - 2 * bw - 0.05, LL - 0.62
    m.box((fw, 0.4, fl), (0, 0.2, 0), "stone", 0.01, tint=0.55)
    rows = [((-0.62, 0.62),), ((-0.62, -0.1), (-0.1, 0.62)), ((-0.62, 0.2), (0.2, 0.62)), ((-0.62, -0.1), (-0.1, 0.62)), ((-0.62, 0.2), (0.2, 0.62))]
    b = fl / 5
    for j, row in enumerate(rows):
        for k, (x0, x1) in enumerate(row):
            k0, k1 = x0 * fw / 1.24, x1 * fw / 1.24
            m.box((k1 - k0 - 0.012, 0.16, b - 0.012), ((k0 + k1) / 2, LH - 0.08, (j - 2) * b), "stone", 0.02, tint=0.94 - 0.06 * ((j + k) % 2))
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * ex, sz * ez
            m.box((cw, LH + 0.12, cw), (x, (LH + 0.12) / 2, z), "stone", 0.05, taper=(0.84, 0.84))
            m.stud((x + sx * 0.03, 0.24, sz * (LL / 2 - 0.025)), (0, 0.13, sz), 0.19, 0.045)
            m.box((0.43, 0.24, 0.45), (x, 0.72, z), "iron", 0.03)
            m.box((0.36, 0.62, 0.38), (x, 1.08, z), "wood", 0.035)
            m.box((0.43, 0.25, 0.45), (x, 1.44, z), "iron", 0.03)
            for y in (0.72, 1.44):
                m.rivet((x, y, z + sz * 0.222), (0, 0, sz), 0.038)
                m.rivet((x + sx * 0.212, y, z), (sx, 0, 0), 0.038)
            m.box((0.44, 0.11, 0.47), (x, 1.61, z), "gold", 0.03)
            m.stud((x, 1.66, z), (0, 1, 0), 0.40, 0.11)
            m.add(torus(0.105, 0.040, 12, 6), "gold", T(x, 1.38, z - sz * 0.27) @ R("Z", 90))
    lantern(m, (0.80, 0.56, LL / 2 + 0.09), 0.125, 0.38)
    m.rivet((0.80, 0.58, LL / 2 - 0.02), (0, 0, 1), 0.045)
    for s, n in ((-1, "Left"), (1, "Right")):
        m.part("Chain_" + n, (s * ex, 1.36, 0))
        m.chain([(s * ex, 1.36, -ez + 0.33), (s * ex, 1.36, ez - 0.33)], L=0.40, W=0.27, r=0.060, seg=10, n=5, sag=0.40)
    return m


def furnace_lane():
    m = Model("furnace_lane", ao_dist=0.4, tile_m=1.5)
    m.part("Lane")
    cw = 0.50
    lane_frame(m, cw, 4, False, bw=0.24, nx=3)
    ex, ez = (LW - cw) / 2, (LL - cw) / 2
    for sx in (-1, 1):
        for sz in (-1, 1):
            if (sx, sz) != (-1, 1):
                m.stud((sx * ex, LH + 0.028, sz * ez), (0, 1, 0), 0.24, 0.06)
            m.stud((sx * (LW / 2 - 0.002), 0.27, sz * ez), (sx, 0, 0), 0.2, 0.05, hint=(0, 0, 1))
        m.box((0.34, LH + 0.05, 0.52), (sx * (LW / 2 - 0.15), (LH + 0.05) / 2, 0), "stone", 0.04, tint=1.05)
        m.rivet((sx * (LW / 2 - 0.15), LH + 0.048, 0), (0, 1, 0), 0.06)
        m.rivet((sx * (LW / 2 + 0.018), 0.27, 0), (sx, 0, 0), 0.05)
    M = T(-ex, LH + 0.05, ez) @ R("X", -90)
    m.box((0.3, 0.05, 0.3), (-ex, LH + 0.04, ez), "leather", 0.012, rot=R("Y", 45))
    m.gem((-ex, LH + 0.055, ez), 0.21, 0.27, 0.085, rot=R("X", -90), bezel=0.02)
    fl = LL - 0.56
    m.box((LW - 0.5, 0.3, fl), (0, 0.15, 0), "stone", 0.01, tint=0.5)
    sw = 1.0
    for j in range(3):
        m.box((sw - 0.01, 0.16, fl / 3 - 0.014), (0, LH - 0.08, (j - 1) * fl / 3), "stone", 0.024, tint=0.93 - 0.05 * (j % 2))
    for s in (-1, 1):                               # mang lua: than hong duoi vi dong
        x0, x1 = sw / 2, LW / 2 - 0.25
        xc, w = s * (x0 + x1) / 2, x1 - x0
        m.box((w - 0.05, 0.05, fl - 0.05), (xc, 0.40, 0), "ember_glow", 0.004)
        for e in (0, 1):
            m.box((0.09, 0.12, fl), (s * (x0 + 0.045 + e * (w - 0.09)), LH - 0.055, 0), "gold", 0.014)
        m.box((w - 0.12, 0.09, 0.30), (xc, LH - 0.06, 0), "gold", 0.014)
        for e in (-1, 1):                           # 5 o lua moi nua, vi tri do tren tranh
            for z in (0.35, 0.565, 0.78, 0.985):
                m.box((w - 0.12, 0.09, 0.105), (xc, LH - 0.06, e * z), "gold", 0.016)
            m.box((w - 0.12, 0.09, fl / 2 - 1.13), (xc, LH - 0.06, e * (fl / 2 + 1.13) / 2), "gold", 0.014)
    return m


def wall_segment():
    """Rong 2.4 m; rang da hai ben so le nen dat canh nhau la khop, khong ho."""
    m = Model("wall_segment", ao_dist=0.6, tile_m=1.4)
    m.part("Wall")
    W, D = 2.4, 0.66
    m.box((W - 0.05, 2.1, D - 0.12), (0, 1.25, -0.02), "stone", 0.01, tint=0.55)
    for i in range(4):
        L = W / 4
        m.box((L - 0.008, 0.40, 0.88), ((i - 1.5) * L, 0.20, 0), "stone", 0.035, tint=1 - 0.05 * (i % 2))
    hh, y = 0.335, 0.40
    for r in range(5):
        off = r % 2
        xs = [-1.2, -0.8, 0, 0.8, 1.2] if off else [-1.2, -0.4, 0.4, 1.2]
        for k in range(len(xs) - 1):
            a, b = xs[k], xs[k + 1]
            if k == 0 and off:
                a += 0.10
            if k == len(xs) - 2 and off:
                b += 0.10 - 0.0
            m.box((b - a - 0.012, hh - 0.012, D), ((a + b) / 2, y + hh / 2, 0), "stone", 0.022, tint=0.93 + 0.06 * ((r * 2 + k) % 3) / 2)
        y += hh
    m.box((W - 0.008, 0.34, 0.84), (0, 2.23, 0.0), "stone", 0.04, tint=0.96)
    for x in (-0.8, 0, 0.8):
        m.box((0.56, 0.48, 0.70), (x, 2.62, 0), "stone", 0.06, tint=1.04)
        for f in (-1, 1):
            m.box((0.40, 0.30, 0.06), (x, 2.23, f * 0.42), "stone", 0.022)
            m.stud((x, 2.23, f * 0.447), (0, 0, f), 0.18, 0.035)
    for x in (-0.4, 0.4):
        m.box((0.3, 0.12, 0.6), (x, 2.44, 0), "stone", 0.025, tint=0.9)
    for s in (-1, 1):
        for f in (-1, 1):
            a, b = (s * 0.86, 0.38, f * 0.37), (s * 0.86, 2.08, f * 0.37)
            m.beam(a, b, 0.30, 0.16, c=0.025)
            m.beam((s * 0.74, 1.62, f * 0.36), (s * 0.44, 1.98, f * 0.36), 0.12, 0.10, hint=(0, 0, 1))
            for y in (0.56, 1.48):
                m.box((0.38, 0.20, 0.16), (s * 0.86, y, f * 0.41), "iron", 0.025)
                m.rivet((s * 0.86, y, f * 0.488), (0, 0, f), 0.045)
            m.box((0.50, 0.42, 0.12), (s * 0.88, 0.21, f * 0.42), "stone", 0.035, tint=1.05)
            m.stud((s * 0.88, 0.21, f * 0.478), (0, 0, f), 0.22, 0.04)
    for f in (-1, 1):
        m.beam((-0.74, 2.0, f * 0.36), (0.74, 2.0, f * 0.36), 0.12, 0.13, hint=(0, 0, 1))
    m.box((0.14, 0.30, 0.14), (0, 1.94, 0.46), "iron", 0.02)
    m.box((0.11, 0.11, 0.24), (0, 1.92, 0.58), "iron", 0.03)
    m.rivet((0, 1.92, 0.70), (0, 0, 1), 0.04)
    m.part("Lantern", (0, 1.88, 0.62))
    lantern(m, (0, 1.86, 0.62), 0.165, 0.50)
    return m


def arch_door(s, x0, x1, y0, spring, r):
    """Nua canh cua vom: duong bao tu truc giua (x0) ra mep (x1)."""
    p = [(s * x0, y0), (s * x1, y0), (s * x1, spring)]
    for k in range(1, 7):
        a = math.radians(90 * k / 6)
        p.append((s * max(x0, x1 * math.cos(a)), spring + r * math.sin(a)))
    return p


def fortress_gate():
    m = Model("fortress_gate", ao_dist=0.8, tile_m=1.8)
    m.part("Frame")
    PX = 1.92                                       # tam tru
    for s in (-1, 1):
        x = s * PX
        m.box((1.36, 0.90, 1.55), (x, 0.45, 0), "stone", 0.07, taper=(0.93, 0.93), tint=1.02)
        m.box((1.22, 0.66, 1.36), (x, 1.20, 0), "stone", 0.06, taper=(0.93, 0.93), tint=0.97)
        m.box((0.92, 2.1, 0.96), (x, 2.4, 0), "stone", 0.02, tint=0.6)      # loi dac, bit khe gach
        y = 1.5
        for r in range(4):                          # than tru xep gach
            hh = 0.46
            cut = 0.18 if r % 2 else -0.18
            for a, b in ((-0.52, cut), (cut, 0.52)):
                m.box((b - a - 0.012, hh - 0.012, 1.10), (x + (a + b) / 2, y + hh / 2, 0), "stone", 0.03, tint=0.95 + 0.06 * ((r + (a < 0)) % 2))
            y += hh
        m.box((1.16, 0.40, 1.24), (x, 3.55, 0), "stone", 0.05)
        for e in (-1, 1):
            m.box((0.30, 0.50, 1.36), (x + e * 0.56, 3.55, 0), "gold", 0.07)
            for f in (-1, 1):
                m.rivet((x + e * 0.56, 3.55, f * 0.675), (0, 0, f), 0.05)
        m.box((1.02, 0.42, 1.08), (x, 3.92, 0), "stone", 0.05, taper=(0.94, 0.94))
        m.box((0.92, 0.26, 0.98), (x, 4.22, 0), "gold", 0.07, taper=(0.82, 0.82))
        m.stud((x, 0.44, 0.75), (0, 0.07, 1), 0.52, 0.17)
        m.box((0.34, 2.3, 0.80), (s * 1.42, 1.60, 0), "stone", 0.03, tint=0.8)     # ma cua: bit khe giua canh cua va tru
        # co hieu xanh
        z = 0.62
        m.cyl((x - 0.44, 2.92, z), (x + 0.44, 2.92, z), 0.06, "gold", n=8)
        for e in (-1, 1):
            m.ball((x + e * 0.46, 2.92, z), 0.085, "gold", 8, 6)
        pts = [(-0.30, 0), (0.30, 0), (0.30, -0.82), (0, -1.10), (-0.30, -0.82)]
        m.add(extrude(pts, 0.04, 0.008), "gold", T(x, 2.90, z + 0.01))
        m.add(extrude([(a * 0.80, -0.03 + b * 0.93) for a, b in pts], 0.05, 0.006), "teal", T(x, 2.90, z + 0.015))
        em = [(0, -0.16), (0.07, -0.33), (0.045, -0.42), (0.15, -0.36), (0.15, -0.52), (0.05, -0.56), (0.05, -0.74), (0, -0.82)]
        m.add(extrude(em + [(-a, b) for a, b in em[-2:0:-1]], 0.03, 0.005), "gold", T(x, 2.90, z + 0.045))
        # tuong thap hai ben: an vao than tru, lui ve phia sau
        wx, z0, z1 = s * 3.05, 0.30, -2.30
        zc, zl = (z0 + z1) / 2, z0 - z1
        for k in range(2):
            for j in range(4):
                q = z0 - (j + 0.5) * zl / 4
                m.box((0.53, 0.50, zl / 4 - 0.004), (wx + (k - 0.5) * 0.53, 0.25, q), "stone", 0.04, tint=1 - 0.05 * ((k + j) % 2))
                for r in range(2):
                    m.box((0.51, 0.325, (zl - 0.2) / 4 - 0.004), (wx + (k - 0.5) * 0.51, 0.65 + r * 0.32, zc + (1.5 - j) * (zl - 0.2) / 4), "stone", 0.025, tint=0.94 + 0.05 * ((r + k + j) % 2))
        m.box((0.92, 1.1, zl - 0.35), (wx, 0.60, zc), "stone", 0.02, tint=0.6)
        m.box((1.10, 0.30, zl - 0.12), (wx, 1.25, zc), "gold", 0.03)
        for k in (-0.32, 0.32):
            for f in (-1, 1):
                m.rivet((wx + k, 1.25, zc + f * (zl / 2 - 0.063)), (0, 0, f), 0.055)
        for k in range(5):
            m.rivet((s * 3.602, 1.25, zc + (k - 2) * 0.52), (s, 0, 0), 0.055)
        m.box((1.04, 0.30, zl - 0.2), (wx, 1.50, zc), "stone", 0.03, tint=0.95)
        for k in (-1, 1):
            for j in range(3):
                m.box((0.42, 0.46, 0.52), (wx + k * 0.33, 1.83, zc + (j - 1) * 0.90), "stone", 0.06, taper=(0.9, 0.9), tint=1.05)
    m.box((2.6, 0.32, 1.1), (0, 0.16, 0), "stone", 0.04)
    # vom: r trong 1.28 -> ngoai 1.78, tam y = 2.45
    cy, r0, r1 = 2.42, 1.30, 1.80
    for k in range(8):
        a0, a1 = math.radians(4 + 21.5 * k), math.radians(4 + 21.5 * (k + 1))
        q = [(r0 * math.cos(a0), r0 * math.sin(a0) * 1.0), (r1 * math.cos(a0), r1 * math.sin(a0)), (r1 * math.cos(a1), r1 * math.sin(a1)), (r0 * math.cos(a1), r0 * math.sin(a1))]
        q = [(a * 0.997, b) for a, b in q]
        m.add(extrude(q, 0.98, 0.035), "stone", T(0, cy, 0), tint=1 - 0.05 * (k % 2))
    m.add(extrude([(-0.28, 0), (0.28, 0), (0.42, 0.80), (0.30, 0.90), (-0.30, 0.90), (-0.42, 0.80)], 1.16, 0.05), "stone", T(0, cy + 1.16, 0), tint=1.06)
    m.box((0.62, 0.16, 0.9), (0, cy + 2.10, 0), "gold", 0.05, taper=(0.85, 0.85))
    m.gem((0, cy + 1.66, 0.60), 0.44, 0.66, 0.17, bezel=0.075)
    for s in (-1, 1):
        m.add(extrude([(-0.2, -0.36), (0.18, -0.14), (0.25, 0.26), (0.06, 0.36), (-0.24, 0.1)], 1.12, 0.05), "gold", T(s * 1.27, 3.42, 0) @ S(s, 1, 1))
        for f in (-1, 1):
            m.rivet((s * 1.30, 3.55, f * 0.555), (0, 0, f), 0.045)
            m.rivet((s * 1.24, 3.24, f * 0.555), (0, 0, f), 0.045)
    for s, n in ((-1, "Left"), (1, "Right")):
        m.part("Door_" + n, (s * 1.28, 0.32, 0))
        N = 4
        for i in range(N):                          # tung tam van, dinh cat theo vom
            a, b = 0.02 + i * 1.26 / N, 0.02 + (i + 1) * 1.26 / N
            ty = lambda x: cy + math.sqrt(max(0.0, 1.34 ** 2 - x * x))
            q = [(s * (a + .006), .33), (s * (b - .006), .33), (s * (b - .006), ty(b)), (s * (a + b) / 2, ty((a + b) / 2)), (s * (a + .006), ty(a))]
            m.add(extrude(q, 0.20, 0.014), "wood", tint=1.18 - 0.09 * (i % 2), ao=0.6)
        back = arch_door(s, 0.03, 1.38, 0.30, cy, 1.52)
        m.add(extrude(back, 0.12, 0.01), "wood", tint=0.6)
        if s < 0:                                   # nep che khe giua hai canh
            m.box((0.09, 3.33, 0.22), (0, 2.0, 0), "wood", 0.015, tint=0.75)
        for f in (-1, 1):
            rim = [(1.27 * math.sin(math.radians(t)), cy + 1.27 * math.cos(math.radians(t))) for t in range(1, 91, 11)]
            inn = [(1.12 * math.sin(math.radians(t)), cy + 1.12 * math.cos(math.radians(t))) for t in range(1, 91, 11)]
            for k in range(8):
                m.add(extrude([(s * inn[k][0], inn[k][1]), (s * rim[k][0], rim[k][1]), (s * rim[k + 1][0], rim[k + 1][1]), (s * inn[k + 1][0], inn[k + 1][1])], 0.07, 0.008), "wood", T(0, 0, f * 0.12), tint=0.85)
            m.box((0.12, 3.25, 0.09), (s * 0.08, 1.96, f * 0.12), "wood", 0.015, tint=0.85)
            m.box((1.12, 0.14, 0.09), (s * 0.66, 0.42, f * 0.12), "wood", 0.015, tint=0.85)
            for y in (1.10, 2.45):
                m.box((1.13, 0.30, 0.08), (s * 0.68, y, f * 0.15), "iron", 0.022)
                for k in (0.32, 1.06):
                    m.rivet((s * k, y, f * 0.188), (0, 0, f), 0.055, "iron", tint=1.3)
        m.box((0.16, 0.16, 0.10), (s * 0.60, 1.90, 0.14), "gold", 0.025)
        m.box((0.14, 0.24, 0.05), (s * 0.60, 1.90, 0.115), "gold", 0.02)
        m.add(torus(0.21, 0.042, 16, 6), "gold", T(s * 0.60, 1.66, 0.19) @ R("X", 84))
    return m


ASSETS = {
    "stone_lane": ("environment", stone_lane), "chain_corridor": ("environment", chain_corridor),
    "furnace_lane": ("environment", furnace_lane), "wall_segment": ("environment", wall_segment),
    "fortress_gate": ("environment", fortress_gate),
}
