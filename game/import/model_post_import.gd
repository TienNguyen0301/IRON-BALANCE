@tool
extends EditorScenePostImport
## GLB khong nhung texture. Model co anh son rieng (assets/textures/models/<id>.png) dung ib_painted,
## con lai dung vat lieu atlas chung.

const MASTER := "res://assets/materials/ib_master.tres"
const PAINTED := "res://assets/materials/ib_painted.gdshader"
const PAINT_DIR := "res://assets/textures/models/"


func _post_import(scene: Node) -> Object:
	var tex_path := PAINT_DIR + get_source_file().get_file().get_basename() + ".png"
	var mat: Material = load(MASTER)
	if FileAccess.file_exists(tex_path):
		var painted := ShaderMaterial.new()
		painted.shader = load(PAINTED)
		painted.set_shader_parameter("paint", load(tex_path))
		mat = painted
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			node.mesh.surface_set_material(i, mat)
	return scene
