class_name StoryView
extends CanvasLayer
## Canh truyen: tranh nen, chan dung, vai dong thoai. Cham de sang cau tiep, "Bo qua" de vao tran ngay.

signal finished

const NAMES := {"an": "An", "linh": "Linh", "keeper": "Người Giữ Thành", "commander": "Chỉ Huy Giáp Sắt", "elder": "Cụ Bền", "woman": "Cô Mận", "": ""}

var _lines: Array
var _at := -1
var _face: TextureRect
var _name: Label
var _text: Label
var _shown := 0.0


func start(lines: Array, chapter: int) -> void:
	layer = 5
	_lines = lines
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.gui_input.connect(_on_input)
	add_child(root)
	root.add_child(UiKit.picture("bg_chapter_%d" % (chapter + 1), 0.35))
	_face = UiKit.icon("face_an", 760)
	_face.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_face.offset_left = -380
	_face.offset_right = 380
	_face.offset_top = -1270
	_face.offset_bottom = -510
	root.add_child(_face)
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, 0.95), 30, 6, UiKit.AMBER.darkened(0.3)))
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_left = 40
	box.offset_right = -40
	box.offset_top = -530
	box.offset_bottom = -190
	root.add_child(box)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	_name = UiKit.label("", 48, UiKit.AMBER, true)
	v.add_child(_name)
	_text = UiKit.label("", 44)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_text)
	var skip := UiKit.button("Bỏ qua", _end)
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.offset_left = -340
	skip.offset_right = -40
	skip.offset_top = -166
	skip.offset_bottom = -46
	root.add_child(skip)
	var hint := UiKit.label("Chạm để tiếp tục", 38, UiKit.TEAL, true)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 60
	hint.offset_top = -134
	root.add_child(hint)
	next()


func _process(delta: float) -> void:
	_shown += delta * 55.0
	_text.visible_characters = int(_shown)


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed and not DisplayServer.is_touchscreen_available():
		next()


## Cham lan dau hien het cau, lan sau sang cau moi.
func next() -> void:
	if _at >= 0 and _shown < _text.text.length():
		_shown = 1e6
		return
	_at += 1
	if _at >= _lines.size():
		_end()
		return
	var l: Array = _lines[_at]
	_face.visible = l[0] != ""
	if l[0] != "":
		_face.texture = UiKit.tex("face_" + l[0])
	_name.text = NAMES[l[0]]
	_name.visible = l[0] != ""
	_text.text = l[1]
	_shown = 0.0


func _end() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	finished.emit()
