class_name BattleView
extends Node3D
## Dung canh va dich trang thai cua BattleSim thanh hinh. Khong thay doi luat choi.

const LANE_X := 1.2
const LANE_Y := 1.6                          ## do cao mat duong
const TRAVEL := 0.55                         ## san len / xuong toi da
const FRAME := Vector3(1.36, 1.05, 1.36)
const DECK := 0.27                           ## tu tam san toi mat dung
const POST_X := 3.05                         ## nhieu cum: hai tru rong roc hai ben thay cho khung lon, de duong khong bi che
const HAMMER_SCALE := 1.3
const HAMMER_LOW := 2.55                     ## tam bua so voi mat duong
const HAMMER_HIGH := 3.5
const HAMMER_HIT := 0.55
const CAM_DISTANCE := 19.0
const TEAL := Color(0.25, 0.85, 0.88)
const AMBER := Color(1.0, 0.70, 0.28)
const RED := Color(1.0, 0.32, 0.22)

## Moi chuong mot khong khi: nen, anh sang, mat duong va canh hai ben.
const THEMES := [
	{"sky": Color(0.24, 0.29, 0.33), "ground": Color(0.22, 0.27, 0.23), "sun": Color(1.0, 0.93, 0.80), "fill": Color(0.80, 0.84, 0.94), "lane": "stone_lane",
		"props": ["pine", "rock_spire", "pine", "crate", "pine", "barrel", "lantern_post", "pine"]},
	{"sky": Color(0.17, 0.19, 0.27), "ground": Color(0.20, 0.21, 0.27), "sun": Color(0.86, 0.90, 1.0), "fill": Color(0.72, 0.78, 1.0), "lane": "chain_corridor",
		"props": ["pulley_pylon", "rock_spire", "crane", "lantern_post", "big_gear", "rock_spire", "crate", "pulley_pylon"]},
	{"sky": Color(0.25, 0.15, 0.13), "ground": Color(0.25, 0.18, 0.16), "sun": Color(1.0, 0.82, 0.62), "fill": Color(1.0, 0.80, 0.72), "lane": "furnace_lane",
		"props": ["furnace", "chimney", "coal_cart", "big_gear", "chimney", "furnace", "barrel", "crane"]},
]


## Phan hinh cua mot cum may.
class Rig:
	var decks: Array[Node3D] = []
	var deck_chains: Array[ChainLine] = []
	var labels: Array[Label3D] = []
	var pulley: Node3D
	var top := 0.0
	var movers: Array[Node3D] = []        ## bua / chong / van cau / dau no
	var arms: Array[Node3D] = []
	var chains: Array[ChainLine] = []
	var ring: ShaderMaterial
	var tag: Label3D
	var warn: Label3D
	var x := 0.0
	var lift := 0.0                       ## do cao dang hien cua bay
	var kick := 0.0                       ## vua danh xong
	var creak := 0.0


var sim: BattleSim
var camera: Camera3D
var selected := 0
var theme := 0
var _enemy_scenes := {}
var _views := {}
var _rigs: Array[Rig] = []
var _lever: Node3D
var _drum: Node3D
var _doors: Array[Node3D] = []
var _dust: Array[CPUParticles3D] = []
var _dust_next := 0
var sun: DirectionalLight3D
var _shake := 0.0
var _last_drop := 0
var _cam_home: Vector3
var _env: Environment


func setup(s: BattleSim) -> void:
	sim = s
	for id: String in sim.enemy_types:
		_enemy_scenes[id] = load("res://assets/models/%s.glb" % sim.enemy_types[id].model)
	theme = clampi((int(sim.level.get("id", 1)) - 1) / 10, 0, 2)
	_build_light()
	_build_road()
	for m in sim.machines:
		var r := Rig.new()
		_rigs.append(r)
		_build_balance(m, r)
		_build_trap(m, r)
	_build_gate()
	_build_scenery()
	for i in 4:
		_dust.append(_make_dust())


## Cong luon o cung mot cho; man dai hon thi duong keo ve phia xa.
func z_of(s: float) -> float:
	return s - sim.gate_at + 4.0


func many() -> bool:
	return sim.machines.size() > 1


func _model(path: String, pos: Vector3, scale_by := Vector3.ONE, yaw := 0.0, parent: Node3D = self) -> Node3D:
	var n: Node3D = (load("res://assets/models/%s.glb" % path) as PackedScene).instantiate()
	n.position = pos
	n.scale = scale_by
	n.rotation_degrees.y = yaw
	parent.add_child(n)
	# do trang tri, tuong va duong khong do bong: do gan nua so tam giac moi khung tren dien thoai
	if path.begins_with("props/") or path.begins_with("environment/"):
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _build_light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	var look: Dictionary = THEMES[theme]
	env.background_color = look.sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look.fill
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_light_color = look.sky.lightened(0.05)
	env.fog_density = 0.0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	_env = env
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = look.sun
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0 + (sim.gate_at - 16.0) * 2.0
	add_child(sun)
	self.sun = sun
	camera = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 32.0
	add_child(camera)
	camera.current = true
	place_camera()


## May ngan (9:16) lui camera ra de van thay dich truoc khi chung len san. Chien truong nam trong 12-62% chieu cao.
func place_camera() -> void:
	if many():
		_fit_camera()
		return
	var p := deg_to_rad(54.0)
	var aim := Vector3(0, LANE_Y, -1.6)
	var size := get_viewport().get_visible_rect().size
	var distance := CAM_DISTANCE * maxf(1.0, 2.05 * size.x / size.y)
	camera.rotation = Vector3(-p, 0, 0)
	_cam_home = aim + Vector3(0, sin(p), cos(p)) * distance
	var half := tan(deg_to_rad(camera.fov * 0.5))
	camera.v_offset = -half * distance * (size.y / size.x) * 0.26
	camera.position = _cam_home
	_fog(distance)


## Nhieu cum: lui vua du de dinh khung cum A nam ngay duoi thanh tren va cong nam ngay tren bang dieu khien.
func _fit_camera() -> void:
	var size := get_viewport().get_visible_rect().size
	var p := deg_to_rad(60.0)
	var up := Vector3(0, cos(p), -sin(p))
	var back := Vector3(0, sin(p), cos(p))
	var tall := tan(deg_to_rad(camera.fov * 0.5)) * size.y / size.x
	var gate := Vector3(0, LANE_Y, z_of(sim.gate_at) + 0.4)
	var far := Vector3(0, LANE_Y + 1.2, z_of(sim.machine.platform) - (2.8 if sim.machines.size() == 2 else 1.6))
	var low := 1.0 - 2.0 * 0.585
	var high := 1.0 - 2.0 * (UiKit.safe_top(self) + 236.0) / size.y
	# hai diem, hai vi tri tren man hinh: giai ra khoang lui va do nang cua camera
	var away := ((gate.dot(up) - far.dot(up)) / tall + low * gate.dot(back) - high * far.dot(back)) / (low - high)
	away = maxf(away, gate.dot(back) + 5.6 / tan(deg_to_rad(camera.fov * 0.5)))
	camera.rotation = Vector3(-p, 0, 0)
	camera.v_offset = 0.0
	_cam_home = back * away + up * (gate.dot(up) - low * tall * (away - gate.dot(back)))
	camera.position = _cam_home
	_fog(away)


## Suong tinh theo khoang lui cua camera de man vuong hay may tinh bang khong bi mo ca san.
func _fog(away: float) -> void:
	_env.fog_depth_begin = away + (0.0 if not many() else 5.0)
	_env.fog_depth_end = away + (15.0 if not many() else 24.0)


func _box(size: Vector3, pos: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	b.material = mat
	m.mesh = b
	m.position = pos
	add_child(m)


func _build_road() -> void:
	var look: Dictionary = THEMES[theme]
	_box(Vector3(80, 0.2, 90), Vector3(0, -0.1, -14), look.ground)
	# mat duong cua ba chuong day khac nhau; can cho mat tren trung LANE_Y
	var thick: float = {"stone_lane": 0.52, "chain_corridor": 0.52, "furnace_lane": 0.52}[look.lane]
	var top := LANE_Y - thick
	var cuts: Array[float] = [z_of(-5.0)]
	for m in sim.machines:
		cuts.append(z_of(m.platform) - BattleSim.PLATFORM_HALF - 0.03)
		cuts.append(z_of(m.platform) + BattleSim.PLATFORM_HALF + 0.03)
	cuts.append(z_of(sim.gate_at))
	for lane in 2:
		var x := LANE_X * (lane * 2 - 1)
		for c in range(0, cuts.size(), 2):
			var length := cuts[c + 1] - cuts[c]
			var n := maxi(1, roundi(length / 3.6))
			for i in n:
				var tile := length / n
				var road := _model("environment/" + look.lane, Vector3(x, top, cuts[c] + (i + 0.5) * tile), Vector3(0.985 if theme < 2 else 0.95, 1, tile / 3.68))
				for part: Node3D in road.find_children("Chain_*", "MeshInstance3D", true, false):
					part.visible = false
			_box(Vector3(2.2, top, length - 0.1), Vector3(x, top * 0.5, (cuts[c] + cuts[c + 1]) * 0.5), Color(0.20, 0.19, 0.20))
	for side: float in [-1.0, 1.0]:
		for i in ceili((sim.gate_at + 3.4) / 2.42):
			_model("environment/wall_segment", Vector3(side * 5.1, 0, 1.74 - i * 2.42), Vector3.ONE, -90.0 * side)


## Do trang tri ngoai tuong va cong cua dich o dau duong. Vi tri co dinh theo so man.
func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(sim.level.get("id", 1))
	var props: Array = THEMES[theme].props
	var z := 3.0
	var i := rng.randi_range(0, 7)
	while z > z_of(-4.0):
		for side: float in [-1.0, 1.0]:
			var k := rng.randf_range(1.0, 1.35)
			var id: String = props[i % props.size()]
			i += 1
			_model("props/" + id, Vector3(side * rng.randf_range(6.9, 7.7), 0, z + rng.randf_range(-0.6, 0.6)), Vector3.ONE * k, rng.randf_range(-25, 25) + (90.0 if side < 0 else -90.0))
			if rng.randf() < 0.6:
				_model("props/" + props[(i + 3) % props.size()], Vector3(side * rng.randf_range(9.6, 11.0), 0, z - 1.5), Vector3.ONE * k * 1.15, rng.randf_range(0, 360))
		z -= rng.randf_range(3.2, 4.2)
	_model("props/war_gate", Vector3(0, 0, z_of(1.0)), Vector3(1.05, 1.12, 1.0))


func _link_mesh() -> Mesh:
	var n: Node3D = (load("res://assets/models/mechanisms/chain_link.glb") as PackedScene).instantiate()
	var mesh := (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	n.free()
	return mesh


func _tag(text: String, size: int, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = size
	l.outline_size = 44
	l.pixel_size = 0.0062
	l.modulate = color
	l.outline_modulate = Color(0.1, 0.07, 0.06)
	add_child(l)
	return l


func _build_balance(m: BattleSim.Machine, r: Rig) -> void:
	var z := z_of(m.platform)
	r.top = LANE_Y + (1.95 if many() else 3.55)
	var frame := _model("mechanisms/paired_balance_platform", Vector3(0, 0, z), FRAME)
	for n: String in ["Chain_Left", "Chain_Right"]:
		(frame.find_child(n, true, false) as Node3D).visible = false
	# khung khong do bong de dich dung tren san van ro
	for mesh: MeshInstance3D in frame.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Trong model, Left la ben trai cua cai may (x duong). Lan 0 cua man hinh nam o x am.
	for n: String in ["Platform_Right", "Platform_Left"]:
		var deck := frame.find_child(n, true, false) as Node3D
		deck.reparent(self)
		deck.scale = Vector3.ONE * FRAME.x
		r.decks.append(deck)
		var chain := ChainLine.new(_link_mesh(), 1.25)
		add_child(chain)
		r.deck_chains.append(chain)
		r.labels.append(_tag("", 160 if not many() else 190, Color.WHITE))
	if many():
		frame.queue_free()
		for side: float in [-1.0, 1.0]:
			_model("props/pulley_pylon", Vector3(side * POST_X, 0, z), Vector3(0.95, 1.03, 0.95), 90.0)
	else:
		r.pulley = frame.find_child("Pulley", true, false) as Node3D
		r.pulley.reparent(self)
		r.pulley.scale = Vector3.ONE * FRAME.x
	if many():
		r.tag = _tag("ABC"[m.id], 240, TEAL)
		r.tag.position = Vector3(-5.5, LANE_Y + 1.9, z + 0.4)
	r.warn = _tag("!", 420, RED)
	r.warn.position = Vector3(0, r.top + 0.9, z)
	r.warn.visible = false


func _build_trap(m: BattleSim.Machine, r: Rig) -> void:
	var z := z_of(m.strike)
	r.ring = ShaderMaterial.new()
	r.ring.shader = load("res://game/battle/strike_ring.gdshader")
	r.ring.set_shader_parameter("square", 0.0 if m.kind == "hammer" else 1.0)
	var ring := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(4.7, 2.0 * sim.spec(m).front)
	quad.material = r.ring
	ring.mesh = quad
	ring.position = Vector3(0, LANE_Y + 0.05, z)
	add_child(ring)
	match m.kind:
		"hammer":
			var src := _model("traps/counterweight_hammer", Vector3.ZERO)
			var h := src.find_child("Hammer", true, false) as Node3D
			h.reparent(self)
			h.scale = Vector3.ONE * HAMMER_SCALE
			r.movers.append(h)
			src.queue_free()
			r.lift = HAMMER_LOW
			var c := ChainLine.new(_link_mesh(), 1.5)
			add_child(c)
			r.chains.append(c)
		"spikes":
			for lane in 2:
				for k in 2:
					var t := _model("traps/spike_trap", Vector3(LANE_X * (lane * 2 - 1), LANE_Y - 0.76, z + (k - 0.5) * 2.1), Vector3(0.93, 1.0, 0.86))
					for n: String in ["Gear_Front", "Gear_Left", "Gear_Right"]:
						(t.find_child(n, true, false) as Node3D).visible = false
					r.movers.append(t.find_child("Spikes", true, false))
		"bridge":
			for lane in 2:
				# van cau nam phang tren duong, ban le o phia dich di toi; dau kia bat len de hat nguoc
				var hinge := Node3D.new()
				hinge.position = Vector3(LANE_X * (lane * 2 - 1), LANE_Y + 0.12, z - 1.75)
				hinge.rotation.y = PI
				add_child(hinge)
				var src := _model("traps/drawbridge", Vector3.ZERO, Vector3.ONE, 0.0, hinge)
				var leaf := src.find_child("Bridge", true, false) as Node3D
				leaf.reparent(hinge)
				leaf.position = Vector3.ZERO
				leaf.scale = Vector3(1.72, 1.25, 1.25)
				src.queue_free()
				r.movers.append(leaf)
				for s: float in [-1.0, 1.0]:
					var c := ChainLine.new(_link_mesh(), 0.9)
					add_child(c)
					r.chains.append(c)
		"ballista":
			_box(Vector3(2.3, LANE_Y, 2.3), Vector3(-3.6, LANE_Y * 0.5, z), Color(0.24, 0.23, 0.25))
			var b := _model("traps/ballista", Vector3(-3.6, LANE_Y, z), Vector3.ONE * 0.95, 180.0)
			r.movers.append(b.find_child("Head", true, false))


func _build_gate() -> void:
	var gate := _model("environment/fortress_gate", Vector3(0, -1.25, z_of(sim.gate_at) + 0.9), Vector3(1.15, 1, 1), 180.0)
	for n: String in ["Door_Left", "Door_Right"]:
		_doors.append(gate.find_child(n, true, false))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(2.3, LANE_Y - 0.5, 5.4), Vector3(side * 3.75, (LANE_Y - 0.5) * 0.5, 1.3), Color(0.20, 0.19, 0.20))
		for i in 2:
			_model("environment/stone_lane", Vector3(side * 3.75, LANE_Y - 0.52, i * 2.76), Vector3(1, 1, 0.75))
	var winch := _model("mechanisms/brake_winch", Vector3(3.55, LANE_Y, 1.2), Vector3.ONE * 0.95, -25.0)
	_lever = winch.find_child("BrakeLever", true, false)
	_drum = winch.find_child("Drum", true, false)
	_model("characters/an", Vector3(3.5, LANE_Y, 2.7), Vector3.ONE * 1.1, -20.0)
	_model("characters/linh", Vector3(-3.5, LANE_Y, 2.5), Vector3.ONE * 1.1, 150.0)


func _make_dust() -> CPUParticles3D:
	var d := CPUParticles3D.new()
	var ball := QuadMesh.new()
	ball.size = Vector2.ONE * 0.75
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = load("res://assets/textures/vfx/puff_a.png")
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	ball.material = mat
	d.mesh = ball
	d.angle_min = -180.0
	d.angle_max = 180.0
	d.emitting = false
	d.one_shot = true
	d.explosiveness = 0.95
	d.amount = 18
	d.lifetime = 0.7
	d.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	d.emission_ring_axis = Vector3.UP
	d.emission_ring_radius = 1.2
	d.emission_ring_inner_radius = 0.7
	d.emission_ring_height = 0.1
	d.direction = Vector3.UP
	d.spread = 70.0
	d.initial_velocity_min = 1.5
	d.initial_velocity_max = 4.0
	d.gravity = Vector3(0, -5, 0)
	d.scale_amount_min = 0.5
	d.scale_amount_max = 1.5
	d.color = Color(1, 1, 1, 0.9)
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	d.scale_amount_curve = fade
	add_child(d)
	return d


func puff(at: Vector3) -> void:
	var d := _dust[_dust_next]
	_dust_next = (_dust_next + 1) % _dust.size()
	d.position = at
	d.restart()
	d.emitting = true


var _said := {}                          ## chu dang hien -> luc hien, de mot loat trung cung luc khong chong chu len nhau


const INK := 96
const INK_EDGE := 34


## Nap san moi chu hoa tieng Viet cho chu noi, dat ngoai tam nhin.
func warm_text() -> void:
	var all := "0123456789!?+−×%.,:"
	for c in "ABCDĐGHKLMNPQRSTVXAÀÁẢÃẠĂẰẮẲẴẶÂẦẤẨẪẬEÈÉẺẼẸÊỀẾỂỄỆIÌÍỈĨỊOÒÓỎÕỌÔỒỐỔỖỘƠỜỚỞỠỢUÙÚỦŨỤƯỪỨỬỮỰYỲÝỶỸỴ":
		all += c
	var l := Label3D.new()
	l.text = all
	l.font_size = INK
	l.outline_size = INK_EDGE
	l.pixel_size = 0.00002
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	add_child(l)
	l.global_position = camera.global_position - camera.global_basis.z * 6.0
	create_tween().tween_callback(l.queue_free).set_delay(0.3)


func popup(text: String, at: Vector3, color: Color, size := 150) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_said.get(text, -9999)) < 450:
		return
	_said[text] = now
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = INK                     # mot co chu chung cho moi dong: chu nao cung da nap san, khong khung lan dau hien
	l.outline_size = INK_EDGE
	l.render_priority = 12                # chu luon nam tren hieu ung
	l.outline_render_priority = 11
	l.pixel_size = 0.0065 * size / INK
	l.modulate = color
	l.outline_modulate = Color(0.1, 0.07, 0.06)
	l.position = at
	l.scale = Vector3.ONE * 0.3
	add_child(l)
	var t := create_tween()
	t.tween_property(l, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "position:y", at.y + 1.0, 0.75)
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.25)
	t.tween_callback(l.queue_free)


func shake(amount: float) -> void:
	if Progress.shake:
		_shake = maxf(_shake, amount)


## Anh hieu ung ve tay, tu tan sau `life` giay.
func flash(kind: String, at: Vector3, size: float, life := 0.35, flat := false) -> void:
	var q := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX if kind in ["dust", "smoke"] else BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = load("res://assets/textures/vfx/%s.png" % kind)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED if flat else BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.disable_fog = true
	mesh.material = mat
	q.mesh = mesh
	q.position = at
	if flat:
		q.rotation.x = -PI / 2
	q.scale = Vector3.ONE * 0.45
	add_child(q)
	var t := create_tween()
	t.tween_property(q, "scale", Vector3.ONE, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(mat, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)
	t.tween_callback(q.queue_free)


## Man nhieu cum nhin tu xa hon nen dich duoc ve to hon mot chut.
func _enemy_size() -> float:
	return [1.0, 1.12, 1.25][sim.machines.size() - 1]


func _at_pad(ev: Dictionary, up := 3.0) -> Vector3:
	return Vector3(0, LANE_Y + up, z_of(sim.machines[ev.machine].platform))


## Goi sau moi buoc mo phong.
func on_event(ev: Dictionary) -> void:
	match ev.name:
		"spawn":
			var e: BattleSim.Enemy = ev.enemy
			var v := EnemyView.new()
			add_child(v)
			v.setup(e, sim.enemy_types[e.type], _enemy_scenes[e.type])
			_views[e.id] = v
			v.scale = Vector3.ONE * _enemy_size()
			if e.boss:
				Sfx.play("roar", 1.0, 0.0)
				shake(0.12)
		"step_on":
			# tieng nhieu nhat tran: nho, moi lan mot cao do, dam dong thi gian ra
			var now := Time.get_ticks_msec()
			if ev.enemy.weight >= 3.0:
				Sfx.play("drop", randf_range(0.7, 0.8), -9.0)
			elif now - _last_drop > 450:
				Sfx.play("drop", randf_range(1.0, 1.35), -15.0)
				_last_drop = now
		"gate_hit":
			var v: EnemyView = _views[ev.enemy.id]
			_views.erase(ev.enemy.id)
			v.enter_gate()
			var at := Vector3(LANE_X * (ev.enemy.lane * 2 - 1), LANE_Y + 1.2, z_of(sim.gate_at) - 0.3)
			popup("−%d" % ev.damage, at, RED)
			flash("ring_red", at, 3.0)
			Sfx.play("gate")
			shake(0.18)
			for d in _doors:
				var t := create_tween()
				t.tween_property(d, "rotation:y", 0.12 * (1.0 if d == _doors[0] else -1.0), 0.05)
				t.tween_property(d, "rotation:y", 0.0, 0.3)
		"ready":
			var m := sim.machines[ev.machine]
			Sfx.play("ready", 1.0 + 0.12 * m.id)
			var at := Vector3(0, LANE_Y + 2.4, z_of(m.strike))
			popup("CHỐT!" if not many() else "CHỐT %s!" % "ABC"[m.id], at, TEAL, 130)
			flash("ring_teal", at, 4.2, 0.5)
		"strike":
			_strike(ev)
		"overload":
			Sfx.play("creak")
			_rigs[ev.machine].creak = 0.7
		"broken":
			Sfx.play("snap")
			shake(0.3)
			popup("ĐỨT XÍCH!", _at_pad(ev, 3.4), RED)
			flash("sparks", _at_pad(ev, 2.2), 4.5, 0.5)
		"repair_start":
			Sfx.play("repair")
		"repaired":
			Sfx.play("repair", 1.2)
			popup("ĐÃ NỐI", _at_pad(ev), TEAL)
			flash("motes", _at_pad(ev, 2.0), 4.5, 0.7)
		"cast":
			Sfx.play("creak", 1.4)
			_views[ev.enemy.id].say("GIẬT XÍCH!", 1.2)
		"warn":
			Sfx.play("warn")
			_views[ev.enemy.id].say("NHẮM CỤM %s" % "ABC"[ev.machine] if many() else "SẮP GIẬT XÍCH", 2.5)
		"strain":
			Sfx.play("brake" if ev.parried else "snap", 0.8)
			popup("ĐỠ ĐƯỢC!" if ev.parried else "XÍCH CĂNG!", _at_pad(ev), TEAL if ev.parried else RED, 130)
			flash("ring_teal" if ev.parried else "sparks", _at_pad(ev, 2.0), 4.0, 0.45)
			shake(0.12)
		"phase":
			Sfx.play("roar", 1.15)
			_views[ev.enemy.id].say("ĐỔI LÀN!", 1.6)
			flash("smoke", _views[ev.enemy.id].position + Vector3(0, 1.4, 0), 5.0, 0.7)
		"stance":
			_views[ev.enemy.id].say("GHÌ NẶNG 7" if ev.enemy.stance == 0 else "HỞ BỤNG!", 1.6)
			Sfx.play("roar", 1.3 if ev.enemy.stance else 0.85, -6.0)
		"card":
			Sfx.play("repair", 1.3)


func _strike(ev: Dictionary) -> void:
	var m := sim.machines[ev.machine]
	var r := _rigs[ev.machine]
	var ground := Vector3(0, LANE_Y + 0.1, z_of(m.strike))
	r.kick = 1.0
	match m.kind:
		"hammer":
			r.lift = HAMMER_HIT
			puff(ground)
			puff(ground)
			flash("dust", ground + Vector3(0, 0.8, 0), 6.0, 0.55)
		"ballista":
			if not ev.hit.is_empty():
				_bolt(m, ev.hit)
	for e: BattleSim.Enemy in ev.hit:
		var v: EnemyView = _views[e.id]
		flash("impact", v.position + Vector3(0, 1.1, 0.3), 2.6 if not e.boss else 4.0, 0.28)
		if e in ev.dead:
			v.squash()
			_views.erase(e.id)
		else:
			v.hurt()
	var n: int = ev.dead.size()
	if ev.hit.is_empty():
		Sfx.play("miss")
		popup("TRƯỢT", ground + Vector3(0, 1.6, 0), Color(0.85, 0.82, 0.8), 120)
		shake(0.1)
		return
	Sfx.play({"hammer": "strike", "spikes": "stab", "bridge": "fling", "ballista": "bolt"}[m.kind], randf_range(0.94, 1.04))
	shake((0.22 if m.kind == "hammer" else 0.08) + 0.05 * n)
	if n < ev.hit.size():
		Sfx.play("hurt")
	if ev.linked:
		popup("LIÊN HOÀN +30%", ground + Vector3(0, 3.9, 0), TEAL, 90)
	if n >= 2:
		popup("COMBO ×%d" % n, ground + Vector3(0, 2.9, 0), AMBER, roundi((84 + 9 * mini(n, 6)) * [1.0, 1.15, 1.4][sim.machines.size() - 1]))
		flash("star", ground + Vector3(0, 2.9, 0), 3.0, 0.45)
	elif n == 0:
		popup("HẤT LÙI" if m.kind == "bridge" else "CHƯA GỤC", ground + Vector3(0, 1.8, 0), AMBER, 110)


func _bolt(m: BattleSim.Machine, hit: Array) -> void:
	var from := Vector3(-3.6, LANE_Y + 1.8, z_of(m.strike))
	var last: BattleSim.Enemy = hit.back()
	var to := Vector3(LANE_X * (last.lane * 2 - 1), LANE_Y + 0.9, z_of(last.s) - 1.0)
	var b := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 0.2
	c.height = 2.8
	c.radial_segments = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = TEAL
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	c.material = mat
	b.mesh = c
	add_child(b)
	b.look_at_from_position(from, to)
	b.rotate_object_local(Vector3.RIGHT, -PI / 2)
	# vet sang doc duong bay, o lai mot chut de kip nhin
	var trail := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.2
	tube.bottom_radius = 0.05
	tube.height = from.distance_to(to)
	tube.radial_segments = 6
	var glow := mat.duplicate() as StandardMaterial3D
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_color.a = 0.75
	tube.material = glow
	trail.mesh = tube
	add_child(trail)
	trail.look_at_from_position((from + to) * 0.5, to)
	trail.rotate_object_local(Vector3.RIGHT, -PI / 2)
	flash("ring_teal", from, 2.4, 0.25)
	var fade := create_tween()
	fade.tween_property(glow, "albedo_color:a", 0.0, 0.4).set_ease(Tween.EASE_IN)
	fade.tween_callback(trail.queue_free)
	var t := create_tween()
	t.tween_property(b, "position", to, 0.14)
	t.tween_interval(0.12)
	t.tween_callback(b.queue_free)


## Cum may gan diem cham nhat tren man hinh.
func machine_at(point: Vector2) -> int:
	var best := -1
	var near := 1e9
	for m in sim.machines:
		var a := camera.unproject_position(Vector3(0, LANE_Y, z_of(m.platform)))
		var b := camera.unproject_position(Vector3(0, LANE_Y, z_of(m.strike)))
		var d := minf(absf(point.y - a.y), absf(point.y - b.y))
		if d < near:
			near = d
			best = m.id
	return best


func _deck_y(lane: int, x: float) -> float:
	return LANE_Y - DECK - x * TRAVEL * (1.0 if lane == 0 else -1.0)


func _ground(e: BattleSim.Enemy, s: float) -> float:
	for m in sim.machines:
		var d := absf(s - m.platform) - BattleSim.PLATFORM_HALF
		if d < 0.2:
			return lerpf(_deck_y(e.lane, _rigs[m.id].x) + DECK, LANE_Y, smoothstep(-0.25, 0.2, d))
	return LANE_Y


## `ahead`: phan buoc mo phong da troi qua (0..1) de hinh muot hon 30 Hz.
func render(delta: float, ahead: float, moving: bool) -> void:
	for m in sim.machines:
		_render_balance(m, _rigs[m.id], delta)
		_render_trap(m, _rigs[m.id], delta)
	var t := 1.0 - exp(-14.0 * delta)
	_lever.rotation.z = lerpf(_lever.rotation.z, -0.7 if sim.machines[selected].braked else 0.0, t)
	for e in sim.enemies:
		if not _views.has(e.id):
			continue
		var v: EnemyView = _views[e.id]
		# bi hat lui thi truot nhanh ve cho moi, khong nhay coc
		var s := e.s + sim.pace(e) * BattleSim.DT * ahead
		v.shown = s if absf(s - v.shown) < 0.4 else move_toward(v.shown, s, delta * 22.0)
		v.lane_x = lerpf(v.lane_x, LANE_X * (e.lane * 2 - 1), 1.0 - exp(-9.0 * delta))
		v.position = Vector3(v.lane_x + v.side_offset, _ground(e, v.shown), z_of(v.shown))
		v.animate(v.shown, camera.global_basis, moving, delta)
	_shake = move_toward(_shake, 0.0, delta * 0.9)
	camera.position = _cam_home + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake


func _render_balance(m: BattleSim.Machine, r: Rig, delta: float) -> void:
	var before := r.x
	r.x = lerpf(r.x, m.x, 1.0 - exp(-14.0 * delta))
	var pz := z_of(m.platform)
	for lane in 2:
		var x := LANE_X * (lane * 2 - 1)
		var y := _deck_y(lane, r.x)
		r.decks[lane].position = Vector3(x, y, pz)
		r.deck_chains[lane].visible = not m.broken
		var rattle := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.03 * m.tension
		if many():
			r.deck_chains[lane].span(Vector3(signf(x) * (POST_X - 0.35), r.top, pz) + rattle, Vector3(x * 1.45, y + 0.45, pz))
		else:
			r.deck_chains[lane].span(Vector3(x * 0.62, r.top, pz) + rattle, Vector3(x, y + 1.25, pz))
		var heavy: bool = m.loads[lane] > m.loads[1 - lane]
		r.labels[lane].text = String.num(m.loads[lane], 1).trim_suffix(".0") + (" ▼" if heavy else "")
		# xanh: ben nay de xuong thi bay len; do: dang keo bay tut
		r.labels[lane].modulate = (TEAL if lane == m.side else RED) if heavy else Color(0.9, 0.88, 0.86)
		r.labels[lane].position = Vector3(x * 2.55, y + 0.5, pz + 1.0) if not many() else Vector3(x * 3.2, y + 0.9, pz + 0.9)
	if r.pulley:
		r.pulley.rotate_z((r.x - before) * 2.2)
	if m.id == selected:
		_drum.rotate_x((r.x - before) * 5.0)
	if r.tag:
		r.tag.modulate = TEAL if m.id == selected else Color(0.75, 0.72, 0.7)
		r.tag.scale = Vector3.ONE * (1.25 if m.id == selected else 0.85)
	r.warn.visible = m.warned > 0.0 and fmod(m.warned, 0.5) > 0.18
	r.warn.text = "! %d" % ceili(m.warned)
	if m.overloaded:
		r.creak -= delta
		if r.creak <= 0.0:
			r.creak = 0.65
			Sfx.play("creak", 1.0 + m.tension * 0.5)


func _render_trap(m: BattleSim.Machine, r: Rig, delta: float) -> void:
	var up := maxf(m.power, sim.lift(m)) if m.trap != BattleSim.Trap.RESET else 0.0
	var z := z_of(m.strike)
	r.kick = move_toward(r.kick, 0.0, delta * 2.2)
	match m.kind:
		"hammer":
			var goal := lerpf(HAMMER_LOW, HAMMER_HIGH, up)
			var speed := 3.0
			match m.trap:
				BattleSim.Trap.FIRING:
					goal = HAMMER_HIT
					speed = 60.0 * pow(1.0 - clampf(m.timer / BattleSim.HAMMER_FALL, 0.0, 1.0), 2.0) + 1.0
				BattleSim.Trap.COOLDOWN:
					goal = HAMMER_HIT if m.timer > sim.cooldown(m) - 0.45 else HAMMER_LOW
					speed = 2.0
			r.lift = move_toward(r.lift, goal, speed * delta)
			r.movers[0].position = Vector3(0, LANE_Y + r.lift, z)
			var hook := r.movers[0].position + Vector3(0, 0.62 * HAMMER_SCALE, 0)
			r.chains[0].span(Vector3(0, LANE_Y + (8.5 if not many() else 5.2), z), hook)
		"spikes":
			var goal := lerpf(-0.95, -0.45, up)
			if m.trap == BattleSim.Trap.FIRING or r.kick > 0.45:
				goal = 0.12
			r.lift = move_toward(r.lift, goal, (14.0 if goal > 0.0 else 2.5) * delta)
			for spike in r.movers:
				spike.position.y = 0.68 + r.lift
		"bridge":
			# goc cua van trong model la 51 do; -51 do la nam phang
			var goal := deg_to_rad(-51.0) + 0.10 * up
			if m.trap == BattleSim.Trap.FIRING or r.kick > 0.4:
				goal = deg_to_rad(8.0)
			r.lift = move_toward(r.lift, goal, (9.0 if goal > 0.0 else 1.6) * delta)
			for i in 2:
				var leaf := r.movers[i]
				leaf.rotation.x = r.lift
				for k in 2:
					var side := k * 2.0 - 1.0
					var tip := leaf.global_transform * Vector3(0.55 * side, 2.0, -1.7)
					r.chains[i * 2 + k].span(Vector3(LANE_X * (i * 2 - 1) + side * 0.95, LANE_Y + 2.6, z + 1.9), tip)
		"ballista":
			var hit := sim.struck(m)
			var goal := 0.0
			if not hit.is_empty():
				var e := hit[0]
				goal = atan2(-(LANE_X * (e.lane * 2 - 1) + 3.6), z - z_of(e.s))
			r.movers[0].rotation.y = lerp_angle(r.movers[0].rotation.y, goal, 1.0 - exp(-8.0 * delta))
			r.movers[0].position.z = -0.35 * r.kick
	var is_ready := m.trap == BattleSim.Trap.READY
	r.ring.set_shader_parameter("ready", 1.0 if is_ready else 0.0)
	r.ring.set_shader_parameter("tint", (RED if sim.targets(m) > 0 else TEAL) if is_ready else Color(0.9, 0.85, 0.8, 0.55))
