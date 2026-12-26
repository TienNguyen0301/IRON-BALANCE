class_name BattleHud
extends CanvasLayer
## Thanh tren, bang dieu khien duoi, the huong dan va hop ket thuc. Chi doc BattleSim va phat tin hieu.

signal pause_pressed
signal skip_pressed
signal flip_pressed
signal card_picked(i: int)

const PANEL_TOP := 0.62

var sim: BattleSim
var brake_rect := Rect2()
var fire_rect := Rect2()
var panel_rect := Rect2()
var tab_rects: Array[Rect2] = []        ## the A / B / C khi co nhieu cum
var selected := 0
var m: BattleSim.Machine                ## cum dang dieu khien
var brake_down := false
var hint := ""                          ## o dieu khien dang duoc huong dan: hold / release / fire
var _canvas: Control
var _pause: Button
var _skip: Button
var _flip: Button
var _card: PanelContainer
var _card_text: Label
var _card_foot: Label
var _modal: Control
var _banner: Label
var _count: Label
var _time := 0.0
var _gate_shown := 1.0
var _gauge_y := 0.0
var _boss_shown := 1.0


func setup(s: BattleSim) -> void:
	sim = s
	m = sim.machine
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_all)
	add_child(_canvas)
	_pause = UiKit.button("II", func() -> void: pause_pressed.emit())
	_pause.custom_minimum_size = Vector2(116, 116)
	add_child(_pause)
	_skip = UiKit.button("Gọi địch ngay", func() -> void: skip_pressed.emit())
	_skip.custom_minimum_size = Vector2(380, 104)
	_skip.add_theme_font_size_override("font_size", 38)
	add_child(_skip)
	_flip = UiKit.button("ĐỔI BÊN", func() -> void: flip_pressed.emit())
	_flip.icon = UiKit.tex("icon_diverter")
	_flip.expand_icon = true
	_flip.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flip.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	_flip.add_theme_font_size_override("font_size", 27)
	_flip.visible = sim.diverter
	add_child(_flip)
	_banner = UiKit.label("", 76, UiKit.AMBER, true)
	_banner.add_theme_constant_override("outline_size", 22)
	_banner.add_theme_color_override("font_outline_color", UiKit.INK)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0
	add_child(_banner)
	_count = UiKit.label("", 260, UiKit.BONE, true)
	_count.add_theme_constant_override("outline_size", 40)
	_count.add_theme_color_override("font_outline_color", UiKit.INK)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_count)
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, 0.95), 26, 4, UiKit.TEAL))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_text = UiKit.label("", 42)
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_foot = UiKit.label("", 36, UiKit.TEAL, true)
	v.add_child(_card_text)
	v.add_child(_card_foot)
	_card.add_child(v)
	_card.visible = false
	add_child(_card)
	layout()
	get_viewport().size_changed.connect(layout)


func layout() -> void:
	var size := get_viewport().get_visible_rect().size
	var top := UiKit.safe_top(self)
	panel_rect = Rect2(0, size.y * PANEL_TOP, size.x, size.y * (1.0 - PANEL_TOP))
	var m0 := 36.0
	var extra := 118.0 if sim.machines.size() > 1 else 0.0
	tab_rects.clear()
	if extra > 0.0:
		var n := sim.machines.size()
		var tw := (size.x - m0 * 2.0 - 16.0 * (n - 1)) / n
		for i in n:
			tab_rects.append(Rect2(m0 + i * (tw + 16.0), panel_rect.position.y + 20.0, tw, 104.0))
	_gauge_y = panel_rect.position.y + 62.0 + extra
	var y := panel_rect.position.y + 246.0 + extra
	var h := size.y - y - 48.0
	var side := 190.0 if sim.diverter else 0.0
	var w := size.x - m0 * 3.0 - side
	brake_rect = Rect2(m0, y, w * 0.56, h)
	fire_rect = Rect2(m0 * 2.0 + side + w * 0.56, y, w * 0.44, h)
	_flip.position = Vector2(brake_rect.end.x + 14.0, y + h * 0.5 - 105.0)
	_flip.size = Vector2(side + 8.0, 210.0)
	_pause.position = Vector2(size.x - 116 - 28, top + 28)
	_skip.position = Vector2(size.x * 0.5 - 190, size.y * PANEL_TOP - 136)
	_banner.position = Vector2(0, size.y * 0.24)
	_banner.size.x = size.x
	_count.position = Vector2(0, size.y * 0.27)
	_count.size.x = size.x
	_card_text.custom_minimum_size.x = size.x - 80 - 68
	_place_card()


func update(delta: float) -> void:
	_time += delta
	_gate_shown = lerpf(_gate_shown, sim.gate_hp / sim.gate_max, 1.0 - exp(-8.0 * delta))
	_skip.visible = (sim.phase == BattleSim.Phase.PREP or sim.phase == BattleSim.Phase.BREAK) and _modal == null and not _card.visible
	if _skip.visible:
		_skip.text = "Gọi địch ngay  %d" % ceili(sim.timer)
	_flip.disabled = m.flip > 0.0 or m.broken or m.trap in [BattleSim.Trap.READY, BattleSim.Trap.FIRING]
	_canvas.queue_redraw()


func select(i: int) -> void:
	selected = i
	m = sim.machines[i]


func banner(text: String, color := UiKit.AMBER) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	var t := create_tween()
	t.tween_property(_banner, "modulate:a", 1.0, 0.15)
	t.tween_interval(1.1)
	t.tween_property(_banner, "modulate:a", 0.0, 0.35)


func countdown(text: String) -> void:
	_count.text = text


func show_card(step: Dictionary) -> void:
	_card_text.text = step.text
	hint = step.wait
	_card_foot.text = {"tap": "Chạm để tiếp tục", "hold": "Giữ nút PHANH", "release": "Nhả nút PHANH", "fire": "Vuốt xuống, hoặc chạm nút THẢ"}[step.wait]
	_card.visible = true
	_place_card()
	_place_card.call_deferred()


## The nam ngay tren bang dieu khien de khong che san can.
func _place_card() -> void:
	_card.reset_size()
	_card.position = Vector2(40, panel_rect.position.y - _card.size.y - 24)


func hide_card() -> void:
	_card.visible = false
	hint = ""


func close_modal() -> void:
	if _modal:
		_modal.queue_free()
		_modal = null


## Hop giua man hinh: tieu de, cac dong noi dung va danh sach nut [chu, ham, noi bat].
func modal(title: String, color: Color, body: Array[Control], buttons: Array, backdrop := "") -> void:
	close_modal()
	_modal = ColorRect.new()
	(_modal as ColorRect).color = Color(0.05, 0.04, 0.05, 0.72)
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_modal)
	if backdrop != "":
		_modal.add_child(UiKit.picture(backdrop))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	if backdrop != "":
		center.anchor_top = 0.42              # nhan vat trong tranh nam nua tren
	_modal.add_child(center)
	var box := PanelContainer.new()
	box.custom_minimum_size.x = 860
	box.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, 0.94), 30, 6, UiKit.AMBER.darkened(0.35)))
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 26)
	box.add_child(v)
	var head := UiKit.label(title, 78, color, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	for c in body:
		v.add_child(c)
	for b: Array in buttons:
		v.add_child(UiKit.button(b[0], b[1], b.size() > 2 and b[2]))


## Ba the ve tay: cham de lay, hoac bo qua.
func show_cards(ids: Array[String]) -> void:
	close_modal()
	_modal = ColorRect.new()
	(_modal as ColorRect).color = Color(0.05, 0.04, 0.05, 0.78)
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_modal)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 40)
	center.add_child(v)
	v.add_child(UiKit.center(UiKit.label("CHỌN MỘT NÂNG CẤP", 64, UiKit.AMBER, true)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for i in ids.size():
		var d: Dictionary = Cards.ALL[ids[i]]
		var b := TextureButton.new()
		b.texture_normal = UiKit.tex("card_" + ids[i])
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.custom_minimum_size = Vector2(336, 830)
		b.pressed.connect(func() -> void: card_picked.emit(i))
		b.button_down.connect(func() -> void: b.modulate = Color(0.8, 0.8, 0.8))
		b.button_up.connect(func() -> void: b.modulate = Color.WHITE)
		row.add_child(b)
		var head := UiKit.center(UiKit.label(d.name, 31, UiKit.BONE, true))
		head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		head.position = Vector2(48, 82)
		head.size = Vector2(240, 92)
		b.add_child(head)
		var text := UiKit.center(UiKit.label(d.text, 32))
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.position = Vector2(36, 600)
		text.size = Vector2(264, 172)
		b.add_child(text)
	var skip := UiKit.button("Bỏ qua", func() -> void: card_picked.emit(-1))
	skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip.custom_minimum_size.x = 420
	v.add_child(skip)
	v.add_child(UiKit.center(UiKit.label("Thẻ chỉ có tác dụng trong màn này", 34, UiKit.MUTED)))


static func goal_row(text: String, done: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	var s := Control.new()
	s.custom_minimum_size = Vector2(72, 72)
	s.draw.connect(func() -> void: UiKit.star(s, Vector2(36, 38), 34, done))
	row.add_child(s)
	var l := UiKit.label(text, 42, UiKit.BONE if done else UiKit.MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_FILL
	row.add_child(l)
	return row


# --- ve
func _draw_all() -> void:
	_draw_top()
	_canvas.draw_rect(panel_rect, UiKit.INK)
	_canvas.draw_rect(Rect2(panel_rect.position, Vector2(panel_rect.size.x, 6)), UiKit.IRON_LIGHT)
	_draw_tabs()
	_draw_gauge()
	_draw_tension()
	_draw_brake()
	_draw_fire()


func _text(at: Vector2, text: String, size: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_canvas.draw_string(UiKit.bold(), at, text, align, width, size, color)


func _round(rect: Rect2, color: Color, radius := 16, border := 0, edge := Color.BLACK) -> void:
	_canvas.draw_style_box(UiKit.box(color, radius, border, edge), rect)


func _bar(rect: Rect2, value: float, color: Color) -> void:
	_round(rect, UiKit.IRON, 12)
	if value > 0.004:
		_round(Rect2(rect.position, Vector2(maxf(rect.size.x * value, 22.0), rect.size.y)), color, 12)


func _draw_top() -> void:
	var top := UiKit.safe_top(self)
	var w := panel_rect.size.x
	_canvas.draw_rect(Rect2(0, 0, w, top + 172), Color(UiKit.INK, 0.86))
	var r := sim.gate_hp / sim.gate_max
	_text(Vector2(36, top + 66), "CỔNG", 38, UiKit.MUTED)
	_text(Vector2(170, top + 66), "%d / %d" % [ceili(sim.gate_hp), sim.gate_max], 40, UiKit.BONE if r > 0.35 else UiKit.RED)
	_text(Vector2(w - 480, top + 66), "ĐỢT %d/%d" % [sim.wave + 1, sim.wave_count()], 40, UiKit.BONE, 300, HORIZONTAL_ALIGNMENT_RIGHT)
	var bar := Rect2(36, top + 92, w - 216, 40)
	_bar(bar, _gate_shown, UiKit.AMBER if r > 0.35 else UiKit.RED)
	var mark := bar.position.x + bar.size.x * 0.7
	_canvas.draw_line(Vector2(mark, bar.position.y - 6), Vector2(mark, bar.end.y + 6), UiKit.BONE, 4)
	UiKit.star(_canvas, Vector2(mark, bar.end.y + 20), 15, r >= 0.7)


	var big := sim.boss()
	if big:
		_boss_shown = lerpf(_boss_shown, big.hp / big.max_hp, 0.15)
		var y := panel_rect.position.y - 108.0
		_round(Rect2(110, y, w - 220, 92), Color(UiKit.INK, 0.8), 18)
		_text(Vector2(140, y + 40), sim.enemy_types[big.type].name.to_upper(), 34, UiKit.RED.lightened(0.3))
		_bar(Rect2(140, y + 54, w - 280, 24), _boss_shown, UiKit.RED)
	else:
		_boss_shown = 1.0


## The A/B/C: ten bay, muc nap, trang thai. Cham de chon, vuot xuong tren the de danh ngay.
func _draw_tabs() -> void:
	for i in tab_rects.size():
		var k := sim.machines[i]
		var r := tab_rects[i]
		var on := i == selected
		var ready_now := k.trap == BattleSim.Trap.READY
		var alarm := k.warned > 0.0 or k.broken or k.overloaded
		var edge := UiKit.RED if alarm and fmod(_time, 0.4) < 0.26 else UiKit.TEAL if ready_now else UiKit.AMBER if on else UiKit.IRON_LIGHT
		_round(r, UiKit.IRON_LIGHT if on else UiKit.IRON, 18, 6 if on or ready_now or alarm else 3, edge)
		_text(r.position + Vector2(18, 66), "ABC"[i], 58, UiKit.AMBER if on else UiKit.MUTED)
		var state: String = sim.spec(k).short
		if k.broken:
			state = "ĐỨT XÍCH"
		elif k.warned > 0.0:
			state = "ĐỠ: %d" % ceili(k.warned)
		elif ready_now:
			state += " SẴN SÀNG" if tab_rects.size() < 3 else " ✔"
		_text(r.position + Vector2(74, 46), state, 32, UiKit.RED if alarm else UiKit.TEAL if ready_now else UiKit.BONE, r.size.x - 84)
		var bar := Rect2(r.position + Vector2(74, 64), Vector2(r.size.x - 96, 20))
		_bar(bar, 1.0 if ready_now else minf(sim.lift(k) / sim.ready_at(k), 1.0), UiKit.TEAL)
		if k.braked:
			_text(r.position + Vector2(18, 96), "KHÓA", 22, UiKit.AMBER)


## Kim lech ve ben nao thi san ben do dang di xuong. Vung toi mau xanh la muc chot bua.
func _draw_gauge() -> void:
	var y := _gauge_y
	var bar := Rect2(190, y, panel_rect.size.x - 380, 46)
	var mid := bar.get_center()
	var dir := -1.0 if m.side == BattleSim.LEFT else 1.0
	_round(bar, UiKit.IRON, 14)
	var zone := bar.size.x * 0.5 * (1.0 - sim.ready_at(m))
	var zx := bar.position.x if dir < 0.0 else bar.end.x - zone
	var latched := m.trap == BattleSim.Trap.READY
	_round(Rect2(zx, y, zone, 46), Color(UiKit.TEAL, 0.9 if latched else 0.38), 14)
	_canvas.draw_line(Vector2(mid.x, y - 8), Vector2(mid.x, bar.end.y + 8), UiKit.MUTED, 4)
	var nx := mid.x - m.x * bar.size.x * 0.5
	_canvas.draw_line(Vector2(mid.x, mid.y), Vector2(nx, mid.y), UiKit.BONE, 10)
	_canvas.draw_colored_polygon(PackedVector2Array([Vector2(nx, y - 14), Vector2(nx + 22, mid.y), Vector2(nx, bar.end.y + 14), Vector2(nx - 22, mid.y)]), UiKit.BONE)
	for lane in 2:
		var heavy: bool = m.loads[lane] > m.loads[1 - lane]
		var x := 36.0 if lane == 0 else panel_rect.size.x - 176.0
		_text(Vector2(x, y + 44), String.num(m.loads[lane], 1).trim_suffix(".0"), 62, UiKit.AMBER if heavy else UiKit.MUTED, 140, HORIZONTAL_ALIGNMENT_LEFT if lane == 0 else HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_tension() -> void:
	var y := _gauge_y + 114.0
	var total: float = m.loads[0] + m.loads[1]
	var hot := total > sim.load_limit
	var color := UiKit.RED if m.tension > 0.6 else UiKit.AMBER
	_text(Vector2(36, y + 30), "XÍCH", 34, UiKit.MUTED)
	_bar(Rect2(190, y, panel_rect.size.x - 380, 34), 1.0 if m.broken else m.tension, color)
	_text(Vector2(panel_rect.size.x - 176, y + 30), "ĐỨT" if m.broken else "%s/%s" % [String.num(total, 1).trim_suffix(".0"), String.num(sim.load_limit, 1).trim_suffix(".0")], 34, UiKit.RED if hot or m.broken else UiKit.MUTED, 140, HORIZONTAL_ALIGNMENT_RIGHT)
	if m.overloaded and fmod(_time, 0.4) < 0.26:
		_text(Vector2(190, y + 29), "QUÁ TẢI", 32, UiKit.BONE, panel_rect.size.x - 380, HORIZONTAL_ALIGNMENT_CENTER)


func _pulse(rect: Rect2) -> void:
	var g := 10.0 + 8.0 * sin(_time * 7.0)
	_canvas.draw_rect(rect.grow(g), UiKit.TEAL, false, 7.0)


func _draw_brake() -> void:
	var on := m.braked
	var r := brake_rect
	_round(r, UiKit.AMBER.darkened(0.12) if on else UiKit.IRON, 30, 6, UiKit.AMBER if on else UiKit.IRON_LIGHT)
	var ink := UiKit.INK if on else UiKit.BONE
	var c := r.get_center() - Vector2(0, 36)
	# o khoa: dong khi phanh, mo khi tha
	_canvas.draw_arc(c + Vector2(0, -34 if on else -52), 34, PI, TAU, 24, ink, 13, true)
	_canvas.draw_line(c + Vector2(-34, -34 if on else -52), c + Vector2(-34, -10), ink, 13)
	if on:
		_canvas.draw_line(c + Vector2(34, -34), c + Vector2(34, -10), ink, 13)
	_round(Rect2(c + Vector2(-54, -16), Vector2(108, 82)), ink, 12)
	_text(Vector2(r.position.x, c.y + 142), "BỊ CAI XÍCH KHÓA" if m.locked else "ĐANG KHÓA" if on else "GIỮ PHANH" if sim.machines.size() == 1 else "PHANH", 50 if not m.locked else 38, ink, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if hint == "hold" or hint == "release":
		_pulse(r)


func _draw_fire() -> void:
	var r := fire_rect
	var c := r.get_center() - Vector2(0, 36)
	var text := ""
	var fill := UiKit.IRON
	var edge := UiKit.IRON_LIGHT
	var ink := UiKit.MUTED
	var amount := 0.0
	if m.broken:
		if m.repairing:
			text = "ĐANG NỐI"
			amount = 1.0 - m.repair_left / BattleSim.QUICK_REPAIR
		elif sim.quick_repairs > 0:
			text = "SỬA XÍCH"
			fill = UiKit.RED.darkened(0.25)
			edge = UiKit.RED
			ink = UiKit.BONE
		else:
			text = "TỰ NỐI %ds" % ceili(m.repair_left)
			amount = 1.0 - m.repair_left / BattleSim.SLOW_REPAIR
	else:
		match m.trap:
			BattleSim.Trap.READY:
				text = {"hammer": "THẢ BÚA", "spikes": "BẬT CHÔNG", "bridge": "HẤT CẦU", "ballista": "BẮN NỎ"}[m.kind]
				fill = UiKit.TEAL.darkened(0.15)
				edge = UiKit.TEAL.lightened(0.4 + 0.3 * sin(_time * 8.0))
				ink = UiKit.INK
			BattleSim.Trap.COOLDOWN:
				text = "ĐANG HỒI"
				amount = 1.0 - m.timer / sim.cooldown(m)
			BattleSim.Trap.RESET:
				text = "CHỜ CÂN LẠI"
			BattleSim.Trap.FIRING:
				text = "ĐÁNH!"
				ink = UiKit.BONE
			_:
				text = "NẠP %d%%" % roundi(minf(sim.lift(m) / sim.ready_at(m), 1.0) * 100.0)
				amount = minf(sim.lift(m) / sim.ready_at(m), 1.0)
	_round(r, fill, 30, 6, edge)
	if amount > 0.02:
		var h := (r.size.y - 16.0) * amount
		_round(Rect2(r.position.x + 8, r.end.y - 8 - h, r.size.x - 16, h), Color(UiKit.TEAL, 0.24), 24)
	_symbol(c, ink)
	for i in 2:
		var a := c + Vector2(0, 42 + i * 22)
		_canvas.draw_polyline(PackedVector2Array([a + Vector2(-28, -12), a + Vector2(0, 8), a + Vector2(28, -12)]), ink, 9, true)
	_text(Vector2(r.position.x, c.y + 142), text, 46, ink, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if hint == "fire":
		_pulse(r)


func _symbol(c: Vector2, ink: Color) -> void:
	match m.kind:
		"hammer":
			_canvas.draw_rect(Rect2(c + Vector2(-9, -96), Vector2(18, 62)), ink)
			_round(Rect2(c + Vector2(-62, -40), Vector2(124, 58)), ink, 10)
		"spikes":
			for i in 3:
				var x := (i - 1) * 46.0
				_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(x - 20, 16), c + Vector2(x, -84), c + Vector2(x + 20, 16)]), ink)
		"bridge":
			_canvas.draw_line(c + Vector2(-60, 10), c + Vector2(50, -66), ink, 22)
			_canvas.draw_line(c + Vector2(-70, 14), c + Vector2(66, 14), ink, 10)
		"ballista":
			_canvas.draw_arc(c + Vector2(0, 0), 58, PI * 1.12, PI * 1.88, 20, ink, 14, true)
			_canvas.draw_line(c + Vector2(0, 16), c + Vector2(0, -84), ink, 12)
			_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -74), c + Vector2(0, -108), c + Vector2(20, -74)]), ink)
