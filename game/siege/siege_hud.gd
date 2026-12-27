extends BattleHud
## Bang dieu khien che do Thu Thanh: Sat, ba the bay, nut HAT. Hop thoai va thanh tren dung chung voi BattleHud.

const Sim := preload("res://game/siege/siege_sim.gd")

var war: Sim
var card_rects: Array[Rect2] = []
var fling_rect := Rect2()
var iron_at := Vector2.ZERO
var held_card := -1                      ## the dang keo hoac dang chon
var selling := -1                        ## gia ban khi dang cam mot bay da dat
var glide := []                          ## huong dan: [tu, toi, hinh]
var aiming := {}                         ## dang keo HAT: {from, at, hits}; hits < 0 la dang huy
var _reroll: Button
var _speed: Button
var _iron_shown := 0.0
var _iron_pop := 0.0
var _poor := 0.0

signal reroll_pressed
signal speed_pressed


func open(w: Sim, shell: BattleSim) -> void:
	war = w
	_iron_shown = w.iron
	setup(shell)
	_reroll = UiKit.button("Đổi thẻ  −%d" % Sim.REROLL, func() -> void: reroll_pressed.emit(), false, "restart")
	_reroll.add_theme_font_size_override("font_size", 34)
	_reroll.add_theme_constant_override("icon_max_width", 44)
	add_child(_reroll)
	_speed = UiKit.button("×1", func() -> void: speed_pressed.emit())
	_speed.add_theme_font_size_override("font_size", 44)
	add_child(_speed)
	move_child(_card, -1)
	layout()


func layout() -> void:
	super.layout()
	var size := get_viewport().get_visible_rect().size
	panel_rect = Rect2(0, size.y * 0.745, size.x, size.y * 0.255)
	var y := panel_rect.position.y + 44.0
	var bottom := size.y - 22.0
	var fw := 300.0
	fling_rect = Rect2(size.x - 22.0 - fw, y, fw, bottom - y)
	var left := 22.0
	var w := (fling_rect.position.x - 12.0 - left - 16.0) / 3.0
	var cy := y + 100.0
	card_rects.clear()
	for i in 3:
		card_rects.append(Rect2(left + i * (w + 8.0), cy, w, bottom - cy))
	iron_at = Vector2(left + 50.0, y + 44.0)
	if _reroll:
		_reroll.position = Vector2(card_rects[2].end.x - 330.0, y - 2.0)
		_reroll.size = Vector2(330, 92)
		_reroll.custom_minimum_size = Vector2(330, 92)
		_speed.position = Vector2(size.x - 140, UiKit.safe_top(self) + 214)
		_speed.custom_minimum_size = Vector2(124, 100)
		_speed.size = Vector2(124, 100)
	_skip.position = Vector2(size.x * 0.5 - 270, panel_rect.position.y - 190)
	_banner.position.y = size.y * 0.30


func _place_card() -> void:
	_card.reset_size()
	# day ngam: khung chu nam duoi, chua phan duong co dam linh can nhin
	_card.position = Vector2(30, panel_rect.position.y - _card.size.y - 40.0 if hint == "fling" else UiKit.safe_top(self) + 226)


func tell(text: String, foot: String) -> void:
	_card_text.text = text
	_card_foot.text = foot
	_card_foot.visible = foot != ""
	_card.visible = true
	_place_card()
	_place_card.call_deferred()


## Tat dong chu lon giua man hinh, de nhin ro duong ngam.
func hush() -> void:
	if _banner_run:
		_banner_run.kill()
	_banner.modulate.a = 0.0


func set_speed(k: int) -> void:
	_speed.text = "×%d" % k


func poor() -> void:
	_poor = 0.5


func update(delta: float) -> void:
	_time += delta
	_poor = maxf(0.0, _poor - delta)
	_iron_pop = maxf(0.0, _iron_pop - delta * 4.0)
	_iron_shown = move_toward(_iron_shown, war.iron, maxf(delta * 40.0, absf(war.iron - _iron_shown) * delta * 8.0))
	_gate_shown = lerpf(_gate_shown, war.gate_hp / war.gate_max, 1.0 - exp(-8.0 * delta))
	_skip.visible = war.phase in [Sim.Phase.PREP, Sim.Phase.BREAK] and _modal == null and not _card.visible
	if _skip.visible:
		_skip.text = "Gọi địch ngay  %d" % ceili(war.timer)
	_reroll.disabled = war.iron < Sim.REROLL or selling >= 0
	_canvas.queue_redraw()


## Mot dong Sat bay tu cho dich guc ve o dem.
func coin(from: Vector2) -> void:
	var c := UiKit.icon("icon_iron", 46)
	c.size = Vector2(46, 46)
	c.position = from - Vector2(23, 23)
	add_child(c)
	var t := create_tween()
	t.tween_property(c, "position", from + Vector2(randf_range(-40, 40), -60), 0.16).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "position", iron_at - Vector2(23, 23), 0.36).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void:
		_iron_pop = 1.0
		c.queue_free())


func _draw_all() -> void:
	_draw_status()
	var p := panel_rect
	_canvas.draw_rect(p, UiKit.INK)
	_canvas.draw_style_box(UiKit.kit("console"), Rect2(-4, p.position.y - 66.0, p.size.x + 8, p.size.y + 70.0))
	_draw_foe()
	var ink := UiKit.RED if _poor > 0.0 and fmod(_poor, 0.2) > 0.1 else UiKit.AMBER
	var t := UiKit.tex("icon_iron")
	var big := 84.0 + 16.0 * _iron_pop
	_canvas.draw_texture_rect(t, Rect2(iron_at - Vector2.ONE * big * 0.5, Vector2.ONE * big), false)
	_text(iron_at + Vector2(56, 22), "%d" % roundi(_iron_shown), 64, ink, -1.0, HORIZONTAL_ALIGNMENT_LEFT, 14)
	if selling >= 0:
		_draw_sell()
	else:
		for i in 3:
			_draw_card(i)
	_draw_fling()
	_draw_band()
	if not glide.is_empty():
		var k := fmod(_time, 1.5) / 1.1
		if k < 1.0:
			var e := smoothstep(0.0, 1.0, k)
			var c := (glide[0] as Vector2).lerp(glide[1], e)
			if glide[2] == "":               # day keo na: mot dau ngon tay keo day xuong
				_rope(glide[0], c, UiKit.AMBER)
			else:
				_icon(glide[2], c, 170.0, Color(1, 1, 1, 0.85))
				_picture("mark_arrow", c + Vector2(0, -120), 90)


## Thanh mau cong, dot va ngoi sao, lay so tu luat moi.
func _draw_status() -> void:
	sim.gate_hp = war.gate_hp
	sim.gate_max = war.gate_max
	sim.wave = war.wave
	sim.level.waves = war.level.waves
	_draw_top()


func _draw_foe() -> void:
	var big := war.boss()
	if big == null:
		_boss_shown = 1.0
		return
	_boss_shown = lerpf(_boss_shown, big.hp / big.max_hp, 0.15)
	var bar := UiKit.bar(_canvas, "bar_boss", Rect2(40, UiKit.safe_top(self) + 204, panel_rect.size.x - 200, 112), _boss_shown, "red")
	if war.guard.has(big.id):
		# con khien thi thanh mau nhuong cho cho thanh khien
		UiKit.bar(_canvas, "bar_boss", Rect2(40, UiKit.safe_top(self) + 204, panel_rect.size.x - 200, 112), war.guard[big.id] / war.guard_max, "amber")
		_text(Vector2(bar.position.x + 26, bar.end.y - 11), "KHIÊN DÀY: ném lính vào để phá!", 36, UiKit.BONE, -1.0, HORIZONTAL_ALIGNMENT_LEFT, 14)
		return
	_text(Vector2(bar.position.x + 26, bar.end.y - 11), sim.enemy_types[big.type].name.to_upper(), 32, UiKit.BONE, -1.0, HORIZONTAL_ALIGNMENT_LEFT, 12)


func _icon(kind: String, c: Vector2, size: float, tint := Color.WHITE) -> void:
	_canvas.draw_texture_rect(UiKit.tex("siege/trap_" + kind), Rect2(c - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, tint)


func _draw_card(i: int) -> void:
	var r := card_rects[i]
	var kind := war.shop[i]
	var cost := war.price(kind)
	var rich := war.iron >= cost
	var mine := i == held_card
	var twin := false                    # tren san co cai cung loai cap 1: mua la ghep duoc ngay
	for t in war.pads:
		twin = twin or t != null and t.kind == kind and t.level == 1
	var k := UiKit.kit("btn_teal" if mine else "btn_amber" if twin and rich else "btn_idle", 0.62)
	_canvas.draw_style_box(k, r)
	var tint := Color.WHITE if rich else Color(0.72, 0.68, 0.70)
	if mine:
		tint.a = 0.4
	var size := minf(r.size.x - 14.0, r.size.y - 120.0)
	_icon(kind, Vector2(r.get_center().x, (r.position.y + 30.0 + r.end.y - 100.0) * 0.5), size, tint)
	_text(Vector2(r.position.x, r.end.y - 74), war.spec(kind).name, 36, UiKit.BONE if rich else UiKit.MUTED, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 14)
	var ink := UiKit.AMBER if rich else UiKit.RED
	if twin and rich and not mine:
		_text(Vector2(r.position.x, r.position.y + 62), "GHÉP", 32, UiKit.TEAL, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 14)
	_canvas.draw_texture_rect(UiKit.tex("icon_iron"), Rect2(r.get_center().x - 52, r.end.y - 66, 44, 44), false, tint)
	_text(Vector2(r.get_center().x, r.end.y - 30), str(cost), 40, ink, -1.0, HORIZONTAL_ALIGNMENT_LEFT, 14)


func _draw_sell() -> void:
	var r := Rect2(card_rects[0].position, Vector2(card_rects[2].end.x - card_rects[0].position.x, card_rects[0].size.y))
	_canvas.draw_style_box(UiKit.kit("btn_red", 0.8), r)
	_text(Vector2(r.position.x, r.get_center().y - 6), "THẢ VÀO ĐÂY ĐỂ BÁN", 44, UiKit.BONE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 14)
	_text(Vector2(r.position.x, r.get_center().y + 58), "+%d Sắt" % selling, 48, UiKit.AMBER, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 14)


func _rope(from: Vector2, to: Vector2, ink: Color) -> void:
	_canvas.draw_line(from, to, UiKit.INK, 30.0, true)
	_canvas.draw_line(from, to, ink, 16.0, true)
	_canvas.draw_circle(from, 20.0, UiKit.INK)
	_canvas.draw_circle(from, 13.0, ink)
	_canvas.draw_circle(to, 50.0, UiKit.INK)
	_canvas.draw_circle(to, 41.0, ink)
	_canvas.draw_circle(to, 30.0, Color(UiKit.BONE, 0.85))


func _draw_band() -> void:
	if aiming.is_empty():
		return
	var ink := UiKit.MUTED if aiming.hits < 0 else UiKit.AMBER if aiming.hits > 0 else UiKit.BONE
	_rope(aiming.from, aiming.at, ink)


func _draw_fling() -> void:
	var r := fling_rect
	r.position += Vector2(sin(_denied * 55.0) * 34.0 * _denied, 0.0)
	var full := war.charge >= 0.999
	var n := war.on_plate().size() if full and war.phase == Sim.Phase.WAVE else 0
	var beat := full and n > 0 and fmod(_time, 0.4) < 0.26
	var k := UiKit.kit("btn_amber" if beat else "btn_teal" if full else "btn_idle")
	_canvas.draw_style_box(k, r)
	var face := k.inside(r)
	if not full:
		var h := face.size.y * war.charge
		_canvas.draw_rect(Rect2(face.position.x, face.end.y - h, face.size.x, h), Color(UiKit.TEAL, 0.28))
		_canvas.draw_rect(Rect2(face.position.x, face.end.y - h, face.size.x, 5), Color(UiKit.TEAL, 0.8))
	var c := face.get_center()
	_text(Vector2(face.position.x - 14, c.y - 10), "HẤT!" if full else "HẤT", 76, UiKit.BONE if full else UiKit.MUTED, face.size.x + 28, HORIZONTAL_ALIGNMENT_CENTER, 18)
	var note := "%d%%" % floori(war.charge * 100.0) if not full else "Chờ lính" if n == 0 else "%d lính!" % n if fmod(_time, 2.0) < 1.0 else "KÉO ngắm"
	if not aiming.is_empty():
		note = "Thả để hủy" if aiming.hits < 0 else "Thả để ném"
	_text(Vector2(face.position.x - 14, c.y + 50), note, 34, UiKit.BONE, face.size.x + 28, HORIZONTAL_ALIGNMENT_CENTER, 14)
	if hint == "fling":
		_pulse(r)
