extends Node3D
## Hinh cua san dau theo tung vung: mat san co ho that, vuc hay dung nham ben duoi, tuong, cot, bang chuyen,
## tuyet va tan lua. Luat nam o land.gd; doi vung thi bo ca node nay roi dung cai moi.

const Land := preload("res://game/flail/land.gd")
const Maps := preload("res://game/flail/maps.gd")
const Batch := preload("res://game/flail/batch.gd")
const FLOOR := preload("res://game/flail/floor.gdshader")
const DEEP := preload("res://game/flail/deep.gdshader")
const BELT := preload("res://game/flail/belt.gdshader")
const Y := BattleView.LANE_Y
const WALL_H := 1.1                      ## tuong cao chung nay: du thay la tuong, khong che linh dung sau
## Dien mao tung vung. deep: cai nam duoi vuc (void, lava, ground); wall: tuong nhuom mau nao; fall: hat bay trong khong khi
const LOOKS := [
	{"sky": Color(0.24, 0.29, 0.33), "sun": Color(1.0, 0.93, 0.80), "fill": Color(0.80, 0.84, 0.94), "ground": Color(0.22, 0.27, 0.23), "floor": "floor_stone", "shade": Color(0.86, 0.84, 0.90), "wall": Color.WHITE,
		"props": ["pine", "rock_spire", "pine", "crate", "pine", "barrel", "lantern_post", "pine"], "prop": Color.WHITE, "air": "leaf"},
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
var _floor_mat: ShaderMaterial
var _wall_mat: ShaderMaterial
var _dust: CPUParticles3D
var _dust_z := 0.0
var _tinted := {}
var _pile := Batch.new()                 ## do trang tri dang gom, ve chung mot lan
var _wobble := {}                        ## nam dang rung: id -> con bao lau


func build(l: Land, which: int) -> void:
	land = l
	region = which
	var look: Dictionary = LOOKS[region]
	var plan := land.plan
	_floor_mat = _ink(look, false)
	_wall_mat = _ink(look, true)
	if land.lava or plan.void:
		_deep(not land.lava)
	else:
		_deep(true)
		_blocks(Maps.blocks(plan, 1), Y + WALL_H, Y - 0.2, _wall_mat)
		var far := 26.0                  ## dat cao hai ben va hai dau, de ban do nam lot trong hem nui
		var up: float = plan.top - 14.0
		var long: float = plan.bottom - plan.top + 26.0
		_blocks([Rect2(-far - plan.half, up, far, long), Rect2(plan.half, up, far, long), Rect2(-plan.half, up, plan.half * 2.0, 14.0), Rect2(-plan.half, plan.bottom, plan.half * 2.0, 12.0)] as Array[Rect2], Y + WALL_H, Y - 0.2, _wall_mat)
	_blocks(Maps.blocks(plan, 0), Y, Y - 3.4, _floor_mat)
	_rims()
	for b: Array in land.belts:
		_belt(b[0], b[1])
	for o in land.posts:
		posts[o.id] = _post(o.kind)
		posts[o.id].position = Vector3(o.at.x, Y, o.at.y)
	for d: Array in plan.doors:
		_door(d[0] + Vector2(d[2] * 0.95, 0), -90.0 * d[2], 0.36, look.wall)
	if not plan.tops.is_empty():
		var mid := Vector2.ZERO
		for q: Vector2 in plan.tops:
			mid += q / plan.tops.size()
		_door(mid - Vector2(0, 0.9), 0.0, 0.52, look.wall)
	if plan.gate != Vector2.INF:
		_model("props/war_gate", Vector3(plan.gate.x, Y - 0.3, plan.gate.y - 1.6), Vector3(0.92, 0.85, 1.0), 0.0, look.wall)
	_scenery(look)
	_pile.flush(self)
	_air(look.air)


## Cua linh ra: cong nho ap vao mep ban do.
func _door(at: Vector2, yaw: float, k: float, tone: Color) -> void:
	_model("props/war_gate", Vector3(at.x, Y - 0.05, at.y), Vector3(k, k * 1.15, k), yaw, tone)


func _ink(look: Dictionary, is_wall: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FLOOR
	mat.set_shader_parameter("tex", load("res://assets/textures/land/%s.jpg" % look.floor))
	mat.set_shader_parameter("tint", look.shade)
	mat.set_shader_parameter("deep_color", Color(0.9, 0.28, 0.06) if land.lava else (look.sky as Color).darkened(0.35) if land.plan.void else Color(0.03, 0.03, 0.05))
	mat.set_shader_parameter("rock", (look.ground as Color).lerp(Color(0.32, 0.30, 0.33), 0.5) if not is_wall else (look.ground as Color).lerp(Color(0.46, 0.42, 0.42), 0.55))
	mat.set_shader_parameter("top", Y)
	mat.set_shader_parameter("shine", land.slick if not is_wall else 0.0)
	mat.set_shader_parameter("ground", Vector4(look.ground.r, look.ground.g, look.ground.b, 1.0 if is_wall else 0.0))
	return mat


## Nhieu khoi hop gop thanh mot luoi, ve mot lan. UV: cho trong khoi, UV2: co khoi (de vien mep).
func _blocks(rects: Array[Rect2], high: float, low: float, mat: Material) -> void:
	if rects.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rects:
		var a := r.position
		var b := r.end
		var quad := func(p: Array, n: Vector3, w: float, h: float) -> void:
			var uv := [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.set_uv(uv[i])
				st.set_uv2(Vector2(w, h))
				st.add_vertex(p[i])
		quad.call([Vector3(a.x, high, a.y), Vector3(b.x, high, a.y), Vector3(b.x, high, b.y), Vector3(a.x, high, b.y)], Vector3.UP, r.size.x, r.size.y)
		quad.call([Vector3(a.x, high, b.y), Vector3(b.x, high, b.y), Vector3(b.x, low, b.y), Vector3(a.x, low, b.y)], Vector3.BACK, r.size.x, high - low)
		quad.call([Vector3(a.x, high, a.y), Vector3(a.x, high, b.y), Vector3(a.x, low, b.y), Vector3(a.x, low, a.y)], Vector3.LEFT, r.size.y, high - low)
		quad.call([Vector3(b.x, high, b.y), Vector3(b.x, high, a.y), Vector3(b.x, low, a.y), Vector3(b.x, low, b.y)], Vector3.RIGHT, r.size.y, high - low)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Go sang o moi mep vuc, de nhin ra ngay cho co the roi.
func _rims() -> void:
	var plan := land.plan
	var rim := Color(0.86, 0.62, 0.26) if not land.lava else Color(1.0, 0.50, 0.14)
	var bars: Array[Rect2] = []
	for j: int in plan.high:
		for i: int in plan.wide:
			if plan.grid[j * plan.wide + i] != 0:
				continue
			var c := land.centre(Vector2i(i, j))
			var h := Maps.CELL * 0.5
			for s: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var q := Vector2i(i, j) + s
				var kind := 2 if plan.void else 1
				if q.x >= 0 and q.y >= 0 and q.x < plan.wide and q.y < plan.high:
					kind = plan.grid[q.y * plan.wide + q.x]
				if kind == 2:
					var mid := c + Vector2(s) * (h - 0.05)
					var size := Vector2(0.12, Maps.CELL) if s.x != 0 else Vector2(Maps.CELL, 0.12)
					bars.append(Rect2(mid - size * 0.5, size))
	_blocks(bars, Y + 0.07, Y - 0.02, _paint(rim, 0.5 if land.lava else 0.12, 0.8))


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


## Cai o duoi vuc: may mu hoac dung nham chay cham.
func _deep(misty: bool) -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	var long: float = land.plan.bottom - land.plan.top
	p.size = Vector2(90, long + 80.0)
	var mat := ShaderMaterial.new()
	mat.shader = DEEP
	var look: Dictionary = LOOKS[region]
	mat.set_shader_parameter("noise", load("res://assets/textures/land/noise.png"))
	mat.set_shader_parameter("lava", 1.0 if land.lava else 0.0)
	mat.set_shader_parameter("low", (look.ground as Color).darkened(0.45) if misty else Color(0.30, 0.06, 0.03))
	mat.set_shader_parameter("high", (look.sky as Color).lightened(0.18) if misty else Color(1.0, 0.46, 0.08))
	p.material = mat
	m.mesh = p
	m.position = Vector3(0, Y - (0.75 if land.lava else 6.0), land.plan.top + long * 0.5 - 6.0)
	if not land.plan.void:                   # chi co ho giua san: nen toi nam ngay duoi ho
		m.position.y = Y - 3.2
		mat.set_shader_parameter("low", Color(0.02, 0.02, 0.04))
		mat.set_shader_parameter("high", Color(0.10, 0.10, 0.16))
	add_child(m)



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
	if Batch.again(n, kind):
		return n
	match kind:
		"ice":
			for a: Array in [[Vector3.ZERO, 1.0, 0.0], [Vector3(0.36, 0, 0.12), 0.62, 0.25], [Vector3(-0.32, 0, 0.18), 0.70, -0.22]]:
				_prism(n, a[0], 0.34 * a[1], 1.9 * a[1], a[2], Color(0.42, 0.78, 0.95), 0.12)
		"crystal":
			for a: Array in [[Vector3.ZERO, 1.0, 0.0, 0], [Vector3(0.34, 0, 0.10), 0.68, 0.38, 1], [Vector3(-0.34, 0, 0.06), 0.74, -0.34, 0], [Vector3(0.02, 0, 0.34), 0.52, 0.10, 1]]:
				_prism(n, a[0], 0.27 * a[1], 1.7 * a[1], a[2], [Color(0.56, 0.20, 0.92), Color(0.12, 0.70, 0.78)][a[3]], 0.32)
		_:
			_shroom(n)
	Batch.fuse(n, kind)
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
	var plan := land.plan
	if not plan.void:                    # cay, da, tinh the moc tren nhung khoi tuong day
		var k := 0
		for j: int in range(-2, int(plan.high) + 1):
			for i: int in range(-2, int(plan.wide) + 2):
				if rng.randf() > (0.62 if i < 0 or i >= plan.wide else 0.8) or not _thick(i, j):
					continue
				_prop(look, k, land.centre(Vector2i(i, j)) + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)), Y + WALL_H - 0.05, rng.randf_range(0.62, 0.95), rng)
				k += 1
		return
	var n := int((plan.bottom - plan.top) / 1.7) + 6
	for i in n:                          # khong co dat: mom da va may truc nho len tu duoi vuc
		var side := -1.0 if i % 2 == 0 else 1.0
		var id: String = look.props[i % look.props.size()]
		if id in ["pine", "barrel", "crate", "lantern_post"]:
			id = "rock_spire"
		var at := Vector3(side * rng.randf_range(7.6, 9.4), Y - (0.8 if land.lava else rng.randf_range(2.6, 4.2)), plan.bottom - 1.0 - i * 1.7)
		_decor("props/" + id, at, rng.randf_range(1.0, 1.4) * (1.0 if land.lava else 1.5), rng.randf_range(0, 360), look.prop)


## O tuong ma ca tam o quanh deu la tuong: dat do len khong vuong loi di.
func _thick(i: int, j: int) -> bool:
	for y in range(j - 1, j + 2):
		for x in range(i - 1, i + 2):
			if x >= 0 and y >= 0 and x < land.plan.wide and y < land.plan.high and land.plan.grid[y * land.plan.wide + x] != 1:
				return false
	return true


func _prop(look: Dictionary, i: int, at: Vector2, up: float, big: float, rng: RandomNumberGenerator) -> void:
	var id: String = look.props[i % look.props.size()]
	if id == "CRYSTAL" or id == "SHROOM":
		var kind := "crystal" if id == "CRYSTAL" else "shroom"
		if Batch.mesh_of(kind) == null:
			_post(kind).free()
		_pile.add_mesh(Batch.mesh_of(kind), Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * big * 1.2), Vector3(at.x, up, at.y)))
		return
	_decor("props/" + id, Vector3(at.x, up, at.y), big * (0.72 if id in ["crane", "chimney", "furnace", "pulley_pylon"] else 1.0), rng.randf_range(0, 360), look.prop)


## Mot mon trang tri dung yen: chi ghi cho dat, _pile gom lai ve chung.
func _decor(path: String, at: Vector3, big: float, yaw: float, tone: Color) -> void:
	_pile.add(path, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * big), at), Callable() if tone == Color.WHITE else _tint.bind(tone))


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
		"leaf":                              # vai chiec la va bui nang roi cheo
			p.amount = 16
			p.lifetime = 6.0
			p.position = Vector3(0, Y + 5.0, -3)
			p.direction = Vector3(0.6, -1, 0.15)
			p.initial_velocity_min = 0.7
			p.initial_velocity_max = 1.3
			q.size = Vector2(0.26, 0.11)
			p.angle_max = 360.0
			p.angular_velocity_min = -120.0
			p.angular_velocity_max = 120.0
			var leaf := GradientTexture2D.new()      # hinh bau duc mep gon, xoay lat thi ra chiec la
			leaf.width = 32
			leaf.height = 32
			leaf.fill = GradientTexture2D.FILL_RADIAL
			leaf.fill_from = Vector2(0.5, 0.5)
			leaf.fill_to = Vector2(1.0, 0.5)
			leaf.gradient = Gradient.new()
			leaf.gradient.offsets = PackedFloat32Array([0.0, 0.75, 1.0])
			leaf.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
			m.albedo_texture = leaf
			p.color = Color(0.80, 0.56, 0.16, 0.85)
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
	_dust = p
	_dust_z = p.position.z


## Tuyet, tan lua di theo camera.
func follow(z: float) -> void:
	if _dust:
		_dust.position.z = _dust_z + z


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
