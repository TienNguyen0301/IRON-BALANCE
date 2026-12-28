extends BattleHud
## Giao dien Bua Xich: tim, dot, chuoi, mau trum. Ca man hinh la cho keo nen khong co bang dieu khien.

const Sim := preload("res://game/flail/flail_sim.gd")
const Crew := preload("res://game/flail/crew.gd")
const LOW := 0.3                         ## con duoi chung nay phan mau thi bao dong

var war: Sim
var guide := 0.0                         ## > 0: dang chi cach keo
var finger := Vector2.INF
var note := ""                           ## loi nhac dau man
var note_left := 0.0
var goal := ""                           ## sao phu, hien o goc
var slam_at := Vector2.ZERO
var shy := 0.0                           ## 0..1: An dang nup duoi nut NEN, lam nut mo di
var _full := 0.0
var _combo_y := 0.0
var _nudge := 0.0
var _lost_glow := 0.0
var _pop := 0.0
var _flying: Array = []
var _drain := 1.0                        ## phan thanh mau dang rut dan
var _board: Control                      ## tam dung yen cua thanh tren
var _seen := []
static var _flats := {}
var _ring := {}
var _step := 0.0
var _dial: ColorRect                     ## vong tron cua nut no, hay vong huong dan luc moi choi
var _rim: ColorRect                      ## vien do luc thap mau
var marks: Array = []                    ## thanh mau cua lo, xe, trai: [cho tren man hinh, ti le, phe ta?]


func open(w: Sim, shell: BattleSim) -> void:
	war = w
	setup(shell)
	_skip.visible = false
	_flip.visible = false
	_rim = _plate(preload("res://game/flail/rim.gdshader"))
	_rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dial = _plate(preload("res://game/flail/dial.gdshader"))
	layout()


func layout() -> void:
	super.layout()
	panel_rect = Rect2(0, get_viewport().get_visible_rect().size.y, get_viewport().get_visible_rect().size.x, 0)
	_banner.position.y = get_viewport().get_visible_rect().size.y * 0.22
	slam_at = get_viewport().get_visible_rect().size - Vector2(150, 190)


## Cham vao nut NEN?
func on_slam(at: Vector2) -> bool:
	return at.distance_to(slam_at) < 135.0


func refuse() -> void:
	_nudge = 1.0


func hurt() -> void:
	_lost_glow = 1.0


func bump() -> void:
	_pop = 1.0


## Mau thap thi vien do dap nhu tim; vua trung don thi loe manh hon.
func _low_life(size: Vector2) -> void:
	var low := 0.0
	if war.life > 0 and float(war.life) / war.life_max <= LOW:
		low = 0.46 + 0.16 * sin(_time * 5.0)
	var k := maxf(low, _lost_glow * 0.62)
	_rim.visible = k > 0.0
	if k > 0.0:
		_ink(_rim, {"tone": Color(0.74, 0.0, 0.04, k), "size": size})


## Tam ve bang shader, nam ngay duoi `_canvas`.
func _plate(shader: Shader) -> ColorRect:
	var c := ColorRect.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.visible = false
	var m := ShaderMaterial.new()
	m.shader = shader
	c.material = m
	_canvas.get_parent().add_child(c)
	_canvas.get_parent().move_child(c, _canvas.get_index())
	return c


func _ink(on: ColorRect, what: Dictionary) -> void:
	var m := on.material as ShaderMaterial
	for k: String in what:
		m.set_shader_parameter(k, what[k])


func _seat(c: Vector2, side: float) -> void:
	_dial.size = Vector2.ONE * side
	_dial.position = c - _dial.size * 0.5
	_ink(_dial, {"side": side})


## Vat pham bay tu cho roi vao o cua no: Sat, tim, hay dom lua vao nut no.
func fly(kind: String, from: Vector2) -> void:
	if _flying.size() < 26:
		_flying.append({"kind": kind, "from": from, "t": 0.0, "bend": Vector2(randf_range(-160, 160), randf_range(-140, 40))})


func _spot(kind: String) -> Vector2:
	var top := UiKit.safe_top(self)
	return {"iron": Vector2(571, top + 113), "heart": Vector2(28 + 560.0 * war.life / war.life_max, top + 49)}.get(kind, slam_at)


func _draw_flying(delta: float) -> void:
	for f: Dictionary in _flying:
		f.t += delta * (2.3 if f.kind != "spark" else 2.9)
		var k: float = f.t * f.t
		var goal := _spot(f.kind)
		var mid: Vector2 = ((f.from as Vector2) + goal) * 0.5 + f.bend
		var at: Vector2 = (f.from as Vector2).lerp(mid, k).lerp(mid.lerp(goal, k), k)
		if f.kind == "iron":
			_canvas.draw_texture_rect(UiKit.tex("icon_iron"), Rect2(at - Vector2.ONE * 34, Vector2.ONE * 68), false)
		elif f.kind == "heart":
			_canvas.draw_texture_rect(UiKit.tex("relic/potion"), Rect2(at - Vector2.ONE * 44, Vector2.ONE * 88), false)
		else:
			var tone: Color = Crew.HEROES[war.kit.get("hero", "an")].tone
			_canvas.draw_circle(at, 15.0 - 6.0 * k, Color(tone, 0.45))
			_canvas.draw_circle(at, 8.0 - 3.0 * k, tone.lightened(0.5))
		if f.t >= 1.0:
			_ring[f.kind] = 1.0
	_flying = _flying.filter(func(f: Dictionary) -> bool: return f.t < 1.0)
	for k: String in _ring:              # o vua nhan loe len
		_ring[k] = maxf(0.0, _ring[k] - delta * 4.0)
		if _ring[k] > 0.0:
			_canvas.draw_arc(_spot(k), (118.0 if k == "spark" else 34.0) + 26.0 * (1.0 - _ring[k]), 0, TAU, 40, Color(1.0, 0.92, 0.6, _ring[k] * 0.8), 7.0, true)


func update(delta: float) -> void:
	_step = delta
	_drain = maxf(float(war.life) / war.life_max, _drain - delta * 0.55)
	_time += delta
	_lost_glow = maxf(0.0, _lost_glow - delta * 1.8)
	_pop = maxf(0.0, _pop - delta * 5.0)
	_nudge = maxf(0.0, _nudge - delta * 3.0)
	_full = _full + delta if war.fury >= 1.0 else 0.0
	note_left -= delta
	_still()
	_low_life(_canvas.size)
	_turn_dial()
	_canvas.queue_redraw()


## Thanh tren (mau, chang, Sat, so da ha) nam o tam rieng, chi ve lai khi co so nao doi. Tam `_canvas` ve tung khung chi con thu dang dong.
func _still() -> void:
	if _board == null:
		_board = Control.new()
		_board.set_anchors_preset(Control.PRESET_FULL_RECT)
		_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_canvas.get_parent().add_child(_board)
		_canvas.get_parent().move_child(_board, _canvas.get_index())
		_board.draw.connect(func() -> void:
			var top_layer := _canvas
			_canvas = _board                 # muon cac ham ve san co
			_draw_top()
			_canvas = top_layer)
	var now := [war.life, war.life_max, snappedf(_drain, 0.002), war.wave, war.iron, war.kills, _canvas.size, UiKit.safe_top(self)]
	if now != _seen:
		_seen = now
		_board.queue_redraw()


func _draw_all() -> void:
	var size := _canvas.size
	var top := UiKit.safe_top(self)
	for m: Array in marks:
		var r := Rect2(m[0] - Vector2(80, 13), Vector2(160, 26))
		_canvas.draw_style_box(_flat(Color(UiKit.INK, 0.9), 13), r)
		var tone := UiKit.RED if not m[2] or m[1] < 0.35 else UiKit.TEAL
		_canvas.draw_style_box(_flat(tone, 9), Rect2(r.position + Vector2(5, 5), Vector2(maxf(16.0, 150.0 * m[1]), 16)))
	_draw_flying(_step)
	_step = 0.0
	_draw_duty(top)
	var big := war.boss()
	if big:
		_boss_shown = lerpf(_boss_shown, big.hp / big.max_hp, 0.15)
		var bar := UiKit.bar(_canvas, "bar_boss", Rect2(40, top + 182, size.x - 80, 112), _boss_shown, "red")
		if big.plates > 0:
			_text(Vector2(bar.position.x, bar.end.y - 11), "GIÁP ×%d" % big.plates, 32, UiKit.TEAL, bar.size.x - 24, HORIZONTAL_ALIGNMENT_RIGHT, 12)
		_text(Vector2(bar.position.x + 26, bar.end.y - 11), sim.enemy_types[big.type].name.to_upper(), 32, UiKit.BONE, bar.size.x - (230.0 if big.plates > 0 else 52.0), HORIZONTAL_ALIGNMENT_LEFT, 12)
		if war.balls.any(func(b: Sim.Ball) -> bool: return b.held != null):
			var r := Rect2(size.x * 0.5 - 300, size.y * 0.36, 600, 100)
			var got := UiKit.bar(_canvas, "bar_gate", r, war.tug / 5.0, "teal")
			_text(Vector2(got.position.x, got.end.y - 12), "KÉO RA XA!", 44, UiKit.BONE, got.size.x, HORIZONTAL_ALIGNMENT_CENTER, 14)
	else:
		_boss_shown = 1.0
	var tip := top + (276.0 if big == null else 306.0)      # loi nhac nam ngay duoi muc tieu, chua nua duoi man hinh cho ngon tay
	var telling := note_left > 0.0 and guide <= 0.0
	if war.combo >= 3:
		var k := 1.0 + 0.25 * _pop
		var want := 0.0 if big == null else 64.0      # co thanh trum thi dung duoi thanh do; nhuong cho loi nhac va chu lon dang hien, troi xuong chu khong nhay
		if telling:
			want = tip - 98.0 - top
		if _banner.modulate.a > 0.1:
			want = maxf(want, _banner.position.y + _banner.size.y - 205.0 - top)
		_combo_y = lerpf(_combo_y, want, 0.2)
		top += _combo_y
		_canvas.draw_set_transform(Vector2(size.x - 40, top + 330), 0.0, Vector2.ONE * k)      # phong bang phep bien hinh: doi co chu moi khung la phai ve lai net chu, rat cham
		_text(Vector2(-600, 0), "%d" % war.combo, 120, UiKit.AMBER, 600, HORIZONTAL_ALIGNMENT_RIGHT, 28)
		_canvas.draw_set_transform(Vector2.ZERO)
		_text(Vector2(0, top + 376), "liên tiếp", 36, UiKit.BONE, size.x - 40, HORIZONTAL_ALIGNMENT_RIGHT, 12)
		_canvas.draw_rect(Rect2(size.x - 220, top + 392, 180.0 * war.combo_left / 1.6, 10), UiKit.AMBER)
	if telling:
		var a := clampf(note_left / 0.4, 0.0, 1.0)
		var wide := UiKit.bold().get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		var room := size.x - 56.0 - 52.0
		var two := wide > room
		var box := Rect2(28, tip, minf(wide, room) + 52.0, 118 if two else 72)
		_canvas.draw_style_box(UiKit.box(Color(UiKit.INK, 0.84 * a), 22, 3, Color(UiKit.BONE, 0.25 * a)), box)
		_canvas.draw_multiline_string(UiKit.bold(), box.position + Vector2(26, 49), note, HORIZONTAL_ALIGNMENT_LEFT, room + 4.0, 36, 2, Color(UiKit.BONE, a))
	if guide > 0.0:
		_draw_guide(size)
	else:
		_draw_slam()


func _draw_top() -> void:
	var size := _canvas.size
	var top := UiKit.safe_top(self)
	_canvas.draw_rect(Rect2(0, 0, size.x, top + 150), Color(UiKit.INK, 0.93))
	_canvas.draw_style_box(UiKit.kit("topbar"), Rect2(-6, top + 142, size.x + 12, 36))
	_draw_life(Rect2(28, top + 20, 560, 58))
	if war.endless():
		_text(Vector2(28, top + 128), "VÔ TẬN · ĐỢT %d" % (war.wave + 1), 36, UiKit.BONE)
	else:
		_text(Vector2(28, top + 128), ("CHẶNG %d/%d" if war.stage else "ĐỢT %d/%d") % [war.wave + 1, war.wave_count()], 36, UiKit.BONE, 224)
		var wide := minf(78.0, 270.0 / war.wave_count() - 6.0)
		for i in war.wave_count():
			_canvas.draw_texture_rect(UiKit.sheet("pip_on" if i <= war.wave else "pip_off"), Rect2(262 + i * (wide + 6.0), top + 96, wide, 38), false)
	if war.iron > 0:
		_canvas.draw_texture_rect(UiKit.tex("icon_iron"), Rect2(546, top + 88, 50, 50), false)
		_text(Vector2(602, top + 128), UiKit.num(war.iron), 36, UiKit.BONE)
	_text(Vector2(size.x - 420, top + 66), str(war.kills), 60, UiKit.AMBER, 230, HORIZONTAL_ALIGNMENT_RIGHT, 12)
	_text(Vector2(size.x - 420, top + 122), "đã hạ", 34, UiKit.MUTED, 230, HORIZONTAL_ALIGNMENT_RIGHT)


## Khung mau phang dung di dung lai: moi mau mot cai, khong tao moi tung khung.
static func _flat(color: Color, radius: int, border := 0, edge := Color.BLACK) -> StyleBoxFlat:
	var key := [color, radius, border, edge]
	if not _flats.has(key):
		_flats[key] = UiKit.box(color, radius, border, edge)
	return _flats[key]


## Dong nhiem vu duoi thanh tren: viec phai lam va con bao nhieu.
func duty() -> Array:
	if war.over():
		return []
	if war.stage and String(war.mission.type) in ["march", "keys", "boss"]:
		var n := war.goals.size()
		if war.wave < n and not war.goals[war.wave].done:
			var g := war.goals[war.wave]
			if g.kind == "key" and g.lit:
				return ["Hạ lính để gỡ bánh răng" if g.blocked else "Đứng yên để gỡ bánh răng", "", g.heat, g.blocked]
			if g.kind == "key":
				return ["Lấy bánh răng mở cổng", "%d/%d" % [war.goals.filter(func(o: Sim.Goal) -> bool: return o.done).size(), n], -1.0, false]
			if g.blocked and g.lit:
				return ["Hạ lính quanh đài lửa", "", g.heat, true]
			return ["Đang thắp lửa" if g.lit and war.an.distance_to(g.at) < 1.9 else "Đứng vào vòng để thắp" if g.lit else "Tới đài lửa", "", g.heat, false]
		return ["Tới chỗ trùm" if String(war.mission.type) == "boss" else "Đi qua cổng", "", -1.0, false]
	match String(war.mission.type):
		"core":
			var o := war.ward()
			return ["Bảo vệ", "%d / %d" % [ceili(o.hp), roundi(o.max_hp)], o.hp / o.max_hp, o.hp < o.max_hp * 0.35]
		"cart":
			var o := war.ward()
			return ["Đứng gần để đẩy xe" if not o.moving and not war.foes.is_empty() else "Đưa xe tới cổng", "còn %d m" % ceili(o.full - o.gone), o.gone / o.full, o.hp < o.max_hp * 0.35]
		"camps":
			return ["Phá trại địch", "còn %d" % war.things.size(), -1.0, false]
		"survive":
			return ["Trụ vững", "%d giây" % ceili(maxf(0.0, war.left)), clampf(war.left / float(war.mission.time), 0.0, 1.0), false]
		"fall":
			var n := war.quota()
			return ["Hất xuống dung nham" if war.land.lava else "Hất xuống vực", "%d/%d" % [mini(war.fell, n), n], minf(1.0, float(war.fell) / n), false]
	return []


func _draw_duty(top: float) -> void:
	var d := duty()
	if d.is_empty() or war.boss():
		return
	var r := Rect2(28, top + 190, 560, 74)
	_canvas.draw_style_box(_flat(Color(UiKit.INK, 0.84), 22, 3, Color(UiKit.RED if d[3] else UiKit.AMBER, 0.8)), r)
	if d[2] >= 0.0:
		_canvas.draw_style_box(_flat(Color(UiKit.RED if d[3] else UiKit.TEAL, 0.30), 18), Rect2(r.position + Vector2(5, 5), Vector2(maxf(36.0, (r.size.x - 10) * d[2]), r.size.y - 10)))
	var much := UiKit.bold().get_string_size(d[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
	_text(r.position + Vector2(24, 50), d[0], 34, UiKit.BONE, r.size.x - 62.0 - much, HORIZONTAL_ALIGNMENT_LEFT, 10)
	_text(r.position + Vector2(0, 50), d[1], 38, UiKit.RED if d[3] else UiKit.AMBER, r.size.x - 22, HORIZONTAL_ALIGNMENT_RIGHT, 10)


## Vong tron nam duoi lop chu: luc moi choi la vong chi cach quay, sau do la nut no.
func _turn_dial() -> void:
	_dial.visible = _has_dial()
	if not _dial.visible:
		return
	var none := Color(0, 0, 0, 0)
	if guide > 0.0:
		_seat(Vector2(_canvas.size.x * 0.5, _canvas.size.y * 0.80), 360.0)
		_ink(_dial, {"r": 120.0, "thick": 18.0, "back_r": 0.0, "core_r": 0.0, "back": none, "core": none, "track": Color(UiKit.INK, 0.6), "arc": UiKit.AMBER,
			"turn": fmod((_time * 5.0 - 2.4) / TAU + 0.25, 1.0), "len": 2.4 / TAU, "more_len": 0.0, "more": none, "knob": UiKit.BONE, "knob_rim": UiKit.INK})
		return
	var full := war.fury >= 1.0
	var r := 104.0 * (1.0 + (0.05 * sin(_full * 9.0) if full else 0.0))
	var see := 1.0 - 0.72 * shy
	var tone: Color = Crew.HEROES[war.kit.get("hero", "an")].tone
	_seat(slam_at + Vector2(sin(_nudge * 30.0) * 10.0 * _nudge, 0), 300.0)
	_ink(_dial, {"r": r + 2.0, "thick": 14.0, "back_r": r + 14.0, "back": Color(UiKit.INK, 0.9 * see), "core_r": r - 8.0, "core": Color(tone.darkened(0.45), see) if full else Color(0.20, 0.175, 0.19, see),
		"track": Color(0.35, 0.31, 0.31, see), "arc": tone if full else tone.darkened(0.2), "turn": 0.0, "len": minf(1.0, war.fury) if war.fury > 0.01 else 0.0,
		"more": Color(1.0, 0.95, 0.78) if war.fury > 1.0 else none, "more_len": war.fury - 1.0, "knob": none, "knob_rim": none})


func _has_dial() -> bool:
	return true


## Nut no: hinh va ten theo nhan vat. Vong thu nhat day la dung duoc, vong thu hai day thi don manh gap ruoi.
func _draw_slam() -> void:
	var full := war.fury >= 1.0
	var r := 104.0 * (1.0 + (0.05 * sin(_full * 9.0) if full else 0.0))
	var c := slam_at + Vector2(sin(_nudge * 30.0) * 10.0 * _nudge, 0)
	var see := 1.0 - 0.72 * shy
	var who: Dictionary = Crew.HEROES[war.kit.get("hero", "an")]
	var art := UiKit.tex("arena/fury_" + String(war.kit.get("hero", "an")))
	var side := 178.0 * (1.0 + (0.04 * sin(_full * 9.0) if full else 0.0))
	_canvas.draw_texture_rect(art, Rect2(c - Vector2(side * 0.5, side * 0.5 + 12.0), Vector2.ONE * side), false, Color(1, 1, 1, see) if full else Color(0.50, 0.48, 0.52, see))
	_text(Vector2(c.x - 140, c.y + 92), String(who.fury[0]).to_upper(), 34, UiKit.BONE if full else UiKit.MUTED, 280, HORIZONTAL_ALIGNMENT_CENTER, 14)
	if war.fury >= 2.0:
		var tag := Rect2(c.x - 58, c.y - r - 44, 116, 54)
		_canvas.draw_style_box(_flat(UiKit.AMBER, 18, 4, UiKit.INK), tag)
		_text(tag.position + Vector2(0, 40), "×1,5", 36, UiKit.INK, tag.size.x, HORIZONTAL_ALIGNMENT_CENTER)


## Thanh mau: so ro rang, phan vua mat con sang mot luc roi moi rut.
func _draw_life(r: Rect2) -> void:
	var k := float(war.life) / war.life_max
	_canvas.draw_style_box(_flat(Color(0.09, 0.07, 0.08), 16, 4, Color(0.55, 0.42, 0.25)), r)
	var inner := r.grow(-7.0)
	for o: Array in [[_drain, Color(1.0, 0.86, 0.66)], [k, Color(0.90, 0.22, 0.18) if k < 0.35 else Color(0.32, 0.74, 0.30)]]:
		if o[0] > 0.0:
			_canvas.draw_style_box(_flat(o[1], 10), Rect2(inner.position, Vector2(maxf(18.0, inner.size.x * float(o[0])), inner.size.y)))
	if k > 0.0:
		_canvas.draw_style_box(_flat(Color(1, 1, 1, 0.20), 8), Rect2(inner.position + Vector2(5, 4), Vector2(maxf(8.0, inner.size.x * k - 10.0), inner.size.y * 0.32)))
	var text := "%d / %d" % [war.life, war.life_max]
	var wide := UiKit.bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	var at := Vector2(r.get_center().x - wide * 0.5, r.get_center().y + 12.0)
	_canvas.draw_string_outline(UiKit.bold(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 10, UiKit.INK)
	_canvas.draw_string(UiKit.bold(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)


## Ngon tay ve vong tron: nhin la biet phai lam gi.
func _draw_guide(size: Vector2) -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.80)
	_text(Vector2(0, c.y - 190), "XOAY NGÓN TAY ĐỂ QUAY BÚA", 48, UiKit.BONE, size.x, HORIZONTAL_ALIGNMENT_CENTER, 20)
	_text(Vector2(0, c.y + 222), "Chạm chỗ nào cũng được", 36, UiKit.AMBER, size.x, HORIZONTAL_ALIGNMENT_CENTER, 14)
