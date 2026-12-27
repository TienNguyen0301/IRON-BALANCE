class_name StoryView
extends CanvasLayer
## Canh truyen: tranh nen, chan dung, vai dong thoai. Cham de sang cau tiep, "Bo qua" de vao tran ngay.

signal finished

const Crew := preload("res://game/flail/crew.gd")
const NAMES := {"keeper": "Thợ Rèn Già", "commander": "Chỉ Huy", "elder": "Già Làng", "woman": "Dân Làng", "": ""}      ## hai nhan vat choi duoc thi lay ten trong Crew

var _lines: Array
var _at := -1
var _face: TextureRect
var _name: Label
var _box: PanelContainer
var _text: Label
var _shown := 0.0


func start(lines: Array, chapter: int, back := "") -> void:
	layer = 5
	_lines = lines
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.gui_input.connect(_on_input)
	add_child(root)
	root.add_child(UiKit.picture(back if back != "" else "bg_chapter_%d" % (chapter + 1), 0.35))
	_face = UiKit.icon("face_an", 760)
	_face.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_face.offset_left = -380
	_face.offset_right = 380
	_face.offset_top = -1330
	_face.offset_bottom = -570
	root.add_child(_face)
	var box := UiKit.panel("speech")
	_box = box
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_left = 16
	box.offset_right = -16
	box.offset_top = -620
	box.offset_bottom = -190
	root.add_child(box)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	_name = UiKit.center(UiKit.label("", 30, UiKit.INK, true))      # nam trong bang dong cua khung
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(_name)
	_text = UiKit.label("", 44)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_text)
	var skip := UiKit.button("Bỏ qua", _end, false)
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.offset_left = -430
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
	_name.text = NAMES[l[0]] if NAMES.has(l[0]) else String(Crew.HEROES[l[0]].name)
	_box.add_theme_stylebox_override("panel", UiKit.kit("speech" if l[0] != "" else "window", 0.0 if l[0] != "" else 0.7))
	var plate := UiKit.kit("speech").inside(Rect2(16, get_viewport().get_visible_rect().size.y - 620, get_viewport().get_visible_rect().size.x - 32, 430))
	_name.position = plate.position
	_name.size = plate.size
	_name.add_theme_font_size_override("font_size", UiKit.fit(_name.text, 30, plate.size.x - 24.0, UiKit.bold()))
	_text.text = l[1]
	_shown = 0.0


func _end() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	finished.emit()
