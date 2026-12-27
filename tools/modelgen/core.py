"""Loi dung model Iron Balance trong Blender (bpy).

Quy uoc toa do khi viet model: X = phai man hinh khi nhin mat truoc, Y = len, Z = ra truoc.
Luc tao mesh moi doi sang truc Blender (Z len, mat truoc = -Y); GLB ra lai Y len, mat truoc = +Z.
1 don vi = 1 m.
"""
import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import tessellate_polygon

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
TEX = os.path.join(ROOT, "assets", "textures")
TILES = ["stone", "stone_light", "iron", "wood", "gold", "teal_glow", "ember_glow", "red",
         "rust", "leather", "skin", "hair", "teal", "linen", "dark", "ivory"]
PAD = 0.045
FLAT, EDGE = 0.70, 1.0          # do sang mat phang / canh vat
TO_BL = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def V(*a):
    return Vector(a[0]) if len(a) == 1 else Vector(a)


def T(*p):
    return Matrix.Translation(V(*p))


def R(axis, deg):
    return Matrix.Rotation(math.radians(deg), 4, axis)


def S(x, y=None, z=None):
    y = x if y is None else y
    z = x if z is None else z
    return Matrix.Diagonal((x, y, z, 1))


def frame(a, b, hint=(1, 0, 0)):
    """Ma tran dua truc Y cuc bo theo huong a->b, goc tai a, truc X gan `hint` nhat."""
    a, b = V(a), V(b)
    y = (b - a).normalized()
    h = V(hint)
    x = h - y * h.dot(y)
    if x.length < 1e-4:
        h = V(0, 0, 1)
        x = h - y * h.dot(y)
    x.normalize()
    z = x.cross(y)
    m = Matrix.Identity(4)
    for i in range(3):
        m[i][0], m[i][1], m[i][2], m[i][3] = x[i], y[i], z[i], a[i]
    return m


class Prim:
    def __init__(s, v, f, shade=None, uv=None, sm=25, convex=False):
        s.v = [V(p) for p in v]
        s.f = [list(q) for q in f]
        s.shade = shade or [FLAT] * len(s.f)
        s.uv = uv                 # uv theo met cho tung goc, None = chieu phang tung mat
        s.sm = math.radians(sm)
        if convex:
            c = sum(s.v, Vector()) / len(s.v)
            for i, q in enumerate(s.f):
                if s.normal(i).dot(sum((s.v[k] for k in q), Vector()) / len(q) - c) < 0:
                    s.f[i] = q[::-1]
                    if s.uv:
                        s.uv[i] = s.uv[i][::-1]

    def normal(s, i):
        q = s.f[i]
        n = Vector()
        for k in range(len(q)):
            n += s.v[q[k - 1]].cross(s.v[q[k]])
        return n.normalized() if n.length > 1e-12 else Vector((0, 1, 0))


# ---------------------------------------------------------------- khoi co ban
def box(size, c=0.02, taper=(1, 1), seg=None):
    """Hop vat canh; taper = ti le x,z o dinh (truc Y). seg: chia doc canh dai de AO muot."""
    ax = max(range(3), key=lambda i: size[i])
    ia, ib = [(1, 2), (2, 0), (0, 1)][ax]
    ha, hb, ht = size[ia] / 2, size[ib] / 2, size[ax] / 2
    c = min(c, ha * 0.8, hb * 0.8, ht * 0.8)
    seg = seg or max(1, min(6, round(size[ax] / 0.6)))
    oc = [(ha, -hb + c), (ha, hb - c), (ha - c, hb), (-ha + c, hb), (-ha, hb - c), (-ha, -hb + c), (-ha + c, -hb), (ha - c, -hb)]
    cap = [(ha - c, hb - c), (-ha + c, hb - c), (-ha + c, -hb + c), (ha - c, -hb + c)]
    pts, f, sh = [], [], []

    def put(p, t):
        q = [0, 0, 0]
        q[ia], q[ib], q[ax] = p[0], p[1], t
        pts.append(q)
    for k in range(seg + 1):
        t = -ht + c + (2 * ht - 2 * c) * k / seg
        for p in oc:
            put(p, t)
    for t in (-ht, ht):
        for p in cap:
            put(p, t)
    for k in range(seg):
        for i in range(8):
            j = (i + 1) % 8
            f.append([k * 8 + i, k * 8 + j, k * 8 + 8 + j, k * 8 + 8 + i])
            sh.append(FLAT if i % 2 == 0 else EDGE)
    for e, r0 in ((0, 0), (1, seg * 8)):
        c0 = (seg + 1) * 8 + e * 4
        f.append([c0, c0 + 1, c0 + 2, c0 + 3]); sh.append(FLAT)
        for i in range(4):
            f.append([r0 + 2 * i, r0 + 2 * i + 1, c0 + i, c0 + (i + 3) % 4]); sh.append(EDGE)
            f.append([r0 + 2 * i + 1, r0 + (2 * i + 2) % 8, c0 + i]); sh.append(EDGE)
    if taper != (1, 1):
        for p in pts:
            t = p[1] / size[1] + 0.5
            p[0] *= 1 + (taper[0] - 1) * t
            p[2] *= 1 + (taper[1] - 1) * t
    return Prim(pts, f, sh, convex=True)


def inset(poly, d):
    n, out = len(poly), []
    for i in range(n):
        a, b, c = Vector(poly[i - 1]), Vector(poly[i]), Vector(poly[(i + 1) % n])
        e1, e2 = (b - a).normalized(), (c - b).normalized()
        n1, n2 = Vector((-e1.y, e1.x)), Vector((-e2.y, e2.x))
        m = n1 + n2
        if m.length < 1e-5:
            m = n1.copy()
        m.normalize()
        out.append(b + m * (d / max(0.35, m.dot(n1))))
    return out


def extrude(poly, depth, c=0.012, sm=25, side=FLAT):
    """Da giac XY (bat ky chieu) keo theo Z, vat ca hai mep."""
    poly = [Vector(p) for p in poly]
    if sum(poly[i - 1].x * poly[i].y - poly[i].x * poly[i - 1].y for i in range(len(poly))) < 0:
        poly.reverse()
    n, h = len(poly), depth / 2
    ins = inset(poly, c)
    v = [(p.x, p.y, h) for p in ins] + [(p.x, p.y, h - c) for p in poly] + \
        [(p.x, p.y, -h + c) for p in poly] + [(p.x, p.y, -h) for p in ins]
    f, sh = [], []
    for tri in tessellate_polygon([[Vector((p.x, p.y, 0)) for p in ins]]):
        a, b, d = tri
        if (ins[b] - ins[a]).cross(ins[d] - ins[a]) < 0:
            a, b = b, a
        f.append([a, b, d]); sh.append(FLAT)
        f.append([3 * n + b, 3 * n + a, 3 * n + d]); sh.append(FLAT)
    for i in range(n):
        j = (i + 1) % n
        for r, s in ((0, EDGE), (1, side), (2, EDGE)):
            f.append([r * n + n + i, r * n + n + j, r * n + j, r * n + i]); sh.append(s)
    return Prim(v, f, sh, sm=sm)


def lathe(prof, n=12, sm=35, phase=0.0, shade=None):
    """Tien tron quanh truc Y; prof = [(r, y)] tu duoi len. shade: do sang tung doan."""
    v, rings = [], []
    for r, y in prof:
        if r < 1e-6:
            rings.append([len(v)] * n); v.append((0, y, 0))
        else:
            rings.append(list(range(len(v), len(v) + n)))
            for i in range(n):
                a = 2 * math.pi * (i + phase) / n
                v.append((r * math.sin(a), y, r * math.cos(a)))
    rm = max(r for r, _ in prof)
    f, uv, sh, L = [], [], [], 0
    for k in range(len(prof) - 1):
        (r0, y0), (r1, y1) = prof[k], prof[k + 1]
        L1 = L + math.hypot(r1 - r0, y1 - y0)
        for i in range(n):
            j = (i + 1) % n
            u0, u1 = 2 * math.pi * rm * i / n, 2 * math.pi * rm * (i + 1) / n
            q = [rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]]
            t = [(u0, L), (u1, L), (u1, L1), (u0, L1)]
            if r0 < 1e-6:
                q, t = [q[0], q[2], q[3]], [((u0 + u1) / 2, L), t[2], t[3]]
            elif r1 < 1e-6:
                q, t = q[:3], [t[0], t[1], ((u0 + u1) / 2, L1)]
            f.append(q); uv.append(t); sh.append(shade[k] if shade else 0.88)
        L = L1
    return Prim(v, f, sh, uv, sm)


def cyl(r, h, n=12, c=0.012, r2=None, phase=0.0):
    """Tru vat mep, day tai y=0."""
    r2 = r if r2 is None else r2
    c = min(c, h * 0.4, r * 0.5, r2 * 0.5)
    return lathe([(0, 0), (r - c, 0), (r, c), (r2, h - c), (r2 - c, h), (0, h)], n, 30, phase, [FLAT, EDGE, 0.86, EDGE, FLAT])


def ring(r0, r1, h, n=16, c=0.01):
    """Vanh chu nhat (r0 trong, r1 ngoai), giua tai y=0."""
    p = [(r0, -h / 2), (r1 - c, -h / 2), (r1, -h / 2 + c), (r1, h / 2 - c), (r1 - c, h / 2), (r0, h / 2), (r0, -h / 2)]
    return lathe(p, n, 32, 0, [FLAT, EDGE, 0.88, EDGE, FLAT, 0.6])


def dome(r=1.0, n=12, m=4, a0=0.0, a1=90.0, sm=40):
    """Chom cau tu goc a0 (xich dao) toi a1 (dinh)."""
    p = [(r * math.cos(math.radians(a0 + (a1 - a0) * k / m)), r * math.sin(math.radians(a0 + (a1 - a0) * k / m))) for k in range(m + 1)]
    if a1 >= 89.9:
        p[-1] = (0, r)
    if a0 <= -89.9:
        p[0] = (0, -r)
    return lathe(p, n, sm)


def ball(n=12, m=8):
    return dome(1.0, n, m, -90, 90, 50)


def loft(secs, n=12, sm=40, cap=(True, True), shade=0.88, phase=0.5):
    """secs = [(tam, truc_a*ban_kinh, truc_b*ban_kinh, mu)]; a x b huong nguoc chieu loft (tu xu ly)."""
    v, f, uv, sh = [], [], [], []
    L, prev, per = [0], None, 0
    for c, a, b, p in secs:
        c, a, b = V(c), V(a), V(b)
        for i in range(n):
            t = 2 * math.pi * (i + phase) / n
            ct, st = math.cos(t), math.sin(t)
            v.append(c + a * math.copysign(abs(ct) ** (2 / p), ct) + b * math.copysign(abs(st) ** (2 / p), st))
        if prev is not None:
            L.append(L[-1] + max(1e-4, (c - prev).length))
        prev = c
        per = max(per, math.pi * (a.length + b.length))
    k0 = len(secs)
    d = V(secs[-1][0]) - V(secs[0][0])
    flip = V(secs[k0 // 2][1]).cross(V(secs[k0 // 2][2])).dot(d) < 0
    for k in range(k0 - 1):
        for i in range(n):
            j = (i + 1) % n
            q = [k * n + i, k * n + j, k * n + n + j, k * n + n + i]
            t = [(per * i / n, L[k]), (per * (i + 1) / n, L[k]), (per * (i + 1) / n, L[k + 1]), (per * i / n, L[k + 1])]
            f.append(q[::-1] if flip else q); uv.append(t[::-1] if flip else t)
            sh.append(shade[k] if isinstance(shade, (list, tuple)) else shade)
    for e, k in ((0, 0), (1, k0 - 1)):
        if cap[e]:
            ci = len(v); v.append(V(secs[k][0]))
            for i in range(n):
                q = [k * n + i, k * n + (i + 1) % n, ci]
                if (e == 0) != flip:
                    q = q[::-1]
                f.append(q); uv.append([(per * 0.1, L[k])] * 3); sh.append(0.84)
    return Prim(v, f, sh, uv, sm)


def tube(pts, rad, n=8, sm=45, p=2.0, flat=1.0, hint=(1, 0, 0), cap=(True, True), shade=0.88):
    """Ong/ngon theo duong gap khuc; rad so hoac danh sach; flat = ti le ban kinh truc thu hai."""
    pts = [V(q) for q in pts]
    if not isinstance(rad, (list, tuple)):
        rad = [rad] * len(pts)
    secs, h = [], V(hint)
    for i, c in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        a = h - d * h.dot(d)
        if a.length < 1e-4:
            a = d.orthogonal()
        a.normalize(); h = a
        b = d.cross(a)
        r = rad[i]
        ra, rb = r if isinstance(r, (list, tuple)) else (r, r * flat)
        secs.append((c, a * ra, b * rb, p))
    return loft(secs, n, sm, cap, shade)


def bodyloft(rows, n=14, sm=40, p=2.4, cap=(True, True), shade=0.88):
    """rows = [(y, rx, rz, z0)] cat ngang."""
    return loft([((r[4] if len(r) > 4 else 0, r[0], r[3] if len(r) > 3 else 0), (r[1], 0, 0), (0, 0, r[2]), p) for r in rows], n, sm, cap, shade)


def sheet(fn, nu, nv, th=0.02, sm=40, shade=0.86, edge=0.0):
    """Tam vai/giap day th; fn(u,v) -> diem, u,v trong 0..1. edge = be rong vien sang (m)."""
    US, VS = [i / nu for i in range(nu + 1)], [j / nv for j in range(nv + 1)]
    if edge:
        mid = lambda a, b: max(1e-4, (V(fn(*a)) - V(fn(*b))).length)
        lu = sum(mid((a, .5), (b, .5)) for a, b in zip(US, US[1:])); lv = sum(mid((.5, a), (.5, b)) for a, b in zip(VS, VS[1:]))
        eu, ev = min(edge / lu, .3 / nu), min(edge / lv, .3 / nv)
        US = [0, eu] + US[1:-1] + [1 - eu, 1]; VS = [0, ev] + VS[1:-1] + [1 - ev, 1]
        nu, nv = len(US) - 1, len(VS) - 1
    P = [[V(fn(a, b)) for a in US] for b in VS]
    w = nu + 1
    v, f, uv, sh = [], [], [], []
    top = [p for r in P for p in r]
    nor = []
    for j in range(nv + 1):
        for i in range(nu + 1):
            a = P[j][min(i + 1, nu)] - P[j][max(i - 1, 0)]
            b = P[min(j + 1, nv)][i] - P[max(j - 1, 0)][i]
            nn = a.cross(b)
            nor.append(nn.normalized() if nn.length > 1e-9 else V(0, 0, 1))
    v = [p + q * th / 2 for p, q in zip(top, nor)] + [p - q * th / 2 for p, q in zip(top, nor)]
    o = len(top)
    su, sv = (P[0][-1] - P[0][0]).length + 0.02, (P[-1][0] - P[0][0]).length + 0.02
    for j in range(nv):
        for i in range(nu):
            a, b, c, d = j * w + i, j * w + i + 1, j * w + w + i + 1, j * w + w + i
            t = [(su * i / nu, sv * j / nv), (su * (i + 1) / nu, sv * j / nv), (su * (i + 1) / nu, sv * (j + 1) / nv), (su * i / nu, sv * (j + 1) / nv)]
            f.append([a, b, c, d]); uv.append(t); sh.append(EDGE * 1.12 if edge and (i in (0, nu - 1) or j in (0, nv - 1)) else shade)
            f.append([o + d, o + c, o + b, o + a]); uv.append(t[::-1]); sh.append(shade * 0.85)
    rim = [i for i in range(nu)] + [j * w + nu for j in range(nv)] + [nv * w + i for i in range(nu, 0, -1)] + [j * w for j in range(nv, 0, -1)]
    for k in range(len(rim)):
        a, b = rim[k], rim[(k + 1) % len(rim)]
        f.append([b, a, o + a, o + b]); uv.append([(0, 0), (0.05, 0), (0.05, 0.02), (0, 0.02)]); sh.append(EDGE)
    return Prim(v, f, sh, uv, sm)


def link(L=0.16, W=0.105, r=0.021, seg=10, n=5):
    """Mat xich doc truc Y, mo theo truc X, giua tai goc."""
    hw, hs = W / 2 - r, max(0.0, L / 2 - W / 2)
    path = []
    half = seg // 2
    for e, s in ((1, 1), (-1, -1)):
        for i in range(half):
            a = math.pi * i / (half - 1)
            path.append(V(s * hw * math.cos(a), e * hs + s * hw * math.sin(a), 0))
    m, v, f = len(path), [], []
    for i, c in enumerate(path):
        o = c - V(0, max(-hs, min(hs, c.y)), 0)
        o = o.normalized() if o.length > 1e-6 else V(1, 0, 0)
        for k in range(n):
            a = 2 * math.pi * k / n
            v.append(c + o * (r * math.cos(a)) + V(0, 0, r * math.sin(a)))
    for i in range(m):
        for k in range(n):
            f.append([i * n + k, i * n + (k + 1) % n, ((i + 1) % m) * n + (k + 1) % n, ((i + 1) % m) * n + k][::-1])
    uv = [[(0.0, 0), (0.05, 0), (0.05, 0.05), (0, 0.05)] for _ in f]
    P = Prim(v, f, [0.95] * len(f), uv, 85)
    # dam bao phap tuyen huong ra
    c = sum((P.v[k] for k in P.f[0]), Vector()) / 4
    if P.normal(0).dot(c - (path[0] + path[1]) / 2) < 0:
        P.f = [q[::-1] for q in P.f]
    return P


def torus(R0, r, n=14, k=6):
    v, f, uv = [], [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        for j in range(k):
            b = 2 * math.pi * j / k
            v.append(((R0 + r * math.cos(b)) * math.sin(a), r * math.sin(b), (R0 + r * math.cos(b)) * math.cos(a)))
    for i in range(n):
        for j in range(k):
            f.append([i * k + j, ((i + 1) % n) * k + j, ((i + 1) % n) * k + (j + 1) % k, i * k + (j + 1) % k])
            uv.append([(0.1 * i / n, 0), (0.1 * (i + 1) / n, 0), (0.1 * (i + 1) / n, 0.05), (0.1 * i / n, 0.05)])
    return Prim(v, f, [0.92] * len(f), uv, 60)


def gear_poly(r, teeth=10, depth=0.2):
    p = []
    for i in range(teeth):
        for t, k in ((-0.30, 1 - depth), (-0.19, 1), (0.19, 1), (0.30, 1 - depth)):
            a = 2 * math.pi * (i + t) / teeth
            p.append((r * k * math.sin(a), r * k * math.cos(a)))
    return p


# ---------------------------------------------------------------- model
class Model:
    def __init__(s, name, tile_m=1.2, seed=7, ao_dist=0.7, ao_strength=1.0):
        s.name, s.tile_m = name, tile_m
        s.rng = random.Random(seed)
        s.parts, s.order, s.cur = {}, [], None
        s.xf = [Matrix.Identity(4)]
        s.bones, s.bone, s.blend = {}, None, None
        s.ao_dist, s.ao_strength = ao_dist, ao_strength
        s.scale = 1.0
        s.unbound = []

    # --- cau truc
    def part(s, name, pivot=(0, 0, 0), parent=None):
        if name not in s.parts:
            s.parts[name] = dict(pivot=V(pivot), parent=parent, v=[], w=[], f=[], uv=[], col=[], sm=[], ao=[], mat=[], pid=[], fr=[])
            s.order.append(name)
        s.cur = s.parts[name]

    def tag(s, name):
        """Ghi ten cho manh vua them (forge.py dung de in mat, bo khoi danh dau)."""
        s.tags = getattr(s, "tags", {}); s.tags.setdefault(name, []).append(s.nprim)

    def decal(s, art, side="front", at=(.5, .5), w=.6, turn=0, last=1):
        """In hinh ve net `art` (faces.py) len manh vua them. at / w: tam va be rong theo khung cua manh do khi nhin tu `side`."""
        s.decals = getattr(s, "decals", []); s.decals.append(dict(art=art, side=side, at=at, w=w, turn=turn, on=list(range(s.nprim - last + 1, s.nprim + 1))))

    def push(s, m):
        s.xf.append(s.xf[-1] @ m)

    def pop(s):
        s.xf.pop()

    def add(s, prim, mat, M=None, tint=1.0, bone=None, ao=1.0, free=False):
        if s.bones and not (bone or s.bone or s.blend):   # manh khong gan xuong se dung yen khi nhan vat cu dong
            import traceback
            s.unbound.append(next(f"{f.name}:{f.lineno}" for f in reversed(traceback.extract_stack()) if not f.filename.endswith("core.py")))
        M = s.xf[-1] @ (M or Matrix.Identity(4))
        flip = M.determinant() < 0
        P, o = s.cur, len(s.cur["v"])
        P["v"] += [M @ p for p in prim.v]
        P["w"] += [s._weights(M @ p, bone) for p in prim.v]
        s.nprim = getattr(s, "nprim", -1) + 1              # so thu tu manh: paint.py nan tung manh cung nguyen khoi
        P["pid"] += [s.nprim] * len(prim.v); P["fr"] += [free] * len(prim.v)      # free = khong loc mau theo vat lieu khi son
        t = TILES.index(mat)
        tint = (tint,) * 3 if isinstance(tint, (int, float)) else tint
        tm = s.tile_m
        if prim.uv:
            us = [q[0] for f in prim.uv for q in f]; vs = [q[1] for f in prim.uv for q in f]
            k = M.to_scale().length / math.sqrt(3)
            fit = s._fit(t, min(us), min(vs), max(us) - min(us), max(vs) - min(vs), k / tm, mat)
        if not prim.uv:
            groups = {}
            ex = [max(p[k] for p in prim.v) - min(p[k] for p in prim.v) for k in range(3)]
            info = []
            for i, q in enumerate(prim.f):
                n = prim.normal(i)
                ax = max(range(3), key=lambda k: abs(n[k]))
                ia, ib = [(1, 2), (2, 0), (0, 1)][ax]
                if ex[ib] > ex[ia]:
                    ia, ib = ib, ia
                pts = [(prim.v[k][ia], prim.v[k][ib]) for k in q]
                key = (round(n.x, 1), round(n.y, 1), round(n.z, 1))
                info.append((key, pts)); groups.setdefault(key, []).extend(pts)
            fits = {}
            for key, g in groups.items():
                u0, v0 = min(p[0] for p in g), min(p[1] for p in g)
                fits[key] = s._fit(t, u0, v0, max(p[0] for p in g) - u0, max(p[1] for p in g) - v0, 1 / tm, mat)
        hard = mat in ("stone", "stone_light", "iron")
        for i, q in enumerate(prim.f):
            uv = [fit(*c) for c in prim.uv[i]] if prim.uv else [fits[info[i][0]](*p) for p in info[i][1]]
            idx = [o + k for k in q]
            if flip:
                idx.reverse(); uv.reverse()
            P["f"].append(idx); P["uv"].append(uv); P["sm"].append(prim.sm); P["ao"].append(0.0 if mat.endswith("_glow") else ao); P["mat"].append(t)
            sh = prim.shade[i]
            if mat.endswith("_glow"):
                P["col"].append(tint)
            else:                                 # canh da/sat sang va am hon, go/vai tuong phan nhe hon
                sh = sh ** 1.3 if hard else 0.5 * sh + 0.5 * min(1, sh + 0.08)
                P["col"].append(tuple(sh * c for c in tint))

    def _fit(s, t, u0, v0, su, sv, k, mat):
        a, b = min(k, 1 / max(su, 1e-6)), min(k, 1 / max(sv, 1e-6))
        ou, ov = s.rng.random() * (1 - su * a), s.rng.random() * (1 - sv * b)
        cx, cy = t % 4, t // 4

        def f(u, v):
            x, y = ou + (u - u0) * a, ov + (v - v0) * b
            return ((cx + PAD + x * (1 - 2 * PAD)) / 4, 1 - (cy + PAD + y * (1 - 2 * PAD)) / 4)
        return f

    def _weights(s, p, bone):
        if s.blend and bone is None:
            a, b, j, d, w = s.blend
            t = min(1, max(0, (p - V(j)).dot(V(d).normalized()) / w * 0.5 + 0.5))
            t = t * t * (3 - 2 * t)
            return {a: 1 - t, b: t} if 0 < t < 1 else {(b if t >= 1 else a): 1.0}
        b = bone or s.bone
        return {b: 1.0} if b else {}

    # --- khoi hay dung
    def box(s, size, pos, mat, c=0.02, rot=None, taper=(1, 1), **k):
        s.add(box(size, c, taper), mat, T(*pos) @ (rot or Matrix.Identity(4)), **k)

    def beam(s, a, b, w, d, mat="wood", c=0.018, hint=(1, 0, 0), taper=(1, 1), **k):
        L = (V(b) - V(a)).length
        s.add(box((w, L, d), c, taper), mat, frame(a, b, hint) @ T(0, L / 2, 0), **k)

    def collar(s, a, b, t, w, d, h, mat="iron", rivets=True, hint=(1, 0, 0), c=0.018, faces=(1, -1)):
        """Dai sat om thanh go a->b tai ti le t."""
        a, b = V(a), V(b)
        M = frame(a, b, hint) @ T(0, (b - a).length * t, 0)
        s.add(box((w, h, d), c), mat, M)
        if rivets:
            for f in faces:
                s.add(dome(0.034, 8, 2), "gold", M @ T(0, 0, f * d / 2 - f * 0.004) @ R("X", 90 * f))
            for f in (1, -1):
                s.add(dome(0.03, 6, 2), "gold", M @ T(f * w / 2 - f * 0.004, 0, 0) @ R("Z", -90 * f))

    def cyl(s, a, b, r, mat, r2=None, n=12, c=0.012, phase=0.0, **k):
        L = (V(b) - V(a)).length
        s.add(cyl(r, L, n, c, r2, phase), mat, frame(a, b), **k)

    def rivet(s, pos, d=(0, 0, 1), r=0.03, mat="gold", n=8, **k):
        s.add(dome(r, n, 2), mat, frame(pos, V(pos) + V(d)) @ T(0, -r * 0.12, 0), **k)

    def ball(s, pos, r, mat, n=12, m=8, rot=None, **k):
        r = r if isinstance(r, (list, tuple)) else (r, r, r)
        s.add(ball(n, m), mat, T(*pos) @ (rot or Matrix.Identity(4)) @ S(*r), **k)

    def stud(s, pos, d=(0, 0, 1), w=0.18, h=0.07, hint=(1, 0, 0), mat="gold", **k):
        """Dinh thap kim tu thap vuong."""
        a, e = w / 2, h * 0.25
        v = [(-a, 0, -a), (a, 0, -a), (a, 0, a), (-a, 0, a), (-a * .92, e, -a * .92), (a * .92, e, -a * .92), (a * .92, e, a * .92), (-a * .92, e, a * .92), (0, h, 0)]
        f = [[i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i] for i in range(4)] + [[4 + i, 4 + (i + 1) % 4, 8] for i in range(4)] + [[0, 1, 2, 3]]
        s.add(Prim(v, f, [EDGE] * 4 + [0.86, 0.96, 0.9, 1.0] + [0.6], sm=5, convex=True), mat, frame(pos, V(pos) + V(d), hint), **k)

    def gem(s, pos, w=0.13, h=0.2, d=0.07, rot=None, bezel=0.0, mat="teal_glow", **k):
        """Tinh the xanh ngoc hinh thoi huong +Z."""
        M = T(*pos) @ (rot or Matrix.Identity(4))
        v = [(0, h / 2, 0), (w / 2, 0, 0), (0, -h / 2, 0), (-w / 2, 0, 0), (0, 0, d), (0, 0, -d)]
        f = [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4], [0, 1, 5], [1, 2, 5], [2, 3, 5], [3, 0, 5]]
        sh = [0.8, 0.55, 0.72, 1.0] * 2
        p = Prim(v, f, sh, sm=5, convex=True)
        P0 = len(s.cur["col"])
        s.add(p, mat, M, **k)
        for i in range(8):
            s.cur["col"][P0 + i] = (sh[i],) * 3
        if bezel:
            b = bezel
            s.add(extrude([(0, h / 2 + b * 1.4), (-w / 2 - b, 0), (0, -h / 2 - b * 1.4), (w / 2 + b, 0)], 0.035, 0.01), "gold", M @ T(0, 0, -0.008), **{q: z for q, z in k.items() if q == "bone"})

    def chain(s, pts, L=0.16, W=0.105, r=0.022, mat="iron", seg=10, n=5, start=0, tint=1.12, hint=(1, 0, 0), sag=0.0, **k):
        """Day xich theo duong gap khuc; cac mat xoay xen ke 90 do."""
        pts = [V(p) for p in pts]
        if sag:
            a, b = pts[0], pts[-1]
            pts = [a.lerp(b, i / 16) - V(0, sag * 4 * (i / 16) * (1 - i / 16), 0) for i in range(17)]
        seglen = [(pts[i + 1] - pts[i]).length for i in range(len(pts) - 1)]
        total, pitch = sum(seglen), L - 2.25 * r
        cnt = max(1, round(total / pitch))
        lk = link(L, W, r, seg, n)

        def at(d):
            d = min(max(d, 0), total)
            for i, l in enumerate(seglen):
                if d <= l or i == len(seglen) - 1:
                    return pts[i].lerp(pts[i + 1], d / l)
                d -= l
        for i in range(cnt):
            m = (i + 0.5) * total / cnt
            a, b = at(m - pitch / 2), at(m + pitch / 2)
            M = frame(a, b, hint) @ T(0, (b - a).length / 2, 0) @ R("Y", 90 * ((i + start) % 2) + 8)
            s.add(lk, mat, M, tint=tint, **k)

    def gear(s, pos, d=(0, 0, 1), r=0.2, th=0.06, teeth=10, mat="gold", hub="iron", rot=0, **k):
        M = frame(pos, V(pos) + V(d)) @ R("X", -90)
        s.add(extrude(gear_poly(r, teeth), th, 0.008), mat, M @ R("Z", rot), **k)
        s.add(ring(r * 0.36, r * 0.56, th + 0.03, 12, 0.008), mat, M @ R("X", 90), **k)
        s.add(cyl(r * 0.36, th + 0.05, 10), hub, M @ R("X", 90) @ T(0, -(th + 0.05) / 2, 0), **k)
        s.add(dome(r * 0.17, 8, 2), "gold", M @ T(0, 0, th / 2 + 0.024) @ R("X", 90), **k)

    def wheel(s, pos, axis=(1, 0, 0), r=0.36, w=0.2, spokes=5, core="iron", n=20, **k):
        """Rong roc: hai vanh dong + long sat + nan hoa."""
        M = frame(pos, V(pos) + V(axis), (0, 1, 0))
        rw = w * 0.24
        for e in (-1, 1):
            s.add(ring(r * 0.80, r, rw, n, 0.012), "gold", M @ T(0, e * (w / 2 - rw / 2), 0), **k)
            s.add(ring(r * 0.16, r * 0.30, rw * 1.1, 12, 0.008), "gold", M @ T(0, e * (w / 2 - rw / 2), 0), **k)
            for i in range(spokes):
                s.add(box((r * 0.15, r * 0.58, rw * 0.7), 0.008, seg=1), "gold", M @ R("Y", 360 * i / spokes) @ T(0, e * (w / 2 - rw / 2), 0) @ R("X", 90) @ T(0, r * 0.55, 0), **k)
        s.add(cyl(r * 0.84, w * 0.5, n, 0.012), core, M @ T(0, -w * 0.25, 0), **k)
        s.add(cyl(r * 0.24, w * 0.6, 10), core, M @ T(0, -w * 0.3, 0), **k)

    # --- dung object
    def build(s):
        for o in list(bpy.data.objects):
            bpy.data.objects.remove(o)
        mat = material()
        s._cull()
        if s.scale != 1:
            for P in s.parts.values():
                P["v"] = [p * s.scale for p in P["v"]]; P["pivot"] = P["pivot"] * s.scale
            s.bones = {k: (V(h) * s.scale, V(t) * s.scale, p) for k, (h, t, p) in s.bones.items()}
            s.ao_dist *= s.scale
        objs, all_v, all_f = {}, [], []
        for n in s.order:
            P = s.parts[n]
            o = len(all_v)
            all_v += P["v"]; all_f += [[o + k for k in q] for q in P["f"]]
        tree = BVHTree.FromPolygons(all_v, all_f)
        ymax = max(p.y for p in all_v)
        dirs = _hemi(20)
        arm = s._armature() if s.bones else None
        for n in s.order:
            P = s.parts[n]
            me = bpy.data.meshes.new(n)
            me.from_pydata([TO_BL @ (p - P["pivot"]) for p in P["v"]], [], P["f"])
            me.materials.append(mat)
            uvl = me.uv_layers.new(name="UVMap")
            bm = bmesh.new(); bm.from_mesh(me)
            bm.faces.ensure_lookup_table(); bm.edges.ensure_lookup_table()
            for f in bm.faces:
                f.smooth = True
            for e in bm.edges:
                if len(e.link_faces) != 2 or e.calc_face_angle(0) > max(P["sm"][f.index] for f in e.link_faces):
                    e.smooth = False
            bm.to_mesh(me); bm.free()
            col = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
            me.color_attributes.active_color = col
            me.color_attributes.render_color_index = 0
            cn = me.corner_normals
            cache, inv = {}, TO_BL.inverted().to_3x3()
            li = 0
            for pi, poly in enumerate(me.polygons):
                for k, l in enumerate(poly.loop_indices):
                    uvl.data[l].uv = P["uv"][pi][k]
                    p = P["v"][me.loops[l].vertex_index]
                    c = P["col"][pi]
                    if P["ao"][pi] > 0:
                        nn = inv @ cn[l].vector
                        key = (round(p.x, 3), round(p.y, 3), round(p.z, 3), round(nn.x, 1), round(nn.y, 1), round(nn.z, 1))
                        if key not in cache:
                            cache[key] = s._ao(tree, p, nn, dirs)
                        a = 1 - (1 - cache[key]) * P["ao"][pi] * s.ao_strength
                        g = 0.90 + 0.10 * min(1, p.y / max(ymax, 0.01))
                        c = tuple(x * a * g for x in c)
                    col.data[l].color = tuple(min(1, max(0, x)) ** 2.2 for x in c) + (1.0,)
            ob = bpy.data.objects.new(n, me)
            bpy.context.scene.collection.objects.link(ob)
            objs[n] = ob
            if arm:
                gs = {}
                for i, w in enumerate(P["w"]):
                    for b, x in w.items():
                        if b not in gs:
                            gs[b] = ob.vertex_groups.new(name=b)
                        gs[b].add([i], x, "REPLACE")
                ob.parent = arm
                md = ob.modifiers.new("Armature", "ARMATURE"); md.object = arm
        if not arm:
            for n in s.order:
                P = s.parts[n]
                par = P["parent"]
                loc = P["pivot"] - (s.parts[par]["pivot"] if par else Vector())
                objs[n].location = TO_BL @ loc
                if par:
                    objs[n].parent = objs[par]
        s.objs = objs
        s.tris = sum(sum(len(q) - 2 for q in s.parts[n]["f"]) for n in s.order)
        return objs

    def _cull(s):
        """Bo mat nam han trong khoi khac cua cung bo phan, va mat day cham dat."""
        axes = [V(*d).normalized() for d in ((1, .13, .07), (-1, .11, .05), (.09, 1, .04), (.06, -1, .08), (.05, .12, 1), (.03, .07, -1))]
        for P in s.parts.values():
            v = P["v"]
            tree = BVHTree.FromPolygons(v, P["f"])

            def inside(p):
                for d in axes:
                    h = tree.ray_cast(p, d)
                    if h[0] is None or h[1].dot(d) < 0:
                        return False
                return True
            keep, memo = [], {}
            for i, q in enumerate(P["f"]):
                n = Prim([v[k] for k in q], [list(range(len(q)))]).normal(0)
                if n.y < -0.9 and max(v[k].y for k in q) < 0.012:
                    continue
                if not s.bones:
                    c = sum((v[k] for k in q), Vector()) / len(q)
                    pts = [c] + [v[k].lerp(c, 0.04) for k in q] + [v[k].lerp(c, 0.5) for k in q] + [v[q[k - 1]].lerp(v[q[k]], 0.5).lerp(c, 0.06) for k in range(len(q))]
                    if all(inside(p + n * 0.003) for p in pts):
                        continue
                keep.append(i)
            for key in ("f", "uv", "col", "sm", "ao", "mat"):
                P[key] = [P[key][i] for i in keep]
            used = sorted({k for q in P["f"] for k in q}); mp = {k: i for i, k in enumerate(used)}
            P["v"] = [v[k] for k in used]; P["w"] = [P["w"][k] for k in used]; P["pid"] = [P["pid"][k] for k in used]; P["fr"] = [P["fr"][k] for k in used]
            P["f"] = [[mp[k] for k in q] for q in P["f"]]

    def _ao(s, tree, p, n, dirs):
        o = p + n * 0.012
        t1 = n.orthogonal().normalized(); t2 = n.cross(t1)
        occ = bad = 0
        for d in dirs:
            w = t1 * d[0] + t2 * d[1] + n * d[2]
            hit, hn, _, dist = tree.ray_cast(o, w, s.ao_dist)
            if hit is not None:
                if hn.dot(w) > 0:
                    bad += 1
                occ += (1 - dist / s.ao_dist) ** 0.7
            elif w.y < -0.05 and p.y > 0:
                g = -o.y / w.y
                if 0 < g < s.ao_dist:
                    occ += 0.6 * (1 - g / s.ao_dist)
        if bad > len(dirs) * 0.5:
            return 0.62
        return 1 - 0.62 * min(1, 1.15 * occ / len(dirs))

    def _armature(s):
        ad = bpy.data.armatures.new("Skeleton")
        ob = bpy.data.objects.new("Rig", ad)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.mode_set(mode="EDIT")
        for n, (h, t, par) in s.bones.items():
            b = ad.edit_bones.new(n)
            b.head, b.tail = TO_BL @ V(h), TO_BL @ V(t)
            if par:
                b.parent = ad.edit_bones[par]
        bpy.ops.object.mode_set(mode="OBJECT")
        return ob


def _hemi(n):
    out = []
    for i in range(n):
        z = math.sqrt(1 - (i + 0.5) / n * 0.97)
        a = i * 2.399963
        r = math.sqrt(1 - z * z)
        out.append((r * math.cos(a), r * math.sin(a), z))
    return out


def material():
    m = bpy.data.materials.get("IB_Atlas")
    if m:
        return m
    m = bpy.data.materials.new("IB_Atlas")
    m.use_nodes = True
    nt = m.node_tree
    bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")

    def img(fn, data=False):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = bpy.data.images.load(os.path.join(TEX, fn), check_existing=True)
        if data:
            n.image.colorspace_settings.name = "Non-Color"
        return n
    a, e, r = img("ib_atlas_albedo.png"), img("ib_atlas_emission.png"), img("ib_atlas_orm.png", True)
    vc = nt.nodes.new("ShaderNodeVertexColor"); vc.layer_name = "Col"

    def mul(x, y):
        n = nt.nodes.new("ShaderNodeVectorMath"); n.operation = "MULTIPLY"
        nt.links.new(x, n.inputs[0]); nt.links.new(y, n.inputs[1])
        return n.outputs[0]
    nt.links.new(mul(a.outputs[0], vc.outputs[0]), bs.inputs["Base Color"])
    nt.links.new(mul(e.outputs[0], vc.outputs[0]), bs.inputs["Emission Color"])
    bs.inputs["Emission Strength"].default_value = 1.0
    sp = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(r.outputs[0], sp.inputs[0])
    nt.links.new(sp.outputs[1], bs.inputs["Roughness"]); nt.links.new(sp.outputs[2], bs.inputs["Metallic"])
    return m
