"""Buoc 3 (Blender): moi bo phan la mot khoi that, lam min, trai UV, nuong mau + bong khe + vien sang ngay trong Blender roi xuat GLB va .blend.
Khong dan anh concept len khoi: concept chi dung de nan hinh (paint.py --fit) va lay bang mau. Mat nguoi ve net trong faces.py.

blender -b --factory-startup -P tools/modelgen/forge.py -- THU_MUC_STAGE [--tri N] [--test] ten ...
Vao: <ten>.blend, <ten>.npz (stage1.py) va <ten>_fit.npz (paint.py --fit). --test: chi ghi vao thu muc stage.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
import bpy
from mathutils import Vector
from mathutils.kdtree import KDTree
import numpy as np
import core
import palette
from core import TO_BL, TILES, V

A = sys.argv[sys.argv.index("--") + 1:]
TEST = "--test" in A
BUDGET = int(A[A.index("--tri") + 1]) if "--tri" in A else 26000
A = [a for i, a in enumerate(A) if not a.startswith("--") and (i == 0 or A[i - 1] != "--tri")]
TEX = 1024
KIND = {"iron": "metal", "gold": "metal", "leather": "hide", "wood": "hide", "skin": "skin", "hair": "hair", "teal_glow": "glow", "ember_glow": "glow", "stone": "rock", "stone_light": "rock"}
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/textures/models/%s.png"

[params]

compress/mode=2
compress/high_quality=true
mipmaps/generate=true
process/fix_alpha_border=false
detect_3d/compress_to=0
"""


# ------------------------------------------------------------ vat lieu de nuong
class Net:
    """Viet node cho gon."""
    def __init__(s, mat):
        mat.use_nodes = True; s.t = mat.node_tree; s.t.nodes.clear()

    def n(s, kind, *inp, **kw):
        x = s.t.nodes.new("ShaderNode" + kind)
        for k, v in kw.items():
            setattr(x, k, v)
        for i, v in enumerate(inp):
            if v is None:
                continue
            if isinstance(v, bpy.types.NodeSocket):
                s.t.links.new(v, x.inputs[i])
            else:
                x.inputs[i].default_value = v
        return x

    def m(s, op, a, b=None, c=None, clamp=False):
        return s.n("Math", a, b, c, operation=op, use_clamp=clamp).outputs[0]

    def v(s, op, a, b=None):
        x = s.n("VectorMath", a, b, operation=op)
        return x.outputs[1] if op in ("DOT_PRODUCT", "LENGTH") else x.outputs[0]

    def ramp(s, x, a, b, lo=0.0, hi=1.0):
        return s.n("MapRange", x, a, b, lo, hi, interpolation_type="SMOOTHSTEP", clamp=True).outputs[0]

    def mix(s, f, a, b, how="MIX"):
        x = s.n("Mix", data_type="RGBA", blend_type=how, clamp_factor=True)
        for i, v in ((0, f), (6, a), (7, b)):
            if isinstance(v, bpy.types.NodeSocket):
                s.t.links.new(v, x.inputs[i])
            else:
                x.inputs[i].default_value = v
        return x.outputs[2]


def shader(kind, H, image, arts=()):
    mat = bpy.data.materials.new("Forge_" + kind); g = Net(mat)
    col = g.n("VertexColor", layer_name="Base").outputs[0]
    geo = g.n("NewGeometry"); pos, nor = geo.outputs["Position"], geo.outputs["Normal"]
    xyz = g.n("SeparateXYZ", nor).outputs
    for i, o in enumerate(arts):                           # net ve va hoa van in thang len manh cua no
        ax = {"front": (0, 1, 1, -1), "back": (0, -1, 1, 1), "right": (1, -1, 0, 1), "left": (1, 1, 0, -1), "top": (0, 1, 2, 1)}[o["side"]]; q = g.n("SeparateXYZ", pos).outputs
        w = g.m("COMPARE", g.n("Attribute", attribute_name="Face").outputs["Fac"], i + 1.0, .25); up = 1 if o["side"] == "top" else 2
        a, b = g.m("MULTIPLY", g.m("SUBTRACT", q[ax[0]], o["c"][0]), ax[1] / o["w"]), g.m("DIVIDE", g.m("SUBTRACT", q[up], o["c"][1]), o["w"])
        if o["turn"]:
            t = np.radians(o["turn"]); a, b = g.m("ADD", g.m("MULTIPLY", a, float(np.cos(t))), g.m("MULTIPLY", b, float(np.sin(t)))), g.m("SUBTRACT", g.m("MULTIPLY", b, float(np.cos(t))), g.m("MULTIPLY", a, float(np.sin(t))))
        t = g.n("TexImage", g.n("CombineXYZ", g.m("ADD", a, .5), g.m("ADD", b, .5), 0.0).outputs[0], image=o["img"], extension="CLIP"); see = g.ramp(g.m("MULTIPLY", xyz[ax[2]], float(ax[3])), .02, .22)
        col = g.mix(g.m("MULTIPLY", g.m("MULTIPLY", t.outputs[1], w), see), col, t.outputs[0])
    if kind == "glow":
        out = col
    else:
        ao = g.n("AmbientOcclusion", samples=12, only_local=False); ao.inputs["Distance"].default_value = .10 * H; ao = ao.outputs["AO"]
        far = g.n("AmbientOcclusion", samples=12, only_local=False); far.inputs["Distance"].default_value = .32 * H; far = far.outputs["AO"]
        soft = g.n("Bevel", samples=8); soft.inputs[0].default_value = .0075 * H
        edge = g.ramp(g.m("SUBTRACT", 1.0, g.v("DOT_PRODUCT", soft.outputs[0], nor)), .02, .22)
        edge = g.m("MULTIPLY", edge, g.ramp(ao, .55, .9))
        # bong khe: toi va dam mau hon chu khong xam
        k = {"skin": .62, "hair": 1.0, "metal": 1.0, "hide": 1.0, "cloth": .95, "rock": 1.0}[kind]
        dark = g.v("MULTIPLY", g.v("MULTIPLY", col, col), {"skin": (.80, .52, .50), "metal": (.80, .74, .82)}.get(kind, (.72, .66, .78)))
        shade = g.m("MULTIPLY", g.m("SUBTRACT", 1.0, g.m("ADD", g.m("MULTIPLY", ao, .6), g.m("MULTIPLY", far, .4))), k * 1.55, clamp=True)
        c = g.mix(shade, col, g.mix(.35, dark, g.v("MULTIPLY", col, (.42, .36, .42))))
        # sang tu tren xuong, hoi am; duoi hoi lanh
        up = g.ramp(xyz[2], -1.0, 1.0)
        c = g.mix(g.m("MULTIPLY", g.m("SUBTRACT", 1.0, up), .46), c, g.v("MULTIPLY", c, (.62, .54, .60)))
        c = g.mix(g.m("MULTIPLY", g.ramp(xyz[2], .1, 1.0), .40), c, g.v("MULTIPLY", c, (1.45, 1.38, 1.22)))
        # net co: mang mau loang nhe
        big = g.n("TexNoise", g.v("MULTIPLY", pos, (5.0 / H,) * 3), noise_dimensions="3D"); big.inputs["Detail"].default_value = 3
        amp = {"skin": .10, "hair": .16, "metal": .34, "hide": .36, "cloth": .20, "rock": .42}[kind]
        f = g.m("MULTIPLY_ADD", g.m("SUBTRACT", big.outputs[0], .5), amp * 2, 1.0)
        c = g.v("SCALE", c); c.node.inputs["Scale"].default_value = 1.0; g.t.links.new(f, c.node.inputs["Scale"])
        if kind in ("metal", "hide", "rock"):                 # xuoc va mon o canh
            fine = g.n("TexNoise", g.v("MULTIPLY", pos, (34 / H, 34 / H, 9 / H))); fine.inputs["Detail"].default_value = 4
            scr = g.m("MULTIPLY", g.ramp(fine.outputs[0], .60, .74), .22 if kind != "metal" else .16)
            c = g.mix(scr, c, g.v("MULTIPLY", c, (1.5, 1.42, 1.32)))
            wear = g.m("MULTIPLY", edge, g.ramp(fine.outputs[0], .30, .55, .55, 1.0))
            c = g.mix(g.m("MULTIPLY", wear, {"metal": .80, "hide": .50, "rock": .5}[kind]), c, g.v("ADD", g.v("MULTIPLY", c, (1.75, 1.66, 1.5)), (.035, .03, .025)))
            if kind == "metal":                               # dai bong nghieng kieu ve tay
                sheen = g.v("DOT_PRODUCT", nor, (-.42, -.62, .66))
                c = g.mix(g.m("MULTIPLY", g.ramp(sheen, .72, .97), .42), c, g.v("ADD", g.v("MULTIPLY", c, (1.6, 1.55, 1.45)), (.05, .045, .035)))
        elif kind == "hair":
            sheen = g.v("DOT_PRODUCT", nor, (-.25, -.50, .83))
            c = g.mix(g.m("MULTIPLY", g.ramp(sheen, .62, .98), .40), c, g.v("ADD", g.v("MULTIPLY", c, (1.65, 1.55, 1.45)), (.012, .008, .006)))
            c = g.mix(g.m("MULTIPLY", edge, .55), c, g.v("MULTIPLY", c, (1.9, 1.7, 1.5)))
        elif kind == "cloth":
            c = g.mix(g.m("MULTIPLY", edge, .34), c, g.v("MULTIPLY", c, (1.45, 1.42, 1.38)))
        elif kind == "skin":                                  # da am o cho khuat, hong o nhung cho nho ra
            c = g.mix(g.m("MULTIPLY", edge, .22), c, g.v("MULTIPLY", c, (1.12, .90, .84)))
        out = c
    e = g.n("Emission", out); o = g.n("OutputMaterial"); g.t.links.new(e.outputs[0], o.inputs[0])
    t = g.n("TexImage", image=image); g.t.nodes.active = t; t.select = True
    return mat


# ------------------------------------------------------------ khoi
def refine(ob, pid, soft, tone, kind, face, fuse):
    """Chia min khoi mem (bu lai phan co do lam min), giu canh khoi cung; gan mau va loai vat lieu len tung mat."""
    me = ob.data
    if me.shape_keys:
        ob.shape_key_clear()
    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bm.verts.ensure_lookup_table()
    Lc = bm.loops.layers.float_color.new("Base"); Lk = bm.faces.layers.int.new("Kind"); Lf = bm.verts.layers.float.new("Face"); Ls = bm.faces.layers.int.new("Soft"); Lg = bm.verts.layers.float.new("Fuse")
    for f in bm.faces:
        f[Lk] = kind[f.index]; f[Ls] = int(soft[f.verts[0].index])
        for l in f.loops:
            l[Lc] = (*tone[f.index], 1)
    for v in bm.verts:
        v[Lf] = face[v.index]; v[Lg] = fuse[v.index]
    allv = list(bm.verts)
    for p in np.unique(pid):                               # dinh trung nhau trong cung mot khoi
        vs = [allv[i] for i in np.nonzero(pid == p)[0]]
        if p < 0:                                          # mat gia bang khoi: da co net ve thay
            bmesh.ops.delete(bm, geom=vs, context="VERTS"); continue
        bmesh.ops.remove_doubles(bm, verts=[v for v in vs if v.is_valid], dist=1e-5)
        fs = list({f for v in vs if v.is_valid for f in v.link_faces}); bmesh.ops.recalc_face_normals(bm, faces=fs)
        o = sum((v.co for v in vs if v.is_valid), Vector()) / max(1, sum(v.is_valid for v in vs))
        if sum(f.normal.dot(f.calc_center_median() - o) * f.calc_area() for f in fs) < 0 and sum(len(e.link_faces) != 2 for f in fs for e in f.edges) < .15 * len(fs):      # khoi kin ma lon mat
            bmesh.ops.reverse_faces(bm, faces=fs)
    crease = bm.edges.layers.float.new("crease_edge")
    for e in bm.edges:
        if not e.smooth or len(e.link_faces) != 2:
            e[crease] = .75 if len(e.link_faces) == 2 else 1.0
    hard = [f for f in bm.faces if not f[Ls]]
    bm.to_mesh(me); bm.free()
    if not any(p for p in soft):
        return
    # tach hai loai de chi chia min khoi mem
    bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob
    a = np.empty(len(me.polygons), np.int32); me.attributes["Soft"].data.foreach_get("value", a)
    if (a == 0).any() and (a == 1).any():
        me.polygons.foreach_set("select", a == 1); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_mode(type="FACE"); bpy.ops.object.mode_set(mode="OBJECT")
        me.polygons.foreach_set("select", a == 1); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.separate(type="SELECTED"); bpy.ops.object.mode_set(mode="OBJECT")
        s = next(o for o in bpy.context.selected_objects if o != ob)
    else:
        s = ob
    arm = [(m.name, m.object) for m in s.modifiers if m.type == "ARMATURE"]
    for m in list(s.modifiers):
        s.modifiers.remove(m)
    co = lambda q: (lambda x: (q.vertices.foreach_get("co", x), x.reshape(-1, 3))[1])(np.empty(len(q.vertices) * 3))
    P0 = co(s.data); P = P0.copy(); md = s.modifiers.new("sub", "SUBSURF"); md.levels = md.render_levels = 1; md.use_limit_surface = True
    for _ in range(3):                                     # dinh cu nam lai dung cho sau khi lam min
        q = s.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); L = co(q)[:len(P)]
        P += np.clip(P0 - L, -.02, .02) * .62; s.data.vertices.foreach_set("co", P.ravel()); s.data.update(); bpy.context.view_layer.update()
    bpy.context.view_layer.objects.active = s; bpy.ops.object.select_all(action="DESELECT"); s.select_set(True); bpy.ops.object.modifier_apply(modifier="sub")
    for nm, o in arm:
        if s is not ob:
            continue
        x = s.modifiers.new(nm, "ARMATURE"); x.object = o
    if s is not ob:
        ob.select_set(True); bpy.context.view_layer.objects.active = ob; bpy.ops.object.join()


def weld(ob, g, size, keep):
    """Gop cac khoi cung nhom (canh tay + ban tay + ngon) thanh mot be mat lien: luoi khoi -> vuot muot cho giao -> lay lai trong so xuong."""
    me = ob.data; a = np.empty(len(me.vertices), np.float32); me.attributes["Fuse"].data.foreach_get("value", a)
    pick = np.array([all(abs(a[i] - g) < .1 for i in q.vertices) for q in me.polygons])
    if not pick.any():
        return
    bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_mode(type="FACE"); bpy.ops.mesh.select_all(action="DESELECT"); bpy.ops.object.mode_set(mode="OBJECT")
    me.polygons.foreach_set("select", pick); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.separate(type="SELECTED"); bpy.ops.object.mode_set(mode="OBJECT")
    s = next(o for o in bpy.context.selected_objects if o != ob); src = s.data
    tone = np.empty(len(src.loops) * 4, np.float32); src.attributes["Base"].data.foreach_get("color", tone); tone = np.median(tone.reshape(-1, 4), 0); kd_ = src.attributes["Kind"].data[0].value
    tree = KDTree(len(src.vertices)); W = []
    for v in src.vertices:
        tree.insert(v.co, v.index); W.append({s.vertex_groups[q.group].name: q.weight for q in v.groups})
    tree.balance()
    for m in list(s.modifiers):
        s.modifiers.remove(m)
    bpy.ops.object.select_all(action="DESELECT"); s.select_set(True); bpy.context.view_layer.objects.active = s
    x = s.modifiers.new("vox", "REMESH"); x.mode = "VOXEL"; x.voxel_size = size
    x = s.modifiers.new("smo", "SMOOTH"); x.factor = .5; x.iterations = 2
    bpy.ops.object.modifier_apply(modifier="vox"); bpy.ops.object.modifier_apply(modifier="smo")
    x = s.modifiers.new("dec", "DECIMATE"); x.ratio = min(1, keep / max(1, tris([s]))); bpy.ops.object.modifier_apply(modifier="dec")
    d = s.data; s.vertex_groups.clear(); gs = {}
    for v in d.vertices:
        acc = {}; near = tree.find_n(v.co, 6)
        for _, i, dist in near:
            w = 1 / (dist + 1e-4) ** 2
            for k, q in W[i].items():
                acc[k] = acc.get(k, 0) + w * q
        t = sum(acc.values()) or 1
        for k, q in acc.items():
            gs.setdefault(k, s.vertex_groups.new(name=k) if k not in gs else None) if k not in gs else None; gs[k].add([v.index], q / t, "REPLACE")
    for nm, ty, dom in (("Base", "FLOAT_COLOR", "CORNER"), ("Kind", "INT", "FACE"), ("Face", "FLOAT", "POINT"), ("Soft", "INT", "FACE"), ("Fuse", "FLOAT", "POINT")):
        if nm in d.attributes:
            d.attributes.remove(d.attributes[nm])
        d.attributes.new(nm, ty, dom)
    d.attributes["Base"].data.foreach_set("color", np.tile(tone, len(d.loops))); d.attributes["Kind"].data.foreach_set("value", np.full(len(d.polygons), kd_, np.int32)); d.attributes["Soft"].data.foreach_set("value", np.ones(len(d.polygons), np.int32))
    ob.select_set(True); bpy.context.view_layer.objects.active = ob; bpy.ops.object.join()


def tris(obs):
    return sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in obs)


def thin(ob, ratio):
    if ratio >= .98:
        return
    md = ob.modifiers.new("dec", "DECIMATE"); md.ratio = ratio
    bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob
    while ob.modifiers[0].name != "dec":
        bpy.ops.object.modifier_move_up(modifier="dec")
    bpy.ops.object.modifier_apply(modifier="dec")


def forge(st, n):
    bpy.ops.wm.open_mainfile(filepath=os.path.join(st, n + ".blend"))
    d, f = np.load(os.path.join(st, n + ".npz")), np.load(os.path.join(st, n + "_fit.npz"))
    meta, fit = json.loads(str(d["meta"])), json.loads(str(f["meta"])); H = float(np.ptp(f["v"], 0).max())
    rgb = palette.colors(n)
    fj = os.path.join(st, n + "_art.json"); face = json.load(open(fj)) if os.path.exists(fj) else dict(drop=[], art=[])
    for o in face["art"]:
        o["img"] = bpy.data.images.load(os.path.join(st, o["png"])); o["img"].alpha_mode = "CHANNEL_PACKED"
    groups = [q for k, q in sorted(meta.get("tags", {}).items()) if k.startswith("fuse")]
    piv = {k: V(*p) for k, p in fit["pivots"].items()}; o0 = t0 = 0; obs = []
    for k, cnt in zip(meta["parts"], d["counts"]):
        ob = bpy.data.objects[k]; me = ob.data; P = f["v"][o0:o0 + cnt]; assert len(me.vertices) == cnt, (n, k)
        base = piv[k] if not meta["bones"] else V(*meta["pivots"][k])
        me.vertices.foreach_set("co", np.array([tuple(TO_BL @ (V(*p) - base)) for p in P], np.float32).ravel())
        if not meta["bones"]:
            par = meta["parents"][k]; ob.location = TO_BL @ (piv[k] - (piv[par] if par else V(0, 0, 0)))
        me.calc_loop_triangles(); nt = len(me.loop_triangles); tp = np.empty(nt, int); me.loop_triangles.foreach_get("polygon_index", tp)
        mat, col = np.zeros(len(me.polygons), int), np.ones((len(me.polygons), 3)); mat[tp] = d["mat"][t0:t0 + nt]; col[tp] = d["col"][t0:t0 + nt]
        kinds = np.array([list(PARTS).index(KIND.get(TILES[m], "cloth")) for m in mat])
        lift = np.where(kinds[:, None] == list(PARTS).index("glow"), col, np.clip(col, .2, 1.6) ** .55)
        tone = np.clip(rgb[mat] * lift, 0, 1) ** 2.2
        pid, fr = d["pid"][o0:o0 + cnt], d["fr"][o0:o0 + cnt]
        drop = np.isin(pid, face["drop"]); on = np.zeros(cnt)
        for i, o in enumerate(face["art"]):
            on[np.isin(pid, o["on"])] = i + 1
        for c in list(me.color_attributes):
            me.color_attributes.remove(c)
        refine(ob, np.where(drop, -1, pid), d["sm"][o0:o0 + cnt] >= 38, tone, kinds, on, sum(np.isin(pid, q) * (i + 1.0) for i, q in enumerate(groups)) + np.zeros(cnt))
        for i in range(len(groups)):
            weld(ob, i + 1.0, .0027 * H, 3400)
        o0 += cnt; t0 += nt; obs.append(ob)
    total = tris(obs)
    for o in obs:
        thin(o, BUDGET / max(total, 1))
    # vat lieu nuong
    img = bpy.data.images.new("bake", TEX, TEX, alpha=False, float_buffer=False); sh = [shader(k, H, img, face["art"]) for k in PARTS]
    for o in obs:
        me = o.data; me.materials.clear()
        for m in sh:
            me.materials.append(m)
        a = np.empty(len(me.polygons), np.int32); me.attributes["Kind"].data.foreach_get("value", a); me.polygons.foreach_set("material_index", a)
        me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
        bpy.ops.object.shade_smooth_by_angle(angle=.72, keep_sharp_edges=False)
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    for ang in (1.05, .9, .75, .6):
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=ang, island_margin=0.0, area_weight=.4, correct_aspect=False, scale_to_bounds=False)
        bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale()
        if "face" in face:                                 # khuon mat duoc nhieu diem anh hon
            for o in obs:
                bm = bmesh.from_edit_mesh(o.data); uv = bm.loops.layers.uv.active; lf = bm.verts.layers.float.get("Face")
                for q in bm.faces:
                    if all(abs(v[lf] - 1) < .2 for v in q.verts) and q.normal.y < .3:
                        for l in q.loops:
                            l[uv].uv = l[uv].uv * 1.9
                bmesh.update_edit_mesh(o.data)
        bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=.003, shape_method="CONCAVE"); bpy.ops.object.mode_set(mode="OBJECT")
        bad = sum(overlap(o.data) for o in obs)
        if bad < 60:
            break
    # san: chan toi hon mot chut nho AO
    bpy.ops.mesh.primitive_plane_add(size=6 * H, location=(0, 0, -.002)); floor = bpy.context.object
    for o in obs:
        o.select_set(True)
    floor.select_set(False); bpy.context.view_layer.objects.active = obs[0]
    if meta["bones"]:
        for o in obs:
            for m in o.modifiers:
                m.show_render = False
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 12; sc.cycles.use_denoising = False; sc.render.threads_mode = "FIXED"; sc.render.threads = 4
    sc.render.bake.margin = 12; sc.view_settings.view_transform = "Standard"
    bpy.ops.object.bake(type="EMIT", use_clear=True, margin=12)
    px = np.empty(TEX * TEX * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(TEX, TEX, 4)
    px[..., 3] = glow_mask(obs)
    bpy.data.objects.remove(floor)
    tex = st if TEST else os.path.join(core.ROOT, "assets", "textures", "models"); png = os.path.join(tex, n + (".forge.png" if TEST else ".png"))
    out = bpy.data.images.new("out", TEX, TEX, alpha=True, float_buffer=False); out.alpha_mode = "CHANNEL_PACKED"; out.pixels.foreach_set(px.ravel()); out.file_format = "PNG"; out.filepath_raw = png; out.save()
    if not TEST and (not os.path.exists(png + ".import") or "mipmaps/generate=true" not in open(png + ".import", encoding="utf-8").read()):
        open(png + ".import", "w", encoding="utf-8", newline="\n").write(IMPORT % n)
    finish(n, meta, fit, obs, png, st)
    print("FORGE", n, "tris", tris(obs), "from", total, "uv", bad, flush=True)


PARTS = ("cloth", "metal", "hide", "skin", "hair", "glow", "rock")


def uvs(me):
    me.calc_loop_triangles(); k = len(me.loop_triangles); tl = np.empty(k * 3, int); me.loop_triangles.foreach_get("loops", tl)
    uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", uv); mi = np.empty(k, int); me.loop_triangles.foreach_get("material_index", mi)
    return uv.reshape(-1, 2)[tl].reshape(-1, 3, 2).astype(float) * TEX, mi


def cover(T, c, val=None):
    for t in T:
        a = np.maximum(np.floor(t.min(0)).astype(int), 0); b = np.ceil(t.max(0)).astype(int) + 1
        y, x = np.mgrid[a[1]:b[1], a[0]:b[0]] + .5
        s = [(t[(i + 1) % 3][0] - t[i][0]) * (y - t[i][1]) - (t[(i + 1) % 3][1] - t[i][1]) * (x - t[i][0]) for i in range(3)]
        q = ((s[0] > .01) & (s[1] > .01) & (s[2] > .01)) | ((s[0] < -.01) & (s[1] < -.01) & (s[2] < -.01)); w = c[a[1]:b[1], a[0]:b[0]]
        w += q[:w.shape[0], :w.shape[1]]


def overlap(me):
    c = np.zeros((TEX + 2, TEX + 2), np.int16); cover(uvs(me)[0], c)
    return int((c > 1).sum())


def glow_mask(obs):
    c = np.zeros((TEX + 2, TEX + 2), np.int16)
    for o in obs:
        T, mi = uvs(o.data); cover(T[mi == PARTS.index("glow")], c)
    c = c[:TEX, :TEX] > 0
    for _ in range(2):
        c = c | np.roll(c, 1, 0) | np.roll(c, -1, 0) | np.roll(c, 1, 1) | np.roll(c, -1, 1)
    return c.astype(np.float32)


def finish(n, meta, fit, obs, png, st):
    mat = bpy.data.materials.new("Paint_" + n); mat.use_nodes = True
    nt = mat.node_tree; bs = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
    im = nt.nodes.new("ShaderNodeTexImage"); im.image = bpy.data.images.load(png); im.image.alpha_mode = "CHANNEL_PACKED"
    nt.links.new(im.outputs[0], bs.inputs["Base Color"]); nt.links.new(im.outputs[0], bs.inputs["Emission Color"]); nt.links.new(im.outputs[1], bs.inputs["Emission Strength"])
    bs.inputs["Roughness"].default_value = .8
    for o in obs:
        for m in o.modifiers:
            m.show_render = True
        for a in ("Base",):
            if a in o.data.color_attributes:
                o.data.color_attributes.remove(o.data.color_attributes[a])
        for a in ("Kind", "Face", "Soft", "crease_edge"):
            if a in o.data.attributes:
                o.data.attributes.remove(o.data.attributes[a])
        o.data.polygons.foreach_set("material_index", np.zeros(len(o.data.polygons), np.int32)); o.data.materials.clear(); o.data.materials.append(mat); o.data.update()
    if meta["bones"]:
        rig = bpy.data.objects["Rig"]; bpy.ops.object.select_all(action="DESELECT")
        for o in obs:
            if not any(m.type == "ARMATURE" for m in o.modifiers):
                x = o.modifiers.new("Armature", "ARMATURE"); x.object = rig
        bpy.context.view_layer.objects.active = rig; rig.select_set(True); bpy.ops.object.mode_set(mode="EDIT")
        for k, (h, t) in fit["bones"].items():
            b = rig.data.edit_bones[k]; b.head, b.tail = TO_BL @ V(*h), TO_BL @ V(*t)
        bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    out = st if TEST else os.path.join(core.ROOT, "assets", "models", meta["cat"]); os.makedirs(out, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, n + ".glb"), export_format="GLB", export_image_format="NONE", export_vertex_color="NONE", export_yup=True,
                              export_apply=False, export_animations=False, export_tangents=False, export_cameras=False, export_lights=False)
    src = st if TEST else os.path.join(core.ROOT, "assets", "source", meta["cat"]); os.makedirs(src, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(src, n + (".forge.blend" if TEST else ".blend")), compress=True)
    if not TEST:
        bpy.ops.file.make_paths_relative(); bpy.ops.wm.save_mainfile(compress=True)


for n in A[1:]:
    forge(A[0], n)
