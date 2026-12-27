extends BattleHud
## Giao dien Bua Xich: tim, dot, chuoi, mau trum. Ca man hinh la cho keo nen khong co bang dieu khien.

const Sim := preload("res://game/flail/flail_sim.gd")

var war: Sim
var guide := 0.0                         ## > 0: dang chi cach keo
var finger := Vector2.INF
var _heart: PackedVector2Array
var _lost_glow := 0.0
var _pop := 0.0


func open(w: Sim, shell: BattleSim) -> void:
	war = w
	for i in 28:
		var a := TAU * i / 28.0
		_heart.append(Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))))
	setup(shell)
	_skip.visible = false
	_flip.visible = false
	layout()


func layout() -> void:
	super.layout()
	panel_rect = Rect2(0, get_viewport().get_visible_rect().size.y, get_viewport().get_visible_rect().size.x, 0)
	_banner.position.y = get_viewport().get_visible_rect().size.y * 0.22


func hurt() -> void:
	_lost_glow = 1.0


func bump() -> void:
	_pop = 1.0


func update(delta: float) -> void:
	_time += delta
	_lost_glow = maxf(0.0, _lost_glow - delta * 1.8)
	_pop = maxf(0.0, _pop - delta * 5.0)
	_canvas.queue_redraw()


func _draw_all() -> void:
	var size := _canvas.size
	if _lost_glow > 0.0:                 # vien do khi mat tim
		for i in 6:
			_canvas.draw_rect(Rect2(Vector2.ONE * i * 14.0, size - Vector2.ONE * i * 28.0), Color(0.9, 0.12, 0.08, _lost_glow * (0.5 - i * 0.08)), false, 16.0)
	var top := UiKit.safe_top(self)
	_canvas.draw_rect(Rect2(0, 0, size.x, top + 150), Color(UiKit.INK, 0.93))
	_canvas.draw_style_box(UiKit.kit("topbar"), Rect2(-6, top + 142, size.x + 12, 36))
	for i in war.hearts_max:
		_draw_heart(Vector2(62 + i * 84, top + 48), 2.3, i < war.hearts)
	_text(Vector2(28, top + 128), "ĐỢT %d/%d" % [war.wave + 1, war.wave_count()], 36, UiKit.BONE)
	for i in war.wave_count():
		_canvas.draw_texture_rect(UiKit.sheet("pip_on" if i <= war.wave else "pip_off"), Rect2(222 + i * 86, top + 96, 78, 38), false)
	_text(Vector2(size.x - 420, top + 66), str(war.kills), 60, UiKit.AMBER, 230, HORIZONTAL_ALIGNMENT_RIGHT, 12)
	_text(Vector2(size.x - 420, top + 122), "đã hạ", 34, UiKit.MUTED, 230, HORIZONTAL_ALIGNMENT_RIGHT)
	var big := war.boss()
	if big:
		_boss_shown = lerpf(_boss_shown, big.hp / big.max_hp, 0.15)
		var bar := UiKit.bar(_canvas, "bar_boss", Rect2(40, top + 182, size.x - 80, 112), _boss_shown, "red")
		_text(Vector2(bar.position.x + 26, bar.end.y - 11), sim.enemy_types[big.type].name.to_upper(), 32, UiKit.BONE, -1.0, HORIZONTAL_ALIGNMENT_LEFT, 12)
		if war.balls.any(func(b: Sim.Ball) -> bool: return b.held != null):
			var r := Rect2(size.x * 0.5 - 300, size.y * 0.36, 600, 100)
			var got := UiKit.bar(_canvas, "bar_gate", r, war.tug / 5.0, "teal")
			_text(Vector2(got.position.x, got.end.y - 12), "KÉO RA XA!", 44, UiKit.BONE, got.size.x, HORIZONTAL_ALIGNMENT_CENTER, 14)
	else:
		_boss_shown = 1.0
	if war.combo >= 3:
		var k := 1.0 + 0.25 * _pop
		_text(Vector2(0, top + 330), "%d" % war.combo, roundi(120 * k), UiKit.AMBER, size.x - 40, HORIZONTAL_ALIGNMENT_RIGHT, 28)
		_text(Vector2(0, top + 376), "liên tiếp", 36, UiKit.BONE, size.x - 40, HORIZONTAL_ALIGNMENT_RIGHT, 12)
		_canvas.draw_rect(Rect2(size.x - 220, top + 392, 180.0 * war.combo_left / 1.6, 10), UiKit.AMBER)
	if guide > 0.0:
		_draw_guide(size)


func _draw_heart(at: Vector2, k: float, on: bool) -> void:
	var p := PackedVector2Array()
	for q in _heart:
		p.append(at + q * k)
	_canvas.draw_colored_polygon(p, Color(0.93, 0.25, 0.2) if on else Color(0.25, 0.21, 0.22))
	p.append(p[0])
	_canvas.draw_polyline(p, UiKit.INK, 6.0, true)
	if on:
		_canvas.draw_circle(at + Vector2(-7, -8) * k * 0.9, 3.2 * k, Color(1, 0.75, 0.7, 0.8))


## Ngon tay ve vong tron: nhin la biet phai lam gi.
func _draw_guide(size: Vector2) -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.80)
	var a := _time * 5.0
	_canvas.draw_arc(c, 120.0, 0.0, TAU, 48, Color(UiKit.INK, 0.6), 22.0, true)
	_canvas.draw_arc(c, 120.0, a - 2.4, a, 32, UiKit.AMBER, 12.0, true)
	var tip := c + Vector2.from_angle(a) * 120.0
	_canvas.draw_circle(tip, 48.0, UiKit.INK)
	_canvas.draw_circle(tip, 39.0, UiKit.BONE)
	_text(Vector2(0, c.y - 190), "XOAY NGÓN TAY ĐỂ QUAY BÚA", 48, UiKit.BONE, size.x, HORIZONTAL_ALIGNMENT_CENTER, 20)
	_text(Vector2(0, c.y + 222), "chạm chỗ nào cũng được", 36, UiKit.AMBER, size.x, HORIZONTAL_ALIGNMENT_CENTER, 14)
