"""Vu khi roi va dao cu theo cac bo ve mot goc (concept v0.3). Khong co sheet sau goc nen dung atlas chung nhu chain_link.
Vu khi: diem cam o goc toa do, dau vu khi huong +Y. Dao cu: dung sat san."""
import math
import random
from core import *
from environment import lantern


def _m(name, **k):
    m = Model(name, **{**dict(tile_m=.8, ao_dist=.35), **k}); m.part("Body"); return m


def _grip(m, y0, y1, r, mat="leather", wraps=5):
    m.cyl((0, y0, 0), (0, y1, 0), r, mat, n=8)
    for i in range(wraps):
        y = y0 + (y1 - y0) * (i + .5) / wraps
        m.add(ring(r * .9, r * 1.18, (y1 - y0) / wraps * .55, 8, .004), mat, T(0, y - .02, 0) @ R("Z", 9), tint=1.25)


def _collar(m, y, r, h=.06, mat="gold"):
    m.add(ring(r * .6, r, h, 10, .01), mat, T(0, y - h / 2, 0))


def captain_mace():
    m = _m("captain_mace")
    _grip(m, -.42, .38, .042, "red")
    for y, r in ((-.45, .07), (.42, .075), (.52, .085)):
        _collar(m, y, r, .07)
    m.add(torus(.055, .018, 12, 6), "gold", T(0, -.54, 0) @ R("X", 90))
    m.cyl((0, .4, 0), (0, 1.0, 0), .075, "iron", n=8)
    for i in range(6):
        m.push(T(0, .80, 0) @ R("Y", 60 * i))
        m.add(extrude([(.05, -.20), (.17, -.17), (.25, .06), (.20, .20), (.05, .22)], .10, .02), "iron", tint=1.1)
        m.add(extrude([(.16, -.17), (.19, -.17), (.27, .06), (.215, .205), (.18, .205), (.235, .06)], .115, .008), "gold")
        m.pop()
    m.add(lathe([(.10, 0), (.10, .03), (.05, .07), (0, .16)], 8, 20), "gold", T(0, 1.0, 0))
    return m


def warden_shears():
    m = _m("warden_shears")
    for s in (1, -1):
        m.push(T(s * .10, 0, 0) @ R("Z", -4 * s))
        m.cyl((0, -.55, 0), (0, .02, 0), .042, "leather", n=8); m.cyl((0, .02, 0), (0, .48, 0), .038, "gold", n=8)
        for y in (-.56, .04, .46):
            m.add(ring(.03, .058, .07, 10, .01), "gold", T(0, y, 0))
        m.add(torus(.055, .017, 12, 6), "gold", T(0, -.66, 0) @ R("X", 90))
        m.pop()
        m.beam((s * .07, .48, 0), (s * .055, .66, 0), .08, .07, "iron", .012)
        m.push(S(s, 1, 1))
        m.add(extrude([(.012, .66), (.10, .62), (.235, .80), (.24, .98), (.15, 1.17), (.08, 1.22), (.095, 1.02), (.07, .84), (.015, .76)], .085, .02), "iron", tint=1.15)
        m.pop()
        m.rivet((s * .10, .60, .045), r=.032)
    for z in (1, -1):
        m.add(extrude([(-.13, .56), (.13, .56), (.13, .63), (.05, .72), (-.05, .72), (-.13, .63)], .03, .008), "gold", T(0, 0, z * .055)); m.rivet((0, .68, z * .07), (0, 0, z), .045)
    return m


def overseer_shovel():
    m = _m("overseer_shovel")
    _grip(m, -.62, .34, .038, "leather", 7)
    for y in (-.62, 0, .36):
        _collar(m, y, .06, .06)
    m.add(torus(.065, .02, 12, 6), "gold", T(0, -.74, 0) @ R("X", 90))
    m.box((.40, .13, .13), (0, .47, 0), "iron", .025, tint=1.1)
    for s in (1, -1):
        m.box((.06, .17, .17), (s * .19, .47, 0), "iron", .02, tint=1.25)
    m.box((.09, .24, .17), (0, .50, 0), "gold", .02)
    m.add(sheet(lambda u, v: ((u - .5) * (.40 if v < .85 else .36), .60 + .40 * v, .045 * (2 * u - 1) ** 2 - .02), 6, 5, .03, 40), "iron", tint=1.2)
    return m


def lantern_post():
    m = _m("lantern_post")
    m.box((.46, .22, .46), (0, .11, 0), "stone", .04, taper=(.8, .8)); m.box((.32, .16, .32), (0, .28, 0), "stone", .03, taper=(.8, .8))
    for s in (1, -1):
        m.stud((0, .12, s * .215), (0, .2, s), .16, .04); m.stud((s * .215, .12, 0), (s, .2, 0), .16, .04, hint=(0, 0, 1))
    m.beam((0, .3, 0), (0, 1.95, 0), .13, .13, "iron", .02)
    for y in (.45, 1.15, 1.82):
        m.box((.17, .08, .17), (0, y, 0), "gold", .015)
    m.beam((0, 1.88, 0), (.52, 1.88, 0), .09, .09, "iron", .015, hint=(0, 0, 1)); m.beam((.02, 1.55, 0), (.30, 1.86, 0), .06, .06, "iron", .01, hint=(0, 0, 1))
    m.chain([(.46, 1.86, 0), (.46, 1.70, 0)], L=.11, W=.075, r=.016, seg=6, n=4)
    lantern(m, (.46, 1.68, 0), .15, .42)
    return m


def barrel():
    m = _m("barrel")
    m.add(lathe([(0, .02), (.26, .02), (.26, 0), (.29, 0), (.36, .24), (.375, .45), (.36, .66), (.29, .9), (.26, .9), (.26, .86), (0, .86)], 14, 24, .5), "wood", tint=.78)
    for y, r in ((.10, .335), (.30, .382), (.60, .382), (.80, .335)):
        m.add(ring(r * .9, r, .07, 14, .008), "iron", T(0, y - .035, 0), tint=1.1)
        for i in range(4):
            a = math.pi / 2 * i + .4; m.rivet((r * math.sin(a), y, r * math.cos(a)), (math.sin(a), 0, math.cos(a)), .022, n=6)
    return m


def crate():
    m = _m("crate")
    w = .78
    m.box((w - .08, w - .08, w - .08), (0, w / 2, 0), "wood", .01, tint=.8)
    for a in (0, 90, 180, 270):
        m.push(T(0, w / 2, 0) @ R("Y", a))
        for i in (-1, 0, 1):
            m.box((.20, w - .16, .04), (i * .205, 0, w / 2 - .04), "wood", .01, tint=.95 + .05 * i)
        m.beam((-.26, -.26, w / 2 - .015), (.26, .26, w / 2 - .015), .10, .04, "wood", .01, tint=1.15)
        for s in (1, -1):
            m.box((w, .10, .05), (0, s * (w / 2 - .05), w / 2 - .02), "iron", .012)
        m.box((.10, w, .05), (w / 2 - .05, 0, w / 2 - .02), "iron", .012); m.box((.10, w, .05), (-w / 2 + .05, 0, w / 2 - .02), "iron", .012)
        for x in (1, -1):
            for y in (1, -1):
                m.rivet((x * (w / 2 - .05), y * (w / 2 - .05), w / 2 + .004), r=.032)
        m.pop()
    return m


def pine():
    m = _m("pine", ao_dist=.6)
    r = random.Random(4)
    m.add(tube([(0, 0, 0), (.02, .5, 0), (0, 1.0, .01), (0, 2.3, 0)], [.17, .12, .09, .03], 7, 40), "wood", tint=.75)
    for y, R0, h in ((.62, .80, .75), (1.05, .66, .72), (1.45, .50, .66), (1.82, .34, .60), (2.14, .20, .50)):
        n = 9
        v, f, sh = [(0, y + h, 0)], [], []
        for i in range(2 * n):
            a = math.pi * i / n + y * 2; k = R0 * ((1.0 if i % 2 == 0 else .70) + r.uniform(-.05, .05))
            v.append((k * math.sin(a), y - (.10 if i % 2 == 0 else .0), k * math.cos(a)))
        v.append((0, y + .14, 0))
        for i in range(2 * n):
            j = (i + 1) % (2 * n); f += [[0, 1 + i, 1 + j], [2 * n + 1, 1 + j, 1 + i]]; sh += [1.0 if i % 2 else .85, .5]
        m.add(Prim(v, f, sh, sm=10), "teal", tint=(.95, .72, .42))
    for i in range(5):
        a = i * 1.3; m.box((.32, .2, .28), (.22 * math.sin(a), .07, .22 * math.cos(a)), "stone", .05, rot=R("Y", 40 * i), taper=(.7, .7))
    return m


def rock_spire():
    m = _m("rock_spire", ao_dist=.6)
    r = random.Random(9)
    for x, z, w, h, t in ((0, 0, .75, 3.2, 6), (.42, .16, .55, 2.0, -9), (-.42, .10, .55, 1.7, 9), (.1, .45, .50, 1.1, 4), (-.25, -.35, .6, 2.4, -4)):
        m.box((w, h, w * .9), (x, h / 2 - .04, z), "stone", .10, rot=R("Z", t) @ R("Y", r.uniform(0, 60)), taper=(.35, .35), tint=r.uniform(.9, 1.15))
        m.add(dome(1, 7, 2, 20), "teal", T(x - math.sin(math.radians(t)) * h * .38, h * .86, z) @ S(w * .22, .09, w * .22), tint=(1.1, .75, .3))
    for i in range(6):
        a = i * 1.05; m.box((.34, .28, .30), (.72 * math.sin(a), .1, .62 * math.cos(a)), "stone", .06, rot=R("Y", 33 * i), taper=(.7, .7))
    return m


def pulley_pylon():
    m = _m("pulley_pylon", ao_dist=.6)
    m.box((1.15, .30, 1.15), (0, .15, 0), "stone", .05, taper=(.92, .92))
    for i, (w, h) in enumerate(((.92, .55), (.82, .55), (.72, .55), (.64, .55))):
        m.box((w, h, w), (0, .30 + .55 * i + h / 2, 0), "stone", .05, taper=(.93, .93), tint=1 - .06 * (i % 2), rot=R("Y", 0))
    for s in (1, -1):
        for q in (1, -1):
            m.box((.26, .55, .26), (s * .46, .40, q * .46), "stone", .05, taper=(.65, .65)); m.rivet((s * .52, .42, q * .585), (0, .2, q), .035)
    m.box((.78, .16, .78), (0, 1.85, 0), "gold", .025)
    for s in (1, -1):
        m.beam((s * .27, 2.35, 0), (s * .27, 3.15, 0), .14, .34, "iron", .03); m.rivet((s * .34, 3.0, 0), (s, 0, 0), .07)
    m.wheel((0, 3.05, 0), r=.46, w=.30, n=18, spokes=5)
    return m


def crane():
    m = _m("crane", ao_dist=.5)
    m.box((.9, .2, .8), (0, .1, 0), "stone", .04, taper=(.95, .95))
    m.beam((-.15, .2, 0), (-.15, 2.4, 0), .22, .22, "wood", .025); m.beam((-.15, 2.2, 0), (1.25, 2.55, 0), .18, .20, "wood", .02, hint=(0, 0, 1))
    m.beam((-.12, 1.45, 0), (.62, 2.32, 0), .13, .14, "wood", .02, hint=(0, 0, 1)); m.beam((-.52, .2, 0), (-.18, 1.1, 0), .14, .16, "wood", .02, hint=(0, 0, 1))
    for y in (.55, 1.4, 2.25):
        m.box((.28, .16, .28), (-.15, y, 0), "iron", .025); m.rivet((-.15, y, .145)); m.rivet((-.15, y, -.145), (0, 0, -1))
    m.cyl((.05, .85, -.22), (.05, .85, .22), .15, "linen", n=10, tint=.7); m.cyl((.05, .85, -.34), (.05, .85, .34), .05, "iron", n=8)
    m.wheel((1.15, 2.36, 0), axis=(0, 0, 1), r=.17, w=.12, n=12, spokes=4)
    m.cyl((1.3, 2.3, 0), (1.3, 1.6, 0), .022, "linen", n=6, tint=.7)
    m.add(tube([(1.3, 1.6, 0), (1.3, 1.46, 0), (1.38, 1.36, 0), (1.32, 1.26, 0), (1.22, 1.30, 0)], [.05, .05, .05, .04, .02], 7), "iron", tint=1.2)
    return m


def furnace():
    m = _m("furnace", ao_dist=.6)
    m.box((2.0, .25, 1.8), (0, .125, 0), "stone", .05, taper=(.96, .96))
    m.add(lathe([(0, .25), (.88, .25), (.90, .8), (.80, 1.35), (.55, 1.75), (.36, 1.9), (0, 1.9)], 12, 25, .5), "red", tint=(.62, .60, .52))
    for y, r in ((.35, .93), (1.0, .90)):
        m.add(ring(r * .92, r * 1.02, .10, 12, .012), "iron", T(0, y, 0), tint=1.1)
    m.add(lathe([(.40, 1.86), (.44, 1.86), (.34, 2.3), (.44, 2.32), (.44, 2.44), (.30, 2.44), (.28, 2.2)], 12, 25, .5), "iron", tint=1.1)
    m.box((.86, .78, .30), (0, .62, .78), "stone", .05, taper=(.9, .9)); m.box((.58, .50, .05), (0, .58, .93), "ember_glow", .02, tint=(1, .75, .4))
    for i in range(5):
        m.beam(((i - 2) * .115, .32, .965), ((i - 2) * .115, .84, .965), .03, .03, "iron", .005)
    arc = [(.33 * math.sin(math.radians(t)), .80 + .20 * math.cos(math.radians(t)), .96) for t in range(-90, 91, 30)]
    m.add(tube(arc, .05, 6, 40, 3), "iron", tint=1.2)
    for s in (1, -1):
        m.stud((s * .78, .13, .87), (0, .1, 1), .22, .06)
    m.box((.26, .14, .05), (0, 1.22, .87), "iron", .015, rot=R("X", -14))
    for i in (-1, 0, 1):
        m.box((.04, .08, .03), (i * .065, 1.22, .895), "teal_glow", .004, rot=R("X", -14))
    return m


def big_gear():
    m = _m("big_gear", ao_dist=.5)
    m.box((1.7, .22, .8), (0, .11, 0), "stone", .05, taper=(.95, .9))
    for s in (1, -1):
        for z in (1, -1):
            m.box((.44, .70, .20), (s * .52, .50, z * .27), "stone", .05, taper=(.7, .8)); m.stud((s * .56, .42, z * .375), (0, .1, z), .18, .05)
    m.part("Gear", (0, 1.15, 0))
    m.gear((0, 1.15, 0), (0, 0, 1), .92, .24, 12)
    for i in range(6):
        a = math.radians(60 * i); m.beam((.30 * math.sin(a), 1.15 + .30 * math.cos(a), .14), (.68 * math.sin(a), 1.15 + .68 * math.cos(a), .14), .12, .06, "iron", .015, hint=(0, 0, 1))
        m.rivet((.76 * math.sin(a + .5), 1.15 + .76 * math.cos(a + .5), .125), r=.05, mat="iron")
    return m


def chimney():
    m = _m("chimney", ao_dist=.5)
    m.box((1.3, .28, 1.3), (0, .14, 0), "stone", .05, taper=(.93, .93))
    m.add(lathe([(0, .28), (.56, .28), (.50, .7), (.44, 1.2), (.34, 2.0), (.30, 2.9), (0, 2.9)], 12, 25, .5), "stone")
    for y, r in ((.62, .56), (1.25, .49), (2.02, .40), (2.78, .37)):
        m.add(ring(r * .8, r, .13, 12, .012), "iron", T(0, y, 0), tint=1.1)
        for i in range(6):
            a = math.pi / 3 * i; m.rivet((r * math.sin(a), y + .065, r * math.cos(a)), (math.sin(a), 0, math.cos(a)), .03, n=6)
    for i in range(6):
        a = math.pi / 3 * (i + .5); m.push(T(0, 2.42, 0) @ R("Y", math.degrees(a))); m.box((.09, .30, .05), (0, 0, .315), "ember_glow", .01, tint=(1, .75, .4)); m.pop()
    m.add(ring(.28, .44, .16, 12, .015), "iron", T(0, 2.9, 0), tint=1.2)
    return m


def coal_cart():
    m = _m("coal_cart", ao_dist=.4)
    m.box((1.15, .46, .74), (0, .62, 0), "wood", .02, taper=(1.12, 1.12))
    for y in (.44, .82):
        m.box((1.22 if y < .5 else 1.36, .08, .80 if y < .5 else .90), (0, y, 0), "iron", .015)
    m.box((1.12, .06, .72), (0, .87, 0), "dark", .02, tint=.6)
    r = random.Random(3)
    for i in range(16):
        k = r.uniform(.16, .25); m.box((k, k, k), (r.uniform(-.46, .46), .92 + r.uniform(0, .12), r.uniform(-.24, .24)), "dark", k * .2, rot=R("Y", r.uniform(0, 90)) @ R("X", r.uniform(0, 60)), tint=.8)
    for x in (.36, -.36):
        for z in (.42, -.42):
            m.wheel((x, .22, z), axis=(0, 0, 1), r=.22, w=.10, n=14, spokes=4)
    return m


def war_gate():
    """Cong cong thanh cua dich: vom rong hai lan, go + sat, co do, chau lua."""
    m = _m("war_gate", ao_dist=.7, tile_m=1.2)
    for s in (1, -1):
        x = s * 2.75
        for z in (.45, -.45):
            m.beam((x, .4, z), (x, 3.0, z * .75), .30, .30, "wood", .03, tint=.8)
        for y in (.65, 1.75, 2.85):
            m.box((.58, .20, 1.24 - .10 * y), (x, y, 0), "iron", .03)
            for z in (1, -1):
                m.rivet((x, y, z * (.62 - .05 * y)), (0, 0, z), .055, tint=.85)
        m.box((.50, 2.3, .60), (x, 1.75, 0), "iron", .04, tint=.8)
        for y in (1.15, 1.75, 2.35):
            m.add(lathe([(.17, 0), (.13, .06), (0, .42)], 6, 10), "iron", T(x + s * .25, y, 0) @ R("Z", -90 * s), tint=1.25)
        for z in (.62, -.62):
            m.wheel((x, .45, z), axis=(0, 0, 1), r=.45, w=.26, n=16, spokes=6)
            m.add(lathe([(.12, 0), (0, .22)], 6, 10), "iron", T(x, .45, z + (.13 if z > 0 else -.13)) @ R("X", 90 if z > 0 else -90), tint=1.2)
        m.add(lathe([(0, 0), (.20, 0), (.34, .28), (.40, .30), (.38, .36), (.28, .34), (0, .30)], 10, 20), "iron", T(x, 3.08, 0), tint=1.15)
        for i in range(5):
            a = i * 1.257; k = .10 if i else 0
            m.add(lathe([(0, 0), (.12, .10), (.09, .28), (0, .62)], 6, 30), "ember_glow", T(x + k * math.sin(a), 3.36, k * math.cos(a)) @ S(1, 1.0 if i == 0 else .68, 1), tint=(1, .7, .35))
        rag = [0, .12, -.06, .10, 0]
        m.add(sheet(lambda u, v, x=x: (x + (u - .5) * .62, 2.62 - 1.35 * v + (rag[int(round(u * 4))] if v > .95 else 0), .56 + .04 * math.sin(u * 9)), 4, 4, .02, 45), "red")
    pts = [(2.62 * math.cos(math.radians(a)), 2.75 + 1.05 * math.sin(math.radians(a))) for a in range(0, 181, 18)]
    for a, b in zip(pts[:-1], pts[1:]):
        m.beam((a[0], a[1], 0), (b[0], b[1], 0), .36, .62, "wood", .03, hint=(0, 0, 1) if False else (0, 1, 0), tint=.85)
    for i, p in enumerate(pts[1:-1]):
        a = math.radians(18 * (i + 1)); d = V(math.cos(a) * .55, math.sin(a), 0)
        m.box((.20, .50, .72), (p[0], p[1], 0), "iron", .03, rot=R("Z", 18 * (i + 1) - 90))
        k = .75 if i == 4 else .45
        m.add(lathe([(.17, 0), (.13, .08), (0, k)], 6, 10), "iron", frame((p[0], p[1] + .15, 0), V(p[0], p[1] + .15, 0) + d), tint=1.3)
    return m


ASSETS = {f.__name__: ("props", f) for f in (captain_mace, warden_shears, overseer_shovel, lantern_post, barrel, crate, pine, rock_spire, pulley_pylon, crane, furnace, big_gear, chimney, coal_cart, war_gate)}
