extends CanvasLayer
## Man che khi doi canh: khep lai, doi canh, mo ra. Nam o goc cay nen khong mat khi canh cu bi xoa. Khong dat class_name.
## Goi: Veil.go("res://...tscn")

static var _on: CanvasLayer

var _sheet: ColorRect
var _busy := false


static func go(path: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if DisplayServer.get_name() == "headless":
		tree.change_scene_to_file(path)
		return
	if not is_instance_valid(_on):
		_on = (load("res://game/core/veil.gd") as GDScript).new()
		tree.root.add_child(_on)
	_on._run(path)


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sheet = ColorRect.new()
	_sheet.color = Color(0.06, 0.05, 0.07)
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.visible = false
	add_child(_sheet)


func _run(path: String) -> void:
	if _busy:                            # bam hai lan thi chi doi canh mot lan
		return
	_busy = true
	_sheet.visible = true
	_sheet.modulate.a = 0.0
	await create_tween().tween_property(_sheet, "modulate:a", 1.0, 0.18).finished
	get_tree().change_scene_to_file(path)
	for i in 3:
		await get_tree().process_frame
	await create_tween().tween_property(_sheet, "modulate:a", 0.0, 0.25).finished
	_sheet.visible = false
	_busy = false
