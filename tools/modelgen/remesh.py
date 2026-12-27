"""Buoc 2c (Blender): giam so tam giac cua khoi lien, trai UV, ghi lai .blend + .npz nhu stage1 de paint.py va finish.py dung tiep.

blender -b --factory-startup -P tools/modelgen/remesh.py -- --dump THU_MUC ten ...            lay trong so xuong
blender -b --factory-startup -P tools/modelgen/remesh.py -- THU_MUC_CU THU_MUC_MOI SO_TAM_GIAC ten ...
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils.kdtree import KDTree
import core
from core import TO_BL, V

A = sys.argv[sys.argv.index("--") + 1:]
if A[0] == "--dump":
    for n in A[2:]:
        bpy.ops.wm.open_mainfile(filepath=os.path.join(A[1], n + ".blend"))
        ob = bpy.data.objects["Body"]; names = [g.name for g in ob.vertex_groups]; w = np.zeros((len(ob.data.vertices), len(names)), np.float32)
        for v in ob.data.vertices:
            for g in v.groups:
                w[v.index, g.group] = g.weight
        np.savez(os.path.join(A[1], n + "_w.npz"), w=w, names=names); print("DUMP", n, w.shape, flush=True)
    sys.exit()


def overlap(me, N=1024):
    """So diem anh bi hai tam giac cung phu."""
    me.calc_loop_triangles(); k = len(me.loop_triangles); tl = np.empty(k * 3, int); me.loop_triangles.foreach_get("loops", tl)
    uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", uv); T = uv.reshape(-1, 2)[tl].reshape(-1, 3, 2).astype(float) * N
    c = np.zeros((N + 2, N + 2), np.int16)
    for t in T:
        a = np.floor(t.min(0)).astype(int); b = np.ceil(t.max(0)).astype(int) + 1
        y, x = np.mgrid[a[1]:b[1], a[0]:b[0]] + .5
        s = [(t[(i + 1) % 3][0] - t[i][0]) * (y - t[i][1]) - (t[(i + 1) % 3][1] - t[i][1]) * (x - t[i][0]) for i in range(3)]
        q = ((s[0] > .01) & (s[1] > .01) & (s[2] > .01)) | ((s[0] < -.01) & (s[1] < -.01) & (s[2] < -.01))
        c[a[1]:b[1], a[0]:b[0]][q] += 1
    return int((c > 1).sum())


src, out, want = A[0], A[1], int(A[2])
inv = np.array(TO_BL.inverted().to_3x3()); to = np.array(TO_BL.to_3x3())
for n in A[3:]:
    d = np.load(os.path.join(out, n + "_raw.npz")); meta = json.loads(str(d["meta"])); names = [str(x) for x in d["names"]]
    bpy.ops.wm.open_mainfile(filepath=os.path.join(src, n + ".blend"))
    ob = bpy.data.objects["Body"]; piv = np.array(meta["pivots"]["Body"])
    ob.vertex_groups.clear()
    P = (d["v"] - piv) @ to.T
    me = bpy.data.meshes.new("Body"); me.from_pydata(P.tolist(), [], d["tri"].tolist()); me.update()
    at = me.attributes.new("mat", "FLOAT", "FACE"); at.data.foreach_set("value", d["mat"].astype(np.float32))
    ob.data = me
    # mat nguoi giu nhieu tam giac hon: nhom "keep" lam giam muc rut gon o dau va ban tay
    md = ob.modifiers.new("dec", "DECIMATE"); md.ratio = min(1.0, want / len(d["tri"])); md.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    while ob.modifiers[0].name != "dec":
        bpy.ops.object.modifier_move_up(modifier="dec")
    bpy.ops.object.modifier_apply(modifier="dec")
    me = ob.data
    for q in me.polygons:
        q.use_smooth = True
    nv = len(me.vertices); X = np.empty(nv * 3); me.vertices.foreach_get("co", X); X = X.reshape(-1, 3) @ inv.T + piv
    # chuyen trong so tu khoi dac
    from numpy.linalg import norm
    kd = KDTree(len(d["v"]))
    for i, p in enumerate(d["v"]):
        kd.insert(p, i)
    kd.balance()
    near = np.array([kd.find(p)[1] for p in X]); W = d["w"][near]
    top = np.argsort(-W, 1)[:, :4]; gs = [ob.vertex_groups.new(name=x) for x in names]
    for i in range(nv):
        t = top[i][W[i, top[i]] > .02]; s = W[i, t].sum()
        for k in t:
            gs[k].add([i], float(W[i, k] / s), "REPLACE")
    for ang in (1.15, .95, .8, .65, .5):         # hai manh UV de len nhau thi mau bi lan: siet goc cho toi khi het
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=ang, island_margin=0.0, area_weight=0.6, correct_aspect=False, scale_to_bounds=False)
        bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale()
        bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=0.0025, shape_method="CONCAVE")
        bpy.ops.object.mode_set(mode="OBJECT")
        bad = overlap(ob.data); print("UV", n, ang, bad, flush=True)
        if bad < 25:
            break
    me = ob.data; me.calc_loop_triangles(); nt = len(me.loop_triangles)
    get = lambda c, a, k, t: (lambda x: (c.foreach_get(a, x), x)[1])(np.empty(k, t))
    tl, tv = get(me.loop_triangles, "loops", nt * 3, int), get(me.loop_triangles, "vertices", nt * 3, int)
    uv = get(me.uv_layers.active.data, "uv", len(me.loops) * 2, np.float32); cn = get(me.corner_normals, "vector", len(me.loops) * 3, np.float32)
    tri = tv.reshape(-1, 3); c = X[tri].mean(1)
    fc = d["v"][d["tri"]].mean(1); kf = KDTree(len(fc))
    for i, p in enumerate(fc):
        kf.insert(p, i)
    kf.balance()
    # vat lieu theo da so cac mat dac quanh tam
    j = np.array([[h[1] for h in kf.find_n(p, 9)] for p in c]); mat = np.array([np.bincount(x).argmax() for x in d["mat"][j]])
    free = np.zeros(nv, np.uint8); free[tri[(d["fr"][j].mean(1) > .3)].ravel()] = 1
    np.savez(os.path.join(out, n + ".npz"), v=X, tri=tri, uv=uv.reshape(-1, 2)[tl].reshape(-1, 3, 2), no=(cn.reshape(-1, 3)[tl] @ inv.T).reshape(-1, 3, 3), mat=mat,
             col=d["col"][j[:, 0]], part=np.zeros(nt, int), counts=[nv], pid=d["g"][near], fr=free, sm=np.full(nv, 60.0), meta=json.dumps(meta))
    np.savez(os.path.join(out, n + "_fit.npz"), v=X, meta=json.dumps(dict(pivots=meta["pivots"], bones=meta["bones"])))
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, n + ".blend")); print("REMESH", n, nt, nv, flush=True)
