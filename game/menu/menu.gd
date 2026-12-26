extends Control
## Cac man hinh ngoai tran: sanh, ban do chien dich, chuong, xuong, tuy chon.

const BATTLE := "res://game/battle/battle.tscn"
const NODES := [Vector2(0.24, 0.0), Vector2(0.52, 0.09), Vector2(0.78, 0.19), Vector2(0.52, 0.30), Vector2(0.24, 0.42), Vector2(0.50, 0.52), Vector2(0.78, 0.61), Vector2(0.52, 0.72), Vector2(0.24, 0.83), Vector2(0.55, 0.96)]
const ROMAN := ["I", "II", "III"]

var screen := ""
var _chapter := 0
var _root: Control
var _pop: Control


func _ready() -> void:
	Sfx.music("menu")
	_chapter = GameData.chapter(Progress.current_level)
	show_screen(Progress.open_screen)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and (event as InputEventKey).keycode == KEY_ESCAPE:
		back()


func back() -> void:
	if _pop:
		_close_pop()
	elif screen == "home":
		get_tree().quit()
	else:
		show_screen("map" if screen == "chapter" else "home")


func show_screen(id: String) -> void:
	_close_pop()
	if _root:
		_root.queue_free()
	screen = id
	Progress.open_screen = id
	_root = Control.new()
	_root.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_root)
	call({"home": "_home", "map": "_map", "chapter": "_chapter_screen", "workshop": "_workshop", "settings": "_settings"}[id])


# --- khung chung
func _column(top: float, sep := 24) -> VBoxContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(PRESET_FULL_RECT)
	m.mouse_filter = MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 48)
	m.add_theme_constant_override("margin_top", int(top + UiKit.safe_top(self)))
	_root.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	m.add_child(v)
	return v


func _space(v: Container) -> void:
	var c := Control.new()
	c.size_flags_vertical = SIZE_EXPAND_FILL
	c.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(c)


## Thanh tren: nut lui, ten man hinh, Sat va sao.
func _header(title: String, to: String) -> void:
	var top := UiKit.safe_top(self)
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, 0.88), 0))
	bar.set_anchors_preset(PRESET_TOP_WIDE)
	bar.offset_bottom = top + 176
	_root.add_child(bar)
	if to != "":
		var b := UiKit.button("‹", show_screen.bind(to))
		b.add_theme_font_size_override("font_size", 70)
		b.position = Vector2(28, top + 28)
		b.size = Vector2(120, 120)
		_root.add_child(b)
	var l := UiKit.label(title, 50, UiKit.BONE, true)
	l.position = Vector2(176 if to != "" else 40, top + 54)
	_root.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.set_anchors_preset(PRESET_TOP_RIGHT)
	row.offset_left = -480
	row.offset_right = -36
	row.offset_top = top + 48
	row.offset_bottom = top + 128
	for p: Array in [["icon_iron", str(Progress.iron)], ["icon_star", "%d/%d" % [Progress.total_stars(), GameData.LEVEL_COUNT * 3]]]:
		row.add_child(UiKit.icon(p[0], 70))
		var n := UiKit.label(p[1], 42, UiKit.AMBER, true)
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.size_flags_vertical = SIZE_FILL
		row.add_child(n)
	_root.add_child(row)


func _close_pop() -> void:
	if _pop:
		_pop.queue_free()
		_pop = null


func _popup() -> VBoxContainer:
	_close_pop()
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.03, 0.04, 0.75)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_close_pop())
	add_child(shade)
	_pop = shade
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	center.mouse_filter = MOUSE_FILTER_IGNORE
	shade.add_child(center)
	var box := PanelContainer.new()
	box.custom_minimum_size.x = 920
	box.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, 0.97), 30, 6, UiKit.AMBER.darkened(0.35)))
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 24)
	box.add_child(v)
	return v


# --- sanh
func _home() -> void:
	_root.add_child(UiKit.picture("bg_menu"))
	var v := _column(70)
	var logo := UiKit.icon("logo", 0)
	logo.custom_minimum_size = Vector2(0, 560)
	v.add_child(logo)
	_space(v)
	var next := _next_level()
	v.add_child(UiKit.button("CHƠI  ·  Màn %d" % next, _open_level.bind(next), true))
	(v.get_child(-1) as Button).custom_minimum_size.y = 160
	v.add_child(UiKit.button("Bản đồ chiến dịch", show_screen.bind("map")))
	v.add_child(UiKit.button("Xưởng của An", show_screen.bind("workshop")))
	v.add_child(UiKit.button("Tùy chọn", show_screen.bind("settings")))
	v.add_child(UiKit.center(UiKit.label("Mượn sức nặng của địch để đánh chính chúng", 36, UiKit.MUTED)))


func _next_level() -> int:
	for n in range(1, GameData.LEVEL_COUNT + 1):
		if Progress.stars_of(n) == 0:
			return n
	return GameData.LEVEL_COUNT


# --- ban do: ba vung ung voi ba chuong, tu duoi len
func _map() -> void:
	_root.add_child(UiKit.picture("bg_map"))
	_header("Bản đồ", "home")
	for c in 3:
		var open := Progress.unlocked(c * 10 + 1)
		var got := 0
		for n in range(c * 10 + 1, c * 10 + 11):
			got += Progress.stars_of(n)
		var text := "Chương %s · %s\n%d / 30 sao" % [ROMAN[c], GameData.CHAPTERS[c], got] if open else "Chương %s · %s\nQua màn %d để mở" % [ROMAN[c], GameData.CHAPTERS[c], c * 10]
		var b := UiKit.button(text, func() -> void:
			_chapter = c
			show_screen("chapter"), open and c == GameData.chapter(_next_level()))
		b.disabled = not open
		b.add_theme_font_size_override("font_size", 44)
		b.anchor_left = 0.13
		b.anchor_right = 0.87
		b.anchor_top = [0.80, 0.50, 0.17][c]
		b.anchor_bottom = b.anchor_top
		b.offset_bottom = 196
		_root.add_child(b)


# --- mot chuong: 10 nut tren duong ngoan ngoeo, di tu duoi len
func _chapter_point(i: int) -> Vector2:
	var s := get_viewport_rect().size
	var top := UiKit.safe_top(self) + 300.0
	return Vector2(s.x * NODES[i].x, lerpf(s.y - 210.0, top, NODES[i].y))


func _chapter_path() -> Control:
	var c := Control.new()
	c.set_anchors_preset(PRESET_FULL_RECT)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		for i in 9:
			var on := Progress.stars_of(_chapter * 10 + i + 1) > 0
			c.draw_dashed_line(_chapter_point(i), _chapter_point(i + 1), Color(UiKit.TEAL if on else UiKit.BONE, 0.95 if on else 0.4), 12.0, 30.0))
	return c


func _chapter_screen() -> void:
	_root.add_child(UiKit.picture("bg_chapter_%d" % (_chapter + 1), 0.45))
	_root.add_child(_chapter_path())
	_header("%s · %s" % [ROMAN[_chapter], GameData.CHAPTERS[_chapter]], "map")
	for i in 10:
		var n := _chapter * 10 + i + 1
		var open := Progress.unlocked(n)
		var boss := n % 5 == 0
		var size := 196.0 if boss else 164.0
		var b := TextureButton.new()
		b.texture_normal = UiKit.tex("round")
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.size = Vector2.ONE * size
		b.position = _chapter_point(i) - b.size * 0.5
		b.disabled = not open
		b.modulate = Color.WHITE if open else Color(0.5, 0.5, 0.55)
		b.pressed.connect(func() -> void:
			Sfx.play("tap")
			_open_level(n))
		_root.add_child(b)
		var got := Progress.stars_of(n)
		b.draw.connect(func() -> void:
			var f := UiKit.bold()
			b.draw_string(f, Vector2(0, size * 0.5 + 24), str(n), HORIZONTAL_ALIGNMENT_CENTER, size, 68, UiKit.AMBER if open and got == 0 else UiKit.BONE)
			if boss:
				b.draw_string_outline(f, Vector2(0, -8), "TRÙM", HORIZONTAL_ALIGNMENT_CENTER, size, 36, 14, UiKit.INK)
				b.draw_string(f, Vector2(0, -8), "TRÙM", HORIZONTAL_ALIGNMENT_CENTER, size, 36, UiKit.RED.lightened(0.2))
			if open:
				for k in 3:
					UiKit.star(b, Vector2(size * 0.5 + (k - 1) * 52, size - 2), 24, k < got))


func _open_level(n: int) -> void:
	var level := GameData.level(n)
	var types := GameData.enemies()
	var v := _popup()
	v.add_child(UiKit.center(UiKit.label("MÀN %d" % n, 40, UiKit.MUTED, true)))
	v.add_child(UiKit.center(UiKit.label(level.title, 66, UiKit.AMBER, true)))
	var got := Progress.stars_of(n)
	var stars := Control.new()
	stars.custom_minimum_size.y = 96
	stars.draw.connect(func() -> void:
		for k in 3:
			UiKit.star(stars, Vector2(stars.size.x * 0.5 + (k - 1) * 110, 48), 44, k < got))
	v.add_child(stars)
	var traps := []
	for m: Dictionary in level.get("machines", [{}]):
		traps.append(BattleSim.TRAPS[m.get("trap", "hammer")].name)
	var foes := []
	for w: Array in level.waves:
		for g: Dictionary in w:
			if types[g.type].name not in foes:
				foes.append(types[g.type].name)
	for r: Array in [["Bẫy", ", ".join(traps)], ["Địch", ", ".join(foes)], ["Sao phụ", level.goal.text]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 20)
		var k := UiKit.label(r[0], 38, UiKit.TEAL, true)
		k.custom_minimum_size.x = 170
		k.size_flags_vertical = SIZE_SHRINK_BEGIN
		row.add_child(k)
		var t := UiKit.label(r[1], 38)
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(t)
		v.add_child(row)
	v.add_child(UiKit.button("VÀO TRẬN", func() -> void:
		Progress.current_level = n
		get_tree().change_scene_to_file(BATTLE), true))
	v.add_child(UiKit.button("Đóng", _close_pop))


# --- xuong
func _workshop() -> void:
	_root.add_child(UiKit.picture("bg_workshop", 0.15))
	_header("Xưởng", "home")
	var v := _column(210, 18)
	_space(v)
	for id: String in Workshop.UPGRADES:
		v.add_child(_upgrade_row(id))
	var plans := PanelContainer.new()
	plans.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, 0.92), 24, 4, UiKit.TEAL.darkened(0.4)))
	v.add_child(plans)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	plans.add_child(pv)
	pv.add_child(UiKit.label("Bản vẽ của cha", 42, UiKit.TEAL, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	pv.add_child(row)
	for p: Array in Workshop.BLUEPRINTS:
		var open: bool = p[1] == 0 or Progress.stars_of(p[1]) > 0
		var c := VBoxContainer.new()
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		var pic := UiKit.icon("icon_blueprint", 104)
		pic.modulate = Color.WHITE if open else Color(0.35, 0.35, 0.4)
		c.add_child(pic)
		var t := UiKit.center(UiKit.label(BattleSim.TRAPS[p[0]].name if open else "Qua màn %d" % p[1], 30, UiKit.BONE if open else UiKit.MUTED))
		t.custom_minimum_size = Vector2(200, 84)
		c.add_child(t)
		row.add_child(c)


func _upgrade_row(id: String) -> Control:
	var d: Dictionary = Workshop.UPGRADES[id]
	var level := int(Progress.workshop.get(id, 0))
	var price := Workshop.price(id, level)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, 0.92), 24, 4, UiKit.IRON_LIGHT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	row.add_child(UiKit.icon("icon_" + d.icon, 140))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(v)
	v.add_child(UiKit.label(d.name, 44, UiKit.BONE, true))
	var t := UiKit.label(d.text, 32, UiKit.MUTED)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var pips := Control.new()
	pips.custom_minimum_size.y = 26
	pips.draw.connect(func() -> void:
		for i in Workshop.PRICES.size():
			pips.draw_style_box(UiKit.box(UiKit.TEAL if i < level else UiKit.IRON_LIGHT, 6), Rect2(i * 66, 6, 56, 18)))
	v.add_child(pips)
	var b := UiKit.button("Tối đa" if price < 0 else "%d Sắt" % price, func() -> void:
		if Progress.buy(id):
			Sfx.play("repair")
			show_screen("workshop"), price >= 0 and Progress.iron >= price)
	b.custom_minimum_size = Vector2(250, 116)
	b.add_theme_font_size_override("font_size", 38)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.disabled = price < 0 or Progress.iron < price
	b.name = "Buy_" + id
	row.add_child(b)
	return box


# --- tuy chon
func _settings() -> void:
	_root.add_child(UiKit.picture("bg_menu", 0.35))
	_header("Tùy chọn", "home")
	var v := _column(320, 30)
	for o: Array in [["music", "Nhạc nền"], ["sound", "Âm thanh"], ["shake", "Rung và lắc màn hình"]]:
		var b := UiKit.button("", func() -> void: pass)
		var refresh := func() -> void: b.text = "%s:  %s" % [o[1], "BẬT" if Progress.get(o[0]) else "TẮT"]
		refresh.call()
		b.pressed.connect(func() -> void:
			Progress.set(o[0], not Progress.get(o[0]))
			Progress.save()
			Sfx.refresh_music()
			refresh.call())
		v.add_child(b)
	v.add_child(UiKit.button("Xem lại cốt truyện", func() -> void:
		Progress.seen.clear()
		Progress.save()
		var pv := _popup()
		pv.add_child(UiKit.center(UiKit.label("Các cảnh truyện sẽ hiện lại khi bạn vào màn.", 42)))
		pv.add_child(UiKit.button("Đóng", _close_pop, true))))
	_space(v)
	v.add_child(UiKit.center(UiKit.label("IRON BALANCE\nTiến trình lưu trên máy này, chơi không cần mạng.", 34, UiKit.MUTED)))
