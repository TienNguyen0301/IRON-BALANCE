"""Bay phong thu va co khi. Kich thuoc do tu sheet concept, de 2.4 m."""
import math
from core import *


def base(m, w=2.4, d=2.4, h=0.30, cw=0.44, nx=3, nz=3, floor=0.16, gem=True, gemz=0.0, sides=False, hb=None, stud=0.2, step=None):
    """De da: 4 khoi goc, vien da ghep kin, san trong, dinh dong, tinh the trang thai. step = (rong, cao, thut) khoi goc tang hai."""
    ex, ez = (w - cw) / 2, (d - cw) / 2
    bw, hb = 0.36, hb or h * 0.86
    m.box((w - 0.16, hb - 0.03, d - 0.16), (0, (hb - 0.03) / 2, 0), "stone", 0.01, tint=0.7) if floor >= hb - 0.05 else None
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box((cw, h + 0.03, cw), (sx * ex, (h + 0.03) / 2, sz * ez), "stone", 0.05, taper=(0.84, 0.84))
            m.stud((sx * ex, h * 0.5, sz * (d / 2 - 0.03)), (0, 0.12, sz), stud, 0.05)
            if sides:
                m.stud((sx * (w / 2 - 0.035), h * 0.5, sz * ez), (sx, 0.12, 0), stud, 0.045, hint=(0, 0, 1))
            if step:
                a, y, i = step
                m.box((a, y - h + 0.06, a), (sx * (w / 2 - i - a / 2), (y + h - 0.06) / 2, sz * (d / 2 - i - a / 2)), "stone", 0.045, taper=(0.88, 0.88), tint=0.97)
    for s in (-1, 1):
        L = (w - 2 * cw + 0.10) / nx
        for i in range(nx):
            m.box((L - 0.002, hb, bw), ((i - (nx - 1) / 2) * L, hb / 2, s * (d / 2 - bw / 2 - 0.045)), "stone", 0.02, taper=(1, 0.92), tint=1 - 0.05 * ((i + s) % 2))
        L = (d - 2 * cw + 0.10) / nz
        for i in range(nz):
            m.box((bw, hb, L - 0.002), (s * (w / 2 - bw / 2 - 0.045), hb / 2, (i - (nz - 1) / 2) * L), "stone", 0.02, taper=(0.92, 1), tint=1 - 0.05 * ((i + s) % 2))
    fw, fd = w - 2 * bw + 0.04, d - 2 * bw + 0.04
    for i in range(2):
        for j in range(2):
            m.box((fw / 2 - 0.004, floor, fd / 2 - 0.004), ((i - 0.5) * fw / 2, floor / 2, (j - 0.5) * fd / 2), "stone", 0.012, tint=0.86 - 0.04 * ((i + j) % 2))
    if gem:
        gemblock(m, (0, 0, d / 2 - 0.13 + gemz), h)


def gemblock(m, p, h=0.3, wings=True):
    x, y, z = p
    m.box((0.36, h + 0.24, 0.30), (x, y + (h + 0.24) / 2, z), "iron", 0.04, taper=(0.86, 0.82), tint=1.1)
    m.gem((x, y + h * 0.5 + 0.13, z + 0.135), 0.17, 0.25, 0.08, rot=R("X", -5), bezel=0.022)
    if wings:
        for s in (-1, 1):
            m.box((0.2, h + 0.1, 0.24), (x + s * 0.25, y + (h + 0.1) / 2, z - 0.02), "iron", 0.03, taper=(0.9, 0.9))
            m.rivet((x + s * 0.265, y + h * 0.5 + 0.13, z + 0.092), r=0.034)


def aframe(m, xb=0.60, xt=0.53, z=0.0, top=2.85, wd=(0.24, 0.32), foot=0.33, wheel=(2.625, 0.555), collars=(2.07, 2.63), plate=1.31, back=True):
    """Hai cot go nghieng, dai sat, thanh chong, tay do rong roc. Do tren sheet bua / long."""
    w, d = wd
    wy, wz = wheel
    for s in (-1, 1):
        a, b = (s * xb, 0.16, z), (s * xt, top, z)
        H = top - 0.16
        m.beam(a, b, w, d, taper=(0.94, 0.96), c=0.03)
        at = lambda y: s * (xb + (xt - xb) * (y - 0.16) / H)
        m.collar(a, b, (foot + 0.08 - 0.16) / H, w + 0.06, d + 0.17, 0.42, c=0.03)
        m.collar(a, b, (collars[0] - 0.16) / H, w + 0.07, d + 0.06, 0.28, c=0.03)
        m.collar(a, b, (collars[1] - 0.16) / H, w + 0.08, d + 0.10, 0.29, c=0.03)
        m.box((0.12, 0.23, d + 0.05), (at(plate) + s * (w / 2 + 0.01), plate, z), "iron", 0.025)
        m.rivet((at(plate) + s * (w / 2 + 0.068), plate, z), (s, 0, 0), 0.034)
        for q in ((0, 1, -1) if back else (0, 1)):   # chong ngang, chong cheo truoc / sau
            m.beam((s * (xb + 0.40 - 0.04 * abs(q)), 0.24, z + (0.70 if q > 0 else -0.42 if q else 0)), (s * (xb + 0.04), 1.02, z + q * 0.10), 0.17, 0.19, hint=(1, 0, 0))
            if not q:
                m.box((0.34, 0.34, 0.36), (s * (xb + 0.34), 0.35, z), "stone", 0.035, taper=(0.86, 0.86))
        m.beam((s * (xt - 0.10), wy, z - d / 2 - 0.12), (s * (xt - 0.17), wy, wz + 0.08), 0.12, 0.21, "iron", 0.03, tint=1.12)
        m.cyl((s * (xt - 0.10), wy, wz), (s * (xt - 0.06), wy, wz), 0.10, "iron", n=12, tint=1.2)
        m.beam((s * (xt - 0.04), wy - 0.55, z + 0.10), (s * (xt - 0.17), wy - 0.12, wz - 0.10), 0.13, 0.14)
    m.beam((-xt, wy, z), (xt, wy, z), 0.17, 0.17, hint=(0, 0, 1))


def hook(m, p, w=0.30, mat="iron", eye=True, tint=1.05):
    """Tai moc: khoi bac + khuyen dong + quai."""
    x, y, z = p
    m.box((w, 0.10, w * 0.8), (x, y + 0.05, z), mat, 0.02, tint=tint)
    m.box((w * 0.62, 0.12, w * 0.6), (x, y + 0.14, z), mat, 0.025, tint=tint, taper=(0.8, 0.9))
    m.box((w * 0.40, 0.10, w * 0.66), (x, y + 0.17, z), "gold", 0.018)
    if eye:
        m.add(torus(0.075, 0.025, 12, 5), "iron", T(x, y + 0.27, z) @ R("X", 90), tint=1.15)


def ironcrate(m, size, p, edge=0.17, plate="iron", tint=1.0, ch=0.14):
    """Khoi sat vat canh, bon canh dung boc dong, moi goc hai dinh (dau bua, san can, doi trong)."""
    x, y, z = p
    sx, sy, sz = size
    m.box(size, p, plate, min(size) * ch, tint=tint)
    e, g = edge, 0.022
    hh = min(e, sy * 0.36)
    for a in (-1, 1):
        for c in (-1, 1):
            m.box((e * 0.72, sy + g, e * 0.72), (x + a * (sx / 2 - e * 0.36 + g * 0.5), y, z + c * (sz / 2 - e * 0.36 + g * 0.5)), "gold", e * 0.24)
            q = (x + a * (sx / 2 - e / 2 + g), z + c * (sz / 2 - e / 2 + g))
            for b in (-1, 1):
                yy = y + b * (sy / 2 - hh / 2 + g)
                m.box((e, hh, e), (q[0], yy, q[1]), "gold", min(e, hh) * 0.27)
                m.rivet((q[0], yy, q[1] + c * (e / 2 - 0.004)), (0, 0, c), 0.03, n=6)
                m.rivet((q[0] + a * (e / 2 - 0.004), yy, q[1]), (a, 0, 0), 0.03, n=6)


def counterweight_hammer():
    m = Model("counterweight_hammer", ao_dist=0.8)
    m.part("Base")
    base(m, 2.4, 2.25, 0.37, 0.40, hb=0.28, floor=0.26, gem=False, stud=0.18)
    gemblock(m, (0, 0, 1.0), 0.34)
    aframe(m, back=False)
    wy, wz = 2.625, 0.555
    m.box((0.96, 0.36, 0.80), (0, 0.35, -0.62), "iron", 0.03)
    m.box((0.98, 0.10, 0.62), (0, 0.38, -0.62), "wood", 0.015)
    m.part("Pulley", (0, wy, wz))
    m.wheel((0, wy, wz), r=0.36, w=0.34, n=20)
    m.cyl((-0.40, wy, wz), (0.40, wy, wz), 0.055, "iron", n=8)
    hz, hy = 0.88, 1.23
    m.part("Hammer", (0, hy, hz))
    ironcrate(m, (1.06, 0.60, 0.94), (0, hy, hz), 0.23, tint=1.02)
    hook(m, (0, hy + 0.29, hz), 0.40)
    y0, z0 = 0.84, -0.62
    m.part("Counterweight", (0, y0, z0))
    m.box((0.82, 0.64, 0.72), (0, y0, z0), "stone_light", 0.09)
    for sx, sy, sz in ((0.86, 0.14, 0.76), (0.15, 0.68, 0.76), (0.86, 0.68, 0.15)):
        m.box((sx, sy, sz), (0, y0 + (0.02 if sy < 0.2 else 0), z0), "iron", 0.025, tint=0.95)
    for f in (-1, 1):
        for x in (-0.28, 0, 0.28):
            m.rivet((x, y0 + 0.02, z0 + f * 0.382), (0, 0, f), 0.036)
            m.rivet((f * 0.432, y0 + 0.02, z0 + x * 0.9), (f, 0, 0), 0.036)
        m.rivet((0, y0 - 0.24, z0 + f * 0.382), (0, 0, f), 0.034)
    hook(m, (0, y0 + 0.32, z0), 0.34)
    m.part("Chain_Hammer", (0, wy, hz))
    arc = [(0, wy + 0.33 * math.sin(math.radians(a)), wz + 0.33 * math.cos(math.radians(a))) for a in range(0, 100, 15)]
    m.chain([(0, hy + 0.60, hz)] + arc, L=0.285, W=0.195, r=0.045, seg=8, n=5)
    m.part("Chain_Counterweight", (0, wy, 0))
    arc = [(0, wy + 0.33 * math.sin(math.radians(a)), wz + 0.33 * math.cos(math.radians(a))) for a in range(95, 125, 15)]
    m.chain(arc + [(0, 2.76, 0.0), (0, 2.66, -0.27), (0, y0 + 0.62, z0)], L=0.285, W=0.195, r=0.045, seg=8, n=5, start=1)
    return m


def chain_link():
    """Mot mat xich roi: game tu ghep day xich dai/ngan theo trang thai (MultiMesh)."""
    m = Model("chain_link", ao_dist=0.1)
    m.part("Link")
    m.add(link(0.215, 0.15, 0.034, 12, 6), "iron", tint=1.12)
    return m


def paired_balance_platform():
    # do tren sheet: 78 px = 1 m, rong 5.9 m. Hai san lech nhau nhu tranh; game dich Platform_* theo Y
    m = Model("paired_balance_platform", ao_dist=0.9, tile_m=1.5)
    W, D, zp = 5.9, 3.2, -0.35
    m.part("Base")
    base(m, W, D, 0.88, 1.16, 5, 3, 0.36, hb=0.46, gem=False, stud=0.42)
    m.push(T(0, 0, D / 2 - 0.36) @ S(1.9))
    m.box((0.38, 0.52, 0.34), (0, 0.26, 0), "iron", 0.05, taper=(0.82, 0.8), tint=1.1)
    m.gem((0, 0.33, 0.155), 0.21, 0.25, 0.08, rot=R("X", -5))
    for s in (-1, 1):
        m.box((0.2, 0.42, 0.26), (s * 0.25, 0.21, -0.02), "iron", 0.04, taper=(0.85, 0.85))
        m.rivet((s * 0.27, 0.285, 0.105), r=0.042)
    m.pop()
    m.box((0.9, 0.5, 0.4), (0, 0.25, -D / 2 + 0.3), "stone", 0.05, taper=(0.9, 0.9))
    top, wy, wz = 5.12, 4.80, -0.25
    for s in (-1, 1):
        a, b = (s * 2.15, 0.9, zp), (s * 2.00, top, zp)
        m.box((0.92, 1.18, 1.0), (s * 2.22, 0.59, zp), "stone", 0.07, taper=(0.92, 0.92), tint=1.03)
        m.rivet((s * 2.66, 0.66, zp), (s, 0, 0), 0.10)
        m.box((0.84, 0.36, 0.86), (s * 2.20, 1.20, zp), "stone", 0.06, taper=(0.88, 0.88), tint=0.96)
        m.box((0.5, 0.46, 2.3), (s * 1.70, 0.62, 0), "stone", 0.05, tint=0.9)
        m.box((0.44, 0.22, 1.5), (s * 1.66, 0.94, zp), "stone", 0.05, tint=0.86)
        m.beam(a, b, 0.60, 0.66, c=0.06, taper=(0.94, 0.92))
        H = top - 0.9
        m.collar(a, b, (3.52 - 0.9) / H, 0.74, 0.78, 0.48, c=0.05)
        m.collar(a, b, (4.68 - 0.9) / H, 0.80, 1.16, 0.58, c=0.05)
        m.box((0.2, 0.5, 0.6), (s * 2.43, 1.78, zp), "iron", 0.04)
        m.rivet((s * 2.53, 1.78, zp), (s, 0, 0), 0.08)
        for y in (3.52, 4.68):
            for f in (-1, 1):
                m.rivet((s * (2.05 if y < 4 else 2.015), y, zp + f * (0.39 if y < 4 else 0.58)), (0, 0, f), 0.085)
        m.beam((s * 1.80, 3.72, zp), (s * 0.98, 4.62, zp), 0.28, 0.30, hint=(0, 0, 1))
        m.beam((s * 2.15, 0.66, 1.0), (s * 2.12, 1.80, -0.02), 0.36, 0.34)
        m.beam((s * 2.15, 0.90, -1.24), (s * 2.12, 1.80, -0.62), 0.36, 0.30)
        m.box((0.5, 0.10, 0.62), (s * 1.24, 4.95, wz), "iron", 0.03)
    for z in (wz - 0.34, wz + 0.34):
        m.beam((-2.0, 4.73, z), (2.0, 4.73, z), 0.16, 0.32, hint=(0, 0, 1))
        m.box((0.46, 0.78, 0.13), (0, wy, z + (0.1 if z > 0 else -0.1)), "iron", 0.06, tint=1.1)
        m.rivet((0, wy, z + (0.165 if z > 0 else -0.165)), (0, 0, 1 if z > 0 else -1), 0.12, n=10)
    m.part("Pulley", (0, wy, wz))
    m.wheel((0, wy, wz), (0, 0, 1), 0.80, 0.44, 6, n=24)
    for s, n, y, z in ((-1, "Left", 1.55, 0.62), (1, "Right", 2.38, 0.36)):
        x, w, d, h = s * 0.86, 1.62, 1.55, 0.46
        m.part("Platform_" + n, (x, y, z))
        ironcrate(m, (w, h, d), (x, y, z), 0.32, ch=0.16)
        for i in range(2):
            for j in range(3):
                m.box((w / 2 - 0.19, 0.05, d / 3 - 0.12), (x + (i - 0.5) * (w / 2 - 0.18), y + h / 2, z + (j - 1) * (d / 3 - 0.11)), "stone", 0.018, tint=1 - 0.05 * ((i + j) % 2))
        for a in (-1, 1):
            m.box((0.09, 0.07, d - 0.6), (x + a * (w / 2 - 0.13), y + h / 2, z), "wood", 0.015)
            m.box((w - 0.6, 0.07, 0.09), (x, y + h / 2, z + a * (d / 2 - 0.13)), "wood", 0.015)
        hz = z - 0.40
        m.push(T(x, y + h / 2 - 0.02, hz) @ S(1.75))
        hook(m, (0, 0, 0), 0.32)
        m.pop()
        m.part("Chain_" + n, (s * 0.80, wy, wz))
        arc = [(s * 0.74 * math.sin(math.radians(t)), wy + 0.74 * math.cos(math.radians(t)), wz) for t in (3, 20, 38, 56, 74, 90)]
        m.chain([(x, y + h / 2 + 0.52, hz)] + arc[::-1], L=0.50, W=0.33, r=0.077, seg=8, n=5, start=s > 0)
    return m


def brake_winch():
    m = Model("brake_winch", ao_dist=0.5, tile_m=0.9)
    m.part("Base")
    base(m, 1.8, 1.46, 0.265, 0.34, 3, 3, 0.2, hb=0.25, gem=False, stud=0.15)
    m.box((1.68, 0.19, 1.26), (0, 0.33, 0), "stone", 0.03, taper=(0.97, 0.95))
    for s in (-1, 1):
        for f in (-1, 1):
            m.box((0.30, 0.2, 0.28), (s * 0.72, 0.335, f * 0.50), "stone", 0.035, taper=(0.9, 0.9), tint=1.04)
    y0 = 1.135
    for s in (-1, 1):
        a, b = (s * 0.515, 0.38, 0), (s * 0.455, 1.46, 0)
        m.beam(a, b, 0.20, 0.24, c=0.05, taper=(0.78, 0.9))
        m.box((0.24, 0.20, 0.34), (s * 0.515, 0.34, 0), "iron", 0.03, taper=(0.92, 0.92))
        for f in (-1, 1):
            m.rivet((s * 0.515, 0.34, f * 0.168), (0, 0, f), 0.032)
            m.beam((s * 0.52, 0.38, f * 0.50), (s * 0.50, 0.83, f * 0.10), 0.14, 0.14)
        m.rivet((s * 0.633, 0.34, 0), (s, 0, 0), 0.032)
        m.collar(a, b, (y0 - 0.38) / 1.08, 0.22, 0.31, 0.21)
        m.cyl((s * 0.56, y0, 0), (s * 0.635, y0, 0), 0.145, "iron", n=14, tint=1.1)
        m.cyl((s * 0.62, y0, 0), (s * 0.695, y0, 0), 0.085, "gold", n=12)
        m.beam((s * 0.76, 0.40, 0.0), (s * 0.57, 0.76, 0.0), 0.12, 0.14)
    m.box((0.64, 0.34, 0.40), (0, 0.55, 0.36), "iron", 0.03, taper=(0.94, 0.9), tint=0.92)
    m.box((0.30, 0.30, 0.08), (0.04, 0.55, -0.30), "iron", 0.03)
    m.box((0.32, 0.35, 0.20), (0, 0.195, 0.67), "iron", 0.05, taper=(0.86, 0.9), tint=1.1)
    m.gem((0, 0.215, 0.765), 0.17, 0.23, 0.065, rot=R("X", -4), bezel=0.012)
    for s in (-1, 1):
        m.rivet((s * 0.105, 0.10, 0.77), r=0.018)
    m.part("Drum", (0, y0, 0))
    m.cyl((-0.30, y0, 0), (0.30, y0, 0), 0.285, "iron", n=16, tint=0.75)
    for s in (-1, 1):
        M = frame((s * 0.295, y0, 0), (s * 1.295, y0, 0), (0, 1, 0))
        m.add(ring(0.245, 0.37, 0.075, 24, 0.014), "gold", M)
        m.add(cyl(0.255, 0.05, 16), "iron", M @ T(0, -0.02, 0))
        for i in range(8):
            t = math.radians(45 * i)
            m.rivet((s * 0.332, y0 + 0.308 * math.cos(t), 0.308 * math.sin(t)), (s, 0, 0), 0.024, n=6)
    for k in range(4):
        x = -0.195 + 0.13 * k
        pts = [(x, y0 + 0.355 * math.cos(math.radians(t)), 0.355 * math.sin(math.radians(t))) for t in range(k * 9, k * 9 + 361, 15)]
        m.chain(pts, L=0.205, W=0.125, r=0.030, seg=8, n=5, hint=(1, 0, 0))
    m.part("BrakeLever", (0.25, 0.59, 0.56))
    m.push(T(0.25, 0.59, 0.56))
    m.cyl((0, 0, -0.10), (0, 0, 0.05), 0.075, "iron", n=12, tint=1.1)
    m.rivet((0, 0, 0.05), (0, 0, 1), 0.05)
    d = V(0.62, 0.66, 0.36).normalized()
    m.cyl(d * 0.04, d * 0.2, 0.04, "iron", n=8, tint=1.1)
    m.cyl(d * 0.17, d * 0.44, 0.050, "gold", 0.056, n=10)
    for t in (0.18, 0.31, 0.42):
        m.cyl(d * t, d * (t + 0.045), 0.066, "gold", n=10, c=0.01)
    m.pop()
    m.part("BrakeArc", (0, 0.5, 0.54))
    arc = [(0.40 * math.sin(math.radians(a)), 0.44 + 0.40 * math.cos(math.radians(a))) for a in range(-52, 53, 13)]
    inn = [(0.325 * math.sin(math.radians(a)), 0.44 + 0.325 * math.cos(math.radians(a))) for a in range(52, -53, -13)]
    m.add(extrude(arc + inn, 0.10, 0.012), "gold", T(0, 0, 0.47))
    m.box((0.16, 0.13, 0.13), (-0.27, 0.66, 0.49), "gold", 0.02, rot=R("Z", 20))
    m.rivet((-0.27, 0.66, 0.555), (0, 0, 1), 0.025)
    m.rivet((0, 0.80, 0.52), (0, 0, 1), 0.025)
    m.box((0.195, 0.36, 0.13), (0, 0.555, 0.55), "iron", 0.02, tint=1.1)
    m.rivet((0, 0.55, 0.615), (0, 0, 1), 0.027)
    return m


def spike_trap():
    m = Model("spike_trap", ao_dist=0.5)
    m.part("Base")
    W, D = 2.4, 2.3
    m.box((W - 0.30, 0.69, D - 0.30), (0, 0.345, 0), "stone", 0.02, tint=0.75)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (W / 2 - 0.205), sz * (D / 2 - 0.205)
            m.box((0.41, 0.43, 0.41), (x, 0.215, z), "stone", 0.045, taper=(0.95, 0.95))
            m.box((0.385, 0.31, 0.385), (x, 0.555, z), "stone", 0.06, taper=(0.80, 0.80), tint=1.03)
            m.stud((x, 0.703, z), (0, 1, 0), 0.19, 0.025)
            m.stud((x, 0.25, sz * (D / 2 - 0.005)), (0, 0.04, sz), 0.19, 0.045)
    for k in range(4):                               # 0 truoc, 1 phai, 2 sau, 3 trai
        m.push(R("Y", 90 * k))
        lw, e = (W, D) if k % 2 == 0 else (D, W)
        lw, e = lw - 0.74, e / 2
        for i in range(3):
            m.box((lw / 3 - 0.003, 0.17, 0.34), ((i - 1) * lw / 3, 0.62, e - 0.22), "stone", 0.025, tint=1 - 0.05 * (i % 2))
        if k == 2:
            m.box((lw, 0.36, 0.32), (0, 0.18, e - 0.18), "stone", 0.03)
            m.box((lw, 0.20, 0.30), (0, 0.45, e - 0.18), "stone", 0.03, tint=1.04)
        else:                                        # hoc banh rang + thanh rang
            m.box((lw, 0.14, 0.30), (0, 0.07, e - 0.18), "stone", 0.025)
            m.box((lw, 0.26, 0.2), (0, 0.26, e - 0.20), "wood", 0.01, tint=0.65)
            m.box((lw, 0.16, 0.30), (0, 0.47, e - 0.17), "iron", 0.03, tint=1.02)
            gx = 0 if k == 0 else (-0.44 if k == 1 else 0.44)       # canh ben: banh rang lech ve phia truoc
            u = -1 if k == 3 else 1
            if k:
                poly = [(-0.31, -0.24), (0.27, -0.24), (0.27, 0.0), (0.21, 0.16), (0.05, 0.31), (-0.24, 0.31), (-0.31, 0.22)]
                m.add(extrude([(a * u, b) for a, b in poly], 0.10, 0.03), "iron", T(gx, 0.345, e - 0.085), tint=1.02)
                m.rivet((gx + u * 0.20, 0.555, e - 0.035), r=0.034)
            x0, x1 = (-0.62, 0.62) if k == 0 else sorted((gx + u * 0.18, gx + u * 0.98))
            m.box((x1 - x0, 0.085, 0.07), ((x0 + x1) / 2, 0.225, e - 0.075), "gold", 0.012)
            n = int((x1 - x0) / 0.085)
            for i in range(n):
                x = x0 + (i + 0.5) * (x1 - x0) / n
                m.add(Prim([(-.035, 0, -.02), (.035, 0, -.02), (.035, 0, .02), (-.035, 0, .02), (0, .05, -.012), (0, .05, .012)], [[0, 1, 4], [2, 3, 5], [1, 2, 5, 4], [3, 0, 4, 5]], sm=10, convex=True), "gold", T(x, 0.265, e - 0.07))
            for x in ((-0.61, 0.61) if k == 0 else (gx + u * 1.04,)):
                m.box((0.13, 0.32, 0.08), (x, 0.22, e - 0.045), "gold", 0.018)
                for y in (0.12, 0.32):
                    m.rivet((x, y, e - 0.006), (0, 0, 1), 0.026, n=6)
        m.pop()
    e = D / 2
    poly = [(-0.175, 0), (0.175, 0), (0.175, 0.20), (0, 0.37), (-0.175, 0.20)]
    m.add(extrude(poly, 0.15, 0.03), "iron", T(0, 0.385, e - 0.03), tint=1.1)
    m.gem((0, 0.56, e + 0.045), 0.20, 0.24, 0.065)
    for s in (-1, 1):
        m.box((0.15, 0.17, 0.13), (s * 0.24, 0.50, e - 0.05), "iron", 0.025)
        m.rivet((s * 0.24, 0.49, e + 0.015), r=0.038)
    m.part("Gear_Front", (0, 0.265, e - 0.01))
    m.gear((0, 0.265, e - 0.01), r=0.205, th=0.07, teeth=12)
    for s, n in ((1, "Right"), (-1, "Left")):
        m.part("Gear_" + n, (s * (W / 2 - 0.01), 0.34, 0.44))
        m.gear((s * (W / 2 - 0.01), 0.34, 0.44), (s, 0, 0), r=0.215, th=0.07, teeth=12)
    m.part("Collars")
    P, y = 0.60, 0.68
    for i in range(3):
        for j in range(3):
            q = T((i - 1) * P, y, (j - 1) * P)
            m.add(lathe([(0.29, 0), (0.302, 0.02), (0.302, 0.13), (0.275, 0.165), (0.215, 0.165)], 8, 20, 0.5, [EDGE, 0.86, EDGE, 0.8]), "gold", q)
            for k in range(8):
                t = math.radians(45 * k)
                m.add(dome(0.026, 5, 1), "gold", q @ T(0.281 * math.sin(t), 0.08, 0.281 * math.cos(t)) @ frame((0, 0, 0), (math.sin(t), 0, math.cos(t))))
    m.part("Spikes", (0, 0.68, 0))
    for i in range(3):
        for j in range(3):
            m.add(lathe([(0.232, 0), (0.222, 0.14), (0.0, 0.79)], 8, 12, 0.0, [0.7, 0.86]), "iron", T((i - 1) * P, 0.70, (j - 1) * P), tint=1.12)
    return m


def drawbridge():
    m = Model("drawbridge", ao_dist=0.7)
    m.part("Base")
    W, D = 3.0, 2.3
    base(m, W, D, 0.40, 0.46, 3, 3, 0.30, hb=0.35, gem=False, stud=0.22)
    m.box((0.48, 0.41, 0.2), (0, 0.205, D / 2 - 0.05), "stone", 0.04, taper=(0.92, 0.9), tint=1.05)
    m.gem((0, 0.21, D / 2 + 0.045), 0.23, 0.27, 0.09, rot=R("X", -3), bezel=0.02)
    m.push(R("Y", 180))
    for s in (-1, 1):
        x, z = s * 1.08, -0.58
        m.box((0.80, 0.46, 0.96), (x, 0.23, z + 0.05), "stone", 0.05, taper=(0.94, 0.94))
        m.box((0.71, 0.52, 0.86), (x, 0.64, z), "stone", 0.03, taper=(0.98, 0.98), tint=0.95)
        m.box((0.76, 0.33, 0.92), (x, 0.965, z), "stone", 0.08, taper=(0.90, 0.92), tint=1.05)
        m.box((0.1, 0.40, 0.40), (x + s * 0.33, 0.80, z), "iron", 0.03)
        m.stud((x + s * 0.375, 0.78, z), (s, 0, 0), 0.2, 0.07, hint=(0, 0, 1))
        # gia do rong roc dong
        for q in (-1, 1):
            prof = [(-0.24, 0), (-0.24, 0.12), (-0.17, 0.27), (0, 0.33), (0.17, 0.27), (0.24, 0.12), (0.24, 0)]
            m.add(extrude(prof, 0.075, 0.015), "gold", T(x + q * 0.135, 1.10, z + 0.05) @ R("Y", 90))
            m.rivet((x + q * 0.17, 1.24, z + 0.05), (q, 0, 0), 0.055, "iron", tint=1.2)
        m.box((0.40, 0.05, 0.56), (x, 1.125, z + 0.05), "gold", 0.015)
        m.part("Pulley_" + ("Left" if s > 0 else "Right"), (-x, 1.24, -z - 0.05))
        m.cyl((x - 0.09, 1.24, z + 0.05), (x + 0.09, 1.24, z + 0.05), 0.16, "iron", n=14, tint=1.2)
        m.part("Base")
    hy, hz = 0.60, -0.24
    m.cyl((-0.92, hy, hz), (0.92, hy, hz), 0.115, "iron", n=12)
    for s in (-1, 1):
        m.box((0.2, 0.4, 0.42), (s * 0.79, 0.42, hz), "stone", 0.03)
        m.cyl((s * 0.72, hy, hz), (s * 0.86, hy, hz), 0.19, "iron", n=12, tint=1.05)
    m.part("Bridge", (0, hy, -hz))
    ang = 46
    L, w = 2.5, 1.22
    m.push(T(0, hy, hz) @ R("X", 90 - ang))          # truc Y cuc bo = doc theo van cau, +Z = mat tren? (lat duoi)
    up = -1                                           # mat tren cua van huong -Z cuc bo (ve phia thap)
    n = 5
    for i in range(n):
        m.box((w / n - 0.008, L - 0.1 - 0.03 * (i % 2), 0.10), ((i - 2) * w / n, L / 2 + 0.06, up * 0.10), "wood", 0.014, tint=1 - 0.07 * (i % 2))
    m.box((w - 0.03, L - 0.14, 0.05), (0, L / 2 + 0.06, up * 0.07), "wood", 0.008, tint=0.7)
    for s in (-1, 1):
        m.box((0.12, L, 0.16), (s * (w / 2 - 0.02), L / 2 + 0.04, -up * 0.02), "wood", 0.02, tint=0.82)
        m.cyl((s * 0.50 - 0.09, 0, 0), (s * 0.50 + 0.09, 0, 0), 0.165, "gold", n=12)
        m.box((0.24, 0.28, 0.30), (s * (w / 2 - 0.04), L + 0.04, up * 0.02), "gold", 0.06)
        m.rivet((s * (w / 2 + 0.08), L + 0.04, up * 0.02), (s, 0, 0), 0.055, "iron", tint=1.2)
        m.add(torus(0.085, 0.028, 10, 5), "iron", T(s * (w / 2 + 0.02), L + 0.0, up * 0.2) @ R("Z", 90), tint=1.1)
    m.box((w - 0.2, 0.16, 0.18), (0, L + 0.04, up * 0.03), "wood", 0.025, tint=0.95)
    for i in range(4):
        y = 0.29 + i * 0.555
        m.box((w + 0.06, 0.15, 0.055), (0, y, up * 0.17), "iron", 0.016)
        for k in range(4):
            m.rivet(((k - 1.5) * 0.31, y, up * 0.196), (0, 0, up), 0.034, n=6)
        m.box((w - 0.16, 0.15, 0.13), (0, y + 0.05, -up * 0.03), "wood", 0.02, tint=0.85)
    m.pop()
    M = T(0, hy, hz) @ R("X", 90 - ang)
    for s in (-1, 1):
        n = "Left" if s > 0 else "Right"
        tip = M @ V(s * (w / 2 + 0.02), L - 0.05, up * 0.26)
        m.part("Chain_" + n, (-s * 1.08, 1.4, 0.5))
        m.chain([tip, (s * 1.08, 1.42, -0.48)], L=0.17, W=0.115, r=0.026, seg=8, n=5, sag=0.05)
    m.pop()
    return m


def ballista():
    m = Model("ballista", ao_dist=0.6)
    m.part("Base")
    base(m, 2.2, 1.85, 0.38, 0.41, 3, 3, 0.30, hb=0.34, gem=False, sides=True, stud=0.22)
    for sx in (-1, 1):
        for sz in (-1, 1):
            hh = 0.58 if sz > 0 else 0.68
            m.box((0.50, hh - 0.26, 0.46), (sx * 0.76, (hh + 0.26) / 2, sz * 0.52), "stone", 0.04, taper=(0.90, 0.90))
            m.beam((sx * 0.72, 0.48, sz * 0.50), (sx * 0.22, 1.45, sz * (0.08 if sz > 0 else 0.22)), 0.27, 0.24, hint=(1, 0, 0))
        m.rivet((sx * 0.985, 0.53, -0.52), (sx, 0, 0), 0.05)
        m.box((0.42, 0.28, 0.36), (sx * 0.80, 0.42, 0), "stone", 0.035, taper=(0.9, 0.9), tint=0.95)
    m.box((0.67, 0.30, 0.5), (0, 0.43, 0.58), "stone", 0.04, taper=(0.93, 0.9))
    m.box((0.58, 0.44, 0.5), (0, 0.48, -0.56), "stone", 0.04, taper=(0.93, 0.9))
    m.box((0.46, 1.34, 0.6), (0, 0.78, 0), "iron", 0.04, taper=(0.9, 0.85), tint=0.95)
    m.box((1.16, 1.0, 0.36), (0, 0.70, -0.04), "iron", 0.04, taper=(0.72, 1), tint=0.6)
    m.box((0.3, 1.3, 0.12), (0, 0.82, -0.33), "iron", 0.03, tint=1.1)
    for s in (-1, 1):
        m.box((0.05, 0.85, 0.08), (s * 0.18, 1.0, -0.35), "wood", 0.01)
        m.add(extrude([(-0.24, -0.16), (-0.1, -0.27), (0.12, -0.26), (0.25, -0.12), (0.26, 0.12), (0.1, 0.25), (-0.12, 0.27), (-0.25, 0.14)], 0.52, 0.05), "iron", T(s * 0.48, 1.24, 0))
        m.gear((s * 0.49, 1.25, 0.28), r=0.2, th=0.06, teeth=8, rot=12)
        m.gear((s * 0.49, 1.25, -0.28), (0, 0, -1), r=0.2, th=0.06, teeth=8)
        m.gear((s * 0.665, 0.95, -0.02), (s, 0, 0), r=0.215, th=0.06, teeth=8)
        m.box((0.22, 0.60, 0.46), (s * 0.53, 0.95, -0.02), "iron", 0.09)
        m.box((0.18, 0.5, 0.24), (s * 0.55, 0.66, -0.02), "iron", 0.03)
    plate = [(-0.22, 0), (0.22, 0), (0.22, 0.42), (0.13, 0.66), (-0.13, 0.66), (-0.22, 0.42)]
    m.add(extrude(plate, 0.12, 0.03), "iron", T(0, 0.52, 0.40) @ R("X", -7), tint=1.05)
    outer, inner = plate, inset([Vector(p) for p in plate], 0.055)
    M = T(0, 0.52, 0.47) @ R("X", -7)
    for i in range(6):
        a, b, c, d = plate[i], plate[(i + 1) % 6], inner[(i + 1) % 6], inner[i]
        m.add(extrude([a, b, c, d], 0.05, 0.01), "gold", M)
    m.gem((0, 0.80, 0.445), 0.15, 0.26, 0.07, rot=R("X", -7))
    hy = 1.82
    m.part("Head", (0, hy, 0))
    F = T(0, hy, 0) @ R("X", 90)                     # truc Y cuc bo = +Z
    m.add(lathe([(0, -0.44), (0.32, -0.44), (0.40, -0.38), (0.40, -0.2), (0.45, -0.16), (0.45, 0.2), (0.40, 0.24), (0.40, 0.36), (0.34, 0.42), (0.25, 0.42)], 16, 25, 0.5, [.7, 1, .8, 1, .82, 1, .8, 1, .7]), "iron", F)
    m.add(ring(0.225, 0.31, 0.10, 20, 0.02), "gold", F @ T(0, 0.42, 0))
    m.add(cyl(0.235, 0.05, 16), "iron", F @ T(0, 0.36, 0), tint=0.5)
    m.gem((0, hy, 0.42), 0.36, 0.48, 0.26)
    for a in (0, 90, 180, 270):
        t = math.radians(a)
        q = (0.35 * math.sin(t), hy + 0.35 * math.cos(t), 0.40)
        m.box((0.13, 0.13, 0.11), q, "gold" if a in (0, 180) else "iron", 0.02)
        m.rivet((q[0], q[1], 0.455), (0, 0, 1), 0.032)
    m.box((0.38, 0.38, 0.07), (0, hy, -0.45), "gold", 0.02, rot=R("Z", 45))
    m.box((0.22, 0.22, 0.05), (0, hy, -0.485), "iron", 0.02, rot=R("Z", 45))
    m.box((0.14, 0.14, 0.06), (0, hy, -0.50), "gold", 0.015, rot=R("Z", 45))
    # dai dong giua dau + chop
    for i in range(7):
        t = math.radians(-54 + 18 * i)
        m.box((0.17, 0.05, 0.26), (0.0 + 0.47 * math.sin(t), hy + 0.47 * math.cos(t), 0.02), "gold", 0.012, rot=R("Z", -math.degrees(t)))
    m.box((0.74, 0.34, 0.56), (0, hy + 0.32, 0.0), "iron", 0.11)
    m.add(extrude([(-0.13, -0.04), (0.13, -0.04), (0.16, 0.10), (0.07, 0.17), (0, 0.27), (-0.07, 0.17), (-0.16, 0.10)], 0.42, 0.03), "gold", T(0, hy + 0.44, 0.0))
    m.rivet((0, hy + 0.55, 0.19), (0, 0, 1), 0.045)
    for s, n in ((1, "Right"), (-1, "Left")):
        m.part("Arm_" + n, (s * 0.40, hy + 0.1, 0), "Head")
        cen = [(0.36, 0.20), (0.55, 0.25), (0.75, 0.21), (0.94, 0.09), (1.09, -0.07), (1.20, -0.20)]
        wd = [0.17, 0.165, 0.15, 0.135, 0.115, 0.09]
        up, lo = [], []
        for i, (x, y) in enumerate(cen):
            a, b = cen[max(i - 1, 0)], cen[min(i + 1, 5)]
            t = Vector((b[0] - a[0], b[1] - a[1])).normalized(); nn = Vector((-t.y, t.x))
            up.append(Vector((x, y)) + nn * wd[i]); lo.append(Vector((x, y)) - nn * wd[i])
        G = T(0, hy, 0) @ S(s, 1, 1)
        for i in range(5):
            m.add(extrude([lo[i], lo[i + 1], up[i + 1], up[i]], 0.25 - 0.015 * i, 0.018), "iron", G)
            q = [up[i] - (up[i] - lo[i]) * 0.12, up[i + 1] - (up[i + 1] - lo[i + 1]) * 0.12, up[i + 1] + (up[i + 1] - lo[i + 1]) * 0.12, up[i] + (up[i] - lo[i]) * 0.12]
            m.add(extrude(q, 0.32 - 0.015 * i, 0.018), "gold", G)
            if i % 2 == 0:
                c = (up[i] + up[i + 1]) / 2 + (up[i] - lo[i]) * 0.12
                nn = (up[i] - lo[i]).normalized()
                m.add(dome(0.038, 6, 2), "gold", G @ frame((c.x, c.y, 0), (c.x + nn.x, c.y + nn.y, 0)))
        curl = [(0.98, -0.315), (1.10, -0.335), (1.22, -0.27), (1.335, -0.14), (1.385, 0.0), (1.385, 0.09), (1.30, 0.115), (1.205, 0.105), (1.195, 0.01), (1.255, -0.03), (1.30, 0.01)]
        m.add(tube([(x, y, 0) for x, y in curl], [(0.056, 0.17)] * 9 + [(0.04, 0.165)] * 2, 8, 32, 7, hint=(0, 1, 0)), "gold", G)
    return m


def holding_cage():
    m = Model("holding_cage", ao_dist=0.8)
    m.part("Base")
    zp, wy, wz = -0.30, 2.456, 0.30
    base(m, 2.4, 1.86, 0.32, 0.42, hb=0.26, floor=0.24, gem=False, stud=0.18)
    gemblock(m, (0, 0, 0.74), 0.30)
    m.box((2.0, 0.12, 0.9), (0, 0.27, zp - 0.1), "stone", 0.03, tint=0.9)
    aframe(m, 0.71, 0.55, zp, 2.68, (0.24, 0.30), 0.29, (wy, wz), (1.97, 2.46), 1.21)
    m.part("Pulley", (0, wy, wz))
    m.wheel((0, wy, wz), r=0.35, w=0.34, n=20)
    m.cyl((-0.40, wy, wz), (0.40, wy, wz), 0.055, "iron", n=8)
    cy, cz, h, hv = 1.075, 0.52, 0.475, 0.365           # tam goc dong: nua rong, nua cao
    m.part("Cage", (0, cy, cz))
    for a in (-1, 1):
        for b in (-1, 1):
            m.box((0.125, 2 * hv, 0.125), (a * h, cy, cz + b * h), "iron", 0.022, tint=1.05)
            m.box((2 * h, 0.13, 0.125), (0, cy + a * hv, cz + b * h), "iron", 0.022, tint=1.05)
            m.box((0.125, 0.13, 2 * h), (b * h, cy + a * hv, cz), "iron", 0.022, tint=1.05)
            for c in (-1, 1):
                q = (a * h, cy + c * hv, cz + b * h)
                m.box((0.215, 0.205, 0.215), q, "gold", 0.045)
                m.rivet((q[0], q[1], q[2] + b * 0.106), (0, 0, b), 0.036)
                m.rivet((q[0] + a * 0.106, q[1], q[2]), (a, 0, 0), 0.036)
            m.add(torus(0.075, 0.026, 10, 5), "gold", T(a * h, cy + hv + 0.15, cz + b * h) @ R("Y", 45 * a * b) @ R("X", 90))
        for i in range(3):
            x = (i - 1) * 0.19
            m.box((0.085, 2 * hv, 0.085), (x, cy, cz + a * h), "iron", 0.014)
            m.box((0.085, 2 * hv, 0.085), (a * h, cy, cz + x), "iron", 0.014)
    for i in range(6):
        m.box((0.145, 0.06, 2 * h - 0.06), (-0.375 + 0.15 * i, cy - hv, cz), "iron", 0.012, tint=0.9)
    m.part("Lock", (0, 0.78, cz + h + 0.08), "Cage")
    lz = cz + h + 0.10
    m.add(extrude([(-0.14, -0.12), (-0.08, -0.18), (0.08, -0.18), (0.14, -0.12), (0.14, 0.14), (-0.14, 0.14)], 0.11, 0.02), "iron", T(0, 0.78, lz), tint=1.1)
    m.box((0.31, 0.13, 0.13), (0, 0.91, lz), "gold", 0.03)
    m.add(lathe([(0, 0), (0.095, 0), (0.08, 0.025), (0, 0.035)], 14, 40), "teal_glow", T(0, 0.765, lz + 0.05) @ R("X", 90))
    m.add(cyl(0.022, 0.02, 8, 0.004), "dark", T(0, 0.785, lz + 0.072) @ R("X", 90), tint=0.4)
    m.box((0.022, 0.07, 0.02), (0, 0.745, lz + 0.082), "dark", 0.004, tint=0.4)
    m.part("Chains", (0, wy, wz))
    for a in (-1, 1):
        for b, top in ((1, (0.05, 2.28, 0.63)), (-1, (0.05, 2.12, 0.24))):
            m.chain([(a * h, cy + hv + 0.19, cz + b * h), (a * top[0], top[1], top[2])], L=0.225, W=0.16, r=0.037, seg=8, n=5, start=a > 0)
    m.chain([(0, 2.26, 0.63)] + [(0, wy + 0.33 * math.sin(math.radians(t)), wz + 0.33 * math.cos(math.radians(t))) for t in range(0, 185, 20)] + [(0, 2.12, 0.10)], L=0.225, W=0.16, r=0.037, seg=8, n=5)
    return m


def stone_launcher():
    m = Model("stone_launcher", ao_dist=0.7)
    m.part("Base")
    W, D, py = 2.4, 2.8, 1.83
    base(m, W, D, 0.40, 0.47, hb=0.33, floor=0.30, gem=False, stud=0.2, step=(0.40, 0.62, 0.10))
    m.box((0.40, 0.36, 0.24), (0, 0.27, D / 2 - 0.05), "iron", 0.05, taper=(0.86, 0.86), tint=1.1)
    m.gem((0, 0.29, D / 2 + 0.06), 0.19, 0.25, 0.08, rot=R("X", -5), bezel=0.014)
    for sx in (-1, 1):
        for sz in (-1, 1):
            a, b = (sx * 0.84, 0.42, sz * 0.72), (sx * 0.15, py - 0.03, sz * 0.05)
            m.beam(a, b, 0.25, 0.26, c=0.03)
            m.box((0.46, 0.22, 0.46), (sx * 0.86, 0.42, sz * 0.74), "stone", 0.045, taper=(0.86, 0.86))
            m.rivet((sx * 1.065, 0.42, sz * 0.74), (sx, 0, 0), 0.035)
            m.collar(a, b, 0.47, 0.33, 0.34, 0.22, c=0.03)
        m.box((0.24, 0.20, 0.44), (sx * 0.20, py, 0), "iron", 0.05)
        m.cyl((sx * 0.29, py, 0), (sx * 0.36, py, 0), 0.15, "gold", n=16)
        m.rivet((sx * 0.355, py, 0), (sx, 0, 0), 0.065, "iron", tint=1.25)
        m.box((0.24, 0.42, 1.7), (sx * 0.50, 0.50, -0.05), "stone", 0.04, tint=0.92)
        m.box((0.23, 0.50, 0.40), (sx * 0.46, 0.66, 0.97), "iron", 0.05, taper=(0.86, 0.7))
    m.box((0.9, 0.2, 0.7), (0, 0.38, 0.95), "stone", 0.03, tint=0.8)
    m.box((0.76, 0.46, 0.10), (0, 0.52, 0.66), "stone", 0.02, tint=0.6)      # vach toi sau tang xich, bit khe nhin xuyen
    zw, yw = 0.98, 0.75
    m.part("Winch", (0, yw, zw))
    m.cyl((-0.36, yw, zw), (0.36, yw, zw), 0.13, "iron", n=12, tint=0.8)
    for s in (-1, 1):
        M = frame((s * 0.275, yw, zw), (s * 1.275, yw, zw), (0, 1, 0))
        m.add(cyl(0.285, 0.12, 20, 0.02), "gold", M @ T(0, -0.06, 0))
        m.add(cyl(0.13, 0.14, 12), "gold", M @ T(0, -0.03, 0))
        m.cyl((s * 0.38, yw, zw), (s * 0.60, yw, zw), 0.07, "iron", n=10)
    for k in range(3):
        x = -0.13 + 0.13 * k
        m.chain([(x, yw + 0.185 * math.cos(math.radians(t)), zw + 0.185 * math.sin(math.radians(t))) for t in range(0, 361, 24)], L=0.18, W=0.125, r=0.030, seg=8, n=5)
    m.part("Arm", (0, py, 0))
    tip = V(0, 2.46, -1.05)
    d = (tip - V(0, py, 0)).normalized()
    m.beam(V(0, py, 0) - d * 0.1, tip, 0.25, 0.24, c=0.03)
    m.box((0.27, 0.44, 0.42), (0, py + 0.03, 0), "iron", 0.07, tint=1.05)
    m.cyl((0, py, 0.17), (0, py, 0.25), 0.145, "gold", n=16)
    m.rivet((0, py, 0.245), (0, 0, 1), 0.06, "iron", tint=1.25)
    m.collar(V(0, py, 0), tip, 0.60, 0.32, 0.32, 0.22, c=0.03)
    m.add(torus(0.075, 0.028, 10, 5), "iron", T(0, 2.02, -0.74) @ R("Z", 90), tint=1.1)
    C = T(0, 2.66, -1.27) @ R("X", 16)
    m.add(lathe([(0, -0.40), (0.17, -0.37), (0.30, -0.28), (0.385, -0.14), (0.415, 0.0), (0.38, 0.05), (0.32, -0.04)], 18, 45), "iron", C)
    m.add(ring(0.375, 0.465, 0.17, 24, 0.02), "gold", C @ T(0, 0.01, 0))
    for i in range(10):
        t = 2 * math.pi * i / 10
        m.add(dome(0.036, 6, 2), "gold", C @ T(0.46 * math.sin(t), 0.01, 0.46 * math.cos(t)) @ frame((0, 0, 0), (math.sin(t), 0, math.cos(t))))
    m.part("Boulder", tuple(C @ V(0, 0.09, 0)))
    b = ball(10, 7)
    r = random.Random(4)
    for p in b.v:
        p *= 0.345 * (0.95 + 0.08 * r.random())
    b.sm = 0.15; b.uv = None; b.shade = [0.78 + 0.22 * r.random() for _ in b.f]
    m.add(b, "stone_light", C @ T(0, 0.08, 0))
    cy, cz = 1.25, -0.81
    m.part("Counterweight", (0, 2.02, -0.74))
    m.box((0.70, 0.62, 0.70), (0, cy, cz), "iron", 0.13)
    for a in (-1, 1):
        for c in (-1, 1):
            m.box((0.24, 0.67, 0.24), (a * 0.25, cy, cz + c * 0.25), "gold", 0.085)
            for y in (-0.2, 0.2):
                m.rivet((a * 0.25, cy + y, cz + c * 0.368), (0, 0, c), 0.026, n=6)
                m.rivet((a * 0.368, cy + y, cz + c * 0.25), (a, 0, 0), 0.026, n=6)
    for w, dd in ((0.24, 0.78), (0.78, 0.24)):
        m.box((w, 0.69, dd), (0, cy, cz), "iron", 0.03, tint=1.06)
    for f in (-1, 1):
        for y in (-0.22, 0, 0.22):
            m.rivet((0, cy + y, cz + f * 0.388), (0, 0, f), 0.03, n=6)
            m.rivet((f * 0.388, cy + y, cz), (f, 0, 0), 0.03, n=6)
    m.box((0.46, 0.10, 0.46), (0, cy + 0.37, cz), "iron", 0.03, tint=1.1)
    m.add(torus(0.105, 0.032, 14, 6), "iron", T(0, cy + 0.49, cz) @ R("Y", 90) @ R("X", 90), tint=1.15)
    m.chain([(0, cy + 0.57, cz), (0, 2.02, -0.74)], L=0.24, W=0.16, r=0.036, seg=8, n=5)
    m.part("Chain", (0, py, 0.25))
    m.chain([(0, py - 0.06, 0.29), (0, yw + 0.18, zw + 0.04)], L=0.21, W=0.145, r=0.032, seg=8, n=5, sag=0.03)
    return m


ASSETS = {
    "counterweight_hammer": ("traps", counterweight_hammer), "spike_trap": ("traps", spike_trap),
    "drawbridge": ("traps", drawbridge), "ballista": ("traps", ballista), "holding_cage": ("traps", holding_cage),
    "stone_launcher": ("traps", stone_launcher), "paired_balance_platform": ("mechanisms", paired_balance_platform),
    "brake_winch": ("mechanisms", brake_winch), "chain_link": ("mechanisms", chain_link),
}
