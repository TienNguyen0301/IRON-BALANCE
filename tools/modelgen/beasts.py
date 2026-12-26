"""Thu cong thanh (lon rung giap) va boss Cu Thu Thanh (rua phao dai): xuong bon chan rieng."""
import math
from core import *


def quad_rig(m, body, neck, head, jaw, tail, legs, extra=()):
    B = m.bones
    B["Root"] = ((0, 0, 0), (0, .2, 0), None)
    B["Body"] = (body[0], body[1], "Root")
    B["Neck"] = (neck[0], neck[1], "Body")
    B["Head"] = (head[0], head[1], "Neck")
    B["Jaw"] = (jaw[0], jaw[1], "Head")
    B["Tail"] = (tail[0], tail[1], "Body")
    for n, (h, k, f) in legs.items():
        for s, S_ in ((1, "Left"), (-1, "Right")):
            q = lambda p: (s * p[0], p[1], p[2])
            B[f"{S_}{n}Leg"] = (q(h), q(k), "Body")
            B[f"{S_}{n}Foot"] = (q(k), q(f), f"{S_}{n}Leg")


def zloft(rows, n=16, sm=50, p=2.3, cap=(True, True)):
    """Than nam doc Z: rows = [(z, y, rx, ry)]."""
    return loft([((0, y, z), (rx, 0, 0), (0, ry, 0), p) for z, y, rx, ry in rows], n, sm, cap)


def siege_beast():
    m = Model("siege_beast", tile_m=.9, ao_dist=.5)
    m.part("Body")
    quad_rig(m, ((0, .85, -.55), (0, .92, .35)), ((0, .90, .35), (0, .82, .72)), ((0, .80, .72), (0, .60, 1.30)), ((0, .50, .85), (0, .40, 1.2)), ((0, .95, -.80), (0, .45, -1.0)),
             {"Front": ((.40, .60, .42), (.42, .28, .44), (.42, .05, .55)), "Back": ((.38, .60, -.48), (.40, .28, -.50), (.40, .05, -.40))})
    prof = [(-.86, .84, .20, .22), (-.76, .86, .44, .42), (-.55, .88, .58, .53), (-.15, .90, .635, .57), (.25, .93, .65, .60), (.55, .90, .58, .56), (.80, .82, .46, .46)]

    def at(z, k=1.0):                                  # tiet dien than tai z
        for a, b in zip(prof, prof[1:]):
            if z <= b[0]:
                t = max(0, (z - a[0]) / (b[0] - a[0]))
                return [a[i] + (b[i] - a[i]) * t for i in (1, 2, 3)]
        return prof[-1][1:]

    def skin(z, deg, o=0.0):                           # diem tren da: deg = 0 dinh lung, + sang trai
        y, rx, ry = at(z)
        a = math.radians(deg)
        return V((rx + o) * math.copysign(abs(math.sin(a)) ** .87, math.sin(a)), y + (ry + o) * math.copysign(abs(math.cos(a)) ** .87, math.cos(a)), z)

    def arc(z0, w, d0, d1, mat, o=.03, th=.04, n=8, **k):
        m.add(sheet(lambda u, v: skin(z0 + (.5 - v) * w, d0 + (d1 - d0) * u, o), n, 1, th, 35, .8, edge=.018), mat, **k)
    H = dict(tint=(.80, .70, .68))
    m.bone = "Body"
    m.add(zloft(prof, 18), "stone", **H)
    for s in (1, -1):                                  # bap vai, bap dui
        m.ball((s * .45, .72, .42), (.24, .34, .30), "stone", 12, 8, **H)
        m.ball((s * .42, .70, -.48), (.25, .34, .32), "stone", 12, 8, **H)
    for n, z in (("Front", .44), ("Back", -.50)):
        for s, S_ in ((1, "Left"), (-1, "Right")):
            x = s * .42
            m.blend = (f"{S_}{n}Leg", f"{S_}{n}Foot", (x, .22, z), (0, -1, 0), .15); m.bone = None
            m.add(bodyloft_at(x, z, [(.0, .205, .215), (.05, .215, .225), (.16, .195, .20), (.30, .19, .20), (.50, .22, .24), (.66, .20, .22)]), "stone", **H)
            m.blend = None
            m.bone = f"{S_}{n}Leg"
            m.push(T(x, .235, z))
            m.add(lathe([(.16, 0), (.225, 0), (.24, .02), (.238, .10), (.222, .12), (.16, .12)], 12, 32, .5, [.7, 1, .85, 1, .7]), "iron", tint=1.35)
            for a in (0, 45, -45, 90, -90, 180):
                t = math.radians(a); m.rivet((.238 * math.sin(t), .06, .238 * math.cos(t)), (math.sin(t), 0, math.cos(t)), .026, n=6)
            m.pop()
            m.bone = f"{S_}{n}Foot"
            for q in (-1, 1):
                m.box((.19, .15, .18), (x + q * .098, .076, z + .175), "gold", .04, taper=(.9, .78))
    # yen do + dai sat vong lung
    m.bone = "Body"
    for s in (1, -1):
        def cloth(o, e):
            def fn(u, v):
                z = .10 - e - (.56 - 2 * e) * u
                tip = max(0, 1 - abs(u - .5) / .28) * 11
                return skin(z, s * (14 + (62 - e * 60 + tip) * v), o)
            return fn
        f1, f2 = cloth(.035, 0), cloth(.048, .055)
        m.add(sheet((lambda u, v: f1(u if s < 0 else 1 - u, v)), 6, 6, .03, 45), "gold")
        m.add(sheet((lambda u, v: f2(u if s < 0 else 1 - u, v)), 6, 6, .03, 45), "red", tint=.9)
        c = skin(-.18, s * 56, .062); n = (c - V(0, .9, -.18)).normalized()
        F = frame(c, c + n, (0, 0, -s)) @ R("X", -90)
        em = [[(-.11, .10), (.11, .10), (.11, .055), (.035, .055), (.025, -.13), (0, -.16), (-.025, -.13), (-.035, .055), (-.11, .055)], [(-.13, .015), (-.06, -.005), (-.06, -.07), (-.10, -.05)], [(.13, .015), (.06, -.005), (.06, -.07), (.10, -.05)]]
        for q in em:
            m.add(extrude(q, .02, .004), "gold", F)
    for z, w in ((.15, .11), (-.52, .11)):
        arc(z, w, -78, 78, "iron", .055, .06, 12, tint=1.45)
        for d in (-62, -34, 34, 62):
            p = skin(z, d, .07); m.stud(p, p - V(0, .9, z), .085, .045)
        p = skin(z, 0, .08); m.box((.24, .09, .17), p, "gold", .025)
    m.add(sheet(lambda u, v: V((.5 - v) * -.17, 0, 0) + skin(.12 - .62 * u, 0, .055), 6, 1, .05, 35), "iron", tint=1.05)
    m.rivet(skin(-.2, 0, .075), (0, 1, 0), .03)
    p = skin(-.52, 0, .12)
    m.add(tube([p + V(-.10, 0, 0), p + V(-.09, .07, 0), p + V(.09, .07, 0), p + V(.10, 0, 0)], .022, 6, 60), "gold")
    m.push(T(0, 0, -.70)); m.pop()
    arc(-.72, .16, -60, 60, "iron", .045, .06, 8, tint=1.35)
    for d in (-40, 40):
        p = skin(-.72, d, .06); m.stud(p, p - V(0, .86, -.72), .07, .035)
    for s in (1, -1):                                  # giap vai cheo + dai bung
        m.add(sheet(lambda u, v: skin(.16 + .40 * (u if s > 0 else 1 - u) + (v - .5) * .13, s * (62 + 44 * (u if s > 0 else 1 - u) + (.5 - v) * 13), .06 + .02 * math.sin(math.pi * u)), 6, 1, .06, 35, .8, edge=.018), "iron", tint=1.45)
        for u in (.12, .5, .88):
            p = skin(.16 + .40 * u, s * (62 + 44 * u), .095 + .02 * math.sin(math.pi * u)); m.stud(p, p - V(0, .85, .3), .075, .045)
    m.add(sheet(lambda u, v: skin(-.12 + (.5 - v) * .10, 78 + 204 * u, .02), 12, 1, .03, 35), "leather")
    for s in (1, -1):
        p = skin(-.12, s * 104, .045); n = (p - V(0, .9, -.12)).normalized(); F = frame(p, p + n, (0, 0, 1)) @ R("X", -90)
        for q in (-1, 1):
            m.add(box((.15, .03, .03), .007), "gold", F @ T(0, q * .06, 0)); m.add(box((.03, .15, .03), .007), "gold", F @ T(q * .06, 0, 0))
    # bom gai
    for i, (z, h, dx) in enumerate(((.78, .20, 0), (.66, .27, .07), (.66, .27, -.07), (.52, .33, 0), (.42, .30, .11), (.42, .30, -.11), (.34, .33, 0), (.26, .26, .08), (.26, .26, -.08))):
        a = skin(z, dx * 160, -.04)
        d = V(dx * 1.6, 1, -.75).normalized()
        m.add(tube([a, a + d * h * .45 + V(0, 0, .02), a + d * h * 1.15], [.12, .105, .006], 6, 22, flat=.6), "iron", tint=(.95 + .1 * (i % 3), .84 + .09 * (i % 3), .82 + .09 * (i % 3)))
    # duoi
    m.bone = "Tail"
    m.add(tube([(0, 1.02, -.82), (0, .98, -.96), (0, .80, -1.02)], [.06, .05, .042], 8), "stone", **H)
    m.cyl((0, .83, -1.015), (0, .77, -1.02), .06, "gold", n=8)
    for q in (-1, 0, 1):
        m.add(tube([(q * .02, .78, -1.02), (q * .055, .64, -1.045 + .02 * abs(q)), (q * .015, .45, -1.02)], [.035, .062, .006], 6, 30), "iron", tint=.85)
    # dau: moi chi tiet dat theo be mat hd() de khong bi chim
    HP = [(.55, .95, .53, .50), (.76, .91, .51, .48), (.93, .82, .47, .43), (1.06, .70, .38, .35), (1.18, .61, .28, .24), (1.25, .59, .21, .18)]
    m.blend = ("Neck", "Head", (0, .78, .78), (0, -.2, 1), .25); m.bone = None
    m.add(zloft(HP, 16, 45, 2.5), "stone", tint=(.88, .77, .75))
    m.blend = None; m.bone = "Head"

    def hd(z, deg, o=0.0):
        i = next((i for i in range(len(HP) - 2) if z <= HP[i + 1][0]), len(HP) - 2)
        a, b = HP[i], HP[i + 1]; t = (z - a[0]) / (b[0] - a[0])
        y, rx, ry = [a[j] + (b[j] - a[j]) * t for j in (1, 2, 3)]
        q = math.radians(deg)
        p = V(rx * math.copysign(abs(math.sin(q)) ** .8, math.sin(q)), y + ry * math.copysign(abs(math.cos(q)) ** .8, math.cos(q)), z)
        return p + V(math.sin(q), math.cos(q) * .8, .6).normalized() * o
    sn = [(-.215, -.10), (-.16, -.165), (.16, -.165), (.215, -.10), (.18, .11), (.11, .165), (-.11, .165), (-.18, .11)]
    m.add(extrude(sn, .15, .035), "skin", T(0, .60, 1.29) @ R("X", -7), tint=(.62, .50, .52))
    for s in (1, -1):
        m.add(extrude([(-.035, -.055), (.035, -.06), (.04, .045), (.0, .068), (-.035, .035)], .02, .004), "dark", T(s * .085, .595, 1.362) @ R("X", -7) @ R("Z", 8 * s), tint=.3)
        m.bone = "Jaw"
        m.add(tube([(s * .25, .43, 1.08), (s * .355, .45, 1.18), (s * .39, .58, 1.235), (s * .37, .72, 1.23), (s * .335, .83, 1.20)], [.08, .085, .072, .046, .006], 8, 60), "ivory")
        M = frame((s * .275, .435, 1.105), (s * .35, .46, 1.18))
        m.add(lathe([(.07, 0), (.112, 0), (.12, .015), (.12, .085), (.108, .10), (.07, .10)], 10, 30, .5, [.7, 1, .85, 1, .7]), "iron", M @ T(0, -.02, 0), tint=1.35)
        for a in (0, 90, 180, 270):
            t = math.radians(a); m.add(dome(.022, 6, 2), "gold", M @ T(.118 * math.sin(t), .03, .118 * math.cos(t)) @ frame((0, 0, 0), (math.sin(t), 0, math.cos(t))))
        m.add(tube([(s * .30, .44, 1.0), (s * .37, .45, 1.02), (s * .40, .53, 1.03), (s * .385, .60, 1.02)], [.05, .052, .04, .005], 7, 60), "ivory", tint=.9)
        m.bone = "Head"
        # mat duoi may giap
        e = hd(1.04, s * 51, -.012)
        m.ball(e, (.115, .062, .05), "ember_glow", 10, 6, rot=R("Y", 34 * s) @ R("X", -22) @ R("Z", 24 * s))

        def brow(u, v):                                # tam may: tu song mui ra thai duong
            w = u if s > 0 else 1 - u
            return hd(1.15 - .25 * w - .15 * v, s * (4 + 58 * w - 24 * v * w), .035 + .04 * (1 - v))
        m.add(sheet(brow, 5, 2, .07, 25, .8, edge=.018), "iron", tint=1.4)
        # tai: long tai huong truoc-ngoai
        q = [V(s * .37, 1.08, .74), V(s * .50, 1.21, .70), V(s * .60, 1.40, .62)]
        hn = (1, 0, -.75 * s)
        m.add(tube(q, [(.14, .06), (.155, .055), (.008, .008)], 8, 40, hint=hn), "skin", tint=(.58, .46, .47))
        f_ = V(s * .6, 0, .8) * .034
        m.add(tube([p + f_ for p in (q[0].lerp(q[1], .35), q[1], q[1].lerp(q[2], .70))], [(.075, .022), (.088, .022), (.012, .012)], 6, 40, hint=hn), "red", tint=.8)
    ridge = lambda u, v: hd(1.16 - .40 * u, (v - .5) * 26, .085)
    m.add(sheet(ridge, 4, 1, .07, 30, .8, edge=.018), "iron", tint=1.5)
    p = hd(.84, 0, .115); m.box((.27, .10, .13), p, "gold", .025, rot=R("X", 24))
    p = hd(1.06, 0, .12); m.stud(p, (0, .62, 1), .17, .09, hint=(1, 1, 0))
    m.bone = "Jaw"
    m.add(zloft([(.80, .48, .30, .13), (1.05, .46, .25, .11), (1.21, .47, .17, .07)], 12, 45, 2.6), "stone", tint=.7)
    m.bone = None
    return m


def bodyloft_at(x, z, rows, n=12, sm=45, p=2.5):
    return loft([((x, y, z), (rx, 0, 0), (0, 0, rz), p) for y, rx, rz in rows], n, sm)


def fortress_beast():
    m = Model("fortress_beast", tile_m=1.3, ao_dist=.8)
    m.part("Body")
    quad_rig(m, ((0, 1.1, -1.0), (0, 1.2, .9)), ((0, 1.15, 1.1), (0, 1.12, 1.55)), ((0, 1.12, 1.55), (0, 1.0, 2.35)), ((0, .85, 1.70), (0, .72, 2.25)), ((0, .95, -1.35), (0, .80, -1.75)),
             {"Front": ((1.02, .95, .92), (1.12, .48, .98), (1.14, .08, 1.10)), "Back": ((1.02, .95, -.92), (1.12, .48, -.96), (1.14, .08, -.84))})
    N, A, B_ = 16, 1.46, 1.44                          # mai bat giac bo tron
    shell = [(1.10, .96), (1.22, 1.03), (1.42, 1.0), (1.80, .90), (2.10, .76), (2.32, .58), (2.42, .44)]

    def rad(y):
        for (a, r), (b, q) in zip(shell, shell[1:]):
            if y <= b:
                return r + (q - r) * max(0, (y - a) / (b - a))
        return shell[-1][1]

    def pt(deg, y, o=0.0):
        t = math.radians(deg); k = rad(y); c, s_ = math.sin(t), math.cos(t)
        f = (abs(c) ** 2.7 + abs(s_) ** 2.7) ** (-1 / 2.7)
        return V((A * k + o) * f * c, y, (B_ * k + o) * f * s_)
    m.bone = "Body"
    m.add(loft([((0, y, 0), (A * r, 0, 0), (0, 0, B_ * r), 2.7) for y, r in shell], N, 18, (True, True), .8), "stone", tint=.62)
    m.add(loft([((0, y, 0), (rx, 0, 0), (0, 0, rz), 3) for y, rx, rz in ((.50, .62, 1.0), (.62, .85, 1.22), (.95, 1.05, 1.36), (1.2, 1.2, 1.40))], 14, 25), "stone", tint=.78)
    for i in range(16):                                # vay da noi tren mai, ke giua cac vay toi
        d = 11.25 + 22.5 * i
        for y0, y1, w in ((1.36, 1.70, 10.0), (1.75, 2.04, 9.7), (2.10, 2.30, 9.4)):
            m.add(sheet(lambda u, v: pt(d + (u * 2 - 1) * w, y0 + (y1 - y0) * v, .035), 1, 1, .07, 10, .78, edge=.026), "stone", tint=1.16 + .10 * (i % 3 == 0) - .08 * (i % 2))

    def band(y0, h, zig, o, th, seg=32, mat="gold", fb=0.0):
        def wave(d):                                   # dai dong gap khuc: ha xuong o hai suon; fb = muc o giua mat truoc / sau
            k = abs(((d + 45) % 90) - 45) / 45          # 0 o truc chinh, 1 o goc
            c = fb if ((d + 45) % 180) < 90 else 0
            return c + (zig - c) * min(1, max(0, (k - .42) / .22))
        m.add(sheet(lambda u, v: pt(360 * u, y0 + wave(360 * u) + h * v, o), seg, 1, th, 22), mat)
        return wave
    w1 = band(1.08, .24, .22, .06, .09, fb=.14)
    w2 = band(2.00, .18, -.17, .055, .07)
    for i in range(16):
        d = 11.25 + 22.5 * i
        p = pt(d, 1.20 + w1(d), .11); m.rivet(p, V(p.x, .3, p.z), .042, n=6)
        p = pt(d, 2.095 + w2(d), .095); m.rivet(p, V(p.x, .8, p.z), .034, n=6)
    # thap tren dinh
    m.add(loft([((0, y, 0), (r, 0, 0), (0, 0, r), 3.4) for y, r in ((2.36, .60), (2.52, .56))], 16, 25), "stone")
    m.add(loft([((0, y, 0), (r, 0, 0), (0, 0, r), 3.4) for y, r in ((2.50, .60), (2.52, .63), (2.66, .63), (2.68, .60))], 16, 25), "gold")
    for i in range(8):
        d = 45 * i; t = math.radians(d); k = .50 if i % 2 == 0 else .54
        m.box((.22, .13, .15), (k * math.sin(t), 2.71, k * math.cos(t)), "stone", .03, rot=R("Y", d), tint=1.05)
        for q in (-1, 1):
            m.rivet((.632 * math.sin(math.radians(d + 11 * q)) * (1 if i % 2 == 0 else 1.17), 2.59, .632 * math.cos(math.radians(d + 11 * q)) * (1 if i % 2 == 0 else 1.17)), (math.sin(t), 0, math.cos(t)), .026, n=5)
    m.add(loft([((0, y, 0), (.545, 0, 0), (0, 0, .545), 3.4) for y in (2.60, 2.695)], 16, 25), "stone", tint=.9)
    m.cyl((0, 2.66, 0), (0, 2.74, 0), .13, "gold", n=10); m.cyl((0, 2.70, 0), (0, 3.18, 0), .042, "wood", n=8)
    m.cyl((0, 2.98, 0), (0, 3.03, 0), .062, "gold", n=8); m.ball((0, 3.22, 0), .065, "gold", 8, 6)

    def fl(u, v):
        x = .05 + .58 * u
        tail = (.07 * (1 - abs(2 * v - 1))) * (u > .99)
        return (x - tail, 3.14 - .24 * v * (1 - .12 * u) + .035 * math.sin(u * 6.5), .04 * math.sin(u * 7))
    m.add(sheet(fl, 6, 2, .018, 60), "red", tint=1.15)
    # cot go bon goc, xich hai suon, khuyen dong, dinh thap
    for sx in (1, -1):
        for sz in (1, -1):
            d = math.degrees(math.atan2(sx, sz))
            a, b = pt(d, 1.38, .12), pt(d, 2.06, .20)
            b = V(b.x, 2.36, b.z)
            m.beam(a, b, .22, .20, hint=(sz, 0, -sx))
            M = frame(a, b, (sz, 0, -sx)); L = (b - a).length
            m.add(box((.31, .17, .29), .03), "iron", M @ T(0, L - .10, 0)); m.add(box((.25, .11, .23), .03, (.8, .8)), "gold", M @ T(0, L + .03, 0))
            m.add(box((.31, .15, .28), .03), "iron", M @ T(0, .06, 0))
            m.add(dome(.036, 6, 2), "gold", M @ T(0, L - .10, .145) @ R("X", 90)); m.add(dome(.036, 6, 2), "gold", M @ T(0, .06, .14) @ R("X", 90))
    for s in (1, -1):
        e = [pt(s * 90 + q * 27, 1.86, .10) for q in (-1, 1)]
        for p in e:
            o = V(p.x, .25, p.z).normalized()
            m.add(ring(.065, .125, .06, 14, .012), "gold", frame(p, p + o) @ T(0, .01, 0)); m.add(cyl(.07, .05, 8), "iron", frame(p, p + o) @ T(0, -.03, 0), tint=.6)
        mid = pt(s * 90, 1.42, .17)
        q = [e[0].lerp(e[1], i / 12) for i in range(13)]
        path = [V(p.x + (mid.x - p.x) * math.sin(math.pi * i / 12), p.y - .44 * math.sin(math.pi * i / 12) ** .8, p.z) for i, p in enumerate(q)]
        path = [p + V(s * .06, 0, 0) for p in path]
        m.chain(path, L=.235, W=.155, r=.036, seg=8, n=5, tint=1.35)
    for f, z in ((0, 1), (180, -1)):
        p = pt(f, 1.72, .06); o = V(0, .5, z).normalized()
        F = frame(p, p + o)
        m.add(box((.46, .12, .46), .04), "iron", F, tint=1.05); m.stud(p + o * .055, o, .26, .10)
        p = pt(f, 2.05, .10); m.box((.24, .20, .12), p, "gold", .03, rot=R("X", -40 * z))
    # chan
    for n, z in (("Front", .95), ("Back", -.93)):
        for s, S_ in ((1, "Left"), (-1, "Right")):
            x = s * 1.12
            m.bone = None; m.blend = (f"{S_}{n}Leg", f"{S_}{n}Foot", (x, .38, z), (0, -1, 0), .25)
            m.add(loft([((x - s * q, y, z), (r, 0, 0), (0, 0, r * 1.03), 3) for y, r, q in ((0, .37, 0), (.06, .385, 0), (.30, .345, .0), (.34, .36, 0), (.55, .345, .03), (.60, .365, .04), (.95, .34, .12), (1.12, .26, .16))], 10, 24), "stone", tint=.86)
            m.blend = None; m.bone = f"{S_}{n}Leg"
            M = T(x - s * .02, .72, z) @ R("Z", 7 * s)     # giap vai: vanh ngoai cao hon vanh trong
            m.add(lathe([(0, .42), (.27, .38), (.38, .27), (.46, .0), (.485, -.10), (.44, -.12)][::-1], 8, 20, .5, [.6, 1, .8, .85, .8]), "iron", M, tint=1.35)
            m.add(lathe([(.44, -.15), (.515, -.15), (.505, -.03), (.44, -.03)], 8, 20, .5), "gold", M)
            for d in (90 * s, 0 if z > 0 else 180):
                t = math.radians(d); q = M @ V(.462 * math.sin(t), .06, .462 * math.cos(t)); o = M.to_3x3() @ V(math.sin(t), .35, math.cos(t))
                m.stud(q, o, .15, .06)
            m.bone = f"{S_}{n}Foot"
            for i in range(4):
                a = math.radians((i - 1.5) * 27)
                m.box((.205, .26, .23), (x + .345 * math.sin(a), .13, z + .345 * math.cos(a)), "gold", .05, rot=R("Y", math.degrees(a)), taper=(.86, .62))
    # duoi
    m.bone = "Tail"
    m.add(tube([(0, .98, -1.25), (0, .93, -1.48), (0, .80, -1.80)], [(.30, .22), (.21, .17), (.008, .008)], 6, 15), "stone", tint=.95)
    # co + dau
    m.blend = ("Neck", "Head", (0, 1.12, 1.55), (0, 0, 1), .3); m.bone = None
    m.add(zloft([(1.0, 1.10, .62, .50), (1.35, 1.12, .56, .47), (1.72, 1.10, .50, .42)], 12, 22, 2.6), "stone", tint=.8)
    m.blend = None; m.bone = "Head"
    m.push(T(0, 1.14, 1.60) @ S(1.24, 1.12, 1.02) @ T(0, -1.05, -1.62))
    # khoi dau don gian, net mat lay tu anh truoc (free)
    m.add(zloft([(1.50, 1.10, .52, .44), (1.72, 1.12, .60, .48), (1.98, 1.10, .57, .45), (2.20, 1.03, .46, .36), (2.38, .98, .32, .27), (2.46, .97, .23, .19)], 12, 30, 2.7), "stone", tint=.98, free=True)
    m.box((.50, .12, .52), (0, 1.55, 1.80), "stone", .045, rot=R("X", 14), tint=1.08)
    for s in (1, -1):
        m.add(extrude([(.04, -.04), (.52, .17), (.58, .30), (.44, .36), (.04, .12)], .24, .05), "stone", T(0, 1.26, 2.10) @ R("X", -24) @ R("Y", 30 * s) @ S(s, 1, 1), tint=1.15, free=True)
        m.ball((s * .335, 1.215, 2.155), (.11, .075, .06), "ember_glow", 10, 6, rot=R("Y", 34 * s) @ R("Z", 22 * s), tint=(1, .95, .8))
    m.add(tube([(0, 1.17, 2.30), (0, 1.36, 2.38), (0, 1.58, 2.36), (0, 1.80, 2.26)], [(.155, .165), (.13, .135), (.08, .085), (.006, .006)], 6, 16, p=2.2), "gold", tint=(1, .96, .86))
    m.bone = "Jaw"
    m.add(zloft([(1.66, .80, .44, .18), (1.95, .77, .43, .18), (2.20, .76, .34, .15), (2.38, .775, .22, .11)], 12, 30, 2.8), "stone", tint=.9, free=True)
    m.pop()
    m.bone = None
    return m


ASSETS = {"siege_beast": ("enemies", siege_beast), "fortress_beast": ("bosses", fortress_beast)}
