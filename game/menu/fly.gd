extends Control
## Lop tren cung cua menu: vat pham nhan duoc bay thanh chum vao dung o cua no (Sat, Pha Le, cap, xuong...).

var _live: Array[Dictionary] = []        ## mon dang bay: {pic, run, land}


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 50


## from: cho xuat phat. to: nut hoac o nhan. land(i, n) goi moi khi mot mon toi noi.
func send(pic: Texture2D, count: int, from: Vector2, to: Control, land: Callable) -> void:
	var home: WeakRef = weakref(to)          # doi trang giua chung thi o nhan khong con nua
	var goal := to.get_global_rect().get_center() if is_instance_valid(to) else Vector2(size.x * 0.5, UiKit.safe_top(self) + 80.0)
	for i in count:
		var t := TextureRect.new()
		t.texture = pic
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.mouse_filter = MOUSE_FILTER_IGNORE
		t.size = Vector2.ONE * 84.0
		t.pivot_offset = t.size * 0.5
		t.position = from - t.size * 0.5
		t.scale = Vector2.ZERO
		add_child(t)
		var out := from + Vector2.from_angle(TAU * i / count + randf() * 0.7) * randf_range(70.0, 170.0) * (0.0 if count == 1 else 1.0)
		var bend := (out + goal) * 0.5 + Vector2(randf_range(-220.0, 220.0), -80.0)
		var w := create_tween()
		var one := {"pic": t, "run": w, "land": land.bind(i, count)}
		_live.append(one)
		w.tween_interval(i * 0.035)
		w.tween_property(t, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		w.parallel().tween_property(t, "position", out - t.size * 0.5, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		w.tween_method(func(k: float) -> void:
			t.position = out.lerp(bend, k).lerp(bend.lerp(goal, k), k) - t.size * 0.5
			t.scale = Vector2.ONE * lerpf(1.0, 0.55, k)
			t.rotation = k * 2.5, 0.0, 1.0, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		w.tween_callback(func() -> void:
			t.queue_free()
			_live.erase(one)
			land.call(i, count)
			_hit(home.get_ref()))


## Doi trang khi con mon dang bay: cong het vao so luon, khong de chung bay lac tren trang moi.
func settle() -> void:
	for o in _live.duplicate():
		(o.run as Tween).kill()
		(o.pic as Node).queue_free()
		(o.land as Callable).call()
	_live.clear()


## O nhan nay len mot cai va loe sang.
func _hit(to: Control) -> void:
	Sfx.play("coin", 1.3 + randf() * 0.25, -8.0)
	if not is_instance_valid(to) or not to.is_inside_tree():
		return
	to.pivot_offset = to.size * 0.5
	if to.has_meta("bump"):
		(to.get_meta("bump") as Tween).kill()
	var w := to.create_tween()
	to.set_meta("bump", w)
	to.scale = Vector2.ONE * 1.16
	to.self_modulate = Color(1.6, 1.5, 1.2)
	w.tween_property(to, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	w.parallel().tween_property(to, "self_modulate", Color.WHITE, 0.22)
