"""Hero, trang phuc va dau bua dot v08. Toa do do tu sheet (px -> met) roi paint.py nan khop tranh.
Moi model muon ten vat lieu cua bang chung nhung doi mau rieng trong paint.py (PAL)."""
import math
import random
from core import *
from core import lathe as _lathe
from humanoids import SIDE, rig, limb, boot, cuffband, hand, belt, scarf, strap, legs, arms, torso, along, head, lock


def lathe(prof, *a, **k):
    """Tien tron ve theo chieu nao cung duoc: mat luon quay ra ngoai (mat lon vao trong thi khong an son)."""
    area = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(prof, prof[1:] + prof[:1]))
    return _lathe(prof if area > 0 else prof[::-1], *a, **k)

rad = math.radians


def spikes(m, C, r, rows, seed, reach=(1.34, .10), tint=(.92, 1.12), front=.45, lift=.045):
    """Toc tua quanh dau; rows = (goc cao, so lon, do ru, be day)."""
    rnd = random.Random(seed); C = V(C)
    for el, cnt, dl, w in rows:
        for k in range(cnt):
            az = 360 * (k + .5) / cnt + rnd.uniform(-8, 8)
            if math.cos(rad(az)) > (front if el > 0 else .05) and el < 60:
                continue
            tw = rnd.uniform(-18, 18)
            pt = lambda e, q, a: C + V(math.cos(rad(e)) * math.sin(rad(a)) * r[0], math.sin(rad(e)) * r[1], math.cos(rad(e)) * math.cos(rad(a)) * r[2]) * q
            path = [pt(el, .98, az), pt(el - dl * .3, 1.09, az + tw * .3), pt(el - dl * .65, 1.13, az + tw * .7), pt(el - dl, reach[0] + rnd.uniform(0, reach[1]), az + tw) + V(0, lift if el > 0 else -.03, 0)]
            lock(m, path, w * rnd.uniform(.92, 1.1), flat=.55, tint=rnd.uniform(*tint), hint=(math.cos(rad(az)), 0, -math.sin(rad(az))))


def bulb(m, s, x, y0, y1, r, mat, tint=1.0, top=.9, low=.62, bone="LowerLeg"):
    """Ong quan phong."""
    n = SIDE[s]; h = y0 - y1
    m.blend = (n + "UpperLeg", n + bone, (s * x, y1 + h * .45, 0), (0, -1, 0), h * .5)
    m.add(loft([((s * x * k, y0 - h * t, 0), (r * q, 0, 0), (0, 0, r * q * 1.02), 2.3) for t, q, k in ((0, top, .72), (.3, .98, .9), (.62, 1.06, 1), (.86, .96, 1.02), (1, low, 1.02))], 12, 50), mat, tint=tint)
    m.blend = None


def sandal(m, s, x, w, L, sole, skin="skin", turn=7, z0=.03, h=.10, sh=.035, tint=1.0):
    """Ban chan tran, co de hoac khong."""
    m.bone = SIDE[s] + "Foot"; m.push(T(x, 0, z0) @ R("Y", turn * s))
    if sole:
        p = [(-w * .40, -L * .46), (w * .40, -L * .46), (w * .48, -L * .2), (w * .54, L * .24), (w * .40, L * .5), (-w * .40, L * .5), (-w * .54, L * .24), (-w * .48, -L * .2)]
        m.add(extrude(p, sh, .008), sole, T(0, sh / 2, 0) @ R("X", 90))
    b = sh if sole else 0
    m.add(bodyloft([(b, w * .42, L * .42, L * .0), (b + h * .4, w * .43, L * .41, 0), (b + h * .75, w * .36, L * .30, -L * .07), (b + h, w * .28, L * .18, -L * .16)], 12, 50, 2.5, (False, True)), skin, tint=tint)
    for i in range(4):
        m.ball(((i - 1.4) * w * .2, b + h * .26, L * (.42 - .03 * abs(i - 1))), (w * .115, h * .28, L * .09), skin, 8, 6, tint=tint * 1.03)
    m.pop(); m.bone = None


def wraps(m, s, bone, c, d, r, n, mat, gap=.03, h=.028, tilt=12, tint=1.0):
    for i in range(n):
        cuffband(m, s, bone, V(c) + V(d) * gap * i + V(0, .0, 0), r * (1 + .03 * (i % 2)), h, mat, V(d) + V(0, 0, math.sin(rad(tilt)) * (1 if i % 2 else -1)), tint=tint * (1 if i % 2 else .92))


def flap(m, y0, y1, x0, x1, w0, w1, z0, z1, mat, th=.02, bone="Hips", tip=0.0, bend=.02, back=False, tint=1.0, nu=3, nv=4):
    """Manh vai ru; tip = nhon them o giua mep duoi."""
    s = -1 if back else 1
    m.bone = bone
    m.add(sheet(lambda u, v: (x0 + (x1 - x0) * v + (u - .5) * (w0 + (w1 - w0) * v) * s, y0 + (y1 - y0) * v - tip * v * (1 - abs(2 * u - 1)), s * (z0 + (z1 - z0) * v - bend * (2 * u - 1) ** 2)), nu, nv, th, 40), mat, tint=tint)
    m.bone = None


# ------------------------------------------------------------ LOI
def loi():
    m = Model("loi", tile_m=.55, ao_dist=.3)
    m.scale = 1.0
    m.part("Body")
    rig(m, .56, .84, 1.15, 1.52, (.175, 1.06, 0), (.262, .915, 0), (.345, .79, .02), (.395, .66, .04), .155, .345, .12, .2)
    m.bone = "Hips"; m.add(bodyloft([(.50, .20, .165), (.60, .215, .175), (.70, .185, .16), (.78, .15, .135)], 14, 45, 2.3), "linen"); m.bone = None
    for s in (1, -1):
        n = SIDE[s]
        bulb(m, s, .158, .66, .335, .148, "linen", low=.55)
        m.bone = n + "LowerLeg"
        m.add(tube([(s * .165, .37, 0), (s * .172, .27, -.012), (s * .178, .15, 0), (s * .182, .08, 0)], [.066, .070, .054, .056], 9), "skin")
        m.bone = None
        cuffband(m, s, "LowerLeg", (s * .167, .312, 0), .086, .048, "teal")
        m.bone = n + "LowerLeg"
        m.ball((s * .255, .315, .02), (.026, .024, .028), "teal", 8, 6)
        for q, dy in ((.30, -.075), (.315, -.03)):
            m.add(sheet(lambda u, v, q=q, dy=dy: (s * (.262 + (q - .262) * v), .315 + dy * v + (u - .5) * .02, .02 + (u - .5) * .05 * (1 + v)), 2, 2, .016, 40), "teal")
        m.bone = None
        cuffband(m, s, "LowerLeg", (s * .180, .158, 0), .063, .036, "teal")
        sandal(m, s, s * .205, .205, .355, "leather", z0=.035)
        m.bone = n + "Foot"
        for a, b in (((-.06, .115, .0), (.085, .065, .13)), ((.075, .115, .0), (-.085, .065, .13))):
            c = V(s * .205, 0, .035)
            m.add(tube([c + V(*a) * 1.0, c + (V(*a) + V(*b)) / 2 + V(0, .018, .005), c + V(*b)], [(.008, .017)] * 3, 6, 40, hint=(0, 1, 0)), "teal")
        m.bone = None
    torso(m, [(.70, .165, .14), (.80, .150, .125), (.90, .155, .125), (1.0, .17, .13), (1.08, .15, .11), (1.14, .07, .07)], "skin", .68, .88)
    torso(m, [(.74, .158, .134), (.80, .155, .132), (.90, .160, .133), (.975, .168, .134)], "ivory", .68, .88)
    m.bone = "Chest"                                  # ao gile ho nguc
    f = lambda g: (lambda u, v: ((.165 + .025 * math.sin(math.pi * v) + g) * math.sin(rad(28 + 304 * u)), .85 + .27 * v, (.142 + .018 * math.sin(math.pi * v) + g) * math.cos(rad(28 + 304 * u)) - .005))
    m.add(sheet(f(.012), 14, 4, .028, 45), "teal")
    for s in (1, -1):
        a = 28 if s > 0 else 332
        m.add(sheet(lambda u, v: V(f(.022)((((a + s * 13 * (u if s > 0 else 1 - u)) - 28) / 304), v)), 2, 4, .024, 45), "gold")
    m.add(sheet(lambda u, v: V(f(.022)(u, v * .10)), 14, 1, .022, 45), "gold")
    m.bone = None
    for s in (1, -1):
        m.bone = SIDE[s] + "UpperArm"; m.ball((s * .182, 1.06, -.005), (.078, .085, .088), "teal", 12, 8); m.bone = None
    m.bone = "Chest"                                  # co ao dung
    c = lambda g, y0, h: (lambda u, v: ((.088 + .022 * v + g) * math.sin(rad(26 + 308 * u)), y0 + h * v, (.082 + .02 * v + g) * math.cos(rad(26 + 308 * u)) - .008))
    m.add(sheet(c(0, 1.10, .095), 12, 2, .022, 45), "teal"); m.add(sheet(c(.006, 1.172, .028), 12, 1, .026, 45), "gold")
    m.bone = None
    belt(m, .815, .172, .148, .095, "teal", (.01, .01))
    m.bone = "Hips"
    m.add(bodyloft([(.735, .180, .155), (.765, .186, .160), (.80, .178, .152)], 14, 40, 2.4, (False, False)), "teal", tint=.92)
    m.add(cyl(.066, .035, 14, .01), "gold", T(.004, .79, .155) @ R("X", 90)); m.add(cyl(.042, .012, 12, .004), "teal", T(.004, .79, .189) @ R("X", 90), free=True)
    m.bone = None
    flap(m, .755, .56, -.05, -.14, .16, .13, .165, .20, "teal", tip=.0); flap(m, .575, .545, -.145, -.155, .135, .12, .205, .212, "gold", .024)
    flap(m, .755, .44, .06, .125, .085, .12, .175, .215, "teal", tint=1.05); flap(m, .755, .50, .10, .175, .07, .10, .15, .18, "teal", tint=.9)
    arms(m, (.066, .060, .050), "skin", (.18, 1.06, 0))
    for s in (1, -1):
        p, d = along(m, s, "el", "wr", .90)
        m.bone = SIDE[s] + "LowerArm"; m.add(lathe([(.045, -.026), (.074, -.026), (.084, 0), (.074, .026), (.045, .026)], 14, 60), "gold", frame(p, p + d)); m.bone = None
        hand(m, s, along(m, s, "el", "wr", 1.08)[0], .150, "skin", (.22, -1, .15))
    # trong sau lung
    m.bone = "Chest"
    m.push(T(0, .925, -.215) @ R("X", 90))
    m.add(lathe([(.0, .058), (.20, .058), (.205, .052), (.205, -.052), (.20, -.058), (0, -.058)], 22, 30), "ivory", free=True)
    m.add(torus(.222, .036, 22, 8), "wood", T(0, .042, 0)); m.add(torus(.222, .036, 22, 8), "wood", T(0, -.042, 0))
    for a in range(30, 390, 60):
        m.push(R("Y", a) @ T(0, 0, .222)); m.add(torus(.052, .017, 8, 5), "linen", R("Z", 90) @ S(1.55, 1, 1)); m.pop()
    m.pop(); m.bone = None
    Y = 1.295
    head(m, Y, (.133, .155, .142), squint=.014)
    m.bone = "Head"
    C = (0, Y + .06, -.03)
    m.add(dome(1, 14, 5, -30, 90, 60), "hair", T(*C) @ R("X", -14) @ S(.158, .155, .165))
    spikes(m, C, (.150, .150, .165), ((78, 5, 40, .080), (54, 9, 40, .082), (28, 11, 34, .076), (2, 10, 26, .064)), 11, (1.52, .16), (.93, 1.06), lift=.075)
    lock(m, [(0, Y + .19, .03), (.035, Y + .245, -.05), (.09, Y + .275, -.17), (.175, Y + .325, -.30)], .105, flat=.7)
    lock(m, [(.0, Y + .19, -.06), (.02, Y + .22, -.14), (.05, Y + .22, -.22), (.10, Y + .235, -.32)], .085, flat=.7)
    lock(m, [(.045, Y + .185, .07), (-.02, Y + .20, .15), (-.085, Y + .13, .165), (-.115, Y + .05, .145)], .072, flat=.7)
    lock(m, [(.03, Y + .185, .08), (.05, Y + .185, .14), (.09, Y + .15, .135), (.13, Y + .10, .115)], .055)
    lock(m, [(-.05, Y + .17, .06), (-.11, Y + .16, .10), (-.15, Y + .10, .09), (-.18, Y + .04, .08)], .05)
    for s in (1, -1):
        lock(m, [(s * .13, Y + .10, .02), (s * .16, Y + .06, .03), (s * .165, Y + .01, .03), (s * .155, Y - .05, .045)], .035)
        lock(m, [(s * .13, Y + .13, -.03), (s * .18, Y + .13, -.05), (s * .21, Y + .10, -.06), (s * .235, Y + .06, -.07)], .055)
    m.bone = None
    return m


# ------------------------------------------------------------ DA
def da():
    m = Model("da", tile_m=.55, ao_dist=.3)
    m.scale = 1.05
    m.part("Body")
    rig(m, .60, .88, 1.12, 1.52, (.140, 1.06, 0), (.24, .92, 0), (.37, .765, .02), (.415, .66, .04), .115, .37, .12, .18)
    m.bone = "Hips"; m.add(bodyloft([(.52, .135, .115), (.60, .15, .125), (.70, .13, .115)], 12, 45, 2.3), "dark"); m.bone = None
    for s in (1, -1):
        n = SIDE[s]
        bulb(m, s, .118, .64, .325, .104, "dark", low=.66)
        m.bone = n + "LowerLeg"; m.add(tube([(s * .128, .36, 0), (s * .138, .25, -.005), (s * .148, .10, 0)], [.062, .068, .060], 9), "dark", tint=.92); m.bone = None
        for y, t in ((.262, 0), (.225, 14), (.195, -14), (.135, 0)):
            cuffband(m, s, "LowerLeg", (s * .143, y, 0), .072, .022, "red", (t / 60, 1, 0))
        boot(m, s, s * .155, .155, .275, .125, "leather", "leather", None, sole_tint=.8, turn=6)
    torso(m, [(.78, .118, .10), (.88, .110, .10), (.97, .140, .118), (1.04, .130, .10), (1.10, .06, .06)], "teal", .70, .90)
    m.bone = "Chest"
    m.add(sheet(lambda u, v: (.075 - .19 * v + .0 * u, 1.06 - .17 * v + (u - .5) * .035, .108 + .022 * math.sin(math.pi * (.2 + v * .6)) - .02 * (2 * v - 1) ** 2), 1, 5, .016, 40), "linen")
    m.bone = None
    m.bone = "Hips"                                   # vay choang
    k = lambda g: (lambda u, v: ((.112 + .075 * v + g) * math.sin(rad(-28 + 372 * u)), .87 - .31 * v + .05 * v * (1 - math.cos(rad(-28 + 372 * u) + .5)) * .5, (.104 + .075 * v + g) * math.cos(rad(-28 + 372 * u))))
    m.add(sheet(k(0), 16, 4, .018, 45), "teal"); m.add(sheet(lambda u, v: V(k(.004)(u, .93 + .09 * v)), 16, 1, .024, 45), "linen")
    m.add(sheet(lambda u, v: ((-.045 + .035 * v * 0) + (u - .5) * .03 - .0 * v, .86 - .33 * v, .122 + .078 * v), 1, 4, .022, 40), "linen")
    m.add(sheet(lambda u, v: (-.04 + (.17 + .055 * v) * u, .86 - (.335 - .06 * u) * v, .118 + .078 * v - .05 * (u - .1) ** 2 - .02 * u * u), 5, 4, .02, 45), "teal")
    m.add(sheet(lambda u, v: (-.04 + .225 * u, .86 - (.335 - .06 * u) * (.92 + .09 * v), .196 - .05 * (u - .1) ** 2 - .02 * u * u + .004), 5, 1, .024, 45), "linen")
    m.bone = None
    belt(m, .895, .124, .114, .072, "ivory", (.01, .01), p=2.2)
    m.bone = "Hips"
    a = [rad(x) for x in range(35, 330, 24)]
    m.add(extrude([(.052 * math.cos(q), .052 * math.sin(q)) for q in a] + [(.014 + .040 * math.cos(q), .040 * math.sin(q)) for q in reversed(a)], .03, .005), "stone_light", T(0, .895, .128))
    m.bone = None
    arms(m, (.054, .046, .038), "skin", (.135, 1.055, 0))
    for s in (1, -1):
        p, d = along(m, s, "el", "wr", 1.0)
        m.bone = SIDE[s] + "LowerArm"; e = along(m, s, "el", "wr", .10)[0]
        m.add(tube([e, (e + p) / 2, p], [.056, .054, .044], 10), "dark"); m.bone = None
        for i in range(5):
            cuffband(m, s, "LowerArm", along(m, s, "el", "wr", .12 + .2 * i)[0], .060 - .003 * i, .030, "dark", d + V(0, .25 * (1 if i % 2 else -1), 0), tint=1.12)
        hand(m, s, along(m, s, "el", "wr", 1.02)[0], .098, "dark", (.40, -1, .18), fingers="skin")
    scarf(m, 1.140, .108, "linen", 2, .045, drop=.03)
    m.bone = "Chest"
    m.add(sheet(lambda u, v: ((u - .5) * .22 * (1 - v * .8), 1.12 - .07 * v, .135 + .01 * v - .05 * (2 * u - 1) ** 2), 4, 2, .025, 50), "linen")
    for s in (1, -1):
        m.add(sheet(lambda u, v: (s * (.075 + .065 * v) + (u - .5) * (.075 + .055 * math.sin(math.pi * min(1, v * .75))) * (1 if v < .85 else (1 - v) / .15 * .8 + .2), 1.12 - .74 * v + (.05 if s > 0 else 0) * v, -.115 - .20 * v + .02 * math.sin(6 * v)), 3, 7, .02, 50), "linen", tint=1.0 if s > 0 else .94)
    m.bone = None
    Y = 1.325
    head(m, Y, (.120, .148, .128), female=True)
    m.bone = "Head"
    m.add(dome(1, 16, 6, -38, 90, 60), "hair", T(0, Y + .045, -.02) @ R("X", -20) @ S(.143, .158, .150))
    m.ball((0, Y - .02, -.08), (.112, .12, .085), "hair", 12, 8, tint=.95)
    for s in (1, -1):
        for kk, (x0, x1, y1, r) in enumerate(((.02, .085, .05, .048), (.045, .118, .005, .046))):
            lock(m, [(s * x0 - .02, Y + .165, .075 - .02 * kk), (s * (x0 + (x1 - x0) * .45) - .01, Y + .15 - .02 * kk, .125 - .02 * kk), (s * x1 * .98, Y + y1 + .04, .118 - .03 * kk), (s * x1 * 1.04, Y + y1 - .035, .10 - .03 * kk)], r)
        lock(m, [(s * .118, Y + .06, .045), (s * .137, Y, .05), (s * .134, Y - .07, .055), (s * .125, Y - .14, .062)], .034)
    lock(m, [(-.06, Y + .15, .09), (-.115, Y + .11, .115), (-.145, Y + .065, .10), (-.19, Y + .035, .085)], .036)
    # duoi ngua
    m.add(torus(.052, .022, 10, 6), "red", T(0, Y + .195, -.115) @ R("X", -60))
    P = [V(-.005, Y + .19, -.10), V(-.01, Y + .275, -.17), V(-.02, Y + .235, -.245), V(-.03, Y + .06, -.285), V(-.04, Y - .16, -.285), V(-.045, Y - .36, -.265), V(-.04, Y - .53, -.21)]
    m.add(tube(P, [(.05, .05), (.085, .075), (.092, .08), (.088, .075), (.078, .065), (.055, .045), (.006, .006)], 12, 50, 2.0), "hair")
    for x, z in ((-.05, .035), (.045, .03), (0, -.05)):
        lock(m, [P[2] + V(x, 0, z), P[3] + V(x * 1.1, 0, z), P[4] + V(x, 0, z), P[5] + V(x * .8, -.02, z), P[6] + V(x * .5, .03, z)], .05, tint=1.12)
    for s, L in ((1, .30), (-1, .26)):
        m.add(sheet(lambda u, v: (s * (.05 + .075 * math.sin(math.pi * v * .55)) , Y + .19 - L * v + (u - .5) * .045, -.12 - .06 * v + (u - .5) * .07), 2, 5, .014, 50), "red")
        m.add(torus(.045, .016, 10, 5), "red", T(s * .062, Y + .20, -.125) @ R("Z", 90 - 25 * s) @ S(1.3, 1.6, .8))
    # mat na cao ben trai
    m.push(T(.098, Y + .175, .060) @ frame((0, 0, 0), (.62, .22, .75), (0, 0, 1)) @ R("Y", 0))
    m.pop()
    M = T(.095, Y + .165, .068) @ R("Y", 42) @ R("X", -14) @ R("Z", -14)
    m.add(bodyloft([(-.105, .018, .022, .03), (-.07, .038, .036, .018), (-.02, .062, .046, 0), (.035, .072, .046, -.004), (.075, .058, .036, -.006), (.092, .03, .02, -.008)], 12, 50, 2.2), "ivory", M, free=True)
    for s in (1, -1):
        m.add(Prim([(s * .062, .055, .012), (s * .014, .082, .014), (s * .052, .165, .0), (s * .04, .068, -.03)], [[0, 1, 2], [1, 3, 2], [3, 0, 2], [0, 3, 1]], [.95] * 4, sm=10, convex=True), "ivory", M, free=True)
    m.bone = None
    return m


# ------------------------------------------------------------ AN DONG SON
def an_dongson():
    m = Model("an_dongson", tile_m=.55, ao_dist=.3)
    m.scale = 1.06
    m.part("Body")
    rig(m, .52, .78, 1.08, 1.50, (.205, .985, 0), (.29, .83, 0), (.375, .69, .03), (.42, .57, .06), .150, .33, .12, .2)
    m.bone = "Hips"; m.add(bodyloft([(.42, .15, .13), (.52, .165, .145), (.64, .155, .135)], 12, 45, 2.4), "linen"); m.bone = None
    for s in (1, -1):
        n = SIDE[s]
        limb(m, s, (s * .10, .56, 0), (s * .145, .36, .01), (s * .165, .10, 0), .105, .082, .062, "skin", n + "UpperLeg", n + "LowerLeg")
        m.bone = n + "LowerLeg"
        m.add(lathe([(.060, .13), (.074, .135), (.076, .16), (.082, .165), (.092, .30), (.100, .305), (.102, .345), (.085, .35)], 14, 30), "gold", T(s * .155, 0, 0))
        m.bone = None
        for y, r in ((.105, .066), (.075, .075)):
            cuffband(m, s, "LowerLeg", (s * .165, y, -.01), r, .03, "leather", (0, 1, .25 if y > .08 else -.35))
        sandal(m, s, s * .180, .190, .315, None, h=.10, turn=8)
        m.bone = n + "Foot"
        for q in (1, -1):
            m.add(tube([(s * .18 + q * .065, .105, -.02), (s * .18, .105, .045), (s * .18 - q * .085, .03, .09)], [(.008, .018)] * 3, 6, 40, hint=(0, 1, 0)), "leather")
        m.bone = None
    torso(m, [(.62, .150, .13), (.72, .155, .13), (.82, .170, .14), (.93, .195, .15), (1.01, .175, .125), (1.08, .075, .075)], "skin", .58, .78)
    skirt_ = lambda g: (lambda u, v: ((.158 + .065 * v + g) * math.sin(2 * math.pi * u), .655 - (.235 - .03 * abs(math.sin(2 * math.pi * u)) ** 2) * v, (.140 + .06 * v + g) * math.cos(2 * math.pi * u)))
    m.bone = "Hips"
    m.add(sheet(skirt_(0), 18, 3, .018, 45), "linen"); m.add(sheet(lambda u, v: V(skirt_(.004)(u, .88 + .14 * v)), 18, 1, .026, 45), "teal")
    m.bone = None
    for back in (False, True):
        flap(m, .66, .325, 0, 0, .20, .265, .152, .235, "teal", .020, back=back); flap(m, .655, .348, 0, 0, .155, .205, .166, .247, "linen", .018, back=back)
        m.bone = "Hips"; q = -1 if back else 1
        st = [(.058 * (1 if i % 2 == 0 else .42) * math.sin(math.pi * i / 8), .058 * (1 if i % 2 == 0 else .42) * math.cos(math.pi * i / 8)) for i in range(16)]
        m.add(extrude(st[::-1], .012, .002), "gold", T(0, .515, q * .222) @ (R("Y", 180) if back else R("Y", 0)) @ R("X", -13), tint=.8); m.bone = None
    m.bone = "Hips"
    m.add(bodyloft([(.65, .168, .148), (.66, .178, .158), (.685, .172, .152), (.725, .172, .152), (.75, .178, .158), (.76, .168, .148)], 16, 25, 2.4, (False, False)), "gold")
    m.add(lathe([(0, .03), (.04, .03), (.062, .018), (.066, 0)], 16, 40), "gold", T(0, .705, .152) @ R("X", 90))
    m.bone = "Chest"                                  # dia nguc
    m.add(lathe([(0, .036), (.05, .034), (.095, .024), (.10, .034), (.122, .030), (.128, .0), (.1, -.01)], 22, 40), "gold", T(0, .895, .138) @ R("X", 84))
    m.bone = None
    for s in (1, -1):
        strap(m, [(s * .095, .985, .150), (s * .112, 1.055, .105), (s * .115, 1.085, .01), (s * .105, 1.0, -.125), (s * .055, .76, -.142)], .030, th=.024)
        m.bone = "Chest"; m.add(torus(.022, .009, 10, 5), "gold", T(s * .09, .985, .160) @ R("X", 90)); m.bone = None
    arms(m, (.090, .082, .070), "skin", (.195, .985, 0))
    for s in (1, -1):
        m.bone = SIDE[s] + "UpperArm"; m.ball((s * .20, .985, 0), (.098, .092, .098), "skin", 12, 8); m.bone = None
        p, d = along(m, s, "sh", "el", .55)
        m.bone = SIDE[s] + "UpperArm"
        m.add(lathe([(.085, -.05), (.104, -.05), (.106, -.03), (.099, -.026), (.101, .026), (.108, .03), (.106, .05), (.088, .05)], 14, 30), "gold", frame(p, p + d)); m.bone = None
        hand(m, s, along(m, s, "el", "wr", .98)[0], .140, "skin", (.24, -1, .15))
    Y = 1.262
    head(m, Y, (.142, .155, .145), squint=.006)
    m.bone = "Head"
    C = (0, Y + .05, -.02)
    m.add(dome(1, 14, 5, -30, 90, 60), "hair", T(*C) @ R("X", -14) @ S(.156, .150, .155))
    spikes(m, C, (.146, .142, .150), ((54, 7, 52, .085), (26, 10, 46, .080), (-2, 9, 36, .070)), 5, (1.32, .10))
    for x, dx, L, r in ((-.10, -.05, .10, .055), (-.055, -.06, .07, .062), (.0, -.05, .05, .066), (.05, .05, .07, .064), (.10, .045, .09, .055)):
        p = V(x * .75, Y + .150, .095)
        lock(m, [p, p + V(dx * .5, .0, .035), p + V(dx, -.040, .054), p + V(dx * 1.5, -.045 - L * .45, .048)], r, tint=1.08)
    B = T(0, Y + .135, -.015) @ R("X", -10)           # vong tran + long chim
    m.add(ring(.140, .168, .052, 20, .008), "gold", B); m.add(torus(.166, .010, 20, 5), "gold", B @ T(0, .026, 0)); m.add(torus(.166, .010, 20, 5), "gold", B @ T(0, -.026, 0))
    for i in range(13):
        a = -118 + 236 * i / 12; L = .24 - .105 * (abs(a) / 118) ** 1.3
        W = .034
        M = B @ R("Y", a) @ T(0, .01, .155) @ R("X", 12 + 8 * abs(a) / 118)
        pf = [(-W * .4, 0), (W * .4, 0), (W, L * .45), (W * .85, L * .78), (0, L), (-W * .85, L * .78), (-W, L * .45)]
        m.add(extrude(pf, .014, .004), "teal" if i % 2 == 0 else "ivory", M)
        m.add(tube([(0, 0, .006), (0, L * .5, .009), (0, L * .9, .006)], [.007, .005, .002], 5), "teal" if i % 2 == 0 else "ivory", M, tint=1.15)
    m.bone = None
    return m


# ------------------------------------------------------------ LINH AO DAI
def linh_aodai():
    m = Model("linh_aodai", tile_m=.55, ao_dist=.3)
    m.scale = 1.03
    m.part("Body")
    rig(m, .58, .88, 1.17, 1.54, (.125, 1.095, 0), (.235, .925, 0), (.35, .755, .02), (.40, .65, .04), .115, .37, .11, .18)
    m.bone = "Hips"; m.add(bodyloft([(.40, .15, .12), (.55, .15, .125), (.70, .12, .11)], 12, 45, 2.3), "ivory"); m.bone = None
    for s in (1, -1):
        n = SIDE[s]
        bulb(m, s, .110, .52, .205, .112, "ivory", low=.58)
        m.bone = n + "LowerLeg"; m.add(tube([(s * .118, .24, 0), (s * .124, .15, 0), (s * .128, .06, 0)], [.050, .046, .044], 9), "skin"); m.bone = None
        cuffband(m, s, "LowerLeg", (s * .118, .188, 0), .064, .034, "red")
        m.bone = n + "LowerLeg"
        m.ball((s * .185, .188, .01), (.018, .018, .02), "red", 8, 6)
        for dy in (-.06, -.02):
            m.add(sheet(lambda u, v, dy=dy: (s * (.187 + .032 * v), .188 + dy * v + (u - .5) * .016, .01 + (u - .5) * .035 * (1 + v)), 2, 2, .012, 40), "red")
        m.bone = n + "Foot"
        m.push(T(s * .133, 0, .03) @ R("Y", 6 * s))
        p = [(-.050, -.125), (.050, -.125), (.060, 0), (.066, .07), (.045, .142), (-.045, .142), (-.066, .07), (-.060, 0)]
        m.add(extrude(p, .024, .006), "leather", T(0, .012, 0) @ R("X", 90))
        m.add(bodyloft([(.020, .062, .135, .006), (.05, .062, .130, .004), (.075, .052, .105, -.012), (.088, .042, .075, -.035)], 12, 50, 2.4), "red")
        m.pop(); m.bone = None
    torso(m, [(.80, .112, .10), (.90, .106, .098), (1.0, .128, .112), (1.08, .125, .095), (1.14, .062, .062), (1.175, .056, .056)], "linen", .76, .92)
    m.bone = "Chest"; m.add(ring(.050, .066, .03, 12, .005), "linen", T(0, 1.180, 0)); m.add(torus(.060, .008, 12, 5), "gold", T(0, 1.196, 0)); m.bone = None
    m.bone = "Hips"
    side = lambda u, v: ((.106 + .145 * v) * math.sin(2 * math.pi * u), .885 - .46 * v - .04 * v * abs(math.sin(2 * math.pi * u)), (.10 + .085 * v) * math.cos(2 * math.pi * u))
    m.add(sheet(side, 20, 5, .018, 50), "rust")
    m.bone = None
    for back in (False, True):
        flap(m, .89, .372, 0, 0, .175, .335, .106, .215, "gold", .020, back=back, bend=.045, nu=4); flap(m, .89, .392, 0, 0, .155, .305, .115, .224, "linen", .016, back=back, bend=.042, nu=4)
    m.bone = "Hips"
    m.add(bodyloft([(.875, .116, .110), (.888, .122, .116), (.945, .120, .114), (.955, .112, .106)], 14, 30, 2.3, (False, False)), "red")
    m.add(lathe([(0, .026), (.03, .026), (.044, .015), (.046, 0)], 14, 40), "gold", T(.05, .912, .112) @ R("X", 90) @ R("Z", -12))
    m.bone = None
    flap(m, .89, .58, .06, .095, .055, .062, .135, .195, "red", .018); flap(m, .88, .675, .04, .04, .045, .055, .140, .18, "red", .018, tint=.9)
    arms(m, (.058, .052, .038), "linen", (.12, 1.085, 0), "skin")
    for s in (1, -1):
        a, b = along(m, s, "sh", "el", 0)[0], along(m, s, "el", "wr", .18)[0]
        m.blend = (SIDE[s] + "UpperArm", SIDE[s] + "LowerArm", along(m, s, "sh", "el", 1)[0], b - a, .08)
        m.add(tube([a, a.lerp(b, .4), a.lerp(b, .8), b], [.060, .064, .078, .088], 12, 45, cap=(True, False)), "linen"); m.blend = None
        d = (a - b).normalized()
        cuffband(m, s, "LowerArm", b + d * .01, .090, .05, "rust", d, .96)
        p, d = along(m, s, "el", "wr", .88)
        m.bone = SIDE[s] + "LowerArm"; m.add(torus(.044, .012, 14, 6), "gold", frame(p, p + d)); m.bone = None
        hand(m, s, along(m, s, "el", "wr", 1.0)[0], .092, "skin", (.38, -1, .18))
    Y = 1.335
    head(m, Y, (.122, .148, .130), female=True)
    m.bone = "Head"
    m.add(dome(1, 16, 6, -38, 90, 60), "hair", T(0, Y + .045, -.035) @ R("X", -20) @ S(.148, .160, .165))
    m.ball((0, Y - .035, -.11), (.125, .115, .10), "hair", 12, 8, tint=.95)
    for s in (1, -1):
        for kk, (x0, x1, y1, r) in enumerate(((.012, .080, .045, .050), (.03, .118, .005, .050), (.06, .140, -.055, .042))):
            lock(m, [(s * x0, Y + .165 - .012 * kk, .080 - .02 * kk), (s * (x0 + (x1 - x0) * .45), Y + .145 - .02 * kk, .128 - .025 * kk), (s * x1 * .98, Y + y1 + .04, .118 - .035 * kk), (s * x1 * 1.02, Y + y1 - .035, .095 - .03 * kk)], r, tint=1.08 - .05 * kk)
        lock(m, [(s * .125, Y + .03, .03), (s * .148, Y - .03, .035), (s * .145, Y - .085, .04), (s * .175, Y - .12, .055)], .036)
    m.bone = "Chest"
    path = [V(-.065, Y - .10, -.09), V(-.125, Y - .15, .02), V(-.135, Y - .215, .075), V(-.14, Y - .28, .10), V(-.145, Y - .33, .10)]
    for i in range(len(path) - 1):
        a, b = path[i], path[i + 1]; c = (a + b) / 2
        for s in (1, -1):
            m.add(ball(8, 5), "hair", frame(c, b) @ T(s * .018, s * .012, 0) @ R("Z", 26 * s) @ S(.034 - .002 * i, .050, .036 - .002 * i), tint=1.05 if s > 0 else .92)
    q = path[-1]; m.cyl(q + V(0, .008, 0), q + V(0, -.022, 0), .026, "gold", n=8, c=.005)
    lock(m, [q + V(0, -.02, 0), q + V(-.004, -.05, .004), q + V(.004, -.085, .002), q + V(0, -.12, -.004)], .036)
    m.bone = "Head"
    B = T(0, Y + .135, -.062) @ R("X", -36)           # khan van
    m.add(lathe([(.150, -.036), (.176, -.036), (.190, 0), (.186, .036), (.160, .036), (.150, .0), (.150, -.036)], 24, 40), "red", B)
    m.add(torus(.178, .013, 24, 6), "gold", B @ T(0, -.038, 0)); m.add(torus(.178, .014, 24, 6), "gold", B @ T(0, .038, 0))
    F = T(-.182, Y + .085, -.005) @ R("Y", -58) @ R("X", 80)      # hoa sen
    for k, (n, r, up, w) in enumerate(((8, .098, .022, .036), (6, .074, .055, .032), (5, .045, .075, .026))):
        for i in range(n):
            m.add(sheet(lambda u, v: ((u - .5) * 2 * w * math.sin(math.pi * (.12 + .86 * v)), .008 + up * v ** 1.4 + .012 * (2 * u - 1) ** 2, .012 + r * v), 2, 3, .010, 55), "teal", F @ R("Y", 360 * (i + .5 * (k % 2)) / n), tint=1.0 + .06 * k)
    m.ball((0, 0, 0), .022, "gold", 8, 6, rot=None) if False else m.add(ball(8, 6), "gold", F @ T(0, .035, 0) @ S(.02))
    m.bone = None
    return m


# ------------------------------------------------------------ THIET
def thiet():
    m = Model("thiet", tile_m=.6, ao_dist=.36)
    m.scale = 1.12
    m.part("Body")
    rig(m, .46, .84, 1.24, 1.54, (.36, 1.10, 0), (.485, .88, 0), (.575, .69, .03), (.63, .55, .07), .205, .28, .12, .24)
    m.bone = "Hips"; m.add(bodyloft([(.36, .30, .25, .03), (.46, .33, .28, .04), (.58, .33, .29, .05)], 14, 45, 2.4), "dark"); m.bone = None
    for s in (1, -1):
        bulb(m, s, .205, .48, .235, .165, "dark", low=.80)
        for y, r in ((.268, .140), (.225, .132)):
            cuffband(m, s, "LowerLeg", (s * .215, y, 0), r, .046, "leather", flare=1.03, tint=1.0 + (y - .25) * 3)
        boot(m, s, s * .235, .325, .46, .225, "leather", "leather", "gold", tint=.95, sole_tint=.85, turn=6, z0=.04)
    torso(m, [(.52, .355, .33, .05), (.66, .375, .365, .06), (.80, .370, .36, .055), (.95, .345, .31, .02), (1.10, .315, .25, -.01), (1.22, .215, .19, -.02), (1.29, .12, .13, -.01)], "linen", .55, .82, 2.3)
    # tap de: yem truoc + vay
    m.bone = "Chest"
    m.add(sheet(lambda u, v: ((u - .5) * (.44 + .22 * v), 1.05 - .30 * v, .315 + .125 * math.sin(math.pi * .5 * min(1, v * 1.15)) - (.09 + .05 * v) * (2 * u - 1) ** 2), 6, 4, .030, 45), "leather")
    m.bone = "Hips"
    sk = lambda g: (lambda u, v: ((.382 + .055 * v + g) * math.sin(2 * math.pi * u), .78 - .36 * v - .07 * v * max(0, math.cos(2 * math.pi * u)) ** .5, (.345 + .045 * v + g) * math.cos(2 * math.pi * u) + .085))
    m.add(sheet(sk(0), 22, 4, .026, 45), "leather")
    m.box((.33, .175, .035), (.0, .52, .468), "leather", .012, rot=R("X", -6), tint=1.12); m.box((.35, .055, .04), (.0, .60, .478), "leather", .012, rot=R("X", -6), tint=1.2)
    m.add(bodyloft([(.70, .392, .365, .075), (.715, .402, .375, .075), (.775, .400, .373, .075), (.79, .388, .36, .075)], 20, 35, 2.2, (False, False)), "red")
    m.box((.115, .17, .05), (0, .745, .462), "leather", .014, tint=1.05)
    m.add(extrude([(-.11, .06), (.115, .06), (.115, .03), (.05, .012), (.035, -.02), (.065, -.055), (.065, -.07), (-.065, -.07), (-.065, -.055), (-.035, -.02), (-.05, .01), (-.115, .03)], .035, .008), "gold", T(.0, .775, .495))
    m.ball((.265, .75, .355), (.05, .05, .045), "red", 10, 8)
    m.bone = None
    flap(m, .74, .345, .275, .325, .07, .135, .375, .42, "red", .024); flap(m, .74, .46, .245, .235, .05, .08, .395, .43, "red", .022, tint=.92)
    for s in (1, -1):
        strap(m, [(s * .185, 1.02, .335), (s * .205, 1.15, .255), (s * .205, 1.265, .08), (s * .175, 1.235, -.17), (s * .0, 1.0, -.312), (-s * .15, .84, -.335)], .085, th=.03)
        m.bone = "Chest"; m.push(T(s * .195, 1.105, .300) @ R("X", -36) @ R("Z", -5 * s))
        for a in (-1, 1):
            m.box((.115, .024, .03), (0, a * .044, .008), "gold", .006); m.box((.024, .115, .03), (a * .046, 0, .008), "gold", .006)
        m.pop(); m.rivet((-s * .15, .85, -.352), (0, 0, -1), .028); m.bone = None
    # tay trai tran
    J = m.J; q = lambda k: V(*J[k])
    m.bone = "LeftUpperArm"; m.ball((.385, 1.115, 0), (.135, .140, .150), "skin", 14, 10); m.bone = None
    limb(m, 1, (.38, 1.09, 0), J["el"], J["wr"], .130, .118, .085, "skin", "LeftUpperArm", "LeftLowerArm", 12, 1.10)
    hand(m, 1, along(m, 1, "el", "wr", .97)[0], .195, "skin", (.24, -1, .15))
    # tay may ben phai
    s = -1
    m.bone = "RightUpperArm"
    m.add(tube([(-.37, 1.12, 0), (-.44, .97, 0), J_(J, "el", s)], [.085, .078, .078], 9), "iron")
    M = T(-.400, 1.165, .0) @ R("Z", 26)
    m.add(lathe([(.10, -.14), (.165, -.12), (.175, -.02), (.165, .06), (.125, .125), (.06, .155), (0, .16)], 14, 32), "gold", M @ S(.95, .95, 1.05))
    G = T(-.44, 1.175, .155) @ R("Y", -20) @ R("X", 80)
    m.add(lathe([(.045, 0), (.092, 0), (.10, .022), (.078, .036), (.06, .03)], 16, 30), "gold", G); m.add(dome(.062, 14, 4), "ember_glow", G @ T(0, .008, 0) @ S(1, .6, 1))
    G2 = T(-.44, 1.175, -.155) @ R("Y", 20) @ R("X", -80); m.add(lathe([(.045, 0), (.092, 0), (.10, .022), (.078, .036), (.06, .03)], 16, 30), "gold", G2); m.add(dome(.062, 14, 4), "ember_glow", G2 @ T(0, .008, 0) @ S(1, .6, 1))
    for z in (1, -1):
        m.gear((-.335, 1.055, z * .150), (0, 0, z), .062, .03, 8)
    p, d = along(m, s, "sh", "el", .62)
    m.add(lathe([(.07, -.045), (.098, -.04), (.098, .04), (.07, .045)], 10, 28), "gold", frame(p, p + d))
    m.bone = "RightLowerArm"
    e, w = J_(J, "el", s), J_(J, "wr", s)
    m.add(cyl(.082, .09, 14, .012), "gold", frame(e + V(-.045, .01, 0), e + V(-.12, .03, 0))); m.add(dome(.045, 10, 3), "gold", frame(e + V(-.13, .033, 0), e + V(-.2, .05, 0)))
    m.ball(e, .085, "iron", 10, 8)
    m.add(tube([e, w], [.07, .07], 9), "iron")
    d = (e - w).normalized()
    m.add(lathe([(.075, -.055), (.098, -.05), (.118, .05), (.10, .06)], 12, 28), "gold", frame(e.lerp(w, .42), e.lerp(w, .42) + d)); m.add(lathe([(.065, -.03), (.090, -.028), (.092, .028), (.07, .03)], 12, 28), "gold", frame(e.lerp(w, .86), e.lerp(w, .86) + d))
    m.bone = "RightHand"
    h = J_(J, "hd", s); m.push(frame(w, h, (0, 0, 1)))
    m.add(bodyloft([(-.02, .075, .06), (.06, .105, .075), (.15, .108, .075), (.18, .09, .06)], 10, 30, 3.2), "gold")
    m.pop(); m.bone = None
    hand(m, s, w.lerp(h, .35), .205, "iron", (.18, -1, .12), fingers="gold", ftint=1.0)
    # dau
    Y = 1.405
    head(m, Y, (.135, .150, .150), squint=.008, brow="rust")
    m.bone = "Head"
    m.add(dome(1, 14, 5, -5, 90, 60), "skin", T(0, Y + .02, -.012) @ S(.139, .148, .154))
    m.add(tube([(0, 1.18, -.03), (0, 1.32, -.02)], [.13, .11], 12), "skin", tint=.95)
    m.add(dome(1, 10, 3, 30, 90, 50), "hair", T(0, Y + .055, -.045) @ S(.085, .125, .09))
    m.add(torus(.030, .013, 10, 6), "gold", T(0, Y + .165, -.075) @ R("X", -18)); m.ball((0, Y + .205, -.095), (.055, .034, .05), "hair", 10, 6)
    for i in range(6):
        a = i * TAU_ / 6; o = V(math.sin(a), 0, math.cos(a))
        lock(m, [V(0, Y + .185, -.09) + o * .01, V(0, Y + .215, -.095) + o * .035, V(0, Y + .225, -.10) + o * .062, V(0, Y + .20, -.10) + o * .075], .030)
    # rau
    m.add(bodyloft([(Y - .30, .06, .05, .20), (Y - .22, .125, .085, .165), (Y - .13, .172, .105, .115), (Y - .055, .160, .10, .075), (Y - .005, .135, .07, .05)], 14, 50, 2.2), "rust")
    for sx in (1, -1):
        lock(m, [(sx * .02, Y - .055, .165), (sx * .075, Y - .055, .175), (sx * .125, Y - .085, .145), (sx * .165, Y - .07, .11)], .045, "rust", tint=1.08)
        lock(m, [(sx * .135, Y + .03, .04), (sx * .165, Y - .04, .06), (sx * .175, Y - .12, .085), (sx * .185, Y - .20, .10)], .055, "rust")
        lock(m, [(sx * .10, Y - .08, .16), (sx * .135, Y - .15, .19), (sx * .12, Y - .23, .20), (sx * .07, Y - .31, .20)], .062, "rust", tint=1.05)
        lock(m, [(sx * .04, Y - .08, .19), (sx * .07, Y - .16, .225), (sx * .06, Y - .24, .24), (sx * .02, Y - .32, .235)], .055, "rust", tint=1.1)
    for i in range(3):
        for sx in (1, -1):
            m.add(ball(8, 5), "rust", T(sx * .020, Y - .245 - .045 * i, .235 + .012 * i) @ R("Z", 28 * sx) @ S(.036 - .003 * i, .042, .038 - .003 * i), tint=1.06)
    m.cyl((0, Y - .365, .262), (0, Y - .405, .265), .036, "gold", n=10)
    lock(m, [(0, Y - .40, .265), (0, Y - .435, .268), (0, Y - .465, .265), (0, Y - .505, .255)], .042, "rust")
    m.bone = None
    return m


TAU_ = 2 * math.pi


def J_(J, k, s):
    return V(s * J[k][0], J[k][1], J[k][2])


# ------------------------------------------------------------ DAU BUA
def _ring(m, y, r=.150, t=.040):
    m.add(torus(r, t, 20, 8), "dark", T(0, y, 0) @ R("X", 90))


def dragon_head():
    m = Model("dragon_head", tile_m=.8, ao_dist=.3); m.part("Head")
    m.add(bodyloft([(0, .28, .27, -.05), (.05, .37, .34, -.05), (.20, .455, .41, -.05), (.42, .49, .43, -.05), (.62, .44, .41, -.05), (.78, .32, .32, -.04), (.87, .17, .18, -.02), (.895, .1, .1, -.02)], 18, 35, 2.8), "iron")
    # mom tren
    m.add(loft([((0, .50, .22), (.30, 0, 0), (0, .15, 0), 4), ((0, .475, .42), (.245, 0, 0), (0, .125, 0), 4), ((0, .45, .58), (.225, 0, 0), (0, .115, 0), 4), ((0, .445, .66), (.19, 0, 0), (0, .085, 0), 4)], 16, 30), "iron", tint=1.05)
    for s in (1, -1):
        m.ball((s * .125, .505, .625), (.085, .06, .06), "iron", 10, 6, tint=1.12); m.box((.075, .035, .02), (s * .125, .465, .672), "dark", .006)
        m.add(tube([(s * .045, .60, .47), (s * .13, .63, .47), (s * .25, .72, .39), (s * .36, .80, .22)], [(.05, .045), (.065, .05), (.075, .055), (.05, .045)], 8, 40, 2.6), "gold")
        m.add(ball(10, 6), "ember_glow", T(s * .205, .600, .385) @ R("Y", 28 * s) @ R("Z", 22 * s) @ S(.105, .050, .045))
        m.add(tube([(s * .29, .73, .16), (s * .40, .765, -.02), (s * .455, .81, -.20), (s * .455, .88, -.33), (s * .41, 1.0, -.385)], [.100, .100, .088, .062, .010], 12, 50), "gold")
        for z, y, x in ((.05, .755, .37), (-.12, .79, .435), (-.255, .84, .46)):
            m.add(torus(.092 - (.05 - z) * .07, .012, 12, 5), "gold", frame((s * x, y, z), (s * (x + .05), y + .04, z - .16)), tint=1.15)
        # ham duoi vien vang
        m.add(tube([(s * .19, .175, .62), (s * .275, .17, .55), (s * .33, .22, .35), (s * .40, .30, .20), (s * .435, .47, .16), (s * .45, .52, .02), (s * .45, .60, -.02), (s * .44, .615, -.20), (s * .455, .52, -.22)], [.038] * 9, 6, 20, 4), "gold")
        for a, b in (((.13, .07), (-.12, .07)), ((-.12, .07), (-.30, .19)), ((-.30, .19), (-.32, .33)), ((.05, .40), (-.13, .40)), ((-.13, .40), (-.13, .22)), ((-.13, .22), (.05, .22)), ((.05, .22), (.05, .32)), ((.05, .32), (-.05, .32))):
            xx = lambda z, y: s * ((.455 if y > .15 else .43) + .035 - .5 * max(0, abs(z + .05) - .1) ** 1.6)
            m.beam((xx(*a), a[1], a[0]), (xx(*b), b[1], b[0]), .055, .055, "gold", .012, hint=(1, 0, 0))
        for y0, y1, z, up in ((.36, .245, .60, 0), (.15, .275, .60, 1)):
            m.add(lathe([(.045, 0), (.04, .04), (0, .125)], 8, 40), "gold", T(s * (.17 if not up else .12), y0, z) @ (R("X", 180) if not up else R("X", 0)))
    m.add(loft([((0, .27, .10), (.36, 0, 0), (0, .12, 0), 4), ((0, .27, .54), (.22, 0, 0), (0, .10, 0), 4)], 12, 20), "ember_glow")
    m.add(loft([((0, .12, .15), (.38, 0, 0), (0, .115, 0), 4), ((0, .10, .45), (.285, 0, 0), (0, .10, 0), 4), ((0, .095, .60), (.225, 0, 0), (0, .085, 0), 4), ((0, .09, .655), (.18, 0, 0), (0, .06, 0), 4)], 16, 25), "iron")
    m.beam((-.20, .175, .625), (.20, .175, .625), .06, .06, "gold", .012, hint=(0, 1, 0))
    sk = lambda y: .47 * max(.05, 1 - max(0, (y - .28) / .64) ** 2.6) ** .5
    for k, (y, h) in enumerate(((.74, .20), (.56, .22), (.36, .22))):      # vay lung
        for i in range(5):
            a0 = 118 + 124 * i / 5; a1 = a0 + 124 / 5
            def fn(u, v):
                a = rad(a0 + (a1 - a0) * u); yy = y - h * .5 + h * v; q = (sk(yy) + .012 + .055 * (1 - v)) * (1 + .02 * math.sin(math.pi * u))
                return (q * math.sin(a), y - h * .5 + h * v - .05 * (1 - abs(2 * u - 1)) * (1 - v), q * .93 * math.cos(a) - .05)
            m.add(sheet(fn, 2, 2, .035, 25, edge=.012), "iron", tint=1.08 - .05 * k)
    m.box((.17, .17, .17), (0, .92, 0), "dark", .03, taper=(.8, .8)); _ring(m, 1.09, .150, .045)
    return m


def bronze_drum():
    m = Model("bronze_drum", tile_m=.8, ao_dist=.3); m.part("Head")
    m.add(lathe([(0, 0), (.50, 0), (.525, .012), (.525, .055), (.505, .07), (.495, .10), (.505, .115), (.49, .14), (.455, .20), (.43, .30), (.445, .315), (.445, .35), (.42, .365), (.405, .45), (.408, .56), (.425, .65), (.455, .69), (.505, .705), (.515, .72), (.515, .80), (.50, .82), (.46, .838), (.30, .865), (.12, .892), (0, .895)], 32, 28), "gold")
    st = [((.44 if i % 2 == 0 else .19) * math.sin(math.pi * i / 12), (.44 if i % 2 == 0 else .19) * math.cos(math.pi * i / 12)) for i in range(24)]
    v = [(x, .842 + .0 + (.058 * (1 - math.hypot(x, z) / .5)) + .012, z) for x, z in st] + [(0, .925, 0)] + [(x * .98, .80, z * .98) for x, z in st]
    m.add(Prim(v, [[i, (i + 1) % 24, 24] for i in range(24)] + [[25 + i, 25 + (i + 1) % 24, (i + 1) % 24, i] for i in range(24)], [1.0] * 48, sm=10), "gold", tint=1.1)
    for a in (90, 270):
        m.push(R("Y", a)); m.add(torus(.092, .038, 14, 8), "gold", T(0, .535, .475) @ R("Z", 90)); m.pop()
    m.add(lathe([(.085, .885), (.07, .93), (.045, .96), (0, .965)], 12, 30), "gold"); _ring(m, 1.075, .128, .038)
    return m


def star_mace():
    m = Model("star_mace", tile_m=.8, ao_dist=.3); m.part("Head")
    C = T(0, .625, 0)
    m.add(ball(20, 14), "iron", C @ S(.335))
    for M in (R("X", 0), R("X", 90), R("Z", 90)):
        m.add(ring(.325, .375, .062, 28, .012), "gold", C @ M)
    for M in (R("Y", 45) @ R("X", 90), R("Y", -45) @ R("X", 90)):
        m.add(ring(.325, .362, .045, 28, .010), "gold", C @ M)

    def spike(d, L, r):
        d = V(d).normalized(); p = V(0, .625, 0)
        F = frame(p + d * .335, p + d)
        m.add(lathe([(r * 1.25, 0), (r * 1.55, .01), (r * 1.55, .05), (r * 1.1, .062)], 10, 28), "gold", F)
        m.add(lathe([(r * .82, .045), (r * 1.12, .105), (r * .5, L * .62), (0, L)], 6, 6), "teal_glow", F)
    for a in range(0, 360, 90):
        spike((math.sin(rad(a)), 0, math.cos(rad(a))), .262, .082)
        for e in (38, -38):
            spike((math.cos(rad(e)) * math.sin(rad(a + 45)), math.sin(rad(e)), math.cos(rad(e)) * math.cos(rad(a + 45))), .245, .078)
    spike((0, -1, 0), .292, .084)
    m.add(lathe([(.13, .955), (.13, .985), (.075, 1.0), (.06, 1.06), (0, 1.07)], 12, 28), "gold"); _ring(m, 1.145, .125, .038)
    return m


def storm_anchor():
    m = Model("storm_anchor", tile_m=.8, ao_dist=.3); m.part("Head")
    m.add(lathe([(.205, .28), (.165, .42), (.135, .60), (.122, .78), (.115, .95), (0, .96)], 10, 20), "iron")
    for y, r, h in ((.485, .180, .085), (.665, .150, .075), (.985, .100, .08)):
        m.add(ring(r * .7, r, h, 14, .014), "gold", T(0, y, 0))
        for i in range(6):
            a = rad(60 * i); m.rivet((math.sin(a) * r, y, math.cos(a) * r), (math.sin(a), 0, math.cos(a)), .020, n=6)
    m.push(T(0, .84, 0) @ R("Z", 90)); m.add(cyl(.082, .60, 12, .02), "iron", T(0, -.30, 0))
    m.add(cyl(.105, .20, 12, .02), "iron", T(0, -.10, 0))
    for s in (1, -1):
        m.add(ring(.05, .108, .075, 14, .014), "gold", T(0, s * .245, 0)); m.add(cyl(.088, .04, 12, .015), "gold", T(0, s * .305 - .02, 0)); m.add(dome(.045, 10, 3), "gold", T(0, s * .315, 0) @ (R("X", 0) if s > 0 else R("X", 180)))
    m.pop()
    for s in (1, -1):
        m.add(tube([(0, .19, 0), (s * .17, .185, 0), (s * .33, .25, 0), (s * .455, .37, 0), (s * .505, .50, 0)], [(.200, .205), (.185, .190), (.150, .160), (.110, .125), (.06, .07)], 8, 15, 2.4, hint=(0, 0, 1)), "iron")
        P = [(s * .655, .405, 0), (s * .47, .44, .165), (s * .29, .445, 0), (s * .47, .44, -.165), (s * .455, .735, 0), (s * .50, .40, 0)]
        m.add(Prim(P, [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4], [1, 0, 5], [2, 1, 5], [3, 2, 5], [0, 3, 5]], [1.0, .95, .95, 1.0, .7, .7, .7, .7], sm=6, convex=True), "gold")
        for z in (1, -1):
            m.add(tube([(s * .11, .11, z * .205), (s * .22, .15, z * .195), (s * .30, .24, z * .165), (s * .375, .235, z * .15)], [(.038, .02), (.045, .022), (.035, .018), (.012, .01)], 8, 40, hint=(0, 1, 0)), "gold")
            m.add(tube([(s * .10, .22, z * .205), (s * .17, .265, z * .19), (s * .22, .235, z * .19)], [(.025, .016), (.022, .015), (.010, .008)], 8, 40, hint=(0, 1, 0)), "gold")
    G = T(0, .195, .195) @ R("X", 90)
    m.add(lathe([(.09, -.02), (.145, -.02), (.150, .02), (.135, .045), (.10, .045)], 18, 28), "gold", G); m.add(dome(.102, 16, 4), "teal_glow", G @ T(0, .02, 0) @ S(1, .62, 1))
    m.add(extrude([(-.15, .02), (-.10, .10), (0, .03), (.10, .10), (.15, .02), (.05, -.10), (0, -.175), (-.05, -.10)], .04, .01), "gold", T(0, .18, -.205))
    m.box((.10, .06, .40), (0, .03, 0), "gold", .015); _ring(m, 1.145, .148, .042)
    return m


ASSETS = {f.__name__: ("characters", f) for f in (thiet, loi, da, an_dongson, linh_aodai)}
ASSETS.update({f.__name__: ("weapons", f) for f in (dragon_head, bronze_drum, star_mace, storm_anchor)})
