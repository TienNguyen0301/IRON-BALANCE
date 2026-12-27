extends Node2D
## Hieu ung 2D nhe cho giao dien. Goi: const Juice := preload("res://game/core/juice.gd"), roi Juice.burst(nut, cho).
## Moi hieu ung la mot nut con tu don; nut cha bi xoa thi no mat theo. Chay khong hinh thi khong lam gi. Khong dat class_name.

const Gfx := preload("res://game/flail/gfx.gd")
const VFX := "res://assets/textures/vfx/%s.png"
const PAPER := [Color(1.0, 0.72, 0.28), Color(1.0, 0.40, 0.28), Color(0.95, 0.91, 0.85), Color(0.72, 0.52, 1.0)]
## loai -> [hinh, so mon, co (diem anh), toc do, roi, song (giay), mau quang]
const KINDS := {
	"gold": ["coin", 22, 58.0, 1250.0, 2300.0, 1.0, Color(1.0, 0.72, 0.25)],
	"gems": ["gem", 16, 84.0, 1150.0, 2100.0, 1.0, Color(0.40, 0.95, 0.90)],
	"iron": ["iron", 12, 80.0, 860.0, 2400.0, 0.95, Color(0.80, 0.82, 0.95)],
	"star": ["star", 14, 92.0, 760.0, 500.0, 0.9, Color(1.0, 0.80, 0.35)],
	"spark": ["dot", 26, 34.0, 1700.0, 1700.0, 0.6, Color(1.0, 0.55, 0.20)],
	"paper": ["", 56, 34.0, 3400.0, 1700.0, 2.6, Color(1.0, 0.85, 0.55)],
}

## hat bay: [so hat, co nho, co lon, bay len cham, nhanh (am = roi xuong), troi ngang, cac mau, cong sang]
const AIR := {
	"ember": [26, 10.0, 30.0, 0.03, 0.085, 0.0, [Color(1.0, 0.52, 0.22), Color(1.0, 0.68, 0.28), Color(1.0, 0.80, 0.42)], true],
	"snow": [46, 9.0, 28.0, -0.035, -0.10, 0.02, [Color(0.94, 0.98, 1.0), Color(0.80, 0.92, 1.0)], false],
	"crystal": [24, 10.0, 24.0, 0.012, 0.04, 0.008, [Color(0.74, 0.46, 1.0), Color(0.92, 0.60, 1.0), Color(0.52, 0.62, 1.0)], true],
	"leaf": [21, 14.0, 28.0, -0.025, -0.06, 0.035, [Color(0.62, 0.76, 0.32), Color(1.0, 0.90, 0.58), Color(0.90, 0.68, 0.28)], false],
	"dust": [30, 9.0, 24.0, 0.004, 0.02, 0.05, [Color(1.0, 0.92, 0.74), Color(0.72, 0.88, 1.0)], true],
}

enum {BURST, SHINE, MOTES, RAYS}

static var _pics := {}
static var _glow: CanvasItemMaterial

var _mode := BURST
var _kind := ""
var _age := 0.0
var _life := 1.0
var _bits: Array[Dictionary] = []
var _pic: Texture2D
var _tone := Color.WHITE
var _big := 1.0


## Mot chum bung ra tai `at` (toa do trong `on`): gold (dong vang), gems, iron, star, spark, paper (giay vun an mung).
static func burst(on: Control, at: Vector2, kind := "gold") -> void:
	if not _ok(on):
		return
	var k: Array = KINDS.get(kind, KINDS.gold)
	var host: Control = on                   # dat len goc de nut bi dung lai van con chum dang bay
	while host.get_parent() is Control:
		host = host.get_parent()
	var j := _make(host, BURST)
	j.z_index = 80
	j.position = host.get_global_transform().affine_inverse() * (on.get_global_transform() * at)
	j._life = k[5]
	j._tone = k[6]
	j._pic = null if k[0] == "" else _tex(k[0])
	var many: int = k[1] / 2 if _weak() else k[1]
	for i in many:
		var way := Vector2.from_angle(TAU * (i + randf() * 0.8) / many)
		if kind == "paper":                  # phut len thanh quat roi rung xuong
			way = Vector2.from_angle(-PI * 0.5 + randf_range(-0.95, 0.95))
		var v: Vector2 = way * float(k[3]) * randf_range(0.35, 1.0)
		if kind in ["gold", "gems", "iron"]:
			v.y -= 420.0
		j._bits.append({"at": Vector2.ZERO, "v": v, "size": float(k[2]) * randf_range(0.65, 1.1), "turn": randf() * TAU, "spin": randf_range(-9.0, 9.0),
			"flip": randf() * TAU, "ink": PAPER[i % PAPER.size()] if kind == "paper" else (k[6] if kind == "spark" else Color.WHITE), "end": randf_range(0.7, 1.0)})
	j.set_meta("fall", k[4])


## Vet sang luot qua nut chinh, lap lai cu ba giay. Goi lai tren cung mot nut khong sinh them.
static func shine(on: Control) -> void:
	if not _ok(on) or _has(on, SHINE):
		return
	var j := _make(on, SHINE)
	j.material = _add()
	j._pic = _tex("streak")
	j._age = -0.6


## Bat ra: phong tu nho len, vuot mot chut roi dung lai.
static func pop(on: Control, delay := 0.0) -> void:
	if not _ok(on):
		return
	if on.has_meta("juice_pop") and is_instance_valid(on.get_meta("juice_pop")):
		(on.get_meta("juice_pop") as Tween).kill()
	else:
		on.set_meta("juice_ink", on.modulate.a)
	var full: float = on.get_meta("juice_ink")
	on.modulate.a = 0.0
	var w := on.create_tween()
	on.set_meta("juice_pop", w)
	if delay > 0.0:
		w.tween_interval(delay)
	w.tween_method(func(k: float) -> void:
		on.pivot_offset = on.size * 0.5
		on.scale = Vector2.ONE * lerpf(0.55, 1.0, k)
		on.modulate.a = full * clampf(k * 2.2, 0.0, 1.0), 0.0, 1.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	w.tween_callback(func() -> void:
		on.scale = Vector2.ONE
		on.modulate.a = full
		on.remove_meta("juice_pop"))


## Hat bay cham trong ca khung `on`, dat vao lop nam giua nen va nhan vat. `kind`: ember (tan lua), snow (tuyet), crystal (bui pha le),
## leaf (la va bui nang), dust (bui sang theo gio). `color` de trong thi lay mau cua kieu. Goi lai thi doi kieu, khong sinh them.
static func motes(on: Control, kind := "ember", color := Color.TRANSPARENT) -> void:
	if not _ok(on):
		return
	var j := _has(on, MOTES) as Node2D
	if j == null:
		j = _make(on, MOTES)
	elif j._kind == kind and j._tone == color:
		return
	j._kind = kind if AIR.has(kind) else "ember"
	j._tone = color
	j._bits.clear()
	var k: Array = AIR[j._kind]
	j.material = _add() if k[7] else null
	j._pic = _tex("flake" if j._kind in ["snow", "leaf"] else "dot")
	var inks: Array = k[6] if color.a == 0.0 else [color, color.lightened(0.25)]
	var many: int = k[0]
	for i in (many / 2 if _weak() else many):
		var far := randf()                   # 0 = xa: nho, cham, mo; 1 = gan
		j._bits.append({"x": randf(), "y": randf(), "size": lerpf(k[1], k[2], far), "up": lerpf(k[3], k[4], far), "side": float(k[5]) * lerpf(0.5, 1.0, far), "sway": randf() * TAU,
			"ink": Color(inks[i % inks.size()], lerpf(0.55, 1.0, far)), "leaf": j._kind == "leaf" and i % 3 == 0})


## Kieu hat hop voi vung thu `region` (0 San Cong ... 5 Long Lo).
static func air(region: int) -> String:
	return ["leaf", "dust", "snow", "crystal", "ember", "ember"][clampi(region, 0, 5)]


## Tia sang quay cham sau phan thuong; tam o giua `on`, nam duoi `on`.
static func rays(on: Control, color := Color(1.0, 0.75, 0.30)) -> void:
	if not _ok(on):
		return
	var old := _has(on, RAYS)
	if old:
		old._tone = color
		old.queue_redraw()
		return
	var j := _make(on, RAYS)
	j.material = _add()
	j.show_behind_parent = true
	j._tone = color
	j.scale = Vector2.ZERO


## Bo hieu ung dang gan vao `on` (vet sang, tan lua, tia quay).
static func clear(on: Control) -> void:
	if is_instance_valid(on):
		for n in on.get_children():
			if n.has_meta("juice"):
				n.queue_free()


static func _ok(on: Control) -> bool:
	return is_instance_valid(on) and on.is_inside_tree() and not on.is_queued_for_deletion() and DisplayServer.get_name() != "headless"


## May yeu: bot mot nua so mon.
static func _weak() -> bool:
	Gfx.current()
	return Gfx.level >= 2


static func _has(on: Control, mode: int) -> Node:
	for n in on.get_children():
		if n.has_meta("juice") and int(n.get_meta("juice")) == mode and not n.is_queued_for_deletion():
			return n
	return null


static func _make(on: Control, mode: int) -> Node2D:
	var j: Node2D = (load("res://game/core/juice.gd") as GDScript).new()
	j._mode = mode
	j.set_meta("juice", mode)
	j.process_mode = Node.PROCESS_MODE_ALWAYS
	on.add_child(j)
	return j


static func _add() -> CanvasItemMaterial:
	if _glow == null:
		_glow = CanvasItemMaterial.new()
		_glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _glow


static func _tex(id: String) -> Texture2D:
	if not _pics.has(id):
		match id:
			"gem":
				_pics[id] = load("res://assets/ui/shop/gem_1.png")
			"iron":
				_pics[id] = load("res://assets/ui/icon_iron.png")
			"star":
				_pics[id] = load(VFX % "star")
			"coin":
				_pics[id] = _round([0.0, 0.52, 0.56, 0.74, 0.80, 0.93, 0.97, 1.0], [Color(1.0, 0.90, 0.52), Color(1.0, 0.78, 0.30), Color(0.74, 0.43, 0.10), Color(0.98, 0.70, 0.22), Color(1.0, 0.86, 0.42), Color(0.86, 0.52, 0.12), Color(0.30, 0.15, 0.05), Color(0.30, 0.15, 0.05, 0.0)])
			"flake":                         # bong tuyet: nhan dac hon dom sang de thay duoc tren nen sang
				_pics[id] = _round([0.0, 0.40, 0.70, 1.0], [Color.WHITE, Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
			"streak":
				var g := GradientTexture2D.new()
				g.width = 64
				g.height = 4
				g.gradient = _ramp([0.0, 0.3, 0.5, 0.58, 0.7, 1.0], [Color(1, 1, 1, 0), Color(1, 0.96, 0.85, 0.14), Color(1, 0.97, 0.9, 0.55), Color(1, 0.97, 0.9, 0.55), Color(1, 0.96, 0.85, 0.10), Color(1, 1, 1, 0)])
				_pics[id] = g
			_:
				_pics[id] = _round([0.0, 0.18, 0.45, 1.0], [Color.WHITE, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
	return _pics[id]


static func _ramp(where: Array, inks: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(where)
	g.colors = PackedColorArray(inks)
	return g


static func _round(where: Array, inks: Array) -> Texture2D:
	var g := GradientTexture2D.new()
	g.width = 64
	g.height = 64
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = _ramp(where, inks)
	return g


func _process(delta: float) -> void:
	_age += delta
	if not is_visible_in_tree() and _mode != BURST:
		return
	match _mode:
		BURST:
			if _age >= _life:
				queue_free()
				return
			var fall: float = get_meta("fall")
			for b in _bits:
				b.v *= exp(-(3.2 if _pic == null else 1.6) * delta)
				b.v.y += fall * delta * (0.42 if _pic == null else 1.0)
				b.at += b.v * delta
				b.turn += b.spin * delta
				b.flip += absf(b.spin) * 1.3 * delta
			queue_redraw()
		SHINE:
			if _age > 3.0:
				_age = 0.0
			if _age < 0.95:
				queue_redraw()
		MOTES:
			for b in _bits:
				b.y -= b.up * delta
				b.x += b.side * delta
				if b.y < -0.03 or b.y > 1.03:
					b.y = 1.03 if b.y < 0.0 else -0.03
					b.x = randf()
				if b.x > 1.05:
					b.x = -0.05
			queue_redraw()
		RAYS:
			var on := get_parent() as Control
			position = on.size * 0.5
			var want := maxf(on.size.x, on.size.y) * 1.15
			if absf(want - _big) > 1.0:
				_big = want
				queue_redraw()
			rotation += delta * 0.35
			var k := clampf(_age / 0.45, 0.0, 1.0)
			scale = Vector2.ONE * (1.0 - pow(1.0 - k, 3.0)) * (1.0 + 0.03 * sin(_age * 2.2))


func _draw() -> void:
	match _mode:
		BURST:
			var k := _age / _life
			if k < 0.3:                      # chop sang luc bung
				var f := 1.0 - k / 0.3
				var r := lerpf(260.0, 120.0, f)
				draw_texture_rect(_tex("dot"), Rect2(-r, -r, r * 2.0, r * 2.0), false, Color(_tone, 0.75 * f))
			for b in _bits:
				var left := clampf((float(b.end) - k) / 0.28, 0.0, 1.0)
				if left <= 0.0:
					continue
				var s: float = b.size * (0.5 + 0.5 * left)
				if _pic == null:
					draw_set_transform(b.at, b.turn, Vector2(1.0, cos(b.flip)))
					draw_rect(Rect2(-s * 0.5, -s * 0.32, s, s * 0.64), Color((b.ink as Color).darkened(0.18 * (1.0 - absf(cos(b.flip)))), left))
				else:
					var thin := 0.25 + 0.75 * absf(cos(b.flip)) if _pic == _tex("coin") else 1.0
					var tall := s * _pic.get_height() / _pic.get_width()
					draw_set_transform(b.at, b.turn if thin == 1.0 else 0.0, Vector2(thin, 1.0))
					draw_texture_rect(_pic, Rect2(-s * 0.5, -tall * 0.5, s, tall), false, Color(b.ink, left))
			draw_set_transform(Vector2.ZERO)
		SHINE:
			if _age <= 0.0 or _age >= 0.9:
				return
			var box := Rect2(Vector2.ZERO, (get_parent() as Control).size)
			box = box.grow_individual(-box.size.x * 0.05, -box.size.y * 0.13, -box.size.x * 0.05, -box.size.y * 0.13)
			var wide := maxf(90.0, box.size.y * 0.7)
			var lean := box.size.y * 0.45
			var k := _age / 0.9
			var x := lerpf(-wide - lean, box.size.x + lean, k * k * (3.0 - 2.0 * k))
			var p := PackedVector2Array([box.position, box.position + Vector2(box.size.x, 0), box.end, box.position + Vector2(0, box.size.y)])
			var uv := PackedVector2Array()
			for c in p:
				uv.append(Vector2((c.x - box.position.x - x + (c.y - box.position.y) / box.size.y * lean - lean * 0.5) / wide, 0.5))
			draw_colored_polygon(p, Color.WHITE, uv, _pic)
		MOTES:
			var s := (get_parent() as Control).size
			for b in _bits:
				var y: float = b.y
				var fade := clampf(minf(y * 4.0, (1.0 - y) * 5.0), 0.0, 1.0) * (0.68 + 0.30 * sin(_age * 2.0 + b.sway))
				var c := Vector2((b.x + 0.025 * sin(_age * 0.7 + b.sway)) * s.x, y * s.y)
				if b.leaf or _kind == "crystal":     # la lat qua lat lai; manh pha le nhap nhay
					var r: float = b.size
					var turn: float = b.sway + _age * (0.8 if b.leaf else 0.25)
					draw_set_transform(c, turn, Vector2(1.0, 0.25 + 0.75 * absf(sin(_age * 1.6 + b.sway))) if b.leaf else Vector2.ONE)
					var ink := Color(b.ink, fade * (b.ink as Color).a)
					draw_colored_polygon(PackedVector2Array([Vector2(-r, 0), Vector2(-r * 0.2, -r * 0.42), Vector2(r, 0), Vector2(-r * 0.2, r * 0.42)] if b.leaf else [Vector2(0, -r), Vector2(r * 0.5, 0), Vector2(0, r), Vector2(-r * 0.5, 0)]), ink)
					draw_set_transform(Vector2.ZERO)
					if b.leaf:
						continue
				draw_texture_rect(_pic, Rect2(c - Vector2.ONE * b.size, Vector2.ONE * b.size * 2.0), false, Color(b.ink, fade * (b.ink as Color).a))
		RAYS:
			var hot := Color(_tone, 0.70)
			var none := Color(_tone, 0.0)
			for i in 12:
				var a := TAU * i / 12.0
				var half := 0.16 if i % 2 == 0 else 0.09
				var far := _big * (1.0 if i % 2 == 0 else 0.78)
				draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - half) * far, Vector2.from_angle(a + half) * far]), PackedColorArray([hot, none, none]))
			draw_texture_rect(_tex("dot"), Rect2(-_big * 0.62, -_big * 0.62, _big * 1.24, _big * 1.24), false, Color(_tone, 0.5))
