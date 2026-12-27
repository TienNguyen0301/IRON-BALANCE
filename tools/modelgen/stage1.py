"""Buoc 1: dung khoi tho, trai UV rieng cho tung model, ghi .blend + .npz cho paint.py."""
import json
import os

import bpy
import numpy as np
import core


def _vsm(P):
    """Goc lam muot cua manh chua tung dinh: >= 40 do = manh mem (vai, than nguoi)."""
    a = np.zeros(len(P["v"]))
    for q, x in zip(P["f"], P["sm"]):
        a[q] = np.degrees(x)
    return a


def save(m, cat, name, out):
    os.makedirs(out, exist_ok=True)
    objs = [m.objs[n] for n in m.order]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.05, island_margin=0.0, area_weight=0.3, correct_aspect=False, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=0.0022, shape_method="AABB")
    bpy.ops.object.mode_set(mode="OBJECT")
    inv = np.array(core.TO_BL.inverted().to_3x3())
    V, TRI, UV, NO, MAT, PART, COL, off = [], [], [], [], [], [], [], 0
    for pi, n in enumerate(m.order):
        P, me = m.parts[n], m.objs[n].data
        me.calc_loop_triangles()
        nt = len(me.loop_triangles)
        tl = np.empty(nt * 3, int); me.loop_triangles.foreach_get("loops", tl)
        tv = np.empty(nt * 3, int); me.loop_triangles.foreach_get("vertices", tv)
        tp = np.empty(nt, int); me.loop_triangles.foreach_get("polygon_index", tp)
        uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", uv)
        cn = np.empty(len(me.loops) * 3, np.float32); me.corner_normals.foreach_get("vector", cn)
        V.append(np.array([tuple(p) for p in P["v"]], float))
        TRI.append(tv.reshape(-1, 3) + off); UV.append(uv.reshape(-1, 2)[tl].reshape(-1, 3, 2))
        NO.append((cn.reshape(-1, 3)[tl] @ inv.T).reshape(-1, 3, 3))
        MAT.append(np.array(P["mat"])[tp]); COL.append(np.array(P["col"], float)[tp]); PART.append(np.full(nt, pi))
        off += len(P["v"])
    bones = {k: (tuple(h), tuple(t)) for k, (h, t, _) in m.bones.items()}
    c = np.concatenate
    np.savez(os.path.join(out, name + ".npz"), v=c(V), tri=c(TRI), uv=c(UV), no=c(NO), mat=c(MAT), col=c(COL), part=c(PART),
             counts=[len(x) for x in V], pid=c([np.array(m.parts[n]["pid"]) for n in m.order]), fr=c([np.array(m.parts[n]["fr"], np.uint8) for n in m.order]),
             sm=c([_vsm(m.parts[n]) for n in m.order]), meta=json.dumps(dict(cat=cat, parts=m.order, pivots={n: tuple(m.parts[n]["pivot"]) for n in m.order},
             parents={n: m.parts[n]["parent"] for n in m.order}, bones=bones, tags=getattr(m, "tags", {}), decals=getattr(m, "decals", []))))
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, name + ".blend"))
    print(f"STAGE1 {name} tris={sum(len(t) for t in TRI)}", flush=True)
