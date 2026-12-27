extends Node3D
## Hinh cua san dau theo tung vung: mat san co ho that, vuc hay dung nham ben duoi, tuong, cot, bang chuyen,
## tuyet va tan lua. Luat nam o land.gd; doi vung thi bo ca node nay roi dung cai moi.

const Land := preload("res://game/flail/land.gd")
const Sim := preload("res://game/flail/flail_sim.gd")
const FLOOR := preload("res://game/flail/floor.gdshader")
const DEEP := preload("res://game/flail/deep.gdshader")
const BELT := preload("res://game/flail/belt.gdshader")
const Y := BattleView.LANE_Y
const FAR := -20.5                       ## san keo dai toi day (khuat sau cong)
const NEAR := 6.6
## Dien mao tung vung. deep: cai nam duoi vuc (void, lava, ground); wall: tuong nhuom mau nao; fall: hat bay trong khong khi
const LOOKS := [
	{"sky": Color(0.24, 0.29, 0.33), "sun": Color(1.0, 0.93, 0.80), "fill": Color(0.80, 0.84, 0.94), "ground": Color(0.22, 0.27, 0.23), "floor": "", "wall": Color.WHITE,
		"props": ["pine", "rock_spire", "pine", "crate", "pine", "barrel", "lantern_post", "pine"], "prop": Color.WHITE, "air": ""},
	{"sky": Color(0.33, 0.45, 0.58), "sun": Color(1.0, 0.95, 0.86), "fill": Color(0.76, 0.86, 1.0), "ground": Color(0.30, 0.42, 0.56), "floor": "floor_bridge", "shade": Color(0.80, 0.78, 0.78), "wall": Color.WHITE,
		"props": ["pulley_pylon", "rock_spire", "crane", "rock_spire", "pulley_pylon", "rock_spire"], "prop": Color(0.82, 0.92, 1.05), "air": "mist"},
	{"sky": Color(0.52, 0.68, 0.80), "sun": Color(0.96, 0.98, 1.0), "fill": Color(0.74, 0.88, 1.0), "ground": Color(0.70, 0.80, 0.90), "floor": "floor_ice", "shade": Color(1.75, 1.18, 1.08), "wall": Color(0.78, 0.98, 1.22),
		"props": ["pine", "rock_spire", "pine", "pine", "rock_spire", "lantern_post"], "prop": Color(1.0, 1.35, 1.6), "air": "snow"},
	{"sky": Color(0.13, 0.09, 0.19), "sun": Color(0.92, 0.84, 1.0), "fill": Color(0.74, 0.62, 1.0), "ground": Color(0.16, 0.12, 0.22), "floor": "floor_mine", "shade": Color(0.80, 0.90, 0.66), "wall": Color(0.80, 0.70, 1.05),
		"props": ["CRYSTAL", "rock_spire", "SHROOM", "lantern_post", "CRYSTAL", "coal_cart", "rock_spire", "SHROOM"], "prop": Color(0.75, 0.62, 1.05), "air": "spark"},
	{"sky": Color(0.24, 0.17, 0.11), "sun": Color(1.0, 0.88, 0.68), "fill": Color(1.0, 0.86, 0.72), "ground": Color(0.24, 0.19, 0.15), "floor": "floor_factory", "shade": Color(0.90, 0.86, 0.82), "wall": Color(1.12, 0.95, 0.78),
		"props": ["big_gear", "chimney", "crane", "furnace", "big_gear", "barrel", "crate"], "prop": Color.WHITE, "air": "ember"},
	{"sky": Color(0.26, 0.09, 0.06), "sun": Color(1.0, 0.80, 0.62), "fill": Color(1.0, 0.74, 0.62), "ground": Color(0.20, 0.10, 0.09), "floor": "floor_basalt", "shade": Color(1.25, 1.18, 1.16), "wall": Color(0.72, 0.56, 0.56),
		"props": ["rock_spire", "chimney", "rock_spire", "furnace", "rock_spire", "rock_spire"], "prop": Color(0.50, 0.38, 0.40), "air": "ember"},
]

var land: Land
var region := 0
var posts := {}                          ## id cot -> node
var _belts: Array[ShaderMaterial] = []
var _tinted := {}
var _wobble := {}                        ## nam dang rung: id -> con bao lau


func build(l: Land, which: int) -> void:
	land = l
	region = which
	var look: Dictionary = LOOKS[region]
	var open := land.open != ""
	if open or land.lava:
		_deep(open and not land.lava)
	else:
		_slab(Vector3(80, 0.2, 90), Vector3(0, -0.1, -14), look.ground)
		if not land.pits.is_empty():
			_deep(true)
	if look.floor == "":
		_stone_floor()
	else:
		_cut_floor(look)
	_edges()
	for b: Array in land.belts:
		_belt(b[0], b[1])
	for o in land.posts:
		posts[o.id] = _post(o.kind)
		posts[o.id].position = Vector3(o.at.x, Y, o.at.y)
	_model("props/war_gate", Vector3(0, Y - 0.4, Sim.TOP - 0.2), Vector3(1.05, 0.95, 1.0), 0.0, look.wall)
	_scenery(look)
	_air(look.air)


func _model(path: String, pos: Vector3, scale_by := Vector3.ONE, yaw := 0.0, tone := Color.WHITE) -> Node3D:
	var n: Node3D = (load("res://assets/models/%s.glb" % path) as PackedScene).instantiate()
	n.position = pos
	n.scale = scale_by
	n.rotation_degrees.y = yaw
	add_child(n)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if tone != Color.WHITE:
			for i in m.mesh.get_surface_count():
				m.set_surface_override_material(i, _tint(m.mesh.surface_get_material(i), tone))
	return n


func _tint(src: Material, tone: Color) -> Material:
	var key := [src, tone]
	if not _tinted.has(key):
		var m := src.duplicate() as Material
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("tone", tone)
		elif m is BaseMaterial3D:
			(m as BaseMaterial3D).albedo_color *= tone
		_tinted[key] = m
	return _tinted[key]


func _slab(size: Vector3, pos: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	b.material = mat
	m.mesh = b
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


# --- mat san
## Vung dau dung gach da co san, khong co ho.
func _stone_floor() -> void:
	var z := NEAR - 1.0
	while z > Sim.TOP - 11.0:
		for x: float in [-3.6, -1.2, 1.2, 3.6]:
			_model("environment/stone_lane", Vector3(x, Y - 0.52, z - 1.5), Vector3(1.0, 1, 0.815))
		z -= 3.0
	_slab(Vector3(9.6, Y - 0.5, 26.0), Vector3(0, (Y - 0.5) * 0.5, -7.6), Color(0.20, 0.19, 0.20))
	var veil := MeshInstance3D.new()     # lop toi mong cho gach diu lai, linh va bua noi len
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(9.6, 27.0)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_color = Color(0.13, 0.12, 0.15, 0.42)
	ink.render_priority = -5
	sheet.material = ink
	veil.mesh = sheet
	veil.position = Vector3(0, Y + 0.025, -8.0)
	add_child(veil)


## San ve tay: chia mat san thanh o chu nhat quanh cac ho, moi o la mot khoi hop nen thay ca vach ho.
func _cut_floor(look: Dictionary) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = FLOOR
	mat.set_shader_parameter("tex", load("res://assets/textures/land/%s.jpg" % look.floor))
	mat.set_shader_parameter("tint", look.shade)
	mat.set_shader_parameter("deep_color", Color(0.9, 0.28, 0.06) if land.lava else (look.sky as Color).darkened(0.35) if land.open != "" else Color(0.03, 0.03, 0.05))
	mat.set_shader_parameter("rock", (look.ground as Color).lerp(Color(0.32, 0.30, 0.33), 0.5))
	mat.set_shader_parameter("top", Y)
	mat.set_shader_parameter("shine", land.slick)
	var xs: Array[float] = [-Land.EDGE, Land.EDGE]
	var zs: Array[float] = [FAR, NEAR]
	for r in land.pits:
		for v: float in [r.position.x, r.end.x]:
			if absf(v) < Land.EDGE and v not in xs:
				xs.append(v)
		for v: float in [r.position.y, r.end.y]:
			if v not in zs:
				zs.append(v)
	xs.sort()
	zs.sort()
	for j in zs.size() - 1:
		var from := INF
		for i in xs.size():
			var solid := i < xs.size() - 1 and not land.pits.any(func(r: Rect2) -> bool: return r.has_point(Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)))
			if solid and from == INF:
				from = xs[i]
			elif not solid and from != INF:
				var m := MeshInstance3D.new()
				var b := BoxMesh.new()
				b.size = Vector3(xs[i] - from, 3.4, zs[j + 1] - zs[j])
				b.material = mat
				m.mesh = b
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.position = Vector3((from + xs[i]) * 0.5, Y - 1.7, (zs[j] + zs[j + 1]) * 0.5)
				add_child(m)
				from = INF


## Cai o duoi vuc: may mu hoac dung nham chay cham.
func _deep(misty: bool) -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(90, 90)
	var mat := ShaderMaterial.new()
	mat.shader = DEEP
	var look: Dictionary = LOOKS[region]
	mat.set_shader_parameter("noise", load("res://assets/textures/land/noise.png"))
	mat.set_shader_parameter("lava", 1.0 if land.lava else 0.0)
	mat.set_shader_parameter("low", (look.ground as Color).darkened(0.45) if misty else Color(0.30, 0.06, 0.03))
	mat.set_shader_parameter("high", (look.sky as Color).lightened(0.18) if misty else Color(1.0, 0.46, 0.08))
	p.material = mat
	m.mesh = p
	m.position = Vector3(0, Y - (0.75 if land.lava else 6.0), -14)
	if land.open == "" and not land.lava:      # chi co ho giua san: nen toi nam ngay duoi ho
		p.size = Vector2(9.4, 27.0)
		m.position = Vector3(0, Y - 3.2, -7.0)
		mat.set_shader_parameter("low", Color(0.02, 0.02, 0.04))
		mat.set_shader_parameter("high", Color(0.10, 0.10, 0.16))
	add_child(m)


## Mep san: ben co tuong thi xep tuong, ben trong thi vien gio thap; quanh ho co gio vang de nhin ra ngay.
func _edges() -> void:
	var look: Dictionary = LOOKS[region]
	for side: float in [-1.0, 1.0]:
		if land.side_open(side):
			for i in 9:
				_slab(Vector3(0.16, 0.12, 2.6), Vector3(side * (Land.EDGE - 0.06), Y + 0.02, NEAR - 1.8 - i * 2.75), Color(0.80, 0.56, 0.22))
			continue
		for i in 11:
			_model("environment/wall_segment", Vector3(side * 5.35, 0, Sim.BOTTOM + 0.4 - i * 2.42), Vector3(1, 0.86, 1), -90.0 * side, look.wall)
	var rim := Color(0.86, 0.62, 0.26) if not land.lava else Color(1.0, 0.50, 0.14)
	for r in land.pits:
		var c := r.get_center()
		for s: float in [-1.0, 1.0]:
			_slab(Vector3(r.size.x + 0.16, 0.10, 0.12), Vector3(c.x, Y + 0.02, c.y + s * r.size.y * 0.5), rim, 0.5 if land.lava else 0.0)
			_slab(Vector3(0.12, 0.10, r.size.y + 0.16), Vector3(c.x + s * r.size.x * 0.5, Y + 0.02, c.y), rim, 0.5 if land.lava else 0.0)


func _belt(r: Rect2, v: Vector2) -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	var along := v.length()
	var side := absf(v.x) > absf(v.y)
	p.size = Vector2(r.size.y, r.size.x) if side else r.size
	var mat := ShaderMaterial.new()
	mat.shader = BELT
	mat.set_shader_parameter("size", p.size)
	mat.set_shader_parameter("speed", along)
	p.material = mat
	m.mesh = p
	var c := r.get_center()
	m.position = Vector3(c.x, Y + 0.03, c.y)
	m.rotation.y = atan2(v.x, v.y)           # truc doc cua tam hinh nam theo chieu chay
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_belts.append(mat)


# --- cot
func _post(kind: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	match kind:
		"ice":
			for a: Array in [[Vector3.ZERO, 1.0, 0.0], [Vector3(0.36, 0, 0.12), 0.62, 0.25], [Vector3(-0.32, 0, 0.18), 0.70, -0.22]]:
				_prism(n, a[0], 0.34 * a[1], 1.9 * a[1], a[2], Color(0.42, 0.78, 0.95), 0.12)
		"crystal":
			for a: Array in [[Vector3.ZERO, 1.0, 0.0, 0], [Vector3(0.34, 0, 0.10), 0.68, 0.38, 1], [Vector3(-0.34, 0, 0.06), 0.74, -0.34, 0], [Vector3(0.02, 0, 0.34), 0.52, 0.10, 1]]:
				_prism(n, a[0], 0.27 * a[1], 1.7 * a[1], a[2], [Color(0.56, 0.20, 0.92), Color(0.12, 0.70, 0.78)][a[3]], 0.32)
		_:
			_shroom(n)
	return n


func _paint(color: Color, glow: float, rough := 0.35) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


func _part(parent: Node3D, mesh: Mesh, at: Vector3, tilt := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.rotation.z = -tilt
	parent.add_child(m)
	return m


## Mot tinh the sau canh, dau nhon, hai tong sang toi.
func _prism(parent: Node3D, at: Vector3, r: float, h: float, tilt: float, color: Color, glow: float) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.z = -tilt
	holder.rotation.y = at.x * 2.0
	parent.add_child(holder)
	var body := CylinderMesh.new()
	body.radial_segments = 6
	body.rings = 1
	body.bottom_radius = r * 0.82
	body.top_radius = r
	body.height = h * 0.68
	body.material = _paint(color, glow)
	_part(holder, body, Vector3(0, h * 0.34, 0))
	var tip := CylinderMesh.new()
	tip.radial_segments = 6
	tip.rings = 1
	tip.bottom_radius = r
	tip.top_radius = 0.0
	tip.height = h * 0.32
	tip.material = _paint(color.lightened(0.22), glow * 1.2)
	_part(holder, tip, Vector3(0, h * 0.84, 0))


func _shroom(n: Node3D) -> void:
	var stem := CylinderMesh.new()
	stem.top_radius = 0.24
	stem.bottom_radius = 0.34
	stem.height = 0.7
	stem.radial_segments = 14
	stem.material = _paint(Color(0.93, 0.84, 0.70), 0.0, 0.9)
	_part(n, stem, Vector3(0, 0.35, 0))
	var cap := SphereMesh.new()
	cap.radius = 0.74
	cap.height = 0.86
	cap.is_hemisphere = true
	cap.radial_segments = 24
	cap.rings = 8
	cap.material = _paint(Color(0.96, 0.44, 0.12), 0.22, 0.5)
	_part(n, cap, Vector3(0, 0.52, 0))
	var brim := CylinderMesh.new()
	brim.top_radius = 0.74
	brim.bottom_radius = 0.50
	brim.height = 0.12
	brim.radial_segments = 24
	brim.material = _paint(Color(1.0, 0.80, 0.52), 0.15, 0.8)
	_part(n, brim, Vector3(0, 0.47, 0))
	var dot := SphereMesh.new()
	dot.radius = 0.13
	dot.height = 0.10
	dot.radial_segments = 10
	dot.rings = 4
	dot.material = _paint(Color(1.0, 0.93, 0.78), 0.3, 0.8)
	for i in 6:
		var a := i * TAU / 5.0
		var k := 0.46 if i < 5 else 0.0
		var up := sqrt(1.0 - pow(k / 0.74, 2.0)) * 0.86
		var d := _part(n, dot, Vector3(cos(a) * k, 0.52 + up, sin(a) * k))
		d.quaternion = Quaternion(Vector3.UP, Vector3(cos(a) * k, 0.75, sin(a) * k).normalized())


# --- canh ben ngoai
func _scenery(look: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + region
	var props: Array = look.props
	var floating := land.open != "" or land.lava
	for i in 18:
		var side := -1.0 if i % 2 == 0 else 1.0
		var id: String = props[i % props.size()]
		var at := Vector3(side * rng.randf_range(7.0, 8.2), 0, 4.0 - i * 1.25)
		var big := rng.randf_range(1.0, 1.4)
		if floating:                     # khong co dat: chi con mom da va may truc nho len tu duoi vuc
			if id in ["pine", "barrel", "crate", "lantern_post"]:
				continue
			at.y = Y - (0.8 if land.lava else rng.randf_range(2.6, 4.2))
			at.x *= 1.0 if land.lava else rng.randf_range(0.98, 1.12)
			big *= 1.0 if land.lava else 1.5
		if id == "CRYSTAL" or id == "SHROOM":
			var n := _post("crystal" if id == "CRYSTAL" else "shroom")
			n.position = at + Vector3(-side * 0.6, 0, 0)
			n.scale = Vector3.ONE * big * 1.7
			n.rotation.y = rng.randf_range(0, TAU)
			for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		_model("props/" + id, at, Vector3.ONE * big, rng.randf_range(0, 360), look.prop)


## Tuyet roi, tan lua bay len, bui pha le, may troi.
func _air(kind: String) -> void:
	if kind == "":
		return
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	m.albedo_texture = load("res://assets/textures/vfx/%s.png" % ("puff_a" if kind in ["snow", "mist"] else "star"))
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(7.5, 0.5, 10.0)
	p.spread = 25.0
	p.gravity = Vector3.ZERO
	match kind:
		"snow":
			p.amount = 60
			p.lifetime = 4.5
			p.position = Vector3(0, Y + 6.5, -3)
			p.direction = Vector3(0.35, -1, 0.1)
			p.initial_velocity_min = 1.4
			p.initial_velocity_max = 2.4
			q.size = Vector2.ONE * 0.13
			p.color = Color(1, 1, 1, 0.9)
		"mist":
			p.amount = 10
			p.lifetime = 9.0
			p.position = Vector3(0, Y - 2.6, -4)
			p.emission_box_extents = Vector3(11, 0.6, 11)
			p.direction = Vector3(1, 0, 0)
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 0.8
			q.size = Vector2.ONE * 4.5
			p.color = Color(0.85, 0.93, 1.0, 0.16)
		_:
			p.amount = 26
			p.lifetime = 4.0
			p.position = Vector3(0, Y + 0.2, -3)
			p.direction = Vector3(0.2, 1, 0)
			p.initial_velocity_min = 0.6
			p.initial_velocity_max = 1.6
			q.size = Vector2.ONE * 0.16
			p.color = Color(1.0, 0.55, 0.18, 0.85) if kind == "ember" else Color(0.78, 0.55, 1.0, 0.8)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.preprocess = p.lifetime
	add_child(p)


# --- su kien
func broke(o: Land.Post) -> void:
	posts[o.id].visible = false


func grew(o: Land.Post) -> void:
	var n: Node3D = posts[o.id]
	n.visible = true
	n.scale = Vector3.ONE * 0.05
	create_tween().tween_property(n, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func bounce(o: Land.Post) -> void:
	_wobble[o.id] = 0.5


func tick(delta: float) -> void:
	for id: int in _wobble.keys():
		_wobble[id] -= delta
		var k: float = maxf(0.0, _wobble[id]) * 2.0
		var s := sin(k * 22.0) * 0.28 * k
		posts[id].scale = Vector3(1.0 + s, 1.0 - s, 1.0 + s)
		if _wobble[id] <= 0.0:
			_wobble.erase(id)
