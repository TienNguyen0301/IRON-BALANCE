extends Control
## Man hinh mo dau: hoi ban moi, tai neu co, nap menu ngam roi vao. Khong nhac toi lop nao cua game (updater se thay ma sau do),
## nen khung va nut o day tu ve lay. Moi buoc deu co han gio: mat mang, mang cham hay may chu hong thi van vao duoc game.

const MENU := "res://game/menu/menu.tscn"
const INK := Color(0.105, 0.09, 0.1)     ## trung mau nen luc Android vua mo ung dung
const AMBER := Color(1.0, 0.70, 0.28)
const ASK := 7.0                         ## hoi may chu qua chung nay giay thi thoi
const STILL := 10.0                      ## dang tai ma dung im chung nay giay thi thoi
const SKIP := 4.0                        ## tai lau hon chung nay giay thi cho nut choi truoc
const HANG := 3.0                        ## da bao thoi ma updater chua tra loi thi cu vao
const SHOW := 1.1                        ## logo hien it nhat chung nay giay

var _logo: TextureRect
var _text: Label
var _bar: Control
var _later: Button
var _age := 0.0
var _busy := false                       ## updater dang lam viec
var _loading := false                    ## dang nap menu
var _gone := false
var _drop := false                       ## nguoi choi hoac het gio: bo viec tai
var _dropped := 0.0
var _got := 0                            ## so byte da ve
var _size := 0
var _quiet := 0.0
var _fill := 0.0
var _tick := 0


func _ready() -> void:
	DisplayServer.window_set_title("CHAINFALL: Hammer Heroes")
	if not Updater.on:
		_leave.call_deferred()
		return
	_build()
	_tick = Time.get_ticks_msec()
	if _offline():
		_text.text = "Không có mạng, vào game luôn"
	else:
		_busy = true
		Updater.child_entered_tree.connect(_tame)
		var fresh: bool = await Updater.check()
		_busy = false
		if _gone:
			return
		_later.visible = false
		if fresh:
			_text.text = "Đã cập nhật bản %s" % Updater.label()
			_got = 0
			await get_tree().create_timer(0.7).timeout
		elif _got > 0:
			_text.text = "Chưa tải xong, lần sau mở game sẽ tải lại"
			await get_tree().create_timer(1.2).timeout
	while _age < SHOW:
		await get_tree().process_frame
	_enter()


## Khong co dia chi nao ngoai chinh may nay: khoi mat cong cho.
func _offline() -> bool:
	for a in IP.get_local_addresses():
		if not (a.begins_with("127.") or a == "::1" or a == "0:0:0:0:0:0:0:1" or a.begins_with("fe80") or a.begins_with("169.254.")):
			return false
	return true


func _process(_delta: float) -> void:
	if _text == null or _gone:
		return
	var now := Time.get_ticks_msec()
	var delta := (now - _tick) / 1000.0      # gio that: khung bi khung lai lau thi van dem dung
	_tick = now
	_age += delta
	if _busy:
		_watch(delta)
	elif _loading:
		_try_menu()
	_bar.queue_redraw()


## Updater hoi mang bang luong rieng, ma may chu im lang (song rot giua chung) thi lenh huy se cho luong do mai: ca game dung cung.
## Doi sang tai theo khung ngay luc no vua tao, truoc khi gui di.
func _tame(n: Node) -> void:
	if n is HTTPRequest:
		n.use_threads = false
		n.download_chunk_size = 524288


## Theo doi viec hoi va tai; qua han thi bo.
func _watch(delta: float) -> void:
	if _drop:
		_dropped += delta
		_stop_all()
		if _dropped > HANG:
			_busy = false
			_enter()
		return
	_later.visible = _later.visible or _age > SKIP
	if Updater.progress < 0.0:
		_drop = _drop or _age > ASK
		return
	var h := _request()
	var got := h.get_downloaded_bytes() if h else _got
	_quiet = 0.0 if got != _got else _quiet + delta
	_got = got
	if h and h.get_body_size() > 0:
		_size = h.get_body_size()
	_text.text = "Đang tải bản mới  %s" % _mega(_got) + (" / %s MB" % _mega(_size) if _size > 0 else " MB")
	_fill = Updater.progress
	_drop = _drop or _quiet > STILL


static func _mega(n: int) -> String:
	return ("%.1f" % (n / 1048576.0)).replace(".", ",")


func _request() -> HTTPRequest:
	for c in Updater.get_children():
		if c is HTTPRequest and not c.is_queued_for_deletion():
			return c
	return null


## Updater khong co lenh dung: xoa dia chi hoi va bao "hong" cho lan tai dang chay, no tu don dep roi tra ve.
func _stop_all() -> void:
	Updater.set("_feed", "")
	var h := _request()
	if h:
		h.cancel_request()
		h.request_completed.emit(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())


# --- vao menu
func _enter() -> void:
	if _loading or _gone:
		return
	_later.visible = false
	_size = 0
	_got = 0
	_text.text = "Đang vào game…"
	_loading = ResourceLoader.load_threaded_request(MENU) == OK
	if not _loading:
		_leave()


func _try_menu() -> void:
	var state := ResourceLoader.load_threaded_get_status(MENU)
	if state == ResourceLoader.THREAD_LOAD_LOADED:
		_leave(ResourceLoader.load_threaded_get(MENU))
	elif state != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_leave()


## Doi sang menu sau mot tam man toi; tam nay nam o goc cay nen con song khi canh nay bi xoa.
func _leave(menu: PackedScene = null) -> void:
	if _gone:
		return
	_gone = true
	var tree := get_tree()
	var go := func() -> void:
		if menu == null or tree.change_scene_to_packed(menu) != OK:
			tree.change_scene_to_file(MENU)
	if not Updater.on:
		go.call()
		return
	var layer := CanvasLayer.new()
	layer.layer = 110
	var sheet := ColorRect.new()
	sheet.color = INK
	sheet.modulate.a = 0.0
	sheet.set_anchors_preset(PRESET_FULL_RECT)
	layer.add_child(sheet)
	tree.root.add_child(layer)
	var w := layer.create_tween()
	w.tween_property(sheet, "modulate:a", 1.0, 0.2)
	w.tween_callback(go)
	w.tween_interval(0.1)
	w.tween_property(sheet, "modulate:a", 0.0, 0.35)
	w.tween_callback(func() -> void:
		# chi xac nhan goi moi khi menu len that: hong ba lan lien thi updater tu quay ve ban cu
		var now := tree.current_scene
		if now and now.get_child_count() > 0 and now.get_script() and (now.get_script() as Script).can_instantiate():
			Updater.confirm()
		layer.queue_free())


# --- hinh
func _build() -> void:
	var back := ColorRect.new()
	back.color = INK
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	var pic := TextureRect.new()
	pic.texture = load("res://assets/ui/bg_menu.jpg")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_preset(PRESET_FULL_RECT)
	pic.modulate = Color(1, 1, 1, 0)
	add_child(pic)
	_logo = TextureRect.new()
	_logo.texture = load("res://assets/ui/logo.png")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var see := get_viewport_rect().size
	_logo.size = Vector2(740, 426)           # dung cho va co nhu tren hinh luc Android vua mo, roi moi truot len
	_logo.pivot_offset = _logo.size * 0.5
	_logo.position = Vector2(see.x * 0.5 - 370, see.y * 0.5 - 208)
	add_child(_logo)
	var v := VBoxContainer.new()
	v.set_anchors_preset(PRESET_BOTTOM_WIDE)
	v.offset_left = 130
	v.offset_right = -130
	v.offset_top = -430
	v.offset_bottom = -120
	v.add_theme_constant_override("separation", 26)
	add_child(v)
	_text = Label.new()
	_text.text = "Đang kiểm tra bản mới…"
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 40)
	_text.add_theme_constant_override("outline_size", 14)
	_text.add_theme_color_override("font_color", Color(0.95, 0.91, 0.85))
	_text.add_theme_color_override("font_outline_color", INK)
	v.add_child(_text)
	_bar = Control.new()
	_bar.custom_minimum_size.y = 40
	_bar.draw.connect(_draw_bar)
	v.add_child(_bar)
	_later = Button.new()
	_later.text = "Chơi trước, tải sau"
	_later.focus_mode = FOCUS_NONE
	_later.visible = false
	_later.size_flags_horizontal = SIZE_SHRINK_CENTER
	_later.custom_minimum_size = Vector2(520, 116)
	_later.add_theme_font_size_override("font_size", 40)
	_later.add_theme_color_override("font_color", Color(0.95, 0.91, 0.85))
	for o: Array in [["normal", Color(0.19, 0.17, 0.185)], ["hover", Color(0.22, 0.20, 0.215)], ["pressed", Color(0.13, 0.11, 0.125)]]:
		_later.add_theme_stylebox_override(o[0], _plate(o[1], 28, 5, Color(0.55, 0.42, 0.25)))
	_later.pressed.connect(func() -> void: _drop = true)
	v.add_child(_later)
	var w := create_tween().set_parallel()
	w.tween_property(pic, "modulate:a", 1.0, 0.7)
	w.tween_property(_logo, "position:y", maxf(60.0, see.y * 0.045), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	w.tween_property(_logo, "scale", Vector2.ONE * 1.12, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	v.modulate.a = 0.0
	w.tween_property(v, "modulate:a", 1.0, 0.4).set_delay(0.5)


static func _plate(color: Color, radius: int, border := 0, edge := Color.BLACK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = edge
	return s


## Dang tai thi ong day dan; dang hoi hay nap thi mot dom sang chay qua chay lai.
func _draw_bar() -> void:
	var r := Rect2(0, 0, _bar.size.x, 40)
	_bar.draw_style_box(_plate(Color(0.07, 0.06, 0.07), 20, 4, Color(0.55, 0.42, 0.25)), r)
	var inner := r.grow(-8.0)
	if _size > 0 or Updater.progress >= 0.0:
		_bar.draw_style_box(_plate(AMBER, 12), Rect2(inner.position, Vector2(maxf(24.0, inner.size.x * clampf(_fill, 0.0, 1.0)), 24)))
	else:
		var wide := inner.size.x * 0.28
		var x := (inner.size.x - wide) * (0.5 - 0.5 * cos(_age * 2.6))
		_bar.draw_style_box(_plate(AMBER, 12), Rect2(inner.position + Vector2(x, 0), Vector2(wide, 24)))
