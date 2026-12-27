extends RefCounted
## O ho so o goc trai sanh va bang thong tin nguoi choi: ten, anh, khung, cap, hang, thanh tich. `m` la menu.gd.

const Me := preload("res://game/flail/me.gd")
const Meta := preload("res://game/flail/meta.gd")
const Crew := preload("res://game/flail/crew.gd")
const Campaign := preload("res://game/flail/campaign.gd")
const Ranks := preload("res://game/flail/ranks.gd")

var m: Control
var _box: Button
var _tab := "pics"


func _init(menu: Control) -> void:
	m = menu


## Anh dai dien trong khung.
static func face(size: float, picture := "", frame := "") -> Control:
	var f: Array = Me.FRAMES[frame if frame != "" else Me.frame()]
	var tone: Color = f[1]
	var c := Control.new()
	c.custom_minimum_size = Vector2.ONE * size
	c.size = c.custom_minimum_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge := maxf(4.0, size * 0.055)
	c.draw.connect(func() -> void:
		c.draw_style_box(UiKit.box(tone.darkened(0.72), int(size * 0.2), int(edge), tone), Rect2(Vector2.ZERO, Vector2.ONE * size)))
	var pic := UiKit.icon(picture if picture != "" else Me.pic(), 0)
	var whole := pic.texture
	if whole.get_height() > whole.get_width() * 1.05:      # chan dung nua nguoi cao hon rong: lay khuc dau vai cho day o vuong
		var top := AtlasTexture.new()
		top.atlas = whole
		top.region = Rect2(0, 0, whole.get_width(), whole.get_width())
		pic.texture = top
	pic.position = Vector2.ONE * edge
	pic.size = Vector2.ONE * (size - edge * 2.0)
	c.add_child(pic)
	var over := Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(over)
	over.draw.connect(func() -> void:
		var r := Rect2(Vector2.ONE * edge * 0.5, Vector2.ONE * (size - edge))
		var n: int = f[2]
		for i in n:                      # hat dinh rai deu quanh vien
			var t := (i + 0.5) / n if n % 8 else float(i) / n
			var a := TAU * t
			var d := Vector2.from_angle(a)
			var p := r.get_center() + d / maxf(absf(d.x), absf(d.y)) * r.size.x * 0.5
			if absf(absf(d.x) - absf(d.y)) < 0.05:
				p = r.get_center() + (p - r.get_center()) * 0.93
			over.draw_circle(p, edge * 1.15, UiKit.INK)
			over.draw_circle(p, edge * 0.85, tone.lightened(0.45)))
	return c


## O tren sanh.
func box(r: Rect2) -> void:
	var b := Button.new()
	b.name = "Me"
	b.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiKit.box(Color(UiKit.INK, 0.9 if state != "pressed" else 1.0), 26, 4, Color(UiKit.TEAL, 0.8)))
	UiKit.springy(b)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		card())
	m._place(b, r)
	_box = b
	_fill()


func _fill() -> void:
	if not is_instance_valid(_box):
		return
	for n in _box.get_children():
		_box.remove_child(n)
		n.queue_free()
	var side := _box.size.y - 16.0
	var pic := face(side)
	pic.position = Vector2(8, 8)
	_box.add_child(pic)
	var wide := _box.size.x - side - 34.0
	var name_of := UiKit.label(Me.title(), 32, UiKit.BONE, true)
	name_of.position = Vector2(side + 22, 6)
	name_of.size = Vector2(wide - (22.0 if Meta.road_ready() > 0 else 0.0), 40)      # chua cho cho cham do
	UiKit.snug(name_of, name_of.size.x - 2.0)                    # ten dai thi nho chu truoc, qua dai nua moi rut bang ba cham
	name_of.clip_text = true
	name_of.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_box.add_child(name_of)
	var at := Meta.road()
	var l := UiKit.label("Cấp %d" % at[0], 28, UiKit.TEAL, true)
	l.position = Vector2(side + 22, 46)
	_box.add_child(l)
	var bar: Control = m.pages.meter(float(at[1]) / at[2], UiKit.TEAL, 20.0)
	bar.position = Vector2(side + 22, 86)
	bar.size = Vector2(wide, 20)
	_box.add_child(bar)
	m.dot(_box, Meta.road_ready())


## Bang ho so.
func card() -> void:
	var v: VBoxContainer = m._popup()
	var top: HBoxContainer = m.pages.row()
	top.add_theme_constant_override("separation", 26)
	v.add_child(top)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	top.add_child(left)
	left.add_child(face(250))
	var swap: Button = m.pages.small("Đổi ảnh", look, false)
	swap.disabled = false
	swap.name = "Me_look"
	left.add_child(swap)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 14)
	top.add_child(right)
	var head: HBoxContainer = m.pages.row()
	right.add_child(head)
	var name_of := UiKit.label(Me.title(), 50, UiKit.AMBER, true)
	name_of.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_of.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiKit.snug(name_of, 316.0)
	name_of.clip_text = true
	name_of.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(name_of)
	var pen: Button = m.pages.small("Đổi tên", rename, false)
	pen.disabled = false
	pen.name = "Me_name"
	head.add_child(pen)
	var at := Meta.road()
	var level: HBoxContainer = m.pages.row()
	right.add_child(level)
	level.add_child(UiKit.label("Cấp %d" % at[0], 38, UiKit.TEAL, true))
	var bar: Control = m.pages.meter(float(at[1]) / at[2], UiKit.TEAL, 30.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	level.add_child(bar)
	level.add_child(UiKit.label("%d / %d" % [at[1], at[2]], 30, UiKit.MUTED, true))
	var d := Ranks.book()
	var r := Ranks.of(d.cups)
	var rank: HBoxContainer = m.pages.row()
	right.add_child(rank)
	rank.add_child(UiKit.icon("arena/rank_%d" % r, 96))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rank.add_child(words)
	words.add_child(UiKit.label("Hạng %s" % Ranks.RANKS[r][0], 38, Ranks.RANKS[r][2], true))
	words.add_child(UiKit.label("%s điểm" % UiKit.num(int(d.cups)), 32, UiKit.BONE, true))
	# dang dung
	var on: PanelContainer = m.pages.plate(Crew.HEROES[Crew.hero()].tone, 0.7)
	v.add_child(on)
	var using: HBoxContainer = m.pages.row()
	on.add_child(using)
	for o: Array in [[Crew.portrait(Crew.hero(), Crew.outfit()), Crew.HEROES[Crew.hero()].name], ["kit/arm_" + Campaign.weapon(), Campaign.WEAPONS[Campaign.weapon()].name]]:
		using.add_child(UiKit.icon(o[0], 92))
		var t := UiKit.label(o[1], 36, UiKit.BONE, true)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		using.add_child(t)
	# thanh tich
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for s: Array in facts():
		var p: PanelContainer = m.pages.plate()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(p)
		var line: HBoxContainer = m.pages.row()
		p.add_child(line)
		var a := UiKit.label(s[0], 31, UiKit.MUTED)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(a)
		line.add_child(UiKit.label(s[1], 34, UiKit.BONE, true))
	var road := UiKit.button("Lộ trình", func() -> void: m.show_screen("road"), true)
	road.name = "Road"
	m.dot(road, Meta.road_ready())
	v.add_child(road)


func facts() -> Array:
	var st: Dictionary = Meta.w().stats
	var d := Ranks.book()
	var done := 0
	for k: String in Progress.war.stars:
		done += int(int(Progress.war.stars[k]) > 0)
	return [
		["Màn đã qua", "%d / %d" % [done, Campaign.levels().size()]],
		["Số sao", "%d" % (Progress.war_total() + Progress.war_total(true))],
		["Lính đã hạ", UiKit.num(int(st.get("kills", 0)))],
		["Trùm đã hạ", UiKit.num(int(st.get("boss", 0)))],
		["Hạ liên tiếp", UiKit.num(int(st.get("combo", 0)))],
		["Vô tận", "đợt %d" % int(Progress.war.best)],
		["Đấu hạng thắng", UiKit.num(int(d.won))],
		["Đấu hạng thua", UiKit.num(int(d.lost))],
		["Nhân vật", "%d / %d" % [Crew.HEROES.keys().filter(Crew.has_hero).size(), Crew.HEROES.size()]],
		["Loại búa", "%d / %d" % [Campaign.WEAPONS.keys().filter(Campaign.owned).size(), Campaign.WEAPONS.size()]]]


## Doi ten: o nhap nam nua tren man hinh de ban phim khong che.
func rename() -> void:
	var v: VBoxContainer = m._popup()
	(m._pop.get_child(0) as Control).offset_bottom = -m.get_viewport_rect().size.y * 0.42
	v.add_child(UiKit.center(UiKit.label("Đổi tên", 56, UiKit.AMBER, true)))
	var e := LineEdit.new()
	e.name = "Name"
	e.text = Me.title() if Me.title() != "Bạn" else ""
	e.placeholder_text = "Tên của bạn"
	e.max_length = Me.LONGEST
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size.y = 120
	e.add_theme_font_override("font", UiKit.bold())
	e.add_theme_font_size_override("font_size", 50)
	e.add_theme_color_override("font_color", UiKit.BONE)
	e.add_theme_color_override("font_placeholder_color", UiKit.MUTED)
	e.add_theme_color_override("caret_color", UiKit.AMBER)
	for state: String in ["normal", "focus"]:
		e.add_theme_stylebox_override(state, UiKit.box(Color(0.06, 0.05, 0.06), 22, 4, UiKit.TEAL))
	v.add_child(e)
	var save := func(_t := "") -> void:
		if Me.rename(e.text):
			Sfx.play("repair")
			_fill()
			card()
		else:
			Sfx.play("deny")
	e.text_submitted.connect(save)
	var r: HBoxContainer = m.pages.row()
	v.add_child(r)
	for o: Array in [["Gợi ý", func() -> void:
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			e.text = Me.clean(Ranks.nick(rng)), false, "Name_idea"], ["Lưu", save, true, "Name_save"]]:
		var b := UiKit.button(o[0], o[1], o[2])
		b.name = o[3]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(b)
	e.grab_focus.call_deferred()
	e.select_all.call_deferred()


## Chon anh va khung.
func look() -> void:
	var v: VBoxContainer = m._popup()
	var top: HBoxContainer = m.pages.row()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(top)
	top.add_child(face(210))
	var tabs: HBoxContainer = m.pages.row()
	v.add_child(tabs)
	for o: Array in [["pics", "Ảnh"], ["frames", "Khung"]]:
		var t := UiKit.tab(o[1], func() -> void:
			_tab = o[0]
			look(), _tab == o[0])
		t.name = "Look_" + o[0]
		tabs.add_child(t)
	var list := ScrollContainer.new()
	list.custom_minimum_size = Vector2(0, 860)      # hai the cao bang nhau de bang khong nhay
	list.scroll_deadzone = 20
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	v.add_child(list)
	var g := GridContainer.new()
	g.columns = 5
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 12)
	list.add_child(g)
	var note := UiKit.center(UiKit.label("", 34, UiKit.AMBER, true))
	note.custom_minimum_size.y = 46
	note.add_theme_color_override("font_color", UiKit.MUTED)
	note.text = "Chạm ô khóa để xem cách mở"
	if _tab == "pics":
		var all := Me.pics()
		all.sort_custom(func(a: Array, b: Array) -> bool: return a[2] and not b[2])
		for p: Array in all:
			g.add_child(_choice("Pic_" + p[0], face(154, p[1], "iron"), "", p[2], p[1] == Me.pic(), func() -> void: Me.wear_pic(p[0]), p[3], note))
	else:
		for id: String in Me.FRAMES:
			var f: Array = Me.FRAMES[id]
			g.add_child(_choice("Frame_" + id, face(154, "", id), f[0], Me.has_frame(id), id == Me.frame(), func() -> void: Me.wear_frame(id), f[5], note))
	v.add_child(note)
	var ok := UiKit.button("Xong", card, true)
	ok.name = "Look_done"
	v.add_child(ok)


func _choice(id: String, inside: Control, text: String, open: bool, on: bool, pick: Callable, how: String, note: Label) -> Button:
	var b := Button.new()
	b.name = id
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	UiKit.springy(b)
	b.custom_minimum_size = Vector2(166, 166 if text == "" else 210)
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiKit.box(Color(UiKit.AMBER, 0.30) if on else Color(0, 0, 0, 0), 34, 5 if on else 0, UiKit.AMBER))
	inside.position = Vector2(6, 6)
	inside.modulate = Color.WHITE if open else Color(0.38, 0.38, 0.42)
	b.add_child(inside)
	if text != "":
		var l := UiKit.center(UiKit.label(text, 26, UiKit.BONE if open else UiKit.MUTED, true))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.position = Vector2(0, 166)
		l.size = Vector2(166, 36)
		UiKit.snug(l, 160.0)
		b.add_child(l)
	if not open:
		var lock := UiKit.icon("kit/sym_lock", 60)
		lock.position = Vector2(53, 53)
		lock.size = Vector2(60, 60)
		b.add_child(lock)
	b.pressed.connect(func() -> void:
		if open:
			pick.call()
			Sfx.play("tap")
			_fill()
			look()
		else:
			Sfx.play("deny")
			note.add_theme_color_override("font_color", UiKit.AMBER)
			note.text = how)
	return b
