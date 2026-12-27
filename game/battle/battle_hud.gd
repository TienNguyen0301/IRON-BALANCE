class_name BattleHud
extends CanvasLayer
## Thanh tren, bang dieu khien duoi, the huong dan va hop ket thuc. Chi doc BattleSim va phat tin hieu.

signal pause_pressed
signal skip_pressed
signal flip_pressed
signal card_picked(i: int)

const PANEL_TOP := 0.62

const Juice := preload("res://game/core/juice.gd")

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
var _banner_run: Tween
var _count: Label
var _time := 0.0
var _gate_shown := 1.0
var _gauge_y := 0.0
var _boss_shown := 1.0
var _denied := 0.0                      ## con lac nut bao "chua danh duoc"
var _denied_at := 0


func setup(s: BattleSim) -> void:
	sim = s
	m = sim.machine
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_all)
	add_child(_canvas)
	_pause = UiKit.round_button("pause", func() -> void: pause_pressed.emit(), 124.0)
	add_child(_pause)
	_skip = UiKit.button("Gọi địch ngay", func() -> void: skip_pressed.emit(), true)
	_skip.custom_minimum_size = Vector2(540, 112)
	_skip.add_theme_font_size_override("font_size", 38)
	add_child(_skip)
	_flip = UiKit.image_button("swap", "ĐỔI BÊN", func() -> void: flip_pressed.emit())
	_flip.visible = sim.diverter
	add_child(_flip)
	_banner = UiKit.label("", 76, UiKit.AMBER, true)
	_banner.add_theme_constant_override("outline_size", 22)
	_banner.add_theme_color_override("font_outline_color", UiKit.INK)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0
	var fade := GradientTexture2D.new()      # dai toi mo hai dau, chu noi tren moi loai san
	fade.width = 128
	fade.height = 4
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	fade.gradient.colors = PackedColorArray([Color(UiKit.INK, 0.0), Color(UiKit.INK, 0.72), Color(UiKit.INK, 0.72), Color(UiKit.INK, 0.0)])
	var strip := StyleBoxTexture.new()
	strip.texture = fade
	strip.content_margin_top = 12
	strip.content_margin_bottom = 16
	_banner.add_theme_stylebox_override("normal", strip)
	add_child(_banner)
	_count = UiKit.label("", 260, UiKit.BONE, true)
	_count.add_theme_constant_override("outline_size", 40)
	_count.add_theme_color_override("font_outline_color", UiKit.INK)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_count)
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", UiKit.kit("hint"))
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
	var m0 := 26.0
	var base := panel_rect.position.y + 60.0          # duoi go da cua ban dieu khien
	var extra := 114.0 if sim.machines.size() > 1 else 0.0
	tab_rects.clear()
	if extra > 0.0:
		var n := sim.machines.size()
		var tw := (size.x - m0 * 2.0 - 12.0 * (n - 1)) / n
		for i in n:
			tab_rects.append(Rect2(m0 + i * (tw + 12.0), base, tw, 108.0))
	_gauge_y = base + 4.0 + extra
	var y := _gauge_y + 158.0
	var h := size.y - y - 24.0
	var side := 176.0 if sim.diverter else 0.0
	var w := size.x - m0 * 2.0 - side - 14.0
	brake_rect = Rect2(m0, y, w * 0.54, h)
	fire_rect = Rect2(size.x - m0 - w * 0.46, y, w * 0.46, h)
	if sim.level.get("no_brake", false):              # man dau chi hoc danh bua
		brake_rect = Rect2()
		fire_rect = Rect2(m0, y, size.x - m0 * 2.0, h)
	_flip.position = Vector2(brake_rect.end.x + 6.0, y + h * 0.5 - 105.0)
	_flip.size = Vector2(side + 2.0, 210.0)
	_pause.position = Vector2(size.x - 124 - 16, top + 14)
	_skip.position = Vector2(size.x * 0.5 - 270, panel_rect.position.y - 196)
	_banner.position = Vector2(0, size.y * 0.24)
	_banner.size.x = size.x
	_count.position = Vector2(0, size.y * 0.27)
	_count.size.x = size.x
	_card_text.custom_minimum_size.x = size.x - 60 - 104
	_place_card()


func update(delta: float) -> void:
	_time += delta
	_denied = maxf(0.0, _denied - delta)
	_gate_shown = lerpf(_gate_shown, sim.gate_hp / sim.gate_max, 1.0 - exp(-8.0 * delta))
	_skip.visible = (sim.phase == BattleSim.Phase.PREP or sim.phase == BattleSim.Phase.BREAK) and _modal == null and not _card.visible
	if _skip.visible:
		_skip.text = "Gọi địch ngay  %d" % ceili(sim.timer)
	_flip.disabled = m.flip > 0.0 or m.broken or m.trap in [BattleSim.Trap.READY, BattleSim.Trap.FIRING]
	_canvas.queue_redraw()


func deny(i: int) -> void:
	_denied = 0.35
	_denied_at = i


func _wobble(i: int) -> Vector2:
	return Vector2(sin(_denied * 55.0) * 34.0 * _denied, 0.0) if _denied > 0.0 and i == _denied_at else Vector2.ZERO


func select(i: int) -> void:
	selected = i
	m = sim.machines[i]


func banner(text: String, color := UiKit.AMBER) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	if _banner_run:
		_banner_run.kill()
	_banner.reset_size()
	_banner.size.x = get_viewport().get_visible_rect().size.x
	_banner.pivot_offset = _banner.size * 0.5
	_banner.scale = Vector2(1.25, 1.25)
	var t := create_tween()
	_banner_run = t
	t.tween_property(_banner, "modulate:a", 1.0, 0.12)
	t.parallel().tween_property(_banner, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
	_card.position = Vector2(30, panel_rect.position.y - _card.size.y - 74)


func hide_card() -> void:
	_card.visible = false
	hint = ""


func close_modal() -> void:
	if _modal:
		var gone := _modal
		_modal = null
		if DisplayServer.get_name() == "headless":
			gone.queue_free()
			return
		gone.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		gone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t := gone.create_tween().set_ignore_time_scale(true)
		t.tween_property(gone, "modulate:a", 0.0, 0.12)
		t.tween_callback(gone.queue_free)


## Bang hien ra: nen toi mo dan, bang phong nhe tu giua. Bang cao hon cho trong thi thu nho cho vua.
func _rise_up(center: Control, inside: Control) -> void:
	if _banner_run:                      # chu lon giua man dang hien thi tat, khong nam sau bang
		_banner_run.kill()
	_banner.modulate.a = 0.0
	var look := {"k": 1.0}
	var fit := func() -> void:
		UiKit.squeeze(center, inside, _modal.size.y * (1.0 - center.anchor_top) if is_instance_valid(_modal) else center.size.y, look.k)
	center.resized.connect(fit)
	inside.resized.connect(fit)
	if DisplayServer.get_name() == "headless":
		return
	_modal.modulate.a = 0.0
	look.k = 0.86
	var t := _modal.create_tween().set_parallel().set_ignore_time_scale(true)
	t.tween_property(_modal, "modulate:a", 1.0, 0.12)
	t.tween_method(func(k: float) -> void:
		look.k = k
		fit.call(), 0.86, 1.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Hop giua man hinh: tieu de, cac dong noi dung va danh sach nut [chu, ham, noi bat, ky hieu].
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
		center.anchor_top = 0.31              # nhan vat trong tranh nam nua tren
	_modal.add_child(center)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", -46)      # bang ten de len mep khung
	center.add_child(stack)
	var plate := UiKit.panel("plate_win" if color == UiKit.AMBER else "plate_lose")
	plate.custom_minimum_size = Vector2(960, 150)
	plate.z_index = 1
	stack.add_child(plate)
	var head := UiKit.center(UiKit.label(title, 60, UiKit.BONE, true))
	head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_theme_constant_override("outline_size", 16)
	head.add_theme_color_override("font_outline_color", UiKit.INK)
	plate.add_child(head)
	var box := UiKit.panel("window")
	box.custom_minimum_size.x = 960
	stack.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 24)
	box.add_child(v)
	for c in body:
		v.add_child(c)
	var late := 0.16
	for c in body:                           # sao dat duoc bat ra lan luot
		var star := c.find_child("Star", false, false) as Control
		if star:
			Juice.pop(star, late)
			late += 0.14
	for b: Array in buttons:
		var one := UiKit.button(b[0], b[1], b[2])
		v.add_child(one)
		if b[2]:
			Juice.shine(one)
	_rise_up(center, stack)


## Ba the ve tay: cham de lay, hoac bo qua.
func show_cards(ids: Array[String], all: Dictionary = Cards.ALL) -> void:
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
	_rise_up(center, v)
	v.add_child(UiKit.center(UiKit.label("CHỌN MỘT NÂNG CẤP", 64, UiKit.AMBER, true)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for i in ids.size():
		var d: Dictionary = all[ids[i]]
		var b := TextureButton.new()
		b.texture_normal = UiKit.tex("card_" + ids[i])
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.custom_minimum_size = Vector2(336, 830)
		b.pressed.connect(func() -> void: card_picked.emit(i))
		row.add_child(b)
		UiKit.springy(b)
		Juice.pop(b, i * 0.05)
		var head := UiKit.center(UiKit.label(d.name, 36, UiKit.BONE, true))
		head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		head.position = Vector2(48, 82)
		head.size = Vector2(240, 92)
		b.add_child(head)
		var text := UiKit.center(UiKit.label(d.text, 36))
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
	s.name = "Star"
	s.custom_minimum_size = Vector2(72, 72)
	s.draw.connect(func() -> void: UiKit.star(s, Vector2(36, 38), 34, done))
	row.add_child(s)
	var l := UiKit.label(text, 38, UiKit.BONE if done else UiKit.MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_FILL
	row.add_child(l)
	return row


# --- ve
func _draw_all() -> void:
	_draw_top()
	_draw_boss()
	var p := panel_rect
	_canvas.draw_rect(p, UiKit.INK)
	_canvas.draw_style_box(UiKit.kit("console"), Rect2(-4, p.position.y - 66.0, p.size.x + 8, p.size.y + 70.0))
	_draw_tabs()
	_draw_gauge()
	_draw_tension()
	_draw_brake()
	_draw_fire()


func _text(at: Vector2, text: String, size: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, outline := 0) -> void:
	if width > 0.0:                          # dai qua cho thi nho chu lai, khong de cat cut
		size = UiKit.fit(text, size, width)
	if outline > 0:
		_canvas.draw_string_outline(UiKit.bold(), at, text, align, width, size, outline, UiKit.INK)
	_canvas.draw_string(UiKit.bold(), at, text, align, width, size, color)


## Ve hinh vua khit trong o vuong canh `size`, giu ti le.
func _picture(id: String, c: Vector2, size: float, tint := Color.WHITE) -> void:
	var t := UiKit.sheet(id)
	var box := t.get_size() * size / maxf(t.get_width(), t.get_height())
	_canvas.draw_texture_rect(t, Rect2(c - box * 0.5, box), false, tint)


func _draw_top() -> void:
	var top := UiKit.safe_top(self)
	var w := panel_rect.size.x
	_canvas.draw_rect(Rect2(0, 0, w, top + 176), Color(UiKit.INK, 0.93))
	_canvas.draw_style_box(UiKit.kit("topbar"), Rect2(-6, top + 168, w + 12, 36))
	var r := sim.gate_hp / sim.gate_max
	var low := r <= 0.35
	var bar := UiKit.bar(_canvas, "bar_gate", Rect2(12, top + 4, w - 172, 113), _gate_shown, "red" if low else "amber")
	var mark := bar.position.x + bar.size.x * 0.7
	_canvas.draw_line(Vector2(mark, bar.position.y), Vector2(mark, bar.end.y), Color(UiKit.INK, 0.8), 4)
	_canvas.draw_style_box(UiKit.box(Color(UiKit.INK, 0.78), 14), Rect2(bar.position.x + 8, bar.position.y + 3, 212, bar.size.y - 6))
	_text(Vector2(bar.position.x + 24, bar.end.y - 9), "%d / %d" % [ceili(sim.gate_hp), sim.gate_max], 34, UiKit.BONE, -1.0, HORIZONTAL_ALIGNMENT_LEFT, 12)
	_picture("mark_star", Vector2(mark, bar.end.y + 6), 46, Color.WHITE if r >= 0.7 else Color(0.35, 0.33, 0.35))
	_text(Vector2(150, top + 156), "ĐỢT %d/%d" % [sim.wave + 1, sim.wave_count()], 36, UiKit.BONE)
	for i in sim.wave_count():
		_canvas.draw_texture_rect(UiKit.sheet("pip_on" if i <= sim.wave else "pip_off"), Rect2(350 + i * 102, top + 124, 92, 42), false)


func _draw_boss() -> void:
	var big := sim.boss()
	if big == null:
		_boss_shown = 1.0
		return
	_boss_shown = lerpf(_boss_shown, big.hp / big.max_hp, 0.15)
	var bar := UiKit.bar(_canvas, "bar_boss", Rect2(40, panel_rect.position.y - 196.0, panel_rect.size.x - 80, 122), _boss_shown, "red")
	_text(Vector2(bar.position.x + 26, bar.end.y - 11), sim.enemy_types[big.type].name.to_upper(), 32, UiKit.BONE, -1.0, HORIZONTAL_ALIGNMENT_LEFT, 12)


## The A/B/C: hinh bay, muc nap, trang thai. Cham de chon, vuot xuong tren the de danh ngay.
func _draw_tabs() -> void:
	for i in tab_rects.size():
		var k := sim.machines[i]
		var r := tab_rects[i]
		r.position += _wobble(i)
		var on := i == selected
		var ready_now := k.trap == BattleSim.Trap.READY
		var alarm := k.warned > 0.0 or k.broken or k.overloaded
		var frame := "tab_alarm" if alarm and fmod(_time, 0.4) < 0.26 else "tab_on" if on else "tab_ready" if ready_now else "tab"
		_canvas.draw_style_box(UiKit.kit(frame, 0.0, Color.WHITE if on or ready_now or alarm else Color(0.72, 0.72, 0.75)), r)
		_text(r.position + Vector2(34, 72), "ABC"[i], 52, UiKit.AMBER if on else UiKit.MUTED)
		_picture("repair" if k.broken else "trap_" + k.kind, r.position + Vector2(112, 53), 74, Color.WHITE if on or ready_now or k.broken else Color(0.75, 0.75, 0.78))
		var state: String = sim.spec(k).short
		if k.broken:
			state = "ĐỨT!"
		elif k.warned > 0.0:
			state = "ĐỠ: %d" % ceili(k.warned)
		elif ready_now:
			state = "CHỐT"
		elif _nags(k):
			state = "NHẢ!" if k.braked else "GIỮ!"
		_text(r.position + Vector2(156, 52), state, 34, UiKit.BONE if alarm else UiKit.TEAL if ready_now else UiKit.BONE, r.size.x - 180)
		var bar := Rect2(r.position + Vector2(156, 64), Vector2(r.size.x - 196, 18))
		_canvas.draw_style_box(UiKit.box(Color(0.09, 0.075, 0.08), 9), bar)
		var amount := 1.0 if ready_now else minf(sim.lift(k) / sim.ready_at(k), 1.0)
		if amount > 0.03:
			_canvas.draw_style_box(UiKit.kit("fill_teal", 18.0 / 47.0), Rect2(bar.position, Vector2(maxf(bar.size.x * amount, 18.0), 18.0)))
		if k.braked:
			_picture("lock_closed", r.position + Vector2(r.size.x - 22, 26), 52)


## Kim lech ve ben nao thi san ben do dang di xuong. Vung mau xanh la muc chot bay.
func _draw_gauge() -> void:
	var y := _gauge_y
	var rect := Rect2(150, y, panel_rect.size.x - 300, 86)
	var frame := UiKit.kit("bar_balance")
	var bar := frame.inside(rect)
	var mid := bar.get_center()
	var dir := -1.0 if m.side == BattleSim.LEFT else 1.0
	_canvas.draw_rect(bar, Color(0.09, 0.075, 0.08))
	var half := bar.size.x * 0.5 - 22.0
	var zone := half * (1.0 - sim.ready_at(m)) + 22.0
	var zx := bar.position.x if dir < 0.0 else bar.end.x - zone
	var latched := m.trap == BattleSim.Trap.READY
	_canvas.draw_style_box(UiKit.kit("fill_teal", bar.size.y / 47.0, Color.WHITE if latched else Color(0.55, 0.6, 0.62)), Rect2(zx, bar.position.y, zone, bar.size.y))
	_canvas.draw_style_box(frame, rect)
	var nx := mid.x - m.x * half
	_canvas.draw_line(mid, Vector2(nx, mid.y), UiKit.BONE, 8)
	_picture("needle", Vector2(nx, mid.y), 104)
	for lane in 2:
		var heavy: bool = m.loads[lane] > m.loads[1 - lane]
		var x := 26.0 if lane == 0 else panel_rect.size.x - 146.0
		_text(Vector2(x, y + 64), String.num(m.loads[lane], 1).trim_suffix(".0"), 60, UiKit.MUTED if not heavy else UiKit.TEAL if lane == m.side else UiKit.RED, 120, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_tension() -> void:
	var y := _gauge_y + 96.0
	var total: float = m.loads[0] + m.loads[1]
	var hot := total > sim.load_limit
	var bar := UiKit.bar(_canvas, "bar_chain", Rect2(150, y, panel_rect.size.x - 300, 49), 1.0 if m.broken else m.tension, "red" if m.tension > 0.6 or m.broken else "amber")
	_text(Vector2(26, y + 36), "XÍCH", 32, UiKit.MUTED, 120, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(panel_rect.size.x - 146, y + 36), "ĐỨT" if m.broken else "%s/%s" % [String.num(total, 1).trim_suffix(".0"), String.num(sim.load_limit, 1).trim_suffix(".0")], 32, UiKit.RED if hot or m.broken else UiKit.MUTED, 120, HORIZONTAL_ALIGNMENT_CENTER)
	if m.overloaded and fmod(_time, 0.4) < 0.26:
		_text(Vector2(bar.position.x, bar.end.y - 2), "QUÁ TẢI", 32, UiKit.BONE, bar.size.x, HORIZONTAL_ALIGNMENT_CENTER, 12)


func _pulse(rect: Rect2) -> void:
	_picture("mark_arrow", Vector2(rect.get_center().x, rect.position.y + 6.0 + 12.0 * sin(_time * 6.0)), 110)


## Nut lon: khung, muc nap dang len tu day, hinh va chu.
func _draw_button(r: Rect2, frame: String, pic: String, text: String, amount := 0.0, tint := Color.WHITE, ink := UiKit.BONE, size := 44, note := "") -> void:
	var k := UiKit.kit(frame)
	_canvas.draw_style_box(k, r)
	var face := k.inside(r)
	if amount > 0.02:
		var h := face.size.y * amount
		_canvas.draw_rect(Rect2(face.position.x, face.end.y - h, face.size.x, h), Color(UiKit.TEAL, 0.26))
		_canvas.draw_rect(Rect2(face.position.x, face.end.y - h, face.size.x, 5), Color(UiKit.TEAL, 0.8))
	var words := 80.0 if note == "" else 122.0
	var pic_size := minf(face.size.y - words - 4.0, 190.0)
	_picture(pic, Vector2(face.get_center().x, face.position.y + 16.0 + (face.size.y - words) * 0.5), pic_size, tint)
	if note != "":
		_text(Vector2(face.position.x - 14, face.end.y - 70), note, 32, ink, face.size.x + 28, HORIZONTAL_ALIGNMENT_CENTER, 14)
	_text(Vector2(face.position.x - 14, face.end.y - 18), text, size, ink, face.size.x + 28, HORIZONTAL_ALIGNMENT_CENTER, 16)


## Nut tu bao khi nao nen giu, khi nao nen nha va vi sao; khong can thi mo di.
func _draw_brake() -> void:
	if not brake_rect.has_area():
		return
	var on := m.braked
	var say := sim.advice(m)
	var blink := fmod(_time, 0.5) < 0.32
	var frame := "btn_amber" if on else "btn_idle"
	var text := "ĐANG GIỮ" if on else "PHANH"
	var note := "SÀN ĐỨNG YÊN" if on else "CHƯA CẦN GIỮ"
	var calm := not on
	if m.locked:
		frame = "btn_red"
		text = "KẸT PHANH"
		note = "CHÚA XÍCH KHÓA"
		calm = false
	elif say[0] == "hold" and not on:
		frame = "btn_amber" if blink else "btn_idle"
		text = "GIỮ!"
		note = say[1]
		calm = false
	elif say[0] == "release" and on:
		frame = "btn_red" if blink else "btn_amber"
		text = "NHẢ RA!"
		note = say[1]
	_draw_button(brake_rect, frame, "lock_closed" if on else "lock_open", text, 0.0, Color(0.72, 0.72, 0.75) if calm else Color.WHITE, UiKit.MUTED if calm else UiKit.BONE, 44, note)
	if hint == "hold" or hint == "release" or hint == "" and _nags(m) and Progress.current_level <= 10:
		_pulse(brake_rect)


## Phanh dang o sai trang thai so voi loi khuyen.
func _nags(k: BattleSim.Machine) -> bool:
	var say := sim.advice(k)[0]
	return say == "hold" and not k.braked or say == "release" and k.braked


func _draw_fire() -> void:
	var text := ""
	var frame := "btn_off"
	var pic := "trap_" + m.kind
	var amount := 0.0
	var tint := Color(0.62, 0.62, 0.66)
	var ink := UiKit.MUTED
	if m.broken:
		pic = "repair"
		if m.repairing:
			text = "ĐANG NỐI"
			amount = 1.0 - m.repair_left / BattleSim.QUICK_REPAIR
		elif sim.quick_repairs > 0:
			text = "SỬA XÍCH"
			frame = "btn_red"
			tint = Color.WHITE
			ink = UiKit.BONE
		else:
			text = "TỰ NỐI %ds" % ceili(m.repair_left)
			amount = 1.0 - m.repair_left / BattleSim.SLOW_REPAIR
	else:
		match m.trap:
			BattleSim.Trap.READY:
				text = {"hammer": "THẢ BÚA", "spikes": "BẬT CHÔNG", "bridge": "HẤT CẦU", "ballista": "BẮN NỎ"}[m.kind]
				frame = "btn_teal"
				tint = Color.WHITE
				ink = UiKit.BONE
			BattleSim.Trap.COOLDOWN:
				text = "ĐANG HỒI"
				amount = 1.0 - m.timer / sim.cooldown(m)
			BattleSim.Trap.RESET:
				text = "CHỜ CÂN LẠI"
			BattleSim.Trap.FIRING:
				text = "ĐÁNH!"
				frame = "btn_teal"
				ink = UiKit.BONE
			_:
				amount = minf(sim.lift(m) / sim.ready_at(m), 1.0)
				text = "NẠP %d%%" % roundi(amount * 100.0)
				frame = "btn_charge"
				tint = Color(0.85, 0.85, 0.88)
	var r := fire_rect
	r.position += _wobble(selected)
	_draw_button(r, frame, pic, text, amount, tint, ink, 40)
	if _denied > 0.0 and selected == _denied_at:
		_canvas.draw_style_box(UiKit.box(Color(UiKit.RED, 0.10), 26, 8, Color(UiKit.RED, _denied / 0.35)), r.grow(-4.0))
	if hint == "fire":
		_pulse(fire_rect)
