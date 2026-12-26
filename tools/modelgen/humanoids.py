"""Nhan vat, linh va boss dang nguoi: chung mot bo xuong (ten theo SkeletonProfileHumanoid cua Godot)."""
import math
from core import *

L_, R_ = 1, -1
SIDE = {1: "Left", -1: "Right"}


def rig(m, hip, chest, neck, head_top, sh, el, wr, hd, leg_x, knee, ankle, toe):
    """sh/el/wr/hd: toa do ben trai (+X); ben phai doi xung."""
    B = m.bones
    B["Root"] = ((0, 0, 0), (0, 0.12, 0), None)
    B["Hips"] = ((0, hip, 0), (0, (hip * 2 + chest) / 3, 0), "Root")
    B["Spine"] = ((0, (hip * 2 + chest) / 3, 0), (0, chest, 0), "Hips")
    B["Chest"] = ((0, chest, 0), (0, neck, 0), "Spine")
    B["Head"] = ((0, neck, 0), (0, head_top, 0), "Chest")
    for s in (1, -1):
        q = lambda p: (s * p[0], p[1], p[2])
        n = SIDE[s]
        B[n + "UpperArm"] = (q(sh), q(el), "Chest")
        B[n + "LowerArm"] = (q(el), q(wr), n + "UpperArm")
        B[n + "Hand"] = (q(wr), q(hd), n + "LowerArm")
        B[n + "UpperLeg"] = ((s * leg_x, hip, 0), (s * leg_x, knee, 0.01), "Hips")
        B[n + "LowerLeg"] = ((s * leg_x, knee, 0.01), (s * leg_x, ankle, 0), n + "UpperLeg")
        B[n + "Foot"] = ((s * leg_x, ankle, 0), (s * leg_x * 1.05, ankle * 0.4, toe), n + "LowerLeg")
    m.J = dict(hip=hip, chest=chest, neck=neck, sh=sh, el=el, wr=wr, hd=hd, leg_x=leg_x, knee=knee, ankle=ankle, toe=toe)


def limb(m, s, a, b, c, ra, rb, rc, mat, upper, lower, n=9, bulge=1.08, tint=1.0):
    """Tay/chan hai doan, trong so muot o khop."""
    a, b, c = V(a), V(b), V(c)
    pts = [a, a.lerp(b, 0.5), a.lerp(b, 0.85), b, b.lerp(c, 0.2), b.lerp(c, 0.6), c]
    rad = [ra, (ra + rb) / 2 * bulge, rb * 1.02, rb, rb * 1.02, (rb + rc) / 2 * bulge, rc]
    m.blend = (upper, lower, b, c - a, (ra + rb) * 1.1)
    m.add(tube(pts, rad, n), mat, tint=tint)
    m.blend = None


def boot(m, s, x, w, L, h, mat="iron", sole="iron", toecap=None, z0=0.02, tint=1.0, sole_tint=0.85, cap_tint=1.0, toe_rivets=False, shaft=None, turn=7, sole_h=.27):
    """Ung: de day + mu ban chan bo tron + co ung (+ mui giap)."""
    m.bone = SIDE[s] + "Foot"
    m.push(T(x, 0, z0) @ R("Y", turn * s))
    sh = max(0.045, h * sole_h)
    p = [(-w * .38, -L * .44), (w * .38, -L * .44), (w * .46, -L * .30), (w * .46, 0), (w * .52, L * .26), (w * .34, L * .53), (-w * .34, L * .53), (-w * .52, L * .26), (-w * .46, 0), (-w * .46, -L * .30)]
    m.add(extrude(p, sh, 0.012), sole, T(0, sh / 2, 0) @ R("X", 90), tint=sole_tint)
    rows = [(sh * .8, w * .46, L * .47, L * .035), (h * .45, w * .455, L * .45, L * .03), (h * .72, w * .40, L * .35, -L * .03), (h * .92, w * .30, L * .22, -L * .12)]
    m.add(bodyloft(rows, 12, 50, 2.7, (False, True)), mat, tint=tint)
    r = shaft or w * .36
    m.add(bodyloft([(h * .4, r * 1.02, r * 1.05, -L * .15), (h * 1.05, r, r * 1.02, -L * .15)], 10, 45, 2.4, (False, True)), mat, tint=tint * .92)
    if toecap:
        rows = [(sh * .95, w * .495, L * .22, L * .30), (h * .44, w * .49, L * .215, L * .295), (h * .66, w * .38, L * .15, L * .25), (h * .74, w * .26, L * .09, L * .22)]
        m.add(bodyloft(rows, 10, 28, 3.2, (False, True)), toecap, tint=cap_tint)
        if toe_rivets:
            for q in (-1, 1):
                m.rivet((q * w * .24, h * .46, L * .485), (0, .3, 1), w * .075, "gold", 6)
    m.pop()
    m.bone = None


def cuffband(m, s, bone, p, r, h, mat, d=(0, 1, 0), flare=1.0, tint=1.0, n=10, rz=None, rivets=0, rim=None):
    """Vong om ong tay/chan."""
    m.bone = SIDE[s] + bone if s else bone
    p, d = V(p), V(d).normalized()
    M = frame(p - d * h / 2, p + d * h / 2) @ S(1, 1, (rz or r) / r)
    e = min(h * 0.18, 0.014)
    m.add(lathe([(r * .8, 0), (r, 0), (r * 1.05, e), (r * 1.05 * flare, h - e), (r * flare, h), (r * .8 * flare, h)], n, 32, 0.5, [FLAT, EDGE, 0.88, EDGE, FLAT]), mat, M, tint=tint)
    if rim:
        m.add(ring(r * .95 * flare, r * 1.12 * flare, h * .22, n, 0.006), rim, M @ T(0, h, 0))
        m.add(ring(r * .92, r * 1.12, h * .22, n, 0.006), rim, M)
    for i in range(rivets):
        a = 2 * math.pi * i / rivets
        q = V(math.sin(a), 0, math.cos(a))
        k = r * (1 + flare) / 2 * 1.04
        m.add(dome(r * .13, 6, 2), "gold", M @ T(q.x * k, h / 2, q.z * k) @ frame((0, 0, 0), q))
    m.bone = None


def hand(m, s, p, size, mat, d=(0.12, -1, 0.1), fist=False, tint=1.0, fingers=None, ftint=1.0):
    """Ban tay kieu gang: long tay + 3 ngon day + ngon cai."""
    m.bone = SIDE[s] + "Hand"
    fm = fingers or mat
    d = V(d[0] * s, d[1], d[2]).normalized()
    M = frame(p, V(p) + d, (0, 0, 1))            # X = ra truoc, Y = xuong ngon tay, Z = phap tuyen long ban tay
    M = M if s > 0 else M
    k = size * 1.22
    m.push(M)
    m.add(bodyloft([(-k * .10, k * .30, k * .26, 0), (k * .15, k * .42, k * .30, 0), (k * .48, k * .44, k * .29, 0), (k * .60, k * .40, k * .25, 0)], 8, 40, 3), mat, tint=tint)
    inw = 1 if (m.xf[-1].to_3x3() @ V(0, 0, 1)).x * s < 0 else -1
    for i in range(3):
        x = (i - 1) * k * .27
        if fist:
            pts = [(x, k * .52, 0), (x, k * .74, inw * k * .06), (x, k * .74, inw * k * .30), (x, k * .50, inw * k * .36)]
            m.add(tube(pts, [k * .15, k * .16, k * .15, k * .12], 6, 45, 3), fm, tint=ftint)
        else:
            pts = [(x, k * .50, 0), (x * 1.05, k * .74, inw * k * .04), (x * 1.02, k * .93, inw * k * .18)]
            m.add(tube(pts, [k * .175, k * .18, k * .135], 6, 60, 2.8), fm, tint=ftint)
    pts = [(k * .30, k * .12, inw * k * .12), (k * .52, k * .34, inw * k * .24), (k * .50, k * .60, inw * k * .30)]
    m.add(tube(pts, [k * .16, k * .16, k * .13], 6, 50, 2.6), fm, tint=ftint)
    m.pop()
    m.bone = None


def pauldron(m, s, p, r, mat="iron", rim="iron", tilt=28, sq=(1.0, .85, 1.05), rimt=1.25, stud=0.0, studp=None, n=12, band=None, tint=1.0):
    m.bone = SIDE[s] + "UpperArm"
    M = T(*p) @ R("Z", -tilt * s) @ S(r * sq[0], r * sq[1], r * sq[2])
    m.add(lathe([(.98, -.14), (1.0, .06), (.95, .34), (.82, .62), (.58, .84), (.28, .97), (0, 1)], n, 42), mat, M, tint=tint)
    m.add(lathe([(.90, -.26), (1.10, -.24), (1.15, -.18), (1.09, .03), (.99, .07)], n, 32, 0, [.7, 1, .9, 1]), rim, M, tint=rimt)
    if band:                                     # nep doc qua dinh vai
        q = [(math.cos(a) * 1.02, math.sin(a) * 1.02) for a in [math.radians(x) for x in range(-10, 191, 20)]]
        m.add(sheet(lambda u, v: (-.62 * s + (v - .5) * .26 * 1, math.sin(math.radians(-8 + 196 * u)) * .88, math.cos(math.radians(-8 + 196 * u)) * .88), 9, 1, .10, 40), band, M)
    if stud:
        m.rivet(V(p) + V(studp[0] * s, studp[1], studp[2]), (-.15 * s, .1, 1), stud)
    m.bone = None


def belt(m, y, rx, rz, h=0.07, mat="leather", buckle=(0.13, 0.12), z0=0, big=False, p=2.6, inner="leather"):
    m.bone = "Hips"
    m.add(bodyloft([(y - h / 2, rx * .97, rz * .97, z0), (y - h * .4, rx, rz, z0), (y + h * .4, rx, rz, z0), (y + h / 2, rx * .97, rz * .97, z0)], 14, 30, p, (False, False), [EDGE, .85, EDGE]), mat)
    w, k = buckle
    z = rz + z0 + 0.012
    t = w * .20
    for a in (-1, 1):
        m.box((t, k, .03), (a * (w - t) / 2, y, z), "gold", .007)
        m.box((w - t, t, .03), (0, y + a * (k - t) / 2, z), "gold", .007)
    m.box((w - t, k - t, .014), (0, y, z - .004), inner, .003, tint=.9)
    m.bone = None


def tabard(m, y0, y1, w, z0, z1, mat="red", trim=None, fork=True, back=False, w1=None, th=0.018, bone="Hips", emblem=None):
    """Vat vai truoc/sau, duoi xe hoac nhon."""
    s = -1 if back else 1
    w1 = w1 or w
    m.bone = bone
    H = y0 - y1

    def make(g, off, matx, t, cut):
        def fn(u, v):
            x = (u - .5) * 2
            half = (w + (w1 - w) * v) / 2 - g
            tip = (cut if fork else -cut) * (1 - abs(x)) - (0 if fork else 0) + (0 if fork else cut)
            y = y0 - (H - g) * v + (tip if fork else -0 + (abs(x)) * cut) * v
            return (x * half * s, y, s * (z0 + (z1 - z0) * v + off))
        m.add(sheet(fn, 4, 3, t, 30), matx, S(1, 1, 1) if True else None)
    cut = w * (.30 if fork else .42)
    if trim:
        make(0, 0, trim, th, cut)
        make(w * .11, th * .7, mat, th * .7, cut)
    else:
        make(0, 0, mat, th, cut)
    if emblem:
        for q in emblem:
            m.add(extrude([(x * w, y0 - H * yy) for x, yy in q], .012, .003), "gold", T(0, 0, s * (z0 + (z1 - z0) * .5 + th * 1.6)) @ (R("Y", 180) if back else Matrix.Identity(4)))
    m.bone = None


def skirt(m, y0, y1, r0, r1, mat, n=14, folds=0.0, rim=None, bone="Hips", tint=1.0, p=2.4, z0=0):
    m.bone = bone
    rows = [(y1, r1[0] * .94, r1[1] * .94, z0), (y1, r1[0], r1[1], z0), ((y0 + y1) / 2, (r0[0] + r1[0]) / 2, (r0[1] + r1[1]) / 2, z0), (y0, r0[0], r0[1], z0)]
    m.add(bodyloft(rows, n, 35, p, (False, False), [EDGE, .85, .85]), mat, tint=tint)
    if rim:
        h = (y0 - y1) * .14
        m.add(bodyloft([(y1 - .004, r1[0] * .95, r1[1] * .95, z0), (y1 - .004, r1[0] * 1.03, r1[1] * 1.03, z0), (y1 + h, r1[0] * 1.02, r1[1] * 1.02, z0)], n, 35, p, (False, False), [EDGE, .95]), rim)
    m.bone = None


def scarf(m, y, r, mat, layers=2, th=.035, bone="Chest", drop=0.0, z0=0):
    m.bone = bone
    for i in range(layers):
        rr = r * (1.0 + .13 * (layers - 1 - i))
        yy = y - .022 + i * th * 1.15 - (layers - 1) * th * .5
        pts = []
        for k in range(12):
            a = 2 * math.pi * k / 12
            pts.append((rr * math.sin(a), yy - drop * max(0, math.cos(a)) * (1 if i == 0 else .4), rr * .92 * math.cos(a) + z0))
        # vong kin
        M = [V(q) for q in pts]
        v, f, uv = [], [], []
        for k, c in enumerate(M):
            o = V(c.x, 0, c.z - z0).normalized()
            for j in range(6):
                b = 2 * math.pi * j / 6
                v.append(c + o * (th * 1.15 * math.cos(b)) + V(0, th * .8 * math.sin(b), 0))
        for k in range(12):
            for j in range(6):
                f.append([k * 6 + j, ((k + 1) % 12) * 6 + j, ((k + 1) % 12) * 6 + (j + 1) % 6, k * 6 + (j + 1) % 6])
                uv.append([(k * .08, j * .03), (k * .08 + .08, j * .03), (k * .08 + .08, j * .03 + .03), (k * .08, j * .03 + .03)])
        m.add(Prim(v, f, [.88] * len(f), uv, 60), mat)
    m.bone = None


def strap(m, pts, w, mat="leather", th=.02, bone="Chest", hint=(0, 0, 1), rivets=False, **k):
    """Day da det di qua cac diem."""
    m.bone = bone
    m.add(tube(pts, [(th / 2, w / 2)] * len(pts), 4, 30, 40, hint=hint), mat, **k)
    m.bone = None


def dagger(m, p, d, L, blade=True, mat="leather"):
    p, d = V(p), V(d).normalized()
    M = frame(p, p + d)
    k = L
    m.add(ball(8, 6), "gold", M @ S(k * .075))
    m.add(cyl(k * .045, k * .24, 7, .004), "leather", M @ T(0, k * .05, 0), tint=.7)
    m.add(box((k * .26, k * .085, k * .10), .008), "gold", M @ T(0, k * .31, 0))
    m.add(box((k * .15, k * .46, k * .085), .008, (.85, .85)), mat, M @ T(0, k * .58, 0))
    m.add(box((k * .16, k * .06, k * .095), .006), "gold" if not blade else "iron", M @ T(0, k * .39, 0))
    m.add(Prim([(-.07 * k, 0, -.04 * k), (.07 * k, 0, -.04 * k), (.07 * k, 0, .04 * k), (-.07 * k, 0, .04 * k), (0, .14 * k, 0)], [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]], [1] * 4, sm=10, convex=True), "iron", M @ T(0, k * .81, 0), tint=1.3)


def slit(m, y, z, w, h, mat="ember_glow", bend=0.03, gap=0.0, slant=0.0, tint=1.0):
    """Khe mat sang; gap>0 = hai mat roi."""
    for s in ((1, -1) if gap else (0,)):
        def fn(u, v):
            x = (u - .5) * w if not s else s * (gap / 2 + (u if s > 0 else 1 - u) * (w - gap) / 2)
            return (x, y + (.5 - v) * -h + slant * abs(x) / (w / 2), z - bend * (x / (w / 2)) ** 2)
        m.add(sheet(fn, 4 if not s else 2, 1, .012, 60), mat, tint=tint)


def visor(m, amax, top, bot, r, mat, th=.028, nu=8, nv=2, z0=0.0, tint=1.0, sm=30):
    """Tam giap mat cong quanh dau. top/bot/r la ham theo t (-1..1); r(t, v)."""
    def fn(u, v):
        t = u * 2 - 1
        a = math.radians(amax * t)
        rr = r(t, v)
        return (rr * math.sin(a), bot(t) + (top(t) - bot(t)) * v, rr * math.cos(a) + z0)
    m.add(sheet(fn, nu, nv, th, sm, .80, edge=.014), mat, tint=tint)


def crest(m, cy, ry, rz, w, a0, a1, mat, th=.035, z0=0.0, tint=1.0, rivets=(), rv=.026, n=8):
    """Song mu chay doc tu truoc ra sau."""
    f = lambda a, k=1.0: (cy + ry * k * math.sin(math.radians(a)), rz * k * math.cos(math.radians(a)) + z0)
    m.add(sheet(lambda u, v: ((v - .5) * w, *f(a0 + (a1 - a0) * u)), n, 1, th, 32), mat, tint=tint)
    for a in rivets:
        y, z = f(a, 1.0 + th / 2 / rz)
        m.rivet((0, y, z), (0, math.sin(math.radians(a)), math.cos(math.radians(a))), rv, "gold", 6)


def legs(m, hip_r, knee_r, ank_r, mat, tint=1.0):
    J = m.J
    for s in (1, -1):
        n = SIDE[s]
        limb(m, s, (s * J["leg_x"] * .82, J["hip"], 0), (s * J["leg_x"], J["knee"], .01), (s * J["leg_x"] * 1.03, J["ankle"] * .8, 0), hip_r, knee_r, ank_r, mat, n + "UpperLeg", n + "LowerLeg", tint=tint)


def arms(m, r, mat, a0=None, mat2=None, tint=1.0):
    """Tay hai doan; mat2 cho cang tay."""
    J = m.J
    q = lambda p, s: V(s * p[0], p[1], p[2])
    for s in (1, -1):
        n = SIDE[s]
        a, b, c = q(a0 or J["sh"], s), q(J["el"], s), q(J["wr"], s)
        if mat2:
            m.bone = n + "UpperArm"
            m.add(tube([a, a.lerp(b, .5), b], [r[0], (r[0] + r[1]) / 2 * 1.06, r[1]], 9), mat)
            m.bone = n + "LowerArm"
            m.add(tube([b.lerp(a, .12), b, b.lerp(c, .4), c], [r[1] * .9, r[1] * .98, r[1] * 1.02, r[2]], 9), mat2)
            m.bone = None
        else:
            limb(m, s, a, b, c, *r, mat, n + "UpperArm", n + "LowerArm", tint=tint)


def torso(m, rows, mat, lo=.55, hi=.75, p=2.6, tint=1.0, n=14):
    m.blend = ("Hips", "Chest", (0, (lo + hi) / 2, 0), (0, 1, 0), hi - lo)
    m.add(bodyloft(rows, n, 40, p), mat, tint=tint)
    m.blend = None


def chestplate(m, y0, y1, hw, rx, rz, mat="iron", out=.03, ridge=.03, dip=.05, th=.04, tint=1.15, nv=4, vcut=None):
    """Tam giap om than. hw = cac nua be rong tu duoi len; dip = mui nhon giua mep duoi; vcut(t) = bien dang mep duoi."""
    def fn(u, v):
        t = u * 2 - 1
        k = v * (len(hw) - 1); i = min(int(k), len(hw) - 2)
        x = t * (hw[i] + (hw[i + 1] - hw[i]) * (k - i))
        lo = y0 + (vcut(t) if vcut else dip * abs(t))
        z = rz * max(.05, 1 - (abs(x) / rx) ** 2.4) ** (1 / 2.4)
        belly = math.sin(math.pi * (.15 + .75 * v)) * .03
        return (x, lo + (y1 - lo) * v, z + out + ridge * (1 - abs(t)) + belly - .012)
    m.bone = "Chest"
    m.add(sheet(fn, 6 if not vcut else 8, nv, th, 14, .80, edge=.016), mat, tint=tint)
    m.bone = None


def along(m, s, a, b, t):
    """Diem tren doan khop a-b cua tay/chan ben s va huong cua no."""
    J = m.J
    a, b = [V(s * J[k][0], J[k][1], J[k][2]) for k in (a, b)]
    return a.lerp(b, t), (a - b).normalized()


def foot_soldier():
    m = Model("foot_soldier", tile_m=.55, ao_dist=.35)
    m.part("Body")
    rig(m, .50, .72, 1.02, 1.5, (.29, .94, 0), (.40, .73, 0), (.455, .56, .02), (.47, .40, .04), .19, .30, .14, .22)
    legs(m, .135, .115, .11, "dark")
    for s in (1, -1):
        cuffband(m, s, "LowerLeg", (s * .205, .275, .0), .142, .095, "iron", flare=1.04, tint=1.12)
        boot(m, s, s * .225, .305, .48, .215, "iron", "iron", "iron", tint=.95, sole_tint=1.0, cap_tint=1.2)
    torso(m, [(.48, .23, .19), (.60, .235, .195), (.72, .26, .205), (.86, .285, .215), (.97, .25, .20), (1.04, .13, .13)], "iron")
    chestplate(m, .70, .945, (.12, .20, .22, .19), .285, .215, out=.012, dip=.075)
    skirt(m, .62, .375, (.25, .21), (.32, .255), "iron", tint=.95)
    for s in (1, -1):
        m.bone = "Hips"
        m.add(sheet(lambda u, v: (s * (.258 + .06 * v), .60 - .21 * v, (u - .5) * s * -.20 - .03), 2, 2, .022, 30), "leather")
        m.bone = None
    belt(m, .618, .262, .235, .10, buckle=(.20, .135))
    tabard(m, .57, .235, .27, .245, .29, w1=.31)
    tabard(m, .57, .25, .27, .24, .285, w1=.33, back=True)
    arms(m, (.105, .095, .085), "dark", (.26, .92, 0))
    for s in (1, -1):
        pauldron(m, s, (s * .318, .895, 0), .172, tilt=20, sq=(.92, 1.22, 1.16), band="iron", rimt=1.3)
        m.bone = SIDE[s] + "UpperArm"; m.rivet((s * .258, .912, .198), (-.05 * s, .1, 1), .046, n=10); m.bone = None
        cuffband(m, s, "LowerArm", (s * .44, .675, .012), .098, .185, "iron", (-.05 * s, .17, -.01), 1.2, 1.25)
        cuffband(m, s, "LowerArm", (s * .448, .56, .02), .082, .05, "leather", (-.05 * s, .17, -.01))
        hand(m, s, (s * .452, .545, .025), .17, "dark", (0, -1, .1), tint=1.05)
    scarf(m, 1.0, .19, "red", 2, .05, drop=.075)
    m.bone = "Head"
    m.add(dome(1, 16, 5, 0, 90, 50), "iron", T(0, 1.265, 0) @ S(.21, .235, .232))
    m.add(bodyloft([(1.02, .15, .15, -.03), (1.10, .175, .18, -.02), (1.27, .20, .215, -.01)], 14, 50, 2.1, (True, False)), "iron", tint=.72)
    # vanh sau gay (tu ma ra sau)
    m.add(sheet(lambda u, v: (.243 * math.sin(math.radians(95 + 170 * u)), 1.205 + .085 * v, .245 * math.cos(math.radians(95 + 170 * u))), 10, 1, .034, 40, .85, edge=.012), "iron", tint=1.25)
    slit(m, 1.193, .222, .37, .095, bend=.12)
    # mat na duoi: mui V, ma vat
    P = [(-1.0, -.238, .02), (-.93, -.222, .125), (-.52, -.135, .222), (0, 0, .262), (.52, .135, .222), (.93, .222, .125), (1.0, .238, .02)]

    def face(top, bot, k=0.0):
        def fn(u, v):
            q = u * (len(P) - 1); i = min(int(q), len(P) - 2); f = q - i
            t, x, z = [P[i][j] * (1 - f) + P[i + 1][j] * f for j in range(3)]
            return (x * (1 - .05 * (1 - v) * k), bot(abs(t)) + (top(abs(t)) - bot(abs(t))) * v, z * (1 - .04 * (1 - v) * k))
        return fn
    m.add(sheet(face(lambda t: 1.162 + (.02 * t if t < .8 else .075), lambda t: .985 + .15 * t ** 1.3, 1), 6, 2, .034, 25, .80, edge=.016), "iron", tint=1.25)
    m.add(sheet(face(lambda t: 1.282 + (.055 if t > .9 else .02 * t), lambda t: 1.222 + .008 * t), 6, 1, .036, 25, .85, edge=.014), "iron", tint=1.3)
    for s in (1, -1):                                # ma sat hinh luc giac
        m.add(extrude([(-.13, -.055), (-.13, .055), (-.045, .06), (.0, .10), (.055, .095), (.085, .02), (.05, -.05), (-.02, -.075)], .036, .012), "iron", T(s * .236, 1.225, .0) @ R("Y", 90) @ S(1, 1, 1), tint=1.3)
    crest(m, 1.265, .245, .243, .09, 14, 176, "iron", .035, 0, 1.38, (24, 52, 84, 128), .03)
    m.bone = "Chest"
    sh = [(0, 1.175), (.16, 1.09), (.275, 1.065), (.265, .80), (.17, .57), (0, .41), (-.17, .57), (-.265, .80), (-.275, 1.065), (-.16, 1.09)]
    M = T(0, 0, -.30) @ R("X", 0)
    m.add(extrude(sh, .105, .022), "iron", M, tint=1.25)
    m.add(extrude([(x * .70, .79 + (y - .79) * .74) for x, y in sh], .03, .008), "red", M @ T(0, 0, -.06))
    m.add(extrude([(0, .915), (.18, .775), (.18, .685), (0, .82), (-.18, .685), (-.18, .775)], .014, .003), "linen", M @ T(0, 0, -.076))
    for x, y in ((0, 1.10), (.225, 1.0), (-.225, 1.0), (0, .485)):
        m.add(dome(.042, 10, 3), "gold", M @ T(x, y, -.05) @ R("X", -90))
    m.bone = None
    for s in (1, -1):
        strap(m, [(s * .15, .84, .215), (s * .17, .98, .15), (s * .165, 1.05, 0), (s * .15, 1.0, -.24)], .055)
    m.bone = "Hips"
    dagger(m, (.18, .765, .245), (.30, -1, .03), .62)
    m.bone = None
    return m


def runner():
    m = Model("runner", tile_m=.55, ao_dist=.35)
    m.part("Body")
    rig(m, .52, .78, 1.10, 1.5, (.22, 1.0, 0), (.32, .84, 0), (.40, .70, .02), (.435, .54, .05), .165, .36, .13, .2)
    legs(m, .115, .085, .075, "leather", .62)
    for s in (1, -1):
        cuffband(m, s, "LowerLeg", (s * .17, .215, 0), .092, .085, "iron", flare=1.12, tint=1.0)
        m.bone = SIDE[s] + "LowerLeg"; m.rivet((s * .17, .215, .105), (0, 0, 1), .022); m.bone = None
        boot(m, s, s * .175, .185, .30, .155, "iron", "dark", tint=.85, turn=10)
    torso(m, [(.50, .165, .135), (.62, .155, .13), (.75, .15, .125), (.90, .185, .145), (1.02, .17, .13), (1.10, .08, .08)], "leather", tint=.66)
    skirt(m, .70, .47, (.165, .145), (.265, .195), "leather", rim="rust", tint=.62)
    belt(m, .725, .172, .152, .07, buckle=(.13, .105))
    tabard(m, .69, .40, .125, .160, .212, "rust", fork=False, w1=.12)
    tabard(m, .69, .40, .125, .160, .212, "rust", fork=False, w1=.12, back=True)
    for s in (1, -1):
        strap(m, [(s * .13, 1.0, .12), (0, .90, .165), (-s * .15, .78, .13)], .05)
    m.bone = "Chest"
    for a in range(4):
        m.push(T(0, .925, .175) @ R("Z", 45 + 90 * a))
        m.box((.105, .026, .03), (0, .04, 0), "gold", .006)
        m.pop()
    m.box((.06, .06, .015), (0, .925, .17), "leather", .003, rot=R("Z", 45), tint=.8)
    m.bone = None
    arms(m, (.060, .064, .055), "leather", (.185, .985, 0), tint=.68)
    for s in (1, -1):
        c, d = along(m, s, "el", "wr", .05)
        m.bone = SIDE[s] + "LowerArm"; m.add(tube([c + d * .03, c - d * .06], [.076, .070], 8), "skin", tint=.72); m.bone = None
        c, d = along(m, s, "el", "wr", .60)
        cuffband(m, s, "LowerArm", c, .078, .13, "iron", d, .88, 1.1)
        cuffband(m, s, "LowerArm", c - d * .045, .080, .028, "gold", d)
        hand(m, s, along(m, s, "el", "wr", 1.0)[0], .135, "leather", (.2, -1, .15), tint=.72)
    # ao choang vai + khan
    m.bone = "Chest"

    def cape(u, v):
        a = 2 * math.pi * u
        r = .13 + .20 * v
        zig = (.045 if int(round(u * 16)) % 2 else -.02) * (v > .9)
        back = max(0, -math.cos(a)) ** 3
        return (r * 1.10 * math.sin(a), 1.10 - (.15 * v + .06 * v * v) * (1 - .62 * max(0, math.cos(a)) ** 2) + zig * (1 - .7 * max(0, math.cos(a))) - .10 * back * v, r * (.62 - .10 * max(0, math.cos(a))) * math.cos(a) - .015)
    m.add(sheet(cape, 16, 3, .022, 40), "rust")
    m.add(sheet(lambda u, v: V(cape(u, .80 + .20 * v)) + V(.012 * math.sin(2 * math.pi * u), 0, .012 * math.cos(2 * math.pi * u)), 16, 1, .02, 40), "red", tint=(1.0, 1.05, .8))
    m.bone = None
    scarf(m, 1.10, .155, "rust", 3, .042, drop=.03)
    # mu trum
    m.bone = "Head"
    m.ball((0, 1.27, .01), (.135, .155, .145), "iron", 12, 8, tint=.95)

    rows = [(1.10, .150, .165, 40), (1.19, .172, .185, 52), (1.29, .176, .195, 52), (1.375, .152, .19, 44), (1.44, .098, .165, 28), (1.475, .012, .10, 0)]

    def fh(u, v):
        k = v * (len(rows) - 1); i = min(int(k), len(rows) - 2); t = k - i
        y, rx, rz, op = [rows[i][j] * (1 - t) + rows[i + 1][j] * t for j in range(4)]
        a = math.radians(op + (360 - 2 * op) * u)
        back = max(0, -math.cos(a))
        return (rx * math.sin(a), y - .075 * back * v * v, rz * math.cos(a) - .015 - .03 * back ** 2 * math.sin(math.pi * v))
    m.add(sheet(fh, 14, 5, .03, 50), "rust")
    m.add(tube([V(fh(.0, 1)) + V(0, -.004, .006), V(fh(.25, 1)), V(fh(.5, 1)) + V(0, -.004, 0)], [.016, .026, .024], 6, 60), "rust", tint=1.05)
    m.add(tube([(0, 1.31, -.10), (0, 1.325, -.165), (0, 1.30, -.215), (0, 1.245, -.225)], [.12, .098, .06, .008], 10, 70), "rust")
    pts = [V(fh(0, i / 8)) for i in range(9)] + [V(fh(1, i / 8)) for i in range(7, -1, -1)]
    m.add(tube([p + V(0, 0, .012) for p in pts], .021, 6, 60), "rust", tint=1.12)
    visor(m, 72, lambda t: 1.245, lambda t: 1.10 + .05 * abs(t), lambda t, v: .142 + .022 * (1 - abs(t)), "iron", .02, tint=.95)
    visor(m, 58, lambda t: 1.335, lambda t: 1.295 - .008 * abs(t), lambda t, v: .152 + .055 * (1 - v) * (1 - abs(t) * .5), "iron", .022, 8, 1, tint=1.2)
    slit(m, 1.27, .155, .17, .032, bend=.03, gap=.035, slant=.01)
    crest(m, 1.28, .165, .158, .05, 18, 110, "iron", .022, .01, 1.3, (24,), .02, 5)
    m.bone = None
    for s in (1, -1):
        m.bone = "Hips"
        dagger(m, (s * .165, .80, .15), (s * .38, -1, -.02), .43)
        m.bone = None
    return m


def armored_guard():
    m = Model("armored_guard", tile_m=.6, ao_dist=.4)
    m.scale = 1.2
    m.part("Body")
    rig(m, .52, .78, 1.10, 1.45, (.36, 1.0, 0), (.47, .77, 0), (.55, .56, .02), (.585, .38, .04), .265, .32, .14, .24)
    legs(m, .17, .15, .145, "dark")
    for s in (1, -1):
        cuffband(m, s, "LowerLeg", (s * .27, .325, .01), .172, .085, "gold", rivets=6)
        cuffband(m, s, "LowerLeg", (s * .27, .235, .0), .166, .12, "iron")
        boot(m, s, s * .285, .385, .52, .215, "iron", "iron", "gold", sole_tint=1.05, toe_rivets=True, turn=5, sole_h=.42)
    torso(m, [(.50, .28, .23), (.64, .275, .235), (.80, .33, .265), (.98, .37, .285), (1.08, .30, .25), (1.13, .18, .17)], "iron", tint=.95)
    chestplate(m, .77, 1.04, (.17, .27, .28, .22), .37, .285, out=.012, dip=.07, tint=1.2)
    m.bone = "Chest"
    m.add(lathe([(.20, 0), (.265, .0), (.285, .025), (.265, .12), (.215, .13), (.20, .02)], 14, 30, .5, [.7, 1, .85, 1, .5]), "iron", T(0, 1.02, -.02) @ R("X", 15) @ S(1, .8, .95), tint=1.1)
    m.bone = None
    skirt(m, .66, .44, (.30, .25), (.39, .29), "iron", rim="iron", tint=1.0)
    m.bone = "Hips"
    for a in (38, -38, 90, -90, 142, -142):         # ta giap tung tam
        t = math.radians(a)
        m.push(T(.345 * math.sin(t), .555, .262 * math.cos(t)) @ R("Y", a) @ R("X", -22))
        m.box((.27, .25, .035), (0, 0, .02), "iron", .014, tint=1.05)
        m.pop()
    m.bone = None
    belt(m, .67, .315, .27, .09, buckle=(.21, .15), inner="leather")
    for s in (1, -1):
        m.bone = "Hips"; m.box((.05, .10, .03), (s * .19, .67, .252), "leather", .008, tint=1.15); m.rivet((s * .19, .67, .268), r=.022, n=6); m.bone = None
        strap(m, [(s * .27, .74, .20), (s * .30, .90, .235), (s * .20, 1.06, .22)], .055)
    tabard(m, .60, .30, .215, .29, .325, trim="gold", w1=.23)
    tabard(m, .60, .32, .215, .28, .305, trim="gold", w1=.23, back=True)
    arms(m, (.15, .13, .12), "dark", (.33, 1.0, 0))
    for s in (1, -1):
        pauldron(m, s, (s * .405, 1.0, 0), .208, rim="gold", rimt=1.0, tilt=12, sq=(.98, 1.30, 1.16), n=14, band="gold")
        m.bone = SIDE[s] + "UpperArm"
        M = frame((s * .265, 1.03, .235), (s * .24, 1.04, 1.235))
        m.add(cyl(.062, .035, 10, .01), "gold", M); m.add(dome(.036, 8, 2), "gold", M @ T(0, .032, 0)); m.bone = None
        c, d = along(m, s, "el", "wr", .30)
        cuffband(m, s, "LowerArm", c, .148, .21, "iron", d, 1.08, 1.1)
        cuffband(m, s, "LowerArm", c + d * .10, .165, .055, "gold", d, rivets=5)
        cuffband(m, s, "LowerArm", c - d * .10, .152, .05, "gold", d, rivets=5)
        hand(m, s, along(m, s, "el", "wr", .90)[0], .235, "dark", (.12, -1, .1), tint=1.05)
    m.bone = "Head"
    m.push(T(0, 1.10 + .045, .035) @ S(.86, .95, .92) @ T(0, -1.10, 0))
    m.add(bodyloft([(1.04, .13, .14, -.01), (1.26, .155, .165, 0)], 12, 50, 2.2), "iron", tint=.7)
    m.add(dome(1, 14, 5, 0, 90, 50), "iron", T(0, 1.25, 0) @ S(.17, .20, .18))
    m.add(extrude([(-.05, -.075), (.05, -.075), (.05, .075), (-.05, .075)], .02, .005), "ember_glow", T(0, 1.18, .165), tint=(.55, .2, .2))
    slit(m, 1.225, .180, .22, .042, bend=.05, slant=.012, tint=(1, .42, .35))
    visor(m, 72, lambda t: 1.205 + .02 * abs(t), lambda t: 1.045 + .03 * abs(t), lambda t, v: .185 + .015 * (1 - abs(t)) if abs(t) > .2 else .176, "iron", .024, 8, 2, tint=1.1)
    visor(m, 78, lambda t: 1.295, lambda t: 1.245 + .012 * abs(t), lambda t, v: .192 + .02 * (1 - abs(t)), "gold", .03, 8, 1)
    for s in (1, -1):
        m.beam((s * .042, 1.06, .198), (s * .042, 1.205, .204), .026, .03, "gold", .006)
        m.beam((s * .165, 1.10, .10), (s * .175, 1.28, .10), .03, .05, "gold", .006)
        m.cyl((s * .15, 1.24, -.02), (s * .195, 1.24, -.02), .045, "iron", n=8, tint=1.15)
    crest(m, 1.25, .21, .19, .07, 12, 172, "gold", .035, 0, 1, (26, 60), .022)
    m.pop()
    m.bone = "Chest"                                  # chuy sau lung
    a, b = V(-.20, .66, -.34), V(.40, 1.36, -.33)
    d = (b - a).normalized()
    M = frame(a, b)
    L = (b - a).length
    m.add(cyl(.036, L, 8), "leather", M, tint=.8)
    m.add(box((.13, .13, .13), .03), "gold", M @ T(0, .02, 0))
    for t in (.28, .52, .74):
        m.add(cyl(.05, .05, 8, .008), "gold", M @ T(0, L * t, 0))
    H = M @ T(0, L + .03, 0)
    m.add(box((.25, .27, .25), .055), "iron", H, tint=1.05)
    m.add(cyl(.075, .06, 8), "gold", H @ T(0, -.18, 0))
    for v in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, 0, 1), (0, 0, -1)):
        k = .135 if v[1] else .123
        m.stud(tuple((H @ (V(*v) * k)))[:3], tuple((H.to_3x3() @ V(*v))), .115, .07, hint=(H.to_3x3() @ V(.3, .3, 1)))
    m.bone = None
    strap(m, [(-.32, .96, .20), (-.05, .80, -.275), (.20, .72, -.24)], .055)
    strap(m, [(.30, 1.05, -.20), (0, .92, -.292), (-.30, .74, -.20)], .055)
    return m


def chain_breaker():
    m = Model("chain_breaker", tile_m=.6, ao_dist=.4)
    m.scale = 1.2
    m.part("Body")
    rig(m, .40, .65, .94, 1.31, (.32, .93, 0), (.44, .74, .01), (.555, .52, .04), (.61, .33, .07), .20, .25, .12, .22)
    legs(m, .155, .135, .125, "dark")
    for s in (1, -1):
        cuffband(m, s, "LowerLeg", (s * .20, .185, 0), .142, .075, "iron", flare=1.05)
        boot(m, s, s * .22, .30, .43, .175, "iron", "iron", "leather", sole_tint=.9, cap_tint=1.0, toe_rivets=True)
    torso(m, [(.38, .28, .235), (.52, .29, .25), (.66, .30, .255), (.80, .315, .25), (.92, .27, .22), (1.0, .14, .14)], "leather", .45, .65, tint=.88)
    skirt(m, .60, .33, (.31, .255), (.365, .265), "red", tint=.9)
    m.bone = "Hips"                                  # tap de do
    pts = lambda u, v: ((u - .5) * (.30 + .14 * v), .87 - .67 * v, .268 + .012 * math.sin(v * 3) + .075 * v ** 1.5 - .09 * (2 * u - 1) ** 2)
    m.blend = ("Hips", "Chest", (0, .66, 0), (0, 1, 0), .12); m.bone = None
    m.add(sheet(pts, 5, 6, .024, 40), "red")
    m.blend = None
    m.bone = "Hips"
    for s in (1, -1):
        m.rivet((s * .175, .245, .30), (0, .1, 1), .03)
        m.box((.13, .13, .07), (-s * .0 - .27 if s > 0 else .30, .50, .20 if s > 0 else .19), "leather", .02, rot=R("Y", -48 if s > 0 else 50))
    m.rivet((-.305, .49, .235), (-.7, 0, .7), .018); m.rivet((.335, .49, .222), (.7, 0, .7), .018)
    m.bone = None
    belt(m, .605, .335, .318, .075, buckle=(.17, .155))
    for s in (1, -1):
        strap(m, [(s * .165, .80, .262), (s * .20, .92, .20), (s * .19, .995, .05), (s * .17, .95, -.17), (s * .12, .70, -.262)], .075)
        m.bone = "Chest"
        m.push(T(s * .182, .865, .247) @ R("X", -28))
        for a in (-1, 1):
            m.box((.095, .016, .02), (0, a * .035, .012), "gold", .004); m.box((.016, .085, .02), (a * .04, 0, .012), "gold", .004)
        m.pop()
        m.rivet((s * .165, .79, .275), (0, 0, 1), .02, n=6)
        m.bone = None
    arms(m, (.145, .125, .11), "skin", (.29, .90, 0))
    for s in (1, -1):
        m.bone = SIDE[s] + "UpperArm"; m.ball((s * .325, .885, 0), (.155, .150, .155), "skin", 12, 8, rot=R("Z", -30 * s)); m.bone = None
        c, d = along(m, s, "sh", "el", .95)
        for k in range(3):
            cuffband(m, s, "UpperArm", c + d * (.035 * (1 - k)), .135 - .004 * k, .042, "red", d)
        c, d = along(m, s, "el", "wr", .48)
        cuffband(m, s, "LowerArm", c - d * .03, .162, .28, "iron", d, .94, 1.0)
        cuffband(m, s, "LowerArm", c + d * .085, .166, .05, "iron", d, rivets=6, tint=1.3)
        cuffband(m, s, "LowerArm", c - d * .08, .155, .045, "iron", d, rivets=6, tint=1.3)
        hand(m, s, along(m, s, "el", "wr", .98)[0], .225, "iron", (.20, -1, .14), tint=.8, fingers="leather", ftint=.9)
        m.bone = SIDE[s] + "UpperArm"                  # seo chu X
        n = V(s * .75, .35, .55).normalized()
        P = V(s * .325, .885, 0) + n * .156
        for r in (40, -40):
            m.add(box((.09, .012, .006), .002, seg=1), "red", frame(P, P + n, (0, 1, 0)) @ R("X", -90) @ R("Z", r + 90))
        m.bone = None
    m.bone = "Head"
    m.push(T(0, .94, .055) @ S(.84, .92, .88) @ T(0, -.94, 0))
    m.add(dome(1, 14, 5, 0, 90, 50), "iron", T(0, 1.12, 0) @ S(.17, .175, .185))
    m.add(bodyloft([(.93, .13, .13, 0), (1.12, .158, .165, 0)], 12, 50, 2.2), "iron", tint=.72)
    m.add(ring(.80, 1.05, .045, 14, .01), "iron", T(0, 1.135, 0) @ S(.175, 1, .19), tint=1.25)
    slit(m, 1.09, .184, .345, .05, bend=.135)
    visor(m, 84, lambda t: 1.072 - .010 * (1 - abs(t)), lambda t: .895 + .06 * abs(t), lambda t, v: .195 + .012 * (1 - abs(t)) + .012 * (1 - v), "iron", .026, 8, 2, tint=1.15)
    visor(m, 84, lambda t: 1.145, lambda t: 1.098 + .012 * abs(t), lambda t, v: .20, "iron", .026, 8, 1, tint=1.2)
    for i in range(5):
        a = math.radians((i - 2) * 13)
        m.box((.016, .075, .012), (.222 * math.sin(a), .985, .222 * math.cos(a)), "dark", .003, rot=R("Y", math.degrees(a)), tint=.35)
    for s in (1, -1):
        m.cyl((s * .165, 1.09, 0), (s * .205, 1.09, 0), .058, "iron", n=10, tint=1.2)
        m.cyl((s * .195, 1.09, 0), (s * .22, 1.09, 0), .038, "gold", n=8)
    crest(m, 1.12, .185, .195, .075, 6, 165, "gold", .03, 0, 1, (18, 50, 85), .02)
    m.pop()
    m.bone = "Chest"                                  # kim cong luc sau lung, nghieng
    m.push(T(.08, .87, -.33) @ R("Z", -26))
    for s in (1, -1):
        m.beam((s * .075, .10, 0), (s * .105, -.36, 0), .062, .062, "red", .014)
        m.beam((s * .105, -.34, 0), (s * .108, -.43, 0), .07, .07, "iron", .016)
        m.beam((s * .098, -.26, 0), (s * .101, -.31, 0), .08, .08, "gold", .012)
        m.beam((s * .075, .06, 0), (s * .03, .30, 0), .08, .07, "iron", .016)
        jaw = [(.012, .29), (.12, .27), (.195, .37), (.20, .49), (.145, .61), (.075, .665), (.045, .64), (.085, .55), (.075, .485), (.035, .455), (.012, .44)]
        m.add(extrude([(s * x, y) for x, y in jaw], .14, .03), "iron", tint=1.1)
    m.box((.27, .10, .13), (0, .31, 0), "gold", .022)
    for s in (1, -1):
        m.rivet((s * .085, .31, -.063), (0, 0, -1), .035); m.rivet((s * .085, .31, .063), (0, 0, 1), .035)
    m.box((.24, .06, .10), (0, .06, 0), "leather", .014)
    m.rivet((.08, .06, -.05), (0, 0, -1), .02); m.rivet((-.08, .06, -.05), (0, 0, -1), .02)
    m.pop()
    m.bone = None
    return m


def support_soldier():
    m = Model("support_soldier", tile_m=.55, ao_dist=.35)
    m.part("Body")
    rig(m, .46, .72, 1.02, 1.42, (.26, .95, 0), (.33, .77, 0), (.36, .60, .02), (.375, .45, .04), .15, .30, .12, .2)
    legs(m, .125, .095, .09, "dark")
    for s in (1, -1):
        cuffband(m, s, "LowerLeg", (s * .155, .235, 0), .108, .05, "iron", rivets=4)
        boot(m, s, s * .16, .185, .32, .155, "iron", "dark", "gold", tint=.85)
    torso(m, [(.44, .19, .16), (.58, .185, .16), (.72, .20, .165), (.88, .225, .17), (.98, .19, .15), (1.05, .09, .09)], "iron", tint=.85)
    skirt(m, .62, .32, (.20, .175), (.27, .23), "dark", tint=1.05)
    belt(m, .64, .215, .188, .065, buckle=(.14, .115))
    m.bone = "Chest"                                  # ao trum in hinh thap
    m.add(sheet(lambda u, v: ((u - .5) * .20, .97 - .33 * v, .172 + .012 * math.sin(3 * v)), 2, 3, .016, 40), "gold")
    m.add(sheet(lambda u, v: ((u - .5) * .15, .97 - .33 * v, .182 + .012 * math.sin(3 * v)), 2, 3, .014, 40), "rust", tint=.85)
    tw = [(-.05, 0), (.05, 0), (.05, .018), (.034, .03), (.034, .075), (.052, .085), (.052, .125), (.03, .125), (.03, .105), (.012, .105), (.012, .125), (-.012, .125), (-.012, .105), (-.03, .105), (-.03, .125), (-.052, .125), (-.052, .085), (-.034, .075), (-.034, .03), (-.05, .018)]
    m.add(extrude(tw, .014, .003), "gold", T(0, .735, .198))
    m.bone = None
    tabard(m, .605, .30, .155, .20, .265, "rust", "gold", fork=False, w1=.15)
    for s in (1, -1):
        m.bone = "Hips"
        q = lambda k: (lambda u, v: (s * (.115 + .10 * u + .03 * v), .60 - .20 * v - .02 * u * v, .188 - .07 * u + .045 * v + k))
        m.add(sheet(lambda u, v: q(0)(u if s > 0 else 1 - u, v), 2, 2, .014, 40), "gold")
        m.add(sheet(lambda u, v: q(.012)(.12 + .76 * (u if s > 0 else 1 - u), v * .9), 2, 2, .012, 40), "rust", tint=.85)
        m.bone = None
    arms(m, (.085, .075, .065), "dark", (.22, .95, 0))
    for s in (1, -1):
        pauldron(m, s, (s * .262, .94, 0), .118, rim="gold", rimt=1, tilt=20, sq=(1, 1.2, 1.15), n=12)
        m.bone = SIDE[s] + "UpperArm"; m.stud((s * .358, 1.0, .06), (s, .6, .35), .05, .03); m.bone = None
        c, d = along(m, s, "el", "wr", .05)
        cuffband(m, s, "LowerArm", c, .088, .05, "gold", d, rivets=5)
        c, d = along(m, s, "el", "wr", .65)
        cuffband(m, s, "LowerArm", c, .076, .12, "iron", d, 1.12, 1.15)
        hand(m, s, along(m, s, "el", "wr", 1.05)[0], .115, "dark", (.1, -1, .12))
    # ao choang dai
    m.blend = ("Hips", "Chest", (0, .70, 0), (0, 1, 0), .3)

    def cloak(g):
        def fn(u, v):
            a = math.radians(105 + 150 * u)
            rx, rz = .19 + .17 * v, .16 + .13 * v
            zig = [0, .045, -.03, .06, -.05, .06, -.03, .045, 0][int(round(u * 8))] * (v > .95)
            return (rx * math.sin(a), 1.02 - .74 * v * g + zig, rz * math.cos(a) - .02)
        return fn
    m.add(sheet(cloak(1), 8, 5, .02, 45), "gold")
    f0 = cloak(1)
    m.add(sheet(lambda u, v: V(f0(.04 + .92 * u, v)) * 1 + V(0, .05 * v, 0) + V(math.sin(math.radians(105 + 150 * u)), 0, math.cos(math.radians(105 + 150 * u))) * .014, 8, 5, .016, 45), "rust", tint=.85)
    m.blend = None
    scarf(m, 1.03, .15, "rust", 3, .042, drop=.045)
    m.bone = "Head"
    m.add(bodyloft([(1.02, .10, .10, 0), (1.08, .125, .13, 0), (1.22, .135, .145, 0)], 12, 50, 2.1), "dark", tint=.75)
    visor(m, 80, lambda t: 1.125, lambda t: 1.00 + .03 * abs(t), lambda t, v: .142 + .022 * (1 - abs(t)), "iron", .022, 8, 2, tint=.9)
    slit(m, 1.155, .158, .185, .034, bend=.035, gap=.045)
    m.add(lathe([(.10, 1.17), (.27, 1.178), (.278, 1.192), (.20, 1.225), (.178, 1.25), (.172, 1.30), (.14, 1.365), (.08, 1.405), (0, 1.415)], 16, 40, 0, [.55, 1, .9, 1, .88, .88, .88, .9]), "iron", tint=1.05)
    m.add(ring(.165, .188, .035, 16, .006), "iron", T(0, 1.245, 0), tint=1.3)
    for i in range(8):
        a = 2 * math.pi * i / 8
        m.rivet((.188 * math.sin(a), 1.245, .188 * math.cos(a)), (math.sin(a), 0, math.cos(a)), .017, n=6)
    crest(m, 1.245, .175, .180, .055, 4, 176, "gold", .022, 0, 1, (3, 88), .026)
    m.bone = "Chest"                                  # gia chuong sau lung
    for s in (1, -1):
        m.beam((s * .13, .60, -.235), (s * .13, 1.08, -.235), .05, .05, "wood", .01, tint=.8)
        for y in (.66, 1.04):
            m.box((.09, .10, .09), (s * .13, y, -.24), "iron", .016, tint=1.1)
            m.rivet((s * .13, y, -.284), (0, 0, -1), .018, n=6)
    m.beam((-.15, 1.04, -.28), (.15, 1.04, -.28), .05, .055, "wood", .01, hint=(0, 0, 1), tint=.8)
    m.beam((-.13, .68, -.235), (.13, .68, -.235), .04, .04, "wood", .01, hint=(0, 0, 1), tint=.8)
    m.box((.045, .10, .14), (0, 1.02, -.33), "iron", .012)
    m.add(lathe([(0, .30), (.05, .29), (.095, .24), (.105, .20), (.115, .08), (.155, .025), (.16, 0), (.12, .015), (.08, .18), (0, .22)][::-1], 14, 35, 0, [.4, .4, .5, 1, 1, .8, .9, .9, 1]), "gold", T(0, .69, -.36))
    m.add(ring(.10, .125, .03, 14, .006), "leather", T(0, .81, -.36)); m.add(ring(.10, .118, .03, 14, .006), "gold", T(0, .88, -.36))
    m.ball((0, .675, -.36), .042, "gold", 8, 6)
    m.cyl((.13, 1.05, -.24), (.13, 1.46, -.24), .02, "wood", n=7, c=.004)
    m.cyl((.13, 1.08, -.24), (.13, 1.13, -.24), .03, "gold", n=8, c=.006); m.cyl((.13, 1.40, -.24), (.13, 1.45, -.24), .03, "gold", n=8, c=.006)
    m.add(lathe([(0, 0), (.026, 0), (.036, .03), (0, .075)], 6, 15), "gold", T(.13, 1.46, -.24))
    fl = lambda k: (lambda u, v: (.15 + .27 * u * k, 1.42 - .16 * v + .02 * math.sin(u * 6) - .035 * (1 - abs(2 * v - 1)) * 0, -.24 + .015 * math.sin(u * 7)))
    flag = [(0, 0), (.27, .02), (.21, -.06), (.27, -.15), (0, -.15)]
    m.add(extrude(flag, .014, .004), "gold", T(.145, 1.41, -.24))
    m.add(extrude([(.0, -.02), (.235, -.005), (.185, -.06), (.235, -.13), (0, -.13)], .022, .004), "ember_glow", T(.145, 1.41, -.24), tint=(.75, .62, .5))
    m.bone = None
    for s in (1, -1):
        strap(m, [(s * .13, .78, .17), (s * .15, .97, .13), (s * .14, 1.03, 0), (s * .13, 1.0, -.21)], .04)
    return m


def head(m, y, r, skin="skin", eye="leather", brow="hair", female=False, squint=0.0):
    """Dau nguoi cach dieu: so + cam, mat, may, mui, mieng, tai. y = tam mat."""
    rx, ry, rz = r
    m.bone = "Head"
    m.add(bodyloft([(y - ry * 1.02, rx * .30, rz * .30, rz * .30), (y - ry * .90, rx * .56, rz * .58, rz * .20), (y - ry * .60, rx * .84, rz * .84, rz * .07), (y - ry * .15, rx * .98, rz * .96, 0), (y + ry * .35, rx, rz, -rz * .02), (y + ry * .75, rx * .80, rz * .84, -rz * .04), (y + ry, rx * .35, rz * .38, -rz * .05)], 20, 60, 2.15), skin, ao=.55, free=True)
    m.add(tube([(0, y - ry * 1.25, -rz * .1), (0, y - ry * .7, -rz * .05)], rx * .50, 10), skin, tint=.9)

    def on(x, yy, k=0.0):                             # diem tren mat
        z = rz * .985 * math.sqrt(max(.05, 1 - (x / rx) ** 2)) * (1 - .10 * max(0, (y - yy) / ry)) + rz * .02
        return V(x, yy, z + k)
    for s in (1, -1):                                 # mat/may/mieng gan phang: chu yeu de can anh, net ve lay tu concept
        ex, ey = s * rx * .40, y - ry * .02
        c = on(ex, ey, -.001)
        F = frame(c, c + V(s * .32, 0, 1).normalized(), (1, 0, 0))
        h = ry * (.20 if female else .165)
        m.add(ball(10, 4), "linen", F @ S(rx * .20, rz * .02, h * .92), ao=.2, free=True)
        m.add(ball(10, 4), eye, F @ T(-s * rx * .02, rz * .008, 0) @ S(rx * .142, rz * .02, h * .86), tint=.62, ao=.2, free=True)
        m.add(tube([on(ex - s * rx * .27, ey + ry * .235 - squint, -.002), on(ex + s * rx * .02, ey + ry * .325, -.001), on(ex + s * rx * .30, ey + ry * .27, -.003)], [rz * (.045 if female else .068), rz * (.05 if female else .08), rz * .025], 6, 60, flat=.3, hint=(0, 1, 0)), brow, tint=.75, ao=.2, free=True)
        m.ball((s * rx * 1.02, y - ry * .10, -rz * .10), (rx * .16, ry * .26, rz * .20), skin, 10, 6, rot=R("Y", 18 * s))
    k = .80 if female else 1.0
    m.add(tube([on(0, y - ry * .02, -.006), on(0, y - ry * .24, rz * .10 * k), on(0, y - ry * .34, rz * .13 * k), on(0, y - ry * .42, rz * .0)], [rx * .06, rx * .11 * k, rx * .13 * k, rx * .07], 7, 70), skin, tint=1.03, free=True)
    m.bone = None


def lock(m, pts, r, mat="hair", flat=.62, tint=1.0, n=6, hint=(1, 0, 0)):
    """Lon toc thon nhon."""
    k = len(pts)
    prof = [.55, 1.0, .85, .5, .06] if k == 5 else [.6, 1.0, .7, .05]
    m.add(tube(pts, [r * p for p in prof], n, 60, flat=flat, hint=hint), mat, tint=tint)


def an():
    m = Model("an", tile_m=.55, ao_dist=.3)
    m.scale = 1.08
    m.part("Body")
    rig(m, .50, .78, 1.08, 1.54, (.215, .99, 0), (.33, .84, 0), (.415, .70, .02), (.465, .57, .05), .155, .31, .12, .2)
    legs(m, .13, .11, .10, "dark")
    for s in (1, -1):
        cuffband(m, s, "LowerLeg", (s * .157, .165, 0), .118, .05, "iron", flare=1.06, tint=1.1)
        cuffband(m, s, "LowerLeg", (s * .155, .305, 0), .130, .065, "iron", tint=.95)
        m.bone = SIDE[s] + "LowerLeg"
        m.add(extrude([(-.055, -.065), (.055, -.065), (.082, 0), (.055, .068), (-.055, .068), (-.082, 0)], .06, .02), "iron", T(s * .158, .32, .125) @ R("Y", 6 * s) @ S(1.12, 1.12, 1), tint=1.15)
        for q in (-1, 1):
            m.rivet((s * .158 + q * .066, .32, .150), (0, 0, 1), .022, n=6)
        m.bone = None
        boot(m, s, s * .165, .225, .345, .16, "iron", "dark", None, tint=.85, sole_tint=1.05, turn=6)
        m.bone = SIDE[s] + "Foot"; m.push(T(s * .165, 0, .02) @ R("Y", 6 * s)); m.box((.155, .055, .115), (0, .118, .112), "gold", .018, rot=R("X", 24)); m.pop(); m.bone = None
    torso(m, [(.48, .185, .155), (.62, .175, .15), (.76, .18, .15), (.92, .215, .165), (1.02, .185, .14), (1.08, .08, .08)], "linen", tint=.95)
    m.bone = "Chest"                                  # yem tap de
    m.add(sheet(lambda u, v: ((u - .5) * (.24 + .10 * v), .965 - .23 * v, .168 + .012 * math.sin(3 * v) - .055 * (2 * u - 1) ** 2), 4, 3, .024, 40), "leather")
    m.add(sheet(lambda u, v: ((u - .5) * .30, .95 - .20 * v, -.155 - .012 * math.sin(3 * v) + .05 * (2 * u - 1) ** 2), 4, 2, .02, 40), "dark", S(1, 1, 1), tint=.9)
    m.bone = None
    for s in (1, -1):
        strap(m, [(s * .115, .93, .172), (s * .15, 1.03, .10), (s * .135, 1.065, -.02), (0, .90, -.18), (-s * .13, .76, -.155)], .055)
        m.bone = "Chest"
        m.push(T(s * .118, .945, .178) @ R("X", -18) @ R("Z", -12 * s))
        for a in (-1, 1):
            m.box((.085, .018, .022), (0, a * .034, .008), "gold", .005); m.box((.018, .086, .022), (a * .034, 0, .008), "gold", .005)
        m.pop(); m.bone = None
    m.bone = "Chest"
    m.box((.11, .11, .02), (0, .895, -.19), "gold", .008, rot=R("Z", 45))
    for i in range(3):                               # tui co le
        x = (i - 1) * .062
        m.box((.052, .082, .035), (x, .815, .190), "leather", .01, tint=1.15)
        m.beam((x, .83, .196), (x, .895, .196), .014, .010, "iron", .003, tint=1.35)
        m.add(extrude([(-.02, 0), (.02, 0), (.026, .024), (.018, .044), (.008, .044), (.006, .022), (-.006, .022), (-.008, .044), (-.018, .044), (-.026, .024)], .012, .003), "iron", T(x, .888, .196), tint=1.4)
    m.bone = None
    skirt(m, .72, .46, (.195, .165), (.255, .215), "leather", rim="leather", tint=.82)
    m.bone = "Hips"
    m.add(sheet(lambda u, v: ((u - .5) * (.27 + .05 * v), .665 - .215 * v, .186 + .058 * v - .05 * (2 * u - 1) ** 2), 4, 2, .026, 40), "leather", tint=1.08)
    for x, y in ((-.115, .635), (.115, .635), (-.135, .475), (.135, .475)):
        m.rivet((x, y, .200 + (.665 - y) * .26 - .038), (0, 0, 1), .015, n=6)
    m.gem((.065, .555, .225), .045, .075, .02, rot=R("X", -12))
    m.bone = None
    belt(m, .715, .205, .178, .068, buckle=(.135, .115))
    # bua ben hong
    m.bone = "Hips"
    m.push(T(.235, .575, .165) @ R("Y", 20))
    m.cyl((0, -.135, 0), (0, .10, 0), .026, "wood", n=8, tint=.75)
    m.cyl((0, -.14, 0), (0, -.09, 0), .034, "gold", n=8); m.cyl((0, .005, 0), (0, .04, 0), .033, "gold", n=8)
    m.box((.165, .105, .105), (0, .115, 0), "iron", .022, tint=1.35)
    m.box((.075, .02, .075), (0, .168, 0), "gold", .008); m.box((.07, .07, .02), (0, .115, .052), "gold", .008)
    m.pop(); m.bone = None
    # tay: ao xan, cang tay tran
    arms(m, (.092, .078, .062), "linen", (.185, .99, 0), "skin")
    for s in (1, -1):
        m.bone = SIDE[s] + "UpperArm"; m.ball((s * .205, .965, 0), (.112, .108, .112), "linen", 12, 8); m.bone = None
        c, d = along(m, s, "sh", "el", .93)
        cuffband(m, s, "UpperArm", c, .098, .062, "linen", d, 1.03)
        cuffband(m, s, "UpperArm", c + d * .03, .092, .03, "linen", d, tint=.9)
        m.bone = SIDE[s] + "UpperArm"; m.rivet(c + V(s * .085, .055, .035), (s, .6, .4), .022); m.bone = None
        hand(m, s, along(m, s, "el", "wr", .94)[0], .140, "skin", (.24, -1, .15))
    scarf(m, 1.075, .125, "teal", 2, .05, drop=.03)
    m.bone = "Chest"
    m.add(sheet(lambda u, v: ((u - .5) * .27 * (1 - v) ** .8, 1.075 - .17 * v, .152 + .035 * math.sin(2.4 * v) - .05 * (2 * u - 1) ** 2 * (1 - v)), 4, 3, .02, 50), "teal")
    m.add(sheet(lambda u, v: ((.5 - u) * .30 * (1 - v) ** .8, 1.085 - .22 * v, -.145 - .055 * math.sin(2.4 * v) + .05 * (2 * u - 1) ** 2 * (1 - v)), 4, 3, .02, 50), "teal", tint=.95)
    m.bone = None
    Y = 1.285
    head(m, Y, (.148, .165, .150), squint=.010)
    # toc roi
    m.bone = "Head"
    m.add(dome(1, 14, 5, -30, 90, 60), "hair", T(0, Y + .055, -.022) @ R("X", -14) @ S(.162, .155, .160))
    rnd = random.Random(5)
    C = V(0, Y + .055, -.018)
    for el, cnt, dl, r in ((80, 4, 50, .085), (54, 8, 52, .088), (26, 10, 46, .082), (-2, 9, 36, .070)):
        for k in range(cnt):
            az = 360 * (k + .5 * (el in (54, -2))) / cnt + rnd.uniform(-8, 8)
            if math.cos(math.radians(az)) > (.45 if el > 0 else .05) and el < 60:
                continue
            tw = rnd.uniform(-20, 20)
            pt = lambda e, k_, a: C + V(math.cos(math.radians(e)) * math.sin(math.radians(a)) * .152, math.sin(math.radians(e)) * .150, math.cos(math.radians(e)) * math.cos(math.radians(a)) * .155) * k_
            path = [pt(el, .98, az), pt(el - dl * .3, 1.09, az + tw * .3), pt(el - dl * .65, 1.13, az + tw * .7), pt(el - dl, 1.34 + rnd.uniform(0, .10), az + tw) + V(0, .045 if el > 0 else -.03, 0)]
            lock(m, path, r * rnd.uniform(.92, 1.1), flat=.55, tint=rnd.uniform(.92, 1.14), hint=(math.cos(math.radians(az)), 0, -math.sin(math.radians(az))))
    for x, dx, L, r in ((-.11, -.05, .10, .055), (-.06, -.06, .085, .062), (.0, -.05, .06, .066), (.05, .05, .07, .064), (.105, .045, .10, .055)):  # mai
        p = V(x * .75, Y + .175, .095)
        lock(m, [p, p + V(dx * .5, .0, .035), p + V(dx, -.045, .056), p + V(dx * 1.5, -.05 - L * .45, .050)], r, tint=1.08)
    for s in (1, -1):
        lock(m, [(s * .140, Y + .09, .06), (s * .160, Y + .04, .065), (s * .158, Y - .02, .062), (s * .145, Y - .06, .065)], .032, tint=.95)
    m.bone = None
    return m


def linh():
    m = Model("linh", tile_m=.55, ao_dist=.3)
    m.scale = 1.05
    m.part("Body")
    rig(m, .58, .82, 1.09, 1.52, (.165, 1.01, 0), (.26, .87, 0), (.355, .72, .02), (.40, .60, .05), .115, .36, .12, .19)
    # quan
    for s in (1, -1):
        n = SIDE[s]
        limb(m, s, (s * .095, .60, 0), (s * .125, .38, .01), (s * .135, .22, 0), .115, .098, .098, "dark", n + "UpperLeg", n + "LowerLeg", n=10)
        m.bone = n + "UpperLeg"; m.box((.10, .10, .02), (s * .13, .41, .098), "dark", .012, rot=R("X", -6), tint=1.18); m.bone = None
        cuffband(m, s, "LowerLeg", (s * .138, .262, 0), .112, .055, "dark", flare=1.04, tint=1.2)
        cuffband(m, s, "LowerLeg", (s * .14, .165, 0), .078, .10, "leather", flare=1.05)
        cuffband(m, s, "LowerLeg", (s * .14, .185, 0), .085, .03, "leather", tint=.75)
        m.bone = n + "LowerLeg"; m.box((.04, .04, .015), (s * .14, .185, .092), "gold", .005); m.bone = None
        boot(m, s, s * .145, .17, .29, .125, "leather", "dark", "gold", tint=.85, turn=8)
    m.bone = "Hips"; m.add(bodyloft([(.54, .150, .125), (.60, .178, .148), (.68, .172, .145), (.71, .150, .130)], 14, 45, 2.4), "dark"); m.bone = None
    torso(m, [(.60, .150, .125), (.66, .155, .13), (.76, .128, .115), (.84, .135, .125), (.92, .165, .145), (1.0, .150, .115), (1.07, .065, .065)], "linen", .62, .82, tint=.95)
    torso(m, [(.70, .142, .125), (.76, .134, .121), (.84, .141, .131), (.905, .172, .154), (.955, .165, .140)], "leather", .62, .82, tint=.9)
    m.bone = "Chest"
    m.box((.10, .026, .02), (0, .835, .137), "leather", .006, tint=1.2); m.box((.035, .038, .02), (.0, .835, .145), "gold", .006)
    m.bone = None
    for s in (1, -1):
        strap(m, [(s * .085, .93, .145), (s * .115, 1.02, .09), (s * .11, 1.045, 0), (s * .10, .96, -.12)], .04)
    belt(m, .685, .172, .15, .06, buckle=(.125, .10))
    belt(m, .73, .145, .13, .035, buckle=(.05, .04))
    m.bone = "Hips"
    m.push(T(-.165, .555, .13) @ R("Y", -22))         # tui do nghe
    m.box((.155, .165, .085), (0, 0, 0), "leather", .024, tint=1.1)
    m.box((.165, .075, .095), (0, .058, .004), "leather", .02, tint=1.3)
    m.box((.034, .075, .02), (0, .01, .05), "gold", .006); m.rivet((0, -.055, .042), (0, 0, 1), .014, n=6)
    m.beam((.02, .06, 0), (.035, .15, 0), .026, .016, "iron", .004, tint=1.4)
    m.add(extrude([(-.03, 0), (.03, 0), (.042, .035), (.028, .068), (.012, .068), (.010, .035), (-.010, .035), (-.012, .068), (-.028, .068), (-.042, .035)], .018, .004), "iron", T(.038, .135, 0) @ R("Z", -14), tint=1.45)
    m.pop()
    m.add(torus(.022, .007, 8, 4), "gold", T(.115, .655, .15) @ R("X", 90))
    m.cyl((.115, .60, .155), (.115, .632, .155), .024, "gold", n=8, c=.006)
    m.gem((.115, .555, .158), .058, .11, .026)
    m.add(extrude([(-.05, .06), (.05, .06), (.055, -.08), (-.04, -.09)], .025, .008), "leather", T(.178, .60, .02) @ R("Y", 85), tint=.8)
    m.bone = None
    arms(m, (.072, .062, .048), "linen", (.145, 1.01, 0), "skin")
    for s in (1, -1):
        c, d = along(m, s, "sh", "el", .82)
        cuffband(m, s, "UpperArm", c, .083, .06, "linen", d, 1.04)
        cuffband(m, s, "UpperArm", c + d * .035, .078, .03, "linen", d, tint=.9)
        c, d = along(m, s, "el", "wr", .78)
        cuffband(m, s, "LowerArm", c, .062, .095, "leather", d, .9, .8)
        cuffband(m, s, "LowerArm", c + d * .025, .068, .022, "leather", d, tint=1.2)
        m.bone = SIDE[s] + "LowerArm"; m.box((.03, .03, .012), c + d * .025 + V(s * .045, .02, .045), "gold", .004, rot=R("Y", 45 * s)); m.bone = None
        hand(m, s, along(m, s, "el", "wr", 1.0)[0], .100, "leather", (.32, -1, .18), tint=.7, fingers="skin", ftint=1.0)
    scarf(m, 1.055, .105, "teal", 3, .042, drop=.02)
    # khan choang vai trai
    m.bone = "Chest"

    def cp(g=0.0):
        def fn(u, v):
            a = math.radians(35 + 175 * u)
            rx, rz = .115 + .125 * v, .10 + .10 * v
            tail = max(0, 1 - abs(u - .78) / .30) * .20 * v
            return ((rx + g) * math.sin(a) + .01, 1.075 - .16 * v - .05 * v * v - tail, (rz + g) * math.cos(a) - .01)
        return fn
    m.add(sheet(cp(), 10, 4, .018, 50), "gold")
    f = cp(.012)
    m.add(sheet(lambda u, v: V(f(.02 + .96 * u, v * .93)), 10, 4, .014, 50), "teal")
    for k, p in enumerate(((.125, 1.03, .105), (.165, 1.015, .075))):
        m.push(T(*p) @ R("Y", 40 + 14 * k) @ R("X", -30) @ R("Z", -18)); m.box((.055, .062, .022), (0, 0, .01), "gold", .008); m.rivet((0, 0, .02), (0, 0, 1), .010, n=6); m.pop()
    m.bone = None
    Y = 1.285
    head(m, Y, (.135, .155, .138), female=True)
    m.bone = "Head"
    m.add(dome(1, 16, 6, -38, 90, 60), "hair", T(0, Y + .045, -.028) @ R("X", -20) @ S(.158, .168, .162))
    m.ball((0, Y - .045, -.10), (.125, .125, .10), "hair", 12, 8, tint=.95)
    for s, pts in ((1, 1), (-1, 1)):                  # mai re ngoi
        for k, (x0, x1, y1, r) in enumerate(((.012, .085, .045, .050), (.03, .125, .005, .050), (.06, .150, -.055, .042))):
            lock(m, [(s * x0, Y + .175 - .012 * k, .085 - .02 * k), (s * (x0 + (x1 - x0) * .45), Y + .155 - .02 * k, .135 - .025 * k), (s * x1 * .98, Y + y1 + .04, .125 - .035 * k), (s * x1 * 1.02, Y + y1 - .035, .10 - .03 * k)], r, tint=1.08 - .05 * k)
        lock(m, [(s * .135, Y + .05, .03), (s * .158, Y - .01, .035), (s * .155, Y - .075, .04), (s * .185, Y - .125, .055)], .036)
        lock(m, [(s * .13, Y - .02, -.05), (s * .155, Y - .07, -.04), (s * .16, Y - .11, -.02), (s * .20, Y - .13, .0)], .034, tint=.92)
    m.bone = "Chest"                                  # bim toc vat vai phai
    path = [V(-.075, Y - .13, -.08), V(-.125, Y - .185, .03), V(-.13, Y - .25, .115), V(-.125, Y - .32, .155), V(-.12, Y - .39, .165), V(-.118, Y - .44, .165)]
    for i in range(len(path) - 1):
        a, b = path[i], path[i + 1]
        c = (a + b) / 2
        for s in (1, -1):
            m.add(ball(8, 5), "hair", frame(c, b) @ T(s * .017, s * .012, 0) @ R("Z", 26 * s) @ S(.030 - .002 * i, .050, .032 - .002 * i), tint=1.05 if s > 0 else .92)
    m.cyl(path[-1] + V(0, .005, 0), path[-1] + V(0, -.025, 0), .026, "gold", n=8, c=.005)
    q = path[-1]
    lock(m, [q + V(0, -.02, 0), q + V(-.004, -.05, .004), q + V(.004, -.085, .002), q + V(0, -.125, -.004)], .030)
    m.bone = "Head"                                   # kinh bao ho
    m.push(T(0, Y + .115, -.02) @ R("X", -34))
    m.add(ring(.150, .166, .032, 18, .004), "leather", T(0, -.012, .002) @ S(1, 1, .98), tint=1.0)
    for s in (1, -1):
        G = T(s * .062, .008, .158) @ R("Y", 20 * s) @ R("X", 90)
        m.add(ring(.036, .056, .05, 14, .008), "gold", G)
        m.add(cyl(.040, .03, 12, .004), "teal", G @ T(0, -.012, 0), tint=(1.0, 1.25, 1.25))
        m.add(ball(6, 4), "linen", G @ T(-.012, .02, -.012) @ S(.009, .004, .006), ao=0)
    m.box((.03, .022, .03), (0, .008, .172), "gold", .006)
    m.pop()
    m.bone = None
    return m


def bronze_armor():
    m = Model("bronze_armor", tile_m=.6, ao_dist=.42)
    m.scale = 1.9
    m.part("Body")
    rig(m, .50, .80, 1.14, 1.42, (.34, 1.06, 0), (.46, .80, 0), (.52, .62, .03), (.54, .42, .06), .235, .31, .13, .24)
    legs(m, .165, .145, .14, "iron")
    for s in (1, -1):
        cuffband(m, s, "LowerLeg", (s * .238, .335, .0), .160, .045, "gold", rivets=0)
        cuffband(m, s, "LowerLeg", (s * .24, .19, 0), .162, .045, "gold")
        m.bone = SIDE[s] + "LowerLeg"
        m.add(extrude([(-.10, .05), (-.06, -.06), (0, -.085), (.06, -.06), (.10, .05), (.045, .085), (-.045, .085)], .08, .03), "gold", T(s * .245, .315, .165) @ R("Y", 9 * s) @ S(1.12))
        m.bone = None
        boot(m, s, s * .25, .325, .47, .19, "iron", "iron", "gold", sole_tint=.95, toe_rivets=True, turn=8)
    torso(m, [(.48, .27, .225), (.62, .265, .23), (.78, .30, .25), (.96, .37, .29), (1.08, .33, .26), (1.16, .19, .18)], "iron", .58, .80)
    m.bone = "Chest"                                  # giap nguc dong chu M
    M_ = lambda t: [.0, .055, .02, .07, .16][min(4, int(round(abs(t) * 4)))]
    chestplate(m, .83, 1.09, (.24, .30, .30, .24), .37, .29, "gold", out=.02, ridge=.045, th=.05, tint=1, vcut=M_)
    m.bone = "Chest"
    m.stud((0, .985, .355), (0, .05, 1), .17, .05, hint=(1, 1, 0))
    m.add(lathe([(.17, 0), (.245, 0), (.262, .025), (.24, .10), (.19, .11), (.17, .02)], 14, 30, .5, [.7, 1, .85, 1, .5]), "iron", T(0, 1.075, -.03) @ R("X", 17) @ S(1, .75, 1), tint=1.05)
    m.add(ring(.225, .272, .026, 14, .006), "gold", T(0, 1.08, -.03) @ R("X", 17))
    m.bone = None
    skirt(m, .66, .46, (.29, .245), (.345, .27), "iron", tint=.9)
    m.bone = "Hips"
    for a in (36, -36, 82, -82, 128, -128):
        t = math.radians(a)
        m.push(T(.335 * math.sin(t), .545, .262 * math.cos(t)) @ R("Y", a) @ R("X", -16))
        m.box((.22, .27, .04), (0, 0, .02), "iron", .014, tint=1.1)
        m.box((.225, .05, .05), (0, -.115, .02), "gold", .012); m.rivet((0, -.115, .045), (0, 0, 1), .015, n=6)
        m.pop()
    m.bone = None
    belt(m, .70, .305, .262, .10, buckle=(.20, .16), inner="gold")
    m.bone = "Hips"; m.stud((0, .70, .275), (0, 0, 1), .11, .035)
    for a in (28, -28, 55, -55):
        t = math.radians(a); m.rivet((.306 * math.sin(t), .70, .266 * math.cos(t) + .006), (math.sin(t), 0, math.cos(t)), .022, n=6)
    m.bone = None
    tri = [(0, .10), (.075, .24), (.032, .235), (.032, .44), (.115, .43), (.115, .30), (.085, .30), (.15, .19), (.215, .30), (.185, .30), (.185, .47), (.13, .53), (.034, .54), (.034, .70), (.075, .73), (0, .86)]
    em = [[(x, y) for x, y in tri] + [(-x, y) for x, y in tri[-2:0:-1]]]
    tabard(m, .645, .22, .235, .295, .335, "red", "gold", fork=False, w1=.225, emblem=em)
    tabard(m, .645, .25, .235, .28, .315, "red", "gold", fork=False, w1=.225, back=True)
    arms(m, (.155, .135, .115), "iron", (.32, 1.04, 0))
    for s in (1, -1):
        pauldron(m, s, (s * .425, 1.035, 0), .218, rim="gold", rimt=1, tilt=11, sq=(.98, 1.28, 1.2), n=14, band="gold")
        m.bone = SIDE[s] + "UpperArm"
        m.rivet((s * .535, 1.16, .155), (s * .6, .55, .75), .058)
        M = frame((s * .305, 1.05, .262), (s * .28, 1.055, 1.262)); m.add(cyl(.055, .035, 10, .01), "gold", M); m.add(dome(.034, 8, 2), "gold", M @ T(0, .03, 0))
        m.bone = None
        c, d = along(m, s, "el", "wr", .45)
        cuffband(m, s, "LowerArm", c, .142, .20, "iron", d, .96, 1.05)
        cuffband(m, s, "LowerArm", c + d * .085, .160, .07, "gold", d, rivets=6)
        cuffband(m, s, "LowerArm", c - d * .10, .145, .055, "gold", d, rivets=6)
        hand(m, s, along(m, s, "el", "wr", .92)[0], .24, "iron", (.05, -1, .1), fist=True, tint=.95)
        strap(m, [(s * .20, 1.0, .275), (s * .24, 1.12, .18), (s * .22, 1.15, 0)], .055)
    m.push(T(0, .035, .025))
    m.bone = "Head"
    m.add(dome(1, 14, 5, 0, 90, 50), "iron", T(0, 1.25, 0) @ S(.125, .145, .14))
    m.add(bodyloft([(1.12, .09, .10, 0), (1.25, .118, .128, 0)], 12, 50, 2.2), "iron", tint=.6)
    slit(m, 1.235, .142, .265, .034, bend=.115, gap=.03, slant=.012, tint=(1, .38, .32))
    visor(m, 80, lambda t: 1.218 + .014 * abs(t), lambda t: 1.10 + .045 * abs(t), lambda t, v: .150 + .022 * (1 - abs(t)), "gold", .022, 8, 2)
    visor(m, 80, lambda t: 1.295, lambda t: 1.25 + .018 * abs(t), lambda t, v: .152 + .02 * (1 - abs(t)), "gold", .024, 8, 1)
    m.beam((0, 1.19, .178), (0, 1.29, .176), .024, .022, "gold", .005)
    m.box((.018, .10, .012), (0, 1.145, .172), "dark", .003, tint=.4)
    for s in (1, -1):
        m.cyl((s * .115, 1.24, -.01), (s * .15, 1.24, -.01), .034, "gold", n=8)
    crest(m, 1.25, .155, .158, .05, 14, 165, "gold", .055, 0, 1, n=8)
    m.pop()
    m.bone = "Chest"                                  # bua lon sau lung
    a, b = V(-.36, .50, -.33), V(.33, 1.27, -.36)
    M = frame(a, b, (0, 0, 1)); L = (b - a).length
    m.add(cyl(.042, L, 8), "leather", M, tint=.75)
    m.add(box((.11, .12, .11), .025), "gold", M @ T(0, .02, 0))
    for t in (.36, .58):
        m.add(box((.12, .035, .13), .01), "gold", M @ T(0, L * t - .055, 0)); m.add(box((.12, .035, .13), .01), "gold", M @ T(0, L * t + .055, 0))
        m.add(box((.115, .10, .11), .01), "leather", M @ T(0, L * t, 0))
    m.add(cyl(.066, .06, 8), "gold", M @ T(0, L - .09, 0))
    H = M @ T(0, L + .06, 0)
    m.add(box((.23, .24, .44), .035), "iron", H, tint=1.05)
    for q in (-1, 1):
        m.add(box((.26, .27, .11), .03), "gold", H @ T(0, 0, q * .165))
        for u in (-1, 1):
            m.add(dome(.022, 6, 2), "gold", H @ T(u * .07, .134, q * .165)); m.add(dome(.022, 6, 2), "gold", H @ T(u * .13, .06, q * .165) @ R("Z", -90 * u))
    m.bone = None
    strap(m, [(-.30, 1.08, .12), (-.24, 1.14, -.12), (.02, .92, -.305), (.30, .74, -.22)], .06)
    return m


def reel(m, p, r=.155, w=.27, k=3):
    """Cuon xich deo vai cua Ke Pha Xich."""
    x, y, z = p
    for e in (-1, 1):
        M = frame((x + e * w * .36, y, z), (x + e * w * .36 + 1, y, z), (0, 1, 0))
        m.add(ring(r * .55, r, w * .19, 16, .010), "gold", M)
        m.add(cyl(r * .60, w * .13, 12, .006), "iron", M @ T(0, -w * .065, 0))
        m.add(cyl(r * .28, w * .40, 8, .008), "gold", M @ T(0, -w * .20, 0))
    m.cyl((x - w * .62, y, z), (x + w * .62, y, z), r * .17, "iron", n=8, tint=1.15)
    m.cyl((x - w * .34, y, z), (x + w * .34, y, z), r * .50, "iron", n=10, tint=.7)
    for i in range(k):
        xx = x + (i - (k - 1) / 2) * w * .175
        m.chain([(xx, y + r * .72 * math.cos(math.radians(t)), z + r * .72 * math.sin(math.radians(t))) for t in range(0, 361, 24)], L=.105, W=.070, r=.017, seg=6, n=4)


def chainbreaker():
    m = Model("chainbreaker", tile_m=.6, ao_dist=.42)
    m.scale = 1.85
    m.part("Body")
    rig(m, .50, .80, 1.14, 1.45, (.33, 1.02, 0), (.47, .82, 0), (.57, .60, .03), (.615, .42, .05), .22, .32, .13, .24)
    legs(m, .155, .14, .135, "iron")
    for s in (1, -1):
        cuffband(m, s, "LowerLeg", (s * .225, .30, 0), .150, .10, "iron", flare=1.05, tint=1.12)
        cuffband(m, s, "LowerLeg", (s * .225, .205, 0), .158, .07, "iron", tint=.85)
        boot(m, s, s * .235, .335, .48, .19, "iron", "iron", None, sole_tint=.95, turn=8)
        m.bone = SIDE[s] + "Foot"; m.push(T(s * .235, 0, .02) @ R("Y", 8 * s))
        m.box((.18, .075, .13), (0, .115, .185), "gold", .022, rot=R("X", 24)); m.rivet((s * .168, .09, -.09), (s, 0, 0), .03); m.pop(); m.bone = None
    torso(m, [(.48, .265, .22), (.62, .265, .225), (.78, .29, .24), (.94, .33, .255), (1.08, .29, .23), (1.15, .17, .16)], "iron", .58, .80, tint=.9)
    m.bone = "Chest"
    m.box((.24, .24, .09), (0, .94, .215), "iron", .03, tint=1.12)
    m.add(lathe([(.14, 0), (.20, 0), (.215, .03), (.185, .11), (.14, .12)], 10, 25, .5, [.7, 1, .85, 1]), "iron", T(0, 1.09, .0) @ R("X", 10), tint=1.15)
    m.bone = None
    # ao khoac rach: than sau + hai vat truoc
    m.blend = ("Hips", "Chest", (0, .72, 0), (0, 1, 0), .2)
    rag = [0, .07, -.05, .06, .0, .09, -.04, .05, -.06, .08, 0, .07, -.03]

    def coat(u, v):
        a0 = 37 - 10 * v                             # hai vat truoc khep dan xuong duoi
        a = math.radians(a0 + (360 - 2 * a0) * u)
        rx, rz = (.35 - .03 * math.sin(math.pi * min(1, v * 1.7)) + .12 * max(0, v - .45) / .55), (.290 - .015 * math.sin(math.pi * min(1, v * 1.7)) + .11 * max(0, v - .45) / .55)
        y = 1.17 - .89 * v + rag[int(round(u * 12))] * (v > .95) + (.05 if int(round(u * 24)) % 2 else 0) * (v > .95)
        return (rx * math.sin(a), y, rz * math.cos(a))
    m.add(sheet(coat, 24, 7, .022, 45), "rust")
    m.blend = None
    m.bone = "Chest"
    for s in (1, -1):                                 # ve ao
        m.add(extrude([(.03, -.02), (.12, .02), (.13, .30), (.05, .37), (-.01, .22)], .035, .008), "rust", T(s * .165, .80, .262) @ R("Y", 24 * s) @ R("X", -6) @ S(s, 1, 1), tint=1.12)
        m.add(tube([(s * .10, 1.17, .16), (s * .19, 1.18, .05), (s * .20, 1.17, -.08), (s * .12, 1.165, -.19)], [.04, .055, .055, .045], 6, 50, flat=.6), "rust", tint=1.08)
    m.box((.34, .155, .07), (0, 1.125, -.27), "iron", .02, tint=1.05)
    for s in (1, -1):
        m.rivet((s * .12, 1.14, -.305), (0, 0, -1), .024, n=6)
    m.bone = None
    belt(m, .745, .335, .30, .10, "iron", buckle=(.02, .02))
    m.bone = "Hips"
    oc = [(.085 * k, .11 * j) for k, j in ((-.6, -1), (.6, -1), (1, -.55), (1, .55), (.6, 1), (-.6, 1), (-1, .55), (-1, -.55))]
    m.add(extrude(oc, .05, .014), "gold", T(0, .735, .285)); m.box((.085, .12, .02), (0, .735, .31), "leather", .01, tint=.8)
    m.box((.17, .12, .05), (0, .755, -.325), "gold", .02); m.box((.085, .11, .05), (0, .87, -.325), "gold", .02)
    for s in (1, -1):
        for k, (x, z) in enumerate(((.155, .27), (.245, .195))):
            m.push(T(s * x, .62, z) @ R("Y", 38 * s * (k + .3))); m.box((.095, .11, .045), (0, 0, 0), "leather", .012); m.pop()
        for x in (.12, .20):
            m.push(T(s * x, .61, -.325) @ R("X", 12)); m.box((.05, .15, .03), (0, 0, 0), "leather", .008); m.rivet((0, .04, -.015), (0, 0, -1), .014, n=6); m.pop()
    m.add(extrude([(-.075, 0), (.075, 0), (.085, -.20), (-.085, -.20)], .035, .01), "gold", T(0, .655, .285)); m.add(extrude([(-.055, 0), (.055, 0), (.063, -.165), (-.063, -.165)], .045, .008), "iron", T(0, .655, .285))
    m.bone = None
    m.bone = "Chest"                                  # xich cheo nguc
    for s in (1, -1):
        m.chain([(s * .235, 1.09, .19), (s * .15, 1.0, .285), (0, .90, .315), (-s * .15, .80, .30), (-s * .27, .755, .235)], L=.128, W=.086, r=.021, seg=8, n=5, start=s > 0, tint=1.3)
        m.chain([(s * .23, 1.22, -.22), (s * .19, 1.08, -.325), (s * .09, .94, -.345), (0, .90, -.345)], L=.128, W=.086, r=.021, seg=8, n=5, tint=1.3)
    m.bone = None
    arms(m, (.15, .135, .125), "iron", (.31, 1.0, 0))
    for s in (1, -1):
        c, d = along(m, s, "sh", "el", .30)
        cuffband(m, s, "UpperArm", c, .160, .15, "rust", d, 1.12)
        c, d = along(m, s, "el", "wr", .10)
        cuffband(m, s, "LowerArm", c, .150, .14, "iron", d, 1.0, 1.15)
        c2, _ = along(m, s, "el", "wr", .55)
        cuffband(m, s, "LowerArm", c2, .142, .09, "iron", d, 1.0, .9)
        m.bone = SIDE[s] + "LowerArm"
        o = V(s * .80, .28, .35).normalized()
        F = frame(c + d * .03 + o * .135, c - d * .15 + o * .135, tuple(o))
        m.add(box((.05, .20, .11), .016), "iron", F @ T(0, .06, 0), tint=1.2); m.add(box((.06, .075, .12), .018), "gold", F @ T(0, -.02, 0))
        m.bone = None
        c3, _ = along(m, s, "el", "wr", .92)
        cuffband(m, s, "LowerArm", c3, .152, .075, "gold", d, rivets=6)
        # cang kep hinh dia
        m.bone = SIDE[s] + "Hand"
        W = along(m, s, "wr", "hd", .92)[0]
        for e in (1, -1):
            r1, r0 = .168, .048
            arc = [(e * (r1 * math.sin(math.radians(t)) + .008), r1 * math.cos(math.radians(t))) for t in range(4, 174, 24)] + [(e * .012, -r1 * .98)]
            inn = [(e * (r0 * math.sin(math.radians(t)) + .010), r0 * math.cos(math.radians(t))) for t in range(150, 10, -30)] + [(e * .010, r0)]
            m.add(extrude(arc + inn, .125, .016), "iron", T(*W) @ R("Y", 24 * s) @ R("Z", 13 * s), tint=1.2)
        m.bone = None
        # giap vai + cuon xich
        m.bone = "Chest"
        m.push(T(s * .385, 1.115, -.03) @ R("Z", -9 * s))
        m.box((.34, .085, .36), (0, 0, 0), "iron", .028, tint=1.05)
        m.box((.30, .06, .30), (0, .06, -.01), "iron", .02, tint=1.15)
        m.box((.115, .115, .06), (0, .0, .185), "gold", .02, rot=R("X", -14)); m.rivet((0, .0, .215), (0, 0, 1), .022, n=6)
        m.box((.10, .10, .06), (0, .0, -.185), "gold", .02); m.pop()
        m.beam((s * .22, 1.10, -.12), (s * .235, 1.315, -.155), .05, .12, "iron", .012, tint=1.1); m.beam((s * .555, 1.08, -.12), (s * .545, 1.305, -.155), .045, .10, "iron", .012, tint=1.1)
        reel(m, (s * .39, 1.315, -.155), .165)
        m.bone = None
    m.bone = "Head"
    m.add(bodyloft([(1.13, .10, .105, 0), (1.20, .122, .130, 0), (1.34, .125, .132, 0), (1.41, .095, .105, 0), (1.44, .05, .06, 0)], 10, 28, 2.8), "iron", tint=1.0)
    m.add(extrude([(-.105, 1.115), (.105, 1.115), (.122, 1.16), (.122, 1.262), (.045, 1.262), (0, 1.245), (-.045, 1.262), (-.122, 1.262), (-.122, 1.16)], .07, .018), "iron", T(0, 0, .115), tint=1.2)
    m.box((.27, .055, .10), (0, 1.335, .105), "iron", .018, tint=1.25)
    m.box((.20, .042, .02), (0, 1.285, .146), "ember_glow", .004, tint=(1, 1, .8))
    m.box((.075, .14, .06), (0, 1.375, .095), "iron", .018, rot=R("X", -32), tint=1.3)
    m.box((.08, .05, .20), (0, 1.445, -.01), "iron", .016, tint=1.3)
    for s in (1, -1):
        m.box((.035, .15, .13), (s * .128, 1.27, .03), "iron", .014, tint=1.12)
    m.bone = None
    return m


ASSETS = {
    "foot_soldier": ("enemies", foot_soldier), "runner": ("enemies", runner), "armored_guard": ("enemies", armored_guard),
    "chain_breaker": ("enemies", chain_breaker), "support_soldier": ("enemies", support_soldier),
    "an": ("characters", an), "linh": ("characters", linh),
    "bronze_armor": ("bosses", bronze_armor), "chainbreaker": ("bosses", chainbreaker),
}
