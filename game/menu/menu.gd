extends Control
## Cac man hinh ngoai tran: sanh, ban do, vung, xuong, tuy chon. Cho, lo trinh, nhiem vu, di vat nam o pages.gd.

const FLAIL := "res://game/flail/flail.tscn"
const Campaign := preload("res://game/flail/campaign.gd")
const View := preload("res://game/flail/flail_view.gd")
const Meta := preload("res://game/flail/meta.gd")
const Pages := preload("res://game/menu/pages.gd")
const Stage := preload("res://game/menu/stage.gd")
const Vault := preload("res://game/menu/vault.gd")
const Arena := preload("res://game/menu/arena.gd")
const Modes := preload("res://game/flail/modes.gd")
const Shop := preload("res://game/flail/shop.gd")
const Lobby := preload("res://game/menu/lobby.gd")
const Fly := preload("res://game/menu/fly.gd")
const SPOTS := [Vector2(0.50, 0.83), Vector2(0.52, 0.66), Vector2(0.47, 0.51), Vector2(0.53, 0.37), Vector2(0.47, 0.235), Vector2(0.52, 0.10)]

var screen := ""
var _region := 0
var _take: Array[String] = []            ## do dung mot lan da chon cho tran sap vao
var pages := Pages.new(self)
var vault := Vault.new(self)
var arena := Arena.new(self)
var lobby := Lobby.new(self)
var fly := Fly.new()
var spots := {}                          ## vat pham -> o se bay vao, tung man hinh tu dien
var pending := {}                        ## dang bay, chua cong vao so tren thanh
var _coins := {}                         ## "iron", "gems" -> chu so tren thanh
var _hard := false                       ## ban do vung dang xem o che do Kho
var _root: Control
var _pop: Control


func _ready() -> void:
	Sfx.music("menu")
	_region = Campaign.region(maxi(1, (load("res://game/flail/flail.gd") as GDScript).current))
	_hard = (load("res://game/flail/flail.gd") as GDScript).hard
	add_child(fly)
	var late := Shop.resume()
	show_screen(Progress.open_screen)
	if not Meta.carry.is_empty():        # vua danh xong: do kiem duoc bay vao thanh
		var got: Dictionary = Meta.carry
		Meta.carry = {}
		_hold(got)
		_launch.call_deferred(got, {})
	if late > 0:
		_popup().add_child(UiKit.center(UiKit.label("Đã giao %d gói bạn mua lần trước." % late, 48, UiKit.AMBER, true)))
	if Updater.apk_url != "" and not Updater.told:
		Updater.told = true
		var v := _popup()
		v.add_child(UiKit.center(UiKit.label("Có bản cài mới", 60, UiKit.AMBER, true)))
		v.add_child(UiKit.center(UiKit.label("Bản này thay đổi lớn nên cần tải APK. Cài đè lên bản đang có, không phải gỡ, tiến trình vẫn còn.", 42)))
		v.add_child(UiKit.button("Tải về", func() -> void: OS.shell_open(Updater.apk_url), true))
		v.add_child(UiKit.button("Để sau", _close_pop, false))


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
	spots.clear()
	_coins.clear()
	Progress.open_screen = id
	_root = Control.new()
	_root.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_root)
	move_child(fly, -1)
	match id:
		"home": _home()
		"map": _map()
		"chapter": _chapter_screen()
		"workshop": _workshop()
		"settings": _settings()
		"market": pages.market()
		"road": pages.road()
		"quests": pages.quests()
		"relics": pages.relics()
		"offers": vault.offers()
		"treasury": vault.treasury()
		"crew": vault.crew()
		"modes": arena.modes()
		"arena": arena.duel()
		"board": arena.board()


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


## Thanh tren: nut lui, ten man hinh, Sat va Pha Le.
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
	var row := _purse(210)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.set_anchors_preset(PRESET_TOP_RIGHT)
	row.offset_left = -560
	row.offset_right = -20
	row.offset_top = top + 36
	row.offset_bottom = top + 114
	_root.add_child(row)


func _close_pop() -> void:
	if _pop:
		if _pop.has_meta("gift"):        # dong bang nhan qua thi qua bay di
			var from := {}
			for k: String in _pop.get_meta("from"):
				var n: Control = _pop.get_meta("from")[k]
				from[k] = n.get_global_rect().get_center()
			_launch.call_deferred(_pop.get_meta("gift"), from)
		_pop.queue_free()
		_pop = null


## So tren thanh chua cong phan sap bay toi.
func _hold(what: Dictionary) -> void:
	for k: String in ["iron", "gems"]:
		if int(what.get(k, 0)) > 0:
			pending[k] = int(pending.get(k, 0)) + int(what[k])
	_count_coins()


func _count_coins() -> void:
	for k: String in _coins:
		var have := Progress.iron if k == "iron" else Meta.gems()
		(_coins[k] as Label).text = str(maxi(0, have - int(pending.get(k, 0)))) + (" +" if k == "gems" else "")


## Cho tung mon bay vao o cua no; `from`: cho xuat phat cua tung mon, thieu thi tu giua man hinh.
func _launch(what: Dictionary, from: Dictionary) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var mid := get_viewport_rect().size * Vector2(0.5, 0.52)
	for k: String in what:
		var many := typeof(what[k]) in [TYPE_INT, TYPE_FLOAT]
		if many and int(what[k]) <= 0:
			continue
		var n := clampi(int(what[k]) / (12 if k == "iron" else 2), 3, 12) if k in ["iron", "gems", "xp"] else mini(4, int(what[k])) if many else 1
		var to: Control = spots.get(k, spots.get({"outfit": "hero", "arm": "core"}.get(k, "bag")))
		var left := {"n": int(what[k])} if many else {"n": 0}
		fly.send(UiKit.tex(Meta.picture(k, what[k])), n, from.get(k, mid), to, func(i: int, all: int) -> void:
			if k in ["iron", "gems"]:
				var part: int = left.n / (all - i)
				left.n -= part
				pending[k] = maxi(0, int(pending.get(k, 0)) - part)
				_count_coins())


func _popup() -> VBoxContainer:
	_close_pop()
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.03, 0.04, 0.75)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_close_pop())
	add_child(shade)
	move_child(fly, -1)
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
	_hard = false
	vault.look_hero = ""
	vault.look_outfit = "-"
	lobby.home()


func _place(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size
	_root.add_child(c)


## Hang tren cung cua sanh: cap va kinh nghiem (bam vao mo lo trinh), Sat, Pha Le, tuy chon.
func _player_bar(top: float) -> void:
	var at := Meta.road()
	var b := Button.new()
	b.name = "Road"
	b.focus_mode = FOCUS_NONE
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiKit.box(Color(UiKit.INK, 0.9 if state != "pressed" else 1.0), 26, 4, Color(UiKit.TEAL, 0.8)))
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		show_screen("road"))
	_place(b, Rect2(20, top + 20, 390, 116))
	var cup := UiKit.icon("relic/trophy", 84)
	cup.position = Vector2(14, 16)
	b.add_child(cup)
	var l := UiKit.label("Cấp %d" % at[0], 38, UiKit.TEAL, true)
	l.position = Vector2(112, 8)
	b.add_child(l)
	var bar: Control = pages.meter(float(at[1]) / at[2])
	bar.position = Vector2(112, 68)
	bar.size = Vector2(254, 26)
	b.add_child(bar)
	dot(b, Meta.road_ready())
	spots["xp"] = b
	var row := _purse(196)
	row.set_anchors_preset(PRESET_TOP_LEFT)
	row.position = Vector2(424, top + 39)
	_root.add_child(row)
	var gear := UiKit.round_button("gear", show_screen.bind("settings"), 116)
	gear.position = Vector2(get_viewport_rect().size.x - 136, top + 20)
	_root.add_child(gear)
	gear.size = Vector2(116, 116)


func _purse(wide: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for p: Array in [["icon_iron", str(Progress.iron)], ["relic/gem", str(Meta.gems())]]:
		var pill := UiKit.panel("pill")
		pill.custom_minimum_size = Vector2(wide, 78)
		row.add_child(pill)
		var in_pill := HBoxContainer.new()
		in_pill.alignment = BoxContainer.ALIGNMENT_CENTER
		in_pill.add_theme_constant_override("separation", 4)
		pill.add_child(in_pill)
		in_pill.add_child(UiKit.icon(p[0], 44))
		var n := UiKit.label(p[1], 32, UiKit.BONE, true)
		var kind := "iron" if p[0] == "icon_iron" else "gems"
		spots[kind] = pill
		_coins[kind] = n
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.size_flags_vertical = SIZE_FILL
		in_pill.add_child(n)
		if p[0] == "relic/gem":              # bam vao Pha Le la toi Kho bau
			n.text += " +"
			n.add_theme_color_override("font_color", UiKit.TEAL)
			pill.mouse_filter = MOUSE_FILTER_STOP
			pill.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.pressed and screen != "treasury":
					Sfx.play("tap")
					show_screen("treasury"))
	_count_coins()
	return row


## Cham do kem so viec dang cho.
func dot(on: Control, n: int) -> void:
	if n <= 0:
		return
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.set_anchors_preset(PRESET_TOP_RIGHT)
	c.draw.connect(func() -> void:
		c.draw_circle(Vector2(-22, 20), 27, UiKit.INK)
		c.draw_circle(Vector2(-22, 20), 22, UiKit.RED)
		c.draw_string(UiKit.bold(), Vector2(-44, 32), str(n), HORIZONTAL_ALIGNMENT_CENTER, 44, 32, Color.WHITE))
	on.add_child(c)


## Nhan nho o goc tren cua mot nut.
func badge(on: Control, text: String, tone: Color) -> void:
	var l := UiKit.center(UiKit.label(text, 26, UiKit.INK, true))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var s := UiKit.box(tone, 14)
	s.set_content_margin_all(6)
	l.add_theme_stylebox_override("normal", s)
	l.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	l.offset_left = 40
	l.offset_right = -40
	l.offset_top = 6
	on.add_child(l)


## Trang cuon duoc duoi thanh tren; `fixed` la phan dung yen o dau trang.
func _scroll(fixed: Control = null) -> VBoxContainer:
	var v := _column(206, 20)
	if fixed:
		v.add_child(fixed)
	var s := ScrollContainer.new()
	s.size_flags_vertical = SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.scroll_deadzone = 20
	v.add_child(s)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 18)
	s.add_child(list)
	list.child_entered_tree.connect(func(n: Node) -> void: _let_through.call_deferred(n))
	return list


## Nut trong trang cuon phai cho ngon tay keo xuyen qua, neu khong dat tay len nut la khong cuon duoc.
func _let_through(n: Node) -> void:
	if not is_instance_valid(n):
		return
	for c: Node in [n] + n.find_children("*", "Control", true, false):
		if (c as Control).mouse_filter == MOUSE_FILTER_STOP:
			(c as Control).mouse_filter = MOUSE_FILTER_PASS


## Vao tran: man n, hoac 0 la vo tan.
func _play(n: int, mode := "") -> void:
	_popup().add_child(UiKit.center(UiKit.label("Đang ra sân…", 60, UiKit.AMBER, true)))
	for k in 2:                          # cho chu hien len roi moi tai canh
		await get_tree().process_frame
	var flail := load("res://game/flail/flail.gd") as GDScript
	flail.current = n
	flail.hard = _hard and n > 0
	flail.mode = mode
	if mode != "":
		_take.clear()
	flail.take = _take.duplicate()
	get_tree().change_scene_to_file(FLAIL)


func _next_level() -> int:
	for n in range(1, Campaign.COUNT + 1):
		if Progress.war_stars(n) == 0:
			return n
	return Campaign.COUNT


# --- ban do: sau vung di tu cong lang len toi long lo
func _map() -> void:
	var top := UiKit.safe_top(self) + 158.0
	var pic := UiKit.picture("bg_world_map")
	pic.offset_top = top
	_root.add_child(pic)
	var size := get_viewport_rect().size
	_header("Bản đồ", "home")
	var here := Campaign.region(_next_level())
	for r in Campaign.REGIONS.size():
		var d: Dictionary = Campaign.REGIONS[r]
		var open := Progress.war_open(r * 5 + 1)
		var b := Button.new()
		b.name = "Region_%d" % r
		b.focus_mode = FOCUS_NONE
		b.disabled = not open
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var f := UiKit.box(Color(UiKit.INK, 0.90 if state != "pressed" else 1.0), 40, 5, Color(d.tone if open else UiKit.MUTED, 1.0 if r == here else 0.7))
			b.add_theme_stylebox_override(state, f)
		b.pressed.connect(func() -> void:
			Sfx.play("tap")
			_region = r
			show_screen("chapter"))
		var y: float = top + (size.y - top) * SPOTS[r].y
		_place(b, Rect2(size.x * SPOTS[r].x - 270, y - 76, 540, 152))
		var node := UiKit.icon("kit/" + ("node_locked" if not open else "node_done" if Progress.war_stars(r * 5 + 5) > 0 else "node_next"), 128)
		node.position = Vector2(14, 12)
		node.size = Vector2(128, 128)
		b.add_child(node)
		var name_of := UiKit.label(d.name, 44, d.tone if open else UiKit.MUTED, true)
		name_of.position = Vector2(156, 14)
		b.add_child(name_of)
		var note := UiKit.label("%d / 15 sao" % Meta.region_stars(r) if open else "Qua màn %d để mở" % (r * 5), 32, UiKit.BONE if open else UiKit.MUTED)
		note.position = Vector2(156, 80)
		b.add_child(note)
		if r == here and open:
			var p := UiKit.pointer(84)
			p.position = Vector2(228, -84)
			b.add_child(p)


# --- mot vung: nam man tren con duong, trum o cuoi
func _spot(i: int) -> Vector2:
	var s := get_viewport_rect().size
	return Vector2(s.x * [0.32, 0.66, 0.34, 0.66, 0.50][i], lerpf(s.y - 330.0, UiKit.safe_top(self) + (600.0 if Campaign.hard_open(_region) else 460.0), i / 4.0))


func _chapter_screen() -> void:
	var d: Dictionary = Campaign.REGIONS[_region]
	_root.add_child(UiKit.picture(d.bg, 0.22))
	var path := Control.new()
	path.mouse_filter = MOUSE_FILTER_IGNORE
	path.draw.connect(func() -> void:
		for i in 4:
			var on := Progress.war_stars(_region * 5 + i + 1, _hard) > 0
			path.draw_dashed_line(_spot(i), _spot(i + 1), Color(UiKit.INK, 0.8), 22.0, 34.0)
			path.draw_dashed_line(_spot(i), _spot(i + 1), Color(d.tone if on else UiKit.BONE, 1.0 if on else 0.5), 12.0, 34.0))
	_root.add_child(path)
	_hard = _hard and Campaign.hard_open(_region)
	_header("%d · %s" % [_region + 1, d.name], "map")
	var note := UiKit.center(UiKit.label("%s   ·   %d / 15 sao" % [d.text, Meta.region_stars(_region, _hard)], 34, UiKit.BONE, true))
	note.add_theme_constant_override("outline_size", 14)
	note.add_theme_color_override("font_outline_color", UiKit.INK)
	note.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	note.offset_top = UiKit.safe_top(self) + 200
	_root.add_child(note)
	if Campaign.hard_open(_region):
		for o: Array in [["Thường", false], ["Khó", true]]:
			var b := UiKit.button(o[0], func() -> void:
				_hard = o[1]
				show_screen("chapter"), _hard == o[1])
			b.name = "Mode_%s" % o[1]
			b.add_theme_font_size_override("font_size", 36)
			var half := get_viewport_rect().size.x * 0.5
			_place(b, Rect2(half + (10 if o[1] else -270), UiKit.safe_top(self) + 256, 260, 104))
		if _hard:
			var skull := UiKit.icon("shop/hard", 96)
			_place(skull, Rect2(get_viewport_rect().size.x * 0.5 + 284, UiKit.safe_top(self) + 260, 96, 96))
	for i in 5:
		_level_node(i, _region * 5 + i + 1)
	var size := get_viewport_rect().size
	for side: int in [-1, 1]:
		var to := _region + side
		if to < 0 or to >= Campaign.REGIONS.size() or not Progress.war_open(to * 5 + 1):
			continue
		var b := UiKit.round_button("back" if side < 0 else "forward", func() -> void:
			_region = to
			show_screen("chapter"))
		b.position = Vector2(24 if side < 0 else size.x - 140, size.y - 150)
		_root.add_child(b)


func _level_node(i: int, n: int) -> void:
	var open := Progress.war_open(n) if not _hard else i == 0 or Progress.war_stars(n - 1, true) > 0
	var boss := n % 5 == 0
	var size := 226.0 if boss else 184.0
	var got := Progress.war_stars(n, _hard)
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
	b.position = _spot(i) - Vector2(b.size.x * 0.5, axis * k)
	b.disabled = not open
	b.button_down.connect(func() -> void: b.modulate = Color(0.75, 0.75, 0.75))
	b.button_up.connect(func() -> void: b.modulate = Color.WHITE)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		_open_level(n))
	_root.add_child(b)
	var title: String = Campaign.levels()[n - 1].title
	var job: String = Campaign.MISSIONS[Campaign.mission(n)][0]
	b.draw.connect(func() -> void:
		var f := UiKit.bold()
		var at := Vector2(0, axis * k + 23)
		b.draw_string_outline(f, at, str(n), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 64, 14, UiKit.INK)
		b.draw_string(f, at, str(n), HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 64, UiKit.BONE if open else UiKit.MUTED)
		var y := axis * k + size * 0.5 + 6
		if open:
			for j in 3:
				UiKit.star(b, Vector2(b.size.x * 0.5 + (j - 1) * 54, y), 26, j < got)
		var x := b.size.x * 0.5 - 260
		for o: Array in [[title, 36, 74, UiKit.BONE if open else UiKit.MUTED], [job, 32, 114, Campaign.REGIONS[_region].tone if open else UiKit.MUTED]]:
			b.draw_string_outline(f, Vector2(x, y + o[2]), o[0], HORIZONTAL_ALIGNMENT_CENTER, 520, o[1], 14, UiKit.INK)
			b.draw_string(f, Vector2(x, y + o[2]), o[0], HORIZONTAL_ALIGNMENT_CENTER, 520, o[1], o[3]))
	if (n == _next_level() and not _hard or _hard and got == 0) and open:
		var p := UiKit.pointer(84)
		p.position = Vector2(b.size.x * 0.5 - 42, -78)
		b.add_child(p)


func _open_level(n: int) -> void:
	var level: Dictionary = Campaign.levels()[n - 1]
	var types := GameData.enemies()
	var v := _popup()
	v.add_theme_constant_override("separation", 18)
	v.add_child(UiKit.center(UiKit.label("MÀN %d%s  ·  %s" % [n, " KHÓ" if _hard else "", Campaign.REGIONS[Campaign.region(n)].name], 36, UiKit.MUTED, true)))
	v.add_child(UiKit.center(UiKit.label(level.title, 62, UiKit.AMBER, true)))
	var got := Progress.war_stars(n, _hard)
	var stars := Control.new()
	stars.custom_minimum_size.y = 84
	stars.draw.connect(func() -> void:
		for k in 3:
			UiKit.star(stars, Vector2(stars.size.x * 0.5 + (k - 1) * 100, 42), 38, k < got))
	v.add_child(stars)
	var job: Array = Campaign.MISSIONS[Campaign.mission(n)]
	var p: PanelContainer = pages.plate(UiKit.TEAL, 0.9)
	var pv := VBoxContainer.new()
	p.add_child(pv)
	pv.add_child(UiKit.center(UiKit.label("%s: %s" % [job[0], job[1].to_lower() if n % 5 else "hạ " + String(GameData.enemies()[Campaign.BOSSES[n / 5 - 1]].name)], 38, UiKit.TEAL, true)))
	pv.add_child(UiKit.center(UiKit.label(level.tip, 34)))
	if _hard:
		pv.add_child(UiKit.center(UiKit.label("Lính đông, trâu và nhanh hơn. Thắng lần đầu: 2 Lõi rèn. Đủ 3 sao: 5 Pha Lê.", 32, UiKit.AMBER)))
	v.add_child(p)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	for id: String in Campaign.cast(n):
		var look: Dictionary = View.LOOKS.get(id, {})
		var type: Dictionary = types[look.get("like", id)]
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 0)
		var pic := UiKit.slot("foe_" + (id if look.has("like") else String(type.model).get_file()), 124)
		pic.size_flags_horizontal = SIZE_SHRINK_CENTER
		c.add_child(pic)
		var t := UiKit.center(UiKit.label(look.get("name", type.name), 28, UiKit.MUTED))
		t.custom_minimum_size.x = 152
		c.add_child(t)
		row.add_child(c)
	v.add_child(row)
	for g: String in ["Thắng màn", "Còn từ %d máu" % Campaign.strong(Campaign.LIFE + int(Campaign.kit().get("life", 0))), level.goal.text]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		line.add_child(UiKit.icon("icon_star", 40))
		var gt := UiKit.label(g, 32)
		gt.size_flags_horizontal = SIZE_EXPAND_FILL
		gt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(gt)
		v.add_child(line)
	v.add_child(_pack())
	v.add_child(UiKit.button("VÀO TRẬN", _play.bind(n), true))
	v.add_child(UiKit.button("Đóng", _close_pop, false))


func _open_endless() -> void:
	_hard = false
	var v := _popup()
	v.add_child(UiKit.center(UiKit.label("VÔ TẬN", 66, UiKit.AMBER, true)))
	v.add_child(UiKit.center(UiKit.label("Cứ 5 đợt gặp một trùm, hạ xong thì sang vùng đất khác.\nKỷ lục: đợt %d" % int(Progress.war.best), 40)))
	v.add_child(_pack())
	v.add_child(UiKit.button("VÀO TRẬN", _play.bind(0), true))
	v.add_child(UiKit.button("Đóng", _close_pop, false))


## Hang chon do dung mot lan. Het hang thi bam la mua luon mot mon.
func _pack() -> Control:
	_take.clear()
	var row: HBoxContainer = pages.row()
	for id: String in Meta.GOODS:
		var g: Array = Meta.GOODS[id]
		var b := UiKit.image_button(g[2], "", func() -> void: pass)
		b.name = "Take_" + id
		b.custom_minimum_size.y = 176
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		var show := func() -> void:
			var n := Meta.stock(id)
			b.text = "Mang theo" if id in _take else "Có %d" % n if n > 0 else "Mua %d Sắt" % g[3]
			b.disabled = n == 0 and Progress.iron < g[3]
			var tone := UiKit.TEAL if id in _take else UiKit.BONE
			for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(state, tone)
			b.self_modulate = Color(0.75, 1.25, 1.25) if id in _take else Color.WHITE
		b.pressed.connect(func() -> void:
			if id in _take:
				_take.erase(id)
			elif Meta.stock(id) > 0 or Meta.good_buy(id):
				_take.append(id)
			show.call())
		show.call()
		row.add_child(b)
	return row


# --- xuong
func _workshop() -> void:
	_root.add_child(UiKit.picture("bg_workshop", 0.25))
	_header("Xưởng", "home")
	var v := _scroll(pages.tabs([["workshop", "Búa"], ["relics", "Di vật"]], "workshop"))
	var arms := UiKit.panel("hint")
	v.add_child(arms)
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 8)
	arms.add_child(av)
	var using := Campaign.weapon()
	av.add_child(UiKit.label("Đầu búa: %s" % Campaign.WEAPONS[using].name, 40, UiKit.TEAL, true))
	av.add_child(vault._wrap(Campaign.WEAPONS[using].text, 32, UiKit.MUTED))
	var plus := Meta.Crew.plus_text(Campaign.WEAPONS[using])
	if plus != "":
		av.add_child(UiKit.label(plus, 32, UiKit.AMBER, true))
	var row := GridContainer.new()
	row.columns = 4
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 4)
	av.add_child(row)
	for id: String in Campaign.WEAPONS:
		row.add_child(_arm(id, id == using))
	av.add_child(_forge(using))
	for id: String in Campaign.UPGRADES:
		v.add_child(_upgrade_row(id))


## Ren dau bua dang dung: moi cap can Sat va Loi ren.
func _forge(id: String) -> Control:
	var n := Meta.Crew.forged(id)
	var p := Meta.Crew.forge_price(id)
	var box: PanelContainer = pages.plate(UiKit.AMBER, 0.6)
	var r: HBoxContainer = pages.row()
	box.add_child(r)
	r.add_child(UiKit.icon("shop/core", 110))
	var t := VBoxContainer.new()
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	t.size_flags_vertical = SIZE_SHRINK_CENTER
	r.add_child(t)
	t.add_child(UiKit.label("Rèn cấp %d / %d" % [n, Meta.Crew.FORGE_MAX], 38, UiKit.AMBER, true))
	var note := UiKit.label("Sức đập +%d" % n if n > 0 else "+1 sức đập mỗi cấp", 30, UiKit.BONE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(note)
	t.add_child(UiKit.label("Lõi rèn: có %d%s" % [Meta.Crew.cores(), "" if p.is_empty() else ", cần %d" % p[1]], 30, UiKit.MUTED))
	var c := VBoxContainer.new()
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	r.add_child(c)
	var b: Button = pages.small("Tối đa" if p.is_empty() else str(p[0]), func() -> void:
		if Meta.Crew.forge(id):
			Sfx.play("plate")
			Sfx.play("repair")
			show_screen("workshop"), not p.is_empty() and Progress.iron >= p[0] and Meta.Crew.cores() >= p[1], "" if p.is_empty() else "iron")
	b.name = "Forge"
	c.add_child(b)
	if not p.is_empty() and Meta.Crew.cores() < p[1]:
		var more: Button = pages.small("%d lõi: %d" % Meta.CORE_PACK, func() -> void:
			if Meta.core_buy():
				Sfx.play("coin")
				show_screen("workshop")
			else:
				vault.short(Meta.CORE_PACK[1]), true, "gems")
		more.name = "Core"
		more.custom_minimum_size.x = 280
		c.add_child(more)
	return box


func _arm(id: String, using: bool) -> Control:
	var open := Campaign.owned(id)
	var c := VBoxContainer.new()
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	var b := Button.new()
	b.name = "Arm_" + id
	b.focus_mode = FOCUS_NONE
	var sold: bool = not open and Campaign.WEAPONS[id].has("gems")
	b.disabled = not open and not sold
	b.custom_minimum_size = Vector2(176, 160)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	var frame := UiKit.box(Color(UiKit.INK, 0.75), 24, 8 if using else 3, UiKit.AMBER if using else Color(UiKit.MUTED, 0.5))
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, frame)
	var pic := UiKit.icon("kit/arm_" + id, 0)
	pic.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	pic.modulate = Color.WHITE if open else Color(0.42, 0.42, 0.48)
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(pic)
	if not open:
		var lock := UiKit.icon("relic/gem" if sold else "kit/sym_lock", 52)
		lock.position = Vector2(114, 98)
		b.add_child(lock)
	b.pressed.connect(func() -> void:
		if sold:
			_sell_arm(id)
			return
		Sfx.play("repair")
		Progress.war.weapon = id
		Progress.save()
		show_screen("workshop"))
	c.add_child(b)
	var t := UiKit.center(UiKit.label("Đang dùng" if using else Campaign.WEAPONS[id].name if open else Campaign.how(id), 30, UiKit.AMBER if using else UiKit.BONE if open else UiKit.MUTED))
	t.custom_minimum_size = Vector2(200, 76)
	c.add_child(t)
	return c


func _sell_arm(id: String) -> void:
	var d: Dictionary = Campaign.WEAPONS[id]
	var v := _popup()
	v.add_child(UiKit.icon("kit/arm_" + id, 280))
	v.add_child(UiKit.center(UiKit.label(d.name, 58, UiKit.AMBER, true)))
	v.add_child(UiKit.center(UiKit.label(d.text, 38)))
	var b := UiKit.button(str(d.gems), func() -> void:
		if Meta.arm_buy(id):
			show_screen("workshop")
			pages.reward({"arm": id}, "BÚA MỚI")
		else:
			vault.short(d.gems), true)
	UiKit.face(b, UiKit.tex("relic/gem"), 64.0)
	b.name = "Buy_arm"
	v.add_child(b)
	if Shop.first_open():
		v.add_child(UiKit.button("Hoặc nhận ở quà nạp lần đầu", vault.first))
	v.add_child(UiKit.button("Đóng", _close_pop, false))


## "Sức đập 38 → 42" cua nhan vat dang dung.
func _step(id: String, full: bool) -> String:
	for q: String in Meta.Crew.STATS:
		var s: Array = Meta.Crew.STATS[q]
		if s[3] == id:
			var now := int(Meta.Crew.HEROES[Meta.Crew.hero()].stats[q]) + int(Meta.Crew.extra(Meta.Crew.hero(), Campaign.WEAPONS[Campaign.weapon()], Meta.Crew.forged(Campaign.weapon()))[q])
			return "%s %d" % [s[0], now] if full else "%s %d → %d" % [s[0], now, now + int(s[2])]
	return ""


func _upgrade_row(id: String) -> Control:
	var d: Dictionary = Campaign.UPGRADES[id]
	var level := int(Progress.war.up.get(id, 0))
	var price := Campaign.price(id, level)
	var box := UiKit.panel("row")
	box.custom_minimum_size.y = 190
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	box.add_child(row)
	row.add_child(UiKit.icon(d.icon if "/" in d.icon else "icon_" + d.icon, 100))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(v)
	v.add_child(UiKit.label(d.name, 40, UiKit.BONE, true))
	var t := UiKit.label(d.text if d.has("text") else _step(id, price < 0), 32, UiKit.MUTED)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var pips := Control.new()
	pips.custom_minimum_size.y = 40
	pips.draw.connect(func() -> void:
		for i in d.prices.size():
			pips.draw_texture_rect(UiKit.sheet("pip_on" if i < level else "pip_off"), Rect2(i * 84, 6, 78, 35), false))
	v.add_child(pips)
	var b := UiKit.button("Tối đa" if price < 0 else str(price), func() -> void:
		if Progress.war_buy(id, price):
			Sfx.play("repair")
			show_screen("workshop"), price >= 0 and Progress.iron >= price)
	b.custom_minimum_size = Vector2(218, 112)
	b.add_theme_font_size_override("font_size", 36)
	if price >= 0:
		UiKit.face(b, UiKit.tex("icon_iron"), 52.0, 10)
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
		Progress.war.seen = Progress.war.seen.filter(func(id: String) -> bool: return id.begins_with("foe_"))
		Progress.save()
		var pv := _popup()
		pv.add_child(UiKit.center(UiKit.label("Các cảnh truyện sẽ hiện lại khi bạn vào màn.", 42)))
		pv.add_child(UiKit.button("Đóng", _close_pop, true)), false))
	_space(v)
	v.add_child(UiKit.center(UiKit.label("CHAINFALL %s\nĐối thủ ở Đấu trường và tên trên bảng xếp hạng do máy tạo.\nTiến trình lưu trên máy này." % Updater.label(), 34, UiKit.MUTED)))
