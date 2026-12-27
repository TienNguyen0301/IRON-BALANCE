extends Control
## Man hinh mo dau: hoi ban moi (toi da vai giay), tai neu co, roi vao menu. Khong nhac toi lop nao cua game.

const MENU := "res://game/menu/menu.tscn"

var _text: Label
var _bar: ProgressBar


func _ready() -> void:
	DisplayServer.window_set_title("CHAINFALL: Hammer Heroes")
	if not Updater.on:
		_go.call_deferred()
		return
	var pic := TextureRect.new()
	pic.texture = load("res://assets/ui/bg_menu.jpg")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_preset(PRESET_FULL_RECT)
	add_child(pic)
	var v := VBoxContainer.new()
	v.set_anchors_preset(PRESET_BOTTOM_WIDE)
	v.offset_left = 120
	v.offset_right = -120
	v.offset_top = -300
	v.offset_bottom = -140
	v.add_theme_constant_override("separation", 24)
	add_child(v)
	_text = Label.new()
	_text.text = "Đang kiểm tra bản mới…"
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_theme_font_size_override("font_size", 40)
	_text.add_theme_constant_override("outline_size", 14)
	_text.add_theme_color_override("font_outline_color", Color(0.105, 0.09, 0.1))
	v.add_child(_text)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size.y = 36
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.modulate = Color(1.0, 0.7, 0.28, 0.0)
	v.add_child(_bar)
	if await Updater.check():
		_text.text = "Đã cập nhật bản %s" % Updater.label()
		await get_tree().create_timer(0.6).timeout
	_go()


func _process(_delta: float) -> void:
	if _bar and Updater.progress >= 0.0:
		_bar.modulate.a = 1.0
		_bar.value = Updater.progress
		_text.text = "Đang tải bản mới… %d%%" % roundi(Updater.progress * 100.0)


func _go() -> void:
	get_tree().change_scene_to_file(MENU)
	if Updater.on:
		Updater.confirm()
