"""Ba mini-boss theo sheet concept v0.2. Vu khi ve roi trong sheet nen dung rieng o props.py va gan vao xuong tay trong game."""
import math
from core import *
from humanoids import *


def ragged_cape(m, y0, y1, w0, w1, z0, z1, mat, rag, bone="Chest", bow=.10, tint=1.0, n=14):
    def fn(u, v):
        t = u * 2 - 1
        x = t * (w0 + (w1 - w0) * v)
        fold = .018 * math.sin(u * math.pi * 7) * v
        z = -(z0 + (z1 - z0) * v) + bow * t * t * (1.25 - .5 * v) + fold
        k = int(round(u * n))
        y = y0 - (y0 - y1) * v + (rag[k % len(rag)] if v > .95 else 0)
        return (x, y, z)
    m.bone = bone
    m.add(sheet(fn, n, 6, .024, 45), mat, tint=tint)
    m.bone = None


def ragged_skirt(m, y0, y1, r0, r1, mat, rag, n=20, z0=0.0, tint=1.0, a0=0.0):
    def fn(u, v):
        a = math.radians(a0 + (360 - 2 * a0) * u)
        k = 1 + .03 * math.sin(u * math.pi * 16) * v
        rx, rz = (r0[0] + (r1[0] - r0[0]) * v) * k, (r0[1] + (r1[1] - r0[1]) * v) * k
        j = int(round(u * n)) % n
        y = y0 - (y0 - y1) * v + (rag[j % len(rag)] if v > .95 else 0)
        return (rx * math.sin(a), y, rz * math.cos(a) + z0)
    m.bone = "Hips"
    m.add(sheet(fn, n, 4, .022, 45), mat, tint=tint)
    m.bone = None


def gate_captain():
    m = Model("gate_captain", tile_m=.6, ao_dist=.42)
    m.scale = 1.55
    m.part("Body")
    rig(m, .55, .84, 1.16, 1.46, (.34, 1.09, 0), (.455, .83, 0), (.535, .68, .02), (.575, .50, .05), .235, .33, .14, .24)
    legs(m, .165, .145, .14, "iron")
    for s in (1, -1):
        cuffband(m, s, "LowerLeg", (s * .24, .22, 0), .165, .05, "gold")
        m.bone = SIDE[s] + "LowerLeg"
        m.add(extrude([(-.09, .06), (-.075, -.04), (0, -.10), (.075, -.04), (.09, .06), (0, .095)], .07, .025), "gold", T(s * .235, .345, .15) @ R("Y", 8 * s))
        m.add(extrude([(-.055, .035), (-.045, -.025), (0, -.06), (.045, -.025), (.055, .035), (0, .058)], .09, .015), "iron", T(s * .235, .345, .15) @ R("Y", 8 * s))
        m.bone = None
        boot(m, s, s * .245, .32, .47, .19, "iron", "iron", "gold", sole_tint=.9, toe_rivets=True, turn=8)
    torso(m, [(.52, .27, .22), (.66, .27, .23), (.82, .30, .25), (1.0, .37, .285), (1.11, .33, .26), (1.18, .19, .18)], "iron", .60, .84)
    chestplate(m, .86, 1.12, (.23, .30, .30, .24), .37, .285, "iron", out=.02, ridge=.05, tint=1.15, dip=.06)
    m.bone = "Chest"
    m.add(ring(.03, .058, .03, 12, .008), "gold", T(0, 1.02, .345) @ R("X", 90)); m.add(dome(.036, 8, 3), "gold", T(0, 1.02, .355) @ R("X", 90))
    for s in (1, -1):
        m.beam((s * .30, .93, .20), (s * .12, 1.01, .315), .045, .03, "gold", .008)
    m.add(lathe([(.17, 0), (.245, 0), (.262, .025), (.24, .10), (.19, .11), (.17, .02)], 14, 30, .5, [.7, 1, .85, 1, .5]), "iron", T(0, 1.09, -.02) @ R("X", 12) @ S(1, .8, 1), tint=1.05)
    m.gear((0, 1.0, -.305), (0, 0, -1), .12, .05, 8)
    for s in (1, -1):
        m.beam((s * .10, 1.0, -.30), (s * .25, 1.06, -.255), .05, .03, "gold", .01)
    m.bone = None
    skirt(m, .70, .52, (.29, .245), (.34, .27), "iron", tint=.85)
    m.bone = "Hips"
    for a in (40, -40, 90, -90):
        t = math.radians(a)
        m.push(T(.335 * math.sin(t), .60, .268 * math.cos(t)) @ R("Y", a) @ R("X", -20))
        m.box((.27, .25, .035), (0, 0, .02), "gold", .02)
        m.box((.215, .195, .04), (0, .005, .03), "iron", .014, tint=1.1)
        m.pop()
    m.bone = None
    belt(m, .775, .30, .258, .095, mat="iron", buckle=(.02, .02))
    m.bone = "Hips"; m.gear((0, .775, .285), (0, 0, 1), .115, .055, 8); m.bone = None
    tabard(m, .70, .32, .20, .30, .335, "red", "gold", fork=False, w1=.19)
    ragged_cape(m, 1.10, .27, .26, .47, .27, .42, "red", [.0, .09, -.02, .06, .11, -.03, .05, 0, .10, -.02, .07, .02, .10, -.01, .03])
    arms(m, (.15, .13, .115), "iron", (.32, 1.08, 0))
    s = -1                                          # vai phai: giap ba lop vien dong
    pauldron(m, s, (-.40, 1.085, 0), .185, rim="gold", rimt=1, tilt=18, sq=(1.0, 1.0, 1.2), n=14, band="gold")
    m.bone = "RightUpperArm"; m.rivet((-.50, 1.17, .10), (-.6, .6, .5), .05)
    m.bone = "LeftUpperArm"                          # vai trai: khien tron lon
    M = frame((.385, 1.10, .10), (.385 + .66, 1.10 + .24, .10 + .70)) @ S(1.0)
    m.add(lathe([(0, .05), (.12, .03), (.225, -.02), (.245, 0), (.18, .06), (.09, .095), (0, .10)], 20, 40, 0), "iron", M, tint=1.05)
    m.add(ring(.212, .268, .05, 20, .012), "gold", M @ T(0, -.025, 0))
    m.add(cyl(.075, .05, 12, .012), "gold", M @ T(0, .075, 0)); m.add(dome(.05, 10, 3), "gold", M @ T(0, .12, 0))
    for i in range(4):
        m.add(box((.05, .022, .17), .006), "gold", M @ R("Y", 45 + 90 * i) @ T(0, .066, .145) @ R("X", 20))
    for i in range(8):
        m.add(dome(.017, 6, 2), "gold", M @ R("Y", 45 * i) @ T(0, .022, .24))
    m.bone = None
    for s in (1, -1):
        c, d = along(m, s, "el", "wr", .55)
        cuffband(m, s, "LowerArm", c, .135, .17, "iron", d, .97, 1.05)
        cuffband(m, s, "LowerArm", c + d * .10, .152, .05, "gold", d, rivets=5)
        cuffband(m, s, "LowerArm", c - d * .10, .142, .05, "gold", d, rivets=5)
        hand(m, s, along(m, s, "wr", "hd", .25)[0], .20, "iron", (.12, -1, .1), tint=.95)
    m.push(T(0, .055, .02))
    m.bone = "Head"
    m.add(dome(1, 14, 5, 0, 90, 50), "iron", T(0, 1.25, 0) @ S(.140, .155, .15))
    m.add(bodyloft([(1.10, .105, .115, 0), (1.25, .132, .142, 0)], 12, 50, 2.2), "iron", tint=.75)
    slit(m, 1.232, .158, .20, .032, bend=.08, gap=.035, slant=.012, tint=(1, .38, .32))
    visor(m, 74, lambda t: 1.21 + .01 * abs(t), lambda t: 1.085 + .035 * abs(t), lambda t, v: .163 + .018 * (1 - abs(t)), "iron", .022, 8, 2, tint=1.1)
    visor(m, 78, lambda t: 1.30, lambda t: 1.255 + .012 * abs(t), lambda t, v: .165 + .018 * (1 - abs(t)), "gold", .026, 8, 1)
    for s in (1, -1):
        m.beam((s * .035, 1.10, .182), (s * .035, 1.205, .184), .022, .026, "gold", .005)
        m.beam((s * .128, 1.12, .11), (s * .138, 1.29, .105), .024, .036, "gold", .005)
        m.cyl((s * .125, 1.235, -.02), (s * .165, 1.235, -.02), .04, "iron", n=8, tint=1.1)
    m.beam((0, 1.25, .185), (0, 1.40, .085), .05, .05, "gold", .012, taper=(.7, .8))
    pts = [(0, 1.385, .06), (0, 1.52, .04), (0, 1.60, -.07), (0, 1.565, -.23), (0, 1.44, -.345), (0, 1.27, -.40), (0, 1.14, -.41)]
    m.add(tube(pts, [(.055, .045), (.10, .075), (.125, .085), (.125, .085), (.105, .07), (.07, .05), (.02, .02)], 10, 60, hint=(1, 0, 0)), "red", tint=1.05)
    for q in (-1, 1):
        m.add(tube([(p[0] + q * .055, p[1] + .012, p[2] + .01) for p in pts[:-1]], [(.03, .04), (.055, .07), (.07, .08), (.07, .08), (.055, .06), (.02, .02)], 6, 60, hint=(1, 0, 0)), "red")
    m.pop(); m.bone = None
    return m


def chain_warden():
    m = Model("chain_warden", tile_m=.6, ao_dist=.40)
    m.scale = 1.55
    m.part("Body")
    rig(m, .64, .92, 1.24, 1.50, (.33, 1.22, .06), (.47, .90, .03), (.545, .69, .03), (.555, .50, .06), .225, .37, .15, .22)
    legs(m, .125, .105, .10, "iron")
    for s in (1, -1):
        m.bone = SIDE[s] + "LowerLeg"
        m.add(extrude([(-.085, .055), (-.085, -.03), (0, -.085), (.085, -.03), (.085, .055)], .08, .028), "gold", T(s * .225, .39, .085) @ R("Y", 6 * s))
        m.bone = None
        cuffband(m, s, "LowerLeg", (s * .225, .40, 0), .122, .05, "gold")
        cuffband(m, s, "LowerLeg", (s * .23, .185, 0), .125, .055, "gold", rivets=6)
        boot(m, s, s * .235, .235, .40, .16, "iron", "iron", "iron", sole_tint=.85, turn=8, cap_tint=1.2)
    m.blend = ("Hips", "Chest", (0, .84, 0), (0, 1, 0), .2)
    m.add(bodyloft([(.60, .22, .18, 0), (.74, .215, .185, 0), (.86, .235, .20, .01), (1.02, .29, .235, .02), (1.18, .32, .26, .03), (1.30, .25, .23, .04), (1.36, .13, .14, .05)], 14, 40, 2.5), "iron", tint=.95)
    m.blend = None
    m.bone = "Chest"
    m.add(lathe([(.13, 0), (.20, 0), (.21, .03), (.18, .08), (.13, .09)], 14, 30, .5, [.7, 1, .85, 1]), "iron", T(0, 1.24, .12) @ R("X", 32), tint=1.1)
    m.bone = None
    belt(m, .86, .255, .222, .085, buckle=(.10, .11), inner="leather")
    ragged_skirt(m, .83, .42, (.235, .20), (.33, .30), "rust", [.10, -.05, .12, .02, -.06, .10, .03, -.08, .12, 0], n=20)
    tabard(m, .80, .20, .20, .25, .29, "rust", None, fork=False, w1=.12)
    m.bone = "Hips"
    for x, k, y in ((0, 1.0, .735), (.205, .70, .745), (-.205, .70, .72)):   # o khoa deo that lung
        z = .285 if x == 0 else .235
        m.push(T(x, y, z) @ R("Y", 45 * x / .205 if x else 0) @ S(k))
        m.box((.18, .155, .07), (0, -.02, 0), "gold", .02)
        m.add(ring(.018, .001 + .03, .012, 8, .002), "dark", T(0, 0, .036) @ R("X", 90)); m.box((.022, .06, .012), (0, -.04, .037), "dark", .002, tint=.4)
        m.add(tube([(-.055, .05, 0), (-.055, .11, 0), (-.03, .145, 0), (.03, .145, 0), (.055, .11, 0), (.055, .05, 0)], .018, 6), "gold")
        m.pop()
    m.bone = None
    arms(m, (.105, .092, .085), "iron", (.31, 1.20, .05))
    for s in (1, -1):
        pauldron(m, s, (s * .355, 1.215, .05), .172, rim="gold", rimt=1, tilt=26, sq=(1.05, .85, 1.12), n=14)
        m.bone = SIDE[s] + "UpperArm"; m.rivet((s * .47, 1.27, .10), (s * .7, .5, .4), .035); m.bone = None
        c, d = along(m, s, "el", "wr", .05)
        cuffband(m, s, "LowerArm", c, .118, .10, "gold", d, 1.06, rivets=5)
        c, d = along(m, s, "el", "wr", .50)
        cuffband(m, s, "LowerArm", c, .108, .14, "iron", d, 1.0, 1.1)
        c, d = along(m, s, "el", "wr", .98)
        cuffband(m, s, "LowerArm", c, .118, .075, "gold", d, rivets=6)
        hand(m, s, along(m, s, "wr", "hd", .30)[0], .185, "iron", (.05, -1, .12), tint=1.0)
    k = dict(L=.150, W=.105, r=.027, seg=8, n=5, tint=1.12)   # xich quan nguoi
    m.bone = "Chest"
    m.chain([(-.22, 1.30, .20), (-.12, 1.20, .30), (.02, 1.09, .305), (.15, 1.0, .275), (.25, .95, .18), (.29, .97, 0), (.24, 1.02, -.20), (.08, 1.10, -.27), (-.10, 1.22, -.27), (-.23, 1.33, -.17), (-.27, 1.36, .02), (-.22, 1.30, .20)], **k)
    m.chain([(-.24, 1.02, .19), (-.10, .96, .265), (.06, .925, .27), (.20, .93, .22), (.28, .95, .05), (.25, 1.0, -.16), (.08, .99, -.245), (-.12, .98, -.24), (-.26, 1.0, -.10), (-.28, 1.02, .06), (-.24, 1.02, .19)], start=1, **k)
    m.chain([(-.20, 1.40, .05), (-.10, 1.42, -.10), (.08, 1.40, -.16), (.20, 1.33, -.14), (.24, 1.22, -.22), (.10, 1.12, -.29)], **k)
    m.bone = "Head"                                 # long sat
    m.push(T(0, 1.335, .235) @ R("X", 13) @ T(0, -1.33, 0))
    m.add(bodyloft([(1.20, .09, .09, 0), (1.42, .095, .095, 0), (1.48, .06, .06, 0)], 10, 40, 2), "dark", tint=.6)
    m.add(ring(.115, .162, .055, 16, .010), "iron", T(0, 1.17, 0), tint=1.15)
    m.add(ring(.118, .160, .045, 16, .010), "gold", T(0, 1.405, 0))
    for i in range(12):
        a = 2 * math.pi * (i + .5) / 12
        p = (.142 * math.sin(a), .142 * math.cos(a))
        m.beam((p[0], 1.20, p[1]), (p[0], 1.42, p[1]), .022, .022, "iron", .005, tint=1.3)
        if i % 2 == 0:
            q = [(math.sin(a) * .142 * math.cos(math.radians(b)), 1.445 + .085 * math.sin(math.radians(b)), math.cos(a) * .142 * math.cos(math.radians(b))) for b in (0, 25, 50, 75, 90)]
            m.add(tube(q, .013, 5), "gold")
            m.rivet((.162 * math.sin(a), 1.43, .162 * math.cos(a)), (math.sin(a), 0, math.cos(a)), .014, n=6)
    m.add(cyl(.045, .03, 10, .006), "gold", T(0, 1.52, 0)); m.add(torus(.045, .016, 12, 6), "gold", T(0, 1.59, 0) @ R("X", 90))
    for s in (1, -1):
        m.ball((s * .045, 1.335, .095), (.026, .018, .014), "ember_glow", 8, 5, tint=(1, .45, .35))
    m.pop(); m.bone = None
    return m


def furnace_overseer():
    m = Model("furnace_overseer", tile_m=.6, ao_dist=.42)
    m.scale = 1.6
    m.part("Body")
    rig(m, .52, .82, 1.12, 1.44, (.36, 1.05, 0), (.50, .80, .02), (.545, .62, .04), (.56, .47, .06), .285, .30, .13, .25)
    legs(m, .19, .17, .16, "iron")
    for s in (1, -1):
        cuffband(m, s, "LowerLeg", (s * .29, .285, 0), .185, .06, "gold", rivets=6)
        boot(m, s, s * .295, .375, .50, .19, "iron", "iron", "gold", sole_tint=.85, toe_rivets=True, turn=6, sole_h=.36)
    m.blend = ("Hips", "Chest", (0, .72, 0), (0, 1, 0), .24)
    m.add(bodyloft([(.48, .33, .28, 0), (.64, .345, .30, .01), (.82, .355, .315, .02), (1.0, .36, .31, .03), (1.12, .29, .25, .05), (1.20, .17, .16, .07)], 14, 40, 2.6), "red", tint=.9)
    m.blend = None
    m.bone = "Chest"
    m.add(lathe([(.15, 0), (.235, 0), (.25, .03), (.20, .09), (.15, .10)], 14, 40, .5), "red", T(0, 1.09, .11) @ R("X", 18))
    m.bone = None
    ragged_skirt(m, .72, .27, (.355, .31), (.445, .40), "red", [.08, -.06, .10, .0, -.05, .09, .02, -.07], n=22, z0=.01)
    belt(m, .755, .372, .332, .09, buckle=(.02, .02), z0=.01)
    m.blend = ("Hips", "Chest", (0, .74, 0), (0, 1, 0), .2)              # tap de da
    def apron(u, v):
        t = u * 2 - 1
        w = .25 + .10 * min(1, v * 2.2)
        y = 1.03 - .69 * v
        z = .345 + .055 * math.sin(math.pi * min(1, v * 1.15)) + .05 * v - .10 * t * t
        return (t * w, y, z)
    m.add(sheet(apron, 8, 7, .03, 45, edge=.012), "leather", tint=1.05)
    m.blend = None
    m.bone = "Hips"
    m.push(T(0, .69, .425) @ R("X", 4)); m.box((.30, .17, .035), (0, 0, 0), "leather", .012, tint=1.15); m.box((.30, .055, .045), (0, .06, .004), "leather", .010, tint=1.25)
    for x in (-.13, .13):
        m.rivet((x, .06, .03), r=.013, n=6)
    m.pop()
    m.add(torus(.052, .014, 12, 6), "gold", T(-.30, .64, .28) @ R("Y", -40))
    for s in (1, -1):
        m.push(T(s * .36, .66, .13) @ R("Y", 70 * s)); m.box((.13, .15, .06), (0, 0, 0), "leather", .015, tint=.95); m.pop()
    m.bone = None
    for s in (1, -1):
        strap(m, [(s * .17, 1.00, .36), (s * .19, 1.12, .27), (s * .20, 1.20, .10), (s * .20, 1.17, -.10)], .075, "leather", .028, tint=1.1)
        m.bone = "Chest"; m.box((.12, .12, .03), (s * .172, 1.02, .375), "gold", .02, rot=R("X", -14)); m.box((.07, .07, .04), (s * .172, 1.02, .377), "leather", .01, rot=R("X", -14)); m.bone = None
    arms(m, (.145, .135, .12), "red", (.34, 1.04, 0), "iron")
    for s in (1, -1):
        pauldron(m, s, (s * .395, 1.05, .01), .20, rim="gold", rimt=1, tilt=26, sq=(1.05, .95, 1.15), n=14, band="gold")
    c, d = along(m, 1, "el", "wr", .30)                 # tay trai thuong
    cuffband(m, 1, "LowerArm", c, .145, .06, "gold", d, rivets=6)
    c, d = along(m, 1, "el", "wr", .95)
    cuffband(m, 1, "LowerArm", c, .130, .06, "gold", d, rivets=6)
    hand(m, 1, along(m, 1, "wr", "hd", .30)[0], .19, "iron", (.05, -1, .12))
    m.bone = "RightLowerArm"                            # gang tay khong lo ben phai
    a, b = V(-.49, .93, .01), V(-.60, .62, .05)
    M = frame(a, b); L = (b - a).length
    m.add(lathe([(0, -.03), (.15, -.02), (.185, .02), (.215, L * .45), (.225, L * .8), (.20, L), (0, L)], 14, 40, .5), "iron", M)
    for t, r in ((.12, .20), (.62, .232)):
        m.add(ring(r * .85, r * 1.04, .075, 14, .014), "gold", M @ T(0, L * t, 0))
        for i in range(7):
            q = V(math.sin(i * .9), 0, math.cos(i * .9)); m.add(dome(.024, 6, 2), "gold", M @ T(q.x * r * 1.03, L * t + .037, q.z * r * 1.03) @ frame((0, 0, 0), q))
    m.bone = "RightHand"
    m.push(frame(V(-.60, .62, .05), V(-.625, .40, .09), (0, 0, 1)))
    m.add(bodyloft([(-.03, .19, .17, 0), (.05, .21, .18, 0), (.10, .20, .17, 0)], 10, 30, 3.2), "gold", tint=.95)
    m.add(bodyloft([(.06, .19, .16, 0), (.14, .19, .16, 0), (.17, .17, .14, 0)], 10, 30, 3.2), "iron")
    for i in range(4):
        x = (i - 1.5) * .092
        m.add(tube([(x, .13, 0), (x * 1.08, .23, .01), (x * 1.05, .31, .07), (x, .29, .14)], [.058, .064, .06, .048], 6, 40, 3), "iron", tint=1.05)
    m.add(tube([(.17, .06, .10), (.20, .15, .15), (.16, .23, .18)], [.055, .055, .042], 6, 40, 3), "iron", tint=1.05)
    m.pop(); m.bone = None
    m.bone = "Chest"                                    # noi hoi sau lung
    m.push(T(0, 0, -.32))
    m.add(bodyloft([(.74, .20, .15, 0), (.80, .29, .20, 0), (.95, .345, .235, 0), (1.15, .345, .235, 0), (1.29, .28, .20, 0), (1.35, .20, .15, 0)], 16, 40, 2.3), "iron")
    m.add(bodyloft([(1.265, .275, .20, 0), (1.27, .31, .225, 0), (1.31, .30, .215, 0), (1.315, .25, .18, 0)], 16, 30, 2.3), "gold")
    m.box((.36, .22, .05), (0, 1.03, -.215), "dark", .03, tint=.5)
    m.box((.30, .165, .03), (0, 1.035, -.235), "ember_glow", .01, tint=(1, .8, .45))
    for i in range(6):
        m.beam(((i - 2.5) * .054, .945, -.257), ((i - 2.5) * .054, 1.125, -.257), .016, .016, "iron", .003)
    m.box((.38, .055, .06), (0, .93, -.235), "gold", .014)
    arc = [(.19 * math.sin(math.radians(t)), 1.075 + .115 * math.cos(math.radians(t)), -.235) for t in range(-90, 91, 30)]
    m.add(tube(arc, .03, 6, 40, 3), "gold")
    for x in (-.1, .1):
        m.box((.055, .16, .04), (x, .845, -.215), "gold", .01, rot=R("X", -14))
    for s in (1, -1):
        m.push(T(s * .165, 1.31, .02) @ R("Z", -13 * s))
        m.add(ring(.07, .135, .05, 14, .012), "gold", T(0, 0, 0)); m.add(cyl(.10, .22, 14, .01), "iron")
        m.add(ring(.082, .122, .055, 14, .01), "gold", T(0, .19, 0)); m.add(cyl(.085, .01, 12, .002), "dark", T(0, .205, 0), tint=.3)
        m.pop()
        m.add(tube([(s * .30, 1.24, -.02), (s * .39, 1.23, -.04), (s * .415, 1.15, -.04), (s * .41, 1.0, -.04), (s * .37, .93, -.04), (s * .30, .92, -.03)], .042, 8), "iron", tint=1.15)
        for y in (1.15, 1.0):
            m.add(ring(.03, .058, .04, 10, .006), "iron", T(s * .413, y - .02, -.04), tint=1.3)
    m.pop()
    m.bone = "Head"
    m.push(T(0, .0, .20))
    m.add(dome(1, 14, 5, 0, 90, 50), "iron", T(0, 1.27, 0) @ S(.135, .16, .15))
    m.add(bodyloft([(1.12, .10, .11, 0), (1.27, .128, .142, 0)], 12, 50, 2.2), "iron", tint=.8)
    visor(m, 80, lambda t: 1.262, lambda t: 1.10 + .045 * abs(t), lambda t, v: .152 + .022 * (1 - abs(t)), "iron", .026, 8, 2, tint=1.1)
    visor(m, 80, lambda t: 1.335, lambda t: 1.302, lambda t, v: .155 + .02 * (1 - abs(t)), "iron", .026, 8, 1, tint=1.2)
    visor(m, 48, lambda t: 1.304, lambda t: 1.260, lambda t, v: .155 + .018 * (1 - abs(t)), "ember_glow", .018, 6, 1, tint=(1, .7, .4))
    crest(m, 1.27, .168, .158, .045, 28, 165, "gold", .03, 0, 1, (45, 75, 105), .016)
    for s in (1, -1):
        m.cyl((s * .12, 1.28, -.01), (s * .175, 1.28, -.01), .045, "gold", n=10); m.cyl((s * .17, 1.28, -.01), (s * .185, 1.28, -.01), .03, "iron", n=8)
    m.pop(); m.bone = None
    return m


ASSETS = {"gate_captain": ("bosses", gate_captain), "chain_warden": ("bosses", chain_warden), "furnace_overseer": ("bosses", furnace_overseer)}
