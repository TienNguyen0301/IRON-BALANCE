extends Node3D
## Phong trung bay model. Vuot ngang / phim trai-phai: doi model. Phim cach / cham hai lan: tu xoay.
## Chup anh kiem tra: godot --path . -- --shots=DUONG_DAN

const ROOT := "res://assets/models"
const CAM_PITCH := 38.0

var paths: Array[String] = []
var index := 0
var model: Node3D
var spinning := true
var drag := 0.0

@onready var pivot: Node3D = $Pivot
@onready var camera: Camera3D = $Camera
@onready var label: Label = $UI/Label


func _ready() -> void:
	for dir in ResourceLoader.list_directory(ROOT):
		for file in ResourceLoader.list_directory(ROOT.path_join(dir)):
			if file.ends_with(".glb"):
				paths.append(ROOT.path_join(dir).path_join(file))
	paths.sort()
	if paths.is_empty():
		label.text = "Chua co model trong " + ROOT
		return
	show_model(0)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shoot(arg.trim_prefix("--shots="))


func show_model(i: int) -> void:
	index = wrapi(i, 0, paths.size())
	if model:
		model.free()
	pivot.rotation = Vector3.ZERO
	model = (load(paths[index]) as PackedScene).instantiate()
	pivot.add_child(model)
	var box := AABB()
	var tris := 0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var b := (pivot.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
		tris += mi.mesh.get_faces().size() / 3
	label.text = "%s\n%d/%d  ·  %d tam giac  ·  %.2f × %.2f × %.2f m" % [
		paths[index].trim_prefix(ROOT + "/").trim_suffix(".glb"), index + 1, paths.size(), tris, box.size.x, box.size.y, box.size.z]
	var c := box.get_center()
	var lift := -minf(0.0, box.position.y)          # model co pivot o tam (mat xich) thi nang len san
	model.position = Vector3(-c.x, lift, -c.z)
	c.y += lift
	var radius := box.size.length() * 0.5
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var dist := radius / sin(deg_to_rad(camera.fov * 0.5)) / minf(1.0, aspect) * 0.95
	var dir := Vector3(0, sin(deg_to_rad(CAM_PITCH)), cos(deg_to_rad(CAM_PITCH)))
	camera.position = Vector3(0, c.y, 0) + dir * dist
	camera.look_at(Vector3(0, c.y, 0))


func _process(delta: float) -> void:
	if spinning:
		pivot.rotate_y(delta * 0.6)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_right"):
		show_model(index + 1)
	elif event.is_action_pressed("ui_left"):
		show_model(index - 1)
	elif event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.double_click):
		spinning = not spinning
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			drag = event.position.x
		elif absf(event.position.x - drag) > 80.0:
			show_model(index + (1 if event.position.x < drag else -1))


func _shoot(dir: String) -> void:
	spinning = false
	for i in paths.size():
		show_model(i)
		for a: int in [30, 210]:
			pivot.rotation_degrees.y = a
			for f in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [dir, paths[i].get_file().get_basename(), a])
	get_tree().quit()
