"""Bo phan nguoi dung chung cho hero: dau, tai, mui, ban tay du ngon, lon toc cong, giay. Moi thu la khoi that, tron tru sau khi forge.py lam min.
Don vi tren mat la `e` = nua khoang cach hai mat (do tu tranh). Mat, long may, mieng do faces.py ve net roi in len khoi dau."""
import math
import random
from core import *

SIDE = {1: "Left", -1: "Right"}
rad = math.radians


def spline(pts, n):
    """Duong cong Catmull-Rom di qua cac diem."""
    P = [V(p) for p in pts]; P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]; out = []
    k = len(P) - 3
    for i in range(n + 1):
        t = i / n * k; j = min(int(t), k - 1); t -= j; a, b, c, d = P[j:j + 4]
        out.append(((b * 2) + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t ** 3) / 2)
    return out


def lerps(v, t):
    t *= len(v) - 1; i = min(int(t), len(v) - 2)
    return v[i] + (v[i + 1] - v[i]) * (t - i)


def limb_(pts, rads, n=10, k=8, flat=1.0, p=2.0, hint=(1, 0, 0), ends=(1, 1), sm=180):
    """Ong cong hai dau tron. rads: day ban kinh rai deu theo duong; flat: ti le be day / be rong."""
    P = spline(pts, k) if len(pts) > 2 or k > 1 else [V(q) for q in pts]
    R_ = [lerps(rads, i / (len(P) - 1)) for i in range(len(P))]
    a, b = (P[0] - P[1]).normalized(), (P[-1] - P[-2]).normalized()
    if ends[0]:
        r = R_[0] * min(1, flat * 1.2); P = [P[0] + a * r * .80, P[0] + a * r * .45] + P; R_ = [R_[0] * .42, R_[0] * .82] + R_
    if ends[1]:
        r = R_[-1] * min(1, flat * 1.2); P = P + [P[-1] + b * r * .45, P[-1] + b * r * .80]; R_ = R_ + [R_[-1] * .82, R_[-1] * .42]
    return tube(P, R_, n, sm, p, flat, hint)


def tuft(m, pts, w, mat="hair", flat=.55, tint=1.0, n=10, k=6, hint=(1, 0, 0), prof=(.60, .98, 1.12, 1.08, .88, .52, .05), p=1.75):
    """Mot lon toc: thon dan ve ngon, luon theo cac diem."""
    P = spline(pts, k); R_ = [w * lerps(prof, i / k) for i in range(k + 1)]; q = tube(P, R_, n, 180, p, flat, hint)
    for i, c in enumerate(P):                            # ranh soi toc chay doc lon
        for j in range(n):
            v = q.v[i * n + j]; q.v[i * n + j] = c + (v - c) * (1.0 + (.13 if j % 2 else -.10) * min(1, 2.2 * (1 - i / k)))
    m.add(q, mat, tint=tint)


def around(C, R0, az, el, q=1.0):
    return V(C) + V(math.cos(rad(el)) * math.sin(rad(az)) * R0[0], math.sin(rad(el)) * R0[1], math.cos(rad(el)) * math.cos(rad(az)) * R0[2]) * q


def mane(m, C, R0, rows, seed=3, mat="hair", front=.45, tint=(.9, 1.12), flip=.0, skip=None):
    """Toc nhieu lon quanh dau. rows: (goc cao dau, goc cao cuoi, so lon, be rong, do vuon ra, do hat len, lech)."""
    rnd = random.Random(seed)
    for a, b, cnt, w, out, up, off in rows:
        for i in range(cnt):
            az = 360 * (i + off) / cnt + rnd.uniform(-6, 6)
            if (math.cos(rad(az)) > front and a < 65) or (skip and skip(az, a)):
                continue
            tw = rnd.uniform(-16, 16) + flip * math.copysign(1, math.sin(rad(az))); o = out * rnd.uniform(.92, 1.10)
            q = [around(C, R0, az, a, .93), around(C, R0, az + tw * .25, a + (b - a) * .35, 1.08), around(C, R0, az + tw * .6, a + (b - a) * .72, 1.0 + (o - 1) * .62), around(C, R0, az + tw, b, o) + V(0, up, 0)]
            tuft(m, q, w * rnd.uniform(.92, 1.08), mat, tint=rnd.uniform(*tint), hint=(math.cos(rad(az)), 0, -math.sin(rad(az))))


def face(m, y, e, z=0.0, girl=False, skin="skin", wide=1.0, jaw=1.0, nose=1.0, ears=True, neck=None, brow="hair", x=0.0, top=1.0, back=1.0):
    """Khoi dau: so + ham + ma + mui + tai + co. y = hang mat."""
    m.bone = "Head"
    j = jaw * (.93 if girl else 1.0)
    #        cao    rong          truoc  sau
    rows = [(-3.12, .86 * j,      1.62,  .55), (-2.86, 1.26 * j,  1.90,  .10), (-2.42, 1.78 * j, 2.06, -.45), (-1.75, 2.18 * (j + 1) / 2, 2.14, -1.45), (-.95, 2.28, 2.16, -2.45), (-.1, 2.36, 2.10, -2.95),
            (.8, 2.36, 2.12, -3.10), (1.7, 2.20, 1.98, -2.95), (2.6, 1.70, 1.48, -2.40), (3.15, 1.0, .75, -1.7), (3.28, .35, .1, -1.0)]
    rows = [(h * top if h > 0 else h, w, f, b * back) for h, w, f, b in rows]
    if girl:
        rows[0] = (-2.85, .50, 1.62, .75); rows[1] = (-2.68, .92, 1.86, .30); rows[2] = (-2.25, 1.42, 2.04, -.35); rows[3] = (-1.6, 1.90, 2.12, -1.35)
    m.add(loft([((x, y + h * e, z + (f + b) / 2 * e), (w * wide * e, 0, 0), (0, 0, (f - b) / 2 * e), 2.25) for h, w, f, b in rows], 22, 180), skin, ao=.55, free=True); m.tag("skull")
    r = neck or (.95 if girl else 1.35) * e
    m.add(tube([(x, y - 4.2 * e, z - .55 * e), (x, y - 2.9 * e, z - .3 * e), (x, y - 1.6 * e, z - .2 * e)], [r * 1.15, r, r], 12, 180), skin, tint=.93)
    k = nose * (.72 if girl else 1.0)
    m.add(limb_([(x, y - (.05 if not girl else .40) * e, z + (1.98 if not girl else 2.0) * e), (x, y - .48 * e, z + 2.12 * e), (x, y - .88 * e, z + (2.14 + .14 * k) * e)], [.15 * e * k, .22 * e * k, .36 * e * k], 10, 4, .85), skin, tint=1.03, free=True); m.tag("nose")
    if not girl:
        for s in (1, -1):
            m.ball((x + s * .32 * e * k, y - .94 * e, z + 2.10 * e), (.18 * e * k, .16 * e * k, .19 * e * k), skin, 8, 6)
    for s in (1, -1):
        if ears:
            q = T(x + s * 2.52 * e * wide, y - .45 * e, z - 1.50 * e) @ R("Y", 30 * s) @ R("Z", -9 * s)
            m.add(ball(12, 8), skin, q @ S(.30 * e, .95 * e, .70 * e)); m.add(ball(10, 6), skin, q @ T(s * .17 * e, .05 * e, .12 * e) @ S(.15 * e, .60 * e, .40 * e), tint=(.86, .70, .66))
        c = (x + s * e, y, z + 1.98 * e)                 # khoi danh dau cho paint.py can chinh; forge.py se bo
        m.add(ball(10, 4), "linen", T(*c) @ S(.58 * e, .46 * e, .10 * e), free=True); m.tag("eye" + ("L" if s > 0 else "R"))
        m.add(ball(8, 4), "dark", T(c[0], c[1], c[2] + .05 * e) @ S(.38 * e, .42 * e, .10 * e), free=True); m.tag("drop")
        m.add(limb_([(x + s * .42 * e, y + .72 * e, z + 2.04 * e), (x + s * 1.0 * e, y + .92 * e, z + 1.98 * e), (x + s * 1.62 * e, y + .80 * e, z + 1.75 * e)], [.17 * e, .17 * e, .08 * e], 6, 3, .4, hint=(0, 1, 0)), brow, free=True); m.tag("drop")
    m.bone = None


def hand5(m, s, p, k, mat, d=(.24, -1, .10), wide=.88, curl=1.0, palm=None, tint=1.0, wrist=None):
    """Ban tay kieu hoat hinh: mu ban tay day va rong, bon ngon ngan map khep sat, cup vao trong; ngon cai o phia truoc.
    k = tu co tay toi dau ngon, wide = be ngang / k, wrist = ban kinh co tay, palm = vat lieu long tay (gang ho ngon)."""
    m.bone = SIDE[s] + "Hand"
    d = V(d[0] * s, d[1], d[2]).normalized(); m.push(frame(p, V(p) + d, (0, 0, 1)))
    iw = 1 if (m.xf[-1].to_3x3() @ V(0, 0, 1)).x * s < 0 else -1      # phia long ban tay
    pm = palm or mat; W = wide * k; w0 = (wrist or W * .30)
    rows = [(-.10, w0, w0 * .92, 0), (.02, max(w0 * 1.02, W * .34), max(w0 * .94, W * .22), 0), (.14, W * .455, W * .245, 0), (.28, W * .505, W * .255, .005), (.42, W * .505, W * .235, .012), (.53, W * .46, W * .18, .03)]
    m.add(loft([((0, y * k, iw * z * k), (a, 0, 0), (0, 0, b), 2.45) for y, a, b, z in rows], 18, 180), pm, tint=tint); g = "fuse" + "RL"[s > 0]; m.tag(g if pm == mat else g + "p")
    r = W * .137
    for i, L in enumerate((.90, 1.0, .97, .84)):               # tro (ra truoc) -> ut
        x = (.365 - .243 * i) * W; q = V(x, .43 * k, iw * .005 * k); P = [q]; a = 6 * curl
        for f, da in ((.40, 16), (.32, 28), (.28, 24)):
            a += da * curl; q = q + V(0, math.cos(rad(a)) * .66 * L * k * f, iw * math.sin(rad(a)) * .66 * L * k * f); P.append(q)
        if palm:
            m.add(limb_([P[0] - V(0, .06 * k, 0), P[0].lerp(P[1], .75)], [r * 1.26, r * 1.24], 12, 2), pm, tint=tint); m.tag(g + "p")
        m.add(limb_(P, [r, r * 1.06, r * 1.02, r * .88], 12, 7), mat); m.tag(g) if pm == mat else None
    P = [V(.25 * W, .06 * k, iw * .06 * W), V(.43 * W, .22 * k, iw * .20 * W), V(.43 * W, .37 * k, iw * .30 * W), V(.38 * W, .47 * k, iw * .36 * W)]
    m.add(limb_(P, [r * 1.10, r * 1.18, r * 1.08, r * .92], 12, 7), mat); m.tag(g) if pm == mat else None
    if palm:
        m.add(limb_(P[:2], [r * 1.24, r * 1.30], 12, 3), pm, tint=tint); m.tag(g + "p")
    m.pop(); m.bone = None


def boot2(m, s, x, w, L, h, mat, sole, cap=None, z=.02, turn=7, sh=.045, shaft=None, tint=1.0, tread=True, trim=None):
    """Ung: de day co khia, mu tron, mui giap om sat, co ung."""
    m.bone = SIDE[s] + "Foot"; m.push(T(x, 0, z) @ R("Y", turn * s))
    out = [(.36, -.47), (.46, -.36), (.45, -.05), (.52, .22), (.47, .40), (.30, .52), (0, .55)]
    p = [(a * w, b * L) for a, b in out] + [(-a * w, b * L) for a, b in out[-2::-1]]
    m.add(extrude(p, sh, min(.014, sh * .3)), sole, T(0, sh / 2, 0) @ R("X", 90))
    if tread:
        for q in (-.30, .02, .33):
            for sx in (1, -1):
                m.box((.05 * w, sh * .55, .13 * L), (sx * w * (.485 if q > .2 else .455), sh * .42, q * L), sole, .004, tint=.72)
    rows = [(sh * .9, .47, .49, .035), (sh + h * .16, .49, .495, .035), (sh + h * .42, .465, .455, .02), (sh + h * .66, .40, .36, -.04), (sh + h * .86, .34, .27, -.11), (sh + h * 1.02, .32, .245, -.14)]
    m.add(loft([((0, yy, c * L), (a * w, 0, 0), (0, 0, b * L), 2.5) for yy, a, b, c in rows], 18, 180, (False, True)), mat, tint=tint)
    if cap:
        k = lambda g: [(sh * .95, .495 + g, .20, .335 + g * .5), (sh + h * .20, .515 + g, .215, .335 + g * .5), (sh + h * .40, .475 + g, .195, .315 + g * .4), (sh + h * .56, .37 + g, .14, .275 + g * .3), (sh + h * .63, .22, .08, .25)]
        m.add(loft([((0, yy, c * L), (a * w, 0, 0), (0, 0, b * L), 2.7) for yy, a, b, c in k(.012)], 16, 60, (False, True)), cap)
        if trim:
            for sx in (1, -1):
                m.rivet((sx * w * .33, sh + h * .30, L * .50), (sx * .5, .2, 1), w * .06, trim, 8)
    if shaft:
        r, y0, y1 = shaft
        m.add(limb_([(0, y0, -.13 * L), (0, (y0 + y1) / 2, -.13 * L), (0, y1, -.13 * L)], [r, r * 1.02, r * 1.05], 14, 3, ends=(0, 0), sm=70), mat, tint=tint * .95)
    m.pop(); m.bone = None


def panel(m, fn, mat, nu=6, nv=5, th=.022, rim=None, rw=.03, rt=.008, bone=None, tint=1.0, stitch=None, sides="lrb"):
    """Manh da/vai cong co vien day: fn(u, v) voi v = 0 o tren. rim = vat lieu vien, stitch = vat lieu duong may."""
    if bone:
        m.bone = bone
    m.add(sheet(fn, nu, nv, th, 60), mat, tint=tint)
    n = lambda u, v: ((V(fn(min(u + .02, 1), v)) - V(fn(max(u - .02, 0), v))).cross(V(fn(u, min(v + .02, 1))) - V(fn(u, max(v - .02, 0))))).normalized()
    c = V(fn(.5, .5)); sg = 1 if n(.5, .5).dot(V(c.x, 0, c.z)) > 0 else -1
    edge = {"l": [(0, i / 5) for i in range(6)], "r": [(1, i / 5) for i in range(6)], "b": [(i / 6, 1) for i in range(7)], "t": [(i / 6, 0) for i in range(7)]}
    for q in sides:
        if rim:
            P = [V(fn(*w)) + n(*w) * sg * th * .3 for w in edge[q]]
            m.add(tube(spline(P, 8), [(rw / 2, th * .5 + rt)] * 9, 6, 60, 3, hint=tuple(P[1] - P[0]) if False else tuple((V(fn(.5, .5)) - P[len(P) // 2]).normalized())), rim, tint=1.38)
        if stitch:
            ins = {"l": lambda w: (.07, .05 + w[1] * .88), "r": lambda w: (.93, .05 + w[1] * .88), "b": lambda w: (.07 + w[0] * .86, .93), "t": lambda w: (.07 + w[0] * .86, .06)}[q]
            P = [V(fn(*ins(w))) + n(*ins(w)) * sg * th * .5 for w in edge[q]]; L = sum((b - a).length for a, b in zip(P, P[1:])); k = max(3, int(L / .034)); Q = spline(P, k * 2)
            for i in range(0, 2 * k, 2):
                m.add(limb_([Q[i], Q[i + 1]], [.0036, .0036], 5, 1), stitch)
    if bone:
        m.bone = None


def buckle(m, M, w, h, t=.018, mat="gold", d=.022, pin=True):
    """Khoa that lung co khung bo tron va chot giua."""
    o8 = lambda a, b, c: [(a - c, -b), (a, -b + c), (a, b - c), (a - c, b), (-a + c, b), (-a, b - c), (-a, -b + c), (-a + c, -b)]
    A_, B_ = o8(w / 2, h / 2, t * .8), o8(w / 2 - t, h / 2 - t, t * .35)
    v = [(x, y, z) for z in (-d / 2, d / 2 - .004) for x, y in A_] + [(x * .97, y * .97, d / 2) for x, y in A_] + [(x, y, z) for z in (-d / 2, d / 2) for x, y in B_]; k = len(A_); f = []
    for i in range(k):
        j = (i + 1) % k
        f += [[i, j, k + j, k + i], [k + i, k + j, 2 * k + j, 2 * k + i], [2 * k + i, 2 * k + j, 4 * k + j, 4 * k + i], [4 * k + i, 4 * k + j, 3 * k + j, 3 * k + i], [3 * k + i, 3 * k + j, j, i]]
    m.add(Prim(v, f, None, None, 32), mat, M)
    if pin:
        m.add(limb_([(-w / 2 + t / 2, 0, d * .5), (w * .12, 0, d * .55)], [t * .38, t * .30], 6, 1), mat, M, tint=1.1)


def poly_area(p):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(p, p[1:] + p[:1])) / 2


def girdle(m, y, h, rx, rz, mat, z0=0.0, bone="Hips", th=.018, n=20, p=2.4, tint=1.0, lip=None):
    """That lung: vong day co mep bo tron."""
    m.bone = bone
    m.add(bodyloft([(y - h / 2, rx * .95, rz * .95, z0), (y - h / 2, rx + th * .5, rz + th * .5, z0), (y - h * .36, rx + th, rz + th, z0), (y + h * .36, rx + th, rz + th, z0), (y + h / 2, rx + th * .5, rz + th * .5, z0), (y + h / 2, rx * .95, rz * .95, z0)], n, 50, p, (False, False)), mat, tint=tint)
    if lip:
        for q in (-1, 1):
            m.add(bodyloft([(y + q * h * .42 - .006, rx + th, rz + th, z0), (y + q * h * .42 - .006, rx + th * 1.45, rz + th * 1.45, z0), (y + q * h * .42 + .006, rx + th * 1.45, rz + th * 1.45, z0), (y + q * h * .42 + .006, rx + th, rz + th, z0)], n, 50, p, (False, False)), lip)
    m.bone = None


def neckerchief(m, y, r, mat, z=0.0, tip=.12, back=.0, h=.10, neck=.62, folds=3, th=.022, seed=0.0, n=36, k=10, flat=1.0, x=0.0):
    """Khan quan co mot tam lien. y = tam cua vong khan, r = ban kinh ngoai, h = cao vong; mep duoi nhon ra truoc (tip) va sau (back)."""
    m.bone = "Chest"; P = []
    prof = [(neck, .30), (neck * 1.06, .50), (.80, .56), (.94, .40), (1.0, .12), (1.0, -.12), (.97, -.32), (.93, -.50)]      # (ti le ban kinh, ti le cao)
    for j in range(k + 1):
        v = j / k
        for i in range(n):
            a = 2 * math.pi * i / n; d = abs((a + math.pi) % (2 * math.pi) - math.pi); f, b = max(0, 1 - d / 1.05) ** 1.05, max(0, 1 - (math.pi - d) / 1.15) ** 1.05
            q, w = lerps([x_[0] for x_ in prof], v), lerps([x_[1] for x_ in prof], v); g = max(0, v - .45) / .55
            fold = math.sin(2 * math.pi * folds * (v * .80 + .34 * min(d, math.pi - d)) + seed) * .085 * min(1, 3 * v) * (1 - .35 * v)
            R0 = r * (q + fold) * (1 - .16 * g * (f + b))
            P.append(V(R0 * math.sin(a) + x, y + h * w - (tip * f + back * b) * g ** 1.1 + .012 * math.cos(2 * a), R0 * flat * math.cos(a) + z))
    c = lambda q: V(q.x - x, 0, q.z - z).normalized()
    v_ = P + [q - c(q) * th for q in P]; o = len(P); f_ = []
    for j in range(k):
        for i in range(n):
            a, b, c_, d = j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i
            f_ += [[d, c_, b, a], [o + a, o + b, o + c_, o + d]]
    for i in range(n):
        q = (i + 1) % n; e = k * n
        f_ += [[i, q, o + q, o + i], [o + e + i, o + e + q, e + q, e + i]]
    m.add(Prim(v_, f_, None, None, 180), mat); m.bone = None


def wrench(m, M, L, mat="iron", tint=1.5):
    """Co le hai mo."""
    m.add(limb_([(0, 0, 0), (0, L * .66, 0)], [L * .075, L * .085], 8, 1, .6), mat, M, tint=tint)
    w = L * .20
    m.add(extrude([(-w * .55, -w * .8), (w * .55, -w * .8), (w * 1.05, -w * .1), (w * 1.0, w * .75), (w * .5, w * 1.1), (w * .42, w * .25), (-w * .42, w * .25), (-w * .5, w * 1.1), (-w * 1.0, w * .75), (-w * 1.05, -w * .1)], w * .5, w * .1), mat, M @ T(0, L * .78, 0), tint=tint)


def girl_hair(m, Y, e, z, mat="hair", part=.3, flick=1.0, back=1.0, seed=2, side=True):
    """Toc re ngoi om dau: chom phu, hai mai uon ra ngoai, gay day."""
    m.bone = "Head"; q = lambda *P: [(x * e, Y + y * e, z + d * e) for x, y, d in P]
    C = (0, Y + 1.0 * e, z - .60 * e); r = (2.58 * e, 2.62 * e, 2.95 * e)
    m.add(dome(1, 20, 8, -34, 90, 180), mat, T(0, Y + 1.12 * e, z - 1.15 * e) @ R("X", -52) @ S(2.66 * e, 3.15 * e, 2.90 * e), tint=.80)
    mane(m, C, r, ((20, -46, 9, 1.35 * e, 1.06 * back, 0, .5), (54, 2, 8, 1.55 * e, 1.05 * back, 0, 0)), seed, mat, front=-.05, flip=0)
    k = part
    for w, t, *P in ((1.10, 1.0, (k, 3.45, .5), (k - 1.3, 3.2, 1.7), (-2.15, 1.9, 1.9), (-2.62, .3, 1.35), (-2.62, -.8, 1.1), (-2.7 - .75 * flick, -1.55, 1.25)), (.90, 1.10, (k, 3.5, .5), (k - .9, 3.3, 2.0), (-1.55, 2.35, 2.35), (-2.25, 1.15, 1.95), (-2.6, .3, 1.5)),
                     (1.05, 1.0, (k, 3.45, .5), (k + .9, 3.25, 1.7), (2.15, 1.9, 1.85), (2.6, .3, 1.35), (2.6, -.8, 1.1), (2.7 + .75 * flick, -1.4, 1.25)), (.78, 1.10, (k, 3.5, .5), (k + .6, 3.35, 1.9), (1.7, 2.5, 2.15), (2.4, 1.4, 1.75))):
        tuft(m, q(*P), w * e, mat, tint=t, k=8)
    for w, t, *P in ((.86, 1.16, (k + .2, 3.35, 1.0), (k - .7, 2.95, 2.25), (-1.35, 2.05, 2.62), (-2.05, 1.05, 2.30), (-2.55, .55, 1.9)), (.70, 1.12, (k, 3.35, 1.0), (k + .8, 2.95, 2.2), (1.60, 2.15, 2.42), (2.25, 1.15, 2.05))):
        tuft(m, q(*P), w * e, mat, tint=t, k=8)      # mai cheo qua tran
    if side:
        for s in (1, -1):
            tuft(m, q((s * 2.3, 1.2, .3), (s * 2.68, -.2, .2), (s * 2.6, -1.3, .3), (s * (2.6 + .7 * flick), -2.1, .5)), .62 * e, mat, tint=.90)
    m.bone = None


def braid(m, path, r, mat="hair", n=7, bone="Chest"):
    """Bim toc: cac mui dan cheo nhau, nho dan."""
    m.bone = bone; P = spline(path, n)
    for i in range(n):
        a, b = P[i], P[i + 1]; c = (a + b) / 2; k = r * (1 - .32 * i / n); L = (b - a).length
        for s in (1, -1):
            m.add(ball(10, 7), mat, frame(c + (b - a) * (.22 * s), b + (b - a) * (.22 * s)) @ T(s * k * .46, 0, 0) @ R("Z", 34 * s) @ S(k * .74, L * .92, k * .86), tint=1.06 if s > 0 else .94)
    m.bone = None


def bloom(m, s, x, rows, mat, n=26, folds=9, depth=.05, z=0.0, bone="LowerLeg", tint=1.0, mid=.45):
    """Ong quan phong co nep: rows = (cao, tam x, ban kinh ngang, ban kinh doc)."""
    a, b = rows[0][0], rows[-1][0]; k = SIDE[s]
    m.blend = (k + "UpperLeg", k + bone, (s * x, b + (a - b) * mid, 0), (0, -1, 0), abs(a - b) * .4)
    q = loft([((s * c, y, z), (rx, 0, 0), (0, 0, rz), 2.15) for y, c, rx, rz in rows], n, 180)
    for j, (y, c, rx, rz) in enumerate(rows):
        t = j / (len(rows) - 1); g = depth * (.25 + .75 * abs(2 * t - .9))
        for i in range(n):
            v = q.v[j * n + i]; o = V(s * c, y, z); d = v - o; q.v[j * n + i] = o + d * (1 + g * math.cos(folds * math.atan2(d.x, d.z)))
    m.add(q, mat, tint=tint); m.blend = None


def arm1(m, s, P, R_, mat, el, d, n=16, w=.07, flat=1.05, tint=1.0):
    """Canh tay lien mot khoi tu vai toi co tay; xuong chuyen dan o khuyu."""
    m.blend = (SIDE[s] + "UpperArm", SIDE[s] + "LowerArm", tuple(el), tuple(d), w); m.add(limb_(P, R_, n, 14, flat), mat, tint=tint); m.tag("fuse" + "RL"[s > 0]); m.blend = None
