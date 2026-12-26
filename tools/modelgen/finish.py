"""Buoc 3 (Blender): lay khoi da nan + anh son, xuat GLB va .blend.
blender -b --factory-startup -P tools/modelgen/finish.py -- THU_MUC_STAGE ten ..."""
import json
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
import core
from core import TO_BL, V

A = sys.argv[sys.argv.index("--") + 1:]
# thiet lap nhap cua Godot: nen VRAM chat luong cao, co mipmap; alpha la do phat sang nen khong duoc "sua vien alpha"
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
for n in A[1:]:
    bpy.ops.wm.open_mainfile(filepath=os.path.join(A[0], n + ".blend"))
    d, f = np.load(os.path.join(A[0], n + ".npz")), np.load(os.path.join(A[0], n + "_fit.npz"))
    meta, fit = json.loads(str(d["meta"])), json.loads(str(f["meta"]))
    tex = os.path.join(core.ROOT, "assets", "textures", "models"); os.makedirs(tex, exist_ok=True)
    png = os.path.join(tex, n + ".png"); shutil.copyfile(os.path.join(A[0], n + ".png"), png)
    if not os.path.exists(png + ".import") or "mipmaps/generate=true" not in open(png + ".import", encoding="utf-8").read():
        open(png + ".import", "w", encoding="utf-8", newline="\n").write(IMPORT % n)
    mat = bpy.data.materials.new("Paint_" + n); mat.use_nodes = True
    nt = mat.node_tree; bs = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
    im = nt.nodes.new("ShaderNodeTexImage"); im.image = bpy.data.images.load(png); im.image.alpha_mode = "CHANNEL_PACKED"
    nt.links.new(im.outputs[0], bs.inputs["Base Color"]); nt.links.new(im.outputs[0], bs.inputs["Emission Color"]); nt.links.new(im.outputs[1], bs.inputs["Emission Strength"])
    bs.inputs["Roughness"].default_value = .8
    o0 = 0
    piv = {k: V(*p) for k, p in fit["pivots"].items()}
    for k, cnt in zip(meta["parts"], d["counts"]):
        ob = bpy.data.objects[k]; P = f["v"][o0:o0 + cnt]; o0 += cnt
        assert len(ob.data.vertices) == cnt, (n, k)
        par = meta["parents"][k]
        base = piv[k] if not meta["bones"] else V(*meta["pivots"][k])
        co = np.array([tuple(TO_BL @ (V(*p) - base)) for p in P], np.float32)
        ob.data.vertices.foreach_set("co", co.ravel())
        for c in list(ob.data.color_attributes):
            ob.data.color_attributes.remove(c)
        ob.data.materials.clear(); ob.data.materials.append(mat); ob.data.update()
        if not meta["bones"]:
            ob.location = TO_BL @ (piv[k] - (piv[par] if par else V(0, 0, 0)))
    if meta["bones"]:
        rig = bpy.data.objects["Rig"]
        for o in bpy.context.selected_objects:
            o.select_set(False)
        bpy.context.view_layer.objects.active = rig; rig.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        for k, (h, t) in fit["bones"].items():
            b = rig.data.edit_bones[k]; b.head, b.tail = TO_BL @ V(*h), TO_BL @ V(*t)
        bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    out = os.path.join(core.ROOT, "assets", "models", meta["cat"]); os.makedirs(out, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, n + ".glb"), export_format="GLB", export_image_format="NONE", export_vertex_color="NONE", export_yup=True,
                              export_apply=False, export_animations=False, export_tangents=False, export_cameras=False, export_lights=False)
    src = os.path.join(core.ROOT, "assets", "source", meta["cat"]); os.makedirs(src, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(src, n + ".blend"), compress=True)
    bpy.ops.file.make_paths_relative(); bpy.ops.wm.save_mainfile(compress=True)
    print("FINISH", n, flush=True)
