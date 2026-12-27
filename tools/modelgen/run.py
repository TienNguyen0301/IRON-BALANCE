"""blender -b --factory-startup -P tools/modelgen/run.py -- [--render DIR] [--res 420] [--no-export] ten_model ...
Cach nay xuat model CHUA son (atlas chung). Khong ghi ten = chi chain_link; model co concept thi dung fit.sh + finish.py.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import core
import importlib

MODS = [importlib.import_module(n) for n in ("traps", "environment", "humanoids", "beasts", "minibosses", "props", "heroes", "cast") if os.path.exists(os.path.join(core.HERE, n + ".py"))]
ASSETS = {}
for x in MODS:
    ASSETS.update(x.ASSETS)
VIEWS = {"front": (0, 0.03, 1), "side": (1, 0.03, 0), "back": (0, 0.03, -1), "top": (0, 1, 0.001), "quarter": (0.62, 0.62, 1)}


def render(m, out, res, views):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("W"); sc.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.70, 0.62, 0.59, 1); bg.inputs[1].default_value = 0.72
    import math
    for rot, e in (((48, 0, 32), 4.4), ((60, 0, -60), 0.7)):
        L = bpy.data.lights.new("s", "SUN"); L.energy = e; L.angle = 0.2
        o = bpy.data.objects.new("s", L); o.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(o)
    pts = [o.matrix_world @ Vector(c) for o in m.objs.values() for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"
    co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
    ctr = (lo + hi) / 2
    for v in views:
        d = (core.TO_BL.to_3x3() @ Vector(VIEWS[v])).normalized()
        co.location = ctr + d * 20
        co.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        if v == "top":
            co.rotation_euler = (0, 0, 0)
        cam.ortho_scale = max(hi - lo) * (1.12 if v != "quarter" else 1.3)
        sc.render.filepath = os.path.join(out, f"{m.name}__{v}.png")
        bpy.ops.render.render(write_still=True)


def main():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out, res, export, views, names = None, 420, True, ["front", "side", "back", "quarter"], []
    check, stage = False, None
    while a:
        x = a.pop(0)
        if x == "--render": out = a.pop(0)
        elif x == "--res": res = int(a.pop(0))
        elif x == "--views": views = a.pop(0).split(",")
        elif x == "--no-export": export = False
        elif x == "--check-bones": check = True
        elif x == "--stage1": stage = a.pop(0)
        else: names.append(x)
    for n in names or ["chain_link"]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        cat, fn = ASSETS[n]
        m = fn()
        if m.unbound:
            print(f"UNBOUND {n}: {sorted(set(m.unbound))}", flush=True)
            if not check:
                raise SystemExit(f"{n}: {len(m.unbound)} manh chua gan xuong")
        if check:
            continue
        m.build()
        bpy.context.view_layer.update()
        if stage:
            import stage1
            stage1.save(m, cat, n, stage)
            continue
        lo = [min(p[i] for q in m.parts.values() for p in q["v"]) for i in range(3)]
        hi = [max(p[i] for q in m.parts.values() for p in q["v"]) for i in range(3)]
        info = dict(id=f"{cat}/{n}", tris=m.tris, size=[round(h - l, 2) for l, h in zip(lo, hi)], parts={k: sum(len(q) - 2 for q in m.parts[k]['f']) for k in m.order}, bones=list(m.bones))
        if export:
            d = os.path.join(core.ROOT, "assets", "models", cat); os.makedirs(d, exist_ok=True)
            bpy.ops.export_scene.gltf(filepath=os.path.join(d, n + ".glb"), export_format="GLB", export_image_format="NONE",
                                      export_vertex_color="ACTIVE", export_yup=True, export_apply=False, export_animations=False,
                                      export_tangents=False, export_cameras=False, export_lights=False)
            d = os.path.join(core.ROOT, "assets", "source", cat); os.makedirs(d, exist_ok=True)
            bpy.context.preferences.filepaths.save_version = 0
            bpy.ops.wm.save_as_mainfile(filepath=os.path.join(d, n + ".blend"), compress=True)
            bpy.ops.file.make_paths_relative(); bpy.ops.wm.save_mainfile(compress=True)
        if out:
            render(m, out, res, views)
        print("ASSET " + json.dumps(info), flush=True)


main()
