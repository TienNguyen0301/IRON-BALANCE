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
	if Updater.apk_url != "" and not Updater.told:
		Updater.told = true
		var v := _popup()
		v.add_child(UiKit.center(UiKit.label("Có bản cài mới", 60, UiKit.AMBER, true)))
		v.add_child(UiKit.center(UiKit.label("Bản này thay đổi lớn nên cần tải APK. Cài đè lên bản đang có, không phải gỡ, tiến trình vẫn còn.", 42)))
		v.add_child(UiKit.button("Tải về", func() -> void: OS.shell_open(Updater.apk_url), true, "forward"))
		v.add_child(UiKit.button("Để sau", _close_pop, false, "close"))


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
	var back_plate := ColorRect.new()
	back_plate.color = Color(UiKit.INK, 0.93)
	back_plate.set_anchors_preset(PRESET_TOP_WIDE)
	back_plate.offset_bottom = top + 158
	_root.add_child(back_plate)
	var trim := UiKit.panel("topbar")
	trim.set_anchors_preset(PRESET_TOP_WIDE)
	trim.offset_left = -6
	trim.offset_right = 6
	trim.offset_top = top + 146
	trim.offset_bottom = top + 184
	_root.add_child(trim)
	var b := UiKit.round_button("back", show_screen.bind(to))
	b.position = Vector2(20, top + 18)
	_root.add_child(b)
	var l := UiKit.label(title, 42, UiKit.BONE, true)
	l.position = Vector2(152, top + 48)
	_root.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.set_anchors_preset(PRESET_TOP_RIGHT)
	row.offset_left = -560
	row.offset_right = -20
	row.offset_top = top + 36
	row.offset_bottom = top + 114
	for p: Array in [["icon_iron", str(Progress.iron)], ["icon_star", "%d/%d" % [Progress.total_stars(), GameData.LEVEL_COUNT * 3]]]:
		var pill := UiKit.panel("pill")
		pill.custom_minimum_size = Vector2(224, 78)
		row.add_child(pill)
		var in_pill := HBoxContainer.new()
		in_pill.alignment = BoxContainer.ALIGNMENT_CENTER
		in_pill.add_theme_constant_override("separation", 4)
		pill.add_child(in_pill)
		in_pill.add_child(UiKit.icon(p[0], 44))
		var n := UiKit.label(p[1], 32, UiKit.BONE, true)
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.size_flags_vertical = SIZE_FILL
		in_pill.add_child(n)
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
	var box := UiKit.panel("window")
	box.mouse_filter = MOUSE_FILTER_STOP
	box.custom_minimum_size.x = 980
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
	logo.custom_minimum_size = Vector2(0, 500)
	v.add_child(logo)
	_space(v)
	var next := _next_level()
	v.add_child(UiKit.button("CHƠI THỬ: BÚA XÍCH", _flail, true, "play"))
	(v.get_child(-1) as Button).custom_minimum_size.y = 160
	v.add_child(UiKit.button("Thử: Thủ thành", _trial, false, "play"))
	v.add_child(UiKit.button("Bản cũ  ·  Màn %d" % next, _open_level.bind(next), false, "play"))
	v.add_child(UiKit.button("Bản đồ chiến dịch", show_screen.bind("map"), false, "map"))
	v.add_child(UiKit.button("Xưởng của An", show_screen.bind("workshop"), false, "tools"))
	v.add_child(UiKit.button("Tùy chọn", show_screen.bind("settings"), false, "gear"))
	v.add_child(UiKit.center(UiKit.label("Mượn sức nặng của địch để đánh chính chúng", 36, UiKit.MUTED)))


func _flail() -> void:
	_popup().add_child(UiKit.center(UiKit.label("Đang ra sân…", 60, UiKit.AMBER, true)))
	for k in 2:                          # cho chu hien len roi moi tai canh
		await get_tree().process_frame
	get_tree().change_scene_to_file("res://game/flail/flail.tscn")


## Ba man choi thu cua che do Thu Thanh, chon man nao cung duoc.
func _trial() -> void:
	var v := _popup()
	v.add_child(UiKit.center(UiKit.label("Thủ thành", 64, UiKit.AMBER, true)))
	v.add_child(UiKit.center(UiKit.label("Kéo bẫy lên bệ, ghép hai cái giống nhau, kéo ná ném lính địch vào nhau.", 40)))
	var levels: Array = GameData._read("res://data/siege.json").levels
	for i in levels.size():
		var done := "siege_won_%d" % (i + 1) in Progress.seen
		v.add_child(UiKit.button("Màn %d: %s%s" % [i + 1, levels[i].title, " (xong)" if done else ""], func() -> void:
			_close_pop()
			_popup().add_child(UiKit.center(UiKit.label("Đang vào thành…", 60, UiKit.AMBER, true)))
			for k in 2:                      # cho chu hien len roi moi tai canh
				await get_tree().process_frame
			(load("res://game/siege/siege.gd") as GDScript).current = i + 1
			get_tree().change_scene_to_file("res://game/siege/siege.tscn"), not done, "play"))
	v.add_child(UiKit.button("Để sau", _close_pop, false, "close"))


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
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.disabled = not open
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(state, UiKit.kit("sign" if open else "sign_locked", 0.0, Color(0.75, 0.75, 0.75) if state == "pressed" else Color.WHITE))
		b.pressed.connect(func() -> void:
			Sfx.play("tap")
			_chapter = c
			show_screen("chapter"))
		b.anchor_left = 0.12
		b.anchor_right = 0.88
		b.anchor_top = [0.80, 0.50, 0.19][c]
		b.anchor_bottom = b.anchor_top
		b.offset_top = -100
		b.offset_bottom = 263
		_root.add_child(b)
		var v := VBoxContainer.new()
		v.set_anchors_preset(PRESET_FULL_RECT)
		v.offset_top = 150
		v.offset_bottom = -42
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 0)
		v.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(v)
		v.add_child(UiKit.center(UiKit.label("CHƯƠNG " + ROMAN[c], 32, UiKit.TEAL if open else UiKit.MUTED, true)))
		v.add_child(UiKit.center(UiKit.label(GameData.CHAPTERS[c], 46, UiKit.BONE if open else UiKit.MUTED, true)))
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 8)
		row.add_child(UiKit.icon("icon_star" if open else "kit/sym_lock", 44))
		row.add_child(UiKit.label("%d / 30" % got if open else "Qua màn %d để mở" % (c * 10), 32, UiKit.AMBER if open else UiKit.MUTED, true))
		v.add_child(row)
		if open and c == GameData.chapter(_next_level()):
			var p := UiKit.pointer(84)
			p.set_anchors_and_offsets_preset(PRESET_CENTER_TOP, PRESET_MODE_KEEP_SIZE)
			p.offset_top = -34
			p.offset_bottom = 50
			b.add_child(p)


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
		var got := Progress.stars_of(n)
		var id := "node_locked" if not open else "node_done" if got > 0 else "node_next"
		if boss:
			id = "node_boss" if open else "node_boss_locked"
		var pic := UiKit.sheet(id)
		var k := size / 262.0
		var axis := 166.0 if boss else 132.0           # tam vong tron trong tranh, sung va o khoa nam ngoai vong
		var b := TextureButton.new()
		b.texture_normal = pic
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.size = pic.get_size() * k
		b.position = _chapter_point(i) - Vector2(b.size.x * 0.5, axis * k)
		b.disabled = not open
		b.button_down.connect(func() -> void: b.modulate = Color(0.75, 0.75, 0.75))
		b.button_up.connect(func() -> void: b.modulate = Color.WHITE)
		b.pressed.connect(func() -> void:
			Sfx.play("tap")
			_open_level(n))
		_root.add_child(b)
		b.draw.connect(func() -> void:
			var f := UiKit.bold()
			var at := Vector2(0, axis * k + 23)
			b.draw_string_outline(f, at, str(n), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 64, 14, UiKit.INK)
			b.draw_string(f, at, str(n), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 64, UiKit.BONE if open else UiKit.MUTED)
			if open:
				for j in 3:
					UiKit.star(b, Vector2(b.size.x * 0.5 + (j - 1) * 52, axis * k + size * 0.5 + 4), 25, j < got))
		if n == _next_level() and open:
			var p := UiKit.pointer(84)
			p.position = Vector2(b.size.x * 0.5 - 42, -78)
			b.add_child(p)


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
		var id: String = m.get("trap", "hammer")
		traps.append(["trap_" + id, BattleSim.TRAPS[id].name])
	var foes := []
	for w: Array in level.waves:
		for g: Dictionary in w:
			var f := ["foe_" + String(types[g.type].model).get_file(), types[g.type].name]
			if f not in foes:
				foes.append(f)
	for r: Array in [["Bẫy của bạn", traps], ["Địch sẽ tới", foes]]:
		v.add_child(UiKit.label(r[0], 34, UiKit.TEAL, true))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 12)
		row.add_theme_constant_override("v_separation", 8)
		for it: Array in r[1]:
			var c := VBoxContainer.new()
			c.add_theme_constant_override("separation", 2)
			var pic := UiKit.slot(it[0], 150)
			pic.size_flags_horizontal = SIZE_SHRINK_CENTER
			c.add_child(pic)
			var t := UiKit.center(UiKit.label(it[1], 32))
			t.custom_minimum_size.x = 176
			c.add_child(t)
			row.add_child(c)
		v.add_child(row)
	var goal := HBoxContainer.new()
	goal.add_theme_constant_override("separation", 14)
	goal.add_child(UiKit.icon("icon_star", 52))
	var gt := UiKit.label("Sao phụ: " + level.goal.text, 34)
	gt.size_flags_horizontal = SIZE_EXPAND_FILL
	gt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.add_child(gt)
	v.add_child(goal)
	v.add_child(UiKit.button("VÀO TRẬN", func() -> void:
		Progress.current_level = n
		get_tree().change_scene_to_file(BATTLE), true, "play"))
	v.add_child(UiKit.button("Đóng", _close_pop, false, "close"))


# --- xuong
func _workshop() -> void:
	_root.add_child(UiKit.picture("bg_workshop", 0.15))
	_header("Xưởng", "home")
	var v := _column(210, 18)
	_space(v)
	for id: String in Workshop.UPGRADES:
		v.add_child(_upgrade_row(id))
	var plans := UiKit.panel("hint")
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
		var pic := UiKit.slot("trap_" + p[0] if open else "sym_lock", 148, not open)
		pic.size_flags_horizontal = SIZE_SHRINK_CENTER
		c.add_child(pic)
		var t := UiKit.center(UiKit.label(BattleSim.TRAPS[p[0]].name if open else "Qua màn %d" % p[1], 32, UiKit.BONE if open else UiKit.MUTED))
		t.custom_minimum_size = Vector2(200, 84)
		c.add_child(t)
		row.add_child(c)


func _upgrade_row(id: String) -> Control:
	var d: Dictionary = Workshop.UPGRADES[id]
	var level := int(Progress.workshop.get(id, 0))
	var price := Workshop.price(id, level)
	var box := UiKit.panel("row")
	box.custom_minimum_size.y = 190
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	box.add_child(row)
	row.add_child(UiKit.icon("icon_" + d.icon, 108))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(v)
	v.add_child(UiKit.label(d.name, 40, UiKit.BONE, true))
	var t := UiKit.label(d.text, 32, UiKit.MUTED)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var pips := Control.new()
	pips.custom_minimum_size.y = 40
	pips.draw.connect(func() -> void:
		for i in Workshop.PRICES.size():
			pips.draw_texture_rect(UiKit.sheet("pip_on" if i < level else "pip_off"), Rect2(i * 84, 6, 78, 35), false))
	v.add_child(pips)
	var b := UiKit.button("Tối đa" if price < 0 else str(price), func() -> void:
		if Progress.buy(id):
			Sfx.play("repair")
			show_screen("workshop"), price >= 0 and Progress.iron >= price)
	b.custom_minimum_size = Vector2(218, 112)
	b.add_theme_font_size_override("font_size", 36)
	if price >= 0:
		b.icon = UiKit.tex("icon_iron")
		b.add_theme_constant_override("icon_max_width", 56)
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
	for o: Array in [["music", "Nhạc nền", "music"], ["sound", "Âm thanh", "sound"], ["shake", "Rung và lắc màn hình", "vibrate"]]:
		v.add_child(UiKit.switch_row(o[2], o[1], func() -> bool: return Progress.get(o[0]), func() -> void:
			Progress.set(o[0], not Progress.get(o[0]))
			Progress.save()
			Sfx.refresh_music()))
	v.add_child(UiKit.button("Xem lại cốt truyện", func() -> void:
		Progress.seen.clear()
		Progress.save()
		var pv := _popup()
		pv.add_child(UiKit.center(UiKit.label("Các cảnh truyện sẽ hiện lại khi bạn vào màn.", 42)))
		pv.add_child(UiKit.button("Đóng", _close_pop, true)), false, "book"))
	_space(v)
	v.add_child(UiKit.center(UiKit.label("IRON BALANCE\nPhiên bản %s\nTiến trình lưu trên máy này.\nKhông có mạng vẫn chơi được.\nCó mạng thì tự tải bản mới khi mở." % Updater.label(), 34, UiKit.MUTED)))
