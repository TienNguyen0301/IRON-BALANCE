extends SceneTree
## godot --headless --path . -s tests/check_models.gd
## Moi GLB phai: co luoi, UV, anh son rieng (tru NO_CONCEPT), dung sat san (y = 0); nhan vat phai co xuong va trong so.

const ROOT := "res://assets/models"
const HUMAN := ["Hips", "Spine", "Chest", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]
const BEASTS := ["siege_beast", "fortress_beast"]
const NO_GROUND := ["chain_link", "captain_mace", "warden_shears", "overseer_shovel"]
const NO_CONCEPT := ["chain_link"]                   # khong co sheet rieng: dung atlas chung + mau dinh
const PAINTED := preload("res://assets/materials/ib_painted.gdshader")


func _init() -> void:
	var bad := 0
	var count := 0
	var master := load("res://assets/materials/ib_master.tres")
	var rigged := 0
	for entry in ResourceLoader.list_directory(ROOT):
		var dir := entry.trim_suffix("/")             # list_directory tra ve "enemies/"
		for file in ResourceLoader.list_directory(ROOT.path_join(dir)):
			if not file.ends_with(".glb"):
				continue
			count += 1
			var id := file.get_basename()
			var plain := id in NO_CONCEPT or dir == "props"  # dao cu, vu khi roi: chi co mot goc ve
			var errs: Array[String] = []
			var s := (load(ROOT.path_join(dir).path_join(file)) as PackedScene).instantiate() as Node3D
			var lo := INF
			var tris := 0
			var parts: Array[String] = []
			for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
				parts.append(mi.name)
				var xf := Transform3D.IDENTITY
				var n: Node = mi
				while n and n is Node3D:
					xf = (n as Node3D).transform * xf
					n = n.get_parent()
				for i in mi.mesh.get_surface_count():
					var a := mi.mesh.surface_get_arrays(i)
					tris += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
					if a[Mesh.ARRAY_TEX_UV] == null: errs.append("thieu UV")
					var mat := mi.mesh.surface_get_material(i)
					if plain:
						if a[Mesh.ARRAY_COLOR] == null: errs.append("thieu mau dinh")
						if mat != master: errs.append("sai vat lieu")
					elif not (mat is ShaderMaterial and mat.shader == PAINTED):
						errs.append("chua dung vat lieu son")
					else:
						var tex := mat.get_shader_parameter("paint") as Texture2D
						if tex == null or not tex.resource_path.ends_with("/%s.png" % id): errs.append("sai anh son")
						elif not tex.has_mipmaps(): errs.append("anh son thieu mipmap")
					for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
						lo = minf(lo, (xf * v).y)
						if not v.is_finite(): errs.append("dinh loi")
					if dir in ["characters", "enemies", "bosses"] and a[Mesh.ARRAY_WEIGHTS] == null: errs.append("thieu trong so xuong")
			if parts.is_empty(): errs.append("khong co luoi")
			if absf(lo) > (0.08 if dir == "props" else 0.03) and id not in NO_GROUND: errs.append("day o y=%.3f" % lo)
			if dir in ["characters", "enemies", "bosses"]:
				rigged += 1
				var sk := s.find_children("*", "Skeleton3D", true, false)
				if sk.is_empty():
					errs.append("thieu Skeleton3D")
				elif (sk[0] as Skeleton3D).find_bone("neutral_bone") >= 0:
					errs.append("co dinh chua gan xuong")       # Blender tu them xuong nay khi thieu trong so
				elif id not in BEASTS:
					for b: String in HUMAN:
						if (sk[0] as Skeleton3D).find_bone(b) < 0: errs.append("thieu xuong " + b)
			print("%s %-36s %6d tris  %s %s" % ["LOI" if errs else "OK ", dir + "/" + id, tris, parts, errs if errs else ""])
			bad += 1 if errs else 0
			s.free()
	print("TONG %d model (%d co xuong), %d loi" % [count, rigged, bad])
	quit(1 if bad or count == 0 or rigged == 0 else 0)
