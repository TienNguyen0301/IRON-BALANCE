extends "res://game/flail/flail_hud.gd"
## Giao dien dau tay doi: hai thanh mau hai ben, dong ho o giua, nut no; them man ghep tran va man VS.

const Duel := preload("res://game/flail/duel_sim.gd")
const Ranks := preload("res://game/flail/ranks.gd")
const Campaign := preload("res://game/flail/campaign.gd")

signal cancelled

var duel: Duel
var foe: Dictionary
var my_face := "hero/an"
var foe_face := "hero/linh"
var _shown := [1.0, 1.0]                 ## mau hien, tut dan theo mau that
var _hit := [0.0, 0.0]
var _cover: Control                      ## man ghep tran / VS


func start(d: Duel, f: Dictionary, shell: BattleSim, face: String) -> void:
	duel = d
	foe = f
	my_face = face
	foe_face = face_of(f.hero, f.outfit)
	open(d.a.s, shell)


static func face_of(who: String, wear: String) -> String:
	return "hero/" + (wear if wear in ["dongson", "aodai"] and Crew.fits(who, wear) else who)


func ouch(mine: bool) -> void:
	_hit[0 if mine else 1] = 1.0
	if mine:
		hurt()


func update(delta: float) -> void:
	super.update(delta)
	for i in 2:
		var x: Duel.Fighter = [duel.a, duel.b][i]
		_shown[i] = move_toward(_shown[i], x.hp / x.full, delta * 0.45) if _shown[i] > x.hp / x.full else x.hp / x.full
		_hit[i] = maxf(0.0, _hit[i] - delta * 4.0)


func _draw_all() -> void:
	var size := _canvas.size
	if _lost_glow > 0.0:
		for i in 6:
			_canvas.draw_rect(Rect2(Vector2.ONE * i * 14.0, size - Vector2.ONE * i * 28.0), Color(0.9, 0.12, 0.08, _lost_glow * (0.35 - i * 0.05)), false, 16.0)
	var top := UiKit.safe_top(self)
	_canvas.draw_rect(Rect2(0, 0, size.x, top + 190), Color(UiKit.INK, 0.93))
	_canvas.draw_style_box(UiKit.kit("topbar"), Rect2(-6, top + 182, size.x + 12, 36))
	_fighter(0, Rect2(20, top + 24, 370, 140), my_face, Ranks.Me.title(), UiKit.TEAL)
	_fighter(1, Rect2(size.x - 390 - 140, top + 24, 370, 140), foe_face, foe.name, UiKit.RED)
	var left := ceili(maxf(0.0, Duel.TIME - duel.clock))
	var c := Vector2((390.0 + size.x - 530.0) * 0.5, top + 94)
	_canvas.draw_circle(c, 66.0, UiKit.IRON)
	_canvas.draw_arc(c, 62.0, -PI / 2, -PI / 2 + TAU * clampf(1.0 - duel.clock / Duel.TIME, 0.0, 1.0), 48, UiKit.RED if left <= 10 else UiKit.AMBER, 9.0, true)
	_text(Vector2(c.x - 80, c.y + 19), str(left), 54, UiKit.RED if left <= 10 else UiKit.BONE, 160, HORIZONTAL_ALIGNMENT_CENTER, 10)
	if duel.clock > Duel.SHRINK and not duel.done:
		var out := duel.a.at.distance_to(duel.middle) > duel.ring
		_text(Vector2(0, top + 290), "RA KHỎI LỬA!" if out else "Vòng lửa đang khép", 56 if out else 38, UiKit.RED if out else UiKit.AMBER, size.x, HORIZONTAL_ALIGNMENT_CENTER, 18)
	_draw_slam()


## Mot ben: chan dung, ten, mau, no. Ben doi thu lat guong.
func _fighter(i: int, r: Rect2, face: String, name_of: String, tone: Color) -> void:
	var x: Duel.Fighter = [duel.a, duel.b][i]
	var flip := i == 1
	var side := 124.0
	var pic := Rect2(r.position.x if not flip else r.end.x - side, r.position.y + 6, side, side)
	_canvas.draw_style_box(UiKit.box(tone.darkened(0.65), 24, 5, tone), pic)
	_canvas.draw_texture_rect(UiKit.tex(face), pic.grow(-7), false, Color(1, 1 - _hit[i] * 0.5, 1 - _hit[i] * 0.5))
	var bar := Rect2(r.position.x + (side + 12 if not flip else 0.0), r.position.y + 50, r.size.x - side - 12, 38)
	_text(Vector2(bar.position.x, r.position.y + 38), name_of, 31, UiKit.BONE, bar.size.x, HORIZONTAL_ALIGNMENT_RIGHT if flip else HORIZONTAL_ALIGNMENT_LEFT, 8)
	var draw := func(v: float, color: Color, q: Rect2) -> void:
		var w: float = q.size.x * clampf(v, 0.0, 1.0)
		if w > 4.0:
			_canvas.draw_style_box(UiKit.box(color, 9), Rect2(q.position.x if not flip else q.end.x - w, q.position.y, w, q.size.y))
	_canvas.draw_style_box(UiKit.box(Color(0.06, 0.05, 0.06), 12, 3, UiKit.IRON_LIGHT), bar)
	var q := bar.grow(-5)
	draw.call(_shown[i], Color(1.0, 0.92, 0.75), q)
	draw.call(x.hp / x.full, tone if x.hp / x.full > 0.3 else Color(1.0, 0.30, 0.20), q)
	var f := Rect2(bar.position.x, bar.end.y + 8, bar.size.x, 18)
	_canvas.draw_style_box(UiKit.box(Color(0.06, 0.05, 0.06), 8), f)
	draw.call(minf(1.0, x.s.fury), Crew.HEROES[x.s.kit.get("hero", "an")].tone, f.grow(-4))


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


## May tim doi thu: hinh luot qua, dong ho chay. Tra ve true khi tim xong, false neu nguoi choi huy.
func search(seconds: float) -> bool:
	var c := _sheet()
	var size := get_viewport().get_visible_rect().size
	var state := {"t": 0.0, "stop": false}
	var ring := Control.new()
	ring.position = Vector2(size.x * 0.5, size.y * 0.40)
	c.add_child(ring)
	ring.draw.connect(func() -> void:
		var t: float = state.t
		for i in 3:
			var k := fmod(t * 0.6 + i / 3.0, 1.0)
			ring.draw_arc(Vector2.ZERO, 190.0 + 230.0 * k, 0, TAU, 72, Color(UiKit.TEAL, 0.7 * (1.0 - k)), 8.0, true)
		ring.draw_circle(Vector2.ZERO, 196.0, Color(UiKit.INK, 0.95))
		ring.draw_arc(Vector2.ZERO, 190.0, t * 4.0, t * 4.0 + 4.2, 64, UiKit.AMBER, 14.0, true)
		var id: String = Crew.HEROES.keys()[int(t * 9.0) % 5]
		ring.draw_texture_rect(UiKit.tex("hero/" + id), Rect2(-160, -170, 320, 320), false, Color(1, 1, 1, 0.9)))
	var title := _line("ĐANG TÌM ĐỐI THỦ", 64, UiKit.AMBER, size.y * 0.40 + 290)
	c.add_child(title)
	var note := _line("", 40, UiKit.BONE, size.y * 0.40 + 385)
	c.add_child(note)
	var mine := _line("%s  ·  %d điểm" % [Ranks.RANKS[Ranks.of(Ranks.cups())][0], Ranks.cups()], 40, Ranks.RANKS[Ranks.of(Ranks.cups())][2], size.y * 0.40 - 420)
	c.add_child(mine)
	var b := UiKit.button("Hủy", func() -> void: state.stop = true, false)
	b.position = Vector2(size.x * 0.5 - 200, size.y - 330)
	b.size = Vector2(400, 128)
	c.add_child(b)
	while state.t < seconds and not state.stop:
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		var was := int(state.t * 2.0)
		state.t += get_process_delta_time()
		if int(state.t * 2.0) != was:
			Sfx.play("tap", 1.4, -14.0)
		note.text = "Hạng gần bạn  ·  0:%02d" % int(state.t)
		ring.queue_redraw()
	return not state.stop


func _line(text: String, size: int, color: Color, y: float) -> Label:
	var l := UiKit.center(UiKit.label(text, size, color, true))
	l.add_theme_constant_override("outline_size", 20)
	l.add_theme_color_override("font_outline_color", UiKit.INK)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = y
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
		t.add_child(UiKit.center(UiKit.label(who.name, 58, UiKit.BONE, true)))
		var h: Dictionary = Crew.HEROES[who.hero]
		t.add_child(UiKit.center(UiKit.label("%s  ·  %s" % [h.name, h.fury[0]], 34, h.tone, true)))
		var r := HBoxContainer.new()
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		r.add_theme_constant_override("separation", 14)
		r.add_child(UiKit.icon("arena/rank_%d" % Ranks.of(who.cups), 96))
		var n := UiKit.label("%d điểm" % who.cups, 42, UiKit.AMBER, true)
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
