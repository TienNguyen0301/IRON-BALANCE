extends "res://game/flail/flail_hud.gd"
## Giao dien dau tay doi: hai thanh mau hai ben, dong ho o giua, nut no; them man ghep tran va man VS.

const Duel := preload("res://game/flail/duel_sim.gd")
const Ranks := preload("res://game/flail/ranks.gd")
const Campaign := preload("res://game/flail/campaign.gd")

var duel: Duel
var foe: Dictionary
var my_face := "hero/an"
var foe_face := "hero/linh"
var _shown := [1.0, 1.0]                 ## mau hien, tut dan theo mau that
var _hit := [0.0, 0.0]
var _cover: Control                      ## man ghep tran / VS
var searching := false
var _cancel := false
var _alarm := [0.0, 0.0]                 ## chan dung loe sang khi ben do vua dung no
var _white := 0.0                        ## chop trang luc ha guc
var _over: Control                       ## chu ket tran: HA GUC! / HET GIO!
var _beat := 0.0


func start(d: Duel, f: Dictionary, shell: BattleSim, face: String) -> void:
	duel = d
	foe = f
	my_face = face
	foe_face = face_of(f.hero, f.outfit)
	open(d.a.s, shell)
	_count.pivot_offset = Vector2(_count.size.x * 0.5, 180)


## Hai ben doi xung quanh dong ho, nen nut tam dung nam duoi thanh tren.
func layout() -> void:
	super.layout()
	var size := get_viewport().get_visible_rect().size
	_pause.custom_minimum_size = Vector2(104, 104)
	_pause.size = Vector2(104, 104)
	_pause.position = Vector2(size.x - 104 - 16, UiKit.safe_top(self) + 226)
	_banner.position.y = size.y * 0.25
	_count.pivot_offset = Vector2(size.x * 0.5, 180)


## Dem nguoc: moi so dap xuong mot nhip.
func countdown(text: String) -> void:
	if text == _count.text:
		return
	super.countdown(text)
	if text == "":
		return
	Sfx.play("tap", 0.8, 2.0)
	_count.scale = Vector2.ONE * 1.7
	create_tween().tween_property(_count, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Mot ben vua dung no.
func warn(theirs: bool) -> void:
	_alarm[int(theirs)] = 1.0


## Chu lon luc ket tran, chay theo gio that du ca canh dang cham lai.
func knock(text: String, color: Color, note_text := "") -> void:
	_pause.visible = false
	if _banner_run:
		_banner_run.kill()
	_banner.modulate.a = 0.0
	_white = 1.0 if note_text == "" else 0.0
	_over = Control.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_over)
	var size := get_viewport().get_visible_rect().size
	var l := _line(text, UiKit.fit(text, 150, size.x - 100.0, UiKit.title()), color, size.y * 0.20)
	l.add_theme_constant_override("outline_size", 40)
	_over.add_child(l)
	l.pivot_offset = Vector2(size.x * 0.5, 100)
	l.scale = Vector2.ONE * 2.6
	l.modulate.a = 0.0
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 1.0, 0.1)
	if note_text != "":
		var n := _line(note_text, UiKit.fit(note_text, 42, size.x - 80.0), UiKit.BONE, size.y * 0.20 + 200)
		_over.add_child(n)


func unknock() -> void:
	if _over:
		_over.queue_free()
		_over = null


static func face_of(who: String, wear: String) -> String:
	return Crew.portrait(who, wear)


func ouch(mine: bool) -> void:
	_hit[0 if mine else 1] = 1.0
	if mine:
		hurt()


func update(delta: float) -> void:
	super.update(delta)
	for i in 2:
		var x: Duel.Fighter = [duel.a, duel.b][i]
		# vet mau vua mat rut theo sau; da het mau thi thanh trong ngay, khong de vet con lai trong luc canh cham
		_shown[i] = move_toward(_shown[i], x.hp / x.full, delta * 0.9) if _shown[i] > x.hp / x.full and x.hp > 0.0 else x.hp / x.full
		_hit[i] = maxf(0.0, _hit[i] - delta * 4.0)
		_alarm[i] = maxf(0.0, _alarm[i] - delta * 1.1)
	_white = maxf(0.0, _white - delta * 5.0)
	var part: float = duel.a.hp / duel.a.full
	_beat = fmod(_beat + delta * 1.6, 1.0) if part > 0.0 and part < 0.25 and not duel.done else 0.0


## Het tran thi cat nut no.
func _has_dial() -> bool:
	return duel != null and not duel.done


func _low_life(_size: Vector2) -> void:
	pass                                 # vien do ve rieng trong _draw_all


## Dau hang co thanh tren rieng, ve trong _draw_all.
func _still() -> void:
	pass


func _draw_all() -> void:
	var size := _canvas.size
	var out := duel.clock > Duel.SHRINK and not duel.done and duel.a.at.distance_to(duel.middle) > duel.ring
	var glow := maxf(_lost_glow * 0.35, 0.22 * (1.0 - _beat) if _beat > 0.0 else 0.0)      # sap guc thi vien do dap theo nhip tim
	if out:
		glow = 0.42
	if glow > 0.0:
		for i in 6:
			_canvas.draw_rect(Rect2(Vector2.ONE * i * 14.0, size - Vector2.ONE * i * 28.0), Color(0.9, 0.12, 0.08, glow * (1.0 - i * 0.15)), false, 16.0)
	if _white > 0.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.97, 0.9, 0.40 * _white))
	var top := UiKit.safe_top(self)
	_canvas.draw_rect(Rect2(0, 0, size.x, top + 190), Color(UiKit.INK, 0.93))
	_canvas.draw_style_box(UiKit.kit("topbar"), Rect2(-6, top + 182, size.x + 12, 36))
	var c := Vector2(size.x * 0.5, top + 94)
	var wide := c.x - 84.0 - 20.0
	_fighter(0, Rect2(20, top + 24, wide, 140), my_face, Ranks.Me.title(), UiKit.TEAL)
	_fighter(1, Rect2(size.x - 20.0 - wide, top + 24, wide, 140), foe_face, foe.name, UiKit.RED)
	var left := ceili(maxf(0.0, Duel.TIME - duel.clock))
	var late := left <= 10
	var r := 66.0 * (1.0 + (0.08 * maxf(0.0, 1.0 - fmod(duel.clock, 1.0) * 3.0) if late and not duel.done else 0.0))
	_canvas.draw_circle(c, r, UiKit.IRON)
	_canvas.draw_arc(c, r - 4.0, -PI / 2, -PI / 2 + TAU * clampf(1.0 - duel.clock / Duel.TIME, 0.0, 1.0), 48, UiKit.RED if late else UiKit.AMBER, 9.0, true)
	_text(Vector2(c.x - 80, c.y + 19), str(left), 54, UiKit.RED if late else UiKit.BONE, 160, HORIZONTAL_ALIGNMENT_CENTER, 10)
	if out:
		_text(Vector2(0, top + 300), "RA KHỎI LỬA!", 60, UiKit.RED, size.x, HORIZONTAL_ALIGNMENT_CENTER, 20)
	if not duel.done:
		_draw_slam()


## Mot ben: chan dung, ten, mau, no. Ben doi thu lat guong.
func _fighter(i: int, r: Rect2, face: String, name_of: String, tone: Color) -> void:
	var x: Duel.Fighter = [duel.a, duel.b][i]
	var flip := i == 1
	var side := 124.0
	var part := x.hp / x.full
	var gone := x.hp <= 0.0
	var pic := Rect2(r.position.x if not flip else r.end.x - side, r.position.y + 6, side, side)
	if _alarm[i] > 0.0:
		_canvas.draw_style_box(UiKit.box(Color(UiKit.AMBER, 0.85 * _alarm[i]), 34), pic.grow(12.0 * _alarm[i]))
	_canvas.draw_style_box(UiKit.box(tone.darkened(0.65), 24, 5, tone if not gone else UiKit.MUTED), pic)
	_canvas.draw_texture_rect(UiKit.tex(face), pic.grow(-7), false, Color(0.38, 0.36, 0.40) if gone else Color(1, 1 - _hit[i] * 0.5, 1 - _hit[i] * 0.5))
	var bar := Rect2(r.position.x + (side + 14 if not flip else 0.0), r.position.y + 46, r.size.x - side - 14, 50)
	_fit_text(Vector2(bar.position.x, r.position.y + 34), name_of, 32, UiKit.BONE, bar.size.x, flip)
	_canvas.draw_style_box(UiKit.box(Color(0.06, 0.05, 0.06), 12, 3, UiKit.IRON_LIGHT), bar)
	var q := bar.grow(-5)
	_fill(q, _shown[i], Color(0.62, 0.54, 0.46), flip, false)
	_fill(q, part, tone if part > 0.3 else Color(1.0, 0.30, 0.20), flip, x.hp > 0.0)
	_text(Vector2(q.position.x + 12, q.end.y - 8), UiKit.num(ceili(x.hp)), 34, UiKit.BONE, q.size.x - 24, HORIZONTAL_ALIGNMENT_RIGHT if flip else HORIZONTAL_ALIGNMENT_LEFT, 12)
	var f := Rect2(bar.position.x, bar.end.y + 8, bar.size.x, 20)
	_canvas.draw_style_box(UiKit.box(Color(0.06, 0.05, 0.06), 8), f)
	var own: Color = Crew.HEROES[x.s.kit.get("hero", "an")].tone
	_fill(f.grow(-4), minf(1.0, x.s.fury), own.lerp(Color.WHITE, 0.25 + 0.25 * sin(_time * 9.0)) if x.s.fury >= 1.0 else own, flip, false)


static func width(full: float, v: float, alive: bool) -> float:
	return maxf(full * clampf(v, 0.0, 1.0), 10.0 if alive else 0.0)


## Ruot thanh. `alive`: con mau thi luon thay duoc it nhat mot vach, thanh chi trong khi mau dung bang 0.
func _fill(q: Rect2, v: float, color: Color, flip: bool, alive: bool) -> void:
	var w := width(q.size.x, v, alive)
	if w >= 2.0:
		_canvas.draw_style_box(UiKit.box(color, int(minf(9.0, w * 0.5))), Rect2(q.position.x if not flip else q.end.x - w, q.position.y, w, q.size.y))


## Ten dai thi thu nho lai cho vua o, khong cat chu.
func _fit_text(at: Vector2, text: String, size: int, color: Color, width: float, right: bool) -> void:
	_text(at, text, UiKit.fit(text, size, width), color, width, HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT, 8)


func duty() -> Array:
	return []


# --- ghep tran
func _sheet() -> Control:
	if _cover:
		_cover.queue_free()
	_cover = Control.new()
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_cover)
	_cover.add_child(UiKit.picture("bg_arena", 0.35))
	return _cover


func cancel() -> void:
	_cancel = true


## May tim doi thu: hinh luot qua trong vong, dong ho chay. Tra ve true khi tim xong, false neu nguoi choi huy.
func search(seconds: float) -> bool:
	searching = true
	var c := _sheet()
	var state := {"t": 0.0}
	var ids := Crew.HEROES.keys()
	var ring := Control.new()
	ring.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ring.anchor_top = 0.40
	ring.anchor_bottom = 0.40
	c.add_child(ring)
	var disc := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 48:                         # chan dung cat tron cho nam gon trong vong
		var u := Vector2.from_angle(TAU * i / 48.0)
		disc.append(u * 178.0)
		uv.append(Vector2(0.5, 0.5) + u * 0.5)
	ring.draw.connect(func() -> void:
		var t: float = state.t
		for i in 3:
			var k := fmod(t * 0.6 + i / 3.0, 1.0)
			ring.draw_arc(Vector2.ZERO, 190.0 + 230.0 * k, 0, TAU, 72, Color(UiKit.AMBER, 0.6 * (1.0 - k)), 8.0, true)
		ring.draw_circle(Vector2.ZERO, 196.0, Color(UiKit.INK, 0.95))
		ring.draw_colored_polygon(disc, Color.WHITE, uv, UiKit.tex("hero/" + String(ids[int(t * 9.0) % ids.size()])))
		ring.draw_arc(Vector2.ZERO, 190.0, 0, TAU, 64, UiKit.IRON_LIGHT, 14.0, true)
		ring.draw_arc(Vector2.ZERO, 190.0, t * 4.0, t * 4.0 + 1.8, 40, UiKit.AMBER, 14.0, true))
	c.add_child(_line("ĐANG TÌM ĐỐI THỦ", 64, UiKit.AMBER, 290, 0.40))
	var note := _line("", 40, UiKit.BONE, 385, 0.40)
	c.add_child(note)
	var r := Ranks.of(Ranks.cups())
	c.add_child(_line("%s  ·  %s điểm" % [Ranks.RANKS[r][0], UiKit.num(Ranks.cups())], 44, Ranks.RANKS[r][2], -330, 0.40))
	var b := UiKit.button("Hủy", cancel, false)
	b.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	b.offset_left = -200
	b.offset_right = 200
	b.offset_top = -330
	b.offset_bottom = -202
	c.add_child(b)
	while state.t < seconds and not _cancel:
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		var was := int(state.t * 2.0)
		state.t += get_process_delta_time()
		if int(state.t * 2.0) != was:
			Sfx.play("tap", 1.4, -14.0)
		note.text = "Cùng mức điểm  ·  0:%02d" % int(state.t)
		ring.queue_redraw()
	searching = false
	b.disabled = true
	return not _cancel


## Mot dong chu giua man, cach moc `from` (0 tren, 1 duoi) `y` diem.
func _line(text: String, size: int, color: Color, y: float, from := 0.0) -> Label:
	var l := UiKit.center(UiKit.label(text, size, color, true))
	l.add_theme_constant_override("outline_size", 20)
	l.add_theme_color_override("font_outline_color", UiKit.INK)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.anchor_top = from
	l.anchor_bottom = from
	l.offset_top = y
	l.offset_bottom = y + size * 1.4
	return l


## Hai ben lao vao, chu VS dap xuong.
func versus() -> void:
	var c := _sheet()
	var size := get_viewport().get_visible_rect().size
	var half := size.y * 0.5
	var mine := {"name": Ranks.Me.title(), "cups": Ranks.cups(), "hero": war.kit.get("hero", "an"), "arm": Campaign.weapon()}
	var cards := []
	for i in 2:
		var who: Dictionary = mine if i == 0 else foe
		var tone := UiKit.TEAL if i == 0 else UiKit.RED
		var p := Control.new()
		p.size = Vector2(size.x, 560)
		var y := half + 110.0 if i == 0 else half - 670.0
		p.position = Vector2(-size.x if i == 0 else size.x, y)
		c.add_child(p)
		var slab := Polygon2D.new()
		slab.polygon = PackedVector2Array([Vector2(0, 60), Vector2(size.x, 0), Vector2(size.x, 500), Vector2(0, 560)])
		slab.color = Color(tone.darkened(0.72), 0.94)
		p.add_child(slab)
		for e: Array in [[Vector2(0, 60), Vector2(size.x, 0)], [Vector2(0, 560), Vector2(size.x, 500)]]:
			var edge := Line2D.new()
			edge.points = PackedVector2Array(e)
			edge.width = 10
			edge.default_color = tone
			p.add_child(edge)
		var face := UiKit.icon(my_face if i == 0 else foe_face, 0)
		face.position = Vector2(30 if i == 0 else size.x - 510, 40)
		face.size = Vector2(480, 480)
		p.add_child(face)
		var t := VBoxContainer.new()
		t.position = Vector2(size.x - 540 if i == 0 else 40, 120)
		t.size = Vector2(500, 330)
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.add_theme_constant_override("separation", 14)
		p.add_child(t)
		t.add_child(UiKit.center(UiKit.label(who.name, UiKit.fit(who.name, 58, 450.0, UiKit.title()), UiKit.BONE, true)))
		var h: Dictionary = Crew.HEROES[who.hero]
		var skill := "%s  ·  %s" % [h.name, h.fury[0]]
		t.add_child(UiKit.center(UiKit.label(skill, UiKit.fit(skill, 34, 450.0), h.tone, true)))
		var r := HBoxContainer.new()
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		r.add_theme_constant_override("separation", 14)
		r.add_child(UiKit.icon("arena/rank_%d" % Ranks.of(who.cups), 96))
		var n := UiKit.label("%s điểm" % UiKit.num(who.cups), 42, UiKit.AMBER, true)
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(n)
		r.add_child(UiKit.icon("kit/arm_" + String(who.arm), 96))
		t.add_child(r)
		cards.append(p)
	var vs := UiKit.icon("arena/duel", 0)
	vs.size = Vector2(300, 300)
	vs.pivot_offset = vs.size * 0.5
	vs.position = Vector2(size.x * 0.5 - 150, half - 170)
	vs.scale = Vector2.ONE * 3.0
	vs.modulate.a = 0.0
	c.add_child(vs)
	var t := create_tween()
	t.set_parallel()
	for i in 2:
		t.tween_property(cards[i], "position:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(vs, "scale", Vector2.ONE, 0.28).set_delay(0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(vs, "modulate:a", 1.0, 0.12).set_delay(0.35)
	t.tween_callback(func() -> void: Sfx.play("whirl", 1.2, -4.0))
	t.tween_callback(func() -> void: Sfx.play("plate", 0.8, 3.0)).set_delay(0.55)
	await t.finished
	await get_tree().create_timer(1.7).timeout
	uncover()


func uncover() -> void:
	if _cover:
		var c := _cover
		_cover = null
		var t := create_tween()
		t.tween_property(c, "modulate:a", 0.0, 0.25)
		t.tween_callback(c.queue_free)
